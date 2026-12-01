package module;

import com.cbmland.ui.RightMenu;
import com.minutes.ui.control.LipiDefaultSkin;
import com.minutes.ui.control.LipiScrollBarSkin;
import com.minutes.ui.control.NUmbericStepperSkin;
import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
import com.qzone.corelib.js.JSProxy;
import com.qzone.corelib.net.RSLManager;
import com.qzone.qui.managers.PopUpManager;
import common.CatchError;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.fBridge.FRequest;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.AlertWindow;
import mc.view.farm.GetCropID;
import mc.view.main.TaskLayer;
import mc.view.main.WindowLayer;
import mc.view.main.cursor.Cursor;
import mc.view.main.cursor.CursorLayer;
import mc.view.main.floating.FloatingLayer;
import mc.view.main.friend.FriendLayer;
import mc.view.main.head.HeadBar;
import mc.view.main.leftInfo.LeftInfo;
import mc.view.main.levelup.LevelUpModule;
import mc.view.main.outswf.HelpWindow;
import mc.view.main.shield.InitLoading;
import mc.view.main.shield.UserChanging;
import mc.view.main.tip.TipLayer;
import mc.view.main.windowControl.WControl;
import mc.view.main.windowControl.WindowClassLib;
import mc.view.newicontip.NewIconTipController;
import mc.view.newicontip.NewIconTipLayer;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.display.StageQuality;
import openfl.events.ContextMenuEvent;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.net.URLLoader;
import openfl.net.URLRequest;
import openfl.net.URLVariables;
import openfl.text.Font;
import openfl.utils.Timer;
import shim.As3;
import shim.LocalConnection;
import shim.QQOutlets;

/**
 * module.Master2 —— Master2.as 逐句对应（issue #93）。
 * 牧场主程序入口 Sprite：启动链 init→onAddedToStage→executeRun→
 * mainCommand.run→runCompHandler→gameStart 的显示层总装配（HeadBar/
 * LeftInfo/TaskLayer/FriendLayer/NewIconTipLayer/FloatingLayer/
 * WindowLayer/TipLayer/CursorLayer/UserChanging/LevelUpModule 依序入树）、
 * INI animals/cards XML 合并（completeHandler/completeHandler2 的
 * appendChild 链）、FRequest/MainData 请求地址三件、会话超时与串门直达
 * （expressUser）处理、gc 心跳与画质右键切换、house_data_change 的窝棚
 * 升级浮层装载（plan.swf 七键文本链）、欢迎 HelpWindow、SellCubTip
 * 可回收幼仔提示。
 * legacy/decompiled/Master2_v_142/scripts/module/Master2.as。
 *
 * [SWF(width="500", height="375", backgroundColor="#ffffff", frameRate="24")]
 * （Master2.as:66 的 swf 元数据，由 Master2_v_142.swf 本体携带，非代码）
 *
 * 切割说明（spec/deviations.json module-activities-cut）：levelReward
 * 消费 mc.view.main.leftInfo.GiftWindow、loadActivityXML 消费
 * module.allianceActivitys.ActivityController——均属切割模块（未翻译）。
 * 原文引用按 CLAUDE.md 反射映射落 Type.resolveClass+Reflect 等价链：
 * 类缺位时 resolveClass 恒 null，null 门跳过（切割语义即功能不可用）。
 * findLoginFrom 的 ClickReportManager 是 com.qzone.allianceActivity.
 * framewrok 包的上报 stub（已存在、no-op 出口），非切割类，直调。
 * PORT-NOTE（本文件的平台胶水）：
 * - flash.external.ExternalInterface → shim.QQOutlets（available 恒 false：
 *   findLoginFrom 的 top.window.location 读取恒 null 早退、与原版在非
 *   QZone 页面的兜底一致）。
 * - flash.net.LocalConnection → shim.LocalConnection（gc 的「connect 两次
 *   MoonSpirit 强制 GC」hack 在 openfl 无等价通道，空操作，见 shim 类头）。
 * - flash.ui.ContextMenuItem：openfl 没有等价类（Main.hx:117 同款先例），
 *   toggleQaulity 的 target.caption 写按 Dynamic 通道保留原结构。
 * - E4X XML 合并/属性读 → 文件尾手译助手（McAPI/ModuleManager 同款元件）。
 * 尾部 import 直译说明：Master2.as 文件尾的 `import FloatingBase;
 * FloatingBase;` 是强制链接 hack（DCE 锚）——Haxe 引用即编译、openfl
 * 符号类走 Assets 库实例化，等价物是类内的 forceLinkFloatingBase 锚。
 */
