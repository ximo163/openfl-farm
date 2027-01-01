package shim;

import shim.InGamePayModel.GbBuyOutcome;
import shim.InGamePayModel.PayWindow;
import utest.Assert;

/**
 * shim.InGamePayModel（issue #468：[元宝买不了东西] 元宝付款页改为游戏内
 * 确认窗）的纯逻辑契约。write-tests 阶段，对 src/shim/InGamePayModel.hx 的
 * throw stub 失败（构造也抛，全部用例红；解析表两条走静态方法，同样抛）。
 *
 * 被测是谁：issue #468 要的元宝付款出口的纯逻辑核。原版元宝付款不在游戏
 * 里——QzoneJSAPI.getInGamePay 把 url_params 转给网页 JS，SwfAppLib.pay.
 * showBuy（legacy/deploy/QFarmFlash/source/core/source/script/js/c1.js:1040）
 * 弹标题「购买道具」的付款页 iframe（source/core/pay.php + view/qf_default/
 * pay/pay.htm），用户在页上点「确定」才由 pay.php?go_pay=1 生成
 * mync.php?mod=gb_buy&payitem=… 扣元宝；手机上没有网页、QQOutlets.available
 * 恒 false 把它一起关掉（no-qzone-jsapi 偏差的本意是不做 QQ 平台交互，付款
 * 页是本部署包自己的功能、不经过 QQ）。游戏内出口原版没有，行为需求以
 * issue #468 为准、出处标 // issue #468；金额/编号/回复形状/文案是原版
 * 行为，出处标 legacy（pay.php / gb_buy.php / cgi_farm_shop_pay.php /
 * 配置缓存）。InGamePayModel 类头的 agent 裁决（buy_fb==0 与不支持
 * shopType 的提示文案、传输层失败三形状归一、成败判定序、一个实例一次
 * 扣款）在每个用例旁点名钉死。
 *
 * 不进单测的面（implement 接线 + CI 场景/所有者真机验收）：确认窗/错误窗
 * 真实开闭（ConfirmWindow/AlertWindow，参数写法参照 FarmApplication.
 * upgradeLand 与 ShopController.hx:115-119）、mod=gb_buy 的网络层注册与
 * 登录态附带（HttpOperationEx.reload 重试保持关闭）、成功后
 * Session.updateHostAccount 第三参更新元宝（Session.hx:325，先例
 * ShopController.hx:120 原样传负数）、原成功回调的派发时机；四个受影响
 * 入口（ShopModel.hx:769 / FarmApplication.hx:798/:863 /
 * FarmLandModel.hx:366）与「500 元宝买 5 元宝化肥变 495」的验收归合并后
 * 的自动测试（issue 验收节）。
 */
class InGamePayModelTest {
	public function new() {}

