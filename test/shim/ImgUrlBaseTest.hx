package shim;

import common.Settings;
import utest.Assert;

/**
 * shim.ImgUrlBase（// issue #460：图片相对地址的后端补全）的纯逻辑契约。
 * write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：resolve(base, url) 纯补全 + resolveForFetch(url) 平台入口
 * （src/shim/ImgUrlBase.hx 类头「规则」节）。规则自 IconCacheRuntime
 * .resolveForFetch 提出（IconCacheRuntime.hx:167-186），本测试按 issue 测试节
 * 逐面钉：相对图片地址、绝对地址、/ 开头、空值、后端地址末尾有无 /。
 *
 * 夹具与期望值的出处：
 *  - 相对图址原文：legacy/deploy/QFarmFlash/source/core/source/xml/mod/
 *    nc_addon.php:98 `<fishTutorial>module/ui/fish_tutorial.jpg</fishTutorial>`
 *    （本单现象的配置源头，经 WaterGrayOpen.onWaterOpened → PostWindow.imgUrl
 *    直拉——replaceAppImg 不含 appimg. 前缀原样透传，Settings.hx:205-215）；
 *    同族相对形态 // nc_addon.php:275 secondList
 *    `{"id":"VipSeedTabBg", "src":"module/ui/vipseeds/VipSeedTabBg.jpg"}`
 *  - 绝对形态先例（同一下发通道）：// nc_addon.php:97
 *    `<fishNPC>http://qzs.qq.com/qzone/vas/static/2011/20110867.html</fishNPC>`
 *  - 固定 core 拼接路径：legacy/deploy/QFarmFlash/build.sh:40
 *    `rsync -a source/core/ www/home/qqfarm/core/`（AndroidBackend.CORE_PATH
 *    / SwfUrlBase.CORE_BASE 同一部署事实）
 *  - 「相对」判式（无 scheme、不以 / 或 # 开头）：IconCacheRuntime.hx:189-198
 *    isRelative，与 AndroidBackend.rebase :62-64 / SwfUrlBase.resolveCpp :97-99
 *    三处同款
 *  - base 尾部 / 容忍：IconCacheRuntime.hx:215-221 joinCore
 *    （AndroidBackend.joinCore 同款）
 *  - 无 .php 后缀门（图片形态全收）：IconCacheRuntime.hx:63-66「改写后缀门
 *    不同：CGI 只认 .php，图标是 .jpg/.png」
 *  - resolveForFetch 的基址分派（eval 面＝android 生产路径）：AndroidBackend
 *    .resolveBase 的 flashvar farm_backend 覆盖优先 + DEFAULT_BASE 兜底
 *    （AndroidBackend.hx:46-54）；注入面先例
 *    AndroidBackendTest.testRebaseFromSettingsReadsFlashvarStore
 *    （Settings.loadLocalSettings，测毕复位 {} 不外泄单例态）
 *  - 后端基址夹具 "http://10.1.2.3:9999" 是合成选值（AndroidBackendTest 同款
 *    形态）；DEFAULT_BASE 兜底期望直接引用 AndroidBackend.DEFAULT_BASE 常量
 *    （换地址重出 APK 只改那行——AndroidBackend.hx:38 注），测试不写死字面量
 *
 * 归 implement、不进单测的面：html5 分支（#if 编译期，eval 上不可达——CI
 * web-build/web-smoke 承接「html5 行为不变」验收）；android/linux 目标分派
 * （#if 编译期）；IconCacheRuntime 侧的委托改造；PostWindow.set_imgUrl 的
 * 接线（归 test/common/view/window/PostWindowImgUrlTest.hx 钉取址步骤）；
 * 加载失败停动画与诊断日志（issue「要做什么」3——显示/网络面，真机归所有者）。
 */
class ImgUrlBaseTest {
	public function new() {}

	// resolve：相对图片地址 → <base>/home/qqfarm/core/<url>；后端地址末尾
	// 有无 / 都拼出同一地址（不产生双斜杠）
	public function test_resolve_relativeImageJoinsBackendCorePath() {
		var cases:Array<{base:String, url:String, expected:String}> = [
			{
				// base 无尾 /（AndroidBackendTest 同款合成形态）
				base: "http://10.1.2.3:9999",
				// nc_addon.php:98 fishTutorial 原文
				url: "module/ui/fish_tutorial.jpg",
				// 拼接路径 build.sh:40 部署事实
				expected: "http://10.1.2.3:9999/home/qqfarm/core/module/ui/fish_tutorial.jpg"
			},
			{
				// base 带尾 /：joinCore 容忍（IconCacheRuntime.hx:215-221）
				base: "http://10.1.2.3:9999/",
				url: "module/ui/fish_tutorial.jpg",
				expected: "http://10.1.2.3:9999/home/qqfarm/core/module/ui/fish_tutorial.jpg"
			},
			{
				// nc_addon.php:275 secondList 同族相对形态（VipSeed 页签背景）
				base: "http://10.1.2.3:9999",
				url: "module/ui/vipseeds/VipSeedTabBg.jpg",
				expected: "http://10.1.2.3:9999/home/qqfarm/core/module/ui/vipseeds/VipSeedTabBg.jpg"
			}
		];
		for (c in cases) {
			Assert.equals(c.expected, ImgUrlBase.resolve(c.base, c.url), 'base=${c.base} url=${c.url}');
		}
	}

