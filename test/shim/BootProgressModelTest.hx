package shim;

import utest.Assert;

/**
 * shim.BootProgressModel（issue #474：进入游戏时显示进度条和正在加载的内容，
 * 取代白屏）的纯逻辑契约：URL→项目归类计数、文案行选取与已等后缀、重试复位
 * 与旧代际忽略、移除时机状态机、背景铺盖几何。write-tests 阶段，对 throw
 * stub 失败。
 *
 * 被测是谁：issue #474 新增的启动进度画面（原版只有预加载器的一行 _text 静态
 * 文案、启动两段 CmdLoadFile 之间什么都不画，src/FarmLite.hx:402-434），原版
 * 没有此逻辑，行为需求以 issue #474 为准（所有者裁决），出处标 // issue #474；
 * URL/挂点/时序的形态是原版事实，出处标 legacy/翻译侧文件。显示层（android-only
 * 半透明底板 + 16 号居中文案 + 420×14 进度条、不拦点击、BootRetry 提示层恒在
 * 其上、真窗口首帧后 JNI hideBootCover 收原生启动图）与 FarmLite/
 * BackgroundScreen/CmdLoadFile 的逐处一行钩子归 implement 的
 * src/shim/BootProgress.hx，不进单测——画面面由 CI web-smoke/场景连拍不变 +
 * 所有者真机验收（白屏 0 帧、「地块浮在白底上」帧 0、进度从第一帧可见、
 * 25s 看门狗后重试可达）。BootRetry 既有测试不受本单影响（不动
 * BootRetryModel/BootRetry）。
 *
 * 一只钟：nowMs 一律 As3.getTimer() 运行毫秒（启动链自身计时同源，
 * src/FarmLite.hx:430 getTimer() 先例），模型不读真实时间、全部由本测试喂
 * 合成值（不 sleep）；无墙钟通道（无 cookie 窗口比较，不走 BootRetry 的
 * Date 通道）。代际不硬编码：onBootStart 的返回值喂回 onFileComplete，
 * 只钉「旧代际忽略」的关系语义。
 */
class BootProgressModelTest {
	public function new() {}

	// —— URL 词表（模型按全串 contains 版本无关词干归类，词干与项目表见
	// src/shim/BootProgressModel.hx 类头「项目表」节）——
	// xml 名在 xml.php URL 的 query 里、路径文件名只是 xml.php（按「文件名」
	// 匹配判不出，只能全串找词干）；基址形态＝AndroidBackend.rebase 的
	// <base>/home/qqfarm/core/（src/shim/AndroidBackend.hx:58-75；基址样例取
	// CI 后端 legacy/snapshot/README.md:20）；xml 三件 flashvar 原文
	// src/shim/FlashVars.hx:101-103（config_url/config_data/config_addon）；
	// lite_ui 相对路径原样不 rebase（src/FarmLite.hx:424）；资产 URL 出自
	// moduleList（legacy/deploy/QFarmFlash/source/core/source/xml/mod/
	// nc_main.php:10-13 的 $url/module/...）。形态混排（绝对/相对）钉
	// 「与目标无关的全串匹配」

	private static final URL_LOAD_MAIN:String = "http://127.0.0.1:8089/home/qqfarm/core/xml.php?mod=load_main_v_20120905.xml";
	private static final URL_DATA:String = "http://127.0.0.1:8089/home/qqfarm/core/xml.php?mod=data_zh_CN_v_20120905.xml";
	private static final URL_ADDON:String = "xml.php?mod=addon_v_20120905.xml";
	private static final URL_LITE_UI:String = "module/ui/lite_ui_v_0.swf";
	private static final URL_WATER:String = "http://127.0.0.1:8089/home/qqfarm/core/module/ui/water_ui_v_0.swf";
	private static final URL_FARMUI_FULL:String = "http://127.0.0.1:8089/home/qqfarm/core/module/ui/main/farmui_full_v_40.swf";
	private static final URL_FARMUI2:String = "http://127.0.0.1:8089/home/qqfarm/core/module/ui/main/farmui2_v_58.swf";
	private static final URL_MAIN3:String = "http://127.0.0.1:8089/home/qqfarm/core/module/main3_v_221.swf";

