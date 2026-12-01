package;

import utest.Assert;

/**
 * Debug 纯逻辑（issue #93 write-tests，对 stub 失败）：根包 Arthropod
 * 远程调试器的 send 枢纽行为——连接串拼装、九公开面的 operation/颜色/
 * 载荷路由、监听器一次性闩、secure 双路域许可、allowLog 闸、lc.send
 * 抛错的 try 落 false。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/Debug.as
 * —— send :88-126（连接名 `TYPE + "#" + DOMAIN + CHECK + ":" +
 *   CONNECTION`＝"app#com.carlcalderon.Arthropod.161E714B6C1A76DE7B9865F88B32FCCE8FABA7B5.1:arthropod"
 *   ——DOMAIN/CHECK/TYPE/CONNECTION 四常量 :40-46 逐字；lc.send 四参
 *   (operation, password, value, prop) :119；password 初值 "CDC309AF"
 *   :18；secure false → allowInsecureDomain("*")、true → allowDomain(
 *   secureDomain) :93-99——**在 allowLog 闸之前**；hasEventListeners
 *   闩 :101-109——首次加 STATUS 监听（ignoreStatus true → ignore）
 *   后置 true，后续不重复加；allowLog false → return false :111-114；
 *   lc.send 抛错 → catch return false :117-124）；
 * —— log :156-159（operation "debug"、String(param1) 串化、缺省色
 *   16711422）；error :78-81（"debugError"、恒 13369344）；warning
 *   :83-86（"debugWarning"、恒 13421568）；object :142-145
 *   （"debugObject"、原对象透传、prop null）；array :161-164
 *   （"debugArray"、原数组透传）；clear :147-150（"debugClear"、
 *   value 0、prop 0）；memory :73-76（"debugMemory"、System.totalMemory
 *   ——平台相关值不钉，只钉 operation 路由）；snapshot :166-173
 *   （param1 falsy → return false **不经 send**）。
 *
 * 驱动说明：LocalConnection 平台受限（PORT-NOTE 见 src/Debug.hx 头注），
 * 测试经 @:access 注入记录型替身到私有静态 lc——assert 落在替身捕获的
 * 调用序列上。send 私有不可直调，经公开面（log/error/…）驱动。替身
 * send 默认不抛；抛错用例换入抛错闭包。#91 先落的 log trace 最小面
 * （src/Debug.hx 头注签名注记）与本组断言相悖——按本 issue 的翻译裁决
 * 原文为准，write-tests 阶段红是预期。
 */
@:access(Debug)
class DebugTest {
	var sends:Array<Dynamic>;
	var insecureDomains:Array<String>;
	var domains:Array<String>;
	var listenersAdded:Int;

	public function new() {}

	function fakeLc(throwOnSend:Bool = false):Dynamic {
		var self = this;
		return {
			allowInsecureDomain: function(d:String) self.insecureDomains.push(d),
			allowDomain: function(d:String) self.domains.push(d),
			addEventListener: function(t:String, fn:Dynamic) self.listenersAdded++,
			send: function(name:String, operation:String, password:String, value:Dynamic, prop:Dynamic) {
				if (throwOnSend) {
					throw new openfl.errors.Error("boom");
				}
				self.sends.push({name: name, operation: operation, password: password, value: value, prop: prop});
			}
		};
	}

	function setup() {
		sends = [];
		insecureDomains = [];
		domains = [];
		listenersAdded = 0;
		Debug.lc = fakeLc();
		Debug.hasEventListeners = false;
		Debug.allowLog = true;
		Debug.secure = false;
		Debug.secureDomain = "*";
		Debug.ignoreStatus = true;
	}

	function teardown() {
		Debug.lc = null;
		Debug.hasEventListeners = false;
		Debug.allowLog = true;
		Debug.secure = false;
		Debug.secureDomain = "*";
	}

	// send :119（连接串四段逐字 + 四参序 operation/password/value/prop）
	public function test_log_routes_debug_operation_with_connection_string() {
		var r:Dynamic = Debug.log("hello");
		Assert.equals(1, sends.length);
		Assert.equals("app#com.carlcalderon.Arthropod.161E714B6C1A76DE7B9865F88B32FCCE8FABA7B5.1:arthropod", sends[0].name);
		Assert.equals("debug", sends[0].operation);
		Assert.equals("CDC309AF", sends[0].password);
		Assert.equals("hello", sends[0].value);
		Assert.isTrue(r);
	}

	// log :156（String(param1) 串化——数值 42 落 "42"；缺省色 16711422）
	public function test_log_stringifies_value_and_default_color() {
		Debug.log(42);
		Assert.equals("42", sends[0].value);
		Assert.equals(16711422, sends[0].prop);
	}

