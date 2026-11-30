package mc.view.farm.packBar;

import com.minutes.ui.control.LipiButton;
import com.minutes.ui.control.NumbericStepper;
import mc.model.FarmData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.packBar.SelectWindow;
import mc.view.main.window.shop.ErrorText;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.packBar.SelectWindow 纯逻辑（issue #92 write-tests，对
 * stub 失败）：牧草数量选择窗的步进封顶/归零灰化/购买钮显隐/饲料丰足
 * 门/确认链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/SelectWindow.as
 * —— setData :77-178（me 顶排 height280/errorText.y180/confirmButton
 *   与 cancelButton y=height-55/infoTxt 与 mucaoPic 隐/步进 y100
 *   :79-88；步进封顶：me 假 max=min(amount,MAX_FOOD) get_num=
 *   amount<10?amount:10 :111-113，me 真 get_num=amount<MAX_FOOD-
 *   host.animalFood ? amount : MAX_FOOD-host.animalFood（max_num 两
 *   面同式）:114-118；amount==0 → min/get 归零 + 双键灰滤镜 [0.3,
 *   0.7,0.11,...] + 错误文案 me/非 me 各一 + confirmEnable=false
 *   :120-139，否则双键滤镜空化 :141-144；购买钮链：amount==0 且非 me
 *   → buy 显 confirm 隐挂 buyButtonClick，否则 buy 显 confirm 显挂
 *   buyButtonClick2；**再后 `if(amount != 0) buyButton.visible=false`
 *   ——净效果 buy 只在 amount==0 显** :146-159；farmData.animalFood ==
 *   MAX_FOOD → 步进归零 + buy enable 灰 + confirmEnable false +
 *   「饲料丰足，无需添加。」:161-168；me 且 yellowBuyText 非 null →
 *   htmlText "VIP半价买牧草 "（尾随空格原版如此）:175-178）；
 * —— confirmButtonClick :328-335（confirmButton.enable 真 → 先
 *   WControl.close(this) 后 confirmFn(get_num)；enable 假静默）；
 * —— buyButtonClick :317-325（buy enable 真 → 开 BuyFoodWindow +
 *   关己）；
 * —— buyButtonClick2 :399-406（buy enable 真 → openForName("shop",
 *   {tabSelected:1}) + 关己）。
 *
 * 驱动说明：ctor 素材装配（stub 期掷）——Type.createEmptyInstance
 * 跳过 ctor（连字段初始化器也跳，eval 实证），@:access 注入
 * confirmButton/buyButton/cancelButton/numbericStepper/errorText/
 * infoTxt/mucaoPic/wl/alertText/yellowBuyText 真身控件（ErrorText
 * ctor 依赖 ErrorTips 假面——MaterialFakes 假域 + 静态锚，
 * ResearchAnimalWinTest 先例）+ _width/_height/_confirmEnable 三个
 * ctor 直存位（WhistleToolWindowTest 的 _width 注入同款，缺它们
 * setData 实现后 :92/:169 算式抛、:330 确认键闸恒关）。data
 * setter 触发链：data 载荷形如 {data:{amount:...}}（原版农场包食品
 * 项的嵌套形态）。me 极性 host/currentUser 布置（ToolsPackTest 手法）
 * + host.animalFood 注入；farmData.animalFood 经窗内注入的 farmData
 * 字段直接写（setter 已充真身）。关窗观测 captureViewControl 的
 * WindowEvent.CLOSE。
 */
