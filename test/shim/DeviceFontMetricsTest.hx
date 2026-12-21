package shim;

import com.qzone.qui.controls.Button;
import com.qzone.qui.styles.Style;
import openfl.text.TextField;
import utest.Assert;

/**
 * shim.DeviceFontMetrics 的契约（issue #137 write-tests 阶段，对 stub
 * 失败）——任务弹窗三症 2/3：WelcomeTaskWindow 的「接受」「取消」按钮
 * （mode=1「确定」同族）文字不垂直居中，原版 Flash 居中。issue 已证
 * 翻译层逐字正确（Label.setSize paddingV=3/paddingH=4、64×25 按钮：
 * Label.as:57-71、Button.as 构造器 paddingV=3/Style.buttonPaddingH=4、
 * WelcomeTaskWindow.as 按钮 width=64/height=25），结构探针证 openfl
 * TextEngine 首行 offsetY=GUTTER(2)+ascent 与 Flash 同构——偏差只可能
 * 来自字体度量或皮肤渲染；皮肤九宫格渲染是 issue #107 的域
 * （test/shim/Scale9SkinTest.hx 已钉），本测试不重复任何皮肤几何断言。
 *
 * 归因量化（本测试期望值的全部分析依据）：
 * - 原版 Flash 首行基线（qui 按钮 12px Verdana 单行标签）=
 *   GUTTER(2) + 12×Verdana ascent em 比。em 比出处：farmui_full_v_40/
 *   swf.xml:33695 DefineFont3 fontAscent=20600/fontDescent=4300，按
 *   swf 库换算 (ascent/20)/1024（haxelib swf 3.4.0
 *   AnimateDynamicTextSymbol.hx:95，#128 同款通道）→ ascent 1.005859375em、
 *   descent 0.2099609375em。交叉验证：公开 Verdana hhea upem 2048/
 *   ascender 2060/descender -430，2060/2048=1.005859375、430/2048=
 *   0.2099609375——与 swf 逐位一致。基线 = 2+12×1.005859375 =
 *   **14.0703125**。
 * - Android 未修通道（issue 首选假设）：DeviceFonts.aliasOf 经 lime
 *   __copyFrom 共享 src face，ascender/descender 原样来自系统 CJK 字体；
 *   NotoSansCJK 公开度量 upem 1000/hhea ascender 1160/descender -288
 *   → 1.16em，基线 = 2+12×1.16 = 15.92，比原版低 1.85px@12px——方向与
 *   量级都吻合用户报告「靠下」。Android 真机字形光栅化属容器不可验证
 *   残差（见下）。
 * - eval/html5 未注册字体走兜底分支 ascent=size（TextEngine.hx:1085），
 *   基线 = 2+12 = 14，比原版高 0.07px——肉眼不可辨，非症状源（容器
 *   实测：探针 Probe2 输出 offsetY=2/ascent=12/baseline=14）。
 *
 * 期望值出处（CLAUDE.md 出处规则）——度量表每行两个权威：
 * - Verdana：farmui_full_v_40/swf.xml:33695（fontAscent=20600
 *   fontDescent=4300）→ 1.005859375/0.2099609375；交叉验证公开 Verdana
 *   hhea 2060/-430@upem2048（逐位一致）。
 * - SimSun：redUpBanner_v_2/swf.xml:2113（Fertilizer_v_7/swf.xml:5788
 *   同源）SimSun_12pt_st fontAscent=17600/fontDescent=2880 →
 *   0.859375/0.140625——#128 的同一张出处；「宋体」为 SimSun 的本地化
 *   族名（微软字体谱系，#128 头注「41 个 DefineEditText 全部用设备字体
 *   宋体」按此口径行修复），同值。
 * - 微软雅黑：redUpBanner_v_2/swf.xml:146（midAutumnWindow/swf.xml:10089
 *   同源）fontAscent=21680/fontDescent=5360 → 1.05859375/0.26171875。
 *   仓内权威三处皆 fontFlagsBold=true（内嵌字形粗体档），无同名 regular
 *   档在仓内 ——粗体档度量即本表唯一出处，regular 不另造值。「Microsoft
 *   YaHei」同源：stocks_v_2/swf.xml:1582 逐字同名同值。
 * - Arial：farmui_full_v_40/swf.xml:61732（WeekendPlugin_v_1 同源）
 *   fontAscent=18540/fontDescent=4340 → 0.9052734375/0.2119140625。
 * - SimHei：farmui_full_v_40/swf.xml:74337 fontAscent=17600/fontDescent=
 *   2880 → 0.859375/0.140625。
 * - embedFontA：main3_v_221/swf.xml:92142（Master2_v_142 同源）
 *   fontAscent=18540/fontDescent=4340 → 0.9052734375/0.2119140625。
 * 不在仓内 DefineFont3 出处的请求名（Times New Roman、Lucida Sans
 * Unicode 等）不入表——CLAUDE.md「规格里没有、legacy 里也推不出的行为
 * 不要自己设计」；flashMetrics 对它们返回 null。
 *
 * 别名通道换算期望值：Math.round(em × upem)。upem=2048 时表内全部 em
 * 比恰为 2048 分之整数（dyadic 分数）→ 乘积精确无量化误差，Verdana@
 * 2048 得 2060/-430 即公开 hhea 真值（出处即交叉验证本身）；upem=1000
 * （NotoSansCJK 公开度量）时量化误差 ≤0.0004em（1005.859375→1006），
 * 12px 下折 0.005px，远小于症状量级 1.85px——量化属可接受残差。
 *
 * 判据（几何收敛，导出不发明）：修复后 qui 按钮首行基线 == 原版公式值
 * 14.0703125（GUTTER 2 + 12×1.005859375）。
 * changed for #290：该判据只对拉丁文本成立——「接受」是纯中文，原版行
 * 度量用宋体（0.859375em，redUpBanner_v_2/swf.xml:2113），#137 遗留的
 * 「原版偏上 1.78px」矛盾正是这个模型差的证据（出处 issue #290 证据链，
 * (1.005859375−0.859375)×12=1.7578125≈1.78）。中文文本的几何收敛判据
 * 移到 test/shim/DeviceFontLinkTest.hx；本文件的按内容判据断言随之移除
 * （见 test_button_label_geometry_converges 头注），度量表/别名通道换算/
 * 格式通道写入面（range 覆盖、defaultTextFormat 真身、标脏、表外 no-op）
 * 的断言在 #290 下不变、原样保留。原 #137 判据原文：判据本体就是 floatEquals
 * 对原版公式值的断言，容差 1e-4 沿用 #128 验收口径（eval 上算术精确
 * 到二进制，容差纯防御浮点路径差）。锚点断言（tf.x=4/tf.y=3/tf.width=
 * 56/tf.height=25）出处 Label.as:57-71 逐字公式（width 64−4×2=56、
 * height max(25,textHeight)=25——textHeight 12px 单行恒小于 25），不是
 * 修复面、是防回归面：issue 已证这部分翻译逐字正确，本测试顺带钉死。
 *
 * 容器不可验证残差（issue #137 口径，此处标记不测试）：
 * - Android 真机字形光栅化（NotoSansCJK 的 CJK 字形本身笔画重心与
 *   Verdana+SimSun 拼排不同，度量对齐后仍可能有亚像素级观感差异）；
 * - node 探针/浏览器端逐像素渲染比对（容器无浏览器，渲染门禁归 CI
 *   web-smoke/画面比对链）；
 * - 皮肤九宫格渲染几何（#107 域，test/shim/Scale9SkinTest.hx 已覆盖）。
 * 本测试只钉纯逻辑与布局度量：表值、换算、写入面、首行 layoutGroup
 * 数值——openfl 实例当纯数据用（无舞台无渲染），同款先例
 * test/shim/HelpGuideWiringTest.hx。
 *
 * 载体顺序（忠实 WelcomeTaskWindow.init 原序）：先 width=64/height=25
 * （stage==null 时 width/height setter 只入队 setSize 到 RENDER 帧——
 * UIComponent.delayCall 节流），后 text="接受"（textChanged 直调
 * setSize——tf 按 _width=64 落定 56 宽）。探针实证逆序强放会得到
 * 8px 宽的伪影，不按原序的断言无意义。
 */
