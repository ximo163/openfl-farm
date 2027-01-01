package shim;

import common.Consts;
import common.view.tip.LandInfoTip;
import common.view.tip.TipControl;
import events.CursorEvent;
import framework.layers.FarmLayer;
import framework.layers.TipLayer;
import module.FarmApplication;
import module.FarmStage;
import module.mainScene.farmLand.FarmLandsView;
import module.mainScene.farmLand.widgets.LandItemRender;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.events.TimerEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * shim.TouchInputRuntime 常显详情「移动时收起」的接线级契约（// issue #469：
 * 触屏按下前必有一次 MOUSE_MOVE 把常显详情挪到新触点——详情先跳到手指位置
 * 再消失，应在原地直接消失）。write-tests 阶段，对未实现移动冲账的现行接线
 * 失败（红面分解见各用例注）。
 *
 * 需求源（原版没有此逻辑——触屏适配层 shim，出处全标 // issue #469）：
 * - 原因节：触屏按下时鼠标事件的顺序是先 MOUSE_MOVE（移到新触点）再
 *   MOUSE_DOWN——openfl Stage.__onLimeMouseDown 先执行
 *   __dispatchPendingMouseEvent() 派发积压的移动，然后才派发按下。MOUSE_MOVE
 *   到达 TipLayer.stageMove（src/framework/layers/TipLayer.hx:120-125），把还
 *   在显示的详情经 LandInfoTip.set_mX/set_mY 移到新触点；MOUSE_DOWN 才由
 *   TouchGestureModel.onDown 的 held 冲账产出 SynthOut 收起。
 * - 要什么节：详情显示后位置固定不动直到收起；点任何别的地方详情在原来的
 *   位置消失；点另一块地旧详情在原位消失、新详情在新地块处出现，中间不出现
 *   旧内容移到新位置的画面。
 * - 实现方向原文：「不要对 MOUSE_MOVE 调用 stopPropagation /
 *   stopImmediatePropagation：光标层和场景层还要用它」——本测试的 MOUSE_MOVE
 *   一律照原样放行派发（不拦截是行为前提：TipLayer.stageMove 与接线捕获位
 *   都能看到它，断言面只钉结果不钉通道）。
 *
 * —— 被测链的组成（哪些是真件、为什么是）——
 * 替身 stage 上真实 TouchInputRuntime + 真实 FarmLayer + **真实 TipLayer**
 * （issue 测试节原文「用真实的 TipLayer」）+ 真派发 msgCenter
 * （MoveDismissMsgCenter）+ DispatchingTipControl（真 TipControl 行为 + hide()
 * 计数——收起时序的断言通道：hide 何时被调是「收起发生在 MOVE 还是 DOWN」
 * 的机器面）+ RecordingLandInfoTip（真 LandInfoTip 行为 + mX/mY 写账——
 * 「从显示到移除 x/y 没有变过」的机器面：stageMove 挪详情的唯一通道就是
 * set_mX/set_mY，LandInfoTip.as:387-397 的两条覆写把 mX/mY 落成 x/y）。
 * 出 Tip/收 Tip 的监听形态用 mid 捕获位替身（useCapture=true 对齐
 * FarmLandsView.hx:257-258 的生产形态 + target.name 含 __FarmlandItem__
 * 的路由门对齐 :948-960——监听不在被测面，它只是链的触发器；捕获位选型的
 * 关键性在「离树兜底」用例：监听挂在祖先上，渲染器离树后逐层派发到不了它，
 * 才复现生产上「hideTip 兜底」的存在理由——若挂渲染器本体，离树目标
 * at-target 那发照收，兜底永远被普通派发抢先，测不出真兜底）。
 *
 * rig 基建出处：makeStage 逐字复制自 test/shim/TouchInputWiringTest.hx
 * （append-only 纪律不抽共享基类；探针实证语义见该文件类头「eval 舞台替身」
 * 节）。叶子定位保真与 onTimer 直调接管（eval 的 300ms Timer 静默不响）
 * 同 TouchTipPlacementWiringTest 类头「时钟纪律」节；地块轻点链不需要锻造
 * 合成钟——#440 常显支无到点判定（TouchGestureModel.hx 类头），tap 全程
 * 毫秒级真时钟无妨。事件序列按 issue 测试节原文的真实顺序：MOUSE_MOVE
 * （新位置）→ MOUSE_DOWN → MOUSE_UP——触屏按下前必有一次归位移动，
 * 只派发按下和抬起会漏掉本 issue 这类问题。
 *
 * 断言坐标约定：轻点 cropLeaf 于 (600,300)——LandInfoTip 定位锚 x=mX−60、
 * y=mY−120（// legacy/decompiled/main3_v_221/scripts/common/view/tip/
 * LandInfoTip.as:387-397）即初显位 (540,180)；新触点 (150,150)。叶子定位
 * 的缩放纪律：cropLeaf 在 LandItemRender 内，渲染器 ctor 把自己缩到
 * FarmLandsView.SCALE=0.75（LandItemRender.as:30）——叶子局部坐标要
 * 除以 0.75 落到触点（600/0.75=800、300/0.75=400、150/0.75=200 全部整除，
 * 0.75 二进制精确，乘回无误差）；leaf2 是 mid 直下未缩放叶，局部即触点。「位置固定
 * 不动」的机器面 = RecordingLandInfoTip 的 mX/mY **变值**写账在显示后冻结
 * （只记值发生变化的写——stageMove 对可见详情无条件双写，同一位移的同值
 * 写不挪位不计，见类尾替身注）——x/y 由 mX/mY 派生（x=mX−60/y=mY−120
 * 恒等式），写账冻结即位置冻结，且写账能抓到「移除前最后一瞬的挪动」
 *（轮询 x/y 会错过移除后不可见的瞬态）。写账的读数通道是**显示时捕获的
 * RecordingLandInfoTip 实例引用**（getTip 建出的 ITip 即其 displayObject
 * 本体——Tip extends Sprite，Tip.hx:97-101 的 get_displayObject 返回自身，
 * 故 tipObject() 取出的 DisplayObject cast 即实例）：收起后 m_tip 置空
 *（TipLayer.remove 同步置空，TipLayer.hx:64-69——本测试自己的 m_tip==null
 * 断言依赖它），经 m_tip 回读写账必然读空；实例本体在对象层存活（并被
 * m_libs 按名缓存持有，TipLayer.as:60-95），写账随实例走，收起后仍可比对。
 *
 * 归 implement、不进本测试的面：模型分支的具体形态（纯逻辑契约归
 * test/shim/TouchGestureMoveDismissTest.hx）、m_lastX/m_lastY 在收起时用旧
 * 触点还是新触点（issue 实现方向原文点名要 implement 确认的 loseMouse 面
 * ——loseMouse 本体不读坐标（FarmLandsView.hx:404-413），合成 out 的坐标
 * 载体只影响事件载荷不进判定，无单测钉点）、html5 行为不变（目标闸归
 * TouchInput.install）、真机观感（合并后所有者确认，不阻塞合并）。
 */
