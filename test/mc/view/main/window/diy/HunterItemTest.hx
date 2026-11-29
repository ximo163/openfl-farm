package mc.view.main.window.diy;

import mc.events.TipEvent;
import mc.control.ViewControl;
import mc.model.DiyData;
import mc.view.main.window.diy.HunterItem;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.HunterItem 纯逻辑（issue #90 write-tests，对
 * stub 失败）：看守员条目瓦件的 used 无闸、expireTime 无补零格式与
 * 悬停提示——**与 DiyItem 的两处原版差异是核心钉点**。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/HunterItem.as
 * —— used setter :93-108（**无 DiyData.currentDiy 闸**——与 DiyItem
 * 差异：currentDiy 真也照写 _used + DiyUsedIcon2 素材面（图标是
 * "DiyUsedIcon2" 非 DiyItem 的 "DiyUsedIcon"——素材名差异钉进注释，
 * eval 无素材库不显性断言））。
 * —— expireTime :66-76（data.hasOwnProperty("expireTime") 时拼
 * "\n到期时间："+fullYear+"年"+(month+1)+"月"+date+"日"——**月日无
 * doubleString 补零**（与 DiyItem.dateFormat 的 "YYYY-MM-DD " 补零
 * 形态相异：3 月写 "3月" 非 "03"）；键缺位 → ""）。
 * —— onOver :85-91（tipArgument=data["itemName"]+this.expireTime()——
 * 无 "到期时间：" 固定段时即裸名）。
 *
 * 驱动说明：同 DiyItemTest——直调私有面；DiyData.currentDiy 显式锚
 * 各态。时戳 1300000000 → 2011-3-13 UTC（无补零：月份是 "3" 非
 * "03"）；1286890000 → 2010-10-12 UTC（双位月 "10"）。
 */
@:access(mc.view.main.window.diy.HunterItem)
@:access(com.minutes.ui.collections.LipiListChild)
class HunterItemTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		DiyData.getInstance().currentDiy = false;
	}

	function teardown() {
		env.restoreRecorder();
	}

	// expireTime 无补零形态（:70-72）：1300000000 → 2011-3-13 UTC →
	// "\n到期时间：2011年3月13日"——月是 "3" 非 "03"（与 DiyItem
	// dateFormat 的补零差异逐字）
	public function test_expireTime_no_padding() {
		var item = new HunterItem();
		item._data = {itemName: "猎犬", expireTime: 1300000000};
		Assert.equals("\n到期时间：2011年3月13日", item.expireTime());
	}

	// expireTime 双位月（:70-72）：1286890000 → 2010-10-12 UTC →
	// "2010年10月12日"
	public function test_expireTime_double_digit_month() {
		var item = new HunterItem();
		item._data = {itemName: "猎犬", expireTime: 1286890000};
		Assert.equals("\n到期时间：2010年10月12日", item.expireTime());
	}

	// expireTime 键缺位（:68 hasOwnProperty 门）：无 expireTime → ""
	public function test_expireTime_missing_key_empty() {
		var item = new HunterItem();
		item._data = {itemName: "猎犬"};
		Assert.equals("", item.expireTime());
	}

	// used 无闸写位（:96-97——**无 currentDiy 判**，与 DiyItem 差异）：
	// currentDiy true 也照写 _used
	public function test_used_writes_even_when_currentDiy() {
		DiyData.getInstance().currentDiy = true;
		var item = new HunterItem();
		item.used = true;
		Assert.isTrue(item._used);
	}

	// used getter 读回（:128-130）
	public function test_used_getter_roundtrip() {
		var item = new HunterItem();
		item.used = true;
		Assert.isTrue(item.used);
	}

	// onOver 拼名（:88-89）：itemName+expireTime()——有期样本全串
	public function test_onOver_name_plus_expire() {
		var item = new HunterItem();
		item._data = {itemName: "猎犬", expireTime: 1300000000};
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("猎犬\n到期时间：2011年3月13日", tips[0].tipArgument);
	}

	// onOver 无期裸名（:88-89——expireTime "" 支）：键缺位 → 只有名字
	public function test_onOver_no_expire_bare_name() {
		var item = new HunterItem();
		item._data = {itemName: "猎犬"};
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("猎犬", tips[0].tipArgument);
	}
}
