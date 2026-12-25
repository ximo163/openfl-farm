package module.shop.widgets;

import com.qzone.qui.utils.FrameTimer;
import entities.Seed;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.display.Stage;
import support.FakeStage;
import utest.Assert;

/**
 * module.shop.widgets.CropItem 重入纯逻辑（issue #325 write-tests，除注明
 * 「现状即绿护网」外对修复前实现失败）：商店种子页瓦片 TileList 滚出/滚回
 * 的重入序列里绿标与角标只加不删。
 *
 * 重入序列的出处：TileList.layout 视口外摘条目时写 `data = null`
 * （legacy/decompiled/main3_v_221/scripts/com/qzone/qui/containers/
 * TileList.as:148-149），滚回来时对同一 data 对象重写（TileList.as:132-135
 * ——_data 槽位持有的对象即首次写入的那个）。CropItem 的早退门
 * `param1 == null || param1 == _item && this._loaded == true`（CropItem.as:58-62）
 * 要求 _loaded 才免重跑，而 _loaded 要等 1000ms 的 delaySetCrop（:71-72
 * 挂表、:144-152 置位）；null 写把定时器摘了（:58-62 走 clearTimer），
 * 1 秒内滚回的条目把 set_data 装配段整段重跑——addGreenIcon 每次新建
 * Sprite 直接 addChild（:156/:162）不摘旧标，标记分支同样（:76/:81/:86/:91）。
 * 旧绿标里的 TextField 默认宽 100（:163 未设宽），把瓦片撑宽后，新标的
 * `x = this.width - 36`（:160）落在更右——绿标向右排成一串（owner
 * 2026-12-23 真机反馈）。
 *
 * 驱动说明：不搭 TileList 真身（瓦片虚拟化要 skin/滚动矩形/行分组），直接
 * 按它的写序驱动 data。FrameTimer 帧驱动（onEnterFrame 是唯一触发器，
 * FrameTimer.hx:108-125），本类一次 ENTER_FRAME 都不派发——1000ms 数学上
 * 不可到期，即 issue 的「不等满 1 秒」；帧换算数学归 FrameTimerTest 管，
 * 此处不重复。set_data 全程不碰网络/真实时间，绿标识别只按显示树形态
 * （Sprite 子件挂 text=="有机" 的 TextField，:156/:165——瓦片上没有第二个
 * 该形态子件），不读私有 _icon（它被覆盖正是缺陷本体，见组合用例）。
 * eval 上 ItemBg 经 getMaterial 反射取（BaseTileItem createBackground），
 * 零编译期引用的类 resolveClass 恒 null（ModuleShopTest:41 同前提）→ _bg
 * 恒 null，无碍本组断言。
 *
 * 期望值出处：legacy/decompiled/shop_v_7/scripts/module/shop/widgets/
 * CropItem.as（早退门 :58-62、标记分支 :73-95、_isGreen→addGreenIcon
 * :97-100、delaySetCrop :144-152、addGreenIcon :154-170、clearTimer
 * :172-179）；有机种子真实行 cropstype.php:181（cId 184 卡特兰
 * isYouji=1，isYouji→_isGreen 合并处 ShopModel.as:550——Seed.importObject
 * 不读 isYouji，按合并结果直接置位）；isFood/isRestaurant 键经
 * Seed.importObject（Seed.as:84-145 的 isFood/isRestaurant 支）。
 */
@:access(module.shop.widgets.CropItem)
class CropItemTest {
	// FrameTimerTest 同款：FakeStage 钉 30fps 无窗舞台，init 只装一次门
	//（FrameTimer.hx:76-83）。_stage 静态整进程共享，这里只保证本类自足，
	// 不依赖注册顺序里 FrameTimerTest 先跑
	static var stage:Stage = null;

	public function new() {}

	public function setup() {
		if (stage == null) {
			stage = FakeStage.make(30);
			FrameTimer.init(stage);
		}
	}

