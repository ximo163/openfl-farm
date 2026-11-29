package mc.view.main.window.diy;

import mc.view.ViewEvent;
import mc.view.main.window.diy.diy.MyDiy;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.diy.MyDiy 纯逻辑（issue #90 write-tests，对
 * stub 失败）：「已购买装饰」段的点击派单、行高公式与跳转商店链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/Diy/MyDiy.as
 * —— tileChildClick :36-42（param1.data["status"]!=1 → mainCommand
 * .activeItem(itemId)——发帖 {itemId}→"cgi_active_item"（MainCommand.as:
 * 3080-3084）；status==1（当前装扮中）不派单——**只有不等号分支**）。
 * —— set data :76-86（tile.dataList=param1；_data 非空先 splice(0) 清空；
 * _data=tile.dataList 记位；**tile.height=Math.ceil(_data.length/2)*175**
 * ——双列行高：3 项 → ceil(1.5)=2 行 → 350，4 项 → 350 上 2 行同高，
 * 5 项 → ceil(2.5)=3 → 525）。
 * —— openShopWindow :60-64（WControl.openForName("shop",{tabSelected:3})
 * + setTimeout(WControl.closeForName,0,"diy")——开窗事件的 name/arg
 * 钉，关窗是 0ms 延时异步面 write-tests 不钉）。
 * —— init :48-53（DiyData.getInstance().currentDiy=**false**——与
 * CurrentDiy 写 true 互斥；构造即写）。
 *
 * 驱动说明：ctor 是显示装配面（stub 期掷），测试经
 * Type.createEmptyInstance 跳过 ctor 后 @:access 注入 tile（LipiTile2
 * 空实例——dataList/height 裸写位可读回）。发帖观测 RecordingRequest；
 * 开窗观测 captureViewControl。
 */
@:access(mc.view.main.window.diy.diy.MyDiy)
class MyDiyTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.releaseViewControl();
		env.restoreRecorder();
	}

	function makeDiy():MyDiy {
		var d:MyDiy = cast Type.createEmptyInstance(MyDiy);
		d.tile = cast Type.createEmptyInstance(com.minutes.ui.collections.LipiTile2);
		return d;
	}

	function clickEvent(data:Dynamic):ViewEvent {
		var e = new ViewEvent(ViewEvent.CHILD_CLICK);
		e.data = data;
		return e;
	}

	// tileChildClick status!=1 派单（:38-40）：status 0 → activeItem 发帖
	// cgi_active_item {itemId:7}（MainCommand.as:3080-3084）
	public function test_tileChildClick_inactive_posts_active_item() {
		var d = makeDiy();
		d.tileChildClick(clickEvent({itemId: 7, status: 0}));
		Assert.equals("cgi_active_item", env.rec.postedUrl);
		Assert.equals(7, Reflect.field(env.rec.postedValue, "itemId"));
	}

	// tileChildClick status==1 不派单（:38 `!=` 判式）：当前装扮中的
	// 项点击静默——零帖
	public function test_tileChildClick_status_one_silent() {
		var d = makeDiy();
		d.tileChildClick(clickEvent({itemId: 7, status: 1}));
		Assert.equals(0, env.rec.postCount);
	}

	// set data 行高公式（:83——Math.ceil(len/2)*175）：3 项 → ceil(1.5)
	// =2 → 350
	public function test_setData_height_three_items() {
		var d = makeDiy();
		d.data = [{itemId: 1}, {itemId: 2}, {itemId: 3}];
		Assert.floatEquals(350, d.tile.height);
	}

	// 行高偶数（:83）：4 项 → 2 行 → 350
	public function test_setData_height_four_items() {
		var d = makeDiy();
		d.data = [{itemId: 1}, {itemId: 2}, {itemId: 3}, {itemId: 4}];
		Assert.floatEquals(350, d.tile.height);
	}

	// 行高五项（:83）：5 项 → ceil(2.5)=3 → 525
	public function test_setData_height_five_items() {
		var d = makeDiy();
		d.data = [{itemId: 1}, {itemId: 2}, {itemId: 3}, {itemId: 4}, {itemId: 5}];
		Assert.floatEquals(525, d.tile.height);
	}

	// 行高单项（:83）：1 项 → ceil(0.5)=1 → 175
	public function test_setData_height_one_item() {
		var d = makeDiy();
		d.data = [{itemId: 1}];
		Assert.floatEquals(175, d.tile.height);
	}

	// set data 记位（:80-82）：get data 读回 tile.dataList 内容（喂入
	// 本体——空 LipiTile2 的 dataList 直写直读）
	public function test_setData_data_roundtrip() {
		var d = makeDiy();
		var arr:Array<Dynamic> = [{itemId: 1}];
		d.data = arr;
		Assert.same(arr, d.data);
	}

	// openShopWindow 开窗形（:61）：name "shop" + arg {tabSelected:3}
	public function test_openShopWindow_opens_shop_tab3() {
		var d = makeDiy();
		d.openShopWindow(null);
		var found = false;
		for (e in env.windowEvents) {
			if (e.name == "shop") {
				found = true;
				Assert.equals(3, Reflect.field(e.arg, "tabSelected"));
			}
		}
		Assert.isTrue(found);
	}

	// init 静态互斥面（:50——构造即写 DiyData.currentDiy=false）：
	// CurrentDiy/MyDiy 互斥写——本测试锚 false 侧（true 侧在
	// CurrentDiy 测试）；createEmptyInstance 不跑 init，改由直调
	// init 验证——私有 init 钉写入面
	public function test_init_writes_currentDiy_false() {
		mc.model.DiyData.getInstance().currentDiy = true;
		var d = makeDiy();
		d.init();
		Assert.isFalse(mc.model.DiyData.getInstance().currentDiy);
	}
}
