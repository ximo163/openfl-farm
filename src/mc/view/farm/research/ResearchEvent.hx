package mc.view.farm.research;

import openfl.events.Event;

/**
 * mc.view.farm.Research.ResearchEvent —— ResearchEvent.as 的签名面 stub
 * （科研所片真身待译——非 issue #88 范围；#88 命令层 FarmCommand 构造/监听
 * 该事件：ctor 建事件、`_loc2_.data = param1` 写载荷、监听
 * UPDATEDENSHED_SUCESS）。事件类型常量是真值非 stub、data 存取照原文
 * （getter/setter 即私有位直存直读，ResearchEvent.as:43-53），命令层
 * 触碰面即全类载荷面。签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchEvent.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（ResearchModel 同款先例）。
 */
@:keep
class ResearchEvent extends Event {
	// ResearchEvent.as:18
	public static final OPEN_WINDOW:String = "openWindow";

	// ResearchEvent.as:20
	public static final UPDATA_DEN:String = "updataDen";

	// ResearchEvent.as:22
	public static final UPDATA_SHED:String = "updataShed";

	// ResearchEvent.as:24
	public static final UPDATEDENSHED_SUCESS:String = "UPDATEDENSHED_SUCESS";

	// ResearchEvent.as:26
	public static final MUCH_CATCH_CGI:String = "MUCH_CATCH_CGI";

	// ResearchEvent.as:28
	public static final DENSHED_OPEN:String = "den_shed_open";

	// ResearchEvent.as:30
	public static final UPDATA_HOUR_GLASS_NUM_0:String = "updatahourglassnum0";

	// ResearchEvent.as:32
	public static final UPDATA_HOUR_GLASS_NUM:String = "updatahourglassnum";

	// ResearchEvent.as:34
	public static final DENSHED_UPDATE:String = "DENSHED_UPDATE";

	// ResearchEvent.as:36
	public static final DENSHED_RESEARCH_ANIMAL:String = "DENSHED_RESEARCH_ANIMAL";

	// ResearchEvent.as:38
	public static final DENSHED_RESEARCH_CHANGE:String = "DENSHED_RESEARCH_CHANGE";

	// ResearchEvent.as:40
	public static final DENSHED_RESEARCH_SHOUCOMPLETE:String = "DENSHED_RESEARCH_SHOUCOMPLETE";

	// ResearchEvent.as:42
	public static final DENSHED_RESEARCH_SHOUCOMPLETE_OK:String = "DENSHED_RESEARCH_SHOUCOMPLETE_OK";

	// ResearchEvent.as:28（私有位）
	private var _data:Dynamic;

	// ResearchEvent.as:30-33
	public function new(param1:String, param2:Bool = false, param3:Bool = false) {
		super(param1, param2, param3);
	}

	// ResearchEvent.as:183-186 / :43-48（data 存取——原文直存直读）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		return this._data;
	}

	private function set_data(param1:Dynamic):Dynamic {
		this._data = param1;
		return param1;
	}
}