	/** 真实形状的 url_params 表：每个 shopType 一条（issue payitem 表逐行），
	 * 数值全部有配置出处（见各行注释）。飞行 shopType=14 是「pay.php 不支持
	 * 的类型」钉板行。url 生产方唯一：cgi_farm_shop_pay.php:84 回显。 */
	private static final URL_CASES:Array<UrlCase> = [
		{
			// 装饰（shopType 2）：cgi_farm_shop_pay.php:19-26（ai=itemId，
			// buy_fb=itemtype 的 FBPrice/YFBPrice，无 itemNum 倍乘）；
			// 木桩栅栏 itemtype.php:6（FBPrice 25、YFBPrice 0、itemType 3）
			name: "装饰：木桩栅栏",
			url: "pay.php?app=353&ai=3&itemId=3&itemNum=1&itemType=3&payType=1&shopType=2&vip=0&buy_fb=25",
			ai: 3, itemId: 3, itemNum: 1, itemType: 3, payType: 1, shopType: 2, vip: 0, buy_fb: 25,
			payitem: "20003-1"
		},
		{
			// 装饰 VIP 同买：YFBPrice 0 → buy_fb=0（cgi_farm_shop_pay.php:23
			// 取 YFBPrice）——真实存在的 buy_fb==0 形状（窗走「系统出错啦」）
			name: "装饰：木桩栅栏（VIP 价为 0）",
			url: "pay.php?app=353&ai=3&itemId=3&itemNum=1&itemType=3&payType=1&shopType=2&vip=1&buy_fb=0",
			ai: 3, itemId: 3, itemNum: 1, itemType: 3, payType: 1, shopType: 2, vip: 1, buy_fb: 0,
			payitem: "20003-1"
		},
		{
			// 化肥（shopType 3）：ai=30000+itemId（cgi_farm_shop_pay.php:49-51，
			// itemType==3 分支）、buy_fb=toolstype[ai].FBPrice×itemNum
			// （cgi:65-68）；普通有机化肥 toolstype.php:11（30030 FBPrice 5）。
			// issue 验收例（500 元宝买 1 包 5 元宝化肥 → 495）即此行
			name: "化肥：普通有机化肥",
			url: "pay.php?app=353&ai=30030&itemId=30&itemNum=1&itemType=3&payType=1&shopType=3&vip=0&buy_fb=5",
			ai: 30030, itemId: 30, itemNum: 1, itemType: 3, payType: 1, shopType: 3, vip: 0, buy_fb: 5,
			payitem: "30030-1"
		},
		{
			// 化肥 VIP：YFBPrice 4（toolstype.php:11，5×0.8 上取整）→
			// buy_fb=4——确认窗 VIP 行钉板用（cgi_farm_shop_pay.php:65）
			name: "化肥：普通有机化肥（VIP）",
			url: "pay.php?app=353&ai=30030&itemId=30&itemNum=1&itemType=3&payType=1&shopType=3&vip=1&buy_fb=4",
			ai: 30030, itemId: 30, itemNum: 1, itemType: 3, payType: 1, shopType: 3, vip: 1, buy_fb: 4,
			payitem: "30030-1"
		},
		{
			// 狗粮（shopType 4）：ai=itemId（cgi_farm_shop_pay.php:54-55，
			// itemType==909090 分支）；普通狗粮 toolstype.php:18（9001
			// FBPrice 4）。编号 40000+9001=49001（pay.php:99-101），与
			// gb_buy.php:119 的还原式（>49000 减回 40000）互证
			name: "狗粮：普通狗粮",
			url: "pay.php?app=353&ai=9001&itemId=9001&itemNum=1&itemType=909090&payType=1&shopType=4&vip=0&buy_fb=4",
			ai: 9001, itemId: 9001, itemNum: 1, itemType: 909090, payType: 1, shopType: 4, vip: 0, buy_fb: 4,
			payitem: "49001-1"
		},
		{
			// 狗（shopType 7）：ai=40000+itemId（cgi_farm_shop_pay.php:56-57，
			// itemType==4 分支）；贵宾狗 toolstype.php:29（40013 FBPrice 20）
			name: "狗：贵宾狗",
			url: "pay.php?app=353&ai=40013&itemId=13&itemNum=1&itemType=4&payType=1&shopType=7&vip=0&buy_fb=20",
			ai: 40013, itemId: 13, itemNum: 1, itemType: 4, payType: 1, shopType: 7, vip: 0, buy_fb: 20,
			payitem: "40013-1"
		},
		{
			// 武器（shopType 10）：ai=100000+itemId（cgi_farm_shop_pay.php:58-59）；
			// 青铜箭矢 toolstype.php:38（100001 FBPrice 10），买 2 支→
			// buy_fb=10×2=20（cgi:65-68 有 itemNum 倍乘）——payitem 的
			// 数量段非 1 钉板行
			name: "武器：青铜箭矢 ×2",
			url: "pay.php?app=353&ai=100001&itemId=1&itemNum=2&itemType=10&payType=1&shopType=10&vip=0&buy_fb=20",
			ai: 100001, itemId: 1, itemNum: 2, itemType: 10, payType: 1, shopType: 10, vip: 0, buy_fb: 20,
			payitem: "100001-2"
		},
		{
			// 黑土地（shopType 12）：客户端发 0 基 place=0（FarmApplication.hx:
			// 302-307 precheck），cgi_farm_shop_pay.php:29-31 先 ai=itemId 再
			// $itemId += 1 才回显——url_params 的 itemId 已是 1（首块）。
			// 「后端已加过 1，不要再加」钉板行：payitem 必须 120000+1=
			// 120001，不是 120002（issue 原文）。价 upblack.php:4（yb 50）
			name: "黑土地：第 1 块",
			url: "pay.php?app=353&ai=0&itemId=1&itemNum=1&itemType=12&payType=1&shopType=12&vip=0&buy_fb=50",
			ai: 0, itemId: 1, itemNum: 1, itemType: 12, payType: 1, shopType: 12, vip: 0, buy_fb: 50,
			payitem: "120001-1"
		},
		{
			// 红土地（shopType 13）：客户端发 1 基 itemId=1（FarmApplication.hx:
			// 288-293 precheck），cgi_farm_shop_pay.php:36-42 取
			// upgrade[itemId-1] 价；upgrade.php:4（首块 yb 20）
			name: "红土地：第 1 块",
			url: "pay.php?app=353&ai=1&itemId=1&itemNum=1&itemType=13&payType=1&shopType=13&vip=0&buy_fb=20",
			ai: 1, itemId: 1, itemNum: 1, itemType: 13, payType: 1, shopType: 13, vip: 0, buy_fb: 20,
			payitem: "130001-1"
		},
		{
			// 鱼食（shopType 24）：ai=240000+itemId（cgi_farm_shop_pay.php:52-53，
			// itemType==24 分支）；普通鱼食 toolstype.php:45（240001
			// FBPrice 4）
			name: "鱼食：普通鱼食",
			url: "pay.php?app=353&ai=240001&itemId=1&itemNum=1&itemType=24&payType=1&shopType=24&vip=0&buy_fb=4",
			ai: 240001, itemId: 1, itemNum: 1, itemType: 24, payType: 1, shopType: 24, vip: 0, buy_fb: 4,
			payitem: "240001-1"
		},
		{
			// 黄金土地（shopType 46）：本版客户端无生产者（黄金土地走
			// CMD_UP_GOLD_LAND 直发，FarmApplication.hx:316-318，不经
			// getInGamePay），url 按生产方回显格式构造；价取 gb_buy.php:347-350
			// 的非 VIP 50。issue 的 payitem 表含 46 行（pay.php:138-142），
			// 照排
			name: "黄金土地（本版无生产者，按 pay.php 表照排）",
			url: "pay.php?app=353&ai=1&itemId=1&itemNum=1&itemType=46&payType=1&shopType=46&vip=0&buy_fb=50",
			ai: 1, itemId: 1, itemNum: 1, itemType: 46, payType: 1, shopType: 46, vip: 0, buy_fb: 50,
			payitem: "460001-1"
		},
		{
			// 飞机（shopType 14）：FarmLandModel.hx:1287-1295 precheck
			//（shopType/itemType=14、itemId=1、itemNum=未成熟块数）、
			// :685-699 in-game-buy（payType=1）。cgi_farm_shop_pay.php:49-62
			// 的 elseif 链无 itemType==14 分支→$ai 未定义（回显空串）、
			// :65-68 buy_fb=toolstype[空]×itemNum=0。pay.php:74-143 无
			// shopType==14 分支→payitem 拼不出（null，不得静默——issue 原文）
			name: "飞机（pay.php 不支持的 shopType）",
			url: "pay.php?app=353&ai=&itemId=1&itemNum=2&itemType=14&payType=1&shopType=14&vip=0&buy_fb=0",
			ai: 0, itemId: 1, itemNum: 2, itemType: 14, payType: 1, shopType: 14, vip: 0, buy_fb: 0,
			payitem: null
		}
	];