@:access(openfl.text.TextField)
@:access(openfl.text.TextFormat)
class DeviceFontMetricsTest {
	// ---- 期望值常量（出处见类头注）。字面量写死而非从被测 shim 引用——
	// 否则循环论证（test/shim/HelpGuideWiringTest.hx SIMSUN_ASCENT_EM 同款约定）
	static final VERDANA_ASCENT_EM:Float = 1.005859375; // 20600/20/1024（farmui_full_v_40/swf.xml:33695）
	static final VERDANA_DESCENT_EM:Float = 0.2099609375; // 4300/20/1024（同出处）
	static final SIMSUN_ASCENT_EM:Float = 0.859375; // 17600/20/1024（redUpBanner_v_2/swf.xml:2113）
	static final SIMSUN_DESCENT_EM:Float = 0.140625; // 2880/20/1024（同出处）
	static final YAHEI_ASCENT_EM:Float = 1.05859375; // 21680/20/1024（redUpBanner_v_2/swf.xml:146）
	static final YAHEI_DESCENT_EM:Float = 0.26171875; // 5360/20/1024（同出处）
	static final ARIAL_ASCENT_EM:Float = 0.9052734375; // 18540/20/1024（farmui_full_v_40/swf.xml:61732）
	static final ARIAL_DESCENT_EM:Float = 0.2119140625; // 4340/20/1024（同出处）

