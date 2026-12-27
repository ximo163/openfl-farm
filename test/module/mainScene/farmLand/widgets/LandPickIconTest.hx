package module.mainScene.farmLand.widgets;

import common.misc.Utils;
import openfl.display.Sprite;
import utest.Assert;

/**
 * module.mainScene.farmLand.widgets.LandPickIcon 懒建失败 null 防护
 * （// issue #410 两处 + // issue #427 moveTo 第三处，write-tests 阶段，
 * 修复前红）。
 *
 * 现状与需求（// issue #410 正文：#400 判定、PR #399 follow-up；
 * // issue #427 正文：#424 判定、PR #423 follow-up）：LandPickIcon
 * 懒建失败链上有三处无判空的 null 崩点（#410 收前两处、#427 收第三处；
 * hxcpp 真机面——#274 升级窗同族 getMaterial-null 崩的真机先例）：
 *  - creatCanPickIcon（// src/.../LandPickIcon.hx:52-76，#410 落地后
 *    判空早退在 :65-68；注释锚 LandPickIcon.as:44-57）：`_canPickIcon =
 *    asMovieClip(Utils.getMaterial("canPickIcon"))`——getMaterial 返回
 *    null（资产加载失败）或 cast 失败时 _canPickIcon 为 null，随后
 *    `mouseChildren = false` 裸写直接 null 访问崩（#410 修复前 :50、
 *    现 :70——issue 行号写 :48，同一处、形状无歧义；原版 AS3 同语句在
 *    LandPickIcon.as:50-51）；
 *  - play()（// src/.../LandPickIcon.hx:41-49，#410 落地后末两行并入
 *    首段 if、扩面在 :42-48；注释锚 LandPickIcon.as:31-42）：首段 if
 *    原只护内层 addChild 回挂，末两行 `this._canPickIcon.play()` /
 *    `.visible = true` 裸跑——_canPickIcon 从未建或懒建失败时 null 崩
 *    （#410 修复前 :40-41、现 :46-47；原版 AS3 同语句在
 *    LandPickIcon.as:40-41）；
 *  - moveTo()（注释锚 LandPickIcon.as:59-75——#427 修复要在该函数内
 *    插防护与 PORT-NOTE、函数以下行位必再移，故本条不锚当下 Hx 行号，
 *    只锚不变的 AS3 行）：懒建重试门（LandPickIcon.as:66-69）之后
 *    `this._canPickIcon.alpha = 1` 裸写——懒建失败/从未建时 null 崩
 *    （#427 修复前 :87；原版 AS3 同语句在 LandPickIcon.as:70）。入场
 *    真实链 moveTo 先于 play（// src/module/mainScene/farmLand/
 *    FarmLandsView.hx:464-465），真机资产加载失败时先崩在这、先于
 *    :473 的 count=1 放置行——#410 两处防护后崩溃只移位不消失。
 * 原版 AS3 同形（// legacy/decompiled/main3_v_221/scripts/module/
 * mainScene/farmLand/widgets/LandPickIcon.as:31-75——原版在 Flash Player
 * 里资产恒加载成功、此路径不触发；android 上资产加载可失败）。行为
 * 期望的出处是 // issue #410 与 // issue #427（登记型有意偏差：原版
 * 同形、我们加防护，「防护只在原本会崩的路径上生效，功能路径零行为差」）：
 *  - creatCanPickIcon 懒建失败早退（判空 return，不设 _canPickIcon
 *    为半态）；
 *  - play() 末两行判空防护（首段 if 合并扩面即可）；
 *  - moveTo 懒建失败/未建判空防护（照 #410 同形处方：早退或并入判空，
 *    功能路径零变化；重试门保「资产迟到后仍可重试懒建」语义——
 *    LandPickIcon.as:66-69）。
 *
 * eval 驱动面（write-tests 探针实证，2026-12-26/27 容器内）：
 *  - getMaterial("canPickIcon") 的解析键是 @:native("canPickIcon")
 *    （// src/CanPickIcon.hx:18），eval 按引用收模块——CanPickIcon 不被
 *    任何测试代码引用时 resolveClass 回 null → getMaterial 回 null
 *    （探针：无引用 null / 加静态锚 [CanPickIcon] 后回真实例）。所以
 *    issue 说的「getMaterial stub 返回 null 的场景」在 eval 上就是
 *    本文件的「不锚 CanPickIcon」无库态，天然成立、零 stub；
 *  - 修复前实证：无锚态下 creatCanPickIcon 抛 "Null Access"（#410
 *    修复前 :50 mouseChildren 写）、fresh 实例 play() 抛 "Null Access"
 *    （#410 修复前 :40）、fresh 实例 moveTo(地块) 抛 "Null Access"
 *    （#427 修复前 :87 alpha 写；// issue #427 的 sim-fix 探针同形
 *    field access on null）——正是 issue 描述的崩点，eval 与 cpp 同形
 *    （RedUpWindowInitTest 的 Null Access 判据面先例）。
 *
 * 两条边界（为什么本文件只测失败路径）：
 *  - **锚互斥**：成功懒建（正常链不回归）要在 eval 驱动就得锚
 *    CanPickIcon，而锚定是整个编译单元的——getMaterial 从 null 变真
 *    实例，本文件失败路径断言全部空转化（creatCanPickIcon 不再失败，
 *    防护测不到）。成功懒建+play+moveTo 位移的功能路径
 *    （mouseChildren=false、起点定位、回挂置显、alpha 置显起补间）归
 *    CI web-build/web-smoke 与画面门兜底
 *    （issue 验收「正常懒建+play 链不回归」＝既有测试全绿＋门禁面），
 *    本文件不测也不锚——canary 用例钉住这条前提（见下）。
 *  - **moveTo 由 #427 收口进驱动面**：入场真实链是 moveTo→play
 *    （// src/module/mainScene/farmLand/FarmLandsView.hx:464-465），moveTo
 *    在懒建失败链上还有第三处裸用（#427 修复前 :87
 *    `_canPickIcon.alpha = 1`），#410 两处修复后仍崩——崩溃只移位不
 *    消失（真机资产加载失败时入场先崩在 moveTo、#410 的两处防护根本
 *    轮不到，崩点先于 :473 的 count=1 放置行）。#410 当时按其验收面
 *    把它登记为 followup、不在该单测；#427 起下面的 moveTo 组用例就是
 *    它的验收判据（修复前红）。
 *
 * 驱动说明：LandPickIcon 构造要求非 null DisplayObjectContainer
 * （原版 LandPickIcon.as:19-29 抛 ArgumentError 同形），用 eval 可构造
 * 的空 Sprite 做挂载父——失败路径全程不触 addChild/时间轴（早退在
 * 装配之前），不碰渲染；moveTo 组另需非 null 地块参数（moveTo 开头的
 * 参数判空 LandPickIcon.as:61-64 是原版自带早退门，null 参数走不到
 * 崩点）——LandItemRender 构造只是 Sprite 缩放赋值 + LandTile/
 * Byproduct/Wasteland 三个纯字段控件（ctor 不取资产不碰渲染，探针
 * 实证 eval 直构可用）；`_canPickIcon` 私有经 @:access 直读
 * （AnimalManagerTest 先例）。
 */
