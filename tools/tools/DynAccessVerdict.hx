package tools;

/**
 * issue #182 类型感知机器门——typed AST 扫 Dynamic 写 / Reflect.field 访问
 * openfl 存取器属性（hxcpp 真机闪退族，#177/#178 收口）的判据纯逻辑
 * （write-tests 阶段为 stub，契约由 test/tools/DynAccessVerdictTest.hx
 * 钉死，implement 原地填充）。
 *
 * 为什么存在：#177（AddMoneyFloating ctor 的 `addValue.width = 100`，接收者
 * Dynamic——hxcpp Dynamic 字段写不走 setter，抛 Invalid field:width 真机
 * 闪退）与 #178（Container.drawBackGround 的 `Reflect.field(this.content,
 * "graphics")`——hxcpp Reflect.field 不调 getter 恒 null，下一行空引用）同属
 * 一族：在 hxcpp 上经 Dynamic 访问 openfl 存取器属性。html5 上两者都不炸
 * （openfl 只在 #if openfljs 下给原型装 JS 存取器，openfl 9.5.2
 * display/DisplayObject.hx:1031-1033、text/TextField.hx:732-734），eval 单测、
 * html5 构建、web-smoke 全绿、唯有真机现形，每轮复现超 15 分钟且要所有者
 * 亲自上手。既有防线三层全漏：CLAUDE.md 的「禁止 Dynamic 接收者字段裸写」
 * 靠自觉（#9 写飘字代码时规矩已在，照样写出）；tools/scan_dyn_writes.py 是
 * 无类型正则（强类型接收者也报、全仓 706 条命中淹没真问题，且只扫写不扫
 * 读——#178 的 Reflect.field 读不在视野）；tools/scan_cpp_typer.sh 只抓
 * typer 错误（Dynamic 访问在类型层怎么编都合法）。本门把规矩机械化成带
 * 类型信息的差集门（根因定式第 4 步「机器门收口」，// issue #182）。
 *
 * 交付形态三层（handbook/architecture/test-tree-gates.md「判式单源」同形）：
 * - 判式（本类，纯逻辑）：DYN-ACCESS 扫描行解析、基线键、差集判定、首跑
 *   登记、注入自检恰等判据、基线 JSON 形状。不读文件、不起进程、不碰
 *   openfl 类型（宏半边的职责不进本类）。
 * - 扫描器（implement，宏半边）：复用 tools/tools/CppTyperPlan.hx 行变换
 *   的 cpp typer 全量 include 配置（classPaths 限 ['src']），同一次 typer
 *   运行挂 --macro，Context.onAfterTyping 遍历 src 下所有模块的 TypedExpr：
 *   写面 TBinop(OpAssign/OpAssignOp, TField(_, FDynamic(name)), _)、读面
 *   Reflect.field(_, "常量串") 与 Reflect.setField(_, "常量串", _) 调用；
 *   命中判据 name ∈ openfl 存取器属性名集合——集合由宏从 openfl 的类型
 *   机械导出（openfl.display.* / openfl.text.* 显示对象相关类里 read 或
 *   write 为 AccCall 的 FVar 字段名），不手写清单，判式模块不持名单。
 *   强类型接收者的访问天然不命中（FInstance 不是 FDynamic——scan_dyn_
 *   writes 的误报问题就此消掉）。宏每命中按 HIT_PREFIX 格式打一行 stdout。
 * - 入口壳（implement）：tools/scan_dyn_access.sh，退出码照 scan_cpp_typer.sh
 *   约定 0 干净 / 1 命中 / 2 环境错。
 *
 * 契约（// issue #182；争议点裁决登记见下）：
 * 1. parseHits(scanOutput)：typer 运行的捕获文本 → 命中清单。只认 trim 后
 *    行首为 HIT_PREFIX 的行（尾随空白/CR 不进末段），行体
 *    `<file>|<line>|<fn>|<kind>|<prop>` 恰 5 段（含前缀共 6 段）；段内不得
 *    再含竖线；file/fn/kind/prop 非空、line 为 ≥1 整数（宏自己的输出通道，
 *    坏行＝通道损坏，必须抛、不静默跳过——丢命中＝假绿）。非前缀行（typer
 *    错误定位行、Build.xml 回显、hxcpp 未装尾巴两常量）一律不计。输出序＝
 *    文本序，不去重不排序（多重集：同键两条命中各算各的）。
 * 2. hitKey(hit)：命中 → 基线键 `file|fn|kind|prop` 四段竖线拼接。**行号
 *    不进键**——对行号漂移稳健（issue 原文）。段内含 | 必须抛：键段静默吞
 *    竖线会让两个组并成一键、计数串台互相掩护。fn 与 kind 是键段：同函数
 *    裸写与 Reflect 读同名属性是两个面（#177 与 #178），跨函数同属性互不
 *    混账。
 * 3. 计数不进键、进基线条目值（issue 原文「键要对行号漂移稳健，例如 文件 +
 *    外层函数 + 属性名 + 计数」的计数放值位——裁决登记）：基线形状
 *    `{键: 登记计数}`。同键当前出现数**超过**登记数＝基线外命中——余量按
 *    行序计（组内按行升序，前 N 条算登记覆盖、余者红：哪条算「存量」不可
 *    知，规则必须与喂入序无关、跨运行确定）。
 * 4. judge(hits, baselineJson)：差集判定。出现基线外命中 → pass=false，
 *    newHits 按 (file, line, kind, prop) 升序（报告跨运行稳定，人工核对与
 *    脚本对账都靠它）；基线登记数 > 当前出现数（含整键消失 currentCount=0）
 *    → stale「可摘」提示（键升序），**不报红**——修掉存量命中不该被本门
 *    拦住（tools/swf-code-baseline.json 登记账形态）。基线 JSON 语法坏在
 *    判据入口必须抛（不静默当空基线——全量假红/假绿，BaselineFile 先例）。
 * 5. register(hits)：首跑登记面——命中清单按键分组计数 → 基线文档
 *    （comment ""，由壳侧补登记账说明）。登记产物 stringify→parse 往返
 *    稳定；登记后同一清单即判绿（首跑→差集为空的根基）。
 * 6. parseBaseline/stringifyBaseline：tools/dyn-access-baseline.json 的形状
 *    `{"_comment":…,"entries":{键: 计数}}`。parse：_comment 缺省 ""、entries
 *    缺省空（首跑前/全摘后形态合法——差集全红没有静默面）、JSON 语法坏抛
 *    消息含 "JSON" 的 haxe.Exception、顶层非对象/entries 非对象/计数非
 *    ≥1 整数一律抛；stringify：_comment 在前、entries 键升序、紧凑无空白
 *    （再生成不产生假 diff，BaselineFile 先例）。
 * 7. selfCheck(actual, expected)：注入自检恰等判据——两清单按
 *    (file,line,fn,kind,prop) 多重集**恰等**才 pass（顺序无关）。缺红样本
 *    （门没牙）与多命中（绿样本误伤——`cast(addValue, TextField).width =
 *    100` 是强类型 FInstance 写，不该进扫描面）都红。自检样本放扫描器自己
 *    的 fixture 目录（建议 tools/fixtures/dyn-access/：#177/#178 修复前
 *    原形两个红样本 + 一个绿样本），不进 src（issue 原文）。
 *
 * 边界登记（不纳入本门红面的，issue 原文 + agent 裁决）：
 * - Dynamic **读**存取器（`d.width` 右值位）：hxcpp 行为仓内**尚无实证**
 *    （#177 栈只证明了写——AddExpFloating.hx:33 的读与写同一行；#178 证明
 *    的是 Reflect.field 读）——**未实证、未纳入**：宏不发射 dynRead 命中。
 *    仓内已知 dynRead 候选（AddExpFloating 的 `addValue.text`、TabBar.hx
 *    tabClick 的 `param1.target.name`）等真机实证后再扩面；届时只动宏半边
 *    加发射，判式无需改——kind 对判式是不透明键段。
 * - 非存取器名的 Dynamic 写（如 tipText，openfl 没这个属性）：hxcpp 同样
 *    抛 Invalid field，但名字级无法区分「素材剪辑」与「协议匿名对象」（后者
 *    cpp 上写任意字段合法），不纳入本门——scan_dyn_writes.py 保留不删、
 *    仍作 triage 线索（issue 原文边界）。
 * - fn（外层函数名）的取值由宏侧定（函数名/方法名/字段初始化位的归属名，
 *    非空），判式不解释只入键。
 *
 * implement 接线注意：typer 未过全量（有 typer 错误、include 没走完）时
 * **不得**进 judge——部分树的命中缺失会把存量键全数推成 stale、剩半棵树的
 * 差集假象；壳侧先过 CppTyperVerdict 的尾巴判据（typer 已过全量的形状面）
 * 再判差集，尾巴不在＝环境错退 2。
 */
