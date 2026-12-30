package framework.base;

import com.qzone.corelib.net.RSLManager;
import com.qzone.qfa.data.Resource;
import com.qzone.qfa.managers.ResourceManager;
import common.CommonData;
import common.Consts;
import common.Settings;
import events.CommonEvent;
import lime.app.Future;
import module.FarmApplication;
import openfl.events.Event;
import openfl.utils.AssetLibrary;
import shim.LocalSwfLoader;
import support.FakeSwfLibrary;
import utest.Assert;

/**
 * framework.base.Module 触发事件重新派发的时序契约（issue #470
 * write-tests，对未修复实现失败）——「素材已预载时派发 MSG_SHOW_SHOP 一次，
 * 加载完成后该事件被重新派发恰好一次，_loading 为 false」+「连着派发两次
 * 触发事件，只加载一次，窗口只打开一次」（issue #470【测试】节模块面原文）。
 *
 * 原版语义出处（被测的排序是翻译类逐字译码，本测试不改它、只钉它在推迟
 * 加载完成下的整体结果）：
 * - legacy/decompiled/main3_v_221/scripts/framework/base/Module.as:137-142
 *   （onLoadModuleFile：`rslManager.requestFile(...)` 在先，移除监听、
 *   `_loading = true`、`_loadEvent = e` 在后——原版靠网络加载恒晚于 load()
 *   返回，这个顺序永远安全）；
 * - Module.as:46-62（onDownloadSuccess：`_loading = false`、`_loaded = true`、
 *   `_loadEvent != null` 时把触发事件按原 type/data 重新派发给 app——控制器
 *   装配好后「重放那次点击」，窗口才开）；
 * - legacy/decompiled/main3_v_221/scripts/module/FarmApplication.as:1039-1040
 *   （商店注册 loadLater([Consts.MSG_SHOW_SHOP, …], null)，触发事件是
 *   MSG_SHOW_SHOP）；
 * - nc_main.php:16（`<module name="Shop Module" url="$url/module/ui/
 *   shop_v_7.swf" />`——name "Shop Module" 解析出的 URL 尾段即 shop_v_7，
 *   libraries.xml:16 预载库）。
 *
 * 测试形态：用本文件内的探针模块 ShopTriggerProbeModule（Module 子类，
 * name 覆写为商店真名 "Shop Module"=Consts.MODULE_SHOP，onModuleLoadSuccess
 * 不覆写——装配链是显示树构造不进纯逻辑测试，ModuleShopTest 类头同款立场；
 * 被钉的时序逻辑全在基类 Module 的 onLoadModuleFile/onDownloadSuccess 里，
 * 逐字走真代码）。事件计数 listener 挂在 app 上全程不摘：加载完成前的计数
 * 即用户点击次数，加载完成后多出来的一次即「重新派发」——模块自身的触发
 * 监听首击后即移除，不能拿它当计数器。
 *
 * 「素材已载入」形态：libraryLoader 缝喂 Future.withValue——lime 对已
 * 完成 Future 的 onComplete 注册即同步回调（lime 8.3.2 Future.hx:124-132，
 * eval 实测），逐字复刻 shop_v_7 预载库的重开现场。eval 里
 * Assets.loadLibrary 是死路（#if tools 编译期裁掉，详见
 * src/shim/LocalSwfLoader.hx 缝注），不借缝无从复现。
 *
 * 修复前红的形态：write-tests 阶段 load() 没接注入缝，完成永不到达——
 * 重新派发计数差（用例 1 期望 2 得 1）、_loading 恒 true、libraryLoader
 * 零调用（用例 2 期望 1 得 0）。implement 接缝 + 推迟后：完成落在 pump
 * 里，onDownloadSuccess 读到的是已就位的 _loadEvent，重新派发恰好一次。
 */
@:access(framework.base.Module)
@:access(com.qzone.corelib.net.RSLManager)
@:access(com.qzone.qfa.managers.ResourceManager)
class ModuleTriggerRedispatchTest {
	// 配置资源的键＝Settings m_params.config_url 的值（Module.as:121-123 的
	// 取值链）；moduleList 形状出处 nc_main.php:8-24
	static inline var CONFIG_KEY:String = "test-issue470-config.xml";
	static inline var SHOP_URL:String = "http://x.com/module/ui/shop_v_7.swf";

	var app:FarmApplication;
	var probe:ShopTriggerProbeModule;
	var savedRsl:RSLManager;
	var savedDataList:Dynamic;
	var libraryLoads:Int;

	public function new() {}

	public function setup() {
		libraryLoads = 0;
		// config_url 取值链（Module.as:121-123）：Settings 属性 + 同键 Resource
		Settings.getInstance().loadLocalSettings({config_url: CONFIG_KEY});
		var res:Resource = new Resource();
		res.url = CONFIG_KEY;
		// nc_main.php:16 商店行形状（$url 展开成任意主机不影响尾段映射）
		res.data = '<?xml version="1.0" encoding="utf-8" ?><data><moduleList>'
			+ '<module name="Shop Module" url="' + SHOP_URL + '" />' + '</moduleList></data>';
		var rm:ResourceManager = ResourceManager.gi();
		savedDataList = rm._dataList;
		rm._dataList = new openfl.utils.Dictionary<String, Resource>(true);
		rm.addResource(res);
		// rslManager 真身单例（requestFile → LocalSwfLoader 全链走真代码）；
		// 缓存清空——url 键缓存会跨用例残留（DogRenderTest 静态置换先例）
		savedRsl = CommonData.rslManager;
		CommonData.rslManager = RSLManager.getInstance();
		CommonData.rslManager._cache = new openfl.utils.Dictionary<String, Dynamic>();
		// 「素材已载入」形态：Future 注册即同步回调（issue #470 罪证机制）
		LocalSwfLoader.libraryLoader = function(id:String):Future<AssetLibrary> {
			libraryLoads++;
			return cast Future.withValue(new FakeSwfLibrary());
		};
		app = new FarmApplication();
		probe = new ShopTriggerProbeModule(app);
		// FarmApplication.as:1039-1040 同款注册：容器传 null、触发事件含
		// MSG_SHOW_SHOP
		probe.loadLater([Consts.MSG_SHOW_SHOP], null);
	}

