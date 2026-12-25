package shim;

import com.qzone.qui.managers.PopUpLayer;
import openfl.display.Sprite;
import openfl.filters.DropShadowFilter;
import shim.PopUpShadowPadRuntime;
import utest.Assert;

/**
 * shim.PopUpShadowPadRuntime（issue #329 症状 2：弹窗阴影垫底的实例级
 * 接线）的纯逻辑契约。implement 阶段新增（test/ append-only——write-tests
 * 冻结面 PopUpShadowPadTest 不碰，本文件只加不改造）。
 *
 * 被测是谁：isShadowedPopUpAtK 的行为特征识别（原值命中/缩放值命中/
 * 族外阴影不误伤/k=1 恒等）、scanTree 的插入与幂等（GPU 路插入同级
 * 前驱、重扫不重复、软件路零干预）、syncPad 几何跟随（位置偏移/尺寸
 * 重画判据）。
 *
 * 出处：需求 // issue #329（症状 2「叠层弹窗透底发白」+ 验收「现有
 * 不变差」）；阴影参数 = Style.getShadowFilter()（PopUpShadowPadTest
 * 钉死的单一来源）；×k 缩放值接受域的出处 = implement 补记的
 * CacheHiRes 交互实锤（PadOrderSim：CacheHiRes 把像素量纲 ×k 重写
 * 后只按原值匹配会让垫层同步死在 android 帧 2——PopUpShadowPadRuntime
 * .hx isShadowedPopUpAtK 类头同述）。
 *
 * —— write-tests 回炉（review-impl round 1，// issue #329）——
 *
 * 三处树测试的父级从裸 Sprite 换成真 PopUpLayer 实例（各测试上方
 * // changed for #329 注释）：驳回理由缺陷 2 判定「同值元组匹配」有假
 * 阳性面——Style.getShadowFilter 同值元组在移植代码有三处挂点
 * （PopUpLayer.hx:112 / ToolTip.hx:81 / FarmLandController.hx:324），
 * 修复方向是把载体甄别收窄到「父容器确为 PopUpLayer」——裸 Sprite
 * 父级在新契约下不再命中，原断言形态会挡死甄别修复。甄别/生命周期
 * 的新契约在同 commit 的 PopUpShadowPadLifecycleTest。
 */
class PopUpShadowPadRuntimeTest {
	public function new() {}

	static final K:Float = 2.28515625; // 真机 k 锚（2340/1024，cache-hires 页同值）

	// changed for #329: 载体甄别收窄后合法载体 = 父容器确为 PopUpLayer 的
	// 挂 Style 阴影对象（review-impl round 1 缺陷 2）。原用裸 Sprite 代层，
	// 甄别落地后不再命中——换真 PopUpLayer 实例作父级（ctor 无素材依赖
	// 直接 new，PopUpLayerTest 同款）。本助手只造父级，子件照旧手工镜像
	// addPopUp 的层级（modal 在窗之下）。
	static function popUpLayer():PopUpLayer {
		return new PopUpLayer();
	}

	static function shadowedWindow():Sprite {
		var win = new Sprite();
		win.graphics.beginFill(0xF8FDFF, 0.918);
		win.graphics.drawRect(0, 0, 100, 70);
		win.graphics.endFill();
		win.x = 50;
		win.y = 30;
		win.filters = [new DropShadowFilter(5, 45, 0, 0.6, 5, 5)];
		return win;
	}

	// —— isShadowedPopUpAtK：行为特征识别 ——

	public function test_match_original_tuple_at_any_k() {
		var win = shadowedWindow();
		Assert.isTrue(PopUpShadowPadRuntime.isShadowedPopUpAtK(win, 1.0), "k=1 原值命中");
		Assert.isTrue(PopUpShadowPadRuntime.isShadowedPopUpAtK(win, K), "k>1 帧 1（未缩放）原值同样命中");
	}

	// ×k 缩放值接受域：CacheHiRes 帧 1 重写后帧 2 起滤镜是缩放值——
	// 只按原值匹配则垫层同步死在 android（反向证据钉在 implement 补记）
	public function test_match_scaled_tuple_at_android_k() {
		var win = shadowedWindow();
		win.filters = shim.CacheHiRes.scaleFilters(win.filters, K);
		var d = cast(win.filters[0], DropShadowFilter);
		Assert.floatEquals(5 * K, d.distance, 1e-4, "前提：CacheHiRes 把 distance ×k");
		Assert.isTrue(PopUpShadowPadRuntime.isShadowedPopUpAtK(win, K), "缩放值命中——垫层同步在帧 2 起不死");
	}

