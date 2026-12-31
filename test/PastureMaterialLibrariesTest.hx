package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 牧场素材入库对账门（issue #249 write-tests 阶段，对实现前状态失败——
 * 五族此时只有 a6291_1/WildShellNc_v_5 等零星条目）。形状照
 * SeedMaterialLibrariesTest（issue #139）先例：部署目录是权威清单，
 * 测试期枚举，逐 swf 断言 libraries.xml 声明 + assets/legacy-assets.txt
 * 行两件事；不钉 shim 类文件——牧场素材的类名通道机制由 implement
 * 裁量（Animal_1001_1 等名字面与 test/ 假面撞根包名，scan_module_paths
 * 下 src/ 同路径文件根本造不出来，机制必然要绕，钉死 shim 文件形态是
 * 越权设计）。
 *
 * 【消费对账结论】（issue #249 第 1 步，逐文件处置零未决；每条出处
 * 写在下方注释，mc_main.php 行号指
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/mc_main.php）：
 *
 * 入库（有原版消费链，926 件）：
 * - mc/farm/product/p*.swf ×293：ProductContainer.hx getMaterial(
 *   "Product"+id)（legacy Master2 ProductContainer.as:385-410 同链）。
 * - mc/farm/aswf/a*.swf ×594（297 动物 × _0/_1 两档）：Animal.hx:413
 *   getMaterial("Animal_"+type+"_"+d)，url 由 GetCropID.getAnimalURL
 *   拼出（stage 1-2 → a<t>_0.swf、否则 a<t>_1.swf——两档齐全即全族）。
 * - mc/farm/hunter/h_*.swf ×13：Pasturelands.hx:705 requestClass(
 *   "Hunter_"+id, ..., getModule2Url("hunter").url + "h_"+id+".swf")；
 *   mc_main.php:31 hunter module 的 url 正是 mc/farm/hunter/ 目录前缀。
 *   **本件不在 issue 点名普查域内**（普查域列的是 mc/main/hunter_v_1），
 *   但它是同一消费链的真身资产——hunter_v_1 才是死件（见下）； followup
 *   已在 PR 说明向所有者报备。
 * - mc/farm/intel/intel_134.swf：mc_main.php:36 intel module +
 *   GrassCutter.hx:149-154（Grass_<userMCBg>）。
 * - mc/main/upgrade_v_1.swf：mc_main.php:30 upgrade module +
 *   AniScene.hx:62/90。
 * - mc/main/task_v_1.swf：mc_main.php:29 task module + MainCommand.hx:2344。
 * - mc/main/title_v_7.swf：mc_main.php:25 moduleList 启动物料。
 * - mc/main/updateDen/updataDen_v_7.swf + firstIn_v_2.swf：
 *   mc_main.php:112 <updataDen url=... firstOpen=...> +
 *   ResearchWin.hx:685-691 / ResearchFirstOpen.hx:63。
 * - mc/farm/wild/ 素材 20 件（weapon1-7、wildanimal_1/2/3/4/19、
 *   action、drop9、wild_ui_v_10、wild_ui_scene_v_6、wild_ui_title_v_2、
 *   wild_ui_tools_v_3、bg、hallowBg）：mc_main.php:32-35 drop9/
 *   wildanimal/wildaction/wildaweapon 四个 module 行 + wild_v_37.xml 的
 *   场景模块物料（wild_ui_scene_v_6/wild_ui_title_v_2/wild_ui_tools_v_3）
 *   + nc_addon.php:88 wildaweapon 目录前缀。消费方是 #248 收编翻译的
 *   牧场壳/场景模块（wild.com 族）——入库是素材先行，翻译批次随后。
 *
 * 不入库（逐件出处）：
 * - mc/submodule/*.swf ×16：class 级实义 AS3（全量提取 816 个非帧
 *   方法），issue 警告的 main_swfs 收编裁决对象，不按素材入库；
 *   且发行快照 mc_main.php 无 <submodule> 配置节点、ported
 *   checkSubModule 无调用点——原版部署态本来就是死链。
 * - mc/farm/wild/submodule/Hallow_v_0 + hallowAnimal_v_0：万圣节活动
 *   件，wild 四模块与 Master2 反编译全树零 Hallow 引用；活动模块归
 *   module-activities-cut 裁决族。
 * - mc/farm/enemy/mouse.swf：天灾老鼠——原版 Master2 全量反编译零
 *   消费点（无 getModule2Url("mouse") 调用点、无 Enemy_* 符号引用；
 *   ToolData.Enemy_TOTAL 声明后无人赋值），发行版死功能。
 * - mc/main/hunter_v_1.swf：零引用——猎人链路真身是 farm/hunter/h_N
 *   （见上），全树（配置 + Master2/mcloader 反编译 + src）无
 *   hunter_v_1 引用。
 * - mc/main/tmptitle_v_0/v_5：全树零引用（含全部 decompiled 反编译）。
 * - mc/main/windows/flopGift×2 + nokia_v_0：flopGift 开窗链属
 *   module-activities-cut 切割模块（src/mc/view/main/WindowLayer.hx:35-37
 *   反射链恒 null），nokia 的配置属性 INI.data.nokia 在 mc_main.php
 *   不存在且 NokiaIcon 未翻——两条链在移植版都不可达。
 * - mc/main/updateDen/updataDen_v_4 + firstIn_v_0：旧版死副本——
 *   mc_main.php:112 只指 v_7/v_2，全树无 v_4/v_0 引用。
 * - mc/farm/wild/ 四模块（WildShell_v_33/WildScene_v_25/ToolScene_v_24
 *   /WildShellNc_v_5）：main_swfs 翻译批次资产（#248），入库随各自
 *   批次（WildShellNc_v_5 已在库），不在本单范围。
 *
 * 负断言钉死全部「不入库」件：对账翻案必须先改测试（显式决策），
 * 这正是「零未决」的可执行形态。
 */
