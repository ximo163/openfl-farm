package mc.view.main.window.shop;

import com.minutes.ui.collections.LipiTile2;
import com.qzone.qfa.events.LoaderEvent;
import com.qzone.qfa.managers.LoadManager;
import com.qzone.qui.containers.HBox;
import com.qzone.qui.controls.Button;
import com.qzone.qui.controls.scrollClasses.ScrollPolicy;
import com.qzone.qui.core.Align;
import com.qzone.qui.makers.RadioGroup;
import com.qzone.qui.utils.TextFormatUtil;
import common.INI;
import common.MaterialLib;
import common.Utils;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.common.DataLoading;
import mc.view.farm.GetCropID;
import mc.view.main.windowControl.WindowClassLib;
import module.weekendSale.WeekendSaleHelper;
import openfl.display.Bitmap;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.utils.Timer;
import shim.As3;
import shim.NavigateToURL;

/**
 * mc.view.main.window.shop.ShopSeedTile —— ShopSeedTile.as 逐句对应
 * （issue #89 write-tests 签名面 stub）。「幼仔」页签瓦件容器：四过滤钮
 * （限时特卖/常规动物/餐厅专供动物/VIP专属动物）切 mainData.seedType，
 * vipAnimalHandler 按模式调 LipiTile2 列宽排布并拉 VIP 素材，
 * checkAnimal 按窝棚余位写温馨提示。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopSeedTile.as。
 *
 * write-tests stub：ctor 依赖 LipiTile2/HBox（eval 撞库底座缺陷），
 * vipAnimalHandler 的 tile 参数分支/checkAnimal 温馨提示/dataList 周末特卖
 * 过滤为忠实直译（纯逻辑，测试钉面）；setPositionByLevel/addVipText/
 * completeHandler 涉及滚动/素材位图装配，掷 stub。
 * PORT-NOTE(navigateToURL)：flash.net.navigateToURL → shim.NavigateToURL
 * （LocalConnection/navigateToURL 平台差异胶水，CLAUDE.md API 映射节）。
 */
@:keep
class ShopSeedTile extends Sprite {
	// ShopSeedTile.as:25-53
	private var timer:Timer;
	private var alertTxt2:TextField = new TextField();
	private var mainData:MainData;
	private var _vipMc:Sprite;
	private var txtSprite:Sprite;
	private var _vipBtn:Sprite;
	private var _loadManger:LoadManager;
	private var _yellowText:TextField;
	private var tile:LipiTile2;
	private var _needsAotoPosition:Bool;
	private var dataLoading:DataLoading;
	private var tileLoc:Float;

