package;

import haxe.Json;
import openfl.display.BitmapData;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.geom.Matrix;
import swf.exporters.animate.AnimateBitmapSymbol;
import swf.exporters.animate.AnimateButtonSymbol;
import swf.exporters.animate.AnimateDynamicTextSymbol;
import swf.exporters.animate.AnimateFontSymbol;
import swf.exporters.animate.AnimateLibrary;
import swf.exporters.animate.AnimateShapeSymbol;
import swf.exporters.animate.AnimateSpriteSymbol;
import swf.exporters.animate.AnimateStaticTextSymbol;
import swf.exporters.animate.AnimateSymbol;
import t3.TimelineSpec;
import tools.BaselineFile;
import tools.RenderDiff;
import tools.RenderHash;
import tools.RenderPlan;
import tools.RenderTypes.BaselineDoc;
import tools.RenderTypes.BaselineEntry;
import tools.RenderTypes.CurrentShot;
import tools.RenderTypes.ShotImage;
import tools.RenderTypes.ShotPlan;
import tools.TimelineExtract;
import tools.TimelineTypes.AssetSpec;

/**
 * T2 资产渲染对拍——实拍侧探针 CLI（issue #57）：在 html5 构建产物同一套运行时
 * （AnimateLibrary + openfl Timeline/MovieClip + BitmapData.draw）上装库、逐
 * 符号 gotoAndStop 关键帧/固定步长推进，逐拍点软光栅化截图（SoftCanvas 把
 * openfl 的 CanvasRenderer 调用落到自研软画布——无头 node 里唯一的本地图
 * 通道，探路结论见类头「通道」节），出单行 JSON：比对模式（--baseline）对
 * 自回归基线逐拍点哈希对拍，更新模式（--update）吐本资产的基线条目。
 *
 * 通道（issue #57 探路结论，2026-11-24 容器内实测）：
 * - web-smoke 浏览器截图通道 CI-only（容器无浏览器），本地不可用；
 * - node 侧唯一可行 = 软光栅化：SoftCanvas.installNode() 把 document.createElement
 *   的 canvas 换成软画布元素 + 注册 Path2D/DOMMatrix/HTMLCanvasElement 全局，
 *   BitmapData.draw(clip) → CanvasRenderer → 软画布 context 的既有着色路径
 *   全部落到自研栅格化器（fish_01/farmui1 全符号渲染实测通过、双跑确定）。
 *   位图经 DecodingImage 顶替 globalThis.Image 同步解码（PNG 真像素；JPEG
 *   format 无解码器 → 真实宽高 + 黑像素兜底，计数进报告）。
 *
 * 确定性：69 个 bundle 的 scriptSource 全量扫描只有 farmui1 一处非确定源——
 * a_151 第 1 帧脚本 this.gotoAndPlay(Math.floor(Math.random() * 100))（原版
 * AS3 本意就是随机相位；T3 步进从第 2 帧起恰不进第 1 帧而躲过）。探针在装
 * 库前把 Math.random 换成定种子的 mulberry32：脚本照原样执行（行为语义不
 * 动），每次取同值——自回归基线才可比。属探针环境胶水，不碰翻译侧。
 *
 * 拍点（RenderPlan 契约，ClipSpec 侧）：
 * - 静态：起点帧 + 各标签帧（gotoAndStop 语义；单帧符号也拍——「逐符号」）；
 * - 播放：0 基步号 {0 起点、中间、回绕、k 网格}，推进语义与 T3 一字不差
 *   （root gotoAndStop((cur%total)+1) + stepTree 子件同式 +1）。
 *
 * 记录目标 = 主时间轴（键 ""，含单帧）+ 每个 sprite 符号实例化（含单帧——
 * T2 与 T3 的差别：截图覆盖单帧符号）+ 非 MovieClip 的 DisplayObject 容器
 * 符号（自定义基类 Sprite 族：仅静态拍点）。主轴符号本体跳过（T3 同款），
 * 位图/形状/文本/按钮符号不单独实例化——都是叶子，由引用它们的 sprite/主轴
 * 截图间接覆盖（覆盖数进 census 报告）。
 *
 * 用法（node 垫片与 StepAnimate/TimelineProbe 同款）：
 *   haxe -cp tools -cp test -lib format -lib swf -lib openfl -lib lime \
 *        -js render-probe.js -main RenderProbe
 *   node tools/run-openfl-node.js render-probe.js <swf> <lib.zip> \
 *        [--baseline <file>] [--update] [--k 10] [--inject scale]
 *   node tools/run-openfl-node.js render-probe.js --batch <listfile> \
 *        [--baseline <file>] [--update] [--k 10]
 * 退出码：单资产 0 通过/更新完成 / 1 比对红 / 2 错误（lib 缺失、基线文件坏等）；
 * 批量恒 0（逐资产结果在各自 JSON 行里，崩溃只丢未跑的行）。
 *
 * 批量模式（issue #249 规模修正）：清单行 `<swf>\t<zip>` 逐资产跑 runOne，
 * 每资产一行 JSON **即时**落 stdout（writeSync 同步写，进程中途崩也不丢已出
 * 的行——gate 侧按缺失行逐个降级回单资产重跑）。为什么需要：4598 资产时代
 * 单资产一进程的开销大头根本不是资产工作而是 boot（node 启动 + 94k 行探针
 * js 解析，容器实测 0.5s+ CPU/资产，p1001 十拍点总耗 2.7s 里 boot 占 2.5s），
 * CI 60 分钟墙进不去。批量不共享任何资产态：每资产重置随机种子/计数器/日志
 * 缓冲增量 **加上跨资产进程级静态**（见 resetCrossAssetStatics 与 runOne 尾部
 * 的 lib.unload——2026-12-18 #249 attempt-3 实证：openfl CanvasGraphics 的
 * pendingMatrix 一族 render() 自身不复位，前资产最后一笔填充的渐变矩阵被
 * 下一资产的第一笔填充吃进 CTM，M·M⁻¹ 浮点不可逆留下 1e-16 漂移，路径坐标
 * 第 15 位有效数字移位、一个 AA 覆盖像素翻转，哈希就变——CardsGameWindowActivity
 * _v_0 → Crop_2_2|#2|f1 的 cbb5696d→fae03f88 一字节差实证）。每行 JSON 与同
 * 资产单跑的输出逐字节同构（确定性由复位保证）。
 * 注入自检（--inject）只有单资产模式（「人为改坏一处」语义按首个目标定义）。
 *
 * --inject scale：注入式自检（issue #57 完成标准 2）——第一个记录目标
 * scaleX=2 再拍，画面尺寸/像素全变，门禁必须红在该目标的拍点键上。
 */
