package shim;

import haxe.Json;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import openfl.text.TextFormat;
import sys.io.File;
import utest.Assert;

/**
 * shim.HelpGuideWiring 的 range 补洞契约（issue #77 write-tests 阶段，对带
 * 盲区的现行实现失败）。#65/#75 已把修复挂上（LocalSwfLoader.attachContent
 * libraryId=="help" → attach，attach 时刻对树走一遍修复），真机
 * 2026-11-25 复验收口：
 * 41 个 DefineEditText 仍全部告警「You found a bug in OpenFL's text code!」，
 * 修复在真实加载流一条都没生效——本文件钉 issue #77 点名的两个盲区：
 *
 * - 盲区一（修复方向 1，代码级实锤）：repairTextRanges 只递归
 *   DisplayObjectContainer，SimpleButton 不是容器，walk 到按钮就停——
 *   9 个字段（下一页 5/7/9、上一页 25/27/29、我明白了 76/78/80）埋在
 *   DefineButton2 的 up/over/down 状态子 sprite 里，真例化真参与布局
 *   （swf 库 AnimateButtonSymbol.__createObject 经 SimpleButton.__constructor
 *   静态钩子建四态子件，openfl 9.5.2 SimpleButton.hx 构造器消费钩子；原版
 *   Flash 里按钮文字就是渲染的——#65 教训条「9 个死符号」系误判），
 *   永远修不到。修复方向：遇 SimpleButton 特判，遍历
 *   upState/overState/downState/hitTestState（是容器就继续走）。
 * - 盲区二（修复方向 2，真机证据指向）：attachContent 回调时刻树上还没
 *   有这些字段（真机 41 条 = 修复在真实流一条未生效），修复必须改到
 *   「attach 后第一个 ENTER_FRAME」重放一次再自摘（一次性监听）。
 *
 * 期望值出处（CLAUDE.md 出处规则）：
 * - 41 个字段的 HTML 原文/属性与挂载账：test/fixtures/help-fields.json，
 *   由 legacy/decompiled/help/swf.xml 提取——DefineEditTextTag initialText
 *   （41 条）、DefineSpriteTag 21/45/64/74/94 的 PlaceObject2（32 条页直挂）、
 *   DefineButton2Tag 11/30/82/98 的 BUTTONRECORD buttonStateUp/Over/Down
 *   （9 条状态字段，各按钮三态各一份）。issue #77 的字段账（32+9=41、
 *   显示/空白的 range 分界）即此文件，测试期望值一律以它为准。
 * - 洞源：openfl 9.5.2 openfl/text/_internal/HTMLParser.hx 关闭 </p> 追
 *   "\n" 不入任何 range（help 41 字段全是 <p>…</p><p></p> 双段形态）；
 *   告警位 openfl/text/_internal/TextEngine.hx setFormattedPositions/
 *   placeFormattedText（range 耗尽即告警 break）。issue #77 验收原文的断言
 *   面「最后 range end == text.length」即补洞后的不变式，本文件全部断言
 *   都是对它（控制组见 test_fixture_* 的天然覆盖行）。
 * - 一次性重放：issue #77 修复方向 2（「重放一次再自摘」原文）；驱动面
 *   定在 attach 收到的 content 上（LocalSwfLoader.attachContent 传进来的
 *   就是 content 根时间轴；真机帧相位 Stage.__processPhase 是
 *   ENTER_FRAME 派发 → __enterFrame 时间轴推进 → render 布局，重放落在
 *   首帧渲染前，覆盖 attach 时刻还不存在的挂载）。
 *
 * 载体：openfl 实例当纯数据用（无舞台无渲染——TextField 的 htmlText 解析
 * 是纯字符串处理，range 表即解析产物；SimpleButton 四态是普通字段），同款
 * 先例 test/help0316_fla/MainTimelineTest.hx（空实例钉字段）；ENTER_FRAME
 * 用 EventDispatcher 内存监听表手动派发，同款先例 FrameTimerTest 的
 * FakeStage。node 真实流测试（LocalSwfLoader 加载真库、真帧推进、
 * console.warn 0 命中——issue 验收 1「不许再用探针手工触发 textWidth 代替
 * 真实流」）与真机复验按 issue 走 implement 阶段 + owner。
 *
 * issue #128 追加面（help 引导文字垂直对齐，#115 用户报告拆出）：help.swf
 * 的 41 个 DefineEditText 全用设备字体宋体——font 标签
 * fontFlagsHasLayout="false"（legacy/decompiled/help/swf.xml:1212 fontID 2），
 * SWF 里没有 ascent/descent 数据；swf 库只在字体符号内嵌时才写
 * format.__ascent（haxelib swf 3.4.0 AnimateDynamicTextSymbol.hx:95），设备
 * 字体不带字形进导出，运行时 __ascent 恒 null → openfl 9.5.2 TextEngine
 * ascent 解析链（TextEngine.hx:1071-1085 与 :753-772 同构）落兜底
 * ascent=size、descent=size*0.185（:1085/:772），而原版 Flash 用设备字体
 * 自身度量——16px 标题基线低 2.25px、14px 按钮字低 1.97px（issue #128
 * 误差量化）。期望值出处：
 * - 常量 ascent=0.859375em、descent=0.140625em：仓内同套 SimSun 字形且
 *   带 layout 的 DefineFont3 标签（legacy/decompiled/redUpBanner_v_2/
 *   swf.xml:2113、Fertilizer_v_7/swf.xml:5788，fontAscent=17600
 *   fontDescent=2880 fontLeading=0）按 swf 库自己的换算
 *   ((ascent/20)/1024)（AnimateDynamicTextSymbol.hx:95）得出，原版制作链
 *   度量归一的仓内权威出处（issue #128 §根因 5）。
 * - 布局断言面：每个 textFormatRange 的 format 与 defaultTextFormat 都须
 *   写入（issue #128 修法节「HTML 解析逐 range 各持一份，必须全改」——
 *   TextFormat.clone 只拷非 null 字段，这里读的是字段内部持有的
 *   __textFormat 而非 getter 克隆）；触发布局后首行 layoutGroup ascent ==
 *   fontHeight/20×0.859375（TextEngine.hx:1073 消费 __ascent、
 *   alignBaseline :1301 归一 maxAscent 落 layoutGroup；fontHeight 是 swf
 *   单位 twips，fixture help-fields.json 逐字段在账，容器扫描已证
 *   fontHeight/20 与 html 的 size 属性逐字段一致）。
 * - 修复时机与 range 补洞同轨（issue #128 修法节「attach 时刻 +
 *   ENTER_FRAME 一次性重放」，且「写入后把字段标 __layoutDirty 保证
 *   重排」），晚挂载重放面与 #77 盲区二同型。attach 时点与 dirty
 *   标位各有专门用例（review round 1 缺口一/二）：不派发帧直接断言
 *   （test_metrics_written_at_attach_time_without_frame_dispatch——只在
 *   重放写度量的实现过不去）与量测清脏后再验重排
 *   （test_metrics_write_marks_layout_dirty_after_layout_consumed——
 *   漏标 __layoutDirty 的实现过不去）。
 */
