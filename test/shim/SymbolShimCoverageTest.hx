package shim;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 反射符号覆盖机器门（issue #289：领奖窗经验/金币图标空白 + 同族补齐）。
 *
 * 【被钉的故障形态】真机完成任务领奖窗（TaskOverWindow）里两个「100」上方
 * 的经验/金币图标空白，根因链（issue #289 已核实，可直接采信）：
 * - MaterialProxy.setContent 对 eType "7" 走 setExp →
 *   setChildObjectByMaterialName("ExpIcon")，对 "6" 走 setGold →
 *   setChildObjectByMaterialName("GoldCardsGame")
 *   （legacy/decompiled/main3_v_221/scripts/common/view/MaterialProxy.as:234-238、
 *   :291-295 = src/common/view/MaterialProxy.hx:200-201、:258-259）；
 * - setChildObjectByMaterialName → Utils.getMaterial →
 *   ResourceManager.getClassInstance → ApplicationDomain.hasDefinition/
 *   getDefinition，openfl 9.5.2 的实现就是 Type.resolveClass(name)
 *   （openfl src/openfl/system/ApplicationDomain.hx:93-112）——只看编译期
 *   类表；
 * - 仓内没有名为 ExpIcon/GoldCardsGame 的 Haxe 符号 shim 类 → resolveClass
 *   恒 null → getMaterial null → setChildObject(null) 在 null 门直接 return
 *   → MaterialProxy 宽 0 → TaskOverWindow 的 50/_loc6_.width 得 Infinity，
 *   图标位置空白。同病：PostWindow.hx:65 的 getClass("PostWindowBG")（系统
 *   公告窗背景必然空白）。
 *
 * 【门的设计】（// issue #289【要做什么】4）扫 src/ 下除 src/mc/、src/wild/
 * 以外的 .hx，抽出传给 getMaterial/getClass/getClassInstance/
 * setChildObjectByMaterialName/setMaterialByName/setChildObject 的字符串
 * 字面量（这六个名字是农场侧 ApplicationDomain 反射链的全部入口，见类头
 * 下方 SCAN_METHODS 注释），断言每个字面量满足其一：
 * (a) 有同名类（src/ 下按点转斜杠的文件路径存在，或有类用 @:native("字面量")
 *     改回注册键——canPickIcon/task1 小写符号名与 Update.bigPanel 点号符号名
 *     都靠 @:native，先例 src/CanPickIcon.hx、src/UpdateBigPanel.hx）且该类的
 *     Haxe 类路径在 dceAnchor 锚里（src/shim/SymbolClass.hx 的 dceAnchor 表 +
 *     src/shim/DceAnchor*.hx 分块——零编译期引用的 @:keep shim 不进产物，
 *     反射照样拿 null，机制见 SymbolClass.hx:65-72 头注）；
 * (b) 在本测试的 WHITELIST 里，每条带理由（拼接前缀误报 / 库未入库 / 编译期
 *     直引可达 / 牧场注册表路径出 scope）。
 *
 * 【为什么文件文本扫描而非反射】dceAnchor 是 #if !eval（SymbolClass.hx:75-77），
 * 且 shim 在 eval 上编译期零引用不进类型表（SeedMaterialLibrariesTest.hx:46-50
 * 同款论证），Type.resolveClass 在 eval 探不到任何符号 shim——只能照
 * StartupModuleLibrariesTest/SeedMaterialLibrariesTest 的文件扫描先例读文件钉。
 * 扫描器是注释/字符串感知的状态机（stripComments）：shim 类头注释里大量
 * 「经 Utils.getMaterial("X") 反射构造」的引述（src/ToolHoe.hx 等全族）与
 * PastureFrameScriptRegistry.hx 行注里的 getMaterial("Animal_"+…) 出处说明，
 * 不剥注释会把它们误当调用点。
 *
 * 【白名单三笔飞机符号的考证】（write-tests 阶段已做，结论即 whitelist 条目，
 * // issue #289【要做什么】3 的「库未入库」分支）：plane_v_0.swf 的
 * SymbolClass 导出表同时含 PlaneAnimation=char#308、PlaneWindow=char#228、
 * LandCropEffect=char#6（php tools/dump_swf.php
 * legacy/deploy/QFarmFlash/source/core/module/ui/plane_v_0.swf 实测）；
 * 该 swf 经 secondList 键 "plane" 按需加载（FarmLandController.as:438
 * requestClass("PlaneWindow",…,getSecondUrl("plane"))，配置出处
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php:289
 * {"id":"plane","src":"module/ui/plane_v_0.swf"}），但 libraries.xml 与
 * assets/legacy-assets.txt 均无 plane 行（grep 零命中，2026-12-21）——按
 * issue 分流「库未入库」：本单不入库、不补 shim，白名单登记。三符号在库
 * 未入库时的 null 分支行为（onPlaneLoaded reloadAllLands 早退 /
 * playLandEffect 静默 return / onPlaneLoaded 整体 return）本就是原版
 * 「类取不到」的等价路径，调用点逐字照译不改。
 *
 * 现状（write-tests 阶段）：ExpIcon/GoldCardsGame/PostWindowBG 三个名字无
 * shim 无锚，主门必红恰在这三笔；implement 补 shim + dceAnchor 后转绿。
 */
