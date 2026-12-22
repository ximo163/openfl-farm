package mc.view.main.levelup;

import common.INI;
import common.MaterialLib;
import mc.control.Command;
import mc.model.MData;
import mc.model.MainData;
import mc.view.main.levelup.DenShedItemRender;
import mc.view.main.levelup.LevelUpModel;
import mc.view.main.levelup.LevelUpWindow;
import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.text.TextField;
import support.AttachCapture;
import support.MaterialFakes;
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
 *
 * ---- issue #300 追加面：ONLY_DEN_SHED 形面板缺位 + 窝棚升级链（真 ctor）----
 *
 * 被测是谁：createPanel 的 denShed 形（shareType 3/1——LevelUpWindow.as
 * :233-297 四态分素材里取 Update.denShedPanel / Update.bigPanel 的两形）。
 * 根因链（issue #300）：Update.denShedPanel 缺壳类 → getMaterial →
 * Type.resolveClass 恒 null → _panelUI null → :251 非空门跳过 → ONLY_DEN_SHED
 * 形面板整块缺位；DEN_SHED_AND_SEEDS 形 denShedHolder 接线构造
 * DenShedItemRender 时其 Update.denShedRender 缺壳 → ctor null 链硬崩。
 * 本窗本体无需改（_panelUI null 门已防崩、:344 起接线已走 afterAttach
 * ——#274 同窗先例），补壳后面板自然出现——本面钉的即「自然出现」。
 *
 * 真 ctor 驱动链（生产时序原样）：ctor initData 挂 SEED_INFO 监听 +
 * getSeedInfo 发帖（MainCommand）→ initUI getClass("Update.bigPanel")
 * 非空即 checkAllReady（_newSeedsInfo 尚 null、门跳过）→ MainData.seedInfo
 * setter 同步派发 SEED_INFO（MainData.as:673-676）→ __onSeedInfo 过滤 →
 * checkAllReady 四态分派 → createPanel。**不直调 __onSeedInfo**：真 ctor
 * 已挂监听，setter 派发 + 直调 = 双 createPanel（登记数恒 2，恰好一次的
 * 面必红）——本类既有 makeWindow 用例无监听、直调是它们唯一通道，两族
 * 驱动面不同、互不影响。
 *
 * eval 壳语义（support/AttachCapture.hx 类头，#274 同款）：假域 +
 * 静态锚让壳类按 @:native 名解析（MaterialFakes 机制），bind 只留痕——
 * 出的空壳就是生产 pending 壳；afterAttach 的 AttachCapture 换装逐字保持
 * eval 立即执行并记录，mark/since 读登记、注入具名子件后重放捕获 fn 即
 * attach 仿真。修复前红因逐测试注释（缺壳期 getMaterial 对 stub ctor 的
 * not implemented 抛错或恒 null 均红；DEN_SHED_AND_SEEDS 形的 render
 * ctor 缺壳硬崩红在重放步）。
 */
@:access(mc.view.main.levelup.LevelUpWindow)
@:access(mc.view.main.levelup.DenShedItemRender)
class LevelUpWindowTest {
	// 真 ctor 链要按名解析的壳类 eval 编译表锚（issue #300）：root 包符号类
	// 零静态引用不进编译表，Type.resolveClass 恒 null（module.levelup.
	// LevelUpWindowTest.updateSymbols 同款机制）。UpdateBigPanel 供 initUI
	// getClass("Update.bigPanel")（LevelUpWindow.as:280——RSLLoader 等待闸被
	// 壳短路的前提）；UpdateDenShedPanel 是本单补的缺壳；UpdateDenShedRender
	// 供 denShedHolder 接线里构造的 DenShedItemRender（DenShedItemRenderTest
	// 亦锚，双锚防拆类漏锚）。
	static var denShedChainSymbols:Array<Class<Dynamic>> = [UpdateBigPanel, UpdateDenShedPanel, UpdateDenShedRender];

	var env:McCommandEnv;

	// 真 ctor 窗回收清单（issue #300）：mainData 单例跨用例共享、#88 惯例不
	// 重置单例本体——initData 挂上的 SEED_INFO 监听不随测试实例走，teardown
	// 不摘则泄漏窗随后续任何 seedInfo 写位重跑 checkAllReady→createPanel→
	// WControl.open，幽灵 OPEN 派发污染 ViewControl 捕获面（eval 的
	// EventDispatcher 不回收弱引用监听——McCommandEnv.releaseViewControl
	// 同款 removeEventListener 手法）
	var realWins:Array<LevelUpWindow> = [];

	public function new() {}

	function setup() {
		if (denShedChainSymbols.length != 3) {
			throw "anchor drift";
		}
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		// MaterialLib 假域注入（#300 真 ctor 链的面板壳解析面；既有
		// makeWindow 用例不经 getMaterial——四态用例 createPanel 的素材面
		// null 直出改走壳解析，shareType 写位先行落位、断言面不变）
		MaterialFakes.install();
	}