@:access(openfl.text.TextField)
@:access(openfl.text.TextFormat)
class HelpGuideWiringTest {
	// legacy/decompiled/help/swf.xml 的提取产物（见类头注出处节）：41 字段
	// HTML + 挂载账。fixture 相对仓库根（haxe test.hxml 的运行目录）解析，
	// TimelineSpecTest 的同款约定
	static final FIXTURE:String = "test/fixtures/help-fields.json";

	// fixture 的页次序（sprite 21/45/64/74/94 = page1..page5 的放置序）
	static final PAGE_ORDER:Array<Int> = [21, 45, 64, 74, 94];
	// 按钮状态键（BUTTONRECORD 里挂文字的三态）：AnimateButtonSymbol.
	// __constructor 经 SimpleButton.__constructor 钩子写四态，openfl SimpleButton
	// 的公共属性落点名即 upState/overState/downState/hitTestState——文字只在
	// up/over/down 三态（hitTest 是纯 shape，单独处理见 buildHelpTree）
	static final STATE_ORDER:Array<String> = ["up", "over", "down"];

	// issue #128 期望值常量（出处见类头注追加面）：仓内 SimSun_12pt_st
	// DefineFont3 fontAscent=17600/fontDescent=2880（redUpBanner_v_2/swf.xml:
	// 2113）按 swf 库换算 (ascent/20)/1024 → 0.859375/0.140625。em 比常量在
	// 测试里字面量写死而非从被测 shim 引用——否则循环论证
	static final SIMSUN_ASCENT_EM:Float = 0.859375;
	static final SIMSUN_DESCENT_EM:Float = 0.140625;

	static var fixtureCache:Dynamic = null;

	// buildHelpTree 最近一次调用产出的实例→cid 平行账（见该方法内注）
	private var treeCids:Array<Int> = [];

	public function new() {}

	private static function fixture():Dynamic {
		if (fixtureCache == null) {
			fixtureCache = Json.parse(File.getContent(FIXTURE));
		}
		return fixtureCache;
	}

	// 按 fixture 里该 cid 的 DefineEditText 属性建字段（multiline 先于
	// htmlText 置位：HTMLParser 只在 multiline 下追段尾 "\n"，洞才有形）
	private function makeField(cid:Int):TextField {
		var spec:Dynamic = Reflect.field(Reflect.field(fixture(), "fields"), Std.string(cid));
		var tf = new TextField();
		tf.multiline = spec.multiline == true;
		tf.htmlText = spec.html;
		return tf;
	}

	// issue #77 验收原文的断言面：树上每个 TextField 的最后一个 range 的
	// end 补到 text.length
	private function lastRangeEnd(tf:TextField):Int {
		var ranges = tf.__textEngine.textFormatRanges;
		return ranges[ranges.length - 1].end;
	}

	private function textLength(tf:TextField):Int {
		return tf.__textEngine.text.length;
	}

	private function assertCovered(tf:TextField, label:String):Void {
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.isTrue(ranges != null && ranges.length > 0, label + "：range 表非空");
		if (ranges != null && ranges.length > 0) {
			Assert.equals(textLength(tf), lastRangeEnd(tf),
				label + "：末 range end 须补到 text.length（issue #77 验收原文；"
				+ "HTMLParser 关闭 </p> 追 \\n 不入 range 是洞源）");
		}
	}