@:access(module.mainScene.farmLand.widgets.LandPickIcon)
class LandPickIconTest {
	public function new() {}

	// —— 夹具前提 canary ——

	// 本文件全部失败路径断言依赖「eval 无库 → getMaterial("canPickIcon")
	// 回 null」（类头注「eval 驱动面」）。该前提只在 CanPickIcon 未被任何
	// 测试代码引用时成立（eval 按引用收模块）；套件里现有引用方为零
	// （SymbolShimCoverageTest 仅注释提及）。若未来哪个测试锚定/引用了
	// CanPickIcon，getMaterial 开始回真实例，下面的失败路径就从「钉住
	// 防护」退化成「空转通过」——这条 canary 先红并指认原因，不许静默。
	public function test_fixture_premise_canPickIcon_material_unresolved_on_eval() {
		Assert.isNull(Utils.getMaterial("canPickIcon"),
			"夹具前提破了：eval 上 getMaterial(\"canPickIcon\") 应回 null（无库态）。"
			+ "有测试代码把 CanPickIcon 锚进本编译单元了——本文件失败路径断言会因此空转，"
			+ "见 LandPickIconTest 类头注「锚互斥」，先拆锚再动这里");
	}

	// —— 修复前红：两处 null 崩点 ——

	// 崩点 1（// issue #410：creatCanPickIcon 懒建失败早退）：getMaterial 回
	// null（夹具前提 canary 钉住的无库态）时 asMovieClip 回 null、:50 mouseChildren
	// 裸写即崩——修复前红（探针实证 "Null Access"）。修复后：早退不抛，且
	// _canPickIcon 不留半态（issue 原文「判空 return，不设 _canPickIcon 为半态」——
	// 留 null 而不是半初始化对象，后续 moveTo 的 `if (…== null)` 重试门
	// （:64-66）语义才不被污染）。连建两次：第二次进同一失败路，证明早退
	// 后状态可重入重试（入场链每次 showPickIcon 都会重试懒建，
	// // FarmLandsView.hx:464）。
	public function test_creatCanPickIcon_null_material_early_exit_leaves_no_half_state() {
		var icon = new LandPickIcon(new Sprite(), 100, 60);
		Assert.isNull(icon._canPickIcon, "构造即置 null（原版 :17-27 同形），起点确认");
		for (attempt in 1...3) {
			var err:Dynamic = null;
			try {
				icon.creatCanPickIcon();
			} catch (e:Dynamic) {
				err = e;
			}
			Assert.isNull(err,
				"creatCanPickIcon 懒建失败必须早退不抛（// issue #410：第 " + attempt
				+ " 次，getMaterial null 后 :50 mouseChildren 裸写是原版同形 null 崩点），实际="
				+ Std.string(err));
			Assert.isNull(icon._canPickIcon,
				"懒建失败早退不得把 _canPickIcon 留成半态（// issue #410「判空 return，不设"
				+ " _canPickIcon 为半态」——第 " + attempt + " 次后仍应为 null）");
		}
	}