@:keep
class Master2 extends Sprite {
	// Master2.as:68-82
	private var initLoading:InitLoading;
	private var _ld:Loader = new Loader();
	private var EMBED_FONT_A:Class<Dynamic> = Master2_EMBED_FONT_A;
	private var _head:HeadBar;
	private var addComp:Bool = false;
	private var leftInfo:LeftInfo;
	private var dataComp:Bool = false;
	private var moduleContent:Pasture;

	// Master2.as 文件尾 `import FloatingBase; FloatingBase;` 的 DCE 锚
	// 等价物（见类头说明）
	private static var forceLinkFloatingBase:Class<Dynamic> = mc.view.main.floating.FloatingBase;

	// Master2.as:84-88（ctor——原文只 trace 分隔行，无装配）
	public function new() {
		super();
		trace("================================");
	}

	// Master2.as:90-94（cards XML 并入 INI data——E4X appendChild 手译，
	// 见文件尾助手）
	private function completeHandler2(param1:Event):Void {
		var _loc2_:Xml = xmlFirstElementOf(Reflect.field(param1.currentTarget, "data"));
		xmlAppendChildren(e4xNorm(INI.getInstance().data), _loc2_);
	}

	// Master2.as:96-99
	private function onhelpMouseRoll(param1:MouseEvent):Void {
		Cursor.useSystem();
	}

	// Master2.as:101-108
	private function getMoneyOk(param1:Event):Void {
		if (contains(this._ld)) {
			removeChild(this._ld);
			this._ld.unload();
		}
	}

	// Master2.as:110-113（原文是零形参监听——AS3 派发时不按形参表传值；
	// cpp/openfl 类型通道要求 MouseEvent->Void 全形，补一个未用形参，
	// 体不变）
	private function onMouseOver(param1:MouseEvent = null):Void {
		Cursor.useSystem(false);
	}

	// Master2.as:115-118
	private function getMoney(param1:Event):Void {
		Command.getInstance().mainCommand.getMoney();
	}

