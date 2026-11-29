package wild.com.shell.model.tipText;

/**
 * wild.com.Shell.model.TipText.StaticTextTip —— StaticTextTip.as 的签名面
 * stub（issue #89 write-tests；真身归 activities 模块「wild 野兽(丛林)」
 * 子系统，见 spec/modules/activities.json wild.com.Shell.model.TipText.StaticTextTip
 * ——非 #89 翻译范围，本 stub 只为牧场商店窗编译链而落，BeastAPI 先例）。
 * 黄钻提示静态查询：showYellowTool/ShopGetYellow 读 DataShell 配置。
 * legacy/decompiled/Master2_v_142/scripts/wild/com/Shell/model/TipText/StaticTextTip.as。
 *
 * PORT-NOTE(命名)：原包 `wild.com.Shell.model.TipText` 的 Shell/TipText 段
 * 首字母大写，Haxe 包段必须小写开头，落 `wild.com.shell.model.tipText`
 * （mc.fBridge 同款先例，deviations 候选）。
 */
@:keep
class StaticTextTip {
	// StaticTextTip.as:9
	private static var instance:StaticTextTip;

	// StaticTextTip.as:11-12
	private var shopTipText:String = "";
	private var wildStageTipText:String = "";

	public function new() {}

	// StaticTextTip.as:18-24（getInstance——单例通道）
	public static function getInstance():StaticTextTip {
		if (instance == null) {
			instance = new StaticTextTip();
		}
		return instance;
	}

	// StaticTextTip.as:44-58（showYellowTool——按道具名查黄钻免费提示，
	// ShopTinWindow.setData 的黄钻通道开关；返回 false 为常态——原逻辑
	// 依赖 wild DataShell 配置，stub 恒 false 即「无黄钻提示」分支）
	public function showYellowTool(param1:String):Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// StaticTextTip.as:60-71（ShopGetYellow——取 vip_tip 文案）
	public function ShopGetYellow(param1:String):String {
		throw new openfl.errors.Error("not implemented");
	}
}
