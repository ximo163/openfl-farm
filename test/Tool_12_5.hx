package;

import openfl.display.MovieClip;
import openfl.display.Sprite;

// Tool_12_5 —— PackItemTest 的素材假面（issue #92 write-tests）。PackItem
// data setter 的 type "12" 支按 "Tool_12_"+id 取剪辑、type "2"||("7"&&id==34)
// 支按 "Tool_2_"+id 取剪辑（PackItem.as:139-152），MaterialLib 假域注入按
// 名字面解析（support.MaterialFakes 头注释）——本类即以字面名落 root 包。
// 子件命名 t12c5 让测试能区分 cId 优先与 tId 兜底支。真实符号在牧场
// farmui 库（#pasture 资产片），本类不进 src/（不造产品树）。
@:keep
class Tool_12_5 extends MovieClip {
	public function new() {
		super();
		var child = new Sprite();
		child.name = "t12c5";
		addChild(child);
	}
}
