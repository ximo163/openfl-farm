package shim;

import shim.FrameScriptCompensation.FrameScriptAction;
import haxe.Json;
import sys.io.File;
import utest.Assert;

/**
 * 牧场素材帧脚本补偿登记门（issue #249 write-tests 阶段，对实现前
 * 状态失败——登记表此时一条牧场登记都没有）。机制与农场侧
 * FrameScriptCompensationTest 同款：只测纯查表逻辑，接线（嵌套符号 shim
 * 构造器直挂 / SymbolClass.afterAttach）是显示层行为，归 CI
 * web-build/web-smoke 与画面比对。
 *
 * 注入自检语义同 issue #58 完成标准 3：本用例就是那条门——1622 行
 * fixture 逐行钉 (libraryId, symbol, frame, actions) 四元组精确匹配，
 * 人为删掉/改坏任何一条登记，对应行断言即红。
 *
 * 【权威数据】test/fixtures/pasture-frame-scripts.json，逐行 cite 字段是
 * 部署 swf DoABC 构造器登记帧方法体的字节码 op 流原文（提取：
 * tools.FrameScriptAudit 同路 format.abc.Reader + OpReader 全量扫描
 * 1139 个候选 swf，31 种归一化 op 形状逐形状人工识别，零未识别行——
 * 识别规则逐条写在本文件各用例注释）。frame 是 1 基帧号（原版
 * addFrameScript 的 0 基实参 + 1，与 frameN 方法名 N 互证，#58 同约）。
 *
 * 【分流规则】（含不补偿的三类，每类都有出处）：
 * - 空体（OThis OScope ORetVoid）不登记：#58「空体不译」先例
 *   （src/FarmInfoPlus.hx:12-16）。全量提取里牧场域唯一的空体是
 *   mc/farm/hunter/h_10.swf _fla.Timeline_70 frame1。
 * - Security.allowDomain("*")（product/aswf 共 174 行，全在主时间轴
 *   frame1）：沙箱平台原语，非画面行为——deviations.json
 *   allowdomain-noop 条目同族处置，不补偿。主时间轴因此**零登记**，
 *   本测试用负断言钉死（entriesFor(lib, "") 恒 []）。
 * - mc/farm/enemy/mouse.swf 的 7 条实义帧脚本（stop、stop+removeChild、
 *   tipTxt.htmlText）不登记：天灾老鼠在**原版 Master2 全量反编译里零
 *   消费点**（无 getModule2Url("mouse") 调用点、无 Enemy_* 符号引用，
 *   仅 ToolData.Enemy_TOTAL 声明常量无人赋值、FarmData.ENEMY_CHANGE
 *   事件常量无人派发——发行版死功能），原版行为推不出补偿对象，
 *   不虚造（#58 表头「未被构造的符号无补偿通道需求」同约）。
 *   负断言钉死。
 * - mc/submodule 16 件不登记：816 个 class 级实义方法（非时间轴脚本），
 *   属 issue 警告的 main_swfs 收编裁决对象，不硬补偿。
 *
 * 【形状 → 原语映射】（op 流出处即各行 cite；新原语的枚举定义与逐形
 * 字节码出处注释在 src/shim/FrameScriptCompensation.hx）：
 * - stop() 独句 → [Stop]（全族 700+ 行最大宗）。
 * - parent.dispatchEvent(new Event("mov"/"stop"))（含 OJump 守卫形）
 *   → [DispatchEventOnParent(...)]：嵌套符号播放时 parent 恒是
 *   Animal_NNNN_D 实例，守卫恒真折叠；Animal.hx:467-468 在 _animalMC
 *   上监听这两串（事件不冒泡、监听就在父实例上，dispatch 目标即父）。
 * - gotoAndPlay(OInt N) → [GotoAndPlayFrame(N)]（数值重载不与标签形
 *   GotoAndPlay 合并）。
 * - stop();trace("stop") → [Stop, TraceLiteral("stop")]。
 * - p.num.text = "X" + num（OGetLex 形与 OThis 形两态）→ [ProductNumText]。
 * - gotoAndPlay(Math.floor(Math.random()*70)) 与 int() 变体 →
 *   [GotoAndPlayRandom(70)]（int/floor 在 random()*70 ∈ [0,70) 正域
 *   逐值等价）。
 * - stop();dispatchEvent(new Event("end"/"hit")) → [Stop, DispatchEvent(...)]；
 *   无 stop 的裸 dispatchEvent → [DispatchEvent(...)]；upgrade frame114 的
 *   Event.COMPLETE 常量引用 → DispatchEvent("complete")（常量串值）。
 * - stop();if(parent!=null)parent.dispatchEvent(...) →
 *   [Stop, DispatchEventOnParent(...)]。
 * - if(parent!=null)parent.removeChild(this)（含前置 stop）→ [RemoveSelf]
 *   / [Stop, RemoveSelf]，FishWave 先例同款。
 * - tou 部件链（SetProp(visible) 0/1 与 gotoAndStop 调用段）→
 *   SetNestedVisible(child, v!=0) / NestedGotoAndStop(child, n) 按序。
 * - wildanimal stand 族 frame1：stop() + ROLL_OVER/ROLL_OUT 双监听，
 *   handler 类方法体已逐字提取核实为 gotoAndStop(2)/(1) 单行
 *   （提取：format.abc 直解，4 件×2 handler 全同文）→
 *   [Stop, AddEventListener("rollOver",[GotoAndStop(2)]),
 *    AddEventListener("rollOut",[GotoAndStop(1)])]。
 * - WildMaoPaoFlag frame1 talkInfo=""（OInitProp）→ [InitSelfProp]；
 *   frame24 infoTxt.text=talkInfo;stop() → [SetText(...), Stop]
 *   （farmui_full MaoPaoFlag 同形同义）。
 */
