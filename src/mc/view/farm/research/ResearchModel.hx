package mc.view.farm.research;

import common.CommonData;
import common.INI;
import common.LocalData;
import mc.fBridge.EventRecorder;
import mc.fBridge.FRequest;
import mc.model.MData;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import shim.As3;
import shim.QQOutlets;

/**
 * mc.view.farm.Research.ResearchModel —— ResearchModel.as 逐句对应
 * （issue #91 implement 充真身）。科研所数据模型 619 loc：窝/棚科研槽
 * 数据（UpdataW/P 系）+ 沙漏库存（MyHG）+ 科研动物目录（_animaldate）
 * + 请求出口（cgi_get_animals/cgi_pasture_research/cgi_pasture_hourglass/
 * cgi_fetch_strategy_rules/cgi_get_package）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchModel.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（类名不变——lessons 的
 * windowControl/monthend 同款先例，deviations 候选）。
 * PORT-NOTE(const)：原文实例级 const（:20 zuyong、:34 doubleAnimal、
 * :38 speakingStr、:46 contentNum、:48 tinPro、:94 upMoneyNum、
 * :96 openAnimalLev、:115 openResearchSize、:127 userConditionp、
 * :154 userConditionw、:185 upMoney）照 CLAUDE.md「const → static final」
 * 铁规落静态——实例 final 在 Type.createEmptyInstance 真空实例上被跳过、
 * 读出 null（lessons #1979 条，LevelUpModel.DEN_UPDATE_INFO 同款先例）；
 * AS3 侧实例 const 与静态读取面无差异（值共享不可变），静态化不构成
 * 行为偏差。
 * PORT-NOTE(fr 懒初始化，:125)：原文 `private var fr:FRequest =
 * FRequest.getInstance()` 是字段初始化器——Type.createEmptyInstance 真空
 * 实例跳过初始化器读出 null（lessons 同款），测试驱动的真空实例要求
 * 发帖通路不断；各 fr 消费点（useHourGlass/getHourGlass/pastureResearch/
 * pastureResearchOK/openFirstBox）加 `if(this.fr == null) this.fr =
 * FRequest.getInstance()` 懒行——生产真 ctor 路径字段初始化器先跑，
 * 懒行恒不触发，行为与原文零差。
 * PORT-NOTE(E4X→Xml)：`int(INI.getInstance().data.levels)`（openFirstBox
 * :405）原文是 XML→int 转换（XMLList 文本节点数值化，缺失 → NaN→0）；
 * 手译为 iniChildNamed 取 levels 元素文本再 parseInt——fixture 无 levels
 * 元素时空串 NaN 落 0，与原文缺失路径同值（测试注释 :47-48 钉此面）。
 * PORT-NOTE(qq-outlet)：shareHandler 的 `ExternalInterface.call(
 * "window.open",...)` → QQOutlets.call（no-qzone-jsapi 偏差同族，
 * 出口不发送，html5 宿主无 window.open 包装）；
 * 原文 AS3 全局 encodeURIComponent → As3.encodeURIComponent（保留字符集
 * `-_.!~*'()` 原样、百分号三联大写——StringTools.urlEncode 非等价物，
 * 差异表见 As3.hx:717-718 头注；encodeURIComponent 族先例
 * ToolCommand.hx 的 _SaveQuick）。
 * PORT-NOTE(getAnimalHandler 双录，:589-600)：errorType 在时
 * recordErrorEvent 之后**恒落** recordSueecssEvent（原文无 else——
 * 上报成功事件不判别错误是原版行为，照抄不改）。
 */
@:keep
class ResearchModel extends EventDispatcher {
	// ResearchModel.as:16（原文拼写 intence，照抄）
	private static var intence:ResearchModel;

	// ResearchModel.as:20-23（zuyong——qzone 黄钻元宝租位价表——static
	// final 见类头 PORT-NOTE）
	public static final zuyong:Dynamic = {"qd": 69, "day": 7};

	// ResearchModel.as:34（doubleAnimal——双产物概率档 5 位）
	public static final doubleAnimal:Array<Dynamic> = ["5%", "6%", "7%", "8%", "10%"];

