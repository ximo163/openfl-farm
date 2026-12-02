package module.uitools.widgets;

import common.Consts;
import common.Session;
import entities.Player;
import module.uitools.UIController;
import module.uitools.UIToolsModel;
import module.uitools.widgets.profile.ExpBar;
import module.uitools.widgets.profile.Level;
import module.uitools.widgets.profile.PropertyText;
import openfl.text.TextField;
import utest.Assert;

/**
 * PersonInfo.onAccountInfoChanged 的差值 → openFloat 分派纯逻辑（issue
 * #112，write-tests 阶段）：顶栏附属飘字（金币/经验数字滚动前的
 * AddMoneyFloating/AddExpFloating 两枚）的判定钉——表驱动，金币/经验
 * 增量触发附属飘字的可判定信号。
 *
 * 出处（逐条在断言消息里复标）：
 * - legacy/decompiled/main3_v_221/scripts/module/uitools/widgets/
 *   PersonInfo.as:475-527（onAccountInfoChanged 全段）：金币支 :486-512
 *   （diff = myProfile.m_gold - goldValue != 0（:486-487）时——
 *   _goldValue == 0 首动守卫 :489 只同步显示不开飘，否则 NumAnimation
 *   滚动 + openFloat(FLOAT_TYPE_MONEY, {x:100, y:60, value:diff})
 *   :506-510）；经验支 :513-524（diff != 0（:513-514）且 _exp != 0
 *   （:516）时 openFloat(FLOAT_TYPE_EXP, {x:240, y:17, value:diff})
 *   :518-522）；尾段 :525-526 exp/rpValue 恒同步（rp 不开飘）。
 * - 事件链与数据源：UIToolsModel.as:253-300（updateHostInfo 的 account
 *   diff → EVENT_PLAYER_ACCOUNT_CHANGED（:296-298），PersonInfo 在
 *   onAddedToStage :185 挂听——eval 无舞台，测试按同一事件名手工挂听，
 *   判定核心是事件处理器本体）；myProfile 的 m_gold/m_exp/m_moral 字段
 *   映射 UIToolsModel.as:276-294。
 * - 飘字类型串：legacy/decompiled/main3_v_221/scripts/common/Consts.as
 *   （FLOAT_TYPE_MONEY "AddMoneyFloating" :108/FLOAT_TYPE_EXP
 *   "AddExpFloating" :110），openFloat 调用逐字出处 PersonInfo.as:506-510
 *   /:518-522（x:100,y:60 金币位 / x:240,y:17 经验位——issue #112 点名
 *   的两枚附属飘字）。
 *
 * 判定立场（// issue #112）：onAccountInfoChanged 的移植在
 * PersonInfo.hx:461-501（write-tests 核实逐字对齐 PersonInfo.as
 * :475-527；issue 原文「已核实」）——本表驱动钉是回归护网，对现行
 * 实现即绿
 *（#93 PropertyTextTest / #111 FloatingLayerTest 先例）；红与绿的界线
 * 在分派判定本身（守卫极性、差值符号、坐标逐字），不在素材链。
 *
 * 环境说明：
 * - ctor 装配素材（PropertyText→MoneyIcon→GoldIcon 等）在 eval 无资源
 *   抛 #2007（write-tests 容器实测），按 ToolBarTest/ConfigMergerTest
 *   先例 Type.createEmptyInstance 绕过 ctor、注入处理器读到的字段：
 *   ctor 赋的初值（_goldValue=0、_exp=0、_animation=null，
 *   PersonInfo.as:70-78）手工照抄，m_controller 换录音控制器（override
 *   openFloat 只记 (name, data)，不写总线——Controller.openFloat 的
 *   floatCtrl 转发链由 FarmLandsViewHarvestFloatTest 先例在别处钉）；
 * - set_exp/set_rpValue/set_updateGold 触及的显示件用最小假件：Level/
 *   ExpBar 空实例 + 注入的字段（Level._levelTextField；ExpBar
 *   _expText/_percent/_nextExp/_exp）、PropertyText 空实例 + TextField
 *   ——这些是数值显示的末端写入，与分派判定无关但必须不抛；
 * - 事件驱动走真 UIToolsModel.updateHostInfo：Session.host 直排
 *  （UIToolsModelTest 先例），updateHostInfo 的 account diff 派发是真
 *   事件链（target 即 model——onAccountInfoChanged 的 :481-484 cast
 *   由此通过）。
 */
