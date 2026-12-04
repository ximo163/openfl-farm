package com.qzone.qui.managers;

import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import support.FakeStage;
import utest.Assert;

/**
 * PopUpLayer 开关窗分支的 disableAnimation 语义（issue #138 write-tests：
 * disableAnimation 两个用例对现行实现失败；对照用例对现行实现即绿）。
 *
 * 现象与根因（issue #138）：领取任务弹框点「确定」后闪烁一下再消失，
 * 原版原地瞬删。PopUpLayer.hx:75/:117 探测 As3.hasProp 后用 Reflect.field
 * 读值，对 Haxe (get,never) 存取器（WelcomeTaskWindow.hx:208 的
 * disableAnimation）双失守（无物理字段，eval/js 探针实证恒 false/null）
 * → 走 EffectManager.Out/In → playEffect（EffectManager.hx:48-50）在窗口
 * 上找到物理 effect 字段（TitleWindow.hx:43 声明、BaseWindow.hx:41 ctor
 * 赋 effect = Move）→ Move 位图快照淡出/淡入补间 = 闪烁。修复契约：
 * hasProp 补存取器 trait 语义 + 值读取改走 As3.propOf（矩阵归
 * test/shim/As3PropTest），PopUpLayer 恢复原版分支。
 *
 * 期望值出处：
 * - legacy/decompiled/main3_v_221/scripts/com/qzone/qui/managers/
 *   PopUpLayer.as:63-70（removePopUp：`param1.hasOwnProperty(
 *   "disableAnimation") == true && param1["disableAnimation"] == true`
 *   → removedEffectEnd 原地直删；否则 EffectManager.Out）、:111-118
 *   （addPopUp 对称支：→ addedEffectEnd / EffectManager.In）、:75-91
 *   （removedEffectEnd 同步 parent.removeChild）、:133-142（_CLOSE
 *   直落 removePopUp）
 * - legacy/decompiled/main3_v_221/scripts/module/task/welcome/
 *   WelcomeTaskWindow.as:218-221（`public function get
 *   disableAnimation() : Boolean { return true; }`——AS3 方括号读值
 *   走 getter 得 true，探测与读值两关全过、直删无动画）
 * - 驱动替身契约（原版没有的测试零件）：// issue #138
 *
 * 测法（三个 eval 陷阱，均已容器内探针实证）：
 * - PopUpLayer 真 ctor 无素材依赖（Sprite + mouseEnabled），直接 new——
 *   ToolBarTest 的 Type.createEmptyInstance 跳 ctor 手法是对 ctor 掷错
 *   的素材件，这里不需要；
 * - stage 用 support.FakeStage 并补钉 layer 的 stage 物理字段
 *   （DisplayObject.stage 是 (default,null) 真字段，FakeStage.make 自钉
 *   同款手法；不走 stage.addChild——空实例 Stage 的 __children 未初始化
 *   会踩 null）；
 * - openfl 的 DisplayObject.get_root 在 stage 非空时返
 *   openfl.utils._internal.Lib.current（DisplayObject.hx:6 把它按名导入成
 *   Lib——不是 openfl.Lib），eval 无 ApplicationMain 引导恒 null，
 *   removePopUp 的 root.tabChildren 写会 Null Access（PopUpLayer.hx:73）。
 *   openfl.Lib.current 的 getter 会按需 new MovieClip() 并写进同一个内部
 *   静态（openfl/Lib.hx get_current）——makeLayer 里摸一次即把 root 钉活。
 * 窗口替身带物理 effect 字段（真窗口形状，TitleWindow.hx:43）——没有它
 * EffectManager 走无 effect 的同步回调分支，分支差异测不出来；effect
 * 替身（EffectSpy）复刻 Move 的对外可观测面：按名被调 In/Out、经
 * EffectManager.tweenerClass 的 from/to 启动补间（Move.hx:35/:71），跳过
 * eval 上不可驱动的位图快照（TweenEffect.getSnap → BitmapData.draw）。
 * 任何 In/Out/from/to 计数 > 0 即动画分支被走；「同帧移除」= CLOSE 的
 * dispatchEvent 返回后同一调用栈内断言（无帧推进、无异步）。
 */
