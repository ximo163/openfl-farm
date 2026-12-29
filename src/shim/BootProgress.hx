package shim;

import com.qzone.qfa.events.LoaderEvent;
import openfl.display.Bitmap;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.utils.Assets;

/**
 * shim.BootProgress —— 启动进度画面：android-only 进度条 + 正在加载的内容
 * 提示，取代白屏（// issue #474，平台胶水，原版没有）。
 *
 * 为什么存在：真机正常启动也有 ~2.3s 白屏（2026-12-19 所有者 SM-S9420 实测，
 * 后端慢时一次光等 mync CGI 就 20s），整条启动链（玩家数据 + 三份 xml + lite_ui
 * → addon 配置 + 四个资产库 → 主程序起跑）画面上只有白底，看不出在等什么。
 * 原版进入前也有进度条（module/loading2_v_3.swf，由网页外壳播放），移植后
 * 没有接——加上它符合原版的体验，样式按 issue、不照搬原版。deviation 候选
 * （登记型）：「启动时显示进度画面」——原版无此 UI，由人登记 spec/deviations.json。
 *
 * 组装（BootRetry 同款「模型 + 显示」分工，#185 先例）：
 * - 状态机：shim.BootProgressModel（进度计数 + 文案行 + 移除时机 + 铺盖几何，
 *   契约钉死在 test/shim/BootProgressModelTest.hx）；
 * - 显示：BootProgressLayer（本文件私有类）——底图/纯色 + 半透明深色底板 +
 *   白字文案 + 420×14 进度条（// issue #474 尺寸与配色：宽 420 高 14、距底
 *   56 逻辑像素、填充 0x3DAA2B、描边 0x1E6B14、文字 16 号居中垫半透明深色底）；
 * - 驱动：层自身 ENTER_FRAME 每帧喂 model.onFrame(As3.getTimer())——帧驱动
 *   是移除时机的硬要求（移除一律在帧边界收口，不与条件成立同帧，见模型类头
 *   裁决项），顺手承担文案/进度条的每秒刷新（已等秒数走秒）。
 *
 * **只在 android 启用**（// issue #474）：html5 与测试目标不挂显示层——全部
 * 公共方法的实现体都在 #if android 内，非 android 是空操作（fileEventDispatcher
 * 返回 null，CmdLoadFile.execute 的 truthy 判空走原版分支），CI web-smoke
 * 与画面比对不受影响。中文靠 shim.DeviceFonts 的路径别名通道（Main 构造链
 * 在本 shim install 之前已装，Android 上本层文字不会是空白，BootRetry 同款
 * 先例）。
 *
 * 挂点（FarmLite/BackgroundScreen 内各一行，均标 // PORT-NOTE:）：
 * - FarmLite 构造器 install(this)（BootRetry.install 之后）；
 * - boot() 两道早退闸之后 notifyBootStart()（BootRetry.notifyBootStart 同处
 *   ——早退是原版正常出口/拦截面，不盖进度画面）；
 * - onIndexPageSuccess 成功路径 notifyPlayerDataComplete()；
 * - startLiteUI 的 addChild(_liteUI) 之后 notifyStage2Start()；
 * - startMain 的 startGame 调用之后 notifyMainStarted()（合并模型两件
 *   onMainProgramStarted + onSceneReady——模型类头「挂点」节两处同址，
 *   「一行一处」取一行）；
 * - BackgroundScreen.replaceDecorate 的 DECOR_INDEX_BG 分支
 *   notifyBackgroundPlaced()、onLoadFailed notifyBackgroundFailed()。
 * 逐文件完成不走翻译代码的新钩子行：FarmLite 在 boot()/startLiteUI() 的
 * run 参数表里传原版机制自带的 dispatcher 键（CmdLoadFile.as:74-76 存下、
 * :29-31 把每个 LoaderEvent 转发——机制本身逐字原版，只是原版的这两处
 * 调用没用它），dispatcher 由本 shim fileEventDispatcher() 创建。选这条
 * 而不是 CmdLoadFile.handleEvents 直挂的理由：代际硬需求（// issue #474
 * 「上一次启动的迟到回调不能推进进度（沿用 guardBootCallback 的代际判断）」）
 * ——直挂拿不到 boot 代际（命令实例/params 里都没有），重试后旧 boot 的迟到
 * COMPLETE 会把新 boot 的进度抬前；dispatcher 创建时捕获代际随事件走，是
 * 「复用 guardBootCallback 的代际检查」的直译（BootProgressModel 类头
 * 代际节的建议接线，implement 据此定稿）。
 *
 * 层级契约（// issue #474）：
 * - startLiteUI/startMain 的 addChild 会盖住进度画面露出白底——每个 notify
 *   收 syncLayer() 把进度层顶回最上（同步调用在同一帧内，BootRetry.syncLayer
 *   同款做法）；
 * - 但 BootRetry 的提示层（网络异常/看门狗）恒在进度画面之上且可点：syncLayer
 *   顶层后若提示层在树且可见，把它压回最上（BootRetry.promptLayer() 出口）；
 *   进度画面不拦截点击（mouseEnabled/mouseChildren 双关），提示层的「重试」
 *   在任何 z 序下都可点。
 *
 * 与原生启动图的交接（// issue #474 硬要求，platform/ 不归本单）：
 * MainActivity 在画布上盖了一张与底图同一张的原生图挡引擎启动白屏，2.5s 后
 * 自撤。本层在第一帧真正渲染之后的下一个 ENTER_FRAME 用 JNI 调
 * com/qfarm/openflfarm/MainActivity 的静态 hideBootCover()V 把它撤掉——必须
 * 等进度画面真正画到屏幕上之后再调（ENTER_FRAME 先于当帧渲染，首帧的
 * ENTER_FRAME 里画面还没上屏），否则换过去时闪白。只调一次；方法不存在或
 * 调用出错时忽略，不能影响启动。
 *
 * 不移除不复活（// issue #474）：移除只在 onFrame 的帧边界（模型收口），
 * 离树拆监听后不再出现——之后换背景/预览装饰/去好友家/重新载入都不会再出现
 * 进度画面。不为了让进度条好看而插入任何等待（issue 硬要求）。
 *
 * 本类不进单测（显示/计时/钩子接线）——单测吃 BootProgressModel 纯状态机；
 * 显示面由 CI web-smoke/画面比对不变（非 android 零干预）与所有者真机验收
 * （白屏 0 帧、「地块浮在白底上」帧 0、进度从第一帧可见、后端关掉时能看到
 * 在等哪一项、25s 后重试可达）。
 */