	// 完成通道 id（顺序测试用）：玩家数据走 onPlayerDataComplete 专用通道
	//（mync 是 CmdHttpRequest 不是文件，src/FarmLite.hx:410 的 CGI——URL 形态
	// 随 mode 前缀漂移、不进 URL 表）、启动主程序走 onMainProgramStarted
	//（startMain 原子起跑+完成）——其余按 URL 走 onFileComplete
	private static final PLAYER:String = "player";
	private static final MAIN_PROGRAM:String = "main";

	// —— URL→项目表（issue 测试清单第 1 条）——

	// 每条 URL 单独完成：进度恰跳该项目权重（词干不含版本号——xml.php 的 mod
	// 版本会漂移，nc_main.php:2 注释里的旧号 load_main_v_9.xml 就是实证，故加
	// 版本漂移行；权重出处 // issue #474 项目表，合计 100）
	public function test_url_to_item_table() {
		var cases:Array<{url:String, weight:Int, why:String}> = [
			{url: URL_LOAD_MAIN, weight: 10, why: "主配置（FlashVars.hx:101 config_url，rebase 后全 URL）"},
			{url: "xml.php?mod=load_main_v_9.xml", weight: 10, why: "主配置版本漂移（nc_main.php:2 旧号形态，词干不得含版本号）"},
			{url: URL_DATA, weight: 10, why: "作物资料（FlashVars.hx:102 config_data）"},
			{url: URL_ADDON, weight: 5, why: "活动配置（FlashVars.hx:103 config_addon，未 rebase 相对形态）"},
			{url: URL_LITE_UI, weight: 5, why: "开场界面（src/FarmLite.hx:424 相对路径原样）"},
			{url: URL_FARMUI_FULL, weight: 10, why: "农场界面一（nc_main.php:11）"},
			{url: URL_FARMUI2, weight: 10, why: "农场界面二（nc_main.php:12）"},
			{url: URL_WATER, weight: 5, why: "鱼塘素材（nc_main.php:13）"},
			{url: URL_MAIN3, weight: 10, why: "游戏程序（nc_main.php:10）"},
		];
		for (c in cases) {
			var model = new BootProgressModel();
			var epoch = model.onBootStart(0);
			// 完成计数不看阶段（请求存在过即计数，见 stub 类头「项目表」节末），
			// 故本表不喂 onStage2Start 也能计——阶段归属只进文案判定
			model.onFileComplete(c.url, epoch);
			Assert.equals(c.weight, model.percent(), c.why);
		}
	}

	// 未命中词干一律忽略、进度纹丝不动（mync 的 URL 形态随 mode 前缀漂移
	// （src/FarmLite.hx:352-366）且走 onPlayerDataComplete 专用通道，进 URL 表
	// 必误伤；loading2/shop/decorate/warehouse 是非启动资产（nc_main.php:7/
	// :16-18，进农场后按需/异步加载））
	public function test_unknown_urls_are_ignored() {
		var unknown:Array<{url:String, why:String}> = [
			{url: "mync.php?mod=user&act=run", why: "玩家数据 CGI（weibo/xy 形态，src/FarmLite.hx:353/:364）——不进 URL 表"},
			{url: "qzone.qqmync.php?mod=user&act=run", why: "玩家数据 CGI（qzone 前缀形态，src/FarmLite.hx:359-360）"},
			{url: "module/loading2_v_3.swf", why: "原版预加载器 loading swf（nc_main.php:7），不在 issue 项目表"},
			{url: "http://127.0.0.1:8089/home/qqfarm/core/module/ui/shop_v_7.swf", why: "商店异步模块（nc_main.php:16）"},
			{url: "module/ui/decorate_v_0.swf", why: "装饰模块（nc_main.php:17）"},
			{url: "module/ui/warehouse_v_23.swf", why: "仓库模块（nc_main.php:18）"},
			{url: "xml.php?mod=nc_main", why: "模块清单请求形态（legacy/snapshot/README.md:20），不在项目表"},
		];
		for (u in unknown) {
			var model = new BootProgressModel();
			var epoch = model.onBootStart(0);
			model.onStage2Start(0);
			model.onFileComplete(u.url, epoch);
			Assert.equals(0, model.percent(), u.why);
			Assert.isTrue(model.shouldShow(), u.why + "：未知完成不得顺带收画面");
		}
	}

