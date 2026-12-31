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
 * implement 补录（I/O 面落地时的裁决与接线事实，2026-12-06）：
 * - **target 分派**：eval 单测整体关停（ioOn=false，不落盘不镜像、无任何
 *   Map/Timer 副作用）；sys（android/cpp linux）落盘到会话文件；html5 镜像
 *   console（一律 console.log——console.error 任一条即 web-smoke FAIL，
 *   harness/smoke.mjs）。**CAT_TRACE 行不镜像**（trace 钩子先调原
 *   haxe.Log.trace 保留原输出，再镜像就翻倍——nodeboot 数 [CmdLoadFile]
 *   的可见输出不能漂移）。
 * - **crash 钩子挂点（#275 修订）**：openfl 9.5.2 的 LoaderInfo 有
 *   uncaughtErrorEvents 物理字段（openfl/display/LoaderInfo.hx:362/:408
 *   ——FarmLite.hx:455 的「openfl 没有」注释已过时），Stage.__handleError
 *   在其上派发 UNCAUGHT_ERROR 后**照旧重抛**：监听只加记录、不
 *   preventDefault，崩溃语义一字不变。覆盖面=openfl **事件监听器回调**
 *   全部（不止舞台通道：EventDispatcher.dispatchEvent 对每个
 *   listener.callback 都有 try-catch 门闩，openfl/events/
 *   UncaughtErrorEvents.hx:42/66 的 __enabled 位由本类挂监听即点亮
 *   ——ENTER_FRAME、openfl Timer、URLLoader COMPLETE、鼠标/触摸全在内；
 *   异常仍照旧穿透重抛）。**#274 的缺口在此钩子外**：lime ThreadPool 回调
 *   → URLLoader → 派发链里我们自己挂在 lime Future（Assets.loadLibrary）
 *   / haxe.Timer 上的闭包不经 openfl dispatchEvent——#275 用 guardNative
 *   在注册端包 try-catch 落 CAT_CRASH (native) 后原样重抛（守门点清单与
 *   记不了的路径见 handbook/architecture/diag-log.md「崩溃钩子覆盖面」）。
 *   原生硬崩（SIGSEGV 级）不在任何 Haxe 钩子内，只能 adb logcat。
 * - **网络计时**：netBegin/netStatus/netEnd 的键=发起请求的 loader 实例
 *   （Map<Dynamic,…>，翻译类不加字段）；耗时 As3.getTimer() 差值；首收口
 *   生效（httpStatus FAULT 后又来 ioError 的双收口只记一次）。**卡死看门
 *   狗**（Timer 每 5s 扫一次）补「开始后 30s 无任何收口」的挂起请求——
 *   issue 验收样例 2 黑屏现场的常见形态是「最后一个请求没有回音」，仅靠
 *   完成/错误回调看不到它。
 * - **素材待绑看门狗**：assetPending/assetAttach/assetLibraryLoaded/
 *   assetLibraryFailed 由 shim.SymbolClass 接线，pending 超 10s 未 attach
 *   报 WARN 一次（报完摘除，不刷屏）。
 * - **debug 开关形态**：debugEnabled 静态开关，**默认开**——验收样例 1 的
 *   可观测链（MaterialProxy.setContent / requestClass hit/miss）全在
 *   DEBUG 级，关掉等于砍掉验收点；量级由 512K 上限兜底。
 * - **trace 文本也过 sanitizeUrl**（防御纵深）：trace 行里带凭据查询串的
 *   URL 形文本（CmdHttpRequest 一类拼请求串的 trace）与网络行走同一脱敏
 *   通道；无 `?` 的句子零影响。防御纵深共三路：trace 转录行（本条，#184）、
 *   crashLines 首行错误串（#275，见 crashLines 函数头）、assetLibraryFailed
 *   的 err 文本（#406——err 曾是唯一漏网面：lime/openfl 加载链 err 通常只
 *   含本地路径、无 `?` 零影响，但 err 文本带凭据查询串的 URL 形时查询段
 *   同款打码，白名单 mod/act/ownerId/cId 保留）。三路脱敏都在 stringify
 *   成功后的纯文本加工，`<unstringable>`/`<unprintable error>` 占位面
 *   （stringify 自爆路径）与脱敏面正交互不干扰。
 * - **仓库果实链打点选 MaterialProxy.setContent 入口**（issue 给的两个点
 *   择一）：比 FrameTimer.setTimeout 触发处少一跳（FrameTimer 是全场共用
 *   的热点路径，逐帧打点噪音大），且 setContent 入口能直接看到 type/id。
 *   只打农场副本 src/common/view/MaterialProxy.hx（BaseTileItem._material
 *   即它，PlantRenderItem 经 BaseTileItem 用它）；牧场副本 src/mc/view/
 *   common/MaterialProxy.hx 未打（牧场不在本轮真机验收面，见 PR 说明）。
 * - **捕获环境关停 console 镜像**（// issue #213，三选一方向里的「场景态
 *   开关」，选定理由与登记全文在 handbook/architecture/diag-log.md 末条）：
 *   nodeboot --visual（T1 确定性捕获）执行 bundle 前置
 *   window.__openflFarmDiagMirrorOff=true，html5 镜像在此整体早退。为什么
 *   关：镜像在捕获里无人消费（判定只读帧哈希/曲线/请求序列），每事件
 *   stdout I/O 是负载敏感漂移源（lessons 2026-12-06 #181 条）。为什么不
 *   是静默默认：关停只发生在视觉捕获宿主显式置标的环境——浏览器、非
 *   visual nodeboot、web-smoke 镜像照旧；sys/android 的 files/diag 落盘
 *   通道（真机诊断交付本体）与此开关无关、永远开。簿记面（netInFlight/
 *   看门狗）不关——它们与交付形态一致属捕获中立，基线即在「看门狗在、
 *   镜像在」终态录的，砍面越少离基线录制形态越近。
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

	// —— 类别词表（词表成员逐类在常量侧带 issue 注释登记；判读口径清单见
	// handbook/architecture/diag-log.md「行格式与读法」节）——
	public static final CAT_SESSION:String = "session";
	public static final CAT_CRASH:String = "crash";
	public static final CAT_NET:String = "net";
	public static final CAT_ASSET:String = "asset";
	public static final CAT_LIFECYCLE:String = "lifecycle";
	public static final CAT_TRACE:String = "trace";
	// issue #382：触屏手势审计打点（吞灭来源/CLICK 时刻 cursor/手势 down-up
	// 观测）的行类别；判定核在 shim.TouchGestureAuditModel，接线归
	// TouchInputRuntime。// issue #382（原版没有此层——平台胶水）。
	public static final CAT_GESTURE:String = "gesture";
	// issue #383：入场收获提醒（LandPickIcon）审计打点（onDataInitialized
	// 三门闸/showPickIcon 调用与放置结果/get-output 网络轮观测）的行类别；
	// 判定核在 shim.LandPickAuditModel，接线归 implement 阶段在
	// FarmLandsView/FarmLandModel 的汇聚点。// issue #383（原版没有此层
	// ——平台胶水）。
	public static final CAT_LANDPICK:String = "landpick";
	// issue #442：GPU 路弹窗开关动画（shim.PopUpRealMove——快照动画换移动
	// 真窗）每轮一行消费拍数/最长帧/调用到首显延迟的行类别；判定核在
	// shim.PopUpRealMove，接线归 PopUpRealMoveRuntime。// issue #442（原版
	// 没有此层——平台胶水）。
	public static final CAT_POPUPMOVE:String = "popupmove";
	// issue #461：软键盘 episode 诊断（focusIn/focusOut/winResize 尺寸现场 +
	// 恢复触发行）的行类别；判定核在 shim.KeyboardRestoreModel，行渲染单源在
	// shim.KeyboardRestoreLog，接线归 KeyboardRestoreRuntime。// issue #461
	//（原版没有此层——平台胶水）。
	public static final CAT_KEYBOARD:String = "keyboard";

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

	// —— 看门狗常量（implement 补录，裁决进 PR）——
	/** 看门狗扫描周期（openfl Timer，只在真目标拉起）。 */
	public static final WATCHDOG_PERIOD_MS:Int = 5000;
	/** 请求开始后超过这么多毫秒无任何收口 → WARN 一条并摘除（黑屏现场的挂起形态）。 */
	public static final NET_STUCK_WARN_MS:Int = 30 * 1000;
	/** SymbolClass 待绑定超过这么多毫秒未 attach → WARN 一条并摘除（issue「待绑定超 N 秒」）。 */
	public static final ASSET_STALL_WARN_MS:Int = 10 * 1000;

	/**
	 * 行格式化（纯逻辑）：`[<UTC 时间戳>] [<级别>] [<类别>] <消息>`，时间戳
	 * 为 UTC `YYYY-MM-DD HH:MM:SS.mmmZ`。tsMs 为 epoch 毫秒（Float——Int32
	 * 装不下，见类头陷阱）；子毫秒截断；message 原样到行尾（不转义）。
	 */
	public static function formatLine(tsMs:Float, level:String, category:String, message:String):String {
		// Int32 陷阱（类头）：先除后取——Math.floor 直接吃 epoch 毫秒会回绕
		var sec:Int = Math.floor(tsMs / 1000.0);
		var ms:Int = Math.floor(tsMs - sec * 1000.0);
		var d:Date = Date.fromTime(sec * 1000.0);
		return "[" + StringTools.lpad(Std.string(d.getUTCFullYear()), "0", 4)
			+ "-" + two(d.getUTCMonth() + 1) + "-" + two(d.getUTCDate())
			+ " " + two(d.getUTCHours()) + ":" + two(d.getUTCMinutes()) + ":" + two(d.getUTCSeconds())
			+ "." + StringTools.lpad(Std.string(ms), "0", 3) + "Z] "
			+ "[" + level + "] [" + category + "] " + message;
	}

	/**
	 * 请求参数串脱敏（纯逻辑，硬要求）：`k=v&k2=v2` → 非白名单值一律 `***`、
	 * 白名单（mod/act/ownerId/cId，大小写不敏感）值保留、无 `=` 的裸键名
	 * 原样。null/空串透传。URL 表单体同语法，同一入口。
	 */
	public static function sanitizeParams(params:String):String {
		if (params == null) {
			return null;
		}
		if (params == "") {
			return "";
		}
		var out:Array<String> = [];
		for (part in params.split("&")) {
			var eq:Int = part.indexOf("=");
			if (eq == -1) {
				// 裸键名（issue「只记键名」）
				out.push(part);
				continue;
			}
			var key:String = part.substr(0, eq);
			var lower:String = key.toLowerCase();
			if (lower == "mod" || lower == "act" || lower == "ownerid" || lower == "cid") {
				// 白名单整段原样（键名大小写形态随之保留）
				out.push(part);
			} else {
				out.push(key + "=***");
			}
		}
		return out.join("&");
	}

	/**
	 * URL 脱敏（纯逻辑）：只对 `?` 后的查询段做 sanitizeParams，`?` 前的路径
	 * （含绝对 URL 的 scheme/host）原样；无查询/空查询/null 整串透传。
	 */
	public static function sanitizeUrl(url:String):String {
		if (url == null) {
			return null;
		}
		var q:Int = url.indexOf("?");
		if (q == -1) {
			return url;
		}
		return url.substr(0, q + 1) + sanitizeParams(url.substr(q + 1));
	}

	/**
	 * 网络行消息（纯逻辑）：`<脱敏 url> status=<HTTP 状态> ms=<耗时>`，
	 * 失败/超时（error 非 null）追加 ` error=<原因>`（状态未知传 0——openfl
	 * URLLoader 失败事件不带 HTTP 状态）。url 在本函数内部走 sanitizeUrl，
	 * 汇聚点直接传原始 URL 不会带出凭据。
	 */
	public static function netMessage(url:String, status:Int, durationMs:Int, error:String = null):String {
		var msg:String = sanitizeUrl(url) + " status=" + status + " ms=" + durationMs;
		if (error != null) {
			msg += " error=" + error;
		}
		return msg;
	}

	/**
	 * 会话轮转（纯逻辑）：diag/ 下现存文件名清单（含刚建好的当前会话文件）
	 * → 该删的文件名（按名字典序最老的 existing-keepCount 个）。只认
	 * session-*.log 形态的文件，其余文件既不删也不占保留名额；返回序=旧→新；
	 * 数量不超 keepCount 时返回空表；null 输入返回空表。
	 */
	public static function sessionsToPrune(existing:Array<String>, keepCount:Int):Array<String> {
		var sessions:Array<String> = [];
		if (existing != null) {
			for (name in existing) {
				if (name == null) {
					continue;
				}
				if (StringTools.startsWith(name, SESSION_FILE_PREFIX) && StringTools.endsWith(name, SESSION_FILE_SUFFIX)) {
					sessions.push(name);
				}
			}
		}
		if (sessions.length <= keepCount) {
			return [];
		}
		sessions.sort(function(a:String, b:String):Int {
			return a < b ? -1 : (a > b ? 1 : 0);
		});
		return sessions.slice(0, sessions.length - keepCount);
	}

	/**
	 * 大小上限截断（纯逻辑）：现有行 + 新行 → 丢最老行直到总字符数（各
	 * line.length 之和，换行不计）≤ maxChars；新行**永不丢**（单独超限也
	 * 保留它一个——闪退前的最后写入往往就是前因）；不超限原样追加。null
	 * lines 视为空表。
	 */
	public static function appendCapped(lines:Array<String>, newLine:String, maxChars:Int):Array<String> {
		var arr:Array<String> = lines == null ? [] : lines.copy();
		arr.push(newLine);
		var total:Int = 0;
		for (line in arr) {
			total += line == null ? 0 : line.length;
		}
		while (total > maxChars && arr.length > 1) {
			var dropped:String = arr.shift();
			total -= dropped == null ? 0 : dropped.length;
		}
		return arr;
	}

	// ==================================================================
	// 崩溃钩子覆盖面加固（// issue #275；行为契约钉死在
	// test/shim/DiagLogCrashTest.hx——漏斗/词表/两挂点入口的纯逻辑面）。
	// 背景：#274 真机闪退（2026-12-19）异常从 lime ThreadPool 回调
	// → URLLoader → 事件派发链冒出，不经 LoaderInfo.uncaughtErrorEvents
	// 挂点，会话日志零 CAT_CRASH 记录——#184 的崩溃落盘只覆盖了 openfl
	// 事件通道。本节的挂点路径词表 + 汇聚漏斗是全挂点共享的 CAT_CRASH
	// 记录通道；「从哪条链冒出」写进首行括号，读日志时一眼区分覆盖面。
	// ==================================================================

	// —— 挂点路径词表（与 LEVEL_/CAT_ 同位：防各挂点拼写漂移）——
	/** openfl 事件通道：LoaderInfo.uncaughtErrorEvents（Stage.__handleError 派发链——ENTER_FRAME、openfl Timer、Lib.setTimeout 回调）。 */
	public static final HOOK_LOADERINFO:String = "loaderinfo";
	/** lime ThreadPool/native 回调链冒出的异常（不经 Stage.__handleError 的路径——#274 真机闪退链的形态；具体钩子机制 implement 自决+登记）。 */
	public static final HOOK_NATIVE:String = "native";

	// ==================================================================
	// 手势吞灭来源词表（// issue #382）。与 HOOK_ 词表同位同纪律：每条被吞/
	// 被闸 CLICK 的日志行必带一个来源判词，打点侧不许手拼字符串——来源
	// 判词是四候选裁决的主判据面，拼写漂移=判据失效。
	// ==================================================================
	/** 长按吞灭配对（#231 设计内行为：长按出过 Tip 的手势吞灭其配对 CLICK——候选 1，非 bug）。 */
	public static final SWALLOW_LONG_PRESS:String = "long-press";
	/** 武装残留吞灭（#382 候选 2/3：吞灭武装非本手势所置——按下绕过 onDown 清账的机器证据，正确代码里不可达、命中即坐实候选）。 */
	public static final SWALLOW_ARMED_RESIDUE:String = "armed-residue";
	/** 列表内容拖动闸吞灭（#324：拖动收尾吞灭配对 CLICK——旧包无此闸，新包同打）。 */
	public static final SWALLOW_LIST_SCROLL:String = "list-scroll";

	// ==================================================================
	// 入场三门闸吞闸判词词表（// issue #383）。与 SWALLOW_ 词表同位同纪律：
	// entryGates 吞闸行的 gate= 判词是「收获提醒被门吃了」两候选（触屏
	// hitTestPoint 错配 / 野外舞台）的主判据面，打点侧不许手拼字符串——
	// 判定核 shim.LandPickAuditModel 消费，拼写漂移=判据失效。
	// ==================================================================
	/** hitTestPoint 闸吞灭（#383 首要嫌疑：PC 时代「鼠标悬工具层不弹提醒」设计，触屏上 mouseX/Y=最后一次触点、概率性落进 LAYER_TOOLS 命中区——FarmLandsView.hx:746-748）。 */
	public static final GATE_HITTEST:String = "hitTest";
	/** 野外舞台闸吞灭（FarmLandsView.hx:750 的 isInWildStage 同判——野外阶段不弹农场提醒，设计内但须留痕才能与 hitTest 闸区分）。 */
	public static final GATE_WILD:String = "wild";

	/**
	 * 崩溃行消息组装（纯逻辑）：首行 `Uncaught exception (<挂点>): <错误文本>`，
	 * 随后每帧一行 `  at Called from …`（haxe.CallStack 标准渲染逐字——与
	 * hxcpp logcat 的 Called-from 打印同构，两边可对读）。错误文本过
	 * sanitizeUrl（防御纵深与 trace 行同款：异常文本里带凭据查询串的 URL
	 * 形不落盘）；frames null/空表只出首行；本函数是全函数——错误对象的
	 * toString 自爆也不许抛（崩溃处理器不能再崩），退化 `<unprintable error>`。
	 */
	public static function crashLines(hookPath:String, error:Dynamic, frames:Array<haxe.CallStack.StackItem> = null):Array<String> {
		// 全函数契约：Std.string 会调错误对象的 toString 并原样传播自爆
		// （eval 实测），不守护的实现在崩溃处理器里二次崩=现场全丢；退化标记
		// 行好过零记录（#274 的教训：零记录时连「崩在哪条链」都要靠 logcat）
		var lines:Array<String> = [];
		try {
			lines.push("Uncaught exception (" + hookPath + "): " + sanitizeUrl(Std.string(error)));
		} catch (e:Dynamic) {
			lines.push("Uncaught exception (" + hookPath + "): <unprintable error>");
		}
		if (frames != null) {
			for (frame in frames) {
				if (frame == null) {
					// null 帧元素跳过不产行（exceptionStack 各目标形状不一）
					continue;
				}
				var b = new StringBuf();
				b.add("  at Called from ");
				// 帧行用 haxe std 标准渲染器本体（haxe/CallStack.hx itemToString
				// 逐分支——与 hxcpp 顶层 Called-from 打印同构，可对读），不另抄
				// 一份分支逻辑：抄会漂移（私有静态，@:privateAccess 取用）
				@:privateAccess haxe.CallStack.itemToString(b, frame);
				lines.push(b.toString());
			}
		}
		return lines;
	}

	/**
	 * 全挂点共享的 CAT_CRASH 汇聚漏斗：crashLines 的每行经 log(LEVEL_ERROR,
	 * CAT_CRASH, …) 落盘——sys 上 log 的每行 open-write-flush-close 即
	 * 「异常处理器里必须同步 flush」的既有实现，进程死前这几行已在盘上。
	 * 本函数自身绝不抛（崩溃处理器再崩会丢现场/翻倍 pageerror）。
	 */
	public static function reportCrash(hookPath:String, error:Dynamic, frames:Array<haxe.CallStack.StackItem> = null):Void {
		try {
			for (line in crashLines(hookPath, error, frames)) {
				// 必须走与平时日志同一条 log（sys 逐行 open-write-flush-close），
				// 绕过它另起写法就没有同步 flush 保证——#184 的落盘契约只在这条
				// 通道上成立
				log(LEVEL_ERROR, CAT_CRASH, line);
			}
		} catch (e:Dynamic) {
			// crashLines 是全函数、log 的实现（sys 落盘/html5 镜像/eval no-op）
			// 也不抛——理论上不可达；守门是防未来有人在 crashLines 里引入新
			// 抛点时，把挂点宿主（EventDispatcher/lime 派发链）当新的未捕获
			// 异常：真到那步宁可吞也不丢现场
		}
	}

	/** HOOK_LOADERINFO 挂点的入口（栈自采：钩子上下文即异常上下文）。 */
	public static function crashFromLoaderInfo(error:Dynamic):Void {
		reportCrash(HOOK_LOADERINFO, error, currentExceptionStack());
	}

	/** HOOK_NATIVE 挂点的入口（lime ThreadPool/native 回调链；栈自采，钩子拿不到栈时 frames 为空只落首行——有首行远胜零记录）。 */
	public static function crashFromNative(error:Dynamic):Void {
		reportCrash(HOOK_NATIVE, error, currentExceptionStack());
	}

	/**
	 * native 链守门（// issue #275，native 钩子机制本体）：把「我们自己挂在
	 * **无 catch 派发链**（lime Future、haxe.Timer）上的回调」包进 try-catch，
	 * 异常先落 CAT_CRASH 再**原样重抛**——会话日志里有记录，进程死亡路径
	 * 一字不变（#184「只加记录、不 preventDefault」的同款语义）。
	 *
	 * 为什么是这个形状：#274 真机闪退链（lime ThreadPool 回调 → URLLoader →
	 * 事件派发链）全程不经 openfl 事件通道，LoaderInfo 钩子零感知；而 lime
	 * 的 Event/Future 派发都是直调监听器无 catch（lime/_internal/macros/
	 * EventMacro.hx 生成的 dispatch、lime/app/Future.hx onComplete），异常
	 * 顺链冒进 native 主循环、hxcpp 顶层打印 Called-from 后进程死亡。lime/
	 * hxcpp 上游只读（issue 边界），也无从 Haxe 注册 hxcpp 全局异常钩子
	 * ——唯一可包的位置是我们自己注册回调的那一端。守门点清单与覆盖面
	 * 边界写死在 handbook/architecture/diag-log.md「崩溃钩子覆盖面」。
	 */
	public static function guardNative(fn:Void->Void):Void {
		try {
			fn();
		} catch (e:Dynamic) {
			crashFromNative(e);
			// 原样重抛：不吞（吞了游戏会带伤继续跑，行为就变了）；hxcpp 对
			// Exception 对象的重抛保留原始栈，logcat 顶帧不漂
			throw e;
		}
	}

	/**
	 * 现场栈自采（两挂点入口共用）：catch 动态域内 exceptionStack() 给当前
	 * 异常的栈；采不到（平台不支持/钩子拿不到栈）退化 null——只落首行，
	 * 有首行远胜零记录。自身不许抛（漏斗入口契约）。
	 */
	private static function currentExceptionStack():Array<haxe.CallStack.StackItem> {
		try {
			return haxe.CallStack.exceptionStack();
		} catch (e:Dynamic) {
			return null;
		}
	}

	// ==================================================================
	// I/O 面（implement 阶段补；issue #184 明确不进单测——单测只钉上面的
	// 纯逻辑。设计/裁决见类头「implement 补录」）
	// ==================================================================

	// eval（单测）整体关停：不落盘、不镜像 console、不建 Map/Timer 副作用。
	// eval 上 #if sys 为真（容器实测），所以 sys 判一律带 !eval。
