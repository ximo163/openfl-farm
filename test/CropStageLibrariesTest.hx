package;

import haxe.Json;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 作物生长档符号 shim 全族一致性门（issue #181：真机作物不可见）。
 *
 * 【被钉的故障形态】真机（2026-12-04 所有者 APK 实测）：地里看不见作物
 * 本体、「可摘」标记照常出现。对照实验：停在 0 档的种子可见、进入 ≥1 档
 * 的作物不可见——正对差集：0 档在无 m0 的作物上走公共分支类 Crop_1_0
 * （已存在），≥1 档走自家分支类 Crop_<cId>_<n>（除白萝卜 cId=2 的 3 个
 * 手写 shim 外全族缺位）。「可摘」标记是 LandItemRender 的独立部件、不
 * 依赖作物本体，所以「能摘、看不见」。
 *
 * 【类名通道】Crop.setState（Crop.hx:78-111 = Crop.as:74-124）的自家分支
 * 走 RSLManager.requestClass(this._cropName + "_" + this._classStep, …)
 * （Crop.hx:108），_cropName = "Crop_" + cId（Settings.getCropName，
 * Settings.hx:188-190）。requestClass 先查编译期类表（Type.resolveClass，
 * RSLManager.hx:132——openfl 的 ApplicationDomain.hasDefinition 即它）：
 * 类名 miss → 网络加载分支、RSLLoader._urls 去重吞掉二次加载，
 * onCropLoaded 永不回调；即使回调，Crop.hx:189-200 的 RSLManager.getClass
 * 照样 null、什么都不挂。
 *
 * 【可达类名全集：从数据推导，不从目录推】权威清单是 nc_data.php 的
 * crops 表 + assets 表（客户端同源消费：ConfigMerger.parseXMLData 对
 * type="json" 走 parseJSONData、对 assets 逐 <asset> 收成 id→src，
 * ConfigMerger.hx:90-108；mergeConfig 再 mergeCommonNode("assets") :117 /
 * mergeJsonArrayNode("crops") :121）。allcrops 目录里躺着远多于可达集的
 * swf——**目录有文件 ≠ 可达**（cId=2 的 Crop_2_0.swf/Crop_2_4.swf 就在
 * 目录里，但 asset_id 没列 m0/m4，原版对它走公共分支），以 asset_id 为准。
 * 对每个 cId 按 setState 的分支逻辑枚举：
 * - 档位域 {0,1,2,3,6}：classStep 折叠 3/4/5→3（Crop.hx:89-91），4 档
 *   类名不可达；cropStatus≥7（枯死）先被 updateLandItem 抬到 6
 *   （FarmLandsView.hx:184-185）。
 * - 0 档自家 ⟺ m0 可解（specialGrow 的 SG_SPECIAL_SEED 族，判据就是
 *   getAssetUrl(m0) 真假，GetCropID.hx:464-488）；**列了 m0 但 assets 表
 *   无该条目 = 无 m0**（cId=454 的 m0="9712"，nc_data.php:6410，grep
 *   id="9712" 无果）。
 * - 6 档自家 ⟺ m4 可解（SG_SPECIAL_DEAD 族）；URL 经 getCropUrl 的 6→4
 *   折叠取 asset_id.m4（GetCropID.hx:161-162）——6 档类名配 _4 库
 *   （Crop_1_6 配 Crop_1_4 库的先例形态，src/Crop_1_6.hx）。
 * - 1/2/3 档恒自家（else 支不带 specialGrow 条件，Crop.hx:108）；URL 取
 *   asset_id.m<n>，缺档回退 cropUrl + publicCropPrefix + n + ".swf" =
 *   module/ui/allcrops/Crop_1_<n>.swf（GetCropID.hx:163-168 +
 *   nc_addon.php:94-95）——类名仍自家、库却是公共库。
 * 公共分支类（Crop_1_0 / Crop_1_6）不进全集（publicCropPrefix 拼出），
 * 单独回归钉（见 test_public_branch_stage_classes_stay_registered）。
 *
 * 【族形（2026-12-05 实测：本测试撰写日对部署包全量复跑核对——nc_data.php
 * 全表推导 + tools/dump_swf.php 扫全部 2790 个可达库的 SymbolClass 导出）】
 * crops 表 753 行；自家可达类名 2817 = 753×3（1/2/3 档）+ 311（m0 可解
 * 0 档）+ 247（m4 可解 6 档）；库 2790 个；2783 条恰好导出与类名同名的
 * 符号（零例外），34 条异常（ANOMALIES 钉死，见其注释）——原版 Flash
 * 同样拿不到这些类，生成器跳过、不建 shim：按实际导出名编绑（如拿
 * Crop_1009_0 顶 Crop_1011_0）= 给原版没有的可见性（fish_10 教训）。
 * 异常只占用 7 个库（ANOMALIES 注释列出），跳过它们不会欠登记任何库；
 * 公共回退库 Crop_1_1/1_2/1_3 与 cId=1 的正常条目共享（nc_data.php:6020
 * 的 m1/m2/m3 → :2755-2757），无论如何都会登记。部署包增删时本门的族形
 * 断言先红——族员变化必须重跑生成器，不再静默漏网。
 *
 * 【逐条四件套断言（照 SeedMaterialLibrariesTest #139 同形）】对 2783 个
 * 非异常条目断言：(a) src/<类名>.hx 存在且 ctor 里
 * SymbolClass.bind(this, "<库 id>", "<类名>")——符号名=类名：requestClass/
 * getClass 按类名查定义，导出里找得到的一定就叫类名；(b) src/shim/
 * SymbolClass.hx 的 dceAnchor 表有类引用（-dce full 下零引用的 @:keep 类
 * 会被裁剪，表现与没翻一样）；(c) libraries.xml 有 <library>（id=库名、
 * path 指 assets/legacy/ 同步落点、不 preload——原版按需网络加载）；(d)
 * assets/legacy-assets.txt 有行（按行精确比对而非子串包含：清单的分组
 * 注释会提到 swf 文件名，子串判定会误绿）。为何文件文本扫描而非反射：
 * dceAnchor 表是 #if !eval，且全族 shim 在 eval 上编译期零引用、不进类型
 * 表（SeedMaterialLibrariesTest 同论）。库 id 取 asset src 的 swf 文件名
 * 去 .swf（libraries.xml 约定）。
 *
 * 现状（write-tests 阶段）：生长档 shim 只有 Crop_1_0/Crop_1_6（公共分支）
 * 与 Crop_2_1/2/3（#8 手写）5 个——四件套断言对缺位全红；implement 按
 * issue #181 交付生成器（数据推导 + dump 实测符号 + 跳过 ANOMALIES）后
 * 转绿。
 */
