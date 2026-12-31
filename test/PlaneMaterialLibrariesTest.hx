package;

import shim.FrameScriptCompensation;
import shim.FrameScriptCompensation.FrameScriptAction;
import shim.LocalSwfLoader;
import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * 飞机撒肥链整链接入一致性门（issue #302：[飞机功能未入库] plane_v_0.swf
 * 整链接入——LandCropEffect/PlaneAnimation/PlaneWindow 三符号 shim + 清单/
 * libraries.xml + 覆盖门白名单摘行；follow-up #296 的考证已核实，本门把它
 * 钉成机器断言）。
 *
 * 【被钉的故障形态】飞机撒肥（飞过农田的全熟动画、地块全熟特效、撒肥确认
 * 窗）三条反射链在库未入库时全走 null 支——原版「类取不到」的等价路径
 * （PR #295 判语，调用点照译不动）：
 * - FarmLandController.hx:405-411 onPlaneClicked → getSecondUrl("plane") →
 *   requestClass("PlaneWindow", this.onPlaneLoaded, url)（原版
 *   FarmLandController.as:430-439）；:307 onPlaneLoaded 的
 *   `Utils.getMaterial("PlaneWindow")` null → 整体 return（as:333-387）——
 *   撒肥确认窗不出，确认/分享链死在这；
 * - FarmLandsView.hx:211 onPlayPlaneAnimation 的
 *   `Utils.getMaterial("PlaneAnimation")` null → reloadAllLands(false) 早退
 *   （as:204-232；EVENT_PLAY_PLANE "PlayPlanAnimation" 由 FarmLandModel.hx:353
 *   撒肥 CGI 应答派发、FarmLandsView.hx:246 监听）——飞机飞过动画不播；
 * - FarmLandsView.hx:697 playLandEffect 的 `Utils.getMaterial("LandCropEffect")`
 *   null → 静默 return（as:761-776）——地块全熟特效不播。
 * 反射终点都是 ApplicationDomain → Type.resolveClass（只看编译期类表，openfl
 * 9.5.2 ApplicationDomain.hx:93-112）：库 swf 进了 assets 也一样——符号类不进
 * 编译产物即恒 null。eval 探不到符号 shim（SymbolShimCoverageTest.hx:42-45
 * 同款论证），本门照 SeedMaterialLibrariesTest/UpgradeAnimLibrariesTest 的
 * 文件扫描先例钉。
 *
 * 【链路考证（write-tests 阶段逐项核实）】
 * 1. 配置：nc_addon.php:289 secondList（:265-298 CDATA）
 *   {"id":"plane","src":"module/ui/plane_v_0.swf"}。getSecondUrl("plane") 经
 *   replaceAppImg 原样放行（src 无 appimg. 前缀，Settings.hx:152-166、
 *   :205-213）——requestClass 拿到的就是这条相对 URL；
 * 2. URL→库 id：LocalSwfLoader.libraryIdForUrl 取 "module/" 尾段文件名去 .swf
 *   （LocalSwfLoader.hx:39-64；diy/board、sound/animal 消歧例外均不触及）
 *   → 库 id "plane_v_0"；
 * 3. 库在部署包：source/core/module/ui/plane_v_0.swf，65905 字节/24fps/
 *   30 帧（spec/swf-inventory.json ui 类目同档）；在 scripts/
 *   decompile-legacy.sh 的 main_swfs 名单内（ui/plane_v_0.swf）——ABC 已进
 *   legacy/decompiled/plane_v_0/，swf_code_audit 全量对账干净（2026-12-22
 *   实跑「无未对账的带代码 swf」），按素材库入库不违反「带 AS3 的 swf 须先
 *   立项翻译」门禁（UpgradeAnimLibrariesTest 的 RedUp 同款论证）；
 * 4. 导出表（php tools/dump_swf.php 实测）：LandCropEffect=char#6（75 帧
 *   DefineSprite）、PlaneWindow=char#228、PlaneAnimation=char#308。三符号名
 *   即合法 Haxe 类名（无点段/非小写开头，无需 @:native 改键——UpdateBigPanel
 *   的点路径是例外形态），shim 落 src/<符号名>.hx 一类一文件，
 *   SymbolClass.bind 第三参 = 导出符号名逐字；
 * 5. 帧脚本（legacy/decompiled/plane_v_0/scripts/，反编译是翻译唯一依据）：
 *   LandCropEffect.as:12 构造器 addFrameScript(74, this.frame75)、:15-21
 *   frame75 体 = if (parent != null) parent.removeChild(this)——75 帧特效的
 *   末帧自摘（消费点 playLandEffect addChild + play()，FarmLandsView.hx:697-708），
 *   RemoveSelf 原语（FrameScriptCompensation.hx:78-80，FishWave frame15 同款）；
 *   PlaneWindow.as:23 / PlaneAnimation.as:9 构造器空（零 addFrameScript）；
 *   SymbolClass 导出表无 char#0 文档类（对照 FDog b 档 Dog=>char#0 形态）——
 *   根时间轴零脚本。按 handbook/architecture/frame-scripts.md 登记纪律，新
 *   符号 shim 建成须同步登记进 shim/FrameScriptCompensation（接线在
 *   SymbolClass.attach，符号侧零额外代码），本门把该登记钉成红测（#249
 *   「write-tests 轮动到时升格为期望值断言」的形态）；缺登记的失效形态 =
 *   特效播完不自摘、地块上永久叠一层 75 帧残影（#58「水花不自摘」同族）。
 *
 * 【断言面】（UpgradeAnimLibrariesTest 单库不变式 + FDogMaterialLibrariesTest
 * 四件套先例，表驱动三符号）：
 * (0) 配置链与库档对账：secondList "plane" 条目解析成立、src 逐字、swf 落盘
 *     部署包、字节数与 swf-inventory 对账、URL 经 libraryIdForUrl 映射成
 *     plane_v_0——本条对现状即绿，钉的是权威链（配置/部署包变更先在这里红，
 *     FDog「扫描依据是配置文件本身而非抄死的表」同则）；
 * (a) 三符号各有 src/<符号名>.hx shim，ctor 调
 *     SymbolClass.bind(this, "plane_v_0", "<符号名>")；
 * (b) 库在 libraries.xml 声明：id=plane_v_0、path 指 assets/legacy/ 下同步
 *     落点、不带 preload（原版按需网络加载，secondList requestClass 拉起；
 *     preload 白拉库会改启动行为）；
 * (c) swf 是 assets/legacy-assets.txt 的一行（完整相对路径，按行精确比对）；
 * (d) 三 shim 类引用进 dceAnchor（src/shim/SymbolClass.hx 表 + DceAnchor*.hx
 *     分块合并扫描，#215 拆块先例，锚进哪处不限定；-dce full 下零引用的
 *     @:keep 类不进产物，漏锚表现与没翻译一样）；
 * (e) LandCropEffect frame75 自摘进 FrameScriptCompensation 登记表；
 *     PlaneWindow/PlaneAnimation/根时间轴零登记（构造器空/无文档类）。
 *
 * 【out-of-scope 注（已登记 followup，不在本单断言）】PlaneConfirmIcon
 * （char#229）的动态消费面：FarmLandsView.hx:782 askSharePlane 以
 * {"customIcon": "PlaneConfirmIcon"} 开确认窗，ConfirmWindow.hx:177-179 经
 * Reflect.field(data, "customIcon") 取值后 Utils.getMaterial 反射——动态取值
 * 不经字符串字面量直传，SymbolShimCoverageTest 的扫描器扫不出，本单三符号
 * 也不含它（issue 范围 = 覆盖门点名的三笔）；库入后该图标仍解析 null、
 * 确认窗回落通用 ConfirmIcon（ConfirmWindow.hx:181-183 fallback），与原版
 * （撒肥时库已入域、图标可解）有图标差异，另行立项。
 *
 * 【T2 基线】入库当轮须补采渲染基线（handbook/architecture/assets.md「入库
 * 当轮还要补采 T2 渲染基线」）：node tools/RenderGate.mjs --update-baseline
 * --only plane_v_0。2026-12-22 grep 实测 tools/render-inputs.json/
 * render-baseline.json 零 plane 拍点，入库后 CI web-build T2 门若红按此核对
 * 补采（PR 说明写明差异来源）。渲染面不在单测（CLAUDE.md 测试规则）。
 *
 * 现状（write-tests 阶段）：(a)-(e) 对缺位全红——libraries.xml 无 plane 行、
 * 清单缺行、三 shim 缺席、锚表零条目、登记表零条目；implement 整链接入后
 * 转绿。三符号解析的语义门由 SymbolShimCoverageTest 主门吸收（三笔「库未
 * 入库」白名单已随本单摘除）。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（UpgradeAnimLibrariesTest 同款）
