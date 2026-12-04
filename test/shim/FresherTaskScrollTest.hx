package shim;

import haxe.Json;
import openfl.display.MovieClip;
import openfl.text.TextField;
import openfl.text.TextFormat;
import sys.io.File;
import utest.Assert;

/**
 * shim.FresherTaskWiring 的滚动不变量钉板（issue #136 review-impl round 2
 * 驳回点，implement 阶段补；**注册待 write-tests 阶段**——test/ 既有文件
 * append-only，TestMain.hx 注册行只能由 write-tests 轮补，lessons #8/#1403
 * 条目先例；本文件由 implement 的 /tmp harness 单跑验证）。
 *
 * 为什么单独钉滚动（FresherTaskWiringTest 照不到的失败形态）：修复后说明
 * 字段文本溢出字段高（折行让 1 行变 2/3 行），openfl 9.5.2 的 htmlText 置位
 * 把 caret 放到文末（TextField.hx:2603-2604 __isHTML 分支），此后每次
 * __updateLayout 收尾都 setSelection(__selectionIndex, __caretIndex)
 * （TextField.hx:2388）→ __updateScrollV 把 scrollV 滚到 caret 行
 * （:2509-2557）→ Canvas/DOM/Cairo 三后端的 `group.lineIndex < scrollV - 1`
 * 跳过条件把首行整行跳过——「只显示一段」变成「缺首行」，用户报告在全部
 * 11 个任务上照样成立。node 真实流探针（html5 define 集编译 +
 * AnimateLibrary.loadFromBytes + Assets.registerLibrary("task_v_2")，走
 * new Task1()..Task11() → SymbolClass.bind → attach → FresherTaskWiring
 * 真实链）实测：无 caret 归零的实现 11 个说明字段 scrollV 全 2。
 * 这个坑随重写出生（未接线时单行 textHeight 25 ≤ height-4，__updateScrollV
 * 早退 scrollV 恒 1）——与「range 洞随重写出生」同族，必须与重写同包落地。
 *
 * 为什么必须按 swf 库真实实例化路径建字段（eval 可测的前提）：
 * FresherTaskWiringTest 的 makeField 只设 multiline/wordWrap/htmlText，
 * 行高只有 ascent+descent 兜底 17px/行——3 行 textHeight 51 ≤ 69.75-4
 * 不溢出，__updateScrollV 早退，滚动陷阱在 eval 上永远不现形。真实路径
 * （haxelib swf 3.4.0 AnimateDynamicTextSymbol.__createObject:53-166）
 * 多两步：① width/height 按 DefineEditText bounds（twips/20）；②
 * defaultTextFormat 带 leading = swf.xml leading/20（说明字段 160/20=8），
 * 先于 htmlText 设置——HTMLParser 的 range format 从 defaultTextFormat 出，
 * leading 随行高进布局：行高 25px（ascent 14 + descent 14*0.185 + leading 8，
 * SimSun 设备字体不内嵌、eval/html5/android 同走 TextEngine.hx:1085 兜底
 * 度量，#128 已证），3 行 textHeight 67（25+25+25-8，末行 leading 不计
 * textHeight）> 69.75-4，溢出成立、滚动陷阱现形。本测试逐字复刻该次序。
 *
 * 断言面（review 原文「接线后断言 scrollV == 1 且 bottomScrollV == numLines
 * （每行都落在渲染可见带内）」）：scrollV == 1 = 首行不被跳过的机器面；
 * bottomScrollV == numLines = 末行也在可见带内（bottomScrollV 算术出处
 * TextEngine.hx:1941 起：cid12 从 scrollV=1 累 25+25+25-8（末行 leading
 * 补偿）= 67 ≤ 69.75-4 全行容纳 → 3 == numLines；2 行字段 25+25-8=42
 * > 45-4 的边界分支 ret=i+1=2 == numLines）。外加 caretIndex == 0 的
 * 机制面（滚动陷阱的成因归零）与二次布局稳定性（每次 __updateLayout 都
 * 重放 setSelection(caret)，caret 不归 0 时渲染帧随时再滚走）。
 *
 * 字段几何字面量出处（fixture task-fields.json 无 bounds/leading 键，
 * 按 swf.xml 逐字段抄录，twips/20）：legacy/decompiled/task_v_2/swf.xml
 * 各 DefineEditTextTag 的 <bounds> ——说明字段宽 362.25（cid16 370.1，
 * Xmax 7442/Xmin 40）、高 69.75（3 行：Ymax 1355/Ymin -40）或 45.0（2 行：
 * Ymax 860/Ymin -40）；leading 说明字段全 "160"（/20=8）、任务名 "40"
 * （/20=2）；fontHeight 全 280（/20=14 号）。
 */
@:access(openfl.text.TextField)
class FresherTaskScrollTest {
	static final FIXTURE:String = "test/fixtures/task-fields.json";

