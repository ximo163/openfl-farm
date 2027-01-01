package common.view;

import lime.app.Future;
import openfl.utils.AssetLibrary;
import shim.LocalSwfLoader;
import support.FakeBoardSwfLibrary;
import utest.Assert;

/**
 * MaterialProxy.loadBillBoard 的本地化加载契约（issue #509 write-tests，
 * 对未修复实现失败）。被测面一半是翻译件（loadBillBoard 本体，
 * MaterialProxy.as:257-279），一半是 shim 接线（LocalSwfLoader 取库）——
 * 原版 new Loader() 跨网络加载在本部署换成 Assets 库取件是 // issue #509
 * 要什么 1（CLAUDE.md「Loader.load 远程 swf 统一走本地库」的漏网点）。
 *
 * 实现前红面形态（eval 实测，2026-12-31 探针）：未修复 loadBillBoard 的
 * new Loader().load(...) 在 eval 上于 openfl Loader.hx:411
 * `contentLoaderInfo.loaderURL = Lib.current.loaderInfo.url` 一行就抛
 * field access on null（eval 无 Lib.current）——四个用例全红在
 * loadBillBoard 调用本身，不发网络、不挂死。修复（换 new LocalSwfLoader()
 * + libraryLoader 注入缝喂库 + pumpDeferred 显式推进，LocalSwfLoaderTest
 * （#470）同款驱动方式）后转绿。
 *
 * 期望值出处：
 * - 94×94 与居中：MaterialProxy.as:262 `this._w = this._h = 100`、:268
 *   `childObjcet.width = childObjcet.height = 94`、:269-270
 *   `x = (_w - width)/2`、`y = (_h - height)/2` → 期望 (100-94)/2 = 3；
 *   :272 `_loaded = true`；:273 hideLoading()；:276-278 load 后直挂子件。
 *   issue #509 要什么 1「94×94 居中、_loaded、hideLoading 的顺序不改」——
 *   顺序经用例 2 的装载动画摘除时点钉住（完成回调内 hideLoading）。
 * - 完成不早于 load() 返回：// issue #470（LocalSwfLoader 同步完成推迟到
 *   load() 返回之后；issue #509 注意事项原文「LocalSwfLoader 的完成事件
 *   在下一帧才派发（#470）」）——用例 1 泵前断言 content 未就位、loaded 为
 *   false。eval 无帧循环，走 pumpDeferred() 显式入口（Scale9Skin.
 *   relayoutNow 先例）。
 * - 换牌/移除窗口：issue #509 注意事项原文「核对这期间格子被滚动复用或
 *   移除时，回调不会改到别的牌子」——用例 3 钉复用（最后显示后一个）、
 *   用例 4 钉移除（回调零伤害：不抛、不回挂、不写 childObjcet）。
 * - URL 形态：boards 配置 → idToBoardUrl（GetCropID.as:739-772）产出的
 *   部署绝对形态（assets 表 src 带 $url，服务端 common.php:15-17 替换；
 *   CropLifecycleLibrariesTest:52 同款出处）；board_5 = boards 90005
 *   （nc_data.php:5981）→ asset 1727（:2283）。host 取占位值（映射只看
 *   module/ 尾段）。
 * - 生产调用序列（用例 2）：BoardRenderItem.as:76-77 `loadBillBoard(...)`
 *   后随 `showLoading()`——装载动画在完成回调 hideLoading 摘除。
 *
 * 驱动方式：LocalSwfLoader.libraryLoader 注入缝喂 Future.withValue(假库)
 * （#470 同款；eval 里 Assets.loadLibrary 实现体被编译期裁掉永不到达，
 * 缝注见 LocalSwfLoader.hx 类头）；FakeBoardSwfLibrary 的内容带 50×40
 * 真实边界与 name=库 id（0 宽内容会把 set_width 的 scaleX 拉成 Infinity，
 * 见其类头）。teardown 复位缝（LocalSwfLoaderTest 同款收尾纪律）。
 */
@:access(common.view.MaterialProxy) // childObjcet/itemLoading 是 private（MaterialProxyTest 同款）
class MaterialProxyBillBoardTest {
	// $url 替换后的部署绝对形态前缀（host 占位，LocalSwfLoaderIdTest 同款）
	static inline var CORE_URL:String = "http://page.host/home/qqfarm/core";
	static inline var BOARD5_URL:String = CORE_URL + "/module/ui/farm/diy/board/5.swf";
	static inline var BOARD7_URL:String = CORE_URL + "/module/ui/farm/diy/board/7.swf";

	public function new() {}

	var requestedIds:Array<String>;

	// 装缝 + 记录取库通道收到的库 id（「走本地库」的可观察面：URL 经
	// libraryIdForUrl 映射成 board_N 进取库通道，未修复实现走网络路径零命中）
	function armSeam() {
		requestedIds = [];
		LocalSwfLoader.libraryLoader = function(id:String):Future<AssetLibrary> {
			requestedIds.push(id);
			return cast Future.withValue(new FakeBoardSwfLibrary(id));
		};
	}

	public function teardown() {
		// 注入缝复位——用例间零泄漏（LocalSwfLoaderTest 同款收尾纪律）
		LocalSwfLoader.libraryLoader = null;
	}

