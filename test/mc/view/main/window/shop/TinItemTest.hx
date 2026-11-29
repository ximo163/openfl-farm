package mc.view.main.window.shop;

import mc.control.ViewControl;
import mc.events.TipEvent;
import mc.view.ViewEvent;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.shop.TinItem 纯逻辑（issue #89 write-tests，对 stub
 * 失败）：「道具」买入窗条目瓦件的事件转发——点击冒泡 CHILD_CLICK、
 * 悬停/移出经 ViewControl 派 TipEvent。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/shop/TinItem.as
 * —— onClick :62-67（new ViewEvent(CHILD_CLICK,true)、.data=data、条目
 * 自身 dispatch——冒泡形态，LipiTile2 在容器层收 CHILD_CLICK）。
 * —— onOver :76-82（TipEvent.TIP_SHOW、tipType "MouseTip"、tipArgument
 * =data["n"]+"\n"+data["d"]，经 ViewControl 单例派发）。
 * —— onOut :69-74（TipEvent.TIP_HIDE、tipType "MouseTip"）。
 *
 * 不写用例说明：set data 的三元价格分支（:84-147）每支先构造 MoneyIcon
 * ——MaterialLib 空注册表下 MoneyIcon ctor 撞 addChild(null) Error #2007
 *（MoneyIcon.hx PORT-NOTE，MaterialFakes 无 GoldIcon/QB 假面），三分支
 * 同崩无法区分；t==106/tp==1 分支行内 new Loader().load() eval 无应用
 * 实例必崩；t==10&&appid==353 武器分支喂 WildMaterialLoaderProxy
 *（activities 永久 stub）——全部跨阶段不可区分，本家族窗口测试同惯例
 * 跳过 set data 面。
 *
 * 驱动说明：ctor 是 eval 安全的（TextField/Shape/MaterialProxy 皆真构造，
 * item 分析报告实证）——直接 new；数据经 @:access 直写 LipiListChild
 * 存储位 _data 绕过 set_data 素材面。MouseEvent 参数未被使用，null 直传。
 * TipEvent 经 ViewControl 单例监听捕获——tipType/tipArgument 是访问器，
 * 必须强类型读（eval Dynamic 反射只见物理字段，McCommandEnv 同注）。
 */
@:access(mc.view.main.window.shop.TinItem)
@:access(com.minutes.ui.collections.LipiListChild)
class TinItemTest {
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

	function makeItem(data:Dynamic):TinItem {
		var item = new TinItem();
		item._data = data;
		return item;
	}

	// onClick（:62-67）：条目自身派发 CHILD_CLICK、bubbles=true、data 即
	// 条目数据本体——经条目级监听捕获
	public function test_onClick_dispatches_child_click_with_data() {
		var payload = {id: 60, n: "罐头", d: "desc"};
		var item = makeItem(payload);
		var captured:Array<ViewEvent> = [];
		item.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) captured.push(e));
		item.onClick(null);
		Assert.equals(1, captured.length);
		Assert.same(payload, captured[0].data);
		Assert.isTrue(captured[0].bubbles);
	}

	// onOver（:76-82）：TIP_SHOW + tipType MouseTip + tipArgument 拼
	// 名称\n描述
	public function test_onOver_shows_tip_with_name_and_desc() {
		var item = makeItem({id: 60, n: "罐头", d: "美味罐头"});
		item.onOver(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_SHOW, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
		Assert.equals("罐头\n美味罐头", tipEvents[0].tipArgument);
	}

	// onOut（:69-74）：TIP_HIDE + tipType MouseTip
	public function test_onOut_hides_tip() {
		var item = makeItem({id: 60, n: "罐头", d: "desc"});
		item.onOut(null);
		Assert.equals(1, tipEvents.length);
		Assert.equals(TipEvent.TIP_HIDE, tipEvents[0].type);
		Assert.equals("MouseTip", tipEvents[0].tipType);
	}
}
