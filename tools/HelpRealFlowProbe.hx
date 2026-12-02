package;

import haxe.Json;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.events.Event;
import openfl.net.URLRequest;
import openfl.text.TextField;
import shim.LocalSwfLoader;
import swf.exporters.animate.AnimateLibrary;

/**
 * #77 验收 4 第一条的 node 真实流探针：走 **LocalSwfLoader 真实加载流**装
 * help 库（load() → Assets.loadLibrary("help") → COMPLETE 派发 →
 * attachContent → HelpGuideWiring.attach——与 WelcomeView.showNewGuide 在
 * 真机上的加载链同一通道），再按真机帧相位做**真帧推进**（openfl Stage
 * __onLimeRender 次序逐字复制：broadcastEvent(ENTER_FRAME/FRAME_
 * CONSTRUCTED/EXIT_FRAME) 三广播 + __enterFrame 时间轴推进——手动凑事件
 * dispatch 不算数，广播注册表驱动的一次性重放只有这个次序能覆盖）。之后：
 *
 * - 在树上收出全部 DefineEditText 实例（页直挂 + SimpleButton up/over/
 *   down/hitTest 四态子树里的——对应 41 个字段定义，实例多于 41 因为按钮
 *   11/30 各放 4 页、每态一份）；
 * - 逐实例触发真实布局收尾（numLines——真机渲染侧的 textWidth/渲染管线
 *   同走 __updateLayout，告警只在布局循环里发出。「不许再用探针手工触发
 *   textWidth 代替真实流」针对的是把手工触发当修复验证替身；这里布局收尾
 *   是对真机渲染的等价复读，加载流本身已经走完）；
 * - 断言每实例末 range end == text.length、console.warn 对
 *   "You found a bug in OpenFL's text code!" 0 命中。
 *
 * 关键实证（2026-11-25 探针闭合，手写进 lessons #77 条）：
 * - 真机 41 条告警的首次布局发生点是 openfl Loader_onComplete 为补
 *   contentLoaderInfo.width/height 读 content.width/height（递归量测整树）
 *   ——在 attach 回调**之前**。本探针重现：修复前置前 real-flow 告警 41
 *   条（与真机账一致），修复前置后 0 条。
 * - 编译必须带 html5 构建的 define 集：裸 `haxe -js` 没有 `-D tools`，
 *   lime Assets.loadLibrary 的工具分支编译掉、返回永不完成的空 Future，
 *   LocalSwfLoader 在 node 根本走不通——这正是 #75 用「手工 textWidth
 *   探针」代替真实流的隐形原因。按 export/html5/haxe/release.hxml 的
 *   define 集编译后全链可跑。
 *
 * #128 追加面（help 引导文字垂直对齐，#115 用户报告拆出）：设备字体宋体
 * 无 layout 数据进导出（help/swf.xml:1212 fontFlagsHasLayout="false"），
 * format.__ascent 恒 null → TextEngine 落兜底 ascent=size、descent=size*0.185
 * （TextEngine.hx:1085/:772），原版 Flash 用设备字体自身度量——修复（
 * HelpGuideWiring.writeFontMetrics）把仓内 SimSun_12pt_st 内嵌字体的换算
 * 常量（redUpBanner_v_2/swf.xml:2113 fontAscent=17600/fontDescent=2880 经
 * AnimateDynamicTextSymbol.hx:95 的 (x/20)/1024 得 0.859375/0.140625）写进
 * 每个 range format + defaultTextFormat 真身。本探针追加三块断言：
 *
 * - 垂直：真实流逐实例断言首行 layoutGroup ascent/descent ==
 *   format.size×0.859375/×0.140625（TextEngine.hx:1073/:1074 消费链；
 *   format.size 自 html 的 size 属性而来，与 fixture fontHeight/20 逐字段
 *   一致——容器扫描已证），容差 1e-4；baseline（offsetY+ascent）逐实例
 *   落账供修复前后对照表。对照组（probe-only）的 baseline 即「修复前」行。
 * - 水平实证（issue #128 验收 2 原文「钉死水平无系统性位移或暴露真问
 *   题」）：标题 cid 3（page1 直挂，swf.xml sprite 21 PlaceObject2
 *   translateX=3777twips=188.85px）与按钮标签 cid 5（nextButton 按钮 11
 *   的 up 态，DefineButton2 11 BUTTONRECORD placeMatrix translateX=40twips
 *   =2px）——断言时间轴直写链与 ink 落点链：tf.__transform.tx ==
 *   placeMatrix tx（AnimateTimeline.hx:461 Transform.set_matrix 直写）且
 *   tf.__transform.tx + tf.__offsetX + 首行 group.offsetX == placeMatrix tx
 *   （bounds Xmin=-40twips→__offsetX=-2px 与 GUTTER(2)（TextEngine.hx:41）
 *   相消，ink x 精确等于放置点），容差 0.01px。
 * - scrollV 顺手核实（issue #128 不做的事条目末段）：逐实例 scrollV 落账
 *   并入判定须 ==1——#97 的 caret 归 0 修复生效则全程 1；探针此前观察到
 *   的 2 是量测时序 artifact（attach 前 Loader_onComplete 量测已随 htmlText
 *   caret=文末滚过、attach 后 caret 归 0 拉回 1）还是真问题，在本探针的
 *   帧推进后读数里见分晓。
 *
 * 对照组（--probe-only）：跳过 LocalSwfLoader/HelpGuideWiring，直接
 * lib.getMovieClip 实例化后同帧推进同布局收尾——洞必须原形毕露（告警
 * 全发出、末 range 不达文末），证明探针的告警通道有牙（#75 假信心的
 * 教训：验证链本身必须先证明自己有牙）。度量断言只对真实流判定；对照
 * 组的 baseline/首行 ascent 照落账（修复前形态 = 兜底 ascent==size，供
 * 修复前后对照）。
 *
 * 单行 JSON 出结果（TimelineProbe 同款 stdout 契约；库侧 console 全拦进
 * 缓冲随 JSON 出）。退出码 0 通过 / 1 红 / 2 基建错误。
 *
 * 用法：
 *   haxe -cp tools -cp src -lib format -lib swf -lib openfl -lib lime \
 *        -D tools -D html5 -D web -D openfl-html5 -D lime-html5 -D lime-canvas \
 *        -D lime-dom -D lime-webgl -D lime-howlerjs -D howlerjs \
 *        -js export/help-flow-probe/help-flow-probe.js -main HelpRealFlowProbe
 *   node tools/run-openfl-node.js <绝对路径>/help-flow-probe.js \
 *        <绝对路径>/export/html5/bin/lib/help.zip [--probe-only]
 */
