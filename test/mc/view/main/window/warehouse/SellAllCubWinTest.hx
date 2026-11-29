package mc.view.main.window.warehouse;

import com.minutes.ui.control.LipiButton;
import mc.control.Command;
import mc.model.MData;
import mc.view.main.window.warehouse.SellAllCubWin;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.SellAllCubWin 纯逻辑（issue #90
 * write-tests，对 stub 失败）：全部幼仔回收确认窗的卖出帖、应答错误
 * 分支与成功面连锁——**与 SellCubSureWin 的三处原版差异是本测试的
 * 核心钉点**。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/SellAllCubWin.as
 * —— confirmButtonClick :148-158（confirmButton.enable==true 门内拼
 * **{type:0}**——只有 type 一键，无 id/num（服务器出处 deploy/.../mod/
 * cgi_sale_cub.php type 0 段：全量卖出，响应 {ecode,money} 无 name/
 * num）；enable false 跳过）。
 * —— saleComplete errorType 分支 :45-77：与 SellCubSureWin 同型但
 * **无 404/501 特判**（:60-63 errorContent trim 非空即原样弹——404
 * 也原样 "404" 或数字原样进 text；这是两窗的原版差异，勿拉齐）。
 * —— 成功面 :78-84：addMoney+reloadUserSeed=true+getUserCub() 连锁同
 * 型；direction 缺省拼 "**成功卖出所有幼仔**，获得金币<font color=
 * '#D18160'>"+money+"</font>"（:81-83——无 name/num 段）；
 * floatWindow 后 WControl.close(this)——**不调 _confirmFn**（:83-84
 * 末段只有 close——SellCubSureWin 有 _confirmFn() 调用，本类没有，
 * 第二处原版差异；_confirmFn 字段与存取器照在但 saleComplete 不消费）。
 *
 * 驱动说明：同 SellCubSureWinTest——Type.createEmptyInstance + @:access
 * 注入 confirmButton + win._data 直写；respond 回放应答；AlertWindow
 * 观测 captureViewControl；floatWindow 文本挖 mainCommand.lastTip 的
 * TextField；confirmFn 计数闭包验证「不调」。
 */
@:access(mc.view.main.window.warehouse.SellAllCubWin)
@:access(mc.view.common.BaseWindow)
@:access(mc.control.MainCommand)
class SellAllCubWinTest {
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

	function makeWindow(data:Dynamic):SellAllCubWin {
		var win:SellAllCubWin = cast Type.createEmptyInstance(SellAllCubWin);
		win.confirmButton = new LipiButton();
		win._data = data;
		return win;
	}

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

	// confirmButtonClick 发帖形（:152-156）：enable 真 → cgi_sale_cub
	// **只有 {type:0} 一键**——id/num 都不在（与 SellCubSureWin 三键
	// 相对；服务器 type 0 段全量卖出不需 id）
	public function test_confirm_posts_sale_cub_type0_only() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		Assert.equals("cgi_sale_cub", env.rec.postedUrl);
		Assert.equals(0, Reflect.field(env.rec.postedValue, "type"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "id"));
		Assert.isFalse(Reflect.hasField(env.rec.postedValue, "num"));
	}

	// confirmButtonClick enable 门（:150）：enable false → 零帖
	public function test_confirm_disabled_posts_nothing() {
		var win = makeWindow({income: 500});
		win.confirmButton.enable = false;
		win.confirmButtonClick();
		Assert.equals(0, env.rec.postCount);
	}

	// saleComplete 成功面连锁（:71-77）：ecode 0 → reloadUserSeed=true +
	// getUserCub 连锁发帖 cgi_get_package
	public function test_saleComplete_success_chain() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 500});
		Assert.equals("cgi_get_package", env.rec.postedUrl);
		Assert.isTrue(MData.getInstance().farmData.reloadUserSeed);
	}

	// saleComplete direction 缺省拼串（:81-83）："成功卖出所有幼仔，
	// 获得金币<font color='#D18160'>500</font>"——无 name/num 段
	public function test_saleComplete_fallback_direction_text() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 500});
		Assert.equals("成功卖出所有幼仔，获得金币<font color='#D18160'>500</font>", lastTipText());
	}

	// saleComplete direction 优先（:78-80）：trim 非空用之
	public function test_saleComplete_direction_preferred() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 500, direction: "服务器自定义文案"});
		Assert.equals("服务器自定义文案", lastTipText());
	}

	// saleComplete 成功面**不调 confirmFn**（:83-84 末段只有
	// WControl.close——与 SellCubSureWin 的原版差异）：confirmFn 计数
	// 恒 0、CLOSE 一条
	public function test_saleComplete_does_not_call_confirmFn() {
		var win = makeWindow({income: 500});
		var called = 0;
		win.confirmFn = function() called++;
		win.confirmButtonClick();
		env.respond({ecode: 0, money: 500});
		Assert.equals(1, closeCount());
		Assert.equals(0, called);
	}

	// saleComplete validateCode 静默（:53-56）：不弹窗不关窗
	public function test_saleComplete_validateCode_silent_return() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({errorType: "validateCode"});
		Assert.equals(0, alertEvents().length);
		Assert.equals(0, closeCount());
	}

	// saleComplete 404 **原样弹**（:60-63——无 404/501 特判，与
	// SellCubSureWin 的原版差异）：errorContent 404 不进 "系统繁忙"
	// 支——alertWindow 的 text 是 404 本体（数字经 alertWindow 的
	// String 形参隐式化——原文类型 Object 直传，断言按原样非 "系统繁忙"）
	public function test_saleComplete_404_not_busy_text() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: "404"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.notEquals("系统繁忙，请稍后再试！", Reflect.field(alerts[0].arg, "text"));
		Assert.equals("404", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete errorContent 原样（:62）：任意内容逐字弹
	public function test_saleComplete_errorContent_raw() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({errorType: "httpStatus", errorContent: "幼仔数量不足"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("幼仔数量不足", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete 网络系超时（:65-69）：IOError → "请求超时，稍后再试"
	public function test_saleComplete_ioerror_timeout_text() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({errorType: "IOError"});
		var alerts = alertEvents();
		Assert.equals(1, alerts.length);
		Assert.equals("请求超时，稍后再试", Reflect.field(alerts[0].arg, "text"));
	}

	// saleComplete 错误面不关窗（各 return 在 close 前）
	public function test_saleComplete_error_path_no_close() {
		var win = makeWindow({income: 500});
		win.confirmButtonClick();
		env.respond({errorType: "IOError"});
		Assert.equals(0, closeCount());
	}
}
