package common.view.window;

import support.QQOutletCapture;
import utest.Assert;

/**
 * UpgradeBlackWindow.onShare 的黑土地升级分享串拼装（issue #264 write-tests，
 * 对现状实现失败——现状用 StringTools.urlEncode，会把 data.rank 里出现的
 * 保留字符编成 %XX，AS3 encodeURIComponent 则原样）。
 *
 * 期望值出处：legacy/decompiled/main3_v_221/scripts/common/view/window/
 * UpgradeBlackWindow.as:40-66（onShare 全段）：
 * - :41 _loc2_ = 21 + data["place"]（stat 键与 url 参数同源）；
 * - :42-46 _loc3_ = {place:data["place"]+1, rank:data["rank"], stat:_loc2_}；
 * - :48-54 data["place"]==0 → BlackUpShare1 模板，否则 BlackUpShare2——
 *   模板逐字出处 legacy/decompiled/main3_v_221/scripts/common/Language.as:227-228；
 * - :56-64 六段拼接（url/desc/summary/title/site/pics）全部经 AS3 全局
 *   encodeURIComponent——保留字符集 A-Za-z0-9-_.!~*'() 原样，其余 UTF-8
 *   百分号三联**大写**（AS3 语言参考 encodeURIComponent 条；As3.hx:717-726
 *   shim 头注口径。issue 正文「百分号小写」与 shim 既有口径矛盾，按
 *   shim/原文为准）；
 * - :56 "mod=cgi_qzshare_onekey" + :58 "url=" 之间**无 ?/& 分隔符**
 *   （原版缺陷，逐字照钉——FarmLandsView.askSharePlane 同款）；
 * - :65 QzoneJSAPI.openWindow(_loc5_)、:66 super.close()。
 *
 * 判别注：生产 data.rank 是名次数字（setData 的 tfNum.text =
 * formatNumber(data["rank"])，UpgradeBlackWindow.as:110），不含保留字符；
 * 测试注入含保留字符的 rank 是用例设计——原文对 encodeURIComponent 的输入
 * 不加前置约束，输入什么编什么，注入判别字符是钉编码语义的最直接通道。
 * place 同理注入非负整数档两态驱动模板分派。
 *
 * 百分号三联的期望字面量由独立 oracle 生成（python3 urllib.parse.quote
 * （safe="-_.!~*'()"）逐段编码：Language.as:227-228 模板先按
 * UpgradeBlackWindow.as:48-54 的替换规则落 {place}={data.place+1}、
 * {rank}=data["rank"]，再行编码——替换规则见 Language.as:47-68 逐键正则）。
 * 不引用 shim 实现，避免与被测实现互为循环证据。
 *
 * 观测缝：QQOutletCapture（test/support/）在注册期持久换装
 * QzoneJSAPI.openWindow 捕获入参串——eval 的类首次使用即整类 JIT 编译
 * 固化静态引用（本类会被 UpgradeBlackWindowTest 的 formatNumber 先行
 * 编译，用例内临时换装对该类永久无效——实证见 QQOutletCapture.hx 类头），
 * 注册期持久换装是唯一可行形态；openWindow 真身在 QQOutlets.available=
 * false 下恒空转，换装语义透明。窗本体用 Type.createEmptyInstance 跳过
 * ctor（:23 Utils.getMaterial 无素材返回 null、:24 gotoAndStop 即
 * NPE——UpgradeBlackWindowTest 先例）；data 走公开 setter（setData 覆写里
 * _shareContent==null 提前跳段，探针实证 eval 安全）；super.close()（:66）
 * 在真空实例上是空转派发（TitleWindow.close 只 dispatchEvent + closeFn
 * 短路），捕获在 close 之前已完成。
 *
 * unverified（不在单测）：btnShare/btnCancel 的 CLICK 接线与关窗显示链
 * （显示面归 web-smoke）；formatNumber 的逗号分组已由
 * UpgradeBlackWindowTest 钉死，不在本文件重复。
 */
