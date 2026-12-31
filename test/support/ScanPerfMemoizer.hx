package support;

import sys.io.File;

/**
 * 扫描机器门的进程内记忆化换装（issue #526 attempt 2）。
 *
 * 【为什么存在】`haxe test.hxml` 在容器里 3 分 59 秒（2026-12-31 instrument
 * 实测，215s 执行 + 编译），其中 182 秒集中在三个扫描门类：
 * - shim.SymbolShimCoverageTest 63.6s：scanAllLiterals 被三个用例各调一遍，
 *   每遍对全 src 树（5044 件 .hx，剥后 5.1MB）剥注释 + 词法扫描约 10s，
 *   nativeMap 再重剥一遍；
 * - FDogMaterialLibrariesTest 67.8s：enumerateDogFamily 被五个用例各调一遍，
 *   每遍用 `<asset …>` 的 /g EReg.map 扫 nc_data.php（897KB）——eval 的 /g
 *   迭代是二次方（实测单遍 10.5-14s，同文本 split+逐段正则等价判式 38ms，
 *   出处 DecorAssetReconcileTest.hx 头注的实测）；
 * - shim.DogFrameScriptCompensationTest 50.7s：enumerateDogKeys 四个用例同病。
 *
 * 【为什么用换装而不是改测试】implement 阶段 test/** 既有文件 append-only
 * （#526 attempt 1 直接改 13 个测试文件被驳回），共享缓存接线只能靠
 * QQOutletCapture 同款的 eval 静态换装缝：Reflect.setField 换静态方法，
 * 必须先于目标方法的首次执行（eval 的 JIT 按方法粒度在首次调用时固化
 * 静态引用——机制见 QQOutletCapture.hx 类头，本类的逐条实证在 issue
 * #526 attempt 2 PR 说明）。安装器（ScanPerfMemoizerInstallTest）注册在
 * TestMain 最前段，构造即 install()。
 *
 * 【判定不变的论证】四件换装分两型：
 *
 * 1. 纯记忆化（scanAllLiterals/nativeMap）：首次调用跑**原版闭包本体**
 *    （Reflect.field 捕获、Reflect.callMethod 调用——逐字原算法零拷贝），
 *    结果缓存；之后每次调用返回缓存 Map 的浅拷贝。src/、legacy/ 在测试
 *    进程内是只读输入，原版闭包对同一输入是确定性纯函数（文件枚举排序
 *    固定），重复调用必然产出相同内容——缓存不改变判定。浅拷贝保持
 *    「每次调用独立 Map 容器」的原语义（键值是只读匿名结构，测试只读）。
 * 2. 快版重实现（enumerateDogFamily/enumerateDogKeys）：唯一的性能瓶颈
 *    是 asset 表的 /g 正则扫描，换成 support.NcAssets.assetTable() 的
 *    切片法（与 /g 扫描逐条等价——`<asset id="` 字面量含引号不可能出现
 *    在 src 值域内、文档序遍历与重复键末写覆盖两侧一致，逐字节对拍证据
 *    在 issue #526 PR 说明）；reDog CDATA 抽取与推导逻辑逐字复制原版
 *    （reDog 的非 /g match 实测 0ms——eval 正则对字面量前缀有快速预扫，
 *    慢的只有 /g 迭代）。每次调用重新推导全新行对象，连记忆化都不需要：
 *    与原版的唯一差别是 asset 表的产速。
 *
 * 换装后判定的自证：扫描门类全部照常运行且全绿（断言数不变），外加
 * issue #526 要求的破坏实验（删 dce 锚/删 libraries.xml 声明 → 对应门
 * 照红）——证据在 PR 说明。
 *
 * 原版没有的东西（测试基建），出处 // issue #526。
 */
class ScanPerfMemoizer {

	// ---- 诊断计数（安装器自检与 PR 说明的实测面） ----