class CropStageLibrariesTest {
	// 权威数据源：<crops> JSON 载荷 + <asset> 表都在这一个文件里
	//（legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php）
	static final NC_DATA_PATH:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";
	// assets 表 src 的 "$url/" 是 PHP 侧站点根前缀（web_root =
	// deploy/QFarmFlash/source/core，legacy/manifest.json），剥掉后即
	// legacy/deploy/QFarmFlash/ 的仓库相对路径 = legacy-assets.txt 行形态
	//（与 CropLifecycleLibrariesTest 同源口径）
	static final WEB_ROOT_PREFIX:String = "source/core/";
	// getCropUrl 缺档回退的两段常量（nc_addon.php:94-95）
	static final CROP_URL:String = "module/ui/allcrops/";
	static final PUBLIC_CROP_PREFIX:String = "Crop_1_";
	// 族形实测常量（出处见类头【族形】；部署包更新时这里先红）
	static final CROP_ROWS:Int = 753;
	static final REACHABLE_CLASS_NAMES:Int = 2817;
	static final STAGE0_CLASS_NAMES:Int = 311;
	static final STAGE123_CLASS_NAMES:Int = 2259;
	static final STAGE6_CLASS_NAMES:Int = 247;
	static final DISTINCT_LIBRARIES:Int = 2790;
	static final ANOMALY_CLASS_NAMES:Int = 34;

	// 34 个异常类名（升序；全集里仅有的拿不到同名符号导出的条目）。
	// 分组原因（dump/nc_data 实测逐条核对，2026-12-05）：
	// - 换名导出：Crop_1011_0.swf 实导 Crop_1009_0（+ qzone.ui.Crop stub）
	//   ——不得按实际名编绑（fish_10 教训）；
	// - 公共回退库（导出的是 Crop_1_<n> 不是 Crop_<cId>_<n>）：cId=120
	//   asset_id 空（nc_data.php:6138）与 cId=2001–2008（type 11 卡，
	//   asset_id 只有 m 键，如 :6715 的 m=4529——Crop.setState 不按 type
	//   筛）的 1/2/3 档全部回退 module/ui/allcrops/Crop_1_<n>.swf；
	// - asset 条目悬空（src 指向部署包里不存在的 swf）：8615→:3009、
	//   8181→:4064、8180→:4080、8182→:4088；
	// - 库零导出（swf 在、SymbolClass 空）：Crop_566_3 / Crop_577_3。
	// 这 34 条只占 7 个库（Crop_1011_0/262_3/566_3/567_3/570_3/572_3/577_3），
	// 其余异常行的库是公共回退库、与 cId=1 的正常条目共享——跳过异常行
	// 不会欠登记任何库。
	static final ANOMALIES:Array<String> = [
		"Crop_1011_0",
		"Crop_120_1", "Crop_120_2", "Crop_120_3",
		"Crop_2001_1", "Crop_2001_2", "Crop_2001_3",
		"Crop_2002_1", "Crop_2002_2", "Crop_2002_3",
		"Crop_2003_1", "Crop_2003_2", "Crop_2003_3",
		"Crop_2004_1", "Crop_2004_2", "Crop_2004_3",
		"Crop_2005_1", "Crop_2005_2", "Crop_2005_3",
		"Crop_2006_1", "Crop_2006_2", "Crop_2006_3",
		"Crop_2007_1", "Crop_2007_2", "Crop_2007_3",
		"Crop_2008_1", "Crop_2008_2", "Crop_2008_3",
		"Crop_262_3",
		"Crop_566_3", "Crop_567_3", "Crop_570_3", "Crop_572_3", "Crop_577_3",
	];

	public function new() {}

	// ------------------------------------------------------------------
	// 期望侧推导（纯逻辑：nc_data.php → 可达三元组全集）
	// ------------------------------------------------------------------

	static var derivedCache:Array<{className:String, library:String, path:String}> = null;

