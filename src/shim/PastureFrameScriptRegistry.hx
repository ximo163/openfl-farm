package shim;

import shim.FrameScriptCompensation.FrameScriptAction;
import shim.FrameScriptCompensation.FrameScriptEntry;

/**
 * 牧场素材族帧脚本补偿登记（issue #249，1622 行）——机械生成，勿手改：
 * 数据源 test/fixtures/pasture-frame-scripts.json（write-tests 阶段对
 * 1139 个候选 swf 的 DoABC 全量提取产物），逐行 cite 字段（字节码 op
 * 流原文）照抄为行内注释——脚本体出处随行钉住。
 *
 * 行 = (libraryId, symbolKey, frame, actions) 四元组，frame 1 基（原版
 * addFrameScript 的 0 基实参 + 1，与 frameN 方法名 N 恒一致）；actions
 * 串形态即 FrameScriptAction 构造表达式原文（门禁测试的 actionString 序列化
 * 用同一套拼写逐行比对——串形态只承载同一性语义，行为正确性由 cite
 * 字节码原文与测试注释的人读核验保证）。
 *
 * 接线：FrameScriptCompensation.entriesFor 合查本表（pastureEntries ←
 * rows()；SymbolClass.attach → addFrameScript 回挂，机制与农场侧 #58 登记
 * 完全同款）。嵌套 _fla.* 时间轴符号不经 SymbolClass.bind，其登记行要等
 * 对应符号 shim/树遍历接线立项时才被查到（frame-scripts.md「符号立项时
 * 随符号补」约定），登记先行是 #249 收口的完成形态。
 *
 * 分流出处（三类不登记，逐类见测试头注）：空体（h_10 唯一）、
 * Security.allowDomain 平台原语（product/aswf 主轴 174 行）、mouse.swf
 * 死功能与 mc/submodule 16 件（class 级 AS3 归 main_swfs 收编裁决）。
 *
 * 分块形状（issue #265）：rows() 只做 concat，登记行分在 7 个 chunkN()
 * 函数里（每块 ≤ 250 行，边界纯机械切分——行序与内容和单体版逐字节
 * 一致，逐行 cite 注释随行保留）。原 rows() 单体返回 1622 项数组字面量，
 * hxcpp 把它编成一个巨型 .cpp 函数，android armv7 debug 下 clang-17 编译
 * 段错误（signal 11 → obj 缺失、链接红，android CI run 50293582526 实证；
 * web/eval/html5 不走 cpp 全绿、cpp typer 扫描也绿——类型没错，是编译器
 * 资源崩）。250 是经验起点：若 android CI 仍崩，对半后再试（生成器
 * CHUNK_TARGET 一处改）。
 *
 * 重跑：python3 tools/gen_pasture_frame_registry.py（本文件整体重写；
 * assets/legacy-assets.txt 与 libraries.xml 只补差集）。
 */
class PastureFrameScriptRegistry {

	public static function rows():Array<FrameScriptEntry> {
		return chunk1()
			.concat(chunk2())
			.concat(chunk3())
			.concat(chunk4())
			.concat(chunk5())
			.concat(chunk6())
			.concat(chunk7());
	}