class PlaneMaterialLibrariesTest {
	// secondList 所在（“plane” 条目的权威配置源）
	static final NC_ADDON:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_addon.php";
	// 部署包根（落盘核验用）
	static final DEPLOY_ROOT:String = "legacy/deploy/QFarmFlash/";
	// secondList src 的部署包内前缀（swf 相对 URL 的部署关系，manifest 语义）
	static final DEPLOY_PREFIX:String = "source/core/";
	// 库档对账（spec/swf-inventory.json ui 类目：bytes 65905）
	static final EXPECTED_BYTES:Int = 65905;

	// 表驱动三符号：sym = 导出符号名 = 反射键 = bind 第三参（dump_swf.php
	// 实测导出表，charId 仅为出处注记）；consumer = src/ 消费点（扫描器的
	// 命中面，SymbolShimCoverageTest 哨兵同三处）。
	static final SYMBOLS:Array<{sym:String, charId:Int, consumer:String}> = [
		{sym: "LandCropEffect", charId: 6, consumer: "FarmLandsView.hx:697 playLandEffect（地块全熟特效）"},
		{sym: "PlaneWindow", charId: 228, consumer: "FarmLandController.hx:307 onPlaneLoaded / :410 requestClass（撒肥确认窗）"},
		{sym: "PlaneAnimation", charId: 308, consumer: "FarmLandsView.hx:211 onPlayPlaneAnimation（飞机飞过动画）"}
	];

