package mc.view.main.head;

import com.minutes.ui.collections.SimpleCollection;
import common.LocalData;
import common.MaterialLib;
import mc.api.BeastAPI;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.main.floating.Float;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.geom.Point;
import shim.As3;

/**
 * mc.view.main.head.HeadBar —— HeadBar.as 逐句对应（issue #93）。牧场顶栏
 * 容器：HeadBg 素材底 + PersonInfo 个人信息件 + HeadToolBar 右端工具条。
 * init（ADDED_TO_STAGE 一次性）：HOST_CHANGE/ADD_EXP/ADD_MONEY 三弱监听
 * + no_reg 降交互；setPersonInfo 六字段灌入（黄钻色阶 VipL 前缀、qzone
 * 本人头像取 LocalData OwnerHead）；headToolBar 按舞台宽三档间距
 * （<700→3、700-799→8、≥800→11）右贴排布；子件点击事件按 name 分派
 * ——warehouse 带 localToGlobal 起始坐标的开窗动画锚点、farm 跳好友、
 * MC 回自己牧场（setUser+showFarmStage）、mill/decorate/dial 各走其路。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/HeadBar.as。
 *
 * PORT-NOTE（动态键读/写）：host["userName"]/["yellowstatus"] 等 Object
 * 键读 → Reflect.field；host["headPic"] 写 → Reflect.setField（Dynamic
 * 字符串键下标在 cpp 上是非法通道，CLAUDE.md 扫描分流）。yellowstatus
 * `== 0` 松等 → As3.floatOf 双形态数值判（#8 同类先例：JSON 数值/字符串
 * 双形态）。
 */
@:keep
class HeadBar extends SimpleCollection {
	// HeadBar.as:22-28
	private var _personInfo:PersonInfo;
	private var mainData:MainData;
	private var na:NumAnimation;
	public var headToolBar:HeadToolBar;

	// HeadBar.as:30-36（bg 素材 + 自身不吃鼠标 + ADDED_TO_STAGE 一次性闸）
	public function new() {
		super();
		bg = cast(Std.isOfType(MaterialLib.getInstance().getMaterial("HeadBg"), Sprite) ? MaterialLib.getInstance().getMaterial("HeadBg") : null, Sprite);
		this.mouseEnabled = false;
		addEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
	}

	// HeadBar.as:38-61（setPersonInfo 逐字——黄钻判：yellowstatus 键缺或
	// ==0 蓝，否则黄 + VipL{yellowlevel}；qzone 本人头像改走本地缓存
	// OwnerHead（写回 host——供后续读取的一致视图）；六字段灌入序逐字）
	private function setPersonInfo():Void {
		if (this.mainData.host != null) {
			this._personInfo.userName = Reflect.field(this.mainData.host, "userName");
			if (!As3.hasProp(this.mainData.host, "yellowstatus") || As3.floatOf(Reflect.field(this.mainData.host, "yellowstatus")) == 0) {
				this._personInfo.color = Level.BLUE;
			} else {
				this._personInfo.color = Level.YELLOW;
				this._personInfo.vip = "VipL" + Std.string(Reflect.field(this.mainData.host, "yellowlevel"));
			}
			if (this.mainData.me == true && LocalData.mode == "qzone") {
				Reflect.setField(this.mainData.host, "headPic", LocalData.getInstance().getObject("OwnerHead"));
			}
			this._personInfo.url = Reflect.field(this.mainData.host, "headPic");
			this._personInfo.goldValue = As3.floatOf(Reflect.field(this.mainData.host, "money"));
			this._personInfo.rpValue = As3.floatOf(Reflect.field(this.mainData.host, "moralexp"));
			this._personInfo.exp = As3.intOf(Reflect.field(this.mainData.host, "exp"));
		}
	}

	// HeadBar.as:63-125（headToolBarChildClick 逐字——data 空早返；warehouse
	// 支带 target 的 localToGlobal 起动画锚点（startX/startY），shop/dial
	// 裸开窗，farm 走 navigateClick，MC 回自己牧场，mill 直接 gotoPlayMill
	// 并 return（原文位置逐字），decorate 非本人先 setUser 再开窗；else-if
	// 链的嵌套结构（mill/decorate/dial 在最末 else 内部再分）照抄）
	private function headToolBarChildClick(param1:ViewEvent):Void {
		var _loc3_:DisplayObject = null;
		var _loc4_:Point = null;
		var _loc5_:WindowEvent = null;
		var _loc2_:Dynamic = param1.data;
		if (_loc2_ == null) {
			return;
		}
		if (As3.eqString(Reflect.field(_loc2_, "name"), "warehouse")) {
			_loc5_ = new WindowEvent(WindowEvent.OPEN);
			_loc5_.windowName = "warehouse";
			if (Std.isOfType(Reflect.field(_loc2_, "target"), DisplayObject)) {
				_loc3_ = cast(Reflect.field(_loc2_, "target"), DisplayObject);
				_loc4_ = this.headToolBar.localToGlobal(new Point(_loc3_.x, _loc3_.y));
				// startX/startY 是 Int 访问器（WindowEvent.as）——AS3 Number→int
				// 隐式截断，intOf 复刻（cpp 静态目标无隐式窄化）
				_loc5_.startX = As3.intOf(_loc4_.x);
				_loc5_.startY = As3.intOf(_loc4_.y);
			}
			ViewControl.getInstance().dispatchEvent(_loc5_);
		} else if (As3.eqString(Reflect.field(_loc2_, "name"), "shop")) {
			_loc5_ = new WindowEvent(WindowEvent.OPEN);
			_loc5_.windowName = "shop";
			ViewControl.getInstance().dispatchEvent(_loc5_);
		} else if (As3.eqString(Reflect.field(_loc2_, "name"), "farm")) {
			this.navigateClick();
		} else if (As3.eqString(Reflect.field(_loc2_, "name"), "MC")) {
			Command.getInstance().mainCommand.setUser();
			BeastAPI.getInstance().showFarmStage();
		} else {
			if (As3.eqString(Reflect.field(_loc2_, "name"), "mill")) {
				Command.getInstance().mainCommand.gotoPlayMill();
				return;
			}
			if (As3.eqString(Reflect.field(_loc2_, "name"), "decorate")) {
				if (!this.mainData.me) {
					Command.getInstance().mainCommand.setUser();
				}
				_loc5_ = new WindowEvent(WindowEvent.OPEN);
				_loc5_.windowName = "diy";
				ViewControl.getInstance().dispatchEvent(_loc5_);
			} else if (As3.eqString(Reflect.field(_loc2_, "name"), "dial")) {
				_loc5_ = new WindowEvent(WindowEvent.OPEN);
				_loc5_.windowName = "dial";
				ViewControl.getInstance().dispatchEvent(_loc5_);
			}
		}
	}