class HelpRealFlowProbe {
	/** 库侧 console 输出缓冲（lime.utils.Log 直连 console.*，告警从这里数）。 */
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__hfConsoleLog != 'undefined' ? globalThis.__hfConsoleLog : (globalThis.__hfConsoleLog = [])");

	static function main() {
		// 单行 JSON stdout 契约：haxe trace 与 console.* 全拦进缓冲（TimelineProbe
		// 同款，why 见其头注）；探针自己的 println 走 process.stdout.write
		haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos):Void {
			if (consoleLog.length < 400) {
				var s = Std.string(v);
				consoleLog.push("trace: " + (s.length > 300 ? s.substr(0, 300) + "…" : s));
			}
		};
		captureConsole();
		var out:Dynamic = {};
		var code = 2;
		try {
			var a = args();
			if (a.length < 1) {
				println("用法: help-flow-probe.js <lib.zip> [--probe-only]");
				exitNow(2);
				return;
			}
			var zip = a[0];
			var probeOnly = false;
			for (i in 1...a.length) {
				if (a[i] == "--probe-only") {
					probeOnly = true;
				} else {
					println("未知参数: " + a[i] + "（只支持 --probe-only）");
					exitNow(2);
					return;
				}
			}
			out.mode = probeOnly ? "probe-only" : "real-flow";
			code = run(zip, probeOnly, out);
		} catch (e:Dynamic) {
			out.error = "异常: " + e + "\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
			code = 2;
		}
		if (consoleLog.length > 0) out.consoleLog = consoleLog;
		println(Json.stringify(out));
		exitNow(code);
	}

	// ---- 探针本体 ----

	static function run(zip:String, probeOnly:Bool, out:Dynamic):Int {
		// 装库：AnimateLibrary.loadFromBytes 后用注册表接管 "help" 名——
		// Assets.loadLibrary("help")（LocalSwfLoader 内部唯一通道）在 lime
		// 侧 libraries.get(name) 命中注册实例，不走文件/网络（node 垫片
		// 没有资产清单）。先补 instances 防御（StepAnimate 同款）
		if (@:privateAccess AnimateLibrary.instances == null) {
			@:privateAccess AnimateLibrary.instances = new Map();
		}
		var lib:AnimateLibrary = null;
		var loadError:String = null;
		AnimateLibrary.loadFromBytes(cast getBytes(zip)).onComplete(function(l) {
			lib = cast l;
		}).onError(function(e) {
			loadError = Std.string(e);
		});
		if (lib == null) throw "AnimateLibrary 加载失败: " + loadError;
		lime.utils.Assets.registerLibrary("help", lib);

		var loader:Loader = null;
		var content:MovieClip = null;
		var completed = false;
		var completeError:String = null;

		if (probeOnly) {
			// 对照组：跳过 LocalSwfLoader（HelpGuideWiring 不会执行），其余
			// 步骤一字不差——洞必须原形毕露，证明探针的告警通道有牙
			content = lib.getMovieClip("");
		} else {
			// 真实流（issue 验收原文「走 LocalSwfLoader 加载 help 库」）：
			// WelcomeView.showNewGuide 的同款调用面——new LocalSwfLoader +
			// contentLoaderInfo COMPLETE 监听 + load(URLRequest)
			loader = new LocalSwfLoader();
			loader.contentLoaderInfo.addEventListener(Event.COMPLETE, function(_) {
				completed = true;
			});
			loader.load(new URLRequest("module/ui/main/outswf/help.swf"));
			if (!completed) {
				// Assets.loadLibrary 的工具分支（lime）对注册库同步
				// complete——本探针按 html5 define 集编译后该链是同步的。
				// 落 null 说明编译缺 -D tools（见头注：那是 #75 假探针的
				// 隐形原因），直接基建错
				throw "LocalSwfLoader 未同步完成——编译缺 html5 define 集（-D tools 等，见头注用法段）；"
					+ "错误面: " + completeError;
			}
			if (loader.numChildren == 0) throw "Loader 完成但 content 未挂载";
			content = cast loader.getChildAt(0);
			if (!Std.isOfType(content, MovieClip)) throw "content 不是 MovieClip";
		}
		out.completed = true;

		// 帧推进前查实：修复的一次性重放监听已登记进 ENTER_FRAME 广播
		// 注册表（attach 挂的）——登记缺失本身就是真实流断链（真机上
		// 重放永不到达）。probe-only 无此登记，跳过
		var registeredBefore = probeOnly ? false : isInBroadcastRegistry(content, Event.ENTER_FRAME);

		// 真帧推进（issue 验收原文「真帧推进」）：openfl 9.5.2 Stage
		// __onLimeRender（Stage.hx:2433-2439）的相位逐字复制——
		// broadcastEvent(ENTER_FRAME) → broadcastEvent(FRAME_CONSTRUCTED) →
		// broadcastEvent(EXIT_FRAME) → __enterFrame(deltaTime)。
		// __broadcastEvent 的派发条件是 dispatcher.stage == stage ||
		// stage == null，node 侧无窗口没有真 Stage，content 未上舞台
		// stage==null 恰命中第二支——「未上舞台也广播」在此场景不是偏差
		// 而是真实相位本身；修复的一次性重放挂在 ENTER_FRAME 广播注册表上，
		// 只有这条相位链驱动它才算「真帧推进」
		advanceFramePhase(content, 16);

		// 帧推进后查实：一次性重放已自摘（广播确实到达并驱动了它——
		// 「登记过且帧后消失」证明 ENTER_FRAME 广播链真实走过，不是
		// 摆样子的相位调用）
		var registeredAfter = probeOnly ? false : isInBroadcastRegistry(content, Event.ENTER_FRAME);
		if (!probeOnly) {
			out.replayRegisteredBeforeFrame = registeredBefore;
			out.replaySelfRemovedAfterFrame = registeredBefore && !registeredAfter;
		}

		// 布局触发（真机渲染的等价收尾）：树上全部 DefineEditText 实例——
		// 页直挂经容器递归，SimpleButton 四态子树特判遍历（盲区一的同款
		// 账面；hitTest 真资产是纯 shape 无文字，遍历防同族）。getLineMetrics
		// 内部 __updateLayout（TextField.hx:961/1058 一族）——真机渲染管线
		// 每帧对文本字段做的就是这套；告警只在布局循环发出
		var fields = collectTextFields(content);
		out.instanceCount = fields.length;
		var uncoveredBeforeMeasure = 0;
		var uncoveredAfter = 0;
		var linesZero = 0;
		var perInstance:Array<Dynamic> = [];
		for (i in 0...fields.length) {
			var tf = fields[i];
			var endBefore = lastRangeEnd(tf);
			var len = textLength(tf);
			var hole = endBefore < len;
			if (hole) uncoveredBeforeMeasure++;
			// 真实布局：首行 metrics（触发完整布局循环；行数为 0 意味着
			// 布局循环中断——告警 break 的可观察后果）
			var numLines = -1;
			try {
				numLines = tf.numLines;
			} catch (e:Dynamic) {
				numLines = -1;
			}
			if (numLines == 0) linesZero++;
			var endAfter = lastRangeEnd(tf);
			if (endAfter < len) uncoveredAfter++;
			// issue #128 追加落账（见头注追加面）：首行 ascent/descent 与基线
			// y（offsetY+ascent——CanvasTextField.hx:218-229 fillText 的基线位）、
			// scrollV 顺手核实。首组 format.size 记像素字号供对账
			var metric = firstLineMetrics(tf);
			perInstance.push({
				i: i,
				len: len,
				endBefore: endBefore,
				endAfter: endAfter,
				numLines: numLines,
				preview: previewOf(tf),
				size: metric.size,
				firstAscent: metric.ascent,
				firstDescent: metric.descent,
				baselineY: metric.baseline,
				scrollV: tf.scrollV
			});
		}
		out.instances = perInstance;
		out.uncoveredBeforeMeasure = uncoveredBeforeMeasure;
		out.uncoveredAfterMeasure = uncoveredAfter;

		// issue #128 垂直断言（真实流）：逐实例首行 ascent/descent == 像素字号
		// ×em 比常量（0.859375/0.140625，出处见头注）。layoutGroup.format.size
		// 与 fixture fontHeight/20 逐字段一致（容器扫描已证）——探针按组实读
		// size 核算，不引 fixture（fixture 是 eval 单测侧的账，探针钉真实流）
		var metricsBad:Array<Dynamic> = [];
		if (!probeOnly) {
			for (i in 0...fields.length) {
				var tf = fields[i];
				var metric = firstLineMetrics(tf);
				if (metric.ok) {
					var expectA = metric.size * 0.859375;
					var expectD = metric.size * 0.140625;
					if (Math.abs(metric.ascent - expectA) > 1e-4 || Math.abs(metric.descent - expectD) > 1e-4) {
						metricsBad.push({
							i: i, preview: previewOf(tf), size: metric.size,
							ascent: metric.ascent, expectAscent: expectA,
							descent: metric.descent, expectDescent: expectD
						});
					}
				} else {
					metricsBad.push({i: i, preview: previewOf(tf), reason: "无首行 layoutGroup"});
				}
			}
			out.metricsBadCount = metricsBad.length;
			if (metricsBad.length > 0) out.metricsBad = metricsBad;
		}

		// issue #128 scrollV 顺手核实（见头注）：真实流逐实例读数入判定
		//（==1 才对——caret 已归 0 后，__updateScrollV 对任何字段都回落 1）；
		// 对照组只落账不判（未修复字段 caret 在文末，滚动本就发生）
		var scrollVBad:Array<Int> = [];
		if (!probeOnly) {
			for (i in 0...fields.length) {
				if (fields[i].scrollV != 1) scrollVBad.push(i);
			}
			out.scrollVBadIndices = scrollVBad;
		}

		// issue #128 水平实证（真实流，issue 验收 2 原文）：标题 cid 3 与按钮
		// 标签 cid 5——时间轴直写链（__transform.tx==placeMatrix tx）与 ink
		// 落点链（__transform.tx+__offsetX+首行 offsetX==placeMatrix tx，即
		// -2 offset 与 +2 gutter 相消后 ink x 精确等于放置点 tx），容差 0.01px。
		// 出处在头注；定位经实例名/结构（page1 直挂唯一以「新手引导」开头的
		// 文本字段；nextButton 的 up 态子件）
		var horizontal:Dynamic = {checked: false};
		if (!probeOnly) {
			horizontal = checkHorizontal(content);
		}

		// 告警命中数（console.warn 拦截缓冲逐条扫）
		var warnHits = 0;
		for (line in consoleLog) {
			if (line.indexOf("You found a bug in OpenFL") != -1) warnHits++;
		}
		out.textBugWarnHits = warnHits;

		if (probeOnly) {
			// 对照组判定：洞里字段的告警必须有命中、末 range 必须有未补
			// （help 41 字段全是双段 HTML，洞在真实布局链上字字命中）
			out.pass = warnHits > 0 && uncoveredAfter > 0;
			out.verdict = out.pass ? "对照组成立：洞在真实布局链上发出告警，探针通道有牙"
				: "对照组失牙：probe-only 流里洞未现形（告警通道/布局链断）";
		} else {
			// 主组判定（issue 验收原文两条）：全部实例末 range end ==
			// text.length；console.warn 对 text bug 0 命中。外加帧相位真实性
			// 钉板：一次性重放监听帧前在注册表、帧后自摘——证明真帧推进
			// 走到了 ENTER_FRAME 广播驱动重放，不是摆样子的相位调用。
			// issue #128 追加三闸：首行度量公式逐实例命中（metricsBad 空）、
			// scrollV 全 1、水平实证 ink 链双钉通过
			out.pass = warnHits == 0 && uncoveredAfter == 0 && fields.length > 0
				&& registeredBefore == true && registeredAfter == false
				&& metricsBad.length == 0 && scrollVBad.length == 0
				&& horizontal.checked == true && horizontal.pass == true;
			out.horizontal = horizontal;
			out.verdict = out.pass ? "真实流通过：41 字段定义的全部实例覆盖齐、告警 0 命中、ENTER_FRAME 广播驱动重放到达、首行度量按宋体 em 比排、scrollV 全 1、水平 ink 链精确落放置点"
				: "真实流红：修复未覆盖真实加载流（分项见 metricsBad/scrollVBadIndices/horizontal）";
		}
		return out.pass ? 0 : 1;
	}

	/** content 是否在指定广播事件的注册表里（一次性重放监听的登记凭证）。 */
	static function isInBroadcastRegistry(content:MovieClip, type:String):Bool {
		var registry:Map<String, Array<DisplayObject>> = @:privateAccess DisplayObject.__broadcastEvents;
		if (!registry.exists(type)) return false;
		return registry.get(type).indexOf(content) != -1;
	}

	/** openfl 9.5.2 Stage.__onLimeRender 帧相位（Stage.hx:2433-2439）的
	 * 逐字复制：三广播 + __enterFrame。广播走 DisplayObject.__broadcastEvents
	 * 注册表（addEventListener(ENTER_FRAME) 时登记），不能手工对单对象
	 * dispatchEvent——那绕过了注册表语义，且一次性重放的监听挂在 content
	 * 上、靠广播到达。 */
	static function advanceFramePhase(content:MovieClip, deltaMs:Int):Void {
		broadcastEvent(new Event(Event.ENTER_FRAME));
		broadcastEvent(new Event(Event.FRAME_CONSTRUCTED));
		broadcastEvent(new Event(Event.EXIT_FRAME));
		@:privateAccess content.__enterFrame(deltaMs);
	}

	/** Stage.__broadcastEvent（Stage.hx:1337-1365）的同款：遍历注册表，
	 * dispatcher.stage == null 命中（node 无窗口无真 Stage，见 run 注）。 */
	static function broadcastEvent(event:Event):Void {
		var registry:Map<String, Array<DisplayObject>> = @:privateAccess DisplayObject.__broadcastEvents;
		if (!registry.exists(event.type)) return;
		var dispatchers = registry.get(event.type);
		// 拷贝一份再派：一次性重放的第一件事就是自摘（改注册表），
		// 边遍历边改数组在 js 上会跳项
		var snapshot = dispatchers.copy();
		for (dispatcher in snapshot) {
			if (dispatcher.stage == null) {
				@:privateAccess dispatcher.__dispatch(event);
			}
		}
	}

	/** 树上全部 TextField：容器递归 + SimpleButton 四态子树特判（盲区一
	 * 账面的同款遍历，why 见 HelpGuideWiring 头注 #77-1）。 */
	static function collectTextFields(root:DisplayObject):Array<TextField> {
		var out:Array<TextField> = [];
		collectInto(root, out);
		return out;
	}

	static function collectInto(obj:DisplayObject, out:Array<TextField>):Void {
		if (obj == null) return;
		if (Std.isOfType(obj, TextField)) {
			out.push(cast obj);
			return;
		}
		if (Std.isOfType(obj, SimpleButton)) {
			var btn:SimpleButton = cast obj;
			collectInto(btn.upState, out);
			collectInto(btn.overState, out);
			collectInto(btn.downState, out);
			collectInto(btn.hitTestState, out);
			return;
		}
		if (Std.isOfType(obj, DisplayObjectContainer)) {
			var c:DisplayObjectContainer = cast obj;
			for (i in 0...c.numChildren) {
				collectInto(c.getChildAt(i), out);
			}
		}
	}

	@:access(openfl.text.TextField)
	static function lastRangeEnd(tf:TextField):Int {
		var ranges = tf.__textEngine.textFormatRanges;
		if (ranges == null || ranges.length == 0) return -1;
		return ranges[ranges.length - 1].end;
	}

	@:access(openfl.text.TextField)
	static function textLength(tf:TextField):Int {
		var text = tf.__textEngine.text;
		return text == null ? 0 : text.length;
	}

	// ---- issue #128 追加面（垂直度量/水平实证/scrollV）的辅助 ----

	/** 文本前缀（\n 换可见符，单行 JSON 友好）。 */
	@:access(openfl.text.TextField)
	static function previewOf(tf:TextField):String {
		var t = tf.__textEngine.text;
		if (t == null) return "";
		var p = t.substr(0, 6);
		return StringTools.replace(p, "\n", "~");
	}

	/** 首行 layoutGroup 的度量落账（布局须已被调用方触发——numLines 读取）。
	 * size 取组内 format.size（TextEngine.setLineMetrics 的消费对象本身）。 */
	@:access(openfl.text.TextField)
	static function firstLineMetrics(tf:TextField):Dynamic {
		var groups = tf.__textEngine.layoutGroups;
		if (groups == null || groups.length == 0) {
			return {ok: false, size: 0.0, ascent: -1.0, descent: -1.0, baseline: -1.0};
		}
		var g = groups[0];
		var size:Float = (g.format != null && g.format.size != null) ? g.format.size : 0.0;
		return {ok: true, size: size, ascent: g.ascent, descent: g.descent, baseline: g.offsetY + g.ascent};
	}

	/** 容器直挂子件里第一个文本以 prefix 开头的 TextField。 */
	static function findDirectTextField(container:DisplayObjectContainer, prefix:String):TextField {
		for (i in 0...container.numChildren) {
			var child = container.getChildAt(i);
			if (Std.isOfType(child, TextField)) {
				var tf:TextField = cast child;
				var t = @:privateAccess tf.__textEngine.text;
				if (t != null && t.substr(0, prefix.length) == prefix) return tf;
			}
		}
		return null;
	}

	/**
	 * issue #128 验收 2 的水平实证：标题 cid 3 与按钮标签 cid 5。
	 * 期望值出处：legacy/decompiled/help/swf.xml——sprite 21（page1）的
	 * PlaceObject2 characterId=3 matrix translateX=3777twips（/20=188.85px）；
	 * DefineButton2Tag 11（nextButton）BUTTONRECORD buttonStateUp charId=5
	 * placeMatrix translateX=40twips（/20=2px）。断言两链：
	 * ① tf.__transform.tx == placeMatrix tx（AnimateTimeline.hx:461
	 * Transform.set_matrix 直写 __setTransform——文本框原点精确落在放置点）；
	 * ② ink x == placeMatrix tx：tf.__transform.tx + tf.__offsetX +
	 * 首行 group.offsetX——swf 库把 DefineEditText bounds Xmin(-40twips)
	 * 存进 __offsetX（AnimateDynamicTextSymbol.hx:57-58 → -2px）、
	 * TextField.__updateTransforms（TextField.hx:2634）把它加进渲染变换，
	 * 而 openfl 与 Flash 同为 2px gutter（TextEngine.hx:41、getBaseX :1042）
	 * ——-2/+2 相消后 ink x 精确等于放置点 tx，「水平无系统性位移」钉死。
	 * 容差 0.01px（issue 验收 2 原文）。
	 */
	@:access(openfl.display.DisplayObject)
	@:access(openfl.text.TextField)
	static function checkHorizontal(content:MovieClip):Dynamic {
		var result:Dynamic = {checked: false, pass: false};
		// page1：根时间轴 PlaceObject2 name="page1"（swf.xml:17609）
		var page1Child = content.getChildByName("page1");
		if (!Std.isOfType(page1Child, MovieClip)) {
			result.error = "page1 未在根时间轴上找到或不是 MovieClip";
			return result;
		}
		var page1:MovieClip = cast page1Child;
		// 标题 cid3（page1 直挂唯一以「新手引导」开头的字段——cid 23 同文案
		// 在 page2，不靠文案而靠 page1 直挂定位）
		var title = findDirectTextField(page1, "新手引导");
		// 按钮标签 cid5：nextButton（sprite 21 PlaceObject2 name="nextButton"）
		// 的 up 态子件里以「下一页」开头的字段
		var label:TextField = null;
		var btnChild = page1.getChildByName("nextButton");
		if (Std.isOfType(btnChild, SimpleButton)) {
			var btn:SimpleButton = cast btnChild;
			if (Std.isOfType(btn.upState, DisplayObjectContainer)) {
				label = findDirectTextField(cast(btn.upState, DisplayObjectContainer), "下一页");
			}
		}
		var checks:Array<Dynamic> = [];
		if (title == null) {
			checks.push({name: "cid3-title", found: false, pass: false});
		} else {
			checks.push(horizontalCheck(title, 188.85, "cid3-title"));
		}
		if (label == null) {
			checks.push({name: "cid5-button-label", found: false, pass: false});
		} else {
			checks.push(horizontalCheck(label, 2.0, "cid5-button-label"));
		}
		var found = 0;
		var pass = true;
		for (c in (checks:Array<Dynamic>)) {
			if (c.found != false) found++;
			if (c.pass != true) pass = false;
		}
		result.checked = found == 2;
		result.pass = result.checked && pass;
		result.checks = checks;
		return result;
	}

	/** 单字段的水平两链断言（期望值为 placeMatrix tx 像素，容差 0.01）。 */
	@:access(openfl.display.DisplayObject)
	@:access(openfl.text.TextField)
	static function horizontalCheck(tf:TextField, expectTx:Float, name:String):Dynamic {
		var groups = tf.__textEngine.layoutGroups;
		var transformTx = tf.__transform.tx;
		var offsetX = tf.__offsetX;
		var out:Dynamic = {
			name: name,
			found: true,
			pass: false,
			transformTx: transformTx,
			offsetX: offsetX,
			expectPlaceTx: expectTx
		};
		if (groups == null || groups.length == 0) {
			out.error = "无首行 layoutGroup（布局未产出）";
			return out;
		}
		var groupX = groups[0].offsetX;
		var inkX = transformTx + offsetX + groupX;
		out.groupOffsetX = groupX;
		out.inkX = inkX;
		out.transformTxOk = Math.abs(transformTx - expectTx) <= 0.01;
		out.inkXOk = Math.abs(inkX - expectTx) <= 0.01;
		out.pass = out.transformTxOk && out.inkXOk;
		return out;
	}

	/** 拦 console.log/info/warn/error 进全局缓冲（TimelineProbe 同款，
	 * 截断 400 条）。 */
	static function captureConsole():Void {
		#if js
		js.Syntax.code("(function() {
			var buf = globalThis.__hfConsoleLog;
			['log', 'info', 'warn', 'error'].forEach(function(m) {
				console[m] = function() {
					if (buf.length >= 400) {
						if (!buf.capped) { buf.capped = true; buf.push('…（库日志超 400 条，截断）'); }
						return;
					}
					var parts = [];
					for (var i = 0; i < arguments.length; i++) {
						var s = String(arguments[i]);
						parts.push(s.length > 300 ? s.slice(0, 300) + '…' : s);
					}
					buf.push(parts.join(' '));
				};
			});
		})()");
		#end
	}

	// ---- 跨目标 IO 适配（TimelineProbe 同款，仅本工具用） ----

	static function getBytes(path:String):haxe.io.Bytes {
		#if sys
		return sys.io.File.getBytes(path);
		#elseif js
		var fs:Dynamic = js.Syntax.code("require('fs')");
		return haxe.io.Bytes.ofData(fs.readFileSync(path));
		#else
		throw "unsupported target";
		#end
	}

	static function args():Array<String> {
		#if sys
		return Sys.args();
		#elseif js
		var a:Array<String> = js.Syntax.code("typeof process !== 'undefined' ? process.argv.slice(2) : []");
		return a;
		#else
		return [];
		#end
	}

	static function println(s:String):Void {
		#if sys
		Sys.println(s);
		#elseif js
		// 不走 console.log：captureConsole 把 console.* 全拦了
		js.Syntax.code("process.stdout.write({0})", s + "\n");
		#end
	}

	static function exitNow(code:Int):Void {
		#if sys
		Sys.exit(code);
		#elseif js
		js.Syntax.code("process.exit({0})", code);
		#end
	}
}