	// 崩点 2（// issue #410：play() 末两行判空防护）——“从未建”形态：fresh
	// 实例直接 play()（入场链里懒建失败后 play() 的可达形态之一；issue 原文
	// 「_canPickIcon 从未建或懒建失败时 null 崩」）。修复前红：:40-41
	// play()/visible 裸用抛 "Null Access"（探针实证）。修复后：首段 if 合并
	// 扩面即不抛、也不得做任何留痕（无半态可操作）。
	public function test_play_null_safe_when_icon_never_built() {
		var icon = new LandPickIcon(new Sprite(), 100, 60);
		var err:Dynamic = null;
		try {
			icon.play();
		} catch (e:Dynamic) {
			err = e;
		}
		Assert.isNull(err,
			"play() 在 _canPickIcon 从未建时不得抛（// issue #410：:40-41 裸用是原版同形"
			+ " null 崩点），实际=" + Std.string(err));
		Assert.isNull(icon._canPickIcon, "null 安全的 play() 不产生任何半态");
	}

	// 崩点 2 的“懒建失败”形态 + 生命周期合流：creatCanPickIcon 失败（早退）
	// 后接 play()——两处防护在同一实例上组合生效；remove/stop 原版本就判空
	// （// LandPickIcon.as:79/:91 两处 `if (…!= null)` 门是原版自带的，
	// src/.../LandPickIcon.hx:76/:86 同形），失败态下同样不得抛——整条失败
	// 链零半态污染时它们是纯 no-op。修复前红在 creatCanPickIcon 的
	// mouseChildren 崩点（首个调用即抛，探针实证）。
	public function test_failed_lazy_build_lifecycle_play_remove_stop_null_safe() {
		var icon = new LandPickIcon(new Sprite(), 100, 60);
		var steps:Array<{name:String, call:LandPickIcon->Void}> = [
			{name: "creatCanPickIcon（懒建失败早退）", call: function(i:LandPickIcon) i.creatCanPickIcon()},
			{name: "play（懒建失败后起播）", call: function(i:LandPickIcon) i.play()},
			{name: "remove（原版自带判空）", call: function(i:LandPickIcon) i.remove()},
			{name: "stop（原版自带判空）", call: function(i:LandPickIcon) i.stop()},
			{name: "play（生命周期末段再起播）", call: function(i:LandPickIcon) i.play()}
		];
		for (step in steps) {
			var err:Dynamic = null;
			try {
				step.call(icon);
			} catch (e:Dynamic) {
				err = e;
			}
			Assert.isNull(err,
				"懒建失败链上「" + step.name + "」不得抛（// issue #410 两处新防护 + 原版自带的"
				+ " remove/stop 判空在同一失败态下组合），实际=" + Std.string(err));
			Assert.isNull(icon._canPickIcon,
				"懒建失败链任一步后 _canPickIcon 都不得变为半态（“" + step.name + "”后）");
		}
	}

