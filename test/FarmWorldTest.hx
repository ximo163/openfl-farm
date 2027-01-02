package;

import com.qzone.qfa.data.Resource;
import com.qzone.qfa.events.LoaderEvent;
import common.INI;
import common.LocalData;
import common.view.Loading;
import openfl.display.DisplayObject;
import openfl.display.LoaderInfo;
import openfl.events.Event;
import openfl.events.EventDispatcher;
import openfl.events.IOErrorEvent;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.utils.Dictionary;
import shim.FlashVars;
import shim.McFlashVars;
import utest.Assert;

/**
 * FarmWorld（mcloader_v_53 文档类）启动链纯逻辑（issue #513 write-tests，
 * 对 not-implemented stub 失败）。受测面是 issue #513 测试条款的四件：
 * ①changeParamters 两种 mode 的键复制（mode=="1" → Version.QZONE + _qz
 * 尾缀，否则 Version 无名常量 + _xy 尾缀；去尾缀复制只写 param1）；
 * ②执行后农场的参数对象内容不变（issue #513 硬约束：农牧两链在本仓同
 * 进程共存，牧场启动不得动农场参数对象——农场对象走 FlashVars.inject
 * 真通道建（#3 已译），逐键对拍）；
 * ③loadXMLComp 的素材表（动物配置 splice 到素材首位 + 其后与 INI 配置
 * 序一致）与 completeHandler tXML 的 animals 合并（合并后 INI 里能取到）；
 * ④三种出错路径各派发一次 LOAD_ERROR（loadIOError / showTimeoutError /
 * myLoaderIoError；派发是 issue #513 指定的登记型偏差，原版无派发——
 * 事件名出处 // issue #513）。
 *
 * 出处：legacy/decompiled/mcloader_v_53/scripts/FarmWorld.as（行号逐断言
 * 标注；qfa 管理族按 spec/modules/pasture-boot.json 的落包分账——src 落
 * com.qzone.qfa.events.LoaderEvent / com.qzone.qfa.data.Resource，notes 9）。
 * mc.htm 字面量与渲染值见 src/shim/McFlashVars.hx 类头与 test/shim/
 * McFlashVarsTest.hx；INI 配置值 = test/fixtures/mc-main.xml（INITest 同源，
 * 按 mc_main.php 原样生成，顶层元素 26 个、无 animals——元素名清单从
 * fixture 内容数得，animal fixture 头注亦记 mc_main 无 animals）；动物配置 =
 * test/fixtures/animal-v145.xml（原文件 273309 字节 / 300 只的逐字摘录
 * 样本，结构事实见其头注）。
 *
 * 驱动形态（UserChangingBarTest/GameGuideTest 先例）：Type.createEmptyInstance
 * 绕过构造器——真构造器读 stage/ExternalInterface/JSProxy（:77/:100-103/
 * :345-357），不进纯逻辑单测；受测产物由 helper 直钉。两个 openfl 既知坑：
 * - addChild 通道：openfl DisplayObjectContainer.__children 只在构造器
 *   初始化，createEmptyInstance 跳过 → makeEmptyWorld 先补空数组
 *   （loadXMLComp :123 / myLoaderIoError :294 的 addChild 才不空引用——
 *   /tmp 探针实证）。
 * - 字段初始化器同样被跳过：无行内初值的位按原文终态钉（entry :330-335
 *   的 swfVersion=""、:57 materialIndex=0、:170 _loadStartTime）。
 *
 * 环境稳定度：LocalData 静态位与 INI 单例进程级共享——setup 存档 + 注入、
 * teardown 复位（INITest 同款）；:175 arm 的 30s 超时计时器（shim.As3.
 * setTimeout 真计时器）在同步 eval 测试里永不触发、进程随 main 退出
 * （/tmp 探针实证）。
 */
@:access(FarmWorld)
@:access(common.view.Loading)
@:access(common.INI)
class FarmWorldTest {
	// INITest 同源 fixture（配置值出处头注见 test/fixtures/mc-main.xml）
	static var MAIN_FIXTURE:String = sys.io.File.getContent("test/fixtures/mc-main.xml");