	// —— gb_buy 回复形状（数值全部有配置出处；分类出处 gb_buy.php 各行）——

	/** type 4 狗成功（gb_buy.php:125，die 形状）：tId + 非空 direction +
	 * 大写 FB——「FB 也要认」与「direction 非空不判失败」两钉板。
	 * 贵宾狗 20 元宝（toolstype.php:29）、tId=40013-40000=13（:16）。 */
	private static final RES_DOG_SUCCESS:Dynamic = {"tId": 13, "tName": "贵宾狗", "code": 0, "direction": "购买成功。",
		"num": 1, "FB": -20, "money": 0, "type": 4};

	/** type 2 装饰成功（gb_buy.php:175）：无 tId、只有 itemId，direction 空，
	 * 大写 FB。木桩栅栏 25 元宝（itemtype.php:6）。 */
	private static final RES_DECOR_SUCCESS:Dynamic = {"code": 0, "direction": "", "ecode": 0, "exp": 0, "itemId": 3,
		"itemName": "木桩栅栏", "itemType": 3, "levelUp": false, "money": 0, "FB": -25, "num": 1};

	/** type 3 化肥成功（gb_buy.php:230）：tId + msg + 小写 fb。tId=30030-30000=30
	 * （:214）、普通有机化肥 5 元宝（toolstype.php:11）。 */
	private static final RES_FERTILIZER_SUCCESS:Dynamic = {"tId": 30, "tName": "普通有机化肥", "code": 0,
		"msg": "购买成功。", "num": 1, "fb": -5, "money": 0, "type": 3};

