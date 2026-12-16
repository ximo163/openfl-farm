package wild.com.comm;

import sys.io.File;
import tools.FakeBeastAPI;
import utest.Assert;
import wild.com.shell.command.CmdAPI;

/**
 * ModuleManager wildmodule 时间窗（issue #247 review-impl round 1 驳回后补的
 * 防回归钉板）。出处：legacy/decompiled/WildShellNc_v_5/scripts/wild/com/comm/
 * ModuleManager.as:30-35（`_loc2_.@start`/`@end` 属性轴 → `new Date(_loc3_).time`
 * → 开区间 `start < serverTime*1000 < end`）+ deploy source/core/module/mc/farm/
 * wild/wild_v_37.xml:4,7（实配 `start="1/1/2010 00:00:00" end="1/1/2099 00:00:00"`
 * m/d/Y 美式斜杠形，spec/modules/wild-shell-ui.json note 7「写死恒真」）+
 * shim/As3.hx dateOf（m/d/Y 斜杠通道，FarmLand/NPCView 先例）。
 *
 * **注册待 write-tests 阶段**（implement 阶段 test/ 既有文件 append-only，
 * TestMain.hx 一字不可动——lessons 2026-11 append-only 条目；本文件按同条目
 * 的 /tmp 侧 harness 单跑验证过）。本钉板防的回归：dateTimeOf 曾落
 * Date.fromString——它只认 ISO "Y-M-D H:M:S"，实配斜杠串必抛 Invalid date
 * format，try/catch 落 NaN 后开区间恒 false，恒真窗被翻成恒假窗，
 * ModuleLoader 永不创建（与 spec note 7 恒真语义相反）。
 *
 * 替身装配同 CmdSetupTest 先例：loadModule 静态读 CmdAPI.getInstance().api
 * （ModuleManager.as:24），FakeBeastAPI 的 fakeServerTime 注入 serverTime、
 * addPrefix 恒等透传记参（ModuleLoader.addModule 对无 material 子件的 module
 * 节点只有主 swf @url 一处 addPrefix——观察点纯逻辑、不触加载）。
 * 用例手建 module 节点不带 material 子件：带了会建 CropLoader 并
 * As3.setTimeout 起延迟加载（不纯，timer 线程上的加载异常会炸 eval 进程）。
 */
@:access(wild.com.comm.ModuleManager)
class ModuleManagerTest {
	public function new() {}

	var savedApi:IBeastAPI;

	public function setup() {
		savedApi = CmdAPI.getInstance().api;
	}

	public function teardown() {
		CmdAPI.getInstance().api = savedApi;
	}

	function apiWith(serverTime:Float):FakeBeastAPI {
		var api = new FakeBeastAPI();
		api.fakeServerTime = serverTime;
		CmdAPI.getInstance().api = api;
		return api;
	}

	// 手建与实配同形的 module 节点（无 material 子件，类头注）：实配串
	// 出处 deploy wild_v_37.xml:4（scene）/:7（tool 同字）
	static function moduleNode(start:String, end:String):Xml {
		var node = Xml.createElement("module");
		node.set("name", "scene");
		node.set("url", "module/mc/farm/wild/WildScene_v_25.swf");
		node.set("start", start);
		node.set("end", end);
		return node;
	}

	// ———— dateTimeOf（ModuleManager.as:32-33 `new Date(str).time` 手译件）————

	// 实配斜杠串解析成功：AS3 `new Date("1/1/2010 00:00:00")` 与 dateOf 同按
	// 本地时区解析——期望值用 Haxe 本地构造器 `new Date(y,m,d)` 同通道算出
	// （两侧同构造路径，时区无关、确定性），任何 NaN/抛异常路径都过不了等值
	public function test_datetimeof_parses_real_config_slash_dates() {
		Assert.equals(new Date(2010, 0, 1, 0, 0, 0).getTime(), ModuleManager.dateTimeOf("1/1/2010 00:00:00"), "实配 start 斜杠串 → 2010-01-01 本地 epoch");
		Assert.equals(new Date(2099, 0, 1, 0, 0, 0).getTime(), ModuleManager.dateTimeOf("1/1/2099 00:00:00"), "实配 end 斜杠串 → 2099-01-01 本地 epoch");
	}