	public function new() {}

	// ---- 度量表（flashMetrics）——表驱动，逐行出处见类头注

	public function test_flash_metrics_table_lookup():Void {
		// [请求名, ascentEm, descentEm, 出处标注]
		var rows:Array<Dynamic> = [
			["Verdana", VERDANA_ASCENT_EM, VERDANA_DESCENT_EM, "farmui_full_v_40/swf.xml:33695"],
			["SimSun", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM, "redUpBanner_v_2/swf.xml:2113"],
			["宋体", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM, "同 SimSun（#128 口径的本地化族名）"],
			["微软雅黑", YAHEI_ASCENT_EM, YAHEI_DESCENT_EM, "redUpBanner_v_2/swf.xml:146"],
			["Microsoft YaHei", YAHEI_ASCENT_EM, YAHEI_DESCENT_EM, "stocks_v_2/swf.xml:1582"],
			["Arial", ARIAL_ASCENT_EM, ARIAL_DESCENT_EM, "farmui_full_v_40/swf.xml:61732"],
			["SimHei", SIMSUN_ASCENT_EM, SIMSUN_DESCENT_EM, "farmui_full_v_40/swf.xml:74337"],
			["embedFontA", ARIAL_ASCENT_EM, ARIAL_DESCENT_EM, "main3_v_221/swf.xml:92142"],
		];
		for (row in rows) {
			var face:String = row[0];
			var m = DeviceFontMetrics.flashMetrics(face);
			Assert.notNull(m, face + "：flashMetrics 须返回非 null（表内命中，出处 " + row[3] + "）");
			if (m != null) {
				Assert.floatEquals(row[1], m.ascentEm, 1e-9,
					face + "：ascentEm 须为仓内 DefineFont3 权威 em 比（" + row[3] + "，(ascent/20)/1024 换算）");
				Assert.floatEquals(row[2], m.descentEm, 1e-9,
					face + "：descentEm 须为仓内 DefineFont3 权威 em 比（" + row[3] + "）");
			}
		}
	}

	public function test_flash_metrics_unknown_face_returns_null():Void {
		// 仓内无任何 DefineFont3 出处的名字不入表（不发明度量）——
		// Times New Roman 与 Lucida Sans Unicode 虽在 DeviceFonts.ALIAS_NAMES
		// 里注册，但仓内 swf 无其度量出处，表按出处驱动不留位
		for (face in ["Times New Roman", "Lucida Sans Unicode", "Comic Sans MS"]) {
			Assert.isNull(DeviceFontMetrics.flashMetrics(face),
				face + "：仓内无 DefineFont3 出处，flashMetrics 须返回 null（不发明度量）");
		}
	}

	// ---- 别名通道换算（aliasAscender/aliasDescender）——表驱动

