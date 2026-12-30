package shim;

import lime.app.Future;
import lime.app.Promise;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import openfl.utils.AssetLibrary;
import support.FakeSwfLibrary;
import utest.Assert;

/**
 * shim.LocalSwfLoader 的完成/失败推迟契约（issue #470 write-tests，对未
 * 修复实现失败；被测的是 shim——原版没有的东西，行为出处 // issue #470）。
 *
 * 背景（issue #470【原因】节）：原版 Flash Loader.load() 的约定是 COMPLETE
 * 绝不早于 load() 返回——网络加载恒晚于调用栈。移植后走 lime 的
 * Assets.loadLibrary(...).onComplete(...)，lime Future.onComplete 对已完成
 * 结果**立即回调**（lime 8.3.2 Future.hx:124-132 `if (isComplete) listener
 * (value)`，eval 实测同步）；shop_v_7 在 libraries.xml:16 是
 * preload="true"，启动时已载入——于是加载完成抢在 LocalSwfLoader.load()
 * 返回之前。Module.onLoadModuleFile 按原版顺序先 requestFile 后记
 * _loadEvent/_loading（Module.as:137-142），同步完成时 _loadEvent 还是
 * null 不重新派发（第一次点击丢失），随后 _loading 又置 true 卡死。
 *
 * issue 要做什么 1（本文件钉的契约）：「在 LocalSwfLoader 里保证完成和失败
 * 都不会在 load() 返回之前通知，恢复 Flash Loader.load() 的约定。素材已载
 * 入时，推迟到 load() 返回之后再执行完成处理，尽量在同一帧或下一帧……
 * 未载入的素材走原来的路径，不额外推迟。LoadForensics 的记录……要保留」。
 *
 * 驱动方式（为什么必须借注入缝，见 src/shim/LocalSwfLoader.hx 缝注）：
 * eval 测试编译不带 lime 的 tools 定义，Assets.loadLibrary 的实现体整个被
 * 编译期裁掉、返回的 promise 永不落地（容器内实测：注册过的库也一样）——
 * 「同步完成」与「异步完成」两种形态在 eval 都无从复现。测试经
 * LocalSwfLoader.libraryLoader 缝喂三种 Future 形态（生产 null 缺省行为
 * 不受影响）：
 *  - Future.withValue(lib)：已完成 Future——onComplete 注册即同步回调，
 *    逐字复刻「素材已预载」形态（issue #470 罪证链的机制本体）；
 *  - new Promise 持有不派发：load() 返回后手动 complete()——「素材未预载、
 *    稍后到达」的形态，回调天然晚于 load() 返回；
 *  - Future.withError：同步失败形态。
 * 「load() 返回之后」的具体时点经 LocalSwfLoader.pumpDeferred() 显式推进
 * （issue「尽量在同一帧或下一帧」的机器可测面；生产的每帧接线归
 * implement，eval 无帧循环——Scale9Skin.relayoutNow「无帧循环环境走显式
 * 收敛入口」先例）。
 *
 * 修复前三用例全红的形态：write-tests 阶段 load() 没接注入缝，eval 里
 * 完成/失败都永不到达——COMPLETE/IO_ERROR 计数恒 0、取证注册表无终态；
 * implement 接缝 + 推迟后转绿。count==2 的判别（完成后再泵不再派发）只有
 * 「推迟队列执行后清空」的实现能过——重复执行队列的错误实现红在这笔。
 */
class LocalSwfLoaderTest {
	// 库 id 经 URL 尾段映射（LocalSwfLoader.libraryIdForUrl：module/ 后尾段
	// 文件名去 .swf）；用商店真 URL 形态——nc_main.php:16
	// `<module name="Shop Module" url="$url/module/ui/shop_v_7.swf" />`
	static inline var SHOP_URL:String = "http://x.com/module/ui/shop_v_7.swf";

	public function new() {}

	public function teardown() {
		// 注入缝复位——用例间零泄漏（ServerTimeClock.unpin 同款收尾纪律）
		LocalSwfLoader.libraryLoader = null;
	}