	// 非法/空串/null → NaN：保原文 invalid-Date 语义（NaN 参与 `<` 恒 false，
	// AS3 `new Date("垃圾").time` 即 NaN）
	public function test_datetimeof_invalid_strings_are_nan() {
		Assert.isTrue(Math.isNaN(ModuleManager.dateTimeOf("not a date")), "垃圾串 → NaN");
		Assert.isTrue(Math.isNaN(ModuleManager.dateTimeOf("")), "空串 → NaN");
		Assert.isTrue(Math.isNaN(ModuleManager.dateTimeOf(null)), "null → NaN");
	}

	// ———— loadModule 开区间时间窗（ModuleManager.as:35 `start < t < end`）————

	// spec note 7 恒真窗在「当前」serverTime 下为真：用确定性固定时点
	// 2026-01-01 正午（本地构造器固定参数、不读真实时钟——窗口两端与
	// serverTime 同一本地框架构造、89 年宽，任何时区偏移两侧同向平移，
	// 窗内/窗外极性时区无关）。过窗即建 ModuleLoader，可观察点
	// 是主 swf @url 经 addPrefix 一道（ModuleManager.as:105-107）
	public function test_loadmodule_inside_real_window_creates_moduleloader() {
		var api = apiWith(new Date(2026, 0, 1, 12, 0, 0).getTime() / 1000);
		ModuleManager.loadModule(moduleNode("1/1/2010 00:00:00", "1/1/2099 00:00:00"));
		Assert.equals(1, api.addPrefixCalls.length, "窗内建 ModuleLoader 即触发主 swf @url 的 addPrefix");
		Assert.equals("module/mc/farm/wild/WildScene_v_25.swf", api.addPrefixCalls[0], "addPrefix 入参是 module 节点 @url");
	}

	// 窗外为假：serverTime 在 start 之前——起点串解析正确时 t=2009-01-01
	// 早于 start=2010-01-01（注：若起点串错成 NaN 此断言同样绿，防 NaN
	// 回归靠 test_datetimeof_* 两案与窗内为真案，不在这里）
	public function test_loadmodule_before_window_start_skips_loader() {
		var api = apiWith(new Date(2009, 0, 1, 12, 0, 0).getTime() / 1000);
		ModuleManager.loadModule(moduleNode("1/1/2010 00:00:00", "1/1/2099 00:00:00"));
		Assert.equals(0, api.addPrefixCalls.length, "serverTime < start 不建 ModuleLoader");
	}

	// 窗外为假：serverTime 在 end 之后
	public function test_loadmodule_after_window_end_skips_loader() {
		var api = apiWith(new Date(2100, 0, 1, 12, 0, 0).getTime() / 1000);
		ModuleManager.loadModule(moduleNode("1/1/2010 00:00:00", "1/1/2099 00:00:00"));
		Assert.equals(0, api.addPrefixCalls.length, "serverTime > end 不建 ModuleLoader");
	}

	// 非法 start 串为假：NaN < t 恒 false（AS3 invalid-Date 同态）
	public function test_loadmodule_invalid_start_skips_loader() {
		var api = apiWith(new Date(2026, 0, 1, 12, 0, 0).getTime() / 1000);
		ModuleManager.loadModule(moduleNode("not a date", "1/1/2099 00:00:00"));
		Assert.equals(0, api.addPrefixCalls.length, "start 非法串不建 ModuleLoader");
	}

	// fixture 形钉板：test/fixtures/wild-v37.xml（deploy wild_v_37.xml 逐字
	// 拷贝）scene module 节点的 @start/@end 与本测试手建串同字——防「实配
	// 换了形态而测试串没跟上」的漂移
	public function test_fixture_window_strings_match_test_strings() {
		var root = Xml.parse(File.getContent("test/fixtures/wild-v37.xml")).firstElement();
		var scene:Xml = null;
		for (wildmodule in root.elementsNamed("wildmodule")) {
			for (module in wildmodule.elementsNamed("module")) {
				if (module.get("name") == "scene") {
					scene = module;
				}
			}
		}
		Assert.notNull(scene, "fixture 里有 scene module 节点");
		Assert.equals("1/1/2010 00:00:00", scene.get("start"), "fixture @start 与实配同字");
		Assert.equals("1/1/2099 00:00:00", scene.get("end"), "fixture @end 与实配同字");
	}
}
