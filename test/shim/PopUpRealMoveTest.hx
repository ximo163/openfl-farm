package shim;

import com.qzone.qui.effects.Move;
import com.qzone.qui.effects.TweenEffect;
import com.qzone.qui.managers.EffectManager;
import openfl.display.Sprite;
import shim.DiagLog;
import utest.Assert;

/**
 * shim.PopUpRealMove 的动画语义契约（// issue #442，write-tests 阶段对
 * throw stub 失败——每个用例的第一处 stub 调用掷 not implemented，全红
 * 即本阶段预期）。契约全文在 src/shim/PopUpRealMove.hx 类头；本套件把
 * 它逐条钉死。平台胶水，原版无此物：行为需求出处一律 // issue #442；
 * 数值/回调/时序的原版语义出处是反编译原文（逐条注于断言处）：
 *
 * - legacy/decompiled/main3_v_221/scripts/com/qzone/qui/effects/Move.as
 *   （:12 distance=30；:19-48 In、:50-80 Out；:32-45/:64-66 补间参数；
 *   :37-38/:69-70 收尾把补间终点位拷回真窗；:42/:74 delete
 *   effectInstances；:43/:75 callBack.apply(null,parameters)）
 * - legacy/decompiled/main3_v_221/scripts/com/qzone/qui/effects/
 *   TweenEffect.as:13（duration=300——本套件只经翻译后的静态位读它，
 *   不另抄）
 * - legacy/decompiled/main3_v_221/scripts/com/greensock/TweenLite.as:30
 *   （defaultEase = TweenLite.easeOut）、:183-186（easeOut＝二次缓出
 *   1-(1-p)²）
 * - legacy/decompiled/main3_v_221/scripts/com/qzone/qui/managers/
 *   EffectManager.as:31-42（playEffect：:33-36 派发支、:38-41 进行中
 *   实例先 complete 再直调新回调——中途打断语义由这条真链驱动）
 *
 * —— 第一帧协议（issue「先以接近 0 的透明度渲染一帧，把缓存建好，
 * 再开始计时」「计时从首帧渲染之后开始」；// changed for #442 round 2：
 * 上一版契约把「首拍 advance 起表」钉成了契约，review-impl round 2 驳回
 * ——起表时刻与首帧渲染的先后顺序倒了，本版按更正后的契约重写）——
 *
 * openfl 的帧循环里 ENTER_FRAME 广播先于本帧渲染（openfl 9.5.2 Stage.hx
 * 的渲染处理器：先派 ENTER_FRAME 再 __render）。advance 挂在 ENTER_FRAME
 * 上，所以**任何一拍都落在当帧渲染之前**——「首拍起表」必然先于首帧渲染
 * 起表，首次生成 GPU 缓存的开销（矢量/文字按 k 倍密度栅格化 + 阴影滤镜
 * 合成）会落进起表后的第一个帧间隔里、从动画计时中扣掉——正是 issue 要
 * 消灭的「起步吞帧」形态本身。更正后的时序契约：
 *
 *  - **开窗（In）两拍制**：调用后第一拍 advance 只做 prime——不消费
 *    时间、不起表、不动 alpha/y（PENDING 布好的近零 alpha + 起点位原样
 *    保持）；这一拍之后的当帧渲染把窗口以动画起步态画出来，GPU 缓存
 *    在此生成，开销全部吃进近零 alpha 不可见的相位。第二拍才起表
 *    （t0＝第二拍 nowMs）——第二拍是 prime 渲染之后的第一拍，「计时
 *    从首帧渲染之后开始」的机器化表达：缓存建得越久第二拍来得越晚，
 *    开销由 firstShow 捕获、不进动画计时。完成点＝t0+TweenEffect.duration。
 *  - **关窗（Out）无 prime**：关窗动画的起步态就是窗口当前的可见态
 *    （to 补间自当前 y/alpha 出发、不预跳——Move.as:64-66），该状态自
 *    窗口显示以来每帧都在渲染、GPU 缓存早已存在——没有任何东西可
 *    prime。prime 拍在此只会往点击与动画起步之间插一整帧可见的死
 *    时间——那正是 issue 根因 4 要消灭的「点关闭先顿一下」。故关窗
 *    首拍即起表（t0＝首拍）。关窗无「开窗途中直关」的反例：
 *    EffectManager.playEffect 的 else 支（EffectManager.as:38-41）对
 *    进行中的动画只 complete+直调回调、不启动新动画，真链上 Out 动画
 *    只发生在已稳定显示的窗口上。
 *  - eval 单测没有渲染：渲染先后位由状态机形状（两拍制/首拍制）承载，
 *    本套件钉的是「prime 区间不进计时」「完成点距起表拍恰 duration」
 *    这组可观测等价面；真渲染时序归 CI 画面比对与真机诊断行。
 *
 * —— 诊断行语义（issue「测量」：没有这些数字就无法判断剩余卡顿来自
 * 动画还是窗口内容的构建；// changed for #442 round 2：maxFrame/firstShow
 * 口径随起表契约更正重写）——
 *
 * 每轮开/关动画结束（含中途打断）恰一行：
 *   open|close frames=<n> maxFrame=<ms>ms|na firstShow=<ms>ms|na
 *  - frames＝本动画消费的 advance 拍数（开窗含 prime 拍——它也是动画
 *    推进状态机的一拍，且 prime 帧确实被渲染；PENDING 中打断=0、prime
 *    后起表前打断=1）；
 *  - firstShow＝起表拍 nowMs − 调用时刻（关窗同式）。开窗的起表拍在
 *    prime 渲染之后，故 firstShow 覆盖缓存构建引发的首次显示延迟——
 *    「卡顿来自动画还是内容构建」的判读位（issue 测量动机）；未起表
 *    被打断渲染 na；
 *  - maxFrame＝起表拍之后逐拍间隔（nowMs−上一拍）的最大值——纯动画
 *    推进期内的最长帧，卡顿形态判读位（起步吞帧看 firstShow、过程掉帧
 *    看 maxFrame）。prime 区间不进样本——它的开销已由 firstShow 捕获，
 *    混进 maxFrame 会把「构建耗时长」误读成「动画掉帧」（两者要分开
 *    正是 issue 立测量的目的）；起表即完成/起表拍后被打断＝无样本 na
 *    （landpick 的 dur=na 同款防御位语义）。
 *
 * —— 合成时间的测法（「单测不读真实时间」纪律，CLAUDE.md 测试规则；
 * FRequestDecorationTimeTest / #354 同款声明）——
 *
 * 期望值全部为纯字面量/受控值导出：动画不走真实帧——advance(nowMs) 由
 * 本套件喂合成毫秒直推时间（TouchGestureAuditModel.tick(timerMs) 同款
 * 纪律）；「从调用动画到首次显示」要取样调用时刻，受控钟 pinClock 钉
 * 合成值（ServerTimeClock.pin 同款纪律），不 sleep、不读真实钟。Sprite
 * 只当数据载体（y/alpha/mouseEnabled 等逻辑位），不进显示列表、不做
 * 任何渲染验证——渲染/真机 GPU 路归 CI 画面比对（本阶段 unverified）。
 *
 * —— 结构注记（FRequestDecorationTimeTest 类头同款）——
 *
 * utest 在 eval 目标上 setup/teardown 抛异常会让 handler 永不完成（整个
 * 测试进程死等），方法体内掷只记 ERROR——stub 期 pinClock/In/Out/advance/
 * drainLines 全部掷 not implemented，故 setup/teardown 只碰**已实现**的
 * 翻译静态位（TweenEffect.duration / Move.distance 的存取复原，T5 会改
 * 它们），stub 调用一律在用例方法体内。受控钟不设 teardown 解钉：改钉
 * 即受控钟走了 |新-旧| 毫秒（ServerTimeClock 同款），每个跑动画的用例
 * 开头都显式改钉自己的绝对值，泄漏被钉死在受控面里。
 *
 * —— 隔离卫生（静态行池/实例池）——
 *
 * PopUpRealMove 是静态类：行池与进行中实例跨用例共享。故每个跑过动画的
 * 用例都把动画推进到自然完成或打断完成（不留活实例给后继用例的
 * advance 消费），并以 assertDrain 的「行集恰为期望 + 再 drain 取空」
 * 收尾——既是「每次开/关恰一行」的全局钉，也是不把行串给后继用例的
 * drain 断言的卫生。effectInstances 的清理由动画自身负责（断言钉住），
 * 不在用例里手工对冲。
 *
 * —— 「可点击」的逻辑面 ——
 *
 * issue 的 clickable/不可点击在单测里以 mouseEnabled/mouseChildren 钉
 * （原版动画期间真窗被 setSnap 隐藏故点不到——Move.as:30/:62；等价面
 * 就是这两个标志位）；命中测试/触摸派发归 CI 交互冒烟，不在单测证明。
 */