	public function new() {}

	// 从 nc_addon.php 解 secondList "plane" 条目的 src（getSecondUrl 的数据源，
	// Settings.hx:152-166 同款字段访问）。解不出抛错，由各用例 catch 转失败
	// 断言（FDogMaterialLibrariesTest.enumerateDogFamily 同式）。
	static function planeSecondListSrc():String {
		var text = File.getContent(NC_ADDON);
		var re = ~/<secondList[^>]*>\s*<!\[CDATA\[([\s\S]*?)\]\]>/;
		if (!re.match(text)) {
			throw "secondList CDATA 段不存在";
		}
		var parsed:Dynamic = haxe.Json.parse(re.matched(1));
		var list:Array<Dynamic> = Reflect.field(parsed, "secondList");
		if (list == null) {
			throw "secondList 键缺失";
		}
		for (entry in list) {
			if (Std.string(Reflect.field(entry, "id")) == "plane") {
				return Std.string(Reflect.field(entry, "src"));
			}
		}
		throw "secondList 无 id=\"plane\" 条目";
	}

	static function headOf(names:Array<String>):String {
		var head = names.slice(0, 10).join("、");
		return names.length > 10 ? '${head} 等（仅列前 10，共 ${names.length} 个）' : head;
	}

	// (0)：secondList "plane" 条目成立，swf 落盘部署包且字节数与 swf-inventory
	// 对账——链路事实对现状即绿，配置/部署包变更先在这里红（类头【断言面】(0)）。
	public function test_plane_second_list_entry_resolves_deploy_swf() {
		var src:String;
		try {
			src = planeSecondListSrc();
		} catch (e:Dynamic) {
			Assert.fail('secondList 解析失败（${NC_ADDON}）：${e}');
			return;
		}
		// nc_addon.php:289 {"id":"plane","src":"module/ui/plane_v_0.swf"}
		Assert.equals("module/ui/plane_v_0.swf", src,
			'secondList "plane" 条目的 src 应为 module/ui/plane_v_0.swf（nc_addon.php:289 '
			+ "实测值）——src 变更即链路定义变更，须同步本门三符号表与四件套对账");
		var deployRel = DEPLOY_PREFIX + src;
		Assert.isTrue(FileSystem.exists(DEPLOY_ROOT + deployRel),
			'库 swf 不在部署包内（${DEPLOY_ROOT}${deployRel}）——入库分流的前提，'
			+ "缺件改走「不造素材」登记支（deviations），本门三符号表随之作废");
		// spec/swf-inventory.json ui 类目：bytes 65905
		Assert.equals(EXPECTED_BYTES, FileSystem.stat(DEPLOY_ROOT + deployRel).size,
			"部署包 swf 字节数与 spec/swf-inventory.json ui 类目对不上（库内容"
			+ "变更须同步导出表断言与 inventory 再生成）");
	}

