package mc.view.main.head;

import openfl.display.MovieClip;
import openfl.text.TextField;
import utest.Assert;

/**
 * mc.view.main.head.AddMoneyFloating 纯逻辑（issue #93 write-tests，
 * 对 stub 失败）：加钱飘字 data setter 的正负号前缀分支。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/AddMoneyFloating.as
 * —— set data :40-50（`int(param1) >= 0` → 写 "+"+param1 带前缀，
 *   否则 param1 原样——**符号判定看 int() 截断后的值不是原数值**：
 *   "0" → int 0 >= 0 → "+0"（零带正号是钉点）；"300"/"12.9" 正串
 *   带 "+"；"-50" → int -50 < 0 → 原样 "-50"；**"-0.5" → int 截断
 *   0 >= 0 → "+-0.5"**（负小数的符号位被截断吃掉，原文 quirks）；
 *   int("abc") AS3 落 0 同走 "+" 支——非数字输入不进测试面）；
 * —— get data :35-38（直读具名子件链 addValueBox.addValue 的
 *   text——写读同通道往返恒等）。
 *
 * 不进测试的面：start 的 preTime 幂等闸与 gotoAndPlay(2)（
 * ENTER_FRAME 帧驱动与素材播放头——CI 时间轴对拍承接）、
 * onEnterFrame 的 5 秒自关（真实钟值×帧驱动）；ctor 素材链取件与
 * addValue.width=100 直通赋值（无公式钉点）。
 *
 * 驱动说明：ctor 走 "AddAnimation" 素材链（stub 期空 ctor）——测试
 * 经 createEmptyInstance 跳过 ctor，@:access 注入 addAddAnimation
 * 为手工搭建的具名子件两层链（MovieClip "addValueBox" → TextField
 * "addValue"——shim.As3.childOf 先 Reflect.field 后 getChildByName
 * 补全，具名子件链可解；probe 实证 eval 无头可构）。断言经
 * **强类型 TextField 读 text**——set data 写侧按 CLAUDE.md 禁裸写
 * 规则须走强类型通道（eval 的 Dynamic 裸写落影子字段、强类型读
 * 不见——lessons #8 条），写读回路对裸写实现恒红。
 */
@:access(mc.view.main.head.AddMoneyFloating)
class AddMoneyFloatingTest {
	public function new() {}

	/** 空实例 + 手工具名子件链注入；返回飘字件与链尾 TextField。 */
	function makeFloating():{amf:AddMoneyFloating, addValue:TextField} {
		var amf:AddMoneyFloating = cast Type.createEmptyInstance(AddMoneyFloating);
		var mc = new MovieClip();
		var box = new MovieClip();
		box.name = "addValueBox";
		var tf = new TextField();
		tf.name = "addValue";
		box.addChild(tf);
		mc.addChild(box);
		amf.addAddAnimation = mc;
		return {amf: amf, addValue: tf};
	}

	// 正数前缀（:42-45——"300" → "+300"；写读往返 getter 同值）
	public function test_data_positive_prefixes_plus() {
		var m = makeFloating();
		m.amf.data = "300";
		Assert.equals("+300", m.addValue.text);
		Assert.equals("+300", m.amf.data);
	}

	// 零带正号（:42——int("0")==0 >= 0 进 "+" 支："0" → "+0"——零不是
	// 免前缀特例，边界钉点）
	public function test_data_zero_prefixes_plus() {
		var m = makeFloating();
		m.amf.data = "0";
		Assert.equals("+0", m.addValue.text);
	}

	// 负数原样（:46-49——"-50" → int -50 < 0 → 无前缀直通）
	public function test_data_negative_passes_verbatim() {
		var m = makeFloating();
		m.amf.data = "-50";
		Assert.equals("-50", m.addValue.text);
	}

	// 正小数前缀（:42——int("12.9")==12 >= 0 → "+12.9"——写入是原串
	// 不是截断值）
	public function test_data_positive_fraction_prefixes_plus() {
		var m = makeFloating();
		m.amf.data = "12.9";
		Assert.equals("+12.9", m.addValue.text);
	}

	// 负小数符号被截断吃掉（:42——int("-0.5")==0 >= 0 → "+" 支、写入
	// 却是原串：落 "+-0.5"——符号判定与写入值分离的原文 quirks 钉点）
	public function test_data_negative_fraction_signs_by_truncated_int() {
		var m = makeFloating();
		m.amf.data = "-0.5";
		Assert.equals("+-0.5", m.addValue.text);
	}
}
