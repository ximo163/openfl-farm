package mc.view.main.levelup;

import openfl.display.Sprite;

/**
 * mc.view.main.levelup.SeedItemRender —— SeedItemRender.as 的签名面 stub
 * （issue #90 write-tests 立，implement 充真身）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/levelup/SeedItemRender.as
 * （52 行——新解锁种子条目：GAP_ROW 76 行距常量；setData 写 nameTxt=
 * cName、MaterialLoaderProxy setContent("1",cId) 入 holder 位；按
 * GetCropID.getHouse(cId)=="窝" 取 HouseIcon1 否则 HouseIcon2 挂
 * (53,48)）。
 */
@:keep
class SeedItemRender extends Sprite {
	// SeedItemRender.as:12
	public static final GAP_ROW:Int = 76;

	// 私有件签名面（SeedItemRender.as:14-16 字段声明逐字）——stub 期不
	// 装配，write-tests 经 @:access 注入测试件：_data 是 ctor 入参种子
	// 行（cId/cName/cLevel…）；_ui 是 Update.seedsRender 素材（具名子件
	// nameTxt/holder 时间轴通道）。
	private var _data:Dynamic;
	private var _ui:Sprite;

	public function new(param1:Dynamic) {
		super();
	}

	// SeedItemRender.as:26-48（setData——nameTxt 写 cName；MaterialLoaderProxy
	// setContent("1",cId)；getHouse(cId)=="窝" 取 HouseIcon1 否则 HouseIcon2
	// 挂 (53,48)）
	private function setData():Void {
		throw new openfl.errors.Error("not implemented");
	}
}
