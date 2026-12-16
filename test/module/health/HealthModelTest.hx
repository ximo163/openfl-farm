package module.health;

import com.qzone.qfa.control.Application;
import com.qzone.qfa.events.CommandEvent;
import common.CommonData;
import common.Session;
import common.Settings;
import common.misc.Utils;
import entities.HealthMode;
import entities.Player;
import events.CommonEvent;
import framework.net.CommandDefs;
import framework.net.NetHelper;
import framework.net.vo.ServiceResultVO;
import openfl.Lib;
import openfl.events.Event;
import support.RecordingApp;
import utest.Assert;

/**
 * HealthModel 纯逻辑（issue #246 write-tests，对 stub 失败——ctor 声明形状
 * 条除外）。出处：legacy/decompiled/quickshoot_v_0/scripts/module/health/
 * HealthModel.as（行号按 FFDec 导出文件）+ legacy/deploy/QFarmFlash 的
 * PHP/配置部署值。
 *
 * 请求侧经 support.RecordingApp 截获 theApp.run 入参（buildRequest 产物
 * {cmdID,__body,__method:"POST",__format:"text"}——Utils.hx:33-45），应答
 * 侧直接喂构造好的 CommandEvent（voEvent 同构，CardsGameModelTest 先例）。
 *
 * 时间钉法：checkTimeCanPick/updateHealthMode 走本地时区（new Date(
 * serverTime*1000) 的 hours/minutes 是本地分量），测试把「今天本地 H:M」
 * 反推 epoch 再 pinServerTime（CardsGameControllerTest 直写私有静态位
 * 先例），时区无关。关键部署事实：healthModeTime 的 "HH|mm" 小时位带
 * 前导零（user_init.php:34 默认 '08|00'）——updateHealthMode :134 的
 * `hours == _loc2_[0]` 是 Int 与 String 的 AS3 松等数值强转（8 == "08"
 * 为 true），Haxe 翻译必须用数值化比较等价，严格字符串等（"8" != "08"）
 * 会让 canCancel 翻转链整段坏死；本文件 leading-zero 行专钉这一点。
 *
 * unverified（不在单测，见收尾 JSON）：hmv2level 键缺失时 AS3 是
 * parseInt("")=NaN 写 int 槽强转 0、Haxe Std.parseInt("") 是 null 的
 * eval 边界（正常部署恒有该键，nc.htm:19 值 "0"）；END_TIME 分支的
 * Number 精度（healthModeEndTime 是 Number 槽而 entity._endTime 已
 * int 化）。
 */
@:access(module.health.HealthModel)
@:access(common.CommonData)
class HealthModelTest {
	public function new() {}

	var savedTheApp:Application;
	var savedHost:Player;
	var savedUser:Player;
	var savedServerTime:Float;
	var savedClientTime:Float;
	var savedValid:Bool;
	var savedFarmValid:Bool;
	var savedTimeOut:Bool;

	public function setup() {
		savedTheApp = NetHelper.theApp;
		NetHelper.theApp = null;
		var s = Session.getInstance();
		savedHost = s.host;
		savedUser = s.currentUser;
		savedValid = s.healthModeValid;
		savedFarmValid = s.currentFarmHealthModeValid;
		savedTimeOut = s.healthModeTimeOut;
		savedServerTime = CommonData._serverTime;
		savedClientTime = CommonData._clientTime;
		Settings.getInstance().loadLocalSettings(null);
	}

	public function teardown() {
		NetHelper.theApp = savedTheApp;
		var s = Session.getInstance();
		s.host = savedHost;
		s.currentUser = savedUser;
		s.healthModeValid = savedValid;
		s.currentFarmHealthModeValid = savedFarmValid;
		s.healthModeTimeOut = savedTimeOut;
		CommonData._serverTime = savedServerTime;
		CommonData._clientTime = savedClientTime;
		Settings.getInstance().loadLocalSettings(null);
	}

