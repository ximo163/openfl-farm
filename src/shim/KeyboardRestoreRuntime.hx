package shim;

import lime.ui.Window;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;

/**
 * shim.KeyboardRestoreRuntime —— 软键盘 episode 结束后按当前窗口尺寸重算
 * 一次画面的接线（// issue #461 建线；#533 收窄恢复动作，见下「为什么存在」）。
 * 判定核 shim.KeyboardRestoreModel（episode 状态机——何时触发一次）；
 * 诊断行渲染 shim.KeyboardRestoreLog；视口重算 PlayerBox.remapToWindow。
 * 本类只做三件事的接线：事件采集 → 判定核喂入 → 恢复指令执行。install 体
 * 整段 #if android（TouchInput.install 同款目标闸）——html5/桌面编译进本类
 * 但从不激活，行为一字不变（issue 硬要求）。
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
 * - REMAP_GRACE_MS = 3000（恢复执行后的视口重算宽限）：若输入结束前后窗口
 *   真有一去一回的 resize（输入法引发的尺寸变化），SDL 事件进 lime 要等下
 *   一次事件泵——**尾巴 resize 常在 episode 判定核已关门之后才到**，只按
 *   episode 门控会漏掉它（窗口变回去了而逻辑视口停在压矮值，SHOW_ALL 改
 *   信箱留边）；3s 宽限盖住这条尾巴。#533 实测键盘弹出/收起全程窗口尺寸
 *   不变——宽限内通常没人调，是保险不是常态路径。宽限外 episode 外的
 *   resize（旋转/分屏）不重映射——PlayerBox 类头「键盘 episode 外不在
 *   覆盖」的既有边界不动。
 * - 视口重算门（issue 要做什么 3）：episode 活跃（输入框 focusIn 起）或恢复
 *   后宽限内，window.onResize 到达即 PlayerBox.remapToWindow()。「窗口确实
 *   变了」的判据就是 resize 事件本身——没变就没人调，PlayerBox 不动（issue
 *   原文「没有变就不要动 PlayerBox」的接线面）；重算与 install 同公式单源
 *   （PlayerBox.viewportHeightFor），压矮/回弹的每一条 resize 都重算即
 *   「跟着恢复」。
 *
 * —— 诊断日志（issue 要做什么 1；行渲染单源 KeyboardRestoreLog、类别
 *    keyboard，词表与判读口径见 handbook/architecture/diag-log.md「键盘与
 *    全屏行」节与 assets.md 的 #461 节）——
 * focusIn/focusOut 只对输入型 TextField 打（焦点在别处不弹键盘，打了反而是
 * 噪音）；winResize 无条件打（episode 外的 resize 也是「窗口有没有变过」的
 * 判据数据）；restore 触发行 INFO。四行一律**先读数落行、后执行动作**——
 * 行记录触发时刻的现场（重算后的读数由随后到达的 winResize 行自证）。
 * 窗口宽高 = window.width * window.scale（物理像素，Stage.__resize /
 * PlayerBox 同口径），舞台宽高 = stageWidth/stageHeight（逻辑像素）——两值
 * 并排即「窗口到底变没变过」的判据读数（#533 实测：键盘弹出/收起全程 win
 * 不变；曾有判读「win 不变而黑边在 ⇒ 全屏状态丢失」已被证伪，见 diag-log
 * 同节）。restore 行只证「触发过」——重算是同步幂等调用，效果看随后的
 * winResize 行与画面本体（行无条件先落、WARN 只盖异常）。
 *
 * —— 容错 ——恢复执行（视口重算）包 try-catch：恢复接线
 * 不许把异常抛回 ENTER_FRAME 派发链（openfl uncaught 钩子只记录不吞、照旧
 * 重抛——把本可自愈的故障变成闪退）；失败落一条 WARN，不带异常文本
 *（toString 自爆防御，#303 同族——err 文本不落，日志行不许丢的裁决在两可
 * 时取行丢文本）。
 */
class KeyboardRestoreRuntime {
	/** 判定核防抖窗（毫秒）——注册值，取值理由见类头「恢复时机」。 */
	static final RESTORE_DELAY_MS:Int = 300;

	/** 恢复执行后的视口重算宽限（毫秒）——注册值，见类头「恢复时机」。 */
	static final REMAP_GRACE_MS:Int = 3000;

	/** install 幂等标记（TouchInput.install 同款闸）。 */
	static var installed:Bool = false;

	var stage:Stage;

	var window:Window;

	var model:KeyboardRestoreModel;

	/** 键盘 episode 活跃（输入型 focusIn 起、恢复执行毕）——视口重算门。 */
	var episodeActive:Bool;

	/** 恢复后的视口重算宽限截止（As3.getTimer 同钟毫秒）；0=无宽限。 */
	var remapGraceUntil:Int;

	/**
	 * 接线入口（Main 构造、PlayerBox.install 之后调用——视口先有启动值，
	 * 重算才有基准）。android 之外空转。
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
		this.episodeActive = false;
		this.remapGraceUntil = 0;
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
		episodeActive = true;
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
		if (episodeActive || As3.getTimer() < remapGraceUntil) {
			PlayerBox.remapToWindow();
		}
	}

	private function onEnterFrame(e:Event):Void {
		model.tick(As3.getTimer());
		for (action in model.drainActions()) {
			switch (action) {
				case Restore(reason):
					restore(reason);
			}
		}
	}

	/** 恢复执行：视口按当前窗口尺寸重算一次（尺寸没变时结果不变，类头「为什么存在」节）。 */
	private function restore(reason:String):Void {
		var d = readDims();
		// 先落行（触发时刻现场，含归因 reason）后执行
		DiagLog.log(KeyboardRestoreLog.LEVEL_RESTORE, KeyboardRestoreLog.CAT,
			KeyboardRestoreLog.restoreLine(reason, d.winW, d.winH, d.stageW, d.stageH));
		episodeActive = false;
		try {
			// 重算在窗口没变时幂等（同窗同公式同值）；真有一去一回的 resize，
			// 迟到的尾巴由宽限期内的 winResize 补最后一笔。不碰 window.
			// fullscreen——#533 删掉了曾加的全屏翻转（退出再进入会让系统
			// 状态栏露出闪一下，且消不掉黑边，不要加回来，类头「为什么
			// 存在」节）
			PlayerBox.remapToWindow();
			remapGraceUntil = As3.getTimer() + REMAP_GRACE_MS;
		} catch (err:Dynamic) {
			// 诊断/恢复接线不许把异常抛回 ENTER_FRAME 派发链（类头「容错」节）
			DiagLog.log(DiagLog.LEVEL_WARN, KeyboardRestoreLog.CAT, "restore failed (" + reason + ")");
		}
	}
}
