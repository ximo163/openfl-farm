package mc.view.farm.research;

import mc.model.MData;
import mc.view.farm.research.ResearchAnimalWin;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.research.ResearchAnimalWin 纯逻辑（issue #91
 * write-tests，对 stub 失败）：科研动物买入窗的可买数推算——等级闸、
 * 金币限 × 窝/棚空位限双闸、提示文案分支。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchAnimalWin.as
 * —— initBuyNumber :305-417（`expToGrade(host.exp) < int(data.cLevel)`
 *   → errorText "对不起，您的等级不足。" + canNotBuy :312-320；
 *   `parseInt(data.price)<=0` → canNotBuy :323-327；可买金币限
 *   `_loc5_ = floor(userMoney/price)` :329；空位限 `_loc6_`：
 *   getHouse(cId)=="窝" → getAnimalNum(house1,"窝")-animal1、
 *   house2==0 → 0、否则 getAnimalNum(house2,"棚")-animal2 :331-344；
 *   `_loc5_>=1 && _loc6_>=1` → 金币限<槽位限 "当前金币最多可买"+n+"
 *   只" :351、confirmButton.enable=true :396；`_loc5_<1` →
 *   errorText "您的金币不足" :402-407；`_loc6_<1` → canNotBuy 静默
 *   无文案 :409-413——空位不足不设错误文案是两分支不对称钉点）；
 * —— canNotBuy :173-176（全身只有 `cropPrice.text = "0"` 一行——
 *   **原文没有任何代码把 confirmButton.enable 置 false**：全文仅
 *   :396 一处写 true 与 :63 一处读，且 LipiButton.as:19 `_enable
 *   = true`——不可买路径按钮保持可用是原文行为，失败路径钉
 *   cropPrice "0" 与 errorText 文案、不钉 enable）；
 * —— 容量公式出处 MainData.getAnimalNum MainData.hx:1047（窝 1 级 2
 *   只、2 级 3 只、>=3 级 level+2、>=8 级恒 10；棚非 0 level+2）。
 *
 * 驱动说明：ctor 进 init 显示链 stub 期掷——测试经
 * Type.createEmptyInstance 真空实例 + @:access 注入 errorText/
 * directionText/buyTipText/confirmButton/cropPrice 文本件（TextField/
 * LipiButton 真身可 eval 构造），data 经 backing 直写绕过 setData
 * 素材链（setData 依赖 ResearchMsgForm 素材——显示面）。host 样本
 * 经 MData.mainData.host 注入（exp 反查 expToGrade——grade 35 需
 * exp>=100*35*36=126000）。注意 confirmButton 真空实例的 enable
 * 初始读为 null（字段初始化器被 createEmptyInstance 跳过）——成功
 * 路径断言 isTrue 依赖实现按 :396 显式写 true。
 */
@:access(mc.view.farm.research.ResearchAnimalWin)
class ResearchAnimalWinTest {
	// ErrorTips 静态锚——ErrorText 真身构造依赖该假面进 eval 编译表
	// （MaterialFakes 锚表未收——ErrorTextTest 同款先例）
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	public function new() {}

	function setup() {
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
	}

	function makeWin():ResearchAnimalWin {
		var w = cast(Type.createEmptyInstance(ResearchAnimalWin), ResearchAnimalWin);
		// ErrorText 真身构造——ErrorTips 假面经 MaterialFakes 假域命中
		// （ErrorTextTest 同先例）；ctor 写 errorTxt 初值显隐不影响钉面
		w.errorText = new mc.view.main.window.shop.ErrorText();
		w.directionText = new openfl.text.TextField();
		w.buyTipText = new openfl.text.TextField();
		w.cropPrice = new openfl.text.TextField();
		w.confirmButton = cast(Type.createEmptyInstance(com.minutes.ui.control.LipiButton), com.minutes.ui.control.LipiButton);
		return w;
	}