class PastureFrameScriptCompensationTest {
	public function new() {}

	// fixture 只读一次（sys.io 在 eval 可用，SeedMaterialLibrariesTest 先例）
	static function loadRows():Array<Dynamic> {
		var doc:Dynamic = Json.parse(File.getContent("test/fixtures/pasture-frame-scripts.json"));
		return cast doc.rows;
	}

	// FrameScriptAction → 规范串，与 fixture actions 字段逐字比对。
	// 生成器（一次性脚本，行内 cite 有 op 流原文）与测试共用同一套拼写
	// 是刻意的：串形态只承载「同一性」语义，行为的正确性由 fixture 行
	// 的 cite（字节码原文）与本文件注释的人读核验保证。
	static function actionString(a:FrameScriptAction):String {
		return switch (a) {
			case Stop: "Stop";
			case DispatchEvent(n): 'DispatchEvent("$n")';
			case SetText(t, p): 'SetText("$t","$p")';
			case GotoAndPlay(l): 'GotoAndPlay("$l")';
			case GotoAndStop(f): 'GotoAndStop($f)';
			case RemoveSelf: "RemoveSelf";
			case AddClickListener(c, acts): 'AddClickListener("$c",[${actionsString(acts)}])';
			case GotoAndPlayFrame(f): 'GotoAndPlayFrame($f)';
			case DispatchEventOnParent(n): 'DispatchEventOnParent("$n")';
			case ProductNumText: "ProductNumText";
			case SetNestedVisible(c, v): 'SetNestedVisible("$c",$v)';
			case NestedGotoAndStop(c, f): 'NestedGotoAndStop("$c",$f)';
			case TraceLiteral(t): 'TraceLiteral("$t")';
			case GotoAndPlayRandom(b): 'GotoAndPlayRandom($b)';
			case InitSelfProp(p, v): 'InitSelfProp("$p","$v")';
			case AddEventListener(n, acts): 'AddEventListener("$n",[${actionsString(acts)}])';
		}
	}

	static function actionsString(arr:Array<FrameScriptAction>):String {
		return [for (a in arr) actionString(a)].join(",");
	}

	// ---- 表 0：fixture 完整性（红 = 权威数据本身坏了，不是实现问题） ----

