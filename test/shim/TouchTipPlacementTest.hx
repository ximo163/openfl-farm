package shim;

import utest.Assert;

/**
 * shim.TouchTipPlacement.place 的纯逻辑契约（// issue #462 测试节原文「纯
 * 函数，表驱动：中间、靠左、靠上、左上角、右下角、提示比舞台还宽。每种都
 * 断言提示矩形不与「手指右下方」区域相交，且不超出舞台」）。write-tests
 * 阶段对 throw stub 失败。
 *
 * 需求源：spec/interaction-map.json hover-tip 条（approved:true，所有者
 * 2026-12-29 修订）原文「长按调出、跟随手指的 Tip 显示在手指左上方：右边
 * 不超过手指位置，下边在手指上方至少 45 个逻辑单位；左边放不下就贴屏幕左
 * 边、仍在手指上方，上方放不下就放到手指左侧；任何情况都不放在手指右下方
 * （会被手挡住）」+ // issue #462 实现方向原文「上方放不下：放到手指左侧，
 * 提示右边离手指至少 45 个单位，上边贴住屏幕顶」。行为出处标 // spec 或
 * // issue #462（几何契约逐条实现化的出处登记见 src/shim/TouchTipPlacement.hx
 * 类头）。
 *
 * 表驱动裁决登记（spec/issue 沉默的边角）：
 *  - 「手指右下方」实现化为开象限 {X > fingerX ∧ Y > fingerY}：贴齐不算
 *    相交——第 1 条「右边不超过手指位置」的等号边界（right == fingerX）
 *    在 spec 字面里合法，右下方判定必须对它宽容（严格大于）。矩形-象限
 *    相交的机器面：right > fingerX 且 bottom > fingerY 同真才算相交。
 *  - 「不超出舞台」按维分解：x ≥ 0 / y ≥ 0 恒成立；宽维/高维各自只在
 *    「提示比舞台小」时钉 x+w ≤ stageWidth / y+h ≤ stageHeight——提示
 *    比舞台还宽/还高时放不进舞台是几何不可能（spec 未给话的超规格输入，
 *    那几行改钉贴左/贴顶的 spec 退化规则与「不在右下方」，断言行注明）。
 *  - 「仍在手指上方」读作第 1 条的 45 净高竖直约束不因横摆变化——左边
 *    放不下贴左之后指尖的几何未变，净高仍是防遮挡语义（// spec「贴屏幕
 *    左边、仍在手指上方」）。
 *  - 数值（stage 1024×600、tip 200×120 等）是测试选型参数不是规格——
 *    选值原则：把各钳位支路钉出可区分的输入域（中间全余裕、靠左触发
 *    左钳、靠上触发上钳、角域同触发两钳），尺寸/坐标本身不引出处。
 */
class TouchTipPlacementTest {
	public function new() {}

