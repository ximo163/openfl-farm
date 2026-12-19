package mc.view.farm.research;

import support.QQOutletCapture;
import utest.Assert;

/**
 * ResearchModel.shareHandler 的科研分享串拼装（issue #264 write-tests，
 * 对现状实现失败——现状用 StringTools.urlEncode，会把保留字符 `~!*'()`
 * 编成 %XX，AS3 encodeURIComponent 则原样）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/
 * ResearchModel.as:416-426（shareHandler 全段）：
 * - :418 "cgi_qzshare_onekey" 起手——**无 mod= 前缀**（农场侧
 *   FarmLandsView.as:846/UpgradeBlackWindow.as:56 有 mod=，牧场侧没有，
 *   原版如此，逐字照钉）；
 * - :419-424 六段拼接（url/desc/summary/title/site/pics）全部经 AS3 全局
 *   encodeURIComponent——保留字符集 A-Za-z0-9-_.!~*'() 原样，其余 UTF-8
 *   百分号三联**大写**（AS3 语言参考 encodeURIComponent 条；As3.hx:717-726
 *   shim 头注口径。issue 正文「百分号小写」与 shim 既有口径矛盾，按
 *   shim/原文为准）；
 * - :419 "url=" 直拼串首，与 cgi_qzshare_onekey 之间**无 ?/& 分隔符**
 *   （原版缺陷，逐字照钉——spec/modules/pasture-wild-adventure.json:454
 *   「mod 名与 url= 之间无 ?/& 分隔符，逐字照记」同族互证）；
 * - :420 desc 键恒空（encodeURIComponent("")）；
 * - :425 ExternalInterface.call("window.open", _loc6_)——翻译落
 *   QQOutlets.call（ResearchModel.hx 类头 PORT-NOTE(qq-outlet)，
 *   no-qzone-jsapi deviations 族）。
 *
 * shareHandler 五参是公开输入面，注入判别字符不需要额外的用例设计注——
 * 调用方给什么原文编什么。
 *
 * 百分号三联的期望字面量由独立 oracle 生成（python3 urllib.parse.quote
 * （safe="-_.!~*'()"）编码各输入串），不引用 shim 实现，避免与被测
 * 实现互为循环证据。
 *
 * 观测缝：QQOutletCapture（test/support/）在注册期持久换装 QQOutlets.call
 * 捕获 (method, 第一参)——eval 的类首次使用即整类 JIT 编译固化静态引用，
 * 用例内临时换装/复原不可靠（实证见 QQOutletCapture.hx 类头），持久换装
 * 是可行形态；QQOutlets.call 真身恒空转返 null，换装语义透明。
 * ResearchModel 用 Type.createEmptyInstance 真空实例（shareHandler 只拼
 * 五参不触字段/单例，ResearchModelTest 先例）。
 *
 * unverified（不在单测）：window.open 的宿主侧真实打开（no-qzone-jsapi
 * deviations 族，独立部署不发送）；shareHandler 的调用方接线
 * （ResearchWin 族显示链归 web-smoke）。
 */
class ResearchModelShareTest {
	public function new() {}

	// 驱动 shareHandler 并返回本次新增的捕获（mark 增量读槽）
	function captureShare(p1:String, p2:String, p3:String, p4:String, p5:String):Array<{method:String, arg1:Dynamic}> {
		var rm = cast(Type.createEmptyInstance(ResearchModel), ResearchModel);
		var mark = QQOutletCapture.markCall();
		rm.shareHandler(p1, p2, p3, p4, p5);
		return QQOutletCapture.sinceCall(mark);
	}

	// ResearchModel.as:419-424：保留字符集整表原样——输入五参同串覆盖
	// A-Za-z0-9 与 -_.!~*'() 全 15 个符号位；`cgi_qzshare_onekey` 无 mod=
	// 前缀、与 url= 无分隔符（:418-419 原版缺陷照钉）；window.open 方法名
	// 逐字（:425）
	public function test_shareHandler_reserved_charset_raw_table() {
		// 行：输入串 → 编码期望（python urllib.parse.quote 独立 oracle）；
		// 行 1 覆盖保留字符集全集原样、行 2 覆盖转义集（空格/%/+/等 ASCII
		// 符号 + CJK 百分号三联大写）、行 3 混合
		var cases:Array<{input:String, enc:String, why:String}> = [
			{
				input: "abcXYZ019-_.!~*'()",
				enc: "abcXYZ019-_.!~*'()",
				why: "保留字符集整表原样（:419-424 encodeURIComponent 语义）"
			},
			{
				input: " %+/?&#=+农",
				enc: "%20%25%2B%2F%3F%26%23%3D%2B%E5%86%9C",
				why: "转义集：空格 %20（非 +）、符号与 CJK 百分号三联大写"
			},
			{
				input: "a!~*'() b农&%",
				enc: "a!~*'()%20b%E5%86%9C%26%25",
				why: "混合：保留原样 + 转义百分号"
			}
		];
		for (c in cases) {
			var captured = captureShare(c.input, c.input, c.input, c.input, c.input);
			Assert.equals(1, captured.length, c.why + "——QQOutlets.call 恰一次（:425）");
			Assert.equals("window.open", captured[0].method, "方法名逐字（:425）");
			// :418-424 全串：无 mod= 前缀、url 直拼、desc 恒空（:420）
			var expected = "cgi_qzshare_onekey" + "url=" + c.enc + "&desc=" + "&summary=" + c.enc + "&title=" + c.enc + "&site=" + c.enc + "&pics="
				+ c.enc;
			Assert.equals(expected, captured[0].arg1,
				c.why + "——全串逐字（:418-424）：现状 StringTools.urlEncode 把 !~*'() 编成 %21%7E%2A%27%28%29 即此处红");
		}
	}

	// ResearchModel.as:419-421：五参各归各位——五参注入互异串，逐键断言
	// 不错位（url←param1、summary←param2、title←param3、site←param4、
	// pics←param5）
	public function test_shareHandler_param_positions_table() {
		var captured = captureShare("U", "S", "T", "SI", "P");
		Assert.equals(1, captured.length);
		// 纯 ASCII 字母无判别差异（两实现同值），本行钉拼装键位不是编码
		Assert.equals("cgi_qzshare_onekeyurl=U&desc=&summary=S&title=T&site=SI&pics=P", captured[0].arg1,
			"五参键位（ResearchModel.as:419-424）");
	}
}
