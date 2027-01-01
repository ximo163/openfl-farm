package shim;

/**
 * 设备字体链接回退的行度量模型——纯中文 Verdana 文本按原版宋体行度量排版
 * （issue #290：真机窗口标题靠下，TaskOverWindow「完成任务」在标题栏里偏下
 * 约 2~3 逻辑像素）的平台差异胶水。为什么在 shim：翻译层逐字正确
 * （BaseWindow.hx:40 titleDefautFormat Verdana 16 粗体、:61-62 panelTitle.y=3
 * 与 BaseWindow.as:42-58 逐字一致，qui Label/Panel 同——不能改翻译类），
 * 偏差来自 Windows Flash Player 的设备字体**字体链接**（font linking）语义
 * 在 openfl 没有对应物。
 *
 * 模型（// issue #290 归因假设，implement 的定量核验若否定它则按实测重估）：
 * 中文 Windows 上 Flash 渲染设备字体 Verdana 的文本时，Verdana 不覆盖的字形
 * （CJK 汉字/全角/标点）经 GDI 字体链接回退到宋体（SimSun），**行度量也用
 * 回退字体自己的**（SimSun ascent 0.859375em，redUpBanner_v_2/swf.xml:2113
 * DefineFont3），而不是 Verdana 的 1.005859375em（farmui_full_v_40/
 * swf.xml:33695）。证据链（issue 原文）：
 * - #137 遗留矛盾「按 Verdana 度量算原版按钮文字偏上 1.78px」在本模型下
 *   消解：(1.005859375−0.859375)×12 = 1.7578125 ≈ 1.78（差 0.02px）——
 *   按钮文字「接受」是纯中文，原版用的一直是宋体行度量；
 *   ui 残差解释（uitools.md 设备字体度量补偿节）由本单替换。
 * - 同一差值在 16px 标题上是 2.34375px，与真机截图目测「低约 2~3 逻辑
 *   像素」吻合。
 *
 * 判定规则（本类纯逻辑的全部语义）：
 * - needsCjkFallback(code)：码位是否落在「Verdana 未覆盖、回退宋体」的
 *   BMP 区块——CJK 符号与标点 U+3000-303F、扩展 A U+3400-4DBF、统一表意
 *   文字 U+4E00-9FFF、兼容表意 U+F900-FAFF、全角/半角形式 U+FF00-FFEF。
 *   中文弯引号“”(U+201C/201D)、破折号—(U+2014)、省略号…(U+2026)、间隔号
 *   ·(U+00B7) **不在**回退集——Verdana（WGL4 字符集）自带这些字形，字体
 *   链接只对缺字形发生；它们参与行内即按 Verdana 度量计入混排。假名/谚文
 *   /注音/彝文/astral 增补平面不在模型内（游戏 2009 年中文文本实际不出现；
 *   保守落入「Verdana 覆盖」侧＝维持 #137 修复后现状，不比修复前更差）。
 * - 文本分类（对一段文本逐码位扫）：不含任何回退码位 → 主字体度量
 *   （latin/empty）；除换行符外的**全部**码位都是回退码位 → 宋体度量
 *   （pure-cjk）；两者皆有 → 混排，ascent/descent 按分量取大（// issue #290
 *   「中英混排一行时按行内各字体 ascent 取大——与 Flash 行盒语义一致」）。
 *   换行 \n/\r 是行分隔符不属于任何行的字形，分类时**忽略**（中性）——
 *   否则纯中文多行 range 会被换行符拖进混排侧（裁决登记：issue 未规定
 *   多行 range，此系按「每行都是纯中文 → 每行都该是宋体度量」的近似方向
 *   选取）；空格/制表符是 Verdana 真实字形（有 advance、参与行盒），照常
 *   计入混排证据。
 * - 主字体自身覆盖 CJK 的（SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei/黑体——
 *   仓内 DefineFont3 嵌了汉字的族）不适用回退：纯中文也按主字体自己的
 *   度量（lineMetricsForFace 内判定，lineMetrics 不含此逻辑）。
 *
 * 通道约束（为什么修复只能走格式通道）：别名通道（DeviceFonts.aliasOf）
 * 按**字体名全局**覆盖 ascender/descender，无法按内容分派——同一个
 * 「Verdana」别名既要给拉丁文本 1.005859375em 又要给中文文本 0.859375em，
 * 别名通道做不到；拉丁侧已由 #137 别名覆盖修对，本模型是格式通道
 * （DeviceFontMetrics.applyToTextField 按 range 内容选行）在其之上的按
 * 内容修正层。运行时接线选了帧相位显示树扫描（install()，挂钩点选型
 * 的完整取舍登记在该方法头注）：qui Label/Button 无 shim 挂钩点、
 * openfl/hxcpp 层无换装口，帧广播段是「突变之后、渲染之前」唯一全口径
 * 插入点。
 *
 * html5/eval 不介入：#137 实测两目标走兜底 ascent=size，偏差肉眼不可辨；
 * issue 明示本单只修 Android。真机字形光栅化残差（NotoSansCJK 的 CJK 字形
 * 笔画重心与宋体不同）属容器内不可验证面，归所有者真机验收。
 */
