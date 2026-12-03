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
			//（与 SimSun 同值——同族字形档各嵌一份）
			case "SimHei": {ascentEm: 0.859375, descentEm: 0.140625};
			// main3_v_221/swf.xml:92142（Master2_v_142 同源）
			// fontAscent=18540/fontDescent=4340（与 Arial 同值）
			case "embedFontA": {ascentEm: 0.9052734375, descentEm: 0.2119140625};
			default: null;
		}
	}

	/**
	 * 格式通道应用（#128 writeFontMetrics 的按名泛化）：对该字段每个
	 * textFormatRange 的 format 与 defaultTextFormat 真身（__textFormat），
	 * 按各自 font 名查 flashMetrics——查到写 __ascent/__descent，查不到
	 * 不动；写过后标 __layoutDirty 保证重排（TextField.__updateLayout 由
	 * 脏位门控，漏标则已量测布局组留着旧结果）。重复跑幂等（定值重写
	 * 无叠加）。返回是否写入了任何度量（全字段无一名命中 → false，
	 * 此时不标脏、无重排开销）。
	 */
	public static function applyToTextField(tf:TextField):Bool {
		var wrote = false;
		var engine:TextEngine = tf.__textEngine;
		var ranges = engine.textFormatRanges;
		if (ranges != null) {
			// HTML 解析逐 range 各持一份 TextFormat（clone），必须全查全写——
			// setLineMetrics 消费当行 formatRange.format；按 range 自身 font
			// 名查表，异名异值各得各的
			for (i in 0...ranges.length) {
				var fmt:TextFormat = ranges[i].format;
				if (fmt != null) {
					var m = flashMetrics(fmt.font);
					if (m != null) {
						fmt.__ascent = m.ascentEm;
						fmt.__descent = m.descentEm;
						wrote = true;
					}
				}
			}
		}
		// defaultTextFormat 真身（__textFormat——getter 只回克隆，写克隆进
		// 不了布局消费链）。裸文本字段 ranges[0].format 与 __textFormat 同
		// 引用（set_htmlText 直赋路径），重复写同值幂等无叠加
		var dtf:TextFormat = tf.__textFormat;
		if (dtf != null) {
			var m = flashMetrics(dtf.font);
			if (m != null) {
				dtf.__ascent = m.ascentEm;
				dtf.__descent = m.descentEm;
				wrote = true;
			}
		}
		if (wrote) {
			// 已量测清脏的字段必须重排（TextField.hx __updateLayout 由
			// __layoutDirty 门控），否则布局组留着分支（b）/（c）的旧结果——
			// #128 同款坑。无写入不标脏：全表外字段零开销
			tf.__layoutDirty = true;
		}
		return wrote;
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
