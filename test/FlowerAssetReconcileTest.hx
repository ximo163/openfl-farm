package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import shim.LocalSwfLoader;

/**
 * 花束 swf 素材入库对账门（issue #521 write-tests 阶段，对实现前状态失败
 * ——allflower.php 20 个花束 id 的 swf，libraries.xml 此刻一件未声明）。形
 * 状照 BoardAssetReconcileTest（issue #509）先例，权威清单同样是配置而不
 * 是部署目录：issue #521 测试要求原文「从 legacy/deploy/QFarmFlash/
 * source/core/config/nc/allflower.php 取出 20 个花束 id，对应的 swf 都在
 * libraries.xml 里。以后缺了就红」。
 *
 * 【消费链与期望值出处】（行号均可指认）：
 *
 * - 花束 id 权威清单：allflower.php:3-25 `$allflower` 数组，键 "1".."20"
 *  共 20 行，每行 `"fId"=>N` 与键一致（write-tests 逐行核对：20 行键位恰
 *  1..20、无缺无重、fId==键）。花束名/花语/need 只是行内陪衬，不入本门。
 * - 客户端消费链（cgi_farm_getusercrop 应答 → 仓库模型）：
 *  WarehouseModel.processAllFlowers（src/module/warehouse/house/
 *  WarehouseModel.hx:1000-1028 = WarehouseModel.as:990-1022）按
 *  flowerPath 逐件拼 :1024 `pic`（"<flowerPath>/<fId>.gif"）与 :1025
 *  `swf`（"<flowerPath>/<fId>.swf"）；flowerPath 后端原文
 *  "module/ui/flower"（cgi_farm_getusercrop.php:38，FlowerCard.hx:104-105
 *  头注同款出处）。两个消费面正对应本单两缺陷：
 *   1) 缩略图：FlowerRenderItem.hx:85-98 / FlowerCard.hx:111 /
 *      SendFlowerWindow.hx:155 裸 Loader 拉 pic（gif）——issue #521 现象
 *      「20 个花束缩略图全不显示」的本体（android lime 无 GIF 解码器，
 *      解码 shim 走 GifDecoder 门）。
 *   2) 预览动画：RecvFlowersPage.hx:84/:97 与 PlantsPage.hx:261 调
 *      FlowerPlayer.play(farmView, flowerPath, fId) → FlowerPlayer.hx:71
 *      `swfUrl = flowerPath + "/" + fId + ".swf"` → :74 `new Loader()`
 *      → :106 load——issue #521 现象「预览动画只是黑幕闪一下」（swf 未入
 *      库，LocalSwfLoader 取不到本地库走 onIoError → close()）。implement
 *      把 :74 换 LocalSwfLoader 后按本门钉的裸数字 id 取库。
 * - 部署包核对（write-tests 逐文件 ls
 *  legacy/deploy/QFarmFlash/source/core/module/ui/flower/）：20 件 swf
 *  （1.swf..20.swf）与 20 件 gif 同目录全在，无缺无孤儿。
 * - 入库可行性普查（write-tests 全量实跑，豁免登记只登得上逐件证据）：
 *   a) `python3 tools/swf_code_audit.py`（CLAUDE.md 资产节门禁，issue #521
 *      要什么原文「先跑 swf_code_audit.py；报 LEAK 的不入库」）——结论
 *      OK、无未对账带代码 swf，flower 20 件零 LEAK（无一件须走「不是素材
 *      须反编译立项」的 BLOCKED 出口）；
 *   b) zlib 完整性：20 件 CWS（v8/v9）逐件 python zlib.decompress 全过
 *      ——无 corrupt 类；
 *   c) 帧脚本普查：tools/dump_swf.php 逐件扫描零 DoAction/DoABC/
 *      SymbolClass/DefineButton2——纯素材，无 FrameScriptCompensation 登记
 *      义务（#58 的登记面不扩到本族）；
 *   d) 转换普查：20 件逐件 `neko <haxelib swf 3,4,0>/run.n process` 全部
 *      rc=0——无 pipeline 类。
 *  即 20 件全须入库，豁免域为空。
 * - 裸数字 id 撞库已由 #459 消解：装饰加 diy_ 前缀让出裸数字号段后 flower
 *  独占（LocalSwfLoader.hx:139-140 注，映射 flower 不加前缀）；libraries.xml
 *  现无任何裸数字 id（write-tests 全量核实），本门新声明不与任何既有 id 撞
 *  ——库 id 全局唯一不变量仍由 DecorAssetReconcileTest 钉死，不重复实现。
 *
 * 四条不变式（issue #521 测试要求 + 豁免语义）：
 *
 * 1. 普查锚：提取结果必须 20 件、id 恰 [1..20]、每行 fId==键（配置只读，
 *    该数恒定——变了说明提取逻辑坏了而不是配置变了）。
 * 2. 声明：非豁免的每件花束 swf，libraries.xml 必须有
 *    `<library id="<libraryIdForUrl(src 绝对 URL 形态)>" path="assets/
 *    legacy/source/core/module/ui/flower/<n>.swf">`（id 消歧规则与运行期
 *    取库同一条公式，库名错位 = 取不到库）；且 id 必须等于花束号的裸数字
 *    形态；每个 swf 路径只允许一条声明。
 * 3. 同步清单：非豁免的每件花束 swf 在 assets/legacy-assets.txt 有精确一行
 *    `source/core/module/ui/flower/<n>.swf`（CLAUDE.md：两文件同 commit 改；
 *    精确行匹配，不用子串）。
 * 4. 豁免精确与登记 hygiene：部署包里不存在的花束 swf 集合 == missing 类
 *    豁免集合（现在两侧都空）——「配置里有、包里没有」再出现当场红；豁免
 *    计数钉 0（扩豁免必须重写本钉并附同口径普查证据）。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（BoardAssetReconcileTest 同款）
class FlowerAssetReconcileTest {
	static inline var ALLFLOWER:String = "legacy/deploy/QFarmFlash/source/core/config/nc/allflower.php";
	static inline var DEPLOY_CORE:String = "legacy/deploy/QFarmFlash/source/core/";

	// ------------------------------------------------------------------
	// 豁免登记（cls 三态语义与 DecorAssetReconcileTest/
	// BoardAssetReconcileTest 相同：missing/corrupt/pipeline）。本族现登记
	// 为空：write-tests 全量普查（类头 a-d 项）20 件全在、audit 零 LEAK、
	// zlib 全过、帧脚本零 tag、转换全过——没有任何一件可豁免。未来部署包
	// 若真缺件（本地改不了 legacy/），按同款结构补 {rel, cls, reason} 并重写
	// 不变式 4 的计数钉。
	static final EXEMPTIONS:Array<{rel:String, cls:String, reason:String}> = [];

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
	// 提取（allflower.php → 花束 id 集，与 implement 的入库清单独立实现
	// ——对账的意义就在两份独立推导必须得出同一结论）

	/** allflower.php 行提取：每行 `"N" => array(... "fId"=>N ...)`。键与
	 * fId 双取（fId 供不变式 1 的键==fId 核对；缺 fId 的行是提取域漂移，
	 * 显式红）。进程内缓存：allflower.php 是只读 legacy，四个对账用例共用
	 * 一次提取。 */
	static var idsCache:Array<{key:String, fId:String}> = null;

	static function flowerIds():Array<{key:String, fId:String}> {
		if (idsCache != null) {
			return idsCache;
		}
		var rowRe:EReg = new EReg('^\\s*"([0-9]+)"\\s*=>\\s*array\\(', "");
		var fIdRe:EReg = new EReg('"fId"\\s*=>\\s*([0-9]+)', "");
		var out:Array<{key:String, fId:String}> = [];
		for (raw in File.getContent(ALLFLOWER).split("\n")) {
			if (!rowRe.match(raw)) {
				continue;
			}
			if (!fIdRe.match(raw)) {
				throw 'allflower.php 行缺 "fId"：${StringTools.trim(raw)}——提取域变了，先改测试（显式裁决）';
			}
			out.push({key: rowRe.matched(1), fId: fIdRe.matched(1)});
		}
		idsCache = out;
		return out;
	}

	/** 花束 swf 部署相对路径：module/ui/flower/<id>.swf（flowerPath 后端
	 * 原文 "module/ui/flower"，WarehouseModel.hx:1025 拼接同款）。 */
	static function swfRel(id:String):String {
		return "module/ui/flower/" + id + ".swf";
	}

	/** libraries.xml 的 id → path 表 + path → id 组（与
	 * BoardAssetReconcileTest.declaredLibraries 同构，dupIds 冗余字段不
	 * 留——库 id 全局唯一由 DecorAssetReconcileTest 面）。 */
	static function declaredLibraries():{byId:Map<String, String>, byPath:Map<String, Array<String>>} {
		var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
		var byId:Map<String, String> = new Map<String, String>();
		var byPath:Map<String, Array<String>> = new Map<String, Array<String>>();
		for (library in project.elementsNamed("library")) {
			var id:String = library.get("id");
			var path:String = library.get("path");
			byId.set(id, path);
			if (!byPath.exists(path)) {
				byPath.set(path, []);
			}
			byPath.get(path).push(id);
		}
		return {byId: byId, byPath: byPath};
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

	// 缺口汇总报告：全量计数 + 前几条样例（20 件全缺时逐条打印不可读）
	static function report(gaps:Array<String>):String {
		var sample:Array<String> = gaps.slice(0, 8);
		return '共 ${gaps.length} 条缺口，样例：\n' + sample.join("\n");
	}

	// ------------------------------------------------------------------

	// 不变式 1（普查锚）：提取出的花束行恰好 20、id 恰 [1..20]、每行
	// fId==键（allflower.php:3-25 共 20 行；issue #521 原因节「20 个花束」；
	// write-tests 阶段独立复算一致）。配置只读，变了说明提取逻辑坏了。
	public function test_extraction_matches_issue_census() {
		var rows = flowerIds();
		Assert.equals(20, rows.length, // issue #521 普查数
			"花束行提取数必须恒为 20（allflower.php $allflower；变了 = 提取逻辑坏，先修提取");
		for (n in 1...21) {
			var id:String = Std.string(n);
			var hits:Int = 0;
			for (r in rows) {
				if (r.key == id) {
					hits++;
					// 键==fId（allflower.php 每行两处写同一号——fId 才是
					// 客户端拼 URL 用的字段（WarehouseModel.hx:1024-1025），
					// 键位是配置序；两者分叉说明读的不是同一行）
					Assert.equals(id, r.fId,
						'花束 ${id} 的键与 fId 必须一致（allflower.php 行内两处同号）');
				}
			}
			Assert.equals(1, hits, '花束 id ${id} 必须恰出现一次（多了 = 提取域漂移）');
		}
	}

	// 不变式 2（声明）：每件花束 swf 在 libraries.xml 有
	// `<library id="<libraryIdForUrl>" path="assets/legacy/source/core/
	// module/ui/flower/<n>.swf">`，id 为花束号裸数字（#459 装饰让出裸数字
	// 号段后 flower 独占，LocalSwfLoader.hx:139-140 映射不加前缀），同一
	// swf 路径恰一条声明。实现前红面：20 件全未声明（libraries.xml 无任何
	// 裸数字 id）。
	public function test_flower_swfs_are_declared_in_libraries_xml() {
		var decl = declaredLibraries();
		var gaps:Array<String> = [];
		for (r in flowerIds()) {
			var rel:String = swfRel(r.fId);
			// $url 由服务端替换成部署绝对形态（common.php:15-17，
			// BoardAssetReconcileTest:272 同款出处）；映射只看 module/ 尾段，
			// host 用占位值
			var url:String = "http://page.host/home/qqfarm/core/" + rel;
			var wantId:String = LocalSwfLoader.libraryIdForUrl(url);
			var libPath:String = "assets/legacy/source/core/" + rel;
			var idsOnPath:Array<String> = decl.byPath.exists(libPath) ? decl.byPath.get(libPath) : [];
			if (isExempt(rel)) {
				if (idsOnPath.length > 0) {
					gaps.push('豁免件 ${rel}（${exemptionClass(rel)}）不得有 libraries.xml 声明，'
						+ '现有 id=${idsOnPath.join(",")}');
				}
				continue;
			}
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				// 非豁免却缺文件 = 新的「配置里有、包里没有」——归不变式 4 红
				//（登记裁决面），不在本门重复计数
				continue;
			}
			if (wantId != r.fId) {
				gaps.push('花束 ${r.fId} 的映射 id 走形：libraryIdForUrl("${url}") = "${wantId}"，'
					+ '应为裸数字 "${r.fId}"（flower 不加前缀，LocalSwfLoader.hx:139-140）');
				continue;
			}
			if (!decl.byId.exists(wantId)) {
				gaps.push('libraries.xml 缺 <library id="${wantId}">：${rel} 预览动画经'
					+ ' FlowerPlayer（实现后走 LocalSwfLoader）按该 id 取本地库，'
					+ '未声明 = 取不到库（onIoError → close()，预览只是黑幕一闪，issue #521 本单修的洞）');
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

	// 不变式 3（同步清单）：每件花束 swf 在 assets/legacy-assets.txt 有精确
	// 一行 `source/core/module/ui/flower/<n>.swf`（scripts/
	// sync-legacy-assets.sh 才会把它拷进 assets/legacy/，CLAUDE.md：
	// libraries.xml 与清单同 commit 改）。实现前红面：20 件全无行。
	public function test_flower_swfs_are_in_sync_manifest() {
		var lines:Map<String, Bool> = manifestLines();
		var gaps:Array<String> = [];
		for (r in flowerIds()) {
			var rel:String = swfRel(r.fId);
			var want:String = "source/core/" + rel;
			if (isExempt(rel)) {
				if (lines.exists(want)) {
					gaps.push('豁免件 ${rel}（${exemptionClass(rel)}）不得在 assets/legacy-assets.txt'
						+ ' 有行（豁免 = 整机不入打包链）');
				}
				continue;
			}
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				continue; // 非豁免缺文件归不变式 4 红，不重复计数
			}
			if (!lines.exists(want)) {
				gaps.push('assets/legacy-assets.txt 缺一行 ${want}：构建期不同步该 swf，'
					+ 'libraries.xml 指向的文件不存在（运行期库为空，预览黑幕一闪）');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 4（豁免精确与登记 hygiene）：
	// (a) 部署包里不存在的花束 swf 集合必须 == missing 类豁免集合——多一个
	//     = 新的「配置里有包里没有」当场红（补文件或扩登记，显式裁决）；
	//     少一个 = 豁免件有了文件，该入库而不是继续豁免（登记腐化）；
	// (b) corrupt/pipeline 类文件必须在部署包内存在（不在了 = 重分类为
	//     missing）——现登记无这两类；
	// (c) 豁免计数钉 0（write-tests 普查：20/20 在包、audit 零 LEAK、zlib
	//     全过、帧脚本零 tag、neko 转换全过——无一件可豁免）。扩豁免必须
	//     重写本钉并附同口径普查证据。
	public function test_deploy_missing_swfs_are_exactly_the_exemptions() {
		// (a) missing 精确
		var missing:Array<String> = [];
		for (r in flowerIds()) {
			var rel:String = swfRel(r.fId);
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				missing.push(rel);
			}
		}
		missing.sort(function(a, b) return a < b ? -1 : 1);
		var expectedMissing:Array<String> = [for (e in EXEMPTIONS) if (e.cls == "missing") e.rel];
		expectedMissing.sort(function(a, b) return a < b ? -1 : 1);
		Assert.same(expectedMissing, missing,
			"部署包缺失的花束 swf 必须与 missing 类豁免逐件一致——新缺失当场红（补文件或扩登记），"
			+ "豁免件补了文件则删登记入库");
		// (b) corrupt/pipeline 类文件必须在（豁免语义「存在但不可入库」的前提）
		for (e in EXEMPTIONS) {
			if (e.cls == "corrupt" || e.cls == "pipeline") {
				Assert.isTrue(FileSystem.exists(DEPLOY_CORE + e.rel),
					'${e.cls} 类豁免件 ${e.rel} 必须在部署包内存在——不在了 = 重分类为 missing');
			}
			Assert.isTrue(e.reason != null && StringTools.trim(e.reason) != "",
				'豁免件 ${e.rel} 缺理由（每条必须带逐件复核证据）');
			Assert.isTrue(e.cls == "missing" || e.cls == "corrupt" || e.cls == "pipeline",
				'豁免件 ${e.rel} 的 cls 必须是 missing/corrupt/pipeline 三态之一，现 "${e.cls}"');
		}
		// (c) 计数钉：0 件（2026-01-02 write-tests 全量普查结论，证据见类头
		// a-d 项）。新增豁免须附同口径逐件普查实证，未经普查先豁免 = 无据放水。
		Assert.equals(0, EXEMPTIONS.length,
			"豁免登记恰 0 件（20 件全在包、audit 零 LEAK、zlib/帧脚本/转换全过）"
			+ "——新增豁免须附同口径逐件普查实证");
	}
}
