package shim;

import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text._internal.TextEngine;

/**
 * 设备字体度量补偿——qui 任务窗按钮文字「靠下」不垂直居中（issue #137
 * 任务弹窗三症 2/3，WelcomeTaskWindow 「接受」「取消」、mode=1 「确定」
 * 同族）的平台差异胶水。为什么在 shim：翻译层逐字正确（Label.setSize
 * paddingV=3/paddingH=4、Button 64×25 均与 Label.as/Button.as 逐字一致，
 * 不能改翻译类），偏差来自 openfl 的文本度量解析链与原版 Flash 的字体
 * 来源不同——原版 qui 用设备字体 Verdana，Flash 按 Verdana 自身度量排版；
 * openfl 9.5.2 TextEngine.setLineMetrics（TextEngine.hx:1071-1085）三分支：
 * （a）format.__ascent 显式值优先；（b）字体实例 unitsPerEM!=0 时
 * ascent=(ascender/unitsPerEM)×size——Android 上 DeviceFonts 把系统 CJK
 * 字体（NotoSansSC 等）用 __copyFrom 共享 face 后按名字注册，ascender/
 * descender 原样带过来（1.16em 量级），按「Verdana」请求消费时基线比
 * 原版低约 1.85px@12px（正是「靠下」）；（c）兜底 ascent=size（eval/
 * html5 未注册字体路径，偏差 0.07px 肉眼不可辨）。
 *
 * 修复通道两条，都汇到本类的同一张度量表（reuse 口径见 issue #128 的
 * HelpGuideWiring——那张表只是 SimSun 单值、写死常量，这里按字体名泛化）：
 *
 * 1. 格式通道（applyToTextField，#128 同款）：把原版期望的 ascent/descent
 *    em 比写进字段每个 textFormatRange 的 format 与 defaultTextFormat 真身
 *    （__textFormat——getter 只回克隆），再标 __layoutDirty 保证重排。
 *    分支（a）优先于实例与兜底，跨目标精确（eval/html5/android 一致）。
 *    逐 range 查表：range 的 format.font 在表里才写，不在不动——不发明
 *    度量；HTML 解析逐 range 各持一份 TextFormat（clone），必须全写。
 * 2. 别名通道（aliasAscender/aliasDescender）：DeviceFonts.aliasOf 注册
 *    别名时按请求名覆盖 ascender/descender——`__copyFrom` 把 src face 的
 *    度量原样带过来正是漏 1.16em 的通道；覆盖值 = 原版期望 em 比 × src
 *    face 的 unitsPerEM（字体二进制度量），Math.round 量化进 Int
 *    （lime.text.Font.ascender/descender 是 Int）。src face upem 恰为 2048
 *    时量化零误差（表内 em 比皆为 2048 分之整数的 dyadic 分数）。
 *
 * 度量表权威出处：仓内各 swf 的 DefineFont3Tag fontAscent/fontDescent
 * （Flash 自己的字体二进制度量），按 swf 库自己的换算 (ascent/20)/1024
 * （haxelib swf 3.4.0 AnimateDynamicTextSymbol.hx:95——内嵌字体符号进
 * 导出时写 format.__ascent 的同款换算，#128 已用）。逐名出处与交叉验证
 * （公开 hhea 度量）见 test/shim/DeviceFontMetricsTest.hx 类头注。表只收
 * 仓内 DefineFont3 有出处的名字（Times New Roman、Lucida Sans Unicode
 * 等无出处的不收，applyToTextField/alias* 对它们返回 null/不动）。
 */