class DynAccessVerdict {
	/** 宏半边每命中一行的行首前缀（判式单源：宏打印与文本解析共用）。 */
	static public final HIT_PREFIX:String = "DYN-ACCESS|";

	/** typer 运行捕获文本 → 命中清单（契约见类头 1）。 */
	static public function parseHits(scanOutput:String):Array<DynAccessHit> {
		throw "not implemented";
	}

	/** 命中 → 基线键 file|fn|kind|prop（契约见类头 2）。 */
	static public function hitKey(hit:DynAccessHit):String {
		throw "not implemented";
	}

	/** 差集判定（契约见类头 3/4）。baselineJson 为基线文件内容原样。 */
	static public function judge(hits:Array<DynAccessHit>, baselineJson:String):DynAccessJudgement {
		throw "not implemented";
	}

	/** 首跑登记：命中清单 → 基线文档（契约见类头 5）。 */
	static public function register(hits:Array<DynAccessHit>):DynAccessBaseline {
		throw "not implemented";
	}

	/** 基线 JSON → 文档（契约见类头 6）。 */
	static public function parseBaseline(json:String):DynAccessBaseline {
		throw "not implemented";
	}

	/** 文档 → 确定性紧凑 JSON（契约见类头 6）。 */
	static public function stringifyBaseline(doc:DynAccessBaseline):String {
		throw "not implemented";
	}

