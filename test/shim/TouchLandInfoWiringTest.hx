package shim;

import common.view.tip.TipControl;
import events.CursorEvent;
import framework.layers.FarmLayer;
import module.FarmApplication;
import module.FarmStage;
import module.mainScene.farmLand.widgets.LandItemRender;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.display.StageAlign;
import openfl.display.StageQuality;
import openfl.display.StageScaleMode;
import openfl.events.EventDispatcher;
import openfl.events.MouseEvent;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import utest.Assert;

/**
 * shim.TouchInputRuntime 地块详情常显的接线级契约（// issue #440：触屏点击
 * 地块显示详情并保持，点别处才收起——取代长按）。write-tests 阶段，对
 * throw stub 失败。
 *
 * 需求源：spec/interaction-map.json hover-detect 条所有者修订（2026-12-28，
 * approved:true）原文「农场地块（LandItemRender，作物详情 LandInfoTip）改为
 * 点击显示——轻点地块即合成 over 调出详情，抬起后不消失；下一次在任意位置
 * 按下时合成 out 收起（点到另一块地则换成那块地的详情）。地块不再响应长
 * 按：按住多久松开都算一次点击。点击原有的工具动作（收获/播种/铲地等）照
 * 常执行，不被吞掉。荒地与扩建牌不适用本例外」+ // issue #440 行为表与
 * 兜底行。行为出处标 // issue #440 或 // spec。
 *
 * 两层受测面：
 *  - **解析面**：TouchInputRuntime.findLandInfoTarget（静态纯解析——issue
 *    原文「把『找常显目标』提成可单测的静态函数」，表驱动钉在文件前段）。
 *  - **全链面**：替身 stage 上真实 FarmLayer + 真实 LandItemRender 走
 *    「按下 → 抬起 → CLICK」原版事件序列，断言合成 ROLL_OVER/ROLL_OUT 派
 *    在哪、CLICK 是否放行、离树目标的兜底。断言只看事件到达账与调用计数
 *    账，不看 Tip 渲染（画面归 CI 场景比对/真机）。
 *
 * —— 对拍纪律（裁决登记：合成派发的 target 语义决定跨 tap 断言必须切片）——
 * synthRoll 在命中链**逐层各发一发**、每发 target=该层对象本身（TouchInput
 * Runtime.hx 的合成 ROLL 设计——openfl 捕获监听在 at-target 不触发，
 * EventDispatcher.hx:393 `capture = (event.eventPhase == CAPTURING_PHASE)`，
 * 祖先只见捕获位监听，探针实证见 TouchInputWiringTest 类头「事件语义保真
 * 面」节）。后果：#440 前的普通短点抬起补发 out 携叶子时，渲染器层的链式
 * 派发也会产出一条 target=渲染器 的 ROLL_OUT 记录——「渲染器收到 out」
 * 在实现前后**都有**，跨 tap 的全账 countOf 分不出「补发链路过」与「冲账
 * 派发」。所以多 tap 测试以「tap 前的 rollLog.length 为边界、slice 出本次
 * tap 的窗口」对拍——窗口内普通点击的 out 只携命中叶子（不带已离树的渲
 * 染器），冲账的 out 携渲染器本体，两者可辨。
 *
 * 观察通道的选型（为什么这些断言面够用）：
 *  - FarmLandsView 把 ROLL_OVER/ROLL_OUT 监听注册在**场景内容层**、
 *    useCapture=true（FarmLandsView.hx:248-249），且 onMouseEvent 的路由门
 *    只认 target.name 含 __FarmlandItem__（:869-873）——真 FarmLandsView
 *    构造需 FarmLandModel 全链，rig 以 mid 容器顶同位（场景层直接子级）+
 *    捕获位记录监听模拟这个监听形态；命中目标是否「过得了门」以断言
 *    target 身份等价表达（记录的 target == landA ≠ 命中的叶子）。
 *  - 工具动作照常执行的机器面 = CLICK 照达：渲染器本体的捕获监听
 *    （FarmLandsView.hx:151 的逐格 CLICK 注册形态；叶子命中走捕获阶段经
 *    它）+ 被点叶子的 at-target 监听各记一笔账。注意 openfl 的 at-target
 *    阶段捕获监听不触发（EventDispatcher.hx:393）——直命渲染器本体的
 *    CLICK 不会被它自己的捕获监听收到，但生产上渲染器被子件全覆盖、直命
 *    不可达（地底图/作物都是它的子件），重按同块地的接线用例也按生产形
 *    态打叶子（分辨率面已钉 find(渲染器)==渲染器）。
 *  - #321 排除不回退（issue #440 原文「派发沿用 #231 拦截设计的
 *    synthRoll——FarmLayer/RollCollection 的 ROLL_OUT 排除必须保留」）：
 *    观察通道即 #321 接线测试同款——SWITCH_CURSOR "system" 不出现
 *    （FarmLayer.onRollOut → useSystemCursor(true) 的事件面，// legacy/
 *    decompiled/main3_v_221/scripts/framework/layers/FarmLayer.as:140-146）。
 *  - 兜底 hideTip 的计数替身 RecordingTipControl：覆写 hide() 只计数不派发
 *    （真 hide 会向 m_msgCenter.dispatchEvent，替身无 msgCenter 也成立），
 *    经 Reflect.setField(farmStage, "m_tipCtrl") 注入——FarmApplication.
 *    hideTip 读 farmView.tipCtrl（FarmApplication.hx:835-839）→ FarmStage.
 *    get_tipCtrl 读 m_tipCtrl（FarmStage.hx:300-303），通道由此闭合。
 *
 * rig 基建出处：makeStage 逐字复制自 test/shim/TouchInputWiringTest.hx
 * （append-only 纪律不抽共享基类——私有静态不可达，且两文件的注入清单必须
 * 同源演化；探针实证语义见该文件类头「eval 舞台替身」节）。场景树
 * stage→farmLayer→mid→landA→cropLeaf(+leaf2)：命中链必经 FarmLayer（#321
 * 排除面成立的前提）。landA 是**真实 LandItemRender**（构造链 LandTile/
 * Byproduct/Wasteland 全轻、FarmLandsView.SCALE 是纯 Float 静位——eval 可
 * 实例化；issue 原文「若 LandItemRender 在 eval 里无法构造再把『找常显目
 * 标』单独提取」——可构造，但静态解析仍按 issue 指定提成 findLandInfoTarget
 * 单测钉死）。作物叶命名 __crop__（原版地块子件段，#382 候选 4 判据面）、
 * 渲染器命名 __FarmlandItem__1.1（FarmLandsView.hx:145 同款）。
 *
 * 裁决登记（spec/issue 沉默的边角，登记于各断言行）：
 *  - 荒地判据读 get_waste 惰性字段；测试侧用 Reflect 直写私有位 _waste 绕过
 *    set_waste（setter 触发 _wasteland.showWaste() 的素材取件，eval 无库会
 *    崩——生产写点 FarmLandsView.hx:763-773 恒经 setter 落值，行为不变）；
 *    扩建牌只挂 waste 渲染器（同出处）→ waste 门天然覆盖「扩建牌不适用」。
 *  - 荒地测试序在常显轻点**之后**：单独点荒地的行为与 #440 前形态完全相同
 *    （普通短点补发 out、无 over），先点常显地再点荒地才能钉出「收旧详情
 *    且荒地不换显」的增量面——先建 held 再按荒地是本测试红/绿的判定序。
 *  - 常显手势仍合成 MOUSE_OVER/MOUSE_OUT 对（// issue #231 hover-tip 条
 *    legacy_events 全集，SynthOver/SynthOut 形态不动——SynthOverPersistent
 *    只是 over 的常显变体）；本测试的记录监听只挂 ROLL 两型，MOUSE 两型由
 *    #231 既有契约覆盖，不重钉。
 */