	// HeadBar.as:127-131
	private function onAddedToStage(param1:Event):Void {
		removeEventListener(Event.ADDED_TO_STAGE, this.onAddedToStage);
		this.init();
	}

	// HeadBar.as:133-162（init 逐字——mainData 三弱监听 + no_reg 强监听；
	// PersonInfo x15；间距三档（<700→3、[700,800)→8、其余→11）后
	// setPosition，右贴 x = 舞台宽 - 条宽 - 间距）
	private function init():Void {
		this.mainData = MData.getInstance().mainData;
		this.mainData.addEventListener(MainData.HOST_CHANGE, this.hostChange, false, 0, true);
		this.mainData.addEventListener(MainData.ADD_EXP, this.addExp, false, 0, true);
		this.mainData.addEventListener(MainData.ADD_MONEY, this.addMoney, false, 0, true);
		this.mainData.addEventListener("no_reg", this.noReg);
		this._personInfo = new PersonInfo();
		this._personInfo.x = 15;
		addChild(this._personInfo);
		this.setPersonInfo();
		this.headToolBar = new HeadToolBar();
		var _loc1_:Int = 8;
		if (stage.stageWidth < 700) {
			_loc1_ = 3;
		} else if (stage.stageWidth >= 700 && stage.stageWidth < 800) {
			_loc1_ = 8;
		} else {
			_loc1_ = 11;
		}
		this.headToolBar.setPosition(_loc1_);
		this.headToolBar.x = stage.stageWidth - this.headToolBar.width - _loc1_;
		this.headToolBar.addEventListener(ViewEvent.CHILD_CLICK, this.headToolBarChildClick);
		addChild(this.headToolBar);
	}

	// HeadBar.as:164-167
	private function navigateClick():Void {
		Command.getInstance().mainCommand.setExpressUser(this.mainData.currentUser, true);
	}

	// HeadBar.as:169-172
	private function hostChange(param1:Event):Void {
		this.setPersonInfo();
	}

	// HeadBar.as:174-179
	private function noReg(param1:Event):Void {
		this.mouseChildren = false;
		this.mouseEnabled = false;
		this.alpha = 0.7;
	}

	// HeadBar.as:181-194（addExp 逐字——exp 先灌（addExp==0 也灌）；
	// 非零才飘 AddMoneyFloating fid1 (240,17) 经 Float.open）
	private function addExp(param1:Event):Void {
		var _loc2_:AddMoneyFloating = null;
		this._personInfo.exp = As3.intOf(Reflect.field(this.mainData.host, "exp"));
		if (this.mainData.addExp != 0) {
			_loc2_ = new AddMoneyFloating();
			_loc2_.fid = 1;
			_loc2_.x = 240;
			_loc2_.y = 17;
			_loc2_.data = Std.string(this.mainData.addExp);
			Float.open(_loc2_);
		}
	}

	// HeadBar.as:196-217（addMoney 逐字——先 distory 旧动画再新起
	// NumAnimation(personInfo,"goldValue",当前值,host.money)；负值钳零
	// **在 NumAnimation 构造之后**（动画仍从负原值起跳，原文顺序照抄）；
	// 非零飘 fid2 (100,65)）
	private function addMoney(param1:Event):Void {
		var _loc2_:AddMoneyFloating = null;
		if (this.na != null) {
			this.na.distory();
		}
		this.na = new NumAnimation(this._personInfo, "goldValue", this._personInfo.goldValue, As3.floatOf(Reflect.field(this.mainData.host, "money")));
		if (this._personInfo.goldValue < 0) {
			this._personInfo.goldValue = 0;
		}
		if (this.mainData.addMoney != 0) {
			_loc2_ = new AddMoneyFloating();
			_loc2_.fid = 2;
			_loc2_.x = 100;
			_loc2_.y = 65;
			_loc2_.data = Std.string(this.mainData.addMoney);
			Float.open(_loc2_);
		}
	}
}
