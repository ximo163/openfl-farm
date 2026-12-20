package module.levelup;

import com.qzone.qui.managers.PopUpManager;
import common.CommonData;
import common.Session;
import common.Settings;
import entities.Player;
import entities.Seed;
import lime._internal.backend.native.NativeWindow;
import lime.ui.Window;
import module.FarmApplication;
import openfl.Lib;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.MouseEvent;
import openfl.events.UncaughtErrorEvents;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.text.TextField;
import shim.QQOutlets;
import support.AttachCapture;
import support.QQOutletCapture;
import utest.Assert;

/**
 * LevelUpWindow.createPanel 待绑壳子件接线（issue #274 write-tests 阶段，
 * 修复前全红——红因逐测试方法注释）。
 *
 * 被测是谁：升级窗的面板子件接线链。真机崩点（issue #274 logcat 顶帧）：
 * `createPanel` 在素材壳处 pending 态（levelUpUI 库在途、时间轴未挂）时裸取
 * 具名子件——`As3.childOf` 对不存在的子件返回 null（As3.hx:169-178），
 * null 上调 `.addEventListener` hxcpp 硬崩（种植/收获升级链间歇触发）。
 * 修复主轴（issue 锚死）：createPanel 的子件接线（notYellowBtn/isYellowBtn/
 * shutBtn/shareBtn 监听、levelTxt/landTxt/tipTxt 写、landHoldr/seedsHolder
 * 转场）整体挪进 `SymbolClass.afterAttach` 回调——壳时代不碰子件，attach
 * 后重放接线。
 *
 * 原版出处（legacy/decompiled/main3_v_221/scripts/module/levelup/
 * LevelUpWindow.as createPanel :368-441）：
 * - :392 levelTxt.htmlText = "<font size='尺寸'>等级</font>"（尺寸三档
 *   getLevelTxtSize :337-348：<10→73、<100→55、否则 46）；:393
 *   levelTxt.y += getLevelTxtY（:194-205：<10→-18、<100→0、否则 +10）
 * - :395-406 黄钻双按钮：isYellow() 真 → isYellowBtn visible/buttonMode +
 *   CLICK gotoYellow；假 → notYellowBtn 同款（真机崩点即 :406 非黄钻分支）
 * - :408-411 shutBtn/shareBtn buttonMode=true + CLICK closeWin/share
 * - :413-416 LAND_AND_SEEDS：landTxt.htmlText=getLandTip（:56-73 「升级后，
 *   可扩建…」）+ createLandView/createSeedsView 转场
 * - :434 ONLY_TEXT：tipTxt.htmlText=「您升级到…级了，快来分享给好友吧！」
 * - :437-439 尾部三件套：addChild(panel)、PopUpManager.addPopUp(this,true)、
 *   reportClick("share.levelUp.level_up_window_show_nc")
 * 等级→shareType 分派（checkAllReady :442-468）与档位表出处见
 * test/module/levelup/LevelUpModelTest.hx 类头。
 *
 * eval 可驱动形状（issue 完成标准 1 点名 #128/#249 同款；机制实证见
 * support/AttachCapture.hx 类头）：
 * - eval 无库，SymbolClass.bind 只留痕——`new UpdateSeedsPanel()` 等出来的
 *   空壳**就是**生产 pending 壳的 eval 等价物（无时间轴、无子件）；
 * - afterAttach 的 eval 原分支立即执行（SymbolClass.hx:586-590），AttachCapture
 *   换装逐字保持该语义并外加记录——测试用 mark/since 读「有没有登记」，
 *   注入具名子件后手动重放捕获的 fn 即「attach 后接线生效」仿真；
 * - 「人为去掉包裹即红」双保险：裸接线（修复前形态）在空壳上构造即 Null
 *   Access 崩（write-tests 探针实证崩于 LevelUpWindow.hx:364 levelTxt 写）；
 *   即便不崩，afterAttach 捕获为空——登记断言红。
 *
 * 空壳判空是**生产必需**而非测试强加：Update.landPanel/nextLandPanel 部署包
 * 缺符号（levelup.md 面板素材节，全 swf 扫描实证）——库已在而符号缺时
 * afterAttach 走 SymbolClass.hx:601-603 的立即执行兜底，fn 在永久空壳上跑，
 * 子件判空缺一处即生产崩（eval 立即执行语义恰好全真模拟这条路径）。
 * seedsHolder/landHoldr 两个转场件**不注入**：注入会迫使 createSeedsView/
 * createLandView 在 eval 构造 SeedItemRender/LandRender（其素材壳在 eval
 * 恒空壳、生产同步路径恒已挂——非 #274 雷族），渲染件接线属显示面归 CI，
 * 不进本门。
 *
 * PopUpManager 装载链在 eval 的钉法（write-tests 探针实证，Probe5-7 +
 * 收官 Probe274 复验 modal=true 全程）：`_stage` 私有静态经 Reflect 钉入
 * 补钉 `__children`/stageWidth/stageHeight/矩阵色变四钉 的空 Stage
 *（FakeStage 手法 + addChild 可用化 + MouseEvent 派发可走 openfl 的
 * transform 上溯链——不钉崩在 openfl 自身、实现救不了，见 makePopupStage
 * 注），Lib.current 先物化一次（不先读一次，Stage.root
 * getter 在 eval 上拿到 null——probe7 实证）。share 点击链的宿主桥槽
 * CommonData.addCallBackProxy（生产由 FarmLite.hx:487 启动期装配）在
 * setup 逐字镜像装配形钉入、teardown 复原——eval 无预加载器引导该槽恒
 * null，不钉则 share 用例修复后仍红（钉法是复刻生产接线不是发明行为）。
 */
