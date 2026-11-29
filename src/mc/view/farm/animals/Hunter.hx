package mc.view.farm.animals;

import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.geom.Rectangle;

/**
 * mc.view.farm.animals.Hunter —— Hunter.as 的签名面 stub（issue #91
 * write-tests 立，implement 充真身——猎人场景件 407 loc：工资工状态机
 * work/stopWork + 台词 mp + 游走 changeState，显示片为主）。签名逐字
 * 取自 legacy/decompiled/Master2_v_142/scripts/mc/view/farm/animals/Hunter.as。
 */
@:keep
class Hunter extends Sprite {
	// Hunter.as:30（canWork——公共普通字段）
	public var canWork:Bool = true;

	// Hunter.as:58-66（ctor——场景初始化；stub 期不掷——ctor 仅显
	// 示链，签名面即可）
	public function new() {
		super();
	}

	// Hunter.as:68-89（mp——台词冒泡：GetCropID.getHunterMP 取文案写
	// mainData.mpData {talkInfo,vx,vy}）
	public function mp(param1:String = "work"):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:121-136（setState——层件换装，param1==4 → 5+param2 偏
	// 移档）
	public function setState(param1:Int, param2:Int = 0):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:170-183（work——canWork&&canMove 闸后 Timer(100) 起工）
	public function work(param1:openfl.events.MouseEvent = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:143-168（stopWork——罢工静置）
	public function stopWork():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:224-231（stop——停工静置）
	public function stop(param1:openfl.events.MouseEvent = null):Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:185-222（changeState——随机游走换向 ±1.5，随机面不可
	// 测，签名存档）
	public function changeState():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:261-265（clear——清场）
	public function clear():Void {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:233-259/:261（skin 写访问器——层件收割入 _layerArray
	// 后 canWork=true）
	public var skin(never, set):MovieClip;

	private function set_skin(param1:MovieClip):MovieClip {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:138-141/:297-300（data 存取——原文直存直读）
	public var data(get, set):Dynamic;

	private function get_data():Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	private function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// Hunter.as:330-337（childBounds——skin 包围盒或 null）
	public var childBounds(get, never):Rectangle;

	private function get_childBounds():Rectangle {
		throw new openfl.errors.Error("not implemented");
	}
}
