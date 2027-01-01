package shim;

// —— issue #468：[元宝买不了东西] 元宝付款出口——原版网页付款页的游戏内等价物 ——
//
// 为什么在 shim/：原版的元宝付款不在游戏里。点「用元宝购买」后客户端把
// url_params 经 QzoneJSAPI.getInGamePay 转给网页 JS（SwfAppLib.pay.showBuy，
// legacy/deploy/QFarmFlash/source/core/source/script/js/c1.js:1040），由页面
// 弹出标题「购买道具」的付款页（source/core/pay.php + view/qf_default/pay/
// pay.htm，iframe 加载），用户在页面上点「确定」才由 pay.php?go_pay=1 生成
// mync.php?mod=gb_buy&payitem=… 真正扣元宝（pay.php:146-149）。手机上没有
// 网页：翻译侧 QQOutlets.available 恒为 false（no-qzone-jsapi 偏差），这一
// 步直接返回——点「用元宝购买」静默无果、元宝不减（issue 现象）。付款页是
// 本部署包自己的功能、不经过 QQ，被 no-qzone-jsapi 一起关掉了。
// PORT-NOTE: 「元宝付款页改为游戏内确认窗」——原版经网页付款页完成的元宝
// 扣款，改为游戏内确认窗（Consts.WINDOW_NAME_CONFIRM）+ 经游戏网络层直发
// mod=gb_buy；文案、金额、一次确认一次扣款等行为语义按 pay.php/gb_buy.php
// 对齐（各判定出处见方法与枚举注释）。登记型偏差候选，由人登记
// spec/deviations.json，agent 不写 spec/。
//
// 受影响入口（都经 QzoneJSAPI.getInGamePay；implement 只改 getInGamePay 的
// 出口——QQOutlets.available 仍为 false，其他 QQ 出口不变，issue 原文）：
// - src/module/shop/ShopModel.hx:769（商店道具/狗/狗粮/鱼食/装饰）
// - src/module/FarmApplication.hx:798（红土地）/:863（黑土地）
// - src/module/mainScene/farmLand/FarmLandModel.hx:379（飞机）
//
// 本类只装纯逻辑（受测面，表驱动单测 test/shim/InGamePayModelTest.hx）：
// url_params 解析（cgi_farm_shop_pay.php:84 回显的九字段）、payitem 编号
// （pay.php:74-143 的 app==353 分支表）、确认窗/错误提示窗规格（文案与闸
// 条件）、一次确认只扣一次款的闸、gb_buy 回复的成败裁决（成功/失败形状、
// 扣款数、提示文字）。窗口开闭（ConfirmWindow/AlertWindow 参数写法参照
// FarmApplication.upgradeLand：{"text":…, "title":…, "confirmFn":…}，确认
// 窗文字走 _alertText 两行）、网络层接线（mod=gb_buy 注册进 ServerServices
// m_cmdMap、NetHelper.sendRequest 发出——登录态由 Protocol.encodeForHttp 附
// 带；HttpOperationEx.reload 的重试一次规则不得对本请求启用——重复扣款风
// 险，HttpOperationEx.hx:107-146 默认关闭即所需）、成功后
// Session.updateHostAccount 第三参更新元宝（Session.hx:325，先例
// ShopController.hx:120 原样传回复里的负数）、原成功回调以 setBoughtRes 的
// 载荷派发（boughtResPayload）、界面显示与文案弹出归 implement 的接线层 +
// CI 场景/所有者真机验收，不进单测。
//
// agent 裁决项（PR 说明登记；test/shim/InGamePayModelTest.hx 钉死）：
// - 「系统出错啦，请刷新以后重试！」（pay.php:40 原文案）的适用面按 issue
//   扩到两处：buy_fb==0（issue 点名本句；pay.php:38-45 付款页自己的最终
//   文案其实是「您的元宝不够！」——第二道 if 覆盖了第一道，以 issue 为
//   准）与 pay.php app==353 分支表不支持的 shopType（飞机 shopType=14，
//   pay.php:74-143 无此分支、payitem 拼不出——issue 要求「给出错误提示，
//   不要静默」，复用同一句 generic 文案）。
// - 「网络异常，请重新打开商店核对元宝」（issue 原文）的适用面＝传输层
//   失败的全部形状：回复 null、超时/断网（CmdServiceRequest.onRequestFailed
//   构造 {errorType: Consts.MSG_REQUEST_NET_CLIENT_ERROR}，Consts.hx:26
//   "RequestNetError"）、应答体不是 JSON（Protocol.decodeForHttp 包成
//   {"errorType":"ReponseError","errorContent":…}，Protocol.hx:44）。三者
//   都无法确认服务器侧是否已扣款，所以都指向「重开商店核对」而不是重试。
// - 成败判定序（按 gb_buy.php 全部回显形状反推）：先认传输层失败形状
//   （有 errorType 字段），再认成功标记（tId 或 itemId——狗/装饰的扣款数
//   字段是大写 FB、其余小写 fb，两者都认；狗成功回包带非空 direction
//   「购买成功。」，所以不能拿 direction 非空判失败），失败文字取 msg
//   （code:50 形状）否则 direction（code:0 只有 direction 的形状）。
// - 「元宝不够」（pay.php:44 文案）的判定先于 buy_fb==0（issue 列序）；
//   真实输入上两条件互斥（buy_fb==0 时 yb<0 不可能），先后不影响结果。
// - 一次确认只扣一次款按「一个模型实例一生至多一次扣款请求」实现：等待
//   回复期间不许再点，超时/失败之后同样不许——超时时服务器侧可能已扣款，
//   重发即重复扣款，issue 的补救文案指向「重开商店」而非重试。
// - 成功提示固定「购买成功」（现有成功提示窗用法，ShopController.hx:110-
//   125），不用回复里的 msg（「购买成功。」带句号，是付款页自己的文案）。
//
// 状态机内核（implement 落地）：begin 解析并记住本笔交易参数；confirm 是
// ConfirmWindow 的 confirmFn 体，闸门（元宝不够/buy_fb==0/编号缺位/已发过）
// 任一命中即静默不发，全过才经注入的 sendGbBuy 发出——已发过位是本单的
// 防重复扣款核心，一经置位永不清（见上条裁决）。
class InGamePayModel {
	// 扣款请求出口（构造注入；单测喂记录函数数次数、比对 payitem，
	// 不碰网络）。
	private var _sendGbBuy:String->Void;