	// 应答事件同构（CardsGameModelTest voEvent 先例）：body 装 buildRequest
	// 产物、result 装 ServiceResultVO（m_extra 载荷）——onOpened/onClosed 读
	// param1.result、m_extra["code"]/["date"]，onError 读 body["cmdID"]
	static function voEvent(cmd:Int, reqParams:Dynamic, payload:Dynamic):CommandEvent {
		var vo = new ServiceResultVO();
		vo.m_extra = payload;
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		ev.body = Utils.buildRequest(cmd, reqParams);
		ev.result = vo;
		return ev;
	}

	// 读数即 epochSeconds：_clientTime 钉当前刻后 getTimer 增量 ≈ 0
	// （CardsGameControllerTest 先例）
	function pinServerTime(epochSeconds:Float):Void {
		CommonData._serverTime = epochSeconds;
		CommonData._clientTime = Math.floor(Lib.getTimer() / 1000);
	}

	// 「本地 2012-06-15 H:M」的 epoch 秒——serverTime 的 hours/minutes 走本地
	// 时区（:132/:161 new Date(serverTime*1000)），直接用本地分量构造保证
	// 时区无关；日期取年中远离任何 DST 切换点，不读真实时间
	static function localEpoch(hour:Int, minute:Int):Float {
		return new Date(2012, 5, 15, hour, minute, 0).getTime() / 1000;
	}

	// me 分叉布景：sameId 与否决定 Session.me（Session.hx:58-68
	// currentUser._uId == host._uId）
	function sessionMe(isMe:Bool):Void {
		var s = Session.getInstance();
		var host = new Player({});
		host._uId = 1001;
		var user = new Player({});
		user._uId = isMe ? 1001 : 2002;
		s.host = host;
		s.currentUser = user;
	}

	// HealthMode 实体替身（entities.HealthMode 字段 public 直钉——字段语义
	// 见 entities/HealthMode.hx:11-21，main3_v_221 HealthMode.as:9-23）
	function hmvo(set:Int, canClose:Int, valid:Int, time:String, date:String, endTime:Int):HealthMode {
		var vo = new HealthMode(null);
		vo._set = set;
		vo._canClose = canClose;
		vo._valid = valid;
		vo._time = time;
		vo._date = date;
		vo._endTime = endTime;
		return vo;
	}

	// :43-57 ctor：Settings.hmv2level 的 parseInt 装载（:47-51）——部署真值
	// nc.htm:19 hmv2level = "0"。表驱动：键值 → needLevel（:99-102 getter）。
	// parseInt 语义：数字前缀解析、"12x" 截前缀
	public function test_ctor_needLevel_parseInt_table() {
		var cases:Array<{v:String, lvl:Int, why:String}> = [
			{v: "0", lvl: 0, why: "部署真值 nc.htm:19"},
			{v: "7", lvl: 7, why: "普通数字"},
			{v: "12x", lvl: 12, why: "parseInt 数字前缀（AS3 parseInt 与 Std.parseInt 同语义）"}
		];
		for (c in cases) {
			Settings.getInstance().loadLocalSettings({hmv2level: c.v});
			var model = new HealthModel();
			Assert.equals(c.lvl, model.needLevel, c.why);
		}
	}

	// :43-57 ctor 声明形状：字段初值（本条对 stub 即绿——ctor 是声明形状）
	public function test_ctor_field_defaults() {
		var model = new HealthModel();
		Assert.equals("", model.m_toBeSet); // :52
		Assert.equals(0.0, model.healthModeEndTime); // :53
		Assert.isFalse(model.canCancelHealthMode); // :54
		Assert.isFalse(model.healthModeOpened); // :55
		Assert.equals("OpenCloseResult", HealthModel.EVENT_RESULT); // :19
		Assert.equals("HealthModeTimeout", HealthModel.EVENT_HEALTH_MODE_TIMEOUT); // :21
	}

	// :59-67 openHealthMode：cmd 110（CommandDefs.hx:83 CMD_OPEN_HEALTH）、
	// 参数 {time: param1 + "|" + param2}（:65-66——m_toBeSet 同式预存）；
	// 空参数早退不发请求（:61-63）
	public function test_openHealthMode_request_shape_and_empty_guard() {
		var model = new HealthModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.openHealthMode("", "22"); // :61 空挡板
		model.openHealthMode("08", "");
		Assert.equals(0, app.requests.length);
		model.openHealthMode("08", "30");
		Assert.equals(1, app.requests.length);
		Assert.equals(CommandDefs.CMD_OPEN_HEALTH, Reflect.field(app.requests[0], "cmdID"));
		var body:Dynamic = Reflect.field(app.requests[0], "__body");
		Assert.equals("08|30", Reflect.field(body, "time")); // :66
		Assert.equals(1, Reflect.fields(body).length);
		Assert.equals("08|30", model.m_toBeSet); // :65 预存，onOpened 成功回填 healthModeTime
	}

