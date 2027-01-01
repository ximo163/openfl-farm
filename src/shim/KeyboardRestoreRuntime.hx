package shim;

import lime.ui.Window;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;

/**
 * shim.KeyboardRestoreRuntime —— 窗口尺寸变化后按当前窗口重算一次画面的
 * 接线（// issue #461 建线：软键盘 episode 结束后重算；#533 收窄恢复动作，
 * 见下「为什么存在」；#483 扩到平时的 resize——判定核与门控见下「视口重算
 * 门」）。判定核两个：shim.KeyboardRestoreModel（episode 状态机——输入何时
 * 真正结束）+ shim.ViewportRemapModel（#483：何时重算一次画面）；诊断行渲
 * 染 shim.KeyboardRestoreLog + shim.ViewportRemapLog；视口重算
 * PlayerBox.remapToWindow。本类只做三件事的接线：事件采集 → 判定核喂入 →
 * 重算指令执行。install 体整段 #if android（TouchInput.install 同款目标闸）
 * ——html5/桌面编译进本类但从不激活，行为一字不变（issue 硬要求）。
 *
 * 为什么存在：输入结束后按当前窗口尺寸重算一次画面（PlayerBox.
 * remapToWindow，与启动 install 同公式单源）——窗口尺寸没变时结果不变，
 * 这就是恢复动作的全部。来历（// issue #461 现象，自动测试 2026-12-29
 * run 52441963576，Android 14 模拟器）：输入框弹软键盘→收起后屏幕底部留一
 * 条与系统导航栏同高的黑边盖住工具栏，当时按「键盘弹出时系统退出沉浸式
 * 全屏、收起后无人重新进入」的推断，给这里的恢复动作加过「退出再进入
 * 全屏」两行（window.fullscreen 先 false 再 true）。// issue #533 实测
 * 证伪了这层推断：键盘弹出、收起的全程窗口尺寸不变（2272×1080），系统
 * 报告导航栏一直隐藏（visible=false）；#461 的黑边只在收到**实体键盘按键**
 * 后出现，加不加这两行每次都在（黑边由 Claude 另行处理，不归本类）。而
 * 这两行每次执行都真的退出一次全屏——输入框失焦时系统状态栏露出
 * 0.1~0.5 秒、画面顶部闪一下（模拟器六段录屏六次三闪），又消不掉黑边。
 * **不要把全屏翻转加回来**（// issue #533；src/ 全树「去注释后禁写
 * .fullscreen/.displayState」的源码扫描门钉在 test/shim/FullscreenWrite
 * ScanTest.hx）。
 *
 * —— 两个结束信号的采集面（issue 要做什么 2 点名的两个）——
 * 1. 文本框失去焦点：openfl 9.5.2 Stage.set_focus（openfl/display/
 *    Stage.hx:3979-4004）焦点切换时先对旧目标派 FOCUS_OUT、再对新目标派
 *    FOCUS_IN，bubbles=true 经 __dispatchStack 一路派到 stage——stage 级
 *    监听两种都收得到。只对输入型 TextField（type==TextFieldType.INPUT）
 *    喂判定核：按钮等不可输入对象不弹键盘，喂进去会把「没弹过键盘」误判成
 *    episode（模型类头 wiring 契约）。注意返回键收键盘**不走**这条腿：SDL
 *    的 DummyEdit.onKeyPreIme(KEYCODE_BACK) → onNativeKeyboardFocusLost →
 *    SDL_StopTextInput（SDL 2.28.7 src/core/android/SDL_android.c 实查），
 *    全程无事件进 openfl、焦点簿记仍挂在输入框上——修复后的实际触发常是
 *    收键盘后的**下一次点按**（openfl MOUSE_DOWN 的焦点切换，Stage.hx:
 *    2820-2850，点可聚焦对象 set focus、点空处置 null，两条都派 FOCUS_OUT）
 *    或第 2 条腿。
 * 2. 窗口重新获得焦点：lime window.onFocusIn（← SDL_WINDOWEVENT_
 *    FOCUS_GAINED ← SDLActivity.onWindowFocusChanged(true)，:530-547）——
 *    issue 现象里「切到桌面再回来都不恢复」的那条路径在修复后由这条腿恢复。
 *
 * —— 恢复时机与注册值（issue 未指定＝agent 自决项，登记在此）——
 * - RESTORE_DELAY_MS = 300（判定核防抖窗）：openfl 切输入框的 out(A)/in(B)
 *   是 set_focus 里同步紧挨的一对，任何正值都能取消切框误触发；300ms ≈
 *   7 帧 @24fps，点按引发的 FOCUS_OUT 到恢复落进同一次交互、肉眼无感（#452
 *   的 600ms 被所有者嫌拖沓，同款量级感下取更短的一档）。
 * - STABLE_REMAP_MS = 1000（视口重算的稳定窗，#483）：resize 一到就重算
 *   会让「切桌面回来」的 transient（1080→954→1080，中间 0.3~0.6 秒，run
 *   53036685643）把画面缩一下再弹回——等尺寸稳定满 1 秒没再变、才按最后
 *   的尺寸重算。issue 原文「约 1 秒」取整值；24fps 心跳粒度下实际到点
 *   1000~1042ms。
 *
 * —— 视口重算门（#483 起的全部 resize 归判定核；#461 的「episode 内即重
 *    算 + 3s 宽限」路径已让位）——
 * 本类把窗口/键盘的每个事件喂判定核 shim.ViewportRemapModel（何时重算
 * 一次的纯判定：尺寸稳定满 STABLE_REMAP_MS、键盘 episode 期间只记账、
 * 尺寸没变零产出；#461 旧路径「episode 活跃或宽限内收到 resize 即
 * remapToWindow」与「键盘期间不许重算」直接冲突，按 issue 要做什么 2 让
 * 位——宽限想盖的「迟到尾巴 resize」现在走 episode 外的稳定窗，慢 1 秒
 * 但语义正确）：
 * - episode 起 = 输入型 TextField 焦点落下（onTextFocusIn 喂 onKeyboard
 *   Open）；episode 终 = KeyboardRestoreModel 的 Restore 执行点（输入
 *   真正结束，restore() 喂 onKeyboardClose；不是 focusOut——防抖窗内
 *   focusIn 会取消那次 Restore，输入其实没结束）。
 * - window.onResize 一律喂核（episode 内只记账、不发；episode 结束时
 *   尺寸真变了立即补算恰一次——这口正是 #461「输入结束后按当前窗口重
 *   算」的等价物：窗口没变时判定核零产出，remapToWindow 一次不多调）。
 * - 取走 Remap 动作即执行 PlayerBox.remapToWindow（与 install 同公式
 *   单源 viewportHeightFor），并先落 remap 诊断行（ViewportRemapLog）。
 * #533 起不碰 window.fullscreen（「去注释后禁写 .fullscreen/.displayState」
 * 扫描门钉在 test/shim/FullscreenWriteScanTest.hx）。
 *
 * —— 诊断日志（issue 要做什么 1/#483 要做什么 6；行渲染单源
 *    KeyboardRestoreLog + ViewportRemapLog，类别 keyboard，词表与判读口径见
 *    handbook/architecture/diag-log.md「键盘与全屏行」节与 assets.md 的
 *    #461/#483 节）——
 * focusIn/focusOut 只对输入型 TextField 打（焦点在别处不弹键盘，打了反而是
 * 噪音）；winResize 无条件打（episode 外的 resize 也是「窗口有没有变过」的
 * 判据数据）；restore 触发行 INFO。事件行一律**先读数落行、后执行动作**——
 * 行记录触发时刻的现场（重算后的读数由随后到达的 winResize 行自证）。
 * 窗口宽高 = window.width * window.scale（物理像素，Stage.__resize /
 * PlayerBox 同口径），舞台宽高 = stageWidth/stageHeight（逻辑像素）——两值
 * 并排即「窗口到底变没变过」的判据读数（#533 实测：键盘弹出/收起全程 win
 * 不变；曾有判读「win 不变而黑边在 ⇒ 全屏状态丢失」已被证伪，见 diag-log
 * 同节）。#483 补 install/remap 两条 INFO 状态变迁行（ViewportRemapLog：
 * `install|remap win=<W>x<H> scale=<S> stage=1024x<H>`——install 行落
 * PlayerBox.install 的重映射生效路径，remap 行落本类执行 Remap 处）：白边
 * 归因（启动装了多矮的画面 vs 后来重算到多高）的直接判据，两行尾段同名
 * 同序、只事件名不同。restore 行只证「触发过」；重算效果看 remap 行与
 * 随后的 winResize 行（行无条件先落、WARN 只盖异常）。
 *
 * —— 容错 ——重算执行（applyRemap 的 remapToWindow）包 try-catch：本接线
 * 不许把异常抛回 ENTER_FRAME 派发链（openfl uncaught 钩子只记录不吞、照旧
 * 重抛——把本可自愈的故障变成闪退）；失败落一条 WARN，不带异常文本
 *（toString 自爆防御，#303 同族——err 文本不落，日志行不许丢的裁决在两可
 * 时取行丢文本）。restore 本体只落行 + 喂判定核（纯调用无可抛面），不再包。
 */
