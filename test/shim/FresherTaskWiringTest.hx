package shim;

import haxe.Json;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.text.TextField;
import sys.io.File;
import utest.Assert;

/**
 * shim.FresherTaskWiring 的 sbr 软换行 + range 簿记补洞契约（issue #136
 * write-tests 阶段，对 throw stub 失败）。
 *
 * 被测是谁：task_v_2 库（fresherTask，nc_data.php:39）任务插图符号的
 * DefineEditText 文字接线——WelcomeTaskWindow.setData/rslCallBack 经
 * Utils.getMaterial("task"+id) 反射构造 Task1..Task11（src/Task1.hx 等），
 * SymbolClass.bind 挂时间轴；修复落点在 SymbolClass.attach 按
 * libraryId=="task_v_2" 调 FresherTaskWiring.attach（bind 成功的同步点，
 * 早于 WelcomeTaskWindow.hx:144 的 this._res.height 首个量测——issue #136
 * 实例化路径查证；requestClass 对编译期已注册类短路，首只异步库拉起与
 * rslCallBack 再构都汇到同一 attach）。
 *
 * 根因（issue #136 已查证，openfl 9.5.2 源码行号在 haxelib openfl/9,5,2）：
 * - A（sbr）：说明字段的 htmlText 含 <sbr />（全库 16 处、仅 task_v_2.swf 命中），
 *   Flash 把它当软换行折行（char#12 的 45 字排 3 行）；openfl HTMLParser 只认
 *   <br>（:18 正则 /<br\s*\/?>/gi、:165-277 的 switch 无 sbr 分支），<sbr />
 *   作为不认识的开标签仍被 push 进 tagStack（:279-280），其后所有闭合标签因
 *   栈顶失配被 :118-124 continue 忽略——全文排成一行（14px×45 字 ≈ 630px 溢出
 *   362px 字段宽），视觉上只剩片段。
 * - B（次生坑）：重写 sbr 后 </p> 闭合恢复生效，HTMLParser :131-136 关 </p> 时
 *   向文本追 "\n" 但不 push 覆盖该段的 TextFormatRange——段尾换行落入 range
 *   空洞，TextEngine 布局循环 range 耗尽即 "You found a bug in OpenFL's text
 *   code!" 告警 + 中断（TextEngine.hx:1184-1188/:1272-1275），文字尾部丢失。
 *   所以补洞必须和重写同包落地（#65 同法，HelpGuideWiring.repairTextRanges）。
 *
 * 断言面（issue #136 要做什么 2 原文四点）：char#12 走接线后——① TextEngine
 * 行数 == 3（Flash sbr 折行语义）；② 末 range.end == text.length；③ 全文 45 字
 * 逐字保留（对比 legacy/decompiled/task_v_2/texts/12.txt）；④ 不触发
 * "You found a bug" 路径的 range 空洞（range 全覆盖：无缝 + 末 range 达文末）。
 * 对照断言：未接线的字段保持破态（行数 == 1 / 段尾洞在）——该对照例对修复前后
 * 都绿，钉住「洞确实在、修复有对象」（HelpGuideWiringTest 修复前提前例同款
 * 护栏：openfl 升级若补上 sbr 分支，这里先红，wiring 变冗余）。
 *
 * 期望值出处：
 * - fixture test/fixtures/task-fields.json：legacy/decompiled/task_v_2/swf.xml
 *   的 22 条 DefineEditTextTag（11 任务名 #0099ff + 11 说明 #333333，characterID
 *   9/12/14/16/19/21/25/26/30/31/35/36/40/41/44/45/48/49/52/53/55/56）的
 *   initialText/属性全集；plainText 与 legacy/decompiled/task_v_2/texts/<cid>.txt
 *   逐字一致（生成时交叉验证 0 差）；foldedText = 修复后期望 text（<sbr /> 折成
 *   \n + openfl HTMLParser :131-136 关 </p> 追的段尾 \n——Flash 段落同语义）；
 *   任务符号挂载账 = DefineSpriteTag spriteId 13/18/59/24/29/34/39/43/47/51/54
 *   （task1..task11）subTags PlaceObject2 直挂两字段（无嵌套 sprite、无
 *   DefineButton2——四态 walk 纯防御）。
 * - char#12 字面常量（CID12_PLAIN）：legacy/decompiled/task_v_2/texts/12.txt
 *   逐字 45 字；折行/行内容字面常量按 swf.xml char#12 initialText 的两处
 *   <sbr /> 位置 + eval 探针实证（openfl 9.5.2 语义：getLineText 含行尾 \n、
 *   numLines 不计文末空行组 TextEngine.hx:696-700）。
 * - 5 range + 强调串 bold/#cc0000：openfl 9.5.2 HTMLParser 逐 range 各持一份
 *   format（<b>/<font color> 各起一份）；「不动文字内容与格式的其余部分」
 *   （issue #136 要做什么 1）的钉板——改设 text 而非 htmlText 的实现会塌成
 *   单 range、格式全丢，在此红。
 * - issue 原文数字：3 行、45 字、16 处、11 张（说明字段）、362×70px（char#12
 *   bounds，溢出账不进断言——布局几何归 implement 的 node 探针与 CI）。
 *
 * 接线面（SymbolClass.attach 的 libraryId 闸与「早于量测」时点）eval 无库
 * （test.hxml 无 -lib swf）不可单测，归 implement + CI——RefreshButtonTest
 * 「显示面/挂载归 implement 的显示面 + CI 场景对拍，不进单测」同款口径。
 *
 * stub 阶段失败点：FresherTaskWiring.attach 是 throw stub，凡走接线的用例全红；
 * fixture 账与未接线对照两例对 stub 前后都绿（前提钉板）。
 */