	// log 第二参透传为 prop（:156-159——param2 原样进 send 第三参）
	public function test_log_custom_color_passes_through() {
		Debug.log("x", 13369344);
		Assert.equals(13369344, sends[0].prop);
	}

	// error :78-81（"debugError" + 恒 13369344 覆盖——与传参无关）
	public function test_error_operation_and_fixed_red() {
		Debug.error("bad");
		Assert.equals("debugError", sends[0].operation);
		Assert.equals("bad", sends[0].value);
		Assert.equals(13369344, sends[0].prop);
	}

	// warning :83-86（"debugWarning" + 恒 13421568）
	public function test_warning_operation_and_fixed_yellow() {
		Debug.warning("careful");
		Assert.equals("debugWarning", sends[0].operation);
		Assert.equals(13421568, sends[0].prop);
	}

	// object :142-145（原对象透传不串化、prop null）
	public function test_object_passes_reference_with_null_prop() {
		var payload = {a: 1};
		Debug.object(payload);
		Assert.equals("debugObject", sends[0].operation);
		Assert.same(payload, sends[0].value);
		Assert.isNull(sends[0].prop);
	}

	// array :161-164（原数组透传）
	public function test_array_passes_reference() {
		var arr = [1, 2, 3];
		Debug.array(arr);
		Assert.equals("debugArray", sends[0].operation);
		Assert.same(arr, sends[0].value);
	}

	// clear :147-150（value 0、prop 0——**非 null** 逐字）
	public function test_clear_zero_zero_payload() {
		Debug.clear();
		Assert.equals("debugClear", sends[0].operation);
		Assert.equals(0, sends[0].value);
		Assert.equals(0, sends[0].prop);
	}

	// memory :73-76（"debugMemory" 路由——totalMemory 是平台值不钉）
	public function test_memory_operation_routing() {
		Debug.memory();
		Assert.equals("debugMemory", sends[0].operation);
	}

	// snapshot :166-173（param1 falsy 直返 false——不进 send，替身零捕获）
	public function test_snapshot_null_returns_false_without_send() {
		Assert.isFalse(Debug.snapshot(null));
		Assert.equals(0, sends.length);
	}

	// allowLog 闸 :111-114（false → return false **且不 send**；但
	// 域许可 :93-99 在闸之前已执行）
	public function test_allowLog_false_short_circuits_after_domain_allow() {
		Debug.allowLog = false;
		Assert.isFalse(Debug.log("x"));
		Assert.equals(0, sends.length);
		Assert.equals(1, insecureDomains.length);
	}

	// secure false → allowInsecureDomain("*")（:93-99 前分支逐字）
	public function test_insecure_path_allows_star() {
		Debug.log("x");
		Assert.equals(1, insecureDomains.length);
		Assert.equals("*", insecureDomains[0]);
		Assert.equals(0, domains.length);
	}

	// secure true → allowDomain(secureDomain)（:93-99 后分支）
	public function test_secure_path_allows_secure_domain() {
		Debug.secure = true;
		Debug.secureDomain = "example.com";
		Debug.log("x");
		Assert.equals(1, domains.length);
		Assert.equals("example.com", domains[0]);
		Assert.equals(0, insecureDomains.length);
	}

	// hasEventListeners 闩 :101-109（首次 send 恰加一次 STATUS 监听；
	// 第二次 send 不再加）
	public function test_status_listener_latch_adds_once() {
		Debug.log("a");
		Debug.log("b");
		Assert.equals(1, listenersAdded);
		Assert.equals(2, sends.length);
	}

	// lc.send 抛错 → catch return false（:117-124——不向上抛）
	public function test_send_throw_falls_to_false() {
		Debug.lc = fakeLc(true);
		Assert.isFalse(Debug.log("x"));
	}

	// 常量逐字（:14-38——颜色表与开关初值是行为数据：send 的颜色路由
	// 与监听器选择都消费这批位）
	public function test_constants_verbatim() {
		Assert.equals("Debug", Debug.NAME);
		Assert.equals("0.74", Debug.VERSION);
		Assert.equals("CDC309AF", Debug.password);
		Assert.equals(13369344, Debug.RED);
		Assert.equals(52224, Debug.GREEN);
		Assert.equals(6710988, Debug.BLUE);
		Assert.equals(13369548, Debug.PINK);
		Assert.equals(13421568, Debug.YELLOW);
		Assert.equals(52428, Debug.LIGHT_BLUE);
		Assert.isTrue(Debug.ignoreStatus);
		Assert.isFalse(Debug.secure);
		Assert.equals("*", Debug.secureDomain);
		Assert.isTrue(Debug.allowLog);
	}
}
