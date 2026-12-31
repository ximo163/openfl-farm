package support;

import utest.Assert;

/**
 * ScanPerfMemoizer 换装缝的安装器与自检看门狗（issue #526 attempt 2，
 * 形制照 QQOutletCaptureInstallTest 先例）。
 *
 * 本用例必须注册在 TestMain 全部用例**最前**（紧跟三个 Capture 安装器）——
 * 构造器在注册段求值时执行 install()，保证换装先于被换装静态方法的首次
 * 执行（eval 的 JIT 在方法首次调用时固化静态引用；迟于首次执行的换装对
 * 已固化的调用方永久无效，机制与实证见 QQOutletCapture.hx 类头）。
 *
 * 自检分两层：
 * - 引用相等核对：直引目标类对象，Reflect.field 读回的字段
 *   必须就是 ScanPerfMemoizer 登记的包装闭包（==）。eval 上函数引用相等
 *   实测成立（issue #526 PR 说明）。若未来改动让别的代码抢先触发了目标
 *   方法的执行，换装本身仍然成立（换装在注册段、执行在 runner.run() 之后
 *   ——顺序破坏的故障形态是「换装被拒/失锚」而不是「静默失效」，此层
 *   钉子针对的是换装被删/目标改名）；
 * - 行为核对：enumerateDogFamily/enumerateDogKeys 连调两次逐字段同值
 *   （毫秒级）；scanAllLiterals/nativeMap 连调两次钉「原版闭包最多执行
 *   一次」的计数器——门类无论如何都要扫一遍，本用例先扫等于替门类的
 *   第二三遍缓存命中暖场，零边际成本。门类的判定自证由它们照常全绿
 *   承担。
 *
 * 原版没有的东西（测试基建），出处 // issue #526。
 */
class ScanPerfMemoizerInstallTest {
	public function new() {
		ScanPerfMemoizer.install();
	}

	public function test_scanAllLiterals_wrapper_installed() {
		var cls = shim.SymbolShimCoverageTest;
		var got = Reflect.field(cls, "scanAllLiterals");
		Assert.isTrue(got == ScanPerfMemoizer.scanAllWrapper,
			"scanAllLiterals 换装活着（读回字段 == 登记的包装闭包；失锚/被覆写时此处红——归因看 ScanPerfMemoizer.hx 类头）");
		var gotNative = Reflect.field(cls, "nativeMap");
		Assert.isTrue(gotNative == ScanPerfMemoizer.nativeWrapper, "nativeMap 换装活着");
	}

	public function test_dog_enum_wrappers_installed() {
		var fdogCls = FDogMaterialLibrariesTest;
		Assert.isTrue(Reflect.field(fdogCls, "enumerateDogFamily") == ScanPerfMemoizer.dogFamilyWrapper,
			"enumerateDogFamily 换装活着");
		var keysCls = shim.DogFrameScriptCompensationTest;
		Assert.isTrue(Reflect.field(keysCls, "enumerateDogKeys") == ScanPerfMemoizer.dogKeysWrapper,
			"enumerateDogKeys 换装活着");
	}

	// 行为核对：快版枚举两次调用产出同形（行数一致 + 逐字段同值），且
	// 每次调用是独立行对象（原版的 per-call 全新推导语义——第一条 memo
	// 化证据：第二遍调用不重扫 nc_data，毫秒级返回本身就是证明）。
	public function test_dog_family_fast_stable_across_calls() {
		var cls = FDogMaterialLibrariesTest;
		var enumerate:Dynamic = Reflect.field(cls, "enumerateDogFamily");
		var rows1:Array<Dynamic> = Reflect.callMethod(null, enumerate, []);
		var rows2:Array<Dynamic> = Reflect.callMethod(null, enumerate, []);
		Assert.equals(rows1.length, rows2.length, "两次枚举行数一致");
		Assert.isTrue(rows1.length > 0, "枚举非空（家族形状由 FDogMaterialLibrariesTest 自身钉死）");
		for (i in 0...rows1.length) {
			for (key in Reflect.fields(rows1[i])) {
				Assert.equals(Reflect.field(rows1[i], key), Reflect.field(rows2[i], key),
					'第 ${i} 行字段 ${key} 两次调用同值');
			}
		}
		Assert.isFalse(rows1[0] == rows2[0], "每次调用是独立行对象（per-call 全新推导语义）");
	}

