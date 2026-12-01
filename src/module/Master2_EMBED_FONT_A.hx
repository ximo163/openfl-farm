package module;

import openfl.text.Font;

/**
 * module.Master2_EMBED_FONT_A —— Master2_EMBED_FONT_A.as 逐句对应
 * （issue #93 write-tests）。原版是 [Embed] 进 Master2 的 ttf 字体资产
 * （fontName="embedFontA"、fontFamily="MC_Font"、mx.core.FontAsset），
 * Master2.init 里 Font.registerFont(EMBED_FONT_A) 挂进字体表
 * （Master2.as:126）。
 *
 * PORT-NOTE: 嵌入源 /_assets/64_module.Master2_EMBED_FONT_A_embedFontA.ttf
 * 只存在于 swf 的 DefineFont 标签里，容器没有 FFDec 无法重导出 ttf
 * （CLAUDE.md 环境边界）；字体资产的接入（assets/legacy-assets.txt +
 * libraries.xml 同 commit 声明）留待真身片。这里保持类形态（Font 子类）
 * 让 registerFont 的调用点照原样编译，不注册任何字形；super 传原
 * fontName（module.Main_EMBED_FONT_A 同款先例，null 会让文本渲染兜底
 * 在 font.name.replace 上炸）。
 * 字体资产类——无逻辑可掷，ctor 即真身。
 */
@:keep
class Master2_EMBED_FONT_A extends Font {
	public function new() {
		super("embedFontA");
	}
}
