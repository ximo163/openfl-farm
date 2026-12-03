// drive-giftchain —— issue #125「新手礼包链」本地全链驱动（nodeboot --drive
// 专用，与 boot 同进程同 globalThis，经 shim.Harness 挂的 __openflFarmDrive
// 句柄拿 stage 与 MouseEvent——构建产物把 Haxe 类全关进 lime 的 IIFE 闭包，
// node 侧够不到 openfl.events.* 构造器，drive-chain9.mjs 头注同述）。CI
// web-smoke 只等 __openflFarmReady 不点鼠标（harness/smoke.mjs），#125 的
// 引导关闭→礼包弹窗→确认领取链证据在这里补。
//
// 链路与出处（断言面全部按 legacy PHP echo 与反编译客户端逐字）：
//  1 引导翻页：user-run fixture welcome=1 → WelcomeController.onStartupData
//     → WelcomeView.showNewGuide 加载 help.swf（HelpGuideWiring 接帧脚本）。
//     依次真实点击 page1..page4 的 nextButton（SimpleButton 实例）：页内
//     frame1 把 CLICK 转发成裸串 "nextButtonClick"（不冒泡，但 MainTimeline
//     的监听直接挂在页对象上，page*_*.as:23-26 + MainTimeline.as:35-39），
//     nextClick 按 currentTarget 逐页切 visible（MainTimeline.as:48-71，
//     page4→page5 后五页分支尽、再无前进）。
//  2 关引导：真实点击第 5 页 closeButton2——page5_1.as:28 派发
//     `new Event("closeEvent", true)`，bubbles=true 是全引导唯一冒泡点
//     （直派 closeEvent 不算真实链，issue #125 点名「真实点击……走真关闭链」）
//     → WelcomeView.as:66 onGuideFinished → app.dispatchEvent(
//     Consts.MSG_ACCEPT_NEW_GIFT) → UIController.as:343-346 onAcceptNewGift
//     → UIToolsModel.as:379-392 loadEveryDayGift → mync 请求
//     mod=Feast&act=getPackageList（CMD_GET_EVERYDAY_GIFT，CommandDefs）。
//  3 弹窗：应答按 feast_getpackagelist.php:5-7 taskid==0 新手分支 echo 逐字
//     （fixtures/mync-Feast-getPackageList.json；uid=1 快照 taskid=0、uname
//     'admin'，legacy/snapshot/initialized.sql）→ ShortcutBar.as:237-247
//     onEverydayGiftLoaded 补 big=false + confirmHandler → openWindow(
//     Consts.WINDOW_NAME_GIFT) → GiftWindow 真身（issue #125 翻译）进树：
//     title 新手礼包、direction 含「亲爱的用户admin」、两条 GiftItem 标签
//     「化肥×4」（eType 3 TOOL eParam 1，GetCropID.as:44-58）「番茄×2」
//     （eType 1 SEED crops[7] 番茄，nc_data.php:6026）。
//  4 确认：真实点击 confirmButton → GiftWindow.as:317-325 confirmButtonClick
//     （close() + _confirmHandler()）→ ShortcutBar giftWindowConfirmHandler
//     → acceptGifts → mync 请求 mod=Feast&act=getPackage（应答 fixture 按
//     feast_getpackage.php:16 die 逐字，vipItem 是 [] 与 list 的 "" 形状不同
//     属原文）；close() 同时派 Event.CLOSE → PopUpLayer._CLOSE → removePopUp
//     → 窗口离树（UIController.onDayGiftAcceptedByServer 只归集奖励不重开
//     窗——onLevelUpGiftAccepted 重开是升级链，与本链无关）。
// 每步都断言 myncLog（nodeboot --drive 的 ctx 契约）里出现对应请求、显示树/
// 模型真的变了；全程 nodeboot 的 uncaughtException/缺失资源兜底照常生效。