#if eval
	private static final ioOn:Bool = false;
#else
	private static final ioOn:Bool = true;
#end

	/** install 幂等标记（Main 构造唯一调用点）。 */
	private static var installed:Bool = false;

	/** debug 级打点开关（裁决：默认开，见类头补录）。 */
	public static var debugEnabled:Bool = true;

	/** sys 会话文件可写标志：打开/写失败即置 false，诊断日志绝不拖死游戏。 */
	private static var sinkAlive:Bool = false;

	/** 进行中的网络请求：键=loader 实例（翻译类不加字段），值=url/起点/已收到的状态。 */
	private static var netInFlight:Map<Dynamic, {url:String, t0:Int, status:Int}> = new Map<Dynamic, {url:String, t0:Int, status:Int}>();

	/** SymbolClass 待绑符号：键=<libraryId>:<symbolName>，值=入队毫秒。 */
	private static var pendingAssets:Map<String, Int> = new Map();

	/** 看门狗（拉起见 armWatchdog；netBegin/assetPending 首次调用时）。 */
	private static var watchdog:openfl.utils.Timer = null;

	/**
	 * 启动最早处接线（Main 构造第一行）：会话文件 + 轮转（sys）、trace
	 * 钩子、crash 钩子、会话头。幂等。
	 */
	public static function install():Void {
		if (installed) {
			return;
		}
		installed = true;
#if eval
		// eval：I/O 面不进单测（类头），到此为止
#else
		#if (sys && !eval)
		openSession();
		#end
		hookTrace();
		hookCrashes();
		writeSessionHeader();
#end
	}

	/**
	 * 写一条日志行。mirror=false 供 trace 钩子用（原 haxe.Log.trace 的输出
	 * 已经打过一遍 console，再镜像就翻倍）——sys 上无差别（mirror 只影响
	 * html5 的 console 镜像）。
	 */
	public static function log(level:String, category:String, message:String, mirror:Bool = true):Void {
		if (!ioOn) {
			return;
		}
#if html5
		// 确定性捕获环境（nodeboot --visual，T1 场景驱动）里 console 镜像整体
		// 关停（// issue #213，裁决登记见类头「implement 补录」末条）：镜像
		// 输出在捕获里无人消费（判定只读帧哈希/曲线/请求序列，stdout 的
		// DiagLog 行不进任何判定面），而每事件 stdout 的真实 I/O 耗时是
		// 负载敏感漂移源（lessons 2026-12-06 #181 条：on 态六场景全红、
		// CPU 负载下 fresh 变值）。早退在 formatLine 之前——格式化的
		// 字符串/Date 成本一并消掉。sys（android 真机 files/diag 落盘通道）
		// 不在此分支，逐字不受影响；浏览器与非 visual nodeboot 无关停标记，
		// 镜像照旧。
		if (mirrorSuppressed()) {
			return;
		}
#end
		var line:String = formatLine(Date.now().getTime(), level, category, message);
#if (sys && !eval)
		writeLine(line);
#elseif html5
		// html5：镜像 console（issue A 节「只多输出」）。一律 console.log——
		// console.error 任一条即 web-smoke FAIL（harness/smoke.mjs 按
		// m.type()=="error" 收）
		if (mirror) {
			js.Browser.console.log(line);
		}
#end
	}

	/** debug 级捷径（开关见 debugEnabled）。 */
	public static function debug(category:String, message:String):Void {
		if (!debugEnabled) {
			return;
		}
		log(LEVEL_DEBUG, category, message);
	}

	/**
	 * html5 console 镜像是否被捕获环境关停（// issue #213）：nodeboot --visual
	 * 在执行游戏 bundle 前把 window.__openflFarmDiagMirrorOff 置 true
	 * （过桥惯例同 LoadForensics 的 __scenarioSwallowLib/Harness 的导出位，
	 * bundle 闭包里读不到 process.env）。逐次读取不缓存——值在 bundle 执行
	 * 前已由宿主写好，且保留运行时排障翻面（置 false 即恢复镜像）的可能；
	 * 单次读取是一次对象属性命中，成本可忽略。非 html5 恒 false（编译期
	 * 消掉），sys 落盘通道永远不受此开关影响。
	 */
	private static function mirrorSuppressed():Bool {
#if html5
		return Reflect.field(js.Browser.window, "__openflFarmDiagMirrorOff") == true;
#else
		return false;
#end
	}

	// —— 网络（issue「记什么」：每个 CGI 的 mod/act、HTTP 状态、耗时、失败与超时）——

	/** 请求发出（汇聚点：HttpRequest.send / HttpOperation.send / LoadManager.loadItem 的文本分支）。 */
	public static function netBegin(loader:Dynamic, url:String):Void {
		if (!ioOn) {
			return;
		}
		armWatchdog();
		netInFlight.set(loader, {url: url, t0: shim.As3.getTimer(), status: 0});
	}

	/** HTTPStatusEvent 收到时记状态（完成/失败行里带出；收不到时完成=200、失败=0）。 */
	public static function netStatus(loader:Dynamic, status:Int):Void {
		if (!ioOn) {
			return;
		}
		var entry:{url:String, t0:Int, status:Int} = netInFlight.get(loader);
		if (entry != null) {
			entry.status = status;
		}
	}

	/**
	 * 请求收口（汇聚点：各完成/错误/超时回调）。error 用短标签（ioError/
	 * securityError/timeout/stuck-no-callback）——服务器 404 页那类长 HTML
	 * 错误文本不进日志（游戏自己的 FAULT 通道里还有原文）。首收口生效。
	 */
	public static function netEnd(loader:Dynamic, error:String = null):Void {
		if (!ioOn) {
			return;
		}
		var entry:{url:String, t0:Int, status:Int} = netInFlight.get(loader);
		if (entry == null) {
			return;
		}
		netInFlight.remove(loader);
		var status:Int = entry.status != 0 ? entry.status : (error == null ? 200 : 0);
		var level:String = (error != null || status >= 400) ? LEVEL_WARN : LEVEL_INFO;
		log(level, CAT_NET, netMessage(entry.url, status, shim.As3.getTimer() - entry.t0, error));
	}

	// —— 素材（SymbolClass 接线；issue「记什么」：requestClass/库加载失败/待绑超时）——

	/** bind 走 pending 队列（库还没拉起）时入表 + DEBUG 行。 */
	public static function assetPending(libraryId:String, symbolName:String):Void {
		if (!ioOn) {
			return;
		}
		armWatchdog();
		pendingAssets.set(libraryId + ":" + symbolName, shim.As3.getTimer());
		debug(CAT_ASSET, "SymbolClass pending " + libraryId + ":" + symbolName);
	}

	/** attach 已尝试（成不成功都不再算「待绑」）——摘表。 */
	public static function assetAttach(libraryId:String, symbolName:String):Void {
		if (!ioOn) {
			return;
		}
		pendingAssets.remove(libraryId + ":" + symbolName);
	}

	/** 库拉起完成：该库全部待绑摘表 + DEBUG 行。 */
	public static function assetLibraryLoaded(libraryId:String):Void {
		if (!ioOn) {
			return;
		}
		clearPendingOfLibrary(libraryId);
		debug(CAT_ASSET, "SymbolClass library loaded " + libraryId);
	}

	/**
	 * 库拉起失败：该库全部待绑摘表 + WARN 行（按原版「类不存在」处理、留痕
	 * 不抛——shim/SymbolClass onError）。
	 *
	 * // issue #355：本入口**不设 ioOn 闸**（崩溃漏斗 reportCrash 同款裁决）：
	 * 库加载失败 WARN 行是真机黑屏现场的关键留痕，不该被 eval 的单测关停闸
	 * 掉。关停闸要保的「eval 零副作用」逐项仍成立：log 本就是 no-op（或被
	 * 捕获缝 DiagLogCapture 换装成纯记录）、clearPendingOfLibrary 的唯一入表
	 * 方 assetPending 仍带闸（Map 恒空，空表迭代零效果）、本函数不碰 Timer。
	 */
	public static function assetLibraryFailed(libraryId:String, err:Dynamic):Void {
		clearPendingOfLibrary(libraryId);
		// #355：Std.string 会调 err 的 toString 且异常原样传播（#303 hookTrace
		// 同族缺口；err 来自 openfl/lime 加载链，风险低于任意游戏对象的 trace
		// 面但同形）——守护只罩自写面：自爆记占位（#303 先例文案）+ 照常落行，
		// 日志行不许丢（诊断工具自己在故障对象上丢日志 = 诊断失明）；err 只读
		// 不写、无穿透通道，加载链若自己对 err 有 throw 路径那是它的行为，不吞
		// （原始异常语义不动）。
		var errText:String;
		try {
			// #406：err 文本过 sanitizeUrl（防御纵深第三路——trace 转录行 #184
			// 与 crashLines 首行 #275 同通道已脱敏，err 曾是唯一漏网面；#378
			// 判定 PR #376 follow-up）。脱敏在 stringify 成功后的纯文本加工：
			// sanitizeUrl 是全函数只吃 String（null/无 `?`/空查询逐字透传，
			// src/shim/DiagLog.hx sanitizeUrl 契约），不引入新抛点，不稀释
			// #355 的 `<unstringable>` 占位面——占位文案无 `?` 本就逐字透传，
			// 且占位赋值在 catch 分支里根本不进本加工。lime/openfl 加载链 err
			// 通常只含本地库路径（无 `?` 零影响），但 err 文本若带凭据查询串
			// 的 URL 形即成漏网通道——与两通道同款规则：`?` 后非白名单键值
			// 打码、白名单 mod/act/ownerId/cId 保留。
			errText = sanitizeUrl(Std.string(err));
		} catch (e:Dynamic) {
			errText = "<unstringable>";
		}
		try {
			log(LEVEL_WARN, CAT_ASSET, "SymbolClass library load failed " + libraryId + " (" + errText + ")");
		} catch (e2:Dynamic) {
			// 落行通道自身也不许让异常逃出打点入口（log 的实现不抛是设计前提，
			// 此层防未来回归——#303 hookTrace 落行同款）；调用处（SymbolClass
			// onError 的 guardNative）本来只想留一行痕，不许收到诊断层制造的异常
		}
	}

	private static function clearPendingOfLibrary(libraryId:String):Void {
		var prefix:String = libraryId + ":";
		for (key in pendingAssets.keys()) {
			if (StringTools.startsWith(key, prefix)) {
				pendingAssets.remove(key);
			}
		}
	}

	// —— 看门狗（网络挂起 + 素材待绑，拉起后每 WATCHDOG_PERIOD_MS 扫一次）——

	private static function armWatchdog():Void {
		if (!ioOn || watchdog != null) {
			return;
		}
		try {
			watchdog = new openfl.utils.Timer(WATCHDOG_PERIOD_MS);
			watchdog.addEventListener(openfl.events.TimerEvent.TIMER, onWatchdogTick);
			watchdog.start();
		} catch (e:Dynamic) {
			// 拉不起看门狗（如无事件循环的目标）：诊断面降级为「有收口才记」，不致命
			watchdog = null;
		}
	}

	private static function onWatchdogTick(e:openfl.events.TimerEvent):Void {
		if (!ioOn) {
			return;
		}
		var nowClock:Int = shim.As3.getTimer();
		// 网络挂起面：发出后 NET_STUCK_WARN_MS 毫秒无任何收口（黑屏现场的
		// 「最后一个请求没有回音」，仅靠完成/错误回调看不到）
		var stuck:Array<Dynamic> = [];
		for (loader in netInFlight.keys()) {
			var entry:{url:String, t0:Int, status:Int} = netInFlight.get(loader);
			if (entry != null && nowClock - entry.t0 > NET_STUCK_WARN_MS) {
				stuck.push(loader);
			}
		}
		for (loader in stuck) {
			var entry:{url:String, t0:Int, status:Int} = netInFlight.get(loader);
			netInFlight.remove(loader);
			if (entry != null) {
				log(LEVEL_WARN, CAT_NET, netMessage(entry.url, 0, nowClock - entry.t0, "stuck-no-callback"));
			}
		}
		// 素材待绑面（issue「SymbolClass 待绑定超 N 秒未 attach」）：报一次摘除
		var stalled:Array<String> = [];
		for (key in pendingAssets.keys()) {
			if (nowClock - pendingAssets.get(key) > ASSET_STALL_WARN_MS) {
				stalled.push(key);
			}
		}
		for (key in stalled) {
			pendingAssets.remove(key);
			log(LEVEL_WARN, CAT_ASSET, "SymbolClass pendingStall " + key + " (no attach in " + ASSET_STALL_WARN_MS + "ms)");
		}
	}

	// —— trace 钩子（issue：替换 haxe.Log.trace 转进本类，保留原输出）——

	private static function hookTrace():Void {
		var orig:Dynamic = haxe.Log.trace;
		haxe.Log.trace = function(v:Dynamic, ?pos:haxe.PosInfos):Void {
			var where:String = pos == null ? "" : " @" + pos.fileName + ":" + pos.lineNumber;
			// #303：转录落行先于 orig 且守护只罩自写面——Std.string 会调实例
			// toString 且异常传播（eval 实证，与 crashLines 同族）。不守护时
			// 敌意对象 trace 会从我们的钩子里逃出（调用者本来只想打个日志，
			// 却收到诊断层制造的异常），且该行日志丢失——诊断工具自己在故障
			// 对象上丢日志 = 诊断失明。守护两条规则：
			// 1. 落行必须先于穿透：orig 的原版通道对敌意 toString 本来就会抛
			//    （它也走 Std.string 形 stringify），真机上这类对象的 trace
			//    在原通道必炸——若落行排在 orig 之后，占位行就是永远到不了的
			//    死代码；
			// 2. orig(v, pos) 本体不吞不包（原输出原样保留，原样穿透）——吞掉
			//    原通道的异常反而改行为。异常是否来自敌意 toString 不影响穿透
			//    语义：钩子的守护只许罩自写面，不许波及原通道。
			var text:String = null;
			try {
				text = sanitizeUrl(Std.string(v));
			} catch (e:Dynamic) {
				// 占位（issue #303 示例文案，PR 说明登记）：toString 自爆的
				// 对象也要落行——有占位行远胜零记录（#274 同族教训）
				text = "<unstringable>";
			}
			try {
				// 防御纵深（类头补录）：trace 文本与网络行同一脱敏通道——带凭据
				// 查询串的 URL 形文本不会漏进日志；无 `?` 的句子零影响
				log(LEVEL_INFO, CAT_TRACE, text + where, false);
			} catch (e2:Dynamic) {
				// 诊断层的落行自身绝不能让异常逃出钩子（log 的实现不抛是
				// 设计前提，此catch防未来回归）；丢了占位行也不再补——重试
				// 一个刚抛过的通道没有胜算，orig 必须无条件到达
			}
			// 原输出原样保留（html5 console / cpp stdout→logcat 都还是原通道）
			orig(v, pos);
		};
	}

	// —— crash 钩子（类头补录：LoaderInfo.uncaughtErrorEvents + 保留重抛）——

	private static function hookCrashes():Void {
		// CatchError.hx 同款守门（宿主缺属性时静默早退）。openfl 9.5.2 上
		// LoaderInfo.create 里建了物理字段（openfl/display/LoaderInfo.hx:408），
		// 此钩子真实生效；Stage.__handleError 派发后照旧重抛，崩溃语义不变
		var li:openfl.display.LoaderInfo = openfl.Lib.current.loaderInfo;
		if (li == null) {
			return;
		}
		if (!shim.As3.hasProp(li, "uncaughtErrorEvents")) {
			return;
		}
		li.uncaughtErrorEvents.addEventListener(openfl.events.UncaughtErrorEvent.UNCAUGHT_ERROR, onUncaughtError);
	}

	private static function onUncaughtError(e:openfl.events.UncaughtErrorEvent):Void {
		try {
			// #275：改经 crashFromLoaderInfo 汇聚漏斗——首行带 (loaderinfo)
			// 挂点路径（读日志一眼区分覆盖面）、帧行用 CallStack 标准渲染
			// （与 hxcpp logcat 的 Called-from 同构可对读）。记录语义照旧
			// #184：只加记录、不 preventDefault，openfl Stage.__handleError
			// 照旧重抛、进程死亡路径一字不变
			crashFromLoaderInfo(e.error);
		} catch (e2:Dynamic) {
			// 崩溃处理器自身绝不能再抛（EventDispatcher 会把它当新的未捕获
			// 异常 → html5 pageerror 翻倍、web-smoke 误伤）
		}
	}

	// —— 会话头（issue：构建 sha/时间、目标、机型/系统、后端基址）——

	private static function writeSessionHeader():Void {
		log(LEVEL_INFO, CAT_SESSION,
			"start target=" + targetName() + " sha=" + DiagBuild.sha() + " build=" + DiagBuild.stamp());
		var deviceModel:String = "";
		var osVersion:String = "";
#if (sys && !eval)
		// lime 的设备读取：eval 上 lime_cffi 缺位必炸，所以只在真 sys 目标读
		try {
			deviceModel = lime.system.System.deviceModel;
			osVersion = lime.system.System.platformName + " " + lime.system.System.platformVersion;
		} catch (e:Dynamic) {}
#end
		log(LEVEL_INFO, CAT_SESSION,
			"device=" + (deviceModel == "" ? "unknown" : deviceModel)
			+ " os=" + (osVersion == "" ? "unknown" : osVersion));
#if android
		// install 在 Main 构造、FlashVars.inject 之前：flashvar farm_backend 的
		// 覆盖面此刻还读不到，这里记默认基址的真话；覆盖生效后的实际地址会
		// 显在每条网络行的改写后 URL 里（AndroidHttpRequest.rebaseFromSettings）
		log(LEVEL_INFO, CAT_SESSION,
			"backend=" + AndroidBackend.rebase(AndroidBackend.resolveBase(null), "mync.php"));
#elseif linux
		// cpp linux 冒烟（tools/cpp-boot-smoke.sh）的基址来自 QFARM_BASE_URL
		var envBase:String = SwfUrlBase.envBaseUrl();
		log(LEVEL_INFO, CAT_SESSION, "backend=" + (envBase == null ? "unset (QFARM_BASE_URL)" : envBase));
#end
	}

	private static function targetName():String {
#if html5
		return "html5";
#elseif android
		return "android";
#elseif linux
		return "linux-cpp";
#elseif cpp
		return "cpp";
#else
		return "other";
#end
	}

	// —— sys 落盘（eval/html5 不编译；见类头「落盘」）——

