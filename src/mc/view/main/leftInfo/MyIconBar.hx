package mc.view.main.leftInfo;

import cn.snowkit.containers.Pane;
import com.qzone.allianceActivity.framewrok.manager.ClickReportManager;
import com.qzone.corelib.js.JSProxy;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.api.AppHelper;
import mc.control.Command;
import mc.control.Version;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.MData;
import mc.model.MainData;
import mc.view.WindowsManager;
import mc.view.farm.GetCropID;
import mc.view.farm.toolBar.ToolBase;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import mc.view.proxy.GameProxy;
import module.missionActivity.MissionActivityHelper;
import module.monthBegin.MonthBeginModel;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.LoaderInfo;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.LoaderContext;
import openfl.system.SecurityDomain;
import openfl.text.TextField;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.leftInfo.MyIconBar —— MyIconBar.as 逐句对应（issue #93）。
 * 左下图标条：消息/留言/公告/礼包四图标的播停驱动（information/msg/
 * post/gift 四个 setter），公告应答处理 getPostDataFn（可见性/已读比对/
 * playIcon 双闸/空串摘除/have_new_feeds 已读回执/have_new_sysmsg 开
 * tab4/have_new_warnmsg 强弹 + CHEAT_NC 记错），图标点击的 unreadData
 * 写零回写 + openForName("profile",idx) 与 _openTabIndex 归 1；ctor 的
 * kfc/hp 双广告窗（INI 配置日期窗 + hp 位查询应答链 + QZFL 弹层出口）、
 * monthBeginFn 月初礼包箭头（monthBeginArrow 素材 + E4X month 属性文案
 * + 5000ms 自摘除——私有方法原文无调用点的死代码，逐字保留）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/leftInfo/MyIconBar.as。
 *
 * 切割说明（spec/deviations.json module-activities-cut）：ctor 与
 * giftPackage/monthBeginFn/monthBeginClick/gift setter 消费
 * FlopGiftView/GiftIcon/GiftWindow/MonthBeginIcon/MonthBeginController/
 * MagicalBaby(Data)/MissionActivity——这批类属 activities 切割模块
 * （未翻译）。原文引用按 CLAUDE.md 反射映射落 Type.resolveClass+
 * Reflect 等价链，字段落 Dynamic：类缺位时 resolveClass 恒 null，
 * null 门跳过对应行为（切割语义即功能不可用）；真身归 activities 模块
 * 翻译后此链自然复活。MonthBeginModel.isMonthBeginToday 与
 * MissionActivityHelper.LEFT_PANE 是纯逻辑/纯字段且已有签名面 stub——
 * 作为后续模块依赖充真身后直调，不走反射。
 * PORT-NOTE(ExternalInterface)：QZFL.dialog.create/C.canvas.
 * showYellowPackage 出口归 shim.QQOutlets（available 恒 false——独立部署
 * 无宿主不发送，showYellowPackage 整支不进；MainCommand 同款先例）。
 * PORT-NOTE(E4X)：INI data.kfc/hp 的子元素 String 化与 GameProxy.iniData
 * 的 submodule.module.(@name=="monthbegin").@month 链 → 手译助手
 * （McAPI/ModuleManager 同款元件；E4X 空 XMLList String 化＝空串，
 * XMLList 真值判定＝非空——含属性在而值为空串的边缘态）。
 * PORT-NOTE(Date 解析/纪元毫秒)：kfc/hp 的 `new Date(美式串)` →
 * As3.dateOf（解析失败 null——原版 Invalid Date 比较恒 false 等价于
 * 跳过窗口，判 null 提前跳出同义）；`now >= start.time` 的 .time 是
 * getTime() 毫秒通道。
 * PORT-NOTE(addCallBackProxy)：宿主注入的绑定通道字段恒 null（独立部署
 * 无注入）——判空 Reflect.callMethod（MainCommand 同款先例）。
 * PORT-NOTE(Dynamic 写)：切割类实例（Dynamic 字段）的字段写一律
 * Reflect.setField（CLAUDE.md 禁裸写分流的原版动态属性支——切割实例
 * 上连 openfl 真属性都无从判定，侧表/直写皆不适用，反射通道是唯一
 * 等价物）；读访问直读（js/eval/cpp 三目标同形）。
 */
