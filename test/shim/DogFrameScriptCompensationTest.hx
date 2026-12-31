package shim;

import haxe.Json;
import sys.io.File;
import utest.Assert;

/**
 * 看门狗素材帧脚本清查结论门（issue #353 write-tests 阶段，对实现前状态
 * 失败——清查结论登记账 shim.DogFrameScriptSurveyNotes 此时是 58 行空串
 * stub）。机制与牧场侧 PastureFrameScriptCompensationTest 同款：登记表
 * 查表与结论账要素是单测面；接线零新面（SymbolClass.attach 行 601/615/
 * 715/728 已经查 entriesFor——补偿只要登记即自动生效），显示层行为归
 * CI web-build/web-smoke 与画面比对。
 *
 * 【为什么这门必须存在】（issue #353【现状】逐字）：#301（PR #310）把
 * 逐号狗 shim（Dog1.hx…Dog100.hx，77 文件）入库时，多帧狗 swf 的帧脚本
 * 清查没做——follow-up #311 记录 FDog4（57 帧）/FDog100（695 帧）/FDog10/
 * 12/16/17（多帧 sprite）/FDog20（frame469 标签「钻头」）是多帧时间轴；
 * swf_code_audit 的关键词表不含 stop()（tools/swf_code_audit.py KEYWORDS
 * 原文），stub 豁免**不证明无帧脚本**；合并后核实（2026-12-24）
 * FrameScriptCompensation 零 FDog 条目、PR #310 正文零「帧脚本」字样——
 * 清查跳过了。#301 生成器注释里那行「DogFrameAudit（FrameScriptAudit
 * 克隆）58 件全量清查 addFrameScript 登记 0 条（2026-12-22）」没有工件
 * 没有 PR 记录，「查过、无」与「没查」是两回事（issue #353【要做什么】）。
 * 本门 = 清查结论的机器化去向账（#249 的 pasture-frame-scripts.json
 * 同形态）：结论落点是产品树登记账 src/shim/DogFrameScriptSurveyNotes.hx
 * （write-tests 空串 stub，implement 原地填即转绿——src/ 不受 test/
 * append-only 约束，Issue68TriageNotes.hx 先例），权威数据是
 * test/fixtures/dog-frame-scripts.json 的逐件提取行。
 *
 * 【权威数据】test/fixtures/dog-frame-scripts.json（write-tests 本阶段
 * 产物）：58 行 = assets/legacy-assets.txt 狗族分组逐件一行，行内
 * addFrameScriptCount 出自 FrameScriptAudit 同款链路限定狗族目录重跑
 * （2026-12-24 复跑，逐件 extraction 方法与例外面见 fixture method 字段），
 * rootShowFrames 出自根标签流 ShowFrame 计数（dump_swf.php「根时间轴:
 * ShowFrame=N」行同算法，逐件复跑核验）。清查事实（本文件钉死的原版
 * 行为面）：
 * - 58 件每件 DoABC×1（Flash IDE 自动 stub，263-832 字节：b 档 281-832、
 *   s 档 263-398，最小 FDog1b/FDog3b=263、最大 FDog95_v_1=832），全部 format
 *   主路读通；addFrameScript 登记总数 0 条、frameN 方法无登记异常 0 条；
 *   构造器原始 op 逐字只有 OThis OScope OThis OConstructSuper(0) ORetVoid
 *   壳（FDog100/FDog4/FDog95 抽样直解核实——零不是「解不动静默当零」的
 *   假阴性）；
 * - 多帧狗（#311 点名的面，逐件复跑核验的确切形状）：根多帧恰 5 件——
 *   b 档 FDog4_v_2.swf 57 帧/FDog5_v_1.swf 57 帧/FDog7_v_1.swf 695 帧/
 *   FDog99_v_1.swf 245 帧/FDog100_v_1.swf 695 帧（s 档全族根单帧）；
 *   嵌套 sprite 多帧面更广（FDog10 18 个/FDog22 14 个/FDog12/15/18 各
 *   12 个/FDog13 13 个/FDog16/17 5-7 个——sprite 帧数是形状面不是脚本面，不进
 *   fixture 行）；FDog4/FDog5/FDog7/FDog99/FDog100 的 57/245/695 帧狗
 *   动画是**无脚本时间轴**——播放头自由循环，没有 stop() 钉帧、没有
 *   gotoAndPlay 回跳、没有自报事件。动画时序由 swf 结构本体决定
 *   （openfl Timeline 按帧率推进），原版与移植一致不需要任何补偿——
 *   这正是「查过、无」的语义；
 * - 结论：FrameScriptCompensation 对狗族 58 键（库 id × 导出符号名）
 *   恒零登记；`entriesFor` 返回 [] 是**正确行为不是遗漏**，本门钉死
 *   不许虚造（#58「空体不登记/不虚造」先例的全族形态）。
 *
 * 【2026-12-24 write-tests 复测修正（review-impl 驳回点 B/C）】本头注与
 * fixture method 字段的两处数字改为当日逐件复测实测值（dump_swf.php 同款
 * tag 流 + FrameScriptAudit 全清单复跑）：DoABC 尺寸全域原写 280-832 字节，
 * 未按 58 件声明域测出——实测 tag 体长 263-832；多帧 sprite 枚举原写
 * 「FDog12/13/15/18 各 12 个」——FDog13_v_2 实为 13 个（dump：
 * DefineSprite 总数 27、多帧 13；FDog12/15/18 复测确为 12）。
 *
 * 【断言面】
 * (a) fixture 完整性：58 行、file 唯一、计数非负、verdict 逐字——权威
 *     数据本身坏了先红在这里（不是实现问题）；
 * (b) 清单对账：fixture 行集 == assets/legacy-assets.txt 狗族行集（删
 *     任何一件的清查记录即红——「没查」装不成「查过无」）；
 * (c) 多帧锚点：五件根多帧狗 + #311 点名的五件 sprite 多帧狗逐字钉
 *     根帧数与零登记（57/57/695/245/695 与 #311 记录的 FDog4 57 帧/
 *     FDog100 695 帧互证）；
 * (d) 结论账门（红绿 delta 主门）：shim.DogFrameScriptSurveyNotes 58 键
 *     逐一非空且 verdict 数字与 fixture 逐件一致（空串 stub 必红——
 *     implement 把逐件清查结论填进账即转绿；漏填/与提取数据不符两侧
 *     都红）；账行必须带方法出处「addFrameScript 登记 N 条」（PR 说明
 *     逐件可对账的机器面，issue #353 完成标准 1）；
 * (e) 注册门：58 键逐一对 entriesFor 负断言 []——登记侧虚造即红
 *    （#58「不虚造」铁律：fixture 全族零登记，登记了就是无字节码证据
 *     的虚造）；
 * (f) 正向护网：fixture 任何行的 addFrameScriptCount 变正（未来重查
 *     发现真有帧脚本）即红并指名「登记补偿」——本门因此同时是「出现
 *     补偿义务」的报警器，不是永久免责书；
 * (g) 核验叙述净度门（review-impl 驳回点 A，redo 新增，对 implement
 *     attempt 1 现状红）：账行 58 键与 handbook frame-scripts 页不得含
 *     编造的工具链故障串「Invalid string」——format/swf 库无此报错串、
 *     58 件狗族复跑全部 format 主路读通；raw 走查的充分理由是补
 *     FrameScriptAudit 只读根级 DoABC 的盲区（真实 fallback 典故是
 *     a6291_1 抛 Eof，与狗族无关），不是免疫不存在的故障。
 */
