package mc.view.main.friend;

import common.MaterialLib;
import mc.api.BeastAPI;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.main.cursor.Cursor;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.Graphics;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.events.MouseEvent;
import openfl.filters.ColorMatrixFilter;
import openfl.geom.Matrix;
import openfl.net.URLRequest;
import openfl.text.TextField;
import openfl.text.TextFormat;
import shim.As3;
import shim.ClipProps;

/**
 * mc.view.main.friend.Friend —— Friend.as 逐句对应（issue #93）。好友列表行：
 * List_Item 素材 8 具名子件（highLight_mc/name_txt/head_mc/level_txt/
 * level_mc/vip_mc/status_mc/nc_btn），friendData setter 的用户名截断
 * （>4 长度按全角 1/半角 0.5 计数截到 4 宽度 + ".."、userName 缺省
 * "牧场玩家"）、yellowlevel/yellowstatus null 化零、userlevel setter
 * 的 39423 基色与 isMe 红（13369344）、≤3 级白字 + 分档字号
 * （<10→16/<100→13/<1000→10/<10000→8/else 6）与 y 位 5/7/8/9/10、
 * user setter 的 VipL 位图装配（x=userName.x+textWidth+4、y=10、
 * 16x13）与 null 落 " "、selected setter 按 uId 匹配换 highlight
 * alpha 0.8/0、setMC 未开通牧场的灰度矩阵与 mouseEnabled 关、
 * setStatus 的 zdo/tdo/gdo/udo/pdo/bdo 六路优先级与
 * friendStatusRelate 回登记、dispatchData 的 Status_z/Status_u/
 * nc_btn 三分流与 "friend" ViewEvent 广播。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/friend/Friend.as。
 *
 * 注意：fiendData getter 原文拼写即 fiend（Friend.as:108），逐字保留。
 *
 * 动态读写注记（CLAUDE.md 禁裸写三选一 + 读侧同通道）：
 * - status_mc.ID（:210 等处写、dispatchData/_MOUSE_OVER 读）是时间轴
 *   剪辑上的原版动态属性 → ClipProps 侧表，写读同通道。
 * - 好友数据对象（friendData/fiendData/updateMark/updateHead/friendStatus）
 *   是普通数据对象 → Reflect 通道。
 * - param1.target 上的 ID 读：target 恒 DisplayObject——ClipProps 侧表读
 *   （写侧同表）。
 * PORT-NOTE（dispatchData 的 wild 反射链）：wild.com.Shell.command.CmdAPI
 * 属 activities 切割模块未译——原文 `CmdAPI.getInstance().api` 直链按
 * CLAUDE.md 反射映射落 Type.resolveClass+Reflect 等价链；类缺位时
 * resolveClass 恒 null（真机点击流才进——setExpressUser/hasMC 两支
 * 先行短路多数路径），真身归 activities 模块翻译后此链自然复活。
 */
@:keep
class Friend extends Sprite {
	// Friend.as:30-68
	private var status_mc:MovieClip;
	private var _selected:Bool = false;
	private var mainData:MainData;
	private var _friendData:Dynamic = null;
	private var loader:Loader;
	private var _vipLevelMaterial:String = "VipL";
	private var vip:Sprite;
	private var _isme:Bool = false;
	private var highlight:Sprite;
	private var hasMC:Bool = true;
	private var _vipLevel:Int = 0;
	private var leveBg:Sprite;
	private var listItem:Sprite;
	private var nc_btn:Sprite;
	private var _icon:String;
	private var userIcon:Sprite;
	private var leve:TextField;
	private var _vipStatus:Int = 0;
	private var userName:TextField;
	private var _userLevel:Int = 0;

	// Friend.as:70-98
	public function new() {
		super();
		this.buttonMode = true;
		this.listItem = cast MaterialLib.getInstance().getMaterial("List_Item");
		this.highlight = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("highLight_mc");
		this.userName = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("name_txt");
		this.userIcon = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("head_mc");
		this.leve = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("level_txt");
		this.leveBg = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("level_mc");
		this.vip = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("vip_mc");
		this.status_mc = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("status_mc");
		this.nc_btn = cast cast(this.listItem, openfl.display.DisplayObjectContainer).getChildByName("nc_btn");
		this.mainData = MData.getInstance().mainData;
		this.highlight.mouseEnabled = false;
		this.leveBg.mouseEnabled = false;
		this.userIcon.mouseEnabled = false;
		this.userIcon.mouseChildren = false;
		this.leve.mouseEnabled = false;
		this.userName.mouseEnabled = false;
		this.userName.selectable = false;
		this.status_mc.mouseChildren = false;
		this.addChild(this.listItem);
		this.addEventListener(MouseEvent.MOUSE_OVER, this._MOUSE_OVER);
		this.addEventListener(MouseEvent.MOUSE_OUT, this._MOUSE_OUT);
		this.addEventListener(MouseEvent.CLICK, this.dispatchData);
		this.mainData.addEventListener(MainData.HEAD_UPDATE, this.onHeadChange);
		this.mainData.addEventListener(MainData.MARK_UPDATE, this.onMarkUpdate);
	}

