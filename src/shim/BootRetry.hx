package shim;

import common.misc.Cookies;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import shim.BootRetryModel.BootRetryDecision;

/**
 * shim.BootRetry —— 启动失败/卡住的「网络异常，请检查网络后重试」提示层 +
 * 看门狗接线（// issue #185，平台胶水，原版没有）。
 *
 * 为什么存在：真机后端无响应时启动链黑屏（2026-12-04 所有者实测）——原版
 * 对启动失败只有「预加载器 _text 写一行错误文案」，重试＝用户在浏览器里
 * 刷新页面；手机上没有刷新动作，挂住的请求（lime/curl 网络栈，无浏览器
 * 兜底超时）也无人收口。所有者裁决：app 应该提示「网络异常」并让用户重试。
 * deviation 候选（登记型，所有者已裁决允许，由 Claude 代登 spec/
 * deviations.json）：「启动失败/卡住时显示网络异常+重试层」——原版无此 UI，
 * 覆盖启动期画面；(b) 看门狗触发是原版没有的判定（原版 7 秒 _timeoutStep1
 * 只记遥测不提示）。
 *
 * 组装（状态机/显示/计时分三层，单测只吃纯状态机 BootRetryModel）：
 * - 状态机：shim.BootRetryModel（触发判定 + 看门狗 + 重试闸，契约钉死在
 *   test/shim/BootRetryModelTest.hx）；
 * - 显示：BootRetryLayer（本文件私有类）——半透黑罩 + 白字文案 + 重试按钮
 *   盖 host（FarmLite 文档类实例）最上层；(a) 类触发时原版 _text 错误文案
 *   留在罩下隐约可见便于诊断（issue 要求）。shim 自绘不受视觉逐字照抄约束，
 *   但也不做花哨东西（issue 原话）；中文靠 shim.DeviceFonts（Main 构造链在
 *   boot 之前已 install，Android 上本层文字不会是空白）；
 * - 计时：haxe.Timer 500ms 周期喂 model.tick(As3.getTimer())——整个启动链
 *   本就架在 haxe.Timer 上（As3.setTimeout 全是它），同崩同躺、无独立盲区；
 *   500ms 对 25s 的 T 是 2% 粒度，且 timerMs 取对时刻的真值，跳变只影响
 *   触发延迟不影响判定正确性。
 *
 * 挂点（FarmLite 内各一行，均标 // PORT-NOTE:）：
 * - 构造器 install(this)（addChild(_text) 之后）；
 * - boot() 两道早退闸（openByFlashVar/snowSlide）之后 notifyBootStart()
 *   ——早退是原版的正常形态/拦截文案，不配「重试」，看门狗不武装（裁决同
 *   BootRetryModel 类头）；
 * - 六个错误分支（-1/-2/ecode/-3/-5/-6）各一行 notifyBootError(code)，
 *   原版文案与 setSnowslide 照写不改；
 * - startMain 的 startGame 调用之后 notifySceneReady()——场景装配完成即
 *   解除看门狗收层（issue 的「startMain 调用 startGame」时点）。
 *
 * 重试动作（agent 自决登记，issue 要求 PR 说明理由）：**进程内从 boot 起点
 * 重来**。排除另一条路的理由——重启 Activity：lime 没有重启原语，JNI 够
 * activity.recreate() 会把整个 openfl 舞台/Lime 生命周期拖进未验证水域，
 * 而 html5 目标根本没有对应物（重构跨目标两套重启路径只为避开进程内清理，
 * 本末倒置）。进程内重来的「清理半截状态」（issue 点名：挂着的请求、看门
 * 狗计时器、已加的子显示对象）落在两处：
 * - FarmLite.bootRetryRelaunch（代际号自增 + 清两道超时遥测计时器 + 拆
 *   半截 liteUI/liteModel + 复位双条件门数据 + 补建 _text + 重走 boot()）；
 * - FarmLite 代际闸 guardBootCallback：lime/curl 的在飞请求没有取消 API，
 *   CommandManager 单例也不暴露收回命令的出口（src/com/qzone/qfa/managers/
 *   CommandManager.hx:31-81 读核实）——挂着的请求无法字面取消，等价物是代际闸：
 *   旧 boot 的迟到回调整支丢弃。这同时是正确性硬需求不是洁癖：无闸时旧
 *   boot CGI 的迟到成功会让 checkStart 再进 startLiteUI 一支
 *   （removeChild(null) 崩/双 liteUI/双 bootData 覆写），迟到失败会在新
 *   boot 健康推进时误亮提示层。原版「刷新页面」靠整个播放器实例销毁丢弃
 *   在飞请求，代际闸就是进程内重来的同源语义。原版无重试、单 boot 生命周期
 *   内 epoch 恒等，闸对原版行为零改变。
 * 防雪闸照常生效（issue 硬要求）：重试点击先过 model.requestRetry 的
 * snowSlide 谓词（逐字照抄 legacy FarmLite.as:316-329），命中不重走、层
 * 改显原版 boot 拦截文案；放行后 boot() 内的原版 snowSlide() 闸还会再跑
 * 一遍（与原版刷新等价的双保险，非冗余——cookie 读取时点不同）。
 *
 * 范围边界（issue）：只管启动期，进农场之前。sceneDone 后一切事件不再
 * 影响输出（BootRetryModel 终点态），进入游戏后的网络失败原版有自己的
 * 弹窗处理，不在本 shim。
 *
 * 本类不进单测（显示/计时/钩子接线）——单测吃 BootRetryModel 纯状态机；
 * 显示面由 CI web-smoke（正常启动层从不出现、就绪后看门狗解除）与所有者
 * 真机验收（断开后端启动 → 提示层出现 → 恢复后端点重试 → 能进农场）。
 */
