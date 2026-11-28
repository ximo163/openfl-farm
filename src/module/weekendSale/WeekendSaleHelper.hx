package module.weekendSale;

/**
 * module.weekendSale.WeekendSaleHelper —— WeekendSaleHelper.as 的签名面
 * stub（周末特卖模块数据持有者，真身随活动模块片翻译——非 issue #88/#89
 * 范围；#88 ModuleManager.checkSubModule 的 ids 写面需要静态字段签名，
 * #89 牧场商店窗需要 avaliable/getProductPrice/weekendSaleProdFilter
 * 三个签名面）。
 * 字段逐字取自
 * legacy/decompiled/Master2_v_142/scripts/module/weekendSale/WeekendSaleHelper.as:7-30。
 */
@:keep
class WeekendSaleHelper {
	// WeekendSaleHelper.as:7
	public static var products:Array<Dynamic>;

	// WeekendSaleHelper.as:9
	public static var model:Dynamic;

	// WeekendSaleHelper.as:11
	public static var freeCard:Bool;

	// WeekendSaleHelper.as:12
	public static var cards:Int;

	// WeekendSaleHelper.as:14
	public static var ids:Array<Dynamic>;

	// WeekendSaleHelper.as:20（activityName "weekendSale" 小写——
	// checkSubModule 的 @name 比对键）
	public static var activityName:String = "weekendSale";

	// WeekendSaleHelper.as:22-28
	public static var cardId:Int = 34;
	public static var freeDardId:Int = 35;
	public static var cardType:Int = 7;
	public static var cardCategory:String = "items";
	public static var shareUrl:String = "cgi_qzshare_onekey";

	// WeekendSaleHelper.as:30
	public static var avaliable:Bool = false;

	public function new() {}

	// WeekendSaleHelper.as:36-54（getProductPrice——avaliable&&model.canSell
	// 时按 products 内 cId+param3 匹配取 param1[param2]*times，否则原价）
	public static function getProductPrice(param1:Dynamic, param2:String = "price", param3:Int = 0):Float {
		throw new openfl.errors.Error("not implemented");
	}

	// WeekendSaleHelper.as:56-75（weekendSaleProdFilter——avaliable 且
	// cId 命中 ids 时返回 false（过滤掉），否则 true；Array.filter 回调
	// 签名 (element, index, array)）
	public static function weekendSaleProdFilter(param1:Dynamic, param2:Int, param3:Array<Dynamic>):Bool {
		throw new openfl.errors.Error("not implemented");
	}
}