	// ---- issue #128（垂直对齐，期望值出处见类头注追加面）的断言辅助

	/**
	 * 该字段每个 textFormatRange 的 format 与内部持有的 defaultTextFormat
	 * （__textFormat——getter 只回克隆，断言真身才测到实现写没写）都须带上
	 * 宋体度量常量。逐 range 断言的出处：issue #128 修法节原文「HTML 解析
	 * 逐 range 各持一份，必须全改」。
	 */
	private function assertMetricsWritten(tf:TextField, label:String):Void {
		var engine = tf.__textEngine;
		var ranges = engine.textFormatRanges;
		Assert.isTrue(ranges != null && ranges.length > 0, label + "：range 表非空（metrics 断言前提）");
		if (ranges != null) {
			for (i in 0...ranges.length) {
				var fmt = ranges[i].format;
				Assert.floatEquals(SIMSUN_ASCENT_EM, fmt.__ascent, 1e-9,
					label + "：range[" + i + "] __ascent 须为宋体 em 比常量"
					+ "（redUpBanner_v_2/swf.xml:2113 fontAscent=17600 按 swf 库"
					+ " AnimateDynamicTextSymbol.hx:95 换算；洞源 help/swf.xml:1212 无 layout）");
				Assert.floatEquals(SIMSUN_DESCENT_EM, fmt.__descent, 1e-9,
					label + "：range[" + i + "] __descent 须为宋体 em 比常量（同出处 fontDescent=2880）");
			}
		}
		var dtf = tf.__textFormat;
		Assert.floatEquals(SIMSUN_ASCENT_EM, dtf.__ascent, 1e-9,
			label + "：defaultTextFormat（内部 __textFormat 真身）__ascent 同常量（issue #128 修法节点名对象）");
		Assert.floatEquals(SIMSUN_DESCENT_EM, dtf.__descent, 1e-9,
			label + "：defaultTextFormat（内部 __textFormat 真身）__descent 同常量");
	}

	/**
	 * 触发布局后首行 layoutGroup 的 ascent/descent 须按常量 em 比乘该字段
	 * 字号（fixture fontHeight 是 swf 单位 twips——/20 即像素字号；容器扫描
	 * 已证 41 字段 fontHeight/20 与 html 的 size 属性逐字段一致）。消费链：
	 * TextEngine.hx:1073 ascent=size*__ascent（__ascent 显式值优先于字体
	 * 实例与兜底分支）→ :1221 layoutGroup.ascent=ascent → alignBaseline
	 * :1301 归一 maxAscent。容差 1e-4 按 issue #128 验收 1② 原文；eval 上
	 * 算术精确到二进制（常量皆为 2 的幂分之整数），容差纯防御浮点路径差。
	 */
	private function assertFirstLineMetrics(tf:TextField, cid:Int, label:String):Void {
		var spec:Dynamic = Reflect.field(Reflect.field(fixture(), "fields"), Std.string(cid));
		var sizePx:Float = (spec.fontHeight:Int) / 20;
		tf.__updateLayout();
		var groups = tf.__textEngine.layoutGroups;
		Assert.isTrue(groups != null && groups.length > 0, label + "：布局后须有 layoutGroup（首行断言前提）");
		if (groups != null && groups.length > 0) {
			var first = groups[0];
			Assert.floatEquals(sizePx * SIMSUN_ASCENT_EM, first.ascent, 1e-4,
				label + "：首行 ascent == fontHeight/20(" + sizePx + "px)×0.859375"
				+ "（TextEngine.hx:1073 消费链；issue #128 验收 1②）");
			Assert.floatEquals(sizePx * SIMSUN_DESCENT_EM, first.descent, 1e-4,
				label + "：首行 descent == fontHeight/20×0.140625（同消费链同出处）");
		}
	}