class BootRetry {
	private static var model:BootRetryModel = new BootRetryModel(BootRetryModel.WATCHDOG_MS);
	private static var host:FarmLite = null;
	private static var layer:BootRetryLayer = null;
	private static var watchdogTimer:haxe.Timer = null;

	/** FarmLite 构造器一行调。幂等：重复调不挂第二套（文档类实例单例，
	 * 防御位）。 */
	public static function install(param1:FarmLite):Void {
		if (host != null) {
			return;
		}
		host = param1;
		layer = new BootRetryLayer();
		layer.visible = false;
		layer.onRetry = onRetryClicked;
		host.addChild(layer);
		// 进程寿命的周期对时器：模型未武装时 tick 是空操作，停/启管理反而
		// 多一组跨代际的生命周期 bug 面
		watchdogTimer = new haxe.Timer(500);
		// PORT-NOTE: 诊断打点，不改行为（// issue #275）——haxe.Timer 派发链
		// 无 catch、不经 LoaderInfo 钩子（As3.setTimeout 同款通道）：经
		// guardNative 落 CAT_CRASH 后原样重抛，崩溃语义不变
		watchdogTimer.run = function():Void {
			DiagLog.guardNative(onWatchdogTick);
		};
	}

	/** boot 链起跑钩子（boot() 两道早退闸之后）。 */
	public static function notifyBootStart():Void {
		model.onBootStart(As3.getTimer());
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootRetry armed"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
	}

	/** issue #474 层级契约的出口：BootProgress 进度画面顶到最上层时，提示层
	 * 在树且可见要压回它之上（进度画面盖住「网络异常」违背 issue 的层级要求）。
	 * 返回提示层显示对象（install 之前 null）。只读出口，不改提示层任何行为。 */
	public static function promptLayer():DisplayObject {
		return layer;
	}

