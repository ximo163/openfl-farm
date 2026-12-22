package module.mainScene.npc.widgets;

import com.qzone.corelib.net.RSLManager;
import com.qzone.qfa.model.AppData;
import common.CommonData;
import common.GetCropID;
import module.FarmApplication;
import openfl.system.ApplicationDomain;
import utest.Assert;

/**
 * DogRender 看门狗矢量装配行为（issue #301 完成标准 2：素材在时
 * vectorCartoon 装配路径正确）。
 *
 * 出处（逐字钉面）：
 * - legacy/decompiled/main3_v_221/scripts/module/mainScene/npc/widgets/
 *   DogRender.as:22-37（ctor：param1 > Consts.DECOR_DOG_BASE_ID 80000 减基值
 *   （Consts.as:496 = src/common/Consts.hx:347 装饰狗 id 跨位）、
 *   _id = param1.toString()、反射键 "FDog"+_id、300ms 加载条定时器、
 *   requestClass(键, init, idToDogUrl URL)）
 * - DogRender.as:46-66（init：vectorCartoon = RSLManager.getMaterial("FDog"
 *   +_id) as MovieClip；非 null 才 x = startX+distance+1（200+50+1=251）、
 *   y = 200、addChild；尾行 mouseEnabled/mouseChildren 双 false 无条件写）
 * - DogRender.as:73-83（get id 直通 _id）
 *
 * 【eval 无注册域的驱动（ResearchAnimalWin.hx:49-50 头注同款先例的反向
 * 运用）】eval 上 shim 符号类编译期零引用不进类型表（dceAnchor 是
 * #if !eval），Type.resolveClass 探不到真 shim——但 ApplicationDomain
 * 两个方法本来就只是 resolveClass（openfl 9.5.2 ApplicationDomain.hx:
 * 93-112，MaterialFakes 头注同机制），把名字面相同的假面 FDog9999
 * 锚进编译表后，resolveClass("FDog9999") 即命中：这就是「素材在」的
 * 等价物（shim 符号类编译期注册 = 移植版的「素材在」）。9999 不在
 * dog_info 29 号域内（nc_data.php:7525-7559），不与真家族撞名。
 * 因此本测试对 implement 前后的 DogRender 原文均即绿——DogRender 逐字
 * 照译无缺陷，静默消失的根因全在 shim 缺席（FDogMaterialLibrariesTest
 * 覆盖门面），本文件钉的是「素材一旦在，装配路径必须正确」的行为面与
 * 「素材缺席即原版等价静默」的对照面。
 *
 * 驱动链说明：ctor 里 idToDogUrl 读 theApp.model（GetCropID.hx:493-498），
 * 按 GetCropIDTest 先例钉 FarmApplication + AppData（dog_info 置 null →
 * URL ""——requestClass 的反射名经假面命中，走 :133 getClass 短路同步
 * 回调 init，URL 不参与）。requestClass 读 RSLManager.applicationDomain
 * （null 即空指针炸），按 CardsGameWindowTest 先例钉 currentDomain 并
 * 恢复原值。init 同步跑完即 clearTimeout 摘掉 300ms 加载条定时器，
 * showLoading/FarmLoading 不进断言面。
 */
@:access(module.mainScene.npc.widgets.DogRender)
class DogRenderTest {
	// 假面编译锚（见类头）：零静态引用不进 eval 编译表，resolveClass 得
	// null（MaterialFakes 头注机制）。静态初始化器求值即把 FDog9999 拉入表。
	static var anchorFDog:Array<Class<Dynamic>> = [FDog9999];

	var savedDomain:ApplicationDomain;
	var savedRsl:RSLManager;
	var savedApp:Dynamic;

	public function new() {}

	public function setup() {
		savedDomain = RSLManager.applicationDomain;
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		savedRsl = CommonData.rslManager;
		CommonData.rslManager = RSLManager.getInstance();
		savedApp = GetCropID.theApp;
		GetCropID.theApp = new FarmApplication();
		// URL "" 形态（GetCropIDTest teardown 同款）：requestClass 的反射名
		// 假面命中走短路，URL 不参与；不置 null 时若残留真 dog_info，URL 非空
		// 会走 rslLoader 网络加载支路、init 不再同步回调
		AppData.gi().setData("dog_info", null);
	}

	public function teardown() {
		RSLManager.applicationDomain = savedDomain;
		CommonData.rslManager = savedRsl;
		GetCropID.theApp = savedApp;
		AppData.gi().setData("dog_info", null);
	}

	// 素材在（假面命中）：init 的装配路径逐字钉——vectorCartoon 非空、
	// x = 200+50+1 = 251 / y = 200（DogRender.as:65-66 的 startX+distance+1，
	// AS3 实例 const :14-15）、入树、mouseEnabled/mouseChildren 双 false
	//（:69-70 无条件尾写）
	public function test_init_with_material_assembles_vector_cartoon() {
		var dr = new DogRender(9999);

		Assert.notNull(dr.vectorCartoon);
		Assert.isTrue(Std.isOfType(dr.vectorCartoon, openfl.display.MovieClip));
		Assert.equals(251, dr.vectorCartoon.x); // startX 200 + distance 50 + 1
		Assert.equals(200, dr.vectorCartoon.y);
		Assert.isTrue(dr.contains(dr.vectorCartoon));
		Assert.equals(1, dr.numChildren);
		Assert.isFalse(dr.mouseEnabled);
		Assert.isFalse(dr.mouseChildren);
	}

	// 装饰狗 id 跨位（DogRender.as:24-27）：param1 = 80000+9999 减基值后与
	// 直号同素材——_id 归一到 "9999"，反射键 "FDog9999" 命中假面，
	// vectorCartoon 同样装配；get id（:73-83）直通归一后的串
	public function test_decor_dog_base_id_normalizes_to_same_material() {
		var dr = new DogRender(80000 + 9999); // Consts.hx:347 DECOR_DOG_BASE_ID

		Assert.equals("9999", dr.id);
		Assert.notNull(dr.vectorCartoon);
		Assert.equals(251, dr.vectorCartoon.x);
	}

	// 直号不跨位：param1 = 9999 ≤ 80000 不减——get id 直通 "9999"
	public function test_direct_id_passes_through() {
		var dr = new DogRender(9999);
		Assert.equals("9999", dr.id);
	}

	// 素材缺席对照面（issue #301【未知面】3：原版 :46-66 init 同款 null 门，
	// 消失本身就是缺素材的等价路径）：9998 无假面无 shim → getClass null →
	// URL "" 空串早退（RSLManager.hx:145-148），init 永不回调——
	// vectorCartoon 恒 null、零子件、mouse 双开保持默认 true（:69-70 的
	// 尾写在 init 里，不回调即不写）。静默：不崩、不派发。
	public function test_missing_material_stays_silently_empty() {
		var dr = new DogRender(9998);

		Assert.isNull(dr.vectorCartoon);
		Assert.equals(0, dr.numChildren);
		Assert.isTrue(dr.mouseEnabled);
		Assert.isTrue(dr.mouseChildren);
	}
}
