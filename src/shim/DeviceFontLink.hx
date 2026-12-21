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
 * - 主字体自身覆盖 CJK 的（SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei——
 *   仓内 DefineFont3 嵌了汉字的族）不适用回退：纯中文也按主字体自己的
 *   度量（lineMetricsForFace 内判定，lineMetrics 不含此逻辑）。
 *
 * 通道约束（为什么修复只能走格式通道）：别名通道（DeviceFonts.aliasOf）
 * 按**字体名全局**覆盖 ascender/descender，无法按内容分派——同一个
 * 「Verdana」别名既要给拉丁文本 1.005859375em 又要给中文文本 0.859375em，
 * 别名通道做不到；拉丁侧已由 #137 别名覆盖修对，本模型是格式通道
 * （DeviceFontMetrics.applyToTextField 按 range 内容选行）在其之上的按
 * 内容修正层。运行时接线（qui Label/Button 无 shim 挂钩点的约束、挂钩点
 * 选型）归 implement 自决并登记——本类只交付判定核。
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
		throw new openfl.errors.Error("not implemented");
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
		throw new openfl.errors.Error("not implemented");
	}

	/**
	 * lineMetrics 的按名集成版：faceName 经 DeviceFontMetrics.flashMetrics
	 * 查主字体度量（表外/null → null），主字体自身覆盖 CJK 的族
	 * （SimSun/宋体/微软雅黑/Microsoft YaHei/SimHei）直接返回主字体度量
	 * （不适用回退），其余按 lineMetrics 分类。text null/空 → null。
	 */
	public static function lineMetricsForFace(faceName:String, text:String):Null<{ascentEm:Float, descentEm:Float}> {
		throw new openfl.errors.Error("not implemented");
	}
}
