package mc.view.main.window.tool;

import com.minutes.ui.control.LipiButton;
import mc.events.WindowEvent;
import mc.model.FarmData;
import mc.model.MData;
import mc.view.main.window.shop.ErrorText;
import mc.view.main.window.tool.WhistleToolWindow;
import openfl.display.MovieClip;
import openfl.text.TextField;
import support.McCommandEnv;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.window.tool.WhistleToolWindow 纯逻辑（issue #92
 * write-tests，对 stub 失败）：欢迎队形设置窗的只数闸文案链（p1/p2≥5、
 * p3∈{6,10,15}、p4∈{9,16}、p5∈{8,12,16}）、生产闸、欢迎语空/18 字闸、
 * selectWhistle==0 尾覆写、confirm 的 setWhistle 发帖链。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/window/tool/WhistleToolWindow.as
 * —— checkAnimalNum :48-155（循环内任一动物 status==FarmData.
 *   ANIMAL_SHENGCHAN(4) → errorText「动物生产中，请等待生产结束。」
 *   :57-60——**生产文案可被后随的只数闸覆写**（循环先行、闸在后）；
 *   计数只数真值项 :61-65；p1/p2 计数<5 → 「对不起，该队形需要5只及
 *   以上动物（已饲养N只）」:68-79；p3 ∉{6,10,15} → 「仅适合6/10/15」
 *   :81-87；p4 ∉{9,16} → 「仅适合9/16」:89-95；p5 ∉{8,12,16} →
 *   「仅适合8/12/16」:97-103；errorText.text 非空 → visible 真 +
 *   居中 x + 双键 enable=false :105-110，否则欢迎语 trim 空 →
 *   「请输入欢迎语！」同禁链 :111-117，否则 length>18 → 「对不起，
 *   欢迎语最多定义18字」同禁链 :118-125，否则双键 enable=true
 *   :126-131；尾段 selectWhistle==0 恒覆写「没选中任何队形」+
 *   confirm 真 view 假 + infoTxt 转 DYNAMIC 灰字（11184810）
 *   :132-146，否则回 INPUT 黑字（0）:147-154）；
 * —— confirmButtonClick :184-199（先复检 checkAnimalNum，enable 真
 *   才 Command.toolCommand.setWhistle({pid:selectWhistle, pinfo:
 *   infoTxt.text})——setWhistle 原样转发 cgi_set_parade，
 *   ToolCommand.as:107-110/spec protocol cgi_set_parade：pinfo/pid
 *   两参——再派 WindowEvent.CLOSE 关己）。
 *
 * 驱动说明：ctor 素材装配（stub 期掷）——Type.createEmptyInstance
 * 跳过 ctor + `_width` 直存位注入（窗族 width 不是显示测量——
 * LipiUIComponent/UIComponent 的 get_width 覆写直返 `_width` 私有
 * 背存（UIComponent.hx:47-49），ctor 未跑读出 null、checkAnimalNum
 * 的居中算式 `this.width - errorText.width` null 算术抛 Invalid
 * operation；按原版 ctor width=482 注入——x 落位不进断言面）。
 * whistleMc 真身 MovieClip 挂具名子件 infoTxt/numTxt（时间轴具名子
 * 件通道——eval 的 Reflect.setField 在类实例上不留可读动态字段，
 * ProbeDyn 实证动态读回 null，具名子件 getChildByName 兜底唯一可靠，
 * shim.As3.childOf 落法）。动物只数经 mainData.animalData setter 布
 * 置（items 带 serial/buyTime 进 40 槽表，host/currentUser 同 uId 先
 * 置——setter 的 me 支写 host.animal1/2，GetCropID.getHouse 未知
 * cId 走空 xml 兜底不炸，ProductInfoTest 先例）；teardown 经 Reflect
 * 直存位还原 _animalData（setter 还原 null 会炸 param1.length——
 * bare eval 实测初值即 null）。
 * viewButtonClick 不进测试：内嵌 `stage.stageWidth - 360`（:166）
 * 在 headless eval 恒空引用——显示面缺位，且开窗载荷是
 * CancelViewWindow 真构造（素材装配链），纯逻辑面无钉点。
 */
@:access(mc.view.main.window.tool.WhistleToolWindow)
class WhistleToolWindowTest {
	static var anchorErrorTips:Class<Dynamic> = ErrorTips;

	var env:McCommandEnv;
	var oldAnimalData:Array<Dynamic>;
	var whistleMc:MovieClip;
	var infoTxt:TextField;

	public function new() {}