typedef ParsedArgs = {
	swf:String,
	zip:String,
	baseline:String,
	update:Bool,
	inject:Bool,
	k:Int,
	batch:String,
};

class RenderProbe {
	/** 库侧 trace 缓冲（缺字体警告一类被库吞掉不抛，改道进报告）。 */
	private static var scriptLog:Array<String> = [];
	/** 实例化即失败的符号（如实计数：坏数据符号没有可拍的渲染面）。 */
	private static var instantiateFails:Array<String> = [];
	private static var instantiateFailCount:Int = 0;
	/** 库侧 console 输出缓冲（lime.utils.Log 直连 console.*，绕开 haxe trace）。 */
	private static var consoleLog:Array<String> = js.Syntax.code(
		"typeof globalThis.__rpConsoleLog != 'undefined' ? globalThis.__rpConsoleLog : (globalThis.__rpConsoleLog = [])");

	static function main() {
		// swf/openfl 库在 js 上报错两条路都不抛只打日志（haxe trace 与
		// lime.utils.Log → console.*）——都改道进缓冲随 JSON 出，保住「单行
		// JSON」stdout 契约；探针自己的 println 走 process.stdout.write。
		haxe.Log.trace = function(v:Dynamic, ?infos:haxe.PosInfos):Void {
			if (scriptLog.length < 200) {
				var s = Std.string(v);
				scriptLog.push(s.length > 300 ? s.substr(0, 300) + "…" : s);
			}
		};
		captureConsole();
		var a = args();
		var parsed = parseArgs(a);
		if (parsed == null) {
			println("用法: render-probe.js <swf> <lib.zip> [--baseline <file>] [--update] [--k 10] [--inject scale]");
			println("      render-probe.js --batch <listfile> [--baseline <file>] [--update] [--k 10]");
			exitNow(2);
			return;
		}

		// 渲染通道安装与随机种子（进程级一次：装通道是幂等的；种子在 runOne
		// 每资产重装，批量模式行输出与同资产单跑同构的保证）
		SoftCanvas.installNode();
		DecodingImage.install();

		if (parsed.batch != null) {
			runBatch(parsed);
			return;
		}

		var r = runOne(parsed.swf, parsed.zip, parsed.baseline, parsed.update, parsed.inject, parsed.k);
		println(Json.stringify(r.out));
		exitNow(r.code);
	}

