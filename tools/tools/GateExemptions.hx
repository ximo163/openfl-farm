package tools;

import tools.CiGatesVerdict.GateExemption;
import tools.CiGatesVerdict.GateKind;

/**
 * issue #94 T2/T3 门禁接线——已裁决登记的偏差候选表（契约由
 * test/tools/GateExemptionsTest.hx 钉死）。消费方是 tools.CiGatesVerdict
 * 的豁免匹配；wrapper（tools/ci-gates.sh）把本表喂给 judge。
 *
 * 为什么存在（// issue #94 要什么 3「红≠一律修的裁决流」+ 完成标准
 * 「farmui1_v_42 的已知偏差候选按裁决流登记豁免」）：T3 全量对拍的
 * farmui1_v_42 红不是移植跑偏，是「期望侧推不出脚本行为」盲区暴露的
 * 诚实红——处置归人裁决（deviations 候选）。接线后 CI 必须全量出绿，
 * 已裁决的候选从「照实红」转为「照打进步日志、带理由、不判 CI 红」；
 * 豁免不是静默放行：条目带裁决记录（根因 + 状态），step 日志原样带出。
 *
 * 登记规程（谁能进表）：
 *   - 比对偏差候选（真红但裁决为「原版差异/工具误差」等非回归项）——
 *     真回归不进表（开修复 issue）；T2 侧原版差异走换源口
 *     --update-baseline 重采（基线 source 字段登记），重采后条目即删。
 *   - 执行错误（`资产 …：错误——…`）不进表：错误是闸的执行失败，没有
 *     豁免一档（judge 侧判式已钉死）。
 *   - 裁决记录追加进 handbook/architecture/render-gate 页（// issue #94
 *     要什么 3），本表是它的机器面。
 */
