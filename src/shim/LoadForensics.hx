package shim;

#if html5
import js.Browser;
import lime._internal.backend.html5.HTML5HTTPRequest;
#end

/**
 * boot-stall 取证链（issue #211，原版没有的诊断基建，非游戏行为）。
 *
 * 背景：T1 场景偶发 boot-stall flake（farmui_full_v_40 等 swf 的 zip 请求
 * 从未发出，引导 480s 驱动超时，日志里只剩「引导 N 轮仍未完成：
 * inFlight=0 muts=… ready=undefined」）。成因无法事后推断——nodeboot 只看得
 * 见「到达 XHR 层的请求」，游戏侧断在哪一步（LoadManager 没轮到下一个？
 * loadLibrary 卡在 lime html5 的 17 并发排队？完成回调没续跑？）从请求层
 * 计数读不出来。本类把「已发起、未完成」的 swf 加载记成注册表，
 * window.__openflFarmLoadReport 供驱动/nodeboot 在疑似 stall 时拉报告：
 * 哪个 swf、发起多久、lime 请求层现状（activeRequests/排队项）。
 *
 * 为什么挂点在 LocalSwfLoader：它是 module swf 加载的唯一入口（CLAUDE.md：
 * Loader.load 远程 swf 的本地化映射只写在加载器对应的类里），且是 shim——
 * 翻译类（CmdLoadFile/LoadManager）按 1:1 对应不能插桩。注册表只覆盖
 * module swf；xml.php 配置/CGI 走 URLLoader 路径不在其内，报告侧显式
 * 说明（注册表空 + recent 尾即指认卡在那条链上）。
 *
 * 时间戳取真实钟：视觉门禁里 Date.now 是冻结的虚拟钟（tools/ScenarioVisual.
 * hx），真实引用在 window.__svReal.dateNow；非视觉跑（web-smoke）Date.now
 * 本来就是真的，两者统一走 realNow。
 *
 * 输出纪律（lessons #184：逐事件 stdout 镜像会挪动真实交付交错、红视觉
 * 基线）：本类零打印——注册表只供拉取，输出全部发生在驱动/nodeboot 的
 * 疑似 stall 分支里，正常引导零开销、不改任何时序。
 *
 * SCENARIO_SWALLOW_LIB（取证注入，#211 完成标准 a 的复现路径）：nodeboot
 * 在 bundle 执行前把它从 process.env 过桥到 window（bundle 闭包里是浏览器
 * 语义，读不到 process）；recordStart 命中同名 libraryId 时吞掉这次加载
 * ——不发请求、不派 IOErrorEvent，LoadManager 永远等不到完成。这正是实测
 * flake 的形态（inFlight=0、请求层从未见过该 zip），用来确定性演示取证
 * 报告的产出形态；正常跑不设该变量即无痕。
 */
class LoadForensics {
	// 注册表条目（typedef 见下）：pending 判定 = endAt==null（报错也置 endAt，
	// 终态统一，驱动侧不用再判 error）
	private static var loads:Array<LoadEntry> = [];
	private static var exported:Bool = false;

	/**
	 * 记一次 module swf 加载「已发起」。返回 true = 注入命中，调用方须就此
	 * 返回、不再走 Assets.loadLibrary（吞掉，见类头 SCENARIO_SWALLOW_LIB）。
	 */
	public static function recordStart(id:String, url:String):Bool {
		#if html5
		ensureExport();
		var swallow:Bool = Reflect.field(Browser.window, "__scenarioSwallowLib") == id;
		loads.push({
			id: id,
			url: url,
			startAt: realNow(),
			endAt: null,
			error: null,
			swallowed: swallow
		});
		return swallow;
		#else
		// 非 html5 目标没有注入路径，也没有导出对象（window 不存在）；注册表
		// 照记，仅供本类单测
		loads.push({
			id: id,
			url: url,
			startAt: realNow(),
			endAt: null,
			error: null,
			swallowed: false
		});
		return false;
		#end
	}

