package module;

import module.Main_EMBED_FONT_A;
import utest.Assert;

/**
 * module.Main_EMBED_FONT_A 字体度量补全的契约（issue #140 write-tests 阶段，
 * 对现行桩字体失败）——[背包种子加载与播种 2/3] 背包种子数量角标位置偏差。
 *
 * 症状与已验证事实（issue #140 钉板，勿再查）：PackItem.setAmount 的定位数学
 * `_label.x = 60 - _label.width; _label.y = 63 - _label.height`
 * （legacy/decompiled/warehouse_v_23/scripts/module/warehouse/bag/PackItem.as:126-134
 * = src/module/warehouse/bag/PackItem.hx:132-137）逐字照抄无误；Label.setSize
 * 只重算 _width、_height 恒为 ctor 的 20（Label.as:57-71 =
 * src/com/qzone/qui/controls/Label.hx:53-64）——x/y 落点在 AS3 与 Haxe 两侧
 * 相同。差异只能出在字形在文本框内部的渲染位置：PackItem.init 设了
 * embedFonts=true + TextFormat("embedFontA",12,…,RIGHT)（PackItem.as:55-88），
 * 而 embedFontA 是桩字体——原版嵌入字体只存在于 main3 swf 的 DefineFont3
 * 标签里，src/module/Main_EMBED_FONT_A.hx 的 ctor 不注册任何字形、lime
 * Font 的度量字段（ascender/descender/unitsPerEM）全是 ctor 初始化的 0。
 *
 * 度量缺失的消费链（偏差根因，openfl 9.5.2 源码核实）：
 * TextEngine.setLineMetrics（TextEngine.hx:1068-1099）三分支——
 * （a）format.__ascent 显式值（qui Label 不设，PackItem 的裸 TextFormat
 *   更没有）；
 * （b）字体实例 unitsPerEM != 0 时 ascent=(ascender/unitsPerEM)×size——
 *   桩字体 unitsPerEM==0，此分支不可达；
 * （c）兜底 ascent=size（12px）、descent=size×0.185。
 * 原版 Flash 对 embedFonts 文本按嵌入字体自身的 ascent/descent 排版
 * （#137 归因同一结构、issue 已证 openfl TextEngine 首行 offsetY=GUTTER(2)+
 * ascent 与 Flash 同构——见 test/shim/DeviceFontMetricsTest.hx 类头注）。
 * 12px 下桩字体基线 2+12=14，原版基线 2+12×0.9052734375=12.86328125——
 * 字形整体偏下 1.13671875px，正是「角标文字下缘贴着瓦片底边」的方向。
 *
 * 期望值出处（CLAUDE.md 出处规则）：
 * main3_v_221/swf.xml:92142 的 DefineFont3Tag（fontName="embedFontA"）——
 * fontAscent="18540"、fontDescent="4340"（逐字读值，本仓库 legacy/decompiled
 * 只读基线）。em 比换算 (ascent/20)/1024 是 haxelib swf 3.4.0
 * AnimateDynamicTextSymbol.hx:95 给内嵌字体符号写 format.__ascent 的同款
 * 公式（#128 起 DeviceFontMetrics 全表沿用）：
 *   ascentEm  = (18540/20)/1024 = 927/1024  = 0.9052734375
 *   descentEm = (4340/20)/1024  = 217/1024  = 0.2119140625
 * 交叉验证：shim.DeviceFontMetrics.flashMetrics("embedFontA") 的既有表行
 * 同值（src/shim/DeviceFontMetrics.hx:81，#137 已钉）；Arial 同源同值
 * （farmui_full_v_40/swf.xml:61732——main3 内嵌的即 Arial 族字形档）。
 *
 * 为什么钉字体实例度量而不是布局内部状态：修复的生效面是 html5/node
 * 运行期（TextEngine 分支 b 消费注册字体实例的度量）；eval 解释器上
 * getFontInstance 恒 null（TextEngine.hx:594-619 的 js/lime_cffi 双条件
 * 编译分支在 eval 都不成立）——布局几何断言在 eval 上与被测单元脱钩，
 * 无论修不修都拿到兜底值，钉了等于没钉。可测且路线中立的契约是字体资产
 * 本身：无论 implement 走「真字形抽取」（原 ttf 的 hhea 度量即随字形
 * 而来）还是桩字体度量补全，注册进运行时的 embedFontA 字体实例都必须
 * 携带原版嵌入字体的排版度量——这是原版资产数据（DefineFont3 逐字出处），
 * 不是魔数代偿（issue 禁令面：不许在 PackItem 等翻译类加坐标魔数——本
 * 测试不涉翻译类坐标）。
 *
 * 不测什么（出处不足或渠道脱钩，标记防误扩）：
 * - fontLeading="3070"（同 swf.xml:92142）：leading 只影响多行行距与
 *   textHeight；角标单行、Label 逻辑高恒 20 不读 textHeight，Flash 对
 *   leading=null 的嵌入文本是否消费 fontLeading 无仓内行为证据——不发明。
 * - 首行基线的像素终值断言（12.86328125 的探针量测终稿）：issue 验收口径
 *   归 implement 阶段的 nodeboot/scenario 探针与 PR 量测数据；本测试只把
 *   换算链的纯算术钉成机器可查（测试二），不替代渲染证据。
 * - Master2_EMBED_FONT_A（牧场同名字体）：#140 范围限定背包角标，牧场侧
 *   同族修复与否不扩进本 issue。
 */
class EmbedFontAMetricsTest {
	// 期望值常量——字面量写死而非引用 DeviceFontMetrics 表（否则循环论证，
	// test/shim/DeviceFontMetricsTest.hx 类头注同款约定）
	static final ASCENT_EM:Float = 0.9052734375; // (18540/20)/1024（main3_v_221/swf.xml:92142 fontAscent）
	static final DESCENT_EM:Float = 0.2119140625; // (4340/20)/1024（同出处 fontDescent）
	static final FONT_SIZE:Float = 12; // PackItem.as:70 TextFormat("embedFontA",12,…)

