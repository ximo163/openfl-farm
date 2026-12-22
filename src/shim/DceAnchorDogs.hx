package shim;

// 看门狗矢量符号双族 dce 锚块（issue #301，tools/gen_dog_shims.py 整体
// 重写——勿手改）：FDog<num> 场景矢量档 + Dog<num> 小店立绘档共 58 个
// 素材 shim（nc_data.php:7525-7559 dog_info 29 条 × asset_id.b/s 双档）。
// 锚机制与 SymbolClass.dceAnchor / DceAnchorCropStage 同形：本块 entries()
// 的返回值被 SymbolClass.bindAny 的合并循环消费（启动链必达），锚数组
// 字面量在「被调用的方法体」里才进 -dce full 产物；族内 shim 各自 @:keep
// 保命。eval 是「无资源」环境，整类按同款条件编译排除（dog 族行为测试
// 走编译期假面 FDog9999，见 test/module/mainScene/npc/widgets/DogRenderTest.hx
// 头注）。不并进 SymbolClass.dceAnchor 单数组——#215 巨型 TU 先例的防洪
//（种子族先例：族锚独立分块）。
#if !eval
class DceAnchorDogs {

	private static var anchor:Array<Class<Dynamic>>;

	public static function entries():Array<Class<Dynamic>> {
		if (anchor == null) {
			anchor = [
				FDog1, Dog1, FDog2, Dog2, FDog3, Dog3,
				FDog4, Dog4, FDog5, Dog5, FDog6, Dog6,
				FDog7, Dog7, FDog10, Dog10, FDog12, Dog12,
				FDog13, Dog13, FDog14, Dog14, FDog15, Dog15,
				FDog16, Dog16, FDog17, Dog17, FDog18, Dog18,
				FDog20, Dog20, FDog22, Dog22, FDog23, Dog23,
				FDog90, Dog90, FDog91, Dog91, FDog92, Dog92,
				FDog93, Dog93, FDog94, Dog94, FDog95, Dog95,
				FDog96, Dog96, FDog97, Dog97, FDog98, Dog98,
				FDog99, Dog99, FDog100, Dog100,
			];
		}
		return anchor;
	}
}
#end
