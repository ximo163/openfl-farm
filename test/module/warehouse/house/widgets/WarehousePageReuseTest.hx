package module.warehouse.house.widgets;

import com.qzone.qui.containers.TileList;
import com.qzone.qui.controls.Button;
import common.Consts;
import common.Session;
import common.Settings;
import entities.WarehouseCrop;
import entities.WarehouseFish;
import entities.WarehouseSeed;
import module.FarmApplication;
import module.uitools.widgets.profile.PropertyText;
import openfl.display.DisplayObject;
import openfl.display.Sprite;
import openfl.geom.ColorTransform;
import openfl.geom.Matrix;
import openfl.text.TextField;
import openfl.utils.Dictionary;
import utest.Assert;

/**
 * 仓库五页签「同数组跳过瓦片重建、setData 照跑」契约（issue #492
 * write-tests，对修复前实现失败）。issue 原文钉死的行为（期望值出处一律
 * // issue #492）：
 *
 * 「仓库各页签收到同一个数组对象时跳过 TileList 重建（setData() 仍执行
 * ——总价、空态提示、按钮状态要刷新；总价受神仙加成影响）。只改仓库各
 * 页签，不动 BasePage/TileList/TileBase 的公共行为。」
 *
 * 可断言的机器面（rig 推导，2027-01-01 eval 探针实证）：
 * - 「跳过 TileList 重建」= BasePage.set_dataList（BasePage.as:80-90）对
 *   **同一个数组对象**不再写 `_tile.dataProvider`——TileList 的
 *   set_dataProvider 无条件 rebuild（TileBase.as 照译），写没写是重建的
 *   唯一闸门。本测试用 ProbeTileList（覆写 dataProvider 存取器计数）钉住
 *   写入次数：同一数组对象第二次赋值后计数不涨。
 * - 「setData() 仍执行」= 各页签的合计/空态/按钮可见性逻辑每次赋值都重
 *   跑：数据原地变化（同一数组对象内实体字段被改写——刷新锁态/扣数量的
 *   真实链路正是就地写实体）后重赋同一数组，合计必须反映新值；神仙加成
 *   （myFairy）中途注入后重赋同一数组，合计必须出现加成文案。
 * - 页签只认对象同一性：内容相同但是**新数组对象**照样重建（模型层复用
 *   契约保证不变内容下发的是同一对象——两层契约拼起来才是完整链路；
 *   新对象到达页面说明内容确实变过）。
 *
 * eval 形态约束（同 TouchListScrollWiringTest 类头「真实 TileList 的机器
 * 面」节）：TileList/Canvas/各页签构造链在 eval 上不可建（ScrollBase/
 * PlantsPage 构造器对未初始化 Int/Float 字段做算术抛 Invalid operation，
 * PropertyText 构造要 MoneyIcon 符号），唯独 RecvFlowersPage 构造链可建
 * （探针实证）。故：
 * - RecvFlowersPage 用真实构造器 + Reflect 注入探针 _tile（生产形态最真）；
 * - 其余四页用 Type.createEmptyInstance 拿真类布局实例 + openfl 显示对象
 *   族字段注入 + 各私有小件按字段逐项替身（_tile 探针/_sumPrice 空实例
 *   配真 TextField/_sellBtn 空 Button 配 renderCalls/_tfEmpty·
 *   _gotoShopBtn 预注入使 createEmptyView 短路——生产上它们经首次空态
 *   建成后常驻，与替身同形）。
 * - Session.myFairy 读 m_app.model（Session.as:94-96），eval 测试进程
 *   theApp 恒 null 但 Session.app 可注入——setup 装真 FarmApplication
 *   （model 非空，探针实证），teardown 还原。
 */
class WarehousePageReuseTest {
	public function new() {}

	var savedApp:FarmApplication;

	public function setup() {
		savedApp = Session.getInstance().app;
		Session.getInstance().app = new FarmApplication();
		Settings.getInstance().loadLocalSettings(null); // exclude_seeds 等缺省复位
		Settings.getInstance().setConfigDataModel(null);
	}

	public function teardown() {
		Session.getInstance().app = savedApp;
		Settings.getInstance().loadLocalSettings(null);
		Settings.getInstance().setConfigDataModel(null);
	}

	// ---- rig 基建 ----