	// begin 解析并记住的本笔交易参数（windowFor/confirm 都用它）。
	private var _params:PayParams;

	// 已发过位：本单防重复扣款核心，一经置位永不清（见类头裁决——超时
	// 后服务器侧可能已扣款，重发即重复扣款，补救文案指向「重开商店」）。
	private var _sent:Bool = false;
	/** 扣款请求出口（implement 接网络层：mod=gb_buy、参数 {payitem:…}；
	 * 登录态由网络层自带。单测喂记录函数数次数、不碰网络）。 */
	public function new(sendGbBuy:String->Void):Void {
		this._sendGbBuy = sendGbBuy;
	}

	/** QzoneJSAPI.getInGamePay 入口：解析 url_params（生产方唯一：
	 * cgi_farm_shop_pay.php:84 回显，形如
	 * pay.php?app=353&ai=…&itemId=…&itemNum=…&itemType=…&payType=…&shopType=…&vip=…&buy_fb=…），
	 * 记住本笔交易参数（windowFor/confirm 都用它），返回解析结果。 */
	public function begin(urlParams:String):PayParams {
		this._params = parseUrlParams(urlParams);
		return this._params;
	}

	/** 窗规格（纯判定，不碰显示对象）。可付＝PayWindow.Confirm（标题
	 * 「购买道具」c1.js:1072，文字两行：pay.htm:23「您共需支付 N 元宝」
	 * ＋pay.php:35-36 的 VIP 提示行，N＝buy_fb）；不可付＝ErrorAlert
	 * （走 WINDOW_NAME_ALERT）：元宝不够「您的元宝不够！」（pay.php:44）、
	 * buy_fb==0 与不支持的 shopType「系统出错啦，请刷新以后重试！」
	 * （pay.php:40，适用面见类头裁决）。 */
	public function windowFor(currentYb:Int):PayWindow {
		// 判定序（类头裁决）：元宝不够（pay.php:43 是 $yb < $buy_fb 严格
		// 小于，恰好买得起不拦）→ buy_fb==0（issue 点名 pay.php:40 文案）→
		// 编号缺位（pay.php 分支表不支持的 shopType 复用同一句 generic
		// 文案，不得静默）
		if (currentYb < this._params.buy_fb) {
			return ErrorAlert("您的元宝不够！");
		}
		if (this._params.buy_fb == 0) {
			return ErrorAlert("系统出错啦，请刷新以后重试！");
		}
		if (buildPayitem(this._params) == null) {
			return ErrorAlert("系统出错啦，请刷新以后重试！");
		}
		// pay.htm:23（&nbsp; 按 issue 转写为空格）＋pay.php:35-36 的 VIP 行
		return Confirm("购买道具", "您共需支付 " + this._params.buy_fb + " 元宝\n"
			+ (this._params.vip == 1 ? "您是VIP用户，已享受8折优惠。" : "成为VIP用户，可以享受8折优惠。"));
	}

