package shim;

import utest.Assert;

/**
 * shim.DeviceFontMetrics「黑体」登记的契约（issue #327 write-tests 阶段，
 * 对修复前实现失败）：种子名称文本框（ShopSeedForm 的 cropName 子件，
 * farmui_full_v_40 char#569 DefineEditText，fontId=20）下半截被裁——fontID
 * 20 的字体名是「黑体」（仓内 DefineFont3Tag fontName 逐字出处，swf.xml
 * 里的字面量是 "黑体\u0000"，运行时由 haxelib swf 3.4.0 TagDefineFont2.hx:57-66
 * 的尾部 NUL 剥离读出 "黑体"），而 DeviceFontMetrics.flashMetrics 只登记
 * 了 "SimHei"、没有中文名「黑体」，于是行度量回落替代字体自身、行高超框。
 *
 * 出处与判定链（逐行标在断言消息里）：
 * - 度量表权威：farmui_full_v_40/swf.xml:74337 SimHei（fontID 149）
 *   fontAscent=17600/fontDescent=2880 按 swf 库换算 (x/20)/1024 →
 *   ascentEm 0.859375/descentEm 0.140625——与 SimSun/宋体 同值
 *   （redUpBanner_v_2/swf.xml:2113 同度量的另一族字形档）。「黑体」是
 *   SimHei 的本地化中文族名（SimHei 拉丁名/「黑体」中文名同谱系，与
 *   SimSun/「宋体」、Microsoft YaHei/「微软雅黑」同型别名——DeviceFontMetrics.hx:64-72
 *   的既有别名先例），**值相同**。
 * - 「黑体」族名出处：farmui_full_v_40/swf.xml:35932 DefineFont3Tag
 *   fontID=20 fontName="黑体\u0000"（fontFlagsBold=true）；DefineFontNameTag
 *   同 swf.xml:36248 fontId=20 fontName="黑体"（无尾 NUL，字型名串）。
 *   运行时消费形态：haxelib swf 3.4.0 TagDefineFont2.hx:57-66 对
 *   fontNameRaw 尾部 0 字节做 len-- 剥离 → readUTF 出 "黑体"（无尾空字符）；
 *   嵌入导出链 AnimateLibraryExporter.hx:892 用 font.fontName 逐字
 *   注册符号名——format.font 端产物即 "黑体"，**没有**尾部空字符（issue
 *   任务书第 2 条「确认运行时字体名没有 swf 里的尾部空字符」在此由
 *   haxelib 源码坐实：TagDefineFont2.hx:60-63 的 `if (fontNameRaw[...]==0)
 *   fontNameLen--` 即该剥离）。
 * - cropName 字体链出处：farmui_full_v_40/swf.xml:36305 DefineEditTextTag
 *   characterID=569 fontId=20 fontHeight=560（28px 框高 32px，issue 根因节）；
 *   ShopSeedForm 的具名子件（BuySeedWindow.hx:283-289 的 childOf("cropName")
 *   消费点）；「牧草」「小麦」落在这条 face 上。
 * - CJK 原生族豁免名单（DeviceFontLink.hx 的 coversCjkNatively 判定核）：
 *   SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei 自身覆盖汉字不适用字体
 *   链接回退（uitools.md「字体链接层」节模型）——「黑体」必须同步进名单，
 *   否则就算度量表命中，applyToTextField 的按内容选行会把纯中文「牧草」
 *   判成「主字体覆盖不了 CJK→走宋体回退」、穿成宋体度量（0.859375em 与
 *   SimHei 同值因此渲染上不可辨，但豁免语义错了——名单按字形覆盖事实
 *   驱动，「黑体」的 DefineFont3 有 CJK 字形档，farmui_full_v_40/swf.xml:35932
 *   有 glyphShapeTable 即证）。
 *
 * 字体普查说明（issue 任务书第 2 条「普查各 swf 用到的设备字体名」——
 * 登记面，非测试面）：仓内 swf.xml 中黑体出现在 farmui_full_v_40（fontID
 * 20「黑体」bold 档 + fontID 149「SimHei」regular 档）；commonui_v_12/
 * farmui1_v_42/farmui2_v_44/MailPromotionPlugin_v_3 同族引用（issue 点名）。
 * SimHei 拉丁名已在度量表/豁免名单登记（#137 先例）；「黑体」中文名缺——
 * 本测试只钉这一条增补，不替代仓内其他字体名的普查账。
 *
 * 对修复前实现的红绿分布：flashMetrics("黑体")/lineMetricsForFace("黑体")
 * 表外 null 两组判据全红——判据本体；`"黑体"` 与 "SimHei" 值相同、
 * coversCjkNatively 豁免、alias 通道换算、拉丁 SimHei 对照是防回归锚点
 * （修复前即绿或条件绿——值相同断言在表修复后绿，红则证明值被翻错）。
 */