	/** scanAllLiterals 原版闭包的实际执行次数（应为 1）。 */
	public static var scanAllLiteralsComputes:Int = 0;
	/** nativeMap 原版闭包的实际执行次数（应为 1）。 */
	public static var nativeMapComputes:Int = 0;
	/** scanAllLiterals 换装的被调次数（含命中缓存的）。 */
	public static var scanAllLiteralsCalls:Int = 0;
	/** nativeMap 换装的被调次数。 */
	public static var nativeMapCalls:Int = 0;

	static var scanAllCache:Map<String, {path:String, line:Int}> = null;
	static var nativeCache:Map<String, String> = null;

	// 换装进案的包装闭包——安装器自检用引用相等（==）核对换装活着。
	public static var scanAllWrapper:Dynamic = null;
	public static var nativeWrapper:Dynamic = null;
	public static var dogFamilyWrapper:Dynamic = null;
	public static var dogKeysWrapper:Dynamic = null;

	static var installed:Bool = false;

	/** 注册期一次性换装；重复调用空转（QQOutletCapture.install 同款约定）。 */
	public static function install():Void {
		if (installed) {
			return;
		}
		installed = true;
		installSymbolShimCoverage();
		installDogEnums();
	}

	// ---- shim.SymbolShimCoverageTest：scanAllLiterals / nativeMap 纯记忆化 ----

	static function installSymbolShimCoverage():Void {
		// 直引类对象而非 Type.resolveClass：编译期依赖防 DCE/改名漂移
		//（测试类与 TestMain 同树，包 shim 直引合法）。引用类对象本身不会
		// 触发方法体编译——eval 的静态引用固化在方法首次调用时，换装顺序
		// 不受影响（实证见类头 PR 说明引用）。
		var cls = shim.SymbolShimCoverageTest;

		var origScanAll = Reflect.field(cls, "scanAllLiterals");
		if (origScanAll == null) {
			throw "ScanPerfMemoizer: scanAllLiterals 不存在——测试结构变了，换装失锚";
		}
		scanAllWrapper = function():Map<String, {path:String, line:Int}> {
			ScanPerfMemoizer.scanAllLiteralsCalls++;
			if (ScanPerfMemoizer.scanAllCache == null) {
				ScanPerfMemoizer.scanAllLiteralsComputes++;
				ScanPerfMemoizer.scanAllCache = Reflect.callMethod(null, origScanAll, []);
			}
			// 浅拷贝保「每次调用独立容器」的原语义；键值匿名结构只读。
			var copy = new Map<String, {path:String, line:Int}>();
			for (k in ScanPerfMemoizer.scanAllCache.keys()) {
				copy.set(k, ScanPerfMemoizer.scanAllCache.get(k));
			}
			return copy;
		};
		Reflect.setField(cls, "scanAllLiterals", scanAllWrapper);

		var origNative = Reflect.field(cls, "nativeMap");
		if (origNative == null) {
			throw "ScanPerfMemoizer: nativeMap 不存在——测试结构变了，换装失锚";
		}
		nativeWrapper = function():Map<String, String> {
			ScanPerfMemoizer.nativeMapCalls++;
			if (ScanPerfMemoizer.nativeCache == null) {
				ScanPerfMemoizer.nativeMapComputes++;
				ScanPerfMemoizer.nativeCache = Reflect.callMethod(null, origNative, []);
			}
			var copy = new Map<String, String>();
			for (k in ScanPerfMemoizer.nativeCache.keys()) {
				copy.set(k, ScanPerfMemoizer.nativeCache.get(k));
			}
			return copy;
		};
		Reflect.setField(cls, "nativeMap", nativeWrapper);
	}

	// ---- FDogMaterialLibrariesTest / DogFrameScriptCompensationTest：
	//      enumerateDogFamily / enumerateDogKeys 快版重实现 ----