class TouchLandInfoWiringTest {
	public function new() {}

	// —— findLandInfoTarget 解析面（表驱动；write-tests 阶段对 throw stub 红）——

	// 「找常显目标」的静态解析契约（// issue #440 实现方向原文：沿 parent
	// 向上找 LandItemRender；记的是渲染器本体不是命中叶子——叶子常在收获后
	// 离树，out 派不到 FarmLandsView 的捕获监听；荒地不适用）。逐行语义：
	// 作物叶子 → 外层渲染器本体；直接命中 → 本体；荒地（子件/本体两支）→
	// null；非地块树的 sprite → null；离树渲染器 → 结构解析照走（parent 链
	// 与显示列表无关——切场景后整棵子树离树的兜底归 wiring 的 stage==null
	// 检查，解析函数不掺和）；null/非显示令牌 → null（防御位）
	public function test_find_land_info_target_resolution_table() {
		var rig = buildLandRig();
		Assert.isTrue(rig.landA == TouchInputRuntime.findLandInfoTarget(rig.cropLeaf),
			"命中作物叶子 __crop__ 返回外层 LandItemRender 本体（不是叶子——叶子收获后离树，out 要派得到渲染器）");
		Assert.isTrue(rig.landA == TouchInputRuntime.findLandInfoTarget(rig.landA),
			"直接命中渲染器本体 → 本身");
		Assert.isNull(TouchInputRuntime.findLandInfoTarget(rig.leaf2),
			"命中链上没有 LandItemRender 的普通树 → null（普通手势原样）");
		// 荒地（// spec hover-detect 修订条「荒地与扩建牌不适用本例外」）：
		// _waste 私有位直写（类头裁决登记——setter 走素材取件，eval 无库）
		var wasteA = new LandItemRender();
		Reflect.setField(wasteA, "_waste", true);
		wasteA.name = "__FarmlandItem__9.9";
		rig.mid.addChild(wasteA);
		var wasteLeaf = new Sprite();
		wasteLeaf.name = "__reclaim__";
		wasteA.addChild(wasteLeaf);
		Assert.isNull(TouchInputRuntime.findLandInfoTarget(wasteLeaf),
			"荒地的子件命中 → null（waste==true 门）");
		Assert.isNull(TouchInputRuntime.findLandInfoTarget(wasteA),
			"荒地本体直接命中 → null（同门）");
		// 离树渲染器：解析是结构性的 parent 链走查，离树与否不改变结论
		//（显示判断归 wiring 的 stage==null 兜底——兜底测试钉死）；用干净的
		// 非 waste 渲染器——waste 门的行在上，离树行不能让它先触发
		var detached = new LandItemRender();
		detached.name = "__FarmlandItem__2.1";
		var detachedLeaf = new Sprite();
		detachedLeaf.name = "__crop__";
		detached.addChild(detachedLeaf);
		rig.mid.addChild(detached);
		rig.mid.removeChild(detached);
		Assert.isTrue(detached == TouchInputRuntime.findLandInfoTarget(detachedLeaf),
			"离树渲染器的子件 → 仍解析到本体（parent 链在，walk 不看显示列表）");
		// 防御位（wiring 拦截链上 target 恒为显示对象——单测钉静默不炸）
		Assert.isNull(TouchInputRuntime.findLandInfoTarget(null), "null 命中 → null");
		Assert.isNull(TouchInputRuntime.findLandInfoTarget({}), "非显示令牌 → null");
	}

