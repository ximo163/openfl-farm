package shim;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.UncaughtErrorEvents;
import openfl.geom.Rectangle;
import shim.Scale9Skin;
import utest.Assert;

/**
 * issue #478（write-tests 阶段，对现状失败）：九宫格补偿实例的三处全局
 * 登记——states/compensated 静态表（Scale9Skin.hx:119/:128）+ 实例级
 * Event.ENTER_FRAME 监听（openfl 把带帧监听的对象推进静态
 * DisplayObject.__broadcastEvents，DisplayObject.hx:1171-1186）——现状在
 * compensate 时无条件登记、永不清理：仓库列表每次打开整批重建瓦片，旧
 * 实例三处全被全局表钉死，~10 MB/次的内存只涨不落（#478 用户报告）。
 *
 * #478 定下的语义（期望值出处 // issue #478）：登记只在**舞台期间**存活——
 * 上舞台登记一次；下舞台三处全部清空；再上舞台恢复。离屏改宽高不再有
 * 帧广播兜底（这正是泄漏根因的另一半），离屏直绘消费者
 *（com.qzone.qui.effects.TweenEffect.getSnap 的 BitmapData.draw 快照、
 * tools/Scale9RenderProbe.hx 探针）改走 relayoutNow 显式重排，结果与
 * #478 前手动 dispatchEvent(ENTER_FRAME) 同值。
 *
 * 为什么这归单测面（Scale9SkinHitTest 类头同分工先例）：登记/清理是纯
 * 记账（计数 + hasEventListener + 宿主变换，全是不需要渲染、不需要真实
 * 帧循环的内存态），补偿构造全链（rasterizeSlices 的 BitmapData.draw、
 * getBounds、relayout）在 --interp 实测跑通；真正的漏内存量测归
 * scripts/android/repeat.py 真机面（容器内不可跑，unverified 列表）。
 *
 * 舞台垫法（本文件自带，不动 test/support/FakeStage.hx——它给
 * FrameTimerTest 钉真 window.frameRate，而本文件要求相反方向，见下）：
 * Type.createEmptyInstance(Stage) 跳过 ctor + Reflect 补钉四字段
 *（LevelUpWindowTest.makePopupStage 同款手法），其中 **window 恒钉
 * null**——与既有垫子反向：PlayerBox.rasterScale() 读
 * stage.window.width*scale，空实例 Window 两字段皆 null（eval 上 null
 * 算术崩），null 走它的早退分支恒 k=1.0，切片几何与 test.hxml 既有
 * ButtonOrange 表（k=1）逐值一致。皮肤的 add/remove 一律挂在真 Sprite
 * 根容器上（真 ctor 带全 __children/__removedChildren——openfl
 * removeChild 落 __removedChildren.push，DisplayObjectContainer.hx:488），
 * 假舞台只当舞台锚。
 *
 * 登记观察口（不发明公共 API）：
 * - @:privateAccess Scale9Skin.states/.compensated 计数——#478 的对象
 *   就是这两张表（HitTest 的 @:privateAccess __hitTest 同款内部锚先例；
 *   states 值类型是模块私有 typedef，只迭代键、不经名字引用它）；
 * - hasEventListener(Event.ENTER_FRAME)/监听份数——openfl
 *   removeEventListener 清空键后 __eventMap.remove(type)
 *（EventDispatcher.hx:327），hasEventListener==false 即「帧监听已从
 *   广播表整体摘除」的充分观测；
 * - 宿主 Sprite 的反缩放与右下角片落位——relayout 数学期望值同
 *   test/shim/Scale9SkinTest.hx 的 testLayoutButtonOrange120x25
 *   （k=1 切点 x [0,4,37,42]、y [0,6,15,21]；64×25 落位右下片 x=59、
 *   y=19——取整边界，与 slices() 自然坐标的 59.25/18.75 不是一套，别混）。
 *
 * 全局静态残留与增量断言：现状（#478 前）states/compensated 对历史套件
 * 的皮肤永久累积，绝对计数必然被污染——一律先取基线再断言增量。
 *
 * 红绿契约：用例 1-8、11 对现状失败（登记不清/离屏不收敛/stub 抛
 * not implemented——现状即 pre-fix 基线，工作树无实现改动）；用例
 * testOnstageEnterFrameDispatchStillConverges 与
 * testOnstageDoubleCompensateKeepsSingleHostAndRegistration 是 must-keep
 * 门（现状绿、#478 后也必须绿）：在屏帧收敛与重复补偿幂等是 #107/#229
 * 已验收的行为，#478 只准收走「离屏」那一半。
 */
