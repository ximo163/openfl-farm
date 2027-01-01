package shim;

import com.qzone.qfa.events.CommandEvent;
import common.Consts;
import common.Session;
import framework.net.NetHelper;
import framework.net.ServerServices;
import module.FarmApplication;
import shim.InGamePayModel.GbBuyOutcome;
import shim.InGamePayModel.PayWindow;

// —— issue #468：元宝付款出口的接线层（InGamePayModel 的纯逻辑核在此落地）——
//
// 为什么在 shim/：原版的元宝扣款不在游戏里——QzoneJSAPI.getInGamePay 把
// url_params 转给网页 JS 弹付款页（SwfAppLib.pay.showBuy，c1.js:1040 →
// source/core/pay.php + view/qf_default/pay/pay.htm 的 iframe），用户在页上
// 点「确定」才由 pay.php?go_pay=1 生成 mync.php?mod=gb_buy&payitem=… 扣款
// （pay.php:146-149），成功经 window.callbackBuy → setBoughtRes（c1.js:1043-
// 1051）回调进游戏。独立部署没有宿主页面，QQOutlets.available 恒 false
// （no-qzone-jsapi 偏差）把这条路静默关死（issue 现象）。本类是原版没有的
// 游戏内等价出口，属 shim/ 的平台差异胶水；文案/金额/编号/成败裁决的依据
// 与登记项见 InGamePayModel 类头。PORT-NOTE: 偏差候选「元宝付款页改为游戏
// 内确认窗」，由人登记 spec/deviations.json，agent 不写 spec/。
//
// 唯一入口：QzoneJSAPI.getInGamePay 的非宿主分支（本改动唯一动到的翻译
// 类方法）。农场侧五个调用方都经它，一次接通：
// - ShopModel.hx:769（商店：道具/狗/狗粮/鱼食/装饰，__buyType 3 的成功
//   事件由回调派发）
// - FarmApplication.hx:798（红土地）/:863（黑土地，MSG_PLAY_UPGRADE_RED_LAND）
// - FarmLandModel.hx:379（飞机——shopType 14 pay.php 分支表没有，模型按
//   错误提示处理，不静默）
// - RedUpWindow.hx:1010（黄金土地，mod=price_goods 回包 url 字段与
//   url_params 同形，自动一并接通）
// 牧场侧另有同形直连（mc/control/MainCommand.onInGamePreCheckSuccess 直接
// QQOutlets.call(SwfAppLib.pay.showBuy)，不经 getInGamePay）——不在本单
// 接线面，见 PR followup。
//
// 接线裁决（PR 说明逐条可查）：
// - cmd 号 468 自取（issue 号）：原版客户端从不发 mod=gb_buy（扣款由网页
//   完成），CommandDefs 没有它的常量；经原版自己的 ServerServices.
//   registerCmd（ServerServices.as:309-328，本就为运行期挂 cmd 而设）挂进
//   m_cmdMap，翻译类零改动。registerCmd 对重复 id 抛 ArgumentError
//   （ServerServices.hx:312-314），故 registered 位只挂一次。
// - 请求走游戏现有网络层 NetHelper.sendRequest（Utils.buildRequest 默认
//   __method=POST，Utils.hx:33），登录态由 Protocol.encodeForHttp 在 POST
//   上附带（farmKey/farmTime/uIdx，Protocol.hx:95-98）——与商店其余买入
//   同链，mync.php 的 farmKey 校验（mync.php:9）因此过。
// - 不自动重试是默认而非接线：HttpOperationEx.reload 的「超时重发一次」
//   规则全仓默认关闭（m_reload = false，HttpOperationEx.hx:35，无任何置
//   真点）；NetHelper.reSendRequest 的两处调用（Main.hx:279 验证码流、
//   FarmLandModel.hx:876 scrounge ErrFarmTime 流）各自由「触发它的那只
//   请求」的回包驱动、同步展开，STATE 即该请求本身，gb_buy 的回包只路由
//   到本类的 onReply——没有路径会重发 gb_buy。
// - 成功/失败回调都指到 onReply：gb_buy 的成功回包是 code:0，decodeResult
//   判非 1/888 走错误 VO（ServerServices.hx:243-255，m_extra＝整只回包），
//   CmdServiceRequest 按 m_result != "" 分流（CmdServiceRequest.hx:53-56）
//   ——html5 上 JS 宽松相等把 Int 0 对 "" 判等、落到成功回调，eval 上判
//   不等、落到失败回调。onReply 只认载荷形状（InGamePayModel.onNetResult），
//   不依赖落在哪个回调，两个目标同判。
// - 超时/断网/非 JSON 的载荷形状：CmdServiceRequest.onRequestFailed 构造
//   {"errorType": "RequestNetError"}（CmdServiceRequest.hx:167）、
//   Protocol.decodeForHttp 包 {"errorType":"ReponseError",…}——模型都按
//   传输层失败裁决（见 InGamePayModel 类头「网络异常」三形状归一）。
// - 在途位 inFlight＝c1.js:1041 守门的等价物（`if (!urlParam ||
//   SwfAppLib.pay.buyDlg) return;`）：url_params 空/缺静默忽略；等待回复
//   期间新交易静默忽略。sendPayitem 再拒一次在途重入——原版第二只付款页
//   根本开不出来（buyDlg 守门挡在开窗前），这里取消关窗不可观测、开窗期
//   不封（封了取消后就永远买不了），发送口的这道闸是兜底。农场侧窗口的
//   keyEnter 无派发点（只有牧场的 mc/view/main/WindowLayer.hx:418-425 派），
//   确认只来自点击，被新窗遮住的旧窗点不到，双发路径实际不可达。
// - Session.host 空判先于 registerOnce：宿主在启动链装配（Main 登录流），
//   此处仍空即未装配环境（eval 单测直驱 ShopModel 回调的用例，
//   ShopModelTest:1205）——与 QQOutlets 族「宿主不存在不发送」同决策。
//   NetHelper.theApp 为空时 sendRequest 本身也是静默返回（NetHelper.hx:42）。
// - 成功三步的顺序照 issue：先 updateHostAccount(0, 0, fbDelta) 第三参更新
//   元宝显示（回复里的负数原样传、夹回 0 由 Session 自理，先例
//   ShopController.hx:120-121；__buyType 3 的商店流自身两样都不做——
//   ShopController.onBuyToolSuccess 只对 __buyType 1/0 更新账户、对 2 弹
//   成功窗，所以两样都归本出口做）→ 原成功回调以 {ret:"ok"} 调（网页
//   setBoughtRes 的载荷形状，c1.js:1046-1051；商店回调不读它的实参，红/
//   黑/金土地回调各派自己的升级消息）→ 弹「购买成功」（参数写法照
//   ShopController.hx:115-119）。回调链同步展开（MSG_PLAY_UPGRADE_RED_
//   LAND 等），故回复先摘在途位与交易再跑裁决结果，展开时状态已干净、
//   新交易可即刻开始。
class InGamePayRuntime {
	// mod=gb_buy 的命令号（见类头「cmd 号 468 自取」）
	public static final CMD_GB_BUY:Int = 468;

