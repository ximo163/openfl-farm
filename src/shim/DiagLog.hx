package shim;

/**
 * shim.DiagLog —— 真机诊断会话日志（// issue #184，平台胶水，原版没有）。
 *
 * 为什么存在：所有者开始真机介入测试，现有定位链路（所有者口述现象 →
 * Claude 读代码猜 → 实在猜不出时所有者开 adb logcat 重现一遍）有三个硬伤
 * （issue 原文）：闪退之外的问题 logcat 什么都没有（仓库果实「加载中」/
 * 重开黑屏 2026-12-04 各查半小时收不拢）；偶发问题复现不了现场即丢（点刷新
 * 闪退一次再点不复现，当时没开 logcat）；全量 logcat 带整机其他应用的敏感
 * 信息，所有者明确不让 Claude 接触手机。本类让 app 自己把定位需要的信息
 * 持续写进自己的私有目录，事后一条 adb 命令导出、交给 Claude 直接定位——
 * 不在翻译类里到处插桩，只在少数汇聚点加一行打点（调用处标
 * `// PORT-NOTE: 诊断打点，不改行为`，不属于 deviations）。
 *
 * 落盘（issue A 节；agent 自决项见下「裁决登记」，PR 说明同步）：
 * - 目录：<lime System.applicationStorageDirectory>/diag/（Android 上即
 *   /data/data/<pkg>/files/diag/，debug 包 adb run-as 免 root 可达）。
 * - 文件：每次启动一个 session-<id>.log，**id 必须定宽且按字典序==时间序**
 *   （如 session-20261204-210304-123.log）——轮转按文件名字典序判新旧，
 *   变宽序号（session-9 → session-10）会把时间序排错。
 * - 保留 SESSIONS_KEPT 个：开新会话建文件后调 sessionsToPrune 清老的。
 *   闪退后重开 app，上一次（闪掉的那个）会话文件必须还在——issue 核心
 *   场景，由 SESSIONS_KEPT>=2 + 轮转只删最老保证。
 * - 导出必须是一条免 root 命令（预计形态如下；实际命令 implement 在真机
 *   验证后原样写进 handbook 页与 PR 说明——issue A 节要求）：
 *     adb exec-out run-as com.qfarm.openflfarm sh -c 'cat files/diag/session-*.log' > farm-diag.log
 *   （一次带出全部保留会话：崩溃现场在旧会话、复现动作在新会话，都要。）
 * - 写入：每条立即 flush；未捕获异常处理器里必须同步 flush 后再让进程死，
 *   否则最关键的最后几行丢在缓冲区里。
 * - 上限：单文件 MAX_SESSION_CHARS 字符，超限按 appendCapped 的策略丢最老
 *   行——保尾巴：闪退前的最后几行最关键，丢头不丢尾。
 * - html5：同时打到 console（只多输出，不改画面）；eval（单测）无操作或写
 *   内存——单测和 web-smoke 的行为不得变化。I/O 面（会话打开/行写入/
 *   haxe.Log.trace 替换/异常钩子接线）归 implement 阶段，不进单测。
 *
 * 打点位置（issue「记什么」表，现状已核实，只挂汇聚点）：
 * - 会话头（构建 git sha、构建时间、目标、机型/Android 版本、后端基址）→
 *   启动最早处（Main/FarmLite 构造）。
 * - 未捕获异常（消息 + haxe.CallStack.exceptionStack() 全栈）→ hxcpp 的
 *   全局异常/critical error 钩子；FarmLite.hx:455 注明 openfl LoaderInfo
 *   没有 uncaughtErrorEvents 可挂，须另找挂点（src/common/CatchError.hx
 *   是参考）。
 * - 网络（每个 CGI 的 mod/act、HTTP 状态、耗时、失败与超时）→
 *   src/shim/AndroidHttpRequest.hx send 改写点 + com/qzone/qfa/net/
 *   HttpRequest 的完成/错误回调；其余 URLLoader 出口能汇聚就汇聚。
 * - 素材（requestClass 类名、短路命中/miss 走加载、URL、库加载失败、
 *   SymbolClass 待绑定超 N 秒未 attach）→ src/com/qzone/corelib/net/
 *   RSLManager.hx:126 起、src/shim/SymbolClass.hx pending 队列、
 *   src/shim/LocalSwfLoader.hx。
 * - 生命周期（启动各阶段时间戳、模块懒加载、开窗名）→ FarmLite（boot/
 *   checkStart）、FarmApplication 模块加载与 openWindowByName。
 * - trace → 启动最早处替换 haxe.Log.trace 转进本类，保留原输出。
 * - 仓库果实链（issue 验收样例 1，本单只保证可观测、不负责修）：
 *   PlantRenderItem.set_data → FrameTimer.setTimeout(onTimeout, setIconDelay)
 *   → onTimeout → MaterialProxy.setContent(ITEM_TYPE_SEED, _id) →
 *   requestClass 这条链，在 FrameTimer.setTimeout 回调触发处或
 *   MaterialProxy.setContent 入口加一条 LEVEL_DEBUG 打点，保证链路停在哪
 *   一环可从日志读出。
 *
 * 脱敏（硬要求，单测钉死）——日志要交给 Claude，不能带出账号凭据：
 * 请求参数只保留 mod/act 与白名单字段（ownerId、cId——issue 点名的「确实
 * 需要值的字段」）的**值**，其余一律 `key=***`（值永不落盘）；白名单与打码
 * 名单的键名匹配都不区分大小写。打码名单（issue 点名 + 仓内实际线上凭据
 * 族）：farmKey/farmTime/uIdx/uinX/uinY（src/framework/net/protocol/
 * Protocol.hx:102-111 的 POST 装饰）、g_tk/gtoken（legacy/deploy/
 * QFarmFlash/source/core/source/script/js/qzfl_for_qzone.js:377 的令牌）、
 * cookie、uinY，以及任何键名含 key/token/sign 的字段（牧场 pastureKey，
 * src/mc/fBridge/FRequest.hx:109/153）——统一打码策略下这些是「必须盖住」
 * 的下界（白名单之外无幸存者），名单本身不再是唯一防线。
 *
 * 裁决登记（issue 说明节授权 agent 自决，PR 说明同步列出）：
 * - 行格式：`[<UTC 时间戳>] [<级别>] [<类别>] <消息>`；时间戳 UTC 的
 *   `YYYY-MM-DD HH:MM:SS.mmmZ`（Z 标记显式声明时区）——确定性优先（单测、
 *   CI 免时区漂移），与所有者口述时间的时差由读日志方换算。
 * - 非白名单值统一 `***`，不在输出里区分「敏感/普通」：键名照记（issue
 *   「只记键名」），值一律不见天日——防线只剩白名单一道，白名单只进
 *   issue 点名的 mod/act/ownerId/cId 四键。
 * - 「有 = 无值」（`flag=`）也打码成 `flag=***`：值是否为空本身是信息
 *   （空凭据与非空凭据可区分），一并抹平。
 * - 超限丢最老行（保尾巴），不做会话内多文件轮转；N=5（issue「取 5 左右」）、
 *   512K 字符/会话上限、诊断子目录名 diag（issue A 节示例形态）。
 *
 * implement 陷阱（write-tests 已钉行为，做错即红）：
 * - **epoch 毫秒不能过 Math.floor/Std.int 整取**：Math.floor 返回 Int32，
 *   1.7e12 毫秒静默回绕（eval 实测 Math.floor(1767274822123.9) →
 *   2043263467），日期会错到 1970 年 1 月——测试的时间戳样例专为此埋的。
 *   正确姿势：Math.floor(tsMs/1000.0) 取秒（2038 年前都在 Int32 内），毫秒
 *   残量 = tsMs - 秒×1000.0，Date.fromTime 收 Float。
 * - 会话文件名必须定宽可排序（见上）；轮转排序用文件名字典序。
 * - appendCapped 的新行永不丢：丢掉的「最后写入行」往往就是闪退前因。
 *
 * write-tests 阶段 stub：只立单测消费面（本类纯逻辑六件 + 常量词表），对
 * stub 抛 not implemented 失败；I/O 面归 implement 在这些签名之外自行补。
 * 契约由 test/shim/DiagLogTest.hx 钉死。
 */