	/** 注入自检恰等判据（契约见类头 7）。 */
	static public function selfCheck(actual:Array<DynAccessHit>, expected:Array<DynAccessHit>):DynAccessSelfCheck {
		throw "not implemented";
	}
}

/** 一条命中：宏半边扫描面的记录（DYN-ACCESS 行的解析结果）。 */
typedef DynAccessHit = {
	/** 仓库相对路径，正斜杠形态（如 src/common/view/floating/AddMoneyFloating.hx）。 */
	var file:String;
	/** 1 基行号。报告定位用；不进基线键（行号漂移稳健）。 */
	var line:Int;
	/** 外层函数名（宏侧定的归属名，非空；判式不解释，只入键）。 */
	var fn:String;
	/** 命中面别。当前发射集 dynWrite/reflectGet/reflectSet（见类头边界节）。 */
	var kind:String;
	/** openfl 存取器属性名（width/graphics/…——名单在宏半边机械导出）。 */
	var prop:String;
};

/** 基线文档（tools/dyn-access-baseline.json 的解析形）。 */
typedef DynAccessBaseline = {
	/** 顶层 _comment 原样（登记账说明；缺省 ""）。 */
	var comment:String;
	/** 基线键 → 登记计数（键为 hitKey 产物；计数 ≥ 1）。 */
	var entries:Map<String, Int>;
};

/** judge 的差集判定结果。 */
typedef DynAccessJudgement = {
	/** 无基线外命中（壳侧据此 exit 0；stale 只提示不报红）。 */
	var pass:Bool;
	/** 基线外命中，(file, line, kind, prop) 升序（壳侧打印 file:line 并 exit 1）。 */
	var newHits:Array<DynAccessHit>;
	/** 可摘提示，键升序（登记数 > 当前数，含整键消失 currentCount=0）。 */
	var stale:Array<DynAccessStale>;
};

/** 一条可摘提示（基线登记数与当前出现数的对账）。 */
typedef DynAccessStale = {
	var key:String;
	/** 基线登记计数。 */
	var baselineCount:Int;
	/** 当前扫描出现数（0 = 整键消失）。 */
	var currentCount:Int;
};

/** selfCheck 的自检判定结果。 */
typedef DynAccessSelfCheck = {
	/** actual 与 expected 按 (file,line,fn,kind,prop) 多重集恰等。 */
	var pass:Bool;
	/** expected 有、actual 没扫出的（红样本没红＝门没牙）。 */
	var missing:Array<DynAccessHit>;
	/** actual 多出的（绿样本命中＝门误伤）。 */
	var extra:Array<DynAccessHit>;
};
