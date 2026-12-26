package shim;

/**
 * shim.LandPickAuditModel —— 入场收获提醒（LandPickIcon 可摘星标）的纯
 * 判定核（// issue #383 write-tests 阶段立契约，implement 原地填实；接线
 * 归 FarmLandsView/FarmLandModel 的汇聚点，本类只产日志行三元组，不落盘、
 * 不碰显示对象、不读真实时间——TouchGestureAuditModel 同款纪律）。
 *
 * 为什么存在（issue #383 现象）：所有者真机反馈「入场成熟地块的可收获
 * 标记有时不显示/显示很慢，刷新后才出」（旧包 2026-12-25）。三个候选
 * 机制静态排查互斥不可裁决，需要真机会话日志的判据面：
 *  1. hitTestPoint 闸触屏错配（首要嫌疑）：FarmLandsView.hx:746-748 的
 *     LAYER_TOOLS.hitTestPoint(mouseX, mouseY) 是 PC 时代「鼠标正悬工具
 *     层就别弹提醒」的设计；触屏上 mouseX/mouseY＝最后一次触点，入场
 *     时刻取决于用户最后一次触摸落点，落进工具层命中区即静默吞掉。
 *     PC 上几乎不中（鼠标常在场景中部），触屏概率性命中——「有时不显
 *     示」「刷新后显示（刷新按钮在右上、不中工具层）」两条观察均吻合。
 *  2. m_items 空判早退（FarmLandsView.hx:715-717）：入场/刷新某条路径上
 *     数据先于瓦片构建到达 → 静默 return 无补偿路径。
 *  3. get-output 网络轮迟到（FarmLandModel.hx:98-108）：每块 _step==5 &&
 *     _output==0 的成熟地一发 CMD_GET_OUTPUT，成熟地多时是一串网络轮，
 *     响应逐块回 EVENT_LAND_CHANGED（:1436-1452 onReGetOutput）——
 *     「姗姗来迟」的时长感与网络轮吻合，判据＝请求/响应时间戳 +
 *     onDataInitialized 的门结果对照。
 *
 * 本单交付＝日志接线、不改行为（issue 明令）；hitTestPoint 闸若被坐实，
 * 修复（触屏豁免/按指针来源分流）是下一单且属交互偏差裁决。
 *
 * —— 输入（wiring 喂；本类不重算门闸/不重算拾取条件——那些是
 * FarmLandsView/FarmLandModel 的判定面，重算＝第二份判式，违单一裁决面
 * 纪律。本类只记账观测值并渲染）——
 *  - onEntryEarlyExit(dataLands, itemsCount)：onDataInitialized 两个静默
 *    早退口（:712 事件载荷空 / :715 瓦片未建）。dataLands＝param1.data
 *    为数组时的长度、否则 -1（渲染 na——载荷空/非数组都推不出地块数）；
 *    itemsCount＝当下 m_items 长度（null 喂 0）。两值齐带才能区分「数据
 *    先于瓦片到达」（候选 2 证据：dataLands>0 且 items=0）与「瓦片已建
 *    但载荷空」（:712 形态：items>0 且 dataLands=na）。
 *  - onEntryGates(itemsCount, hitTest, mouseX, mouseY, wildStage)：三门里
 *    后两门的快照（items 门过了才走到 :745——itemsCount>0 恒成立，照喂
 *    不判）。hitTest＝_loc8_.hitTestPoint(mouseX, mouseY) 的原样回报；
 *    mouseX/mouseY＝FarmLandsView 当下的 mouseX/mouseY（触屏＝最后一次
 *    触点，候选 1 的判据值）；wildStage＝Session.isInWildStage——
 *    hitTest 吞闸路径上原代码 :750 的 && 已短路不读它，wiring 为快照
 *    完整照读（纯读、无副作用，不改行为，裁决登记）。
 *  - onPickIconCall(show)：showPickIcon 入口（:751 入场调用及 :531/:591/
 *    FarmLandController 各调用位都从这一口过）。行不带调用位词（裁决
 *    登记）：入场调用与 entryGates pass 行相邻即辨识，迟到重挂的调用由
 *    网络行时间邻接辨识，逐调用位接线是 implement 的自由而非本类判据面。
 *  - onPickIconPlaced(count, mature, layerName, layerTypeName)：扫描放置
 *    结果。count＝icon 实际挂上数（m_pickIcon 是共享单实例，0|1）；
 *    mature＝wiring 在扫描遍历中数到的 _step==5 地块数（count=0 时扫描
 *    完整跑完、mature 是全量——放置失败判据段；count=1 早退路径是前缀
 *    计数、无判据用途，照喂照记，裁决登记）；layerName/TypeName＝挂载
 *    父对象的名/类名（// FarmLandsView.hx:570 new LandPickIcon(this,…)，
 *    父即 FarmLandsView 实例——openfl 自动名不可辨识，过 attachLayer 换
 *    类名）。count=0 无挂载，layer 两参喂 null/null，行渲染 layer=na。
 *  - onGetOutputSent(landIndex, timerMs)：reGetOutput（FarmLandModel.hx:
 *    98-108）每发一发。timerMs＝合成时钟（测试喂合成值，wiring 喂
 *    As3.getTimer()——单测不读真实时间既有纪律），仅作 rsp 行 dur 配对
 *    记账，行本身不嵌绝对时间。
 *  - onGetOutputResponse(landIndex, timerMs)：onReGetOutput 响应
 *    （:1436-1452，成功口）。失败口 onReGetOutputFail（:1093）不打点
 *    （裁决登记）：net 类别已有逐 CGI 失败行，地块请求行未配到 rsp 即
 *    失败留痕，双打是噪音。
 *
 * —— 输出 ——
 * drainLines()：累积的日志行三元组 {level, category, message}（category 恒
 * DiagLog.CAT_LANDPICK），按发生序返回并清空，返回数组归调用方（拷贝
 * 语义，TouchGestureAuditModel.drainLines 同款纪律）。wiring 逐条
 * DiagLog.log 落盘且**每 feed 即 drain**（裁决登记：issue 要求网络行
 * 「带时间戳」，DiagLog 落行时的 UTC 戳即事件时刻，缓冲到事件外 drain
 * 会让时间戳漂到 drain 时刻——这是 #382 每手势 drain 后即清的同款约束）。
 *
 * —— 行格式（裁决登记：issue 只给「三门各一行/调用与放置结果各一行/
 * 每请求每响应各一行带地块号」的要素，格式 agent 自决；期望值钉死在
 * test/shim/LandPickAuditModelTest.hx）——
 *  - 早退行（WARN）：`entryEarlyExit dataLands=<n|na> items=<n>`。
 *  - 门闸行（一条快照，三门里后两门的全值都在场）：
 *    过闸 DEBUG `entryGates pass items=<n> hit=0 mouse=(<xi>,<yi>) wild=0`；
 *    hitTest 吞 WARN `entryGates swallowed gate=hitTest items=<n> hit=1
 *    mouse=(<xi>,<yi>) wild=<0|1>`；wild 吞 WARN `entryGates swallowed
 *    gate=wild items=<n> hit=0 mouse=(<xi>,<yi>) wild=1`。判词在 DiagLog
 *    （GATE_HITTEST/GATE_WILD），本类不手拼；坐标 Std.int 截断（小数
 *    噪点无判据价值，#382 同款）。
 *  - 调用行（DEBUG）：`pickCall show=<0|1>`。
 *  - 放置行：`pickPlaced count=<n> mature=<n> layer=<名|na>`。count=1 →
 *    DEBUG；count=0 且 mature=0 → DEBUG（无成熟地＝正确无提醒，不狼叫）；
 *    count=0 且 mature>0 → WARN（提醒该在而不在——数据晚到与放置失败两
 *    态在放置行上同形，靠网络行的时间对照裁决，这正是 issue 给出的
 *    判据路径）。
 *  - 网络行（皆 DEBUG——验收链可观测点全在 DEBUG 级的既有惯例）：
 *    `getOutput req land=<i>`；`getOutput rsp land=<i> dur=<ms>ms`，dur＝
 *    本块**最近一发** req 的 timerMs 差（reGetOutput 可重入——
 *    FarmLandModel.hx:1630 onGetOutput 应答后再发一轮，重发覆盖记账；
 *    无配对 req 渲染 dur=na，防御位：脱钩回包不炸）。
 *
 * —— 事件量（issue「事件量按 DiagLog 分级惯例」的读法，裁决登记）——
 * 每次入场恰 3 行（门闸/调用/放置——早退时 1 行、吞闸时 1 行），加每块
 * 成熟地 2 行网络轮；常态全 DEBUG 受 debugEnabled 开关、512K 会话上限
 * 兜底，量级可忽略。
 *
 * —— 防御位 ——
 * 脱钩 rsp（无 req）不炸、dur=na；同块重发覆盖前一笔记账；count=0 的
 * layer 两参无论喂什么都不渲染层名（无挂载无层可言）；mature 喂负数照
 * 渲染（wiring 契约错误会在日志上一眼可见，不在本类修数据）。
 *
 * —— 归 implement、不进单测的面 ——
 * FarmLandsView/FarmLandModel 汇聚点接线（每处一行 PORT-NOTE 打点 +
 * feed 后即 drain 落 DiagLog）、mature 在扫描遍历里的计数实现、
 * handbook diag-log.md 行更新（边实现边补归接线 commit）、真机复现与
 * 日志导出裁决（issue 验收 2，所有者侧——本容器无真机）。
 *
 * —— implement 补录（2026-12-26 落地；与上方契约逐条对齐的实现载体）——
 * - mature 计数＝原扫描 `_step==5 && 非健康模式` 分支
 *   （FarmLandsView.hx:446）条件本身，增量落该分支体首行——判条件零
 *   复制。类头简写「_step==5 地块数」的精确形：健康模式会话里成熟地全
 *   被该合取挡在候选外，若照字面只数 _step==5，健康模式入场会出
 *   count=0 mature>0 的假 WARN（该在而不在不成立）——与「无成熟地不
 *   狼叫」同一条信号量纪律。thief/剩余量子判**不**并入计数（并入＝
 *   重算拾取条件，违单一裁决面纪律）：好友农场已偷光/低于保底的成熟地
 *   照计，此时 WARN 行的判读结合场景（本单验收现象在所有者自己的农场，
 *   那些子判恒过——WARN 保持校准）。
 * - getOutput 配对账 rsp 不销账：dur 恒取「最近一发 req」——reGetOutput
 *   可重入（:1630 应答后再发一轮）时，在途旧包落在新 req 之后到达，
 *   销账会把旧包的 rsp 打成 na；同块双回包原生一对一不可达，防御位只
 *   保证不炸不误 na。
 * - 接线面＝本类静态：shared 单例 + wire* 包装（feed 后即 drain 逐条落
 *   DiagLog——DEBUG 过 debugEnabled 开关、WARN 直落，
 *   TouchInputRuntime.flushAuditLines 同款）。FarmLandsView/FarmLandModel
 *   汇聚点各一行 `LandPickAuditModel.wire*(…)` 调用、翻译类不加字段
 *   （#184 net 计时键先例——状态收 shim 静位）；两类共用 shared 一本
 *   账，getOutput 的 req/rsp 才配在同一位（FarmLandController.initialze
 *   懒建 m_model/m_view 各一份，:860-871，单例构造成立）。
 * - 放置层名双参：wiring 在 count=1 处喂 this.name +
 *   Type.getClassName(Type.getClass(this))。挂载父即本视图实例
 *   （LandPickIcon 构造 `_parent = param1` 仅构造赋值，moveTo/play 只
 *   位移/重挂不改父——LandPickIcon.hx:29/:59），私有字段不越权读、值
 *   恒同 this；openfl 自动名 instanceN 经 attachLayer 换类名。
 */
