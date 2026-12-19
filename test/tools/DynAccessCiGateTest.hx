package tools;

import sys.io.File;
import tools.DynAccessVerdict.DynAccessHit;
import utest.Assert;

/**
 * issue #262 机器门差集收口——#245/#246/#247 三翻译批次合并带入的 19 笔
 * Dynamic 裸读（全是 reflectGet 面）的登记面 + scan_dyn_access 接进
 * tools/ci-gates.sh 的注入自检判据的契约测试（write-tests 阶段红：19 键
 * 还没登记进基线、ciInjection 是 stub——登记走 implement `--register`、
 * 判据 implement 原地填充）。
 *
 * 期望值出处（原版没有的工具——机器门收口，出处 // issue #262）：
 * - 19 笔权威清单＝本单清单原文；write-tests 阶段 `bash
 *   tools/scan_dyn_access.sh` 重跑逐笔对账全等（八文件、行号、fn、kind、
 *   prop——行号以当时点为准，键对行号漂移稳健所以快照不过期）。
 * - 19 笔的预期去向全是「登记」而不是「修复」的依据：分流三选一（cast
 *   真类型 / shim.ClipProps 侧表 / As3.childOf——CLAUDE.md「禁止 Dynamic
 *   接收者的字段裸写」节）都是 openfl 显示对象的通道，而 19 笔的接收者
 *   逐笔对照反编译原文全是协议/配置数据载荷（cpp 上 Reflect.field 对匿名
 *   对象是真字段读：不炸、不改语义＝issue 原文「by-design 安全」登记分支）：
 *   cards 五文件是 Settings.getCardsGameReward(...) 的回包配置对象读
 *   name/type（cards_v_1/scripts/module/cardsgame/CardsGameController.as:93-96
 *   `Settings.getInstance().getCardsGameReward(_loc5_)["name"]` 原形、
 *   CardsGameModel.as:95/145、CardsGameWindow.as:440-468、
 *   CardsGameWindowItem.as:79）；HealthConfirmWindow 是窗口 data 载荷读
 *   "text"（quickshoot_v_0/scripts/module/health/HealthConfirmWindow.as:81-83
 *   `data["text"]`）；wild 四文件是 EvtAPI 事件 data 载荷与动物数据载荷读
 *   "type"（WildShellNc_v_5/scripts/wild/com/Shell/command/CmdSetup.as:166-167
 *   `_loc2_.Parent/_loc2_.type/_loc2_.num`、Shell/stage/FarmStage.as
 *   onChange `_loc2_[_loc3_]["type"]`、Shell/stage/WildAnimal.as:211/338/402
 *   `this._data["type"]`）。#182 基线同形先例：src/common/Session.hx|
 *   addReward|reflectGet|type 也是回包载荷读 "type"，登记计数 2。
 * - 逐笔理由行归 implement 的 PR 说明（// issue #262 完成标准 1「登记
 *   （理由成行）」）；本测试钉的是登记的机器面：权威清单对实际基线 judge
 *   零基线外、零超计数（完成标准 2/4）。
 * - ciInjection 契约（// issue #262 第 3 步原文「该步要有自检注入（临时造
 *   一笔基线外命中证明会红，跑完清理，勿入库）」）：判据标准＝ci-gates.sh
 *   既有两闸自检「闸必须精确红在那步那项/那笔拍点键上」（tools/ci-gates.sh
 *   头注）；CI 接线步骤的判定纯逻辑单源在 tools/tools/ + 契约测试钉死＝
 *   tools.CiGatesVerdict（#94）先例；判式落点 DynAccessVerdict（handbook/
 *   architecture/dyn-access-gate.md「改判式只能改 DynAccessVerdict」）。
 */
