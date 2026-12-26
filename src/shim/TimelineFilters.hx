package shim;

/**
 * 时间轴自带滤镜的解码与普查登记（issue #329 症状 1 的纯逻辑面；
 * write-tests 阶段立契约，implement 原地填实）。
 *
 * 为什么在 shim/：issue #329 硬约束「修复落在 src/shim/，不改 haxelib，
 * 不改翻译类」。症状 1「长按土地详情三行文字白描边变暗晕看不清」的滤镜
 * 不由任何翻译代码设置——FarmInfoPlus（farmui_full_v_40 char#184）的
 * healthText/growText/stepText 在翻译类里只设 text/htmlText/文字格式，
 * 白色发光滤镜是素材时间轴带来的（swf PlaceObject3 filterList → 导出
 * data.json 帧对象 filters）。这是 openfl 移动端滤镜渲染与 Flash 的
 * 引擎行为差，不是翻译内容，修在翻译类或 haxelib 都违反约束。
 *
 * —— write-tests 时点已查明的链路（导出面逐行核实，非推测）——
 *
 * 1. **导出链无损，症状 1 不是数据缺陷**：
 *    - 转换产物 export/html5/obj/libraries/farmui_full_v_40.zip 的
 *      data.json 里，FarmInfoPlus 帧对象的 filters 逐字携带
 *      `[[3, 16777215, 1, 3, 3, 10, 1, false, false]]`
 *      （颜色 0xFFFFFF、alpha 1、blur 3/3、strength 10、quality 1、
 *      非 inner 非 knockout——与 issue 正文素材事实一致）；
 *    - 运行时侧 haxelib swf 3.4.0 AnimateLibrary.__parseFilters
 *      （src/swf/exporters/animate/AnimateLibrary.hx:580-610）按
 *      `0=Blur / 1=ColorMatrix / 2=DropShadow / 3=Glow` 四型解码
 *      （:779 `object.filters = __parseFilters(objectData.filters)`）；
 *    - AnimateTimeline.__updateDisplayObject（AnimateTimeline.hx:447-520，
 *      滤镜块 :489-494，如 :493 `filters.push(new GlowFilter(color,
 *      alpha, blurX, blurY, strength, quality, inner, knockout))`）
 *      构造 openfl 滤镜的参数序与 openfl 构造器一致，赋给
 *      displayObject.filters；帧对象无滤镜数据时 :501 赋 null
 *      （FarmInfoPlus 单帧、三文本带滤镜，不触发清空支路）。
 *
 * 2. **两条渲染路要分开查（issue 要做什么 #1）**：真机上文本框滤镜走
 *    软件路（openfl GlowFilter.__applyFilter，openfl 9.5.2
 *    src/openfl/filters/GlowFilter.hx:257；构造器 :247-248 置
 *    `__needSecondBitmapData/__preserveObject`），窗口这类容器走 GPU
 *    着色器路（__initShader :275，DisplayObjectRenderer.__updateCacheBitmap
 *    的 OPENGL 支路走 __initShader、非 OPENGL 支路走 __applyFilter）。
 *    已实锤的引擎缺陷：软件路调 lime 8.3.2 ImageDataUtil.gaussianBlur
 *    （:644）——函数收 strength 形参但 :661 调 StackBlur.blur 时**从不
 *    传 strength**，strength=10 的时间轴发光在软件路被画成 strength=1
 *    （发虚实锤；暗晕的全貌根因未闭案，归 implement 的 html5 复现探针 +
 *    真机，见下）。
 *
 * 3. **差分证据约束修复方向（issue 正文）**：同一真机上由代码
 *    Style.getTextGlowFilter() 挂的白色描边（顶栏「金币」）正常——
 *    代码滤镜元组 GlowFilter(0xFFFFFF, 1, 3, 3, **7**)（Style.as:223-230）
 *    与时间轴族 GlowFilter(0xFFFFFF, 1, 3, 3, **10**, q1) 参数几乎
 *    相同而命运不同。修复不得劣化代码路（验收「现有描边不变差」），
 *    census 与代码滤镜元组的**不相交**由测试钉死——若介入机制按滤镜
 *    值签名匹配时间轴族，代码路的滤镜不在普查表内，天然不被触碰。
 *
 * —— 本类只装纯逻辑（单测受测面）——
 *
 * 1. decodeFilter：data.json 滤镜数组的单条解码（编码唯一来源 =
 *    AnimateLibrary.__parseFilters 的 switch；枚举 TimelineFilter 镜像
 *    haxelib swf 的 FilterType 构造器与参数序）。空数组 / null 条目 /
 *    未知型号解码为 null（__parseFilters 对这三者同样跳过不产出）。
 *    decode 只做解码不做修正——修正/等效画法公式归 implement（见
 *    「不进本契约的面」）。
 *
 * 2. census：issue 要做什么 #3「普查时间轴自带滤镜的其他元件，列出
 *    清单并确认一起修好」的机器可查清单，范围 = 主界面常驻 UI 六库
 *    （libraries.xml 声明的 UI 骨架：farmui1_v_42 / farmui_full_v_40 /
 *    farmui2_v_58 / lite_ui_v_0 / commonui_v_12 / water_ui_v_0）。
 *    条目数（2026-12-25 本容器对转换产物实扫）：
 *      farmui1_v_42     20 条 / 9 符号
 *      farmui_full_v_40 20 条 / 11 符号
 *      farmui2_v_58     42 条 / 8 符号
 *      lite_ui_v_0      24 条 / 2 符号
 *      commonui_v_12     8 条 / 7 符号
 *      water_ui_v_0     15 条 / 4 符号（合计 129 条）
 *    症状 1 的「白光 3/3/强度 10」文字族在六库内恰 7 条：FarmInfoPlus
 *    healthText/growText/stepText（土地详情）、MCFishTip growText/
 *    stepText（鱼塘详情，water_ui_v_0）、Animalnfo info、ProductInfo
 *    info（farmui1_v_42）——同一族详情浮层，必须一起修好。
 *
 *    全资产普查（2026-12-25 对全部 4656 个转换 zip 实扫）：196 库共
 *    11441 条（活动/作物/牧场库占大头，如 plane_v_0 2305 条）。完整
 *    清单归 implement 的 PR/handbook 页交付，不进本表；提取配方：
 *    export/html5/obj/libraries/<lib>.zip 的 data.json（注意：符号的
 *    char id 在 symbols[].id，数组下标不是），逐符号 frames[].objects[]
 *    里 filters 非空者各记一条 (library=zip 名去 .swf, symbolId=id,
 *    symbol=className 无则 "", child=对象 name 无则 "",
 *    filters=decodeFilter 逐条)。
 *
 * —— 明确不进本契约的面（implement 自决 + 验收归渲染探针/真机）——
 * - 介入机制与钩子时机（树扫路——#328 CacheHiRes 的 EXIT_FRAME 先例
 *   ——或其他接缝）：本契约只供「该有哪些滤镜、在哪」的事实，怎么
 *   碰显示树归 implement；
 * - 症状 1 的修正/等效画法公式：真机根因（strength 丢失之外的部分）
 *   尚未闭案，暗晕成因不靠猜——implement 先按 issue 要做什么 #1 用
 *   同一套素材跑 html5 复现，区分导出/原生渲染后再定修正形态；
 * - issue 验收第 3 条的渲染测试（时间轴发光滤镜文本框、半透明底板 +
 *   阴影容器，修复前红）：eval 无渲染通道，按 #107/#323 先例归
 *   implement 的 tools/ 探针 + CI/真机；
 * - 症状 2（弹窗阴影垫底）归 PopUpShadowPad；遮罩明确不改（issue
 *   「遮罩不用改」：popUpModalAlpha=0.15 两端一致，非目标）。
 */
