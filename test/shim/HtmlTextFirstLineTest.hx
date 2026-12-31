package shim;

import com.qzone.qfa.model.AppData;
import common.GetCropID;
import entities.Seed;
import module.FarmApplication;
import module.shop.widgets.BuySeedWindow;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import utest.Assert;

/**
 * shim.HtmlTextFirstLine.applyToTextField 的契约钉板（issue #467，
 * write-tests 阶段，对 throw stub 失败——六用例都在 applyToTextField 的
 * throw 上红，implement 填实现后转绿；前提/对照断言对实现前后形态一致）。
 *
 * 被钉的行为（issue「要做什么/不能弄坏」节逐行）：
 * - 商店点「牧草」，购买窗详情（cropDetail）文字滚离第一行——openfl 给
 *   字段设置 htmlText 时把光标放到文末（TextField.hx:2602-2604 的
 *   __isHTML 分支；set_text 的 else 分支把光标归 0，:2606-2610——同一
 *   陷阱只在 HTML 字段上发生，这就是契约「内容是 HTML」的出处），此后
 *   每次重新排版收尾都重放 setSelection(:2388) → __updateScrollV
 *   (:2509 起) 把 scrollV 滚到光标所在行，文字总高超过字段高时首行被
 *   Canvas/DOM/Cairo 的 `group.lineIndex < scrollV - 1` 跳过条件整行跳过
 *   （CanvasTextField.hx:216；issue 现象：详情从「成熟时间：8 小时」
 *   开始，少了第一行「作物类型：一季作物」）。统一处理＝对不可选中、
 *   不可输入、无焦点、HTML 内容、光标不在 0 的文字框把光标归 0。
 * - 幂等无副作用：光标已是 0 就什么都不做，不发起会触发排版/渲染状态
 *   变化的调用（issue 原文「不要每帧触发重新排版」——接线候选是
 *   DeviceFontLink 的帧相位扫描，每帧重入必须稳态零成本）。判据按光标
 *   位、不按「文字是否超高」：查超高（numLines/maxScrollV/textHeight
 *   任一）都会强制 __updateLayout，帧扫描稳态里每帧置脏违背本条；
 *   caretIndex 是纯字段读，O(1) 无副作用。
 * - 不弄坏（issue 原文）：可输入的（caret 是真实打字位置）、正在选字的
 *   （非空选区）、代码主动设置了 scrollV 的（聊天/日志滚到最新一条——
 *   src 里四处 TextField.scrollV 写点全是裸 new TextField()，openfl 默认
 *   selectable=true，TextEngine.hx:130）、用户滚轮/滚动条滚过的长文本
 *   （不被拉回顶部）。selectable 是「被动伪滚动」与「代码主动滚动」的
 *   判别面：swf 侧说明字段 noSelect → selectable=false（swf.xml cid 572），
 *   代码建的滚动字段默认 selectable=true——eval 上两者其余形态全同，
 *   控制台对照用例靠它分出「须处理」与「不许碰」。
 *
 * 为什么必须按 swf 库真实实例化路径建字段（#136 lessons「eval 测滚动/
 * 溢出类陷阱必须复刻 swf 库实例化次序」条，否则陷阱在 eval 上永不现形）：
 * haxelib swf 3.4.0 AnimateDynamicTextSymbol.__createObject（:45 起）：
 * width/height（:53-54，bounds twips/20）→ multiline/wordWrap（:61-62）→
 * selectable（:71）→ defaultTextFormat（:160；size=fontHeight/20、
 * leading=Std.int(swf.xml leading/20)，:157）→ htmlText（:166）。bare
 * TextField（只设 multiline/wordWrap/htmlText）行高只有兜底 17px/行，
 * 牧草 8 行也塞得下 → __updateScrollV 早退 scrollV 恒 1，断言恒真照不到
 * 失败形态。本测试逐字复刻该次序；字体名不设——eval 无字体渲染，
 * TextEngine 走 :1085-1086 兜底度量（真机行高不同，见文末 android 面）。
 *
 * 字段几何字面量出处（legacy/decompiled/farmui_full_v_40/swf.xml
 * characterID 572 的 DefineEditTextTag，twips/20）：
 * - 宽 (3960−(−40))/20 = 200，再 +10：setData 在设置 htmlText 前做
 *   `cropDetail.width += 10`（src/module/shop/widgets/BuySeedWindow.hx:292，
 *   原版 BuySeedWindow.as 同句）→ 210；
 * - 高 (3720−(−40))/20 = 188（issue 原文「cropDetail 高 188」）；
 * - fontHeight="240" → size 12；leading="200" → 行距 10（issue 原文
 *   「行距 10」；swf 库 :157 同款除法）；
 * - noSelect="true" → selectable=false；readOnly="true" → type 保持
 *   DYNAMIC（不可输入）；multiline="true" wordWrap="true" html="true"。
 *
 * 内容出处：真 buildContent 直调（BuySeedWindowContentTest 同型——空实例
 * + 反射写 _data 绕开 setter 的素材/宿主链，@:access 直调真实现）。牧草
 * 载荷 = cropstype.php:42 牧草行 + nc_data.php:6058 的 "isFood":"1"（商店
 * 列表经 ShopModel.onGetSeedsInfo 的 getCropByID 合并落 _isFood，
 * ShopModel.hx:513-516——issue 现象节「牧草多一行特殊用途」的数据源）；
 * 白萝卜载荷 = cropstype.php:5 整行（无 isFood，nc_data.php:6020 白萝卜行
 * 同样没有——不出特殊用途行）。crops 表经 AppData 单例注入
 * （nc_data.php:6058/:6020 的 cropGrow 原样），teardown 置回 null 不带
 * 数据进其他 case。
 *
 * 行数账与 eval 实测（write-tests 阶段 --interp 探针，机制出处见上）：
 * openfl 把末尾 <br/> 的空行并进末行文本，牧草 8 内容行 → numLines 8
 * （issue 记 9 行的口径差即这空行；caret 81 落在 getLineIndexOfChar 返
 * -1 的「新段落」位，__updateScrollV :2521-2525 兜回末行）；行高 25 =
 * Math.ceil(12 + 12×0.185 + 10)（TextEngine.hx:1085-1086 兜底
 * ascent=size/descent=size×0.185 + :1091 ceil），textHeight = 8×25−10
 * = 190 > 188−4 溢出、scrollV 2、bottomScrollV 8——用户看到的正是 issue
 * 现象「从『成熟时间：8 小时』开始」（第 2 行起）；白萝卜 7 内容行 →
 * numLines 7、textHeight 7×25−10 = 165 ≤ 184 放得下（issue「白萝卜
 * 7 行放得下」）、caret 73。溢出与滚离首行的现象逐字重现，行数口径差不
 * 影响判据（scrollV > 1 前提对 8/9 行两口径同真）。
 *
 * 归 implement + 真机、不进单测的面（issue 验收节「合并后自动测试查看」）：
 * 运行时接线挂点（android DeviceFontLink 帧扫描 / html5 对应面——issue
 * 原文「具体接在哪由实现者决定」）、焦点分支（eval 字段无 stage，焦点
 * 判定恒空过）、android 真机行度量（DeviceFontLink 会按内容改写 range 的
 * __ascent/__descent，行高与 eval 兜底不同，但溢出与陷阱同在）、
 * 牧草/番茄/鱼苗购买窗的视觉验收。
 */
