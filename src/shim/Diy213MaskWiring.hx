package shim;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;

/**
 * diy/213.swf 文档类帧脚本的接线胶水（issue #459；为什么在 shim：装饰素材
 * 按整个根时间轴消费（BackgroundModel.buildDecor → RSLLoader → LocalSwfLoader
 * 根时间轴路径），原版 Flash 在装库时执行 swf 文档类的 addFrameScript，
 * openfl 的 swf 资产管线只渲染时间轴、不执行 ABC——行为复原没有别的发生
 * 点，属平台差异薄胶水而非新架构）。
 *
 * 字节码出处：diy/213.swf DoABC2 文档类 1_fla.MainTimeline 构造器
 * addFrameScript(0, frame1)；frame1 方法体（format.abc 直解 op 流，
 * DumpAbcMethod 同款链 retarget 实测，逐句对应）：
 *
 *   bg_mc.cacheAsBitmap = true;   (OGetLex(bg_mc) OTrue OSetProp(cacheAsBitmap))
 *   mask_mc.cacheAsBitmap = true; (OGetLex(mask_mc) OTrue OSetProp(cacheAsBitmap))
 *   bg_mc.mask = mask_mc;         (OGetLex(bg_mc) OGetLex(mask_mc) OSetProp(mask))
 *
 * 位图遮罩配对——缺这层复原，装饰 213（流水家园）的遮罩永不成立，遮罩外
 * 区域该剪不剪、整图裸露，画面偏离原版。bg_mc/mask_mc 是时间轴
 * PlaceObject 命名的具名子件（swf 帧数=1，单帧即终态），As3.childOf 取件；
 * cacheAsBitmap/mask 是 openfl DisplayObject 的声明存取器，typed 接收者
 * 直写（不触 Dynamic 裸写禁令）。
 *
 * 为什么走接线胶水而不进 FrameScriptCompensation 登记表：mask/
 * cacheAsBitmap 是 openfl 的声明存取器属性写，登记表原语通道（侧表/
 * childOf 文本/跳转/监听一族）没有适配形态，必须扩枚举原语——而
 * test/shim/PastureFrameScriptCompensationTest.hx 对 FrameScriptAction
 * 做穷尽式 switch（值位），扩枚举即编译红；test/ 对 implement 是
 * append-only 不可改。help.swf 先例（frame-scripts.md 例外二）同形：
 * 原语不够表达的行为走显式接线胶水。全族清查（tools/gen_decor_libs.py
 * audit_frame_scripts）729 件里仅本件有实义帧脚本（diy/45 的
 * 45_fla.sprite2_2 构造器五 op 空壳，无行为可补），一对一挂载足够。
 *
 * 时序：Flash 的文档类帧脚本在实例化后、首帧渲染前执行；调用点在
 * LocalSwfLoader.attachContent 的 Loader_onComplete 之前（与 help 的
 * HelpGuideWiring.attach 同位、同先于 openfl 完成路径的量测），语义
 * 等价且无中间帧可见。
 */
class Diy213MaskWiring {
	/** 对 diy_213 库根时间轴实例执行文档类 frame1 的等价体。子件缺失
	 *  留痕不抛（原版此处 NPE；资产结构由 dump 实测固定，缺失即 swf
	 *  换版，留痕供诊断）。 */
	public static function attach(content:MovieClip):Void {
		var bg:Dynamic = As3.childOf(content, "bg_mc");
		var mask:Dynamic = As3.childOf(content, "mask_mc");
		if (!Std.isOfType(bg, DisplayObject) || !Std.isOfType(mask, DisplayObject)) {
			trace("Diy213MaskWiring: 子件缺失 bg_mc/mask_mc（diy/213.swf 换版？）");
			return;
		}
		cast(bg, DisplayObject).cacheAsBitmap = true;
		cast(mask, DisplayObject).cacheAsBitmap = true;
		cast(bg, DisplayObject).mask = cast(mask, DisplayObject);
	}
}
