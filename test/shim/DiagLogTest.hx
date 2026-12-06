package shim;

import utest.Assert;

/**
 * shim.DiagLog 的纯逻辑面（issue #184 write-tests 阶段，对 stub 失败）。
 *
 * 被测是谁：真机诊断会话日志——平台胶水，原版没有（CLAUDE.md shim 规则），
 * 需求全文以 // issue #184 为唯一出处（本类不是翻译，无 legacy 依据；测试
 * 里出现的真实 wire 参数形态另行标注 src//spec 出处）。为什么存在、打点
 * 汇聚点、落盘契约见 src/shim/DiagLog.hx 类头，这里不重复。
 *
 * issue 完成标准点名的三件事 + 组合面（全部表驱动）：
 * 1. 脱敏规则（硬要求）：farmKey、g_tk/gtoken 类令牌、cookie、uinY 与任何
 *    形如 key/token/sign 的字段一律打码；白名单字段（mod/act/ownerId/cId，
 *    issue 点名「确实需要值的字段」）值保留——test_sanitize_params_*。
 * 2. 行格式：时间戳、级别、类别、消息——test_format_line_*（含词表常量：
 *    打点侧与导出样例靠同一套 LEVEL_/CAT_ 拼，各汇聚点拼写漂移会直接红）。
 * 3. 会话轮转与上限：保留 N 个、超限截断——test_sessions_to_prune_* /
 *    test_append_capped_*。
 * 4. 网络行消息（issue「记什么」表 + 验收样例 2「重开黑屏要能看出最后一
 *    个网络请求是什么、状态或超时」）：test_net_message_grammar——含组合
 *    面：netMessage 内部必经 sanitizeUrl，汇聚点传原始 URL 忘了脱敏也漏
 *    不出去。
 *
 * 时间戳期望值的算术面（UTC，python3 datetime 换算核对）：
 * - 0 → 1970-01-01 00:00:00.000Z；123 → …00:00:00.123Z；999.9 → …00:00:00.999Z
 *   （子毫秒截断不是四舍五入）；
 * - 1735689600999 → 2025-01-01 00:00:00.999Z（秒零填充 + 毫秒 .999 边界）；
 * - 1767274822123.9 → 2026-01-01 13:40:22.123Z。这枚样例专埋了 implement
 *   陷阱：Math.floor 返回 Int32，epoch 毫秒（1.7e12）静默回绕成 2e9（eval
 *   实测 floor(1767274822123.9)→2043263467，日期会错到 1970 年 1 月）——
 *   谁先把 tsMs 整取谁红，正确姿势见 DiagLog.hx 类头「implement 陷阱」。
 *
 * 不进本门的面（归 implement + CI）：I/O（会话打开/写盘/flush、trace 替换、
 * 异常钩子接线——单测不碰显示对象/文件/真实时间）；会话头内容（boot sha/
 * 机型等是环境读取面）；异常栈多行形态（真机验收归所有者，issue 完成标准
 * 原文）；打点汇聚点的接线（web-smoke/场景对拍保证行为不变）。
 *
 * stub 阶段失败点：全部被测函数 throw not implemented。
 */
class DiagLogTest {
	public function new() {}

	// ------------------------------------------------------------------
	// 词表：级别/类别常量是打点侧、日志样例与 handbook 页的公共锚——
	// 汇聚点用裸字面量拼走样时，这里红
	// ------------------------------------------------------------------

	// issue #184「debug 级打点」点名 DEBUG；四级集是裁决登记的最小标准集
	public function test_level_vocabulary() {
		Assert.equals("DEBUG", DiagLog.LEVEL_DEBUG);
		Assert.equals("INFO", DiagLog.LEVEL_INFO);
		Assert.equals("WARN", DiagLog.LEVEL_WARN);
		Assert.equals("ERROR", DiagLog.LEVEL_ERROR);
	}