@:access(common.view.window.UpgradeBlackWindow)
class UpgradeBlackWindowShareTest {
	public function new() {}

	// 驱动 onShare 并返回本次新增的 openWindow 捕获（mark 增量读槽）
	function captureShare(place:Int, rank:String):Array<String> {
		var win = Type.createEmptyInstance(UpgradeBlackWindow);
		win.data = {"place": place, "rank": rank};
		var mark = QQOutletCapture.markOpenWindow();
		win.onShare(null); // param1 原文不使用（UpgradeBlackWindow.as:40）
		return QQOutletCapture.sinceOpenWindow(mark);
	}

	// UpgradeBlackWindow.as:48-54：place==0 → BlackUpShare1（模板出处
	// Language.as:227），place!=0 → BlackUpShare2（Language.as:228）；
	// 模板 {place} 键落 data["place"]+1（:43），{rank} 落原样 rank；
	// url 参数是 encodeURIComponent("" + (21+place))（:58）——数字无判别
	// 字符，两实现同值，钉的是拼装的数值语义
	public function test_onShare_template_dispatch_table() {
		var cases:Array<{place:Int, rank:String, url:String, summaryHead:String, why:String}> = [
			{
				place: 0, rank: "5", url: "url=21",
				// BlackUpShare1（Language.as:227）：place 键落 0+1=1、rank 落 5
				summaryHead: "%E6%88%91%E5%9C%A8%E3%80%90QQ%E5%86%9C%E5%9C%BA%E3%80%91%E9%87%8C%E6%88%90%E4%B8%BA%E3%80%90%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0%E3%80%911%E7%9A%84%E7%AC%AC5%E4%BD%8D",
				why: "place=0 → BlackUpShare1（:48-50）"
			},
			{
				place: 3, rank: "7", url: "url=24",
				// BlackUpShare2（Language.as:228）：place 键落 3+1=4、rank 落 7
				summaryHead: "%E6%88%91%E6%98%AF%E3%80%90QQ%E5%86%9C%E5%9C%BA%E9%87%8C%E5%BC%80%E6%8B%93%E9%BB%91%E5%9C%9F%E5%9C%B04%E7%AC%AC7%E4%BA%BA%E3%80%91",
				why: "place=3 → BlackUpShare2（:52-53）"
			}
		];
		for (c in cases) {
			var captured = captureShare(c.place, c.rank);
			Assert.equals(1, captured.length, c.why + "——openWindow 恰一次（:65）");
			var share = captured[0];
			Assert.isTrue(share.indexOf("mod=cgi_qzshare_onekey" + c.url) == 0,
				c.why + "——mod+url 段（:56-58，无分隔符原版缺陷照钉）：" + share.substr(0, 60));
			Assert.isTrue(share.indexOf("&summary=" + c.summaryHead) >= 0,
				c.why + "——summary 模板落键（:59，模板 Language.as:227-228）");
		}
	}