@:keep
class MyIconBar extends Sprite {
	// MyIconBar.as:47-79（切割类字段落 Dynamic——_nokia 原文声明后
	// 全文再无使用，逐字保留声明）
	private var monthBeginController:Dynamic;
	private var _informationIcon:InformationIcon;
	private var monthBegin:Dynamic;
	private var _openTabIndex:Int = 1;
	private var _gift:Bool = false;
	private var _postIcon:PostIcon;
	private var beginTimer:UInt = 0;
	private var _giftIcon:Dynamic;
	private var _msg:Bool = false;
	private var _pane:Pane;
	private var fr:FRequest;
	private var _flopGift:Dynamic;
	private var _msgIcon:MsgIcon;
	private var _nokia:Dynamic;
	private var postText:String;
	private var _information:Bool = false;
	private var _post:Bool = false;

	// MyIconBar.as:81-235（ctor 逐字——hp/kfc 双广告窗 + Pane/双图标
	// 装配 + 切割模块接线；原文尾部 GIFT_PACKAGE 监听重复挂两次（:185
	// 与 :234 同参同弱引用——AS3 addEventListener 同参重复注册是去重
	// no-op，openfl 同语义），行序照抄）
	public function new() {
		var hp:String = null;
		var onSuccess:Dynamic = null;
		var kfc:String = null;
		var arr:Array<Dynamic> = null;
		var onHpLoaded:Dynamic = null;
		var onHpClick:Dynamic = null;
		var loadComplete:Dynamic = null;
		var errorHandler:Dynamic = null;
		var onKFC:Dynamic = null;
		var now:Float = std.Math.NaN;
		var start:Date = null;
		var end:Date = null;
		var _api:AppHelper = null;
		var mode:String = null;
		super();
		onHpLoaded = function(param1:Event):Void {
			var _loc2_:DisplayObject = null;
			if (Std.isOfType(param1.target, LoaderInfo)) {
				_loc2_ = cast(param1.target, LoaderInfo).content;
			}
			if (_loc2_ == null) {
				return;
			}
			var _loc3_:ToolBase = new ToolBase();
			_loc3_.addChild(_loc2_);
			_loc3_.tipText = "惠普，爱过分，爱有礼";
			addIcon(_loc3_);
			_loc3_.addEventListener(MouseEvent.CLICK, onHpClick, false, 0, true);
			_loc3_.addEventListener(MouseEvent.ROLL_OVER, onOver, false, 0, true);
			_loc3_.addEventListener(MouseEvent.MOUSE_OUT, onOut, false, 0, true);
		};
		onHpClick = function(param1:Event):Void {
			var _loc2_:String = null;
			if (LocalData.mode == "qzone" || LocalData.xymode == "qq.com") {
				_loc2_ = "";
			} else {
				_loc2_ = "";
			}
			QQOutlets.call("QZFL.dialog.create(''," + "'<iframe src=" + _loc2_ + "&id=1" + " style=\"width:650px; height:505px; border:0px\" scrolling=no border=0 frameBorder=no allowTransparency=true></iframe>', {width:650,height:505,noBorder:true})");
			ClickReportManager.reportClick("HP_Click_Icon_MC");
		};
		loadComplete = function(param1:Event):Void {
			var _loc2_:DisplayObject = null;
			if (Std.isOfType(param1.target, LoaderInfo)) {
				_loc2_ = cast(param1.target, LoaderInfo).content;
			}
			if (_loc2_ == null) {
				return;
			}
			var _loc3_:ToolBase = new ToolBase();
			_loc3_.addChild(_loc2_);
			_loc3_.tipText = "KFC有料同享 第二杯半价";
			addIcon(_loc3_);
			_loc3_.addEventListener(MouseEvent.CLICK, onKFC, false, 0, true);
			_loc3_.addEventListener(MouseEvent.ROLL_OVER, onOver, false, 0, true);
			_loc3_.addEventListener(MouseEvent.MOUSE_OUT, onOut, false, 0, true);
		};
		errorHandler = function(param1:IOErrorEvent):Void {};
		onKFC = function(param1:MouseEvent):Void {
			var _loc2_:String = "";
			if (LocalData.mode == "qzone" || LocalData.xymode == "qq.com") {
				_loc2_ = "";
			}
			QQOutlets.call("QZFL.dialog.create(''," + "'<iframe src=" + _loc2_ + "&id=1" + " style=\"width:430px; height:390px; border:0px\" scrolling=no border=0 frameBorder=no allowTransparency=true></iframe>', {width:430,height:390,noBorder:true})");
			ClickReportManager.reportClick("KFC_Click_Icon_MC");
		};
		this.fr = FRequest.getInstance();
		// 切割反射链（见类头）：FlopGiftView 类缺位时 _flopGift 恒 null，
		// getPostDataFn 尾行的 init 调用点因此不进（切割语义）
		var flopGiftClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.FlopGift.FlopGiftView");
		if (flopGiftClass != null) {
			this._flopGift = Type.createInstance(flopGiftClass, []);
		}
		this._pane = new Pane(10, 45);
		this._pane.align = Pane.ALIGN_LEFT;
		this._pane.vAlign = Pane.VALIGN_TOP;
		addChild(this._pane);
		WindowsManager.gi().leftPane = this._pane;
		this._informationIcon = new InformationIcon();
		this._informationIcon.tipText = "消息";
		this._informationIcon.addEventListener(MouseEvent.CLICK, this.informationIconClick);
		this._informationIcon.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		this._informationIcon.addEventListener(MouseEvent.MOUSE_OUT, this.onOut);
		this._informationIcon.x = 0;
		this._informationIcon.y = 4;
		this._pane.appendChild(this._informationIcon);
		this._msgIcon = new MsgIcon();
		this._msgIcon.tipText = "留言";
		this._msgIcon.addEventListener(MouseEvent.CLICK, this.msgIconClick);
		this._msgIcon.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
		this._msgIcon.addEventListener(MouseEvent.MOUSE_OUT, this.onOut);
		this._msgIcon.y = 5;
		this._pane.appendChild(this._msgIcon);
		MData.getInstance().mainData.addEventListener(MainData.GIFT_PACKAGE, this.giftPackage, false, 0, true);
		kfc = elemTextOf(e4xNorm(INI.getInstance().data), "kfc");
		if (kfc != null && kfc != "") {
			arr = kfc.split("-");
			now = CommonData.serverTime * 1000;
			start = As3.dateOf(arr[0]);
			end = As3.dateOf(arr[1]);
			if (start != null && end != null && now >= start.getTime() && now <= end.getTime()) {
				this.loadAdvertiseIcon("module/mc/kfc_mc.swf", loadComplete, errorHandler);
			}
		}
		hp = elemTextOf(e4xNorm(INI.getInstance().data), "hp");
		if (hp != null && hp != "") {
			onSuccess = function(param1:Dynamic):Void {
				if (As3.truthy(param1) && As3.truthy(As3.floatOf(Reflect.field(param1, "code")) == 1) && As3.floatOf(Reflect.field(param1, "ecode")) == 0) {
					loadAdvertiseIcon("module/mc/hpActivityRes.swf", onHpLoaded, errorHandler);
				}
			};
			arr = hp.split("-");
			now = CommonData.serverTime * 1000;
			start = As3.dateOf(arr[0]);
			end = As3.dateOf(arr[1]);
			if (start != null && end != null && now >= start.getTime() && now <= end.getTime()) {
				_api = new AppHelper();
				mode = Version.value;
				if (mode == "qplus") {
					mode = "qzone";
				}
				if (!As3.truthy(_api)) {
					return;
				}
				_api.registerNetCommand(16001, "" + mode + "cgi_farm_get_bit?bit=8");
				_api.sendRequest(16001, {}, onSuccess);
			}
		}
		// 切割反射链（见类头）：MagicalBaby/MissionActivity 类缺位整支不进
		var magicalBabyDataClass:Class<Dynamic> = cast Type.resolveClass("module.magicBaby.MagicalBabyData");
		if (magicalBabyDataClass != null
			&& As3.truthy(Reflect.callMethod(null, Reflect.field(magicalBabyDataClass, "isActive"), []))) {
			var magicalBabyClass:Class<Dynamic> = cast Type.resolveClass("module.magicBaby.MagicalBaby");
			if (magicalBabyClass != null) {
				var mb:Dynamic = Reflect.callMethod(null, Reflect.field(magicalBabyClass, "gi"), []);
				Reflect.callMethod(mb, Reflect.field(mb, "addToLeft"), [this._pane]);
			}
		}
		MissionActivityHelper.LEFT_PANE = this._pane;
		var missionActivityClass:Class<Dynamic> = cast Type.resolveClass("module.missionActivity.MissionActivity");
		if (missionActivityClass != null) {
			var ma:Dynamic = Reflect.callMethod(null, Reflect.field(missionActivityClass, "gi"), []);
			Reflect.callMethod(ma, Reflect.field(ma, "start"), []);
		}
		MData.getInstance().mainData.addEventListener(MainData.GIFT_PACKAGE, this.giftPackage, false, 0, true);
	}