	function setup() {
		env = new McCommandEnv();
		env.resetStatics();
		MaterialFakes.install();
		env.swapInRecorder();
		env.captureViewControl([]);
		var md = MData.getInstance().mainData;
		oldAnimalData = md.animalData;
		md.host = {uId: "100", userName: "主人"};
		md.currentUser = {uId: "100", uin: 1};
	}

	function teardown() {
		var md = MData.getInstance().mainData;
		Reflect.setField(md, "_animalData", oldAnimalData);
		md.host = null;
		md.currentUser = null;
		MaterialFakes.reset();
		env.releaseViewControl();
		env.restoreRecorder();
	}

	// 装窗：控件真身注入 + whistleMc 具名子件 + _width 直存位注入
	// （窗族 width 不是显示测量——LipiUIComponent/UIComponent 的
	// get_width 覆写直返 _width 私有背存（UIComponent.hx:47-49），
	// ctor 未跑 _width 读出 null、checkAnimalNum 的居中算式
	// `this.width - errorText.width` null 算术抛 Invalid operation；
	// 照原版 ctor width=482 注入（WhistleToolWindow.as:44）——x 落位
	// 不进断言面）。animalCount/statuses 按用例布置——status 缺省 5 正常
	function makeWindow(p:Float, animalCount:Int, statuses:Array<Int> = null, text:String = "欢迎"):WhistleToolWindow {
		var md = MData.getInstance().mainData;
		var animals:Array<Dynamic> = [];
		for (i in 0...animalCount) {
			animals.push({
				serial: i,
				cId: "1001",
				status: statuses != null && i < statuses.length ? statuses[i] : 5,
				buyTime: 1
			});
		}
		md.animalData = animals;
		var win:WhistleToolWindow = cast Type.createEmptyInstance(WhistleToolWindow);
		Reflect.setField(win, "_width", 482.0);
		win.confirmButton = new LipiButton();
		win.viewButton = new LipiButton();
		win.errorText = new ErrorText();
		whistleMc = new MovieClip();
		infoTxt = new TextField();
		infoTxt.name = "infoTxt";
		infoTxt.text = text;
		whistleMc.addChild(infoTxt);
		var numTxt = new TextField();
		numTxt.name = "numTxt";
		whistleMc.addChild(numTxt);
		win.whistleMc = whistleMc;
		win.selectWhistle = p;
		return win;
	}

	// p1 只数闸（:68-73——4 只 <5 → 「已饲养4只」；5 只放行）
	public function test_checkAnimalNum_p1_needs_five() {
		var win = makeWindow(1, 4);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形需要5只及以上动物（已饲养4只）", win.errorText.text);
		Assert.isTrue(win.errorText.visible);
		Assert.isFalse(win.confirmButton.enable);
		Assert.isFalse(win.viewButton.enable);
	}

	// p1 放行（:127-132——5 只 + 非空 18 字内欢迎语 → 错误清空 +
	// visible 假 + 双键 enable）
	public function test_checkAnimalNum_p1_five_passes() {
		var win = makeWindow(1, 5);
		win.checkAnimalNum();
		Assert.equals("", win.errorText.text);
		Assert.isFalse(win.errorText.visible);
		Assert.isTrue(win.confirmButton.enable);
		Assert.isTrue(win.viewButton.enable);
	}

	// p2 同闸（:75-79——p2 计数<5 同文案）
	public function test_checkAnimalNum_p2_needs_five() {
		var win = makeWindow(2, 3);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形需要5只及以上动物（已饲养3只）", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
	}

	// p3 档闸（:81-87——7 ∉{6,10,15} → 「仅适合6/10/15只动物（已饲养
	// 7只）」；15 在档放行）
	public function test_checkAnimalNum_p3_tier_gate() {
		var win = makeWindow(3, 7);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形仅适合6/10/15只动物（已饲养7只）", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		var win2 = makeWindow(3, 15);
		win2.checkAnimalNum();
		Assert.isTrue(win2.confirmButton.enable);
	}

	// p4 档闸（:89-95——8 ∉{9,16} → 「仅适合9/16」；9 在档放行）
	public function test_checkAnimalNum_p4_tier_gate() {
		var win = makeWindow(4, 8);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形仅适合9/16只动物（已饲养8只）", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		var win2 = makeWindow(4, 9);
		win2.checkAnimalNum();
		Assert.isTrue(win2.confirmButton.enable);
	}

	// p5 档闸（:97-103——5 ∉{8,12,16} → 「仅适合8/12/16」；8 在档放行）
	public function test_checkAnimalNum_p5_tier_gate() {
		var win = makeWindow(5, 5);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形仅适合8/12/16只动物（已饲养5只）", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		var win2 = makeWindow(5, 8);
		win2.checkAnimalNum();
		Assert.isTrue(win2.confirmButton.enable);
	}