class DynAccessCiGateTest {
	/**
	 * 19 笔权威清单快照（write-tests 阶段重跑 scan_dyn_access 的捕获，
	 * DYN-ACCESS 行原文——不以测试自拼五元组代替扫描器通道的形态）。判据
	 * 尾巴两行一并收进（typer 已过全量的形状面——真实捕获里有它）；其余
	 * typer 噪声行（Build.xml 回显/错误定位行）不进快照，parseHits 只认
	 * 前缀行、快照最小化到命中面本身。
	 */
	static final HITS_262_SNAPSHOT:String = [
		"DYN-ACCESS|src/module/cardsgame/CardsGameController.hx|123|openCardsGameWindow2|reflectGet|name",
		"DYN-ACCESS|src/module/cardsgame/CardsGameController.hx|130|openCardsGameWindow2|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameModel.hx|127|onReward|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameModel.hx|176|onBonus|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|447|addWindow|reflectGet|name",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|452|addWindow|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|455|addWindow|reflectGet|name",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|460|addWindow|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|463|addWindow|reflectGet|name",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindow.hx|468|addWindow|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindowItem.hx|101|setMatetialContent|reflectGet|type",
		"DYN-ACCESS|src/module/cardsgame/CardsGameWindowItem.hx|104|setMatetialContent|reflectGet|name",
		"DYN-ACCESS|src/module/health/HealthConfirmWindow.hx|97|setData|reflectGet|text",
		"DYN-ACCESS|src/wild/com/shell/command/CmdSetup.hx|197|setShowText|reflectGet|type",
		"DYN-ACCESS|src/wild/com/shell/stage/FarmStage.hx|164|onChange|reflectGet|type",
		"DYN-ACCESS|src/wild/com/shell/stage/FarmStage.hx|168|onChange|reflectGet|type",
		"DYN-ACCESS|src/wild/com/shell/stage/WildAnimal.hx|200|showName|reflectGet|type",
		"DYN-ACCESS|src/wild/com/shell/stage/WildAnimal.hx|314|set_data|reflectGet|type",
		"DYN-ACCESS|src/wild/com/shell/stage/WildAnimal.hx|399|onRollOver|reflectGet|type",
		"Error: Library hxcpp is not installed", // 判据尾巴（#61）——不是命中行
		"Error: Build failed",
	].join("\n");

	// ci-gates.sh 新步自检的注入笔样例面：临时件路径/行位/fn/kind/prop 是
	// 步侧模板的形状（真临时件勿入库、跑完清理——契约只收命中清单，路径
	// 是样例数据不是接线约定）
	static final INJ_TMP_FILE:String = "src/CiDynAccessInjectionTmp.hx";

	public function new() {}

	// ---- 登记面：19 笔权威清单 vs 实际基线（// issue #262 完成标准 2/4） ----

	function test_262_snapshot_parses_to_19_hits_over_14_keys() {
		// 快照自证：19 行恰 19 笔命中（尾巴两行不是命中行——parseHits 只认
		// 前缀行），收成 14 个基线键、计数在值位（// issue #262 完成标准 4
		// 「键形 file|fn|kind|prop」——CardsGameWindow addWindow 的 name×3/
		// type×3、FarmStage onChange 的 type×2 各并一键）
		var hits = hits262();
		Assert.equals(19, hits.length, "19 笔权威清单逐笔在册（尾巴行不计入命中）");
		var counts = new Map<String, Int>();
		for (h in hits) {
			var key = DynAccessVerdict.hitKey(h);
			counts.set(key, (counts.exists(key) ? counts.get(key) : 0) + 1);
		}
		Assert.equals(14, [for (k in counts.keys()) k].length, "19 笔收 14 键（计数在值位）");
		for (k in counts.keys()) {
			Assert.equals(4, k.split("|").length, "键形恰四段 file|fn|kind|prop（行号不进键）：" + k);
		}
		// 计数并键的三组实样（值位计数的正面钉）
		Assert.equals(3, counts.get("src/module/cardsgame/CardsGameWindow.hx|addWindow|reflectGet|name"), "addWindow 的 name×3 并一键");
		Assert.equals(3, counts.get("src/module/cardsgame/CardsGameWindow.hx|addWindow|reflectGet|type"), "addWindow 的 type×3 并一键");
		Assert.equals(2, counts.get("src/wild/com/shell/stage/FarmStage.hx|onChange|reflectGet|type"), "onChange 的 type×2 并一键");
		Assert.equals(1, counts.get("src/module/health/HealthConfirmWindow.hx|setData|reflectGet|text"), "text 单键单计数");
	}