	// 动物配置 fixture：原文件 module/mc/xml/animal_v_145.xml 的逐字摘录
	// （结构事实见头注：根 <main> 顶层恰 <animals>+<warehouse>、首只
	// id=1673 name="10后圣代  " 两空格尾、末只 id=1497）
	static var ANIMAL_FIXTURE:String = sys.io.File.getContent("test/fixtures/animal-v145.xml");

	static var BASE:String = "http://appimg.qq.com/mc";

	var savedMode:String;
	var savedXymode:String;
	var savedAnimalConfig:String;
	var savedCardMaterialConfig:String;
	var savedParameters:Dynamic;

	public function new() {}

	public function setup() {
		savedMode = LocalData.mode;
		savedXymode = LocalData.xymode;
		savedAnimalConfig = LocalData.animalConfig;
		savedCardMaterialConfig = LocalData.cardMaterialConfig;
		savedParameters = LocalData.parameters;
		// INI 单例进程级共享（INITest 同款）：本类 setup 直注 fixture，
		// 不依赖 addCase 顺序
		INI.getInstance().data = Xml.parse(MAIN_FIXTURE);
		// Loading ctor :82 读 LocalData.parameters.loadingUrl——钉农场启动
		// 链终态的农场参数对象（FlashVars.inject 真通道 #3 已译；农场
		// flashvar 无 appImgPrefix 键 → Loading/FarmWorld 的前缀改写不触发）
		LocalData.parameters = makeFarmObject();
	}

	public function teardown() {
		LocalData.mode = savedMode;
		LocalData.xymode = savedXymode;
		LocalData.animalConfig = savedAnimalConfig;
		LocalData.cardMaterialConfig = savedCardMaterialConfig;
		LocalData.parameters = savedParameters;
		// 合并用例改了 INI.data（appendChild）——复位干净 fixture
		INI.getInstance().data = Xml.parse(MAIN_FIXTURE);
	}

	// ===== 农场参数对象（受测基线）=====

	// #3 已译的真通道：LoaderInfo.create + FlashVars.inject——农场启动链
	// 终态 parameters 的内容与键面
	function makeFarmObject():Dynamic {
		var li = LoaderInfo.create(null);
		FlashVars.inject(li);
		return li.parameters;
	}

	// ===== 驱动骨架 =====

	// 空实例 + addChild 通道预置（__children 是 openfl 内部位，Reflection
	// 补空数组——见类头既知坑注）
	function makeEmptyWorld():FarmWorld {
		var fw = Type.createEmptyInstance(FarmWorld);
		Reflect.setField(fw, "__children", new Array<DisplayObject>());
		return fw;
	}

	// 出错路径受测实例：ctor 产物直钉（:104 _resolveUrl/:122 loadingBar/
	// :170 _loadStartTime——createEmptyInstance 拿不到，按原文终态）
	function makeErrorWorld():FarmWorld {
		var fw = makeEmptyWorld();
		fw.loadingBar = new Loading();
		// mc.htm:40 resolve_url="" 经 ctor :104 的终态
		fw._resolveUrl = "";
		// :51 行内初值复位
		fw._error = false;
		// completeHandler :223/:246/:256 读——钉 0
		fw._loadStartTime = 0;
		return fw;
	}

	// 启动链驱动实例：loadXMLComp 全推。事件走真 EventDispatcher 派发
	// （target 落位——:121 读 param1.target.data，直传 new Event() 的
	// target 是 null），data 是 FakeIniTarget 的公共字段（生产里是
	// URLLoader 的 data）
	function makeDrivenWorld():FarmWorld {
		var fw = makeEmptyWorld();
		// entry() :330-335 的位（createEmptyInstance 不跑字段初始化器）
		fw.swfVersion = "";
		fw.materialIndex = 0;
		fw.loadedInfo = [];
		// changeParamters :306/:314 的产物（mc.htm:64-65 渲染值）
		LocalData.animalConfig = "module/mc/xml/animal_v_145.xml";
		var src = new FakeIniTarget(MAIN_FIXTURE);
		src.addEventListener(Event.COMPLETE, fw.loadXMLComp);
		src.dispatchEvent(new Event(Event.COMPLETE));
		return fw;
	}

