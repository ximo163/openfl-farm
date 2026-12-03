// drive-bagbadge —— issue #140 背包数量角标位置偏差的归因/验收探针（一次性
// 诊断工具，不改产品行为）。量测链：PackItem.setAmount 的定位数学
// `_label.x = 60 - _label.width; _label.y = 63 - _label.height` 两侧逐字相同，
// Label 逻辑高恒 20（Label.setSize 只重算 _width）——x/y 落点相同；差异只能
// 出在字形在 TextField 内部的基线位置。embedFontA 桩字体不补度量时
// lime Font 的 ascender/descender/unitsPerEM 全 0，TextEngine.setLineMetrics
// （TextEngine.hx:1068-1099）的字体分支不可达，12px 落兜底 ascent=size=12，
// 首行基线 offsetY(GUTTER=2)+12=14；度量补全（DefineFont3 fontAscent=18540/
// fontDescent=4340 → 927/1024、-217/1024，main3_v_221/swf.xml:92142）后按
// 分支 b 公式 (ascender/unitsPerEM)×size，基线 2+10.86328125=12.86328125——
// 字形整体偏下 1.13671875px，即「角标文字下缘贴着瓦片底边」的定量。
//
// 本探针两路独立旁证：
// A 布局引擎侧：直读 PackItem._label._textField.__textEngine.layoutGroups
//   首行（offsetY/ascent/descent），换算角标字形下缘在瓦片坐标系的位置
//   （label.y + 基线；数字无降部，墨底下缘≈基线）与距瓦片底边（63）的量；
// B 渲染通道侧：SCENARIO_LOG_TEXT=1 时 CanvasTextField.fillText 把
//   `文本|x|y|font` 落进 SoftCanvasContext.fillTextLog（y 即基线，
//   CanvasTextField.hx:224-230 的 offsetY+ascent+scrollY-bounds.y）——
//   抄出角标文本那笔，y 期望 14（修前）→12.86328125（修后）。
//
// 背包数据走 fixtures/mync-repertory-getUserSeed.json：repertory_getuserseed
// .php:12 的白萝卜条目真值（cropstype.php:5 cName=白萝卜 cLevel=0
// growthCycle=36000 → lifecycle=10；amount=16 为单块地收成 output=16）。
// 引导协议抄自 drive-textcensus.mjs（同一份 BOOT 常量）。
//
// 用法：
//   SCENARIO_LOG_TEXT=1 node tools/nodeboot/nodeboot.mjs \
//     --drive tools/nodeboot/drive-bagbadge.mjs --visual \
//     --drive-timeout 420 --timeout 90
// （drive-timeout 必须按 visual 引导真实耗时给 400 量级——boot 要过 132
// 个资产库的假 HTTP 交付、实耗 2~3 分钟，120/180 会在引导半途被砍，
// 见 handbook/lessons #140 条）

