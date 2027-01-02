package shim;

import haxe.io.Bytes;
import sys.io.File;
import utest.Assert;

/**
 * shim.GifDecoder 解码契约（issue #521 write-tests 阶段，对 throw stub
 * 失败——src/shim/GifDecoder.hx 现为 stub，本文件全部用例红）。被测是
 * shim——原版没有的代码（GIF 解码在 Flash 运行时里，本仓 android 目标的
 * lime 8.3.2 只编了 PNG/JPEG 解码器，故须自带），行为出处 // issue #521。
 *
 * 【期望值推导】（全部经双通道复核：独立 Python 参考 LZW 解码器 + Haxe
 * 线性解码器对同件逐位一致，调色板另按文件字节偏移逐字节读数对实——
 * write-tests 阶段全量普查：20 件样品均 GIF89a、120×120 单帧、帧矩形==
 * 画布、无隔行、无局部调色板，透明件 tindex 255（2 号件 53），15-20 号
 * 不透明）：
 * - 采样件（legacy/deploy/QFarmFlash/source/core/module/ui/flower/
 *   <n>.gif）：调色板自文件偏移 13 起 3 字节/项（GCT，无 LCT），抽检像素
 *   的索引值由双通道 LZW 解码给出，全帧 14400 像素 END 码收尾。
 * - 手造 fixture：最小 GIF89a 按位推导（码流在每行注释里逐码写明），
 *   双通道解码复核一致；覆盖 20 件样品覆盖不到的局部调色板（LCT）面与
 *   LZW 码表语义（KwKwK、流中 CLEAR）的显式钉。
 *
 * 【「图大小/位置与原算法一致」的落点】（issue #521 测试要求 (d)）：
 * 三个加载点完成回调的缩放/居中常量不动——FlowerRenderItem.hx:91-93
 * `_loc2_.width = _loc2_.height = _pictureSize - 4` + x=y=(pictureSize-w)/2
 * （_pictureSize 90/96 两模式 → 86/92，x=y=2）、FlowerCard.hx:237-239
 * w=h=_imgWH-4=92、x=_imgBorder.x+2=22、y=_imgBorder.y+2=47、
 * SendFlowerWindow.hx:206-208 w=h=_imgWH-4=116、x=22、y=47。解码契约保证
 * GifImage.width/height == html5 浏览器解码同一 GIF 的 content 尺寸
 * （120×120，画布==帧矩形，20 件逐件核实）——同一输入进同一常量数学，
 * android/html5 两侧画面落位一致。显示面本身归 CI web-smoke/场景对拍，
 * 不在单测。
 */
class GifDecoderTest {
	static inline var DEPLOY:String = "legacy/deploy/QFarmFlash/source/core/module/ui/flower/";

	public function new() {}

	static function hex(s:String):Bytes {
		var b:Bytes = Bytes.alloc(s.length >> 1);
		for (i in 0...b.length) {
			b.set(i, Std.parseInt("0x" + s.substr(i * 2, 2)));
		}
		return b;
	}

	static function argbAt(img:GifImage, x:Int, y:Int):UInt {
		return img.pixels[y * img.width + x];
	}

	static function alphaAt(img:GifImage, x:Int, y:Int):Int {
		return img.pixels[y * img.width + x] >>> 24;
	}