	// 11 个说明字段的 swf 几何账（cid → [width, height]）：出处见类头注末段，
	// 逐字段 swf.xml bounds 抄录（twips/20）。cid12 = issue 点名的 task1 场面
	//（3 行 69.75）；cid45 = 2 行代表（45.0）
	static final DESC_GEOMETRY:Array<Array<Dynamic>> = [
		[12, 362.25, 69.75], [16, 370.1, 69.75],
		[21, 362.25, 45.0], [26, 362.25, 45.0], [31, 362.25, 45.0],
		[36, 362.25, 45.0], [41, 362.25, 69.75], [45, 362.25, 45.0],
		[49, 362.25, 45.0], [53, 362.25, 69.75], [56, 362.25, 69.75]
	];

	static var fixtureCache:Dynamic = null;

	public function new() {}

	private static function fixture():Dynamic {
		if (fixtureCache == null) {
			fixtureCache = Json.parse(File.getContent(FIXTURE));
		}
		return fixtureCache;
	}

	private static function fieldSpec(cid:Int):Dynamic {
		return Reflect.field(Reflect.field(fixture(), "fields"), Std.string(cid));
	}

	/**
	 * 按 swf 库真实实例化路径建字段（AnimateDynamicTextSymbol.__createObject
	 * :53-166 的次序逐字复刻，why 见类头注）：width/height 按 swf bounds →
	 * multiline/wordWrap → defaultTextFormat（size=fontHeight/20=14、
	 * leading=swf.xml leading/20；说明字段 8、任务名 2）→ htmlText。
	 * leading 是滚动陷阱在 eval 现形的决定性参数：没有它行高 17px/行不溢出，
	 * __updateScrollV 早退、scrollV 恒 1，断言变恒真摆设。
	 */
	private function makeRealField(cid:Int):TextField {
		var spec:Dynamic = fieldSpec(cid);
		var geo = null;
		for (entry in DESC_GEOMETRY) {
			if (Std.int(entry[0]) == cid) {
				geo = entry;
				break;
			}
		}
		var w:Float = (geo != null) ? cast geo[1] : 162.75;
		var h:Float = (geo != null) ? cast geo[2] : 20.25;
		var tf = new TextField();
		tf.width = w;
		tf.height = h;
		tf.multiline = spec.multiline == true;
		tf.wordWrap = spec.wordWrap == true;
		var fmt = new TextFormat();
		fmt.size = 14;
		// leading 出处 swf.xml 各字段 DefineEditTextTag leading="160"（说明）/
		// "40"（任务名）/20；swf 库 :157 同款除法（Std.int(leading / 20)）
		fmt.leading = (Std.int(spec.sbrCount) > 0) ? 8 : 2;
		tf.defaultTextFormat = fmt;
		tf.htmlText = spec.html;
		return tf;
	}

	/**
	 * 滚动不变量断言组（review 点名两断言 + 机制面 + 稳定性）：scrollV == 1
	 * （首行不被 Canvas/DOM/Cairo 的 lineIndex < scrollV-1 跳过）、
	 * bottomScrollV == numLines（末行在可见带内——每行都落在渲染可见带）、
	 * caretIndex == 0（陷阱成因归零）、二次布局后全部仍成立（每次布局重放
	 * setSelection(caret)，不归 0 渲染帧随时再滚走）。
	 */
	private function assertScrollInvariant(tf:TextField, cid:Int, label:String):Void {
		var lines = tf.numLines;
		Assert.equals(1, tf.scrollV,
			label + "：scrollV == 1（首行不被渲染跳过——htmlText 置位 caret 落文末，"
			+ "布局重放 setSelection 把 scrollV 滚到 caret 行，归零前实测全字段 scrollV=2 缺首行）");
		Assert.equals(lines, tf.bottomScrollV,
			label + "：bottomScrollV == numLines(" + lines + ")（每行都落在渲染可见带内——"
			+ "bottomScrollV 算术 TextEngine.hx:1941 起，末行 leading 补偿后 3 行 67 ≤ 69.75-4 / 2 行边界 i+1）");
		Assert.equals(0, tf.__caretIndex,
			label + "：caretIndex == 0（滚动陷阱成因——TextField.hx:2603 把 caret 放文末；"
			+ "Flash 不随 htmlText 自动滚动，接线必须归零）");
		// 二次布局稳定性：渲染帧的每次量测/渲染都触发 __updateLayout 并重放
		// setSelection(caret)——caret 不归 0 时首帧渲染自身就会把 scrollV 推走，
		// 没有任何逃逸路径（review 原文）
		tf.__layoutDirty = true;
		tf.numLines;
		Assert.equals(1, tf.scrollV, label + "：二次布局后 scrollV 仍 == 1");
		Assert.equals(lines, tf.bottomScrollV, label + "：二次布局后 bottomScrollV 仍 == numLines");
	}

