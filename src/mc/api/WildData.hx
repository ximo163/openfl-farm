package mc.api;

import openfl.events.EventDispatcher;

/**
 * mc.api.WildData —— WildData.as 的签名面 stub（原类归「野兽/野生动物」
 * 子系统后续片充真身——非 issue #88 范围；#88 命令层 MainCommand 的
 * getUserMaterialFn/crystalFn/saleAllMaterialFn 触碰 reloadCrystal 与
 * UserCrystal 写入面）。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/api/WildData.as。
 */
@:keep
class WildData extends EventDispatcher {
	// WildData.as:8
	private static var _instance:WildData;

	// WildData.as:11-15
	public static final CRYSTAL_CHANGE:String = "crystal_change";
	public static final CRYSTAL_LOADING:String = "crystal_loading";
	public static final CRYSTAL_ERROR:String = "crystal_errror";

	// WildData.as:17（public static var reloadCrystal:Boolean = true——
	// 原文初值照抄）
	public static var reloadCrystal:Bool = true;

	// WildData.as:19-23（backing——原文 private）
	private var _crystalsLoading:Bool = false;
	private var _crystalsError:String;
	private var _crystals:Array<Dynamic>;

	public function new() {
		super();
	}

	// WildData.as:29-36
	public static function getInstance():WildData {
		if (_instance == null) {
			_instance = new WildData();
		}
		return _instance;
	}
}