class DeviceFontLink {
	/**
	 * 码位是否落在「Verdana 未覆盖、回退宋体」的区块（区块表与排除理由见
	 * 类头）。入参是 UTF-16 码元值（String.charCodeAt 的形状）；代理对码元
	 * 不在五个 BMP 区块内 → false（astral 不在模型内，见类头）。
	 */
	public static function needsCjkFallback(code:Int):Bool {
		return (code >= 0x3000 && code <= 0x303F) || (code >= 0x3400 && code <= 0x4DBF) || (code >= 0x4E00 && code <= 0x9FFF) || (code >= 0xF900 && code <= 0xFAFF) || (code >= 0xFF00 && code <= 0xFFEF);
	}

	/**
	 * 按内容选行度量（判定核）。text 为 null 或空串 → null（无内容不作度量
	 * 决定，调用侧不写入）；primary 为 null → null。否则：
	 * - 无回退码位 → 主字体度量原样（em 比值不变）；
	 * - 除换行符外全是回退码位 → 宋体度量（ascentEm 0.859375/descentEm
	 *   0.140625，出处 redUpBanner_v_2/swf.xml:2113，经 DeviceFontMetrics
	 *   .flashMetrics("SimSun") 取表、本类不复制数值）；
	 * - 混排 → ascent/descent 按分量取大（max(primary, simsun) 逐分量）。
	 * 换行/回车中性（不计入任一侧证据），规则细节见类头。
	 */
	public static function lineMetrics(text:String, primary:{ascentEm:Float, descentEm:Float}):Null<{ascentEm:Float, descentEm:Float}> {
		if (text == null || text.length == 0 || primary == null) {
			return null;
		}
		var hasFallback = false;
		var hasPrimary = false;
		for (i in 0...text.length) {
			// cpp 上 Null<Int> 免 cast 入 Int 编译绿（typer 精确边界见 lessons
			// #137 条），运行时危险在越界下标——循环界内 charCodeAt 恒非 null，
			// 显式判 null 既防 cpp 裸 null 参与算术也满足 eval 精确语义
			var c:Null<Int> = text.charCodeAt(i);
			if (c == null) {
				continue;
			}
			// 换行/回车是行分隔符不属于任何行的字形，分类中性（见类头）
			if (c == 0x0A || c == 0x0D) {
				continue;
			}
			if (needsCjkFallback(c)) {
				hasFallback = true;
			} else {
				hasPrimary = true;
			}
		}
		if (!hasFallback) {
			// 无回退码位（含全中性：纯换行文本）→ 主字体度量原样
			return {ascentEm: primary.ascentEm, descentEm: primary.descentEm};
		}
		var simsun = DeviceFontMetrics.flashMetrics("SimSun");
		if (simsun == null) {
			// 表纪律防线：宋体出处是 redUpBanner_v_2/swf.xml:2113 常驻条目，
			// 正常永不可达；真被表改动冲掉时退守主字体度量（维持 #137 后现状，
			// 不比修复前更差）
			return {ascentEm: primary.ascentEm, descentEm: primary.descentEm};
		}
		if (!hasPrimary) {
			// 除换行符外全是回退码位 → 宋体度量
			return {ascentEm: simsun.ascentEm, descentEm: simsun.descentEm};
		}
		// 混排 → ascent/descent 按分量取大（行内各字体取大，与 Flash 行盒
		// 语义一致，issue #290 原文）
		return {
			ascentEm: primary.ascentEm > simsun.ascentEm ? primary.ascentEm : simsun.ascentEm,
			descentEm: primary.descentEm > simsun.descentEm ? primary.descentEm : simsun.descentEm
		};
	}

