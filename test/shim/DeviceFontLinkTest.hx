package shim;

import openfl.text.TextField;
import openfl.text.TextFormat;
import utest.Assert;

/**
 * shim.DeviceFontLink 纯逻辑契约 + shim.DeviceFontMetrics.applyToTextField
 * 的按内容挑度量契约（issue #290 write-tests 阶段——对 throw stub 与
 * 修复前实现失败）。真机窗口标题靠下：TaskOverWindow「完成任务」在标题栏
 * 偏下约 2~3 逻辑像素，所有走 BaseWindow→qui Panel Label 的窗口标题同病。
 *
 * ============ 被测模型与期望值出处 ============
 *
 * 归因模型（// issue #290 归因假设——implement 的定量核验若否定它，本测试
 * 随核验结论重估）：中文 Windows 上 Flash Player 渲染设备字体 Verdana 的
 * 文本时，Verdana 未覆盖的字形（CJK 汉字/全角/对应标点）经 GDI 字体链接
 * 回退到宋体（SimSun），**行度量也用回退字体自己的**，而非 Verdana 的。
 * 证据链（issue 原文）：
 * - #137 遗留矛盾「按 Verdana 行度量算，原版按钮文字行盒中心 y≈10.72 vs
 *   按钮中心 12.5，原版本身偏上 1.78px」（uitools.md 设备字体度量补偿节的
 *   残差记录）在本模型下消解：(1.005859375−0.859375)×12 = 1.7578125px，
 *   与 1.78px 差 0.02px——按钮文字「接受」是纯中文，原版一直用宋体行度量。
 * - 同一差值在 16px 标题上 = (1.005859375−0.859375)×16 = 2.34375px，与
 *   真机截图目测「低约 2~3 逻辑像素」吻合。
 *
 * 度量值期望值出处（与 #137 同一张仓内 DefineFont3 权威表，换算 (x/20)/1024）：
 * - Verdana：ascent 1.005859375/descent 0.2099609375——farmui_full_v_40/
 *   swf.xml:33695 fontAscent=20600/fontDescent=4300；交叉验证公开 Verdana
 *   hhea upem2048 ascender2060/descender-430 逐位一致。
 * - SimSun（宋体）：ascent 0.859375/descent 0.140625——redUpBanner_v_2/
 *   swf.xml:2113（Fertilizer_v_7/swf.xml:5788 同源）SimSun_12pt_st
 *   fontAscent=17600/fontDescent=2880。
 * - 微软雅黑：ascent 1.05859375/descent 0.26171875——redUpBanner_v_2/
 *   swf.xml:146 fontAscent=21680/fontDescent=5360。
 * 字面量写死而非引用被测表（否则循环论证——DeviceFontMetricsTest 同款约定）。
 *
 * 判定规则期望值出处（// issue #290 任务书原文）：「纯中文文本在 Android 上
 * 按原版的宋体行度量排版，拉丁文本保持 #137 的 Verdana 度量。中英混排一行
 * 时按行内各字体 ascent 取大（与 Flash 行盒语义一致）」。模型细则的裁决
 * 登记（issue 未逐字规定、按模型自洽方向选取，逐条标在断言消息里）：
 * - 回退字符集＝CJK 符号与标点 U+3000-303F、扩展 A U+3400-4DBF、统一表意
 *   U+4E00-9FFF、兼容表意 U+F900-FAFF、全角/半角形式 U+FF00-FFEF。
 * - 中文弯引号“”(U+201C/201D)、破折号—(U+2014)、省略号…(U+2026)、间隔号
 *   ·(U+00B7) **不回退**——Verdana（WGL4 字符集）自带这些字形，字体链接
 *   只对缺字形发生；它们参与行内按 Verdana 计入混排证据（裁决登记）。
 * - 假名/谚文/注音/彝文/CJK 部首补集/笔画/astral 增补平面不在模型内
 *   （2009 中文游戏文本实际不出现），保守落「Verdana 覆盖」侧＝维持 #137
 *   修复后现状，不比修复前更差（裁决登记）。
 * - 空格/制表符是 Verdana 真实字形（有 advance、参与行盒）→ 计入拉丁侧
 *   证据；换行 \n/\r 是行分隔符不属于任何行 → 分类中性忽略（否则纯中文
 *   多行 range 会被换行符拖进混排侧，裁决登记）。
 * - 主字体自身覆盖 CJK 的族（SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei
 *   ——仓内 DefineFont3 嵌了汉字）不适用回退：纯中文也按主字体度量
 *   （否则按名的 SimSun 文本会被回退成自己的度量——恒等但多此一举，
 *   微软雅黑则会被错穿宋体度量）。
 *
 * 几何判据的算术（16px 窗口标题，文本「完成任务」）：
 * 首行基线 = GUTTER(2) + 16×0.859375 = 15.75（修复前 2+16×1.005859375 =
 * 18.09375，差恰 2.34375px＝issue 截图量级）；ascent 13.75/descent 2.25/
 * height ceil(16.0)=16。GUTTER 出处 openfl TextEngine.hx:41（#137 已证
 * 与 Flash 同构）；height 公式出处 TextEngine.setLineMetrics
 * heightValue=Math.ceil(ascent+descent+leading)，leading=0（TextField
 * 构造器默认格式 leading=0 且 defaultTextFormat setter 是 __merge 跳过
 * null——#137 测试同款前提）。
 *
 * 归 implement/验收、不进本测试的面：按内容挑度量的运行时挂钩点选型
 * （issue 明示 agent 自决——qui Label/Button 无 shim 挂钩点）；别名通道
 * 与格式通道在 Android 的叠加接线；WindowBg 标题栏中线与字形中线的定量
 * 核验（implement 第一步，写进 PR 证据链）；真机字形光栅化残差
 * （NotoSansCJK 的 CJK 字形笔画重心≠宋体，容器内不可验证）；T1 场景基线
 * 漂移重录（#111/#113 流程）。
 *
 * 对修复前实现的红绿分布（write-tests 必红论证）：needsCjkFallback/
 * lineMetrics/lineMetricsForFace 三族对 throw stub 全红；applyToTextField
 * 按内容写入面与几何收敛两族里，纯中文 Verdana 行在修复前被写 Verdana
 * 度量（#137 的内容无关实现）必红，拉丁/混排/雅黑行在修复前即绿——绿行
 * 是防回归对照（防实现把拉丁侧修坏），红行是判据本体。
 */
