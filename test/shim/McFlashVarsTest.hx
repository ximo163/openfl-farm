package shim;

import utest.Assert;

/**
 * shim.McFlashVars 纯逻辑（issue #513 write-tests，对 not-implemented stub
 * 失败）：牧场宿主页 FLASH_VARS 渲染的三个受测面——①每次 create() 给出
 * 全新对象，改一个不影响另一个（issue #513 硬约束「牧场启动不得改动农场
 * 的参数对象」的前提：对象是新的，去尾缀复制（FarmWorld.as:319-327）写
 * 进谁都不伤别人）；②39 键全表逐键对拍（37 个 mc.htm 字面量键 + mode/
 * pageDomain 两项页面尾动态注入）；③农场 flashvar（nc.htm / shim.FlashVars）
 * 专有键一个不出现——农牧两链同进程共存的键面不串。
 *
 * 期望值出处：字面量键 = mc.htm:31-70
 * （legacy/deploy/QFarmFlash/source/core/view/qf_default/mc.htm；:43-44 的
 * mill/millLimitYDLevel 是注释对、不成键，:55 的 millLimitYDLevel 单独成键）。
 * 模板变量渲染值（容器内 php 逐个核实）：
 * - {:$xml} = "xml.php?mod="：common.php:69 的 gzipcompress==1 分支；部署配置
 *   source/4uchome/qqfarm/core/config/_qsc.php:16 取 1，build.sh:39 把该树
 *   rsync 进 www/home/qqfarm——原部署即此分支
 * - {$_QSC['mc_version']} = "1"（_qsc.php:17）→ 配置模块名 "mc_main1"
 *   （农场链 load_main 不带版本位，农牧两链模块名不同——shim.McFlashVars
 *   类头同注）
 * - {:FARM_DAY} = 20120905（common.php:8-9，'7.0 Final Build 20120905.1700'
 *   的 substr(16,8)）
 * - {:$animalConfig} = 145（common.php:93）：动物配置是静态 xml
 *   （source/core/module/mc/xml/animal_v_145.xml），不是 xml.php 动态端
 * mode/pageDomain（mc.htm:72-73 两行）是本仓 shim 决策（// issue #513）：
 * mode 独立页面不在 QZone 宿主取 "2"、pageDomain 非 html5 目标无页面概念
 * 取 ""——与农场侧 shim.FlashVars.hx:110/:137-143 的同款决策一致。
 */
class McFlashVarsTest {
	public function new() {}

	// mc.htm:32-70 的 37 个字面量键（渲染值）+ :72-73 的 mode/pageDomain
	// = 39 键全表。期望侧独立成表、逐键对拍（不借用被测对象的任何内容）
	static function expectedVars():Dynamic {
		return {
			// :32-33（{:$xml}mc_main{mc_version}_{FARM_DAY}.xml 的渲染）
			"config_url_qz": "xml.php?mod=mc_main1_20120905.xml",
			"config_url_xy": "xml.php?mod=mc_main1_20120905.xml",
			// :34-35
			"cardConfig_url_qz": "xml.php?mod=mc_card_20120905.xml",
			"cardConfig_url_xy": "xml.php?mod=mc_card_20120905.xml",
			// :36-39
			"pasture_friend_list_mod_qz": "1000",
			"pasture_friend_list_mod_xy": "1000",
			"pasture_friend_list_qz": "1001-1002",
			"pasture_friend_list_xy": "1001-1002",
			// :40-42
			"resolve_url": "",
			"snowslide": "3",
			"loadingUrl": "module/loading2_v_3.swf",
			// :45-48
			"pasture_enter": "1000",
			"pasture_enter_mod": "1000",
			"pasture_steal": "1000",
			"pasture_steal_mod": "1000",
			// :49-54
			"pasture_steal_tips": "",
			"pasture_friend_list_tips": "",
			"pasture_enter_tips": "为保证更加稳定的服务，系统正在进行分号段数据维护。在此时间段系统将暂时关闭牧场以保护您的数据安全。感谢您的理解与支持！",
			"index_tips": "系统维护中，请耐心等待。",
			"steal_tips_2": "系统维护中，暂时不能摘取，请稍后再试。",
			"friend_list_tips_2": "系统维护中，暂时不能查看好友信息，请稍后再试。",
			// :55（:44 注释对里的同名键不复活，本行才是活的）
			"millLimitYDLevel": "1",
			// :56-62
			"qixiPrepareTime": "2010-9-19 00:00:00",
			"qixiBeginTime": "2010-9-19 23:35:00",
			"qixiEndTime": "2010-9-26 00:05:00",
			"missionPrepareTime": "2010-9-8 02:00:00",
			"missionAutumnBeginTime": "2010-9-20 00:00:00",
			"missionNationalBeginTime": "2010-9-26 00:00:00",
			"missionEndTime": "2010-10-9 00:10:00",
			// :63
			"filterUrl": "http://qbar.qq.com/application/r/?839782",
			// :64-65（静态动物配置路径，不进 xml.php）
			"animalConfig_url_qz": "module/mc/xml/animal_v_145.xml",
			"animalConfig_url_xy": "module/mc/xml/animal_v_145.xml",
			// :66-70
			"addon": "",
			"useflag": "11111111",
			"usercheck": "",
			"app_status_bitmap": "000000000000000f",
			"app_request_num": "0",
			// :72（// issue #513：非 QZone 宿主取 "2"）
			"mode": "2",
			// :73（// issue #513：非 html5 目标取 ""）
			"pageDomain": ""
		};
	}

