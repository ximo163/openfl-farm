package shim;

import sys.io.File;
import utest.Assert;

/**
 * Project.xml 的 openfl_force_gl_cacheasbitmap 守卫（// issue #438 要做
 * 什么第 4 条：「读取 Project.xml，断言 android 的 openfl_force_gl_
 * cacheasbitmap 仍在」）。
 *
 * 去掉这个 haxedef 会发生什么（机制出处逐环核实）：
 * 自身挂滤镜的 TextField 在 android 上默认走 Cairo 子渲染器——
 * CairoTextField.render 把文字位图密度写成 graphics.__bitmapScaleX =
 * pixelRatio（openfl 9.5.2 display/_internal/CairoTextField.hx:179），
 * 但紧接着 CairoGraphics.render 在无 scale9Grid 分支把它重置回 1
 * （CairoGraphics.hx:1859），CairoShape 再用整面 paint() 贴图——文字
 * backing 的实际纹素密度是 pixelRatio 倍，贴图却按密度 1 的整面画，
 * __pixelRatio=k（shim.CacheHiRes，#328 的真机密度修复）下字被放大
 * k 倍：顶栏昵称 NameText、金币与人品 PropertyText、商店 CropItem 与
 * 仓库 PlantRenderItem 的等级角标、右下角 UIController 的「0/6」
 *（// issue #436/#438 已确认放大过的清单，2026-12-27 真机）。
 * canvas 路（html5）用 drawImage(canvas, 0, 0, width, height) 显式
 * 按目标尺寸贴，缩放自动抵消——同一机制在 node 探针上看不出来，本
 * 守卫因此读工程文件而不是探渲染结果。
 *
 * 本测试是冻结型守卫：#436 落地后它即为绿（含 write-tests 阶段），护的
 * 是未来改动——任何人从 Project.xml 摘掉或改写这个 haxedef，放大回归
 * 只在真机可见（容器内所有渲染通道都不复现 Cairo 路的重置行为），
 * 测试是它在仓库里唯一的机器面。
 *
 * 测试纪律：只解析 XML 结构不断言文本行序——haxedef 在 <project> 下的
 * 位置、注释增删都不影响语义。
 */
class ProjectXmlGlCacheGuardTest {
	public function new() {}

	// 找出 Project.xml 里全部 name == openfl_force_gl_cacheasbitmap 的
	// haxedef 元素（去重/重复声明也在守卫面内——重复声明若一有一无
	// android 条件，实际生效面取决于 openfl 构建工具的合并行为，超出
	// 本守卫能裁决的范围，按「恰一枚」钉死）
	static function glCacheDefs():Array<Xml> {
		var doc = Xml.parse(File.getContent("Project.xml"));
		var root = doc.firstElement();
		var out:Array<Xml> = [];
		for (el in root.elements()) {
			if (el.nodeName == "haxedef" && el.get("name") == "openfl_force_gl_cacheasbitmap") {
				out.push(el);
			}
		}
		return out;
	}

	// // issue #438 要做什么第 4 条：android 的 haxedef 仍在——摘掉它，
	// 带滤镜文字在真机退回 Cairo 路，被 CairoGraphics.hx:1859 重置密度
	// 后按整面 paint 放大 k 倍（机制见类头，真机放大清单出处 // issue #436）
	public function test_project_xml_keeps_gl_cacheasbitmap_haxedef() {
		Assert.equals(1, glCacheDefs().length,
			"Project.xml 须恰有一枚 openfl_force_gl_cacheasbitmap haxedef——去掉它，自身挂滤镜的 TextField 在 android 退回 Cairo 子渲染器，文字 backing 密度被 CairoGraphics 重置后整面贴图、放大 k 倍（// issue #438；昵称/金币/等级角标 2026-12-27 真机实证）");
	}

	// 同条的后半：条件必须限 android。html5 是 canvas 渲染本无此病，
	// 若 haxedef 无条件生效，html5 的缓存位图也改走 GPU 路——「html5
	// 行为不变」（// issue #438 要做什么第 1 条）被破坏
	public function test_haxedef_scoped_to_android_only() {
		var defs = glCacheDefs();
		if (defs.length == 0) {
			Assert.fail("openfl_force_gl_cacheasbitmap haxedef 缺失（上一条守卫的红面）");
			return;
		}
		Assert.equals("android", defs[0].get("if"),
			"haxedef 须 if=\"android\" 限定（// issue #438；html5 canvas 路无此病，无条件生效会破坏「html5 行为不变」验收）");
	}
}