@:access(openfl.text.TextField)
class FresherTaskWiringTest {
	// legacy/decompiled/task_v_2/swf.xml 提取产物（见类头注出处节）：22 字段
	// HTML/属性/期望折行文本 + task1..task11 挂载账。相对仓库根解析（haxe
	// test.hxml 的运行目录），HelpGuideWiringTest 同款约定
	static final FIXTURE:String = "test/fixtures/task-fields.json";

	// char#12 全文 45 字：legacy/decompiled/task_v_2/texts/12.txt 逐字（issue
	// #136 断言 3「全文 45 字逐字保留」的对照物）。字面量锚在 fixture 之外独立
	// 钉死，防 fixture 自身提取错（fixture 的 plainText 生成同源，此常量是冗余
	// 校验面）
	static final CID12_PLAIN:String = "作物成熟后，要及时收获，点击收获按钮，收获地中成熟的作物吧。（收获按钮在屏幕下方操作栏中）";
	// char#12 修复后期望 text：两处 <sbr /> 折成 \n（swf.xml char#12 段「收获地
	// <sbr />中」「操作栏<sbr />中」）+ 段尾 </p> 追的 \n，45+3 == 48 字（openfl
	// 9.5.2 HTMLParser :39/:131-136，eval 探针实证）
	static final CID12_FOLDED:String = "作物成熟后，要及时收获，点击收获按钮，收获地\n中成熟的作物吧。（收获按钮在屏幕下方操作栏\n中）\n";
	// char#12 三行的可见内容（Flash sbr 折行语义下每行落在哪些字——issue 原文
	// 「3 行全显」的画面账；行内容由 getLineText 取（含行尾 \n，剥掉比））
	static final CID12_LINES:Array<String> = [
		"作物成熟后，要及时收获，点击收获按钮，收获地",
		"中成熟的作物吧。（收获按钮在屏幕下方操作栏",
		"中）"
	];
	// char#9 任务名（task1「任务：收获成熟的作物」）修复后期望 text：10 字 +
	// 段尾 \n == 11（无 sbr，① 不动；段尾洞由 ② 补）。出处 texts/9.txt +
	// HTMLParser :131-136
	static final CID9_FOLDED:String = "任务：收获成熟的作物\n";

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

	// 按 fixture 建字段：multiline 先于 htmlText 置位（HTMLParser 只在
	// multiline 下折 <br>/追段尾 \n——洞与折行才有形，HelpGuideWiringTest
	// makeField 同款次序）；wordWrap=false 照 swf 属性（char#12 wordWrap=
	// "false"——溢出 362px 字段宽而非自动换行，正是用户看到的「只剩片段」）
	private function makeField(cid:Int):TextField {
		var spec:Dynamic = fieldSpec(cid);
		var tf = new TextField();
		tf.multiline = spec.multiline == true;
		tf.wordWrap = spec.wordWrap == true;
		tf.htmlText = spec.html;
		return tf;
	}