	function setHost(host:Dynamic):Dynamic {
		var md = MData.getInstance().mainData;
		var old:Dynamic = md.host;
		md.host = host;
		return old;
	}

	// —— 等级闸组（:312-320）——

	// 等级不足 → "对不起，您的等级不足。" + canNotBuy（exp 200 → grade
	// 1 < cLevel 35——文案逐字 :314、cropPrice 归零 :175）
	public function test_initBuyNumber_low_level_error() {
		var w = makeWin();
		var old = setHost({exp: 200, money: 999999, house1: 8, house2: 8, animal1: 0, animal2: 0});
		w.data = {cId: "1100", cLevel: 35, price: 16899, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.equals("对不起，您的等级不足。", w.errorText.text);
		// canNotBuy 唯一写入面 cropPrice "0"（:175——原文不触 enable，
		// 见类头注）
		Assert.equals("0", w.cropPrice.text);
	}

	// —— 金币限组（:329/:347-374）——

	// 金币限 < 槽位限 → "当前金币最多可买N只"（:351——money 33798 /
	// price 16899 = 2 只金币限；窝 8 级 10 只位空 animal1 0 → 槽位限
	// 10 > 2 走金币限分支）
	public function test_initBuyNumber_money_limit_text() {
		var w = makeWin();
		var old = setHost({exp: 126000, money: 33798, house1: 8, house2: 8, animal1: 0, animal2: 0});
		w.data = {cId: "1100", cLevel: 35, price: 16899, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.equals("当前金币最多可买2只", w.buyTipText.text);
		Assert.isTrue(w.confirmButton.enable);
	}

	// 金币不足 1 只 → "您的金币不足"（:402-404——money 100 < price
	// 16899 金币限 0）
	public function test_initBuyNumber_no_money_error() {
		var w = makeWin();
		var old = setHost({exp: 126000, money: 100, house1: 8, house2: 8, animal1: 0, animal2: 0});
		w.data = {cId: "1100", cLevel: 35, price: 16899, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.equals("您的金币不足", w.errorText.text);
		Assert.equals("0", w.cropPrice.text);
	}

	// —— 槽位限组（:331-344/:375-395）——

	// 槽位限 <= 金币限 → 不示金币文案（:375-394——窝 1 级 2 只位
	// animal1 1 → 槽位限 1；金币可买 2+ 走槽位分支，buyTipText 不写
	// "当前金币" 串）
	public function test_initBuyNumber_slot_limit_branch() {
		var w = makeWin();
		var old = setHost({exp: 126000, money: 999999, house1: 1, house2: 0, animal1: 1, animal2: 0});
		w.data = {cId: "1100", cLevel: 35, price: 16899, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.isTrue(w.confirmButton.enable);
		Assert.isFalse(w.buyTipText.text.indexOf("当前金币最多可买") == 0);
	}

	// 窝满（槽位限 0）→ 不可买且无错误文案（:409-413——槽位不足
	// canNotBuy 静默是分支不对称钉点）
	public function test_initBuyNumber_full_house_silent() {
		var w = makeWin();
		var old = setHost({exp: 126000, money: 999999, house1: 1, house2: 0, animal1: 2, animal2: 0});
		w.data = {cId: "1100", cLevel: 35, price: 16899, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.equals("", w.errorText.text);
		Assert.equals("0", w.cropPrice.text);
	}

	// —— price 闸组（:323-327）——

	// price 0 → canNotBuy（元宝动物 researchcost 0 价面——floor
	// 除零前的显式闸；errorText 无文案——price 闸在 errorText 判空
	// 段之外早退，canNotBuy 只写 cropPrice）
	public function test_initBuyNumber_zero_price_cannot_buy() {
		var w = makeWin();
		var old = setHost({exp: 126000, money: 999999, house1: 8, house2: 8, animal1: 0, animal2: 0});
		w.data = {cId: "1106", cLevel: 30, price: 0, isvip: 0};
		w.initBuyNumber();
		setHost(old);
		Assert.equals("0", w.cropPrice.text);
	}
}