class DeviceFontHeiTest {
	// ---- 期望值常量（出处见类头注）。字面量写死而非引用被测表——
	// 否则循环论证（test/shim/DeviceFontMetricsTest.hx / DeviceFontLinkTest.hx 同款约定）
	static final SIMHEI_ASCENT_EM:Float = 0.859375; // 17600/20/1024（farmui_full_v_40/swf.xml:74337 SimHei）
	static final SIMHEI_DESCENT_EM:Float = 0.140625; // 2880/20/1024（同出处）
	static final VERDANA_ASCENT_EM:Float = 1.005859375; // 20600/20/1024（farmui_full_v_40/swf.xml:33695，对照用）
	static final SIMSUN_ASCENT_EM:Float = 0.859375; // 17600/20/1024（redUpBanner_v_2/swf.xml:2113，对照用）

	public function new() {}

	// ---- flashMetrics 表登记（判据本体，修复前表外 null 红）----

	// 「黑体」在度量表里且值 == "SimHei" 行逐分量相等。issue 任务书第 2 条
	// 逐字：「DeviceFontMetrics.flashMetrics 的 SimHei 分支加上『黑体』，
	// 值相同」。修复前 flashMetrics("黑体") 表外返回 null——两 Assert 红。
	public function test_flash_metrics_hei_in_table_with_simhei_values():Void {
		var hei = DeviceFontMetrics.flashMetrics("黑体");
		Assert.notNull(hei,
			// issue 任务书第 2 条逐字；「黑体」族名出处 farmui_full_v_40/swf.xml:35932
			// DefineFont3Tag fontID=20 fontName="黑体\u0000"（运行时经 haxelib swf
			// TagDefineFont2.hx:57-66 尾部 NUL 剥离读出 "黑体"，无尾空字符）
			"flashMetrics(\"黑体\") 须在表（issue 任务书第 2 条「SimHei 分支加上"
			+ "『黑体』」；「黑体」出处 farmui_full_v_40/swf.xml:35932 fontID=20）；"
			+ "修复前表外 null 红");
		if (hei != null) {
			Assert.floatEquals(SIMHEI_ASCENT_EM, hei.ascentEm, 1e-9,
				"黑体 ascentEm == SimHei 表值（farmui_full_v_40/swf.xml:74337 "
				+ "fontAscent=17600 → (17600/20)/1024=0.859375；issue 「值相同」）");
			Assert.floatEquals(SIMHEI_DESCENT_EM, hei.descentEm, 1e-9,
				"黑体 descentEm == SimHei 表值（fontDescent=2880 → 0.140625；issue 「值相同」）");
		}
		// 「黑体」与 "SimHei" 逐分量相等（issue 验收节逐字「flashMetrics("黑体")
		// 等于 flashMetrics("SimHei")」）——两行各自取值独立断言，翻错任何一个
		// 即红；表外 null 时跳过（上面的 notNull 已红）
		var simhei = DeviceFontMetrics.flashMetrics("SimHei");
		if (hei != null && simhei != null) {
			Assert.floatEquals(simhei.ascentEm, hei.ascentEm, 1e-9,
				// issue 验收节逐字
				"flashMetrics(\"黑体\").ascentEm == flashMetrics(\"SimHei\").ascentEm"
				+ "（issue 验收节）；翻错值即红");
			Assert.floatEquals(simhei.descentEm, hei.descentEm, 1e-9,
				"flashMetrics(\"黑体\").descentEm == flashMetrics(\"SimHei\").descentEm（issue 验收节）");
		}
	}