	/** ConfirmWindow 的 confirmFn 体：闸门（已发过/元宝不够/buy_fb==0/
	 * 编号缺位）全过才发一次扣款请求。点取消不进来、什么都不发生
	 * （issue 原文），无对应方法。 */
	public function confirm(currentYb:Int):Void {
		if (this._sent == true) {
			return;
		}
		if (currentYb < this._params.buy_fb) {
			return;
		}
		if (this._params.buy_fb == 0) {
			return;
		}
		var payitem:Null<String> = buildPayitem(this._params);
		if (payitem == null) {
			return;
		}
		this._sent = true;
		this._sendGbBuy(payitem);
	}

	/** gb_buy 回复裁决。data＝网络层解码后的整只对象（NetHelper.getVOData
	 * →ServiceResultVO.m_extra；code:0/code:50 都走错误回调、载荷就是整只
	 * 回包）；传输层失败按其终态形状喂（null 或带 errorType 的包装对象，
	 * 见类头裁决）。 */
	public function onNetResult(data:Null<Dynamic>):GbBuyOutcome {
		// 判定序（类头裁决，按 gb_buy.php 全部回显形状反推）：先传输层
		// 失败（null / 带 errorType 的包装——超时 RequestNetError、非 JSON
		// ReponseError 都无法确认服务器侧是否已扣款）……
		if (data == null) {
			return Failure(NET_BROKEN_TEXT);
		}
		if (As3.hasProp(data, "errorType")) {
			return Failure(NET_BROKEN_TEXT);
		}
		// ……再成功标记（tId；装饰回包只有 itemId，gb_buy.php:175）——狗的
		// 成功回包带非空 direction（:125），必须先判成功标记再落失败分支
		if (As3.hasProp(data, "tId") || As3.hasProp(data, "itemId")) {
			return Success(fbDeltaOf(data), SUCCESS_ALERT_TEXT);
		}
		// 失败文字：code:50 形状取 msg（gb_buy.php:30/:33/:37/:148/:281/…），
		// 否则 direction（code:0 只有 direction 的形状，:288/:326）
		if (As3.hasProp(data, "msg")) {
			return Failure(Std.string(Reflect.field(data, "msg")));
		}
		if (As3.hasProp(data, "direction")) {
			return Failure(Std.string(Reflect.field(data, "direction")));
		}
		// gb_buy.php 的回显形状走完（裁决枚举之外无生产形状）；兜底同
		// 传输层失败：无法确认扣没扣，指向「重开商店核对」
		return Failure(NET_BROKEN_TEXT);
	}

	/** 原成功回调的入参载荷：{ret:"ok"}（网页侧 window.callbackBuy 的
	 * setBoughtRes({ret: 'ok'})，c1.js:1046-1051）。 */
	public function boughtResPayload():Dynamic {
		var payload:Dynamic = {};
		Reflect.setField(payload, "ret", "ok");
		return payload;
	}

	/** url_params 解析（纯函数）。字段与值照生产方回显（cgi_farm_shop_pay.
	 * php:84）；缺位/空串字段按 0（飞机的 ai 是空串——生产方 elseif 链
	 * 无 itemType==14 分支、$ai 未定义，cgi_farm_shop_pay.php:49-62）。
	 * 前缀「pay.php?」截到 ？ 之后按 & 与 = 拆。 */
	public static function parseUrlParams(urlParams:String):PayParams {
		var query:String = urlParams;
		var mark:Int = urlParams.indexOf("?");
		if (mark >= 0) {
			query = urlParams.substr(mark + 1);
		}
		var bag:Dynamic = {};
		var pairs:Array<String> = query.split("&");
		var _loc2_:Int = 0;
		while (_loc2_ < pairs.length) {
			var pair:String = pairs[_loc2_];
			var eq:Int = pair.indexOf("=");
			if (eq >= 0) {
				Reflect.setField(bag, pair.substring(0, eq), pair.substring(eq + 1));
			}
			_loc2_++;
		}
		return {
			app: As3.intOf(Reflect.field(bag, "app")),
			ai: As3.intOf(Reflect.field(bag, "ai")),
			itemId: As3.intOf(Reflect.field(bag, "itemId")),
			itemNum: As3.intOf(Reflect.field(bag, "itemNum")),
			itemType: As3.intOf(Reflect.field(bag, "itemType")),
			payType: As3.intOf(Reflect.field(bag, "payType")),
			shopType: As3.intOf(Reflect.field(bag, "shopType")),
			vip: As3.intOf(Reflect.field(bag, "vip")),
			buy_fb: As3.intOf(Reflect.field(bag, "buy_fb"))
		};
	}

