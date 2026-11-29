package;

import openfl.display.MovieClip;

// HouseIcon1 —— SeedItemRenderTest 的素材假面（issue #90 write-tests）。
// SeedItemRender.setData 按 GetCropID.getHouse(cId)=="窝" 取素材
// "HouseIcon1"（SeedItemRender.as:36-40），MaterialLib 假域注入按名字面
// 解析（support.MaterialFakes 头注释——ApplicationDomain resolveClass
// 通道）。真实符号在牧场 Update 库（升级弹窗素材），本类不进 src/
// （不造产品树）。空 MovieClip：测试只断言分流类型与 x=53/y=48 写位，
// 不涉时间轴。
@:keep
class HouseIcon1 extends MovieClip {
	public function new() {
		super();
	}
}