	// 读取/数据形状意外一律 throw，由各用例 catch 转 Assert.fail
	static function derivedEntries():Array<{className:String, library:String, path:String}> {
		if (derivedCache == null) {
			derivedCache = deriveReachable();
		}
		return derivedCache;
	}

	// <crops type="json"> 的 CDATA 载荷 → crops 行数组。载荷形如
	// {"crops":[…]}（实测：nc_data.php:6020 起每行一个作物对象），行内字段
	// 实形见 :6020（{"asset_id": {"m1": "5478", …}, …, "id": 1, …}）。config
	// 侧同源消费走 ConfigMerger.parseJSONData（ConfigMerger.hx:94-95 分派）。
	static function cropRows(text:String):Array<Dynamic> {
		var re = new EReg("<crops type=\"json\">[ \t\r\n]*<!\\[CDATA\\[(.*?)\\]\\]>", "s");
		if (!re.match(text)) {
			throw "nc_data.php 里找不到 <crops type=\"json\"> 的 CDATA 载荷";
		}
		var payload:Dynamic = Json.parse(re.matched(1));
		var rows:Dynamic = Reflect.field(payload, "crops");
		if (rows == null) {
			throw "crops 载荷里没有 crops 数组";
		}
		return rows;
	}

	// <asset id src/> 逐条收成 id → src（ConfigMerger.parseXMLData 的逐元素
	// 子循环同款，ConfigMerger.hx:99-105）。5920 条实测全为
	// <asset id="N" src="…"/> 一字不差的形状、每条独占一行（2026-12-05
	// python 对拍核实：5920 命中、5919 唯一 id——id 947 真重复，重复写 Map
	// 同值无副作用）。
	// 逐行扫 + "g" 标志 + 零宽护栏，三者缺一不可（2026-12-05 eval probe
	// 实证，对拍 tools/tools/DynWriteScan.hx:97-105 foreachMatch 惯用形）：
	//   - 不带 "g" 的 matchSub(text, pos) 永远只回第一个命中（pos 形同虚
	//     设），按 matchedPos 前进 pos 的循环一次也逃不出去——整文本死循环
	//     （probe 实测挂在第一条命中上）；
	//   - 带 "g" 的 matchSub 按全局序回命中且忽略 pos 作为硬锚（同一命中会
	//     对连续多个 pos 重复上报），唯一可靠的前进式是「命中终点与 pos 的
	//     较大者」——DynWriteScan 的零宽护栏同款；
	//   - 整文本 matchSub 的单次成本随文本长度走（O(n·k)，probe 实测 90 万
	//     字符 48s），逐行把每次匹配的文本压回一行、总耗时 0.06s——语义
	//     不变（行内标签不跨行，见上）。
	static function assetSrcMap(text:String):Map<String, String> {
		var map = new Map<String, String>();
		var re = new EReg("<asset id=\"([0-9]+)\" src=\"([^\"]+)\"/>", "g");
		for (line in text.split("\n")) {
			var pos = 0;
			while (pos <= line.length && re.matchSub(line, pos)) {
				map.set(re.matched(1), re.matched(2));
				var matched = re.matchedPos();
				var end = matched.pos + matched.len;
				pos = end > pos ? end : pos + 1; // 零宽命中防死循环
			}
		}
		return map;
	}

	// GetCropID.getAssetUrl 语义（GetCropID.hx:299-341）：键缺位、表里无该
	// 条目、src 为空 → 一律按假处理（档缺）。specialGrow 与 getCropUrl 的
	// 档位判定全经它，所以「asset_id 列了键但表里无该条目」＝无该档
	//（cId=454 的 m0="9712" 即此，nc_data.php:6410）。asset_id 缺行/null
	// 时按空对象处理——与客户端 getAssetUrl(null) 落假同语义。
	static function resolvableSrc(srcMap:Map<String, String>, assetId:Dynamic, key:String):String {
		var id = Reflect.field(assetId, key);
		if (id == null) {
			return null;
		}
		var src = srcMap.get(Std.string(id));
		if (src == null || src == "") {
			return null;
		}
		return src;
	}

	// assets 表 src 剥 "$url/"（PHP 站点根前缀）→ web_root 相对路径。回退
	// URL（cropUrl + …，nc_addon.php:94-95）本来就相对站点根，无需剥。
	static function assetWebRel(src:String):String {
		if (!StringTools.startsWith(src, "$url/")) {
			throw "asset src 不带 $url/ 前缀（web_root 映射失效）：" + src;
		}
		return src.substr("$url/".length);
	}

	// (类名, 库 id, 仓库相对 path) 三元组。类名 = Settings.getCropName + "_"
	// + classStep（Crop.hx:108 的拼法）；库 id = src 的 swf 文件名去 .swf
	//（libraries.xml 约定，Crop_1_6 配 Crop_1_4 库先例）；path = web_root
	// 相对路径（legacy-assets.txt 行形态）。
	static function stageEntry(cId:Int, classStep:Int, webRel:String):{className:String, library:String, path:String} {
		if (!StringTools.endsWith(webRel, ".swf")) {
			throw "生长档 asset 不是 .swf 路径：" + webRel;
		}
		var from = webRel.lastIndexOf("/") + 1;
		var library = webRel.substr(from, webRel.length - from - ".swf".length);
		return {
			className: "Crop_" + cId + "_" + classStep,
			library: library,
			path: WEB_ROOT_PREFIX + webRel
		};
	}