	// (0b)：requestClass 拿到的 URL 原样进 LocalSwfLoader，映射域只看
	// "module/" 尾段 → 库名 plane_v_0 = 文件名去 .swf（本门 (a)-(d) 的库 id
	// 权威来源；diy/board、sound/animal 消歧例外不触及该路径）。
	public function test_plane_url_maps_to_library_id() {
		var src:String;
		try {
			src = planeSecondListSrc();
		} catch (e:Dynamic) {
			Assert.fail('secondList 解析失败（${NC_ADDON}）：${e}');
			return;
		}
		Assert.equals("plane_v_0", LocalSwfLoader.libraryIdForUrl(src), 'url=${src}');
	}

	// (a)：三符号各有 src/<符号名>.hx shim，ctor 绑「库 id + 导出符号名」
	//（第三参按 dump_swf.php 实测恒等于反射键，故逐字钉——FDog 同则）。shim
	// 缺席 = Type.resolveClass 恒 null = 三条链全走 null 支（类头故障形态）；
	// 库 id/符号名绑错 = 素材挂不回实例，同样静默空白。
	public function test_every_plane_symbol_has_shim_class_with_bind() {
		var noClass:Array<String> = [];
		var badBind:Array<String> = [];
		for (row in SYMBOLS) {
			var shim = 'src/${row.sym}.hx';
			if (!FileSystem.exists(shim)) {
				noClass.push(row.sym);
				continue;
			}
			var want = 'SymbolClass.bind(this, "plane_v_0", "${row.sym}")';
			if (File.getContent(shim).indexOf(want) == -1) {
				badBind.push('${row.sym}（须含 ${want}）');
			}
		}
		Assert.equals(0, noClass.length,
			"src/ 缺飞机符号 shim 类（Type.resolveClass 只看编译期类表，shim 缺席即 "
			+ "getMaterial 恒 null——撒肥确认窗/飞过动画/全熟特效三条链静默走 null 支；"
			+ "照 src/UpdateBigPanel.hx 形状建，符号名合法类名无需 @:native）："
			+ headOf(noClass));
		Assert.equals(0, badBind.length,
			"shim 的 SymbolClass.bind 库 id/符号名与链路推导不符（库 id = "
			+ "LocalSwfLoader 按 URL 尾段映射的 plane_v_0 逐字、符号名 = 导出符号名"
			+ "——绑错素材挂不回实例）："
			+ headOf(badBind));
	}

	// (b)：库在 libraries.xml 声明——id=plane_v_0、path 指 assets/legacy/ 下
	// 同步落点、不带 preload（原版按需网络加载：secondList requestClass 拉起；
	// preload 白拉库会改启动行为，FDog100_v_1 去 preload 归一同款）。
	public function test_plane_library_is_declared_with_matching_path_and_no_preload() {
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
		Assert.isTrue(declared.exists("plane_v_0"),
			'libraries.xml 缺 <library id="plane_v_0">：SymbolClass.bind 按需拉起'
			+ "同名库取不到素材（未声明的库 Assets.loadLibrary 直接报错）；须与 "
			+ "assets/legacy-assets.txt 同 commit 改（CLAUDE.md 资产节）");
		if (!declared.exists("plane_v_0")) {
			return;
		}
		var library = declared.get("plane_v_0");
		Assert.equals("assets/legacy/" + DEPLOY_PREFIX + "module/ui/plane_v_0.swf", library.path,
			"library path 必须指 assets/legacy/ 下同步脚本的同路径 swf");
		Assert.isFalse(library.preload == "true",
			"plane 库不得 preload=\"true\"（原版按需网络加载，requestClass/"
			+ "getSecondUrl 链拉起；preload 白拉库会改启动行为）");
	}

	// (c)：swf 是 assets/legacy-assets.txt 的一行（完整相对路径，按行精确
	// 比对——分组注释里提到文件名不构成行）。
	public function test_plane_swf_is_a_line_in_sync_manifest() {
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
		var asset = DEPLOY_PREFIX + "module/ui/plane_v_0.swf";
		Assert.isTrue(lineSet.exists(asset),
			'assets/legacy-assets.txt 缺行（构建期不同步该 swf，libraries.xml 指向的'
			+ '文件不存在）：${asset}');
	}

