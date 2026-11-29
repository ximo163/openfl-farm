package mc.view.farm.research;

import com.adobe.utils.StringUtil;
import common.CommonData;
import common.INI;
import common.LocalData;
import common.MaterialLib;
import mc.control.Command;
import mc.control.ViewControl;
import mc.events.WindowEvent;
import mc.fBridge.EventRecorder;
import mc.model.MData;
import mc.model.MainData;
import mc.model.ModelEvent;
import mc.view.common.BaseWindow;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import mc.view.main.cursor.Cursor;
import mc.view.main.tip.TipControl;
import mc.view.main.window.shop.ShopTinWindow;
import mc.view.main.windowControl.WControl;
import mc.view.main.windowControl.WindowClassLib;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.filters.GlowFilter;
import openfl.net.URLRequest;
import openfl.text.TextField;
import shim.As3;
import shim.ClipProps;

/**
 * mc.view.farm.Research.ResearchWin —— ResearchWin.as 逐句对应
 * （issue #91 implement 充真身）。科研所主窗 1370 loc：窝/棚科研槽排布
 * （researching 素材 + lastTime 倒计时 setInterval）、科研动物目录翻页
 * （researchItem 素材 + prev/next 缓动）、沙漏工具箱（UpdataDenTool）、
 * 租用槽位升级链（needNextNum/reclaimPay/setNextDate）。显示链逐字。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchWin.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 * PORT-NOTE(初值回填)：researchingAry（:73 ctor 建空数组）与
 * zuyongBtnVisible/blurs/addNum（:42/:66/:46 字段初始化器）在
 * Type.createEmptyInstance 真空实例上不执行——各消费点懒初始化
 * （`if(this.researchingAry == null) this.researchingAry = []` 等），
 * 生产真 ctor 路径初始化器先跑、懒行恒不触发，行为与原文零差
 * （ResearchModel fr 同款先例）。hourglassID/_speedID/_speedType/
 * _speedBox/nowClickName 原文是**无初值 int 声明**——AS3 int 零值 0，
 * Haxe Int 在 eval 未赋值是 null（`== 0` 判式遇 null 掷
 * "Invalid operation"），字段声明处显式落 0 对齐 AS3 零值语义
 * （vacuum 实例上测试逐槽注入，不依赖零值）。
 * PORT-NOTE(初值回填 _model)：ctor :82 `_model = ResearchModel.gi()`，
 * 真空实例 _model 为 null——测试注入真空 ResearchModel 驱动可测面
 * （UPDATA_DEN 监听落注入件）；未注入的消费点（setTimeDown 的
 * endTimeDate、useHourGlassHandler 的 setHGNum、setNextDate 间接受众）
 * 懒落 gi() 单例——读到的槽数据与注入件是**同一引用**（测试经
 * `rm.UpdataW2 = [...]` setter 落 _updataW2 backing、本类读出同数组
 * 元素写改写），端到端钉点不变；注入路径（非 null）懒行恒不触发，
 * 生产真 ctor 已先赋 gi() 同值，行为零差。
 * PORT-NOTE(closeHandler 覆写形态，:1026-1036)：原文
 * `override protected function closeHandler`——本仓 Haxe 基类
 * BaseWindow.closeHandler 是 private 静态绑定（#87 窗口框架片的
 * AS3-private 等价决策，见其类头），override 编译不过；落
 * `@:access` 私有调用助手链：本类 closeHandlerResearch 逐字翻原
 * override 体（七条 removeEventListener + 调基类本体），原文各调用
 * 点（closeAll/updateDenShedSuccess/closeClick）改指本方法。AS3 侧
 * 这些点调的就是覆写体本身，无虚表语义差——除非外部经基类引用触
 * 发 closeHandler：BaseWindow._closeButtonClickBase 的自派 CLOSE
 * 收口在原版会多走覆写的七条摘监听、本仓不走（窗口重开时监听重
 * 挂——useWeakReference true 的重挂幂等，行为面差仅在关闭后残留
 * 监听对真空 model 的弱引用，无观测出口）。偏差候选，见回报。
 * PORT-NOTE(setTimeout 参数闸，:883-887)：原文
 * `setTimeout(function(){...},2500)` 闭包内访
 * `researchingAry[_speedID].timeTxt`（:885——filters 置空 []）——
 * vacuum 实例 timeTxt 未注入时 openfl filters 写抛错。原文无闸
 * （生产链该槽必有 timeTxt——setStatus :1127 恒在）；等价保原形的
 * 落法是闭包内加 `As3.childOf(...) != null` 存在闸：生产路径
 * timeTxt 恒在非 null（闸恒过、行为零差），vacuum 缺注入路径静默
 * 跳过（原 Flash 上该路径不存在——2500ms 后真空窗早已不在测试
 * 现场，eval 单测不 sleep 根本等不到触发）。enterframe 本体
 * （:534-547）照原文无闸直读——生产 ecode 0 路径 :882 挂帧前
 * timeTxt 必在（:884 同源 setTimeout 闭包写它），测试不 tick
 * ENTER_FRAME 不会触发。
 * PORT-NOTE(doing 挂摘直通)：:882 `this._theBox.doing.addEventListener
 * (ENTER_FRAME,this.enterframe)` 经 As3.childOf 取具名 doing 子件
 * （真空实例测试注入带 doing 假件——write-tests 注释 :282-283 明示
 * 原文逐字即过、不需要 null 闸降级）。
 * PORT-NOTE(sortOn "@attr")：AS3 的 Array.sortOn("@houseLv",
 * Array.NUMERIC) 作用在 XML 元素数组上——"@houseLv" 前缀是 E4X
 * 属性寻径（取属性数值序）；Haxe 无此语义，手译为比较器
 * `floatOf(a.get("houseLv"))` 升降序原地排（无 STABLE 标志——AS3
 * sortOn 本就不保证稳定，等值序未定义照抄）。两段 sortOn 连排
 * （:322-323 houseLv 后 cLevel）后键覆盖前键是原文语义照抄。
 * PORT-NOTE(for-each XML)：`_loc3_.animal` 是 E4X XMLList 遍历——
 * 手译 iniNormalize + elementsNamed("animal") 迭代（GetCropID/
 * FarmCommand 同款元件，类尾私有助手）。
 * PORT-NOTE(addGiftWin 装载)：原版 `new Loader()` 远程拉
 * updataDen swf（INI.data.updataDen.@url——mc_main.php:112
 * `module/mc/main/updateDen/updataDen_v_7.swf`）→ shim.LocalSwfLoader
 * 本地化映射（CLAUDE.md 铁规：Loader.load 远程 swf 统一走
 * Assets.getLibrary，映射只写在加载器对应类）。winComplete 的
 * `_lib.push(param1.currentTarget.applicationDomain)`（:620）
 * 把装载域推进 MaterialLib——LocalSwfLoader 完成路径已在
 * contentLoaderInfo 补 applicationDomain=currentDomain，素材
 * 符号（UpdataDenMainBox/researchItem/researching/UpdataDenTool）
 * 须经MaterialLib 注册类表可查：绑定名直查 Assets 库域不在
 * MaterialLib._materialArray 里，getMaterial 返 null——素材绑定
 * 段（本地化资产库注册）是资产片既有通道，本类只照抄 push/get
 * 原形态。
 * PORT-NOTE(E4X 属性算术)：`_loc9_[_loc7_].@researchCost` 进
 * htmlText 拼接（:361/:462）——AS3 XMLList 字符串化；缺失属性
 * 空串（attrStr 助手）。`Number(@cost)`/`Number(@researchTime)`
 * 数值化经 As3.floatOf（缺失 → NaN——原文同）。`@iscoinexp == 1`
 * 的 XMLList==int 宽松等值 → As3.eqString 数值 coercion 通道
 * （eqString(属性串,"1")——属性恒字符串直比，缺失 null → false，
 * 与原文空 XMLList==1 false 同）。
 * PORT-NOTE(const 实例读 → 静态读)：原文经 `this._model.contentNum/
 * openResearchSize`（:1010/:1014/:1154/:1158/:1168/:1204/:1228）与
 * `ResearchModel.gi().tinPro`（:525）按**实例**读 const——AS3 实例
 * const 实例/静态读面无差；本仓 ResearchModel.hx 已按 CLAUDE.md 铁规
 * 落 static final（其类头 PORT-NOTE），Haxe 静态字段不可经实例访问，
 * 读取侧落 `ResearchModel.contentNum/openResearchSize/tinPro` 静态形，
 * 值同一共享不可变、行为零差。
 * PORT-NOTE(_loc5_ 死代码，:693-699/:721)：pastureResearchBackFn
 * 的 `_loc5_` 声明 int 未赋值（AS3 零值 0），`if(_loc5_ == 2)`
 * 恒 false 走 else——两分支**函数体完全相同**（`-1*Number(@cost)`
 * 入账）；:721/:742 在 dispatch 后把 UpdataWLevel/UpdataPLevel 读进
 * _loc5_ 再无消费（死写）。原样照抄，行为零差。
 */
@:keep
class ResearchWin extends BaseWindow {
	// ResearchWin.as:38-68（backing——私有字段声明族：createEmptyInstance
	// 真空注入须在类内存在（@:access 只解锁可见性不解锁存在性）；
	// int 字段显式落 0 见类头 PORT-NOTE）
	private var _ItemMcAry:Array<Dynamic>;
	private var researchingAry:Array<Dynamic>;
	private var zuyongBtnVisible:Bool = true;
	private var _denShed:String;
	private var addNum:Int = 1;
	private var _speedType:Int = 0;
	private var _model:ResearchModel;
	private var _canResearchAnimalDate:Array<Dynamic>;
	private var _theBox:MovieClip;
	private var hourglassID:Int = 0;
	private var _lib:MaterialLib;
	private var _speedBox:Int = 0;
	private var canResearchAnimal:Array<Dynamic>;
	private var _speedID:Int = 0;
	private var blurs:Int = 0;
	private var nowClickName:Int = 0;

