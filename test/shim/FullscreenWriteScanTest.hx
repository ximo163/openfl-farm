package shim;

import support.SrcScan;
import sys.io.File;
import utest.Assert;

/**
 * src/ 全树「禁写 .fullscreen / .displayState」源码扫描门（// issue #533）。
 *
 * 被测是什么：不是运行时行为，是**源码形状**——src/ 下所有 .hx 去掉注释
 * 以后，不得有任何对 `.fullscreen` 或 `.displayState` 的赋值（// issue #533
 * 测试节原文）。原版没有此约束（桌面 Flash 无沉浸式全屏概念），属 shim 平台
 * 胶水的防回归面，出处一律标 // issue #533。
 *
 * 为什么需要这道门：#461 给 KeyboardRestoreRuntime.restore() 加的恢复动作是
 * 「翻转恢复」——window.fullscreen 先赋 false 再赋 true。#533 实测证伪了它的
 * 必要性：键盘弹出/收起全程窗口尺寸不变（2272×1080）、系统导航栏一直隐藏，
 * 它要修的黑边只在实体键盘按键后出现、加不加它每次都在；而它每次执行都让
 * 系统状态栏露出 0.1~0.5 秒（模拟器六段录屏六次三闪——输入框失焦时画面顶部
 * 闪一下）。#533 删掉的就是这两行赋值，症状只在 android 真机/模拟器可见
 *（容器无 android 运行时），将来谁想「顺手把恢复动作加回来」，源码扫描是
 * 它在仓库里唯一的机器面（ProjectXmlGlCacheGuardTest 同款「读文件、不读
 * 渲染」的冻结型守卫思路）。基线（本测试写入时）全树恰两笔命中：restore()
 * 的翻转两腿；#533 修复后转绿。
 *
 * 机制与纪律：去注释（stripComments）、读盘+去注释缓存（strippedFile）、
 * tokenize、全树枚举（srcFiles）用 test/support/SrcScan.hx 共享单份（#526
 * 建；handbook/architecture/test-tree-gates.md「给新扫描测试的纪律」：机制
 * 共享，不写 per-test 拷贝），「什么算对属性赋值」是 test 私有判式，钉在本
 * 类。eval 上逐字符处理大文本极慢（全树 strip 是分钟级，#526 实测），先用
 * 原生 indexOf 对原文粗筛（注释/字符串里的字样也一起过筛，由精查消化），
 * 只对命中的少数文件去注释 + tokenize。
 *
 * 归 implement / 真机验收、不进本测试的面：KeyboardRestoreRuntime 接线本体
 *（触发判定、日志行、remapToWindow、宽限期、容错——#533 全保留；三类与
 * 其测试一条不许动：#483 要复用「输入何时结束」判定）；「失焦时状态栏不再
 * 露出」按 issue 验收节由 Claude 在模拟器录屏复测，不阻塞合并。
 */
class FullscreenWriteScanTest {

	/** 受禁属性名（// issue #533：.fullscreen 或 .displayState——openfl
	 * Stage.displayState 的 setter 底下就是写 window.fullscreen，两条
	 * 语法路由一起封）。 */
	static var BANNED_PROPS:Array<String> = ["fullscreen", "displayState"];

	// 「对受禁属性赋值」判形（test 私有判式）：三连 token——sym(".") +
	// word(受禁属性名) + sym("=")。「只匹配赋值、不匹配 == 比较」
	//（// issue #533 测试节原文）由 tokenize 的复合符合并天然保证：== / !=
	// 落在单枚 sym("==") / sym("!=") 上，到不了 sym("=")；+= 这类复合赋值
	// 对 Bool/enum 属性在 Haxe 里编不过，不在门面。字符串字面量整体是一枚
	// str token、串内容不拆 word——诊断文本里出现 "fullscreen" 不误报；
	// set_fullscreen 这类定义名是含下划线的单枚 word，也不误中。
	static function propWritesIn(stripped:String):Array<{prop:String, line:Int}> {
		var toks = SrcScan.tokenize(stripped);
		var hits:Array<{prop:String, line:Int}> = [];
		for (i in 0...toks.length) {
			var t = toks[i];
			if (i == 0 || t.kind != "word" || BANNED_PROPS.indexOf(t.val) < 0) {
				continue;
			}
			var prev = toks[i - 1];
			if (prev.kind != "sym" || prev.val != ".") {
				continue;
			}
			if (i + 1 >= toks.length) {
				continue;
			}
			var next = toks[i + 1];
			if (next.kind == "sym" && next.val == "=") {
				hits.push({prop: t.val, line: t.line});
			}
		}
		return hits;
	}