	/**
	 * 按 fixture 挂载账建任务符号实例：task_v_2 实际形态是任务名/说明两个字段
	 * 直挂在符号 MovieClip 上（DefineSpriteTag subTags PlaceObject2，无嵌套
	 * sprite），返回两字段的引用供断言。
	 */
	private function makeTaskSymbol(name:String):{symbol:MovieClip, title:TextField, description:TextField} {
		var task:Dynamic = Reflect.field(Reflect.field(fixture(), "tasks"), name);
		var mc = new MovieClip();
		var title = makeField(Std.int(Reflect.field(task, "title")));
		var description = makeField(Std.int(Reflect.field(task, "description")));
		mc.addChild(title);
		mc.addChild(description);
		return {symbol: mc, title: title, description: description};
	}

	// ---- 断言辅助（issue #136 断言面四点的可复用面）

	private function lastRangeEnd(tf:TextField):Int {
		var ranges = tf.__textEngine.textFormatRanges;
		return ranges[ranges.length - 1].end;
	}

	private function textLength(tf:TextField):Int {
		return tf.__textEngine.text.length;
	}

	/**
	 * issue 断言 ②④：range 全覆盖——range 表非空、逐段与前段末无缝（HTMLParser
	 * 产物顺序无缝，唯一的洞是文末换行）、末 range end == text.length。末 range
	 * 不达文末即 TextEngine.hx:1184-1188/:1272-1275 的 "You found a bug" 告警
	 * 路径（range 耗尽、文字尾部丢失），断言 ④「不触发」的机器面。
	 */
	private function assertCovered(tf:TextField, label:String):Void {
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.isTrue(ranges != null && ranges.length > 0, label + "：range 表非空");
		if (ranges != null && ranges.length > 0) {
			var pos = 0;
			for (i in 0...ranges.length) {
				Assert.equals(pos, ranges[i].start,
					label + "：range[" + i + "] 起点与前段末无缝（HTMLParser 产物无缝，"
					+ "洞只在文末——中段起洞即布局断字）");
				pos = ranges[i].end;
			}
			Assert.equals(textLength(tf), lastRangeEnd(tf),
				label + "：末 range end 须补到 text.length（issue #136 断言 ②；"
				+ "HTMLParser 关 </p> 追 \\n 不入 range 是洞源，#65 同法补洞）");
		}
	}

	/**
	 * issue 断言 ①③：折行后期望 text 逐字 == foldedText（sbr→\n + 段尾 \n）、
	 * 行数 == sbr 数 + 1（每处 sbr 折一行，段尾空行不计入 numLines——openfl
	 * 9.5.2 TextEngine.hx:696-700 末空组跳过，Flash 同语义），外加全覆盖。
	 */
	private function assertFolded(tf:TextField, cid:Int, label:String):Void {
		var spec:Dynamic = fieldSpec(cid);
		Assert.equals(Std.string(spec.foldedText), tf.__textEngine.text,
			label + "：折行后期望 text（<sbr /> 按软换行折 \\n + 段尾 \\n，fixture 全账）");
		Assert.equals(Std.int(spec.sbrCount) + 1, tf.numLines,
			label + "：行数 == sbr 数(" + Std.int(spec.sbrCount) + ") + 1（Flash sbr 折行语义，issue #136 断言 ①）");
		assertCovered(tf, label);
	}

	// getLineText 含行尾 \n（openfl 9.5.2 substring 到下一行首）——可见行内容
	// 剥掉行尾换行再比
	private function visibleLine(tf:TextField, lineIndex:Int):String {
		var line = tf.getLineText(lineIndex);
		return StringTools.endsWith(line, "\n") ? line.substr(0, line.length - 1) : line;
	}

	// ---- fixture 账与前提（修复存在的前提钉板）：对 stub 前后都绿

