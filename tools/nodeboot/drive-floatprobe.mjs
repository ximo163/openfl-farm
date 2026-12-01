// drive-floatprobe —— issue #110 收获飘字回归定位探针（nodeboot --drive --visual
// 专用，一次性诊断工具，不改产品行为）。收获应答落地后逐泵打印 FloatingLayer
// 子件清单（类名/x/y/visible/alpha/宽高等），逐帧回答四个问题：
//   1. HarvestAnimation 实例创建了没有（Type.createInstance 反射链）；
//   2. 挂上浮动层了没有（floatingOpen 的 addChild 到没到）；
//   3. 坐标在哪（localToGlobal 落点、舞台变换链、出屏判定）；
//   4. y 逐帧动没动（ENTER_FRAME 帧驱动 onTimer 是否在跑）。
//
// 读值口径（v2 教训，别犯）：Haxe js 产物的 openfl 属性（x/y/visible/alpha/
// width/height/TextField.text）全是 get_x()/set_x() 存取器对，实例上没有
// x/y 物理字段——裸 o.x 恒 undefined。统一走 acc()（存取器优先、物理字段
// 兜底）；自家 Haxe 类的普通字段（_currentValue/childObjcet/_loaded/m_ctrl）
// 才是物理字段可直读。
//
// 原型补丁（start/setContent/onTimer/set_text/end）只包计数与异常捕获再原样
// 上抛——既不吞错也不改行为；uncaughtErrorEvents 开启时监听器异常被吞进
// __handleError（本构建实测 __enabled=true），补丁是第一手证据的唯一拿法
//（构建产物把类关进 lime IIFE，类对象经 FloatControl 注册表 m_lib 拿——
// 原版类注册表本来就是 Class 引用的持有者）。start 钩子在 orig 之前包实例的
// set_x/set_y：payload 落点（FloatingBase.start 的 x/y 写）逐笔记录。
//
// 用法：
//   haxe -cp tools -lib format -js export/scenario-gate/visual-boot.js -main ScenarioVisual
//   node tools/nodeboot/nodeboot.mjs --drive tools/nodeboot/drive-floatprobe.mjs \
//        --visual --drive-timeout 180 --timeout 60
// 输出全部走 [floatprobe] 前缀；末段 VERDICT 给出四候选的逐个结论。