class PopUpLayerTest {
	/** EffectManager.tweenerClass 是全局静态位（生产里 Main.setup 写
	 * TweenLite）——每用例存取复原，不把计数替身漏给后继用例。 */
	private var savedTweener:Dynamic;

	public function new() {}

	function setup() {
		savedTweener = EffectManager.tweenerClass;
	}

	function teardown() {
		EffectManager.tweenerClass = savedTweener;
	}

	// addPopUp 直读 layer.stage（PopUpLayer.as:102 的 stage.addEventListener，
	// modal 参数为真时还读 stageWidth/Height——本测试恒传缺省 false）；
	// removePopUp 读 layer.root（:61 的 root.tabChildren）。eval 上真 Stage
	// 构造掷（lesson #44），用 FakeStage + 补钉 stage 物理字段（见类头）；
	// 先摸一次 openfl.Lib.current 把 openfl.utils._internal.Lib.current 钉活
	//（get_root 读的是后者）。
	private function makeLayer():PopUpLayer {
		var root:Dynamic = Lib.current;
		var layer = new PopUpLayer();
		Reflect.setField(layer, "stage", FakeStage.make());
		return layer;
	}

	// PopUpLayer.as:111-118 + WelcomeTaskWindow.as:218-221：
	// disableAnimation=true 的窗口开窗直走 addedEffectEnd，Move.In 快照
	// 淡入补间（闪烁的开窗半边）零启动。
	public function test_addPopUp_disableAnimation_skips_snapshot_tween() {
		var spy = new EffectSpy();
		EffectManager.tweenerClass = spy.tweener;
		var layer = makeLayer();
		var win = new NoAnimWindow(spy.effect);
		layer.addPopUp(win, layer);
		Assert.equals(0, spy.inCalls, "开窗补间分支零进入");
		Assert.equals(0, spy.fromCalls, "任何 tween 启动即红（issue #138 验收措辞）");
		Assert.equals(layer, win.parent, "窗口本体照常入树（无动画 ≠ 不开窗）");
	}

	// PopUpLayer.as:133-142（_CLOSE）→ :63-70（分支）→ :75-91
	//（removedEffectEnd 同步 parent.removeChild）：点「确定」派 CLOSE 后
	// 原版原地瞬删——dispatchEvent 返回即同帧离树，Move.Out 快照补间
	//（闪烁的关窗半边）零启动。
	public function test_CLOSE_removes_disableAnimation_window_same_frame_without_tween() {
		var spy = new EffectSpy();
		EffectManager.tweenerClass = spy.tweener;
		var layer = makeLayer();
		var win = new NoAnimWindow(spy.effect);
		layer.addPopUp(win, layer);
		Assert.equals(0, spy.inCalls, "开窗侧先行自检（同 addPopUp 用例）");
		win.dispatchEvent(new Event(Event.CLOSE));
		Assert.isNull(win.parent, "同帧离树（removedEffectEnd 同步路径）");
		Assert.equals(0, spy.outCalls, "关窗补间分支零进入");
		Assert.equals(0, spy.toCalls, "任何 tween 启动即红");
	}