	// ------------------------------------------------------------------
	// 采样件抽检（issue #521 测试要求原文「用部署包里的真 gif 做样本，
	// 至少一个带透明、一个不带」——1/2 号带透明（tindex 255/53，两档
	// mcs 8）、15 号全不透明（mcs 7，GCT 128 项），三件盖两档码宽、两档
	// 调色板大小、两档透明形态）
	public function test_sample_files_decode_to_expected_canvas_and_pixels() {
		var rows:Array<{file:String, spots:Array<{x:Int, y:Int, argb:UInt, why:String}>}> = [
			{
				file: "1.gif",
				spots: [
					// legacy/deploy/.../flower/1.gif GCT palette[55] @13+3*55=178
					// = ED F3 D2（字节级读数）；(5,5) 索引 55 双通道 LZW 解码一致
					{x: 5, y: 5, argb: 0xFFEDF3D2, why: "palette[55] (237,243,210) @178"},
					// palette[109] @13+3*109=340 = DC E5 AF；(60,60) 索引 109
					{x: 60, y: 60, argb: 0xFFDCE5AF, why: "palette[109] (220,229,175) @340"},
					// palette[254] @13+3*254=775 = FF FF FF（与透明项 255 同
					// RGB——抗陷阱位，见透明用例）；(30,30) 索引 254 不透明
					{x: 30, y: 30, argb: 0xFFFFFFFF, why: "palette[254] (255,255,255) @775"}
				]
			},
			{
				file: "2.gif",
				spots: [
					// legacy/deploy/.../flower/2.gif GCT palette[34] @13+3*34=115
					// = A8 BB 6D；(5,5) 索引 34 双通道解码一致
					{x: 5, y: 5, argb: 0xFFA8BB6D, why: "palette[34] (168,187,109) @115"},
					// palette[99] @13+3*99=310 = D2 E9 EB；(60,60) 索引 99
					{x: 60, y: 60, argb: 0xFFD2E9EB, why: "palette[99] (210,233,235) @310"}
				]
			},
			{
				file: "15.gif",
				spots: [
					// legacy/deploy/.../flower/15.gif 无 GCE 透明（全不透明件），
					// GCT 128 项、mcs 7；palette[38] @13+3*38=127 = F6 F9 BA
					{x: 0, y: 0, argb: 0xFFF6F9BA, why: "palette[38] (246,249,186) @127"},
					// palette[126] @13+3*126=391 = FF FF FB；(5,5) 索引 126
					{x: 5, y: 5, argb: 0xFFFFFFFB, why: "palette[126] (255,255,251) @391"},
					// palette[74] @13+3*74=235 = A7 F4 42；(30,30) 索引 74
					{x: 30, y: 30, argb: 0xFFA7F442, why: "palette[74] (167,244,66) @235"},
					// palette[31] @13+3*31=106 = FC FE EA；(60,60) 索引 31
					{x: 60, y: 60, argb: 0xFFFCFEEA, why: "palette[31] (252,254,234) @106"},
					// palette[2] @13+3*2=19 = A3 E0 D3；(119,119) 索引 2
					{x: 119, y: 119, argb: 0xFFA3E0D3, why: "palette[2] (163,224,211) @19"}
				]
			}
		];
		for (r in rows) {
			var img:Null<GifImage> = GifDecoder.decode(File.getBytes(DEPLOY + r.file));
			Assert.isTrue(img != null, '${r.file} 必须解出图（部署包真件，issue #521 样本）');
			if (img == null) {
				continue;
			}
			// 20 件样品逐件普查：画布 120×120 == 帧矩形 == html5 浏览器解码
			// 的 content 尺寸（见类头「图大小/位置」节）
			Assert.equals(120, img.width, '${r.file} 画布宽必须 120（GIF 逻辑屏幕宽）');
			Assert.equals(120, img.height, '${r.file} 画布高必须 120');
			Assert.equals(120 * 120, img.pixels.length, '${r.file} 像素数必须 14400（行主序全画布）');
			for (s in r.spots) {
				Assert.equals(s.argb, argbAt(img, s.x, s.y),
					'${r.file} (${s.x},${s.y}) 期望 0x${StringTools.hex(s.argb, 8)}（${s.why}）');
			}
		}
	}

	// 透明位 alpha 0（issue #521 测试要求原文「透明的位置 alpha 为 0」）。
	// 透明按 GCE 透明色**索引**判，不按 RGB 值判：1.gif (30,30) 的索引 254
	// 与透明索引 255 同是纯白 FF FF FF（@775/@778 字节级核实）——按 RGB 判
	// 透明的解码器会把这个不透明像素抠成透明，画面出洞。alpha 0 之下的 RGB
	// 通道值不约束（画面不可见，见 GifImage.pixels 契约注）。
	public function test_transparent_index_pixels_have_alpha_zero() {
		// legacy/deploy/.../flower/1.gif：GCE tindex=255；(0,0)/(119,119)
		// 索引 255（双通道解码一致，角位即透明）
		var f1:Null<GifImage> = GifDecoder.decode(File.getBytes(DEPLOY + "1.gif"));
		Assert.isTrue(f1 != null, "1.gif 必须解出图");
		if (f1 != null) {
			Assert.equals(0, alphaAt(f1, 0, 0), "1.gif (0,0) 索引 255 == tindex，alpha 必须 0");
			Assert.equals(0, alphaAt(f1, 119, 119), "1.gif (119,119) 索引 255 == tindex，alpha 必须 0");
			// 抗陷阱位：同 RGB 不透明像素不许被误判透明
			Assert.equals(0xFF, alphaAt(f1, 30, 30),
				"1.gif (30,30) 索引 254 与透明索引同 RGB（均 FF FF FF）但不透明，alpha 必须 0xFF");
			Assert.equals(0xFFFFFFFF, argbAt(f1, 30, 30), "1.gif (30,30) 全值必须 0xFFFFFFFF");
		}
		// legacy/deploy/.../flower/2.gif：GCE tindex=53（非 255 的中间号位，
		// 调色板 @13+3*53=172 = CC EB E2）；(0,0) 索引 53
		var f2:Null<GifImage> = GifDecoder.decode(File.getBytes(DEPLOY + "2.gif"));
		Assert.isTrue(f2 != null, "2.gif 必须解出图");
		if (f2 != null) {
			Assert.equals(0, alphaAt(f2, 0, 0), "2.gif (0,0) 索引 53 == tindex，alpha 必须 0");
		}
	}