class TimelineFilters {
	/**
	 * 解码 data.json 的单条滤镜数组（AnimateLibrary.__parseFilters
	 * :580-610 同口径的 switch）：
	 *   [0, blurX, blurY, quality] → BlurFilter
	 *   [1, matrix]               → ColorMatrixFilter（矩阵逐项透传，
	 *                              克隆与否不受约束——调用方按值比较）
	 *   [2, distance, angle, color, alpha, blurX, blurY, strength,
	 *      quality, inner, knockout, hideObject] → DropShadowFilter
	 *   [3, color, alpha, blurX, blurY, strength, quality, inner,
	 *      knockout] → GlowFilter
	 * 条目为 null、长度为 0、或型号不在上表 → null（__parseFilters
	 * 对这三者同样不产出滤镜）。不防御缺字段——假定条目与库的读法
	 * 同构（普查条目全部是良构的）。
	 */
	public static function decodeFilter(entry:Array<Dynamic>):TimelineFilter {
		// 编码唯一来源 = haxelib swf 3.4.0 AnimateLibrary.__parseFilters
		// （src/swf/exporters/animate/AnimateLibrary.hx:580-610）的 switch：
		// null/空/未知型号不产出（与库同口径）
		if (entry == null || entry.length == 0) return null;
		switch (entry[0]) {
			case 0:
				return TimelineFilter.BlurFilter(entry[1], entry[2], entry[3]);
			case 1:
				return TimelineFilter.ColorMatrixFilter(entry[1]);
			case 2:
				return TimelineFilter.DropShadowFilter(entry[1], entry[2], entry[3], entry[4], entry[5], entry[6], entry[7], entry[8],
					entry[9], entry[10], entry[11]);
			case 3:
				return TimelineFilter.GlowFilter(entry[1], entry[2], entry[3], entry[4], entry[5], entry[6], entry[7], entry[8]);
			default:
				return null;
		}
	}