	/**
	 * 运行时接线（issue #290「挂钩点选型 agent 自决并登记」的裁决，同步进
	 * handbook/architecture/uitools.md 与 PR 说明）：
	 *
	 * 约束盘点（为什么排除了其他挂钩点）：
	 * - qui Label/Button 无 shim 挂钩点（uitools.md 旧记）——翻译类一行不改
	 *   是硬约束，TextField 的构造/文本置位都在翻译类内部（Label.hx:40/105
	 *   直 new、set_text 直写 htmlText），没有任何翻译层外的创建汇聚点。
	 * - openfl 内部（TextEngine.setLineMetrics / TextField.__updateLayout）
	 *   是 haxelib 代码不可改；hxcpp 的静态方法不可运行期换装（DiagLog 的
	 *   guardNative 包的是回调闭包不是换装）。
	 * - 别名通道（DeviceFonts.aliasOf）按字体名全局，内容分派物理不可能
	 *   （见类头「通道约束」节）。
	 *
	 * 选定方案：**帧相位显示树扫描**。openfl 9.5.2 的帧序是
	 * __onLimeRender 内 broadcastEvent(ENTER_FRAME → FRAME_CONSTRUCTED →
	 * EXIT_FRAME) 后才 __render（Stage.hx:2398-2460——lime window.onRender
	 * 的自有监听注册更晚、插不进渲染前）；文本布局是脏位门控的惰性计算
	 * （__updateLayout 由 __layoutDirty 门控，量测读数与渲染共用同一惰性
	 * 入口），所以「突变之后、布局消费之前」的唯一全口径插入点是帧广播
	 * 段。挂两条（html5/eval 不挂，见类头）：
	 * - ENTER_FRAME 首扫（先于一切游戏侧帧处理器——占先靠安装最早+
	 *   广播注册序，非 priority，机理见下方接线行注）：网络/定时器回调
	 *   （帧广播段之外）突变的文本此时已修正，帧处理器里的量测读数
	 *   （Label.setSize 的 textWidth/textHeight 读链）拿到的是修正后布局；
	 * - EXIT_FRAME 末扫（三广播同段连发后才 __render——结构保证）：帧
	 *   处理器与 FRAME_CONSTRUCTED 相位突变的文本在 __render 前补齐，
	 *   **像素渲染永不出现未修正形态**（同帧无闪烁）。
	 * #467 增补：同一扫描在 android 上还携带 HtmlTextFirstLine.
	 * applyToTextField（HTML 说明字段光标归零，次序理由见 scanTree 行注
	 * 与该类头注的接线节）——html5 侧该函数自带 install 帧扫描，不经过
	 * 本类。
	 * 已知残差（登记不修）：突变与量测读同调用序列的边例（set_text 后同帧
	 * 同步 textChanged→setSize 读 textHeight）读到的是未修正布局——只影响
	 * 多行文本的 height=max(25,textHeight) 钉高一个分支差（0.146em≈1.76px
	 * @12px 级），单行（窗口标题/按钮全族）恒走 25px 钳位无影响；修它需要
	 * 改 openfl 本体或翻译类，两头都是禁区。
	 *
	 * 成本：两相位各一次全树遍历（数百节点级）+ 每文本字段一次 substring/
	 * 分类微秒级；稳态零重排——applyToTextField 的幂等跳过（目标值==现值
	 * 不重写不标脏）是扫描每帧重入的前提。扫描不缓存突变指纹：hxcpp 无弱
	 * 引用 ObjectMap，按键缓存会把死 TextField 钉在表里（ClipProps 侧表
	 * 同款强引用教训在案），全量扫的成本已低于缓存簿记的复杂度预算。
	 */
	public static function install():Void {
		#if android
		if (installed) {
			return;
		}
		var stage = openfl.Lib.current != null ? openfl.Lib.current.stage : null;
		if (stage == null) {
			return;
		}
		installed = true;
		// ±512 只排 stage 自己的监听表（先/后于同挂 stage 的默认 0 监听）；
		// 帧处理器在树内各 dispatcher、广播按注册序派发（lessons #328）——
		// 先于/晚于它们实际靠安装最早+三广播序结构，priority 管不到
		stage.addEventListener(openfl.events.Event.ENTER_FRAME, onFrameScanEnter, false, 512, false);
		stage.addEventListener(openfl.events.Event.EXIT_FRAME, onFrameScanExit, false, -512, false);
		#end
	}

