package mc.view.main.window.shop;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import com.minutes.ui.core.LipiSkin;
import com.minutes.ui.core.UIEvent;
import com.qzone.qui.controls.RadioButton;
import com.qzone.qui.makers.RadioGroup;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.TinItemCommand;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.fBridge.EventRecorder;
import mc.model.MData;
import mc.model.MainData;
import mc.view.common.AlertWindow;
import mc.view.common.BaseWindow;
import mc.view.common.ConfirmWindow;
import mc.view.common.Language;
import mc.view.common.MaterialProxyBig;
import mc.view.common.WildMaterialLoaderProxy;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WControl;
import module.missionActivity.MissionActivityHelper;
import openfl.display.Loader;
import openfl.display.Shape;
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
import wild.com.shell.model.tipText.StaticTextTip;

/**
 * mc.view.main.window.shop.ShopTinWindow —— ShopTinWindow.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。道具购买窗（445x328，
 * windowName "ShopTinWindow"）：formatDetailText 按 p/qd/y 合成金币价/
 * 元宝价明细并做金币不足门禁，useQdBuy/confirmWindowClick 按 setprice
 * 电台三档（rbtnBuy1/2/3 → 0/1/2）定月数与价、分派 buyTool/verifyQBRequest，
 * getCftPrice 0.88 折财付通价。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopTinWindow.as。
 *
 * write-tests stub：init/setData 依赖素材与位图加载（eval 不可跑）掷 stub；
 * formatDetailText/getCftPrice/confirmWindowClick/useQdBuy/cftBuyThing/
 * buildDogPriceText 为忠实直译（纯逻辑钉面，测试经 @:access 注入
 * stepper/errorText/qdBuyButton 等私有件驱动）。
 * PORT-NOTE(qq-outlet)：ExternalInterface.call → QQOutlets.call。
 * PORT-NOTE：`data["p"] == 0`/`data["t"] == 7`/`appid == 353` 等 AS3 松等
 * → As3.floatOf；data/host 键经 Reflect（scan_dyn_writes 禁令）；
 * `parseInt` → Std.parseInt；`Number(...)` → As3.floatOf；`int(...)` 截断
 * → As3.intOf；AS3 Number 乘字符串键值自动数值化同。
 */
@:keep
class ShopTinWindow extends BaseWindow {
	// ShopTinWindow.as:42-84
	private var qdBuyButton:LipiButton;
	private var materialProxy:Dynamic;
	private var _specialDogPrice:TextField;
	private var titleText:TextField;
	private var _dogTipText:TextField;
	private var numbericStepper:NumbericStepper;
	private var rbtnBuy1:RadioButton;
	private var rbtnBuy2:RadioButton;
	private var rbtnBuy3:RadioButton;
	private var userMoney:Float;
	private var contentText:TextField;
	private var userFB:Int;
	private var cancelButton:LipiButton;
	private var cftBuybutton:LipiButton;
	private var tipSprite:Sprite;
	private var directionText:TextField;
	private var errorText:ErrorText;
	private var radioGroupDog:RadioGroup;
	private var alertWin:AlertWindow;
	private var tipText:TextField;
	private var textDefaultFormat:TextFormat;
	private var confirmWin:ConfirmWindow;

	// ShopTinWindow.as:86-98
	public function new() {
		super();
		width = 445;
		height = 328;
		this.userMoney = 0;
		this.userFB = 10000;
		titleIMG = MaterialLib.getInstance().getClass("BuyTinItemTitle");
		windowName = "ShopTinWindow";
		mode = true;
		this.confirmWin = null;
		this.alertWin = null;
	}