class DiagLog {
	// —— 级别词表（打点侧与测试共用，防止各汇聚点拼写漂移）——
	public static final LEVEL_DEBUG:String = "DEBUG";
	public static final LEVEL_INFO:String = "INFO";
	public static final LEVEL_WARN:String = "WARN";
	public static final LEVEL_ERROR:String = "ERROR";

	// —— 类别词表（issue「记什么」表的六类：会话头/未捕获异常/网络/素材/
	// 生命周期/trace）——
	public static final CAT_SESSION:String = "session";
	public static final CAT_CRASH:String = "crash";
	public static final CAT_NET:String = "net";
	public static final CAT_ASSET:String = "asset";
	public static final CAT_LIFECYCLE:String = "lifecycle";
	public static final CAT_TRACE:String = "trace";

	// —— 落盘契约常量（裁决登记见类头）——
	/** 每次启动一个会话文件，保留最近 SESSIONS_KEPT 个（含当前会话）。 */
	public static final SESSIONS_KEPT:Int = 5;
	/** 会话文件名前缀/后缀：session-<定宽可排序 id>.log。 */
	public static final SESSION_FILE_PREFIX:String = "session-";
	public static final SESSION_FILE_SUFFIX:String = ".log";
	/** 单会话文件大小上限（字符数计，不含换行），超限丢最老行。 */
	public static final MAX_SESSION_CHARS:Int = 512 * 1024;
	/** applicationStorageDirectory 下的诊断子目录名（adb 导出路径段）。 */
	public static final DIAG_DIR_NAME:String = "diag";