@:access(openfl.text.TextField)
@:access(openfl.text.TextFormat)
class DeviceFontMetrics {
	/**
	 * 原版设备字体度量表：请求名 → {ascentEm, descentEm}（em 比，正值）。
	 * 名字不在仓内权威表里返回 null（不发明度量）。键为运行时请求名
	 * （TextFormat.font 的原值，如 "Verdana"、"微软雅黑"、"Microsoft YaHei"、
	 * "SimSun"、"宋体"、"SimHei"、"Arial"、"embedFontA"）。
	 */
	public static function flashMetrics(faceName:String):Null<{ascentEm:Float, descentEm:Float}> {
		if (faceName == null) {
			return null;
		}
		// 逐名出处（仓内 swf 的 DefineFont3Tag，换算 (ascent/20)/1024）：
		return switch (faceName) {
			// farmui_full_v_40/swf.xml:33695 fontAscent=20600/fontDescent=4300；
			// 交叉验证公开 Verdana hhea upem2048 ascender2060/descender-430 逐位一致
			case "Verdana": {ascentEm: 1.005859375, descentEm: 0.2099609375};
			// redUpBanner_v_2/swf.xml:2113（Fertilizer_v_7/swf.xml:5788 同源）
			// SimSun_12pt_st fontAscent=17600/fontDescent=2880；「宋体」为 SimSun
			// 的本地化族名（#128 口径），同值
			case "SimSun" | "宋体": {ascentEm: 0.859375, descentEm: 0.140625};
			// redUpBanner_v_2/swf.xml:146（midAutumnWindow/swf.xml:10089 同源）
			// fontAscent=21680/fontDescent=5360；仓内权威三处皆 fontFlagsBold=true，
			// 无同名 regular 档——粗体档度量即唯一出处。「Microsoft YaHei」同源：
			// stocks_v_2/swf.xml:1582 逐字同名同值
			case "微软雅黑" | "Microsoft YaHei": {ascentEm: 1.05859375, descentEm: 0.26171875};
			// farmui_full_v_40/swf.xml:61732（WeekendPlugin_v_1 同源）
			// fontAscent=18540/fontDescent=4340
			case "Arial": {ascentEm: 0.9052734375, descentEm: 0.2119140625};
			// farmui_full_v_40/swf.xml:74337 fontAscent=17600/fontDescent=2880
			//（与 SimSun 同值——同族字形档各嵌一份）。「黑体」为 SimHei 的
			// 本地化中文族名（同 swf.xml:35932 DefineFont3Tag fontID=20
			// fontName="黑体\u0000"、:36248/:74582 DefineFontNameTag 两侧
			// fontID 的字型名串都是「黑体」，运行时经 haxelib swf 3.4.0
			// TagDefineFont2.hx:57-66 尾部 NUL 剥离读出无尾空字符的 "黑体"），
			// 同值——「SimSun|宋体」双名先例（issue #327：fontID 20 无
			// fontAscent 自身度量档，族名同谱系按 SimHei 行值登记，
			// commonui_v_12/farmui1_v_42/farmui2_v_44/MailPromotionPlugin_v_3
			// 同族引用）
			case "SimHei" | "黑体": {ascentEm: 0.859375, descentEm: 0.140625};
			// main3_v_221/swf.xml:92142（Master2_v_142 同源）
			// fontAscent=18540/fontDescent=4340（与 Arial 同值）
			case "embedFontA": {ascentEm: 0.9052734375, descentEm: 0.2119140625};
			default: null;
		}
	}

