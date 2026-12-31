package common.view.window;

import common.Settings;
import utest.Assert;

/**
 * PostWindow.imgUrl 取址步骤（// issue #460）的纯逻辑契约。write-tests 阶段，
 * 对 throw stub 失败。
 *
 * 被测是谁：PostWindow.resolveImgUrl——set_imgUrl（PostWindow.as:205-229，
 * Haxe 侧 :220-239）里 `new URLRequest(param1)`（PostWindow.as:222）的取址
 * 步骤提成可单测函数
 * （issue 测试节：eval 上无法观察 Loader 请求，取址步骤即单测面；PR 说明按
 * issue 要求写明这一代替关系）。实现是 shim.ImgUrlBase.resolveForFetch 的
 * 薄委托：相对图址补成后端完整地址、绝对原样、html5 不变（html5 分支是
 * #if 编译期，eval 上不可达，归 CI web-build/web-smoke 承接「html5 行为不变」
 * 验收）。
 *
 * 为什么需要它（本单根因）：鱼塘开通弹窗的教程图配置是相对地址
 * // legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:98
 * `<fishTutorial>module/ui/fish_tutorial.jpg</fishTutorial>`——WaterGrayOpen
 * .onWaterOpened（WaterGrayOpen.hx:65-72）经 replaceAppImg（无 appimg. 前缀
 * 原样透传，Settings.hx:205-215）交 imgUrl 裸 Loader 直拉（PostWindow.as:213
 * 的 new Loader 与 :222 的 load），android/cpp 上没有「swf 所在 URL」的基，
 * lime 见 scheme-less 地址读本地文件读不到——图永远不来，窗口空白且
 * onEffectEnd 按图幅 0×0 居中偏位。
 *
 * 期望值出处：
 *  - 相对夹具原文：nc_addon.php:98（见上）；补全规则与拼接路径
 *    // IconCacheRuntime.resolveForFetch（IconCacheRuntime.hx:167-186 提出、
 *    单源落 src/shim/ImgUrlBase.hx）+ build.sh:40 部署事实
 *    （source/core → www/home/qqfarm/core/）
 *  - 绝对形态先例：nc_addon.php:97 `<fishNPC>http://qzs.qq.com/...html</fishNPC>`
 *    （同一下发通道的绝对地址，补全不得碰）
 *  - 空值透传：set_imgUrl 的空值守卫（PostWindow.as:207-210）先行（现有
 *    PostWindowTest.test_imgUrl_empty_guards_no_loader 钉守卫本身），取址
 *    步骤对空值不发明
 *    （resolve(null/ "") 原样——IconCacheRuntime.hx:168-171 同款防御）
 *  - 后端基址夹具 "http://10.1.2.3:9999" 合成选值，经
 *    Settings.loadLocalSettings 注入（AndroidBackendTest
 *    .testRebaseFromSettingsReadsFlashvarStore 先例），测毕复位 {}
 *
 * 归 implement、不进单测的面：set_imgUrl 的接线（`new URLRequest(resolveImgUrl
 * (param1))`——一行改动，源码 review 承接）；加载失败停动画与诊断日志（issue
 * 「要做什么」3——显示/网络面）；html5 分支（见上）；真机验收（开通鱼塘后
 * 窗口见教程图且居中——issue 验收节，不阻塞合并）。
 */
@:access(common.view.window.PostWindow)
class PostWindowImgUrlTest {
	public function new() {}

	// 相对图址（nc_addon.php:98 原文）→ 实际请求的完整后端地址：
	// <farm_backend>/home/qqfarm/core/<原图址>（拼接路径 build.sh:40）
	public function test_resolveImgUrl_relativeGetsFullBackendAddress() {
		var settings = Settings.getInstance();
		settings.loadLocalSettings({"farm_backend": "http://10.1.2.3:9999"});
		Assert.equals("http://10.1.2.3:9999/home/qqfarm/core/module/ui/fish_tutorial.jpg",
			PostWindow.resolveImgUrl("module/ui/fish_tutorial.jpg"));
		settings.loadLocalSettings({}); // 复位，不外泄单例态
	}

	// 绝对图址原样：nc_addon.php:97 fishNPC 的绝对形态先例——任何基址都不动
	public function test_resolveImgUrl_absoluteStaysAsIs() {
		Assert.equals("http://qzs.qq.com/qzone/vas/static/2011/20110867.html",
			PostWindow.resolveImgUrl("http://qzs.qq.com/qzone/vas/static/2011/20110867.html"));
	}

	// 空值透传不发明：set_imgUrl 的空值守卫（PostWindow.as:207-210）先行，
	// 取址步骤对 null/空串原样返回（补全只对非空地址兜底）
	public function test_resolveImgUrl_emptyPassthrough() {
		Assert.isNull(PostWindow.resolveImgUrl(null));
		Assert.equals("", PostWindow.resolveImgUrl(""));
	}
}