	/** type 24 鱼食成功（gb_buy.php:265）：tId=240001-240000=1（:237）、
	 * 普通鱼食 4 元宝（toolstype.php:45）。 */
	private static final RES_FISH_SUCCESS:Dynamic = {"tId": 1, "tName": "普通鱼食", "code": 0, "msg": "购买成功。",
		"num": 1, "fb": -4, "money": 0, "type": 24};

	/** type 13 红土地成功（gb_buy.php:300）：首块 20 元宝（upgrade.php:4）。 */
	private static final RES_RED_SUCCESS:Dynamic = {"tId": 1, "tName": "第1块红土地", "code": 0, "msg": "购买成功。",
		"num": 1, "fb": -20, "money": 0, "type": 13};

	/** type 12 黑土地成功（gb_buy.php:339）：首块 50 元宝（upblack.php:4）。 */
	private static final RES_BLACK_SUCCESS:Dynamic = {"tId": 1, "tName": "第1块黑土地", "code": 0, "msg": "购买成功。",
		"num": 1, "fb": -50, "money": 0, "type": 12};

	/** type 46 黄金土地成功（gb_buy.php:368）：tId=46（:346）、非 VIP 50
	 * （:347-350）。 */
	private static final RES_GOLD_SUCCESS:Dynamic = {"tId": 46, "tName": "黄金土地", "code": 0, "msg": "购买成功。",
		"num": 1, "fb": -50, "money": 0, "type": 46};

	/** code:50 失败三形（gb_buy.php:30 buy_fb==0 / :33 余额不足 / :37 已有
	 * 同款狗；:148 装饰重复购买同族）——msg 原样透传。 */
	private static final RES_CODE50_SYS:Dynamic = {"code": 50, "payresultcode": 0, "payerrorcode": 0,
		"msg": "系统出错啦，请刷新以后重试！", "payqb": 0, "payqp": 0, "dnaurl": ""};
	private static final RES_CODE50_NOBAL:Dynamic = {"code": 50, "payresultcode": 0, "payerrorcode": 0,
		"msg": "余额不足,请先充值", "payqb": 0, "payqp": 0, "dnaurl": ""};
	private static final RES_CODE50_HAVE_DOG:Dynamic = {"code": 50, "payresultcode": 0, "payerrorcode": 0,
		"msg": "你已经拥有了这条狗了。", "payqb": 0, "payqp": 0, "dnaurl": ""};
	private static final RES_CODE50_HAVE_DECOR:Dynamic = {"code": 50, "payresultcode": 0, "payerrorcode": 0,
		"msg": "你已经购买过了，不必重复购买！", "payqb": 0, "payqp": 0, "dnaurl": ""};

	/** code:0 但只有 direction（gb_buy.php:288 红 / :326 黑——非法手段升级
	 * 拦截）——issue 点名的第二种失败形状，direction 原样透传。 */
	private static final RES_RED_ILLEGAL:Dynamic = {"code": 0, "direction": "请不要用非法手段升级红土地！"};
	private static final RES_BLACK_ILLEGAL:Dynamic = {"code": 0, "direction": "请不要用非法手段升级黑土地！"};

	/** 超时/断网终态形状（CmdServiceRequest.onRequestFailed 构造，
	 * Consts.hx:26 "RequestNetError"）。 */
	private static final RES_TIMEOUT:Dynamic = {"errorType": "RequestNetError"};

	/** 应答体不是 JSON 时 Protocol.decodeForHttp 的包装（Protocol.hx:44，
	 * 原文的拼写 ReponseError 照抄）。 */
	private static final RES_NOT_JSON:Dynamic = {"errorType": "ReponseError", "errorContent": "<html>502 Bad Gateway</html>"};

	/** 按表名取 url（表见 URL_CASES）。 */
	private static function caseUrl(name:String):String {
		for (c in URL_CASES) {
			if (c.name == name) {
				return c.url;
			}
		}
		return "";
	}