class LandPickAuditModel {
	// getOutput 网络轮配对账：landIndex → 最近一发 req 的 timerMs（同块重发
	// 覆盖记账；rsp 不销账——类头 implement 补录）
	private var pendingReqMs:Map<Int, Int>;

	// 累积行缓冲：drainLines 交出现役缓冲、续写进新缓冲（拷贝语义）
	private var lines:Array<{level:String, category:String, message:String}>;

	/** 构造无参：无阈值注册面——门闸/拾取条件由翻译类独裁，本类不持第二份。 */
	public function new():Void {
		this.pendingReqMs = new Map<Int, Int>();
		this.lines = [];
	}

	/** onDataInitialized 静默早退（:712 载荷空 / :715 瓦片未建）——早退行在此结账。 */
	public function onEntryEarlyExit(dataLands:Int, itemsCount:Int):Void {
		this.lines.push({
			level: DiagLog.LEVEL_WARN,
			category: DiagLog.CAT_LANDPICK,
			message: "entryEarlyExit dataLands=" + (dataLands == -1 ? "na" : Std.string(dataLands)) + " items=" + itemsCount
		});
	}

	/** 三门快照（items 门已过）：hitTest 吞则 wild 照记、wild 吞则 hitTest 恒 0、全过出 pass 行。 */
	public function onEntryGates(itemsCount:Int, hitTest:Bool, mouseX:Float, mouseY:Float, wildStage:Bool):Void {
		var level:String;
		var message:String;
		if (hitTest) {
			// 吞闸 WARN（吞灭即异常类，看门狗 WARN 同位）；坐标＝触屏错配的
			// 证据本体（Std.int 截断，小数噪点无判据价值）
			level = DiagLog.LEVEL_WARN;
			message = "entryGates swallowed gate=" + DiagLog.GATE_HITTEST + " items=" + itemsCount + " hit=1 mouse=("
				+ Std.int(mouseX) + "," + Std.int(mouseY) + ") wild=" + (wildStage ? 1 : 0);
		} else if (wildStage) {
			level = DiagLog.LEVEL_WARN;
			message = "entryGates swallowed gate=" + DiagLog.GATE_WILD + " items=" + itemsCount + " hit=0 mouse=("
				+ Std.int(mouseX) + "," + Std.int(mouseY) + ") wild=1";
		} else {
			level = DiagLog.LEVEL_DEBUG;
			message = "entryGates pass items=" + itemsCount + " hit=0 mouse=("
				+ Std.int(mouseX) + "," + Std.int(mouseY) + ") wild=0";
		}
		this.lines.push({level: level, category: DiagLog.CAT_LANDPICK, message: message});
	}