	/** 单资产全流程（原 main 的主体）：结构侧步数 → 实拍 → 覆盖数 → 比对/更新。
	 * 返回 {out, code}，out 即单行 JSON 的内容（scriptLog 已并入）。
	 * 状态复位在入口做全：随机种子、实例化失败计数、解码与软画布计数器、日志
	 * 缓冲增量——批量模式逐资产调用时行间不串态（单跑进程本就全部初始态）。 */
	static function runOne(swf:String, zip:String, baseline:String, update:Bool, inject:Bool, k:Int):{out:Dynamic, code:Int} {
		installDeterministicRandom();
		DecodingImage.resetCounters();
		instantiateFails = [];
		instantiateFailCount = 0;
		SoftCanvasContext.fillTextCalls = 0;
		SoftCanvasContext.fallbackImageSources = 0;
		resetCrossAssetStatics();
		var scriptBase = scriptLog.length;
		var consoleBase = consoleLog.length;

		var lib:AnimateLibrary = null;
		var out:Dynamic = {};
		var code = 2;
		try {
			// ---- 结构侧：资产级步数（T3 stepsFor 同式）----
			var structure = TimelineExtract.extractStructure(assetOf(swf), getBytes(swf));
			var spec:AssetSpec = TimelineSpec.parseAssetStructure(structure.json);
			var steps = TimelineSpec.stepsFor(spec);
			out.asset = spec.asset;
			out.steps = steps;
			out.k = k;

			// ---- 实拍 ----
			lib = loadLib(zip);
			out.census = census(lib);
			var targets = enumTargets(lib);
			out.targets = targets.length;
			var shots:Array<CurrentShot> = [];
			var injectKey = null;
			var injectDone = false;
			for (t in targets) {
				// 注入只打第一个「有可见画面」的记录目标（「人为改坏一处」，
				// 完成标准 2）。空渲染目标不行：如 Crop_1056_3 主轴拍点 0×0，
				// scaleX=2 后仍是空拍点，注入不红 → 自检假阴。全空资产选不出
				// 目标时 inject 报 null，gate 侧按自检失败报出来。
				var bounds = t.clip.getBounds(t.clip);
				var doInject = inject && !injectDone && bounds.width > 0 && bounds.height > 0;
				if (doInject) {
					injectDone = true;
					injectKey = t.key;
					t.clip.scaleX = 2;
				}
				shootTarget(t, spec.asset, steps, k, shots);
			}
			out.inject = inject ? injectKey : null;
			out.shots = shots.length;

			// ---- 覆盖数（盲区如实计数，见 DecodingImage/SoftCanvasContext 类头）----
			out.coverage = {
				png: DecodingImage.decodedPng,
				jpg: DecodingImage.decodedJpeg,
				decodeFail: DecodingImage.decodeFailures.slice(0, 8),
				fillTextCalls: SoftCanvasContext.fillTextCalls,
				fallbackImageSources: SoftCanvasContext.fallbackImageSources,
				instantiateFailCount: instantiateFailCount,
				instantiateFails: instantiateFails.slice(0, 16)
			};

			if (update) {
				// 更新模式：吐本资产条目（gate 合并进全局基线文件），不比对
				var entries:Array<BaselineEntry> = [];
				for (shot in shots) {
					entries.push({
						hash: RenderHash.imageHash(shot.image),
						width: shot.image.width,
						height: shot.image.height
					});
				}
				// 条目与拍点一一对应：shot.key 在 entries 同下标（gate 侧 zip 合并）
				var entryKeys = [for (s in shots) s.key];
				out.mode = "update";
				out.entries = entries;
				out.entryKeys = entryKeys;
				out.pass = true;
				code = 0;
			} else {
				// 比对模式：本资产条目子集比对（基线文件是全资产共库的）
				if (baseline == null) {
					out.error = "比对模式须给 --baseline <file>（或用 --update 生成基线）";
					code = 2;
				} else {
					var baselineJson = getString(baseline);
					var doc:BaselineDoc = BaselineFile.parse(baselineJson);
					var filtered = filterAsset(doc, spec.asset);
					var report = RenderDiff.compareShots(shots, filtered);
					out.mode = "compare";
					out.pass = report.pass;
					out.failed = report.failed;
					out.missing = report.missing;
					out.extra = report.extra;
					out.render = RenderDiff.render(report);
					code = report.pass ? 0 : 1;
				}
			}
		} catch (e:Dynamic) {
			out.error = "异常: " + e + "\n" + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
			code = 2;
		}
		unloadLib(lib);
		// 日志缓冲按本资产的增量并入（批量模式行间不串：单跑时增量即全部）
		var all = scriptLog.slice(scriptBase).concat(consoleLog.slice(consoleBase));
		if (all.length > 0) out.scriptLog = all; // JSON 转义换行，仍是单行
		return {out: out, code: code};
	}