class Scale9SkinStageRegistrationTest {
	// 共享假舞台（见类头垫法）。全文件一只：stageHooked 是补偿类的一次性
	// 静态布尔，首次补偿发生在哪个 stage 上就永久挂哪个——本文件 setup
	// 幂等装钉、teardown 还原 Lib.current.stage（其余套件不设
	// Lib.current.stage，本文件确定性拥有这个钩）
	private static var sharedStage:Stage = null;
	private static var savedCurrentStage:Stage = null;

	// 遍历中途离场注入器（testSweepWithMidPassUnstageDoesNotSkipOthers
	// 专用）：priority 0 早于补偿兜底的 -1000，同一 RENDER 派发内先摘
	// midPassRemove——「遍历重排的过程中有实例离开舞台」的可注入时序
	private static var midPassRemove:MovieClip = null;
	private static var mutatorHooked:Bool = false;

	public function new() {}

	function setup() {
		if (sharedStage == null) {
			sharedStage = Type.createEmptyInstance(Stage);
			Reflect.setField(sharedStage, "stage", sharedStage);
			// addChild 落子容器字段（LevelUpWindowTest.makePopupStage 同款）
			Reflect.setField(sharedStage, "__children", []);
			// Stage.__dispatch 进门就读它（support.FakeStage 头注同条）
			Reflect.setField(sharedStage, "__uncaughtErrorEvents", new UncaughtErrorEvents());
			// window 恒 null：rasterScale() 的早退分支恒 k=1（见类头）
			Reflect.setField(sharedStage, "window", null);
		}
		savedCurrentStage = openfl.Lib.current.stage;
		Reflect.setField(openfl.Lib.current, "stage", sharedStage);
		if (!mutatorHooked) {
			sharedStage.addEventListener(Event.RENDER, function(e:Event):Void {
				if (midPassRemove == null) return;
				var victim = midPassRemove;
				midPassRemove = null;
				if (victim.parent != null) {
					victim.parent.removeChild(victim);
				}
			}, false, 0);
			mutatorHooked = true;
		}
	}

	function teardown() {
		Reflect.setField(openfl.Lib.current, "stage", savedCurrentStage);
		midPassRemove = null;
	}

	// 合成 ButtonOrange 形态皮肤（Scale9SkinHitTest.buildCompensatedSkin
	// 同款 42×21 矩形 + char#580 DefineScalingGrid [85,745,110,295] twips ÷20；
	// libraryId/symbolName 只作切片缓存键，Scale9Skin.hx:516-520——key
	// 逐用例唯一，防栅格化产物串味）
	private function buildSkin(key:String):MovieClip {
		var skin = new MovieClip();
		skin.graphics.beginFill(0xF7941E);
		skin.graphics.drawRect(0, 0, 42, 21);
		skin.graphics.endFill();
		skin.scale9Grid = new Rectangle(4.25, 5.5, 33.0, 9.25);
		Scale9Skin.compensate(skin, "stageReg", key);
		return skin;
	}

	// states 键数（值类型是模块私有 typedef——只数键，不引用值类型名）
	private function countStates():Int {
		var states = @:privateAccess Scale9Skin.states;
		var n = 0;
		for (k in states.keys()) {
			n++;
		}
		return n;
	}

