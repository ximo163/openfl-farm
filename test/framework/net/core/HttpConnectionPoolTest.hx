package framework.net.core;

import com.qzone.qfa.managers.events.RequestEvent;
import shim.As3.getTimer; // 同钟播种（HttpOperationExTest 先例，lessons「49.7 天定时炸弹」条）
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.TimerEvent;
import support.FakeSocketOp;
import support.RecordingURLLoader;
import utest.Assert;

/**
 * HttpConnectionPool 对象复用 × HttpOperationEx 收尾次序（issue #463
 * write-tests，「防止回复处理时误伤新请求」）。
 *
 * 出处：issue #463（复用链事实归 legacy/decompiled/main3_v_221/scripts/
 *   framework/net/core/HttpConnectionPool.as:26-40 与 framework/commands/
 *   CmdServiceRequest.as:100-131——池 shift/push 复用，destroy 在 RESULT/FAULT
 *   派发期间 free）。
 *
 * 复用确实会发生（issue 要求「查清 free 的调用时机」的证据链，测试按此驱动）：
 * CmdServiceRequest.destroy()（CmdServiceRequest.hx:114-122）把对象 free 回
 * 池，而 destroy 由 onRequestSuccess/onRequestFailed 在 RESULT/FAULT **派发
 * 期间**同步执行（:62/:171）——派发链上 CommandEvent 的回调（如
 * FarmLandModel.onGetOutput 的 reGetOutput，FarmLandModel.hx:1703）可以再发
 * 新请求，借到的正是刚回池的同一个对象。对象被重新 open()+send() 后，
 * 旧的收尾代码才继续跑：handleComplete 里先派发再 `m_isHandled = true` +
 * clearAll()（HttpOperationEx.hx:45-53）——后置的收尾会摘掉新加载器的监听、
 * 把新请求的去重门重新关死，新请求永远没有回音。ioerrorHandler(:175-187)、
 * timerFn 超时(:98-131)、httpStatusHandler(:133-156) 同构。
 *
 * 验收契约（与修复手段无关——「先收尾再派发」或「收尾前核对还是不是自己的
 * 加载器」都应满足）：RESULT/FAULT 派发期间对象被回池复用后，旧收尾不得
 * 误伤新请求——
 *   ① m_isHandled 保持 false（send :75 的重置不被后置写回覆盖）；
 *   ② _urlLoader 仍是新请求的加载器（不被 clearAll→close 置空）；
 *   ③ 新加载器上的事件监听仍活着（COMPLETE 到达能派发新 RESULT）。
 *
 * 表驱动四种收尾路径：RESULT 派发 / ioerror FAULT / 超时 FAULT / httpStatus
 * FAULT。传输层走 support.FakeSocketOp，不触网。
 */
@:access(framework.net.core.HttpOperationEx, com.qzone.qfa.managers.operation.HttpOperation, framework.net.core.HttpConnectionPool)
class HttpConnectionPoolTest {
	public function new() {}

	public function teardown() {
		// 共享静态 _timer 进程级停表（HttpOperationExTest 同款先例）；池是
		// 单例，freeList 复原防用例间串扰
		if (HttpOperationEx._timer != null) {
			HttpOperationEx._timer.stop();
		}
		HttpConnectionPool.getInstance()._freeList = [];
	}