	public function test_alias_metrics_conversion():Void {
		// [请求名, srcUnitsPerEM, 期望 ascender, 期望 descender, 出处标注]
		// upem=2048 行：表内 em 比恰为 2048 分之整数（dyadic），乘积精确；
		// Verdana@2048 的 2060/-430 即公开 Verdana hhea 真值（交叉验证出处）
		var rows:Array<Dynamic> = [
			["Verdana", 2048, 2060, -430, "公开 Verdana hhea 真值（1.005859375×2048=2060.0 精确）"],
			["Verdana", 1000, 1006, -210, "NotoSansCJK upem=1000（公开度量）；1005.859375 量化入 Int 误差 0.0004em"],
			["SimSun", 2048, 1760, -288, "redUpBanner_v_2/swf.xml:2113 同值（0.859375×2048=1760.0 精确）"],
			["SimSun", 1000, 859, -141, "859.375 量化入 Int"],
			["微软雅黑", 2048, 2168, -536, "redUpBanner_v_2/swf.xml:146（1.05859375×2048=2168.0 精确）"],
			["Arial", 2048, 1854, -434, "farmui_full_v_40/swf.xml:61732（0.9052734375×2048=1854.0 精确）"],
			["embedFontA", 2048, 1854, -434, "main3_v_221/swf.xml:92142（同 Arial 值）"],
		];
		for (row in rows) {
			var face:String = row[0];
			var upem:Int = row[1];
			var asc = DeviceFontMetrics.aliasAscender(face, upem);
			var desc = DeviceFontMetrics.aliasDescender(face, upem);
			Assert.notNull(asc, face + "@" + upem + "：aliasAscender 表内命中须非 null");
			Assert.notNull(desc, face + "@" + upem + "：aliasDescender 表内命中须非 null");
			if (asc != null) {
				Assert.equals(row[2], asc,
					face + "@" + upem + "：ascender == round(ascentEm×upem)（" + row[4] + "）");
			}
			if (desc != null) {
				Assert.equals(row[3], desc,
					face + "@" + upem + "：descender == −round(descentEm×upem)，sfnt/lime 负值惯例（" + row[4] + "）");
			}
		}
	}

	public function test_alias_metrics_unknown_face_returns_null():Void {
		Assert.isNull(DeviceFontMetrics.aliasAscender("Comic Sans MS", 1000),
			"表外请求名：aliasAscender 须 null（别名维持 src 原度量，不发明）");
		Assert.isNull(DeviceFontMetrics.aliasDescender("Comic Sans MS", 1000),
			"表外请求名：aliasDescender 须 null");
	}

	// ---- 格式通道写入面（applyToTextField，#128 三坑面）

	// 防坑一/二：HTML 解析逐 range 各持一份 TextFormat（clone），必须全写；
	// 且写 defaultTextFormat 真身（__textFormat——getter 只回克隆）。逐 range
	// 按各自 font 名查表：异名异值的 range 各得各的表值——这同时钉「按名
	// 查表」语义（只写首 range 或只写同一常量的实现都过不去）
	public function test_apply_writes_all_ranges_and_default():Void {
		var tf = new TextField();
		tf.htmlText = '<font face="Verdana">ab</font><font face="微软雅黑">cd</font><font face="Comic Sans MS">ef</font>';
		var wrote = DeviceFontMetrics.applyToTextField(tf);
		Assert.isTrue(wrote, "applyToTextField 写入须返回 true");
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.equals(3, ranges.length, "前提：三段 face 产生三个 range（HTMLParser 按 face 切换起 range）");
		if (ranges.length == 3) {
			// 第一段 Verdana（farmui_full_v_40/swf.xml:33695）
			Assert.floatEquals(VERDANA_ASCENT_EM, ranges[0].format.__ascent, 1e-9,
				"range[0]（Verdana）：__ascent 按 Verdana 表值");
			Assert.floatEquals(VERDANA_DESCENT_EM, ranges[0].format.__descent, 1e-9,
				"range[0]（Verdana）：__descent 按 Verdana 表值");
			// 第二段 微软雅黑（redUpBanner_v_2/swf.xml:146）——值与 Verdana 不同，
			// 只有按 range 自身 font 名查表的实现才写得出
			Assert.floatEquals(YAHEI_ASCENT_EM, ranges[1].format.__ascent, 1e-9,
				"range[1]（微软雅黑）：__ascent 按雅黑表值（异名异值，钉按名查表）");
			Assert.floatEquals(YAHEI_DESCENT_EM, ranges[1].format.__descent, 1e-9,
				"range[1]（微软雅黑）：__descent 按雅黑表值");
			// 第三段 Comic Sans MS 表外——不发明度量，原样留 null
			Assert.isNull(ranges[2].format.__ascent,
				"range[2]（Comic Sans MS 表外）：__ascent 不动（不发明度量）");
		}
		// defaultTextFormat 真身：新建裸 TextField 的 __textFormat.font 是
		// openfl 平台默认 "Times New Roman"（仓内无出处、不入表）——本用例
		// 里它不动；qui 按钮场景的真身写入见 test_button_label_geometry
		Assert.isNull(tf.__textFormat.__ascent,
			"defaultTextFormat 真身 font=Times New Roman（openfl 默认）表外：__ascent 不动");
	}