	/**
	 * fixture 必须与 issue #136 影响面账逐项一致：22 条 DefineEditText（11 任务
	 * 名 #0099ff + 11 说明 #333333；issue 原文「11 张 DefineEditText」指 11 张
	 * 带 sbr 的说明字段）、16 处 <sbr /> 全在 11 张说明字段、唯一形态小写带空格
	 * 的 <sbr />、全部 multiline=true + wordWrap=false（折行前提 + 溢出而非自动
	 * 换行）、task1..task11 挂载账齐（title/description 各一）。
	 * 出处：legacy/decompiled/task_v_2/swf.xml DefineEditTextTag 22 条 +
	 * DefineSpriteTag 13/18/59/24/29/34/39/43/47/51/54 subTags；issue #136
	 * 影响面「全库 grep &lt;sbr 16 处、只在 task_v_2.swf 命中」。
	 */
	public function test_fixture_account_matches_issue() {
		var fix = fixture();
		var fields:Dynamic = Reflect.field(fix, "fields");
		var fieldKeys = Reflect.fields(fields);
		Assert.equals(22, fieldKeys.length,
			"task_v_2.swf 全部 22 个 DefineEditText（11 任务名 + 11 说明）");
		Assert.equals("<sbr />", Std.string(Reflect.field(fix, "sbrForm")),
			"swf 里 sbr 的唯一形态（小写、斜杠前空格——issue「大小写按 swf 实际形态核对」）");
		var tasks:Dynamic = Reflect.field(fix, "tasks");
		var taskKeys = Reflect.fields(tasks);
		Assert.equals(11, taskKeys.length, "task1..task11 十一个任务符号");
		var totalSbr = 0;
		var sbrFields = 0;
		for (key in fieldKeys) {
			var spec:Dynamic = Reflect.field(fields, key);
			var html:String = spec.html;
			// 每字段的 sbr 计数只数 <sbr /> 形态；大小写不敏感的总数与之相等
			// ⇒ 不存在其他拼写/大小写形态
			Assert.equals(Std.int(spec.sbrCount), html.split("<sbr />").length - 1,
				"cid " + key + " 的 sbr 计数与 <sbr /> 形态出现数一致");
			Assert.equals(Std.int(spec.sbrCount),
				html.toUpperCase().split("SBR").length - 1,
				"cid " + key + " 除 <sbr /> 外无其他 sbr 拼写/大小写形态（全库唯一形态）");
			Assert.isTrue(spec.multiline == true && spec.wordWrap == false,
				"cid " + key + " multiline=true + wordWrap=false（HTMLParser 只在 multiline 下折行；"
				+ "wordWrap=false 才是溢出截断的破态前提）");
			totalSbr += Std.int(spec.sbrCount);
			if (Std.int(spec.sbrCount) > 0) sbrFields++;
		}
		Assert.equals(16, totalSbr, "全库 <sbr /> 共 16 处（issue 影响面查证原文）");
		Assert.equals(11, sbrFields, "带 sbr 的字段恰 11 张（11 个任务的说明字段全带）");
		// 挂载账：每任务名无 sbr、每说明带 sbr，成对齐全
		for (name in taskKeys) {
			var task:Dynamic = Reflect.field(tasks, name);
			var title:Dynamic = Reflect.field(fields, Std.string(Reflect.field(task, "title")));
			var desc:Dynamic = Reflect.field(fields, Std.string(Reflect.field(task, "description")));
			Assert.equals(0, Std.int(title.sbrCount), name + " 任务名字段无 sbr（① 不动它）");
			Assert.isTrue(Std.int(desc.sbrCount) > 0, name + " 说明字段带 sbr（issue「11 张」所指）");
		}
		// char#12 的 fixture 文本与独立字面锚逐字一致（45 字，texts/12.txt 同源）
		Assert.equals(CID12_PLAIN, Std.string(fieldSpec(12).plainText),
			"char#12 plainText 与 CID12_PLAIN 字面锚逐字一致（texts/12.txt）");
	}