	// ResearchModel.as:38-42（speakingStr——科研停滞提示语 3 条逐字；
	// speakingWord 随机取条（:612-616）涉 Math.random 不可测面，真身照抄）
	public static final speakingStr:Array<Dynamic> = ["科研就这么停滞了吗？", "科学道路永无止尽啊！回来研究吧~", "一天不科研就手痒痒，点我来科研！"];

	// ResearchModel.as:46（contentNum——租用槽位上限 5）
	public static final contentNum:Int = 5;

	// ResearchModel.as:48-92（tinPro——沙漏四档逐字：迷你/普通/高速/极速，
	// e 秒缩时 3600/10800/28800/43200、qd 5/12/23/36、id 40-43——四档的
	// e 与 cgi_pasture_hourglass.php:20 `endtime -= toolstype[$id]['effect']`
	// 的扣减语义互证）
	public static final tinPro:Array<Dynamic> = [
		{"d": "将科研时间缩短1小时,可连续使用。", "e": 3600, "id": 40, "l": 100, "n": "迷你沙漏", "o": 1, "qd": 5, "t": 12, "y": 4, "p": 0},
		{"d": "将科研时间缩短3小时,可连续使用。", "e": 10800, "id": 41, "l": 100, "n": "普通沙漏", "o": 2, "qd": 12, "t": 12, "y": 9, "p": 0},
		{"d": "将科研时间缩短8小时,可连续使用。", "e": 28800, "id": 42, "l": 100, "n": "高速沙漏", "o": 3, "qd": 23, "t": 12, "y": 18, "p": 0},
		{"d": "将科研时间缩短12小时,可连续使用。", "e": 43200, "id": 43, "l": 100, "n": "极速沙漏", "o": 4, "qd": 36, "t": 12, "y": 28, "p": 0}
	];

	// ResearchModel.as:94（upMoneyNum——升级折扣分子档 5 位）
	public static final upMoneyNum:Array<Dynamic> = [0, 8, 7, 6, 5];

	// ResearchModel.as:96（openAnimalLev——科研动物开放等级档 5 位）
	public static final openAnimalLev:Array<Dynamic> = [38, 46, 54, 57, 64];

	// ResearchModel.as:115（openResearchSize——各级科研位数量 1-5）
	public static final openResearchSize:Array<Dynamic> = [1, 2, 3, 4, 5];

	// ResearchModel.as:127-152（userConditionp——棚升级条件表 5 位逐字）
	public static final userConditionp:Array<Dynamic> = [
		{"l": "32", "g": "85w", "q": "50", "yq": "40"},
		{"l": "36", "g": "95w", "q": "200", "yq": "160"},
		{"l": "40", "g": "120w", "q": "300", "yq": "240"},
		{"l": "46", "g": "140w", "q": "400", "yq": "320"},
		{"l": "52", "g": "160w", "q": "500", "yq": "400"}
	];

	// ResearchModel.as:154-179（userConditionw——窝升级条件表 5 位逐字）
	public static final userConditionw:Array<Dynamic> = [
		{"l": "30", "g": "80w", "q": "50", "yq": "40"},
		{"l": "34", "g": "90w", "q": "200", "yq": "160"},
		{"l": "38", "g": "110w", "q": "300", "yq": "240"},
		{"l": "43", "g": "130w", "q": "400", "yq": "320"},
		{"l": "49", "g": "150w", "q": "500", "yq": "400"}
	];

	// ResearchModel.as:185（upMoney——折扣文案档 5 位）
	public static final upMoney:Array<Dynamic> = ["无", "8折", "7折", "6折", "5折"];

	// ResearchModel.as:111/121（backing）
	private var _updataW2:Array<Dynamic>;
	private var _updataP2:Array<Dynamic>;

	// ResearchModel.as:52/44/36（backing——_myhg 沙漏库存/_animaldate
	// 科研动物目录/_houseStatus/_updataWLevel/_updataPLevel/_getEnter
	// 私有字段声明：createEmptyInstance 真空注入须在类内存在）
	private var _myhg:Array<Dynamic>;
	private var _animaldate:Array<Dynamic>;
	private var _houseStatus:Dynamic = {"den": "", "shed": ""};
	private var _updataWlevel:Int = 0;
	private var _updataPlevel:Int = 0;
	private var _getEnter:Bool = false;