	/**
	 * 主界面常驻 UI 六库的时间轴滤镜普查登记表（范围、条目数、提取
	 * 配方见类头「census」节）。一行 = data.json 里一个 filters 非空的
	 * 帧对象：library=库 id（libraries.xml 的 <library id>，= swf 文件名
	 * 去 .swf）、symbolId=源符号 char id（data.json symbols[].id）、
	 * symbol=SymbolClass 绑定名（无名为 ""）、child=帧对象实例名
	 * （无名为 ""）、filters=该帧对象的滤镜逐条 decodeFilter（保序
	 * 保长）。表序是人工按族分组的呈现序（#408 全资产普查核实：与
	 * data.json 符号表序不一致，farmui1 表序 357,289,… vs 数据序
	 * 181,179,…）——对账按值多重集合，别按行序 diff。
	 */
	public static function census():Array<{
		library:String,
		symbolId:Int,
		symbol:String,
		child:String,
		filters:Array<TimelineFilter>
	}> {
		// 提取配方见类头「census」节：2026-12-25 对六个常驻 UI 库 swf 的
		// PlaceObject2/3 surfaceFilterList 实扫（haxelib swf 3.4.0 解析，
		// 编码按 AnimateLibraryExporter.serializeFilters 同款）——计数对账
		// 20/20/42/24/8/15 合计 129 与 data.json 扫描一致
		return [
			{library: "farmui1_v_42", symbolId: 357, symbol: "CandoMC", child: "doTxt", filters: [TimelineFilter.GlowFilter(3355443, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 289, symbol: "Animalnfo", child: "info", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 283, symbol: "ProductInfo", child: "info", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 181, symbol: "LevelYellow", child: "level_txt", filters: [TimelineFilter.GlowFilter(13056, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 179, symbol: "LevelBlue", child: "level_txt", filters: [TimelineFilter.GlowFilter(13056, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 145, symbol: "GrassPoint", child: "", filters: [TimelineFilter.GlowFilter(5315328, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 143, symbol: "WorkPoint", child: "", filters: [TimelineFilter.GlowFilter(5315328, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "nummc", filters: [TimelineFilter.GlowFilter(16777215, 1, 0, 0, 1, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16766421, 1, 0, 0, 0.828125, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16755627, 1, 0, 0, 0.65625, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16744576, 1, 0, 0, 0.5, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16733525, 1, 0, 0, 0.328125, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16722731, 1, 0, 0, 0.15625, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 115, symbol: "BB", child: "", filters: [TimelineFilter.GlowFilter(16711680, 1, 0, 0, 0, 1, false, false)]},
			{library: "farmui1_v_42", symbolId: 68, symbol: "NewIcon", child: "", filters: [TimelineFilter.GlowFilter(13369344, 1, 2, 2, 5, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 588, symbol: "farmui_full_1_fla.lock_mc_46", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)]},
			{library: "farmui_full_v_40", symbolId: 588, symbol: "farmui_full_1_fla.lock_mc_46", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)]},
			{library: "farmui_full_v_40", symbolId: 699, symbol: "", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "farmui_full_v_40", symbolId: 707, symbol: "", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "farmui_full_v_40", symbolId: 297, symbol: "SortA_btn", child: "", filters: [TimelineFilter.GlowFilter(13260, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 294, symbol: "SortB_btn", child: "", filters: [TimelineFilter.GlowFilter(13260, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 328, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16777215, 1, 2, 2, 1, 3, false, false)]},
			{library: "farmui_full_v_40", symbolId: 328, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(0, 1, 3, 3, 1, 3, false, false)]},
			{library: "farmui_full_v_40", symbolId: 328, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16777215, 1, 2, 2, 1, 3, false, false)]},
			{library: "farmui_full_v_40", symbolId: 270, symbol: "HarvestPlusA", child: "txt", filters: [TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false)]},
			{library: "farmui_full_v_40", symbolId: 270, symbol: "HarvestPlusA", child: "", filters: [TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false)]},
			{library: "farmui_full_v_40", symbolId: 265, symbol: "HarvestPlusB", child: "txt", filters: [TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false)]},
			{library: "farmui_full_v_40", symbolId: 265, symbol: "HarvestPlusB", child: "", filters: [TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false)]},
			{library: "farmui_full_v_40", symbolId: 265, symbol: "HarvestPlusB", child: "", filters: [TimelineFilter.GlowFilter(16777113, 1, 2, 2, 10, 2, false, false)]},
			{library: "farmui_full_v_40", symbolId: 184, symbol: "FarmInfoPlus", child: "healthText", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 184, symbol: "FarmInfoPlus", child: "growText", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 184, symbol: "FarmInfoPlus", child: "stepText", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 151, symbol: "PostWindowBG", child: "", filters: [TimelineFilter.GlowFilter(1207695, 1, 2, 2, -1, 1, false, false)]},
			{library: "farmui_full_v_40", symbolId: 151, symbol: "PostWindowBG", child: "", filters: [TimelineFilter.GlowFilter(4238807, 1, 6, 6, 19.8984375, 1, false, false), TimelineFilter.DropShadowFilter(2, 44.999253346525, 1207695, 1, 2, 2, 8, 1, false, false, false)]},
			{library: "farmui_full_v_40", symbolId: 22, symbol: "dailyMissionButton", child: "timeLimitText", filters: [TimelineFilter.GlowFilter(16441494, 1, 5, 5, 10, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 229, symbol: "Freegift", child: "bg", filters: [TimelineFilter.GlowFilter(3302795, 1, 5, 5, 5, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 229, symbol: "Freegift", child: "__id0_", filters: [TimelineFilter.GlowFilter(3302795, 1, 3, 3, 5, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 202, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16705569, 1, 7, 7, 1.5, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 204, symbol: "MonthEndIcon", child: "", filters: [TimelineFilter.GlowFilter(6427415, 1, 5, 5, 4, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 204, symbol: "MonthEndIcon", child: "", filters: [TimelineFilter.GlowFilter(10576405, 1, 4, 4, 4, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 183, symbol: "", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.GlowFilter(16777062, 1, 3, 3, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "tfNum", filters: [TimelineFilter.GlowFilter(4066573, 1, 5, 5, 3, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 4066573, 1, 5, 5, 10, 1, false, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "tfPlace", filters: [TimelineFilter.GlowFilter(4066573, 1, 5, 5, 5, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 146, symbol: "BlackUpgradeShare", child: "tfNum", filters: [TimelineFilter.GlowFilter(4066573, 1, 5, 5, 3, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 85, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 87, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "farmui2_v_58", symbolId: 5, symbol: "FightFlag", child: "", filters: [TimelineFilter.GlowFilter(5315328, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 34, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "lite_ui_v_0", symbolId: 36, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 5, 5, 1, 1, false, false)]},
			{library: "commonui_v_12", symbolId: 61, symbol: "SortB_btn", child: "", filters: [TimelineFilter.GlowFilter(13260, 1, 5, 5, 1, 1, false, false)]},
			{library: "commonui_v_12", symbolId: 66, symbol: "SortA_btn", child: "", filters: [TimelineFilter.GlowFilter(13260, 1, 5, 5, 1, 1, false, false)]},
			{library: "commonui_v_12", symbolId: 72, symbol: "", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "commonui_v_12", symbolId: 75, symbol: "List_Open", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "commonui_v_12", symbolId: 76, symbol: "List_Close", child: "", filters: [TimelineFilter.DropShadowFilter(1, 89.9993809572637, 16777215, 1, 1, 1, 1, 3, false, false, false)]},
			{library: "commonui_v_12", symbolId: 227, symbol: "WarehouseForm2", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)]},
			{library: "commonui_v_12", symbolId: 240, symbol: "WarehouseForm", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)]},
			{library: "commonui_v_12", symbolId: 240, symbol: "WarehouseForm", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 14236937, 1, 2, 2, 3.296875, 2, false, false, false)]},
			{library: "water_ui_v_0", symbolId: 27, symbol: "FishUnlockBg", child: "", filters: [TimelineFilter.GlowFilter(16777215, 1, 5, 5, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 27, symbol: "FishUnlockBg", child: "fishName", filters: [TimelineFilter.GlowFilter(16777215, 1, 5, 5, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 27, symbol: "FishUnlockBg", child: "goldText", filters: [TimelineFilter.GlowFilter(15198183, 1, 2, 2, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 27, symbol: "FishUnlockBg", child: "crystalText", filters: [TimelineFilter.GlowFilter(15198183, 1, 2, 2, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 27, symbol: "FishUnlockBg", child: "lvlText", filters: [TimelineFilter.GlowFilter(15198183, 1, 2, 2, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16707328, 1, 5, 5, 1.8984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 33, symbol: "", child: "", filters: [TimelineFilter.GlowFilter(16763904, 1, 9, 9, 1.3984375, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 49, symbol: "HarvestFishFlag", child: "", filters: [TimelineFilter.GlowFilter(13158, 1, 3, 3, 3, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 49, symbol: "HarvestFishFlag", child: "", filters: [TimelineFilter.DropShadowFilter(0, 44.999253346525, 0, 1, 3, 3, 0.5, 1, false, false, false)]},
			{library: "water_ui_v_0", symbolId: 75, symbol: "MCFishTip", child: "growText", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
			{library: "water_ui_v_0", symbolId: 75, symbol: "MCFishTip", child: "stepText", filters: [TimelineFilter.GlowFilter(16777215, 1, 3, 3, 10, 1, false, false)]},
		];
	}
}

/**
 * 解码后的滤镜形态。构造器名与参数序逐字镜像 haxelib swf 3.4.0 的
 * swf.exporters.animate.FilterType（AnimateLibrary.__parseFilters 的
 * 产出型；AnimateTimeline.__updateDisplayObject 按同名构造器把它转成
 * openfl 滤镜）——镜像而非引用：测试线（test.hxml）不带 -lib swf，
 * 且修正逻辑只该消费纯数据形态，不该拉进导出器类型。数值字段全是
 * data.json 序列化值原样（blur/strength/angle 为 FIXED8 折算浮点，
 * 如 89.9993809572637、3.296875，不四舍五入）。
 */
enum TimelineFilter {
	BlurFilter(blurX:Float, blurY:Float, quality:Int);

	ColorMatrixFilter(matrix:Array<Float>);

	DropShadowFilter(distance:Float, angle:Float, color:Int, alpha:Float, blurX:Float, blurY:Float, strength:Float, quality:Int,
		inner:Bool, knockout:Bool, hideObject:Bool);

	GlowFilter(color:Int, alpha:Float, blurX:Float, blurY:Float, strength:Float, quality:Int, inner:Bool, knockout:Bool);
}
