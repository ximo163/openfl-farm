package;

import openfl.utils.ByteArray.ByteArrayData;

/**
 * VersionUtil_versionXml —— VersionUtil_versionXml.as 逐句对应（issue #93
 * write-tests）。原版是 [Embed] 进 swf 的 version.xml 二进制
 * （mx.core.ByteArrayAsset，/_assets/63_VersionUtil_versionXml.bin）；
 * 内容取自 legacy/decompiled/Master2_v_142/binaryData/
 * 63_VersionUtil_versionXml.bin（CI 反编译导出的同一份字节——CRLF 换行、
 * 无尾部换行，194 字节）。
 * PORT-NOTE: openfl 9 的 ByteArray 是 abstract 不能被继承，可继承的底层
 * ByteArrayData 是 ByteArray.hx 模块内的类型，路径
 * openfl.utils.ByteArray.ByteArrayData；构造器把等价字节写进去，
 * VersionUtil 里按原样 readUTFBytes（common.misc.VersionUtil_versionXml
 * 同款先例）。
 * 数据资产类——无逻辑可掷，ctor 即真身。
 */
@:keep
class VersionUtil_versionXml extends ByteArrayData {
	// 63_VersionUtil_versionXml.bin 原文（UTF-8，CRLF 行尾逐字）
	static final SOURCE:String = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><version app=\"FarmWorld\" ofp=\"bin-release\">\r\n"
		+ "<build count=\"258\" time=\"2010-07-08 17:25:00\"/>\r\n"
		+ "<release count=\"1615\" time=\"2010-06-25 02:37:44\"/>\r\n"
		+ "</version>";

	public function new() {
		super();
		// PORT-NOTE: openfl 9.5.2 的 writeUTFBytes/writeBytes 在 eval 目标
		// 上实际写不进数据（blit 路径全零——probe 实证：writeByte 逐字节
		// 写入再 readUTFBytes 读出完好，writeUTFBytes 整串写入读回全零/
		// 堆垃圾）。字节内容逐字等价、长度一致，改走 writeByte 逐字节写；
		// html5/cpp 目标上两路语义相同（writeUTFBytes 本身就是
		// Bytes.ofString+writeBytes 的同字节写入）。
		for (i in 0...SOURCE.length) {
			this.writeByte(StringTools.fastCodeAt(SOURCE, i));
		}
		this.position = 0;
	}
}
