package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.core.LipiSkin;
import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import com.qzone.utils.StringUtil;
import common.MaterialLib;
import mc.control.Command;
import mc.control.DiyItemCommand;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.fBridge.EventRecorder;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.BaseWindow;
import mc.view.common.ConfirmWindow;
import mc.view.farm.GetCropID;
import mc.view.main.tip.TipControl;
import mc.view.main.windowControl.WControl;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TextEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.main.window.shop.ShopDiyWindow —— ShopDiyWindow.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。装饰购买窗（500x355，
 * windowName "ShopDiyWindow"）：setRadioButton 按黄钻等级/金币/元宝价
 * 布四电台（VIP免费/金币买/元宝买/财付通买）的使能与选中态，
 * okButtonClick 四分派 diyByYellowLvl/useGoldBuy/useFbBuy/useCFTBuy。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyWindow.as。
 *
 * write-tests stub：init/setData/setRadioButton 依赖素材 ShopDiyForm 与
 * RadioButton 装配（eval 不可跑）掷 stub；diyByYellowLvl/confirmButtonClick/
 * useFbBuy/useCFTBuy/cftBuyThing/okButtonClick/getCftPrice/createDashedLine
 * 为忠实直译（派单参数与折价公式是纯逻辑钉面）。
 * PORT-NOTE(qq-outlet)：ExternalInterface.call → QQOutlets.call。
 * PORT-NOTE：`data["FBPrice"] != 0`/`yellowstatus >= 1` 等 AS3 松等
 * → As3.floatOf；data/host 键经 Reflect（scan_dyn_writes 禁令）。
 */
@:keep
class ShopDiyWindow extends BaseWindow {
	// ShopDiyWindow.as:38
	private static final DIYTYPE:Int = 6;

	// ShopDiyWindow.as:40-91
	private var cftButton:LipiButton;
	private var rbtnDiy:RadioButton;
	private var confirmButton:LipiButton;
	private var tip:TextField;
	private var detailText:String = "";
	private var _form:Dynamic;
	private var isinit:Bool = false;
	private var rbtnQB:RadioButton;
	private var userMoney:Float = 0;
	private var radioGroup:RadioGroup;
	private var linkText:TextField;
	private var cancelButton:LipiButton;
	private var _directionText:TextField;
	private var errorText:ErrorText;
	private var qMoneyButton:LipiButton;
	private var _btnConfirm:LipiButton;
	private var rbtnCFT:RadioButton;
	private var cLevel:Int = 99;
	private var rbtnJB:RadioButton;
	private var textDefaultFormat:TextFormat;
	private var _cancelConfirm:LipiButton;
	private var _shopToolForm:MovieClip;

	// ShopDiyWindow.as:66（const 实例字段——AS3 const 非 static，照译 final 字段）
	private final diyLimitYDLevel:Int = 4;

	// ShopDiyWindow.as:86-91
	private final boxLoc:Dynamic = {
		n0: 5,
		n1: 10,
		n2: 38,
		n3: 55
	};

	// ShopDiyWindow.as:93-102
	public function new() {
		super();
		width = 500;
		height = 355;
		titleIMG = MaterialLib.getInstance().getClass("DiyWindowTitle");
		windowName = "ShopDiyWindow";
		mode = true;
		ViewControl.getInstance().addEventListener("showWindow", this.showWindow);
	}

	// ShopDiyWindow.as:104-119（useCFTBuy——cftBuyThing + CFT_BUYZS 埋点；
	// yellowstatus 价格计算后未用（原版死代码照译））
	private function useCFTBuy():Void {
		var _loc3_:Float = Math.NaN;
		var _loc1_:ConfirmWindow = new ConfirmWindow();
		var _loc2_:Dynamic = MData.getInstance().mainData.host;
		if (Reflect.field(_loc2_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
			_loc3_ = As3.floatOf(Reflect.field(data, "YFBPrice"));
		} else {
			_loc3_ = As3.floatOf(Reflect.field(data, "FBPrice"));
		}
		this.cftBuyThing();
		EventRecorder.recordSueecssEvent(EventRecorder.CFT_BUYZS, 0, null, 10);
	}

	// ShopDiyWindow.as:121-126
	private function setRaidoStyle(param1:RadioButton):Void {
		param1.textDefaultFormat = this.getTextDefaultFormat();
		param1.textDisabledFormat = this.getTextDisabledFormat();
		param1.textSelectedFormat = this.getTextDefaultFormat();
	}

	// ShopDiyWindow.as:128-162（init——errorText/ShopDiyForm 素材/tip/预览钮
	// 装配 + setRadioButton + setData。素材装配面 write-tests 掷 stub）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyWindow.as:164-171
	private function getTextDisabledFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 8947848, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// ShopDiyWindow.as:173-176
	private function useGoldBuy():Void {
		this.confirmButtonClick();
	}

	// ShopTinWindow 同款 / ShopDiyWindow.as:178-195（cftBuyThing——
	// verifyCFTRequest(itemId,itemName,DIYTYPE=6,1)，inGameBuyType="DIY"，
	// inGameBuyObject.itemID/exp，WControl.close。派单参数纯逻辑钉面）
	private function cftBuyThing():Void {
		var _loc2_:Float = Math.NaN;
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		if (Reflect.field(_loc1_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc1_, "yellowstatus")) >= 1) {
			_loc2_ = As3.floatOf(Reflect.field(data, "YFBPrice"));
		} else {
			_loc2_ = As3.floatOf(Reflect.field(data, "FBPrice"));
		}
		Command.getInstance().mainCommand.verifyCFTRequest(As3.intOf(Reflect.field(data, "itemId")), Reflect.field(data, "itemName"), ShopDiyWindow.DIYTYPE, 1);
		MainData.inGameBuyType = "DIY";
		Reflect.setField(MainData.inGameBuyObject, "itemID", Reflect.field(data, "itemId"));
		Reflect.setField(MainData.inGameBuyObject, "exp", Reflect.field(data, "exp"));
		WControl.close(this);
	}