	// issue #462 测试节点名的六个用例 + 「提示比舞台还高」防御行（高向是
	// 第 3 条规则的逐字落点——上方放不下 → 上边贴住屏幕顶，与宽向对偶；
	// 提示高度超舞台是超规格输入，spec 未给话的部分不钉，只钉规则字面已
	// 覆盖的面）
	public function test_placement_rules_table() {
		var rows:Array<PlaceRow> = [
			// 中间：全余裕——默认左上摆放（// spec「右边不超过手指位置，
			// 下边在手指上方至少 45 个逻辑单位」）
			{name: "中间", fx: 512.0, fy: 300.0, w: 200.0, h: 120.0, sw: 1024.0, sh: 600.0, expectAboveLeft: true},
			// 靠左：fx − w = 120 − 200 = −80 < 0 → 左边放不下 → 贴屏幕左边
			//（x == 0，// spec「贴住屏幕左边」），仍在手指上方（45 净高不变）
			{name: "靠左", fx: 120.0, fy: 300.0, w: 200.0, h: 120.0, sw: 1024.0, sh: 600.0, expectX0: true, expectAbove: true},
			// 靠上：fy − 45 − h = 100 − 165 = −65 < 0 → 上方放不下 → 放到
			// 手指左侧（右边离手指 ≥ 45，// issue #462 实现方向原文），
			// 上边贴住屏幕顶（y == 0）
			{name: "靠上", fx: 512.0, fy: 100.0, w: 200.0, h: 120.0, sw: 1024.0, sh: 600.0, expectY0: true, expectLeft45: true},
			// 左上角：左（150 − 200 < 0）与上（150 − 165 < 0）同时放不下 →
			// 两条「贴住」退化位合成 x == 0 且 y == 0（45 水平净空在该退化位
			// 受舞台左缘钳制不可兼得——spec 沉默不钉；「不在右下方」由整段
			// 高度在手指上方一肢兜底，bottom 120 ≤ fy 150）
			{name: "左上角", fx: 150.0, fy: 150.0, w: 200.0, h: 120.0, sw: 1024.0, sh: 600.0, expectX0: true, expectY0: true},
			// 右下角：左上方余裕充足——默认左上摆放照旧适用（// spec「任何
			// 情况都不放在手指右下方」：桌面公式 x=m−5/y=m+20 恰好落进手指
			// 右下方，是本 issue 要修掉的摆位，此行就是它的反例钉）
			{name: "右下角", fx: 950.0, fy: 550.0, w: 200.0, h: 120.0, sw: 1024.0, sh: 600.0, expectAboveLeft: true},
			// 提示比舞台还宽：w=1200 > sw=1024——宽维放不进舞台几何不可能，
			// 钉贴左（x == 0，第 2 条退化规则）+ 竖直仍在手指上方；宽维的
			// 「不超出舞台」不钉（断言行注明），「不在右下方」由高度一肢兜住
			{name: "提示比舞台还宽", fx: 512.0, fy: 300.0, w: 1200.0, h: 150.0, sw: 1024.0, sh: 600.0, expectX0: true, expectAbove: true},
			// 提示比舞台还高（防御行，非 issue 点名列）：h=700 > sh=600——
			// 上方放不下落第 3 条逐字面：上边贴顶（y == 0）+ 右边离手指 ≥ 45；
			// 高维「不超出舞台」不钉
			{name: "提示比舞台还高", fx: 512.0, fy: 300.0, w: 200.0, h: 700.0, sw: 1024.0, sh: 600.0, expectY0: true, expectLeft45: true}
		];
		for (r in rows) {
			var pos = TouchTipPlacement.place(r.fx, r.fy, r.w, r.h, r.sw, r.sh);
			var right:Float = pos.x + r.w;
			var bottom:Float = pos.y + r.h;
			Assert.isTrue(pos.x >= 0, r.name + "：x 不越屏幕左边（x=" + pos.x + "，// issue #462「不超出舞台」）");
			Assert.isTrue(pos.y >= 0, r.name + "：y 不越屏幕顶（y=" + pos.y + "，// issue #462「不超出舞台」）");
			if (r.w <= r.sw) {
				Assert.isTrue(right <= r.sw, r.name + "：右边不越屏幕右边（right=" + right + " ≤ " + r.sw + "，// issue #462「不超出舞台」）");
			} else {
				// 宽维放不进舞台是几何不可能（超规格输入）——不钉宽维
				// 「不超出舞台」，本行另行钉贴左退化规则（expectX0）
				Assert.pass(r.name + "：提示比舞台还宽，宽维「不超出舞台」几何不可钉（// spec 沉默）");
			}
			if (r.h <= r.sh) {
				Assert.isTrue(bottom <= r.sh, r.name + "：底边不越屏幕底（bottom=" + bottom + " ≤ " + r.sh + "，// issue #462「不超出舞台」）");
			} else {
				Assert.pass(r.name + "：提示比舞台还高，高维「不超出舞台」几何不可钉（// spec 沉默）");
			}
			// 「任何情况都不放在手指右下方」（// spec 修订条原文）：不与开
			// 象限 {X > fx ∧ Y > fy} 相交——right ≤ fx 或 bottom ≤ fy 至少
			// 一肢（边界贴齐不算相交，与「右边不超过」的等号边界相容）
			Assert.isTrue(right <= r.fx || bottom <= r.fy,
				r.name + "：提示矩形不与手指右下方开象限相交（right=" + right + ", bottom=" + bottom + " vs finger=(" + r.fx + "," + r.fy + ")，// spec「任何情况都不放在手指右下方」）");
			if (r.expectAboveLeft == true) {
				Assert.isTrue(right <= r.fx, r.name + "：右边不超过手指位置（right=" + right + " ≤ " + r.fx + "，// spec）");
				Assert.isTrue(bottom <= r.fy - 45, r.name + "：下边在手指上方至少 45（bottom=" + bottom + " ≤ " + (r.fy - 45) + "，// spec）");
			}
			if (r.expectAbove == true) {
				Assert.isTrue(bottom <= r.fy - 45, r.name + "：贴左后仍在手指上方 45 净高（bottom=" + bottom + " ≤ " + (r.fy - 45) + "，// spec「仍在手指上方」）");
			}
			if (r.expectLeft45 == true) {
				Assert.isTrue(right <= r.fx - 45, r.name + "：上方放不下时提示右边离手指至少 45（right=" + right + " ≤ " + (r.fx - 45) + "，// issue #462 实现方向原文）");
			}
			if (r.expectX0 == true) {
				Assert.equals(0, pos.x, r.name + "：左边放不下时贴住屏幕左边（// spec「贴住屏幕左边」）");
			}
			if (r.expectY0 == true) {
				Assert.equals(0, pos.y, r.name + "：上方放不下时上边贴住屏幕顶（// issue #462 实现方向原文）");
			}
		}
	}