	public function new() {}

	/**
	 * 判据一：embedFontA 字体实例携带原版 DefineFont3 的排版度量。
	 * unitsPerEM>0 是 TextEngine 分支 b 的可达前提（TextEngine.hx:1075 的
	 * 分支条件 `font != null && font.unitsPerEM != 0`——桩字体 0 值时
	 * 该分支编译期存在、运行期永不可达）；ascender/unitsPerEM 与
	 * |descender|/unitsPerEM 是分支 b 的消费值，比值即原版 em 比。
	 * 具体整数值（upem 取 1024 还是 2048）不钉——比值是唯一约束，
	 * 真字形抽取路线下度量由 ttf 自带（upem 常为 2048），两种路线同判据。
	 */
	public function test_font_carries_original_layout_metrics():Void {
		var font = new Main_EMBED_FONT_A();
		// 前提（对现行桩即绿，防回归面）：注册名保持原 fontName——
		// Main.as EMBED_FONT_A 注释与 Main_EMBED_FONT_A.hx 头注（super 传
		// null 会让 AnimateDynamicTextSymbol 兜底在 font.name.replace 上炸，
		// #9 先例）
		Assert.equals("embedFontA", font.fontName,
			"前提：fontName 保持原版注册名 embedFontA（Main_EMBED_FONT_A.hx 头注，#9 ToolUpgradeNew 炸点先例）");
		// 判据：分支 b 可达前提 + 比值 == 原版 em 比（出处见类头注）
		Assert.isTrue(font.unitsPerEM > 0,
			"unitsPerEM 须为正（TextEngine.hx:1075 分支 b 的可达前提；桩字体 ctor 初始化 0 时该分支永不可达、"
			+ "12px 落兜底 ascent=size——角标字形偏下 1.14px 的根因链）");
		if (font.unitsPerEM > 0) {
			Assert.floatEquals(ASCENT_EM, font.ascender / font.unitsPerEM, 1e-9,
				"ascender/unitsPerEM == 0.9052734375（main3_v_221/swf.xml:92142 fontAscent=18540，"
				+ "(ascent/20)/1024 换算——haxelib swf AnimateDynamicTextSymbol.hx:95 同款公式）");
			Assert.floatEquals(DESCENT_EM, Math.abs(font.descender) / font.unitsPerEM, 1e-9,
				"|descender|/unitsPerEM == 0.2119140625（main3_v_221/swf.xml:92142 fontDescent=4340，同换算）");
		}
		// sfnt/lime 惯例 descender 负值（DeviceFontMetrics 别名通道取负同款，
		// 原 ttf hhea descender 恒负）；TextEngine 消费侧有 Math.abs 兜底，
		// 符号本身不是布局正确性的约束——但作为原版资产数据的忠实补全钉死
		Assert.isTrue(font.descender < 0,
			"descender 取负（sfnt/lime 惯例，原 ttf hhea descender 恒负；DeviceFontMetrics.aliasDescender 同口径）");
	}

	/**
	 * 判据二：文本引擎消费链的纯算术——按 openfl 分支 b 公式从字体实例
	 * 度量换算出的 12px 首行 ascent/descent，与原版 Flash 排版值一致。
	 * 公式出处（镜像不引用，防随实现漂移）：
	 *   TextEngine.hx:1077-1078  ascent  = (ascender/unitsPerEM)×size
	 *                           descent = |(descender/unitsPerEM)×size|
	 * 原版期望值：ascent 12×0.9052734375=10.86328125、
	 * descent 12×0.2119140625=2.54296875；首行基线（GUTTER 2 + ascent，
	 * GUTTER 出处 TextEngine.hx:41、offsetY=GUTTER 为 #137 已证事实）=
	 * 12.86328125——对照桩字体兜底基线 2+12=14，偏下 1.13671875px 即
	 * 「下缘贴着瓦片底边」方向的定量。
	 */
	public function test_badge_baseline_arithmetic_matches_flash():Void {
		var font = new Main_EMBED_FONT_A();
		var upem:Float = font.unitsPerEM;
		Assert.isTrue(upem > 0, "换算前提：unitsPerEM>0（桩字体 0 值时分支 b 不可达，ascent 落兜底 size——无换算对象）");
		if (upem > 0) {
			var ascentPx:Float = (font.ascender / upem) * FONT_SIZE;
			var descentPx:Float = Math.abs((font.descender / upem) * FONT_SIZE);
			// 期望值即原版公式值：12×0.9052734375=10.86328125、
			// 12×0.2119140625=2.54296875、2+10.86328125=12.86328125
			Assert.floatEquals(FONT_SIZE * ASCENT_EM, ascentPx, 1e-4,
				"12px 首行 ascent == 10.86328125（TextEngine.hx:1077 分支 b 公式；main3_v_221/swf.xml:92142 度量）");
			Assert.floatEquals(FONT_SIZE * DESCENT_EM, descentPx, 1e-4,
				"12px 首行 descent == 2.54296875（TextEngine.hx:1078 同公式同出处）");
			Assert.floatEquals(2 + FONT_SIZE * ASCENT_EM, 2 + ascentPx, 1e-4,
				"判据本体：首行基线 == 原版值 12.86328125（GUTTER 2 + ascent；桩字体兜底为 14——"
				+ "偏下 1.13671875px 即角标贴底边方向；GUTTER 出处 TextEngine.hx:41，"
				+ "offsetY=GUTTER 为 #137 已证事实）");
		}
	}
}