class BootProgress {
	private static var model:BootProgressModel = new BootProgressModel();
	private static var host:FarmLite = null;
	private static var layer:BootProgressLayer = null;

	// fileEventDispatcher() 创建时捕获的 boot 代际（模型自持计数器的返回值，
	// notifyBootStart 先于 boot() 内的 CmdLoadFile 发起，同一 boot() 栈内恒同步）
	private static var currentEpoch:Int = 0;

	// JNI 已调位（只调一次，// issue #474；重试/换装都不重复调）与
	// 上屏帧计数（首个 ENTER_FRAME 里画面还没渲染——当帧渲染在事件派发之后，
	// 第 2 个 ENTER_FRAME 时第 1 帧已上屏，此刻撤原生盖图才不闪白）
	private static var coverHidden:Bool = false;
	private static var renderedFrames:Int = 0;

	/** FarmLite 构造器一行调（BootRetry.install 之后）。幂等：重复调不挂
	 * 第二套（文档类实例单例，防御位）。非 android 空操作。 */
	public static function install(param1:FarmLite):Void {
		#if android
		if (host != null) {
			return;
		}
		host = param1;
		layer = new BootProgressLayer();
		layer.visible = false;
		host.addChild(layer);
		layer.addEventListener(Event.ENTER_FRAME, onEnterFrame);
		#end
	}

	/** boot 链起跑钩子（boot() 两道早退闸之后，BootRetry.notifyBootStart 同处）。 */
	public static function notifyBootStart():Void {
		#if android
		currentEpoch = model.onBootStart(As3.getTimer());
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootProgress boot start"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
		#end
	}

	/** 阶段二起跑钩子（startLiteUI，addChild(_liteUI) 之后、CmdLoadFile 发起前）。 */
	public static function notifyStage2Start():Void {
		#if android
		model.onStage2Start(As3.getTimer());
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootProgress stage2 start"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
		#end
	}

	/** 玩家数据完成钩子（onIndexPageSuccess 成功路径，guardBootCallback 内）。 */
	public static function notifyPlayerDataComplete():Void {
		#if android
		model.onPlayerDataComplete();
		syncLayer();
		#end
	}