	/** payitem 编号（纯函数）：pay.php:74-143 app==353 分支表——shopType
	 * 2→20000+itemId、3→30000+itemId、4/7→40000+itemId、10→100000+itemId、
	 * 12→120000+itemId、13→130000+itemId、24→240000+itemId、46→460000+
	 * itemId（pay.php:77/:91/:101/:106/:117/:124/:133/:142 的
	 * ''.$id.'-'.$itemNum.''）；itemId 用 url_params 里的值原样（黑土地的
	 * 后端已加过 1，cgi_farm_shop_pay.php:29-31，不要再加——issue 原文）。
	 * 分支表不支持的 shopType 返回 null（调用方按错误提示处理，不静默）。 */
	public static function buildPayitem(params:PayParams):Null<String> {
		var id:Int;
		switch (params.shopType) {
			case 2: // pay.php:75-77 买装饰品
				id = 20000 + params.itemId;
			case 3: // pay.php:89-91 买化肥
				id = 30000 + params.itemId;
			case 4, 7: // pay.php:99-101 狗食 / :104-106 狗（同为 40000+）
				id = 40000 + params.itemId;
			case 10: // pay.php:115-117 买武器
				id = 100000 + params.itemId;
			case 12: // pay.php:120-124 升级黑土地（itemId 后端已加过 1）
				id = 120000 + params.itemId;
			case 13: // pay.php:129-133 升级红土地
				id = 130000 + params.itemId;
			case 24: // pay.php:94-96 买鱼食
				id = 240000 + params.itemId;
			case 46: // pay.php:138-142 升级黄金土地
				id = 460000 + params.itemId;
			default: // 分支表没有的 shopType（飞机 14）拼不出编号
				return null;
		}
		return id + "-" + params.itemNum;
	}

	/** 成功回包里扣掉的元宝（gb_buy.php:125/:175 的字段名是大写 FB、
	 * :230/:265/:300/:339/:368 是小写 fb，两种都认——issue 原文；值是
	 * 回复里的负数原样，不取反）。 */
	private static function fbDeltaOf(data:Dynamic):Int {
		var fb:Dynamic = Reflect.field(data, "fb");
		if (fb == null) {
			fb = Reflect.field(data, "FB");
		}
		return As3.intOf(fb);
	}

	// 传输层失败的提示（issue 原文；三形状归一见类头裁决）
	private static final NET_BROKEN_TEXT:String = "网络异常，请重新打开商店核对元宝";

	// 成功提示固定文案（类头裁决：现有成功提示窗用法，ShopController.hx:
	// 115-119 的「购买成功」，不用回复里带句号的「购买成功。」）
	private static final SUCCESS_ALERT_TEXT:String = "购买成功";
}

/** url_params 解析结果：cgi_farm_shop_pay.php:84 回显的九个字段，字段名照
 * 生产方（含下划线 buy_fb）。全 Int——url_params 值全是数字（ai 可能是空串
 * →按 0，见 parseUrlParams）；静态目标上不引入 null-Int。 */
typedef PayParams = {
	app:Int,
	ai:Int,
	itemId:Int,
	itemNum:Int,
	itemType:Int,
	payType:Int,
	shopType:Int,
	vip:Int,
	buy_fb:Int
};

/** 窗规格（显示层按规格开窗，本类不碰显示对象）：
 * - Confirm → Consts.WINDOW_NAME_CONFIRM（参数写法参照
 *   FarmApplication.upgradeLand：{"text":…, "title":…, "confirmFn":…}）；
 * - ErrorAlert → Consts.WINDOW_NAME_ALERT（参数写法参照 ShopController.hx:
 *   115-119：{"type":…, "text":…}）。 */
enum PayWindow {
	/** 确认窗：title「购买道具」（c1.js:1072），text 两行——第一行
	 * 「您共需支付 <buy_fb> 元宝」（pay.htm:23，&nbsp; 按 issue 转写为空格），
	 * 第二行 VIP 提示（pay.php:35-36）。 */
	Confirm(title:String, text:String);
	/** 错误提示窗：只带提示文字（元宝不够/系统出错文案，见 windowFor）。 */
	ErrorAlert(text:String);
}

/** gb_buy 回复裁决（显示层按裁决弹窗/更新，本类不碰显示对象与 Session）。 */
enum GbBuyOutcome {
	/** 成功（回包含 tId，装饰带 itemId——gb_buy.php:125/:175/:230/:265/:300/
	 * :339/:368 的成功形状）：fbDelta＝回复里扣掉的元宝数（fb/FB 字段值
	 * 原样的负数，成功后照数调 Session.updateHostAccount 第三参——先例
	 * ShopController.hx:120 原样传负数）；alertText＝成功提示文字（固定
	 * 「购买成功」，见类头裁决）。 */
	Success(fbDelta:Int, alertText:String);
	/** 失败：text＝要提示的文字——code:50 形状取 msg、code:0 只有 direction
	 * 的形状取 direction（gb_buy.php:30/:33/:37/:288/:326 等），传输层失败
	 * 形状取「网络异常，请重新打开商店核对元宝」（issue 原文）。 */
	Failure(text:String);
}