	// ShopDiyWindow.as:197-202
	private function cancelButtonClick(param1:MouseEvent):Void {
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc2_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopDiyWindow.as:204-208（confirmButtonClick——buyDiy(itemId,skin,msg,
	// false)+WControl.close。派单参数纯逻辑钉面）
	private function confirmButtonClick(param1:MouseEvent = null):Void {
		Command.getInstance().mainCommand.buyDiy(As3.intOf(Reflect.field(data, "itemId")), Reflect.field(data, "skin"), Reflect.field(data, "msg"), false);
		WControl.close(this);
	}

	// ShopDiyWindow.as:210-244（setData——detailText 合成：price>0 金币行；
	// FBPrice!=0 元宝普通+VIP特惠+节省三行；有效期 itemValidTime/86400 天+
	// 经验值；StringUtil.replaceText 入 diyDetail。素材装配面 write-tests
	// 掷 stub；detailText 合成规则在注释备录——implement 充真身时还原：
	// 金币行 `"金币价：<font size=\"11\" color=\"#FF6600\"><b>"+price+"</b></font> <font color=\"#CC3300\">金币</font><br>"`
	// 元宝行 `"<textformat indent=\"2\">元宝价</textformat>：普通 <font size=\"11\" color=\"#0099FF\"><b>"+FBPrice+"</b></font> <font color=\"#003366\">元宝</font><br>"`
	// VIP行 `"特惠价：VIP <font size=\"11\" color=\"#FF6600\"><b>"+YFBPrice+"</b></font> <font color=\"#003366\">元宝</font> (节省 <font size=\"11\" color=\"#FF6600\"><b>"+(FBPrice-YFBPrice)+"</b></font> <font color=\"#003366\">元宝</font>)<br />"`
	// 经验行 `"有效期："+itemValidTime/86400+" 天，可获得经验值："+exp+"<br />"`）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyWindow.as:246-249
	private function onRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ShopDiyWindow.as:251-258
	private function getTextDefaultFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 0, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// ShopDiyWindow.as:260-263
	override public function keyEnter():Void {
		this.confirmButtonClick();
	}

	// ShopDiyWindow.as:265-274（viewBg——开 PreviewBackWindow、隐本窗、
	// 派 "hideWindow"、preview(data)）
	private function viewBg():Void {
		var _loc1_:PreviewBackWindow = new PreviewBackWindow();
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.window = _loc1_;
		ViewControl.getInstance().dispatchEvent(_loc2_);
		this.visible = false;
		ViewControl.getInstance().dispatchEvent(new ViewEvent("hideWindow"));
		Command.getInstance().mainCommand.preview(data);
	}

	// ShopDiyWindow.as:276-279
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		return param1;
	}

	// ShopDiyWindow.as:281-448（setRadioButton——rbtnDiy "VIP LV4及以上免费
	// 装扮（无期限，不获得经验值）" x68 yn1；rbtnJB「金币买」x68 yn2；
	// rbtnQB「元宝买」x148 yn2；rbtnCFT「财付通买」x228 yn2；
	// yellowstatus>=1&&yellowlevel>=4→rbtnDiy.enabled=true+selected；
	// money<price→loc4=true rbtnJB.enabled=false 否则 enabled+selected；
	// FBPrice!=0→rbtnQB/rbtnCFT 加组+QB selected（全无选中时 CFT 兜底）；
	// 否则 QB/CFT 移除；_btnConfirm.enable = false iff yellowlevel<4 &&
	// FBPrice==0 && loc4；directionText：loc4&&!loc5→"您的金币不足。"，
	// !loc4&&loc5→"您的元宝不足。"，both→"您的元宝和金币都不足。"
	// （loc5 从未置 true——原版潜伏 bug 照译）。
	// 电台装配依赖 RadioButton（eval 可构造但皮肉依赖素材），write-tests
	// 掷 stub；使能/选中/文案规则在注释备录（implement 充真身时还原））
	private function setRadioButton():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopDiyWindow.as:450-454（diyByYellowLvl——buyDiy(itemId,skin,msg,
	// false,0,"",0,true)+WControl.close。派单参数纯逻辑钉面）
	private function diyByYellowLvl():Void {
		Command.getInstance().mainCommand.buyDiy(As3.intOf(Reflect.field(data, "itemId")), Reflect.field(data, "skin"), Reflect.field(data, "msg"), false, 0, "", 0, true);
		WControl.close(this);
	}

	// ShopDiyWindow.as:456-459
	private function showWindow(param1:ViewEvent):Void {
		this.visible = true;
	}

	// ShopDiyWindow.as:461-470（getCftPrice——param1*0.88*0.1 toFixed(3)
	// 截末位后乘 param2 返回（**注意**：与 ShopTinWindow 版不同，本版无
	// toFixed(2) 收尾——原版如此，照译）。纯逻辑钉面）
	private function getCftPrice(param1:Float, param2:Int):Float {
		var _loc3_:Float = Math.NaN;
		var _loc4_:String = null;
		_loc3_ = param1 * 0.88 * 0.1;
		_loc4_ = As3.toFixed(_loc3_, 3);
		_loc4_ = _loc4_.substr(0, _loc4_.length - 1);
		_loc3_ = Std.parseFloat(_loc4_);
		return _loc3_ * param2;
	}

	// ShopDiyWindow.as:472-486（createDashedLine——纯几何绘制，忠实直译）
	private function createDashedLine(param1:Float, param2:Float, param3:Float, param4:Float, param5:Float):Sprite {
		var _loc6_:Sprite = new Sprite();
		var _loc7_:Float = 0;
		var _loc8_:Float = Math.floor(param2 / (param4 + param5));
		var _loc9_:Float = 0;
		while (_loc9_ < _loc8_) {
			_loc6_.graphics.lineStyle(param3, param1, 1);
			_loc6_.graphics.moveTo(_loc9_ * (param4 + param5), 0);
			_loc6_.graphics.lineTo(_loc9_ * (param4 + param5) + param4, 0);
			_loc9_++;
		}
		return _loc6_;
	}

	// ShopDiyWindow.as:488-504（useFbBuy——yellowstatus>=1→loc3=int(YFBPrice)
	// 否则 int(FBPrice)；diyCommand.verifyQBRequest(itemId,DIYTYPE=6,true,
	// itemName,loc3,this,exp)+WControl.close+QD_BUYZS 埋点。派单参数纯逻辑
	// 钉面）
	private function useFbBuy():Void {
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		var _loc2_:DiyItemCommand = Command.getInstance().diyCommand;
		var _loc3_:Int = 0;
		if (Reflect.field(_loc1_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc1_, "yellowstatus")) >= 1) {
			_loc3_ = As3.intOf(Reflect.field(data, "YFBPrice"));
		} else {
			_loc3_ = As3.intOf(Reflect.field(data, "FBPrice"));
		}
		_loc2_.verifyQBRequest(As3.intOf(Reflect.field(data, "itemId")), ShopDiyWindow.DIYTYPE, true, Reflect.field(data, "itemName"), _loc3_, this,
			As3.intOf(Reflect.field(data, "exp")));
		WControl.close(this);
		EventRecorder.recordSueecssEvent(EventRecorder.QD_BUYZS, 0, null, 10);
	}

	// ShopDiyWindow.as:506-512
	private function addDashedLine(param1:Sprite):Void {
		var _loc2_:Sprite = this.createDashedLine(13369344, 466, 2, 2, 4);
		param1.addChild(_loc2_);
		_loc2_.x = (this.width - _loc2_.width) / 2;
		_loc2_.y = Reflect.field(this.boxLoc, "n0");
	}

	// ShopDiyWindow.as:514-517
	private function linkHandler(param1:TextEvent):Void {
		QQOutlets.call("window.open", param1.text);
	}

	// ShopDiyWindow.as:519-537（okButtonClick——按 selectedTarget 四分派：
	// rbtnDiy→diyByYellowLvl；rbtnJB→useGoldBuy；rbtnQB→useFbBuy；
	// rbtnCFT→useCFTBuy。派单路由纯逻辑钉面。
	// PORT-NOTE：selectedTarget 是 DisplayObject 类型——与 RadioButton 的
	// 同一性比较经 cast）
	private function okButtonClick(param1:MouseEvent):Void {
		if (this.radioGroup.selectedTarget == cast this.rbtnDiy) {
			this.diyByYellowLvl();
		} else if (this.radioGroup.selectedTarget == cast this.rbtnJB) {
			this.useGoldBuy();
		} else if (this.radioGroup.selectedTarget == cast this.rbtnQB) {
			this.useFbBuy();
		} else if (this.radioGroup.selectedTarget == cast this.rbtnCFT) {
			this.useCFTBuy();
		}
	}

	// ShopDiyWindow.as:539-542
	private function operation(param1:Event):Void {
		this.viewBg();
	}
}