	/**
	 * 修复前提/对照组（对修复前后都绿，钉住修复有对象）：char#12 原文直喂
	 * htmlText、不走接线——openfl 9.5.2 把全文排成一行：无任何换行、numLines
	 * == 1（issue 根因探针实证「value 45 字全保留但无任何换行」）；且今天
	 * **无洞**（</font></p> 被 sbr 压栈失配吞掉，段尾换行根本没进来——洞是
	 * 重写后才出生的，所以补洞必须和重写同包落地）。任务名字段（cid 9）的段
	 * 尾洞今天就在（</p> 闭合未被打断、换行已追而 range 未盖）——② 的另一半
	 * 对象。openfl 升级若补上 sbr 分支，本例先红：wiring 变冗余，须重审
	 * （HelpGuideWiringTest 修复前提例同款护栏）。
	 * 出处：openfl 9.5.2 HTMLParser.hx:18（<br> 正则）/ :165-277（switch 无
	 * sbr）/ :279-280（不认识的开标签照入栈）/ :118-124（栈顶失配吞闭合）/
	 * :131-136（</p> 追 \n 不入 range）；issue #136 根因节。
	 */
	public function test_unwired_fields_stay_broken() {
		var desc = makeField(12);
		Assert.equals(-1, desc.__textEngine.text.indexOf("\n"),
			"未接线的说明字段无任何换行（HTMLParser 无 sbr 分支，<sbr /> 被当不认识的开标签）");
		Assert.equals(1, desc.numLines,
			"未接线的说明字段全文一行（14px×45 字 ≈ 630px 溢出 362px 字段宽——用户报告「只显示其中一段」的机器面）");
		Assert.equals(CID12_PLAIN, desc.__textEngine.text,
			"45 字全保留但无换行（issue 根因探针实证原文——内容不丢，丢的是折行）");
		Assert.equals(textLength(desc), lastRangeEnd(desc),
			"未接线时**无洞**：</font></p> 被 sbr 栈顶失配吞掉、段尾换行没进来——"
			+ "洞随重写出生（</p> 恢复生效），补洞必须与重写同包（issue 次生坑）");
		var title = makeField(9);
		Assert.equals(1, title.numLines, "未接线的任务名字段单行");
		Assert.isTrue(lastRangeEnd(title) < textLength(title),
			"任务名字段的段尾洞今天就在（</p> 换行已追、range 未盖——#65 形洞，"
			+ "无 sbr 也须走 ② 补洞）");
	}

	// ---- 断言面主钉板（对 stub 红：attach throw）

	/**
	 * issue #136 的点名用例（要做什么 2 原文四点全落）：task1 符号树走接线后，
	 * char#12 说明字段——①numLines == 3（Flash sbr 折行语义，issue 原文
	 * 「3 行」）；②末 range.end == text.length；③45 字逐字保留（texts/12.txt）；
	 * ④range 全覆盖（不触发 "You found a bug" 的空洞）。外加三行可见内容
	 * （getLineText，原版 3 行画面账）与格式不动（<b> 红 #cc0000 强调串的
	 * range 在重写后仍在——重设 text 而非 htmlText 的实现塌成单 range，在此红）。
	 */
	public function test_attach_folds_cid12_to_three_flash_lines() {
		var root = new MovieClip();
		var task = makeTaskSymbol("task1");
		root.addChild(task.symbol);
		FresherTaskWiring.attach(root);
		var desc = task.description;
		Assert.equals(3, desc.numLines,
			"char#12 折成 3 行（两处 <sbr />；issue 原文「3 行」+断言 ①）");
		Assert.equals(48, textLength(desc),
			"折行后 text 长度 45+2 折行+1 段尾 == 48（HTMLParser :39 折 <br/>、:131-136 段尾）");
		Assert.equals(CID12_FOLDED, desc.__textEngine.text,
			"折行后期望 text 逐字（折点在「收获地」「操作栏」后——swf.xml char#12 两处 <sbr />）");
		Assert.equals(CID12_PLAIN, StringTools.replace(desc.__textEngine.text, "\n", ""),
			"剥换行后全文 45 字逐字保留（issue 断言 ③，对比 texts/12.txt）");
		for (i in 0...CID12_LINES.length) {
			Assert.equals(CID12_LINES[i], visibleLine(desc, i),
				"第 " + (i + 1) + " 行可见内容（原版 3 行全显的画面账）");
		}
		assertCovered(desc, "char#12");
		// 格式不动（issue 要做什么 1「不动文字内容与格式的其余部分」）：openfl
		// 9.5.2 HTMLParser 逐 range 各持一份 format——5 段 = 前文/红粗「收获」
		// ×2/前文/尾段，两处强调串的 bold+#cc0000 保留
		var ranges = desc.__textEngine.textFormatRanges;
		Assert.equals(5, ranges.length,
			"折行后仍 5 个 format range（HTMLParser 逐段一份；改设 text 的实现塌成单 range）");
		Assert.isTrue(ranges[1].format.bold == true && ranges[1].format.color == 0xCC0000,
			"range[1]（红粗「收获」）bold+#cc0000 保留（swf.xml char#12 <font color=\"#cc0000\"><b>）");
		Assert.isTrue(ranges[3].format.bold == true && ranges[3].format.color == 0xCC0000,
			"range[3]（第二处红粗「收获」）bold+#cc0000 保留");
	}