	// 可达三元组全集（推导规则与出处见类头【可达类名全集】），按类名升序
	// 排序——失败报告的次序要确定，不能依赖数据行序。
	static function deriveReachable():Array<{className:String, library:String, path:String}> {
		var text = File.getContent(NC_DATA_PATH);
		var rows = cropRows(text);
		var srcMap = assetSrcMap(text);
		var entries:Array<{className:String, library:String, path:String}> = [];
		for (row in rows) {
			var cId = Std.parseInt(Std.string(Reflect.field(row, "id")));
			if (cId == null) {
				throw "crop 行的 id 不可解析：" + Std.string(Reflect.field(row, "id"));
			}
			var assetId:Dynamic = Reflect.field(row, "asset_id");
			// 0 档自家 ⟺ m0 可解（specialGrow SG_SPECIAL_SEED 族）
			var m0 = resolvableSrc(srcMap, assetId, "m0");
			if (m0 != null) {
				entries.push(stageEntry(cId, 0, assetWebRel(m0)));
			}
			// 1/2/3 档恒自家；URL = asset_id.m<n>，缺档回退公共库
			for (step in [1, 2, 3]) {
				var url = resolvableSrc(srcMap, assetId, "m" + step);
				entries.push(stageEntry(cId, step,
					url != null ? assetWebRel(url) : CROP_URL + PUBLIC_CROP_PREFIX + step + ".swf"));
			}
			// 6 档自家 ⟺ m4 可解（SG_SPECIAL_DEAD 族）；URL 按 getCropUrl
			// 的 6→4 折叠取 m4（GetCropID.hx:161-162），类名仍 6
			var m4 = resolvableSrc(srcMap, assetId, "m4");
			if (m4 != null) {
				entries.push(stageEntry(cId, 6, assetWebRel(m4)));
			}
		}
		entries.sort(function(a, b) {
			return a.className < b.className ? -1 : a.className > b.className ? 1 : 0;
		});
		return entries;
	}

	// 某个 cId 的推导条目（"Crop_<cId>_" 前缀带 _ 终结符——cId=45 不会误收
	// 454 的条目、cId=1 不会误收 11 的）
	static function entriesOf(entries:Array<{className:String, library:String, path:String}>, cId:Int):Array<{className:String, library:String, path:String}> {
		var prefix = "Crop_" + cId + "_";
		return entries.filter(function(e) return StringTools.startsWith(e.className, prefix));
	}

	static function anomalySet():Map<String, Bool> {
		var set = new Map<String, Bool>();
		for (name in ANOMALIES) {
			set.set(name, true);
		}
		return set;
	}

