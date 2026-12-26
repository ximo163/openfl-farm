package shim;

import com.qzone.qui.styles.Style;
import openfl.filters.DropShadowFilter;
import utest.Assert;

/**
 * shim.PopUpShadowPad（issue #329 症状 2：弹窗阴影垫底的纯逻辑面）的
 * 契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：垫层「同参数」的参数元组（shadowParams——单一来源
 * Style.getShadowFilter）、阴影落点的 openfl 偏移语义（shadowOffset——
 * DropShadowFilter.__updateSize 的 Std.int 截断式）、半透明底板事实
 * （boardFill——WindowBg 的填充色/alpha）、验收色彩学的 over 合成公式
 * （overOpaque）。需求出处一律 // issue #329（「引擎层修不动时，可以用
 * 等效画法，例如给窗口底板垫一层同参数的阴影」+ 取色表 + 验收「每通道
 * 误差不超过 5」）；具体值的出处逐条标 legacy/资产/引擎行号：
 * - 阴影参数：legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/
 *   Style.as:160-167 getShadowFilter = [new DropShadowFilter(5, 45, 0,
 *   0.6, 5, 5)]（src/com/qzone/qui/styles/Style.hx:101-107 同文）；
 * - 偏移公式：openfl 9.5.2 src/openfl/filters/DropShadowFilter.hx:392-400
 *   __updateSize（Std.int 截断向零）；
 * - 板事实：farmui_full_v_40 char#552 WindowBg 子 shape #551 帧命令
 *   BEGIN_FILL(3, 1, 16317951, 0.917647058823529)（转换产物 data.json
 *   实读）= issue 正文「填充 248,253,255，alpha 234/255」；
 * - 合成：Flash 显示列表半透明层叠语义 over（src 盖不透明 dst），
 *   out = top·alpha + bottom·(1−alpha) 四舍五入；容差 5/通道 = issue
 *   验收行原文。
 *
 * 期望值手工预计算（不用被测公式反推）：垫层 = 纯白盖 alpha0.6 黑 =
 * 255·0.4 = 102；板@234/255 盖 102 灰：R 248·0.917647+102·0.082353
 * = 235.97→236、G 253·0.917647+8.40 = 240.56→241、B 255·0.917647+8.40
 * = 242.40→242；板直盖纯白：R 227.57+21.00 = 248.57→249、G 232.16+21
 * = 253.16→253、B 234+21 = 255。落点手算见各表行注。
 *
 * 归 implement 不进本测试的面（stub 类头「明确不进本契约的面」节同述）：
 * - 垫层画法与挂点（PopUpLayer 是翻译类不能改，接缝选型归 implement，
 *   画法按 issue 原文在 PR 登记）；
 * - 渲染验收（issue 验收第 3 条「半透明底板加阴影的容器」渲染测试、
 *   修复前红、「窗口右下侧有与原版相当的阴影」）：eval 无渲染通道，
 *   归 tools/ 探针 + CI/真机；
 * - 遮罩不改（popUpModalAlpha = 0.15 两端一致，issue 明示非目标）。
 */
class PopUpShadowPadTest {
	public function new() {}

	// —— shadowParams：同参数的单一来源 ——