	/**
	 * 无 sbr 字段走接线：①不动文字（任务名与未接线对照字段逐字一致），②段尾
	 * 洞补上（末 range end == text.length——任务名字段的洞今天就存在，见
	 * test_unwired_fields_stay_broken）。单行语义不变（numLines == 1：段尾空
	 * 行不计入，openfl 9.5.2 TextEngine.hx:696-700）。
	 * 出处：texts/9.txt（「任务：收获成熟的作物」10 字）；HTMLParser :131-136
	 * 段尾 \n；补洞 #65 同法（HelpGuideWiring.repairTextRanges）。
	 */
	public function test_attach_repairs_title_field_paragraph_hole() {
		var root = new MovieClip();
		var task = makeTaskSymbol("task1");
		root.addChild(task.symbol);
		var control = makeField(9);
		FresherTaskWiring.attach(root);
		var title = task.title;
		Assert.equals(CID9_FOLDED, title.__textEngine.text,
			"任务名字段 text 不变（无 sbr，① 不动文字：10 字 + 段尾 \\n）");
		Assert.equals(control.text, title.text,
			"① 对无 sbr 字段零内容改动（与未接线对照字段逐字一致）");
		Assert.equals(1, title.numLines, "任务名字段保持单行");
		assertCovered(title, "char#9 任务名");
	}

	/**
	 * walk 可达性（issue 要做什么 1「遍历实例显示树（含 SimpleButton 四态
	 * 子树，#77 先例）」）：嵌套容器两层下的字段、SimpleButton up/over/down/
	 * hitTest 四态子 sprite 里的字段都要修到。task_v_2 实际无 DefineButton2
	 * （swf.xml 0 条），四态遍历是 issue 点名的防御面——只在容器上递归的
	 * walk 到按钮就停（#77 盲区一：SimpleButton 不是 DisplayObjectContainer）。
	 */
	public function test_attach_walks_nested_containers_and_button_states() {
		var root = new MovieClip();
		// 嵌套两层容器里的说明字段（cid 45，1 处 sbr → 2 行）
		var outer = new MovieClip();
		var inner = new MovieClip();
		inner.addChild(makeField(45));
		outer.addChild(inner);
		root.addChild(outer);
		// 四态各挂一张真说明字段（真按钮 hitTest 无文字，这里全挂钉遍历面）
		var buttonTfs = new Array<TextField>();
		var buttonCids = [12, 16, 21, 26];
		var btn = new SimpleButton();
		var holders = [new Sprite(), new Sprite(), new Sprite(), new Sprite()];
		for (i in 0...4) {
			var tf = makeField(buttonCids[i]);
			holders[i].addChild(tf);
			buttonTfs.push(tf);
		}
		btn.upState = holders[0];
		btn.overState = holders[1];
		btn.downState = holders[2];
		btn.hitTestState = holders[3];
		root.addChild(btn);
		FresherTaskWiring.attach(root);
		var nested = cast(inner.getChildAt(0), TextField);
		assertFolded(nested, 45, "嵌套两层容器里的 cid 45");
		for (i in 0...buttonTfs.length) {
			assertFolded(buttonTfs[i], buttonCids[i],
				"SimpleButton 四态里的 cid " + buttonCids[i] + "（walk 盲区一：到按钮不能停）");
		}
	}

	/**
	 * walk 健壮性（cpp null 安全同款门，#37/#63 家族；#77 先例同款钉法）：
	 * 默认构造的 SimpleButton（upState 是裸 DisplayObject 非容器、over/down
	 * 为 null、hitTest 裸件）与无文字态按钮在树上不得让 walk 抛错，同层正常
	 * 字段仍须修到。
	 */
	public function test_walk_tolerates_degenerate_buttons() {
		var root = new MovieClip();
		var page = new MovieClip();
		root.addChild(page);
		page.addChild(new SimpleButton());
		var textless = new SimpleButton();
		textless.upState = new Sprite();
		textless.overState = new Sprite();
		textless.downState = new Sprite();
		textless.hitTestState = new Sprite();
		page.addChild(textless);
		var tf = makeField(31);
		page.addChild(tf);
		FresherTaskWiring.attach(root);
		assertFolded(tf, 31, "缺文字/缺态按钮旁的 cid 31");
	}

