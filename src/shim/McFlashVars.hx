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
		throw new openfl.errors.Error("not implemented");
	}
}
