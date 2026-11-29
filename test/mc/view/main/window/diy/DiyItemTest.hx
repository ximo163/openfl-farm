package mc.view.main.window.diy;

import mc.events.TipEvent;
import mc.control.ViewControl;
import mc.model.DiyData;
import mc.view.ViewEvent;
import mc.view.main.window.diy.DiyItem;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.DiyItem 纯逻辑（issue #90 write-tests，对
 * stub 失败）：装饰条目瓦件的 used 闸、日期格式与悬停提示。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyItem.as
 * —— used setter :104-123（**DiyData.getInstance().currentDiy 真时直返**
 * ——当前装扮段的条目不显「已使用」图标（_used 都不写位）；闸开才
 * _used=param1 记位 + DiyUsedIcon 素材 addChild/removeChild——图标面
 * 是素材壳，write-tests 钉 _used 写位与闸两个逻辑面）。
 * —— onOver :95-102（tipArgument=data["itemName"]+"\n到期时间："+
 * (itemValidTime==0?**"无限期"**:dateFormat(itemValidTime))——`tipArgument
 * =tipArgument=` 双重赋值笔误照抄无行为差）。
 * —— dateFormat :75-79（new Date(param1*1000) 拼 doubleString(fullYear)
 * +"-"+doubleString(month+1)+"-"+doubleString(date)+" "——**年也过
 * doubleString**（四位年不受影响）、**尾部空格逐字**；AS3 new Date(
 * 毫秒数) ≡ Date.fromTime——本地时区分解：容器 UTC，1300000000 →
 * 2011-03-13 UTC）。
 * —— doubleString :47-54（<10 → "0"+param1，否则 toString——9 → "09"、
 * 10 → "10"）。
 * —— onClick :88-93（CHILD_CLICK bubbles=true、data 本体）。
 *
 * 驱动说明：set_data 是素材装配面（picLoader 加载链）stub 期掷——
 * write-tests 直调私有面：dateFormat/doubleString 纯函数直调；used
 * setter 直调（经 @:access 读 _used 写位）；onOver 的 TipEvent 经
 * ViewControl 监听捕获（DiyData.currentDiy 各用例显式锚——单例位
 * 跨用例共享）。时区注意：dateFormat 是本地时区分解——容器 UTC
 * （date 实证），期望值按 UTC 推；CI/评审容器若非 UTC 本用例需谨慎
 * ——但原版语义即时区敏感（玩家本地时区），测试选 UTC 整除样本
 * （1300000000 在 UTC±12 内都是 2011-03-13——该时戳 UTC 05:33:20，
 * 东西半球同日）保值。
 */
@:access(mc.view.main.window.diy.DiyItem)
@:access(com.minutes.ui.collections.LipiListChild)
class DiyItemTest {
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

	// doubleString 补零（:49-51）：9 → "09"
	public function test_doubleString_pads_below_ten() {
		var item = new DiyItem();
		Assert.equals("09", item.doubleString(9));
	}

	// doubleString 不补（:52-53）：10 → "10"；2011 → "2011"
	public function test_doubleString_no_pad_at_ten_and_above() {
		var item = new DiyItem();
		Assert.equals("10", item.doubleString(10));
		Assert.equals("2011", item.doubleString(2011));
	}

	// dateFormat 形态（:76-78）：1300000000 → 2011-03-13 UTC →
	// "2011-03-13 "（尾部空格逐字；年 doubleString 四位不受影响、
	// 月日补零）
	public function test_dateFormat_padded_shape() {
		var item = new DiyItem();
		Assert.equals("2011-03-13 ", item.dateFormat(1300000000));
	}

	// dateFormat 单位月日补零（:76-78——doubleString(month+1)）：时戳
	// 1286890000 → 2010-10-12 UTC → "2010-10-12 "（双位月不补零面）
	public function test_dateFormat_double_digit_month() {
		var item = new DiyItem();
		Assert.equals("2010-10-12 ", item.dateFormat(1286890000));
	}

	// used setter 闸开写位（:110-111）：currentDiy false → _used 写入
	public function test_used_writes_when_gate_open() {
		var item = new DiyItem();
		item.used = true;
		Assert.isTrue(item._used);
	}

	// used setter currentDiy 闸（:106-109——**直返不写位**）：
	// currentDiy true → _used 保持 false
	public function test_used_blocked_when_currentDiy() {
		DiyData.getInstance().currentDiy = true;
		var item = new DiyItem();
		item.used = true;
		Assert.isFalse(item._used);
	}

	// used getter 读回（:125-127）：写 true 读 true
	public function test_used_getter_roundtrip() {
		var item = new DiyItem();
		item.used = true;
		Assert.isTrue(item.used);
	}

	// onOver 无限期（:99——itemValidTime==0 ? "无限期"）：tipArgument=
	// "海洋小屋\n到期时间：无限期"
	public function test_onOver_infinite_valid_time() {
		var item = new DiyItem();
		item._data = {itemName: "海洋小屋", itemValidTime: 0};
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("MouseTip", tips[0].tipType);
		Assert.equals("海洋小屋\n到期时间：无限期", tips[0].tipArgument);
	}

	// onOver 有期日期（:99——dateFormat 支）：itemValidTime 1300000000
	// → "爱心小屋\n到期时间：2011-03-13 "（尾部空格在拼串中段——格式
	// 函数尾空格+其后无内容，逐字钉）
	public function test_onOver_dated_valid_time() {
		var item = new DiyItem();
		item._data = {itemName: "爱心小屋", itemValidTime: 1300000000};
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("爱心小屋\n到期时间：2011-03-13 ", tips[0].tipArgument);
	}

	// onClick 转发（:88-93）：CHILD_CLICK bubbles=true、data 本体
	public function test_onClick_dispatches_child_click() {
		var payload = {itemId: 7, itemName: "海洋小屋", status: 0};
		var item = new DiyItem();
		item._data = payload;
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}
}