	/** 造被测模型：注入的扣款请求出口只记录（数次数、比对 payitem），
	 * 不碰网络。 */
	private static function newModel(sent:Array<String>):InGamePayModel {
		return new InGamePayModel(function(payitem:String):Void {
			sent.push(payitem);
		});
	}

	// —— url_params 解析（issue 测试节：真实形状解析出各参数）——

	// 表驱动：每个 shopType 一条真实回显形状，九字段逐个断言。ai 空串→0
	// 是 agent 裁决（飞机行：生产方 elseif 链无 itemType==14 分支，
	// cgi_farm_shop_pay.php:49-62 → $ai 未定义回显空串）
	public function test_parseUrlParams_real_shapes_per_shop_type() {
		for (c in URL_CASES) {
			var p:InGamePayModel.PayParams = InGamePayModel.parseUrlParams(c.url);
			Assert.equals(353, p.app, '${c.name}：app');
			Assert.equals(c.ai, p.ai, '${c.name}：ai');
			Assert.equals(c.itemId, p.itemId, '${c.name}：itemId');
			Assert.equals(c.itemNum, p.itemNum, '${c.name}：itemNum');
			Assert.equals(c.itemType, p.itemType, '${c.name}：itemType');
			Assert.equals(c.payType, p.payType, '${c.name}：payType');
			Assert.equals(c.shopType, p.shopType, '${c.name}：shopType');
			Assert.equals(c.vip, p.vip, '${c.name}：vip');
			Assert.equals(c.buy_fb, p.buy_fb, '${c.name}：buy_fb');
		}
	}

	// —— payitem 编号表（issue 测试节：上表每种 shopType 一条编号用例）——

	// pay.php:74-143 app==353 分支表：2→20000+itemId（:77）、3→30000+（:91）、
	// 4→40000+（:101）、7→40000+（:106）、10→100000+（:117）、12→120000+（:124）、
	// 13→130000+（:133）、24→240000+（:96）、46→460000+（:142），格式
	// 「<编号>-<itemNum>」。黑土地行同时钉「后端已加过 1，不要再加」
	//（issue 原文，cgi_farm_shop_pay.php:29-31）；飞机行钉「pay.php 不支持
	// 的类型」→null（不得静默，issue 原文）
	public function test_buildPayitem_table_per_shop_type() {
		for (c in URL_CASES) {
			var payitem:Null<String> = InGamePayModel.buildPayitem(InGamePayModel.parseUrlParams(c.url));
			if (c.payitem == null) {
				Assert.isNull(payitem, '${c.name}：pay.php 无此 shopType 分支，编号应为缺位（null）');
			} else {
				Assert.equals(c.payitem, payitem, '${c.name}：payitem');
			}
		}
	}

	// —— 确认窗规格（issue 要做什么 1：标题/两行文字/VIP 行）——

	// 标题「购买道具」＝网页弹窗标题（c1.js:1072）；第一行「您共需支付 N
	// 元宝」＝pay.htm:23（&nbsp; 按 issue 转写为空格，N＝buy_fb）；第二行
	// VIP 提示 pay.php:35-36。恰好买得起（yb==buy_fb）不算不够：pay.php:43
	// 的判定是 $yb < $buy_fb（严格小于）
	public function test_windowFor_confirm_window_wording_and_vip_line() {
		var sent:Array<String> = [];
		// 非 VIP：5 元宝 + 「成为VIP用户…」（pay.php:36）
		var model = newModel(sent);
		model.begin(caseUrl("化肥：普通有机化肥"));
		switch (model.windowFor(500)) {
			case Confirm(title, text):
				Assert.equals("购买道具", title, "标题＝网页弹窗标题（c1.js:1072）");
				Assert.equals("您共需支付 5 元宝\n成为VIP用户，可以享受8折优惠。", text,
					"两行：支付行（pay.htm:23）+ 非 VIP 提示（pay.php:36）");
			case ErrorAlert(text):
				Assert.fail('500 元宝买 5 元宝化肥应给确认窗，得错误窗：${text}');
		}
		// VIP：4 元宝（YFBPrice，toolstype.php:11）+「您是VIP用户…」
		//（pay.php:35）
		var modelVip = newModel(sent);
		modelVip.begin(caseUrl("化肥：普通有机化肥（VIP）"));
		switch (modelVip.windowFor(500)) {
			case Confirm(title, text):
				Assert.equals("购买道具", title);
				Assert.equals("您共需支付 4 元宝\n您是VIP用户，已享受8折优惠。", text,
					"VIP 两行：YFBPrice 已是折后价（cgi_farm_shop_pay.php:65）+ pay.php:35");
			case ErrorAlert(text):
				Assert.fail('VIP 应给确认窗，得错误窗：${text}');
		}
		// 恰好买得起（4 == 4）不弹「元宝不够」
		var modelExact = newModel(sent);
		modelExact.begin(caseUrl("化肥：普通有机化肥（VIP）"));
		switch (modelExact.windowFor(4)) {
			case Confirm(_, _):
			case ErrorAlert(text):
				Assert.fail('yb==buy_fb 不算不够（pay.php:43 严格小于），得错误窗：${text}');
		}
	}