	/**
	 * 按 fixture 挂载账把 help.swf 的字段树建进 content：content（根时间轴）
	 * → 五页 sprite → 每页直挂字段 + 按钮实例（up/over/down 状态 sprite 里
	 * 各一份该态的 DefineEditText 实例，hitTest 状态 sprite 无文字——真按钮
	 * 的 hitTest 是纯 shape cid 10/81）+ page5 内嵌的 88 号三帧 shape 轮换
	 * sprite；根级另有 closeButton1（按钮 98，四态纯 shape 无文字，
	 * MainTimeline.frame1 :45 隐藏）。返回全部 TextField 实例（断言面）：
	 * 32 个直挂实例（每定义恰放置一次）+ 27 个按钮状态实例（按钮 11 放
	 * 4 页、30 放 4 页、82 放 1 页，11/30/82 各 3 态；98 无文字不出账）。
	 */
	private function buildHelpTree(content:MovieClip):Array<TextField> {
		var fix = fixture();
		var instances = new Array<TextField>();
		// issue #128：实例创建序与 instances 逐位平行的 DefineEditText cid 账，
		// 供按 fixture fontHeight 核算逐字段期望值（本次调用覆盖上次，全树
		// 辅助一次只建一棵）
		treeCids = new Array<Int>();
		var pages:Dynamic = Reflect.field(fix, "pages");
		var buttonStates:Dynamic = Reflect.field(fix, "button_states");
		for (pageId in PAGE_ORDER) {
			var page = new MovieClip();
			content.addChild(page);
			var spec:Dynamic = Reflect.field(pages, Std.string(pageId));
			for (cid in (spec.texts:Array<Int>)) {
				var tf = makeField(cid);
				page.addChild(tf);
				instances.push(tf);
				treeCids.push(cid);
			}
			for (nested in (spec.nested:Array<Int>)) {
				// 页内嵌套 sprite（page5 的 88）：无文字，walk 须穿透无害
				page.addChild(new MovieClip());
			}
			for (bid in (spec.buttons:Array<Int>)) {
				var states:Dynamic = Reflect.field(buttonStates, Std.string(bid));
				var btn = new SimpleButton();
				for (state in STATE_ORDER) {
					var holder = new Sprite();
					// 按钮定义无文字态时该态留空 sprite，walk 须无操作
					var stateCid:Int = states == null ? -1 : Reflect.field(states, state);
					if (stateCid > 0) {
						var tf = makeField(stateCid);
						holder.addChild(tf);
						instances.push(tf);
						treeCids.push(stateCid);
					}
					switch (state) {
						case "up": btn.upState = holder;
						case "over": btn.overState = holder;
						case "down": btn.downState = holder;
					}
				}
				btn.hitTestState = new Sprite();
				page.addChild(btn);
			}
		}
		// 根时间轴直属的 closeButton1（按钮 98）：四态纯 shape 无文字，
		// 真树在根上，walk 须无操作通过
		var rootSpec:Dynamic = Reflect.field(fix, "root");
		for (bid in (rootSpec.buttons:Array<Int>)) {
			var rootBtn = new SimpleButton();
			rootBtn.upState = new Sprite();
			rootBtn.overState = new Sprite();
			rootBtn.downState = new Sprite();
			rootBtn.hitTestState = new Sprite();
			content.addChild(rootBtn);
		}
		return instances;
	}

	// ---- fixture 账与前提（洞确实存在）：对现行实现是绿的，钉住修复的
	// 意义与断言面；openfl 升级若改变 HTMLParser 行为，这里先红。

	/**
	 * fixture 必须与 issue #77 的字段账逐项一致：41 条 DefineEditText =
	 * 32 页直挂 + 9 按钮状态；五页 sprite 次序 21/45/64/74/94；根级
	 * closeButton1（按钮 98）四态无文字。
	 * 出处：legacy/decompiled/help/swf.xml（DefineEditTextTag、主时间轴与
	 * DefineSpriteTag subTags 的 PlaceObject2、DefineButton2Tag
	 * BUTTONRECORD）；issue #77「字段账」节。
	 */
	public function test_fixture_field_account_matches_issue() {
		var fix = fixture();
		Assert.equals(41, Reflect.fields(Reflect.field(fix, "fields")).length,
			"help.swf 全部 41 个 DefineEditText（issue #77 字段账）");
		Assert.same(PAGE_ORDER, (fix.pageOrder:Array<Int>),
			"五页 sprite 次序（fixture 提取自 swf.xml 主时间轴 PlaceObject2 的 page1..page5）");
		var direct = 0;
		var pages:Dynamic = Reflect.field(fix, "pages");
		for (pid in Reflect.fields(pages)) {
			direct += (Reflect.field(pages, pid).texts:Array<Int>).length;
		}
		Assert.equals(32, direct, "32 个页直挂字段（五页 sprite subTags 的 PlaceObject2）");
		var bs:Dynamic = Reflect.field(fix, "button_states");
		var stateDefs = 0;
		for (bid in Reflect.fields(bs)) {
			stateDefs += Reflect.fields(Reflect.field(bs, bid)).length;
		}
		Assert.equals(9, stateDefs, "9 个按钮状态字段定义（下一页 5/7/9、上一页 25/27/29、我明白了 76/78/80）");
		// closeButton1 在根时间轴（depth 145），四态纯 shape（95/96/97）、无文字
		var rootSpec:Dynamic = Reflect.field(fix, "root");
		Assert.same([98], (rootSpec.buttons:Array<Int>),
			"根级唯一按钮是 closeButton1（98；closeButton2 在 page5 内）");
		Assert.isNull(Reflect.field(bs, "98"),
			"closeButton1 四态无文字（真机 41 条告警不含它——按钮状态账恰 9 条）");
	}

	/**
	 * 修复前提：41 个字段的真实 HTML 在 openfl 9.5.2 HTMLParser 下全都留洞
	 * （末 range end < text.length——关闭 </p> 追 "\n" 不入 range，help 41
	 * 字段全是 <p>…</p><p></p> 双段形态，字字命中）。控制组：无标签纯文本
	 * 单 range 本就覆盖全文，修复条件天然不命中（HelpGuideWiring 头注 2 的
	 * 「非分段 HTML 字段天然跳过」——防实现把补洞写成无差别重建）。
	 * 出处：legacy/decompiled/help/swf.xml DefineEditTextTag initialText；
	 * openfl 9.5.2 HTMLParser.hx:131-144（issue #77 代码证据链）。
	 */
	public function test_fixture_all_41_leave_uncovered_tail_and_plain_text_does_not() {
		var fields:Dynamic = Reflect.field(fixture(), "fields");
		for (cid in Reflect.fields(fields)) {
			var tf = makeField(Std.parseInt(cid));
			Assert.isTrue(lastRangeEnd(tf) < textLength(tf),
				"cid " + cid + " 修复前末 range 不达文末（HTMLParser 洞，fixture 即修复存在的前提）");
		}
		var plain = new TextField();
		plain.multiline = true;
		plain.htmlText = "新手引导";
		Assert.equals(textLength(plain), lastRangeEnd(plain),
			"无标签纯文本天然覆盖，修复不得无差别动 range（控制组）");
	}