	// issue #184「记什么」表的六类：会话头/未捕获异常/网络/素材/生命周期/trace
	public function test_category_vocabulary() {
		Assert.equals("session", DiagLog.CAT_SESSION);
		Assert.equals("crash", DiagLog.CAT_CRASH);
		Assert.equals("net", DiagLog.CAT_NET);
		Assert.equals("asset", DiagLog.CAT_ASSET);
		Assert.equals("lifecycle", DiagLog.CAT_LIFECYCLE);
		Assert.equals("trace", DiagLog.CAT_TRACE);
	}

	// ------------------------------------------------------------------
	// 行格式（issue 完成标准 2）：[<UTC 时间戳>] [<级别>] [<类别>] <消息>
	// ------------------------------------------------------------------

	// 全行形态：四段方括号三段 + 原样消息到行尾（消息里的方括号/等号/箭头
	// 不被转义重排——读日志靠消息原文）
	public function test_format_line_full_shape() {
		var cases:Array<{ts:Float, level:String, cat:String, msg:String, expected:String}> = [
			{
				// epoch 0 全字段零填充
				ts: 0.0, level: DiagLog.LEVEL_DEBUG, cat: DiagLog.CAT_SESSION, msg: "boot",
				expected: "[1970-01-01 00:00:00.000Z] [DEBUG] [session] boot"
			},
			{
				// 子毫秒截断 + Int32 陷阱样例（见类头）：.9 截成 .123 不是 .124
				ts: 1767274822123.9, level: DiagLog.LEVEL_INFO, cat: DiagLog.CAT_NET,
				msg: "mync.php?mod=user&act=run status=200 ms=123",
				expected: "[2026-01-01 13:40:22.123Z] [INFO] [net] mync.php?mod=user&act=run status=200 ms=123"
			},
			{
				// 秒段零填充 + 毫秒 .999 边界（2025-01-01 00:00:00.999 UTC）
				ts: 1735689600999.0, level: DiagLog.LEVEL_ERROR, cat: DiagLog.CAT_CRASH,
				msg: "Uncaught exception: Invalid field:width",
				expected: "[2025-01-01 00:00:00.999Z] [ERROR] [crash] Uncaught exception: Invalid field:width"
			},
			{
				// 毫秒段单起（123ms）+ WARN/lifecycle 开窗打点形态
				ts: 123.0, level: DiagLog.LEVEL_WARN, cat: DiagLog.CAT_LIFECYCLE,
				msg: "openWindowByName ShopWindow",
				expected: "[1970-01-01 00:00:00.123Z] [WARN] [lifecycle] openWindowByName ShopWindow"
			},
			{
				// 消息原样：内含方括号/等号不吞不改（素材链打点的真实形态——
				// issue 验收样例 1 的 requestClass miss 观测点）
				ts: 1767274822123.0, level: DiagLog.LEVEL_DEBUG, cat: DiagLog.CAT_ASSET,
				msg: "requestClass Crop_7_Seed [miss] id=7",
				expected: "[2026-01-01 13:40:22.123Z] [DEBUG] [asset] requestClass Crop_7_Seed [miss] id=7"
			},
			{
				// trace 类别成行（haxe.Log.trace 转进来的行也走同一格式）
				ts: 1767274822123.0, level: DiagLog.LEVEL_INFO, cat: DiagLog.CAT_TRACE,
				msg: "FarmLite startCGIUrl mync.php?mod=user&act=run",
				expected: "[2026-01-01 13:40:22.123Z] [INFO] [trace] FarmLite startCGIUrl mync.php?mod=user&act=run"
			}
		];
		for (c in cases) {
			Assert.equals(c.expected, DiagLog.formatLine(c.ts, c.level, c.cat, c.msg));
		}
	}

	// 时间戳算术的独立钉：只验 UTC 字段与毫秒截断（full_shape 里样例已覆盖
	// 大面，这里补 999.9→.999——四舍五入会得 .999+1000 的错形）
	public function test_format_line_subms_truncates_not_rounds() {
		Assert.equals("[1970-01-01 00:00:00.999Z] [INFO] [trace] x",
			DiagLog.formatLine(999.9, DiagLog.LEVEL_INFO, DiagLog.CAT_TRACE, "x"));
	}

