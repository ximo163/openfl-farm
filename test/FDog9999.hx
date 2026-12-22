package;

import openfl.display.MovieClip;

// FDog9999 —— DogRenderTest 的素材假面（issue #301 write-tests）。
// DogRender.init 按 "FDog" + this._id 拼名经 RSLManager.getMaterial 反射构造
// 矢量狗（DogRender.as:62 = src/module/mainScene/npc/widgets/DogRender.hx:62），
// openfl 的 ApplicationDomain.hasDefinition/getDefinition 就是
// Type.resolveClass（只看编译期类表，MaterialFakes 头注同机制）——本类以
// {param1:9999} 推导出的名字面落 root 包：Type.resolveClass("FDog9999")
// 命中它，即「素材在」的等价物（shim 符号类编译期注册 = 移植版的「素材在」，
// 真 shim FDog1…FDog100 归 implement 在 src/ 生成，本类不进 src/ 不造产品树）。
// 空 MovieClip：测试只断言装配路径（vectorCartoon 落位/入树/mouse 双闭），
// 不涉时间轴。CursorTool_1_101 同款先例。
@:keep
class FDog9999 extends MovieClip {
	public function new() {
		super();
	}
}
