package shim;

import utest.Assert;

/**
 * shim.LocalSwfLoader.libraryIdForUrl 的撞名消歧契约（issue #459 write-tests
 * 阶段，对未修复实现失败——此时 diy/ 装饰 URL 还映射为裸数字文件名）。
 * 被测的是 shim——原版没有的东西，行为出处 // issue #459；原版网络加载按
 * 整条 URL 取件没有撞名问题（LocalSwfLoader.hx 类头例外注），消歧是本地化
 * 引入的平台胶水。
 *
 * 出处链（issue #459 要什么 1 原文）：「库 id 目前是纯数字文件名（id="1"）。
 * 确认 732 个数字不会与别的目录撞名；module/ui/flower/ 也是数字文件名，会撞。
 * 要撞就照 board_ 的先例给装饰加前缀，并同步改 LocalSwfLoader.libraryIdForUrl
 * 和现有的 4 个 id。」——撞名事实核实（write-tests 阶段）：
 * module/ui/farm/diy/ 与 module/ui/flower/ 两边都是纯数字文件名（diy/1.swf
 * vs flower/1.swf，部署包逐目录 ls：diy/ 762 件 .swf 全数字、flower/ 20 件
 * .swf 全数字），flower 素材以后按同类单入库时裸数字 id 必撞——装饰加
 * diy_ 前缀（board_ 先例：目录名加下划线，diy/board/ → board_N 同款推导
 * diy/ → diy_N）。
 *
 * 表驱动三扇门：
 * - 装饰行（红面）：diy/<n>.swf → diy_<n>（修复前映射裸数字必红）；
 *   diy/board/ 先看 board 特判不被 diy 特判吞掉（同目录前缀链的次序契约——
 *   实现若把 diy/ 特判放在 board 特判前，board/1.swf 会错配成 diy_1）。
 * - 三族同名互异（红面）：issue 测试要求原文「装饰、看板、鲜花三类同名数字
 *   文件得到互不相同的 id」——修复前 diy/1 与 flower/1 同得 "1" 必红。
 * - 既有消歧行（恒绿钉，issue 测试要求原文「现有用例不变」）：board_/snd1_/
 *   snd2_ 前缀、非 diy 路径不特判、非 .swf 返 null——修复不许碰这些映射。
 *
 * 既有用例覆盖面说明：CropLifecycleLibrariesTest.test_board_url_maps_to_
 * disambiguated_library 已钉 board/1.swf → board_1 且与 diy/1.swf 的 id 互异
 *（它的 notEquals 修复前后都成立），本文件补的是装饰自身的 diy_ 前缀形状、
 * 三族同号互异、board 先于 diy 的次序与「现有映射不变」的负向面。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（SceneDecorLibrariesTest 同款）
class LocalSwfLoaderIdTest {
	public function new() {}

	// 装饰行（issue #459 要什么 1）：diy/<n>.swf → diy_<n>。URL 取运行期真实
	// 形态——idToDiyUrl2（legacy/decompiled/main3_v_221/scripts/common/
	// GetCropID.as:102-103）经 Utils.addPrefix 后拼出的绝对 URL；映射只看
	// module/ 尾段，host 用占位值。
	public function test_decoration_urls_map_to_diy_prefixed_ids() {
		var rows:Array<{url:String, id:String, why:String}> = [
			// 启动四件（uid=1 快照装饰，SceneDecorLibrariesTest 同链）——
			// 修复前映射裸数字 "1".."4"（libraries.xml:37/101-103 同名 id），必红
			{url: "http://x/module/ui/farm/diy/1.swf", id: "diy_1", why: "背景 田园风光（nc_data.php:6781 item 1 → asset 945 → :51）"},
			{url: "http://x/module/ui/farm/diy/2.swf", id: "diy_2", why: "房子 茅草屋（item 2 → asset 948）"},
			{url: "http://x/module/ui/farm/diy/3.swf", id: "diy_3", why: "栅栏 木桩栅栏（item 3 → asset 951）"},
			{url: "http://x/module/ui/farm/diy/4.swf", id: "diy_4", why: "狗屋 茅草狗屋（item 4 → asset 954）"},
			// issue #459 现象节的私人天台预览件——预览加载 module/ui/farm/diy/989.swf
			//（nc_data.php:7515 item 989 私人天台（type 1）→ asset 26879（:2244）
			// → $url/module/ui/farm/diy/989.swf；write-tests 普查核实引用链。注意
			// 不是 item 24 绿色木狗窝——它的 asset_id.m 恰为 989，是资产表 id 与
			// 文件名撞号的巧合，不指向本 swf）
			{url: "http://x/module/ui/farm/diy/989.swf", id: "diy_989", why: "item 989 私人天台（issue #459 现象：预览加载 989.swf）"},
			// 豁免件：无文件不入库，但映射形状照样受消歧约束（配置引用链还在，
			// 哪天文件补回来直接按此 id 入库）
			{url: "http://x/module/ui/farm/diy/627.swf", id: "diy_627", why: "item 627 粉笔栅栏（部署包缺文件，豁免登记）"}
		];
		for (r in rows) {
			Assert.equals(r.id, LocalSwfLoader.libraryIdForUrl(r.url), '${r.why} url=${r.url}');
		}
	}

	// board 先于 diy 的次序契约（issue #459 照 board_ 先例消歧的实现面）：
	// diy/board/<n>.swf 的路径同时含 diy/ 与 board/ 两段——diy 特判若抢先，
	// 看板会错配成 diy_1 而丢掉 board_ 前缀（撞库复辟：diy/1.swf 与
	// diy/board/1.swf 都成 diy_1）。两行钉死两端。
	public function test_board_prefix_wins_over_diy_prefix() {
		// // issue #459 先例保持：diy/board/1.swf → board_1（nc_data.php:2260
		// asset 1719，boards 90001；修复前后都必须绿——现有用例不变面）
		Assert.equals("board_1", LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/board/1.swf"));
		// 互异钉：同号看板与装饰不得同 id（修复前 diy/1 → "1"、board/1 →
		// "board_1" 本就互异——本行恒绿；真正的红面在下行三族同号）
		Assert.notEquals(LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/board/1.swf"),
			LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/1.swf"),
			"同号看板与装饰必须映射到不同库名");
	}

	// 三族同名互异（issue #459 测试要求原文）：装饰、看板、鲜花三类同名数字
	// 文件得到互不相同的 id。修复前 diy/7 与 flower/7 同得 "7"（装饰未加前缀），
	// 三选二即撞——必红。
	// flower 行 pin 裸数字 "7"：issue 只授权给装饰加前缀（「给装饰加前缀」），
	// flower 的映射本单不动——装饰让出裸数字后 flower 独占该号段，三族互异成立。
	public function test_decoration_board_flower_same_number_ids_are_distinct() {
		var diy:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/7.swf");
		var board:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/board/7.swf");
		// module/ui/flower/ 也是数字文件名（issue #459 要什么 1 原文「会撞」；
		// 部署包 ls 核实 flower/1.swf..20.swf 全数字）
		var flower:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/flower/7.swf");
		Assert.equals("diy_7", diy, "装饰同号件必须带 diy_ 前缀");
		Assert.equals("board_7", board, "看板同号件保持 board_ 前缀（现有用例不变面）");
		Assert.equals("7", flower, // issue #459 只给装饰加前缀，flower 映射不动（裸数字号段由装饰让出）
			"flower 映射本单不动：裸数字文件名（issue 只授权装饰加前缀）");
		var ids:Array<String> = [diy, board, flower];
		for (i in 0...ids.length) {
			for (j in (i + 1)...ids.length) {
				Assert.isTrue(ids[i] != ids[j],
					'三族同号 id 必须互异：[${ids.join(",")}] 的第 ${i + 1}/${j + 1} 项相撞');
			}
		}
	}

	// 现有映射不变面（issue #459 测试要求原文「现有用例不变」的负向钉——
	// 修复只许加 diy 特判，不许动其余映射。本组修复前后都必须绿）：
	public function test_existing_mappings_are_unchanged() {
		var rows:Array<{url:String, id:String, why:String}> = [
			// 叫声双声道消歧（#89，LocalSwfLoader.hx 类头例外二）
			{url: "http://x/module/mc/main/sound/animal/1/s1001.swf", id: "snd1_s1001", why: "成年叫声（GetCropID 声道 1）"},
			{url: "http://x/module/mc/main/sound/animal/2/s1001.swf", id: "snd2_s1001", why: "幼仔叫声（GetCropID 声道 2）"},
			// 非 diy 数字文件名不特判：flower/20.swf → "20"（三族互异号段归 flower）
			{url: "http://x/module/ui/flower/20.swf", id: "20", why: "flower 数字文件名不特判（issue 只授权装饰前缀）"},
			// 非数字 diy 无关路径照文件名原形（映射总规则：module/ 尾段文件名去 .swf）
			{url: "http://x/module/ui/shop_v_7.swf", id: "shop_v_7", why: "商店模块（nc_main.php:16 moduleList）"},
			{url: "http://x/module/ui/main/farmui_full_v_40.swf", id: "farmui_full_v_40", why: "农场主 UI 库"}
		];
		for (r in rows) {
			Assert.equals(r.id, LocalSwfLoader.libraryIdForUrl(r.url), '${r.why} url=${r.url}');
		}
		// 非 .swf 返 null（装饰小图 jpg 仍走网络，不入本地化域——issue #459
		// 边界「小图（.jpg）仍从后端取，不打包」的映射面）
		Assert.isNull(LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/1.jpg"),
			"diy 小图 jpg 不属于 swf 库映射域");
		// 不含 module/ 的 URL 返 null（映射域外，走原版网络路径）
		Assert.isNull(LocalSwfLoader.libraryIdForUrl("http://x/static/diy/1.swf"),
			"非 module/ 路径不属于库映射域");
	}
}