export default async function probe(ctx) {
  const { sleep, net, myncLog, realDateNow } = ctx;
  const now = realDateNow || Date.now;
  const log = (...a) => console.log("[bagbadge]", ...a);
  let failures = 0;
  const assert = (ok, msg) => {
    log((ok ? "OK   " : "FAIL ") + msg);
    if (!ok) failures++;
  };
  const visual = globalThis.__openflFarmVisual;
  if (!visual) {
    log("FAIL 需要 --visual");
    return 1;
  }
  const acc = (o, prop) => {
    if (o == null) return undefined;
    const g = o[`get_${prop}`];
    if (typeof g === "function") {
      try { return g.call(o); } catch { return "<err>"; }
    }
    return o[prop];
  };
  const f3 = (v) => typeof v === "number" ? Number(v.toFixed(6)) : v;

  // ---- 引导（与 drive-textcensus.mjs 同款）----
  const BOOT_POLL_MS = 25;
  const BOOT_IDLE_STREAK = 24;
  const REAL_IDLE_BEFORE_PUMP_MS = 200;
  let streak = 0;
  let lastMuts = net.mutations;
  let lastActivityAt = now();
  let bootPolls = 0;
  let lastProgress = now();
  while (!globalThis.__openflFarmReady || streak < BOOT_IDLE_STREAK) {
    await sleep(BOOT_POLL_MS);
    bootPolls++;
    if (now() - lastProgress > 15000) {
      lastProgress = now();
      log(`引导中… polls=${bootPolls} streak=${streak} ready=${!!globalThis.__openflFarmReady}` +
        ` inFlight=${net.inFlight} muts=${net.mutations} 泵=${visual.stats().pumpedFrames}`);
    }
    const muts = net.mutations;
    if (net.inFlight > 0 || muts !== lastMuts) {
      lastMuts = muts;
      lastActivityAt = now();
      streak = 0;
      continue;
    }
    lastMuts = muts;
    if (now() - lastActivityAt < REAL_IDLE_BEFORE_PUMP_MS) continue;
    const hd0 = globalThis.__openflFarmDrive;
    if (hd0 && hd0.stage) visual.bindStage(hd0.stage);
    visual.pump(1);
    lastActivityAt = now();
    streak = globalThis.__openflFarmReady && net.mutations === muts ? streak + 1 : 0;
  }
  log(`引导完成（泵 ${visual.stats().pumpedFrames} 帧）`);

  const hd = globalThis.__openflFarmDrive;
  const stage = hd.stage;
  const MouseEvent = hd.MouseEvent;
  const walk = (o, fn, depth) => {
    if (!o || depth > 60) return;
    fn(o);
    for (const k of o.__children || []) walk(k, fn, depth + 1);
  };
  const findByClassName = (name) => {
    const out = [];
    walk(stage, (o) => {
      if (o.__class__ && o.__class__.__name__ === name) out.push(o);
    }, 0);
    return out;
  };
  const waitFor = async (pred, ms) => {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      if (pred()) return true;
      await sleep(100);
    }
    return pred();
  };

  const toolBar = findByClassName("module.uitools.widgets.ToolBar")[0];
  assert(!!toolBar, "显示树里有 ToolBar");
  if (!toolBar) return 1;

  // ---- 开背包：点工具条「背包」按钮（ToolBar TOOLS 表 index 5 = ToolPack，
  // TOOL_PACK=5；onToolClick → MODULE_EVENT_CLICK_PACK → UIController
  // .onPackClicked → MSG_SHOW_PACK → MyBagController.onShowMyPack）
  // 注意：MyBagView.adjustPosition 在 ADDED_TO_STAGE 按 stage.mouseX 居中
  // （x = mouseX - width/2）——nodeboot 没有真实鼠标移动，mouseX 恒 0，
  // 不先把 __mouseX 钉住背包条会整排落在 860 宽画布左侧屏外（截图证据
  // 需要它上屏；量测不受影响）。openfl Stage 的 mouseX 只读（noCompletion
  // __mouseX 背存），node 侧直写背存字段等价于「用户点背包按钮时鼠标在
  // (430,300)」——按钮点击处理不读鼠标坐标，只影响背包定位。
  stage.__mouseX = 430;
  stage.__mouseY = 300;
  toolBar._tools[5].dispatchEvent(new MouseEvent("click"));
  const bagReq = await waitFor(
    () => myncLog.some((r) => r.url.includes("mod=repertory") && r.url.includes("act=getUserSeed")), 5000);
  assert(bagReq, "开出 mync mod=repertory&act=getUserSeed（CMD_GET_BAG_DATA）");
  if (!bagReq) return 1;

  // 等应答落地：MyBagView 挂树 + 列表瓦片 PackItem 建好
  const packItems = await waitFor(
    () => findByClassName("module.warehouse.bag.PackItem").length > 0, 8000);
  assert(packItems, "背包瓦片 PackItem 挂树（HList itemRenderer）");
  if (!packItems) return 1;
  // 泵几帧让渲染走一轮（fillTextLog 的数据源）
  visual.pump(4);

  // ---- A 布局引擎侧量测 ----
  const items = findByClassName("module.warehouse.bag.PackItem");
  const item = items[0];
  const data = item._data;
  log(`瓦片数据：type=${data._type} cId=${data._cId} amount=${data._amount}`);
  const label = item._label;
  const tf = label._textField;
  const lx = acc(label, "x"), ly = acc(label, "y");
  const lw = acc(label, "width"), lh = acc(label, "height");
  log(`Label 逻辑框：x=${f3(lx)} y=${f3(ly)} w=${f3(lw)} h=${f3(lh)}` +
    `（期望 y=63-20=43、x=60-w）`);
  const tw = acc(tf, "textWidth"), th = acc(tf, "textHeight");
  const tfw = acc(tf, "width"), tfh = acc(tf, "height");
  const text = acc(tf, "text");
  log(`TextField：text=「${text}」 textWidth=${f3(tw)} textHeight=${f3(th)}` +
    ` 框 w=${f3(tfw)} h=${f3(tfh)}（Label.setSize: h=max(25,textHeight)）`);

  const te = tf.__textEngine;
  const groups = te != null ? te.layoutGroups : null;
  const g0 = groups != null ? (typeof groups.get === "function" ? groups.get(0) : groups[0]) : null;
  if (g0 == null) {
    log("FAIL layoutGroups 为空（布局还没跑？）");
    return 1;
  }
  const size = g0.format != null ? g0.format.size : null;
  const baseline = g0.offsetY + g0.ascent;
  const lineBottom = g0.offsetY + g0.ascent + g0.descent;
  log(`layoutGroup[0]：size=${size} offsetX=${f3(g0.offsetX)} offsetY=${f3(g0.offsetY)}` +
    ` ascent=${f3(g0.ascent)} descent=${f3(g0.descent)} lineH=${f3(g0.height)}`);
  log(`基线（offsetY+ascent，TextField 内局部坐标）= ${f3(baseline)}` +
    `——期望：修前 14（兜底 ascent=size）、修后 12.86328125（(927/1024)×12+2）`);
  log(`行底（offsetY+ascent+descent）= ${f3(lineBottom)}` +
    `——修前 2+12+2.22=16.22、修后 2+10.86328125+2.54296875=15.40625`);
  // 瓦片坐标系（PackItem 内）：瓦片右下角锚在 (60,63)（setAmount 的定位数学），
  // label.y=43、tf.y=0（paddingV=0）
  const baselineInTile = ly + (acc(tf, "y") || 0) + baseline;
  const gapBottom = 63 - baselineInTile;
  const rightEdge = lx + acc(tf, "x") + g0.offsetX + g0.width;
  const gapRight = 60 - rightEdge;
  log(`瓦片坐标系换算：角标字形基线 y = ${f3(baselineInTile)}，距瓦片底边(63) = ${f3(gapBottom)}px` +
    `（修前 6、修后 7.13671875）`);
  log(`角标文字右缘 x = ${f3(rightEdge)}，距瓦片右边(60) = ${f3(gapRight)}px`);

  // 判据（#140 修复生效面）：12px embedFontA 首行 ascent 必须是度量换算值
  // 10.86328125（桩字体兜底是 12——偏下 1.13671875px 的根因）
  assert(Math.abs(g0.ascent - 12 * 0.9052734375) < 1e-4,
    `首行 ascent == 10.86328125（度量补全生效；实量 ${g0.ascent}）`);

  // ---- B 渲染通道侧旁证：fillTextLog 里角标文本的绘制基线 ----
  const tlog = visual.textLog();
  const badgeCalls = tlog.filter((l) => l.startsWith(`${text}|`));
  if (badgeCalls.length === 0) {
    log(`（旁证缺位：fillTextLog 里没有「${text}」条目——SCENARIO_LOG_TEXT 未开或该帧未渲染）`);
  } else {
    const uniq = [...new Set(badgeCalls)];
    log(`fillTextLog「${text}」共 ${badgeCalls.length} 笔，去重 ${uniq.length} 种：`);
    for (const l of uniq.slice(0, 4)) log(`  ${l}`);
    const y = parseFloat(uniq[0].split("|")[2]);
    assert(Math.abs(y - 12.86328125) < 1e-4,
      `fillText 基线 y == 12.86328125（渲染通道；修前 14；实量 ${y}）`);
  }

  // ---- C 瓦片截图（PR 证据件）：视觉门渲染面是真实逐像素 RGBA（字形是
  // 确定性实心盒，容器无浏览器——见 ScenarioVisual 头注），截 PackItem
  // 瓦片区域原始 RGBA 落盘（BAGBADGE_OUT 目录，默认 /tmp）。坐标链只含
  // 平移（背包条无缩放），锚 (60,63) 是 setAmount 定位数学的瓦片右下角。
  const outdir = process.env.BAGBADGE_OUT || "/tmp";
  try {
    // 世界变换：父链逐段平移+缩放复合（背包链无旋转，scale 必乘——手机适配
    // 的等比缩放层在根上，漏乘会把瓦片算到屏外）
    const chain = [];
    for (let p = item; p; p = p.parent) {
      chain.unshift({
        cls: p.__class__ ? p.__class__.__name__.split(".").pop() : "?",
        x: acc(p, "x") || 0, y: acc(p, "y") || 0,
        sx: acc(p, "scaleX") || 1, sy: acc(p, "scaleY") || 1,
      });
    }
    log(`瓦片父链（根→叶）：` + chain.map((c) => `${c.cls}(${f3(c.x)},${f3(c.y)},s${f3(c.sx)})`).join(" < "));
    let tx = 0, ty = 0, kx = 1, ky = 1;
    for (const c of chain) {
      tx += c.x * kx; ty += c.y * ky; kx *= c.sx; ky *= c.sy;
    }
    // tx/ty 是 item 局部原点 (0,0) 的世界坐标，kx/ky 是到画布的累计缩放
    const worldOf = (px_, py_) => [tx + px_ * kx, ty + py_ * ky];
    const [tx60, ty63] = worldOf(60, 63);
    const [t00x, t00y] = worldOf(0, 0);
    log(`瓦片世界：origin=(${f3(t00x)},${f3(t00y)}) 锚(60,63)=(${f3(tx60)},${f3(ty63)}) 缩放=(${f3(kx)},${f3(ky)})`);
    const img = visual.shot();
    const cw = img.width, chh = img.height;
    const px = img.pixels;
    // 裁剪框：瓦片局部 [−4,68]×[−4,68]（含锚点边距）经世界变换，钳进画布
    const [cx0f, cy0f] = worldOf(-4, -4);
    const [cx1f, cy1f] = worldOf(68, 68);
    const x0 = Math.max(0, Math.round(cx0f)), y0 = Math.max(0, Math.round(cy0f));
    const x1 = Math.min(cw, Math.round(cx1f)), y1 = Math.min(chh, Math.round(cy1f));
    const rw = x1 - x0, rh = y1 - y0;
    const crop = [];
    for (let j = 0; j < rh; j++) {
      for (let i = 0; i < rw; i++) {
        const o = ((y0 + j) * cw + (x0 + i)) * 4;
        crop.push(px[o], px[o + 1], px[o + 2], px[o + 3]);
      }
    }
    const fs = await import("node:fs");
    const meta = {
      tileOriginWorld: { x: t00x, y: t00y },
      cropBox: { x0, y0, width: rw, height: rh },
      canvas: { width: cw, height: chh },
      badge: {
        text: String(text),
        label: { x: lx, y: ly, width: lw, height: lh },
        layoutGroup0: {
          size, offsetX: g0.offsetX, offsetY: g0.offsetY,
          ascent: g0.ascent, descent: g0.descent, lineHeight: g0.height,
        },
        baselineInField: baseline,
        baselineInTile,
        gapToTileBottom: gapBottom,
        gapToTileRight: gapRight,
      },
    };
    fs.writeFileSync(`${outdir}/bagbadge.rgba`, Buffer.from(crop));
    fs.writeFileSync(`${outdir}/bagbadge.meta.json`, JSON.stringify(meta, null, 1));
    log(`瓦片截图：裁剪 ${rw}×${rh} @(${x0},${y0})（画布 ${cw}×${chh}）→ ${outdir}/bagbadge.rgba + meta.json`);
    // 全画幅 dump（裁切复核用——瓦片裁剪链的坐标推演只在真像素里能验：
    // 背包条/工具条/角标同框可视，再按 meta 的框比对你推错了没有）
    fs.writeFileSync(`${outdir}/bagbadge-canvas.rgba`, Buffer.from(px));
    log(`全画幅 dump：${cw}×${chh} → ${outdir}/bagbadge-canvas.rgba`);
  } catch (e) {
    log(`截图落盘失败（量测不受影响）：${e && e.message}`);
  }

  log(failures === 0 ? "[bagbadge] 量测完成 PASS" : `[bagbadge] ${failures} 个判据失败`);
  return failures === 0 ? 0 : 1;
}
