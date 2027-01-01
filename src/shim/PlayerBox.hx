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
 *
 * #461（2026-12-31；#533 修正口径）：重映射入口从此只有 install 的一次性
 * ——键盘 episode 接线需要第二个重入口：resize 进 lime 要等下一次事件泵，
 * 常落在 episode 判定核关门之后，只按 episode 门控会漏掉迟到的 resize。
 * 落地形：`remapToWindow()` 与 install 同门同公式（`viewportHeightFor`
 * 单源）；调用门控在 shim.KeyboardRestoreRuntime（键盘 episode 活跃 +
 * 恢复后 3s 宽限——窗口尺寸确实变了才有人调它，没变不动这里，issue
 * 「没有变就不要动 PlayerBox」的接线面；#533 实测键盘弹出/收起全程窗口
 * 尺寸不变，宽限是保险不是常态路径）；键盘 episode 外的 resize
 *（旋转/分屏）仍不在覆盖，行为同 install 一次性时代。
 *
 * #483（2027-01-01）：episode 外的 resize **进覆盖了**——「旋转/分屏不在
 * 覆盖」的旧边界作废。归因（自动测试 run 52522446062，Android 14 模拟器）：
 * 启动时系统状态栏/导航栏还没隐藏，install 读到高 ≈954 的窗口、随后系统
 * 栏隐藏窗口变 1080，画面高度停在旧值 → 底部一条 ≈125px 白边（本次不用
 * 重开也修不掉，因为平时不再有人调重算）。宽度同理不可假定固定（同一台
 * 模拟器避让打孔读 2273/占满读 2400）。判定核 shim.ViewportRemapModel
 *（何时重算一次：尺寸稳定 stableMs 没再变才按最后尺寸重算、键盘 episode
 * 期间只记账、尺寸没变零产出）接管全部 resize 通知；执行仍是本类
 * remapToWindow，同门同公式不变。诊断行 shim.ViewportRemapLog：install
 * 行落在本函数的重映射生效路径（html5/桌面固定盒子无重映射不落），remap
 * 行落在 runtime 执行 Remap 处。重算后的 UI 跟随（工具栏/背包栏/右上角
 * 图标/弹窗居中/场景拖动范围）归 shim.ViewportFollowRuntime（stage
 * Event.RESIZE 通道，openfl __setLogicalSize → Stage.__resize 逻辑尺寸
 * 真变了才派发）。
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
			var viewportH = viewportHeightFor(windowW, windowH);
			// 诊断行（// issue #483 要做什么 6）：启动读数与应用结果——
			// 白边归因（系统栏没隐藏时 install 装了多矮的画面）全靠这行
			DiagLog.log(ViewportRemapLog.LEVEL_INSTALL, ViewportRemapLog.CAT,
				ViewportRemapLog.installLine(windowW, windowH, viewportH));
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
	 * stage/window）也回 1。#483 起 resize 全程进覆盖（类头 #483 节），
	 * 本函数按 window 现读现算——窗口宽度真变了（分屏/折叠屏）返回值随之
	 * 变，但 CacheHiRes/Scale9Skin 的既有缓存按启动 k 生成、不跟着重建
	 *（issue 要做什么 5 的宽度变化面按 issue 原文写成范围外事项，登记在
	 * handbook 画面适配页）。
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
	 * 重映射视口高的纯公式（// issue #461：从 install 现行实现逐字提取的
	 * 单源，install 与 KeyboardRestoreRuntime 的 resize 恢复共用，不得抄
	 * 第二份）。
	 *
	 * 为什么存在：issue #461 要做什么 3——输入结束后重算画面时「窗口大小
	 * 如果确实变了又变回来，要保证画面缩放跟着恢复」。install 的重映射只在
	 * 启动跑一遍（类头「旋转/分屏改窗口尺寸不在覆盖」）：若 window resize
	 * 一去一回，收起的瞬间必须按**同一公式**重算逻辑视口——公式因此提成
	 * 纯函数单源。参数 windowW/windowH 是物理像素（window.width *
	 * window.scale，与 install 同口径）。
	 *
	 * 规则（逐字提取自 install 现行实现，不得漂移）：
	 * scale = windowW / Consts.SCENE_WIDTH；viewportH = Math.round(windowH /
	 * scale)，上限 Consts.SCENE_HEIGHT（超出钉回）。windowW <= 860 不重映射
	 * 的门在 install/remapToWindow 调用侧，本函数只装公式本身。
	 *
	 * 「窗口会不会真变」曾是 issue 标明未证实的数据缺口，#533 日志实测已
	 * 落地：键盘弹出/收起全程窗口尺寸不变——resize 恢复接线是保险（没人调
	 * remapToWindow 时零干预），本公式仍归 install/remapToWindow 单源使用。
	 */
	public static function viewportHeightFor(windowW:Float, windowH:Float):Int {
		var scale = windowW / Consts.SCENE_WIDTH;
		var viewportH = Math.round(windowH / scale);
		if (viewportH > Consts.SCENE_HEIGHT) {
			viewportH = Consts.SCENE_HEIGHT;
		}
		return viewportH;
	}

	/**
	 * 按**当前**窗口读数重跑一次启动重映射（install 的等价重入口，// issue
	 * #461；#483 起平时 resize 也进覆盖）。唯一调用方 shim.KeyboardRestore
	 * Runtime——它把 ViewportRemapModel 产出的 Remap 动作落到这里（类头
	 * #483 节），html5/桌面不会被调到、窗口没变时判定核也不产出。门与
	 * install 同形：宽不超 860（桌面固定窗）不重映射；__setLogicalSize
	 * 内部走 Stage.__resize 全量重导（逻辑尺寸真变了会派发 stage
	 * Event.RESIZE——UI 跟随者经 shim.ViewportFollowRuntime 接这条通道），
	 * 无需再动 scaleMode。
	 */
	public static function remapToWindow():Void {
		#if !html5
		var stage = Lib.current.stage;
		if (stage == null) {
			return;
		}
		var window = stage.window;
		if (window == null) {
			return;
		}
		// 与 Stage.__resize 同口径的物理像素（install 同款读数）
		var windowW = window.width * window.scale;
		var windowH = window.height * window.scale;
		if (windowW > 860) {
			@:privateAccess stage.__setLogicalSize(Consts.SCENE_WIDTH, viewportHeightFor(windowW, windowH));
		}
		#end
	}
}
