package framework.net.core;

import com.qzone.qfa.managers.events.RequestEvent;
import framework.net.CommandDefs;
// 播种须与实现同钟（HttpOperationExTest 先例）：HttpOperationEx.as:71/:108
// 种/读同用 flash.utils.getTimer，实现照翻为 shim.As3.getTimer
// （HttpOperationEx.hx:6）——lessons「49.7 天定时炸弹」条。
import shim.As3.getTimer;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.TimerEvent;
import openfl.net.URLRequest;
import support.FakeSocketOp;
import support.RecordingURLLoader;
import utest.Assert;

/**
 * HttpOperationEx 超时的逐请求有效性（issue #463 write-tests）。
 *
 * 出处：issue #463（原版行为不变量仍归 legacy/decompiled/main3_v_221/
 *   scripts/framework/net/core/HttpOperationEx.as:34 的 m_timeout=60*1000、
 *   :138-139 的 FAULT 载荷 {errorType: HTTP_ERR_TIMEOUT, content: ""}、
 *   :107-146 的 reload 重试一次规则——三者不变）。
 *
 * 修复策略钉住说明：issue 允许「每请求各用各的计时」或「共用计时器但只在
 * 没有请求等待时才停、发送时确保已启动」两案。翻译不重写原则取偏离原版
 * 最小的一案——共享静态 _timer（HttpOperationEx.as:12）保留，本文件据此
 * 断言：只要还有请求在等待回复，_timer.running 必须保持 true（一个请求
 * 的结束不得停掉别人的计时），send() 必须保证 _timer 已启动。timer 停表
 * 时机（计数归零即停 vs 启动后常转）不钉，两择皆可。
 *
 * 时间推进手段：不真实等待/sleep（CLAUDE.md 测试规则）——m_timerValue 直排
 * getTimer()-61000 越过 60s 窗（HttpOperationExTest 同款），滴答经
 * _timer.dispatchEvent(new TimerEvent(TIMER)) 手动驱动：openfl Timer 停表
 * 后不再有真实滴答，但 dispatchEvent 仍会派到已注册的监听（Timer.hx:147-160
 * 与 EventDispatcher 真身）——所以「超时 FAULT 到达」断言只在计时机制确实
 * 存活（running==true，上面另行断言）的前提下有意义，两者缺一不可。
 *
 * 传输层：send() 经 support.FakeSocketOp（override open() 产
 * RecordingURLLoader），不触网。
 *
 * 用例与 issue「测试」节逐条对应：①两请求同等待、先完成一个、另一个
 * 60s 后收到超时且只有一次；②所有请求都完成后再发新请求仍有超时。
 * httpStatus 变体覆盖第二处 _timer.stop()（HttpOperationEx.hx:146-149/
 * HttpOperationEx.as:162-165）。
 */
@:access(framework.net.core.HttpOperationEx, com.qzone.qfa.managers.operation.HttpOperation)
class HttpOperationExTimeoutTest {
	public function new() {}

	// 共享静态 _timer 是进程级状态：构造（:40-42）/clearAll 起停在用例间串扰，
	// teardown 统一停表（HttpOperationExTest 同款先例——eval 上常驻 Timer
	// 会让解释器不退出）
	public function teardown() {
		if (HttpOperationEx._timer != null) {
			HttpOperationEx._timer.stop();
		}
	}

	// 「借出→发出」的最小复刻（CmdServiceRequest.hx:101-108/:81）：open() 每次
	// 借出重建加载器，send() 计时登记自此起算。返回新加载器替身供完成模拟
	static function borrowSend(op:FakeSocketOp):RecordingURLLoader {
		op.open();
		op.send();
		return cast(op._urlLoader, RecordingURLLoader);
	}

