package;

import openfl.display.MovieClip;
import openfl.text.TextField;

// HelpAdd —— InsectSceneTest 的素材假面（issue #92 write-tests visit-5）。
// InsectScene.killInsect 按 "HelpAdd" 名取素材（InsectScene.as:288-291），
// MaterialLib 假域注入按名字面解析（support.MaterialFakes 头注释）——
// 本类即以该名字面落 root 包；子件命名 num 让 killInsect 的
// `num.text` 写经 As3.childOf 具名子件通道命中（childOf 先 Reflect 后
// getChildByName，As3.hx——eval 的 MovieClip 动态反射拿不到子件须走
// getChildByName 面；ProductInfo 假面同款先例）。lastNum 静态锚暴露
// 新实例的 num TextField 供断言（用例结束测试侧自行清位）。真实符号在
// 牧场 farmui 库（#pasture 资产片），本类不进 src/（不造产品树）。
@:keep
class HelpAdd extends MovieClip {
	public static var lastNum:TextField;

	public function new() {
		super();
		var num = new TextField();
		num.name = "num";
		addChild(num);
		lastNum = num;
	}
}