	function teardown() {
		for (w in realWins) {
			MData.getInstance().mainData.removeEventListener(MainData.SEED_INFO, w.__onSeedInfo);
		}
		realWins = [];
		env.restoreRecorder();
		MaterialFakes.reset();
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

	// ---- issue #300：ONLY_DEN_SHED 形面板缺位 + 窝棚升级链（真 ctor）----

	// 真 ctor + seedInfo setter 驱动（生产链原样，见类头）。mark 由调用方
	// 在构造前取——since(mark) 过滤 target 即本窗面板壳的全部 afterAttach 登记。
	// 窗记入 realWins 供 teardown 摘 SEED_INFO 监听（见字段注）
	function newRealWindow(level:Int, seeds:Array<Dynamic>):LevelUpWindow {
		var win = new LevelUpWindow(level, cast Type.createEmptyInstance(LevelUpModel));
		realWins.push(win);
		// MainData.seedInfo setter 同步派发 SEED_INFO（MainData.as:673-676），
		// ctor initData 已挂监听（LevelUpWindow.as:147）——不直调 __onSeedInfo
		//（双驱动 = 双 createPanel）
		MData.getInstance().mainData.seedInfo = seeds;
		return win;
	}

	function panelEntries(win:LevelUpWindow, mark:Int):Array<{target:MovieClip, fn:MovieClip->Void}> {
		var panel:MovieClip = cast win._panelUI;
		return [for (e in AttachCapture.since(mark)) if (e.target == panel) e];
	}

	// Update.denShedPanel 符号壳解析（issue #300 根因面）：levelUpUI_v_1
	// 导出表符号（legacy/decompiled/levelUpUI_v_1/symbolclass/symbols.csv:
	// 64;"Update.denShedPanel"），缺壳类时 getMaterial → Type.resolveClass
	// 恒 null → ONLY_DEN_SHED 形 _panelUI 整块缺位。
	// // issue #300（@:native 壳是移植侧符号垫片，src/UpdateBigPanel.hx 同款）
	public function test_den_shed_panel_symbol_resolves() {
		var inst:Dynamic = null;
		try {
			inst = MaterialLib.getInstance().getMaterial("Update.denShedPanel");
		} catch (e:Dynamic) {
			inst = null;
		}
		Assert.notNull(inst, "Update.denShedPanel 壳类按名解析出实例（缺壳即 getMaterial 恒 null——ONLY_DEN_SHED 形面板整块缺位的根因）");
		Assert.isTrue(Std.isOfType(inst, UpdateDenShedPanel), "注册键挂 Update.denShedPanel（@:native 壳——createPanel :258 反射串一字不动）");
	}

	// ONLY_DEN_SHED 形（牧场 1 级：DEN 表命中、种子空——:308-310 分派 3）
	// 真 ctor 全链后面板出现 + 接线登记恰好一次（issue #300 完成标准 3）。
	// 修复前红：缺壳 → getMaterial 恒 null → :251 非空门跳过 → _panelUI
	// null、零登记（面板整块缺位即本单根因面）
	public function test_only_den_shed_panel_appears_and_registers_once() {
		var mark = AttachCapture.mark();
		var win = newRealWindow(1, []);
		Assert.equals(3, win._shareType, "分派 3 ONLY_DEN_SHED（:308-310——level 1 DEN 命中 + 种子空，既有面同款值）");
		Assert.notNull(win._panelUI, "ONLY_DEN_SHED 形面板非空（缺壳即整块缺位——issue #300 根因）");
		Assert.isTrue(Std.isOfType(win._panelUI, UpdateDenShedPanel), "面板是 Update.denShedPanel 壳（@:native 注册键）");
		Assert.isTrue(win.contains(win._panelUI), "面板入窗树（createPanel 末段 addChild 跑完——缺位形走不到这）");
		Assert.equals(1, panelEntries(win, mark).length,
			"面板子件接线经 afterAttach 登记恰好一次（LevelUpWindow.hx:344 先例——零登记=壳态路径接线永不生效；双登记=生产 attach 后双重执行）");
	}

	// ONLY_DEN_SHED attach 重放：levelTxt 写位（:253-254 的接线值在登记时
	// 定型）+ denShedHolder 接线构造 DenShedItemRender——窝棚升级链的硬崩点
	//（缺壳期 render ctor _ui null 后 setData 裸取子件，issue #300）。期望值
	// 出处：getLevelTxtSize :203-214（level 1 <10 → 73）、getLevelTxtY
	// :111-122（<10 → -18）、createDenShedView :126-140（x/y += holder 偏移、
	// addChildAt 压 holder 原层级）。修复前红：denShedPanel 壳缺位（前测）
	// 或 render ctor 缺壳 null 链硬崩——红在面板缺位或重放步
	public function test_only_den_shed_replay_wires_and_constructs_render() {
		var mark = AttachCapture.mark();
		var win = newRealWindow(1, []);
		Assert.notNull(win._panelUI, "面板先行非空（前测同款红因）");
		if (win._panelUI == null) {
			return; // 缺壳红因已记即收口（DenShedItemRenderTest 同款）：续跑只剩 null 上 addChild 的噪声
		}
		var panel:Sprite = win._panelUI;
		var levelTxt = new TextField();
		levelTxt.name = "levelTxt";
		levelTxt.y = 40; // 任意基线——漂移断言以它为参照（#274 农场窗同款）
		panel.addChild(levelTxt);
		var holder = new Sprite();
		holder.name = "denShedHolder";
		holder.x = 10;
		holder.y = 20;
		panel.addChild(holder);
		var entries = panelEntries(win, mark);
		Assert.equals(1, entries.length, "登记先行（前测同款）");
		for (e in entries) {
			e.fn(cast panel); // 生产 attach 冲刷序 fn(cast entry.target) 的 eval 仿真
		}
		Assert.equals("<font size='73'>1</font>", levelTxt.htmlText,
			"attach 重放后 levelTxt htmlText（:253 模板 + getLevelTxtSize :203-214 第一档 73）");
		Assert.equals(22, levelTxt.y,
			"levelTxt.y = 基线 40 - 18（:254 += getLevelTxtY :111-122 第一档——非零漂移强档）");
		var render:DisplayObject = null;
		for (i in 0...panel.numChildren) {
			var c = panel.getChildAt(i);
			if (Std.isOfType(c, DenShedItemRender)) {
				render = c;
			}
		}
		Assert.notNull(render, "denShedHolder 接线构造 DenShedItemRender 入面板（:126-140——缺壳期此步 render ctor null 链硬崩，issue #300 硬崩形态）");
		Assert.equals(10, render.x, "render.x += holder.x（createDenShedView :135——读经类型化通道）");
		Assert.equals(20, render.y, "render.y += holder.y（:136）");
		// 渲染自身接线也走 afterAttach 守卫（DenShedItemRender ctor——issue
		// #300 完成标准 2，守卫不只在独立构造路径有效）
		var renderShell:MovieClip = cast cast(render, DenShedItemRender)._ui;
		Assert.notNull(renderShell, "render 的素材壳非空（Update.denShedRender 解析）");
		Assert.equals(1, [for (e in AttachCapture.since(mark)) if (e.target == renderShell) e].length,
			"render 接线经 afterAttach 登记恰好一次（嵌套构造路径守卫同在）");
	}

	// DEN_SHED_AND_SEEDS 形（牧场 4 级：DEN 命中 + 种子 cLevel 匹配——
	// :302-304 分派 1 → bigPanel，窝棚列表同样触发的形）：bigPanel 壳
	//（UpdateBigPanel 既有壳）+ 重放里 denShedHolder 构造 render、
	// seedsHolder 缺席判空跳过（:344-348 同款留痕惯例——seedsHolder 不注入：
	// SeedItemRender 接线非本单面）。修复前红：面板正常但重放步 render ctor
	// 缺壳 null 链硬崩（Update.denShedRender 缺壳——真壳级联点）
	public function test_den_shed_and_seeds_form_replay_constructs_render() {
		var mark = AttachCapture.mark();
		var win = newRealWindow(4, [{cId: "1001", cLevel: 4}]);
		Assert.equals(1, win._shareType, "分派 1 DEN_SHED_AND_SEEDS（:302-304——level 4 DEN 命中 + 种子匹配，既有面同款值）");
		Assert.notNull(win._panelUI, "bigPanel 壳非空（既有壳——本形红点不在面板）");
		Assert.isTrue(Std.isOfType(win._panelUI, UpdateBigPanel), "面板是 Update.bigPanel（:255——四态分素材的 shareType 1 形）");
		var panel:Sprite = win._panelUI;
		var holder = new Sprite();
		holder.name = "denShedHolder";
		holder.x = 6;
		holder.y = 8;
		panel.addChild(holder);
		var entries = panelEntries(win, mark);
		Assert.equals(1, entries.length, "登记先行（前测同款）");
		for (e in entries) {
			e.fn(cast panel); // seedsHolder 未注入——判空跳过路径（守卫惯例）
		}
		var render:DisplayObject = null;
		for (i in 0...panel.numChildren) {
			var c = panel.getChildAt(i);
			if (Std.isOfType(c, DenShedItemRender)) {
				render = c;
			}
		}
		Assert.notNull(render, "DEN_SHED_AND_SEEDS 形重放构造 DenShedItemRender（窝棚列表同样触发的硬崩点——issue #300）");
		Assert.equals(6, render.x, "render.x += holder.x（createDenShedView :135）");
		Assert.equals(8, render.y, "render.y += holder.y（:136）");
	}
}