@:access(openfl.text.TextField)
@:access(openfl.text.TextFormat)
class DeviceFontLinkTest {
	// ---- 期望值常量（出处见类头注）。字面量写死而非引用被测表（循环论证回避）
	static final VERDANA_ASCENT_EM:Float = 1.005859375; // 20600/20/1024（farmui_full_v_40/swf.xml:33695）
	static final VERDANA_DESCENT_EM:Float = 0.2099609375; // 4300/20/1024（同出处）
	static final SIMSUN_ASCENT_EM:Float = 0.859375; // 17600/20/1024（redUpBanner_v_2/swf.xml:2113）
	static final SIMSUN_DESCENT_EM:Float = 0.140625; // 2880/20/1024（同出处）
	static final YAHEI_ASCENT_EM:Float = 1.05859375; // 21680/20/1024（redUpBanner_v_2/swf.xml:146）
	static final YAHEI_DESCENT_EM:Float = 0.26171875; // 5360/20/1024（同出处）

	public function new() {}

	// ---- needsCjkFallback：区块边界表（表驱动）。期望出处见类头注「判定规则」节

	public function test_needs_cjk_fallback_block_table():Void {
		// [码位, 是否回退, 标注]
		var rows:Array<Dynamic> = [
			// —— 回退侧（true）——
			[0x3000, true, "U+3000 全角空格（CJK 符号与标点块首）"],
			[0x3001, true, "U+3001 、"],
			[0x3002, true, "U+3002 。"],
			[0x300A, true, "U+300A 《"],
			[0x300B, true, "U+300B 》"],
			[0x303F, true, "U+303F 块尾边界"],
			[0x3400, true, "U+3400 扩展 A 块首"],
			[0x4DBF, true, "U+4DBF 扩展 A 块尾"],
			[0x4E00, true, "U+4E00 一（统一表意文字块首）"],
			[0x5B8C, true, "U+5B8C 完（标题「完成任务」首字）"],
			[0x9FFF, true, "U+9FFF 统一表意文字块尾"],
			[0xF900, true, "U+F900 兼容表意块首"],
			[0xFAFF, true, "U+FAFF 兼容表意块尾"],
			[0xFF00, true, "U+FF00 全角块首边界"],
			[0xFF01, true, "U+FF01 ！"],
			[0xFF10, true, "U+FF10 全角０"],
			[0xFF1A, true, "U+FF1A ："],
			[0xFFEF, true, "U+FFEF 全角块尾边界"],
			// —— 块边界外侧（false）——
			[0x2FFF, false, "U+2FFF 紧邻 0x3000 之下不回退"],
			[0x33FF, false, "U+33FF 紧邻扩展 A 之下不回退"],
			[0x4DC0, false, "U+4DC0 易经卦符号块（扩展 A 之上）不回退"],
			[0xFB00, false, "U+FB00 紧邻兼容表意之下不回退"],
			[0xFFF0, false, "U+FFF0 特殊用途区（全角块之上）不回退"],
			// —— Verdana 自带字形的中文常用标点（不回退，裁决登记见类头）——
			[0x201C, false, "U+201C “ Verdana（WGL4）自带"],
			[0x201D, false, "U+201D ” Verdana 自带"],
			[0x2014, false, "U+2014 — Verdana 自带"],
			[0x2026, false, "U+2026 … Verdana 自带"],
			[0x00B7, false, "U+00B7 · Verdana 自带"],
			// —— 模型外文字（不回退＝维持 #137 现状，裁决登记见类头）——
			[0x3041, false, "U+3041 ぁ 假名不在模型内"],
			[0x30A1, false, "U+30A1 ア 片假名不在模型内"],
			[0xAC00, false, "U+AC00 가 谚文不在模型内"],
			[0x2E80, false, "U+2E80 部首补集不在模型内"],
			[0x31C0, false, "U+31C0 CJK 笔画不在模型内"],
			[0xA000, false, "U+A000 彝文不在模型内"],
			// —— ASCII 与 ASCII 空白（Verdana 覆盖）——
			[0x61, false, "U+0061 a"],
			[0x41, false, "U+0041 A"],
			[0x30, false, "U+0030 0"],
			[0x20, false, "U+0020 空格（Verdana 真实字形）"],
			[0x09, false, "U+0009 制表符"],
			[0x0A, false, "U+000A 换行（行分隔符，非字形）"],
			[0x0D, false, "U+000D 回车（行分隔符，非字形）"]
		];
		for (row in rows) {
			var expected:Bool = row[1];
			Assert.equals(expected, DeviceFontLink.needsCjkFallback(row[0]),
				"码位 " + StringTools.hex(row[0], 4) + "：" + row[2]);
		}
	}