@:access(module.shop.widgets.BuySeedWindow)
@:access(openfl.text.TextField)
class HtmlTextFirstLineTest {
	public function new() {}

	// crops 表注入（BuySeedWindowContentTest.pinCrops 同款形态）；钉 牧草 40
	// 与 白萝卜 2 两行（nc_data.php:6058/:6020 的 cropGrow 原样，仅省略与
	// buildContent 无关的文案字段）
	private static function pinCrops():Void {
		GetCropID.theApp = new FarmApplication();
		AppData.gi().setData("crops", [
			{
				"id": 40,
				// nc_data.php:6058（id 40 牧草 cropGrow 整行逐字）
				"cropGrow": "7200,14400,21600,28800,28800,2000000000"
			},
			{
				"id": 2,
				// nc_data.php:6020（id 2 白萝卜 cropGrow 整行逐字）
				"cropGrow": "7200,14400,25200,36000,36000,2000000000"
			}
		]);
	}

	public function teardown():Void {
		// 单例数据不携带进其他 case（FarmLandsViewTest/LandItemRenderTest 以
		// 「无 crops 配置」为前提——BuySeedWindowContentTest.teardown 同款）
		AppData.gi().setData("crops", null);
	}

	// 牧草购买窗详情串（真实现直调；载荷出处见类头注）
	private static function grassHtml():String {
		var win:BuySeedWindow = Type.createEmptyInstance(BuySeedWindow);
		var seed:Seed = new Seed({
			cId: 40,
			cLevel: 0,
			cName: "牧草",
			cType: 1,
			cropExp: 10,
			expect: 150,
			growthCycle: 28800,
			maturingTime: 1,
			output: 25,
			price: 80,
			sale: 6,
			isFood: "1"
		});
		Reflect.setField(win, "_data", seed);
		return win.buildContent();
	}