	// ctor :89-99 拷贝循环 else 支的形状：mc 键装进 _flashVars（:49
	// Dictionary → openfl 同名类）。changeParamters 只读六个尾缀键
	// （:306-308/:314-316），mode/useflag 等同名静态位的路由细节不影响
	// 本驱动
	function dictOf(vars:Dynamic):Dictionary<String, Dynamic> {
		var dict = new Dictionary<String, Dynamic>();
		for (key in Reflect.fields(vars)) {
			dict[key] = Reflect.field(vars, key);
		}
		return dict;
	}

	// LOAD_ERROR 派发计数（issue #513 的登记型偏差断言面）
	function countListener(fw:FarmWorld, counter:Array<Int>):Void {
		fw.addEventListener(FarmWorld.LOAD_ERROR, function(_:Event) {
			counter[0]++;
		});
	}

	// ===== ①changeParamters 两种 mode =====

	// FarmWorld.as:303-309：mode=="1" → LocalData.mode=Version.QZONE
	//（Version.as:14）、animalConfig/cardMaterialConfig/_intURL 从 _flashVars
	// 取 _qz 位；:309 尾缀 "_qz"。:319-327 去尾缀复制只写 param1、原尾缀键
	// 保留。_xy 位值用判别样（生产 _qz/_xy 同模板渲染同值，mc.htm:32-33——
	// 判别样只为观测分流取值，INITest 的 url_pengyou 判别样同法）
	public function test_changeParamters_mode1_routes_qz_and_copies_desuffixed_keys() {
		var fw = makeEmptyWorld();
		var vars:Dynamic = {
			"config_url_qz": "xml.php?mod=mc_main1_20120905.xml",
			"config_url_xy": "SENTINEL_xy_config",
			"cardConfig_url_qz": "xml.php?mod=mc_card_20120905.xml",
			"cardConfig_url_xy": "SENTINEL_xy_card",
			"animalConfig_url_qz": "module/mc/xml/animal_v_145.xml",
			"animalConfig_url_xy": "SENTINEL_xy_animal",
			"millLimitYDLevel": "1",
			"mode": "1"
		};
		fw._flashVars = dictOf(vars);
		// mc.htm:72 的 QZone 宿主形态经 ctor 拷贝（:89-99）写进 LocalData.mode
		LocalData.mode = "1";
		fw.changeParamters(vars);
		// :305（Version.as:14）
		Assert.equals("qzone", LocalData.mode);
		// :306-308 从 _flashVars 取 _qz 三件（渲染值出处 mc.htm:32/:34/:64）
		Assert.equals("module/mc/xml/animal_v_145.xml", LocalData.animalConfig);
		Assert.equals("xml.php?mod=mc_card_20120905.xml", LocalData.cardMaterialConfig);
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", fw._intURL);
		// :321-325 去尾缀复制取 _qz 位（判别样必须不出现——分流取值的证据）
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", Reflect.field(vars, "config_url"));
		Assert.equals("xml.php?mod=mc_card_20120905.xml", Reflect.field(vars, "cardConfig_url"));
		Assert.equals("module/mc/xml/animal_v_145.xml", Reflect.field(vars, "animalConfig_url"));
		// :325 只复制不删——原尾缀键保留
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", Reflect.field(vars, "config_url_qz"));
		Assert.equals("SENTINEL_xy_config", Reflect.field(vars, "config_url_xy"), "_xy 键原样保留、不参与 _qz 分支复制");
		// :321 尾三位不是 _qz 的键不复制（mc.htm:55/:72 的无尾缀键）
		Assert.equals("1", Reflect.field(vars, "millLimitYDLevel"));
		Assert.equals("1", Reflect.field(vars, "mode"));
		Assert.equals(11, Reflect.fields(vars).length, "8 原键 + 3 去尾缀新键");
	}