	/** showPickIcon 入口调用（show＝param1 原样）。 */
	public function onPickIconCall(show:Bool):Void {
		this.lines.push({
			level: DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_LANDPICK,
			message: "pickCall show=" + (show ? 1 : 0)
		});
	}

	/** 扫描放置结果：count=0 时 mature 是全量（判据段）、count=1 时是前缀计数（无判据用途）。 */
	public function onPickIconPlaced(count:Int, mature:Int, layerName:String, layerTypeName:String):Void {
		// count=0 且 mature>0 → WARN（该在而不在——数据晚到/放置失败判据段）；
		// count=0 无挂载，layer 恒 na（防御位：两参无论喂什么都不渲染层名）
		this.lines.push({
			level: (count == 0 && mature > 0) ? DiagLog.LEVEL_WARN : DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_LANDPICK,
			message: "pickPlaced count=" + count + " mature=" + mature
				+ " layer=" + (count == 0 ? "na" : attachLayer(layerName, layerTypeName))
		});
	}

	/** reGetOutput 每块成熟地一发（timerMs＝合成时钟，只作 dur 配对记账）。 */
	public function onGetOutputSent(landIndex:Int, timerMs:Int):Void {
		this.pendingReqMs.set(landIndex, timerMs);
		this.lines.push({
			level: DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_LANDPICK,
			message: "getOutput req land=" + landIndex
		});
	}