	// ShopTinWindow.as:100-227（init——MaterialProxyBig/titleText/contentText/
	// numbericStepper/errorText/directionText/三钮/_specialDogPrice/_dogTipText/
	// rbtnBuy1-3+radioGroupDog 装配。装配面 eval 不可跑（RadioButton 虽可构造
	// 但依赖素材皮肤），write-tests 掷 stub）
	override public function init(param1:openfl.geom.Rectangle = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopTinWindow.as:229-245（cftBuyThing——yellowstatus>=1 取 y 否则 qd
	// （计算后未用，原版死代码照译）；verifyCFTRequest(id,n,t,get_num,appid)，
	// inGameBuyType="Item"，inGameBuyObject.itemType=t，closeMe。
	// PORT-NOTE：`MainData.inGameBuyObject["itemType"]` 是 Dynamic 接收者
	// 字段写——inGameBuyObject 类型照原版 Object → Dynamic，键写经 Reflect）
	private function cftBuyThing():Void {
		var _loc2_:Float = Math.NaN;
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		if (Reflect.field(_loc1_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc1_, "yellowstatus")) >= 1) {
			_loc2_ = As3.floatOf(Reflect.field(data, "y"));
		} else {
			_loc2_ = As3.floatOf(Reflect.field(data, "qd"));
		}
		Command.getInstance().mainCommand.verifyCFTRequest(As3.intOf(Reflect.field(data, "id")), Reflect.field(data, "n"), As3.intOf(Reflect.field(data, "t")),
			this.numbericStepper.get_num, As3.intOf(Reflect.field(data, "appid")));
		MainData.inGameBuyType = "Item";
		Reflect.setField(MainData.inGameBuyObject, "itemType", Reflect.field(data, "t"));
		this.closeMe();
	}

	// ShopTinWindow.as:247-250
	private function cancelButtonClick(param1:MouseEvent):Void {
		this.closeMe();
	}

