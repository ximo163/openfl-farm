package shim;

/**
 * shim.GifDecoder 的解码结果载体（// issue #521 write-tests 阶段建 stub，
 * implement 原地填充解码，字段形状是解码契约面，由 test/shim/
 * GifDecoderTest 钉死）。
 *
 * 为什么需要它（// issue #521）：仓库→鲜花→「送给好友花束」的三处花束
 * 缩略图（module/ui/flower/<n>.gif，20 件，GIF89a 120×120 单帧）原版靠
 * Flash 自带 GIF 解码经裸 Loader 显示；本部署 android 目标的 lime 8.3.2
 * 只编了 PNG/JPEG 解码器（project/src/graphics/format/ 仅 PNG.cpp/
 * JPEG.cpp），gif 拉不动——20 格缩略图全空。html5 走浏览器解码不受影响。
 * 修复方向：gif 字节流经 GifDecoder 解码成本结构，android 侧加载点转
 * BitmapData；html5 侧照旧（浏览器解码即原版语义）。
 */
class GifImage {
	/** 画布宽（像素）＝GIF 逻辑屏幕宽。20 件样品逐件普查全部 120（画布 ==
	 * 帧矩形，无裁剪/贴片语义），html5 浏览器解码同一 GIF 的 content 尺寸
	 * 与此一致——三个加载点完成回调的缩放/居中常量（如
	 * FlowerRenderItem.hx:91-93 的 _pictureSize-4）吃同一输入。 */
	public var width:Int;

	/** 画布高（像素）＝GIF 逻辑屏幕高（样品全部 120）。 */
	public var height:Int;

	/** 行主序 0xAARRGGBB 像素，length == width*height。透明位（GCE 透明
	 * 色索引命中）alpha 0；alpha 0 之下的 RGB 通道值不约束（画面上不可见，
	 * 解码器自选）。不透明位 RGB 来自命中的调色板项、alpha 0xFF。 */
	public var pixels:Array<UInt>;

	public function new(width:Int, height:Int, pixels:Array<UInt>) {
		this.width = width;
		this.height = height;
		this.pixels = pixels;
	}
}
