package framework.api.beast;

import module.FarmApplication;
import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.EventDispatcher;
import openfl.system.ApplicationDomain;

/**
 * framework.api.beast.BeastAPI —— V3b/V3c 模块翻译，闭包 stub（issue #7）。
 * 牧场（野兽）插件 API（BeastAPI.as 605 loc：野场数据/水晶/驯兽命令 + 与
 * WildShell 模块的桥）。启动链只碰：静态 app、getInstance、beastConfigUrl、
 * registerEventListeners、beastBase、三个容器属性、EvtAPI 事件监听
 * （FarmStage/FarmApplication/Main 的装载点）。
 * issue #247 起补 `implements IBeastAPI`：壳 16 类的消费面（postRequest/
 * getURL/getMaterial/appCurrentDomain 等 IGameAPI 散员 + IBeastAPI 本员）
 * 按编译契约全集空体落地（签名面逐字对齐 main3 BeastAPI.as 成员表），
 * 行为仍随牧场片接入；唯一例外 addPrefix——原文是 Utils.addPrefix 一行
 * 透传且在启动链上被消费（web-smoke 实证空体炸站，见成员头注），按原文
 * 照翻。既有成员零改动——iniData 的实际形态：Haxe 接口实现是严格类型
 * 比对，存取器型参随 `var iniData(get,set):Xml` 落 Xml（Dynamic 形参不
 * 满足接口比对，eval 探针实证「Dynamic should be Xml」），背衬槽保持
 * Dynamic 存留；行为零差论证见 iniData 成员头注。
 */
@:keep
class BeastAPI extends EventDispatcher implements IBeastAPI {
	// BeastAPI.as:30
	public static var app:FarmApplication;

	// BeastAPI.as:32
	private static var instance:BeastAPI;

	// BeastAPI.as:34-37
	public static final FARM_STAGE:String = "wild_show_farmstage";
	public static final WILD_STAGE:String = "wild_show_wildstage";

	// BeastAPI.as:39
	private var _wildStageContainer:DisplayObjectContainer;

	public function new() {
		super();
	}

	// BeastAPI.as（getInstance 单例）
	public static function getInstance():BeastAPI {
		if (instance == null) {
			instance = new BeastAPI();
		}
		return instance;
	}

	// BeastAPI.as（beastConfigUrl：牧场配置地址）
	public var beastConfigUrl(get, set):String;

	private var _beastConfigUrl:String = "";

	private function get_beastConfigUrl():String {
		return this._beastConfigUrl;
	}

	private function set_beastConfigUrl(param1:String):String {
		this._beastConfigUrl = param1;
		return param1;
	}

	// BeastAPI.as（beastBase：野场基础数据）
	public var beastBase(get, set):Dynamic;

	private var _beastBase:Dynamic;

	private function get_beastBase():Dynamic {
		return this._beastBase;
	}

	private function set_beastBase(param1:Dynamic):Dynamic {
		this._beastBase = param1;
		return param1;
	}

	// FarmStage.buildLayers 挂的三个容器
	public var wildStageContainer(get, set):DisplayObjectContainer;

	private function get_wildStageContainer():DisplayObjectContainer {
		return this._wildStageContainer;
	}