	// 生产闸（:57-61——任一动物 status==ANIMAL_SHENGCHAN(4) → 「动物生
	// 产中，请等待生产结束。」；计数满足 p1 只数闸故文案不被覆写）
	public function test_checkAnimalNum_shengchan_gate() {
		var win = makeWindow(1, 5, [FarmData.ANIMAL_SHENGCHAN, 5, 5, 5, 5]);
		win.checkAnimalNum();
		Assert.equals("动物生产中，请等待生产结束。", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		Assert.isFalse(win.viewButton.enable);
	}

	// 生产文案被只数闸覆写（循环先行闸在后——4 只含生产：p1 闸文案是
	// 终态）
	public function test_checkAnimalNum_count_gate_overwrites_shengchan() {
		var win = makeWindow(1, 4, [FarmData.ANIMAL_SHENGCHAN, 5, 5, 5]);
		win.checkAnimalNum();
		Assert.equals("对不起，该队形需要5只及以上动物（已饲养4只）", win.errorText.text);
	}

	// 欢迎语空闸（:112-118——只数足但 trim 空 → 「请输入欢迎语！」）
	public function test_checkAnimalNum_empty_info_gate() {
		var win = makeWindow(1, 5, null, "  ");
		win.checkAnimalNum();
		Assert.equals("请输入欢迎语！", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
	}

	// 18 字闸（:119-126——length>18 → 「对不起，欢迎语最多定义18字」；
	// 恰 18 字放行）
	public function test_checkAnimalNum_length_gate() {
		var win = makeWindow(1, 5, null, "一二三四五六七八九十一二三四五六七八九"); // 19 字
		win.checkAnimalNum();
		Assert.equals("对不起，欢迎语最多定义18字", win.errorText.text);
		Assert.isFalse(win.confirmButton.enable);
		var win2 = makeWindow(1, 5, null, "一二三四五六七八九十一二三四五六七八"); // 18 字
		win2.checkAnimalNum();
		Assert.isTrue(win2.confirmButton.enable);
	}

	// selectWhistle==0 尾覆写（:134-146——恒「没选中任何队形」+
	// confirm 真 view 假 + infoTxt 转 DYNAMIC/不可选；哪怕只数闸文案
	// 在前段成立也被覆写——尾段无条件）
	public function test_checkAnimalNum_zero_selection_overrides() {
		var win = makeWindow(0, 2);
		win.checkAnimalNum();
		Assert.equals("没选中任何队形", win.errorText.text);
		Assert.isTrue(win.errorText.visible);
		Assert.isTrue(win.confirmButton.enable);
		Assert.isFalse(win.viewButton.enable);
		Assert.equals(openfl.text.TextFieldType.DYNAMIC, infoTxt.type);
		Assert.isFalse(infoTxt.selectable);
	}

	// 非零选形回 INPUT（:147-153——selectable 真 + INPUT）
	public function test_checkAnimalNum_nonzero_selection_input() {
		var win = makeWindow(1, 5);
		win.checkAnimalNum();
		Assert.equals(openfl.text.TextFieldType.INPUT, infoTxt.type);
		Assert.isTrue(infoTxt.selectable);
	}

	// confirmButtonClick 发帖链（:184-199——enable 真：setWhistle
	// {pid,pinfo} → cgi_set_parade 原样转发（ToolCommand.as:107-110）
	// + 关己 WindowEvent.CLOSE）
	public function test_confirmButtonClick_posts_setwhistle() {
		var win = makeWindow(1, 5, null, "欢迎来我的牧场");
		win.checkAnimalNum();
		win.confirmButtonClick(null);
		Assert.equals("cgi_set_parade", env.rec.postedUrl);
		Assert.equals(1, Reflect.field(env.rec.postedValue, "pid"));
		Assert.equals("欢迎来我的牧场", Reflect.field(env.rec.postedValue, "pinfo"));
		var closes = 0;
		for (e in env.windowEvents) {
			if (e.kind == WindowEvent.CLOSE && e.win == win) closes++;
		}
		Assert.equals(1, closes);
	}

	// confirmButtonClick enable 假静默（:187 闸——复检后确认键禁用则
	// 不发帖不关窗）
	public function test_confirmButtonClick_disabled_silent() {
		var win = makeWindow(1, 2); // 只数不足 → 复检禁用
		win.confirmButtonClick(null);
		Assert.isNull(env.rec.postedUrl);
		Assert.equals(0, env.windowEvents.length);
	}
}