	// 防坑三：写入后标 __layoutDirty 保证重排——已量测清脏的字段（eval 布局
	// 消费通道 TextField.__updateLayout 由脏位门控：openfl 9.5.2
	// TextField.hx:2362 入口判、:2386 清位）写完须再脏，否则布局组留着
	// 旧结果。漏标脏的实现本用例过不去
	public function test_apply_marks_layout_dirty_after_layout_consumed():Void {
		var tf = new TextField();
		tf.defaultTextFormat = new openfl.text.TextFormat("Verdana", 12);
		tf.text = "接受";
		tf.__updateLayout();
		Assert.isFalse(tf.__layoutDirty, "前提：量测后脏位已清（TextField.__updateLayout :2386 清位）");
		DeviceFontMetrics.applyToTextField(tf);
		Assert.isTrue(tf.__layoutDirty,
			"applyToTextField 写入后须标 __layoutDirty 保证重排（issue #128 同款坑，漏标则已量测布局留着兜底结果）");
	}

	// 全字段无一名命中 → 不写入、不标脏、返回 false（不动即不重排，
	// 无凭空重排开销）
	public function test_apply_unknown_face_no_op():Void {
		var tf = new TextField();
		tf.text = "abc"; // 裸 text 走 ranges[0].format == __textFormat（"Times New Roman" 表外）
		tf.__updateLayout();
		Assert.isFalse(tf.__layoutDirty, "前提：量测后脏位已清");
		var wrote = DeviceFontMetrics.applyToTextField(tf);
		Assert.isFalse(wrote, "全表外字段：applyToTextField 须返回 false（未写入任何东西）");
		Assert.isNull(tf.__textFormat.__ascent, "全表外字段：__ascent 不动");
		Assert.isFalse(tf.__layoutDirty, "全表外字段：不标脏（无写入即无重排开销）");
	}

	// ---- 几何收敛探针（label 几何，判据导出不发明——出处与推导见类头注）