class PopUpRealMoveTest {
	/** setup 存、teardown 还的翻译静态位（T5 改它们；只碰已实现代码，
	 * 见类头结构注记）。 */
	private var savedDuration:Float;
	private var savedDistance:Int;

	public function new() {}

	function setup() {
		savedDuration = TweenEffect.duration;
		savedDistance = Move.distance;
	}

	function teardown() {
		TweenEffect.duration = savedDuration;
		Move.distance = savedDistance;
	}

	// —— 夹具 ——

	/** 期望行构造（LandPickAuditModelTest.line 同款形）：level 恒
	 * DEBUG（观测行，diag-log.md 惯例）；category 钉死 "popupmove"——
	 * implement 须在 DiagLog 登记同值词表（CAT_LANDPICK :182 先例），词
	 * 面漂移在本处即红。 */
	static function line(message:String):{level:String, category:String, message:String} {
		return {level: DiagLog.LEVEL_DEBUG, category: "popupmove", message: message};
	}

	/** drain 期望（LandPickAuditModelTest :260-261 同款双断言）：行集
	 * 逐条相等（Assert.same 连三元组字段集一起比）+ drain 一次性取空。
	 * 见类头「隔离卫生」。 */
	function assertDrain(msgs:Array<String>, why:String):Void {
		var expected = [for (m in msgs) line(m)];
		Assert.same(expected, PopUpRealMove.drainLines(), why);
		Assert.same([], PopUpRealMove.drainLines(), why + "——drain 一次性取空");
	}

	// —— 第一帧协议：PENDING 态（issue「第一帧的处理」）——