#if (sys && !eval)
	/** 会话文件全路径（openSession 后非空）。 */
	private static var sessionPath:String = null;

	/** 已落盘行的内存镜像（appendCapped 的输入，512K 量级）。 */
	private static var sessionLines:Array<String> = [];

	/** 建会话文件 + 轮转。任何失败 → sinkAlive=false，游戏照跑。 */
	private static function openSession():Void {
		try {
			var baseDir:String = lime.system.System.applicationStorageDirectory;
			if (baseDir == null) {
				return;
			}
			if (!StringTools.endsWith(baseDir, "/")) {
				baseDir += "/";
			}
			var dir:String = baseDir + DIAG_DIR_NAME + "/";
			sys.FileSystem.createDirectory(dir);
			// 定宽 id（UTC——与行时间戳同一时区，字典序==时间序）：YYYYMMDD-HHMMSS-mmm。
			// 毫秒没有 Date 取值器（Haxe Date 无 getUTCMilliseconds，cpp typer 红），
			// 与 formatLine 同法从时间戳残差推
			var nowMs:Float = Date.now().getTime();
			var sec:Int = Math.floor(nowMs / 1000.0);
			var ms:Int = Math.floor(nowMs - sec * 1000.0);
			var now:Date = Date.fromTime(sec * 1000.0);
			var id:String = StringTools.lpad(Std.string(now.getUTCFullYear()), "0", 4)
				+ two(now.getUTCMonth() + 1) + two(now.getUTCDate()) + "-"
				+ two(now.getUTCHours()) + two(now.getUTCMinutes()) + two(now.getUTCSeconds())
				+ "-" + StringTools.lpad(Std.string(ms), "0", 3);
			sessionPath = dir + SESSION_FILE_PREFIX + id + SESSION_FILE_SUFFIX;
			var touch:sys.io.FileOutput = sys.io.File.write(sessionPath);
			touch.close();
			// 轮转契约：existing 含刚建的当前会话——先建后清
			for (old in sessionsToPrune(sys.FileSystem.readDirectory(dir), SESSIONS_KEPT)) {
				sys.FileSystem.deleteFile(dir + old);
			}
			sinkAlive = true;
		} catch (e:Dynamic) {
			sinkAlive = false;
		}
	}

	/**
	 * 写一行：每条 open→write→flush→close 一个完整落盘动作——闪退后最后几
	 * 行必然已在盘上（issue「每条立即 flush」的等价实现，比持有句柄更皮实）。
	 * 触顶丢行时（appendCapped 砍了旧行）整文件重写为裁剪后的镜像。
	 */
	private static function writeLine(line:String):Void {
		if (!sinkAlive) {
			return;
		}
		try {
			var kept:Array<String> = appendCapped(sessionLines, line, MAX_SESSION_CHARS);
			if (kept.length == sessionLines.length + 1) {
				var out:sys.io.FileOutput = sys.io.File.append(sessionPath);
				out.writeString(line + "\n");
				out.flush();
				out.close();
			} else {
				var out:sys.io.FileOutput = sys.io.File.write(sessionPath);
				for (keptLine in kept) {
					out.writeString(keptLine + "\n");
				}
				out.flush();
				out.close();
			}
			sessionLines = kept;
		} catch (e:Dynamic) {
			sinkAlive = false;
		}
	}
#end

	// formatLine/openSession 共用的两位零填充
	private static function two(v:Int):String {
		return StringTools.lpad(Std.string(v), "0", 2);
	}
}