	public function test_shadow_params_match_style_and_legacy() {
		var p = PopUpShadowPad.shadowParams();
		// Style.as:160-167（src/com/qzone/qui/styles/Style.hx:101-107）：
		// new DropShadowFilter(5, 45, 0, 0.6, 5, 5)
		Assert.floatEquals(5, p.distance, 1e-9, "distance = 5");
		Assert.floatEquals(45, p.angle, 1e-9, "angle = 45°");
		Assert.equals(0, p.color, "color = 0x000000");
		Assert.floatEquals(0.6, p.alpha, 1e-9, "alpha = 0.6");
		Assert.floatEquals(5, p.blurX, 1e-9, "blurX = 5");
		Assert.floatEquals(5, p.blurY, 1e-9, "blurY = 5");
		// 接线守卫：垫层参数必须与 Style.getShadowFilter() 实例逐字段
		// 一致——「同参数」的单一来源在 Style，实现另抄一份常量将来与
		// Style 分叉时这里红
		var filterList:Array<Dynamic> = Style.getShadowFilter();
		var f:DropShadowFilter = cast filterList[0];
		Assert.floatEquals(f.distance, p.distance, 1e-9, "distance 与 Style.getShadowFilter 一致");
		Assert.floatEquals(f.angle, p.angle, 1e-9, "angle 与 Style.getShadowFilter 一致");
		Assert.equals(f.color, p.color, "color 与 Style.getShadowFilter 一致");
		Assert.floatEquals(f.alpha, p.alpha, 1e-9, "alpha 与 Style.getShadowFilter 一致");
		Assert.floatEquals(f.blurX, p.blurX, 1e-9, "blurX 与 Style.getShadowFilter 一致");
		Assert.floatEquals(f.blurY, p.blurY, 1e-9, "blurY 与 Style.getShadowFilter 一致");
	}

	// —— shadowOffset：openfl 落点语义（Std.int 截断向零）——

	// 期望值按 __updateSize 公式手算：x = Std.int(distance·cos(angle·π/180))、
	// y = 同式 sin——截断向零（非 floor）
	public function test_shadow_offset_table() {
		var cases:Array<{distance:Float, angle:Float, x:Int, y:Int, why:String}> = [
			{
				// 5·cos(45°) = 3.5355 截 3
				distance: 5, angle: 45, x: 3, y: 3,
				why: "弹窗阴影落点（Style.getShadowFilter 的 5px/45°）"
			},
			{
				// 素材阴角度 44.999253346525 与 45° 同落点
				distance: 5, angle: 44.999253346525, x: 3, y: 3,
				why: "素材角 44.999° 与 45° 同落点"
			},
			{
				// 距离 0（lock_mc_46 / BlackUpgradeShare / HarvestFishFlag 型）
				distance: 0, angle: 44.999253346525, x: 0, y: 0,
				why: "距离 0 → 零矢量"
			},
			{
				// sin(89.9993809572637°) = 0.99999999994 截 0（符号 707/699 型）
				distance: 1, angle: 89.9993809572637, x: 0, y: 0,
				why: "近 90° 距离 1：0.99999999994 也截成 0"
			},
			{
				// 2·cos(44.999253346525°) = 1.4142 截 1（PostWindowBG 型）
				distance: 2, angle: 44.999253346525, x: 1, y: 1,
				why: "PostWindowBG 阴影落点 1px"
			},
			{distance: 10, angle: 90, x: 0, y: 10, why: "90° → 正下"},
			{distance: 10, angle: 180, x: -10, y: 0, why: "180° → 正左"},
			{
				// 5·cos(135°) = -3.5355 截 -3（向零，非 floor 的 -4）
				distance: 5, angle: 135, x: -3, y: 3,
				why: "135°：负偏移向零截断（-3.5355 → -3）"
			},
			{distance: 0, angle: 0, x: 0, y: 0, why: "零角零距"}
		];
		for (c in cases) {
			var off = PopUpShadowPad.shadowOffset(c.distance, c.angle);
			Assert.equals(c.x, off.x, c.why + "（x）");
			Assert.equals(c.y, off.y, c.why + "（y）");
		}
	}

	// —— boardFill：半透明底板事实 ——

	public function test_board_fill_truth() {
		var board = PopUpShadowPad.boardFill();
		// farmui_full_v_40 char#552 WindowBg 子 shape #551
		// BEGIN_FILL(3, 1, 16317951, 0.917647058823529)（data.json 实读）；
		// issue #329 正文「填充 248,253,255，alpha 234/255」
		Assert.equals(16317951, board.color, "板色 = 0xF8FDFF");
		Assert.floatEquals(234 / 255, board.alpha, 1e-9, "板 alpha = 234/255");
		// 通道分解 = issue 取色口径（248,253,255）
		Assert.equals(248, board.color >> 16, "R = 248");
		Assert.equals(253, (board.color >> 8) & 0xFF, "G = 253");
		Assert.equals(255, board.color & 0xFF, "B = 255");
	}