	// ------------------------------------------------------------------
	// 脱敏（issue 完成标准 1，硬要求）：非白名单值一律 ***、键名照记、
	// 白名单（mod/act/ownerId/cId）值保留、匹配不分大小写
	// ------------------------------------------------------------------

	// 启动 CGI 的整包 params 原样（farmTime/farmKey/uIdx/uinY——uIdx/uinY
	// 空值也照掩）：src/FarmLite.hx:374-379 boot wire；farmKey 值形态 md5 hex
	// 出处 src/FarmLite.hx:376。issue #184 点名 farmKey/uinY 必打码
	public function test_sanitize_params_boot_wire_credentials_masked() {
		Assert.equals("farmTime=***&farmKey=***&uIdx=***&uinY=***",
			DiagLog.sanitizeParams("farmTime=0&farmKey=db03aaa4c6ae8e56943f5dda8791e48b&uIdx=&uinY="));
	}

	// issue 点名的敏感字段逐个打码（值形态取自各自线上出处）
	public function test_sanitize_params_named_credentials_masked() {
		var cases:Array<{params:String, expected:String}> = [
			// issue #184 点名 farmKey；POST 装饰来源
			// src/framework/net/protocol/Protocol.hx:102
			{params: "farmKey=db03aaa4c6ae8e56943f5dda8791e48b", expected: "farmKey=***"},
			// issue #184 点名 g_tk；令牌原版出处
			// legacy/deploy/QFarmFlash/source/core/source/script/js/qzfl_for_qzone.js:377
			{params: "g_tk=1437193622", expected: "g_tk=***"},
			// issue #184 点名「g_tk/gtoken 类令牌」
			{params: "gtoken=0123456789abcdef", expected: "gtoken=***"},
			// issue #184 点名 cookie（值里的 = 走首个 = 分割，整值掩掉）
			{params: "cookie=SESSIONID=xyz", expected: "cookie=***"},
			// issue #184 点名 uinY；线上来源 src/framework/net/protocol/Protocol.hx:111
			{params: "uinY=1234567890", expected: "uinY=***"},
			// uinX 是账号身份值（Protocol.hx:109），不在白名单，照掩
			{params: "uinX=10001", expected: "uinX=***"},
			// farmTime 是服务器时间装饰（Protocol.hx:103），非白名单
			{params: "farmTime=1767000000", expected: "farmTime=***"}
		];
		for (c in cases) {
			Assert.equals(c.expected, DiagLog.sanitizeParams(c.params), 'params=${c.params}');
		}
	}

	// issue #184「任何形如 key/token/sign 的字段一律打码」：键名子串匹配、
	// 大小写不敏感（服务器侧键名大小写漂移不能放走凭据）
	public function test_sanitize_params_keylike_names_masked() {
		var cases:Array<{params:String, expected:String}> = [
			// 牧场线上真实字段 pastureKey：src/mc/fBridge/FRequest.hx:109（装饰
			// :143-161）——「形如 key」不是假设输入
			{params: "pastureKey=zzz", expected: "pastureKey=***"},
			{params: "sessionKey=abc", expected: "sessionKey=***"},
			{params: "sign=1", expected: "sign=***"},
			{params: "paySign=2", expected: "paySign=***"},
			{params: "taskToken=3", expected: "taskToken=***"},
			// 大小写两档：全大写/全小写都不放走
			{params: "FARMKEY=x", expected: "FARMKEY=***"},
			{params: "farmkey=y", expected: "farmkey=***"}
		];
		for (c in cases) {
			Assert.equals(c.expected, DiagLog.sanitizeParams(c.params), 'params=${c.params}');
		}
	}

