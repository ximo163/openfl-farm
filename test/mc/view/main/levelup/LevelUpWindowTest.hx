package mc.view.main.levelup;

import common.INI;
import mc.control.Command;
import mc.model.MData;
import mc.view.main.levelup.LevelUpModel;
import mc.view.main.levelup.LevelUpWindow;
import openfl.events.Event;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.main.levelup.LevelUpWindow 纯逻辑（issue #90 write-tests，对
 * stub 失败）：升级弹窗的窝棚命中拼块、种子四条件过滤、字号/纵偏三档
 * 与双就绪四态分派。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpWindow.as
 * —— initData :124-149（DEN_UPDATE_INFO.indexOf(level) 先命中拼
 * {isDen:true,level:index+1,addNum:DEN_NUM[index]}——**index+1 不是原
 * level**：牧场 4 级命中 index 2 → level 字段写 3（窝的「可升第 X 级」
 * 是窝自身级数，非牧场级）；DEN miss 才查 SHED 拼 isDen:false；双 miss
 * _denShedInfo 保持 null；末挂 SEED_INFO 监听 + getSeedInfo()——发帖
 * cgi_get_animals（MainCommand.as:632-641 / MainCommand.hx:673-680））。
 * —— __onSeedInfo :156-169（_newSeedsInfo=[] 重置后 for-each 四条件齐
 * 才 push：(!hasOwnProperty("isvip")||isvip!=1) &&
 * (!hasOwnProperty("cType")||cType!=6) && cType!=4 && cLevel==level——
 * 键缺位视同通过前两条件，cType/cLevel 直读无缺位保护（cType 缺位时
 * !=4 真、==level 假——自然滤掉）；末调 checkAllReady）。
 * —— getLevelTxtSize :203-214（<10 返 73、<100 返 55、否则 46——10
 * 本身是 55 档边界钉点）。
 * —— getLevelTxtY :111-122（<10 返 -18、<100 返 0、否则 10）。
 * —— checkAllReady :299-321（**双就绪门** _newSeedsInfo!=null &&
 * _panelClass!=null 缺一不进；种子+窝棚 → shareType 1 DEN_SHED_AND_SEEDS
 * 只种子 → 2 ONLY_SEEDS、只窝棚 → 3 ONLY_DEN_SHED、全无 → 4 ONLY_TEXT；
 * 分派后 createPanel——createPanel 是显示装配面，eval 钉到 shareType
 * 写位为止）。
 *
 * 驱动说明：ctor 直调 initData+initUI（stub 期掷），测试经
 * Type.createEmptyInstance 跳过 ctor、按样本注入 _level/_model 直调
 * 私有面。getSeedInfo 发帖观测 RecordingRequest——initData 末尾的发帖
 * 是行为钉点之一；share 的文案经 JS 侧 fusion2.dialog.share 出口
 * （QQOutlets.available=false 恒不可达——deviations no-qzone-jsapi），
 * 三段文案的正确性无可观测通道，本族不钉（实现-review 逐字比对兜底，
 * 画面/分享串属 CI 与人工 review 面）。
 */
@:access(mc.view.main.levelup.LevelUpWindow)
class LevelUpWindowTest {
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

	function makeWindow(level:Int):LevelUpWindow {
		var win:LevelUpWindow = cast Type.createEmptyInstance(LevelUpWindow);
		win._level = level;
		win._model = cast Type.createEmptyInstance(LevelUpModel);
		return win;
	}

	// initData 窝命中（:126-134——DEN 表 [0,1,4,...]：牧场 4 级 indexOf
	// 命中 index 2 → {isDen:true,level:3,addNum:DEN_NUM[2]=2}——index+1
	// 错位是核心钉点）
	public function test_initData_den_hit_level_plus_one() {
		var win = makeWindow(4);
		win.initData();
		Assert.isTrue(win._denShedInfo.isDen);
		Assert.equals(3, win._denShedInfo.level);
		Assert.equals(2, win._denShedInfo.addNum);
	}

	// initData 棚命中（:135-144——DEN miss 后 SHED：牧场 2 级 SHED index 0
	// → {isDen:false,level:1,addNum:SHED_NUM[0]=3}）
	public function test_initData_shed_hit() {
		var win = makeWindow(2);
		win.initData();
		Assert.isFalse(win._denShedInfo.isDen);
		Assert.equals(1, win._denShedInfo.level);
		Assert.equals(3, win._denShedInfo.addNum);
	}

	// initData DEN 优先序（:126-144——4 级 DEN 命中即返，不再查 SHED；
	// DEN/SHED 表无交集但优先序本身是结构钉点）
	public function test_initData_den_checked_first() {
		var win = makeWindow(1);
		win.initData();
		Assert.isTrue(win._denShedInfo.isDen);
		Assert.equals(2, win._denShedInfo.level);
		Assert.equals(1, win._denShedInfo.addNum);
	}

	// initData 双 miss（:126-144——3 级两表皆无 → _denShedInfo 保持 null
	// 不进 if）
	public function test_initData_double_miss_leaves_null() {
		var win = makeWindow(3);
		win.initData();
		Assert.isNull(win._denShedInfo);
	}

	// initData 末发帖（:147-148——getSeedInfo → cgi_get_animals）
	public function test_initData_posts_get_animals() {
		var win = makeWindow(4);
		win.initData();
		Assert.isTrue(env.rec.postedUrl != null && env.rec.postedUrl.indexOf("cgi_get_animals") >= 0);
	}

