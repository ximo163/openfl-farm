package shim;

import openfl.errors.Error;

// 同名素材分流（issue #515）：农场（main3 加载链）和牧场（mcloader →
// Master2 加载链）是两套独立 swf，各自带一份同名符号（78 个名字两边都有
// 导出）。移植后一个 Haxe 类只能在一处 bind 一个库，现状全部绑了农场的
// 库——牧场侧就取到农场的皮肤（例：WindowBg 现绑 farmui_full_v_40，牧场
// 原版取的是 farmui1_v_42 里的另一份）。
//
// 原版不存在这层——原版两边是两个独立 swf 进程，Loader 装载谁就注册谁的
// 符号类；移植版符号类是编译期单份，所以需要按「我现在哪一侧」把 bind
// 漏斗（SymbolClass.bind/bindButton/bindBitmap → bindAny）里的 libraryId
// 换成该侧自己的那份。表内容 = issue #515 普查的「农场份 ≠ 牧场份」名字
// → 各自的牧场持有库（mcloader moduleList first-wins）；内容相同的名字
// 两边都不动（农场零变化），表外名字恒等。
//
// 测试钉行为：test/shim/SkinRouteTest.hx（普查分流表一致性、默认农场零变
// 化、切牧场/切回、Master2.setDefaultSkin 九名字覆盖）。本文件是 write-tests
// 阶段的最小 stub（#515 implement 前只保证签名与常量可用）。
class SkinRoute {
	public static inline var SIDE_FARM:String = "farm";
	public static inline var SIDE_PASTURE:String = "pasture";

	/**
	 * 当前侧的皮肤库分流：返回 libraryId 实际应取用的库 id。
	 * 农场侧（默认）与所有未入分流表的名字恒等返回 libraryId。
	 */
	public static function route(libraryId:String, symbolName:String):String {
		throw new Error("not implemented");
	}

	/**
	 * 切换当前侧（SIDE_FARM / SIDE_PASTURE）。由牧场入口的切换单元调用
	 * （issue #516/#517 范围），本类不自行切换。
	 */
	public static function setSide(side:String):Void {
		throw new Error("not implemented");
	}

	/** 当前侧（进程默认 = SIDE_FARM，无显式切换不改变）。 */
	public static function getSide():String {
		throw new Error("not implemented");
	}
}