	// 绿标识别签名：addGreenIcon 建的 Sprite（:156）挂 text=="有机" 的
	// TextField（:165）。排除 MovieClip——四枚标记符号壳都是 MovieClip，
	// 与绿标（裸 Sprite）分型
	private function greenIcons(item:CropItem):Array<Sprite> {
		var out:Array<Sprite> = [];
		for (i in 0...item.numChildren) {
			var child = item.getChildAt(i);
			if (Std.isOfType(child, Sprite) && !Std.isOfType(child, MovieClip)) {
				var s:Sprite = cast child;
				for (j in 0...s.numChildren) {
					var sub = s.getChildAt(j);
					if (Std.isOfType(sub, TextField) && cast(sub, TextField).text == "有机") {
						out.push(s);
					}
				}
			}
		}
		return out;
	}

	// 标记壳计数（ShopFoodMarkIcon/RestaurantMarkIcon/ShopSuperMarketIcon/
	// ActivityMarkIcon 四枚都是直接 new 的编译期可达壳，eval 可构造）
	private function markCount(item:CropItem, markType:Dynamic):Int {
		var n:Int = 0;
		for (i in 0...item.numChildren) {
			if (Std.isOfType(item.getChildAt(i), markType)) {
				n++;
			}
		}
		return n;
	}

	// 有机种子：cropstype.php:181 的真实行（isYouji=1 → _isGreen，
	// ShopModel.as:550 的合并结果）；importObject 键缺省下 _isFood/
	// _isRestaurant/_isActivity 全 -1（Seed.as:53-82），不落任何标记
	private function makeOrganicSeed():Seed {
		var seed = new Seed({cId: 184, cLevel: 5, cName: "卡特兰", price: 300, sale: 230});
		seed._isGreen = true;
		return seed;
	}

	// 重入后绿标仍只有一个、x 与首次相同、瓦片宽回到首次值（issue 验收 1）。
	// 修复前实测：绿标 [34,103] 两个、宽度 70→139→208——红
	public function test_reentry_same_organic_seed_keeps_single_green_icon_at_first_x() {
		var item = new CropItem();
		var widthBefore:Float = item.width; // 未写 data 的瓦片宽（eval 实测 70）
		var seed = makeOrganicSeed();
		item.data = seed;
		var greens = greenIcons(item);
		Assert.equals(1, greens.length); // 首写落一个绿标（现状即绿：首显画面钉面）
		Assert.equals(widthBefore - 36, greens[0].x); // CropItem.as:160 的 this.width-36
		var widthAfterFirst:Float = item.width; // 绿标内宽 100 的 TextField 已撑宽瓦片（:163 默认宽）
		item.data = null; // TileList.as:149 滚出视口的 null 写：只清定时器，不动显示树
		Assert.equals(1, greenIcons(item).length); // null 写不摘绿标（现状即绿）
		item.data = seed; // 滚回视口重写同一 data（TileList.as:133），_loaded 仍 false → 装配段重跑
		greens = greenIcons(item);
		Assert.equals(1, greens.length); // 修复前两个（旧标不摘、新标再 addChild）→ 红
		Assert.equals(widthBefore - 36, greens[0].x); // 修复后旧标先摘、瓦片宽回 70，x 回首写值；修复前新标在 103
		Assert.equals(widthAfterFirst, item.width); // 修复后回 139；修复前旧标未摘被一路撑到 208
		item.data = null; // 清掉重挂上的 1000ms 表项（FrameTimer 静态表不留残项）
	}

	// 「先加 _isFood 标记再加绿标」的组合（issue 验收 2）：第二次
	// addGreenIcon 把 _icon 覆盖成绿标（:168），_isFood 标记只剩无引用的
	// 显示子件——重入时两个都要能清掉
	public function test_reentry_food_mark_then_green_clears_both_icons() {
		var item = new CropItem();
		// isFood 键经 Seed.importObject（Seed.as:100-102），_isFood>0 走
		// ShopFoodMarkIcon 分支（CropItem.as:74-76）；再 _isGreen 落绿标（:97-99）
		var seed = new Seed({cId: 201, cLevel: 6, cName: "食材种子", price: 100, isFood: 1});
		seed._isGreen = true;
		item.data = seed;
		Assert.equals(1, markCount(item, ShopFoodMarkIcon)); // 首写一个食材标（现状即绿）
		Assert.equals(1, greenIcons(item).length); // 再盖一个绿标，_icon 被覆盖（:168）
		item.data = null;
		item.data = seed;
		Assert.equals(1, markCount(item, ShopFoodMarkIcon)); // 修复前两个（原位叠加）→ 红
		Assert.equals(1, greenIcons(item).length); // 修复前两个（向右串）→ 红
		item.data = null;
	}