	/** 主程序起跑 + 场景装配完成钩子（startMain 的 startGame 调用之后）：
	 * 合并模型的 onMainProgramStarted + onSceneReady（两处同址，取一行，
	 * 见类头挂点节）。 */
	public static function notifyMainStarted():Void {
		#if android
		model.onMainProgramStarted();
		model.onSceneReady(As3.getTimer());
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootProgress main started scene ready"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		syncLayer();
		#end
	}

	/** 背景已放置钩子（BackgroundScreen.replaceDecorate 的 DECOR_INDEX_BG 分支）。
	 * 不同步层级——本钩子不伴随 addChild，移除时机统一由帧边界收口。 */
	public static function notifyBackgroundPlaced():Void {
		#if android
		model.onBackgroundPlaced();
		#end
	}

	/** 背景加载失败钩子（BackgroundScreen.onLoadFailed）。 */
	public static function notifyBackgroundFailed():Void {
		#if android
		model.onBackgroundFailed();
		#end
	}

	/** 逐文件完成观察口的 dispatcher（FarmLite 在 boot()/startLiteUI() 的 run
	 * 参数表里传 "dispatcher" 键——原版机制：CmdLoadFile 存 params.dispatcher
	 * 并把每个 LoaderEvent 转发，CmdLoadFile.as:74-76/:29-31）。创建时捕获当前
	 * boot 代际：notifyBootStart 先于 boot() 内的 CmdLoadFile 发起（同一 boot()
	 * 栈内），捕获值即本次 boot 的代际；重试后旧 dispatcher 转发的迟到事件带
	 * 旧代际，模型整支丢弃（// issue #474「上一次启动的迟到回调不能推进进度」）。
	 * 非 android 返回 null——execute 的 truthy 判空走原版分支，零干预。 */
	public static function fileEventDispatcher():EventDispatcher {
		#if android
		var dispatcher:EventDispatcher = new EventDispatcher();
		var boundEpoch:Int = currentEpoch;
		dispatcher.addEventListener(LoaderEvent.COMPLETE, function(param1:LoaderEvent):Void {
			if (param1.item != null) {
				model.onFileComplete(param1.item.url, boundEpoch);
			}
		});
		return dispatcher;
		#else
		return null;
		#end
	}

	#if android
	// 帧驱动（层在树即派发）：移除时机的统一收口 + 文案/进度条刷新 + 原生
	// 盖图交接。显示层不读真实时钟之外的状态——时间一律 As3.getTimer()
	// 喂进模型（与启动链计时同源）
	private static function onEnterFrame(param1:Event):Void {
		if (host == null || layer == null) {
			return;
		}
		if (!layer.visible) {
			return;
		}
		var nowMs:Int = As3.getTimer();
		model.onFrame(nowMs);
		if (!model.shouldShow()) {
			dismantleLayer();
			return;
		}
		layer.layout(stageWidthOrFallback(), stageHeightOrFallback());
		layer.updateProgress(model.statusLine(nowMs), model.percent());
		if (renderedFrames >= 1 && !coverHidden) {
			hideNativeBootCover();
		}
		renderedFrames += 1;
	}

	// 帧边界移除的唯一执行处：离树 + 拆 ENTER_FRAME（此后真机上没有再走
	// boot() 的路径会重新点亮——模型 REMOVED 终态兜底，监听拆了连帧都不喂）
	private static function dismantleLayer():Void {
		layer.removeEventListener(Event.ENTER_FRAME, onEnterFrame);
		if (layer.parent == host) {
			host.removeChild(layer);
		}
		DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootProgress layer hidden"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
	}