	// ------------------------------------------------------------------
	// 手造最小 fixture：局部调色板（LCT）+ GCE 透明（20 件样品全用 GCT 无
	// LCT，issue #521 要什么「全局/局部调色板」的 LCT 面只有本件盖）。
	// 按位推导（双通道解码复核一致）：GIF89a 画布 2×1 无 GCT；GCE packed
	// 0x01 透明索引 1；图像描述符 packed 0x81 带 LCT 4 项（FF0000/0000FF/
	// 00FF00/FFFFFF）；mcs=2；LZW 子块 `02 44 0a` = 码流 [CLEAR(4), 字面
	// 0, 字面 1, END(5)] 3 位 LSB 先行——恰好铺满 2 像素。
	// 预期：(0,0) 索引 0 → LCT[0] 红；(1,0) 索引 1 == tindex → alpha 0。
	public function test_local_palette_and_gce_transparency_fixture() {
		var img:Null<GifImage> = GifDecoder.decode(hex(
			"4749463839610200010000000021f90401000001002c000000000200010081" // 头+GCE+描述符
			+ "ff00000000ff00ff00ffffff" // LCT 4 项
			+ "0202440a003b" // mcs=2 + 子块 [CLEAR,0,1,END] + 终结 + 尾
		));
		Assert.isTrue(img != null, "LCT+GCE fixture 必须解出图");
		if (img == null) {
			return;
		}
		Assert.equals(2, img.width, "fixture 画布宽 2");
		Assert.equals(1, img.height, "fixture 画布高 1");
		Assert.equals(2, img.pixels.length, "fixture 像素数 2");
		Assert.equals(0xFFFF0000, argbAt(img, 0, 0), "(0,0) 索引 0 → LCT[0] (255,0,0)");
		Assert.equals(0, alphaAt(img, 1, 0), "(1,0) 索引 1 == GCE tindex → alpha 0");
	}

	// LZW 码表语义显式钉（码流逐码按位推导，双通道复核一致）：
	// - KwKwK：码 == 下一码位（表里还没有）时，取「前串 + 前串首字节」——
	//   解码器最经典的错法就是把它当坏码。
	// - 流中 CLEAR：码表/码宽/前码全复位——复不干净就会把复位后的字面量
	//   错挂到旧表上。
	public function test_lzw_code_table_semantics_fixtures() {
		// KwKwK：画布 3×1，LCT 4 项，mcs=2；子块 `02 94 0b` = 码流
		// [CLEAR, 字面 2, 6(==下一码位 → [2]+[2] 两个像素), END]——
		// 3 像素恰好铺满，全索引 2 → LCT[2] 绿
		var kw:Null<GifImage> = GifDecoder.decode(hex(
			"4749463839610300010000000021f90401000001002c000000000300010081"
			+ "ff00000000ff00ff00ffffff0202940b003b"
		));
		Assert.isTrue(kw != null, "KwKwK fixture 必须解出图（码 == 下一码位是合法码）");
		if (kw != null) {
			Assert.equals(3, kw.pixels.length, "KwKwK fixture 像素数 3（字面 1 + KwKwK 2）");
			Assert.equals(0xFF00FF00, argbAt(kw, 0, 0), "KwKwK (0,0) 索引 2 → LCT[2] (0,255,0)");
			Assert.equals(0xFF00FF00, argbAt(kw, 1, 0), "KwKwK (1,0) KwKwK 展开首像素 → 同绿");
			Assert.equals(0xFF00FF00, argbAt(kw, 2, 0), "KwKwK (2,0) KwKwK 展开次像素 → 同绿");
		}
		// 流中 CLEAR：画布 2×1，子块 `02 14 57` = 码流 [CLEAR, 字面 2,
		// CLEAR(复位), 字面 3, END]；(0,0) 索引 2 → 绿、(1,0) 索引 3 →
		// LCT[3] 白——复位失败（码宽/前码/码表任一没回干净）的解码器在此
		// 必然读错值或报坏码
		var mc:Null<GifImage> = GifDecoder.decode(hex(
			"4749463839610200010000000021f90401000001002c000000000200010081"
			+ "ff00000000ff00ff00ffffff02021457003b"
		));
		Assert.isTrue(mc != null, "流中 CLEAR fixture 必须解出图");
		if (mc != null) {
			Assert.equals(0xFF00FF00, argbAt(mc, 0, 0), "CLEAR 后字面 2 → (0,0) LCT[2] 绿");
			Assert.equals(0xFFFFFFFF, argbAt(mc, 1, 0), "字面 3 → (1,0) LCT[3] (255,255,255) 白");
		}
	}

