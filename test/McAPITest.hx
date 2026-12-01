package;

import common.INI;
import mc.model.MData;
import mc.model.MainData;
import support.McCommandEnv;
import utest.Assert;

/**
 * McAPI 纯逻辑（issue #93 write-tests，对 stub 失败）：根包牧场 API 门面
 * 的 ctor INI 三通道路由/postRequest 频道分流/getURL 模块 URL 拼装/
 * mainData 三事件改名转发/reloadUserSeed 恒真写入。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/McAPI.as
 * —— ctor :59-85（_commurl=_ini postUrl.@commonFarm、_commonNc=
 *   postUrl.@commonNc、_commonMc=postUrl.@url **三属性同节点不同名**；
 *   mainData 三事件改名转发：MainData.HOST_CHANGE("hostChange") →
 *   EvtAPI.HOST_CHANGE("host_Change") :73-76、HUNTER_CHANGE →
 *   "hunter_change" :77-80、CURRENT_USER_CHANGE → "current_user_change"
 *   :81-84——转发体是 `new Event(常量)` 裸 Event，无载荷）；
 * —— postRequest :289-303（param5=="nc" → this._commonNc+param1、
 *   =="mc" → _commonMc+param1、**其余（含缺省 "farm"）** →
 *   _commurl+param1——直拼无分隔符；param2/param3/param4 原样转发
 *   FRequest.postRequest）；
 * —— getURL :146-166（"wildanimal" → getModule2Url("wildanimal").url +
 *   "wildanimal_" + param2.id + ".swf"；"wildaction" → 裸 url；
 *   "wildaweapon" → url + "weapon" + param2.id + ".swf"；"drop9" → 裸
 *   url；未命中 → null 初值直返）；
 * —— reloadUserSeed setter :126-129（**忽略入参恒写 true**）；
 * —— reloadUserCrop setter :205-208（入参原样写 mainData.reloadUserCrop）。
 *
 * 驱动说明：ctor 读 INI 单例——测试 setup 重置 INI 单例并以自定义 XML
 * 建例（fixture 的 postUrl 三属性同值无法区分频道，故内联三值各异的
 * 最小 INI）；McAPI 自身单例亦重置后 getInstance。postRequest 经
 * McCommandEnv 记录型 HTTPRequest 截获（FRequest 装饰链 #87 已充真身，
 * postedUrl 即拼接结果原样——装饰只加查询参数不动 path 头）。getURL
 * 依赖 MainCommand.getModule2Url（#88 已充真身，E4X moduleList2 查询），
 * 同一 INI XML 挂 moduleList2 三模块。事件转发用 mainData 真派发 +
 * McAPI 实例监听捕获。
 */