	// 跟随（// spec 修订条原文「移动时跟随（同样的规则）」+ issue 验收
	// 第 3 条「手指移动时提示跟着移动」）：未钳位的输入域内，手指 x/y 单
	// 调变化 ⇒ 输出同向**严格**变化（纯摆位约束钉不出跟随——恒值函数
	// (0,0) 满足全部摆位约束却不跟随；钳位贴边位恒值合法，所以本契约只
	// 钉未钳位域）。三个输入都在默认左上摆放的全余裕区（fx − w ≥ 0 且
	// fy − 45 − h ≥ 0）
	public function test_placement_follows_finger_in_unclamped_region() {
		var w:Float = 200.0;
		var h:Float = 120.0;
		var sw:Float = 1024.0;
		var sh:Float = 600.0;
		var p1 = TouchTipPlacement.place(400, 350, w, h, sw, sh);
		var p2 = TouchTipPlacement.place(500, 350, w, h, sw, sh);
		var p3 = TouchTipPlacement.place(400, 450, w, h, sw, sh);
		Assert.isTrue(p2.x > p1.x, "手指右移 100 → 提示 x 同向严格变化（" + p1.x + " → " + p2.x + "，// spec「移动时跟随」）");
		Assert.isTrue(p3.y > p1.y, "手指下移 100 → 提示 y 同向严格变化（" + p1.y + " → " + p3.y + "，// spec「移动时跟随」）");
		// 三个余裕输入各自满足默认左上摆放（// spec 第 1 条）
		for (pair in [{p: p1, fx: 400.0, fy: 350.0}, {p: p2, fx: 500.0, fy: 350.0}, {p: p3, fx: 400.0, fy: 450.0}]) {
			Assert.isTrue(pair.p.x + w <= pair.fx, "fx=" + pair.fx + " 的余裕输入满足右边不超过手指（right=" + (pair.p.x + w) + " ≤ " + pair.fx + "，// spec）");
			Assert.isTrue(pair.p.y + h <= pair.fy - 45, "fx=" + pair.fx + " 的余裕输入满足下边在手指上方 45（bottom=" + (pair.p.y + h) + " ≤ " + (pair.fy - 45) + "，// spec）");
		}
	}
}

/** 摆放规则表的行（test_placement_rules_table 的表结构；expect* 标志逐
 * 行的语义见各断言行出处注——行名即 issue #462 测试节点名的用例）。 */
typedef PlaceRow = {
	name:String,
	fx:Float,
	fy:Float,
	w:Float,
	h:Float,
	sw:Float,
	sh:Float,
	?expectX0:Bool,
	?expectY0:Bool,
	?expectAbove:Bool,
	?expectAboveLeft:Bool,
	?expectLeft45:Bool
}
