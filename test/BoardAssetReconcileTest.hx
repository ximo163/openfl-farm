package;

import sys.FileSystem;
import sys.io.File;
import haxe.Json;
import utest.Assert;
import shim.LocalSwfLoader;

/**
 * 告示牌素材入库对账门（issue #509 write-tests 阶段，对实现前状态失败——
 * nc_data.php boards 段引用 35 个看板 swf，libraries.xml 此时只声明 board_1
 * 一件）。形状照 DecorAssetReconcileTest（issue #459）先例，权威清单同样是
 * 配置而不是部署目录：issue #509 测试要求原文「从 nc_data.php 的 <boards>
 * 取出全部 asset_id，对应的 swf 都在 libraries.xml 里，只豁免 90019。以后
 * 缺了就红」。
 *
 * 【消费链与期望值出处】（行号指
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php，全部可
 * 指认）：
 *
 * - boards 段（nc_data.php:5974-6014，`<boards type="json">` CDATA）共 35 条
 *  （issue #509 原因节原文「共 35 个牌子」；write-tests 独立复算一致）。
 *  与 item_info 的差异：asset_id 是**字符串直键**（`{"asset_id": "1719",
 *  "id": 90001}`），不嵌套 m/s——直接查 assets 表（nc_data.php:48-5971
 *  `<asset id src/>` 行）解出 src，无 #459 那层 asset_id.m 折叠。
 * - 35 条全部解出 `.swf` src（write-tests 逐条普查），且互不相同；src 全是
 *  `$url/module/ui/farm/diy/board/<n>.swf` 形态：1..18（90001-90018 →
 *  asset 1719/1721/…/1747、4224/4225/4226）、90019（asset 4227 :2293）、
 *  90020..90032（asset 4125/5161/…/9718）、90473..90475（asset
 *  7379400/7379401/7379402 :2318-2320）——两段号位（1..18 与
 *  90019..90475）都是纯数字文件名，与 diy/ 装饰同款撞库风险，映射侧经
 *  LocalSwfLoader.libraryIdForUrl 的 diy/board/ 特判消歧为 board_<n>
 *  （LocalSwfLoader.hx:156-157，#459 前就是 board_ 先例）。
 * - 客户端两条消费链，都经 GetCropID.idToBoardUrl（legacy/decompiled/
 *  main3_v_221/scripts/common/GetCropID.as:739-772 → src/common/GetCropID.hx
 *  :560-581）：boards 配置按 id 查 asset_id → getAssetUrl 查 assets 表 src
 *  → Utils.addPrefix。
 *   1) 告示牌页格子：decorate_v_0 BoardRenderItem.set data（decompiled
 *      decorate_v_0/scripts/module/decorate/widgets/BoardRenderItem.as:71
 *      idToBoardUrl → :76 _material.loadBillBoard → :77 showLoading）→
 *      MaterialProxy.loadBillBoard（MaterialProxy.as:257-279）——issue #509
 *      现象「格子全部空白」的本体（loadBillBoard 裸 Loader 网络加载）。
 *   2) 农场左侧木牌：BackgroundModel.buildDecor 的 DECOR_BILLBOARD 分支
 *      （src/module/mainScene/background/BackgroundModel.hx:116、:172 =
 *      decompiled BackgroundModel.as 同款两处）→ 同一 idToBoardUrl →
 *      场景侧加载（issue #509 验收「换一个牌子，农场左侧木牌随之改变」）。
 * - 部署包核对（write-tests 阶段逐文件 ls
 *  legacy/deploy/QFarmFlash/source/core/module/ui/farm/diy/board/）：
 *  34 件 swf（1..18、90020..90032、90473..90475；另有 20 件 .png 小图非
 *  swf 义务、不在本门域），35 引 34 在 1 缺——缺 board/90019.swf（boards
 *  90019 神秘星球牌子3 :5995，asset 4227 :2293），即 issue #509 原文
 *  「第 35 个是 90019……部署包里没有这个文件」。目录无孤儿：34 件全部被
 *  boards 段引用。
 * - 入库可行性普查（write-tests 阶段全量实跑，豁免登记只登 missing 一类
 *  的证据链）：
 *   a) `python3 tools/swf_code_audit.py`（issue #509 要什么 2 原文「先跑
 *      swf_code_audit.py；报 LEAK 的不入库」）——结论 OK、无未对账带代码
 *      swf，看板 34 件全按素材（art）归类，零 LEAK，无一件须走「不是素材
 *      须反编译立项」的 BLOCKED 出口；
 *   b) zlib 完整性：1..15 为 FWS（未压缩无 zlib 层）、16..18/90020..90475
 *      为 CWS 逐件 python zlib.decompress 全过——无 corrupt 类（#459 的
 *      diy/265 adler32 坏那类病）；
 *   c) 转换普查：34 件逐件 `neko <haxelib swf 3,4,0>/run.n process
 *      <swf> <out.zip> dummy`（构建内嵌转换同一路，#459 visit 3 同口径）
 *      全部 rc=0——无 pipeline 类（#459 的 diy/62/64 JPEG3 解码崩那类病）。
 *  即豁免域恰为部署包缺失集合本身，别无借口件。
 *
 * 五条不变式（issue #509 测试要求 + 豁免语义，第 5 条库 id 全局唯一已由
 * DecorAssetReconcileTest.test_libraries_xml_ids_are_globally_unique 对同一
 * libraries.xml 钉死，不重复实现）：
 *
 * 1. 普查锚：提取结果必须 35 件（35 条配置互不相同；配置只读，该数恒定——
 *    变了说明提取逻辑坏了而不是配置变了）。
 * 2. 声明：非豁免的每件看板 swf，libraries.xml 必须有
 *    `<library id="<libraryIdForUrl(src)>" path="assets/legacy/source/
 *    core/<src 去 $url/>">`（id 消歧规则与运行期取库同一条公式，库名错位
 *    = 取不到库）；且每个 swf 路径只允许一条声明。豁免件不得声明（missing
 *    类无文件可同步，声明了构建「Could not find library file」必红）。
 * 3. 同步清单：非豁免的每件看板 swf 在 assets/legacy-assets.txt 有精确一行
 *    `source/core/module/ui/farm/diy/board/<n>.swf`（CLAUDE.md：两文件同
 *    commit 改；精确行匹配，不用子串）。豁免件整机不入打包链：声明与清单行
 *    都不得有。
 * 4. 豁免精确与登记 hygiene：部署包里不存在的看板 swf 集合 == missing 类
 *    豁免集合——「配置里有、包里没有」再出现当场红；豁免集合恰 1 件（计数
 *    钉——扩豁免必须重写本钉并附同口径普查证据）。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（DecorAssetReconcileTest 同款）
class BoardAssetReconcileTest {
	static inline var NC_DATA:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";
	static inline var DEPLOY_CORE:String = "legacy/deploy/QFarmFlash/source/core/";

	// ------------------------------------------------------------------
	// 豁免登记（issue #509 要什么 3 原文「90019 登记为豁免：部署包没有
	// 文件，原版这一格也没有图」；理由内嵌逐件复核证据——
	// ToolMaterialLibrariesTest 同款「豁免理由非空且含普查证据」先例）。
	// cls 三态语义与 DecorAssetReconcileTest 相同（missing/corrupt/pipeline）；
	// write-tests 普查（类头 b/c 项）实证看板族无 corrupt/pipeline 件，现登记
	// 只有 missing 一类。
	static final EXEMPTIONS:Array<{rel:String, cls:String, reason:String}> = [
		{
			rel: "module/ui/farm/diy/board/90019.swf",
			cls: "missing",
			reason: "boards 90019 神秘星球牌子3（nc_data.php:5995，asset_id=4227 → "
				+ "assets 表 :2293 <asset id=\"4227\" src=\"$url/module/ui/farm/diy/board/"
				+ "90019.swf\"/>）；legacy/deploy/QFarmFlash/source/core/module/ui/farm/"
				+ "diy/board/ 逐文件核实无此文件（write-tests 普查：35 引 34 在 1 缺，"
				+ "issue #509 原文「部署包里没有这个文件」）。原版网络加载同样 404——"
				+ "issue #509 边界原文「原版这一格也没有图」，空格是原版等价行为"
		}
	];

	public function new() {}

	static function isExempt(rel:String):Bool {
		for (e in EXEMPTIONS) {
			if (e.rel == rel) {
				return true;
			}
		}
		return false;
	}

	static function exemptionClass(rel:String):String {
		for (e in EXEMPTIONS) {
			if (e.rel == rel) {
				return e.cls;
			}
		}
		return null;
	}

	// ------------------------------------------------------------------
	// 提取（nc_data.php → 看板 swf 相对路径集，全程无 regexp 之外的依赖；
	// 提取逻辑与 implement 的入库清单独立实现——对账的意义就在两份独立推导
	// 必须得出同一结论）

	/** assets 表：asset id → src（nc_data.php:48-5971 `<asset id src/>` 行）。
	 * 单遍切片实现与判据同 DecorAssetReconcileTest.assetTable 逐字（表内
	 * 947 两行同 src 的重复键后写覆盖同值无害；eval 的 matchedRight 每次把
	 * 余串整段复制一份，5920 行 × 990 KB 文本逐次锚定实测一次 49 秒——
	 * #459 attempt 1 的 5 分钟超时根因，切片版同机 38 ms）。 */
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

	/** boards 段 JSON（nc_data.php:5974 `<boards type="json">` CDATA）。 */
	static function boardEntries(text:String):Array<Dynamic> {
		var tagAt:Int = text.indexOf('<boards type="json">');
		if (tagAt == -1) {
			throw "nc_data.php 缺 <boards type=\"json\"> 段——提取域变了，先改测试（显式裁决）";
		}
		var cdataAt:Int = text.indexOf("<![CDATA[", tagAt);
		var start:Int = cdataAt + "<![CDATA[".length;
		var end:Int = text.indexOf("]]>", start);
		var root:Dynamic = Json.parse(text.substring(start, end));
		return cast Reflect.field(root, "boards");
	}

	/** boards 各条 asset_id（字符串直键，经 assets 表解出的 .swf src 集
	 *（`$url/` 前缀剥成部署相对路径，按 src 去重——35 条 write-tests 普查
	 * 互不相同，去重是防未来配置加重复条）。
	 * 进程内缓存：nc_data.php 是只读 legacy，四个对账用例共用一次提取
	 *（含 assetTable 的切片修复，提取全程 ~0.1 秒；调用方只读不改动）。 */
	static var swfsCache:Array<String> = null;

	static function boardSwfs():Array<String> {
		if (swfsCache != null) {
			return swfsCache;
		}
		var text:String = File.getContent(NC_DATA);
		var table:Map<String, String> = assetTable(text);
		var seen:Map<String, Bool> = new Map<String, Bool>();
		var out:Array<String> = [];
		for (b in boardEntries(text)) {
			var aid:Dynamic = Reflect.field(b, "asset_id");
			if (aid == null) {
				continue;
			}
			var src:String = table.get(Std.string(aid));
			if (src == null || !StringTools.endsWith(src, ".swf")) {
				continue;
			}
			// src 形态恒为 $url/module/ui/farm/diy/board/<n>.swf（write-tests
			// 普查；$url = 站点 core 目录，剥前缀即部署相对路径）
			var rel:String = StringTools.startsWith(src, "$url/") ? src.substr("$url/".length) : src;
			if (!seen.exists(rel)) {
				seen.set(rel, true);
				out.push(rel);
			}
		}
		swfsCache = out;
		return out;
	}

	/** libraries.xml 的 id → path 表 + 重复 id 清单 + path → id 组
	 *（与 DecorAssetReconcileTest.declaredLibraries 同构）。 */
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

	/** assets/legacy-assets.txt 的精确行集（去注释与空行——逐行等值判据）。 */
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

	// 缺口汇总报告：全量计数 + 前几条样例（33 件全缺时逐条打印不可读）
	static function report(gaps:Array<String>):String {
		var sample:Array<String> = gaps.slice(0, 8);
		return '共 ${gaps.length} 条缺口，样例：\n' + sample.join("\n");
	}

	// ------------------------------------------------------------------

	// 不变式 1（普查锚）：提取出的看板 swf 恰好 35 件（issue #509 原因节
	// 「nc_data.php 的 <boards>（:5974 起）共 35 个牌子」；write-tests 阶段
	// 独立复算一致——35 条配置互不相同）。配置只读，该数恒定——变了说明
	// 提取逻辑坏了。
	public function test_extraction_matches_issue_census() {
		var swfs:Array<String> = boardSwfs();
		Assert.equals(35, swfs.length, // issue #509 原因节普查数
			"看板 swf 提取数必须恒为 35（nc_data.php boards asset_id 去重；变了 = 提取逻辑坏，先修提取");
		// 豁免件的引用链在（提取域未漂）：登记每件都必须确实出现在提取结果里
		for (e in EXEMPTIONS) {
			Assert.isTrue(swfs.indexOf(e.rel) != -1,
				'豁免件 ${e.rel} 必须在提取结果里（配置引用链断 = 提取域变了或豁免登记朽坏）');
		}
	}

	// 不变式 2（声明）：非豁免的每件看板 swf，libraries.xml 声明的
	// id == libraryIdForUrl(src 绝对 URL 形态)（消歧规则与运行期取库同一条
	// 公式，库名错位 = 取不到库）且 path 指向 assets/legacy/source/core/ 下
	// 的该 swf；同一 swf 路径只允许一条声明。豁免件不得声明：missing 类无
	// 文件可同步（声明了构建「Could not find library file」必红）。
	// 实现前红面：35 件中 33 件未声明（现只有 board_1，libraries.xml:855）。
	public function test_board_swfs_are_declared_in_libraries_xml() {
		var decl = declaredLibraries();
		var gaps:Array<String> = [];
		for (rel in boardSwfs()) {
			// $url 由服务端替换成部署绝对形态（common.php:15-17，
			// CropLifecycleLibrariesTest:52 同款出处）；映射只看 module/ 尾段，
			// host 用占位值
			var url:String = "http://page.host/home/qqfarm/core/" + rel;
			var wantId:String = LocalSwfLoader.libraryIdForUrl(url);
			var libPath:String = "assets/legacy/source/core/" + rel;
			var idsOnPath:Array<String> = decl.byPath.exists(libPath) ? decl.byPath.get(libPath) : [];
			if (isExempt(rel)) {
				if (idsOnPath.length > 0) {
					gaps.push('豁免件 ${rel}（${exemptionClass(rel)}）不得有 libraries.xml 声明'
						+ '（missing 类无文件可同步，声明了构建 Could not find library file 必红），'
						+ '现有 id=${idsOnPath.join(",")}');
				}
				continue;
			}
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				// 非豁免却缺文件 = 新的「配置里有、包里没有」——归不变式 4 红
				//（登记裁决面），不在本门重复计数
				continue;
			}
			if (!decl.byId.exists(wantId)) {
				gaps.push('libraries.xml 缺 <library id="${wantId}">：${rel} 运行期经'
					+ ' idToBoardUrl → loadBillBoard 按该 id 取本地库，未声明 = 库为空'
					+ '（告示牌页格子空白 / 农场木牌不变，issue #509 本单修的洞）');
				continue;
			}
			if (decl.byId.get(wantId) != libPath) {
				gaps.push('id=${wantId} 的 path 指错文件：${decl.byId.get(wantId)}，应 ${libPath}');
			}
			if (idsOnPath.length != 1 || idsOnPath[0] != wantId) {
				gaps.push('${libPath} 的声明必须恰好一条且 id=${wantId}，现有 ${idsOnPath.length} 条'
					+ '（${idsOnPath.join(",")}）——多余声明是撞库温床');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 3（同步清单）：非豁免的每件看板 swf 在 assets/legacy-assets.txt
	// 有精确一行 `source/core/<rel>`（scripts/sync-legacy-assets.sh 才会把它
	// 拷进 assets/legacy/，CLAUDE.md：libraries.xml 与清单同 commit 改）。
	// 豁免件整机不入打包链：清单行也不得有（同步了也没有任何消费点——
	// 不入库的 swf 运行期永远取不到；missing 类甚至没有文件可拷）。
	// 实现前红面：35 件中 33 件无行（现只有 board/1.swf，:70）。
	public function test_board_swfs_are_in_sync_manifest() {
		var lines:Map<String, Bool> = manifestLines();
		var gaps:Array<String> = [];
		for (rel in boardSwfs()) {
			var want:String = "source/core/" + rel;
			if (isExempt(rel)) {
				if (lines.exists(want)) {
					gaps.push('豁免件 ${rel}（${exemptionClass(rel)}）不得在 assets/legacy-assets.txt'
						+ ' 有行（豁免 = 整机不入打包链，同步了无消费点；missing 类甚至无文件可拷）');
				}
				continue;
			}
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				continue; // 非豁免缺文件归不变式 4 红，不重复计数
			}
			if (!lines.exists(want)) {
				gaps.push('assets/legacy-assets.txt 缺一行 ${want}：构建期不同步该 swf，'
					+ 'libraries.xml 指向的文件不存在（运行期库为空，格子空白）');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 4（豁免精确与登记 hygiene，issue #509 测试要求原文「只豁免
	// 90019」）：
	// (a) 部署包里不存在的看板 swf 集合必须 == missing 类豁免集合——多一个
	//     = 新的「配置里有包里没有」当场红（补文件或扩登记，显式裁决）；
	//     少一个 = 豁免件有了文件，该入库而不是继续豁免（登记腐化）；
	// (b) corrupt/pipeline 类文件必须在部署包内存在（不在了 = 重分类为
	//     missing）——现登记无这两类（write-tests 普查：zlib 全过、34 件
	//     转换全过），判据留着防未来扩登记时登记面写漏；
	// (c) 豁免集合恰 1 件（计数钉：扩豁免必须重写本钉——多登即未普查先豁免）
	//     且每条理由非空、cls 三态合法。
	public function test_deploy_missing_swfs_are_exactly_the_exemptions() {
		// (a) missing 精确
		var missing:Array<String> = [];
		for (rel in boardSwfs()) {
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				missing.push(rel);
			}
		}
		missing.sort(function(a, b) return a < b ? -1 : 1);
		var expectedMissing:Array<String> = [for (e in EXEMPTIONS) if (e.cls == "missing") e.rel];
		expectedMissing.sort(function(a, b) return a < b ? -1 : 1);
		Assert.same(expectedMissing, missing,
			"部署包缺失的看板 swf 必须与 missing 类豁免逐件一致——新缺失当场红（补文件或扩登记），"
			+ "豁免件补了文件则删登记入库");
		// (b) corrupt/pipeline 类文件必须在（豁免语义「存在但不可入库」的前提）
		for (e in EXEMPTIONS) {
			if (e.cls == "corrupt" || e.cls == "pipeline") {
				Assert.isTrue(FileSystem.exists(DEPLOY_CORE + e.rel),
					'${e.cls} 类豁免件 ${e.rel} 必须在部署包内存在——不在了 = 重分类为 missing'
					+ '（豁免语义「存在但不可入库」的前提塌了）');
			}
			// (c2) 理由非空（ToolMaterialLibrariesTest 同款 hygiene）
			Assert.isTrue(e.reason != null && StringTools.trim(e.reason) != "",
				'豁免件 ${e.rel} 缺理由（每条必须带逐件复核证据）');
			Assert.isTrue(e.cls == "missing" || e.cls == "corrupt" || e.cls == "pipeline",
				'豁免件 ${e.rel} 的 cls 必须是 missing/corrupt/pipeline 三态之一，现 "${e.cls}"');
		}
		// (c1) 计数钉：恰 1 件（issue #509 原文只豁免 90019；write-tests 普查
		// 也没有任何另一件可豁免——audit 零 LEAK、zlib 零坏、34 件转换全过）。
		// 扩豁免必须重写本钉并附同口径普查证据。
		Assert.equals(1, EXEMPTIONS.length,
			"豁免登记恰 1 件（missing 90019，2026-12-31 write-tests 全量普查结论）"
			+ "——新增豁免须附同口径逐件普查实证，未经普查先豁免 = 无据放水");
	}
}