	// issue #513 指定验收「McFlashVars 每次给出独立对象」：两次 create 是
	// 两个引用，改一个另一个不动（去尾缀复制只写自己那份），键数恒定。
	public function test_create_returns_independent_object_each_call() {
		var a:Dynamic = McFlashVars.create();
		var b:Dynamic = McFlashVars.create();
		Assert.notNull(a);
		Assert.notNull(b);
		// 匿名对象按引用判等——两次调用必须是两个不同的对象
		Assert.isFalse(a == b, "两次 create() 不得返回同一引用");
		var fieldsA = Reflect.fields(a);
		var fieldsB = Reflect.fields(b);
		Assert.equals(fieldsA.length, fieldsB.length, "键数逐次一致");
		// 改 a 不许影响 b（issue #513：一个键也不写别人的对象）
		Reflect.setField(a, "mode", "sentinel");
		Reflect.setField(a, "resolve_url", "sentinel");
		Assert.equals("2", Reflect.field(b, "mode"), "mc.htm:72 的渲染值不被旁例改写");
		Assert.equals("", Reflect.field(b, "resolve_url"), "mc.htm:40 的字面量不被旁例改写");
		Assert.equals("sentinel", Reflect.field(a, "mode"), "改写只落在自己那份上");
		// 第三次：仍是新对象、仍是 39 键
		var c:Dynamic = McFlashVars.create();
		Assert.isFalse(a == c);
		Assert.equals(39, Reflect.fields(c).length, "37 字面量键 + mode + pageDomain");
	}

	// issue #513 指定验收「关键键值正确」：39 键全表逐键对拍（双向——期望表
	// 里每个键都在、值相等；create() 的键不超出期望表）
	public function test_full_key_table_matches_mc_htm_literal() {
		var expected:Dynamic = expectedVars();
		var actual:Dynamic = McFlashVars.create();
		Assert.equals(39, Reflect.fields(actual).length, "37 字面量键 + mode + pageDomain = 39");
		for (key in Reflect.fields(expected)) {
			Assert.equals(Reflect.field(expected, key), Reflect.field(actual, key),
				"键 " + key + " 的渲染值（mc.htm 字面量/渲染规则见类头出处）");
		}
		// 反向：create() 不得自带期望表之外的键
		for (key in Reflect.fields(actual)) {
			Assert.isTrue(Reflect.hasField(expected, key), "多余键 " + key + "（mc.htm:31-73 之外）");
		}
	}

	// 农场宿主页（nc.htm，shim.FlashVars.hx:35-108 同表）专有键一个不出现：
	// 农牧两链在本仓同进程共存，键面串了就是 McFlashVars 抄错了宿主页。
	// 各键出处（FlashVars.hx 行号 = nc.htm 键位）：
	// - hmv2level（:36，农场专属等级位）；config_url/config_data/config_addon
	//  （:101-103，农场链的不带尾缀配置三件——牧场只有 _qz/_xy 尾缀对）
	// - mill（:74）——mc.htm:43 是注释对，牧场无此键
	// - uinMode（:68）、domian_qz/domian_xy（:82-83）、enter_into_mod/
	//   enter_into（:97-98）——nc.htm 的农场措辞键位，mc.htm 用 pasture_*
	// - friend_list_mod_qz（:85）——农场名；牧场名是
	//   pasture_friend_list_mod_qz（mc.htm:36）
	public function test_no_farm_only_keys_leak_into_pasture_vars() {
		var vars:Dynamic = McFlashVars.create();
		var farmOnlyKeys:Array<String> = [
			"hmv2level", "config_url", "config_data", "config_addon", "mill",
			"uinMode", "domian_qz", "domian_xy", "enter_into_mod", "enter_into",
			"friend_list_mod_qz"
		];
		for (key in farmOnlyKeys) {
			Assert.isFalse(Reflect.hasField(vars, key), "农场专有键 " + key + " 不得出现在牧场 vars");
		}
		// 对照面：牧场的对应键在（mc.htm:36 的牧场措辞），键名差一字就是两套
		Assert.equals("1000", Reflect.field(vars, "pasture_friend_list_mod_qz"), "mc.htm:36");
	}
}
