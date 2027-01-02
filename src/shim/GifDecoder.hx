package shim;

import haxe.io.Bytes;

/**
 * GIF89a 解码 shim（// issue #521 write-tests 阶段建 stub，implement 原地
 * 填充）。契约由 test/shim/GifDecoderTest 钉死（样品抽检像素 + 语义
 * fixture + 坏数据归一）。
 *
 * 为什么在 shim（原版没有的代码，// issue #521）：三个花束缩略图加载点
 * （FlowerRenderItem.hx:85-98 / FlowerCard.hx:111 / SendFlowerWindow.hx:155）
 * 原版用裸 Loader 拉 module/ui/flower/<n>.gif，GIF 解码由 Flash 运行时自
 * 带；本部署 android 目标的 lime 8.3.2 只编了 PNG/JPEG 解码器
 * （project/src/graphics/format/ 仅 PNG.cpp/JPEG.cpp），裸 Loader 加载 gif
 * 全部失败——20 格缩略图空白。html5 目标浏览器解码不受影响，加载点代码
 * 不动，android 侧把字节流经本类解码后转 BitmapData。
 *
 * 输入 haxe.io.Bytes 而不是 openfl.utils.ByteArray：ByteArray.fromBytes
 * 在 eval 目标上会写零（test/support/AsciiBytes.hx 2026-11-26 实测，本仓
 * 复核一致）；ByteArray 底层是 haxe.io.Bytes（ByteArrayData extends
 * Bytes），整型上转保数据。契约面直接落在 Bytes 避开该坑，加载点从
 * URLLoader(BINARY)/ByteArray 取到的字节上转即可传入。
 */
class GifDecoder {
	/**
	 * 解码 GIF89a 单帧图像。覆盖面按本仓要消费的 20 件样品与手造 fixture
	 * 定：LZW（码表随码增长/流中 CLEAR 复位/KwKwK 码）、全局与局部调色板
	 * 、GCE 透明色索引（按索引判透明，不按 RGB 值）。
	 *
	 * 任何坏数据（魔数不对/结构截断/帧像素数与声明不符/坏码）一律返回
	 * null，不抛异常不挂死（// issue #521 原文「截断的 GIF → 空，不抛异常
	 * 不挂死」——输入来自网络下发的字节流，坏包不能让真机闪退）。
	 */
	public static function decode(bytes:Bytes):Null<GifImage> {
		throw new openfl.errors.Error("not implemented");
	}
}
