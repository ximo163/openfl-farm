package mc.fBridge;

/**
 * mc.fBridge.EventRecorder —— 编译 stub（范围外依赖，后续模块充真身）。
 * 本类是 mcloader_v_53 加载链提供的外部依赖（spec/modules/pasture.json
 * notes：「外部依赖……不在 805 类内」），Master2 的 RequestManager.as:96/
 * :113 以包内非限定名引用（MC_SNOW/FAULT_SNOW_ENTER/FAULT_SNOW_STEAL 常量
 * 与 recordErrorEvent 上报）。本 stub 只为 mc.FBridge 网络片的编译链而落，
 * 成员签名逐字取自 mcloader 反编译原文，mcloader 模块立项时归并复审充
 * 真身。legacy/decompiled/mcloader_v_53/scripts/mc/FBridge/EventRecorder.as。
 *
 * recordErrorEvent 体空：no-qq-telemetry 偏差（spec/deviations.json）下
 * 上报出口本就不发送，空体即终态行为——mcloader 片充真身时按原文恢复
 * 概率采样与 record 通道（出口同样按偏差禁用），调用点行为不变。
 *
 * PORT-NOTE(命名)：原包 `mc.FBridge` 的 FBridge 段首字母大写，Haxe 包段
 * 必须小写开头，落 `fBridge`（windowControl 同款先例，deviations 候选）。
 */
@:keep
class EventRecorder {
	// EventRecorder.as:41/47-48（mcloader_v_53 行号；MC_SNOW 是 var 非
	// const，FAULT_SNOW_ENTER/FAULT_SNOW_STEAL 是 const——原文如此）
	public static var MC_SNOW:String = "160029";
	public static final FAULT_SNOW_ENTER:Int = 17;
	public static final FAULT_SNOW_STEAL:Int = 18;

	// EventRecorder.as:30/34/36/38/40/42/86/140（issue #88 命令层
	// FarmCommand 应答上报点需要常量签名；均为 static var / const 原样，
	// FAULT_ERROR 是 const——原文如此）
	public static var MC_REPERTORY_PCAKAGE:String = "19116";
	public static var MC_STEAL_PRODUCT:String = "19117";
	public static var MC_POST_PRODUCT:String = "19118";
	public static var MC_HARVEST_PRODUCT:String = "19119";
	public static var MC_CLEAR_FLY:String = "19120";
	public static var MC_CLEAR_BB:String = "19121";
	public static var DENSHED_SUCCESS_BUYBYGOLD:String = "160527";
	public static final FAULT_ERROR:Int = 14;

	// EventRecorder.as:134（issue #513 FarmWorld 启动链的四处 record 消费：
	// FarmWorld.as:171/:223/:246/:256——LOAD_INIT_THINGS 是 const，static
	// final 原文如此；spec/modules/pasture-boot.json notes 1 指定的补位件）
	public static final LOAD_INIT_THINGS:String = "160712";

	// EventRecorder.as:24/26/28/32/46/74/76/88/108/110/112/114/142/150
	// （issue #88 命令层 MainCommand 应答上报点需要常量签名；static var /
	// const 原样——原文如此）
	public static var MC_ENTER:String = "19112";
	// EventRecorder.as:56（issue #93 MyIconBar.getPostDataFn 的
	// have_new_warnmsg 上报点消费；static var 原文如此）
	public static var CHEAT_NC:String = "160223";
	public static var MC_GET_EXP:String = "19113";
	public static var MC_REPERTORY_ANIMAl:String = "19114";
	public static var MC_ANIMAL:String = "19115";
	public static var MC_STEALFLAG:String = "160058";
	public static var SUCCESS_BUYZS:String = "160468";
	public static var SUCCESS_BUYDJ:String = "160469";
	public static var DENSHED_SUCCESS_BUYBYQD:String = "160528";
	public static var FEBRUARY_GIFT1_BUY:String = "160580";
	public static var FEBRUARY_GIFT2_BUY:String = "160581";
	public static var DENSHED_SUCCESS_HIREDEN:String = "160582";
	public static var DENSHED_SUCCESS_HIRESHED:String = "160583";
	public static final FAULT_SESSION:Int = 15;
	public static final FAULT_FLAG_STEAL:Int = 19;