	// —— 全链面：替身 stage + 真实 FarmLayer/LandItemRender（对 throw stub 红）——

	// 轻点作物叶子（issue 行为表行 1：最常见命中——地块上摞着作物剪辑）：
	// 合成 ROLL_OVER 恰一条、派在 LandItemRender 本体上（不是叶子——路由门
	// // FarmLandsView.hx:869-873 只认 __FarmlandItem__），抬起后不消失（无
	// ROLL_OUT），配对 CLICK 照达不被吞（spec 修订条「照常执行，不被吞掉」）
	public function test_tap_crop_leaf_shows_land_detail_on_renderer_and_keeps_it() {
		var rig = buildLandRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		var clicks = attachLandClicks(rig);
		var switchLog = attachSwitchLog(rig);
		tapLeaf(rig.cropLeaf);
		Assert.equals(1, countOf(rollLog, MouseEvent.ROLL_OVER, rig.landA),
			"轻点恰一条合成 ROLL_OVER、派在渲染器本体上（FarmLandsView.hx:248-249 捕获监听收得到）");
		Assert.equals(0, countOf(rollLog, MouseEvent.ROLL_OVER, rig.cropLeaf),
			"不是命中的叶子——路由门只认 __FarmlandItem__，派叶子过不了门");
		Assert.equals(0, countOf(rollLog, MouseEvent.ROLL_OUT, rig.landA),
			"抬起不收——详情保持（spec 修订条「抬起后不消失」）");
		Assert.equals(0, countOf(rollLog, MouseEvent.ROLL_OUT, rig.cropLeaf),
			"轻点不再是普通点击——叶子无补发 out（#440 前形态的 out 收尾不出现）");
		Assert.equals(1, clicks.landCapture,
			"CLICK 照达渲染器捕获监听——工具动作照常执行（FarmLandsView.hx:151 逐格注册形态）");
		Assert.equals(1, clicks.leafAtTarget,
			"CLICK 照达叶子本体——未被吞（spec 修订条「不被吞掉」）");
		Assert.isFalse(switchLog.indexOf("system") >= 0,
			"常显链走 synthRoll 的 #321 场景层排除——SWITCH_CURSOR \"system\" 不出现（// issue #440 原文「排除必须保留」）");
		Assert.equals(0, rig.tipStub.hideCalls,
			"在树的显示走派发，不触发兜底 hideTip");
	}

