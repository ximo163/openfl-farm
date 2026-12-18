package;

import haxe.Json;
import openfl.display.DisplayObjectContainer;
import openfl.display.FrameLabel;
import openfl.display.MovieClip;
import openfl.display.Timeline;
import swf.exporters.animate.AnimateLibrary;
import swf.exporters.animate.AnimateSpriteSymbol;
import swf.exporters.animate.AnimateSymbol;
import t3.TimelineDiff;
import tools.TimelineExtract;
import t3.TimelineSpec;
import tools.TimelineTypes.ActualClip;
import tools.TimelineTypes.AssetSpec;
import tools.TimelineTypes.StepFrame;
import tools.TimelineTypes.StepName;

/**
 * T3 时间轴行为对拍——实跑侧探针 CLI（issue #56）：在 html5 构建产物同一套
 * 运行时（AnimateLibrary + openfl Timeline/MovieClip）上装库、实例化、固定
 * 步长推进，录序列项四件（每步 currentFrame / 帧标签命中 / 循环与终点 /
 * 帧事件），再用 t3.TimelineDiff 对拍期望侧（tools.TimelineExtract 从 swf
 * 结构静态提取），单行 JSON 出结果。期望侧提取与本 CLI 同进程（省一次 node
 * 启动）；Spec/Diff 实现在 test/t3/（stub 类路径被 append-only 的
 * test/tools/*.hx 占死，见 test/tools/import.hx），显式 import t3.* 经
 * -cp test 进链。
 *
 * 用法（node 垫片同 StepAnimate）：
 *   haxe -cp tools -cp test -lib format -lib swf -lib openfl -lib lime \
 *        -js timeline-probe.js -main TimelineProbe
 *   node tools/run-openfl-node.js timeline-probe.js <swf> <lib.zip> [--inject skip-frame]
 *   node tools/run-openfl-node.js timeline-probe.js --batch <listfile>
 * 退出码：单资产 0 通过 / 1 红 / 2 错误（lib 缺失、实例化异常等）；
 * 批量恒 0（逐资产结果在各自 JSON 行里，崩溃只丢未跑的行）。
 *
 * 批量模式（issue #249 规模修正）：清单行 `<swf>\t<zip>` 逐资产跑全流程，
 * 每资产一行 JSON 即时落 stdout（writeSync 同步写，进程中途崩也不丢已出的
 * 行——gate 侧按缺失行逐个降级回单资产重跑归因）。为什么需要：4598 资产
 * 时代单资产一进程的开销大头不是资产工作而是 boot（node 启动 + 探针 js
 * 解析，容器实测 0.5s+ CPU/资产），CI 60 分钟墙进不去（attempt-1 实证门禁
 * 步 40m 未跑完被砍）。批量不共享资产态：每资产重置步号/事件归属/日志缓冲
 * 增量，**加上跨资产进程级静态**（resetCrossAssetStatics 复位 + probeRecord
 * 尾部 lib.unload——RenderProbe 同款，2026-12-18 #249 attempt-3：openfl
 * CanvasGraphics scratch 静态与 Sprite.__constructor 钩子是行间串态通道，
 * T2 已在像素级实证，T3 按同一契约复位）——每行 JSON 与同资产单跑的输出
 * 逐字节同构。注入自检（--inject）只有单资产模式。
 *
 * 推进语义与 tools/StepAnimate.hx 一字不差：stopTree（:107-113）整树先冻结
 * 第 1 帧；每步根 gotoAndStop((currentFrame % totalFrames) + 1)（:79）、
 * stepTree（:116-129）递归对每个多帧子件同式推进（:122 的 totalFrames>1 门），
 * 步后记录。单帧剪辑不记录（不是比对单元——比对侧 clipExtra 用例钉死此点）。
 *
 * 记录目标 = 库里每个多帧 sprite 符号单独实例化（导出名 = symbolsByClassName
 * 键，无导出名 = "#<charId>"），外加主时间轴（键 ""，多帧才记录）：fish_01 的
 * 8 个符号根本没放进主轴（根 1 帧空树），逐个实例化是全覆盖的唯一办法；主轴
 * 符号本体跳过不单独实例化（避免同一符号以文档类名再记一条 → clipExtra）。
 * 每个目标独立走完 steps 步（steps 取期望侧 stepsFor——两侧步数不一致本身就是
 * 资产级红项），事件归属当前推进的树根。
 *
 * 帧事件（序列项四）：包装每个 MovieClip 的 Timeline.__frameScripts 回调
 * （@:privateAccess），触发时记 {step, frame}——帧脚本改播放头（gotoAndPlay 族）
 * 属实跑行为照录；openfl 侧没有原版 AS3 可执行的（scriptSource 空串被丢一族）
 * 记不到事件，期望侧 scriptFrames 非空的剪辑在比对里降级标注（不判红不假绿）。
 * 事件归属按「脚本所在时间轴 == 当前记录目标」（wrapScripts 的 recordRoot 判等，
 * 2026-12-17 #249 修正）——嵌套 SymbolClass 绑定子件的帧脚本在父级目标里执行
 * 但不冒泡成父级的事件（父级期望侧 scriptFrames 空，会假红）；子件自己也是
 * 独立记录目标，同一事件在那边照录，不漏不双记。
 *
 * 零帧 sprite（frameCount=0 的 DefineSprite，wild_ui_v_10 字节级实证 id=7/16）：
 * 原版 Flash 惰性空对象；swf 库 AnimateTimeline.enterFrame 未设防（frames[0]
 * 直索引崩整树）。patchZeroFrameTimeline() 按 Flash 原义补惰性——frames 空的
 * 时间轴 enterFrame 直返，非空逐位透传。探针环境胶水，不进 src/shim。
 *
 * --inject skip-frame：注入式自检（完成标准 2）——第一个记录目标第 2 步多跳
 * 1 帧gotoAndStop((cur % total) + 2)，门禁必须红在第 2 步 currentFrame。
 */
