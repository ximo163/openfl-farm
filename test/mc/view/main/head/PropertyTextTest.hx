package mc.view.main.head;

import utest.Assert;

/**
 * mc.view.main.head.PropertyText 纯逻辑（issue #93 write-tests）：
 * 金币/元宝数值条 goldValue 的负数钳 0 与写读回路。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/head/PropertyText.as
 * —— set goldValue :45-51（**`param1 < 0` 钳 0** :47-49 先行，然后
 *   `_goldText.text = param1.toString()`——钳的是写入值不是显示尾
 *   处理；0 不触发钳位——严格小于）；
 * —— get goldValue :40-43（`Number(_goldText.text)` 回读）。
 *
 * 充真身状态说明（**本测试对现行实现即转绿**，非 stub 失败面）：
 * PropertyText 已被 issue #90 越权报备充真身（src 类头注释——#90
 * 三个仓库瓦件测试经 goldValue 断总价公式，stub 炸弹使那些用例结构
 * 性不可过，故提前按原文逐字充真身并登记「顶栏后续片以此为基础线
 * 无需重翻」）。本测试是该已充真身公式的验收钉点补齐（review-tests
 * round 3 驳回点：负数钳位与 NumAnimation 收敛是同型数值公式，不能
 * 以「直通赋值」名义排除），同时把钳位行为钉死防后续回归。
 *
 * 驱动说明：ctor 装 MoneyIcon 素材链——测试经 createEmptyInstance
 * 跳过 ctor，实现侧 eval 真空降级闸（ensureGoldText 惰性补建
 * TextField，src 类头 PORT-NOTE）让写读公式面可断。
 */
class PropertyTextTest {
	public function new() {}

	function makePT():PropertyText {
		return cast Type.createEmptyInstance(PropertyText);
	}

	// 负数钳 0（:47-49——写入 -50 落 text "0"，getter 回读 0——钳位在
	// 写入侧一次生效）
	public function test_goldValue_negative_clamps_to_zero() {
		var pt = makePT();
		pt.goldValue = -50;
		Assert.equals(0, pt.goldValue);
	}

	// 零不触发钳位、直通（:47 严格小于——0 写读往返恒等）
	public function test_goldValue_zero_passes_through() {
		var pt = makePT();
		pt.goldValue = 0;
		Assert.equals(0, pt.goldValue);
	}

	// 正值写读往返（:50/:42——Number(text) 回读：整数与小数都恒等）
	public function test_goldValue_positive_roundtrip() {
		var pt = makePT();
		pt.goldValue = 12345;
		Assert.equals(12345, pt.goldValue);

		var pt2 = makePT();
		pt2.goldValue = 12.5;
		Assert.floatEquals(12.5, pt2.goldValue);
	}
}