	// utest 断言写在派发回调里会被 dispatchEvent 的栈吞掉上下文，一律在
	// 监听里只记录、断言放到 settle 返回后
	function runReuseScenario(kind:String):ReuseOutcome {
		var pool = HttpConnectionPool.getInstance();
		var op = new FakeSocketOp();
		op.open();
		op.send();
		var recorder1 = cast(op._urlLoader, RecordingURLLoader);

		var reuse = new ReuseRecord();
		var capture:Array<String> = [];
		var reused = false;

		// 生产次序（CmdServiceRequest.hx:105-106 → destroy :114-122 → 新请求
		// prepare :101-108 + execute :81）：RESULT/FAULT 到达 → free 回池 →
		// 借出（同一对象）→ open() 重建加载器 → send() 重新发出。一次性哨兵
		// 不用 m_isHandled 判——「先收尾再派发」修法会在派发前把它置 true，
		// 拿它当门会让复刻在修复后的实现上跳过
		var listenType = kind == "result" ? RequestEvent.RESULT : RequestEvent.FAULT;
		op.addEventListener(listenType, function(e) {
			if (reused == false) {
				reused = true;
				pool.free(op);
				var op2 = pool.borrow();
				op2.addEventListener(RequestEvent.RESULT, function(e2) capture.push(Std.string(e2.data)));
				op2.open();
				op2.send();
				reuse.sameOp = (op == op2);
			}
		});

		switch (kind) {
			case "result":
				recorder1.data = "r1";
				recorder1.dispatchEvent(new Event(Event.COMPLETE));
			case "ioerror":
				recorder1.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "down"));
			case "timeout":
				op.m_timerValue = getTimer() - 61000;
				op.timerFn(new TimerEvent(TimerEvent.TIMER));
			case "httpstatus":
				recorder1.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 500));
		}

		// settle 全部返回后才观测：此刻旧的收尾代码已跑完
		reuse.loader = op._urlLoader;
		reuse.isHandled = op.m_isHandled;

		var recorder2:RecordingURLLoader = null;
		if (Std.isOfType(reuse.loader, RecordingURLLoader)) {
			recorder2 = cast reuse.loader;
		}
		if (recorder2 != null && recorder2 != recorder1) {
			recorder2.data = "r2";
			recorder2.dispatchEvent(new Event(Event.COMPLETE));
		}
		return new ReuseOutcome(reuse, recorder1, recorder2, capture);
	}

	function assertReuseSurvived(out:ReuseOutcome, kind:String):Void {
		var reuse = out.reuse;
		// 前置 sanity：池确实把同一对象发了回来（不复用则本用例无意义）
		Assert.isTrue(reuse.sameOp, '$kind: 回池后应借到同一对象');
		Assert.notNull(out.recorder2, '$kind: 复用后应换用新加载器');

		// ① 去重门不被旧收尾关死（HttpOperationEx.as:75 send 重置后，
		// :52/:159/:199 的后置写回不得再覆盖）
		Assert.isFalse(reuse.isHandled, '$kind: 新请求的 m_isHandled 不得被旧收尾置回 true');

		// ② 新加载器不被 clearAll→close（HttpOperationEx.as:206-217）置空
		Assert.equals(out.recorder2, reuse.loader, '$kind: 新请求的加载器不得被旧收尾清掉');

		// ③ 新加载器的监听仍活着：COMPLETE 到达 → 新 RESULT 派发，载荷是
		// 新回复（"r2"）。capture 恰为一条——"r1" 永远到不了 capture：
		// capture 监听是在第一次 RESULT/FAULT **派发期间**才挂上的，而 openfl
		// 9.5.2 的 addEventListener 遇活跃迭代器会 copy() 快照
		// （openfl/events/EventDispatcher.hx:217-225），派发循环走遍的是快照，
		// 派发中新挂的监听收不到本次在途事件——四个变体同此。本用例验收的是
		// issue「测试」节第三条「新请求的回复能正常收到」，r1 的到达不属于它。
		Assert.equals(1, out.capture.length, '$kind: 新请求的 RESULT 应能到达');
		Assert.equals("r2", out.capture[out.capture.length - 1], '$kind: 新回复载荷');
	}

	// issue「测试」节第三条主变体：在 RESULT 处理函数里立即发新请求、
	// 借到同一个对象——新请求的回复能正常收到
	public function test_result_dispatch_reuse_survives_old_cleanup() {
		assertReuseSurvived(runReuseScenario("result"), "result");
	}

	// issue「要做什么」2 点名 ioerrorHandler 同样检查
	public function test_ioerror_fault_dispatch_reuse_survives_old_cleanup() {
		assertReuseSurvived(runReuseScenario("ioerror"), "ioerror");
	}

	// 同上：timerFn 的超时 FAULT 路径（HttpOperationEx.as:119-131 同样先派发
	// 后 clearAll）
	public function test_timeout_fault_dispatch_reuse_survives_old_cleanup() {
		assertReuseSurvived(runReuseScenario("timeout"), "timeout");
	}

	// 同上：httpStatusHandler（HttpOperationEx.as:153-160 摘监听在派发后）
	public function test_httpstatus_fault_dispatch_reuse_survives_old_cleanup() {
		assertReuseSurvived(runReuseScenario("httpstatus"), "httpstatus");
	}
}

// 复用观测记录（匿名结构经 Dynamic 读回会失去类型——`length - 1` 变
// Float、数组下标编译不过，用真类钉字段类型）
private class ReuseRecord {
	public var loader:openfl.net.URLLoader = null;
	public var isHandled:Bool = true;
	public var sameOp:Bool = false;

	public function new() {}
}

private class ReuseOutcome {
	public var reuse:ReuseRecord;
	public var recorder1:RecordingURLLoader;
	public var recorder2:RecordingURLLoader;
	public var capture:Array<String>;

	public function new(reuse:ReuseRecord, recorder1:RecordingURLLoader, recorder2:RecordingURLLoader, capture:Array<String>) {
		this.reuse = reuse;
		this.recorder1 = recorder1;
		this.recorder2 = recorder2;
		this.capture = capture;
	}
}
