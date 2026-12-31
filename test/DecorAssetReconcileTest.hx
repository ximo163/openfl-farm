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
 * // changed for #459 implement round-1 回退裁决（write-tests visit 3）：
 * 豁免语义从「部署包无文件」单类扩为**缺失/损坏/管线缺陷三类**——implement
 * round 1 实证普查发现四件部署包内存在但（号称）构建管线不可转换的装饰 swf
 * （diy/265 adler32 校验错、diy/59 转换挂起、diy/62 与 diy/64 JPEG3 解码崩
 * Invalid field access width）。write-tests visit 3 对全部 732 件存在文件做
 * 转换全量普查复核（neko <haxelib swf 3.4.0>/run.n process 逐件实跑），裁决：
 * 265/62/64 三件不可转换复核成立（逐件证据在豁免登记）→ 豁免；
 * **diy/59「无限挂起」复核推翻**——310s 档无产出但不限时实测 388 秒转换
 * 成功落 zip，是 exporter 超线性病型耗时（#304 同族已实证）而非不可转换：
 * 声明它不红构建只烧构建时间，而构建预算裁决是 issue 明文保留的出口
 *（逼近上限输出 BLOCKED），「不要自行只打包一部分」禁止任何阶段静默
 * 摘件——59 不入豁免、必须入库。
 * 不变式 2/3/4 的判据相应从「部署包是否存在」改为「是否登记豁免」。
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
 *   issue 说的「确实没有文件的 2 个」。
 * - 部署目录里另有 30 件 item_info 不再引用的孤儿 swf（10/15/20/32/33/34/
 *   289-292/400-419）：装饰加载链只走 item_info → asset_id.m，孤儿无消费
 *   点，不产生义务（本门不断言它们——打包无害但白占构建时间，归 implement
 *   裁量；issue 的入库域明确是「item_info 各项 asset_id.m 指向」）。
 * - 转换普查（write-tests visit 3 全量实跑）：732 件存在文件逐件 `neko
 *   <haxelib swf 3.4.0>/run.n process <swf> <out.zip> dummy`（构建内嵌转换
 *   同一路，handbook/architecture/render-gate.md「zip 腐蚀防护」节实证
 *   同源），可转换 729 件（含病型慢件 diy/59——310s 档超时但不限时实测
 *   388 秒转换成功，与 diy/1 同属 exporter 超线性耗时病型），不可转换
 *   3 件（损坏 1 + JPEG3 管线崩 2，逐件证据在豁免登记）。729 件可转换件
 *   standalone 合计转换 CPU 时间 ~43 分钟（728 件 5 并发实测 37 分钟、含
 *   每件 neko VM 启动开销 ~0.4s×728≈5min、diy/1 单件即占 301.7s；外加
 *   diy/59 无争用单测 388s≈6.5 分钟）；构建内嵌转换是 lime→swf handler
 *   单进程**串行 in-process**（AssetHelper.processLibraries 一次性调
 *   haxelib run swf process、库循环无并行——无 per-件 VM 启动开销但有
 *   内存累积劣化，microbuild.py 文档实证 4656 库 in-process 累积 8.7GB
 *   RSS），净成本两方向相抵只能 implement 实测。构建时间预算影响如实
 *   记录在此，供 implement 的 BLOCKED 裁决引用。732 件的 zlib 完整性
 *   全量扫（python zlib.decompress）仅 diy/265 一件 adler32 校验错。
 *
 * 五条不变式（issue #459 要什么 2 + 库 id 消歧决定的机器面 + 三类豁免语义）：
 *
 * 1. 普查锚：提取结果必须是 734 件（issue #459 普查数；配置只读，该数
 *    恒定——变了说明提取逻辑坏了而不是配置变了）。
 * 2. 声明：非豁免的每件装饰 swf，libraries.xml 必须有
 *    `<library id="<libraryIdForUrl(src)>" path="assets/legacy/source/
 *    core/<src 去 $url/>">`；且每个 swf 路径只允许一条声明——多余的
 *    声明（实现前 id="1".."4" 这种消歧前的裸数字旧账）是撞库温床，
 *    issue #459 要什么 1 原文「同步改……现有的 4 个 id」即改名而非并存。
 *    豁免件不得声明（missing 类无文件可同步、corrupt/pipeline 类声明了
 *    构建必红——三种情况都是「构建失败或取库失败」）。
 * 3. 同步清单：非豁免的每件装饰 swf 在 assets/legacy-assets.txt 有精确一行
 *    `source/core/module/ui/farm/diy/<n>.swf`（CLAUDE.md：两文件同 commit
 *    改；精确行匹配，不用子串——board/1.swf 是 diy/board/1.swf 的子串，
 *    子串判据会被看板行骗过）。豁免件整机不入打包链：声明与清单行都不
 *    得有（同步了也没有任何消费点——不入库的 swf 运行期永远取不到）。
 * 4. 豁免精确与登记 hygiene：部署包里不存在的装饰 swf 集合 == missing 类
 *    豁免集合（两件）——「配置里有、包里没有」再出现时当场红，要么补
 *    文件要么扩登记（显式裁决）；corrupt/pipeline 类文件必须在部署包内
 *    存在（不在了 = 重分类为 missing）；豁免集合恰 5 件（ToolMaterial-
 *    LibrariesTest 同款计数钉——扩豁免必须重写本钉，多登即未普查先豁免）。
 *    豁免件不得在 libraries.xml 声明、不得在同步清单（见不变式 2/3）。
 * 5. 库 id 全局唯一：libraries.xml 全部 id 无重复（issue #459 要什么 1
 *    「确认 732 个数字不会与别的目录撞名」的载体面——目录消歧只是手段，
 *    撞名的事实判据是 id 唯一性）。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（SceneDecorLibrariesTest 同款）