	// UpgradeBlackWindow.as:58-64 六段全串逐字（place=0、rank 注入保留字符
	// "3~!" 判别行）：rank 经模板进 summary，encodeURIComponent 下 `~!`
	// 原样保留——现状 StringTools.urlEncode 编成 %7E%21 即此处红。固定三键
	// （title/site/pics，:61-63）与 desc 空键（:59）逐字
	public function test_onShare_full_string_reserved_charset_raw() {
		var captured = captureShare(0, "3~!");
		Assert.equals(1, captured.length);
		// 期望串逐段（python urllib.parse.quote 独立 oracle 生成）：
		//   :56 "mod=cgi_qzshare_onekey" + :58 url=encodeURIComponent("21")
		var expected = "mod=cgi_qzshare_onekeyurl=21" // :56-58（无分隔符原版缺陷照钉）
			+ "&desc=" // :59
			// :60 summary——BlackUpShare1（Language.as:227）落 {place}=1、
			// {rank}=3~!；`~!` 原样是 encodeURIComponent 判别位
			+ "&summary=%E6%88%91%E5%9C%A8%E3%80%90QQ%E5%86%9C%E5%9C%BA%E3%80%91%E9%87%8C%E6%88%90%E4%B8%BA%E3%80%90%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0%E3%80%911%E7%9A%84%E7%AC%AC3~!%E4%BD%8D%EF%BC%8C%E6%88%91%E4%B8%8D%E6%98%AF%E5%9C%A8%E7%82%AB%E5%AF%8C%EF%BC%8C%E4%B9%9F%E4%B8%8D%E6%98%AF%E5%9C%A8%E7%82%AB%E6%88%91%E5%A4%9A%E6%9C%89%EF%BC%8C%E5%8F%AA%E6%98%AF%E4%BD%A0%E5%88%9A%E5%A5%BD%E5%8D%8E%E4%B8%BD%E5%9C%B0%E7%BB%8F%E8%BF%87%E9%89%B4%E8%AF%81%E4%BA%86%E6%88%91%E9%97%AA%E4%BA%AE%E5%8D%87%E7%BA%A7%EF%BC%81%E4%BD%A0%E6%98%AF%E7%AC%AC%E5%87%A0%E4%BD%8D%E5%91%A2%EF%BC%9F"
			+ "&title=%E7%82%B9%E5%87%BB%E8%BF%9B%E5%86%9C%E5%9C%BA%3E%3E%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0" // :61
			+ "&site=QQ%E5%86%9C%E5%9C%BA%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0" // :62
			+ "&pics=module%2Fui%2Ficons%2Fblackland.jpg"; // :63
		Assert.equals(expected, captured[0],
			"六段全串逐字（UpgradeBlackWindow.as:56-64）——rank 的 `~!` 必须原样：现状 StringTools.urlEncode 出 %7E%21 即此处红");
	}

	// BlackUpShare2 行全串（place=3、rank="5("——`(` 同族保留字符原样）：
	// 模板分派的另一支也走 encodeURIComponent（UpgradeBlackWindow.as:52-53、:60）
	public function test_onShare_full_string_template2_reserved_charset_raw() {
		var captured = captureShare(3, "5(");
		Assert.equals(1, captured.length);
		var expected = "mod=cgi_qzshare_onekeyurl=24" // :56-58（21+3=24）
			+ "&desc=" // :59
			// BlackUpShare2（Language.as:228）落 {place}=4、{rank}=5(——`(` 原样
			+ "&summary=%E6%88%91%E6%98%AF%E3%80%90QQ%E5%86%9C%E5%9C%BA%E9%87%8C%E5%BC%80%E6%8B%93%E9%BB%91%E5%9C%9F%E5%9C%B04%E7%AC%AC5(%E4%BA%BA%E3%80%91%EF%BC%8C%E5%A4%A9%E7%A9%BA%E4%B8%80%E5%A3%B0%E5%B7%A8%E5%93%8D%EF%BC%8C%E6%88%91%E5%86%8D%E6%AC%A1%E9%97%AA%E4%BA%AE%EF%BC%81%E8%B5%B6%E7%B4%A7%E5%8A%A0%E5%85%A5%E5%9C%9F%E5%9C%B0%E5%8D%87%E7%BA%A7%E6%96%B0%E9%9D%A9%E5%91%BD%E5%90%A7%EF%BC%81"
			+ "&title=%E7%82%B9%E5%87%BB%E8%BF%9B%E5%86%9C%E5%9C%BA%3E%3E%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0" // :61
			+ "&site=QQ%E5%86%9C%E5%9C%BA%E5%8D%87%E7%BA%A7%E9%BB%91%E5%9C%9F%E5%9C%B0" // :62
			+ "&pics=module%2Fui%2Ficons%2Fblackland.jpg"; // :63
		Assert.equals(expected, captured[0],
			"BlackUpShare2 行六段全串逐字——rank 的 `(` 必须原样：现状 StringTools.urlEncode 出 %28 即此处红");
	}
}