class DogFrameScriptCompensationTest {
	public function new() {}

	static function loadRows():Array<Dynamic> {
		var doc:Dynamic = Json.parse(File.getContent("test/fixtures/dog-frame-scripts.json"));
		return cast doc.rows;
	}

	// 58 件 swf 的（库 id, 导出符号名, 档）键对：库 id = swf 文件名去
	// .swf 逐字（libraries.xml 头注同约，FDog10_v_1_v_1 等误拼尾巴保留）；
	// 符号名 = 反射键（b 档 FDog<num>/s 档 Dog<num>，dump_swf.php 逐件实测
	// ——FDog18/FDog20 族文件名错位（Dog20_v_1.swf 导出 FDog20、
	// Dog18b_v_1.swf 导出 Dog18）不影响符号键，键按档推不按文件名推）。
	// 推导逻辑与 test/FDogMaterialLibrariesTest.hx enumerateDogFamily
	// 同构（配置链同一份权威）。
	// changed for #526：asset 表改用 support.NcAssets.assetTable() 的共享
	// 切片法 + 进程内缓存——原来的 /g EReg.map 全文本扫法在 eval 上每次 14 秒
	//（matchedRight 余串复制 O(n·k)，DecorAssetReconcileTest 头注有实测），
	// 本类四个用例各调一遍（46.6s）；切片法与该正则逐条等价（NcAssets 头注
	// 有论证）。键对枚举结果同进程内缓存一份（输入全是只读文件）。
	static var keysCache:Array<{lib:String, sym:String, file:String, kind:String, num:String}> = null;

