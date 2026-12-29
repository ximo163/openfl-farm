package shim;

import com.qzone.qui.effects.Move;
import com.qzone.qui.effects.TweenEffect;
import com.qzone.qui.managers.EffectManager;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.InteractiveObject;

/**
 * shim.PopUpRealMove —— GPU 渲染路上替 Move 上场的弹窗开关动画（// issue
 * #442，write-tests 阶段立契约、implement 原地填实；平台胶水，原版无此物，
 * 行为需求出处一律 // issue #442，原版语义出处见各条目）。契约钉死在
 * test/shim/PopUpRealMoveTest.hx（换条件/接入面在 PopUpRealMoveRuntime，
 * 钉死在 test/shim/PopUpRealMoveRuntimeTest.hx；垫层 alpha 跟随钉死在
 * test/shim/PopUpShadowPadAlphaFollowTest.hx）。
 *
 * —— 为什么存在（issue 根因，源码定位）——
 *
 * 原版动画（legacy/decompiled/main3_v_221/scripts/com/qzone/qui/effects/
 * Move.as:19-48/:50-80）不直接动窗口：先 BitmapData.draw 截 1 倍快照、
 * 隐藏真窗、移动快照，0.3 秒（TweenEffect.duration=300）淡入/淡出加 30
 * 像素（Move.distance）位移。Flash 里截图便宜；openfl 的 android 目标上
 * 四宗罪（issue 逐条）：
 *  1. getSnap 的 BitmapData 可读 → draw 走 Cairo 软件渲染，窗口矢量/
 *     文字/滤镜在主线程重算一遍；
 *  2. 截图耗时从动画里扣（补间起点取自上一次时间轴更新时刻，
 *     com/greensock/core/TweenCore.as:91，截图发生在其后）→ 起步吞帧；
 *  3. 收尾再卡一次且画面突变：1 倍快照上屏放大约 k 倍（PlayerBox.
 *     rasterScale）发糊，结束换回真窗骤然变清晰，真窗还要按 k 倍密度
 *     重建缓存（CacheHiRes 的介入面）；
 *  4. 关窗同样先截图再动 → 点关闭先顿一下。
 *
 * 为什么直接动真窗就快（issue 论证）：进 PopUpLayer 的弹窗都挂阴影滤镜
 * （PopUpLayer.hx:112），本就有 GPU 缓存纹理；改 y 只标记位置变化，改
 * alpha 对有缓存的对象不标记重画（openfl 9.5.2 DisplayObject.hx:2037
 * set_alpha 的 `!cacheAsBitmap` 条件）——动画每帧只是把同一张缓存贴到
 * 新位置，不重画窗口内容。
 *
 * —— API 形状（EffectManager.playEffect 的 effect 分支按名静态派发，
 * 与 Move 逐字同构，EffectManager.as:33-36）——
 *
 *  - In(parent, target, callBack, parameters=null)/Out(...)：返回带
 *    complete() 的动画句柄并登记进 EffectManager.effectInstances
 *    （EffectManager.as:38-41 的进行中分支靠它调 complete()）。
 *  - advance(nowMs)：每帧一拍的推进入口（wiring 挂帧监听喂
 *    As3.getTimer()，挂点相位登记于 PopUpRealMoveRuntime.install——
 *    ENTER_FRAME 广播段，与原版 TweenLite.updateAll（TweenLite.hx:261
 *    取 As3.getTimer）同钟同相位家族）；测试喂合成值直推时间。
 *  - drainLines()：诊断行三元组 {level,category,message}，drain 即清
 *    （拷贝语义，TouchGestureAuditModel.drainLines 同款纪律）。
 *  - pinClock(ms)/unpinClock()：调用时刻取样的受控钟（ServerTimeClock
 *    同款纪律）：未 pin 时逐值直通 As3.getTimer（生产行为零差、与
 *    advance 的 wiring 喂值同源），pin 后恒报受控毫秒——测试构造
 *    「从调用动画到首次显示」的定点差。
 *
 * —— 必须保持的原版行为（逐条被单测钉住）——
 *
 *  - 数值单一来源：时长读 TweenEffect.duration、位移读 Move.distance，
 *    不另抄一份（改静态值动画跟着变，TweenEffect.as:13/Move.as:12）。
 *    两者与补间终点位一样**创建时取样**——TweenLite 补间的时长与目标在
 *    创建时固定（Move.as:33/:65 的 bitmap.y±distance 求值即创建时），
 *    中途改静态值只影响之后创建的动画。
 *  - 缓动：TweenLite.defaultEase = TweenLite.easeOut（TweenLite.as:30，
 *    :183-186 的 1-(1-p)² 二次缓出）。
 *  - 开窗（Move.as:32-45 的 from 补间语义）：起点 y=当前 y+distance、
 *    alpha≈0；终态 y=当前 y、alpha=1、x 不动；真窗全程可见——不用快照
 *    顶替正是本类存在的意义。
 *  - 关窗（Move.as:64-66 的 to 补间语义）：y 从当前 y 到 y-distance、
 *    alpha 1→0；终态按原版 onComplete 的 setPosition(bitmap,target)
 *    （Move.as:69-70 把补间终点位拷回真窗）落 y=当前 y-distance；alpha
 *    恢复 1（issue 硬约束——窗口实例会被复用，半透明残窗是缺陷）。
 *  - 回调恰好一次、参数表原样透传（Move.as:43/:75 的 callBack.apply 语义，
 *    null 参数表=零参调用）；结束后清 effectInstances（Move.as:42/:74）。
 *  - complete() 中途打断：跳到与自然完成完全相同的终态、回调照恰一次、
 *    幂等（已完成的句柄再调不再回调）——playEffect 的 else 分支先
 *    complete 旧动画再调新回调（EffectManager.as:38-41），开关互串不
 *    留半透明窗。
 *  - 动画期间不接受点击（原版真窗被 setSnap 隐藏故点不到，Move.as:30/
 *    :62 的 setSnap(parent,target,bitmap)——TweenEffect.hx:28-29 落
 *    visible=false）；
 *    结束恢复窗口**原来的** mouseEnabled/mouseChildren——原本不可点击
 *    的照旧不可点击。
 *
 * —— 第一帧协议（issue「第一帧的处理」）——
 *
 *  调用即进入 PENDING：alpha 置「接近 0」且必须 >0（alpha 恰为 0 时
 *  引擎跳过渲染——Context3DDisplayObjectContainer.renderDrawable 开头，
 *  缓存不会生成）、y 落起点位、鼠标屏蔽生效、登记 effectInstances；第一
 *  拍 advance 才起表（t0=该拍 nowMs，计时不起于调用时刻）。首帧把首次
 *  生成 GPU 缓存的开销（CacheHiRes 缩放滤镜介入后的 k 倍重建）吃在窗口
 *  近乎不可见的一帧里，不许它吃进动画起步。
 *
 * —— 诊断行（issue「测量」；格式与分类 agent 裁决、登记于此）——
 *
 *  每次开/关动画结束（含中途打断）恰一行：
 *    {level:"DEBUG", category:"popupmove",
 *     message:"open|close frames=<n> maxFrame=<ms>ms|na firstShow=<ms>ms|na"}
 *  frames=本动画消费的 advance 拍数（PENDING 中被打断=0）；maxFrame=帧
 *  样本（首拍=首拍 nowMs-调用时刻 ms、其后逐拍差）的最大值，无样本渲染
 *  na（landpick 的 dur=na 同款防御位语义）；firstShow=首拍与调用时刻的
 *  差（关窗同式——帧对齐延迟），无拍渲染 na。wiring 逐条 DiagLog.log
 *  落盘（eval 单测 ioOn=false，只能经 drainLines 观测）。
 *
 * —— 偏差候选（登记型，人维护 spec/deviations.json，agent 不写）——
 *
 *  「弹窗动画由移动快照改为移动真窗口」：GPU 路上 BaseWindow 族的开关
 *  动画不再走 Move 的快照位图。html5 软件路照走原版 Move（替换判据见
 *  PopUpRealMoveRuntime），行为不变。cache-hires.md「暴露面 a」（关窗
 *  快照里阴影偏粗）对这些窗口在 GPU 路上不再成立（不再有关窗快照）。
 *
 * —— 与阴影垫的关系（#329/#439/#442）——
 *
 *  原版动画期间真窗 visible=false（#439 让垫层跟随显隐）；本实现真窗
 *  全程可见，垫的 visible 恒真，跟随面转到 alpha——垫层透明度跟随窗口
 *  alpha、与窗口一起淡入淡出（PopUpShadowPadRuntime.syncPad 增补，
 *  契约钉 test/shim/PopUpShadowPadAlphaFollowTest.hx）。
 *
 * —— implement 落地注记（本节为填实时补的裁决）——
 *
 *  - 近零起点取 0.01（契约只钉 (0,0.1) 区间）：开窗 alpha 曲线自 0.01
 *    插值到 1（而非原版自 0）——起点抬到近零是 issue 第一帧协议本身，
 *    插值让首拍无跳变（0.01→0 会往回闪一下渲染跳过位）；
 *  - 直调防御位：start 时同窗已有进行中实例先 complete——真链上
 *    EffectManager.playEffect 的 else 支已拦（进行中根本进不了本函数），
 *    只兜不经 EffectManager 的直调；留活实例会残半透明窗+双份回调；
 *  - advance 快照迭代：finish 的回调链可能增删实例表，本拍新增的
 *    PENDING 留给下一拍起表。
 */
