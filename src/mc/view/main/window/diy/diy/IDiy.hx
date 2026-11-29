package mc.view.main.window.diy.diy;

/**
 * mc.view.main.window.diy.Diy.IDiy —— IDiy.as 逐句对应（接口无体，成员面
 * 即真身——issue #90 write-tests 立）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/window/diy/Diy/IDiy.as
 * （14 行——CurrentDiy/MyDiy 共约接口：setLVDiy 黄钻角标开关 + data 存取）。
 *
 * PORT-NOTE(命名)：原包 `mc.view.main.window.diy.Diy` 的 Diy 段首字母大写，
 * Haxe 包段必须小写开头，落 `diy`（类名不变——windowControl/research
 * 同款先例）。全包名 `mc.view.main.window.diy.diy`——与父包
 * `mc.view.main.window.diy`（DiyWindow/DiyTile 等所在）不冲突：包段
 * 逐段独立，`diy.diy` 是其合法子包。
 */
interface IDiy {
	// IDiy.as:6
	function setLVDiy(param1:Bool = false):Void;

	// IDiy.as:8-10
	function get_data():Array<Dynamic>;
	function set_data(param1:Array<Dynamic>):Array<Dynamic>;
}
