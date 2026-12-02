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
 *   PersonInfo.as:475-527（onAccountInfoChanged 全段）：金币支 :482-510
 *   （diff = myProfile.m_gold - goldValue != 0 时——_goldValue == 0 首动
 *   守卫 :485 只同步显示不开飘，否则 NumAnimation 滚动 +
 *   openFloat(FLOAT_TYPE_MONEY, {x:100, y:60, value:diff}) :505-509）；
 *   经验支 :512-522（diff = myProfile.m_exp - _exp != 0 且 _exp != 0 时
 *   openFloat(FLOAT_TYPE_EXP, {x:240, y:17, value:diff}) :517-521）；
 *   尾段 :524-525 exp/rpValue 恒同步（rp 不开飘）。
 * - 事件链与数据源：UIToolsModel.as:272-302（updateHostInfo 的 account
 *   diff → EVENT_PLAYER_ACCOUNT_CHANGED，PersonInfo 在 onAddedToStage
 *   :190-192 挂听——eval 无舞台，测试按同一事件名手工挂听，判定核心是
 *   事件处理器本体）；myProfile 的 m_gold/m_exp/m_moral 字段映射
 *   UIToolsModel.as:273-292。
 * - 飘字类型串：legacy/decompiled/main3_v_221/scripts/common/Consts.as
 *   （FLOAT_TYPE_MONEY "AddMoneyFloating"/FLOAT_TYPE_EXP
 *   "AddExpFloating"），坐标逐字出处 PersonInfo.as:506/:518（x:100,y:60
 *   金币位 / x:240,y:17 经验位——issue #112 点名的两枚附属飘字）。
 *
 * 判定立场（// issue #112）：PersonInfo.hx:482-498 移植已核实在位
 *（issue 原文「已核实」）——本表驱动钉是回归护网，对现行实现即绿
 *（#93 PropertyTextTest / #111 FloatingLayerTest 先例）；红与绿的界线
 * 在分派判定本身（守卫极性、差值符号、坐标逐字），不在素材链。
 *
 * 环境说明：
 * - ctor 装配素材（PropertyText→MoneyIcon→GoldIcon 等）在 eval 无资源
 *   抛 #2007（write-tests 容器实测），按 ToolBarTest/ConfigMergerTest
 *   先例 Type.createEmptyInstance 绕过 ctor、注入处理器读到的字段：
 *   ctor 赋的初值（_goldValue=0、_exp=0、_animation=null，
 *   PersonInfo.as:68-76）手工照抄，m_controller 换录音控制器（override
 *   openFloat 只记 (name, data)，不写总线——Controller.openFloat 的
 *   floatCtrl 转发链由 FarmLandsViewHarvestFloatTest 先例在别处钉）；
 * - set_exp/set_rpValue/set_updateGold 触及的显示件用最小假件：Level/
 *   ExpBar 空实例 + 注入的字段（Level._levelTextField；ExpBar
 *   _expText/_percent/_nextExp/_exp）、PropertyText 空实例 + TextField
 *   ——这些是数值显示的末端写入，与分派判定无关但必须不抛；
 * - 事件驱动走真 UIToolsModel.updateHostInfo：Session.host 直排
 *  （UIToolsModelTest 先例），updateHostInfo 的 account diff 派发是真
 *   事件链（target 即 model——onAccountInfoChanged 的 :479-481 cast
 *   由此通过）。
 */
@:access(module.uitools.widgets.PersonInfo)
@:access(module.uitools.widgets.profile.PropertyText)
@:access(module.uitools.widgets.profile.Level)
@:access(module.uitools.widgets.profile.ExpBar)
class PersonInfoAccountFloatTest {
	public function new() {}

	// 装配：空实例 PersonInfo（注入 ctor 初值 + 显示假件）+ 录音控制器 +
	// 真 UIToolsModel（事件挂听按 :190-192 的同一事件名）。返回五元组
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
		// ctor 初值照抄（PersonInfo.as:68-76——首动守卫的语义原点：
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
		// 监听装配：onAddedToStage 的账户事件行（PersonInfo.as:190-192）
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

	// ---- 金币支（PersonInfo.as:482-510）----

	// 已显示过金币（_goldValue != 0）后增量：NumAnimation 滚动 +
	// FLOAT_TYPE_MONEY 飘字，payload 三键逐字（:505-509 的 x/y/value）
	public function test_money_increase_opens_money_float_at_100_60() {
		var calls = drive(100, 0, 150, 0);
		Assert.equals(1, calls.length, "金币增量恰好一次 openFloat（PersonInfo.as:505-509；经验无差不开）");
		if (calls.length != 1) {
			return; // 主断言未过即止——空表下标带出次生错误遮红因
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name,
			'FLOAT_TYPE_MONEY "AddMoneyFloating"（PersonInfo.as:505；Consts.as 类型串）');
		var p:Dynamic = calls[0].data;
		Assert.equals(100, Reflect.field(p, "x"), "x=100 逐字（PersonInfo.as:506）");
		Assert.equals(60, Reflect.field(p, "y"), "y=60 逐字（PersonInfo.as:507）");
		Assert.equals(50.0, Reflect.field(p, "value"),
			"value = diff 50（:485/508 的 _loc3_ = myProfile.m_gold - goldValue = 150-100）");
	}