	// 用例 1（issue #509 测试要求原文「loadBillBoard 走本地库，完成后子对象
	// 为 94×94 并居中」）：URL 进本地取库通道（board_5）、挂载的是
	// LocalSwfLoader 本体（要什么 1 的换件面）；完成不早于 load() 返回
	//（#470 推迟窗），泵后子对象 94×94、居中 (3,3)、_loaded 置位、内容是
	// 本地库根时间轴。
	public function test_loadBillBoard_loads_local_library_and_centers_child_94() {
		armSeam();
		var mp = new MaterialProxy();
		mp.loadBillBoard(BOARD5_URL);
		// 走本地库：取库通道收到恰一个 board_5（未修复实现 new Loader() 走
		// 网络路径，缝零命中——本行红面）
		Assert.same(["board_5"], requestedIds);
		// 直挂形态不变（MaterialProxy.as:276-278）：load 后 loader 即为唯一子件
		Assert.equals(1, mp.numChildren);
		// #470 推迟窗：load() 返回时完成未派发——content 未挂、loaded 未置
		Assert.isNull((cast(mp.getChildAt(0), LocalSwfLoader)).content);
		Assert.isFalse(mp.loaded);
		LocalSwfLoader.pumpDeferred();
		var child = mp.getChildAt(0);
		// // issue #509 要什么 1：new Loader() 换 new LocalSwfLoader()
		//（PORT-NOTE(load-swf) 同族先例）——挂载件必须是本地化加载器
		Assert.isOfType(child, LocalSwfLoader);
		// MaterialProxy.as:268 width=height=94（50×40 假内容被拉伸）
		Assert.equals(94.0, child.width);
		Assert.equals(94.0, child.height);
		// :269-270 (100-94)/2 = 3 居中（:262 _w=_h=100）
		Assert.equals(3.0, child.x);
		Assert.equals(3.0, child.y);
		// :272 _loaded = true
		Assert.isTrue(mp.loaded);
		// 内容是本地库根时间轴（name 标取库时的 id）
		Assert.equals("board_5", (cast(child, LocalSwfLoader)).content.name);
	}

	// 用例 2（完成回调的 hideLoading 时序）：生产序列 loadBillBoard →
	// showLoading（BoardRenderItem.as:76-77）→ 完成 → 回调内 hideLoading()
	//（MaterialProxy.as:273）摘装载动画。issue #509 要什么 1「hideLoading
	// 的顺序不改」的机器面。
	public function test_completion_runs_hideLoading_to_remove_spinner() {
		armSeam();
		var mp = new MaterialProxy();
		mp.loadBillBoard(BOARD5_URL);
		mp.showLoading(); // BoardRenderItem.as:77 的后随调用
		Assert.equals(2, mp.numChildren); // loader + 装载动画
		Assert.notNull(mp.itemLoading);
		LocalSwfLoader.pumpDeferred();
		// 完成回调把装载动画摘掉（:273 hideLoading → DisplayUtil.removeChild）
		Assert.isNull(mp.itemLoading);
		Assert.equals(1, mp.numChildren);
		Assert.isTrue(mp.loaded);
	}

	// 用例 3（issue #509 测试要求原文「加载完成前换成另一个牌子：最后显示的
	// 是后一个」）：#470 推迟窗内格子被滚动复用换牌——第二次 loadBillBoard
	// 的 remove() 摘掉前一只 loader，两次完成同泵到达后，唯一挂载子件是
	// 后一只、内容是后一个牌子。回调对已摘除的前一只怎么处理是实现的自由
	//（捕获 ld 直排 / 判当前子件守卫皆可），钉的是可见结果。
	public function test_switching_board_before_completion_shows_the_latter() {
		armSeam();
		var mp = new MaterialProxy();
		mp.loadBillBoard(BOARD5_URL);
		mp.loadBillBoard(BOARD7_URL); // 完成派发前换牌
		Assert.same(["board_5", "board_7"], requestedIds);
		// 第二次调用的 remove() 摘掉前一只（MaterialProxy.as:261 → :221-232）
		Assert.equals(1, mp.numChildren);
		LocalSwfLoader.pumpDeferred();
		// 最后显示的是后一个：唯一子件的内容是 board_7 的库根（name 标 id）
		var child = cast(mp.getChildAt(0), LocalSwfLoader);
		Assert.equals("board_7", child.content.name);
		Assert.equals(94.0, child.width); // :268-270 94×94 居中照常落到后一只
		Assert.equals(94.0, child.height);
		Assert.equals(3.0, child.x);
		Assert.equals(3.0, child.y);
		Assert.isTrue(mp.loaded);
	}

	// 用例 4（issue #509 注意事项原文「核对这期间格子被滚动复用或移除时，
	// 回调不会改到别的牌子」的移除半边）：完成派发前格子被清空
	//（remove()，MaterialProxy.as:221-232——childObjcet 置 null、子件摘除），
	// 推迟窗内到达的完成回调必须零伤害——不抛（裸读 this.childObjcet 的
	// 实现在这里 null deref，eval 直接抛）、不回挂子件、不写坏 childObjcet。
	// _loaded 的取值不钉：捕获 ld 的直排式（照原顺序置位）与判当前子件的
	// 守卫式（跳过）都满足「不改到别的牌子」，钉死任一侧都会替实现选形。
	public function test_removed_cell_completion_is_inert() {
		armSeam();
		var mp = new MaterialProxy();
		mp.loadBillBoard(BOARD5_URL);
		mp.remove(); // 移除/清格子（:221-232）
		Assert.equals(0, mp.numChildren);
		Assert.isNull(mp.childObjcet);
		// 推迟窗内到达的完成：执行到此不抛即过半（裸读 childObjcet 的实现
		// 在泵里 null deref）
		LocalSwfLoader.pumpDeferred();
		Assert.equals(0, mp.numChildren, "回调不得把已移除的 loader 回挂");
		Assert.isNull(mp.childObjcet, "回调不得改写 childObjcet（改到别的牌子的写面）");
	}
}