	/**
	 * 行格式化（纯逻辑）：`[<UTC 时间戳>] [<级别>] [<类别>] <消息>`，时间戳
	 * 为 UTC `YYYY-MM-DD HH:MM:SS.mmmZ`。tsMs 为 epoch 毫秒（Float——Int32
	 * 装不下，见类头陷阱）；子毫秒截断；message 原样到行尾（不转义）。
	 */
	public static function formatLine(tsMs:Float, level:String, category:String, message:String):String {
		throw new haxe.Exception("not implemented");
	}

	/**
	 * 请求参数串脱敏（纯逻辑，硬要求）：`k=v&k2=v2` → 非白名单值一律 `***`、
	 * 白名单（mod/act/ownerId/cId，大小写不敏感）值保留、无 `=` 的裸键名
	 * 原样。null/空串透传。URL 表单体同语法，同一入口。
	 */
	public static function sanitizeParams(params:String):String {
		throw new haxe.Exception("not implemented");
	}

	/**
	 * URL 脱敏（纯逻辑）：只对 `?` 后的查询段做 sanitizeParams，`?` 前的路径
	 * （含绝对 URL 的 scheme/host）原样；无查询/空查询/null 整串透传。
	 */
	public static function sanitizeUrl(url:String):String {
		throw new haxe.Exception("not implemented");
	}

	/**
	 * 网络行消息（纯逻辑）：`<脱敏 url> status=<HTTP 状态> ms=<耗时>`，
	 * 失败/超时（error 非 null）追加 ` error=<原因>`（状态未知传 0——openfl
	 * URLLoader 失败事件不带 HTTP 状态）。url 在本函数内部走 sanitizeUrl，
	 * 汇聚点直接传原始 URL 不会带出凭据。
	 */
	public static function netMessage(url:String, status:Int, durationMs:Int, error:String = null):String {
		throw new haxe.Exception("not implemented");
	}

	/**
	 * 会话轮转（纯逻辑）：diag/ 下现存文件名清单（含刚建好的当前会话文件）
	 * → 该删的文件名（按名字典序最老的 existing-keepCount 个）。只认
	 * session-*.log 形态的文件，其余文件既不删也不占保留名额；返回序=旧→新；
	 * 数量不超 keepCount 时返回空表；null 输入返回空表。
	 */
	public static function sessionsToPrune(existing:Array<String>, keepCount:Int):Array<String> {
		throw new haxe.Exception("not implemented");
	}

	/**
	 * 大小上限截断（纯逻辑）：现有行 + 新行 → 丢最老行直到总字符数（各
	 * line.length 之和，换行不计）≤ maxChars；新行**永不丢**（单独超限也
	 * 保留它一个——闪退前的最后写入往往就是前因）；不超限原样追加。null
	 * lines 视为空表。
	 */
	public static function appendCapped(lines:Array<String>, newLine:String, maxChars:Int):Array<String> {
		throw new haxe.Exception("not implemented");
	}
}