	// 取证注册表里该 id 已落终态（endAt != null）的条目数——LoadForensics
	// bootReport() 的 loads 拷贝逐条带 endAt（LoadForensics.hx:102-121），
	// 测试按差量判定，与历史条目无关
	private function forensicsEnded(id:String):Int {
		var count:Int = 0;
		var report:Dynamic = shim.LoadForensics.bootReport();
		for (l in (report.loads:Array<Dynamic>)) {
			if (l.id == id && l.endAt != null) {
				count++;
			}
		}
		return count;
	}

	// issue #470 完成标准 1（完成面）：素材已载入（Future 注册即同步回调的
	// 形态）时——load() 返回前 contentLoaderInfo 不派 COMPLETE、content 不
	// 就位；推迟执行（pumpDeferred）后恰好派发一次、content 就位，再泵不
	// 重派。LoadForensics 的完成终态随派发落账（issue 要求保留的记录）。
	public function test_loaded_library_defers_complete_until_after_load_returns() {
		var endedBefore:Int = forensicsEnded("shop_v_7");
		LocalSwfLoader.libraryLoader = function(id:String):Future<AssetLibrary> {
			return cast Future.withValue(new FakeSwfLibrary());
		};
		var loader:LocalSwfLoader = new LocalSwfLoader();
		var complete:Int = 0;
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(e) {
			complete++;
		});
		loader.load(new URLRequest(SHOP_URL));
		// load() 返回前不许通知——Flash Loader.load() 约定（issue #470 恢复对象）
		Assert.equals(0, complete);
		Assert.isNull(loader.content);
		// 推迟执行后恰好一次（「同一帧或下一帧」的机器面＝一次泵内落地）
		LocalSwfLoader.pumpDeferred();
		Assert.equals(1, complete);
		Assert.notNull(loader.content);
		// 完成终态取证随派发落账（issue #470「LoadForensics 的记录要保留」）
		Assert.equals(endedBefore + 1, forensicsEnded("shop_v_7"));
		// 队列执行后清空：再泵不重派
		LocalSwfLoader.pumpDeferred();
		Assert.equals(1, complete);
	}

	// issue #470 完成标准 1（失败面）：「完成和失败」同契约——同步失败的
	// Future 形态下 load() 返回前不派 IO_ERROR，推迟后恰好一次；失败终态
	// 取证（recordError）随派发落账。
	public function test_loaded_library_defers_io_error_until_after_load_returns() {
		var endedBefore:Int = forensicsEnded("shop_v_7");
		LocalSwfLoader.libraryLoader = function(id:String):Future<AssetLibrary> {
			return cast Future.withError("boom470");
		};
		var loader:LocalSwfLoader = new LocalSwfLoader();
		var complete:Int = 0;
		var error:Int = 0;
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(e) {
			complete++;
		});
		loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, function(e) {
			error++;
		});
		loader.load(new URLRequest(SHOP_URL));
		Assert.equals(0, error);
		// 推迟执行后 IO_ERROR 恰好一次，且不伴生 COMPLETE
		LocalSwfLoader.pumpDeferred();
		Assert.equals(1, error);
		Assert.equals(0, complete);
		Assert.equals(endedBefore + 1, forensicsEnded("shop_v_7"));
		// 再泵不重派
		LocalSwfLoader.pumpDeferred();
		Assert.equals(1, error);
	}

	// issue #470 完成标准 1（不变面）：「未载入的素材走原来的路径，不额外
	// 推迟」——完成在 load() 返回之后才到达的（Promise 持有、手动 complete
	// 复刻网络/加载延迟形态），回调就地执行：complete() 一调即派 COMPLETE，
	// 不需要泵。
	public function test_unloaded_library_completion_is_not_deferred() {
		var promise:Promise<AssetLibrary> = new Promise<AssetLibrary>();
		LocalSwfLoader.libraryLoader = function(id:String):Future<AssetLibrary> {
			return cast promise.future;
		};
		var loader:LocalSwfLoader = new LocalSwfLoader();
		var complete:Int = 0;
		loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(e) {
			complete++;
		});
		loader.load(new URLRequest(SHOP_URL));
		Assert.equals(0, complete);
		// 完成在 load() 返回后到达：就地派发，不额外推迟（complete 一调即派）
		promise.complete(new FakeSwfLibrary());
		Assert.equals(1, complete);
		Assert.notNull(loader.content);
	}
}