@:keep
class PopUpRealMove {
	/**
	 * 近零起点 alpha（issue 第一帧协议）：>0——恰为 0 时引擎跳过渲染
	 * （Context3DDisplayObjectContainer.renderDrawable 开头），GPU 缓存
	 * 不会生成；<0.1——「近乎不可见的一帧」（契约钉的区间）。public 是
	 * 句柄协作面（同文件 handle 类跨类取值——Haxe 的 private 不跨类）。
	 */
	public static inline final PENDING_ALPHA:Float = 0.01;

	/** 进行中实例（含 PENDING）：advance 逐拍推进，complete 摘除。 */
	static var instances:Array<PopUpRealMoveHandle> = [];

	/** 诊断行池：drainLines 取走即清（拷贝语义，见类头）。 */
	static var lines:Array<{level:String, category:String, message:String}> = [];

	/** 受控钟钉位（ServerTimeClock 同款纪律，见类头 API 形状节）。 */
	static var clockPinned:Bool = false;

	static var clockPinnedMs:Int = 0;

	/**
	 * 开窗动画（Move.In 同形同义）：真窗由 baseY+Move.distance 淡入上移
	 * 到 baseY，第一帧协议见类头。返回带 complete() 的句柄。
	 */
	public static function In(param1:DisplayObjectContainer, param2:DisplayObject, param3:Dynamic, param4:Array<Dynamic> = null):Dynamic {
		return start("open", param2, param3, param4);
	}