	// Friend.as:100-106
	private function changBg(param1:MouseEvent):Void {
		if (!this._selected) {
			this.highlight.alpha = 0.5;
		}
	}

	// Friend.as:108-111（原文 getter 拼写 fiendData，逐字保留）
	public var fiendData(get, never):Dynamic;

	private function get_fiendData():Dynamic {
		return this._friendData;
	}

	// Friend.as:113-116
	public var vipStatus(get, set):Int;

	private function get_vipStatus():Int {
		return this._vipStatus;
	}

	// Friend.as:118-131
	private function drawG(param1:Graphics, param2:BitmapData, param3:Matrix = null):Void {
		param1.clear();
		param1.beginBitmapFill(param2, param3, false, true);
		if (param3 != null) {
			param1.drawRect(0, 0, param2.width * param3.a, param2.height * param3.d);
		} else {
			param1.drawRect(0, 0, param2.width, param2.height);
		}
		param1.endFill();
	}

	// Friend.as:133-170/:382-385
	public var user(get, set):String;

	private function set_user(param1:String):String {
		var i:Int = 0;
		var f:DisplayObject = null;
		var vipDataClass:Class<Dynamic> = null;
		var vipData:BitmapData = null;
		var value:String = param1;
		if (value == null) {
			value = " ";
		}
		this.userName.text = value;
		if (this.vip != null && this.vip.numChildren > 0) {
			i = 0;
			while (i < this.vip.numChildren) {
				f = this.vip.removeChildAt(0);
				f = null;
				i++;
			}
		}
		if (this.vipStatus != 0) {
			try {
				this.vip.y = 10;
				this.vip.x = this.userName.x + this.userName.textWidth + 4;
				vipDataClass = cast MaterialLib.getInstance().getClass(this._vipLevelMaterial + this.vipLevel);
				vipData = cast Type.createInstance(vipDataClass, [16, 13]);
				this.vip.addChild(new Bitmap(vipData));
				addChild(this.vip);
			} catch (e:openfl.errors.Error) {}
		}
		return param1;
	}

	private function get_user():String {
		return this.userName.text;
	}

	// Friend.as:172-175/:286-333
	public var userlevel(get, set):Int;

	private function get_userlevel():Int {
		return this._userLevel;
	}

	private function set_userlevel(param1:Int):Int {
		this._userLevel = param1;
		this.leve.text = Std.string(param1);
		var _loc2_:Int = 39423;
		if (this.isMe) {
			_loc2_ = 13369344;
		}
		if (param1 < 10) {
			if (param1 <= 3) {
				_loc2_ = 16777215;
				if (this.isMe) {
					_loc2_ = 13369344;
				}
				this.leve.setTextFormat(new TextFormat("embedFontA", 16, _loc2_, true));
			} else {
				this.leve.setTextFormat(new TextFormat("embedFontA", 16, _loc2_, true));
			}
			this.leve.y = 5;
		} else if (param1 >= 10 && param1 < 100) {
			this.leve.setTextFormat(new TextFormat("embedFontA", 13, _loc2_, true));
			this.leve.y = 7;
		} else if (param1 >= 100 && param1 < 1000) {
			this.leve.setTextFormat(new TextFormat("embedFontA", 10, _loc2_, true));
			this.leve.y = 8;
		} else if (param1 >= 1000 && param1 < 10000) {
			this.leve.setTextFormat(new TextFormat("embedFontA", 8, _loc2_, false));
			this.leve.y = 9;
		} else {
			this.leve.setTextFormat(new TextFormat("embedFontA", 6, _loc2_, false));
			this.leve.y = 10;
		}
		this.leve.embedFonts = true;
		return param1;
	}

	// Friend.as:177-183
	private function backBg(param1:MouseEvent):Void {
		if (!this._selected) {
			this.highlight.alpha = 0;
		}
	}

	// Friend.as:185-190
	private function hideVipTip():Void {
		var _loc1_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		_loc1_.tipType = "MouseTip";
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}

