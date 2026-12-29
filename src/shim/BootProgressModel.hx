package shim;

// —— issue #474：进入游戏时显示进度条和正在加载的内容，取代白屏 ——
// 启动进度画面的纯状态机 ——
// 为什么在 shim/：真机正常启动也有 ~2.3s 白屏（2026-12-19 所有者 SM-S9420 实测，
// 后端慢时一次等了 20s 的回包），白屏盖着整条启动链：玩家数据 mync CGI + 主/
// 作物配置 xml + lite_ui，然后 addon 配置 + 四个资产库（water_ui/farmui_full/
// farmui2/main3），然后主程序起跑。原版只有预加载器的一行 _text 静态文案、没有
// 进度画面（legacy FarmLite.as 启动段，翻译侧 src/FarmLite.hx:402-434 两段
// CmdLoadFile 之间什么都不画），本类是 issue #474 所有者裁决新增的显示层逻辑，
// 属登记型 deviation 候选「启动时显示进度画面」（行为出处一律 // issue #474，
// 由人登记 spec/deviations.json，agent 不写 spec/）。
//
// 本类只装纯逻辑（单测受测面，test/shim/BootProgressModelTest.hx）：
// - 进度项目表 + URL→项目归类 + 完成计数（只增、去重、未知忽略）；
// - 文案行选取（statusLine：当前任务 + 已等秒数后缀 + 百分数）；
// - 重试复位与旧代际忽略；
// - 移除时机状态机（sceneReady × 背景 双条件、帧闸、兜底）；
// - 背景图铺盖几何（bgCoverRect 纯函数）。
// 显示层归 implement 的 src/shim/BootProgress.hx（BootRetry 同款「模型 +
// 显示」分工，#185 先例）：android-only（#if android）半透明深色底板 + 居中
// 16 号文案 + 420×14 进度条（填充 0x3DAA2B、描边 0x1E6B14、距底 56 逻辑像素）、
// 不拦截点击、BootRetry 提示层恒在其上且可点（issue 硬要求）、startLiteUI/
// startMain 的 addChild 之后回最上层、真窗口渲染出第一帧后 JNI 调
// MainActivity.hideBootCover() 收掉原生启动图（一次性、错误吞掉）。这些不进
// 单测——画面面由 CI web-smoke/场景连拍不变 + 所有者真机验收（白屏 0 帧、
// 「地块浮在白底上」帧 0、进度从第一帧可见、25s 看门狗后重试可达）。
//
// 挂点（implement 逐处一行 notify + // PORT-NOTE: issue #474，BootRetry 同款）：
// - onBootStart：FarmLite.boot() 的 BootRetry.notifyBootStart 同处
//   （src/FarmLite.hx:402，openByFlashVar/snowSlide 两道早退闸之后——早退
//   是原版的正常出口/拦截面，不盖进度画面、原版 _text 错误文案保留）；
// - onStage2Start：startLiteUI（src/FarmLite.hx:165，CmdLoadFile 发起前）；
// - onPlayerDataComplete：onIndexPageSuccess（mync CGI 成功路径，
//   src/FarmLite.hx:418）；
// - onFileComplete：CmdLoadFile.handleEvents 的 LoaderEvent.COMPLETE
//   （src/com/qzone/qfa/commands/CmdLoadFile.hx:36-37，param1.item.url）；
// - onMainProgramStarted + onSceneReady：startMain（src/FarmLite.hx:452-458，
//   startGame 调用处）；
// - onBackgroundPlaced：BackgroundScreen.replaceDecorate 的
//   DECOR_INDEX_BG 分支（src/module/mainScene/background/BackgroundScreen.hx:396）；
// - onBackgroundFailed：BackgroundScreen.onLoadFailed（同文件 :260）；
// - onFrame：显示层 ENTER_FRAME 驱动（每帧喂 As3.getTimer()）。
//
// 代际（epoch）：onBootStart 自持计数器自增并返回新代际；onFileComplete 带
// epoch，非当前代际忽略——它是唯一挂在 guardBootCallback 之外的挂点
// （CmdLoadFile.handleEvents 是 LoadManager 事件直挂，重试不销毁旧命令
// （bootRetryRelaunch 只拆 liteUI/计时器，src/FarmLite.hx:544-577），旧 boot
// 在飞请求照旧派发 COMPLETE），代际必须随事件走。其余挂点全部位于
// guardBootCallback 包裹的回调内（onIndexPageSuccess/onFilesLoadCompleted/
// onMainLoaded，src/FarmLite.hx:418/:429/:214），接线已丢弃旧代际事件，模型
// 不重复带参——BootRetry 同款分工。implement 落地的接线（implement 裁决
// 余地按本条使用并定稿）：FarmLite 在 boot()/startLiteUI() 的 run 参数表里
// 传原版机制自带的 dispatcher 键（CmdLoadFile.as:74-76 存下、:29-31 把每个
// LoaderEvent 转发），dispatcher 由 shim.BootProgress.fileEventDispatcher()
// 创建、创建时捕获当前代际，监听器把 (url, epoch) 转给模型——「复用
// guardBootCallback 的代际检查」的直译；非 android 目标返回 null，execute
// 的 truthy 判空走原版分支，对原版行为零改变。
//
// 一只钟：nowMs 一律 As3.getTimer() 运行毫秒（启动链自身计时同源，
// src/FarmLite.hx:430 getTimer 先例；本类无墙钟需求——无 cookie 窗口比较，
// 不走 BootRetry 的 Date 通道）。模型不读真实时间，全部由调用方喂——单测喂
// 合成值，不 sleep。
//
// 状态机三态：
// - IDLE（new 出厂 / 早退路径）：一切事件 no-op、不显示（早退出口不盖进度
//   画面，同 onBootStart 挂点位置的理由）；
// - ACTIVE（onBootStart 起）：进度计数/文案/移除条件全部活着；
// - REMOVED（移除执行后）：终态。真机移除后没有再走 boot() 的路径（重试层
//   只在看门狗/错误分支亮起时可达，都在场景就绪前；移除必在场景就绪之后），
//   之后一切事件含 onBootStart 全部 no-op——背景后续的换装/失败通知不得复活
//   画面（issue 验收原话「移除后不再出现」的机器面）。
//
// 项目表（issue #474 原文，权重合计 100；文案选取＝已起跑未完成里权重最大者，
// 同权取表声明序先者）：
// - 阶段一（onBootStart 即起跑）：玩家数据 25「正在读取你的农场」（mync CGI，
//   走 onPlayerDataComplete 专用通道，不进 URL 表）；主配置 10「正在读取
//   游戏配置」（xml.php?mod=load_main_v_*.xml，src/shim/FlashVars.hx:101）；
//   作物资料 10「正在读取作物资料」（xml.php?mod=data_zh_CN_v_*.xml，
//   FlashVars.hx:102）；lite_ui 5「正在加载开场界面」（module/ui/lite_ui_v_0.swf
//   相对路径原样，src/FarmLite.hx:424）。
// - 阶段二（onStage2Start 起跑）：活动配置 5「正在读取活动配置」
//   （xml.php?mod=addon_v_*.xml，FlashVars.hx:103）；鱼塘素材 5「正在加载
//   鱼塘素材」（water_ui_v_*.swf）；农场界面 10×2「正在加载农场界面」
//   （farmui_full_v_*.swf / farmui2_v_*.swf）；游戏程序 10「正在加载游戏
//   程序」（main3_v_*.swf）——四个资产 URL 出自 nc_main.php:10-13 的
//   moduleList（$url/module/...，legacy/.../xml/mod/nc_main.php）。
// - 启动主程序 10「正在布置农场」：startMain 原子起跑+完成
//   （onMainProgramStarted，无在飞窗口）。
// 阶段归属只进文案的已起跑集合判定（阶段二没起跑时文案不得跳到 farmui——
// 真机慢点常是 mync CGI，此时该显示「正在读取你的农场」而不是还没发出的
// 资产请求；checkStart 双条件门保证真实链里阶段二必在阶段一全完成后才起跑，
// src/FarmLite.hx:438-446）；完成计数不看阶段（请求存在过即计数）。
// URL 归类：全串 contains 版本无关词干——load_main_v_ / data_zh_CN_v_ /
// lite_ui_v_ / addon_v_ / water_ui_v_ / farmui_full_v_ / farmui2_v_ / main3_v_，
// 互不包含。版本号不进词干（xml.php 的 mod 版本会漂移，legacy/.../xml/mod/
// nc_main.php:2 的注释就是旧号 load_main_v_9.xml）；xml 名在 xml.php URL 的
// query 里、路径文件名只是 xml.php，按文件名匹配判不出，只能全串找词干。
// 未命中一律忽略：mync 走专用通道；loading2/shop/decorate/warehouse 等非启动
// 资产不在表（nc_main.php:7/:16-18，进农场后按需/异步加载）。
//
// agent 裁决项（PR 说明登记，test/shim/BootProgressModelTest.hx 钉死）：
// - statusLine 整行＝文案[（已等 N 秒）]＋U+3000 全角空格＋percent＋"%"（issue
//   例「正在加载农场界面　60%」）；已随后缀挂在文案与百分数之间——issue 的
//   后缀例句只给了带后缀的任务名，整行仍带百分数，进度信息不丢；
// - 已等时长＝nowMs − 选中项所属阶段起跑（不是「自成为当前文案」——真实卡点
//   是那个请求从发出起就在等）；≥3000 才附，N=floor(差/1000)（issue 例 8 秒
//   落在 8000-8999ms）；全角括号、数字两侧各一空格，逐字「（已等 N 秒）」；
// - 已起跑未完成一个不剩时（阶段衔接的亚帧空档、全完成后等背景的窗口）文案
//   fallback 到表末「正在布置农场」，不带已随后缀（它代表的启动主程序项已
//   原子完成、不是等待中的请求）；
// - 移除一律在帧边界收口（onFrame）：sceneReady 且（背景已放置或背景失败）
//   后的下一帧移除，绝不与条件成立同帧（issue 硬要求，防同帧揭盖露出半装配
//   场景）；5s 兜底（sceneReady 后满 5000ms）在首个到点的 onFrame 判定并
//   收口——条件是时间谓词不是事件，帧即判即收，等下一帧没有语义收益；
// - 背景失败早于 sceneReady：等 sceneReady 到再随帧移除（提前揭盖会露出本单
//   要杀的白帧；bg 加载与场景装配并行、失败不阻塞 sceneReady，它是就近兜底
//   不是放行条件）；
// - IDLE/REMOVED 两态一切事件 no-op（含 onBootStart，理由见上状态机节）；
// - 重试（= 旧代际的放行重走 boot）：onBootStart 复位计数与阶段、自增代际，
//   旧代际的 onFileComplete 忽略，其余挂点经接线闸天然丢弃。
//
// implement 阶段实现定稿（替换 write-tests 的 throw stub）：状态字段与判定
// 全部按上列裁决项落，契约由 test/shim/BootProgressModelTest.hx 钉死。
class BootProgressModel {
	// —— 常量词表（显示侧与测试共用，防拼写漂移；BootRetryModel 同款纪律）——