	// 白萝卜购买窗详情串（真实现直调；cropstype.php:5 整行原样，无 isFood
	// → buildContent 不出特殊用途行）
	private static function radishHtml():String {
		var win:BuySeedWindow = Type.createEmptyInstance(BuySeedWindow);
		var seed:Seed = new Seed({
			cId: 2,
			cLevel: 0,
			cName: "白萝卜",
			cType: 1,
			cropExp: 15,
			expect: 272,
			growthCycle: 36000,
			maturingTime: 1,
			output: 16,
			price: 125,
			sale: 17
		});
		Reflect.setField(win, "_data", seed);
		return win.buildContent();
	}

	/**
	 * 按 swf 库真实实例化路径建 cropDetail 形态的字段（次序与字面量出处见
	 * 类头注）。selectable 参数：swf 形态传 false（noSelect），「裸 new
	 * TextField()」镜像（控制台/选字段族，openfl 默认 selectable=true，
	 * TextEngine.hx:130）传 true。
	 */
	private static function makeField(html:String, selectable:Bool):TextField {
		var tf = new TextField();
		tf.width = 210;
		tf.height = 188;
		tf.multiline = true;
		tf.wordWrap = true;
		tf.selectable = selectable;
		var fmt = new TextFormat();
		fmt.size = 12;
		fmt.leading = 10;
		tf.defaultTextFormat = fmt;
		tf.htmlText = html;
		return tf;
	}

	/**
	 * 判据本体（issue 测试节第一句）：188 高、内容超高的 HTML 文字框
	 * 处理后 scrollV == 1。前提断言是陷阱存在条件（对照锚点，对实现前后
	 * 形态一致；openfl 若改掉 htmlText 光标落文末的行为，前提先红、归零变
	 * 冗余须重审——FresherTaskScrollTest 的陷阱前提哨兵同款）。
	 */
	public function test_apply_grass_detail_stays_on_first_line():Void {
		pinCrops();
		var field = makeField(grassHtml(), false);
		// 首读 numLines 强制布局（scrollV getter 不触发布局，只回引擎现值
		// ——TextField.hx:3016；先读 numLines 让光标跟随滚动现形再读 scrollV，
		// FresherTaskScrollTest 同款次序）
		Assert.equals(8, field.numLines,
			"前提：牧草详情 8 行（7 内容行 + 特殊用途行；末尾 <br/> 的空行被 openfl 并进"
			+ "末行——issue 记 9 行的口径差见类头注；若 openfl 升级改变行数口径，本前提红＝重审陷阱算术）");
		Assert.equals(2, field.maxScrollV,
			"前提：文字超高（textHeight 190 > 188-4，TextEngine.hx:1085-1086 兜底行高 25×8 行"
			+ "末行 leading 不计）——issue 原文「牧草多一行特殊用途…就超了」的机器面");
		Assert.isTrue(field.scrollV > 1,
			"前提：陷阱现形——htmlText 置位把光标放到文末（TextField.hx:2602-2604），布局收尾"
			+ "重放 setSelection 把 scrollV 滚到光标行（:2388 → __updateScrollV :2509 起），"
			+ "首行整行被 lineIndex < scrollV-1 跳过（CanvasTextField.hx:216，issue 现象"
			+ "「从成熟时间开始」）");
		Assert.equals(8, field.bottomScrollV,
			"前提：可见带是第 2~8 行——第一行「作物类型：一季作物」整行在带外，即 issue 现象");
		Assert.isTrue(field.caretIndex > 0,
			"前提：光标在文末（TextField.hx:2602-2604 __isHTML 分支——Flash 无此行为，归零才是原版形态）");
		// 判据本体
		Assert.isTrue(HtmlTextFirstLine.applyToTextField(field),
			"牧草详情字段首次处理实际归了光标（返回 true——返回契约：是否本次归了光标）");
		Assert.equals(1, field.scrollV,
			"处理后 scrollV == 1：首行不被三后端跳过——issue 测试节原文「给一个 188 高、"
			+ "内容 9 行的 HTML 文字框，处理后 scrollV == 1」（光标归 0 经 __updateScrollV 的"
			+ "lineIndex+1 < scrollV 回落分支，TextField.hx:2527-2529）");
		Assert.equals(0, field.caretIndex,
			"光标归 0（滚动陷阱成因归零——#97 HelpGuideWiring.repairChild 同法）");
		Assert.equals(7, field.bottomScrollV,
			"处理后可见带回到第 1~7 行——第一行「作物类型：一季作物」进带（issue 验收："
			+ "详情从作物类型行开始）");
		// 二次布局稳定性：渲染帧每次 __updateLayout 收尾都重放 setSelection(caret)
		//（TextField.hx:2388）——光标不归 0 时首帧渲染自身就会把 scrollV 推走
		//（FresherTaskScrollTest.assertScrollInvariant 同款第四面）
		field.__layoutDirty = true;
		var forced:Int = field.numLines;
		Assert.equals(1, field.scrollV,
			"二次布局后 scrollV 仍 == 1（每次布局重放 setSelection(caret)，caret 已 0 → 维持顶部）");
		Assert.equals(7, field.bottomScrollV, "二次布局后可见带仍是第 1~7 行");
	}

