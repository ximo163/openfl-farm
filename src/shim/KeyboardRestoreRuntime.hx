package shim;

import lime.ui.Window;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.FocusEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;

/**
 * shim.KeyboardRestoreRuntime —— 软键盘收起后恢复沉浸式全屏的接线（// issue
 * #461。判定核 shim.KeyboardRestoreModel（episode 状态机——何时触发一次）；
 * 诊断行渲染 shim.KeyboardRestoreLog；视口重算 PlayerBox.remapToWindow。
 * 本类只做三件事的接线：事件采集 → 判定核喂入 → 恢复指令执行。install 体
 * 整段 #if android（TouchInput.install 同款目标闸）——html5/桌面编译进本类
 * 但从不激活，行为一字不变（issue 硬要求）。
 *
 * 为什么存在（issue #461 现象，自动测试 2026-12-29 run 52441963576，
 * Android 14 模拟器）：输入框弹软键盘 → 返回键收起后屏幕底部一直留一条与
 * 系统导航栏同高的黑边，盖住工具栏下半截，等一分钟/切桌面再回来都不恢复。
 * 推断（issue 标明未证实）：键盘弹出时系统退出沉浸式全屏，收起后无人重新
 * 进入。SDL 自带的恢复链（lime 8.3.2 模板 SDLActivity.java:1636-1644：
 * onSystemUiVisibilityChange → postDelayed(rehideSystemUi, 2000)）依赖
 * setOnSystemUiVisibilityChangeListener（注册在 :419）——该回调 API 30 起
 * 弃用，Android 14 上不再触发，rehideSystemUi 永远排不上，系统栏就此露面。
 *
 * —— 恢复动作＝**翻转恢复** window.fullscreen（先 false 再 true。做法与依据：
 *    lime 8.3.2 全链逐层核实，**含 SDL_video.c 这一层**——曾断言「重申同一状
 *    态也有效，链上没有任何一层按已全屏短路」，评审 r1 证伪：链上恰有一层
 *    按 flags 等值早退，单纯重申只对每进程的第一个 episode 生效）——
 * 1. lime/ui/Window.hx:577-579 set_fullscreen：无条件
 *    __backend.setFullscreen(value)（__fullscreen 只是回写簿记，不作门）；
 * 2. lime/_internal/backend/native/NativeWindow.hx:616-636 setFullscreen：
 *    无条件调 CFFI lime_window_set_fullscreen（顺带回读窗口宽高；value=true
 *    时派 onFullscreen；不检返回值）；
 * 3. lime 8.3.2 的 C++（GitHub tag 8.3.2，project/src/backend/sdl/
 *    SDLWindow.cpp:966-988）SDLWindow::SetFullscreen：无条件
 *    SDL_SetWindowFullscreen(sdlWindow, SDL_WINDOW_FULLSCREEN_DESKTOP)
 *    ——无「已在全屏」早退（false 腿传 0；FULLSCREEN_DESKTOP 而非 FULLSCREEN
 *    是 displayModeSet=false，本工程无人调 SetDisplayMode）；
 * 4. **SDL_video.c:2653 SDL_SetWindowFullscreen 开头即等值早退**（SDL 2.28.7
 *    随 ndll 交付，源码核 libsdl-org/SDL 的 SDL2 分支）：`flags &=
 *    FULLSCREEN_MASK; if (flags == (window->flags & FULLSCREEN_MASK))
 *    return 0;`——本工程窗口**非全屏创建**（Project.xml 无 fullscreen 属性），
 *    第一个 episode 的恢复把 window->flags 置上 FULLSCREEN 位、此后无人清它
 *    ——第二个 episode 起单纯「= true」与现存 flags 等值，在 SDL 层静默
 *    return 0，到不了 Java 模板（第 6 层）；lime 侧全程无感（早退也返 0、
 *    onFullscreen 照派），日志上不可见。**翻转的每腿都越过等值检查、各自
 *    到达 Java**：
 *    false 腿（0 ≠ FULLSCREEN）先清位、走 SDL_UpdateFullscreenMode（:1402）
 *    的退出支 → Android_SetWindowFullscreen（SDL_androidwindow.c:111）→
 *    Android_JNI_SetWindowStyle(false)——键盘已把沉浸式 flags 撤到这个状态，
 *    这腿在降级态上视觉 no-op；true 腿再见 FULLSCREEN_DESKTOP ≠ 0 走进入支
 *    ——进入支的两个前置在 Android 恒过（SDL_GetWindowDisplayMode 的
 *    __ANDROID__ 分支无条件拷 desktop_mode 返 0；SDL_SetDisplayModeFor
 *    Display(display, NULL) 走 current==desktop 的 memcmp 等值返 0——Android
 *    无 SetDisplayMode 钩子、显示模式由系统定死），不会落进 <0 的失败回滚
 *    （那会把 oldflags 写回、翻转失效）。第一个 episode 的 false 腿恰是等值
 *    （flags 本就是 0）在 SDL 层早退、全程 no-op，真腿单飞——首尾两种 flags
 *    状态下，**每个 episode** 的真腿都真正到达 Java 模板（第 6 层）。
 * 5. 随 ndll 交付的 Android liblime-x86_64.so（strings 实查）可见
 *    SDL_SetWindowFullscreen 与 setWindowStyle 符号、版本串 2.28.7——SDL
 *    经 JNI 调 SDLActivity.setWindowStyle；
 * 6. lime 8.3.2 模板 SDLActivity.java:946-949 setWindowStyle →
 *    sendCommand(COMMAND_CHANGE_WINDOW_STYLE, 1)，UI 线程 handler
 *    :770-786 重新整组施加 SYSTEM_UI_FLAG_FULLSCREEN | HIDE_NAVIGATION |
 *    IMMERSIVE_STICKY | LAYOUT_* 并置 mFullscreenModeActive=true——
 *    即重新进入沉浸式全屏，与键盘弹不弹无关。
 * 所以不需要改 android 模板（issue 的 BLOCKED 通道不触发）。副作用：true 腿
 * 派 lime onFullscreen → openfl __onLimeWindowFullscreen → __resize()（同
 * 逻辑尺寸幂等重导）与舞台上的 FullScreenEvent（进全屏的正常语义）；false
 * 腿不派 onFullscreen（NativeWindow 只对 true 派）；退出支尾
 * SDL_OnWindowResized 推一次 SIZE_CHANGED（非 DeX/Chromebook 上这一腿不
 * 改窗口尺寸，常为同值；若键盘真压矮过窗口则带当时的压矮值——随后的恢复
 * 腿 resize 在宽限内补正；SDL_SendWindowEvent 对 SIZE_CHANGED 无同值过
 * 滤，lime NativeApplication.hx:601-604 也照派 onResize）→ 落一条
 * winResize 行 + 幂等 remap（宽限期内），无害且是判据数据。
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
 * - REMAP_GRACE_MS = 3000（恢复执行后的视口重算宽限）：全屏翻转恢复若引发
 *   surface resize，Java 侧 sendCommand 虽在调用线程上等（SDLActivity.java:
 *   847 起最多 500ms），但 SDL 事件进 lime 要等下一次事件泵——**恢复腿的
 *   resize 常在 episode 判定核已关门之后才到**，只按 episode 门控会漏掉它
 *   （窗口变回去了而逻辑视口停在压矮值，SHOW_ALL 改信箱留边）；3s 宽限盖
 *   住这条尾巴。宽限外 episode 外的 resize（旋转/分屏）不重映射——PlayerBox
 *   类头「键盘 episode 外不在覆盖」的既有边界不动。
 * - 视口重算门（issue 要做什么 3）：episode 活跃（输入框 focusIn 起）或恢复
 *   后宽限内，window.onResize 到达即 PlayerBox.remapToWindow()。「窗口确实
 *   变了」的判据就是 resize 事件本身——没变就没人调，PlayerBox 不动（issue
 *   原文「没有变就不要动 PlayerBox」的接线面）；重算与 install 同公式单源
 *   （PlayerBox.viewportHeightFor），压矮腿/恢复腿都重算即「跟着恢复」。
 *
 * —— 诊断日志（issue 要做什么 1；行渲染单源 KeyboardRestoreLog、类别
 *    keyboard，词表与判读口径见 handbook/architecture/diag-log.md「键盘与
 *    全屏行」节与 assets.md 的 #461 节）——
 * focusIn/focusOut 只对输入型 TextField 打（焦点在别处不弹键盘，打了反而是
 * 噪音）；winResize 无条件打（episode 外的 resize 也是「窗口有没有变过」的
 * 判据数据）；restore 触发行 INFO。四行一律**先读数落行、后执行动作**——
 * 行记录触发时刻的现场（恢复后的读数由随后到达的 winResize 行自证）。
 * 窗口宽高 = window.width * window.scale（物理像素，Stage.__resize /
 * PlayerBox 同口径），舞台宽高 = stageWidth/stageHeight（逻辑像素）——两值
 * 并排即可判 issue 的推断：win 不变而黑边在 ⇒ 全屏状态丢失；win 变过又变回
 * ⇒ 窗口真缩放、PlayerBox 必须跟着恢复。restore 行只证「触发过」不证
 * 「生效了」——SDL 层的等值早退/执行失败不产生任何日志信号（行无条件先
 * 落、WARN 只盖异常），判恢复有没有生效看收起后的 winResize 行与画面本体
 * （工具栏完整、黑边消失）。
 *
 * —— 容错 ——恢复执行（全屏翻转 + 视口重算）包 try-catch：恢复接线
 * 不许把异常抛回 ENTER_FRAME 派发链（openfl uncaught 钩子只记录不吞、照旧
 * 重抛——把黑边变成闪退）；失败落一条 WARN，不带异常文本（toString 自爆
 * 防御，#303 同族——err 文本不落，日志行不许丢的裁决在两可时取行丢文本）。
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

	/** 恢复执行：翻转恢复沉浸式全屏（链证据见类头「恢复动作」节）+ 视口按当前窗口重算。 */
	private function restore(reason:String):Void {
		var d = readDims();
		// 先落行（触发时刻现场，含归因 reason）后执行
		DiagLog.log(KeyboardRestoreLog.LEVEL_RESTORE, KeyboardRestoreLog.CAT,
			KeyboardRestoreLog.restoreLine(reason, d.winW, d.winH, d.stageW, d.stageH));
		episodeActive = false;
		try {
			// 全屏**翻转恢复**而非重申：SDL_video.c SDL_SetWindowFullscreen
			// 按 flags 等值早退（类头「恢复动作」第 4 层），第一 episode 把
			// window->flags 置上 FULLSCREEN 位后，重申 =true 在 SDL 层静默
			// no-op；false 腿先清位（降级态上视觉 no-op），true 腿每个
			// episode 都重新施加沉浸式 flags。重算在没变时幂等（同窗同公式
			// 同值），变了的恢复腿由宽限期内的 winResize 补最后一笔
			window.fullscreen = false;
			window.fullscreen = true;
			PlayerBox.remapToWindow();
			remapGraceUntil = As3.getTimer() + REMAP_GRACE_MS;
		} catch (err:Dynamic) {
			// 诊断/恢复接线不许把异常抛回 ENTER_FRAME 派发链（类头「容错」节）
			DiagLog.log(DiagLog.LEVEL_WARN, KeyboardRestoreLog.CAT, "restore failed (" + reason + ")");
		}
	}
}