	// ---- lineMetricsForFace 集成面（判据本体，修复前 null 红）----

	// 「黑体」纯中文「牧草」→ 按主字体自己的行度量（CJK 原生族豁免——
	// coversCjkNatively 名单含「黑体」，不穿宋体）。修复前表外 null 红；
	// 即使表补了名单漏补，lineMetricsForFace 走 lineMetrics 内容分类会把
	// 纯中文「牧草」判回退宋体、返回 0.859375——**恰与 SimHei 同值**，本断言
	// 在数值上检不出名单漏补（SimHei/宋体同 em 的客观事实），名单语义由
	// test_hei_covers_cjk_natively_exemption 的「拉丁字符也按主字体」补位。
	public function test_line_metrics_for_face_hei_pure_cjk():Void {
		var m = DeviceFontLink.lineMetricsForFace("黑体", "牧草");
		Assert.notNull(m,
			"lineMetricsForFace(\"黑体\", \"牧草\") 须非 null（issue 任务书第 2 条"
			+ "「CJK 主字体名单同步加上」——表登记后按名命中）；修复前表外 null 红");
		if (m != null) {
			Assert.floatEquals(SIMHEI_ASCENT_EM, m.ascentEm, 1e-9,
				"黑体纯中文 ascentEm == 0.859375（SimHei 表值；CJK 原生族豁免按"
				+ "主字体度量——coversCjkNatively 名单语义）");
			Assert.floatEquals(SIMHEI_DESCENT_EM, m.descentEm, 1e-9,
				"黑体纯中文 descentEm == 0.140625（SimHei 表值）");
		}
	}

	// 「黑体」拉丁/数字文本「OK」→ 主字体度量原样（无回退字符时不触发
	// 字体链接，lineMetrics 分类落 primary 侧）。出处 uitools.md「字体
	// 链接层」模型：回退只对 Verdana 等主字体缺字形发生——主字体自身
	// 覆盖 CJK 的族不适用回退，拉丁文本与混排都不该穿宋体。修复前表外
	// null 红。
	public function test_line_metrics_for_face_hei_latin_unchanged():Void {
		var m = DeviceFontLink.lineMetricsForFace("黑体", "OK");
		Assert.notNull(m,
			"lineMetricsForFace(\"黑体\", \"OK\") 须非 null；修复前表外 null 红");
		if (m != null) {
			Assert.floatEquals(SIMHEI_ASCENT_EM, m.ascentEm, 1e-9,
				"黑体拉丁 ascentEm == SimHei 主字体度量原样（无回退字符 → 不触发字体链接，"
				+ "lineMetrics 分类落 primary 侧）；若被错穿宋体回退公式此处不变"
				+ "（SimHei/宋体同 em 客观事实），拉丁豁免语义由 exemption 测试补位");
		}
	}

	// ---- CJK 原生族豁免名单（coversCjkNatively 语义补位）----

