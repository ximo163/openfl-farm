package shim;

import openfl.Assets;
import openfl.display.DisplayObject;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import openfl.system.ApplicationDomain;
import openfl.system.LoaderContext;

/**
 * 远程 swf 加载的本地化映射（CLAUDE.md：原版资产已本地化，Loader.load 远程 swf
 * 统一走 Assets.getLibrary()；这个映射只写在加载器对应的类里）。
 *
 * 原版 `new Loader().load(new URLRequest(url))` 跨网络拉 module/*.swf；本部署
 * 里这些 swf 是构建期入库的资产库。这里以 Loader 子类包住同名 load()：URL 能对
 * 上 module 库（形如 .../module/<路径>/<名>.swf）的，改由 Assets.loadLibrary
 * 取库、getMovieClip("") 取根时间轴，contentLoaderInfo 上补齐 LoadManager 读取
 * 的字段，其余（content 字段、显示树挂载、COMPLETE 派发）交给 openfl 原生完成
 * 路径 Loader_onComplete——LoadManager/RSLLoader 等调用方的代码保持
 * `loader.load(req, context)` 原形态，只把 `new Loader()` 换成本类。对不上的
 * URL 仍走父类原始网络路径。
 */
class LocalSwfLoader extends Loader {
	// issue #470：Flash Loader.load() 的约定是 COMPLETE/IO_ERROR 绝不早于
	// load() 返回（原版跨网络加载恒如此）；移植后取库走 lime Future，
	// 素材已预载/已被别处载入时 Future 已完成，lime Future.onComplete 对
	// 已完成结果注册即同步回调（lime 8.3.2 Future.hx:124-132 `if (isComplete)
	// listener(value)`）——完成处理抢在 load() 返回之前，调用方在 load()
	//（及其上层 requestFile）返回之后才记的状态就全部丢在后面：
	// Module.onLoadModuleFile 先 requestFile 后记 _loadEvent/_loading
	//（Module.as:137-142），同步完成时 _loadEvent 还是 null 不重派（首击
	// 丢失）、_loading 又置 true 卡死——重开游戏后第一次点商店没反应
	//（shop_v_7 是 libraries.xml 预载库，启动即载入，每次重开必中）。
	//
	// 修法：通知在 load() 库分支执行期间到达的（＝注册时同步回调）一律
	// 推迟，load() 返回之后的下一帧执行；异步到达的（未预载素材的正常
	// 路径，完成本来就晚于 load() 返回）就地执行、不额外推迟。
	//
	// - libraryLoader：取库通道的注入面（ServerTimeClock 先例）。eval 单测里
	//   Assets.loadLibrary 整体是死路（lime Assets.hx loadLibrary 的实现体
	//   全在 #if tools 分支里，eval 测试编译不带 tools——注册过的库也永不
	//   派发完成，容器内实测），测试借本缝喂可控 Future；null（生产缺省）时
	//   语义 = 走 Assets.loadLibrary，生产行为零差。
	// - pumpDeferred()：推迟队列的执行泵。生产由 armFramePump 挂的 stage
	//   一次性 ENTER_FRAME 驱动（「同一帧或下一帧」：监听在 load() 期间挂上，
	//   下一次帧广播必然在 load() 返回、调用栈整个退完之后，24fps 下一帧
	//   ≤42ms 不可感）；无帧循环的环境（eval 单测）走本显式入口
	//   （Scale9Skin.relayoutNow 先例：无帧循环的环境走显式收敛入口）。
	/** 取库注入缝：null = 生产通道（Assets.loadLibrary）；测试替换为可控
	 * Future 假件后用例收尾必须复位 null。 */
	public static var libraryLoader:String->lime.app.Future<openfl.utils.AssetLibrary> = null;

	/** 被推迟的完成/失败通知（到达序执行；快照清空式泵出，见 pumpDeferred）。 */
	private static var deferred:Array<Void->Void> = [];

	/** load() 库分支执行中：通知在这个窗口里到达 = 同步完成，必须推迟。
	 * 置位窗口内只跑 Future 注册（闭包只入队不跑用户代码），出不来异常；
	 * 嵌套 load 时保存复原，窗口不互相污染。 */
	private static var inLibraryLoad:Bool = false;

	/** 执行自上次泵以来被推迟的完成/失败通知。 */
	public static function pumpDeferred():Void {
		if (deferred.length == 0) {
			return;
		}
		// 快照清空再执行：执行中新推迟的（完成回调里再发起的加载）留待
		// 下一泵（生产＝下一帧），与帧推进粒度一致；泵过的不再重放
		var due:Array<Void->Void> = deferred;
		deferred = [];
		for (fn in due) {
			fn();
		}
	}

	// 推迟到 load() 返回之后执行；仍在 load() 库分支内（同步完成）的入队，
	// 否则（异步到达）就地执行
	private static function deferOrRun(fn:Void->Void):Void {
		if (inLibraryLoad) {
			deferred.push(fn);
			#if !eval
			armFramePump();
			#end
		} else {
			fn();
		}
	}