	/** 项目数（权重合计 100，// issue #474 项目表）。 */
	public static final ITEM_COUNT:Int = 10;

	/** 玩家数据项下标（mync CGI 专用通道，不进 URL 表）。 */
	public static final PLAYER_INDEX:Int = 0;

	/** 启动主程序项下标（表末；原子起跑+完成，永不在文案候选集——fallback
	 * 文案取它的 label）。 */
	public static final MAIN_PROGRAM_INDEX:Int = 9;

	/** fallback 文案（表末项的 label，不带已等秒数后缀，见类头裁决项）。 */
	public static final FALLBACK_LABEL:String = "正在布置农场";

	/** 已等秒数后缀的阈值（issue：等了 3 秒以上才附）。 */
	public static final WAITED_THRESHOLD_MS:Int = 3000;

	/** sceneReady 后背景无音讯的兜底时长（issue 兜底二）。 */
	public static final BG_FALLBACK_MS:Int = 5000;

	// 项目表声明序（同权并列取先者的依据）：阶段一 0-3、阶段二 4-8、表末 9。
	// 权重/文案逐字 // issue #474；词干版本无关（见类头 URL 归类节）
	private static final LABELS:Array<String> = [
		"正在读取你的农场", // 0 玩家数据
		"正在读取游戏配置", // 1 主配置
		"正在读取作物资料", // 2 作物资料
		"正在加载开场界面", // 3 lite_ui
		"正在读取活动配置", // 4 addon 配置
		"正在加载鱼塘素材", // 5 water_ui
		"正在加载农场界面", // 6 farmui_full
		"正在加载农场界面", // 7 farmui2
		"正在加载游戏程序", // 8 main3
		"正在布置农场" // 9 启动主程序
	];

