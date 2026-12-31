package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 种子物料链全族一致性门（issue #139：背包种子加载与播种 1/3）。
 *
 * 【被钉的故障形态】背包种子瓦片永远「加载中」、点种子无反应无法播种，
 * 两个症状同一根因——种子物料链的类名通道断裂（issue #139 归因，已验证）：
 * - 请求名：MaterialProxy 对 ITEM_TYPE_SEED 走 RSLManager.requestClass(
 *   getSeedName(cId), setCrop, getSeedUrl)（legacy/decompiled/main3_v_221/
 *   scripts/common/view/MaterialProxy.as:126-130），getSeedName =
 *   "Crop_"+cId+"_Seed"（Settings.as:80-83 = src/common/Settings.hx:87-89）；
 * - 解析只认编译期类表：requestClass 先查 getClass →
 *   ApplicationDomain.hasDefinition = Type.resolveClass
 *   （src/com/qzone/qfa/managers/ResourceManager.hx:123）。库加载完重查仍
 *   null → 再注册监听再 load → RSLLoader._urls 去重吞掉二次加载
 *   （src/com/qzone/corelib/net/RSLLoader.hx:108）→ setCrop 永不回调，
 *   即 handbook/lessons/index.md:1024-1028 的死锁形态；
 * - 下游：MaterialProxy._loaded 恒 false → 瓦片的 ItemLoading 不隐藏、
 *   PackItem.onChildClick 首行守卫静默吞掉点击（legacy/decompiled/
 *   warehouse_v_23/scripts/module/warehouse/bag/PackItem.as:41-43 =
 *   src/module/warehouse/bag/PackItem.hx:50-53）→ CHILD_CLICK 不发、
 *   播种请求链起不来。
 *
 * 【权威清单】部署包 allcrops 目录的 Crop_<id>_Seed.swf 全族 762 个
 * （// issue #139 已核实：id 全部 <2000、最大 1208，与背包种子下发
 * legacy/deploy/QFarmFlash/source/core/source/nc/mod/
 * repertory_getuserseed.php:11 的 $key<2000 过滤一致——超出该域的 id 不会
 * 进背包种子页签）。遍历清单逐个断言四件事：
 * (a) src/Crop_<id>_Seed.hx 存在且 ctor 调 SymbolClass.bind——库名参数必须
 *     同名（// issue #139【做什么】1）；第三参符号名按 tools/dump_swf.php
 *     逐个实测、导出名与类名不一致的按实际名绑定（文件头注释说明），故
 *     不钉第三参。这些 swf 还导出 qzone.ui.Crop（IDE stub），按同形状
 *     Crop_1_0 生长库先例不建 shim，不在本门范围。
 * (b) 根目录 libraries.xml 声明对应 id（path 指对同步落点；不带 preload，
 *     原版按需网络加载，handbook/architecture/assets.md）。
 * (c) assets/legacy-assets.txt 有对应行（与 libraries.xml 同 commit 改，
 *     否则构建期不同步该 swf）。
 * (d) src/shim/SymbolClass.hx 的 dceAnchor 表含该类引用（// issue #139
 *     【做什么】3：-dce full 下零引用的 @:keep shim 会被裁剪，表现与没翻译
 *     一样；现有 Crop_1_0/Crop_2_Seed 等条目同形态）。
 *
 * 【为什么文件文本扫描而非反射】dceAnchor 是 #if !eval，且 762 个 shim 在
 * eval 上编译期零引用、不进类型表（ModuleWaterTest.hx:45 的编译锚先例：
 * eval 是「无资源」环境，锚不能翻掉该前提），Type.resolveClass 在 eval 探
 * 不到任何一族成员——(a)(d) 只能照 StartupModuleLibrariesTest 的文件扫描
 * 先例读文件钉。
 *
 * 现状（write-tests 阶段）：全族只有 Crop_2_Seed（#9 入库，shim 由 #111
 * 收获飘字族补——2b0c0936）与 Crop_7_Seed（#124）两个先例条目，其余缺位，
 * (a)-(d) 对缺位全红；implement 全族生成入库后转绿（重叠的两条不重复
 * 添加，issue #139 重叠提示）。
 */
class SeedMaterialLibrariesTest {
	// 部署包的种子素材目录（权威清单所在地）
	static final ALLCROPS_DIR:String = "legacy/deploy/QFarmFlash/source/core/module/ui/allcrops";
	// swf 相对 legacy/deploy/QFarmFlash/ 的路径（legacy-assets.txt 的行形态）
	static final ASSET_DIR:String = "source/core/module/ui/allcrops";
	// issue #139 已核实的全族大小（见类头【权威清单】）
	static final FAMILY_SIZE:Int = 762;

	public function new() {}