	static function installDogEnums():Void {
		var fdogCls = FDogMaterialLibrariesTest;
		if (Reflect.field(fdogCls, "enumerateDogFamily") == null) {
			throw "ScanPerfMemoizer: enumerateDogFamily 不存在——测试结构变了，换装失锚";
		}
		dogFamilyWrapper = function():Array<Dynamic> {
			return enumerateDogFamilyFast();
		};
		Reflect.setField(fdogCls, "enumerateDogFamily", dogFamilyWrapper);

		var keysCls = shim.DogFrameScriptCompensationTest;
		if (Reflect.field(keysCls, "enumerateDogKeys") == null) {
			throw "ScanPerfMemoizer: enumerateDogKeys 不存在——测试结构变了，换装失锚";
		}
		dogKeysWrapper = function():Array<{lib:String, sym:String, file:String, kind:String, num:String}> {
			return enumerateDogKeysFast();
		};
		Reflect.setField(keysCls, "enumerateDogKeys", dogKeysWrapper);
	}

	// 两测试共用的 dog_info CDATA 解析（reDog 非 /g match 实测 0ms——慢的
	// 从来只是 asset 表的 /g 迭代；该迭代已由 NcAssets 的切片法替代）。
	// 进程内缓存：CDATA 段与 dog_info 数组本身是只读输入的纯函数。
	static var dogInfoCache:Array<Dynamic> = null;

	static function dogInfoEntries():Array<Dynamic> {
		if (dogInfoCache != null) {
			return dogInfoCache;
		}
		var text = File.getContent(NcAssets.NC_DATA_PATH);
		var reDog = ~/<dog_info[^>]*>\s*<!\[CDATA\[([\s\S]*?)\]\]>/;
		if (!reDog.match(text)) {
			throw "dog_info CDATA 段不存在";
		}
		var parsed:Dynamic = haxe.Json.parse(reDog.matched(1));
		var info:Array<Dynamic> = Reflect.field(parsed, "dog_info");
		if (info == null) {
			throw "dog_info 键缺失";
		}
		dogInfoCache = info;
		return info;
	}

	// enumerateDogFamily 的快版：asset 表走 NcAssets.assetTable()（切片法
	// 等价判式 + 进程内缓存），其后的推导逻辑逐字复制
	// test/FDogMaterialLibrariesTest.hx:85-134 原版（ASSET_PREFIX 常量值
	// 同为 "source/core/"）。每次调用重新推导全新行对象——与原版语义一致，
	// 不记忆化推导结果（单次成本毫秒级）。
	static function enumerateDogFamilyFast():Array<Dynamic> {
		var assets = NcAssets.assetTable();
		var info = dogInfoEntries();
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
				var deployRel = "source/core/" + src;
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

	// enumerateDogKeys 的快版：asset 表同上；推导逻辑逐字复制
	// test/shim/DogFrameScriptCompensationTest.hx:106-150 原版
	//（"source/core/" 前缀字面量同值）。
	static function enumerateDogKeysFast():Array<{lib:String, sym:String, file:String, kind:String, num:String}> {
		var assets = NcAssets.assetTable();
		var info = dogInfoEntries();
		var out:Array<{lib:String, sym:String, file:String, kind:String, num:String}> = [];
		for (entry in info) {
			var id:String = Reflect.field(entry, "id");
			var num:String = id.substr("FDog".length);
			var assetId:Dynamic = Reflect.field(entry, "asset_id");
			for (key in ["b", "s"]) {
				var aid:String = Std.string(Reflect.field(assetId, key));
				var src:String = assets.get(aid);
				if (src == null) {
					throw 'dog ${id} 的 asset_id.${key}=${aid} 在 asset 表查无条目';
				}
				if (StringTools.startsWith(src, "$" + "url/")) {
					src = src.substr(("$" + "url/").length);
				}
				var deployRel = "source/core/" + src;
				var file = deployRel.substr(deployRel.lastIndexOf("/") + 1);
				var lib = file.substr(0, file.length - ".swf".length);
				out.push({
					lib: lib,
					sym: key == "b" ? "FDog" + num : "Dog" + num,
					file: file,
					kind: key,
					num: num
				});
			}
		}
		return out;
	}
}