@:access(mc.view.farm.packBar.SelectWindow)
class SelectWindowTest {
	// ErrorTips 静态锚——ErrorText 真身构造依赖该假面进 eval 编译表
	// （ResearchAnimalWinTest 同款手法）
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		MaterialFakes.install();
		env.captureViewControl([]);
	}

	function teardown() {
		var md = MData.getInstance().mainData;
		md.host = null;
		md.currentUser = null;
		MaterialFakes.reset();
		env.releaseViewControl();
	}

	function setMe(me:Bool, animalFood:Int = 0):Void {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", userName: "主人", animalFood: animalFood};
		md.currentUser = {uId: me ? "100" : "200", uin: 1};
	}

	// 装配窗：真身控件注入 + farmData 注入（animalFood 走窗内 farmData
	// 字段——:161 读的是 farmData.animalFood 非 host）
	function makeWindow(?foodFull:Bool):SelectWindow {
		var win:SelectWindow = cast Type.createEmptyInstance(SelectWindow);
		// createEmptyInstance 连字段初始化器一起跳过（eval 实证 `= true`
		// 初始化器读出 null），须补 ctor 直存位（SelectWindow.as:57/:64-65）：
		// —— _width/_height：LipiUIComponent 的 get_width/get_height 覆写
		//    直返背存（WhistleToolWindowTest 同款），:92 `height - 55`
		//    （非 me 支没有 me 支的 280 预写）与 :169 `(width-…)/2` 读
		//    null 直接抛 Invalid operation；
		// —— _confirmEnable：:171-173 尾段 `confirmButton.enable =
		//    this.confirmEnable` 写入 null 会把确认键闸（:330
		//    `enable == true`）恒关死
		Reflect.setField(win, "_width", 376.0);
		Reflect.setField(win, "_height", 345.0);
		Reflect.setField(win, "_confirmEnable", true);
		win.confirmButton = new LipiButton();
		win.buyButton = new LipiButton();
		win.cancelButton = new LipiButton();
		win.numbericStepper = new NumbericStepper();
		win.errorText = new ErrorText();
		win.infoTxt = new TextField();
		win.alertText = new TextField();
		win.mucaoPic = new Sprite();
		win.wl = new Sprite();
		var fd = MData.getInstance().farmData;
		win.farmData = fd;
		fd.animalFood = foodFull ? Std.int(MainData.MAX_FOOD) : 0;
		return win;
	}

	// me 假步进封顶（:111-113——max_num=min(amount,1000)、get_num=
	// amount<10?amount:10）：amount 30 → max 30 get 10；amount 5 →
	// max 5 get 5
	public function test_setData_friend_stepper_caps() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		Assert.equals(30, win.numbericStepper.max_num);
		Assert.equals(10, win.numbericStepper.get_num);
		var win2 = makeWindow();
		win2.data = {data: {amount: 5}};
		Assert.equals(5, win2.numbericStepper.max_num);
		Assert.equals(5, win2.numbericStepper.get_num);
	}

	// me 真 get_num 受饲料存量封顶（:114-118——MAX_FOOD(1000) -
	// host.animalFood 与 amount 取小）：amount 30、animalFood 990 →
	// 余量 10 < 30 → get 10；animalFood 998 → 余量 2 → get 2
	public function test_setData_me_stepper_capped_by_food_room() {
		setMe(true, 990);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		Assert.equals(10, win.numbericStepper.get_num);
		setMe(true, 998);
		var win2 = makeWindow();
		win2.data = {data: {amount: 30}};
		Assert.equals(2, win2.numbericStepper.get_num);
	}

	// amount==0 me 真（:120-133——归零 + 灰滤镜 + 「没有牧草了。」+
	// confirmEnable=false）
	public function test_setData_zero_amount_me_grays_and_disables() {
		setMe(true);
		var win = makeWindow();
		win.data = {data: {amount: 0}};
		Assert.equals(0, win.numbericStepper.min_num);
		Assert.equals(0, win.numbericStepper.get_num);
		Assert.equals("对不起，您物品包中没有牧草了。", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals(1, win.numbericStepper.leftButton.filters.length);
	}

	// amount==0 非 me（:134-137——另一文案含换行「种植，或通过高价购买
	// 来赠送。」）+ 购买钮显 confirm 隐（:146-149）
	public function test_setData_zero_amount_friend_buy_visible() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 0}};
		Assert.equals("对不起，您物品包中的牧草存量为0。您可以去农场\n种植，或通过高价购买来赠送。", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		Assert.isTrue(win.buyButton.visible);
		Assert.isFalse(win.confirmButton.visible);
	}

	// amount!=0 购买钮恒隐（:158-160——`if(amount != 0) buyButton.
	// visible = false` 净效果：buy 只在 amount==0 显）；双键滤镜空化
	// （:141-144）
	public function test_setData_nonzero_amount_buy_hidden() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		Assert.isFalse(win.buyButton.visible);
		Assert.isTrue(win.confirmButton.visible);
		Assert.equals(0, win.numbericStepper.leftButton.filters.length);
	}

	// 饲料丰足门（:161-168——farmData.animalFood==MAX_FOOD：步进归零
	// + buy enable 灰 + 「饲料丰足，无需添加。」覆写错误文案）
	public function test_setData_food_full_zeroes_and_disables() {
		setMe(true);
		var win = makeWindow(true);
		win.data = {data: {amount: 30}};
		Assert.equals(0, win.numbericStepper.get_num);
		Assert.isFalse(win.buyButton.enable);
		Assert.isFalse(win.confirmButton.enable);
		Assert.equals("饲料丰足，无需添加。", win.errorText.text);
	}

	// me 顶排（:79-88——height 280、errorText.y 180、confirmButton.y=
	// height-55=225、步进 y100）
	public function test_setData_me_repositions_layout() {
		setMe(true);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		Assert.floatEquals(280, win.height);
		Assert.floatEquals(180, win.errorText.y);
		Assert.floatEquals(225, win.confirmButton.y);
		Assert.floatEquals(100, win.numbericStepper.y);
	}

	// yellowBuyText 串（:175-178——me 且非 null：htmlText "VIP半价买
	// 牧草 "尾随空格）
	public function test_setData_yellow_buy_text_trailing_space() {
		setMe(true);
		var win = makeWindow();
		win.yellowBuyText = new TextField();
		win.data = {data: {amount: 30}};
		Assert.equals("VIP半价买牧草 ", win.yellowBuyText.htmlText);
	}

	// confirmButtonClick 链（:328-335——enable 真：先关窗后
	// confirmFn(get_num)）
	public function test_confirmButtonClick_closes_then_calls_fn() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		var got:Dynamic = null;
		win.confirmFn = function(n:Dynamic) got = n;
		win.confirmButtonClick(null);
		var closes = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.CLOSE && e.win == win) closes++;
		}
		Assert.equals(1, closes);
		Assert.equals(10, got);
	}

	// confirmButtonClick enable 假静默（:329 闸——confirmEnable=false
	// 落 confirmButton.enable）
	public function test_confirmButtonClick_disabled_silent() {
		setMe(true);
		var win = makeWindow();
		win.data = {data: {amount: 0}}; // 归零 → confirmEnable=false
		var fired = false;
		win.confirmFn = function(n:Dynamic) fired = true;
		win.confirmButtonClick(null);
		Assert.isFalse(fired);
		Assert.equals(0, env.windowEvents.length);
	}

	// buyButtonClick（:317-325——开 BuyFoodWindow + 关己）
	public function test_buyButtonClick_opens_buyfoodwindow() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		win.buyButton.enable = true;
		win.buyButtonClick(null);
		var opens = 0;
		var closes = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.OPEN && Std.isOfType(e.win, BuyFoodWindow)) opens++;
			if (e.kind == mc.events.WindowEvent.CLOSE && e.win == win) closes++;
		}
		Assert.equals(1, opens);
		Assert.equals(1, closes);
	}

	// buyButtonClick2（:399-406——openForName("shop",{tabSelected:1})
	// + 关己）
	public function test_buyButtonClick2_opens_shop_tab1() {
		setMe(false);
		var win = makeWindow();
		win.data = {data: {amount: 30}};
		win.buyButton.enable = true;
		win.buyButtonClick2(null);
		var shopOpens = 0;
		var closes = 0;
		for (e in env.windowEvents) {
			if (e.kind == mc.events.WindowEvent.OPEN && e.name == "shop") {
				shopOpens++;
				Assert.equals(1, e.arg.tabSelected);
			}
			if (e.kind == mc.events.WindowEvent.CLOSE && e.win == win) closes++;
		}
		Assert.equals(1, shopOpens);
		Assert.equals(1, closes);
	}
}
