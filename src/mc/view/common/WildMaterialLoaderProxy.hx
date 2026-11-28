package mc.view.common;

/**
 * mc.view.common.WildMaterialLoaderProxy —— WildMaterialLoaderProxy.as 的
 * 签名面 stub（issue #89 write-tests；真身归 activities 模块「wild 野兽」
 * 子系统，见 spec/modules/activities.json mc.view.common.WildMaterialLoaderProxy
 * ——非 #89 翻译范围，本 stub 只为牧场商店窗编译链而落，BeastAPI 先例）。
 * 野生动物/武器素材加载代理：setContent 按 type 分派
 * （wild_animal/wild_animal_big/wild_drop/weapon）。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/common/WildMaterialLoaderProxy.as。
 */
@:keep
class WildMaterialLoaderProxy extends MaterialLoaderProxy {
	public function new() {
		super();
	}

	// WildMaterialLoaderProxy.as:51-72（setContent——super 后按 type 分派
	// 野兽素材加载；牧场商店武器（appid==353）图标通道）
	override public function setContent(param1:String, param2:Int, param3:Dynamic = null, param4:Bool = false, param5:Bool = false,
			param6:Bool = false, param7:Bool = false):Void {
		throw new openfl.errors.Error("not implemented");
	}
}
