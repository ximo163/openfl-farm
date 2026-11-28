package mc.view.main.window.shop;

import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import openfl.text.TextField;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.ShopDiyItem 纯逻辑（issue #89 write-tests，对
 * stub 失败）：「装饰」买入窗条目瓦件的事件转发、「已购买」遮罩状态机与
 * set data 空值守卫。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/ShopDiyItem.as
 * —— onClick :63-68（ViewEvent(CHILD_CLICK,true)、.data=data、条目自身
 * dispatch）。
 * —— updateHaveBuyIcon :70-106（true 且未建：建 Sprite 渐变圆角矩形 +
 * 「已购买」TextField（文本 y=8）；已建未上树：addChild 且 y=60；已上树：
 * 无操作不重复加。false 且已上树：removeChild 并置 null；false 未建：
 * 无操作）。
 * —— onOver :143-149（TIP_SHOW、tipType "MouseTip"、tipArgument=
 * data["itemName"]+"\n"+"可得经验："+data["exp"]——:147 双重自赋值
 * `_loc2_.tipArgument = _loc2_.tipArgument =` 是反编译伪影，值不变）。
 * —— onOut :108-113（TIP_HIDE、MouseTip）。
 * —— set data 空值守卫 :117-120（`if(!param1) return;` 在 super.data
 * 之前——null 不入存储位）。
 *
 * 不写用例说明：set data 主面（:122 起）行内 new Loader().load() 拉装饰
 * 图 + MaterialLib.getMaterial("DiyLine") 空注册表返 null addChild 撞
 * Error #2007——eval 不可达（item 分析报告 §3 实证，仓内 stub 类头
 * 「测试钉面」表述与此矛盾，implement 阶段注意）；价格文本 `&lt;font/&gt;`
 * 原版笔误（:130）随该面同堵。
 *
 * 驱动说明：ctor eval 安全直接 new；updateHaveBuyIcon 无素材/单例依赖
 * 全状态机可钉（空实例不需要——ctor 的子件装配不影响遮罩逻辑，但
 * width 在 eval 缺测量面恒 0 也不影响状态迁移断言）。数据经 @:access
 * 直写 _data。AS3 Number 拼字符串——exp 整数无小数点。
 * 显示对象/带环结构的同一性断言用 Assert.equals（引用相等）而非
 * Assert.same：same 是深递归比较，遇 parent-children 环栈溢出
 * （attempt-3 probe 实证）。
 *
 * changed for #89（attempt 3，review 驳回点衍生）：updateHaveBuyIcon 两
 * 用例的 Assert.same(item, _haveBuyIcon.parent) 深递归 parent-children
 * 环栈溢出（对 attempt-1 忠实实现实测 Stack overflow，review 同款对拍
 * 法发现）——改 Assert.equals 引用相等，断言语义（同一实例）不变。
 */
@:access(mc.view.main.window.shop.ShopDiyItem)
@:access(com.minutes.ui.collections.LipiListChild)
class ShopDiyItemTest {
	var env:McCommandEnv;
	var tipEvents:Array<TipEvent>;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		tipEvents = [];
		ViewControl.getInstance().addEventListener(TipEvent.TIP_SHOW, onTip);
		ViewControl.getInstance().addEventListener(TipEvent.TIP_HIDE, onTip);
	}

	function teardown() {
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_SHOW, onTip);
		ViewControl.getInstance().removeEventListener(TipEvent.TIP_HIDE, onTip);
		env.restoreRecorder();
	}

	function onTip(e:TipEvent):Void {
		tipEvents.push(e);
	}

	// onClick（:63-68）：CHILD_CLICK 冒泡 + data 本体
	public function test_onClick_dispatches_child_click_with_data() {
		var payload = {itemId: 321, itemName: "喷泉", exp: 12};
		var item = new ShopDiyItem();
		item._data = payload;
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// onOver（:143-149）：TIP_SHOW + tipArgument 「名称\n可得经验：exp」——
	// exp 12 按 AS3 Number 拼串无小数点
	public function test_onOver_shows_tip_with_name_and_exp() {
		var item = new ShopDiyItem();
		item._data = {itemId: 321, itemName: "喷泉", exp: 12};
		item.onOver(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_SHOW, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
		Assert.equals("喷泉\n可得经验：12", tipEvents[0].tipArgument);
	}

	// onOut（:108-113）：TIP_HIDE + MouseTip
	public function test_onOut_hides_tip() {
		var item = new ShopDiyItem();
		item._data = {itemId: 321, itemName: "喷泉", exp: 12};
		item.onOut(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_HIDE, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
	}

	// updateHaveBuyIcon 建立+上树（:74-99）：true 首次——建遮罩（非 null）
	// 并上树 y=60；遮罩内「已购买」文本在位。parent 同一性用引用相等
	// （Assert.same 深递归 parent-children 环栈溢出，类头注）
	public function test_updateHaveBuyIcon_true_builds_and_attaches() {
		var item = new ShopDiyItem();
		var before = item.numChildren;
		item.updateHaveBuyIcon(true);
		Assert.notNull(item._haveBuyIcon);
		Assert.equals(item, item._haveBuyIcon.parent);
		Assert.floatEquals(60, item._haveBuyIcon.y);
		Assert.equals(before + 1, item.numChildren);
		var txt:TextField = cast item._haveBuyIcon.getChildAt(0);
		Assert.equals("已购买", txt.text);
		Assert.floatEquals(8, txt.y);
	}

	// updateHaveBuyIcon 幂等（:95-99 `!parent` 闸）：已上树再 true——
	// 不重复 addChild（numChildren 不变、同一实例）
	public function test_updateHaveBuyIcon_true_twice_no_duplicate() {
		var item = new ShopDiyItem();
		item.updateHaveBuyIcon(true);
		var icon = item._haveBuyIcon;
		var count = item.numChildren;
		item.updateHaveBuyIcon(true);
		Assert.equals(icon, item._haveBuyIcon);
		Assert.equals(count, item.numChildren);
	}

	// updateHaveBuyIcon 拆除（:101-105）：false 且已上树——removeChild
	// 并把字段置 null
	public function test_updateHaveBuyIcon_false_removes_and_nulls() {
		var item = new ShopDiyItem();
		item.updateHaveBuyIcon(true);
		var count = item.numChildren;
		item.updateHaveBuyIcon(false);
		Assert.isNull(item._haveBuyIcon);
		Assert.equals(count - 1, item.numChildren);
	}

	// updateHaveBuyIcon 空操作（:101 双 Boolean 闸）：false 且从未建——
	// 不抛、子件数不变、字段仍 null
	public function test_updateHaveBuyIcon_false_never_built_noop() {
		var item = new ShopDiyItem();
		var count = item.numChildren;
		item.updateHaveBuyIcon(false);
		Assert.isNull(item._haveBuyIcon);
		Assert.equals(count, item.numChildren);
	}

	// set data 空值守卫（:117-120）：null 早退在 super.data 之前——
	// 存储位保持原值不进 Loader 面
	public function test_set_data_null_guard_keeps_existing() {
		var item = new ShopDiyItem();
		var existing = {itemId: 321, itemName: "喷泉", exp: 12};
		item._data = existing;
		item.set_data(null);
		Assert.same(existing, item._data);
	}
}
