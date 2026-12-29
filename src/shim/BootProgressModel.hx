package shim;

// —— issue #474：进入游戏时显示进度条和正在加载的内容，取代白屏 ——
// 启动进度画面的纯状态机 ——
// 为什么在 shim/：真机正常启动也有 ~2.3s 白屏（2026-12-19 所有者 SM-S9420 实测，
// 后端慢时一次等了 20s 的回包），白屏盖着整条启动链：玩家数据 mync CGI + 主/
// 作物配置 xml + lite_ui，然后 addon 配置 + 四个资产库（water_ui/farmui_full/
// farmui2/main3），然后主程序起跑。原版只有预加载器的一行 _text 静态文案、没有
// 进度画面（legacy FarmLite.as 启动段，翻译侧 src/FarmLite.hx:402-434 两段
// CmdLoadFile 之间什么都不画），本类是 issue #474 所有者裁决新增的显示层逻辑，
// 属登记型 deviation 候选（行为出处一律 // issue #474）。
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
// 不重复带参——BootRetry 同款分工。建议接线（implement 裁决余地）：FarmLite
// 在 boot()/startLiteUI() 的 run 参数里传原版机制自带的 dispatcher 键
// （CmdLoadFile.hx:76-79 存下、:32-33 把每个 LoaderEvent 转发），监听器用
// guardBootCallback(epoch, …) 包裹后把 (url, epoch) 转给 shim——「复用
// guardBootCallback 的代际检查」的直译；等价的更简接线亦可，本契约不变。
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
// write-tests 阶段 stub：只立单测消费面（状态机十四件），方法体抛
// not implemented；契约由 test/shim/BootProgressModelTest.hx 钉死。
class BootProgressModel {
	// —— 状态机（事件进、查询出；时序由调用方喂，见类头一只钟）——

	public function new() {
		throw new openfl.errors.Error("not implemented");
	}

	/** boot 链起跑（含重试后的重走）：IDLE→ACTIVE、计数复位、阶段一起跑
	 * 计时、自持代际自增并返回新代际（调用方拿去随在飞请求走，见类头代际节）。
	 * 挂点：src/FarmLite.hx:402（两道早退闸之后）。REMOVED 态 no-op（终态）。 */
	public function onBootStart(nowMs:Int):Int {
		throw new openfl.errors.Error("not implemented");
	}

	/** 阶段二起跑（startLiteUI，src/FarmLite.hx:165）：阶段二项目的计时起点
	 * 与文案已起跑集合的起点。 */
	public function onStage2Start(nowMs:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 单文件完成（CmdLoadFile.handleEvents 的 LoaderEvent.COMPLETE，
	 * src/com/qzone/qfa/commands/CmdLoadFile.hx:36-37）：URL 按类头词干归类，
	 * 未知忽略、重复计一次；epoch 非当前代际忽略（唯一在 guardBootCallback
	 * 之外的挂点，见类头代际节）。 */
	public function onFileComplete(url:String, epoch:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 玩家数据完成（mync CGI 成功路径 onIndexPageSuccess，
	 * src/FarmLite.hx:418——在 guardBootCallback 内，无代际参数）。 */
	public function onPlayerDataComplete():Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 启动主程序项原子起跑+完成（startMain 调 startGame 处，
	 * src/FarmLite.hx:452-458）。 */
	public function onMainProgramStarted():Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 场景装配完成（startMain，src/FarmLite.hx:458）：移除双条件之一、
	 * 5s 兜底锚点。单靠它不移除（issue：此时还有「地块浮在白底上」帧）。 */
	public function onSceneReady(nowMs:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 背景已放置（BackgroundScreen.replaceDecorate 的 DECOR_INDEX_BG 分支，
	 * src/module/mainScene/background/BackgroundScreen.hx:396）：移除双条件
	 * 之二。单靠它不移除；REMOVED 后 no-op。 */
	public function onBackgroundPlaced():Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 背景加载失败（BackgroundScreen.onLoadFailed，同文件 :260）：随
	 * sceneReady 一起构成移除条件（bg 失败早于 sceneReady 时等后者）。 */
	public function onBackgroundFailed():Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 帧边界：一切移除的统一收口（含 5s 兜底的时间判定，见类头裁决项）。 */
	public function onFrame(nowMs:Int):Void {
		throw new openfl.errors.Error("not implemented");
	}

	/** 进度百分数 0-100：boot 内只增不减（完成只加、去重），重试归零。 */
	public function percent():Int {
		throw new openfl.errors.Error("not implemented");
	}

	/** 文案整行：文案[（已等 N 秒）]＋全角空格＋percent＋"%"（格式见类头
	 * 裁决项；issue 例「正在加载农场界面　60%」）。 */
	public function statusLine(nowMs:Int):String {
		throw new openfl.errors.Error("not implemented");
	}

	/** 进度画面是否该显示：IDLE/REMOVED 假、ACTIVE 真。 */
	public function shouldShow():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	/** 背景启动图铺盖几何（issue：2400×1080 的 boot/bg.jpg 等比缩放铺满全屏、
	 * 居中、超边裁切——资产与 Project.xml 由另行 PR 落地，尺寸不做死、入参化）：
	 * scale=max(screenW/imgW, screenH/imgH)，w/h=图原尺寸×scale，
	 * x/y=(screen−尺寸)/2（负值即裁边）。静态目标可直算，无状态。 */
	public static function bgCoverRect(imgW:Float, imgH:Float, screenW:Float, screenH:Float):{scale:Float, x:Float, y:Float, w:Float, h:Float} {
		throw new openfl.errors.Error("not implemented");
	}
}