	private static final WEIGHTS:Array<Int> = [25, 10, 10, 5, 5, 5, 10, 10, 10, 10];

	private static final STAGES:Array<Int> = [1, 1, 1, 1, 2, 2, 2, 2, 2, 2];

	// URL 归类词干（全串 contains，互不包含；"" 占位于非文件项——玩家数据走
	// 专用通道、启动主程序原子完成，都不进 URL 表）
	private static final STEMS:Array<String> = [
		"",
		"load_main_v_",
		"data_zh_CN_v_",
		"lite_ui_v_",
		"addon_v_",
		"water_ui_v_",
		"farmui_full_v_",
		"farmui2_v_",
		"main3_v_",
		""
	];

	// —— 状态机（事件进、查询出；时序由调用方喂，见类头一只钟）——

	private static final STATE_IDLE:Int = 0;
	private static final STATE_ACTIVE:Int = 1;
	private static final STATE_REMOVED:Int = 2;

	private var _state:Int;

	// 自持 boot 代际计数器（onBootStart 自增并返回；onFileComplete 随事件携带，
	// 非当前代际忽略——唯一挂在 guardBootCallback 之外的挂点，见类头代际节）
	private var _epoch:Int;

	// 完成计数（只增、按项去重——同一 URL 或不同 URL 命中同项都只计一次）
	private var _completed:Array<Bool>;
	private var _percent:Int;