	// openfl 显示对象族字段注入（TouchListScrollWiringTest/FakeStage 同款
	// 手法）：createEmptyInstance 跳过 ctor 与内联初值后，visible/alpha/
	// 变换链读的字段全是 null，逐项补齐
	static function injectDisplay(obj:Dynamic):Void {
		Reflect.setField(obj, "__alpha", 1.0);
		Reflect.setField(obj, "__cacheAsBitmap", false);
		Reflect.setField(obj, "__transform", new Matrix());
		Reflect.setField(obj, "__visible", true);
		Reflect.setField(obj, "__rotation", 0.0);
		Reflect.setField(obj, "__rotationSine", 0.0);
		Reflect.setField(obj, "__rotationCosine", 1.0);
		Reflect.setField(obj, "__scaleX", 1.0);
		Reflect.setField(obj, "__scaleY", 1.0);
		Reflect.setField(obj, "__worldAlpha", 1.0);
		Reflect.setField(obj, "__worldTransform", new Matrix());
		Reflect.setField(obj, "__worldColorTransform", new ColorTransform());
		Reflect.setField(obj, "__renderTransform", new Matrix());
		Reflect.setField(obj, "__worldVisible", true);
		Reflect.setField(obj, "doubleClickEnabled", false);
		Reflect.setField(obj, "mouseEnabled", true);
		Reflect.setField(obj, "needsSoftKeyboard", false);
		Reflect.setField(obj, "__tabEnabled", null);
		Reflect.setField(obj, "__tabIndex", -1);
		Reflect.setField(obj, "mouseChildren", true);
		Reflect.setField(obj, "__tabChildren", true);
		Reflect.setField(obj, "__children", new Array<DisplayObject>());
		Reflect.setField(obj, "__removedChildren", new openfl.Vector<DisplayObject>());
	}

	// 探针 TileList：createEmptyInstance 拿真类布局，覆写存取器（ProbeTileList
	// 类定义在本文件尾部）计数；assignCount/probeData 是 ProbeTileList 自己的
	// 字段，createEmptyInstance 后不存在，补零注入
	static function probeTile():TileList {
		var tile:TileList = Type.createEmptyInstance(ProbeTileList);
		injectDisplay(tile);
		Reflect.setField(tile, "assignCount", 0);
		Reflect.setField(tile, "probeData", null);
		return tile;
	}

	static function probeCount(tile:TileList):Int {
		return Reflect.field(tile, "assignCount");
	}

	// 空 Button 替身：set_enabled 立即写 _enabled 后 delayCall(setEnabled)
	// 要 renderCalls 非空（UIComponent.hx:115-118 + :63-79）
	static function fakeButton():Button {
		var rc:Dictionary<Dynamic->Void, Array<Dynamic>> = new Dictionary<Dynamic->Void, Array<Dynamic>>();
		var b:Button = Type.createEmptyInstance(Button);
		injectDisplay(b);
		Reflect.setField(b, "renderCalls", rc);
		Reflect.setField(b, "_enabled", true);
		Reflect.setField(b, "_added", false);
		Reflect.setField(b, "_inited", false);
		Reflect.setField(b, "_resized", false);
		Reflect.setField(b, "_toolTip", "");
		return b;
	}

	// 空 PropertyText 替身：text/goldValue 两个 setter 只触 _goldText
	// （PropertyText.as:53-65），配真 TextField 即可读写
	static function fakePropertyText():PropertyText {
		var pt:PropertyText = Type.createEmptyInstance(PropertyText);
		injectDisplay(pt);
		Reflect.setField(pt, "_goldText", new TextField());
		return pt;
	}

	static function goldTextOf(pt:PropertyText):TextField {
		return cast(Reflect.field(pt, "_goldText"), TextField);
	}

	// PlantsPage 空实例 rig：_tile 探针 + 合计/按钮/空态小件逐项替身；
	// _sendFlowerContainer 用真 Sprite visible=false（与生产常态同形——
	// ctor 建好后即 :95 置 false），空态/非空态分流可见性写入全程可达
	function plantsPageRig():PlantsPage {
		var page:PlantsPage = Type.createEmptyInstance(PlantsPage);
		injectDisplay(page);
		Reflect.setField(page, "_tile", probeTile());
		Reflect.setField(page, "_preferedWidth", 496);
		Reflect.setField(page, "_preferedHeight", 324);
		Reflect.setField(page, "_sumPrice", fakePropertyText());
		Reflect.setField(page, "_sellBtn", fakeButton());
		Reflect.setField(page, "_tfEmpty", new TextField());
		Reflect.setField(page, "_gotoShopBtn", fakeButton());
		var sfc = new Sprite();
		sfc.visible = false; // PlantsPage.as:95 ctor 常态
		Reflect.setField(page, "_sendFlowerContainer", sfc);
		return page;
	}