	// ResearchModel.as:40/18（backing——_tempupdate/_denshed）
	private var _tempupdate:Dynamic;
	private var _denshed:Dynamic;

	// ResearchModel.as:181/183/113（backing——UpdataW/UpdataP/isDen）
	private var _updataW:Dynamic;
	private var _updataP:Dynamic;
	private var _isden:Bool = false;

	// ResearchModel.as:32（backing——_controller 科研控制器）
	private var _controller:ResearchController;

	// ResearchModel.as:125（fr 网络出口——字段初始化器原文照抄 + 懒行
	// 见类头 PORT-NOTE）
	private var fr:FRequest = FRequest.getInstance();

	// ResearchModel.as:117/119/123（public 直存字段——bgLv/needMoney
	// 原文即公开普通字段，MainCommand 窝棚扩建合成物件读取）
	public var needLev:Float = 0;
	public var bgLv:Dynamic;
	public var needMoney:Float = 0;

	// ResearchModel.as:32/105/187/42（public 直存字段——zuyongNum/
	// researchType/researchIndex/needQb 原文即公开普通字段）
	public var zuyongNum:Int;
	public var researchType:Int = 0;
	public var researchIndex:Int = 0;
	public var needQb:Float = 0;

	// ResearchModel.as:27-31（denshedType——公开普通对象字段）
	public var denshedType:Dynamic = {"isIn": false, "useGold": true};

