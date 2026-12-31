package;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 看门狗矢量符号 shim 全族一致性门（issue #301：FDog<id> 狗动画符号族零 shim
 * ——DogRender:62/MaterialProxy:156 运行时拼名反射 null 静默不显示）。
 *
 * 【被钉的故障形态】NPC 位看门狗矢量动画静默消失（不崩、不留痕）：
 * - DogRender.as:62 = src/module/mainScene/npc/widgets/DogRender.hx:62
 *   `RSLManager.getMaterial("FDog" + this._id)` 运行时拼名反射，解析终点
 *   ApplicationDomain.hasDefinition = Type.resolveClass（只看编译期类表，
 *   openfl 9.5.2 ApplicationDomain.hx:93-112）——仓内无任何 FDog 开头 shim
 *   类 → resolveClass 恒 null → :63-64 isOfType 门落 null → vectorCartoon
 *   恒 null → :64-68 挂树门跳过：狗消失；
 * - MaterialProxy.as:157 同款店铺狗预览路径 = src/common/view/MaterialProxy.hx
 *   :154-159：ITEM_TYPE_DOG 支反射名是 "Dog"+id（:157 `_loc10_`），URL 键
 *   "FDog"+id（:156）——狗素材族是**双符号族**：场景矢量档 FDog<num> 与
 *   小店立绘档 Dog<num>（SymbolClass 导出实测见下），两条消费链分别缺其一
 *   即各自静默空白。
 *
 * 【逐号核实结论（write-tests 阶段证据链，issue #301【未知面】全绿）】
 * 1. 狗 id 全集 = legacy/deploy/QFarmFlash/source/core/source/xml/mod/
 *    nc_data.php:7525-7559 的 dog_info CDATA 29 条（FDog1-7、FDog10、
 *    FDog12-18（缺 8/9/11/19/21）、FDog20、FDog22、FDog23、FDog90-100）；
 *    客户端按 "FDog<id>" 键查条目取 asset_id.b（场景矢量）/asset_id.s
 *    （小店立绘）（GetCropID.as:666-701 idToDogUrl =
 *    src/common/GetCropID.hx:488-518）；
 * 2. 每号的 b/s 资产 id 经同文件 <asset id src="$url/..."/> 表解出 swf 路径
 *    （如 id=5392 → module/ui/dogs/FDog1_v_1.swf，nc_data.php:5900），
 *    **29×2 = 58 件全部在部署包内**（2026-12-22 write-tests 逐一核验
 *    source/core/module/ui/dogs/ 落盘——$url 前缀映射 web 根 source/core/
 *    由落盘核验成立，与 legacy-assets.txt 既有行形态一致）；
 * 3. 导出符号经 php tools/dump_swf.php 逐件实测：b 档导出 FDog<num>
 *    （FDog18/FDog20 的 swf 文件名是 FDog18_v_1.swf/Dog20_v_1.swf——导出
 *    名与反射键一致，文件名不且不必一致）；s 档导出 Dog<num>（FDog18 的
 *    s 档文件名 Dog18b_v_1.swf、FDog20 的 s 档 Dog20b_v_1.swf 同理）。
 *    全部 58 件 swf 的 DoABC 均为 Flash IDE 自动 stub——swf_code_audit.py
 *    2026-12-22 全量对账零命中（stub 家族自动豁免：常量池无交互 API 引用、
 *    无 DefineEditText），按纯素材入库不触发 BLOCKED。
 *    装饰狗 id 跨位（DogRender.as:24-27 param1 > Consts.DECOR_DOG_BASE_ID
 *    80000 减基值，Consts.hx:347）不改变素材序号全集——减去基值后落回同一
 *    序号域，无需另列 id。
 * 分流结论（issue #301【要做什么】第一支）：swf 在部署包内 → 逐号入库 +
 * 逐号 shim + dceAnchor，不登记 deviations（登记型只收「造不出素材」的
 * 情况）。
 *
 * 【断言面】（照 SeedMaterialLibrariesTest 先例，逐号四件套 + 家族形状）：
 * (a) 反射名 FDog<num>/Dog<num> 各有 src/ 同名 shim 类，ctor 调
 *     SymbolClass.bind(this, "<库 id>", "<导出符号名>")——库 id 是 swf
 *     文件名去 .swf（libraries.xml 头注「id 用 swf 文件名去 .swf 后的原名」），
 *     第三参导出符号名按 dump_swf.php 实测恒等于反射键，故逐字钉；
 * (b) 库在 libraries.xml 声明，path 指 assets/legacy/ 下同步落点，不带
 *     preload（原版按需网络加载——FDog100_v_1 的 V1 探路 preload="true"
 *     存量行按本门去 preload 归一，实现阶段改同一行即可）；
 * (c) swf 是 assets/legacy-assets.txt 的一行（完整相对路径）；
 * (d) shim 类引用进 dceAnchor（src/shim/SymbolClass.hx 表 + DceAnchor*.hx
 *     分块合并扫描，边界感知防 FDog1 命中 FDog10/FDog100 子串——
 *     SymbolShimCoverageTest.isAnchored 同款判式）。
 * 扫描依据是配置文件本身而非抄死的表：nc_data.php 变更（狗增减/换 URL）
 * 即家族定义变更，本门同步转红提示对账。
 *
 * 现状（write-tests 阶段）：58 件 swf 无一入库（legacy-assets.txt 仅
 * FDog100_v_1.swf 一行 preload 探路残留）、src/ 无任何 FDog/Dog shim、
 * 锚表零条目——(a)-(d) 对缺位全红；implement 全族生成入库后转绿。
 */