	// 粗筛：原文（未去注释）里连属性名都不提的文件，不必做逐字符的去注释
	// 精查。token 命中 ⇒ 剥后文本含该 word ⇒ 原文必含同名子串（剥注释只
	// 删注释段、不拆代码字），粗筛不漏；反向多筛进来的注释/字符串字样由
	// 去注释 + tokenize 精查消化
	static function mentionsBannedProp(raw:String):Bool {
		for (prop in BANNED_PROPS) {
			if (raw.indexOf(prop) >= 0) {
				return true;
			}
		}
		return false;
	}

	// 失败报告用：剥后文本第 line 行去首尾空白。stripComments 保留换行，
	// 剥后行号与源文件一致（SrcScan 类头契约）
	static function lineTextOf(stripped:String, line:Int):String {
		var lines = stripped.split("\n");
		var idx = line - 1;
		var text = idx >= 0 && idx < lines.length ? lines[idx] : "";
		return StringTools.trim(text);
	}

	public function new() {}

	// 「扫描到的文件数为 0 时判失败，避免路径写错却显示通过」（// issue
	// #533 测试节原文）：srcFiles() 枚举 src/ 全树（含 mc/wild，基线千量级），
	// 0 件说明扫描根路径坏了，主断言会空转假绿
	public function test_scanned_file_count_nonzero() {
		var count = SrcScan.srcFiles().length;
		Assert.isTrue(count > 0,
			"src/ 下一个 .hx 都没枚举到（" + count + " 件）——扫描路径写错时主断言会假绿，判失败（// issue #533）");
	}

	// 主断言（// issue #533 测试节原文）：「src/ 下所有 .hx 去掉注释以后，
	// 没有任何对 .fullscreen 或 .displayState 的赋值」。基线上恰命中
	// KeyboardRestoreRuntime.restore() 的翻转恢复两腿（window.fullscreen =
	// false / = true，#461 引入、#533 删的就是它），修复后全树零命中转绿
	public function test_stripped_src_has_no_fullscreen_or_displaystate_assignment() {
		var hits:Array<String> = [];
		for (path in SrcScan.srcFiles()) {
			if (!mentionsBannedProp(File.getContent(path))) {
				continue;
			}
			var stripped = SrcScan.strippedFile(path);
			for (hit in propWritesIn(stripped)) {
				hits.push(path + ":" + hit.line + "  " + lineTextOf(stripped, hit.line));
			}
		}
		Assert.isTrue(hits.length == 0,
			"src/ 去注释后不得有对 .fullscreen/.displayState 的赋值（// issue #533："
			+ "翻转恢复 window.fullscreen 每次执行都让系统状态栏露出 0.1~0.5 秒、且消不掉"
			+ "实体键盘黑边——恢复动作本不需要，不要加回来）。命中 " + hits.length + " 笔：\n"
			+ hits.join("\n"));
	}

	// 判形单元钉（表驱动）：什么算/不算「对属性赋值」。「只匹配赋值、不匹配
	// == 比较」出自 // issue #533 测试节原文；其余判形边角是判式的自然语义，
	// 钉住防止未来改判式时静默放宽/收紧（合成片段走与真实扫描同一管道：
	// stripComments → tokenize → 三连 token）
	public function test_matcher_flags_assignment_only_not_comparison_or_read() {
		var cases:Array<{name:String, code:String, expect:Int}> = [
			{
				name: "点号属性直接赋值命中（#461 翻转恢复 false 腿的真实形态）",
				code: "window.fullscreen = false;",
				expect: 1
			},
			{
				name: "无空格赋值同样命中",
				code: "window.fullscreen=true;",
				expect: 1
			},
			{
				name: "赋值号换行再写同样命中",
				code: "window.fullscreen\n\t= true;",
				expect: 1
			},
			{
				name: "== 比较不算赋值（issue 原文：只匹配赋值不匹配 == 比较）",
				code: "if (window.fullscreen == true) {}",
				expect: 0
			},
			{
				name: "!= 比较不算赋值（复合符号整体一枚 sym）",
				code: "if (window.fullscreen != true) {}",
				expect: 0
			},
			{
				name: "只读访问不算赋值",
				code: "var fs:Bool = window.fullscreen;",
				expect: 0
			},
			{
				name: ".displayState 赋值同样命中（openfl 另一条写全屏路由）",
				code: "stage.displayState = FULL_SCREEN;",
				expect: 1
			},
			{
				name: "更长属性名（.fullscreenFoo）不算",
				code: "x.fullscreenFoo = 1;",
				expect: 0
			},
			{
				name: "无点号前缀的局部变量不算",
				code: "var fullscreen = true;",
				expect: 0
			},
			{
				name: "注释里的赋值不算（先去注释再匹配）",
				code: "// window.fullscreen = false;",
				expect: 0
			},
			{
				name: "字符串字面量里的字样不算（str token 整体不拆 word）",
				code: "var s = \"window.fullscreen = false\";",
				expect: 0
			}
		];
		for (c in cases) {
			var got = propWritesIn(SrcScan.stripComments(c.code)).length;
			Assert.equals(c.expect, got, c.name + "（// issue #533）");
		}
	}
}