export default async function probe(ctx) {
  const { myncLog, sleep, net, realDateNow } = ctx;
  const now = realDateNow || Date.now;
  const log = (...a) => console.log("[floatprobe]", ...a);
  const visual = globalThis.__openflFarmVisual;
  if (!visual) {
    log("FAIL 需要 --visual（本探针靠虚拟泵逐帧观察）");
    return 1;
  }

  // Haxe js 存取器读值：get_<prop>() 优先，物理字段兜底，皆无则 undefined
  const acc = (o, prop) => {
    if (o == null) return undefined;
    const g = o[`get_${prop}`];
    if (typeof g === "function") {
      try { return g.call(o); } catch { return "<err>"; }
    }
    return o[prop];
  };
  const num = (v) => typeof v === "number" ? Number(v.toFixed(2)) : v;

  // ---------------------------------------------------------------- 引导
  const BOOT_POLL_MS = 25;
  const BOOT_IDLE_STREAK = 24;
  const REAL_IDLE_BEFORE_PUMP_MS = 200;
  let streak = 0;
  let lastMuts = net.mutations;
  let lastActivityAt = now();
  let rounds = 0;
  while (!globalThis.__openflFarmReady || streak < BOOT_IDLE_STREAK) {
    ++rounds;
    await sleep(BOOT_POLL_MS);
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
    if (rounds % 400 === 0) {
      log(`引导 ${rounds} 轮未完成：inFlight=${net.inFlight} muts=${muts} ready=${globalThis.__openflFarmReady}`);
    }
  }
  log(`引导完成（泵 ${visual.stats().pumpedFrames} 帧）`);

  const hd = globalThis.__openflFarmDrive;
  if (!hd || !hd.stage) {
    log("FAIL __openflFarmDrive 句柄缺失");
    return 1;
  }
  const stage = hd.stage;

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

  // ---------------------------------------------------------------- 层与注册表
  const floatingLayer = findByClassName("framework.layers.FloatingLayer")[0];
  log(`FloatingLayer 在树：${floatingLayer ? "是" : "否"}`);
  if (!floatingLayer) {
    log("VERDICT: FloatingLayer 缺失——断点在建层链（FarmStage.createLayerControls）");
    return 1;
  }
  const chainOf = (o) => {
    const out = [];
    for (let p = o; p; p = p.parent) {
      out.push(`${p.__class__ ? p.__class__.__name__ : "?"}(x=${num(acc(p, "x"))},y=${num(acc(p, "y"))},sx=${num(acc(p, "scaleX"))},sy=${num(acc(p, "scaleY"))},vis=${acc(p, "visible")},alpha=${num(acc(p, "alpha"))})`);
    }
    return out.join(" ← ");
  };
  log(`FloatingLayer 变换链：${chainOf(floatingLayer)}`);
  log(`stage: stageWidth=${acc(stage, "stageWidth")} stageHeight=${acc(stage, "stageHeight")}` +
    ` scaleX=${num(acc(stage, "scaleX"))} scaleY=${num(acc(stage, "scaleY"))}`);
  log(`uncaughtErrorEvents.__enabled=${stage.__uncaughtErrorEvents && stage.__uncaughtErrorEvents.__enabled}` +
    "（true=监听器异常被吞进 __handleError，createInstance 失败可无迹可循）");

  const ctrl = floatingLayer.m_ctrl;
  log(`FloatControl: ${ctrl ? "在" : "缺"} m_lib=${ctrl && ctrl.m_lib ? "非空" : "null"}`);
  const cls = ctrl && ctrl.m_lib && ctrl.m_lib["HarvestAnimation"];
  log(`注册表 m_lib["HarvestAnimation"]：${typeof cls}${cls && cls.__name__ ? " __name__=" + cls.__name__ : ""}`);
  if (!cls) {
    log("VERDICT: FloatControl 注册表里没有 HarvestAnimation——断点在 FarmStage 注册链");
    return 1;
  }

  // 候选 a 直证：注册表里的类对象空转一次构造（Type.createInstance 的同路径）
  try {
    const t = new cls(ctrl.m_msgCenter);
    log(`CTOR 空转构造：成功（${t.__class__ && t.__class__.__name__}，子件 ${(t.__children || []).length} 个）`);
  } catch (e) {
    log(`CTOR 空转构造：抛异常 ${e && e.message}`);
    log((e && e.stack || "").split("\n").slice(0, 8).join("\n"));
  }

  // FLOATING_OPEN 全量记账：金币/经验附属飘字（AddMoney/AddExp，固定坐标
  // x=100/240 y=60/17——PersonInfo.as:506/518）到底发没发。包实例级 open
  //（ctrl 是单例长对象，调用全经它）
  const floatOpens = [];
  const origOpen = ctrl.open;
  ctrl.open = function (name, fid, data) {
    const d = data || {};
    floatOpens.push(name);
    log(`FLOATING_OPEN ${name} fid=${fid} x=${JSON.stringify(d.x)} y=${JSON.stringify(d.y)}` +
      ` text=${JSON.stringify(d.text)} value=${JSON.stringify(d.value)}`);
    return origOpen.apply(this, arguments);
  };

  // ---------------------------------------------------------------- 原型补丁
  const counts = { start: 0, setContent: 0, onTimer: 0, set_text: 0, end: 0, thrown: 0 };
  const ySeq = [];
  const xyWrites = [];
  const patch = (m, hook) => {
    const orig = cls.prototype[m];
    if (typeof orig !== "function") {
      log(`补丁未中：原型上没有 ${m}（DCE 或方法被内联？）`);
      return;
    }
    cls.prototype[m] = function (...args) {
      counts[m]++;
      try {
        const r = orig.apply(this, args);
        if (hook) hook(this, args);
        return r;
      } catch (e) {
        counts.thrown++;
        log(`THROW ${m}: ${e && e.message} :: ${(e && e.stack || "").split("\n")[1] || ""}`);
        throw e;
      }
    };
  };
  // start 钩子：先包实例级 set_x/set_y（FloatingBase.start 的落点写走
  // openfl DisplayObject 的存取器，实例级补丁先于原型查找命中），再放行 orig
  patch("start", null);
  const origStartPatched = cls.prototype.start;
  cls.prototype.start = function (...args) {
    const data = args[0] || {};
    log(`start 进入：payload text=${JSON.stringify(data.text)} type=${JSON.stringify(data.type)}` +
      ` cId=${JSON.stringify(data.cId)} x=${JSON.stringify(data.x)} y=${JSON.stringify(data.y)}`);
    const self = this;
    for (const prop of ["x", "y"]) {
      const origSet = self[`set_${prop}`];
      if (typeof origSet === "function" && !self.__fpWrapped) {
        // 实例级覆写在 orig start 前装好（两属性同一实例只包一次）
      }
    }
    if (!self.__fpWrapped) {
      self.__fpWrapped = true;
      for (const prop of ["x", "y"]) {
        const origSet = self[`set_${prop}`];
        if (typeof origSet === "function") {
          self[`set_${prop}`] = function (v) {
            xyWrites.push(`${prop}=${JSON.stringify(v)}`);
            return origSet.call(this, v);
          };
        }
      }
    }
    return origStartPatched.apply(this, args);
  };
  patch("setContent", (self, args) => log(`setContent 调用：type=${args[0]} cId=${args[1]}`));
  patch("set_text", (self, args) => {
    log(`set_text 调用：「${args[0]}」（typeof ${typeof args[0]}）`);
    // 落笔后读回 numText 的真值
    const nt = self._numText;
    if (nt) log(`  numText 读后：text=「${acc(nt, "text")}」 x=${num(acc(nt, "x"))} y=${num(acc(nt, "y"))} w=${num(acc(nt, "width"))} h=${num(acc(nt, "height"))}`);
  });
  patch("onTimer", (self) => {
    if (ySeq.length < 400) ySeq.push({ f: visual.stats().pumpedFrames, y: num(acc(self, "y")), cv: num(self._currentValue) });
  });
  patch("end", () => log(`end 调用`));

  // ---------------------------------------------------------------- 驱动收获
  const landsView = findByClassName("module.mainScene.farmLand.FarmLandsView")[0];
  const toolBar = findByClassName("module.uitools.widgets.ToolBar")[0];
  if (!landsView || !toolBar) {
    log("FAIL 显示树里没有 ToolBar/FarmLandsView");
    return 1;
  }
  const model = () => landsView.m_controller.m_model;
  const landOf = (i) => landsView.m_items.find((it) => it.get_index() === i);
  const clickLand = (land) => {
    const kids = (land.__children || []).filter(Boolean);
    const soil = kids.find((c) => c.parent === land && c.name !== "__reclaim__"
      && !String(c.__class__ ? c.__class__.__name__ : "").match(/Crop$|Byproduct/));
    soil.dispatchEvent(new hd.MouseEvent("click"));
  };

  // 落点参考系证据：onHarvestData 的 localToGlobal 输入输出手算一遍
  //（js 无类型，鸭型 {x,y} 可走 openfl localToGlobal 的内部字段读）
  const land0 = landOf(0);
  log(`m_items[0]（地块 0 项）：x=${num(acc(land0, "x"))} y=${num(acc(land0, "y"))}` +
    ` 变换链：${chainOf(land0)}`);
  log(`landsView 变换链：${chainOf(landsView)}`);
  try {
    const probePt = landsView.localToGlobal({ x: acc(land0, "x"), y: acc(land0, "y") + 20 });
    log(`手算 localToGlobal(地块0x, 地块0y+20) = (${num(probePt.x)}, ${num(probePt.y)})`);
  } catch (e) {
    log(`手算 localToGlobal 抛异常：${e && e.message}`);
  }

  log("-- 收获：ToolHand → 点成熟地块 0");
  toolBar._tools[1].dispatchEvent(new hd.MouseEvent("click"));
  clickLand(land0);
  const waitFor = async (pred, ms) => {
    const end = now() + ms;
    while (now() < end) {
      if (pred()) return true;
      await sleep(100);
    }
    return pred();
  };
  const landed = await waitFor(() => model().m_farmlandData[0]._cropStatus === 7, 8000);
  log(`应答落地：${landed ? "cropStatus==7" : "超时未落地（链没走到——另案）"}`);
  if (!landed) return 1;
  log(`payload 落点写序列：${xyWrites.join(" ") || "（空——start 的 x/y 写没走存取器？）"}`);

  // 真实异步收尾（素材库 COMPLETE 链）落地窗口
  await sleep(400);

  // ---------------------------------------------------------------- 逐泵观察
  const goldScan = () => {
    // 全舞台扫描 0xFF9600 族金色（r>180, 90<g<200, b<110）——不依赖浮字坐标
    try {
      const img = visual.shot();
      let n = 0;
      const spots = [];
      for (let y = 0; y < img.height; y += 2) {
        for (let x = 0; x < img.width; x += 2) {
          const i = (img.width * y + x) * 4;
          const r = img.pixels[i], g = img.pixels[i + 1], b = img.pixels[i + 2], a = img.pixels[i + 3];
          if (a > 0 && r > 180 && g > 90 && g < 200 && b < 110) {
            n++;
            if (spots.length < 6) spots.push(`${x},${y}`);
          }
        }
      }
      return { n, spots };
    } catch (e) {
      return { n: -1, spots: [] };
    }
  };
  const dumpFloat = (o) => {
    const cn = o.__class__ ? o.__class__.__name__ : "?";
    const parts = [`${cn} x=${num(acc(o, "x"))} y=${num(acc(o, "y"))} vis=${acc(o, "visible")}` +
      ` alpha=${num(acc(o, "alpha"))} w=${num(acc(o, "width"))} h=${num(acc(o, "height"))} kids=${(o.__children || []).length}`];
    if (cn === "common.view.floating.HarvestAnimation") {
      const nt = o._numText;
      const mp = o._materialProxy;
      parts.push(`numText=${nt ? `在(text=「${acc(nt, "text")}」 x=${num(acc(nt, "x"))} y=${num(acc(nt, "y"))} w=${num(acc(nt, "width"))} h=${num(acc(nt, "height"))} vis=${acc(nt, "visible")} filters=${(acc(nt, "filters") || []).length})` : "null"}`);
      parts.push(`material=${mp ? `在(kids=${(mp.__children || []).length} childObjcet=${mp.childObjcet ? "在" : "null"} loaded=${mp._loaded} vis=${acc(mp, "visible")})` : "null"}`);
      try {
        const b = o.getBounds(stage);
        parts.push(`stageBounds=[${num(b.x)},${num(b.y)} ${num(b.width)}×${num(b.height)}]`);
      } catch { parts.push("stageBounds=不可达"); }
    }
    return parts.join(" ");
  };

  log("-- 逐泵观察（60 帧）：");
  let everSeen = false;
  let everMoved = false;
  let firstY = null;
  let goldMax = 0;
  let goldSpots = [];
  for (let f = 0; f < 60; f++) {
    visual.pump(1);
    const kids = (floatingLayer.__children || []).filter(Boolean);
    const floatKids = kids.filter((k) => k.__class__ && String(k.__class__.__name__).match(/Floating|Harvest/));
    if (floatKids.length) {
      everSeen = true;
      for (const k of floatKids) {
        if (k.__class__.__name__ === "common.view.floating.HarvestAnimation") {
          const ky = acc(k, "y");
          if (firstY == null) firstY = ky;
          if (typeof firstY === "number" && typeof ky === "number" && ky < firstY - 1) everMoved = true;
          const g = goldScan();
          if (g.n > goldMax) { goldMax = g.n; goldSpots = g.spots; }
          log(`F${f} ${dumpFloat(k)} goldPx=${g.n}${g.n > 0 ? " @" + g.spots.slice(0, 3).join(" ") : ""}`);
        } else {
          log(`F${f} ${dumpFloat(k)}`);
        }
      }
    } else if (f < 6 || f % 10 === 0) {
      const g = goldScan();
      if (g.n > goldMax) { goldMax = g.n; goldSpots = g.spots; }
      log(`F${f} 浮动层子件=${kids.length}（无飘字实例）goldPx=${g.n}`);
    }
  }

  // ---------------------------------------------------------------- 素材链证据
  const seedReqs = (net.recent || []).filter((s) => /Crop_2_Seed/.test(s));
  log(`net.recent 里 Crop_2_Seed 相关：${seedReqs.length ? seedReqs.join(" | ") : "（无）"}`);

  // ---------------------------------------------------------------- VERDICT
  log("-- 计数：" + JSON.stringify(counts));
  log("-- onTimer 帧序列（泵帧, y, currentValue）：" +
    ySeq.slice(0, 40).map((s) => `${s.f}:${s.y}/${s.cv}`).join(" "));
  const verdict = [];
  verdict.push(`实例创建：${counts.start > 0 ? `是（start×${counts.start}）` : "否"}`);
  verdict.push(`挂树：${everSeen ? "是" : "否"}`);
  verdict.push(`逐帧上升：${everMoved ? "是" : "否"}（onTimer×${counts.onTimer}）`);
  verdict.push(`金色像素：${goldMax > 0 ? `有（峰值 ${goldMax}@${goldSpots.slice(0, 3).join(" ")}）` : "全舞台零命中"}`);
  verdict.push(`异常抛出：${counts.thrown > 0 ? `有×${counts.thrown}` : "无"}`);
  log("VERDICT " + verdict.join("；"));
  return 0;
}
