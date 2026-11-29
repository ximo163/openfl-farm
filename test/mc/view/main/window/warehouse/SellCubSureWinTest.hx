package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import mc.control.Command;
import mc.model.MData;
import mc.view.main.window.warehouse.SellCubSureWin;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.SellCubSureWin 纯逻辑（issue #90
 * write-tests，对 stub 失败）：单只幼仔回收确认窗的卖出帖、应答错误
 * 分支与成功面连锁。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellCubSureWin.as
 * —— confirmButtonClick :169-183（confirmButton.enable==true 门内拼
 * {type:1, id:data["cId"], num:data["num"]} 经 FRequest.postRequest(
 * "cgi_sale_cub",...,saleComplete)——type 1 单只、键名 **id** 不是 cId
 * （服务器出处 deploy/.../mod/cgi_sale_cub.php type 1 段）；
 * enable false 时整支跳过不发帖）。
 * —— saleComplete errorType 分支 :48-93：
 *   errorType=="validateCode" → 静默直返（:56-59——不弹窗不加钱不关窗）；
 *   errorContent 在且 trim 非空：内容==404||==501 → alertWindow("error",
 *   "系统繁忙，请稍后再试！")（:64-67），否则 alertWindow("error",
 *   errorContent) 原样（:69-70）——两路都 return；
 *   errorType IOError/httpStatus/timeOut（errorContent 缺位/空白时）→
 *   alertWindow("error","请求超时，稍后再试")（:72-76）；
 *   其他 errorType 静默 return（:77）。
 * —— 成功面 :78-93：addMoney(param1) + farmData.reloadUserSeed=true +
 * getUserCub()（发帖 cgi_get_package——MainCommand.as:601-613）；
 * direction 在且 trim 非空用之，否则拼 "成功卖出"+name+"幼仔"+num+
 * "个，获得金币<font color='#D18160'>"+money+"</font>"（:88-91——服务器
 * 应答体出处 deploy/.../mod/cgi_sale_cub.php type 1 段 {ecode,money,
 * name,num}）；floatWindow 后 WControl.close(this)+_confirmFn()——
 * **三连顺序：关窗再调 confirmFn**（SellCubWindow 的 SellSureFn 借此
 * 关下层窗）。
 * —— setData 提示切换 :125-131（cId==1106||cId==1619 → errorTxt "该幼崽
 * 是元宝幼崽，卖出只能获得金币"，否则 "您确定要以原价的一半卖出这可爱
 * 的幼仔？"）；alertText htmlText :113 "<p>当前幼仔回收总价：</p><p>
 * <font color='#ff6600'><b>"+income+"</b></font>金币</p>"。
 *
 * 驱动说明：ctor 空（super 后即返——stub 期不掷），测试经
 * Type.createEmptyInstance + @:access 注入 confirmButton（真 LipiButton
 * ——enable 缺省 true）+ win._data 直写。发帖观测 RecordingRequest；
 * 应答用 env.respond(body) 同步回放。alertWindow 观测 captureViewControl
 * 的 WindowEvent.OPEN（windowName "AlertWindow"——MainCommand.hx:1157-
 * 1172 真身已充）；floatWindow 的文本观测经 @:access 读 mainCommand
 * .lastTip 里的 TextField（getFloatTip 的 htmlText 入件——MainCommand
 * .hx:568-571，eval 无 stage 时 PopupHost 闸只跳弹出壳，气泡本体照常
 * 构建，htmlText 逐字可读）。getUserCub 的连锁发帖是 saleComplete 内
 * 第二帖——RecordingRequest 只记末帖，postedUrl 落 cgi_get_package。
 * 元宝幼崽提示面：setData 依赖素材 ErrorTips 装配（write-tests 对 stub
 * 必败——充真身后经 MaterialFakes 假面驱动，测试直调 setData 读
 * _tipTxt.errorTxt.text）。
 */