	public function teardown() {
		LocalSwfLoader.libraryLoader = null;
		CommonData.rslManager = savedRsl;
		var rm:ResourceManager = ResourceManager.gi();
		// 不用 removeResource：它对 Resource 实例调用不存在的方法 destroy
		// （原版 ResourceManager.as:197-207 removeResource，_loc2_.destroy()
		// 在 :202 动态调用——Resource 是 dynamic class、没有该方法；移植侧
		// 是 Reflect.callMethod，eval 上会抛）——直接复原字典（弱键字典新建
		// 形状照抄 ctor）
		rm._dataList = savedDataList;
		Settings.getInstance().loadLocalSettings(null);
	}

	// issue #470 模块面 1：素材已载入时派发 MSG_SHOW_SHOP 一次，加载完成后
	// 该事件被重新派发恰好一次，_loading 为 false。
	public function test_show_shop_is_redispatched_exactly_once_after_load_completes() {
		var seen:Int = 0;
		app.addEventListener(Consts.MSG_SHOW_SHOP, function(e:Event) {
			seen++;
		});
		// 第一次点击（自动测试日志形态：「点中了 shop → moduleLoad Shop Module」）
		app.dispatchEvent(new CommonEvent(Consts.MSG_SHOW_SHOP, null));
		// 用户点击计数 1；加载完成在 load() 返回前不许到达（Flash 约定恢复后
		// 完成必晚于 requestFile 返回，此处 load() 同步返回即无重派）
		Assert.equals(1, seen);
		// 加载完成（推迟队列推进＝「同一帧或下一帧」的机器面）
		LocalSwfLoader.pumpDeferred();
		// 重新派发恰好一次（Module.as:60-62：_loadEvent 按原 type/data 重放）
		Assert.equals(2, seen);
		// _loading 复位（Module.as:55）——重开现场的真机形态是 _loading 卡
		// true 不再清（issue #470【原因】节尾），修复后必须在完成时落 false
		Assert.isFalse(probe._loading);
		Assert.isTrue(probe.loaded);
		// 完成只来一次：再泵不重派
		LocalSwfLoader.pumpDeferred();
		Assert.equals(2, seen);
	}

	// issue #470 模块面 2：连着派发两次触发事件，只加载一次，窗口只打开
	// 一次（重新派发恰好一次；第二击到不了 onLoadModuleFile——首击处理里
	// Module.as:138 已把本类型触发监听从 app 摘除，requestFile 不被二次
	// 调起；_loading 门（Module.as:116-118）拦的是加载中仍挂着的其它触发
	// 类型的再派发）。
	public function test_back_to_back_triggers_load_once_and_redispatch_once() {
		var seen:Int = 0;
		app.addEventListener(Consts.MSG_SHOW_SHOP, function(e:Event) {
			seen++;
		});
		app.dispatchEvent(new CommonEvent(Consts.MSG_SHOW_SHOP, null));
		// 第二击紧跟着到达：计数到 2（监听器对每次真实派发都计——用户的两击
		// 都在内）。第二击不产生新的加载——首击处理里 Module.as:138 已把本类型
		// 触发监听从 app 摘除，onLoadModuleFile 压根收不到它；此时 _loading
		// 已 true（Module.as:139），门（Module.as:116-118）只对仍挂着的其它
		// 触发类型生效
		app.dispatchEvent(new CommonEvent(Consts.MSG_SHOW_SHOP, null));
		Assert.equals(2, seen);
		// 只加载一次：第二击已无触发监听（上注），requestFile 不被二次调起。
		// url 缓存拼回调（RSLManager.as:182-200）与 _loading 门
		// （Module.as:116-118）是「加载中再发起」形态的后续防线，本用例不涉
		Assert.equals(1, libraryLoads);
		// 加载完成后：窗口只打开一次＝重新派发恰好一次（计数 2 点击 + 1 重放）
		LocalSwfLoader.pumpDeferred();
		Assert.equals(3, seen);
		Assert.isFalse(probe._loading);
		// 再泵零新增
		LocalSwfLoader.pumpDeferred();
		Assert.equals(3, seen);
	}
}

/**
 * 商店模块探针（// issue #470 测试基建）：Module 子类，name 取商店真名
 *（ModuleShop.as:56-58 = Consts.MODULE_SHOP "Shop Module"，与 nc_main.php
 * moduleList 的键一致），其余沿基类逐字真码——被钉的是基类
 * onLoadModuleFile/onDownloadSuccess 的时序契约，壳的反射装配（显示树
 * 构造）不进纯逻辑测试。
 */
private class ShopTriggerProbeModule extends Module {
	public function new(param1:FarmApplication) {
		super(param1);
	}

	// ModuleShop.as:56-58（原版 override get name，逐字同文）
	override private function get_name():String {
		return Consts.MODULE_SHOP;
	}
}
