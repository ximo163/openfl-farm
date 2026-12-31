package shim;

import openfl.display.InteractiveObject;
import openfl.display.MovieClip;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.text.TextField;

// PORT-NOTE: issue #58 帧脚本补偿登记表（契约由 test/shim/
// FrameScriptCompensationTest.hx 钉死）。为什么需要这层胶水：原版素材 swf 的符号关联类在
// 构造器里 addFrameScript(帧0基, frameN) 登记帧脚本，播放头到达该帧时执行
// frameN 方法体（MaoPaoFlag 的 infoTxt.text = talkInfo; stop()、RedUp 主轴
// 的 dispatchEvent(new Event("end"))）。openfl 侧资产经 swf haxelib 转换后
// 这些脚本不生效：只有 SymbolClass 绑定的符号才带 scriptSource
// （FrameScriptParser 转的 JS），且只在 html5 目标 eval、在 Haxe 实例上跑
// 不动（动态属性缺失，异常被 Log 吞）；非 js 目标整体丢弃（swf 3.4.0
// AnimateLibraryExporter/AnimateTimeline，容器内 /usr/local/lib/haxelib/
// swf/3,4,0 实测）。结果即 issue 列的已知三例：气泡文本不出现、升级动画
// 不自报 "end"、收获动画收不了尾；清查器（tools/FrameScriptAudit，#58）
// 又扫出同病一族——光标帧 1 不 stop（播放头越帧）、加载环 48 帧不回跳
// "loop"、GiftIcon 不进 "GiftMove" 循环、水花/喂食特效 15 帧不自摘、
// PackageTab 页签帧脚本不挂按钮监听（背包页签切换整链死）、newIconTip
// 不定住——登记表按符号逐条收录（消费点见各条注释）。
//
// 补偿方式遵守符号 shim 惯例（src/FarmInfoPlus.hx / handbook/architecture/
// assets.md）：不改被翻译类的原调用形态（LandTalkTag 照旧 gotoAndPlay +
// 写 talkInfo、FarmLandsView 照旧监听 "end"），接线点查本表后用 openfl
// MovieClip.addFrameScript 按原登记形态回挂（帧号是 0 基实参，与原版
// addFrameScript(23, frame24) 同形）。注意 openfl 9.5.2 的 addFrameScript
// 只在实例已挂 Timeline 时生效（否则静默丢弃）——接线必须在
// SymbolClass.afterAttach（符号绑定场景）或 LocalSwfLoader content
// （根时间轴场景）之后。
//
// 表内容逐条出自 legacy 字节码（DoABC2 构造器 + frameN 方法体）。出处写在
// 下方每条登记的行内注释（可指到反编译 .as 的写行号；swf 未反编译的
// farmui2 写 tools/FrameScriptAudit 的清查 op 流）；红测钉死的门只有两条
// issue 点名例（test/shim/FrameScriptCompensationTest.hx——删 MaoPaoFlag/
// RedUp 任一登记或改帧号/动作即红）；清查批次 2 的 32 条没有红测——
// test/TestMain.hx 对 implement 是 append-only（2026-11-25 #58 attempt-1
// 改它加注册行被整单驳回，新测试文件注册不进 main 编译不了），出处靠
// 行内注释 + PR 说明的清查报告钉住，下一轮 write-tests 可补红测。空体
// 脚本不登记——frame1 只有 return 的类（FarmInfoPlus 等）本来就无行为
// 可补，src/FarmInfoPlus.hx:14-16 的「空体不译」先例同款。

/** 一条补偿登记：libraryId 是 libraries.xml 的库 id；symbolKey 是符号
 *  导出名，空串 = 主时间轴（T3 约定，tools/TimelineTypes）；frame 是
 *  1 基帧号（= 原版 addFrameScript 的 0 基实参 + 1，与 frameN 方法名的
 *  N 恒一致）；actions 是 frameN 方法体逐句还原的动作序列。 */
typedef FrameScriptEntry = {
	libraryId:String,
	symbolKey:String,
	frame:Int,
	actions:Array<FrameScriptAction>
}

/** 帧脚本动作原语。只列已登记方法体里实际出现的形态；新形态出现时须先
 *  扩本枚举（带字节码出处）再登记，不得并入近似原语。 */