	// Friend.as:192-276（六路优先级逐字——zdo/tdo 判 ==1，gdo/udo/pdo/bdo
	// 判真值，原文不对称照抄；friendStatus 键取 int 化 uId 的串化）
	public function setStatus():Void {
		var _loc1_:Int = 0;
		var _loc2_:Dynamic = null;
		var _loc3_:Sprite = null;
		if (this.status_mc.numChildren > 0) {
			this.status_mc.removeChildAt(0);
		}
		if (As3.truthy(this.mainData.friendStatus)) {
			if (!As3.hasProp(this._friendData, "pf") || As3.floatOf(Reflect.field(this._friendData, "pf")) == 0) {
				return;
			}
			_loc1_ = As3.intOf(Reflect.field(this._friendData, "uId"));
			_loc2_ = Reflect.field(this.mainData.friendStatus, Std.string(_loc1_));
			if (As3.truthy(_loc2_) && As3.floatOf(Reflect.field(_loc2_, "zdo")) == 1) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_z"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_z") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_z");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
			if (As3.truthy(_loc2_) && As3.floatOf(Reflect.field(_loc2_, "tdo")) == 1) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_t"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_t") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_t");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
			if (As3.truthy(_loc2_) && As3.truthy(Reflect.field(_loc2_, "gdo"))) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_g"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_g") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_g");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
			if (As3.truthy(_loc2_) && As3.truthy(Reflect.field(_loc2_, "udo"))) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_u"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_u") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_u");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
			if (As3.truthy(_loc2_) && As3.truthy(Reflect.field(_loc2_, "pdo"))) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_p"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_p") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_p");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
			if (As3.truthy(_loc2_) && As3.truthy(Reflect.field(_loc2_, "bdo"))) {
				_loc3_ = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("Status_b"), Sprite) ? MaterialLib.getInstance().getMaterial("Status_b") : null, Sprite);
				if (As3.truthy(_loc3_)) {
					this.status_mc.addChild(_loc3_);
					ClipProps.set(this.status_mc, "ID", "Status_b");
				}
				Reflect.setField(this.mainData.friendStatusRelate, Std.string(Reflect.field(this._friendData, "uId")), this);
				return;
			}
		}
	}

	// Friend.as:278-284
	private function showMcTip():Void {
		var _loc1_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc1_.tipType = "MouseTip";
		_loc1_.tipArgument = "点击进入好友农场";
		ViewControl.getInstance().dispatchEvent(_loc1_);
	}

	// Friend.as:335-351
	private function onMarkUpdate(param1:Event):Void {
		var uplist:Dynamic = null;
		var e:Event = param1;
		try {
			uplist = this.mainData.updateMark;
			if (As3.truthy(Reflect.field(uplist, Std.string(Reflect.field(this._friendData, "uin"))))) {
				Reflect.setField(this.fiendData, "userName", Reflect.field(uplist, Std.string(Reflect.field(this._friendData, "uin"))));
				this.friendData = this.fiendData;
			}
		} catch (e:openfl.errors.Error) {}
	}

	// Friend.as:353-365
	public var selected(never, set):String;

	private function set_selected(param1:String):String {
		if (As3.eqString(param1, Std.string(Reflect.field(this._friendData, "uId"))) || param1 == Reflect.field(this._friendData, "uId")) {
			this._selected = true;
			this.highlight.alpha = 0.8;
		} else {
			this._selected = false;
			this.highlight.alpha = 0;
		}
		return param1;
	}

	// Friend.as:367-380/:538-541
	public var isMe(get, set):Bool;

	private function set_isMe(param1:Bool):Bool {
		this._isme = param1;
		if (this._isme) {
			this.userName.setTextFormat(new TextFormat(null, 12, 13369344));
			this.userlevel = this._userLevel;
		} else {
			this.userName.setTextFormat(new TextFormat(null, 12, 3355443));
			this.userlevel = this._userLevel;
		}
		return param1;
	}

	private function get_isMe():Bool {
		return this._isme;
	}

	// Friend.as:387-390/:543-546
	public var vipLevel(get, set):Int;

	private function set_vipLevel(param1:Int):Int {
		this._vipLevel = param1;
		return param1;
	}

	private function get_vipLevel():Int {
		return this._vipLevel;
	}

	// Friend.as:392-401
	private function showNameTip():Void {
		var _loc1_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc1_.tipType = "MouseTip";
		if (!As3.hasProp(this._friendData, "pf") || As3.floatOf(Reflect.field(this._friendData, "pf")) == 0) {
			_loc1_.tipArgument = "该好友未开通牧场";
			ViewControl.getInstance().dispatchEvent(_loc1_);
		}
	}

	// Friend.as:403-407
	public function clear():Void {
		this.mainData.removeEventListener(MainData.HEAD_UPDATE, this.onHeadChange);
		this.mainData.removeEventListener(MainData.MARK_UPDATE, this.onMarkUpdate);
	}

	// Friend.as:409-480（截断循环逐字：计数→宽度判定 break（触发字符
	// 已计入但不入串）→追加；循环走完宽度判决 false 落原文支）
	public var friendData(never, set):Dynamic;

	private function set_friendData(param1:Dynamic):Dynamic {
		var _loc4_:Int = 0;
		var _loc5_:Int = 0;
		var _loc6_:String = null;
		var _loc7_:Int = 0;
		this._friendData = param1;
		var _loc2_:String = "";
		if (Reflect.field(param1, "yellowlevel") == null) {
			this.vipLevel = 0;
		} else {
			this.vipLevel = As3.intOf(Reflect.field(param1, "yellowlevel"));
		}
		if (Reflect.field(param1, "yellowstatus") == null) {
			this.vipStatus = 0;
		} else {
			this.vipStatus = As3.intOf(Reflect.field(param1, "yellowstatus"));
		}
		this.icon = Reflect.field(param1, "headPic");
		this.userlevel = As3.intOf(Reflect.field(param1, "sort"));
		if (!As3.truthy(Reflect.field(param1, "userName"))) {
			Reflect.setField(param1, "userName", "牧场玩家");
		}
		var userNameStr:String = Reflect.field(param1, "userName");
		var _loc3_:Int = As3.intOf(userNameStr.length);
		if (_loc3_ > 4) {
			_loc4_ = 0;
			_loc5_ = 0;
			_loc6_ = "";
			_loc7_ = 0;
			while (_loc7_ < _loc3_) {
				if (StringTools.fastCodeAt(userNameStr, _loc7_) > 255) {
					_loc4_ += 1;
				} else {
					_loc5_ += 1;
				}
				if (_loc4_ + _loc5_ / 2 > 4) {
					break;
				}
				_loc6_ += userNameStr.charAt(_loc7_);
				_loc7_++;
			}
			if (_loc4_ + _loc5_ / 2 > 4) {
				_loc2_ = _loc6_ + "..";
			} else {
				_loc2_ = userNameStr;
			}
		} else {
			_loc2_ = userNameStr;
		}
		this.user = _loc2_;
		this.isMe = As3.truthy(Reflect.field(param1, "me"));
		this.setStatus();
		this.setMC(param1);
		return param1;
	}

	// Friend.as:482-488
	private function showFlagTip(param1:String):Void {
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "MouseTip";
		_loc2_.tipArgument = param1;
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// Friend.as:490-521（target 的 ID 走 ClipProps 侧表读——写侧同表；
	// PORT-NOTE 见类头：CmdAPI 反射链）
	private function dispatchData(param1:MouseEvent):Void {
		var _loc2_:ViewEvent = null;
		if (ClipProps.get(param1.target, "ID") == "Status_z") {
			Command.getInstance().mainCommand.floatWindow("召回邀请发送成功，经验值加");
		} else if (ClipProps.get(param1.target, "ID") == "Status_u") {
			var cmdApiClass:Class<Dynamic> = cast Type.resolveClass("wild.com.Shell.command.CmdAPI");
			Reflect.field(Reflect.callMethod(null, Reflect.field(cmdApiClass, "getInstance"), []), "api").showWildStage();
			if (Reflect.field(this.fiendData, "uId") == this.mainData.currentUserId) {
				return;
			}
		} else {
			var cmdApiClass:Class<Dynamic> = cast Type.resolveClass("wild.com.Shell.command.CmdAPI");
			Reflect.field(Reflect.callMethod(null, Reflect.field(cmdApiClass, "getInstance"), []), "api").showFarmStage();
		}
		if (param1.target == this.nc_btn) {
			Command.getInstance().mainCommand.setExpressUser(this.fiendData);
			return;
		}
		if (this.hasMC) {
			_loc2_ = new ViewEvent("friend", true);
			_loc2_.data = this._friendData;
			this.dispatchEvent(_loc2_);
		}
		Reflect.field(BeastAPI.cmdSetupClassObj, "removeText")();
	}

	// Friend.as:523-526
	private function set_vipStatus(param1:Int):Int {
		this._vipStatus = param1;
		return param1;
	}

	// Friend.as:528-536
	public var levelBg(never, set):BitmapData;

	private function set_levelBg(param1:BitmapData):BitmapData {
		if (param1 != null) {
			this.drawG(this.leveBg.graphics, param1);
			this.leveBg.width = param1.width;
			this.leveBg.height = param1.height;
		}
		return param1;
	}

	// Friend.as:548-553（`Loader(param1.target.loader)` 强转链——target
	// 是 contentLoaderInfo，loader 回指）
	private function completeHandler(param1:Event):Void {
		var _loc2_:Loader = cast(Reflect.field(param1.target, "loader"), Loader);
		_loc2_.width = 25;
		_loc2_.height = 25;
	}

	// Friend.as:555-584
	private function _MOUSE_OVER(param1:MouseEvent):Void {
		this.changBg(param1);
		if (param1.target == this.status_mc) {
			if (ClipProps.get(this.status_mc, "ID") != null) {
				switch (ClipProps.get(this.status_mc, "ID")) {
					case "Status_z":
						this.showFlagTip("点击可召回好友并获取经验值");
					case "Status_u":
						this.showFlagTip("驱赶野生动物");
					default:
						this.showFlagTip("该用户牧场可以操作");
				}
			}
		} else if (param1.target == this.nc_btn) {
			this.showMcTip();
		} else {
			this.showNameTip();
		}
		Cursor.useSystem();
	}

	// Friend.as:586-619/:637-640（`param1 ||= ""` 是 AS3 逻辑赋值运算——
	// falsy 落 ""；null 已在上面 return，唯 falsy 余 "" 本身，赋值是
	// 死代码但语义照抄）
	public var icon(get, set):String;

	private function set_icon(param1:String):String {
		var _loc4_:Int = 0;
		var _loc2_:Int = this.userIcon.numChildren;
		this.userIcon.graphics.clear();
		if (_loc2_ > 0) {
			while (_loc4_ < _loc2_) {
				this.userIcon.removeChildAt(_loc4_);
				_loc4_++;
			}
		}
		if (param1 == null) {
			return param1;
		}
		this._icon = param1;
		if (this.loader != null && this.userIcon.contains(this.loader)) {
			this.loader.contentLoaderInfo.removeEventListener(Event.COMPLETE, this.completeHandler);
			this.loader.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, this.ioErrorHandler);
			this.loader.unload();
			this.userIcon.removeChild(this.loader);
			this.loader = null;
		}
		if (!As3.truthy(param1)) {
			param1 = "";
		}
		this.loader = new Loader();
		this.loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.completeHandler);
		this.loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.ioErrorHandler);
		var _loc3_:URLRequest = new URLRequest(param1);
		this.loader.load(_loc3_);
		this.userIcon.addChild(this.loader);
		return param1;
	}

	private function get_icon():String {
		return this._icon;
	}

	// Friend.as:621-625
	private function _MOUSE_OUT(param1:MouseEvent):Void {
		this.backBg(param1);
		this.hideVipTip();
	}

	// Friend.as:627-635
	private function ioErrorHandler(param1:IOErrorEvent):Void {
		var _loc2_:URLRequest = null;
		if (this.loader != null) {
			_loc2_ = new URLRequest("");
			this.loader.load(_loc2_);
		}
	}

	// Friend.as:642-655
	private function onHeadChange(param1:Event):Void {
		var uplist:Dynamic = null;
		var e:Event = param1;
		try {
			uplist = this.mainData.updateHead;
			Reflect.setField(this.fiendData, "headPic",
				As3.arrAt(cast Reflect.field(uplist, Std.string(Reflect.field(this._friendData, "uin"))), 0));
			this.friendData = this.fiendData;
		} catch (e:openfl.errors.Error) {}
	}

	// Friend.as:657-677（filters 数组写 openfl (get,set) 属性——赋值处
	// cast（lessons「filters 写 cast」条）；同一数组四件同滤镜逐字）
	private function setMC(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		if (!As3.hasProp(param1, "pf") || As3.floatOf(Reflect.field(param1, "pf")) == 0) {
			_loc2_ = [new ColorMatrixFilter([0.3, 0.59, 0.11, 0, 0, 0.3, 0.59, 0.11, 0, 0, 0.3, 0.59, 0.11, 0, 0, 0, 0, 0, 1, 0])];
			this.userName.filters = cast _loc2_;
			this.userIcon.filters = cast _loc2_;
			this.leveBg.filters = cast _loc2_;
			this.leve.filters = cast _loc2_;
			this.hasMC = false;
			this.userName.alpha = 0.5;
			this.useHandCursor = false;
			this.mouseEnabled = false;
			this.nc_btn.alpha = 0.6;
			this.vip.alpha = 0.6;
		}
	}
}
