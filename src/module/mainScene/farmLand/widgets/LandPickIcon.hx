package module.mainScene.farmLand.widgets;

import com.greensock.TweenLite;
import common.misc.Utils;
import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.errors.ArgumentError;
import openfl.geom.Point;
import module.mainScene.farmLand.FarmLandsView;

/**
 * module.mainScene.farmLand.widgets.LandPickIcon —— V3b 翻译（issue #8，
 * 17 类清单内地块控件）。可摘星标：canPickIcon 符号随成熟地块移动。
 * 逐句对应 legacy/decompiled/main3_v_221/scripts/module/mainScene/farmLand/
 * widgets/LandPickIcon.as。
 */
class LandPickIcon {
	// LandPickIcon.as:11-15
	private var _startPos:Point;
	private var _parent:DisplayObjectContainer;
	private var _canPickIcon:MovieClip;

	// LandPickIcon.as:19-29
	public function new(param1:DisplayObjectContainer, param2:Int, param3:Int) {
		if (param1 == null) {
			throw new ArgumentError("Invalid parameter");
		}
		this._canPickIcon = null;
		this._parent = param1;
		this._startPos = new Point(param2, param3);
	}

	// LandPickIcon.as:31-42（play：回挂 + 起播 + 置显）
	// PORT-NOTE(// issue #410)：原版末两行 play()/visible 在首段 if 外裸用
	// （LandPickIcon.as:40-41 同形），_canPickIcon 从未建或懒建失败时 null 崩。
	// 原版在 Flash Player 里资产恒加载成功、此路径不触发；android 上资产库
	// 加载可失败（#274 升级窗同族 getMaterial-null 崩的真机先例），hxcpp 的
	// null 访问直接闪退。防护＝末两行并入首段 if（合并扩面）：语句序在功能
	// 路径上零变化，只在原版会崩的路径上生效。登记型偏差——原版同形、我们
	// 加防护，候选全文见 issue #410 PR 说明（合并后代登 spec/deviations.json）。
	public function play():Void {
		if (this._canPickIcon != null) {
			if (this._parent != null && this._parent.contains(this._canPickIcon) == false) {
				this._parent.addChild(this._canPickIcon);
			}
			this._canPickIcon.play();
			this._canPickIcon.visible = true;
		}
	}

	// LandPickIcon.as:44-57（creatCanPickIcon：懒建符号，起点即构造位）
	public function creatCanPickIcon(param1:Point = null):Void {
		if (this._parent == null) {
			return;
		}
		// PORT-NOTE(// issue #410)：原版 getMaterial as 后不判空即写
		// mouseChildren（LandPickIcon.as:50-51 同形），getMaterial 回 null
		// （资产加载失败）或 cast 失败时 null 崩——原版 Flash Player 此路径
		// 不触发（#274 升级窗同族 getMaterial-null 崩的真机先例，android 上
		// 资产库可加载失败）。防护＝判空早退且不写 _canPickIcon（不留半态）：
		// moveTo 的 `== null` 重试门（LandPickIcon.as:66-69）在资产迟到后仍
		// 可重试懒建；功能路径赋值与后续写序零变化。登记型偏差——原版同形、
		// 我们加防护，候选全文见 issue #410 PR 说明（合并后代登
		// spec/deviations.json）。
		var icon:MovieClip = asMovieClip(Utils.getMaterial("canPickIcon"));
		if (icon == null) {
			return;
		}
		this._canPickIcon = icon;
		this._canPickIcon.mouseChildren = false;
		this._canPickIcon.mouseEnabled = false;
		this._canPickIcon.stop();
		this._canPickIcon.x = this._startPos.x;
		this._canPickIcon.y = this._startPos.y;
		this._parent.addChild(this._canPickIcon);
	}

	// LandPickIcon.as:59-75（moveTo：跟随目标地块，位移/位置逐字照抄）
	public function moveTo(param1:LandItemRender):Void {
		if (param1 == null) {
			return;
		}
		var _loc2_:Point = new Point(param1.x + 100 * FarmLandsView.SCALE, param1.y - 70 * FarmLandsView.SCALE);
		if (this._canPickIcon == null) {
			this.creatCanPickIcon();
		}
		// PORT-NOTE(// issue #427)：原版在懒建重试门之后不判空即写 alpha
		// （LandPickIcon.as:70 同形），懒建失败/从未建时 _canPickIcon 为
		// null、alpha 裸写 null 崩——同链第三处（#410 已收 creatCanPickIcon/
		// play() 两处，但入场链 moveTo 先于 play（FarmLandsView.hx:464-465），
		// 真机资产加载失败时先崩在这，那两处防护轮不到）。原版 Flash Player
		// 里资产恒加载成功、此路径不触发；android 上资产库可加载失败
		// （#274 升级窗同族 getMaterial-null 崩的真机先例），hxcpp 的 null
		// 访问直接闪退。防护＝重试门后判空早退：语句序在功能路径上零变化，
		// 只在原版会崩的路径上生效；重试门保留，资产迟到后每次 moveTo 仍
		// 会重试懒建（LandPickIcon.as:66-69）。登记型偏差——原版同形、我们
		// 加防护，候选全文见 issue #427 PR 说明（合并后代登 spec/deviations.json）。
		if (this._canPickIcon == null) {
			return;
		}
		this._canPickIcon.alpha = 1;
		TweenLite.to(this._canPickIcon, 0.25, {
			"x": _loc2_.x,
			"y": _loc2_.y
		});
	}

	// LandPickIcon.as:77-87（remove：摘下并藏）
	public function remove():Void {
		if (this._canPickIcon != null) {
			if (this._parent != null && this._parent.contains(this._canPickIcon) == true) {
				this._parent.removeChild(this._canPickIcon);
			}
			this._canPickIcon.visible = false;
		}
	}

	// LandPickIcon.as:89-96（stop：淡出后停播）
	public function stop():Void {
		if (this._canPickIcon != null) {
			TweenLite.to(this._canPickIcon, 0.3, {"alpha": 0});
			this._canPickIcon.stop();
		}
	}

	// 原版 `Utils.getMaterial(...) as MovieClip`
	private static function asMovieClip(param1:Dynamic):MovieClip {
		if (Std.isOfType(param1, MovieClip)) {
			return cast(param1, MovieClip);
		}
		return null;
	}
}