@:access(framework.layers.TipLayer)
class TouchLandInfoMoveDismissWiringTest {
	public function new() {}

	// 点空白处（// issue #469 测试节原文「点另一块地、点空白处各一条」之一；
	// 要什么节「点任何别的地方……详情在原来的位置消失」）：详情显示后记下
	// x/y 与写账，按真实顺序派发 MOUSE_MOVE（新位置）→ MOUSE_DOWN → MOUSE_UP，
	// 断言详情被移除、且从显示到移除 x/y 没有变过。修复前红在三个面：
	// MOVE 派发完详情就该已收起（hide 恰一次）——现行接线的收起在 DOWN；
	// 写账在 MOVE 派发期间增长（stageMove 挪位）——修复后必须冻结
	public function test_move_then_tap_empty_space_dismisses_tip_in_place() {
		var rig = buildLandTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		showLandDetail(rig, 600, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "轻点地块详情已装载（#440 常显链前提）");
		if (tip == null) {
			return;
		}
		Assert.equals(600 - 60, tip.x, "初显 x ＝ mX−60 锚（// LandInfoTip.as:393-397）");
		Assert.equals(300 - 120, tip.y, "初显 y ＝ mY−120 锚（// LandInfoTip.as:387-391）");
		// 写账读数经显示时捕获的实例引用——收起后 m_tip 置空（remove 同步置空，
		// TipLayer.hx:64-69），经 m_tip 回读必空；实例本体存活（m_libs 按名
		// 缓存持有），写账随实例走，通道选型见类头「断言坐标约定」节
		var recTip:RecordingLandInfoTip = cast tip;
		var writesAtShow:Int = recTip.writeCount;
		// 真实顺序：MOVE（新触点 150,150——叶子挪到触点，stageX/Y 探针保真；
		// 虚拟指针同步到新触点——真机归位移动到来时指针已在新位，rig 等价面
		// 对齐真序）→ DOWN → UP（// issue #469 测试节原文的事件序）
		moveLeaf(rig.leaf2, 150, 150);
		moveVirtualPointer(rig, 150, 150);
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true));
		Assert.isTrue(rig.tipLayer.m_tip == null,
			"MOUSE_MOVE 派发完详情就该已收起（// issue #469——收起不能等到 DOWN，否则移动先到、详情跟手跳位）");
		Assert.equals(1, rig.tipCtrl.hideCalls,
			"hide 恰一次且发生在 MOVE 内（修复前此处为 0——收起在 DOWN）");
		Assert.equals(writesAtShow, recTip.writeCount,
			"MOVE 期间详情零挪位写入——从显示到此刻 x/y 没有变过（// issue #469 测试节原文）");
		// 随后 DOWN/UP：held 已清空不再收第二次（模型面钉在
		// TouchGestureMoveDismissTest，接线面钉 hide 计数不增）
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		Assert.isTrue(rig.tipLayer.m_tip == null, "全序列后详情保持移除");
		Assert.equals(1, rig.tipCtrl.hideCalls,
			"DOWN 不再收第二次——hide 计数不增（// issue #469 实现方向「随后的 onDown 因为 held 已清空，不会再收一次」）");
		Assert.equals(writesAtShow, recTip.writeCount, "到移除全程 x/y 写账冻结");
		Assert.equals(600 - 60, tip.x, "详情在原来的位置消失（x 恒 540——修复前此处是 90＝跟手跳到新触点）");
		Assert.equals(300 - 120, tip.y, "详情在原来的位置消失（y 恒 180——修复前此处是 30）");
	}

	// 点另一块地（// issue #469 要什么节「点另一块地：旧详情在原位消失，
	// 新详情在新地块处出现，中间不出现旧内容移到新位置的画面」）：旧详情在
	// MOVE 内原位收起（写账零增长），DOWN/UP 后新详情在新触点处出现——
	// TipLayer 按名缓存复用同一实例（TipLayer.as:72-88 生产形态），写账的
	// 合法增长只许出现在收起之后（重显写），收起前一笔都不许多
	public function test_move_then_tap_another_land_swaps_without_moving_old_tip() {
		var rig = buildLandTipRig();
		var landB = new LandItemRender();
		landB.name = "__FarmlandItem__1.2"; // FarmLandsView.hx:145 同款手名
		rig.mid.addChild(landB);
		var cropLeafB = new Sprite();
		cropLeafB.name = "__crop__";
		landB.addChild(cropLeafB);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		showLandDetail(rig, 600, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "A 地详情已装载");
		if (tip == null) {
			return;
		}
		// 写账读数经显示时捕获的实例引用（m_tip 收起后置空，通道选型见类头）。
		// 此用例的写账比对必须在重显之前断言——实例经 m_libs 缓存复用
		//（TipLayer.as:72-88 生产形态），B 地重显的装载写是合法增长，混进
		// 读数就分不清「收起前挪位」与「重显装载」
		var recTip:RecordingLandInfoTip = cast tip;
		var writesAtShow:Int = recTip.writeCount;
		// 点另一块地 B（新触点 150,150）：MOVE → DOWN → UP → CLICK 真实序
		//（虚拟指针随归位移动同步到新触点）
		moveScaledLeaf(cropLeafB, 150, 150);
		moveVirtualPointer(rig, 150, 150);
		cropLeafB.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true));
		Assert.isTrue(rig.tipLayer.m_tip == null,
			"MOVE 内旧详情原位消失——「中间不出现旧内容移到新位置的画面」（// issue #469 要什么节）");
		Assert.equals(writesAtShow, recTip.writeCount,
			"旧内容全程零挪位写入（修复前 stageMove 把它写到新触点，此处的红即「先跳再消失」的机器面）");
		cropLeafB.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		cropLeafB.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		cropLeafB.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		rig.tipLayer.onTimer(new TimerEvent(TimerEvent.TIMER));
		var tip2 = tipObject(rig);
		Assert.notNull(tip2, "B 地详情已出现（// issue #469「新详情在新地块处出现」）");
		if (tip2 == null) {
			return;
		}
		Assert.equals(1, rig.tipCtrl.hideCalls, "收起全程恰一次（旧详情的账），换显不再多收");
		Assert.equals(150 - 60, tip2.x,
			"新详情在新地块触点处出现（x ＝ 新 mX−60，// LandInfoTip.as:393-397 锚不变）");
		Assert.equals(150 - 120, tip2.y, "新详情 y ＝ 新 mY−120");
	}

	// 离树兜底随移动冲账走（// issue #469 实现方向原文「包括目标已离树时
	// 改调 hideTip 的兜底」）：常显目标已不在显示列表（好友农场切换重建场景
	// 树——#440 兜底行的同一形态）时，MOVE 内就要走 FarmApplication.hideTip
	// 兜底收起，不能等 DOWN。修复前红在「MOVE 派发完 hide 恰一次」（现行
	// 接线的冲账与兜底都在 DOWN 批，pump 的 fromDown 结构不变量见
	// TouchInputRuntime.hx 头注「#440」节裁决 (2)）。监听挂 mid 捕获位的
	// 选型关键性见类头——渲染器离树后逐层派发到不了捕获监听，兜底是唯一
	// 收起通道，hideCalls==1 即兜底走过的证明
	public function test_move_dismiss_of_off_stage_renderer_uses_hide_tip_fallback_in_move() {
		var rig = buildLandTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		showLandDetail(rig, 600, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "详情已装载");
		if (tip == null) {
			return;
		}
		// 写账读数经显示时捕获的实例引用（m_tip 收起后置空，通道选型见类头）
		var recTip:RecordingLandInfoTip = cast tip;
		var writesAtShow:Int = recTip.writeCount;
		// 切好友农场：整块渲染器离树（openfl removeChild 即清 stage 引用，
		// TouchLandInfoWiringTest.test_held_renderer_off_stage_falls_back_to_
		// hide_tip_once 同款形态）
		rig.mid.removeChild(rig.landA);
		moveLeaf(rig.leaf2, 150, 150);
		moveVirtualPointer(rig, 150, 150);
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true));
		Assert.isTrue(rig.tipLayer.m_tip == null,
			"离树目标的 MOVE 冲账同样即时收起——经 hideTip 兜底（// issue #469 实现方向原文）");
		Assert.equals(1, rig.tipCtrl.hideCalls,
			"hide 恰一次且发生在 MOVE 内（修复前此处为 0——兜底随冲账一起等在 DOWN 批）");
		Assert.equals(writesAtShow, recTip.writeCount, "兜底路径同样零挪位写入");
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		rig.leaf2.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		Assert.equals(1, rig.tipCtrl.hideCalls, "DOWN 不再兜底第二次（held 已随移动冲账消费）");
	}

	// 坐标没变的移动不收起（// issue #469 测试节原文「坐标没变的移动不收起」
	// 的接线面）：同一位移（触点即轻点原位 600,300）的 MOVE 后详情保持、
	// 写账冻结；收起仍走 #440 的按下冲账原路径（DOWN 内 hide 恰一次）。
	// 本用例修复前后皆绿——模型层的负断言钉在同位移动不产出
	//（TouchGestureMoveDismissTest），此条是接线完整性的稳定性契约：
	// MOVE 不拦不吞照常放行、同位不收、DOWN 路径不串
	public function test_same_position_move_keeps_tip_and_down_still_dismisses() {
		var rig = buildLandTipRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		showLandDetail(rig, 600, 300);
		var tip = tipObject(rig);
		Assert.notNull(tip, "详情已装载");
		if (tip == null) {
			return;
		}
		// 写账读数通道统一走实例引用（通道选型见类头；本条 m_tip 读数期间非空，
		// 两通道等价——统一是为了读数语义单一：写账恒随实例走）
		var recTip:RecordingLandInfoTip = cast tip;
		var writesAtShow:Int = recTip.writeCount;
		// 同一位置的 MOVE（触点不变 600,300——同点重按时原生序里的归位移动坐标不变）
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_MOVE, true));
		Assert.notNull(tipObject(rig), "坐标没变的移动不收起——详情保持");
		Assert.equals(0, rig.tipCtrl.hideCalls, "hide 未触发");
		Assert.equals(writesAtShow, recTip.writeCount,
			"变值写账冻结——stageMove 的同值双写不挪位不计账（类尾替身注），坐标面不动即不红");
		// 按下冲账原路径不动（#440）：DOWN 内收起恰一次
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		Assert.isTrue(rig.tipLayer.m_tip == null, "同点重按仍收起（#440 按下冲账路径不串）");
		Assert.equals(1, rig.tipCtrl.hideCalls, "收起恰一次");
	}

	// —— rig 基建（makeStage 逐字复制自 TouchInputWiringTest，出处与探针
	// 语义见该文件类头「eval 舞台替身」节；append-only 纪律不抽共享件）——

	private static function makeStage():Stage {
		var stage:Stage = Type.createEmptyInstance(Stage);
		// DisplayObject 层（openfl 9.5.2 DisplayObject.hx new() 的初始化行；
		// __blendMode/__drawableType 是内部 enum 不可注入，eval 未写字段读
		// 为 null——渲染面才读它们，事件/布局路径不读）
		Reflect.setField(stage, "__alpha", 1.0);
		Reflect.setField(stage, "__cacheAsBitmap", false);
		Reflect.setField(stage, "__transform", new Matrix());
		Reflect.setField(stage, "__visible", true);
		Reflect.setField(stage, "__rotation", 0.0);
		Reflect.setField(stage, "__rotationSine", 0.0);
		Reflect.setField(stage, "__rotationCosine", 1.0);
		Reflect.setField(stage, "__scaleX", 1.0);
		Reflect.setField(stage, "__scaleY", 1.0);
		Reflect.setField(stage, "__worldAlpha", 1.0);
		Reflect.setField(stage, "__worldTransform", new Matrix());
		Reflect.setField(stage, "__worldColorTransform", new ColorTransform());
		Reflect.setField(stage, "__renderTransform", new Matrix());
		Reflect.setField(stage, "__worldVisible", true);
		// InteractiveObject 层（InteractiveObject.hx new()）
		Reflect.setField(stage, "doubleClickEnabled", false);
		Reflect.setField(stage, "mouseEnabled", true);
		Reflect.setField(stage, "needsSoftKeyboard", false);
		Reflect.setField(stage, "__tabEnabled", null);
		Reflect.setField(stage, "__tabIndex", -1);
		// DisplayObjectContainer 层（DisplayObjectContainer.hx new()）
		Reflect.setField(stage, "mouseChildren", true);
		Reflect.setField(stage, "__tabChildren", true);
		Reflect.setField(stage, "__children", new Array<DisplayObject>());
		Reflect.setField(stage, "__removedChildren", new openfl.Vector<DisplayObject>());
		// Stage 层（Stage.hx new() 逐行；stage3Ds 的 Stage3D 构造回读 stage
		// 不可注入、window 耦合的 __resize/application 不补——本测试路径不读）
		Reflect.setField(stage, "__color", 0xFFFFFFFF);
		Reflect.setField(stage, "__colorSplit", [0xFF, 0xFF, 0xFF]);
		Reflect.setField(stage, "__colorString", "#FFFFFF");
		Reflect.setField(stage, "__contentsScaleFactor", 1.0);
		Reflect.setField(stage, "__currentTabOrderIndex", 0);
		Reflect.setField(stage, "__deltaTime", 0);
		Reflect.setField(stage, "__mouseX", 0.0);
		Reflect.setField(stage, "__mouseY", 0.0);
		Reflect.setField(stage, "__untransformedMouseX", 0.0);
		Reflect.setField(stage, "__untransformedMouseY", 0.0);
		Reflect.setField(stage, "__lastClickTime", 0);
		Reflect.setField(stage, "__logicalWidth", 0);
		Reflect.setField(stage, "__logicalHeight", 0);
		Reflect.setField(stage, "__displayMatrix", new Matrix());
		Reflect.setField(stage, "__displayRect", new Rectangle());
		Reflect.setField(stage, "__renderDirty", true);
		Reflect.setField(stage, "stage", stage);
		Reflect.setField(stage, "align", StageAlign.TOP_LEFT);
		Reflect.setField(stage, "allowsFullScreen", true);
		Reflect.setField(stage, "allowsFullScreenInteractive", true);
		Reflect.setField(stage, "__quality", StageQuality.HIGH);
		Reflect.setField(stage, "__scaleMode", StageScaleMode.NO_SCALE);
		Reflect.setField(stage, "showDefaultContextMenu", true);
		Reflect.setField(stage, "softKeyboardRect", new Rectangle());
		Reflect.setField(stage, "stageFocusRect", true);
		Reflect.setField(stage, "__clearBeforeRender", true);
		Reflect.setField(stage, "__forceRender", false);
		Reflect.setField(stage, "__stack", []);
		Reflect.setField(stage, "__rollOutStack", []);
		Reflect.setField(stage, "__mouseOutStack", []);
		Reflect.setField(stage, "__touchData", new Map<Int, Dynamic>());
		// Stage.__dispatchEvent 首行就读它（Stage.hx:1430 判 __enabled 决定
		// 是否包 try/catch）——空实例的 __enabled 未写字段读 null 即 falsy，
		// 走裸 dispatch（生产行为同：非异常路径两分支同结果）
		Reflect.setField(stage, "__uncaughtErrorEvents", Type.createEmptyInstance(openfl.events.UncaughtErrorEvents));
		return stage;
	}

	// 地块详情场景 rig：替身 stage + 真实 FarmLayer + mid（FarmLandsView
	// 监听位的替身容器）+ 真实 LandItemRender（landA）挂 __crop__ 作物叶
	// + 空白处替身叶 leaf2 + 全真提示链（MoveDismissMsgCenter 真派发 +
	// DispatchingTipControl + 真实 TipLayer）。注入清单同
	// TouchTipPlacementWiringTest.buildTipRig（m_dispatcher/_view/
	// m_cursorCtrl/m_layers/m_tipCtrl）；注册表只挂本测试消费的一条
	//（TIP_NAME_LAND_INFOR → RecordingLandInfoTip——真 LandInfoTip 行为 +
	// mX/mY 写账，类头「被测链的组成」节）
	private static function buildLandTipRig():LandTipRig {
		// lime Application 实例化只为 Application.current 非空（出处同
		// TouchInputWiringTest.buildFarmRig 内注）
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		// 舞台逻辑尺寸注入（openfl 9.5.2 Stage.hx 的 (default, null):Int
		// 裸字段，TouchTipPlacementWiringTest.buildTipRig 同款、eval 探针
		// 实证可写）——提示摆放链的舞台输入读它，注齐与生产 rig 同形态
		Reflect.setField(stage, "stageWidth", 1024);
		Reflect.setField(stage, "stageHeight", 600);
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl = new common.view.cursor.CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		Reflect.setField(app, "_view", farmStage);
		// 提示链全真实件（类头「被测链的组成」节）——DispatchingTipControl
		// 继承真 TipControl 全行为只加 hide 计数（收起时序断言通道）
		var center = new MoveDismissMsgCenter();
		var tipCtrl = new DispatchingTipControl(center);
		tipCtrl.register(Consts.TIP_NAME_LAND_INFOR, RecordingLandInfoTip);
		Reflect.setField(farmStage, "m_tipCtrl", tipCtrl);
		var farmLayer = new FarmLayer(app);
		stage.addChild(farmLayer);
		var mid = new Sprite();
		farmLayer.addChild(mid);
		// FarmLandsView 悬停出详情/收起详情的监听形态替身（useCapture=true
		// 对齐 FarmLandsView.hx:257-258 生产形态；路由门 target.name 含
		// __FarmlandItem__ 对齐 :948-960——监听不在被测面，只是链的触发器；
		// 捕获位选型关键性见类头）。载荷 {} 走 LandInfoTip.set_data 的非
		// FarmLand 轻路径（LandInfoTip.as:354-363——`_land = param1 as FarmLand`
		// 为 null 时 removeFarmInfo + onRemovedFromStage 即返回；eval 无素材
		// 域/配置，重路径不在被测面）
		mid.addEventListener(MouseEvent.ROLL_OVER, function(e:MouseEvent) {
			var hit:DisplayObject = Std.isOfType(e.target, DisplayObject) ? cast(e.target, DisplayObject) : null;
			if (hit != null && hit.name != null && hit.name.indexOf("__FarmlandItem__") != -1) {
				tipCtrl.show(Consts.TIP_NAME_LAND_INFOR, {});
			}
		}, true);
		mid.addEventListener(MouseEvent.ROLL_OUT, function(e:MouseEvent) {
			var hit:DisplayObject = Std.isOfType(e.target, DisplayObject) ? cast(e.target, DisplayObject) : null;
			if (hit != null && hit.name != null && hit.name.indexOf("__FarmlandItem__") != -1) {
				tipCtrl.hide();
			}
		}, true);
		var landA = new LandItemRender();
		landA.name = "__FarmlandItem__1.1"; // FarmLandsView.hx:145 同款手名
		mid.addChild(landA);
		var cropLeaf = new Sprite();
		cropLeaf.name = "__crop__";
		landA.addChild(cropLeaf);
		var leaf2 = new Sprite();
		leaf2.name = "emptyGround";
		mid.addChild(leaf2);
		// TipLayer 挂树 → BaseLayer.onAddedToStage → init（注册 center 监听
		// + stage MOUSE_MOVE + 300ms Timer——eval 上 haxe.Timer 静默不响，
		// onTimer 由测试直调驱动，TouchTipPlacementWiringTest 同款接管）
		var tipLayer = new TipLayer(tipCtrl);
		stage.addChild(tipLayer);
		return {
			stage: stage,
			app: app,
			farmLayer: farmLayer,
			mid: mid,
			tipLayer: tipLayer,
			tipCtrl: tipCtrl,
			landA: landA,
			cropLeaf: cropLeaf,
			leaf2: leaf2
		};
	}

	// 轻点出详情的全链驱动：叶定位（替身 stage 坐标换算走真实变换链——
	// 叶子挪到触点、事件 localX/Y 缺省 0 ⇒ stageX/Y = 触点，探针实证见
	// TouchTipPlacementWiringTest.touchDownAt 内注）+ 虚拟指针同步 +
	// DOWN/UP/CLICK 原版事件序（#440 常显支无到点判定，毫秒级真时钟无妨）
	// + 直调 onTimer（eval Timer 静默接管）装载详情
	private static function showLandDetail(rig:LandTipRig, x:Float, y:Float):Void {
		moveScaledLeaf(rig.cropLeaf, x, y);
		moveVirtualPointer(rig, x, y);
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		rig.cropLeaf.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		rig.tipLayer.onTimer(new TimerEvent(TimerEvent.TIMER));
	}

	// 未缩放叶挪到触点（stageX/Y 保真的 rig 等价面，TouchTipPlacementWiringTest
	// .touchDownAt 同款——leaf2 是 mid 直下 plain Sprite，缩放链恒等）
	private static function moveLeaf(leaf:Sprite, x:Float, y:Float):Void {
		leaf.x = x;
		leaf.y = y;
	}

	// LandItemRender 内作物叶挪到触点：渲染器 ctor 把自身缩到
	// FarmLandsView.SCALE=0.75（LandItemRender.as:30 `scaleX = scaleY =
	// FarmLandsView.SCALE`），局部坐标除以 0.75 才落触点；本测试全程用整除
	// 坐标（600/300/150——0.75 二进制精确，乘回零误差，类头「断言坐标约定」
	// 节），stageX/Y 与触点逐位相等
	private static function moveScaledLeaf(leaf:Sprite, x:Float, y:Float):Void {
		leaf.x = x / FarmLandsView.SCALE;
		leaf.y = y / FarmLandsView.SCALE;
	}

	// 触点即虚拟指针位（TipLayer.onTimer 读 layer.mouseX/mouseY 定位，
	// DisplayObject.get_mouseX 读 stage.__mouseX——替身注入探针实证，出处
	// TouchTipPlacementWiringTest.moveVirtualPointer 内注）
	private static function moveVirtualPointer(rig:LandTipRig, x:Float, y:Float):Void {
		Reflect.setField(rig.stage, "__mouseX", x);
		Reflect.setField(rig.stage, "__mouseY", y);
	}

	// 提示本体（TipLayer.m_tip 的 displayObject——@:access 直读；提示即
	// layer 子件，TouchTipPlacementWiringTest.tipObject 同款）。注意只用于
	// 「存在/位置」面：m_tip 收起后同步置空（TipLayer.hx:64-69），写账读数
	// 必须走显示时捕获的 RecordingLandInfoTip 实例引用（类头「断言坐标约定」
	// 节），故本文件不再有经 m_tip 回读写账的帮手——曾有的 tipWrites 在
	// write-tests round 1 被审出结构性不可满足（收起后必读 −1，与写账冻结
	// 断言矛盾）后撤除
	private static function tipObject(rig:LandTipRig):DisplayObject {
		if (rig.tipLayer.m_tip == null) {
			return null;
		}
		return rig.tipLayer.m_tip.displayObject;
	}
}