	/**
	 * 关窗动画（Move.Out 同形同义）：真窗由 baseY 淡出上移到
	 * baseY-Move.distance，结束后 alpha 恢复 1（类头「必须保持」节）。
	 * 返回带 complete() 的句柄。
	 */
	public static function Out(param1:DisplayObjectContainer, param2:DisplayObject, param3:Dynamic, param4:Array<Dynamic> = null):Dynamic {
		return start("close", param2, param3, param4);
	}

	/** 共用起手：防御位（类头 implement 落地注记）→ 取样 → 建 PENDING 句柄。 */
	static function start(kind:String, window:DisplayObject, callBack:Dynamic, parameters:Array<Dynamic>):PopUpRealMoveHandle {
		// 防御位：同窗已有进行中实例先 complete（真链上 EffectManager 的
		// else 支已拦，见类头）
		for (inst in instances) {
			if (inst.window == window) {
				inst.complete();
				break;
			}
		}
		var handle = new PopUpRealMoveHandle(kind, window, callBack, parameters, clockNow());
		instances.push(handle);
		EffectManager.effectInstances.set(window, handle);
		return handle;
	}

	/**
	 * 每帧一拍：PENDING→RUNNING 起表（t0=本拍）、RUNNING 按
	 * (nowMs-t0)/TweenEffect.duration 推进、到点收尾（终态+回调一次+
	 * 清 effectInstances+落诊断行）。
	 */
	public static function advance(nowMs:Int):Void {
		if (instances.length == 0) {
			return;
		}
		// 快照迭代（类头 implement 落地注记）：finish 的回调链可能增删实例表
		var active = instances.copy();
		for (inst in active) {
			inst.tick(nowMs);
		}
	}

	/** 诊断行取走即清（拷贝语义），见类头「诊断行」节。 */
	public static function drainLines():Array<{level:String, category:String, message:String}> {
		var delivered = lines;
		lines = [];
		return delivered;
	}