	// 阶段计时锚点（已等秒数自所属阶段起跑计，不是自成为当前文案计——见类头
	// 裁决项；阶段二未起跑时其项目不进文案候选集）
	private var _stage1StartMs:Int;
	private var _stage2Started:Bool;
	private var _stage2StartMs:Int;

	// 移除条件（sceneReady × 背景双条件；sceneReadyMs 是 5s 兜底锚点）
	private var _sceneReady:Bool;
	private var _sceneReadyMs:Int;
	private var _bgPlaced:Bool;
	private var _bgFailed:Bool;

	public function new() {
		this._state = STATE_IDLE;
		this._epoch = 0;
		this._completed = [for (_ in 0...ITEM_COUNT) false];
		this._percent = 0;
		this._stage1StartMs = 0;
		this._stage2Started = false;
		this._stage2StartMs = 0;
		this._sceneReady = false;
		this._sceneReadyMs = 0;
		this._bgPlaced = false;
		this._bgFailed = false;
	}

	/** boot 链起跑（含重试后的重走）：IDLE→ACTIVE、计数复位、阶段一起跑
	 * 计时、自持代际自增并返回新代际（调用方拿去随在飞请求走，见类头代际节）。
	 * 挂点：src/FarmLite.hx:402（两道早退闸之后）。REMOVED 态 no-op（终态）。 */
	public function onBootStart(nowMs:Int):Int {
		if (this._state == STATE_REMOVED) {
			return this._epoch;
		}
		// IDLE 首跑与 ACTIVE 重试同一条路：计数/阶段/移除条件全复位、代际自增。
		// 移除条件的复位是防御位——真机上重试只可达于 sceneReady 之前（重试层
		// 亮起要求 BootRetryModel 未 sceneDone，而 sceneDone 与模型的
		// onSceneReady 同点触发），复位不改变任何真实路径
		this._state = STATE_ACTIVE;
		this._epoch += 1;
		this._completed = [for (_ in 0...ITEM_COUNT) false];
		this._percent = 0;
		this._stage1StartMs = nowMs;
		this._stage2Started = false;
		this._stage2StartMs = 0;
		this._sceneReady = false;
		this._sceneReadyMs = 0;
		this._bgPlaced = false;
		this._bgFailed = false;
		return this._epoch;
	}