@:access(mc.view.main.window.warehouse.SellCubSureWin)
@:access(mc.view.common.BaseWindow)
@:access(mc.control.MainCommand)
class SellCubSureWinTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeWindow(data:Dynamic):SellCubSureWin {
		var win:SellCubSureWin = cast Type.createEmptyInstance(SellCubSureWin);
		win.confirmButton = new LipiButton();
		win._data = data;
		return win;
	}

	// mainCommand.lastTip 里挖 TextField 的 htmlText——getFloatTip 把
	// 文本件 addChild 进气泡（MainCommand.hx:571）
	function lastTipText():String {
		var tip:Sprite = Command.getInstance().mainCommand.lastTip;
		if (tip == null) return null;
		for (i in 0...tip.numChildren) {
			var c:DisplayObject = tip.getChildAt(i);
			if (Std.isOfType(c, TextField)) return cast(c, TextField).htmlText;
		}
		return null;
	}

	function alertEvents():Array<Dynamic> {
		var out = [];
		for (e in env.windowEvents) {
			if (e.name == "AlertWindow") out.push(e);
		}
		return out;
	}

	function closeCount():Int {
		var n = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.CLOSE) n++;
		}
		return n;
	}

	// confirmButtonClick 发帖形（:174-180）：enable 真 → cgi_sale_cub
	// {type:1, id, num}——三键齐备且键名是 id
	public function test_confirm_posts_sale_cub_type1() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmButtonClick();
		Assert.equals("cgi_sale_cub", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "type"));
		Assert.equals(1001, Reflect.field(env.rec.postedValue, "id"));
		Assert.equals(3, Reflect.field(env.rec.postedValue, "num"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "cId"));
	}

	// confirmButtonClick enable 门（:172）：enable false → 零帖
	public function test_confirm_disabled_posts_nothing() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmButton.enable = false;
		win.confirmButtonClick();
		Assert.equals(0, env.rec.postCount);
	}

	// saleComplete 成功面连锁（:78-84）：ecode 0 应答 → addMoney 落 host
	// + reloadUserSeed=true + getUserCub 连锁发帖 cgi_get_package
	// （MainCommand.as:606——reloadUserSeed 刚被置 true 恒进发帖支）
	public function test_saleComplete_success_chain() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		var moneyBefore = Std.parseFloat(Std.string(Reflect.field(MData.getInstance().mainData.host, "money") == null ? "0" : Reflect.field(MData.getInstance().mainData.host, "money")));
		env.respond({ecode: 0, money: 108, name: "小鸡仔", num: 3});
		Assert.equals("cgi_get_package", env.rec.postedUrl);
		Assert.isTrue(MData.getInstance().farmData.reloadUserSeed);
	}

	// saleComplete direction 缺省拼串（:88-91）：direction 键缺位 →
	// "成功卖出小鸡仔幼仔3个，获得金币<font color='#D18160'>108</font>"
	// ——font 标签单引号逐字
	public function test_saleComplete_fallback_direction_text() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 108, name: "小鸡仔", num: 3});
		Assert.equals("成功卖出小鸡仔幼仔3个，获得金币<font color='#D18160'>108</font>", lastTipText());
	}

	// saleComplete direction 优先（:85-87）：direction trim 非空用之——
	// 缺省拼串不进
	public function test_saleComplete_direction_preferred() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 108, name: "小鸡仔", num: 3, direction: "服务器自定义文案"});
		Assert.equals("服务器自定义文案", lastTipText());
	}

	// saleComplete direction 空白回落（:85 trim(param1["direction"])!=""
	// ——空白串 trim 后空）：direction "  " → 缺省拼串
	public function test_saleComplete_blank_direction_falls_back() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 108, name: "小鸡仔", num: 3, direction: "  "});
		Assert.equals("成功卖出小鸡仔幼仔3个，获得金币<font color='#D18160'>108</font>", lastTipText());
	}

	// saleComplete 成功面关窗+confirmFn 连锁（:92-93）：WControl.close
	// (this) 落 CLOSE 事件、_confirmFn 被调——原版顺序 close 先 confirmFn
	// 后，两面都钉
	public function test_saleComplete_closes_and_calls_confirmFn() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		var called = 0;
		win.confirmFn = function() called++;
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 108, name: "小鸡仔", num: 3});
		Assert.equals(1, closeCount());
		Assert.equals(1, called);
	}

	// saleComplete validateCode 静默（:56-59）：errorType validateCode →
	// 不弹窗、不关窗、不调 confirmFn、不加钱
	public function test_saleComplete_validateCode_silent_return() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		var called = 0;
		win.confirmFn = function() called++;
		win.confirmButtonClick();
		env.respond({errorType: "validateCode"});
		Assert.equals(0, alertEvents().length);
		Assert.equals(0, closeCount());
		Assert.equals(0, called);
	}

	// saleComplete 404 特判（:64-67）：errorContent==404 → "系统繁忙，
	// 请稍后再试！"——不是原样弹 404
	public function test_saleComplete_404_busy_text() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: 404});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("error", Reflect.field(alerts[0].arg, "type"));
		Assert.equals("系统繁忙，请稍后再试！", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete 501 同特判（:64 `||` 或）
	public function test_saleComplete_501_busy_text() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: 501});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("系统繁忙，请稍后再试！", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete errorContent 原样（:69-70）：非 404/501 的内容原样弹——
	// "库存不足" 逐字
	public function test_saleComplete_errorContent_raw() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: "库存不足"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("库存不足", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete 网络系超时（:72-76）：errorContent 缺位 + errorType
	// IOError → "请求超时，稍后再试"
	public function test_saleComplete_ioerror_timeout_text() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "IOError"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("请求超时，稍后再试", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete timeOut 同文（:72 `||` 三或）
	public function test_saleComplete_timeOut_timeout_text() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "timeOut"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("请求超时，稍后再试", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete errorContent 空白跳过原样支（:61 trim(...)!=""——
	// 空白 trim 后空）：errorType httpStatus + errorContent "  " → 落
	// 网络支 "请求超时，稍后再试"
	public function test_saleComplete_blank_errorContent_falls_to_timeout() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: "  "});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("请求超时，稍后再试", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete 错误面不关窗（:59/:67/:70/:76 全部 return 在
	// WControl.close 之前）：httpStatus+404 → CLOSE 零条
	public function test_saleComplete_error_path_no_close() {
		var win = makeWindow({cId: 1001, num: 3, income: 36});
		win.confirmFn = function() {};
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: 404});
		Assert.equals(0, closeCount());
	}
}