	function test_baseline_registers_262_authoritative_hits() {
		// // issue #262 完成标准 2：「bash tools/scan_dyn_access.sh 在修复后
		// 的树上对基线零基线外命中、零超计数」的机器面：19 笔权威清单对
		// 实际基线文件（tools/dyn-access-baseline.json）judge 必须绿。现在
		// （14 键未登记）红、差集恰是 19 笔——这就是 implement `--register`
		// 登记的验收；后续真把某笔修下树时须 --register 再登记并同步本快照
		// （登记面与树面同步收口）
		var j = DynAccessVerdict.judge(hits262(), File.getContent("tools/dyn-access-baseline.json"));
		var located = [for (h in j.newHits) h.file + ":" + h.line + " " + h.kind + " " + h.prop + "（" + h.fn + "）"].join("；");
		Assert.isTrue(j.pass, "19 笔须全在基线（零基线外、零超计数）——现差集：" + located);
		Assert.equals(0, j.newHits.length, "零基线外命中");
	}

	function test_baseline_comment_semantics_survive_reregistration() {
		// // issue #262 完成标准 4：「不动 _comment 语义」——再登记（--register
		// 整盘重写基线 JSON）后登记账说明须仍钉键形（file|fn|kind|prop）与
		// 再登记通道（--register），tools.DynAccessScan.BASELINE_COMMENT 原文
		// 语义不许退步。护栏面：登记前已真、登记后不许退——本条与上两条
		// 不同，它在两个阶段都该绿
		var doc = DynAccessVerdict.parseBaseline(File.getContent("tools/dyn-access-baseline.json"));
		Assert.isTrue(StringTools.contains(doc.comment, "file|fn|kind|prop"), "_comment 仍说明键形");
		Assert.isTrue(StringTools.contains(doc.comment, "--register"), "_comment 仍说明再登记通道");
	}

	// ---- ciInjection：ci-gates.sh 新步的注入自检判据（stub 阶段红） ----

	function test_ciInjection_empty_tree_minimal_proof_passes() {
		// 最小证明形（// issue #262 第 3 步「临时造一笔基线外命中证明会红」）：
		// 空净树 + 空基线（首跑前形态），注入一笔——差集恰红那一笔即两腿全绿
		// （前提腿对空面也是绿的：judge([], 空基线) pass）
		var inj = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection([], [inj], '{"entries":{}}', inj);
		Assert.isTrue(v.pass);
	}