	// ------------------------------------------------------------------
	// 截断归一（issue #521 要什么原文「截断的 GIF → 空，不抛异常不挂死」。
	// 输入来自网络下发字节流，任何切点都不许越界读/抛错/死循环）。切点
	// 按 1.gif（14081 字节，packed 0xF7：GCT 256 项占 13..780，字节 781
	// 起 GCE 21 F9，后接图像描述符与 52 个 LZW 子块）的结构位取：
	// 0=空串、3=魔数中、6=魔数完 LSD 缺、10=LSD 中、13=LSD 完 GCT 缺
	//（GCT 旗标已立）、400=GCT 中、781=GCT 完 GCE 缺、782=GCE 标签后
	// 断、5000=LZW 子块链中、7040=尾部子块中。整件对照行：全量必须解出。
	public function test_truncated_files_return_null() {
		var full:Bytes = File.getBytes(DEPLOY + "1.gif");
		Assert.equals(14081, full.length, "1.gif 尺寸锚（普查值；变了 = 切点注释要重排）");
		Assert.isTrue(GifDecoder.decode(full) != null, "整件对照：1.gif 必须解出图");
		var cuts:Array<Int> = [0, 3, 6, 10, 13, 400, 781, 782, 5000, 7040];
		for (n in cuts) {
			Assert.isNull(GifDecoder.decode(full.sub(0, n)),
				'1.gif 截到 ${n} 字节必须返回 null（结构截断，不抛不挂）');
		}
	}

	// 坏数据归一（issue #521 测试要求原文「corrupt data → empty (no throw,
	// no infinite loop)」——utest 会把异常记成错误，本用例走完即证未抛）：
	// 空输入 / 非 GIF 魔数 / 坏码（码 > 下一码位且 != 它）/ 帧像素数与声明
	// 不符（欠铺与过铺各一件）/ null 输入按最坏数据对待。
	public function test_corrupt_inputs_return_null() {
		// 空输入
		Assert.isNull(GifDecoder.decode(Bytes.alloc(0)), "空输入必须 null");
		// 非 GIF 魔数（PNG 头）
		Assert.isNull(GifDecoder.decode(hex("504e470d0a1a0a00000000")), "非 GIF 魔数必须 null");
		// 坏码：画布 2×1，子块 `02 cc 01` = 码流 [CLEAR, 字面 1, 7]——
		// 此时下一码位是 6，7 既不在表里也不等于 6，纯坏码
		Assert.isNull(GifDecoder.decode(hex(
			"4749463839610200010000000021f90401000001002c000000000200010081"
			+ "ff00000000ff00ff00ffffff0202cc01003b"
		)), "坏码（7 > 下一码位 6 且 != 6）必须 null，不许抛");
		// 欠铺：子块 `02 44 01` = 码流 [CLEAR, 字面 0, END] 干净收尾但只
		// 铺 1 像素 < 2×1 声明——帧数据不完整
		Assert.isNull(GifDecoder.decode(hex(
			"4749463839610200010000000021f90401000001002c000000000200010081"
			+ "ff00000000ff00ff00ffffff02024401003b"
		)), "帧欠铺（1 像素 < 2 声明）必须 null");
		// 过铺：子块 `02 84 01` = 码流 [CLEAR, 字面 0, 6(==下一码位 →
		// KwKwK 合法)] 后无 END，填充位继续吐字面 0，共 5 像素 > 2×1 声明
		Assert.isNull(GifDecoder.decode(hex(
			"4749463839610200010000000021f90401000001002c000000000200010081"
			+ "ff00000000ff00ff00ffffff02028401003b"
		)), "帧过铺（5 像素 > 2 声明）必须 null");
		// null 输入：按最坏数据对待（// issue #521「不抛异常」的退化形态，
		// 真机加载点的字节来自网络层，防御位不许 NPE 闪退）
		Assert.isNull(GifDecoder.decode(null), "null 输入必须 null（不抛）");
	}
}