	// 元宝不够→错误提示窗（走 WINDOW_NAME_ALERT），文案 pay.php:44 逐字
	// 「您的元宝不够！」；4<5 边界与 0 都拦
	public function test_windowFor_insufficient_yuanbao_alert() {
		for (yb in [4, 0]) {
			var sent:Array<String> = [];
			var model = newModel(sent);
			model.begin(caseUrl("化肥：普通有机化肥"));
			switch (model.windowFor(yb)) {
				case ErrorAlert(text):
					Assert.equals("您的元宝不够！", text, 'yb=${yb}：pay.php:44 逐字');
				case Confirm(_, _):
					Assert.fail('yb=${yb} < buy_fb=5 应弹「您的元宝不够！」，得了确认窗');
			}
		}
	}

	// buy_fb==0 与 pay.php 不支持的 shopType（飞机）都弹「系统出错啦，请
	// 刷新以后重试！」（pay.php:40 逐字）——buy_fb==0 的文案按 issue 点名
	//（pay.php:38-45 付款页自己的最终文案其实是「您的元宝不够！」，以
	// issue 为准，InGamePayModel 类头裁决）；不支持的类型不得静默（issue
	// 原文）
	public function test_windowFor_buy_fb_zero_and_unsupported_shop_type_alert() {
		// buy_fb==0（支持类型：装饰 VIP 价为 0）
		var sent:Array<String> = [];
		var model = newModel(sent);
		model.begin(caseUrl("装饰：木桩栅栏（VIP 价为 0）"));
		switch (model.windowFor(500)) {
			case ErrorAlert(text):
				Assert.equals("系统出错啦，请刷新以后重试！", text, "buy_fb==0：pay.php:40 逐字（issue 点名此句）");
			case Confirm(_, _):
				Assert.fail("buy_fb==0 不得给确认窗（pay.php:38-41 不展示支付确认）");
		}
		// 飞机：shopType=14 不在 pay.php:74-143 分支表
		var modelPlane = newModel(sent);
		modelPlane.begin(caseUrl("飞机（pay.php 不支持的 shopType）"));
		switch (modelPlane.windowFor(500)) {
			case ErrorAlert(text):
				Assert.equals("系统出错啦，请刷新以后重试！", text, "不支持的 shopType 复用 pay.php:40 generic 文案（类头裁决）");
			case Confirm(_, _):
				Assert.fail("pay.php 拼不出编号的类型不得给确认窗（issue：不要静默）");
		}
	}

	// —— 扣款请求（issue 要做什么 2/3：点确定后发 mod=gb_buy、参数 payitem）——

	// 一次确定＝一次扣款请求，payitem 与表一致（真实形状端到端：解析→
	// 编号→请求出口）
	public function test_confirm_sends_one_gb_buy_with_payitem() {
		var sent:Array<String> = [];
		var model = newModel(sent);
		model.begin(caseUrl("化肥：普通有机化肥"));
		model.confirm(500);
		Assert.equals(1, sent.length, "点一次确定只发一次扣款请求");
		Assert.equals("30030-1", sent[0], "请求带的 payitem＝pay.php 编号（30000+30，格式「编号-数量」）");
	}

	// 等待回复期间再点确定：只发出一次请求（issue 硬要求「一次确认只扣
	// 一次款」；窗口未关连点确认按钮的防抖）
	public function test_confirm_reclick_while_waiting_sends_once() {
		var sent:Array<String> = [];
		var model = newModel(sent);
		model.begin(caseUrl("化肥：普通有机化肥"));
		model.confirm(500);
		model.confirm(500);
		model.confirm(500);
		Assert.equals(1, sent.length, "等待回复期间的重复确认不得再发（以免重复扣款）");
	}