	// 任意位置按下收起（issue 行为表行 2）+ 记住的是渲染器不是叶子（issue
	// 实现方向原文「记 LandItemRender 本身，不要记命中叶子——叶子收获后可能
	// 被移除」）：轻点后作物素材离树（收获/铲除的显示面），再点别处旧详情
	// 照样收得掉；收起先于新手势自己的补发 out（issue 原文「先」）。
	// 按 tap 边界切片对拍（类头「对拍纪律」节——#440 前形态普通短点的补发
	// out 链式派发也会产出 target=渲染器 的记录，不切片的跨 tap countOf 分
	// 不出冲账与路过）
	public function test_press_elsewhere_dismisses_even_after_crop_leaf_removed() {
		var rig = buildLandRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		var leaf2Clicks:Array<DisplayObject> = [];
		rig.leaf2.addEventListener(MouseEvent.CLICK, function(e) leaf2Clicks.push(rig.leaf2));
		var switchLog = attachSwitchLog(rig);
		tapLeaf(rig.cropLeaf);
		var boundary = rollLog.length;
		// 收获/铲除：作物剪辑离树——若 wiring 记的是叶子，这条 out 就派不到
		// FarmLandsView，详情残留
		rig.landA.removeChild(rig.cropLeaf);
		tapLeaf(rig.leaf2);
		var after = rollLog.slice(boundary);
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OUT, rig.landA),
			"叶子已离树，收起照达渲染器——记住的是 LandItemRender 本体");
		Assert.isTrue(firstIndexOf(after, MouseEvent.ROLL_OUT, rig.landA) < firstIndexOf(after, MouseEvent.ROLL_OUT, rig.leaf2),
			"收起在先、新手势自己的补发 out 在后（issue 原文「先产生旧目标的 SynthOut」）");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OVER, rig.leaf2),
			"别处的普通按下不换显新详情（leaf2 不是常显目标）");
		Assert.equals(1, leaf2Clicks.length, "别处按下自己的 CLICK 照常放行");
		Assert.isFalse(switchLog.indexOf("system") >= 0, "收起链同样保留 #321 排除");
		Assert.equals(0, rig.tipStub.hideCalls, "渲染器在树——冲账走派发不走兜底");
	}

	// 两块地互换详情（spec 修订条原文「点到另一块地则换成那块地的详情」）：
	// over(A) 在前、按 B 时先收 A、B 抬起换成 B——且 B 是普通短点形态不再
	// 补发叶子的 out（B 走了常显支）
	public function test_tap_another_land_swaps_detail() {
		var rig = buildLandRig();
		var landB = new LandItemRender();
		landB.name = "__FarmlandItem__1.2";
		rig.mid.addChild(landB);
		var cropB = new Sprite();
		cropB.name = "__crop__";
		landB.addChild(cropB);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		tapLeaf(rig.cropLeaf);
		Assert.equals(1, countOf(rollLog, MouseEvent.ROLL_OVER, rig.landA), "A 先显");
		var boundary = rollLog.length;
		tapLeaf(cropB);
		var after = rollLog.slice(boundary);
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OUT, rig.landA), "按 B 时先收 A");
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OVER, landB), "B 抬起换成 B 的详情");
		Assert.isTrue(firstIndexOf(after, MouseEvent.ROLL_OUT, rig.landA)
			< firstIndexOf(after, MouseEvent.ROLL_OVER, landB),
			"先收旧再显新（冲账在按下、pump 于抬起前的次序）");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OUT, landB),
			"B 的详情同样保持——B 走常显支，无补发 out");
	}

	// 荒地与扩建牌不适用（spec 修订条原文「荒地与扩建牌不适用本例外」；
	// 扩建牌只挂 waste 渲染器，// FarmLandsView.hx:763-773——waste 门天然覆
	// 盖）：常显详情先挂起，再按荒地——旧详情照样收（「任意位置」含荒地），
	// 荒地自己不出 over、回到 #440 前的普通短点形态（补发 out 携命中叶子、
	// CLICK 照常）。测试序的裁决登记见类头——单独点荒地与 #440 前形态完全
	// 相同，先挂起再按才钉得出增量面
	public function test_waste_land_tap_dismisses_old_detail_but_takes_no_persistent_path() {
		var rig = buildLandRig();
		var wasteA = new LandItemRender();
		Reflect.setField(wasteA, "_waste", true); // 直写私有位，类头裁决登记
		wasteA.name = "__FarmlandItem__9.9";
		rig.mid.addChild(wasteA);
		var wasteLeaf = new Sprite();
		wasteLeaf.name = "__reclaim__";
		wasteA.addChild(wasteLeaf);
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		var wasteClicks:Array<DisplayObject> = [];
		wasteLeaf.addEventListener(MouseEvent.CLICK, function(e) wasteClicks.push(wasteLeaf));
		tapLeaf(rig.cropLeaf); // 先轻点常显地挂起详情
		var boundary = rollLog.length;
		tapLeaf(wasteLeaf);
		var after = rollLog.slice(boundary);
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OUT, rig.landA),
			"按荒地也收旧详情——「任意位置按下」含荒地");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OVER, wasteA),
			"荒地不走常显——无 ROLL_OVER（waste==false 门）");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OVER, wasteLeaf),
			"荒地子件也无 over");
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OUT, wasteLeaf),
			"荒地点击回到 #440 前形态：普通短点补发 out 携命中叶子");
		Assert.equals(1, wasteClicks.length, "荒地的 CLICK 照常执行（开垦/扩建牌通道原样）");
	}

	// 兜底行（issue 原文「若常显目标已不在显示列表（好友农场切换等），SynthOut
	// 派发已无意义，直接调 FarmApplication.hideTip()」）：轻点挂起后整块渲
	// 染器离树（切换好友农场重建场景树——SynthOut 派发链断头，FarmLandsView
	// 的捕获监听收不到），下一次按下走 hideTip 兜底、恰一次（held 随冲账消
	// 费，第二次按下不重复兜底）
	public function test_held_renderer_off_stage_falls_back_to_hide_tip_once() {
		var rig = buildLandRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		var leaf2Clicks:Array<DisplayObject> = [];
		rig.leaf2.addEventListener(MouseEvent.CLICK, function(e) leaf2Clicks.push(rig.leaf2));
		tapLeaf(rig.cropLeaf);
		var boundary = rollLog.length;
		// 切好友农场：整块渲染器离树（openfl removeChild 即清 stage 引用，
		// DisplayObjectContainer.hx:483 __setStageReference(null)）
		rig.mid.removeChild(rig.landA);
		tapLeaf(rig.leaf2);
		var after = rollLog.slice(boundary);
		Assert.equals(1, rig.tipStub.hideCalls,
			"记住的目标已离树——改调 FarmApplication.hideTip（// issue #440 兜底行，FarmApplication.hx:835）");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OUT, rig.landA),
			"离树目标无合成 ROLL_OUT 派发（派发链断头，收起走 hideTip 兜底）");
		Assert.equals(1, leaf2Clicks.length, "兜底按下自己的 CLICK 照常放行");
		tapLeaf(rig.leaf2);
		Assert.equals(1, rig.tipStub.hideCalls, "冲账只一次——held 已消费，第二次按下不再兜底");
		Assert.equals(2, leaf2Clicks.length, "第二次按下也照常点击");
	}

	// 重按同一块地（模型面已钉「不论什么目标」，wiring 面钉派发序；按生产
	// 形态打叶子——渲染器被子件全覆盖、直命不可达）：先收再显，B 无补发
	// 叶子的 out（走了常显支），两次轻点的 CLICK 都照常
	public function test_retap_same_land_flushes_then_reshows() {
		var rig = buildLandRig();
		var runtime = new TouchInputRuntime(rig.stage, rig.app);
		var rollLog = attachRollLog(rig);
		var clicks = attachLandClicks(rig);
		tapLeaf(rig.cropLeaf);
		var boundary = rollLog.length;
		tapLeaf(rig.cropLeaf);
		var after = rollLog.slice(boundary);
		Assert.equals(2, countOf(rollLog, MouseEvent.ROLL_OVER, rig.landA), "两次轻点各一条 over");
		Assert.equals(1, countOf(after, MouseEvent.ROLL_OUT, rig.landA), "重按恰一条收起");
		Assert.isTrue(firstIndexOf(after, MouseEvent.ROLL_OUT, rig.landA)
			< firstIndexOf(after, MouseEvent.ROLL_OVER, rig.landA),
			"先收再显（冲账在按下、over 在抬起）");
		Assert.equals(0, countOf(after, MouseEvent.ROLL_OUT, rig.cropLeaf),
			"重按走了常显支——叶子无补发 out");
		Assert.equals(2, clicks.landCapture, "两次轻点的工具动作都照常执行");
	}

	// —— rig 基建（makeStage 逐字复制自 TouchInputWiringTest，出处与探针语义
	// 见该文件类头「eval 舞台替身」节；append-only 纪律不抽共享件）——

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

	// 地块场景 rig：替身 stage + 真实 FarmLayer + mid（FarmLandsView 监听位
	// 的替身容器）+ 真实 LandItemRender（landA）挂 __crop__ 作物叶 + 别处的
	// leaf2。FarmApplication/FarmStage 空实例注入最小私有面（m_dispatcher/
	// _view/m_cursorCtrl/m_layers/m_tipCtrl——wiring 的读取通道 farmView/
	// cursorCtrl/getLayerByName/tipCtrl 由此闭合，比 TouchInputWiringTest 的
	// rig 多 m_tipCtrl 一项，少 CursorLayer——本测试不验光标剪辑可见性，#321
	// 排除面走 SWITCH_CURSOR 事件账）
	private static function buildLandRig():LandRig {
		// lime Application 实例化只为 Application.current 非空（出处同
		// TouchInputWiringTest.buildFarmRig 内注）
		var limeApp = new lime.app.Application();
		var stage = makeStage();
		var app:FarmApplication = Type.createEmptyInstance(FarmApplication);
		Reflect.setField(app, "m_dispatcher", new EventDispatcher());
		var farmStage:FarmStage = Type.createEmptyInstance(FarmStage);
		var ctrl = new common.view.cursor.CursorControl(app);
		Reflect.setField(farmStage, "m_cursorCtrl", ctrl);
		Reflect.setField(farmStage, "m_layers", new Array<Dynamic>());
		// farmView getter 以 Std.isOfType(this.view, FarmStage) 判定
		//（FarmApplication.hx:877-881）；hideTip 兜底读 farmView.tipCtrl
		//（FarmApplication.hx:835-839）→ 注入计数替身
		Reflect.setField(app, "_view", farmStage);
		var tipStub = new RecordingTipControl();
		Reflect.setField(farmStage, "m_tipCtrl", tipStub);
		var farmLayer = new FarmLayer(app);
		stage.addChild(farmLayer);
		var mid = new Sprite();
		farmLayer.addChild(mid);
		var landA = new LandItemRender();
		landA.name = "__FarmlandItem__1.1"; // FarmLandsView.hx:145 同款手名
		mid.addChild(landA);
		var cropLeaf = new Sprite();
		cropLeaf.name = "__crop__";
		landA.addChild(cropLeaf);
		var leaf2 = new Sprite();
		mid.addChild(leaf2);
		return {
			stage: stage,
			app: app,
			farmLayer: farmLayer,
			mid: mid,
			landA: landA,
			cropLeaf: cropLeaf,
			leaf2: leaf2,
			tipStub: tipStub
		};
	}

	// 在叶子上顺序派发原版事件形态的三连（TouchInputWiringTest.tapLeaf 同款
	//——bubbles=true 对齐 lime 合成链，localX/Y 缺省 0，容差不触发）
	private static function tapLeaf(leaf:Sprite):Void {
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_DOWN, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_UP, true));
		leaf.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
	}

	// mid 顶 FarmLandsView 位（类头注观察通道节）：捕获位记录 ROLL 两型的
	// {type, target} 到达账（useCapture=true 对齐 FarmLandsView.hx:248-249 的
	// 监听形态——合成派发是非冒泡的逐层各一发，祖先只见捕获位监听，探针实证
	// 见 TouchInputWiringTest 类头「事件语义保真面」节）
	private static function attachRollLog(rig:LandRig):Array<RollEntry> {
		var log:Array<RollEntry> = [];
		rig.mid.addEventListener(MouseEvent.ROLL_OVER, function(e:MouseEvent) {
			log.push({type: e.type, target: cast e.target});
		}, true);
		rig.mid.addEventListener(MouseEvent.ROLL_OUT, function(e:MouseEvent) {
			log.push({type: e.type, target: cast e.target});
		}, true);
		return log;
	}

	// CLICK 到达账：渲染器本体的捕获监听（FarmLandsView.hx:151 逐格注册形
	// 态；叶子命中的 CLICK 走捕获阶段经它——openfl at-target 不触发捕获监听
	//（EventDispatcher.hx:393），直命渲染器不可达不在此通道观察）+ 作物叶
	// at-target 监听
	private static function attachLandClicks(rig:LandRig):LandClickLog {
		var result:LandClickLog = {landCapture: 0, leafAtTarget: 0};
		rig.landA.addEventListener(MouseEvent.CLICK, function(e) result.landCapture++, true);
		rig.cropLeaf.addEventListener(MouseEvent.CLICK, function(e) result.leafAtTarget++);
		return result;
	}

	// SWITCH_CURSOR 观察账（#321 排除面，TouchInputWiringTest 主测试同通道）：
	// "system"＝FarmLayer.onRollOut 被合成 ROLL_OUT 触发的藏光标事件
	private static function attachSwitchLog(rig:LandRig):Array<String> {
		var log:Array<String> = [];
		rig.app.addEventListener(CursorEvent.SWITCH_CURSOR, function(e:CursorEvent) {
			log.push(e.cursorName);
		});
		return log;
	}

	private static function countOf(log:Array<RollEntry>, type:String, target:DisplayObject):Int {
		var n:Int = 0;
		for (entry in log) {
			if (entry.type == type && entry.target == target) {
				n++;
			}
		}
		return n;
	}

	private static function firstIndexOf(log:Array<RollEntry>, type:String, target:DisplayObject):Int {
		for (i in 0...log.length) {
			if (log[i].type == type && log[i].target == target) {
				return i;
			}
		}
		return -1;
	}
}

