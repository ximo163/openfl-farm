package shim;

import common.Consts;
import openfl.Lib;
import openfl.display.StageScaleMode;

/**
 * 播放器盒子的宿主等价物——屏幕适配的唯一落点，翻译类一律不碰
 * scaleMode / 舞台逻辑尺寸（FarmLite.setup 照译的 NO_SCALE 不动）。
 *
 * 原版：nc.htm 的 swfobject 把播放器盒子钉死在 860×500（PublishSettings
 * Width/Height），FarmLite.as:406 的 `stage.scaleMode = NO_SCALE` 在固定
 * 盒子里是 no-op，舞台读数恒 860×500；代码全按 stageWidth/stageHeight
 * 锚定 UI、FarmLayer 以 scrollRect 视口在 1024×800 的场景内容里平移。
 *
 * openfl：Android 的 surface 是全屏（如 2340×1080），照译的 NO_SCALE 把
 * 盒子拆掉——舞台读数变全屏、内容原尺寸锚左上、UI 全散（#10 真机实证）。
 * openfl 9.5.2 的 Window 构造器对 resizable=false 本来就设 SHOW_ALL+逻辑
 * 尺寸，但那只是把盒子缩进信箱（860×500 比例下 19.5:9 屏白边占 21%）。
 *
 * 终态（2026-11-21 所有者拍板「铺满全屏」，deviations.json
 * android-fullbleed-viewport）：逻辑视口重映射为
 * - 宽 = Consts.SCENE_WIDTH（1024，场景内容的真实宽度，再宽原版没画）
 * - 高 = windowH/windowW × 1024（自适应，上限 SCENE_HEIGHT 800）
 * 等比缩放、零信箱；UI 锚点全部随 stageWidth/stageHeight 自适应（原代码
 * 即如此写）。代价（所有者知情）：横向场景拖动余量归零（视口=内容宽，
 * FarmLayer 钳制永假），纵向余量保留；宽于 2.05 的屏纵向视野比 860×500
 * 略少（2340×1080 上 473 vs 500）。
 * html5（窗口即 860×500）与桌面窗口（surface 不宽于盒子）不重映射，行为
 * 不变，CI web-smoke 把关。
 */
class PlayerBox {
	public static function install():Void {
		var stage = Lib.current.stage;
		#if !html5
		// 与 Stage.__resize 同口径的物理像素（openfl Stage.__resize：
		// window.width * window.scale）
		var window = stage.window;
		var windowW = window.width * window.scale;
		var windowH = window.height * window.scale;
		// 只在 surface 宽于原播放器盒子（Project.xml 860）时重映射：
		// 桌面 860×500 固定窗口维持原样
		if (windowW > 860) {
			var scale = windowW / Consts.SCENE_WIDTH;
			var viewportH = Math.round(windowH / scale);
			if (viewportH > Consts.SCENE_HEIGHT) {
				viewportH = Consts.SCENE_HEIGHT;
			}
			@:privateAccess stage.__setLogicalSize(Consts.SCENE_WIDTH, viewportH);
		}
		#end
		stage.scaleMode = StageScaleMode.SHOW_ALL;
	}

	/**
	 * 舞台倍率 k（1 设备像素 ÷ 1 逻辑像素，#229）：SHOW_ALL + 逻辑宽
	 * SCENE_WIDTH 下横纵同倍率，与上方重映射同一公式，按 window 现读现算
	 * ——不依赖 install 已跑（FarmLite 构造链里 super() 先于 install，
	 * 皮肤符号可能在 install 前绑定，取值本身与是否重映射过无关）。
	 * html5 与桌面固定 860 窗口不重映射，恒 1；窗口读不到（eval 单测无
	 * stage/window）也回 1。旋转/分屏改窗口尺寸不在覆盖（install 同样
	 * 一次性，见类头）。
	 */
	public static function rasterScale():Float {
		#if html5
		return 1.0;
		#else
		if (Lib.current == null || Lib.current.stage == null || Lib.current.stage.window == null) {
			return 1.0;
		}
		var window = Lib.current.stage.window;
		var windowW = window.width * window.scale;
		if (windowW > 860) {
			return windowW / Consts.SCENE_WIDTH;
		}
		return 1.0;
		#end
	}

	/**
	 * 重映射视口高的纯公式（// issue #461 write-tests 阶段的 throw stub，
	 * 真身随 implement 原地填实；契约钉在 test/shim/PlayerBoxViewportTest.hx）。
	 *
	 * 为什么存在：issue #461 要做什么 3——键盘收起恢复全屏时「窗口大小如果
	 * 确实变了又变回来，要保证画面缩放跟着恢复」。install 的重映射只在启动
	 * 跑一遍（类头「旋转/分屏改窗口尺寸不在覆盖」）：若键盘弹出/收起引发
	 * window resize 一去一回，收起的瞬间必须按**同一公式**重算逻辑视口——
	 * 公式因此提成纯函数单源（install 与 implement 的 resize 恢复共用，
	 * 不得抄第二份）。参数 windowW/windowH 是物理像素（window.width *
	 * window.scale，与 install 同口径）。
	 *
	 * 规则（逐字提取自 install 现行实现，不得漂移）：
	 * scale = windowW / Consts.SCENE_WIDTH；viewportH = Math.round(windowH /
	 * scale)，上限 Consts.SCENE_HEIGHT（超出钉回）。windowW <= 860 不重映射
	 * 的门在 install 调用侧，本函数只装公式本身。
	 *
	 * 窗口是否真的会变是 issue 标明未证实的数据缺口（日志落地前不知道）：
	 * 若诊断证实窗口尺寸全程不变，resize 恢复接线可不落地（issue「没有变
	 * 就不要动 PlayerBox」），本公式仍归 install 单源使用。
	 */
	public static function viewportHeightFor(windowW:Float, windowH:Float):Int {
		throw new openfl.errors.Error("not implemented");
	}
}
