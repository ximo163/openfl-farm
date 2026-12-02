package shim;

import openfl.display.DisplayObject;
import openfl.events.Event;

/**
 * 根 swf 帧率的平台胶水（非新架构）。
 *
 * Flash 语义：播放器实例的帧率由**根 swf 的文件头**决定，后续 load 进来的
 * swf（main3/Master2/素材库）各自头里的帧率全部失效。农场页根是预加载器
 * happyfarm3_v_149.swf（header.txt frameRate=24；main3_v_221.swf 同为 24，
 * Main.as:56 的 [SWF(frameRate="24")] 元数据也写 24——原版整链 24fps，没有
 * 分歧要裁决）。
 *
 * openfl 缺口：`<window fps="24">`（Project.xml）只写进构建期 attributes，
 * openfl 的 Window 构造不消费它，lime html5 的 framePeriod 恒 -1（不限帧、
 * rAF 节流）——html5 产物实际按浏览器 rAF 跑（60Hz）。帧驱动的动画（
 * ENTER_FRAME 缓动、MovieClip 逐帧）于是比原版快 2.5 倍：收获飘字
 * HarvestAnimation 的 easingY 上升在原版是 24 帧 ≈ 1 秒，本移植在浏览器里
 * 24 帧只有 0.4 秒——这不是翻译偏差而是播放器平台差异，属 shim 职责。
 *
 * lime html5 是有节流实现的：HTML5Window.set_frameRate 写
 * application.__backend.framePeriod = 1000/fps，HTML5Application 的 rAF 回
 * 调按 framePeriod 对齐节流。所以补丁只需要一句 stage.frameRate = 24。
 *
 * 注入点选择：Main 的第一个 ENTER_FRAME（同 Harness.markMainFirstFrame 的
 * 既有先例）。不能更早——构造器里 stage 尚为 null；不能等 FarmApplication
 * 启动链——帧驱动行为从第一帧就开始计时。第一帧本身已在旧速率下流逝，
 * 影响是一帧的 ENTER_FRAME 间隔，对累计动画语义无可见偏差。
 *
 * 为什么写成 shim 而不是改 Project.xml：fps 属性已经写了 24，是 openfl 不
 * 消费——工程文件没有可改之处；为什么不是 60（浏览器原生）：原版行为就是
 * 需求，24 是 legacy 事实，不是可调参数。
 */
class FrameRateGlue {
	/** 根 swf 头帧率（happyfarm3_v_149/main3_v_221 均 24，见类头）。 */
	public static inline var ROOT_SWF_FPS:Float = 24;

	/**
	 * 在 main 的第一个 ENTER_FRAME 把舞台帧率钉到根 swf 头值。重复调用幂等
	 * （监听 once 语义：第一个 ENTER_FRAME 后自摘除）。
	 */
	public static function applyAtFirstFrame(main:DisplayObject):Void {
		var once:Event->Void = null;
		once = function(param1:Event):Void {
			main.removeEventListener(Event.ENTER_FRAME, once);
			if (main.stage != null) {
				main.stage.frameRate = ROOT_SWF_FPS;
			}
		};
		main.addEventListener(Event.ENTER_FRAME, once);
	}
}
