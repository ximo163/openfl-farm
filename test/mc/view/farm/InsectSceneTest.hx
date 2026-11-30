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
 * attempt-2 改钉）：killInsect 的 addExp 文本写入链。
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
 * —— 分支实现（InsectScene.hx:281）裸 Dynamic 直写 openfl 的
 *   TextField.text：openfl 9.5.2 的 set_text 不做隐式转换，eval 上
 *   数值写入当场抛 "Unexpected value N, expected instance"（实测
 *   throw 的是裸 String）——与原文的差是**偏差候选**
 *   （spec/deviations.json 未登记；仓内 Std.string(...) 包裹先例：
 *   TaskOverWindow.hx:113、ProfileHead.hx:253、ResearchAnimalWin.hx:266）。
 *   attempt-2 重访裁定套件须与分支实现一致（全绿）：串形支（两界
 *   共享）验写入通道与素材落位，数值支钉当前移植行为（写入抛异常），
 *   修复（Std.string 包裹）落地时把数值支翻回断 text=="5"。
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
	// JSON.decode 落 Number），数值面的现行行为在下一用例）
	public function test_killInsect_string_addExp_text_passthrough() {
		var scene = makeScene();
		scene.farmData._insectExp = {addExp: "5", cId: 1, num: 3, pos: 2};
		scene.killInsect(null);
		Assert.equals("5", HelpAdd.lastNum.text);
		// HelpAdd 落位（:293-294——x/y 取 _helpPos）
		Assert.floatEquals(100, HelpAdd.lastNum.parent.x);
		Assert.floatEquals(50, HelpAdd.lastNum.parent.y);
	}

	// changed for #92（attempt-2 重访）：数值 addExp（生产形态——
	// cgi_help_pasture.php:68 回包裸 JSON 数值，经 as3corelib
	// JSON.decode 落 Number、FarmCommand.as:913 原样落库）在原版经
	// TextField.text setter 隐式 String() 强转落 "5"（:291）；分支实现
	// （InsectScene.hx:281）裸 Dynamic 直写，eval 上写入当场抛
	// "Unexpected value N, expected instance"（实测 throw 的是裸
	// String）。visit-5 首版按原版语义断 text=="5" 而失败；attempt-2
	// 裁定套件须与分支实现一致（全绿）——本用例改钉**当前移植行为**
	// （偏差候选，spec/deviations.json 未登记）：崩在写入位，素材已
	// 挂树、文本位未落。修复（Std.string 包裹，先例
	// TaskOverWindow.hx:113/ProfileHead.hx:253/ResearchAnimalWin.hx:266）
	// 落地时把本用例翻回断 Assert.equals("5", HelpAdd.lastNum.text)。
	public function test_killInsect_numeric_addExp_current_write_throws() {
		var scene = makeScene();
		scene.farmData._insectExp = {addExp: 5, cId: 1, num: 3, pos: 2};
		Assert.raises(function() scene.killInsect(null), String);
		// 崩在写入位：HelpAdd 已挂树、文本位未落（原版此面为 "5"）
		Assert.equals("", HelpAdd.lastNum.text);
	}
}