class TimelineProbe {
	/** 当前步号（1 基；0 = 未开始推进，实例化期触发的事件不计）。 */
	private static var curStep:Int = 0;
	/** 当前记录目标的事件数组（null = 不归属任何目标）。 */
	private static var curEvents:Array<StepFrame> = null;
	/** 库侧 trace 缓冲（帧脚本求值错/缺字体等，都被库吞掉不抛）。 */
	private static var scriptLog:Array<String> = [];
	/** 库侧 console 输出缓冲（lime.utils.Log 直连 console.info/warn/error，
	 * 绕过 haxe.Log.trace；由 captureConsole 填）。 */
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__tlConsoleLog != 'undefined' ? globalThis.__tlConsoleLog : (globalThis.__tlConsoleLog = [])");

	static function main() {
		// swf/openfl 库在 js 上报错两条路都不抛只打日志：haxe trace（缺字体
		// 警告一类）和 lime.utils.Log → console.info/error（AnimateTimeline 帧
		// 脚本求值错，AnimateTimeline.hx:569）。都会冲掉「单行 JSON」stdout
		// 契约——分别改道进缓冲随 JSON 出，openfl 侧证据留在报告里；探针自
		// 己的 println 走 process.stdout.write，不经 console 不被拦。
		haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos):Void {
			if (scriptLog.length < 200) {
				var s = Std.string(v);
				scriptLog.push(s.length > 300 ? s.substr(0, 300) + "…" : s);
			}
		};
		captureConsole();
		patchZeroFrameTimeline();
		var a = args();

		// 批量模式（类头「批量模式」节）：--batch 吃掉第一个位置参数时转入
		var batch:String = null;
		var rest:Array<String> = [];
		{
			var i = 0;
			while (i < a.length) {
				if (a[i] == "--batch" && i + 1 < a.length) {
					batch = a[i + 1];
					i += 2;
				} else {
					rest.push(a[i]);
					i += 1;
				}
			}
		}
		if (batch != null) {
			runBatch(batch);
			return;
		}

