package com.adobe.images;

import openfl.display.BitmapData;
import openfl.utils.ByteArray;
import utest.Assert;

/**
 * JPGEncoder 字节级对拍（issue #246 write-tests）。
 * 出处：legacy/decompiled/quickshoot_v_0/scripts/com/adobe/images/
 * JPGEncoder.as（行号按 FFDec 导出文件）——标准霍夫曼/量化表内联常量
 * （:12-56）、量化表缩放与钳制（initQuantTables :418-470）、段写出
 * （writeAPP0 :318-334/writeDQT :297-316/writeSOF0 :472-489/writeDHT
 * :163-220/writeSOS :336-350）、熵编码（processDU :352-416/fDCTQuant
 * :516-619/RGB2YUV :95-121/writeBits :123-150 的 0xFF 字节填充）。
 *
 * 期望值生成链（全部可复算）：Python 逐句镜像 JPGEncoder.as（数组字面量
 * 由 .as 原文机械抽取不经手抄）→ 与 eval 上 Haxe 直译探针逐字节互证
 * （8x8 纯色 615B 与 16x16 图案 676B 两案双双一致）→ 落盘为 hex 常量。
 * 输入 BitmapData 是纯像素槽（getPixel32/setPixel32），eval 无渲染参与；
 * 不读真实时间/不联网。
 *
 * 注意（write-tests 阶段实测，2026-12-16）：src/com/adobe/images/
 * JPGEncoder.hx 在 issue #86 已先行入库（Master2_v_142 与 quickshoot_v_0
 * 两个 decompiled copy 逐字同文——diff 实证零差异），但现存实现构造即崩：
 * initQuantTables 的 UV 基准表字面量错位（原文 63 个 99 共 64 项，现存
 * 版本多数一个 99），YTable 写完写 UVTable 时越界槽读 null，null*40
 * 抛 Invalid operation。真身在 main3/Master2 无引用属死码未被任何用例
 * 踩到；spec/modules/quickshoot-ui.json note 3 的普查口径与本仓现状
 * 对不上（#86 已先入库），此处按代码为准：15 类清单含这两类，本测试
 * 对现存实现红是缺陷灯，随 #246 implement 修正。
 */
class JPGEncoderTest {
	public function new() {}

	static function hexOf(ba:ByteArray):String {
		var buf = new StringBuf();
		for (i in 0...ba.length) {
			buf.add(StringTools.hex(ba[i], 2).toLowerCase());
		}
		return buf.toString();
	}

	// 段切片助手：hex 串 [from,to)（字节下标）
	static function hexSlice(hex:String, from:Int, to:Int):String {
		return hex.substr(from * 2, (to - from) * 2);
	}

	static function solid(w:Int, h:Int, argb:Int):BitmapData {
		return new BitmapData(w, h, true, argb);
	}

	// 图案输入（16x16，r=x*16%256/g=y*16%256/b=(x+y)*8%256）——非纯色块让
	// AC 系数、EOB/RLE 与跨 MCU 的 DC 差分链全部走到（write-tests 探针实证：
	// 该输入在 Haxe 直译与 Python 镜像下输出逐字节一致）
	static function pattern16():BitmapData {
		var bd = new BitmapData(16, 16, true, 0xFF000000);
		for (y in 0...16) {
			for (x in 0...16) {
				var r = (x * 16) % 256;
				var g = (y * 16) % 256;
				var b = ((x + y) * 8) % 256;
				bd.setPixel32(x, y, 0xFF000000 | (r << 16) | (g << 8) | b);
			}
		}
		return bd;
	}

	// encode :229-230 SOI(FFD8) + writeAPP0 :318-334 的 JFIF 头 18 字节
	// （FFD8 FFE0 0010 "JFIF"\0 0101 00 0001 0001 00 00）——共 20 字节
	// 固定前缀
	public function test_encode_prefix_is_soi_plus_jfif_app0() {
		var out = new JPGEncoder(80).encode(solid(8, 8, 0xFF336699));
		Assert.equals(SOI_APP0, hexSlice(hexOf(out), 0, 20));
	}

