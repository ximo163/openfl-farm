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
// ABC FVar 六个成员字段照原类镜像（PlaneWindow.as:11-21）：tfQD/tfHrs/tfSum/
// tf1 是 TextField、btnOK/btnClose 是 SimpleButton，全是时间轴 PlaceObject
// 命名的子件。与 MaoPaoFlag 的 infoTxt「不落字段」先例不同：本符号的消费者
// FarmLandController.onPlaneLoaded 取子件走 Reflect.field(_loc1_, "tfHrs")
// 直查字段（无 getChildByName 回退，译码已定不在此改），字段缺席即恒 null。
// openfl 侧 swf 3.4.0 AnimateTimeline.__updateInstanceFields 在时间轴挂上
// 后按 Type.getInstanceFields 里同名字段回挂子件实例（Flash SymbolClass 的
// 实例名→成员变量语义的等价物；js 目标实例字段同样出现在 getInstanceFields
// 里，实证 Type.getInstanceFields 逐字段可见）——字段与子件名逐字一致是
// 回挂成立的条件。镜像恢复的是**稳态**接线；消费点无判空直写
// （onPlaneLoaded :332-333 tfHrs.text），字段为 null 即 TypeError，不存在
// 「窗体全空白」的静默中间态——见下条已知遗留。
//
// 【已知遗留（review-impl round 1 驳回补登记，2026-12-23；登记型偏差候选，
// spec/deviations.json 落账归人）】首用崩溃链：镜像只救稳态，救不了首用。
// 冷启动后首次点飞机，onPlaneClicked（FarmLandController.hx:404，:410
// requestClass("PlaneWindow", this.onPlaneLoaded, getSecondUrl("plane"))）里
// getClass 命中编译期注册的本壳类 → requestClass 短路**同步**直回调
// （RSLManager.hx:127-137）——此刻 plane_v_0 必未装载（非 preload，且库内
// 另两个符号的消费全在飞机流程内部、晚于开窗：PlaneAnimation 的
// EVENT_PLAY_PLANE 由撒肥 CGI 应答派发（FarmLandModel.hx:353），
// LandCropEffect 的 animation:true EVENT_LAND_CHANGED 只在
// onReloadLandsSuccess 的 _refreshLands 支（:965）派发、该数组唯一
// 填充点 countNoneMatureLands（:591-609）仅两处调用、全在飞机流程内
// （onPlaneLoaded :326 开窗装配、callPlane FarmLandModel.hx:1266 确认
// 下单），开窗之前零暖库路径）→ getMaterial 反射构造本类时
// SymbolClass.bind 只把实例入 pending 队列、异步拉库（SymbolClass.hx:507-
// 509），构造器返回空剪辑：时间轴未挂、__updateInstanceFields 未跑，六个
// 镜像字段全 null → onPlaneLoaded 无判空直写 cast(Reflect.field(_loc1_,
// "tfHrs"), TextField).text（:332-333）即 TypeError（html5/js 的
// undefined.text），崩溃点先于 :359 的 addEventListener(CLICK)——:317-319
// 的模态遮罩已铺满 stage、窗口永不可关、点击全被吞，全 UI 锁死。确定性：
// 每次冷启动的首次飞机点击必中；库装载完成后（首用之后的构造）走同步
// attach（SymbolClass.hx:504）即恢复正常，「首用一拍之差」。原版无此形态：
// AS3 里 PlaneWindow 类只在 swf 网络加载完成后才注册进
// ApplicationDomain，onPlaneLoaded 运行时时间轴必然已挂——编译期类注册
// vs 按需网络加载的时序冲突族（#274 CardsGameWindow 同族；lessons #300 条
// 「补壳必须同单审查消费点 ctor 装配面」防的正是本形态）。修法方向＝消费
// 点接线进 SymbolClass.afterAttach 待绑窗口重放（Crop.hx:213-226 先例）——
// onPlaneLoaded 被 #295 判语冻结（调用点照译不动），本单只登记不修，
// follow-up 随本单收口立项（deviations 裁决或 #274 式适配）。
//
// 动态字段 __mask__（onPlaneLoaded :321 写模态遮罩、onPlaneWindowClicked
// :776 读后 :780 摘）原类是 dynamic class、无对应 FVar，不镜像：js/html5 落
// 实例影子字段读写成立（CI 门所在目标）；cpp 侧 Reflect.setField 对无声明
// 字段抛 Invalid field 是消费点翻译形态的既有缺口，消费点照译不动是本单
// 边界，另行跟进（follow-up 已随本单收口立项）。
@:keep
class PlaneWindow extends MovieClip {
	// ABC FVar tfQD:TextField（PlaneWindow.as:11）
	public var tfQD:TextField;
	// ABC FVar btnOK:SimpleButton（:13）
	public var btnOK:SimpleButton;
	// ABC FVar tfHrs:TextField（:15）
	public var tfHrs:TextField;
	// ABC FVar tfSum:TextField（:17）
	public var tfSum:TextField;
	// ABC FVar btnClose:SimpleButton（:19）
	public var btnClose:SimpleButton;
	// ABC FVar tf1:TextField（:21）
	public var tf1:TextField;

	public function new() {
		super();
		SymbolClass.bind(this, "plane_v_0", "PlaneWindow");
	}
}
