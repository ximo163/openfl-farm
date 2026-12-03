// drive-warehouse-open —— issue #144 验收探针：仓库弹窗「先左上角闪再居中」
// 的开窗逐帧对拍（一次性诊断工具，不改产品行为）。
//
// 对拍什么：原版 Move.In 开窗效果（legacy/decompiled/main3_v_221/scripts/
// com/qzone/qui/effects/Move.as:21-49、TweenEffect.as:22-32、
// com/qzone/utils/DisplayUtil.as:85 copyProperties）：窗体先 centerPopUp 到
// 居中（PopUpManager.hx:148-154 → AlignUtil.middle，html5 stage 860×500、
// WarehouseView 500×392 → x=180 y=54），快照成位图代位，位图从
// y+30/alpha0（即 (180,84)）滑入 0.3s，真窗全程在中央隐藏——用户永远不该
// 看到左上角。若 As3.hasProp 对 openfl 存取器（x/y）判假，copyProperties
// 静默跳过 → 位图留在 (0,0)，TweenLite.from 的 y 终值变 0+30=30 →
// 「幽灵从左上滑入 + 真窗 0.3s 后中央闪现」（#119/#144 症状）。
//
// 逐帧记录：点击仓库导航按钮（NavigationBar 的 name=="warehouse" MovieClip，
// acc() 存取器通道读名——裸 o.name 对 Haxe js 存取器恒 undefined，正是本
// issue 的坑族）后，每泵一帧抄 PopUpLayer 全部子件（类名/x/y/visible/alpha），
// 识别 WarehouseView（module.warehouse.house.WarehouseView）与快照位图
// （openfl.display.Bitmap）两条线。
//
// 判定（issue #144 验收原文）：修复后位图首帧 x 必须为 180，y 从 84 滑到 54，
// 全程无 (0,y) 帧；真窗全程 x=180 y=54、效果期内 visible=false、结束后显形。
//
// 用法（visual-boot 须先编出，见 drive-floatprobe.mjs 头注）：
//   node tools/nodeboot/nodeboot.mjs --drive tools/nodeboot/drive-warehouse-open.mjs \
//        --visual --drive-timeout 420 --timeout 90
// 输出全部走 [whopen] 前缀；末段 VERDICT 给出验收判定的逐条结论。

