package module.shop.widgets;

import com.qzone.qui.utils.FrameTimer;
import entities.ShopFish;
import openfl.display.Stage;
import support.FakeStage;
import utest.Assert;

/**
 * module.shop.widgets.FishItem 重入纯逻辑（issue #325 write-tests，前两用例
 * 对修复前实现失败）：鱼苗页瓦片与 CropItem 同形的重复添加——早退门
 * `param1 == null || param1 == _item && this._loaded == true`（FishItem.as:48-52）
 * 同样要 _loaded（1000ms delaySetCrop，:62-63 挂/:38-45 置位），TileList
 * 滚出滚回的重入（TileList.as:148-149 的 null 写 + :132-135 同 data 重写）
 * 把 set_data 重跑一遍：_lock 0/2 分支每次 getMaterial 取新实例再 addChild
 * （:68/:71、:79/:82），旧锁角标不摘——原位叠一层。
 *
 * 期望值出处：legacy/decompiled/shop_v_7/scripts/module/shop/widgets/
 * FishItem.as（早退门 :48-52、clearTimer/setTimeout :62-63、switch(_lock)
 * :64-87：case 0 FishLocked :68-71 / case 1 只写 filters :74-77 / case 2
 * FishUnlock :79-82）；payload 键契约 entities/ShopFish.as:33-44（fid/
 * lock/type）。TileList 滚出滚回写序同 CropItemTest 类头（:148-149/:132-135）。
 *
 * 锚说明：FishLocked/FishUnlock 在 src/ 只有运行期反射引用（getMaterial），
 * 保活靠 SymbolClass.dceAnchor 表——该表 #if !eval，eval 上零编译期引用的
 * 类 Type.resolveClass 恒 null（ModuleShopTest:41 同前提），锁角标进不了
 * 显示树、重复添加就不可观察。真目标由锚表代劳；本测试类静态 Class 字段
 * 引用把「符号类在注册域里」补进 eval（等价于锚表那一行的效果），驱动才
 * 与真机同形。角标壳 eval 构造不抛（SymbolClass.bind 的 eval 分支留痕即返）。
 *
 * 驱动说明：同 CropItemTest——一次 ENTER_FRAME 都不派发，1000ms 数学上
 * 不可到期（「不等满 1 秒」按构造成立）；锁角标按类型计数（isOfType），
 * 不读私有 _lockIcon。锁图标坐标原版即不设（恒 0,0 落瓦片原位），可观察
 * 差异只有个数——重复添加＝原位叠加。
 */
class FishItemTest {
	// 锚（见类头说明）：SymbolClass.hx dceAnchor 表 #if !eval 的 FishLocked/
	// FishUnlock 两行在 eval 侧的替位
	static var anchorLocked:Class<Dynamic> = FishLocked;
	static var anchorUnlock:Class<Dynamic> = FishUnlock;

	// FrameTimerTest 同款（CropItemTest 同）
	static var stage:Stage = null;

	public function new() {}

	public function setup() {
		if (stage == null) {
			stage = FakeStage.make(30);
			FrameTimer.init(stage);
		}
	}

	private function iconCount(item:FishItem, iconType:Dynamic):Int {
		var n:Int = 0;
		for (i in 0...item.numChildren) {
			if (Std.isOfType(item.getChildAt(i), iconType)) {
				n++;
			}
		}
		return n;
	}

	// case 0（FishItem.as:65-72）：锁定鱼重入后 FishLocked 仍只有一个。
	// 修复前实测两个 → 红
	public function test_reentry_locked_fish_keeps_single_lock_icon() {
		var item = new FishItem();
		// ShopFish.as:33-44 键契约（fid/lock/type）；lock=0 即锁定档
		var fish = new ShopFish({fid: 5, lock: 0, type: 1});
		item.data = fish;
		Assert.equals(1, iconCount(item, FishLocked)); // 首写一个（现状即绿）
		item.data = null; // TileList.as:149 滚出视口：清定时器不动显示树
		item.data = fish; // TileList.as:133 同 data 重写，_loaded 仍 false → 重跑
		Assert.equals(1, iconCount(item, FishLocked)); // 修复前两个（原位叠加）→ 红
		item.data = null; // 清掉重挂的 1000ms 表项
	}

	// case 2（FishItem.as:77-84）：可解锁鱼重入后 FishUnlock 仍只有一个。
	// 修复前实测两个 → 红
	public function test_reentry_unlockable_fish_keeps_single_lock_icon() {
		var item = new FishItem();
		var fish = new ShopFish({fid: 6, lock: 2, type: 1});
		item.data = fish;
		Assert.equals(1, iconCount(item, FishUnlock)); // 首写一个（现状即绿）
		item.data = null;
		item.data = fish;
		Assert.equals(1, iconCount(item, FishUnlock)); // 修复前两个 → 红
		item.data = null;
	}

	// case 1（FishItem.as:74-77）：可买档只写 filters，重入不落任何锁角标
	// ——现状即绿护网：修复在 _lockIcon 上的动作不得让 case 1 长出角标
	public function test_reentry_buyable_fish_never_gains_lock_icon() {
		var item = new FishItem();
		var fish = new ShopFish({fid: 7, lock: 1, type: 1});
		item.data = fish;
		Assert.equals(0, iconCount(item, FishLocked));
		Assert.equals(0, iconCount(item, FishUnlock));
		item.data = null;
		item.data = fish;
		Assert.equals(0, iconCount(item, FishLocked)); // 重入也不落角标
		Assert.equals(0, iconCount(item, FishUnlock));
		item.data = null;
	}
}