	/**
	 * 钉受控调用时刻（ServerTimeClock.pin 同款纪律）：此后 In/Out 取样
	 * 的调用时刻恒报 ms。测试构造「从调用动画到首次显示」的定点差用。
	 */
	public static function pinClock(ms:Int):Void {
		clockPinned = true;
		clockPinnedMs = ms;
	}

	/** 解除钉住：调用时刻回 As3.getTimer 直通（生产行为零差）。用例收尾卫生。 */
	public static function unpinClock():Void {
		clockPinned = false;
	}

	/** In/Out 的调用时刻取样：未 pin 逐值直通 As3.getTimer（与 wiring 的
	 *  advance 喂值同钟——帧对齐差才有意义）。 */
	static function clockNow():Int {
		return clockPinned ? clockPinnedMs : As3.getTimer();
	}

	/** 终态落行（handle.complete 调）：每轮开关恰一行，格式见类头。
	 * public 是句柄协作面（同文件 handle 类跨类调用）。 */
	public static function emitLine(kind:String, frames:Int, firstShowMs:Int, maxFrameMs:Int):Void {
		lines.push({
			level: DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_POPUPMOVE,
			message: kind + " frames=" + frames
				+ " maxFrame=" + (maxFrameMs < 0 ? "na" : maxFrameMs + "ms")
				+ " firstShow=" + (firstShowMs < 0 ? "na" : firstShowMs + "ms")
		});
	}

	/** complete 时摘活实例表（identity remove——同窗至多一个活实例）。
	 * public 是句柄协作面（同文件 handle 类跨类调用）。 */
	public static function forget(handle:PopUpRealMoveHandle):Void {
		instances.remove(handle);
	}
}

/**
 * 一次开关动画的句柄与状态机（// issue #442，平台胶水，原版无此物；行为
 * 契约全文见 PopUpRealMove 类头，本类只装状态不做契约复述）。EffectManager
 * 的进行中分支（EffectManager.hx:52-56）经反射调本类 complete——与
 * TweenCore 同样的反射暴露面，@:keep 防 dce。
 */
@:keep
private class PopUpRealMoveHandle {
	public var kind:String;
	public var window:DisplayObject;
	public var callBack:Dynamic;
	/** 回调参数表；null=零参调用（Move.as:43/:75 的 apply 语义）。 */
	public var parameters:Array<Dynamic>;
	/** In/Out 调用时刻（受控钟取样）：firstShow 的差基。 */
	public var callTime:Int;

	// —— 创建时取样的补间参数（数值单一来源，见 PopUpRealMove 类头）——
	/** 补间时长 ms＝TweenEffect.duration。 */
	public var durationMs:Float;
	/** y 起点/终点（open：base+distance→base；close：base→base-distance）。 */
	public var yFrom:Float;

	public var yTo:Float;
	/** alpha 起点/终点（open：PENDING_ALPHA→1；close：当前值→0）。 */
	public var alphaFrom:Float;

	public var alphaTo:Float;

	// —— 鼠标位的原值复原（issue：恢复**原来的** mouseEnabled/mouseChildren）——
	var interactive:InteractiveObject;
	var container:DisplayObjectContainer;
	var savedMouseEnabled:Bool;
	var savedMouseChildren:Bool;

	// —— 推进状态 ——
	/** false=PENDING（第一帧协议）：首拍 advance 才起表。 */
	public var started:Bool = false;
	public var t0:Int = 0;
	public var lastTickMs:Int = 0;
	/** 消费的 advance 拍数（完成拍也计）。 */
	public var frames:Int = 0;
	/** 首拍 nowMs-callTime；-1=未起表（PENDING 打断的 na 位）。 */
	public var firstShowMs:Int = -1;
	/** 帧样本最大值（首拍=调用差、其后逐拍差）；-1=无样本。 */
	public var maxFrameMs:Int = -1;
	/** 终态幂等位：回调恰一次的闸。 */
	public var finished:Bool = false;

