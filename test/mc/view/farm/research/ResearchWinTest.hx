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
 * 科研应答槽回填、升级询价应答落位。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchWin.as
 * —— setTimeDown :549-564（lastTime<=0 → closeAll+setToCanGet 否则
 *   `--lastTime`；**timeTxt.text 恒在判式外刷新**——lastTime 到 0
 *   后下一拍 text 继续刷负值——递减顺序与负值文本是钉点；
 *   endTimeDate 的 h:mm:ss 负值面经 ResearchModel.endTimeDate 转出）；
 * —— getHourGlassFn :768-815（背包应答分拣：length>0 → amount>0 入
 *   userSeed 集、`tId=="40" && type==4` → animalPackFood、
 *   `type==12 && amount!=0` 入 MyHG 集——**type 12 但 amount 0 不进
 *   MyHG 却进 userSeed**（两判式独立是钉点）；尾段 userSeed/
   userCub 同写 _loc4_、reloadUserSeed/userCubLoading 复位 false）；
 * —— pastureResearchBackFn :684-761（ecode 0：money 取负入账
 *   `-1*Number(@cost)`；isDen 真 → 首个 endtime==0 窝槽回填
 *   {endtime,animalid 字符串化,index,type 原位} 派 UPDATA_DEN、
 *   否则棚槽同款派 UPDATA_SHED——animalid `.toString()` 字符串化
 *   与 index/type 保留槽原位是钉点）；
 * —— useHourGlassHandler :840-916（ecode 0：house1 → UpdataW2[
 *   _speedID].endtime 改写、lastTime = endtime - serverTime 重算、
 *   `setHGNum(hourglassID,-1)` 扣库存——沙漏用尽应答 ecode -50111
 *   出处 cgi_pasture_hourglass.php:13）；
 * —— reclaimPay :1340-1366（errorType validateCode 静默早退；
 *   IOError/httpStatus/timeOut → alertWindow("error","请求超时，
 *   稍后再试")；其他非 session 且 errorContent trim 非空 →
 *   alertWindow errorContent；成功 → needMoney/needQb/needLev
 *   三键落模型位）。
 *
 * 驱动说明：ctor 建窗进显示链 stub 期掷——测试经
 * Type.createEmptyInstance 真空实例 + @:access 注入 _model/
 * researchingAry/_denShed/_speedID/hourglassID 驱动私有面。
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
	// 前：1 不进 closeAll 分支，递减后落 0 是顺序钉点）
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
	public function test_getHourGlassFn_sorts_three_buckets() {
		var w = makeWin();
		var rm = w._model;
		var hgEvents = 0;
		rm.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, function(e) hgEvents++);
		rm._myhg = [];
		var fd = MData.getInstance().farmData;
		var md = MData.getInstance().mainData;
		fd.reloadUserSeed = true;
		var pack:Array<Dynamic> = [
			{tId: "41", amount: 2, type: 12},
			{tId: "42", amount: 0, type: 12},
			{tId: "40", amount: 5, type: 4},
			{tId: "3", amount: 1, type: 1}
		];
		w.getHourGlassFn(pack);
		// MyHG 只留 type 12 且 amount!=0——41 入、42(amount 0) 不入
		var hg = rm._myhg;
		Assert.equals(1, hg.length);
		Assert.equals("41", Reflect.field(hg[0], "tId"));
		// animalPackFood 是 tId "40" 且 type 4 项
		Assert.equals("40", Reflect.field(fd.animalPackFood, "tId"));
		Assert.equals(5, Reflect.field(fd.animalPackFood, "amount"));
		// userSeed 滤 amount>0——42(amount 0) 出局、余三项
		Assert.equals(3, fd.userSeed.length);
		// reloadUserSeed 复位 false（:779）
		Assert.isFalse(fd.reloadUserSeed);
		fd.animalPackFood = null;
		fd.userSeed = [];
	}

	// 空应答不发事件不写库存（:775 length>0 闸——空数组整段跳过）
	public function test_getHourGlassFn_empty_noop() {
		var w = makeWin();
		var rm = w._model;
		rm._myhg = [];
		var hit = 0;
		rm.addEventListener(ResearchEvent.UPDATA_HOUR_GLASS_NUM, function(e) hit++);
		w.getHourGlassFn([]);
		Assert.equals(0, hit);
		Assert.equals(0, rm._myhg.length);
	}

	// —— pastureResearchBackFn 槽回填组（:684-761）——

	// ecode 0 + isDen → 首个 endtime==0 窝槽回填（:702-720——animalid
	// 字符串化 `@id.toString()`、index/type 保留槽原位、派 UPDATA_DEN）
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
		var oldMoney = md.host;
		md.host = {money: 50000};
		w.pastureResearchBackFn({ecode: 0, endtime: 1700007200, aid: 1100});
		md.host = oldMoney;
		var slot = rm.UpdataW2[0];
		Assert.equals(1700007200, Reflect.field(slot, "endtime"));
		Assert.equals("1100", Reflect.field(slot, "animalid"));
		Assert.equals(0, Reflect.field(slot, "index"));
		Assert.equals(0, Reflect.field(slot, "type"));
		// 第二槽不动
		Assert.equals(1700000100, Reflect.field(rm.UpdataW2[1], "endtime"));
		// 回填后 UPDATA_DEN 派发（:720——setter 一次 + 显式一次：实现
		// 侧写槽是数组元素替换不触发 setter，仅显式 dispatch 一次）
		Assert.isTrue(denHit >= 1);
	}

	// —— useHourGlassHandler 扣减组（:840-916）——

	// ecode 0：槽 endtime 改写 + lastTime 重算 + setHGNum(id,-1) 扣
	// 库存（:848-881——house1 → UpdataW2[_speedID]、lastTime =
	// endtime - serverTime）
	public function test_useHourGlassHandler_rewrites_slot_and_decrements() {
		var w = makeWin();
		w._denShed = "house1";
		w._speedID = 0;
		w.hourglassID = 41;
		var rm = w._model;
		rm.UpdataW2 = [{endtime: 1700003600, animalid: "1100", index: 0, type: 0}];
		rm._myhg = [{tId: 41, amount: 2, type: 12}];
		// researchingAry 槽件注入——lastTime 重算观测面
		var mc = new openfl.display.MovieClip();
		shim.ClipProps.set(mc, "lastTime", 3600);
		w.researchingAry = [mc];
		w.useHourGlassHandler({ecode: 0, endtime: 1700000000 + 1800});
		Assert.equals(1700001800, Reflect.field(rm.UpdataW2[0], "endtime"));
		// lastTime = 1700001800 - 1700000000 = 1800
		Assert.equals(1800, shim.ClipProps.get(mc, "lastTime"));
		// 沙漏扣一（:881——tinPro 41 出处 ResearchModel.as:65-75）
		Assert.equals(1, rm._myhg[0].amount);
	}

	// —— reclaimPay 应答组（:1340-1366）——

	// 成功落三键（:1362-1364——money/qd/level 原值落 needMoney/
	// needQb/needLev）
	public function test_reclaimPay_success_writes_needs() {
		var w = makeWin();
		var rm = w._model;
		w.reclaimPay({money: 8000, qd: 69, level: 9});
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