	private function countCompensated():Int {
		return @:privateAccess Scale9Skin.compensated.length;
	}

	// 指定事件类型的监听份数（hasEventListener 只答有无；份数防
	// ADDED_TO_STAGE 重挂叠加——CacheHiResWiringTest 的 @:privateAccess
	// __filters 同款 openfl 内部锚）
	private function listenerCount(obj:DisplayObject, type:String):Int {
		var eventMap = @:privateAccess obj.__eventMap;
		if (eventMap == null) return 0;
		var list = eventMap.get(type);
		return list == null ? 0 : list.length;
	}

	// 宿主 = 补偿结构里的反缩放单 Sprite（compensateSelf 唯一 addChild；
	// #478 指定的重复补偿检测形态「scale9Grid==null + 单 Sprite 宿主」）
	private function hostOf(skin:MovieClip):Sprite {
		return cast skin.getChildAt(0);
	}

	// 测试根容器：真 Sprite（带全容器字段，见类头）挂到共享假舞台
	private function newRoot():Sprite {
		var root = new Sprite();
		sharedStage.addChild(root);
		return root;
	}

	// 一轮重排遍历（实现形态无关的并驱）：stage 级 RENDER（补偿的兜底
	// 遍历通道，Scale9Skin.hx:748-753）+ 逐实例 ENTER_FRAME（实例级收敛
	// 通道，:640）。两条都是 #107 定下的收敛入口，#478 只收走「离屏」
	// 一半——在屏实例两条都必须照常工作
	private function pumpPass(mcs:Array<MovieClip>):Void {
		sharedStage.dispatchEvent(new Event(Event.RENDER));
		for (mc in mcs) {
			mc.dispatchEvent(new Event(Event.ENTER_FRAME));
		}
	}

	// 离屏补偿不再登记（#478 语义核心）：结构改造照常发生（登记≠结构），
	// 三处全局登记等到上舞台才有。现状红：compensate 时无条件登记
	//（Scale9Skin.hx:636-640）
	function testOffstageCompensateRegistersNothing() {
		var s0 = countStates();
		var c0 = countCompensated();
		var skin = buildSkin("regOff");
		// issue #478：全局的表里只留正在舞台上的实例
		Assert.equals(s0, countStates(), "离屏 compensate：states 不得登记");
		Assert.equals(c0, countCompensated(), "离屏 compensate：compensated 不得登记");
		Assert.isFalse(skin.hasEventListener(Event.ENTER_FRAME), "离屏 compensate：不得挂实例级帧监听");
		// 登记推迟 ≠ 结构推迟：吸收与九宫格宿主照常（现状绿、#478 后必须仍绿）
		Assert.isNull(skin.scale9Grid, "补偿结构照常：scale9Grid 置 null（吸收完成）");
		Assert.equals(1, skin.numChildren, "补偿结构照常：单宿主 Sprite");
		Assert.equals(9, hostOf(skin).numChildren, "补偿结构照常：9 切片");
	}

	// 上舞台登记一次、下舞台三处全清、再上恢复（issue #478 验收三条，
	// 一条用例走完整个环）。现状红：removeChild 后三处全部原样留着
	function testStageLifecycleRegistersClearsAndRestores() {
		var root = newRoot();
		var s0 = countStates();
		var c0 = countCompensated();
		var skin = buildSkin("regCycle");
		root.addChild(skin);
		// 上舞台：登记恰好一次（issue #478）
		Assert.equals(s0 + 1, countStates(), "上舞台：states 登记一次");
		Assert.equals(c0 + 1, countCompensated(), "上舞台：compensated 登记一次");
		Assert.isTrue(skin.hasEventListener(Event.ENTER_FRAME), "上舞台：实例级帧监听挂上");
		root.removeChild(skin);
		// 下舞台：三处登记全部清空（issue #478）——现状红：一处都不清
		Assert.equals(s0, countStates(), "下舞台：states 表项清空");
		Assert.equals(c0, countCompensated(), "下舞台：compensated 表项清空");
		Assert.isFalse(skin.hasEventListener(Event.ENTER_FRAME), "下舞台：帧监听摘除");
		// 再上舞台：恢复（issue #478）
		root.addChild(skin);
		Assert.equals(s0 + 1, countStates(), "再上舞台：登记恢复");
		Assert.isTrue(skin.hasEventListener(Event.ENTER_FRAME), "再上舞台：帧监听恢复");
		root.removeChild(skin);
		Assert.equals(s0, countStates(), "末态：再下舞台又清空");
	}