class SymbolShimCoverageTest {
	// 农场侧 ApplicationDomain 反射链的入口方法名（// issue #289【要做什么】4
	// 原文列举）。解析终点都是 Type.resolveClass（只看编译期类表）：
	// Utils.getMaterial/getClass → ResourceManager.getClassInstance/getClass
	//（src/common/misc/Utils.hx:47、:157 → src/com/qzone/qfa/managers/
	// ResourceManager.hx:120、:253）→ ApplicationDomain（openfl 即
	// Type.resolveClass）；RSLManager.getMaterial/getClass 同终点
	//（src/com/qzone/corelib/net/RSLManager.hx:41、:57）；
	// MaterialProxy.setChildObjectByMaterialName/setMaterialByName 内部调
	// Utils.getMaterial（MaterialProxy.hx:304、:471）；setChildObject 形参是
	// DisplayObject 不收字符串字面量，留在词表是防未来误用（issue 原文同款）。
	// 不按接收者过滤：MaterialLib 注册表路径（牧场）等命中由白名单带理由吸收，
	// 扫宽拦窄比扫窄漏报安全（门的目的就是「不许再漏」）。
	static final SCAN_METHODS:Array<String> = [
		"getMaterial", "getClass", "getClassInstance",
		"setChildObjectByMaterialName", "setMaterialByName", "setChildObject"
	];

