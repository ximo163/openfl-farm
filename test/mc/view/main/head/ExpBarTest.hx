package mc.view.main.head;

import openfl.display.Sprite;
import utest.Assert;

/**
 * mc.view.main.head.ExpBar 纯逻辑（issue #93 write-tests，对 stub
 * 失败）：经验条 setPC 的宽度公式与黄条优先支。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/ExpBar.as
 * —— setPC :52-62（`if(yellowBar != null)` 黄条优先——写
 *   yellowBar.width；`else if(blueBar != null)` 写 blueBar.width；
 *   宽度公式两侧同形 `112 * (percent * 0.01)`——percent 是 int 百分数，
 *   50 → 56、100 → 112、0 → 0、33 → 36.96（percent*0.01 是浮点乘、
 *   不取整））；percent setter :46-50（存 _percent 后调 setPC——
 *   setPC 内 `this.percent` 经 getter 回读 :54/:58）。
 *
 * 不进测试的面：addBar 的素材装配链（ExpBlueBg/ExpBlue 取件与恒真
 * 死分支 `if(true || color == BLUE)` 的黄支不可达 quirks——素材域
 * 与 TextFormat 落位，CI 承接）；exp/nextExp setter 的 expText 直通
 * 文本（`nextExp + " / " + exp` 无公式钉点）。
 *
 * 驱动说明：ctor 的 color setter 链走 addBar 素材装配（stub 期空
 * ctor）——测试经 Type.createEmptyInstance 跳过 ctor，@:access 注入
 * blueBar/yellowBar 为**画了矩形内容**的 Sprite（openfl 空 Sprite
 * width 恒 0、写 width 落 scaleX infinity 不可测——probe 实证；有
 * 内容时 width setter 换算 scaleX、读回即所赋宽度）。绘制尺寸任意
 * （公式断言的是**被赋的宽**不是素材原宽）。percent 经公开 setter
 * 驱动——setter 存值 + setPC 一站覆盖。
 */
@:access(mc.view.main.head.ExpBar)
class ExpBarTest {
	public function new() {}

	/** 画内容的条（宽度公式读回依赖非空内容，见类头驱动说明）。 */
	function makeBar():Sprite {
		var s = new Sprite();
		s.graphics.beginFill(0xff0000);
		s.graphics.drawRect(0, 0, 224, 10);
		s.graphics.endFill();
		return s;
	}

	function makeExpBar():ExpBar {
		var bar:ExpBar = cast Type.createEmptyInstance(ExpBar);
		bar.blueBar = makeBar();
		bar.yellowBar = null;
		return bar;
	}

	// 宽度公式（:54-58——percent 50：112*(50*0.01)=56 写入 blueBar.width；
	// 读回经强类型 Sprite.width——openfl 真属性）
	public function test_percent_writes_blue_bar_width_formula() {
		var bar = makeExpBar();
		bar.percent = 50;
		Assert.floatEquals(56, bar.blueBar.width);
		// setter 存值面（:47——percent getter 回读）
		Assert.equals(50, bar.percent);
	}

	// 满分与零边界（:54——100 → 112 满宽；0 → 0 零宽——零宽不是缺省
	// 不落笔：公式直通 112*0=0）
	public function test_percent_full_and_zero_width() {
		var bar = makeExpBar();
		bar.percent = 100;
		Assert.floatEquals(112, bar.blueBar.width);

		var bar2 = makeExpBar();
		bar2.percent = 0;
		Assert.floatEquals(0, bar2.blueBar.width);
	}

	// 非整百分浮点宽（:54——33*0.01 浮点乘不取整：112*0.33=36.96；
	// 若误译成 int 截断宽度会落整值，此用例分流）
	public function test_percent_fractional_width_not_truncated() {
		var bar = makeExpBar();
		bar.percent = 33;
		Assert.floatEquals(36.96, bar.blueBar.width, 0.001);
	}

	// 黄条优先支（:53-60——yellowBar 非 null 时写黄不写蓝：if/else if
	// 互斥——蓝条保持注入时原宽不动）
	public function test_setpc_yellow_takes_priority_over_blue() {
		var bar = makeExpBar();
		bar.yellowBar = makeBar();
		bar.yellowBar.width = 10;
		bar.blueBar.width = 20;
		bar.percent = 25;
		Assert.floatEquals(28, bar.yellowBar.width);
		Assert.floatEquals(20, bar.blueBar.width);
	}
}