	/**
	 * 对照锚（issue 现象节「白萝卜正常」）：内容放得下的字段从未被滚离
	 * 首行（__updateScrollV :2513-2517 的 textHeight <= height-4 早退），
	 * 处理后必须原样——scrollV 仍 1、内容不动，修复对正常字段不可见。
	 * 光标按契约仍归 0（判据按光标位不按「是否超高」：查超高要强制
	 * __updateLayout，帧扫描稳态每帧置脏，见类头注）——本用例同时钉死
	 * 「放得下的字段不被超高门排除」：若实现改成只处理超高字段，本用例
	 * 红；且未来内容加行（如多季作物的再次成熟）超框时同一字段会漏网。
	 * 白萝卜 7 行 = 作物类型/成熟时间 10 小时（cropGrow[4]=36000/3600，
	 * nc_data.php:6020）/预计产量 16/果实售价 17/预计收入 272/收获经验
	 * 15/种植等级 0（行序模板 BuySeedWindow.as:173-183；数值
	 * cropstype.php:5）；eval 实测 caret 73。
	 */
	public function test_apply_radish_control_field_that_fits_is_untouched_visibly():Void {
		pinCrops();
		var field = makeField(radishHtml(), false);
		Assert.equals(7, field.numLines,
			"前提：白萝卜详情 7 行、无特殊用途行（issue 现象节「白萝卜 7 行放得下」；"
			+ "cropstype.php:5 行无 isFood + nc_data.php:6020 行同样没有 → buildContent"
			+ " 的 _isFood==1 门不进）");
		Assert.equals(1, field.maxScrollV, "前提：放得下（textHeight 165 ≤ 184，__updateScrollV :2513-2517 早退）");
		Assert.equals(1, field.scrollV,
			"前提：从未滚离首行——这就是白萝卜正常的原因：与牧草的差别只有多一行特殊用途");
		Assert.isTrue(field.caretIndex > 0,
			"前提：光标同样落在文末（TextField.hx:2602-2604——HTML 字段一律中招，与超不超高无关）");
		Assert.isTrue(HtmlTextFirstLine.applyToTextField(field),
			"白萝卜字段同样实际归了光标（契约按光标位命中、不以「是否超高」为门——"
			+ "查超高需强制布局，帧扫描稳态不允许；见类头注）");
		Assert.equals(0, field.caretIndex, "光标归 0");
		Assert.equals(1, field.scrollV,
			"scrollV 仍 == 1：放得下的字段处理后无可见变化（issue「白萝卜正常」不被本修复弄坏）");
		Assert.equals(7, field.numLines, "内容未动（7 行原样）");
		field.__layoutDirty = true;
		var forced:Int = field.numLines;
		Assert.equals(1, field.scrollV,
			"强制重排后 scrollV 仍 == 1（归 0 的光标在放得下的字段上不产生滚动）");
	}