	// FarmWorld.as:311-317：else 支 → LocalData.mode=Version 无名常量
	//（FFDec 丢名，ABC 值 ""，Version.as:12——implement 补常量的行为面）、
	// 三件从 _flashVars 取 _xy 位、尾缀 "_xy"
	public function test_changeParamters_mode2_routes_xy_and_copies_desuffixed_keys() {
		var fw = makeEmptyWorld();
		var vars:Dynamic = {
			"config_url_qz": "SENTINEL_qz_config",
			"config_url_xy": "xml.php?mod=mc_main1_20120905.xml",
			"cardConfig_url_qz": "SENTINEL_qz_card",
			"cardConfig_url_xy": "xml.php?mod=mc_card_20120905.xml",
			"animalConfig_url_qz": "SENTINEL_qz_animal",
			"animalConfig_url_xy": "module/mc/xml/animal_v_145.xml",
			"millLimitYDLevel": "1",
			"mode": "2"
		};
		fw._flashVars = dictOf(vars);
		// mc.htm:72 独立页面（isQzone=false）形态
		LocalData.mode = "2";
		fw.changeParamters(vars);
		// :313（Version.as:12 无名常量的值 ""）
		Assert.equals("", LocalData.mode);
		// :314-316 从 _flashVars 取 _xy 三件
		Assert.equals("module/mc/xml/animal_v_145.xml", LocalData.animalConfig);
		Assert.equals("xml.php?mod=mc_card_20120905.xml", LocalData.cardMaterialConfig);
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", fw._intURL);
		// :321-325 去尾缀复制取 _xy 位
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", Reflect.field(vars, "config_url"));
		Assert.equals("xml.php?mod=mc_card_20120905.xml", Reflect.field(vars, "cardConfig_url"));
		Assert.equals("module/mc/xml/animal_v_145.xml", Reflect.field(vars, "animalConfig_url"));
		// :325 只复制不删
		Assert.equals("SENTINEL_qz_config", Reflect.field(vars, "config_url_qz"), "_qz 键原样保留、不参与 _xy 分支复制");
		Assert.equals(11, Reflect.fields(vars).length, "8 原键 + 3 去尾缀新键");
	}

	// issue #513 指定验收（条款原文「执行后农场的参数对象内容不变」）：
	// 牧场 changeParamters 全推（param1 = shim.McFlashVars.create() 的真
	// 渲染对象），农场参数对象逐键对拍不变——去尾缀复制落在牧场对象上、
	// 牧场专有键不串进农场对象
	public function test_changeParamters_leaves_farm_parameter_object_untouched() {
		var farmObj = makeFarmObject();
		var beforeKeys:Array<String> = Reflect.fields(farmObj);
		var before:Map<String, String> = new Map<String, String>();
		for (key in beforeKeys) {
			before.set(key, Std.string(Reflect.field(farmObj, key)));
		}
		// 农场启动链终态位（Settings 等从 LocalData.parameters 读）
		LocalData.parameters = farmObj;
		var fw = makeEmptyWorld();
		var mcVars:Dynamic = McFlashVars.create();
		fw._flashVars = dictOf(mcVars);
		LocalData.mode = "2";
		fw.changeParamters(mcVars);
		// 农场对象逐键不变（键数、每键值、无新键）
		var afterKeys:Array<String> = Reflect.fields(farmObj);
		Assert.equals(beforeKeys.length, afterKeys.length, "农场参数对象键数不变");
		for (key in afterKeys) {
			Assert.isTrue(before.exists(key), "农场对象不得多出键 " + key);
			Assert.equals(before.get(key), Std.string(Reflect.field(farmObj, key)), "农场键 " + key + " 的值不变");
		}
		// 农场关键位抽查（值出处 = nc.htm 字面量，src/shim/FlashVars.hx:101/:64）
		Assert.equals("xml.php?mod=load_main_v_20120905.xml", Reflect.field(farmObj, "config_url"), "农场链配置地址不动");
		Assert.equals("", Reflect.field(farmObj, "config_url_qz"), "农场字面量空串键位不动");
		// 去尾缀复制落在牧场对象上（mc.htm:32/:34/:64 的渲染值）
		Assert.equals("xml.php?mod=mc_main1_20120905.xml", Reflect.field(mcVars, "config_url"));
		Assert.equals("xml.php?mod=mc_card_20120905.xml", Reflect.field(mcVars, "cardConfig_url"));
		Assert.equals("module/mc/xml/animal_v_145.xml", Reflect.field(mcVars, "animalConfig_url"));
		// 牧场专有键不串进农场对象（mc.htm:51/:64 的键只出现在牧场侧）
		Assert.isFalse(Reflect.hasField(farmObj, "animalConfig_url"));
		Assert.isFalse(Reflect.hasField(farmObj, "animalConfig_url_qz"));
		Assert.isFalse(Reflect.hasField(farmObj, "pasture_enter_tips"));
	}