	// 同一 URL 完成两次只计一次（issue 测试清单「重复完成计一次」；真机形态：
	// 重试外同 boot 内 LoadManager 不会重发同一 URL，此行防计数侧漏记）
	public function test_duplicate_completion_counts_once() {
		var model = new BootProgressModel();
		var epoch = model.onBootStart(0);
		model.onFileComplete(URL_FARMUI_FULL, epoch);
		model.onFileComplete(URL_FARMUI_FULL, epoch);
		Assert.equals(10, model.percent(), "farmui_full 两次只计 10");
		model.onFileComplete(URL_LOAD_MAIN, epoch);
		model.onFileComplete(URL_LOAD_MAIN, epoch);
		Assert.equals(20, model.percent(), "load_main 两次只再计 10");
	}

	// —— 计数不变式（issue 测试清单「任意顺序」）——

	// 任意完成顺序：进度只增不减、十项全完成=100（真实链 LoadManager 并行
	// 在飞、完成序不定；权重和 100 见 stub 类头项目表）
	public function test_any_completion_order_is_monotonic_and_reaches_100() {
		var idsStraight:Array<String> = [PLAYER, URL_LOAD_MAIN, URL_DATA, URL_LITE_UI, URL_ADDON, URL_WATER, URL_FARMUI_FULL, URL_FARMUI2, URL_MAIN3, MAIN_PROGRAM];
		var idsReverse:Array<String> = idsStraight.copy();
		idsReverse.reverse();
		var idsMixed:Array<String> = [URL_MAIN3, PLAYER, URL_FARMUI2, URL_DATA, URL_ADDON, URL_LOAD_MAIN, URL_WATER, URL_FARMUI_FULL, URL_LITE_UI, MAIN_PROGRAM];
		for (ids in [idsStraight, idsReverse, idsMixed]) {
			var model = new BootProgressModel();
			var epoch = model.onBootStart(0);
			model.onStage2Start(0);
			var prev = 0;
			for (i in 0...ids.length) {
				completeAs(model, epoch, ids[i]);
				Assert.isTrue(model.percent() >= prev, '第 ${i} 项完成后进度不得回落');
				prev = model.percent();
			}
			Assert.equals(100, model.percent(), "十项全完成=权重和 100");
		}
	}

	// —— 文案选取（issue：并发行任务取未完成里权重最大者）——

	// 按 issue 表声明顺序走完一遍：起跑→玩家数据→主配置→作物资料→lite_ui→
	// （阶段衔接亚帧空档 fallback）→阶段二起跑→farmui_full→farmui2→main3→
	// water→addon→（全完成 fallback）→启动主程序。同权并列取表声明序先者
	//（主配置先于作物资料、farmui 先于 main3、addon 先于 water）；「正在加载
	// 农场界面　60%」是 issue 例句原样
	public function test_status_line_walks_issue_table_in_declaration_order() {
		var model = new BootProgressModel();
		var epoch = model.onBootStart(0);
		Assert.isTrue(model.shouldShow());
		Assert.equals("正在读取你的农场　0%", model.statusLine(0));
		model.onPlayerDataComplete();
		Assert.equals("正在读取游戏配置　25%", model.statusLine(0));
		model.onFileComplete(URL_LOAD_MAIN, epoch);
		Assert.equals("正在读取作物资料　35%", model.statusLine(0));
		model.onFileComplete(URL_DATA, epoch);
		Assert.equals("正在加载开场界面　45%", model.statusLine(0));
		model.onFileComplete(URL_LITE_UI, epoch);
		Assert.equals("正在布置农场　50%", model.statusLine(0));
		model.onStage2Start(0);
		Assert.equals("正在加载农场界面　50%", model.statusLine(0));
		model.onFileComplete(URL_FARMUI_FULL, epoch);
		Assert.equals("正在加载农场界面　60%", model.statusLine(0));
		model.onFileComplete(URL_FARMUI2, epoch);
		Assert.equals("正在加载游戏程序　70%", model.statusLine(0));
		model.onFileComplete(URL_MAIN3, epoch);
		Assert.equals("正在读取活动配置　80%", model.statusLine(0));
		model.onFileComplete(URL_WATER, epoch);
		Assert.equals("正在读取活动配置　85%", model.statusLine(0));
		model.onFileComplete(URL_ADDON, epoch);
		Assert.equals("正在布置农场　90%", model.statusLine(0));
		model.onMainProgramStarted();
		Assert.equals("正在布置农场　100%", model.statusLine(0));
		// 完成事件本身永不收画面（移除只认 sceneReady×背景，见下节）
		Assert.isTrue(model.shouldShow());
	}

