package module;

import openfl.text.Font;

/**
 * module.Main_EMBED_FONT_A —— Main_EMBED_FONT_A.as 对应。
 * 原版是 [Embed] 进 main3 的 ttf 字体资产（fontName="embedFontA"、
 * fontFamily="MC_Font"、mx.core.FontAsset），Main.setup 里
 * Font.registerFont(EMBED_FONT_A) 挂进字体表。
 *
 * PORT-NOTE: 嵌入源 /_assets/1_module.Main_EMBED_FONT_A_embedFontA.ttf 只存在于
 * swf 的 DefineFont 标签里，容器没有 FFDec 无法重导出 ttf（CLAUDE.md 环境边界；
 * haxelib format 3.7.0 只有 SWF 读取器、没有 TTF 写出器，真字形抽取路线也
 * 走不通）。字形资产的接入（assets/legacy-assets.txt + libraries.xml 同 commit
 * 声明）留待文本渲染的 V3b/V3c 片。这里保持类形态（Font 子类）让 registerFont
 * 的调用点照原样编译，不注册任何字形；super 传原 fontName——留 null 会让
 * AnimateDynamicTextSymbol 的兜底字体匹配在 font.name.replace 上炸（#9
 * ToolUpgradeNew 绑定时踩到）。
 *
 * 度量补全（#140，背包数量角标「下缘贴着瓦片底边」的根因修复）：不补度量时
 * lime Font ctor 的 ascender/descender/unitsPerEM 全是 0，html5 运行期
 * TextEngine.setLineMetrics 的字体分支（TextEngine.hx:1075 的
 * `font.unitsPerEM != 0`）永不可达，12px 文本落兜底 ascent=size=12——首行
 * 基线 GUTTER(2)+12=14；原版 Flash 对 embedFonts 文本按嵌入字体自身 ascent
 * 排版，应为 2+12×0.9052734375=12.86328125，字形整体偏下 1.13671875px。
 * 度量值是原版资产数据逐字换算，不是坐标魔数（#140 禁令面：翻译类不许加
 * 坐标代偿）：DefineFont3Tag fontAscent=18540、fontDescent=4340
 * （main3_v_221/swf.xml:92142），em 比按 haxelib swf 3.4.0
 * AnimateDynamicTextSymbol.hx:95 给嵌入字体写 format.__ascent 的同款公式
 * (x/20)/1024 换算 → 927/1024、-217/1024；descender 取负是 sfnt/lime 惯例
 * （原 ttf hhea descender 恒负；消费侧 TextEngine.hx:1078 有 Math.abs）。
 * 同 swf 标签的 fontLeading=3070 不消费——leading 只影响多行行距与
 * textHeight，Flash 对 leading=null 的嵌入文本是否消费 fontLeading 无仓内
 * 行为证据，不发明。
 */
@:keep
class Main_EMBED_FONT_A extends Font {
	public function new() {
		super("embedFontA");
		// DefineFont3 度量换算（出处与消费链见类头注）：18540/20=927、
		// 4340/20=217，em 取 1024（haxelib swf 换算公式的除数同款）
		unitsPerEM = 1024;
		ascender = 927;
		descender = -217;
	}
}