	// 元宝不够 / buy_fb==0 / 不支持的 shopType：一个扣款请求都不发
	//（issue 测试节「元宝不够时不发扣款请求」；另两闸同门——窗已是错误
	// 提示，confirm 是防线，不得放行）
	public function test_confirm_blocked_cases_send_nothing() {
		// 元宝不够（buy_fb=5, yb=3）
		var sent1:Array<String> = [];
		var model1 = newModel(sent1);
		model1.begin(caseUrl("化肥：普通有机化肥"));
		model1.confirm(3);
		Assert.equals(0, sent1.length, "元宝不够：不发扣款请求");
		// buy_fb==0（装饰 VIP 价为 0）
		var sent2:Array<String> = [];
		var model2 = newModel(sent2);
		model2.begin(caseUrl("装饰：木桩栅栏（VIP 价为 0）"));
		model2.confirm(500);
		Assert.equals(0, sent2.length, "buy_fb==0：不发扣款请求");
		// 飞机（pay.php 不支持的 shopType，编号缺位）
		var sent3:Array<String> = [];
		var model3 = newModel(sent3);
		model3.begin(caseUrl("飞机（pay.php 不支持的 shopType）"));
		model3.confirm(500);
		Assert.equals(0, sent3.length, "编号缺位：不发扣款请求");
	}

	// 超时终态（传输层失败形状，Consts.hx:26）裁决成「网络异常」失败
	//（issue 要做什么 3），且同一实例此后再点确定也不重发——超时时服务
	// 器侧可能已扣款，重发即重复扣款（类头裁决；补救文案指向重开商店）
	public function test_confirm_after_timeout_failure_does_not_resend() {
		var sent:Array<String> = [];
		var model = newModel(sent);
		model.begin(caseUrl("化肥：普通有机化肥"));
		model.confirm(500);
		Assert.equals(1, sent.length);
		switch (model.onNetResult(RES_TIMEOUT)) {
			case Failure(text):
				Assert.equals("网络异常，请重新打开商店核对元宝", text, "issue 原文的超时提示");
			case Success(_, alert):
				Assert.fail('超时应判失败，得成功（${alert}）');
		}
		model.confirm(500);
		Assert.equals(1, sent.length, "超时后同一实例不得再发（不自动重试、也不许再点重发）");
	}

	// —— gb_buy 回复裁决（issue 要做什么 4：每种回复形状）——

	// 成功形状表：tId（装饰是 itemId）都判成功；扣款数 fb/FB 两种字段名都
	// 认（issue 原文）、值原样（负数，成功后照数喂 Session.
	// updateHostAccount 第三参——先例 ShopController.hx:120 原样传负数）；
	// 成功提示固定「购买成功」（类头裁决，ShopController.hx:115-119 现有
	// 提示窗用法，issue 点名复用）
	public function test_onNetResult_success_table() {
		var cases:Array<{name:String, data:Dynamic, fbDelta:Int}> = [
			{name: "狗（type 4：tId+FB 大写+非空 direction）", data: RES_DOG_SUCCESS, fbDelta: -20},
			{name: "装饰（type 2：itemId+FB 大写+空 direction）", data: RES_DECOR_SUCCESS, fbDelta: -25},
			{name: "化肥（type 3：tId+fb 小写）", data: RES_FERTILIZER_SUCCESS, fbDelta: -5},
			{name: "鱼食（type 24：tId+fb 小写）", data: RES_FISH_SUCCESS, fbDelta: -4},
			{name: "红土地（type 13：tId+fb 小写）", data: RES_RED_SUCCESS, fbDelta: -20},
			{name: "黑土地（type 12：tId+fb 小写）", data: RES_BLACK_SUCCESS, fbDelta: -50},
			{name: "黄金土地（type 46：tId+fb 小写）", data: RES_GOLD_SUCCESS, fbDelta: -50}
		];
		for (c in cases) {
			var sent:Array<String> = [];
			var model = newModel(sent);
			switch (model.onNetResult(c.data)) {
				case Success(fbDelta, alertText):
					Assert.equals(c.fbDelta, fbDelta, '${c.name}：扣款数原样（回复里的负数）');
					Assert.equals("购买成功", alertText, '${c.name}：成功提示固定「购买成功」');
				case Failure(text):
					Assert.fail('${c.name}：成功回包（tId/itemId）不该判失败，得 ${text}');
			}
		}
	}

