package mc.view.main.levelup;

import common.MaterialLib;
import mc.view.main.levelup.DenShedItemRender;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.AttachCapture;
import support.MaterialFakes;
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
 *
 * ---- issue #300 追加面：缺符号壳 + ctor 接线守卫（真 ctor 驱动）----
 *
 * 被测是谁：Update.denShedRender 符号壳（levelUpUI_v_1 导出表，
 * symbols.csv:59）与 DenShedItemRender ctor 的 afterAttach 接线守卫。
 * 根因链（issue #300）：src/ 无壳类 → MaterialLib.getMaterial →
 * Type.resolveClass 恒 null → _ui null → ctor 直调 setData() 后
 * As3.childOf(null,"denShedTxt") 裸取子件硬崩。修复 = 补壳类 + 把 ctor
 * 里的 setData() 接线重放到 attach 完成后执行（SymbolClass.afterAttach，
 * 修法先例 src/mc/view/main/levelup/LevelUpWindow.hx:344 createPanel；
 * 原版语义 = 素材就绪后同步执行，DenShedItemRender.as:18-24——壳态期
 * 时间轴未挂、子件恒缺，childOf 撞 #274 族 NPE）。约束（issue #300）：
 * Loader 副作用（:90-99 远程图加载）与 addChild 禁止双重执行——登记
 * 恰好一次即生产重放恰好一次的观测面；永久空壳路径逐件判空跳过+留痕
 * 不抛。
 *
 * eval 驱动形状（support/AttachCapture.hx 类头，#274 同款）：eval 无库，
 * bind 只留痕——`getMaterial` 出的空壳**就是**生产 pending 壳的 eval
 * 等价物（无时间轴、无子件）；afterAttach 的 AttachCapture 换装逐字
 * 保持 eval 原语「立即执行」并外加记录——壳态期不崩（接线体判空跳过）
 * 即守卫在位；测试读「有没有登记、登记几次」，注入具名子件后手动重放
 * 捕获的 fn 即「attach 后接线生效」仿真（生产冲刷序 SymbolClass.hx
 * :510-512）。重放体内再登记会在生产 attach 后双重执行——登记数钉死。
 * 修复前红因逐测试注释（缺壳期 getMaterial 对 stub ctor 的 not implemented
 * 抛错或 null 链硬崩均红）。
 */
@:access(mc.view.main.levelup.DenShedItemRender)
class DenShedItemRenderTest {
	// Update.denShedRender 壳类的 eval 编译表锚（issue #300）：root 包符号
	// 类零静态引用不进编译表，Type.resolveClass 恒 null（MaterialFakes.hx
	// 类头同款机制）——锚进来后 MaterialLib 假域才能按 @:native 名解析。
	// 生产目标的对应物是 SymbolClass.dceAnchor（#if !eval，不在单测面）。
	static var denShedSymbols:Array<Class<Dynamic>> = [UpdateDenShedRender];

	public function new() {}

	function setup() {
		// 触锚双保险（module.levelup.LevelUpWindowTest 同款）+ MaterialLib
		// 假域注入：searchClass 逐 ApplicationDomain 查 hasDefinition →
		// Type.resolveClass（MaterialFakes 类头）
		if (denShedSymbols.length != 1) {
			throw "anchor drift";
		}
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
	}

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

	// ---- issue #300：Update.denShedRender 符号壳 + ctor 接线守卫（真 ctor）----

	// 真 ctor 构造并跟踪 afterAttach 登记：mark 在构造前取——since(mark)
	// 即本只 render 的全部登记；ctor 抛错不丢（err 转断言——缺壳期对
	// throwing stub 红在 err 面，缺壳 null 链红在同一处）
	function newTracked(data:Dynamic):{r:DenShedItemRender, mark:Int, err:Dynamic} {
		var mark = AttachCapture.mark();
		var r:DenShedItemRender = null;
		var err:Dynamic = null;
		try {
			r = new DenShedItemRender(data);
		} catch (e:Dynamic) {
			err = e;
		}
		return {r: r, mark: mark, err: err};
	}

	function shellEntriesOf(r:DenShedItemRender, mark:Int):Array<{target:MovieClip, fn:MovieClip->Void}> {
		var shell:MovieClip = cast r._ui;
		return [for (e in AttachCapture.since(mark)) if (e.target == shell) e];
	}

	// 符号壳解析（issue #300 根因面）：Update.denShedRender 是 levelUpUI_v_1
	// 导出表符号（legacy/decompiled/levelUpUI_v_1/symbolclass/symbols.csv:59），
	// 缺壳类时 getMaterial → Type.resolveClass 恒 null——ctor _ui 缺位即
	// null 链硬崩。// issue #300（@:native 壳与注册键是移植侧符号垫片，
	// src/UpdateBigPanel.hx 同款形状——原版没有的东西）
	function test_den_shed_render_symbol_resolves() {
		var inst:Dynamic = null;
		try {
			inst = MaterialLib.getInstance().getMaterial("Update.denShedRender");
		} catch (e:Dynamic) {
			inst = null;
		}
		Assert.notNull(inst, "Update.denShedRender 壳类按名解析出实例（缺壳即 getMaterial 恒 null——ctor null 链的根因）");
		Assert.isTrue(Std.isOfType(inst, UpdateDenShedRender), "注册键挂 Update.denShedRender（@:native 壳——DenShedItemRender.as:22 的反射串一字不动）");
		Assert.isTrue(Std.isOfType(inst, MovieClip), "MovieClip 形（SymbolClass.bind 的目标形状）");
	}