	// ShopSeedTile.as:55-175
	public function new() {
		var _loc1_:HBox = null;
		super();
		this.mainData = MData.getInstance().mainData;
		_loc1_ = new HBox(482, 30);
		_loc1_.verticalScrollPolicy = ScrollPolicy.OFF;
		_loc1_.horizontalScrollPolicy = ScrollPolicy.OFF;
		_loc1_.alignH = Align.LEFT;
		_loc1_.alignV = Align.TOP;
		_loc1_.paddingH = 10;
		_loc1_.paddingV = 5;
		_loc1_.defaultSkin = null;
		_loc1_.backgroundColor = 15651977;
		_loc1_.backgroundAlpha = 1;
		var _loc2_:RadioGroup = new RadioGroup();
		var _loc3_:Button = new Button("限时特卖");
		_loc3_.name = "limitSales";
		_loc3_.defaultSkin = Shape;
		_loc3_.selectedSkin = MaterialLib.getInstance().getClass("SeedNormalBtnSelectedSkin");
		_loc3_.useHandCursor = true;
		_loc3_.textSelectedFormat = TextFormatUtil.clone(_loc3_.textSelectedFormat);
		_loc3_.textSelectedFormat.color = 16777215;
		_loc3_.textDefaultFormat = TextFormatUtil.clone(_loc3_.textDefaultFormat);
		_loc3_.textDefaultFormat.color = 10773568;
		_loc3_.textOverFormat = TextFormatUtil.clone(_loc3_.textOverFormat);
		_loc3_.textOverFormat.color = null;
		_loc3_.toggle = true;
		_loc3_.selected = true;
		_loc2_.addTarget(_loc3_);
		_loc1_.addElement(_loc3_);
		var _loc4_:Button = new Button("常规动物");
		_loc4_.name = "normal";
		_loc4_.defaultSkin = Shape;
		_loc4_.selectedSkin = MaterialLib.getInstance().getClass("SeedNormalBtnSelectedSkin");
		_loc4_.useHandCursor = true;
		_loc4_.textSelectedFormat = TextFormatUtil.clone(_loc4_.textSelectedFormat);
		_loc4_.textSelectedFormat.color = 16777215;
		_loc4_.textDefaultFormat = TextFormatUtil.clone(_loc4_.textDefaultFormat);
		_loc4_.textDefaultFormat.color = 10773568;
		_loc4_.textOverFormat = TextFormatUtil.clone(_loc4_.textOverFormat);
		_loc4_.textOverFormat.color = null;
		_loc4_.toggle = true;
		_loc2_.addTarget(_loc4_);
		_loc1_.addElement(_loc4_);
		var _loc5_:Button = new Button("餐厅专供动物");
		_loc5_.name = "restaurant";
		_loc5_.defaultSkin = _loc4_.defaultSkin;
		_loc5_.selectedSkin = _loc4_.selectedSkin;
		_loc5_.textDefaultFormat = _loc4_.textDefaultFormat;
		_loc5_.textSelectedFormat = _loc4_.textSelectedFormat;
		_loc5_.textOverFormat = _loc4_.textOverFormat;
		_loc5_.toggle = true;
		_loc2_.addTarget(_loc5_);
		_loc1_.addElement(_loc5_);
		_loc4_.useHandCursor = true;
		_loc5_.useHandCursor = true;
		var _loc6_:Button = new Button("VIP专属动物");
		_loc6_.name = "vipAnimal";
		_loc6_.defaultSkin = _loc4_.defaultSkin;
		_loc6_.selectedSkin = _loc4_.selectedSkin;
		_loc6_.textSelectedFormat = TextFormatUtil.clone(_loc4_.textSelectedFormat);
		_loc6_.textSelectedFormat.color = 16570368;
		_loc6_.textDefaultFormat = TextFormatUtil.clone(_loc4_.textDefaultFormat);
		_loc6_.textDefaultFormat.color = 16733440;
		_loc6_.textOverFormat = TextFormatUtil.clone(_loc4_.textOverFormat);
		_loc6_.textOverFormat.color = null;
		_loc6_.toggle = true;
		_loc2_.addTarget(_loc6_);
		_loc1_.addElement(_loc6_);
		_loc6_.useHandCursor = true;
		_loc1_.addEventListener(MouseEvent.CLICK, this.filterTypeClick);
		_loc1_.y = 18;
		this.addChild(_loc1_);
		this._needsAotoPosition = false;
		this.mainData.seedType = "limitSales";
		this.tile = new LipiTile2(CropItem, 3, 154, 240, 23, 10);
		this.tile.y = 18 + _loc1_.height;
		this.tileLoc = this.tile.y;
		this.tile.width = 480;
		this.tile.height = 300;
		this.tile.bgAlpha = 0;
		this.tile.addEventListener(ViewEvent.CHILD_CLICK, this.tileChildClick);
		addChild(this.tile);
		this.dataLoading = new DataLoading();
		this.dataLoading.addEventListener(ViewEvent.LINK_CLICK, this.linkClick);
		this.dataLoading.x = this.tile.width / 2;
		this.dataLoading.y = this.tile.height / 2;
		addChild(this.dataLoading);
		var _loc7_:TextFormat = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "center");
		this.alertTxt2.backgroundColor = 16777176;
		this.alertTxt2.background = true;
		this.alertTxt2.width = 478;
		this.alertTxt2.height = 18;
		this.alertTxt2.selectable = false;
		addChild(this.alertTxt2);
		this.alertTxt2.defaultTextFormat = _loc7_;
		ViewControl.getInstance().addEventListener("animal_change", this.checkAnimal);
		this.checkAnimal();
	}

	// ShopSeedTile.as:177-231（setPositionByLevel——按等级定位滚动。
	// PORT-NOTE：`this.tile.dataList[i].cLevel` 数组元素动态键读 → Reflect；
	// `this.tile.getPosition(i)[1]` 返回 [x,y] 数组——下标 1 取 y；
	// `host["exp"]` 数值化 → As3.floatOf；定时闭包捕获 position/contentHeight/
	// h1——AS3 闭包语义照翻（Haxe 闭包同按引用捕获局部变量））
	private function setPositionByLevel():Void {
		var rowHeight:Float = Math.NaN;
		var level:Int = 0;
		var host:Dynamic = null;
		var l:Int = 0;
		var i:Int = 0;
		var row:Int = 0;
		var position:Float = Math.NaN;
		var contentHeight:Int = 0;
		var h1:Int = 0;
		this.tile.vScrollPosition = 0;
		Utils.clearTimeout(this.timer);
		if (this.tile == null || this.tile.dataList == null) {
			return;
		}
		host = MData.getInstance().mainData.host;
		level = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(host, "exp")));
		if (level < 10) {
			return;
		}
		contentHeight = Std.int(this.tile.contentPane.height);
		row = Math.ceil(this.tile.dataList.length / 5);
		rowHeight = 196;
		trace("行", row);
		trace("位置", this.tile.vScrollPosition);
		if (row <= 3) {
			return;
		}
		i = 0;
		l = As3.intOf(this.tile.dataList.length);
		while (i < l) {
			if (As3.floatOf(Reflect.field(this.tile.dataList[i], "cLevel")) > level) {
				break;
			}
			position = As3.floatOf(this.tile.getPosition(i)[1]);
			i++;
		}
		h1 = Std.int(this.tile.height - rowHeight);
		this.timer = Utils.setTimeout(300, function():Void {
			var _loc1_:Float = tile.verticalScrollBar.maxScrollPosition;
			position = (position - h1) * _loc1_ / (contentHeight - tile.height);
			position = position > _loc1_ ? _loc1_ : position;
			tile.vScrollPosition = position;
		});
	}

	// ShopSeedTile.as:233-260（addVipText——VIP 黄钻提示条装配。
	// PORT-NOTE(E4X)：`INI.data.vipAnimal[0].yellowText.vip[0/1].@content`
	// ——vipAnimal 首元素下 yellowText/vip 序列按黄钻档位取 content 属性；
	// 手译经 Xml 逐层 elementsNamed 首元素；`host["yellowstatus"] >= 1`
	// AS3 松等 → As3.floatOf）
	private function addVipText():Void {
		var _loc1_:TextFormat = null;
		var _loc2_:Xml = null;
		if (this.txtSprite == null) {
			this.txtSprite = new Sprite();
			this.txtSprite.graphics.beginFill(16777176);
			this.txtSprite.graphics.drawRect(0, 0, 470, 30);
			this.txtSprite.graphics.endFill();
			this.txtSprite.x = 10;
			this.txtSprite.y = 5;
			if (this._yellowText == null) {
				this._yellowText = new TextField();
			}
			this._yellowText.y = 5;
			this._yellowText.width = 478;
			this._yellowText.height = 18;
			this._yellowText.selectable = false;
			this.txtSprite.addChild(this._yellowText);
			_loc1_ = new TextFormat("Verdana", 12, 8999699, null, null, null, null, null, "left");
			_loc1_.indent = 15;
			this._yellowText.defaultTextFormat = _loc1_;
			_loc2_ = xmlFirst(xmlFirst(INI.getInstance().data, "vipAnimal"), "yellowText");
			var _vip0:Xml = xmlVipAt(_loc2_, 0);
			var _vip1:Xml = xmlVipAt(_loc2_, 1);
			this._yellowText.text = As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) >= 1 ? xmlContent(_vip0) : xmlContent(_vip1);
			this._vipMc.addChildAt(this.txtSprite, 1);
		}
	}

	// vipAnimal[0].yellowText 下第 idx 个 vip 元素（E4X `vip[idx]` 手译）
	private static function xmlVipAt(parent:Xml, idx:Int):Xml {
		if (parent == null) {
			return null;
		}
		var n:Int = 0;
		for (el in parent.elementsNamed("vip")) {
			if (n == idx) {
				return el;
			}
			n++;
		}
		return null;
	}

	// 首个命名子元素（E4X `x.y[0]` 手译——root 传进来时先下钻一层：
	// INI.data 是文档节点，vipAnimal 在其根元素下）
	private static function xmlFirst(node:Xml, name:String):Xml {
		if (node == null) {
			return null;
		}
		for (el in node.elements()) {
			if (el.nodeName == name) {
				return el;
			}
		}
		for (el in node.elements()) {
			for (sub in el.elements()) {
				if (sub.nodeName == name) {
					return sub;
				}
			}
		}
		return null;
	}

	// E4X `.@content` 手译——元素缺失或属性缺失都得 null（AS3 undefined→
	// 串拼接 "undefined"/赋值 null——本路径只做 TextField.text 赋值，
	// null 落 null 与原 undefined 的文本表现差异属素材缺失不可达面）
	private static function xmlContent(el:Xml):String {
		return el == null ? null : el.get("content");
	}

	// ShopSeedTile.as:262-265
	private function vipBtnHandler(param1:MouseEvent):Void {
		NavigateToURL.navigateToURL(new URLRequest("tools.php?mod=vip"), "_blank");
	}

	// ShopSeedTile.as:267-275（set dataList——WeekendSaleHelper.avaliable
	// 时先经 weekendSaleProdFilter 过滤；再入 tile；_needsAotoPosition 时
	// 定位。周末特卖过滤分支是纯逻辑钉面）
	public var dataList(get, set):Array<Dynamic>;

	private function set_dataList(param1:Array<Dynamic>):Array<Dynamic> {
		if (As3.truthy(param1) && WeekendSaleHelper.avaliable) {
			param1 = param1.filter(function(item:Dynamic):Bool {
				return WeekendSaleHelper.weekendSaleProdFilter(item, 0, param1);
			});
		}
		this.tile.dataList = param1;
		if (this._needsAotoPosition) {
			this.setPositionByLevel();
		}
		return param1;
	}

	// ShopSeedTile.as:277-280
	public var errText(never, set):String;

	private function set_errText(param1:String):String {
		this.dataLoading.errorText = param1;
		return param1;
	}

	// ShopSeedTile.as:282-290（PORT-NOTE：`param1.target as Button` 失配
	// -null → isOfType 门）
	private function filterTypeClick(param1:MouseEvent):Void {
		var _tgt:Dynamic = param1.target;
		var _loc2_:Button = Std.isOfType(_tgt, Button) ? cast _tgt : null;
		if (_loc2_ != null) {
			this.mainData.seedType = _loc2_.name;
			this.vipAnimalHandler(_loc2_.name);
		}
	}

	// ShopSeedTile.as:292-354（vipAnimalHandler——vipAnimal：_needsAotoPosition
	// false、建/显 _vipMc、LoadManager 拉 VIP 素材（host.yellowstatus>=1 拉
	// vipUser.png 否则 normalUser.png，vipIcon null 加拉 VipIcon.png）；
	// limitSales：tile.y=tileLoc、height=300、colAmount=3、itemWidth=154、
	// itemHeight=240、_needsAotoPosition false、隐 _vipMc、getSeedInfo；
	// 其他（normal/restaurant）：tile 同复位但 colAmount=5、itemWidth=90、
	// itemHeight=98、_needsAotoPosition true。
	// PORT-NOTE：`host["yellowstatus"] >= 1` AS3 松等 → As3.floatOf）
	private function vipAnimalHandler(param1:String):Void {
		if (param1 == "vipAnimal") {
			this._needsAotoPosition = false;
			if (this._vipMc == null) {
				this._vipMc = new Sprite();
				addChildAt(this._vipMc, 0);
				this._vipMc.y = 48;
			} else {
				this._vipMc.visible = true;
			}
			this._loadManger = new LoadManager();
			this._loadManger.add(GetCropID.getVipAnimalURL("VipSeedTabBg.jpg"));
			if (As3.floatOf(Reflect.field(MData.getInstance().mainData.host, "yellowstatus")) >= 1) {
				this._loadManger.add(GetCropID.getVipAnimalURL("vipUser.png"));
			} else {
				this._loadManger.add(GetCropID.getVipAnimalURL("normalUser.png"));
			}
			if (this.mainData.vipIcon == null) {
				this._loadManger.add(GetCropID.getVipAnimalURL("VipIcon.png"));
			}
			this._loadManger.addEventListener(LoaderEvent.COMPLETE, this.completeHandler);
			this._loadManger.addEventListener(LoaderEvent.QUEUE_COMPLETE, this.completeHandler);
			this._loadManger.addEventListener(LoaderEvent.ERROR, this.completeHandler);
			this._loadManger.start();
		} else if (param1 == "limitSales") {
			this._needsAotoPosition = false;
			this.tile.y = this.tileLoc;
			this.tile.height = 300;
			this.tile.colAmount = 3;
			this.tile.itemWidth = 154;
			this.tile.itemHeight = 240;
			if (this._vipMc != null) {
				this._vipMc.visible = false;
			}
			Command.getInstance().mainCommand.getSeedInfo();
		} else {
			this._needsAotoPosition = true;
			this.tile.y = this.tileLoc;
			this.tile.height = 300;
			this.tile.colAmount = 5;
			this.tile.itemWidth = 90;
			this.tile.itemHeight = 98;
			if (this._vipMc != null) {
				this._vipMc.visible = false;
			}
			Command.getInstance().mainCommand.getSeedInfo();
		}
	}

	// ShopSeedTile.as:356-363
	private function tileChildClick(param1:ViewEvent):Void {
		WindowClassLib.register("ShopSeedWindow", ShopSeedWindow);
		var _loc2_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc2_.windowName = "ShopSeedWindow";
		_loc2_.windowArgument = param1.data;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// ShopSeedTile.as:365-407（completeHandler——COMPLETE 按 url 后缀分派
	// 位图；QUEUE_COMPLETE 调 tile 参数 + addVipText + getSeedInfo。
	// PORT-NOTE：`param1.item.data as Bitmap` 失配-null → isOfType 门；
	// `addEventListener(...,false,0,true)` 的 useWeakReference 第五参
	// openfl 同签名照传）
	private function completeHandler(param1:LoaderEvent):Void {
		var _loc2_:String = null;
		if (param1.type == LoaderEvent.COMPLETE) {
			_loc2_ = param1.item.url;
			if (_loc2_.substr(_loc2_.length - 3, _loc2_.length) == "jpg") {
				var _jpg:Dynamic = param1.item.data;
				this._vipMc.addChildAt(Std.isOfType(_jpg, Bitmap) ? cast _jpg : null, 0);
			} else if (_loc2_.substr(_loc2_.length - 11, _loc2_.length) == "VipIcon.png") {
				var _icon:Dynamic = param1.item.data;
				this.mainData.vipIcon = Std.isOfType(_icon, Bitmap) ? cast _icon : null;
			} else {
				if (this._vipBtn == null) {
					this._vipBtn = new Sprite();
					this._vipMc.addChild(this._vipBtn);
				}
				var _btn:Dynamic = param1.item.data;
				this.mainData.vipBtn = Std.isOfType(_btn, Bitmap) ? cast _btn : null;
				this._vipBtn.addChild(this.mainData.vipBtn);
				this._vipBtn.x = 340;
				this._vipBtn.y = 2;
				this._vipBtn.buttonMode = true;
				this._vipBtn.addEventListener(MouseEvent.CLICK, this.vipBtnHandler, false, 0, true);
			}
		} else if (param1.type == LoaderEvent.QUEUE_COMPLETE) {
			this.tile.y = this.tileLoc + 40;
			this.tile.height = 260;
			this.tile.colAmount = 3;
			this.tile.itemWidth = 155;
			this.tile.itemHeight = 175;
			this.addVipText();
			Command.getInstance().mainCommand.getSeedInfo();
		} else if (param1.type == LoaderEvent.ERROR) {} else {}
	}

	// ShopSeedTile.as:409-413
	public var loadingVisible(never, set):Bool;

	private function set_loadingVisible(param1:Bool):Bool {
		this.dataLoading.visible = param1;
		this.tile.visible = !param1;
		return param1;
	}

	private function get_dataList():Array<Dynamic> {
		return this.tile.dataList;
	}

	// ShopSeedTile.as:420-444（checkAnimal——窝位 getAnimalNum(house1,"窝")
	// 减 animal1、棚位 getAnimalNum(house2,"棚") 减 animal2，按四位组合写
	// 温馨提示四文案。
	// PORT-NOTE：`Number(...)` 强转与 `host["animal1"]` 减法——AS3 数值化
	// → As3.floatOf；host 键经 Reflect（scan_dyn_writes 禁令）；
	// `_loc2_:Object` 在 eval 上不能保留 Dynamic——openfl getter 属性
	// （host 是 get/set 对）对 Dynamic 接收者裸读不可见（读回 null，
	// probe 实证；原版 Object 在 AVM 是动态全见）——收型 MainData 走
	// 编译期属性通道，语义不变（方法体对 _loc2_ 只做 host/getAnimalNum
	// 两件 MainData 本有事）；
	// `getAnimalNum(house1,"窝")` 的 house1/house2 运行时是 String
	// （MainCommand.as:1469/1473 明确 String(...) 赋值），原版按 AVM 隐式
	// 数值化进 Number 形参——As3.floatOf 先转再传（字符串直传 Float
	// 形参时比较/加法全走字符串语义，四档容量全错）
	private function checkAnimal(param1:Event = null):Void {
		var _loc2_:MainData = MData.getInstance().mainData;
		var _loc3_:Dynamic = _loc2_.host;
		var _loc4_:Float = As3.floatOf(_loc2_.getAnimalNum(As3.floatOf(Reflect.field(_loc3_, "house1")), "窝"));
		var _loc5_:Float = As3.floatOf(_loc2_.getAnimalNum(As3.floatOf(Reflect.field(_loc3_, "house2")), "棚"));
		var _loc6_:Float = _loc4_ - As3.floatOf(Reflect.field(_loc3_, "animal1"));
		var _loc7_:Float = _loc5_ - As3.floatOf(Reflect.field(_loc3_, "animal2"));
		if (_loc6_ <= 0 && _loc7_ <= 0) {
			this.alertTxt2.htmlText = "温馨提示：<b>窝</b>已经住满了，<b>棚</b>已经住满了";
		}
		if (_loc7_ <= 0 && _loc6_ > 0) {
			this.alertTxt2.htmlText = "温馨提示：您还可以领养<b>" + _loc6_ + "</b>只住<b>窝</b>的动物，<b>棚</b>已经住满了";
		}
		if (_loc6_ <= 0 && _loc7_ > 0) {
			this.alertTxt2.htmlText = "温馨提示：您还可以领养<b>" + _loc7_ + "</b>只住<b>棚</b>的动物，<b>窝</b>已经住满了";
		}
		if (_loc7_ > 0 && _loc6_ > 0) {
			this.alertTxt2.htmlText = "温馨提示：您还可以领养<b>" + _loc6_ + "</b>只住<b>窝</b>的动物，<b>" + _loc7_ + "</b>只住<b>棚</b>的动物";
		}
	}

	// ShopSeedTile.as:446-451
	private function linkClick(param1:ViewEvent):Void {
		var _loc2_:ViewEvent = new ViewEvent(ViewEvent.LINK_CLICK);
		_loc2_.data = param1.data;
		dispatchEvent(_loc2_);
	}
}