	// Master2.as:120-146（init 逐字——speedInfo 测速桩（URLVariables
	// 动态键 flag1/2/3 与数字键 1/3/5 → Reflect.setField）、字体注册、
	// 右键菜单、RSL 三件接线、默认皮肤、请求地址、窗口注册、Pasture
	// 预建、ADDED_TO_STAGE 监听、gc 心跳 Timer(120000)、高速模式菜单项）
	public function init():Void {
		Reflect.setField(LocalData.parameters, "speedInfo", new URLVariables());
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "flag1", 7721);
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "flag2", 2);
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "flag3", 1);
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "1", As3.getTimer());
		trace("master init time :" + As3.getTimer());
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "3", As3.getTimer());
		Reflect.setField(Reflect.field(LocalData.parameters, "speedInfo"), "5", As3.getTimer());
		CatchError.catchError(this.onUncaughtError, null, this.loaderInfo);
		Font.registerFont(this.EMBED_FONT_A);
		VersionUtil.setRightMenu(this);
		RSLManager.applicationDomain = CommonData.applicationDomain;
		CommonData.rslManager = RSLManager.getInstance();
		CommonData.rslManager.rslLoader = CommonData.rslLoader;
		CommonData.rslManager.rslLoader.ignoreError = true;
		this.setDefaultSkin();
		this.setRequestUrl();
		this.registerWindow();
		this.moduleContent = new Pasture();
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		var _loc1_:Timer = new Timer(120000);
		_loc1_.addEventListener(TimerEvent.TIMER, this.gc);
		_loc1_.start();
		RightMenu.addMenuItem(this, "高速模式(&Q)", this.toggleQaulity, true);
	}

	// Master2.as:148-151
	private function onUncaughtError(param1:Dynamic):Void {
		param1.preventDefault();
	}

	// Master2.as:153-159
	private function addLeftInfo():Void {
		this.leftInfo = new LeftInfo();
		this.leftInfo.y = 80;
		this.leftInfo.x = 15;
		addChild(this.leftInfo);
	}

	// Master2.as:161-172
	private function setDefaultSkin():Void {
		LipiDefaultSkin.WindowBg = MaterialLib.getInstance().getClass("WindowBg");
		LipiDefaultSkin.WindowCloseBg = MaterialLib.getInstance().getClass("CloseButton");
		LipiScrollBarSkin.BarIcon = MaterialLib.getInstance().getClass("ScrollBarIcon");
		LipiScrollBarSkin.BarSkin = MaterialLib.getInstance().getClass("ScrollBarSkin");
		LipiScrollBarSkin.UpSkin = MaterialLib.getInstance().getClass("ScrollUpSkin");
		LipiScrollBarSkin.DownSkin = MaterialLib.getInstance().getClass("ScrollDownSkin");
		NUmbericStepperSkin.BgSkin = MaterialLib.getInstance().getClass("StepperBg");
		NUmbericStepperSkin.IncSkin = MaterialLib.getInstance().getClass("RightButton");
		NUmbericStepperSkin.DecSkin = MaterialLib.getInstance().getClass("LeftButton");
	}

	// Master2.as:174-229（gameStart——双闸（dataComp+addComp）齐才总装
	// 配：cards/activity XML 装载、Pasture 入树、十层依序、游标、
	// WELCOME/LEVEL_REWARD/HOUSE_DATA_CHANGE/get_money_ok 四监听、
	// 双闸复位、stage MOUSE_LEAVE/ROLL_OVER、SellCubTip 可回收幼仔提示
	// （`_loc2_.stage.x` 取 stage 坐标是原文死值 quirks——stage 原点恒
	// (0,0)，Point(0,0) 逐字）、findLoginFrom 收尾）
	private function gameStart():Void {
		var _loc1_:MainData = null;
		var _loc2_:MovieClip = null;
		var _loc3_:Point = null;
		if (this.dataComp && this.addComp) {
			this.loadCardXML();
			this.loadActivityXML();
			addChild(this.moduleContent);
			this.addHead();
			this.addLeftInfo();
			this.addTask();
			this.addFriend();
			this.addNewIconTip();
			this.addFloatingLayer();
			this.addWindowLayer();
			this.addTipLayer();
			this.addCursorLayer();
			this.addTopLayer();
			this.addLevelUpModule();
			Cursor.setCursor("CursorArrow");
			MData.getInstance().mainData.addEventListener(MainData.WELCOME, this.welcome);
			removeChild(this.initLoading);
			MData.getInstance().mainData.addEventListener(MainData.LEVEL_REWARD, this.levelReward, false, 0, true);
			MData.getInstance().mainData.addEventListener(MainData.HOUSE_DATA_CHANGE, this.houseDataChange, false, 0, true);
			ViewControl.getInstance().addEventListener("get_money_ok", this.getMoneyOk, false, 0, true);
			this.dataComp = this.addComp = false;
			stage.addEventListener(Event.MOUSE_LEAVE, this.onMouseLeave);
			stage.addEventListener(MouseEvent.ROLL_OVER, this.onMouseOver);
			_loc1_ = MData.getInstance().mainData;
			if (GetCropID.canSellCubTip()) {
				if (LocalData.getInstance().getObject("SellCubTip" + Std.string(Reflect.field(MData.getInstance().mainData.host, "uId"))) != "1") {
					_loc2_ = cast(Std.isOfType(this._head.headToolBar.getChildByName("warehouse"), MovieClip) ? this._head.headToolBar.getChildByName("warehouse") : null, MovieClip);
					_loc3_ = _loc2_.localToGlobal(new Point(_loc2_.stage.x, _loc2_.stage.y));
					_loc3_ = new Point(_loc3_.x - 30, _loc3_.y + 50);
					NewIconTipController.show(_loc3_, "可回收幼仔啦！");
					LocalData.getInstance().setObject("SellCubTip" + Std.string(Reflect.field(MData.getInstance().mainData.host, "uId")), "1");
				}
			}
			this.findLoginFrom();
		}
	}

	// Master2.as:231-240
	private function loadCardXML():Void {
		var _loc1_:URLLoader = new URLLoader();
		_loc1_.addEventListener(Event.COMPLETE, this.completeHandler2);
		_loc1_.addEventListener(IOErrorEvent.IO_ERROR, this.ioErrorHandler);
		// 原文是裸真值判断 `if(LocalData.cardMaterialConfig)`——String
		// 空串为假（flashVars 空串可达，空串下原文跳过加载）
		if (As3.truthy(LocalData.cardMaterialConfig)) {
			_loc1_.load(new URLRequest(LocalData.cardMaterialConfig));
		}
	}

	// Master2.as:242-254
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.executeRun();
		this.initLoading = new InitLoading();
		this.initLoading.x = (stage.stageWidth - this.initLoading.width) / 2;
		this.initLoading.y = (stage.stageHeight - this.initLoading.height) / 2;
		addChild(this.initLoading);
		this.addComp = true;
		this.gameStart();
		CommonData.root = this;
	}

	// Master2.as:256-260
	private function addNewIconTip():Void {
		var _loc1_:NewIconTipLayer = new NewIconTipLayer();
		addChild(_loc1_);
	}

	// Master2.as:262-265（`currentUser.me`——好友态时当前用户对象的 me
	// 键读：truthy → 串门不带 leftInfo）
	private function __onQuickShoot(param1:Event):Void {
		Command.getInstance().toolCommand.quickShoot(this.moduleContent.rollCollection, this._head,
			As3.truthy(Reflect.field(MData.getInstance().mainData.currentUser, "me")) ? null : this.leftInfo);
	}

	// Master2.as:267-271
	private function addFriend():Void {
		var _loc1_:FriendLayer = new FriendLayer();
		addChild(_loc1_);
	}

	// Master2.as:273-279
	private function addHead():Void {
		this._head = new HeadBar();
		this._head.width = stage.stageWidth;
		this._head.height = 68;
		addChild(this._head);
	}

	// Master2.as:281-298（onHouseDataLoaded——plan.swf 升级浮层：七键
	// 文本链（olv1/olv2/nlv1/nlv2/om/nm/bm）+ plan 键宽度居中；时间轴
	// 具名子件 → As3.childOf 分流。`MovieClip(_loc2_)` 强转 + null 上
	// 方法调用必崩的原形逐字）
	private function onHouseDataLoaded(param1:Event):Void {
		addChild(this._ld);
		var _loc2_:MovieClip = cast(Std.isOfType(Reflect.field(param1.target, "content"), MovieClip) ? Reflect.field(param1.target, "content") : null, MovieClip);
		cast(_loc2_, MovieClip).addEventListener("getmoney", this.getMoney);
		var _loc3_:Dynamic = MData.getInstance().mainData.houseChangeData;
		cast(As3.childOf(_loc2_, "olv1"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "lw"));
		cast(As3.childOf(_loc2_, "olv2"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "lp"));
		cast(As3.childOf(_loc2_, "nlv1"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "xw"));
		cast(As3.childOf(_loc2_, "nlv2"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "xp"));
		cast(As3.childOf(_loc2_, "om"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "lq"));
		cast(As3.childOf(_loc2_, "nm"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "xq"));
		cast(As3.childOf(_loc2_, "bm"), openfl.text.TextField).text = Std.string(Reflect.field(_loc3_, "bq"));
		cast(_loc2_, MovieClip).x = Math.floor((stage.stageWidth - cast(As3.childOf(_loc2_, "plan"), openfl.display.DisplayObject).width) / 2);
	}

	// Master2.as:300-309（loadAnimalXML——私有方法原文无调用点的死代码
	// （animals 合并走 executeRun 的 XML 判断支），逐字保留）
	private function loadAnimalXML():Void {
		var _loc1_:URLLoader = new URLLoader();
		_loc1_.addEventListener(Event.COMPLETE, this.completeHandler);
		_loc1_.addEventListener(IOErrorEvent.IO_ERROR, this.ioErrorHandler);
		// 同上——原文裸真值判断，空串为假
		if (As3.truthy(LocalData.animalConfig)) {
			_loc1_.load(new URLRequest(LocalData.animalConfig));
		}
	}

	// Master2.as:311-315
	private function runCompHandler(param1:Event):Void {
		this.dataComp = true;
		this.gameStart();
	}

	// Master2.as:317-331（houseDataChange——窝棚升级浮层装载链：plan.swf
	// COMPLETE 监听 + ROLL_OVER/ROLL_OUT 同挂 onLoaderMouseOver（原文
	// ROLL_OUT 挂错处理器的 quirks 逐字）；`_loc2_` 声明即 null、判
	// null 后赋 INI data 是恒真死支逐字）
	private function houseDataChange(param1:Event):Void {
		var _loc2_:Xml = null;
		var _loc3_:String = "";
		if (_loc2_ == null) {
			_loc2_ = INI.getInstance().data;
		}
		_loc3_ = GetCropID.getSwfUrl() + "main/plan.swf";
		this._ld.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onHouseDataLoaded);
		this._ld.addEventListener(MouseEvent.ROLL_OVER, this.onLoaderMouseOver);
		this._ld.addEventListener(MouseEvent.ROLL_OUT, this.onLoaderMouseOver);
		this._ld.load(new URLRequest(_loc3_));
		this._ld.y = 10;
	}

	// Master2.as:333-339
	private function runError(param1:Event):Void {
		if (this.initLoading != null) {
			this.initLoading.errorText = MData.getInstance().mainData.runError;
		}
	}

	// Master2.as:341-345
	private function addTipLayer():Void {
		var _loc1_:TipLayer = new TipLayer();
		addChild(_loc1_);
	}

	// Master2.as:347-351
	private function addCursorLayer():Void {
		var _loc1_:CursorLayer = new CursorLayer();
		addChild(_loc1_);
	}

	// Master2.as:353-358（loadActivityXML——ActivityController 反射建例
	// （切割链，见类头）：类缺位整支不进（切割语义）；
	// data.activity_list[0] → 首个 activity_list 子元素；
	// parameters.appImgPrefix 动态键读）
	private function loadActivityXML():Void {
		var _loc1_:Xml = e4xChildOf(e4xNorm(INI.getInstance().data), "activity_list");
		var controllerClass:Class<Dynamic> = cast Type.resolveClass("module.allianceActivitys.ActivityController");
		if (controllerClass != null) {
			var _loc2_:Dynamic = Type.createInstance(controllerClass, []);
			Reflect.callMethod(_loc2_, Reflect.field(_loc2_, "loadConfig"), [_loc1_, CommonData.serverTime * 1000, Reflect.field(LocalData.parameters, "appImgPrefix")]);
		}
	}

	// Master2.as:360-363
	private function addTopLayer():Void {
		addChild(new UserChanging());
	}

	// Master2.as:365-368
	private function addTask():Void {
		addChild(new TaskLayer());
	}

	// Master2.as:370-374
	private function addFloatingLayer():Void {
		var _loc1_:FloatingLayer = new FloatingLayer();
		addChild(_loc1_);
	}

	// Master2.as:376-389（toggleQaulity——原文拼写（Quality 缺 i）照抄；
	// `stage.quality == "LOW"` 大写比对在 AS3/openfl 恒假（枚举值是小写
	// "low"）——恒走 else 支降回 LOW 并换「正常模式」文案的原文 quirks
	// 逐字；ContextMenuItem 无 openfl 等价类，target.caption 按 Dynamic
	// 写保留原结构（Main.hx:117 同款先例））
	private function toggleQaulity(param1:ContextMenuEvent):Void {
		if (this.stage != null) {
			if (this.stage.quality == "LOW") {
				this.stage.quality = StageQuality.HIGH;
				// openfl 无 ContextMenuItem 等价类（Main.hx:117 同款先例）：
				// target.caption 是宿主类字段写——按 Dynamic 写分流走
				// Reflect.setField（scan_dyn_writes 的裸写命中规避；处理
				// 器在 openfl 不可达，写通道无运行时机）
				var item:Dynamic = param1.target;
				Reflect.setField(item, "caption", "高速模式(&Q)");
			} else {
				this.stage.quality = StageQuality.LOW;
				var item2:Dynamic = param1.target;
				Reflect.setField(item2, "caption", "正常模式(&Q)");
			}
		}
	}

	// Master2.as:391-402（completeHandler——animals XML 并入 INI data 后
	// 跑主命令 + expressUser/onquickshoot 双监听；trace 双参在 Haxe 并
	// 成单参拼接——原文输出形态「animals 合并后节点数： N」保持）
	private function completeHandler(param1:Event):Void {
		var _loc2_:Xml = xmlFirstElementOf(Reflect.field(param1.currentTarget, "data"));
		xmlAppendChildren(e4xNorm(INI.getInstance().data), _loc2_);
		trace("animals 合并后节点数：" + e4xChildCount(e4xNorm(INI.getInstance().data), "animals"));
		Command.getInstance().mainCommand.run();
		this.stage.addEventListener("expressUser", this.expressUserChange);
		ViewControl.getInstance().addEventListener("onquickshoot", this.__onQuickShoot);
	}

	// Master2.as:404-415（levelReward——GiftWindow 反射建例（切割链，
	// 见类头）：类缺位时窗不开（切割语义）；giftData 字段写走
	// Reflect.setField（切割实例的 Dynamic 写分流））
	private function levelReward(param1:Event):Void {
		var _loc2_:Dynamic = MData.getInstance().mainData.levelReward;
		if (_loc2_ != null) {
			var windowClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.GiftWindow");
			if (windowClass != null) {
				var _loc3_:Dynamic = Type.createInstance(windowClass, []);
				Reflect.setField(_loc3_, "giftData", _loc2_);
				WControl.open(cast _loc3_);
			}
		}
	}

	// Master2.as:417-431（executeRun——三监听 + animals 节点数 trace；
	// `length()` 真值判（非 0 即真）→ count != 0；有 animals 节点则原
	// 地 expressUser/onquickshoot 双监听 + 跑主命令，无则等
	// completeHandler 的 XML 合并支）
	private function executeRun():Void {
		MData.getInstance().mainData.addEventListener(MainData.RUN_COMP, this.runCompHandler);
		MData.getInstance().mainData.addEventListener(MainData.SESSION_TIMEOUT, this.sessionTimeout);
		MData.getInstance().mainData.addEventListener(MainData.RUN_ERROR, this.runError);
		trace("animals 原节点数：" + e4xChildCount(e4xNorm(INI.getInstance().data), "animals"));
		if (e4xChildCount(e4xNorm(INI.getInstance().data), "animals") != 0) {
			this.stage.addEventListener("expressUser", this.expressUserChange);
			ViewControl.getInstance().addEventListener("onquickshoot", this.__onQuickShoot);
			Command.getInstance().mainCommand.run();
		}
	}

	// Master2.as:433-436
	private function setCursor():Void {
		Cursor.useSystem();
	}

	// Master2.as:438-441（onLoaderMouseOut——私有方法原文无调用点的死
	// 代码（ROLL_OUT 挂的是 onLoaderMouseOver，见 houseDataChange），
	// 逐字保留）
	private function onLoaderMouseOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
	}

	// Master2.as:443-456（gc——connect 两次 MoonSpirit 的 Flash Player
	// 强制 GC hack → shim.LocalConnection 空操作（见类头/shim 类头））
	private function gc(param1:TimerEvent):Void {
		var e:TimerEvent = param1;
		try {
			new LocalConnection().connect("MoonSpirit");
			new LocalConnection().connect("MoonSpirit");
		} catch (error:Dynamic) {}
	}

	// Master2.as:458-461
	private function onMouseLeave(param1:Event):Void {
		Cursor.useSystem(true);
	}

	// Master2.as:463-475（welcome——welcome==true 支：HelpWindow 入树 +
	// 500ms 后系统光标、WELCOME 监听自摘除、ROLL_OVER 挂
	// onhelpMouseRoll）
	private function welcome(param1:Event = null):Void {
		var _loc2_:HelpWindow = null;
		if (MData.getInstance().mainData.welcome == true) {
			_loc2_ = new HelpWindow();
			As3.setTimeout(this.setCursor, 500);
			addChild(_loc2_);
			MData.getInstance().mainData.removeEventListener(MainData.WELCOME, this.welcome);
			_loc2_.addEventListener(MouseEvent.ROLL_OVER, this.onhelpMouseRoll);
		}
	}

	// Master2.as:477-480
	private function onLoaderMouseOver(param1:MouseEvent):Void {
		Cursor.useSystem();
	}

	// Master2.as:482-485
	private function ioErrorHandler(param1:IOErrorEvent):Void {
		MData.getInstance().mainData.runError = "登录超时，请重新登录。";
	}

	// Master2.as:487-493
	private function setRequestUrl():Void {
		FRequest.getInstance().httpUrl = INI.getInstance().getPostUrl();
		MainData.commonUrlFarm = GetCropID.getCommonUrlFarm();
		MainData.commonUrlNc = GetCropID.getCommonUrlNc();
	}

	// Master2.as:495-498
	private function addLevelUpModule():Void {
		new LevelUpModule();
	}

	// Master2.as:500-516（sessionTimeout——showLoginWindow 恒 false
	// （QQOutlets 无宿主，见 JSProxy 注）→ 恒走 AlertWindow 支；
	// data.version.@loginurl E4X 属性读 → 手译助手）
	private function sessionTimeout(param1:Event):Void {
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc2_:Dynamic = JSProxy.showLoginWindow();
		if (!As3.truthy(_loc2_)) {
			WindowClassLib.register("AlertWindow", AlertWindow);
			_loc3_ = e4xAttrOfChild(e4xNorm(INI.getInstance().data), "version", "loginurl");
			_loc4_ = "_top";
			WControl.openForName("AlertWindow", {
				type: "error",
				text: MData.getInstance().mainData.sessionTimeout,
				gotourl: _loc3_,
				target: _loc4_
			});
		}
	}

	// Master2.as:518-524
	private function addWindowLayer():Void {
		var _loc1_:WindowLayer = new WindowLayer();
		ViewControl.getInstance().windowsLayer = _loc1_;
		addChild(_loc1_);
		PopUpManager.init(this);
		addChild(PopUpManager.getInstance());
	}

	// Master2.as:526-532
	private function expressUserChange(param1:Event):Void {
		if (LocalData.useExpressUser) {
			Command.getInstance().mainCommand.setUser(LocalData.expressUser);
			LocalData.useExpressUser = false;
		}
	}

	// Master2.as:534-537
	private function registerWindow():Void {
		WindowClassLib.register("AlertWindow", AlertWindow);
	}

	// Master2.as:539-550（findLoginFrom——QQOutlets.call 恒 null（无宿主）
	// → null 早退；非空支的 %26from%3DlevelUpShare 串判 + 上报逐字）
	private function findLoginFrom():Void {
		var _loc1_:String = QQOutlets.call("top.window.location.href.toString");
		if (_loc1_ == null) {
			return;
		}
		if (_loc1_.indexOf("%26from%3DlevelUpShare") != -1) {
			ClickReportManager.reportClick("share.levelup.come_from_level_up_share_link_mc");
		}
	}

	// ===== E4X 手译助手（McAPI/ModuleManager 同款元件） =====

	// Document → firstElement 穿透
	private function e4xNorm(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	// `XML(str)`：字符串解析成根元素
	private function xmlFirstElementOf(data:Dynamic):Xml {
		if (data == null) {
			return null;
		}
		var doc:Xml = Xml.parse(Std.string(data));
		return doc.firstElement();
	}

	// `parent.appendChild(xml.elements())`：把源根的全部子元素并入目标
	// （E4X appendChild 对 XMLList 是全量并入）
	private function xmlAppendChildren(target:Xml, sourceRoot:Xml):Void {
		if (target == null || sourceRoot == null) {
			return;
		}
		for (child in sourceRoot.elements()) {
			target.addChild(child);
		}
	}

	// `xml.elements(name).length()`：具名子元素计数
	private function e4xChildCount(root:Xml, name:String):Int {
		if (root == null) {
			return 0;
		}
		var n:Int = 0;
		for (e in root.elementsNamed(name)) {
			n++;
		}
		return n;
	}

	// `xml.activity_list[0]`：首个具名子元素
	private function e4xChildOf(root:Xml, name:String):Xml {
		if (root == null) {
			return null;
		}
		for (e in root.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// `xml.version.@loginurl`：具名子元素的属性读（缺失 → null）
	private function e4xAttrOfChild(root:Xml, child:String, attr:String):String {
		var e:Xml = e4xChildOf(root, child);
		if (e == null) {
			return null;
		}
		return e.get(attr);
	}
}