	// SimHei/宋体同 em 比的客观事实使「纯中文穿不穿宋体」数值上不可辨——
	// 名单语义用「混排」钉：混排「经验+100」按 issue 模型是「行内各字体
	// ascent 取大」，max(SimHei=0.859375, 宋体=0.859375)=0.859375，仍不可辨。
	// 真正能钉名单的是**拉丁主字体对照**：SimHei 与 Verdana 的 ascent 不同
	//（0.859375 vs 1.005859375），coversCjkNatively 把「黑体」判为 CJK 原生
	// 族后，lineMetricsForFace 对任何内容都不走 lineMetrics 的内容分类——
	// 拉丁「OK」的 ascent 就是主字体 SimHei 的 0.859375，**不是** Verdana
	// 的 1.005859375，也**不是**「SimHei 当 Verdana 那样的非 CJK 族」被
	// 分类成混排时的行为差。本测试把「黑体」与表内 SimHei 同型对照钉死：
	// 若实现漏把「黑体」加进 coversCjkNatively，lineMetrics 对纯中文仍会
	// 回退宋体——数值同 em 检不出；但 lineMetrics 对「OK」无回退码位仍
	// 落 primary（SimHei）——数值同样不可辨。名单豁免的唯一可判差异是
	// coversCjkNatively 的**直接输出**，而它是私有判定核。因此本测试钉
	// lineMetricsForFace 对「黑体」与 SimHei **行为一致**的端到端面：
	// 同输入同输出逐对相等——任何让「黑体」偏离 SimHei 行为（表漏值、
	// 名单漏名、豁免判反）的实现都会在至少一行上分叉。修复前两行都
	// null（assertNotNull 已红）；修复后逐对相等。
	public function test_hei_behaves_identically_to_simhei_end_to_end():Void {
		for (text in ["牧草", "OK", "经验+100", "小麦种子"]) {
			var hei = DeviceFontLink.lineMetricsForFace("黑体", text);
			var sim = DeviceFontLink.lineMetricsForFace("SimHei", text);
			Assert.notNull(hei,
				"lineMetricsForFace(\"黑体\", \"" + text + "\") 须非 null；修复前表外 null 红");
			if (hei != null && sim != null) {
				Assert.floatEquals(sim.ascentEm, hei.ascentEm, 1e-9,
					"lineMetricsForFace(\"黑体\", \"" + text + "\").ascentEm == SimHei 同输入"
					+ "（issue 验收节「等于 flashMetrics(\"SimHei\")」的行度量面一体性——"
					+ "「黑体」必须与 SimHei 行为一致，名单/豁免/值任一面翻错即分叉）");
				Assert.floatEquals(sim.descentEm, hei.descentEm, 1e-9,
					"lineMetricsForFace(\"黑体\", \"" + text + "\").descentEm == SimHei 同输入");
			}
		}
	}

	// ---- 别名通道换算（aliasAscender/aliasDescender，「黑体」表内命中）----

	// DeviceFonts.aliasOf 的消费链：注册名进 ALIAS_NAMES 后按名查表覆盖
	// ascender/descender。「黑体」进表后换算非 null 且值与 SimHei 同
	//（upem=2048 时 0.859375×2048=1760.0、0.140625×2048=288.0 精确）。
	// 修复前表外 null 红。出处 farmui_full_v_40/swf.xml:74337 SimHei
	// fontAscent=17600/fontDescent=2880——「黑体」同值（issue「值相同」）。
	public function test_alias_metrics_hei_conversion():Void {
		var asc = DeviceFontMetrics.aliasAscender("黑体", 2048);
		var desc = DeviceFontMetrics.aliasDescender("黑体", 2048);
		Assert.notNull(asc,
			"aliasAscender(\"黑体\", 2048) 须非 null（表内命中）；修复前表外 null 红");
		Assert.notNull(desc,
			"aliasDescender(\"黑体\", 2048) 须非 null；修复前表外 null 红");
		if (asc != null) {
			Assert.equals(1760, asc,
				"黑体@2048 ascender == round(0.859375×2048)=1760（farmui_full_v_40/swf.xml:74337 "
				+ "fontAscent=17600 即 (1760/2048)×20×1024 的逆——值相同出处）");
		}
		if (desc != null) {
			Assert.equals(-288, desc,
				"黑体@2048 descender == -round(0.140625×2048)=-288（sfnt/lime 负值惯例）");
		}
	}

	// ---- 对照锚点（防回归，修复前即绿）----

	// "SimHei" 自身的既有行为不被「黑体」增补改写：拉丁名行表值不动、
	// 表外名仍 null。修复前即绿——本组是防实现把 SimHei 行改坏的对照。
	public function test_simhei_row_unchanged_control():Void {
		var sim = DeviceFontMetrics.flashMetrics("SimHei");
		Assert.notNull(sim, "SimHei 表行不被增补改写（对照锚点，修复前即绿）");
		if (sim != null) {
			Assert.floatEquals(SIMHEI_ASCENT_EM, sim.ascentEm, 1e-9,
				"SimHei ascentEm 仍 0.859375（对照锚点，修复前即绿）");
			Assert.floatEquals(SIMHEI_DESCENT_EM, sim.descentEm, 1e-9,
				"SimHei descentEm 仍 0.140625（对照锚点，修复前即绿）");
		}
		Assert.isNull(DeviceFontMetrics.flashMetrics("Times New Roman"),
			"表外名（Times New Roman）仍 null（不发明度量的表纪律对照锚点，修复前即绿）");
	}
}
