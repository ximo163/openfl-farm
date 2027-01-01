package common;

import common.INI;
import common.LocalData;
import utest.Assert;

/**
 * common.INI 配置取值纯逻辑（issue #512 write-tests，对 stub 失败）：
 * getModuleUrl/getMaterialUrl/getHost/getCommonUrl/loadingUrl/getMaterialTip
 * 六方法与 getPostUrl 分支在 mc_main 真实配置上的行为。fixture 走
 * test/fixtures/mc-main.xml——按 issue 要求用 php 从
 * legacy/deploy/QFarmFlash/source/core/source/xml/mod/mc_main.php 原样
 * 生成（$url 实例化形态与头注逐条出处见 fixture 头注释）。
 *
 * 期望值出处：查询路径与分支条件全部来自
 * legacy/decompiled/mcloader_v_53/scripts/common/INI.as（行号标在各测试
 * 注释）；配置值来自 mc_main.php（fixture 抄录，行号以该 php 文件计）。
 * E4X 语义（属性缺失/元素缺失 → 空串；`module.(@name==X)` 谓词过滤）按
 * src/common/INI.hx 已在位的 getPostUrl 同款手译注（E4X 空 XMLList 的
 * String 化为空串）。
 *
 * INI 注入：INI.getInstance().data 是可写属性（src/common/INI.hx:36-46），
 * 测试经 setup 注入 Xml.parse(fixture)；LocalData.mode/xymode 是 plain
 * 静态位，分支驱动直接赋值（与 mc/view/farm/GetCropIDTest 同模式）。
 *
 * 环境稳定度：INI 单例与 LocalData.mode/xymode 是进程级共享态——每个用例
 * setup 重注 fixture 并重钉 mode/xymode，teardown 把 mode/xymode 复位回
 * setup 前的值，本类不携带私货给其他 case。
 */
class INITest {
	static var FIXTURE:String =
		sys.io.File.getContent("test/fixtures/mc-main.xml");

	static var BASE:String = "http://appimg.qq.com/mc";

	var savedMode:String;
	var savedXymode:String;

	public function new() {}

	public function setup() {
		savedMode = LocalData.mode;
		savedXymode = LocalData.xymode;
		INI.getInstance().data = Xml.parse(FIXTURE);
		// useflag 链的真实终态：qzone 链 mode=="qzone"（FarmWorld.
		// changeParamters :303-305 重写 flashvar "1"→Version.QZONE）、
		// xymode 保持初值 ""（LocalData.as:95）
		LocalData.mode = "qzone";
		LocalData.xymode = "";
	}

	public function teardown() {
		LocalData.mode = savedMode;
		LocalData.xymode = savedXymode;
		INI.getInstance().data = Xml.parse(FIXTURE);
	}

	// ===== getMaterialUrl（INI.as:96-124）=====

	// issue #512 指定验收（条款原文）：getMaterialUrl("main") 返回 5 个素材，
	// 顺序 farmui1、farmui2、commonui、wild_ui、title——配置序即 XML 文档序
	// （INI.as:110-122 的 while(i < _l) 逐件 material[i] 直读，无重排）。
	// url/statusText 出处 mc_main.php:21-25；五个 material 均无 size 属性
	// （mc_main.php:21-25 原文如此）→ E4X 属性缺失空串。
	public function test_getMaterialUrl_main_returns_five_materials_in_config_order() {
		var arr:Array<Dynamic> = INI.getInstance().getMaterialUrl("main");
		Assert.notNull(arr);
		Assert.equals(5, arr.length);
		var expected:Array<{url:String, statusText:String}> = [
			{url: BASE + "/module/mc/main/farmui1_v_42.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/main/farmui2_v_44.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/main/commonui_v_12.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/farm/wild/wild_ui_v_10.swf", statusText: "加载图标素材..."},
			{url: BASE + "/module/mc/main/title_v_7.swf", statusText: "加载窗口标题..."}
		];
		for (i in 0...5) {
			Assert.equals(expected[i].url, arr[i].url, "material[" + i + "].url");
			Assert.equals(expected[i].statusText, arr[i].statusText, "material[" + i + "].statusText");
			Assert.equals("", arr[i].size, "material[" + i + "].size（mc_main.php:21-25 无 size 属性 → 空串）");
		}
	}

