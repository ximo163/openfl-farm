package mc.control;

import common.LocalData;
import mc.view.main.window.tool.QuickShootWindow;
import openfl.display.BitmapData;
import openfl.net.URLRequestMethod;
import utest.Assert;

/**
 * ToolCommand._SaveQuick 的拍照上传 URL 拼装（issue #264 write-tests，
 * 对现状实现失败——现状用 StringTools.urlEncode，会把 picName/picDesc
 * 里的保留字符 `~!*'()` 编成 %XX，AS3 encodeURIComponent 则原样）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/control/
 * ToolCommand.as:346-369（_SaveQuick 全段）：
 * - :359-360 picName/picDesc 经 AS3 全局 encodeURIComponent——保留字符集
 *   A-Za-z0-9-_.!~*'() 原样，其余 UTF-8 百分号三联**大写**（AS3 语言参考
 *   encodeURIComponent 条；As3.hx:717-726 shim 头注口径。issue 正文
 *   「百分号小写」与 shim 既有口径矛盾，按 shim/原文为准）；
 * - :361 URL = saveQuickShootUrl + "needcompress=0&feeds=1&charset=utf-8
 *   &output_charset=utf-8&albumid=&refer=qqpasturesnap&picname=" + 编码名
 *   + ".jpg&desc=" + 编码文——基址与 needcompress 之间**无 ?/& 分隔符**
 *   （原版缺陷，逐字照钉；模块侧 quickshoot 的 postScreen 同款直拼
 *   QuickShootController.as:223 互证，feed=1 与 refer=qqpasturesnap 是
 *   牧场侧特有段）；
 * - :362-364 method POST、contentType application/octet-stream、data 是
 *   JPGEncoder(80).encode(bmpd)（JPEG 字节面已由 JPGEncoderTest/
 *   QuickShootControllerTest 钉死，本文件不重复）。
 *
 * picName/picDesc 是用户在拍照窗的输入（QuickShootWindow.as:250/:265
 * getter），输入面不受限，注入判别字符即用例本身。
 *
 * 百分号三联的期望字面量由独立 oracle 生成（python3 urllib.parse.quote
 * （safe="-_.!~*'()"）编码各输入串），不引用 shim 实现，避免与被测
 * 实现互为循环证据。
 *
 * 观测缝：_saveUld.__httpRequest（openfl URLLoader 的 __prepareRequest
 * 把 url/method/data/contentType 拷进 lime HTTPRequest）反射读回——
 * QuickShootControllerTest postScreen 同款先例（其类头注明 eval 的 load()
 * 同步返回不出网，utest 的 Sys.exit 兜底 URLLoader 线程悬挂）。ToolCommand
 * 用 Type.createEmptyInstance 真空实例 + 私有字段直排（_quickShootWindow/
 * bmpd/timeoutId——ctor 只接 MData 单例与本链无关）；QuickShootWindow 是
 * 签名 stub（getter 抛 not implemented），用类内 FakeQSWin extends
 * QuickShootWindow 覆写 getter 供值（QuickShootControllerTest 的 FakeWin
 * 同款手法）。timeoutId 直排大数句柄，As3.clearTimeout 查无此 id 空转。
 * saveQuickShootUrl 各用例显式钉值并在用例尾复原。
 *
 * unverified（不在单测）：上传应答处理 __onSaveQuickShootCompleteHandler
 * 的成功/失败分派（属另一条链，issue 边界外）；JPG 字节面（见上）；
 * URLLoader 真联网行为（单测不联网）。
 */
@:access(mc.control.ToolCommand)
class ToolCommandSaveQuickTest {
	public function new() {}

	static inline var PINNED_URL:String = "http://up.test/snap";

	// 驱动 _SaveQuick 并返回请求反射体（saveQuickShootUrl 复原）
	function driveSaveQuick(picName:String, picDesc:String):Dynamic {
		var saved = LocalData.saveQuickShootUrl;
		LocalData.saveQuickShootUrl = PINNED_URL;
		var tc = cast(Type.createEmptyInstance(ToolCommand), ToolCommand);
		var fw = cast(Type.createEmptyInstance(FakeQSWin), FakeQSWin);
		fw.fName = picName;
		fw.fDesc = picDesc;
		tc._quickShootWindow = fw;
		tc.bmpd = new BitmapData(8, 8, false, 0x336699);
		tc.timeoutId = 999999999.0; // 查无此 id，As3.clearTimeout 空转
		tc._SaveQuick();
		LocalData.saveQuickShootUrl = saved;
		Assert.isTrue(tc._saveUld != null, "_saveUld 装配在场（ToolCommand.as:353-358）");
		var req:Dynamic = Reflect.field(tc._saveUld, "__httpRequest");
		Assert.isTrue(req != null, "load 已发起（__prepareRequest 拷贝完成——QuickShootControllerTest 同款通道）");
		return req;
	}