	// 权威清单（// issue #139【做什么】1）：allcrops 目录下文件名形如
	// Crop_<id>_Seed.swf 的全部成员，行 = {id 数值, 同名类/库名}。id 数值
	// 升序排——readDirectory 的 fs 序不可依赖，失败报告要确定。目录读不到
	// 时抛错，由各用例的 catch 统一转失败断言。
	static function enumerateSeedFamily():Array<{id:Int, className:String}> {
		var rows:Array<{id:Int, className:String}> = [];
		var re = new EReg("^Crop_([0-9]+)_Seed\\.swf$", "");
		for (file in FileSystem.readDirectory(ALLCROPS_DIR)) {
			if (!re.match(file)) {
				continue;
			}
			rows.push({id: Std.parseInt(re.matched(1)), className: "Crop_" + re.matched(1) + "_Seed"});
		}
		rows.sort(function(a, b) return a.id - b.id);
		return rows;
	}

	// 类名同族的 swf 相对部署包路径（legacy-assets.txt 的行、libraries.xml
	// path 的一段）
	static function assetPathOf(className:String):String {
		return ASSET_DIR + "/" + className + ".swf";
	}

	// 失败清单摘要：全族 762 项全列会淹没报告，只列前 10 个 + 总数。
	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 不变式 0（表形状）：权威清单全族完整性。部署包更新增删种子时本条
	// 先红——新增的 Crop_<id>_Seed.swf 必须同步建 shim/声明/清单行/锚
	// （后续四条逐个对账），族员缺位不再静默漏网。
	public function test_allcrops_seed_family_enumerates_762_seed_swfs() {
		var rows = null;
		try {
			rows = enumerateSeedFamily();
		} catch (e:Dynamic) {
			Assert.fail('读不到 ${ALLCROPS_DIR}（测试须从仓库根目录跑）：${e}');
			return;
		}
		// issue #139：部署包共 762 个 Crop_<id>_Seed.swf（已核实）
		Assert.equals(FAMILY_SIZE, rows.length,
			'allcrops 的 Crop_<id>_Seed.swf 应共 ${FAMILY_SIZE} 个（issue #139 已核实，'
			+ 'id 全部 <2000、与 repertory_getuserseed.php:11 背包过滤一致），'
			+ '实际 ${rows.length} 个');
	}

	// 不变式 1（(a)，// issue #139【做什么】1）：每个种子 swf 有同名符号 shim
	// 类，ctor 绑同名库（SymbolClass.bind(this, "Crop_<id>_Seed", <符号名>)，
	// 第三参按 dump_swf.php 实测可 ≠ 类名，不钉）。shim 缺席 = requestClass
	// 只认的编译期类表恒 miss → RSLLoader._urls 去重吞掉二次加载、setCrop
	// 永不回调 → 种子瓦「加载中」卡死、点击被 PackItem.hx:50-53 守卫吞掉。
	public function test_every_seed_swf_has_same_named_shim_class_with_bind() {
		var rows = null;
		try {
			rows = enumerateSeedFamily();
		} catch (e:Dynamic) {
			Assert.fail('读不到 ${ALLCROPS_DIR}（测试须从仓库根目录跑）：${e}');
			return;
		}
		var noClass:Array<String> = [];
		var noBind:Array<String> = [];
		for (row in rows) {
			var shim = "src/" + row.className + ".hx";
			if (!FileSystem.exists(shim)) {
				noClass.push(row.className);
				continue;
			}
			var content = File.getContent(shim);
			if (content.indexOf('SymbolClass.bind(this, "${row.className}"') == -1) {
				noBind.push(row.className);
			}
		}
		Assert.equals(0, noClass.length,
			'src/ 缺种子符号 shim 类（MaterialProxy 的 requestClass 只认编译期类表，'
			+ '同名类缺席即 setCrop 永不回调——种子瓦「加载中」卡死、点击被 '
			+ 'PackItem.hx:50-53 守卫吞掉）：${headOf(noClass)}');
		Assert.equals(0, noBind.length,
			'shim 类缺同库名的 SymbolClass.bind（库拉起后素材挂不回实例，瓦片仍空白）：'
			+ headOf(noBind));
	}