enum FrameScriptAction {
	/** 方法体里的 stop()：停在当前帧。 */
	Stop;
	/** dispatchEvent(new Event(name))：素材对外自报完成（RedUp "end"、
	 *  PackageTab 帧脚本的页签切换事件）。 */
	DispatchEvent(name:String);
	/** 具名子件 target 的 text 属性 ← 本实例同名属性 prop（MaoPaoFlag
	 *  frame24：infoTxt.text = talkInfo）。prop 的宿主通道按符号分流：有
	 *  Haxe 镜像类的是声明字段（farmui_full MaoPaoFlag.talkInfo →
	 *  src/MaoPaoFlag.hx:18，As3.childOf 的 Reflect.field 命中），纯素材
	 *  剪辑是 ClipProps 侧表动态属性（wild_ui_v_10 WildMaoPaoFlag——写面
	 *  是本表 InitSelfProp 与消费方 wild/com/shell/stage/FarmStage.hx:205，
	 *  读写同通道）；run() 先查侧表键在则读侧表，缺则回 childOf。 */
	SetText(target:String, prop:String);
	/** gotoAndPlay(label)（FarmLoading frame48 / FarmLoading_Lite frame48
	 *  的 "loop"、GiftIcon frame42 的 "GiftMove"；标签在 swf FrameLabel
	 *  tag，dump_swf.php 可证）。 */
	GotoAndPlay(label:String);
	/** gotoAndStop(frame)（PackageTab 帧脚本闭包里的页签切换）。 */
	GotoAndStop(frame:Int);
	/** if (parent != null) parent.removeChild(this)：播完自摘（FishWave
	 *  frame15、FishFoodEffect frame15）。 */
	RemoveSelf;
	/** 具名子件 childName 挂 MouseEvent.CLICK 监听，点击执行 actions
	 *  （PackageTab 帧脚本的闭包体：gotoAndStop(N) + dispatchEvent）。
	 *  每次帧脚本执行都新建闭包重挂——原版闭包同样每次进帧重建，重复
	 *  进帧监听器累积的原版行为照原样保留。 */
	AddClickListener(childName:String, actions:Array<FrameScriptAction>);
	// ==== issue #249 牧场素材族新增原语（write-tests 契约登记；字节码出处
	// 逐行在 test/fixtures/pasture-frame-scripts.json 的 cite 字段，测试侧
	// shim.PastureFrameScriptCompensationTest 钉死）。Haxe 的 switch 穷尽性
	// 检查不接受缺分支（语句位同查），run() 的执行 case 随枚举项一并按
	// 字节码语义落地——登记表行仍由 implement 阶段逐库填入。 ====
	/** gotoAndPlay(N) 数值帧号形态（aswf 嵌套时间轴的进位循环
	 *  gotoAndPlay(1)/(7)、intel_134_fla.Timeline_3 frame82 的
	 *  gotoAndPlay(2)；既有 GotoAndPlay 是标签形，数值与标签在 AS3
	 *  是两条重载，不并入——枚举头注「不得并入近似原语」同款）。 */
	GotoAndPlayFrame(frame:Int);
	/** parent.dispatchEvent(new Event(name))：aswf 动物嵌套时间轴播到
	 *  行为段末帧向父级（Animal_NNNN_D 实例）自报 "mov"/"stop"——
	 *  Animal.hx:467-468 在 _animalMC 上监听这两串驱动走/停状态机，
	 *  事件不冒泡、监听就在父实例上。原版部分字节码带
	 *  if (parent != null) 守卫（OJump），嵌套符号播放时 parent 恒有、
	 *  守卫恒真，折叠进原语语义。 */
	DispatchEventOnParent(name:String);
	/** p.num.text = "X" + num：农产品 Product<N> 符号 frame2 的件数
	 *  文本合成（num 是 ProductContainer.hx num setter 写进 ClipProps
	 *  侧表的动态属性，子件链固定 this.p.num 两级、前缀固定 "X"——
	 *  全族 293 件字节码逐字一致，参量化反而是虚造自由度）。 */
	ProductNumText;
	/** tou.<child>.visible = v（v 为 0/1 数值，AS3 Boolean 强转）：
	 *  猫头鹰/眼睛动物的表情件初始化（a1501/a1588-a1592/a1608 族
	 *  frame1）。嵌套两级路径固定 tou 起——全族字节码逐字一致。 */
	SetNestedVisible(childName:String, visible:Bool);
	/** tou.<child>.gotoAndStop(n)：同族帧脚本里的眼睛帧位
	 *  （a1501_0_fla.Timeline_20 frame1 的 e1/e2 gotoAndStop(2)）。 */
	NestedGotoAndStop(childName:String, frame:Int);
	/** trace("stop")：a1001/a1003 等 4 行 stop();trace("stop") 的第二句。
	 *  原版行为即需求，trace 通道照补。 */
	TraceLiteral(text:String);
	/** gotoAndPlay(Math.floor(Math.random() * bound))：Product 族的随机
	 *  起始帧（p1512/p1527 等 3 行，bound=70；int() 变体在正域与 floor
	 *  逐值等价，同原语收录并在登记行注字节码变体）。 */
	GotoAndPlayRandom(bound:Int);
	/** this.<prop> = <value>（OInitProp 形态，wild_ui_v_10 WildMaoPaoFlag
	 *  frame1 的 talkInfo = "" 初始化——farmui1_v_42 同族分叉先例
	 *  （FrameScriptSurveyTest 头注）证明该初始化是真行为不是空体）。 */
	InitSelfProp(prop:String, value:String);
	/** this.addEventListener(eventName, handler)：wildanimal stand 族
	 *  frame1 的悬停双监听（MouseEvent.ROLL_OVER/ROLL_OUT 常量串
	 *  "rollOver"/"rollOut"），handler 类方法体已另行提取核实为单行
	 *  gotoAndStop——listener 的行为体直接以 actions 收录（handler 方法
	 *  是帧脚本专用的私有大括号闭包级方法，语义等价不拆开造类）。 */
	AddEventListener(eventName:String, actions:Array<FrameScriptAction>);
}

