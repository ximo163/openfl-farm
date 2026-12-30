package;

import sys.FileSystem;
import sys.io.File;
import haxe.Json;
import utest.Assert;
import shim.LocalSwfLoader;

/**
 * 装饰素材入库对账门（issue #459 write-tests 阶段，对实现前状态失败——
 * nc_data.php item_info 引用 734 件装饰 swf，libraries.xml 此时只声明 4 件）。
 * 形状照 PastureMaterialLibrariesTest（issue #249）先例，但权威清单不是
 * 部署目录而是配置：issue #459 要什么 2 原文「从 nc_data.php 取出全部装饰
 * 素材，与 libraries.xml 对账，缺了就红；确实没有文件的 2 个登记豁免。以后
 * 再有『配置里有、包里没有』会当场发现」。
 *
 * 【消费链与期望值出处】（全部可指认，行号指
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php）：
 *
 * - item_info 段（nc_data.php:6778-7521，JSON in CDATA）共 738 条装饰
 *   （type 1 背景 / 2 房子 / 3 栅栏 / 4 狗屋，无 type 9——看板在独立的
 *   boards 段 :5974-6014，issue #459 的对账域明确是 item_info，看板不在
 *   本门范围）；每条 asset_id.m 指向主素材（m=主素材、s=小图、b=备份图，
 *   GetCropID.as:101-103 idToDiyUrl2 只取 m）。
 * - asset_id.m 是字符串型 asset id，经 assets 表（nc_data.php:48-5971，
 *   `<asset id="…" src="…"/>`）解出 src；src 全是
 *   `$url/module/ui/farm/diy/<n>.swf`（write-tests 阶段逐条普查：734 个
 *   不同 swf，全在同一目录——与 issue #459 普查结果 734 一致）。
 * - idToDiyUrl2（legacy/decompiled/main3_v_221/scripts/common/GetCropID.as
 *   :81-108）item → asset_id.m → getAssetUrl（:299-329 查 assets 表 src）
 *   → Utils.addPrefix → 运行期装饰 URL；BackgroundModel.buildDecor
 *   （BackgroundModel.as:174-218）逐槽消费它加载主素材 swf。
 * - 738 条里 3 条（id 21/26/31，背景类）asset_id 没有 m 键——原版配置
 *   即如此（纯 jpg 背景，idToDiyUrl2 对它们走 break 返空串），不产生
 *   swf 义务；去重后 swf 义务 734 件（item 853 深圳大运会背景在配置里
 *   重复出现两次，引用同一 swf，按 src 去重）。
 * - 部署包核对（write-tests 阶段逐文件 ls
 *   legacy/deploy/QFarmFlash/source/core/module/ui/farm/diy/）：
 *   734 件中 732 件存在、合计 16.46 MB（issue #459 普查「732 个文件在
 *   部署包里，合计 16.5 MB」一致）；缺 2 件——diy/627.swf（item 627
 *   粉笔栅栏 m=2795）与 diy/669.swf（item 669 多彩葫芦 m=3860），即
 *   issue 说的「确实没有文件的 2 个」，进豁免登记。
 * - 部署目录里另有 30 件 item_info 不再引用的孤儿 swf（10/15/20/32/33/34/
 *   289-292/400-419）：装饰加载链只走 item_info → asset_id.m，孤儿无消费
 *   点，不产生义务（本门不断言它们——打包无害但白占构建时间，归 implement
 *   裁量；issue 的入库域明确是「item_info 各项 asset_id.m 指向」）。
 *
 * 五条不变式（issue #459 要什么 2 + 库 id 消歧决定的机器面）：
 *
 * 1. 普查锚：提取结果必须是 734 件（issue #459 普查数；配置只读，该数
 *    恒定——变了说明提取逻辑坏了而不是配置变了）。
 * 2. 声明：部署包里存在的每件装饰 swf，libraries.xml 必须有
 *    `<library id="<libraryIdForUrl(src)>" path="assets/legacy/source/
 *    core/<src 去 $url/>">`；且每个 swf 路径只允许一条声明——多余的
 *    声明（实现前 id="1".."4" 这种消歧前的裸数字旧账）是撞库温床，
 *    issue #459 要什么 1 原文「同步改……现有的 4 个 id」即改名而非并存。
 * 3. 同步清单：同上 732 件每件在 assets/legacy-assets.txt 有精确一行
 *    `source/core/module/ui/farm/diy/<n>.swf`（CLAUDE.md：两文件同 commit
 *    改；精确行匹配，不用子串——board/1.swf 是 diy/board/1.swf 的子串，
 *    子串判据会被看板行骗过）。
 * 4. 豁免精确：部署包里不存在的装饰 swf 集合 == 豁免登记集合（两件）；
 *    豁免件不得在 libraries.xml 声明（声明了也没有文件可同步，构建
 *    「Could not find library file」）。「配置里有、包里没有」再出现时
 *    当场红——要么补文件，要么扩登记（显式裁决）。
 * 5. 库 id 全局唯一：libraries.xml 全部 id 无重复（issue #459 要什么 1
 *    「确认 732 个数字不会与别的目录撞名」的载体面——目录消歧只是手段，
 *    撞名的事实判据是 id 唯一性）。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（SceneDecorLibrariesTest 同款）
class DecorAssetReconcileTest {
	static inline var NC_DATA:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";
	static inline var DEPLOY_CORE:String = "legacy/deploy/QFarmFlash/source/core/";

	// 豁免登记（issue #459 要什么 2「确实没有文件的 2 个登记豁免」）：
	// nc_data.php 配置引用、但部署包里确实不存在的两件装饰 swf——
	// module/ui/farm/diy/627.swf：item 627 粉笔栅栏（type 3），asset_id.m=2795
	//   → assets 表 `<asset id="2795" src="$url/module/ui/farm/diy/627.swf"/>`；
	// module/ui/farm/diy/669.swf：item 669 多彩葫芦（type 1），asset_id.m=3860
	//   → assets 表 `<asset id="3860" src="$url/module/ui/farm/diy/669.swf"/>`。
	// 两件在 legacy/deploy/QFarmFlash/source/core/module/ui/farm/diy/ 目录
	// 逐文件核实不存在（write-tests 阶段普查：734 引 732 在 2 缺）。原版
	// 玩家买这两件装饰同样取不到素材（网络 404），不显示是原版等价行为。
	static final EXEMPTIONS:Array<String> = [
		"module/ui/farm/diy/627.swf", // item 627 粉笔栅栏，部署包无此文件
		"module/ui/farm/diy/669.swf" // item 669 多彩葫芦，部署包无此文件
	];

	public function new() {}

	// ------------------------------------------------------------------
	// 提取（nc_data.php → 装饰 swf 相对路径集，全程无 regexp 之外的依赖；
	// 提取逻辑与 implement 的生成器独立实现——对账的意义就在两份独立推导
	// 必须得出同一结论）

	/** assets 表：asset id → src（nc_data.php:48-5971 `<asset id src/>` 行；
	 * 表内有一处 id 重复（947 两行同 src，配置原文如此），后写覆盖同值无害。
	 * 单遍：按字面量切开后逐片锚定匹配，不逐次 matchedRight——eval 的
	 * matchedRight 每次把余串整段复制一份，5920 行 × 990 KB 文本实测一次
	 * 要 49 秒（write-tests attempt 1 `haxe test.hxml` 5 分钟超时的根因，
	 * 本类四个用例各调一次），切片版同机实测 38 ms。判式与全文扫描逐字
	 * 等价：字面量 `<asset id="` 含引号，匹配体内部唯一可能容纳它的区域是
	 * `[^"]+` 值域，而值域排斥引号——切片点要么恰是某匹配的起点、要么是
	 * 原本就会被跳过的出现处；文档序遍历两侧一致，947 重复键的末写覆盖也
	 * 一致（对拍核实 0 值差）。 */
	static function assetTable(text:String):Map<String, String> {
		var table:Map<String, String> = new Map<String, String>();
		var re:EReg = new EReg('^([0-9]+)" src="([^"]+)"/>', "");
		var pieces:Array<String> = text.split('<asset id="');
		for (i in 1...pieces.length) {
			if (re.match(pieces[i])) {
				table.set(re.matched(1), re.matched(2));
			}
		}
		return table;
	}

	/** item_info 段 JSON（nc_data.php:6778 `<item_info type="json">` CDATA）。 */
	static function itemInfoEntries(text:String):Array<Dynamic> {
		var tagAt:Int = text.indexOf('<item_info type="json">');
		if (tagAt == -1) {
			throw "nc_data.php 缺 <item_info type=\"json\"> 段——提取域变了，先改测试（显式裁决）";
		}
		var cdataAt:Int = text.indexOf("<![CDATA[", tagAt);
		var start:Int = cdataAt + "<![CDATA[".length;
		var end:Int = text.indexOf("]]>", start);
		var root:Dynamic = Json.parse(text.substring(start, end));
		return cast Reflect.field(root, "item_info");
	}

	/** item_info 各条 asset_id.m 经 assets 表解出的 .swf src 集
	 *（`$url/` 前缀剥成部署相对路径，按 src 去重——item 853 配置重复两条
	 * 引同一 swf，去重后与 issue #459 普查的 734 一致）。
	 * 进程内缓存：nc_data.php 是只读 legacy，四个对账用例共用一次提取
	 *（含上面 assetTable 的切片修复，提取全程 ~0.1 秒；调用方只读不改动，
	 * 不缓存则是同一份工作白做四遍）。 */
	static var swfsCache:Array<String> = null;

	static function decorSwfs():Array<String> {
		if (swfsCache != null) {
			return swfsCache;
		}
		var text:String = File.getContent(NC_DATA);
		var table:Map<String, String> = assetTable(text);
		var seen:Map<String, Bool> = new Map<String, Bool>();
		var out:Array<String> = [];
		for (it in itemInfoEntries(text)) {
			var assetId:Dynamic = Reflect.field(it, "asset_id");
			if (assetId == null) {
				continue;
			}
			// asset_id.m 缺键的三条（id 21/26/31 纯 jpg 背景）无 swf 义务——
			// idToDiyUrl2（GetCropID.as:100-103）对 m 缺失 break 返空串，原版即如此
			var m:Dynamic = Reflect.field(assetId, "m");
			if (m == null) {
				continue;
			}
			var src:String = table.get(Std.string(m));
			if (src == null || !StringTools.endsWith(src, ".swf")) {
				continue;
			}
			// src 形态恒为 $url/module/ui/farm/diy/<n>.swf（write-tests 普查；
			// $url = 站点 core 目录，剥前缀即部署相对路径）
			var rel:String = StringTools.startsWith(src, "$url/") ? src.substr("$url/".length) : src;
			if (!seen.exists(rel)) {
				seen.set(rel, true);
				out.push(rel);
			}
		}
		swfsCache = out;
		return out;
	}

	/** libraries.xml 的 id → path 表 + 重复 id 清单（重复时后者非空，
	 * Map 只留末条——重复本身是缺口，对账判据在不变式 5）。 */
	static function declaredLibraries():{byId:Map<String, String>, dupIds:Array<String>, byPath:Map<String, Array<String>>} {
		var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
		var byId:Map<String, String> = new Map<String, String>();
		var dupIds:Array<String> = [];
		var byPath:Map<String, Array<String>> = new Map<String, Array<String>>();
		for (library in project.elementsNamed("library")) {
			var id:String = library.get("id");
			var path:String = library.get("path");
			if (byId.exists(id) && dupIds.indexOf(id) == -1) {
				dupIds.push(id);
			}
			byId.set(id, path);
			if (!byPath.exists(path)) {
				byPath.set(path, []);
			}
			byPath.get(path).push(id);
		}
		return {byId: byId, dupIds: dupIds, byPath: byPath};
	}

	/** assets/legacy-assets.txt 的精确行集（去注释与空行——子串判据会被
	 * diy/board/1.swf 行骗过 board/1.swf，必须逐行等值）。 */
	static function manifestLines():Map<String, Bool> {
		var lines:Map<String, Bool> = new Map<String, Bool>();
		for (raw in File.getContent("assets/legacy-assets.txt").split("\n")) {
			var line:String = StringTools.trim(raw);
			if (line == "" || StringTools.startsWith(line, "#")) {
				continue;
			}
			lines.set(line, true);
		}
		return lines;
	}

	// 缺口汇总报告：全量计数 + 前几条样例（732 件全缺时逐条打印不可读）
	static function report(gaps:Array<String>):String {
		var sample:Array<String> = gaps.slice(0, 8);
		return '共 ${gaps.length} 条缺口，样例：\n' + sample.join("\n");
	}

	static function isExempt(rel:String):Bool {
		return EXEMPTIONS.indexOf(rel) != -1;
	}

	// ------------------------------------------------------------------

	// 不变式 1（普查锚）：提取出的装饰 swf 恰好 734 件（issue #459 普查数：
	// 「nc_data.php 的装饰共 734 个不同的 swf」；write-tests 阶段独立复算
	// 一致）。配置只读，该数恒定——变了说明提取逻辑坏了。
	public function test_extraction_matches_issue_census() {
		var swfs:Array<String> = decorSwfs();
		Assert.equals(734, swfs.length, // issue #459 根因节普查数
			"装饰 swf 提取数必须恒为 734（nc_data.php item_info asset_id.m 去重；"
			+ "变了 = 提取逻辑坏，先修提取");
		// 豁免两件的引用链在（提取域未漂）：627/669 必须确实出现在提取结果里
		for (rel in EXEMPTIONS) {
			Assert.isTrue(swfs.indexOf(rel) != -1,
				'豁免件 ${rel} 必须在提取结果里（配置引用链断 = 提取域变了）');
		}
	}

	// 不变式 2（声明）：部署包里存在的每件装饰 swf，libraries.xml 声明的
	// id == libraryIdForUrl(src 全 URL 形态)（消歧规则与运行期取库同一条
	// 公式，库名错位 = 取不到库）且 path 指向 assets/legacy/source/core/
	// 下的该 swf；同一 swf 路径只允许一条声明（消歧前的裸数字旧账
	// id="1".."4" 必须改名而不是并存——issue #459「同步改……现有的 4 个
	// id」）。豁免件不得声明（声明了也没有文件可同步）。
	public function test_decoration_swfs_are_declared_in_libraries_xml() {
		var decl = declaredLibraries();
		var gaps:Array<String> = [];
		for (rel in decorSwfs()) {
			var url:String = "http://page.host/home/qqfarm/core/" + rel;
			var wantId:String = LocalSwfLoader.libraryIdForUrl(url);
			var libPath:String = "assets/legacy/source/core/" + rel;
			var idsOnPath:Array<String> = decl.byPath.exists(libPath) ? decl.byPath.get(libPath) : [];
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				// 豁免面：无文件可打包——不得声明
				if (idsOnPath.length > 0) {
					gaps.push('豁免件 ${rel} 不得有 libraries.xml 声明（无文件可同步），现有 id=${idsOnPath.join(",")}');
				}
				continue;
			}
			if (!decl.byId.exists(wantId)) {
				gaps.push('libraries.xml 缺 <library id="${wantId}">：${rel} 运行期经'
					+ ' libraryIdForUrl 映射为该 id，未声明 = 取库失败（issue #459 本单修的洞）');
				continue;
			}
			if (decl.byId.get(wantId) != libPath) {
				gaps.push('id=${wantId} 的 path 指错文件：${decl.byId.get(wantId)}，应 ${libPath}');
			}
			if (idsOnPath.length != 1 || idsOnPath[0] != wantId) {
				gaps.push('${libPath} 的声明必须恰好一条且 id=${wantId}，现有 ${idsOnPath.length} 条'
					+ '（${idsOnPath.join(",")}）——多余声明是消歧前旧账，撞库温床');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 3（同步清单）：部署包里存在的每件装饰 swf 在
	// assets/legacy-assets.txt 有精确一行 `source/core/<rel>`
	//（scripts/sync-legacy-assets.sh 才会把它拷进 assets/legacy/，
	// CLAUDE.md：libraries.xml 与清单同 commit 改）。豁免件（无文件）不在此列。
	public function test_decoration_swfs_are_in_sync_manifest() {
		var lines:Map<String, Bool> = manifestLines();
		var gaps:Array<String> = [];
		for (rel in decorSwfs()) {
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				continue;
			}
			var want:String = "source/core/" + rel;
			if (!lines.exists(want)) {
				gaps.push('assets/legacy-assets.txt 缺一行 ${want}：构建期不同步该 swf，'
					+ 'libraries.xml 指向的文件不存在（运行期库为空，装饰不显示）');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 4（豁免精确，issue #459 要什么 2 后半原文「确实没有文件的 2 个
	// 登记豁免。以后再有『配置里有、包里没有』会当场发现」）：部署包里不存在
	// 的装饰 swf 集合必须 == 豁免登记集合——多了一个 = 新的「配置里有包里
	// 没有」当场红；少一个 = 豁免件有了文件，该入库而不是继续豁免（登记腐化）。
	public function test_deploy_missing_swfs_are_exactly_the_exemptions() {
		var missing:Array<String> = [];
		for (rel in decorSwfs()) {
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				missing.push(rel);
			}
		}
		missing.sort(function(a, b) return a < b ? -1 : 1);
		var expected:Array<String> = EXEMPTIONS.copy();
		expected.sort(function(a, b) return a < b ? -1 : 1);
		Assert.same(expected, missing,
			"部署包缺失的装饰 swf 必须与豁免登记逐件一致——新缺失当场红（补文件或扩登记），"
			+ "豁免件补了文件则删登记入库");
	}

	// 不变式 5（库 id 全局唯一，issue #459 要什么 1「确认 732 个数字不会与
	// 别的目录撞名」的载体面）：libraries.xml 全部库 id 零重复——目录消歧
	//（diy_/board_ 前缀）只是手段，撞名的事实判据是 id 唯一性；撞库不 404、
	// 槽位装错图，CI 冒烟拦不住（CropLifecycleLibrariesTest 类头同款教训）。
	public function test_libraries_xml_ids_are_globally_unique() {
		var decl = declaredLibraries();
		Assert.same([], decl.dupIds,
			"libraries.xml 库 id 必须全局唯一（撞库不 404、装错图）；重复 id：" + decl.dupIds.join(","));
	}
}