	public function test_fixture_has_1622_rows_with_unique_keys() {
		var rows = loadRows();
		// 行数出处：DoABC 全量提取 1139 个候选 swf（issue #249 普查域），
		// 分流后实义且应补偿 1622 行（生成统计：product 590 / aswf 955 /
		// intel 6 / hunter 1 / wild 素材 55 / updateDen×2 11 / upgrade 4；
		// 空体 1 行跳过、allowDomain 174 行分流、submodule/enemy/diy/死件
		// 全族不取）
		Assert.equals(1622, rows.length, "fixture 行数（生成器分流统计，见类头）");
		var seen = new Map<String, Bool>();
		var dup:Array<String> = [];
		for (r in rows) {
			var key = r.libraryId + "|" + r.symbol + "|" + r.frame;
			if (seen.exists(key)) {
				dup.push(key);
			}
			seen.set(key, true);
		}
		Assert.equals(0, dup.length, "(库,符号,帧) 键不得重复：" + dup.slice(0, 5).join("、"));
	}

	// ---- 门 1（主门）：每行 fixture 在登记表里有精确匹配 ----

	public function test_every_fixture_row_is_registered_exactly() {
		var rows = loadRows();
		// 按 (lib, symbol) 分组，entriesFor 一组只查一次
		var groups = new Map<String, Array<Dynamic>>();
		for (r in rows) {
			var k = r.libraryId + "|" + r.symbol;
			if (!groups.exists(k)) {
				groups.set(k, []);
			}
			groups.get(k).push(r);
		}
		var missing:Array<String> = [];
		var mismatch:Array<String> = [];
		var countMismatch:Array<String> = [];
		for (k in groups.keys()) {
			var rs = groups.get(k);
			var entries = FrameScriptCompensation.entriesFor(rs[0].libraryId, rs[0].symbol);
			// 行数相等：fixture 覆盖了该符号全部应补偿帧（提取是全量的，
			// 多登记 = 虚造，少登记 = 漏补，两侧都是红）
			if (entries.length != rs.length) {
				countMismatch.push('${rs[0].libraryId}:${rs[0].symbol}（fixture ${rs.length} 行 / 登记 ${entries.length} 条）');
			}
			for (r in rs) {
				var hit = [for (e in entries) if (e.frame == (r.frame:Int)) e];
				if (hit.length == 0) {
					missing.push('${r.libraryId}:${r.symbol} frame${r.frame}');
					continue;
				}
				var got = [for (a in hit[0].actions) actionString(a)];
				var want:Array<String> = cast r.actions;
				if (got.join("|") != want.join("|")) {
					mismatch.push('${r.libraryId}:${r.symbol} frame${r.frame}：登记 [${got.join(",")}] ≠ fixture [${want.join(",")}]');
				}
			}
		}
		var head = function(arr:Array<String>):String {
			return arr.slice(0, 5).join("；") + (arr.length > 5 ? ' 等（共 ${arr.length} 条）' : "");
		};
		Assert.equals(0, missing.length, "登记表缺行（删一条补偿此处即红，#58 完成标准 3 同款）：" + head(missing));
		Assert.equals(0, mismatch.length, "登记动作序列与字节码不符：" + head(mismatch));
		Assert.equals(0, countMismatch.length, "符号级登记条数与 fixture 行数不符（多登记=虚造/少登记=漏补）：" + head(countMismatch));
	}

	// ---- 门 2：行为关键行抽查（人读锚点，标注字节码与消费点出处） ----

	public function test_animal_mov_stop_events_drive_animal_state_machine() {
		// a1002_0.swf DoABC：a1002_0_fla.t_2 frame5 =
		// parent.dispatchEvent(new Event("mov"))（带 if(parent!=null) 守卫
		// 形：OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent)
		// OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1)
		// OCallPropVoid(dispatchEvent,1) ORetVoid）。消费点：
		// mc/view/farm/animals/Animal.hx:467-468 在 _animalMC 上监听
		// "mov"/"stop" 驱动 beginMovEvent/stopMovEvent——缺这两条补偿，
		// 牧场动物播完走/停段不回报，状态机冻住（原版行为级故障）。
		var mov = FrameScriptCompensation.entriesFor("a1002_0", "a1002_0_fla.t_2");
		var has5 = [for (e in mov) if (e.frame == 5 && actionsString(e.actions) == 'DispatchEventOnParent("mov")') e];
		Assert.equals(1, has5.length, "t_2 frame5：parent 自报 mov（Animal.hx:467 监听链）");
	}

