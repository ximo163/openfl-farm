package mc.view.farm.land;

import com.qzone.corelib.net.RSLManager;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.DonateAnimalCommand;
import mc.control.FarmCommand;
import mc.control.MainCommand;
import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.model.ToolData;
import mc.view.ViewEvent;
import mc.view.farm.GetCropID;
import mc.view.farm.MPScene;
import mc.view.farm.WhistleManager;
import mc.view.farm.animals.Animal;
import mc.view.farm.animals.AnimalManager;
import mc.view.farm.animals.Hunter;
import mc.view.farm.research.ResearchModel;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.ui.Mouse;
import openfl.utils.Timer;
import shim.As3;

/**
 * mc.view.farm.land.Pasturelands —— Pasturelands.as 逐句对应（issue #91
 * implement 充真身）。牧场场景片 860 loc：动物阵列生命周期
 * （animalChange 清重排/addNewAnimal 补挂/removeAnimal 摘除）+ 游走
 * 深度排序 onSort + 生产拖拽 startShengChanDrag/stopAnimalMouseMove +
 * 冒泡 onMPTimer + 猎人换装 onHunterChange + 牧笛 onViewWhistle。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/Pasturelands.as。
 *
 * PORT-NOTE(声明即 new 的实例字段)：原文 `_productContent = new
 * ProductContainer()`（:53）与 `_house1 = new House("small")`（:94）
 * 是字段初始化器——Haxe 里 NPContainer/ProductContainer 的 ctor 进
 * 单例/监听链，cpp 上字段初始化器先 super 跑的序列不安全；落 ctor 内
 * 首行等价物（原文字段初始化器本就隐式进 ctor，行为无差——
 * ProductContainer.hx 同注先例）。
 * PORT-NOTE(动态键)：动物 data/mainData.hunter/farmOperate 等动态对象
 * 读写经 Reflect.field/Reflect.setField（`param1.data["serial"]` 族同
 * 通道）；`--this.mainData.host["animal1"]`（:412/:416）原文是动态键
 * 自减——Haxe 落 floatOf 读出减一写回等价（int 减法语义：值恒整数）。
 * PORT-NOTE(sortOn NUMERIC，:350)：`_loc2_.sortOn("y",Array.NUMERIC)`
 * 按 y 数值升序原地排序——Haxe 无 sortOn，手写升序比较器等价（原文
 * 不稳定排序文档行为，相等 y 的相对序本来就不保证）。
 * PORT-NOTE(filters 类型收编)：rollOverFilter 数组 cast 收编同
 * Hunter/GrassCutter 注（:373/:379 两处 `_targetAnimal.filters =
 * MainData.rollOverFilter`）；`filters = null`（:629）openfl 收 null
 * 直配。
 * PORT-NOTE(光标滤镜链，:380/:630)：Cursor.currentCursor 是 BaseCursor
 * 静态位——setCursorFilter/cancelCursorFilter 直调（eval 无宿主注入
 * 时 currentCursor null，原文无判空照抄其形、空调用点不出现在测试
 * 路径——显示层行为由 CI 画面比对负责）。
 * PORT-NOTE(int() 下标，:409)：`_loc2_[int(param1.data["serial"])] = null`
 * ——serial 是 Dynamic 数值，int 强转经 As3.intOf（动态键槽位写入与
 * MainData.animalData 的 serial==slot 不变量咬合——pasture-commands.md
 * 「serial vs 下标」节）。
 * PORT-NOTE(stage 空判，:568-569)：eval 无宿主环境 stage 恒 null——
 * 原文假定 Flash stage 恒在，生产链同理；空环境跳过注册（纯视觉交互
 * 链，命令逻辑态不动——pasture-commands.md「eval 无 stage 的降级」
 * 同族决策）。
 * PORT-NOTE(全限定 Float)：mc.view.main.floating.Float 与 Haxe 内建
 * Float 撞名——静态调用全限定照抄（FarmOperateFloating 同款先例）。
 * PORT-NOTE(冒泡 y 计算，:481)：`_loc4_.getChildAt(0).getBounds(_loc4_).y`
 * 是 DisplayObject 真方法链——强类型调用直配。
 * PORT-NOTE(减少不写回键缺失判，:412-416)：host["animal1"/"animal2"]
 * 键缺失时 AS3 `--undefined` 得 NaN 写回——floatOf(null)=NaN 同语义
 * （As3.hx NaN 通道），等价直译。
 */
@:keep
class Pasturelands extends Sprite {
	// Pasturelands.as:41-118（backing——私有字段族原文声明照抄。
	// _animalPos 十一位坐标阵原文声明即字面量初始化；animalArray/
	// _animalData 原文空数组初始化）
	private var farmData:FarmData;
	private var mainData:MainData;
	private var animalOverEvent:Event;
	private var _animalFood:MovieClip;
	private var movRect:Rectangle;
	private var hunter:Hunter;
	private var _productContent:ProductContainer;
	private var dragArrow:MovieClip;
	private var _animalPos:Array<Dynamic> = [
		{"x": 270, "y": 290},
		{"x": 260, "y": 295},
		{"x": 250, "y": 300},
		{"x": 240, "y": 305},
		{"x": 230, "y": 310},
		{"x": 220, "y": 315},
		{"x": 210, "y": 320},
		{"x": 200, "y": 325},
		{"x": 190, "y": 330},
		{"x": 180, "y": 335},
		{"x": 170, "y": 340}
	];
	private var animalArray:Array<Dynamic> = [];
	private var _house1:House;
	private var mouseE:MouseEvent;
	private var sortTimer:Timer;
	private var _targetAnimal:Animal;
	private var _shengchanAnimal:Animal;
	private var shengChanRect:Rectangle;
	private var dragArea:MovieClip;
	private var _animalData:Array<Dynamic> = [];
	private var toolData:ToolData;
	private var _dragAnimal:Bool = false;
	private var _hideMPTime:Timer;
	private var reclaimButton:Sprite;
	private var mpAnimal:Animal;