	public function test_dog_keys_fast_stable_across_calls() {
		var cls = shim.DogFrameScriptCompensationTest;
		var enumerate:Dynamic = Reflect.field(cls, "enumerateDogKeys");
		var keys1:Array<Dynamic> = Reflect.callMethod(null, enumerate, []);
		var keys2:Array<Dynamic> = Reflect.callMethod(null, enumerate, []);
		Assert.equals(keys1.length, keys2.length, "两次枚举键数一致");
		Assert.isTrue(keys1.length > 0, "键枚举非空");
		for (i in 0...keys1.length) {
			for (key in ["lib", "sym", "file", "kind", "num"]) {
				Assert.equals(Reflect.field(keys1[i], key), Reflect.field(keys2[i], key),
					'第 ${i} 键字段 ${key} 两次调用同值');
			}
		}
	}

	// 机制核对：scanAllLiterals/nativeMap 连调两次——第二次是缓存命中
	//（原版闭包全树扫描一遍约 10-20 秒，不记忆化时此用例本身就 20-40 秒，
	// 红灯形态直接是超时不是断言；断言钉计数器）。本用例顺带把缓存暖上：
	// 门类的首次调用落在本用例之后，零边际成本（门类无论如何都要扫一遍，
	// 这里先扫的毫秒级缓存命中替代了它们的第二三遍）。两次返回的 Map
	// 必须是独立容器（浅拷贝语义）且内容逐键同值。
	public function test_scan_memoization_mechanism() {
		var cls = shim.SymbolShimCoverageTest;
		var scanAll:Dynamic = Reflect.field(cls, "scanAllLiterals");
		var computesBefore = ScanPerfMemoizer.scanAllLiteralsComputes;
		var m1:Map<String, {path:String, line:Int}> = Reflect.callMethod(null, scanAll, []);
		var m2:Map<String, {path:String, line:Int}> = Reflect.callMethod(null, scanAll, []);
		Assert.equals(1, ScanPerfMemoizer.scanAllLiteralsComputes - computesBefore,
			"scanAllLiterals 原版闭包最多执行一次（第二次起缓存命中——记忆化机制活着）");
		Assert.equals(ScanPerfMemoizer.scanAllLiteralsCalls >= 2, true, "换装被调计数在走");
		Assert.isFalse(m1 == m2, "每次调用返回独立 Map 容器（浅拷贝语义）");
		var ka:Array<String> = [];
		for (k in m1.keys()) ka.push(k);
		var kb:Array<String> = [];
		for (k in m2.keys()) kb.push(k);
		ka.sort(Reflect.compare);
		kb.sort(Reflect.compare);
		Assert.equals(ka.join(","), kb.join(","), "两次调用键集一致");
		var valueDiffs = 0;
		for (k in ka) {
			var va = m1.get(k);
			var vb = m2.get(k);
			if (va.path != vb.path || va.line != vb.line) {
				valueDiffs++;
			}
		}
		Assert.equals(0, valueDiffs, "两次调用逐键值一致（缓存内容正确）");

		var nativeFn:Dynamic = Reflect.field(cls, "nativeMap");
		var ncomputesBefore = ScanPerfMemoizer.nativeMapComputes;
		Reflect.callMethod(null, nativeFn, []);
		Reflect.callMethod(null, nativeFn, []);
		Assert.equals(1, ScanPerfMemoizer.nativeMapComputes - ncomputesBefore,
			"nativeMap 原版闭包最多执行一次");
	}
}
