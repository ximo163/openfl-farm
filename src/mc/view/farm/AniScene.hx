package mc.view.farm;

import common.LocalData;
import common.MaterialLib;
import mc.control.ViewControl;
import openfl.display.Loader;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.URLRequest;
import shim.As3;

/**
 * mc.view.farm.AniScene —— AniScene.as 逐句对应（issue #92 implement
 * 充真身）。窝/棚升级动画场景：reclaimType 映射素材（1|3→"Upgrade1"
 * 左翻 x665 y380、2|4→"Upgrade2" x310 y350），upgrade_start/upgrade_end
 * 事件对，升级 swf 经 Loader 装载后域推进 MaterialLib。
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/AniScene.as。
 *
 * PORT-NOTE(load-swf)：`new Loader()` → shim.LocalSwfLoader（CLAUDE.md
 * 加载链映射：module/mc/... upgrade 库本地化命中，不走网络路径——
 * ShopSeedWindow 同款先例）。`param1.currentTarget.applicationDomain`
 * 经 Reflect.field 读 contentLoaderInfo 属性。
 */
@:keep
class AniScene extends Sprite {
	// AniScene.as:17-19
	private var _loader:Loader;
	private var _ani:MovieClip;

	// AniScene.as:21-24
	public function new() {
		super();
	}

	// AniScene.as:26-29（onIOError——装载失败清 loader，下次 addAni 重走装载）
	private function onIOError(param1:IOErrorEvent):Void {
		this._loader = null;
	}

	// AniScene.as:31-40（onAniComplete——动画在场则摘 COMPLETE 监听、
	// 收剪辑、派 upgrade_end）
	private function onAniComplete(param1:Event = null):Void {
		if (As3.truthy(this._ani) && As3.truthy(this._ani.parent)) {
			this._ani.removeEventListener(Event.COMPLETE, this.onAniComplete);
			removeChild(this._ani);
			this._ani = null;
			ViewControl.getInstance().dispatchEvent(new Event("upgrade_end"));
		}
	}

	// AniScene.as:42-68（startUpgrage——reclaimType→素材/坐标/翻转映射）
	private function startUpgrage():Void {
		var _loc1_:Int = 0;
		this.onAniComplete();
		if (LocalData.reclaimType == 3 || LocalData.reclaimType == 1) {
			_loc1_ = 1;
		} else if (LocalData.reclaimType == 4 || LocalData.reclaimType == 2) {
			_loc1_ = 2;
		}
		this._ani = cast MaterialLib.getInstance().getMaterial("Upgrade" + _loc1_);
		addChild(this._ani);
		ViewControl.getInstance().dispatchEvent(new Event("upgrade_start"));
		if (LocalData.reclaimType == 2 || LocalData.reclaimType == 4) {
			this._ani.x = 310;
			this._ani.y = 350;
		}
		if (LocalData.reclaimType == 1 || LocalData.reclaimType == 3) {
			this._ani.scaleX = -1;
			this._ani.x = 665;
			this._ani.y = 380;
		}
	}

	// AniScene.as:70-77（playAni——起播 + COMPLETE 收尾监听）
	public function playAni():Void {
		if (this._ani != null) {
			this._ani.play();
			this._ani.addEventListener(Event.COMPLETE, this.onAniComplete);
		}
	}

	// AniScene.as:79-92（addAni——首唤装载 upgrade 模块 swf，再唤直开）
	public function addAni():Void {
		if (this._loader == null) {
			this._loader = new shim.LocalSwfLoader();
			this._loader.contentLoaderInfo.addEventListener(Event.COMPLETE, this.onComp);
			this._loader.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, this.onIOError);
			this._loader.load(new URLRequest(Reflect.field(mc.control.MainCommand.getModule2Url("upgrade"), "url")));
		} else {
			this.startUpgrage();
		}
	}

	// AniScene.as:94-98（onComp——加载域并进 MaterialLib 后开演）
	private function onComp(param1:Event):Void {
		MaterialLib.getInstance().push(Reflect.field(param1.currentTarget, "applicationDomain"));
		this.startUpgrage();
	}

	// AniScene.as:100-105（removeAni——直接走收尾）
	public function removeAni():Void {
		this.onAniComplete();
	}
}