class FDogMaterialLibrariesTest {
	// 权威清单所在：客户端配置（dog_info + asset 表同文件）
	static final NC_DATA:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";
	// asset 表的 $url 前缀映射的部署包内目录（落盘核验成立，见类头）
	static final ASSET_PREFIX:String = "source/core/";
	// 部署包内狗素材目录（落盘核验用）
	static final DEPLOY_ROOT:String = "legacy/deploy/QFarmFlash/";
	// dog_info 条目数（2026-12-22 核实，nc_data.php:7525-7559）
	static final FAMILY_SIZE:Int = 29;

	public function new() {}

	// 从 nc_data.php 推全家族：每号 {num, bLib/bSym/bAsset, sLib/sSym/sAsset}。
	// num 是 "FDog<num>" 的数字段；b/s 两档各自的库 id（swf 文件名去 .swf）、
	// 导出符号名（= 反射键，dump_swf.php 实测）、legacy-assets.txt 行形态的
	// 部署包相对路径。配置读不到/解不出即抛错，由各用例 catch 转失败断言。
	static function enumerateDogFamily():Array<Dynamic> {
		var text = File.getContent(NC_DATA);
		// asset 表：<asset id="5392" src="$url/module/ui/dogs/FDog1_v_1.swf"/>
		var assets = new Map<String, String>();
		var reAsset = ~/<asset id="(\d+)" src="([^"]+)"\/>/g;
		reAsset.map(text, function(r:EReg):String {
			assets.set(r.matched(1), r.matched(2));
			return "";
		});
		// dog_info CDATA：{"dog_info": [ {"asset_id": {"b": "5392", "s": "5393"}, "id": "FDog1"}, …]}
		var reDog = ~/<dog_info[^>]*>\s*<!\[CDATA\[([\s\S]*?)\]\]>/;
		if (!reDog.match(text)) {
			throw "dog_info CDATA 段不存在";
		}
		var parsed:Dynamic = haxe.Json.parse(reDog.matched(1));
		var info:Array<Dynamic> = Reflect.field(parsed, "dog_info");
		if (info == null) {
			throw "dog_info 键缺失";
		}
		var rows:Array<Dynamic> = [];
		for (entry in info) {
			var id:String = Reflect.field(entry, "id");
			var num:String = id.substr("FDog".length);
			var assetId:Dynamic = Reflect.field(entry, "asset_id");
			var row:Dynamic = {num: num, fdog: "FDog" + num, dog: "Dog" + num};
			for (key in ["b", "s"]) {
				var aid:String = Std.string(Reflect.field(assetId, key));
				var src:String = assets.get(aid);
				if (src == null) {
					throw 'dog ${id} 的 asset_id.${key}=${aid} 在 asset 表查无条目';
				}
				if (StringTools.startsWith(src, "$" + "url/")) {
					src = src.substr(("$" + "url/").length);
				}
				var deployRel = ASSET_PREFIX + src;
				var file = deployRel.substr(deployRel.lastIndexOf("/") + 1);
				var lib = file.substr(0, file.length - ".swf".length);
				Reflect.setField(row, key + "Lib", lib);
				Reflect.setField(row, key + "Asset", deployRel);
			}
			rows.push(row);
		}
		rows.sort(function(a, b) {
			var an = Std.parseInt(a.num);
			var bn = Std.parseInt(b.num);
			return an - bn;
		});
		return rows;
	}

	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// 家族形状（不变式 0）：dog_info 恰 29 条且每条 b/s 双档都能在 asset 表
	// 解出 swf 路径、落盘存在（2026-12-22 已逐件核验）。配置变更先在本条
	// 红——新增的狗/换档的 URL 必须同步进 shim/声明/清单/锚四件套对账。
	public function test_dog_info_enumerates_29_dogs_with_existing_b_and_s_swfs() {
		var rows:Array<Dynamic> = null;
		try {
			rows = enumerateDogFamily();
		} catch (e:Dynamic) {
			Assert.fail('dog_info/asset 表解析失败（${NC_DATA}）：${e}');
			return;
		}
		// nc_data.php:7525-7559 共 29 条（write-tests 核实）
		Assert.equals(FAMILY_SIZE, rows.length,
			'dog_info 应共 ${FAMILY_SIZE} 条（nc_data.php:7525-7559 核实），实际 ${rows.length} 条');
		var missing:Array<String> = [];
		for (row in rows) {
			for (key in ["b", "s"]) {
				var rel:String = Reflect.field(row, key + "Asset");
				if (!FileSystem.exists(DEPLOY_ROOT + rel)) {
					missing.push('${row.fdog}.${key} → ${rel}');
				}
			}
		}
		Assert.equals(0, missing.length,
			'dog swf 不在部署包内（issue #301 的分流前提——58 件 2026-12-22 核验全部在，'
			+ '缺件须改走「不造素材」登记支）：' + headOf(missing));
	}

	// (a)：每号两档反射名（FDog<num> 场景矢量 / Dog<num> 小店立绘）各有 src/
	// 同名 shim 类，ctor 绑「库 id（=swf 文件名去 .swf）+ 导出符号名（=反射键，
	// dump_swf.php 逐件实测）」。shim 缺席 = Type.resolveClass 恒 null =
	// 狗静默消失（类头故障形态）；库 id/符号名绑错 = 素材挂不回实例同样空白。
	public function test_every_dog_has_fdog_and_dog_shim_classes_with_bind() {
		var rows:Array<Dynamic> = null;
		try {
			rows = enumerateDogFamily();
		} catch (e:Dynamic) {
			Assert.fail('dog_info/asset 表解析失败（${NC_DATA}）：${e}');
			return;
		}
		var noClass:Array<String> = [];
		var badBind:Array<String> = [];
		for (row in rows) {
			// (反射名, 库 id) 两档：b 档库导出 FDog<num>、s 档库导出 Dog<num>
			var pairs:Array<Dynamic> = [
				{sym: row.fdog, lib: Reflect.field(row, "bLib")},
				{sym: row.dog, lib: Reflect.field(row, "sLib")}
			];
			for (pair in pairs) {
				var shim = 'src/${pair.sym}.hx';
				if (!FileSystem.exists(shim)) {
					noClass.push(pair.sym);
					continue;
				}
				var content = File.getContent(shim);
				var want = 'SymbolClass.bind(this, "${pair.lib}", "${pair.sym}")';
				if (content.indexOf(want) == -1) {
					badBind.push('${pair.sym}（须含 ${want}）');
				}
			}
		}
		Assert.equals(0, noClass.length,
			'src/ 缺狗符号 shim 类（Type.resolveClass 只看编译期类表，shim 缺席即 '
			+ 'DogRender.hx:62/MaterialProxy.hx:156-159 反射恒 null——看门狗/店铺预览'
			+ '静默消失；照 src/Crop_2_Seed.hx 形状逐号生成）：' + headOf(noClass));
		Assert.equals(0, badBind.length,
			'shim 的 SymbolClass.bind 库 id/符号名与配置链推导不符（库 id = swf 文件名'
			+ '去 .swf 逐字、符号名 = 反射键——绑错素材挂不回实例）：' + headOf(badBind));
	}

	// (b)：58 件 swf 各自的库在 libraries.xml 声明——id = swf 文件名去 .swf、
	// path 指 assets/legacy/ 下同步落点、不带 preload（原版按需网络加载，
	// handbook/architecture/assets.md；FDog100_v_1 的 V1 探路 preload="true"
	// 存量行按本门去 preload 归一——preload 白拉 58 库会改启动行为）。
	public function test_dog_libraries_are_declared_with_matching_path_and_no_preload() {
		var rows:Array<Dynamic> = null;
		try {
			rows = enumerateDogFamily();
		} catch (e:Dynamic) {
			Assert.fail('dog_info/asset 表解析失败（${NC_DATA}）：${e}');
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
			for (key in ["b", "s"]) {
				var lib:String = Reflect.field(row, key + "Lib");
				var asset:String = Reflect.field(row, key + "Asset");
				if (!declared.exists(lib)) {
					noDecl.push(lib);
					continue;
				}
				var library = declared.get(lib);
				if (library.path != "assets/legacy/" + asset) {
					wrongPath.push('${lib}（path 应为 assets/legacy/${asset}）');
				}
				if (library.preload == "true") {
					preloaded.push(lib);
				}
			}
		}
		Assert.equals(0, noDecl.length,
			'libraries.xml 缺狗库声明（shim 构造器 SymbolClass.bind 按需拉起同名库，'
			+ '未声明的库取不到；须与 legacy-assets.txt 同 commit 改）：' + headOf(noDecl));
		Assert.equals(0, wrongPath.length,
			'library path 必须指 assets/legacy/ 下同步脚本的同路径 swf：' + headOf(wrongPath));
		Assert.equals(0, preloaded.length,
			'狗库不得 preload="true"（原版按需网络加载；FDog100_v_1 的 V1 探路存量行'
			+ '按本门去 preload 归一）：' + headOf(preloaded));
	}

	// (c)：58 件 swf 各是 assets/legacy-assets.txt 的一行（完整相对路径，
	// 按行精确比对——分组注释提到文件名不构成行）。
	public function test_every_dog_swf_is_a_line_in_sync_manifest() {
		var rows:Array<Dynamic> = null;
		try {
			rows = enumerateDogFamily();
		} catch (e:Dynamic) {
			Assert.fail('dog_info/asset 表解析失败（${NC_DATA}）：${e}');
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
			for (key in ["b", "s"]) {
				var asset:String = Reflect.field(row, key + "Asset");
				if (!lineSet.exists(asset)) {
					noLine.push(asset);
				}
			}
		}
		Assert.equals(0, noLine.length,
			'assets/legacy-assets.txt 缺行（构建期不同步该 swf，libraries.xml 指向的'
			+ '文件不存在）：' + headOf(noLine));
	}

	// (d)：58 个 shim 类（FDog<num>/Dog<num>）全部在 dceAnchor——合并扫描
	// src/shim/SymbolClass.hx 与 DceAnchor*.hx 分块（#215 拆块先例，族锚进
	// 哪处不限定），边界感知防 FDog1 被 FDog10/FDog100/Dog1 的子串关系误绿
	//（SymbolShimCoverageTest.isAnchored 同款判式）。-dce full 下零引用
	// @:keep 类被裁剪，漏锚的表现与没翻译一样。
	public function test_every_dog_shim_class_is_in_dce_anchor() {
		var rows:Array<Dynamic> = null;
		try {
			rows = enumerateDogFamily();
		} catch (e:Dynamic) {
			Assert.fail('dog_info/asset 表解析失败（${NC_DATA}）：${e}');
			return;
		}
		var anchor:String;
		try {
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var noAnchor:Array<String> = [];
		for (row in rows) {
			for (sym in [row.fdog, row.dog]) {
				if (!isAnchored(anchor, sym)) {
					noAnchor.push(sym);
				}
			}
		}
		Assert.equals(0, noAnchor.length,
			'dceAnchor 缺狗 shim 类引用（-dce full 下零引用 shim 被裁剪，反射照样 null——'
			+ '加进 src/shim/SymbolClass.hx 的 dceAnchor 表或 DceAnchor*.hx 分块）：'
			+ headOf(noAnchor));
	}

	// dce 锚的权威文本：SymbolClass.hx + DceAnchor*.hx 分块拼接（剥注释——
	// 分组注释里的类名引述不算锚条目）。SymbolShimCoverageTest.anchorSource
	// 同款（私有不可复用，逐字镜像）。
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

	// 类名在锚文本里作为「完整标识符」出现（前后字符都不是标识符字符）——
	// FDog1 不许命中 FDog10/FDog100 的子串，Dog1 不许命中 Dog10 或 FDog1 的
	// 尾巴（"FDog1" 含子串 "Dog1"！——边界判定的本位：F 是标识符字符，
	// Dog1 在 FDog1 内的出现被 before=F 否定）。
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

	static function isIdentChar(c:String):Bool {
		if (c == "") {
			return false;
		}
		var code = c.charCodeAt(0);
		return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || c == "_" || c == "." || c == "$";
	}

	// 剥掉行注释/块注释（字符串内容原样保留，换行保留）。SymbolShimCoverageTest
	// 同款状态机逐字镜像（锚表分组注释会引述类名，不剥会误判锚条目）。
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
}