	/**
	 * 幂等（HelpGuideWiring「重复跑幂等」同款要求）：attach 跑两遍不得叠加
	 * 折行（重写读的是当前 htmlText——第一遍后源串里 sbr 已换成 <br/>，第二
	 * 遍条件不命中；补洞对已达文末的 range 也是 no-op）。翻车形态：对 text
	 * 直接追加 \n 的实现第二遍会再折一遍、行数翻倍，在此红。
	 */
	public function test_attach_is_idempotent() {
		var root = new MovieClip();
		var task = makeTaskSymbol("task1");
		root.addChild(task.symbol);
		FresherTaskWiring.attach(root);
		FresherTaskWiring.attach(root);
		Assert.equals(CID12_FOLDED, task.description.__textEngine.text,
			"第二遍后 char#12 text 不变（不叠加折行）");
		Assert.equals(3, task.description.numLines, "第二遍后行数仍 3");
		assertCovered(task.description, "char#12（第二遍后）");
		assertCovered(task.title, "char#9（第二遍后）");
	}

	/**
	 * 无空格拼写 <sbr/> 同折（issue 要做什么 1① 点名「<sbr />/<sbr/>」两种
	 * 写法；swf 实际只有带空格形态——fixture 账已钉，无空格是实现的容错面）。
	 * char#12 原文把两处 <sbr /> 换写成 <sbr/> 喂进字段，走接线后折行结果与
	 * 带空格形态逐字一致。
	 */
	public function test_no_space_sbr_spelling_folds_the_same() {
		var root = new MovieClip();
		var tf = new TextField();
		tf.multiline = true;
		tf.htmlText = StringTools.replace(Std.string(fieldSpec(12).html), "<sbr />", "<sbr/>");
		root.addChild(tf);
		FresherTaskWiring.attach(root);
		Assert.equals(CID12_FOLDED, tf.__textEngine.text, "<sbr/> 无空格形态折行结果与 <sbr /> 一致");
		Assert.equals(3, tf.numLines, "<sbr/> 无空格形态行数仍 3");
		assertCovered(tf, "char#12（无空格形态）");
	}

	/**
	 * 影响面全账钉板（issue 修复范围＝fresherTask 库整库，不限 char#12）：按
	 * fixture 挂载账把 task1..task11 十一个符号全挂一棵树，走接线后 22 个字段
	 * 逐个断言——期望 text 逐字 == foldedText、行数 == sbr 数+1（2 或 3 行）、
	 * range 全覆盖。11 张说明字段全带 sbr（16 处），任务名字段全带段尾洞，一
	 * 遍走完；「只修走接线的 sbr 字段、漏同树任务名」之类的残缺实现在此红。
	 * 出处：fixture 全账（swf.xml 22 条 DefineEditText + 11 符号挂载）；期望值
	 * 语义 eval 探针实证（openfl 9.5.2 HTMLParser/TextEngine）。
	 */
	public function test_full_task_sweep_all_symbols_fold_and_cover() {
		var root = new MovieClip();
		var tfs = new Array<TextField>();
		var cids = new Array<Int>();
		var tasks:Dynamic = Reflect.field(fixture(), "tasks");
		for (name in ["task1", "task2", "task3", "task4", "task5", "task6", "task7", "task8", "task9", "task10", "task11"]) {
			var task = makeTaskSymbol(name);
			root.addChild(task.symbol);
			tfs.push(task.title);
			cids.push(Std.parseInt(Std.string(Reflect.field(Reflect.field(tasks, name), "title"))));
			tfs.push(task.description);
			cids.push(Std.parseInt(Std.string(Reflect.field(Reflect.field(tasks, name), "description"))));
		}
		Assert.equals(22, tfs.length, "11 符号 ×（任务名+说明）== 22 字段（fixture 全账回归锚）");
		FresherTaskWiring.attach(root);
		for (i in 0...tfs.length) {
			assertFolded(tfs[i], cids[i], "全账 cid " + cids[i]);
		}
	}
}
