package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 道具/武器符号反射覆盖一致性门（issue #322【要做什么】5——覆盖门补盲区：
 * 这些名字经 RSLManager.requestClass(变量, …) 取用，不是 getMaterial("字面量")，
 * SymbolShimCoverageTest 的扫描器扫不到）。
 *
 * 【被钉的故障形态】（issue #322 现象节，main d73671d8 核实）：
 * MaterialProxy.setContent 的道具系分支按 GetCropID.idToToolName 查出的
 * 素材名反射取图——setTool 里 `Utils.getMaterial(_loc2_)` 拿不到类就回落
 * `new Sprite()`（legacy/decompiled/main3_v_221/scripts/common/view/
 * MaterialProxy.as:397-404），图标静默空白（背包、商店同病：除普通化肥外
 * 各档化肥/有机肥都不显示）。武器页同链：requestClass(
 * getWeaponName("Small", id), setWeapon, "weapon"+id+".swf")（MaterialProxy.as
 * :137-143）→ setWeapon 里 setMaterialByName("Weapon_Icon_Small_<id>"）
 * （:299-306）→ getMaterial 恒 null（:348 param1=="" 之后无 else 兜底
 * addChild——连 Sprite 回落都没有）。反射终点都是 ApplicationDomain →
 * Type.resolveClass（只看编译期类表），src/ 下没有同名符号 shim 即恒 null。
 *
 * 【枚举权威】道具侧枚举不是抄死的表：从 legacy/decompiled/main3_v_221/
 * scripts/common/GetCropID.as 的 _toolList 字面量（:20-42，21 个 id→
 * 素材名）正则解析——配置/表变更先在这里红（FDogMaterialLibrariesTest
 * 「扫描依据是配置文件本身而非抄死的表」同则）；src/common/GetCropID.hx
 * 的 _toolList 同步一致门防「翻译表漂移」。
 * 武器侧枚举从部署包 source/core/module/mc/farm/wild/ 的 weapon<num>.swf
 * 文件枚举（1-7 件，issue #322 点名 assets/legacy-assets.txt:4746 起七行），
 * 全域数 != 7 即红。
 *
 * 【豁免表（issue #322【要做什么】5「或在带理由的豁免表里」）】
 * _toolList 里 FriendManure/HitDogStick/BetterSpraying/FertilizerMagic 四名
 * （GetCropID.as:24/:25/:26/:28，道具 id 4/5/6/8——农家肥/打狗棒/高效农药/
 * 魔法化肥，均是下架旧道具）在部署包无宿主 swf：write-tests 阶段 php
 * tools/dump_swf.php 全量扫描部署包 6309 件 swf 的 SymbolClass 导出表
 * （2026-12-23 实跑，正对照 FertilizerFast@ui/tools/Fertilizer_v_7.swf char#41
 * 与 Weapon_Icon_Small_1@weapon1.swf char#17 双命中证明扫描有效）四者零
 * 命中；PHP 源/配置树字符串检索（source/core/**）同样零命中。FertilizerMagic
 * 的专用素材键 "tvShowIcon"（MaterialProxy.as:155-157 分流）在部署包
 * secondList 里也不存在——即使门后实现拿到类名也无库可绑。原版跑这份部署
 * 包同样 getMaterial null 走 Sprite 回落，豁免即「部署包无此素材」登记
 * （issue #322【要做什么】4 点名口径），不是造图的许可。
 *
 * 【Tin 两符号】FertilizerFastTin（char#82）/FertilizerVeryFastTin（char#83）
 * 在 Fertilizer_v_7 导出表内但不在 _toolList（issue #322 点名的 18 个补
 * shim 符号之末两件；write-tests 普查全反编译树无消费点——它们 decompiled
 * 类体是空壳 Embed stub，消费形态待考，issue 名单即需求）。与其余 16 个
 * _toolList 名同表补 shim。
 *
 * 【断言面】（PlaneMaterialLibrariesTest/FDogMaterialLibrariesTest 四件套
 * 先例；eval 探不到符号 shim，文件扫描先例照 SymbolShimCoverageTest.hx:42-45
 * 论证）：
 * (a) 每个非豁免道具名 + Tin 两件有 src/<名>.hx shim，ctor 调
 *     SymbolClass.bind(this, "Fertilizer_v_7", "<名>")——库 id 逐字
 *     （LocalSwfLoader.libraryIdForUrl("module/ui/tools/Fertilizer_v_7.swf")
 *     尾段去 .swf；nc_addon.php:271 secondList id="Fertilizer"），符号名 =
 *     导出符号名逐字；每个 Weapon_Icon_Small_<id> 有 shim 绑
 *     ("weapon<id>", "Weapon_Icon_Small_<id>")（库 id = 文件名去 .swf，
 *     libraries.xml:4818-4824 七行已声明）；
 * (b) 每个 shimmed 道具名在 legacy/decompiled/Fertilizer_v_7/symbolclass/
 *     symbols.csv 导出表内（issue #322【要做什么】2「char 号以 symbols.csv
 *     为准」的机读面）；豁免四名负断言不在表内（它们若在表内即可绑，
 *     豁免即陈旧）；
 * (c) 全部 shim 类引用进 dceAnchor（src/shim/SymbolClass.hx 表 + DceAnchor*.hx
 *     分块合并扫描）——-dce full 下零引用 @:keep 类不进产物，漏锚的表现
 *     与没翻译一样；
 * (d) 豁免 hygiene：豁免名无 shim（implement 找到宿主即摘豁免补 shim——
 *     issue #322【要做什么】4「找到就补」），豁免理由非空；
 * (e) 武器库七件的 libraries.xml 声明（id=weapon<N>）与 legacy-assets.txt
 *     行在账（现状即绿的权威链钉——行/声明缺失即入库链断）。
 *
 * write-tests 阶段预期红：18+7 个 shim 全缺、锚表零条目（issue #322 验收
 * 「第 5 项的覆盖测试在补 shim 之前是红的」）；implement 补 shim/锚后转绿。
 */
class ToolMaterialLibrariesTest {
	// _toolList 表块两端锚点（剥注释后源码里的字面形态；legacy AS3 与 Haxe
	// 译法共用同一正则——表块内只含 "id":"Name" 对）
	static final LEGACY_GETCROPID:String = "legacy/decompiled/main3_v_221/scripts/common/GetCropID.as";
	static final SRC_GETCROPID:String = "src/common/GetCropID.hx";

	// 豁免表（issue #322【要做什么】5；每条理由内嵌 write-tests 普查证据）
	static final EXEMPTIONS:Array<{name:String, reason:String}> = [
		{
			name: "FriendManure",
			reason: "部署包无此素材（issue #322【要做什么】4 登记口径）：GetCropID.as:24 道具 id 4 "
				+ "（农家肥，下架旧道具）——write-tests 阶段 dump_swf.php 全量扫部署包 6309 件 swf "
				+ "SymbolClass 导出表零命中（2026-12-23 实跑，正对照 FertilizerFast/Weapon_Icon_Small_1 "
				+ "双命中），source/core PHP/配置树字符串检索零命中；原版跑这份部署包同样 getMaterial null "
				+ "走 MaterialProxy.as:402-404 的 Sprite 空回落"
		},
		{
			name: "HitDogStick",
			reason: "部署包无此素材（同 FriendManure 条普查口径）：GetCropID.as:25 道具 id 5（打狗棒）"
		},
		{
			name: "BetterSpraying",
			reason: "部署包无此素材（同 FriendManure 条普查口径）：GetCropID.as:26 道具 id 6（高效农药）"
		},
		{
			name: "FertilizerMagic",
			reason: "部署包无此素材（同 FriendManure 条普查口径 + 专用素材键佐证）：GetCropID.as:28 "
				+ "道具 id 8（魔法化肥）——MaterialProxy.as:155-157 为它单独走 getSecondUrl(\"tvShowIcon\") "
				+ "分支，而部署包 secondList（nc_addon.php 全文检索，2026-12-23）无 tvShowIcon 条目，"
				+ "库 URL 本就拼不出；符号实体与宿主 swf 双缺"
		}
	];

	// _toolList 之外、issue #322 点名同批补 shim 的两个 Tin 符号（
	// Fertilizer_v_7 导出表内在册——char 号以 symbols.csv 为准（issue 原文），
	// 消费形态 write-tests 普查无结论，issue 名单即需求）
	static final TIN_SYMBOLS:Array<String> = ["FertilizerFastTin", "FertilizerVeryFastTin"];

	public function new() {}

	// ---- _toolList 枚举（从 legacy/src 两侧表块解析，不抄死） ----

	// 剥行注释/块注释（字符串内容原样保留）——锚表分组注释的类名引述不算
	// 条目（PlaneMaterialLibrariesTest 同款镜像，SymbolShimCoverageTest 原版
	// 私有不可复用）
	static function stripComments(text:String):String {
		var out = new StringBuf();
		var i = 0;
		var n = text.length;
		var state = "code"; // code | line | block | dq | sq
		while (i < n) {
			var c = text.charAt(i);
			if (state == "code") {
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "line";
					i += 2;
					continue;
				}
				if (c == "/" && i + 1 < n && text.charAt(i + 1) == "*") {
					state = "block";
					i += 2;
					continue;
				}
				if (c == "\"") {
					state = "dq";
					out.add(c);
					i++;
					continue;
				}
				if (c == "'") {
					state = "sq";
					out.add(c);
					i++;
					continue;
				}
				out.add(c);
				i++;
				continue;
			}
			if (state == "line") {
				if (c == "\n") {
					state = "code";
					out.add(c);
				}
				i++;
				continue;
			}
			if (state == "block") {
				if (c == "*" && i + 1 < n && text.charAt(i + 1) == "/") {
					state = "code";
					i += 2;
					continue;
				}
				if (c == "\n") {
					out.add(c);
				}
				i++;
				continue;
			}
			if (c == "\\" && i + 1 < n) {
				out.add(c);
				out.add(text.charAt(i + 1));
				i += 2;
				continue;
			}
			out.add(c);
			if (state == "dq" && c == "\"") {
				state = "code";
			} else if (state == "sq" && c == "'") {
				state = "code";
			}
			i++;
		}
		return out.toString();
	}

	// 从源码里切出 _toolList 表块并解析 "id":"Name" 对。legacy AS3 形态
	//（"1":"Fertilizer",）与 Haxe 形态（"1": "Fertilizer",）共用同一正则；
	// 表块结束于 `};`。解析不出抛错，由用例 catch 转失败断言。
	static function parseToolList(path:String):Map<String, String> {
		var code = stripComments(File.getContent(path));
		var start = code.indexOf("_toolList");
		if (start == -1) {
			throw '${path} 无 _toolList 标识符';
		}
		var open = code.indexOf("{", start);
		var close = code.indexOf("};", open);
		if (open == -1 || close == -1) {
			throw '${path} 的 _toolList 表块边界（{/};）缺失';
		}
		var body = code.substring(open, close);
		var map = new Map<String, String>();
		var re = ~/["'](\d+)["']\s*:\s*["']([A-Za-z0-9_]+)["']/g;
		re.map(body, function(r:EReg):String {
			map.set(r.matched(1), r.matched(2));
			return "";
		});
		if (keyCount(map) == 0) {
			throw '${path} 的 _toolList 表块解析出 0 条——正则与表形态脱节';
		}
		return map;
	}

	static function keyCount(map:Map<String, String>):Int {
		var n = 0;
		for (_ in map.keys()) {
			n++;
		}
		return n;
	}

	static function sortedKeys(map:Map<String, String>):Array<String> {
		var out:Array<String> = [];
		for (k in map.keys()) {
			out.push(k);
		}
		out.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		return out;
	}

	static function exemptionNames():Map<String, Bool> {
		var map = new Map<String, Bool>();
		for (e in EXEMPTIONS) {
			map.set(e.name, true);
		}
		return map;
	}

	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 武器 swf 枚举：部署包 source/core/module/mc/farm/wild/ 的 weapon<num>.swf
	//（返回按 num 升序的 id 表）
	static function enumerateWeaponIds():Array<Int> {
		var dir = "legacy/deploy/QFarmFlash/source/core/module/mc/farm/wild";
		var re = ~/^weapon([1-9]\d*)\.swf$/;
		var ids:Array<Int> = [];
		for (entry in FileSystem.readDirectory(dir)) {
			if (re.match(entry)) {
				ids.push(Std.parseInt(re.matched(1)));
			}
		}
		ids.sort(function(a, b) return a - b);
		return ids;
	}

	// Fertilizer_v_7 导出表（issue #322【要做什么】2 点名权威）：
	// legacy/decompiled/Fertilizer_v_7/symbolclass/symbols.csv 行形态
	// `char号;"符号名"`（117;"DoubleCardItem"）
	static function fertilizerExports():Map<String, Int> {
		var csv = File.getContent("legacy/decompiled/Fertilizer_v_7/symbolclass/symbols.csv");
		var map = new Map<String, Int>();
		var re = ~/^(\d+);"([^"]+)"\s*$/gm;
		re.map(csv, function(r:EReg):String {
			map.set(r.matched(2), Std.parseInt(r.matched(1)));
			return "";
		});
		return map;
	}

	// ---- dce 锚扫描的镜像工具（SymbolShimCoverageTest 私有不可复用，照
	// PlaneMaterialLibrariesTest 逐字镜像） ----

	static function anchorSource():String {
		var buf = new StringBuf();
		buf.add(stripComments(File.getContent("src/shim/SymbolClass.hx")));
		buf.add("\n");
		var chunks:Array<String> = [];
		for (entry in FileSystem.readDirectory("src/shim")) {
			if (StringTools.startsWith(entry, "DceAnchor") && StringTools.endsWith(entry, ".hx")) {
				chunks.push(entry);
			}
		}
		chunks.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		for (entry in chunks) {
			buf.add(stripComments(File.getContent("src/shim/" + entry)));
			buf.add("\n");
		}
		return buf.toString();
	}

	static function isIdentChar(c:String):Bool {
		if (c == "") {
			return false;
		}
		var code = c.charCodeAt(0);
		return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || c == "_" || c == "." || c == "$";
	}

	static function isAnchored(anchorCode:String, classpath:String):Bool {
		var idx = anchorCode.indexOf(classpath);
		while (idx != -1) {
			var before = idx > 0 ? anchorCode.charAt(idx - 1) : " ";
			var afterIdx = idx + classpath.length;
			var after = afterIdx < anchorCode.length ? anchorCode.charAt(afterIdx) : " ";
			if (!isIdentChar(before) && !isIdentChar(after)) {
				return true;
			}
			idx = anchorCode.indexOf(classpath, idx + 1);
		}
		return false;
	}

	// shim 存在性 + bind 字面断言（剥注释后查——ctor 里的真实调用才算，
	// 类头注释的引述不算）。返回 null = 通过，否则失败原因
	static function shimVerdict(name:String, libraryId:String):String {
		var shim = 'src/${name}.hx';
		if (!FileSystem.exists(shim)) {
			return "no-class";
		}
		var want = 'SymbolClass.bind(this, "${libraryId}", "${name}")';
		if (stripComments(File.getContent(shim)).indexOf(want) == -1) {
			return 'bad-bind（须含 ${want}）';
		}
		return null;
	}

	// ---- 一致性门 ----

	// 枚举一致门：src/common/GetCropID.hx 的 _toolList 与 legacy 表逐键一致
	//（翻译表漂移即红——覆盖枚举的权威是 legacy 原文，GetCropID.as:20-42）
	public function test_tool_list_matches_legacy_table() {
		var legacy:Map<String, String>;
		var src:Map<String, String>;
		try {
			legacy = parseToolList(LEGACY_GETCROPID);
			src = parseToolList(SRC_GETCROPID);
		} catch (e:Dynamic) {
			Assert.fail('${e}');
			return;
		}
		// GetCropID.as:21-41 实表 21 个 id（1-8/30-34/9001/9002/9101-9106）
		Assert.equals(21, keyCount(legacy),
			"legacy _toolList 应为 21 条（GetCropID.as:21-41 实表）——条数变了"
			+ "说明部署包/反编译基线变更，豁免表与 Tin 名单须重核");
		var mismatch:Array<String> = [];
		for (id in sortedKeys(legacy)) {
			if (!src.exists(id)) {
				mismatch.push('id ${id}（${legacy.get(id)}）src 表缺');
			} else if (src.get(id) != legacy.get(id)) {
				mismatch.push('id ${id}：legacy=${legacy.get(id)} src=${src.get(id)}');
			}
		}
		for (id in sortedKeys(src)) {
			if (!legacy.exists(id)) {
				mismatch.push('id ${id}（${src.get(id)}）legacy 表无——src 表多出');
			}
		}
		Assert.equals(0, mismatch.length,
			"src/common/GetCropID.hx 的 _toolList 与 legacy/decompiled GetCropID.as:20-42"
			+ " 逐键不一致（翻译表漂移——覆盖枚举与运行时查表分两路的形态即盲区重现）："
			+ headOf(mismatch));
	}

	// 主门（issue #322【要做什么】5）：_toolList 21 个素材名每个要么有 shim
	//（存在 + bind 逐字 + 在 symbols.csv 导出表）要么在豁免表；Tin 两名必须
	// 有 shim（无豁免）。write-tests 阶段对现状全红——除 Fertilizer 外 17 个
	// _toolList 名与 Tin 两名在 src/ 无同名类
	public function test_tool_symbols_have_shim_or_exemption() {
		var legacy:Map<String, String>;
		var exports:Map<String, Int>;
		try {
			legacy = parseToolList(LEGACY_GETCROPID);
			exports = fertilizerExports();
		} catch (e:Dynamic) {
			Assert.fail('${e}');
			return;
		}
		var exempt = exemptionNames();
		var noClass:Array<String> = [];
		var badBind:Array<String> = [];
		var notExported:Array<String> = [];
		// 逐 id 判定（排序保证报告确定）
		var rows:Array<{name:String, id:String}> = [];
		for (id in sortedKeys(legacy)) {
			rows.push({name: legacy.get(id), id: id});
		}
		for (name in TIN_SYMBOLS) {
			rows.push({name: name, id: "(tin)"});
		}
		for (row in rows) {
			if (exempt.exists(row.name)) {
				continue;
			}
			var verdict = shimVerdict(row.name, "Fertilizer_v_7");
			if (verdict == "no-class") {
				noClass.push('${row.name}（道具 id ${row.id}）');
				continue;
			}
			if (verdict != null) {
				badBind.push('${row.name}（道具 id ${row.id}）${verdict}');
				continue;
			}
			if (!exports.exists(row.name)) {
				notExported.push(row.name);
			}
		}
		Assert.equals(0, noClass.length,
			"_toolList/Tin 道具符号缺同名 shim 类（MaterialProxy.setTool 的 "
			+ "Utils.getMaterial 恒 null → `new Sprite()` 空回落——背包/商店化肥图标空白的"
			+ "故障形态本体，issue #322 现象；照 src/Fertilizer.hx 形状建符号 shim）："
			+ headOf(noClass));
		Assert.equals(0, badBind.length,
			"shim 的 SymbolClass.bind 与链路推导不符（库 id = Fertilizer_v_7 逐字、符号名 = "
			+ "_toolList 值逐字——绑错素材挂不回实例）：" + headOf(badBind));
		Assert.equals(0, notExported.length,
			"shim 已建但符号不在 legacy/decompiled/Fertilizer_v_7/symbolclass/symbols.csv "
			+ "导出表内（issue #322【要做什么】2 点名 char 号权威——导出表无此名即宿主"
			+ "判断错误，应改豁免登记）：" + headOf(notExported));
	}

	// 豁免 hygiene（issue #322【要做什么】4/5）：豁免名无 shim（找到宿主即
	// 摘豁免补 shim）、理由非空、不在 Fertilizer_v_7 导出表内（在表内即可绑，
	// 豁免陈旧）
	public function test_exemptions_stay_needed() {
		var exports:Map<String, Int>;
		try {
			exports = fertilizerExports();
		} catch (e:Dynamic) {
			Assert.fail('${e}');
			return;
		}
		var stale:Array<String> = [];
		var noReason:Array<String> = [];
		for (e in EXEMPTIONS) {
			if (FileSystem.exists('src/${e.name}.hx')) {
				stale.push('${e.name}（shim 已建——implement 找到宿主后应摘除本豁免）');
			}
			if (exports.exists(e.name)) {
				stale.push('${e.name}（在 Fertilizer_v_7 导出表内 char#${exports.get(e.name)}——可绑，豁免陈旧）');
			}
			if (e.reason == null || StringTools.trim(e.reason) == "") {
				noReason.push(e.name);
			}
		}
		Assert.equals(0, noReason.length, "豁免条目缺理由（每条必须带理由）：" + headOf(noReason));
		Assert.equals(0, stale.length, "豁免条目陈旧：" + headOf(stale));
		// 豁免名单与 write-tests 普查结论一致：恰四名（GetCropID.as:24-28 的
		// id 4/5/6/8），多登即未普查先豁免
		Assert.equals(4, EXEMPTIONS.length,
			"豁免表恰四名（id 4/5/6/8 下架旧道具，2026-12-23 全量导出表扫描零命中）"
			+ "——新增豁免须附同口径普查证据");
	}

	// 武器门（issue #322【要做什么】3/5）：部署包 weapon<num>.swf 枚举恰 1-7
	// 七件（toolstype.php:38-44 type=10 七行与 GetCropID.as:61-67
	// _weaponNameMap 互证的全域），每个 Weapon_Icon_Small_<id> 有 shim 绑
	// ("weapon<id>", 同名)——导出表经 php tools/dump_swf.php 实测：
	// weapon1.swf char#17 / weapon2 char#18 / weapon3 char#19 /
	// weapon4-7 char#12（各库同导 Cursor_Weapon_<id>，不在本单范围）
	public function test_weapon_icons_have_shim_with_bind() {
		var ids:Array<Int>;
		try {
			ids = enumerateWeaponIds();
		} catch (e:Dynamic) {
			Assert.fail('读不到武器 swf 目录（测试须从仓库根目录跑）：${e}');
			return;
		}
		Assert.equals(7, ids.length,
			"部署包 wild/ 下 weapon<num>.swf 应为 7 件（assets/legacy-assets.txt:4746-4752"
			+ " 七行同源全域）——全域变更须重核 shim 表");
		var noClass:Array<String> = [];
		var badBind:Array<String> = [];
		for (id in ids) {
			var name = 'Weapon_Icon_Small_${id}';
			var verdict = shimVerdict(name, 'weapon${id}');
			if (verdict == "no-class") {
				noClass.push(name);
			} else if (verdict != null) {
				badBind.push('${name}${verdict}');
			}
		}
		Assert.equals(0, noClass.length,
			"武器图标符号缺同名 shim 类（MaterialProxy.setWeapon → setMaterialByName 的 "
			+ "getMaterial 恒 null 且无 Sprite 回落——武器页图标空白，issue #322 现象；"
			+ "库在 libraries.xml:4818-4824 已声明，缺的只是编译期类）：" + headOf(noClass));
		Assert.equals(0, badBind.length,
			"shim 的 SymbolClass.bind 与链路推导不符（库 id = 文件名 weapon<N> 逐字、符号名 = "
			+ "Weapon_Icon_Small_<id> 逐字）：" + headOf(badBind));
	}

	// dce 锚门：全部 shimmed 名（_toolList 非豁免 17 名 + Tin 2 名 + 武器 7 名）
	// 的类引用进 dceAnchor 合并文本——-dce full 下零引用 @:keep shim 被裁剪，
	// 漏锚表现与没翻译一样（SymbolClass.hx:65-72 机制）
	public function test_every_shimmed_symbol_is_in_dce_anchor() {
		var legacy:Map<String, String>;
		var anchor:String;
		var ids:Array<Int>;
		try {
			legacy = parseToolList(LEGACY_GETCROPID);
			anchor = anchorSource();
			ids = enumerateWeaponIds();
		} catch (e:Dynamic) {
			Assert.fail('${e}');
			return;
		}
		var exempt = exemptionNames();
		var names:Array<String> = [];
		for (id in sortedKeys(legacy)) {
			if (!exempt.exists(legacy.get(id))) {
				names.push(legacy.get(id));
			}
		}
		for (name in TIN_SYMBOLS) {
			names.push(name);
		}
		for (id in ids) {
			names.push('Weapon_Icon_Small_${id}');
		}
		var noAnchor:Array<String> = [];
		for (name in names) {
			if (!isAnchored(anchor, name)) {
				noAnchor.push(name);
			}
		}
		Assert.equals(0, noAnchor.length,
			"道具/武器 shim 类缺 dceAnchor 锚（-dce full 下零编译期引用的 @:keep 类不进产物，"
			+ "反射照样 null——issue #322 登记要求「登记进 SymbolClass 的 dceAnchor」；加进 "
			+ "src/shim/SymbolClass.hx 的 dceAnchor 表或 DceAnchor*.hx 分块）：" + headOf(noAnchor));
	}

	// 入库链钉（现状即绿——权威链回归护网）：weapon1-7 在 libraries.xml 声明
	// （id=weapon<N>、path 指 assets/legacy/ 落点）且是 assets/legacy-assets.txt
	// 的行；Fertilizer_v_7 同则（libraries.xml:220 / legacy-assets.txt:161）
	public function test_host_libraries_are_declared_and_synced() {
		var declared = new Map<String, String>();
		try {
			var project = Xml.parse(File.getContent("libraries.xml")).firstElement();
			for (library in project.elementsNamed("library")) {
				declared.set(library.get("id"), library.get("path"));
			}
		} catch (e:Dynamic) {
			Assert.fail('读不到 libraries.xml（测试须从仓库根目录跑）：${e}');
			return;
		}
		var lineSet = new Map<String, Bool>();
		for (raw in File.getContent("assets/legacy-assets.txt").split("\n")) {
			var line = StringTools.trim(raw);
			if (line != "") {
				lineSet.set(line, true);
			}
		}
		var missing:Array<String> = [];
		var hosts:Array<{id:String, rel:String}> = [
			{id: "Fertilizer_v_7", rel: "source/core/module/ui/tools/Fertilizer_v_7.swf"}
		];
		for (id in 1...8) {
			hosts.push({id: 'weapon${id}', rel: 'source/core/module/mc/farm/wild/weapon${id}.swf'});
		}
		for (host in hosts) {
			if (!declared.exists(host.id)) {
				missing.push('libraries.xml 缺 <library id="${host.id}">');
			} else if (declared.get(host.id) != 'assets/legacy/${host.rel}') {
				missing.push('${host.id} 的 library path=${declared.get(host.id)} 应为 assets/legacy/${host.rel}');
			}
			if (!lineSet.exists(host.rel)) {
				missing.push('assets/legacy-assets.txt 缺行 ${host.rel}');
			}
		}
		Assert.equals(0, missing.length,
			"宿主库入库链断（库未声明/未同步时 SymbolClass.bind 按需拉起同名库取不到素材——"
			+ "shim 建了也空白）：" + headOf(missing));
	}
}
