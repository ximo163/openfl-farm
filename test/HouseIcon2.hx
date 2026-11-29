package;

import openfl.display.MovieClip;

// HouseIcon2 —— SeedItemRenderTest 的素材假面（issue #90 write-tests）。
// SeedItemRender.setData 的 else 缺省支（getHouse!="窝"——棚或空串皆入）
// 取素材 "HouseIcon2"（SeedItemRender.as:40-42），MaterialLib 假域注入
// 按名字面解析（support.MaterialFakes 头注释）。真实符号在牧场 Update
// 库，本类不进 src/（不造产品树）。空 MovieClip：测试只断言分流类型，
// 不涉时间轴。
@:keep
class HouseIcon2 extends MovieClip {
	public function new() {
		super();
	}
}
