package;

import openfl.display.MovieClip;
import openfl.display.SimpleButton;
import openfl.text.TextField;
import shim.SymbolClass;

// PlaneWindow —— plane_v_0.swf 的 SymbolClass 导出符号（char#228，飞机撒肥
// 确认窗）。FarmLandController.hx:410 onPlaneClicked 经
// requestClass("PlaneWindow", this.onPlaneLoaded, getSecondUrl("plane")) 拉起
// （编译期类已注册时 requestClass 的 getClass 短路直回调）、:307
// onPlaneLoaded 经 Utils.getMaterial("PlaneWindow") 反射构造——编译期零引用，
// @:keep + dceAnchor 锚住（issue #302）。构造器零 addFrameScript
// （PlaneWindow.as:23），无帧脚本登记义务。
//
// ABC FVar 六个成员字段照原类镜像（PlaneWindow.as:8-19）：tfQD/tfHrs/tfSum/
// tf1 是 TextField、btnOK/btnClose 是 SimpleButton，全是时间轴 PlaceObject
// 命名的子件。与 MaoPaoFlag 的 infoTxt「不落字段」先例不同：本符号的消费者
// FarmLandController.onPlaneLoaded 取子件走 Reflect.field(_loc1_, "tfHrs")
// 直查字段（无 getChildByName 回退，译码已定不在此改），字段缺席即恒 null、
// 窗体文本/按钮全空白。openfl 侧 swf 3.4.0 AnimateTimeline.__updateInstanceFields
// 在时间轴挂上后按 Type.getInstanceFields 里同名字段回挂子件实例（Flash
// SymbolClass 的实例名→成员变量语义的等价物；js 目标实例字段同样出现在
// getInstanceFields 里，实证 Type.getInstanceFields 逐字段可见）——字段与
// 子件名逐字一致是回挂成立的条件。
//
// 动态字段 __mask__（onPlaneLoaded 写模态遮罩、onPlaneWindowClicked 读后摘）
// 原类是 dynamic class、无对应 FVar，不镜像：js/html5 落实例影子字段读写成立
// （CI 门所在目标）；cpp 侧 Reflect.setField 对无声明字段抛 Invalid field，
// 消费点照译不动是本单边界，另行跟进。
@:keep
class PlaneWindow extends MovieClip {
	// ABC FVar tfQD:TextField（PlaneWindow.as:8）
	public var tfQD:TextField;
	// ABC FVar btnOK:SimpleButton（:9）
	public var btnOK:SimpleButton;
	// ABC FVar tfHrs:TextField（:10）
	public var tfHrs:TextField;
	// ABC FVar tfSum:TextField（:11）
	public var tfSum:TextField;
	// ABC FVar btnClose:SimpleButton（:12）
	public var btnClose:SimpleButton;
	// ABC FVar tf1:TextField（:13）
	public var tf1:TextField;

	public function new() {
		super();
		SymbolClass.bind(this, "plane_v_0", "PlaneWindow");
	}
}
