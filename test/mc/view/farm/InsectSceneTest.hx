package mc.view.farm;

import mc.model.MData;
import mc.view.farm.InsectScene;
import openfl.display.DisplayObject;
import openfl.geom.Matrix;
import openfl.geom.Point;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.InsectScene 纯逻辑（issue #92 write-tests visit-5）：
 * killInsect 的 addExp 文本写入链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/InsectScene.as
 * —— killInsect :288-295（HelpAdd 素材落位后
 *   `_loc2_.num.text = this.farmData.insectExp["addExp"]`——AS3 的
 *   TextField.text setter 隐式 String() 强转：裸数字按十进制串落
 *   文本位）；
 * —— 应答对象出处：legacy/deploy/QFarmFlash/source/core/source/mc/mod/
 *   cgi_help_pasture.php:68（`{"addExp":N,"cId":1,"num":N,"pos":N}`——
 *   addExp 是裸 JSON 数值）；原版客户端经 as3corelib JSON.decode
 *   （McAPI.as:123）落 Number、FarmCommand.as:913
 *   `this.farmData.insectExp = param1` 原样落库——insectExp.addExp
 *   恒为裸数值，原版经隐式强转显示 "N"；
 * —— 正确译法：AS3 的 TextField.text setter 隐式 String() 强转在
 *   Haxe/openfl 无对应（openfl 的 set_text 不做隐式转换），写入侧须
 *   显式 Std.string(...) 包裹（仓内先例：
 *   module/task/welcome/TaskOverWindow.hx、ProfileHead.hx:191、
 *   ResearchAnimalWin.hx:266）。
 *   test_killInsect_numeric_addExp_text_is_stringified 钉生产形态
 *   （数值 addExp）落文本 "5"；test_killInsect_string_addExp_text_
 *   passthrough 钉串形直落的写入通道与素材落位。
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

	// killInsect 串形 addExp 写入透传（:291——AS3 里 .text = "5" 直落，
	// Haxe 同；本用例覆盖写入通道 + HelpAdd 落位。串形在生产不出现——
	// addExp 恒为数值（cgi_help_pasture.php:68 + McAPI.as:123
	// JSON.decode 落 Number），生产形态面在下一用例）
	public function test_killInsect_string_addExp_text_passthrough() {
		var scene = makeScene();
		scene.farmData._insectExp = {addExp: "5", cId: 1, num: 3, pos: 2};
		scene.killInsect(null);
		Assert.equals("5", HelpAdd.lastNum.text);
		// HelpAdd 落位（:293-294——x/y 取 _helpPos）
		Assert.floatEquals(100, HelpAdd.lastNum.parent.x);
		Assert.floatEquals(50, HelpAdd.lastNum.parent.y);
	}

	// killInsect 数值 addExp 文本化（生产形态——cgi_help_pasture.php:68
	// 回包裸 JSON 数值，经 as3corelib JSON.decode 落 Number、
	// FarmCommand.as:913 原样落库）。原版 :291 经 TextField.text setter
	// 隐式 String() 强转落文本 "5"；翻译侧的等价译法是写入侧显式
	// Std.string 包裹（先例 module/task/welcome/TaskOverWindow.hx、
	// ProfileHead.hx:191、ResearchAnimalWin.hx:266——裸 Dynamic 直写
	// openfl set_text 不做隐式转换是错误译法，cpp/静态目标同为炸点）
	public function test_killInsect_numeric_addExp_text_is_stringified() {
		var scene = makeScene();
		scene.farmData._insectExp = {addExp: 5, cId: 1, num: 3, pos: 2};
		scene.killInsect(null);
		Assert.equals("5", HelpAdd.lastNum.text);
	}
}