	/**
	 * 格式通道应用（#128 writeFontMetrics 的按名泛化，#290 改为按内容选行）：
	 * 对该字段每个 textFormatRange，按 range **覆盖的文本内容**经
	 * DeviceFontLink.lineMetricsForFace 选行度量（纯中文 → 宋体、拉丁 →
	 * 主字体、混排按分量取大——why 见 DeviceFontLink 类头），写进该 range
	 * format 的 __ascent/__descent；表外名/空 range 不动。写过后标
	 * __layoutDirty 保证重排（TextField.__updateLayout 由脏位门控，漏标
	 * 则已量测布局组留着旧结果）。
	 *
	 * changed for #290 的三个形态差异（对照 #137 版）：
	 * - 选行键从「range 的 font 名」换成「range 文本内容 + font 名」——别名
	 *   通道按字体名全局做不到按内容分派，格式通道是唯一的按内容通道（见
	 *   DeviceFontLink 类头「通道约束」节）。
	 * - 不再单独写 defaultTextFormat 真身（__textFormat）：裸文本字段
	 *   ranges[0].format 与 __textFormat 同引用（set_text/set_htmlText
	 *   直赋路径，TextField.hx:3159），range 写入已覆盖；带标签 HTML 的
	 *   range 是 clone，布局消费链（TextEngine setLineMetrics）只读 range
	 *   format 从不读 __textFormat——写它从无消费方，且按内容模型下
	 *   「default 的内容」无定义（它不属于任何 range）。
	 * - 幂等跳过：目标值与现值相同的不重写、无实际变化不标脏——格式通道
	 *   的运行时接线（DeviceFontLink 的帧扫描，android）每帧重入，无跳过
	 *   则每帧全量重排。首次写入（null → 表值）与内容翻转（拉丁 ↔ 纯中文
	 *   互换度量）都算变化照常标脏。
	 *
	 * 返回是否有任一 range 得到度量决定（全表外/全空 → false）。重复跑
	 * 幂等（定值重写无叠加）。
	 */
	public static function applyToTextField(tf:TextField):Bool {
		var matched = false;
		var changed = false;
		var engine:TextEngine = tf.__textEngine;
		var ranges = engine.textFormatRanges;
		var text:String = engine.text;
		if (ranges != null) {
			// HTML 解析逐 range 各持一份 TextFormat（clone），必须全查全写——
			// setLineMetrics 消费当行 formatRange.format；按 range 自身覆盖的
			// 文本内容选行，异文异值各得各的
			for (i in 0...ranges.length) {
				var range = ranges[i];
				var fmt:TextFormat = range.format;
				if (fmt == null || text == null) {
					continue;
				}
				var start = range.start < 0 ? 0 : range.start;
				var end = range.end > text.length ? text.length : range.end;
				if (end <= start) {
					continue;
				}
				var m = DeviceFontLink.lineMetricsForFace(fmt.font, text.substring(start, end));
				if (m != null) {
					matched = true;
					// 幂等跳过：同值不重写（帧扫描每帧重入的稳态零成本前提）。
					// 常量表直写同值位级相等，精确比即可
					if (fmt.__ascent == null || fmt.__descent == null || fmt.__ascent != m.ascentEm || fmt.__descent != m.descentEm) {
						fmt.__ascent = m.ascentEm;
						fmt.__descent = m.descentEm;
						changed = true;
					}
				}
			}
		}
		if (changed) {
			// 已量测清脏的字段必须重排（TextField.hx __updateLayout 由
			// __layoutDirty 门控），否则布局组留着分支（b）/（c）的旧结果——
			// #128 同款坑。无变化不标脏：稳态帧扫描零重排开销
			tf.__layoutDirty = true;
		}
		return matched;
	}

	/**
	 * 别名通道换算（DeviceFonts.aliasOf 消费）：请求名在原版表里时返回
	 * Math.round(ascentEm × srcUnitsPerEM)——src face 字体二进制度量
	 * unitsPerEM 下的 ascent 字体单位值，用于覆盖别名实例的 ascender
	 * （lime Int 字段）；不在表里返回 null（别名维持 src 原度量）。
	 */
	public static function aliasAscender(faceName:String, srcUnitsPerEM:Int):Null<Int> {
		var m = flashMetrics(faceName);
		if (m == null || srcUnitsPerEM <= 0) {
			return null;
		}
		return Math.round(m.ascentEm * srcUnitsPerEM);
	}

	/**
	 * 同 aliasAscender，返回 descender 字体单位值——sfnt/lime 惯例负值
	 * （Math.round(descentEm × srcUnitsPerEM) 取负）。
	 */
	public static function aliasDescender(faceName:String, srcUnitsPerEM:Int):Null<Int> {
		var m = flashMetrics(faceName);
		if (m == null || srcUnitsPerEM <= 0) {
			return null;
		}
		return -Math.round(m.descentEm * srcUnitsPerEM);
	}
}