export default async function giftchain(ctx) {
  const g = globalThis;
  const { myncLog, sleep } = ctx;
  const log = (...a) => console.log("[drive-gift]", ...a);
  let failures = 0;
  const assert = (ok, msg) => {
    log((ok ? "OK   " : "FAIL ") + msg);
    if (!ok) failures++;
  };

  // shim.Harness 挂的驱动句柄（见其头注）：产物把类关进 IIFE 闭包，node 侧
  // 只有这里能拿到 stage 与 MouseEvent 构造器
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
  // 类匹配走 __class__.__name__（bundle 闭包外拿不到类对象本身）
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
  // Haxe 的 var x(get,set) 在 js 产物里是 get_x()/set_x() 访问器方法（chain9
  // 的 it.get_index() 先例），default/null 或普通字段是裸 prop（同例
  // c.parent）——读属性两形并容
  const readProp = (o, name) => {
    if (o == null) return undefined;
    const m = o["get_" + name];
    if (typeof m === "function") return m.call(o);
    return o[name];
  };
  const clickOn = (o) => o.dispatchEvent(new MouseEvent("click"));

  // act 精确匹配：「act=getPackage」是「act=getPackageList」的前缀子串，
  // includes 直判会把 list 请求当成 package 请求（首次写驱动时踩中）
  const actRe = (act) => new RegExp("[?&]act=" + act + "([&]|$)");
  const reqFor = (act) => myncLog.find((r) => r.url.includes("mod=Feast") && actRe(act).test(r.url));
  const awaitReq = (act, ms) => waitFor(() => reqFor(act) != null, ms);

  // ---------------------------------------------------------------- 1 引导翻页
  log("-- 引导：等 help0316_fla.MainTimeline 出现（welcome=1 自动弹引导）");
  const tlSeen = await waitFor(() => {
    const tl = findByClassName("help0316_fla.MainTimeline")[0];
    return tl && tl.page1 && tl.page1.nextButton && tl.page5 && tl.page5.closeButton2;
  }, 20000);
  assert(tlSeen, "引导时间轴挂树且五页按钮字段就绪（HelpGuideWiring 帧脚本接线后）");
  if (!tlSeen) return 1;
  const tl = findByClassName("help0316_fla.MainTimeline")[0];
  assert(readProp(tl.page1, "visible") === true && readProp(tl.page2, "visible") === false,
    "起始 page1 显、page2 隐（MainTimeline.frame1 切页初态）");

  // 逐页真实点击 nextButton：SimpleButton 上直派 CLICK —— 页内 frame1 的监听
  // 把它转发成 "nextButtonClick"，MainTimeline 监听挂在页对象上（不依赖冒泡）
  for (const n of [1, 2, 3, 4]) {
    const page = tl["page" + n];
    clickOn(page.nextButton);
    await sleep(150);
    assert(readProp(tl["page" + (n + 1)], "visible") === true,
      `点击 page${n}.nextButton 后 page${n + 1} 显（MainTimeline.nextClick 按 currentTarget 分支）`);
  }

  // ---------------------------------------------------------------- 2 关引导
  log("-- 关引导：真实点击 page5.closeButton2（bubbles=true 冒泡点，全链唯一入口）");
  clickOn(tl.page5.closeButton2);
  const listReq = await awaitReq("getPackageList", 8000);
  assert(listReq, "发出 mync mod=Feast&act=getPackageList（closeEvent → MSG_ACCEPT_NEW_GIFT → loadEveryDayGift）");
  if (listReq) {
    log("   请求：", reqFor("getPackageList").url.replace(/\s+/g, " ").slice(0, 140));
  }

  // ---------------------------------------------------------------- 3 弹窗内容
  log("-- 弹窗：等 common.view.window.GiftWindow 真身进树");
  const winSeen = await waitFor(() => findByClassName("common.view.window.GiftWindow").length > 0, 8000);
  assert(winSeen, "GiftWindow 进显示树（onEverydayGiftLoaded → openWindow(WINDOW_NAME_GIFT)）");
  if (!winSeen) return failures === 0 ? 0 : 1;
  const win = findByClassName("common.view.window.GiftWindow")[0];

  assert(readProp(win, "title") === "新手礼包",
    `窗标题「新手礼包」（feast_getpackagelist.php echo title；实测 ${JSON.stringify(readProp(win, "title"))}）`);
  const dirHtml = String(readProp(win.directionTextField, "htmlText") || "");
  assert(dirHtml.includes("亲爱的用户admin"),
    "direction 含「亲爱的用户admin」（echo 模板 + uid=1 快照 uname；vip=0 时 vipText 不进 direction）");

  const items = findByClassName("common.view.window.GiftItem");
  const labels = items.map((it) => String(readProp(it._label, "text") || ""));
  log("   GiftItem 标签：", JSON.stringify(labels));
  assert(items.length === 2, `giftList 恰两条 GiftItem（item 数组恰两条；实测 ${items.length}）`);
  assert(labels.includes("化肥×4"), "第一条标签「化肥×4」（eType 3 TOOL eParam 1 化肥 + eNum 4）");
  assert(labels.includes("番茄×2"), "第二条标签「番茄×2」（eType 1 SEED crops[7] 番茄 + eNum 2）");
  const vipItemsInWin = items.filter((it) => {
    for (let p = it.parent; p; p = p.parent) if (p === win.vipGiftList) return true;
    return false;
  });
  assert(vipItemsInWin.length === 0 && readProp(win.vipGiftList, "visible") === false,
    "VIP 列不出且隐藏（vipItem 是 JSON 空串 \"\"，GiftWindow.as:433 is Array 判 false）");

  // ---------------------------------------------------------------- 4 确认领取
  log("-- 确认：真实点击 confirmButton（close + confirmHandler → getPackage）");
  let closeFired = false;
  win.addEventListener("close", () => { closeFired = true; });
  clickOn(win.confirmButton);
  assert(closeFired, "confirmButtonClick 同步派 Event.CLOSE（GiftWindow.as:317-325 close()）");
  const pkgReq = await awaitReq("getPackage", 8000);
  assert(pkgReq, "发出 mync mod=Feast&act=getPackage（giftWindowConfirmHandler → acceptGifts）");
  if (pkgReq) {
    log("   请求：", reqFor("getPackage").url.replace(/\s+/g, " ").slice(0, 140));
  }
  // close() → PopUpLayer._CLOSE → removePopUp（EffectManager.Out 播完
  // removedEffectEnd 才 removeChild——非 visual 模式 rAF 连泵，数秒内完成）；
  // onDayGiftAcceptedByServer 只归集奖励不重开窗，离树即终态
  const gone = await waitFor(() => win.parent == null, 8000);
  assert(gone, "窗口关闭离树（PopUpLayer removePopUp 收尾，无重开）");

  log(failures === 0 ? "[drive-gift] 全链 PASS：引导关闭→礼包弹窗→确认领取" : `[drive-gift] ${failures} 个断言失败`);
  return failures === 0 ? 0 : 1;
}