	/** 跨资产进程级静态复位（批量模式逐资产调用时的行间隔离，#249 attempt-3）。
	 * 依据链：
	 * - openfl 的 CanvasGraphics.render()（haxelib 9.5.2 :1987 起）每次渲染只
	 *   初始化 fillCommands/strokeCommands/hasFill/hasStroke/bitmapFill/
	 *   bitmapRepeat/windingRule——**pendingMatrix/inversePendingMatrix/
	 *   strokePattern/bitmapStroke/bitmapStrokeMatrix/fillScale9Bounds/
	 *   strokeScale9Bounds 七个私有 static 不在复位清单**（scratch 语义是「填充
	 *   进行中」的暂存，openfl 假定渲染一口气跑完；资产尾部最后一笔填充若留
	 *   下非空 pendingMatrix，会被下一资产第一笔填充照吃不误）。像素级实证见
	 *   类头：transform(M) 后 transform(M⁻¹) 浮点不可逆（M·M⁻¹≠I 精确成立），
	 *   CTM 末位漂移 → 路径累积坐标第 15 位有效数字移位 → AA 覆盖像素翻转
	 *   → MD5 变。单跑进程进场时这些 static 全是 null，批量要逐字节同构，
	 *   逐资产照抄该初态。
	 * - Sprite.__constructor（AnimateSpriteSymbol.__init 每符号设值、Sprite
	 *   new() 消费即清——实例化中途炸会留残渣，下一资产的下一个裸 new Sprite
	 *   会被附上前资产的时间轴）。null 回新进程初态。
	 * 全空操作幂等：首个资产/单跑模式调用是无操作（本来就全 null）。 */
	static function resetCrossAssetStatics():Void {
		@:privateAccess openfl.display._internal.CanvasGraphics.pendingMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.inversePendingMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.strokePattern = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.bitmapStroke = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.bitmapStrokeMatrix = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.fillScale9Bounds = null;
		@:privateAccess openfl.display._internal.CanvasGraphics.strokeScale9Bounds = null;
		@:privateAccess Sprite.__constructor = null;
	}

