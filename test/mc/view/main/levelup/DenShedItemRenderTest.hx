package mc.view.main.levelup;

import mc.view.main.levelup.DenShedItemRender;
import openfl.display.Sprite;
import openfl.text.TextField;
import utest.Assert;

/**
 * mc.view.main.levelup.DenShedItemRender 纯逻辑（issue #90 write-tests，
 * 对 stub 失败）：窝棚升级条目的文案/数变串拼装。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/DenShedItemRender.as
 * —— setData :37-86（denShedTxt htmlText 窝/棚分流：
 * "<font color='#AA6D23'>您可以升到第<font color='#FF6600'>"+level+
 * "</font>级窝</font>" / 尾字「棚」——双层 font 嵌套逐字；
 * numChangeTxt **level>8 拼 (level-8)+"级科研"**（9 级 → "1级科研"——
 * NUM 加养表只到 8 级，>8 走科研线不读表）否则 "可饲养动物+"+addNum；
 * 图文件名 up_w/up_p+level+后缀（level<=8 ".jpg"、>8 ".png"）经 Loader
 * 远程加载——eval 无网且素材位在显示装配面，文件名拼装的观测通道是
 * URL 请求串，但 Loader.load 是显示族行为，本族钉到文本面为止——
 * 图片文件名/后缀分流的正确性归实现-review 逐字比对（:42-53 是单行
 * 三态拼串，review 可机械核））。
 *
 * 驱动说明：ctor 直调 MaterialLib.getMaterial("Update.denShedRender")
 * 无素材库返 null 后 setData 崩——测试经 Type.createEmptyInstance 跳过
 * ctor、注入 _data 与假 _ui（Sprite + 具名 TextField 子件 denShedTxt/
 * numChangeTxt——AS3 `this._ui["denShedTxt"]` 时间轴具名子件通道，
 * shim.As3.childOf 同通道可读写）。setData 是 private，经 @:access 直调。
 * 末段 addChild(this._ui) 是显示族行为，eval 裸 Sprite 可加不炸。
 */
@:access(mc.view.main.levelup.DenShedItemRender)
class DenShedItemRenderTest {
	public function new() {}

	function makeRender(data:Dynamic):DenShedItemRender {
		var r:DenShedItemRender = cast Type.createEmptyInstance(DenShedItemRender);
		Reflect.setField(r, "_data", data);
		var ui = new Sprite();
		var denShedTxt = new TextField();
		denShedTxt.name = "denShedTxt";
		ui.addChild(denShedTxt);
		var numChangeTxt = new TextField();
		numChangeTxt.name = "numChangeTxt";
		ui.addChild(numChangeTxt);
		var holder = new Sprite();
		holder.name = "holder";
		ui.addChild(holder);
		Reflect.setField(r, "_ui", ui);
		return r;
	}

	function txt(r:DenShedItemRender, name:String):TextField {
		var ui:Sprite = cast Reflect.field(r, "_ui");
		return cast shim.As3.childOf(ui, name);
	}

	// denShedTxt 窝形态（:57-59——isDen true、level 3 → 「级窝」尾字，
	// 双层 font 嵌套逐字）
	public function test_den_txt_verbatim() {
		var r = makeRender({isDen: true, level: 3, addNum: 2});
		r.setData();
		Assert.equals("<font color='#AA6D23'>您可以升到第<font color='#FF6600'>3</font>级窝</font>", txt(r, "denShedTxt").htmlText);
	}

	// denShedTxt 棚形态（:70-72——isDen false → 「级棚」尾字）
	public function test_shed_txt_verbatim() {
		var r = makeRender({isDen: false, level: 2, addNum: 3});
		r.setData();
		Assert.equals("<font color='#AA6D23'>您可以升到第<font color='#FF6600'>2</font>级棚</font>", txt(r, "denShedTxt").htmlText);
	}

	// numChangeTxt 加养串（:60-66——level<=8 拼 "可饲养动物+"+addNum：
	// level 3、addNum 2 → "可饲养动物+2"）
	public function test_num_change_add_num_under_eight() {
		var r = makeRender({isDen: true, level: 3, addNum: 2});
		r.setData();
		Assert.equals("可饲养动物+2", txt(r, "numChangeTxt").text);
	}

	// numChangeTxt 科研串（:61-63——level>8 拼 (level-8)+"级科研"：
	// level 9 → "1级科研"——减 8 错位是核心钉点，NUM 表只到 8 级）
	public function test_num_change_research_over_eight() {
		var r = makeRender({isDen: true, level: 9, addNum: 1});
		r.setData();
		Assert.equals("1级科研", txt(r, "numChangeTxt").text);
	}

	// 科研串高位（level 13 → "5级科研"——13-8=5，窝表封顶级）
	public function test_num_change_research_high() {
		var r = makeRender({isDen: true, level: 13, addNum: 1});
		r.setData();
		Assert.equals("5级科研", txt(r, "numChangeTxt").text);
	}

	// 边界 8 级走加养不走科研（:60 `>` 判式——8 本级不进科研支：
	// "可饲养动物+"+addNum）
	public function test_num_change_eight_is_add_num() {
		var r = makeRender({isDen: true, level: 8, addNum: 1});
		r.setData();
		Assert.equals("可饲养动物+1", txt(r, "numChangeTxt").text);
	}

	// 棚侧 numChangeTxt 同公式（:73-79——窝/棚两支的 numChange 拼装
	// 逐字同构，棚样本钉同式覆盖）
	public function test_shed_num_change_same_formula() {
		var r = makeRender({isDen: false, level: 10, addNum: 1});
		r.setData();
		Assert.equals("2级科研", txt(r, "numChangeTxt").text);
	}
}
