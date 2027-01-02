package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;
import shim.LocalSwfLoader;

/**
 * [牧场入口 4/7] 牧场素材清单对账门（issue #514 write-tests 阶段，对实现前
 * 状态失败——盘上被引用的 217 件此时未声明：z 装饰 178 + 声道 2 叫声 27 +
 * mc_card 卡牌 8 + 限购瓦 4；修复前对账工具输出「【缺失】217 件」）。权威
 * 清单是配置 + 代码模板地址族，不是部署目录盘点（BoardAssetReconcileTest
 * #509 同款形状）；实现是 tools/pasture_asset_reconcile.py（issue 交付 1+2）
 * 的**独立 Haxe 镜像**——对账的意义就在两份独立推导必须得出同一结论，本
 * 文件不 import 那个工具、逐句重推。
 *
 * 【地址域与期望值出处】（issue #514 测试要求原文「配置里引用且部署包存在
 * 的 swf 必须能在 libraries.xml 里找到；豁免件逐件列出理由」）：
 *
 * 1. 配置：mc_main.php / mc_card.php 的 `<<<XML` heredoc（$url 是 web_root
 *    = legacy/deploy/QFarmFlash/source/core，legacy/manifest.json）、
 *    wild_v_37.xml（wild@url 下发的野场景配置）、mcloader 入口 flashvar
 *    loadingUrl（mc.htm:42 loading2_v_3.swf）。共 34 个 swf 形地址：moduleList
 *    main+物料 5、moduleList2 指件 7（main/task/upgrade?v=1/drop9/action/
 *    intel/mouse）、wild@loader、updataDen@url+@firstOpen、flopSWF、
 *    magicalBaby@uiUrl（appimg CDN 外网）、levelup@url、activity wildAdvanture
 *    @src；mc_card card@src ×8；wild_v_37.xml swf 引用 ×6；loading2_v_3。
 * 2. 代码模板族（src/mc/**、src/wild/**、src/mc/view/farm/GetCropID.hx 拼址
 *    ——牧场进程消费的是这份（ShopSeedWindow.hx:21 import
 *    mc.view.farm.GetCropID）；src/common/GetCropID.hx 是农场 main3 进程的
 *    crop 解析器、其族不在牧场域。成员按部署目录枚举 / 按配置门生成）：
 *    - product p*.swf ×293（ProductContainer.hx:409）；
 *    - aswf a*.swf ×594（GetCropID.hx:281/283 getAnimalURL，Animal.hx:413）；
 *    - z 装饰 ×178（GetCropID.hx:118-178 idToDiyUrl2——z1 130 + z2_102 系 24
 *      + z3_103 系 24，_ok/_ing 是 9-13 级研发两态）；
 *    - a* b_s.swf ×4（GetCropID.hx:380 getShopIconUrl param4 限购瓦）；
 *    - hunter h_*.swf ×13（Pasturelands.hx:705，moduleList2 hunter 前缀）；
 *    - wildanimal_*.swf ×5 / weapon*.swf ×7 / bg.swf ×1（McAPI.hx:167-173
 *      getURL + src/wild WildAnimal.hx:69/:151 requestClass；bg 是 WildScene
 *      WildStage.as:277——#248 素材先行已入库）；
 *    - 叫声两声道（ShopSeedWindow.hx 是唯一消费方，商店瓦点开才构造 URL）：
 *      声道 1 s<cId>.swf 门 = mc_data sound="1" ∩ 商店在售（animaltype.php
 *      298 头；ShopSeedWindow.hx:432 idToSound==1）→ 34 个 URL（盘上有 30，
 *      缺 4 原版 404）；声道 2 门 = ("小贴士："+getTipInfo).indexOf("    ")
 *      （ShopSeedWindow.hx:470-471 真公式逐句）——heredoc 缩进保留在文本
 *      节点首部（GetCropID.hx:866 textOf 拼接原样文本；XML.ignoreWhitespace
 *      的 haxe 缺位见 GetCropID.hx:540 PORT-NOTE），292/299 过门，
 *      **6291-6294/1497-1499 这 7 条行内 tip（无首部缩进、无内部 4 连空格）
 *      门不开**（门关件盘上也无文件）。盘上 56 件全部门开 → 全部须声明
 *      （#89 只按 sound="1" 口径入了 29 件，本单补 27 件）。
 * 3. 单件/死路：flopGift（GetCropID.hx:213）、help（HelpWindow.hx:54）、
 *    361（NPContainer.hx:79）、kfc_mc / hpActivityRes（MyIconBar.hx:209/:216）、
 *    plan.swf（Master2.hx:353）、module/mc/main/animal/ 整目录
 *    （MainCommand.hx:1277 getCropsMaterial）。
 *
 * 【两道叫声门的口径教训】（#514 对账更正 #89 旧注）：#89 把两声道都记成
 * idToSound 门。实际声道 1 是 idToSound==1、声道 2 是「小贴士：」文本门——
 * 两门互独立：s1002/s1503/s1522 成年叫声门关（sound="0"）、幼仔叫声门开，
 * 是声道 1 的盘上多余件；6291-6294/1497-1499 是声道 2 的门关件。本单首版
 * 曾把声道 2 门误当「凡有 <tip> 即过」推成 299 全过——写本测试逐句复刻
 * ShopSeedWindow 真公式时抓出：门开 292/299，门关 7 条行内 tip。**门谓词
 * 必须逐句复刻运行期公式，结构性近似（元素存在性）会造出假门**。
 *
 * 不变式（issue 测试要求 + BoardAssetReconcileTest #509 先例形状）：
 * 1. 普查锚：各域成员计数与门集钉死——提取逻辑漂移/配置被改动当场红；
 * 2. 声明+同步：非豁免的每个盘上 swf，libraries.xml 声明的 id ==
 *    LocalSwfLoader.libraryIdForUrl(运行期 URL)（库名错位 = 取不到库）且
 *    path 落 assets/legacy/source/core/<rel>，legacy-assets.txt 有精确行
 *    （两文件同 commit 改，CLAUDE.md）；实现前红面 = 217 件；
 * 3. 豁免精确：13 件逐件理由（main_swfs 批次 / #249 负断言钉死 / LEAK /
 *    活动窗已关 / 声道 1 门关多余件），每件必须在地址域内、必须在部署包
 *    里存在（豁免语义「在盘不入库」的前提）、不得声明不得入清单——
 *    翻案（某批次入库 WildScene_v_25 等）必须先改本账，显式决策；
 * 4. 部署缺失精确：配置引用但盘上没有的 swf 集合 == 钉死集（原版同样
 *    404，移植版不造件）——新缺失当场红；外网/查询串/声道 2 缺位单列；
 * 5. 查询串拦路 + xml 直引：upgrade_v_1.swf?v=1 与 aswf ?v= 族运行期
 *    URL 过不了 libraryIdForUrl 的 \.swf$ 判（shim 现行为，既有缺口另
 *    立项）；wild_v_37.xml / animal_v_145.xml 是数据文件走 <assets> 直引。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（BoardAssetReconcileTest 同款）
class PastureAssetReconcileTest {
	static inline var DEPLOY_CORE:String = "legacy/deploy/QFarmFlash/source/core/";
	static inline var MODULE_DIR:String = DEPLOY_CORE + "module/";
	static inline var RUNTIME_URL_PREFIX:String = "http://page.host/home/qqfarm/core/";

	public function new() {}

	// ------------------------------------------------------------------
	// 豁免登记（在盘不入库；逐件理由内嵌证据——ToolMaterialLibrariesTest
	// 同款 hygiene 先例）。rel 是 module/ 相对路径。
	static final EXEMPTIONS:Array<{rel:String, cls:String, reason:String}> = [
		{
			rel: "Master2_v_142.swf",
			cls: "main_swfs",
			reason: "mc_main.php moduleList <module name=main>——主程序代码 swf：本移植即其翻译本体（scripts/decompile-legacy.sh main_swfs 名单）"
		},
		{
			rel: "mc/farm/wild/WildShell_v_33.swf",
			cls: "main_swfs",
			reason: "mc_main.php wild@loader + wild_v_37.xml 双源引用——main_swfs 反编译名单（#248 牧场 wild 批次），入库随批次；农场侧同位壳 WildShellNc_v_5 已在库"
		},
		{
			rel: "mc/farm/wild/WildScene_v_25.swf",
			cls: "main_swfs",
			reason: "wild_v_37.xml 引用——main_swfs 反编译名单（#248），入库随牧场 wild 批次"
		},
		{
			rel: "mc/farm/wild/ToolScene_v_24.swf",
			cls: "main_swfs",
			reason: "wild_v_37.xml 引用——main_swfs 反编译名单（#248），入库随牧场 wild 批次"
		},
		{
			rel: "wildAdv/WildAdvMain_v_9.swf",
			cls: "main_swfs",
			reason: "mc_main.php activity_list <activity id=wildAdvanture> @src——外部联合活动模块，main_swfs 名单（#248 牧场 wild 批次）"
		},
		{
			rel: "mc/farm/enemy/mouse.swf",
			cls: "excluded_249",
			reason: "mc_main.php moduleList2 <module name=mouse> 指件——原版死功能零消费点，#249 负断言钉死（PastureMaterialLibrariesTest）"
		},
		{
			rel: "mc/main/windows/flopGift.swf",
			cls: "excluded_249",
			reason: "GetCropID.hx:213 getFlopUrl——活动切割模块（WindowLayer 反射链恒 null 不可达），#249 负断言钉死"
		},
		{
			rel: "mc/main/windows/flopGift_v_5.swf",
			cls: "excluded_249",
			reason: "mc_main.php <flopSWF> 配置指件——同 flopGift 活动切割链不可达，#249 负断言钉死"
		},
		{
			rel: "mc/main/outswf/help.swf",
			cls: "leak_248",
			reason: "HelpWindow.hx:54——swf_code_audit 报 LEAK（自带交互 AS3 6 类），#248 专项立项翻译，暂不入库（issue #65 help.swf 教训：LEAK 件不是素材）"
		},
		{
			rel: "ui/361.swf",
			cls: "gated_dead",
			reason: "NPContainer.hx:79 / NPCView.hx:84——a361 活动窗 mc_main.php <a361> 6/26/2012-7/1/2012 已永久关闭，URL 不会被构造"
		},
		{
			rel: "mc/main/sound/animal/1/s1002.swf",
			cls: "ch1_gate_closed",
			reason: "成年叫声门不开：mc_data sound=\"0\"≠1（ShopSeedWindow.hx:432 idToSound==1 才显 SoundIcon）——部署盘多余件，不入库（#514 对账裁决）"
		},
		{
			rel: "mc/main/sound/animal/1/s1503.swf",
			cls: "ch1_gate_closed",
			reason: "成年叫声门不开：mc_data sound=\"0\"≠1——部署盘多余件（该动物幼仔叫声门开，snd2_s1503 已入库）"
		},
		{
			rel: "mc/main/sound/animal/1/s1522.swf",
			cls: "ch1_gate_closed",
			reason: "成年叫声门不开：mc_data sound=\"0\"≠1——部署盘多余件（同上，snd2_s1522 已入库）"
		}
	];

	static function exemptRel(rel:String):Bool {
		for (e in EXEMPTIONS) {
			if (e.rel == rel) {
				return true;
			}
		}
		return false;
	}

	// ------------------------------------------------------------------
	// 提取（全程 indexOf/split 切片——eval 上 matchedRight 每次把余串整段复制，
	// 大文本逐次锚定实测一次 49 秒，nc_data.php assetTable 教训；本域最大
	// 文本 mc_data.php 272KB，切片版毫秒级）。进程内缓存：legacy 只读，
	// 五个用例共用一次提取。

	static function heredoc(relPhp:String):String {
		var txt:String = File.getContent(DEPLOY_CORE + relPhp);
		var openAt:Int = txt.indexOf("<<<XML");
		if (openAt == -1) {
			throw relPhp + " 缺 <<<XML heredoc——提取域变了，先改测试（显式裁决）";
		}
		var bodyStart:Int = txt.indexOf("\n", openAt) + 1;
		var bodyEnd:Int = txt.indexOf("\nXML;", bodyStart);
		if (bodyEnd == -1) {
			throw relPhp + " heredoc 无 XML; 终止行——文件行尾形态变了，先改测试";
		}
		return txt.substring(bodyStart, bodyEnd);
	}

	// eval 的 EReg.matchSub(s,pos) 把 pos 当 **UTF-8 字节位**解释、matchedPos()
	// 却回**字符位**——含中文的文本上坐标错层，同一命中会对一串连续 pos
	// 重复上报（2027-01-02 probe 实证：mc_main.php heredoc 7KB/含中文，
	// 无 "g" 时 pos 形同虚设永远回第一个命中，带 "g" + max(end,pos+1) 护栏
	// 也照样重复——CropStageLibrariesTest.hx:189-199 记的「不带 g 只回第一个
	// 命中」只是一半，多字节文本还有这层；纯 ASCII 文本上两种坐标重合才
	// 看不出）。安全迭代 = 每轮把余串切片成**新 String** 再整体 match()：
	// 命中状态随字符串换新而重置（CropStage 逐行扫 5920 行即此证），而
	// matched()/matchedPos() 对单次调用恒报对值。本文件文本 ≤272KB、命中
	// 数十，O(n·k) 切片成本毫秒级（nc_data.php 990KB×5920 行的 49 秒教训
	// 在这个量级下不成立）。
	static function each(re:EReg, s:String, fn:EReg->Void):Void {
		var rest:String = s;
		while (re.match(rest)) {
			var m:{pos:Int, len:Int} = re.matchedPos();
			if (m.len <= 0) {
				break; // 零宽命中护栏（本文件 pattern 皆非零宽，防形态漂移）
			}
			fn(re);
			rest = rest.substr(m.pos + m.len);
		}
	}

	/** "$url/xxx" → "xxx"（$url 是 web_root = source/core）。 */
	static function stripUrl(addr:String):String {
		return StringTools.startsWith(addr, "$url/") ? addr.substr("$url/".length) : addr;
	}

	/** 地址（module/ 前缀的 module/ 相对路径、query 保留）的磁盘判位：剥
	 * query 后落 source/core/<addr>——addr 含 module/ 段（$url/module/…
	 * 原样），而 DEPLOY_CORE 止于 source/core/，正好衔接（别用
	 * MODULE_DIR，它已含 module/ 会叠出 module/module/）。 */
	static function onDisk(addr:String):Bool {
		return FileSystem.exists(DEPLOY_CORE + addr.split("?")[0]);
	}

	// ---- 配置地址（34 个 swf 形）----

	static var configCache:Array<{addr:String, prov:String}> = null;

	static function configAddrs():Array<{addr:String, prov:String}> {
		if (configCache != null) {
			return configCache;
		}
		var out:Array<{addr:String, prov:String}> = [];
		var mcMain:String = heredoc("source/xml/mod/mc_main.php");
		each(~/<material url="([^"]+)"/, mcMain, function(re) {
			out.push({addr: stripUrl(re.matched(1)), prov: "mc_main.php moduleList main <material>（Loading 链）"});
		});
		each(~/<module name="([^"]+)" url="([^"]+)"/, mcMain, function(re) {
			var url:String = re.matched(2);
			// 目录前缀行（hunter/ wildanimal/ wildaweapon/）尾带 /，成员由
			// 代码模板族枚举，本表只收 swf 形指件
			if (StringTools.endsWith(url, ".swf") || url.indexOf(".swf?") != -1) {
				out.push({addr: stripUrl(url), prov: "mc_main.php <module name=" + re.matched(1) + ">"});
			}
		});
		each(~/<wild url="([^"]+)" loader="([^"]+)"/, mcMain, function(re) {
			out.push({addr: stripUrl(re.matched(2)), prov: "mc_main.php wild@loader"});
		});
		each(~/<updataDen url="([^"]+)" firstOpen="([^"]+)"/, mcMain, function(re) {
			out.push({addr: stripUrl(re.matched(1)), prov: "mc_main.php updataDen@url（ResearchWin.hx:685-691）"});
			out.push({addr: stripUrl(re.matched(2)), prov: "mc_main.php updataDen@firstOpen（ResearchFirstOpen.hx:63）"});
		});
		each(~/<flopSWF>([^<]*)<\/flopSWF>/, mcMain, function(re) {
			out.push({addr: StringTools.trim(re.matched(1)), prov: "mc_main.php <flopSWF>（翻牌活动窗）"});
		});
		each(~/<magicalBaby uiUrl="([^"]+)"/, mcMain, function(re) {
			out.push({addr: re.matched(1), prov: "mc_main.php magicalBaby@uiUrl（appimg CDN，2012 已过期）"});
		});
		each(~/<levelup url="([^"]+)"/, mcMain, function(re) {
			out.push({addr: stripUrl(re.matched(1)), prov: "mc_main.php levelup@url（升级窗素材）"});
		});
		each(~/<activity\b([^>]*)>/, mcMain, function(re) {
			var attrs:String = re.matched(1);
			var idRe:EReg = ~/id="([^"]*)"/;
			var id:String = idRe.match(attrs) ? idRe.matched(1) : "";
			var srcRe:EReg = ~/src="([^"]+)"/;
			if (srcRe.match(attrs)) {
				out.push({addr: stripUrl(srcRe.matched(1)), prov: "mc_main.php activity_list <activity id=" + id + "> @src"});
			}
		});
		var mcCard:String = heredoc("source/xml/mod/mc_card.php");
		each(~/<card id="([^"]+)"[^>]*src="([^"]+)"/, mcCard, function(re) {
			out.push({addr: stripUrl(re.matched(2)), prov: "mc_card.php card id=" + re.matched(1) + "（Master2.loadCardXML → idToCardSrc → MaterialLoaderProxy.loadMaterial）"});
		});
		var wildXml:String = File.getContent(MODULE_DIR + "mc/farm/wild/wild_v_37.xml");
		each(~/[\w.$\/-]+\.swf/, wildXml, function(re) {
			out.push({addr: stripUrl(re.matched(0)), prov: "wild_v_37.xml 引用（牧场野场景模块/物料）"});
		});
		out.push({addr: "module/loading2_v_3.swf", prov: "mc.htm:42 flashvar loadingUrl（common/view/Loading.loadBar，#512）"});
		configCache = out;
		return out;
	}

	// ---- 门数据（mc_data.php 动物配置 + animaltype.php 商店在售表）----

	static var soundCache:Map<String, String> = null;
	static var tipCache:Map<String, String> = null;
	static var vAttrCache:Map<String, Bool> = null;
	static var shopCache:Map<String, Bool> = null;

	static function parseGates():Void {
		if (soundCache != null) {
			return;
		}
		soundCache = new Map<String, String>();
		tipCache = new Map<String, String>();
		vAttrCache = new Map<String, Bool>();
		var body:String = heredoc("source/xml/mod/mc_data.php");
		// <animal …>…</animal> 分片：片内首个 <tip> 必属本动物（分片在
		// 下一个 <animal 前截止）
		var pieces:Array<String> = body.split("<animal ");
		var idRe:EReg = ~/id="(\d+)"/;
		var soundRe:EReg = ~/sound="(\d+)"/;
		var vRe:EReg = ~/\bv="(\d+)"/;
		for (i in 1...pieces.length) {
			var piece:String = pieces[i];
			var attrs:String = piece.substring(0, piece.indexOf(">"));
			if (!idRe.match(attrs)) {
				continue;
			}
			var id:String = idRe.matched(1);
			soundCache.set(id, soundRe.match(attrs) ? soundRe.matched(1) : "");
			if (vRe.match(attrs)) {
				vAttrCache.set(id, true);
			}
			var tipAt:Int = piece.indexOf("<tip>");
			if (tipAt != -1) {
				var tipEnd:Int = piece.indexOf("</tip>", tipAt);
				tipCache.set(id, piece.substring(tipAt + "<tip>".length, tipEnd));
			}
		}
		shopCache = new Map<String, Bool>();
		var cIdRe:EReg = ~/"cId"\s*=>\s*(\d+)/;
		for (raw in File.getContent(DEPLOY_CORE + "config/mc/animaltype.php").split("\n")) {
			if (StringTools.startsWith(StringTools.trim(raw), "#")) {
				continue;
			}
			if (cIdRe.match(raw)) {
				shopCache.set(cIdRe.matched(1), true);
			}
		}
	}

	/** 声道 1 门（ShopSeedWindow.hx:432）：mc_data sound="1" ∩ 商店在售。 */
	static function ch1Gated():Array<String> {
		parseGates();
		var out:Array<String> = [];
		for (id => snd in soundCache) {
			if (snd == "1" && shopCache.exists(id)) {
				out.push(id);
			}
		}
		out.sort(Reflect.compare);
		return out;
	}

	/** 声道 2 真门（ShopSeedWindow.hx:470-471 逐句）：("小贴士："+tip)
	 * indexOf("    ") != -1。heredoc 缩进保留在文本节点首部使 292/299 过门
	 * ——6291-6294/1497-1499 行内 tip 无缩进也无内部 4 连空格，门不开。 */
	static function ch2GateOpen(cId:String):Bool {
		parseGates();
		var tip:String = tipCache.get(cId);
		return tip != null && ("小贴士：" + tip).indexOf("    ") != -1;
	}

	/** 有 tip 但门不开的动物 id 集（7 条行内 tip）。 */
	static function ch2GateClosed():Array<String> {
		parseGates();
		var out:Array<String> = [];
		for (id => tip in tipCache) {
			if (!ch2GateOpen(id)) {
				out.push(id);
			}
		}
		out.sort(Reflect.compare);
		return out;
	}

	/** 声道 2 URL 构造域：真门开 ∩ 商店在售（291 头）。 */
	static function ch2GatedCount():Int {
		parseGates();
		var n:Int = 0;
		for (id => _ in tipCache) {
			if (ch2GateOpen(id) && shopCache.exists(id)) {
				n++;
			}
		}
		return n;
	}

	static function dirSwfs(relDir:String, filter:EReg = null):Array<String> {
		var out:Array<String> = [];
		var abs:String = MODULE_DIR + relDir;
		if (!FileSystem.exists(abs)) {
			return out;
		}
		var names:Array<String> = FileSystem.readDirectory(abs);
		names.sort(Reflect.compare);
		for (n in names) {
			if (!StringTools.endsWith(n, ".swf")) {
				continue;
			}
			if (filter == null || filter.match(n)) {
				out.push(relDir + n);
			}
		}
		return out;
	}

	// ---- 地址域（配置 + 代码模板族 + 单件/死路；dead = 整目录死路族，
	// 无成员可枚举——按「引用的目录不存在」钉在不变式 4）----

	static var domainCache:Array<{addr:String, prov:String, dead:Bool}> = null;

	static function domain():Array<{addr:String, prov:String, dead:Bool}> {
		if (domainCache != null) {
			return domainCache;
		}
		var out:Array<{addr:String, prov:String, dead:Bool}> = [];
		function add(addr:String, prov:String, dead:Bool = false) {
			out.push({addr: addr, prov: prov, dead: dead});
		}
		for (c in configAddrs()) {
			add(c.addr, c.prov);
		}
		for (rel in dirSwfs("mc/farm/product/")) {
			add("module/" + rel, "ProductContainer.hx:409 getMaterial(\"Product\"+id) url 族");
		}
		for (rel in dirSwfs("mc/farm/aswf/")) {
			add("module/" + rel, "GetCropID.hx:281/283 getAnimalURL（Animal.hx:413；带 v 动物另拼 ?v= 见查询串拦路门）");
		}
		for (rel in dirSwfs("mc/farm/diy/")) {
			add("module/" + rel, "GetCropID.hx:118-178 idToDiyUrl2（Pasture.itemsChange → DiyScene.setDIYUrl → FileLoader）");
		}
		for (rel in dirSwfs("mc/farm/animal/", ~/b_s\.swf$/)) {
			add("module/" + rel, "GetCropID.hx:380 getShopIconUrl param4（CropItem.hx:150 cType==6 限购件）");
		}
		for (rel in dirSwfs("mc/farm/hunter/")) {
			add("module/" + rel, "Pasturelands.hx:705 requestClass（moduleList2 hunter 前缀拼 h_<id>.swf）");
		}
		for (rel in dirSwfs("mc/farm/wild/", ~/^wildanimal_\d+\.swf$/)) {
			add("module/" + rel, "McAPI.hx:167-169 getURL(\"wildanimal\")（src/wild WildAnimal.hx:69 requestClass）");
		}
		for (rel in dirSwfs("mc/farm/wild/", ~/^weapon\d+\.swf$/)) {
			add("module/" + rel, "McAPI.hx:171-173 getURL(\"wildaweapon\")（WildAnimal.hx:151 requestClass）");
		}
		add("module/mc/farm/wild/bg.swf", "WildScene_v_25 WildStage.as:277 _bglder.load（#248 批次，素材 #249 先行入库）");
		// 叫声道 1：门驱动生成成员（含盘缺 4 件——原版 404 缺口要在账上）
		for (id in ch1Gated()) {
			add("module/mc/main/sound/animal/1/s" + id + ".swf", "ShopSeedWindow.hx:760 onSoundClick（门：sound=\"1\" ∩ 在售）");
		}
		// 叫声道 2：盘上枚举（真门校验在不变式 1 的盘上多余件钉里）
		for (rel in dirSwfs("mc/main/sound/animal/2/")) {
			add("module/" + rel, "ShopSeedWindow.hx:509 onSoundClick2（门：\"小贴士：\"+tip indexOf(\"    \")）");
		}
		// 单件/死路（模板族常量成员）
		add("module/mc/main/windows/flopGift.swf", "GetCropID.hx:213 getFlopUrl");
		add("module/mc/main/outswf/help.swf", "HelpWindow.hx:54");
		add("module/ui/361.swf", "NPContainer.hx:79 / NPCView.hx:84（a361 活动窗）");
		add("module/mc/kfc_mc.swf", "MyIconBar.hx:209 loadAdvertiseIcon");
		add("module/mc/hpActivityRes.swf", "MyIconBar.hx:216（hp 活动位）");
		add("module/mc/main/plan.swf", "Master2.hx:353 houseDataChange（窝棚升级浮层）");
		add("module/mc/main/animal/", "MainCommand.hx:1277 getCropsMaterial（a<cId>.swf 族）", true);
		domainCache = out;
		return out;
	}

	// ---- libraries.xml / legacy-assets.txt ----

	static var declCache:{byId:Map<String, String>, byPath:Map<String, Int>} = null;
	static var assetsPathsCache:Map<String, Bool> = null;

	static function declaredLibraries():{byId:Map<String, String>, byPath:Map<String, Int>} {
		if (declCache != null) {
			return declCache;
		}
		var project:Xml = Xml.parse(File.getContent("libraries.xml")).firstElement();
		var byId:Map<String, String> = new Map<String, String>();
		var byPath:Map<String, Int> = new Map<String, Int>();
		for (library in project.elementsNamed("library")) {
			byId.set(library.get("id"), library.get("path"));
			var p:String = library.get("path");
			byPath.set(p, byPath.exists(p) ? byPath.get(p) + 1 : 1);
		}
		var assets:Map<String, Bool> = new Map<String, Bool>();
		for (a in project.elementsNamed("assets")) {
			assets.set(a.get("path"), true);
		}
		assetsPathsCache = assets;
		declCache = {byId: byId, byPath: byPath};
		return declCache;
	}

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

	static function report(gaps:Array<String>):String {
		var sample:Array<String> = gaps.slice(0, 8);
		return '共 ${gaps.length} 条缺口，样例：\n' + sample.join("\n");
	}

	// ------------------------------------------------------------------

	// 不变式 1（普查锚）：各域成员计数与门集钉死——配置只读，数字漂移 =
	// 提取逻辑坏（先修提取，别改钉）。出处：write-tests 阶段独立复算，
	// 与 tools/pasture_asset_reconcile.py 报告互为印证。
	public function test_extraction_anchors() {
		// 配置：34 个 swf 形地址（含 1 个查询串、1 个外网 CDN、目录前缀行不计）
		Assert.equals(34, configAddrs().length,
			"配置 swf 地址提取数必须恒为 34——变了 = 提取域漂了（mc_main/mc_card/wild_v_37/loading2）");
		// 家族成员计数（部署目录枚举）
		var familyCounts:Array<{dir:String, n:Int, why:String}> = [
			{dir: "mc/farm/product/", n: 293, why: "ProductContainer.hx:409 物料族"},
			{dir: "mc/farm/aswf/", n: 594, why: "297 动物 × _0/_1 两档（#249 入库）"},
			{dir: "mc/farm/diy/", n: 178, why: "z 装饰族（z1 130 + z2_102 系 24 + z3_103 系 24，#514 入库）"},
			{dir: "mc/farm/hunter/", n: 13, why: "猎人族（#249 入库）"},
			{dir: "mc/main/sound/animal/2/", n: 56, why: "声道 2 盘上件（#89 29 + #514 27）"},
			{dir: "mc/main/sound/animal/1/", n: 33, why: "声道 1 盘上件（30 门开入库 + 3 门关多余件）"}
		];
		for (f in familyCounts) {
			Assert.equals(f.n, dirSwfs(f.dir).length, '${f.dir} 盘上 swf 数（${f.why}）');
		}
		Assert.equals(4, dirSwfs("mc/farm/animal/", ~/b_s\.swf$/).length, "限购瓦 a* b_s ×4（#514 入库）");
		Assert.equals(5, dirSwfs("mc/farm/wild/", ~/^wildanimal_\d+\.swf$/).length, "野战 wildanimal 族 ×5（#249 素材先行）");
		Assert.equals(7, dirSwfs("mc/farm/wild/", ~/^weapon\d+\.swf$/).length, "野战 weapon 族 ×7（#249 素材先行）");
		// 门
		parseGates();
		Assert.equals(299, Lambda.count(soundCache), "mc_data 动物总数 299（门数据普查锚）");
		Assert.equals(298, Lambda.count(shopCache), "animaltype.php 在售 298（行首 # 的 1025 下架）");
		Assert.equals(299, Lambda.count(tipCache), "凡动物皆有 <tip> 元素（7 条行内 tip 门不开但元素在）");
		Assert.equals(34, ch1Gated().length, "声道 1 门开（sound=\"1\" ∩ 在售）34 头");
		Assert.equals(7, ch2GateClosed().length, "声道 2 真门关恰 7 条行内 tip");
		Assert.equals(292, Lambda.count(tipCache) - ch2GateClosed().length, "声道 2 真门开 292/299");
		Assert.equals(291, ch2GatedCount(), "声道 2 URL 构造域（真门开 ∩ 在售）291 头");
		// 门关 tip 集（行内写法无缩进无内部 4 连空格）
		Assert.same(["1497", "1498", "1499", "6291", "6292", "6293", "6294"], ch2GateClosed(),
			"声道 2 门关 tip 恰这 7 条（门关件盘上也无文件——门集变了先核 mc_data.php）");
		for (id in ch2GateClosed()) {
			Assert.isFalse(onDisk("module/mc/main/sound/animal/2/s" + id + ".swf"),
				'门关动物 $id 的声道 2 件不得在盘上（在 = 新盘上多余件，须扩豁免账）');
		}
		// 声道 2 盘上件必须全部门开 ∩ 在售（56/56——盘上多余件零容忍，
		// 多了 = mc_data 被改或配置漂移）
		for (rel in dirSwfs("mc/main/sound/animal/2/")) {
			var id:String = rel.substr(rel.lastIndexOf("/") + 2, rel.length - rel.lastIndexOf("/") - 2 - 4);
			Assert.isTrue(ch2GateOpen(id) && shopCache.exists(id),
				'声道 2 盘上件 $rel 必须门开（真门 ∩ 在售）——盘上门关件是多余件，先扩豁免账再谈入库');
		}
		// 声道 1 盘上门关件恰豁免账 3 件
		var ch1Open:Map<String, Bool> = [for (id in ch1Gated()) id => true];
		var ch1ClosedDisk:Array<String> = [];
		for (rel in dirSwfs("mc/main/sound/animal/1/")) {
			var fname:String = rel.substr(rel.lastIndexOf("/") + 1); // s<id>.swf
			var id:String = fname.substr(1, fname.length - 5); // 去 s 前缀与 .swf 后缀
			if (!ch1Open.exists(id)) {
				ch1ClosedDisk.push(id);
			}
		}
		ch1ClosedDisk.sort(Reflect.compare);
		Assert.same(["1002", "1503", "1522"], ch1ClosedDisk,
			"声道 1 盘上门关件恰 3 件（sound=\"0\"）——多了 = 新盘上多余件，先核 mc_data");
		// 声道 1 门开缺件（原版 404 缺口）
		var ch1OpenMissing:Array<String> = [for (id in ch1Gated()) if (!onDisk("module/mc/main/sound/animal/1/s" + id + ".swf")) id];
		ch1OpenMissing.sort(Reflect.compare);
		Assert.same(["1010", "1497", "1498", "1499"], ch1OpenMissing, "声道 1 门开但盘缺恰 4 件（原版 404，不造件）");
		// ?v= 拼接门（查询串拦路域）：带 v 属性动物 248 → 两档各拼 496 个带 query URL
		Assert.equals(248, Lambda.count(vAttrCache), "带 v 属性动物 248（GetCropID.hx:279-283 getAnimalURL 拼 ?v=）");
		// 豁免账登记腐化防线：被引用类（main_swfs/excluded_249/leak_248/
		// gated_dead）必须在提取地址域内；ch1_gate_closed 类是**盘上多余
		// 件**——门关 = URL 永不构造 = 不进地址域是定义使然，对它的防线是
		// 「账面 rel 恰等于 ch1ClosedDisk 集成员」这个更强的钉（上面刚钉
		// 过恰 3 件）。
		var domainSet:Map<String, Bool> = new Map<String, Bool>();
		for (e in domain()) {
			domainSet.set(e.addr.split("?")[0], true);
		}
		var closedDiskSet:Map<String, Bool> = [for (id in ch1ClosedDisk) id => true];
		for (e in EXEMPTIONS) {
			if (e.cls == "ch1_gate_closed") {
				Assert.isTrue(StringTools.startsWith(e.rel, "mc/main/sound/animal/1/s")
					&& closedDiskSet.exists(e.rel.substr("mc/main/sound/animal/1/s".length, e.rel.length - "mc/main/sound/animal/1/s".length - 4)),
					'ch1_gate_closed 豁免件 ${e.rel} 必须恰是声道 1 盘上门关集成员（多登/漏登都改这个钉）');
			} else {
				Assert.isTrue(domainSet.exists("module/" + e.rel),
					'豁免件 ${e.rel} 不在提取地址域内——登记腐化（引用链断或账多余），先修账');
			}
		}
	}

	// 不变式 2（声明 + 同步）：非豁免的每个盘上 swf，libraries.xml 声明 id ==
	// LocalSwfLoader.libraryIdForUrl(运行期 URL)（库名错位 = 取不到库）且
	// path 落 assets/legacy/source/core/<rel>，legacy-assets.txt 有精确行
	//（两文件同 commit 改，CLAUDE.md）；豁免件不得声明不得入清单（在盘
	// 不入库 = 整机不进打包链——翻案先改本账，显式决策）。实现前红面：
	// 217 件（z 178 + 声道 2 27 + 卡牌 8 + 限购瓦 4）。
	public function test_referenced_present_swfs_are_declared_and_synced() {
		var decl = declaredLibraries();
		var manifest = manifestLines();
		var gaps:Array<String> = [];
		var packaged:Map<String, Bool> = new Map<String, Bool>();
		for (e in domain()) {
			var rel:String = e.addr.split("?")[0];
			if (e.dead) {
				continue; // 整目录死路族归不变式 4 的目录缺失钉
			}
			if (exemptRel(rel.substr("module/".length))) {
				if (decl.byPath.exists("assets/legacy/source/core/" + rel)) {
					gaps.push('豁免件 ${rel} 不得声明（豁免 = 不入库，翻案先改豁免账显式裁决）');
				}
				if (manifest.exists("source/core/" + rel)) {
					gaps.push('豁免件 ${rel} 不得在 legacy-assets.txt 有行（同步 = 进打包链，豁免失效）');
				}
				continue;
			}
			if (e.addr.indexOf("?") != -1) {
				continue; // 查询串拦路（不变式 5 单列——底层文件已对账）
			}
			if (!onDisk(e.addr)) {
				continue; // 缺件归不变式 4 红，不重复计数
			}
			var wantId:String = LocalSwfLoader.libraryIdForUrl(RUNTIME_URL_PREFIX + rel);
			var libPath:String = "assets/legacy/" + "source/core/" + rel;
			if (wantId == null) {
				gaps.push('${rel} 映射域外（libraryIdForUrl null）——非 module/ 下 .swf 形态？(${e.prov})');
				continue;
			}
			if (!decl.byId.exists(wantId)) {
				gaps.push('libraries.xml 缺 <library id="${wantId}">：${rel}（${e.prov}）'
					+ '——运行期按该 id 取本地库，未声明 = 库为空（#514 本单修的洞）');
				continue;
			}
			if (decl.byId.get(wantId) != libPath) {
				gaps.push('id=${wantId} 的 path 指错文件：${decl.byId.get(wantId)}，应 ${libPath}');
			}
			if (!manifest.exists("source/core/" + rel)) {
				gaps.push('assets/legacy-assets.txt 缺一行 source/core/${rel}'
					+ '——libraries.xml 指向的文件构建期不拷（运行期库为空）');
			}
			packaged.set(rel, true);
		}
		// 盘上门关多余件（ch1_gate_closed 类）不在地址域、上面的循环够不到
		// ——它们在部署包里真实存在，误入声明/清单就是死件进打包链，单钉。
		for (e in EXEMPTIONS) {
			if (e.cls != "ch1_gate_closed") {
				continue;
			}
			var relNoModule:String = e.rel;
			if (decl.byPath.exists("assets/legacy/source/core/module/" + relNoModule)) {
				gaps.push('盘上门关多余件 ${e.rel} 不得声明（门关 = URL 永不构造，入库是死件）');
			}
			if (manifest.exists("source/core/module/" + relNoModule)) {
				gaps.push('盘上门关多余件 ${e.rel} 不得在 legacy-assets.txt 有行（同步 = 进打包链）');
			}
		}
		Assert.equals(0, gaps.length, report(gaps));
		// 跨工具印证钉：与 tools/pasture_asset_reconcile.py 的【已打包】1206
		// 同源（1204 swf + 2 个 xml <assets> 直引，后者在不变式 5 门里）
		Assert.equals(1204, Lambda.count(packaged),
			"盘上必声明 swf 数（Haxe 镜像独立推导）——与对账工具报告数对不上 = 两份推导之一漂了，先查提取");
	}

	// 不变式 3（豁免精确与登记 hygiene）：13 件逐件理由；每件在盘上（豁免
	// 语义「在盘不入库」的前提——不在了 = 重分类）；理由非空、cls 五态。
	// 翻案（批次入库 main_swfs 件）必须同 commit 重写本账——「零未决」的
	// 可执行形态（PastureMaterialLibrariesTest 同款）。
	public function test_exemptions_are_itemized_with_reasons() {
		Assert.equals(13, EXEMPTIONS.length,
			"豁免登记恰 13 件（2027-01-02 #514 全量对账结论）——扩/缩豁免须附同口径普查实证重写本钉");
		for (e in EXEMPTIONS) {
			Assert.isTrue(FileSystem.exists(MODULE_DIR + e.rel),
				'豁免件 ${e.rel} 必须在部署包内——不在了 = 重分类（missing 类另立，豁免语义塌了）');
			Assert.isTrue(e.reason != null && StringTools.trim(e.reason) != "",
				'豁免件 ${e.rel} 缺理由（每条必须带逐件证据）');
			Assert.isTrue(e.cls == "main_swfs" || e.cls == "excluded_249" || e.cls == "leak_248"
				|| e.cls == "gated_dead" || e.cls == "ch1_gate_closed",
				'豁免件 ${e.rel} 的 cls 非法："${e.cls}"（五态：main_swfs/excluded_249/leak_248/gated_dead/ch1_gate_closed）');
		}
	}

	// 不变式 4（部署缺失精确）：配置引用但盘上没有的 swf 集合 == 钉死集
	//（原版同样 404，移植版不造件——「配置里有、包里没有」新增当场红）；
	// 外网 CDN 单列（magicalBaby 2012 已过期）；整目录死路族按目录缺失钉。
	public function test_deploy_missing_set_is_pinned() {
		var missing:Array<String> = [];
		var external:Array<String> = [];
		for (e in domain()) {
			if (e.dead || e.addr.indexOf("?") != -1) {
				continue; // 整目录死路/查询串归各自门
			}
			if (StringTools.startsWith(e.addr, "http")) {
				external.push(e.addr);
				continue;
			}
			if (!exemptRel(e.addr.substr("module/".length)) && !onDisk(e.addr)) {
				missing.push(e.addr);
			}
		}
		missing.sort(Reflect.compare);
		var expected:Array<String> = [
			"module/levelup/levelUpUI_v_1.swf", // 配置指 module/levelup/，实文件在 module/mc/levelup/（原版路径即 404）
			"module/mc/hpActivityRes.swf",
			"module/mc/kfc_mc.swf",
			"module/mc/main/plan.swf",
			"module/mc/main/sound/animal/1/s1010.swf",
			"module/mc/main/sound/animal/1/s1497.swf",
			"module/mc/main/sound/animal/1/s1498.swf",
			"module/mc/main/sound/animal/1/s1499.swf"
		];
		Assert.same(expected, missing,
			"配置引用但盘缺的 swf 必须与钉死集逐件一致——新缺失当场红（原版同样 404 的也不许无声多出来）");
		external.sort(Reflect.compare);
		Assert.same(["http://appimg.qq.com/mc/module/mc/submodule/magicalBabyUI2_v_1.swf"], external,
			"外网地址恰 magicalBaby CDN 一件（activity 期 2012 已过，非部署包域）");
		// 整目录死路族：目录不存在（成员一个都造不出来）
		Assert.isFalse(FileSystem.exists(MODULE_DIR + "mc/main/animal/"),
			"MainCommand.hx:1277 getCropsMaterial 拼的 module/mc/main/animal/a<cId>.swf 族——部署包无此目录（原版 404）");
		// 声道 2 门开缺位聚合（291 构造域 − 盘上 56 = 235 个原版 404 URL）
		Assert.equals(235, ch2GatedCount() - dirSwfs("mc/main/sound/animal/2/").length,
			"声道 2 门开 291 ∩ 盘上 56：其余 235 个 s<cId> URL 原版同样 404（服务器按在售全表下发，缺件不造）");
	}

	// 不变式 5（查询串拦路 + xml 直引）：
	// (a) upgrade_v_1.swf?v=1（moduleList2 upgrade 指件）与 aswf ?v= 族：
	//     带查询串的运行期 URL 过不了 libraryIdForUrl 的 \.swf$ 判——shim
	//     现行为（LocalSwfLoader.hx:141-168 不剥 query），底层文件已打包，
	//     映射落空落回网络路径。**既有缺口**（随消费批次另立项）；本钉把
	//     现状钉死：若日后 LocalSwfLoader 学会剥 query，本钉红 = 提醒重跑
	//     tools/pasture_asset_reconcile.py 对账（拦路节清空）。
	// (b) wild_v_37.xml / animal_v_145.xml 是数据文件不是 swf 素材——走
	//     <assets> 直引（不拷进 assets/legacy、不进清单），声明必须在。
	public function test_query_string_and_xml_lanes() {
		// (a) 查询串拦路
		Assert.isNull(LocalSwfLoader.libraryIdForUrl(RUNTIME_URL_PREFIX + "module/mc/main/upgrade_v_1.swf?v=1"),
			"upgrade_v_1.swf?v=1 带查询串映射 null（shim 不剥 query 现状钉）——upgrade_v_1 走网络路径");
		Assert.equals("upgrade_v_1", LocalSwfLoader.libraryIdForUrl(RUNTIME_URL_PREFIX + "module/mc/main/upgrade_v_1.swf"),
			"去查询串后 upgrade_v_1 底层已打包（AniScene.hx:90 消费链的素材在库）");
		parseGates();
		Assert.equals(248, Lambda.count(vAttrCache), "aswf ?v= 拦路族：带 v 动物 248 × 两档 = 496 个带查询串 URL");
		var someId:String = "";
		for (id => _ in vAttrCache) {
			someId = id;
			break;
		}
		Assert.isNull(LocalSwfLoader.libraryIdForUrl(RUNTIME_URL_PREFIX + "module/mc/farm/aswf/a" + someId + "_1.swf?v=1"),
			'aswf 带 ?v= 形态映射 null（GetCropID.hx:279-283 拼出的运行期 URL 现状走网络路径）');
		// (b) xml 直引
		declaredLibraries();
		Assert.isTrue(assetsPathsCache.exists("legacy/deploy/QFarmFlash/source/core/module/mc/farm/wild/wild_v_37.xml"),
			"wild_v_37.xml（mc_main.php wild@url）必须 <assets> 直引声明——野场景数据配置");
		Assert.isTrue(assetsPathsCache.exists("legacy/deploy/QFarmFlash/source/core/module/mc/xml/animal_v_145.xml"),
			"animal_v_145.xml（McFlashVars.hx:85 animalConfig_url_qz，#513 启动链）必须 <assets> 直引声明");
	}
}