	// ResearchWin.as:70-108（ctor(param1:String)——getEnter 首开 setUser
	// 复位、windowName=UPDATADEN_WINDOW、_model/_lib 取单例、七条
	// ResearchEvent 弱监听、ROLL_OVER 系统光标、addGiftWin 装载、
	// 窝/棚 OPEN_RESEARCH_WIN_WO/PENG 上报）
	public function new(param1:String) {
		var denShed:String = param1;
		this.researchingAry = new Array();
		if (ResearchModel.gi().getEnter) {
			Command.getInstance().mainCommand.setUser();
			ResearchModel.gi().getEnter = false;
		}
		super();
		this.windowName = MainData.UPDATADEN_WINDOW;
		this._denShed = denShed;
		this._model = ResearchModel.gi();
		this._lib = MaterialLib.getInstance();
		this.closeVisible = false;
		this.width = 0;
		this.height = 0;
		this.mode = true;
		this._model.addEventListener(ResearchEvent.UPDATA_DEN, this.updataDenHandler, false, 0, true);
		this._model.addEventListener(ResearchEvent.UPDATA_SHED, this.updataShedHandler, false, 0, true);
		this._model.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM_0, this.removeHourGlass, false, 0, true);
		this._model.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, this.updataHourGlassNumHandler, false, 0, true);
		this._model.addEventListener(ResearchEvent.UPDATEDENSHED_SUCESS, this.updateDenShedSuccess, false, 0, true);
		this._model.addEventListener(ResearchEvent.DENSHED_RESEARCH_CHANGE, this.researchItemButtonStatusm, false, 0, true);
		this._model.addEventListener(ResearchEvent.DENSHED_RESEARCH_ANIMAL, this.getResearchAnimalDate, false, 0, true);
		this.addEventListener(MouseEvent.ROLL_OVER, function(param1:MouseEvent):Void {
			Cursor.useSystem(true);
		});
		this.addGiftWin();
		if (this._denShed == "house1") {
			EventRecorder.recordSueecssEvent(EventRecorder.OPEN_RESEARCH_WIN_WO, 0, null, 1);
		} else {
			EventRecorder.recordSueecssEvent(EventRecorder.OPEN_RESEARCH_WIN_PENG, 0, null, 1);
		}
	}

	// ResearchWin.as:110-223（setPrevNextBtn——prev/next 翻页缓动：
	// contents.fx 目标位、ENTER_FRAME 1/5 趋近、到位按位置三态调
	// 按钮帧/mouseEnabled/buttonMode；到位后遍历 researchingAry 给
	// lastTime>0 且 setTime 空槽挂 setInterval(setTimeDown,1000,idx)。
	// 素材剪辑动态属性（fx/lastTime/setTime）经 ClipProps 侧表、
	// 时间轴具名子件（prevBtn/nextBtn/contents/Mask_mc）经
	// As3.childOf——三选一铁规）
	private function setPrevNextBtn(param1:MovieClip):Void {
		var prevBtnHandler:Dynamic = null;
		var nextBtnHandler:Dynamic = null;
		var moveenterframe:Dynamic = null;
		var _mc:MovieClip = param1;
		prevBtnHandler = function(param1:MouseEvent):Void {
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "contents"), MovieClip).removeEventListener(Event.ENTER_FRAME, moveenterframe);
			ClipProps.set(As3.childOf(_mc, "contents"), "fx",
				cast(As3.childOf(_mc, "contents"), MovieClip).x + cast(As3.childOf(_mc, "Mask_mc"), MovieClip).width);
			cast(As3.childOf(_mc, "contents"), MovieClip).addEventListener(Event.ENTER_FRAME, moveenterframe);
		};
		nextBtnHandler = function(param1:MouseEvent):Void {
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "contents"), MovieClip).removeEventListener(Event.ENTER_FRAME, moveenterframe);
			ClipProps.set(As3.childOf(_mc, "contents"), "fx",
				cast(As3.childOf(_mc, "contents"), MovieClip).x - cast(As3.childOf(_mc, "Mask_mc"), MovieClip).width);
			cast(As3.childOf(_mc, "contents"), MovieClip).addEventListener(Event.ENTER_FRAME, moveenterframe);
		};
		moveenterframe = function(param1:Event):Void {
			var _loc2_:Int = 0;
			var contents:MovieClip = cast As3.childOf(_mc, "contents");
			var prevBtn:MovieClip = cast As3.childOf(_mc, "prevBtn");
			var nextBtn:MovieClip = cast As3.childOf(_mc, "nextBtn");
			var maskMc:MovieClip = cast As3.childOf(_mc, "Mask_mc");
			contents.x = contents.x + (As3.floatOf(ClipProps.get(contents, "fx")) - contents.x) / 5;
			if (Math.abs(As3.floatOf(ClipProps.get(contents, "fx")) - contents.x) <= 1) {
				contents.x = As3.floatOf(ClipProps.get(contents, "fx"));
				if (contents.x > 0) {
					prevBtn.mouseEnabled = false;
					nextBtn.mouseEnabled = true;
					nextBtn.buttonMode = true;
					prevBtn.gotoAndStop(2);
					nextBtn.gotoAndStop(1);
				} else if (contents.x <= contents.width - maskMc.width) {
					prevBtn.buttonMode = true;
					prevBtn.mouseEnabled = true;
					nextBtn.mouseEnabled = false;
					prevBtn.gotoAndStop(1);
					nextBtn.gotoAndStop(2);
				} else {
					nextBtn.buttonMode = true;
					prevBtn.buttonMode = true;
					prevBtn.mouseEnabled = true;
					nextBtn.mouseEnabled = true;
					prevBtn.gotoAndStop(1);
					nextBtn.gotoAndStop(1);
				}
				contents.removeEventListener(Event.ENTER_FRAME, moveenterframe);
				_loc2_ = 0;
				while (_loc2_ < this.researchingAry.length) {
					if (As3.floatOf(ClipProps.get(this.researchingAry[_loc2_], "lastTime")) > 0) {
						if (ClipProps.get(this.researchingAry[_loc2_], "setTime") == null) {
							ClipProps.set(this.researchingAry[_loc2_], "setTime", 0);
						}
						if (ClipProps.get(this.researchingAry[_loc2_], "setTime") == 0) {
							var captured:Int = _loc2_;
							var self:ResearchWin = this;
							ClipProps.set(this.researchingAry[_loc2_], "setTime", com.qzone.qui.utils.FrameTimer.setInterval(function():Void {
								self.setTimeDown(captured);
							}, 1000));
						}
					}
					_loc2_++;
				}
			}
		};
		if (cast(As3.childOf(_mc, "contents"), MovieClip).x > 12.6) {
			cast(As3.childOf(_mc, "contents"), MovieClip).x = 12.6;
		}
		ClipProps.set(As3.childOf(_mc, "contents"), "fx", 0);
		if (cast(As3.childOf(_mc, "contents"), MovieClip).width > cast(As3.childOf(_mc, "Mask_mc"), MovieClip).width) {
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).buttonMode = true;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).mouseEnabled = true;
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).gotoAndStop(1);
		} else {
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).gotoAndStop(2);
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).visible = false;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).visible = false;
		}
		if (cast(As3.childOf(_mc, "contents"), MovieClip).x < cast(As3.childOf(_mc, "Mask_mc"), MovieClip).x) {
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).visible = true;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).visible = true;
			cast(As3.childOf(_mc, "nextBtn"), MovieClip).buttonMode = true;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).mouseEnabled = true;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).gotoAndStop(1);
		} else {
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).mouseEnabled = false;
			cast(As3.childOf(_mc, "prevBtn"), MovieClip).gotoAndStop(2);
		}
		cast(As3.childOf(_mc, "prevBtn"), MovieClip).removeEventListener(MouseEvent.CLICK, prevBtnHandler);
		cast(As3.childOf(_mc, "nextBtn"), MovieClip).removeEventListener(MouseEvent.CLICK, nextBtnHandler);
		cast(As3.childOf(_mc, "prevBtn"), MovieClip).addEventListener(MouseEvent.CLICK, prevBtnHandler);
		cast(As3.childOf(_mc, "nextBtn"), MovieClip).addEventListener(MouseEvent.CLICK, nextBtnHandler);
	}

	// ResearchWin.as:225-233（beginResearchClick——iscoinexp 非 1/2 才发
	// pastureResearch(0,@id,researchIndex,回包)）
	private function beginResearchClick(param1:MouseEvent):Void {
		this.nowClickName = As3.intOf(ClipProps.get(cast param1.currentTarget, "ID"));
		var _loc2_:Xml = cast this.canResearchAnimal[this.nowClickName];
		if (!(As3.eqString(_loc2_.get("iscoinexp"), "1") || As3.eqString(_loc2_.get("iscoinexp"), "2"))) {
			this._model.pastureResearch(0, As3.intOf(As3.parseInt(_loc2_.get("id"))), this._model.researchIndex, this.pastureResearchBackFn);
		}
	}

	// ResearchWin.as:235-244（toolBoxCloseClick——__tool__ 在列则摘
	// closeBtn 监听并 removeChild）
	private function toolBoxCloseClick(param1:MouseEvent = null):Void {
		var _loc2_:MovieClip = cast this.getChildByName("__tool__");
		if (As3.truthy(_loc2_)) {
			cast(As3.childOf(_loc2_, "closeBtn"), MovieClip).removeEventListener(MouseEvent.CLICK, this.toolBoxCloseClick);
			removeChild(_loc2_);
			_loc2_ = null;
		}
	}

	// ResearchWin.as:246-256（closeAll——toolBoxCloseClick + closeHandler
	// + 遍历清 researchingAry 各槽 setTime interval）
	//
	// closeHandler 指本类覆写等价体 closeHandlerResearch（类头
	// PORT-NOTE 覆写形态节）；clearInterval(null/0) 静默——真空实例
	// 槽件无 setTime 键时原文同样把 undefined 喂进 clearInterval
	// （Flash 静默无操作），FrameTimer.clear(null) 在 eval 会炸
	// （Dictionary.exists(null) 空引用）故落 null 闸——生产链
	// setStatus :1133 恒先赋真句柄，闸恒不触发。
	private function closeAll():Void {
		this.toolBoxCloseClick();
		this.closeHandlerResearch();
		var _loc1_:Int = 0;
		while (_loc1_ < this.researchingAry.length) {
			var id:Dynamic = ClipProps.get(this.researchingAry[_loc1_], "setTime");
			if (As3.truthy(id)) {
				com.qzone.qui.utils.FrameTimer.clearInterval(cast id);
			}
			_loc1_++;
		}
	}

	// ResearchWin.as:258-261
	private function updateDenShedSuccess(param1:ResearchEvent):Void {
		this.closeHandlerResearch();
	}

	// ResearchWin.as:263-491（setAnimalStatus——科研动物目录构建：
	// param1==1 窝侧（house "窝"）否则棚侧（house "棚"）；遍历 INI
	// animals.animal 滤 researchable==1，与 _model.getResearchAnimalDate
	// 按 cId 合档（cLevel/researchTime/researchCost/iscoinexp 互写），
	// iscoinexp 单档位（窝 1/棚 2）的档外（_loc10_/_loc15_ 死存——
	// 原文存而不用照抄），余 sortOn @houseLv 后 @cLevel 双排（后键
	// 覆盖见类头 PORT-NOTE）逐位建 researchItem 素材：x 排距、
	// houseLv>DenShedLevel → gotoAndStop(2)、iscoinexp 档 moneyIcon
	// 2 帧 "产物" 否则 "价值"、MaterialLoaderProxy 动物图标
	// （窝 setContent("1",id)/棚多三 false）、timeTxt 小时、goldTxt
	// researchCost、jiesuotxt 级窝/棚解锁、合档在 → levtxt 级 +
	// goldCutTxt（iscoinexp 窝侧 procreation*output*byproductprice/
	// cycle+"经验"、棚侧 *0.0001 toFixed(1)+"万金币"，否则
	// productprice）——公式逐字内联照抄；canResearchAnimal/
	// _canResearchAnimalDate 同步入档（不合档 push null）；
	// 尾调 setPrevNextBtn(_theBox.box)）
	private function setAnimalStatus(param1:Int):Void {
		var _loc2_:MaterialLoaderProxy = null;
		var _loc5_:MovieClip = null;
		var _loc6_:Dynamic = null;
		var _loc7_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:Array<Dynamic> = null;
		var _loc10_:Xml = null;
		var _loc11_:Xml = null;
		var _loc12_:Dynamic = null;
		var _loc13_:Dynamic = null;
		var _loc14_:Array<Dynamic> = null;
		var _loc15_:Xml = null;
		var _loc16_:Xml = null;
		var _loc17_:Dynamic = null;
		var _loc18_:Dynamic = null;
		var _loc19_:Float = Math.NaN;
		var _loc20_:String = null;
		var _loc3_:Xml = childNamed(iniNormalize(INI.getInstance().data), "animals");
		this.canResearchAnimal = new Array();
		this._canResearchAnimalDate = new Array();
		this._ItemMcAry = new Array();
		if (param1 == 1) {
			_loc9_ = new Array();
			if (_loc3_ != null) {
				for (_loc11_ in _loc3_.elementsNamed("animal")) {
					if (As3.eqString(_loc11_.get("researchable"), "1") && _loc11_.get("house") == "窝") {
						if (this._model.getResearchAnimalDate != null) {
							for (_loc12_ in this._model.getResearchAnimalDate) {
								if (As3.eqString(Reflect.field(_loc12_, "cId"), _loc11_.get("id"))) {
									_loc11_.set("cLevel", Std.string(Reflect.field(_loc12_, "cLevel")));
									_loc11_.set("researchTime", Std.string(Reflect.field(_loc12_, "researchtime")));
									if (As3.eqString(_loc11_.get("iscoinexp"), "1")) {
										Reflect.setField(_loc12_, "researchcost", 0);
										_loc11_.set("researchCost", "0");
									} else {
										_loc11_.set("researchCost", Std.string(Reflect.field(_loc12_, "researchcost")));
									}
									Reflect.setField(_loc12_, "iscoinexp", _loc11_.get("iscoinexp"));
									break;
								}
							}
						}
						if (As3.eqString(_loc11_.get("iscoinexp"), "1")) {
							_loc10_ = _loc11_;
						} else {
							_loc9_.push(_loc11_);
						}
					}
				}
			}
			sortOnXmlAttrNumeric(_loc9_, "houseLv");
			sortOnXmlAttrNumeric(_loc9_, "cLevel");
			_loc7_ = 0;
			while (_loc7_ < _loc9_.length) {
				_loc6_ = null;
				if (this._model.getResearchAnimalDate != null) {
					for (_loc13_ in this._model.getResearchAnimalDate) {
						if (As3.eqString(Reflect.field(_loc13_, "cId"), cast(_loc9_[_loc7_], Xml).get("id"))) {
							_loc6_ = _loc13_;
							break;
						}
					}
				}
				_loc5_ = cast this._lib.getMaterial("researchItem");
				_loc5_.x = _loc7_ * _loc5_.width;
				_loc5_.y = 0;
				cast(As3.childOf(As3.childOf(this._theBox, "box"), "contents"), MovieClip).addChild(_loc5_);
				this._ItemMcAry.push(_loc5_);
				if (As3.floatOf(cast(_loc9_[_loc7_], Xml).get("houseLv")) > As3.floatOf(Reflect.field(this._model.DenShedLevel, "den"))) {
					_loc5_.gotoAndStop(2);
				}
				if (As3.eqString(cast(_loc9_[_loc7_], Xml).get("iscoinexp"), "1")) {
					cast(As3.childOf(_loc5_, "moneyIcon"), MovieClip).gotoAndStop(2);
					cast(As3.childOf(_loc5_, "productTxt"), TextField).text = "产物";
				} else {
					cast(As3.childOf(_loc5_, "productTxt"), TextField).text = "价值";
				}
				_loc2_ = new MaterialLoaderProxy();
				_loc2_.setContent("1", As3.intOf(As3.parseInt(cast(_loc9_[_loc7_], Xml).get("id"))));
				cast(As3.childOf(_loc5_, "animalBox"), MovieClip).addChild(_loc2_);
				_loc2_.buttonMode = true;
				_loc2_.name = "w" + _loc7_;
				_loc2_.addEventListener(MouseEvent.CLICK, this.animalPages);
				_loc8_ = this._model.getAnimalNeedTime(As3.floatOf(cast(_loc9_[_loc7_], Xml).get("researchTime")));
				cast(As3.childOf(_loc5_, "timeTxt"), TextField).text = _loc8_ + "小时";
				cast(As3.childOf(_loc5_, "goldTxt"), TextField).htmlText = "<font color='#333333'>"
					+ attrStr(cast(_loc9_[_loc7_], Xml).get("researchCost")) + "</font>";
				if (As3.truthy(As3.childOf(_loc5_, "jiesuotxt"))) {
					cast(As3.childOf(_loc5_, "jiesuotxt"), TextField).text = attrStr(cast(_loc9_[_loc7_], Xml).get("houseLv")) + "级窝解锁";
				}
				if (As3.truthy(_loc6_)) {
					cast(As3.childOf(_loc5_, "levtxt"), TextField).htmlText = "<font color='#666666'><b>"
						+ Std.string(Reflect.field(_loc6_, "cLevel")) + "级</b></font>";
					if (As3.eqString(cast(_loc9_[_loc7_], Xml).get("iscoinexp"), "1")) {
						cast(As3.childOf(_loc5_, "goldCutTxt"), TextField).htmlText = "<font color='#333333'>"
							+ (As3.floatOf(Reflect.field(_loc6_, "procreation")) * As3.floatOf(Reflect.field(_loc6_, "output"))
								* As3.floatOf(Reflect.field(_loc6_, "byproductprice")) / As3.floatOf(Reflect.field(_loc6_, "cycle")))
							+ "经验</font>";
					} else {
						cast(As3.childOf(_loc5_, "goldCutTxt"), TextField).htmlText = "<font color='#333333'>"
							+ Std.string(Reflect.field(_loc6_, "productprice")) + "</font>";
					}
					this._canResearchAnimalDate.push(_loc6_);
				} else {
					this._canResearchAnimalDate.push(null);
				}
				this.canResearchAnimal.push(_loc9_[_loc7_]);
				_loc7_++;
			}
			this.setPrevNextBtn(cast As3.childOf(this._theBox, "box"));
		} else {
			_loc14_ = new Array();
			if (_loc3_ != null) {
				for (_loc16_ in _loc3_.elementsNamed("animal")) {
					if (As3.eqString(_loc16_.get("researchable"), "1") && _loc16_.get("house") == "棚") {
						if (this._model.getResearchAnimalDate != null) {
							for (_loc17_ in this._model.getResearchAnimalDate) {
								if (As3.eqString(Reflect.field(_loc17_, "cId"), _loc16_.get("id"))) {
									_loc16_.set("cLevel", Std.string(Reflect.field(_loc17_, "cLevel")));
									_loc16_.set("researchTime", Std.string(Reflect.field(_loc17_, "researchtime")));
									if (As3.eqString(_loc16_.get("iscoinexp"), "2")) {
										Reflect.setField(_loc17_, "researchcost", 0);
										_loc16_.set("researchCost", "0");
									} else {
										_loc16_.set("researchCost", Std.string(Reflect.field(_loc17_, "researchcost")));
									}
									Reflect.setField(_loc17_, "iscoinexp", _loc16_.get("iscoinexp"));
									break;
								}
							}
						}
						if (As3.eqString(_loc16_.get("iscoinexp"), "2")) {
							_loc15_ = _loc16_;
						} else {
							_loc14_.push(_loc16_);
						}
					}
				}
			}
			sortOnXmlAttrNumeric(_loc14_, "houseLv");
			sortOnXmlAttrNumeric(_loc14_, "cLevel");
			_loc7_ = 0;
			while (_loc7_ < _loc14_.length) {
				_loc6_ = null;
				if (this._model.getResearchAnimalDate != null) {
					for (_loc18_ in this._model.getResearchAnimalDate) {
						if (As3.eqString(Reflect.field(_loc18_, "cId"), cast(_loc14_[_loc7_], Xml).get("id"))) {
							_loc6_ = _loc18_;
							break;
						}
					}
				}
				_loc5_ = cast this._lib.getMaterial("researchItem");
				_loc5_.x = _loc7_ * _loc5_.width;
				_loc5_.y = 0;
				cast(As3.childOf(As3.childOf(this._theBox, "box"), "contents"), MovieClip).addChild(_loc5_);
				this._ItemMcAry.push(_loc5_);
				if (As3.floatOf(cast(_loc14_[_loc7_], Xml).get("houseLv")) > As3.floatOf(Reflect.field(this._model.DenShedLevel, "shed"))) {
					_loc5_.gotoAndStop(2);
				}
				if (As3.eqString(cast(_loc14_[_loc7_], Xml).get("iscoinexp"), "2")) {
					cast(As3.childOf(_loc5_, "moneyIcon"), MovieClip).gotoAndStop(2);
					cast(As3.childOf(_loc5_, "productTxt"), TextField).text = "产物";
				} else {
					cast(As3.childOf(_loc5_, "productTxt"), TextField).text = "价值";
				}
				_loc2_ = new MaterialLoaderProxy();
				_loc2_.setContent("1", As3.intOf(As3.parseInt(cast(_loc14_[_loc7_], Xml).get("id"))), null, false, false, false);
				cast(As3.childOf(_loc5_, "animalBox"), MovieClip).addChild(_loc2_);
				_loc2_.buttonMode = true;
				_loc2_.name = "p" + _loc7_;
				_loc2_.addEventListener(MouseEvent.CLICK, this.animalPages);
				_loc8_ = this._model.getAnimalNeedTime(As3.floatOf(cast(_loc14_[_loc7_], Xml).get("researchTime")));
				cast(As3.childOf(_loc5_, "timeTxt"), TextField).text = _loc8_ + "小时";
				cast(As3.childOf(_loc5_, "goldTxt"), TextField).htmlText = "<font color='#333333'>"
					+ attrStr(cast(_loc14_[_loc7_], Xml).get("researchCost")) + "</font>";
				if (As3.truthy(As3.childOf(_loc5_, "jiesuotxt"))) {
					cast(As3.childOf(_loc5_, "jiesuotxt"), TextField).text = attrStr(cast(_loc14_[_loc7_], Xml).get("houseLv")) + "级棚解锁";
				}
				if (As3.truthy(_loc6_)) {
					cast(As3.childOf(_loc5_, "levtxt"), TextField).htmlText = "<font color='#666666'><b>"
						+ Std.string(Reflect.field(_loc6_, "cLevel")) + "级</b></font>";
					if (As3.eqString(cast(_loc14_[_loc7_], Xml).get("iscoinexp"), "2")) {
						_loc19_ = As3.floatOf(Reflect.field(_loc6_, "procreation")) * As3.floatOf(Reflect.field(_loc6_, "output"))
							* As3.floatOf(Reflect.field(_loc6_, "byproductprice")) * 0.0001 / As3.floatOf(Reflect.field(_loc6_, "cycle"));
						_loc20_ = As3.toFixed(_loc19_, 1);
						cast(As3.childOf(_loc5_, "goldCutTxt"), TextField).htmlText = "<font color='#333333'>" + _loc20_ + "万金币</font>";
					} else {
						cast(As3.childOf(_loc5_, "goldCutTxt"), TextField).htmlText = "<font color='#333333'>"
							+ Std.string(Reflect.field(_loc6_, "productprice")) + "</font>";
					}
					this._canResearchAnimalDate.push(_loc6_);
				} else {
					this._canResearchAnimalDate.push(null);
				}
				this.canResearchAnimal.push(_loc14_[_loc7_]);
				_loc7_++;
			}
			this.setPrevNextBtn(cast As3.childOf(this._theBox, "box"));
		}
	}

	// ResearchWin.as:493-520（useToolHandler——currentFrame==2 才发：
	// hourglassID 取按钮动态属性、useHourGlass 发帖、工具箱 btn1..N
	// 全 mouseEnabled=true/enabled=false 锁按）
	private function useToolHandler(param1:MouseEvent):Void {
		var _loc2_:Int = 0;
		var _loc3_:MovieClip = null;
		var _loc4_:Int = 0;
		if (cast(param1.currentTarget, MovieClip).currentFrame == 2) {
			this.hourglassID = As3.intOf(ClipProps.get(cast param1.currentTarget, "hourglassID"));
			this._model.useHourGlass({
				"id": ClipProps.get(cast param1.currentTarget, "hourglassID"),
				"type": this._speedType,
				"index": this._speedBox
			}, this.useHourGlassHandler);
			_loc2_ = iniListLength("hourglass", "item");
			_loc3_ = cast this.getChildByName("__tool__");
			if (_loc3_ == null) {
				return;
			}
			_loc4_ = 1;
			while (_loc4_ <= _loc2_) {
				cast(As3.childOf(_loc3_, "btn" + _loc4_), MovieClip).mouseEnabled = true;
				ClipProps.set(As3.childOf(_loc3_, "btn" + _loc4_), "enabled", false);
				_loc4_++;
			}
		}
	}

	// ResearchWin.as:522-532（buyhgHandler——tinPro[ID-1] 开 ShopTinWindow
	// 并关工具箱）
	private function buyhgHandler(param1:MouseEvent):Void {
		var _loc2_:Int = As3.intOf(ClipProps.get(cast param1.currentTarget, "ID"));
		var _loc3_:Dynamic = ResearchModel.tinPro[_loc2_ - 1];
		WindowClassLib.register("ShopTinWindow", ShopTinWindow);
		var _loc4_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc4_.windowName = "ShopTinWindow";
		_loc4_.windowArgument = _loc3_;
		ViewControl.getInstance().dispatchEvent(_loc4_);
		this.toolBoxCloseClick();
	}

	// ResearchWin.as:534-547（enterframe——GlowFilter(16777215,blurs 五连)
	// 呼吸：blurs 0-5 往返 addNum ±1，写 timeTxt.filters）
	private function enterframe(param1:Event):Void {
		if (this.addNum == 0) {
			// PORT-NOTE(初值回填)：addNum 字段初始化器 :46 真空跳过见类头
			this.addNum = 1;
		}
		var _loc2_:GlowFilter = new GlowFilter(16777215, this.blurs, this.blurs, this.blurs, this.blurs);
		this.blurs += this.addNum;
		if (this.blurs >= 5) {
			this.addNum = -1;
		} else if (this.blurs <= 0) {
			this.addNum = 1;
		}
		var mc:Dynamic = this.researchingAry[this._speedID];
		cast(ClipProps.get(mc, "timeTxt"), TextField).filters = [_loc2_];
	}

	// ResearchWin.as:549-564（setTimeDown——倒计时递减：lastTime<=0 →
	// closeAll+setToCanGet，否则 --lastTime（判在递减前：1 递减落 0 不
	// 进 closeAll、0 保持 0 走 closeAll）；timeTxt 在则恒刷
	// endTimeDate(lastTime)——closeAll 分支也照刷）
	private function setTimeDown(param1:Int):Void {
		if (this.researchingAry == null) {
			// PORT-NOTE(初值回填)：:73 ctor 建数组真空跳过见类头
			this.researchingAry = [];
		}
		if (this._model == null) {
			// PORT-NOTE(初值回填 _model)：:82 ctor 取 gi() 真空跳过见类头
			this._model = ResearchModel.gi();
		}
		var mc:Dynamic = this.researchingAry[param1];
		if (As3.floatOf(ClipProps.get(mc, "lastTime")) <= 0) {
			this.closeAll();
			this.setToCanGet();
		} else {
			ClipProps.set(mc, "lastTime", As3.floatOf(ClipProps.get(mc, "lastTime")) - 1);
		}
		if (As3.truthy(ClipProps.get(mc, "timeTxt"))) {
			cast(ClipProps.get(mc, "timeTxt"), TextField).text = this._model.endTimeDate(As3.floatOf(ClipProps.get(mc, "lastTime")));
		}
	}

	// ResearchWin.as:566-586（needNextNum——窝 type1 den 级/棚 type2 shed
	// 级发 reclaimPay 询价）
	private function needNextNum():Void {
		var _loc1_:Int = 0;
		var _loc2_:Int = 0;
		if (this._denShed == "house1") {
			_loc1_ = 1;
			_loc2_ = As3.intOf(Reflect.field(this._model.DenShedLevel, "den"));
		} else {
			_loc1_ = 2;
			_loc2_ = As3.intOf(Reflect.field(this._model.DenShedLevel, "shed"));
		}
		Command.getInstance().farmCommand.reclaimPay({
			"level": _loc2_,
			"type": _loc1_,
			"act": "query",
			"newitem": 1
		}, this.reclaimPay);
	}

	// ResearchWin.as:588-598（animalPages——名字首字母后的位次取
	// _canResearchAnimalDate 档，开 ResearchAnimalWin）
	private function animalPages(param1:MouseEvent):Void {
		var _loc2_:String = cast(param1.currentTarget, openfl.display.DisplayObject).name;
		var _loc3_:String = _loc2_.substr(1, 1);
		var _loc4_:Dynamic = this._canResearchAnimalDate[As3.intOf(As3.parseInt(_loc2_.substr(1, 1)))];
		WindowClassLib.register("ResearchAnimalWin", ResearchAnimalWin);
		var _loc5_:WindowEvent = new WindowEvent(WindowEvent.OPEN);
		_loc5_.windowName = "ResearchAnimalWin";
		_loc5_.windowArgument = _loc4_;
		ViewControl.getInstance().dispatchEvent(_loc5_);
	}

	// ResearchWin.as:600-605（addGiftWin——装载 updataDen swf：
	// INI.data.updataDen.@url 经 addPrefix；new Loader → LocalSwfLoader
	// 本地化映射见类头 PORT-NOTE）
	private function addGiftWin():Void {
		var _loc1_:shim.LocalSwfLoader = new shim.LocalSwfLoader();
		_loc1_.contentLoaderInfo.addEventListener(Event.COMPLETE, this.winComplete);
		_loc1_.load(new URLRequest(GetCropID.addPrefix(attrStr(childNamed(iniNormalize(INI.getInstance().data), "updataDen") == null ? null : childNamed(iniNormalize(INI.getInstance().data), "updataDen").get("url")))));
	}

	// ResearchWin.as:607-610
	private function updataDenHandler(param1:ResearchEvent):Void {
		this.setStatus(this._model.UpdataW2, "house1");
	}

	// ResearchWin.as:612-615
	private function onRollOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ResearchWin.as:617-635（winComplete——装载域 push MaterialLib、取
	// UpdataDenMainBox 挂 closeBtn、setSecDate、title 按窝/棚等级帧、
	// addChild 后 getAniamlDate 拉目录）
	private function winComplete(param1:Event):Void {
		var _loc2_:Int = 0;
		this._lib.push(Reflect.field(param1.currentTarget, "applicationDomain"));
		this._theBox = cast this._lib.getMaterial("UpdataDenMainBox");
		cast(As3.childOf(this._theBox, "closeBtn"), MovieClip).addEventListener(MouseEvent.CLICK, this.closeClick);
		this.setSecDate();
		if (this._denShed == "house1") {
			_loc2_ = this._model.UpdataWLevel - 1;
		} else {
			_loc2_ = this._model.UpdataPLevel - 1;
		}
		cast(As3.childOf(this._theBox, "title"), MovieClip).gotoAndStop(_loc2_);
		addChild(this._theBox);
		this._model.getAniamlDate();
	}

	// ResearchWin.as:637-649
	private function getResearchAnimalDate(param1:ResearchEvent):Void {
		if (this._denShed == "house1") {
			this.setAnimalStatus(1);
			this.setStatus(this._model.UpdataW2, "house1");
		} else {
			this.setAnimalStatus(2);
			this.setStatus(this._model.UpdataP2, "house2");
		}
	}

	// ResearchWin.as:651-654
	private function onRollOver1(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "您的等级不足");
	}

	// ResearchWin.as:656-659
	private function onRollOver2(param1:MouseEvent):Void {
		TipControl.show("MouseTip", "您的金币不足");
	}

	// ResearchWin.as:661-682（setNextDate——needLev 对比 host 等级：
	// 不足 → GoldBuyBtn 2 帧禁 buttonMode 挂等级/金币 ROLL 提示；
	// 足 → 1 帧 buttonMode mouseEnabled 挂 updateNextByGold 点击。
	// `_loc6_` 声明而未用是原文死代码照抄）
	private function setNextDate(param1:Float):Void {
		if (this._model == null) {
			// PORT-NOTE(初值回填 _model)：见类头（reclaimPay 成功链
			// :1365 经 needLev 读本模型——真空未注入路径的 gi() 兜底）
			this._model = ResearchModel.gi();
		}
		var _loc2_:Int = As3.intOf(param1);
		var _loc3_:Dynamic = MData.getInstance().mainData.host;
		var _loc4_:Float = As3.floatOf(Reflect.field(_loc3_, "money"));
		var _loc5_:Int = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(_loc3_, "exp")));
		var goldBuyBtn:MovieClip = cast As3.childOf(As3.childOf(this._theBox, "nextMc"), "GoldBuyBtn");
		if (_loc5_ < _loc2_) {
			goldBuyBtn.gotoAndStop(2);
			goldBuyBtn.buttonMode = false;
			goldBuyBtn.addEventListener(MouseEvent.ROLL_OVER, this.onRollOver1);
			goldBuyBtn.addEventListener(MouseEvent.ROLL_OUT, this.onRollOut);
		} else {
			goldBuyBtn.gotoAndStop(1);
			goldBuyBtn.buttonMode = true;
			goldBuyBtn.mouseEnabled = true;
			goldBuyBtn.addEventListener(MouseEvent.CLICK, this.updateNextByGold);
		}
	}

	// ResearchWin.as:684-761（pastureResearchBackFn——科研买入应答：
	// ecode 0 → money 取负入账（`-1*Number(@cost)`——isDen 分支的
	// `_loc5_==2` 恒 false 两分支同体见类头 PORT-NOTE 死代码节）；
	// isDen → 首个 endtime==0 窝槽回填 {endtime,animalid 字符串化,
	// index,type 原位} 派 UPDATA_DEN、否则棚槽同款派 UPDATA_SHED，
	// 尾 setToCanGet；失败 direction/errorContent → floatWindow 直通、
	// 余 → recordErrorEvent + floatWindow("系统繁忙，请稍后再试")）
	private function pastureResearchBackFn(param1:Dynamic):Void {
		if (this._model == null) {
			// PORT-NOTE(初值回填 _model)：见类头
			this._model = ResearchModel.gi();
		}
		var _loc2_:Dynamic = null;
		var _loc3_:Int = 0;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Int = 0;
		if (As3.floatOf(Reflect.field(param1, "ecode")) == 0) {
			EventRecorder.recordSueecssEvent("160962", 0);
			var curAnimal:Xml = cast this.canResearchAnimal[this.nowClickName];
			if (_loc5_ == 2) {
				_loc2_ = {"money": -1 * As3.floatOf(curAnimal.get("cost"))};
			} else {
				_loc2_ = {"money": -1 * As3.floatOf(curAnimal.get("cost"))};
			}
			Command.getInstance().mainCommand.addMoney(_loc2_);
			if (this._model.isDen) {
				_loc4_ = this._model.UpdataW2;
				_loc3_ = 0;
				while (_loc3_ < _loc4_.length) {
					if (As3.floatOf(Reflect.field(_loc4_[_loc3_], "endtime")) == 0) {
						this._model.UpdataW2[_loc3_] = {
							"endtime": Reflect.field(param1, "endtime"),
							"animalid": Std.string(curAnimal.get("id")),
							"index": Reflect.field(this._model.UpdataW2[_loc3_], "index"),
							"type": Reflect.field(this._model.UpdataW2[_loc3_], "type")
						};
						break;
					}
					_loc3_++;
				}
				this._model.dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
				_loc5_ = this._model.UpdataWLevel;
			} else {
				_loc4_ = this._model.UpdataP2;
				_loc3_ = 0;
				while (_loc3_ < _loc4_.length) {
					if (As3.floatOf(Reflect.field(_loc4_[_loc3_], "endtime")) == 0) {
						this._model.UpdataP2[_loc3_] = {
							"endtime": Reflect.field(param1, "endtime"),
							"animalid": Std.string(curAnimal.get("id")),
							"index": Reflect.field(this._model.UpdataP2[_loc3_], "index"),
							"type": Reflect.field(this._model.UpdataP2[_loc3_], "type")
						};
						break;
					}
					_loc3_++;
				}
				this._model.dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
				_loc5_ = this._model.UpdataPLevel;
			}
			this.setToCanGet();
		} else {
			if (As3.hasProp(param1, "direction")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
				return;
			}
			if (As3.hasProp(param1, "errorContent")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "errorContent"));
				return;
			}
			EventRecorder.recordErrorEvent("160962", 0, 14);
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍后再试");
		}
	}

	// ResearchWin.as:763-766
	private function beginResearchOut(param1:MouseEvent):Void {
		TipControl.hide();
	}

	// ResearchWin.as:768-815（getHourGlassFn——背包应答分拣：length>0 →
	// reloadUserSeed/userCubLoading 复位 false、amount>0 入 userSeed 集
	// （_loc4_）、tId=="40"&&type==4 → animalPackFood、type==12 且
	// amount!=0 入 MyHG 集（_loc5_——两判式独立：type 12 amount 0
	// 两桶都不进）；尾段 `ResearchModel.gi().MyHG = _loc5_` :800 直走
	// gi() 单例不经 this._model（原文如此照抄）、userSeed/userCub
	// 同写 _loc4_；空应答 direction → floatWindow 直通、余 →
	// recordErrorEvent + floatWindow("系统繁忙，请稍后再试")）
	private function getHourGlassFn(param1:Dynamic):Void {
		// PORT-NOTE(scan 改名)：_loc2_/_loc3_ 原文是 FarmData/MainData 强类型
		// 局部——scan_dyn_writes 是文件域启发式（他函数 Dynamic 同名会污染
		// 本函数的真类型写），按 AnimalManager `_loc6a`/`_loc5id` 先例加后缀
		// 消撞；类型/读写面无差
		var _loc2fd:mc.model.FarmData = null;
		var _loc3md:MainData = null;
		var _loc4_:Array<Dynamic> = null;
		var _loc5_:Array<Dynamic> = null;
		var _loc6_:Int = 0;
		if ((cast param1 : Array<Dynamic>).length > 0) {
			_loc2fd = MData.getInstance().farmData;
			_loc3md = MData.getInstance().mainData;
			_loc2fd.reloadUserSeed = false;
			_loc3md.userCubLoading = false;
			_loc4_ = new Array();
			_loc5_ = new Array();
			_loc6_ = 0;
			var arr:Array<Dynamic> = cast param1;
			while (_loc6_ < arr.length) {
				if (As3.floatOf(Reflect.field(arr[_loc6_], "amount")) > 0) {
					_loc4_.push(arr[_loc6_]);
				}
				if (As3.eqString(Reflect.field(arr[_loc6_], "tId"), "40") && As3.floatOf(Reflect.field(arr[_loc6_], "type")) == 4) {
					_loc2fd.animalPackFood = arr[_loc6_];
				}
				if (As3.floatOf(Reflect.field(arr[_loc6_], "type")) == 12 && As3.floatOf(Reflect.field(arr[_loc6_], "amount")) != 0) {
					_loc5_.push(arr[_loc6_]);
				}
				_loc6_++;
			}
			ResearchModel.gi().MyHG = _loc5_;
			_loc2fd.userSeed = _loc4_;
			_loc3md.userCub = _loc4_;
			EventRecorder.recordSueecssEvent("160964", 0);
		} else {
			if (As3.hasProp(param1, "direction")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(param1, "direction"));
				return;
			}
			EventRecorder.recordErrorEvent("160964", 0, 14);
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍后再试");
		}
	}

	// ResearchWin.as:817-820（setToCanGet——主数据派 ITEMS 裸事件）
	private function setToCanGet():Void {
		MData.getInstance().mainData.dispatchEvent(new ModelEvent(MainData.ITEMS));
	}

	// ResearchWin.as:822-826（updateNextByGold——gi() 单例派
	// DENSHED_UPDATE）
	private function updateNextByGold(param1:MouseEvent):Void {
		var _loc2_:ResearchEvent = new ResearchEvent(ResearchEvent.DENSHED_UPDATE);
		ResearchModel.gi().dispatchEvent(_loc2_);
	}

	// ResearchWin.as:828-838（beginResearchOver——type "no_research" →
	// 金币不足提示，否则科研位不够）
	private function beginResearchOver(param1:MouseEvent):Void {
		if (As3.eqString(ClipProps.get(cast param1.currentTarget, "type"), "no_research")) {
			TipControl.show("MouseTip", "您的金币不足");
		} else {
			TipControl.show("MouseTip", "您的科研位不够");
		}
	}

	// ResearchWin.as:840-916（useHourGlassHandler——沙漏扣时应答：
	// ecode 0 → house1 UpdataW2[_speedID] 否则 UpdataP2 槽 endtime
	// 改写、hourglassID 40-43 分档上报、lastTime=endtime-serverTime
	// 重算（<=0 → closeAll+setToCanGet）、setHGNum(hourglassID,-1) 扣
	// 库存、_theBox.doing 挂 ENTER_FRAME 呼吸 + 2500ms 后摘（filters
	// 置空——参数闸见类头 PORT-NOTE）、工具箱 btn 若 lastTime>0 全
	// 解锁 enabled=true；失败 direction → floatWindow 直通、余 →
	// recordErrorEvent + floatWindow("系统繁忙，请稍后再试")）
	private function useHourGlassHandler(param1:Dynamic):Void {
		if (this.researchingAry == null) {
			// PORT-NOTE(初值回填)：见类头
			this.researchingAry = [];
		}
		if (this._model == null) {
			// PORT-NOTE(初值回填 _model)：见类头
			this._model = ResearchModel.gi();
		}
		var toTime:Float = Math.NaN;
		var nowTime:Float = Math.NaN;
		var toolNum:Int = 0;
		var toolBox:MovieClip = null;
		var i:Int = 0;
		var data:Dynamic = param1;
		if (As3.floatOf(Reflect.field(data, "ecode")) == 0) {
			if (this._denShed == "house1") {
				Reflect.setField(this._model.UpdataW2[this._speedID], "endtime", Reflect.field(data, "endtime"));
				toTime = As3.floatOf(Reflect.field(data, "endtime"));
			} else {
				Reflect.setField(this._model.UpdataP2[this._speedID], "endtime", Reflect.field(data, "endtime"));
				toTime = As3.floatOf(Reflect.field(data, "endtime"));
			}
			switch (this.hourglassID) {
				case 40:
					EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_HOUSEGLASS_1, 0, null, 10);
				case 41:
					EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_HOUSEGLASS_2, 0, null, 10);
				case 42:
					EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_HOUSEGLASS_3, 0, null, 10);
				case 43:
					EventRecorder.recordSueecssEvent(EventRecorder.DENSHED_HOUSEGLASS_4, 0, null, 10);
			}
			nowTime = As3.floatOf(CommonData.serverTime);
			var mc:Dynamic = this.researchingAry[this._speedID];
			// PORT-NOTE(Number 逐字存取)：`lastTime = toTime - nowTime`
			// 是 AS3 Number 算术原值存动态属性（floor 截断在 setTimeDown
			// 递减判与 endTimeDate 格式化内——:558/:562，存面不截）；
			// CommonData.serverTime 读写经 Number 通道（Float 赋值截断
			// 是 CommonData setter 内部事，读面还原浮点原值）。
			ClipProps.set(mc, "lastTime", toTime - nowTime);
			if (As3.floatOf(ClipProps.get(mc, "lastTime")) <= 0) {
				this.closeAll();
				this.setToCanGet();
			}
			this._model.setHGNum(this.hourglassID, -1);
			cast(As3.childOf(this._theBox, "doing"), MovieClip).addEventListener(Event.ENTER_FRAME, this.enterframe);
			var self:ResearchWin = this;
			As3.setTimeout(function():Void {
				var mc2:Dynamic = self.researchingAry[self._speedID];
				var tf:Dynamic = ClipProps.get(mc2, "timeTxt");
				if (tf != null) {
					// PORT-NOTE(setTimeout 参数闸)：见类头——生产链
					// timeTxt 恒在闸恒过，vacuum 缺注入静默跳过
					cast(tf, TextField).filters = [];
				}
				cast(As3.childOf(self._theBox, "doing"), MovieClip).removeEventListener(Event.ENTER_FRAME, self.enterframe);
			}, 2500);
			toolNum = iniListLength("hourglass", "item");
			toolBox = cast this.getChildByName("__tool__");
			if (toolBox == null) {
				return;
			}
			if (As3.floatOf(ClipProps.get(mc, "lastTime")) > 0) {
				i = 1;
				while (i <= toolNum) {
					cast(As3.childOf(toolBox, "btn" + i), MovieClip).mouseEnabled = true;
					ClipProps.set(As3.childOf(toolBox, "btn" + i), "enabled", true);
					i++;
				}
			}
			EventRecorder.recordSueecssEvent("160965", 0);
		} else {
			if (As3.hasProp(data, "direction")) {
				Command.getInstance().mainCommand.floatWindow(Reflect.field(data, "direction"));
				return;
			}
			EventRecorder.recordErrorEvent("160965", 0, 14);
			Command.getInstance().mainCommand.floatWindow("系统繁忙，请稍后再试");
		}
	}

	// ResearchWin.as:918-921
	private function removeHourGlass(param1:ResearchEvent):Void {
		this._model.getHourGlass(this.getHourGlassFn);
	}

	// ResearchWin.as:923-990（buttonStatus——param1 真（有闲槽）：
	// beginBtn type "no_research"、money>=cost 或 iscoinexp 1/2 →
	// buttonMode 1 帧挂 beginResearchClick，否则 2 帧换挂 ROLL 提示；
	// 假 → type "research" 2 禁 buttonMode 同款换挂）
	private function buttonStatus(param1:Bool):Void {
		var _loc2_:Int = 0;
		var _loc3_:Int = 0;
		var _loc4_:Float = Math.NaN;
		if (param1) {
			_loc2_ = 0;
			while (_loc2_ < this._ItemMcAry.length) {
				var itemMc:Dynamic = this._ItemMcAry[_loc2_];
				var beginBtn:MovieClip = cast As3.childOf(itemMc, "beginBtn");
				if (As3.truthy(beginBtn)) {
					ClipProps.set(beginBtn, "type", "no_research");
				}
				if (this._model.isDen) {
					_loc3_ = this._model.UpdataWLevel;
				} else {
					_loc3_ = this._model.UpdataPLevel;
				}
				if (_loc3_ == 2) {
					_loc4_ = As3.floatOf(cast(this.canResearchAnimal[_loc2_], Xml).get("cost"));
				} else {
					_loc4_ = As3.floatOf(cast(this.canResearchAnimal[_loc2_], Xml).get("cost"));
				}
				if (As3.floatOf(Reflect.field(MData.getInstance().mainData.host, "money")) >= _loc4_
					|| (As3.eqString(cast(this.canResearchAnimal[_loc2_], Xml).get("iscoinexp"), "1")
						|| As3.eqString(cast(this.canResearchAnimal[_loc2_], Xml).get("iscoinexp"), "2"))) {
					if (As3.truthy(beginBtn)) {
						beginBtn.buttonMode = true;
						beginBtn.gotoAndStop(1);
						ClipProps.set(beginBtn, "ID", Std.string(_loc2_));
						beginBtn.addEventListener(MouseEvent.CLICK, this.beginResearchClick, false, 0, true);
					}
				} else if (As3.truthy(beginBtn)) {
					beginBtn.gotoAndStop(2);
					beginBtn.removeEventListener(MouseEvent.CLICK, this.beginResearchClick);
					beginBtn.addEventListener(MouseEvent.ROLL_OVER, this.beginResearchOver);
					beginBtn.addEventListener(MouseEvent.ROLL_OUT, this.beginResearchOut);
				}
				_loc2_++;
			}
		} else {
			_loc2_ = 0;
			while (_loc2_ < this._ItemMcAry.length) {
				var itemMc2:Dynamic = this._ItemMcAry[_loc2_];
				var beginBtn2:MovieClip = cast As3.childOf(itemMc2, "beginBtn");
				if (As3.truthy(beginBtn2)) {
					ClipProps.set(beginBtn2, "type", "research");
					beginBtn2.buttonMode = false;
					beginBtn2.gotoAndStop(2);
					beginBtn2.removeEventListener(MouseEvent.CLICK, this.beginResearchClick);
					beginBtn2.addEventListener(MouseEvent.ROLL_OVER, this.beginResearchOver);
					beginBtn2.addEventListener(MouseEvent.ROLL_OUT, this.beginResearchOut);
				}
				_loc2_++;
			}
		}
	}

	// ResearchWin.as:992-1024（setSecDate——窝 reclaimType 3/棚 4、
	// nowresearchNum 取 openResearchSize[level-1]、未满 5 级 nextMc 1 帧
	// nextresearchNum 下级 + needNextNum 询价、满级 2 帧；doing/box 的
	// contents 遮罩 Mask_mc；BuyHGBtn 挂 toShopHandler。`_loc1_`/
	// `_loc2_` 数组声明而未用是原文死代码照抄——Haxe 未用本地变量
	// 零成本，保留位次注释不建实体）
	private function setSecDate():Void {
		var _loc3_:Int = 0;
		var _loc4_:Int = 0;
		// :996-997 原文 `var _loc1_:Array = ["9","10","11","12","13"];
		// var _loc2_:Array = ["窝","棚"]`——声明后全文无消费（死代码），
		// 照抄为注释保留行号对应
		if (this._denShed == "house1") {
			_loc4_ = 0;
			_loc3_ = this._model.UpdataWLevel - 1;
			LocalData.reclaimType = 3;
		} else {
			_loc4_ = 1;
			_loc3_ = this._model.UpdataPLevel - 1;
			LocalData.reclaimType = 4;
		}
		cast(As3.childOf(this._theBox, "nowresearchNum"), TextField).text = Std.string(ResearchModel.openResearchSize[_loc3_ - 1]);
		if (_loc3_ < 5) {
			cast(As3.childOf(this._theBox, "nextMc"), MovieClip).gotoAndStop(1);
			cast(As3.childOf(As3.childOf(this._theBox, "nextMc"), "nextresearchNum"), TextField).text = Std.string(ResearchModel.openResearchSize[_loc3_]);
			this.needNextNum();
		} else {
			cast(As3.childOf(this._theBox, "nextMc"), MovieClip).gotoAndStop(2);
		}
		cast(As3.childOf(As3.childOf(this._theBox, "doing"), "contents"), MovieClip).mask = cast As3.childOf(As3.childOf(this._theBox, "doing"), "Mask_mc");
		cast(As3.childOf(As3.childOf(this._theBox, "box"), "contents"), MovieClip).mask = cast As3.childOf(As3.childOf(this._theBox, "box"), "Mask_mc");
		cast(As3.childOf(this._theBox, "BuyHGBtn"), MovieClip).addEventListener(MouseEvent.CLICK, this.toShopHandler);
	}

	// ResearchWin.as:1026-1036（closeHandler 覆写——七条 ResearchEvent
	// 摘监听后 super.closeHandler。覆写形态与命名（closeHandlerResearch）
	// 见类头 PORT-NOTE：Haxe 基类 private 静态绑定下的等价通道，
	// @:access 解 BaseWindow.closeHandler 私有可见性）
	@:access(mc.view.common.BaseWindow)
	private function closeHandlerResearch():Void {
		if (this._model != null) {
			this._model.removeEventListener(ResearchEvent.UPDATA_DEN, this.updataDenHandler);
			this._model.removeEventListener(ResearchEvent.UPDATA_SHED, this.updataShedHandler);
			this._model.removeEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM_0, this.removeHourGlass);
			this._model.removeEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, this.updataHourGlassNumHandler);
			this._model.removeEventListener(ResearchEvent.UPDATEDENSHED_SUCESS, this.updateDenShedSuccess);
			this._model.removeEventListener(ResearchEvent.DENSHED_RESEARCH_CHANGE, this.researchItemButtonStatusm);
			this._model.removeEventListener(ResearchEvent.DENSHED_RESEARCH_ANIMAL, this.getResearchAnimalDate);
		}
		super.closeHandler();
	}

	// ResearchWin.as:1038-1042（zuyongHandler——建 ResearchController
	// 发 verifyQBRequest）
	private function zuyongHandler(param1:MouseEvent):Void {
		var _loc2_:ResearchController = new ResearchController();
		_loc2_.verifyQBRequest();
	}

	// ResearchWin.as:1044-1062（speedOKHandler——speedBtn 动态三键
	// （index/type/ID）落速攻位、__tool__ 工具箱复用或新建
	// （UpdataDenTool 素材）addChild、getHourGlass 拉库存、closeBtn
	// 挂关箱）
	private function speedOKHandler(param1:MouseEvent):Void {
		// PORT-NOTE(scan 改名)：_loc2_ 原文是 MovieClip 强类型局部——
		// scan 文件域同名污染消撞同 getHourGlassFn 条
		var _loc2tb:MovieClip = null;
		this._speedBox = As3.intOf(ClipProps.get(cast param1.currentTarget, "index"));
		this._speedType = As3.intOf(ClipProps.get(cast param1.currentTarget, "type"));
		this._speedID = As3.intOf(ClipProps.get(cast param1.currentTarget, "ID"));
		if (As3.truthy(this.getChildByName("__tool__"))) {
			_loc2tb = cast this.getChildByName("__tool__");
		} else {
			_loc2tb = cast this._lib.getMaterial("UpdataDenTool");
			_loc2tb.name = "__tool__";
		}
		addChild(_loc2tb);
		this._model.getHourGlass(this.getHourGlassFn);
		cast(As3.childOf(_loc2tb, "closeBtn"), MovieClip).addEventListener(MouseEvent.CLICK, this.toolBoxCloseClick, false, 0, true);
	}

	// ResearchWin.as:1064-1067
	private function closeClick(param1:MouseEvent):Void {
		this.closeHandlerResearch();
	}

	// ResearchWin.as:1069-1072
	private function updataShedHandler(param1:ResearchEvent):Void {
		this.setStatus(this._model.UpdataP2, "house2");
	}

	// ResearchWin.as:1074-1241（setStatus——科研槽排布：param2 非本窗
	// 窝棚早退；zuyongNum 归零重数，槽位首建 researching 素材（x 排距
	// 入 doing.contents、lastTime/setTime 零值动态键）；type>1 数租位；
	// endtime==0 → 2 帧空闲（首闲槽落 researchIndex/researchType），
	// 否则 1 帧忙——动物图标、lastTime=endtime-serverTime 重算刷
	// timeTxt、旧 setTime 清后重挂 setInterval(setTimeDown,1000,槽位)、
	// speedBtn 动态三键（type/ID/index）+ buttonMode 挂 speedOKHandler；
	// 尾段按 contentNum/UpdataW|PLevel 差补空槽（zuyong 租用钮帧
	// 3/未满租显隐挂 zuyongHandler——zuyongBtnVisible 一次性闸、满租
	// 帧 4；jiesuo 文案 ""或级窝/棚解锁）、setPrevNextBtn(doing)、
	// zuyongStatus 帧 1/2，尾派 DENSHED_RESEARCH_CHANGE）
	private function setStatus(param1:Array<Dynamic>, param2:String):Void {
		if (this.researchingAry == null) {
			// PORT-NOTE(初值回填)：见类头
			this.researchingAry = [];
		}
		var _loc4_:Int = 0;
		// PORT-NOTE(scan 改名)：_loc6_ 原文是 MovieClip 强类型局部——scan
		// 文件域同名污染消撞同 getHourGlassFn 条（x/y 是真属性强类型写）
		var _loc6mc:MovieClip = null;
		var _loc7_:Int = 0;
		var _loc8_:Int = 0;
		var _loc9_:String = null;
		var _loc11_:MaterialLoaderProxy = null;
		var _loc12_:Float = Math.NaN;
		var _loc13_:Float = Math.NaN;
		if (param2 != this._denShed) {
			return;
		}
		var _loc3_:Bool = true;
		var _loc5_:Int = As3.intOf(param1.length);
		this._model.zuyongNum = 0;
		_loc4_ = 0;
		while (_loc4_ < _loc5_) {
			if (this.researchingAry[_loc4_] == null) {
				_loc6mc = cast this._lib.getMaterial("researching");
				_loc6mc.x = _loc4_ * _loc6mc.width;
				_loc6mc.y = 0;
				cast(As3.childOf(As3.childOf(this._theBox, "doing"), "contents"), MovieClip).addChild(_loc6mc);
				this.researchingAry[_loc4_] = _loc6mc;
				ClipProps.set(this.researchingAry[_loc4_], "lastTime", 0);
				ClipProps.set(this.researchingAry[_loc4_], "setTime", 0);
			}
			if (As3.floatOf(Reflect.field(param1[_loc4_], "type")) > 1) {
				this._model.zuyongNum++;
			}
			if (As3.floatOf(Reflect.field(param1[_loc4_], "endtime")) == 0) {
				cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(2);
				if (_loc3_) {
					this._model.researchIndex = As3.intOf(Reflect.field(param1[_loc4_], "index"));
					this._model.researchType = As3.intOf(Reflect.field(param1[_loc4_], "type"));
					_loc3_ = false;
				}
			} else {
				cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(1);
				_loc11_ = new MaterialLoaderProxy();
				cast(As3.childOf(this.researchingAry[_loc4_], "animalBox"), MovieClip).addChild(_loc11_);
				_loc11_.setContent("1", As3.intOf(Reflect.field(param1[_loc4_], "animalid")));
				_loc12_ = CommonData.serverTime;
				_loc13_ = As3.floatOf(Reflect.field(param1[_loc4_], "endtime"));
				ClipProps.set(this.researchingAry[_loc4_], "lastTime", _loc13_ - _loc12_);
				cast(ClipProps.get(this.researchingAry[_loc4_], "timeTxt"), TextField).text = this._model.endTimeDate(As3.floatOf(ClipProps.get(this.researchingAry[_loc4_], "lastTime")));
				if (As3.floatOf(ClipProps.get(this.researchingAry[_loc4_], "setTime")) != 0) {
					com.qzone.qui.utils.FrameTimer.clearInterval(As3.intOf(ClipProps.get(this.researchingAry[_loc4_], "setTime")));
					ClipProps.set(this.researchingAry[_loc4_], "setTime", 0);
				}
				var captured:Int = _loc4_;
				var self:ResearchWin = this;
				ClipProps.set(this.researchingAry[_loc4_], "setTime", com.qzone.qui.utils.FrameTimer.setInterval(function():Void {
					self.setTimeDown(captured);
				}, 1000));
				var speedBtn:MovieClip = cast As3.childOf(this.researchingAry[_loc4_], "speedBtn");
				ClipProps.set(speedBtn, "type", Reflect.field(param1[_loc4_], "type"));
				ClipProps.set(speedBtn, "ID", Std.string(_loc4_));
				ClipProps.set(speedBtn, "index", Reflect.field(param1[_loc4_], "index"));
				speedBtn.buttonMode = true;
				speedBtn.addEventListener(MouseEvent.CLICK, this.speedOKHandler, false, 0, true);
			}
			_loc4_++;
		}
		if (this._denShed == "house1") {
			_loc7_ = this._model.UpdataWLevel - 1;
			_loc8_ = As3.intOf(Reflect.field(this._model.DenShedLevel, "den"));
			_loc9_ = "窝";
		} else {
			_loc7_ = this._model.UpdataPLevel - 1;
			_loc8_ = As3.intOf(Reflect.field(this._model.DenShedLevel, "shed"));
			_loc9_ = "棚";
		}
		var _loc10_:Int = _loc5_ + (ResearchModel.contentNum - _loc7_);
		if (_loc5_ == _loc10_) {
			_loc4_ = _loc5_;
			while (_loc4_ < _loc5_ + ResearchModel.contentNum - this._model.zuyongNum) {
				if (this.researchingAry[_loc4_] == null) {
					_loc6mc = cast this._lib.getMaterial("researching");
					_loc6mc.x = _loc4_ * _loc6mc.width;
					_loc6mc.y = 0;
					cast(As3.childOf(As3.childOf(this._theBox, "doing"), "contents"), MovieClip).addChild(_loc6mc);
					this.researchingAry[_loc4_] = _loc6mc;
				}
				if (this._model.zuyongNum < ResearchModel.contentNum) {
					cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(3);
					if (this.zuyongBtnVisible) {
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).visible = true;
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).addEventListener(MouseEvent.CLICK, this.zuyongHandler, false, 0, true);
						this.zuyongBtnVisible = false;
					} else {
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).visible = false;
					}
				} else {
					cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(4);
				}
				cast(As3.childOf(this.researchingAry[_loc4_], "jiesuo"), TextField).text = "";
				_loc4_++;
			}
			this.zuyongBtnVisible = true;
		} else {
			_loc4_ = _loc5_;
			while (_loc4_ < _loc10_) {
				if (this.researchingAry[_loc4_] == null) {
					_loc6mc = cast this._lib.getMaterial("researching");
					_loc6mc.x = _loc4_ * _loc6mc.width;
					_loc6mc.y = 0;
					cast(As3.childOf(As3.childOf(this._theBox, "doing"), "contents"), MovieClip).addChild(_loc6mc);
					this.researchingAry[_loc4_] = _loc6mc;
				}
				if (this._model.zuyongNum < ResearchModel.contentNum) {
					cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(3);
					if (this.zuyongBtnVisible) {
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).visible = true;
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).addEventListener(MouseEvent.CLICK, this.zuyongHandler, false, 0, true);
						this.zuyongBtnVisible = false;
					} else {
						cast(As3.childOf(this.researchingAry[_loc4_], "zuyong"), MovieClip).visible = false;
					}
				} else {
					cast(this.researchingAry[_loc4_], MovieClip).gotoAndStop(4);
				}
				cast(As3.childOf(this.researchingAry[_loc4_], "jiesuo"), TextField).text = _loc8_ + (_loc4_ - _loc5_) + 1 + "级" + _loc9_ + "解锁";
				_loc4_++;
			}
			this.zuyongBtnVisible = true;
		}
		this.setPrevNextBtn(cast As3.childOf(this._theBox, "doing"));
		if (this._model.zuyongNum < ResearchModel.contentNum) {
			cast(As3.childOf(this._theBox, "zuyongStatus"), MovieClip).gotoAndStop(1);
		} else {
			cast(As3.childOf(this._theBox, "zuyongStatus"), MovieClip).gotoAndStop(2);
			if (As3.truthy(As3.childOf(As3.childOf(this._theBox, "zuyongStatus"), "zuyong"))) {
				cast(As3.childOf(this._theBox, "zuyongStatus"), MovieClip).gotoAndStop(2);
			}
		}
		this._model.dispatchEvent(new ResearchEvent(ResearchEvent.DENSHED_RESEARCH_CHANGE));
	}

	// ResearchWin.as:1243-1303（updataHourGlassNumHandler——工具箱沙漏
	// 排布：MyHG 空 → btn1..N 全 1 帧零数挂 buyhg；有货 → INI
	// hourglass.item 逐档对 tId/type 双等命中 → hourglassID 动态键 +
	// 数量 2 帧挂 useTool、未命中 1 帧零数挂 buyhg）
	private function updataHourGlassNumHandler(param1:ResearchEvent):Void {
		var _loc4_:Int = 0;
		var _loc7_:Bool = false;
		var _loc8_:Int = 0;
		var _loc2_:Array<Dynamic> = this._model.MyHG;
		var _loc3_:Int = iniListLength("hourglass", "item");
		var _loc5_:Int = As3.intOf(_loc2_.length);
		var _loc6_:MovieClip = cast this.getChildByName("__tool__");
		if (_loc6_ == null) {
			return;
		}
		if (_loc5_ == 0) {
			_loc4_ = 1;
			while (_loc4_ <= _loc3_) {
				cast(As3.childOf(_loc6_, "num" + _loc4_), TextField).text = "0";
				cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).gotoAndStop(1);
				cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).buttonMode = true;
				ClipProps.set(As3.childOf(_loc6_, "btn" + _loc4_), "ID", _loc4_);
				cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).addEventListener(MouseEvent.CLICK, this.buyhgHandler, false, 0, true);
				_loc4_++;
			}
		} else {
			_loc4_ = 1;
			while (_loc4_ <= _loc3_) {
				_loc7_ = true;
				_loc8_ = 0;
				while (_loc8_ < _loc5_) {
					var hgItem:Xml = hourglassItemAt(_loc4_ - 1);
					if (As3.eqString(Reflect.field(_loc2_[_loc8_], "tId"), hgItem == null ? "" : attrStr(hgItem.get("id")))
						&& As3.eqString(Reflect.field(_loc2_[_loc8_], "type"), hgItem == null ? "" : attrStr(hgItem.get("type")))) {
						_loc7_ = false;
						ClipProps.set(As3.childOf(_loc6_, "btn" + _loc4_), "hourglassID", Reflect.field(_loc2_[_loc8_], "tId"));
						cast(As3.childOf(_loc6_, "num" + _loc4_), TextField).text = Std.string(Reflect.field(_loc2_[_loc8_], "amount"));
						cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).gotoAndStop(2);
						cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).buttonMode = true;
						cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).addEventListener(MouseEvent.CLICK, this.useToolHandler, false, 0, true);
						break;
					}
					_loc8_++;
				}
				if (_loc7_) {
					cast(As3.childOf(_loc6_, "num" + _loc4_), TextField).text = "0";
					cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).gotoAndStop(1);
					cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).buttonMode = true;
					ClipProps.set(As3.childOf(_loc6_, "btn" + _loc4_), "ID", _loc4_);
					cast(As3.childOf(_loc6_, "btn" + _loc4_), MovieClip).addEventListener(MouseEvent.CLICK, this.buyhgHandler, false, 0, true);
				}
				_loc4_++;
			}
		}
	}

	// ResearchWin.as:1305-1311（toShopHandler——shopTinPage/shopVScroll
	// 置位开 shop tab2 并关工具箱）
	private function toShopHandler(param1:MouseEvent):Void {
		CommonData.shopTinPage = true;
		CommonData.shopVScroll = 100;
		WControl.openForName("shop", {"tabSelected": 2});
		this.toolBoxCloseClick();
	}

	// ResearchWin.as:1313-1338（researchItemButtonStatusm——窝/棚槽遍历
	// 有 endtime==0 闲槽 → buttonStatus(true) 否则 false）
	private function researchItemButtonStatusm(param1:ResearchEvent):Void {
		var _loc2_:Array<Dynamic> = null;
		var _loc3_:Int = 0;
		if (this._denShed == "house1") {
			_loc2_ = this._model.UpdataW2;
		} else {
			_loc2_ = this._model.UpdataP2;
		}
		var _loc4_:Int = As3.intOf(_loc2_.length);
		var _loc5_:Bool = false;
		_loc3_ = 0;
		while (_loc3_ < _loc4_) {
			if (As3.floatOf(Reflect.field(_loc2_[_loc3_], "endtime")) == 0) {
				_loc5_ = true;
				break;
			}
			_loc3_++;
		}
		this.buttonStatus(_loc5_);
	}

	// ResearchWin.as:1340-1366（reclaimPay——升级询价应答：errorType
	// validateCode 静默早退；IOError/httpStatus/timeOut →
	// alertWindow("error","请求超时，稍后再试")；其他非 session 且
	// errorContent trim 非空 → alertWindow errorContent，余静默；
	// 成功 → needMoney/needQb/needLev 三键落模型位 + setNextDate）
	private function reclaimPay(param1:Dynamic):Void {
		if (this._model == null) {
			// PORT-NOTE(初值回填 _model)：见类头
			this._model = ResearchModel.gi();
		}
		var _loc2_:String = null;
		if (As3.hasProp(param1, "errorType")) {
			_loc2_ = Reflect.field(param1, "errorType");
			if (_loc2_ == "validateCode") {
				return;
			}
			if (_loc2_ == "IOError" || _loc2_ == "httpStatus" || _loc2_ == "timeOut") {
				Command.getInstance().mainCommand.alertWindow("error", "请求超时，稍后再试");
				return;
			}
			if (_loc2_ != "session" && As3.hasProp(param1, "errorContent")
				&& StringUtil.trim(Std.string(Reflect.field(param1, "errorContent"))) != "") {
				Command.getInstance().mainCommand.alertWindow("error", Reflect.field(param1, "errorContent"));
				return;
			}
			return;
		}
		this._model.needMoney = As3.floatOf(Reflect.field(param1, "money"));
		this._model.needQb = As3.floatOf(Reflect.field(param1, "qd"));
		this._model.needLev = As3.floatOf(Reflect.field(param1, "level"));
		this.setNextDate(this._model.needLev);
	}

	// ----------------------------------------------------------------
	// E4X 手译助手（类内私有——GetCropID/FarmCommand 同款元件，本类自用件：
	// INI.data 的 animals/hourglass/updataDen 元素寻径）
	// ----------------------------------------------------------------

	// INI.data 归一：Xml.parse 产物是 Document 节点，firstElement() 才是
	// 配置根 <main>；Element 直返。不改写注入物本身
	private static function iniNormalize(x:Dynamic):Xml {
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

	// `int(INI.getInstance().data.hourglass.item.length())`——E4X XMLList
	// 长度：hourglass 元素下 item 子件计数，缺位 → 0（原文 XMLList 空
	// length 0 同值）
	private static function iniListLength(parentName:String, childName:String):Int {
		var root:Xml = iniNormalize(INI.getInstance().data);
		var parent:Xml = childNamed(root, parentName);
		if (parent == null) {
			return 0;
		}
		var n:Int = 0;
		for (e in parent.elementsNamed(childName)) {
			n++;
		}
		return n;
	}

	// `INI.getInstance().data.hourglass.item[i]`——E4X XMLList 下标取件，
	// 缺位 → null（原文空 XMLList 的 @id/@type 属性串化 ""，调用侧
	// attrStr 同款处理）
	private static function hourglassItemAt(index:Int):Xml {
		var root:Xml = iniNormalize(INI.getInstance().data);
		var parent:Xml = childNamed(root, "hourglass");
		if (parent == null) {
			return null;
		}
		var n:Int = 0;
		for (e in parent.elementsNamed("item")) {
			if (n == index) {
				return e;
			}
			n++;
		}
		return null;
	}

	// E4X XMLList→String 的属性上下文：缺失属性（空 XMLList）String 化 ""
	private static function attrStr(s:String):String {
		return s == null ? "" : s;
	}

	// AS3 `sortOn("@attr", Array.NUMERIC)` 作用在 Xml 元素数组的手译：
	// 属性值数值序原地排（AS3 sortOn 无稳定保证——等值序未定义照抄，
	// 见类头 PORT-NOTE）
	private static function sortOnXmlAttrNumeric(arr:Array<Dynamic>, attr:String):Void {
		arr.sort(function(a:Dynamic, b:Dynamic):Int {
			var va:Float = As3.floatOf((cast a : Xml).get(attr));
			var vb:Float = As3.floatOf((cast b : Xml).get(attr));
			if (va < vb) {
				return -1;
			}
			if (va > vb) {
				return 1;
			}
			return 0;
		});
	}
}
