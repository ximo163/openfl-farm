package mc.view.farm;

import com.adobe.utils.StringUtil;
import com.minutes.net.FileLoader;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.events.WindowEvent;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.common.BaseWindow;
import mc.view.common.Language;
import mc.view.farm.research.ResearchController;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import mc.view.farm.research.ResearchWin;
import mc.view.main.windowControl.WControl;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.DiyScene —— DiyScene.as 逐句对应（issue #92 implement 充
 * 真身）。窝棚装饰/升级场景：onComp 的 DIY 子树摆放（bg/棚/窝三素材 +
 * hit 面 + HouseStatus 写回 + 扩建/升级/满级按钮族）、reclaimClick 的
 * wo/peng → houseLevel/reclaimType 换算、reclaimPay 应答的欠费文案与
 * <8 扩建（UpgradeWindow）/≥8 升级（UpdataDen）双窗链、本类私有限容表
 * getAnimalNum 与 nongliang 文案拼装、窝棚科研动画族（showWoAnimation/
 * showPengAnimaiton/speak/makeMirror）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/DiyScene.as。
 *
 * PORT-NOTE(opaqueBackground 布尔入 uint，:94)：原文 `opaqueBackground =
 * true`——AS3 该属性类型 uint，true 隐转 1（不透明黑底）；openfl 是
 * Null<Int>，写 1 保持同值。
 * PORT-NOTE(动态键访问)：`contents[key]`/`DenShedLevel["den"]`/
 * `host["animal1"]` 等字符串键动态读写走 Reflect.field/Reflect.
 * setField（数据对象写先例 GetCropID.hx:720）；`hasOwnProperty` →
 * As3.hasProp；`int()`/`Number()` 强转 → As3.intOf/As3.floatOf。
 * PORT-NOTE(open/errorType 宽松等值，:390/:407/:428)：`param1["open"]
 * == "1"` 是 AS3 宽松等值——shop_verify.php:10 应答 open 恒为 JSON
 * 数值，as3corelib JSON.decode 落 Number，AS3 里 (1 == "1") 为真 →
 * 数值 open 必续付。译法 As3.eqString（先例 ResearchController.hx:85
 * ——同构函数族同判式）；裸 Haxe 严格 == 在数值 open 时落假、支付链
 * 中断，是错误译法。
 * PORT-NOTE(时间轴具名子件)：`_btnArr[i]["woNongLiang"]` 等是素材剪辑
 * 时间轴具名子件——读取经 As3.childOf（AnimalManager.hx:357 同款先
 * 例），显隐/文本写落在取出的真类型件上（scan_dyn_writes 三选一之③）。
 * PORT-NOTE(数组下标)：`this._btnArr[param2]`（param2 是 Number）经
 * As3.arrAt/arrPut + As3.intOf 取整数位——原版 Number 索引整数位等价。
 * PORT-NOTE(setTimeout/clearTimeout)：`flash.utils.setTimeout` →
 * shim.As3.setTimeout（haxe.Timer 垫片，只收无参闭包——speak 的
 * setTimeout(hideMP,4000,param1,param3) 第三/四参是 AS3 的透传参数，
 * 垫片包一层闭包带参调用；hideMP 首参在闭包创建前已被重赋值，AS3 传值
 * 快照与闭包引用末值同值，语义等价）。
 * PORT-NOTE(E4X levels)：`_loc4_ >= int(INI.getInstance().data.levels)`
 * 原文 XML→int 转换——手译为 elementsNamed("levels") 文本 parseInt
 * （ResearchModel.openFirstBox 同款先例）；fixture 无 levels 元素 → 0，
 * 比较恒真。
 * PORT-NOTE(E4X verifyRequest)：`INI.getInstance().data.postUrl.
 * @verifyRequest` 手译 iniNormalize/childNamed 取 postUrl 元素属性
 * （ResearchController 同款先例）；缺失 → 空串。
 * PORT-NOTE(fBridge/WControl/Research 包名)：原文 `mc.FBridge`/
 * `mc.view.main.WindowControl`/`mc.view.farm.Research` 段首大写——仓内
 * 落 fBridge/windowControl/research 小写段先例。
 * PORT-NOTE(_btnArr 槽位访问)：`_btnArr[1]`/`_btnArr[2]` 原文 Array 存
 * Sprite——Haxe Array<Dynamic> 同位直存直读。
 * PORT-NOTE(confirmFn/confirmEnable 动态写，:1201/:1213/:1257/:1266)：
 * `_loc13_["confirmEnable"]`/`_loc13_["confirmFn"]` 是 AS3 动态属性
 * 派发到运行时实型（UpdataDen/UpgradeWindow 的真访问器）——Haxe 按
 * 分支 cast 到实际窗型写访问器（CPP 的 Invalid field 规避与派发同效）。
 */
@:keep
class DiyScene extends Sprite {
	// DiyScene.as:44-88
	private var _btnArr:Array<Dynamic> = [];
	private var _upgradeTimer:Timer;
	private var _endTime:Bool = false;
	private var _houseD:Sprite;
	private var denFlag:MovieClip;
	private var _dogHouse:String;
	private var _loaded:Bool = false;
	private var _house:String;
	private var _poolD:DisplayObject;
	private var _dogHouseD:Sprite;
	private var fileLoader:FileLoader;
	private var _postValue:Dynamic;
	private var diyUrl:Array<Dynamic> = [];
	private var _mirrorMCData:BitmapData;
	private var shedFlag:MovieClip;
	private var rollOverFilter:Array<Dynamic>;
	private var _fence:String;
	private var reclaiming:Bool = false;
	private var _fenceD:DisplayObject;
	private var _bgD:Sprite;
	private var _bg:String;
	private var _mirrorMC:Bitmap;
	private var _pool:String;

	// DiyScene.as:90-99（ctor——cacheAsBitmap/opaqueBackground + 四监听）
	public function new() {
		super();
		cacheAsBitmap = true;
		this.opaqueBackground = 1;
		ResearchModel.gi().addEventListener(ResearchEvent.DENSHED_OPEN, this.denshedOpen, false, 0, true);
		ResearchModel.gi().addEventListener(ResearchEvent.MUCH_CATCH_CGI, this.canCatchCGI, false, 0, true);
		ResearchModel.gi().addEventListener(ResearchEvent.DENSHED_UPDATE, this.denshedUpdate, false, 0, true);
		ViewControl.getInstance().addEventListener("animal_change", this.onUseAnimalCub, false, 0, true);
	}

