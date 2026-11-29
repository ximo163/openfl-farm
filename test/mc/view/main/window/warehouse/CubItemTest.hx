package mc.view.main.window.warehouse;

import mc.events.TipEvent;
import mc.control.ViewControl;
import mc.view.ViewEvent;
import mc.view.main.window.warehouse.CubItem;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.warehouse.CubItem 纯逻辑（issue #90 write-tests，
 * 对 stub 失败）：回收幼仔页签条目瓦件的恒 "9" 素材分流与事件转发——
 * **无锁逻辑**（与 FruitItem 的原版差异是核心钉点）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/warehouse/CubItem.as
 * —— set data :90-119（amountText.text=amount（:93）；
 * materialProxy.setContent(**"9"**,cId)（:94——幼仔恒走动物素材线，
 * 无 FruitItem 的 type=="11"/"9"/"2" 三分支）；lv!=undefined →
 * _levelLabel.text=lv+"级"（:96-99）；**无 isLock 规范化、无 LockIcon
 * 帧逻辑**——类体通篇无 lock 字（幼仔不支持锁定，与 FruitItem 差异：
 * data 带 lock/isLock 键也不消费、不回写）。
 * —— onClick :67-72（ViewEvent(CHILD_CLICK,true)、.data=data、条目
 * 自身 dispatch）。
 * —— onOver :81-88（TIP_SHOW MouseTip；tipArgument=lock||isLock?
 * cName+" 已锁定不能卖出":cName——**提示文案里保留了锁分支**（死代码
 * 面：data 永不带锁态——但判式照译，data 人为带 lock 时后缀照样出））。
 * —— onOut :74-79（TIP_HIDE MouseTip）。
 *
 * 驱动说明：同 FruitItemTest——真 ctor（MaterialLoaderProxy eval 可
 * 构造）+ item.data 触发 setter（stub 期掷）；读回 materialProxy 的
 * _type/_id 通道与 amountText/_levelLabel 文本。
 */
@:access(mc.view.main.window.warehouse.CubItem)
@:access(mc.view.common.MaterialLoaderProxy)
class CubItemTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
	}

	function teardown() {
		env.restoreRecorder();
	}

	function makeItem(payload:Dynamic):CubItem {
		var item = new CubItem();
		item.data = payload;
		return item;
	}

	// 恒 "9" 分流（:94）：type 键缺位也走 "9"——cId 1001
	public function test_setData_always_nine_content() {
		var item = makeItem({cId: 1001, amount: 2});
		Assert.equals("9", item._material._type);
		Assert.equals(1001, item._material._id);
	}

	// 恒 "9" 不看 type（:94——无 type 判式）：data 带 type "11" 也照样
	// "9"——与 FruitItem 的 "11" 卡片支差异
	public function test_setData_ignores_type_key() {
		var item = makeItem({cId: 2001, type: "11", amount: 2});
		Assert.equals("9", item._material._type);
	}

	// 无锁回写（类体通篇无 isLock 规范化——与 FruitItem 四分支差异）：
	// type "11" + isLock 缺位喂入后**不**新增 isLock 键
	public function test_setData_no_isLock_normalization() {
		var payload = {cId: 2001, type: "11", amount: 2};
		makeItem(payload);
		Assert.isFalse(Reflect.hasField(payload, "isLock"));
	}

	// amountText 直写（:93）：amount 2 → "2"
	public function test_setData_amount_text() {
		var item = makeItem({cId: 1001, amount: 2});
		Assert.equals("2", item.amountText.text);
	}

	// lv 标签（:96-99）：lv 5 → "5级"
	public function test_setData_lv_label() {
		var item = makeItem({cId: 1001, amount: 2, lv: 5});
		Assert.equals("5级", item._levelLabel.text);
	}

	// onClick 转发（:67-72）：CHILD_CLICK bubbles=true、data 本体
	public function test_onClick_dispatches_child_click() {
		var payload = {cId: 1001, amount: 2, cName: "小鸡仔"};
		var item = makeItem(payload);
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// onOver 非锁提示（:86）：cName 本体
	public function test_onOver_tip_plain() {
		var item = makeItem({cId: 1001, amount: 2, cName: "小鸡仔"});
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("小鸡仔", tips[0].tipArgument);
	}

	// onOver 锁分支死代码面（:86——判式照译：data 人为带 lock 时后缀
	// 照样出——原版幼仔 data 永不带锁，但判式行为如此）
	public function test_onOver_lock_branch_verbatim() {
		var item = makeItem({cId: 1001, amount: 2, cName: "小鸡仔", lock: 1});
		var tips:Array<TipEvent> = [];
		var listener = function(e:TipEvent) tips.push(e);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, listener);
		item.onOver(null);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, listener);
		Assert.equals(1, tips.length);
		Assert.equals("小鸡仔 已锁定不能卖出", tips[0].tipArgument);
	}
}