	/** 逐资产卸载（批量模式行间隔离的另一半，#249 attempt-3）：swf 库自带
	 * unload() 就是 canonical 的进程级清理（AnimateLibrary.hx:447-469：
	 * instances.remove(uuid)、逐 className unregisterBinding、逐位图符号
	 * Assets.cache.removeBitmapData）——这三处全局只增不减的话，位图路径
	 * 跨资产撞名会吃到前资产的缓存像素。单跑进程跑完即退，卸载无可观察差异；
	 * 批量必须逐资产照做。卸载失败不让资产结果从「成功」翻成「错误」——
	 * out 的像素/条目在卸载前已全部定型，清账失败不否决已拍下的画面。 */
	static function unloadLib(lib:AnimateLibrary):Void {
		if (lib == null) return;
		try {
			lib.unload();
		} catch (e:Dynamic) {
			// 同上注释：卸载是批量隔离内务，失败不否决本资产已定型结果
		}
	}

	/** 批量模式（类头「批量模式」节）：清单行 `<swf>\t<zip>` 逐资产 runOne，
	 * 每资产一行 JSON 即时落 stdout。进程级错误（清单不存在/行格式坏）退 2；
	 * 资产级错误全在各自 JSON 行的 error 字段，进程恒退 0——gate 侧缺行的
	 * 资产自己降级回单资产重跑归因。 */
	static function runBatch(parsed:ParsedArgs):Void {
		var listText:String;
		try {
			listText = getString(parsed.batch);
		} catch (e:Dynamic) {
			println(Json.stringify({batchError: "清单读取失败: " + parsed.batch + " —— " + e}));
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
			var r = runOne(parts[0], parts[1], parsed.baseline, parsed.update, false, parsed.k);
			println(Json.stringify(r.out));
		}
		exitNow(0);
	}

	// ---- 参数 ----

	static function parseArgs(a:Array<String>):ParsedArgs {
		// --batch 形态不定位置参数（清单文件自身就是资产清单）；单资产形态
		// 照旧首两个位置参数 swf/zip。两种形态共用旗标位。
		var batch:String = null;
		var positional:Array<String> = [];
		var baseline:String = null;
		var update = false;
		var inject = false;
		var k = 10;
		var i = 0;
		while (i < a.length) {
			var f = a[i];
			if (f == "--batch" && i + 1 < a.length) {
				batch = a[i + 1];
				i += 2;
			} else if (f == "--baseline" && i + 1 < a.length) {
				baseline = a[i + 1];
				i += 2;
			} else if (f == "--update") {
				update = true;
				i += 1;
			} else if (f == "--inject" && i + 1 < a.length && a[i + 1] == "scale") {
				inject = true;
				i += 2;
			} else if (f == "--k" && i + 1 < a.length) {
				k = Std.parseInt(a[i + 1]);
				if (k == null) return null;
				i += 2;
			} else if (!StringTools.startsWith(f, "--")) {
				positional.push(f);
				i += 1;
			} else {
				return null;
			}
		}
		if (batch != null) {
			return {swf: null, zip: null, baseline: baseline, update: update, inject: false, k: k, batch: batch};
		}
		if (positional.length < 2) return null;
		return {swf: positional[0], zip: positional[1], baseline: baseline, update: update, inject: inject, k: k, batch: null};
	}

	// ---- 库装载与目标枚举 ----

	static function loadLib(zip:String):AnimateLibrary {
		// 评估态上 AnimateLibrary 的 static 初始化不会跑（StepAnimate 同款防御）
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
		return lib;
	}

	/** 记录目标（语义见类头）：主轴 "" + 每个 sprite 符号（含单帧、含非
	 * MovieClip 容器——后者仅静态拍点），主轴符号本体跳过。 */
	static function enumTargets(lib:AnimateLibrary):Array<{key:String, clip:DisplayObjectContainer}> {
		var targets:Array<{key:String, clip:DisplayObjectContainer}> = [];
		var rootClip:MovieClip = lib.getMovieClip("");
		if (rootClip != null) {
			targets.push({key: "", clip: rootClip});
		}
		var rootSym:AnimateSymbol = @:privateAccess lib.root;
		for (sym in @:privateAccess lib.symbols) {
			if (sym == rootSym) continue;
			if (!Std.isOfType(sym, AnimateSpriteSymbol)) continue;
			var spriteSym:AnimateSpriteSymbol = cast sym;
			var key = sym.className != null ? sym.className : "#" + sym.id;
			var instance:Dynamic = null;
			try {
				instance = @:privateAccess spriteSym.__createObject(lib);
			} catch (e:Dynamic) {
				// 实例化即炸的符号（levelUpUI_v_1 有一个 frames 空数组的 sprite：
				// AnimateTimeline.init 读 frames[0].objects 抛 TypeError）——真实
				// html5 运行时同样炸，没有可拍的渲染面：如实计数进报告，不让
				// 一个坏符号毁掉整资产其余符号的比对（T3 单帧门天然跳过它，
				// T2 含单帧才踩到）。
				if (instantiateFails.length < 16) {
					instantiateFails.push(key + ": " + Std.string(e).split("\n")[0]);
				}
				instantiateFailCount++;
				continue;
			}
			if (instance == null || !Std.isOfType(instance, DisplayObjectContainer)) {
				continue; // 非容器符号：census 里留计数，不虚造拍点
			}
			targets.push({key: key, clip: cast instance});
		}
		return targets;
	}