	// 素材壳 pending 态（eval 无库：bind 只留痕、时间轴永不挂）ctor 不崩
	// + 壳非空（issue #300 完成标准 2 前半）。修复前红：缺壳期 _ui null
	// 直调 setData → As3.childOf(null) 裸取 null 上写（DenShedItemRender.as
	// :18-24 ctor 直调 + :63 写位——原版素材就绪后同步执行的语义被壳态
	// 短路）；壳落地后不进 afterAttach 的裸接线同点崩（AttachCapture 的
	// eval 立即执行恰好复现这条路径）
	function test_ctor_pending_shell_no_crash() {
		var built = newTracked({isDen: true, level: 3, addNum: 2});
		Assert.isNull(built.err, "素材壳 pending 态 ctor 不崩（修复前：缺壳 _ui=null 直调 setData → childOf(null) Null Access；或壳态期裸接线同点崩——issue #300 硬崩形态）");
		// 缺壳红因已记即收口（farm #274 construct 的 `if (built == null)
		// continue` 同款）：stub ctor 抛 "not implemented" 时 r 恒 null，
		// 续跑只会把断言红换成 Null Access 噪声、盖掉红因消息
		if (built.r == null) {
			return;
		}
		Assert.notNull(built.r._ui, "素材壳非空（Update.denShedRender 壳类解析——缺壳即本单根因）");
		Assert.isTrue(Std.isOfType(built.r._ui, Sprite), "壳是 Sprite（ctor 的 as Sprite 通道——DenShedItemRender.as:22）");
		Assert.equals(0, cast(built.r._ui, MovieClip).numChildren, "壳态期子件未挂（attach 前时间轴不在——afterAttach 守卫的存在前提）");
	}

	// ctor 接线经 SymbolClass.afterAttach 登记、恰好一次（issue #300 完成标准
	// 2 的「重放恰好一次」登记面）：目标=素材壳（守卫先例 LevelUpWindow.hx:344
	// ——壳的时间轴 attach 才是接线生效点，target 必须是壳）。未登记=生产
	// attach 后接线永不执行（素材壳路径缺守卫）；双登记=生产 attach 后
	// Loader 远程图副作用与 addChild 各跑两遍（issue #300 约束禁止双重执行）
	function test_ctor_registers_wiring_once_via_afterAttach() {
		var built = newTracked({isDen: true, level: 3, addNum: 2});
		Assert.isNull(built.err, "ctor 先行不崩（前测同款红因）");
		if (built.r == null) {
			return; // 缺壳红因已记即收口（前测同款）
		}
		Assert.equals(1, shellEntriesOf(built.r, built.mark).length,
			"接线经 afterAttach 登记，目标=素材壳，恰好一次（零登记=壳态路径接线永不生效；双登记=生产重放双重执行）");
	}

	// attach 后接线正确（issue #300 完成标准 2 中段）：注入时间轴具名子件
	//（attach 完成的 eval 等价形态——denShedTxt/numChangeTxt/holder 具名，
	// As3.childOf 的 getChildByName 通道命中）后重放捕获的 fn，文本写位
	// 逐字落位。期望值出处同既有用例：DenShedItemRender.as:63（窝 htmlText
	// 双层 font 嵌套）、:70（"可饲养动物+"+addNum）
	function test_attach_replay_wires_texts() {
		var built = newTracked({isDen: true, level: 3, addNum: 2});
		Assert.isNull(built.err, "ctor 先行不崩（前测同款红因）");
		if (built.r == null) {
			return; // 缺壳红因已记即收口（前测同款）
		}
		var shell:MovieClip = cast built.r._ui;
		var denShedTxt = new TextField();
		denShedTxt.name = "denShedTxt";
		shell.addChild(denShedTxt);
		var numChangeTxt = new TextField();
		numChangeTxt.name = "numChangeTxt";
		shell.addChild(numChangeTxt);
		var holder = new Sprite();
		holder.name = "holder";
		shell.addChild(holder);
		var entries = shellEntriesOf(built.r, built.mark);
		Assert.equals(1, entries.length, "登记先行（前测同款）");
		for (e in entries) {
			e.fn(shell); // 生产 attach 冲刷序 fn(cast entry.target) 的 eval 仿真
		}
		Assert.equals("<font color='#AA6D23'>您可以升到第<font color='#FF6600'>3</font>级窝</font>", denShedTxt.htmlText,
			"attach 重放后 denShedTxt htmlText（DenShedItemRender.as:63 逐字）");
		Assert.equals("可饲养动物+2", numChangeTxt.text,
			"attach 重放后 numChangeTxt（:70 level<=8 走加养表）");
	}

	// 重放一轮不新增登记（issue #300「重放恰好一次」的重放面）：重放体内
	// 再走 afterAttach 登记的实现在生产 attach 后会二次重放（Loader 副作用
	// 与 addChild 双跑）——AttachCapture 换装逐字保持立即执行语义，重放
	// 后捕获槽零新条目即守卫不自嵌套
	function test_replay_does_not_re_register() {
		var built = newTracked({isDen: true, level: 3, addNum: 2});
		Assert.isNull(built.err, "ctor 先行不崩（前测同款红因）");
		if (built.r == null) {
			return; // 缺壳红因已记即收口（前测同款）
		}
		var entries = shellEntriesOf(built.r, built.mark);
		Assert.equals(1, entries.length, "登记先行（前测同款）");
		var afterFirstReplay = AttachCapture.mark();
		for (e in entries) {
			e.fn(cast built.r._ui); // 空壳上重放——守卫判空跳过，无接线面
		}
		Assert.equals(0, AttachCapture.since(afterFirstReplay).length,
			"重放一轮零新登记（重放体内再登记=生产 attach 后双重执行——issue #300 禁止双重执行的守卫面）");
	}
}