	// 显示方向同步：可见则顶到最上（startLiteUI/startMain 的 addChild 会盖住
	// 进度层，每个 notify 收一次本方法保证同帧内回顶层）；BootRetry 提示层
	// 在树且可见时压回它之上（// issue #474 层级契约——提示层恒在进度画面
	// 之上）。隐藏方向不归本方法：移除时机是帧边界语义，统一走 onEnterFrame
	// 的 dismantleLayer
	private static function syncLayer():Void {
		if (host == null || layer == null) {
			return;
		}
		if (!model.shouldShow()) {
			return;
		}
		if (layer.parent == host) {
			host.setChildIndex(layer, host.numChildren - 1);
		} else {
			host.addChild(layer);
		}
		var prompt:DisplayObject = BootRetry.promptLayer();
		if (prompt != null && prompt.parent == host && prompt.visible) {
			host.setChildIndex(prompt, host.numChildren - 1);
		}
		if (!layer.visible) {
			layer.visible = true;
			// 上屏帧计数只在点亮一刻归零——首帧渲染之后的下一个 ENTER_FRAME
			// 撤原生盖图（见类头「与原生启动图的交接」节）；重试点亮不重复归零
			// 也无关（coverHidden 已置，JNI 只调一次）
			renderedFrames = 0;
			DiagLog.log(DiagLog.LEVEL_INFO, DiagLog.CAT_LIFECYCLE, "bootProgress layer shown"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		}
	}

	// 撤原生启动图（JNI，一次性；// issue #474）：createStaticMethod 的
	// quietFail 拿 null/调用出错都吞掉——方法不存在不能影响启动；不调用的话
	// 原生图 2.5s 后也会自撤，只是会挡住这段时间的进度条
	private static function hideNativeBootCover():Void {
		coverHidden = true;
		try {
			var method:Dynamic = lime.system.JNI.createStaticMethod("com/qfarm/openflfarm/MainActivity", "hideBootCover", "()V", false, true);
			if (method != null) {
				method();
			}
		} catch (e:Dynamic) {}
	}

	// 舞台逻辑尺寸（PlayerBox 重映射后的 stageWidth/stageHeight 即 UI 锚定
	// 坐标系——android 上宽恒 SCENE_WIDTH 1024，issue 的「逻辑单位」）；
	// stage 不可达的边角退回原版盒子尺寸。PlayerBox.install 在 FarmLite 构造
	// 之后才跑，boot 期前两帧读数会变化——layout 每帧按现读重排，首帧渲染
	// 前已落定（ENTER_FRAME 先于当帧渲染）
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
	#end
}

/**
 * 进度画面本体（shim 自绘，不是翻译类）。自下而上：底图（boot/bg.jpg 存在
 * 则按 BootProgressModel.bgCoverRect 等比铺盖居中裁边，缺位落纯色 0xE8F5D0，
 * 均 // issue #474）+ 半透明深色底板（垫文案与进度条，任何图片上都看得清）
 * + 16 号居中白字 + 420×14 进度条（浅色圆角底槽、深绿描边 0x1E6B14、绿色
 * 填充 0x3DAA2B、下边距屏底 56 逻辑像素）。不拦截点击（mouseEnabled/
 * mouseChildren 双关——容器双关后子件也不参与命中，BootRetry 提示层的
 * 「重试」在任何 z 序下都可点）。CommandManager.hx 的 Enforcer 先例：
 * 文件级私有类落模块内。
 */
private class BootProgressLayer extends Sprite {
	private var backdrop:Sprite;
	private var bgBitmap:Bitmap;
	private var strip:Sprite;
	private var statusText:TextField;
	private var barSlot:Sprite;
	private var barFill:Sprite;

	// 进度条锚位（layout 重排时刷新，redrawBar 用）：水平居中、下边距屏底 56
	private var barX:Float;
	private var barY:Float;

	// 去抖：文案/百分数没变不重排文本与重画填充（帧驱动每秒才变一次已等秒数）
	private var lastLine:String = null;
	private var lastPercent:Int = -1;
	private var lastW:Float = -1;
	private var lastH:Float = -1;

	// 每帧 layout 是正确性硬需求不是洁癖——install 在 FarmLite 构造器，
	// PlayerBox.install 在其后才重映射舞台逻辑尺寸，boot 期首帧读数会变。
	// 底图位图只取一次（Assets 命中即缓存对象），layout 只调缩放与坐标
	public function new() {
		super();
		this.mouseEnabled = false;
		this.mouseChildren = false;
		this.backdrop = new Sprite();
		addChild(this.backdrop);
		this.bgBitmap = this.loadBootPicture();
		this.strip = new Sprite();
		addChild(this.strip);
		this.statusText = new TextField();
		// 字体名 null（与 BootRetry 同款写法）——Android 上走 shim.DeviceFonts
		// 的路径别名通道（DroidSans 兜底名全命中系统 CJK），html5 落浏览器
		// 字体栈；本层只在 android 显示
		this.statusText.defaultTextFormat = new TextFormat(null, 16, 0xFFFFFF, false, false, false, null, null, TextFormatAlign.CENTER);
		this.statusText.width = 460;
		this.statusText.height = 24;
		this.strip.addChild(this.statusText);
		this.barSlot = new Sprite();
		addChild(this.barSlot);
		this.barFill = new Sprite();
		addChild(this.barFill);
		this.barX = 0;
		this.barY = 0;
	}