	// 失败形状表（issue 要做什么 4 两种）：code:50+msg → msg 原样透传
	//（gb_buy.php:30/:33/:37/:148）；code:0 只有 direction → direction
	// 原样透传（:288/:326）——狗成功回包也有 direction，判失败只能靠
	// 「无 tId/itemId」（类头判定序）
	public function test_onNetResult_failure_msg_and_direction_table() {
		var cases:Array<{name:String, data:Dynamic, text:String}> = [
			{name: "code:50 系统出错", data: RES_CODE50_SYS, text: "系统出错啦，请刷新以后重试！"},
			{name: "code:50 余额不足", data: RES_CODE50_NOBAL, text: "余额不足,请先充值"},
			{name: "code:50 已有同款狗", data: RES_CODE50_HAVE_DOG, text: "你已经拥有了这条狗了。"},
			{name: "code:50 已购装饰", data: RES_CODE50_HAVE_DECOR, text: "你已经购买过了，不必重复购买！"},
			{name: "code:0 只有 direction（红）", data: RES_RED_ILLEGAL, text: "请不要用非法手段升级红土地！"},
			{name: "code:0 只有 direction（黑）", data: RES_BLACK_ILLEGAL, text: "请不要用非法手段升级黑土地！"}
		];
		for (c in cases) {
			var sent:Array<String> = [];
			var model = newModel(sent);
			switch (model.onNetResult(c.data)) {
				case Failure(text):
					Assert.equals(c.text, text, '${c.name}：回复文字原样提示');
				case Success(_, alert):
					Assert.fail('${c.name}：失败形状不该判成功，得 ${alert}');
			}
		}
	}

	// 传输层失败三形状（类头裁决归一）：回复 null、超时/断网终态
	//（{errorType:"RequestNetError"}，Consts.hx:26、CmdServiceRequest.
	// onRequestFailed 构造）、应答体不是 JSON 的包装
	//（{errorType:"ReponseError",…}，Protocol.hx:44）——都判失败、都提示
	// issue 原文「网络异常，请重新打开商店核对元宝」（无法确认服务器侧
	// 是否已扣款）
	public function test_onNetResult_transport_failure_table() {
		var cases:Array<{name:String, data:Null<Dynamic>}> = [
			{name: "回复为 null", data: null},
			{name: "超时/断网（RequestNetError）", data: RES_TIMEOUT},
			{name: "应答不是 JSON（ReponseError 包装）", data: RES_NOT_JSON}
		];
		for (c in cases) {
			var sent:Array<String> = [];
			var model = newModel(sent);
			switch (model.onNetResult(c.data)) {
				case Failure(text):
					Assert.equals("网络异常，请重新打开商店核对元宝", text, '${c.name}：issue 原文提示');
				case Success(_, alert):
					Assert.fail('${c.name}：传输层失败不该判成功，得 ${alert}');
			}
		}
	}

	// 原成功回调的载荷：{ret:"ok"}——网页侧 window.callbackBuy 的
	// setBoughtRes({ret: 'ok'})（c1.js:1046-1051），issue 点名「和网页
	// setBoughtRes 一致」；各入口的原有后续处理（背包刷新、土地变色等）
	// 靠这个形状照走
	public function test_boughtResPayload_is_ret_ok() {
		var sent:Array<String> = [];
		var model = newModel(sent);
		var payload:Dynamic = model.boughtResPayload();
		Assert.equals("ok", Reflect.field(payload, "ret"), "回调载荷 ret 字段＝网页 setBoughtRes 的 'ok'");
	}
}

/** url_params 表行（九字段全断言；payitem 见
 * test_buildPayitem_table_per_shop_type）。url 生产方唯一：
 * cgi_farm_shop_pay.php:84 回显，形如
 * pay.php?app=353&ai=…&itemId=…&itemNum=…&itemType=…&payType=…&shopType=…&vip=…&buy_fb=…。 */
typedef UrlCase = {
	name:String,
	url:String,
	ai:Int,
	itemId:Int,
	itemNum:Int,
	itemType:Int,
	payType:Int,
	shopType:Int,
	vip:Int,
	buy_fb:Int,
	payitem:Null<String>
};