	// registerCmd 已挂账（重复 id 抛 ArgumentError，见类头）
	private static var registered:Bool = false;

	// 在途位：扣款请求已发出、等回复（语义见类头「在途位」节）。回复裁决
	// 时清——超时/失败也清：新交易允许开窗，但旧模型的 _sent 永不重置
	//（超时时服务器侧可能已扣款，见 InGamePayModel 类头裁决）
	private static var inFlight:Bool = false;

	// 在途交易的模型与原成功回调：sendPayitem 发出时绑定（current 恒等于
	// 「回复待裁决的那笔」），onReply 摘取后即清
	private static var current:InGamePayModel;
	private static var currentSuccess:Dynamic;

	/** QzoneJSAPI.getInGamePay 的非宿主分支入口：解析参数、按元宝/参数闸
	 * 开确认窗（Consts.WINDOW_NAME_CONFIRM）或直接弹错误提示窗；扣款不发
	 * 生在这里——确认键（confirmFn → InGamePayModel.confirm）才发。 */
	public static function pay(urlParams:String, onSuccess:Dynamic):Void {
		// c1.js:1041 守门：!urlParam 静默返回；buyDlg 已开（＝在途等回复）静默返回
		if (urlParams == null || urlParams.length == 0) {
			return;
		}
		if (inFlight == true) {
			return;
		}
		// 宿主未装配（类头「Session.host 空判」节）——先于 registerOnce，
		// eval 单测环境到此为止，不碰 ServerServices/Settings
		var host = Session.getInstance().host;
		if (host == null) {
			return;
		}
		registerOnce();
		// 先声明后赋值：闭包要捕获 model 本身（confirmFn 走按键时刻的实例
		// 闸门），Haxe 不允许在变量自己的初始化式里引用该名字
		var model:InGamePayModel = null;
		model = new InGamePayModel(function(payitem:String):Void {
			sendPayitem(model, onSuccess, payitem);
		});
		model.begin(urlParams);
		switch (model.windowFor(host._fb)) {
			case Confirm(title, text):
				// 参数写法参照 FarmApplication.upgradeLand（{"text":…,
				// "title":…, "confirmFn":…}，FarmApplication.hx:311-315）。
				// confirmFn 无参（ConfirmWindow.confirmButtonClick 关窗后裸
				// 调，ConfirmWindow.hx:153-161）；元宝在按键时刻现读——窗口
				// 开着期间余额变动不落空
				openWindowByName(Consts.WINDOW_NAME_CONFIRM, {
					"text": text,
					"title": title,
					"confirmFn": function():Void {
						model.confirm(Session.getInstance().host._fb);
					}
				});
			case ErrorAlert(text):
				openAlert(Consts.ALERT_TYPE_ERROR, text);
		}
	}

