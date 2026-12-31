package module.mainScene.farmLand;

import com.qzone.qfa.control.Application;
import framework.net.NetHelper;
import framework.net.core.HttpConnectionPool;
import framework.net.core.HttpOperationEx;
import shim.As3.getTimer; // 同钟播种（HttpOperationExTest 先例，lessons「49.7 天定时炸弹」条）
import openfl.events.TimerEvent;
import support.FakeSocketOp;
import support.RecordingURLLoader;
import utest.Assert;

/**
 * 「扩建」超时全链路：请求超时后 m_reclaiming 为 false，再点能发出新请求
 * （issue #463 write-tests，「测试」节第四条原文）。
 *
 * 出处：
 * - issue #463（验收行为：超时兜底对每个请求有效 → 扩建点击恢复）
 * - legacy/decompiled/main3_v_221/scripts/module/mainScene/farmLand/
 *   FarmLandModel.as:607-614（nextReclaimCondition——m_reclaiming 置真门）
 *   与 :1902-1906（onReclaimConditionFailed——失败回调清 m_reclaiming）
 *
 * 同类普查（issue「要做什么」3，src/module/ 的「等回复期间置真、收到回复
 * 才清」标记——本文件类头登记，修复需不需要落到它们身上看这里的结论）：
 * - FarmLandModel.m_reclaiming（本文件所验）：onReclaimConditionSuccess
 *   （FarmLandModel.hx:1238）与 onReclaimConditionFailed（:1674）双路清，
 *   失败回调经 Application.run 的 error 监听接线（Application.hx:76-79）——
 *   只要超时 FAULT 发出，链路自恢复，无需改模型；
 * - FarmLandModel.m_harvestRequesting：onNetError 的 harvest/scrounge 分支
 *   末尾 harvestAll(_loc2_)（FarmLandModel.hx:864/:884）首行清
 *   m_harvestRequesting（:1059）——同前提自恢复；
 * - WaterModel._requestPending：onNetError 无条件第一行清（WaterModel.hx:454）
 *   ——同前提自恢复。
 * 三者的共同前提都是「超时 FAULT 真的派发」——共享计时器被单个请求停掉
 * 时它不派发，本文件验的就是这条前提补好之后扩建链端到端恢复。
 * 全量普查表（含 CardsGameWindow._clickLocked、Session.isExpLocked 等
 * src/module/ 其余标记及各自超时恢复结论）在 handbook/architecture/net.md
 * 「同类普查」节——上面三条只是本链路验证直接依赖的子集，不代替它。
 *
 * 链路驱动（全真件，只有传输层是替身）：
 * NetHelper.sendRequest → 真 Application.run（Application.hx:66-87 的
 * complete/error 监听接线不复制进测试）→ 真 CmdServiceRequest（prepare/
 * execute/onRequestFailed/destroy 全真）→ FakeSocketOp（HttpOperationEx
 * 真身，override open() 产 RecordingURLLoader 不触网——eval 裸 load 崩，
 * RecordingURLLoader.hx 类头）。借出侧对象经 HttpConnectionPool 预置
 * （生产 prepare 每次借出都 open() 重建加载器，替身必须是 open() 的产物，
 * FakeSocketOp.hx 类头）。
 *
 * 场景复刻 issue「现象」：先有别的请求结束（共享计时器被停）→ 点「扩建」
 * → 回复永远不来 → 超时兜底必须仍然生效。
 *
 * 共享计时器选型钉住：同 HttpOperationExTimeoutTest 类头——「还有请求在等
 * 回复时 _timer.running 必须 true、send() 必须确保计时已启动」。滴答经
 * _timer.dispatchEvent 手动驱动（不真实等待），故 running 断言是验收的
 * 必要组成。
 */
@:access(framework.net.core.HttpOperationEx, com.qzone.qfa.managers.operation.HttpOperation, framework.net.core.HttpConnectionPool, module.mainScene.farmLand.FarmLandModel)
class ReclaimTimeoutChainTest {
	var savedTheApp:Application;

	public function new() {}

	public function setup() {
		savedTheApp = NetHelper.theApp;
		// 池是进程级单例：清空防别的用例遗留的对象掺进借出序（本测试预置
		// 传输替身的前提是 freeList 里它是第一个）
		HttpConnectionPool.getInstance()._freeList = [];
	}

	public function teardown() {
		NetHelper.theApp = savedTheApp;
		if (HttpOperationEx._timer != null) {
			HttpOperationEx._timer.stop();
		}
		HttpConnectionPool.getInstance()._freeList = [];
	}

	// issue「测试」节第四条原文：「扩建：请求超时后 m_reclaiming 为 false，
	// 再点能发出新请求」
	public function test_reclaim_timeout_recovers_and_reclick_resends() {
		var pool = HttpConnectionPool.getInstance();
		NetHelper.theApp = new Application(); // 真 run 链（RecordingApp.hx 构造先例）

		// 场景前置（issue「现象」）：游戏里一个无关请求先完成——修复前它的
		// 收尾把共享计时器停掉（clearAll 的 _timer.stop()，HttpOperationEx.hx:169）。
		// 修复后这里停/不停两择（归零停 vs 常转，见类头选型说明），不断言——
		// 契约只在「等待中的请求计时必须活着」
		var blip = new FakeSocketOp();
		blip.ioerrorHandler(new openfl.events.IOErrorEvent(openfl.events.IOErrorEvent.IO_ERROR));

		// 点「扩建」：池里预置传输替身（真 prepare 借出后 open() 重建加载器）
		var reclaimOp = new FakeSocketOp();
		pool.free(reclaimOp);
		var model = new FarmLandModel();
		model.nextReclaimCondition(); // FarmLandModel.as:607-614
		Assert.isTrue(model.m_reclaiming); // 等回复期间置真（:609-611）

		var loader1 = cast(reclaimOp._urlLoader, RecordingURLLoader);
		Assert.equals(1, loader1.loads.length); // 请求已发出（不触网）

		// 契约（issue #463）：扩建请求在等回复，计时必须活着——修复前共享计时
		// 器停在 blip 收尾处、send() 不重启动，这里为 false，超时永远不来
		Assert.isTrue(HttpOperationEx._timer.running);

		// 推进到 60s：超时 FAULT → onRequestFailed（CmdServiceRequest.hx:181-202）
		// → CommandEvent.ERROR → onReclaimConditionFailed（FarmLandModel.as:1902-1906）
		reclaimOp.m_timerValue = getTimer() - 61000;
		HttpOperationEx._timer.dispatchEvent(new TimerEvent(TimerEvent.TIMER));
		Assert.isFalse(model.m_reclaiming); // 超时后 m_reclaiming 为 false

		// 再点「扩建」：能发出新请求。destroy（CmdServiceRequest.hx:114-122）
		// 已把对象 free 回池——借回同一个对象正是生产形态（对象复用验收在
		// HttpConnectionPoolTest），这里只验「新请求上路」
		model.nextReclaimCondition();
		Assert.isTrue(model.m_reclaiming); // 等回复标记重新置真
		var loader2 = cast(reclaimOp._urlLoader, RecordingURLLoader);
		Assert.isTrue(loader2 != loader1); // open() 重建过加载器
		Assert.equals(1, loader2.loads.length); // 新请求已发出
	}
}