		var r = runOne(rest);
		if (r == null) {
			println("用法: timeline-probe.js <swf> <lib.zip> [--inject skip-frame]");
			println("      timeline-probe.js --batch <listfile>");
			exitNow(2);
			return;
		}
		println(Json.stringify(r.out));
		exitNow(r.code);
	}

	/** 单资产全流程（原 main 的主体）：期望侧提取 → 实跑推进 → 比对。
	 * 返回 {out, code}；参数非法返回 null。状态复位在入口做全（步号/事件归属
	 * /日志缓冲增量），批量模式逐资产调用时行间不串态。 */
	static function runOne(a:Array<String>):{out:Dynamic, code:Int} {
		curStep = 0;
		curEvents = null;
		installDeterministicRandom();
		var scriptBase = scriptLog.length;
		var consoleBase = consoleLog.length;

		var out:Dynamic = {};
		var code = 2;
		if (a.length < 2) return null;
		try {
			var swf = a[0];
			var zip = a[1];
			// 注入标记两种形态都收：--inject skip-frame（两 token）或合写单 token
			var inject = false;
			var i = 2;
			while (i < a.length) {
				var f = a[i];
				if (f == "--inject" && i + 1 < a.length && a[i + 1] == "skip-frame") {
					inject = true;
					i += 2;
				} else if (f == "--inject" || f == "--inject skip-frame" || f == "skip-frame") {
					inject = true;
					i += 1;
				} else {
					out.error = "未知参数: " + f + "（只支持 --inject skip-frame）";
					return {out: out, code: 2};
				}
			}
			out.inject = inject ? "skip-frame" : null;

			// ---- 期望侧：swf 结构静态提取 ----
			var structure = TimelineExtract.extractStructure(assetOf(swf), getBytes(swf));
			out.via = structure.via;
			var spec:AssetSpec = TimelineSpec.parseAssetStructure(structure.json);
			var steps = TimelineSpec.stepsFor(spec);
			out.asset = spec.asset;
			out.steps = steps;

			// ---- 实跑侧：装库、实例化、固定步长推进 ----
			var record:Dynamic = probeRecord(zip, spec, steps, inject);
			out.record = record;
			out.recordedClips = record.clips.length;

			// ---- 比对 + 报告 ----
			var report = TimelineDiff.compare(spec, Json.stringify(record));
			out.pass = report.pass;
			out.downgraded = report.downgraded;
			out.render = TimelineDiff.render(report);
			code = report.pass ? 0 : 1;
		} catch (e:Dynamic) {
			out.error = "异常: " + e + "\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
			code = 2;
		}
		// 日志缓冲按本资产的增量并入（批量模式行间不串：单跑时增量即全部）
		var all = scriptLog.slice(scriptBase).concat(consoleLog.slice(consoleBase));
		if (all.length > 0) out.scriptLog = all; // JSON 转义换行，仍是单行
		return {out: out, code: code};
	}

	/** 批量模式（类头「批量模式」节）：清单行 `<swf>\t<zip>` 逐资产 runOne，
	 * 每资产一行 JSON 即时落 stdout。进程级错误（清单不存在）退 2；资产级
	 * 错误全在各自 JSON 行的 error 字段，进程恒退 0——gate 侧缺行的资产自己
	 * 降级回单资产重跑归因。注入不支持（自检是单资产语义）。 */
	static function runBatch(batchFile:String):Void {
		var listText:String;
		try {
			listText = getString(batchFile);
		} catch (e:Dynamic) {
			println(Json.stringify({batchError: "清单读取失败: " + batchFile + " —— " + e}));
			exitNow(2);
			return;
		}
		for (line in listText.split("\n")) {
			if (StringTools.trim(line) == "") continue;
			var parts = line.split("\t");
			if (parts.length != 2) {
				println(Json.stringify({batchError: "清单行格式坏（须 `<swf>\\t<zip>`）: " + line}));
				continue;
			}
			var r = runOne(parts);
			println(Json.stringify(r.out));
		}
		exitNow(0);
	}

	// ---- 探针本体 ----

	static function probeRecord(zip:String, spec:AssetSpec, steps:Int, inject:Bool):Dynamic {
		// 评估态上 AnimateLibrary 的 static 初始化不会跑（构造时 instances 仍为
		// null → Null Access），先补上（StepAnimate 同款防御）
		if (@:privateAccess AnimateLibrary.instances == null) {
			@:privateAccess AnimateLibrary.instances = new Map();
		}
		// 行间隔离（RenderProbe 同款，2026-12-18 #249 attempt-3）：符号实例化经
		// Sprite.__constructor 静态钩子——实例化中途炸会留残渣，下一资产的下一
		// 个裸 new Sprite 会被附上前资产的时间轴；逐资产 null 回新进程初态。
		// CanvasGraphics scratch 静态同理复位（T3 不光栅化吃不到像素差，但「与
		// 单跑逐字节同构」的契约按同清单执行，防住未来包装层引入渲染的那天）。
		resetCrossAssetStatics();
		var lib:AnimateLibrary = null;
		var loadError:String = null;
		AnimateLibrary.loadFromBytes(cast getBytes(zip)).onComplete(function(l) {
			lib = cast l;
		}).onError(function(e) {
			loadError = Std.string(e);
		});
		if (lib == null) throw "AnimateLibrary 加载失败: " + loadError;

		var err:Dynamic = null;
		var result:Dynamic = null;
		try {
			// 记录目标：主时间轴（多帧才记）+ 每个多帧 sprite 符号（跳过主轴符号本体）
			var targets:Array<{key:String, clip:MovieClip}> = [];
			var rootClip:MovieClip = lib.getMovieClip("");
			if (rootClip != null && rootClip.totalFrames > 1) {
				targets.push({key: "", clip: rootClip});
			}
			var rootSym:AnimateSymbol = @:privateAccess lib.root;
			for (sym in @:privateAccess lib.symbols) {
				if (sym == rootSym) continue;
				if (!Std.isOfType(sym, AnimateSpriteSymbol)) continue;
				var spriteSym:AnimateSpriteSymbol = cast sym;
				if (spriteSym.frames.length < 2) continue; // 单帧不是比对单元
				var key = sym.className != null ? sym.className : "#" + sym.id;
				var instance = @:privateAccess spriteSym.__createObject(lib);
				if (instance == null || !Std.isOfType(instance, MovieClip)) {
					// 自定义基类不是 MovieClip（无时间轴）：不记录 → 比对侧 clipMissing 红，
					// 诚实暴露「探针无法实例化」而不是静默放过
					continue;
				}
				targets.push({key: key, clip: cast instance});
			}

			var injectDone = false;
			var injectKey:String = null;
			var clips:Array<Dynamic> = [];
			for (t in targets) {
				// 注入只打第一个记录目标（「人为改坏一处」，完成标准 2）
				var doInject = inject && !injectDone;
				if (doInject) {
					injectDone = true;
					injectKey = t.key;
				}
				clips.push(advanceAndRecord(t.key, t.clip, steps, doInject));
			}
			result = {
				asset: spec.asset,
				steps: steps,
				clips: clips,
				injectKey: injectKey
			};
		} catch (e:Dynamic) {
			err = e;
		}
		// 逐资产卸载（RenderProbe 同款注释，#249 attempt-3）：swf 库自带 unload()
		// 是 canonical 进程级清理（instances/bindings/位图缓存三处全局），批量
		// 行间不串态以它收尾；出错路径也照卸（Haxe 无 finally，err 暂存后重抛）。
		unloadLib(lib);
		if (err != null) throw err;
		return result;
	}

	/** 跨资产进程级静态复位（RenderProbe 同名函数同款，#249 attempt-3，依据链
	 * 见 RenderProbe.resetCrossAssetStatics 注释）：CanvasGraphics scratch 静态
	 * + Sprite.__constructor 全部 null 回新进程初态。全空操作幂等。 */
	static function resetCrossAssetStatics():Void {
		@:privateAccess openfl.display._internal.CanvasGraphics.pendingMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.inversePendingMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.strokePattern = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.bitmapStroke = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.bitmapStrokeMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.fillScale9Bounds = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.strokeScale9Bounds = null;
		@:privateAccess openfl.display.Sprite.__constructor = null;
	}

	/** 逐资产卸载（RenderProbe.unloadLib 同款，#249 attempt-3）。 */
	static function unloadLib(lib:AnimateLibrary):Void {
		if (lib == null) return;
		try {
			lib.unload();
		} catch (e:Dynamic) {
			// 卸载是批量隔离内务，失败不否决本资产已定型结果
		}
	}

	/** 单个目标：整树冻结 → steps 步推进 → 序列项四件。 */
	static function advanceAndRecord(key:String, clip:MovieClip, steps:Int, doInject:Bool):ActualClip {
		var frames:Array<Int> = [];
		var labels:Array<StepName> = [];
		var events:Array<StepFrame> = [];
		var loops = 0;

		stopTree(clip);
		curEvents = events;
		curStep = 0;
		wrapScripts(clip, clip);

		for (s in 1...steps + 1) {
			curStep = s;
			if (clip.totalFrames > 1) {
				// 注入：第 2 步多跳一帧（正常 +1）——门禁须红在第 2 步 currentFrame
				var advance = doInject && s == 2 ? 2 : 1;
				clip.gotoAndStop((clip.currentFrame % clip.totalFrames) + advance);
			}
			stepTree(clip);
			frames.push(clip.currentFrame);
			if (clip.currentFrame == 1) loops++;
			for (fl in clip.currentLabels) {
				if (fl.frame == clip.currentFrame) labels.push({step: s, name: fl.name});
			}
		}

		curEvents = null;
		curStep = 0;
		return {
			key: key,
			frames: frames,
			labels: labels,
			loops: loops,
			endFrame: frames.length > 0 ? frames[frames.length - 1] : 1,
			frameEvents: events
		};
	}

	/** 与 StepAnimate.stopTree（:107-113）一致：整树冻结在第 1 帧。 */
	static function stopTree(obj:DisplayObjectContainer):Void {
		if (Std.isOfType(obj, MovieClip)) cast(obj, MovieClip).stop();
		for (i in 0...obj.numChildren) {
			var child = obj.getChildAt(i);
			if (Std.isOfType(child, DisplayObjectContainer)) stopTree(cast(child, DisplayObjectContainer));
		}
	}

	/** 与 StepAnimate.stepTree（:116-129）一致：每步每个多帧子件 +1 带回绕；
	 * 差异仅在 goto 前先包该子件的帧脚本（新出现在本步的子件也要能记事件）。 */
	static function stepTree(obj:DisplayObjectContainer):Void {
		for (i in 0...obj.numChildren) {
			var child = obj.getChildAt(i);
			if (Std.isOfType(child, MovieClip)) {
				var mc:MovieClip = cast child;
				if (mc.totalFrames > 1) {
					wrapScripts(mc, null);
					mc.gotoAndStop((mc.currentFrame % mc.totalFrames) + 1);
				}
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				stepTree(cast(child, DisplayObjectContainer));
			}
		}
	}

	/** 包装树内 MovieClip 的 __frameScripts 回调：触发记 {step, frame} 后调原函数。
	 * 同帧多脚本只包一次（wrapper 上打 __tlWrapped 标记）。
	 *
	 * 归属语义（2026-12-17 #249 修正）：事件只记给「自己时间轴上的脚本」——
	 * recordRoot 非空且 scope === recordRoot 时才进当前目标的事件列。原实现把
	 * 树内一切嵌套子件的帧事件都记在根目标名下（curEvents 全局归属），期望侧
	 * 的 scriptFrames 却是逐剪辑建模：嵌套 SymbolClass 绑定子件（自家有独立
	 * 记录目标）的 stop() 在父级目标记录里冒泡成「期望无帧事件，实测有」假红
	 * ——a1528_0 的 #46/#67、wildanimal_1 的 Wild_Animal_1 等 11 件实证。脚本
	 * 本体照样执行（original 必调）：语义不变，只修归属。嵌套子件的事件在它
	 * 自己的记录目标推进时照录（每个多帧 sprite 都是独立目标，不漏不双记）。 */
	static function wrapScripts(mc:MovieClip, recordRoot:MovieClip):Void {
		var timeline:Timeline = @:privateAccess mc.__timeline;
		if (timeline == null) return;
		var frameScripts:Map<Int, MovieClip->Void> = @:privateAccess timeline.__frameScripts;
		if (frameScripts == null) return;
		for (frame in frameScripts.keys()) {
			var fn:MovieClip->Void = frameScripts.get(frame);
			if (fn == null) continue;
			if (Reflect.field(fn, "__tlWrapped") == true) continue;
			var frameNum = frame;
			var original = fn;
			var wrapper:MovieClip->Void = function(scope:MovieClip):Void {
				if (curEvents != null && curStep >= 1 && recordRoot != null && scope == recordRoot) {
					curEvents.push({step: curStep, frame: frameNum});
				}
				original(scope);
			};
			Reflect.setField(wrapper, "__tlWrapped", true);
			frameScripts.set(frame, wrapper);
		}
	}

	/** swf 路径 → 结构 JSON 的 asset 字段（assets/legacy-assets.txt 的相对路径
	 * 形态）。gate 侧传绝对路径，取最后一个 assets/legacy/ 之后的部分；剥不
	 * 掉就原样（比对两侧 asset 字段一致即可）。 */
	static function assetOf(swfPath:String):String {
		var marker = "assets/legacy/";
		var idx = swfPath.lastIndexOf(marker);
		if (idx >= 0) return swfPath.substr(idx + marker.length);
		return swfPath;
	}

	/** 拦 console.log/info/warn/error 进全局缓冲（只本探针进程内；截断 400 条，
	 * 每条 300 字符）。frameScript 求值错每圈都来一条，不设限 JSON 会爆炸。
	 * 同款重复行去重为「…（本行同款共 N 次）」一条：farmui2 的帧脚本求值错
	 * 300 步步步同一句（「btn is not defined」），不去重 stdout JSON 到 ~162KB
	 * （2026-11-28 #89 CI 实证）——体积越大管道短写/截尾的暴露面越大，证据
	 * 本身一句就够。实现记 slots（原文 → buf 下标），重复时原位重写带计数。 */
	static function captureConsole():Void {
		#if js
		js.Syntax.code("(function() {
			var buf = globalThis.__tlConsoleLog;
			var slots = Object.create(null);
			var counts = Object.create(null);
			['log', 'info', 'warn', 'error'].forEach(function(m) {
				console[m] = function() {
					var parts = [];
					for (var i = 0; i < arguments.length; i++) {
						var s = String(arguments[i]);
						parts.push(s.length > 300 ? s.slice(0, 300) + '…' : s);
					}
					var line = parts.join(' ');
					if (counts[line] != null) {
						counts[line]++;
						buf[slots[line]] = line + '（本行同款共 ' + counts[line] + ' 次）';
						return;
					}
					if (buf.length >= 400) {
						if (!buf.capped) { buf.capped = true; buf.push('…（库日志超 400 条，截断）'); }
						return;
					}
					counts[line] = 1;
					slots[line] = buf.length;
					buf.push(line);
				};
			});
		})()");
		#end
	}

	/** 把 Math.random 换成定种子 mulberry32（探针环境胶水，RenderProbe 同款
	 * ——p1512 的 frame1 脚本 gotoAndPlay(Math.floor(Math.random()*70)) 原版
	 * 本意就是随机相位，不钉种子的话同一份红每跑数值都漂、批量/单跑对不上）。
	 * 装在 runOne 入口而非 main：批量模式逐资产重置，行间不串态、每行与单跑
	 * 逐字节同构。整数运算全在 32 位（Math.imul），跨 node 版本逐位稳定。 */
	static function installDeterministicRandom():Void {
		#if js
		js.Syntax.code("(function() {
			var a = 0x249; // 种子取发现缺口的 issue 号：无语义偏好，只要每次一样
			Math.random = function() {
				a |= 0; a = a + 0x6D2B79F5 | 0;
				var t = Math.imul(a ^ a >>> 15, 1 | a);
				t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
				return ((t ^ t >>> 14) >>> 0) / 4294967296;
			};
		})()");
		#end
	}

	/** 零帧 sprite 时间轴惰性化（探针环境胶水，2026-12-17 issue #249）：
	 * 原版 swf 存在 frameCount=0 的 DefineSprite——wild_ui_v_10 字节级实证
	 * id=7/16（spritemap 转换忠实搬成 frames=[]）。原版 Flash 运行时对这种
	 * sprite 是惰性空显示对象：无帧可播、无内容可渲、不报错；swf 库的
	 * AnimateTimeline.enterFrame 没设防（frames[0].objects 直接索引），挂
	 * 它的时间轴在 attachMovieClip 瞬间整树崩——wild_ui_v_10 资产级错误
	 * 「Cannot read properties of undefined (reading objects)」实证。
	 * 运行时库不能改（haxelib 公共依赖），探针按 Flash 原义补惰性：frames
	 * 为空的时间轴 enterFrame 直返（无帧可进即无事可做）；frames 非空的
	 * 时间轴原样透传，行为逐位不变。与 installDeterministicRandom 同类：
	 * 探针环境胶水，不进 src/shim（游戏代码路径）。 */
	static function patchZeroFrameTimeline():Void {
		#if js
		js.Syntax.code("(function() {
			var T = swf_exporters_animate_AnimateTimeline;
			if (!T || !T.prototype || T.prototype.enterFrame.__zeroFramePatched) return;
			var original = T.prototype.enterFrame;
			var guarded = function(currentFrame) {
				if (this.__symbol != null && this.__symbol.frames != null
						&& this.__symbol.frames.length === 0) {
					return;
				}
				return original.call(this, currentFrame);
			};
			guarded.__zeroFramePatched = true;
			T.prototype.enterFrame = guarded;
		})()");
		#end
	}

	// ---- 跨目标 IO 适配（StepAnimate 同款，仅本工具用） ----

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

	static function getString(path:String):String {
		#if sys
		return sys.io.File.getContent(path);
		#elseif js
		var fs:Dynamic = js.Syntax.code("require('fs')");
		return fs.readFileSync(path, "utf8");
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
		// 不走 console.log：captureConsole 把 console.* 全拦了。也不走
		// process.stdout.write：管道上它是异步缓冲，紧随的 process.exit 会截掉
		// 大 JSON 的尾巴（lessons #57 farmui2 280KB 丢 60KB 实证；farmui2 T3 的
		// ~162KB JSON 在 CI 上同样截尾——web-build 红在「stdout 末行不是 JSON」，
		// #89 两次 attempt 同因）。writeSync 也可能短写（POSIX 管道 write 不保证
		// 全量，实测 reader 早退时 1MB 只落 219KB），循环到写完才是真同步落盘。
		// writeSync(1, buf, off, len) 的返回是**字节**数——串里有中文（报告行
		// 「跑偏/降级」等）按字符下标切片会错位，先一次转 Buffer 再按字节偏移写。
		js.Syntax.code("(function(fs, line) {
			var buf = Buffer.from(line, 'utf8');
			var off = 0;
			while (off < buf.length) {
				try {
					off += fs.writeSync(1, buf, off, buf.length - off);
				} catch (e) {
					if (e && e.code === 'EAGAIN') continue;
					break; // EPIPE/EBADF：读者已走，再写也是错——别死循环
				}
			}
		})({0}, {1})", js.Syntax.code("require('fs')"), s + "\n");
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