	// 白名单（// issue #289【要做什么】4(b)：每条必须带理由）。机器门只认
	// 「当前过不了规则 (a)」的条目——规则 (a) 转绿的条目是陈旧登记， hygiene
	// 用例报红提示摘除。
	static final WHITELIST:Array<{name:String, reason:String}> = [
		{
			name: "task",
			reason: "拼接前缀误报（// issue #289 点名）：WelcomeTaskWindow.hx:139/:197 的 "
				+ "Utils.getMaterial(\"task\" + id) 是运行时拼名，逐号符号 task1-task11 各有 "
				+ "@:native 小写名 shim（src/Task1.hx…Task11.hx）且全部在 dceAnchor（SymbolClass.hx "
				+ "#21 tasks 片分组），反射名实体有覆盖"
		},
		// changed for #301: 理由从「拼接前缀误报」升级为逐号核实结论——issue 完成
		// 标准 3 要求理由与核实结果一致：29 号 58 件 swf 全部在部署包（走逐号入库
		// +shim+dceAnchor 支不登记 deviations），并修正原理由的失实引述
		//（MaterialProxy.hx:156 是赋值不产生扫描命中，该支反射名是 :157 的 "Dog"+id）
		{
			name: "FDog",
			reason: "拼接前缀误报 + 逐号核实结论（// issue #289 点名，#301 write-tests "
				+ "核实）：扫描唯一命中是 DogRender.hx:62 的 RSLManager.getMaterial(\"FDog\" + "
				+ "this._id) 运行时拼名——前缀本身不是类名、永不进编译表，规则 (a) 对该前缀永不"
				+ "转绿，条目永不陈旧（MaterialProxy.hx:156 的 \"FDog\"+currentId 是赋值不是"
				+ "扫描方法直调，不产生命中；该支真正的反射名是 :157 的 \"Dog\"+id）。"
				+ "逐号核实（nc_data.php:7525-7559 dog_info 29 条，asset 表解出的 58 件 "
				+ "b/s 档 swf 全部在部署包 module/ui/dogs/，dump_swf.php 实测 b 档导出 "
				+ "FDog<num>、s 档导出 Dog<num>——swf 在，走「逐号入库+shim+dceAnchor」支"
				+ "不登记 deviations）：反射名实体 FDog<num>/Dog<num> 的覆盖经 "
				+ "FDogMaterialLibrariesTest 逐号钉死"
		},
		{
			name: "com.qzone.ui",
			reason: "拼接前缀误报：LandTile.hx:82/:84/:86/:88 的 "
				+ "Utils.getMaterial(\"com.qzone.ui\" + _loc6_ + \".FarmlandS\") 等四联按地色 "
				+ "（bitsFlag 拼 .red/.black/\"\"）运行时拼名，六色四态 16 个 Farmland 符号 shim "
				+ "全族在 dceAnchor（SymbolClass.hx 锚表头四行），反射名实体有覆盖"
		},
		{
			name: "module.Main",
			reason: "编译期直引可达，不靠 dceAnchor：FarmLite.hx:20 的 import module.Main "
				+ "把类拉进编译图（该处 PORT-NOTE(keep) 说明，@:keep 保裁剪），onMainLoaded 的 "
				+ "getClassInstance(\"module.Main\") 反射可解与锚无关；锚表语义是「零编译期引用"
				+ "的 shim 专用」，直引类不入表"
		},
		{
			name: "ScrollBarIcon",
			reason: "牧场注册表路径出 scope（// issue #289「牧场侧不在本单范围」）："
				+ "Master2.hx:197 经 MaterialLib.getInstance().getClass 取（LipiUI 滚动条皮肤），"
				+ "不走农场 Utils/RSLManager 反射链；牧场素材族归牧场侧立项"
		},
		{
			name: "ScrollBarSkin",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:198 "
				+ "MaterialLib 注册的 LipiUI 滚动条皮肤"
		},
		{
			name: "ScrollUpSkin",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:199 "
				+ "MaterialLib 注册的 LipiUI 滚动条皮肤"
		},
		{
			name: "ScrollDownSkin",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:200 "
				+ "MaterialLib 注册的 LipiUI 滚动条皮肤"
		},
		{
			name: "StepperBg",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:201 "
				+ "MaterialLib 注册的 LipiUI 步进器皮肤"
		},
		{
			name: "RightButton",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:202 "
				+ "MaterialLib 注册的 LipiUI 步进器皮肤"
		},
		{
			name: "LeftButton",
			reason: "牧场注册表路径出 scope（同 ScrollBarIcon 条）：Master2.hx:203 "
				+ "MaterialLib 注册的 LipiUI 步进器皮肤"
		},
		{
			name: "LandCropEffect",
			reason: "库未入库（// issue #289【要做什么】3 分流，本单不入库）：符号在 "
				+ "plane_v_0.swf 导出表（char#6，php tools/dump_swf.php "
				+ "legacy/deploy/QFarmFlash/source/core/module/ui/plane_v_0.swf 实测），"
				+ "该库经 secondList 键 \"plane\" 按需加载（nc_addon.php:289 "
				+ "{\"id\":\"plane\",\"src\":\"module/ui/plane_v_0.swf\"}），libraries.xml/"
				+ "assets/legacy-assets.txt 均无 plane 行（2026-12-21 grep 零命中）；"
				+ "库未入库时 FarmLandsView.hx:697 的 null 早退支（playLandEffect 静默 "
				+ "return）即原版「类取不到」等价路径，调用点照译不改"
		},
		{
			name: "PlaneAnimation",
			reason: "库未入库（同 LandCropEffect 条）：符号在 plane_v_0.swf 导出表 "
				+ "（char#308，dump_swf.php 实测），plane 库未进 libraries.xml；"
				+ "FarmLandsView.hx:211 的 null 支（reloadAllLands 早退）即原版等价路径"
		},
		{
			name: "PlaneWindow",
			reason: "库未入库（同 LandCropEffect 条）：符号在 plane_v_0.swf 导出表 "
				+ "（char#228，dump_swf.php 实测），plane 库未进 libraries.xml；"
				+ "FarmLandController.hx:307 的 null 支（onPlaneLoaded 整体 return）即原版 "
				+ "「类取不到」等价路径"
		}
	];