	static function enumerateDogKeys():Array<{lib:String, sym:String, file:String, kind:String, num:String}> {
		if (keysCache != null) {
			return keysCache;
		}
		var text = File.getContent("legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php");
		var assets = support.NcAssets.assetTable();
		var reDog = ~/<dog_info[^>]*>\s*<!\[CDATA\[([\s\S]*?)\]\]>/;
		if (!reDog.match(text)) {
			throw "dog_info CDATA 段不存在";
		}
		var parsed:Dynamic = haxe.Json.parse(reDog.matched(1));
		var info:Array<Dynamic> = Reflect.field(parsed, "dog_info");
		var out:Array<{lib:String, sym:String, file:String, kind:String, num:String}> = [];
		for (entry in info) {
			var id:String = Reflect.field(entry, "id");
			var num:String = id.substr("FDog".length);
			var assetId:Dynamic = Reflect.field(entry, "asset_id");
			for (key in ["b", "s"]) {
				var aid:String = Std.string(Reflect.field(assetId, key));
				var src:String = assets.get(aid);
				if (src == null) {
					throw 'dog ${id} 的 asset_id.${key}=${aid} 在 asset 表查无条目';
				}
				if (StringTools.startsWith(src, "$" + "url/")) {
					src = src.substr(("$" + "url/").length);
				}
				var deployRel = "source/core/" + src;
				var file = deployRel.substr(deployRel.lastIndexOf("/") + 1);
				var lib = file.substr(0, file.length - ".swf".length);
				out.push({
					lib: lib,
					sym: key == "b" ? "FDog" + num : "Dog" + num,
					file: file,
					kind: key,
					num: num
				});
			}
		}
		keysCache = out;
		return out;
	}

