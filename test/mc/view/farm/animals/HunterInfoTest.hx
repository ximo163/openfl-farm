package mc.view.farm.animals;

import common.LocalData;
import mc.model.MData;
import mc.view.farm.animals.HunterInfo;
import openfl.display.Sprite;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.animals.HunterInfo 纯逻辑（issue #91 write-tests，对
 * stub 失败）：猎人悬停提示的工资倒计时 html 拼装与上抬定位。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/HunterInfo.as
 * —— data setter :68-110（`t/3600 >= 1` →
 *   `"<font color='#FF6600'><b>"+int(t/24)+"</b></font> 天
 *   <font color='#FF6600'><b>"+int(t%24)+"</b></font> 小时"` :78-81——
 *   **t 是小时数**（mainData.hunter.t/3600）、int() 向零截断；
 *   <1 → `"小于<font color='#FF6600'><b>1</b></font>小时"` :83-84；
 *   t>0 → "工作"、否则 `"<font color='#FF6600'>罢工</font>"` :86-92；
 *   全串 `name+"<br>剩余工资可维持时间：<br>"+段+"<br>状态："+态`
 *   :94 落 pInfo.info.htmlText）；
 * —— mX/mY :112-122（x=param1 原值；y=param1-70 上抬 70——比
 *   AnimalInfo 的 -30/ProductInfo 的 -50 更深是族内不对称钉点）；
 * —— 定位 :73-74（x/y 减 scrollRect 滚动位）。
 *
 * 驱动说明：ctor 取 MData 单例（:36-37——无显示依赖）可直接 new，
 * 但 data setter 内 addProductInfo 依赖 ProductInfo 素材（:49）——
 * MaterialFakes 无此假面，实现侧getMaterial 返 null 时 pInfo 空引
 * 用炸点属素材链；测试以 test root 的 ProductInfo 假面补齐（同
 * SuccessIcon 先例——eval 编译表锚入）。pInfo.info 是 MovieClip
 * 动态子件——素材假面挂 TextField 子件名 "info" 经 getChildByName
 * 通路。hunter 样本经 MData.mainData.hunter 注入。data setter
 * 还起 Loader 网络链（:104-108——eval URLLoader 不出网，仅挂
 * 对象无断言面）。
 */
@:access(mc.view.farm.animals.HunterInfo)
class HunterInfoTest {
	public function new() {}

	function setup() {
		MaterialFakes.install();
		// rollCollection 滚动位归零——定位断言基准
		if (LocalData.rollCollection == null) {
			LocalData.rollCollection = new Sprite();
		}
		LocalData.rollCollection.scrollRect = new openfl.geom.Rectangle(0, 0, 100, 100);
	}

	function teardown() {
		MaterialFakes.reset();
	}

	function setHunter(t:Float, name:String):Dynamic {
		var md = MData.getInstance().mainData;
		var old:Dynamic = md.hunter;
		md.hunter = {t: t, name: name, id: "1"};
		return old;
	}

	function restoreHunter(old:Dynamic):Void {
		// 单例恢复用存下的 old——setHunter(0,"") 会留污染样本在单例
		// 里（review-tests round 1 次要项）
		MData.getInstance().mainData.hunter = old;
	}

	// —— 工资倒计时文案组（:77-94）——

	// t/3600>=1 → 天/小时分段（:80——t=90000s → 25 小时 → int(25/24)
	// =1 天 int(25%24)=1 小时；html 模板逐字）
	public function test_data_full_day_hour_html() {
		var old = setHunter(90000, "猎人");
		var tip = new HunterInfo();
		tip.data = {data: {name: "猎人", id: "1"}, x: 100, y: 100};
		restoreHunter(old);
		var html = cast(shim.As3.childOf(tip.pInfo, "info"), openfl.text.TextField).htmlText;
		Assert.equals("猎人<br>剩余工资可维持时间：<br><font color='#FF6600'><b>1</b></font> 天 <font color='#FF6600'><b>1</b></font> 小时<br>状态：工作", html);
	}

	// t/3600<1 → "小于1小时" 段 + 罢工态（:83-91——t=1800 → 0.5 小时
	// <1；t>0 → 仍是 "工作"……用 t=0 同时钉两分支：小于段 + 罢工）
	public function test_data_less_than_hour_and_strike() {
		var old = setHunter(0, "猎人");
		var tip = new HunterInfo();
		tip.data = {data: {name: "猎人", id: "1"}, x: 100, y: 100};
		restoreHunter(old);
		var html = cast(shim.As3.childOf(tip.pInfo, "info"), openfl.text.TextField).htmlText;
		Assert.equals("猎人<br>剩余工资可维持时间：<br>小于<font color='#FF6600'><b>1</b></font>小时<br>状态：<font color='#FF6600'>罢工</font>", html);
	}

	// 半小时正工资 → 小于段但工作状态（t=1800 → 0.5<1 小时段、
	// t>0 工作——两判式独立是钉点）
	public function test_data_half_hour_working() {
		var old = setHunter(1800, "猎人");
		var tip = new HunterInfo();
		tip.data = {data: {name: "猎人", id: "1"}, x: 100, y: 100};
		restoreHunter(old);
		var html = cast(shim.As3.childOf(tip.pInfo, "info"), openfl.text.TextField).htmlText;
		Assert.equals("猎人<br>剩余工资可维持时间：<br>小于<font color='#FF6600'><b>1</b></font>小时<br>状态：工作", html);
	}

	// —— mX/mY 定位组（:112-122）——

	// mY 上抬 70（y = param1-70——与 AnimalInfo -30/ProductInfo -50
	// 族内不对称）
	public function test_mY_offsets_70() {
		var tip = new HunterInfo();
		tip.mY = 200;
		Assert.equals(130, tip.y);
	}

	// mX 原值落 x
	public function test_mX_direct() {
		var tip = new HunterInfo();
		tip.mX = 55;
		Assert.equals(55, tip.x);
	}
}