	public function test_product_numtext_and_stop_frames() {
		// p1001.swf DoABC：Product1001 frame1 = stop()、frame2 =
		// p.num.text = "X" + num（OThis OScope OGetLex(p) OGetProp(num)
		// OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid——
		// OOp 位置在串与 num 之间即拼接）。消费点 mc/view/farm/land/
		// ProductContainer.hx：num setter 写 ClipProps 侧表 + play/stop
		// 直传 content——frame1 不 stop 播放头会越帧空转，frame2 不补
		// 件数文本永不落上。
		var entries = FrameScriptCompensation.entriesFor("p1001", "Product1001");
		var f1 = [for (e in entries) if (e.frame == 1 && actionsString(e.actions) == "Stop") e];
		var f2 = [for (e in entries) if (e.frame == 2 && actionsString(e.actions) == "ProductNumText") e];
		Assert.equals(1, f1.length, "Product1001 frame1：stop()");
		Assert.equals(1, f2.length, "Product1001 frame2：p.num.text = \"X\" + num");
	}

	public function test_upgrade_completion_chain() {
		// upgrade_v_1.swf DoABC：Upgrade1/Upgrade2 构造器各登记
		// (44,frame45) 与 (113,frame114)；frame45 = stop() 独句，
		// frame114 = stop(); dispatchEvent(new Event(Event.COMPLETE))
		// （字节码 OGetLex(Event) OGetProp(COMPLETE) 常量引用，串值
		// "complete"）。消费点 mc/view/farm/AniScene.hx:62
		// getMaterial("Upgrade"+level)——升级动画不自报 complete，
		// 收尾链断裂。
		for (sym in ["Upgrade1", "Upgrade2"]) {
			var entries = FrameScriptCompensation.entriesFor("upgrade_v_1", sym);
			var f45 = [for (e in entries) if (e.frame == 45 && actionsString(e.actions) == "Stop") e];
			var f114 = [
				for (e in entries)
				if (e.frame == 114 && e.actions.length == 2 && actionString(e.actions[0]) == "Stop"
					&& actionString(e.actions[1]) == 'DispatchEvent("complete")') e
			];
			Assert.equals(1, f45.length, '$sym frame45：stop()');
			Assert.equals(1, f114.length, '$sym frame114：stop();dispatchEvent(Event.COMPLETE)');
		}
	}

	public function test_intel_grass_and_loop() {
		// intel_134.swf DoABC：Grass_134 frame1 = stop()（消费点
		// mc/view/farm/land/GrassCutter.hx:149-154 getMaterial(
		// "Grass_"+userMCBg)）；嵌套 intel_134_fla.Timeline_3 frame82 =
		// gotoAndPlay(2)（OInt(2) 数值形）——回跳循环点缺失则动画只播
		// 一遍后定死末帧。
		var grass = FrameScriptCompensation.entriesFor("intel_134", "Grass_134");
		Assert.equals(1, [for (e in grass) if (e.frame == 1 && actionsString(e.actions) == "Stop") e].length,
			"Grass_134 frame1：stop()");
		var tl = FrameScriptCompensation.entriesFor("intel_134", "intel_134_fla.Timeline_3");
		Assert.equals(1, [for (e in tl) if (e.frame == 82 && actionsString(e.actions) == "GotoAndPlayFrame(2)") e].length,
			"Timeline_3 frame82：gotoAndPlay(2) 回跳循环");
	}

	public function test_weapon_hit_end_events() {
		// weapon4.swf DoABC：Action_Gun_4 frame31 = dispatchEvent(new
		// Event("hit"))（无 stop——命中上报后继续播）、frame60 = stop();
		// dispatchEvent(new Event("end"))。野兽战斗的命中/结束上报链，
		// 消费方在牧场壳批次（#248 收编的 wild.com.scene 族）。
		var entries = FrameScriptCompensation.entriesFor("weapon4", "Action_Gun_4");
		var f31 = [for (e in entries) if (e.frame == 31 && actionsString(e.actions) == 'DispatchEvent("hit")') e];
		var f60 = [
			for (e in entries)
			if (e.frame == 60 && e.actions.length == 2 && actionString(e.actions[0]) == "Stop"
				&& actionString(e.actions[1]) == 'DispatchEvent("end")') e
		];
		Assert.equals(1, f31.length, "Action_Gun_4 frame31：dispatchEvent(hit) 无 stop");
		Assert.equals(1, f60.length, "Action_Gun_4 frame60：stop();dispatchEvent(end)");
	}

