package shim;

import common.Consts;
import utest.Assert;

/**
 * shim.TouchCursorFeedbackModel.bagCellMatches 的纯逻辑契约（// issue #321
 * 第 3 项：背包选中态——选中种子、鱼苗后背包里对应格子加高亮，直到换光标
 * 或关背包）。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：背包格子的「是否选中」判据——触屏上背包没有悬停反馈，看不出
 * 选中了哪粒种子（issue 所有者 2026-12-23 真机反馈「背包里点种子，看不出
 * 选中了哪个」）。wiring 侧（扫描显示树找 PackItem、施 GlowFilter 黄辉光、
 * 随周期复扫重施——列表会重建格子）归 implement 的 TouchInput，不进单测；
 * 本测试只钉匹配判据本身。
 *
 * 判据出处：// issue #321 原文「格子数据的 _type + "," + _cId 等于
 * CursorControl.cursorArgument（写入处 MyBagView.hx:166）」——写入处
 * // src/module/warehouse/bag/MyBagView.hx:163-167 onChildClick 的种子/鱼苗
 * 支：setCursor(CURSOR_STYLE_CROPSEED, Std.string(_type) + "," +
 * Std.string(_cId))（`"1,2"` 形态；鱼苗同式只是 _type=23），同一公式两边
 * 对齐即相等判据。type/cId 形参取 Dynamic 对齐 PackItem data 载荷的读取
 * 形态（BagItem._type/_cId 实体字段是 Int（entities/BagItem.hx:14-15），
 * 显示树扫描侧按 Dynamic 读，判据内部与写入处同法 Std.string 化）。
 *
 * 换光标即灭高亮的实现机理（判据层面零额外逻辑）：CursorControl.setCursor
 * 每次调用都重写 cursorArgument（// legacy/decompiled/main3_v_221/scripts/
 * common/view/cursor/CursorControl.as:88-100，m_cursorArgument = param2——
 * 点工具栏回箭头时参数回落默认 ""），参数串不再等于任何格子的 type,cId
 * 组合 → 相等判据自然假，高亮随复扫消失。种子光标残留期（种完地光标仍是
 * 种子）高亮跟着保持，与「直到换光标」的 issue 语义一致。
 */
class TouchBagHighlightTest {
	public function new() {}

	// 主判据：种子（type "1"=Consts.ITEM_TYPE_SEED，// src/common/Consts.hx:307）
	// 与鱼苗（type "23"=Consts.ITEM_TYPE_FISH，Consts.hx:315）两族——写入处的
	// 两条 CROPSEED 支（MyBagView.hx:163-166）。实体字段是 Int（BagItem.hx:
	// 14-15），扫描侧按 Dynamic 读到的是 Int——Int 入参须与串式参数串同命中
	public function test_seed_and_fish_cells_match_their_cursor_argument() {
		// 白萝卜种子 16 粒场景（bag-plant 场景 fixture 的 cId=2、type=1，
		// // tools/nodeboot/fixtures/mync-repertory-getUserSeed.json）
		Assert.isTrue(TouchCursorFeedbackModel.bagCellMatches(1, 2, "1,2"), "Int 形态的种子格子命中（写入处公式两侧同形 Std.string 化）");
		Assert.isTrue(TouchCursorFeedbackModel.bagCellMatches(Consts.ITEM_TYPE_SEED, 2, "1,2"), "字符串形态的 type 同命中（_type 经 Std.string 化后串式等价）");
		Assert.isTrue(TouchCursorFeedbackModel.bagCellMatches(23, 5, "23,5"), "鱼苗格子命中（ITEM_TYPE_FISH 支同式，MyBagView.hx:163-166）");
		Assert.isTrue(TouchCursorFeedbackModel.bagCellMatches(Consts.ITEM_TYPE_FISH, 5, "23,5"), "鱼苗字符串 type 同命中");
	}

	// 非命中面：换选后旧格子失配（「换选后高亮跟着换」的判据面）、同型异号
	// 格子互不串扰、未选种子（参数为 ""）无格命中
	public function test_non_selected_cells_do_not_match() {
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 3, "1,2"), "换选后：cId=3 的格子不是当前选中（高亮跟着换选的判据面）");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, "1,3"), "反向同判：光标选了 cId=3，cId=2 格子失配");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, ""), "未选任何种子（cursorArgument 默认串）无格命中");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, null), "cursorArgument 初始 null（CursorControl.hx 初值，未任何 setCursor）无格命中");
	}

	// 跨型隔离：型别是判据的一部分，同号异型不命中——鱼苗 cId=2 与种子 cId=2
	// 是两个格子，串里型别不同即失配（串接公式天然含型别分隔，无须额外字段）
	public function test_type_is_part_of_the_key() {
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(23, 2, "1,2"), "鱼苗 cId=2 ≠ 种子光标 \"1,2\"——型别参与判据");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, "23,2"), "种子 cId=2 ≠ 鱼苗光标 \"23,2\"");
	}

	// 严格相等不模糊：不等子串/前后空白/前导零——判据是写入处公式的逐字
	// 对齐（两侧同一 Std.string 化路径产生，现实数据本就同形；模糊匹配只会
	// 把「12,3」式多格串扰引进来，裁决登记：宁可严不可宽）
	public function test_match_is_strict_equality() {
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, "12,2"), "前段不等（type 12 不存在但判据不猜）——严格相等");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, "1,23"), "尾段不等——cId 2 不模糊命中 23");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, " 1,2"), "空白不忽略——逐字对齐（裁决登记）");
		Assert.isFalse(TouchCursorFeedbackModel.bagCellMatches(1, 2, "01,2"), "前导零不归一——Std.string(1) 产生 \"1\" 不产生 \"01\"，输入串异常即失配（裁决登记）");
	}
}