	// 不变式 2（(b)，// issue #139【做什么】2）：每个种子 swf 在 libraries.xml
	// 声明为资产库——id = 文件名去 .swf（shim 的 SymbolClass.bind 按需拉起
	// 同名库），path 指 scripts/sync-legacy-assets.sh 在 assets/legacy/ 下的
	// 落点；不带 preload（原版按需网络加载，handbook/architecture/assets.md；
	// 762 库全量预载会改启动行为）。Crop_2_Seed（#9）与 Crop_7_Seed（#124）
	// 两行已在，生成时去重保留其一（issue #139 重叠提示）。
	public function test_seed_libraries_are_declared_with_matching_path_and_no_preload() {
		var rows = null;
		try {
			rows = enumerateSeedFamily();
		} catch (e:Dynamic) {
			Assert.fail('读不到 ${ALLCROPS_DIR}（测试须从仓库根目录跑）：${e}');
			return;
		}
		var declared = new Map<String, {path:String, preload:String}>();
		try {
			var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
			for (library in project.elementsNamed("library")) {
				declared.set(library.get("id"), {path: library.get("path"), preload: library.get("preload")});
			}
		} catch (e:Dynamic) {
			Assert.fail('读不到 libraries.xml（测试须从仓库根目录跑）：${e}');
			return;
		}
		var noDecl:Array<String> = [];
		var wrongPath:Array<String> = [];
		var preloaded:Array<String> = [];
		for (row in rows) {
			if (!declared.exists(row.className)) {
				noDecl.push(row.className);
				continue;
			}
			var library = declared.get(row.className);
			if (library.path != "assets/legacy/" + assetPathOf(row.className)) {
				wrongPath.push(row.className);
			}
			if (library.preload == "true") {
				preloaded.push(row.className);
			}
		}
		Assert.equals(0, noDecl.length,
			'libraries.xml 缺种子库声明（shim 构造器 SymbolClass.bind 按需拉起同名库，'
			+ '未声明的库取不到，种子图仍空白；须与 legacy-assets.txt 同 commit 改）：'
			+ headOf(noDecl));
		Assert.equals(0, wrongPath.length,
			'library path 必须指 assets/legacy/ 下同步脚本的同路径 swf：${headOf(wrongPath)}');
		Assert.equals(0, preloaded.length,
			'种子库不得 preload="true"（原版按需网络加载，全量预载 762 库会改启动行为）：'
			+ headOf(preloaded));
	}

	// 不变式 3（(c)，// issue #139【做什么】2）：每个种子 swf 是
	// assets/legacy-assets.txt 的一行（完整相对路径）。按行精确比对而非子串
	// 包含：清单的分组注释会提到 swf 文件名（如 Crop_2_Seed.swf），子串判定
	// 会误绿。
	public function test_every_seed_swf_is_a_line_in_sync_manifest() {
		var rows = null;
		try {
			rows = enumerateSeedFamily();
		} catch (e:Dynamic) {
			Assert.fail('读不到 ${ALLCROPS_DIR}（测试须从仓库根目录跑）：${e}');
			return;
		}
		var manifest:String;
		try {
			manifest = File.getContent("assets/legacy-assets.txt");
		} catch (e:Dynamic) {
			Assert.fail('读不到 assets/legacy-assets.txt（测试须从仓库根目录跑）：${e}');
			return;
		}
		var lineSet = new Map<String, Bool>();
		for (raw in manifest.split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "") {
				lineSet.set(line, true);
			}
		}
		var noLine:Array<String> = [];
		for (row in rows) {
			if (!lineSet.exists(assetPathOf(row.className))) {
				noLine.push(assetPathOf(row.className));
			}
		}
		Assert.equals(0, noLine.length,
			'assets/legacy-assets.txt 缺行（构建期不同步该 swf，libraries.xml 指向的'
			+ '文件不存在）：${headOf(noLine)}');
	}

	// 不变式 4（(d)，// issue #139【做什么】3）：全部 shim 类引用进
	// src/shim/SymbolClass.hx 的 dceAnchor 表（现有 Crop_1_0/Crop_2_Seed 等
	// 条目同形态）。-dce full 下零引用的 @:keep 类会被裁剪，漏锚的表现与没
	// 翻译一样；表是 #if !eval，eval 反射探不到（见类头），按文件文本扫描钉。
	public function test_every_seed_shim_class_is_in_dce_anchor() {
		var rows = null;
		try {
			rows = enumerateSeedFamily();
		} catch (e:Dynamic) {
			Assert.fail('读不到 ${ALLCROPS_DIR}（测试须从仓库根目录跑）：${e}');
			return;
		}
		var anchorSource:String;
		try {
			anchorSource = File.getContent("src/shim/SymbolClass.hx");
		} catch (e:Dynamic) {
			Assert.fail('读不到 src/shim/SymbolClass.hx（测试须从仓库根目录跑）：${e}');
			return;
		}
		var noAnchor:Array<String> = [];
		for (row in rows) {
			if (anchorSource.indexOf(row.className) == -1) {
				noAnchor.push(row.className);
			}
		}
		Assert.equals(0, noAnchor.length,
			'src/shim/SymbolClass.hx 的 dceAnchor 表缺类引用（-dce full 下零引用 shim '
			+ '被裁剪，表现与没翻译一样）：${headOf(noAnchor)}');
	}
}