	// __onSeedInfo 全条件通过进表（:158-166——cLevel==level 且无 vip/特殊
	// type 的种子进 _newSeedsInfo）
	public function test_onSeedInfo_matching_level_pushed() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [
			{cId: "1001", cName: "鸡", cLevel: 5},
			{cId: "1002", cName: "兔", cLevel: 6}
		];
		win.__onSeedInfo(new Event("x"));
		Assert.equals(1, win._newSeedsInfo.length);
		Assert.equals("1001", win._newSeedsInfo[0].cId);
	}

	// __onSeedInfo isvip==1 滤掉（:161——hasOwnProperty&&值==1 → 第一条件
	// 假）
	public function test_onSeedInfo_vip_filtered() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [{cId: "1001", cLevel: 5, isvip: 1}];
		win.__onSeedInfo(new Event("x"));
		Assert.equals(0, win._newSeedsInfo.length);
	}

	// __onSeedInfo cType==6 滤掉（:162——活动动物型）
	public function test_onSeedInfo_ctype6_filtered() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [{cId: "1001", cLevel: 5, cType: 6}];
		win.__onSeedInfo(new Event("x"));
		Assert.equals(0, win._newSeedsInfo.length);
	}

	// __onSeedInfo cType==4 滤掉（:163——**无 hasOwnProperty 保护**的直读
	// 判式，与 6 的键缺位宽容相异）
	public function test_onSeedInfo_ctype4_filtered() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [{cId: "1001", cLevel: 5, cType: 4}];
		win.__onSeedInfo(new Event("x"));
		Assert.equals(0, win._newSeedsInfo.length);
	}

	// __onSeedInfo 键缺位宽容（:161-162——isvip/cType 键不存在视同通过
	// 前两条件：裸 cLevel 命中样本进表）
	public function test_onSeedInfo_missing_keys_pass() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [{cId: "1001", cLevel: 5}];
		win.__onSeedInfo(new Event("x"));
		Assert.equals(1, win._newSeedsInfo.length);
	}

	// __onSeedInfo 每次重置（:158——_newSeedsInfo=[] 先清后扫：二次触发
	// 不叠加）
	public function test_onSeedInfo_resets_each_time() {
		var win = makeWindow(5);
		var md = MData.getInstance().mainData;
		md.seedInfo = [{cId: "1001", cLevel: 5}];
		win.__onSeedInfo(new Event("x"));
		win.__onSeedInfo(new Event("x"));
		Assert.equals(1, win._newSeedsInfo.length);
	}

	// getLevelTxtSize 三档（:204-213——9→73、10→55（**10 本身是 55 档**
	// 边界钉点）、99→55、100→46）
	public function test_level_txt_size_tiers() {
		Assert.equals(73, makeWindow(9).getLevelTxtSize());
		Assert.equals(55, makeWindow(10).getLevelTxtSize());
		Assert.equals(55, makeWindow(99).getLevelTxtSize());
		Assert.equals(46, makeWindow(100).getLevelTxtSize());
	}

	// getLevelTxtY 三档（:112-121——9→-18、10→0、100→10）
	public function test_level_txt_y_tiers() {
		Assert.equals(-18, makeWindow(9).getLevelTxtY());
		Assert.equals(0, makeWindow(10).getLevelTxtY());
		Assert.equals(10, makeWindow(100).getLevelTxtY());
	}

	// checkAllReady 双就绪门（:300——_panelClass null 时整个 if 体跳过、
	// _shareType 不被覆写。changed for #90 attempt 2（review 驳回点）：
	// createEmptyInstance 实例上 Int 字段缺省是 null 不是 0（lesson #87），
	// 断「门后为 0」在 implement 填身后也永假；改钉「门不写位」——预置
	// 哨兵 99，门跳过时哨兵原样保留，目标平台无关）
	public function test_checkAllReady_gates_on_panel_class() {
		var win = makeWindow(5);
		win._newSeedsInfo = [{cId: "1001"}];
		win._denShedInfo = {isDen: true, level: 1, addNum: 1};
		win._panelClass = null;
		win._shareType = 99;
		win.checkAllReady();
		Assert.equals(99, win._shareType);
	}

	// checkAllReady 四态一（:302-304——种子+窝棚齐 → 1 DEN_SHED_AND_SEEDS）
	public function test_checkAllReady_den_shed_and_seeds() {
		var win = makeWindow(5);
		win._newSeedsInfo = [{cId: "1001"}];
		win._denShedInfo = {isDen: true, level: 1, addNum: 1};
		win._panelClass = {};
		win.checkAllReady();
		Assert.equals(1, win._shareType);
	}

	// checkAllReady 四态二（:305-307——只种子 → 2 ONLY_SEEDS）
	public function test_checkAllReady_only_seeds() {
		var win = makeWindow(5);
		win._newSeedsInfo = [{cId: "1001"}];
		win._denShedInfo = null;
		win._panelClass = {};
		win.checkAllReady();
		Assert.equals(2, win._shareType);
	}

	// checkAllReady 四态三（:308-310——只窝棚 → 3 ONLY_DEN_SHED）
	public function test_checkAllReady_only_den_shed() {
		var win = makeWindow(5);
		win._newSeedsInfo = [];
		win._denShedInfo = {isDen: false, level: 2, addNum: 1};
		win._panelClass = {};
		win.checkAllReady();
		Assert.equals(3, win._shareType);
	}

	// checkAllReady 四态四（:311-313——全无 → 4 ONLY_TEXT）
	public function test_checkAllReady_only_text() {
		var win = makeWindow(5);
		win._newSeedsInfo = [];
		win._denShedInfo = null;
		win._panelClass = {};
		win.checkAllReady();
		Assert.equals(4, win._shareType);
	}
}