class DecorAssetReconcileTest {
	static inline var NC_DATA:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";
	static inline var DEPLOY_CORE:String = "legacy/deploy/QFarmFlash/source/core/";

	// ------------------------------------------------------------------
	// 豁免登记（issue #459 要什么 2「确实没有文件的 2 个登记豁免」+ implement
	// round 1 回退裁决的三类扩义；每条理由内嵌逐件复核证据——
	// ToolMaterialLibrariesTest 同款先例「豁免理由非空且含普查证据」）。
	//
	// cls 三态：
	// - missing：配置引用、部署包无文件。原版玩家买这件装饰同样 404 取不到
	//   素材，不显示是原版等价行为——零保真债。
	// - corrupt：部署包内有文件但文件本身损坏（损坏先于管线存在——zlib 层
	//   完整性校验都过不了，不存在「修复 exporter 就能转」的路径）。原版
	//   Flash Player 跑这份部署包同样解压失败加载不到，不显示大概率是原版
	//   等价行为；tools/swf-code-baseline.json 2026-12-15 已登记同件损坏。
	// - pipeline：SWF 结构有效（zlib 完整性过、dump_swf.php 结构可解），是
	//   haxelib swf 3.4.0 exporter（只读不可修）在它们身上崩/挂——豁免它们
	//   可能偏离原版画面（保真债存疑：62/64 的内嵌 JPEG 本身无帧数据，原版
	//   显示结局未实证），登记在案归所有者裁决修复通道（预处理/换管线/
	//   上游修复均不在本单边界）。
	static final EXEMPTIONS:Array<{rel:String, cls:String, reason:String}> = [
		{
			rel: "module/ui/farm/diy/627.swf",
			cls: "missing",
			reason: "item 627 粉笔栅栏（type 3），asset_id.m=2795 → assets 表 "
				+ "<asset id=\"2795\" src=\"$url/module/ui/farm/diy/627.swf\"/>；legacy/deploy/"
				+ "QFarmFlash/source/core/module/ui/farm/diy/ 目录逐文件核实无此文件"
				+ "（write-tests 普查：734 引 732 在 2 缺）。原版网络加载同样 404，不显示是原版等价行为"
		},
		{
			rel: "module/ui/farm/diy/669.swf",
			cls: "missing",
			reason: "item 669 多彩葫芦（type 1），asset_id.m=3860 → assets 表 "
				+ "<asset id=\"3860\" src=\"$url/module/ui/farm/diy/669.swf\"/>；同上目录核实无此文件，"
				+ "原版等价 404"
		},
		{
			rel: "module/ui/farm/diy/265.swf",
			cls: "corrupt",
			reason: "item 265 碧海风情（type 1 背景），asset_id.m=1377。zlib 完整性复核"
				+ "（write-tests visit 3，python zlib.decompress 全量扫 732 件仅此一件坏）："
				+ "Error -3 incorrect data check——raw deflate 绕校验可解出 payload 全长 66970 字节"
				+ "（== 声明长-8），但 stored adler32 尾（1d42200a）≠ payload 实测 adler32（7bb01fc9），"
				+ "payload 或校验尾至少一处损坏，严格 inflate 必经 data check 失败拒绝；"
				+ "neko run.n process 实证转换崩 Uncaught exception - End of file was encountered"
				+ "（SWFRawTag.hx:14/25 读取链）。tools/swf-code-baseline.json 2026-12-15 已登记同件"
				+ "「部署包内文件损坏（zlib 解压失败），原样冻结」。原版 Flash Player 经同款 zlib"
				+ " data check 同样拒绝，不显示大概率原版等价。修复（重封合法 adler 尾）触及"
				+ " CLAUDE.md「不改资产内容」边界，归所有者裁决"
		},
		{
			rel: "module/ui/farm/diy/62.swf",
			cls: "pipeline",
			reason: "item 62 鼎园别墅（type 2 房子），asset_id.m=1068。SWF 本体结构有效"
				+ "（zlib 解压通过、dump_swf.php 结构正常：v8 单帧，DefineBitsJPEG3×1），但内嵌"
				+ " JPEG 流不完整——write-tests visit 3 逐段扫描：DQT×2+DHT×4 后直接 EOI（ffd9），"
				+ "全程无 SOF/SOS 段即无图像帧数据（对照组：转换成功的 250 件 JPEG3 装饰全部"
				+ " SOF0+SOS 齐备）；neko run.n process 实证转换崩 Uncaught exception - Invalid"
				+ " field access : width（swf/exporters/AnimateLibraryExporter.hx:374/1334/627"
				+ " ——TagDefineBitsJPEG3 分支 Image.fromBytes 对无帧 JPEG 返 null 后直取"
				+ " image.width，exporter 缺 null 检查是管线缺陷，haxelib swf 3.4.0 只读不可修）。"
				+ "原版 Flash 对该素材的显示结局未实证（容器无 Flash；JPEG 无帧数据，很可能"
				+ "原版同样显示不出）——豁免的保真债存疑但不可排除，如实登记"
		},
		{
			rel: "module/ui/farm/diy/64.swf",
			cls: "pipeline",
			reason: "item 64 炫彩狗窝（type 4 狗屋），asset_id.m=1074。与 62 同型：SWF 结构"
				+ "有效但内嵌 JPEG 无 SOF/SOS 帧数据（DQT+DHT 后直接 EOI），neko run.n process"
				+ " 转换崩 Invalid field access : width（同一 JPEG3 分支同一行）；write-tests"
				+ " visit 3 独立复现一致。原版显示结局同样未实证，豁免 = 存疑保真债"
		},
		// 注意：diy/59.swf（item 59 白沙围廊 type 3）**不在豁免列**——implement
		// round 1 观测「转换无限挂起」被 write-tests visit 3 复核推翻：310s 超时
		// 档确实无产出（exit=143），但不限时实测 **388 秒转换成功落 zip**
		//（rc=0、zip 385,194 字节、data.json/library.json 解析正常；纯矢量件、
		// 最大 shape 97,473 字节，对照病态耗时校准件 diy/1 的 61,692 字节/73.4s
		// ——exporter 对特定输入形状的超线性耗时，#304/lessons 2026-12-19 已实证
		// 同族病型）。慢 ≠ 不可转换：声明它不红构建，只烧构建时间；构建时间预算
		// 的裁决（逼近上限则整单 BLOCKED）是 issue #459 明文保留给 implement/
		// 所有者的出口——「不要自行只打包一部分」禁止任何人静默摘件，write-tests
		// 用豁免登记立法摘件同样是只打包一部分。它必须入库，预算问题走正路。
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

	// ------------------------------------------------------------------

	// 不变式 1（普查锚）：提取出的装饰 swf 恰好 734 件（issue #459 普查数：
	// 「nc_data.php 的装饰共 734 个不同的 swf」；write-tests 阶段独立复算
	// 一致）。配置只读，该数恒定——变了说明提取逻辑坏了。
	public function test_extraction_matches_issue_census() {
		var swfs:Array<String> = decorSwfs();
		Assert.equals(734, swfs.length, // issue #459 根因节普查数
			"装饰 swf 提取数必须恒为 734（nc_data.php item_info asset_id.m 去重；"
			+ "变了 = 提取逻辑坏，先修提取");
		// 豁免件的引用链在（提取域未漂）：登记每件都必须确实出现在提取结果里
		for (e in EXEMPTIONS) {
			Assert.isTrue(swfs.indexOf(e.rel) != -1,
				'豁免件 ${e.rel} 必须在提取结果里（配置引用链断 = 提取域变了或豁免登记朽坏）');
		}
	}

	// 不变式 2（声明）：非豁免的每件装饰 swf，libraries.xml 声明的
	// id == libraryIdForUrl(src 全 URL 形态)（消歧规则与运行期取库同一条
	// 公式，库名错位 = 取不到库）且 path 指向 assets/legacy/source/core/
	// 下的该 swf；同一 swf 路径只允许一条声明（消歧前的裸数字旧账
	// id="1".."4" 必须改名而不是并存——issue #459「同步改……现有的 4 个
	// id」）。豁免件不得声明：missing 类无文件可同步（声明了构建「Could not
	// find library file」必红），corrupt/pipeline 类声明了转换必崩/挂
	// （构建必红——逐件证据在豁免登记）。
	public function test_decoration_swfs_are_declared_in_libraries_xml() {
		var decl = declaredLibraries();
		var gaps:Array<String> = [];
		for (rel in decorSwfs()) {
			var url:String = "http://page.host/home/qqfarm/core/" + rel;
			var wantId:String = LocalSwfLoader.libraryIdForUrl(url);
			var libPath:String = "assets/legacy/source/core/" + rel;
			var idsOnPath:Array<String> = decl.byPath.exists(libPath) ? decl.byPath.get(libPath) : [];
			if (isExempt(rel)) {
				// 豁免面：三类都不得声明（missing 无文件；corrupt/pipeline 转换必红）
				if (idsOnPath.length > 0) {
					gaps.push('豁免件 ${rel}（${exemptionClass(rel)}）不得有 libraries.xml 声明'
						+ '（missing 无文件可同步、corrupt/pipeline 转换必红），现有 id=${idsOnPath.join(",")}');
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

	// 不变式 3（同步清单）：非豁免的每件装饰 swf 在
	// assets/legacy-assets.txt 有精确一行 `source/core/<rel>`
	//（scripts/sync-legacy-assets.sh 才会把它拷进 assets/legacy/，
	// CLAUDE.md：libraries.xml 与清单同 commit 改）。豁免件整机不入打包链：
	// 清单行也不得有（同步了没有任何消费点——不入库的 swf 运行期永远取
	// 不到；missing 类甚至没有文件可拷）。
	public function test_decoration_swfs_are_in_sync_manifest() {
		var lines:Map<String, Bool> = manifestLines();
		var gaps:Array<String> = [];
		for (rel in decorSwfs()) {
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
					+ 'libraries.xml 指向的文件不存在（运行期库为空，装饰不显示）');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
	}

	// 不变式 4（豁免精确与登记 hygiene，issue #459 要什么 2 后半原文「确实
	// 没有文件的 2 个登记豁免。以后再有『配置里有、包里没有』会当场发现」
	// + implement round 1 回退裁决的三类扩义）：
	// (a) 部署包里不存在的装饰 swf 集合必须 == missing 类豁免集合——多了一个
	//     = 新的「配置里有包里没有」当场红（补文件或扩登记，显式裁决）；
	//     少一个 = 豁免件有了文件，该入库而不是继续豁免（登记腐化）；
	// (b) corrupt/pipeline 类文件必须在部署包内存在——不在了 = 重分类为
	//     missing（登记腐化的另一方向）；
	// (c) 豁免集合恰 5 件（ToolMaterialLibrariesTest 同款计数钉：扩豁免必须
	//     重写本钉——多登即未普查先豁免）且每条理由非空、cls 三态合法。
	public function test_deploy_missing_swfs_are_exactly_the_exemptions() {
		// (a) missing 精确
		var missing:Array<String> = [];
		for (rel in decorSwfs()) {
			if (!FileSystem.exists(DEPLOY_CORE + rel)) {
				missing.push(rel);
			}
		}
		missing.sort(function(a, b) return a < b ? -1 : 1);
		var expectedMissing:Array<String> = [for (e in EXEMPTIONS) if (e.cls == "missing") e.rel];
		expectedMissing.sort(function(a, b) return a < b ? -1 : 1);
		Assert.same(expectedMissing, missing,
			"部署包缺失的装饰 swf 必须与 missing 类豁免逐件一致——新缺失当场红（补文件或扩登记），"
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
		// (c1) 计数钉：恰 5 件——missing 2（issue #459 原文「确实没有文件的 2 个」）
		// + corrupt 1 + pipeline 2（implement round 1 实证普查 4 件，write-tests
		// visit 3 转换全量普查逐件复核：265/62/64 成立，diy/59「无限挂起」被
		// 388 秒不限时成功转换推翻——慢 ≠ 不可转换，预算裁决走 issue 保留出口）。
		// 扩豁免必须重写本钉并附同口径普查证据（转换全量实跑：neko run.n
		// process 逐件）。
		Assert.equals(5, EXEMPTIONS.length,
			"豁免登记恰 5 件（missing 2 + corrupt 1 + pipeline 2，2026-12-30 转换全量普查结论）"
			+ "——新增豁免须附同口径逐件转换实证，未经普查先豁免 = 无据放水");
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