class FrameScriptCompensation {
	/** 登记表（出处逐条见下方行内注释；红测门只有 issue 点名两例，见类头注）。
	 *  前两条是 issue #58 点名的已知三例之二；收获动画第三例无登记：
	 *  nc_data.php 挂 "h" 槽的三个 isAnimation 作物（158/168/334）的
	 *  *_movie.swf 不在部署包，字节码无从提取，不虚造（原版跑这份部署包
	 *  同样加载不到，收尾走 HarvestAnimationCustom 已译的 IO_ERROR →
	 *  close 路径）。其余 32 条是清查器（tools/FrameScriptAudit）扫出的实
	 *  义帧脚本里**已在移植代码里构造的符号**（消费点逐条见行内注释）；
	 *  未被构造的符号（farmui1 全族、farmui2 的 wild 系/farmui2_fla 内部
	 *  件、farmui_full 的 AddAnimation/lock_mc_46、Fertilizer 的
	 *  CursorTool2x、help.swf——牧场/后续模块批次）无补偿通道需求，登记
	 *  了也没人查表，符号立项时随符号补，全量分处置见 PR 说明的清查报告。 */
	static final entries:Array<FrameScriptEntry> = [
		{
			// farmui_full_v_40.swf DoABC2 MaoPaoFlag 构造器 addFrameScript(0,
			// frame1, 23, frame24)（MaoPaoFlag.as:17）；frame1 空体不译，
			// frame24 = infoTxt.text = talkInfo; stop()（:24-28）
			libraryId: "farmui_full_v_40",
			symbolKey: "MaoPaoFlag",
			frame: 24,
			actions: [SetText("infoTxt", "talkInfo"), Stop]
		},
		{
			// RedUp.swf DoABC2 RedUp_fla.MainTimeline 构造器 addFrameScript(133,
			// frame134)（MainTimeline.as:13）；主轴 134 帧的末帧，frame134 =
			// this.dispatchEvent(new Event("end"))（:16-19）
			libraryId: "RedUp",
			symbolKey: "",
			frame: 134,
			actions: [DispatchEvent("end")]
		},
		// ==== farmui_full_v_40 的 in-use 符号（清查批次 2，出处都是
		// legacy/decompiled/farmui_full_v_40/scripts/<类>.as）====
		{
			// AddHealth.as:15 addFrameScript(0,frame1)；frame1 = stop()。
			// 消费点 common/view/floating/AddHealthAnimation.hx:27
			libraryId: "farmui_full_v_40",
			symbolKey: "AddHealth",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorArrow.as:15 addFrameScript(0,frame1,1,frame2)；两帧各
			// stop()。消费点 module/FarmStage.hx:149-163（光标注册表）
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorArrow",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorArrow.as:19 frame2 = stop()
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorArrow",
			frame: 2,
			actions: [Stop]
		},
		{
			// CursorHand.as:15 addFrameScript(0,frame1)；frame1 = stop()。
			// 消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorHand",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorHoe.as:15；frame1 = stop()。消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorHoe",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorHook.as:15；frame1 = stop()。消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorHook",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorInsect.as:15；frame1 = stop()。消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorInsect",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorOneClickHand.as:15；frame1 = stop()。消费点
			// FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorOneClickHand",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorPesticide.as:15；frame1 = stop()。消费点
			// FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorPesticide",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorWater.as:15；frame1 = stop()。消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorWater",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorWeed.as:15；frame1 = stop()。消费点 FarmStage.hx:149-163
			libraryId: "farmui_full_v_40",
			symbolKey: "CursorWeed",
			frame: 1,
			actions: [Stop]
		},
		{
			// FarmLoading.as:17 addFrameScript(47,frame48)；frame48 =
			// gotoAndPlay("loop")（标签在帧 23，dump_swf.php sprite#680）。
			// 消费点 module/water/ModuleWater.hx:54、module/water/WaterPool.hx:512
			libraryId: "farmui_full_v_40",
			symbolKey: "FarmLoading",
			frame: 48,
			actions: [GotoAndPlay("loop")]
		},
		{
			// GiftIcon.as:17 addFrameScript(41,frame42)；frame42 =
			// gotoAndPlay("GiftMove")（标签在帧 3，dump_swf.php sprite#76）。
			// 消费点 module/uitools/widgets/ShortcutBar.hx:577
			libraryId: "farmui_full_v_40",
			symbolKey: "GiftIcon",
			frame: 42,
			actions: [GotoAndPlay("GiftMove")]
		},
		{
			// PackageTab.as:26-31 frame1：btnTool/btnFish 各挂 CLICK（闭包
			// gotoAndStop + dispatchEvent，事件名与 MyBagView 监听的
			// Consts.MSG_SWITCH_TO_* 同串），末尾 stop()
			libraryId: "farmui_full_v_40",
			symbolKey: "PackageTab",
			frame: 1,
			actions: [
				AddClickListener("btnTool", [GotoAndStop(2), DispatchEvent("tool")]),
				AddClickListener("btnFish", [GotoAndStop(3), DispatchEvent("fish")]),
				Stop
			]
		},
		{
			// PackageTab.as:33-41 frame2：btnSeed/btnFish 同款 + stop()
			libraryId: "farmui_full_v_40",
			symbolKey: "PackageTab",
			frame: 2,
			actions: [
				AddClickListener("btnSeed", [GotoAndStop(1), DispatchEvent("seed")]),
				AddClickListener("btnFish", [GotoAndStop(3), DispatchEvent("fish")]),
				Stop
			]
		},
		{
			// PackageTab.as:43-51 frame3：btnSeed/btnTool 同款 + stop()。
			// 消费点 module/warehouse/bag/MyBagView.hx:479（页签三帧开关）
			libraryId: "farmui_full_v_40",
			symbolKey: "PackageTab",
			frame: 3,
			actions: [
				AddClickListener("btnSeed", [GotoAndStop(1), DispatchEvent("seed")]),
				AddClickListener("btnTool", [GotoAndStop(2), DispatchEvent("tool")]),
				Stop
			]
		},
		{
			// SellLockIcon.as:15；frame1 = stop()（帧 1 标签 "lock"，
			// dump_swf.php sprite#536——停即锁态）。消费点
			// module/warehouse/house/widgets/PlantRenderItem / FishRenderItem
			libraryId: "farmui_full_v_40",
			symbolKey: "SellLockIcon",
			frame: 1,
			actions: [Stop]
		},
		// ==== farmui2_v_58 的 in-use 符号（swf 未反编译——baseline 登记账
		// 把 farmui2 的 59 类帧脚本族归 #58 跟踪；出处＝tools/FrameScriptAudit
		// 的 ABC 清查输出：构造器 addFrameScript 实参 + frameN 方法体 op 流）====
		{
			// ABC 清查：ctor addFrameScript(0, frame1)；frame1 =
			// stop()。消费点 common/view/floating/AddMoneyFloating.hx:29
			// （AddExpFloating 继承同构造链）
			libraryId: "farmui2_v_58",
			symbolKey: "AddAnimationEx",
			frame: 1,
			actions: [Stop]
		},
		{
			// ABC 清查：ctor addFrameScript(299, frame300)；frame300 =
			// stop()（停在末帧空帧，闪完定住）。消费点
			// module/uitools/UIController.hx:615
			libraryId: "farmui2_v_58",
			symbolKey: "newIconTip",
			frame: 300,
			actions: [Stop]
		},
		// ==== lite_ui_v_0 的 in-use 符号（出处
		// legacy/decompiled/lite_ui_v_0/scripts/<类>.as）====
		{
			// CursorHand_Lite.as:15；frame1 = stop()。消费点
			// module/lite/FarmLiteView.hx:257
			libraryId: "lite_ui_v_0",
			symbolKey: "CursorHand_Lite",
			frame: 1,
			actions: [Stop]
		},
		{
			// FarmLoading_Lite.as:15 addFrameScript(47,frame48)；frame48 =
			// gotoAndPlay("loop")（标签在帧 23，dump_swf.php sprite#9）。
			// 消费点 module/lite/FarmLiteView.hx:224/236
			libraryId: "lite_ui_v_0",
			symbolKey: "FarmLoading_Lite",
			frame: 48,
			actions: [GotoAndPlay("loop")]
		},
		// ==== Fertilizer_v_7 的 in-use 符号（出处
		// legacy/decompiled/Fertilizer_v_7/scripts/<类>.as）====
		{
			// FishFoodEffect.as:15 addFrameScript(14,frame15)；frame15 =
			// stop(); if (parent != null) parent.removeChild(this)。
			// 消费点 module/water/FishMover.hx:365
			libraryId: "Fertilizer_v_7",
			symbolKey: "FishFoodEffect",
			frame: 15,
			actions: [Stop, RemoveSelf]
		},
		{
			// Cursor_FishFood_1.as:15；frame1 = stop()。消费点
			// common/view/cursor/CursorTool.hx:57（鱼食光标）
			libraryId: "Fertilizer_v_7",
			symbolKey: "Cursor_FishFood_1",
			frame: 1,
			actions: [Stop]
		},
		{
			// Cursor_FishFood_2.as:15；frame1 = stop()。消费点同上
			libraryId: "Fertilizer_v_7",
			symbolKey: "Cursor_FishFood_2",
			frame: 1,
			actions: [Stop]
		},
		{
			// Cursor_FishFood_3.as:15；frame1 = stop()。消费点同上
			libraryId: "Fertilizer_v_7",
			symbolKey: "Cursor_FishFood_3",
			frame: 1,
			actions: [Stop]
		},
		{
			// Cursor_FishFood_4.as:15；frame1 = stop()。消费点同上
			libraryId: "Fertilizer_v_7",
			symbolKey: "Cursor_FishFood_4",
			frame: 1,
			actions: [Stop]
		},
		// ==== water_ui_v_0 的 in-use 符号（出处
		// legacy/decompiled/water_ui_v_0/scripts/<类>.as）====
		{
			// CursorFishNet.as:15；frame1 = stop()。消费点
			// module/FarmStage.hx:162、module/water/WaterController.hx:392
			libraryId: "water_ui_v_0",
			symbolKey: "CursorFishNet",
			frame: 1,
			actions: [Stop]
		},
		{
			// CursorFishNetAll.as:15；frame1 = stop()。消费点
			// module/FarmStage.hx:163、module/water/WaterController.hx:393
			libraryId: "water_ui_v_0",
			symbolKey: "CursorFishNetAll",
			frame: 1,
			actions: [Stop]
		},
		{
			// FishWave_0.as:15 addFrameScript(14,frame15)；frame15 =
			// if (parent != null) parent.removeChild(this)。消费点
			// module/water/WaterPool.hx:231（showWaterFlower 四方向水花）
			libraryId: "water_ui_v_0",
			symbolKey: "FishWave_0",
			frame: 15,
			actions: [RemoveSelf]
		},
		{
			// FishWave_1.as:15；frame15 同款自摘。消费点同上
			libraryId: "water_ui_v_0",
			symbolKey: "FishWave_1",
			frame: 15,
			actions: [RemoveSelf]
		},
		{
			// FishWave_2.as:15；frame15 同款自摘。消费点同上
			libraryId: "water_ui_v_0",
			symbolKey: "FishWave_2",
			frame: 15,
			actions: [RemoveSelf]
		},
		{
			// FishWave_3.as:15；frame15 同款自摘。消费点同上
			libraryId: "water_ui_v_0",
			symbolKey: "FishWave_3",
			frame: 15,
			actions: [RemoveSelf]
		},
		// ==== 签到翻牌窗口两素材库（issue #245；出处
		// legacy/decompiled/CardsGameWindow_v_0/scripts/ 与
		// CardsGameWindowActivity_v_0/scripts/，CI 反编译产物）====
		{
			// CardsGameWindow.as:30 addFrameScript(0,frame1)；frame1（:33-46）
			// closeBtn/yellowBtn/yellowBtn_vip 各挂 CLICK——闭包
			// dispatchEvent(new Event("closeCardsGameWindow"/"openVipLink"))
			// （:35-45）。消费点 module/cardsgame/CardsGameWindow.hx addWindow
			// （_window 监听两串事件开窗/开黄钻）
			libraryId: "CardsGameWindow_v_0",
			symbolKey: "CardsGameWindow",
			frame: 1,
			actions: [
				AddClickListener("closeBtn", [DispatchEvent("closeCardsGameWindow")]),
				AddClickListener("yellowBtn", [DispatchEvent("openVipLink")]),
				AddClickListener("yellowBtn_vip", [DispatchEvent("openVipLink")])
			]
		},
		{
			// 活动库同名符号同文帧脚本（CardsGameWindowActivity_v_0/scripts/
			// CardsGameWindow.as:34 addFrameScript(0,frame1)，:37-48 同三监听
			// 两事件）。消费点同上（活动态窗口）
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindow",
			frame: 1,
			actions: [
				AddClickListener("closeBtn", [DispatchEvent("closeCardsGameWindow")]),
				AddClickListener("yellowBtn", [DispatchEvent("openVipLink")]),
				AddClickListener("yellowBtn_vip", [DispatchEvent("openVipLink")])
			]
		},
		{
			// Timeline_7.as:12 addFrameScript(0,frame1)；frame1 = stop()
			// （:17）。3 帧品图符号（giftMc）靠它钉播放头。消费点：嵌套符号
			// shim cardsGameWindowActivity_fla.Timeline_7 构造器直挂（不经
			// SymbolClass.bind）
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindowActivity_fla.Timeline_7",
			frame: 1,
			actions: [Stop]
		},
		{
			// Timeline_8.as:17 addFrameScript(0,frame1)；frame1 = stop()
			// （:22）。2 帧符号（giftNameMc1）第 2 帧空白，stop() 防越帧白闪。
			// 消费点：嵌套符号 shim cardsGameWindowActivity_fla.Timeline_8
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindowActivity_fla.Timeline_8",
			frame: 1,
			actions: [Stop]
		},
		{
			// Timeline_9.as:12 addFrameScript(0,frame1)；frame1 = stop()
			// （:17）。3 帧品名帧组，帧号即 dhID 里程碑位。消费点：嵌套符号
			// shim cardsGameWindowActivity_fla.Timeline_9
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindowActivity_fla.Timeline_9",
			frame: 1,
			actions: [Stop]
		},
		{
			// Timeline_10.as:12 addFrameScript(0,frame1)；frame1 = stop()
			// （:17）。3 帧已兑态品名板（giftNameMc2）。消费点：嵌套符号
			// shim cardsGameWindowActivity_fla.Timeline_10
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindowActivity_fla.Timeline_10",
			frame: 1,
			actions: [Stop]
		},
		{
			// Timeline_22.as:12 addFrameScript(0,frame1)；frame1 = stop()
			// （:17）。3 帧实物卡三态帧组（giftBtn 帧 1 可领/已领、帧 2 天数
			// 不足），stop() 防自动滚帧。消费点：嵌套符号 shim
			// cardsGameWindowActivity_fla.Timeline_22
			libraryId: "CardsGameWindowActivity_v_0",
			symbolKey: "CardsGameWindowActivity_fla.Timeline_22",
			frame: 1,
			actions: [Stop]
		},
		// ==== plane_v_0 的 in-use 符号（issue #302；出处
		// legacy/decompiled/plane_v_0/scripts/<类>.as；库内其余三符号
		// PlaneWindow/PlaneAnimation/PlaneConfirmIcon 构造器零 addFrameScript，
		// 无登记——空体无行为可补）====
		{
			// LandCropEffect.as:12 addFrameScript(74,frame75)；frame75 =
			// if (parent != null) parent.removeChild(this)（:15-21）——75 帧
			// 特效的末帧自摘。消费点 module/mainScene/farmLand/
			// FarmLandsView.hx:697（playLandEffect 地块全熟特效：addChild +
			// play()，缺登记即特效播完不自摘、地块上永久叠残影，
			// FishWave frame15 同族）
			libraryId: "plane_v_0",
			symbolKey: "LandCropEffect",
			frame: 75,
			actions: [RemoveSelf]
		}
		// issue #459 装饰素材族（diy/<n>.swf 729 件）帧级动作面全族清查
		//（tools/gen_decor_libs.py audit_frame_scripts，tag 流走查）：
		// 仅 diy/45/diy/213 带 DoABC。diy/45 的 45_fla.sprite2_2 构造器
		// OThis/OScope/OConstructSuper/ORetVoid 五 op 空壳——空体不登记。
		// diy/213 的文档类 1_fla.MainTimeline frame1 是 bg_mc/mask_mc 的
		// cacheAsBitmap+mask 配对（位图遮罩）——不进本登记表，走
		// help.swf 先例的接线胶水路（frame-scripts.md 例外二同款：
		// shim/Diy213MaskWiring.hx + LocalSwfLoader.attachContent 按
		// libraryId 挂载；登记表原语通道不适配声明存取器属性写，
		// 扩枚举会破 PastureFrameScriptCompensationTest 的穷尽式
		// switch——该测试 append-only 不可改）
	];

