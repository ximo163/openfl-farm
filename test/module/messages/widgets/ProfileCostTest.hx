package module.messages.widgets;

import openfl.text.StyleSheet;
import utest.Assert;

/**
 * module.messages.widgets.ProfileCost 样式文字 × openfl CSSParser 契约
 * （issue #473 write-tests，对样式常量 stub 失败）。
 *
 * 为什么有这组测试（issue #473 真机闪退链）：点头像或左侧消息图标开
 * 「个人信息」窗 → MessageView.init → new ProfileCost → addText 把
 * "a:link{} a:hover{text-decoration:underline;}" 交给 StyleSheet.parseCSS
 * （原文逐字：legacy/decompiled/main3_v_221/scripts/module/messages/
 * widgets/ProfileCost.as:141）。其中 a:link{} 是空规则：openfl 9.5.2 的
 * CSSParser.getMatches 零匹配返回 null（openfl/text/_internal/
 * CSSParser.hx:616），parseRules 不判空直接读 arr.length（:54）空引用，
 * android 上进程退出（模拟器 run 52516653706 两次点击同栈）。Flash 的
 * parseCSS 接受空规则，原版没事。eval 上同抛未捕获异常、形态 String
 * "Null Access"（本仓探针实测）——与 android「抛未捕获异常」一致，
 * 引擎钉板用例按 issue 落笔。
 *
 * 契约（issue #473 测试节三条）：
 * 1. ProfileCost.LINK_STYLE_CSS（issue 让 implement 提取的样式常量、值
 *    去掉空规则）能被 parseCSS 正常解析，且 a:hover 的 textDecoration
 *    是 underline——修复前 stub 常量仍持原文（含 a:link{}），本用例在
 *    parseCSS 一行即抛、红。
 * 2. 引擎钉板：带空规则的原文必抛——openfl 将来修好 CSSParser 时这条
 *    会绿转红（raises 落空），提醒可以恢复 ProfileCost.as 原文。
 * 3. RedUpWindow.hx:648 / ShopView.hx:398 两段样式文字（规则都有内容，
 *    issue 判定不受本缺陷影响）正常解析。#240 的 As3SetStyleSheetTest
 *    已经 TextField 通道钉过同文文字，这里按 issue 点名直接钉 parseCSS 面。
 *
 * 期望值出处：
 * - ProfileCost 原文：legacy/decompiled/main3_v_221/scripts/module/
 *   messages/widgets/ProfileCost.as:141（修复前 addText 内逐字同文）。
 * - RedUpWindow / ShopView 文字：legacy/decompiled/main3_v_221/scripts/
 *   common/view/window/RedUpWindow.as:600、legacy/decompiled/shop_v_7/
 *   scripts/module/shop/ShopView.as:426（src 侧 RedUpWindow.hx:648、
 *   ShopView.hx:398 逐字同文）。
 * - a:hover 以 textDecoration 字段落位：openfl/text/StyleSheet.hx:173
 *   （text-decoration → 对象字段 textDecoration）。
 * - 常量名 LINK_STYLE_CSS、去空规则、三条契约的形态：// issue #473。
 *
 * 现状红绿：用例 1 对 stub 红；用例 2/3 是引擎钉板与不受影响面，修复
 * 前后都绿。真机点头像/左侧消息图标不退出归模拟器自动测试（issue
 * 验收：合并后确认、不阻塞合并）。
 */
class ProfileCostTest {
	public function new() {}

	// 1. 样式常量（implement 去空规则后）parseCSS 可解析、a:hover 下划线
	public function testLinkStyleCssParsesWithHoverUnderline() {
		// issue #473：常量值 = "a:hover{text-decoration:underline;}"
		var sheet:StyleSheet = new StyleSheet();
		// 修复前 stub 常量仍含空规则 a:link{}，这一行抛空引用即红
		sheet.parseCSS(ProfileCost.LINK_STYLE_CSS);
		var hover:Dynamic = sheet.getStyle("a:hover");
		Assert.notNull(hover, "a:hover 规则已注册");
		Assert.equals("underline", Reflect.field(hover, "textDecoration"), "a:hover 的 text-decoration 是 underline");
	}

	// 2. 引擎钉板：带空规则的原文在 openfl 9.5.2 的 CSSParser 上必抛
	// （openfl 修好时本用例绿转红，提醒恢复原文——见类头）
	public function testEngineThrowsOnEmptyRuleCss() {
		Assert.raises(function() {
			var sheet:StyleSheet = new StyleSheet();
			sheet.parseCSS(ORIGINAL_PROFILECOST_CSS);
		});
	}

	// 3. 另两处 parseCSS 调用点的样式文字照常解析（规则都有内容，不受影响）
	public function testRedUpAndShopStyleTextsStillParse() {
		// [文字, 行说明]；两处逐字同文
		var rows:Array<Array<Dynamic>> = [
			[
				"a:link {color:#FF0000;font-family:\"Arial Black\";} a:hover{text-decoration:underline;color:#FF0000;}",
				"RedUpWindow.hx:648（RedUpWindow.as:600）"
			],
			[
				"a:link {color:#FF0000;font-family:\"Arial Black\";} a:hover{text-decoration:underline;color:#FF0000;}",
				"ShopView.hx:398（ShopView.as:426）"
			]
		];
		for (row in rows) {
			var sheet:StyleSheet = new StyleSheet();
			sheet.parseCSS(row[0]); // 抛即红
			Assert.notNull(sheet.getStyle("a:link"), row[1] + "：a:link 规则已注册");
			var hover:Dynamic = sheet.getStyle("a:hover");
			Assert.notNull(hover, row[1] + "：a:hover 规则已注册");
			Assert.equals("underline", Reflect.field(hover, "textDecoration"), row[1] + "：a:hover 的 text-decoration 是 underline");
		}
	}

	// ProfileCost.as:141 逐字原文（含空规则 a:link{}）——引擎钉板专用；
	// 修复后 LINK_STYLE_CSS 不再持此串，钉板自带拷贝才能长绿
	// issue #473
	static final ORIGINAL_PROFILECOST_CSS:String = "a:link{} a:hover{text-decoration:underline;}";
}