@:access(module.levelup.LevelUpWindow)
class LevelUpWindowTest {
	public function new() {}

	// eval 按引用收模块：root 包符号类零静态引用不进编译表，
	// Type.resolveClass("Update.bigPanel") 得 null（MaterialFakes.hx 类头
	// 同款机制，容器内 probe3 实证）——静态引用锚强制入表，Utils.getClass/
	// getMaterial 的反射链（LevelUpWindow.as:355/:370-385）才有对象
	static var updateSymbols:Array<Class<Dynamic>> = [
		UpdateBigPanel, UpdateSeedsPanel, UpdateEmptyPanel, UpdateLandPanel, UpdateNextLandPanel,
		UpdateLandRender, UpdateSeedsRender
	];

	var savedHost:Player;
	var savedPopupStage:Dynamic;
	var savedAddCallBackProxy:Dynamic;

	public function setup() {
		// 触碰锚表确保类静态初始化先于首次 getClass（eval 类首用即整类编译，
		// new LevelUpWindowTest() 在注册段已触发，此行是双保险）
		if (updateSymbols.length != 7) {
			throw "anchor drift";
		}
		// 黄钻身份：isMeVIP = host._yellowstatus > 0（Session.hx，
		// LevelUpModelTest.test_isYellow_follows_session_host_yellowstatus
		// 同款钉法）；默认非黄钻——真机崩点所在分支（issue #274：:406
		// notYellowBtn.addEventListener）
		savedHost = Session.getInstance().host;
		var host = new Player({});
		host._yellowstatus = 0;
		Session.getInstance().host = host;
		// vipSeedLink（nc_addon.php:58，LevelUpModelTest 同钉）——gotoYellow
		// 点击链的 openWindow 入参
		Settings.getInstance().loadLocalSettings({"vipSeedLink": "tools.php?mod=vip"});
		// addCallBackProxy 是宿主桥注入的 Dynamic 静态槽（生产启动期由
		// FarmLite.hx:487 装配，eval 无预加载器引导恒 null）——share 链
		//（LevelUpWindow.hx:287）直调该槽。钉法逐字镜像 FarmLite 装配形：
		// 空名/null 回调早退 + QQOutlets.available 门（eval 恒 false 即
		// 纯无观测面空转——钉它不是发明行为，是复刻生产接线）
		savedAddCallBackProxy = Reflect.field(CommonData, "addCallBackProxy");
		CommonData.addCallBackProxy = function(param1:String, param2:Dynamic):Void {
			if (param1 == null || param1.length == 0) {
				return;
			}
			if (param2 == null) {
				return;
			}
			if (QQOutlets.available == true) {
				QQOutlets.addCallback(param1, param2);
			}
		};
		// PopUpManager._stage（createPanel :438 PopUpManager.addPopUp(this,true)
		// 的装载链依赖；probe5-7 实证钉法，详见类头）
		savedPopupStage = Reflect.field(PopUpManager, "_stage");
		var warm = Lib.current; // 先物化——不先读，Stage.root 在 eval 拿 null（probe7）
		Reflect.setField(PopUpManager, "_stage", makePopupStage());
	}

