package;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;

// ErrorTips —— 店铺错误提示条素材假面（issue #89 write-tests）。
// mc.view.main.window.shop.ErrorText ctor 取 getMaterial("ErrorTips") 后按
// 时间轴具名子件读 errorTxt/bg（ErrorText.as:20-27 经 shim.As3.childOf
// ——childOf 先 Reflect.field 再 getChildByName 兜底，见 shim/As3.hx:86），
// text setter 按 errorTxt 文本宽高撑 bg（:56-75）。MaterialLib 假域注入按
// 名字面解析（support.MaterialFakes 头注释）——本类即以 "ErrorTips" 字面落
// root 包。子件布序：bg 在第 0 位（ctor param1=false/showBackGround setter
// 隐显的就是第 0 子件——ErrorText.as:30-37/:41-54），errorTxt 在第 1 位。
// 真实符号在牧场 farmui 库（#pasture 资产片），本类不进 src/（不造产品树）。
@:keep
class ErrorTips extends MovieClip {
	public function new() {
		super();
		var bg = new Sprite();
		bg.name = "bg";
		// bg 需有可测宽高基线（text setter 覆写前 visible/几何断言用）：
		// 画一块 100x20 的填充——openfl 的 width/height 按 graphics 内容推算
		bg.graphics.beginFill(0xFFFFFF);
		bg.graphics.drawRect(0, 0, 100, 20);
		bg.graphics.endFill();
		addChild(bg);
		var errorTxt = new TextField();
		errorTxt.name = "errorTxt";
		addChild(errorTxt);
	}
}