	#if android
	private static var installed:Bool = false;

	private static function onFrameScanEnter(e:openfl.events.Event):Void {
		scanTree(openfl.Lib.current.stage);
	}

	private static function onFrameScanExit(e:openfl.events.Event):Void {
		scanTree(openfl.Lib.current.stage);
	}

	/** 显示树全遍历，对每个 TextField 跑一次格式通道（幂等——无变化零
	 *  成本，见 applyToTextField 头注）与 issue #467 的 HTML 说明字段光标
	 *  归零（幂等同款，判据/契约见 HtmlTextFirstLine 类头）。SimpleButton
	 *  的四态对象不是容器子件、递归穿不进——但核过原版用法：SimpleButton
	 *  系符号的状态里不放 TextField，原版需要按钮旁文字的（UIController.as:93
	 *  tfSize）把 TextField 作为**兄弟件**挂在同一容器里，兄弟件本就在递归
	 *  覆盖内，覆盖无缺口。嵌套容器由递归自然覆盖。 */
	private static function scanTree(obj:openfl.display.DisplayObject):Void {
		if (obj == null) {
			return;
		}
		if (Std.isOfType(obj, openfl.text.TextField)) {
			DeviceFontMetrics.applyToTextField(cast obj);
			// issue #467：同一扫描携带光标归零，不另开第二趟全树遍历。
			// 次序固定在度量写入之后——归零的 setSelection 经
			// __updateScrollV→__updateLayout 可能是该字段首次真实布局，
			// 落点必须已按修正过的度量排（#136「setSelection 必须在补洞
			// 之后」同族教训）
			HtmlTextFirstLine.applyToTextField(cast obj);
			return;
		}
		if (Std.isOfType(obj, openfl.display.DisplayObjectContainer)) {
			var container:openfl.display.DisplayObjectContainer = cast obj;
			var n = container.numChildren;
			for (i in 0...n) {
				scanTree(container.getChildAt(i));
			}
		}
	}
	#end

	/**
	 * lineMetrics 的按名集成版：faceName 经 DeviceFontMetrics.flashMetrics
	 * 查主字体度量（表外/null → null），主字体自身覆盖 CJK 的族
	 * （SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei/黑体）直接返回主字体度量
	 * （不适用回退），其余按 lineMetrics 分类。text null/空 → null。
	 */
	public static function lineMetricsForFace(faceName:String, text:String):Null<{ascentEm:Float, descentEm:Float}> {
		if (faceName == null || text == null || text.length == 0) {
			return null;
		}
		var primary = DeviceFontMetrics.flashMetrics(faceName);
		if (primary == null) {
			return null;
		}
		if (coversCjkNatively(faceName)) {
			return {ascentEm: primary.ascentEm, descentEm: primary.descentEm};
		}
		return lineMetrics(text, primary);
	}

	/**
	 * 主字体自身覆盖 CJK（仓内 DefineFont3 嵌了汉字的族）不适用回退的判定：
	 * SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei/黑体（名单与度量表出处同族，
	 * 见类头）。GDI 字体链接只对主字体缺字形发生——这些族不缺汉字，纯中文
	 * 也按主字体自己的行度量排版。
	 */
	private static function coversCjkNatively(faceName:String):Bool {
		return switch (faceName) {
			// 「黑体」为 SimHei 的中文族名（issue #327 补登，名单与度量表出处
			// 同族：farmui_full_v_40/swf.xml:35932 DefineFont3 fontID=20 有
			// glyphShapeTable 即嵌了汉字字形档）
			case "SimSun" | "宋体" | "微软雅黑" | "Microsoft YaHei" | "SimHei" | "黑体": true;
			default: false;
		}
	}
}