	/**
	 * 前提/对照组（对修复前后都绿，钉住滚动陷阱的存在条件）：真实几何下
	 * ① htmlText 置位确实把 caret 放到文末（openfl 9.5.2 TextField.hx:2603——
	 * 若上游修复此行为本断言先红，caret 归零变冗余须重审）；② 未接线的
	 * cid12 单行不溢出（textHeight 25 ≤ 69.75-4），scrollV 恒 1——滚动陷阱
	 * **随重写出生**（折行后 3 行 67 > 65.75 才溢出），与「range 洞随重写
	 * 出生」同族，证明 caret 归零必须与重写同包。
	 * 出处：openfl 9.5.2 TextField.hx:2603-2604（caret 置位）/ :2513-2515
	 * （textHeight ≤ height-4 早退）；行高兜底 TextEngine.hx:1085。
	 */
	public function test_htmlText_caret_and_unwired_scroll_premises() {
		var tf = makeRealField(12);
		Assert.isTrue(tf.__caretIndex > 0,
			"htmlText 置位把 caret 放到文末（openfl 9.5.2 现状；上游若改此行为本断言先红，caret 归零须重审）");
		Assert.equals(1, tf.numLines, "未接线的 cid12 单行（sbr 未被解析，FresherTaskWiringTest 对照组同款前提）");
		tf.numLines;
		Assert.equals(1, tf.scrollV,
			"未接线时 scrollV 恒 1：单行 textHeight 25 ≤ 69.75-4 不溢出，__updateScrollV 早退——"
			+ "滚动陷阱随重写出生（3 行 67 > 65.75），caret 归零必须与重写同包");
	}

	/**
	 * review 点名的 cid12 主钉板（task1，issue 原文的场面）：swf 实际 bounds
	 * 362.25×69.75 真实几何下走接线，scrollV == 1 且 bottomScrollV == numLines
	 * == 3——修复前（无 caret 归零）实测 scrollV=2、首行「作物成熟后，要及时
	 * 收获，点击收获按钮，收获地」整行被三后端跳过，「描述文字没有显示完全」
	 * 从单行截尾变成缺首行，验收目标不达。
	 */
	public function test_attach_cid12_scroll_stays_at_top() {
		var root = new MovieClip();
		var tf = makeRealField(12);
		root.addChild(tf);
		FresherTaskWiring.attach(root);
		Assert.equals(3, tf.numLines, "cid12 折成 3 行（滚动断言的行数前提）");
		assertScrollInvariant(tf, 12, "cid12（task1，362.25×69.75 真实几何）");
	}

	/**
	 * review 点名的 2 行代表 cid45（swf bounds 362.25×45，leading 8）：
	 * textHeight 42 > 45-4 边界溢出（maxScrollV=2），接线后 scrollV == 1 且
	 * bottomScrollV == numLines == 2（bottomScrollV 边界分支 ret=i+1，算术
	 * 出处 TextEngine.hx:1963）。
	 */
	public function test_attach_cid45_two_line_scroll_stays_at_top() {
		var root = new MovieClip();
		var tf = makeRealField(45);
		root.addChild(tf);
		FresherTaskWiring.attach(root);
		Assert.equals(2, tf.numLines, "cid45 折成 2 行（滚动断言的行数前提）");
		assertScrollInvariant(tf, 45, "cid45（2 行字段，362.25×45 真实几何）");
	}

	/**
	 * 影响面全账（review 探针实测的失败面就是「11 个字段全 scrollV=2」）：
	 * 11 个说明字段按各自 swf bounds 真实几何走接线，逐个断言滚动不变量——
	 * 只修 cid12、漏其余 10 个的残缺实现在此红。几何账（宽/高/leading）
	 * 出处 swf.xml 各字段 bounds 与 leading 属性（类头注末段）。
	 */
	public function test_attach_all_description_fields_scroll_invariant() {
		var root = new MovieClip();
		var tfs = new Array<TextField>();
		var cids = new Array<Int>();
		for (entry in DESC_GEOMETRY) {
			var cid = Std.int(entry[0]);
			var tf = makeRealField(cid);
			root.addChild(tf);
			tfs.push(tf);
			cids.push(cid);
		}
		FresherTaskWiring.attach(root);
		for (i in 0...tfs.length) {
			var cid = cids[i];
			var expectLines = Std.int(fieldSpec(cid).sbrCount) + 1;
			Assert.equals(expectLines, tfs[i].numLines,
				"cid " + cid + " 折行数 == sbr 数+1（滚动断言的行数前提）");
			assertScrollInvariant(tfs[i], cid, "cid " + cid + "（真实几何全账）");
		}
	}

	/**
	 * 任务名字段（无 sbr、单行、不溢出）走接线后滚动语义不变：scrollV == 1、
	 * bottomScrollV == 1——caret 归零对不溢出的字段是无操作等价（Flash 对
	 * 单行不溢出字段 scrollV 本就恒 1），防止归零误伤无 sbr 字段。
	 * 出处：swf.xml cid 9 bounds（162.75×20.25）、leading="40"；单行
	 * textHeight 17+2=19 ≤ 20.25-4 不溢出。
	 */
	public function test_attach_title_field_scroll_unchanged() {
		var root = new MovieClip();
		var tf = makeRealField(9);
		root.addChild(tf);
		FresherTaskWiring.attach(root);
		Assert.equals(1, tf.numLines, "任务名字段保持单行");
		Assert.equals(1, tf.scrollV, "任务名字段 scrollV 恒 1（不溢出，归零无行为改变）");
		Assert.equals(1, tf.bottomScrollV, "任务名字段 bottomScrollV == numLines == 1");
	}
}
