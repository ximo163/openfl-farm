package mc.control;

import com.adobe.utils.StringUtil;
import common.INI;
import common.LocalData;
import mc.events.WindowEvent;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.fBridge.FeartureManager;
import mc.fBridge.RequestManager;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ProductData;
import mc.view.farm.GetCropID;
import mc.view.farm.animals.Animal;
import mc.view.farm.animals.AnimalManager;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import mc.view.main.cursor.Cursor;
import mc.view.main.leftInfo.REGiftWindow;
import mc.view.main.windowControl.WControl;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.TimerEvent;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.control.FarmCommand —— FarmCommand.as 逐句对应（issue #88 牧场命令层
 * 真身，原类 1469 loc）：牧场农场操作命令——喂食/罐头/拍蚊/扫便/偷取/
 * 收获/拆建的请求拼装、前置守卫与应答分派。
 * legacy/decompiled/Master2_v_142/scripts/mc/control/FarmCommand.as。
 *
 * PORT-NOTE（Flash→Haxe 通译件）：
 * - flash.utils.setTimeout/clearTimeout → As3.setTimeout/As3.clearTimeout
 *   （返回 uint 句柄——原文 addFoodTimeoutId:Number 持有，clearTimeout 侧
 *   经 As3.int32 强转回 Int——与 ToolCommand.timeoutId 同通道）；
 * - flash.utils.getTimer → As3.getTimer（恒非负基线，见 shim 文档）；
 * - E4X `INI.getInstance().data.animals.animal.(@id == x)[0]` 手译
 *   （类尾私有助手——GetCropID 同款 xmlNormalize/childNamed/childAttr/
 *   attrStr 元件，本类自用件）；
 * - 应答参数 `param1["k"]` → Reflect.field 通道；`hasOwnProperty` →
 *   As3.hasProp；动态下标数组读写的类型修正见各方法内 PORT-NOTE。
 */
@:keep
class FarmCommand extends EventDispatcher {
	// FarmCommand.as:35
	private var loopTimer:Timer;

	// FarmCommand.as:37
	private var mainData:MainData;

	// FarmCommand.as:39
	private var requestStartTime:Float;

	// FarmCommand.as:41（`private var requestTime:Object = {}`——初值
	// 照抄；测试经 @:access 复位该字段再钉 bug 两态）
	private var requestTime:Dynamic = {};

	// FarmCommand.as:43
	private var farmData:FarmData;

	// FarmCommand.as:45（isShouhuo 公共字段——getCropStatus 复位面）
	public var isShouhuo:Bool = false;

	// FarmCommand.as:47
	private var harvestList:Array<Dynamic>;

	// FarmCommand.as:49
	private var _recallTime:Int = 0;

	// FarmCommand.as:51
	private var productData:ProductData;

	// FarmCommand.as:53
	private var fr:FRequest;

	// FarmCommand.as:55
	private var _theftReturn:Dynamic;

	// FarmCommand.as:57
	private var _playShouHuoAnimation:Bool = false;

	// FarmCommand.as:59
	private var looptime:Float = 600;

	// FarmCommand.as:61
	private var _feedAnimalIndex:Float = -1;

	// FarmCommand.as:63（原文 Number——setTimeout 句柄（uint）经 Number 持有；
	// clearTimeout 侧 As3.int32 强转回 Int——ToolCommand.timeoutId 同通道）
	private var addFoodTimeoutId:Float;

	// FarmCommand.as:65
	private var _flyData:Dynamic;