	// ---- lineMetrics：分类与混排取大矩阵（表驱动）----

	public function test_line_metrics_classification_matrix():Void {
		// [文本, primary ascentEm, primary descentEm, 期望 ascentEm(null 表返回 null), 期望 descentEm, 标注]
		// 期望出处：issue #290「纯中文→宋体行度量、拉丁保持 Verdana、混排按
		// 行内各字体 ascent 取大」+ 类头裁决登记；度量值出处见类头常量注。
		var rows:Array<Dynamic> = [
			// —— null/空（无内容不作度量决定）——
			[null, 1.0, 0.2, null, null, "null 文本 → null"],
			["", 1.0, 0.2, null, null, "空串 → null"],
			// —— 拉丁/数字/空白 → 主字体度量原样（ascent/descent 逐分量不变）——
			["OK", 1.005859375, 0.2099609375, 1.005859375, 0.2099609375, "纯拉丁 → Verdana（issue #290「拉丁文本保持 #137 的 Verdana 度量」）"],
			["abc", 0.5, 0.1, 0.5, 0.1, "纯拉丁小主字体 → 原样返回（不叠加宋体）"],
			["123", 0.5, 0.1, 0.5, 0.1, "纯数字在 Verdana 覆盖内 → 主字体"],
			["v1.0", 0.5, 0.1, 0.5, 0.1, "拉丁数字标点混合（无回退码位）→ 主字体"],
			["\n", 0.5, 0.1, 0.5, 0.1, "仅换行（中性、非空）→ 主字体（裁决登记：换行不计入任何一侧证据）"],
			// —— 纯中文（含全角/对应标点）→ 宋体度量——
			["完成任务", 1.005859375, 0.2099609375, 0.859375, 0.140625, "纯中文 → 宋体（issue #290 判据本体；度量出处 redUpBanner_v_2/swf.xml:2113）"],
			["完成任务。", 1.0, 0.2, 0.859375, 0.140625, "纯中文+句号（U+3002 回退）→ 宋体"],
			["。", 1.0, 0.2, 0.859375, 0.140625, "单句号 → 宋体"],
			["《》", 1.0, 0.2, 0.859375, 0.140625, "书名号对 → 宋体"],
			["１２３", 1.0, 0.2, 0.859375, 0.140625, "全角数字（U+FF11-FF13 回退）→ 宋体"],
			["完成\n任务", 1.0, 0.2, 0.859375, 0.140625, "多行纯中文：换行中性，仍为纯中文 → 宋体（裁决登记）"],
			// —— 混排 → 按分量取大（issue #290「行内各字体 ascent 取大」）——
			["经验+100", 1.005859375, 0.2099609375, 1.005859375, 0.2099609375, "中文+拉丁混排、Verdana 双侧皆大 → Verdana（取大=max(Verdana,SimSun)）"],
			["完成x", 0.5, 0.1, 0.859375, 0.140625, "混排、主字体双侧皆小 → 宋体双侧胜出（钉「取大」非「恒取主字体」）"],
			["完成x", 0.5, 0.9, 0.859375, 0.9, "混排、分量独立取大：ascent 宋体胜/descent 主字体胜（钉按分量独立）"],
			["完成x", 2.0, 1.0, 2.0, 1.0, "混排、主字体双侧皆大 → 主字体"],
			["完 ", 2.0, 1.0, 2.0, 1.0, "中文+尾空格：空格是 Verdana 真实字形计入拉丁证据 → 混排非纯中文（裁决登记）"],
			["完成了……", 1.005859375, 0.2099609375, 1.005859375, 0.2099609375, "中文+省略号（U+2026 Verdana 自带）→ 混排（弯标点不回退的端到端钉）"],
		];
		for (row in rows) {
			var primary = {ascentEm: row[1], descentEm: row[2]};
			var m = DeviceFontLink.lineMetrics(row[0], primary);
			if (row[3] == null) {
				Assert.isNull(m, "lineMetrics(" + row[0] + ")：" + row[5]);
			} else {
				Assert.notNull(m, "lineMetrics(" + row[0] + ")：" + row[5] + "——不应为 null");
				if (m != null) {
					Assert.floatEquals(row[3], m.ascentEm, 1e-9, "lineMetrics(" + row[0] + ").ascentEm：" + row[5]);
					Assert.floatEquals(row[4], m.descentEm, 1e-9, "lineMetrics(" + row[0] + ").descentEm：" + row[5]);
				}
			}
		}
	}