	// MyIconBar.as:237-240/:242-253
	public var msg(get, set):Bool;

	private function get_msg():Bool {
		return this._msg;
	}

	private function set_msg(param1:Bool):Bool {
		this._msg = param1;
		if (param1) {
			this._msgIcon.playIcon();
		} else {
			this._msgIcon.stopIcon();
		}
		return param1;
	}

	// MyIconBar.as:255-263（unreadData 写零回写逐字——a/c 双键归零后
	// setter 重派）
	private function msgIconClick(param1:MouseEvent):Void {
		var _loc2_:Dynamic = MData.getInstance().mainData.unreadData;
		Reflect.setField(_loc2_, "a", 0);
		Reflect.setField(_loc2_, "c", 0);
		MData.getInstance().mainData.unreadData = _loc2_;
		WControl.openForName("profile", this._openTabIndex);
		this._openTabIndex = 1;
	}

	// MyIconBar.as:265-275（monthBeginClick——箭头子件摘除 +
	// MonthBeginController 反射建例（切割链，见类头）：类缺位时
	// createBox 整支不进（切割语义））
	private function monthBeginClick(param1:MouseEvent):Void {
		var _loc2_:MovieClip = cast(Std.isOfType(this.getChildByName("__monthbeginarrow__"), MovieClip) ? this.getChildByName("__monthbeginarrow__") : null, MovieClip);
		if (As3.truthy(_loc2_)) {
			removeChild(_loc2_);
			_loc2_ = null;
		}
		var controllerClass:Class<Dynamic> = cast Type.resolveClass("module.monthBegin.MonthBeginController");
		if (controllerClass != null) {
			this.monthBeginController = Type.createInstance(controllerClass, []);
			Reflect.callMethod(this.monthBeginController, Reflect.field(this.monthBeginController, "createBox"), []);
		}
	}