	// :206-209 closeHealthMode：同 cmd 110、参数 {close:1}（开关同 mod——
	// spec/modules/quickshoot-ui.json note 7，item_healthmode 双态同入口）
	public function test_closeHealthMode_sends_close_flag() {
		var model = new HealthModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.closeHealthMode();
		Assert.equals(1, app.requests.length);
		Assert.equals(CommandDefs.CMD_OPEN_HEALTH, Reflect.field(app.requests[0], "cmdID"));
		var body:Dynamic = Reflect.field(app.requests[0], "__body");
		Assert.equals(1, Reflect.field(body, "close"));
		Assert.equals(1, Reflect.fields(body).length);
	}

	// :69-97 onOpened 成功链：date "yyyy-mm-dd|yyyy-mm-dd" 拆管（:84/:86）
	// → 中文区间串 substr(0,4)/(5,2)/(8,2) 重组（:85/:87），canCancel/
	// opened 双抬（:88-89）、healthModeTime = 预存的 m_toBeSet（:90）、
	// EVENT_RESULT {mode:1,success:true}（:91-94）、m_toBeSet 清空（:95）。
	// date 形状照 spec/protocol.json item_healthmode（open = 明天|+8天）
	public function test_onOpened_success_builds_chinese_period_and_dispatches() {
		var model = new HealthModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.openHealthMode("08", "30"); // 预存 m_toBeSet（真实链的必经前置）
		var count = 0;
		var data:Dynamic = null;
		model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) {
			count++;
			data = e.data;
		});
		// item_healthmode 回包形状：{code: int 恒 1, date: "Y-m-d|Y-m-d"}
		model.onOpened(voEvent(CommandDefs.CMD_OPEN_HEALTH, null, {code: 1, date: "2012-03-15|2012-03-22"}));
		Assert.equals("2012年03月15日-2012年03月22日", model.healthModePeriod); // :85-87
		Assert.isTrue(model.canCancelHealthMode); // :88
		Assert.isTrue(model.healthModeOpened); // :89
		Assert.equals("08|30", model.healthModeTime); // :90 回填预存
		Assert.equals(1, count);
		Assert.equals(1, Reflect.field(data, "mode"));
		Assert.isTrue(Reflect.field(data, "success"));
		Assert.equals("", model.m_toBeSet); // :95 清空
	}

	// :82 code 门：code≠1 整段不进——字段不动、不派发、m_toBeSet 保留
	public function test_onOpened_nonone_code_is_noop() {
		var model = new HealthModel();
		var app = new RecordingApp();
		NetHelper.theApp = app;
		model.openHealthMode("08", "30");
		var count = 0;
		model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) count++);
		model.onOpened(voEvent(CommandDefs.CMD_OPEN_HEALTH, null, {code: 0, date: "2012-03-15|2012-03-22"}));
		Assert.equals(0, count);
		Assert.isFalse(model.healthModeOpened);
		Assert.isFalse(model.canCancelHealthMode);
		Assert.equals("08|30", model.m_toBeSet); // 未清空
		Assert.equals(null, model.healthModePeriod);
	}

	// :72-79 空挡板：null 事件/缺 result/result 非 ServiceResultVO 早退不抛
	public function test_onOpened_null_guards_noop() {
		var model = new HealthModel();
		model.onOpened(null); // :72
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		model.onOpened(ev); // result null → :72
		var ev2 = new CommandEvent(CommandEvent.COMPLETE);
		ev2.result = {};
		model.onOpened(ev2); // as ServiceResultVO 失败 → :77-79
		Assert.isFalse(model.healthModeOpened);
	}

	// :184-204 onClosed 成功链：canCancel/opened 双落（:197-198）、
	// EVENT_RESULT {mode:0,success:true}（:199-202）；code≠1 不动（:195）
	public function test_onClosed_success_clears_flags_and_dispatches_mode0() {
		var model = new HealthModel();
		model.canCancelHealthMode = true;
		model.healthModeOpened = true;
		var count = 0;
		var data:Dynamic = null;
		model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) {
			count++;
			data = e.data;
		});
		model.onClosed(voEvent(CommandDefs.CMD_OPEN_HEALTH, null, {code: 1}));
		Assert.isFalse(model.canCancelHealthMode);
		Assert.isFalse(model.healthModeOpened);
		Assert.equals(1, count);
		Assert.equals(0, Reflect.field(data, "mode"));
		Assert.isTrue(Reflect.field(data, "success"));
		// code≠1：不动不派
		model.canCancelHealthMode = true;
		model.healthModeOpened = true;
		var count2 = 0;
		model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) count2++);
		model.onClosed(voEvent(CommandDefs.CMD_OPEN_HEALTH, null, {code: 0}));
		Assert.equals(0, count2);
		Assert.isTrue(model.healthModeOpened);
	}

	// :211-232 onError：cmdID==CMD_OPEN_HEALTH(110) → {mode:1,success:false}
	// + m_toBeSet 清空（:219-223）；否则 {mode:0,success:false}（:225-230）。
	// 原版缺陷钉：开与关同走 cmd 110，关闭失败的应答也进 mode:1 分支——
	// else 仅非 110 的命令可达
	public function test_onError_cmdid_table() {
		var cases:Array<{cmd:Int, mode:Int, why:String}> = [
			{cmd: 110, mode: 1, why: "cmdID==CMD_OPEN_HEALTH（含关闭失败——同 cmd 不分的原版缺陷）"},
			{cmd: 999, mode: 0, why: "非 110 走 else"}
		];
		for (c in cases) {
			var model = new HealthModel();
			model.m_toBeSet = "08|30";
			var count = 0;
			var data:Dynamic = null;
			model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) {
				count++;
				data = e.data;
			});
			model.onError(voEvent(c.cmd, null, null));
			Assert.equals(1, count, c.why);
			Assert.equals(c.mode, Reflect.field(data, "mode"), c.why);
			Assert.isFalse(Reflect.field(data, "success"), c.why);
			if (c.cmd == 110) {
				Assert.equals("", model.m_toBeSet, "m_toBeSet 清空只在 110 分支（:223）");
			} else {
				Assert.equals("08|30", model.m_toBeSet);
			}
		}
	}

	// :213-215 onError 空挡板：null 事件/缺 body 早退不抛不派
	public function test_onError_null_guards_noop() {
		var model = new HealthModel();
		var count = 0;
		model.addEventListener(HealthModel.EVENT_RESULT, function(e:CommonEvent) count++);
		model.onError(null);
		var ev = new CommandEvent(CommandEvent.COMPLETE);
		model.onError(ev);
		Assert.equals(0, count);
	}

	// :234-274 set healthMode me==true 行：date 中文区间串（:249-252）、
	// session.healthModeValid=_valid==1（:256）、opened=_set==1||_valid==1
	// （:259）、endTime 装载（:260）、canCancel=_set==1&&_canClose==1（:261-268）、
	// healthModeTimeOut 复位 false（:273）。表驱动四行覆盖 _set/_canClose/_valid
	// 组合
	public function test_set_healthMode_me_true_state_table() {
		var cases:Array<{set:Int, canClose:Int, valid:Int, opened:Bool, cancel:Bool, validOut:Bool, why:String}> = [
			{set: 1, canClose: 1, valid: 0, opened: true, cancel: true, validOut: false, why: "已设未生效：可撤"},
			{set: 1, canClose: 0, valid: 0, opened: true, cancel: false, validOut: false, why: "已设过点不可撤"},
			{set: 0, canClose: 0, valid: 1, opened: true, cancel: false, validOut: true, why: "生效中：opened 靠 valid 抬"},
			{set: 0, canClose: 0, valid: 0, opened: false, cancel: false, validOut: false, why: "无健康模式"}
		];
		for (c in cases) {
			sessionMe(true);
			var s = Session.getInstance();
			s.healthModeTimeOut = true; // 钉真验复位（:273）
			var model = new HealthModel();
			model.healthMode = hmvo(c.set, c.canClose, c.valid, "08|30", "2012-03-15|2012-03-22", 1332000000);
			Assert.equals(c.validOut, s.healthModeValid, c.why + "（:256）");
			Assert.equals("08|30", model.healthModeTime, c.why + "（:257）");
			Assert.equals("2012年03月15日-2012年03月22日", model.healthModePeriod, c.why + "（:258）");
			Assert.equals(c.opened, model.healthModeOpened, c.why + "（:259）");
			Assert.equals(1332000000.0, model.healthModeEndTime, c.why + "（:260）");
			Assert.equals(c.cancel, model.canCancelHealthMode, c.why + "（:261-268）");
			// me 无关的四行恒写（:270-273）
			Assert.equals("08|30", model.currentFarmhealthModeTime, c.why);
			Assert.equals("2012年03月15日-2012年03月22日", model.currentFarmHealthModePeriod, c.why);
			Assert.equals(c.validOut, s.currentFarmHealthModeValid, c.why);
			Assert.isFalse(s.healthModeTimeOut, c.why + "（:273 复位）");
		}
	}

	// :254 me==false：me 段整段跳过——healthModeTime/healthModePeriod/
	// opened/endTime/canCancel 全不动，恒写四行照落
	public function test_set_healthMode_me_false_skips_own_state() {
		sessionMe(false);
		var s = Session.getInstance();
		s.healthModeValid = true; // 前值保留证明不写
		var model = new HealthModel();
		model.healthMode = hmvo(1, 1, 1, "08|30", "2012-03-15|2012-03-22", 1332000000);
		Assert.equals(null, model.healthModeTime); // :256-268 整段跳过
		Assert.equals(null, model.healthModePeriod);
		Assert.isFalse(model.healthModeOpened);
		Assert.isFalse(model.canCancelHealthMode);
		Assert.isTrue(s.healthModeValid); // 未被覆写
		Assert.equals("08|30", model.currentFarmhealthModeTime); // :270 恒写
		Assert.equals("2012年03月15日-2012年03月22日", model.currentFarmHealthModePeriod);
		Assert.isTrue(s.currentFarmHealthModeValid); // :272
		Assert.isFalse(s.healthModeTimeOut); // :273
	}

	// :241 date==""：不进拆分段、period 空串（:240 初值）——关闭健康模式的
	// 回包形状（item_healthmode close = "1970-01-01|1970-01-07" 是服务端
	// 主动值；客户端空串形态 spec/protocol.json 无禁，是 setter 的判空分支）
	public function test_set_healthMode_empty_date_gives_empty_period() {
		sessionMe(true);
		var model = new HealthModel();
		model.healthMode = hmvo(0, 0, 0, "08|00", "", 0);
		Assert.equals("", model.healthModePeriod);
		Assert.equals("", model.currentFarmHealthModePeriod);
		Assert.equals("08|00", model.healthModeTime); // time 装载不受 date 空影响（:257 在 date 段外）
	}

	// :243-247 畸形 date：split 长度 < 2 整体早退——连恒写四行都不执行，
	// 全部前值保留
	public function test_set_healthMode_malformed_date_early_return() {
		sessionMe(true);
		var s = Session.getInstance();
		s.currentFarmHealthModeValid = true;
		var model = new HealthModel();
		model.healthModeTime = "07|00";
		model.healthMode = hmvo(1, 1, 1, "08|30", "2012-03-15", 1332000000); // 无竖线
		Assert.equals("07|00", model.healthModeTime); // 保留前值
		Assert.equals(null, model.currentFarmhealthModeTime); // :270 也没到
		Assert.isTrue(s.currentFarmHealthModeValid); // 未覆写
	}

	// :141-182 checkTimeCanPick 窗口表：startHour 起 8 小时（
	// Consts.HEALTH_MODE_TOTAL_HOURS=8，Consts.as:528——src/common/Consts.hx
	// 尚未收编该常量，本表按部署语义 8 写死，implement 收编后同源）内整点
	// 封禁（:166-172 h%24==currentHour），结束小时只在分钟未到 startMinute
	// 时仍封（:174-179）；startHour 本身永远在窗内（循环不判分钟）。
	// time "08|30" → 窗 [08:00, 次日同分 16:30)，封 8..15 整时 + 16 时前 30 分
	public function test_checkTimeCanPick_daytime_window_table() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = false;
		var model = new HealthModel();
		model.healthModeTime = "08|30";
		var cases:Array<{h:Int, m:Int, pick:Bool, why:String}> = [
			{h: 8, m: 0, pick: false, why: "起始整点入窗（循环不判分钟）"},
			{h: 8, m: 29, pick: false, why: "起始小时内任何分钟都封"},
			{h: 12, m: 30, pick: false, why: "窗内整点"},
			{h: 15, m: 59, pick: false, why: "末整点 15（8+8=16 不含）"},
			{h: 16, m: 29, pick: false, why: "结束小时分钟未到 30 仍封（:176）"},
			{h: 16, m: 30, pick: true, why: "结束小时分钟到位即出窗"},
			{h: 16, m: 31, pick: true, why: "出窗"},
			{h: 7, m: 59, pick: true, why: "起始前出窗（7 不在 8..15、也不等于结束小时 16）"}
		];
		for (c in cases) {
			pinServerTime(localEpoch(c.h, c.m));
			Assert.equals(c.pick, model.checkTimeCanPick(), '${c.h}:${c.m} ' + c.why);
		}
	}

	// 跨零点窗口：time "23|45" → 封 23,0..6（h%24 归一），结束小时 7 在
	// 分钟 < 45 时仍封（:159 setHours(23+8) 归一 getHours()=7）
	public function test_checkTimeCanPick_midnight_wrap_window_table() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = false;
		var model = new HealthModel();
		model.healthModeTime = "23|45";
		var cases:Array<{h:Int, m:Int, pick:Bool, why:String}> = [
			{h: 23, m: 0, pick: false, why: "起始小时（23%24==23）"},
			{h: 0, m: 30, pick: false, why: "跨零点 h=24%24==0 入窗"},
			{h: 6, m: 59, pick: false, why: "末整点 6（30%24==6）"},
			{h: 7, m: 44, pick: false, why: "结束小时 7 分钟未到 45 仍封"},
			{h: 7, m: 45, pick: true, why: "分钟到位出窗"},
			{h: 22, m: 59, pick: true, why: "起始前出窗"}
		];
		for (c in cases) {
			pinServerTime(localEpoch(c.h, c.m));
			Assert.equals(c.pick, model.checkTimeCanPick(), '${c.h}:${c.m} ' + c.why);
		}
	}

	// :144-151 取值优先级：session.healthModeValid 在前（healthModeTime）、
	// 否则 currentFarmHealthModeValid（currentFarmhealthModeTime）——me 农场
	// 与好友农场各自生效；两槽皆 invalid/空串 → null 数组 → true（:152-154）
	public function test_checkTimeCanPick_source_priority_and_null_array() {
		sessionMe(true);
		var s = Session.getInstance();
		var model = new HealthModel();
		model.healthModeTime = "08|00";
		model.currentFarmhealthModeTime = "23|00";
		// 双 valid：session 源优先——钉 23:30（在 "23|00" 窗内、"08|00" 窗外）
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = true;
		pinServerTime(localEpoch(23, 30));
		Assert.isTrue(model.checkTimeCanPick(), "session 源优先：23:30 不在 8 点窗");
		// 仅 farm valid：farm 源——23:30 在 23 点窗内
		s.healthModeValid = false;
		Assert.isFalse(model.checkTimeCanPick(), "farm 源生效：23:30 在 23 点窗");
		// valid 但 time 空串：继续下探 farm 源/或 null——两空 → true
		s.healthModeValid = true;
		model.healthModeTime = "";
		s.currentFarmHealthModeValid = false;
		Assert.isTrue(model.checkTimeCanPick(), "空串不取值 → null 数组 → true（:152-154）");
		// 双 invalid → true
		s.healthModeValid = false;
		s.currentFarmHealthModeValid = false;
		Assert.isTrue(model.checkTimeCanPick());
	}

	// :104-139 updateHealthMode 超时链（me 行）：checkTimeCanPick()==true
	// （出窗）且 healthModeValid 仍 true → opened 落 false/canCancel 抬 true
	// 仅当 serverTime >= endTime（:114-118），healthModeValid 落 false、
	// healthModeTimeOut 抬 true（:119-120）、派 EVENT_HEALTH_MODE_TIMEOUT
	// （:127——无载荷的 Event 非 CommonEvent）。钉 endTime 已过：整链走全
	public function test_updateHealthMode_timeout_me_full_chain() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = false;
		s.healthModeTimeOut = false;
		var model = new HealthModel();
		model.healthModeTime = "08|00";
		model.healthModeOpened = true;
		model.canCancelHealthMode = false;
		// 出窗时刻 20:00（不在 8..15 窗）；endTime 1 小时前
		pinServerTime(localEpoch(20, 0));
		model.healthModeEndTime = CommonData.serverTime - 3600;
		var count = 0;
		model.addEventListener(HealthModel.EVENT_HEALTH_MODE_TIMEOUT, function(e:Event) count++);
		model.updateHealthMode();
		Assert.isFalse(model.healthModeOpened); // :116
		Assert.isTrue(model.canCancelHealthMode); // :117（超时抬起——原版悖论语义照译）
		Assert.isFalse(s.healthModeValid); // :119
		Assert.isTrue(s.healthModeTimeOut); // :120
		Assert.equals(1, count); // :127
	}

	// :114 endTime 未到：valid/timeOut 复位与派发照走，opened/canCancel 不动
	// （:115 的门在赋值对内不在复位对外——注意 :119-120 无 endTime 条件）
	public function test_updateHealthMode_timeout_before_endtime_keeps_open_state() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = false;
		s.healthModeTimeOut = false;
		var model = new HealthModel();
		model.healthModeTime = "08|00";
		model.healthModeOpened = true;
		model.canCancelHealthMode = false;
		pinServerTime(localEpoch(20, 0));
		model.healthModeEndTime = CommonData.serverTime + 3600; // 1 小时后
		var count = 0;
		model.addEventListener(HealthModel.EVENT_HEALTH_MODE_TIMEOUT, function(e:Event) count++);
		model.updateHealthMode();
		Assert.isTrue(model.healthModeOpened); // :115 门挡住
		Assert.isFalse(model.canCancelHealthMode);
		Assert.isFalse(s.healthModeValid); // :119 无 endTime 条件
		Assert.isTrue(s.healthModeTimeOut);
		Assert.equals(1, count);
	}

	// :122-126 好友农场行：currentFarmHealthModeValid 落 false、timeOut 抬，
	// 自身 opened/canCancel 不动（me 段 :112-121 不进——判别布景：opened
	// true + endTime 0 恒过 :114 门，me 行若进会落 opened=false，好友行
	// 保持 true）。canCancel 预置 false 躲开翻转段的二次干扰（翻转链的
	// 主表在 test_updateHealthMode_cancel_flip_table）
	public function test_updateHealthMode_timeout_friend_branch() {
		sessionMe(false);
		var s = Session.getInstance();
		s.healthModeValid = false;
		s.currentFarmHealthModeValid = true;
		s.healthModeTimeOut = false;
		var model = new HealthModel();
		model.currentFarmhealthModeTime = "08|00";
		model.healthModeTime = "08|00"; // 供翻转段 :133 读（空串门控在 :130）
		model.healthModeOpened = true;
		model.canCancelHealthMode = false;
		pinServerTime(localEpoch(20, 0));
		var count = 0;
		model.addEventListener(HealthModel.EVENT_HEALTH_MODE_TIMEOUT, function(e:Event) count++);
		model.updateHealthMode();
		Assert.isFalse(s.currentFarmHealthModeValid); // :124
		Assert.isTrue(s.healthModeTimeOut); // :125
		Assert.equals(1, count);
		Assert.isTrue(model.healthModeOpened); // me 段不进 → 不动（me 行布景下同值会落 false）
	}

	// :108/:110 双门：checkTimeCanPick()==false（窗内）或两 valid 皆 false
	// 时无复位无派发
	public function test_updateHealthMode_timeout_gates() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = true;
		s.currentFarmHealthModeValid = false;
		var model = new HealthModel();
		model.healthModeTime = "08|00";
		pinServerTime(localEpoch(10, 0)); // 窗内 → checkTimeCanPick false
		var count = 0;
		model.addEventListener(HealthModel.EVENT_HEALTH_MODE_TIMEOUT, function(e:Event) count++);
		model.updateHealthMode();
		Assert.equals(0, count);
		Assert.isTrue(s.healthModeValid);
		// valid 皆 false：即使出窗也无事
		s.healthModeValid = false;
		pinServerTime(localEpoch(20, 0));
		model.updateHealthMode();
		Assert.equals(0, count);
		Assert.isFalse(s.healthModeTimeOut);
	}

	// :130-137 canCancel 翻转链：opened&&canCancel&&time!="" 三门全开时，
	// (hours==time[0] && minutes>=time[1]) || hours>time[0] → canCancel 落
	// false。AS3 松等数值强转灯：部署 time 小时位带前导零（user_init.php:34
	// '08|00'），8 == "08" 在 AS3 为 true——haxe 必须数值化比较等价
	public function test_updateHealthMode_cancel_flip_table() {
		var cases:Array<{time:String, h:Int, m:Int, cancel:Bool, why:String}> = [
			{time: "08|30", h: 7, m: 59, cancel: true, why: "起始前不翻"},
			{time: "08|30", h: 8, m: 29, cancel: true, why: "同时分钟未到不翻"},
			{time: "08|30", h: 8, m: 30, cancel: false, why: "同时分钟到位翻转"},
			{time: "08|30", h: 9, m: 0, cancel: false, why: "过点小时翻转（hours>time[0]）"},
			{time: "08|00", h: 8, m: 0, cancel: false, why: "前导零松等行：8==\"08\" 数值化等价（user_init.php:34 '08|00' 部署形态——判别力在 08|30 的 8:29 行，字符串比较实现会把 \"8\">\"08\" 误判翻转，该行保持 true）"},
			{time: "23|45", h: 23, m: 45, cancel: false, why: "晚班窗同时到位翻转"}
		];
		for (c in cases) {
			sessionMe(true);
			var s = Session.getInstance();
			s.healthModeValid = false; // 关掉超时链干扰（出窗 valid false 不触发）
			s.currentFarmHealthModeValid = false;
			var model = new HealthModel();
			model.healthModeOpened = true;
			model.canCancelHealthMode = true;
			model.healthModeTime = c.time;
			pinServerTime(localEpoch(c.h, c.m));
			model.updateHealthMode();
			Assert.equals(c.cancel, model.canCancelHealthMode, c.why);
		}
	}

	// :130 三门缺一不翻：opened false / canCancel false / time 空串——
	// canCancel 保持原值
	public function test_updateHealthMode_cancel_flip_gates() {
		sessionMe(true);
		var s = Session.getInstance();
		s.healthModeValid = false;
		s.currentFarmHealthModeValid = false;
		pinServerTime(localEpoch(9, 0)); // 已过 08|30 的时刻
		// opened false：不翻
		var m1 = new HealthModel();
		m1.healthModeOpened = false;
		m1.canCancelHealthMode = true;
		m1.healthModeTime = "08|30";
		m1.updateHealthMode();
		Assert.isTrue(m1.canCancelHealthMode);
		// time 空串：不翻
		var m2 = new HealthModel();
		m2.healthModeOpened = true;
		m2.canCancelHealthMode = true;
		m2.healthModeTime = "";
		m2.updateHealthMode();
		Assert.isTrue(m2.canCancelHealthMode);
		// canCancel 已 false：保持 false（段不进但值不变，观测等价——钉不抛）
		var m3 = new HealthModel();
		m3.healthModeOpened = true;
		m3.canCancelHealthMode = false;
		m3.healthModeTime = "08|30";
		m3.updateHealthMode();
		Assert.isFalse(m3.canCancelHealthMode);
	}
}