	// ---- 分块 1/7（登记行 1-250） ----
	private static function chunk1():Array<FrameScriptEntry> {
		return [

			// ==== mc/farm/aswf：动物库族（Animal.hx:413 getMaterial("Animal_"+type+"_"+d)，GetCropID.getAnimalURL 按 stage 拼 _0/_1 两档；嵌套 _fla.* 时间轴的 mov/stop 自报驱动 Animal.hx:467-468 状态机）（955 行） ====
			{
				// mc/farm/aswf/a1001_1.swf a1001_1_fla.j_25 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(trace) OStr("stop") OCallPropVoid(trace,1) ORetVoid
				libraryId: "a1001_1", symbolKey: "a1001_1_fla.j_25", frame: 8,
				actions: [Stop, TraceLiteral("stop")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_2 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_2 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_20 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_20", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_20 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_20", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_21 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_21", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_21 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_21", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_6 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_6", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_0.swf a1002_0_fla.t_6 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_0", symbolKey: "a1002_0_fla.t_6", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.Timeline_25 frame5: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.Timeline_25", frame: 5,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_22 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_22", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_22 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_22", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_23 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_23", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_23 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_23", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_3 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_3", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_3 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_3", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_42 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_42", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_42 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_42", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_44 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_44", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_44 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_44", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_7 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_7", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1002_1.swf a1002_1_fla.t_7 frame17: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1002_1", symbolKey: "a1002_1_fla.t_7", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1003_1.swf a1003_1_fla.swan_19 frame9: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(trace) OStr("stop") OCallPropVoid(trace,1) ORetVoid
				libraryId: "a1003_1", symbolKey: "a1003_1_fla.swan_19", frame: 9,
				actions: [Stop, TraceLiteral("stop")]
			},
			{
				// mc/farm/aswf/a1004_1.swf a1004_1_fla.Timeline_41 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1004_1", symbolKey: "a1004_1_fla.Timeline_41", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1005_1.swf a1005_1_fla.peafowl_33 frame9: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1005_1", symbolKey: "a1005_1_fla.peafowl_33", frame: 9,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1006_1.swf a1006_1_fla.3_17 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(trace) OStr("stop") OCallPropVoid(trace,1) ORetVoid
				libraryId: "a1006_1", symbolKey: "a1006_1_fla.3_17", frame: 12,
				actions: [Stop, TraceLiteral("stop")]
			},
			{
				// mc/farm/aswf/a1007_1.swf a1007_1_fla.Turtle_17 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(trace) OStr("stop") OCallPropVoid(trace,1) ORetVoid
				libraryId: "a1007_1", symbolKey: "a1007_1_fla.Turtle_17", frame: 12,
				actions: [Stop, TraceLiteral("stop")]
			},
			{
				// mc/farm/aswf/a1007_1.swf a1007_1_fla.Turtle_20 frame7: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1007_1", symbolKey: "a1007_1_fla.Turtle_20", frame: 7,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1008_1.swf a1008_1_fla.SONGSHUFENCENGXIANshenbvchan_47 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1008_1", symbolKey: "a1008_1_fla.SONGSHUFENCENGXIANshenbvchan_47", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1009_1.swf a1009_1_fla.Timeline_31 frame49: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1009_1", symbolKey: "a1009_1_fla.Timeline_31", frame: 49,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1010_1.swf a1010_1_fla.r_52 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1010_1", symbolKey: "a1010_1_fla.r_52", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1011_1.swf a1011_1_fla.Timeline_21 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1011_1", symbolKey: "a1011_1_fla.Timeline_21", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1012_1.swf a1012_1_fla.yz_9 frame11: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1012_1", symbolKey: "a1012_1_fla.yz_9", frame: 11,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1013_1.swf a1013_1_fla.czggzh_11 frame11: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1013_1", symbolKey: "a1013_1_fla.czggzh_11", frame: 11,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1014_1.swf a1014_1_fla.Timeline_63 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1014_1", symbolKey: "a1014_1_fla.Timeline_63", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1015_1.swf a1015_1_fla.wj_14 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1015_1", symbolKey: "a1015_1_fla.wj_14", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1016_1.swf a1016_1_fla.mao_15 frame14: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1016_1", symbolKey: "a1016_1_fla.mao_15", frame: 14,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1017_1.swf a1017_1_fla.Timeline_12 frame14: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1017_1", symbolKey: "a1017_1_fla.Timeline_12", frame: 14,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1018_1.swf a1018_1_fla.chuanshanjia_zhua_30 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1018_1", symbolKey: "a1018_1_fla.chuanshanjia_zhua_30", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1019_1.swf a1019_1_fla.s_35 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1019_1", symbolKey: "a1019_1_fla.s_35", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1020_1.swf a1020_1_fla.Timeline_13 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1020_1", symbolKey: "a1020_1_fla.Timeline_13", frame: 20,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1021_1.swf a1021_1_fla.Timeline_13 frame21: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1021_1", symbolKey: "a1021_1_fla.Timeline_13", frame: 21,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1022_1.swf a1022_1_fla.Timeline_21 frame14: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1022_1", symbolKey: "a1022_1_fla.Timeline_21", frame: 14,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1023_1.swf a1023_1_fla.qie_zhua_40 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1023_1", symbolKey: "a1023_1_fla.qie_zhua_40", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1024_1.swf a1024_1_fla.Timeline_16 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1024_1", symbolKey: "a1024_1_fla.Timeline_16", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1026_1.swf a1026_1_fla.longmao_zhua_50 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1026_1", symbolKey: "a1026_1_fla.longmao_zhua_50", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1027_1.swf a1027_1_fla.hanlai_zhua_48 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1027_1", symbolKey: "a1027_1_fla.hanlai_zhua_48", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1028_1.swf a1028_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1028_1", symbolKey: "a1028_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1029_1.swf a1029_1_fla.Timeline_16 frame16: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1029_1", symbolKey: "a1029_1_fla.Timeline_16", frame: 16,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1030_1.swf a1030_1_fla.Timeline_24 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1030_1", symbolKey: "a1030_1_fla.Timeline_24", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1031_1.swf a1031_1_fla.shouzhua_23 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1031_1", symbolKey: "a1031_1_fla.shouzhua_23", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1032_1.swf a1032_1_fla.Timeline_19 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1032_1", symbolKey: "a1032_1_fla.Timeline_19", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1033_1.swf a1033_1_fla.Timeline_7 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1033_1", symbolKey: "a1033_1_fla.Timeline_7", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1034_1.swf a1034_1_fla.Timeline_14 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1034_1", symbolKey: "a1034_1_fla.Timeline_14", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1035_1.swf a1035_1_fla.Timeline_30 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1035_1", symbolKey: "a1035_1_fla.Timeline_30", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1036_1.swf a1036_1_fla.shiyishou_zhua_45 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1036_1", symbolKey: "a1036_1_fla.shiyishou_zhua_45", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_15 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_15", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_15 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_15", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_2 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_2 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_2", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_39 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_39", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_39 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_39", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_40 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_40", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_0.swf a1037_0_fla.w_40 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_0", symbolKey: "a1037_0_fla.w_40", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_28 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_28", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_28 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_28", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_33 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_33", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_33 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_33", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_39 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_39", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_39 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_39", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_41 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_41", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_41 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_41", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_44 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_44", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_44 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_44", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_46 frame7: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_46", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_46 frame19: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_46", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1037_1.swf a1037_1_fla.w_47 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1037_1", symbolKey: "a1037_1_fla.w_47", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1038_1.swf a1038_1_fla.Timeline_17 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1038_1", symbolKey: "a1038_1_fla.Timeline_17", frame: 20,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1039_1.swf a1039_1_fla.Timeline_22 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1039_1", symbolKey: "a1039_1_fla.Timeline_22", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1040_1.swf a1040_1_fla.feiji_zhua_34 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1040_1", symbolKey: "a1040_1_fla.feiji_zhua_34", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1041_1.swf a1041_1_fla.feiya_zhua_16 frame49: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1041_1", symbolKey: "a1041_1_fla.feiya_zhua_16", frame: 49,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1042_1.swf a1042_1_fla.Timeline_21 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1042_1", symbolKey: "a1042_1_fla.Timeline_21", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1043_1.swf a1043_1_fla.tihu_zhua_64 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1043_1", symbolKey: "a1043_1_fla.tihu_zhua_64", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1044_1.swf a1044_1_fla.shengdanxueren_zhua_38 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1044_1", symbolKey: "a1044_1_fla.shengdanxueren_zhua_38", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1045_1.swf a1045_1_fla.aiyumao_zhua_41 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1045_1", symbolKey: "a1045_1_fla.aiyumao_zhua_41", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1046_1.swf a1046_1_fla.qinniao_zhua1_44 frame19: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1046_1", symbolKey: "a1046_1_fla.qinniao_zhua1_44", frame: 19,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1047_1.swf a1047_1_fla.c_37 frame30: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1047_1", symbolKey: "a1047_1_fla.c_37", frame: 30,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1048_1.swf a1048_1_fla.X_8 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1048_1", symbolKey: "a1048_1_fla.X_8", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1049_1.swf a1049_1_fla.shenma_zhua_53 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1049_1", symbolKey: "a1049_1_fla.shenma_zhua_53", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1050_1.swf a1050_1_fla.gezi_zhua_41 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1050_1", symbolKey: "a1050_1_fla.gezi_zhua_41", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1051_1.swf a1051_1_fla.pzt_zhua_81 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1051_1", symbolKey: "a1051_1_fla.pzt_zhua_81", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1052_1.swf a1052_1_fla.daishiyishou_zhua_28 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1052_1", symbolKey: "a1052_1_fla.daishiyishou_zhua_28", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1053_1.swf a1053_1_fla.Timeline_10 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1053_1", symbolKey: "a1053_1_fla.Timeline_10", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1054_1.swf a1054_1_fla.yanzi_zhua_39 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1054_1", symbolKey: "a1054_1_fla.yanzi_zhua_39", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1055_0.swf Product1055 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1055_0", symbolKey: "Product1055", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1055_0.swf Product1055 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1055_0", symbolKey: "Product1055", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_10 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_10", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_10 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_10", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_16 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_16", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_16 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_16", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_18 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_18", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_18 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_18", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_0.swf a1055_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_0", symbolKey: "a1055_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf Product1055 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1055_1", symbolKey: "Product1055", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1055_1.swf Product1055 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1055_1", symbolKey: "Product1055", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_16 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_16", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_16 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_16", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_20 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_20", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_20 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_20", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_26 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_26", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_35 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_35", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_35 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_35", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_37 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_37", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_37 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_37", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_40 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_40", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_40 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_40", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_42 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_42", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1055_1.swf a1055_1_fla.Timeline_42 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1055_1", symbolKey: "a1055_1_fla.Timeline_42", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_0.swf Product1056 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1056_0", symbolKey: "Product1056", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1056_0.swf Product1056 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1056_0", symbolKey: "Product1056", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_14 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_14", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_14 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_14", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_2 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_2", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_26 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_26", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_26 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_26", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_28 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_28", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_0.swf a1056_0_fla.Timeline_28 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_0", symbolKey: "a1056_0_fla.Timeline_28", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf Product1056 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1056_1", symbolKey: "Product1056", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1056_1.swf Product1056 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1056_1", symbolKey: "Product1056", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_18 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_18", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_18 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_18", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_28 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_28", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_28 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_28", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_32 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_32", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_44 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_44", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_44 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_44", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_45 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_45", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_45 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_45", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_48 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_48", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_48 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_48", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_50 frame8: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_50", frame: 8,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1056_1.swf a1056_1_fla.Timeline_50 frame17: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1056_1", symbolKey: "a1056_1_fla.Timeline_50", frame: 17,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1057_1.swf a1057_1_fla.z_zhua_44 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1057_1", symbolKey: "a1057_1_fla.z_zhua_44", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1058_1.swf a1058_1_fla.Timeline_7 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1058_1", symbolKey: "a1058_1_fla.Timeline_7", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1059_1.swf a1059_1_fla.Timeline_8 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1059_1", symbolKey: "a1059_1_fla.Timeline_8", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1060_1.swf a1060_1_fla.Timeline_7 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1060_1", symbolKey: "a1060_1_fla.Timeline_7", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1061_1.swf a1061_1_fla.yingwu_zhua_30 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1061_1", symbolKey: "a1061_1_fla.yingwu_zhua_30", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1062_1.swf a1062_1_fla.Timeline_7 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1062_1", symbolKey: "a1062_1_fla.Timeline_7", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1063_1.swf a1063_1_fla.Timeline_14 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1063_1", symbolKey: "a1063_1_fla.Timeline_14", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1065_0.swf a1065_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1065_0", symbolKey: "a1065_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1065_0.swf a1065_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1065_0", symbolKey: "a1065_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1065_0.swf a1065_0_fla.Timeline_3 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1065_0", symbolKey: "a1065_0_fla.Timeline_3", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1065_0.swf a1065_0_fla.Timeline_3 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1065_0", symbolKey: "a1065_0_fla.Timeline_3", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1065_1.swf a1065_1_fla.Timeline_10 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1065_1", symbolKey: "a1065_1_fla.Timeline_10", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_12 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_12", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_12 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_12", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_19 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_19", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_19 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_19", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_22 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_22", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1066_0.swf a1066_0_fla.Timeline_22 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1066_0", symbolKey: "a1066_0_fla.Timeline_22", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1066_1.swf a1066_1_fla.Timeline_38 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1066_1", symbolKey: "a1066_1_fla.Timeline_38", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_10 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_10", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_10 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_10", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_11 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_11", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_11 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_11", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_6 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_6", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1067_0.swf a1067_0_fla.Timeline_6 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1067_0", symbolKey: "a1067_0_fla.Timeline_6", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1067_1.swf a1067_1_fla.Timeline_18 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1067_1", symbolKey: "a1067_1_fla.Timeline_18", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_15 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_15", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_15 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_15", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_21 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_21", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_21 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_21", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_9 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_9", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1068_0.swf a1068_0_fla.Timeline_9 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1068_0", symbolKey: "a1068_0_fla.Timeline_9", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1068_1.swf a1068_1_fla.Timeline_25 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1068_1", symbolKey: "a1068_1_fla.Timeline_25", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1069_1.swf a1069_1_fla.Timeline_9 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1069_1", symbolKey: "a1069_1_fla.Timeline_9", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1070_0.swf a1070_0_fla.Timeline_7 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1070_0", symbolKey: "a1070_0_fla.Timeline_7", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1070_0.swf a1070_0_fla.Timeline_7 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1070_0", symbolKey: "a1070_0_fla.Timeline_7", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1070_0.swf a1070_0_fla.Timeline_8 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1070_0", symbolKey: "a1070_0_fla.Timeline_8", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1070_0.swf a1070_0_fla.Timeline_8 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1070_0", symbolKey: "a1070_0_fla.Timeline_8", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1070_1.swf a1070_1_fla.Timeline_19 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1070_1", symbolKey: "a1070_1_fla.Timeline_19", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1071_1.swf a1071_1_fla.jinniao_zhua_45 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1071_1", symbolKey: "a1071_1_fla.jinniao_zhua_45", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1072_1.swf a1072_1_fla.Timeline_6 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1072_1", symbolKey: "a1072_1_fla.Timeline_6", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1073_1.swf a1073_1_fla.Timeline_5 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1073_1", symbolKey: "a1073_1_fla.Timeline_5", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_14 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_14", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_14 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_14", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_19 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_19", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_19 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_19", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_21 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_21", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1074_0.swf a1074_0_fla.Timeline_21 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1074_0", symbolKey: "a1074_0_fla.Timeline_21", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1074_1.swf a1074_1_fla.Timeline_31 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1074_1", symbolKey: "a1074_1_fla.Timeline_31", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_3 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_3", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_3 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_3", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_7 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_7", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_7 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_7", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1075_0.swf a1075_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1075_0", symbolKey: "a1075_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1075_1.swf a1075_1_fla.Timeline_16 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1075_1", symbolKey: "a1075_1_fla.Timeline_16", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_12 frame10: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_12", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_12 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_12", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_13 frame10: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_13", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_13 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_13", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_2 frame10: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_2", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_9 frame10: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_9", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1076_0.swf a1076_0_fla.Timeline_9 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1076_0", symbolKey: "a1076_0_fla.Timeline_9", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1076_1.swf a1076_1_fla.Timeline_11 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1076_1", symbolKey: "a1076_1_fla.Timeline_11", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1077_1.swf a1077_1_fla.tiaoshu_zhua_38 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1077_1", symbolKey: "a1077_1_fla.tiaoshu_zhua_38", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1078_1.swf a1078_1_fla.changyuanyan_zhua_47 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1078_1", symbolKey: "a1078_1_fla.changyuanyan_zhua_47", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1080_1.swf a1080_1_fla.leiniao_zhua_35 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1080_1", symbolKey: "a1080_1_fla.leiniao_zhua_35", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1082_1.swf a1082_1_fla.Timeline_52 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1082_1", symbolKey: "a1082_1_fla.Timeline_52", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1083_1.swf a1083_1_fla.Timeline_33 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1083_1", symbolKey: "a1083_1_fla.Timeline_33", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1084_0.swf a1084_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1084_0", symbolKey: "a1084_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1084_0.swf a1084_0_fla.Timeline_2 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1084_0", symbolKey: "a1084_0_fla.Timeline_2", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1084_0.swf a1084_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1084_0", symbolKey: "a1084_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1084_0.swf a1084_0_fla.Timeline_4 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1084_0", symbolKey: "a1084_0_fla.Timeline_4", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1084_1.swf a1084_1_fla.Timeline_11 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1084_1", symbolKey: "a1084_1_fla.Timeline_11", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1085_1.swf a1085_1_fla.Timeline_41 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1085_1", symbolKey: "a1085_1_fla.Timeline_41", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1086_1.swf a1086_1_fla.Timeline_19 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1086_1", symbolKey: "a1086_1_fla.Timeline_19", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1087_1.swf a1087_1_fla.Timeline_14 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1087_1", symbolKey: "a1087_1_fla.Timeline_14", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1088_1.swf a1088_1_fla.Timeline_13 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1088_1", symbolKey: "a1088_1_fla.Timeline_13", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_10 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_10", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_10 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_10", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_18 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_18", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_18 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_18", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_2 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_2", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_2 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_2", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_23 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_23", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_0.swf a1089_0_fla.Timeline_23 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_0", symbolKey: "a1089_0_fla.Timeline_23", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_15 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_15", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_15 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_15", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_16 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_16", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_16 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_16", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_2 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_2", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_2 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_2", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_24 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_24", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_24 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_24", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_27 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_27", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
		];
	}

	// ---- 分块 2/7（登记行 251-500） ----
	private static function chunk2():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_27 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_27", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_29 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_29", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_8 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_8", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1089_1.swf a1089_1_fla.Timeline_8 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1089_1", symbolKey: "a1089_1_fla.Timeline_8", frame: 10,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1096_1.swf a1096_1_fla.Timeline_15 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1096_1", symbolKey: "a1096_1_fla.Timeline_15", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1097_1.swf a1097_1_fla.Timeline_5 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1097_1", symbolKey: "a1097_1_fla.Timeline_5", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1098_1.swf a1098_1_fla.Timeline_11 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1098_1", symbolKey: "a1098_1_fla.Timeline_11", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1100_1.swf a1100_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1100_1", symbolKey: "a1100_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1101_0.swf Product1101 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1101_0", symbolKey: "Product1101", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1101_0.swf Product1101 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1101_0", symbolKey: "Product1101", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1101_1.swf Product1101 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1101_1", symbolKey: "Product1101", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1101_1.swf Product1101 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1101_1", symbolKey: "Product1101", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1101_1.swf a1101_1_fla.Timeline_17 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1101_1", symbolKey: "a1101_1_fla.Timeline_17", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1102_1.swf a1102_1_fla.Timeline_13 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1102_1", symbolKey: "a1102_1_fla.Timeline_13", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1103_1.swf a1103_1_fla.Timeline_24 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1103_1", symbolKey: "a1103_1_fla.Timeline_24", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1104_1.swf a1104_1_fla.Timeline_23 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1104_1", symbolKey: "a1104_1_fla.Timeline_23", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1105_1.swf a1105_1_fla.Timeline_24 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1105_1", symbolKey: "a1105_1_fla.Timeline_24", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1106_1.swf a1106_1_fla.Timeline_36 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1106_1", symbolKey: "a1106_1_fla.Timeline_36", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1107_1.swf a1107_1_fla.Timeline_56 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1107_1", symbolKey: "a1107_1_fla.Timeline_56", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1108_1.swf a1108_1_fla.Timeline_50 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1108_1", symbolKey: "a1108_1_fla.Timeline_50", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1109_0.swf a1109_0_fla.Timeline_1 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1109_0", symbolKey: "a1109_0_fla.Timeline_1", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1109_1.swf a1109_1_fla.Timeline_31 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1109_1", symbolKey: "a1109_1_fla.Timeline_31", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1110_1.swf a1110_1_fla.Timeline_17 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1110_1", symbolKey: "a1110_1_fla.Timeline_17", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1111_1.swf a1111_1_fla.s_35 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1111_1", symbolKey: "a1111_1_fla.s_35", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1112_1.swf a1112_1_fla.Timeline_40 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1112_1", symbolKey: "a1112_1_fla.Timeline_40", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1113_1.swf a1113_1_fla.Timeline_42 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1113_1", symbolKey: "a1113_1_fla.Timeline_42", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1114_1.swf a1114_1_fla.Timeline_17 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1114_1", symbolKey: "a1114_1_fla.Timeline_17", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1115_1.swf a1115_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1115_1", symbolKey: "a1115_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1116_1.swf a1116_1_fla.s_35 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1116_1", symbolKey: "a1116_1_fla.s_35", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1117_1.swf a1117_1_fla.s_35 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1117_1", symbolKey: "a1117_1_fla.s_35", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1118_1.swf a1118_1_fla.s_35 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1118_1", symbolKey: "a1118_1_fla.s_35", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1119_1.swf a1119_1_fla.w_16 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1119_1", symbolKey: "a1119_1_fla.w_16", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1120_1.swf a1120_1_fla.w_16 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1120_1", symbolKey: "a1120_1_fla.w_16", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1121_1.swf a1121_1_fla.w_16 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1121_1", symbolKey: "a1121_1_fla.w_16", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1122_1.swf a1122_1_fla.w_29 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1122_1", symbolKey: "a1122_1_fla.w_29", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_11 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_11", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_11 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_11", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1123_0.swf a1123_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1123_0", symbolKey: "a1123_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1123_1.swf a1123_1_fla.Timeline_14 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1123_1", symbolKey: "a1123_1_fla.Timeline_14", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_18 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_18", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_18 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_18", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1124_0.swf a1124_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1124_0", symbolKey: "a1124_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1124_1.swf a1124_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1124_1", symbolKey: "a1124_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_9 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_9", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1125_0.swf a1125_0_fla.Timeline_9 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1125_0", symbolKey: "a1125_0_fla.Timeline_9", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1125_1.swf a1125_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1125_1", symbolKey: "a1125_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_22 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_22", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_22 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_22", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1126_0.swf a1126_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1126_0", symbolKey: "a1126_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1126_1.swf a1126_1_fla.Timeline_28 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1126_1", symbolKey: "a1126_1_fla.Timeline_28", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_16 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_16", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_16 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_16", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1127_0.swf a1127_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1127_0", symbolKey: "a1127_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1127_1.swf a1127_1_fla.Timeline_9 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1127_1", symbolKey: "a1127_1_fla.Timeline_9", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_15 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_15", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_15 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_15", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1128_0.swf a1128_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1128_0", symbolKey: "a1128_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1128_1.swf a1128_1_fla.Timeline_12 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1128_1", symbolKey: "a1128_1_fla.Timeline_12", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1130_1.swf a1130_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1130_1", symbolKey: "a1130_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_11 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_11", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_11 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_11", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_23 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_23", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_23 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_23", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_7 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_7", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_0.swf a1131_0_fla.Timeline_7 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_0", symbolKey: "a1131_0_fla.Timeline_7", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf Product1131 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1131_1", symbolKey: "Product1131", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1131_1.swf Product1131 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1131_1", symbolKey: "Product1131", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_11 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_11", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_11 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_11", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_26 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_26", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_26 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_26", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_28 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_28", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_28 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_28", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_31 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_31", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_31 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_31", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_34 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_34", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1131_1.swf a1131_1_fla.Timeline_34 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1131_1", symbolKey: "a1131_1_fla.Timeline_34", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1132_0.swf a1132_0_fla.Timeline_2 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1132_0", symbolKey: "a1132_0_fla.Timeline_2", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1132_0.swf a1132_0_fla.Timeline_2 frame22: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1132_0", symbolKey: "a1132_0_fla.Timeline_2", frame: 22,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1132_0.swf a1132_0_fla.Timeline_6 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1132_0", symbolKey: "a1132_0_fla.Timeline_6", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1132_0.swf a1132_0_fla.Timeline_6 frame22: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1132_0", symbolKey: "a1132_0_fla.Timeline_6", frame: 22,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1132_1.swf a1132_1_fla.Timeline_22 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1132_1", symbolKey: "a1132_1_fla.Timeline_22", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_10 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_10", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_10 frame15: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_10", frame: 15,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_2 frame15: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_2", frame: 15,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_4 frame15: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_4", frame: 15,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_9 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_9", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1133_0.swf a1133_0_fla.Timeline_9 frame15: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1133_0", symbolKey: "a1133_0_fla.Timeline_9", frame: 15,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1133_1.swf a1133_1_fla.Timeline_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1133_1", symbolKey: "a1133_1_fla.Timeline_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1134_1.swf a1134_1_fla.r_54 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1134_1", symbolKey: "a1134_1_fla.r_54", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1136_1.swf a1136_1_fla.r_54 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1136_1", symbolKey: "a1136_1_fla.r_54", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1137_1.swf a1137_1_fla.r_54 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1137_1", symbolKey: "a1137_1_fla.r_54", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1138_1.swf a1138_1_fla.r_54 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1138_1", symbolKey: "a1138_1_fla.r_54", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1139_1.swf a1139_1_fla.Timeline_31 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1139_1", symbolKey: "a1139_1_fla.Timeline_31", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1140_1.swf a1140_1_fla.Timeline_24 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1140_1", symbolKey: "a1140_1_fla.Timeline_24", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1142_1.swf a1142_1_fla.Timeline_7 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1142_1", symbolKey: "a1142_1_fla.Timeline_7", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1143_1.swf a1143_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1143_1", symbolKey: "a1143_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1144_1.swf a1144_1_fla.w_33 frame36: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1144_1", symbolKey: "a1144_1_fla.w_33", frame: 36,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1145_1.swf a1145_1_fla.w_28 frame36: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1145_1", symbolKey: "a1145_1_fla.w_28", frame: 36,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1159_1.swf a1159_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1159_1", symbolKey: "a1159_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1160_1.swf a1160_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1160_1", symbolKey: "a1160_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1161_1.swf a1161_1_fla.Timeline_26 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1161_1", symbolKey: "a1161_1_fla.Timeline_26", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1162_1.swf a1162_1_fla.Timeline_32 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1162_1", symbolKey: "a1162_1_fla.Timeline_32", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1163_1.swf a1163_1_fla.Timeline_42 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1163_1", symbolKey: "a1163_1_fla.Timeline_42", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1164_0.swf Product1164 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1164_0", symbolKey: "Product1164", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1164_0.swf Product1164 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1164_0", symbolKey: "Product1164", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1164_1.swf Product1164 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1164_1", symbolKey: "Product1164", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1164_1.swf Product1164 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1164_1", symbolKey: "Product1164", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1164_1.swf a1164_1_fla.Timeline_42 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1164_1", symbolKey: "a1164_1_fla.Timeline_42", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1165_0.swf Product1165 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1165_0", symbolKey: "Product1165", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1165_0.swf Product1165 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1165_0", symbolKey: "Product1165", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1165_1.swf a1165_1_fla.Timeline_40 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1165_1", symbolKey: "a1165_1_fla.Timeline_40", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1166_1.swf a1166_1_fla.Timeline_24 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1166_1", symbolKey: "a1166_1_fla.Timeline_24", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1167_1.swf a1167_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1167_1", symbolKey: "a1167_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1168_1.swf a1168_1_fla.Timeline_35 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1168_1", symbolKey: "a1168_1_fla.Timeline_35", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1169_1.swf a1169_1_fla.Timeline_28 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1169_1", symbolKey: "a1169_1_fla.Timeline_28", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1170_1.swf a1170_1_fla.70_26 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1170_1", symbolKey: "a1170_1_fla.70_26", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1171_1.swf a1171_1_fla.80_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1171_1", symbolKey: "a1171_1_fla.80_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1172_1.swf a1172_1_fla.90_16 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1172_1", symbolKey: "a1172_1_fla.90_16", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1497_1.swf a1497_1_fla.Timeline_7 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1497_1", symbolKey: "a1497_1_fla.Timeline_7", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1498_1.swf a1498_1_fla.Timeline_22 frame17: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1498_1", symbolKey: "a1498_1_fla.Timeline_22", frame: 17,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1499_1.swf a1499_1_fla.peafowl_33 frame9: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1499_1", symbolKey: "a1499_1_fla.peafowl_33", frame: 9,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_13 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_13", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_15 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_15", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_20 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(2) OCallPropVoid(gotoAndStop,1) OGetLex(tou) OGetProp(e2) OInt(2) OCallPropVoid(gotoAndStop,1) OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_20", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), NestedGotoAndStop("e1",2), NestedGotoAndStop("e2",2), SetNestedVisible("flw",false)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_22 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_22", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_22 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_22", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_24 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_24", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_24 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_24", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_37 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_37", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_39 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_39", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_0.swf a1501_0_fla.Timeline_9 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_0", symbolKey: "a1501_0_fla.Timeline_9", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_21 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_21", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("tf1",false), SetNestedVisible("tf2",false), SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",false)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_23 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_23", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_23 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_23", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_25 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_25", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_25 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_25", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_36 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_36", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_4 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_4", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_40 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_40", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_41 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_41", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_42 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_42", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_47 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_47", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_50 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_50", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_53 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_53", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",false)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_59 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_59", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",false)]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_60 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_60", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1501_1.swf a1501_1_fla.Timeline_7 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1501_1", symbolKey: "a1501_1_fla.Timeline_7", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1502_1.swf a1502_1_fla.Timeline_16 frame7: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1502_1", symbolKey: "a1502_1_fla.Timeline_16", frame: 7,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1503_1.swf a1503_1_fla.monkey106_40 frame10: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1503_1", symbolKey: "a1503_1_fla.monkey106_40", frame: 10,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_24 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_24", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_24 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_24", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_37 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_37", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_37 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_37", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_9 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_9", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Kangaroo_9 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Kangaroo_9", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_0.swf a1504_0_fla.Timeline_2 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_0", symbolKey: "a1504_0_fla.Timeline_2", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_13 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_13", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_13 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_13", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_2 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_2 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_2", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_27 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_27", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_27 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_27", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_30 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_30", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_30 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_30", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_38 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_38", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_38 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_38", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_53 frame5: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_53", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Kangaroo_53 frame12: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Kangaroo_53", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1504_1.swf a1504_1_fla.Timeline_71 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1504_1", symbolKey: "a1504_1_fla.Timeline_71", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1505_1.swf a1505_1_fla.deer_43 frame11: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1505_1", symbolKey: "a1505_1_fla.deer_43", frame: 11,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1507_1.swf a1507_1_fla.ly_50 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1507_1", symbolKey: "a1507_1_fla.ly_50", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1508_1.swf a1508_1_fla.o_30 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1508_1", symbolKey: "a1508_1_fla.o_30", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1509_1.swf a1509_1_fla.hx_42 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1509_1", symbolKey: "a1509_1_fla.hx_42", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1510_1.swf a1510_1_fla.Timeline_36 frame14: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1510_1", symbolKey: "a1510_1_fla.Timeline_36", frame: 14,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1511_1.swf a1511_1_fla.c_40 frame18: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1511_1", symbolKey: "a1511_1_fla.c_40", frame: 18,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1512_1.swf a1512_1_fla.Timeline_50 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1512_1", symbolKey: "a1512_1_fla.Timeline_50", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1513_1.swf a1513_1_fla.11111111_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1513_1", symbolKey: "a1513_1_fla.11111111_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1514_1.swf a1514_1_fla.Timeline_15 frame16: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1514_1", symbolKey: "a1514_1_fla.Timeline_15", frame: 16,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1515_1.swf a1515_1_fla.Timeline_16 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1515_1", symbolKey: "a1515_1_fla.Timeline_16", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1516_1.swf a1516_1_fla.hema_zhua_29 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1516_1", symbolKey: "a1516_1_fla.hema_zhua_29", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1517_1.swf a1517_1_fla.f_12 frame21: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1517_1", symbolKey: "a1517_1_fla.f_12", frame: 21,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1518_1.swf a1518_1_fla.maoniu_zhua_31 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1518_1", symbolKey: "a1518_1_fla.maoniu_zhua_31", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1519_1.swf a1519_1_fla.Timeline_15 frame18: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1519_1", symbolKey: "a1519_1_fla.Timeline_15", frame: 18,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1520_1.swf a1520_1_fla.shengchanla_55 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1520_1", symbolKey: "a1520_1_fla.shengchanla_55", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1521_1.swf a1521_1_fla.lv_zhua_46 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1521_1", symbolKey: "a1521_1_fla.lv_zhua_46", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1522_1.swf a1522_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1522_1", symbolKey: "a1522_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1523_1.swf a1523_1_fla.Timeline_15 frame24: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1523_1", symbolKey: "a1523_1_fla.Timeline_15", frame: 24,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1524_1.swf a1524_1_fla.haigou_zhua_41 frame10: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1524_1", symbolKey: "a1524_1_fla.haigou_zhua_41", frame: 10,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1525_1.swf a1525_1_fla.Timeline_22 frame17: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1525_1", symbolKey: "a1525_1_fla.Timeline_22", frame: 17,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1526_1.swf a1526_1_fla.Timeline_14 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1526_1", symbolKey: "a1526_1_fla.Timeline_14", frame: 20,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1527_1.swf a1527_1_fla.Timeline_30 frame16: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1527_1", symbolKey: "a1527_1_fla.Timeline_30", frame: 16,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1528_0.swf a1528_0_fla.Timeline_25 frame62: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1528_0", symbolKey: "a1528_0_fla.Timeline_25", frame: 62,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1528_1.swf a1528_1_fla.Timeline_26 frame62: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1528_1", symbolKey: "a1528_1_fla.Timeline_26", frame: 62,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1528_1.swf a1528_1_fla.Timeline_38 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1528_1", symbolKey: "a1528_1_fla.Timeline_38", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1529_1.swf a1529_1_fla.bun_19 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1529_1", symbolKey: "a1529_1_fla.bun_19", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1530_1.swf a1530_1_fla.Timeline_38 frame24: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1530_1", symbolKey: "a1530_1_fla.Timeline_38", frame: 24,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1531_1.swf a1531_1_fla.Timeline_21 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1531_1", symbolKey: "a1531_1_fla.Timeline_21", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1533_1.swf a1533_1_fla.yangtuo_zhua_44 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1533_1", symbolKey: "a1533_1_fla.yangtuo_zhua_44", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1534_1.swf a1534_1_fla.l_44 frame30: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1534_1", symbolKey: "a1534_1_fla.l_44", frame: 30,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1535_1.swf a1535_1_fla.xunlu1_zhua_61 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1535_1", symbolKey: "a1535_1_fla.xunlu1_zhua_61", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1536_1.swf a1536_1_fla.xunlu_zhua_64 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1536_1", symbolKey: "a1536_1_fla.xunlu_zhua_64", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1537_1.swf a1537_1_fla.longmao_zhua_31 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1537_1", symbolKey: "a1537_1_fla.longmao_zhua_31", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1538_1.swf a1538_1_fla.shanyang_zhua_48 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1538_1", symbolKey: "a1538_1_fla.shanyang_zhua_48", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1539_0.swf a1539_0_fla.Timeline_25 frame4: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1539_0", symbolKey: "a1539_0_fla.Timeline_25", frame: 4,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1539_1.swf a1539_1_fla.Timeline_30 frame4: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1539_1", symbolKey: "a1539_1_fla.Timeline_30", frame: 4,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1539_1.swf a1539_1_fla.Timeline_51 frame9: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1539_1", symbolKey: "a1539_1_fla.Timeline_51", frame: 9,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1540_1.swf a1540_1_fla.Timeline_15 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1540_1", symbolKey: "a1540_1_fla.Timeline_15", frame: 20,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1541_1.swf a1541_1_fla.xunlu_zhua_63 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1541_1", symbolKey: "a1541_1_fla.xunlu_zhua_63", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1542_1.swf a1542_1_fla.Timeline_14 frame10: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1542_1", symbolKey: "a1542_1_fla.Timeline_14", frame: 10,
				actions: [Stop]
			},
		];
	}

	// ---- 分块 3/7（登记行 501-750） ----
	private static function chunk3():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/aswf/a1543_1.swf a1543_1_fla.taotie_zhua_9 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1543_1", symbolKey: "a1543_1_fla.taotie_zhua_9", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1544_1.swf a1544_1_fla.e_26 frame28: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1544_1", symbolKey: "a1544_1_fla.e_26", frame: 28,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1545_1.swf a1545_1_fla.Timeline_11 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1545_1", symbolKey: "a1545_1_fla.Timeline_11", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1546_1.swf a1546_1_fla.Timeline_23 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1546_1", symbolKey: "a1546_1_fla.Timeline_23", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1547_1.swf a1547_1_fla.Timeline_20 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1547_1", symbolKey: "a1547_1_fla.Timeline_20", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1548_1.swf a1548_1_fla.huhou_zhua_50 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1548_1", symbolKey: "a1548_1_fla.huhou_zhua_50", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1549_1.swf a1549_1_fla.aokapi_zhua_45 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1549_1", symbolKey: "a1549_1_fla.aokapi_zhua_45", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1550_0.swf Product1550 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1550_0", symbolKey: "Product1550", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1550_0.swf Product1550 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1550_0", symbolKey: "Product1550", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_13 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_13", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_13 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_13", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_16 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_16", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_16 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_16", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_2 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_2", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_20 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_20", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_0.swf a1550_0_fla.Timeline_20 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_0", symbolKey: "a1550_0_fla.Timeline_20", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf Product1550 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1550_1", symbolKey: "Product1550", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1550_1.swf Product1550 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1550_1", symbolKey: "Product1550", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_16 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_16", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_16 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_16", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_25 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_25", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_25 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_25", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_42 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_42", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_42 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_42", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_43 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_43", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_43 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_43", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_51 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_51", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_51 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_51", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_52 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_52", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_52 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_52", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1550_1.swf a1550_1_fla.Timeline_54 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1550_1", symbolKey: "a1550_1_fla.Timeline_54", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1551_0.swf Product1551 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1551_0", symbolKey: "Product1551", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1551_0.swf Product1551 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1551_0", symbolKey: "Product1551", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1551_0.swf a1551_0_fla.Timeline_14 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1551_0", symbolKey: "a1551_0_fla.Timeline_14", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1551_0.swf a1551_0_fla.Timeline_14 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1551_0", symbolKey: "a1551_0_fla.Timeline_14", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1551_0.swf a1551_0_fla.Timeline_2 frame7: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1551_0", symbolKey: "a1551_0_fla.Timeline_2", frame: 7,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1551_0.swf a1551_0_fla.Timeline_2 frame21: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1551_0", symbolKey: "a1551_0_fla.Timeline_2", frame: 21,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1551_1.swf Product1551 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1551_1", symbolKey: "Product1551", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1551_1.swf Product1551 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1551_1", symbolKey: "Product1551", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1551_1.swf a1551_1_fla.Timeline_35 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1551_1", symbolKey: "a1551_1_fla.Timeline_35", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1552_1.swf a1552_1_fla.Timeline_7 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1552_1", symbolKey: "a1552_1_fla.Timeline_7", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1553_1.swf a1553_1_fla.Timeline_6 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1553_1", symbolKey: "a1553_1_fla.Timeline_6", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1554_1.swf a1554_1_fla.Timeline_8 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1554_1", symbolKey: "a1554_1_fla.Timeline_8", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1555_1.swf a1555_1_fla.Timeline_7 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1555_1", symbolKey: "a1555_1_fla.Timeline_7", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1556_1.swf a1556_1_fla.Timeline_5 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1556_1", symbolKey: "a1556_1_fla.Timeline_5", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1557_1.swf a1557_1_fla.Timeline_6 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1557_1", symbolKey: "a1557_1_fla.Timeline_6", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1558_0.swf a1558_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1558_0", symbolKey: "a1558_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1558_0.swf a1558_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1558_0", symbolKey: "a1558_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1558_0.swf a1558_0_fla.Timeline_3 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1558_0", symbolKey: "a1558_0_fla.Timeline_3", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1558_0.swf a1558_0_fla.Timeline_3 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1558_0", symbolKey: "a1558_0_fla.Timeline_3", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1558_1.swf a1558_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1558_1", symbolKey: "a1558_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1559_0.swf a1559_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1559_0", symbolKey: "a1559_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1559_0.swf a1559_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1559_0", symbolKey: "a1559_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1559_0.swf a1559_0_fla.Timeline_3 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1559_0", symbolKey: "a1559_0_fla.Timeline_3", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1559_0.swf a1559_0_fla.Timeline_3 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1559_0", symbolKey: "a1559_0_fla.Timeline_3", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1559_1.swf a1559_1_fla.Timeline_6 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1559_1", symbolKey: "a1559_1_fla.Timeline_6", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1560_1.swf a1560_1_fla.Timeline_7 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1560_1", symbolKey: "a1560_1_fla.Timeline_7", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1561_1.swf a1561_1_fla.Timeline_17 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1561_1", symbolKey: "a1561_1_fla.Timeline_17", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_3 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_3", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_3 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_3", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_6 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_6", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_6 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_6", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_8 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_8", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1562_0.swf a1562_0_fla.Timeline_8 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1562_0", symbolKey: "a1562_0_fla.Timeline_8", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1562_1.swf a1562_1_fla.Timeline_6 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1562_1", symbolKey: "a1562_1_fla.Timeline_6", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1563_1.swf a1563_1_fla.Timeline_12 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1563_1", symbolKey: "a1563_1_fla.Timeline_12", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_11 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_11", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_11 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_11", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_2 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_2", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_2 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_2", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_4 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_4", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_4 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_4", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_9 frame9: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_9", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1564_0.swf a1564_0_fla.Timeline_9 frame18: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1564_0", symbolKey: "a1564_0_fla.Timeline_9", frame: 18,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1564_1.swf a1564_1_fla.Timeline_5 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1564_1", symbolKey: "a1564_1_fla.Timeline_5", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_2 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_2", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_3 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_3", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_3 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_3", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_7 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_7", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_7 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_7", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_9 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_9", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1565_0.swf a1565_0_fla.Timeline_9 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1565_0", symbolKey: "a1565_0_fla.Timeline_9", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1565_1.swf a1565_1_fla.Timeline_22 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1565_1", symbolKey: "a1565_1_fla.Timeline_22", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1566_0.swf a1566_0_fla.Timeline_2 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1566_0", symbolKey: "a1566_0_fla.Timeline_2", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1566_0.swf a1566_0_fla.Timeline_2 frame19: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1566_0", symbolKey: "a1566_0_fla.Timeline_2", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1566_0.swf a1566_0_fla.Timeline_8 frame10: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1566_0", symbolKey: "a1566_0_fla.Timeline_8", frame: 10,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1566_0.swf a1566_0_fla.Timeline_8 frame19: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1566_0", symbolKey: "a1566_0_fla.Timeline_8", frame: 19,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1566_1.swf a1566_1_fla.Timeline_34 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1566_1", symbolKey: "a1566_1_fla.Timeline_34", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_10 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_10", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_10 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_10", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_2 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_2", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_3 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_3", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_3 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_3", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_9 frame4: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_9", frame: 4,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1567_0.swf a1567_0_fla.Timeline_9 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1567_0", symbolKey: "a1567_0_fla.Timeline_9", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1567_1.swf a1567_1_fla.Timeline_9 frame12: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1567_1", symbolKey: "a1567_1_fla.Timeline_9", frame: 12,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1568_1.swf a1568_1_fla.Timeline_30 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1568_1", symbolKey: "a1568_1_fla.Timeline_30", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1571_1.swf a1571_1_fla.Timeline_21 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1571_1", symbolKey: "a1571_1_fla.Timeline_21", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1572_1.swf a1572_1_fla.Timeline_5 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1572_1", symbolKey: "a1572_1_fla.Timeline_5", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_4 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_4", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_7 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_7", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_7 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_7", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1573_0.swf a1573_0_fla.Timeline_8 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1573_0", symbolKey: "a1573_0_fla.Timeline_8", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1573_1.swf a1573_1_fla.Timeline_14 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1573_1", symbolKey: "a1573_1_fla.Timeline_14", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_10 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_10", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_10 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_10", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_4 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_4", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1574_0.swf a1574_0_fla.Timeline_8 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1574_0", symbolKey: "a1574_0_fla.Timeline_8", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1574_1.swf a1574_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1574_1", symbolKey: "a1574_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1575_1.swf a1575_1_fla.Timeline_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1575_1", symbolKey: "a1575_1_fla.Timeline_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1576_0.swf a1576_0_fla.Timeline_10 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1576_0", symbolKey: "a1576_0_fla.Timeline_10", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1576_0.swf a1576_0_fla.Timeline_10 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1576_0", symbolKey: "a1576_0_fla.Timeline_10", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1576_0.swf a1576_0_fla.Timeline_9 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1576_0", symbolKey: "a1576_0_fla.Timeline_9", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1576_0.swf a1576_0_fla.Timeline_9 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1576_0", symbolKey: "a1576_0_fla.Timeline_9", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1576_1.swf a1576_1_fla.Timeline_9 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1576_1", symbolKey: "a1576_1_fla.Timeline_9", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1577_1.swf a1577_1_fla.Timeline_6 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1577_1", symbolKey: "a1577_1_fla.Timeline_6", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1578_0.swf a1578_0_fla.Timeline_2 frame9: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1578_0", symbolKey: "a1578_0_fla.Timeline_2", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1578_0.swf a1578_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1578_0", symbolKey: "a1578_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1578_0.swf a1578_0_fla.Timeline_5 frame9: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1578_0", symbolKey: "a1578_0_fla.Timeline_5", frame: 9,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1578_0.swf a1578_0_fla.Timeline_5 frame20: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1578_0", symbolKey: "a1578_0_fla.Timeline_5", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1578_1.swf a1578_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1578_1", symbolKey: "a1578_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1579_1.swf a1579_1_fla.baizezhua_68 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1579_1", symbolKey: "a1579_1_fla.baizezhua_68", frame: 50,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_3 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_3", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_3 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_3", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_6 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_6", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_6 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_6", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_7 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_7", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1580_0.swf a1580_0_fla.Timeline_7 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1580_0", symbolKey: "a1580_0_fla.Timeline_7", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1580_1.swf a1580_1_fla.Timeline_8 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1580_1", symbolKey: "a1580_1_fla.Timeline_8", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1581_0.swf a1581_0_fla.Timeline_2 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1581_0", symbolKey: "a1581_0_fla.Timeline_2", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1581_0.swf a1581_0_fla.Timeline_2 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1581_0", symbolKey: "a1581_0_fla.Timeline_2", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1581_0.swf a1581_0_fla.Timeline_6 frame11: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1581_0", symbolKey: "a1581_0_fla.Timeline_6", frame: 11,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1581_0.swf a1581_0_fla.Timeline_6 frame20: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1581_0", symbolKey: "a1581_0_fla.Timeline_6", frame: 20,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1581_1.swf a1581_1_fla.Timeline_14 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1581_1", symbolKey: "a1581_1_fla.Timeline_14", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1583_0.swf Product1583 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1583_0", symbolKey: "Product1583", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1583_0.swf Product1583 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1583_0", symbolKey: "Product1583", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1583_1.swf Product1583 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1583_1", symbolKey: "Product1583", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1583_1.swf Product1583 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1583_1", symbolKey: "Product1583", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1583_1.swf a1583_1_fla.Timeline_52 frame16: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1583_1", symbolKey: "a1583_1_fla.Timeline_52", frame: 16,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1585_1.swf a1585_1_fla.panyang_zhua_45 frame51: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1585_1", symbolKey: "a1585_1_fla.panyang_zhua_45", frame: 51,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1586_1.swf a1586_1_fla.Timeline_39 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1586_1", symbolKey: "a1586_1_fla.Timeline_39", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_14 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_14", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_19 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_19", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_21 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_21", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_25 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_25", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_27 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_27", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_27 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_27", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_39 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_39", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_0.swf a1588_0_fla.Timeline_41 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_0", symbolKey: "a1588_0_fla.Timeline_41", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_21 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_21", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_28 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(1) OSetProp(visible) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_28", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",true)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_29 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_29", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_31 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_31", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_31 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_31", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_32 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_32", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_32 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_32", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_44 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_44", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_46 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_46", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_48 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(1) OSetProp(visible) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_48", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",true)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_53 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_53", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_56 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(1) OSetProp(visible) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_56", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("tf1",false), SetNestedVisible("tf2",false), SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",true)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_57 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_57", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_6 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_6", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_63 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_63", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_64 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_64", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_65 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_65", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1588_1.swf a1588_1_fla.Timeline_9 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1588_1", symbolKey: "a1588_1_fla.Timeline_9", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_14 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_14", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_19 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_19", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_21 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_21", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_25 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_25", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_27 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_27", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_27 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_27", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_39 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_39", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_0.swf a1589_0_fla.Timeline_41 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_0", symbolKey: "a1589_0_fla.Timeline_41", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_20 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_20", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_27 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_27", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_30 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_30", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_30 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_30", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_31 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_31", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_31 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_31", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_42 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_42", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_44 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_44", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_46 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_46", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_51 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_51", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_54 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_54", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("tf1",false), SetNestedVisible("tf2",false), SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_56 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_56", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_6 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_6", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_62 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_62", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_63 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_63", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_64 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_64", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1589_1.swf a1589_1_fla.Timeline_9 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1589_1", symbolKey: "a1589_1_fla.Timeline_9", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_15 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_15", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_20 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_20", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_22 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_22", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_26 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_26", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_29 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_29", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_29 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_29", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_40 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_40", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_0.swf a1590_0_fla.Timeline_42 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_0", symbolKey: "a1590_0_fla.Timeline_42", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_21 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_21", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_28 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_28", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_29 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_29", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_31 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_31", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_31 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_31", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_32 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_32", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_32 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_32", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_43 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_43", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_45 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_45", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_47 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_47", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_52 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_52", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_55 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_55", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("tf1",false), SetNestedVisible("tf2",false), SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_56 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_56", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_6 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_6", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_62 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_62", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_63 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_63", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_64 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_64", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1590_1.swf a1590_1_fla.Timeline_9 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1590_1", symbolKey: "a1590_1_fla.Timeline_9", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_10 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_10", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_15 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_15", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_17 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_17", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
		];
	}

	// ---- 分块 4/7（登记行 751-1000） ----
	private static function chunk4():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_22 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_22", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_24 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_24", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_24 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_24", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_25 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_25", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_25 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_25", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_36 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_36", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_0.swf a1591_0_fla.Timeline_38 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_0", symbolKey: "a1591_0_fla.Timeline_38", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_16 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_16", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_24 frame1: OThis OScope OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_24", frame: 1,
				actions: [SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_25 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_25", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_27 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_27", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_27 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_27", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_36 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_36", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_38 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_38", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_40 frame1: OThis OScope OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_40", frame: 1,
				actions: [SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_46 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_46", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_49 frame1: OThis OScope OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_49", frame: 1,
				actions: [SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_5 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_5", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_52 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_52", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_58 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_58", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_59 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_59", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_60 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_60", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1591_1.swf a1591_1_fla.Timeline_8 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1591_1", symbolKey: "a1591_1_fla.Timeline_8", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_14 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_14", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_19 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_19", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_21 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_21", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_25 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_25", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_27 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_27", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_27 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_27", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_39 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_39", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_0.swf a1592_0_fla.Timeline_41 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_0", symbolKey: "a1592_0_fla.Timeline_41", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_2 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_2", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_20 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_20", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_27 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_27", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_30 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_30", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_30 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_30", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_31 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_31", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_31 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_31", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_42 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_42", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_44 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_44", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_46 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_46", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_51 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_51", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_54 frame1: OThis OScope OGetLex(tou) OGetProp(flw) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(tf2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e2) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(e1) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(l) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_54", frame: 1,
				actions: [SetNestedVisible("flw",false), SetNestedVisible("tf1",false), SetNestedVisible("tf2",false), SetNestedVisible("e2",false), SetNestedVisible("e1",false), SetNestedVisible("l",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_56 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_56", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_6 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_6", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_62 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_62", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_63 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_63", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_64 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_64", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1592_1.swf _fla.Timeline_9 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1592_1", symbolKey: "_fla.Timeline_9", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1593_1.swf a1593_1_fla.Timeline_17 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1593_1", symbolKey: "a1593_1_fla.Timeline_17", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1598_1.swf a1598_1_fla.Timeline_26 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1598_1", symbolKey: "a1598_1_fla.Timeline_26", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1599_1.swf a1599_1_fla.Timeline_21 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1599_1", symbolKey: "a1599_1_fla.Timeline_21", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1600_1.swf a1600_1_fla.Timeline_29 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1600_1", symbolKey: "a1600_1_fla.Timeline_29", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1601_1.swf a1601_1_fla.Timeline_6 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1601_1", symbolKey: "a1601_1_fla.Timeline_6", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1602_1.swf a1602_1_fla.Timeline_18 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1602_1", symbolKey: "a1602_1_fla.Timeline_18", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1604_1.swf a1604_1_fla.Timeline_18 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1604_1", symbolKey: "a1604_1_fla.Timeline_18", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1605_1.swf a1605_1_fla.Timeline_17 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1605_1", symbolKey: "a1605_1_fla.Timeline_17", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1606_1.swf a1606_1_fla.Timeline_19 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1606_1", symbolKey: "a1606_1_fla.Timeline_19", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1607_1.swf a1607_1_fla.Timeline_22 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1607_1", symbolKey: "a1607_1_fla.Timeline_22", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_16 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_16", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_2 frame17: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_2", frame: 17,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_35 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_35", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_37 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_37", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_40 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_40", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_42 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_42", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_42 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_42", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_43 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_43", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_43 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_43", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_5 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_5", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_0.swf a1608_0__fla.Timeline_8 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_0", symbolKey: "a1608_0__fla.Timeline_8", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_26 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_26", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_28 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_28", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_28 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_28", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_29 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_29", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_29 frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_29", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_37 frame6: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_37", frame: 6,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_4 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_4", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_43 frame19: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_43", frame: 19,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_44 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_44", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_45 frame16: OThis OScope OFindPropStrict(gotoAndPlay) OInt(7) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_45", frame: 16,
				actions: [GotoAndPlayFrame(7)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_50 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_50", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_56 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_56", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_66 frame1: OThis OScope OGetLex(tou) OGetProp(l3) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(jm) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(hl) OInt(0) OSetProp(visible) OGetLex(tou) OGetProp(zui) OInt(1) OSetProp(visible) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_66", frame: 1,
				actions: [SetNestedVisible("l3",false), SetNestedVisible("jm",false), SetNestedVisible("hl",false), SetNestedVisible("zui",true)]
			},
			{
				// mc/farm/aswf/a1608_1.swf a1608_1__fla.Timeline_7 frame25: OThis OScope OFindPropStrict(gotoAndPlay) OInt(1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "a1608_1", symbolKey: "a1608_1__fla.Timeline_7", frame: 25,
				actions: [GotoAndPlayFrame(1)]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_12 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_12", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_12 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_12", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_2 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_2", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_24 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_24", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_24 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_24", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_7 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_7", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1609_0.swf a1609_0__fla.Timeline_7 frame12: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1609_0", symbolKey: "a1609_0__fla.Timeline_7", frame: 12,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1609_1.swf a1609_1__fla.Timeline_30 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1609_1", symbolKey: "a1609_1__fla.Timeline_30", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1611_1.swf a1611_1_fla.Timeline_17 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1611_1", symbolKey: "a1611_1_fla.Timeline_17", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1618_1.swf a1618_1_fla.Timeline_22 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1618_1", symbolKey: "a1618_1_fla.Timeline_22", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1619_1.swf a1619_1_fla.Timeline_41 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1619_1", symbolKey: "a1619_1_fla.Timeline_41", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1620_1.swf a1620_1_fla.Timeline_46 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1620_1", symbolKey: "a1620_1_fla.Timeline_46", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1621_1.swf a1621_1_fla.Timeline_36 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1621_1", symbolKey: "a1621_1_fla.Timeline_36", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1622_1.swf a1622_1_fla.Timeline_37 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1622_1", symbolKey: "a1622_1_fla.Timeline_37", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1623_1.swf a1623_1_fla.Timeline_29 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1623_1", symbolKey: "a1623_1_fla.Timeline_29", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1624_1.swf a1624_1_fla.Timeline_46 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1624_1", symbolKey: "a1624_1_fla.Timeline_46", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1625_1.swf a1625_1_fla.Timeline_21 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1625_1", symbolKey: "a1625_1_fla.Timeline_21", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1626_1.swf a1626_1_fla.Timeline_15 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1626_1", symbolKey: "a1626_1_fla.Timeline_15", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1627_0.swf Product1618 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1627_0", symbolKey: "Product1618", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1627_0.swf Product1618 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1627_0", symbolKey: "Product1618", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1627_1.swf Product1618 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1627_1", symbolKey: "Product1618", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1627_1.swf Product1618 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "a1627_1", symbolKey: "Product1618", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/aswf/a1627_1.swf a1627_1_fla.Timeline_75 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1627_1", symbolKey: "a1627_1_fla.Timeline_75", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_14 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_14", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_14 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_14", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1628_0.swf a1628_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1628_0", symbolKey: "a1628_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1628_1.swf a1628_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1628_1", symbolKey: "a1628_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_15 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_15", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_15 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_15", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1629_0.swf a1629_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1629_0", symbolKey: "a1629_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1629_1.swf a1629_1_fla.Timeline_23 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1629_1", symbolKey: "a1629_1_fla.Timeline_23", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_14 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_14", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_14 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_14", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1630_0.swf a1630_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1630_0", symbolKey: "a1630_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1630_1.swf a1630_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1630_1", symbolKey: "a1630_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_11 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_11", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_11 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_11", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1631_0.swf a1631_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1631_0", symbolKey: "a1631_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1631_1.swf a1631_1_fla.Timeline_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1631_1", symbolKey: "a1631_1_fla.Timeline_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_9 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_9", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1632_0.swf a1632_0_fla.Timeline_9 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1632_0", symbolKey: "a1632_0_fla.Timeline_9", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1632_1.swf a1632_1_fla.Timeline_27 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1632_1", symbolKey: "a1632_1_fla.Timeline_27", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_16 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_16", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_16 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_16", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_2 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_2", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_4 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_4", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_4 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_4", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1633_0.swf a1633_0_fla.Timeline_8 frame13: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1633_0", symbolKey: "a1633_0_fla.Timeline_8", frame: 13,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1633_1.swf a1633_1_fla.Timeline_22 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1633_1", symbolKey: "a1633_1_fla.Timeline_22", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1634_1.swf a1634_1_fla.e_39 frame28: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1634_1", symbolKey: "a1634_1_fla.e_39", frame: 28,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1636_1.swf a1636_1_fla.e_39 frame28: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1636_1", symbolKey: "a1636_1_fla.e_39", frame: 28,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1637_1.swf a1637_1_fla.e_40 frame28: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1637_1", symbolKey: "a1637_1_fla.e_40", frame: 28,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1639_1.swf a1639_1_fla.e_57 frame28: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1639_1", symbolKey: "a1639_1_fla.e_57", frame: 28,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_13 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_13", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_13 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_13", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_15 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_15", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_15 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_15", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_2 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_2", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_2 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_2", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_8 frame5: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("mov") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_8", frame: 5,
				actions: [DispatchEventOnParent("mov")]
			},
			{
				// mc/farm/aswf/a1640_0.swf a1640_0_fla.Timeline_8 frame14: OThis OScope OGetLex(parent) OFindPropStrict(Event) OStr("stop") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "a1640_0", symbolKey: "a1640_0_fla.Timeline_8", frame: 14,
				actions: [DispatchEventOnParent("stop")]
			},
			{
				// mc/farm/aswf/a1640_1.swf a1640_1_fla.Timeline_26 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1640_1", symbolKey: "a1640_1_fla.Timeline_26", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1641_1.swf a1641_1_fla.Timeline_12 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1641_1", symbolKey: "a1641_1_fla.Timeline_12", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1642_1.swf a1642_1_fla.Timeline_10 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1642_1", symbolKey: "a1642_1_fla.Timeline_10", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1643_1.swf a1643_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1643_1", symbolKey: "a1643_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1644_1.swf a1644_1_fla.Timeline_9 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1644_1", symbolKey: "a1644_1_fla.Timeline_9", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1645_1.swf a1645_1_fla.Timeline_13 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1645_1", symbolKey: "a1645_1_fla.Timeline_13", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1646_1.swf a1646_1_fla.Timeline_10 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1646_1", symbolKey: "a1646_1_fla.Timeline_10", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1647_1.swf a1647_1_fla.c_41 frame18: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1647_1", symbolKey: "a1647_1_fla.c_41", frame: 18,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1651_1.swf a1651_1_fla.c_41 frame18: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1651_1", symbolKey: "a1651_1_fla.c_41", frame: 18,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1657_1.swf a1657_1_fla.o_24 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1657_1", symbolKey: "a1657_1_fla.o_24", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1658_1.swf a1658_1_fla.o_24 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1658_1", symbolKey: "a1658_1_fla.o_24", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1660_1.swf a1660_1_fla.o_24 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1660_1", symbolKey: "a1660_1_fla.o_24", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1661_1.swf a1661_1_fla.o_24 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1661_1", symbolKey: "a1661_1_fla.o_24", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1662_1.swf a1662_1_fla.Timeline_37 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1662_1", symbolKey: "a1662_1_fla.Timeline_37", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1663_1.swf a1663_1_fla.Timeline_23 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1663_1", symbolKey: "a1663_1_fla.Timeline_23", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1664_1.swf a1664_1_fla.Timeline_36 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1664_1", symbolKey: "a1664_1_fla.Timeline_36", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1665_1.swf a1665_1_fla.Timeline_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1665_1", symbolKey: "a1665_1_fla.Timeline_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1666_1.swf a1666_1_fla.Timeline_36 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1666_1", symbolKey: "a1666_1_fla.Timeline_36", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1667_1.swf a1667_1_fla.Timeline_46 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1667_1", symbolKey: "a1667_1_fla.Timeline_46", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1668_1.swf a1668_1_fla.Timeline_29 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1668_1", symbolKey: "a1668_1_fla.Timeline_29", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1672_1.swf a1672_1_fla.00_20 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1672_1", symbolKey: "a1672_1_fla.00_20", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a1673_1.swf a1673_1_fla.2010_16 frame15: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a1673_1", symbolKey: "a1673_1_fla.2010_16", frame: 15,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a6293_1.swf a6293_1_fla.Timeline_10 frame13: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a6293_1", symbolKey: "a6293_1_fla.Timeline_10", frame: 13,
				actions: [Stop]
			},
			{
				// mc/farm/aswf/a6294_1.swf a6294_1_fla.mao_15 frame14: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "a6294_1", symbolKey: "a6294_1_fla.mao_15", frame: 14,
				actions: [Stop]
			},

			// ==== mc/farm/wild：野战素材族（#248 收编翻译的牧场壳/场景模块物料：weapon1-7 命中/结束上报、wildanimal 悬停帧位、wild_ui 气泡族）（55 行） ====
			{
				// mc/farm/wild/action.swf Action_Dog frame22: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Dog", frame: 22,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/action.swf Action_Dog frame55: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Dog", frame: 55,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/action.swf Action_Fight frame21: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Fight", frame: 21,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/action.swf Action_Fight frame45: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Fight", frame: 45,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/action.swf Action_Fight_2 frame38: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Fight_2", frame: 38,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/action.swf Action_Hunter frame32: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Hunter", frame: 32,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/action.swf Action_Hunter frame63: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "action", symbolKey: "Action_Hunter", frame: 63,
				actions: [Stop, DispatchEvent("end")]
			},

			// ==== mc/farm/hunter：猎人族（Pasturelands.hx:705 requestClass("Hunter_"+id)，h_10 空体不在此列）（1 行） ====
			{
				// mc/farm/hunter/h_2.swf h_2_fla.Timeline_196 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "h_2", symbolKey: "h_2_fla.Timeline_196", frame: 20,
				actions: [Stop]
			},

			// ==== mc/farm/intel：割草族（GrassCutter.hx:149-154 Grass_<userMCBg>，嵌套时间轴回跳循环）（6 行） ====
			{
				// mc/farm/intel/intel_134.swf Grass_134 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "intel_134", symbolKey: "Grass_134", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/intel/intel_134.swf intel_134_fla.Timeline_12 frame20: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "intel_134", symbolKey: "intel_134_fla.Timeline_12", frame: 20,
				actions: [Stop]
			},
			{
				// mc/farm/intel/intel_134.swf intel_134_fla.Timeline_3 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "intel_134", symbolKey: "intel_134_fla.Timeline_3", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/intel/intel_134.swf intel_134_fla.Timeline_3 frame82: OThis OScope OFindPropStrict(gotoAndPlay) OInt(2) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "intel_134", symbolKey: "intel_134_fla.Timeline_3", frame: 82,
				actions: [GotoAndPlayFrame(2)]
			},
			{
				// mc/farm/intel/intel_134.swf intel_134_fla.Timeline_4 frame80: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "intel_134", symbolKey: "intel_134_fla.Timeline_4", frame: 80,
				actions: [Stop]
			},
			{
				// mc/farm/intel/intel_134.swf intel_134_fla.Timeline_7 frame101: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "intel_134", symbolKey: "intel_134_fla.Timeline_7", frame: 101,
				actions: [Stop]
			},

			// ==== mc/farm/product：农产品族（ProductContainer.hx num setter + requestClass("Product"+id)：frame1 stop 防越帧空转、frame2 件数文本 p.num.text = "X" + num）（590 行） ====
			{
				// mc/farm/product/p1001.swf Product1001 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1001", symbolKey: "Product1001", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1001.swf Product1001 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1001", symbolKey: "Product1001", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1002.swf Product1002 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1002", symbolKey: "Product1002", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1002.swf Product1002 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1002", symbolKey: "Product1002", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1003.swf Product1003 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1003", symbolKey: "Product1003", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1003.swf Product1003 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1003", symbolKey: "Product1003", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1004.swf Product1004 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1004", symbolKey: "Product1004", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1004.swf Product1004 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1004", symbolKey: "Product1004", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1005.swf Product1005 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1005", symbolKey: "Product1005", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1005.swf Product1005 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1005", symbolKey: "Product1005", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1006.swf Product1006 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1006", symbolKey: "Product1006", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1006.swf Product1006 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1006", symbolKey: "Product1006", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1007.swf Product1007 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1007", symbolKey: "Product1007", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1007.swf Product1007 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1007", symbolKey: "Product1007", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1008.swf Product1008 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1008", symbolKey: "Product1008", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1008.swf Product1008 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1008", symbolKey: "Product1008", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1009.swf Product1009 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1009", symbolKey: "Product1009", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1009.swf Product1009 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1009", symbolKey: "Product1009", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1010.swf Product1010 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1010", symbolKey: "Product1010", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1010.swf Product1010 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1010", symbolKey: "Product1010", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1011.swf Product1011 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1011", symbolKey: "Product1011", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1011.swf Product1011 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1011", symbolKey: "Product1011", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1012.swf Product1012 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1012", symbolKey: "Product1012", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1012.swf Product1012 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1012", symbolKey: "Product1012", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1013.swf Product1013 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1013", symbolKey: "Product1013", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1013.swf Product1013 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1013", symbolKey: "Product1013", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1014.swf Product1014 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1014", symbolKey: "Product1014", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1014.swf Product1014 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1014", symbolKey: "Product1014", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1015.swf Product1015 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1015", symbolKey: "Product1015", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1015.swf Product1015 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1015", symbolKey: "Product1015", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1016.swf Product1016 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1016", symbolKey: "Product1016", frame: 1,
				actions: [Stop]
			},
		];
	}

	// ---- 分块 5/7（登记行 1001-1250） ----
	private static function chunk5():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/product/p1016.swf Product1016 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1016", symbolKey: "Product1016", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1017.swf Product1017 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1017", symbolKey: "Product1017", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1017.swf Product1017 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1017", symbolKey: "Product1017", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1018.swf Product1018 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1018", symbolKey: "Product1018", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1018.swf Product1018 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1018", symbolKey: "Product1018", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1019.swf Product1019 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1019", symbolKey: "Product1019", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1019.swf Product1019 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1019", symbolKey: "Product1019", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1020.swf Product1020 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1020", symbolKey: "Product1020", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1020.swf Product1020 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1020", symbolKey: "Product1020", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1021.swf Product1021 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1021", symbolKey: "Product1021", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1021.swf Product1021 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1021", symbolKey: "Product1021", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1022.swf Product1022 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1022", symbolKey: "Product1022", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1022.swf Product1022 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1022", symbolKey: "Product1022", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1023.swf Product1023 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1023", symbolKey: "Product1023", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1023.swf Product1023 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1023", symbolKey: "Product1023", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1024.swf Product1024 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1024", symbolKey: "Product1024", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1024.swf Product1024 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1024", symbolKey: "Product1024", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1026.swf Product1026 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1026", symbolKey: "Product1026", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1026.swf Product1026 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1026", symbolKey: "Product1026", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1027.swf Product1027 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1027", symbolKey: "Product1027", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1027.swf Product1027 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1027", symbolKey: "Product1027", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1028.swf Product1028 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1028", symbolKey: "Product1028", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1028.swf Product1028 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1028", symbolKey: "Product1028", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1029.swf Product1029 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1029", symbolKey: "Product1029", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1029.swf Product1029 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1029", symbolKey: "Product1029", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1030.swf Product1030 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1030", symbolKey: "Product1030", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1030.swf Product1030 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1030", symbolKey: "Product1030", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1031.swf Product1031 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1031", symbolKey: "Product1031", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1031.swf Product1031 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1031", symbolKey: "Product1031", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1032.swf Product1032 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1032", symbolKey: "Product1032", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1032.swf Product1032 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1032", symbolKey: "Product1032", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1033.swf Product1033 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1033", symbolKey: "Product1033", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1033.swf Product1033 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1033", symbolKey: "Product1033", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1034.swf Product1034 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1034", symbolKey: "Product1034", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1034.swf Product1034 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1034", symbolKey: "Product1034", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1035.swf Product1035 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1035", symbolKey: "Product1035", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1035.swf Product1035 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1035", symbolKey: "Product1035", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1036.swf Product1036 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1036", symbolKey: "Product1036", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1036.swf Product1036 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1036", symbolKey: "Product1036", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1037.swf Product1037 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1037", symbolKey: "Product1037", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1037.swf Product1037 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1037", symbolKey: "Product1037", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1038.swf Product1038 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1038", symbolKey: "Product1038", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1038.swf Product1038 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1038", symbolKey: "Product1038", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1039.swf Product1039 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1039", symbolKey: "Product1039", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1039.swf Product1039 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1039", symbolKey: "Product1039", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1040.swf Product1040 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1040", symbolKey: "Product1040", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1040.swf Product1040 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1040", symbolKey: "Product1040", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1041.swf Product1041 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1041", symbolKey: "Product1041", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1041.swf Product1041 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1041", symbolKey: "Product1041", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1042.swf Product1042 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1042", symbolKey: "Product1042", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1042.swf Product1042 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1042", symbolKey: "Product1042", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1043.swf Product1043 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1043", symbolKey: "Product1043", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1043.swf Product1043 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1043", symbolKey: "Product1043", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1044.swf Product1044 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1044", symbolKey: "Product1044", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1044.swf Product1044 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1044", symbolKey: "Product1044", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1045.swf Product1045 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1045", symbolKey: "Product1045", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1045.swf Product1045 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1045", symbolKey: "Product1045", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1046.swf Product1046 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1046", symbolKey: "Product1046", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1046.swf Product1046 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1046", symbolKey: "Product1046", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1047.swf Product1047 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1047", symbolKey: "Product1047", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1047.swf Product1047 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1047", symbolKey: "Product1047", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1048.swf Product1048 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1048", symbolKey: "Product1048", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1048.swf Product1048 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1048", symbolKey: "Product1048", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1049.swf Product1049 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1049", symbolKey: "Product1049", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1049.swf Product1049 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1049", symbolKey: "Product1049", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1050.swf Product1050 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1050", symbolKey: "Product1050", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1050.swf Product1050 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1050", symbolKey: "Product1050", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1051.swf Product1051 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1051", symbolKey: "Product1051", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1051.swf Product1051 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1051", symbolKey: "Product1051", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1052.swf Product1052 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1052", symbolKey: "Product1052", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1052.swf Product1052 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1052", symbolKey: "Product1052", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1053.swf Product1053 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1053", symbolKey: "Product1053", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1053.swf Product1053 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1053", symbolKey: "Product1053", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1055.swf Product1055 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1055", symbolKey: "Product1055", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1055.swf Product1055 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1055", symbolKey: "Product1055", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1056.swf Product1056 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1056", symbolKey: "Product1056", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1056.swf Product1056 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1056", symbolKey: "Product1056", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1057.swf Product1057 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1057", symbolKey: "Product1057", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1057.swf Product1057 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1057", symbolKey: "Product1057", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1058.swf Product1058 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1058", symbolKey: "Product1058", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1058.swf Product1058 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1058", symbolKey: "Product1058", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1059.swf Product1059 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1059", symbolKey: "Product1059", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1059.swf Product1059 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1059", symbolKey: "Product1059", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1060.swf Product1060 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1060", symbolKey: "Product1060", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1060.swf Product1060 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1060", symbolKey: "Product1060", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1061.swf Product1061 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1061", symbolKey: "Product1061", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1061.swf Product1061 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1061", symbolKey: "Product1061", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1062.swf Product1062 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1062", symbolKey: "Product1062", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1062.swf Product1062 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1062", symbolKey: "Product1062", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1063.swf Product1063 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1063", symbolKey: "Product1063", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1063.swf Product1063 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1063", symbolKey: "Product1063", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1065.swf Product1065 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1065", symbolKey: "Product1065", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1065.swf Product1065 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1065", symbolKey: "Product1065", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1067.swf Product1067 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1067", symbolKey: "Product1067", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1067.swf Product1067 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1067", symbolKey: "Product1067", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1068.swf Product1068 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1068", symbolKey: "Product1068", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1068.swf Product1068 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1068", symbolKey: "Product1068", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1069.swf Product1069 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1069", symbolKey: "Product1069", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1069.swf Product1069 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1069", symbolKey: "Product1069", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1070.swf Product1070 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1070", symbolKey: "Product1070", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1070.swf Product1070 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1070", symbolKey: "Product1070", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1072.swf Product1072 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1072", symbolKey: "Product1072", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1072.swf Product1072 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1072", symbolKey: "Product1072", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1073.swf Product1073 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1073", symbolKey: "Product1073", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1073.swf Product1073 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1073", symbolKey: "Product1073", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1074.swf Product1074 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1074", symbolKey: "Product1074", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1074.swf Product1074 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1074", symbolKey: "Product1074", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1075.swf Product1075 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1075", symbolKey: "Product1075", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1075.swf Product1075 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1075", symbolKey: "Product1075", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1076.swf Product1076 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1076", symbolKey: "Product1076", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1076.swf Product1076 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1076", symbolKey: "Product1076", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1077.swf Product1077 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1077", symbolKey: "Product1077", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1077.swf Product1077 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1077", symbolKey: "Product1077", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1078.swf Product1078 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1078", symbolKey: "Product1078", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1078.swf Product1078 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1078", symbolKey: "Product1078", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1080.swf Product1080 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1080", symbolKey: "Product1080", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1080.swf Product1080 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1080", symbolKey: "Product1080", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1082.swf Product1082 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1082", symbolKey: "Product1082", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1082.swf Product1082 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1082", symbolKey: "Product1082", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1083.swf Product1083 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1083", symbolKey: "Product1083", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1083.swf Product1083 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1083", symbolKey: "Product1083", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1084.swf Product1084 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1084", symbolKey: "Product1084", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1084.swf Product1084 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1084", symbolKey: "Product1084", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1085.swf Product1085 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1085", symbolKey: "Product1085", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1085.swf Product1085 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1085", symbolKey: "Product1085", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1086.swf Product1086 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1086", symbolKey: "Product1086", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1086.swf Product1086 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1086", symbolKey: "Product1086", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1087.swf Product1087 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1087", symbolKey: "Product1087", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1087.swf Product1087 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1087", symbolKey: "Product1087", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1088.swf Product1088 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1088", symbolKey: "Product1088", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1088.swf Product1088 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1088", symbolKey: "Product1088", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1089.swf Product1089 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1089", symbolKey: "Product1089", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1089.swf Product1089 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1089", symbolKey: "Product1089", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1091.swf Product1091 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1091", symbolKey: "Product1091", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1091.swf Product1091 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1091", symbolKey: "Product1091", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1096.swf Product1096 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1096", symbolKey: "Product1096", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1096.swf Product1096 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1096", symbolKey: "Product1096", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1097.swf Product1097 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1097", symbolKey: "Product1097", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1097.swf Product1097 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1097", symbolKey: "Product1097", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1098.swf Product1098 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1098", symbolKey: "Product1098", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1098.swf Product1098 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1098", symbolKey: "Product1098", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1100.swf Product1100 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1100", symbolKey: "Product1100", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1100.swf Product1100 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1100", symbolKey: "Product1100", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1101.swf Product1101 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1101", symbolKey: "Product1101", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1101.swf Product1101 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1101", symbolKey: "Product1101", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1102.swf Product1102 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1102", symbolKey: "Product1102", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1102.swf Product1102 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1102", symbolKey: "Product1102", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1103.swf Product1103 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1103", symbolKey: "Product1103", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1103.swf Product1103 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1103", symbolKey: "Product1103", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1104.swf Product1104 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1104", symbolKey: "Product1104", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1104.swf Product1104 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1104", symbolKey: "Product1104", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1105.swf Product1105 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1105", symbolKey: "Product1105", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1105.swf Product1105 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1105", symbolKey: "Product1105", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1106.swf Product1106 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1106", symbolKey: "Product1106", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1106.swf Product1106 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1106", symbolKey: "Product1106", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1107.swf Product1107 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1107", symbolKey: "Product1107", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1107.swf Product1107 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1107", symbolKey: "Product1107", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1108.swf Product1108 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1108", symbolKey: "Product1108", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1108.swf Product1108 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1108", symbolKey: "Product1108", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1109.swf Product1109 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1109", symbolKey: "Product1109", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1109.swf Product1109 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1109", symbolKey: "Product1109", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1110.swf Product1110 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1110", symbolKey: "Product1110", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1110.swf Product1110 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1110", symbolKey: "Product1110", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1111.swf Product1111 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1111", symbolKey: "Product1111", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1111.swf Product1111 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1111", symbolKey: "Product1111", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1112.swf Product1112 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1112", symbolKey: "Product1112", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1112.swf Product1112 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1112", symbolKey: "Product1112", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1113.swf Product1113 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1113", symbolKey: "Product1113", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1113.swf Product1113 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1113", symbolKey: "Product1113", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1114.swf Product1114 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1114", symbolKey: "Product1114", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1114.swf Product1114 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1114", symbolKey: "Product1114", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1115.swf Product1115 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1115", symbolKey: "Product1115", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1115.swf Product1115 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1115", symbolKey: "Product1115", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1116.swf Product1116 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1116", symbolKey: "Product1116", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1116.swf Product1116 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1116", symbolKey: "Product1116", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1117.swf Product1117 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1117", symbolKey: "Product1117", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1117.swf Product1117 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1117", symbolKey: "Product1117", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1118.swf Product1118 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1118", symbolKey: "Product1118", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1118.swf Product1118 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1118", symbolKey: "Product1118", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1119.swf Product1119 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1119", symbolKey: "Product1119", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1119.swf Product1119 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1119", symbolKey: "Product1119", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1120.swf Product1120 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1120", symbolKey: "Product1120", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1120.swf Product1120 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1120", symbolKey: "Product1120", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1121.swf Product1121 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1121", symbolKey: "Product1121", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1121.swf Product1121 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1121", symbolKey: "Product1121", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1122.swf Product1122 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1122", symbolKey: "Product1122", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1122.swf Product1122 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1122", symbolKey: "Product1122", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1123.swf Product1123 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1123", symbolKey: "Product1123", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1123.swf Product1123 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1123", symbolKey: "Product1123", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1124.swf Product1124 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1124", symbolKey: "Product1124", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1124.swf Product1124 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1124", symbolKey: "Product1124", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1125.swf Product1125 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1125", symbolKey: "Product1125", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1125.swf Product1125 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1125", symbolKey: "Product1125", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1126.swf Product1126 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1126", symbolKey: "Product1126", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1126.swf Product1126 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1126", symbolKey: "Product1126", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1127.swf Product1127 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1127", symbolKey: "Product1127", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1127.swf Product1127 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1127", symbolKey: "Product1127", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1128.swf Product1128 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1128", symbolKey: "Product1128", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1128.swf Product1128 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1128", symbolKey: "Product1128", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1130.swf Product1130 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1130", symbolKey: "Product1130", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1130.swf Product1130 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1130", symbolKey: "Product1130", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1131.swf Product1131 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1131", symbolKey: "Product1131", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1131.swf Product1131 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1131", symbolKey: "Product1131", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1132.swf Product1132 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1132", symbolKey: "Product1132", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1132.swf Product1132 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1132", symbolKey: "Product1132", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1133.swf Product1133 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1133", symbolKey: "Product1133", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1133.swf Product1133 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1133", symbolKey: "Product1133", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1134.swf Product1134 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1134", symbolKey: "Product1134", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1134.swf Product1134 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1134", symbolKey: "Product1134", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1136.swf Product1136 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1136", symbolKey: "Product1136", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1136.swf Product1136 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1136", symbolKey: "Product1136", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1137.swf Product1137 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1137", symbolKey: "Product1137", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1137.swf Product1137 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1137", symbolKey: "Product1137", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1138.swf Product1138 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1138", symbolKey: "Product1138", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1138.swf Product1138 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1138", symbolKey: "Product1138", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1139.swf Product1139 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1139", symbolKey: "Product1139", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1139.swf Product1139 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1139", symbolKey: "Product1139", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1140.swf Product1140 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1140", symbolKey: "Product1140", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1140.swf Product1140 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1140", symbolKey: "Product1140", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1142.swf Product1142 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1142", symbolKey: "Product1142", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1142.swf Product1142 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1142", symbolKey: "Product1142", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1143.swf Product1143 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1143", symbolKey: "Product1143", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1143.swf Product1143 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1143", symbolKey: "Product1143", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1144.swf Product1144 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1144", symbolKey: "Product1144", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1144.swf Product1144 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1144", symbolKey: "Product1144", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1145.swf Product1145 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1145", symbolKey: "Product1145", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1145.swf Product1145 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1145", symbolKey: "Product1145", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1149.swf Product1149 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1149", symbolKey: "Product1149", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1149.swf Product1149 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1149", symbolKey: "Product1149", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1150.swf Product1150 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1150", symbolKey: "Product1150", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1150.swf Product1150 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1150", symbolKey: "Product1150", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1152.swf Product1152 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1152", symbolKey: "Product1152", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1152.swf Product1152 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1152", symbolKey: "Product1152", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1153.swf Product1153 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1153", symbolKey: "Product1153", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1153.swf Product1153 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1153", symbolKey: "Product1153", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1159.swf Product1159 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1159", symbolKey: "Product1159", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1159.swf Product1159 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1159", symbolKey: "Product1159", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1160.swf Product1160 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1160", symbolKey: "Product1160", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1160.swf Product1160 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1160", symbolKey: "Product1160", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1161.swf Product1161 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1161", symbolKey: "Product1161", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1161.swf Product1161 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1161", symbolKey: "Product1161", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1162.swf Product1162 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1162", symbolKey: "Product1162", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1162.swf Product1162 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1162", symbolKey: "Product1162", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1163.swf Product1163 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1163", symbolKey: "Product1163", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1163.swf Product1163 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1163", symbolKey: "Product1163", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1164.swf Product1164 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1164", symbolKey: "Product1164", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1164.swf Product1164 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1164", symbolKey: "Product1164", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1165.swf Product1165 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1165", symbolKey: "Product1165", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1165.swf Product1165 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1165", symbolKey: "Product1165", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1166.swf Product1166 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1166", symbolKey: "Product1166", frame: 1,
				actions: [Stop]
			},
		];
	}

	// ---- 分块 6/7（登记行 1251-1500） ----
	private static function chunk6():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/product/p1166.swf Product1166 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1166", symbolKey: "Product1166", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1167.swf Product1167 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1167", symbolKey: "Product1167", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1167.swf Product1167 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1167", symbolKey: "Product1167", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1168.swf Product1168 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1168", symbolKey: "Product1168", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1168.swf Product1168 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1168", symbolKey: "Product1168", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1169.swf Product1169 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1169", symbolKey: "Product1169", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1169.swf Product1169 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1169", symbolKey: "Product1169", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1170.swf Product1170 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1170", symbolKey: "Product1170", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1170.swf Product1170 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1170", symbolKey: "Product1170", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1171.swf Product1171 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1171", symbolKey: "Product1171", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1171.swf Product1171 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1171", symbolKey: "Product1171", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1172.swf Product1172 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1172", symbolKey: "Product1172", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1172.swf Product1172 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1172", symbolKey: "Product1172", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1497.swf Product1497 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1497", symbolKey: "Product1497", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1497.swf Product1497 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1497", symbolKey: "Product1497", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1498.swf Product1498 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1498", symbolKey: "Product1498", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1498.swf Product1498 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1498", symbolKey: "Product1498", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1499.swf Product1499 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1499", symbolKey: "Product1499", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1499.swf Product1499 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1499", symbolKey: "Product1499", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1501.swf Product1501 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1501", symbolKey: "Product1501", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1501.swf Product1501 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1501", symbolKey: "Product1501", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1502.swf Product1502 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1502", symbolKey: "Product1502", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1502.swf Product1502 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1502", symbolKey: "Product1502", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1503.swf Product1503 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1503", symbolKey: "Product1503", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1503.swf Product1503 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1503", symbolKey: "Product1503", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1504.swf Product1504 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1504", symbolKey: "Product1504", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1504.swf Product1504 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1504", symbolKey: "Product1504", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1505.swf Product1505 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1505", symbolKey: "Product1505", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1505.swf Product1505 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1505", symbolKey: "Product1505", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1507.swf Product1507 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1507", symbolKey: "Product1507", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1507.swf Product1507 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1507", symbolKey: "Product1507", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1507.swf p1507_fla.LY_19 frame8: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1507", symbolKey: "p1507_fla.LY_19", frame: 8,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1508.swf Product1508 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1508", symbolKey: "Product1508", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1508.swf Product1508 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1508", symbolKey: "Product1508", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1509.swf Product1509 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1509", symbolKey: "Product1509", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1509.swf Product1509 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1509", symbolKey: "Product1509", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1510.swf Product1510 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1510", symbolKey: "Product1510", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1510.swf Product1510 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1510", symbolKey: "Product1510", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1511.swf Product1511 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1511", symbolKey: "Product1511", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1511.swf Product1511 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1511", symbolKey: "Product1511", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1512.swf Product1512 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1512", symbolKey: "Product1512", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1512.swf Product1512 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1512", symbolKey: "Product1512", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1512.swf p1512_fla.Timeline_10 frame1: OThis OScope OFindPropStrict(gotoAndPlay) OGetLex(Math) OGetLex(Math) OCallProp(random,0) OInt(70) OOther(OOp) OCallProp(floor,1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "p1512", symbolKey: "p1512_fla.Timeline_10", frame: 1,
				actions: [GotoAndPlayRandom(70)]
			},
			{
				// mc/farm/product/p1512.swf p1512_fla.Timeline_4 frame1: OThis OScope OFindPropStrict(gotoAndPlay) OGetLex(Math) OGetLex(Math) OCallProp(random,0) OInt(70) OOther(OOp) OCallProp(floor,1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "p1512", symbolKey: "p1512_fla.Timeline_4", frame: 1,
				actions: [GotoAndPlayRandom(70)]
			},
			{
				// mc/farm/product/p1513.swf Product1513 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1513", symbolKey: "Product1513", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1513.swf Product1513 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1513", symbolKey: "Product1513", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1514.swf Product1514 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1514", symbolKey: "Product1514", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1514.swf Product1514 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1514", symbolKey: "Product1514", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1515.swf Product1515 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1515", symbolKey: "Product1515", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1515.swf Product1515 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1515", symbolKey: "Product1515", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1516.swf Product1516 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1516", symbolKey: "Product1516", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1516.swf Product1516 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1516", symbolKey: "Product1516", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1517.swf Product1517 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1517", symbolKey: "Product1517", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1517.swf Product1517 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1517", symbolKey: "Product1517", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1518.swf Product1518 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1518", symbolKey: "Product1518", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1518.swf Product1518 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1518", symbolKey: "Product1518", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1519.swf Product1519 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1519", symbolKey: "Product1519", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1519.swf Product1519 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1519", symbolKey: "Product1519", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1520.swf Product1520 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1520", symbolKey: "Product1520", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1520.swf Product1520 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1520", symbolKey: "Product1520", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1521.swf Product1521 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1521", symbolKey: "Product1521", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1521.swf Product1521 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1521", symbolKey: "Product1521", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1522.swf Product1522 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1522", symbolKey: "Product1522", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1522.swf Product1522 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1522", symbolKey: "Product1522", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1523.swf Product1523 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1523", symbolKey: "Product1523", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1523.swf Product1523 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1523", symbolKey: "Product1523", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1524.swf Product1524 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1524", symbolKey: "Product1524", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1524.swf Product1524 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1524", symbolKey: "Product1524", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1525.swf Product1525 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1525", symbolKey: "Product1525", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1525.swf Product1525 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1525", symbolKey: "Product1525", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1526.swf Product1526 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1526", symbolKey: "Product1526", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1526.swf Product1526 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1526", symbolKey: "Product1526", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1527.swf Product1527 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1527", symbolKey: "Product1527", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1527.swf Product1527 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1527", symbolKey: "Product1527", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1527.swf p1527_fla.Timeline_5 frame1: OThis OScope OFindPropStrict(gotoAndPlay) OFindPropStrict(int) OGetLex(Math) OCallProp(random,0) OInt(70) OOther(OOp) OCallProp(int,1) OCallPropVoid(gotoAndPlay,1) ORetVoid
				libraryId: "p1527", symbolKey: "p1527_fla.Timeline_5", frame: 1,
				actions: [GotoAndPlayRandom(70)]
			},
			{
				// mc/farm/product/p1528.swf Product1528 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1528", symbolKey: "Product1528", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1528.swf Product1528 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1528", symbolKey: "Product1528", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1529.swf Product1529 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1529", symbolKey: "Product1529", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1529.swf Product1529 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1529", symbolKey: "Product1529", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1530.swf Product1530 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1530", symbolKey: "Product1530", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1530.swf Product1530 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1530", symbolKey: "Product1530", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1531.swf Product1531 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1531", symbolKey: "Product1531", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1531.swf Product1531 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1531", symbolKey: "Product1531", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1533.swf Product1533 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1533", symbolKey: "Product1533", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1533.swf Product1533 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1533", symbolKey: "Product1533", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1534.swf Product1534 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1534", symbolKey: "Product1534", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1534.swf Product1534 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1534", symbolKey: "Product1534", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1535.swf Product1535 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1535", symbolKey: "Product1535", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1535.swf Product1535 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1535", symbolKey: "Product1535", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1536.swf Product1536 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1536", symbolKey: "Product1536", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1536.swf Product1536 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1536", symbolKey: "Product1536", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1537.swf Product1537 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1537", symbolKey: "Product1537", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1537.swf Product1537 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1537", symbolKey: "Product1537", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1538.swf Product1538 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1538", symbolKey: "Product1538", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1538.swf Product1538 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1538", symbolKey: "Product1538", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1539.swf Product1539 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1539", symbolKey: "Product1539", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1539.swf Product1539 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1539", symbolKey: "Product1539", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1540.swf Product1540 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1540", symbolKey: "Product1540", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1540.swf Product1540 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1540", symbolKey: "Product1540", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1541.swf Product1541 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1541", symbolKey: "Product1541", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1541.swf Product1541 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1541", symbolKey: "Product1541", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1542.swf Product1542 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1542", symbolKey: "Product1542", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1542.swf Product1542 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1542", symbolKey: "Product1542", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1543.swf Product1543 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1543", symbolKey: "Product1543", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1543.swf Product1543 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1543", symbolKey: "Product1543", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1544.swf Product1544 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1544", symbolKey: "Product1544", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1544.swf Product1544 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1544", symbolKey: "Product1544", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1545.swf Product1545 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1545", symbolKey: "Product1545", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1545.swf Product1545 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1545", symbolKey: "Product1545", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1546.swf Product1546 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1546", symbolKey: "Product1546", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1546.swf Product1546 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1546", symbolKey: "Product1546", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1547.swf Product1547 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1547", symbolKey: "Product1547", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1547.swf Product1547 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1547", symbolKey: "Product1547", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1548.swf Product1548 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1548", symbolKey: "Product1548", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1548.swf Product1548 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1548", symbolKey: "Product1548", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1549.swf Product1549 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1549", symbolKey: "Product1549", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1549.swf Product1549 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1549", symbolKey: "Product1549", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1550.swf Product1550 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1550", symbolKey: "Product1550", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1550.swf Product1550 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1550", symbolKey: "Product1550", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1551.swf Product1551 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1551", symbolKey: "Product1551", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1551.swf Product1551 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1551", symbolKey: "Product1551", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1552.swf Product1552 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1552", symbolKey: "Product1552", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1552.swf Product1552 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1552", symbolKey: "Product1552", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1553.swf Product1553 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1553", symbolKey: "Product1553", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1553.swf Product1553 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1553", symbolKey: "Product1553", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1554.swf Product1554 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1554", symbolKey: "Product1554", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1554.swf Product1554 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1554", symbolKey: "Product1554", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1555.swf Product1555 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1555", symbolKey: "Product1555", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1555.swf Product1555 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1555", symbolKey: "Product1555", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1556.swf Product1556 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1556", symbolKey: "Product1556", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1556.swf Product1556 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1556", symbolKey: "Product1556", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1557.swf Product1557 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1557", symbolKey: "Product1557", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1557.swf Product1557 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1557", symbolKey: "Product1557", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1558.swf Product1558 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1558", symbolKey: "Product1558", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1558.swf Product1558 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1558", symbolKey: "Product1558", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1559.swf Product1559 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1559", symbolKey: "Product1559", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1559.swf Product1559 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1559", symbolKey: "Product1559", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1560.swf Product1560 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1560", symbolKey: "Product1560", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1560.swf Product1560 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1560", symbolKey: "Product1560", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1561.swf Product1561 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1561", symbolKey: "Product1561", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1561.swf Product1561 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1561", symbolKey: "Product1561", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1562.swf Product1563 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1562", symbolKey: "Product1563", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1562.swf Product1563 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1562", symbolKey: "Product1563", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1563.swf Product1563 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1563", symbolKey: "Product1563", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1563.swf Product1563 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1563", symbolKey: "Product1563", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1564.swf Product1564 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1564", symbolKey: "Product1564", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1564.swf Product1564 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1564", symbolKey: "Product1564", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1565.swf Product1565 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1565", symbolKey: "Product1565", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1565.swf Product1565 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1565", symbolKey: "Product1565", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1566.swf Product1566 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1566", symbolKey: "Product1566", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1566.swf Product1566 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1566", symbolKey: "Product1566", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1567.swf Product1567 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1567", symbolKey: "Product1567", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1567.swf Product1567 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1567", symbolKey: "Product1567", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1568.swf Product1568 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1568", symbolKey: "Product1568", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1568.swf Product1568 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1568", symbolKey: "Product1568", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1571.swf Product1571 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1571", symbolKey: "Product1571", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1571.swf Product1571 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1571", symbolKey: "Product1571", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1572.swf Product1572 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1572", symbolKey: "Product1572", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1572.swf Product1572 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1572", symbolKey: "Product1572", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1573.swf Product1573 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1573", symbolKey: "Product1573", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1573.swf Product1573 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1573", symbolKey: "Product1573", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1574.swf Product1574 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1574", symbolKey: "Product1574", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1574.swf Product1574 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1574", symbolKey: "Product1574", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1575.swf Product1575 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1575", symbolKey: "Product1575", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1575.swf Product1575 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1575", symbolKey: "Product1575", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1576.swf Product1576 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1576", symbolKey: "Product1576", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1576.swf Product1576 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1576", symbolKey: "Product1576", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1577.swf Product1577 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1577", symbolKey: "Product1577", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1577.swf Product1577 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1577", symbolKey: "Product1577", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1578.swf Product1578 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1578", symbolKey: "Product1578", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1578.swf Product1578 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1578", symbolKey: "Product1578", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1579.swf Product1579 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1579", symbolKey: "Product1579", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1579.swf Product1579 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1579", symbolKey: "Product1579", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1580.swf Product1580 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1580", symbolKey: "Product1580", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1580.swf Product1580 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1580", symbolKey: "Product1580", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1581.swf Product1581 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1581", symbolKey: "Product1581", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1581.swf Product1581 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1581", symbolKey: "Product1581", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1583.swf Product1583 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1583", symbolKey: "Product1583", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1583.swf Product1583 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1583", symbolKey: "Product1583", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1585.swf Product1585 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1585", symbolKey: "Product1585", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1585.swf Product1585 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1585", symbolKey: "Product1585", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1586.swf Product1586 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1586", symbolKey: "Product1586", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1586.swf Product1586 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1586", symbolKey: "Product1586", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1588.swf Product1588 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1588", symbolKey: "Product1588", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1588.swf Product1588 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1588", symbolKey: "Product1588", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1589.swf Product1589 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1589", symbolKey: "Product1589", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1589.swf Product1589 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1589", symbolKey: "Product1589", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1590.swf Product1590 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1590", symbolKey: "Product1590", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1590.swf Product1590 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1590", symbolKey: "Product1590", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1591.swf Product1591 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1591", symbolKey: "Product1591", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1591.swf Product1591 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1591", symbolKey: "Product1591", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1592.swf Product1592 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1592", symbolKey: "Product1592", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1592.swf Product1592 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1592", symbolKey: "Product1592", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1593.swf Product1593 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1593", symbolKey: "Product1593", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1593.swf Product1593 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1593", symbolKey: "Product1593", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1598.swf Product1598 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1598", symbolKey: "Product1598", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1598.swf Product1598 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1598", symbolKey: "Product1598", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1599.swf Product1599 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1599", symbolKey: "Product1599", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1599.swf Product1599 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1599", symbolKey: "Product1599", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1600.swf Product1600 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1600", symbolKey: "Product1600", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1600.swf Product1600 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1600", symbolKey: "Product1600", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1601.swf Product1601 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1601", symbolKey: "Product1601", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1601.swf Product1601 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1601", symbolKey: "Product1601", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1602.swf Product1602 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1602", symbolKey: "Product1602", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1602.swf Product1602 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1602", symbolKey: "Product1602", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1604.swf Product1604 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1604", symbolKey: "Product1604", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1604.swf Product1604 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1604", symbolKey: "Product1604", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1605.swf Product1605 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1605", symbolKey: "Product1605", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1605.swf Product1605 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1605", symbolKey: "Product1605", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1606.swf Product1606 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1606", symbolKey: "Product1606", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1606.swf Product1606 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1606", symbolKey: "Product1606", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1607.swf Product1607 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1607", symbolKey: "Product1607", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1607.swf Product1607 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1607", symbolKey: "Product1607", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1608.swf Product1608 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1608", symbolKey: "Product1608", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1608.swf Product1608 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1608", symbolKey: "Product1608", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1609.swf Product1609 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1609", symbolKey: "Product1609", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1609.swf Product1609 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1609", symbolKey: "Product1609", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1611.swf Product1611 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1611", symbolKey: "Product1611", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1611.swf Product1611 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1611", symbolKey: "Product1611", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1618.swf Product1618 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1618", symbolKey: "Product1618", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1618.swf Product1618 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1618", symbolKey: "Product1618", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1619.swf Product1619 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1619", symbolKey: "Product1619", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1619.swf Product1619 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1619", symbolKey: "Product1619", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1621.swf Product1621 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1621", symbolKey: "Product1621", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1621.swf Product1621 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1621", symbolKey: "Product1621", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1622.swf Product1622 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1622", symbolKey: "Product1622", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1622.swf Product1622 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1622", symbolKey: "Product1622", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1623.swf Product1623 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1623", symbolKey: "Product1623", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1623.swf Product1623 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1623", symbolKey: "Product1623", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1624.swf Product1624 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1624", symbolKey: "Product1624", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1624.swf Product1624 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1624", symbolKey: "Product1624", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1625.swf Product1625 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1625", symbolKey: "Product1625", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1625.swf Product1625 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1625", symbolKey: "Product1625", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1626.swf Product1626 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1626", symbolKey: "Product1626", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1626.swf Product1626 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1626", symbolKey: "Product1626", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1627.swf Product1627 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1627", symbolKey: "Product1627", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1627.swf Product1627 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1627", symbolKey: "Product1627", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1628.swf Product1628 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1628", symbolKey: "Product1628", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1628.swf Product1628 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1628", symbolKey: "Product1628", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1629.swf Product1629 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1629", symbolKey: "Product1629", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1629.swf Product1629 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1629", symbolKey: "Product1629", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1630.swf Product1630 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1630", symbolKey: "Product1630", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1630.swf Product1630 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1630", symbolKey: "Product1630", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1631.swf Product1631 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1631", symbolKey: "Product1631", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1631.swf Product1631 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1631", symbolKey: "Product1631", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1632.swf Product1632 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1632", symbolKey: "Product1632", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1632.swf Product1632 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1632", symbolKey: "Product1632", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1633.swf Product1633 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1633", symbolKey: "Product1633", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1633.swf Product1633 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1633", symbolKey: "Product1633", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1634.swf Product1634 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1634", symbolKey: "Product1634", frame: 1,
				actions: [Stop]
			},
		];
	}

	// ---- 分块 7/7（登记行 1501-1622） ----
	private static function chunk7():Array<FrameScriptEntry> {
		return [
			{
				// mc/farm/product/p1634.swf Product1634 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1634", symbolKey: "Product1634", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1636.swf Product1636 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1636", symbolKey: "Product1636", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1636.swf Product1636 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1636", symbolKey: "Product1636", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1637.swf Product1637 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1637", symbolKey: "Product1637", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1637.swf Product1637 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1637", symbolKey: "Product1637", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1639.swf Product1639 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1639", symbolKey: "Product1639", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1639.swf Product1639 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1639", symbolKey: "Product1639", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1640.swf Product1640 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1640", symbolKey: "Product1640", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1640.swf Product1640 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1640", symbolKey: "Product1640", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1641.swf Product1641 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1641", symbolKey: "Product1641", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1641.swf Product1641 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1641", symbolKey: "Product1641", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1642.swf Product1642 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1642", symbolKey: "Product1642", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1642.swf Product1642 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1642", symbolKey: "Product1642", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1643.swf Product1643 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1643", symbolKey: "Product1643", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1643.swf Product1643 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1643", symbolKey: "Product1643", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1644.swf Product1644 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1644", symbolKey: "Product1644", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1644.swf Product1644 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1644", symbolKey: "Product1644", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1645.swf Product1645 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1645", symbolKey: "Product1645", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1645.swf Product1645 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1645", symbolKey: "Product1645", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1646.swf Product1646 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1646", symbolKey: "Product1646", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1646.swf Product1646 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1646", symbolKey: "Product1646", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1647.swf Product1647 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1647", symbolKey: "Product1647", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1647.swf Product1647 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1647", symbolKey: "Product1647", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1651.swf Product1651 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1651", symbolKey: "Product1651", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1651.swf Product1651 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1651", symbolKey: "Product1651", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1657.swf Product1657 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1657", symbolKey: "Product1657", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1657.swf Product1657 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1657", symbolKey: "Product1657", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1658.swf Product1658 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1658", symbolKey: "Product1658", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1658.swf Product1658 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1658", symbolKey: "Product1658", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1660.swf Product1660 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1660", symbolKey: "Product1660", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1660.swf Product1660 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1660", symbolKey: "Product1660", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1661.swf Product1661 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1661", symbolKey: "Product1661", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1661.swf Product1661 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1661", symbolKey: "Product1661", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1662.swf Product1662 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1662", symbolKey: "Product1662", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1662.swf Product1662 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1662", symbolKey: "Product1662", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1663.swf Product1663 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1663", symbolKey: "Product1663", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1663.swf Product1663 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1663", symbolKey: "Product1663", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1664.swf Product1664 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1664", symbolKey: "Product1664", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1664.swf Product1664 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1664", symbolKey: "Product1664", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1665.swf Product1665 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1665", symbolKey: "Product1665", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1665.swf Product1665 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1665", symbolKey: "Product1665", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1666.swf Product1666 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1666", symbolKey: "Product1666", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1666.swf Product1666 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1666", symbolKey: "Product1666", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1667.swf Product1667 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1667", symbolKey: "Product1667", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1667.swf Product1667 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1667", symbolKey: "Product1667", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1668.swf Product1668 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1668", symbolKey: "Product1668", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1668.swf Product1668 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1668", symbolKey: "Product1668", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1672.swf Product1672 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1672", symbolKey: "Product1672", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1672.swf Product1672 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1672", symbolKey: "Product1672", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p1673.swf Product1673 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p1673", symbolKey: "Product1673", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p1673.swf Product1673 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p1673", symbolKey: "Product1673", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p6291.swf Product6291 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p6291", symbolKey: "Product6291", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p6291.swf Product6291 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p6291", symbolKey: "Product6291", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p6292.swf Product6292 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p6292", symbolKey: "Product6292", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p6292.swf Product6292 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p6292", symbolKey: "Product6292", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p6293.swf Product6293 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p6293", symbolKey: "Product6293", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p6293.swf Product6293 frame2: OThis OScope OGetLex(p) OGetProp(num) OStr("X") OGetLex(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p6293", symbolKey: "Product6293", frame: 2,
				actions: [ProductNumText]
			},
			{
				// mc/farm/product/p6294.swf Product6294 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "p6294", symbolKey: "Product6294", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/product/p6294.swf Product6294 frame2: OThis OScope OThis OGetProp(p) OGetProp(num) OStr("X") OThis OGetProp(num) OOther(OOp) OSetProp(text) ORetVoid
				libraryId: "p6294", symbolKey: "Product6294", frame: 2,
				actions: [ProductNumText]
			},

			// ==== mc/main/updateDen：研究院提示族（mc_main.php:112 updataDen/firstOpen，ResearchWin.hx:685）（11 行） ====
			{
				// mc/main/updateDen/updataDen_v_7.swf UpdataLevels frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "UpdataLevels", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf researchItem frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "researchItem", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf researching frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "researching", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_16 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_16", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_17 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_17", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_23 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_23", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_24 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_24", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_3 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_3", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_30 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_30", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.Timeline_32 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.Timeline_32", frame: 1,
				actions: [Stop]
			},
			{
				// mc/main/updateDen/updataDen_v_7.swf updataDen_fla.againMc_34 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "updataDen_v_7", symbolKey: "updataDen_fla.againMc_34", frame: 1,
				actions: [Stop]
			},

			// ==== mc/main：升级动画（AniScene.hx:62 getMaterial("Upgrade"+level)，收尾自报 complete）（4 行） ====
			{
				// mc/main/upgrade_v_1.swf Upgrade1 frame45: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "upgrade_v_1", symbolKey: "Upgrade1", frame: 45,
				actions: [Stop]
			},
			{
				// mc/main/upgrade_v_1.swf Upgrade1 frame114: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OGetLex(Event) OGetProp(COMPLETE) OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "upgrade_v_1", symbolKey: "Upgrade1", frame: 114,
				actions: [Stop, DispatchEvent("complete")]
			},
			{
				// mc/main/upgrade_v_1.swf Upgrade2 frame45: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "upgrade_v_1", symbolKey: "Upgrade2", frame: 45,
				actions: [Stop]
			},
			{
				// mc/main/upgrade_v_1.swf Upgrade2 frame114: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OGetLex(Event) OGetProp(COMPLETE) OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "upgrade_v_1", symbolKey: "Upgrade2", frame: 114,
				actions: [Stop, DispatchEvent("complete")]
			},

			// ==== mc/farm/wild：野战素材族（#248 收编翻译的牧场壳/场景模块物料：weapon1-7 命中/结束上报、wildanimal 悬停帧位、wild_ui 气泡族）（55 行） ====
			{
				// mc/farm/wild/weapon1.swf Action_Gun_1 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon1", symbolKey: "Action_Gun_1", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon1.swf Action_Gun_1 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon1", symbolKey: "Action_Gun_1", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon2.swf Action_Gun_2 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon2", symbolKey: "Action_Gun_2", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon2.swf Action_Gun_2 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon2", symbolKey: "Action_Gun_2", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon3.swf Action_Gun_3 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon3", symbolKey: "Action_Gun_3", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon3.swf Action_Gun_3 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon3", symbolKey: "Action_Gun_3", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon4.swf Action_Gun_4 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon4", symbolKey: "Action_Gun_4", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon4.swf Action_Gun_4 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon4", symbolKey: "Action_Gun_4", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon5.swf Action_Gun_5 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon5", symbolKey: "Action_Gun_5", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon5.swf Action_Gun_5 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon5", symbolKey: "Action_Gun_5", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon6.swf Action_Gun_6 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon6", symbolKey: "Action_Gun_6", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon6.swf Action_Gun_6 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon6", symbolKey: "Action_Gun_6", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/weapon7.swf Action_Gun_7 frame31: OThis OScope OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("hit") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon7", symbolKey: "Action_Gun_7", frame: 31,
				actions: [DispatchEvent("hit")]
			},
			{
				// mc/farm/wild/weapon7.swf Action_Gun_7 frame60: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OFindPropStrict(dispatchEvent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "weapon7", symbolKey: "Action_Gun_7", frame: 60,
				actions: [Stop, DispatchEvent("end")]
			},
			{
				// mc/farm/wild/wild_ui_scene_v_6.swf AddCrystal frame15: OThis OScope OGetLex(parent) OOther(OJump) OGetLex(parent) OThis OCallPropVoid(removeChild,1) ORetVoid
				libraryId: "wild_ui_scene_v_6", symbolKey: "AddCrystal", frame: 15,
				actions: [RemoveSelf]
			},
			{
				// mc/farm/wild/wild_ui_scene_v_6.swf CursorWildArrow frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_scene_v_6", symbolKey: "CursorWildArrow", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_scene_v_6.swf CursorWildArrow frame2: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_scene_v_6", symbolKey: "CursorWildArrow", frame: 2,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_scene_v_6.swf Wild_Cursor frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_scene_v_6", symbolKey: "Wild_Cursor", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf CursorShouHuoAll frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "CursorShouHuoAll", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf CursorWild frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "CursorWild", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf SellCrystalForm frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "SellCrystalForm", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf WildMaoPaoFlag frame1: OThis OScope OFindProp(talkInfo) OStr("") OInitProp(talkInfo) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "WildMaoPaoFlag", frame: 1,
				actions: [InitSelfProp("talkInfo","")]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf WildMaoPaoFlag frame24: OThis OScope OGetLex(infoTxt) OGetLex(talkInfo) OSetProp(text) OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "WildMaoPaoFlag", frame: 24,
				actions: [SetText("infoTxt","talkInfo"), Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf Wild_Animal_Back_txt frame120: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "Wild_Animal_Back_txt", frame: 120,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf Wild_Animal_Num_txt frame120: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "Wild_Animal_Num_txt", frame: 120,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf wild_ui_fla.Timeline_19 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "wild_ui_fla.Timeline_19", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wild_ui_v_10.swf wild_ui_fla.wildbtn2_17 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wild_ui_v_10", symbolKey: "wild_ui_fla.wildbtn2_17", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_1.swf wildanimal_1_fla.Timeline_2 frame49: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_1", symbolKey: "wildanimal_1_fla.Timeline_2", frame: 49,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_1.swf wildanimal_1_fla.Timeline_3 frame68: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_1", symbolKey: "wildanimal_1_fla.Timeline_3", frame: 68,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_1.swf wildanimal_1_fla.Timeline_5 frame42: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "wildanimal_1", symbolKey: "wildanimal_1_fla.Timeline_5", frame: 42,
				actions: [Stop, DispatchEventOnParent("end")]
			},
			{
				// mc/farm/wild/wildanimal_1.swf wildanimal_1_fla.stand1_6 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OThis OGetLex(MouseEvent) OGetProp(ROLL_OVER) OGetLex(onRollOver) OCallPropVoid(addEventListener,2) OThis OGetLex(MouseEvent) OGetProp(ROLL_OUT) OGetLex(onRollOut) OCallPropVoid(addEventListener,2) ORetVoid
				libraryId: "wildanimal_1", symbolKey: "wildanimal_1_fla.stand1_6", frame: 1,
				actions: [Stop, AddEventListener("rollOver",[GotoAndStop(2)]), AddEventListener("rollOut",[GotoAndStop(1)])]
			},
			{
				// mc/farm/wild/wildanimal_19.swf wildanimal_19_fla.beid_2 frame25: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_19", symbolKey: "wildanimal_19_fla.beid_2", frame: 25,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_19.swf wildanimal_19_fla.fsdfafeeee_7 frame26: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "wildanimal_19", symbolKey: "wildanimal_19_fla.fsdfafeeee_7", frame: 26,
				actions: [Stop, DispatchEventOnParent("end")]
			},
			{
				// mc/farm/wild/wildanimal_19.swf wildanimal_19_fla.stand1_11 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_19", symbolKey: "wildanimal_19_fla.stand1_11", frame: 1,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_19.swf wildanimal_19_fla.stand_20 frame24: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_19", symbolKey: "wildanimal_19_fla.stand_20", frame: 24,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_19.swf wildanimal_19_fla.xaasdasdaee_5 frame23: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_19", symbolKey: "wildanimal_19_fla.xaasdasdaee_5", frame: 23,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_2.swf wildanimal_2_fla.20_4 frame22: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_2", symbolKey: "wildanimal_2_fla.20_4", frame: 22,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_2.swf wildanimal_2_fla.4324225_2 frame19: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_2", symbolKey: "wildanimal_2_fla.4324225_2", frame: 19,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_2.swf wildanimal_2_fla.Timeline_6 frame34: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "wildanimal_2", symbolKey: "wildanimal_2_fla.Timeline_6", frame: 34,
				actions: [Stop, DispatchEventOnParent("end")]
			},
			{
				// mc/farm/wild/wildanimal_2.swf wildanimal_2_fla.Timeline_7 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OThis OGetLex(MouseEvent) OGetProp(ROLL_OVER) OGetLex(onRollOver) OCallPropVoid(addEventListener,2) OThis OGetLex(MouseEvent) OGetProp(ROLL_OUT) OGetLex(onRollOut) OCallPropVoid(addEventListener,2) ORetVoid
				libraryId: "wildanimal_2", symbolKey: "wildanimal_2_fla.Timeline_7", frame: 1,
				actions: [Stop, AddEventListener("rollOver",[GotoAndStop(2)]), AddEventListener("rollOut",[GotoAndStop(1)])]
			},
			{
				// mc/farm/wild/wildanimal_3.swf wildanimal_3_fla.fox_2 frame45: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_3", symbolKey: "wildanimal_3_fla.fox_2", frame: 45,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_3.swf wildanimal_3_fla.fox_3 frame25: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_3", symbolKey: "wildanimal_3_fla.fox_3", frame: 25,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_3.swf wildanimal_3_fla.fox_5 frame40: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "wildanimal_3", symbolKey: "wildanimal_3_fla.fox_5", frame: 40,
				actions: [Stop, DispatchEventOnParent("end")]
			},
			{
				// mc/farm/wild/wildanimal_3.swf wildanimal_3_fla.fox_6 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OThis OGetLex(MouseEvent) OGetProp(ROLL_OVER) OGetLex(onRollOver) OCallPropVoid(addEventListener,2) OThis OGetLex(MouseEvent) OGetProp(ROLL_OUT) OGetLex(onRollOut) OCallPropVoid(addEventListener,2) ORetVoid
				libraryId: "wildanimal_3", symbolKey: "wildanimal_3_fla.fox_6", frame: 1,
				actions: [Stop, AddEventListener("rollOver",[GotoAndStop(2)]), AddEventListener("rollOut",[GotoAndStop(1)])]
			},
			{
				// mc/farm/wild/wildanimal_4.swf wildanimal_4_fla.Timeline_3 frame35: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_4", symbolKey: "wildanimal_4_fla.Timeline_3", frame: 35,
				actions: [Stop]
			},
			{
				// mc/farm/wild/wildanimal_4.swf wildanimal_4_fla.Timeline_5 frame50: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OGetLex(parent) OOther(OJump) OGetLex(parent) OFindPropStrict(Event) OStr("end") OConstructProp(Event,1) OCallPropVoid(dispatchEvent,1) ORetVoid
				libraryId: "wildanimal_4", symbolKey: "wildanimal_4_fla.Timeline_5", frame: 50,
				actions: [Stop, DispatchEventOnParent("end")]
			},
			{
				// mc/farm/wild/wildanimal_4.swf wildanimal_4_fla.Timeline_6 frame1: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) OThis OGetLex(MouseEvent) OGetProp(ROLL_OVER) OGetLex(onRollOver) OCallPropVoid(addEventListener,2) OThis OGetLex(MouseEvent) OGetProp(ROLL_OUT) OGetLex(onRollOut) OCallPropVoid(addEventListener,2) ORetVoid
				libraryId: "wildanimal_4", symbolKey: "wildanimal_4_fla.Timeline_6", frame: 1,
				actions: [Stop, AddEventListener("rollOver",[GotoAndStop(2)]), AddEventListener("rollOut",[GotoAndStop(1)])]
			},
			{
				// mc/farm/wild/wildanimal_4.swf wildanimal_4_fla.wildAnimal_5_2 frame40: OThis OScope OFindPropStrict(stop) OCallPropVoid(stop,0) ORetVoid
				libraryId: "wildanimal_4", symbolKey: "wildanimal_4_fla.wildAnimal_5_2", frame: 40,
				actions: [Stop]
			},
		];
	}
}