	// 金币负增量（花费）同开：分派只在 diff != 0 且非首动，符号不设限
	//（:482 的 != 0 唯一条件；value 带负号原样进 payload）
	public function test_money_decrease_opens_money_float_with_negative_value() {
		var calls = drive(100, 0, 60, 0);
		Assert.equals(1, calls.length, "金币减少也开飘（:482 diff != 0 是唯一分派条件）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name);
		Assert.equals(-40.0, Reflect.field(calls[0].data, "value"),
			"value = 60-100 = -40 原样（:508 value:_loc3_，符号不修正）");
	}

	// 首动守卫（:485-490）：面板还没显示过金币（_goldValue==0，ctor 初值
	// :68）时首次非零变动只同步显示（goldValue + updateGold 直写）、
	// 不开飘——金币数滚动的初值基线，不是「收入」
	public function test_money_first_change_from_zero_seed_suppresses_float() {
		var calls = drive(0, 0, 200, 0);
		Assert.equals(0, calls.length,
			"_goldValue==0 的首动只同步不开飘（PersonInfo.as:485-490 首动守卫；教训 lessons #111 金币/经验飘字首动守卫条）");
	}

	// ---- 经验支（PersonInfo.as:512-522）----

	// 已显示过经验（_exp != 0）后增量：FLOAT_TYPE_EXP 飘字，
	// payload 三键逐字（:517-521）
	public function test_exp_increase_opens_exp_float_at_240_17() {
		var calls = drive(0, 40, 0, 55);
		Assert.equals(1, calls.length, "经验增量恰好一次 openFloat（:517-521；金币无差不开）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[0].name,
			'FLOAT_TYPE_EXP "AddExpFloating"（PersonInfo.as:517）');
		var p:Dynamic = calls[0].data;
		Assert.equals(240, Reflect.field(p, "x"), "x=240 逐字（PersonInfo.as:518）");
		Assert.equals(17, Reflect.field(p, "y"), "y=17 逐字（PersonInfo.as:519）");
		Assert.equals(15, Reflect.field(p, "value"),
			"value = diff 15（:513/520 的 _loc3_ = myProfile.m_exp - _exp = 55-40；收获 15 经验正是白萝卜 cropExp，cropstype.php:5）");
	}

	// 经验减少的分派事实（守卫只看 diff != 0 与 _exp 非零，不看符号——
	// PersonInfo.as:514/:517 两处条件逐字，坐标与类型串同样逐字可钉）。
	// value 不钉：原链 uint(int) - int 在 AS3 里双操作数转 Number 得负数
	//（AVM2 numeric conversion），而 Haxe 的 UInt - Int 是模算术——eval/
	// cpp 实测环绕成 4294967286（write-tests 容器实测）、js 双精度反而
	// 得 -10，逐字值目标相关；且原版游玩经验只增不减（应答 echo 只加，
	// farmlandstatus_harvest.php:93 cropExp 正数），该输入域原版从未走
	// 到，属 spec/deviations.json 的裁决面、超出本 issue 的钉值范围
	public function test_exp_decrease_still_dispatches_but_value_is_target_dependent() {
		var calls = drive(0, 40, 0, 30);
		Assert.equals(1, calls.length, "经验减少也开飘（PersonInfo.as:514 diff != 0 与 :517 _exp != 0 是唯一分派条件，符号不设限）");
		if (calls.length != 1) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[0].name, "FLOAT_TYPE_EXP（:517）");
		Assert.equals(240, Reflect.field(calls[0].data, "x"), "x=240 逐字（:518）");
		Assert.equals(17, Reflect.field(calls[0].data, "y"), "y=17 逐字（:519）");
	}

	// 经验首动守卫（:515-516 的 _exp != 0 条件）：面板还没显示过经验时
	// 首次变动不开飘（exp 显示恒同步 :524，但飘字被守卫压掉）——与金币
	// 支对称：播种事件（plant 场景浇水 +2 经验的那一帧）不发附属飘字，
	// 其后的收获 +15 才发（issue #112 的场景推断链）
	public function test_exp_first_change_from_zero_seed_suppresses_float() {
		var calls = drive(0, 0, 0, 2);
		Assert.equals(0, calls.length,
			"_exp==0 的首动不开经验飘（PersonInfo.as:515 守卫——exp 恒同步 :524，飘字被压）");
	}

	// 无变化：差值 0 → 零派发（:482/:514 的 != 0 门；updateHostInfo 侧
	// 的 diff 门（UIToolsModel.as:272-302）在本用例根本不派发账户事件，
	// 双门同向——钉的是处理器侧门，模型侧由 UIToolsModelTest 钉）
	public function test_no_change_opens_nothing() {
		var calls = drive(100, 40, 100, 40);
		Assert.equals(0, calls.length, "金币/经验都无差 → 零 openFloat（PersonInfo.as:482/:514）");
	}

	// ---- 两枚齐发（issue #112 点名的「同帧两枚附属飘字」形态）----

	// 金币 +15、经验 +15 同帧：两枚都开，顺序是先金币后经验（:505 先于
	// :517——源码顺序即分派顺序，事件处理器单线程同步跑完）
	public function test_money_and_exp_change_together_open_both_in_source_order() {
		var calls = drive(100, 40, 115, 55);
		Assert.equals(2, calls.length, "金币经验同帧齐增 → 两枚附属飘字（issue #112「同帧还有两枚附属飘字」）");
		if (calls.length != 2) {
			return;
		}
		Assert.equals(Consts.FLOAT_TYPE_MONEY, calls[0].name, "先金币（PersonInfo.as:505 在 :517 前）");
		Assert.equals(15.0, Reflect.field(calls[0].data, "value"), "金币 diff 15");
		Assert.equals(Consts.FLOAT_TYPE_EXP, calls[1].name, "后经验（:517）");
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