	/**
	 * 幂等 + 用户滚动不被拉回（issue「要能重复执行而没有副作用」「用户拖
	 * 滚动条滚过的长文本：不会被拉回顶部」两节）：光标已 0 的第二次处理
	 * 什么都不做（返回 false、不标记重排）；滚下去之后不被拉回顶部；窗口
	 * 重填（htmlText 重设）陷阱重新出生，必须再次归零。
	 */
	public function test_apply_repeat_is_noop_and_keeps_user_scroll():Void {
		pinCrops();
		var field = makeField(grassHtml(), false);
		var laidOut:Int = field.numLines;
		// 强制布局：伪滚动现形 + 字段进 clean 态（后续「不置脏」断言的前提——
		// 谁在 noop 路径置脏，从这里起谁现形）
		Assert.isTrue(field.scrollV > 1,
			"前提：布局后陷阱现形（TextField.hx:2604 光标落文末 → :2388 布局收尾重放 → "
			+ "__updateScrollV 滚到光标行）");
		Assert.isTrue(HtmlTextFirstLine.applyToTextField(field), "首次处理归了光标");
		Assert.equals(1, field.scrollV, "首次处理后停在第一行");
		Assert.isFalse(HtmlTextFirstLine.applyToTextField(field),
			"重复处理返回 false：光标已是 0 就什么都不做，不发起任何会触发排版/渲染"
			+ "状态变化的调用（issue 原文「不要每帧触发重新排版」——帧扫描接线的稳态零成本前提）");
		Assert.equals(0, field.caretIndex, "第二次处理后光标仍在 0（幂等，无叠加）");
		Assert.equals(1, field.scrollV, "第二次处理后 scrollV 仍 == 1（无副作用）");
		Assert.isFalse(field.__layoutDirty,
			"重复处理不再标记需要重排（issue 测试节原文「重复处理不再标记需要重排」）——"
			+ "noop 路径不得发起任何置脏调用；查超高类前置检查（numLines/maxScrollV/textHeight"
			+ " 都强制 __updateLayout）在这里同样现形");
		// 用户滚轮滚下去：openfl 对所有 TextField 无条件挂 MOUSE_WHEEL 监听
		//（TextField.hx:893），this_onMouseWheel 的门是 mouseWheelEnabled 非
		// selectable（:3534-3538，默认 true——noSelect 说明字段也响应滚轮）。
		// 直写 scrollV=2 是滚动后的等价终态（set_scrollV 自身会强制布局后落定，
		// :3021-3023）
		field.scrollV = 2;
		Assert.equals(2, field.scrollV, "前提：长文本被滚到第 2 行（maxScrollV == 2）");
		Assert.isFalse(HtmlTextFirstLine.applyToTextField(field),
			"滚过的字段再次处理仍什么都不做（光标已是 0）");
		Assert.equals(2, field.scrollV,
			"滚到第 2 行的长文本不被拉回顶部（issue 原文「用户拖滚动条滚过的长文本："
			+ "不会被拉回顶部」）——此处照出「无条件 setSelection(0,0)」的残缺实现");
		// 窗口重填（代码再次设置 htmlText——BuySeedWindow.setData 每次开窗都跑，
		// BuySeedWindow.hx:293）：陷阱随重设重新出生，必须再次归零
		field.htmlText = grassHtml();
		var forced:Int = field.numLines;
		Assert.isTrue(field.scrollV > 1,
			"htmlText 重设把光标放回文末（TextField.hx:2602-2604），布局后 scrollV 再次滚离 1"
			+ "——陷阱随重设重新出生（帧扫描必须每帧重查，不能一次性接线）");
		Assert.isTrue(HtmlTextFirstLine.applyToTextField(field), "重填后再次实际归了光标");
		Assert.equals(1, field.scrollV, "重填后再次停在第一行");
	}

	/**
	 * 可输入的文字框不动（issue「不能弄坏」节原文）：caret 是真实的打字
	 * 位置，归 0 会挪走用户光标。openfl 对 INPUT 字段还多排行（eval 实测
	 * numLines 9/maxScrollV 3，set_type 的 __useIntAdvances 整数步宽使行更宽）
	 * ——判据只钉「不变」，不钉值。
	 */
	public function test_apply_leaves_input_field_alone():Void {
		pinCrops();
		var field = makeField(grassHtml(), true);
		field.type = TextFieldType.INPUT;
		var forced:Int = field.numLines;
		var caretBefore:Int = field.caretIndex;
		var scrollBefore:Int = field.scrollV;
		Assert.isTrue(caretBefore > 0, "前提：可输入字段 htmlText 置位后光标同样落在文末");
		Assert.isTrue(scrollBefore > 1, "前提：可输入字段同样滚离首行（INPUT 布局行更多，滚得更深——非判据）");
		Assert.isFalse(HtmlTextFirstLine.applyToTextField(field),
			"可输入的文字框不动（issue 原文）——返回 false：没归光标");
		Assert.equals(caretBefore, field.caretIndex, "打字光标位置不变（归 0 会挪走用户输入位置）");
		Assert.equals(scrollBefore, field.scrollV, "滚动位置不变");
	}

