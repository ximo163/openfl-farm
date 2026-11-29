package mc.view.main.window.diy;

import mc.view.main.window.diy.DiyTile;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.window.diy.DiyTile 纯逻辑（issue #90 write-tests，对
 * stub 失败）：「装饰」页签的当前装扮选择与已购列表过滤——**空滤回落
 * 是与 WarehouseCubsTile 相反的原版行为，核心钉点**。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/diy/DiyTile.as
 * —— currentDiy :72-97（for-in 扫 _data 取**首个 status==1** 项喂
 * CurrentDiy.data=[item] 并 break——多项 status==1 只取首；该项
 * hasOwnProperty("yellowtype") 时：yellowtype>=1 → setLVDiy(true)、
 * 否则（0 或负）→ setLVDiy(false)；**yellowtype 键缺位时不调
 * setLVDiy**——三分支互斥；无 status==1 项时 CurrentDiy.data 不喂）。
 * —— myDiy :30-52（for-in 扫 _data 集 **yellowtype 键在且==0** 的项
 * ——键缺位的项不进收集列；**_loc1_.length==0 时 _loc1_=this._data
 * 回落全列**——与 WarehouseCubsTile 的 type==9 过滤无回落相反；喂
 * MyDiy.data）。
 * —— dataList setter :65-70（tile.removeAll()+_data 记位+init()——
 * get dataList 读 _data 本体）。
 *
 * 驱动说明：ctor 是显示装配面（stub 期掷），测试经
 * Type.createEmptyInstance 跳过 ctor 后 @:access 注入 tile（真
 * LipiBox 或空实例）——直调 currentDiy()/myDiy() 两个私有段。
 * CurrentDiy/MyDiy 是真 ctor 会掷 stub 的类——观测面用替换：在
 * currentDiy() 内部 `new CurrentDiy()` 的产出落 _currentDiy，断言
 * 读 _currentDiy.data（充真身后 data setter 喂 tile.dataList 并记
 * _data，getter 可读回）；setLVDiy 的调用面以 DiySubscript 素材
 * addChild/removeChild 为观测——eval 无素材库时素材 null，该面归
 * CI 画面比对；write-tests 钉 data 选择与过滤两个纯逻辑面。
 */
@:access(mc.view.main.window.diy.DiyTile)
class DiyTileTest {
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

	function makeTile(list:Array<Dynamic>):DiyTile {
		var t:DiyTile = cast Type.createEmptyInstance(DiyTile);
		t.tile = Type.createEmptyInstance(com.minutes.ui.collections.LipiBox);
		t._data = list;
		return t;
	}

	// currentDiy 首个 status==1（:79-88）：两项 status==1 只取首——
	// 数组序首项 itemId 11 进 CurrentDiy.data
	public function test_currentDiy_first_status_one_wins() {
		var t = makeTile([
			{itemId: 11, status: 1},
			{itemId: 22, status: 1},
			{itemId: 33, status: 0}
		]);
		t.currentDiy();
		Assert.equals(1, t._currentDiy.data.length);
		Assert.equals(11, Reflect.field(t._currentDiy.data[0], "itemId"));
	}

	// currentDiy 无 status==1（:79-95——无匹配则 data 不喂）：全 status 0
	// → CurrentDiy.data 仍 null/空（未写位）
	public function test_currentDiy_no_status_one_feeds_nothing() {
		var t = makeTile([
			{itemId: 11, status: 0},
			{itemId: 22, status: 0}
		]);
		t.currentDiy();
		Assert.isTrue(t._currentDiy.data == null || t._currentDiy.data.length == 0);
	}

	// currentDiy yellowtype>=1 → setLVDiy(true)（:84-88）：角标挂出——
	// DiySubscript 子件在显示列表（eval 素材缺位时素材 null 则不挂——
	// 观测以 setLVDiy(true) 的调用后果为准：_diySubscript 非 null 或
	// numChildren 增——素材闸内具体归实现，本测试钉 true 支不掷且
	// data 喂入正确）
	public function test_currentDiy_yellowtype_gte1_lv_true() {
		var t = makeTile([{itemId: 11, status: 1, yellowtype: 2}]);
		t.currentDiy();
		Assert.equals(1, t._currentDiy.data.length);
		// setLVDiy(true) 的观测面：_diySubscript 私有位在充真身后被写
		// ——素材缺位容忍 PORT-NOTE 同 getFloatTip（eval 无库时为 null，
		// 该支的视觉面归 CI 画面比对）；此处断调用不掷+数据面
		Assert.notNull(t._currentDiy);
	}

	// currentDiy yellowtype 缺位不调 setLVDiy（:83-91——hasOwnProperty
	// 门内才有两分支）：无 yellowtype 键 → 调用面跳过——断言 data 喂入
	// 且整个 currentDiy 不掷（缺位支的真钉是「setLVDiy 未被调」，实现
	// 后可用调用计数验证；write-tests 先钉数据面与分支存活）
	public function test_currentDiy_no_yellowtype_key() {
		var t = makeTile([{itemId: 11, status: 1}]);
		t.currentDiy();
		Assert.equals(11, Reflect.field(t._currentDiy.data[0], "itemId"));
	}

	// currentDiy yellowtype==0 → setLVDiy(false)（:88-90）：false 支——
	// 同上以数据面+不掷为钉
	public function test_currentDiy_yellowtype_zero_lv_false() {
		var t = makeTile([{itemId: 11, status: 1, yellowtype: 0}]);
		t.currentDiy();
		Assert.equals(1, t._currentDiy.data.length);
	}

	// myDiy yellowtype==0 过滤（:37-43）：键在且==0 才进——yellowtype 1
	// 与键缺位都不进
	public function test_myDiy_filters_yellowtype_zero() {
		var t = makeTile([
			{itemId: 11, yellowtype: 0},
			{itemId: 22, yellowtype: 1},
			{itemId: 33}
		]);
		t.myDiy();
		Assert.equals(1, t._myDiy.data.length);
		Assert.equals(11, Reflect.field(t._myDiy.data[0], "itemId"));
	}

	// myDiy 空滤回落全列（:45-48——核心差异钉）：无 yellowtype==0 项时
	// 回落 _data 全列——与 WarehouseCubsTile 无回落相反：全 yellowtype 1
	// 的输入喂出全列 2 项
	public function test_myDiy_empty_filter_falls_back_to_full() {
		var t = makeTile([
			{itemId: 11, yellowtype: 1},
			{itemId: 22, yellowtype: 2}
		]);
		t.myDiy();
		Assert.equals(2, t._myDiy.data.length);
	}

	// myDiy 键缺位不进收集列（:38-42 hasOwnProperty 门）：全键缺位 →
	// 收集列空 → 回落全列 2 项（回落与过滤的叠加面）
	public function test_myDiy_missing_keys_also_fall_back() {
		var t = makeTile([
			{itemId: 11},
			{itemId: 22}
		]);
		t.myDiy();
		Assert.equals(2, t._myDiy.data.length);
	}

	// dataList 记位（:66-69）：setter 后 get dataList 读回本体
	public function test_dataList_roundtrip() {
		var t = makeTile(null);
		var arr:Array<Dynamic> = [{itemId: 11, status: 1}];
		t.dataList = arr;
		Assert.same(arr, t.dataList);
	}
}
