package shim;

import module.health.HealthController;
import module.quickshoot.QuickShootController;
import module.quickshoot.QuickShootWrapper;

// 快速拍照/健康模式族 dce 锚块（issue #246，手写——5 条，不走
// gen_crop_stage_shims.py 的作物族生成器）。锚机制与 SymbolClass.dceAnchor /
// DceAnchorCropStage 同形：本块 entries() 的返回值被 SymbolClass.bindAny
// 的合并循环消费（启动链必达），锚数组字面量在「被调用的方法体」里才进
// -dce full 产物。eval 是「无资源」环境，整类按同款条件编译排除。
//
// 成员两类：
// 1. module.quickshoot.QuickShootController + module.health.HealthController
//    ——翻译真身，但本 issue 是休眠交付（不接线，main3 侧 ModuleQuickShoot
//    桩零改动）：原版拉起链是 ModuleQuickShoot.onModuleLoadSuccess 反射取
//    类（一个模块桩拉两个控制器，spec/modules/quickshoot-ui.json note 0/8），
//    全工程零编译期引用，不锚即被裁，立项要求点名锚住。模块内其余类
//    （HealthModel/HealthView/HealthConfirmWindow/QuickShootWindow/ComboBox/
//    List/ComboBoxDefaultSkin 及三个皮肤符号 shim）经两控制器的构造链编译期
//    可达，不重复进锚。
// 2. module.quickshoot.QuickShootWrapper——swf 入口壳（[SWF] 元数据宿主，
//    休眠交付零实例化）+ CameraShootWindow/CameraShootLogo 素材符号 shim
//    ——只经反射字符串取用（Utils.getMaterial → Type.resolveClass），零编译
//    期引用（ButtonGreen/CardsGameWindow 先例）。
#if !eval
class DceAnchorQuickShoot {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				QuickShootController,
				HealthController,
				QuickShootWrapper,
				CameraShootWindow,
				CameraShootLogo
			];
		}
		return anchor;
	}
}
#end