	// —— overOpaque：验收色彩学——垫底是达标的唯一形态 ——

	public function test_colorimetry_pad_is_load_bearing() {
		var white = {r: 255, g: 255, b: 255};
		var boardRGB = {r: 248, g: 253, b: 255};
		// issue #329 取色表：PC 原版（验收基准）/ 手机（现状）/
		// 有阴影垫底计算值 / 无阴影垫底计算值
		var pc = {r: 236, g: 241, b: 244};
		var phone = {r: 246, g: 252, b: 252};
		var issueComputedWithPad = {r: 237, g: 241, b: 243};
		var issueComputedNoPad = {r: 248, g: 253, b: 254};
		var within5 = function(a:{r:Int, g:Int, b:Int}, b:{r:Int, g:Int, b:Int}):Bool {
			return Math.abs(a.r - b.r) <= 5 && Math.abs(a.g - b.g) <= 5 && Math.abs(a.b - b.b) <= 5;
		};

		// 板下垫层：alpha 0.6 的黑盖纯白 → 255·0.4 = 102
		var under = PopUpShadowPad.overOpaque(white, {r: 0, g: 0, b: 0}, 0.6);
		Assert.equals(102, under.r, "阴影垫层 R = 102");
		Assert.equals(102, under.g, "阴影垫层 G = 102");
		Assert.equals(102, under.b, "阴影垫层 B = 102");

		// 有阴影垫底：板(248,253,255)@234/255 盖在 102 灰上
		// 手算：235.97→236 / 240.56→241 / 242.40→242（四舍五入）
		var withPad = PopUpShadowPad.overOpaque(under, boardRGB, 234 / 255);
		Assert.equals(236, withPad.r, "有阴影垫底预测 R = 236");
		Assert.equals(241, withPad.g, "有阴影垫底预测 G = 241");
		Assert.equals(242, withPad.b, "有阴影垫底预测 B = 242");
		// issue 验收：与 PC 取色每通道误差 ≤5
		Assert.isTrue(within5(withPad, pc), "有阴影垫底预测与 PC 基准 236,241,244 每通道 ≤5");
		// 与 issue 计算列（约 237,241,243）同容差复现
		Assert.isTrue(within5(withPad, issueComputedWithPad), "有阴影垫底预测复现 issue 计算列");

		// 无阴影垫底：板直盖纯白（手算 248.57→249 / 253.16→253 / 255）
		var noPad = PopUpShadowPad.overOpaque(white, boardRGB, 234 / 255);
		Assert.equals(249, noPad.r, "无阴影垫底预测 R = 249");
		Assert.equals(253, noPad.g, "无阴影垫底预测 G = 253");
		Assert.equals(255, noPad.b, "无阴影垫底预测 B = 255");
		Assert.isTrue(within5(noPad, issueComputedNoPad), "无阴影垫底预测复现 issue 计算列");
		// 判别式：无阴影形态与 PC 基准差 13/12/11，远超容差 5——阴影垫在
		// 半透明板下是把基色拉进验收容差的唯一形态
		Assert.isFalse(within5(noPad, pc), "无阴影垫底与 PC 基准判别失败（垫底是验收达标的唯一形态）");

		// 现状证据链：手机取色与「无阴影垫底」计算吻合、与「有阴影垫底」
		// 形态不符——即真机当前处于带病形态（修复前红的两端证据之一）
		Assert.isTrue(within5(phone, noPad), "手机取色与无阴影垫底计算吻合（带病证据）");
		Assert.isFalse(within5(phone, withPad), "手机取色与有阴影垫底形态不符");
	}
}