	/** 符号类型普查（覆盖数进报告：没进 targets 的类型是叶子，被父级间接覆盖）。 */
	static function census(lib:AnimateLibrary):Dynamic {
		var counts = {
			sprite: 0,
			bitmap: 0,
			shape: 0,
			staticText: 0,
			dynamicText: 0,
			button: 0,
			font: 0,
			other: 0
		};
		for (sym in @:privateAccess lib.symbols) {
			if (Std.isOfType(sym, AnimateSpriteSymbol)) {
				counts.sprite++;
			} else if (Std.isOfType(sym, AnimateBitmapSymbol)) {
				counts.bitmap++;
			} else if (Std.isOfType(sym, AnimateShapeSymbol)) {
				counts.shape++;
			} else if (Std.isOfType(sym, AnimateStaticTextSymbol)) {
				counts.staticText++;
			} else if (Std.isOfType(sym, AnimateDynamicTextSymbol)) {
				counts.dynamicText++;
			} else if (Std.isOfType(sym, AnimateButtonSymbol)) {
				counts.button++;
			} else if (Std.isOfType(sym, AnimateFontSymbol)) {
				counts.font++;
			} else {
				counts.other++;
			}
		}
		return counts;
	}

	// ---- 拍点执行 ----

	/** 单目标：静态拍点（gotoAndStop 关键帧）→ 播放拍点（固定步长推进）。 */
	static function shootTarget(t:{key:String, clip:DisplayObjectContainer}, asset:String, steps:Int, k:Int,
			shots:Array<CurrentShot>):Void {
		var clipSpec = runtimeSpec(t.key, t.clip);
		// 静态拍点：先冻结整树（fresh 实例子件本在第 1 帧，双保险），逐关键帧
		// gotoAndStop 后截——子件停在自己第 1 帧（goto 重建的子件从其第 1 帧起）
		stopTree(t.clip);
		for (sp in RenderPlan.staticShots(clipSpec)) {
			if (Std.isOfType(t.clip, MovieClip)) {
				cast(t.clip, MovieClip).gotoAndStop(sp.index);
			}
			shots.push({key: BaselineFile.shotKey(asset, t.key, sp.id), image: shoot(t.clip)});
		}
		// 播放拍点：整树回第 1 帧重启，0 基步号推进（T3 步进式同款）
		var plays = RenderPlan.playbackShots(clipSpec, steps, k);
		if (plays.length > 0) {
			resetTree(t.clip);
			var wanted = new Map<Int, Bool>();
			for (p in plays) wanted.set(p.index, true);
			if (wanted.exists(0)) {
				shots.push({key: BaselineFile.shotKey(asset, t.key, "s0"), image: shoot(t.clip)});
			}
			var maxStep = plays[plays.length - 1].index;
			for (s in 1...maxStep + 1) {
				stepOnce(t.clip);
				if (wanted.exists(s)) {
					shots.push({key: BaselineFile.shotKey(asset, t.key, "s" + s), image: shoot(t.clip)});
				}
			}
		}
	}