	static function crop(id:Int, price:Int, amount:Int, type:Int = 1):WarehouseCrop {
		// 行形状照 cgi_farm_getusercrop.php:15-36（ext "" 恒在）
		return new WarehouseCrop({cId: id, cName: "彩排果" + id, level: 10, price: price, amount: amount, type: type, isLock: 0, ext: ""});
	}

	function tileOf(page:Dynamic):TileList {
		return cast(Reflect.field(page, "_tile"), TileList);
	}

	// ---- PlantsPage（蔬果页）----

	// issue #492 核心页签契约：同一个数组对象第二次赋给 dataList →
	// TileList.dataProvider 不再写入（计数不涨）；但 setData 照跑——数组内
	// 实体被就地改写（数量翻倍，对应售出/锁态刷新链路的就地写）后重赋同
	// 一数组，合计文本反映新值。修复前：set_dataList 无条件写
	// `_tile.dataProvider = param1`（BasePage.as:92）→ 计数每次 +1，第二/
	// 三次断言恒红
	public function test_plants_page_same_array_skips_tile_rebuild_but_setdata_reruns() {
		var page = plantsPageRig();
		var pt:PropertyText = cast Reflect.field(page, "_sumPrice");
		var arr:Array<Dynamic> = [crop(1, 27, 5)];

		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "首次赋值：TileList 重建一次");
		Assert.equals("135", goldTextOf(pt).htmlText, "首次合计 27×5=135");

		page.dataList = arr; // 同一数组对象
		Assert.equals(1, probeCount(tileOf(page)), "同一数组对象：不再写 dataProvider（跳过重建）");

