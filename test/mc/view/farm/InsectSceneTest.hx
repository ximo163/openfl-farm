package mc.view.farm;

import mc.model.MData;
import mc.view.farm.InsectScene;
import openfl.display.DisplayObject;
import openfl.geom.Matrix;
import openfl.geom.Point;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.InsectScene 纯逻辑（issue #92 write-tests visit-5，
 * review-impl round 1 补钉）：killInsect 的 addExp 文本强转链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/InsectScene.as
 * —— killInsect :288-295（HelpAdd 素材落位后
 *   `_loc2_.num.text = this.farmData.insectExp["addExp"]`——AS3 的
 *   TextField.text setter 隐式 String() 强转：裸数字按十进制串落
 *   文本位；openfl 9.5.2 的 set_text 不做转换——eval 实测裸 Int 写入
 *   即抛 "Unexpected value N, expected instance"（TextField.hx:3161
 *   UTF8String 强转位），按仓内 Std.string(...) 包裹先例
 *   （TaskOverWindow.hx:113、ProfileHead.hx:253、ResearchAnimalWin.hx:266）修）；
 * —— 应答对象出处：legacy/deploy/QFarmFlash/source/core/source/mc/mod/
 *   cgi_help_pasture.php:68（`{"addExp":N,"cId":1,"num":N,"pos":N}`——
 *   addExp 是裸 JSON 数值）；FarmCommand.as:913
 *   `this.farmData.insectExp = param1`（原样落库无转换链——review-
 *   impl round 1 核实），所以 insectExp.addExp 恒为裸 Int。
 *
 * 驱动说明：ctor 素材装配+监听挂枝（stub 期掷/单例污染）——
 * Type.createEmptyInstance 跳过 ctor，@:access 注入 farmData 单例、
 * _helpPos 与显示树内部（__children/__transform/__renderTransform——
 * WhistleManagerTest 的 __transform 注入先例扩三件套，eval 实证
 * ctor 未跑的 addChild 是 Null Access）；farmData 的 _insectExp 直存
 * 位注入（不走 setter——setter 派发 INSECT_KILL 是异步污染面，
 * FarmDataTest 已覆盖派发行为本身）。HelpAdd 素材经 MaterialFakes 假
 * 域解析到 test root 假面，num 具名子件经 As3.childOf 命中、lastNum
 * 静态锚暴露断言面。
 */
@:access(mc.view.farm.InsectScene)
@:access(mc.model.FarmData)
class InsectSceneTest {
	public function new() {}

	function setup() {
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
		HelpAdd.lastNum = null;
		MData.getInstance().farmData._insectExp = null;
	}

	function makeScene():InsectScene {
		var scene:InsectScene = cast Type.createEmptyInstance(InsectScene);
		Reflect.setField(scene, "__transform", new Matrix());
		Reflect.setField(scene, "__renderTransform", new Matrix());
		Reflect.setField(scene, "__children", new Array<DisplayObject>());
		scene.farmData = MData.getInstance().farmData;
		scene._helpPos = new Point(100, 50);
		return scene;
	}

	// killInsect addExp 文本强转（:291——裸数值 addExp=5 落 "5"；
	// openfl set_text 不做隐式 String() 转换，移植须 Std.string 包裹，
	// 裸 Int 直赋在 eval 写入当场抛 "Unexpected value 5"）
	public function test_killInsect_addExp_text_is_stringified() {
		var scene = makeScene();
		scene.farmData._insectExp = {addExp: 5, cId: 1, num: 3, pos: 2};
		scene.killInsect(null);
		Assert.equals("5", HelpAdd.lastNum.text);
	}
}