	// ---- lineMetricsForFace：按名集成（表驱动）——CJK 原生族豁免、表外 null

	public function test_line_metrics_for_face():Void {
		// [字体请求名, 文本, 期望 ascentEm(null 表返回 null), 期望 descentEm, 标注]
		var rows:Array<Dynamic> = [
			["Verdana", "完成任务", 0.859375, 0.140625, "Verdana 纯中文 → 宋体（issue #290 判据本体）"],
			["Verdana", "OK", 1.005859375, 0.2099609375, "Verdana 纯拉丁 → Verdana（出处 farmui_full_v_40/swf.xml:33695）"],
			["Verdana", "经验+100", 1.005859375, 0.2099609375, "Verdana 混排取大 → Verdana"],
			["Verdana", "", null, null, "空串 → null"],
			["Verdana", null, null, null, "null 文本 → null"],
			["Arial", "完成任务", 0.859375, 0.140625, "Arial 纯中文同样回退宋体（拉丁系字体同模型）"],
			["微软雅黑", "完成任务", 1.05859375, 0.26171875, "雅黑自身覆盖 CJK 不适用回退 → 雅黑度量（出处 redUpBanner_v_2/swf.xml:146；错穿宋体即红）"],
			["Microsoft YaHei", "完成任务", 1.05859375, 0.26171875, "Microsoft YaHei 同族同豁免"],
			["微软雅黑", "OK", 1.05859375, 0.26171875, "雅黑拉丁 → 雅黑（回退本就无关）"],
			["SimSun", "完成任务", 0.859375, 0.140625, "SimSun 纯中文 → 自己的度量（豁免的恒等形态）"],
			["宋体", "完成任务", 0.859375, 0.140625, "宋体（SimSun 本地化族名）同豁免"],
			["SimHei", "完成任务", 0.859375, 0.140625, "SimHei 自身覆盖 CJK 不适用回退（其表值恰与宋体同值——farmui_full_v_40/swf.xml:74337）"],
			["Times New Roman", "完成任务", null, null, "表外名 → null（不发明度量，#137 表纪律同款）"],
			["Comic Sans MS", "完成任务", null, null, "表外名 → null"],
			[null, "完成任务", null, null, "null 字体名 → null"]
		];
		for (row in rows) {
			var m = DeviceFontLink.lineMetricsForFace(row[0], row[1]);
			if (row[2] == null) {
				Assert.isNull(m, "lineMetricsForFace(" + row[0] + ")：" + row[4]);
			} else {
				Assert.notNull(m, "lineMetricsForFace(" + row[0] + ")：" + row[4] + "——不应为 null");
				if (m != null) {
					Assert.floatEquals(row[2], m.ascentEm, 1e-9, "lineMetricsForFace(" + row[0] + ").ascentEm：" + row[4]);
					Assert.floatEquals(row[3], m.descentEm, 1e-9, "lineMetricsForFace(" + row[0] + ").descentEm：" + row[4]);
				}
			}
		}
	}