	// ===== ③loadXMLComp 素材表 =====

	// issue #513 指定验收（条款原文「素材列表首位是动物配置，其后顺序与
	// 配置一致」）：:125-128 把动物配置 splice 到素材表首位（当时的 [0]），
	// :161-164 主文件条后置 splice 再压到 [0]——终表 7 条：主文件条之下
	// 的素材段 [1] 是动物配置，其后 5 条与 INI 配置序一致（getMaterialUrl
	// 配置序即 XML 文档序，INITest 同款）。url/statusText 出处
	// mc_main.php:20-25（fixture 抄录）+ mc.htm:64-65（animalConfig 渲染）
	public function test_loadXMLComp_builds_material_table_animal_config_head_then_config_order() {
		var fw = makeDrivenWorld();
		// :122-123 加载条建好挂上
		Assert.equals(1, fw.numChildren);
		Assert.notNull(fw.loadingBar);
		var mm:Array<Dynamic> = fw.mainMaterials;
		Assert.equals(7, mm.length);
		var expected:Array<{url:String, statusText:String}> = [
			// :161-164（主文件条，mc_main.php:20 + :130 swfVersion ""）
			{url: BASE + "/module/Master2_v_142.swf", statusText: "加载主文件..."},
			// :125-128（动物配置条，mc.htm:64-65 渲染值 + 字面量 statusText）
			{url: "module/mc/xml/animal_v_145.xml", statusText: "动物配置"},
			// 以下 5 条配置序（mc_main.php:21-25）
			{url: BASE + "/module/mc/main/farmui1_v_42.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/main/farmui2_v_44.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/main/commonui_v_12.swf", statusText: "加载UI素材..."},
			{url: BASE + "/module/mc/farm/wild/wild_ui_v_10.swf", statusText: "加载图标素材..."},
			{url: BASE + "/module/mc/main/title_v_7.swf", statusText: "加载窗口标题..."}
		];
		for (i in 0...7) {
			Assert.equals(expected[i].url, mm[i].url, "mainMaterials[" + i + "].url");
			Assert.equals(expected[i].statusText, mm[i].statusText, "mainMaterials[" + i + "].statusText");
		}
		// splice 字面量条恰两键（:125-128/:161-164 的字面量形状）；
		// 配置条三键（getMaterialUrl 装的 url/statusText/size，size 空串
		// ——INITest 同款）
		Assert.same(["statusText", "url"], sortedKeys(mm[0]));
		Assert.same(["statusText", "url"], sortedKeys(mm[1]));
		Assert.same(["size", "statusText", "url"], sortedKeys(mm[2]));
		// :172-174 加载条推进（materialIndex=0 → 主文件条文案；materTotal/
		// materIndex 是 (never,set) 只写位，从 Loading 私有备份位读）
		Assert.equals("加载主文件...", fw.loadingBar.showText, ":172");
		Assert.equals(7, fw.loadingBar._totalTxt, ":173 materTotal");
		Assert.equals(1, fw.loadingBar._indexTxt, ":174 materIndex = materialIndex+1");
		// :136 并发上限
		Assert.equals(4, fw._loader.maxThreadCount, ":136");
		// :175 超时臂已挂（As3.setTimeout 的 id 自 1 起；30s 计时器在同步
		// 测试里不触发）
		Assert.isTrue(fw.hasTimeOut > 0, ":175");
	}

