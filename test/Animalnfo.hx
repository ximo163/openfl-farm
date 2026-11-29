package;

import openfl.display.MovieClip;
import openfl.text.TextField;

// Animalnfo —— AnimalInfoTest 的素材假面（issue #91 write-tests）。
// AnimalInfo.addAnimalnfo 按 "Animalnfo" 名取素材（AnimalInfo.as:43——
// 原文素材名即缺 I 的 "Animalnfo" 照抄），MaterialLib 假域注入按名字面
// 解析（support.MaterialFakes 头注释）——本类即以该名字面落 root 包；
// 子件命名 info 让 data setter 的 htmlText 写入经 As3.childOf 具名
// 子件通道命中。真实符号在牧场 farmui 库，本类不进 src/（不造产品树）。
@:keep
class Animalnfo extends MovieClip {
	public function new() {
		super();
		var info = new TextField();
		info.name = "info";
		addChild(info);
		var growBar = new MovieClip();
		growBar.name = "growBar";
		addChild(growBar);
		// bg 子件供 data setter 的 bg.width/.height 写入面（AnimalInfo.as:166-167）
		var bg = new MovieClip();
		bg.name = "bg";
		addChild(bg);
	}
}