// 地块场景 rig 的匿名结构（buildLandRig 返回形；逐字段用途见该方法内注）
typedef LandRig = {
	stage:Stage,
	app:FarmApplication,
	farmLayer:FarmLayer,
	mid:Sprite,
	landA:LandItemRender,
	cropLeaf:Sprite,
	leaf2:Sprite,
	tipStub:RecordingTipControl
}

// 合成 ROLL 两型到达账的条目（attachRollLog 记录形）
typedef RollEntry = {
	type:String,
	target:DisplayObject
}

// CLICK 到达账（attachLandClicks 记录形）：landCapture＝渲染器捕获监听计
// 数（叶子命中的 CLICK 走捕获阶段经它）；leafAtTarget＝作物叶 at-target
// 监听计数
typedef LandClickLog = {
	landCapture:Int,
	leafAtTarget:Int
}

// hideTip 计数替身（类头注「观察通道的选型」节）：覆写只计数不派发——真
// hide 会向 m_msgCenter.dispatchEvent（TipControl.hx:42-46），替身无 msgCenter
// 也成立；TipControl 已 @:keep（不参与裁剪），子类无需再标
class RecordingTipControl extends TipControl {
	public var hideCalls:Int = 0;

	public function new() {
		super(null);
	}

	override public function hide():Void {
		hideCalls++;
	}
}