	// issue #513 指定验收（条款原文「配置合并后 INI 里能取到 animals」）：
	// completeHandler 的 tXML 支（:224-229）把动物配置顶层元素并入
	// INI.data、推进素材索引与加载条。读取面走 INI 自己的读取前驱
	// iniNormalize（INI.hx:192-201——INI 全取值方法都经它穿透 Document），
	// 不手搓存储形状
	public function test_completeHandler_txml_merges_animal_config_into_ini_data() {
		var fw = makeDrivenWorld();
		var item = new FakeItem();
		// :224 的判别值（LoadManager 对 xml 项置的类型位原文）
		item.type = "tXML";
		item.url = "module/mc/xml/animal_v_145.xml";
		item.data = ANIMAL_FIXTURE;
		var evt = new LoaderEvent(LoaderEvent.COMPLETE);
		evt.item = item;
		fw.completeHandler(evt);
		var ini = INI.getInstance();
		var root:Xml = ini.iniNormalize(ini.data);
		// 合并后的根元素子件：mc_main 原 26 个（fixture 内容数得——按
		// mc_main.php 原样生成，postUrl…hp 共 26 个顶层元素）+ 尾部追加的
		// <animals>、<warehouse>（animal fixture 头注的顶层序——appendChild
		// 的文档序追加）
		var names:Array<String> = [];
		for (e in root.elements()) {
			names.push(e.nodeName);
		}
		Assert.equals(28, names.length, "26 配置元素 + 2 追加");
		Assert.equals("animals", names[names.length - 2], "追加的 animals");
		Assert.equals("warehouse", names[names.length - 1], "追加的 warehouse");
		// mc_main 无 animals（fixture 头注）→ 合并后恰 1 个
		var animalsEl:Xml = null;
		var animalsCount:Int = 0;
		for (e in root.elementsNamed("animals")) {
			animalsEl = e;
			animalsCount++;
		}
		Assert.equals(1, animalsCount);
		// fixture 摘录的首末两只逐字（id 序 + name 的两空格尾/北极熊）
		var first:Xml = null;
		var last:Xml = null;
		var animalCount:Int = 0;
		for (a in animalsEl.elementsNamed("animal")) {
			if (first == null) {
				first = a;
			}
			last = a;
			animalCount++;
		}
		Assert.equals(2, animalCount);
		Assert.equals("1673", first.get("id"));
		Assert.equals("10后圣代  ", first.get("name"), "两空格尾逐字（fixture 头注）");
		Assert.equals("1497", last.get("id"));
		Assert.equals("北极熊", last.get("name"));
		// :229 loadedInfo 只钉条数（tXML 支已走到、push 恰一次）。
		// 不钉串接串：item.bytesTotal 在原版从未被写（mcloader 全树无写入
		// 点，dynamic 类未设位读 undefined），AS3 的 "url:undefined" 在
		// Haxe 跨目标是 null/NaN 语义——原样钉串会逼 implement 造一个原版
		// 没有的语义
		Assert.equals(1, fw.loadedInfo.length);
		// :236-239 有界推进（0 < 7-1 → 1）
		Assert.equals(1, fw.materialIndex);
		// :241-242 加载条推进——mainMaterials[1] 是动物配置条（素材表
		// 位置的交叉钉）
		Assert.equals("动物配置", fw.loadingBar.showText);
		Assert.equals(2, fw.loadingBar._indexTxt, ":241 materIndex = materialIndex+1");
	}

	// ===== ④三种出错路径各派发一次 =====

	// :254-259 ERROR 支 → :257 loadIOError()（无参调用原文如此）→ :277-278
	// 置 _error + 错误文案。经 completeHandler 全链驱动
	public function test_completeHandler_error_drives_loadIOError_and_dispatches_load_error_once() {
		var fw = makeErrorWorld();
		var evt = new LoaderEvent(LoaderEvent.ERROR);
		var item = new FakeItem();
		item.url = "module/mc/xml/animal_v_145.xml";
		evt.item = item;
		evt.msg = "测试";
		var counter:Array<Int> = [0];
		countListener(fw, counter);
		fw.completeHandler(evt);
		// :277
		Assert.isTrue(fw._error);
		// :278 原文（_resolveUrl="" 是 mc.htm:40 的渲染值经 ctor :104）
		Assert.equals("文件加载出错，<a href='' target='_self'><u><font color='#ff6600'>点击此处</font></u></a>进入空间小诊所解决。", fw.loadingBar.errorText);
		// issue #513：三种出错路径各派发一次 LOAD_ERROR
		Assert.equals(1, counter[0]);
	}

