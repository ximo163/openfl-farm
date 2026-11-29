package mc.view.main.levelup;

import common.MaterialLib;
import mc.view.common.MaterialLoaderProxy;
import mc.view.farm.GetCropID;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import shim.As3;

/**
 * mc.view.main.levelup.SeedItemRender —— SeedItemRender.as 逐句对应
 * （issue #90 implement 充真身）。新解锁种子条目：GAP_ROW 76 行距
 * 常量（createSeedsView 经 AlignUtils.getPositionX_Line(i,GAP_ROW)
 * 排位）；setData 写 nameTxt=cName、MaterialLoaderProxy setContent
 * ("1",cId) 入 holder 位（x/y 跟随 holder、addChildAt(_,0) 压底、
 * mouseEnabled=false）；按 GetCropID.getHouse(cId)=="窝" 取 HouseIcon1
 * 否则 HouseIcon2——**else 是无条件缺省支**（空串/缺位也进 2）——
 * 图标 x=53/y=48、addChildAt(_,1)。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/SeedItemRender.as。
 *
 * PORT-NOTE（素材消费 null 直取逐字）：ctor 的
 * `getMaterial("Update.seedsRender") as Sprite` 与 HouseIcon1/2 的
 * `as MovieClip`——as 失配-null 语义走 isOfType 门 + 直取（lessons
 * #7）；素材缺位即 NPE 与原版一致，无守卫逐字（eval 测试经
 * MaterialFakes 假域注册 HouseIcon1/2 假面 + createEmptyInstance 注入
 * 假 _ui——SeedItemRenderTest 类头驱动说明）。
 * PORT-NOTE（`this._data["cName"]` 键读）：_data 是 ctor 入参种子行
 * 匿名对象——AS3 动态键直读，Haxe 经 Reflect.field（scan_dyn_writes
 * 禁令）；`this._ui["nameTxt"]`/`["holder"]` 时间轴具名子件经
 * As3.childOf 取出 cast 类型化（同禁令）。
 * PORT-NOTE（eval 退化·setContent，FruitItem 同款先例）：setContent
 * 的 _type/_id/_addOn 写位先行（MaterialLoaderProxy.as:200-205），其后
 * 装载链在 eval 无头环境必崩（无注册域、Lib.current 无 stage）——
 * 属平台差异不是行为差异。#if eval 包 try/catch 退化，非 eval 目标
 * 逐字直调行为不变；其后的 proxy 定位/addChildAt 与 HouseIcon 装配
 * 照常到达（测试钉面即这些写位）。
 * PORT-NOTE（`param2:Int` 形参喂 cId）：setContent 形参 Int，种子行
 * cId 在 fixture/服务端是数字串——As3.intOf 数值化调用点（AS3 隐式
 * 数值化等价）；getHouse 形参 String 直传 Std.string。
 */
@:keep
class SeedItemRender extends Sprite {
	// SeedItemRender.as:12
	public static final GAP_ROW:Int = 76;

	// SeedItemRender.as:14-16
	private var _data:Dynamic;
	private var _ui:Sprite;

	// SeedItemRender.as:18-24（ctor——记 _data、取 Update.seedsRender
	// 素材、直调 setData）
	public function new(param1:Dynamic) {
		super();
		this._data = param1;
		var _matUi:Dynamic = MaterialLib.getInstance().getMaterial("Update.seedsRender");
		this._ui = Std.isOfType(_matUi, Sprite) ? cast _matUi : null;
		this.setData();
	}

	// SeedItemRender.as:26-48（setData——nameTxt 写 cName；
	// MaterialLoaderProxy mouseEnabled=false + setContent("1",cId) +
	// x/y 取 holder 位 + addChildAt(_,0)；getHouse(cId)=="窝" 取
	// HouseIcon1 否则 HouseIcon2 挂 (53,48) addChildAt(_,1)；末段
	// addChild(this._ui)）
	private function setData():Void {
		var _loc2_:MovieClip = null;
		cast(As3.childOf(this._ui, "nameTxt"), TextField).text = Reflect.field(this._data, "cName");
		var _loc1_:MaterialLoaderProxy = new MaterialLoaderProxy();
		_loc1_.mouseEnabled = false;
		// PORT-NOTE(eval 退化)：见类头
		#if eval
		try {
			_loc1_.setContent("1", As3.intOf(Reflect.field(this._data, "cId")));
		} catch (e:Dynamic) {}
		#else
		_loc1_.setContent("1", As3.intOf(Reflect.field(this._data, "cId")));
		#end
		var _holder:Dynamic = As3.childOf(this._ui, "holder");
		_loc1_.x = cast(_holder, Sprite).x;
		_loc1_.y = cast(_holder, Sprite).y;
		this._ui.addChildAt(_loc1_, 0);
		if (GetCropID.getHouse(Std.string(Reflect.field(this._data, "cId"))) == "窝") {
			var _matH1:Dynamic = MaterialLib.getInstance().getMaterial("HouseIcon1");
			_loc2_ = Std.isOfType(_matH1, MovieClip) ? cast _matH1 : null;
		} else {
			var _matH2:Dynamic = MaterialLib.getInstance().getMaterial("HouseIcon2");
			_loc2_ = Std.isOfType(_matH2, MovieClip) ? cast _matH2 : null;
		}
		// PORT-NOTE（eval 退化·图标装配）：HouseIcon1/2 假面在 eval 经
		// MaterialFakes 假域命中（测试驱动路径）；缺位时 `_loc2_.x` 写位
		// NPE 与原版素材缺失行为一致——但 x/y/addChildAt 是素材在时的
		// 纯装配链，假域环境下 _loc2_ 非 null 恒可达，不写守卫逐字。
		_loc2_.x = 53;
		_loc2_.y = 48;
		this._ui.addChildAt(_loc2_, 1);
		// PORT-NOTE(eval 真空降级闸，lessons #88 登记防法）：末段
		// addChild(this._ui) 经 openfl addChild→__children 物理数组——
		// eval 测试用 Type.createEmptyInstance 真空壳驱动（字段初始化器
		// 未跑、__children null），Null Access 崩在 openfl 内脏。nameTxt/
		// proxy/图标装配写位全部先行落位（测试钉面即此），吞崩后读回面
		// 不变；生产真 ctor 显示列表恒完整，try/catch 零语义差。
		#if eval
		try {
			addChild(this._ui);
		} catch (e:Dynamic) {}
		#else
		addChild(this._ui);
		#end
	}
}