// 地块详情场景 rig 的匿名结构（buildLandTipRig 返回形；逐字段用途见该方法
// 内注）
typedef LandTipRig = {
	stage:Stage,
	app:FarmApplication,
	farmLayer:FarmLayer,
	mid:Sprite,
	tipLayer:TipLayer,
	tipCtrl:DispatchingTipControl,
	landA:LandItemRender,
	cropLeaf:Sprite,
	leaf2:Sprite
}

// hide() 计数替身（类头「被测链的组成」节）：真 TipControl 全行为照跑
//（super.hide() 真派发 TIP_HIDE——收起链全真，计数只是叠加的观察面），
// hide 何时被调是「收起发生在 MOVE 还是 DOWN」的机器面。与
// TouchLandInfoWiringTest 的同名替身 RecordingTipControl 不能复用也不能
// 撞名：同包次级类型跨模块不可见（要复用须显式 import——且那个覆写只
// 计数不派发，super(null) 无 msgCenter，它测的是路由门不验 TIP_HIDE 链），
// 而两模块定义同名类型直接编译期撞名（write-tests 阶段的实证）。本测试的
// 收起通道必须真到达 TipLayer 才成链（m_tip 置空断言面依赖 TIP_HIDE 真
// 派发），故另立此型
class DispatchingTipControl extends TipControl {
	public var hideCalls:Int = 0;