	#if !eval
	// 生产每帧驱动：队列首次非空时挂 stage 一次性 ENTER_FRAME，下帧泵空。
	// eval 单测无帧循环也不编译本段——泵只走 pumpDeferred 显式入口，
	// 时序由测试逐句钉死
	private static var framePumpArmed:Bool = false;

	private static function armFramePump():Void {
		if (framePumpArmed) {
			return;
		}
		var stage = openfl.Lib.current != null ? openfl.Lib.current.stage : null;
		if (stage == null) {
			// 生产不可达：openfl 生成的 DocumentClass 先 current.addChild(this)
			// 再 super()，根文档类构造器里 stage 已可用（FrameRateGlue 头注同
			// 证），而预载库在 openfl preloader 阶段（DocumentClass 之前）完成
			// ——任何走到 load() 的游戏代码 stage 都已在。真出现在这里＝无帧
			// 可泵的环境，队列留给显式 pumpDeferred，不静默丢
			return;
		}
		framePumpArmed = true;
		var once:openfl.events.Event->Void = null;
		once = function(param1:openfl.events.Event):Void {
			// 先摘自再泵：泵内新推迟的项会在 deferOrRun 里重新挂监听，
			// 等下一帧（见 pumpDeferred 快照语义）
			stage.removeEventListener(openfl.events.Event.ENTER_FRAME, once);
			framePumpArmed = false;
			pumpDeferred();
		};
		stage.addEventListener(openfl.events.Event.ENTER_FRAME, once);
	}
	#end

	public function new() {
		super();
	}

	// URL → 资产库 id：取 "module/" 之后的尾段，再取最后一个 "/" 后的文件名，
	// 去掉 .swf 后缀（module/main3_v_221.swf → main3_v_221）。不是 .swf 或不
	// 含 module/ 的返回 null。例外一：diy/board/ 下的看板素材与 diy/ 的装饰素材
	// 文件名同为纯数字（nc_data.php:2260 board/1.swf vs :51 diy/1.swf），文件名
	// id 会撞库——原版按整条 URL 网络加载没有这个问题，本地化后看板加 board_
	// 前缀消歧（libraries.xml 的 id="board_1" 同款）。例外二：mc/main/sound/
	// animal/<1|2>/s<cId>.swf 幼仔叫声两声道文件名相同（ShopSeedWindow.
	// onSoundClick/2 按声道目录拼 URL），同型撞名——加 snd1_/snd2_ 声道前缀
	// 消歧（libraries.xml 的 id="snd1_s1001"/"snd2_s1001" 同款，#89）。
	// 例外三（#459）：ui/farm/diy/ 装饰素材全族 734 件入库后，纯数字文件名
	// 与 module/ui/flower/ 的数字文件名撞库（flower/1.swf vs diy/1.swf，
	// 部署包两目录逐文件核实全数字），装饰照 board_ 先例加 diy_ 前缀消歧
	// （board 特判必须先于 diy 特判——diy/board/ 同含 diy/ 段，次序反了
	// 看板会错配成 diy_1）；flower 不加前缀——#459 只授权装饰让出裸数字
	// 号段，flower 的数字 id 由装饰让位后独占
	private static function libraryIdForUrl(url:String):String {
		if (url == null) {
			return null;
		}
		var marker:Int = url.indexOf("module/");
		if (marker == -1) {
			return null;
		}
		var tail:String = url.substr(marker + "module/".length);
		var slash:Int = tail.lastIndexOf("/");
		var filename:String = slash == -1 ? tail : tail.substr(slash + 1);
		if (!new EReg("\\.swf$", "i").match(filename)) {
			return null;
		}
		var id:String = filename.substr(0, filename.length - 4);
		if (tail.indexOf("diy/board/") != -1) {
			id = "board_" + id;
		} else if (tail.indexOf("ui/farm/diy/") != -1) {
			id = "diy_" + id;
		}
		if (tail.indexOf("sound/animal/1/") != -1) {
			id = "snd1_" + id;
		}
		if (tail.indexOf("sound/animal/2/") != -1) {
			id = "snd2_" + id;
		}
		return id;
	}

