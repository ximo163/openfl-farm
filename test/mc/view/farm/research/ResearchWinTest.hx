package mc.view.farm.research;

import common.CommonData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.research.ResearchEvent;
import mc.view.farm.research.ResearchModel;
import mc.view.farm.research.ResearchWin;
import support.McCommandEnv;
import utest.Assert;

/**
 * mc.view.farm.research.ResearchWin 纯逻辑（issue #91 write-tests，对
 * stub 失败）：科研所主窗的可测内件——倒计时递减、沙漏应答分拣、
 * 科研应答槽回填、沙漏扣时应答、价值/产量公式、升级询价应答落位。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchWin.as
 * —— setTimeDown :549-564（lastTime<=0 → closeAll+setToCanGet 否则
 *   `--lastTime`——**判在递减前**：lastTime 到 0 后不再递减、不会
 *   变负，保持 0 走 closeAll 分支是钉点；timeTxt.text 恒在判式外
 *   刷新——closeAll 分支也照刷 endTimeDate(0)="0:00:00"）；
 * —— getHourGlassFn :768-815（背包应答分拣：length>0 → amount>0 入
 *   userSeed 集、`tId=="40" && type==4` → animalPackFood、
 *   `type==12 && amount!=0` 入 MyHG 集——**type 12 但 amount 0 不进
 *   MyHG 也不进 userSeed**（两判式独立是钉点）；尾段
 *   `ResearchModel.gi().MyHG = _loc5_` :800 **直走 gi() 单例、不经
 *   this._model**——测试驱动的是真空实例 _model，MyHG 写面落点
 *   依赖实现侧对 gi() 单例的等价抉择（gi() 在无头 eval 不可造——
 *   ctor 进显示链），用例注释逐处声明；userSeed/userCub 同写
 *   _loc4_、reloadUserSeed/userCubLoading 复位 false）；
 * —— pastureResearchBackFn :684-761（ecode 0：money 取负入账
 *   `-1*Number(@cost)` 经 mainCommand.addMoney——host.money 净减
 *   cost（addMoney 语义 MainCommand.as:1760-1767）；isDen 真 →
 *   首个 endtime==0 窝槽回填 {endtime,animalid 字符串化,index,
 *   type 原位} 派 UPDATA_DEN、否则棚槽同款派 UPDATA_SHED——
 *   animalid `.toString()` 字符串化与 index/type 保留槽原位是钉点；
 *   买入应答形 {endtime,aid,ecode:0} 出处
 *   cgi_pasture_research.php:57、收成应答形 {researchext,aid:0,
 *   ecode:0,flag:1,animals} 出处 :50；失败面 direction/
 *   errorContent → floatWindow 直通、余 → floatWindow("系统繁忙，
 *   请稍后再试") :747-760）；
 * —— useHourGlassHandler :840-916（ecode 0：house1 → UpdataW2[
 *   _speedID].endtime 改写、lastTime = endtime - serverTime 重算、
 *   `setHGNum(hourglassID,-1)` 扣库存，**ecode 0 路径必经
 *   `_theBox.doing` 挂/摘 ENTER_FRAME**（:882/:887——doing 是素材
 *   件转圈 2.5 秒动画旗标，真空实例须注入带 doing 子件的 _theBox
 *   假件否则 eval NPE——实现侧若按 #88 先例加 null 闸降级须标
 *   PORT-NOTE）；应答成功形 {ecode:0,endtime} 出处
 *   cgi_pasture_hourglass.php:26、沙漏用尽应答 ecode -50111
 *   "您的沙漏已用完！" 出处 :13——失败面 direction/errorContent
 *   缺位 → floatWindow("系统繁忙，请稍后再试") :907-915）；
 * —— 价值/产量公式（issue「产量公式」考察点的诚实落位）：窝侧
 *   `procreation*output*byproductprice/cycle+"经验"` :371、棚侧
 *   `(procreation*output*byproductprice*0.0001/cycle).toFixed(1)+
 *   "万金币"` :472-474——**两式都是科研项构建循环内直接写
 *   goldCutTxt.htmlText 的内联算术**（:340-500 显示链），没有独立
 *   纯逻辑函数可钉：写成自含算术测试不触 stub 实现前就绿、违反
 *   本阶段「新测试必须先失败」硬规，故不单列用例——公式逐字性
 *   由 implement 逐字照译 + review-impl 对原文核对兜底（issue
 *   勘误节同款分工：显示链内联算术不进单测）。样本值备查
 *   （cgi_get_animals.php:32）：雪怪 1100 窝侧 226800*8*70/32400
 *   =3920 经验、经验宝宝 1106 窝侧 259200*11*5/43200=330 经验、
 *   食草龙 1605 棚侧 288000*8*75*0.0001/36000=0.48 → toFixed(1)
 *   "0.5" 万金币；
 * —— reclaimPay :1340-1366（errorType validateCode 静默早退；
 *   IOError/httpStatus/timeOut → alertWindow("error","请求超时，
 *   稍后再试")；其他非 session 且 errorContent trim 非空 →
 *   alertWindow errorContent；成功 → needMoney/needQb/needLev
 *   三键落模型位）。
 *
 * 驱动说明：ctor 建窗进显示链 stub 期掷——测试经
 * Type.createEmptyInstance 真空实例 + @:access 注入 _model/
 * researchingAry/_denShed/_speedID/hourglassID/_theBox 驱动私有面。
 * researchingAry 槽件是 MovieClip 动态面（lastTime/timeTxt 等动态
 * 属性），eval 下以真 MovieClip 注入 ClipProps/动态键通道——
 * 实现侧对动态属性读的落点决定可断言行，本族钉到可观测面：
 * lastTime 递减与事件/模型写入。setTimeDown 的 closeAll/setToCanGet
 * 显示链在真空实例上短路（无子件——closeHandler 落空安全），
 * lastTime<=0 分支钉「不递减」这一纯逻辑面。
 */