@:access(McAPI)
@:access(common.INI)
class McAPITest {
	static inline var INI_XML:String = '<data><postUrl url="http://mc.example/pasture.php?" commonFarm="http://farm.example/farm.php?" commonNc="http://nc.example/nc.php?"/>'
		+ '<moduleList2>'
		+ '<module name="wildanimal" url="http://res.example/wild/"/>'
		+ '<module name="wildaction" url="http://res.example/wild/action.swf"/>'
		+ '<module name="wildaweapon" url="http://res.example/wild/"/>'
		+ '<module name="drop9" url="http://res.example/drop9.swf"/>'
		+ '</moduleList2><version loginurl="http://login.example/"/></data>';

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		// INI/McAPI 单例复位重建——ctor 的 E4X 读发生在建例瞬间
		INI.instance = null;
		INI.getInstance().data = Xml.parse(INI_XML);
		McAPI.instance = null;
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
		INI.instance = null;
		McAPI.instance = null;
	}

	// ctor :62-64（三通道各读 postUrl 的**不同属性**——同节点三键；
	// 经 postRequest 落点反推通道取值）
	public function test_postRequest_nc_channel_prefixes_commonNc() {
		var api = McAPI.getInstance();
		api.postRequest("cgi_test", {}, function(d) {}, null, "nc");
		Assert.isTrue(StringTools.startsWith(env.rec.postedUrl, "http://nc.example/nc.php?"));
		Assert.isTrue(env.rec.postedUrl.indexOf("cgi_test") != -1);
	}

	// postRequest :295-298（"mc" 频道 → _commonMc＝postUrl.@url）
	public function test_postRequest_mc_channel_prefixes_url_attr() {
		var api = McAPI.getInstance();
		api.postRequest("cgi_test", {}, function(d) {}, null, "mc");
		Assert.isTrue(StringTools.startsWith(env.rec.postedUrl, "http://mc.example/pasture.php?"));
	}

	// postRequest :299-302（缺省 "farm" 与任何其他值 → _commurl＝
	// postUrl.@commonFarm）
	public function test_postRequest_default_and_unknown_channel_fall_to_commonFarm() {
		var api = McAPI.getInstance();
		api.postRequest("cgi_a", {}, function(d) {});
		Assert.isTrue(StringTools.startsWith(env.rec.postedUrl, "http://farm.example/farm.php?"));
		api.postRequest("cgi_b", {}, function(d) {}, null, "whatever");
		Assert.isTrue(StringTools.startsWith(env.rec.postedUrl, "http://farm.example/farm.php?"));
	}

	// postRequest 直拼（:296/:300——前缀与 mod 串间无额外分隔；mod 原样
	// 尾随）
	public function test_postRequest_concatenates_without_separator() {
		var api = McAPI.getInstance();
		api.postRequest("cgi_xyz", {}, function(d) {});
		Assert.isTrue(env.rec.postedUrl.indexOf("farm.php?cgi_xyz") != -1);
	}

	// getURL :148-150（wildanimal → url + "wildanimal_" + id + ".swf"）
	public function test_getURL_wildanimal_composes_id() {
		var api = McAPI.getInstance();
		Assert.equals("http://res.example/wild/wildanimal_7.swf", api.getURL("wildanimal", {id: 7}));
	}

	// getURL :151-154（wildaction/drop9 → 裸 url 无拼接）
	public function test_getURL_wildaction_and_drop9_bare() {
		var api = McAPI.getInstance();
		Assert.equals("http://res.example/wild/action.swf", api.getURL("wildaction", null));
		Assert.equals("http://res.example/drop9.swf", api.getURL("drop9", null));
	}

	// getURL :155-158（wildaweapon → url + "weapon" + id + ".swf"——
	// "weapon" 与 id 间**无下划线**逐字）
	public function test_getURL_wildaweapon_composes_weapon_id() {
		var api = McAPI.getInstance();
		Assert.equals("http://res.example/wild/weapon3.swf", api.getURL("wildaweapon", {id: 3}));
	}

	// getURL 未命中键（:147-165 全链不命中 → _loc3_ 恒 null 直返）
	public function test_getURL_unknown_key_returns_null() {
		var api = McAPI.getInstance();
		Assert.isNull(api.getURL("nope", null));
	}

	// HOST_CHANGE 改名转发 :73-76（mainData "hostChange" → api
	// "host_Change"——h 大小写异位逐字）
	public function test_host_change_relay_renamed() {
		var api = McAPI.getInstance();
		var seen:Array<String> = [];
		api.addEventListener(EvtAPI.HOST_CHANGE, function(e) seen.push(e.type));
		MData.getInstance().mainData.dispatchEvent(new openfl.events.Event(MainData.HOST_CHANGE));
		Assert.equals(1, seen.length);
		Assert.equals("host_Change", seen[0]);
	}

	// HUNTER_CHANGE 转发 :77-80（"hunter_change"）
	public function test_hunter_change_relay_renamed() {
		var api = McAPI.getInstance();
		var seen:Array<String> = [];
		api.addEventListener(EvtAPI.HUNTER_CHANGE, function(e) seen.push(e.type));
		MData.getInstance().mainData.dispatchEvent(new openfl.events.Event(MainData.HUNTER_CHANGE));
		Assert.equals(1, seen.length);
		Assert.equals("hunter_change", seen[0]);
	}

	// CURRENT_USER_CHANGE 转发 :81-84（"current_user_change"）
	public function test_current_user_change_relay_renamed() {
		var api = McAPI.getInstance();
		var seen:Array<String> = [];
		api.addEventListener(EvtAPI.CURRENT_USER_CHANGE, function(e) seen.push(e.type));
		MData.getInstance().mainData.dispatchEvent(new openfl.events.Event(MainData.CURRENT_USER_CHANGE));
		Assert.equals(1, seen.length);
		Assert.equals("current_user_change", seen[0]);
	}

	// reloadUserSeed :126-129（**忽略入参恒写 true**——传 false 也落
	// true，与 reloadUserCrop 的直写相反）
	public function test_reloadUserSeed_always_writes_true() {
		var api = McAPI.getInstance();
		MData.getInstance().farmData.reloadUserSeed = false;
		api.reloadUserSeed = false;
		Assert.isTrue(MData.getInstance().farmData.reloadUserSeed);
	}

	// reloadUserCrop :205-208（入参原样——false 落 false）
	public function test_reloadUserCrop_writes_param_verbatim() {
		var api = McAPI.getInstance();
		MData.getInstance().mainData.reloadUserCrop = true;
		api.reloadUserCrop = false;
		Assert.isFalse(MData.getInstance().mainData.reloadUserCrop);
		api.reloadUserCrop = true;
		Assert.isTrue(MData.getInstance().mainData.reloadUserCrop);
	}
}