	// 对照（防把动画路径修死，对现行实现即绿）：无 disableAnimation 的窗口
	// 照走 PopUpLayer.as:67-70/:115-118 的 else 支——EffectManager.In/Out
	// 找到物理 effect 字段后按名调 effect.In/Out（EffectManager.hx:48-50），
	// 补间分支必须仍然可达；移除时机归补间回调（本替身不复刻收尾，窗口
	// 保持挂树恰好钉住「else 支不负责移除」）。
	public function test_without_disableAnimation_effect_branch_still_reachable() {
		var spy = new EffectSpy();
		EffectManager.tweenerClass = spy.tweener;
		var layer = makeLayer();
		var win = new AnimWindow(spy.effect);
		layer.addPopUp(win, layer);
		Assert.equals(1, spy.inCalls, "开窗补间分支可达");
		Assert.equals(1, spy.fromCalls, "Move.hx:35 的 tweenerClass.from 通道可达");
		win.dispatchEvent(new Event(Event.CLOSE));
		Assert.equals(1, spy.outCalls, "关窗补间分支可达");
		Assert.equals(1, spy.toCalls, "Move.hx:71 的 tweenerClass.to 通道可达");
		Assert.equals(layer, win.parent, "else 支移除交给补间回调，本帧不移除");
	}
}

/**
 * WelcomeTaskWindow 的最小替身（issue #138）：disableAnimation 的
 * (get,never)=true 形状逐字取自 WelcomeTaskWindow.as:218-221（Haxe 侧
 * 同形 WelcomeTaskWindow.hx:208-211）；effect 物理字段照真窗口
 * （TitleWindow.hx:43 声明、BaseWindow.hx:41 ctor 赋 effect = Move）。
 * 真继承 Sprite：ctor 无素材依赖不需要 ToolBarTest 的 createEmptyInstance
 * 跳 ctor 手法（那是对 ctor 掷错的素材件）。
 */
private class NoAnimWindow extends Sprite {
	public var disableAnimation(get, never):Bool;

	public var effect:Dynamic;

	public function new(effect:Dynamic) {
		super();
		this.effect = effect;
	}

	private function get_disableAnimation():Bool {
		return true;
	}
}

/**
 * 对照窗口：同 NoAnimWindow 去掉 disableAnimation——AS3 hasOwnProperty
 * 判无该 trait，走动画分支（else 支防修死对照）。
 */
private class AnimWindow extends Sprite {
	public var effect:Dynamic;

	public function new(effect:Dynamic) {
		super();
		this.effect = effect;
	}
}

/**
 * Move 的对外可观测面替身（effect 字段的真值）：EffectManager.playEffect
 * （EffectManager.hx:48-50）对「带真值 effect 的窗口」按名调
 * effect.In/Out；Move 真身（Move.hx:24-53 In/:55-82 Out）经
 * EffectManager.tweenerClass 的 from/to 启动补间（生产里 Main.setup 把
 * tweenerClass 写成 TweenLite）。替身复刻这条链的计数面、跳过 eval 上
 * 不可驱动的位图快照（TweenEffect.getSnap → BitmapData.draw）——
 * inCalls/outCalls/fromCalls/toCalls 任一 > 0 = 动画分支被走。
 */
private class EffectSpy {
	public var inCalls:Int = 0;
	public var outCalls:Int = 0;
	public var fromCalls:Int = 0;
	public var toCalls:Int = 0;
	public var effect:Dynamic;
	public var tweener:Dynamic;

	public function new() {
		var self = this;
		// Move.hx:35/:71 的通道形状：
		// Reflect.field(EffectManager.tweenerClass, "from"/"to")(bitmap, 秒, vars)
		this.tweener = {
			"from": function(target:Dynamic, duration:Float, vars:Dynamic):Dynamic {
				self.fromCalls++;
				return self;
			},
			"to": function(target:Dynamic, duration:Float, vars:Dynamic):Dynamic {
				self.toCalls++;
				return self;
			}
		};
		this.effect = {
			"In": function(parent:Dynamic, target:Dynamic, callBack:Dynamic, args:Array<Dynamic>):Dynamic {
				self.inCalls++;
				Reflect.field(EffectManager.tweenerClass, "from")(target, 0.3, {});
				return self;
			},
			"Out": function(parent:Dynamic, target:Dynamic, callBack:Dynamic, args:Array<Dynamic>):Dynamic {
				self.outCalls++;
				Reflect.field(EffectManager.tweenerClass, "to")(target, 0.3, {});
				return self;
			}
		};
	}
}