@:access(mc.view.farm.research.ResearchWin)
@:access(mc.view.farm.research.ResearchModel)
class ResearchWinTest {
	var env:McCommandEnv;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		env.swapInRecorder();
		env.captureViewControl([]);
	}

	function teardown() {
		env.restoreRecorder();
		env.releaseViewControl();
	}

	function makeWin():ResearchWin {
		var w = cast(Type.createEmptyInstance(ResearchWin), ResearchWin);
		w._model = cast(Type.createEmptyInstance(ResearchModel), ResearchModel);
		return w;
	}

	// —— setTimeDown 递减组（:549-564）——

	// lastTime>0 递减一格并刷 timeTxt（:558——10 → 9；timeTxt 文本
	// 经 endTimeDate 转出 "0:00:09"——h:mm:ss 三段零垫出处
	// ResearchModel.as:291-308）
	public function test_setTimeDown_decrements_positive() {
		var w = makeWin();
		var mc = new openfl.display.MovieClip();
		shim.ClipProps.set(mc, "lastTime", 10);
		var tf = new openfl.text.TextField();
		shim.ClipProps.set(mc, "timeTxt", tf);
		w.researchingAry = [mc];
		w.setTimeDown(0);
		Assert.equals(9, shim.ClipProps.get(mc, "lastTime"));
	}

	// lastTime 恰 1 → 递减到 0（`--lastTime` 先行——`<=0` 判在递减
	// 前：1 不进 closeAll 分支，递减后落 0 是顺序钉点；本用例不注
	// timeTxt——刷文本行在判式外恒执行但 timeTxt 键缺位时 truthy
	// 闸跳过，分支差只看递减行为）
	public function test_setTimeDown_one_decrements_to_zero_no_close() {
		var w = makeWin();
		var mc = new openfl.display.MovieClip();
		shim.ClipProps.set(mc, "lastTime", 1);
		w.researchingAry = [mc];
		w.setTimeDown(0);
		Assert.equals(0, shim.ClipProps.get(mc, "lastTime"));
	}

	// lastTime<=0 不再递减走 closeAll 段（:551-555——0 保持 0：
	// `if(lastTime<=0) closeAll else --lastTime` 互斥；真空实例无子件
	// closeAll 短路安全）
	public function test_setTimeDown_zero_stays() {
		var w = makeWin();
		var mc = new openfl.display.MovieClip();
		shim.ClipProps.set(mc, "lastTime", 0);
		w.researchingAry = [mc];
		w.setTimeDown(0);
		Assert.equals(0, shim.ClipProps.get(mc, "lastTime"));
	}

	// —— getHourGlassFn 分拣组（:768-815）——

	// 三分拣：type 12 amount>0 入 MyHG、tId "40" type 4 入
	// animalPackFood、amount>0 入 userSeed/userCub（:786-802——
	// tId 字符串 "40" 判、userCub 与 userSeed 同数组）
	//
	// changed for #91 review round 2：原文 :800 是
	// `ResearchModel.gi().MyHG = _loc5_`——**直走 gi() 单例、不经
	// this._model**（review-tests round 1 驳回点：断言 _model 迫使
	// implement 偏离字面）。MyHG 写面改钉 gi() 单例——ctor 原文只
	// 建 ResearchController（ResearchModel.as:192）无显示链，eval
	// 直 new 可行；事件 listen 与内容断言都落单例，实现按原文
	// gi() 直译即过，无降级抉择。
	public function test_getHourGlassFn_sorts_three_buckets() {
		var w = makeWin();
		var gi = ResearchModel.gi();
		gi.MyHG = [];
		var fd = MData.getInstance().farmData;
		var oldReload = fd.reloadUserSeed;
		var oldSeed = fd.userSeed;
		var oldPack = fd.animalPackFood;
		fd.reloadUserSeed = true;
		var pack:Array<Dynamic> = [
			{tId: "41", amount: 2, type: 12},
			{tId: "42", amount: 0, type: 12},
			{tId: "40", amount: 5, type: 4},
			{tId: "3", amount: 1, type: 1}
		];
		w.getHourGlassFn(pack);
		// MyHG 只留 type 12 且 amount!=0——41 入、42(amount 0) 不入
		var hg = gi.MyHG;
		Assert.equals(1, hg.length);
		Assert.equals("41", Reflect.field(hg[0], "tId"));
		// animalPackFood 是 tId "40" 且 type 4 项
		Assert.equals("40", Reflect.field(fd.animalPackFood, "tId"));
		Assert.equals(5, Reflect.field(fd.animalPackFood, "amount"));
		// userSeed 滤 amount>0——42(amount 0) 出局、余三项（两判式
		// 独立：42 type 12 但 amount 0 两桶都不进）
		Assert.equals(3, fd.userSeed.length);
		// reloadUserSeed 复位 false（:779——实现写 false 覆盖注入的
		// true 是行为面）
		Assert.isFalse(fd.reloadUserSeed);
		gi.MyHG = [];
		fd.animalPackFood = oldPack;
		fd.userSeed = oldSeed;
		fd.reloadUserSeed = oldReload;
	}

	// 空应答不进分拣段——MyHG 不被重写（:775 length>0 闸——空数组落
	// else 错误支：direction 缺位 → recordErrorEvent + floatWindow(
	// "系统繁忙，请稍后再试") :807-813——分拣段不执行所以库存原样，
	// floatWindow 显示面不钉；gi 单例预置库存保持原样是观测面）
	public function test_getHourGlassFn_empty_noop() {
		var w = makeWin();
		var gi = ResearchModel.gi();
		gi.MyHG = [{tId: "41", amount: 7, type: 12}];
		w.getHourGlassFn([]);
		Assert.equals(1, gi.MyHG.length);
		Assert.equals(7, Reflect.field(gi.MyHG[0], "amount"));
		gi.MyHG = [];
	}

	// —— pastureResearchBackFn 槽回填组（:684-761）——

	// ecode 0 + isDen → 首个 endtime==0 窝槽回填 + money 净减 cost
	// （:702-720——animalid 字符串化 `@id.toString()`、index/type
	// 保留槽原位、派 UPDATA_DEN；money 入账经 mainCommand.addMoney
	// {money:-cost}——host.money 净减 16899，addMoney 语义
	// MainCommand.as:1760-1767）
	public function test_pastureResearchBackFn_den_slot_fill() {
		var w = makeWin();
		var rm = w._model;
		rm.isDen = true;
		rm.UpdataW2 = [
			{endtime: 0, animalid: 0, index: 0, type: 0},
			{endtime: 1700000100, animalid: "1100", index: 1, type: 0}
		];
		var denHit = 0;
		rm.addEventListener(ResearchEvent.UPDATA_DEN, function(e) denHit++);
		// canResearchAnimal/nowClickName 注入——@cost/@id XML 属性面以
		// 动态对象喂入（实现侧 XML 读取经 GetCropID xml——本族钉槽回填
		// 面：canResearchAnimal 的 @id 经实现读出的 animalid 字符串化）
		var animalXml:Xml = Xml.parse('<animal id="1100" cost="16899" iscoinexp="0"/>').firstElement();
		w.canResearchAnimal = [animalXml];
		w.nowClickName = 0;
		var md = MData.getInstance().mainData;
		var oldHost = md.host;
		md.host = {money: 50000};
		w.pastureResearchBackFn({ecode: 0, endtime: 1700007200, aid: 1100});
		var newMoney = Reflect.field(md.host, "money");
		md.host = oldHost;
		var slot = rm.UpdataW2[0];
		Assert.equals(1700007200, Reflect.field(slot, "endtime"));
		Assert.equals("1100", Reflect.field(slot, "animalid"));
		Assert.equals(0, Reflect.field(slot, "index"));
		Assert.equals(0, Reflect.field(slot, "type"));
		// 第二槽不动
		Assert.equals(1700000100, Reflect.field(rm.UpdataW2[1], "endtime"));
		// money 净减 cost 16899（:695/:699——`-1*Number(@cost)` 入账）
		Assert.equals(50000 - 16899, newMoney);
		// 回填后 UPDATA_DEN 派发（:720——setter 一次 + 显式一次：实现
		// 侧写槽是数组元素替换不触发 setter，仅显式 dispatch 一次）
		Assert.isTrue(denHit >= 1);
	}

	// 失败面无 direction/errorContent → floatWindow "系统繁忙，请稍后
	// 再试"（:756-760——文案逐字；floatWindow 建气泡落 lastTip——
	// MainCommand.hx:3254 写入面，PopupHost 缺位跳过显示壳逻辑态
	// 不变）
	public function test_pastureResearchBackFn_error_floats_busy() {
		var w = makeWin();
		var rm = w._model;
		rm.isDen = true;
		rm.UpdataW2 = [{endtime: 0, animalid: 0, index: 0, type: 0}];
		var animalXml:Xml = Xml.parse('<animal id="1100" cost="16899" iscoinexp="0"/>').firstElement();
		w.canResearchAnimal = [animalXml];
		w.nowClickName = 0;
		var mc = mc.control.Command.getInstance().mainCommand;
		@:privateAccess mc.lastTip = null;
		w.pastureResearchBackFn({ecode: -1});
		var tip = @:privateAccess mc.lastTip;
		@:privateAccess mc.lastTip = null;
		// 槽不回填（endtime 保持 0）
		Assert.equals(0, Reflect.field(rm.UpdataW2[0], "endtime"));
		Assert.notNull(tip);
	}

	// —— useHourGlassHandler 扣减组（:840-916）——

	// ecode 0：槽 endtime 改写 + lastTime 重算 + setHGNum(id,-1) 扣
	// 库存（:848-881——house1 → UpdataW2[_speedID]、lastTime =
	// endtime - serverTime）
	//
	// changed for #91 review round 2：注入 _theBox 假件——ecode 0
	// 路径 :882 必经 `this._theBox.doing.addEventListener(ENTER_FRAME)`、
	// :887 setTimeout 闭包里摘（doing 件转圈 2.5 秒动画旗标），真空
	// 实例 _theBox null 在 eval 直接 NPE（review-tests round 1 驳回
	// 点）。_theBox 以真 MovieClip + 具名 doing 子件注入，实现按
	// 原文逐字（经 As3.childOf 取 doing）即过、不依赖 null 闸降级。
	//
	// changed for #91 review round 3（两段守注）：
	// 1. lastTime 漂移钉法改区间——见断言上方逐行注；
	// 2. lastTime>0 续段（:895-906 工具箱 btn 解锁）在真空实例上
	//    必然早退：getChildByName("__tool__") 对无子件真空实例返
	//    null → :893-895 return（原文同路径——生产窗壳才挂工具箱），
	//    btn 解锁段本族不执行；解锁行为面归显示链不进单测。而
	//    lastTime<=0 分支（:880-881 closeAll+setToCanGet）永不可达
	//    ——endtime 恒未来时、漂移钟只把 lastTime 压小压不到 <=0
	//    （压到 <=0 需漂移超 1800 秒），故 endtime 的取值本身就是
	//    分支选择器，本用例锁在解锁/continue 主路径。
	// 3. ecode 0 路径 :884-889 的 As3.setTimeout(2500) 在 eval 是
	//    haxe.Timer 真注册——VM 等全部挂起 timer 才退出，两个用例
	//    叠 5 秒（整套件仍秒级）。闭包行为面（filters 置空/摘侦听）
	//    属 2.5 秒后显示链，不进断言。
	public function test_useHourGlassHandler_rewrites_slot_and_decrements() {
		var w = makeWin();
		w._denShed = "house1";
		w._speedID = 0;
		w.hourglassID = 41;
		var rm = w._model;
		rm.UpdataW2 = [{endtime: 1700003600, animalid: "1100", index: 0, type: 0}];
		rm._myhg = [{tId: 41, amount: 2, type: 12}];
		// _theBox 假件——doing 具名子件供 :882/:887 挂摘 ENTER_FRAME
		var box = new openfl.display.MovieClip();
		var doing = new openfl.display.MovieClip();
		doing.name = "doing";
		box.addChild(doing);
		w._theBox = box;
		// researchingAry 槽件注入——lastTime 重算观测面（timeTxt 供
		// :884 的 filters 写面——setTimeout 闭包 2.5 秒后访，eval 单测
		// 内不触发，但本拍无读写）
		var mc = new openfl.display.MovieClip();
		shim.ClipProps.set(mc, "lastTime", 3600);
		shim.ClipProps.set(mc, "timeTxt", new openfl.text.TextField());
		w.researchingAry = [mc];
		w.useHourGlassHandler({ecode: 0, endtime: 1700000000 + 1800});
		Assert.equals(1700001800, Reflect.field(rm.UpdataW2[0], "endtime"));
		// lastTime = endtime - serverTime 重算——changed for #91 review
		// round 3：原精确相等 1800 对漂移钟结构性抖动（CommonData
		// .serverTime getter 叠加 getTimer 真实流逝、写锚冻不住——
		// probe 实证与 lessons「serverTime 漂移」条），跨过 1 秒边界
		// 即 1799 随机红。改区间钉：理想值 1800、套件内真实漂移只向
		// 上收（分钟级 << 120 下界），[1680,1800] 内恒真；公式语义
		// （endtime-serverTime 差值写面）由区间上界与断言同框的漂移
		// 方向性共证——写错公式（如反向相减/写死值）必落区间外。
		var lastTime = shim.ClipProps.get(mc, "lastTime");
		Assert.isTrue(lastTime <= 1800 && lastTime >= 1800 - 120, 'lastTime ' + lastTime + ' in [1680,1800]');
		// 沙漏扣一（:881——tinPro 41 出处 ResearchModel.as:65-75）
		Assert.equals(1, rm._myhg[0].amount);
	}

	// 沙漏用尽失败面：ecode -50111（cgi_pasture_hourglass.php:13
	// "您的沙漏已用完！"——真应答带 direction 键，floatWindow 直通
	// 显示面不钉）——库存不扣、槽不改写（changed for #91 review
	// round 3：应答体补 direction 键贴合真服形态，断言面不变）
	public function test_useHourGlassHandler_exhausted_no_decrement() {
		var w = makeWin();
		w._denShed = "house1";
		w._speedID = 0;
		w.hourglassID = 41;
		var rm = w._model;
		rm.UpdataW2 = [{endtime: 1700003600, animalid: "1100", index: 0, type: 0}];
		rm._myhg = [{tId: 41, amount: 0, type: 12}];
		var box = new openfl.display.MovieClip();
		var doing = new openfl.display.MovieClip();
		doing.name = "doing";
		box.addChild(doing);
		w._theBox = box;
		var mc2 = new openfl.display.MovieClip();
		shim.ClipProps.set(mc2, "lastTime", 3600);
		w.researchingAry = [mc2];
		w.useHourGlassHandler({ecode: -50111, direction: "您的沙漏已用完！"});
		// ecode 非 0 整段跳过——endtime/lastTime/库存全不动
		Assert.equals(1700003600, Reflect.field(rm.UpdataW2[0], "endtime"));
		Assert.equals(3600, shim.ClipProps.get(mc2, "lastTime"));
		Assert.equals(0, rm._myhg[0].amount);
	}

	// —— reclaimPay 应答组（:1340-1366）——

	// 成功落三键（:1362-1364——money/qd/level 原值落 needMoney/
	// needQb/needLev；成功路径续调 setNextDate(:1365→:661-682)——
	// 读 host.money/exp 判级并必经 `_theBox.nextMc.GoldBuyBtn` 素材
	// 链（gotoAndStop/buttonMode/鼠标监听挂摘），真空实例须注入
	// 三段具名子件链与 host 样本否则 eval NPE——与 _theBox.doing
	// 同款假件手法）
	public function test_reclaimPay_success_writes_needs() {
		var w = makeWin();
		var rm = w._model;
		// _theBox 假件——nextMc.GoldBuyBtn 具名链供 setNextDate 写面
		var box = new openfl.display.MovieClip();
		var nextMc = new openfl.display.MovieClip();
		nextMc.name = "nextMc";
		var goldBuyBtn = new openfl.display.MovieClip();
		goldBuyBtn.name = "GoldBuyBtn";
		nextMc.addChild(goldBuyBtn);
		box.addChild(nextMc);
		w._theBox = box;
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		// needLev 9 vs grade——exp 60000 → grade 24 >= 9 走 else 支
		md.host = {money: 50000, exp: 60000};
		w.reclaimPay({money: 8000, qd: 69, level: 9});
		md.host = oldHost;
		Assert.equals(8000, rm.needMoney);
		Assert.equals(69, rm.needQb);
		Assert.equals(9, rm.needLev);
	}

	// validateCode 静默早退（:1346-1349——不写三键不开窗）
	public function test_reclaimPay_validateCode_silent() {
		var w = makeWin();
		var rm = w._model;
		rm.needMoney = 111;
		w.reclaimPay({errorType: "validateCode"});
		Assert.equals(111, rm.needMoney);
		Assert.equals(0, env.windowEvents.length);
	}

	// IOError → alertWindow "请求超时，稍后再试"（:1350-1353——文案
	// 逐字）
	public function test_reclaimPay_ioerror_alerts_timeout() {
		var w = makeWin();
		w.reclaimPay({errorType: "IOError"});
		Assert.equals(1, env.windowEvents.length);
		Assert.equals("请求超时，稍后再试", Reflect.field(env.windowEvents[0].arg, "text"));
	}
}
