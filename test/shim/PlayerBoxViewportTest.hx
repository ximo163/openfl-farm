package shim;

import utest.Assert;

/**
 * shim.PlayerBox.viewportHeightFor（issue #461：键盘收起恢复全屏时的视口
 * 重算公式）的纯逻辑契约。write-tests 阶段，对 throw stub 失败。
 *
 * 被测是谁：重映射视口高的纯公式——从 install 现行实现逐字提取的单源
 *（install 与 implement 的 resize 恢复共用）。行为需求出处：// issue #461
 * 要做什么 3 原文「窗口大小如果确实变了又变回来，要保证画面缩放跟着恢
 * 复」；公式期望值出处 // src/shim/PlayerBox.hx install 现行实现（宽 =
 * Consts.SCENE_WIDTH、高 = windowH/windowW×1024 等比、上限
 * Consts.SCENE_HEIGHT——类头「终态」节的部署决定，deviations.json
 * android-fullbleed-viewport）。本测试只钉公式数学；resize 事件该不该
 * 触发重算、html5/桌面不重映射的门全归 implement 的 wiring，不进单测。
 *
 * 「没有变就不要动 PlayerBox」（issue 原文）的契约位置：窗口尺寸是否真
 * 变是 issue 标明未证实的数据缺口——若诊断日志证实全程不变，resize 恢复
 * 接线不落地，本公式仍归 install 单源使用（提取本身零行为变化）。
 */
class PlayerBoxViewportTest {
	public function new() {}

	// —— 公式表（表驱动）——

	// 物理像素 → 逻辑视口高：round(windowH / (windowW / SCENE_WIDTH))，
	// 上限 SCENE_HEIGHT。出处 // src/shim/PlayerBox.hx install 现行实现
	//（scale = windowW / Consts.SCENE_WIDTH；viewportH = Math.round(
	// windowH / scale)；if (viewportH > Consts.SCENE_HEIGHT) 钉回）。
	// 行内 why 注记机器形态：首行 2340×1080 → 473 是 PlayerBox 类头与
	// issue 现象共享的实机读数（「2340×1080 上 473 vs 500」）
	public function test_viewport_height_table() {
		var cases:Array<{ww:Float, wh:Float, h:Int, why:String}> = [
			{ww: 2340, wh: 1080, h: 473, why: "2340×1080 实机读数（类头「473 vs 500」；1080/2.28515625=472.615→round 473）"},
			{ww: 2400, wh: 1080, h: 461, why: "2400×1080（1080/2.34375=460.8→round 461）"},
			{ww: 1920, wh: 1080, h: 576, why: "1920×1080 16:9（1080/1.875=576 整除）"},
			{ww: 1080, wh: 1920, h: 800, why: "竖屏/近方形超出 SCENE_HEIGHT 上限钉回 800（1920/1.0546875=1820.4→cap 800）"},
			{ww: 2340, wh: 2000, h: 800, why: "超高窗口超上限钉回 800（2000/2.28515625=875.2→cap 800）"},
			{ww: 2340, wh: 600, h: 263, why: "键盘弹出压矮窗口的形态（adjustResize 假说）：600/2.28515625=262.56→round 263——收起后 windowH 回到 1080 必须重算出 473（issue 要做什么 3 的核心对照对）"}
		];
		for (c in cases) {
			Assert.equals(c.h, PlayerBox.viewportHeightFor(c.ww, c.wh), c.why);
		}
	}

	// 一去一回的对照对（// issue #461 要做什么 3 原文「变了又变回来……跟
	// 着恢复」的数学面）：同一 windowW 下，压矮时算压矮的高、恢复时算回
	// 原高——公式纯函数无记忆，重算即恢复，接线侧不需要任何状态补偿
	public function test_resize_round_trip_recovers() {
		var down = PlayerBox.viewportHeightFor(2340, 600);
		var back = PlayerBox.viewportHeightFor(2340, 1080);
		Assert.equals(263, down, "压矮态视口高");
		Assert.equals(473, back, "恢复态视口高回到原值（纯函数无记忆——重算即恢复）");
		Assert.notEquals(down, back, "两态确实不同——若窗口真走了这一去一回，不重算就是错的");
	}
}