	// 调用即进入 PENDING：近零 alpha（必须 >0——恰为 0 引擎跳过渲染、缓存
	// 不生成）、起点位、鼠标屏蔽、实例登记；计时未起（prime 拍与起表拍都在
	// 后头，见下一用例）。收尾用 complete() 跳终态——顺带钉 PENDING 中打断的
	// 诊断行形态（frames=0、无样本渲染 na）。
	public function test_In_pending_state_near_zero_alpha_blocked_mouse_registered_instance() {
		var parent = new Sprite();
		var win = new Sprite();
		win.x = 5;
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000); // 调用时刻＝受控 1000（合成值）
		var handle:Dynamic = PopUpRealMove.In(parent, win, cb, [win]);
		Assert.isTrue(win.alpha > 0, "alpha 必须 >0：恰为 0 引擎跳过渲染、GPU 缓存不会生成（issue 第一帧协议）");
		Assert.isTrue(win.alpha < 0.1, "「接近 0」：首建缓存的开销吃在近乎不可见的一帧里");
		Assert.floatEquals(230, win.y, 1e-9, "起点位 y = base 200 + Move.distance 30（Move.as:32-35 from 补间起点形态）");
		Assert.floatEquals(5, win.x, 1e-9, "x 不动（原版只补间 y/alpha）");
		Assert.isTrue(win.visible, "真窗全程可见——不用快照顶替正是本实现的存在理由（issue 根因节）");
		Assert.isFalse(win.mouseEnabled, "动画期间不接受点击（原版真窗 setSnap 隐藏点不到，Move.as:30 的等价面）");
		Assert.isFalse(win.mouseChildren, "子级点击同样屏蔽");
		Assert.equals(0, calls, "回调未触发");
		Assert.notNull(EffectManager.effectInstances.get(win), "进行中实例已登记（EffectManager.as:38-41 的 complete 分支靠它）");
		// 收尾卫生：complete() 跳终态（幂等语义另有专测）
		Reflect.callMethod(handle, Reflect.field(handle, "complete"), []);
		Assert.equals(1, calls, "PENDING 中打断：回调照恰一次");
		Assert.floatEquals(200, win.y, 1e-9, "打断跳到的终态与自然完成完全相同（y=base）");
		Assert.floatEquals(1, win.alpha, 1e-9, "无半透明残留");
		Assert.isTrue(win.mouseEnabled, "原 mouseEnabled 复原");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理（Move.as:42 delete effectInstances 的等价面）");
		assertDrain(["open frames=0 maxFrame=na firstShow=na"], "PENDING 中打断：一拍未消费、无帧样本渲染 na（landpick dur=na 同款防御位）");
	}

	// —— 第一帧协议：prime 拍不起表（issue「计时从首帧渲染之后开始」的
	// 可观测等价面；// changed for #442 round 2：本用例取代上一版
	// 「首拍即 t0」的错误契约——review-impl round 2 驳回点）——

	// prime 区间是首帧渲染（缓存构建）的替身：合成一条 510ms 的 prime 区间
	//（缓存构建耗时的模拟——真机上它落在这两拍之间的渲染里）。无论调用后
	// 过了多久、无论 prime 区间多长，起表前永不完成、动画计时不含 prime
	// 区间；完成点距**起表拍**恰 300ms
	public function test_In_prime_tick_does_not_start_clock_cache_cost_excluded() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1010); // prime 拍：只铺首帧渲染，不起表、不消费时间
		Assert.floatEquals(230, win.y, 1e-9, "prime 拍后 y 仍停在起点位——prime 不动画");
		Assert.isTrue(win.alpha < 0.1, "prime 拍后 alpha 仍近零——prime 帧就是「接近 0 的透明度渲染一帧」那一帧");
		Assert.equals(0, calls, "prime 拍不完成");
		PopUpRealMove.advance(1520); // 起表拍：t0=1520。prime 区间 510ms（缓存构建替身）已全数落在计时之外
		Assert.equals(0, calls, "调用后 520ms、prime 区间 510ms 仍未完成——prime 不起表：若首拍即起表，此拍 p=1.7 早完成（issue 起步吞帧的计时形态）");
		Assert.floatEquals(230, win.y, 1e-9, "起表拍 p=0：y 仍在起点");
		PopUpRealMove.advance(1670); // p=(1670-1520)/300=0.5
		Assert.floatEquals(207.5, win.y, 1e-9, "p=0.5 的 y=207.5——计时自起表拍起算");
		PopUpRealMove.advance(1820); // p=1 → 完成：距起表拍恰 TweenEffect.duration=300
		Assert.equals(1, calls, "完成点＝起表拍+300ms——prime 区间的 510ms 一毫也不进动画计时");
		Assert.floatEquals(1, win.alpha, 1e-9, "完成态 alpha=1");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=520ms"], "frames 含 prime 拍；firstShow=起表拍−调用时刻＝520——覆盖缓存构建引发的首次显示延迟（issue 测量动机）；maxFrame 只数起表后的间隔（150/150），prime 区间不进样本");
	}

	// —— 开窗终态（issue 测试清单「开窗结束」）——

	// alpha==1、y 归位、x 不动、点击恢复、回调恰一次带原参数表、实例清理。
	// 拍序用近真帧节奏的钉桩型：prime(1010)→起表(1020)→半途(1170)→完成(1320)
	public function test_In_end_state_callback_once_alpha_one_y_base() {
		var parent = new Sprite();
		var win = new Sprite();
		win.x = 5;
		win.y = 200;
		var calls = 0;
		var gotA:Dynamic = null;
		var gotB:Dynamic = null;
		var cb:Dynamic = function(a:Dynamic = null, b:Dynamic = null):Void {
			calls++;
			gotA = a;
			gotB = b;
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win, 7]);
		PopUpRealMove.advance(1010); // prime 拍
		PopUpRealMove.advance(1020); // 起表拍 t0=1020
		PopUpRealMove.advance(1170); // p=0.5
		PopUpRealMove.advance(1320); // p=1 → 完成
		Assert.equals(1, calls, "回调恰好一次（Move.as:43 callBack.apply）");
		Assert.equals(win, gotA, "参数表原样透传：第 1 参");
		Assert.equals(7, gotB, "参数表原样透传：第 2 参");
		Assert.floatEquals(1, win.alpha, 1e-9, "终态 alpha=1（from 补间回到当前值）");
		Assert.floatEquals(200, win.y, 1e-9, "终态 y=base（Move.as:38 setPosition(bitmap,target) 把终点位拷回真窗）");
		Assert.floatEquals(5, win.x, 1e-9, "x 全程不动");
		Assert.isTrue(win.visible, "真窗收尾仍在屏——原版收尾换回真窗的等价面，无「发糊→骤清晰」的突变（issue 根因 3）");
		Assert.isTrue(win.mouseEnabled, "点击恢复");
		Assert.isTrue(win.mouseChildren, "子级点击恢复");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理（Move.as:42）");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms"], "开窗恰一行：4 拍（含 prime）、起表后间隔 150/150、首显 20ms");
	}

	// null 参数表＝零参调用（Move.as:43 的 parameters=null 形态；
	// EffectManager.hx:44-46 对缺省归一 [] 的同款语义）
	public function test_In_null_parameters_invokes_callback_without_args() {
		var parent = new Sprite();
		var win = new Sprite();
		var calls = 0;
		var argsSeen = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
			if (a != null) {
				argsSeen++;
			}
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, null);
		PopUpRealMove.advance(1010); // prime
		PopUpRealMove.advance(1020); // t0
		PopUpRealMove.advance(1170); // p=0.5
		PopUpRealMove.advance(1320); // p=1 → 完成
		Assert.equals(1, calls, "回调恰一次");
		Assert.equals(0, argsSeen, "零参调用——不以 null 作第 1 参（apply(null,null) 的 AS3 语义）");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms"], "同拍型开窗行");
	}

	// —— 缓动（原版 defaultEase 不改：TweenLite.as:30 easeOut 二次缓出）——

	// In 是 from 补间（Move.as:32-35）：y 自 base+30 收向 base，
	// p=0.5 → 剩 30*(1-0.5)²=7.5、p=0.75 → 剩 1.875。alpha 起点是「近 0」
	// 的实现自决值不钉具体数、钉单调升；y 不受起点 alpha 取值影响、逐点钉死
	public function test_In_eases_y_with_TweenLite_default_easeOut() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var cb:Dynamic = function(a:Dynamic = null):Void {};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1010); // prime
		PopUpRealMove.advance(1020); // t0=1020，p=0
		PopUpRealMove.advance(1170); // p=0.5
		Assert.floatEquals(207.5, win.y, 1e-9, "p=0.5 的 y = 200 + 30*(1-0.5)² = 207.5（TweenLite.as:183-186 easeOut）");
		var alphaAtHalf = win.alpha;
		Assert.isTrue(alphaAtHalf > 0 && alphaAtHalf < 1, "半途 alpha 在 (0,1)：自近 0 爬升中");
		PopUpRealMove.advance(1245); // p=0.75
		Assert.floatEquals(201.875, win.y, 1e-9, "p=0.75 的 y = 200 + 30*(1-0.75)² = 201.875");
		Assert.isTrue(win.alpha > alphaAtHalf, "alpha 随进度单调升（起点近 0 的实现细节不钉值、钉单调）");
		PopUpRealMove.advance(1320); // p=1 → 完成
		Assert.floatEquals(1, win.alpha, 1e-9, "完成态 alpha=1");
		Assert.floatEquals(200, win.y, 1e-9, "完成态 y=base");
		assertDrain(["open frames=5 maxFrame=150ms firstShow=20ms"], "5 拍行（起表后样本 150/75/75）");
	}

	// —— 数值单一来源（issue：时长/位移读翻译后的静态位，不另抄）——

	// duration=600 / distance=60（合成改值，setup/teardown 存取复原）：
	// 完成点随 duration 移到起表拍后 600ms、半途位移随 distance 变 15px
	public function test_reads_duration_and_distance_from_translated_statics() {
		TweenEffect.duration = 600;
		Move.distance = 60;
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1100); // prime
		PopUpRealMove.advance(1200); // t0=1200
		PopUpRealMove.advance(1500); // p=(1500-1200)/600=0.5
		Assert.floatEquals(215, win.y, 1e-9, "distance=60：p=0.5 的 y=200+60*(1-0.5)²=215——位移读 Move.distance（Move.as:12）");
		PopUpRealMove.advance(1799); // p=599/600<1
		Assert.equals(0, calls, "起表后 599ms 未完成——duration=600 生效（TweenEffect.as:13），缺省 300 会在此拍前完成");
		PopUpRealMove.advance(1800); // p=1 → 完成
		Assert.equals(1, calls, "自起表拍起 600ms 完成");
		Assert.floatEquals(200, win.y, 1e-9, "完成态 y=base");
		assertDrain(["open frames=5 maxFrame=300ms firstShow=200ms"], "帧样本随合成拍距（起表后 300/299/1 → max 300）；firstShow 含 prime 区间 100ms");
	}

	// —— 关窗终态（issue 测试清单「关窗结束」）——

	// 回调恰一次；alpha 恢复 1（窗口复用硬约束）；终态 y=base-30（Move.as:70
	// setPosition(bitmap,target) 把补间终点位拷回真窗——真链上
	// removedEffectEnd 随回调把窗口摘树）
	public function test_Out_end_state_callback_once_alpha_restored_one() {
		var parent = new Sprite();
		var win = new Sprite();
		win.x = 5;
		win.y = 200;
		win.alpha = 1; // 正常「开窗完成」态起跳
		var calls = 0;
		var got:Dynamic = null;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
			got = a;
		};
		PopUpRealMove.pinClock(5000);
		PopUpRealMove.Out(parent, win, cb, [win]);
		Assert.isFalse(win.mouseEnabled, "关窗动画同样屏蔽点击（原版点关闭先顿在截图上——issue 根因 4 的对面）");
		Assert.floatEquals(200, win.y, 1e-9, "PENDING 维持起点（to 补间自当前值出发，不预跳）");
		Assert.floatEquals(1, win.alpha, 1e-9, "PENDING 维持当前 alpha");
		PopUpRealMove.advance(5010); // 关窗首拍即起表 t0=5010（无 prime，见类头）
		PopUpRealMove.advance(5160); // p=0.5
		PopUpRealMove.advance(5310); // p=1 → 完成
		Assert.equals(1, calls, "回调恰好一次（Move.as:75 callBack.apply）");
		Assert.equals(win, got, "参数表原样透传");
		Assert.floatEquals(1, win.alpha, 1e-9, "收尾 alpha 恢复 1——窗口实例会被复用，半透明残窗是缺陷（issue 硬约束）");
		Assert.floatEquals(170, win.y, 1e-9, "终态 y=base-30：Move.as:70 把补间终点位拷回真窗");
		Assert.floatEquals(5, win.x, 1e-9, "x 不动");
		Assert.isTrue(win.mouseEnabled, "点击恢复");
		Assert.isTrue(win.mouseChildren, "子级点击恢复");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理（Move.as:74）");
		assertDrain(["close frames=3 maxFrame=150ms firstShow=10ms"], "关窗恰一行：3 拍、起表后间隔 150/150、首显 10ms");
	}

	// —— 关窗无 prime（// issue #442 round 2 更正契约的关窗半边）——

	// 关窗动画的起步态＝窗口当前可见态，自显示以来每帧都在渲染、缓存早已
	// 存在——无可 prime；首拍即起表，完成点距首拍恰 300ms。钉死点：起表后
	// 299.x ms 不完成（若关窗也插 prime 拍，此拍 p 才 0.86 不到 1 尚可——
	// 鉴别在下一拍）、起表+300 整完成（prime 制下完成会晚一拍）
	public function test_Out_starts_clock_at_first_tick_no_prime() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		win.alpha = 1;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(5500);
		PopUpRealMove.Out(parent, win, cb, [win]);
		PopUpRealMove.advance(5510); // 首拍即起表：prime 只会往点击与动画起步之间插一整帧可见死时间（issue 根因 4 要消灭的「先顿一下」）
		PopUpRealMove.advance(5805); // p=295/300<1
		Assert.equals(0, calls, "起表后 295ms 未完成——计时起点就是首拍");
		Assert.isTrue(win.alpha < 1, "动画在推进（alpha 已淡出途中）");
		PopUpRealMove.advance(5810); // p=300/300=1 → 完成
		Assert.equals(1, calls, "首拍起表后恰 300ms 完成——若关窗也有 prime 拍，此拍才 p=0.86 不会完成");
		Assert.floatEquals(170, win.y, 1e-9, "终态 y=base-30");
		assertDrain(["close frames=3 maxFrame=295ms firstShow=10ms"], "首拍即起表：frames=3、起表后样本 295/5 → max 295、firstShow=首拍−调用");
	}

	// Out 的 to 补间（Move.as:64-66）：y 自 base 去向 base-30、alpha 1→0，
	// 两者同 easeOut。起点 alpha 恒 1（正常关窗自开窗完成态起跳）故可
	// 逐点精确钉
	public function test_Out_fades_alpha_eases_y_upward() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		win.alpha = 1;
		var cb:Dynamic = function(a:Dynamic = null):Void {};
		PopUpRealMove.pinClock(5000);
		PopUpRealMove.Out(parent, win, cb, [win]);
		PopUpRealMove.advance(5010); // t0=5010（关窗首拍即起表）
		PopUpRealMove.advance(5160); // p=0.5 → r=0.75
		Assert.floatEquals(177.5, win.y, 1e-9, "p=0.5 的 y = 200 - 30*0.75 = 177.5");
		Assert.floatEquals(0.25, win.alpha, 1e-9, "p=0.5 的 alpha = 1-0.75 = 0.25");
		PopUpRealMove.advance(5235); // p=0.75 → r=0.9375
		Assert.floatEquals(171.875, win.y, 1e-9, "p=0.75 的 y = 200 - 30*(1-(1-0.75)²) = 171.875");
		Assert.floatEquals(0.0625, win.alpha, 1e-9, "p=0.75 的 alpha = (1-0.75)² = 0.0625");
		PopUpRealMove.advance(5310); // p=1 → 完成
		Assert.floatEquals(1, win.alpha, 1e-9, "完成态恢复 1（复用硬约束，终态同上一用例）");
		Assert.floatEquals(170, win.y, 1e-9, "完成态 y=base-30");
		assertDrain(["close frames=4 maxFrame=150ms firstShow=10ms"], "4 拍行（起表后样本 150/75/75）");
	}

	// —— 中途打断（issue 测试清单「开关互串」；真 EffectManager 链驱动）——

	// 关窗打断进行中的开窗：playEffect 的 else 支（EffectManager.as:38-41）
	// 先 complete 旧实例（回调经终态路径恰一次）再直调新回调。打断跳到与
	// 自然完成完全相同的终态——不残留半透明窗、不启动第二条动画。
	// 开窗半途的钉点选在 p=0.5（r=0.75）：y=207.5 逐字钉——prime 拍若误
	// 起表，此拍的进度会是 p=2/3、y≈203.3，即刻转红
	public function test_Out_interrupting_running_open_completes_once_no_residual() {
		var parent = new Sprite();
		var win = new EffectWindow();
		win.effect = PopUpRealMove; // 接入面换好的形态（PopUpRealMoveRuntime.maybeSwapEffect 的产物）
		win.y = 200;
		var inCalls = 0;
		var outCalls = 0;
		var inGot:Dynamic = null;
		var inCb:Dynamic = function(a:Dynamic = null):Void {
			inCalls++;
			inGot = a;
		};
		var outCb:Dynamic = function(a:Dynamic = null):Void {
			outCalls++;
		};
		PopUpRealMove.pinClock(100);
		EffectManager.In(parent, win, inCb, [win]); // playEffect 派发支（:33-36）→ PopUpRealMove.In
		PopUpRealMove.advance(200); // prime 拍
		PopUpRealMove.advance(250); // 起表拍 t0=250
		PopUpRealMove.advance(400); // p=(400-250)/300=0.5 → r=0.75
		Assert.floatEquals(207.5, win.y, 1e-9, "前置：开窗半途 p=0.5 的 y=230-30*0.75=207.5——计时自起表拍（250）起算，prime 拍（200）不进");
		Assert.isTrue(win.alpha > 0 && win.alpha < 1, "前置：开窗半途（半透明在途）");
		EffectManager.Out(parent, win, outCb, [win]); // else 支：complete 旧实例 + 直调新回调
		Assert.equals(1, inCalls, "被打断的开窗回调恰一次（complete 的终态路径）");
		Assert.equals(win, inGot, "打断路径照常透传原参数表");
		Assert.equals(1, outCalls, "关窗回调被 else 支直调恰一次（:40 apply）");
		Assert.floatEquals(1, win.alpha, 1e-9, "无半透明残留——打断跳到与自然完成相同的终态");
		Assert.floatEquals(200, win.y, 1e-9, "开窗终态 y=base");
		Assert.isTrue(win.mouseEnabled, "点击恢复");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理");
		PopUpRealMove.advance(500); // else 支只 complete+直调、不启动新动画：后续拍零变动
		PopUpRealMove.advance(600);
		Assert.equals(1, inCalls, "无第二次开窗回调");
		Assert.equals(1, outCalls, "无第二次关窗回调");
		Assert.floatEquals(1, win.alpha, 1e-9, "无残余动画在跑");
		assertDrain(["open frames=3 maxFrame=150ms firstShow=150ms"], "打断的开窗恰一行：frames 含 prime 拍=3；firstShow=起表拍 250−调用 100=150（覆盖 prime 区间）；maxFrame 只数起表后样本（400-250=150）；直调回调不落行");
	}

	// 开窗打断进行中的关窗：对称面。关窗被打断同样恢复 alpha=1——真链上
	// 窗口此刻被 removedEffectEnd 摘树，复用前不留半透明。关窗首拍即起表，
	// 打断发生在起表拍之后、任何推进拍之前——firstShow 有值、maxFrame 无
	// 样本 na
	public function test_In_interrupting_running_close_completes_once_no_residual() {
		var parent = new Sprite();
		var win = new EffectWindow();
		win.effect = PopUpRealMove;
		win.y = 200;
		win.alpha = 1;
		var inCalls = 0;
		var outCalls = 0;
		var outGot:Dynamic = null;
		var outCb:Dynamic = function(a:Dynamic = null):Void {
			outCalls++;
			outGot = a;
		};
		var inCb:Dynamic = function(a:Dynamic = null):Void {
			inCalls++;
		};
		PopUpRealMove.pinClock(100);
		EffectManager.Out(parent, win, outCb, [win]);
		Assert.isFalse(win.mouseEnabled, "关窗进行中屏蔽点击");
		PopUpRealMove.advance(200); // 关窗首拍即起表 t0=200，p=0：维持起点
		EffectManager.In(parent, win, inCb, [win]); // else 支：complete 关窗 + 直调开窗回调
		Assert.equals(1, outCalls, "被打断的关窗回调恰一次");
		Assert.equals(win, outGot, "关窗原参数表透传");
		Assert.equals(1, inCalls, "开窗回调被 else 支直调恰一次");
		Assert.floatEquals(1, win.alpha, 1e-9, "关窗被打断同样恢复 alpha=1（复用面同 T6 硬约束）");
		Assert.floatEquals(170, win.y, 1e-9, "关窗终态 y=base-30（Move.as:70——真链上 removedEffectEnd 随回调摘树）");
		Assert.isTrue(win.mouseEnabled, "点击恢复");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理");
		PopUpRealMove.advance(300);
		PopUpRealMove.advance(400);
		Assert.equals(1, inCalls, "无第二次回调——else 支不启动新动画");
		Assert.equals(1, outCalls, "无第二次关窗回调");
		assertDrain(["close frames=1 maxFrame=na firstShow=100ms"], "打断的关窗恰一行：首拍即起表 frames=1、firstShow=起表拍−调用=100；起表后无一拍推进——无样本 maxFrame=na");
	}

	// prime 拍之后、起表拍之前被打断：动画铺过 prime 帧（消费一拍
	// frames=1）但计时从未开始——firstShow/maxFrame 双 na；终态路径照走
	//（回调恰一次、终态复原）
	public function test_In_interrupted_after_prime_tick_before_clock_start_reports_na() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000);
		var handle:Dynamic = PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1010); // prime 拍：铺了首帧渲染、不起表
		Reflect.callMethod(handle, Reflect.field(handle, "complete"), []); // 起表拍之前打断
		Assert.equals(1, calls, "回调照恰一次");
		Assert.floatEquals(1, win.alpha, 1e-9, "打断终态无半透明残留");
		Assert.floatEquals(200, win.y, 1e-9, "打断终态 y=base");
		Assert.isTrue(win.mouseEnabled, "点击复原");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理");
		assertDrain(["open frames=1 maxFrame=na firstShow=na"], "prime 后、起表前打断：消费一拍（prime 帧确被渲染）但计时从未开始——无起表拍可测 firstShow、无样本可测 maxFrame，双 na");
	}

	// —— complete 幂等（issue：回调恰好一次——含打断路径不会二次触发）——

	// 自然完成后句柄再调 complete：不再回调、不落新行、终态不变
	public function test_complete_idempotent_after_natural_completion() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000);
		var handle:Dynamic = PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1010); // prime
		PopUpRealMove.advance(1020); // t0
		PopUpRealMove.advance(1170); // p=0.5
		PopUpRealMove.advance(1320); // p=1 → 自然完成
		Assert.equals(1, calls, "自然完成回调恰一次");
		Reflect.callMethod(handle, Reflect.field(handle, "complete"), []);
		Assert.equals(1, calls, "已完成的句柄再调 complete：不再回调（幂等）");
		Assert.floatEquals(1, win.alpha, 1e-9, "终态不变");
		Assert.floatEquals(200, win.y, 1e-9, "终态不变");
		Assert.isNull(EffectManager.effectInstances.get(win), "仍无实例");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms"], "自然完成恰一行——再调 complete 不落新行");
	}

	// —— 点击屏蔽的全程（issue 测试清单「动画进行中不可点击」）——

	public function test_In_blocks_mouse_during_animation_restores_originals() {
		var parent = new Sprite();
		var win = new Sprite();
		Assert.isTrue(win.mouseEnabled, "前置：Sprite 默认可点击");
		Assert.isTrue(win.mouseChildren, "前置：子级默认可点击");
		win.y = 200;
		var cb:Dynamic = function(a:Dynamic = null):Void {};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win]);
		Assert.isFalse(win.mouseEnabled, "动画期间不接受点击（Move.as:30 setSnap 隐藏真窗的等价面）");
		Assert.isFalse(win.mouseChildren, "子级点击同样屏蔽");
		PopUpRealMove.advance(1010); // prime
		Assert.isFalse(win.mouseEnabled, "prime 拍后仍屏蔽");
		PopUpRealMove.advance(1020); // t0
		PopUpRealMove.advance(1170); // p=0.5 半途
		Assert.isFalse(win.mouseEnabled, "半途仍屏蔽");
		Assert.isFalse(win.mouseChildren, "半途仍屏蔽");
		PopUpRealMove.advance(1320); // 完成
		Assert.isTrue(win.mouseEnabled, "结束恢复**原来的** mouseEnabled");
		Assert.isTrue(win.mouseChildren, "结束恢复**原来的** mouseChildren");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms"], "同拍型开窗行");
	}

	// 原本不可点击的照旧不可点击（issue 硬约束）；mixed 标志对逐位复原、
	// 不顺手「修好」。两窗同拍并发推进（静态位无交叉污染的另一面）
	public function test_originally_unclickable_window_stays_unclickable() {
		var parent = new Sprite();
		var still = new Sprite(); // 原本全不可点
		still.mouseEnabled = false;
		still.mouseChildren = false;
		var mixed = new Sprite(); // 原本半可点
		mixed.mouseEnabled = true;
		mixed.mouseChildren = false;
		var cb:Dynamic = function(a:Dynamic = null):Void {};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, still, cb, [still]);
		PopUpRealMove.In(parent, mixed, cb, [mixed]);
		Assert.isFalse(still.mouseEnabled, "屏蔽已生效（原 false 维持）");
		Assert.isFalse(mixed.mouseEnabled, "屏蔽生效（原 true 落 false）");
		Assert.isFalse(mixed.mouseChildren, "原 false 不翻真");
		PopUpRealMove.advance(1010); // prime（两窗同拍）
		PopUpRealMove.advance(1020); // t0
		PopUpRealMove.advance(1170); // p=0.5
		PopUpRealMove.advance(1320); // 完成
		Assert.isFalse(still.mouseEnabled, "恢复**原来的**值——原本不可点击的照旧不可点击");
		Assert.isFalse(still.mouseChildren, "同上");
		Assert.isTrue(mixed.mouseEnabled, "恢复原值 true");
		Assert.isFalse(mixed.mouseChildren, "恢复原值 false——不顺手修好");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms", "open frames=4 maxFrame=150ms firstShow=20ms"], "两窗各恰一行");
	}

	public function test_Out_blocks_mouse_during_and_restores_after() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var cb:Dynamic = function(a:Dynamic = null):Void {};
		PopUpRealMove.pinClock(5000);
		PopUpRealMove.Out(parent, win, cb, [win]);
		Assert.isFalse(win.mouseEnabled, "关窗动画期间屏蔽");
		Assert.isFalse(win.mouseChildren, "子级屏蔽");
		PopUpRealMove.advance(5010); // t0
		PopUpRealMove.advance(5160); // p=0.5
		Assert.isFalse(win.mouseEnabled, "半途仍屏蔽");
		PopUpRealMove.advance(5310); // 完成
		Assert.isTrue(win.mouseEnabled, "结束恢复");
		Assert.isTrue(win.mouseChildren, "结束恢复");
		assertDrain(["close frames=3 maxFrame=150ms firstShow=10ms"], "同拍型关窗行");
	}

	// —— 窗口复用（issue：关窗后 alpha 恢复 1——窗口实例会被复用）——

	// 开→关→开三连：每轮回调恰一次、终点 alpha=1；重开以当下 y（关窗终态
	// 位 170）为新 base——190+30 的起点回落到 170，不是回落到旧 base 200
	public function test_open_close_open_reuse_leaves_window_fully_visible() {
		var parent = new Sprite();
		var win = new Sprite();
		win.y = 200;
		var calls = 0;
		var cb:Dynamic = function(a:Dynamic = null):Void {
			calls++;
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, win, cb, [win]);
		PopUpRealMove.advance(1010); // prime
		PopUpRealMove.advance(1020); // t0
		PopUpRealMove.advance(1170);
		PopUpRealMove.advance(1320);
		Assert.equals(1, calls, "第一轮开窗恰一次");
		Assert.floatEquals(200, win.y, 1e-9, "第一轮终点 y=200");
		PopUpRealMove.pinClock(5000); // 改钉即受控钟走了 |新-旧| 毫秒
		PopUpRealMove.Out(parent, win, cb, [win]);
		PopUpRealMove.advance(5010); // 关窗首拍即起表
		PopUpRealMove.advance(5160);
		PopUpRealMove.advance(5310);
		Assert.equals(2, calls, "关窗恰一次");
		Assert.floatEquals(170, win.y, 1e-9, "关窗终点 y=170");
		PopUpRealMove.pinClock(9000);
		PopUpRealMove.In(parent, win, cb, [win]); // 复用：base 取当下 y=170
		PopUpRealMove.advance(9010); // prime
		PopUpRealMove.advance(9020); // t0
		PopUpRealMove.advance(9170);
		PopUpRealMove.advance(9320);
		Assert.equals(3, calls, "三轮各恰一次（开→关→开）");
		Assert.floatEquals(1, win.alpha, 1e-9, "复用终点 alpha=1——半透明残窗是缺陷（issue 硬约束）");
		Assert.floatEquals(170, win.y, 1e-9, "重开以当下 y=170 为 base（关窗终点位即重开起点，回落不回旧 base 200）");
		Assert.isTrue(win.mouseEnabled, "点击复原");
		Assert.isNull(EffectManager.effectInstances.get(win), "实例清理");
		assertDrain([
			"open frames=4 maxFrame=150ms firstShow=20ms",
			"close frames=3 maxFrame=150ms firstShow=10ms",
			"open frames=4 maxFrame=150ms firstShow=20ms"
		], "三轮各恰一行、按完成顺序");
	}

	// —— 多实例并发（effectInstances 是字典、多窗并行动画）——

	public function test_two_windows_animate_concurrently_independent_callbacks() {
		var parent = new Sprite();
		var winA = new Sprite();
		winA.y = 100;
		var winB = new Sprite();
		winB.y = 300;
		var callsA = 0;
		var callsB = 0;
		var gotA:Dynamic = null;
		var cbA:Dynamic = function(a:Dynamic = null):Void {
			callsA++;
			gotA = a;
		};
		var cbB:Dynamic = function(a:Dynamic = null):Void {
			callsB++;
		};
		PopUpRealMove.pinClock(1000);
		PopUpRealMove.In(parent, winA, cbA, [winA]);
		PopUpRealMove.In(parent, winB, cbB, [winB]);
		PopUpRealMove.advance(1010); // prime（双窗同拍）
		PopUpRealMove.advance(1020); // 双窗同拍起表
		PopUpRealMove.advance(1170); // p=0.5
		Assert.floatEquals(107.5, winA.y, 1e-9, "A 半途 y=100+7.5");
		Assert.floatEquals(307.5, winB.y, 1e-9, "B 半途 y=300+7.5——两实例同拍各自推进、互不干扰");
		PopUpRealMove.advance(1320); // 双窗同拍完成
		Assert.equals(1, callsA, "A 回调恰一次");
		Assert.equals(1, callsB, "B 回调恰一次");
		Assert.equals(winA, gotA, "A 的参数表（各回各的）");
		Assert.floatEquals(1, winA.alpha, 1e-9, "A 完成态");
		Assert.floatEquals(1, winB.alpha, 1e-9, "B 完成态");
		Assert.isNull(EffectManager.effectInstances.get(winA), "A 实例清理");
		Assert.isNull(EffectManager.effectInstances.get(winB), "B 实例清理");
		assertDrain(["open frames=4 maxFrame=150ms firstShow=20ms", "open frames=4 maxFrame=150ms firstShow=20ms"], "两实例各恰一行");
	}
}

/**
 * 驱动**真** EffectManager 派发链的最小窗口替身（PopUpLayerTest.AnimWindow
 * 同款形状）：物理 effect 字段是 TitleWindow.hx:26 的真形状（BaseWindow.hx:41
 * 赋值的那个槽），playEffect（EffectManager.hx:48-50）凭它走派发支；effect
 * 值预置 PopUpRealMove——接入面（PopUpRealMoveRuntime.maybeSwapEffect）换好
 * 后、addPopUp 调 EffectManager.In 时的真形态。打断语义（else 支）是
 * EffectManager 的既有代码，本替身只负责让链路走到它。
 */
private class EffectWindow extends Sprite {
	public var effect:Dynamic;

	public function new() {
		super();
	}
}