	// EventRecorder.as:62/64/66/68/70/124/126/128/130（issue #89 商店窗
	// 罐头/装饰购买埋点与限时特卖开窗埋点需要常量签名；static var 原样
	// ——原文如此）
	public static var QD_BUYGT:String = "160463";
	public static var QD_BUYGZ:String = "160464";
	public static var CFT_BUYGT:String = "160462";
	public static var CFT_BUYGZ:String = "160465";
	public static var CFT_BUYZS:String = "160467";
	public static var QD_BUYZS:String = "160466";
	public static var LIMIT_SALES_OPEN_1107:String = "160693";
	public static var LIMIT_SALES_OPEN_1108:String = "160694";
	public static var LIMIT_SALES_OPEN_1109:String = "160695";
	public static var LIMIT_SALES_OPEN_1110:String = "160696";

	// EventRecorder.as:90-96/120-122（mcloader_v_53 行号；issue #91 科研窗
	// ResearchWin 沙漏扣时分档上报与窝/棚开窗埋点需要常量签名；static var
	// 原样——原文如此）
	public static var DENSHED_HOUSEGLASS_1:String = "160530";
	public static var DENSHED_HOUSEGLASS_2:String = "160529";
	public static var DENSHED_HOUSEGLASS_3:String = "160531";
	public static var DENSHED_HOUSEGLASS_4:String = "160532";
	public static var OPEN_RESEARCH_WIN_WO:String = "160690";
	public static var OPEN_RESEARCH_WIN_PENG:String = "160691";

	// EventRecorder.as:98/164（mcloader_v_53 行号；issue #92 DiyScene
	// reclaimPay 的窝棚升级埋点需要常量签名；DENSHED_UPDATEBUTTON 是
	// static var、PGVID_UPDATEDENSHED 是 const——原文如此）
	public static var DENSHED_UPDATEBUTTON:String = "160558";
	public static final PGVID_UPDATEDENSHED:String = "ISD.SNSAPP.PASTURE.UPDATEDENSHED";

	// EventRecorder.as:100/102/166/168（mcloader_v_53 行号；issue #92
	// UpdataDen 连续升级翻倍价的埋点链需要常量签名；前两条 static var、
	// PGVID 两条 const——原文如此）
	public static var DENSHED_DOUBLEINPRICE:String = "160559";
	public static var DENSHED_DOUBLEINPRICE_SURE:String = "160560";
	public static final PGVID_DOUBLE_IN_PRICE:String = "ISD.SNSAPP.PASTURE.DOUBLE_IN_PRICE";
	public static final PGVID_DOUBLE_IN_PRICE_SURE:String = "ISD.SNSAPP.PASTURE.DOUBLE_IN_PRICE_SURE";

	public function new() {}

	// EventRecorder.as:314-331（签名逐字；体空见类头注——param4 原文
	// 默认 null 照抄）
	public static function recordErrorEvent(param1:String, param2:Float, param3:Int, param4:String = null):Void {}

	// EventRecorder.as:392-404（recordMultiValueInCode(param1:String,
	// param2:String)——issue #87 AppHelper.reportReturnCode 编译链需要
	// 签名；体空同 recordErrorEvent 条：no-qq-telemetry 偏差下上报出口
	// 本就不发送，空体即终态行为，mcloader 片充真身时按原文恢复概率
	// 采样与 record 通道）
	public static function recordMultiValueInCode(param1:String, param2:String):Void {}

	// EventRecorder.as:333（recordSueecssEvent(param1:String, param2:Number,
	// param3:String = null, param4:int = 0)——issue #88 命令层
	// TaskCommand/ToolCommand/DonateAnimalCommand 等成功上报点需要签名；
	// 体空同 recordErrorEvent 条：no-qq-telemetry 偏差下上报出口本就不
	// 发送，空体即终态行为，mcloader 片充真身时按原文恢复 record 通道）
	public static function recordSueecssEvent(param1:String, param2:Float, param3:String = null, param4:Int = 0):Void {}

	// EventRecorder.as:211-225（pgvSendClick(param1:String)——issue #92
	// DiyScene reclaimPay 编译链需要签名；体空同 recordErrorEvent 条：
	// no-qq-telemetry 偏差下 hottag 上报出口本就不发送，空体即终态行为，
	// mcloader 片充真身时按原文恢复 ExternalInterface 取 pgv_pvid +
	// sendToURL 通道——出口同样按偏差禁用）
	public static function pgvSendClick(param1:String):Void {}
}