	function test_ciInjection_clean_and_exact_red_passes() {
		// 全绿面：净树命中全在基线（前提腿），注入后差集恰红在临时件那笔上
		// （证明腿）——步绿；成功面 step 日志带注入笔定位（看得见「证明了
		// 哪笔」）
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")];
		var baseline = '{"entries":{"src/A.hx|show|reflectGet|name":1}}';
		var inj = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([inj]), baseline, inj);
		Assert.isTrue(v.pass);
		Assert.isTrue(hasLine(v.lines, [INJ_TMP_FILE + ":7"]), "成功面 step 日志带注入笔定位");
	}

	function test_ciInjection_overcount_injection_proves_teeth_too() {
		// 注入笔走「超计数」面同样成立（差集的两半——基线外新键、超计数——
		// 都该有牙）：同键基线登记 1、净树 1 条在计，注入第 2 条＝超计数
		// 基线外，恰红那笔上即证明有效（judge 计数差集的余量按行序：第 2
		// 条是基线外那条）
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")];
		var baseline = '{"entries":{"src/A.hx|show|reflectGet|name":1}}';
		var inj = hit("src/A.hx", 20, "show", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([inj]), baseline, inj);
		Assert.isTrue(v.pass);
	}

	function test_ciInjection_injection_covered_by_baseline_fails() {
		// 注入笔在基线计数内＝差集没红＝证明无效（「临时造一笔**基线外**
		// 命中」没造到基线外，或门没牙）——步红并标「注入笔没红」+注入笔
		// 定位行；这类失败不得静默当「门已验」
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")];
		var baseline = '{"entries":{"src/A.hx|show|reflectGet|name":1,"src/CiDynAccessInjectionTmp.hx|new|reflectGet|name":1}}';
		var inj = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([inj]), baseline, inj);
		Assert.isFalse(v.pass);
		Assert.isTrue(hasLine(v.lines, ["注入笔没红", INJ_TMP_FILE + ":7"]), "定位行：注入笔 + 没红标注");
	}

	function test_ciInjection_unclean_tree_fails() {
		// 前提腿破：净树自己就有基线外命中——注入证明无从谈起（门本体已红，
		// 自检半边照红并标「净树不绿」+净树红行定位；不得在残红树上自检
		// 出「绿」放行）
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")]; // 基线外
		var baseline = '{"entries":{}}';
		var inj = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([inj]), baseline, inj);
		Assert.isFalse(v.pass);
		Assert.isTrue(hasLine(v.lines, ["净树不绿", "src/A.hx:10"]), "定位行：净树红行 + 前提破标注");
	}

	function test_ciInjection_red_on_wrong_hit_fails_both_ways() {
		// 精确红（ci-gates.sh 既有两闸自检同款标准「闸必须精确红在那步那项/
		// 那笔拍点键上」）：注入笔没红、临时件另一行的错位红倒在场（模板
		// 行位漂移/错位对）——「注入笔没红」与「多红」两个定位行都要在，
		// 照红不猜绿
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")];
		var baseline = '{"entries":{"src/A.hx|show|reflectGet|name":1}}';
		var expected = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var misplaced = hit(INJ_TMP_FILE, 9, "new", "reflectGet", "name");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([misplaced]), baseline, expected);
		Assert.isFalse(v.pass);
		Assert.isTrue(hasLine(v.lines, ["注入笔没红", INJ_TMP_FILE + ":7"]), "期望面定位行");
		Assert.isTrue(hasLine(v.lines, ["多红", INJ_TMP_FILE + ":9"]), "错位红定位行");
	}

	function test_ciInjection_extra_hits_from_temp_file_fail() {
		// 临时件不净（模板多造了一处裸读）：newHits 多出的红标「多红」+定位
		// 行——恰等判据下多报与缺报同罪（selfCheck 先例），注入件必须是恰
		// 一笔
		var clean = [hit("src/A.hx", 10, "show", "reflectGet", "name")];
		var baseline = '{"entries":{"src/A.hx|show|reflectGet|name":1}}';
		var inj = hit(INJ_TMP_FILE, 7, "new", "reflectGet", "name");
		var stray = hit(INJ_TMP_FILE, 12, "new", "reflectGet", "graphics");
		var v = DynAccessVerdict.ciInjection(clean, clean.concat([inj, stray]), baseline, inj);
		Assert.isFalse(v.pass);
		Assert.isTrue(hasLine(v.lines, ["多红", INJ_TMP_FILE + ":12"]), "定位行：多出的红");
	}

	// ---- 测试自用 ----

	/** 权威清单快照 → 命中清单（快照就是扫描器通道的原文，过 parseHits，
	 *  不以测试自拼五元组代替）。 */
	static function hits262():Array<DynAccessHit> {
		return DynAccessVerdict.parseHits(HITS_262_SNAPSHOT);
	}

	/** 命中五元组字面量构造（DynAccessVerdictTest 同款）。 */
	static function hit(file:String, line:Int, fn:String, kind:String, prop:String):DynAccessHit {
		return {file: file, line: line, fn: fn, kind: kind, prop: prop};
	}

	/** lines 里存在一行同时含全部子串（step 日志定位面按内容钉、不按
	 *  行序位）。 */
	static function hasLine(lines:Array<String>, parts:Array<String>):Bool {
		for (line in lines) {
			var all = true;
			for (p in parts) {
				if (!StringTools.contains(line, p)) all = false;
			}
			if (all) return true;
		}
		return false;
	}
}
