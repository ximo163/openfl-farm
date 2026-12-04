package;

import openfl.display.MovieClip;
import shim.SymbolClass;

// 好友列表刷新按钮符号（farmui_full_v_40.swf SymbolClass 导出，char#312
// DefineSprite 单帧、内只一枚 PlaceObject2 char#311——无 DoABC 无帧脚本，
// 原版脚本类即空符号绑定壳，decompiled farmui_full_v_40/scripts/
// List_Refresh_btn.as 全空构造器；帧脚本清查无登记项）。原版消费形态是
// 好友列表面板时间轴放置（实例名 refresh_btn）；port 层刷新按钮
//（shim.RefreshButton，issue #120/#143——原版无农场刷新 UI）直构实例，
// 时间轴由 SymbolClass.bind 补挂（List_Item 先例）。
@:keep
class List_Refresh_btn extends MovieClip {
	public function new() {
		super();
		SymbolClass.bind(this, "farmui_full_v_40", "List_Refresh_btn");
	}
}