	// 反复上下 20 次：登记数不增长、监听恰好一份（issue #478）——防
	// ADDED_TO_STAGE 每次重挂不摘的叠加态。现状红：首环登记后再也不掉
	function testTwentyAddRemoveCyclesKeepSingleRegistration() {
		var root = newRoot();
		var s0 = countStates();
		var c0 = countCompensated();
		var skin = buildSkin("regTwenty");
		for (i in 0...20) {
			root.addChild(skin);
			root.removeChild(skin);
		}
		Assert.equals(s0, countStates(), "20 次上下：states 不增长");
		Assert.equals(c0, countCompensated(), "20 次上下：compensated 不增长");
		Assert.equals(0, listenerCount(skin, Event.ENTER_FRAME), "20 次上下后（末态离屏）：帧监听 0 份");
		root.addChild(skin);
		Assert.equals(1, listenerCount(skin, Event.ENTER_FRAME), "再上舞台：帧监听恰好一份");
		Assert.equals(s0 + 1, countStates(), "再上舞台：登记恰好一条");
		root.removeChild(skin);
	}

	// 100 只实例逐个上舞台再移除：登记数回到基线（issue #478——仓库列表
	// 每次打开整批重建瓦片的真实量级）。同一缓存键：切片位图按符号缓存
	// 共享（Scale9Skin.hx:592-602），100 只只栅格化一次。现状红：+100
	function testHundredInstancesAddRemoveLeaveNoRegistration() {
		var root = newRoot();
		var s0 = countStates();
		var c0 = countCompensated();
		var skins:Array<MovieClip> = [];
		for (i in 0...100) {
			var skin = buildSkin("regHundred");
			root.addChild(skin);
			root.removeChild(skin);
			skins.push(skin);
		}
		Assert.equals(s0, countStates(), "100 只实例上+下：states 回到基线");
		Assert.equals(c0, countCompensated(), "100 只实例上+下：compensated 回到基线");
		Assert.isFalse(skins[57].hasEventListener(Event.ENTER_FRAME), "抽查第 58 只：帧监听已摘");
	}

	// 离屏改宽高、回舞台立即新铺装（issue #478：不得有陈旧首帧）——
	// 只靠 addChild 本身驱动，不派任何帧/RENDER 事件。期望值出处：
	// relayout 的宿主反缩放 1/scaleX（Scale9Skin.hx:713-714，width setter
	// 净效果 scaleX=64/42）+ testLayoutButtonOrange120x25 的 k=1 取整
	// 切点（64×25 右下片 x=59、y=19）。现状红：回舞台无人重排，宿主
	// 反缩放恒 1.0、右下片停在恒等铺装位 37/15
	function testReaddAfterOffstageResizeShowsNewLayoutImmediately() {
		var root = newRoot();
		var skin = buildSkin("regReadd");
		root.addChild(skin);
		root.removeChild(skin);
		// 离屏改宽高：#478 语义下离屏不再自动收敛（也不得崩——width
		// 只是变换写）
		skin.width = 64;
		skin.height = 25;
		root.addChild(skin);
		var host = hostOf(skin);
		Assert.floatEquals(42 / 64, host.scaleX, "回舞台立即按新宽重排：宿主反缩放 42/64");
		Assert.floatEquals(21 / 25, host.scaleY, "回舞台立即按新高重排：宿主反缩放 21/25");
		var bottomRight = host.getChildAt(8);
		Assert.floatEquals(59, bottomRight.x, "右下片 x=59（k=1 取整边条：64−span2/k）");
		Assert.floatEquals(19, bottomRight.y, "右下片 y=19（25−spanY2/k）");
	}

