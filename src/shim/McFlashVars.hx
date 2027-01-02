package shim;

/**
 * 宿主页面 shim（牧场侧，issue #513）：mcloader_v_53.swf 在原部署里由
 * mc.htm 嵌入，openfl 不解析宿主页 flashvar（stage.loaderInfo.parameters
 * 恒为空对象），这里按原版牧场宿主页渲染 FLASH_VARS。与 shim.FlashVars
 * （农场侧）的分工：那边 inject 把 nc.htm 的字面量写进 loaderInfo
 * .parameters（农场启动链照原版从 stage.loaderInfo.parameters 读）；本类
 * create() 返回**全新对象**，一个键也不写农场的参数对象——issue #513 的
 * 硬约束：牧场启动不得改动农场的参数对象，FarmWorld 构造器的参数读取
 * 一行（原 :77 `parameters = this.stage.loaderInfo.parameters`）改读
 * 本方法（PORT-NOTE 落 FarmWorld.hx），断言面见 test/FarmWorldTest.hx。
 *
 * 渲染规则（mc.htm:31-73 的 FLASH_VARS 字面量 + 两行动态注入，模板变量
 * 已用容器内 php 逐个核实）：
 * - {:$xml} → "xml.php?mod="（common.php:69 的 gzipcompress==1 分支；
 *   部署配置 source/4uchome/qqfarm/core/config/_qsc.php:16 取 1——
 *   build.sh:39 把该树 rsync 进 www/home/qqfarm，原部署即此分支）
 * - 模块名版本位 {$_QSC['mc_version']} → "1"（同 _qsc.php:17）：牧场链
 *   的配置模块名拼成 "mc_main1"（农场链 load_main 不带版本位，两链不同）
 * - {:FARM_DAY} → 20120905（common.php:8-9，'7.0 Final Build
 *   20120905.1700' 的 substr(16,8)）
 * - {:$animalConfig} → 145（common.php:93）：动物配置是静态 xml
 *   （source/core/module/mc/xml/animal_v_145.xml），不是 xml.php 动态端
 * - mode（mc.htm:72）：SwfAppLib.platform.isQzone ? 1 : 2——独立页面不在
 *   QZone 宿主，取 "2"（shim.FlashVars.hx:20-22 的同款决策）
 * - pageDomain（mc.htm:73）：document.domain——非 html5 目标无页面概念
 *   取空串（shim.FlashVars.hx:137-143 同款）
 * - android 分支（issue #513）：真机无宿主页无同源站点，四个
 *   xml.php?mod= 相对地址（config_url_qz/xy、cardConfig_url_qz/xy）按
 *   FlashVars 的 android 分支同款改写为局域网后端绝对地址
 *   （AndroidBackend.resolveBase/rebase）；loadingUrl 与
 *   animalConfig_url_*（静态资产路径）不改写——同 FlashVars 对
 *   loadingUrl 的处理，资产在真机走构建期入库的资产库。
 */
class McFlashVars {
	public static function create():Dynamic {
		// mc.htm:31-71 的 FLASH_VARS 字面量逐键照抄（37 键，模板串按类头注释
		// 的渲染规则落值；:43-44 的 mill/millLimitYDLevel 是注释对、不成键，
		// :55 的 millLimitYDLevel 才是活键——原文如此）。每次调用走一遍字面量
		// 构造，天然全新对象（issue #513 硬约束的前提）
		var vars:Dynamic = {
			// :32-33（{:$xml}mc_main{mc_version}_{FARM_DAY}.xml 的渲染：
			// "xml.php?mod=" + "mc_main" + "1" + "_20120905" + ".xml"）
			"config_url_qz": "xml.php?mod=mc_main1_20120905.xml",
			"config_url_xy": "xml.php?mod=mc_main1_20120905.xml",
			// :34-35（{:$xml}mc_card_{FARM_DAY}.xml——cardConfig 无版本位，
			// 与 config 的 mc_main{mc_version} 不同，原文如此）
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
			// :55（:43-44 注释对里的 mill/millLimitYDLevel 不复活，本行才是活的）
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
			// :64-65（{:$animalConfig}=145 的渲染；静态 xml 路径，不进 xml.php）
			"animalConfig_url_qz": "module/mc/xml/animal_v_145.xml",
			"animalConfig_url_xy": "module/mc/xml/animal_v_145.xml",
			// :66-70
			"addon": "",
			"useflag": "11111111",
			"usercheck": "",
			"app_status_bitmap": "000000000000000f",
			"app_request_num": "0"
		};
		// mc.htm:72-73 的动态注入
		Reflect.setField(vars, "mode", "2");
		Reflect.setField(vars, "pageDomain", pageDomain());

		// android 真机侧接线（类头注）：只有四个 xml.php?mod= 相对地址改写成
		// 局域网后端绝对地址；与 FlashVars 的 android 分支不同——那边把
		// resolveBase 结果写回 BACKEND_VAR 让 Settings 成为基址唯一来源，
		// 这边 create() 不写参数对象、无处可写，也不写：_intURL 只进
		// URLLoader 一次（loadIniXML），基址不落 flashvar 表。静态资产路径
		//（loadingUrl/animalConfig_url_*）不走 rebase（rebase 契约只动相对
		// *.php）
		#if android
		var backend:String = AndroidBackend.resolveBase(null);
		Reflect.setField(vars, "config_url_qz", AndroidBackend.rebase(backend, Reflect.field(vars, "config_url_qz")));
		Reflect.setField(vars, "config_url_xy", AndroidBackend.rebase(backend, Reflect.field(vars, "config_url_xy")));
		Reflect.setField(vars, "cardConfig_url_qz", AndroidBackend.rebase(backend, Reflect.field(vars, "cardConfig_url_qz")));
		Reflect.setField(vars, "cardConfig_url_xy", AndroidBackend.rebase(backend, Reflect.field(vars, "cardConfig_url_xy")));
		#end

		return vars;
	}

	// mc.htm:73：document.domain = 不带端口的页面 hostname；非 html5 目标
	// 没有页面概念，取空串（shim.FlashVars.pageDomain 同款）
	static function pageDomain():String {
		#if html5
		return js.Browser.location.hostname;
		#else
		return "";
		#end
	}
}
