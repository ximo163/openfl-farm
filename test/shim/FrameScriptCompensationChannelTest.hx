package shim;

import openfl.display.MovieClip;
import openfl.text.TextField;
import shim.FrameScriptCompensation.FrameScriptAction;
import utest.Assert;

/**
 * 补偿动作执行通道门（issue #249 implement，review-impl 驳回回归钉板）。
 * 与查表门（FrameScriptCompensationTest / PastureFrameScriptCompensationTest
 * ——只钉「登记了什么」）互补：本门驱动 run() 跑真登记行（entriesFor 取
 * 行跑 actions），钉「执行时走哪条通道」——查表数据全绿钉不住通道分裂，
 * 这正是驳回点从两轮 implement 全绿漏到 review-impl 才现形的原因。
 *
 * 【驳回点】InitSelfProp 写 ClipProps 侧表、SetText 只读 As3.childOf
 * （实例字段/具名子件）——wild_ui_v_10 WildMaoPaoFlag 的 frame1→frame24
 * talkInfo 链永远接不上，frame24 印字面 "null" 而不是气泡文本。
 * 原版 frameN 体的 this.<prop> 是**一条**属性；端口里它的宿主通道按符号
 * 分流：有 Haxe 镜像类 → 声明字段（farmui_full MaoPaoFlag →
 * src/MaoPaoFlag.hx:18，消费方写真字段：LandTalkTip.hx:65 的
 * Reflect.setField 同形）；纯素材剪辑 → ClipProps 侧表（消费方写面：
 * wild/com/shell/stage/FarmStage.hx:205，原文 ToolScene_v_24/scripts/wild/
 * com/Shell/stage/FarmStage.as:179 `this._mpFlag.talkInfo = "点我进入pk场"`）。
 * SetText 侧先查侧表键在则读侧表、缺则回 childOf——两通道按端口纪律互斥
 * （有真声明字段时不用侧表，GrassCutter.hx:41 PORT-NOTE），任一实例只有
 * 一条真通道：farm 分支必须原样保住（第三个用例），wild 两用例钉驳回场景。
 *
 * 期望值出处：wild 两行的登记数据钉在
 * test/fixtures/pasture-frame-scripts.json（cite = 部署 swf DoABC 字节码
 * op 流原文），farm 行钉在 FrameScriptCompensationTest（MaoPaoFlag.as:17/
 * :24-28）；文本探针值（气泡文本内容本身）是通道行为的载体、不来自 legacy
 * ——断言在通道，不在内容。
 *
 * 显示件在 eval 上构造不渲染（HunterInfoTest 先例，时间轴具名子件的
 * eval 等价物＝name 命名的 TextField 假面，test/Animalnfo.hx 同款）；
 * Stop 在无 Timeline 剪辑上 null 安全静默（openfl 9.5.2 MovieClip.stop()
 * 有 __timeline 判空）。
 */
class FrameScriptCompensationChannelTest {
	public function new() {}

	// 取 (libraryId, symbolKey) 在 frame 的唯一登记行，返回其动作序；
	// 行缺失即红（本门同时背「执行数据存在」的弱断言，主断言仍是通道值）
	function rowActions(libraryId:String, symbolKey:String, frame:Int):Array<FrameScriptAction> {
		var rows = [for (e in FrameScriptCompensation.entriesFor(libraryId, symbolKey)) if (e.frame == frame) e];
		Assert.equals(1, rows.length, '$libraryId:$symbolKey frame$frame 有唯一登记');
		return rows[0].actions;
	}

	// 素材剪辑宿主（无镜像类的纯 MovieClip）+ 具名 infoTxt 文本件——
	// wild_ui_v_10 WildMaoPaoFlag 的 eval 等价形态（infoTxt 在真身里是
	// 时间轴 PlaceObject 具名子件，childOf 的 getChildByName 通道命中）
	function makeFlag():MovieClip {
		var flag = new MovieClip();
		var infoTxt = new TextField();
		infoTxt.name = "infoTxt";
		flag.addChild(infoTxt);
		return flag;
	}

	function infoTxtOf(flag:MovieClip):TextField {
		return cast(As3.childOf(flag, "infoTxt"), TextField);
	}

	public function test_wild_flag_frame1_to_frame24_round_trips() {
		// fixture cite：frame1 OThis OScope OFindProp(talkInfo) OStr("")
		// OInitProp(talkInfo) ORetVoid；frame24 OThis OScope OGetLex(infoTxt)
		// OGetLex(talkInfo) OSetProp(text) + stop（
		// test/fixtures/pasture-frame-scripts.json WildMaoPaoFlag 两行）。
		// 驳回场景：读通道不查侧表时 frame24 拿回 null、印字面 "null"
		// 而不是 frame1 置的空串
		var flag = makeFlag();
		FrameScriptCompensation.run(rowActions("wild_ui_v_10", "WildMaoPaoFlag", 1), flag);
		FrameScriptCompensation.run(rowActions("wild_ui_v_10", "WildMaoPaoFlag", 24), flag);
		Assert.equals("", infoTxtOf(flag).text, "frame1 置的空串经 frame24 印回（不是 \"null\"）");
	}

	public function test_wild_flag_consumer_write_reaches_frame24() {
		// 消费方写面：FarmStage.hx:205 ClipProps.set 同形（原文
		// ToolScene_v_24/scripts/wild/com/Shell/stage/FarmStage.as:179 的
		// 动态属性写——素材剪辑无镜像类，端口落侧表）。播放序同原版：
		// 挂旗进帧 1 置空串 → 消费方覆写 → gotoAndPlay(2) …… 进帧 24 印
		var flag = makeFlag();
		FrameScriptCompensation.run(rowActions("wild_ui_v_10", "WildMaoPaoFlag", 1), flag);
		ClipProps.set(flag, "talkInfo", "点我进入pk场");
		FrameScriptCompensation.run(rowActions("wild_ui_v_10", "WildMaoPaoFlag", 24), flag);
		Assert.equals("点我进入pk场", infoTxtOf(flag).text, "消费方的侧表写经 frame24 印回");
	}

	public function test_farm_flag_declared_field_channel_still_reads() {
		// farmui_full_v_40 MaoPaoFlag frame24（MaoPaoFlag.as:24-28
		// infoTxt.text = talkInfo; stop()）：talkInfo 是 ABC FVar 声明字段
		// → src/MaoPaoFlag.hx:18 镜像，消费方写真字段（LandTalkTip.hx:65
		// Reflect.setField 同形，此处照抄）。侧表优先序不得破坏该分支：
		// 本实例无人 ClipProps.set，SetText 必须落回 childOf 的声明字段
		var flag = new MaoPaoFlag(); // eval 无库：SymbolClass.bind 留痕不抛（SymbolClass.hx eval 分支）
		var infoTxt = new TextField();
		infoTxt.name = "infoTxt";
		flag.addChild(infoTxt);
		Reflect.setField(flag, "talkInfo", "气泡文本探针");
		FrameScriptCompensation.run(rowActions("farmui_full_v_40", "MaoPaoFlag", 24), flag);
		Assert.equals("气泡文本探针", cast(As3.childOf(flag, "infoTxt"), TextField).text,
			"声明字段经 SetText 原样印上（farm 分支不被侧表优先破坏）");
	}
}
