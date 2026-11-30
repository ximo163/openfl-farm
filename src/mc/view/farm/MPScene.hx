package mc.view.farm;

import MaoPaoFlag;
import common.MaterialLib;
import mc.model.MainData;
import mc.model.MData;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import shim.As3;

/**
 * mc.view.farm.MPScene —— MPScene.as 逐句对应（issue #87「数据」片立的
 * 签名面 stub，#92 implement 充真身）。冒泡旗场景：ctor 取 MaoPaoFlag
 * 素材、监听 OPEN_MAOPAO/CURRENT_USER_CHANGE，showMP 按 mpData 落位
 * 播旗、hideMP 清 mpData。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/MPScene.as。
 *
 * PORT-NOTE(talkInfo 真类型写)：原文 `this._mpFlag.talkInfo = ...` 是对
 * 素材剪辑的动态属性写——MaoPaoFlag 在本仓有同名翻译类（src/MaoPaoFlag.hx，
 * ABC FVar talkInfo 落实例字段），getMaterial("MaoPaoFlag") 经域解析到的
 * 就是它，按三选一铁规走 cast 真类型字段写（LandTalkTip 先例），不落
 * ClipProps 侧表。
 */
@:keep
class MPScene extends Sprite {
	// MPScene.as:13-15
	public static final MAO_PAO:String = "maopao";
	public static final OPEN_MAOPAO:String = "openMP";

	// MPScene.as:17-19
	private var mainData:MainData;
	private var _mpFlag:MovieClip;

	// MPScene.as:21-30（ctor——MaoPaoFlag 素材、OPEN_MAOPAO/CURRENT_
	// USER_CHANGE 监听、整层禁鼠标）
	public function new() {
		super();
		this._mpFlag = cast MaterialLib.getInstance().getMaterial("MaoPaoFlag");
		this.mainData = MData.getInstance().mainData;
		this.mainData.addEventListener(MPScene.OPEN_MAOPAO, this.showMP);
		this.mainData.addEventListener(MainData.CURRENT_USER_CHANGE, this.hideMP);
		this.mouseChildren = false;
		this.mouseEnabled = false;
	}

	// MPScene.as:32-47（showMP——mpData 空收旗；有数据挂旗、按 vx/vy
	// 落位、talkInfo 兜空串、gotoAndPlay(2)）
	private function showMP(param1:Event = null):Void {
		if (this.mainData.mpData == null) {
			if (this._mpFlag.parent != null) {
				this._mpFlag.parent.removeChild(this._mpFlag);
			}
			return;
		}
		addChild(this._mpFlag);
		this._mpFlag.x = Reflect.field(this.mainData.mpData, "vx");
		this._mpFlag.y = Reflect.field(this.mainData.mpData, "vy");
		cast(this._mpFlag, MaoPaoFlag).talkInfo = As3.or(Reflect.field(this.mainData.mpData, "talkInfo"), "");
		this._mpFlag.gotoAndPlay(2);
	}

	// MPScene.as:49-52（hideMP——清 mpData 触发模型 setter 自派）
	private function hideMP(param1:Event = null):Void {
		this.mainData.mpData = null;
	}
}