	/** issue #249 牧场素材族登记（1622 行）：机械生成于
	 *  PastureFrameScriptRegistry.hx（tools/gen_pasture_frame_registry.py，
	 *  数据源 test/fixtures/pasture-frame-scripts.json 的 DoABC 全量提取
	 *  权威数据，逐行行内 cite 注字节码出处），与手写 entries 同查。生成
	 *  登记体量 ~8k 行，单独成文件整体重写，不挤进本文件手写登记表。 */
	static final pastureEntries:Array<FrameScriptEntry> = PastureFrameScriptRegistry.rows();

	/** 手写登记（农场侧，含 #58 点名三例）+ 生成登记（#249 牧场族）的
	 *  合查视图；纯静态数据，首次查询后缓存。 */
	static var mergedEntries:Array<FrameScriptEntry> = null;

	static function allEntries():Array<FrameScriptEntry> {
		if (mergedEntries == null) {
			mergedEntries = entries.concat(pastureEntries);
		}
		return mergedEntries;
	}

	/** 查 (libraryId, symbolKey) 的全部补偿登记，按 frame 升序。未登记
	 *  的组合返回 []——含空体脚本的键（空体=无行为可补）与整个 swf 无
	 *  帧脚本的符号。 */
	public static function entriesFor(libraryId:String, symbolKey:String):Array<FrameScriptEntry> {
		var out:Array<FrameScriptEntry> = [
			for (e in allEntries()) if (e.libraryId == libraryId && e.symbolKey == symbolKey) {
				libraryId: e.libraryId, symbolKey: e.symbolKey, frame: e.frame, actions: e.actions.copy()
			}
		];
		out.sort(function(a:FrameScriptEntry, b:FrameScriptEntry):Int {
			return a.frame - b.frame;
		});
		return out;
	}