	override public function load(request:URLRequest, context:LoaderContext = null):Void {
		var libraryId:String = libraryIdForUrl(request.url);
		if (libraryId == null) {
			// 原版网络路径（本部署的加载链不会走到）
			super.load(request, context);
			return;
		}
		// #211 boot-stall 取证：module swf 加载的「已发起」记进注册表
		// （shim/LoadForensics，详见其头注）；注入命中时就此返回、不发起
		// Assets.loadLibrary——确定性复现「已发起、请求层从未见过」的 stall 形态
		if (LoadForensics.recordStart(libraryId, request.url)) {
			return;
		}
		// PORT-NOTE: 诊断打点，不改行为（// issue #275）——下面两个闭包挂在
		// lime Future 上（Assets.loadLibrary → lime 派发链无 catch），异常不经
		// LoaderInfo 钩子：经 guardNative 落 CAT_CRASH 后原样重抛（#274 闪退链
		// 同族缝，模块 swf 加载完成回调里的异常此前零记录）。
		// issue #470：闭包体经 deferOrRun——素材已载入时 Future 注册即同步
		// 回调（见类头），同步到达的通知推迟到 load() 返回之后的下一帧
		//（LoadForensics 终态与 COMPLETE/IO_ERROR 派发随推迟整体后移）；
		// 异步到达的照旧就地执行。注入缝见类头 libraryLoader。
		var future:lime.app.Future<openfl.utils.AssetLibrary> =
			libraryLoader != null ? libraryLoader(libraryId) : Assets.loadLibrary(libraryId);
		var prevInLoad:Bool = inLibraryLoad;
		inLibraryLoad = true;
		future.onComplete(function(lib) {
			deferOrRun(function() {
				DiagLog.guardNative(function() {
					LoadForensics.recordEnd(libraryId);
					var content = lib.getMovieClip("");
					// contentLoaderInfo 上补齐 LoadManager.processFile 读取的字段
					//（这些是 (default,null) 物理字段，各目标 Reflect 可写）
					Reflect.setField(this.contentLoaderInfo, "url", request.url);
					Reflect.setField(this.contentLoaderInfo, "applicationDomain", ApplicationDomain.currentDomain);
					Reflect.setField(this.contentLoaderInfo, "bytesLoaded", 1);
					Reflect.setField(this.contentLoaderInfo, "bytesTotal", 1);
					// content 字段、显示树挂载、COMPLETE 派发全走 openfl 原生完成路径
					//（Loader_onComplete：Loader.hx 的 content 装载段，内部 super.addChildAt
					// (content, 0) 从 Loader 自己出发、上溯到 DisplayObjectContainer）。
					// 不能在本子类里照抄 super.addChildAt：super 只上溯一层，这里命中的是
					// Loader 自己的 #2069 覆写（Flash 同款禁令：Loader 不许 addChild），
					// #21 attempt 2 的 CI web-smoke 就红在这（attachContent 抛
					// openfl.errors.Error #2069 → __openflFarmReady 永不置位）。Haxe 没有
					// super.super，经 @:access 调 openfl 的私有完成函数是唯一等价口。
					// super 调用/私有访问不能落在闭包里（Haxe 限制），抽成员方法。
					// openfl 版本耦合：Loader_onComplete 是 9.5.2 的私有函数名，升版若
					// 改名会编译红在这里（shim 定位就是这类版本胶水）。
					attachContent(content, libraryId);
				});
			});
		}).onError(function(e) {
			deferOrRun(function() {
				DiagLog.guardNative(function() {
					// #211：加载报错也是注册表终态（与完成区分，报告侧能看出 IOError 路径）
					LoadForensics.recordError(libraryId, e);
					this.contentLoaderInfo.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, Std.string(e)));
				});
			});
		});
		inLibraryLoad = prevInLoad;
	}

	// openfl 原生完成路径的落点（见上：super./@:access 不能出现在本地函数内）
	@:access(openfl.display.Loader)
	private function attachContent(content:DisplayObject, libraryId:String):Void {
		// #65 help.swf 帧脚本等价 + DefineEditText 文字修复：help 自带完整
		// AS3（非 #58 那种原语帧脚本），已 1:1 翻译成 help0316_fla 类，
		// 等价执行/文字 range 补洞归 HelpGuideWiring（why 见其头注；只按
		// help 库挂，不向同族 swf 扩散）。**必须先于 Loader_onComplete**：
		// openfl 9.5.2 Loader_onComplete（Loader.hx:783-784）为补
		// contentLoaderInfo.width/height 读 content.width/content.height，
		// 该读递归量测整棵子树、对每个文本字段触发 __updateLayout 真实布局
		// ——真机 41 条告警即此（#77 盲区二的真正闭合环：布局发生在 attach
		// 回调之前的完成路径里，attach 时刻再修已晚，洞已告警、布局组已
		// 残缺）。修复前置后，量测走到的都是补过洞的 range，告警 0。
		if (libraryId == "help" && Std.isOfType(content, MovieClip)) {
			HelpGuideWiring.attach(cast(content, MovieClip));
		}
		// #459 diy/213.swf 文档类帧脚本等价（位图遮罩配对）：与 help 同位、
		// 同先于 Loader_onComplete，why 见 shim/Diy213MaskWiring.hx 头注
		if (libraryId == "diy_213" && Std.isOfType(content, MovieClip)) {
			Diy213MaskWiring.attach(cast(content, MovieClip));
		}
		Loader_onComplete(content);
		// #58 帧脚本补偿（根时间轴场景）：getMovieClip("") 的根符号无
		// SymbolClass 名，导出器不给 scriptSource（AnimateLibraryExporter
		// 只对 SymbolClass 绑定名跑 FrameScriptParser）——根轴帧脚本（RedUp
		// 主轴末帧 dispatchEvent("end")）查表回挂，库无登记则无操作
		if (Std.isOfType(content, MovieClip)) {
			FrameScriptCompensation.attach(cast(content, MovieClip), libraryId, "");
		}
	}
}