	// ToolCommand.as:359-361：picName/picDesc 经 encodeURIComponent 后的
	// 全 URL 逐字——保留字符集、转义集、CJK 百分号大写、.jpg 插入位与
	// 参数序列各一行；基址与 needcompress 间无分隔符（原版缺陷照钉）
	public function test_saveQuick_url_encode_table() {
		var cases:Array<{name:String, desc:String, encName:String, encDesc:String, why:String}> = [
			{
				name: "abcXYZ019-_.!~*'()", desc: "d",
				encName: "abcXYZ019-_.!~*'()", encDesc: "d",
				why: "picName 保留字符集整表原样（:359）"
			},
			{
				name: " %+/?&#=+农", desc: "x",
				encName: "%20%25%2B%2F%3F%26%23%3D%2B%E5%86%9C", encDesc: "x",
				why: "picName 转义集：空格 %20（非 +）、符号与 CJK 百分号三联大写"
			},
			{
				name: "n", desc: "a!~*'() b农&%",
				encName: "n", encDesc: "a!~*'()%20b%E5%86%9C%26%25",
				why: "picDesc 侧同族覆盖（:360）"
			}
		];
		for (c in cases) {
			var req = driveSaveQuick(c.name, c.desc);
			// :361 参数序列逐字（基址直拼无分隔符、refer=qqpasturesnap 牧场
			// 特有段、.jpg 插在编码名后）
			var expected = PINNED_URL
				+ "needcompress=0&feeds=1&charset=utf-8&output_charset=utf-8&albumid=&refer=qqpasturesnap&picname="
				+ c.encName + ".jpg&desc=" + c.encDesc;
			Assert.equals(expected, req.uri,
				c.why + "——全 URL 逐字（ToolCommand.as:361）：现状 StringTools.urlEncode 把 !~*'() 编成 %21%7E%2A%27%28%29 即此处红");
			Assert.equals(URLRequestMethod.POST, req.method, c.why + "——POST（:362）");
			Assert.equals("application/octet-stream", req.contentType, c.why + "——contentType（:363）");
		}
	}

	// ToolCommand.as:347-351：saveQuickShootUrl 空串/null 挡板——走
	// error 链不发请求（本行与编码无关，钉上传链入口形状；error 应答面
	// 属 __onSaveQuickShootErrorHandler 链，issue 边界外不展开）
	public function test_saveQuick_empty_url_guard_no_request() {
		var saved = LocalData.saveQuickShootUrl;
		LocalData.saveQuickShootUrl = "";
		var tc = cast(Type.createEmptyInstance(ToolCommand), ToolCommand);
		var fw = cast(Type.createEmptyInstance(FakeQSWin), FakeQSWin);
		fw.fName = "n";
		fw.fDesc = "d";
		tc._quickShootWindow = fw;
		tc.bmpd = new BitmapData(8, 8, false, 0x336699);
		tc.timeoutId = 999999999.0;
		tc._SaveQuick();
		LocalData.saveQuickShootUrl = saved;
		Assert.isTrue(tc._saveUld == null, "空 url 挡板早退（ToolCommand.as:347-350）——error 链尾 _saveUld 置 null（:374）");
	}
}

// picName/picDesc getter 供值替身（QuickShootWindow 签名 stub 的 getter
// 与 setStatus 抛 not implemented；QuickShootControllerTest 的 FakeWin
// 同款手法）。setStatus 覆写为空转——空 url 挡板的 error 链尾会调它
//（ToolCommand.as:400-402），本文件不消费状态面
private class FakeQSWin extends QuickShootWindow {
	public var fName:String;
	public var fDesc:String;

	override private function get_picName():String {
		return fName;
	}

	override private function get_picDesc():String {
		return fDesc;
	}

	override public function setStatus(param1:Int):Void {}
}