	/** 该 swf 的加载完成（LocalSwfLoader onComplete）；只落终态，不改行为。 */
	public static function recordEnd(id:String):Void {
		var t:Float = realNow();
		for (l in loads) {
			if (l.id == id && l.endAt == null) {
				l.endAt = t;
			}
		}
	}

	/** 该 swf 的加载报错（LocalSwfLoader onError）；报错也是终态。 */
	public static function recordError(id:String, error:Dynamic):Void {
		var t:Float = realNow();
		for (l in loads) {
			if (l.id == id && l.endAt == null) {
				l.endAt = t;
				l.error = Std.string(error);
			}
		}
	}

	/**
	 * 驱动/nodeboot 经 window.__openflFarmLoadReport 拉的报告体：
	 * loads = 注册表拷贝（按发生序），limeQueue = lime html5 请求层探针
	 * （activeRequests/requestLimit/排队 uri；非 html5 为 null），now = 报告
	 * 时刻的真实毫秒（收方算年龄用同一根钟）。
	 */
	public static function bootReport():Dynamic {
		var loadsCopy:Array<Dynamic> = [];
		for (l in loads) {
			loadsCopy.push({
				id: l.id,
				url: l.url,
				startAt: l.startAt,
				endAt: l.endAt,
				error: l.error,
				swallowed: l.swallowed
			});
		}
		var limeQueue:Dynamic = null;
		#if html5
		limeQueue = probeRequestLayer();
		#end
		return {loads: loadsCopy, limeQueue: limeQueue, now: realNow()};
	}

	#if html5
	// 注册表首次使用时把报告函数挂 window（Harness.hx 同款惯例：驱动与
	// nodeboot 都在 bundle 闭包外，只够得到 window 上的导出）
	private static function ensureExport():Void {
		if (exported) {
			return;
		}
		exported = true;
		Reflect.setField(Browser.window, "__openflFarmLoadReport", LoadForensics.bootReport);
	}

	// lime html5 请求层探针：HTML5HTTPRequest 的并发计数/排队表是 private
	// static（17 并发上限，processQueue 只在完成回调里驱动——排进去的请求
	// 直到有别的请求完成才发出，#211 成因排查的头号嫌疑），@:access 直读。
	// 依赖 lime 8.3.2 的私有布局，升版若改这里编译红在本函数（shim 的定位
	// 就是版本胶水）。
	@:access(lime._internal.backend.html5.HTML5HTTPRequest)
	private static function probeRequestLayer():Dynamic {
		var uris:Array<String> = [];
		var queue = HTML5HTTPRequest.requestQueue;
		if (queue != null) {
			for (item in queue) {
				uris.push(item.uri);
			}
		}
		return {
			activeRequests: HTML5HTTPRequest.activeRequests,
			requestLimit: HTML5HTTPRequest.requestLimit,
			queueLength: queue == null ? 0 : queue.length,
			queuedUris: uris
		};
	}

	// 真实钟：视觉模式 Date.now 已被冻结（ScenarioVisual），真实引用在
	// __svReal.dateNow；没有该 stash（web-smoke、浏览器）Date.now 本来就真
	//（tsMs 语义与 DiagLog.formatLine 同款：epoch 毫秒 Float）
	private static function realNow():Float {
		var svReal = Reflect.field(Browser.window, "__svReal");
		if (svReal != null) {
			var dn = Reflect.field(svReal, "dateNow");
			if (Reflect.isFunction(dn)) {
				return dn();
			}
		}
		return Date.now().getTime();
	}
	#else
	private static function realNow():Float {
		return Date.now().getTime();
	}
	#end
}

private typedef LoadEntry = {
	var id:String;
	var url:String;
	var startAt:Float;
	var endAt:Null<Float>;
	var error:Null<String>;
	var swallowed:Bool;
}
