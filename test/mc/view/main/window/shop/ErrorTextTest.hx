package mc.view.main.window.shop;

import mc.view.main.window.shop.ErrorText;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.shop.ErrorText 纯逻辑（issue #89 write-tests，对
 * stub 失败）：店铺错误提示条的文本显隐与背景尺寸/显隐。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ErrorText.as
 * —— text setter :56-70（param1==""→visible=false，否则 true；
 * errorTxt.htmlText=param1；bg.width=errorTxt.width+30、
 * bg.height=errorTxt.height+10）、getter :72-75（返回 errorTxt.text）；
 * showBackGround setter :41-54（逐子件把第 0 个 visible 置 param1）；
 * ctor :30-37（param1=false 时第 0 子件 invisible）。
 *
 * 驱动说明：MaterialFakes + test/ErrorTips.hx 假面（bg 第 0 子件、
 * errorTxt 第 1 子件）；本类静态锚强制 ErrorTips 进 eval 编译表。
 */
@:access(mc.view.main.window.shop.ErrorText)
class ErrorTextTest {
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	public function new() {}

	function setup() {
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
	}

	function parts(e:ErrorText):{bg:Sprite, txt:TextField} {
		return {
			bg: cast shim.As3.childOf(e._error, "bg"),
			txt: cast shim.As3.childOf(e._error, "errorTxt")
		};
	}

	// text 非空（:56-70）：visible=true、getter 读回、bg 比文本框大 30x10
	public function test_text_nonempty_shows_and_sizes_background() {
		var e = new ErrorText();
		var p = parts(e);
		e.text = "您的金币不足";
		Assert.isTrue(e.visible);
		Assert.equals("您的金币不足", e.text);
		Assert.floatEquals(p.txt.width + 30, p.bg.width);
		Assert.floatEquals(p.txt.height + 10, p.bg.height);
	}

	// text 空串（:57-62）：visible=false；htmlText 仍按原样写空串
	public function test_text_empty_hides() {
		var e = new ErrorText();
		e.text = "先置非空";
		e.text = "";
		Assert.isFalse(e.visible);
		Assert.equals("", e.text);
	}

	// showBackGround（:41-54）：只翻转第 0 子件 visible；errorTxt 不受影响
	public function test_showBackGround_toggles_only_first_child() {
		var e = new ErrorText();
		var p = parts(e);
		p.bg.visible = true;
		e.showBackGround = false;
		Assert.isFalse(p.bg.visible);
		Assert.isTrue(p.txt.visible);
		e.showBackGround = true;
		Assert.isTrue(p.bg.visible);
	}

	// ctor param1=false + showBackGround 恢复（:30-54）：初始 bg 隐藏，
	// setter true 恢复——同一路径同时钉 ctor 子件序和 setter 目标
	public function test_ctor_hide_background_then_showBackGround_restores() {
		var e = new ErrorText(false);
		var p = parts(e);
		Assert.isFalse(p.bg.visible);
		e.showBackGround = true;
		Assert.isTrue(p.bg.visible);
	}
}
