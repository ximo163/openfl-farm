package shim;

import openfl.text.StyleSheet;
import openfl.text.TextFormat;
import openfl.text.TextField;
import utest.Assert;

/**
 * As3.setStyleSheet（issue #240 write-tests，对 stub 失败）：挂样式表
 * 通道——「先文字后挂表」时 a:link 生效。
 *
 * 为什么需要这个通道（issue #240 根因，读 openfl 9.5.2 源码核实）：
 * haxelib openfl/text/TextField.hx:3092-3114 的 set_styleSheet 在
 * __isHTML 时先调 set_htmlText(__htmlText) 重解析、后
 * `return __styleSheet = value` 赋值——重解析消费的还是旧样式表（首挂
 * 为 null），挂表前已写入的 htmlText 里的 a:link 永不生效（HTMLParser
 * 本身支持 a:link：openfl/text/_internal/HTMLParser.hx:167-172）。Flash
 * 挂上样式表后立即对现有 htmlText 重新应用（PC 原版商店窗右上「交流
 * 论坛」红色）。缺陷全目标平台共有（html5 同样不红）。
 *
 * 契约（issue #240 修复方向 1）：先赋值 tf.styleSheet = sheet，再在 tf
 * 已是 HTML 文本时回写一次 tf.htmlText = tf.htmlText。调用点两处
 * （ShopView.hx:399、RedUpWindow.hx:589，调用处标 // PORT-NOTE:）；全仓
 * 普查其余四处先挂表后写文字（com/qzone/qfa/debug/SimpleConsoleWindow
 * .hx:60、mc/.../shop/ShopTinWindow.hx:125、ShopToolWindow.hx:247、
 * module/messages/widgets/ProfileCost.hx:145）不经本通道、保持原样赋值。
 *
 * 期望值出处：
 * - html 文本与 CSS 逐字来自原版：shop_v_7 反编译 ShopView.as:414（text
 *   先写）、:426（parseCSS）、:427（挂表）；文案与 url 取配置
 *   legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:369
 *   `<shopLinkTip value="交流论坛" url="http://www.phpye.com"/>`。
 *   main3 反编译 RedUpWindow.as:593（textColor 先设）/:595（htmlText）/
 *   :600（parseCSS）/:601（挂表）；CSS 两调用点逐字同文。
 * - 通道断言（a:link 色 #FF0000 → TextFormat.color 0xFF0000、
 *   font-family "Arial Black" → TextFormat.font（StyleSheet
 *   __applyStyleObject 的 fontFamily 分支）、<a href> → TextFormat.url
 *   （HTMLParser））按 issue #240 验收条款「用 getTextFormat(begin, end)
 *   断言 0xFF0000」；「回写 htmlText 后三项在 eval 解释器（test.hxml
 *   --interp）下全部生效」为本仓 openfl 9.5.2 探针实测（不回写时
 *   ShopView 形态 color=0 黑、font="Times New Roman"，即真机深灰丢失的
 *   复现）。
 *
 * 现状红绿：两用例对 stub（throw not implemented）红。真机「交流论坛」
 * 红色显示与 font-family "Arial Black" 不在 DeviceFonts 别名表时汉字
 * 照常显示（不落方块）归 CI 画面比对（html5 上即可见）与真机验收，不
 * 进单测；a:hover 下划线 openfl HTMLParser 明示不支持（_internal/
 * HTMLParser.hx:168 TODO），不在本单修复面内、不设断言。
 */
class As3SetStyleSheetTest {
	public function new() {}

	// 两个受影响调用点的原版形态（先文字后挂表）：挂表后链接段
	// TextFormat 的色/字体/url 与可见文本全部到位
	public function testTextBeforeSheetAppliesLinkStyle() {
		// [htmlText(先写), 挂表前 textColor(null=不设，RedUpWindow.as:593
		//  先于 htmlText), 期望 color, 期望 font, 期望 url, 期望可见文本,
		//  行说明]
		var rows:Array<Array<Dynamic>> = [
			[
				"<a target=\"_blank\" href=\"event:http://www.phpye.com\">交流论坛</a>",
				null,
				0xFF0000,
				"Arial Black",
				"event:http://www.phpye.com",
				"交流论坛",
				"ShopView 形态（event: 链接，issue 现象本体：真机此段深灰）"
			],
			[
				"<a target=\"_blank\" href=\"tools.php?mod=vip\">农场700万金币等您拿，助您升级黑土地！</a>",
				0xFF0000,
				0xFF0000,
				"Arial Black",
				"tools.php?mod=vip",
				"农场700万金币等您拿，助您升级黑土地！",
				"RedUpWindow 形态（textColor 先设盖住颜色，font-family 是表生效的可观测面）"
			]
		];
		for (row in rows) {
			var tf:TextField = new TextField();
			if (row[1] != null) {
				tf.textColor = row[1]; // RedUpWindow.as:593：textColor 先于 htmlText
			}
			tf.htmlText = row[0]; // 先文字：ShopView.as:414 / RedUpWindow.as:595
			var sheet:StyleSheet = new StyleSheet();
			sheet.parseCSS(CSS); // ShopView.as:426 / RedUpWindow.as:600 逐字同文
			As3.setStyleSheet(tf, sheet); // 后挂表：替代 ShopView.hx:399 / RedUpWindow.hx:589 的直赋
			var fmt:TextFormat = tf.getTextFormat(0, tf.length);
			Assert.equals(row[2], fmt.color, row[6] + "：a:link 色生效");
			Assert.equals(row[3], fmt.font, row[6] + "：font-family 经表生效");
			Assert.equals(row[4], fmt.url, row[6] + "：href 经回写不丢（TextEvent.LINK 派发依赖）");
			Assert.equals(row[5], tf.text, row[6] + "：可见文本经回写不丢");
		}
	}

	// 对照组：先挂表后写文字——openfl 原生生效的顺序（普查面里
	// SimpleConsoleWindow/ShopTinWindow/ShopToolWindow/ProfileCost 四处
	// 不经本通道的同序）。辅助函数不得把这个顺序改坏。
	public function testSheetBeforeTextRemainsStyled() {
		var tf:TextField = new TextField();
		var sheet:StyleSheet = new StyleSheet();
		sheet.parseCSS(CSS);
		As3.setStyleSheet(tf, sheet); // 字段尚无文字，无回写面
		tf.htmlText = "<a target=\"_blank\" href=\"event:http://www.phpye.com\">交流论坛</a>";
		var fmt:TextFormat = tf.getTextFormat(0, tf.length);
		Assert.equals(0xFF0000, fmt.color, "先挂表后写文字：a:link 色照常生效");
		Assert.equals("Arial Black", fmt.font, "先挂表后写文字：font-family 照常生效");
	}

	// 两个受影响调用点逐字同文的 CSS（ShopView.as:426 / RedUpWindow.as:600）
	static final CSS:String = "a:link {color:#FF0000;font-family:\"Arial Black\";} a:hover{text-decoration:underline;color:#FF0000;}";
}