	/** 阶段二起跑（startLiteUI，src/FarmLite.hx:165）：阶段二项目的计时起点
	 * 与文案已起跑集合的起点。 */
	public function onStage2Start(nowMs:Int):Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		this._stage2Started = true;
		this._stage2StartMs = nowMs;
	}

	/** 单文件完成（CmdLoadFile.handleEvents 的 LoaderEvent.COMPLETE，
	 * src/com/qzone/qfa/commands/CmdLoadFile.hx:36-37）：URL 按类头词干归类，
	 * 未知忽略、重复计一次；epoch 非当前代际忽略（唯一在 guardBootCallback
	 * 之外的挂点，见类头代际节）。完成计数不看阶段（请求存在过即计数）。 */
	public function onFileComplete(url:String, epoch:Int):Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		if (epoch != this._epoch) {
			return;
		}
		var idx:Int = this.stemIndexOf(url);
		if (idx < 0) {
			return;
		}
		this.completeItem(idx);
	}

	/** 玩家数据完成（mync CGI 成功路径 onIndexPageSuccess，
	 * src/FarmLite.hx:418——在 guardBootCallback 内，无代际参数）。 */
	public function onPlayerDataComplete():Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		this.completeItem(PLAYER_INDEX);
	}

	/** 启动主程序项原子起跑+完成（startMain 调 startGame 处，
	 * src/FarmLite.hx:452-458）。 */
	public function onMainProgramStarted():Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		this.completeItem(MAIN_PROGRAM_INDEX);
	}

	/** 场景装配完成（startMain，src/FarmLite.hx:458）：移除双条件之一、
	 * 5s 兜底锚点。单靠它不移除（issue：此时还有「地块浮在白底上」帧）。
	 * 重复调用保持首个锚点（真实链 startMain 每 boot 至多一次；重试在
	 * sceneReady 后不可达，见 onBootStart 注）。 */
	public function onSceneReady(nowMs:Int):Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		if (this._sceneReady) {
			return;
		}
		this._sceneReady = true;
		this._sceneReadyMs = nowMs;
	}

	/** 背景已放置（BackgroundScreen.replaceDecorate 的 DECOR_INDEX_BG 分支，
	 * src/module/mainScene/background/BackgroundScreen.hx:396）：移除双条件
	 * 之二。单靠它不移除；REMOVED 后 no-op。 */
	public function onBackgroundPlaced():Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		this._bgPlaced = true;
	}

	/** 背景加载失败（BackgroundScreen.onLoadFailed，同文件 :260）：随
	 * sceneReady 一起构成移除条件（bg 失败早于 sceneReady 时等后者）。 */
	public function onBackgroundFailed():Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		this._bgFailed = true;
	}

	/** 帧边界：一切移除的统一收口（含 5s 兜底的时间判定，见类头裁决项）。 */
	public function onFrame(nowMs:Int):Void {
		if (this._state != STATE_ACTIVE) {
			return;
		}
		if (!this._sceneReady) {
			return;
		}
		if (this._bgPlaced || this._bgFailed) {
			// 双条件成立后的首个帧边界收口——条件成立的事件（onSceneReady/
			// onBackgroundPlaced/onBackgroundFailed）本身不移除，故绝不与
			// 条件成立同帧（issue 硬要求）
			this._state = STATE_REMOVED;
			return;
		}
		if (nowMs - this._sceneReadyMs >= BG_FALLBACK_MS) {
			// 5s 兜底：时间谓词不是事件，首个到点的帧即判即收
			this._state = STATE_REMOVED;
		}
	}

	/** 进度百分数 0-100：boot 内只增不减（完成只加、去重），重试归零。 */
	public function percent():Int {
		return this._percent;
	}

	/** 文案整行：文案[（已等 N 秒）]＋全角空格＋percent＋"%"（格式见类头
	 * 裁决项；issue 例「正在加载农场界面　60%」）。非 ACTIVE 态没有已起跑
	 * 集合，恒落 fallback 行（显示层只在 ACTIVE 消费本方法）。 */
	public function statusLine(nowMs:Int):String {
		var bestIdx:Int = -1;
		if (this._state == STATE_ACTIVE) {
			// 候选集＝已起跑未完成，不含启动主程序项（原子起跑+完成，永不在
			// 飞——表末下标即候选上界）；ACTIVE 蕴含阶段一已起跑，阶段二项目
			// 要求 onStage2Start 到过
			for (i in 0...MAIN_PROGRAM_INDEX) {
				if (this._completed[i]) {
					continue;
				}
				if (STAGES[i] == 2 && !this._stage2Started) {
					continue;
				}
				// 同权取声明序先者：严格大于才换（声明序遍历，先者先到）
				if (bestIdx < 0 || WEIGHTS[i] > WEIGHTS[bestIdx]) {
					bestIdx = i;
				}
			}
		}
		var label:String = FALLBACK_LABEL;
		var suffix:String = "";
		if (bestIdx >= 0) {
			label = LABELS[bestIdx];
			var stageStartMs:Int = STAGES[bestIdx] == 1 ? this._stage1StartMs : this._stage2StartMs;
			var waitedMs:Int = nowMs - stageStartMs;
			if (waitedMs >= WAITED_THRESHOLD_MS) {
				suffix = "（已等 " + Math.floor(waitedMs / 1000) + " 秒）";
			}
		}
		return label + suffix + "　" + this._percent + "%";
	}

	/** 进度画面是否该显示：IDLE/REMOVED 假、ACTIVE 真。 */
	public function shouldShow():Bool {
		return this._state == STATE_ACTIVE;
	}

	/** 背景启动图铺盖几何（issue：2400×1080 的 boot/bg.jpg 等比缩放铺满全屏、
	 * 居中、超边裁切——资产与 Project.xml 由另行 PR 落地，尺寸不做死、入参化）：
	 * scale=max(screenW/imgW, screenH/imgH)，w/h=图原尺寸×scale，
	 * x/y=(screen−尺寸)/2（负值即裁边）。静态目标可直算，无状态。 */
	public static function bgCoverRect(imgW:Float, imgH:Float, screenW:Float, screenH:Float):{scale:Float, x:Float, y:Float, w:Float, h:Float} {
		var scale:Float = Math.max(screenW / imgW, screenH / imgH);
		var w:Float = imgW * scale;
		var h:Float = imgH * scale;
		return {
			scale: scale,
			x: (screenW - w) / 2,
			y: (screenH - h) / 2,
			w: w,
			h: h
		};
	}

	// 按项完成（去重：同项多次完成只计一次，权重只加一次）
	private function completeItem(idx:Int):Void {
		if (this._completed[idx]) {
			return;
		}
		this._completed[idx] = true;
		this._percent += WEIGHTS[idx];
	}

	// URL→项目归类：全串 contains 版本无关词干（类头 URL 归类节）。只扫文件
	// 项（下标 1-8；词干互不包含，先中即返）；未命中 -1（未知 URL 忽略）
	private function stemIndexOf(url:String):Int {
		if (url == null) {
			return -1;
		}
		for (i in 1...MAIN_PROGRAM_INDEX) {
			if (url.indexOf(STEMS[i]) >= 0) {
				return i;
			}
		}
		return -1;
	}
}