class PastureMaterialLibrariesTest {
	static final DEPLOY:String = "legacy/deploy/QFarmFlash/source/core/module";

	public function new() {}

	// 权威清单：入库族的 (swf 相对 legacy/deploy/QFarmFlash/ 路径, 库 id)
	// 枚举。库 id = 文件名去 .swf（libraries.xml 头注「id 全局唯一，用
	// swf 文件名去 .swf 后的原名」；全族 926 词逐一对现有 3674 个库 id
	// 查重仅 a6291_1 命中——它已用同 stem 声明，同形顺延无撞名）。
	static function ingestList():Array<{asset:String, id:String}> {
		var out:Array<{asset:String, id:String}> = [];
		var dirs = ["mc/farm/product", "mc/farm/aswf", "mc/farm/hunter"];
		for (d in dirs) {
			for (f in FileSystem.readDirectory(DEPLOY + "/" + d)) {
				if (!StringTools.endsWith(f, ".swf")) {
					continue;
				}
				out.push({asset: "source/core/module/" + d + "/" + f, id: f.substr(0, f.length - 4)});
			}
		}
		// 单件清单（mc_main.php 行号见类头对账）
		for (f in [
			"mc/farm/intel/intel_134.swf",
			"mc/main/upgrade_v_1.swf",
			"mc/main/task_v_1.swf",
			"mc/main/title_v_7.swf",
			"mc/main/updateDen/updataDen_v_7.swf",
			"mc/main/updateDen/firstIn_v_2.swf"
		]) {
			var stem = f.split("/").pop().substr(0, f.split("/").pop().length - 4);
			out.push({asset: "source/core/module/" + f, id: stem});
		}
		// wild 素材（排除四模块——见类头）
		var wildModules = [
			"WildShell_v_33.swf" => true,
			"WildScene_v_25.swf" => true,
			"ToolScene_v_24.swf" => true,
			"WildShellNc_v_5.swf" => true
		];
		for (f in FileSystem.readDirectory(DEPLOY + "/mc/farm/wild")) {
			if (!StringTools.endsWith(f, ".swf") || wildModules.exists(f)) {
				continue;
			}
			out.push({asset: "source/core/module/mc/farm/wild/" + f, id: f.substr(0, f.length - 4)});
		}
		out.sort(function(a, b) return Reflect.compare(a.asset, b.asset));
		return out;
	}

