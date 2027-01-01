package shim;

import utest.Assert;

/**
 * shim.LocalSwfLoader.libraryIdForUrl 的看板映射钉（issue #509 write-tests）。
 * 被测的是 shim——原版没有的东西，行为出处 // issue #509 测试要求原文
 * 「libraryIdForUrl：diy/board/5.swf → board_5，与 diy/5.swf 的 id 不同」。
 *
 * 恒绿钉（修复前后都必须绿）：diy/board/ → board_N 的特判在 #459 之前就是
 * board_ 先例（LocalSwfLoader.hx:129-131 例外一），本单（#509）不动映射、
 * 只把 34 件看板 swf 按该规则入库——这里钉的是入库面用的映射形状不许漂。
 * 已有覆盖面：LocalSwfLoaderIdTest.test_board_prefix_wins_over_diy_prefix
 * 钉 board_1 与 board_7、CropLifecycleLibrariesTest.test_board_url_maps_to_
 * disambiguated_library 钉 board_1 不与 diy_1 相撞；本文件补 issue 点名的
 * board_5 与本单新入库的 90020/90473 两位号段（两位纯数字与五位活动号位
 * 两种形态都钉一行，防止入库时前缀规则走形）。
 *
 * URL 形态：assets 表 src 带 $url（服务端 common.php:15-17 替换成部署绝对
 * 形态，CropLifecycleLibrariesTest:52 同款出处）；映射只看 module/ 尾段，
 * host 用占位值。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（LocalSwfLoaderIdTest 同款）
class LocalSwfLoaderBoardIdTest {
	public function new() {}

	// // issue #509 测试要求原文「diy/board/5.swf → board_5」+ 本单入库件全
	// 号段抽查（两位数字 5、既有入库件 1、四位 90020、五位 90473）
	public function test_board_urls_map_to_board_prefixed_ids() {
		var rows:Array<{url:String, id:String, why:String}> = [
			// issue #509 点名行：boards 90005（nc_data.php:5981）→ asset 1727
			//（:2283）→ $url/module/ui/farm/diy/board/5.swf——告示牌页第 5 格
			{url: "http://x/module/ui/farm/diy/board/5.swf", id: "board_5", why: "issue #509 点名：boards 90005 → asset 1727（nc_data.php:2283）board/5.swf"},
			// 现有入库件不变面（#509 前唯一入库件，libraries.xml:855）：boards
			// 90001（nc_data.php:5977）→ asset 1719（:2260）
			{url: "http://x/module/ui/farm/diy/board/1.swf", id: "board_1", why: "现有入库件不变（boards 90001 → asset 1719，nc_data.php:2260）"},
			// 本单新入库的四位号段（boards 90020 一路同行 :2295 → board/90020.swf）
			{url: "http://x/module/ui/farm/diy/board/90020.swf", id: "board_90020", why: "本单新入库四位号段（boards 90020 → asset 4125，nc_data.php:2295）"},
			// 本单新入库的末三件（boards 90473 豐收女神 :6009 → asset 7379400
			// :2318 → board/90473.swf）
			{url: "http://x/module/ui/farm/diy/board/90473.swf", id: "board_90473", why: "本单新入库末三件（boards 90473 → asset 7379400，nc_data.php:2318）"}
		];
		for (r in rows) {
			Assert.equals(r.id, LocalSwfLoader.libraryIdForUrl(r.url), '${r.why} url=${r.url}');
		}
	}

	// // issue #509 测试要求原文「与 diy/5.swf 的 id 不同」——同号看板/装饰
	// 互异（LocalSwfLoader.hx:156-157 board 特判先于 :158-159 diy 特判，
	// 次序反了看板会错配成 diy_5 装错图，撞库不 404）
	public function test_board_5_id_differs_from_diy_5() {
		var board:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/board/5.swf");
		var diy:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/5.swf");
		Assert.equals("board_5", board, "看板 URL 必须映射 board_ 前缀");
		Assert.equals("diy_5", diy, // #459 装饰消歧规则（LocalSwfLoader.hx:158-159）
			"装饰 URL 保持 diy_ 前缀（现有映射不变面）");
		Assert.isTrue(board != diy, "同号看板与装饰必须映射到不同库名（撞库不 404、装错图）");
	}
}
