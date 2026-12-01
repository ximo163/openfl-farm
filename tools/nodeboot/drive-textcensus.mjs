// drive-textcensus —— issue #110 附带调研（fillTextCalls 75→32 漂移）：引导
// 完成后普查显示树上全部 TextField（文本内容/可见性/alpha/世界坐标/出屏判定/
// 渲染层脏标记），给「哪 43 笔 fillText 没了」提供现状证据。一次性诊断工具，
// 不改产品行为。引导协议抄自 drive-floatprobe.mjs（同一份 BOOT 常量）。
//
// 用法：
//   haxe -cp tools -lib format -js export/scenario-gate/visual-boot.js -main ScenarioVisual
//   node tools/nodeboot/nodeboot.mjs --drive tools/nodeboot/drive-textcensus.mjs \
//        --visual --drive-timeout 120 --timeout 60

export default async function probe(ctx) {
  const { sleep, net, realDateNow } = ctx;
  const now = realDateNow || Date.now;
  const log = (...a) => console.log("[textcensus]", ...a);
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
  const num = (v) => typeof v === "number" ? Number(v.toFixed(1)) : v;

  const BOOT_POLL_MS = 25;
  const BOOT_IDLE_STREAK = 24;
  const REAL_IDLE_BEFORE_PUMP_MS = 200;
  let streak = 0;
  let lastMuts = net.mutations;
  let lastActivityAt = now();
  while (!globalThis.__openflFarmReady || streak < BOOT_IDLE_STREAK) {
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
  }
  log(`引导完成（泵 ${visual.stats().pumpedFrames} 帧）fillTextCalls=${visual.stats().fillTextCalls}`);

  const hd = globalThis.__openflFarmDrive;
  const stage = hd.stage;
  const walk = (o, fn, depth) => {
    if (!o || depth > 60) return;
    fn(o);
    for (const k of o.__children || []) walk(k, fn, depth + 1);
  };

  // 每帧渲染路径（openfl CanvasRenderer 每帧全量重绘）：可见 TextField 每帧
  // 都该产一笔 fillText。普查树上 TextField 的可见性/文本/世界坐标。
  const fields = [];
  walk(stage, (o) => {
    const cn = o.__class__ ? o.__class__.__name__ : "";
    if (!/TextField/.test(cn) && typeof acc(o, "text") !== "string") return;
    const text = acc(o, "text");
    if (typeof text !== "string") return;
    // 世界坐标与可见性链
    let wx = 0, wy = 0, anyInvisible = false, alphaAcc = 1, chain = [];
    for (let p = o; p; p = p.parent) {
      wx += acc(p, "x") || 0;
      wy += acc(p, "y") || 0;
      const sx = acc(p, "scaleX");
      const v = acc(p, "visible");
      if (v === false) anyInvisible = true;
      const a = acc(p, "alpha");
      if (typeof a === "number") alphaAcc *= a;
      chain.unshift(p.__class__ ? p.__class__.__name__.split(".").pop() : "?");
    }
    fields.push({
      text: text.slice(0, 40),
      len: text.length,
      visible: !anyInvisible,
      visSelf: acc(o, "visible"),
      alpha: Number(alphaAcc.toFixed(2)),
      wx: num(wx), wy: num(wy),
      w: num(acc(o, "width")), h: num(acc(o, "height")),
      chainTail: chain.slice(-3).join("<"),
    });
  }, 0);

  const vis = fields.filter((f) => f.visible && f.len > 0 && f.alpha > 0);
  const invis = fields.filter((f) => !(f.visible && f.len > 0 && f.alpha > 0));
  log(`TextField 总数=${fields.length}；可见有文本=${vis.length}；不可见/空=${invis.length}`);
  log("-- 可见有文本（世界坐标粗算，未含缩放）：");
  for (const f of vis) {
    log(`  「${f.text}」@(${f.wx},${f.wy}) ${f.w}×${f.h} a=${f.alpha} ← ${f.chainTail}`);
  }
  log("-- 不可见/空（前 25 条）：");
  for (const f of invis.slice(0, 25)) {
    log(`  「${f.text}」len=${f.len} visSelf=${f.visSelf} a=${f.alpha} @(${f.wx},${f.wy}) ← ${f.chainTail}`);
  }

  // fillTextCalls 与「可见有文本」数的比例：若渲染逐帧重绘全部可见文本，
  // 比值应≈泵帧数（140 帧量级）；比值远小说明脏标记裁剪或文本根本没进渲染。
  const calls = visual.stats().fillTextCalls;
  const pumped = visual.stats().pumpedFrames;
  log(`fillTextCalls=${calls} pumpedFrames=${pumped} 可见文本=${vis.length}` +
    ` → 比例 calls/帧=${(calls / pumped).toFixed(2)} calls/可见文本=${vis.length ? (calls / vis.length).toFixed(1) : "-"}`);
  return 0;
}