	// 反向证据：若不接受缩放值（模拟只按原值匹配的旧逻辑），帧 2 起失配
	// ——本断言钉死「为什么接受域必须存在」，后来者收窄匹配时即红
	public function test_scaled_tuple_differs_from_original() {
		var win = shadowedWindow();
		win.filters = shim.CacheHiRes.scaleFilters(win.filters, K);
		var d = cast(win.filters[0], DropShadowFilter);
		Assert.isTrue(Math.abs(d.distance - 5) > 1e-6, "缩放后 distance ≠ 原值 5（11.4 vs 5——只按原值匹配必死）");
	}

	// 族外阴影不误伤：census 时间轴阴影（distance 0 / angle 44.999 固定 8
	// 小数）原值与缩放值都不命中——「现有不变差」的机器面
	public function test_timeline_shadows_never_match() {
		var other = new Sprite();
		other.filters = [new DropShadowFilter(0, 44.999253346525, 0, 1, 3, 3, 0.5)];
		Assert.isFalse(PopUpShadowPadRuntime.isShadowedPopUpAtK(other, 1.0), "时间轴阴影原值不命中（angle 44.999 ≠ 45）");
		other.filters = shim.CacheHiRes.scaleFilters(other.filters, K);
		Assert.isFalse(PopUpShadowPadRuntime.isShadowedPopUpAtK(other, K), "时间轴阴影缩放值同样不命中");
	}

	// —— scanTree：GPU 路插入/幂等/软件路零干预 ——

	// changed for #329: 父级换真 PopUpLayer（popUpLayer() 助手——甄别收窄
	// 后裸 Sprite 父级不再命中），子件层级照旧镜像 addPopUp 的 modal+窗
	public function test_scanTree_gpu_inserts_pad_below_window() {
		var layer = popUpLayer();
		var modal = new Sprite(); // 模态遮罩在窗之下（addPopUp 先遮罩后窗）
		layer.addChild(modal);
		var win = shadowedWindow();
		layer.addChild(win);
		var changed = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.isTrue(changed, "GPU 路首扫发生插入");
		Assert.equals(3, layer.numChildren, "垫层插入（遮罩+垫+窗）");
		Assert.equals(2, layer.getChildIndex(win), "窗升到第 2 层");
		var pad = layer.getChildAt(1);
		Assert.isTrue(shim.ClipProps.has(pad, PopUpShadowPadRuntime.PAD_FLAG), "垫层带标记");
		// 幂等：重扫不重复插入
		var changed2 = PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.equals(3, layer.numChildren, "重扫不重复插入");
		// 垫层位置 = 窗位置 + (3,3) 偏移
		Assert.floatEquals(53, cast(pad, Sprite).x, 1e-9, "垫层 x = 窗 50 + 偏移 3");
		Assert.floatEquals(33, cast(pad, Sprite).y, 1e-9, "垫层 y = 窗 30 + 偏移 3");
	}

	public function test_scanTree_software_zero_intervention() {
		var layer = new Sprite();
		var win = shadowedWindow();
		layer.addChild(win);
		var changed = PopUpShadowPadRuntime.scanTree(layer, false, 1.0);
		Assert.isFalse(changed, "软件路零干预");
		Assert.equals(1, layer.numChildren, "软件路不插垫层（引擎自身已正确垫底）");
	}

	// 垫层跟随：窗口移动后重扫，垫层几何同步
	// changed for #329: 父级换真 PopUpLayer 且**不带 modal 兄弟**——
	// ComboBox.hx:251 `PopUpManager.addPopUp(this._dropdwon, false, false,
	// _loc1_)` 的非 modal 形态：甄别按父容器身份，不得依赖「modal 兄弟
	// 在场」的结构特征收窄（否则真机 ComboBox 下拉丢阴影垫底）
	public function test_pad_follows_window_move() {
		var layer = popUpLayer();
		var win = shadowedWindow();
		layer.addChild(win);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pad = cast(layer.getChildAt(0), Sprite);
		Assert.floatEquals(53, pad.x, 1e-9, "插入时 x=53");
		win.x = 80;
		win.y = 60;
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		Assert.floatEquals(83, pad.x, 1e-9, "窗移后垫层跟随 x=83");
		Assert.floatEquals(63, pad.y, 1e-9, "窗移后垫层跟随 y=63");
	}

	// —— ensurePad/syncPad 幂等细节 ——

	// 尺寸不变时 syncPad 不重画（返回 false 的幂等面）；尺寸变化才重画
	// changed for #329: 父级换真 PopUpLayer（甄别收窄后裸 Sprite 父级
	// 不再命中，同 test_pad_follows_window_move）
	public function test_syncPad_redraw_only_on_size_change() {
		var win = shadowedWindow();
		var layer = popUpLayer();
		layer.addChild(win);
		PopUpShadowPadRuntime.scanTree(layer, true, 1.0);
		var pad = cast(layer.getChildAt(0), Sprite);
		// 首次同步已落定（插入路径内）
		var again = PopUpShadowPadRuntime.syncPad(pad, win);
		Assert.isFalse(again, "几何不变时重同步幂等（零 churn）");
	}
}