	// (d)：三 shim 类全部在 dceAnchor——合并扫描 src/shim/SymbolClass.hx 与
	// DceAnchor*.hx 分块（#215 拆块先例，锚进哪处不限定），边界感知防子串
	// 误绿（SymbolShimCoverageTest.isAnchored 同款判式）。-dce full 下零引用
	// @:keep 类被裁剪，漏锚的表现与没翻译一样。
	public function test_every_plane_shim_class_is_in_dce_anchor() {
		var anchor:String;
		try {
			anchor = anchorSource();
		} catch (e:Dynamic) {
			Assert.fail('读不到锚文件（测试须从仓库根目录跑）：${e}');
			return;
		}
		var noAnchor:Array<String> = [];
		for (row in SYMBOLS) {
			if (!isAnchored(anchor, row.sym)) {
				noAnchor.push(row.sym);
			}
		}
		Assert.equals(0, noAnchor.length,
			"dceAnchor 缺飞机符号 shim 类引用（-dce full 下零引用 shim 被裁剪，"
			+ "反射照样 null——加进 src/shim/SymbolClass.hx 的 dceAnchor 表或 "
			+ "DceAnchor*.hx 分块）："
			+ headOf(noAnchor));
	}

	// (e)：LandCropEffect frame75 末帧自摘进 FrameScriptCompensation 登记表
	//（原版 addFrameScript(74, frame75)，本地化管线丢帧脚本；缺登记 = 特效
	// 播完不自摘、地块永久叠残影——#58「水花不自摘」同族失效形态）。
	public function test_land_crop_effect_self_removal_registered_at_last_frame() {
		var entries = FrameScriptCompensation.entriesFor("plane_v_0", "LandCropEffect");
		Assert.equals(1, entries.length,
			"LandCropEffect 只登记 frame75（构造器唯一 addFrameScript(74, this.frame75)，"
			+ "legacy/decompiled/plane_v_0/scripts/LandCropEffect.as:12）");
		if (entries.length != 1) {
			return;
		}
		var e = entries[0];
		Assert.equals("plane_v_0", e.libraryId, "登记键回显库 id");
		Assert.equals("LandCropEffect", e.symbolKey, "登记键回显符号名");
		Assert.equals(75, e.frame,
			"帧号 1 基：addFrameScript 实参 74 + 1（LandCropEffect.as:12，与方法名 "
			+ "frame75 互证；char#6 共 75 帧，末帧自摘）");
		Assert.same([RemoveSelf], e.actions,
			"frame75 体 = if (parent != null) parent.removeChild(this)"
			+ "（LandCropEffect.as:15-21；RemoveSelf 原语，FrameScriptCompensation.hx:78-80"
			+ "——FishWave frame15 同款）");
	}

	// (e-)：零登记面钉死（防虚造/防串库）：PlaneWindow/PlaneAnimation 构造器
	// 空（PlaneWindow.as:23 / PlaneAnimation.as:9，零 addFrameScript——空体无
	// 行为可补）；SymbolClass 无 char#0 文档类导出（dump 实测导出表仅四符号，
	// 对照 FDog b 档 Dog=>char#0）——根时间轴零脚本零登记。
	public function test_plane_window_animation_and_root_have_no_frame_script_entries() {
		Assert.equals(0, FrameScriptCompensation.entriesFor("plane_v_0", "PlaneWindow").length,
			"PlaneWindow 构造器零 addFrameScript（PlaneWindow.as:23），无登记");
		Assert.equals(0, FrameScriptCompensation.entriesFor("plane_v_0", "PlaneAnimation").length,
			"PlaneAnimation 构造器零 addFrameScript（PlaneAnimation.as:9），无登记");
		Assert.equals(0, FrameScriptCompensation.entriesFor("plane_v_0", "").length,
			"plane_v_0 无 char#0 文档类导出，根时间轴零脚本零登记");
	}

	// ---- dce 锚扫描的镜像工具（SymbolShimCoverageTest 私有不可复用，照
	// FDogMaterialLibrariesTest 逐字镜像） ----

	// dce 锚的权威文本：SymbolClass.hx + DceAnchor*.hx 分块拼接（剥注释——
	// 分组注释里的类名引述不算锚条目）。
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
	// 防子串误配（Task1 不许命中 Task10 内的子串，SymbolShimCoverageTest
	// isAnchored 同款判式）。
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

	// 剥掉行注释/块注释（字符串内容原样保留，换行保留）。锚表分组注释会
	// 引述类名，不剥会误判锚条目。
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