	public function teardown() {
		Session.getInstance().host = savedHost;
		Settings.getInstance().loadLocalSettings(null);
		CommonData.addCallBackProxy = savedAddCallBackProxy;
		Reflect.setField(PopUpManager, "_stage", savedPopupStage);
	}

	// PopUpManager 装载链的舞台垫子：FakeStage.make 四钉（stage 自指/
	// __uncaughtErrorEvents/window+backend frameRate）外加 addChild 可用的
	// __children 与居中公式要读的 stageWidth/stageHeight（860×500，
	// Project.xml:11；centerPopUp 读 _stage.stage.stageWidth，
	// PopUpManager.hx:147-152）。再加四枚矩阵/色变换钉（review round 1
	// 驳回点；openfl 9.5.2 源核实）：MouseEvent 派发必算 stageX/stageY
	//（DisplayObject.hx:1200-1201）→ __getRenderTransform（:1659）→
	// __getWorldTransform（:1665-1694）逐级 __update 到窗为止，每一级读
	// **父级（=本垫子）**的 __worldTransform/__renderTransform
	//（__calculateAbsoluteTransform :1437-1442 读矩阵字段）与
	// __worldColorTransform（__update :1882 __copyFrom(renderParent.
	// __worldColorTransform)）——createEmptyInstance 不跑字段初始化器，
	// 不钉则三点击用例崩在 openfl 自己身上、任何实现都救不了（InsectSceneTest
	// 三件套 / PackItemTest 同手法；__transform 是 Stage 自身
	// __updateTransforms 的 local 源 :1954，一并钉防兜底路径）。
	static function makePopupStage():Stage {
		var stage = Type.createEmptyInstance(Stage);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "__children", []);
		Reflect.setField(stage, "stageWidth", 860);
		Reflect.setField(stage, "stageHeight", 500);
		Reflect.setField(stage, "__worldTransform", new Matrix());
		Reflect.setField(stage, "__renderTransform", new Matrix());
		Reflect.setField(stage, "__transform", new Matrix());
		Reflect.setField(stage, "__worldColorTransform", new ColorTransform());
		Reflect.setField(stage, "__uncaughtErrorEvents", new UncaughtErrorEvents());
		var backend = Type.createEmptyInstance(NativeWindow);
		Reflect.setField(backend, "frameRate", 24);
		var window = Type.createEmptyInstance(Window);
		Reflect.setField(window, "__backend", backend);
		Reflect.setField(stage, "window", window);
		return stage;
	}

	// 按级别与种子档位构造一扇窗。seeds 直钉 model.m_seeds（LevelUpModel.as
	// :29 私有字段——seeds 的过滤加载归 LevelUpModelTest，本门测窗不测模型）；
	// 构造器链 initData→initUI→checkAllReady→createPanel 同步走到底
	//（LevelUpWindow.as:46-54 ctor、:350-366 initUI、:442-468 checkAllReady）。
	// mark 在构造前取——since(mark) 即本窗拉起的全部 afterAttach 登记
	function construct(level:Int, seedLvls:Array<Int>):{win:LevelUpWindow, mark:Int} {
		var mark = AttachCapture.mark();
		var model = new LevelUpModel();
		var seeds:Array<Dynamic> = [];
		for (lvl in seedLvls) {
			seeds.push(new Seed({"cId": 1, "cLevel": lvl, "cName": "探针种子"}));
		}
		Reflect.setField(model, "m_seeds", seeds);
		var win = new LevelUpWindow(level, model, new FarmApplication());
		return {win: win, mark: mark};
	}

	// 本窗面板壳在捕获槽里的全部登记（target 即面板）
	function panelEntries(win:LevelUpWindow, mark:Int):Array<{target:MovieClip, fn:MovieClip->Void}> {
		var panel = win._panelUI;
		return [for (e in AttachCapture.since(mark)) if (e.target == panel) e];
	}

	// attach 仿真：注入面板公共具名子件（:392-411 的接线对象全员的 eval
	// 等价形态——name 命名的 TextField/Sprite 假面，childOf 的
	// getChildByName 通道命中，FrameScriptCompensationChannelTest 同款
	// 手法），然后按捕获序重放全部登记 fn（生产 onComplete 冲刷序
	// SymbolClass.hx:510-512）。seedsHolder/landHoldr 不注入（见类头）。
	function simulateAttach(win:LevelUpWindow, mark:Int):{
		levelTxt:TextField, landTxt:TextField, tipTxt:TextField,
		isYellowBtn:Sprite, notYellowBtn:Sprite, shutBtn:Sprite, shareBtn:Sprite
	} {
		var panel = win._panelUI;
		var levelTxt = new TextField();
		levelTxt.name = "levelTxt";
		levelTxt.y = 40; // 任意基线——:393 的漂移断言以它为参照
		var landTxt = new TextField();
		landTxt.name = "landTxt";
		var tipTxt = new TextField();
		tipTxt.name = "tipTxt";
		var isYellowBtn = new Sprite();
		isYellowBtn.name = "isYellowBtn";
		var notYellowBtn = new Sprite();
		notYellowBtn.name = "notYellowBtn";
		var shutBtn = new Sprite();
		shutBtn.name = "shutBtn";
		var shareBtn = new Sprite();
		shareBtn.name = "shareBtn";
		panel.addChild(levelTxt);
		panel.addChild(landTxt);
		panel.addChild(tipTxt);
		panel.addChild(isYellowBtn);
		panel.addChild(notYellowBtn);
		panel.addChild(shutBtn);
		panel.addChild(shareBtn);
		for (e in panelEntries(win, mark)) {
			e.fn(cast panel);
		}
		return {
			levelTxt: levelTxt, landTxt: landTxt, tipTxt: tipTxt,
			isYellowBtn: isYellowBtn, notYellowBtn: notYellowBtn, shutBtn: shutBtn, shareBtn: shareBtn
		};
	}

	function setYellow(yellowstatus:Int):Void {
		Session.getInstance().host._yellowstatus = yellowstatus;
	}

	// ---- 完成标准 1 前半：createPanel 链 + 素材壳 pending 态 → 不崩 + 登记 ----

	/**
	 * 全 shareType 五形（checkAllReady :442-468 分派表）构造不崩 + 面板壳
	 * 非空入树 + afterAttach 登记在案。修复前：构造即 Null Access（探针实证
	 * 崩于 levelTxt 写，LevelUpWindow.hx:364）——五行全红；去掉包裹的裸
	 * 接线同红。修复后若接线漏登记（不走进 afterAttach 的旁路实现）：构造
	 * 不崩但捕获为空，仍红。
	 *
	 * 行出处（级别→shareType/土地标记，LevelUpModel.as:17-21 档位表 +
	 * LevelUpWindow.as:207-268 initData）：
	 * - lv5 ∈ NORMAL_LAND_UPDATE_INFO（:17）+ 种子 lv 匹配 → LAND_AND_SEEDS
	 * - lv10 ∉ 三表 + 种子匹配 → ONLY_SEEDS（真机崩形，issue #274 logcat）
	 * - lv100 ≥ 70 无土地 + 种子匹配 → ONLY_SEEDS（getLevelTxtSize/Y 第三档）
	 * - lv28 ∈ RED_LAND_UPDATE_INFO（:19）无种子 → ONLY_LAND（landPanel
	 *   部署包缺符号——空壳永久形态，判空的生产必需路径）
	 * - lv62 ∈ [61,69] 不在黑土表 → next 支（:228-235，index=
	 *   BLACK.indexOf(63)+1=21）→ ONLY_LAND_NEXT（nextLandPanel 同缺符号）
	 * - lv100 无种子 → ONLY_TEXT（emptyPanel）
	 */
	public function test_constructor_pending_shell_never_crashes_any_shape() {
		var rows:Array<{label:String, level:Int, seeds:Array<Int>}> = [
			{label: "LAND_AND_SEEDS lv5", level: 5, seeds: [5]},
			{label: "ONLY_SEEDS lv10（真机崩形）", level: 10, seeds: [10]},
			{label: "ONLY_SEEDS lv100", level: 100, seeds: [100]},
			{label: "ONLY_LAND lv28", level: 28, seeds: []},
			{label: "ONLY_LAND_NEXT lv62", level: 62, seeds: []},
			{label: "ONLY_TEXT lv100", level: 100, seeds: []}
		];
		for (row in rows) {
			var built:{win:LevelUpWindow, mark:Int} = null;
			var err:Dynamic = null;
			try {
				built = construct(row.level, row.seeds);
			} catch (e:Dynamic) {
				err = e;
			}
			Assert.isTrue(err == null, row.label + "：素材壳 pending 态构造不崩（修复前裸取子件 Null Access——issue #274 真机崩形），实捕 " + Std.string(err));
			if (built == null) {
				continue;
			}
			var win = built.win;
			Assert.isTrue(win._panelUI != null, row.label + "：面板壳非空（:370-385 getMaterial 五选；壳非空正是 :388 `if (_panelUI)` 门被放行、裸接线得以执行的根因层）");
			Assert.isTrue(win.contains(win._panelUI), row.label + "：面板入窗树（:437 addChild 尾部三件套跑完——崩在接线时到不了这里）");
			Assert.isTrue(panelEntries(win, built.mark).length > 0,
				row.label + "：子件接线经 SymbolClass.afterAttach 登记（issue #274 修复主轴——去掉包裹的裸接线在此红）");
		}
	}

	// ---- 完成标准 1 后半：attach 仿真回调后子件接线生效 ----

	/**
	 * ONLY_SEEDS lv10（真机崩形逐字复刻）非黄钻分支：attach 仿真后——
	 * levelTxt htmlText/y 双写（:392-393，size 55/drift 0 中档）、非黄钻
	 * 按钮显隐/buttonMode/监听四件套（:403-406）、shutBtn/shareBtn
	 * buttonMode + 监听（:408-411）。修复前红：无登记可重放（捕获为空，
	 * panelEntries 长度断言先红）；即便只包裹不判空，eval 立即执行已在
	 * 构造期炸、到不了本测试。
	 */
	public function test_replay_wires_only_seeds_panel_level10_non_yellow() {
		var built = construct(10, [10]);
		var parts = simulateAttach(built.win, built.mark);
		Assert.equals("<font size='55'>10</font>", parts.levelTxt.htmlText,
			"levelTxt htmlText（LevelUpWindow.as:392；size 55 = getLevelTxtSize :343-345 中档 <100）");
		Assert.equals(40, parts.levelTxt.y,
			"levelTxt.y 基线 40 + drift 0（:393 += getLevelTxtY，:199-201 中档 0——漂移断言的弱档，强档见 lv100/lv5 行）");
		Assert.isFalse(parts.isYellowBtn.visible, "非黄钻：isYellowBtn 隐藏（:403）");
		Assert.isTrue(parts.notYellowBtn.visible, "非黄钻：notYellowBtn 显示（:404）");
		Assert.isTrue(parts.notYellowBtn.buttonMode, "非黄钻：notYellowBtn buttonMode（:405）");
		Assert.isTrue(parts.notYellowBtn.hasEventListener(MouseEvent.CLICK),
			"非黄钻：notYellowBtn 挂 gotoYellow 监听（:406——真机崩点行，修复后 attach 仿真必须挂上）");
		Assert.isFalse(parts.isYellowBtn.hasEventListener(MouseEvent.CLICK),
			"非黄钻：isYellowBtn 不挂监听（:399 在黄钻分支，不进）");
		Assert.isTrue(parts.shutBtn.buttonMode && parts.shareBtn.buttonMode, "shutBtn/shareBtn buttonMode（:408-409）");
		Assert.isTrue(parts.shutBtn.hasEventListener(MouseEvent.CLICK), "shutBtn 挂 closeWin 监听（:410）");
		Assert.isTrue(parts.shareBtn.hasEventListener(MouseEvent.CLICK), "shareBtn 挂 share 监听（:411）");
	}

	/**
	 * ONLY_SEEDS lv100：getLevelTxtSize/Y 第三档强断言（46/+10——lv10 行的
	 * drift 0 是弱档，此行让「忘了写 y 漂移」与「写错档」的实现必红）。
	 * 出处：getLevelTxtSize :346-347（否则 46）、getLevelTxtY :203-204
	 *（否则 10）、htmlText 模板 :392。
	 */
	public function test_replay_wires_only_seeds_panel_level100_third_tier() {
		var built = construct(100, [100]);
		var parts = simulateAttach(built.win, built.mark);
		Assert.equals("<font size='46'>100</font>", parts.levelTxt.htmlText,
			"levelTxt htmlText 第三档（:392 + :346-347 size 46）");
		Assert.equals(50, parts.levelTxt.y,
			"levelTxt.y = 基线 40 + 10（:393 += getLevelTxtY :203-204 第三档——非零漂移强档）");
	}

	/**
	 * LAND_AND_SEEDS lv5 黄钻分支 + landTxt 文案：镜像非黄钻行的显隐/监听
	 *（:396-399 黄钻四件套），levelTxt 第一档（73/-18 强漂移），landTxt 写
	 * getLandTip（:414 → :56-73「升级后，可扩建黄土地1块」——lv5 只中
	 * NORMAL 表，黄土地单段无逗号）。监听挂接渠道是 gotoYellow——下一行的
	 * 点击行为测试复用本形。
	 */
	public function test_replay_wires_land_and_seeds_level5_yellow_with_landtip() {
		setYellow(3);
		var built = construct(5, [5]);
		var parts = simulateAttach(built.win, built.mark);
		Assert.equals("<font size='73'>5</font>", parts.levelTxt.htmlText,
			"levelTxt htmlText 第一档（:392 + :339-341 size 73）");
		Assert.equals(22, parts.levelTxt.y,
			"levelTxt.y = 基线 40 - 18（:393 += getLevelTxtY :196-198 第一档——负漂移强档）");
		Assert.isTrue(parts.isYellowBtn.visible, "黄钻：isYellowBtn 显示（:396）");
		Assert.isFalse(parts.notYellowBtn.visible, "黄钻：notYellowBtn 隐藏（:397）");
		Assert.isTrue(parts.isYellowBtn.buttonMode, "黄钻：isYellowBtn buttonMode（:398）");
		Assert.isTrue(parts.isYellowBtn.hasEventListener(MouseEvent.CLICK),
			"黄钻：isYellowBtn 挂 gotoYellow 监听（:399）");
		Assert.isFalse(parts.notYellowBtn.hasEventListener(MouseEvent.CLICK),
			"黄钻：notYellowBtn 不挂监听（:406 在非黄钻分支，不进）");
		Assert.equals("<font color='#666666'>升级后，可扩建黄土地<font color='#FF6600'>1</font>块</font>",
			parts.landTxt.htmlText,
			"landTxt htmlText（:414 = getLandTip :56-73；lv5 只中 NORMAL 表单段——'
			+ '黄土地1块拼接出处 :75-77，首尾包裹 :74/:85）");
	}

	/**
	 * ONLY_TEXT 形：tipTxt 写分享邀请文案（:434，等级内插），按钮四件套
	 * 与 ONLY_SEEDS 同款（接线不分 shareType 的公共段 :392-411）。
	 */
	public function test_replay_wires_only_text_tip_and_common_buttons() {
		var built = construct(100, []);
		var parts = simulateAttach(built.win, built.mark);
		Assert.equals("<font color='#714423'>您升级到<font color='#FF6600'>100</font>级了，快来分享给好友吧！</font>",
			parts.tipTxt.htmlText, "tipTxt htmlText（LevelUpWindow.as:434 ONLY_TEXT 分支原文）");
		Assert.isTrue(parts.notYellowBtn.hasEventListener(MouseEvent.CLICK), "非黄钻按钮监听同款挂上（:406）");
		Assert.isTrue(parts.shutBtn.hasEventListener(MouseEvent.CLICK), "shutBtn 监听（:410）");
		Assert.isTrue(parts.shareBtn.hasEventListener(MouseEvent.CLICK), "shareBtn 监听（:411）");
	}

	// ---- 接线生效的行为面：点击驱动（监听不是挂上就算数，得真的路由） ----

	/**
	 * shutBtn 点击 → closeWin（:410 → :177-192）：面板离窗树、窗离弹出层
	 *（PopUpManager.removePopUp :185）。监听挂错对象/挂错方法的实现
	 *（如把 share 挂到 shutBtn）在此红。
	 */
	public function test_shut_button_click_closes_window_after_replay() {
		var built = construct(10, [10]);
		var parts = simulateAttach(built.win, built.mark);
		var win = built.win;
		Assert.isTrue(win.parent != null, "点击前窗在弹出层（PopUpManager.addPopUp :438 已装载）");
		parts.shutBtn.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		Assert.isFalse(win.contains(win._panelUI), "shutBtn 点击后面板离窗树（closeWin :182-184 removeChild）");
		Assert.isTrue(win.parent == null, "shutBtn 点击后窗离弹出层（closeWin :190 PopUpManager.removePopUp）");
	}

	/**
	 * notYellowBtn 点击 → gotoYellow（:406 → :496-499 QzoneJSAPI.openWindow
	 * (getYellowURL)）：openWindow 捕获槽出现 vipSeedLink（nc_addon.php:58
	 * 钉值）。走 QQOutletCapture 增量槽（#264 捕获缝）。
	 */
	public function test_not_yellow_button_click_opens_vip_link_after_replay() {
		var built = construct(10, [10]);
		var parts = simulateAttach(built.win, built.mark);
		var mark = QQOutletCapture.markOpenWindow();
		parts.notYellowBtn.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		var got = QQOutletCapture.sinceOpenWindow(mark);
		Assert.equals(1, got.length, "notYellowBtn 点击触发一次 openWindow（gotoYellow :496-499）");
		Assert.equals("tools.php?mod=vip", got[0], "openWindow 入参 = vipSeedLink（getYellowURL :46-48）");
	}

	/**
	 * shareBtn 点击 → share 尾行 closeWin（:411 → :285-326 share 的 :324
	 * closeWin()）：窗离弹出层即「路由到了 share 而非别的监听」的证据。
	 * QQOutlets.available=false 下 fusion2 拼装段无观测面，不钉。
	 */
	public function test_share_button_click_closes_window_after_replay() {
		var built = construct(10, [10]);
		var parts = simulateAttach(built.win, built.mark);
		parts.shareBtn.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		Assert.isTrue(built.win.parent == null, "shareBtn 点击后窗离弹出层（share :324 closeWin——路由正确的行为证据）");
	}
}