	// qui 按钮标签几何：忠实 WelcomeTaskWindow.init 原序建按钮（width=64 →
	// height=25 → text="接受"），applyToTextField 后首行 layoutGroup 的
	// ascent/descent/offsetY/基线须收敛到原版公式值。皮肤几何不在此重复
	// 断言（#107 域）
	// changed for #290: 「接受」是纯中文，原版行度量用宋体（0.859375em）而非
	// Verdana——#137 遗留矛盾「原版偏上 1.78px」的模型化解（出处 issue #290
	// 证据链：(1.005859375−0.859375)×12=1.7578125≈1.78）。原 ascent/descent/
	// 基线 14.0703125/height 15 四条 Verdana 公式断言已被本单模型否证，
	// 按 write-tests 规矩从本测试移除（不再断言旧行为）；新的按内容收敛
	// 判据（含本按钮同形的 12px「接受」宋体几何）在
	// test/shim/DeviceFontLinkTest.hx 的 test_geometry_converges_per_content。
	// 本测试保留的面：翻译层锚点（tf.x/y/width/height——Label.as:57-71 防
	// 回归）、单 range 结构前提、格式通道写入与 GUTTER offsetY（这些在
	// #290 下不变）。
	public function test_button_label_geometry_converges():Void {
		// 测试卫生（夹具重置，非修复面、非翻译行为变更）：Style.getButtonFormat()
		// 是懒建共享单例（Style.as:196-203 / src/com/qzone/qui/styles/Style.hx:135-141），
		// 忠实翻译的 winButton 构造器会把 param10 缺省 null 写进它的 font
		// （legacy/decompiled/main3_v_221/scripts/common/view/window/AddButtonWindow.as:126-137
		// 原版同款，src 侧逐字照抄不可改）——全量套件中 AddButtonWindowTest 先注册
		// 先跑（test_addButton_creates_button_into_cache 两次 addButton 均缺省
		// param10），跑到本测试时单例 font 已是 null，按钮格式经 defaultTextFormat
		// 拷贝落 openfl 默认 "Times New Roman"（表外名），与 test_apply_unknown_face_no_op
		// 的裸字段不可区分、无实现可两全。本测试的判据钉的是「未污染首建按钮」
		// 的原版几何（font=Verdana，Style.fontFace 初值出处 Style.as:80/Style.hx:80，
		// issue #137 现象面即新手引导链的首建 WelcomeTaskWindow 按钮）——毒化是
		// 套件顺序 artifact，不是被测对象。置 null 强制下次 getButtonFormat() 按
		// 初值懒建（不动其他字段的残留写入：color/size/bold 一并回初值）
		@:privateAccess Style.buttonTextFormat = null;
		var button = new Button();
		// 忠实原序（探针实证逆序强放得到 8px 宽伪影）：
		// width/height setter 在 stage==null 时入队 setSize，text 的
		// textChanged 直调 setSize 落定 tf 几何
		button.width = 64;
		button.height = 25;
		button.text = "接受";
		var tf = button.textField;
		// 锚点断言（Label.as:57-71 逐字公式的防回归面，非修复面）：
		// paddingH=4（Style.buttonPaddingH，Button.as 构造器）、paddingV=3
		Assert.equals(4, tf.x, "锚点：tf.x == paddingH（Style.buttonPaddingH=4）");
		Assert.equals(3, tf.y, "锚点：tf.y == paddingV（Button.as paddingV=3）");
		Assert.equals(56, tf.width, "锚点：tf.width == 64−2×4=56（Label.as:57-71）");
		Assert.equals(25, tf.height, "锚点：tf.height == max(25,textHeight)=25（12px 单行 textHeight 恒小于 25）");
		// 前提：单 range 覆盖全串（htmlText 无标签，HTMLParser 直赋
		// __textFormat 为 range format——裸文本 ranges[0].format 与
		// __textFormat 同引用）
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.equals(1, ranges.length, "前提：qui 按钮标签 htmlText 无标签，单 range");
		if (ranges.length == 1) {
			Assert.isTrue(ranges[0].format == tf.__textFormat,
				"前提：无标签 htmlText 的 range format 与 __textFormat 同引用（HTMLParser 直赋路径）");
		}
		// 应用补偿：applyToTextField 按 font=Verdana（Style.getButtonFormat
		// 经 merge 进 __textFormat）查表写入
		var wrote = DeviceFontMetrics.applyToTextField(tf);
		Assert.isTrue(wrote, "applyToTextField 对 Verdana 标签须写入（返回 true）");
		tf.__updateLayout();
		var groups = tf.__textEngine.layoutGroups;
		Assert.isTrue(groups != null && groups.length > 0, "布局后须有 layoutGroup（首行断言前提）");
		if (groups != null && groups.length > 0) {
			var first = groups[0];
			// changed for #290: 纯中文「接受」的原版行度量是宋体（见本方法头注），
			// 原「ascent 12×1.005859375/descent 12×0.2099609375/基线 14.0703125/
			// height 15」四条 Verdana 公式断言已移除；按内容的收敛判据在
			// DeviceFontLinkTest.test_geometry_converges_per_content。这里只留
			// #290 下不变的 GUTTER 结构锚。
			Assert.equals(2, first.offsetY, "首行 offsetY == GUTTER(2)（openfl TextEngine.hx:41，与 Flash 同构为 issue 已证事实）");
		}
	}
}