	// writeDQT :297-316 × initQuantTables :418-470：DQT 段在偏移 20
	// （20B 前缀之后），marker FFDB + len 0084(=132) + 130 字节负载
	// （0x00 + Y 表 64 + 0x01 + UV 表 64）。缩放式 :76-81 的
	// int(200-quality*2)（q>=50）与 int(5000/q)（q<50），量化值
	// floor((base*scale+50)/100) 钳 [1,255]，按 ZigZag :16 重排写入
	// （:427-437/:441-453）。q80 是上传链实参（QuickShootController.as:226）。
	// 表驱动：构造参数 → 负载 130 字节全量（机械生成，出处 :423/:439 基准表
	// + :427-437/:441-453 缩放钳制 + :436/:452 ZigZag 重排）。
	public function test_dqt_payload_quality_table() {
		var cases:Array<{q:Float, hex:String, why:String}> = [
			{q: 80, hex: DQT80, why: "上传链实参（QuickShootController.as:226 JPGEncoder(80)）"},
			{q: 50, hex: DQT50, why: "scale=int(200-100)=100 → floor((base*100+50)/100)=base 原表（:76-81/:427）"},
			{q: 1, hex: DQT1, why: "scale=int(5000/1)=5000 → 最小 base 11*5000/100=550 也超 255，全表钳 255（:429-434）"},
			{q: 100, hex: DQT100, why: "scale=int(200-200)=0 → (0+50)/100=0.5 floor=0 钳 1，全表 1（:429-434）"},
			{q: 0, hex: DQT1, why: "quality<=0 钳 1（:65-67）→ 同 q1"},
			{q: 200, hex: DQT100, why: "quality>100 钳 100（:69-71）→ 同 q100"}
		];
		for (c in cases) {
			var out = new JPGEncoder(c.q).encode(solid(8, 8, 0xFF336699));
			var hex = hexOf(out);
			Assert.equals("ffdb0084", hexSlice(hex, 20, 24), 'q=${c.q} marker+len（writeDQT :300-301）');
			Assert.equals(c.hex, hexSlice(hex, 24, 154), 'q=${c.q} ' + c.why);
		}
	}

	// writeSOF0 :472-489：偏移 154 marker FFC0 + len 0011(17) + 精度 08 +
	// 高/宽大端序（writeWord :152-156 先高字节）+ 03 分量（1:17:0/2:17:1/
	// 3:17:1——原版量化器选择字节写死 17 不随表序，逐字照抄语义）
	public function test_sof0_carries_dimensions_big_endian() {
		var cases:Array<{w:Int, h:Int}> = [
			{w: 8, h: 8},
			{w: 16, h: 16},
			{w: 10, h: 6} // 非 8 倍数：循环按 8 步进 :241-253 越界像素透明黑，SOF0 仍写原尺寸
		];
		for (c in cases) {
			var out = new JPGEncoder(80).encode(solid(c.w, c.h, 0xFF336699));
			var hex = hexOf(out);
			Assert.equals("ffc0001108" + StringTools.hex(c.h, 4).toLowerCase() + StringTools.hex(c.w, 4).toLowerCase() + "03"
				+ "011100" + "021101" + "031101",
				hexSlice(hex, 154, 173), 'SOF0 ${c.w}x${c.h}（:472-489）');
		}
	}

	// writeDHT :163-220：偏移 173 起 420 字节——marker FFC4 + len 01A2(418)
	// + 四张表全量内联（DC 亮度 Tc=0/AC 亮度 Tc=16/DC 色度 Tc=1/AC 色度
	// Tc=17；nrcodes 16 字节 + values，表常量 :12-56）。质量无关，恒定字面量
	public function test_dht_is_fixed_420byte_literal() {
		var out = new JPGEncoder(80).encode(solid(8, 8, 0xFF336699));
		Assert.equals(DHT_FULL, hexSlice(hexOf(out), 173, 593));
	}

	// writeSOS :336-350：偏移 593 起 14 字节（FFDA 000C 03 01:00 02:11
	// 03:11 00 3F 00）；熵数据自偏移 607 起
	public function test_sos_segment_literal() {
		var out = new JPGEncoder(80).encode(solid(8, 8, 0xFF336699));
		Assert.equals(SOS_SEG, hexSlice(hexOf(out), 593, 607));
	}

	// 整帧 byte-exact：8x8 纯色 0xFF336699 quality 80 → 615 字节全量比照
	// （RGB2YUV/fDCTQuant/processDU/writeBits 全链；writeBits :137-142 的
	// 0xFF00 填充与 :254-260 尾部 1 位补齐也在内）。末两字节 EOI FFD9（:261）
	public function test_encode_solid8x8_byte_exact() {
		var out = new JPGEncoder(80).encode(solid(8, 8, 0xFF336699));
		Assert.equals(615, out.length);
		Assert.equals(SOLID8_HEX, hexOf(out));
	}

	// 整帧 byte-exact：16x16 图案（4 MCU）——AC 系数/EOB/RLE/DC 差分链全走
	public function test_encode_pattern16x16_byte_exact() {
		var out = new JPGEncoder(80).encode(pattern16());
		Assert.equals(676, out.length);
		Assert.equals(PAT16_HEX, hexOf(out));
	}

	// BitString.as:6-13（quickshoot copy 与 Master2 copy 逐字同文）：两个
	// public int 字段初值 0、可写——JPGEncoder 的霍夫曼码字载体
	public function test_bitstring_is_plain_value_holder() {
		var bs = new BitString();
		Assert.equals(0, bs.val);
		Assert.equals(0, bs.len);
		bs.val = 5;
		bs.len = 3;
		Assert.equals(5, bs.val);
		Assert.equals(3, bs.len);
	}

	static final SOI_APP0:String = "ffd8ffe000104a46494600010100000100010000";

