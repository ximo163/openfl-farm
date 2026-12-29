package support;

import com.qzone.corelib.net.RSLManager;
import com.qzone.qfa.control.Application;
import com.qzone.qui.utils.FrameTimer;
import common.GetCropID;
import module.FarmApplication;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.system.ApplicationDomain;

/**
 * 仓库/商店瓦片「图标就绪跳过 1 秒延迟」六族测试的共用驱动器
 *（issue #450 write-tests；原版没有的测试基建，出处 // issue #450）。
 *
 * 覆盖的四件驱动琐事（六份测试文件逐字雷同的零件，收一处）：
 *
 * 1. **帧推进**：FrameTimer 是 ENTER_FRAME 帧驱动（FrameTimer.hx:108-125），
 *    init 的 `_stage == null` 只装一次门（:76-83）使赢家舞台是**首个**调用
 *    init 的测试的舞台——本进程里 FrameTimerTest/CropItemTest 注册在先，
 *    赢家未必是本套件钉的 FakeStage。@:privateAccess 直读赢家实例再对它
 *    手动派发 ENTER_FRAME，与注册顺序脱钩（probe 实证写法可编译可派发）。
 *    30fps 下 1000ms = 30 帧（FrameTimer.hx:92 的
 *    Math.ceil(1000/1000*frameRate)）；测试一律用 30fps，和真机 24fps 的
 *    24 帧无关——「满 1 秒」按帧数断言对任意帧率成立。
 * 2. **setContent 计数**：MaterialProxy.setContent 首行 DiagLog.debug
 *    （MaterialProxy.hx:114，`setContent type=<t> id=<n>`），DiagLogCapture
 *    换装后的 log 在 eval 照记（其 ioOn 闸被安装器旁路，机制见
 *    test/support/DiagLogCapture.hx 类头）——每次调用精确计一，与素材
 *    是否解析成功无关（[miss] 静默早退也在打点之后）。作物/鱼 id 按用例
 *    唯一分配（9501+ 作物、8101+ 鱼），跨用例/跨文件零串扰，不需要清槽。
 * 3. **eval 不抛环境**：setContent 的种子/鱼苗支在 eval 裸环境必抛
 *    Null Access——GetCropID.getSeedUrl 读 theApp.model（theApp 只在
 *    module/Main 启动时设置，GetCropIDTest 头注同述）、requestClass 读
 *    RSLManager.applicationDomain（null 上取 hasDefinition 即炸）。
 *    两处静态按 DogRenderTest 先例 save/restore 接线：theApp 钉
 *    FarmApplication 实例（model 是空 AppData，getCropByID 查无 9501+
 *    的 id → URL ""）、domain 钉 currentDomain。于是 setContent 走
 *    requestClass 的 [miss] no-url 静默早退（真实 shim 是否解析不影响
 *    计数，见上）或偶发 [hit] 的 eval 留痕路径，两条都不抛——瓦片回调
 *    尾部的 _loaded/_hasSetCrop 置位得以到达（不接线时它被异常截断，
 *    issue 验收 4 无从观测）。
 * 4. **就绪标记**：eval 无图库，SymbolClass.attach 整段不执行（bind 的
 *    eval 分支留痕即返），生产登记点永不触发——测试直接调
 *    SymbolClass.recordSymbolReady 走同一登记通道（issue #450 明确允许
 *    留这个测试可写入口）。作物 id 按文件分配唯一段（见各测试类头），
 *    无需反向清除入口。
 */
class IconDelayHarness {
	static var stage:Stage = null;

	/** 进程级 FrameTimer 舞台只装一次；赢家舞台实例读回供 drive 派发。 */
	public static function ensureStage():Stage {
		if (stage == null) {
			stage = FakeStage.make(30);
		}
		FrameTimer.init(stage);
		return cast @:privateAccess FrameTimer._stage;
	}

	/** 对赢家舞台手动派发 n 次 ENTER_FRAME（FrameTimer 唯一推进器）。 */
	public static function drive(frames:Int):Void {
		var winner:Stage = ensureStage();
		for (i in 0...frames) {
			winner.dispatchEvent(new Event(Event.ENTER_FRAME));
		}
	}

	/** MaterialProxy.setContent(type, id) 全进程累计调用次数（DiagLogCapture
	 * 通道，含本调用之前的全部历史——id 按用例唯一，累计即本例计数）。 */
	public static function countSetContent(type:String, id:Int):Int {
		var want:String = "setContent type=" + type + " id=" + id;
		var n:Int = 0;
		for (r in DiagLogCapture.records) {
			if (r.message == want) {
				n++;
			}
		}
		return n;
	}

	/** eval 不抛环境接线（见类头 3）：返回保存的原值对，teardown 复原。 */
	public static function wireStatics():{domain:ApplicationDomain, app:Application} {
		var saved = {
			domain: RSLManager.applicationDomain,
			app: GetCropID.theApp
		};
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		GetCropID.theApp = new FarmApplication();
		return saved;
	}

	public static function restoreStatics(saved:{domain:ApplicationDomain, app:Application}):Void {
		RSLManager.applicationDomain = saved.domain;
		GetCropID.theApp = saved.app;
	}
}