class GateExemptions {
	/** 已裁决登记的偏差候选（后续按裁决流增删——每条都要能追到 handbook
	 * render-gate 页「CI 接线与裁决流」节的裁决记录）。首条 farmui1_v_42
	 * @T3：#56 全清单首跑的唯一诚实红，2026-11-26 #94 接线时按裁决流登记
	 * （定性出处 handbook/architecture/timeline-gate.md「全清单现状」节）。
	 *
	 * 条目尾注 // assets/legacy-assets.txt:N 是取证时点的清单行号快照
	 * （2026-12-24 #357 逐条复核：farmui1 :82→:94、farmui2 :190→:202
	 * 已按当日实测更正，其余 #249/#301 批次仍准），不随清单维护——清单
	 * 上方增删即漂（#311 实证 farmui1 :82 漂到 :94），定位以 asset 路径
	 * 检索清单为准；契约面只钉路径整行匹配（test/tools/
	 * GateExemptionsTest.hx 的 test_registered_assets_are_manifest_lines），
	 * 尾注行号不参与判定。 */
	static public final registered:Array<GateExemption> = [
		{
			gate: Timeline,
			asset: "source/core/module/mc/main/farmui1_v_42.swf", // assets/legacy-assets.txt:94
			reason: "farmui1_v_42 的 GiftIcon、farmui1_fla.Timeline_39、farmui1_fla.a_151 三剪辑帧脚本是"
				+ " gotoAndPlay 族（含 gotoAndPlay(Math.floor(Math.random()*100))），脚本驱动播放头、"
				+ "期望侧 swf 结构静态提取推不出——非移植跑偏的诚实红，已裁决为偏差候选待人裁"
				+ "（deviations 候选；#56 全清单首跑发现、#94 接线登记，真回归不适用本条）",
		},
		{
			gate: Timeline,
			asset: "source/core/module/mc/main/farmui2_v_44.swf", // assets/legacy-assets.txt:202
			reason: "farmui2_v_44 的 SpecialFeedEnd/SpecialFeedCanEnd 两剪辑末帧帧脚本是"
				+ " stop()+gotoAndStop(1)+parent.removeChild(this)（scriptFrames=[1,33,60]/[1,31,45]，"
				+ "swf 字节实证）——脚本驱动播放头+脚本卸载自身，期望侧 swf 结构静态提取推不出，"
				+ "与 farmui1 三剪辑同型的诚实红，非移植跑偏，已裁决为偏差候选待人裁"
				+ "（deviations 候选；#89 入库首次进清单即暴露、同片登记，真回归不适用本条）",
		},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/product/p1512.swf", // assets/legacy-assets.txt:3993
		reason: "p1512 的 Timeline_10、Timeline_4 两剪辑第 1 帧脚本是 gotoAndPlay(Math.floor(Math.random()*70))（字节码实证：OGetLex(Math) OCallProperty(random,0) OSmallInt(70) OOp(OpMul) OCallProperty(floor,1) OCallPropVoid(gotoAndPlay,1)）——入场随机跳转，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1501_0.swf", // assets/legacy-assets.txt:4433
		reason: "a1501_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_13 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1501_1.swf", // assets/legacy-assets.txt:4434
		reason: "a1501_1 的 7 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_4 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1588_0.swf", // assets/legacy-assets.txt:4593
		reason: "a1588_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_14 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1588_1.swf", // assets/legacy-assets.txt:4594
		reason: "a1588_1 的 10 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_2 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1589_0.swf", // assets/legacy-assets.txt:4595
		reason: "a1589_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_14 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1589_1.swf", // assets/legacy-assets.txt:4596
		reason: "a1589_1 的 10 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_2 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1590_0.swf", // assets/legacy-assets.txt:4597
		reason: "a1590_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_15 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1590_1.swf", // assets/legacy-assets.txt:4598
		reason: "a1590_1 的 10 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_2 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1591_0.swf", // assets/legacy-assets.txt:4599
		reason: "a1591_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_10 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1591_1.swf", // assets/legacy-assets.txt:4600
		reason: "a1591_1 的 10 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_16 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1592_0.swf", // assets/legacy-assets.txt:4601
		reason: "a1592_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_14 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1592_1.swf", // assets/legacy-assets.txt:4602
		reason: "a1592_1 的 10 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_2 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1608_0.swf", // assets/legacy-assets.txt:4623
		reason: "a1608_0 的 6 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_16 frame17 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame17 gotoAndPlay(1)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/aswf/a1608_1.swf", // assets/legacy-assets.txt:4624
		reason: "a1608_1 的 7 个 Timeline 剪辑帧脚本是 gotoAndPlay 族循环回放（字节码实证：Timeline_4 frame25 帧 OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(1) OCallPropVoid(gotoAndPlay,1)；帧/参分布 frame16 gotoAndPlay(7)、frame19 gotoAndPlay(7)、frame25 gotoAndPlay(1)）——末帧回跳循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/mc/farm/intel/intel_134.swf", // assets/legacy-assets.txt:4735
		reason: "intel_134 的 Timeline_3 第 82 帧脚本是 gotoAndPlay(2)（字节码实证：OThis OScope OFindPropStrict(gotoAndPlay) OSmallInt(2) OCallPropVoid(gotoAndPlay,1)）——末帧回放循环，脚本驱动播放头、期望侧 swf 结构静态提取推不出，非移植跑偏的诚实红，已裁决为偏差候选待人裁（deviations 候选；#249 牧场素材入库全量首跑发现、同片登记，真回归不适用本条）",
	},

	{
		gate: Timeline,
		asset: "source/core/module/ui/dogs/FDog96_v_1.swf", // assets/legacy-assets.txt:4818
		reason: "FDog96_v_1 的 DefineSprite #26（35 帧）/#29（12 帧）是原版运行时的死字符（字节级扫描：全 75 条 PlaceObject 族引用无一指向 26/29，无 SymbolClass/ExportAssets 绑定——原版 Flash 无任何实例化路径，从不实例化不显示，疑似 FLA 库删改残留）；haxelib swf 3.4.0 exporter（只读）只导出已放置/SymbolClass 绑定字符（processTag 惰性规则），转换 zip 合法缺件、探针无从记录，期望侧结构全枚举仍按多帧剪辑计 → clipMissing。期望侧盲区（全枚举推不出运行时可达性）的诚实红，非移植跑偏、非行为偏差（原版与移植同不显示），登记为期望侧盲区候选待人裁（#301 狗素材入库 T3 全量首跑发现、同片登记；58 件狗 swf 全扫仅此一件——真回归不适用本条：若真回归（被引用剪辑消失/播放头跑偏）该类红会带 Placement 面差异，届时按修复流程处理）",
	},
	];
}
