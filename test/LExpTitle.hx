package;

import openfl.display.MovieClip;

// LExpTitle —— LevelAndExperienceTest 的素材假面（issue #90 write-tests）。
// LevelAndExperience ctor 的 titleIMG=getClass("LExpTitle")
// （LevelAndExperience.as:16）——getClass 走同一 ApplicationDomain
// resolveClass 通道（MaterialFakes 头注释）。真实符号在牧场 task 素材
// 库，本类不进 src/。titleIMG 在位测试无直接断言（titleIMG 是
// BaseWindow 显示装配面），但 ctor 逐字执行链上有此句——假面在域防
// null 路径分歧。空 MovieClip。
@:keep
class LExpTitle extends MovieClip {
	public function new() {
		super();
	}
}
