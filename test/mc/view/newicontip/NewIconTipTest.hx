package mc.view.newicontip;

import openfl.display.Sprite;
import openfl.geom.Point;
import mc.view.ViewEvent;
import utest.Assert;

/**
 * mc.view.NewIconTip 纯逻辑（issue #93 write-tests，对 stub 失败）：
 * NewIconTipController.show 的四件载荷装配 → NewIconTipModel.Data
 * setter 的存值与 ViewEvent("NewIconTip") 派发链；gi 单例语义。
 *
 * 期望值出处：
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipController.as
 * —— show :14-23（载荷四键原样打包：newPoint=param1、tipTxt=param2、
 *   tipType=param3、**tartget**=param4——原文键名 tartget 是 target
 *   的拼写错误，写侧读侧同键逐字保留；写入 NewIconTipModel.gi().Data）；
 * legacy/decompiled/Master2_v_142/scripts/mc/view/NewIconTip/NewIconTipModel.as
 * —— gi :17-24（intence——原文拼写非 instance——null 建例、否者
 *   直返同例）；
 * —— set Data :26-32（存 _data 后派 ViewEvent("NewIconTip")、事件
 *   data 载荷**就是入参同对象**）；
 * —— get Data :34-37（直返存值）。
 *
 * 驱动说明：两件都是 EventDispatcher/静态门面、无显示链——真构造直用。
 * intence 单例位 setup/teardown 显式归位（测试间不串）。事件捕获挂
 * gi() 同例。
 */
class NewIconTipTest {
	public function new() {}

	function setup() {
		NewIconTipModel.intence = null;
	}

	function teardown() {
		NewIconTipModel.intence = null;
	}

	// show 载荷四键（:16-21——点位/文案/类型/目标原样透传；tartget 拼写
	// 逐字）
	public function test_show_assembles_payload_verbatim() {
		var point = new Point(30, 40);
		var target = new Sprite();
		NewIconTipController.show(point, "可回收幼仔啦！", "newActivityTip", target);
		var data:Dynamic = NewIconTipModel.gi().Data;
		Assert.notNull(data);
		Assert.same(point, data.newPoint);
		Assert.equals("可回收幼仔啦！", data.tipTxt);
		Assert.equals("newActivityTip", data.tipType);
		Assert.same(target, data.tartget);
		// 原文无 target 键——拼写错误键名是唯一的落点
		Assert.isFalse(Reflect.hasField(data, "target"));
	}

	// show 缺省参（:14——param3/param4 缺省 null 原样进载荷）
	public function test_show_defaults_nulls() {
		NewIconTipController.show(new Point(1, 2), "t");
		var data:Dynamic = NewIconTipModel.gi().Data;
		Assert.isNull(data.tipType);
		Assert.isNull(data.tartget);
	}

	// Data setter 派 ViewEvent（:28-31——类型 "NewIconTip"、事件 data
	// 载荷与写入同对象；NewIconTipLayer 的 newIconTip 监听同名单例
	// 消费同载荷）
	public function test_data_setter_dispatches_view_event_with_same_payload() {
		var model = NewIconTipModel.gi();
		var seen:Array<Dynamic> = [];
		model.addEventListener("NewIconTip", function(e:ViewEvent) seen.push(e.data));
		var payload = {a: 1};
		model.Data = payload;
		Assert.equals(1, seen.length);
		Assert.same(payload, seen[0]);
		// 存读直通（:34-37）
		Assert.same(payload, model.Data);
	}

	// gi 单例（:17-24——两次取同例；intence 预置不重建）
	public function test_gi_returns_same_instance() {
		var a = NewIconTipModel.gi();
		var b = NewIconTipModel.gi();
		Assert.same(a, b);
	}
}