	public function new() {}

	// ---- 扫描器：注释/字符串感知的状态机 ----

	// 剥掉行注释/块注释（字符串内容原样保留）。换行保留——行号按剥后文本数
	// 与源文件一致。EReg 做不到「字符串外的注释」这个上下文，只能手写状态机。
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
			// dq / sq：字符串内容原样拷贝（含转义对），只在配对引号处出串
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

	static function lineOf(text:String, pos:Int):Int {
		var line = 1;
		var i = 0;
		while (i < pos && i < text.length) {
			if (text.charAt(i) == "\n") {
				line++;
			}
			i++;
		}
		return line;
	}

	// 从剥过注释的源码里抽「SCAN_METHODS 之一 + ( + 可选空白 + 字符串字面量」
	// 的首参字面量。词法边界天然安全：[A-Za-z_$][A-Za-z0-9_$]* 整词匹配，
	// xgetMaterial( 之类不会误中（group(1) 捕获的是整个标识符）；函数定义
	// `function getMaterial(param1:` 首参不是引号不命中。字面量按原始字节取
	// 不解转义（符号名无转义用例；\\ 序列若出现会带进比对，两侧一致即可）。
	static function scanLiterals(code:String):Array<{lit:String, line:Int}> {
		var hits:Array<{lit:String, line:Int}> = [];
		var re = ~/([A-Za-z_$][A-Za-z0-9_$]*)\(\s*(["'])/g;
		re.map(code, function(r:EReg):String {
			if (SCAN_METHODS.indexOf(r.matched(1)) == -1) {
				return "";
			}
			var pos = r.matchedPos();
			var quote = r.matched(2);
			var i = pos.pos + pos.len;
			var buf = new StringBuf();
			var closed = false;
			while (i < code.length) {
				var c = code.charAt(i);
				if (c == "\\" && i + 1 < code.length) {
					buf.add(c);
					buf.add(code.charAt(i + 1));
					i += 2;
					continue;
				}
				if (c == quote) {
					closed = true;
					break;
				}
				buf.add(c);
				i++;
			}
			if (closed) {
				hits.push({lit: buf.toString(), line: lineOf(code, pos.pos)});
			}
			return "";
		});
		return hits;
	}

	// src/ 下（按 includeMcWild 决定是否含牧场/野外树）全部 .hx 路径，排序
	// 保证失败报告确定（readDirectory 的 fs 序不可依赖，
	// SeedMaterialLibrariesTest.hx:69-70 同款）。
	static function srcFiles(includeMcWild:Bool):Array<String> {
		var out:Array<String> = [];
		walkSrc("src", includeMcWild, out);
		out.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		return out;
	}

	static function walkSrc(dir:String, includeMcWild:Bool, out:Array<String>):Void {
		if (!includeMcWild && (dir == "src/mc" || dir == "src/wild")) {
			return;
		}
		for (entry in FileSystem.readDirectory(dir)) {
			var path = dir + "/" + entry;
			if (FileSystem.isDirectory(path)) {
				walkSrc(path, includeMcWild, out);
			} else if (StringTools.endsWith(entry, ".hx")) {
				out.push(path);
			}
		}
	}

	// 扫描产物：字面量 → 首处 (path, line)（报告定位用；同名字面量多处调用
	// 只需判一次覆盖）。扫 src/ 除 mc/wild 外的全部 .hx（// issue #289 范围）。
	static function scanAllLiterals():Map<String, {path:String, line:Int}> {
		var result = new Map<String, {path:String, line:Int}>();
		for (path in srcFiles(false)) {
			var code = stripComments(File.getContent(path));
			for (hit in scanLiterals(code)) {
				if (!result.exists(hit.lit)) {
					result.set(hit.lit, {path: path, line: hit.line});
				}
			}
		}
		return result;
	}

	// @:native("字面量") → Haxe 类路径（文件路径 src/**/X.hx → 点线类路径；
	// 一类一文件是仓内惯例）。全 src 树扫描（含 mc/wild——解析目标不受扫描
	// 范围限制：wild.com.shell.WildShell 的 @:native("wild.com.Shell.WildShell")
	// 大写包段钉名就靠它，issue #247 撞名裁决）。剥注释后取——注释里的
	// @:native 引述不算。同名字面量首个文件胜出（仓内无撞名用例）。
	static function nativeMap():Map<String, String> {
		var map = new Map<String, String>();
		var re = ~/@:native\(\s*"((?:[^"\\]|\\.)*)"\s*\)/;
		for (path in srcFiles(true)) {
			var rel = path.substr("src/".length, path.length - "src/".length - ".hx".length);
			var classpath = rel.split("/").join(".");
			var code = stripComments(File.getContent(path));
			if (re.match(code)) {
				var literal = re.matched(1);
				if (!map.exists(literal)) {
					map.set(literal, classpath);
				}
			}
		}
		return map;
	}

	// 字面量 → Haxe 类路径。两通道（// issue #289【要做什么】4(a)「文件名或
	// @:native」）：(1) 点转斜杠的文件存在（module.shop.ShopController →
	// src/module/shop/ShopController.hx；Update.bigPanel 这类swf包路径在
	// src/ 下无文件，落到通道 2）；(2) 类的 @:native 改键（canPickIcon →
	// CanPickIcon 先例，src/CanPickIcon.hx 头注）。都没有 → null（无 shim）。
	static function resolveClassPath(lit:String, natives:Map<String, String>):String {
		if (FileSystem.exists("src/" + lit.split(".").join("/") + ".hx")) {
			return lit;
		}
		if (natives.exists(lit)) {
			return natives.get(lit);
		}
		return null;
	}

	// dce 锚的权威文本：src/shim/SymbolClass.hx（dceAnchor 表，:96 起）+
	// src/shim/DceAnchor*.hx 分块（// issue #215：3918 条族锚并进单文件后
	// cpp 巨型 TU 让 NDK clang 段错误，生长档族锚拆块，机制见
	// CropStageLibrariesTest 类头）。剥注释后拼接——锚表分组注释里的类名
	// 引述（如 Status_7 的「部署包无符号」说明）不许误判为锚条目。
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

	// 类路径在锚文本里作为「完整标识符」出现：前后字符都不是标识符字符
	// （字母/数字/_/./$）。边界判定防两向误配——Task1 不许命中 Task10/Task11
	// 内的子串，com.qzone.ui.FarmlandS 不许命中
	// com.qzone.ui.red.FarmlandS（点前还有标识符字符即否定）。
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

	static function whitelistNames():Map<String, Bool> {
		var map = new Map<String, Bool>();
		for (entry in WHITELIST) {
			map.set(entry.name, true);
		}
		return map;
	}

	// 失败清单摘要（SeedMaterialLibrariesTest headOf 先例）：全量列会淹没报告。
	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 扫描器自检（防「扫描器空转、主门恒绿」的假绿）：正反哨兵 + 规模下限。
	// 正哨兵必须命中——本单修复对象三符号（MaterialProxy.hx:259/:201、
	// PostWindow.hx:65，出处见类头）、飞机三符号、前缀拼接 task、限定名
	// module.Main；反哨兵 Animal_ 只出现在 PastureFrameScriptRegistry.hx:56
	// 的行注里（mc 树的 Animal.hx:413 调用点在扫描范围外），剥注释失效就会
	// 把它误收进来。规模下限钉「扫描确有产出」（2026-12-21 全量实测 137 个
	// 不重复字面量；翻译演进会增减，下限取宽松值只防空转）。
	public function test_scan_extracts_literals_from_code_not_comments() {
		var lits:Map<String, {path:String, line:Int}> = null;
		try {
			lits = scanAllLiterals();
		} catch (e:Dynamic) {
			Assert.fail('扫不到 src/（测试须从仓库根目录跑）：${e}');
			return;
		}
		var sentinels = [
			"ExpIcon" => "src/common/view/MaterialProxy.hx:259 setChildObjectByMaterialName（// issue #289 修复对象）",
			"GoldCardsGame" => "src/common/view/MaterialProxy.hx:201 setChildObjectByMaterialName（// issue #289 修复对象）",
			"PostWindowBG" => "src/common/view/window/PostWindow.hx:65 getClass（// issue #289 修复对象）",
			"LandCropEffect" => "src/module/mainScene/farmLand/FarmLandsView.hx:697 getMaterial（// issue #289 普查点名）",
			"PlaneAnimation" => "src/module/mainScene/farmLand/FarmLandsView.hx:211 getMaterial（// issue #289 普查点名）",
			"PlaneWindow" => "src/module/mainScene/farmLand/FarmLandController.hx:307 getMaterial（// issue #289 普查点名）",
			"task" => "src/module/task/welcome/WelcomeTaskWindow.hx:139 getMaterial(\"task\"+id) 前缀（// issue #289 误报样例）",
			"module.Main" => "src/FarmLite.hx:279 getClassInstance（启动链反射点）"
		];
		for (name in sentinels.keys()) {
			Assert.isTrue(lits.exists(name),
				'扫描应命中字面量 ${name}（${sentinels.get(name)}）——未命中即扫描器空转/词表失效，主门假绿');
		}
		Assert.isFalse(lits.exists("Animal_"),
			"Animal_ 只出现在 src/shim/PastureFrameScriptRegistry.hx:56 的行注里"
			+ "（mc 树的调用点在扫描范围外）——命中即剥注释失效， shim 类头注释里的"
			+ "「经 Utils.getMaterial(\"X\") 反射构造」引述会全量误报");
		var count = 0;
		for (_ in lits.keys()) {
			count++;
		}
		Assert.isTrue(count >= 100,
			'扫描应产出 >=100 个不重复字面量（2026-12-21 实测 137；下限只防扫描器空转假绿），实际 ${count}');
	}

	// 主门（// issue #289【要做什么】4）：每个反射字面量要么 (a) 有同名/
	// @:native 同名类且该类在 dceAnchor 锚里，要么 (b) 在白名单里。两笔
	// 失败分流报告：无类（shim 缺席——#289 的故障形态本体）与有类无锚
	//（-dce full 下零引用 shim 被裁剪，表现与没翻译一样，
	// SymbolClass.hx:65-72 头注）。
	// write-tests 阶段必红恰三笔：ExpIcon、GoldCardsGame、PostWindowBG
	//（仓内无 src/ExpIcon.hx 等，无 @:native 同名类）；implement 补 shim
	// + dceAnchor 条目后转绿。
	public function test_every_reflection_literal_has_shim_and_dce_anchor_or_whitelist() {
		var lits:Map<String, {path:String, line:Int}> = null;
		var anchor:String = null;
		try {
			lits = scanAllLiterals();
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到 src/ 或锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var natives = nativeMap();
		var white = whitelistNames();
		var noClass:Array<String> = [];
		var noAnchor:Array<String> = [];
		for (lit in lits.keys()) {
			if (white.exists(lit)) {
				continue;
			}
			var classpath = resolveClassPath(lit, natives);
			if (classpath == null) {
				var loc = lits.get(lit);
				noClass.push('${lit}（${loc.path}:${loc.line}）');
				continue;
			}
			if (!isAnchored(anchor, classpath)) {
				var loc = lits.get(lit);
				noAnchor.push('${lit} → ${classpath}（${loc.path}:${loc.line}）');
			}
		}
		Assert.equals(0, noClass.length,
			'反射字面量无同名 shim 类（ApplicationDomain→Type.resolveClass 只看编译期类表，'
			+ 'shim 缺席即 getMaterial/getClass 恒 null——issue #289 领奖窗经验/金币图标空白'
			+ '与公告窗无背景的故障形态本体）。修复：照 src/CanPickIcon.hx 形状建符号 shim '
			+ '+ 加 dceAnchor 锚；或核实为拼接前缀误报/库未入库后在 WHITELIST 登记并写理由：'
			+ headOf(noClass));
		Assert.equals(0, noAnchor.length,
			'shim 类缺 dceAnchor 锚（-dce full 下零编译期引用的 @:keep 类不进产物，反射照样'
			+ ' null——SymbolClass.hx:65-72 机制）。修复：把类引用加进 src/shim/SymbolClass.hx '
			+ '的 dceAnchor 表或 DceAnchor*.hx 分块：'
			+ headOf(noAnchor));
	}

	// 白名单 hygiene（// issue #289【要做什么】4(b)「每条带理由」+ 防陈旧
	// 登记淤积）：无重复、理由非空、每条当前仍然「过不了规则 (a)」——规则
	// 转绿（库入库补了 shim/锚）或调用点消失的条目是陈旧登记，留着会让后来
	// 者以为该名已有主人裁决。
	public function test_whitelist_entries_have_reasons_and_stay_needed() {
		var lits:Map<String, {path:String, line:Int}> = null;
		var anchor:String = null;
		try {
			lits = scanAllLiterals();
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到 src/ 或锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var natives = nativeMap();
		var seen = new Map<String, Bool>();
		var duplicates:Array<String> = [];
		var noReason:Array<String> = [];
		var stale:Array<String> = [];
		for (entry in WHITELIST) {
			if (seen.exists(entry.name)) {
				duplicates.push(entry.name);
			}
			seen.set(entry.name, true);
			if (entry.reason == null || StringTools.trim(entry.reason) == "") {
				noReason.push(entry.name);
			}
			var classpath = resolveClassPath(entry.name, natives);
			var covered = classpath != null && isAnchored(anchor, classpath);
			if (covered || !lits.exists(entry.name)) {
				stale.push(entry.name);
			}
		}
		Assert.equals(0, duplicates.length, 'WHITELIST 条目重复：' + headOf(duplicates));
		Assert.equals(0, noReason.length,
			'WHITELIST 条目缺理由（// issue #289【要做什么】4(b)：每条必须带理由——'
			+ '拼接前缀误报/库未入库/原版取不到等）：' + headOf(noReason));
		Assert.equals(0, stale.length,
			'WHITELIST 陈旧条目（规则 (a) 已转绿或调用点已消失，登记不再必要——'
			+ '摘除让名单保持「当前真实豁口」语义）：' + headOf(stale));
	}
}
