package mc.view.main.head;

import com.qzone.corelib.js.JSProxy;
import com.qzone.qui.makers.ButtonMaker;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.fBridge.FRequest;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.main.tip.TipControl;
import mc.view.newicontip.NewIconTipController;
import mc.view.newicontip.NewIconTipLayer;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import shim.As3;

/**
 * mc.view.main.head.HeadToolBar —— HeadToolBar.as 逐句对应（issue #93）。
 * 顶栏右端工具条：农场/牧场/餐厅/加工坊/仓库/商店/装饰七素材钮（ctor
 * 装配——餐厅按 INI 配置 restaurantEnterCfg.@open 条件建、加工坊按
 * parameters.mill 条件入树并 enforceMill，iconNO 素材子件显隐门），
 * 悬停 tipsArray 七条文案，点击转发 ViewEvent.CHILD_CLICK（餐厅是
 * 例外——iconNO 已解锁则 JSProxy.toApp 跳宿主应用、否则 alertWindow
 * 弹等级提示）；setPosition 流式横排（起始 x0 y15、间距入参）+
 * NewIcon 贴装饰钮右上（mouseChildren/Enabled false）；checkForceOpen
 * 读 INI limitSales 限时促销配置——过期窗内 NewIconTipController 定点
 * 提示（826,58）+ cgi_fetch_strategy_rules bitpos 回 bit_flag 真开
 * 商店窗。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/HeadToolBar.as。
 *
 * PORT-NOTE（时间轴具名子件）：buttonX.iconNO/iconNEW 是素材时间轴具名
 * 子件 → As3.childOf 取出强转 DisplayObject 再读写 visible（CLAUDE.md
 * Dynamic 写三分流之具名子件路）。
 * PORT-NOTE（E4X）：data.logic.restaurantEnterCfg.@open——先下钻 <logic>
 * 子元素再查属性（两级下钻逐字）；属性在（含空串）即真、缺位为假
 * （E4X 非空 XMLList 真值语义——Xml.get 缺位回 null、在回串（空串也是
 * 串），按 null 判存在即原文 truthiness）。
 * PORT-NOTE（死代码逐字）：callJS/onLoaderComplete/refreshButtonIcon/
 * showRestaurantInfo(param1>=0 替换)/enterRestaurant——onLoaderComplete
 * 无 addEventListener 挂点、callJS 唯一调用点在死方法体内、
 * refreshButtonIcon 无调用点；showRestaurantInfo/enterRestaurant 经
 * buttonClickHandler 可达。全部照译不裁。
 * PORT-NOTE（宿主集成）：JSProxy.isAppInstall/toApp 走 QQOutlets 决策族
 * ——独立部署恒走非宿主兜底（isAppInstall else 支同步回调 false）。
 */
@:keep
class HeadToolBar extends Sprite {
	// HeadToolBar.as:30-38
	private var tipsArray:Dynamic = {
		MC: "我的牧场",
		farm: "我的农场",
		warehouse: "仓库（动物产品、未放养幼仔在这）",
		shop: "牧场商店（来这里领养幼仔）",
		decorate: "装饰牧场",
		mill: "加工坊（可加工化肥、罐头等）",
		restaurant: "我的餐厅"
	};
	private var buttonDial:MovieClip;
	private var mainData:MainData;
	private var buttonMC:MovieClip;
	private var restaurantPopUpTip:String;
	private var buttonFarm:MovieClip;
	private var buttonRestaurant:MovieClip;
	private var buttonShop:MovieClip;
	private var restaurantAppId:Int;
	private var buttonDecorate:Sprite;
	private var buttonMill:MovieClip;
	private var buttonWarehouse:MovieClip;
	private var restaurantFarmLevel:Int;
	private var newIcon:Sprite;
	private var bShowNewIcon:Bool;