@:access(module.uitools.widgets.PersonInfo)
@:access(module.uitools.widgets.profile.PropertyText)
@:access(module.uitools.widgets.profile.Level)
@:access(module.uitools.widgets.profile.ExpBar)
class PersonInfoAccountFloatTest {
	public function new() {}

	// 装配：空实例 PersonInfo（注入 ctor 初值 + 显示假件）+ 录音控制器 +
	// 真 UIToolsModel（事件挂听按 :185 的同一事件名）。返回五元组
	static function makeWorld():World {
		var host = new Player({});
		host._uId = 1;
		host._userName = "admin";
		host._money = 0;
		host._exp = 0;
		host._moralExp = 0;
		var s = Session.getInstance();
		s.host = host;
		s.currentUser = host;

		var ctrl = new RecordingUIController(null);
		var model = new UIToolsModel(null);

		var pi = Type.createEmptyInstance(PersonInfo);
		// ctor 初值照抄（PersonInfo.as:70-78——首动守卫的语义原点：
		// _goldValue==0/_exp==0 是「面板还没显示过值」的标记位）
		pi._goldValue = 0;
		pi._exp = 0;
		pi._nextExp = 0;
		pi._animation = null;
		pi._rpValue = 0;
		pi.m_controller = ctrl;
		// 显示假件：分派路径的末端写入（updateGold→_propertyText、
		// set_exp→_level/_expBar、set_rpValue→_rpPropertyText）不抛即可
		var pt = Type.createEmptyInstance(PropertyText);
		pt._goldText = new TextField();
		pi._propertyText = pt;
		var rpt = Type.createEmptyInstance(PropertyText);
		rpt._goldText = new TextField();
		pi._rpPropertyText = rpt;
		var lv = Type.createEmptyInstance(Level);
		lv._levelTextField = new TextField();
		pi._level = lv;
		var eb = Type.createEmptyInstance(ExpBar);
		eb._expText = new TextField();
		eb._percent = 0;
		eb._nextExp = 0;
		eb._exp = 0;
		pi._expBar = eb;
		// 监听装配：onAddedToStage 的账户事件行（PersonInfo.as:185）
		// 的同一事件名——eval 无舞台不进 onAddedToStage，判定核心是
		// 事件处理器本体（FloatingLayerTest 直调 floatingOpen 的同款立场）
		model.addEventListener(UIToolsModel.EVENT_PLAYER_ACCOUNT_CHANGED, pi.onAccountInfoChanged);
		return {pi: pi, ctrl: ctrl, model: model, host: host};
	}

	// 驱动：先把宿主账户钉到 (prevGold, prevExp) 并派发一次（播种面板显示
	// 值——首动守卫就位），清空录音后再钉到 (gold, exp) 派发第二次，
	// 返回第二次派发的 openFloat 录音
	static function drive(prevGold:Float, prevExp:Int, gold:Float, exp:Int):Array<{name:String, data:Dynamic}> {
		var w = makeWorld();
		w.host._money = prevGold;
		w.host._exp = prevExp;
		w.model.updateHostInfo();
		w.ctrl.openFloatCalls = [];
		w.host._money = gold;
		w.host._exp = exp;
		w.model.updateHostInfo();
		return w.ctrl.openFloatCalls;
	}

	// ---- 金币支（PersonInfo.as:486-512）----