	public function new(center:interfaces.IMsgCenter) {
		super(center);
	}

	override public function hide():Void {
		hideCalls++;
		super.hide();
	}
}

// mX/mY 挪位写账替身（类头「被测链的组成」节）：真 LandInfoTip 全行为照跑
//（super.mX/mY 赋值走 LandInfoTip 覆写链——mX−60/mY−120 锚逐字不动），
// 只叠加「值发生变化的写」记账。挪详情的唯一通道是 TipLayer.stageMove 的
// mX/mY 装载（TipLayer.as:120-124），而 stageMove 对可见详情是无条件双写——
// 同一位移（坐标没变）的移动也照写同值：同值写不挪位（x/y 由 mX/mY 恒等
// 派生，值不变即位不变），只记变值写才是「从显示到移除 x/y 没有变过」的
// 机器面；写账冻结 ⇔ 位置冻结。override private setter 的编译先例见
// LandInfoTip 自身（覆写 Tip 的私有 setter，LandInfoTip.hx:343/350）与
// RedUpWindowTest.hx:357
class RecordingLandInfoTip extends LandInfoTip {
	public var writeCount:Int = 0;

	public function new() {
		super();
	}

	override private function set_mX(param1:Float):Float {
		if (param1 != this.mX) {
			writeCount++;
		}
		super.mX = param1;
		return param1;
	}