	// 白名单值保留：issue #184「只记 mod/act 和参数键名……确实需要值的
	// 白名单字段（如 ownerId、cId）除外」——播 wire 整条恰全白名单
	public function test_sanitize_params_whitelist_values_kept() {
		var cases:Array<{params:String, expected:String}> = [
			{
				// spec/protocol.json nc.farmlandstatus_planting：dispatch_query
				// "mod=farmlandstatus&act=planting"、参数 cId/place——place 键名
				// 照记、值打码
				params: "mod=farmlandstatus&act=planting&place=4&cId=2",
				expected: "mod=farmlandstatus&act=planting&place=***&cId=2"
			},
			{
				// spec/protocol.json nc.user_run dispatch_query "mod=user&act=run"
				params: "mod=user&act=run", expected: "mod=user&act=run"
			},
			{
				// ownerId：issue 点名白名单；params 出处 nc/user_run.php:5-9
				params: "ownerId=4", expected: "ownerId=4"
			},
			{
				// cId：issue 点名白名单（验收样例 1 的番茄 Crop_7_Seed 即 cId=7）
				params: "cId=7", expected: "cId=7"
			},
			{
				// 白名单匹配不分大小写（与打码名单同一对称性）
				params: "OwnerId=9&CId=2", expected: "OwnerId=9&CId=2"
			},
			{
				// 混排：白名单原值与打码键同串共存、段序不变
				params: "mod=user&act=run&farmKey=k&ownerId=4",
				expected: "mod=user&act=run&farmKey=***&ownerId=4"
			}
		];
		for (c in cases) {
			Assert.equals(c.expected, DiagLog.sanitizeParams(c.params), 'params=${c.params}');
		}
	}

	// 透传与无值形态：null/空串不动；无 = 的裸键名原样（issue「只记键名」）；
	// 有 = 无值（flag=）也打码——值是否为空本身是信息（空凭据与非空凭据
	// 可区分），裁决登记见 DiagLog.hx 类头
	public function test_sanitize_params_passthrough_and_valueless() {
		Assert.isNull(DiagLog.sanitizeParams(null));
		Assert.equals("", DiagLog.sanitizeParams(""));
		// 裸键名（无 =）：真实 wire 形态——mync.php 的 phpye 强制门，客户端
		// 发 "cgi_farm_get_usercrystal&phpye=phpye"（spec/protocol.json
		// conventions.special）；魔法标志值照掩（统一策略不设例外）
		Assert.equals("cgi_farm_get_usercrystal&phpye=***",
			DiagLog.sanitizeParams("cgi_farm_get_usercrystal&phpye=phpye"));
		Assert.equals("flag", DiagLog.sanitizeParams("flag"));
		Assert.equals("flag=***", DiagLog.sanitizeParams("flag="));
	}

	// URL 面：只掩 `?` 后的查询段，路径（含绝对 URL 的基址改写产物——
	// src/shim/AndroidHttpRequest.hx:35 / SwfUrlBase 的输出形态）原样
	public function test_sanitize_url_only_touches_query() {
		var cases:Array<{url:String, expected:String}> = [
			{url: "mync.php?mod=user&act=run", expected: "mync.php?mod=user&act=run"},
			{
				// 绝对 URL：android/cpp 基址改写后的 CGI 出口形态，查询里的
				// farmKey 掩掉、路径一字不动
				url: "http://192.168.1.5:8080/home/qqfarm/core/mync.php?mod=user&act=run&farmKey=abc",
				expected: "http://192.168.1.5:8080/home/qqfarm/core/mync.php?mod=user&act=run&farmKey=***"
			},
			// 无查询/空查询/null 整串透传
			{url: "xml.php", expected: "xml.php"},
			{url: "http://10.0.0.2:9000/home/qqfarm/core/xml.php", expected: "http://10.0.0.2:9000/home/qqfarm/core/xml.php"},
			{url: "mync.php?", expected: "mync.php?"},
			{
				// 裸键 wire（spec/protocol.json conventions.special）：路径 +
				// 裸键名原样、phpye 值掩掉
				url: "mync.php?cgi_farm_get_usercrystal&phpye=phpye",
				expected: "mync.php?cgi_farm_get_usercrystal&phpye=***"
			}
		];
		for (c in cases) {
			Assert.equals(c.expected, DiagLog.sanitizeUrl(c.url), 'url=${c.url}');
		}
		Assert.isNull(DiagLog.sanitizeUrl(null));
	}

