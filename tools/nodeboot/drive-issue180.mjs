// drive-issue180 —— issue #180「背包种子图偏格子右下」的坐标级探针
// （nodeboot --drive 专用，与 boot 同进程同 globalThis，驱动契约同
// drive-chain9.mjs 头注）。视觉连拍基线只能证明「画面变了/不变」，这条
// 探针直接量坐标：PackItem 瓦片里 MaterialProxy 的 childObjcet（种子
// 剪辑 Crop_2_Seed）在素材库异步 attach 之后，width/height 必须非 0、
// 且 x/y 精确落在 (格子-内容)/2 居中算式上——修复前 width==0 的量尺寸
// 短路会把 x/y 冻结在 (_w/2,_h/2)（种子沉到格子右下，真机实测）；
// 修复后 afterAttach 在 attach 后读真尺寸补定位。
//
// 链路：钉舞台鼠标（MyBagView.adjustPosition 居中读 stage.mouseX，
// nodeboot 无真鼠标不钉落画布外，bag-plant.json openBag 步同款）→
// 点 ToolBar._tools[5]（TOOL_PACK=5）开背包 → 等 PackItem 瓦片出现
// （repertory/getUserSeed fixture：白萝卜 cId=2 种子 16 粒）→ 全程
// 采样 m_material.childObjcet 的 width/height/x/y：种子 swf 非预载、
// 首用异步拉起（#139 注册的 shim 类同步短路返回在先、时间轴 attach 在
// 后），真实时序窗口里应先见到 width==0 的初始态，再在 attach 后见到
// 非 0 尺寸 + 居中坐标。

export default async function drive(ctx) {
  const g = globalThis;
  const { sleep } = ctx;
  const log = (...a) => console.log("[drive180]", ...a);
  let failures = 0;
  const assert = (ok, msg) => {
    log((ok ? "OK   " : "FAIL ") + msg);
    if (!ok) failures++;
  };

  const hd = g.__openflFarmDrive;
  if (!hd || !hd.stage) {
    log("FAIL __openflFarmDrive 句柄缺失（shim/Harness.hx 未生效？）");
    return 1;
  }
  const MouseEvent = hd.MouseEvent;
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
  const waitFor = async (pred, ms) => {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      if (pred()) return true;
      await sleep(50);
    }
    return pred();
  };

  const toolBar = findByClassName("module.uitools.widgets.ToolBar")[0];
  assert(toolBar != null, "启动后显示树里有 ToolBar");
  if (!toolBar) return 1;

  // 钉舞台鼠标再点背包（bag-plant.json openBag 步同款：adjustPosition
  // 读 stage.mouseX 居中，不钉背包条落画布外——本探针不截图，但瓦片
  // 挂上列表的链路不依赖视觉，钉鼠标只为走真实开包链）
  stage.__mouseX = 430;
  stage.__mouseY = 300;
  toolBar._tools[5].dispatchEvent(new MouseEvent("click"));
  log("-- 点开背包（TOOL_PACK=5），等 PackItem 瓦片");

  const itemsReady = await waitFor(() => findByClassName("module.warehouse.bag.PackItem").length > 0, 10000);
  assert(itemsReady, "背包瓦片出现（repertory/getUserSeed fixture 白萝卜 16 粒）");
  if (!itemsReady) return failures;

  const item = findByClassName("module.warehouse.bag.PackItem")[0];
  const proxy = item.m_material;
  assert(proxy != null, "PackItem.m_material（MaterialProxy）已建");
  if (!proxy) return failures;
  log(`   格子尺寸 _w=${proxy._w} _h=${proxy._h}`);

  // 采样种子剪辑：width/height/x/y 的时间线。异步窗口内 width==0 是
  // 初始证据（能采到更好，采不到不强求——库 load 可能快过采样节拍，
  // 判定锚在终态坐标上）
  let sawZeroWidth = false;
  let finalSample = null;
  const sample = () => {
    const c = proxy.childObjcet;
    if (!c) return null;
    return { width: c.width, height: c.height, x: c.x, y: c.y,
      cls: c.__class__ ? c.__class__.__name__ : "?" };
  };
  const t0 = Date.now();
  while (Date.now() - t0 < 8000) {
    const s = sample();
    if (s) {
      if (s.width === 0) sawZeroWidth = true;
      if (s.width > 0) { finalSample = s; break; }
    }
    await sleep(30);
  }
  const child = proxy.childObjcet;
  assert(child != null, "MaterialProxy.childObjcet 已挂（种子剪辑实例）");
  if (!child) return failures;
  log(`   childObjcet 类：${child.__class__ ? child.__class__.__name__ : "?"}`);

  assert(finalSample != null && finalSample.width > 0,
    `种子剪辑尺寸非 0（width=${finalSample && finalSample.width} height=${finalSample && finalSample.height}）——修复前 attach 前量尺寸恒 0`);
  log(`   异步窗口证据：${sawZeroWidth ? "采到过 width==0 初始态（异步首用窗口实证）" : "未采到 width==0（库加载快过采样节拍，不影响终态判定）"}`);
  if (!finalSample) return failures;

  // 终态坐标判定：x=(格宽-内容宽)/2、y=(格高-内容高)/2，浮点容差 0.5px。
  // 修复前 x 冻结在 _w/2（width 按 0 算的居中结果），与真居中差 width/2
  const expectX = (proxy._w - finalSample.width) / 2;
  const expectY = (proxy._h - finalSample.height) / 2;
  log(`   终态：x=${finalSample.x} y=${finalSample.y}（期望 x=${expectX} y=${expectY}；`
    + `病灶值 x=${proxy._w / 2} y=${proxy._h / 2}）`);
  assert(Math.abs(finalSample.x - expectX) < 0.5,
    `x 精确居中（|${finalSample.x} - ${expectX}| < 0.5）`);
  assert(Math.abs(finalSample.y - expectY) < 0.5,
    `y 精确居中（|${finalSample.y} - ${expectY}| < 0.5）`);
  // 反证病灶：若 width 非 0 而坐标仍是 (_w/2,_h/2)，说明量尺寸时 width
  // 还是 0（修复未生效）——只对「非退化方形居中巧合」有判别力，作软证据
  const degenerate = Math.abs(finalSample.width - proxy._w) < 0.5 && Math.abs(finalSample.height - proxy._h) < 0.5;
  if (!degenerate) {
    assert(Math.abs(finalSample.x - proxy._w / 2) > 0.5 || Math.abs(finalSample.y - proxy._h / 2) > 0.5,
      `坐标不在病灶值 (_w/2,_h/2)=(${proxy._w / 2},${proxy._h / 2}) 上（修复前冻结点）`);
  } else {
    log("   注：内容尺寸≈格子尺寸，病灶值与真居中退化重合，本条不具判别力");
  }

  log(failures === 0 ? "探针全绿" : `探针 ${failures} 处红`);
  return failures === 0 ? 0 : 1;
}