	// INI.as:113-117：每件素材的键恰好 url/statusText/size 三件
	// （_o["url"]/_o["statusText"]/_o["size"]——无其他键）
	public function test_getMaterialUrl_entry_keys_exactly_three() {
		var arr:Array<Dynamic> = INI.getInstance().getMaterialUrl("main");
		var keys = Reflect.fields(arr[0]);
		keys.sort(Reflect.compare);
		Assert.same(["size", "statusText", "url"], keys);
	}

	// INI.as:102/:106（`this.data != null` 守卫内才进循环——未知模块名：
	// moduleList 里查无此人（INI.as:106 `module.(@name==moduleName)` 空
	// XMLList）→ material.length()=0 → 循环不进 → 空数组。注意查询路径
	// 是 moduleList 不含 moduleList2：mc_main.php:28-38 的 task/upgrade
	// 等九条 module 在 moduleList2 里，getMaterialUrl 查不到）
	public function test_getMaterialUrl_unknown_and_modulelist2_names_return_empty_array() {
		var arr:Array<Dynamic> = INI.getInstance().getMaterialUrl("nope");
		Assert.notNull(arr);
		Assert.equals(0, arr.length);
		// task 在 moduleList2（mc_main.php:29）不在 moduleList → 同样空数组
		var arr2:Array<Dynamic> = INI.getInstance().getMaterialUrl("task");
		Assert.notNull(arr2);
		Assert.equals(0, arr2.length);
	}