	// ------------------------------------------------------------------
	// 网络行消息（issue「记什么」+ 验收样例 2）：<脱敏 url> status= ms=
	// [error=]；失败/超时状态未知传 0（openfl URLLoader 失败事件不带 HTTP
	// 状态，src/com/qzone/qfa/net/HttpRequest.hx:43-55 handleError 只有
	// ERR_IO/ERR_SECURITY）
	// ------------------------------------------------------------------

	public function test_net_message_grammar() {
		Assert.equals("mync.php?mod=user&act=run status=200 ms=123",
			DiagLog.netMessage("mync.php?mod=user&act=run", 200, 123));
		// 组合面：汇聚点传原始 URL（忘脱敏），netMessage 内部必经 sanitizeUrl
		Assert.equals(
			"http://192.168.1.5:8080/home/qqfarm/core/mync.php?mod=farmlandstatus&act=planting&farmKey=*** status=200 ms=87",
			DiagLog.netMessage(
				"http://192.168.1.5:8080/home/qqfarm/core/mync.php?mod=farmlandstatus&act=planting&farmKey=db03aaa4c6ae8e56943f5dda8791e48b",
				200, 87));
		// 失败与超时（issue 原文）：状态未知 0 + error 尾段
		Assert.equals("mync.php?mod=user&act=run status=0 ms=5000 error=timeout",
			DiagLog.netMessage("mync.php?mod=user&act=run", 0, 5000, "timeout"));
		Assert.equals("mync.php?mod=user&act=run status=0 ms=12 error=ioError",
			DiagLog.netMessage("mync.php?mod=user&act=run", 0, 12, "ioError"));
		// error 缺省（默认参）无尾段；HTTP 状态码原样入行
		Assert.equals("mync.php?mod=user&act=run status=404 ms=250",
			DiagLog.netMessage("mync.php?mod=user&act=run", 404, 250));
	}

	// ------------------------------------------------------------------
	// 会话轮转（issue 完成标准 3 前半）：保留最近 N 个、只删最老的
	// ------------------------------------------------------------------

	// 样例会话名：id 定宽（YYYYMMDD-HHMMSS-mmm），字典序==时间序——
	// DiagLog.hx 类头对变宽序号的警告（session-9 → session-10 排错）
	private static final S1:String = "session-20261204-093000-000.log";
	private static final S2:String = "session-20261204-210304-123.log";
	private static final S3:String = "session-20261205-080001-456.log";
	private static final S4:String = "session-20261205-225512-789.log";
	private static final S5:String = "session-20261206-073001-012.log";
	private static final S6:String = "session-20261206-123000-345.log";

	public function test_sessions_to_prune_keeps_newest_n() {
		// 数量不超保留数：一个不删
		Assert.same([], DiagLog.sessionsToPrune([S1, S2, S3], 5));
		Assert.same([], DiagLog.sessionsToPrune([S1, S2, S3, S4, S5], 5));
		// 恰等保留数：边界不删
		Assert.same([S1], DiagLog.sessionsToPrune([S1, S2, S3, S4, S5, S6], 5));
		// 超多少删多少：最老的先走、返回序=旧→新
		Assert.same([S1, S2, S3], DiagLog.sessionsToPrune([S1, S2, S3, S4, S5, S6], 3));
		// 输入乱序不迁就：判新旧只看文件名字典序
		Assert.same([S1, S4], DiagLog.sessionsToPrune([S6, S1, S5, S4], 2));
		// null/空表：没有可删的
		Assert.same([], DiagLog.sessionsToPrune(null, 5));
		Assert.same([], DiagLog.sessionsToPrune([], 5));
	}

