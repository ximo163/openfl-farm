package;

import openfl.display.MovieClip;
import openfl.text.TextField;

// Animalnfo —— AnimalInfoTest 的素材假面（issue #91 write-tests）。
// AnimalInfo.addAnimalnfo 按 "Animalnfo" 名取素材（AnimalInfo.as:43——
// 原文素材名即缺 I 的 "Animalnfo" 照抄），MaterialLib 假域注入按名字面
// 解析（support.MaterialFakes 头注释）——本类即以该名字面落 root 包；
// 子件命名 info 让 data setter 的 htmlText 写入经 As3.childOf 具名
// 子件通道命中。真实符号在牧场 farmui 库，本类不进 src/（不造产品树）。
//
// growBar/bg 必须画填充块（ErrorTips 假面同款先例，test/ErrorTips.hx
// 「bg 需有可测宽高基线」）：openfl 的 width 按 graphics 内容推算——
// 空 MovieClip 写 width=69 后 scaleX=Infinity、读回恒 0（eval probe
// 实证），AnimalInfoTest 的 growBar 宽度断言（:170-178 的
// 138*(1-growTimeNext/档值)）对忠实翻译就永红。growBar 画 138 宽是
// 满宽基准（原文档值 0 → width=138 即恒满宽），bg 画 100×20 同
// ErrorTips 基线。
@:keep
class Animalnfo extends MovieClip {
	public function new() {
		super();
		var info = new TextField();
		info.name = "info";
		addChild(info);
		var growBar = new MovieClip();
		growBar.name = "growBar";
		// 138 宽满宽基线填充块——见类头注
		growBar.graphics.beginFill(0x00FF00);
		growBar.graphics.drawRect(0, 0, 138, 10);
		growBar.graphics.endFill();
		addChild(growBar);
		// bg 子件供 data setter 的 bg.width/.height 写入面（AnimalInfo.as:166-167）
		var bg = new MovieClip();
		bg.name = "bg";
		bg.graphics.beginFill(0xCCCCCC);
		bg.graphics.drawRect(0, 0, 100, 20);
		bg.graphics.endFill();
		addChild(bg);
	}
}
