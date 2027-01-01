package support;

import openfl.display.MovieClip;
import openfl.utils.AssetLibrary;

/**
 * 看板素材库假件（issue #509 write-tests，原版没有的测试基建，出处
 * // issue #509）：MaterialProxyBillBoardTest 喂进 LocalSwfLoader.libraryLoader
 * 注入缝的库替身（同族先例是 #470 的 test/support/FakeSwfLibrary）。与
 * FakeSwfLibrary 的差别有二，都为 loadBillBoard 的断言面服务：
 * - getMovieClip 返回带真实边界的矩形剪辑（50×40）：loadBillBoard 完成回调
 *   把 loader 拉伸到 94×94（MaterialProxy.as:268），openfl 的 set_width 是
 *   按当前宽改 scaleX（DisplayObject.hx:2500-2511 `scaleX = value /
 *   rect.width`）——0 宽内容会把 scaleX 拉成 Infinity、后续居中读回全 NaN，
 *   94×94 居中的断言就没了（eval 实测：空 MovieClip 宽 0）；
 * - 剪辑 name 标库 id：换牌用例靠它区分「最后显示的是后一个」（content.name
 *   是取库时请求的 board_N）。
 */
class FakeBoardSwfLibrary extends AssetLibrary {
	public var label:String;

	public function new(label:String) {
		super();
		this.label = label;
	}

	override public function getMovieClip(id:String):MovieClip {
		var mc:MovieClip = new MovieClip();
		mc.graphics.beginFill(0xFF0000);
		mc.graphics.drawRect(0, 0, 50, 40);
		mc.graphics.endFill();
		mc.name = label;
		return mc;
	}
}