	// INI.as:102（data==null 时整个取值体不执行，`_a:Array = []` 初值直通
	// → 空数组而非 null/掷错）
	public function test_getMaterialUrl_null_data_returns_empty_array() {
		var ini = INI.getInstance();
		ini.data = null;
		var arr:Array<Dynamic> = ini.getMaterialUrl("main");
		Assert.notNull(arr);
		Assert.equals(0, arr.length);
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== getModuleUrl（INI.as:65-80）=====

	// issue #512 指定验收（条款原文）：getModuleUrl("main")——url 出处
	// mc_main.php:20（$url/module/Master2_v_142.swf）、statusText 同行
	// （"加载主文件..."）、无 size 属性（mc_main.php:20 原文如此）→ 空串
	public function test_getModuleUrl_main() {
		var obj:Dynamic = INI.getInstance().getModuleUrl("main");
		Assert.notNull(obj);
		Assert.equals(BASE + "/module/Master2_v_142.swf", obj.url);
		Assert.equals("加载主文件...", obj.statusText);
		Assert.equals("", obj.size);
	}

	// INI.as:71-75：谓词查无此名 → 三键各取空 XMLList 的 String 化 →
	// 三个空串。**不掷错**：INI.as:76-79 的 `if(returnValue == "")` 恒假
	// （AS3 Object 与 String 的比较恒 false——对象永远是对象，死分支
	// 原文如此），"模块地址出错" 的 Error 永远抛不出。
	// moduleList2 的 task 同证查询路径不含 2（mc_main.php:29）
	public function test_getModuleUrl_unknown_and_modulelist2_names_return_empty_strings() {
		var obj:Dynamic = INI.getInstance().getModuleUrl("nope");
		Assert.notNull(obj);
		Assert.equals("", obj.url);
		Assert.equals("", obj.statusText);
		Assert.equals("", obj.size);
		var obj2:Dynamic = INI.getInstance().getModuleUrl("task");
		Assert.notNull(obj2);
		Assert.equals("", obj2.url);
	}

	// INI.as:69/:71（data==null → 取值体不执行，`new Object()` 空对象直通
	// ——三键不存在而非空串）
	public function test_getModuleUrl_null_data_returns_empty_object() {
		var ini = INI.getInstance();
		ini.data = null;
		var obj:Dynamic = ini.getModuleUrl("main");
		Assert.notNull(obj);
		Assert.equals(0, Reflect.fields(obj).length);
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== getHost（INI.as:50-58）=====

	// INI.as:53-55（security.@host）← mc_main.php:18 host="127.0.0.1"
	public function test_getHost_returns_security_host() {
		Assert.equals("127.0.0.1", INI.getInstance().getHost());
	}

	// INI.as:52（data==null → `_loc1_=""` 初值直通）
	public function test_getHost_null_data_returns_empty() {
		var ini = INI.getInstance();
		ini.data = null;
		Assert.equals("", ini.getHost());
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== getCommonUrl（INI.as:82-94）=====

	// INI.as:85-87（postUrl.@common）——mc_main.php:7 的 postUrl 只有
	// commonFarm/commonNc 等六个 url 形属性，**没有 common 属性** → 空串
	// （配 INI.as:89-91 的 trace("请求地址出错") 死配置支——部署即如此）
	public function test_getCommonUrl_mc_main_has_no_common_attr_returns_empty() {
		Assert.equals("", INI.getInstance().getCommonUrl());
	}

	// INI.as:85-87 正路径：属性在册时原值直通。测试体内经 Xml 节点 .set()
	// 增补 common 属性——mc_main 真实配置无此属性（见上条），正路径输入
	// 只能合成；值串是测试判别记号，行为出处是 INI.as 的查询路径本身
	public function test_getCommonUrl_attr_present_passes_through() {
		var xml = Xml.parse(FIXTURE);
		for (e in xml.firstElement().elementsNamed("postUrl")) {
			e.set("common", "http://test.invalid/common?mod=");
		}
		INI.getInstance().data = xml;
		Assert.equals("http://test.invalid/common?mod=", INI.getInstance().getCommonUrl());
	}

	// INI.as:85（data==null → `_loc1_=""` 初值直通）
	public function test_getCommonUrl_null_data_returns_empty() {
		var ini = INI.getInstance();
		ini.data = null;
		Assert.equals("", ini.getCommonUrl());
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== loadingUrl（INI.as:141-153）=====

	// INI.as:144-146（loading.@url）——mc_main.php 全文无 loading 元素
	// （fixture 头注；农场链 nc_main.php:7 才有 `<loading url=...>`，
	// 牧场链的加载条地址走 flashvar loadingUrl 经 LocalData.parameters，
	// mc.htm:42）→ 空串
	public function test_loadingUrl_mc_main_has_no_loading_element_returns_empty() {
		Assert.equals("", INI.getInstance().loadingUrl());
	}

	// INI.as:144-146 正路径：loading 元素在册时 @url 直通（合成输入，
	// 理由同 getCommonUrl 正路径）
	public function test_loadingUrl_element_present_passes_through() {
		var xml = Xml.parse(FIXTURE);
		var loading = Xml.createElement("loading");
		loading.set("url", BASE + "/module/loading2_v_3.swf");
		xml.firstElement().addChild(loading);
		INI.getInstance().data = xml;
		Assert.equals(BASE + "/module/loading2_v_3.swf", INI.getInstance().loadingUrl());
	}

	// INI.as:144（data==null → `_loc1_=""` 初值直通）
	public function test_loadingUrl_null_data_returns_empty() {
		var ini = INI.getInstance();
		ini.data = null;
		Assert.equals("", ini.loadingUrl());
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== getMaterialTip（INI.as:155-170）=====

	// INI.as:160-162（submodule.module.(@name==X).@tip）——mc_main.php 全文
	// 无 submodule 元素（fixture 头注；magicalBaby 等是按名 module 的
	// 平铺元素不是 submodule 容器）→ 空串
	public function test_getMaterialTip_mc_main_has_no_submodule_returns_empty() {
		Assert.equals("", INI.getInstance().getMaterialTip("magicalBaby"));
	}

	// INI.as:160-162 正路径：submodule 容器在册时按名取 @tip（合成输入，
	// 理由同 getCommonUrl 正路径；容器结构照抄 INI.as 查询路径的层级
	// submodule/module）
	public function test_getMaterialTip_submodule_present_passes_through() {
		var xml = Xml.parse(FIXTURE);
		var submodule = Xml.createElement("submodule");
		var module = Xml.createElement("module");
		module.set("name", "magicalBaby");
		module.set("tip", "神奇宝宝大抽奖");
		submodule.addChild(module);
		xml.firstElement().addChild(submodule);
		INI.getInstance().data = xml;
		Assert.equals("神奇宝宝大抽奖", INI.getInstance().getMaterialTip("magicalBaby"));
		// 查无此名 → 空串（同一查询的谓词过滤侧）
		Assert.equals("", INI.getInstance().getMaterialTip("nope"));
	}

	// INI.as:160（data==null → `resultStr=""` 初值直通）
	public function test_getMaterialTip_null_data_returns_empty() {
		var ini = INI.getInstance();
		ini.data = null;
		Assert.equals("", ini.getMaterialTip("magicalBaby"));
		ini.data = Xml.parse(FIXTURE);
	}

	// ===== getPostUrl（INI.as:30-48）=====

	// issue #512 指定验收（条款原文）：getPostUrl 的 mode / xymode 分支。
	// INI.as:34-43——mode=="qzone" || xymode=="" → postUrl.@url，否则
	// @url_pengyou。mc_main.php:7 的 url 与 url_pengyou **同值**，分支
	// 在生产读不出差别——测试体内把 url_pengyou 改成判别样（URL 尾部
	// "_pengyou"）以观测分流；改写语义出处是分支条件本身。
	function pengyouMarkedXml():Xml {
		var xml = Xml.parse(FIXTURE);
		for (e in xml.firstElement().elementsNamed("postUrl")) {
			e.set("url_pengyou", e.get("url_pengyou") + "_pengyou");
		}
		return xml;
	}

	public function test_getPostUrl_qzone_and_empty_xymode_read_url() {
		INI.getInstance().data = pengyouMarkedXml();
		// mode=="qzone"（xymode 非空时 mode 优先——INI.as:35 的 || 左支先行）
		LocalData.mode = "qzone";
		LocalData.xymode = "qq.com";
		Assert.equals(BASE + "/mymc.php?mod=", INI.getInstance().getPostUrl());
		// xymode==""（mode 任意——else 链的 xymode 空串支同走 @url）
		LocalData.mode = "";
		LocalData.xymode = "";
		Assert.equals(BASE + "/mymc.php?mod=", INI.getInstance().getPostUrl());
	}

	public function test_getPostUrl_xiaoyou_branch_reads_url_pengyou() {
		INI.getInstance().data = pengyouMarkedXml();
		// mode!="qzone" 且 xymode!="" → @url_pengyou。xymode 的实战形态
		// 是 "qq.com"（Master2 GetCropID.as:328/:350 等同款条件的比较值）
		LocalData.mode = "";
		LocalData.xymode = "qq.com";
		Assert.equals(BASE + "/mymc.php?mod=_pengyou", INI.getInstance().getPostUrl());
	}

	// 生产形态：url 与 url_pengyou 同值（mc_main.php:7）→ 分支不可观测
	// 但结果必须是同一个 mymc.php 基址（fixture 未改写，两链各测一次）
	public function test_getPostUrl_production_shape_same_value_both_branches() {
		LocalData.mode = "qzone";
		LocalData.xymode = "";
		Assert.equals(BASE + "/mymc.php?mod=", INI.getInstance().getPostUrl());
		LocalData.mode = "";
		LocalData.xymode = "qq.com";
		Assert.equals(BASE + "/mymc.php?mod=", INI.getInstance().getPostUrl());
	}

	// INI.as:32-46（data==null → `_loc1_=""` 初值直通；
	// `if(_loc1_ == ""){}` 是 INI.as:44-46 的原文空分支——无语义）
	public function test_getPostUrl_null_data_returns_empty() {
		var ini = INI.getInstance();
		ini.data = null;
		Assert.equals("", ini.getPostUrl());
		ini.data = Xml.parse(FIXTURE);
	}
}
