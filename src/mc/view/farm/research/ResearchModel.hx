package mc.view.farm.research;

import common.LocalData;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import shim.As3;

/**
 * mc.view.farm.Research.ResearchModel —— ResearchModel.as 的签名面 stub
 * （issue #91 write-tests 扩面，implement 充真身）。科研所数据模型 619
 * loc：窝/棚科研槽数据（UpdataW/P 系）+ 沙漏库存（MyHG）+ 科研动物目录
 * （_animaldate）+ 请求出口（cgi_get_animals/cgi_pasture_research/
 * cgi_pasture_hourglass/cgi_fetch_strategy_rules/cgi_get_package）。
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
	private var _houseStatus:Dynamic;
	private var _updataWLevel:Int = 0;
	private var _updataPLevel:Int = 0;
	private var _getEnter:Bool = false;

	// ResearchModel.as:189-193（ctor(param1:IEventDispatcher = null)——
	// 原文还建 ResearchController(:192)，科研所窗片依赖，stub 略）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// ResearchModel.as:195-202
	public static function gi():ResearchModel {
		if (intence == null) {
			intence = new ResearchModel();
		}
		return intence;
	}

	// ResearchModel.as:398-401/:517-521（UpdataW2 存取——setter 派发
	// UPDATA_DEN；#88 命令层 MainCommand.getCropStatusAllFn/runFn 写入
	// 科研槽需要真身语义——backing 直存 + 事件派发照原文）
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
	// UPDATA_SHED；同 UpdataW2 条）
	public var UpdataP2(get, set):Array<Dynamic>;

	private function get_UpdataP2():Array<Dynamic> {
		return this._updataP2;
	}

	private function set_UpdataP2(param1:Array<Dynamic>):Array<Dynamic> {
		this._updataP2 = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
		return param1;
	}

	// —— issue #91 测试触碰面增补（签名逐字，体掷 not implemented 待
	// implement 充真身）——

	// ResearchModel.as:260-311（endTimeDate——科研倒计时格式化：
	// "hour" → 时+"小时"；"min" → 分进位零垫 "h小时mm分"；默认 h:mm:ss
	// 三段零垫）
	public function endTimeDate(param1:Float, param2:String = "all"):String {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:475-478（getAnimalNeedTime——秒转整小时向下截断）
	public function getAnimalNeedTime(param1:Float):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:486-496（canGetDenAnimal——窝槽 endtime 非零且
	// serverTime 已过 → 可收获）
	public function canGetDenAnimal(param1:Int):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:558-568（canGetShedAnimal——棚槽同款）
	public function canGetShedAnimal(param1:Int):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:245-258（isDenCanShouhuo——窝槽遍历命中一即可）
	public function isDenCanShouhuo():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:543-556（isShedCanShouhuo——棚槽遍历）
	public function isShedCanShouhuo():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:225-232（isDenUpdateToTop——DenShedLevel.den==13）
	public function isDenUpdateToTop():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:498-505（isShedUpdateToTop——DenShedLevel.shed==13）
	public function isShedUpdateToTop():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:528-531/:480-484（MyHG 存取——setter 派发
	// UPDATA_HOUR_GLASS_NUM）
	public var MyHG(get, set):Array<Dynamic>;

	private function get_MyHG():Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_MyHG(param1:Array<Dynamic>):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:570-587（setHGNum——命中 tId 项 amount+=param2，
	// 扣到 0 先派 UPDATA_HOUR_GLASS_NUM_0，恒派 UPDATA_HOUR_GLASS_NUM）
	public function setHGNum(param1:Int, param2:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:323-338（getAniamlDate——原文拼写 Aniaml 照抄；
	// 目录未缓存 → postRequest2("cgi_get_animals",{op:1})，已缓存 →
	// 直派 DENSHED_RESEARCH_ANIMAL {animals}）
	public function getAniamlDate():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:346-349（useHourGlass——postRequest2
	// ("cgi_pasture_hourglass",param1,param2) 直通）
	public function useHourGlass(param1:Dynamic, param2:Dynamic->Void):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:361-371（getHourGlass——reloadUserSeed 真 →
	// postRequest2("cgi_get_package",null)；假 → 回喂 farmData.userSeed）
	public function getHourGlass(param1:Dynamic->Void):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:533-541（pastureResearch——发科研请求：action/
	// aid/index 随参、target 取 researchType）
	public function pastureResearch(param1:Int, param2:Int, param3:Int, param4:Dynamic->Void):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:428-438（pastureResearchOK——收成请求：同
	// cgi_pasture_research、多 denlv/shedlv 两键）
	public function pastureResearchOK(param1:Int, param2:Int, param3:Int, param4:Int, param5:Int, param6:Dynamic->Void):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:378-383（shouComplete——派发
	// DENSHED_RESEARCH_SHOUCOMPLETE {animals:param1}）
	public function shouComplete(param1:Array<Dynamic>):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:100-103/:240-243/:356-359（HouseStatus 存取——
	// den/shed 升级状态串直存直读）
	public var HouseStatus(get, set):Dynamic;

	private function get_HouseStatus():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_HouseStatus(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:25/98/351-354/440-443/318-321/470-473（UpdataW/
	// UpdataPLevel 存取——科研位等级直存直读）
	public var UpdataWLevel(get, set):Int;

	private function get_UpdataWLevel():Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_UpdataWLevel(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	public var UpdataPLevel(get, set):Int;

	private function get_UpdataPLevel():Int {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_UpdataPLevel(param1:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:44/445-448/507-510（getResearchAnimalDate 存取——
	// 科研动物目录直存直读）
	public var getResearchAnimalDate(get, set):Array<Dynamic>;

	private function get_getResearchAnimalDate():Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_getResearchAnimalDate(param1:Array<Dynamic>):Array<Dynamic> {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:313-316/373-376（getEnter 存取——首开进入位）
	public var getEnter(get, set):Bool;

	private function get_getEnter():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_getEnter(param1:Bool):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:32/105/187/42（public 直存字段——zuyongNum/
	// researchType/researchIndex/needQb 原文即公开普通字段）
	public var zuyongNum:Int;
	public var researchType:Int = 0;
	public var researchIndex:Int = 0;
	public var needQb:Float = 0;

	// ResearchModel.as:27-31（denshedType——公开普通对象字段）
	public var denshedType:Dynamic = {"isIn": false, "useGold": true};

	// —— issue #88 命令层（FarmCommand/MainCommand）触碰面 ——

	// ResearchModel.as:40（backing——_tempupdate）
	private var _tempupdate:Dynamic;

	// ResearchModel.as:18（backing——_denshed）
	private var _denshed:Dynamic;

	// ResearchModel.as:181/183/113（backing——UpdataW/UpdataP/isDen）
	private var _updataW:Dynamic;
	private var _updataP:Dynamic;
	private var _isden:Bool = false;

	// ResearchModel.as:117/119/123（public 直存字段——bgLv/needMoney
	// 原文即公开普通字段，MainCommand 窝棚扩建合成物件读取）
	public var needLev:Float = 0;
	public var bgLv:Dynamic;
	public var needMoney:Float = 0;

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

	// ResearchModel.as:403-414（openFirstBox——窝棚等级首开礼包策略请求：
	// expToGrade(host.exp)>=int(INI.data.levels) 且 >=24 且 house1/house2
	// 均 <=8 三闸齐开 → postRequest2("cgi_fetch_strategy_rules",{bitpos:12})）
	public function openFirstBox():Void {
		throw new openfl.errors.Error("not implemented");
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

	// ResearchModel.as:612-616（speakingWord——随机取提示条，涉
	// Math.random 不可测面，签名面存档）
	public var speakingWord(get, never):String;

	private function get_speakingWord():String {
		throw new openfl.errors.Error("not implemented");
	}
}