	// relayoutNow 离屏收敛（issue #478：TweenEffect.getSnap
	//（src/com/qzone/qui/effects/TweenEffect.hx:40 的 BitmapData.draw 快照）
	// 与 tools/Scale9RenderProbe.hx 探针的显式重排入口——原靠手动
	// dispatchEvent(ENTER_FRAME)，#478 后离屏无帧广播，换此入口且结果
	// 不得变化）。现状红：stub 抛错。重复调用幂等（scale 未变即 no-op，
	// relayout 同判据）
	function testRelayoutNowConvergesOffstageSkin() {
		var skin = buildSkin("regRelayoutNowOff");
		skin.width = 64;
		skin.height = 25;
		Scale9Skin.relayoutNow(skin);
		var host = hostOf(skin);
		Assert.floatEquals(42 / 64, host.scaleX, "离屏 relayoutNow 立即重排（同 ENTER_FRAME 触发的收敛数学）");
		Assert.floatEquals(21 / 25, host.scaleY, "离屏 relayoutNow 立即重排（高）");
		var bottomRight = host.getChildAt(8);
		Assert.floatEquals(59, bottomRight.x, "右下片 x=59");
		Assert.floatEquals(19, bottomRight.y, "右下片 y=19");
		// 幂等：再来一次不改变结果
		Scale9Skin.relayoutNow(skin);
		Assert.floatEquals(42 / 64, hostOf(skin).scaleX, "重复 relayoutNow 幂等");
	}

	// relayoutNow 在屏也可用（stub 契约：离屏、在屏皆可）——不派帧事件，
	// 写宽后直接调。现状红：stub 抛错
	function testRelayoutNowConvergesOnstageSkin() {
		var root = newRoot();
		var skin = buildSkin("regRelayoutNowOn");
		root.addChild(skin);
		skin.width = 64;
		skin.height = 25;
		Scale9Skin.relayoutNow(skin);
		Assert.floatEquals(42 / 64, hostOf(skin).scaleX, "在屏 relayoutNow 立即重排");
	}

	// relayoutNow 对未补偿实例是安全 no-op（stub 契约：不抛错、不加子件、
	// 不登记）。现状红：stub 抛错
	function testRelayoutNowIsSafeNoOpOnUncompensatedClip() {
		var s0 = countStates();
		var plain = new MovieClip();
		plain.graphics.beginFill(0xFF0000);
		plain.graphics.drawRect(0, 0, 16, 16);
		plain.graphics.endFill();
		Scale9Skin.relayoutNow(plain);
		Assert.equals(0, plain.numChildren, "未补偿：不加子件");
		Assert.isFalse(plain.hasEventListener(Event.ENTER_FRAME), "未补偿：不挂帧监听");
		Assert.equals(s0, countStates(), "未补偿：不登记");
	}

	// must-keep 门（现状绿、#478 后也必须绿）：在屏实例的帧收敛语义
	// 照常——#478 只收走离屏那一半，在屏的「构造期写下一帧渲染前收敛」
	//（Scale9Skin.hx 类头机制 3）不得顺手摘掉
	function testOnstageEnterFrameDispatchStillConverges() {
		var root = newRoot();
		var skin = buildSkin("regOnstageFrame");
		root.addChild(skin);
		skin.width = 64;
		skin.height = 25;
		skin.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.floatEquals(42 / 64, hostOf(skin).scaleX, "在屏实例帧事件照常收敛");
	}