	// Pasturelands.as:120-154（ctor——movRect(250,370,530,280)/
	// shengChanRect(415,250,175,60) + mouseEnabled=false + MData 三模型 +
	// ANIMAL_CHANGE/ANIMAL_SHOUHUO/ANIMAL_ADD/ANIMAL_SHENGCHAN/
	// ANIMAL_NEXTSTATUS 弱监听 + Navigate 素材 reclaimButton x169 y560
	// name reclaim_btn buttonMode + CLICK/ROLL_OVER/ROLL_OUT 监听 +
	// upgrade_start/upgrade_end/MAO_PAO/VIEW_WHISTLE/HUNTER_CHANGE 监听 +
	// DragArea 素材帧1隐 x496 y295 + AnimalManager.moveRectagle 写入）
	public function new() {
		super();
		this._productContent = new ProductContainer();
		this._house1 = new House("small");
		this.movRect = new Rectangle(250, 370, 530, 280);
		this.shengChanRect = new Rectangle(415, 250, 175, 60);
		this.mouseEnabled = false;
		this.mainData = MData.getInstance().mainData;
		this.farmData = MData.getInstance().farmData;
		this.toolData = MData.getInstance().toolData;
		this.mainData.addEventListener(MainData.ANIMAL_CHANGE, this.animalChange, false, 0, true);
		this.mainData.addEventListener(MainData.ANIMAL_SHOUHUO, this.animalShouHuo, false, 0, true);
		this.mainData.addEventListener(MainData.ANIMAL_ADD, this.addNewAnimal, false, 0, true);
		this.mainData.addEventListener(MainData.ANIMAL_SHENGCHAN, this.animalShengChan, false, 0, true);
		this.mainData.addEventListener(MainData.ANIMAL_NEXTSTATUS, this.animalNextStatus, false, 0, true);
		this.reclaimButton = cast MaterialLib.getInstance().getMaterial("Navigate");
		if (this.reclaimButton != null) {
			this.reclaimButton.x = 169;
			this.reclaimButton.y = 560;
			this.reclaimButton.name = "reclaim_btn";
			this.reclaimButton.buttonMode = true;
			this.reclaimButton.addEventListener(MouseEvent.CLICK, this.navigateClick);
			this.reclaimButton.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver);
			this.reclaimButton.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		}
		ViewControl.getInstance().addEventListener("upgrade_start", this.onUpgradeStart);
		ViewControl.getInstance().addEventListener("upgrade_end", this.onUpgradeEnd);
		ViewControl.getInstance().addEventListener(MPScene.MAO_PAO, this.onMPTimer);
		this.toolData.addEventListener(ToolData.VIEW_WHISTLE, this.onViewWhistle);
		this.mainData.addEventListener(MainData.HUNTER_CHANGE, this.onHunterChange);
		this.dragArea = cast MaterialLib.getInstance().getMaterial("DragArea");
		if (this.dragArea != null) {
			addChild(this.dragArea);
			this.dragArea.gotoAndStop(1);
			this.dragArea.visible = false;
			this.dragArea.x = 496;
			this.dragArea.y = 295;
		}
		AnimalManager.getInstance().moveRectagle = this.movRect;
	}

	// Pasturelands.as:156-178（addHunter——猎人换装落地：素材在 → skin
	// 换/挂身/data 写入/定位 movRect 左下内 50、t>0 → work 否则
	// stopWork）
	private function addHunter():Void {
		var _loc1_:Dynamic = this.mainData.hunter;
		if (MaterialLib.getInstance().getMaterial("Hunter_" + Reflect.field(this.mainData.hunter, "id")) != null) {
			if (this.hunter != null) {
				this.hunter.skin = cast MaterialLib.getInstance().getMaterial("Hunter_" + Reflect.field(this.mainData.hunter, "id"));
				addChild(this.hunter);
				this.hunter.data = _loc1_;
				this.hunter.x = this.movRect.x + 50;
				this.hunter.y = this.movRect.y + this.movRect.height - 50;
				if (Reflect.field(_loc1_, "t") > 0) {
					this.hunter.work();
				} else {
					this.hunter.stopWork();
				}
			}
		}
	}

	// Pasturelands.as:180-194（onUpgradeEnd——productContent 显 + 有
	// data 的动物显）
	private function onUpgradeEnd(param1:Event):Void {
		var _loc3_:Animal = null;
		this._productContent.visible = true;
		var _loc2_:Float = 0;
		while (_loc2_ < this.animalArray.length) {
			_loc3_ = cast As3.arrAt(this.animalArray, As3.intOf(_loc2_));
			if (_loc3_ != null && As3.truthy(_loc3_.data)) {
				_loc3_.visible = true;
			}
			_loc2_++;
		}
	}

	// Pasturelands.as:196-265（onAnimalClick——光标分派：ShengChan 三态
	// （待产→拖拽/可收→ShouHuo(2)/否则 ShengChan）、ShouHuoAll me 闸、
	// Theft 同 ShengChan 双支、CursorTool useTools、ClearBB 非生产态
	// 派 BEAT_ANIMAL、Donate donateAnimal；末段 stopPropagation）
	private function onAnimalClick(param1:MouseEvent):Void {
		var _loc3_:FarmCommand = null;
		var _loc4_:ViewEvent = null;
		if (Cursor.name == "") {
			return;
		}
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		_loc3_ = Command.getInstance().farmCommand;
		this._shengchanAnimal = cast param1.currentTarget;
		switch (Cursor.name) {
			case "Cursor_ShengChan":
				if (Reflect.field(this._shengchanAnimal.data, "status") == FarmData.ANIMAL_DAICHAN) {
					this.startShengChanDrag();
					return;
				}
				if (Reflect.field(this._shengchanAnimal.data, "status") == FarmData.ANIMAL_SHOUHUO) {
					if (_loc3_.playShouHuoAnimation) {
						return;
					}
					_loc3_.ShouHuo(As3.intOf(Reflect.field(cast(param1.currentTarget, Animal).data, "serial")), 2);
					return;
				}
				_loc3_.ShengChan(As3.intOf(Reflect.field(this._shengchanAnimal.data, "serial")));
				return;
			case "Cursor_ShouHuoAll":
				if (!this.mainData.me) {
					return;
				}
				if (_loc3_.playShouHuoAnimation) {
					return;
				}
				_loc3_.ShouHuo(As3.intOf(Reflect.field(cast(param1.currentTarget, Animal).data, "serial")), 2, true);
				return;
			case "Cursor_Theft":
				if (Reflect.field(this._shengchanAnimal.data, "status") == FarmData.ANIMAL_DAICHAN) {
					this.startShengChanDrag();
					return;
				}
				_loc3_.ShengChan(As3.intOf(Reflect.field(this._shengchanAnimal.data, "serial")));
				return;
			case "CursorTool":
				_loc3_.useTools(As3.floatOf(Reflect.field(this._shengchanAnimal.data, "serial")), Cursor.cursorArgument);
			case "Cursor_ClearBB":
				if (Reflect.field(this._shengchanAnimal.data, "status") == FarmData.ANIMAL_SHENGCHAN) {
					return;
				}
				_loc4_ = new ViewEvent(FarmData.BEAT_ANIMAL);
				_loc4_.data = Reflect.field(this._shengchanAnimal.data, "serial");
				ViewControl.getInstance().dispatchEvent(_loc4_);
			case "Cursor_Donate":
				DonateAnimalCommand.getInstance().donateAnimal(this._shengchanAnimal);
		}
		param1.stopPropagation();
	}

	// Pasturelands.as:267-284（cleanFarmland——清场：numChildren 双打点
	// + 动物监听摘三件套 + destory + animalArray 清空 +
	// AnimalManager.clearAll）
	private function cleanFarmland():Void {
		var _loc2_:Animal = null;
		Debug.log(this.numChildren);
		var _loc1_:Float = 0;
		while (_loc1_ < this.animalArray.length) {
			_loc2_ = cast As3.arrAt(this.animalArray, As3.intOf(_loc1_));
			if (_loc2_ != null) {
				_loc2_.removeEventListener(MouseEvent.ROLL_OVER, this.onAnimalMouseOver);
				_loc2_.removeEventListener(MouseEvent.ROLL_OUT, this.onAnimalMouseOut);
				_loc2_.removeEventListener(MouseEvent.CLICK, this.onAnimalClick);
				_loc2_.destory();
			}
			_loc1_++;
		}
		this.animalArray = [];
		Debug.log(this.numChildren);
		AnimalManager.getInstance().clearAll();
	}

	// Pasturelands.as:286-300（onViewWhistle——viewWhistleData 真值 →
	// 牧笛三件套 start，否则 clear）
	private function onViewWhistle(param1:Event):Void {
		var _loc2_:Dynamic = this.toolData.viewWhistleData;
		var _loc3_:WhistleManager = WhistleManager.getInstance();
		if (As3.truthy(_loc2_)) {
			_loc3_.setWhistleData(_loc2_);
			_loc3_.setAnimal(this.animalArray);
			_loc3_.start();
		} else {
			_loc3_.clear();
		}
	}

	// Pasturelands.as:302-317（sortFunction——y 三路比较；原文未被调用
	// （死代码——sortOn 替代），逐字保留）
	private function sortFunction(param1:Dynamic, param2:Dynamic):Float {
		if (param1.y > param2.y) {
			return 1;
		}
		if (param1.y < param2.y) {
			return -1;
		}
		if (param1.y == param2.y) {
			return 0;
		}
		return 0;
	}

	// Pasturelands.as:319-322（navigateClick——setExpressUser 直通）
	private function navigateClick(param1:Event):Void {
		Command.getInstance().mainCommand.setExpressUser(this.mainData.currentUser);
	}

	// Pasturelands.as:324-341（closeMP——mpData 清 + 冒泡表停链 +
	// mpAnimal 非生产态 mov 复位 + toolData.mpData 清）
	private function closeMP(param1:TimerEvent):Void {
		this.mainData.mpData = null;
		this._hideMPTime.removeEventListener(TimerEvent.TIMER_COMPLETE, this.closeMP);
		this._hideMPTime.stop();
		if (As3.truthy(this.mpAnimal)) {
			if (As3.truthy(this.mpAnimal.data) && Reflect.field(this.mpAnimal.data, "status") != FarmData.ANIMAL_SHENGCHAN) {
				this.mpAnimal.mov();
			}
			this.mpAnimal = null;
		}
		if (As3.truthy(this.toolData.mpData)) {
			this.toolData.mpData = null;
		}
	}

	// Pasturelands.as:343-357（onSort——深度排序：animalArray 副本 +
	// hunter 并入 + y 数值升序 + 逐个 addChild 提顶）
	private function onSort(param1:TimerEvent = null):Void {
		var _loc2_:Array<Dynamic> = this.animalArray.concat([]);
		if (As3.truthy(this.hunter)) {
			_loc2_.push(this.hunter);
		}
		_loc2_.sort(function(a:Dynamic, b:Dynamic):Int {
			var ay:Float = As3.floatOf(a.y);
			var by:Float = As3.floatOf(b.y);
			if (ay < by) {
				return -1;
			}
			if (ay > by) {
				return 1;
			}
			return 0;
		});
		var _loc3_:Float = 0;
		while (_loc3_ < _loc2_.length) {
			var child:Dynamic = As3.arrAt(_loc2_, As3.intOf(_loc3_));
			if (child != null) {
				addChild(child);
			}
			_loc3_++;
		}
	}

	// Pasturelands.as:359-399（onAnimalMouseOver——拖拽中早退 + TIP_SHOW
	// AnimalInfo + CursorTool/Donate 滤镜 + ShengChan/Theft 且 status==3
	// → 滤镜+光标滤镜 + ClearBB/waitingShengChan/feeding 早退 +
	// 非生产态 stopMov）
	private function onAnimalMouseOver(param1:MouseEvent):Void {
		if (this._dragAnimal) {
			return;
		}
		this._targetAnimal = cast param1.currentTarget;
		if (this._targetAnimal == null) {
			return;
		}
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_SHOW);
		_loc2_.tipType = "AnimalInfo";
		_loc2_.tipArgument = this._targetAnimal;
		ViewControl.getInstance().dispatchEvent(_loc2_);
		param1.stopPropagation();
		if (Cursor.name == "CursorTool" || Cursor.name == "Cursor_Donate") {
			this._targetAnimal.filters = cast MainData.rollOverFilter;
		}
		if (Cursor.name == "Cursor_ShengChan" || Cursor.name == "Cursor_Theft") {
			if (Reflect.field(this._targetAnimal.data, "status") == 3) {
				this._targetAnimal.filters = cast MainData.rollOverFilter;
				if (Cursor.currentCursor != null) {
					Cursor.currentCursor.setCursorFilter();
				}
			}
		}
		if (Cursor.name == "Cursor_ClearBB") {
			return;
		}
		if (this._targetAnimal.waitingShengChan) {
			return;
		}
		if (this._targetAnimal.feeding) {
			return;
		}
		if (Reflect.field(this._targetAnimal.data, "status") != FarmData.ANIMAL_SHENGCHAN) {
			this._targetAnimal.stopMov();
		}
	}

	// Pasturelands.as:401-433（removeAnimal——animalData serial 槽位置
	// null + host animal1/2 自减（窝/棚分流）+ 阵列命中 → 监听摘 +
	// delayDestory + data=null）
	public function removeAnimal(param1:Animal):Void {
		var _loc4_:Animal = null;
		if (param1 == null || param1.data == null) {
			return;
		}
		var _loc2_:Array<Dynamic> = this.mainData.animalData;
		_loc2_[As3.intOf(Reflect.field(param1.data, "serial"))] = null;
		if (GetCropID.getHouse(Reflect.field(param1.data, "cId")) == "窝") {
			Reflect.setField(this.mainData.host, "animal1", As3.floatOf(Reflect.field(this.mainData.host, "animal1")) - 1);
		} else {
			Reflect.setField(this.mainData.host, "animal2", As3.floatOf(Reflect.field(this.mainData.host, "animal2")) - 1);
		}
		var _loc3_:Int = 0;
		while (_loc3_ < this.animalArray.length) {
			_loc4_ = cast As3.arrAt(this.animalArray, _loc3_);
			if (_loc4_ != null && As3.truthy(_loc4_.data) && Reflect.field(_loc4_.data, "serial") == Reflect.field(param1.data, "serial")) {
				_loc4_.removeEventListener(MouseEvent.ROLL_OVER, this.onAnimalMouseOver);
				_loc4_.removeEventListener(MouseEvent.ROLL_OUT, this.onAnimalMouseOut);
				_loc4_.removeEventListener(MouseEvent.MOUSE_DOWN, this.onAnimalClick);
				_loc4_.delayDestory();
				_loc4_.data = null;
				break;
			}
			_loc3_++;
		}
	}

	// Pasturelands.as:435-499（onMPTimer——冒泡：toolData.mpData 在 →
	// 首个有 data 动物 + info 台词，否则随机动物；status!=4 → 台词 +
	// getBounds 顶点 y-10 + mainData.mpData{talkInfo,vx,vy} + stopMov +
	// 5s Timer 单次 closeMP）
	private function onMPTimer(param1:Event):Void {
		var _loc2_:Float = Math.NaN;
		var _loc3_:String = null;
		var _loc5_:Float = Math.NaN;
		var _loc6_:Float = Math.NaN;
		var _loc7_:String = null;
		var _loc8_:Float = Math.NaN;
		var _loc9_:Float = Math.NaN;
		if (this.animalArray.length == 0) {
			return;
		}
		if (this.toolData.mpData != null) {
			_loc5_ = 0;
			_loc6_ = 0;
			while (_loc6_ < this.animalArray.length) {
				var scan:Animal = cast As3.arrAt(this.animalArray, As3.intOf(_loc6_));
				if (scan != null && As3.truthy(scan.data)) {
					_loc5_ = _loc6_;
					break;
				}
				_loc6_++;
			}
			_loc2_ = _loc5_;
			_loc3_ = Reflect.field(this.toolData.mpData, "info");
		} else {
			_loc2_ = Math.floor(Math.random() * this.animalArray.length);
		}
		if (!As3.truthy(As3.arrAt(this.animalArray, As3.intOf(_loc2_)))) {
			return;
		}
		var _loc4_:Animal = cast As3.arrAt(this.animalArray, As3.intOf(_loc2_));
		this.mpAnimal = _loc4_;
		if (As3.truthy(_loc4_.data) && Reflect.field(_loc4_.data, "status") != 4) {
			// `_loc3_ || GetCropID...` 是 AS3 动态真值短路取值（空串亦假）——
			// As3.or 通道（As3.hx:32）
			_loc7_ = cast As3.or(_loc3_, GetCropID.getAnimalSound(As3.floatOf(Reflect.field(_loc4_.data, "cId"))));
			_loc8_ = _loc4_.x;
			_loc9_ = _loc4_.y;
			if (_loc4_.numChildren > 0) {
				_loc9_ += _loc4_.getChildAt(0).getBounds(_loc4_).y - 10;
			}
			this.mainData.mpData = {
				"talkInfo": _loc7_,
				"vx": _loc8_,
				"vy": _loc9_
			};
			_loc4_.stopMov();
			if (As3.truthy(this._hideMPTime)) {
				this._hideMPTime.removeEventListener(TimerEvent.TIMER_COMPLETE, this.closeMP);
				this._hideMPTime.stop();
				this._hideMPTime = null;
			}
			this._hideMPTime = new Timer(5000, 1);
			this._hideMPTime.addEventListener(TimerEvent.TIMER_COMPLETE, this.closeMP);
			this._hideMPTime.start();
		}
	}

	// Pasturelands.as:501-513（onUpgradeStart——ResearchModel.getEnter
	// 置 true + productContent 隐 + 全动物隐）
	private function onUpgradeStart(param1:Event):Void {
		var _loc3_:Animal = null;
		ResearchModel.gi().getEnter = true;
		this._productContent.visible = false;
		var _loc2_:Float = 0;
		while (_loc2_ < this.animalArray.length) {
			_loc3_ = cast As3.arrAt(this.animalArray, As3.intOf(_loc2_));
			if (_loc3_ != null) {
				_loc3_.visible = false;
			}
			_loc2_++;
		}
	}

	// Pasturelands.as:515-546（stopAnimalMouseMove——拖拽落点判定：
	// hitTestPoint 窝/棚命中 → ShengChan + shengShanAnimal 存 +
	// delayMov + waitingShengChan=true，否则 waitingShengChan=false +
	// mov；末段 stopShengChanDrag + _dragAnimal=false）
	public function stopAnimalMouseMove():Void {
		var _loc1_:FarmCommand = null;
		var _loc2_:Point = null;
		if (As3.truthy(this._shengchanAnimal) && this._dragAnimal) {
			_loc1_ = Command.getInstance().farmCommand;
			_loc2_ = new Point(this._shengchanAnimal.x, this._shengchanAnimal.y);
			_loc2_ = this.localToGlobal(_loc2_);
			if (this._house1.hitTestPoint(_loc2_.x, _loc2_.y, true)
				&& GetCropID.getHouse(Reflect.field(this._shengchanAnimal.data, "cId")) == "窝") {
				_loc1_.ShengChan(As3.intOf(Reflect.field(this._shengchanAnimal.data, "serial")));
				LocalData.shengShanAnimal = this._shengchanAnimal;
				this._shengchanAnimal.delayMov();
				this._shengchanAnimal.waitingShengChan = true;
			} else if (this._house1.hitTestPoint(_loc2_.x, _loc2_.y, true)
				&& GetCropID.getHouse(Reflect.field(this._shengchanAnimal.data, "cId")) == "棚") {
				_loc1_.ShengChan(As3.intOf(Reflect.field(this._shengchanAnimal.data, "serial")));
				LocalData.shengShanAnimal = this._shengchanAnimal;
				this._shengchanAnimal.delayMov();
				this._shengchanAnimal.waitingShengChan = true;
			} else {
				this._shengchanAnimal.waitingShengChan = false;
				this._shengchanAnimal.mov();
			}
			this.stopShengChanDrag();
			this._dragAnimal = false;
		}
	}

	// Pasturelands.as:548-570（setFarmland——排场：productContent/
	// reclaimButton/house1 挂 + house1 x326 y253 name house1 双鼠标关 +
	// animalData 驱动 addAnimal 并入 + trace 动物数目 + onSort +
	// sortTimer(1000) 起 + stage MOUSE_UP/ROLL_OUT 监听）
	private function setFarmland():Void {
		addChild(this._productContent);
		if (this.reclaimButton != null) {
			addChild(this.reclaimButton);
		}
		addChild(this._house1);
		this._house1.x = 326;
		this._house1.y = 253;
		this._house1.name = "house1";
		this._house1.mouseChildren = false;
		this._house1.mouseEnabled = false;
		this._animalData = this.mainData.animalData;
		this.animalArray = this.animalArray.concat(this.addAnimal(this._animalData));
		trace("动物数目：" + this.animalArray.length);
		this.onSort();
		if (!As3.truthy(this.sortTimer)) {
			this.sortTimer = new Timer(1000);
			this.sortTimer.addEventListener(TimerEvent.TIMER, this.onSort);
		}
		this.sortTimer.start();
		if (this.stage != null) {
			this.stage.addEventListener(MouseEvent.MOUSE_UP, this.onMouseUp);
			this.stage.addEventListener(MouseEvent.ROLL_OUT, this.onMouseUp);
		}
	}

	// Pasturelands.as:572-576（onMouseUp——stopAnimalMouseMove +
	// stopPropagation）
	private function onMouseUp(param1:MouseEvent):Void {
		this.stopAnimalMouseMove();
		param1.stopPropagation();
	}

	// Pasturelands.as:578-613（animalShengChan——serial 命中动物 data
	// 写入 + waitingShengChan=false + ROLL 双弱监听补挂 + y 出生产区
	// 重随机落位；animalData 同 serial 槽位覆盖；末段派 check_do）
	private function animalShengChan(param1:Event):Void {
		var _loc6_:Animal = null;
		var _loc2_:Dynamic = this.mainData.animalShengChanData;
		var _loc3_:Int = 0;
		while (_loc3_ < this.animalArray.length) {
			var scanA:Animal = cast As3.arrAt(this.animalArray, _loc3_);
			if (scanA != null && As3.truthy(scanA.data) && Reflect.field(scanA.data, "serial") == Reflect.field(_loc2_, "serial")) {
				_loc6_ = scanA;
				_loc6_.data = _loc2_;
				_loc6_.waitingShengChan = false;
				_loc6_.addEventListener(MouseEvent.ROLL_OVER, this.onAnimalMouseOver, false, 0, true);
				_loc6_.addEventListener(MouseEvent.ROLL_OUT, this.onAnimalMouseOut, false, 0, true);
				if (_loc6_.y > this.shengChanRect.y + this.shengChanRect.height) {
					_loc6_.x = this.shengChanRect.x + Math.random() * this.shengChanRect.width;
					_loc6_.y = this.shengChanRect.y + Math.random() * this.shengChanRect.height;
				}
				break;
			}
			_loc3_++;
		}
		var _loc4_:Array<Dynamic> = this.mainData.animalData;
		var _loc5_:Int = 0;
		while (_loc4_ != null && _loc5_ < _loc4_.length) {
			if (As3.truthy(As3.arrAt(_loc4_, _loc5_)) && Reflect.field(As3.arrAt(_loc4_, _loc5_), "serial") == Reflect.field(_loc2_, "serial")) {
				_loc4_[_loc5_] = _loc2_;
				break;
			}
			_loc5_++;
		}
		ViewControl.getInstance().dispatchEvent(new Event("check_do"));
	}

	// Pasturelands.as:615-620（addNewAnimal——animalAddArray 并入 +
	// AnimalManager.animals 写入）
	private function addNewAnimal(param1:Event):Void {
		var _loc2_:Array<Dynamic> = this.mainData.animalAddArray;
		this.animalArray = this.animalArray.concat(this.addAnimal(_loc2_));
		AnimalManager.getInstance().animals = this.animalArray;
	}

	// Pasturelands.as:622-650（onAnimalMouseOut——拖拽中早退 + filters
	// 清 + cancelCursorFilter + TIP_HIDE + ClearBB/waiting/feeding 早退
	// + 非生产态 mov）
	private function onAnimalMouseOut(param1:MouseEvent):Void {
		if (this._dragAnimal) {
			return;
		}
		this._targetAnimal = cast param1.currentTarget;
		if (this._targetAnimal == null) {
			return;
		}
		this._targetAnimal.filters = null;
		if (Cursor.currentCursor != null) {
			Cursor.currentCursor.cancelCursorFilter();
		}
		var _loc2_:TipEvent = new TipEvent(TipEvent.TIP_HIDE);
		ViewControl.getInstance().dispatchEvent(_loc2_);
		param1.stopPropagation();
		if (Cursor.name == "Cursor_ClearBB") {
			return;
		}
		if (this._targetAnimal.waitingShengChan) {
			return;
		}
		if (this._targetAnimal.feeding) {
			return;
		}
		if (Reflect.field(this._targetAnimal.data, "status") != FarmData.ANIMAL_SHENGCHAN) {
			this._targetAnimal.mov();
		}
	}

	// Pasturelands.as:652-675（stopShengChanDrag——stopDrag + TIP_HIDE +
	// dragArea 隐帧1 + dragArrow 帧1摘除 + me → Cursor_ShengChan 否则
	// Cursor_Theft + useDrag=false）
	private function stopShengChanDrag():Void {
		var _loc1_:TipEvent = null;
		if (this._shengchanAnimal != null) {
			this._shengchanAnimal.stopDrag();
			this._shengchanAnimal = null;
			_loc1_ = new TipEvent(TipEvent.TIP_HIDE);
			ViewControl.getInstance().dispatchEvent(_loc1_);
			if (this.dragArea != null) {
				this.dragArea.visible = false;
				this.dragArea.gotoAndStop(1);
			}
			if (this.dragArrow != null) {
				this.dragArrow.gotoAndStop(1);
				if (this.dragArrow.parent == this) {
					removeChild(this.dragArrow);
				}
			}
			if (this.mainData.me) {
				Cursor.setCursor("Cursor_ShengChan");
			} else {
				Cursor.setCursor("Cursor_Theft");
			}
			Cursor.useDrag = false;
		}
	}

	// Pasturelands.as:677-698（onHunterChange——used==1 → 无猎人新建
	// Hunter + mpXml 空补载 + RSLManager.requestClass 回补 addHunter；
	// 否则猎人在身摘除 clear 置 null）
	private function onHunterChange(param1:Event):Void {
		var _loc2_:Dynamic = this.mainData.hunter;
		if (Reflect.field(_loc2_, "used") == 1) {
			if (!As3.truthy(this.hunter)) {
				this.hunter = new Hunter();
				if (GetCropID.mpXmlIsNull() && GetCropID._loading == false) {
					GetCropID.getMPXMl();
				}
			}
			RSLManager.getInstance().requestClass("Hunter_" + Reflect.field(this.mainData.hunter, "id"), this.addHunter,
				Reflect.field(MainCommand.getModule2Url("hunter"), "url") + "h_" + Reflect.field(this.mainData.hunter, "id") + ".swf");
		} else if (As3.truthy(this.hunter) && contains(this.hunter)) {
			removeChild(this.hunter);
			this.hunter.clear();
			this.hunter = null;
		}
	}

	// Pasturelands.as:700-704（animalChange——清场+重排）
	private function animalChange(param1:ModelEvent):Void {
		this.cleanFarmland();
		this.setFarmland();
	}

	// Pasturelands.as:706-710（onRollOut——useSystem(false) +
	// TipControl.hide）
	private function onRollOut(param1:MouseEvent):Void {
		Cursor.useSystem(false);
		TipControl.hide();
	}

	// Pasturelands.as:712-732（animalNextStatus——serial 命中 data 写入；
	// status==SHENGCHAN → 生产区随机落位）
	private function animalNextStatus(param1:Event):Void {
		var _loc4_:Animal = null;
		var _loc2_:Dynamic = this.mainData.nextStatusAnimal;
		var _loc3_:Int = 0;
		while (_loc3_ < this.animalArray.length) {
			var scanN:Animal = cast As3.arrAt(this.animalArray, _loc3_);
			if (scanN != null && As3.truthy(scanN.data) && Reflect.field(scanN.data, "serial") == Reflect.field(_loc2_, "serial")) {
				_loc4_ = scanN;
				_loc4_.data = _loc2_;
				if (Reflect.field(_loc2_, "status") == FarmData.ANIMAL_SHENGCHAN) {
					_loc4_.x = this.shengChanRect.x + Math.random() * this.shengChanRect.width;
					_loc4_.y = this.shengChanRect.y + Math.random() * this.shengChanRect.height;
				}
				return;
			}
			_loc3_++;
		}
	}

	// Pasturelands.as:734-762（animalShouHuo——index 命中动物监听摘
	// 三件套（MOUSE_DOWN 家族）+ farmOperate{ text:"收获成功", type:
	// "animal", serial, me, t:600} + delayDestory + data=null；
	// animalData[index] 置 null）
	private function animalShouHuo(param1:Event):Void {
		var _loc5_:Animal = null;
		var _loc2_:Float = this.mainData.animalShouHuoIndex;
		var _loc3_:Int = 0;
		while (_loc3_ < this.animalArray.length) {
			_loc5_ = cast As3.arrAt(this.animalArray, _loc3_);
			if (_loc5_ != null && As3.truthy(_loc5_.data) && Reflect.field(_loc5_.data, "serial") == _loc2_) {
				_loc5_.removeEventListener(MouseEvent.ROLL_OVER, this.onAnimalMouseOver);
				_loc5_.removeEventListener(MouseEvent.ROLL_OUT, this.onAnimalMouseOut);
				_loc5_.removeEventListener(MouseEvent.MOUSE_DOWN, this.onAnimalClick);
				this.farmData.farmOperate = {
					"text": "收获成功",
					"type": "animal",
					"serial": Reflect.field(_loc5_.data, "serial"),
					"me": this.mainData.me,
					"t": 600
				};
				_loc5_.delayDestory();
				_loc5_.data = null;
				break;
			}
			_loc3_++;
		}
		var _loc4_:Array<Dynamic> = this.mainData.animalData;
		if (_loc4_ != null) {
			_loc4_[As3.intOf(_loc2_)] = null;
		}
	}

	// Pasturelands.as:764-783（startShengChanDrag——stopMov + setState(5)
	// + startDrag + useSystem/useDrag 开 + HouseTip 素材懒建 x488 y180 +
	// dragArea 显帧播 + dragArrow 帧播挂身 + Mouse.hide +
	// _dragAnimal=true）
	private function startShengChanDrag():Void {
		this._shengchanAnimal.stopMov();
		this._shengchanAnimal.setState(5);
		this._shengchanAnimal.startDrag();
		Cursor.useSystem(true);
		Cursor.useDrag = true;
		if (!As3.truthy(this.dragArrow)) {
			this.dragArrow = cast MaterialLib.getInstance().getMaterial("HouseTip");
			if (this.dragArrow != null) {
				this.dragArrow.x = 488;
				this.dragArrow.y = 180;
			}
		}
		if (this.dragArea != null) {
			this.dragArea.visible = true;
			this.dragArea.gotoAndPlay(1);
		}
		if (this.dragArrow != null) {
			this.dragArrow.gotoAndPlay(1);
			addChild(this.dragArrow);
		}
		Mouse.hide();
		this._dragAnimal = true;
	}

	// Pasturelands.as:785-800（farmOperate——mouseE 落点开
	// FarmOperateFloating 浮动）
	private function farmOperate(param1:String):Void {
		var _loc3_:Float = Math.NaN;
		var _loc4_:Float = Math.NaN;
		var _loc2_:FarmOperateFloating = new FarmOperateFloating();
		_loc2_.text = param1;
		if (As3.truthy(this.mouseE)) {
			_loc3_ = this.mouseE.stageX;
			_loc4_ = this.mouseE.stageY;
			_loc2_.x = _loc3_;
			_loc2_.y = _loc4_;
			mc.view.main.floating.Float.open(_loc2_);
			this.mouseE = null;
		}
	}

	// Pasturelands.as:802-809（onRollOver——useSystem(true) +
	// reclaim_btn → TipControl MouseTip "转到农场"）
	private function onRollOver(param1:MouseEvent):Void {
		Cursor.useSystem(true);
		if (param1.currentTarget != null && param1.currentTarget.name == "reclaim_btn") {
			TipControl.show("MouseTip", "转到农场");
		}
	}

	// Pasturelands.as:811-856（addAnimal——阵列构建：status!=SHENGCHAN
	// → addPackAnimal 闸鼠标位（用后清闸）/否则 movRect 随机面，
	// SHENGCHAN → shengChanRect 随机面；index=animalArray.length+i +
	// data 写入 + ROLL_OVER/ROLL_OUT/MOUSE_DOWN 监听；末段
	// AnimalManager.animals 写入返回阵列）
	private function addAnimal(param1:Array<Dynamic>):Array<Dynamic> {
		var _loc4_:Float = Math.NaN;
		var _loc5_:Animal = null;
		var _loc2_:Array<Dynamic> = [];
		var _loc3_:Float = 0;
		while (param1 != null && _loc3_ < param1.length) {
			var entry:Dynamic = As3.arrAt(param1, As3.intOf(_loc3_));
			if (As3.truthy(entry)) {
				_loc4_ = As3.floatOf(Reflect.field(entry, "status"));
				_loc5_ = new Animal();
				_loc5_.type = Reflect.field(entry, "cId");
				addChild(_loc5_);
				_loc5_.setMoveRect(this.movRect);
				if (_loc4_ != FarmData.ANIMAL_SHENGCHAN) {
					if (MainData.addPackAnimal) {
						_loc5_.x = this.mouseX;
						_loc5_.y = this.mouseY;
						MainData.addPackAnimal = false;
					} else {
						_loc5_.x = this.movRect.x + Math.floor(Math.random() * this.movRect.width);
						_loc5_.y = this.movRect.y + Math.floor(Math.random() * this.movRect.height);
					}
				} else {
					_loc5_.x = this.shengChanRect.x + Math.floor(Math.random() * this.shengChanRect.width);
					_loc5_.y = this.shengChanRect.y + Math.floor(Math.random() * this.shengChanRect.height);
				}
				_loc5_.index = this.animalArray.length + _loc3_;
				_loc5_.data = entry;
				_loc5_.addEventListener(MouseEvent.ROLL_OVER, this.onAnimalMouseOver);
				_loc5_.addEventListener(MouseEvent.ROLL_OUT, this.onAnimalMouseOut);
				_loc5_.addEventListener(MouseEvent.MOUSE_DOWN, this.onAnimalClick);
				_loc2_.push(_loc5_);
			}
			_loc3_++;
		}
		AnimalManager.getInstance().animals = _loc2_;
		return _loc2_;
	}
}