	/** 运行时 ClipSpec：帧数/标签表取实跑实例（gotoAndStop/stepTree 推的就是
	 * 它，拍点推导与推进同一来源，结构与实跑永远不打架；steps 仍取结构侧
	 * stepsFor——资产级最大帧数，T3 语义）。 */
	static function runtimeSpec(key:String, clip:DisplayObjectContainer):tools.TimelineTypes.ClipSpec {
		var frames = 1;
		var labels:Array<{frame:Int, name:String}> = [];
		if (Std.isOfType(clip, MovieClip)) {
			var mc:MovieClip = cast clip;
			frames = mc.totalFrames < 1 ? 1 : mc.totalFrames;
			for (fl in mc.currentLabels) {
				labels.push({frame: fl.frame, name: fl.name});
			}
		}
		return {key: key, isMain: key == "", frames: frames, labels: labels, scriptFrames: []};
	}

	/** 与 TimelineProbe.stopTree（:238-244）一致：整树冻结在当前帧。 */
	static function stopTree(obj:DisplayObjectContainer):Void {
		if (Std.isOfType(obj, MovieClip)) cast(obj, MovieClip).stop();
		for (i in 0...obj.numChildren) {
			var child = obj.getChildAt(i);
			if (Std.isOfType(child, DisplayObjectContainer)) stopTree(cast(child, DisplayObjectContainer));
		}
	}

	/** 播放拍点前重置：根回第 1 帧（子件随之重建在第 1 帧）+ 冻结。 */
	static function resetTree(obj:DisplayObjectContainer):Void {
		if (Std.isOfType(obj, MovieClip)) {
			var mc:MovieClip = cast obj;
			mc.gotoAndStop(1);
		}
		stopTree(obj);
	}

	/** 与 TimelineProbe 的推进式一致（:210-223 去掉事件记录）：根 +1 带回绕，
	 * stepTree 递归子件同式 +1（totalFrames>1 门）。 */
	static function stepOnce(obj:DisplayObjectContainer):Void {
		if (Std.isOfType(obj, MovieClip)) {
			var mc:MovieClip = cast obj;
			if (mc.totalFrames > 1) {
				mc.gotoAndStop((mc.currentFrame % mc.totalFrames) + 1);
			}
		}
		stepTree(obj);
	}

	/** 与 TimelineProbe.stepTree（:248-262）一致（无事件包装）。 */
	static function stepTree(obj:DisplayObjectContainer):Void {
		for (i in 0...obj.numChildren) {
			var child = obj.getChildAt(i);
			if (Std.isOfType(child, MovieClip)) {
				var mc:MovieClip = cast child;
				if (mc.totalFrames > 1) {
					mc.gotoAndStop((mc.currentFrame % mc.totalFrames) + 1);
				}
			}
			if (Std.isOfType(child, DisplayObjectContainer)) {
				stepTree(cast(child, DisplayObjectContainer));
			}
		}
	}

	// ---- 截图（软画布通道核心）----

	/** 紧裁剪截图：getBounds 矩形 → BitmapData → draw 平移 → 软画布像素直读。
	 * 空边界（0 尺寸）出 {0,0,[]}（RenderHash 对 0x0 合法且确定）。 */
	static function shoot(clip:DisplayObjectContainer):ShotImage {
		var b = clip.getBounds(clip);
		var w = Math.ceil(b.width);
		var h = Math.ceil(b.height);
		if (w < 0) w = 0;
		if (h < 0) h = 0;
		if (w <= 0 || h <= 0) {
			return {width: 0, height: 0, pixels: []};
		}
		var bd = new BitmapData(w, h, true, 0);
		var m = new Matrix();
		m.translate(-Math.floor(b.x), -Math.floor(b.y));
		bd.draw(clip, m);
		// draw 后像素在软画布帧缓冲（__srcContext 即 SoftCanvasContext）；
		// 直读必须静态类型化：js 上 Bytes.get 被内联进 .b[]，动态接收者找不到
		var ctx:Dynamic = @:privateAccess bd.image.buffer.__srcContext;
		var px:haxe.io.Bytes = ctx.readPixelsStraight();
		var n = w * h * 4;
		var pixels = new Array<Int>();
		for (i in 0...n) {
			pixels.push(px.get(i));
		}
		return {width: w, height: h, pixels: pixels};
	}