	private function set_wildStageContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._wildStageContainer = param1;
		return param1;
	}

	private var _animalContainer:DisplayObjectContainer;

	public var animalContainer(get, set):DisplayObjectContainer;

	private function get_animalContainer():DisplayObjectContainer {
		return this._animalContainer;
	}

	private function set_animalContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._animalContainer = param1;
		return param1;
	}

	private var _wildToolBarContainer:DisplayObjectContainer;

	public var wildToolBarContainer(get, set):DisplayObjectContainer;

	private function get_wildToolBarContainer():DisplayObjectContainer {
		return this._wildToolBarContainer;
	}

	private function set_wildToolBarContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._wildToolBarContainer = param1;
		return param1;
	}

	// BeastAPI.as:61（issue #9：UIController 挂工具条为野兽背包容器）
	private var _beastPackContainer:DisplayObjectContainer;

	// BeastAPI.as:296-298/:386-388
	public var beastPackContainer(get, set):DisplayObjectContainer;

	private function get_beastPackContainer():DisplayObjectContainer {
		return this._beastPackContainer;
	}

	private function set_beastPackContainer(param1:DisplayObjectContainer):DisplayObjectContainer {
		this._beastPackContainer = param1;
		return param1;
	}

	// BeastAPI.as:49/:342/:472（issue #35 闭包成员补齐：ShopController.
	// onUnlockFishSuccess 与 UnlockFishWindow.onMaterialCrystalOver 的
	// 水晶名查询读 iniData。原版字段类型是 XML；E4X 取值由消费方按仓库
	// 先例等价遍历 haxe.Xml。原版 main3 全部脚本无 iniData 赋值点（仅
	// IGameAPI 声明 + 自身 setter）——getter 恒 null，消费方照原版在 null
	// 上抛错（见两处 PORT-NOTE）。issue #247：implements IBeastAPI 的
	// 编译契约强制——Haxe 接口实现是严格类型比对，Dynamic 形参不满足
	// `var iniData(get,set):Xml`（eval 探针实证：属性与存取器两侧都
	// 「Dynamic should be Xml」，Dynamic 统一规则对**接口成员比对**不
	// 生效）——存取器型参随接口落 Xml（原版 XML 真型，行为零差：两处
	// 消费点本就 cast 取用，写入面无现存调用）；背衬槽保持 Dynamic
	// （stub 形存留，牧场片接入时照实翻）。
	public var iniData(get, set):Xml;

	private var _iniData:Dynamic;

	private function get_iniData():Xml {
		return this._iniData;
	}

	private function set_iniData(param1:Xml):Xml {
		this._iniData = param1;
		return param1;
	}

	// BeastAPI.as:137（hideBeastPack：收起野兽背包 UI，牧场片接入时翻译）
	public function hideBeastPack():Void {}

	// BeastAPI.as（showBeastPack：展开野兽背包 UI，ToolBar 工具箱/野兽按钮
	// 调用，牧场片接入时翻译——issue #238 登记者、空体维持）
	public function showBeastPack():Void {}

	// BeastAPI.as:561（showFarmStage：从牧场切回农场场景，牧场片接入时翻译）
	public function showFarmStage():Void {}

	// BeastAPI.as:522（showWildStage：进野兽/野生动物场景，好友列表
	// FriendItemRender.onItemClicked 的 Status_u 分支调用，牧场片接入时翻译）
	public function showWildStage():Void {}

	// BeastAPI.as（registerEventListeners：挂牧场相关全局监听，牧场片翻译）
	public function registerEventListeners():Void {}

	// ———— issue #247 宿主契约编译闭环：以下为 implements IBeastAPI 的空体
	// 落地成员（壳 16 类消费面 + 接口全集），签名逐字对齐 main3 BeastAPI.as
	// 成员行——真实实现引用 Session/Settings/CmdBeastDefs/WildData/
	// WildCommand（牧场片范围外），行为随牧场片接入，本单只落编译契约 ————

	// IBeastAPI 本员（BeastAPI.as:499-501 士气经验）
	public function addMoralexp(param1:Int):Void {}

	// BeastAPI.as:119-125（野场状态刷新——CommonEvent 派发面）
	public function updateWildStatus(param1:Float):Void {}

	// BeastAPI.as:99-107（放养开放开关）
	public function openControlisOpen(param1:String):Bool {
		return false;
	}

	// BeastAPI.as:379-384（奖励事件桥——EvtAPI(REWARD_CHANGE) 派发面）
	public function showReward(param1:String):Void {}

	// BeastAPI.as:498-501（作物名查询）
	public function getProductName2(param1:Dynamic):String {
		return "";
	}

	// BeastAPI.as:236-242（偷取事件派发面）
	public function steal(param1:Dynamic):Void {}

	// BeastAPI.as:485-496（提示串三态 switch——默认支原文即空串；空体
	// 落默认值，不自造透传）
	public function tipString(param1:String):String {
		return "";
	}

	// BeastAPI.as:163-166（动物动画 URL——原版即空串返回）
	public function getAnimalURL(param1:String, param2:Int):String {
		return "";
	}

	// BeastAPI.as:145-153（狗在且饱才能用猎人）
	public var canUserHunter(get, never):Bool;

	private function get_canUserHunter():Bool {
		return false;
	}

	// BeastAPI.as:369-372（农场恒 1）
	public var ISFARM(get, never):Int;

	private function get_ISFARM():Int {
		return 1;
	}

	// BeastAPI.as:173-176（商店图标 URL——原版即空串返回）
	public function getShopIconUrl(param1:Float, param2:Bool = false):String {
		return "";
	}

	// BeastAPI.as:416-419（放养开放等级）
	public function getOpenExpLv(param1:String):Int {
		return 0;
	}

	// BeastAPI.as:450-452（水晶重载——WildData 桥，牧场片接入时翻译）
	public var reloadCrystal(never, set):Bool;

	private function set_reloadCrystal(param1:Bool):Bool {
		return param1;
	}

	// BeastAPI.as:454-457（猎犬 id）
	public var hunterId(get, never):Int;

	private function get_hunterId():Int {
		return 0;
	}

	// BeastAPI.as:127-130（黄钻开放等级）
	public function getOpenYellowLv(param1:String):Int {
		return 0;
	}

	// —— IGameAPI 散员（壳 16 类消费面含 postRequest/getURL/getMaterial/
	// appCurrentDomain/jsonDecode/addPrefix/serverTime/currentUser/hostFid/
	// cursorName/showTip/hideTip/setCursor/requestClass/pushToMaterialLib/
	// alertWindow）——

	// BeastAPI.as:89-92
	public function hideTip():Void {}

	// BeastAPI.as:168-171（RSLManager 符号请求桥）
	public function requestClass(param1:String, param2:Dynamic, param3:String = null, param4:Dynamic = null):Void {}

	// BeastAPI.as:172-175
	public var cursorArgument(get, never):Dynamic;

	private function get_cursorArgument():Dynamic {
		return null;
	}

	// BeastAPI.as:378-381
	public var friendFid(get, never):String;

	private function get_friendFid():String {
		return "";
	}

	// BeastAPI.as:114-117
	public function useSystemCurosr(param1:Bool):Void {}

	// BeastAPI.as:272-275
	public var hostFid(get, never):String;

	private function get_hostFid():String {
		return "";
	}

	// BeastAPI.as:249-259（ContentWindow 包装开窗——原版默认参 "野生动物"
	// 与 IGameAPI 接口的 "" 不一致（接口签名为准落地））
	public function open(param1:Sprite, param2:String, param3:String = "", param4:Dynamic = null, param5:Dynamic = null):Void {}

	// BeastAPI.as:594-597
	public var appCurrentDomain(get, never):ApplicationDomain;

	private function get_appCurrentDomain():ApplicationDomain {
		return null;
	}

	// BeastAPI.as:395-398
	public var swfUrl(get, never):String;

	private function get_swfUrl():String {
		return "";
	}

	// BeastAPI.as:503-520（CmdBeastDefs/NetHelper 命令桥——common="mc" 语义
	// 标记形参原样，spec note 3）
	public function postRequest(param1:String, param2:Dynamic, param3:Dynamic, param4:String = null, param5:String = "farm"):Void {}

	// BeastAPI.as:93-96
	public var cursorName(get, never):String;

	private function get_cursorName():String {
		return "";
	}

	// BeastAPI.as:231-234
	public function openForName(param1:String, param2:Dynamic = null):Void {}

	// BeastAPI.as:475-478（`return Utils.addPrefix(param1)` 一行透传——
	// 本成员**不能空体**（#247 implement attempt 1 的 web-smoke 实证）：
	// 空体 "" 进 URLLoader 会被浏览器按「空相对 URL」解析成页面自身 URL
	// ——XHR 200 拉回 index.html，WildShell.onComplete 的 Xml.parse 在
	// HTML 上抛 XmlParserException、整站炸。透传后 beastConfigUrl 是后端
	// 下发的绝对 URL 原样发出：配置 xml 由 libraries.xml 的 <assets>
	// rename 行服侍（产物树 home/qqfarm/core/module/mc/farm/wild/
	// wild_v_37.xml，与后端 URL 逐字对齐——静默 404 不是验收等价态，
	// 浏览器级 console.error 在 web-smoke 判死，详见 handbook/
	// architecture/wildshell.md「配置 xml 服侍面」节）。Utils.addPrefix
	// 在 main3 内、已译可用，不构成「随片接入」行为）
	public function addPrefix(param1:String):String {
		return common.misc.Utils.addPrefix(param1);
	}

	// BeastAPI.as:261-265
	public function setUser(param1:Dynamic):Void {}

	// BeastAPI.as:532-538
	public var version(get, never):String;

	private function get_version():String {
		return "";
	}

	// BeastAPI.as:396-399
	public function setExpressUser(param1:Dynamic):Void {}

	// BeastAPI.as:546-549
	public function getMaterialClass(param1:String):Class<Dynamic> {
		return null;
	}

	// BeastAPI.as:401-404（Utils.getMaterial 桥——壳素材消费面）
	public function getMaterial(param1:String):DisplayObject {
		return null;
	}

	// BeastAPI.as:311-314
	public function showTip(param1:String, param2:Dynamic):Void {}

	// BeastAPI.as:406-409
	public function addMoney(param1:Dynamic):Void {}

	// BeastAPI.as:316-319
	public function openShop(param1:Int):Void {}

	// BeastAPI.as:301-304
	public function isMe():Bool {
		return false;
	}

	// BeastAPI.as:541-544
	public function closeForName(param1:String, param2:Dynamic = null):Void {}

	// BeastAPI.as:570-573
	public var currentUser(get, never):Dynamic;

	private function get_currentUser():Dynamic {
		return null;
	}

	// BeastAPI.as:431-442
	public function openConfirmWindow(param1:Dynamic, param2:Dynamic, param3:Dynamic, param4:Bool = true):Void {}

	// BeastAPI.as:272-294
	public function setCursor(param1:String, param2:Dynamic = null, param3:String = null):Void {}

	// BeastAPI.as:328-331
	public var reloadUserCrop(never, set):Bool;

	private function set_reloadUserCrop(param1:Bool):Bool {
		return param1;
	}

	// BeastAPI.as:326-328（原版即空体——素材库注册面在本端口是
	// MaterialLib 侧事，ModuleLoader 消费点经本空桥照原文静默）
	public function pushToMaterialLib(param1:ApplicationDomain):Void {}

	// BeastAPI.as:374-377
	public var reloadUserSeed(never, set):Bool;

	private function set_reloadUserSeed(param1:Bool):Bool {
		return param1;
	}

	// BeastAPI.as:330-338
	public function alertWindow(param1:String, param2:String, param3:Bool = false):Void {}

	// BeastAPI.as:414-417
	public var host(get, never):Dynamic;

	private function get_host():Dynamic {
		return null;
	}

	// BeastAPI.as:433-436
	public var serverTime(get, never):Float;

	private function get_serverTime():Float {
		return 0;
	}

	// BeastAPI.as:360-377
	public function floatWindow(param1:String, param2:String = "info"):Void {}

	// BeastAPI.as:132-135（com.adobe.serialization.json 一行透传——shell
	// 的 weapon rect JSON 链消费面）
	public function jsonDecode(param1:String):Dynamic {
		return null;
	}

	// BeastAPI.as:142-145
	public function close(param1:Sprite):Void {}

	// BeastAPI.as:188-208（素材 URL 拼装面——wildanimal/wildaweapon 前缀）
	public function getURL(param1:String, param2:Dynamic = null):String {
		return null;
	}

	// BeastAPI.as:572-575
	public function getMaterialMC(param1:String):MovieClip {
		return null;
	}

	// BeastAPI.as:458-461
	public var hostLevel(get, never):Int;

	private function get_hostLevel():Int {
		return 0;
	}

	// BeastAPI.as:587-602（好友查询 + 非好友告警面）
	public function getFriendByFid(param1:Int):Dynamic {
		return null;
	}

	// BeastAPI.as:566-570
	public function refreshFriendsList(param1:Bool):Void {}
}
