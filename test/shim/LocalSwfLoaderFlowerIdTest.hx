package shim;

import utest.Assert;

/**
 * shim.LocalSwfLoader.libraryIdForUrl 的鲜花映射钉（issue #521 write-tests）。
 *
 * 恒绿钉（修复前后都必须绿）：flower → 裸数字 id 是 #459 定下的现状——
 * 装饰加 diy_ 前缀让出裸数字号段、flower 独占（LocalSwfLoader.hx:139-140
 * 注；已有 LocalSwfLoaderIdTest.test_existing_mappings_are_unchanged 钉
 * flower/20 → "20"、test_decoration_board_flower_same_number_ids_are_
 * distinct 钉 flower/7 → "7"）。本单（#521）不动映射、只把 20 件花束 swf
 * 按该规则入库——这里钉的是入库面用的映射形状不许漂，FlowerAssetReconcile
 * Test 的声明不变量（id == libraryIdForUrl(运行期 URL)）以它为同一条公式。
 * 被测的是 shim——原版没有的东西，行为出处 // issue #521 测试要求原文
 * 「libraryIdForUrl：module/ui/flower/5.swf → 5，与 diy_5、board_5 不同」。
 */
@:access(shim.LocalSwfLoader) // libraryIdForUrl 是 private static（LocalSwfLoaderIdTest 同款）
class LocalSwfLoaderFlowerIdTest {
	public function new() {}

	// // issue #521 点名行：花束 5（allflower.php:8 "5" => array("fId"=>5,
	// 灿烂微笑）→ FlowerPlayer.hx:71 swfUrl = "module/ui/flower/5.swf"。
	// 两种 URL 形态各钉一行：绝对占位 host（映射只看 module/ 尾段，
	// LocalSwfLoaderBoardIdTest 同款）与运行期相对形态（flowerPath 后端
	// 原文 "module/ui/flower"（WarehouseModel.hx:1025 拼接），Utils.
	// addPrefix 前就是裸相对串——映射对两形态同判）
	public function test_flower_urls_map_to_bare_number_ids() {
		var rows:Array<{url:String, id:String, why:String}> = [
			{url: "http://x/module/ui/flower/5.swf", id: "5",
				why: "issue #521 点名行：花束 5 灿烂微笑（allflower.php:8）"},
			{url: "module/ui/flower/5.swf", id: "5",
				why: "运行期相对形态（FlowerPlayer.hx:71 swfUrl 拼装原样，addPrefix 前的裸串）"}
		];
		for (r in rows) {
			Assert.equals(r.id, LocalSwfLoader.libraryIdForUrl(r.url), '${r.why} url=${r.url}');
		}
	}

	// // issue #521 测试要求原文「与 diy_5、board_5 不同」——同号装饰/看板/
	// 鲜花三族互异（#459 三族同号互异钉的 5 号位补充：装饰 diy_ 前缀
	//（LocalSwfLoader.hx:158-159）、看板 board_ 前缀先于 diy 特判（:156-157，
	// 次序反了看板错配 diy_5 装错图，撞库不 404）、鲜花裸数字独占号段）
	public function test_flower_5_id_differs_from_diy_5_and_board_5() {
		var flower:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/flower/5.swf");
		var diy:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/5.swf");
		var board:String = LocalSwfLoader.libraryIdForUrl("http://x/module/ui/farm/diy/board/5.swf");
		Assert.equals("5", flower, "花束 URL 必须映射裸数字（flower 独占号段，无前缀）");
		Assert.equals("diy_5", diy, // #459 装饰消歧规则（LocalSwfLoader.hx:158-159）
			"装饰 URL 保持 diy_ 前缀（现有映射不变面）");
		Assert.equals("board_5", board, // #509/#459 前看板先例（LocalSwfLoader.hx:156-157）
			"看板 URL 保持 board_ 前缀（现有映射不变面）");
		Assert.isTrue(flower != diy && flower != board && diy != board,
			'同号三族 id 必须互异：flower=${flower} diy=${diy} board=${board}');
	}
}
