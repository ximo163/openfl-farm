package;

import openfl.display.Sprite;
import shim.ClipProps;
import shim.ContextMenu;
import shim.ContextMenuItem;
import utest.Assert;

/**
 * VersionUtil 纯逻辑（issue #93 write-tests，对 stub 失败）：根包
 * VersionUtil.setRightMenu 的构建号推导与右键菜单项装配。注意此类与
 * main3 的 common.misc.VersionUtil 是**两个不同的类**（根包版无
 * versionString 静态、右键走 flash ContextMenu 直连而非 RightMenu 工具）。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/VersionUtil.as
 * —— setRightMenu :16-32（versionXml ByteArray → XML；build.@time
 *   split(" ")[0].split("-").join("")——"2010-07-08 17:25:00" →
 *   "20100708"；build.@count Number 后 toString(36).toLocaleUpperCase()
 *   ——258 → "76"；param2.replace("@build", 串) 首次替换；确保
 *   contextMenu → hideBuiltInItems → customItems.push(new
 *   ContextMenuItem(param2, false, false))——**separatorBefore=false、
 *   enabled=false** 两参逐字）；
 * —— versionXml 数据：legacy/deploy 部署 swf 内嵌二进制（Master2
 *   VersionUtil_versionXml 符号，63_VersionUtil_versionXml.bin）——
 *   `<build count="258" time="2010-07-08 17:25:00"/>` 逐字，派生串
 *   "20100708.76" 即由此两属性算出。
 *
 * 驱动说明：openfl 无 ContextMenu（src/shim/ContextMenu.hx 头注
 * PORT-NOTE），翻译的等价物走 shim.ContextMenu/ContextMenuItem +
 * ClipProps 侧表挂 contextMenu（com.cbmland.ui.RightMenu 既有先例——
 * RightMenu.hx:16-35）。断言落在 ClipProps.get(sprite,"contextMenu")
 * 的 customItems 数组上；Sprite 用真构造（无素材链）。toString(36)
 * 大写语义对 <10 基数码无区分度，补 258="76" 之外的进位用例不行——
 * 数据钉死就一组，逐字即可。
 */
class VersionUtilTest {
	public function new() {}

	function teardown() {
		// 无共享静态位——versionXml 是 final 数据类引用，无副作用面
	}

	// setRightMenu :22-24（time 首段去连字 + count 36 进制大写 →
	// "20100708.76"；replace 的 @build 占位替换进 caption）
	public function test_setRightMenu_derives_build_caption() {
		var host = new Sprite();
		VersionUtil.setRightMenu(host);
		var menu:ContextMenu = cast ClipProps.get(host, "contextMenu");
		Assert.notNull(menu);
		Assert.equals(1, menu.customItems.length);
		var item:ContextMenuItem = cast menu.customItems[0];
		Assert.equals("Build 20100708.76", item.caption);
	}

	// ContextMenuItem(param2, false, false)（:31——separatorBefore=false、
	// enabled=false；visible 走 shim 构造缺省 true——原文三参，第四参
	// 缺省）
	public function test_menu_item_flags_verbatim() {
		var host = new Sprite();
		VersionUtil.setRightMenu(host);
		var menu:ContextMenu = cast ClipProps.get(host, "contextMenu");
		var item:ContextMenuItem = cast menu.customItems[0];
		Assert.isFalse(item.separatorBefore);
		Assert.isFalse(item.enabled);
	}

	// 自定义模板替换（:24——replace 的是 param2 里的 "@build"；自定义
	// 串 "版本 @build 构建" → 同位代入）
	public function test_custom_template_substitution() {
		var host = new Sprite();
		VersionUtil.setRightMenu(host, "版本 @build 构建");
		var menu:ContextMenu = cast ClipProps.get(host, "contextMenu");
		var item:ContextMenuItem = cast menu.customItems[0];
		Assert.equals("版本 20100708.76 构建", item.caption);
	}

	// 已有 contextMenu 复用（:27——`param1.contextMenu || new ContextMenu()`：
	// 已挂菜单时不新建，菜单项 push 进既有 customItems）
	public function test_existing_contextmenu_reused() {
		var host = new Sprite();
		var pre = new ContextMenu();
		ClipProps.set(host, "contextMenu", pre);
		VersionUtil.setRightMenu(host);
		var menu:ContextMenu = cast ClipProps.get(host, "contextMenu");
		Assert.same(pre, menu);
		Assert.equals(1, menu.customItems.length);
	}
}