	// ---- DeviceFontMetrics.applyToTextField 按内容写入面（格式通道）----
	// changed for #290: applyToTextField 由「按 range 字体名查表」（#137，
	// 内容无关）改为「按 range 文本内容选行度量」（纯中文→宋体、拉丁→主字体、
	// 混排取大）——格式通道是唯一能按内容分派的通道（别名通道按字体名全局，
	// 见 src/shim/DeviceFontLink.hx 类头「通道约束」节）。修复前实现把
	// 纯中文 Verdana 行写成 Verdana 度量，下列 (a)(d) 断言红。

	// (a) 按内容写入矩阵（表驱动）：纯中文 Verdana 行是判据本体（修复前红——
	// #137 的内容无关实现把它写成 Verdana）；拉丁/混排行是修复前即绿的对照
	// （防回归——拉丁侧不许被修坏，与几何测试的红绿混合同形态）
	public function test_apply_picks_metrics_per_content():Void {
		// [文本, 期望 ascentEm, 期望 descentEm, 标注]
		var rows:Array<Dynamic> = [
			["完成任务", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM,
				"判据本体：纯中文 → 宋体 0.859375/0.140625（redUpBanner_v_2/swf.xml:2113；issue #290 纯中文→宋体行度量）"],
			["OK", VERDANA_ASCENT_EM, VERDANA_DESCENT_EM,
				"对照·纯拉丁 → Verdana（issue #290「拉丁文本保持 #137 的 Verdana 度量」）"],
			["经验+100", VERDANA_ASCENT_EM, VERDANA_DESCENT_EM,
				"对照·混排取大=max(Verdana,SimSun)=Verdana（issue #290 混排规则）"],
		];
		for (row in rows) {
			var tf = new TextField();
			tf.defaultTextFormat = new TextFormat("Verdana", 16, null, true);
			tf.text = row[0];
			var wrote = DeviceFontMetrics.applyToTextField(tf);
			Assert.isTrue(wrote, "Verdana「" + row[0] + "」：applyToTextField 须写入（返回 true）");
			var ranges = tf.__textEngine.textFormatRanges;
			Assert.equals(1, ranges.length, "Verdana「" + row[0] + "」：前提单 range");
			if (ranges.length == 1) {
				Assert.floatEquals(row[1], ranges[0].format.__ascent, 1e-9,
					"Verdana「" + row[0] + "」：__ascent——" + row[3]);
				Assert.floatEquals(row[2], ranges[0].format.__descent, 1e-9,
					"Verdana「" + row[0] + "」：__descent——" + row[3]);
			}
		}
	}

	// (c) htmlText 多字体 range：逐 range 按各自内容选（异文异值，钉逐 range
	// 独立分类——全字段扫一遍统写同一值的实现过不去）
	public function test_apply_html_ranges_pick_per_range_content():Void {
		var tf = new TextField();
		tf.htmlText = '<font face="Verdana">完成任务</font><font face="微软雅黑">完成任务</font><font face="Comic Sans MS">完成任务</font>';
		var wrote = DeviceFontMetrics.applyToTextField(tf);
		Assert.isTrue(wrote, "三段中两段表内：applyToTextField 须返回 true");
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.equals(3, ranges.length, "前提：三段 face 产生三个 range");
		if (ranges.length == 3) {
			Assert.floatEquals(SIMSUN_ASCENT_EM, ranges[0].format.__ascent, 1e-9,
				"range[0]（Verdana+纯中文）：__ascent 按宋体（issue #290）");
			Assert.floatEquals(SIMSUN_DESCENT_EM, ranges[0].format.__descent, 1e-9,
				"range[0]（Verdana+纯中文）：__descent 按宋体");
			Assert.floatEquals(YAHEI_ASCENT_EM, ranges[1].format.__ascent, 1e-9,
				"range[1]（微软雅黑+纯中文）：__ascent 按雅黑——CJK 原生族不适用回退（出处 redUpBanner_v_2/swf.xml:146）");
			Assert.floatEquals(YAHEI_DESCENT_EM, ranges[1].format.__descent, 1e-9,
				"range[1]（微软雅黑+纯中文）：__descent 按雅黑");
			Assert.isNull(ranges[2].format.__ascent,
				"range[2]（Comic Sans MS 表外）：__ascent 不动（不发明度量，#137 表纪律同款）");
		}
	}

