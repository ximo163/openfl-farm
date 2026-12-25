package shim;

/**
 * 弹窗阴影垫底的纯逻辑面（issue #329 症状 2「弹窗叠多了发白、透出后面
 * 的内容」；write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么在 shim/：issue #329 硬约束「修复落在 src/shim/，不改 haxelib，
 * 不改翻译类」，且 issue 明示等效画法可用——「引擎层修不动时，可以用
 * 等效画法，例如给窗口底板垫一层同参数的阴影。画法在 PR 登记」。
 *
 * —— 症状与事实链（issue 正文 + 本容器实查）——
 *
 * Flash 里每个弹窗进 PopUpLayer.addPopUp 时都挂
 * `param1.filters = cast Style.getShadowFilter()`（PopUpLayer.as:112，
 * src/com/qzone/qui/managers/PopUpLayer.hx 同文）——即
 * DropShadowFilter(5, 45, 0, 0.6, 5, 5)（Style.as:160-167），阴影合成
 * 在容器内容**之下**。窗口底板 WindowBg（farmui_full_v_40 char#552）
 * 本身是半透明的：子 shape #551 BEGIN_FILL(3, 1, 16317951,
 * 0.917647058823529)——颜色 16317951 = 0xF8FDFF = (248,253,255)、
 * alpha 234/255。板下垫着 alpha 0.6 的黑阴影时，板透出底下的灰、
 * 底色更实压得住背景；真机上窗口外只有很淡的阴影、板下完全没有
 * ——透底发白。
 *
 * 取色对照（issue 正文表，两层弹窗最上层底色）：
 *
 * | 形态 | 取色/计算值 |
 * |---|---|
 * | PC 原版（验收基准） | 236,241,244 |
 * | 手机（现状，带病） | 246,252,252 |
 * | 有阴影垫底的计算值 | 约 237,241,243 |
 * | 无阴影垫底的计算值 | 约 248,253,254 |
 *
 * 即：手机与「无阴影垫底」吻合（带病证据链），PC 与「有阴影垫底」
 * 吻合。验收：两层弹窗最上层底色与 PC 取色 236,241,244 每通道误差
 * ≤5；窗口右下侧有与原版相当的阴影。
 *
 * —— 本类只装垫底画法的纯逻辑（单测受测面）——
 *
 * 1. shadowParams：垫层「同参数」的单一来源——Style.getShadowFilter()
 *    的 (5, 45, 0, 0.6, 5, 5)。implement 不得抄第二份常量：从 Style
 *    取值（测试同时断言 legacy 值与 Style 实例一致，分叉即红）。
 *
 * 2. shadowOffset：openfl DropShadowFilter 的偏移语义（引擎路怎么算
 *    垫层就得怎么落点）：openfl 9.5.2 src/openfl/filters/
 *    DropShadowFilter.hx __updateSize（:392-400）
 *    `__offsetX = Std.int(distance·cos(angle·π/180))`、同式 Y——
 *    **Std.int 截断向零**。垫层与引擎路共用此式才不出现两个落点。
 *
 * 3. boardFill：WindowBg 半透明底板事实（0xF8FDFF、234/255）——垫层
 *    打在什么板上、色彩学按什么板算的锚。
 *
 * 4. overOpaque：验收色彩学的 over 合成公式（Porter-Duff over，不透明
 *    底）：`out = top·topAlpha + bottom·(1 − topAlpha)`，四舍五入
 *    取整。issue 表两列计算值都在 ±5/通道内被本公式复现（有阴影
 *    236,241,242 vs 约237,241,243；无阴影 249,253,255 vs 约248,253,254）
 *    ——垫层取纯白底（15% 白遮罩叠浅色场景的近似）由这两列复现实证。
 *    修复前的红在这里天然成立：按本公式，「无阴影垫底」与 PC 基准
 *    每通道差 13/12/11，唯一能把基色拉进 ±5 的形态就是阴影垫在
 *    半透明板下。
 *
 * —— 明确不进本契约的面（implement 自决 + 验收归渲染探针/真机）——
 * - 垫层画法与挂点：PopUpLayer 是翻译类不能改——接缝归 implement
 *   选型（PopupHost、树扫钩子、或 shim 侧等效画法），PR 登记画法
 *   （issue 原文要求）；
 * - 渲染验收（issue 验收第 3 条「半透明底板加阴影的容器」渲染测试、
 *   修复前红）属渲染面：eval 无渲染通道，归 implement 的 tools/ 探针
 *   + CI/真机；
 * - 遮罩明确不改（issue「遮罩不用改」：popUpModalColor/popUpModalAlpha
 *   = 0xFFFFFF/0.15，Style.as:67-68 一致，两端取色已证一致）。
 */