	// DiyScene.as:101-113
	private function showShengJiWo(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 1))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "woNongLiang"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "topNum"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJian"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "shengJi"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "type"), openfl.text.TextField).text = "窝";
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJianNum"), openfl.text.TextField).text = this.getWoNongLiang(param1);
	}

	// DiyScene.as:115-131（confirmReclaim——reclaimType→type 1|3→1、
	// 2|4→2 映射 + reclaim 发帖 + addUpgrageAnimation）
	private function confirmReclaim():Void {
		var _loc1_:Int = 0;
		if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
			_loc1_ = 1;
		} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
			_loc1_ = 2;
		}
		Command.getInstance().farmCommand.reclaim({
			"type": _loc1_,
			"newitem": 1
		});
		this.addUpgrageAnimation();
	}

	// DiyScene.as:133-358（onComp——bg/棚/窝三素材子树摆放 + hit 面监听
	// + HouseStatus 写回 + 扩建/升级/满级按钮族分档 + 科研就绪 speak +
	// endAnimation 尾链）
	private function onComp(param1:Event):Void {
		var _loc6_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:Sprite = null;
		var _loc10_:Sprite = null;
		var _loc2_:Dynamic = this.fileLoader.contents;
		if (Reflect.field(_loc2_, this._bg) != "" && Reflect.field(_loc2_, this._bg) != "error") {
			if (this._bgD != null) {
				removeChild(this._bgD);
				this._bgD = null;
			}
			this._bgD = cast Reflect.field(_loc2_, this._bg);
			if (As3.truthy(this._bgD)) {
				this._bgD.x = 0;
				this._bgD.y = 0;
				addChild(this._bgD);
				this._bgD.mouseChildren = false;
				this._bgD.mouseEnabled = false;
				this._bgD.cacheAsBitmap = true;
			}
		}
		if (Reflect.field(_loc2_, this._house) != "" && Reflect.field(_loc2_, this._house) != "error") {
			if (this._houseD != null) {
				removeChild(this._houseD);
				this._houseD = null;
			}
			if (As3.truthy(Reflect.field(_loc2_, this._house))) {
				_loc9_ = new Sprite();
				_loc9_.graphics.beginFill(0, 0);
				_loc9_.graphics.drawRect(-25, -30, 220, 200);
				_loc9_.graphics.endFill();
				_loc9_.name = "house2";
				this._houseD = new Sprite();
				this._houseD.addChild(cast Reflect.field(_loc2_, this._house));
				this._houseD.x = 149;
				this._houseD.y = 189;
				Reflect.setField(ResearchModel.gi().HouseStatus, "shed", this._house.substr(this._house.lastIndexOf("/") + 1, this._house.length));
				this._houseD.addChild(_loc9_);
				addChild(this._houseD);
				this._houseD.name = "house2";
				if (MData.getInstance().mainData.me) {
					_loc9_.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver, false, 0, true);
					_loc9_.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut, false, 0, true);
				} else {
					_loc9_.removeEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver);
					_loc9_.removeEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut);
					_loc9_.removeEventListener(MouseEvent.CLICK, this.onMouseDown);
					_loc9_.removeEventListener(MouseEvent.MOUSE_DOWN, this.down);
				}
			}
			this.showPengAnimaiton();
		} else if (Reflect.field(_loc2_, this._house) == "error" && LocalData.playingAnimation) {
			ViewControl.getInstance().dispatchEvent(new Event("removeAni"));
			this.alertWindow("error", "加载棚装扮出错，请刷新。");
		}
		if (this._dogHouseD != null) {
			removeChild(this._dogHouseD);
			this._dogHouseD = null;
		}
		if (Reflect.field(_loc2_, this._dogHouse) != "" && Reflect.field(_loc2_, this._dogHouse) != "error") {
			if (As3.truthy(Reflect.field(_loc2_, this._dogHouse))) {
				_loc10_ = new Sprite();
				_loc10_.graphics.beginFill(0, 0);
				_loc10_.graphics.drawRect(-10, -50, 220, 200);
				_loc10_.graphics.endFill();
				_loc10_.name = "house1";
				this._dogHouseD = new Sprite();
				this._dogHouseD.addChild(cast Reflect.field(_loc2_, this._dogHouse));
				this._dogHouseD.x = 648;
				this._dogHouseD.y = 221;
				this._dogHouseD.addChild(_loc10_);
				Reflect.setField(ResearchModel.gi().HouseStatus, "den", this._dogHouse.substr(this._dogHouse.lastIndexOf("/") + 1, this._dogHouse.length));
				addChild(this._dogHouseD);
				this._dogHouseD.name = "house1";
				if (MData.getInstance().mainData.me) {
					_loc10_.addEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver, false, 0, true);
					_loc10_.addEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut, false, 0, true);
				} else {
					_loc10_.removeEventListener(MouseEvent.MOUSE_OVER, this.onMouseOver);
					_loc10_.removeEventListener(MouseEvent.MOUSE_OUT, this.onMouseOut);
					_loc10_.removeEventListener(MouseEvent.CLICK, this.onMouseDown);
					_loc10_.removeEventListener(MouseEvent.MOUSE_DOWN, this.down);
				}
			}
			this.showWoAnimation();
		} else if (Reflect.field(_loc2_, this._house) == "error" && LocalData.playingAnimation) {
			ViewControl.getInstance().dispatchEvent(new Event("removeAni"));
			this.alertWindow("error", "加载窝装扮出错，请刷新。");
		}
		var _loc3_:Dynamic = MData.getInstance().mainData.host;
		var _loc4_:Int = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(_loc3_, "exp")));
		var _loc5_:ResearchModel = ResearchModel.gi();
		var _loc7_:Bool = true;
		if (As3.truthy(this._house)) {
			_loc6_ = As3.intOf(Reflect.field(_loc5_.DenShedLevel, "shed"));
		} else {
			_loc6_ = 0;
		}
		if (MData.getInstance().mainData.me) {
			this.addReclaimButton(new Point(170, 310), 2, "peng");
		}
		if (_loc6_ < 8 && MData.getInstance().mainData.me) {
			this.showKuoJianPeng(_loc6_);
		} else if (_loc6_ >= 8 && _loc6_ <= 13 && MData.getInstance().mainData.me) {
			if (_loc6_ < 13) {
				this.showShengJiPeng(_loc6_);
			} else {
				this.showManJiPeng(_loc6_);
			}
			if (_loc4_ >= this.iniLevels()) {
				_loc5_.UpdataPLevel = _loc6_ - 7;
				if (_loc6_ > 8) {
					if (As3.truthy(_loc9_)) {
						_loc9_.buttonMode = true;
						_loc9_.addEventListener(MouseEvent.CLICK, this.onMouseDown, false, 0, true);
						_loc9_.addEventListener(MouseEvent.MOUSE_DOWN, this.down, false, 0, true);
					}
					_loc7_ = true;
					_loc8_ = 0;
					while (_loc8_ < _loc5_.UpdataP2.length) {
						if (Reflect.field(_loc5_.UpdataP2[_loc8_], "endtime") != 0) {
							_loc7_ = false;
							break;
						}
						_loc8_++;
					}
				}
			}
		}
		if (As3.truthy(this._dogHouse)) {
			_loc6_ = As3.intOf(Reflect.field(_loc5_.DenShedLevel, "den"));
		} else {
			_loc6_ = 0;
		}
		if (MData.getInstance().mainData.me) {
			this.addReclaimButton(new Point(780, 309), 1, "wo");
		}
		if (_loc6_ < 8 && MData.getInstance().mainData.me) {
			this.showKuoJianWo(_loc6_);
		} else if (_loc6_ >= 8 && _loc6_ <= 13 && MData.getInstance().mainData.me) {
			if (_loc6_ < 13) {
				this.showShengJiWo(_loc6_);
			} else {
				this.showManJianWo(_loc6_);
			}
			if (_loc4_ >= this.iniLevels()) {
				_loc5_.UpdataWLevel = _loc6_ - 7;
				if (_loc6_ > 8) {
					if (As3.truthy(_loc10_)) {
						_loc10_.buttonMode = true;
						_loc10_.addEventListener(MouseEvent.CLICK, this.onMouseDown, false, 0, true);
						_loc10_.addEventListener(MouseEvent.MOUSE_DOWN, this.down, false, 0, true);
					}
					_loc7_ = true;
					_loc8_ = 0;
					while (_loc8_ < _loc5_.UpdataW2.length) {
						if (Reflect.field(_loc5_.UpdataW2[_loc8_], "endtime") != 0) {
							_loc7_ = false;
							break;
						}
						_loc8_++;
					}
					if (_loc7_) {
						this.speak(this.denFlag, _loc5_.speakingWord, this._dogHouseD);
					}
				}
			}
		}
		this._loaded = true;
		if (!LocalData.playingAnimation) {
			ViewControl.getInstance().dispatchEvent(new Event("removeAni"));
		}
		this.endAnimation();
	}

	// DiyScene.as:360-380（confirmUpDataDen——gold 直接 reclaim、qd 走
	// verifyQBRequest 13|14 编码）
	private function confirmUpDataDen(param1:String):Void {
		var _loc2_:Int = 0;
		switch (param1) {
			case UpdataDen.GOLD_BUY:
				this.confirmReclaim();
			case UpdataDen.QD_BUY:
				_loc2_ = 0;
				if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
					_loc2_ = 13;
				} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
					_loc2_ = 14;
				}
				this.verifyQBRequest(LocalData.houseLevel + 1, "窝棚升级", _loc2_, 1);
		}
	}

	// DiyScene.as:382-403（diyBuyVerifyFn——code 成功/open 透传/errorType
	// 错文归并 returnFn）
	private function diyBuyVerifyFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = {};
		if (As3.hasProp(param1, "code")) {
			EventRecorder.recordSueecssEvent("160956", 0);
			Reflect.setField(_loc2_, "code", 1);
			Reflect.setField(_loc2_, "postValue", this._postValue);
			if (As3.hasProp(param1, "open") && As3.eqString(Reflect.field(param1, "open"), "1")) {
				Reflect.setField(_loc2_, "open", Reflect.field(param1, "open"));
			}
		} else if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160956", 0, 14);
			Reflect.setField(_loc2_, "code", 0);
			Reflect.setField(_loc2_, "errorType", Reflect.field(param1, "errorType"));
			Reflect.setField(_loc2_, "direction", Reflect.field(param1, "errorContent"));
		}
		this.returnFn(_loc2_);
	}

	// DiyScene.as:405-431（returnFn——open=="1" 时 payitem 拼串 +
	// inGameBuyType 落位 + logic/system 错出 alert）
	private function returnFn(param1:Dynamic):Void {
		var _loc2_:Dynamic = null;
		var _loc3_:Int = 0;
		if (As3.eqString(Reflect.field(param1, "open"), "1")) {
			_loc2_ = {};
			if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
				_loc3_ = 13;
			} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
				_loc3_ = 14;
			}
			Reflect.setField(_loc2_, "payitem", Std.string(_loc3_ * 10000 + (LocalData.houseLevel + 1)) + "-" + 1 + "-窝棚升级");
			Reflect.setField(_loc2_, "payType", 1);
			FRequest.getInstance().postRequest2("cgi_pasture_shop_pay", _loc2_, Command.getInstance().mainCommand.onInGamePreCheckSuccess);
			MainData.inGameBuyType = "UpdateDenAndShed";
			Reflect.setField(MainData.inGameBuyObject, "itemType", Reflect.field(Reflect.field(param1, "postValue"), "type"));
			return;
		}
		if (As3.eqString(Reflect.field(param1, "errorType"), "logic") || As3.eqString(Reflect.field(param1, "errorType"), "system")) {
			Command.getInstance().mainCommand.alertWindow("error", Reflect.field(param1, "direction"));
		}
	}

	// DiyScene.as:433-438（getPengNongLiang——animal2 + "/" + MainData 表
	// （非本类私有表））
	private function getPengNongLiang(param1:Float):String {
		var _loc2_:Int = As3.intOf(MData.getInstance().mainData.getAnimalNum(param1, "棚"));
		var _loc3_:Int = As3.intOf(Reflect.field(MData.getInstance().mainData.host, "animal2"));
		return _loc3_ + "/" + _loc2_;
	}

	// DiyScene.as:440-452
	private function showManJianWo(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 1))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "woNongLiang"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "topNum"), openfl.text.TextField).text = this.getWoNongLiang(param1);
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJian"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "shengJi"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "type"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJianNum"), openfl.text.TextField).text = "";
	}

	// DiyScene.as:454-457
	private function down(param1:MouseEvent):Void {
		param1.stopImmediatePropagation();
	}

	// DiyScene.as:459-507（reclaimClick——wo/peng 名 → houseLevel/
	// reclaimType 换算（<8→1|2、<13→3|4）+ reclaimPay query 发帖；
	// _loc2_ 分裂数组原文无消费——照留）
	private function reclaimClick(param1:MouseEvent):Void {
		var _loc4_:Int = 0;
		Reflect.setField(ResearchModel.gi().denshedType, "isIn", false);
		var _loc2_:Array<Dynamic> = Std.string(cast(param1.currentTarget, DisplayObject).name).split("_");
		var _loc3_:String = cast(param1.currentTarget, DisplayObject).name;
		if (_loc3_ == "wo") {
			LocalData.houseLevel = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "den"));
			if (LocalData.houseLevel < 8) {
				LocalData.reclaimType = 1;
			} else if (LocalData.houseLevel < 13) {
				LocalData.reclaimType = 3;
			}
		} else if (_loc3_ == "peng") {
			LocalData.houseLevel = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "shed"));
			if (LocalData.houseLevel < 8) {
				LocalData.reclaimType = 2;
			} else if (LocalData.houseLevel < 13) {
				LocalData.reclaimType = 4;
			}
		}
		if (!this.reclaiming) {
			this.reclaiming = true;
			if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
				_loc4_ = 1;
			} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
				_loc4_ = 2;
			}
			Command.getInstance().farmCommand.reclaimPay({
				"level": LocalData.houseLevel,
				"type": _loc4_,
				"act": "query",
				"newitem": 1
			}, this.reclaimPay);
		}
	}

	// DiyScene.as:509-514
	private function denshedOpen(param1:ResearchEvent):Void {
		var _loc2_:Dynamic = param1.data;
		var _loc3_:ResearchWin = new ResearchWin(_loc2_.toString());
		WControl.open(_loc3_);
	}

	// DiyScene.as:516-535（getAnimalNum——本类私有限容表：窝 (2|0)→2
	// 否则 1；棚 0→3 否则 1；缺省 2——与 MainData.getAnimalNum 档位表
	// 不同，原版如此）
	private function getAnimalNum(param1:Float, param2:String):Float {
		if (param2 == "窝") {
			if (param1 == 2 || param1 == 0) {
				return 2;
			}
			return 1;
		}
		if (param2 == "棚") {
			if (param1 == 0) {
				return 3;
			}
			return 1;
		}
		return 2;
	}

	// DiyScene.as:537-541
	private function onRollOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
		TipControl.hide();
	}

	// DiyScene.as:543-547
	private function canCatchCGI(param1:ResearchEvent):Void {
		this.reclaiming = false;
		this.addUpgrageAnimation();
	}

	// DiyScene.as:549-574（setDIYUrl——三路 URL 换新才入队 +
	// FileLoader 复用加载 + _loaded 复位）
	public function setDIYUrl(param1:String, param2:String, param3:String):Void {
		this.diyUrl = [];
		if (this._bg != param1) {
			this._bg = param1;
			this.diyUrl.push(param1);
		}
		if (this._house != param3) {
			this._house = param3;
			this.diyUrl.push(param3);
		}
		if (this._dogHouse != param2) {
			this._dogHouse = param2;
			this.diyUrl.push(param2);
		}
		if (this.fileLoader == null) {
			this.fileLoader = new FileLoader();
			this.fileLoader.addEventListener(Event.COMPLETE, this.onComp);
		}
		this.fileLoader.load(this.diyUrl);
		this._loaded = false;
	}

	// DiyScene.as:576-608（researchFn——ecode==0 落 UpdataW2/UpdataP2 +
	// shouComplete + 三处 reload 位 + 上报；否则 direction/errorContent/
	// 系统繁忙三退）
	private function researchFn(param1:Dynamic):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:ResearchModel = null;
		var _loc4_:ResearchController = null;
		if (Reflect.field(param1, "ecode") == 0) {
			_loc3_ = ResearchModel.gi();
			_loc3_.UpdataW2 = Reflect.field(Reflect.field(param1, "researchext"), "den");
			_loc3_.UpdataP2 = Reflect.field(Reflect.field(param1, "researchext"), "shed");
			_loc4_ = new ResearchController();
			_loc4_.shouComplete(Reflect.field(param1, "animals"));
			MData.getInstance().farmData.reloadUserSeed = true;
			MData.getInstance().mainData.reloadUserCrop = true;
			MData.getInstance().mainData.dispatchEvent(new ModelEvent(MainData.ITEMS));
			EventRecorder.recordSueecssEvent("160963", 0);
		} else {
			if (As3.hasProp(param1, "direction")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
				return;
			}
			if (As3.hasProp(param1, "errorContent")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "errorContent"));
				return;
			}
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍后再试");
			EventRecorder.recordErrorEvent("160963", 0, 14);
		}
	}

	// DiyScene.as:610-668（onMouseDown——house1→UpdataW2 就绪扫描（就绪
	// 判据是 serverTime>=endtime 翻 _loc2_ false——原文极性如此照抄）/
	// DENSHED_OPEN 派发/pastureResearchOK/__houseTip__ 摘除）
	private function onMouseDown(param1:MouseEvent):Void {
		var _loc4_:Int = 0;
		var _loc5_:Array<Dynamic> = null;
		var _loc7_:ResearchEvent = null;
		var _loc8_:MovieClip = null;
		var _loc2_:Bool = true;
		var _loc3_:ResearchModel = ResearchModel.gi();
		if (cast(param1.currentTarget, DisplayObject).name == "house1") {
			_loc5_ = _loc3_.UpdataW2;
			_loc4_ = 0;
			_loc3_.isDen = true;
		} else {
			_loc5_ = _loc3_.UpdataP2;
			_loc4_ = 1;
			_loc3_.isDen = false;
		}
		var _loc6_:Int = 0;
		while (_loc6_ < _loc5_.length) {
			if (Reflect.field(_loc5_[_loc6_], "endtime") != 0) {
				if (CommonData.serverTime >= Reflect.field(_loc5_[_loc6_], "endtime")) {
					_loc2_ = false;
					break;
				}
			}
			_loc6_++;
		}
		if (_loc2_) {
			_loc7_ = new ResearchEvent(ResearchEvent.DENSHED_OPEN);
			_loc7_.data = cast(param1.currentTarget, DisplayObject).name;
			ResearchModel.gi().dispatchEvent(_loc7_);
			ViewControl.getInstance().dispatchEvent(new Event("removeFirstUpdateTip"));
		} else {
			if (As3.truthy(_loc4_)) {
				_loc3_.researchType = 1;
			} else {
				_loc3_.researchType = 0;
			}
			_loc3_.pastureResearchOK(1, 0, _loc4_, As3.intOf(Reflect.field(_loc3_.DenShedLevel, "den")), As3.intOf(Reflect.field(_loc3_.DenShedLevel, "shed")), this.researchFn);
		}
		if (As3.truthy(this.getChildByName("__houseTip__"))) {
			_loc8_ = cast this.getChildByName("__houseTip__");
			removeChild(_loc8_);
			_loc8_ = null;
		}
	}

	// DiyScene.as:670-682
	private function showManJiPeng(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 2))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "pengRongLiang"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "topNum"), openfl.text.TextField).text = this.getPengNongLiang(param1);
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJian"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "shengJi"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "type"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJianNum"), openfl.text.TextField).text = "";
	}

	// DiyScene.as:684-711（onUseAnimalCub——me 时双牌容量文案刷新：
	// topNum 非空写 topNum 否则写 kuoJianNum）
	private function onUseAnimalCub(param1:Event):Void {
		if (MData.getInstance().mainData.me) {
			if (As3.truthy(As3.arrAt(this._btnArr, 1))) {
				if (cast(As3.childOf(As3.arrAt(this._btnArr, 1), "topNum"), openfl.text.TextField).text != "") {
					cast(As3.childOf(As3.arrAt(this._btnArr, 1), "topNum"), openfl.text.TextField).text = this.getWoNongLiang(Reflect.field(ResearchModel.gi().DenShedLevel, "den"));
				} else {
					cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJianNum"), openfl.text.TextField).text = this.getWoNongLiang(Reflect.field(ResearchModel.gi().DenShedLevel, "den"));
				}
			}
			if (As3.truthy(As3.arrAt(this._btnArr, 2))) {
				if (cast(As3.childOf(As3.arrAt(this._btnArr, 2), "topNum"), openfl.text.TextField).text != "") {
					cast(As3.childOf(As3.arrAt(this._btnArr, 2), "topNum"), openfl.text.TextField).text = this.getPengNongLiang(Reflect.field(ResearchModel.gi().DenShedLevel, "shed"));
				} else {
					cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJianNum"), openfl.text.TextField).text = this.getPengNongLiang(Reflect.field(ResearchModel.gi().DenShedLevel, "shed"));
				}
			}
		}
	}

	// DiyScene.as:713-726（makeMirror——旧镜像 dispose 摘除 + 1000x768
	// 位图 draw 翻拍 + scaleX -1 镜像挂左）
	private function makeMirror(param1:DisplayObject):Void {
		if (this._mirrorMC != null && contains(this._mirrorMC)) {
			this._mirrorMCData.dispose();
			removeChild(this._mirrorMC);
		}
		this._mirrorMCData = new BitmapData(1000, 768, true, 16777215);
		this._mirrorMCData.draw(param1, null, null, null, new Rectangle(5, 0, 1000, 768));
		this._mirrorMC = new Bitmap(this._mirrorMCData);
		this._mirrorMC.x = 10;
		this._mirrorMC.scaleX = -1;
		addChild(this._mirrorMC);
	}

	// DiyScene.as:728-760（showWoAnimation——me 且 den>=9 且窝牌双子件时
	// 挂科研前后景动画，3 秒后 clearWoAni 摘除（numChildren==4 闸））
	private function showWoAnimation():Void {
		var reModel:ResearchModel = null;
		var level:Int = 0;
		var index:Int = 0;
		var clearWoAni:Void->Void = null;
		var anima1:Sprite = null;
		var anima2:Sprite = null;
		clearWoAni = function():Void {
			As3.clearTimeout(index);
			if (_dogHouseD.numChildren == 4) {
				_dogHouseD.removeChildAt(3);
				_dogHouseD.removeChildAt(0);
			}
		};
		if (!MData.getInstance().mainData.me) {
			return;
		}
		reModel = ResearchModel.gi();
		level = As3.intOf(Reflect.field(reModel.DenShedLevel, "den"));
		if ((level >= 9) && As3.truthy(this._dogHouseD) && this._dogHouseD.numChildren == 2) {
			anima1 = cast MaterialLib.getInstance().getMaterial("researchAnimationFront");
			anima2 = cast MaterialLib.getInstance().getMaterial("researchAnimationBack");
			this._dogHouseD.addChild(anima1);
			this._dogHouseD.addChildAt(anima2, 0);
			anima2.x = -13;
			index = As3.intOf(As3.setTimeout(clearWoAni, 3000));
		}
	}

	// DiyScene.as:762-776（speak——旧冒泡摘除 + MaoPaoFlag 新挂：
	// talkInfo 真类型写（MPScene.hx:59 同款先例）、gotoAndPlay(2)、
	// 相对位 +20/+30、4 秒后 hideMP 摘除）
	private function speak(param1:MovieClip, param2:String, param3:Sprite):Void {
		if (As3.truthy(param1)) {
			removeChild(param1);
			param1 = null;
		}
		param1 = cast MaterialLib.getInstance().getMaterial("MaoPaoFlag");
		cast(param1, MaoPaoFlag).talkInfo = param2;
		param1.gotoAndPlay(2);
		param1.y = param3.y + 30;
		param1.x = param3.x + 20;
		addChild(param1);
		var p1:MovieClip = param1;
		var p3:Sprite = param3;
		As3.setTimeout(function():Void {
			this.hideMP(p1, p3);
		}, 4000);
	}

	// DiyScene.as:778-790
	private function showKuoJianWo(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 1))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "woNongLiang"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "topNum"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJian"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "shengJi"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "type"), openfl.text.TextField).text = "窝";
		cast(As3.childOf(As3.arrAt(this._btnArr, 1), "kuoJianNum"), openfl.text.TextField).text = this.getWoNongLiang(param1);
	}

	// DiyScene.as:792-804
	private function showShengJiPeng(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 2))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "pengRongLiang"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "topNum"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJian"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "shengJi"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "type"), openfl.text.TextField).text = "棚";
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJianNum"), openfl.text.TextField).text = this.getPengNongLiang(param1);
	}

	// DiyScene.as:806-835（addReclaimButton——1→woPaiZi/2→pengPaiZi 入
	// _btnArr 槽、3→DenUpDate 不入槽；落位 + 命名 + buttonMode + 四监听）
	private function addReclaimButton(param1:Point, param2:Float, param3:String):Void {
		var _loc4_:Sprite = null;
		if (param2 == 1) {
			_loc4_ = cast MaterialLib.getInstance().getMaterial("woPaiZi");
			As3.arrPut(this._btnArr, As3.intOf(param2), _loc4_);
		} else if (param2 == 2) {
			_loc4_ = cast MaterialLib.getInstance().getMaterial("pengPaiZi");
			As3.arrPut(this._btnArr, As3.intOf(param2), _loc4_);
		} else if (param2 == 3) {
			_loc4_ = cast MaterialLib.getInstance().getMaterial("DenUpDate");
		}
		_loc4_.x = param1.x;
		_loc4_.y = param1.y;
		if (As3.truthy(param3)) {
			_loc4_.name = param3;
		}
		_loc4_.buttonMode = true;
		_loc4_.addEventListener(MouseEvent.CLICK, this.reclaimClick);
		_loc4_.addEventListener(MouseEvent.MOUSE_DOWN, this.down);
		_loc4_.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
		_loc4_.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		this.addChild(_loc4_);
	}

	// DiyScene.as:837-851（addUpgrageAnimation——startanimation 派发 +
	// 旧 Timer 摘停 + 新 Timer(3000,1) 起 + playingAnimation 置位）
	private function addUpgrageAnimation():Void {
		dispatchEvent(new Event("startanimation"));
		if (As3.truthy(this._upgradeTimer)) {
			this._upgradeTimer.removeEventListener(TimerEvent.TIMER_COMPLETE, this.endAnimation);
			this._upgradeTimer.stop();
			this._upgradeTimer = null;
		}
		this._upgradeTimer = new Timer(3000, 1);
		this._upgradeTimer.addEventListener(TimerEvent.TIMER_COMPLETE, this.endAnimation);
		this._upgradeTimer.start();
		this._endTime = false;
		LocalData.playingAnimation = true;
	}

	// DiyScene.as:853-865
	private function showKuoJianPeng(param1:Int):Void {
		if (!As3.truthy(As3.arrAt(this._btnArr, 2))) {
			return;
		}
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "pengRongLiang"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "topNum"), openfl.text.TextField).text = "";
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJian"), DisplayObject).visible = true;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "shengJi"), DisplayObject).visible = false;
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "type"), openfl.text.TextField).text = "棚";
		cast(As3.childOf(As3.arrAt(this._btnArr, 2), "kuoJianNum"), openfl.text.TextField).text = this.getPengNongLiang(param1);
	}

	// DiyScene.as:867-874（verifyQBRequest——payitem = param3*10000 +
	// param1 数值加后拼 "-" + param4 + "-" + param2；param5 缺省 358
	// 原文无消费——签名照留）
	public function verifyQBRequest(param1:Int, param2:String, param3:Int, param4:Int, param5:Int = 358):Void {
		var _loc6_:String = "";
		_loc6_ = this.iniVerifyRequest();
		this._postValue = {};
		Reflect.setField(this._postValue, "payitem", Std.string(param3 * 10000 + param1) + "-" + param4 + "-" + param2);
		FRequest.getInstance().postRequest2(_loc6_, this._postValue, this.diyBuyVerifyFn);
	}

	// DiyScene.as:876-891（endAnimation——事件源来时摘 Timer 置 _endTime；
	// _loaded && _endTime && playingAnimation 三闸齐 → endanimation 派发复位）
	private function endAnimation(param1:TimerEvent = null):Void {
		if (param1 != null && As3.truthy(this._upgradeTimer)) {
			this._endTime = true;
			this._upgradeTimer.removeEventListener(TimerEvent.TIMER_COMPLETE, this.endAnimation);
			this._upgradeTimer = null;
		}
		if (this._loaded && this._endTime && LocalData.playingAnimation) {
			dispatchEvent(new Event("endanimation"));
			LocalData.playingAnimation = false;
			this._endTime = false;
			this._loaded = false;
		}
	}

	// DiyScene.as:893-927（denshedUpdate——isDen 分型 reclaimType 换算
	// （den <8→1 否 3、shed <8→2 否 4）+ reclaimPay query 发帖）
	private function denshedUpdate(param1:ResearchEvent):Void {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		var _loc4_:Dynamic = null;
		if (!this.reclaiming) {
			this.reclaiming = true;
			_loc4_ = param1.data;
			if (As3.truthy(_loc4_)) {
				ResearchModel.gi().isDen = _loc4_.isDen;
			}
			if (ResearchModel.gi().isDen) {
				_loc2_ = 1;
				_loc3_ = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "den"));
				LocalData.reclaimType = _loc3_ < 8 ? 1 : 3;
				LocalData.houseLevel = _loc3_;
			} else {
				_loc2_ = 2;
				_loc3_ = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "shed"));
				LocalData.reclaimType = _loc3_ < 8 ? 2 : 4;
				LocalData.houseLevel = _loc3_;
			}
			Command.getInstance().farmCommand.reclaimPay({
				"level": _loc3_,
				"type": _loc2_,
				"act": "query",
				"newitem": 1
			}, this.reclaimPay);
		}
	}

	// DiyScene.as:929-942（alertWindow——trim 非空闸 + WindowEvent 派发）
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

	// DiyScene.as:944-978（showPengAnimaiton——me 且 shed>=9 且棚牌双子件
	// 时挂科研前后景动画（前景 x20、后景 x20/y15），3 秒后 clearPengAni
	// 摘除；函数名 Animaiton 是原版拼写——照抄）
	private function showPengAnimaiton():Void {
		var reModel:ResearchModel = null;
		var level:Int = 0;
		var index:Int = 0;
		var clearPengAni:Void->Void = null;
		var anima1:Sprite = null;
		var anima2:Sprite = null;
		clearPengAni = function():Void {
			As3.clearTimeout(index);
			if (_houseD.numChildren == 4) {
				_houseD.removeChildAt(3);
				_houseD.removeChildAt(0);
			}
		};
		if (!MData.getInstance().mainData.me) {
			return;
		}
		reModel = ResearchModel.gi();
		level = As3.intOf(Reflect.field(reModel.DenShedLevel, "shed"));
		if ((level >= 9) && As3.truthy(this._houseD) && this._houseD.numChildren == 2) {
			anima1 = cast MaterialLib.getInstance().getMaterial("researchAnimationFront");
			anima2 = cast MaterialLib.getInstance().getMaterial("researchAnimationBack");
			this._houseD.addChild(anima1);
			anima1.x = 20;
			this._houseD.addChildAt(anima2, 0);
			anima2.x = 20;
			anima2.y = 15;
			index = As3.intOf(As3.setTimeout(clearPengAni, 3000));
		}
	}

	// DiyScene.as:980-1017（onRollOver——wo/peng 名分型的扩建/升级/满级
	// 三档 MouseTip 文案）
	private function onRollOver(param1:MouseEvent):Void {
		var _loc3_:Int = 0;
		Cursor.useSystem(true);
		var _loc2_:String = cast(param1.currentTarget, DisplayObject).name;
		if (_loc2_ == "wo") {
			_loc3_ = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "den"));
			if (_loc3_ < 8) {
				TipControl.show("MouseTip", "扩建窝， 养更多动物！");
			} else if (_loc3_ < 13) {
				TipControl.show("MouseTip", "升级窝，科研更多动物！");
			} else {
				TipControl.show("MouseTip", "窝已是最高等级！");
			}
		} else if (_loc2_ == "peng") {
			_loc3_ = As3.intOf(Reflect.field(ResearchModel.gi().DenShedLevel, "shed"));
			if (_loc3_ < 8) {
				TipControl.show("MouseTip", "扩建棚， 养更多动物！");
			} else if (_loc3_ < 13) {
				TipControl.show("MouseTip", "升级棚，科研更多动物！");
			} else {
				TipControl.show("MouseTip", "棚已是最高等级！");
			}
		}
	}

	// DiyScene.as:1019-1024（getWoNongLiang——animal1 + "/" + MainData 表）
	private function getWoNongLiang(param1:Float):String {
		var _loc2_:Int = As3.intOf(MData.getInstance().mainData.getAnimalNum(param1, "窝"));
		var _loc3_:Int = As3.intOf(Reflect.field(MData.getInstance().mainData.host, "animal1"));
		return _loc3_ + "/" + _loc2_;
	}

	// DiyScene.as:1026-1031
	private function onMouseOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
	}

	// DiyScene.as:1033-1071（onMouseOver——就绪扫描（同 onMouseDown 极性）
	// → 系统光标/Cursor_ShengChan 延迟切换 + ProductInfo tip 派发）
	private function onMouseOver(param1:MouseEvent):Void {
		var _loc4_:Array<Dynamic> = null;
		var _loc2_:Bool = true;
		var _loc3_:ResearchModel = ResearchModel.gi();
		if (cast(param1.currentTarget, DisplayObject).name == "house1") {
			_loc4_ = _loc3_.UpdataW2;
		} else {
			_loc4_ = _loc3_.UpdataP2;
		}
		var _loc5_:Int = 0;
		while (_loc5_ < _loc4_.length) {
			if (Reflect.field(_loc4_[_loc5_], "endtime") != 0) {
				if (CommonData.serverTime >= Reflect.field(_loc4_[_loc5_], "endtime")) {
					_loc2_ = false;
					break;
				}
			}
			_loc5_++;
		}
		if (_loc2_) {
			Cursor.useSystem(true);
		} else {
			Cursor.delaySetCursor("Cursor_ShengChan");
		}
		var _loc6_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc6_.tipType = "ProductInfo";
		_loc6_.tipArgument = param1.currentTarget;
		ViewControl.getInstance().dispatchEvent(_loc6_);
	}

	// DiyScene.as:1073-1080
	private function hideMP(param1:MovieClip, param2:Sprite):Void {
		if (param1 != null && this.contains(param1)) {
			removeChild(param1);
			param1 = null;
		}
	}

	// DiyScene.as:1082-1273（reclaimPay——errorType 静默/超时/内容三分支 +
	// 欠费文案（等级/金币双缺/单缺）+ ≥8 升级走 UpdataDen（元宝/金币双通
	// 道 + 科研档文案 + pic 帧名 up_w/up_p + iscold）/ <8 扩建走
	// UpgradeWindow（扩建第N级 + Language 模板）双窗链）
	private function reclaimPay(param1:Dynamic):Void {
		var _loc9_:Array<Dynamic> = null;
		var _loc10_:Dynamic = null;
		var _loc11_:String = null;
		var _loc12_:String = null;
		var _loc13_:BaseWindow = null;
		var _loc14_:String = null;
		var _loc15_:String = null;
		var _loc16_:String = null;
		var _loc17_:ResearchModel = null;
		var _loc18_:Int = 0;
		var _loc19_:String = null;
		var _loc20_:String = null;
		var _loc21_:String = null;
		this.reclaiming = false;
		if (As3.hasProp(param1, "errorType")) {
			_loc16_ = Reflect.field(param1, "errorType");
			if (_loc16_ == "validateCode") {
				return;
			}
			if (_loc16_ == "IOError" || _loc16_ == "httpStatus" || _loc16_ == "timeOut") {
				this.alertWindow("error", "请求超时，稍后再试");
				return;
			}
			if (_loc16_ != "session" && As3.hasProp(param1, "errorContent") && StringUtil.trim(Reflect.field(param1, "errorContent")) != "") {
				this.alertWindow("error", Reflect.field(param1, "errorContent"));
				return;
			}
			return;
		}
		var _loc2_:Dynamic = MData.getInstance().mainData.host;
		var _loc3_:Int = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(_loc2_, "exp")));
		var _loc4_:Float = As3.floatOf(Reflect.field(_loc2_, "money"));
		var _loc5_:Int = As3.intOf(Reflect.field(param1, "level"));
		var _loc6_:Int = As3.intOf(Reflect.field(param1, "money"));
		var _loc7_:String = "";
		if (_loc3_ < _loc5_ && _loc4_ < _loc6_) {
			_loc7_ = "对不起，您的金币和等级均不足。";
		} else if (_loc3_ < _loc5_) {
			_loc7_ = "对不起，您的等级不足。";
		} else if (_loc4_ < _loc6_) {
			_loc7_ = "对不起，您的金币不足。";
		}
		var _loc8_:Array<Dynamic> = ["", "窝", "棚", "窝", "棚"];
		if (LocalData.houseLevel >= 8) {
			EventRecorder.pgvSendClick(EventRecorder.PGVID_UPDATEDENSHED);
			EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_UPDATEBUTTON, 0);
			_loc9_ = ["1", "2", "3", "4", "5"];
			_loc17_ = ResearchModel.gi();
			_loc17_.needMoney = _loc6_;
			_loc18_ = LocalData.houseLevel - 8;
			_loc11_ = "                      升级后：1.进行<font color='#EC640B'>" + As3.arrAt(_loc9_, _loc18_) + "</font>级科研，科研" + As3.arrAt(_loc9_, _loc18_) + "级" + As3.arrAt(_loc8_, LocalData.reclaimType) + "专属动物";
			_loc12_ = _loc11_ + "\n                                  2.可同时至少科研" + As3.arrAt(ResearchModel.openResearchSize, _loc18_) + "只动物";
			_loc12_ = _loc12_ + "\n                                  3.更加炫丽的" + As3.arrAt(_loc8_, LocalData.reclaimType) + "造型";
			_loc19_ = LocalData.reclaimType == 3 ? Reflect.field(As3.arrAt(ResearchModel.userConditionw, _loc18_), "g") : Reflect.field(As3.arrAt(ResearchModel.userConditionp, _loc18_), "g");
			if (Reflect.field(MData.getInstance().mainData.host, "yellowstatus") >= 1) {
				_loc20_ = LocalData.reclaimType == 3 ? Reflect.field(As3.arrAt(ResearchModel.userConditionw, _loc18_), "yq") : Reflect.field(As3.arrAt(ResearchModel.userConditionp, _loc18_), "yq");
			} else {
				_loc20_ = LocalData.reclaimType == 3 ? Reflect.field(As3.arrAt(ResearchModel.userConditionw, _loc18_), "q") : Reflect.field(As3.arrAt(ResearchModel.userConditionp, _loc18_), "q");
			}
			_loc11_ = "升级第" + (LocalData.houseLevel + 1) + "级" + As3.arrAt(_loc8_, LocalData.reclaimType);
			_loc11_ = _loc11_ + ("需要等级达到<font color='#008800'>" + Reflect.field(param1, "level") + "</font>级");
			_loc11_ = _loc11_ + ("和<font color='#EC640B'>" + Math.floor(As3.floatOf(Reflect.field(param1, "money")) / 10000) + "万</font>金币");
			_loc11_ = _loc11_ + ("或<font color='#0179F0'>" + Reflect.field(param1, "qd") + "</font>元宝");
			_loc17_.needQb = Reflect.field(param1, "qd");
			_loc13_ = new UpdataDen();
			if (LocalData.reclaimType == 3) {
				_loc14_ = "up_w" + As3.or(LocalData.houseLevel, 1);
				_loc15_ = "up_w" + (LocalData.houseLevel + 1);
			}
			if (LocalData.reclaimType == 4) {
				if (LocalData.houseLevel == 0) {
					_loc14_ = null;
				} else {
					_loc14_ = "up_p" + LocalData.houseLevel;
				}
				_loc15_ = "up_p" + (LocalData.houseLevel + 1);
			}
			if (_loc3_ < _loc5_) {
				_loc7_ = "对不起，您的等级不足。";
			} else {
				_loc7_ = "";
			}
			if (_loc7_ == "") {
				_loc13_.data = {
					"text": _loc11_,
					"text2": _loc12_,
					"pic1": _loc14_,
					"pic2": _loc15_,
					"gold": Reflect.field(param1, "money"),
					"qd": Reflect.field(param1, "qd"),
					"iscold": Reflect.field(param1, "iscdtime")
				};
			} else {
				cast(_loc13_, UpdataDen).confirmEnable = false;
				_loc13_.data = {
					"text": _loc11_,
					"text2": _loc12_,
					"error": _loc7_,
					"pic1": _loc14_,
					"pic2": _loc15_,
					"gold": Reflect.field(param1, "money"),
					"qd": Reflect.field(param1, "qd"),
					"iscold": Reflect.field(param1, "iscdtime")
				};
			}
			cast(_loc13_, UpdataDen).confirmFn = this.confirmUpDataDen;
			WControl.open(_loc13_);
		} else {
			_loc21_ = "";
			_loc9_ = ["扩建一级", "扩建第二级", "扩建第三级", "扩建第四级", "扩建第五级", "扩建第六级", "扩建第七级", "扩建第八级", "扩建第九级"];
			_loc10_ = {
				"level": Reflect.field(param1, "level"),
				"money": Reflect.field(param1, "money"),
				"house": As3.arrAt(_loc8_, LocalData.reclaimType),
				"num": this.getAnimalNum(LocalData.houseLevel, As3.arrAt(_loc8_, LocalData.reclaimType))
			};
			_loc11_ = As3.arrAt(_loc9_, LocalData.houseLevel) + As3.arrAt(_loc8_, LocalData.reclaimType) + Language.replaceText("reclaimPayText", _loc10_);
			_loc12_ = Language.replaceText("reclaimPayText2", _loc10_);
			_loc13_ = new UpgradeWindow();
			if (LocalData.reclaimType == 1) {
				_loc14_ = "up_w" + As3.or(LocalData.houseLevel, 1);
				_loc15_ = "up_w" + (LocalData.houseLevel + 1);
			}
			if (LocalData.reclaimType == 2) {
				if (LocalData.houseLevel == 0) {
					_loc14_ = null;
				} else {
					_loc14_ = "up_p" + LocalData.houseLevel;
				}
				_loc15_ = "up_p" + (LocalData.houseLevel + 1);
			}
			if (_loc7_ == "") {
				_loc13_.data = {
					"text": _loc11_,
					"text2": _loc12_,
					"pic1": _loc14_,
					"pic2": _loc15_
				};
			} else {
				cast(_loc13_, UpgradeWindow).confirmEnable = false;
				_loc13_.data = {
					"text": _loc11_,
					"text2": _loc12_,
					"error": _loc7_,
					"pic1": _loc14_,
					"pic2": _loc15_
				};
			}
			cast(_loc13_, UpgradeWindow).confirmFn = this.confirmReclaim;
			WControl.open(_loc13_);
		}
	}

	// E4X 手译助手（ResearchModel.openFirstBox 同款模式）：int(INI.data.
	// levels)——levels 元素文本 parseInt，缺失/空 → 0
	private function iniLevels():Int {
		var levels:Int = 0;
		if (INI.getInstance().data != null) {
			var root:Xml = cast INI.getInstance().data;
			if (root.nodeType == Xml.Document) {
				root = root.firstElement();
			}
			if (root != null) {
				for (e in root.elementsNamed("levels")) {
					levels = As3.intOf(As3.parseInt(e.firstChild() == null ? "" : e.firstChild().nodeValue));
					break;
				}
			}
		}
		return levels;
	}

	// E4X 手译助手（ResearchController 同款模式）：INI.data.postUrl.
	// @verifyRequest 属性，缺失 → 空串
	private function iniVerifyRequest():String {
		if (INI.getInstance().data == null) {
			return "";
		}
		var root:Xml = cast INI.getInstance().data;
		if (root.nodeType == Xml.Document) {
			root = root.firstElement();
		}
		if (root == null) {
			return "";
		}
		var postUrl:Xml = null;
		for (e in root.elementsNamed("postUrl")) {
			postUrl = e;
			break;
		}
		return postUrl == null || postUrl.get("verifyRequest") == null ? "" : postUrl.get("verifyRequest");
	}
}