	/** 运行时接线（显示层行为，单测不覆盖——CI web-build/web-smoke 与画面
	 *  比对负责）：查表登记的帧脚本按原 0 基实参回挂到已挂 Timeline 的剪辑
	 *  上（openfl Timeline.__addFrameScript 用 set——同帧的 scriptSource
	 *  残骸（html5 侧 eval 出的跑不动 JS）被顶掉，不会双跑）。调用点必须
	 *  在 Timeline 已挂上之后（SymbolClass.attach / LocalSwfLoader content），
	 *  addFrameScript 在无 Timeline 的实例上是静默无操作。 */
	public static function attach(target:MovieClip, libraryId:String, symbolKey:String):Void {
		var list:Array<FrameScriptEntry> = entriesFor(libraryId, symbolKey);
		for (e in list) {
			var actions:Array<FrameScriptAction> = e.actions;
			target.addFrameScript(e.frame - 1, function():Void {
				run(actions, target);
			});
		}
	}

	/** frameN 方法体逐动作执行。原语语义见 FrameScriptAction 各项注释；
	 *  具名子件经 As3.childOf（先字段后 getChildByName，时间轴 PlaceObject
	 *  命名的子件走后者），AS3 的 String 强转（null → "null"）以 Std.string
	 *  同形。子件缺失留痕不抛（原版此处 NPE，deviations 候选级差异）。
	 *  gotoAndStop/gotoAndPlay 在方法体内跳帧后，openfl Timeline.__goto
	 *  会评估目标帧自己的帧脚本（含再挂监听）——与 Flash 进帧即跑帧脚本
	 *  同序。对单测公开（#249 review-impl 起）：执行通道（SetText/
	 *  InitSelfProp 动态属性的读写同源）是 eval 可驱动的行为面，红测
	 *  test/shim/FrameScriptCompensationChannelTest 直接跑登记行钉通道；
	 *  attach 全链要 Timeline 显示层，照旧不进单测。 */
	public static function run(actions:Array<FrameScriptAction>, target:MovieClip):Void {
		for (a in actions) {
			switch (a) {
				case SetText(childName, propName):
					var child:Dynamic = As3.childOf(target, childName);
					if (Std.isOfType(child, TextField)) {
						// 读通道与写通道同源（review-impl 驳回点）：原版
						// frameN 体的 this.<prop> 是同一条属性，端口里它落在
						// 哪条通道取决于符号宿主——侧表键在则读侧表（写面：
						// 本表 InitSelfProp 与无镜像类符号的消费方，wild
						// FarmStage.hx:205），否则回 childOf（镜像类声明字段/
						// 具名子件）。两通道按端口纪律互斥（有真声明字段时
						// 消费方写真字段不用侧表——GrassCutter.hx:41
						// PORT-NOTE），任一实例只有一条真通道，先查侧表不
						// 改 farm 侧行为
						var value:Dynamic = ClipProps.has(target, propName)
							? ClipProps.get(target, propName)
							: As3.childOf(target, propName);
						cast(child, TextField).text = Std.string(value);
					} else {
						trace("FrameScriptCompensation: 子件缺失 " + childName + "（" + Type.getClass(target) + "）");
					}
				case Stop:
					target.stop();
				case DispatchEvent(name):
					target.dispatchEvent(new Event(name));
				case GotoAndPlay(label):
					target.gotoAndPlay(label);
				case GotoAndStop(frame):
					target.gotoAndStop(frame);
				case RemoveSelf:
					if (target.parent != null) {
						target.parent.removeChild(target);
					}
				case AddClickListener(childName, clickActions):
					var child:Dynamic = As3.childOf(target, childName);
					if (Std.isOfType(child, InteractiveObject)) {
						// 闭包每次执行帧脚本都重建重挂（原版同款，见枚举项
						// 注释）；点击体内 run 复入本函数
						cast(child, InteractiveObject).addEventListener(MouseEvent.CLICK, function(event:MouseEvent):Void {
							run(clickActions, target);
						});
					} else {
						trace("FrameScriptCompensation: 子件缺失 " + childName + "（" + Type.getClass(target) + "）");
					}
				// ==== issue #249 牧场族原语的执行语义（字节码逐句对应，
				// 出处见枚举项注释与 fixture 行 cite） ====
				case GotoAndPlayFrame(frame):
					// gotoAndPlay(OInt N)：数值帧号重载（openfl 的 frame
					// 参数是 Dynamic，Int 直传）
					target.gotoAndPlay(frame);
				case DispatchEventOnParent(name):
					// parent.dispatchEvent(new Event(name))：无守卫形的裸调用
					// 与 OJump 守卫形折叠——嵌套符号播放时 parent 恒有；防御
					// null 取守卫形语义（静默），无守卫形在同场景下原版即
					// NPE，不可达路径无从分叉
					if (target.parent != null) {
						target.parent.dispatchEvent(new Event(name));
					}
				case ProductNumText:
					// p.num.text = "X" + num：num 是 ProductContainer num
					// setter 写进 ClipProps 侧表的动态属性（读写同通道，
					// lessons #10 铁律）；AS3 的 + 拼接 null → "null"，
					// Std.string 同形
					var p:Dynamic = As3.childOf(target, "p");
					var numTf:Dynamic = p == null ? null : As3.childOf(p, "num");
					if (Std.isOfType(numTf, TextField)) {
						cast(numTf, TextField).text = "X" + Std.string(ClipProps.get(target, "num"));
					} else {
						trace("FrameScriptCompensation: 子件缺失 p.num（" + Type.getClass(target) + "）");
					}
				case SetNestedVisible(childName, visible):
					// tou.<child>.visible = 0/1（AS3 Boolean 强转在登记侧已
					// 折成 Bool——字节码操作数只有 0/1 两态）
					var tou:Dynamic = As3.childOf(target, "tou");
					var child:Dynamic = tou == null ? null : As3.childOf(tou, childName);
					if (Std.isOfType(child, openfl.display.DisplayObject)) {
						cast(child, openfl.display.DisplayObject).visible = visible;
					} else {
						trace("FrameScriptCompensation: 子件缺失 tou." + childName + "（" + Type.getClass(target) + "）");
					}
				case NestedGotoAndStop(childName, frame):
					// tou.<child>.gotoAndStop(n)
					var tou:Dynamic = As3.childOf(target, "tou");
					var child:Dynamic = tou == null ? null : As3.childOf(tou, childName);
					if (Std.isOfType(child, MovieClip)) {
						cast(child, MovieClip).gotoAndStop(frame);
					} else {
						trace("FrameScriptCompensation: 子件缺失 tou." + childName + "（" + Type.getClass(target) + "）");
					}
				case TraceLiteral(text):
					// trace("stop") 原句照搬——原版行为即需求
					trace(text);
				case GotoAndPlayRandom(bound):
					// gotoAndPlay(Math.floor(Math.random() * bound))：
					// random()*bound ∈ [0,bound) 正域，floor 与 int() 变体
					// 逐值等价（登记行注字节码变体）
					target.gotoAndPlay(Math.floor(Math.random() * bound));
				case InitSelfProp(prop, value):
					// this.<prop> = <value>（OInitProp）：素材剪辑动态属性
					// 初始化，ClipProps 侧表通道（与消费方读取同通道——
					// talkInfo 的写面 LandTalkTag 同款）
					ClipProps.set(target, prop, value);
				case AddEventListener(eventName, listenerActions):
					// this.addEventListener(常量事件串, handler)：handler 类
					// 方法体已折进 listenerActions（枚举项注释）；每次进帧
					// 重挂与 AddClickListener 同款保留
					target.addEventListener(eventName, function(event:Event):Void {
						run(listenerActions, target);
					});
			}
		}
	}
}