	// 文案只看「已起跑未完成」集合：阶段二没起跑时权重 10 的 farmui 不得抢走
	// 文案——真机慢点常是 mync CGI（后端一次等了 20s），此时屏上必须是
	// 「正在读取你的农场」而不是还没发出的资产请求（真实链 checkStart 双条件
	// 门保证阶段二必在阶段一全完成后才起跑，src/FarmLite.hx:438-446）
	public function test_unstarted_stage2_items_cannot_steal_the_label() {
		var model = new BootProgressModel();
		var epoch = model.onBootStart(0);
		model.onFileComplete(URL_LOAD_MAIN, epoch);
		model.onFileComplete(URL_DATA, epoch);
		model.onFileComplete(URL_LITE_UI, epoch);
		Assert.equals("正在读取你的农场　25%", model.statusLine(2000));
		Assert.equals("正在读取你的农场（已等 4 秒）　25%", model.statusLine(4000));
	}

	// —— 已等后缀（issue：某项等待超 3 秒附「（已等 N 秒）」，例 8 秒）——

	// 阈值边界逐字：2999 无、恰 3000 出「（已等 3 秒）」、issue 例的 8 秒落在
	// 8000-8999、floor 取整；全角括号、数字两侧各一空格（// issue #474 例句
	// 「正在读取你的农场（已等 8 秒）」）
	public function test_waited_seconds_suffix_threshold_and_wording() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		Assert.equals("正在读取你的农场　0%", model.statusLine(2999));
		Assert.equals("正在读取你的农场（已等 3 秒）　0%", model.statusLine(3000));
		Assert.equals("正在读取你的农场（已等 8 秒）　0%", model.statusLine(8200));
		Assert.equals("正在读取你的农场（已等 12 秒）　0%", model.statusLine(12500));
	}

	// 已等时长自「所属阶段起跑」计（请求发出就在等），不是自「成为当前文案」
	// 计：阶段二项目也不继承阶段一的年龄（自 onStage2Start 重新起算）
	public function test_waited_age_counts_from_item_stage_start() {
		var model = new BootProgressModel();
		var epoch = model.onBootStart(0);
		model.onPlayerDataComplete();
		Assert.equals("正在读取游戏配置（已等 10 秒）　25%", model.statusLine(10000));
		var model2 = new BootProgressModel();
		var epoch2 = model2.onBootStart(0);
		model2.onPlayerDataComplete();
		model2.onFileComplete(URL_LOAD_MAIN, epoch2);
		model2.onFileComplete(URL_DATA, epoch2);
		model2.onFileComplete(URL_LITE_UI, epoch2);
		model2.onStage2Start(5000);
		Assert.equals("正在加载农场界面　50%", model2.statusLine(7999));
		Assert.equals("正在加载农场界面（已等 3 秒）　50%", model2.statusLine(8000));
	}

	// fallback 文案（「正在布置农场」，阶段衔接空档/全完成后的占位）不带已等
	// 后缀——它代表的启动主程序项已原子完成、不是等待中的请求（agent 裁决，
	// stub 类头裁决项节）
	public function test_fallback_label_never_carries_waited_suffix() {
		var model = new BootProgressModel();
		var epoch = model.onBootStart(0);
		model.onPlayerDataComplete();
		model.onFileComplete(URL_LOAD_MAIN, epoch);
		model.onFileComplete(URL_DATA, epoch);
		model.onFileComplete(URL_LITE_UI, epoch);
		Assert.equals("正在布置农场　50%", model.statusLine(60000));
		model.onStage2Start(0);
		model.onFileComplete(URL_ADDON, epoch);
		model.onFileComplete(URL_WATER, epoch);
		model.onFileComplete(URL_FARMUI_FULL, epoch);
		model.onFileComplete(URL_FARMUI2, epoch);
		model.onFileComplete(URL_MAIN3, epoch);
		model.onMainProgramStarted();
		Assert.equals("正在布置农场　100%", model.statusLine(60000));
	}

	// —— 重试（issue 硬要求：进度归零；旧代际通知忽略，复用 guardBootCallback
	// 的代际语义——onFileComplete 是唯一挂在闸外的挂点）——

	// 重试＝重走 boot（bootRetryRelaunch 不销毁旧 CmdLoadFile、在飞请求照旧
	// 派发 COMPLETE，src/FarmLite.hx:544-577 只拆 liteUI/计时器）：进度归零、
	// 文案回表头、画面随新 boot 保持；旧代际的迟到文件完成必须忽略（否则旧
	// boot 的 main3 落地会把新 boot 永久抬前 10%——只增不减下再无回落机会）；
	// 新代际照常计
	public function test_retry_resets_progress_and_ignores_stale_generation() {
		var model = new BootProgressModel();
		var e1 = model.onBootStart(0);
		model.onStage2Start(100);
		model.onPlayerDataComplete();
		model.onFileComplete(URL_LOAD_MAIN, e1);
		model.onFileComplete(URL_MAIN3, e1);
		Assert.equals(45, model.percent(), "25+10+10");
		var e2 = model.onBootStart(200);
		Assert.equals(0, model.percent(), "重试归零");
		Assert.isTrue(model.shouldShow(), "画面随新 boot 保持（移除只认 sceneReady×背景）");
		Assert.equals("正在读取你的农场　0%", model.statusLine(200));
		model.onFileComplete(URL_MAIN3, e1);
		Assert.equals(0, model.percent(), "旧代际的迟到完成忽略");
		model.onFileComplete(URL_LOAD_MAIN, e1);
		Assert.equals(0, model.percent(), "旧代际的迟到完成忽略（阶段一项同理）");
		model.onFileComplete(URL_LOAD_MAIN, e2);
		Assert.equals(10, model.percent(), "新代际照常计");
		model.onPlayerDataComplete();
		Assert.equals(35, model.percent(), "新代际的玩家数据照常计");
	}

	// —— 移除时机（issue：sceneReady 单独太早——还有「地块浮在白底上」帧；
	// 双条件后一帧移除、绝不与条件成立同帧；bg 失败与 5s 兜底）——

	// sceneReady 单独不移除（issue 点名）：bg 未到的整个窗口进度画面必须盖着
	public function test_scene_ready_alone_does_not_remove() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		Assert.isTrue(model.shouldShow(), "bg 未到不得揭盖");
		model.onFrame(2000);
		Assert.isTrue(model.shouldShow());
		model.onFrame(4999);
		Assert.isTrue(model.shouldShow(), "5s 兜底前最后一帧仍盖着");
	}

	// 背景事件单独（无 sceneReady）永不移除：放置、失败两形态同判
	public function test_background_events_alone_do_not_remove() {
		var m1 = new BootProgressModel();
		m1.onBootStart(0);
		m1.onBackgroundPlaced();
		m1.onFrame(999999);
		Assert.isTrue(m1.shouldShow(), "bg 放置单独不移除");
		var m2 = new BootProgressModel();
		m2.onBootStart(0);
		m2.onBackgroundFailed();
		m2.onFrame(999999);
		Assert.isTrue(m2.shouldShow(), "bg 失败单独不移除");
	}

	// 双条件 sceneReady→bg 放置：条件成立的那一步不移除，下一帧才收（issue
	// 硬要求「绝不同帧」——同帧揭盖会露出半装配场景）
	public function test_scene_ready_then_background_removes_at_next_frame() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		model.onBackgroundPlaced();
		Assert.isTrue(model.shouldShow(), "条件成立的栈内不得同帧移除");
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
	}

	// 双条件反过来 bg→sceneReady 同判（真实链 bg 是场景装配后异步加载，
	// 两种到达序都得收口）
	public function test_background_then_scene_ready_removes_at_next_frame() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onBackgroundPlaced();
		model.onSceneReady(1000);
		Assert.isTrue(model.shouldShow());
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
	}

	// bg 加载失败是双条件的等价完成者（issue 兜底一）：sceneReady 后失败，
	// 下一帧收
	public function test_background_failure_after_scene_ready_removes_at_next_frame() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		model.onBackgroundFailed();
		Assert.isTrue(model.shouldShow());
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
	}

	// bg 失败早于 sceneReady：等 sceneReady 到再随帧收——提前揭盖会露出本单
	// 要杀的白帧，而 sceneReady 就在眼前且不被 bg 阻塞（agent 裁决，stub
	// 类头裁决项节）
	public function test_background_failure_before_scene_ready_waits_for_scene_ready() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onBackgroundFailed();
		model.onFrame(500);
		Assert.isTrue(model.shouldShow(), "bg 失败单独不移除");
		model.onSceneReady(1000);
		Assert.isTrue(model.shouldShow(), "条件成立栈内不得同帧移除");
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
	}

	// 5s 兜底（issue 兜底二）：sceneReady 后满 5000ms、bg 仍无音讯，首个到点
	// 的帧收口（时间谓词不是事件，帧即判即收——等下一帧没有语义收益）
	public function test_five_second_fallback_after_scene_ready_removes() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		model.onFrame(5999);
		Assert.isTrue(model.shouldShow(), "差 1ms 未满 5s 仍盖着");
		model.onFrame(6000);
		Assert.isFalse(model.shouldShow(), "满 5s 的首个帧边界收口");
	}

	// 移除后 bg 的后续通知（换装/失败重试）不得复活画面（issue 验收「移除后
	// 不再出现」；真机 BackgroundScreen 换背景会再走 replaceDecorate 的
	// DECOR_INDEX_BG 分支，src/module/mainScene/background/BackgroundScreen.hx:396）
	public function test_background_notification_after_removal_does_not_reshow() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		model.onBackgroundPlaced();
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
		model.onBackgroundPlaced();
		Assert.isFalse(model.shouldShow(), "移除后的 bg 放置通知不得复活");
		model.onBackgroundFailed();
		Assert.isFalse(model.shouldShow(), "移除后的 bg 失败通知不得复活");
		model.onFrame(999999);
		Assert.isFalse(model.shouldShow());
	}

	// REMOVED 是终态：一切事件 no-op 含 onBootStart——真机移除后没有再走
	// boot() 的路径（重试层只看门狗/错误分支可达、都在场景就绪前，移除必在
	// 其后；Activity 重建＝进程重启＝新模型实例），防御位同 BootRetry 的
	// test_error_after_scene_ready_is_out_of_scope
	public function test_removed_model_is_terminal() {
		var model = new BootProgressModel();
		model.onBootStart(0);
		model.onSceneReady(1000);
		model.onBackgroundPlaced();
		model.onFrame(1100);
		Assert.isFalse(model.shouldShow());
		model.onBootStart(999999);
		Assert.isFalse(model.shouldShow(), "终态不再随 boot 复活");
		model.onStage2Start(999999);
		model.onPlayerDataComplete();
		model.onFileComplete(URL_MAIN3, 999999);
		Assert.isFalse(model.shouldShow());
	}

	// —— IDLE（出厂/早退路径）——

	// 未起跑不显示、一切事件 no-op：openByFlashVar/snowSlide 两道早退闸在
	// notifyBootStart 之前 return（src/FarmLite.hx:385-400），早退是原版的
	// 正常出口/拦截面，不盖进度画面、原版 _text 错误文案保留（BootRetry 同款
	// 起跑闸裁决）
	public function test_fresh_model_is_idle_until_boot_start() {
		var model = new BootProgressModel();
		Assert.isFalse(model.shouldShow());
		Assert.equals(0, model.percent());
		model.onStage2Start(0);
		model.onFileComplete(URL_LOAD_MAIN, 0);
		model.onPlayerDataComplete();
		model.onMainProgramStarted();
		model.onSceneReady(0);
		model.onBackgroundPlaced();
		model.onFrame(100);
		Assert.isFalse(model.shouldShow(), "未起跑的任何事件不得点亮画面");
		Assert.equals(0, model.percent(), "未起跑的完成不得计数");
	}

	// —— 背景启动图铺盖几何（issue 测试清单收尾；资产 boot/bg.jpg 2400×1080
	// 由另行 PR 入库，本表把尺寸入参化钉公式、不钉资产）——

	// 铺满全屏、居中、超边裁切：scale=max(screenW/imgW, screenH/imgH) 保证
	// 等比且两向盖住；x/y=(screen−尺寸)/2 居中、负值即两侧对称裁边。issue
	// 点名四个屏全走高边分支，加一行超宽钉 max 的宽边分支（缺它时「只按高
	// 适配」也能全绿——公式没钉死）
	public function test_bg_cover_rect_geometry_table() {
		var cases:Array<{sw:Float, sh:Float, expScale:Float, expX:Float, expY:Float, expW:Float, expH:Float, why:String}> = [
			{sw: 2340.0, sh: 1080.0, expScale: 1.0, expX: -30.0, expY: 0.0, expW: 2400.0, expH: 1080.0, why: "2340×1080 真机屏（issue 点名；宽差 60 两侧各裁 30）"},
			{sw: 2400.0, sh: 1080.0, expScale: 1.0, expX: 0.0, expY: 0.0, expW: 2400.0, expH: 1080.0, why: "2400×1080 恰同尺寸（issue 点名）"},
			{sw: 1920.0, sh: 1080.0, expScale: 1.0, expX: -240.0, expY: 0.0, expW: 2400.0, expH: 1080.0, why: "1920×1080（issue 点名；两侧各裁 240）"},
			{sw: 1440.0, sh: 1080.0, expScale: 1.0, expX: -480.0, expY: 0.0, expW: 2400.0, expH: 1080.0, why: "4:3 1440×1080（issue 点名 4:3）"},
			{sw: 1024.0, sh: 768.0, expScale: 768.0 / 1080.0, expX: (1024.0 - 2400.0 * (768.0 / 1080.0)) / 2.0, expY: 0.0, expW: 2400.0 * (768.0 / 1080.0), expH: 768.0, why: "4:3 1024×768（issue 点名 4:3；高边分支缩放、上下无裁）"},
			{sw: 2560.0, sh: 1080.0, expScale: 2560.0 / 2400.0, expX: 0.0, expY: (1080.0 - 1080.0 * (2560.0 / 2400.0)) / 2.0, expW: 2560.0, expH: 1080.0 * (2560.0 / 2400.0), why: "2560×1080 超宽（非点名屏，钉 max 宽边分支；h=1152 上下各裁 36）"},
		];
		for (c in cases) {
			var r = BootProgressModel.bgCoverRect(2400.0, 1080.0, c.sw, c.sh);
			Assert.floatEquals(c.expScale, r.scale, 1e-4, c.why + "：scale");
			Assert.floatEquals(c.expW, r.w, 1e-4, c.why + "：w");
			Assert.floatEquals(c.expH, r.h, 1e-4, c.why + "：h");
			Assert.floatEquals(c.expX, r.x, 1e-4, c.why + "：x");
			Assert.floatEquals(c.expY, r.y, 1e-4, c.why + "：y");
			// 「铺盖」一词的机器面：两向都盖住、居中、等比（期望值钉公式，
			// 这里钉语义）
			Assert.isTrue(r.w >= c.sw && r.h >= c.sh, c.why + "：两向都盖住");
			Assert.floatEquals((c.sw - r.w) / 2.0, r.x, 1e-4, c.why + "：水平居中");
			Assert.floatEquals((c.sh - r.h) / 2.0, r.y, 1e-4, c.why + "：垂直居中");
			Assert.floatEquals(r.w / 2400.0, r.h / 1080.0, 1e-7, c.why + "：等比不变形");
		}
	}

	// 顺序测试的三通道分流（通道常量注见上）
	private static function completeAs(model:BootProgressModel, epoch:Int, id:String):Void {
		if (id == PLAYER) {
			model.onPlayerDataComplete();
		} else if (id == MAIN_PROGRAM) {
			model.onMainProgramStarted();
		} else {
			model.onFileComplete(id, epoch);
		}
	}
}