	// issue 核心场景：闪退后重开 app，上一次会话的文件必须还在（重开建的
	// 新会话文件已入 existing——sessionsToPrune 的调用契约是「建好新文件后」）
	public function test_sessions_to_prune_previous_session_survives_reopen() {
		// 前提：保留数必须 ≥2，否则一重开就把闪退现场顶掉了
		Assert.isTrue(DiagLog.SESSIONS_KEPT >= 2, 'SESSIONS_KEPT=${DiagLog.SESSIONS_KEPT}');
		// 闪退（S4 是上一会话）→ 重开（S5 新建）：两个都在，不删
		Assert.same([], DiagLog.sessionsToPrune([S4, S5], DiagLog.SESSIONS_KEPT));
		// 会话已积满再重开：被顶掉的是最老的那个，不是刚闪退的上一次
		Assert.same([S1], DiagLog.sessionsToPrune([S1, S2, S3, S4, S5, S6], DiagLog.SESSIONS_KEPT));
	}

	// 只认 session-*.log 形态：诊断目录里的其他文件（校验串、备份、笔记）
	// 既不删也不占保留名额——前缀对/后缀不对、后缀对/前缀不对都不算
	public function test_sessions_to_prune_ignores_non_session_files() {
		Assert.same([], DiagLog.sessionsToPrune(
			[S1, "readme.txt", "diag-notes.json", S2, "session-backup.json", "session-20261204-210304-123.log.bak"],
			5));
		// 名额只给会话文件：非会话文件再多，最老会话照样被顶掉、杂文件不动
		Assert.same([S1], DiagLog.sessionsToPrune([S1, "readme.txt", S2, "diag-notes.json"], 1));
	}

	// ------------------------------------------------------------------
	// 大小上限（issue 完成标准 3 后半）：超限丢最老行、新行永不丢
	// ------------------------------------------------------------------

	// 不超限原样追加（含边界恰达标）；上限常量本身可用且为正
	public function test_append_capped_under_cap_appends() {
		Assert.same(["a", "bb", "ccc"], DiagLog.appendCapped(["a", "bb"], "ccc", 100));
		Assert.same(["x"], DiagLog.appendCapped([], "x", 100));
		// 追加后 4+4+4+4=16 > 12 → 丢最老一行 → 12 恰达标（边界含：≤ maxChars 不再丢）
		Assert.same(["bbbb", "cccc", "dddd"], DiagLog.appendCapped(["aaaa", "bbbb", "cccc"], "dddd", 12));
		Assert.isTrue(DiagLog.MAX_SESSION_CHARS > 0);
		// 实际上限常量传入：正常追加不受影响
		Assert.same(["a", "bb", "ccc"], DiagLog.appendCapped(["a", "bb"], "ccc", DiagLog.MAX_SESSION_CHARS));
		// null lines 视为空表
		Assert.same(["x"], DiagLog.appendCapped(null, "x", 100));
	}

	// 超限丢最老直到装得下（丢头不丢尾：越新的行越靠近崩溃现场）
	public function test_append_capped_drops_oldest_until_fits() {
		// 16 > 11 → 丢 "aaaa"（12 仍超）→ 丢 "bbbb"（8 ≤ 11）
		Assert.same(["cccc", "dddd"], DiagLog.appendCapped(["aaaa", "bbbb", "cccc"], "dddd", 11));
		// 旧行全丢光才达标，新行留在表尾
		Assert.same(["cc"], DiagLog.appendCapped(["aaaaaaaaaa", "bbbbbbbbbb"], "cc", 5));
	}

	// 新行永不丢（issue 写入策略的落点）：单独超上限也保留它一个——
	// 丢掉的最后写入行往往就是闪退前因
	public function test_append_capped_always_keeps_new_line() {
		Assert.same(["01234567890123456789"], DiagLog.appendCapped([], "01234567890123456789", 5));
	}
}