	override private function set_mY(param1:Float):Float {
		if (param1 != this.mY) {
			writeCount++;
		}
		super.mY = param1;
		return param1;
	}
}

// 真派发 IMsgCenter 替身（语义逐字复制自 TouchTipPlacementWiringTest 的
// DispatchMsgCenter，改名避同包重定义——同包次级类型跨模块不可见，
// TouchLandInfoWiringTest 的 RecordingTipControl 与本文件
// DispatchingTipControl 撞名即因此）：TIP_SHOW/TIP_HIDE 必须真到达
// TipLayer 才成链。派发语义 = openfl 同步按注册序逐个调；TipEvent 链
// 无捕获位监听（TipLayer.init 注册全是 false，TipLayer.as:106-115）
class MoveDismissMsgCenter implements interfaces.IMsgCenter {
	private var listeners:Map<String, Array<Dynamic>>;

	public function new() {
		listeners = new Map<String, Array<Dynamic>>();
	}

	public function addEventListener(param1:String, param2:Dynamic, param3:Bool = false, param4:Int = 0, param5:Bool = false):Void {
		var arr = listeners.get(param1);
		if (arr == null) {
			arr = [];
			listeners.set(param1, arr);
		}
		arr.push(param2);
	}

	public function removeEventListener(param1:String, param2:Dynamic):Void {
		var arr = listeners.get(param1);
		if (arr == null) {
			return;
		}
		arr.remove(param2);
	}

	public function dispatchEvent(param1:Event):Void {
		var arr = listeners.get(param1.type);
		if (arr == null) {
			return;
		}
		// 快照拷贝：监听器内再注册/注销不影响本轮派发（openfl 的迭代快照
		// 同款防御）
		var snapshot = arr.copy();
		for (l in snapshot) {
			l(param1);
		}
	}
}