	// ---- 几何收敛：首行 layoutGroup 按内容收敛到原版公式值 ----
	// 判据导出不发明：基线 = GUTTER(2) + size×ascentEm，em 比出处见类头；
	// 结构同构（GUTTER/offsetY）为 #137 已证事实。表驱动，拉丁/混排/雅黑行
	// 是修复前即绿的对照，纯中文 Verdana 行是判据本体（修复前红）。

	public function test_geometry_converges_per_content():Void {
		// [字体, 字号, 文本, 期望 ascentEm, 期望 descentEm, 标注]
		var rows:Array<Dynamic> = [
			["Verdana", 16, "完成任务", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM,
				"16px 窗口标题纯中文：基线 2+16×0.859375=15.75（修复前 18.09375，差 2.34375px＝issue 截图「低约 2~3 逻辑像素」量级；issue #290 判据本体）"],
			["Verdana", 12, "接受", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM,
				"12px 按钮纯中文：基线 2+12×0.859375=12.3125——#137 遗留矛盾「原版偏上 1.78px」的模型化解（(1.005859375−0.859375)×12=1.7578125≈1.78，issue #290 证据链）"],
			["Verdana", 12, "OK", VERDANA_ASCENT_EM, VERDANA_DESCENT_EM,
				"对照·纯拉丁：基线 2+12×1.005859375=14.0703125（#137 判据原样，拉丁侧不许变差）"],
			["Verdana", 12, "经验+100", VERDANA_ASCENT_EM, VERDANA_DESCENT_EM,
				"对照·混排：取大=Verdana 同拉丁基线（issue #290 混排规则的积分面）"],
			["微软雅黑", 12, "完成任务", YAHEI_ASCENT_EM, YAHEI_DESCENT_EM,
				"对照·CJK 原生族：雅黑度量（redUpBanner_v_2/swf.xml:146），不穿宋体"],
		];
		for (row in rows) {
			var face:String = row[0];
			var size:Int = row[1];
			var tf = new TextField();
			tf.defaultTextFormat = new TextFormat(face, size);
			tf.text = row[2];
			DeviceFontMetrics.applyToTextField(tf);
			tf.__updateLayout();
			var groups = tf.__textEngine.layoutGroups;
			Assert.isTrue(groups != null && groups.length > 0, face + "「" + row[2] + "」：布局后须有 layoutGroup");
			if (groups != null && groups.length > 0) {
				var first = groups[0];
				Assert.equals(2, first.offsetY,
					face + "「" + row[2] + "」：首行 offsetY == GUTTER(2)（openfl TextEngine.hx:41，#137 已证与 Flash 同构）");
				Assert.floatEquals(size * row[3], first.ascent, 1e-4,
					face + "「" + row[2] + "」：首行 ascent == " + size + "×" + row[3] + "（TextEngine setLineMetrics 分支 a 消费 __ascent）——" + row[5]);
				Assert.floatEquals(size * row[4], first.descent, 1e-4,
					face + "「" + row[2] + "」：首行 descent == " + size + "×" + row[4] + "——" + row[5]);
				Assert.floatEquals(2 + size * row[3], first.offsetY + first.ascent, 1e-4,
					face + "「" + row[2] + "」：判据本体——首行基线 == 2+" + size + "×" + row[3] + "——" + row[5]);
				Assert.equals(Math.ceil(size * (row[3] + row[4])), first.height,
					face + "「" + row[2] + "」：首行 height == ceil(ascent+descent+leading 0)（setLineMetrics 公式；leading=0 因构造器默认格式 leading=0 且 __merge 跳过 null——#137 同款前提）");
			}
		}
	}
}