	// mod=gb_buy 挂进 ServerServices 的 m_cmdMap（一次性；类头「cmd 号」节）
	private static function registerOnce():Void {
		if (registered == true) {
			return;
		}
		registered = true;
		ServerServices.getInstance().registerCmd(CMD_GB_BUY, "mod=gb_buy");
	}

	/** InGamePayModel.confirm 闸门全过后经构造注入到这里：绑交易、置在途
	 * 位、发出扣款请求。在途重入静默丢弃（类头「在途位」节——发送口兜底）。 */
	private static function sendPayitem(model:InGamePayModel, onSuccess:Dynamic, payitem:String):Void {
		if (inFlight == true) {
			return;
		}
		inFlight = true;
		current = model;
		currentSuccess = onSuccess;
		// 成功/失败回调同体（类头「回调都指到 onReply」节）；theApp 为空
		// 时 NetHelper.sendRequest 自身静默返回、本类无从收到回复，无泄漏
		NetHelper.sendRequest(CMD_GB_BUY, {"payitem": payitem}, onReply, onReply);
	}

	/** mod=gb_buy 的回复（成功回调与失败回调同体）。先摘在途位与交易再跑
	 * 裁决（类头「成功三步」节），裁决结果按 GbBuyOutcome 落地。 */
	private static function onReply(e:CommandEvent):Void {
		var model:InGamePayModel = current;
		var onSuccess:Dynamic = currentSuccess;
		current = null;
		currentSuccess = null;
		inFlight = false;
		if (model == null) {
			return;
		}
		switch (model.onNetResult(NetHelper.getVOData(e))) {
			case Success(fbDelta, alertText):
				// 顺序照 issue（类头「成功三步」节）：元宝显示 → 原成功
				// 回调 → 成功提示窗
				Session.getInstance().updateHostAccount(0, 0, fbDelta);
				if (onSuccess != null) {
					onSuccess(model.boughtResPayload());
				}
				openAlert(Consts.ALERT_TYPE_SUCCESS, alertText);
			case Failure(text):
				openAlert(Consts.ALERT_TYPE_ERROR, text);
		}
	}

	// 提示窗（参数写法照 ShopController.hx:115-119：{"type":…, "text":…}）
	private static function openAlert(type:String, text:String):Void {
		openWindowByName(Consts.WINDOW_NAME_ALERT, {"type": type, "text": text});
	}

	// 窗口经农场应用开（FarmApplication.openWindowByName 自带
	// farmView/winCtrl 空判，FarmApplication.hx:885-893），与
	// onUpgradeLandError 等翻译类的提示窗同一入口
	private static function openWindowByName(name:String, data:Dynamic):Void {
		var app:FarmApplication = app();
		if (app != null) {
			app.openWindowByName(name, data);
		}
	}

	// PORT-NOTE: AS3 `x as T` 失配得 null 的语义 → Std.isOfType 门 + 直取
	//（NetHelper.hx:75-80 先例）。theApp 未装配/非农场应用得 null，窗口
	// 开不出——宿主不可用即无操作，与 QQOutlets 族同决策
	private static function app():FarmApplication {
		if (Std.isOfType(NetHelper.theApp, FarmApplication)) {
			return cast NetHelper.theApp;
		}
		return null;
	}
}