	/** onReGetOutput 响应：dur＝与最近一发 req 的 timerMs 差，无配对渲染 na。 */
	public function onGetOutputResponse(landIndex:Int, timerMs:Int):Void {
		// Null<Int> 收 Map 缺键的 null（cpp 上 null 不能当 Int——CLAUDE.md
		// 静态目标纪律；缺键＝脱钩回包，渲染 na）
		var reqMs:Null<Int> = this.pendingReqMs.get(landIndex);
		this.lines.push({
			level: DiagLog.LEVEL_DEBUG,
			category: DiagLog.CAT_LANDPICK,
			message: "getOutput rsp land=" + landIndex + " dur="
				+ (reqMs == null ? "na" : (timerMs - reqMs) + "ms")
		});
	}

	/** 累积行按发生序取空：返回数组归调用方（拷贝语义，TouchGestureModel.drainActions 同款——交出现役缓冲、续写进新缓冲）。 */
	public function drainLines():Array<{level:String, category:String, message:String}> {
		var delivered:Array<{level:String, category:String, message:String}> = this.lines;
		this.lines = [];
		return delivered;
	}

	// ==================================================================
	// 接线面（wiring 用，类头 implement 补录；测试只碰上面的实例契约）：
	// 共享单例 + 每 feed 即 drain 的静态包装。FarmLandsView/FarmLandModel
	// 的汇聚点各一行 wire* 调用，翻译类不加字段（#184 net 计时键先例）。
	// ==================================================================

