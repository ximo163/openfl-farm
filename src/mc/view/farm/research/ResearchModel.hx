package mc.view.farm.research;

import common.LocalData;
import openfl.events.EventDispatcher;
import openfl.events.IEventDispatcher;
import shim.As3;

/**
 * mc.view.farm.Research.ResearchModel —— ResearchModel.as 的签名面 stub
 * （原类 619 loc，归「科研所」子系统后续片充真身——spec/modules/pasture.json
 * 科研所条目；issue #87 只保 GetCropID.idToDiyUrl2 编译链用到的成员面：
 * gi/UpdataW2/UpdataP2/canGetDenAnimal/canGetShedAnimal，签名逐字取自
 * 反编译原文、行号对应 ResearchModel.as）。其余成员（含 UpdataW2/UpdataP2
 * 的 setter——原文带 ResearchEvent 派发，事件类同属科研所片）随科研所片
 * 补全，本 stub 整体届时由该片的真身替换。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/Research/ResearchModel.as。
 *
 * PORT-NOTE(命名)：原包 `mc.view.farm.Research` 的 Research 段首字母大写，
 * Haxe 包段必须小写开头，落 `research`（类名不变——lessons 的
 * windowControl/monthend 同款先例，deviations 候选）。
 * PORT-NOTE：gi 的调用在 idToDiyUrl2 里不可空（`int(_loc4_) > 8` 才进
 * 分支、生产 gi() 恒非 null）——单例骨架本身无外部依赖，按原文译出；
 * 四位成员体空（抛 not implemented），idToDiyUrl2 的 lv>8 科研态分支
 * 在科研所片落地前不可达（调用方养殖场装饰加载链同属后续片）。
 */
@:keep
class ResearchModel extends EventDispatcher {
	// ResearchModel.as:16（原文拼写 intence，照抄）
	private static var intence:ResearchModel;

	// ResearchModel.as:111/121（backing）
	private var _updataW2:Array<Dynamic>;
	private var _updataP2:Array<Dynamic>;

	// ResearchModel.as:189-193（ctor(param1:IEventDispatcher = null)——
	// 原文还建 ResearchController(:191)，科研所片依赖，stub 略）
	public function new(param1:IEventDispatcher = null) {
		super(param1);
	}

	// ResearchModel.as:195-202
	public static function gi():ResearchModel {
		if (intence == null) {
			intence = new ResearchModel();
		}
		return intence;
	}

	// ResearchModel.as:398-401/:396 附近 setter（UpdataW2 存取——setter
	// 派发 UPDATA_DEN；原 #87 stub 体掷 not implemented，#88 命令层
	// MainCommand.getCropStatusAllFn/runFn 写入科研槽需要真身语义——backing
	// 直存 + 事件派发照原文）
	public var UpdataW2(get, set):Array<Dynamic>;

	private function get_UpdataW2():Array<Dynamic> {
		return this._updataW2;
	}

	private function set_UpdataW2(param1:Array<Dynamic>):Array<Dynamic> {
		this._updataW2 = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
		return param1;
	}

	// ResearchModel.as:465-468/:212-216（UpdataP2 存取——setter 派发
	// UPDATA_SHED；同 UpdataW2 条）
	public var UpdataP2(get, set):Array<Dynamic>;

	private function get_UpdataP2():Array<Dynamic> {
		return this._updataP2;
	}

	private function set_UpdataP2(param1:Array<Dynamic>):Array<Dynamic> {
		this._updataP2 = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
		return param1;
	}

	// ResearchModel.as:486-496
	public function canGetDenAnimal(param1:Int):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// ResearchModel.as:558-568
	public function canGetShedAnimal(param1:Int):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// —— issue #88 命令层（FarmCommand/MainCommand）触碰面增补 ——

	// ResearchModel.as:497（backing——_tempupdate）
	private var _tempupdate:Dynamic;

	// ResearchModel.as:507（backing——_denshed）
	private var _denshed:Dynamic;

	// ResearchModel.as:181/183/113（backing——UpdataW/UpdataP/isDen）
	private var _updataW:Dynamic;
	private var _updataP:Dynamic;
	private var _isden:Bool = false;

	// ResearchModel.as:117-123（public 直存字段——bgLv/needMoney 原文即
	// 公开普通字段，MainCommand 窝棚扩建合成物件读取）
	public var needLev:Float = 0;
	public var bgLv:Dynamic;
	public var needMoney:Float = 0;

	// ResearchModel.as:450-453/:512-515（tempUpdate 存取——原文直存直读）
	public var tempUpdate(get, set):Dynamic;

	private function get_tempUpdate():Dynamic {
		return this._tempupdate;
	}

	private function set_tempUpdate(param1:Dynamic):Dynamic {
		this._tempupdate = param1;
		return param1;
	}

	// ResearchModel.as:460-463/:523-526（DenShedLevel 存取——原文直存直读）
	public var DenShedLevel(get, set):Dynamic;

	private function get_DenShedLevel():Dynamic {
		return this._denshed;
	}

	private function set_DenShedLevel(param1:Dynamic):Dynamic {
		this._denshed = param1;
		return param1;
	}

	// ResearchModel.as:234-238/:209-212（UpdataP 存取——setter 派发
	// ResearchEvent UPDATA_SHED）
	public var UpdataP(get, set):Dynamic;

	private function get_UpdataP():Dynamic {
		return this._updataP;
	}

	private function set_UpdataP(param1:Dynamic):Dynamic {
		this._updataP = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_SHED));
		return param1;
	}

	// ResearchModel.as:340-344/:220-223（UpdataW 存取——setter 派发
	// ResearchEvent UPDATA_DEN）
	public var UpdataW(get, set):Dynamic;

	private function get_UpdataW():Dynamic {
		return this._updataW;
	}

	private function set_UpdataW(param1:Dynamic):Dynamic {
		this._updataW = param1;
		dispatchEvent(new ResearchEvent(ResearchEvent.UPDATA_DEN));
		return param1;
	}

	// ResearchModel.as:455-459（isDen 存取——原文直存直读）
	public var isDen(get, set):Bool;

	private function get_isDen():Bool {
		return this._isden;
	}

	private function set_isDen(param1:Bool):Bool {
		this._isden = param1;
		return param1;
	}

	// ResearchModel.as:403-419（openFirstBox——窝棚等级首开礼包策略请求；
	// 真身依赖 FRequest，stub 体空：策略请求属科研所片充真身时恢复）
	public function openFirstBox():Void {}

	// ResearchModel.as:589-597（isOpenFirstUpdateTip——窝/棚 9 级首升提示
	// 判定，纯逻辑原文照译）
	public function isOpenFirstUpdateTip():Bool {
		if (As3.intOf(Reflect.field(this.DenShedLevel, "den")) == 9 && LocalData.reclaimType == 3
			|| As3.intOf(Reflect.field(this.DenShedLevel, "shed")) == 9 && LocalData.reclaimType == 4) {
			return true;
		}
		return false;
	}
}