	// must-keep 门（现状绿、#478 后也必须绿）+ #478 的检测形态切换点：
	// 重复 compensate 幂等——#478 指定重复补偿检测从 states.exists 换成
	// 「scale9Grid==null + 单 Sprite 宿主」（issue #478 原文），在屏重复
	// 调用不得重建宿主/重复登记/叠加监听
	function testOnstageDoubleCompensateKeepsSingleHostAndRegistration() {
		var root = newRoot();
		var s0 = countStates();
		var skin = buildSkin("regDupOn");
		root.addChild(skin);
		var onStage = countStates();
		Scale9Skin.compensate(skin, "stageReg", "regDupOn");
		Assert.equals(1, skin.numChildren, "在屏重复 compensate：不重建宿主");
		Assert.equals(9, hostOf(skin).numChildren, "切片仍 9 张");
		Assert.equals(onStage, countStates(), "在屏重复 compensate：不重复登记");
		Assert.equals(1, listenerCount(skin, Event.ENTER_FRAME), "在屏重复 compensate：帧监听仍恰一份");
		root.removeChild(skin);
	}

	// 离屏再 compensate（下舞台后的第 4 次调用）：#478 后 states 不含
	// 离屏实例，新检测形态必须仍认得已补偿形态——不得重建宿主、不得登记、
	// 不得补挂监听（issue #478 检测切换的离屏半边）。现状红：states 仍
	// 含此实例且监听未摘
	function testOffstageRecompensateAfterRemovalIsDetectedNotRebuilt() {
		var root = newRoot();
		var s0 = countStates();
		var skin = buildSkin("regDupOff");
		root.addChild(skin);
		root.removeChild(skin);
		Scale9Skin.compensate(skin, "stageReg", "regDupOff");
		Assert.equals(1, skin.numChildren, "离屏重复 compensate：不重建宿主");
		Assert.equals(9, hostOf(skin).numChildren, "切片仍 9 张");
		Assert.equals(s0, countStates(), "离屏重复 compensate：不登记（表里只留舞台上的实例）");
		Assert.equals(0, listenerCount(skin, Event.ENTER_FRAME), "离屏重复 compensate：不补挂帧监听");
	}

	// 遍历重排的过程中有实例离开舞台：不抛错、不漏掉其余实例（issue
	// #478）——中途离场经 RENDER 派发内的 priority 0 注入器（见
	// midPassRemove），时序恰在重排遍历通道的派发内、早于 -1000 兜底；
	// 离场的 B 不得再被任何自动通道重排（离屏改宽不自动收敛是 #478
	// 语义），在屏的 A/C 必须照常收敛。现状红：B 三处登记原样留着，
	// pumpPass 的两条通道都会把 B 一并重排
	function testSweepWithMidPassUnstageDoesNotSkipOthers() {
		var root = newRoot();
		var s0 = countStates();
		var a = buildSkin("regMidA");
		var b = buildSkin("regMidB");
		var c = buildSkin("regMidC");
		root.addChild(a);
		root.addChild(b);
		root.addChild(c);
		Assert.equals(s0 + 3, countStates(), "三只在屏实例全量登记（对齐锚）");
		pumpPass([a, b, c]);
		// 三只同时改宽（84=2×42，宿主反缩放恰 0.5）：中途离场的 B 也改——
		// 它离场后不得被遍历重排
		a.width = 84;
		b.width = 84;
		c.width = 84;
		midPassRemove = b;
		pumpPass([a, b, c]);
		Assert.equals(s0 + 2, countStates(), "遍历中 B 离场：登记数减一（只剩 A/C）");
		Assert.isFalse(b.hasEventListener(Event.ENTER_FRAME), "离场 B：帧监听摘除");
		Assert.floatEquals(42 / 84, hostOf(a).scaleX, "遍历中 B 离场不漏 A：照常收敛");
		Assert.floatEquals(42 / 84, hostOf(c).scaleX, "遍历中 B 离场不漏 C：照常收敛");
		Assert.floatEquals(1.0, hostOf(b).scaleX, "离场 B 不再被遍历重排（保持离场时的旧铺装）");
	}
}