	// ResearchModel.as:189-193（ctor——super + ResearchController 建件
	// :192 原文照抄）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
		this._controller = new ResearchController();
	}

	// ResearchModel.as:195-202
	public static function gi():ResearchModel {
		if (intence == null) {
			intence = new ResearchModel();
		}
		return intence;
	}

	// ResearchModel.as:398-401/:517-521（UpdataW2 存取——setter 派发
	// UPDATA_DEN）
	public var UpdataW2(get, set):Array<Dynamic>;

	private function get_UpdataW2():Array<Dynamic> {
		return this._updataW2;
	}

	private function set_UpdataW2(param1:Array<Dynamic>):Array<Dynamic> {
		this._updataW2 = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
		return param1;
	}

	// ResearchModel.as:465-468/:214-218（UpdataP2 存取——setter 派发
	// UPDATA_SHED）
	public var UpdataP2(get, set):Array<Dynamic>;

	private function get_UpdataP2():Array<Dynamic> {
		return this._updataP2;
	}

	private function set_UpdataP2(param1:Array<Dynamic>):Array<Dynamic> {
		this._updataP2 = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
		return param1;
	}

	// ResearchModel.as:260-311（endTimeDate——科研倒计时格式化逐字：
	// _loc3_ 小时 floor(s/60/60)、_loc4_ 分 floor(s/60)-h*60、_loc5_
	// 秒残；"hour" → h+"小时"；"min" → ceil 双包满 60 进位零垫
	// "h小时mm分"；默认 h:mm:ss 三段（h 不垫、分秒 <10 垫 "0"））
	public function endTimeDate(param1:Float, param2:String = "all"):String {
		var _loc3_:Int = 0;
		var _loc6_:String = null;
		var _loc7_:Int = 0;
		var _loc8_:String = null;
		var _loc9_:String = null;
		_loc3_ = Math.floor(param1 / 60 / 60);
		var _loc4_:Int = Math.floor(param1 / 60) - _loc3_ * 60;
		var _loc5_:Int = As3.intOf(param1 - _loc3_ * 60 * 60 - _loc4_ * 60);
		switch (param2) {
			case "hour":
				_loc6_ = _loc3_ + "小时";
			case "min":
				_loc7_ = Math.ceil(Math.ceil(param1 / 60) - _loc3_ * 60);
				if (_loc7_ == 60) {
					_loc7_ = 0;
					_loc3_ += 1;
				}
				if (_loc7_ < 10) {
					_loc6_ = _loc3_ + "小时0" + _loc7_ + "分";
				} else {
					_loc6_ = _loc3_ + "小时" + _loc7_ + "分";
				}
			default:
				if (_loc4_ < 10) {
					_loc8_ = "0" + _loc4_;
				} else {
					_loc8_ = Std.string(_loc4_);
				}
				if (_loc5_ < 10) {
					_loc9_ = "0" + _loc5_;
				} else {
					_loc9_ = Std.string(_loc5_);
				}
				_loc6_ = _loc3_ + ":" + _loc8_ + ":" + _loc9_;
		}
		return _loc6_;
	}

	// ResearchModel.as:475-478（getAnimalNeedTime——秒转整小时向零截断
	// `int(param1/60/60)`）
	public function getAnimalNeedTime(param1:Float):Int {
		return As3.intOf(param1 / 60 / 60);
	}

	// ResearchModel.as:486-496（canGetDenAnimal——窝槽 endtime 非零且
	// serverTime 已过 → 可收获）
	public function canGetDenAnimal(param1:Int):Bool {
		if (Reflect.field(this._updataW2[param1], "endtime") != 0) {
			if (CommonData.serverTime >= Reflect.field(this._updataW2[param1], "endtime")) {
				return true;
			}
		}
		return false;
	}

	// ResearchModel.as:558-568（canGetShedAnimal——棚槽同款）
	public function canGetShedAnimal(param1:Int):Bool {
		if (Reflect.field(this._updataP2[param1], "endtime") != 0) {
			if (CommonData.serverTime >= Reflect.field(this._updataP2[param1], "endtime")) {
				return true;
			}
		}
		return false;
	}

	// ResearchModel.as:245-258（isDenCanShouhuo——窝槽遍历命中一即可）
	public function isDenCanShouhuo():Bool {
		var _loc1_:Int = 0;
		var _loc2_:Int = As3.intOf(this._updataW2.length);
		while (_loc1_ < _loc2_) {
			if (this.canGetDenAnimal(_loc1_)) {
				return true;
			}
			_loc1_++;
		}
		return false;
	}

	// ResearchModel.as:543-556（isShedCanShouhuo——棚槽遍历）
	public function isShedCanShouhuo():Bool {
		var _loc1_:Int = 0;
		var _loc2_:Int = As3.intOf(this._updataP2.length);
		while (_loc1_ < _loc2_) {
			if (this.canGetShedAnimal(_loc1_)) {
				return true;
			}
			_loc1_++;
		}
		return false;
	}

	// ResearchModel.as:225-232（isDenUpdateToTop——DenShedLevel.den==13）
	public function isDenUpdateToTop():Bool {
		if (Reflect.field(this.DenShedLevel, "den") == 13) {
			return true;
		}
		return false;
	}

	// ResearchModel.as:498-505（isShedUpdateToTop——DenShedLevel.shed==13）
	public function isShedUpdateToTop():Bool {
		if (Reflect.field(this.DenShedLevel, "shed") == 13) {
			return true;
		}
		return false;
	}

	// ResearchModel.as:528-531/:480-484（MyHG 存取——setter 派发
	// UPDATA_HOUR_GLASS_NUM）
	public var MyHG(get, set):Array<Dynamic>;

	private function get_MyHG():Array<Dynamic> {
		return this._myhg;
	}

	private function set_MyHG(param1:Array<Dynamic>):Array<Dynamic> {
		this._myhg = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_HOUR_GLASS_NUM));
		return param1;
	}

	// ResearchModel.as:570-587（setHGNum——命中 tId 项 amount+=param2，
	// 扣到恰 0 先派 UPDATA_HOUR_GLASS_NUM_0，break 后恒派
	// UPDATA_HOUR_GLASS_NUM——未命中也派 NUM 是原文行为照抄）
	public function setHGNum(param1:Int, param2:Int):Void {
		var _loc3_:Int = 0;
		while (_loc3_ < this._myhg.length) {
			if (Reflect.field(this._myhg[_loc3_], "tId") == param1) {
				Reflect.setField(this._myhg[_loc3_], "amount", Reflect.field(this._myhg[_loc3_], "amount") + param2);
				if (Reflect.field(this._myhg[_loc3_], "amount") == 0) {
					dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_HOUR_GLASS_NUM_0));
				}
				break;
			}
			_loc3_++;
		}
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_HOUR_GLASS_NUM));
	}

	// ResearchModel.as:323-338（getAniamlDate——原文拼写 Aniaml 照抄；
	// 目录未缓存 → postRequest2("cgi_get_animals",{op:1})，已缓存 →
	// 直派 DENSHED_RESEARCH_ANIMAL {animals}）
	public function getAniamlDate():Void {
		var _loc1_:FRequest = null;
		var _loc2_:ResearchEvent = null;
		if (this._animaldate == null) {
			_loc1_ = FRequest.getInstance();
			_loc1_.postRequest2("cgi_get_animals", {"op": 1}, this.getAnimalHandler);
		} else {
			_loc2_ = new ResearchEvent(ResearchEvent.DENSHED_RESEARCH_ANIMAL);
			_loc2_.data = {"animals": this._animaldate};
			dispatchEvent(_loc2_);
		}
	}

	// ResearchModel.as:346-349（useHourGlass——postRequest2
	// ("cgi_pasture_hourglass",param1,param2) 直通；fr 懒行见类头
	// PORT-NOTE）
	public function useHourGlass(param1:Dynamic, param2:Dynamic->Void):Void {
		if (this.fr == null) {
			this.fr = FRequest.getInstance();
		}
		this.fr.postRequest2("cgi_pasture_hourglass", param1, param2);
	}

	// ResearchModel.as:361-371（getHourGlass——reloadUserSeed 真 →
	// postRequest2("cgi_get_package",null)；假 → 回喂 farmData.userSeed
	// 同步直调）
	public function getHourGlass(param1:Dynamic->Void):Void {
		if (this.fr == null) {
			this.fr = FRequest.getInstance();
		}
		if (MData.getInstance().farmData.reloadUserSeed) {
			this.fr.postRequest2("cgi_get_package", null, param1);
		} else {
			param1(MData.getInstance().farmData.userSeed);
		}
	}

	// ResearchModel.as:533-541（pastureResearch——发科研请求：action/
	// aid/index 随参、target 取 researchType）
	public function pastureResearch(param1:Int, param2:Int, param3:Int, param4:Dynamic->Void):Void {
		if (this.fr == null) {
			this.fr = FRequest.getInstance();
		}
		this.fr.postRequest2("cgi_pasture_research", {
			"action": param1,
			"aid": param2,
			"target": this.researchType,
			"index": param3
		}, param4);
	}

	// ResearchModel.as:428-438（pastureResearchOK——收成请求：同
	// cgi_pasture_research、多 denlv/shedlv 两键）
	public function pastureResearchOK(param1:Int, param2:Int, param3:Int, param4:Int, param5:Int, param6:Dynamic->Void):Void {
		if (this.fr == null) {
			this.fr = FRequest.getInstance();
		}
		this.fr.postRequest2("cgi_pasture_research", {
			"action": param1,
			"aid": param2,
			"target": this.researchType,
			"index": param3,
			"denlv": param4,
			"shedlv": param5
		}, param6);
	}

	// ResearchModel.as:378-383（shouComplete——派发
	// DENSHED_RESEARCH_SHOUCOMPLETE {animals:param1}）
	public function shouComplete(param1:Array<Dynamic>):Void {
		var _loc2_:ResearchEvent = new ResearchEvent(ResearchEvent.DENSHED_RESEARCH_SHOUCOMPLETE);
		_loc2_.data = {"animals": param1};
		dispatchEvent(_loc2_);
	}

	// ResearchModel.as:386-396（strategyHandler——首开策略应答：
	// bit_flag 真 → openFirstWindow+recordSueecss，假 → recordError）
	private function strategyHandler(param1:Dynamic):Void {
		if (As3.truthy(Reflect.field(param1, "bit_flag"))) {
			this._controller.openFirstWindow();
			EventRecorder.recordSueecssEvent("160955", 0);
		} else {
			EventRecorder.recordErrorEvent("160955", 0, 14);
		}
	}

	// ResearchModel.as:403-414（openFirstBox——窝棚等级首开礼包策略请求：
	// expToGrade(host.exp)>=int(INI.data.levels) 且 >=24 且 house1/house2
	// 均 <=8 三闸齐开 → postRequest2("cgi_fetch_strategy_rules",
	// {bitpos:12})——int(INI.data.levels) 手译见类头 PORT-NOTE）
	public function openFirstBox():Void {
		if (this.fr == null) {
			this.fr = FRequest.getInstance();
		}
		var _loc1_:Dynamic = MData.getInstance().mainData.host;
		var _loc2_:Int = MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(_loc1_, "exp")));
		var _loc3_:Int = 0;
		if (INI.getInstance().data != null) {
			var root:Xml = cast INI.getInstance().data;
			if (root.nodeType == Xml.Document) {
				root = root.firstElement();
			}
			if (root != null) {
				for (e in root.elementsNamed("levels")) {
					_loc3_ = As3.intOf(As3.parseInt(e.firstChild() == null ? "" : e.firstChild().nodeValue));
					break;
				}
			}
		}
		if (_loc2_ >= _loc3_) {
			if (MData.getInstance().mainData.expToGrade(As3.intOf(Reflect.field(_loc1_, "exp"))) >= 24
				&& (As3.intOf(Reflect.field(MData.getInstance().mainData.host, "house1")) <= 8
					&& As3.intOf(Reflect.field(MData.getInstance().mainData.host, "house2")) <= 8)) {
				this.fr.postRequest2("cgi_fetch_strategy_rules", {"bitpos": 12}, this.strategyHandler);
			}
		}
	}

	// ResearchModel.as:416-426（shareHandler——qq 一键分享出口拼装：
	// url/desc/summary/title/site/pics 六键 encodeURIComponent 后
	// window.open——ExternalInterface → QQOutlets 与编码 shim 见类头
	// PORT-NOTE）
	public function shareHandler(param1:String, param2:String, param3:String, param4:String, param5:String):Void {
		var _loc6_:String = "cgi_qzshare_onekey";
		_loc6_ = _loc6_ + ("url=" + As3.encodeURIComponent(param1));
		_loc6_ = _loc6_ + ("&desc=" + As3.encodeURIComponent(""));
		_loc6_ = _loc6_ + ("&summary=" + As3.encodeURIComponent(param2));
		_loc6_ = _loc6_ + ("&title=" + As3.encodeURIComponent(param3));
		_loc6_ = _loc6_ + ("&site=" + As3.encodeURIComponent(param4));
		_loc6_ = _loc6_ + ("&pics=" + As3.encodeURIComponent(param5));
		QQOutlets.call("window.open", _loc6_);
	}

	// ResearchModel.as:100-103/:240-243/:356-359（HouseStatus 存取——
	// den/shed 升级状态串直存直读）
	public var HouseStatus(get, set):Dynamic;

	private function get_HouseStatus():Dynamic {
		return this._houseStatus;
	}

	private function set_HouseStatus(param1:Dynamic):Dynamic {
		this._houseStatus = param1;
		return param1;
	}

	// ResearchModel.as:25/98/351-354/440-443/318-321/470-473（UpdataW/
	// UpdataPLevel 存取——科研位等级直存直读）
	public var UpdataWLevel(get, set):Int;

	private function get_UpdataWLevel():Int {
		return this._updataWlevel;
	}

	private function set_UpdataWLevel(param1:Int):Int {
		this._updataWlevel = param1;
		return param1;
	}

	public var UpdataPLevel(get, set):Int;

	private function get_UpdataPLevel():Int {
		return this._updataPlevel;
	}

	private function set_UpdataPLevel(param1:Int):Int {
		this._updataPlevel = param1;
		return param1;
	}

	// ResearchModel.as:44/445-448/507-510（getResearchAnimalDate 存取——
	// 科研动物目录直存直读）
	public var getResearchAnimalDate(get, set):Array<Dynamic>;

	private function get_getResearchAnimalDate():Array<Dynamic> {
		return this._animaldate;
	}

	private function set_getResearchAnimalDate(param1:Array<Dynamic>):Array<Dynamic> {
		this._animaldate = param1;
		return param1;
	}

	// ResearchModel.as:313-316/373-376（getEnter 存取——首开进入位）
	public var getEnter(get, set):Bool;

	private function get_getEnter():Bool {
		return this._getEnter;
	}

	private function set_getEnter(param1:Bool):Bool {
		this._getEnter = param1;
		return param1;
	}

	// ResearchModel.as:450-453/:512-515（tempUpdate 存取——原文直存直读）
	public var tempUpdate(get, set):Dynamic;

	private function get_tempUpdate():Dynamic {
		return this._tempupdate;
	}

	private function set_tempUpdate(param1:Dynamic):Dynamic {
		this._tempupdate = param1;
		return param1;
	}

	// ResearchModel.as:460-463/:523-526（DenShedLevel 存取——原文直存直读）
	public var DenShedLevel(get, set):Dynamic;

	private function get_DenShedLevel():Dynamic {
		return this._denshed;
	}

	private function set_DenShedLevel(param1:Dynamic):Dynamic {
		this._denshed = param1;
		return param1;
	}

	// ResearchModel.as:234-238/:209-212（UpdataP 存取——setter 派发
	// ResearchEvent UPDATA_SHED）
	public var UpdataP(get, set):Dynamic;

	private function get_UpdataP():Dynamic {
		return this._updataP;
	}

	private function set_UpdataP(param1:Dynamic):Dynamic {
		this._updataP = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
		return param1;
	}

	// ResearchModel.as:340-344/:220-223（UpdataW 存取——setter 派发
	// ResearchEvent UPDATA_DEN）
	public var UpdataW(get, set):Dynamic;

	private function get_UpdataW():Dynamic {
		return this._updataW;
	}

	private function set_UpdataW(param1:Dynamic):Dynamic {
		this._updataW = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
		return param1;
	}

	// ResearchModel.as:455-458/:204-207（isDen 存取——原文直存直读）
	public var isDen(get, set):Bool;

	private function get_isDen():Bool {
		return this._isden;
	}

	private function set_isDen(param1:Bool):Bool {
		this._isden = param1;
		return param1;
	}

	// ResearchModel.as:589-596（isOpenFirstUpdateTip——窝/棚 9 级首升提示
	// 判定，纯逻辑原文照译）
	public function isOpenFirstUpdateTip():Bool {
		if (As3.intOf(Reflect.field(this.DenShedLevel, "den")) == 9 && LocalData.reclaimType == 3
			|| As3.intOf(Reflect.field(this.DenShedLevel, "shed")) == 9 && LocalData.reclaimType == 4) {
			return true;
		}
		return false;
	}

	// ResearchModel.as:598-610（getAnimalHandler——科研动物目录应答：
	// errorType 在 → recordErrorEvent 后**恒落** recordSueecssEvent
	// （原文无 else 见类头 PORT-NOTE）；`new Array().concat(param1)`
	// 应答体是数组形（mod 下发 17 动物表）——concat 拷入空数组壳）
	private function getAnimalHandler(param1:Dynamic):Void {
		if (As3.hasProp(param1, "errorType")) {
			EventRecorder.recordErrorEvent("160954", 0, 14);
		}
		EventRecorder.recordSueecssEvent("160954", 0);
		var _loc2_:Array<Dynamic> = new Array();
		this._animaldate = _loc2_.concat(param1);
		var _loc3_:ResearchEvent = new ResearchEvent(ResearchEvent.DENSHED_RESEARCH_ANIMAL);
		_loc3_.data = {"animals": this._animaldate};
		dispatchEvent(_loc3_);
	}

	// ResearchModel.as:612-616（speakingWord——随机取提示条）
	public var speakingWord(get, never):String;

	private function get_speakingWord():String {
		var _loc1_:Int = Math.floor(Math.random() * 3);
		return ResearchModel.speakingStr[_loc1_];
	}
}