	// 失败清单摘要：全族数千项全列会淹没报告，只列前 10 个 + 总数
	//（SeedMaterialLibrariesTest.headOf 同形）
	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? head + " 等（仅列前 10，共 " + names.length + " 个）" : head;
	}

	// 词边界内的标识符出现检查（gen_seed_shims.py 的 dceAnchor 追加判据
	// 同款）：裸 indexOf 会把 Crop_2_1 误认成 Crop_2_16 这类长名片段。
	// 注释里的提及也算（生成器同款语义：已提及即不重复追加）。
	static function hasIdentifier(source:String, name:String):Bool {
		var pos = source.indexOf(name);
		while (pos != -1) {
			var beforeOk = pos == 0 || !isWordChar(source.charCodeAt(pos - 1));
			var after = pos + name.length;
			var afterOk = after == source.length || !isWordChar(source.charCodeAt(after));
			if (beforeOk && afterOk) {
				return true;
			}
			pos = source.indexOf(name, pos + 1);
		}
		return false;
	}

	static function isWordChar(code:Int):Bool {
		return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || code == 95;
	}

	// 推导入口，各用例共用；失败即 Assert.fail + return null（后续断言跳过）
	static function requireDerived():Array<{className:String, library:String, path:String}> {
		var entries = null;
		try {
			entries = derivedEntries();
		} catch (e:Dynamic) {
			Assert.fail("可达三元组推导失败（读不到 " + NC_DATA_PATH + " 或数据形状意外；测试须从仓库根目录跑）：" + e);
		}
		return entries;
	}

	// ------------------------------------------------------------------
	// 用例
	// ------------------------------------------------------------------

	// 不变式 0（推导自检）：族形实测数。crops 行数、各档位类名数、库去重数
	// 全部对上 2026-12-05 的实测值；ANOMALIES 名单自洽（34 个、无重复、逐个
	// 都在推导全集里——名单笔误在这里现形，不会静默放过）。部署包增删时
	// 本条先红：族员变化必须重跑生成器并重对这份名单。
	public function test_derivation_enumerates_verified_family_shape() {
		var rows:Array<Dynamic> = null;
		try {
			rows = cropRows(File.getContent(NC_DATA_PATH));
		} catch (e:Dynamic) {
			Assert.fail("读不到 " + NC_DATA_PATH + " 的 crops 载荷（测试须从仓库根目录跑）：" + e);
			return;
		}
		Assert.equals(CROP_ROWS, rows.length,
			"crops 表行数应为 " + CROP_ROWS + "（2026-12-05 实测；nc_data.php <crops type=\"json\"> 载荷），"
			+ "实际 " + rows.length + "——部署包更新须重查全族");
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		Assert.equals(REACHABLE_CLASS_NAMES, entries.length,
			"自家分支可达类名应共 " + REACHABLE_CLASS_NAMES + " 个（753×3 档 1/2/3 + 311 个 m0 可解 0 档 "
			+ "+ 247 个 m4 可解 6 档，2026-12-05 实测），实际 " + entries.length + " 个");
		var stage0 = 0;
		var stage123 = 0;
		var stage6 = 0;
		var libs = new Map<String, Bool>();
		for (entry in entries) {
			if (StringTools.endsWith(entry.className, "_0")) {
				stage0++;
			} else if (StringTools.endsWith(entry.className, "_6")) {
				stage6++;
			} else {
				stage123++;
			}
			libs.set(entry.library, true);
		}
		Assert.equals(STAGE0_CLASS_NAMES, stage0,
			"0 档（m0 可解）类名应 " + STAGE0_CLASS_NAMES + " 个，实际 " + stage0 + " 个");
		Assert.equals(STAGE123_CLASS_NAMES, stage123,
			"1/2/3 档类名应 " + STAGE123_CLASS_NAMES + " 个（= 行数 ×3，恒自家分支），实际 " + stage123 + " 个");
		Assert.equals(STAGE6_CLASS_NAMES, stage6,
			"6 档（m4 可解）类名应 " + STAGE6_CLASS_NAMES + " 个，实际 " + stage6 + " 个");
		Assert.equals(DISTINCT_LIBRARIES, Lambda.count(libs),
			"去重后的库应 " + DISTINCT_LIBRARIES + " 个（27 个公共回退重复 + 逐作物独库），实际 "
			+ Lambda.count(libs) + " 个");
		// ANOMALIES 自洽：条数钉死、无重复、逐个都在全集里
		Assert.equals(ANOMALY_CLASS_NAMES, ANOMALIES.length,
			"异常名单条数应为 " + ANOMALY_CLASS_NAMES + "（dump 实测，见 ANOMALIES 注释），实际 "
			+ ANOMALIES.length + " 个");
		var derived = new Map<String, Bool>();
		for (entry in entries) {
			derived.set(entry.className, true);
		}
		var seen = new Map<String, Bool>();
		var duplicated:Array<String> = [];
		var notDerived:Array<String> = [];
		for (name in ANOMALIES) {
			if (seen.exists(name)) {
				duplicated.push(name);
			}
			seen.set(name, true);
			if (!derived.exists(name)) {
				notDerived.push(name);
			}
		}
		Assert.equals(0, duplicated.length, "异常名单里有重复项：" + headOf(duplicated));
		Assert.equals(0, notDerived.length,
			"异常名单里的名字必须在推导全集里（不在 = 名单笔误/部署包已变，须重跑 dump 实测）："
			+ headOf(notDerived));
	}

	// 不变式 1（分支逻辑抽查，表驱动）：推导规则逐条对上具体数据行。每个
	// 用例断言该 cId 推导出的 (类名→库) 序列与期望完全一致——多一个少一个
	// 都红（如 cId=436 不得有 _0：无 m0 时 0 档走公共分支）。
	public function test_derivation_spot_checks_branch_logic_per_crop_row() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		// 期望值出处：nc_data.php 的 crop 行 + <asset> 条目（行号逐条注明）
		var cases:Array<{cid:Int, why:String, expected:Array<Array<String>>}> = [
			{
				cid: 1,
				why: "草莓：asset_id 只列 m1/m2/m3（nc_data.php:6020；5478/5479/5480 → :2755-2757 的 "
					+ "Crop_1_1/1_2/1_3.swf）→ 无 m0/m4，0/6 档走公共分支、类名不进全集",
				expected: [["Crop_1_1", "Crop_1_1"], ["Crop_1_2", "Crop_1_2"], ["Crop_1_3", "Crop_1_3"]]
			},
			{
				cid: 2,
				why: "白萝卜：asset_id 只列 m1/m2/m3（nc_data.php:6021；5481-5483 → :3065-3067 的 "
					+ "Crop_2_1/2/3.swf）——uid=1 快照唯一作物、现有 3 个手写 shim（#8）的同款；"
					+ "目录里的 Crop_2_0.swf/Crop_2_4.swf 不可达（单独反向钉）",
				expected: [["Crop_2_1", "Crop_2_1"], ["Crop_2_2", "Crop_2_2"], ["Crop_2_3", "Crop_2_3"]]
			},
			{
				cid: 50,
				why: "蘑菇：m0..m4 全列（nc_data.php:6068；5632→:3827、5633-5635→:3848-3850、5636→:3851）"
					+ "→ specialGrow=SG_SPECIAL_SEED_SPECIAL_DEAD，0/6 档都自家；6 档类名 Crop_50_6 "
					+ "配 _4 库（getCropUrl 6→4 折叠，GetCropID.hx:161-162）",
				expected: [["Crop_50_0", "Crop_50_0"], ["Crop_50_1", "Crop_50_1"], ["Crop_50_2", "Crop_50_2"],
					["Crop_50_3", "Crop_50_3"], ["Crop_50_6", "Crop_50_4"]]
			},
			{
				cid: 436,
				why: "红梅：无 m0、有 m4（nc_data.php:6392；8382/8383→:3647/3648、8384→:3649、8381→:3650）"
					+ "→ specialGrow=SG_SPECIAL_DEAD：0 档走公共分支（Crop.hx:95-96 的 SD 在公共支），"
					+ "全集不得有 Crop_436_0；6 档自家 Crop_436_6 配 Crop_436_4 库",
				expected: [["Crop_436_1", "Crop_436_1"], ["Crop_436_2", "Crop_436_2"],
					["Crop_436_3", "Crop_436_3"], ["Crop_436_6", "Crop_436_4"]]
			},
			{
				cid: 454,
				why: "扫把烟花：asset_id 列了 m0=\"9712\"（nc_data.php:6410）但 assets 表无该条目 "
					+ "（grep id=\"9712\" 无果）→ getAssetUrl 为空 → specialGrow 视为无 m0，0 档走公共"
					+ "分支、不得有 Crop_454_0；m1/m2/m3 = 9734/9735/9736 → :3731-3733 正常自家",
				expected: [["Crop_454_1", "Crop_454_1"], ["Crop_454_2", "Crop_454_2"], ["Crop_454_3", "Crop_454_3"]]
			},
			{
				cid: 120,
				why: "蒲公英：asset_id 空（nc_data.php:6138）→ 1/2/3 档类名仍自家、URL 回退公共库 "
					+ "Crop_1_<n>.swf（GetCropID.hx:163-168 + nc_addon.php:94-95）——库与类名不同名的 "
					+ "形态；三档全部在异常名单（dump 实测库导出的是 Crop_1_<n>）",
				expected: [["Crop_120_1", "Crop_1_1"], ["Crop_120_2", "Crop_1_2"], ["Crop_120_3", "Crop_1_3"]]
			},
			{
				cid: 2001,
				why: "圣诞老人卡：type 11、asset_id 只有 m 键（nc_data.php:6715）——crops 表成员不做 "
					+ "type 筛（Crop.setState 不看 type），1/2/3 档同 120 的回退形态、全部异常",
				expected: [["Crop_2001_1", "Crop_1_1"], ["Crop_2001_2", "Crop_1_2"], ["Crop_2001_3", "Crop_1_3"]]
			}
		];
		for (spot in cases) {
			var got = entriesOf(entries, spot.cid);
			var gotJoined = got.map(function(e) return e.className + "→" + e.library).join("、");
			var expectedJoined = spot.expected.map(function(p) return p[0] + "→" + p[1]).join("、");
			Assert.equals(expectedJoined, gotJoined,
				"cId=" + spot.cid + " 的推导应为 [" + expectedJoined + "]（" + spot.why + "），实际 [" + gotJoined + "]");
		}
	}

	// 不变式 2（四件套之 a）：每个非异常条目有同名 shim 类，ctor 绑推导出的
	// 库与类名：SymbolClass.bind(this, "<库 id>", "<类名>")。shim 缺席 =
	// requestClass 只认的编译期类表恒 miss → RSLLoader._urls 去重吞掉二次
	// 加载、onCropLoaded 永不回调 → 地里看不见作物本体（issue #181 的真机
	// 症状）；bind 错库/错符号 = 库拉起后素材挂不回实例，作物仍不可见。
	public function test_every_resolvable_stage_class_has_shim_bound_to_derived_triple() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		var anomalies = anomalySet();
		var noClass:Array<String> = [];
		var noBind:Array<String> = [];
		for (entry in entries) {
			if (anomalies.exists(entry.className)) {
				continue; // 异常行原版同样拿不到类，不建 shim（反向钉在别处）
			}
			var shim = "src/" + entry.className + ".hx";
			if (!FileSystem.exists(shim)) {
				noClass.push(entry.className);
				continue;
			}
			var bind = "SymbolClass.bind(this, \"" + entry.library + "\", \"" + entry.className + "\")";
			if (File.getContent(shim).indexOf(bind) == -1) {
				noBind.push(entry.className + "（应绑 " + bind + "）");
			}
		}
		Assert.equals(0, noClass.length,
			"src/ 缺生长档符号 shim 类（Crop.setState 自家分支的 requestClass 只认编译期类表，"
			+ "类名缺席 = ≥1 档作物本体不可见、0 档种子可见——issue #181 的真机症状正是这个差集）："
			+ headOf(noClass));
		Assert.equals(0, noBind.length,
			"shim 类缺正确三元组的 SymbolClass.bind（符号名=类名：requestClass/getClass 按类名查"
			+ "定义；库 id 取 asset_id.m<n> 的 src 文件名，6 档类名配 _4 库——Crop_1_6 配 "
			+ "Crop_1_4 先例）：" + headOf(noBind));
	}

	// 不变式 3（四件套之 b）：全部非异常 shim 类引用进 src/shim/SymbolClass.hx
	// 的 dceAnchor 表。-dce full 下零引用的 @:keep 类会被裁剪，漏锚的表现与
	// 没翻译一样。表是 #if !eval、eval 反射探不到（类头），按文件文本扫描钉。
	public function test_every_resolvable_stage_shim_is_in_dce_anchor() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		var anchorSource:String = null;
		try {
			anchorSource = File.getContent("src/shim/SymbolClass.hx");
		} catch (e:Dynamic) {
			Assert.fail("读不到 src/shim/SymbolClass.hx（测试须从仓库根目录跑）：" + e);
			return;
		}
		var anomalies = anomalySet();
		var noAnchor:Array<String> = [];
		for (entry in entries) {
			if (anomalies.exists(entry.className)) {
				continue;
			}
			if (!hasIdentifier(anchorSource, entry.className)) {
				noAnchor.push(entry.className);
			}
		}
		Assert.equals(0, noAnchor.length,
			"src/shim/SymbolClass.hx 的 dceAnchor 表缺类引用（-dce full 下零引用 shim 被裁剪，"
			+ "表现与没翻译一样）：" + headOf(noAnchor));
	}

	// 不变式 4（四件套之 c）：每个非异常条目的库在 libraries.xml 声明——
	// id=库名、path 指 assets/legacy/ 同步落点、不 preload（原版按需网络
	// 加载，全量预载会改启动行为）。shim 的 SymbolClass.bind 按需拉起同名
	// 库，未声明的库取不到，作物仍不可见；须与 legacy-assets.txt 同 commit。
	public function test_every_resolvable_stage_library_is_declared_without_preload() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		var declared = new Map<String, {path:String, preload:String}>();
		try {
			var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
			for (library in project.elementsNamed("library")) {
				declared.set(library.get("id"), {path: library.get("path"), preload: library.get("preload")});
			}
		} catch (e:Dynamic) {
			Assert.fail("读不到 libraries.xml（测试须从仓库根目录跑）：" + e);
			return;
		}
		var anomalies = anomalySet();
		var noDecl:Array<String> = [];
		var wrongPath:Array<String> = [];
		var preloaded:Array<String> = [];
		for (entry in entries) {
			if (anomalies.exists(entry.className)) {
				continue;
			}
			if (!declared.exists(entry.library)) {
				noDecl.push(entry.library);
				continue;
			}
			var library = declared.get(entry.library);
			if (library.path != "assets/legacy/" + entry.path) {
				wrongPath.push(entry.library);
			}
			if (library.preload == "true") {
				preloaded.push(entry.library);
			}
		}
		Assert.equals(0, noDecl.length,
			"libraries.xml 缺生长档库声明（shim 构造器 SymbolClass.bind 按需拉起同名库，未声明的"
			+ "库取不到，作物仍不可见；须与 legacy-assets.txt 同 commit 改）：" + headOf(noDecl));
		Assert.equals(0, wrongPath.length,
			"library path 必须指 assets/legacy/ 下同步脚本的同路径 swf：" + headOf(wrongPath));
		Assert.equals(0, preloaded.length,
			"生长档库不得 preload=\"true\"（原版按需网络加载，全量预载 2790 库会改启动行为）："
			+ headOf(preloaded));
	}

	// 不变式 5（四件套之 d）：每个非异常条目的 swf 是 assets/legacy-assets.txt
	// 的一行（完整相对路径）。按行精确比对而非子串包含：清单的分组注释会
	// 提到 swf 文件名，子串判定会误绿（SeedMaterialLibrariesTest 同论）。
	public function test_every_resolvable_stage_swf_is_a_line_in_sync_manifest() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		var manifest:String = null;
		try {
			manifest = File.getContent("assets/legacy-assets.txt");
		} catch (e:Dynamic) {
			Assert.fail("读不到 assets/legacy-assets.txt（测试须从仓库根目录跑）：" + e);
			return;
		}
		var lineSet = new Map<String, Bool>();
		for (raw in manifest.split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "") {
				lineSet.set(line, true);
			}
		}
		var anomalies = anomalySet();
		var noLine:Array<String> = [];
		for (entry in entries) {
			if (anomalies.exists(entry.className)) {
				continue;
			}
			if (!lineSet.exists(entry.path)) {
				noLine.push(entry.path);
			}
		}
		Assert.equals(0, noLine.length,
			"assets/legacy-assets.txt 缺行（构建期不同步该 swf，libraries.xml 指向的文件不存在时"
			+ "构建直接红）：" + headOf(noLine));
	}

	// 不变式 6（反向钉）：异常行不得有 shim。原版在 Flash 上同样拿不到这些
	// 类（库不存在/零导出/换名导出/公共回退库导出的是公共类名），编一个
	// shim 出来就是原版没有的可见性（issue #181：按实际导出名编绑 = fish_10
	// 教训同款）。异常原因逐组见 ANOMALIES 的注释。
	public function test_anomaly_stage_class_has_no_shim() {
		for (name in ANOMALIES) {
			Assert.isFalse(FileSystem.exists("src/" + name + ".hx"),
				name + " 是 dump 实测异常（见 ANOMALIES 注释），不得建 shim：原版 Flash 同样拿不到"
				+ "该类，编出来 = 给原版没有的可见性");
		}
	}

	// 不变式 7（反向钉，issue #181 点名的「目录有文件 ≠ 可达」例）：cId=2
	// 的 Crop_2_0/Crop_2_4 不可达——nc_data.php:6021 的 asset_id 只有 m1/m2/m3
	//（无 m0 → 0 档公共类 Crop_1_0；无 m4 → 6 档公共类 Crop_1_6），4 档类名
	// 则被 3/4/5→3 折叠挡住（Crop.hx:89-91）。目录里的 Crop_2_0.swf/
	// Crop_2_4.swf 不是登记依据；这两个类名出现 shim = 生成器按目录而不是
	// 按数据推导，驳回。
	public function test_unreachable_directory_only_classes_stay_unshipped() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		var names = entriesOf(entries, 2).map(function(e) return e.className);
		Assert.equals("Crop_2_1、Crop_2_2、Crop_2_3", names.join("、"),
			"cId=2 的可达类名应只有 1/2/3 档（0/6 档走公共分支），实际 " + names.join("、"));
		Assert.isFalse(FileSystem.exists("src/Crop_2_0.hx"),
			"src/Crop_2_0.hx 不得存在：cId=2 无 m0，0 档走公共分支（Crop_1_0）——目录里有 "
			+ "Crop_2_0.swf ≠ 可达，以 asset_id 为准");
		Assert.isFalse(FileSystem.exists("src/Crop_2_4.hx"),
			"src/Crop_2_4.hx 不得存在：cId=2 无 m4，6 档走公共分支（Crop_1_6）；4 档类名被 "
			+ "3/4/5→3 折叠挡住（Crop.hx:89-91）");
	}

	// 不变式 8（公共分支回归钉）：Crop_1_0 / Crop_1_6 两个公共分支类不进
	// 生成范围（已存在），但它们兜着全族另一半——753 行里 442 行 m0 不可解
	//（0 档公共=种子态）与 506 行 m4 不可解（6 档公共=枯死态）。真机对照
	// 实验「种子可见、作物不可见」里可见的那半正是 Crop_1_0；缺了它们，
	// 无 m0 作物的种子态/无 m4 作物的枯死态全体消失。bind 三元组出处：
	// dump_swf.php 2026-12-05 实测 Crop_1_0.swf 导出 Crop_1_0、Crop_1_4.swf
	// 导出 Crop_1_6（URL 6→4 折叠配 _4 库，GetCropID.hx:161-162）；
	// libraries.xml :67-68 / legacy-assets.txt :45-46 现行登记。
	public function test_public_branch_stage_classes_stay_registered() {
		var entries = requireDerived();
		if (entries == null) {
			return;
		}
		// 公共分支类不得出现在自家分支全集里（publicCropPrefix 拼出，不经
		// Crop_<cId>_<n> 拼名）
		var ownOfCid1 = entriesOf(entries, 1).map(function(e) return e.className);
		Assert.isFalse(ownOfCid1.indexOf("Crop_1_0") != -1 || ownOfCid1.indexOf("Crop_1_6") != -1,
			"Crop_1_0/Crop_1_6 是公共分支类（cId=1 无 m0/m4，nc_data.php:6020），不得出现在自家分支"
			+ "全集里，实际 " + ownOfCid1.join("、"));

		var expected:Array<{className:String, library:String, symbol:String, path:String}> = [
			{className: "Crop_1_0", library: "Crop_1_0", symbol: "Crop_1_0",
				path: "source/core/module/ui/allcrops/Crop_1_0.swf"},
			{className: "Crop_1_6", library: "Crop_1_4", symbol: "Crop_1_6",
				path: "source/core/module/ui/allcrops/Crop_1_4.swf"}
		];
		var manifest:String = null;
		var anchorSource:String = null;
		var declared = new Map<String, {path:String, preload:String}>();
		try {
			manifest = File.getContent("assets/legacy-assets.txt");
			anchorSource = File.getContent("src/shim/SymbolClass.hx");
			var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
			for (library in project.elementsNamed("library")) {
				declared.set(library.get("id"), {path: library.get("path"), preload: library.get("preload")});
			}
		} catch (e:Dynamic) {
			Assert.fail("读不到登记文件（测试须从仓库根目录跑）：" + e);
			return;
		}
		var lineSet = new Map<String, Bool>();
		for (raw in manifest.split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "") {
				lineSet.set(line, true);
			}
		}
		for (expect in expected) {
			var shim = "src/" + expect.className + ".hx";
			Assert.isTrue(FileSystem.exists(shim),
				"公共分支类 " + expect.className + " 的 shim 不在了（无 m0 作物的种子态/无 m4 作物的"
				+ "枯死态全体消失）");
			if (FileSystem.exists(shim)) {
				Assert.isTrue(File.getContent(shim).indexOf(
					"SymbolClass.bind(this, \"" + expect.library + "\", \"" + expect.symbol + "\")") != -1,
					expect.className + " 的 bind 应为 (\"" + expect.library + "\", \"" + expect.symbol
					+ "\")（dump 实测）");
			}
			Assert.isTrue(hasIdentifier(anchorSource, expect.className),
				"src/shim/SymbolClass.hx 的 dceAnchor 表缺 " + expect.className + " 引用");
			Assert.isTrue(declared.exists(expect.library),
				"libraries.xml 缺公共分支库 <library id=\"" + expect.library + "\">");
			if (declared.exists(expect.library)) {
				Assert.equals("assets/legacy/" + expect.path, declared.get(expect.library).path,
					"id=" + expect.library + " 的 path 指错文件");
				Assert.isFalse(declared.get(expect.library).preload == "true",
					"公共分支库 " + expect.library + " 不得 preload=\"true\"");
			}
			Assert.isTrue(lineSet.exists(expect.path),
				"assets/legacy-assets.txt 缺 " + expect.path);
		}
	}
}