	// 结论账的 58 个键 → 现值（直接读 stub 类的 static var——编译图锚点：
	// import 已让类进编译，无需 Type.resolveClass；Issue68TriageTest 同款）。
	static function surveyNotes():Map<String, String> {
		var out = new Map<String, String>();
		out.set("FDog1", DogFrameScriptSurveyNotes.FDOG1);
		out.set("FDog2", DogFrameScriptSurveyNotes.FDOG2);
		out.set("FDog3", DogFrameScriptSurveyNotes.FDOG3);
		out.set("FDog4", DogFrameScriptSurveyNotes.FDOG4);
		out.set("FDog5", DogFrameScriptSurveyNotes.FDOG5);
		out.set("FDog6", DogFrameScriptSurveyNotes.FDOG6);
		out.set("FDog7", DogFrameScriptSurveyNotes.FDOG7);
		out.set("FDog10", DogFrameScriptSurveyNotes.FDOG10);
		out.set("FDog12", DogFrameScriptSurveyNotes.FDOG12);
		out.set("FDog13", DogFrameScriptSurveyNotes.FDOG13);
		out.set("FDog14", DogFrameScriptSurveyNotes.FDOG14);
		out.set("FDog15", DogFrameScriptSurveyNotes.FDOG15);
		out.set("FDog16", DogFrameScriptSurveyNotes.FDOG16);
		out.set("FDog17", DogFrameScriptSurveyNotes.FDOG17);
		out.set("FDog18", DogFrameScriptSurveyNotes.FDOG18);
		out.set("FDog20", DogFrameScriptSurveyNotes.FDOG20);
		out.set("FDog22", DogFrameScriptSurveyNotes.FDOG22);
		out.set("FDog23", DogFrameScriptSurveyNotes.FDOG23);
		out.set("FDog90", DogFrameScriptSurveyNotes.FDOG90);
		out.set("FDog91", DogFrameScriptSurveyNotes.FDOG91);
		out.set("FDog92", DogFrameScriptSurveyNotes.FDOG92);
		out.set("FDog93", DogFrameScriptSurveyNotes.FDOG93);
		out.set("FDog94", DogFrameScriptSurveyNotes.FDOG94);
		out.set("FDog95", DogFrameScriptSurveyNotes.FDOG95);
		out.set("FDog96", DogFrameScriptSurveyNotes.FDOG96);
		out.set("FDog97", DogFrameScriptSurveyNotes.FDOG97);
		out.set("FDog98", DogFrameScriptSurveyNotes.FDOG98);
		out.set("FDog99", DogFrameScriptSurveyNotes.FDOG99);
		out.set("FDog100", DogFrameScriptSurveyNotes.FDOG100);
		out.set("Dog1", DogFrameScriptSurveyNotes.DOG1);
		out.set("Dog2", DogFrameScriptSurveyNotes.DOG2);
		out.set("Dog3", DogFrameScriptSurveyNotes.DOG3);
		out.set("Dog4", DogFrameScriptSurveyNotes.DOG4);
		out.set("Dog5", DogFrameScriptSurveyNotes.DOG5);
		out.set("Dog6", DogFrameScriptSurveyNotes.DOG6);
		out.set("Dog7", DogFrameScriptSurveyNotes.DOG7);
		out.set("Dog10", DogFrameScriptSurveyNotes.DOG10);
		out.set("Dog12", DogFrameScriptSurveyNotes.DOG12);
		out.set("Dog13", DogFrameScriptSurveyNotes.DOG13);
		out.set("Dog14", DogFrameScriptSurveyNotes.DOG14);
		out.set("Dog15", DogFrameScriptSurveyNotes.DOG15);
		out.set("Dog16", DogFrameScriptSurveyNotes.DOG16);
		out.set("Dog17", DogFrameScriptSurveyNotes.DOG17);
		out.set("Dog18", DogFrameScriptSurveyNotes.DOG18);
		out.set("Dog20", DogFrameScriptSurveyNotes.DOG20);
		out.set("Dog22", DogFrameScriptSurveyNotes.DOG22);
		out.set("Dog23", DogFrameScriptSurveyNotes.DOG23);
		out.set("Dog90", DogFrameScriptSurveyNotes.DOG90);
		out.set("Dog91", DogFrameScriptSurveyNotes.DOG91);
		out.set("Dog92", DogFrameScriptSurveyNotes.DOG92);
		out.set("Dog93", DogFrameScriptSurveyNotes.DOG93);
		out.set("Dog94", DogFrameScriptSurveyNotes.DOG94);
		out.set("Dog95", DogFrameScriptSurveyNotes.DOG95);
		out.set("Dog96", DogFrameScriptSurveyNotes.DOG96);
		out.set("Dog97", DogFrameScriptSurveyNotes.DOG97);
		out.set("Dog98", DogFrameScriptSurveyNotes.DOG98);
		out.set("Dog99", DogFrameScriptSurveyNotes.DOG99);
		out.set("Dog100", DogFrameScriptSurveyNotes.DOG100);
		return out;
	}