class KeyboardRestoreRuntime {
	/** 判定核防抖窗（毫秒）——注册值，取值理由见类头「恢复时机」。 */
	static final RESTORE_DELAY_MS:Int = 300;

	/** 视口重算的稳定窗（毫秒）——注册值，见类头「恢复时机」（#483）。 */
	static final STABLE_REMAP_MS:Int = 1000;

	/** install 幂等标记（TouchInput.install 同款闸）。 */
	static var installed:Bool = false;

	var stage:Stage;

	var window:Window;

	var model:KeyboardRestoreModel;

	/** 视口重算判定核（#483）：全部 resize 何时落成一次 remapToWindow。 */
	var remapModel:ViewportRemapModel;

	/**
	 * 接线入口（Main 构造、PlayerBox.install 之后调用——视口先有启动值，
	 * 重算才有基准；install 基准也在这里喂判定核）。android 之外空转。
	 */
	public static function install(stage:Stage):Void {
		#if android
		if (installed || stage == null || stage.window == null) {
			return;
		}
		installed = true;
		new KeyboardRestoreRuntime(stage);
		#end
	}

	private function new(stage:Stage) {
		this.stage = stage;
		this.window = stage.window;
		this.model = new KeyboardRestoreModel(RESTORE_DELAY_MS);
		this.remapModel = new ViewportRemapModel(STABLE_REMAP_MS);
		// install 基准（#483 wiring 契约）：PlayerBox.install 刚按当前窗口
		// 读数应用了视口，判定核的「已应用」账从这里起算——Main 的调用序
		// 保证本构造在 PlayerBox.install 之后
		var d = readDims();
		this.remapModel.onInstalled(d.winW, d.winH);
		// FOCUS_IN/FOCUS_OUT 冒泡到 stage（openfl set_focus 经 __dispatchStack
		// 派整条父链，类头「采集面」节）；ENTER_FRAME 是判定核的心跳通道
		stage.addEventListener(FocusEvent.FOCUS_IN, onTextFocusIn);
		stage.addEventListener(FocusEvent.FOCUS_OUT, onTextFocusOut);
		stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);
		window.onFocusIn.add(onWindowFocus);
		window.onResize.add(onWindowResize);
	}

	/** 输入型过滤（模型 wiring 契约：只有输入框会弹键盘）。 */
	private static function isInputTextField(target:Dynamic):Bool {
		if (!Std.isOfType(target, TextField)) {
			return false;
		}
		return cast(target, TextField).type == TextFieldType.INPUT;
	}

	/** 读数四元组：窗口物理宽高 × 舞台逻辑宽高（日志行同款口径，类头）。 */
	private function readDims():{winW:Float, winH:Float, stageW:Float, stageH:Float} {
		return {
			winW: window.width * window.scale,
			winH: window.height * window.scale,
			stageW: stage.stageWidth,
			stageH: stage.stageHeight
		};
	}

	private function onTextFocusIn(e:FocusEvent):Void {
		if (!isInputTextField(e.target)) {
			return;
		}
		var d = readDims();
		// 先落行后喂核（行记录事件到达时刻的现场）
		DiagLog.debug(KeyboardRestoreLog.CAT, KeyboardRestoreLog.focusInLine(d.winW, d.winH, d.stageW, d.stageH));
		model.onTextFocusIn(e.target);
		// 键盘 episode 开始（#483 判定口径：焦点落下即开——期间 resize 只
		// 记账不重算，否则 adjustResize 机型上画面被压扁）
		remapModel.onKeyboardOpen();
	}

	private function onTextFocusOut(e:FocusEvent):Void {
		if (!isInputTextField(e.target)) {
			return;
		}
		var d = readDims();
		DiagLog.debug(KeyboardRestoreLog.CAT, KeyboardRestoreLog.focusOutLine(d.winW, d.winH, d.stageW, d.stageH));
		model.onTextFocusOut(e.target, As3.getTimer());
	}

	/** 窗口重获焦点（第二结束信号；无日志行——issue 日志清单只点三种事件）。 */
	private function onWindowFocus():Void {
		model.onWindowFocus(As3.getTimer());
	}

	private function onWindowResize(width:Int, height:Int):Void {
		var d = readDims();
		// 无条件落行（episode 外的 resize 也是判据数据）；入参 width/height
		// 是 lime 单位，行口径一律现读 window（PlayerBox/Stage.__resize 同源）
		DiagLog.debug(KeyboardRestoreLog.CAT, KeyboardRestoreLog.resizeLine(d.winW, d.winH, d.stageW, d.stageH));
		// #483：全部 resize 喂判定核（episode 内只记账、episode 外等稳定窗；
		// 旧的「episode/宽限内即 remapToWindow」路径已让位，类头「视口重算门」）
		remapModel.onWindowResize(d.winW, d.winH, As3.getTimer());
	}

	private function onEnterFrame(e:Event):Void {
		var now = As3.getTimer();
		model.tick(now);
		for (action in model.drainActions()) {
			switch (action) {
				case Restore(reason):
					restore(reason);
			}
		}
		// 键盘判定核先走——restore 喂的 onKeyboardClose 会在本帧产出补算
		// 指令，紧跟的 drain 同帧执行掉（稳定窗到点的指令也在这里取走）
		remapModel.tick(now);
		for (action in remapModel.drainActions()) {
			switch (action) {
				case Remap(winW, winH, viewportH):
					applyRemap(winW, winH, viewportH);
			}
		}
	}

	/** 恢复执行：输入真正结束（KeyboardRestoreModel 的 Restore 执行点）——
	 * 视口重算改经判定核补算口（#483：窗口尺寸与已应用不同才补算恰一次，
	 * 没变零产出；#461 的无条件 remapToWindow 由这口等价收编）。 */
	private function restore(reason:String):Void {
		var d = readDims();
		// 先落行（触发时刻现场，含归因 reason）后执行
		DiagLog.log(KeyboardRestoreLog.LEVEL_RESTORE, KeyboardRestoreLog.CAT,
			KeyboardRestoreLog.restoreLine(reason, d.winW, d.winH, d.stageW, d.stageH));
		// 键盘 episode 结束喂判定核（pending 则补算，指令由本回调返回后
		// 的同帧 drain 执行）。不碰 window.fullscreen——#533 删掉了曾加的
		// 全屏翻转（退出再进入会让系统状态栏露出闪一下，且消不掉黑边，
		// 不要加回来，类头「为什么存在」节）
		remapModel.onKeyboardClose();
	}

	/** 执行一次视口重算（Remap 动作；winW/winH/viewportH 是判定核按通知
	 * 尺寸算出的载荷——日志数据源，执行读数归 remapToWindow 现读窗口）。 */
	private function applyRemap(winW:Float, winH:Float, viewportH:Int):Void {
		// 先落行（触发时刻的通知尺寸与公式画面高）后执行——重算后的读数
		// 由随后到达的 winResize 行自证（KeyboardRestoreLog 类头同款纪律）
		DiagLog.log(ViewportRemapLog.LEVEL_REMAP, ViewportRemapLog.CAT,
			ViewportRemapLog.remapLine(winW, winH, viewportH));
		try {
			// 与 install 同门同公式（viewportHeightFor 单源），窗口没变时
			// 判定核不会产出本动作
			PlayerBox.remapToWindow();
		} catch (err:Dynamic) {
			// 诊断/恢复接线不许把异常抛回 ENTER_FRAME 派发链（类头「容错」
			// 节）；不带异常文本（toString 自爆防御，#303 同族）
			DiagLog.log(DiagLog.LEVEL_WARN, ViewportRemapLog.CAT, "remap failed");
		}
	}
}