	public function test_wildanimal_rollover_stand_states() {
		// wildanimal_2.swf DoABC：wildanimal_2_fla.Timeline_7 frame1 =
		// stop();addEventListener(MouseEvent.ROLL_OVER,onRollOver);
		// addEventListener(MouseEvent.ROLL_OUT,onRollOut)。handler 类方法
		// 体逐字提取（format.abc 直解）：onRollOver = this.gotoAndStop(2)、
		// onRollOut = this.gotoAndStop(1)（4 件 wildanimal×2 handler 全
		// 同文）。MouseEvent.ROLL_OVER/ROLL_OUT 常量串 = "rollOver"/
		// "rollOut"（AS3 常量定义）。悬停态切帧是牧场野兽 stand 件的
		// 原版反馈行为。
		var entries = FrameScriptCompensation.entriesFor("wildanimal_2", "wildanimal_2_fla.Timeline_7");
		var f1 = [for (e in entries) if (e.frame == 1) e];
		Assert.equals(1, f1.length, "Timeline_7 frame1 有登记");
		if (f1.length == 1) {
			Assert.equals('Stop,AddEventListener("rollOver",[GotoAndStop(2)]),AddEventListener("rollOut",[GotoAndStop(1)])',
				actionsString(f1[0].actions), "frame1：stop + 悬停双监听（handler 体 gotoAndStop(2)/(1)）");
		}
	}

	public function test_tou_visibility_chain_verbatim_order() {
		// a1501_1.swf DoABC：a1501_1_fla.Timeline_21 frame1 = 9 段
		// tou.<child>.visible = 0 链（flw/tf1/tf2/e2/e1/l/jm/hl/zui，
		// 字节码逐字段序）。猫头鹰表情件初始化，顺序错位或漏段都是画面
		// 偏差。
		var entries = FrameScriptCompensation.entriesFor("a1501_1", "a1501_1_fla.Timeline_21");
		var f1 = [for (e in entries) if (e.frame == 1) e];
		Assert.equals(1, f1.length, "Timeline_21 frame1 有登记");
		if (f1.length == 1) {
			var got = [for (a in f1[0].actions) actionString(a)];
			var want = [
				for (c in ["flw", "tf1", "tf2", "e2", "e1", "l", "jm", "hl", "zui"]) 'SetNestedVisible("$c",false)'
			];
			Assert.equals(want.join("|"), got.join("|"), "9 段表情件初始化逐序（字节码字段序）");
		}
	}

	public function test_random_start_frame_products() {
		// p1512.swf DoABC：p1512_fla.Timeline_10 frame1 =
		// gotoAndPlay(Math.floor(Math.random() * 70))（OGetLex(Math)
		// OCallProp(random,0) OInt(70) OOther(OOp) OCallProp(floor,1)）。
		// 随机起始帧让农产品动画不同步闪烁——原版画面节奏行为。
		var entries = FrameScriptCompensation.entriesFor("p1512", "p1512_fla.Timeline_10");
		Assert.equals(1, [for (e in entries) if (e.frame == 1 && actionsString(e.actions) == "GotoAndPlayRandom(70)") e].length,
			"p1512 Timeline_10 frame1：gotoAndPlay(floor(random*70))");
	}

	public function test_addcrystal_removes_self() {
		// wild_ui_scene_v_6.swf DoABC：AddCrystal frame15 =
		// if(parent!=null) parent.removeChild(this)（无 stop——OJump 守卫
		// 形）。水晶掉落特效播完自摘，FishWave frame15 先例同款。
		var entries = FrameScriptCompensation.entriesFor("wild_ui_scene_v_6", "AddCrystal");
		Assert.equals(1, [for (e in entries) if (e.frame == 15 && actionsString(e.actions) == "RemoveSelf") e].length,
			"AddCrystal frame15：播完自摘");
	}