	/**
	 * 代码主动设置了 scrollV 的字段保持原来的滚动位置（issue「不能弄坏」
	 * 节原文，例：聊天/日志滚到最新一条）。镜像 SimpleConsoleWindow 的字段
	 * 形态：裸 new TextField()（openfl 默认 selectable=true，TextEngine.hx
	 * :130）+ dataProvider 的置序「htmlText 赋值后紧跟 scrollV = maxScrollV」
	 *（SimpleConsoleWindow.as:72-76，src 逐句对应 SimpleConsoleWindow.hx
	 * :77-79）。真 700×200 控制台几何放得下本测试内容（探针实测 maxScrollV 1，
	 * 滚不滚都停 1、断言无牙），故复用 cropDetail 同款几何让「滚到底」可
	 * 断言；被测面是字段形态与置序（selectable=true + 代码置 scrollV），
	 * 与几何解耦。本用例与 INPUT/选字用例合力钉死判别面：该字段除
	 * selectable 外与牧草字段形态全同，不查 selectable 的实现在这里红。
	 */
	public function test_apply_keeps_code_scrolled_console_field():Void {
		pinCrops();
		var field = new TextField();
		field.width = 210;
		field.height = 188;
		field.multiline = true;
		field.wordWrap = true;
		var fmt = new TextFormat();
		fmt.size = 12;
		fmt.leading = 10;
		field.defaultTextFormat = fmt;
		field.htmlText = grassHtml();
		// SimpleConsoleWindow.as:72-76 的第二句（滚到最新一条）；set_scrollV
		// 强制布局后落定（:3021-3023）
		field.scrollV = field.maxScrollV;
		var scrollBefore:Int = field.scrollV;
		var caretBefore:Int = field.caretIndex;
		Assert.isTrue(scrollBefore > 1, "前提：代码把日志滚到了底部（maxScrollV == 2）");
		Assert.isTrue(field.selectable, "前提：镜像形态成立（裸 new TextField 默认可选——与 swf 说明字段的 noSelect 相对）");
		Assert.isTrue(caretBefore > 0, "前提：光标也在文末——若实现只查光标不查字段形态，正好漏网");
		Assert.isFalse(HtmlTextFirstLine.applyToTextField(field),
			"代码主动设置了 scrollV 的字段不动（issue 原文「保持原来的滚动位置」）");
		Assert.equals(scrollBefore, field.scrollV,
			"日志仍滚在最新一条（不被拉回顶部；归零光标会经 setSelection → __updateScrollV "
			+ "的回落分支把 scrollV 拉回 1）——此处照出「不查字段形态就归零」的残缺实现");
		Assert.equals(caretBefore, field.caretIndex, "光标也不动（整个字段没被碰）");
	}

	/**
	 * 正在选字的文字框不动（issue「不能弄坏」节原文）：非空选区是用户操作
	 * 状态，归 0 会清掉选区。模拟态：selectable 字段 setSelection(5, 20)。
	 */
	public function test_apply_keeps_selection_in_progress_field():Void {
		pinCrops();
		var field = makeField(grassHtml(), true);
		var forced:Int = field.numLines;
		field.setSelection(5, 20);
		Assert.equals(5, field.selectionBeginIndex, "前提：选区起点在 5（正在选字态）");
		Assert.equals(20, field.selectionEndIndex, "前提：选区终点在 20（非空选区）");
		Assert.isTrue(field.scrollV > 1, "前提：该字段也处在滚离首行的形态");
		Assert.isFalse(HtmlTextFirstLine.applyToTextField(field),
			"正在选字的文字框不动（issue 原文）——返回 false：没归光标");
		Assert.equals(5, field.selectionBeginIndex, "选区起点不变（归 0 会清掉用户选区）");
		Assert.equals(20, field.selectionEndIndex, "选区终点不变");
		Assert.equals(20, field.caretIndex, "选字光标不变");
		Assert.isTrue(field.scrollV > 1, "滚动位置不变（整个字段没被碰）");
	}
}
