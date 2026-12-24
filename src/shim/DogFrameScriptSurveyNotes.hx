package shim;

// issue #353 看门狗素材帧脚本清查结论登记（产品树登记账，契约由
// test/shim/DogFrameScriptCompensationTest.hx 钉死）。为什么需要这层账：
// #301（PR #310）入库逐号狗 shim 时多帧狗 swf 的帧脚本清查没做——
// 生成器注释里那行「DogFrameAudit（FrameScriptAudit 克隆）58 件全量清查
// addFrameScript 登记 0 条（2026-12-22）」没有工件、没有 PR 记录，
// 「查过、无」与「没查」是两回事（issue #353【要做什么】原文）。本账是
// 清查结论的落点：58 件逐件一行 verdict，与权威数据
// test/fixtures/dog-frame-scripts.json（行内 addFrameScriptCount 出自
// FrameScriptAudit 同款链路的逐 op 提取）对账——漏行/ verdict 不符即红。
//
// write-tests 阶段本文件是空串 stub（ROW 全 ""）——按「stub 归树」规矩
// 放 src/（产品树，test/ append-only 放不得，#56 教训）；implement 原地
// 把 58 行 verdict 填进对应键即转绿。verdict 格式（对账判式在测试侧）：
// 「<清查结论>（addFrameScript 登记 <N> 条，<方法出处>）」，全族零登记
// 行的 N=0；未来重查发现实义脚本的行 N>0 且必须同步登记
// FrameScriptCompensation（门 4/门 5 联动，见测试类头）。
class DogFrameScriptSurveyNotes {
	// ==== b 档（场景矢量档，反射键 FDog<num>，DogRender.hx:62）====
	public static var FDOG1:String = "";
	public static var FDOG2:String = "";
	public static var FDOG3:String = "";
	public static var FDOG4:String = "";
	public static var FDOG5:String = "";
	public static var FDOG6:String = "";
	public static var FDOG7:String = "";
	public static var FDOG10:String = "";
	public static var FDOG12:String = "";
	public static var FDOG13:String = "";
	public static var FDOG14:String = "";
	public static var FDOG15:String = "";
	public static var FDOG16:String = "";
	public static var FDOG17:String = "";
	public static var FDOG18:String = "";
	public static var FDOG20:String = "";
	public static var FDOG22:String = "";
	public static var FDOG23:String = "";
	public static var FDOG90:String = "";
	public static var FDOG91:String = "";
	public static var FDOG92:String = "";
	public static var FDOG93:String = "";
	public static var FDOG94:String = "";
	public static var FDOG95:String = "";
	public static var FDOG96:String = "";
	public static var FDOG97:String = "";
	public static var FDOG98:String = "";
	public static var FDOG99:String = "";
	public static var FDOG100:String = "";

	// ==== s 档（小店立绘档，反射键 Dog<num>，MaterialProxy.hx:157）====
	public static var DOG1:String = "";
	public static var DOG2:String = "";
	public static var DOG3:String = "";
	public static var DOG4:String = "";
	public static var DOG5:String = "";
	public static var DOG6:String = "";
	public static var DOG7:String = "";
	public static var DOG10:String = "";
	public static var DOG12:String = "";
	public static var DOG13:String = "";
	public static var DOG14:String = "";
	public static var DOG15:String = "";
	public static var DOG16:String = "";
	public static var DOG17:String = "";
	public static var DOG18:String = "";
	public static var DOG20:String = "";
	public static var DOG22:String = "";
	public static var DOG23:String = "";
	public static var DOG90:String = "";
	public static var DOG91:String = "";
	public static var DOG92:String = "";
	public static var DOG93:String = "";
	public static var DOG94:String = "";
	public static var DOG95:String = "";
	public static var DOG96:String = "";
	public static var DOG97:String = "";
	public static var DOG98:String = "";
	public static var DOG99:String = "";
	public static var DOG100:String = "";
}