	// :275-279 直驱（param1 体内不读——:257 的无参调用原文如此）
	public function test_loadIOError_sets_flag_error_text_and_dispatches_load_error_once() {
		var fw = makeErrorWorld();
		var counter:Array<Int> = [0];
		countListener(fw, counter);
		fw.loadIOError();
		Assert.isTrue(fw._error, ":277");
		Assert.equals("文件加载出错，<a href='' target='_self'><u><font color='#ff6600'>点击此处</font></u></a>进入空间小诊所解决。", fw.loadingBar.errorText, ":278 原文");
		Assert.equals(1, counter[0], "issue #513：loadIOError 恰派发一次");
	}

	// :207-210 超时文案（:209 原文）+ 插值半边（_resolveUrl 非空时进
	// href 单引号内——判别样，插值语义出处 :209 的串接本身）
	public function test_showTimeoutError_sets_timeout_text_and_dispatches_load_error_once() {
		var fw = makeErrorWorld();
		var counter:Array<Int> = [0];
		countListener(fw, counter);
		fw.showTimeoutError();
		Assert.equals("由于网络加载太慢或中断，<a href='' target='_self'><u><font color='#ff6600'>点击此处</font></u></a>进入空间小诊所解决。", fw.loadingBar.errorText, ":209 原文（_resolveUrl 空）");
		Assert.equals(1, counter[0], "issue #513：showTimeoutError 恰派发一次");
		// 超时不是加载失败——:207-210 不置 _error（与 loadIOError :277 的分流）
		Assert.isFalse(fw._error);
		// 插值半边
		var fw2 = makeErrorWorld();
		fw2._resolveUrl = "http://test.invalid/clinic";
		var counter2:Array<Int> = [0];
		countListener(fw2, counter2);
		fw2.showTimeoutError();
		Assert.equals("由于网络加载太慢或中断，<a href='http://test.invalid/clinic' target='_self'><u><font color='#ff6600'>点击此处</font></u></a>进入空间小诊所解决。", fw2.loadingBar.errorText, ":209 的 _resolveUrl 插值");
		Assert.equals(1, counter2[0]);
	}

	// :286-295 ini.xml 加载失败：TextField :288-291 建好挂上（:289-291 的
	// autoSize/格式/文案原文），:292-293 的 stage 定位随 ADDED_TO_STAGE
	// 迁移（issue #513 指定——不上树不断言 x/y）
	public function test_myLoaderIoError_adds_ini_error_textfield_and_dispatches_load_error_once() {
		var fw = makeEmptyWorld();
		var counter:Array<Int> = [0];
		countListener(fw, counter);
		fw.myLoaderIoError(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		Assert.equals(1, counter[0], "issue #513：myLoaderIoError 恰派发一次");
		// :294 挂上的错误件
		Assert.equals(1, fw.numChildren);
		var tf = cast(fw.getChildAt(0), TextField);
		Assert.equals("Load \"ini.xml\" ERROR", tf.text, ":291 原文");
		Assert.equals(TextFieldAutoSize.LEFT, tf.autoSize, ":289");
		Assert.equals("Verdana", tf.defaultTextFormat.font, ":290");
		Assert.equals(30, tf.defaultTextFormat.size, ":290");
	}

	// 键表排序小件（Assert.same 对数组）
	function sortedKeys(o:Dynamic):Array<String> {
		var keys = Reflect.fields(o);
		keys.sort(Reflect.compare);
		return keys;
	}
}

// loadXMLComp(param1:Event) 读 param1.target.data（:121 INI.getInstance(
// param1.target.data)）——生产里 target 是 URLLoader；真 Event 派发让
// target 落位（new Event() 直传的 target 是 null），data 做成公共字段
class FakeIniTarget extends EventDispatcher {
	public var data:String;

	public function new(data:String) {
		super();
		this.data = data;
	}
}

// completeHandler 的 item 面：LoaderEvent.item 在 src 落包定型为
// com.qzone.qfa.data.Resource（spec/modules/pasture-boot.json notes 9 的
// 分账），FakeItem 继承补 :216-229 读的 url/type/data；loaderInfo 留空
// → :220 CatchError 两参 null 早退（CatchError.hx 的守卫原文）
class FakeItem extends Resource {
	public function new() {
		super();
	}
}