	/** 共享审计账：两类汇聚点同账，getOutput req/rsp 才能跨类配对（单例构造见补录）。 */
	private static var shared:LandPickAuditModel = new LandPickAuditModel();

	/** onDataInitialized 静默早退打点（:712/:715 两口共用）。 */
	public static function wireEntryEarlyExit(dataLands:Int, itemsCount:Int):Void {
		shared.onEntryEarlyExit(dataLands, itemsCount);
		flushShared();
	}

	/** 三门快照打点（:745-750，items 门已过才走到）。 */
	public static function wireEntryGates(itemsCount:Int, hitTest:Bool, mouseX:Float, mouseY:Float, wildStage:Bool):Void {
		shared.onEntryGates(itemsCount, hitTest, mouseX, mouseY, wildStage);
		flushShared();
	}

	/** showPickIcon 入口打点（全部调用位同口）。 */
	public static function wirePickIconCall(show:Bool):Void {
		shared.onPickIconCall(show);
		flushShared();
	}

	/** 扫描放置结果打点（count=1 早退口与 count=0 扫完口两口共用）。 */
	public static function wirePickIconPlaced(count:Int, mature:Int, layerName:String, layerTypeName:String):Void {
		shared.onPickIconPlaced(count, mature, layerName, layerTypeName);
		flushShared();
	}

	/** reGetOutput 每发打点（timerMs 由 wiring 喂 As3.getTimer()）。 */
	public static function wireGetOutputSent(landIndex:Int, timerMs:Int):Void {
		shared.onGetOutputSent(landIndex, timerMs);
		flushShared();
	}

	/** onReGetOutput 成功口打点（timerMs 由 wiring 喂 As3.getTimer()）。 */
	public static function wireGetOutputResponse(landIndex:Int, timerMs:Int):Void {
		shared.onGetOutputResponse(landIndex, timerMs);
		flushShared();
	}

	// 行落盘：drainLines 逐条经 DiagLog 落 CAT_LANDPICK。DEBUG 级过
	// DiagLog.debug 的 debugEnabled 开关（diag-log.md 打点规则 4——常态观测
	// 点受开关管），WARN 直落（吞闸/早退/缺位是本单裁决面，不受开关管）；
	// eval 上 DiagLog 整体关停（ioOn=false），接线级测试零日志副作用
	// （TouchInputRuntime.flushAuditLines 同款）
	private static function flushShared():Void {
		for (line in shared.drainLines()) {
			if (line.level == DiagLog.LEVEL_DEBUG) {
				DiagLog.debug(line.category, line.message);
			} else {
				DiagLog.log(line.level, line.category, line.message);
			}
		}
	}

	/**
	 * 放置层名构造（wiring 用，测试钉判式）：openfl DisplayObject 自动名
	 * "instance<N>"（// openfl/display/DisplayObject.hx:1151）或空 → 记
	 * typeName（FarmLandsView 实例无手名，类名可辨识）；否则记 name
	 * （手名照抄）；两者皆缺 → unknown（DiagLog.writeSessionHeader 的
	 * device=unknown 先例）。规则与 TouchGestureAuditModel.chainSegment
	 * 同源同款（instanceN 判据同一条），本类自持一份使契约自包含。
	 */
	public static function attachLayer(name:String, typeName:String):String {
		// 自动名形态（"instance"+纯数字，含前导零的宽容面）→ 类名；手名照抄
		var segment:String = (name != null && name != "" && isAutoInstanceName(name)) ? typeName : name;
		if (segment == null || segment == "") {
			segment = typeName;
		}
		return (segment == null || segment == "") ? "unknown" : segment;
	}

	// openfl DisplayObject 构造的自动名形态（DisplayObject.hx:1151
	// "instance" + (++__instanceCount)）：instance 前缀 + 至少一位纯数字后缀；
	// 无数字（"instance"）或非数字后缀（"instanceX"）不是自动名，按手名保留
	private static function isAutoInstanceName(name:String):Bool {
		if (!StringTools.startsWith(name, "instance")) {
			return false;
		}
		var digits:String = name.substr("instance".length);
		if (digits.length == 0) {
			return false;
		}
		for (i in 0...digits.length) {
			var code:Int = digits.charCodeAt(i);
			if (code < "0".code || code > "9".code) {
				return false;
			}
		}
		return true;
	}
}
