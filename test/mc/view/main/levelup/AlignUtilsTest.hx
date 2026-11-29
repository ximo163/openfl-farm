package mc.view.main.levelup;

import mc.view.main.levelup.AlignUtils;
import openfl.display.Sprite;
import utest.Assert;

/**
 * mc.view.main.levelup.AlignUtils 纯逻辑（issue #90 write-tests，对
 * stub 失败）：升级弹窗排版工具的对齐与缩放公式——int 截断是核心钉点。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/AlignUtils.as
 * —— align_BOTTOM_CENTER :15-18（x=int((w1-w2)*0.5)、y=int(h1-h2)——
 * int() 截断在乘除后：容器 101x50、件 30x20 → x=int(35.5)=35、
 * y=int(30)=30）。
 * —— align_TOP_CENTER :21-23（只写 x——y 不动）。
 * —— align_CENTER :47-50（x/y 双 int 半差：101x50、30x20 → x=35、
 * y=int(15)=15）。
 * —— getPositionX_Line :26-28（param2*param1 直乘——索引乘间距：
 * (2,76) → 152）。
 * —— scale_TO_Height_D :31-38（**只在 height>param2 时**缩放：
 * ratio=param2/height、width*=ratio、height=param2——height 200 目标
 * 120 → ratio 0.6、width 100→60、height=120；height 100 目标 120 不动）。
 * —— scale_TO_WIDTH_D :41-48（对称：width>param2 时 height*=ratio、
 * width=param2）。
 *
 * 驱动说明：纯静态函数 + Sprite 裸实例——eval width/height 是裸写位
 * （空 Sprite 无内容——直接写 width/height 字段模拟尺寸：DisplayObject
 * 的 width/height 在 openfl eval 对空件可写可读——若写后读不回（空件
 * 尺寸恒 0），改走带尺寸的子件填充：probe 先行——write-tests 假定
 * 可写，失败时改填充面）。
 */
class AlignUtilsTest {
	public function new() {}

	function sized(w:Float, h:Float):Sprite {
		var s = new Sprite();
		// 用 graphics 画出实体让 width/height 有真实尺寸——eval 空 Sprite
		// 写 width 无 backing（显示对象尺寸来自内容包围盒）
		s.graphics.beginFill(0);
		s.graphics.drawRect(0, 0, w, h);
		s.graphics.endFill();
		return s;
	}

	// align_BOTTOM_CENTER 截断（:16-17）：(101-30)*0.5=35.5 → int→35；
	// y=50-20=30
	public function test_bottom_center_truncates_x() {
		var box = sized(101, 50);
		var item = sized(30, 20);
		AlignUtils.align_BOTTOM_CENTER(box, item);
		Assert.equals(35, item.x);
		Assert.equals(30, item.y);
	}

	// align_BOTTOM_CENTER 整除不截（:16-17）：(100-30)*0.5=35 整数直通
	public function test_bottom_center_even_no_truncation() {
		var box = sized(100, 50);
		var item = sized(30, 20);
		AlignUtils.align_BOTTOM_CENTER(box, item);
		Assert.equals(35, item.x);
		Assert.equals(30, item.y);
	}

	// align_TOP_CENTER 只写 x（:22——y 不动）：item.y 初值 7 保持
	public function test_top_center_leaves_y() {
		var box = sized(101, 50);
		var item = sized(30, 20);
		item.y = 7;
		AlignUtils.align_TOP_CENTER(box, item);
		Assert.equals(35, item.x);
		Assert.equals(7, item.y);
	}

	// align_CENTER 双截断（:48-49）：x=int(35.5)=35、y=int((50-20)*0.5)
	// =int(15)=15
	public function test_center_truncates_both() {
		var box = sized(101, 50);
		var item = sized(30, 20);
		AlignUtils.align_CENTER(box, item);
		Assert.equals(35, item.x);
		Assert.equals(15, item.y);
	}

	// getPositionX_Line 直乘（:27）：(2,76) → 152——索引 2 乘行距 76
	public function test_position_x_line_multiplies() {
		Assert.equals(152, AlignUtils.getPositionX_Line(2, 76));
		Assert.equals(0, AlignUtils.getPositionX_Line(0, 76));
	}

	// scale_TO_Height_D 超高缩放（:33-36）：height 200 目标 120 →
	// ratio 0.6、width 100→60、height=120
	public function test_scale_to_height_shrinks_when_exceeding() {
		var item = sized(100, 200);
		AlignUtils.scale_TO_Height_D(item, 120);
		Assert.floatEquals(60, item.width);
		Assert.floatEquals(120, item.height);
	}

	// scale_TO_Height_D 不超不动（:33 `>` 判式）：height 100 目标 120 →
	// 尺寸原样
	public function test_scale_to_height_noop_when_under() {
		var item = sized(100, 100);
		AlignUtils.scale_TO_Height_D(item, 120);
		Assert.floatEquals(100, item.width);
		Assert.floatEquals(100, item.height);
	}

	// scale_TO_WIDTH_D 超宽缩放（:43-46）：width 200 目标 120 → ratio
	// 0.6、height 100→60、width=120
	public function test_scale_to_width_shrinks_when_exceeding() {
		var item = sized(200, 100);
		AlignUtils.scale_TO_WIDTH_D(item, 120);
		Assert.floatEquals(120, item.width);
		Assert.floatEquals(60, item.height);
	}

	// scale_TO_WIDTH_D 不超不动（:43）：width 100 目标 120 → 原样
	public function test_scale_to_width_noop_when_under() {
		var item = sized(100, 100);
		AlignUtils.scale_TO_WIDTH_D(item, 120);
		Assert.floatEquals(100, item.width);
		Assert.floatEquals(100, item.height);
	}
}