	// —— 修复前红（// issue #427）：第三处 null 崩点 moveTo ——

	// 崩点 3「从未建」形态：fresh 实例直接 moveTo(地块)。moveTo 的懒建
	// 重试门（// LandPickIcon.as:66-69）先试建一次，无库态下
	// creatCanPickIcon 早退、_canPickIcon 仍 null，随后 `alpha = 1` 裸写
	// （#427 修复前 :87，原版 AS3 同语句 LandPickIcon.as:70）即崩——
	// 修复前红（探针实证 "Null Access"）。修复后：判空早退不抛，且
	// _canPickIcon 不留半态（// issue #427 照 #410 同形处方：懒建失败/
	// 未建时早退或并入判空，功能路径零变化、只在原版会崩的路径生效）。
	public function test_moveTo_null_safe_when_icon_never_built() {
		var icon = new LandPickIcon(new Sprite(), 100, 60);
		var err:Dynamic = null;
		try {
			icon.moveTo(new LandItemRender());
		} catch (e:Dynamic) {
			err = e;
		}
		Assert.isNull(err,
			"moveTo 在 _canPickIcon 从未建时不得抛（// issue #427：懒建重试失败后"
			+ " alpha=1 裸写是原版同形 null 崩点、入场链 moveTo 先于 play"
			+ "（// FarmLandsView.hx:464-465），#410 两处防护轮不到），实际="
			+ Std.string(err));
		Assert.isNull(icon._canPickIcon,
			"null 安全的 moveTo 不产生任何半态（重试门失败后仍应为 null）");
	}

	// 崩点 3「懒建失败」+ 入场链形态：creatCanPickIcon 失败（早退）后按
	// 入场真实链序 moveTo→play（// FarmLandsView.hx:464-465——真机资产
	// 加载失败时崩点在 moveTo 内、先于 :473 的 count=1 放置行，#410 的
	// play 防护根本轮不到），再 moveTo 一次证明判空可重入（重试门语义：
	// 资产迟到后每次入场扫描仍会重试懒建）。修复前红在首个 moveTo 的
	// alpha 裸写（探针实证 "Null Access"）。
	public function test_entry_chain_moveTo_then_play_null_safe_after_failed_lazy_build() {
		var icon = new LandPickIcon(new Sprite(), 100, 60);
		var land = new LandItemRender();
		var steps:Array<{name:String, call:LandPickIcon->Void}> = [
			{name: "creatCanPickIcon（懒建失败早退）", call: function(i:LandPickIcon) i.creatCanPickIcon()},
			{name: "moveTo（入场链首步、第三崩点）", call: function(i:LandPickIcon) i.moveTo(land)},
			{name: "play（入场链次步）", call: function(i:LandPickIcon) i.play()},
			{name: "moveTo（重试门可重入）", call: function(i:LandPickIcon) i.moveTo(land)}
		];
		for (step in steps) {
			var err:Dynamic = null;
			try {
				step.call(icon);
			} catch (e:Dynamic) {
				err = e;
			}
			Assert.isNull(err,
				"入场懒建失败链上「" + step.name + "」不得抛（// issue #427：moveTo "
				+ "alpha=1 裸用是 #410 两处修复后仍存的同链第三处 null 崩点），实际="
				+ Std.string(err));
			Assert.isNull(icon._canPickIcon,
				"入场链任一步后 _canPickIcon 都不得变为半态（“" + step.name + "”后）");
		}
	}
}