	public function new(kind:String, window:DisplayObject, callBack:Dynamic, parameters:Array<Dynamic>, callTime:Int) {
		this.kind = kind;
		this.window = window;
		this.callBack = callBack;
		this.parameters = parameters;
		this.callTime = callTime;
		this.durationMs = TweenEffect.duration;
		this.interactive = Std.isOfType(window, InteractiveObject) ? cast window : null;
		this.container = Std.isOfType(window, DisplayObjectContainer) ? cast window : null;
		this.savedMouseEnabled = this.interactive != null ? this.interactive.mouseEnabled : false;
		this.savedMouseChildren = this.container != null ? this.container.mouseChildren : false;
		if (kind == "open") {
			// from 补间（Move.as:32-35）：TweenLite.from 创建即落 from 值
			//（原版 alpha 0/y+distance；本实现 alpha 抬到近零 PENDING_ALPHA
			//——issue 第一帧协议，见 PopUpRealMove 类头）
			this.yFrom = window.y + Move.distance;
			this.yTo = window.y;
			this.alphaFrom = PopUpRealMove.PENDING_ALPHA;
			this.alphaTo = 1;
			window.alpha = this.alphaFrom;
			window.y = this.yFrom;
		} else {
			// to 补间（Move.as:64-66）：自当前 alpha/y 出发，不预跳
			this.yFrom = window.y;
			this.yTo = window.y - Move.distance;
			this.alphaFrom = window.alpha;
			this.alphaTo = 0;
		}
		// 动画期间不接受点击（原版真窗被 setSnap 隐藏点不到的等价面）
		if (this.interactive != null) {
			this.interactive.mouseEnabled = false;
		}
		if (this.container != null) {
			this.container.mouseChildren = false;
		}
	}

	/**
	 * 中途打断/自然完成共用的终态路径（回调恰一次，幂等）。EffectManager
	 * 的 else 支（EffectManager.hx:52-56）与测试直调都走这里。
	 */
	public function complete():Void {
		if (finished) {
			return;
		}
		finished = true;
		// 先清登记再回调：回调链（removedEffectEnd 摘树等）里窗口已可复用。
		// 摘除带同窗同一性闸——防御位下防误删后来者的登记
		if (EffectManager.effectInstances.get(window) == this) {
			EffectManager.effectInstances.remove(window);
		}
		PopUpRealMove.forget(this);
		// 终态＝自然完成终态：y 落补间终点（Move.as:37-38/:69-70 的
		// setPosition 拷回真窗）；alpha 恢复 1——open 即补间终点，close 的
		// 补间终点是 0、按 issue 硬约束恢复（窗口实例会被复用）
		window.y = yTo;
		window.alpha = 1;
		if (interactive != null) {
			interactive.mouseEnabled = savedMouseEnabled;
		}
		if (container != null) {
			container.mouseChildren = savedMouseChildren;
		}
		PopUpRealMove.emitLine(kind, frames, firstShowMs, maxFrameMs);
		// 回调恰一次、参数表原样透传（Move.as:43/:75 的 apply(null,parameters)
		// ——null 表按 AS3 语义零参调用）
		Reflect.callMethod(null, callBack, parameters != null ? parameters : []);
	}

	/** 每帧一拍（advance 喂）：PENDING 首拍起表、RUNNING 推进、到点收尾。 */
	public function tick(nowMs:Int):Void {
		if (finished) {
			return;
		}
		if (!started) {
			// 首拍起表（issue 第一帧协议）：计时不起于调用时刻
			started = true;
			t0 = nowMs;
			lastTickMs = nowMs;
			frames = 1;
			firstShowMs = nowMs - callTime;
			maxFrameMs = firstShowMs;
			applyProgress(0);
			return;
		}
		frames++;
		var sample:Int = nowMs - lastTickMs;
		if (sample > maxFrameMs) {
			maxFrameMs = sample;
		}
		lastTickMs = nowMs;
		var p:Float = (nowMs - t0) / durationMs;
		if (p >= 1) {
			complete();
			return;
		}
		if (p < 0) {
			p = 0; // 时钟倒退的防御位：钳回起点不外插
		}
		applyProgress(p);
	}

	/**
	 * easeOut 二次缓出插值（TweenLite.as:183-186：r = 1-(1-p)²，
	 * defaultEase＝TweenLite.as:30）：y/alpha 同缓动。
	 */
	function applyProgress(p:Float):Void {
		var r:Float = 1 - (1 - p) * (1 - p);
		window.alpha = alphaFrom + (alphaTo - alphaFrom) * r;
		window.y = yFrom + (yTo - yFrom) * r;
	}
}