	// FarmCommand.as:67-76
	public function new() {
		super();
		this.fr = FRequest.getInstance();
		this.farmData = MData.getInstance().farmData;
		this.mainData = MData.getInstance().mainData;
		this.productData = MData.getInstance().productData;
		this.mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.currentUserChange, false, 0, true);
		ResearchModel.gi().addEventListener(ResearchEvent.UPDATEDENSHED_SUCESS, this.updateDenShedSuccess, false, 0, true);
	}

	// FarmCommand.as:78-127
	private function useToolsCanFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Dynamic = null;
		if (Reflect.field(param1, "ecode") == 0) {
			if (As3.hasProp(param1, "serial")) {
				if (this.checkErrorReturn2(param1, "animal", null, Reflect.field(param1, "serial"))) {
					EventRecorder.recordErrorEvent("160938", 0, 14);
					return;
				}
			} else if (this.checkErrorReturn2(param1, "animal", null, this._feedAnimalIndex)) {
				EventRecorder.recordErrorEvent("160938", 0, 14);
				return;
			}
			EventRecorder.recordSueecssEvent("160938", 0);
			this.mainData = MData.getInstance().mainData;
			_loc2_ = this.mainData.animalData;
			if (As3.hasProp(param1, "animal")) {
				// 原文 `_loc2_[param1["animal"]["serial"]] = param1["animal"]`
				// ——动态下标写（serial 是 Number）+ 动态接收者写：arrPut 通道
				As3.arrPut(_loc2_, As3.intOf(Reflect.field(Reflect.field(param1, "animal"), "serial")), Reflect.field(param1, "animal"));
				this.mainData.nextStatusAnimal = Reflect.field(param1, "animal");
			}
			FarmData.feedAnimalReturn = param1;
			ViewControl.getInstance().dispatchEvent(new Event("canFeed"));
			_loc3_ = this.getSeed(Reflect.field(Reflect.field(param1, "post_data"), "tid"), "7");
			// 原文 `--_loc3_["amount"]`——动态接收者减量写：Reflect 读改写
			Reflect.setField(_loc3_, "amount", As3.floatOf(Reflect.field(_loc3_, "amount")) - 1);
			if (As3.floatOf(Reflect.field(_loc3_, "amount")) <= 0) {
				Cursor.setCursor("CursorArrow");
				this.farmData.reloadUserSeed = true;
			}
		} else if (As3.hasProp(param1, "direction")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
		} else if (As3.hasProp(param1, "errorContent")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "errorContent"));
		} else {
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍候重试");
		}
	}

	// FarmCommand.as:129-171
	private function checkErrorReturn2(param1:Dynamic, param2:String, param3:String = null, param4:Float = -1):Bool {
		var _loc5_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc5_ = Reflect.field(param1, "errorType");
			if (_loc5_ == "validateCode") {
				return true;
			}
			if (_loc5_ == "IOError" || _loc5_ == "httpStatus" || _loc5_ == "timeOut") {
				if (As3.truthy(param3)) {
					EventRecorder.recordErrorEvent(param3, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				}
				this.farmData.farmOperate = {
					"text": "请求超时，稍后再试。",
					"type": param2
				};
				return true;
			}
			if (_loc5_ == "system") {
				this.farmData.farmOperate = {
					"text": Reflect.field(param1, "errorContent"),
					"type": param2
				};
				return true;
			}
			if (_loc5_ != "session" && As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.farmData.farmOperate = {
					"text": Reflect.field(param1, "errorContent"),
					"type": param2,
					"serial": param4
				};
				return true;
			}
			return true;
		}
		return false;
	}

	// FarmCommand.as:173-176
	public var playShouHuoAnimation(get, never):Bool;

	private function get_playShouHuoAnimation():Bool {
		return this._playShouHuoAnimation;
	}

	// FarmCommand.as:178-187
	public function addFly(param1:Float):Void {
		var _loc2_:Dynamic = {
			"uId": this.mainData.currentUserId,
			"num": param1,
			"type": 1
		};
		this.fr.postRequest("cgi_demolish_pasture", _loc2_, this.flyFn);
		ViewControl.getInstance().addEventListener("updateFly", this.updateFly);
	}

	// FarmCommand.as:189-276
	public function useTools(param1:Float, param2:Dynamic):Void {
		var _loc5_:Xml = null;
		var _loc3_:Dynamic = this.mainData.animalData[As3.intOf(param1)];
		var _loc4_:Int = As3.intOf(Reflect.field(param2, "tId"));
		if (Reflect.field(param2, "type") == 4) {
			_loc5_ = cast GetCropID.toolToAnimal(Std.string(_loc4_));
			this._feedAnimalIndex = param1;
			// E4X `_loc3_.cId != _loc5_.@id`：animal 条目的 cId 数值/属性串
			// 两侧松等——数值化比对（attrEq 语义：E4X 属性恒字符串、
			// XMLList==Number 走数值 coercion）
			if (As3.floatOf(Reflect.field(_loc3_, "cId")) != As3.floatOf(_loc5_.get("id"))) {
				this.farmData.farmOperate = {
					"text": "只能对" + attrStr(_loc5_.get("name")) + "喂这个。",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			if (Reflect.field(_loc3_, "status") == FarmData.ANIMAL_SHENGCHAN) {
				this.farmData.farmOperate = {
					"text": "不能对生产中的动物操作",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			if (Reflect.field(_loc3_, "status") == FarmData.ANIMAL_SHOUHUO) {
				this.farmData.farmOperate = {
					"text": "不能对收获期的动物操作",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			if (As3.truthy(FarmData.sFeedTotalError)) {
				this.farmData.farmOperate = {
					"text": FarmData.sFeedTotalError,
					"type": "animal",
					"serial": param1
				};
				return;
			}
			this.fr.postRequest2("cgi_feed_special", {
				"serial": Reflect.field(_loc3_, "serial"),
				"uId": this.mainData.currentUserId,
				"tid": _loc4_
			}, this.useToolsFn);
		}
		if (Reflect.field(param2, "type") == 7) {
			this._feedAnimalIndex = param1;
			if (Reflect.field(_loc3_, "status") == FarmData.ANIMAL_DAICHAN) {
				this.farmData.farmOperate = {
					"text": "当前状态不能使用罐头",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			if (Reflect.field(_loc3_, "status") == FarmData.ANIMAL_SHENGCHAN) {
				this.farmData.farmOperate = {
					"text": "不能对生产中的动物操作",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			if (Reflect.field(_loc3_, "status") == FarmData.ANIMAL_SHOUHUO) {
				this.farmData.farmOperate = {
					"text": "不能对收获期的动物操作",
					"type": "animal",
					"serial": param1
				};
				return;
			}
			this.fr.postRequest2("cgi_feedcan", {
				"serial": Reflect.field(_loc3_, "serial"),
				"uId": this.mainData.currentUserId,
				"tid": _loc4_
			}, this.useToolsCanFn);
		}
	}

	// FarmCommand.as:278-281
	public function reclaim(param1:Dynamic):Void {
		this.fr.postRequest("cgi_up_animalhouse", param1, this.reclaimFn);
	}

	// FarmCommand.as:283-376
	private function onAllStealTimer(param1:TimerEvent = null):Void {
		var itemData:Dynamic = null;
		var gift:Dynamic = null;
		var giftWindow:REGiftWindow = null;
		var data:Dynamic = null;
		var itemConf:Xml = null;
		var str:String = null;
		if (this.harvestList.length > 0) {
			itemData = this.harvestList.shift();
		} else {
			this._theftReturn = null;
			this.loopTimer.removeEventListener(TimerEvent.TIMER, this.onAllStealTimer);
			this.stealComplete();
		}
		if (!As3.truthy(itemData)) {
			return;
		}
		if (!As3.truthy(this._theftReturn)) {
			return;
		}
		if (As3.floatOf(As3.arrayIndex(itemData, "0")) <= 0) {
			Command.getInstance().mainCommand.floatWindow(As3.arrayIndex(itemData, "1"), "hunter");
			this.addMoney({"money": As3.arrayIndex(itemData, "0")});
			try {
				if (Reflect.field(this._theftReturn, "type") != -1) {
					this.productData.addCando(Std.string(Reflect.field(this._theftReturn, "type")), 2);
				} else {
					// 原文 `for(i in this.productData.products)`：as3 Object 的
					// for-in 键枚举——products 是动态键存储，Reflect.fields 通道
					for (i in Reflect.fields(this.productData.products)) {
						this.productData.addCando(i, 2);
					}
				}
			} catch (e:Dynamic) {
				return;
			}
		} else if (As3.truthy(itemData.length > 0) && As3.truthy(As3.hasProp(As3.arrayIndex(itemData, "0"), "eNum"))
			&& As3.floatOf(Reflect.field(As3.arrayIndex(itemData, "0"), "eNum")) > 0) {
			gift = {};
			Reflect.setField(gift, "direction", "恭喜您获得：<font color = '#ff0000'>1张"
				+ GetCropID.idToCardName(As3.stringField(As3.arrayIndex(itemData, "0"), "eParam")) + "</font>！");
			Reflect.setField(gift, "item", As3.arrayIndex(itemData, "0"));
			Reflect.setField(gift, "tipsText", "小贴士：请在牧场“仓库—材料”中查看活动卡片，活动期间卡片可用于兑换礼包，或在加工坊进行加工。");
			giftWindow = new REGiftWindow();
			giftWindow.giftData = gift;
			WControl.open(giftWindow);
			this.mainData.reloadUserMaterial = true;
		} else {
			data = {
				"cId": As3.arrayIndex(itemData, "0"),
				"harvestnum": As3.arrayIndex(itemData, "1")
			};
			// E4X `INI...animals.animal.(@id == itemData[0])[0]`
			itemConf = animalEl(As3.arrayIndex(itemData, "0"));
			if (As3.truthy(attrStr(itemConf == null ? null : itemConf.get("iscoinexp"))) && As3.floatOf(itemConf.get("iscoinexp")) > 0) {
				if (As3.floatOf(itemConf.get("iscoinexp")) == 1) {
					this.addExp({"addExp": As3.floatOf(As3.arrayIndex(itemData, "1")) * As3.floatOf(As3.arrayIndex(itemData, "2"))});
					str = "共收获经验宝宝产出的 "
						+ Std.string(As3.floatOf(As3.arrayIndex(itemData, "1")) * As3.floatOf(As3.arrayIndex(itemData, "2")))
						+ " 经验\n直接加到您的经验数里了！";
				} else if (As3.floatOf(itemConf.get("iscoinexp")) == 2) {
					this.addMoney({"money": As3.floatOf(As3.arrayIndex(itemData, "1")) * As3.floatOf(As3.arrayIndex(itemData, "2"))});
					str = "共收获金币宝宝产出的 "
						+ Std.string(As3.floatOf(As3.arrayIndex(itemData, "1")) * As3.floatOf(As3.arrayIndex(itemData, "2")))
						+ " 金币\n直接加到您的金币数里了！";
				}
				Command.getInstance().mainCommand.floatWindow(str);
			}
			try {
				this.farmData.harvestData = data;
				this.productData.addCando(Std.string(Reflect.field(data, "cId")), 2);
				this.productData.addProduct(Std.string(Reflect.field(data, "cId")), As3.floatOf(Reflect.field(data, "harvestnum")) * -1);
			} catch (e:Dynamic) {}
		}
	}

	// FarmCommand.as:378-414
	private function appendActivityItems(param1:Array<Dynamic>, param2:Array<Dynamic>):Array<Dynamic> {
		var _loc3_:Dynamic = null;
		var _loc4_:Dynamic = null;
		var _loc5_:Int = 0;
		var _loc6_:Bool = false;
		var _loc9_:Int = 0;
		var _loc7_:Array<Dynamic> = [];
		var _loc8_:Int = 0;
		while (_loc8_ < param2.length) {
			_loc4_ = param2[_loc8_];
			_loc6_ = false;
			_loc9_ = 0;
			while (_loc9_ < param1.length) {
				_loc3_ = param1[_loc9_];
				if (Reflect.field(_loc3_, "typeP") == Reflect.field(_loc4_, "typeP") && Reflect.field(_loc3_, "cId") == Reflect.field(_loc4_, "cId")) {
					// 原文 `_loc3_.amount = _loc4_.amount`——动态属性写，
					// Reflect 通道（as3 是 ASObject 动态属性面）
					Reflect.setField(_loc3_, "amount", Reflect.field(_loc4_, "amount"));
					_loc6_ = true;
					break;
				}
				_loc9_++;
			}
			if (!_loc6_) {
				_loc7_.push(_loc4_);
			}
			_loc8_++;
		}
		if (_loc7_.length > 0) {
			return param1.concat(_loc7_);
		}
		return param1;
	}

	// FarmCommand.as:416-447
	private function updateDenShedSuccess(param1:ResearchEvent):Void {
		var _loc2_:Dynamic = param1.data;
		if (this.checkErrorReturn(_loc2_)) {
			ViewControl.getInstance().dispatchEvent(new Event("removeAni"));
			return;
		}
		if (!As3.hasProp(_loc2_, "qd")) {
			this.addMoney(_loc2_);
		}
		Command.getInstance().mainCommand.setItems(_loc2_);
		if (As3.hasProp(_loc2_, "3")) {
			ResearchModel.gi().DenShedLevel = {
				"den": Reflect.field(As3.arrayIndex(_loc2_, "2"), "lv"),
				"shed": Reflect.field(As3.arrayIndex(_loc2_, "3"), "lv")
			};
		} else {
			ResearchModel.gi().DenShedLevel = {
				"den": Reflect.field(As3.arrayIndex(_loc2_, "2"), "lv"),
				"shed": 0
			};
		}
		if (ResearchModel.gi().isOpenFirstUpdateTip()) {
			ViewControl.getInstance().dispatchEvent(new Event("openFirstUpdateTip"));
		}
	}

	// FarmCommand.as:449-476
	private function flyFn(param1:Dynamic):Void {
		var _loc4_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc4_ = Reflect.field(param1, "errorType");
			if (_loc4_ == "-2005") {
				FarmData.maxFly = true;
				FarmData.leftFly = 0;
				FarmData.maxErrInfo = Reflect.field(param1, "errorContent");
			}
		}
		if (this.checkErrorReturn2(param1, "fly")) {
			EventRecorder.recordErrorEvent("160936", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160936", 0);
		var _loc2_:Dynamic = MData.getInstance().farmData.flyData;
		Reflect.setField(_loc2_, "num", Reflect.field(param1, "total"));
		// 原文 `_loc2_["mynum"] += param1["num"]`——动态累加写
		Reflect.setField(_loc2_, "mynum", As3.floatOf(Reflect.field(_loc2_, "mynum")) + As3.floatOf(Reflect.field(param1, "num")));
		var _loc3_:Float = Math.floor(As3.floatOf(Reflect.field(_loc2_, "num")) / 2);
		Reflect.setField(_loc2_, "flyNum1", _loc3_);
		Reflect.setField(_loc2_, "flyNum2", As3.floatOf(Reflect.field(_loc2_, "num")) - _loc3_);
		FarmData.leftFly = Reflect.field(param1, "leftnum");
		this._flyData = _loc2_;
	}

	// FarmCommand.as:478-527
	private function useToolsFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Dynamic = null;
		if (Reflect.field(param1, "ecode") == 0) {
			if (As3.hasProp(param1, "errorContent") && As3.hasProp(param1, "sfeedleft")) {
				if (Reflect.field(param1, "sfeedleft") == 0) {
					FarmData.sFeedTotalError = Reflect.field(param1, "errorContent");
					ViewControl.getInstance().dispatchEvent(new Event("checkanimal"));
				}
			}
			this.mainData = MData.getInstance().mainData;
			_loc2_ = this.mainData.animalData;
			if (As3.hasProp(param1, "serial")) {
				if (this.checkErrorReturn2(param1, "animal", null, Reflect.field(param1, "serial"))) {
					EventRecorder.recordErrorEvent("160937", 0, 14);
					return;
				}
			} else if (this.checkErrorReturn2(param1, "animal", null, this._feedAnimalIndex)) {
				EventRecorder.recordErrorEvent("160937", 0, 14);
				return;
			}
			if (As3.hasProp(param1, "animal")) {
				As3.arrPut(_loc2_, As3.intOf(Reflect.field(Reflect.field(param1, "animal"), "serial")), Reflect.field(param1, "animal"));
				this.mainData.nextStatusAnimal = Reflect.field(param1, "animal");
			}
			EventRecorder.recordSueecssEvent("160937", 0);
			FarmData.feedAnimalSerial = Reflect.field(param1, "serial");
			ViewControl.getInstance().dispatchEvent(new Event("sFeed"));
			_loc3_ = this.getSeed(Reflect.field(Reflect.field(param1, "post_data"), "tid"), "4");
			Reflect.setField(_loc3_, "amount", As3.floatOf(Reflect.field(_loc3_, "amount")) - 1);
			if (As3.floatOf(Reflect.field(_loc3_, "amount")) <= 0) {
				Cursor.setCursor("CursorArrow");
				this.farmData.reloadUserSeed = true;
			}
		} else {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
		}
	}

	// FarmCommand.as:529-533
	private function addFoodDelay(param1:Float):Void {
		Reflect.setField(this.mainData.host, "animalFood", param1);
		this.farmData.animalFood = As3.intOf(param1);
	}

	// FarmCommand.as:535-557
	public function addFood(param1:Int, param2:Float = 0):Void {
		var _loc5_:Dynamic = null;
		var _loc3_:String = this.mainData.currentUserId;
		var _loc4_:String = Reflect.field(this.mainData.host, "userName");
		if (this.mainData.me) {
			_loc5_ = {
				"foodnum": param1,
				"type": param2
			};
		} else {
			_loc5_ = {
				"foodnum": param1,
				"uId": _loc3_,
				"nick": _loc4_,
				"type": param2
			};
		}
		this.fr.postRequest("cgi_feed_food", _loc5_, this.foodFn);
	}

	// FarmCommand.as:559-563
	private function stealComplete(param1:TimerEvent = null):Void {
		ViewControl.getInstance().dispatchEvent(new Event("check_do"));
		Command.getInstance().mainCommand.checkStatus();
	}

	// FarmCommand.as:565-571
	private function reclaimFn(param1:Dynamic):Void {
		var _loc2_:ResearchEvent = new ResearchEvent(ResearchEvent.UPDATEDENSHED_SUCESS);
		_loc2_.data = param1;
		ResearchModel.gi().dispatchEvent(_loc2_);
		EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_SUCCESS_BUYBYGOLD, 0, null, 10);
	}

	// FarmCommand.as:573-598
	private function theftFn(param1:Dynamic):Void {
		var _loc2_:String = Reflect.field(param1, "errorType");
		if (As3.truthy(_loc2_) && (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut" || Reflect.field(param1, "errorType") == "system")) {
			RequestManager.getInstance().addAction(RequestManager.STEAL);
		}
		if (this.checkErrorReturn2(param1, "product", EventRecorder.MC_STEAL_PRODUCT)) {
			return;
		}
		this._theftReturn = Reflect.field(param1, "post_data");
		EventRecorder.recordSueecssEvent(EventRecorder.MC_STEAL_PRODUCT, As3.getTimer() - this.requestStartTime);
		RequestManager.getInstance().resetAction(RequestManager.STEAL);
		// 原文 `this.harvestList = param1 as Array`：as 算子在 js/flash 两侧
		// 语义同（数组直通、非数组 null），强转通道照抄
		this.harvestList = cast param1;
		this.onAllStealTimer();
		if (!As3.truthy(this.loopTimer)) {
			this.loopTimer = new Timer(this.looptime);
		}
		this.loopTimer.addEventListener(TimerEvent.TIMER, this.onAllStealTimer);
		this.loopTimer.reset();
		this.loopTimer.start();
		this.mainData.reloadUserCrop = true;
		Command.getInstance().mainCommand.taskComp("touqie");
	}

	// FarmCommand.as:600-627
	private function checkErrorReturn(param1:Dynamic, param2:String = null):Bool {
		var _loc3_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc3_ = Reflect.field(param1, "errorType");
			if (_loc3_ == "validateCode") {
				return true;
			}
			if (_loc3_ == "IOError" || _loc3_ == "httpStatus" || _loc3_ == "timeOut") {
				if (As3.truthy(param2)) {
					EventRecorder.recordErrorEvent(param2, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
				}
				this.alertWindow("error", "请求超时，稍后再试");
				return true;
			}
			if (_loc3_ != "session" && As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
				return true;
			}
			return true;
		}
		return false;
	}

	// FarmCommand.as:629-638
	private function currentUserChange(param1:Event):Void {
		As3.clearTimeout(As3.int32(this.addFoodTimeoutId));
		if (As3.truthy(this.loopTimer)) {
			this.loopTimer.removeEventListener(TimerEvent.TIMER, this.onAllStealTimer);
			this.loopTimer.removeEventListener(TimerEvent.TIMER, this.onAllShouHuoTimer);
			this.loopTimer.stop();
		}
	}

	// FarmCommand.as:640-650
	public function killFly(param1:Float, param2:Float = 1):Void {
		this.requestStartTime = As3.getTimer();
		var _loc3_:Dynamic = {
			"uId": this.mainData.currentUserId,
			"num": param2,
			"type": 1,
			"pos": param1
		};
		this.fr.postRequest("cgi_help_pasture", _loc3_, this.killFn);
	}

	// FarmCommand.as:652-659
	private function addMoney(param1:Dynamic):Void {
		if (As3.hasProp(param1, "money") && Reflect.field(param1, "money") != 0) {
			// 原文 `Number(host["money"]) + int(param1["money"])`——动态键
			// 的读算写：Reflect 通道（ToolCommand.addMoney 同款先例）
			Reflect.setField(this.mainData.host, "money",
				As3.floatOf(Reflect.field(this.mainData.host, "money")) + As3.intOf(Reflect.field(param1, "money")));
			this.mainData.addMoney = As3.intOf(Reflect.field(param1, "money"));
		}
	}

	// FarmCommand.as:661-705
	public function ShengChan(param1:Int):Void {
		var _loc3_:String = null;
		var _loc4_:String = null;
		var _loc5_:Dynamic = null;
		var _loc2_:Dynamic = this.mainData.animalData[param1];
		if (Reflect.field(_loc2_, "status") != FarmData.ANIMAL_DAICHAN) {
			if (this.mainData.me) {
				this.farmData.farmOperate = {
					"text": "不是生产期或收获期，不能操作罐头可加速生长",
					"type": "animal",
					"serial": param1
				};
			} else {
				this.farmData.farmOperate = {
					"text": "不是生产期,不能操作",
					"type": "animal",
					"serial": param1
				};
			}
		} else {
			_loc3_ = this.mainData.currentUserId;
			_loc4_ = Reflect.field(this.mainData.host, "userName");
			if (this.mainData.me) {
				_loc5_ = {"serial": Reflect.field(_loc2_, "serial")};
			} else {
				_loc5_ = {
					"serial": Reflect.field(_loc2_, "serial"),
					"uId": _loc3_,
					"nick": _loc4_
				};
			}
			this.requestStartTime = As3.getTimer();
			this.fr.postRequest("cgi_post_product", _loc5_, this.shengchanFn);
		}
	}

	// FarmCommand.as:707-718
	public function addExp(param1:Dynamic):Void {
		if (As3.hasProp(param1, "addExp") && Reflect.field(param1, "addExp") != 0) {
			if (As3.floatOf(Reflect.field(param1, "addExp")) <= 0) {
				return;
			}
			Reflect.setField(this.mainData.host, "exp",
				As3.intOf(Reflect.field(this.mainData.host, "exp")) + As3.intOf(Reflect.field(param1, "addExp")));
			this.mainData.addExp = As3.intOf(Reflect.field(param1, "addExp"));
		}
	}

	// FarmCommand.as:720-737
	public function getActivityItems():Void {
		var _loc1_:String = null;
		var _loc2_:Dynamic = null;
		if (As3.truthy(this.farmData.activityItems) && !this.farmData.reloadActivityItems) {
			// 原文 `this.farmData.activityItems = this.farmData.activityItems`
			// ——自赋值触发 setter（派发刷新），照抄
			this.farmData.activityItems = this.farmData.activityItems;
		} else if (!this.farmData.activityItemsLoading) {
			_loc1_ = "";
			_loc1_ = "get_userprop";
			_loc2_ = {"appid": 358};
			FRequest.getInstance().postRequest2(_loc1_, _loc2_, this.onActivityItems);
			this.farmData.activityItemsLoading = true;
			this.farmData.reloadActivityItems = true;
		}
	}

	// FarmCommand.as:739-820
	private function foodFn(param1:Dynamic):Void {
		if (this.checkErrorReturn(param1)) {
			EventRecorder.recordErrorEvent("160935", 0, 14);
			return;
		}
		EventRecorder.recordSueecssEvent("160935", 0);
		var _loc2_:Bool = false;
		if (this.mainData.me) {
			_loc2_ = Command.getInstance().mainCommand.taskComp("mucao1");
		} else {
			_loc2_ = Command.getInstance().mainCommand.taskComp("mucao2");
		}
		ViewControl.getInstance().dispatchEvent(new Event("addFoodOk"));
		if (!_loc2_) {
			if (As3.hasProp(param1, "direction") && Reflect.field(param1, "type") != 1) {
				this.farmData.farmOperate = {
					"text": Reflect.field(param1, "direction"),
					"type": "food"
				};
			}
			if (As3.hasProp(param1, "alert") || Reflect.field(param1, "type") == 1) {
				// 原文 `param1["alert"] || param1["direction"]`——动态真值
				// 短路取值
				Command.getInstance().mainCommand.floatWindow(As3.or(Reflect.field(param1, "alert"), Reflect.field(param1, "direction")));
			}
		}
		if (Reflect.field(param1, "type") == 1) {
			// 原文 `param1.total`（点语法——AS3 Object 点下标同语义）：total/
			// money/animal 三件点读照抄点读（Dynamic 成员的裸属性读在应答
			// 对象上直译——应答是 ASObject，Dynamic 通道两侧同语义）
			Reflect.setField(this.mainData.host, "animalFood", Reflect.field(param1, "total"));
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			this.addMoney(param1);
			if (this.mainData.me) {
				this.addFoodTimeoutId = As3.setTimeout(closureAddFoodDelay(param1), 3000);
				this.mainData.animalData = Reflect.field(param1, "animal");
			}
		}
		if (Reflect.field(param1, "type") == 0) {
			if (Reflect.field(param1, "addExp") == -1) {
				if (!FarmData.totalExp && !this.mainData.me) {
					this.farmData.farmOperate = {
						"text": "每天帮忙最多增加300点经验，您已加满",
						"type": "food"
					};
					FarmData.totalExp = true;
				}
			}
			// 原文 `this.farmData.animalPackFood.amount -= param1.added`——
			// 动态嵌套减量写：Reflect 通道
			var pack:Dynamic = this.farmData.animalPackFood;
			Reflect.setField(pack, "amount", As3.floatOf(Reflect.field(pack, "amount")) - As3.floatOf(Reflect.field(param1, "added")));
			this.farmData.reloadUserSeed = true;
			this.mainData.animalData = Reflect.field(param1, "animal");
			this.addExp(param1);
			this.addFoodTimeoutId = As3.setTimeout(closureAddFoodDelay(param1), 3000);
		}
		if (Reflect.field(param1, "type") == 2) {
			if (Reflect.field(param1, "addExp") == -1) {
				if (!FarmData.totalExp && !this.mainData.me) {
					this.farmData.farmOperate = {
						"text": "每天帮忙最多增加300点经验，您已加满",
						"type": "food"
					};
					FarmData.totalExp = true;
				}
			}
			Reflect.setField(param1, "money", -As3.floatOf(Reflect.field(param1, "money")));
			this.mainData.animalData = Reflect.field(param1, "animal");
			this.addExp(param1);
			this.addMoney(param1);
			this.addFoodTimeoutId = As3.setTimeout(closureAddFoodDelay(param1), 3000);
		}
	}

	// foodFn 的 setTimeout 闭包件：Haxe 的 As3.setTimeout(f, ms) 只接零参
	// 函数（原版 setTimeout 的可变参数经闭包捕获 param1.total 复刻——
	// addFoodDelay(param1.total) 的固定延迟调用，三处同形）
	private function closureAddFoodDelay(param1:Dynamic):Void->Void {
		var total:Dynamic = Reflect.field(param1, "total");
		var self:FarmCommand = this;
		return function():Void {
			self.addFoodDelay(As3.floatOf(total));
		};
	}

	// FarmCommand.as:822-881
	private function getUserSeedFn(param1:Dynamic):Void {
		var _loc3_:String = null;
		var _loc5_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc5_ = Reflect.field(param1, "errorType");
			if (_loc5_ == "IOError" || _loc5_ == "httpStatus" || _loc5_ == "timeOut") {
				this.farmData.userSeedErr = "请求超时，请重试。";
			}
			EventRecorder.recordErrorEvent(EventRecorder.MC_REPERTORY_PCAKAGE, As3.getTimer() - this.requestStartTime, EventRecorder.FAULT_ERROR);
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_REPERTORY_PCAKAGE, As3.getTimer() - this.requestStartTime);
		var _loc2_:Array<Dynamic> = new Array<Dynamic>();
		// 原文 param1 按数组用（.length/[i]）——Dynamic 接收者数字下标
		// 在静态目标上落对象键查找会崩（eval 实测对象 "1" 键与数组 [1]
		// 走同一下标通道、但 Array 才有 length 语义）：cast 显式数组化
		var list:Array<Dynamic> = cast param1;
		var _loc4_:Int = 0;
		while (_loc4_ < list.length) {
			if (As3.floatOf(Reflect.field(list[_loc4_], "amount")) > 0) {
				_loc3_ = Std.string(Reflect.field(list[_loc4_], "tId"));
				if (_loc3_.length == 4) {
					if (_loc3_.indexOf("11") == 0) {
						_loc3_ = "16" + _loc3_.substr(2, 2);
					} else if (_loc3_.indexOf("10") == 0) {
						_loc3_ = "15" + _loc3_.substr(2, 2);
					}
				} else if (_loc3_ == "40") {
					_loc3_ = "20000";
				}
				Reflect.setField(list[_loc4_], "sortIndex", As3.parseInt(_loc3_));
				_loc2_.push(list[_loc4_]);
			}
			// 原文 `param1[_loc4_]["tId"] == "40"`：tId 应答侧数值/串两形
			// （fixture 实测 "40" 串，type 4 数值）——eqString 数值松等通道
			if (As3.eqString(Reflect.field(list[_loc4_], "tId"), "40") && Reflect.field(list[_loc4_], "type") == 4) {
				this.farmData.animalPackFood = list[_loc4_];
			}
			_loc4_++;
		}
		// 原文 `_loc2_.sortOn("sortIndex", Array.NUMERIC | Array.DESCENDING)`
		As3.sortOnNumericDesc(_loc2_, "sortIndex");
		if (As3.truthy(this.farmData.activityItems) && !this.farmData.reloadActivityItems) {
			this.farmData.userSeed = this.appendActivityItems(_loc2_, this.farmData.activityItems);
		} else {
			this.farmData.userSeed = _loc2_;
			this.getActivityItems();
		}
		this.mainData.userCub = _loc2_;
		this.farmData.userSeedLoading = false;
		this.farmData.reloadUserSeed = false;
	}

	// FarmCommand.as:883-927
	private function killFn(param1:Dynamic):Void {
		if (As3.hasProp(param1, "ecode")) {
			if (Reflect.field(param1, "ecode") != 0) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"), "Exclamation");
				this._recallTime = this._recallTime + 1;
				if (this._recallTime < 3) {
					ViewControl.getInstance().dispatchEvent(new Event("killFlyError"));
				}
				return;
			}
			this._recallTime = 0;
		}
		if (this.checkErrorReturn2(param1, "fly", EventRecorder.MC_CLEAR_FLY)) {
			if (Reflect.field(param1, "errorContent") == "您下手太慢，蚊子已经被拍了") {
				this.farmData.killFly(1, 4);
				this.farmData.killFly(2, 4);
				Command.getInstance().mainCommand.checkStatus();
				return;
			}
			ViewControl.getInstance().dispatchEvent(new Event("killInsectError"));
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_CLEAR_FLY, As3.getTimer() - this.requestStartTime);
		this.farmData.killFly(Reflect.field(param1, "pos"), Reflect.field(param1, "num"));
		this.farmData.insectExp = param1;
		this.addExp(param1);
		Command.getInstance().mainCommand.checkStatus();
		if (Reflect.field(param1, "addExp") == 0) {
			if (!FarmData.totalExp) {
				this.farmData.farmOperate = {
					"text": "每天帮忙最多增加300点经验，您已加满",
					"type": "fly"
				};
				FarmData.totalExp = true;
			}
		}
	}

	// FarmCommand.as:929-943
	private function reset():Void {
		if (this.harvestList.length > 0) {
			this.harvestList.shift();
		}
		if (this.harvestList.length == 0) {
			if (As3.truthy(this.loopTimer)) {
				this.loopTimer.removeEventListener(TimerEvent.TIMER, this.onAllShouHuoTimer);
			}
			this._playShouHuoAnimation = false;
		}
	}

	// FarmCommand.as:945-963
	public function getUserSeed(param1:Bool = false):Void {
		var _loc2_:Bool = this.farmData.reloadUserSeed;
		if (MData.getInstance().farmData.userSeed == null || param1 || _loc2_) {
			this.requestStartTime = As3.getTimer();
			this.fr.postRequest2("cgi_get_package", null, this.getUserSeedFn);
			this.farmData.userSeedLoading = true;
		} else if (As3.truthy(this.farmData.activityItems) && !this.farmData.reloadActivityItems) {
			this.farmData.userSeed = this.appendActivityItems(MData.getInstance().farmData.userSeed, this.farmData.activityItems);
		} else {
			this.farmData.userSeed = MData.getInstance().farmData.userSeed;
			this.getActivityItems();
		}
	}

	// FarmCommand.as:965-975
	public function clearBB(param1:Float, param2:Float = 1):Void {
		this.requestStartTime = As3.getTimer();
		var _loc3_:Dynamic = {
			"uId": this.mainData.currentUserId,
			"num": param2,
			"type": 2,
			"pos": param1
		};
		this.fr.postRequest("cgi_help_pasture", _loc3_, this.clearBBFn);
	}

	// FarmCommand.as:977-1015
	private function onActivityItems(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Dynamic = null;
		var _loc4_:Int = 0;
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160939", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160939", 0);
		this.farmData.activityItemsLoading = false;
		var props:Array<Dynamic> = cast Reflect.field(param1, "user_props");
		if (Reflect.field(param1, "ret") == 0 && props != null && props.length > 0) {
			_loc2_ = new Array<Dynamic>();
			_loc4_ = 0;
			while (_loc4_ < props.length) {
				_loc3_ = props[_loc4_];
				if (As3.floatOf(Reflect.field(_loc3_, "count")) > 0) {
					// 原文 `_loc3_.cId = ...` 点写连发——动态属性写 Reflect 通道
					Reflect.setField(_loc3_, "cId", Reflect.field(_loc3_, "propid"));
					Reflect.setField(_loc3_, "amount", Reflect.field(_loc3_, "count"));
					Reflect.setField(_loc3_, "typeP", 1);
					Reflect.setField(_loc3_, "type", -1);
					Reflect.setField(_loc3_, "lock", 1);
					Reflect.setField(_loc3_, "tName", "任务卡");
					Reflect.setField(_loc3_, "tDesc", "使用后可完成“任务”活动中当阶段任务");
					_loc2_.push(_loc3_);
				}
				_loc4_++;
			}
			if (As3.truthy(this.farmData.userSeed)) {
				this.farmData.userSeed = this.appendActivityItems(MData.getInstance().farmData.userSeed, _loc2_);
			}
			this.farmData.activityItems = _loc2_;
			this.farmData.reloadActivityItems = false;
		}
	}

	// FarmCommand.as:1017-1089
	public function Theft(param1:Int, param2:Bool = false):Void {
		var nick:String;
		var uId:String;
		var postValue:Dynamic;
		var animals:Array<Dynamic> = null;
		var j:Int = 0;
		var productData:ProductData = null;
		var is403:String = null;
		var value:Int = param1;
		var all:Bool = param2;
		if (!all) {
			this.mainData = MData.getInstance().mainData;
			animals = this.mainData.animalData;
			j = 0;
			while (j < animals.length) {
				if (As3.truthy(animals[j]) && As3.truthy(Reflect.field(animals[j], "status") == FarmData.ANIMAL_SHENGCHAN)
					&& Reflect.field(animals[j], "cId") == value) {
					this.farmData.farmOperate = {
						"text": "动物生产中，请稍后收获！",
						"type": "product"
					};
					return;
				}
				j++;
			}
			productData = MData.getInstance().productData;
			// 原文 `productData.products[value]`：products 是字符串键对象
			// （ProductData 类头）——value Int 键在 AS3 下对象查找隐式串化，
			// Reflect.field 通道（Std.string 串化语义同）
			if (Reflect.field(Reflect.field(productData.products, Std.string(value)), "cando") == 2) {
				this.farmData.farmOperate = {
					"text": "做人要厚道，你已经收取过了",
					"type": "product"
				};
				return;
			}
			if (Reflect.field(Reflect.field(productData.products, Std.string(value)), "cando") == 1) {
				this.farmData.farmOperate = {
					"text": "手下留情，给主人留一点吧",
					"type": "product"
				};
				return;
			}
		} else {
			value = -1;
		}
		try {
			is403 = FeartureManager.stealMod();
			if (As3.truthy(is403)) {
				this.alertWindow("tip", is403);
				return;
			}
		} catch (e:Dynamic) {}
		uId = this.mainData.currentUserId;
		nick = Reflect.field(this.mainData.host, "userName");
		postValue = {
			"version": 1,
			"uId": uId,
			"type": value,
			"nick": nick
		};
		this.fr.postRequest("cgi_steal_product", postValue, this.theftFn, RequestManager.STEAL);
		this.requestStartTime = As3.getTimer();
	}

	// FarmCommand.as:1091-1099
	private function op(param1:Dynamic):Void {
		this.farmData.farmOperate = {
			"text": "",
			"type": "clock",
			"serial": Reflect.field(Reflect.field(param1, "animal"), "serial"),
			"t": Reflect.field(Reflect.field(param1, "animal"), "growTimeNext")
		};
	}

	// FarmCommand.as:1101-1151
	private function shengchanFn(param1:Dynamic):Void {
		var _loc2_:String = null;
		var _loc3_:Animal = null;
		var _loc4_:Array<Dynamic> = null;
		if (!As3.hasProp(param1, "animal") && this.checkErrorReturn(param1, EventRecorder.MC_POST_PRODUCT)) {
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_POST_PRODUCT, As3.getTimer() - this.requestStartTime);
		if (As3.hasProp(param1, "errorType") && As3.hasProp(param1, "animal")) {
			_loc2_ = Reflect.field(param1, "errorType");
			if (As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.farmData.farmOperate = {
					"text": Reflect.field(param1, "errorContent"),
					"type": "animal",
					"serial": Reflect.field(Reflect.field(param1, "animal"), "serial")
				};
			}
			// 原文 `LocalData.shengShanAnimal as Animal`——shengShanAnimal
			// 是 Sprite 静态位，as 转型原语义（不匹配则 null，原文无判空、
			// 生产上恒挂载——null 进 _loc3_ 后续访问原样抛，照抄）
			_loc3_ = cast(LocalData.shengShanAnimal, Animal);
			if (_loc3_.waitingShengChan) {
				_loc3_.mov();
			}
			if (As3.truthy(Reflect.field(param1, "animal"))) {
				this.mainData = MData.getInstance().mainData;
				_loc4_ = this.mainData.animalData;
				As3.arrPut(_loc4_, As3.intOf(Reflect.field(param1, "serial")), Reflect.field(param1, "animal"));
				this.mainData.nextStatusAnimal = Reflect.field(param1, "animal");
			}
		}
		if (!As3.hasProp(param1, "errorType")) {
			var self:FarmCommand = this;
			As3.setTimeout(function():Void {
				self.op(param1);
			}, 500);
		}
		this.mainData.animalShengChanData = Reflect.field(param1, "animal");
		this.addExp(param1);
		if (this.mainData.me) {
			Command.getInstance().mainCommand.taskComp("shengchan1");
		} else {
			Command.getInstance().mainCommand.taskComp("shengchan2");
		}
		Command.getInstance().mainCommand.checkStatus();
		AnimalManager.getInstance().checkDo();
	}

	// FarmCommand.as:1153-1230
	public function ShouHuo(param1:Int, param2:Int, param3:Bool = false):Void {
		var _loc5_:Dynamic = null;
		var _loc6_:Array<Dynamic> = null;
		var _loc7_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:Bool = false;
		var _loc4_:Int = 0;
		if (param2 == 1) {
			if (!param3) {
				this.mainData = MData.getInstance().mainData;
				_loc6_ = this.mainData.animalData;
				_loc4_ = 0;
				while (_loc4_ < _loc6_.length) {
					if (As3.truthy(_loc6_[_loc4_]) && As3.truthy(Reflect.field(_loc6_[_loc4_], "status") == FarmData.ANIMAL_SHENGCHAN)
						&& Reflect.field(_loc6_[_loc4_], "cId") == param1) {
						this.farmData.farmOperate = {
							"text": "动物生产中，请稍后收获！",
							"type": "product"
						};
						return;
					}
					_loc4_++;
				}
			} else {
				param1 = -1;
			}
			this.requestStartTime = As3.getTimer();
			_loc5_ = {
				"version": 1,
				"type": param1,
				"harvesttype": param2
			};
			this.fr.postRequest("cgi_harvest_product", _loc5_, this.shouhuoAllFn);
		}
		if (param2 == 2) {
			this.requestStartTime = As3.getTimer();
			_loc7_ = _loc8_ = As3.intOf(Reflect.field(this.mainData.animalData[param1], "serial"));
			if (param3) {
				_loc9_ = false;
				_loc6_ = this.mainData.animalData;
				_loc4_ = 0;
				while (_loc4_ < _loc6_.length) {
					if (As3.truthy(_loc6_[_loc4_]) && Reflect.field(_loc6_[_loc4_], "status") == FarmData.ANIMAL_SHOUHUO) {
						_loc9_ = true;
						break;
					}
					_loc4_++;
				}
				if (!_loc9_) {
					this.farmData.farmOperate = {
						"text": "当前没有可以收获的动物哦！",
						"type": "animal",
						"serial": _loc7_
					};
					return;
				}
				_loc8_ = -1;
			}
			_loc5_ = {
				"version": 1,
				"serial": _loc8_,
				"harvesttype": param2,
				"serialIndex": _loc7_
			};
			this.fr.postRequest("cgi_harvest_product", _loc5_, this.shouhuoAllFn);
		}
	}

	// FarmCommand.as:1232-1297
	private function shouhuoAllFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		// 原文 `param1 is Array ? Boolean(1) : (hasOwnProperty("ecode") ?
		// ecode == 0 : Boolean(0))`——数组直通判真 / 对象 ecode==0 判真
		var ok:Bool = Std.isOfType(param1, Array) ? true : (As3.hasProp(param1, "ecode") ? Reflect.field(param1, "ecode") == 0 : false);
		if (ok) {
			var postData:Dynamic = As3.arrayIndex(param1, "post_data");
			if (Reflect.field(postData, "harvesttype") == 2) {
				if (this.checkErrorReturn2(param1, "animal", null, Reflect.field(postData, "serialIndex"))) {
					return;
				}
			} else if (Reflect.field(postData, "harvesttype") == 1) {
				if (this.checkErrorReturn2(param1, "product", EventRecorder.MC_HARVEST_PRODUCT)) {
					return;
				}
			} else if (this.checkErrorReturn(param1)) {
				return;
			}
			this.isShouhuo = true;
			if (Reflect.field(postData, "harvesttype") == 1) {
				EventRecorder.recordSueecssEvent(EventRecorder.MC_HARVEST_PRODUCT, As3.getTimer() - this.requestStartTime);
			}
			// 原文 `param1[1].concat(param1[2])`——数字键数组读（应答数组）
			var a1:Array<Dynamic> = cast As3.arrayIndex(param1, "1");
			var a2:Array<Dynamic> = cast As3.arrayIndex(param1, "2");
			_loc2_ = a1.concat(a2);
			if (As3.truthy(this.harvestList)) {
				this.harvestList = _loc2_.concat(this.harvestList);
			} else {
				this.harvestList = _loc2_;
			}
			if (As3.truthy(this.harvestList) && this.harvestList.length > 0) {
				this._playShouHuoAnimation = true;
			}
			this.onAllShouHuoTimer();
			if (!As3.truthy(this.loopTimer)) {
				this.loopTimer = new Timer(this.looptime);
			}
			this.loopTimer.addEventListener(TimerEvent.TIMER, this.onAllShouHuoTimer);
			this.loopTimer.start();
			Reflect.setField(param1, "addExp", As3.arrayIndex(param1, "0"));
			this.addExp(param1);
			this.mainData.reloadUserCrop = true;
			AnimalManager.getInstance().checkDo();
		} else if (As3.hasProp(param1, "direction")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
		} else if (As3.hasProp(param1, "errorContent")) {
			Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "errorContent"));
		} else {
			Command.getInstance().mainCommand.floatWindow("操作失败。");
		}
	}

	// FarmCommand.as:1299-1306
	private function updateFly(param1:Event):Void {
		if (As3.truthy(this._flyData)) {
			this.farmData.flyData = this._flyData;
			this._flyData = null;
		}
	}

	// FarmCommand.as:1308-1321
	private function alertWindow(param1:String, param2:String):Void {
		var _loc3_:WindowEvent = null;
		if (StringUtil.trim(param2) != "") {
			_loc3_ = new WindowEvent(WindowEvent.OPEN);
			_loc3_.windowName = "AlertWindow";
			_loc3_.windowArgument = {
				"type": param1,
				"text": param2
			};
			ViewControl.getInstance().dispatchEvent(_loc3_);
		}
	}

	// FarmCommand.as:1323-1335
	private function getSeed(param1:Float, param2:String):Dynamic {
		var _loc3_:Int = 0;
		var seeds:Array<Dynamic> = this.farmData.userSeed;
		while (_loc3_ < seeds.length) {
			// 原文 `userSeed[_loc3_]["tId"] == param1`（tId 串/数两形，param1
			// Number）与 `["type"] == param2`（type 串/数两形）——eqString
			// 两侧数值/串松等通道
			if (As3.floatOf(Reflect.field(seeds[_loc3_], "tId")) == param1 && As3.eqString(Reflect.field(seeds[_loc3_], "type"), param2)) {
				return seeds[_loc3_];
			}
			_loc3_++;
		}
		return {};
	}

	// FarmCommand.as:1337-1409
	private function onAllShouHuoTimer(param1:TimerEvent = null):Void {
		var data:Dynamic = null;
		var itemData:Xml = null;
		var str:String = null;
		var animal1:Float = Math.NaN;
		var animal2:Float = Math.NaN;
		var hasTask:Bool = false;
		var hData:Dynamic = this.harvestList[0];
		if (!As3.truthy(hData)) {
			this.reset();
			return;
		}
		if (Std.isOfType(hData, Array) && (hData:Array<Dynamic>).length > 1) {
			var hArr:Array<Dynamic> = cast hData;
			data = {};
			Reflect.setField(data, "cId", hArr[0]);
			Reflect.setField(data, "harvestnum", hArr[1]);
			this.productData.addCando(Std.string(Reflect.field(data, "cId")), 0);
			this.productData.addProduct(Std.string(Reflect.field(data, "cId")), As3.floatOf(Reflect.field(data, "harvestnum")) * -1, true);
			this.farmData.harvestData = data;
			Command.getInstance().mainCommand.taskComp("shouhuo");
			// E4X `INI...animals.animal.(@id == hData[0])[0]`
			itemData = animalEl(hArr[0]);
			if (As3.truthy(itemData == null ? null : itemData.get("iscoinexp"))) {
				if (As3.floatOf(itemData.get("iscoinexp")) == 1) {
					this.addExp({"addExp": As3.floatOf(hArr[1]) * As3.floatOf(hArr[2])});
					str = "共收获经验宝宝产出的 " + Std.string(As3.floatOf(hArr[1]) * As3.floatOf(hArr[2])) + " 经验\n直接加到您的经验数里了！";
				} else if (As3.floatOf(itemData.get("iscoinexp")) == 2) {
					this.addMoney({"money": As3.floatOf(hArr[1]) * As3.floatOf(hArr[2])});
					str = "共收获金币宝宝产出的 " + Std.string(As3.floatOf(hArr[1]) * As3.floatOf(hArr[2])) + " 金币\n直接加到您的金币数里了！";
				}
				if (As3.truthy(str) && str.length > 0) {
					Command.getInstance().mainCommand.floatWindow(str);
				}
			}
		} else {
			try {
				data = {};
				Reflect.setField(data, "cId", Reflect.field(this.mainData.animalData[As3.intOf(hData)], "cId"));
				Reflect.setField(data, "serial", As3.floatOf(hData));
				animal1 = 0;
				animal2 = 0;
				if (GetCropID.getHouse(Std.string(Reflect.field(data, "cId"))) == "窝") {
					animal1++;
				} else {
					animal2++;
				}
				// 原文 `host["animal1"] -= animal1`——动态键减写 Reflect 通道
				Reflect.setField(this.mainData.host, "animal1", As3.floatOf(Reflect.field(this.mainData.host, "animal1")) - animal1);
				Reflect.setField(this.mainData.host, "animal2", As3.floatOf(Reflect.field(this.mainData.host, "animal2")) - animal2);
				this.mainData.animalShouHuoIndex = As3.intOf(Reflect.field(data, "serial"));
				hasTask = false;
				hasTask = Command.getInstance().mainCommand.taskComp("shourou");
			} catch (e:Dynamic) {}
			ViewControl.getInstance().dispatchEvent(new Event("animal_change"));
		}
		this.reset();
	}

	// FarmCommand.as:1411-1438
	private function clearBBFn(param1:Dynamic):Void {
		if (this.checkErrorReturn2(param1, "bb", EventRecorder.MC_CLEAR_BB)) {
			if (Reflect.field(param1, "errorContent") == "您下手太慢，便便已经被清理了") {
				Reflect.setField(this.farmData.bbData, "num", 0);
				ViewControl.getInstance().dispatchEvent(new Event("clearAllBB"));
				Command.getInstance().mainCommand.checkStatus();
				return;
			}
			ViewControl.getInstance().dispatchEvent(new Event("clearBBError"));
			return;
		}
		EventRecorder.recordSueecssEvent(EventRecorder.MC_CLEAR_BB, As3.getTimer() - this.requestStartTime);
		if (Reflect.field(param1, "repNum") == 0 && !FarmData.totalBB) {
			this.farmData.farmOperate = {
				"text": "每天最多清理100坨便便，您已满，不再入库",
				"type": "bb"
			};
			FarmData.totalBB = true;
		}
		this.farmData.clearBBPos = Reflect.field(param1, "pos");
		// 原文 `--this.farmData.bbData["num"]`——先行自减在 setter 之后
		// （顺序照抄），动态键减量写 Reflect 通道
		Reflect.setField(this.farmData.bbData, "num", As3.floatOf(Reflect.field(this.farmData.bbData, "num")) - 1);
		this.mainData.reloadUserCrop = true;
		Command.getInstance().mainCommand.checkStatus();
	}

	// FarmCommand.as:1440-1461（**原版 bug 照抄**：hasOwnProperty 检查用
	// param1 键，但读写恒字面量 "type" 键——只有 param1=="type" 时计数
	// 才累积；其余 key 每次重置 num=0 恒 true）
	private function requestNum(param1:String, param2:Int):Bool {
		if (!As3.hasProp(this.requestTime, param1)) {
			Reflect.setField(this.requestTime, "type", {
				"num": 0,
				"time": As3.getTimer()
			});
		}
		var bucket:Dynamic = Reflect.field(this.requestTime, "type");
		if (param2 > 0 && As3.floatOf(Reflect.field(bucket, "num")) > 5) {
			if (As3.getTimer() - As3.floatOf(Reflect.field(bucket, "time")) < 10000) {
				Reflect.setField(bucket, "time", As3.getTimer());
				return false;
			}
			Reflect.setField(bucket, "num", 0);
		}
		Reflect.setField(bucket, "num", As3.floatOf(Reflect.field(bucket, "num")) + param2);
		Reflect.setField(bucket, "time", As3.getTimer());
		return true;
	}

	// FarmCommand.as:1463-1466
	public function reclaimPay(param1:Dynamic, param2:Dynamic):Void {
		this.fr.postRequest2("cgi_up_animalhouse", param1, param2);
	}

	// ----------------------------------------------------------------
	// E4X 手译助手（类内私有——GetCropID 同款元件，本类自用件：
	// `INI.getInstance().data.animals.animal.(@id == x)[0]` 查询）
	// ----------------------------------------------------------------

	// INI.data 归一：Xml.parse 产物是 Document 节点，firstElement() 才是
	// 配置根 <main>；Element 直返。不改写注入物本身
	private static function xmlNormalize(x:Dynamic):Xml {
		if (x == null) {
			return null;
		}
		var xml:Xml = cast x;
		if (xml.nodeType == Xml.Document) {
			return xml.firstElement();
		}
		return xml;
	}

	// parent 的第一个名为 name 的元素子件（E4X parent.name 单元素取用；
	// parent null 或缺位 → null）
	private static function childNamed(parent:Xml, name:String):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			return e;
		}
		return null;
	}

	// parent 下名为 name 的元素子件中 attr==value（attrEq 松等）的首个命中
	// （E4X parent.name.(@attr == value)[0]）
	private static function childAttr(parent:Xml, name:String, attr:String, value:Dynamic):Xml {
		if (parent == null) {
			return null;
		}
		for (e in parent.elementsNamed(name)) {
			if (attrEq(e.get(attr), value)) {
				return e;
			}
		}
		return null;
	}

	// animals.animal.(@id == val) 的首个命中（根 → animals → animal）
	private static function animalEl(val:Dynamic):Xml {
		var root:Xml = xmlNormalize(INI.getInstance().data);
		return childAttr(childNamed(root, "animals"), "animal", "id", val);
	}

	// E4X 属性过滤的松等比对：XML 属性恒为字符串——val 为 String 直比；
	// val 为 Number 时 E4X 数值松等（"1001" == 1001 为真，两侧数值化）。
	// 属性缺失（null）时该元素不进命中集
	private static function attrEq(attr:String, val:Dynamic):Bool {
		if (attr == null) {
			return false;
		}
		if (Std.isOfType(val, String)) {
			return attr == val;
		}
		return As3.floatOf(attr) == As3.floatOf(val);
	}

	// E4X XMLList→String 的属性上下文：缺失属性（空 XMLList）String 化 ""
	private static function attrStr(s:String):String {
		return s == null ? "" : s;
	}
}