	// boot/bg.jpg 铺盖位图：资产存在则等比铺盖（尺寸不做死，bgCoverRect 入参
	// 化——2400×1080 是另行 PR 入库的那张图，换图只换文件）；不存在/取数
	// 出错都返回 null，layout 落纯色底。取数异常吞掉的理由同 JNI 交接：
	// 启动画面不能反过来挡住启动
	private function loadBootPicture():Bitmap {
		try {
			if (!Assets.exists("boot/bg.jpg")) {
				return null;
			}
			var data = Assets.getBitmapData("boot/bg.jpg");
			if (data == null) {
				return null;
			}
			var bitmap = new Bitmap(data);
			addChild(bitmap);
			return bitmap;
		} catch (e:Dynamic) {
			return null;
		}
	}

	// 按舞台逻辑尺寸重排（帧驱动调用；尺寸没变直接跳）。文案在进度条上方、
	// 两者后面垫同一条半透明深色底（// issue #474）：底板宽 460（条宽 420
	// 两侧各 20 边距），竖向盖文案上下各 8 边距
	public function layout(sw:Float, sh:Float):Void {
		if (sw == this.lastW && sh == this.lastH) {
			return;
		}
		this.lastW = sw;
		this.lastH = sh;
		this.backdrop.graphics.clear();
		this.backdrop.graphics.beginFill(0xE8F5D0);
		this.backdrop.graphics.drawRect(0, 0, sw, sh);
		this.backdrop.graphics.endFill();
		if (this.bgBitmap != null) {
			var rect = BootProgressModel.bgCoverRect(this.bgBitmap.bitmapData.width, this.bgBitmap.bitmapData.height, sw, sh);
			this.bgBitmap.scaleX = rect.scale;
			this.bgBitmap.scaleY = rect.scale;
			this.bgBitmap.x = rect.x;
			this.bgBitmap.y = rect.y;
			// 位图在场时纯色底被盖满（等比铺盖两向都不小于屏），不掀掉
		}
		// 进度条：宽 420 高 14、水平居中、下边距屏底 56（// issue #474）
		this.barX = (sw - 420) / 2;
		this.barY = sh - 56 - 14;
		this.barSlot.graphics.clear();
		this.barSlot.graphics.lineStyle(1.5, 0x1E6B14);
		this.barSlot.graphics.beginFill(0xFFFFFF, 0.45);
		this.barSlot.graphics.drawRoundRect(0, 0, 420, 14, 14, 14);
		this.barSlot.graphics.endFill();
		this.barSlot.x = this.barX;
		this.barSlot.y = this.barY;
		// 半透明深色底板：垫文案与进度条（// issue #474 原话「文字和进度条
		// 后面垫一条半透明深色底」）。条内竖向排布＝上边距 8＋文案 24＋间隔 6
		// ＋进度条 14＋下边距 8＝60——条底边比进度条底边低 8
		this.strip.graphics.clear();
		this.strip.graphics.beginFill(0x000000, 0.4);
		this.strip.graphics.drawRoundRect(0, 0, 460, 60, 10, 10);
		this.strip.graphics.endFill();
		this.strip.x = (sw - 460) / 2;
		this.strip.y = this.barY - 6 - 24 - 8;
		// 文案：进度条上方、16 号居中（// issue #474）。statusText 是 strip 的
		// 子件，坐标相对条内——上边距 8，不是舞台绝对位置
		this.statusText.x = 0;
		this.statusText.y = 8;
		this.redrawBar();
	}

	/** 文案行与填充按模型现值刷新（帧驱动调用；值没变不动作）。 */
	public function updateProgress(line:String, percent:Int):Void {
		if (line != this.lastLine) {
			this.lastLine = line;
			this.statusText.text = line;
		}
		if (percent != this.lastPercent) {
			this.lastPercent = percent;
			this.redrawBar();
		}
	}

	// 填充重画：槽内 2px 内缩让深绿描边整圈露出；宽度按百分数等比、0% 空槽。
	// 圆角半径随宽度收窄（椭圆宽高超椭圆高会畸变），不打满时右缘也是圆的
	private function redrawBar():Void {
		this.barFill.graphics.clear();
		var pct:Int = this.lastPercent;
		if (pct > 0) {
			var w:Float = 416 * pct / 100;
			this.barFill.graphics.beginFill(0x3DAA2B);
			this.barFill.graphics.drawRoundRect(0, 0, w, 10, Math.min(w, 10), Math.min(w, 10));
			this.barFill.graphics.endFill();
		}
		this.barFill.x = this.barX + 2;
		this.barFill.y = this.barY + 2;
	}
}