	// ---- 盲区一（issue #77 修复方向 1）：walk 下钻 SimpleButton 状态子树

	/**
	 * walk 对 SimpleButton 状态子树的可达性（issue 验收 4 单测侧原文「模拟
	 * 一个 SimpleButton + 状态内 TextField」）：按钮 up/over/down 态用真实
	 * 账的 cid 5/7/9（按钮 11 三态各一份，swf.xml BUTTONRECORD），hitTest
	 * 真资产是纯 shape 无文字、但修复方向 1 点名四态都遍历，用同款 HTML
	 * 钉可达性。对现行实现红：walk 不是容器递归不到按钮就停。
	 */
	public function test_walk_reaches_all_four_simplebutton_states() {
		var content = new MovieClip();
		var page = new MovieClip();
		content.addChild(page);
		var bs:Dynamic = Reflect.field(fixture(), "button_states");
		var states:Dynamic = Reflect.field(bs, "11");
		var btn = new SimpleButton();
		var stateTfs = new Array<TextField>();
		// up/over/down 按真实账；hitTest 真按钮无文字，此处挂同款字段钉遍历
		var statePlan:Array<{state:String, cid:Int}> = [
			{state: "up", cid: states.up},
			{state: "over", cid: states.over},
			{state: "down", cid: states.down},
			{state: "hitTest", cid: states.up},
		];
		for (plan in statePlan) {
			var holder = new Sprite();
			var tf = makeField(plan.cid);
			holder.addChild(tf);
			stateTfs.push(tf);
			switch (plan.state) {
				case "up": btn.upState = holder;
				case "over": btn.overState = holder;
				case "down": btn.downState = holder;
				case "hitTest": btn.hitTestState = holder;
			}
		}
		page.addChild(btn);
		HelpGuideWiring.attach(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		for (i in 0...stateTfs.length) {
			assertCovered(stateTfs[i],
				"SimpleButton " + statePlan[i].state + "State 里的字段（walk 盲区一："
				+ "SimpleButton 不是 DisplayObjectContainer，只在容器上递归的 walk 到按钮就停）");
		}
	}

	/**
	 * 全树挂载账对拍（issue 验收 1 的单测侧对应面：树上全部 41 个字段定义
	 * 的实例，含按钮状态里的 9 个定义）：按 fixture 建全树——32 直挂 +
	 * 27 按钮状态实例（11×4 页 + 30×4 页 + 82×1 页，各 3 态），attach +
	 * 首帧后逐实例断言。对现行实现红在 27 个状态实例（32 直挂经 attach
	 * 时刻的修复已绿——本例同时是直挂面的回归锚）。
	 */
	public function test_first_frame_repairs_full_tree_including_button_states() {
		var content = new MovieClip();
		var instances = buildHelpTree(content);
		HelpGuideWiring.attach(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals(59, instances.length,
			"32 直挂 + 27 按钮状态实例（按钮 11 放 4 页、30 放 4 页、82 放 1 页，各 3 态；98 无文字）");
		for (i in 0...instances.length) {
			assertCovered(instances[i], "树上实例 " + i);
		}
	}

	// ---- 盲区二（issue #77 修复方向 2）：attach 后第一个 ENTER_FRAME 重放

	/**
	 * 真机证据形态（issue「盲区二」原文：attachContent 时刻树上还没有这些
	 * 字段）：attach 先行、字段后挂（页面时间轴子件挂载晚于 attach 回调），
	 * 修复必须由 attach 后第一个 ENTER_FRAME 的一次性重放补到。对现行实现
	 * 全红（无重放，59 实例一个都修不到——真机 41 条告警即此形态）。
	 */
	public function test_first_frame_replay_repairs_fields_mounted_after_attach() {
		var content = new MovieClip();
		HelpGuideWiring.attach(content);
		// attach 之后、首帧之前才挂上树（真机盲区二的挂载时点）
		var instances = buildHelpTree(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		for (i in 0...instances.length) {
			assertCovered(instances[i], "attach 后挂载的实例 " + i);
		}
	}

	/**
	 * 「重放一次再自摘」的一次性钉板（issue 修复方向 2 原文）：首个
	 * ENTER_FRAME 重放修到此前挂上的字段；重放自摘后，后续帧对新挂上的
	 * 带洞字段不再修（不许把一次性监听写成常驻监听）。对现行实现红在
	 * 第一段断言（无重放）。
	 */
	public function test_replay_fires_once_then_self_removes() {
		var content = new MovieClip();
		HelpGuideWiring.attach(content);
		var page1 = new MovieClip();
		content.addChild(page1);
		var first = makeField(3);
		page1.addChild(first);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		assertCovered(first, "首个 ENTER_FRAME 的重放修到 attach 后挂上的字段");
		var page2 = new MovieClip();
		content.addChild(page2);
		var second = makeField(3);
		page2.addChild(second);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.isTrue(lastRangeEnd(second) < textLength(second),
			"重放一次后监听自摘，第二个 ENTER_FRAME 不再重放（后续帧新挂的带洞字段保持原样）");
	}

	/**
	 * walk 健壮性（cpp null 安全同款门，#37/#63 家族）：默认构造的
	 * SimpleButton（upState 是裸 DisplayObject、over/down 为 null、hitTest
	 * 非 null 非容器）与无文字态按钮（98 形态）在树上不得让 walk 抛错，
	 * 同页正常字段仍须修到。对现行实现绿（现行 walk 直接绕过按钮），
	 * 钉住下钻实现必须的判空/判容器边界。
	 */
	public function test_walk_tolerates_textless_and_partial_state_buttons() {
		var content = new MovieClip();
		var page = new MovieClip();
		content.addChild(page);
		page.addChild(new SimpleButton());
		var bare = new SimpleButton();
		bare.upState = new Sprite();
		bare.overState = new Sprite();
		bare.downState = new Sprite();
		bare.hitTestState = new Sprite();
		page.addChild(bare);
		var tf = makeField(3);
		page.addChild(tf);
		HelpGuideWiring.attach(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		assertCovered(tf, "按钮缺文字/缺态不影响同页字段修复");
	}

	// ---- issue #128（垂直对齐修复）：宋体度量写进布局的钉板。
	// 字段树/挂载账与 #77 同一套（fixture 即 41 字段全集），断言面换成
	// format.__ascent/__descent 与首行布局度量。

	/**
	 * 修复前提（对现行与修复后实现都绿——与 #77 fixture 前提例同款钉法）：
	 * 未经修复的字段，range format 与 __textFormat 的 __ascent/__descent
	 * 恒 null（设备字体宋体无 layout 数据进导出——help/swf.xml:1212
	 * fontFlagsHasLayout="false" + swf 库 AnimateDynamicTextSymbol.hx:95
	 * 只在字体符号内嵌时才写），布局落兜底首行 ascent == size、descent ==
	 * size*0.185（TextEngine.hx:1085/772 同构两处；此处直查 fontInstance
	 * 为 null，钉死 eval 上链条走不到 lime 字体实例分支）。cid 3 标题
	 * 16px → 兜底 ascent 恰 16px，而原版 Flash 用宋体自身度量排
	 * 16×0.8594≈13.75px——基线低 2.25px 即 issue #115 用户报告的「靠下」。
	 * 出处：legacy/decompiled/help/swf.xml:1212/:1220（cid 3 标题字段）；
	 * issue #128 §根因 1-4。
	 */
	public function test_fixture_unrepaired_fields_fall_back_to_size_ascent() {
		var tf = makeField(3);
		var ranges = tf.__textEngine.textFormatRanges;
		Assert.isTrue(ranges != null && ranges.length > 0, "cid 3 range 表非空（前提）");
		for (i in 0...ranges.length) {
			Assert.isNull(ranges[i].format.__ascent,
				"修复前 range[" + i + "] __ascent 恒 null（设备字体无 layout 数据，swf 库无从写起）");
			Assert.isNull(ranges[i].format.__descent,
				"修复前 range[" + i + "] __descent 恒 null（同上）");
		}
		Assert.isNull(tf.__textFormat.__ascent, "修复前 defaultTextFormat 真身 __ascent 恒 null");
		Assert.isNull(openfl.text._internal.TextEngine.getFontInstance(ranges[0].format),
			"eval 上 宋体未注册——getFontInstance 落 null，链条必走兜底分支（TextEngine.hx:1085）");
		tf.__updateLayout();
		var groups = tf.__textEngine.layoutGroups;
		Assert.isTrue(groups != null && groups.length > 0, "修复前布局仍产出首行组（断言前提）");
		if (groups != null && groups.length > 0) {
			Assert.floatEquals(16.0, groups[0].ascent, 1e-4,
				"修复前 16px 标题首行 ascent 落兜底 == size 本身（TextEngine.hx:1085），"
				+ "比原版宋体度量 13.75px 高 2.25px——issue #115「靠下」的量化出处");
			Assert.floatEquals(16.0 * 0.185, groups[0].descent, 1e-4,
				"修复前 descent 落兜底 size*0.185（TextEngine.hx:1085 同链）");
		}
	}

	/**
	 * 全树逐实例钉板（issue #128 验收 1①② 的单测面）：按 fixture 建全树
	 * （32 直挂 + 27 按钮状态实例，与 #77 同一断言面），attach + 首帧后对
	 * 每个实例断言——①每个 textFormatRange format 与 defaultTextFormat 真身
	 * 的 __ascent==0.859375、__descent==0.140625（出处 redUpBanner_v_2/
	 * swf.xml:2113 经 swf 库换算）；②触发布局后首行 ascent/descent ==
	 * fontHeight/20×常量（16px 标题→13.75、14px 按钮字→12.03、12px 注脚
	 * →10.31——fixture fontHeight 在账，三档全在树上）。对现行实现红：
	 * 实现还没写任何度量字段（__ascent 恒 null）。
	 */
	public function test_metrics_written_and_first_line_ascent_across_full_tree() {
		var content = new MovieClip();
		var instances = buildHelpTree(content);
		HelpGuideWiring.attach(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		Assert.equals(59, instances.length,
			"全树实例数回归锚（32 直挂 + 27 按钮状态；issue #77 账）");
		for (i in 0...instances.length) {
			var label = "cid " + treeCids[i] + "（树上实例 " + i + "）";
			assertMetricsWritten(instances[i], label);
			assertFirstLineMetrics(instances[i], treeCids[i], label);
		}
	}

	/**
	 * 晚挂载重放面（issue #128 修法节「时机与现有修复同轨：attach 时刻 +
	 * ENTER_FRAME 一次性重放」）：attach 先行、字段后挂（#77 盲区二的
	 * 真机挂载时点），度量写入必须由同一个一次性重放补到，否则首帧渲染前
	 * 的真实布局（Loader_onComplete 量测链，#77 已钉）已按兜底排完。
	 * 用 cid 5（「下一页」按钮 up 态，14px——用户报告的按钮字代表字段，
	 * 出处 help/swf.xml:1296 BUTTONRECORD 链）+ cid 3（16px 标题）双钉。
	 * 对现行实现红（无度量写入逻辑）。
	 */
	public function test_metrics_repaired_by_replay_for_late_mounted_fields() {
		var content = new MovieClip();
		HelpGuideWiring.attach(content);
		var page = new MovieClip();
		content.addChild(page);
		var title = makeField(3);
		page.addChild(title);
		// 按钮状态内的 14px 字段：晚挂载 + SimpleButton 下钻两盲区交汇面
		var btn = new SimpleButton();
		var holder = new Sprite();
		var buttonLabel = makeField(5);
		holder.addChild(buttonLabel);
		btn.upState = holder;
		page.addChild(btn);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		assertMetricsWritten(title, "attach 后挂载的 cid 3 标题");
		assertFirstLineMetrics(title, 3, "attach 后挂载的 cid 3 标题");
		assertMetricsWritten(buttonLabel, "attach 后挂载的 cid 5 按钮标签（SimpleButton 状态内）");
		assertFirstLineMetrics(buttonLabel, 5, "attach 后挂载的 cid 5 按钮标签");
	}

	/**
	 * 41 个 DefineEditText 定义的逐字段钉板（不落树、不依赖 walk 路径）：
	 * 每 cid 建裸字段放进 content，attach + 首帧后断言度量写入与首行公式。
	 * 钉的是「逐 range 各持一份必须全改」——cid 16/31 等多段正文一个字段
	 * 五六个 range（`<b>`/color 切换各起一份 format），只写首 range 的残缺
	 * 实现在单行小文本上测不出来。对现行实现红。
	 * 出处：fixture help-fields.json 即 swf.xml 41 条 DefineEditTextTag
	 * initialText 全集（逐 cid 在账，含 12px 三档外的全部字号形态）。
	 */
	public function test_metrics_written_for_all_41_field_definitions() {
		var content = new MovieClip();
		var fields:Dynamic = Reflect.field(fixture(), "fields");
		var tfs = new Array<TextField>();
		var cids = new Array<Int>();
		for (key in Reflect.fields(fields)) {
			var cid = Std.parseInt(key);
			var tf = makeField(cid);
			content.addChild(tf);
			tfs.push(tf);
			cids.push(cid);
		}
		Assert.equals(41, tfs.length, "fixture 41 个 DefineEditText 定义全覆盖（issue #77/#128 同一字段账）");
		HelpGuideWiring.attach(content);
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		for (i in 0...tfs.length) {
			var label = "定义 cid " + cids[i];
			assertMetricsWritten(tfs[i], label);
			assertFirstLineMetrics(tfs[i], cids[i], label);
		}
	}

	/**
	 * attach 时刻写入的独立钉板（review round 1 缺口一）：其余用例都在断言前
	 * 派发了 ENTER_FRAME，只在一次性重放里写度量的实现照样全绿——本例建全树
	 * （含 27 个按钮状态实例）→ attach → **不派发任何帧** → 直接断言①②，
	 * 只有 attach 时刻的遍历通道能写出度量。这不是吹毛求疵：真实加载流里
	 * LocalSwfLoader 把 attach 调到 Loader_onComplete 量测之前
	 * （LocalSwfLoader.hx:112 attach → :114 Loader_onComplete(content)），openfl
	 * 9.5.2 Loader_onComplete（Loader.hx:783-784）读 content.width/height
	 * 递归量测、逐字段触发首次真实布局——只在重放写度量则量测期布局仍按
	 * 兜底 ascent 排（16px 行高 19 而非 16），且写晚了没有任何运行期可观察
	 * 信号（node 探针与 T2 门禁都在帧推进后断言/哈希，区分不出来）。
	 * 出处：issue #128 修法节「时机与现有修复同轨：attach 时刻 + ENTER_FRAME
	 * 一次性重放，都必须早于 openfl Loader_onComplete 的宽高量测（#77 已
	 * 验证的时序约束）」。
	 */
	public function test_metrics_written_at_attach_time_without_frame_dispatch() {
		var content = new MovieClip();
		var instances = buildHelpTree(content);
		HelpGuideWiring.attach(content);
		// 本例的生命线：不派发 ENTER_FRAME——一次性重放一轮都不跑，首帧
		// 后才写度量的实现在这里逐实例红
		Assert.equals(59, instances.length,
			"全树实例数回归锚（32 直挂 + 27 按钮状态；issue #77 账）");
		for (i in 0...instances.length) {
			var label = "cid " + treeCids[i] + "（attach 时刻，未派发任何帧；树上实例 " + i + "）";
			assertMetricsWritten(instances[i], label);
			assertFirstLineMetrics(instances[i], treeCids[i], label);
		}
	}

	/**
	 * 度量写入须标 __layoutDirty 的钉板（review round 1 缺口二）：其余用例的
	 * 首次布局都发生在修复之后（htmlText/text 置位的脏尚未被消费），漏标
	 * dirty 的实现照样全绿——本例把布局提前到修复之前消耗掉脏位，写入若不
	 * 标脏，layoutGroups 留着兜底结果，首行公式断言即红。用 range 天然覆盖
	 * 的裸文本字段（set_text 单 range 覆盖全文，openfl 9.5.2 TextField.hx
	 * set_text :3152-3161）：补洞分支条件不命中、无连带置脏
	 * （HelpGuideWiring.repairChild 只在真补洞时置脏），能标脏的只剩度量
	 * 写入本身。字体/字号按 cid 3 标题字段（help/swf.xml:1220 宋体
	 * fontHeight 320=16px），期望值经 assertFirstLineMetrics 走 fixture 同账。
	 * 注：纯 text 字段 ranges[0].format 就是 __textFormat 本身（openfl set_text
	 * :3159 同引用赋值），assertMetricsWritten 的两面在此合一——「逐 range
	 * 各持一份」的面由全树/逐定义两例扛，本例只钉标脏时序。
	 * 消费链：TextField.__updateLayout 由 __layoutDirty 门控（openfl 9.5.2
	 * TextField.hx:2362 入口判、:2386 清位）。attach 后、首帧前的断言是
	 * Loader_onComplete 量测窗（上一例时序出处）；随后派发首帧按 review
	 * 处方「attach + 首帧」双时点再断言一轮——重放轮重复写（幂等）不得炸。
	 * 出处：issue #128 修法节「写入后把字段标 __layoutDirty（与现有 range
	 * 补洞同款），保证重排」。
	 */
	public function test_metrics_write_marks_layout_dirty_after_layout_consumed() {
		var content = new MovieClip();
		var title3:Dynamic = Reflect.field(Reflect.field(fixture(), "fields"), "3");
		var sizePx:Int = Std.int((title3.fontHeight:Int) / 20);
		var plain = new TextField();
		// cid 3 标题同款字体字号（宋体 16px）的裸文本字段：纯 text 置位，
		// 单 range 天然覆盖全文
		plain.multiline = true;
		plain.defaultTextFormat = new TextFormat("宋体", sizePx);
		plain.text = "新手引导";
		content.addChild(plain);
		Assert.equals(textLength(plain), lastRangeEnd(plain),
			"前提：裸文本字段 range 天然覆盖全文（补洞分支不命中、不连带置脏——"
			+ "本例把标脏归因收窄到度量写入的前提）");
		// 修复前的量测（Loader_onComplete 量测窗的形态）：消耗掉 text 置位
		// 的脏位，布局按兜底排（宋体未注册，ascent=size，TextEngine.hx:1085）
		plain.__updateLayout();
		Assert.isFalse(plain.__layoutDirty,
			"前提：量测后脏位已清（openfl 9.5.2 TextField.hx __updateLayout :2386 清位）");
		var preGroups = plain.__textEngine.layoutGroups;
		Assert.isTrue(preGroups != null && preGroups.length > 0, "前提：量测产出了布局组");
		if (preGroups != null && preGroups.length > 0) {
			Assert.floatEquals(sizePx, preGroups[0].ascent, 1e-4,
				"前提：修复前量测按兜底 ascent==size 排（" + sizePx + "px 字段；TextEngine.hx:1085）");
		}
		HelpGuideWiring.attach(content);
		// attach 后、首帧前（Loader_onComplete 量测窗）：写入即须标脏，
		// 否则已量测的布局组不重排、首行仍兜底
		assertMetricsWritten(plain, "已量测清脏的裸字段（attach 时刻，未派发任何帧）");
		assertFirstLineMetrics(plain, 3, "已量测清脏的裸字段（attach 时刻，未派发任何帧）");
		// 首帧重放轮同钉（review 处方「attach + 首帧」）：重放再写一次，
		// 标脏语义对两轮写入一致
		content.dispatchEvent(new Event(Event.ENTER_FRAME));
		assertMetricsWritten(plain, "已量测清脏的裸字段（首帧重放后）");
		assertFirstLineMetrics(plain, 3, "已量测清脏的裸字段（首帧重放后）");
	}
}