	// resolve：绝对地址（带 scheme）原样返回——nc_addon.php:97 fishNPC 的
	// 绝对形态走同一下发通道，补全不得碰
	public function test_resolve_leavesAbsoluteUrlsAlone() {
		var base:String = "http://10.1.2.3:9999";
		var urls:Array<String> = [
			// nc_addon.php:97 原文
			"http://qzs.qq.com/qzone/vas/static/2011/20110867.html",
			// 合成：https 与图片扩展（绝对形态的另两变体）
			"https://example.com/img/pic.jpg"
		];
		for (url in urls) {
			Assert.equals(url, ImgUrlBase.resolve(base, url), 'url=${url}');
		}
	}

	// resolve：/ 开头（根相对）与 # 开头（锚点）原样返回——判式不以 / 或 #
	// 开头为「相对」（IconCacheRuntime.hx:189-198 与 rebase/resolveCpp 同款）
	public function test_resolve_leavesRootedAndAnchoredUrlsAlone() {
		var base:String = "http://10.1.2.3:9999";
		Assert.equals("/home/qqfarm/core/module/ui/fish_tutorial.jpg",
			ImgUrlBase.resolve(base, "/home/qqfarm/core/module/ui/fish_tutorial.jpg"));
		Assert.equals("#anchor", ImgUrlBase.resolve(base, "#anchor"));
	}

	// resolve：空值原样透传——url 空串/null 不补全（IconCacheRuntime.hx:168-171
	// 同款防御）；base null/空串 = 没配后端，不发明地址（:71-72 同款透传）
	public function test_resolve_passthroughOnEmptyAndMissingInputs() {
		var base:String = "http://10.1.2.3:9999";
		Assert.equals("", ImgUrlBase.resolve(base, ""));
		Assert.isNull(ImgUrlBase.resolve(base, null));
		Assert.equals("module/ui/fish_tutorial.jpg", ImgUrlBase.resolve(null, "module/ui/fish_tutorial.jpg"));
		Assert.equals("module/ui/fish_tutorial.jpg", ImgUrlBase.resolve("", "module/ui/fish_tutorial.jpg"));
	}

	// resolve：无 .php 后缀门——图址形态（.swf 例外的对照、带 ? 查询串）一律
	// 按相对整串拼接：CGI 改写只认 *.php（AndroidBackend.rebase，见
	// AndroidBackendTest.testRebaseLeavesNonPhpAndMissingInputsAlone 的
	// module/ui/lite_ui_v_0.swf 原样例），图片补全无此门（IconCacheRuntime.hx
	// :63-66），也不拆 ? 查询段
	public function test_resolve_hasNoPhpSuffixGate() {
		var base:String = "http://10.1.2.3:9999";
		Assert.equals("http://10.1.2.3:9999/home/qqfarm/core/module/ui/lite_ui_v_0.swf",
			ImgUrlBase.resolve(base, "module/ui/lite_ui_v_0.swf"));
		Assert.equals("http://10.1.2.3:9999/home/qqfarm/core/module/ui/fish_tutorial.jpg?ver=2",
			ImgUrlBase.resolve(base, "module/ui/fish_tutorial.jpg?ver=2"));
	}

	// resolveForFetch：eval 面＝android 生产路径——Settings flashvar 表
	// farm_backend 覆盖优先（注入面先例 AndroidBackendTest），绝对地址任何
	// 基址都不动；测毕复位 {} 不外泄单例态
	public function test_resolveForFetch_readsFlashvarBackendOnEvalMirrorOfAndroid() {
		var settings = Settings.getInstance();
		settings.loadLocalSettings({"farm_backend": "http://10.1.2.3:9999"});
		Assert.equals("http://10.1.2.3:9999/home/qqfarm/core/module/ui/fish_tutorial.jpg",
			ImgUrlBase.resolveForFetch("module/ui/fish_tutorial.jpg"));
		// nc_addon.php:97 绝对形态：原样
		Assert.equals("http://qzs.qq.com/qzone/vas/static/2011/20110867.html",
			ImgUrlBase.resolveForFetch("http://qzs.qq.com/qzone/vas/static/2011/20110867.html"));
		settings.loadLocalSettings({}); // 复位（AndroidBackendTest 同款收尾）
		// 表里无 farm_backend → DEFAULT_BASE 兜底（AndroidBackend.hx:46-54）；
		// 期望引常量不写字面量（换地址重出 APK 只改 AndroidBackend.hx:38）
		Assert.equals(AndroidBackend.DEFAULT_BASE + "/home/qqfarm/core/module/ui/fish_tutorial.jpg",
			ImgUrlBase.resolveForFetch("module/ui/fish_tutorial.jpg"));
	}
}