	// 标记分支（无绿标）单独重入：RestaurantMarkIcon 原位叠加也必须收敛回
	// 单个（issue 根因：「_isFood/_isRestaurant/_isActivity 标记只加不删，
	// 会原位叠加」）
	public function test_reentry_restaurant_mark_keeps_single_mark() {
		var item = new CropItem();
		// isRestaurant=1 → RestaurantMarkIcon 分支（CropItem.as:77-81）
		var seed = new Seed({cId: 202, cLevel: 7, cName: "餐厅种子", price: 200, isRestaurant: 1});
		item.data = seed;
		Assert.equals(1, markCount(item, RestaurantMarkIcon)); // 首写一个（现状即绿）
		Assert.equals(0, greenIcons(item).length); // 非有机不落绿标（:97 门）
		item.data = null;
		item.data = seed;
		Assert.equals(1, markCount(item, RestaurantMarkIcon)); // 修复前两个 → 红
		Assert.equals(0, greenIcons(item).length); // 重入也不落绿标
		item.data = null;
	}

	// 「等满 1 秒、图标已加载后的重入行为不变」（issue 验收 3）——现状即绿
	// 护网：_loaded 置真后同 data 重写走 :58-62 早退门，不重跑装配段。修复
	// 不得把这条门翻掉。
	// _loaded 白盒置位说明：置真本要经 delaySetCrop（:144-152），其尾部
	// _material.setContent 的素材请求链在 eval 无资产（requestClass →
	// Settings/GetCropID 实测抛 field access on null），MaterialProxyTest
	// 「eval 无资源」同款取舍：置位面不归单测管，直接写保护字段造「已加载」态
	public function test_reentry_after_loaded_early_exit_keeps_first_render() {
		var item = new CropItem();
		var seed = makeOrganicSeed();
		item.data = seed;
		var firstX:Float = greenIcons(item)[0].x;
		item._loaded = true; // delaySetCrop :151 的置位态（模拟等满 1 秒后）
		item.data = seed; // 同 data + _loaded → :58-62 早退，不重跑装配段
		var greens = greenIcons(item);
		Assert.equals(1, greens.length); // 仍一个绿标
		Assert.equals(firstX, greens[0].x); // 位置不动
		item.data = null;
	}

	// 无标记无绿标种子（_noIcon=true 路径，:95/:102-104）重入不落任何标记、
	// 显示树不增子件——现状即绿护网：大多数种子是无标常态，修复的「先移除并
	// 清空 _icon」在这条 _icon 为 null 的路上不得引入新行为
	// （DisplayUtil.removeChild 三卫塔是它的安全底，DisplayUtilTest 钉）
	public function test_reentry_plain_seed_adds_nothing_and_keeps_child_count() {
		var item = new CropItem();
		var seed = new Seed({cId: 1, cLevel: 4, cName: "白萝卜", price: 10});
		item.data = seed;
		var childCount:Int = item.numChildren;
		Assert.equals(0, greenIcons(item).length);
		Assert.equals(0, markCount(item, ShopFoodMarkIcon));
		Assert.equals(0, markCount(item, RestaurantMarkIcon));
		item.data = null;
		item.data = seed;
		Assert.equals(0, greenIcons(item).length);
		Assert.equals(0, markCount(item, ShopFoodMarkIcon));
		Assert.equals(0, markCount(item, RestaurantMarkIcon));
		Assert.equals(childCount, item.numChildren); // 常态路径本就无叠加
		item.data = null;
	}
}