class PopUpShadowPad {
	/**
	 * 弹窗阴影的参数元组（垫层「同参数」的来源）：distance=5、angle=45、
	 * color=0x000000、alpha=0.6、blurX=blurY=5。出处
	 * legacy/decompiled/main3_v_221/scripts/com/qzone/qui/styles/Style.as:160-167
	 * （getShadowFilter）；implement 从 Style.getShadowFilter() 取值，
	 * 不另存常量（测试与 Style 实例对账）。
	 */
	public static function shadowParams():{
		distance:Float,
		angle:Float,
		color:Int,
		alpha:Float,
		blurX:Float,
		blurY:Float
	} {
		// 单一来源 = Style.getShadowFilter()（翻译类同文
		// legacy Style.as:160-167）——垫层「同参数」不另抄常量，与 Style
		// 分叉时 PopUpShadowPadTest 的对账断言红
		var list:Array<Dynamic> = com.qzone.qui.styles.Style.getShadowFilter();
		var f:openfl.filters.DropShadowFilter = cast list[0];
		return {
			distance: f.distance,
			angle: f.angle,
			color: f.color,
			alpha: f.alpha,
			blurX: f.blurX,
			blurY: f.blurY
		};
	}

	/**
	 * 阴影偏移（像素），openfl 引擎路同式：x = Std.int(distance·cos(angle·
	 * π/180))、y = Std.int(distance·sin(angle·π/180))——Std.int 截断
	 * 向零（如 distance=5、angle=45° → (3,3)；distance=1、angle≈90° 时
	 * sin≈0.99999999994 截成 0 → (0,0)）。出处 openfl 9.5.2
	 * DropShadowFilter.hx:392-400 __updateSize。
	 */
	public static function shadowOffset(distance:Float, angle:Float):{
		x:Int,
		y:Int
	} {
		// openfl 9.5.2 DropShadowFilter.hx:392-400 __updateSize 同式——
		// Std.int 截断向零（非 floor：-3.5355 → -3）
		return {
			x: Std.int(distance * Math.cos(angle * Math.PI / 180)),
			y: Std.int(distance * Math.sin(angle * Math.PI / 180))
		};
	}

	/**
	 * 弹窗底板 WindowBg 的填充事实：color=16317951（0xF8FDFF =
	 * 248,253,255）、alpha=234/255（≈0.917647058823529）。出处：
	 * farmui_full_v_40 char#552 WindowBg 的子 shape #551 帧命令
	 * BEGIN_FILL(3, 1, 16317951, 0.917647058823529)（转换产物
	 * data.json 实读），与 issue 正文「填充 248,253,255，alpha
	 * 234/255」一致。
	 */
	public static function boardFill():{
		color:Int,
		alpha:Float
	} {
		// farmui_full_v_40 char#552 WindowBg 子 shape #551 帧命令
		// BEGIN_FILL(3, 1, 16317951, 0.917647058823529)（转换产物 data.json
		// 实读）= issue 正文「填充 248,253,255，alpha 234/255」
		return {color: 16317951, alpha: 234 / 255};
	}

	/**
	 * over 合成（不透明底）：out = top·topAlpha + bottom·(1−topAlpha)，
	 * 每通道四舍五入取整。Flash 显示列表的半透明层叠合成语义（src 直
	 * 盖 dst、dst 视为不透明）——验收色彩学（「有/无阴影垫底」计算值
	 * 与 PC/手机取色对账，每通道容差 5）用本式，见类头「over 合成」节。
	 */
	public static function overOpaque(bottom:{r:Int, g:Int, b:Int}, top:{r:Int, g:Int, b:Int}, topAlpha:Float):{
		r:Int,
		g:Int,
		b:Int
	} {
		// Porter-Duff over（dst 视为不透明）：out = top·α + bottom·(1−α)，
		// 每通道四舍五入取整
		inline function ch(t:Int, b:Int):Int {
			return Math.round(t * topAlpha + b * (1 - topAlpha));
		}
		return {r: ch(top.r, bottom.r), g: ch(top.g, bottom.g), b: ch(top.b, bottom.b)};
	}
}
