package;

import openfl.display.MovieClip;

// Grass —— GrassCutterTest 的食槽素材假面（issue #91 write-tests）。
// GrassCutter 按 "Grass" 名取素材（GrassCutter.as），MaterialLib 假域
// 注入按名字面解析——本类即以该名字面落 root 包。真实符号在牧场
// farmui 库，本类不进 src/（不造产品树）。
@:keep
class Grass extends MovieClip {
	public function new() {
		super();
	}
}