	public function test_trace_rows_keep_trace_literal() {
		// a1001_1.swf DoABC：a1001_1_fla.j_25 frame8 = stop();trace("stop")
		// （OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0)
		// OFindPropStrict(trace) OStr("stop") OCallPropVoid(trace,1)
		// ORetVoid）。原版行为即需求——trace 通道照补（4 行同形：
		// a1001_0/a1001_1/a1003_0/a1003_1 各一）。
		var entries = FrameScriptCompensation.entriesFor("a1001_1", "a1001_1_fla.j_25");
		Assert.equals(1,
			[for (e in entries) if (e.frame == 8 && actionsString(e.actions) == 'Stop,TraceLiteral("stop")') e].length,
			"j_25 frame8：stop();trace(\"stop\") 两句全保");
	}

	public function test_hunter_h2_stop_and_h10_empty_not_registered() {
		// h_2.swf DoABC：h_2_fla.Timeline_196 frame20 = stop()（猎人动画
		// 收帧；消费链 mc/view/farm/land/Pasturelands.hx:705
		// requestClass("Hunter_"+id, ..., hunter url + "h_"+id+".swf")）。
		// h_10.swf _fla.Timeline_70 frame1 是全普查域唯一空体
		// （OThis OScope ORetVoid）——空体不登记（#58 先例），负断言钉死。
		var h2 = FrameScriptCompensation.entriesFor("h_2", "h_2_fla.Timeline_196");
		Assert.equals(1, [for (e in h2) if (e.frame == 20 && actionsString(e.actions) == "Stop") e].length,
			"h_2 Timeline_196 frame20：stop()");
		Assert.same([], FrameScriptCompensation.entriesFor("h_10", "_fla.Timeline_70"),
			"h_10 Timeline_70 frame1 空体：无登记");
	}

	// ---- 门 3：负断言（分流决策的可执行形态） ----

	public function test_root_timelines_have_no_entries() {
		// product/aswf 全部 174 条主时间轴帧脚本都是
		// Security.allowDomain("*")（沙箱平台原语，非画面行为，
		// deviations.json allowdomain-noop 同族处置）——牧场域素材库的
		// 根时间轴（symbolKey 空串）恒无补偿登记。抽查三库代表三族：
		Assert.same([], FrameScriptCompensation.entriesFor("p1001", ""), "product 主轴：allowDomain 不补偿");
		Assert.same([], FrameScriptCompensation.entriesFor("a1001_0", ""), "aswf 主轴：allowDomain 不补偿");
		Assert.same([], FrameScriptCompensation.entriesFor("intel_134", ""), "intel 主轴：无根轴脚本");
	}

	public function test_dead_feature_symbols_have_no_entries() {
		// mouse.swf（天灾老鼠）：原版 Master2 全量反编译零消费点（无
		// getModule2Url("mouse") 调用、无 Enemy_* 符号引用；ToolData
		// .Enemy_TOTAL 声明后无人赋值、FarmData.ENEMY_CHANGE 无人派发）
		// ——发行版死功能，原版行为推不出补偿对象，不虚造。
		Assert.same([], FrameScriptCompensation.entriesFor("mouse", "Enemy_Clear_1"), "Enemy_Clear_1：死功能不登记");
		Assert.same([], FrameScriptCompensation.entriesFor("mouse", "EnemyDoInfo"), "EnemyDoInfo：死功能不登记");
		// mc/submodule 16 件：816 个 class 级实义方法（非时间轴帧脚本），
		// 按 issue 警告归 main_swfs 收编裁决，不硬补偿。
		Assert.same([], FrameScriptCompensation.entriesFor("crystalBless_v_0", "crystalBless_fla.Timeline_10"),
			"submodule：class 级 AS3 族，不硬补偿");
		// hunter_v_1.swf（mc/main 下旧猎人壳）：零消费点——猎人链路用
		// farm/hunter/h_<id>.swf（Pasturelands.hx:705），全树无
		// hunter_v_1 引用。
		Assert.same([], FrameScriptCompensation.entriesFor("hunter_v_1", "hunter_fla.Timeline_285"),
			"hunter_v_1：死件不登记");
	}
}