	// ShopTinWindow.as:252-304（confirmWindowClick——p==0→userFB true；
	// yellowstatus>=1→loc3=int(y) 否则 int(qd)；setprice 非空：电台
	// rbtnBuy1/2/3 → loc5=0/1/2，get_num=setprice[loc5].month，
	// loc3=int(setprice[loc5].money)，黄钻再覆盖 int(ysetprice[loc5].money)；
	// !userFB→buyTool(id,get_num,t,userFB,n,loc3,this)；否则
	// verifyQBRequest(id,t,userFB,n,loc3,this,get_num,appid)；closeMe。
	// 纯逻辑钉面。
	// PORT-NOTE：`data["setprice"][_loc5_]["month"]` 嵌套键经 Reflect；
	// selectedTarget 比较是对象同一性，照抄）
	private function confirmWindowClick():Void {
		var _loc5_:Int = 0;
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		var _loc2_:Bool = false;
		if (As3.floatOf(Reflect.field(data, "p")) == 0) {
			_loc2_ = true;
		}
		var _loc3_:Int = 0;
		if (Reflect.field(_loc1_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc1_, "yellowstatus")) >= 1) {
			_loc3_ = As3.intOf(Reflect.field(data, "y"));
		} else {
			_loc3_ = As3.intOf(Reflect.field(data, "qd"));
		}
		if (Reflect.hasField(data, "setprice")) {
			if (Reflect.field(data, "setprice") != "") {
				if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy1) {
					_loc5_ = 0;
				} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy2) {
					_loc5_ = 1;
				} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy3) {
					_loc5_ = 2;
				}
				this.numbericStepper.get_num = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[_loc5_], "month"));
				_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[_loc5_], "money"));
				if (Reflect.field(_loc1_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc1_, "yellowstatus")) >= 1) {
					_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "ysetprice") : Array<Dynamic>)[_loc5_], "money"));
				}
			}
		}
		var _loc4_:TinItemCommand = Command.getInstance().tinCommand;
		if (!_loc2_) {
			_loc4_.buyTool(As3.intOf(Reflect.field(data, "id")), this.numbericStepper.get_num, As3.intOf(Reflect.field(data, "t")), _loc2_,
				Reflect.field(data, "n"), _loc3_, this);
		} else {
			_loc4_.verifyQBRequest(As3.intOf(Reflect.field(data, "id")), As3.intOf(Reflect.field(data, "t")), _loc2_, Reflect.field(data, "n"),
				_loc3_, this, this.numbericStepper.get_num, As3.intOf(Reflect.field(data, "appid")));
		}
		this.closeMe();
	}

	// ShopTinWindow.as:306-514（setData——materialProxy 按 t==106/t==10&&appid
	// ==353/tp==1/else 四路装图；l==0/shortage==1 售完分支（"最近罐头购买量较大，
	// 今日已售完，请明天再来购买。"+stepper min/max/get_num=0 disable(true,2)+钮
	// 禁）；lt 文案；t==106「用金币购买」；setprice 分支 rbtnBuy3 默认选中
	// +height=360+qdBuyButton「确定」宽65+_specialDogPrice 可见。素材装配面
	// write-tests 掷 stub；售完/setprice 分支在注释备录）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopTinWindow.as:516-519
	private function onRadioBtnChanged(param1:Event):Void {
		this._specialDogPrice.htmlText = this.buildDogPriceText();
	}

	// ShopTinWindow.as:521-528
	private function getTextDisabledFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 8947848, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// ShopTinWindow.as:530-533
	override public function keyEnter():Void {
		this.useQdBuy(null);
	}

	// ShopTinWindow.as:535-553（replace——materialProxy 宽高居中微调与
	// stepper/directionText y 联动。显示布局面，忠实直译）
	private function replace(param1:Event = null):Void {
		if (this.materialProxy.width < 140) {
			this.materialProxy.x = 10 + (140 - this.materialProxy.width) * 0.5;
		}
		if (this.materialProxy.height < 100) {
			this.materialProxy.y = 50 + (100 - this.materialProxy.height) * 0.5;
		}
		if (this.numbericStepper != null) {
			this.numbericStepper.y = this.materialProxy.y + this.materialProxy.height + 10;
		}
		if (this.directionText != null) {
			this.directionText.y = this.materialProxy.y + this.materialProxy.height + 35;
		}
	}

	// ShopTinWindow.as:555-560
	private function closeMe():Void {
		var _loc1_:WindowEvent = new WindowEvent(WindowEvent.CLOSE);
		_loc1_.window = this;
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}

	// ShopTinWindow.as:562-592（useCFTBuy——cftBuybutton 禁则退；tp==1→
	// buyActivityItemHydra(358,1,get_num,2)；否则 cftBuyThing + t==5/7
	// EventRecorder 埋点）
	private function useCFTBuy(param1:MouseEvent):Void {
		var _loc3_:Float = Math.NaN;
		if (!this.cftBuybutton.enable) {
			return;
		}
		if (As3.floatOf(Reflect.field(data, "tp")) == 1) {
			MissionActivityHelper.gi().buyActivityItemHydra(358, 1, this.numbericStepper.get_num, 2);
			return;
		}
		var _loc2_:Dynamic = MData.getInstance().mainData.host;
		if (Reflect.field(_loc2_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
			_loc3_ = As3.floatOf(Reflect.field(data, "y"));
		} else {
			_loc3_ = As3.floatOf(Reflect.field(data, "qd"));
		}
		this.cftBuyThing();
		switch (As3.intOf(Reflect.field(data, "t"))) {
			case 5:
				EventRecorder.recordSueecssEvent(EventRecorder.CFT_BUYGZ, 0, null, 10);
			case 7:
				EventRecorder.recordSueecssEvent(EventRecorder.CFT_BUYGT, 0, null, 10);
		}
	}

	// ShopTinWindow.as:594-597
	private function onLinkUpgradeClicked(param1:TextEvent):Void {
		QQOutlets.call("window.open", "tools.php?mod=vip");
	}

	// ShopTinWindow.as:599-621（buildDogPriceText——按电台选中档取
	// setprice/ysetprice[i].money，合成「元宝价：普通 X 元宝<br>特惠价：
	// VIP Y 元宝」。纯逻辑钉面）
	private function buildDogPriceText():String {
		var _loc1_:String = "";
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy1) {
			_loc2_ = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[0], "money"));
			_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "ysetprice") : Array<Dynamic>)[0], "money"));
		} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy2) {
			_loc2_ = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[1], "money"));
			_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "ysetprice") : Array<Dynamic>)[1], "money"));
		} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy3) {
			_loc2_ = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[2], "money"));
			_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "ysetprice") : Array<Dynamic>)[2], "money"));
		}
		_loc1_ += "<textformat indent=\"2\">元宝价</textformat>：普通 <font size=\"11\" color=\"#0099FF\"><b>" + Std.string(_loc2_) + "</b></font> <font color=\"#003366\">元宝</font><br>";
		return _loc1_ + ("特惠价：VIP <font size=\"11\" color=\"#FF6600\"><b>" + Std.string(_loc3_) + "</b></font> <font color=\"#003366\">元宝</font>");
	}

	// ShopTinWindow.as:623-630
	private function getTextDefaultFormat():TextFormat {
		if (this.textDefaultFormat == null) {
			this.textDefaultFormat = new TextFormat("Verdana", 12, 0, null, null, null, null, null, "left");
		}
		return this.textDefaultFormat;
	}

	// ShopTinWindow.as:632-635
	private function onCancel(param1:MouseEvent):Void {
		this.cancelButtonClick(param1);
	}

	// ShopTinWindow.as:637-641
	override public function set_data(param1:Dynamic):Dynamic {
		super.set_data(param1);
		this.setData();
		return param1;
	}

	// ShopTinWindow.as:643-712（useQdBuy——tp==1→buyActivityItemHydra(358,1,
	// get_num,1) 早退；qdBuyButton 禁则退；p!=0→confirmWindowClick 直购；
	// 否则 confirmWin 确认框：文本 int(get_num*loc3) 元宝（setprice 分支只
	// loc3 不乘数量），confirmFn=confirmWindowClick，WControl.open；
	// t==5/7 EventRecorder 埋点。纯逻辑钉面（确认框文本合成）。
	// PORT-NOTE：`int(this.numbericStepper.get_num * _loc3_)` int 截断
	// → As3.intOf；原版 `this.confirmWin.data = {"text":_loc4_}` 匿名对象
	// 赋值照抄；`_loc4_ + "<br>"` 字符串拼接照抄）
	private function useQdBuy(param1:MouseEvent):Void {
		var _loc5_:Int = 0;
		if (As3.floatOf(Reflect.field(data, "tp")) == 1) {
			MissionActivityHelper.gi().buyActivityItemHydra(358, 1, this.numbericStepper.get_num, 1);
			return;
		}
		if (!this.qdBuyButton.enable) {
			return;
		}
		if (As3.floatOf(Reflect.field(data, "p")) != 0) {
			this.confirmWindowClick();
			return;
		}
		if (this.confirmWin == null) {
			this.confirmWin = new ConfirmWindow();
		}
		var _loc2_:Dynamic = MData.getInstance().mainData.host;
		var _loc3_:Int = As3.intOf(Reflect.field(data, "qd"));
		if (Reflect.field(_loc2_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
			_loc3_ = As3.intOf(Reflect.field(data, "y"));
		}
		var _loc4_:String = "您购买的物品需要支付&nbsp;<font size=\"12\" color=\"#FF6600\"><b>";
		_loc4_ = _loc4_ + Std.string(As3.intOf(this.numbericStepper.get_num * _loc3_));
		_loc4_ = _loc4_ + "</b></font>&nbsp;元宝，是否确定？<br/>";
		_loc4_ = _loc4_ + "<br>";
		if (Reflect.hasField(data, "setprice")) {
			if (Reflect.field(data, "setprice") != "") {
				if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy1) {
					_loc5_ = 0;
				} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy2) {
					_loc5_ = 1;
				} else if (this.radioGroupDog.selectedTarget == cast this.rbtnBuy3) {
					_loc5_ = 2;
				}
				_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "setprice") : Array<Dynamic>)[_loc5_], "money"));
				if (Reflect.field(_loc2_, "yellowstatus") != null && As3.floatOf(Reflect.field(_loc2_, "yellowstatus")) >= 1) {
					_loc3_ = As3.intOf(Reflect.field((Reflect.field(data, "ysetprice") : Array<Dynamic>)[_loc5_], "money"));
				}
				_loc4_ = "您购买的物品需要支付&nbsp;<font size=\"12\" color=\"#FF6600\"><b>";
				_loc4_ = _loc4_ + Std.string(_loc3_);
				_loc4_ = _loc4_ + "</b></font>&nbsp;元宝，是否确定？<br/>";
				_loc4_ = _loc4_ + "<br>";
			}
		}
		this.confirmWin.data = {"text": _loc4_};
		this.confirmWin.confirmFn = this.confirmWindowClick;
		WControl.open(this.confirmWin);
		switch (As3.intOf(Reflect.field(data, "t"))) {
			case 5:
				EventRecorder.recordSueecssEvent(EventRecorder.QD_BUYGZ, 0, null, 10);
			case 7:
				EventRecorder.recordSueecssEvent(EventRecorder.QD_BUYGT, 0, null, 10);
		}
	}

	// ShopTinWindow.as:714-719
	private function setRaidoStyle(param1:RadioButton):Void {
		param1.textDefaultFormat = this.getTextDefaultFormat();
		param1.textDisabledFormat = this.getTextDisabledFormat();
		param1.textSelectedFormat = this.getTextDefaultFormat();
	}

	// ShopTinWindow.as:721-727
	private function numChange(param1:UIEvent):Void {
		if (this.contentText != null && this.numbericStepper != null) {
			this.contentText.htmlText = this.formatDetailText(this.numbericStepper.get_num);
		}
	}

	// ShopTinWindow.as:729-739（getCftPrice——param1*0.88*0.1 保留3位截1位
	// （toFixed(3) 再 substr 去末位=两位小数截断），乘 param2，toFixed(2)。
	// 纯逻辑钉面。
	// PORT-NOTE：AS3 toFixed 是四舍五入到3位后截断第3位——Haxe 无 toFixed，
	// 用 Std.string 格式化等价物：先 *1000 四舍五入再 floor 到两位效果不同；
	// 忠实做法是模拟 toFixed(3) 字符串再截。eval/cpp 浮点文本格式差异大，
	// 实现以「四舍五入到分位再地板到分位」的字符串路径逐字还原：
	// toFixed(3) → 三位小数字符串；substr(0,len-1) → 去掉第三位 → 两位小数
	// 截断（第三位四舍五入后丢弃）。用 As3 数值通道模拟）
	private function getCftPrice(param1:Float, param2:Int):Float {
		var _loc3_:Float = Math.NaN;
		var _loc4_:String = null;
		_loc3_ = param1 * 0.88 * 0.1;
		_loc4_ = As3.toFixed(_loc3_, 3);
		_loc4_ = _loc4_.substr(0, _loc4_.length - 1);
		_loc3_ = Std.parseFloat(_loc4_);
		_loc3_ *= param2;
		return Std.parseFloat(As3.toFixed(_loc3_, 2));
	}

	// ShopTinWindow.as:741-764（freeGetArrows——黄钻免费领提示条装配；
	// 依赖 StaticTextTip 与显示装配，write-tests 掷 stub）
	private function freeGetArrows(param1:String):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ShopTinWindow.as:766-836（formatDetailText——param1<=0→1；data null→""；
	// p!=0：金币行 p*param1 + parseInt(host.money)<p*param1→"您的金币不足"
	// +qdBuyButton.enable=false 否则 ""/true，errorText.x 居中；
	// p==0：元宝普通 qd*param1 + VIP特惠 y*param1 + 节省 (qd-y)*param1 + 成为VIP链；
	// t==7 罐头/t==10&&appid==353 驱赶武器/t==106 看守员/t==5 工资/t==12 科研沙漏；
	// tips 行；说明 d 行；setprice 非空→重写为仅 特供看守员+说明 两行。
	// 纯逻辑钉面。
	// PORT-NOTE：`data["p"] * param1` 字符串键值乘法——AS3 数值化 → As3.floatOf；
	// 文本插值保持原顺序与原样空格/&nbsp; 实体）
	private function formatDetailText(param1:Int):String {
		var _loc3_:Float = Math.NaN;
		var _loc2_:String = "";
		if (data == null) {
			return _loc2_;
		}
		if (param1 <= 0) {
			param1 = 1;
		}
		if (As3.floatOf(Reflect.field(data, "p")) != 0) {
			_loc2_ += "<p>金币价：<font size=\"12\" color=\"#FF6600\"><b>" + As3.floatOf(Reflect.field(data, "p")) * param1 + "</b></font>&nbsp;<font color=\"#CC3300\">金币</font></p>";
			_loc3_ = Std.parseInt(Std.string(Reflect.field(MData.getInstance().mainData.host, "money")));
			if (_loc3_ < As3.floatOf(Reflect.field(data, "p")) * param1) {
				this.errorText.text = "您的金币不足";
				this.qdBuyButton.enable = false;
				this.errorText.visible = true;
			} else {
				this.errorText.text = "";
				this.qdBuyButton.enable = true;
				this.errorText.visible = false;
			}
			this.errorText.x = this.width / 2 - this.errorText.width / 2;
		} else {
			_loc2_ += "<p><textformat indent=\"2\">元宝价</textformat>：普通&nbsp;<font size=\"12\" color=\"#FF6600\"><b>" + As3.floatOf(Reflect.field(data, "qd")) * param1 + "</b></font>&nbsp;元宝</p>";
			_loc2_ += "<p><textformat leading=\"1\">特惠价：VIP&nbsp;<font size=\"12\" color=\"#FF6600\"><b>" + As3.floatOf(Reflect.field(data, "y")) * param1 + "</b></font>&nbsp;元宝&nbsp;(节省 <font size=\"12\" color=\"#FF6600\"><b>" + (As3.floatOf(Reflect.field(data, "qd")) - As3.floatOf(Reflect.field(data, "y"))) * param1 + "</b></font>&nbsp;元宝)&nbsp;&nbsp;&nbsp;" + "<a href=\"event:upgrade\"><font size=\"12\" color=\"#FF6600\"><u>成为VIP</u></font></a></textformat><br/>";
			_loc2_ += "<textformat indent=\"48\"><font size=\"12\" color=\"#666666\"></font></textformat></p>";
		}
		if (As3.intOf(Reflect.field(data, "t")) == 7) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：罐头</textformat></p>";
		}
		if (As3.intOf(Reflect.field(data, "t")) == 10 && As3.intOf(Reflect.field(data, "appid")) == 353) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：驱赶武器</textformat></p>";
		}
		if (As3.intOf(Reflect.field(data, "t")) == 106) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：看守员</textformat></p>";
		}
		if (As3.intOf(Reflect.field(data, "t")) == 5) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：工资</textformat></p>";
		}
		if (As3.intOf(Reflect.field(data, "t")) == 12) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：科研沙漏</textformat></p>";
		}
		if (As3.truthy(Reflect.field(data, "tips"))) {
			_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" >提&nbsp;示：" + Reflect.field(data, "tips") + "</textformat></p>";
		}
		_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" leading=\"-1\">说&nbsp;明：" + Reflect.field(data, "d") + "</textformat></p>";
		if (Reflect.hasField(data, "setprice")) {
			if (Reflect.field(data, "setprice") != "") {
				_loc2_ = "<p><textformat blockindent=\"47\" indent=\"-39\" >类&nbsp;型：特供看守员</textformat></p>";
				_loc2_ += "<p><textformat blockindent=\"47\" indent=\"-39\" leading=\"-1\">说&nbsp;明：" + Reflect.field(data, "d") + "</textformat></p>";
			}
		}
		return _loc2_;
	}
}