	static final DHT_FULL:String = "ffc401a20000010501010101010100000000000000000102030405060708090a0b100002010303020403050504040000"
		+ "017d01020300041105122131410613516107227114328191a1082342b1c11552d1f02433627282090a161718191a2526"
		+ "2728292a3435363738393a434445464748494a535455565758595a636465666768696a737475767778797a8384858687"
		+ "88898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9da"
		+ "e1e2e3e4e5e6e7e8e9eaf1f2f3f4f5f6f7f8f9fa0100030101010101010101010000000000000102030405060708090a"
		+ "0b1100020102040403040705040400010277000102031104052131061241510761711322328108144291a1b1c1092333"
		+ "52f0156272d10a162434e125f11718191a262728292a35363738393a434445464748494a535455565758595a63646566"
		+ "6768696a737475767778797a82838485868788898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9ba"
		+ "c2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae2e3e4e5e6e7e8e9eaf2f3f4f5f6f7f8f9fa";

	static final SOS_SEG:String = "ffda000c03010002110311003f00";

	static final DQT50:String = "00100b0c0e0c0a100e0d0e1211101318281a181616183123251d283a333d3c3933383740485c4e404457453738506d51"
		+ "575f626768673e4d71797064785c656763011112121815182f1a1a2f6342384263636363636363636363636363636363"
		+ "63636363636363636363636363636363636363636363636363636363636363636363";

	static final DQT80:String = "0006040506050406060506070706080a100a0a09090a140e0f0c1017141818171416161a1d251f1a1b231c1616202c20"
		+ "232627292a29191f2d302d283025282928010707070a080a130a0a13281a161a28282828282828282828282828282828"
		+ "28282828282828282828282828282828282828282828282828282828282828282828";

	static final DQT1:String = "00ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
		+ "ffffffffffffffffffffffffffffffffff01ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
		+ "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff";

	static final DQT100:String = "000101010101010101010101010101010101010101010101010101010101010101010101010101010101010101010101"
		+ "010101010101010101010101010101010101010101010101010101010101010101010101010101010101010101010101"
		+ "01010101010101010101010101010101010101010101010101010101010101010101";

	static final SOLID8_HEX:String = "ffd8ffe000104a46494600010100000100010000ffdb00840006040506050406060506070706080a100a0a09090a140e"
		+ "0f0c1017141818171416161a1d251f1a1b231c1616202c20232627292a29191f2d302d283025282928010707070a080a"
		+ "130a0a13281a161a28282828282828282828282828282828282828282828282828282828282828282828282828282828"
		+ "28282828282828282828ffc00011080008000803011100021101031101ffc401a2000001050101010101010000000000"
		+ "0000000102030405060708090a0b100002010303020403050504040000017d0102030004110512213141061351610722"
		+ "7114328191a1082342b1c11552d1f02433627282090a161718191a25262728292a3435363738393a434445464748494a"
		+ "535455565758595a636465666768696a737475767778797a838485868788898a92939495969798999aa2a3a4a5a6a7a8"
		+ "a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae1e2e3e4e5e6e7e8e9eaf1f2f3f4f5f6f7f8f9"
		+ "fa0100030101010101010101010000000000000102030405060708090a0b110002010204040304070504040001027700"
		+ "0102031104052131061241510761711322328108144291a1b1c109233352f0156272d10a162434e125f11718191a2627"
		+ "28292a35363738393a434445464748494a535455565758595a636465666768696a737475767778797a82838485868788"
		+ "898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae2"
		+ "e3e4e5e6e7e8e9eaf2f3f4f5f6f7f8f9faffda000c03010002110311003f00e42be9cf9d3fffd9";

	static final PAT16_HEX:String = "ffd8ffe000104a46494600010100000100010000ffdb00840006040506050406060506070706080a100a0a09090a140e"
		+ "0f0c1017141818171416161a1d251f1a1b231c1616202c20232627292a29191f2d302d283025282928010707070a080a"
		+ "130a0a13281a161a28282828282828282828282828282828282828282828282828282828282828282828282828282828"
		+ "28282828282828282828ffc00011080010001003011100021101031101ffc401a2000001050101010101010000000000"
		+ "0000000102030405060708090a0b100002010303020403050504040000017d0102030004110512213141061351610722"
		+ "7114328191a1082342b1c11552d1f02433627282090a161718191a25262728292a3435363738393a434445464748494a"
		+ "535455565758595a636465666768696a737475767778797a838485868788898a92939495969798999aa2a3a4a5a6a7a8"
		+ "a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae1e2e3e4e5e6e7e8e9eaf1f2f3f4f5f6f7f8f9"
		+ "fa0100030101010101010101010000000000000102030405060708090a0b110002010204040304070504040001027700"
		+ "0102031104052131061241510761711322328108144291a1b1c109233352f0156272d10a162434e125f11718191a2627"
		+ "28292a35363738393a434445464748494a535455565758595a636465666768696a737475767778797a82838485868788"
		+ "898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae2"
		+ "e3e4e5e6e7e8e9eaf2f3f4f5f6f7f8f9faffda000c03010002110311003f00f1fd17c33f77e4fd2884c32cccf6d4ef74"
		+ "5f0cfddf93f4aec84cfd0f2cccf6d4ec745f0cfddf93f4af1e133f9e72cccf6d4ef745f0cfddf93f4aec84cfd0f2cccf"
		+ "6d4fffd9";
}
