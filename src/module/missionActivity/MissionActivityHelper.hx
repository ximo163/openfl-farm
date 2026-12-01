package module.missionActivity;

/**
 * module.missionActivity.MissionActivityHelper —— MissionActivityHelper.as
 * 的签名面 stub（issue #89 write-tests；真身归 activities 模块「任务活动」
 * 子系统，见 spec/modules/activities.json module.missionActivity.MissionActivityHelper
 * ——非 #89 翻译范围，本 stub 只为牧场商店窗编译链而落，BeastAPI 先例）。
 * 原类 extends AllianceAppHelper implements IMissionActivityAppHelper——
 * 两者同属 activities 模块未译，stub 不建继承链、只保被消费的签名。
 * legacy/decompiled/Master2_v_142/scripts/module/missionActivity/MissionActivityHelper.as。
 */
@:keep
class MissionActivityHelper {
	// MissionActivityHelper.as:28（LEFT_PANE——MyIconBar ctor 把左下
	// 图标条 Pane 写进来（issue #93 消费），addToPane 的真身入列通道；
	// static var 原文如此）
	public static var LEFT_PANE:cn.snowkit.containers.Pane;

	// MissionActivityHelper.as:28-30
	private static var instance:MissionActivityHelper;

	public function new() {}

	// MissionActivityHelper.as:37-43（gi——单例通道）
	public static function gi():MissionActivityHelper {
		if (instance == null) {
			instance = new MissionActivityHelper();
		}
		return instance;
	}

	// MissionActivityHelper.as:163-181（buyActivityItemHydra——
	// ShopTinWindow.useQdBuy/useCFTBuy 与 ShopTinTile.tileChildClick 的
	// tp==1 活动物购买通道，postRequest2 "price_goods" 八键拼装）
	public function buyActivityItemHydra(param1:Int, param2:Int, param3:Int, param4:Int, param5:Dynamic = null):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