	// 已显示过金币（_goldValue != 0）后增量：NumAnimation 滚动 +
	// FLOAT_TYPE_MONEY 飘字，payload 三键逐字（:506-510 的 x/y/value）
	public function test_money_increase_opens_money_float_at_100_60() {
		var calls = drive(100, 0, 150, 0);
		Assert.equals(1, calls.length, "金币增量恰好一次 openFloat（PersonInfo.as:506-510；经验无差不开）");
		if (calls.length != 1) {
			return; // 主断言未过即止——空表下标带出次生错误遮红因
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name,
			'FLOAT_TYPE_MONEY "AddMoneyFloating"（PersonInfo.as:506；Consts.as 类型串）');
		var p:Dynamic = calls[0].data;
		Assert.equals(100, Reflect.field(p, "x"), "x=100 逐字（PersonInfo.as:507）");
		Assert.equals(60, Reflect.field(p, "y"), "y=60 逐字（PersonInfo.as:508）");
		Assert.equals(50.0, Reflect.field(p, "value"),
			"value = diff 50（:486 计算的 _loc3_ = myProfile.m_gold - goldValue = 150-100，:509 入 payload）");
	}

	// 金币负增量（花费）同开：分派只在 diff != 0 且非首动，符号不设限
	//（:487 的 != 0 唯一条件；value 带负号原样进 payload）
	public function test_money_decrease_opens_money_float_with_negative_value() {
		var calls = drive(100, 0, 60, 0);
		Assert.equals(1, calls.length, "金币减少也开飘（:487 diff != 0 是唯一分派条件）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name);
		Assert.equals(-40.0, Reflect.field(calls[0].data, "value"),
			"value = 60-100 = -40 原样（:509 value:_loc3_，符号不修正）");
	}

	// 首动守卫（:489-493 的 _goldValue == 0 支）：面板还没显示过金币
	//（_goldValue==0，ctor 初值 :70）时首次非零变动只同步显示
	//（goldValue + updateGold 直写 :491-492）、不开飘——金币数滚动的
	// 初值基线，不是「收入」
	public function test_money_first_change_from_zero_seed_suppresses_float() {
		var calls = drive(0, 0, 200, 0);
		Assert.equals(0, calls.length,
			"_goldValue==0 的首动只同步不开飘（PersonInfo.as:489-493 首动守卫支；教训 lessons #111 金币/经验飘字首动守卫条）");
	}

	// ---- 经验支（PersonInfo.as:513-524）----

	// 已显示过经验（_exp != 0）后增量：FLOAT_TYPE_EXP 飘字，
	// payload 三键逐字（:518-522）
	public function test_exp_increase_opens_exp_float_at_240_17() {
		var calls = drive(0, 40, 0, 55);
		Assert.equals(1, calls.length, "经验增量恰好一次 openFloat（:518-522；金币无差不开）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[0].name,
			'FLOAT_TYPE_EXP "AddExpFloating"（PersonInfo.as:518）');
		var p:Dynamic = calls[0].data;
		Assert.equals(240, Reflect.field(p, "x"), "x=240 逐字（PersonInfo.as:519）");
		Assert.equals(17, Reflect.field(p, "y"), "y=17 逐字（PersonInfo.as:520）");
		Assert.equals(15, Reflect.field(p, "value"),
			"value = diff 15（:513 计算的 _loc3_ = myProfile.m_exp - _exp = 55-40，:521 入 payload；收获 15 经验正是白萝卜 cropExp，cropstype.php:5）");
	}

	// 经验减少的分派事实（守卫只看 diff != 0 与 _exp 非零，不看符号——
	// PersonInfo.as:514/:516 两处条件逐字，坐标与类型串同样逐字可钉）。
	// value 不钉：原链 uint(int) - int 在 AS3 里双操作数转 Number 得负数
	//（AVM2 numeric conversion），而 Haxe 的 UInt - Int 是模算术——eval/
	// cpp 实测环绕成 4294967286（write-tests 容器实测）、js 双精度反而
	// 得 -10，逐字值目标相关；且原版游玩经验只增不减（应答 echo 只加，
	// farmlandstatus_harvest.php:95 cropExp 正数），该输入域原版从未走
	// 到，属 spec/deviations.json 的裁决面、超出本 issue 的钉值范围
	public function test_exp_decrease_still_dispatches_but_value_is_target_dependent() {
		var calls = drive(0, 40, 0, 30);
		Assert.equals(1, calls.length, "经验减少也开飘（PersonInfo.as:514 diff != 0 与 :516 _exp != 0 是唯一分派条件，符号不设限）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[0].name, "FLOAT_TYPE_EXP（:518）");
		Assert.equals(240, Reflect.field(calls[0].data, "x"), "x=240 逐字（:519）");
		Assert.equals(17, Reflect.field(calls[0].data, "y"), "y=17 逐字（:520）");
	}

	// 经验首动守卫（:516 的 _exp != 0 条件）：面板还没显示过经验时
	// 首次变动不开飘（exp 显示恒同步 :525，但飘字被守卫压掉）——与金币
	// 支对称。plant 场景的逐帧实例：uid=1 初始 exp=0（fixture
	// mync-user-run.json，initialized.sql 快照）→ 种植应答 exp=2
	//（farmlandstatus_planting.php:79 echo "exp":2，客户端
	// FarmLandModel.as:1188-1217 parseInt(exp) → updateHostAccount
	//（:1217）→ Session.as:412 MSG_HOST_CHANGED → UIController.hx:446
	// 挂听 onHostDataChanged → updateHostInfo）时是账户的首次经验变动，
	// 面板 _exp=0（ctor 初值 PersonInfo.as:71，此前无差值可写）被 :516
	// 守卫压住不开飘（尾段 :525 同步为 2）；其后的浇水 +2（2→4，
	// farmlandstatus_water.php:65 echo "exp":2 → FarmLandModel.as:241
	// updateHostAccount 同链）已过守卫，浇水步即开一枚 AddExpFloating；
	// 再其后的收获 +15（4→19）同样过守卫开飘（write-tests 对 legacy 链
	// 的推断，逐环出处如上）
	public function test_exp_first_change_from_zero_seed_suppresses_float() {
		var calls = drive(0, 0, 0, 2);
		Assert.equals(0, calls.length,
			"_exp==0 的首动不开经验飘（PersonInfo.as:516 守卫——exp 恒同步 :525，飘字被压）");
	}

	// 无变化：差值 0 → 零派发（:487/:514 的 != 0 门；updateHostInfo 侧
	// 的 diff 门（UIToolsModel.as:253-300）在本用例根本不派发账户事件，
	// 双门同向——钉的是处理器侧门，模型侧由 UIToolsModelTest 钉）
	public function test_no_change_opens_nothing() {
		var calls = drive(100, 40, 100, 40);
		Assert.equals(0, calls.length, "金币/经验都无差 → 零 openFloat（PersonInfo.as:487/:514）");
	}

	// ---- 两枚齐发（issue #112 点名的「同帧两枚附属飘字」形态）----

	// 金币 +15、经验 +15 同帧：两枚都开，顺序是先金币后经验（:506 先于
	// :518——源码顺序即分派顺序，事件处理器单线程同步跑完）
	public function test_money_and_exp_change_together_open_both_in_source_order() {
		var calls = drive(100, 40, 115, 55);
		Assert.equals(2, calls.length, "金币经验同帧齐增 → 两枚附属飘字（issue #112「同帧还有两枚附属飘字」）");
		if (calls.length != 2) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name, "先金币（PersonInfo.as:506 在 :518 前）");
		Assert.equals(15.0, Reflect.field(calls[0].data, "value"), "金币 diff 15");
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[1].name, "后经验（:518）");
		Assert.equals(15, Reflect.field(calls[1].data, "value"), "经验 diff 15");
	}
}

typedef World = {
	pi:PersonInfo,
	ctrl:RecordingUIController,
	model:UIToolsModel,
	host:Player,
};

// 录音控制器：openFloat 不写总线、只记 (name, data)——分派判定是验收面，
// 真实的 Controller.openFloat → floatCtrl.open 转发链是逐字直译且由
// FloatingLayerTest 在注册表侧钉过，这里不重复
private class RecordingUIController extends UIController {
	public var openFloatCalls:Array<{name:String, data:Dynamic}> = [];

	override public function openFloat(param1:String, param2:Dynamic):Void {
		openFloatCalls.push({name: param1, data: param2});
	}
}
