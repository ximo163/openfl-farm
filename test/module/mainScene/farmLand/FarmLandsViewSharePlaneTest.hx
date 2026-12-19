package module.mainScene.farmLand;

import common.Consts;
import support.QQOutletCapture;
import utest.Assert;

/**
 * FarmLandsView.askSharePlane 的飞机施肥分享串拼装（issue #264 write-tests，
 * 对现状实现失败——现状用 StringTools.urlEncode，会把保留字符 `~` 编成 %7E）。
 *
 * 期望值出处：legacy/decompiled/main3_v_221/scripts/module/mainScene/farmLand/
 * FarmLandsView.as:841-863（askSharePlane 全段）：
 * - :856-862 确认窗参数（title/width/height/customIcon/text/confirmFn）；
 * - :846 mod=cgi_qzshare_onekey 起手，:847-852 六段拼接（url/desc/summary/
 *   title/site/pics），mod= 与 url= 之间**无 ?/& 分隔符**（原版缺陷，逐字照钉，
 *   spec/modules/pasture-wild-adventure.json:454 同款六参拼接 note 互证）；
 * - :847-852 六段全部经 AS3 全局 encodeURIComponent——保留字符集
 *   A-Za-z0-9-_.!~*'() 原样（含 !~*'()），其余按 UTF-8 字节百分号三联
 *   **大写**（AS3 语言参考 encodeURIComponent 条；As3.hx:717-726 shim 头注
 *   与 #246 QuickShootControllerTest postScreen 的上大写期望同口径。issue
 *   正文「百分号小写」与 shim 既有口径及 AS3 语义矛盾，按 shim/原文为准，
 *   矛盾在 PR 说明登记）。
 *
 * 判别字符：summary 原文含 `~`（"感觉爽翻~你也快来体验呐！"，
 * FarmLandsView.as:849）——AS3 encodeURIComponent 下 `~` 原样保留，
 * StringTools.urlEncode 会编成 %7E（As3.hx:717-718 头注的差异表），
 * 整串相等断言在修复前必红、修复后必绿。
 *
 * 百分号三联的期望字面量由独立 oracle 生成（python3 urllib.parse.quote
 * （safe="-_.!~*'()"）逐段编码 FarmLandsView.as:849-852 的原文字面量），
 * 不引用 shim 实现，避免与被测实现互为循环证据。
 *
 * 观测缝：askSharePlane → m_controller.openWindow（录音控制器截获
 * confirmFn）→ confirmFn → QzoneJSAPI.openWindow——经 QQOutletCapture
 * （test/support/）注册期持久换装捕获入参串（eval 的类首次使用即整类
 * JIT 编译固化静态引用，用例内临时换装/复原不可靠——实证见
 * QQOutletCapture.hx 类头）。openWindow 真身在 QQOutlets.available=false
 * 下不发送且无观测面（QzoneJSAPI.hx:290-299），换装语义透明。
 *
 * unverified（不在单测）：确认窗的真实弹出与按钮接线（显示链归 web-smoke/
 * 场景对拍）；confirm 之后 Qzone 宿主分享窗的真实打开（no-qzone-jsapi
 * deviations 族，独立部署不发送）。
 */
@:access(module.mainScene.farmLand.FarmLandsView)
class FarmLandsViewSharePlaneTest {
	public function new() {}

	// 录音控制器：openWindow 不写总线、只记 (name, args)——confirmFn 是
	// 验收面，真实的 WindowControl 弹窗链由 WindowControlTest 钉过
	function makeWorld():RecordingShareController {
		var controller = new RecordingShareController(null);
		var view = new FarmLandsView(controller);
		controller.viewHold = view; // 防 GC（弱听者先例同款，与断言无涉）
		return controller;
	}

