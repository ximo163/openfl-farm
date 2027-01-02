package shim;

import sys.FileSystem;
import sys.io.File;
import utest.Assert;

/**
 * ErrorFloatWindow 补漏门（issue #515 第 4 项的交付件守卫）：
 * mc 树唯一活取用的无类名符号。floatWindow(param1, "Exclamation") 路经
 * getFloatTip(param1, "ErrorFloatWindow") 间接取材——#305 字面量门只认
 * getMaterial/getClass 直接字面量，参数直传漏网（#515 普查枚举，tools/
 * pasture_skin_census.py 的「mc 树活取用缺口」门即本缺口）。
 * MaterialLib.searchClass → Type.resolveClass 只看编译期类表：shim 缺席
 * 即恒 null、感叹号气泡底板素材静默空白（issue #289 故障形态本体）。
 *
 * 出处链：src/mc/control/MainCommand.hx:3250 =
 * legacy/decompiled/Master2_v_142/scripts/mc/control/MainCommand.as:3515
 * `_loc3_ = this.getFloatTip(param1,"ErrorFloatWindow")`；真正取材点
 * MainCommand.hx:541 getFloatTip 的 MaterialLib.getMaterial(param2)。
 * 符号本体：farmui2_v_44.swf SymbolClass 导出 char#239 DefineSprite
 * （tools/probe_symbol_types.py walk 实证）。
 *
 * 红面（对 pre-fix 失败，#515 implement 前已验证）：
 * - test_shim_file_binds_farmui2_44：src/ErrorFloatWindow.hx 缺席红
 *   （pre-fix：FileSystem.exists false）；
 * - test_dce_anchor_row_present：SymbolClass.dceAnchor 缺 ErrorFloatWindow
 *   锚行红（pre-fix：regex 无命中）——-dce full 下零编译期引用类不进
 *   产物、resolveClass 恒 null，锚与 @:keep 缺一不可。
 * test_fetch_site_still_passes_name 是恒绿钉（引用链保护：取材点被改形/
 * 删名时先来这里对质，不是红面）。
 */
class ErrorFloatWindowShimTest {
	static inline var SHIM:String = "src/ErrorFloatWindow.hx";
	static inline var MAIN_COMMAND:String = "src/mc/control/MainCommand.hx";
	static inline var SYMBOL_CLASS:String = "src/shim/SymbolClass.hx";

	public function new() {}

	// shim 形态：纯符号绑定（ScrollBarIcon/#305 先例）——MovieClip 基类、
	// @:keep 保命、bind 恰一条且指向牧场自己的 farmui2_v_44。名字不在 78
	// 同名域（农场两库无此导出），不需要 SkinRoute 分流表——#305 族「牧场
	// 专属符号直绑牧场库」同款。
	public function test_shim_file_binds_farmui2_44() {
		if (!FileSystem.exists(SHIM)) {
			Assert.fail(SHIM + " 缺席——mc 树活取用的无类名符号没有 shim，"
				+ "MaterialLib.getClass(\"ErrorFloatWindow\") 恒 null、气泡底板空白（issue #289 形态）");
			return;
		}
		var txt:String = File.getContent(SHIM);
		Assert.isTrue(txt.indexOf("@:keep") >= 0, SHIM + " 缺 @:keep——shim 类零编译期引用，不保命即不进产物");
		Assert.isTrue(txt.indexOf("class ErrorFloatWindow extends MovieClip") >= 0,
			SHIM + " 必须是 MovieClip 纯符号绑定（char#239 DefineSprite）");
		var binds:Array<String> = [];
		each(new EReg("SymbolClass\\.(bind|bindButton|bindBitmap)\\(this, \"([^\"]+)\", \"ErrorFloatWindow\"\\)", ""),
			txt, function(r) binds.push(r.matched(1) + "@" + r.matched(2)));
		Assert.equals(1, binds.length, SHIM + " 的 bind 调用数 " + binds.length + " ≠ 1（形态漂移）");
		Assert.equals("bind@farmui2_v_44", binds[0],
			"唯一绑定必须是 bind → farmui2_v_44（DefineSprite + 牧场自己的库）");
	}

	// dce 锚行：反射类不锚即被裁（SymbolClass.dceAnchor 头注同款；主表尾
	// #515 组——DceAnchorPasture 块是 gen_pasture_symbol_shims.py 整体重写
	// 物勿手改，故锚进主表）。
	public function test_dce_anchor_row_present() {
		var txt:String = File.getContent(SYMBOL_CLASS);
		var at:Int = txt.indexOf("dceAnchor = [");
		Assert.isTrue(at >= 0, SYMBOL_CLASS + " 缺 dceAnchor 数组——文件形态漂移");
		var region:String = txt.substr(at, txt.indexOf("];", at) - at);
		Assert.isTrue(new EReg("^\\s*ErrorFloatWindow,?\\s*$", "m").match(region),
			"SymbolClass.dceAnchor 缺 ErrorFloatWindow 锚行——-dce full 下零引用类不进产物，"
			+ "MaterialLib.getClass 恒 null（issue #289 形态），锚行必须在主表（#515 组）");
	}

	// 引用链恒绿钉：取材点双面（移植 :3250 / 原版 MainCommand.as:3515）。
	// getFloatTip(:541) 的 getMaterial(param2) 是真正取材位——间接形态正是
	// #305 门盲区、本 shim 存在的理由，改形/删名先来这里显式裁决。
	public function test_fetch_site_still_passes_name_through_getfloattip() {
		var txt:String = File.getContent(MAIN_COMMAND);
		Assert.isTrue(txt.indexOf("getFloatTip(param1, \"ErrorFloatWindow\")") >= 0,
			MAIN_COMMAND + " 缺 getFloatTip(param1, \"ErrorFloatWindow\") 直传——"
			+ "取材链变形态时先核 legacy MainCommand.as:3515 再改本测试（显式裁决）");
		Assert.isTrue(txt.indexOf("MaterialLib.getInstance().getMaterial(param2)") >= 0,
			MAIN_COMMAND + " 缺 getFloatTip 的 getMaterial(param2) 取材位——间接取材链断了，"
			+ "shim 的存在理由需重新裁决");
	}

	// eval 正则安全迭代（SkinRouteTest.each 同款：matchSub 在中文文本上
	// 坐标错层，切片成新 String 再整体 match）
	static function each(re:EReg, s:String, fn:EReg->Void):Void {
		var rest:String = s;
		while (re.match(rest)) {
			var m:{pos:Int, len:Int} = re.matchedPos();
			if (m.len <= 0) break;
			fn(re);
			rest = rest.substr(m.pos + m.len);
		}
	}
}