export default async function probe(ctx) {
  const { sleep, net, realDateNow } = ctx;
  const now = realDateNow || Date.now;
  const log = (...a) => console.log("[whopen]", ...a);
  let failures = 0;
  const assert = (ok, msg) => {
    log((ok ? "OK   " : "FAIL ") + msg);
    if (!ok) failures++;
  };
  const visual = globalThis.__openflFarmVisual;
  if (!visual) {
    log("FAIL 需要 --visual（本探针靠虚拟泵逐帧观察）");
    return 1;
  }

  // Haxe js 存取器读值（drive-floatprobe 同款）：get_<prop>() 优先、物理字段
  // 兜底——本探针一切「按名/按属性」的读值都必须走它（见文件头注）
  const acc = (o, prop) => {
    if (o == null) return undefined;
    const g = o[`get_${prop}`];
    if (typeof g === "function") {
      try { return g.call(o); } catch { return "<err>"; }
    }
    return o[prop];
  };
  const num = (v) => typeof v === "number" ? Number(v.toFixed(4)) : v;

  // ---------------------------------------------------------------- 引导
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
  if (!hd || !hd.stage) {
    log("FAIL __openflFarmDrive 句柄缺失");
    return 1;
  }
  const stage = hd.stage;
  const MouseEvent = hd.MouseEvent;

  const walk = (o, fn, depth) => {
    if (!o || depth > 80) return;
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

  // ---------------------------------------------------------------- 目标定位
  const layers = findByClassName("com.qzone.qui.managers.PopUpLayer");
  log(`PopUpLayer 在树：${layers.length} 个`);
  if (layers.length !== 1) {
    log("VERDICT: PopUpLayer 数量异常，无法对拍");
    return 1;
  }
  const layer = layers[0];

  // 仓库导航按钮：acc() 存取器通道按名查（#144 范围外疑点「按名查不到」的
  // 旁证记录——裸 o.name 读不到不等于按钮不在）
  const navButtons = [];
  walk(stage, (o) => {
    if (acc(o, "name") === "warehouse") navButtons.push(o);
  }, 0);
  log(`name=="warehouse" 的显示对象：${navButtons.length} 个` +
    navButtons.map((b) => b.__class__ ? b.__class__.__name__ : "?").join(", "));
  if (navButtons.length !== 1) {
    log("VERDICT: 仓库导航按钮定位失败（!=1）");
    return 1;
  }
  const btn = navButtons[0];

  // 开窗前基线
  const snapChildren = () =>
    (layer.__children || []).map((o) => ({
      cls: o.__class__ ? o.__class__.__name__ : "?",
      name: acc(o, "name"),
      x: num(acc(o, "x")),
      y: num(acc(o, "y")),
      vis: acc(o, "visible"),
      alpha: num(acc(o, "alpha")),
    }));
  log(`开窗前 PopUpLayer 子件：${JSON.stringify(snapChildren())}`);

  const isWin = (rec) => rec.cls === "module.warehouse.house.WarehouseView";
  const isBmp = (rec) => rec.cls === "openfl.display.Bitmap";

  // ---------------------------------------------------------------- 开窗 + 逐帧
  const frames = [];
  const record = (tag) => {
    const recs = snapChildren();
    frames.push({ tag, recs });
    const win = recs.find(isWin);
    const bmp = recs.find(isBmp);
    log(`[${tag}] win=${win ? `x=${win.x} y=${win.y} vis=${win.vis} alpha=${win.alpha}` : "无"}` +
      ` bmp=${bmp ? `x=${bmp.x} y=${bmp.y} vis=${bmp.vis} alpha=${bmp.alpha}` : "无"}` +
      ` 子件数=${recs.length}`);
  };

  btn.dispatchEvent(new MouseEvent("click"));

  // ModuleWarehouse 是 loadLater 懒加载（FarmApplication 的模块链：首次
  // MSG_SHOW_WAREHOUSE 只触发模块下载，onModuleLoadSuccess 才注册
  // WarehouseController 并补发被存起的 _loadEvent——窗口在补发里开）。
  // 第一跳的等待必须留真实时间给假 HTTP 交付，泵帧只是让引导态收尾。
  const waitFor = async (pred, ms) => {
    const deadline = now() + ms;
    while (now() < deadline) {
      if (pred()) return true;
      await sleep(40);
      visual.pump(1);
    }
    return pred();
  };
  const layerHas = (cls) => (layer.__children || []).some((o) => o.__class__ && o.__class__.__name__ === cls);
  const opened1 = await waitFor(() => layerHas("module.warehouse.house.WarehouseView"), 120000);
  log(`第一跳（懒加载后补发开窗）：${opened1 ? "WarehouseView 已进 PopUpLayer" : "超时未见窗"}`);
  if (!opened1) {
    log("VERDICT: FAIL 模块加载/首开未完成（记录见上）");
    return 1;
  }
  // 等第一开的 Move.In 效果跑完（位图消失、真窗显形），再等 Move.Out 走完
  const bmpGone = await waitFor(() => !layerHas("openfl.display.Bitmap"), 30000);
  log(`第一开效果结束（位图消失）：${bmpGone}`);

  // 关窗（真链路：TitleWindow 的 closeButton CLICK → close() → Event.CLOSE →
  // PopUpLayer._CLOSE → removePopUp → Move.Out），等窗移出 PopUpLayer
  let win = (layer.__children || []).find((o) => o.__class__ && o.__class__.__name__ === "module.warehouse.house.WarehouseView");
  let closeBtn = null;
  walk(win, (o) => {
    if (!closeBtn && o.__class__ && o.__class__.__name__ === "CloseButton") closeBtn = o;
  }, 0);
  log(`关闭按钮在窗子树：${closeBtn ? "是" : "否"}`);
  if (!closeBtn) {
    log("VERDICT: FAIL 关闭按钮定位失败，无法做第二跳同步开窗对拍");
    return 1;
  }
  closeBtn.dispatchEvent(new MouseEvent("click"));
  const closed = await waitFor(() => !layerHas("module.warehouse.house.WarehouseView"), 30000);
  log(`关窗完成（窗移出 PopUpLayer）：${closed}`);
  if (!closed) {
    log("VERDICT: FAIL 关窗未完成，无法做第二跳同步开窗对拍");
    return 1;
  }

  // ---------------------------------------------------------------- 第二跳：同步开窗逐帧对拍
  // 第二次点击：模块已加载（trigger 监听已摘），MSG_SHOW_WAREHOUSE 同步
  // 落到 WarehouseController → Move.In 在点击处理器里同步起效——帧 0 即
  // TweenLite.from 的 immediateRender 起点（位图 y=84 alpha=0），无损捕捉。
  btn.dispatchEvent(new MouseEvent("click"));
  record("click+0");

  // 0.3s @24fps ≈ 7.2 帧；泵 14 帧覆盖效果全程 + 收尾后两帧
  for (let i = 1; i <= 14; i++) {
    visual.pump(1);
    record(`pump${i}`);
  }

  // ---------------------------------------------------------------- 判定
  // 开窗必须在点击同步链里发生（原版 addPopUp 同步），泵完必见 WarehouseView
  const winSeen = frames.some((f) => f.recs.some(isWin));
  assert(winSeen, "点击后 PopUpLayer 里出现 WarehouseView");

  // 位图轨迹：首个有位图的帧起，直到位图消失
  const bmpFrames = frames.map((f) => ({ tag: f.tag, bmp: f.recs.find(isBmp) })).filter((f) => f.bmp);
  assert(bmpFrames.length > 0, `快照位图出现在效果窗口（${bmpFrames.length} 帧）`);
  if (bmpFrames.length > 0) {
    const first = bmpFrames[0].bmp;
    assert(first.x === 180, `位图首帧 x=${first.x}（期望 180：centerPopUp 后 x/y 拷贝成功）`);
    const anyX0 = bmpFrames.some((f) => f.bmp.x === 0);
    assert(!anyX0, `全程无 (0,y) 帧（左上角幽灵——修复目标）`);
    const yStart = bmpFrames[0].bmp.y;
    const yEnd = bmpFrames[bmpFrames.length - 1].bmp.y;
    assert(yStart >= 80 && yStart <= 88, `位图 y 起点 ${yStart}（期望 84 = 54+Move.distance 30）`);
    assert(Math.abs(yEnd - 54) < 0.6, `位图 y 终值 ${yEnd}（期望 54 居中）`);
    const yMonotoneDown = bmpFrames.every((f, i) => i === 0 || f.bmp.y <= bmpFrames[i - 1].bmp.y + 1e-9);
    assert(yMonotoneDown, `位图 y 单调下滑（84→54）`);
    const aEnd = bmpFrames[bmpFrames.length - 1].bmp.alpha;
    assert(Math.abs(aEnd - 1) < 0.02, `位图 alpha 终值 ${aEnd}（期望 1）`);
  }

  // 真窗轨迹：全程 x=180 y=54；位图在场时 visible=false；位图消失后显形
  const winFrames = frames.map((f) => ({ tag: f.tag, win: f.recs.find(isWin) })).filter((f) => f.win);
  if (winFrames.length > 0) {
    const winXY = winFrames.every((f) => f.win.x === 180 && f.win.y === 54);
    assert(winXY, `真窗全程 x=180 y=54（centerPopUp 落点不动摇）`);
    const whileBmp = winFrames.filter((f) => frames.find((fr) => fr.tag === f.tag).recs.some(isBmp));
    const hiddenWhileBmp = whileBmp.every((f) => f.win.vis === false);
    assert(whileBmp.length === 0 || hiddenWhileBmp, `位图在场期间真窗 visible=false（${whileBmp.length} 帧）`);
    const lastTags = winFrames.slice(-2);
    const shownAfter = lastTags.some((f) => f.win.vis === true);
    assert(shownAfter, `效果结束真窗显形（visible=true）`);
  }

  log(bmpFrames.length > 0
    ? `位图轨迹：` + bmpFrames.map((f) => `(${f.bmp.x},${f.bmp.y},a=${f.bmp.alpha})`).join(" ")
    : "位图轨迹：无");
  log(`VERDICT: ${failures === 0 ? "PASS 开窗快照位图从居中位 (180,84) 滑入，无左上角幽灵" : `FAIL ${failures} 项`}`);
  return failures === 0 ? 0 : 1;
}