	// MyIconBar.as:277-280/:399-420（post setter——true 支懒建 PostIcon
	// 入列 visible false + getPostData；false 支空 if 体原文如此）
	public var post(get, set):Bool;

	private function get_post():Bool {
		return this._post;
	}

	private function set_post(param1:Bool):Bool {
		this._post = param1;
		if (param1) {
			if (this._postIcon == null) {
				this._postIcon = new PostIcon();
				this._postIcon.tipText = "公告";
				this._postIcon.y = 6;
				this._postIcon.addEventListener(MouseEvent.CLICK, this.postClick);
				this._postIcon.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
				this._postIcon.addEventListener(MouseEvent.MOUSE_OUT, this.onOut);
				this._pane.appendChild(this._postIcon);
				this._postIcon.visible = false;
				this.getPostData();
			}
		} else if (this._postIcon != null) {}
		return param1;
	}

	// MyIconBar.as:282-287（getGiftBack——宿主黄钻包回调：d 键归零、
	// gift false、转发命令层）
	public function getGiftBack(param1:Dynamic):Void {
		Reflect.setField(MData.getInstance().mainData.unreadData, "d", false);
		this.gift = false;
		Command.getInstance().mainCommand.getPackageEndFn(param1);
	}

	// MyIconBar.as:289-340（monthBeginFn——clearTimeout + MonthBeginIcon
	// 反射懒建（切割链）+ isMonthBeginToday 直调（stub 已充真身，见类头）：
	// 今日首现记 SharedObject 并挂 monthBeginArrow 素材箭头（tipMc.tip 链
	// 按 E4X month 属性或缺省文案），x+35/y+30 落位 mouseEnabled false，
	// 5000ms 后自摘除。私有方法原文无调用点——死代码逐字保留。
	// PORT-NOTE(闭包捕获)：原文 setTimeout 闭包读写外层 _arrow（里层
	// 置 null）——Haxe 闭包按引用捕获局部变量，直用同名同形）
	private function monthBeginFn():Void {
		var _iniData:Dynamic = null;
		var _arrow:MovieClip = null;
		As3.clearTimeout(this.beginTimer);
		_iniData = GameProxy.iniData;
		if (this.monthBegin == null) {
			var iconClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.MonthBeginIcon");
			if (iconClass != null) {
				this.monthBegin = Type.createInstance(iconClass, []);
			}
			if (this.monthBegin != null) {
				Reflect.setField(this.monthBegin, "tipText", "大礼包");
				this.monthBegin.addEventListener(MouseEvent.CLICK, this.monthBeginClick);
				this.monthBegin.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
				this.monthBegin.addEventListener(MouseEvent.MOUSE_OUT, this.onOut);
				this._pane.appendChild(cast(this.monthBegin, DisplayObject));
				if (MonthBeginModel.gi().isMonthBeginToday(As3.intOf(Reflect.field(MData.getInstance().mainData.host, "uId")))) {
					LocalData.getInstance().setObject("monthbegin_" + Std.string(Reflect.field(MData.getInstance().mainData.host, "uId")), CommonData.serverTime);
					_arrow = cast(Std.isOfType(this.getChildByName("__monthbeginarrow__"), MovieClip) ? this.getChildByName("__monthbeginarrow__") : null, MovieClip);
					if (_arrow == null) {
						_arrow = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("monthBeginArrow"), MovieClip) ? MaterialLib.getInstance().getMaterial("monthBeginArrow") : null, MovieClip);
						_arrow.name = "__monthbeginarrow__";
						var monthAttr:String = monthBeginMonthAttr(_iniData);
						if (monthAttr != null) {
							cast(As3.childOf(As3.childOf(_arrow, "tipMc"), "tip"), TextField).text = monthAttr + "礼包\n火热促销中";
						} else {
							cast(As3.childOf(As3.childOf(_arrow, "tipMc"), "tip"), TextField).text = "月末大礼包\n火热促销中";
						}
						addChild(_arrow);
					}
					_arrow.x = As3.floatOf(this.monthBegin.x) + 35;
					_arrow.y = As3.floatOf(this.monthBegin.y) + 30;
					_arrow.mouseEnabled = false;
					As3.setTimeout(function():Void {
						if (As3.truthy(_arrow)) {
							if (As3.truthy(_arrow.parent)) {
								_arrow.parent.removeChild(_arrow);
								_arrow = null;
							}
						}
					}, 5000);
				}
			}
		}
	}

	// MyIconBar.as:342-368（showYellowPackage——available 整支在独立部署
	// 恒不进；内部键值拼装/双支黄钻态分流逐字——两支同带 yellowstatus/
	// yellowlevel 双尾参共六参；QQOutlets.call 只收容五位置参，第六参
	// yellowlevel 以参数数组直挂保持原文参数序列）
	private function showYellowPackage(param1:Bool):Void {
		var _loc2_:String = null;
		var _loc3_:Int = 0;
		var _loc4_:MainData = null;
		var _loc5_:String = null;
		var _loc6_:String = null;
		var _loc7_:String = null;
		if (QQOutlets.available) {
			_loc3_ = As3.intOf(CommonData.serverTime);
			_loc4_ = MData.getInstance().mainData;
			_loc5_ = CommonData.getKey();
			_loc6_ = Std.string(_loc3_);
			_loc7_ = MainData.getKey2();
			_loc2_ = "farmKey=" + _loc5_ + "&farmTime=" + _loc6_ + "&pastureKey=" + _loc7_ + "&uIdx=" + _loc4_.getHostId;
			if (JSProxy.addCallBackProxy != null) {
				var cb:Dynamic = JSProxy.addCallBackProxy;
				Reflect.callMethod(null, cb, ["getGiftBack", this.getGiftBack]);
			}
			if (Std.string(Reflect.field(MData.getInstance().mainData.currentUser, "yellowstatus")) != "0") {
				QQOutlets.call("C.canvas.showYellowPackage", 358, param1 == true ? false : true, _loc2_, Reflect.field(MData.getInstance().mainData.currentUser, "yellowstatus"));
			} else {
				QQOutlets.call("C.canvas.showYellowPackage", 358, false, _loc2_, Reflect.field(MData.getInstance().mainData.currentUser, "yellowstatus"));
			}
		}
	}

	// MyIconBar.as:370-373
	public var gift(get, set):Bool;

	private function get_gift():Bool {
		return this._gift;
	}

	// MyIconBar.as:531-561（gift setter——GiftIcon 反射懒建（切割链，
	// 见类头）；黄钻态分流：vip 用户 playIcon/stopIcon 早退，非 vip 恒
	// NoVipIcon——双支 NoVipIcon 重复是原文形态逐字。切割类缺位时
	// _giftIcon 恒 null，分流支不进（切割语义））
	private function set_gift(param1:Bool):Bool {
		this._gift = param1;
		if (this._giftIcon == null) {
			var iconClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.GiftIcon");
			if (iconClass != null) {
				this._giftIcon = Type.createInstance(iconClass, []);
				Reflect.setField(this._giftIcon, "tipText", "礼包");
				this._giftIcon.addEventListener(MouseEvent.CLICK, this.giftClick);
				this._giftIcon.addEventListener(MouseEvent.ROLL_OVER, this.onOver);
				this._giftIcon.addEventListener(MouseEvent.MOUSE_OUT, this.onOut);
				this._pane.appendChild(cast(this._giftIcon, DisplayObject));
			}
		}
		if (this._giftIcon == null) {
			return param1;
		}
		if (this._gift) {
			if (Std.string(Reflect.field(MData.getInstance().mainData.currentUser, "yellowstatus")) != "0") {
				this._giftIcon.playIcon();
				return param1;
			}
			this._giftIcon.NoVipIcon();
		} else {
			if (Std.string(Reflect.field(MData.getInstance().mainData.currentUser, "yellowstatus")) != "0") {
				this._giftIcon.stopIcon();
				return param1;
			}
			this._giftIcon.NoVipIcon();
		}
		return param1;
	}

	// MyIconBar.as:375-380（vipReturnGiftWindowConfirm——原文无调用点的
	// 死代码，逐字保留）
	private function vipReturnGiftWindowConfirm():Void {
		MainData.vipReturnGift = false;
		MData.getInstance().mainData.VipReturnPackage = [];
		Command.getInstance().mainCommand.getVipReturnPackageEnd();
	}

	// MyIconBar.as:382-385/:518-529
	public var information(get, set):Bool;

	private function get_information():Bool {
		return this._information;
	}

	private function set_information(param1:Bool):Bool {
		this._information = param1;
		if (param1) {
			this._informationIcon.playIcon();
		} else {
			this._informationIcon.stopIcon();
		}
		return param1;
	}

	// MyIconBar.as:387-397
	private function giftClick(param1:MouseEvent):Void {
		if (MainData.isNewUser == "2") {
			Command.getInstance().mainCommand.getGifts();
		} else {
			this.showYellowPackage(this._gift);
		}
	}

	// MyIconBar.as:422-428
	public function addIcon(param1:ToolBase):Void {
		if (As3.truthy(param1)) {
			this._pane.appendChild(param1);
		}
	}

	// MyIconBar.as:430-437
	private function informationIconClick(param1:MouseEvent):Void {
		var _loc2_:Dynamic = MData.getInstance().mainData.unreadData;
		Reflect.setField(_loc2_, "a", 0);
		Reflect.setField(_loc2_, "c", 0);
		MData.getInstance().mainData.unreadData = _loc2_;
		WControl.openForName("profile", 0);
	}

	// MyIconBar.as:439-447
	private function postClick(param1:MouseEvent):Void {
		var _loc2_:PostWindow = new PostWindow();
		_loc2_.text = this.postText;
		LocalData.getInstance().setObject("postText_mc", this.postText);
		this._postIcon.stopIcon();
		WControl.open(_loc2_);
		LocalData.getInstance().setObject("postClicked", true);
	}

	// MyIconBar.as:449-511（getPostDataFn 逐字——code==1 主支：content
	// 非空+图标在+me 三门内可见性/已读比对/playIcon 双闸/空串摘除；
	// resetUnread 转发；else if 缓存回填/错误摘除；尾段 _giftIcon 真值
	// 重排入列、have_new_sysmsg 开 tab4、have_new_warnmsg 强弹 +
	// CHEAT_NC 记错、_flopGift.init 尾行（切割实例 null 时原文是
	// null 引用崩溃——切割语义下以 null 门跳过，见类头））
	private function getPostDataFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:Bool = false;
		var _loc4_:PostWindow = null;
		if (As3.floatOf(Reflect.field(param1, "code")) == 1) {
			if (As3.truthy(Reflect.field(param1, "content") != null) && As3.truthy(this._postIcon) && MData.getInstance().mainData.me) {
				this._postIcon.visible = true;
				this.postText = Reflect.field(param1, "content");
				_loc2_ = cast(Std.isOfType(LocalData.getInstance().getObject("postText_mc"), String) ? LocalData.getInstance().getObject("postText_mc") : null, String);
				_loc3_ = As3.truthy(LocalData.getInstance().getObject("postClicked"));
				if (!As3.eqString(_loc2_, this.postText) && this.postText != "") {
					LocalData.getInstance().setObject("postClicked", false);
					this._postIcon.playIcon();
				}
				if (!_loc3_) {
					if (this._postIcon != null) {
						this._postIcon.playIcon();
					}
				}
				if (this.postText == "") {
					this._pane.removeChild(this._postIcon);
				}
			}
			Command.getInstance().mainCommand.resetUnread(Reflect.field(param1, "have_new_feeds"));
		} else if (As3.truthy(LocalData.getInstance().getObject("postText_mc"))) {
			this.postText = cast(Std.isOfType(LocalData.getInstance().getObject("postText_mc"), String) ? LocalData.getInstance().getObject("postText_mc") : null, String);
		} else if (As3.floatOf(Reflect.field(param1, "code")) != 1) {
			if (As3.truthy(this._postIcon) && this._pane.contains(this._postIcon)) {
				this._pane.removeChild(this._postIcon);
			}
		}
		if (As3.truthy(this._giftIcon)) {
			this._pane.appendChild(cast(this._giftIcon, DisplayObject));
		}
		if (Reflect.field(param1, "have_new_sysmsg") == true) {
			this.msg = true;
			this._openTabIndex = 4;
		}
		if (Reflect.field(param1, "have_new_warnmsg") == true) {
			_loc4_ = new PostWindow();
			_loc4_.text = this.postText;
			LocalData.getInstance().setObject("postText_mc", this.postText);
			WControl.open(_loc4_);
			LocalData.getInstance().setObject("postClicked", true);
			EventRecorder.recordErrorEvent(EventRecorder.CHEAT_NC, 0, EventRecorder.FAULT_ERROR);
		}
		if (this._flopGift != null) {
			Reflect.callMethod(this._flopGift, Reflect.field(this._flopGift, "init"), [this._pane]);
		}
	}

	// MyIconBar.as:513-516（`as ToolBase` → isOfType 门 + cast）
	private function onOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip",
			cast(Std.isOfType(param1.currentTarget, ToolBase) ? param1.currentTarget : null, ToolBase).tipText);
	}

	// MyIconBar.as:563-566
	public function getPostData():Void {
		Command.getInstance().mainCommand.getNotice(this.getPostDataFn);
	}

	// MyIconBar.as:568-574（giftWindowConfirm——原文无调用点的死代码，
	// 逐字保留）
	private function giftWindowConfirm():Void {
		var _loc1_:Dynamic = MData.getInstance().mainData.unreadData;
		Reflect.setField(_loc1_, "d", 0);
		MData.getInstance().mainData.unreadData = _loc1_;
		Command.getInstance().mainCommand.getPackageEnd();
	}

	// MyIconBar.as:576-579
	private function onOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// MyIconBar.as:581-593（loadAdvertiseIcon——广告图标加载链逐字；
	// NETWORK_ERROR 在 openfl 被裁（AIR 专有）——按 AS3 常量值
	// "networkError" 照挂（NPContainer:148 同款先例））
	private function loadAdvertiseIcon(param1:String, param2:Dynamic, param3:Dynamic):Void {
		if (param1 == "" || param1 == null) {
			return;
		}
		param1 = GetCropID.addPrefix(param1);
		var _loc4_:Loader = new Loader();
		_loc4_.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, param3);
		_loc4_.contentLoaderInfo.addEventListener("networkError", param3);
		_loc4_.contentLoaderInfo.addEventListener(Event.COMPLETE, param2);
		_loc4_.load(new URLRequest(param1), new LoaderContext(true, ApplicationDomain.currentDomain, SecurityDomain.currentDomain));
	}

	// MyIconBar.as:595-601（giftPackage——GiftWindow 反射建例（切割链，
	// 见类头）：类缺位时窗不开（切割语义）；confirmHandler/giftData 双
	// 字段写走 Reflect.setField（Dynamic 写分流））
	private function giftPackage(param1:Event):Void {
		var windowClass:Class<Dynamic> = cast Type.resolveClass("mc.view.main.leftInfo.GiftWindow");
		if (windowClass != null) {
			var _loc2_:Dynamic = Type.createInstance(windowClass, []);
			Reflect.setField(_loc2_, "confirmHandler", this.giftWindowConfirm);
			Reflect.setField(_loc2_, "giftData", MData.getInstance().mainData.giftPackage);
			WControl.open(cast _loc2_);
		}
	}

	// E4X 手译助手（McAPI/ModuleManager 同款元件）：Document → firstElement 穿透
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

	// `String(ini.kfc)`——子元素文本内容的 String 化；元素缺失是空
	// XMLList → 空串
	private function elemTextOf(root:Xml, name:String):String {
		if (root == null) {
			return "";
		}
		for (e in root.elementsNamed(name)) {
			var buf = new StringBuf();
			for (n in e) {
				if (n.nodeType == Xml.PCData || n.nodeType == Xml.CData) {
					buf.add(n.nodeValue);
				}
			}
			return buf.toString();
		}
		return "";
	}

	// `iniData.submodule.module.(@name=="monthbegin").@month` 的真值
	// 通道：首个匹配 module 的 month 属性，**属性缺失（含无匹配）→
	// null**（E4X 空 XMLList 判假），属性在而值为空串 → 空串（E4X
	// 非空 XMLList 判真——原文 truthy 分支同义）
	private function monthBeginMonthAttr(iniData:Dynamic):String {
		var root:Xml = e4xNorm(iniData);
		if (root == null) {
			return null;
		}
		for (sub in root.elementsNamed("submodule")) {
			for (m in sub.elementsNamed("module")) {
				if (m.get("name") == "monthbegin") {
					return m.get("month");
				}
			}
		}
		return null;
	}
}