	// ① issue「测试」节第一条：两个请求同时在等回复；先完成其中一个——
	// 它的收尾不得影响另一个的超时计时。随后推进到 60s：另一个收到超时
	// FAULT（:138-139 载荷逐字），且只有一次
	public function test_completing_one_request_keeps_timeout_alive_for_pending_other() {
		var op1 = new FakeSocketOp();
		var op2 = new FakeSocketOp();
		var rec1 = borrowSend(op1);
		borrowSend(op2);

		// op1 的 COMPLETE 走真身 handleComplete：RESULT 派发 + clearAll 收尾
		rec1.data = "p1";
		rec1.dispatchEvent(new Event(Event.COMPLETE));

		// 核心契约（issue #463「超时要对每个请求都有效」）：op2 还在等回复，
		// 共享计时器必须仍在走——原版 clearAll 的 _timer.stop()（HttpOperationEx
		// .as:185-189）一刀切，第一个请求完成后所有等待者再无超时
		Assert.isTrue(HttpOperationEx._timer.running); // ← 修复前为 false

		// 推进到 60s：op2 收到超时 FAULT
		var faults:Array<RequestEvent> = [];
		op2.addEventListener(RequestEvent.FAULT, function(e) faults.push(cast(e, RequestEvent)));
		op2.m_timerValue = getTimer() - 61000;
		HttpOperationEx._timer.dispatchEvent(new TimerEvent(TimerEvent.TIMER));
		Assert.equals(1, faults.length);
		Assert.equals(CommandDefs.HTTP_ERR_TIMEOUT, Reflect.field(faults[0].data, "errorType")); // HttpOperationEx.as:138
		Assert.equals("", Reflect.field(faults[0].data, "content")); // :139 键是 content 不是 errorContent

		// 且只有一次：FAULT 后监听摘除/去重门落位，再滴答不再派发
		op2.m_timerValue = getTimer() - 61000;
		HttpOperationEx._timer.dispatchEvent(new TimerEvent(TimerEvent.TIMER));
		Assert.equals(1, faults.length);
	}

	// ①变体：先结束的请求走 httpStatus 4xx-5xx 分支——HttpOperationEx.as:162-165
	// 是第二处 _timer.stop()，同样不得停掉等待者的计时
	public function test_httpstatus_settle_of_one_request_keeps_timeout_alive_for_pending_other() {
		var op1 = new FakeSocketOp();
		var op2 = new FakeSocketOp();
		var rec1 = borrowSend(op1);
		borrowSend(op2);

		rec1.dispatchEvent(new HTTPStatusEvent(HTTPStatusEvent.HTTP_STATUS, false, false, 500));

		Assert.isTrue(HttpOperationEx._timer.running); // ← 修复前为 false

		var faults:Array<RequestEvent> = [];
		op2.addEventListener(RequestEvent.FAULT, function(e) faults.push(cast(e, RequestEvent)));
		op2.m_timerValue = getTimer() - 61000;
		HttpOperationEx._timer.dispatchEvent(new TimerEvent(TimerEvent.TIMER));
		Assert.equals(1, faults.length);
		Assert.equals(CommandDefs.HTTP_ERR_TIMEOUT, Reflect.field(faults[0].data, "errorType"));
	}

	// ② issue「测试」节第二条：所有请求都结束后（计时器此时停/不停两择）
	// 再发新请求，send() 必须确保计时已启动，新请求仍有超时
	public function test_send_after_all_completed_rearms_timeout() {
		var op1 = new FakeSocketOp();
		var rec1 = borrowSend(op1);
		rec1.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "down"));

		// op1 已终结（ioerrorHandler → clearAll）。此刻发新请求：
		var op3 = new FakeSocketOp();
		borrowSend(op3);
		Assert.isTrue(HttpOperationEx._timer.running); // ← 原版 send（HttpOperationEx.as:77-81）不重启动，修复前为 false

		var faults:Array<RequestEvent> = [];
		op3.addEventListener(RequestEvent.FAULT, function(e) faults.push(cast(e, RequestEvent)));
		op3.m_timerValue = getTimer() - 61000;
		HttpOperationEx._timer.dispatchEvent(new TimerEvent(TimerEvent.TIMER));
		Assert.equals(1, faults.length);
		Assert.equals(CommandDefs.HTTP_ERR_TIMEOUT, Reflect.field(faults[0].data, "errorType"));
		Assert.equals("", Reflect.field(faults[0].data, "content"));
	}
}