	/** 错误分支钩子（六个分支各一行，code 仅作诊断标签）。 */
	public static function notifyBootError(code:String):Void {
		model.onBootError(code);
		DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "bootRetry trigger error " + code); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
	}

	/** 场景装配完成钩子（startMain 调 startGame 之后）。 */
	public static function notifySceneReady():Void {
		model.onSceneReady();
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootRetry disarmed scene ready"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
	}

	private static function onWatchdogTick():Void {
		model.tick(As3.getTimer());
		syncLayer();
	}

	// 层可见性向状态机对齐：显示时先按当前舞台逻辑尺寸重排再顶到 host
	// 最上层（startLiteUI 的 _liteUI、重试补建的 _text 都可能在层显示后
	// 加进 host，不顶层会被盖住）；隐藏只翻 visible 不出树（invisible 不
	// 渲染不参与命中，零画面影响）。hidden→visible 跳变时把文案复位成
	// 网络异常提示（防雪闸拦截文案只活到本次显示周期）
	private static function syncLayer():Void {
		if (host == null || layer == null) {
			return;
		}
		if (model.shouldShowRetryLayer()) {
			var wasVisible:Bool = layer.visible;
			layer.layout(stageWidthOrFallback(), stageHeightOrFallback());
			if (layer.parent == host) {
				host.setChildIndex(layer, host.numChildren - 1);
			} else {
				host.addChild(layer);
			}
			layer.visible = true;
			if (!wasVisible) {
				layer.resetPrompt();
				DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "bootRetry layer shown"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			}
		} else {
			if (layer.visible) {
				DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootRetry layer hidden"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			}
			layer.visible = false;
		}
	}

	// 舞台逻辑尺寸（PlayerBox 重映射后的 stageWidth/stageHeight 即 UI 锚定
	// 坐标系，与原版 860×500 盒子语义同源）；stage 不可达的边角（文档类未
	// 上树）退回原版盒子尺寸
	private static function stageWidthOrFallback():Float {
		if (host.stage != null) {
			return host.stage.stageWidth;
		}
		return 860;
	}

	private static function stageHeightOrFallback():Float {
		if (host.stage != null) {
			return host.stage.stageHeight;
		}
		return 500;
	}

	private static function onRetryClicked():Void {
		if (host == null) {
			return;
		}
		// 墙钟 epoch 毫秒——与 snowslide cookie 的 time 字段同钟（FarmLite
		// setSnowslide 的 Date.getTime()，legacy FarmLite.as:245/:250）
		var wallMs:Float = Date.now().getTime();
		var decision:BootRetryDecision = model.requestRetry(wallMs, Cookies.getObject("snowslide"));
		if (decision == BootRetryDecision.SnowslideBlocked) {
			layer.showBlocked();
			DiagLog.log(DiagLog.LEVEL_WARN, DiagLog.CAT_LIFECYCLE, "bootRetry blocked by snowslide"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
			return;
		}
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootRetry relaunch"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		@:privateAccess host.bootRetryRelaunch();
		syncLayer();
	}
}

/**
 * 提示层本体（shim 自绘，不是翻译类）。半透黑罩盖住舞台——(a) 类触发时
 * 原版 _text 错误文案在罩下隐约可见（issue：保留下层原版错误文案便于
 * 诊断）；白字文案居中偏上，重试按钮居中。CommandManager.hx 的 Enforcer
 * 先例：文件级私有类落模块内。
 */
private class BootRetryLayer extends Sprite {
	private var backdrop:Sprite;
	private var prompt:TextField;
	private var button:Sprite;
	private var buttonText:TextField;

	// 点击回调由 BootRetry 静态面注入（层本体不碰状态机/Cookies——显示件）
	public var onRetry:Void->Void;

	public function new() {
		super();
		this.onRetry = null;
		this.backdrop = new Sprite();
		addChild(this.backdrop);
		this.prompt = new TextField();
		this.prompt.defaultTextFormat = new TextFormat(null, 20, 0xFFFFFF, false, false, false, null, null, TextFormatAlign.CENTER);
		this.prompt.width = 560;
		this.prompt.height = 70;
		this.prompt.multiline = true;
		this.prompt.wordWrap = true;
		this.prompt.text = BootRetryModel.RETRY_PROMPT_TEXT;
		addChild(this.prompt);
		this.button = new Sprite();
		this.button.graphics.beginFill(0x2E5E8C);
		this.button.graphics.drawRoundRect(0, 0, 140, 44, 8, 8);
		this.button.graphics.endFill();
		this.button.buttonMode = true;
		this.button.useHandCursor = true;
		this.buttonText = new TextField();
		this.buttonText.defaultTextFormat = new TextFormat(null, 20, 0xFFFFFF, false, false, false, null, null, TextFormatAlign.CENTER);
		this.buttonText.width = 140;
		this.buttonText.height = 30;
		this.buttonText.y = 7;
		this.buttonText.mouseEnabled = false;
		this.buttonText.text = BootRetryModel.RETRY_BUTTON_TEXT;
		this.button.addChild(this.buttonText);
		this.button.addEventListener(MouseEvent.CLICK, this.onButtonClicked);
		addChild(this.button);
	}

	// 按舞台逻辑尺寸重排（每次显示时调——PlayerBox 重映射在开屏前已落定，
	// 启动期内尺寸不变，不挂 RESIZE）。文案与按钮避开 y200-300 一带：那是原版
	// _text 错误文案的固定位置（FarmLite 构造器 x40/y200/h100），(a) 类触发时
	// 原文在罩下隐约可读（0.45 罩下黑字落灰底，诊断够读）——两件都不压上去
	public function layout(sw:Float, sh:Float):Void {
		this.backdrop.graphics.clear();
		this.backdrop.graphics.beginFill(0x000000, 0.45);
		this.backdrop.graphics.drawRect(0, 0, sw, sh);
		this.backdrop.graphics.endFill();
		this.prompt.x = (sw - this.prompt.width) / 2;
		this.prompt.y = 90;
		this.button.x = (sw - 140) / 2;
		this.button.y = 350;
	}

	public function resetPrompt():Void {
		this.prompt.text = BootRetryModel.RETRY_PROMPT_TEXT;
	}

	// 防雪闸命中：改显原版 boot 拦截文案逐字（legacy FarmLite.as:344——
	// 重试按钮＝原版的刷新页面，拦截待遇与原版刷新同源）
	public function showBlocked():Void {
		this.prompt.text = BootRetryModel.SNOWSLIDE_BLOCK_TEXT;
	}

	private function onButtonClicked(param1:MouseEvent):Void {
		if (this.onRetry != null) {
			this.onRetry();
		}
	}
}