	static function manifestLines():Map<String, Bool> {
		var set = new Map<String, Bool>();
		for (raw in File.getContent("assets/legacy-assets.txt").split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "" && !StringTools.startsWith(line, "#")) {
				set.set(line, true);
			}
		}
		return set;
	}

	static function libraryDecls():Map<String, {path:String, preload:String}> {
		var declared = new Map<String, {path:String, preload:String}>();
		var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
		for (library in project.elementsNamed("library")) {
			declared.set(library.get("id"), {path: library.get("path"), preload: library.get("preload")});
		}
		return declared;
	}

	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 不变式 0（权威清单完整性）：普查域族件数钉死——product 293 /
	// aswf 594 / hunter 13 / 单件 6 / wild 素材 20 = 926。部署包变动
	// 或枚举漏档先红这里。
	public function test_ingest_family_enumerates_926_swfs() {
		var rows = ingestList();
		// 件数出处：部署目录实测（2026-12-15 普查域，issue #249 正文同数；
		// hunter 13 件为消费链真身，见类头）
		Assert.equals(926, rows.length, '入库清单应 926 件（293+594+13+6+20），实际 ${rows.length}');
	}

	// 不变式 1：libraries.xml 逐件有声明，id 同 stem、path 指同步落点、
	// 不带 preload（原版全是运行期按需网络加载——mc_main.php
	// moduleList2 的 statusText  loading 文案、CropLoader 队列加载链
	// 同证；a6291_1 的 preload="true" 是 V1 探路样本遗留（libraries.xml
	// 头注 issue #1），全族唯一既有例外，豁免并注释）。
	public function test_every_ingested_swf_is_declared_in_libraries_xml() {
		var rows = ingestList();
		var declared = libraryDecls();
		var noDecl:Array<String> = [];
		var wrongPath:Array<String> = [];
		var preloaded:Array<String> = [];
		for (row in rows) {
			if (!declared.exists(row.id)) {
				noDecl.push(row.id);
				continue;
			}
			var library = declared.get(row.id);
			if (library.path != "assets/legacy/" + row.asset) {
				wrongPath.push('${row.id}（${library.path}）');
			}
			if (library.preload == "true" && row.id != "a6291_1") {
				preloaded.push(row.id);
			}
		}
		Assert.equals(0, noDecl.length,
			'libraries.xml 缺牧场素材库声明（须与 legacy-assets.txt 同 commit 改）：' + headOf(noDecl));
		Assert.equals(0, wrongPath.length,
			'library path 必须指 assets/legacy/ 下同步脚本的同路径 swf：' + headOf(wrongPath));
		Assert.equals(0, preloaded.length,
			'牧场素材库不得 preload（原版按需网络加载；a6291_1 是 V1 探路遗留的唯一豁免）：' + headOf(preloaded));
	}

	// 不变式 2：assets/legacy-assets.txt 逐件有精确行（按行比对——
	// 子串会被注释行误绿，SeedMaterialLibrariesTest 同款教训）。
	public function test_every_ingested_swf_is_a_line_in_sync_manifest() {
		var rows = ingestList();
		var lines = manifestLines();
		var missing:Array<String> = [];
		for (row in rows) {
			if (!lines.exists(row.asset)) {
				missing.push(row.asset);
			}
		}
		Assert.equals(0, missing.length,
			'assets/legacy-assets.txt 缺行（构建期不同步该 swf，libraries.xml 指向的文件不存在）：' + headOf(missing));
	}

	// 不变式 3：库 id 全局唯一（libraries.xml 头注「id 全局唯一」；
	// 926 个新词加入后撞名会让 Assets.getMovieClip("id:符号") 解析
	// 串库）。
	public function test_library_ids_remain_globally_unique() {
		var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
		var seen = new Map<String, Bool>();
		var dup:Array<String> = [];
		for (library in project.elementsNamed("library")) {
			var id = library.get("id");
			if (seen.exists(id)) {
				dup.push(id);
			}
			seen.set(id, true);
		}
		Assert.equals(0, dup.length, "libraries.xml 库 id 撞名：" + headOf(dup));
	}

	// 负断言：不入库件不得出现在同步清单（对账结论的可执行形态——
	// 逐件出处见类头）。只钉清单不钉 libraries.xml：清单行是构建同步
	// 的唯一来源，行不在即文件不进 assets/legacy/，library 声明了也是
	// 构建红，反向钉反而冗余。
	public function test_excluded_files_are_not_in_sync_manifest() {
		var lines = manifestLines();
		var excluded = [
			// 天灾老鼠：原版死功能（类头出处）
			"source/core/module/mc/farm/enemy/mouse.swf",
			// 旧猎人壳死件：真身是 farm/hunter/h_N
			"source/core/module/mc/main/hunter_v_1.swf",
			// tmptitle 双件：全树零引用
			"source/core/module/mc/main/tmptitle_v_0.swf",
			"source/core/module/mc/main/tmptitle_v_5.swf",
			// 翻牌礼窗/nokia：切割模块与缺配置死链
			"source/core/module/mc/main/windows/flopGift.swf",
			"source/core/module/mc/main/windows/flopGift_v_5.swf",
			"source/core/module/mc/main/windows/nokia_v_0.swf",
			// updateDen 旧版死副本：mc_main.php:112 只指 v_7/v_2
			"source/core/module/mc/main/updateDen/updataDen_v_4.swf",
			"source/core/module/mc/main/updateDen/firstIn_v_0.swf",
			// 万圣节活动件：零引用 + 活动切割族
			"source/core/module/mc/farm/wild/submodule/Hallow_v_0.swf",
			"source/core/module/mc/farm/wild/submodule/hallowAnimal_v_0.swf"
		];
		// submodule 16 件枚举目录（class 级 AS3，归 main_swfs 收编裁决）
		for (f in FileSystem.readDirectory(DEPLOY + "/mc/submodule")) {
			if (StringTools.endsWith(f, ".swf")) {
				excluded.push("source/core/module/mc/submodule/" + f);
			}
		}
		var present:Array<String> = [];
		for (asset in excluded) {
			if (lines.exists(asset)) {
				present.push(asset);
			}
		}
		Assert.equals(0, present.length,
			"不入库件混进了同步清单（消费对账结论被违反，逐件出处见类头）：" + headOf(present));
	}

	// 负断言补：submodule 目录必须仍是 16 件（issue 普查域口径——
	// 目录内容变了说明部署包/裁决前提变了，对账要重开）。
	public function test_submodule_family_still_has_16_swfs() {
		var count = 0;
		for (f in FileSystem.readDirectory(DEPLOY + "/mc/submodule")) {
			if (StringTools.endsWith(f, ".swf")) {
				count++;
			}
		}
		// 出处：issue #249 正文普查口径「mc/submodule/* 16」+ 部署目录实测
		Assert.equals(16, count, 'mc/submodule 应 16 件（issue 普查口径），实际 $count');
	}
}