	// FarmLandsView.as:856-862：askSharePlane 开确认窗的六键参数逐字——
	// 本用例与编码无关（修复前后都应绿），钉的是分享串的触发入口形状
	public function test_askSharePlane_confirm_window_arguments() {
		var controller = makeWorld();
		var view:FarmLandsView = cast controller.viewHold;
		view.askSharePlane();
		Assert.equals(1, controller.openWindowCalls.length, "askSharePlane 恰开一窗（FarmLandsView.as:855）");
		var call = controller.openWindowCalls[0];
		Assert.equals(Consts.WINDOW_NAME_CONFIRM, call.name); // :855
		Assert.equals("分享喜悦？", Reflect.field(call.args, "title")); // :857
		Assert.equals(320, Reflect.field(call.args, "width")); // :858
		Assert.equals(310, Reflect.field(call.args, "height")); // :859
		Assert.equals("PlaneConfirmIcon", Reflect.field(call.args, "customIcon")); // :860
		// :861（text——<BR/> 大写逐字）
		Assert.equals("我已经使用了飞机施肥，一键全熟！<BR/>一下子成熟的感觉好极了！", Reflect.field(call.args, "text"));
		Assert.isTrue(Reflect.isFunction(Reflect.field(call.args, "confirmFn")), "confirmFn 闭包在场（:862）");
	}

	// FarmLandsView.as:846-853：confirmFn 的分享串六段拼装——全串逐字相等。
	// url/desc 两键 encodeURIComponent("") 恒空（:847-848）；summary 含 `~`
	// 是 AS3 保留字符原样（:849）；title/site 纯 CJK 百分号三联大写
	// （:850-851）；pics 的 `/` 两实现同编 %2F（:852）。mod= 与 url= 之间
	// 无分隔符是原版缺陷照钉（:846-847）
	public function test_planeShare_string_encodeURIComponent_full_assembly() {
		var controller = makeWorld();
		var view:FarmLandsView = cast controller.viewHold;
		view.askSharePlane();
		var confirmFn:Void->Void = Reflect.field(controller.openWindowCalls[0].args, "confirmFn");
		// mark 增量读槽（QQOutletCapture 注册期持久换装，见类头）
		var mark = QQOutletCapture.markOpenWindow();
		confirmFn();
		var captured = QQOutletCapture.sinceOpenWindow(mark);
		Assert.equals(1, captured.length, "confirmFn 恰调 openWindow 一次（FarmLandsView.as:853）");
		// 期望串逐段（python urllib.parse.quote 独立 oracle 生成，出处
		// FarmLandsView.as 行号随行注）：
		//   :846 "mod=cgi_qzshare_onekey" + :847 "url=" + encodeURIComponent("")
		var expected = "mod=cgi_qzshare_onekeyurl=" // :846-847（mod 与 url 间无分隔符，原版缺陷照钉）
			+ "&desc=" // :848
			// :849 summary——`~` 原样保留是 encodeURIComponent 判别位
			+ "&summary=%E6%88%91%E5%B7%B2%E7%BB%8F%E4%BD%BF%E7%94%A8%E4%BA%86%E9%A3%9E%E6%9C%BA%E6%96%BD%E8%82%A5%EF%BC%8C%E7%9C%9F%E7%9A%84%E4%B8%80%E4%B8%8B%E5%AD%90%E5%85%A8%E7%86%9F%E4%BA%86%EF%BC%81%E6%84%9F%E8%A7%89%E7%88%BD%E7%BF%BB~%E4%BD%A0%E4%B9%9F%E5%BF%AB%E6%9D%A5%E4%BD%93%E9%AA%8C%E5%91%90%EF%BC%81"
			+ "&title=%E9%A3%9E%E6%9C%BA%E6%96%BD%E8%82%A5%EF%BC%8C%E4%B8%80%E9%94%AE%E5%85%A8%E7%86%9F%EF%BC%81" // :850
			+ "&site=QQ%E5%86%9C%E5%9C%BA" // :851
			+ "&pics=module%2Fui%2Ficons%2Fplaneshare.jpg"; // :852
		Assert.equals(expected, captured[0],
			"六段全串逐字（:846-852）——`~` 必须原样：现状 StringTools.urlEncode 出 %7E 即此处红");
	}
}

// 录音控制器：openFloat/openWindow 都不写总线（FarmLandsViewHarvestFloatTest
// 的 RecordingFarmLandController 同款手法）
private class RecordingShareController extends FarmLandController {
	public var openWindowCalls:Array<{name:String, args:Dynamic}> = [];
	public var viewHold:Dynamic = null;

	override public function openWindow(param1:String, param2:Dynamic):Void {
		openWindowCalls.push({name: param1, args: param2});
	}
}
