package support;

import sys.io.File;

/**
 * nc_data.php 的 asset 表解析：进程内缓存的单份共享实现（issue #526）。
 *
 * 【为什么存在】FDogMaterialLibrariesTest 与 shim.DogFrameScriptCompensationTest
 * 各自用 `<asset id="(\d+)" src="([^"]+)"/>` 的 /g EReg.map 扫整个
 * nc_data.php（896,920 字节）——eval 上这个写法一次 14 秒（2026-12-31
 * 实测），FDog 五个用例各调一遍（64.5s）、狗帧脚本测试四个用例同病
 *（46.6s），两测试合计 111 秒里九成是同一个表被反复重解。
 * DecorAssetReconcileTest 的 assetTable 早已用切片法解决同一问题（38ms，
 * 见其函数头注：eval 的 matchedRight 每次把余串整段复制，5920 行 ×
 * 990KB 是 O(n·k)），本类把该判式提为共享单份并加进程内缓存——两测试
 * 原来的正则 map 与切片法逐条等价（`<asset id="` 字面量含引号，不可能
 * 出现在 src 值域内；文档序遍历与 947 重复键末写覆盖两侧一致，出处
 * DecorAssetReconcileTest.hx 头注），行为不变。
 *
 * 【缓存的只读契约】返回的 Map 是同一实例，调用方只读——不得 set/remove
 *（当前消费方都只 get；写入方请自行复制）。nc_data.php 是 legacy 只读
 * 输入，测试进程内不失效。
 */
class NcAssets {
	public static final NC_DATA_PATH:String = "legacy/deploy/QFarmFlash/source/core/source/xml/mod/nc_data.php";

	static var tableCache:Map<String, String> = null;

	/** assets 表：asset id → src（nc_data.php:48-5971 `<asset id src/>` 行；
	 * 表内有一处 id 重复（947 两行同 src，配置原文如此），后写覆盖同值无害。
	 * 判式与 DecorAssetReconcileTest.assetTable 逐字相同（切片法），差别只在
	 * 本版进程内缓存——同一进程第二次起零成本。 */
	public static function assetTable():Map<String, String> {
		if (tableCache != null) {
			return tableCache;
		}
		var text = File.getContent(NC_DATA_PATH);
		var table:Map<String, String> = new Map<String, String>();
		var re:EReg = new EReg('^([0-9]+)" src="([^"]+)"/>', "");
		var pieces:Array<String> = text.split('<asset id="');
		for (i in 1...pieces.length) {
			if (re.match(pieces[i])) {
				table.set(re.matched(1), re.matched(2));
			}
		}
		tableCache = table;
		return table;
	}
}
