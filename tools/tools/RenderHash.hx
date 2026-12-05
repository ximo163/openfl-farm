package tools;

import haxe.crypto.Md5;
import tools.RenderTypes.ShotImage;

/**
 * T2 资产渲染对拍——图像内容哈希（issue #57）。自回归基线「首跑截图入库、
 * 后续跑比对」的指纹：同图同哈希、一字节之差必变（基线文件里存的就是它）。
 *
 * 算法与布局钉死（// issue #57——基线兼容性要求：换算法=全量基线作废，必须
 * 能被门禁发现，故不留给实现自由选）：
 * - 规范文本 = "<width>x<height>:" + pixels 十进制逗号连接（ASCII；
 *   与 haxe.crypto.Md5 的入参域一致——该库只吃 String，二进制布局会在
 *   eval/js 目标间踩字符串编码坑，文本布局跨目标无歧义）；
 * - 哈希 = haxe.crypto.Md5.encode(规范文本)，32 位小写十六进制。
 * - width/height 参与布局：1×2 与 2×1 的同字节像素序列不撞同一条目。
 * - pixels.length != width*height*4 抛 haxe.Exception 且消息含 "长度"
 *   （坏图像不得静默混进基线）。
 */
class RenderHash {
	/** ShotImage → 32 位小写十六进制 MD5（布局见类头；跨跑/跨目标确定）。
	 * 性能 PORT-NOTE（#108 排障实证）：haxe.crypto.Md5 的 JS 实现逐字符扫
	 * 字符串，860×500×4 像素的规范文本约 1.7MB 十进制——node 软件渲染管线里
	 * 一帧哈希实测 1.5-2.5s 墙钟，场景连拍 8 帧的哈希成本超过泵帧本体，整份
	 * guide 场景被推到驱动看门狗预算边缘（时延方差直接撞线超时，#108 的
	 * 「死锁」其实是它）。node 环境走 crypto 原生模块同布局哈希——输入字节
	 * 完全一致（规范文本是纯 ASCII，latin1/ascii 编码逐字节同构）、输出
	 * 与 haxe.crypto.Md5 逐字节相同（MD5 是定死算法，实现不换语义），基线
	 * 兼容零漂移；非 node 目标（eval 单测的离线复验路径）回落原实现。 */
	static public function imageHash(image:ShotImage):String {
		var w = image.width;
		var h = image.height;
		var pixels = image.pixels;
		if (pixels.length != w * h * 4) {
			// 先校验再算：坏图像混进基线后，比对只能报「哈希不符」查不出根因
			throw new haxe.Exception('图像数据长度不符: pixels ${pixels.length} != ${w}*${h}*4（width/height 与像素数组对不上）');
		}
		var text = '${w}x${h}:' + pixels.join(",");
		#if js
		var crypto:Dynamic = null;
		try {
			crypto = js.Syntax.code("typeof process !== 'undefined' && process.getBuiltinModule ? process.getBuiltinModule('crypto') : null");
		} catch (e:Dynamic) {}
		if (crypto != null) {
			var hash:Dynamic = crypto.createHash("md5");
			hash.update(text, "ascii");
			return hash.digest("hex");
		}
		#end
		return Md5.encode(text);
	}
}