	// HeadToolBar.as:68-143（ctor 七钮装配逐字——farm/MC 恒建；restaurant
	// 条件建（INI restaurantEnterCfg.@open 属性真值）+ refreshRestaurantIcon
	// (372,true) 初始化；mill 恒建但**入树按 parameters.mill 真值门**且
	// 入树支内 enforceMill；warehouse/shop/decorate 恒建恒入树；NewIcon
	// 恒入树（位置在 setPosition 排））
	public function new() {
		super();
		this.mainData = MData.getInstance().mainData;
		this.mainData.addEventListener(MainData.HOST_CHANGE, this.checkForceOpen);
		this.buttonFarm = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonFarm"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonFarm") : null, MovieClip);
		this.buttonFarm.name = "farm";
		this.buttonFarm.cacheAsBitmap = true;
		this.buttonFarm.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonFarm.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonFarm.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.buttonFarm);
		ButtonMaker.addTarget(this.buttonFarm);
		this.buttonMC = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonMC"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonMC") : null, MovieClip);
		this.buttonMC.name = "MC";
		this.buttonMC.cacheAsBitmap = true;
		this.buttonMC.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonMC.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonMC.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.buttonMC);
		ButtonMaker.addTarget(this.buttonMC);
		// `INI.getInstance().data.logic.restaurantEnterCfg.@open`：先下钻
		// <logic> 子元素再取 restaurantEnterCfg 的 open 属性；属性**在**（含
		// 空串）即真、缺位为假（E4X 非空 XMLList 真值——Xml.get 对缺位回
		// null、对在回串（空串也回 ""），直接判 null 即原文语义）
		if (e4xAttrOfChild(e4xChildOf(e4xNorm(INI.getInstance().data), "logic"), "restaurantEnterCfg", "open") != null) {
			this.buttonRestaurant = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonRestaurant"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonRestaurant") : null, MovieClip);
			ButtonMaker.addTarget(this.buttonRestaurant);
			this.buttonRestaurant.name = "restaurant";
			this.buttonRestaurant.cacheAsBitmap = true;
			this.buttonRestaurant.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
			this.buttonRestaurant.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
			this.buttonRestaurant.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
			cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible = true;
			addChild(this.buttonRestaurant);
			this.restaurantAppId = 372;
			this.refreshRestaurantIcon(372, true);
		}
		this.buttonMill = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonMill"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonMill") : null, MovieClip);
		ButtonMaker.addTarget(this.buttonMill);
		this.buttonMill.name = "mill";
		this.buttonMill.cacheAsBitmap = true;
		this.buttonMill.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonMill.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonMill.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		this.mainData.addEventListener("refreshMillIcon", this.refreshMillIcon);
		if (As3.truthy(Reflect.field(LocalData.parameters, "mill"))) {
			addChild(this.buttonMill);
			this.refreshMillIcon(null);
			Command.getInstance().mainCommand.enforceMill();
		}
		this.buttonWarehouse = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonWarehouse"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonWarehouse") : null, MovieClip);
		this.buttonWarehouse.name = "warehouse";
		this.buttonWarehouse.cacheAsBitmap = true;
		this.buttonWarehouse.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonWarehouse.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonWarehouse.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.buttonWarehouse);
		ButtonMaker.addTarget(this.buttonWarehouse);
		this.buttonShop = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonShop"), MovieClip) ? MaterialLib.getInstance().getMaterial("ButtonShop") : null, MovieClip);
		this.buttonShop.name = "shop";
		this.buttonShop.cacheAsBitmap = true;
		this.buttonShop.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonShop.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonShop.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.buttonShop);
		ButtonMaker.addTarget(this.buttonShop);
		this.buttonDecorate = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("ButtonDecorate2"), Sprite) ? MaterialLib.getInstance().getMaterial("ButtonDecorate2") : null, Sprite);
		this.buttonDecorate.name = "decorate";
		this.buttonDecorate.cacheAsBitmap = true;
		this.buttonDecorate.addEventListener(MouseEvent.CLICK, this.buttonClickHandler);
		this.buttonDecorate.addEventListener(MouseEvent.ROLL_OVER, this.toolRollOver);
		this.buttonDecorate.addEventListener(MouseEvent.ROLL_OUT, this.toolRollOut);
		addChild(this.buttonDecorate);
		ButtonMaker.addTarget(this.buttonDecorate);
		this.newIcon = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("NewIcon"), Sprite) ? MaterialLib.getInstance().getMaterial("NewIcon") : null, Sprite);
		addChild(this.newIcon);
	}

	// HeadToolBar.as:145-148（tipsArray 键按 currentTarget.name 取——name
	// 是 DisplayObject 真属性，Dynamic 键读走 Reflect.field）
	private function toolRollOver(param1:MouseEvent):Void {
		TipControl.show("MouseTip", Reflect.field(this.tipsArray, param1.currentTarget.name));
	}

	// HeadToolBar.as:150-171（setPosition 逐字——x 从 0 起、y 恒 15、
	// 间距入参；**numChildren 含 newIcon 本身**——它也参与横排（原文
	// 如此），排完再把它钉到装饰钮右上 +35/+2 并双 mouse 关）
	public function setPosition(param1:Int = 0):Void {
		var _loc3_:Int = 0;
		var _loc7_:DisplayObject = null;
		var _loc2_:Int = 15;
		_loc3_ = param1;
		var _loc4_:Int = 0;
		var _loc5_:Int = this.numChildren;
		var _loc6_:Int = 0;
		while (_loc6_ < _loc5_) {
			_loc7_ = this.getChildAt(_loc6_);
			_loc7_.x = _loc4_;
			_loc7_.y = _loc2_;
			// 原文 `_loc4_` 是 int——每次迭代 width（Number）累加后向 int
			// 截断重窄化，x 坐标逐像素取整（As3.intOf 保形）
			_loc4_ = As3.intOf(_loc4_ + _loc7_.width + _loc3_);
			_loc6_++;
		}
		this.newIcon.x = this.buttonDecorate.x + 35;
		this.newIcon.y = this.buttonDecorate.y + 2;
		this.newIcon.mouseChildren = false;
		this.newIcon.mouseEnabled = false;
	}

	// HeadToolBar.as:173-192（refreshRestaurantIcon 逐字——param2 真即解锁；
	// 否则黄钻>0 解锁；== -1 锁；否则按 hostLevel 与 restaurantFarmLevel
	// 比较反显；yellowstatus 松等族 → floatOf）
	private function refreshRestaurantIcon(param1:Int, param2:Bool):Void {
		var _loc3_:Int = this.restaurantFarmLevel;
		if (param2) {
			cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible = false;
		} else if (As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) > 0) {
			cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible = false;
		} else if (_loc3_ == -1) {
			cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible = true;
		} else {
			cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible = this.mainData.hostLevel >= _loc3_ ? false : true;
		}
	}

	// HeadToolBar.as:194-219（refreshButtonIcon——原文无调用点的死方法，
	// 逐字保留；黄钻等级门槛三段——yellowstatus>=1 或 param3==0 门内再分
	// (param3==1 且 yellowlevel 0/1 → 解锁) / (yellowlevel>=param3 →
	// 解锁) / 否则锁）
	private function refreshButtonIcon(param1:Bool, param2:MovieClip, param3:Int):Void {
		if (param1) {
			cast(As3.childOf(param2, "iconNO"), DisplayObject).visible = false;
		} else if (As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) >= 1 || param3 == 0) {
			if (param3 == 1 && (As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) == 0 || As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) == 1)) {
				cast(As3.childOf(param2, "iconNO"), DisplayObject).visible = false;
			} else if (As3.floatOf(Reflect.field(this.mainData.host, "yellowlevel")) >= param3) {
				cast(As3.childOf(param2, "iconNO"), DisplayObject).visible = false;
			} else {
				cast(As3.childOf(param2, "iconNO"), DisplayObject).visible = true;
			}
		} else {
			cast(As3.childOf(param2, "iconNO"), DisplayObject).visible = true;
		}
	}

	// HeadToolBar.as:221-224
	private function toolRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// HeadToolBar.as:226-229（callJS——唯一调用点在死方法 onLoaderComplete
	// 尾，生产不可达，逐字保留）
	private function callJS():Void {
		JSProxy.isAppInstall(372, this.refreshRestaurantIcon);
	}

	// HeadToolBar.as:231-245（onLoaderComplete——无 URLLoader 挂点的死方法，
	// 逐字保留；E4X 元素文本/属性读 + iconNEW 显隐 + callJS 尾）
	private function onLoaderComplete(param1:Event):Void {
		var _loc2_:Dynamic = param1.currentTarget;
		_loc2_.removeEventListener(Event.COMPLETE, this.onLoaderComplete);
		var _loc3_:Xml = xmlFirstElementOf(Reflect.field(_loc2_, "data"));
		this.restaurantAppId = As3.intOf(elemTextOf(e4xChildOf(_loc3_, "restaurantAppId")));
		if (xmlHasElement(_loc3_, "restaurantFarmLevel")) {
			this.restaurantFarmLevel = As3.intOf(elemTextOf(e4xChildOf(_loc3_, "restaurantFarmLevel")));
		}
		this.restaurantPopUpTip = elemTextOf(e4xChildOf(_loc3_, "restaurantTip"));
		this.bShowNewIcon = As3.intOf(elemTextOf(e4xChildOf(_loc3_, "restaurantNewIcon"))) != 0;
		cast(As3.childOf(this.buttonRestaurant, "iconNEW"), DisplayObject).visible = this.bShowNewIcon;
		this.callJS();
	}

	// HeadToolBar.as:247-280（checkForceOpen 逐字——自摘 HOST_CHANGE 监听；
	// limitSales[0] 空早返；`new Date(@end).time` 解析失败 Invalid Date
	// 比较恒假 ≡ 跳过提示窗（As3.dateOf null 同语义 null 闸）；窗内
	// NewIconTipController.show((826,58), tip, NEW_ACTIVITY_TIP)；
	// cgi_fetch_strategy_rules bitpos=id 回包 bit_flag 真即开商店窗）
	private function checkForceOpen(param1:Event = null):Void {
		this.mainData.removeEventListener(MainData.HOST_CHANGE, this.checkForceOpen);
		var limitSales:Xml = e4xChildOf(e4xNorm(INI.getInstance().data), "limitSales");
		if (As3.truthy(limitSales)) {
			var config:Xml = limitSales;
			if (config == null) {
				return;
			}
			var endStr:String = config.get("end");
			var endDate:Date = endStr != null ? As3.dateOf(endStr) : null;
			var tipEndTime:Float = endDate != null ? endDate.getTime() : Math.NaN;
			var nowTime:Float = CommonData.serverTime * 1000;
			if (nowTime < tipEndTime) {
				var position:Point = new Point(826, 58);
				NewIconTipController.show(position, config.get("tip"), NewIconTipLayer.NEW_ACTIVITY_TIP);
			}
			var bitpos:Int = As3.intOf(config.get("id"));
			FRequest.getInstance().postRequest("cgi_fetch_strategy_rules", {bitpos: bitpos}, function(param1:Dynamic):Void {
				var _loc2_:WindowEvent = null;
				if (Reflect.field(param1, "bit_flag") != null && Reflect.field(param1, "bit_flag") == true) {
					_loc2_ = new WindowEvent(WindowEvent.OPEN);
					_loc2_.windowName = "shop";
					ViewControl.getInstance().dispatchEvent(_loc2_);
				}
			});
		}
	}

	// HeadToolBar.as:282-290（showRestaurantInfo——param1>=0 时 @level 占位
	// 正则替换；EReg 通道）
	private function showRestaurantInfo(param1:Int):Void {
		var _loc2_:String = "<br/><p align='center'>" + this.restaurantPopUpTip + "</p>";
		if (param1 >= 0) {
			_loc2_ = new EReg("@level", "").replace(_loc2_, Std.string(param1));
		}
		Command.getInstance().mainCommand.alertWindow("error", _loc2_);
	}

	// HeadToolBar.as:292-303（refreshMillIcon——millOpened 反显 iconNO；
	// _loc2_ millLimitYDLevel 取了不用是原文死量，逐字保留）
	private function refreshMillIcon(param1:Event = null):Void {
		var _loc2_:Float = this.mainData.millLimitYDLevel;
		if (this.mainData.millOpened) {
			cast(As3.childOf(this.buttonMill, "iconNO"), DisplayObject).visible = false;
		} else {
			cast(As3.childOf(this.buttonMill, "iconNO"), DisplayObject).visible = true;
		}
	}

	// HeadToolBar.as:305-309
	private function enterRestaurant():Void {
		var _loc1_:Int = this.restaurantAppId;
		JSProxy.toApp(_loc1_, "");
	}

	// HeadToolBar.as:311-333（buttonClickHandler 逐字——restaurant 例外路：
	// iconNO 已解锁（visible==false）→ 跳宿主应用，否则弹等级提示并
	// return；其余钮统一 ViewEvent.CHILD_CLICK 带 target/name 上抛）
	private function buttonClickHandler(param1:MouseEvent):Void {
		var _loc3_:Int = 0;
		if (param1.currentTarget.name == "restaurant") {
			_loc3_ = this.restaurantFarmLevel;
			if (this.buttonRestaurant != null
				&& As3.childOf(this.buttonRestaurant, "iconNO") != null
				&& cast(As3.childOf(this.buttonRestaurant, "iconNO"), DisplayObject).visible == false) {
				this.enterRestaurant();
			} else {
				this.showRestaurantInfo(_loc3_);
			}
			return;
		}
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.CHILD_CLICK);
		_loc2_.data = {
			target: param1.currentTarget,
			name: param1.currentTarget.name
		};
		dispatchEvent(_loc2_);
	}

	// —— E4X 手工翻译辅助（与 Master2.hx/MyIconBar.hx 同款逐字语义）——

	// Document 节点取根元素；已是元素原样返回
	private function e4xNorm(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		if (!Std.isOfType(x, Xml)) {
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

	// `xml.elements(name)[0]`：首个具名子元素
	private function e4xChildOf(root:Xml, name:String):Xml {
		if (root == null) {
			return null;
		}
		for (e in root.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// `xml.child.@attr`：具名子元素的属性读（缺失 → null）
	private function e4xAttrOfChild(root:Xml, child:String, attr:String):String {
		var e:Xml = e4xChildOf(root, child);
		if (e == null) {
			return null;
		}
		return e.get(attr);
	}

	// `xml.hasOwnProperty("child")`：具名子元素存在判
	private function xmlHasElement(root:Xml, name:String):Bool {
		return e4xChildOf(root, name) != null;
	}

	// 元素文本内容（空元素 → ""）
	private function elemTextOf(e:Xml):String {
		if (e == null) {
			return null;
		}
		var first:Xml = e.firstChild();
		return first != null ? first.nodeValue : "";
	}
}