		// 就地改写实体字段（售出/刷新链路的真实形态），重赋同一数组
		cast(arr[0], WarehouseCrop)._amount = 10;
		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "就地改写后仍是同一数组对象：仍跳过重建");
		Assert.equals("270", goldTextOf(pt).htmlText, "setData 照跑：合计反映就地改写后的 27×10=270");
	}

	// issue #492 页签只认对象同一性，双向都要锁：
	// - 内容完全相同但是**新数组对象** → 照旧重建（模型层保证内容没变时
	//   下发的就是同一对象，页面收到新对象即内容变过）——「跳过」不许扩
	//   张成按内容比较（那是模型层的职责，页签层按内容比较会让模型层复
	//   用失效时的真更新被吞）；
	// - 回到**曾经赋过的旧数组对象**也照旧重建——跳过判据是「与当前持有
	//   的同一对象」，不是「见过」（模型层只在内容不变时复用对象，旧对象
	//   再出现意味着内容发生过变化又回到旧值——如仓库空了又进同样的
	//   货）。修复前：末尾 arr1 重赋的计数断言恒红（恒重建，2→3）
	public function test_plants_page_identity_gate_rebuilds_for_new_and_returning_objects() {
		var page = plantsPageRig();
		var arr1:Array<Dynamic> = [crop(1, 27, 5)];
		var arr2:Array<Dynamic> = [crop(1, 27, 5)]; // 同内容、新实体、新数组

		page.dataList = arr1;
		page.dataList = arr1; // 同一对象：跳过
		Assert.equals(1, probeCount(tileOf(page)), "同一数组对象重复赋值：跳过重建");

		page.dataList = arr2; // 同内容新对象：重建
		Assert.equals(2, probeCount(tileOf(page)), "同内容的新数组对象：照常重建");
		page.dataList = arr2; // 同一对象：跳过
		Assert.equals(2, probeCount(tileOf(page)), "新对象再重复：又跳过");

		page.dataList = arr1; // 回到曾经见过的旧对象：不是当前持有对象 → 重建
		Assert.equals(3, probeCount(tileOf(page)), "回到旧数组对象：照常重建（判据是当前持有，不是见过）");
	}

	// issue #492「仓库空 → 有 → 又变空，空态提示和按钮都要对」：
	// dataList 空 ↔ 非空往返，_tfEmpty/_tile 可见性与 _sellBtn.enabled
	// 逐态正确；同一空数组对象重赋不重建但 setData 照跑（状态不漂）。
	// 修复前：末尾同一空数组的重赋断言恒红（计数照涨）
	public function test_plants_page_empty_nonempty_empty_states_correct() {
		var page = plantsPageRig();
		var tfEmpty:TextField = cast Reflect.field(page, "_tfEmpty");
		var sellBtn:Button = cast Reflect.field(page, "_sellBtn");
		var tile = tileOf(page);
		var emptyArr:Array<Dynamic> = [];

		page.dataList = emptyArr;
		Assert.isFalse(tile.visible, "空态：瓦片列表隐藏（PlantsPage.as:372）");
		Assert.isTrue(tfEmpty.visible, "空态：空提示可见（:375）");
		Assert.isFalse(sellBtn.enabled, "空态：卖出按钮禁用（:373）");

		var arr:Array<Dynamic> = [crop(1, 27, 5)];
		page.dataList = arr;
		Assert.isTrue(tile.visible, "非空：瓦片列表可见（:386）");
		Assert.isFalse(tfEmpty.visible, "非空：空提示隐藏（:380）");
		Assert.isTrue(sellBtn.enabled, "非空：卖出按钮可用（:387）");

		page.dataList = emptyArr;
		Assert.isFalse(tile.visible, "回空：瓦片列表重新隐藏");
		Assert.isTrue(tfEmpty.visible, "回空：空提示重新可见");
		Assert.isFalse(sellBtn.enabled, "回空：卖出按钮重新禁用");

		// 同一空数组对象再赋：不重建，但 setData 照跑状态不漂
		var countBefore = probeCount(tile);
		page.dataList = emptyArr;
		Assert.equals(countBefore, probeCount(tile), "同一空数组对象：跳过重建");
		Assert.isTrue(tfEmpty.visible, "重赋同一空数组：空态提示保持正确");
		Assert.isFalse(sellBtn.enabled, "重赋同一空数组：按钮状态保持正确");
	}

	// issue #492「数据没变、但神仙加成变了，总价要更新」：myFairy 中途注
	// 入财神爷（FAIRY_MONEY 92003，Consts.hx:335），数据原样重赋同一数组
	// → 合计从 135 变成带加成文案的 175（floor(135×1.3)=175，
	// PlantsPage.as:185-192），且瓦片不重建。修复前：重建计数断言恒红
	public function test_plants_page_fairy_bonus_updates_sum_without_tile_rebuild() {
		var page = plantsPageRig();
		var pt:PropertyText = cast Reflect.field(page, "_sumPrice");
		var arr:Array<Dynamic> = [crop(1, 27, 5)];

		page.dataList = arr;
		Assert.equals("135", goldTextOf(pt).htmlText, "无神仙：原价合计");
		Assert.equals(1, probeCount(tileOf(page)));

		// 财神爷进驻（rate 30%）：数据一个字段都没变
		Session.getInstance().app.model.setData(Consts.MY_FAIRY_OBJECT, {itemId: 92003, rate: 30});
		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "神仙进驻数据未变：同一数组对象跳过重建");
		Assert.equals("175 财神爷加成30%", goldTextOf(pt).htmlText,
			"setData 照跑：合计带加成 floor(135×1.3)=175 + 文案（:189-192）");

		// 神仙离场：同一数组再赋，合计回落
		Session.getInstance().app.model.setData(Consts.MY_FAIRY_OBJECT, null);
		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "神仙离场数据未变：仍跳过重建");
		Assert.equals("135", goldTextOf(pt).htmlText, "合计回落原价");
	}

	// ---- WarehouseSeedsPage（种子页）----

	// issue #492 同契约种子页形态：同数组跳过重建、setData 照跑——合计
	// goldValue 跟随就地改写、按钮 enabled 跟随空/non-empty（种子页无空态
	// 提示件，只有按钮，WarehouseSeedsPage.as:104-116）。修复前：计数断言
	// 恒红
	public function test_seeds_page_same_array_skips_rebuild_and_sum_follows_inplace_edits() {
		var page:WarehouseSeedsPage = Type.createEmptyInstance(WarehouseSeedsPage);
		injectDisplay(page);
		Reflect.setField(page, "_tile", probeTile());
		Reflect.setField(page, "_preferedWidth", 496);
		Reflect.setField(page, "_preferedHeight", 324);
		Reflect.setField(page, "_sumPrice", fakePropertyText());
		Reflect.setField(page, "_sellBtn", fakeButton());
		var pt:PropertyText = cast Reflect.field(page, "_sumPrice");
		var sellBtn:Button = cast Reflect.field(page, "_sellBtn");
		var seed = new WarehouseSeed({cId: 1, price: 27, amount: 5, level: 10, type: 1}); // cgi_farm_seed_list 行形状
		var arr:Array<Dynamic> = [seed];

		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "首次赋值：重建一次");
		Assert.equals(135, pt.goldValue, "种子合计 27×5=135（sumUp :73-83）");
		Assert.isTrue(sellBtn.enabled, "非空：按钮可用（:115）");

		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "同一数组对象：跳过重建");

		seed._amount = 8; // 就地改写
		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "就地改写后同数组：仍跳过重建");
		Assert.equals(216, pt.goldValue, "setData 照跑：合计 27×8=216");

		var emptyArr:Array<Dynamic> = [];
		page.dataList = emptyArr;
		Assert.isFalse(sellBtn.enabled, "空：按钮禁用（:113）");
		Assert.equals(0, pt.goldValue, "空：合计归零");
	}

	// ---- CardsPage（材料页）----

	// issue #492 同契约材料页形态：同数组跳过重建；空 ↔ 非空的 _tfEmpty/
	// _tile 可见性逐态正确（CardsPage.as:121-139）；锁定条目不计入合计
	// （:76）——就地改锁后重赋同数组，合计跟随。修复前：计数断言恒红
	public function test_cards_page_same_array_skips_rebuild_and_empty_visibility_correct() {
		var page:CardsPage = Type.createEmptyInstance(CardsPage);
		injectDisplay(page);
		Reflect.setField(page, "_tile", probeTile());
		Reflect.setField(page, "_preferedWidth", 496);
		Reflect.setField(page, "_preferedHeight", 324);
		Reflect.setField(page, "_sumPrice", fakePropertyText());
		Reflect.setField(page, "_tfEmpty", new TextField());
		var pt:PropertyText = cast Reflect.field(page, "_sumPrice");
		var tfEmpty:TextField = cast Reflect.field(page, "_tfEmpty");
		var tile = tileOf(page);
		var card = crop(2001, 10, 3, 11); // 圣诞老人卡 type 11（nc_data.php:6715）
		var arr:Array<Dynamic> = [card];

		page.dataList = arr;
		Assert.equals(1, probeCount(tile), "首次赋值：重建一次");
		Assert.isTrue(tile.visible, "非空：瓦片可见（:136）");
		Assert.isFalse(tfEmpty.visible, "非空：空提示隐藏（:134）");
		Assert.equals(30, pt.goldValue, "材料合计 10×3=30");

		page.dataList = arr;
		Assert.equals(1, probeCount(tile), "同一数组对象：跳过重建");

		card._isLock = 1; // 就地锁上：锁定条目不计入合计（:76）
		page.dataList = arr;
		Assert.equals(1, probeCount(tile), "就地改锁后同数组：仍跳过重建");
		Assert.equals(0, pt.goldValue, "setData 照跑：锁定后合计归零");

		var emptyArr:Array<Dynamic> = [];
		page.dataList = emptyArr;
		Assert.isFalse(tile.visible, "空：瓦片隐藏（:130）");
		Assert.isTrue(tfEmpty.visible, "空：空提示可见（:131）");
	}

	// ---- WarehouseFishPage（成鱼页）----

	// issue #492 同契约成鱼页形态：同数组跳过重建；合计按 _sale×_amount
	// 且 _isLock<=0 过滤（WarehouseFishPage.as:181-205）、按钮跟随空/
	// 非空。修复前：计数断言恒红
	public function test_fish_page_same_array_skips_rebuild_and_sum_follows_inplace_edits() {
		var page:WarehouseFishPage = Type.createEmptyInstance(WarehouseFishPage);
		injectDisplay(page);
		Reflect.setField(page, "_tile", probeTile());
		Reflect.setField(page, "_preferedWidth", 496);
		Reflect.setField(page, "_preferedHeight", 324);
		Reflect.setField(page, "_sumPrice", fakePropertyText());
		Reflect.setField(page, "_sellBtn", fakeButton());
		var pt:PropertyText = cast Reflect.field(page, "_sumPrice");
		var sellBtn:Button = cast Reflect.field(page, "_sellBtn");
		// cgi_fish_user_rep.php:13-16 行形状；_sale 生产上由模型 fish_info
		// 合并补入（WarehouseModel.as:457-463），页签测试直写终态
		var fish = new WarehouseFish({fid: 2, num: 5, lock: 0, type: 23});
		fish._sale = 90; // 小丑鱼 sale90（nc_data.php:7565）
		var arr:Array<Dynamic> = [fish];

		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "首次赋值：重建一次");
		Assert.equals("450", goldTextOf(pt).htmlText, "成鱼合计 90×5=450");
		Assert.isTrue(sellBtn.enabled, "非空：按钮可用（:176）");

		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "同一数组对象：跳过重建");

		fish._isLock = 1; // 就地锁上：_isLock<=0 过滤（:189）
		page.dataList = arr;
		Assert.equals(1, probeCount(tileOf(page)), "就地改锁后同数组：仍跳过重建");
		Assert.equals("0", goldTextOf(pt).htmlText, "setData 照跑：锁定后合计归零");
	}

	// ---- RecvFlowersPage（收到的花束页）----

	// issue #492 同契约花束页形态：同数组跳过重建；空态/非空态文案与
	// _emptyText 可见性逐态正确（RecvFlowersPage.as:110-124）。本页构造链
	// eval 可建（探针实证），用真实构造器 + 探针 _tile 注入——生产形态最
	// 真。修复前：计数断言恒红
	public function test_recvflowers_page_same_array_skips_rebuild_and_states_correct() {
		var page = new RecvFlowersPage(null, 496, 324);
		var tile = probeTile();
		Reflect.setField(page, "_tile", tile);
		var emptyText:TextField = cast Reflect.field(page, "_emptyText");
		// text/x 是 getter 存取器属性——必须 cast 回 Label 走静态访问，Reflect
		// 直读绕过 getter 拿到的是存储层垃圾（eval 实证）
		var infoTxt:com.qzone.qui.controls.Label = cast Reflect.field(page, "_infoTxt");

		var emptyArr:Array<Dynamic> = [];
		page.dataList = emptyArr;
		Assert.equals(1, probeCount(tile), "首次赋值：重建一次");
		Assert.isTrue(emptyText.visible, "空态：空提示可见（:120）");
		Assert.equals("您是否想送给好友一份祝福呢?", infoTxt.text, "空态文案（:121）");
		Assert.equals(85, infoTxt.x, "空态文案 x（:122）");

		var arr:Array<Dynamic> = [{fId: 12, pic: "module/ui/flower/12.gif"}]; // cgi_farm_flower_received.php:19 行形状
		page.dataList = arr;
		Assert.equals(2, probeCount(tile), "新数组对象：照常重建");
		Assert.isFalse(emptyText.visible, "非空：空提示隐藏（:124）");
		Assert.equals("收到好友的花束高兴吗?您是否也想回送一份祝福呢?", infoTxt.text, "非空文案（:125）");
		Assert.equals(25, infoTxt.x, "非空文案 x（:126）");

		// 同一数组对象重赋：跳过重建，setData 照跑状态不漂
		page.dataList = arr;
		Assert.equals(2, probeCount(tile), "同一数组对象：不再写 dataProvider（跳过重建）");
		Assert.isFalse(emptyText.visible, "重赋同数组：空提示状态保持");
		Assert.equals("收到好友的花束高兴吗?您是否也想回送一份祝福呢?", infoTxt.text,
			"setData 照跑：非空文案每次重写（:125 无条件执行）");
	}
}

// 探针 TileList：覆写 dataProvider 存取器统计写入次数。私有存取器可覆写
// （ShopSeedsPage.hx 先例：override private function set_dataList），赋值
// 经 BasePage.set_dataList 的 `_tile.dataProvider = param1` 动态派发到这
// 里——计数即「重建闸门被拉动的次数」。实体构造器在 eval 不可建，实例一
// 律经 Type.createEmptyInstance + probeTile() 字段注入产生（见文件头）。
private class ProbeTileList extends TileList {
	public var assignCount:Int;
	public var probeData:Array<Dynamic>;

	public function new() {
		super();
		assignCount = 0;
		probeData = null;
	}

	override private function get_dataProvider():Array<Dynamic> {
		return probeData;
	}

	override private function set_dataProvider(param1:Array<Dynamic>):Array<Dynamic> {
		assignCount++;
		probeData = param1;
		return param1;
	}
}