	// ---- 基线子集 ----

	/** 全局基线 → 本资产条目子集（其余资产的条目不是本探针的比对对象；
	 * extra 语义只在资产内成立）。 */
	static function filterAsset(doc:BaselineDoc, asset:String):BaselineDoc {
		var prefix = asset + "|";
		var entries = new Map<String, BaselineEntry>();
		for (key in doc.entries.keys()) {
			if (StringTools.startsWith(key, prefix)) {
				entries.set(key, doc.entries.get(key));
			}
		}
		return {source: doc.source, entries: entries};
	}

	// ---- 杂项（TimelineProbe 同款）----

	/** swf 路径 → asset 字段（assets/legacy-assets.txt 清单原样路径形态）。 */
	static function assetOf(swfPath:String):String {
		var marker = "assets/legacy/";
		var idx = swfPath.lastIndexOf(marker);
		if (idx >= 0) return swfPath.substr(idx + marker.length);
		return swfPath;
	}

	/** 拦 console.log/info/warn/error 进全局缓冲（截断 60 条，每条 250 字符）。
	 * 同款重复行去重为「…（本行同款共 N 次）」一条（slots 原位重写）：与
	 * TimelineProbe 同款——帧脚本求值错步步同一句，不去重徒增 stdout 体积，
	 * 体积越大管道短写/截尾的暴露面越大（#89 CI 实证见 TimelineProbe 注释）。 */
	static function captureConsole():Void {
		#if js
		js.Syntax.code("(function() {
			var buf = globalThis.__rpConsoleLog;
			var slots = Object.create(null);
			var counts = Object.create(null);
			['log', 'info', 'warn', 'error'].forEach(function(m) {
				console[m] = function() {
					var parts = [];
					for (var i = 0; i < arguments.length; i++) {
						var s = String(arguments[i]);
						parts.push(s.length > 250 ? s.slice(0, 250) + '…' : s);
					}
					var line = parts.join(' ');
					if (counts[line] != null) {
						counts[line]++;
						buf[slots[line]] = line + '（本行同款共 ' + counts[line] + ' 次）';
						return;
					}
					if (buf.length >= 60) {
						if (!buf.capped) { buf.capped = true; buf.push('…（库日志超 60 条，截断）'); }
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

	// ---- 跨目标 IO 适配（仅本工具用）----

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
		// 不走 console.log（captureConsole 全拦）也不走 process.stdout.write：
		// 管道上它是异步的，紧随其后的 process.exit 会截掉大 JSON 的尾巴
		// （farmui2 的 280KB 输出实测丢 60KB）。writeSync 也可能短写（POSIX 管道
		// write 不保证全量，实测 reader 早退时 1MB 只落 219KB——writeSync 的返回
		// 值必须看），循环到写完才是真同步落盘；Buffer 按字节偏移写（串里有中文，
		// 字符下标切片会错位）。EPIPE/EBADF 别再试：读者已走，死循环只会挂着。
		js.Syntax.code("(function(fs, line) {
			var buf = Buffer.from(line, 'utf8');
			var off = 0;
			while (off < buf.length) {
				try {
					off += fs.writeSync(1, buf, off, buf.length - off);
				} catch (e) {
					if (e && e.code === 'EAGAIN') continue;
					break;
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

	/** 把 Math.random 换成定种子 mulberry32（探针环境胶水，理由见类头「确定性」
	 * 节）：原版帧脚本里的随机行为照常执行，只是每次运行取同一序列，自回归
	 * 基线两侧才可比。整数运算全在 32 位（Math.imul），跨 node 版本逐位稳定。 */
	static function installDeterministicRandom():Void {
		#if js
		js.Syntax.code("(function() {
			var a = 0x57; // 种子取 issue 号：无语义偏好，只要每次一样
			Math.random = function() {
				a |= 0; a = a + 0x6D2B79F5 | 0;
				var t = Math.imul(a ^ a >>> 15, 1 | a);
				t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
				return ((t ^ t >>> 14) >>> 0) / 4294967296;
			};
		})()");
		#end
	}
}