	static function manifestDogFiles():Array<String> {
		var out:Array<String> = [];
		for (raw in File.getContent("assets/legacy-assets.txt").split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "" && !StringTools.startsWith(line, "#") && line.indexOf("dogs/") != -1) {
				out.push(line.substr(line.lastIndexOf("/") + 1));
			}
		}
		out.sort(Reflect.compare);
		return out;
	}

	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 8).join("、");
		return names.length > 8 ? '${head} 等（仅列前 8，共 ${names.length} 个）' : head;
	}

	// ---- 表 0：fixture 完整性（红 = 权威数据本身坏了，不是实现问题） ----

	public function test_fixture_has_58_rows_with_unique_files() {
		var rows = loadRows();
		// 行数出处：nc_data.php:7525-7559 dog_info 29 条 × asset_id.b/s 双档
		// = 58 件（FDogMaterialLibrariesTest 类头同账；FDog100_v_1.swf 的
		// V1 探路存量行是 29×2 内的同一件，不外加）
		Assert.equals(58, rows.length, "fixture 行数（dog_info 29 条 × b/s 双档，nc_data.php:7525-7559）");
		var seen = new Map<String, Bool>();
		var dup:Array<String> = [];
		for (r in rows) {
			if (seen.exists(r.file)) {
				dup.push(r.file);
			}
			seen.set(r.file, true);
		}
		Assert.equals(0, dup.length, "file 键不得重复：" + dup.join("、"));
		for (r in rows) {
			Assert.isTrue((r.addFrameScriptCount:Int) >= 0, '${r.file}：addFrameScriptCount 非负');
			Assert.equals("无登记不补偿", r.verdict, '${r.file}：verdict 逐字（清查结论被改写即红）');
		}
	}

	// ---- 门 1：fixture 行集 == 清单狗族行集（「没查」装不成「查过无」） ----

	public function test_fixture_covers_every_dog_swf_in_manifest() {
		var rows = loadRows();
		var inFixture = new Map<String, Bool>();
		for (r in rows) {
			inFixture.set(r.file, true);
		}
		var missing:Array<String> = [];
		for (file in manifestDogFiles()) {
			if (!inFixture.exists(file)) {
				missing.push(file);
			}
		}
		Assert.equals(0, missing.length,
			"assets/legacy-assets.txt 狗族行缺清查记录（删一件的清查结论即红——" +
			"「没查」与「查过无」是两回事，issue #353【要做什么】）：" + headOf(missing));
	}

	// ---- 门 2：多帧狗锚点（#311 点名面逐字钉——形状与结论互证） ----

	public function test_multi_frame_dogs_have_zero_frame_scripts() {
		var rows = loadRows();
		var byFile = new Map<String, Dynamic>();
		for (r in rows) {
			byFile.set(r.file, r);
		}
		// 根多帧恰 5 件，帧数逐字（根标签流 ShowFrame 计数 2026-12-24 复跑；
		// 其中 FDog4 57 帧/FDog100 695 帧与 follow-up #311 的记录互证）。
		// 这五件是「带病入库」指控的核心面：帧数最多、最像该有 stop/循环
		// 脚本——清查结论恰恰是零登记，无脚本时间轴自由循环即原版行为
		var anchors:Array<Dynamic> = [
			{file: "FDog4_v_2.swf", frames: 57},
			{file: "FDog5_v_1.swf", frames: 57},
			{file: "FDog7_v_1.swf", frames: 695},
			{file: "FDog99_v_1.swf", frames: 245},
			{file: "FDog100_v_1.swf", frames: 695}
		];
		for (a in anchors) {
			var r:Dynamic = byFile.get(a.file);
			Assert.notNull(r, 'fixture 缺 ${a.file} 行');
			if (r == null) {
				continue;
			}
			Assert.equals(a.frames, r.rootShowFrames,
				'${a.file} 根 ShowFrame 帧数（多帧形状的机器证据——与 695/57 互证不符即数据漂移）');
			Assert.equals(0, r.addFrameScriptCount,
				'${a.file}：多帧但零帧脚本登记（无脚本时间轴自由循环 = 原版行为，时序由 swf 结构本体决定）');
		}
		// #311 点名「多帧 sprite」的五件：根单帧但嵌套 sprite 多帧（FDog10
		// 18 个/FDog12/16/17/20 各 5-12 个）——sprite 形状不进 fixture 行
		// （帧数不是脚本面），零登记结论同钉
		for (file in ["FDog10_v_1_v_1.swf", "FDog12_v_1_v_2.swf", "FDog16_v_1_v_1.swf", "FDog17_v_1_v_2.swf", "Dog20_v_1.swf"]) {
			var r:Dynamic = byFile.get(file);
			Assert.notNull(r, 'fixture 缺 $file 行');
			if (r == null) {
				continue;
			}
			Assert.equals(1, r.rootShowFrames, '$file 根单帧（多帧面在嵌套 sprite）');
			Assert.equals(0, r.addFrameScriptCount, '$file：零帧脚本登记');
		}
	}

	// ---- 门 3（红绿 delta 主门）：结论账 58 键逐件非空 + 与 fixture 对账 ----
	// 「查过、无」与「没查」是两回事的机器形态：账行空串 = 没查（write-tests
	// 的 stub 状态，必红）；implement 把逐件清查结论填进账即转绿。verdict
	// 格式钉「addFrameScript 登记 <N> 条」且 N 与 fixture 提取行逐件一致——
	// PR 说明逐件可对账（issue #353 完成标准 1）的机器面。

	public function test_survey_notes_cover_all_58_dogs_matching_fixture() {
		var rows = loadRows();
		var countByFile = new Map<String, Int>();
		for (r in rows) {
			countByFile.set(r.file, r.addFrameScriptCount);
		}
		var keys = enumerateDogKeys();
		Assert.equals(58, keys.length, "键对数（dog_info 29 条 × b/s 双档）");
		var notes = surveyNotes();
		var empty:Array<String> = [];
		var noVerdict:Array<String> = [];
		var countMismatch:Array<String> = [];
		for (k in keys) {
			var note = notes.get(k.sym);
			if (note == null || note == "") {
				empty.push(k.sym);
				continue;
			}
			// 账行必须带方法出处的计数面（「addFrameScript 登记 N 条」——
			// 提取方法见的逐 op 清查，format.abc 直解；N 是 fixture 行的
			// 提取结果，账与数据不符 = 结论不是查出来的是编的）
			var want = 'addFrameScript 登记 ${countByFile.get(k.file)} 条';
			if (note.indexOf("addFrameScript 登记") == -1 || note.indexOf("条") == -1) {
				noVerdict.push('${k.sym}（缺「addFrameScript 登记 N 条」计数面）');
			} else if (note.indexOf(want) == -1) {
				countMismatch.push('${k.sym}（须含「${want}」，与 fixture ${k.file} 行一致）');
			}
		}
		Assert.equals(0, empty.length,
			"清查结论账空键（issue #353：「查过、无」与「没查」是两回事——空串 = 没查，" +
			"implement 按 fixture 逐件把清查结论填进 src/shim/DogFrameScriptSurveyNotes.hx 即转绿）：" + headOf(empty));
		Assert.equals(0, noVerdict.length,
			"账行缺计数面（PR 说明逐件可对账的机器形态，issue #353 完成标准 1）：" + headOf(noVerdict));
		Assert.equals(0, countMismatch.length,
			"账行计数与 fixture 提取行不符（结论不是逐 op 清查提取的 = 编的）：" + headOf(countMismatch));
	}

	// 多帧狗五件的账行必须明写「多帧」面（#311 点名的指控核心——帧数
	// 最多的五件 b 档，账行只有计数不提多帧形状等于回避了指控面）
	public function test_survey_notes_multi_frame_dogs_mention_timeline_shape() {
		var notes = surveyNotes();
		for (sym in ["FDog4", "FDog5", "FDog7", "FDog99", "FDog100"]) {
			var note = notes.get(sym) ?? "";
			if (note == "") {
				Assert.fail('$sym 账行空（门 3 同红）');
				continue;
			}
			Assert.isTrue(note.indexOf("帧") != -1,
				'$sym 账行须提多帧时间轴形状（#311 指控核心面：57/245/695 帧狗动画是' +
				'无脚本时间轴自由循环——账行回避形状面 = 清查没答到点上）；实际: ' + note);
		}
	}

	// ---- 门 4：58 键逐一对登记表负断言——虚造即红（现状即绿护网） ----

	public function test_no_dog_symbol_has_frame_script_compensation_entries() {
		var keys = enumerateDogKeys();
		var violations:Array<String> = [];
		for (k in keys) {
			var entries = FrameScriptCompensation.entriesFor(k.lib, k.sym);
			if (entries.length != 0) {
				violations.push('${k.lib}:${k.sym}（${entries.length} 条）');
			}
		}
		Assert.equals(0, violations.length,
			"狗族键在 FrameScriptCompensation 有登记即红：fixture 全族零登记" +
			"（58 件 DoABC 构造器逐 op 直解只有 OThis/OScope/OConstructSuper/ORetVoid 壳），" +
			"登记了就是无字节码证据的虚造（#58「不虚造」铁律）；若登记是真补的" +
			"（重查发现实义脚本），必须先改 fixture 重查结论（门 5 连锁红）再登记：" +
			headOf(violations));
	}

	// 根时间轴键（symbolKey 空串，T3 约定）同钉——狗族文档类构造器同样
	// 零登记（FDog100 抽样直解：class FDog100 即 cid 0 绑定类，ctor 5 op 壳）
	public function test_no_dog_root_timeline_has_entries() {
		var keys = enumerateDogKeys();
		var libs = new Map<String, Bool>();
		for (k in keys) {
			libs.set(k.lib, true);
		}
		var violations:Array<String> = [];
		for (lib in libs.keys()) {
			var entries = FrameScriptCompensation.entriesFor(lib, "");
			if (entries.length != 0) {
				violations.push('$lib（根轴 ${entries.length} 条）');
			}
		}
		Assert.equals(0, violations.length,
			"狗族库根时间轴零登记（文档类构造器同样只有壳 op；product/aswf 主轴 " +
			"allowDomain 分流先例——根轴无画面行为可补）：" + headOf(violations));
	}

	// ---- 门 5：fixture 变正即报警（本门不是永久免责书） ----

	public function test_fixture_counts_are_all_zero_or_compensation_required() {
		var rows = loadRows();
		var positive:Array<String> = [];
		for (r in rows) {
			if ((r.addFrameScriptCount:Int) > 0) {
				positive.push('${r.file}（${r.addFrameScriptCount} 条）');
			}
		}
		// 现状逐字钉零（58/58 复跑结论）。未来任何人重查发现实义帧脚本而
		// 改正计数，本断言转红并指名义务：必须同 commit 在
		// FrameScriptCompensation 登记补偿（#58/#249 先例——有 addFrameScript
		// 的须同步登记），并把门 4 的对应键从负断言翻为正断言
		Assert.equals(0, positive.length,
			"fixture 出现正计数 = 该 swf 有 addFrameScript 登记——按 issue #353【要做什么】" +
			"必须同步登记 FrameScriptCompensation 补偿（补偿语义照 #58/#249 先例），" +
			"并把门 4 对应该键从负断言翻为正断言：" + headOf(positive));
	}

	// ---- 门 6：核验叙述净度（review-impl 驳回点 A——对 implement attempt 1
	// 的现状红，implement 删/改写该括号后转绿；needs-impl 的验收面） ----
	// issue #353 的交付物就是清查记录本身，review-impl（2026-12-24）发现
	// implement 填的 58 行 verdict 混入编造的核验情节：raw 走查被写成
	// 「length-walk 免疫 FDog95 系 format Reader 的 Invalid string」。
	// 三重证伪（当日复测逐条核实为真）：
	// (1) format 3.7.0 / swf 3.4.0 的读取栈无「Invalid string」报错串
	//     （haxelib 全 swf 读取代码零命中）；
	// (2) 不可复现：FrameScriptAudit 全清单复跑，58 件狗族全部 format
	//     主路读通（狗族零「raw 走查」标记；真实 fallback 典故是 a6291_1
	//     的 PlaceObject3 className 抛 Eof，FrameScriptAudit.hx:28 头注
	//     原文，与狗族无关）；
	// (3) 与本仓 fixture method 字段自相矛盾（「58 件全部 format 主路
	//     读通（无 raw 走查 fallback、无 ABC 解不动）」）。
	// raw 走查的充分理由同段已有：补 FrameScriptAudit 只读根级 DoABC 的
	// 盲区（AS2 时代帧动作 tag 面）——不需要虚构故障来正当化。「查过、无」
	// 与「没查」是两回事，「查过」的叙述里也不能有没发生过的核验情节：
	// 本门钉死该串不得回潮。
	public function test_survey_notes_cite_no_fabricated_reader_failure() {
		var offenders:Array<String> = [];
		for (k in enumerateDogKeys()) {
			var note = surveyNotes().get(k.sym) ?? "";
			if (note.indexOf("Invalid string") != -1) {
				offenders.push(k.sym);
			}
		}
		Assert.equals(0, offenders.length,
			"清查结论账出现「Invalid string」：format/swf 库无此报错串、" +
			"58 件狗族复跑全部 format 主路读通（fixture method 字段原文同记录），" +
			"该核验情节是编造的（issue #353 review-impl 驳回点 A）——raw 走查的" +
			"充分理由是补 FrameScriptAudit 只读根级 DoABC 的盲区，不是免疫不存在的" +
			"故障；implement 删/改写该括号后本门转绿：" + headOf(offenders));
	}

	// 手册同钉（驳回点 A 的另一半）：handbook/architecture/frame-scripts.md
	// #353 节的 implement 复核段写了同款括号，且该节要求「未来任何族的
	// 清空结论照办」——把虚构的工具链故障写进未来清查的流程模板，正是本
	// issue 要消灭的「宣称有据、实际无据」。读 md 与读 fixture/nc_data.php
	// 同通道（eval 允许的仓库文件读，loadRows/manifestDogFiles 先例）。
	public function test_handbook_frame_scripts_page_cites_no_fabricated_reader_failure() {
		var page = File.getContent("handbook/architecture/frame-scripts.md");
		Assert.isTrue(page.indexOf("Invalid string") == -1,
			"handbook/architecture/frame-scripts.md 出现「Invalid string」：" +
			"format/swf 库无此报错串、58 件狗族复跑全部 format 主路读通，raw 走查的" +
			"充分理由是补 FrameScriptAudit 只读根级 DoABC 的盲区（issue #353 " +
			"review-impl 驳回点 A）——删/改写该括号后本门转绿");
	}
}
