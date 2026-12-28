package shim;

import openfl.filters.BevelFilter;
import openfl.filters.BitmapFilter;
import openfl.filters.BlurFilter;
import openfl.filters.DropShadowFilter;
import openfl.filters.GlowFilter;

/**
 * 位图缓存的高清化补偿（issue #328 的纯逻辑面；write-tests 阶段立契约，
 * implement 原地填实）。
 *
 * 为什么在 shim/：这不是翻译内容，是 openfl 与 Flash 的引擎行为差——
 * Flash 的位图缓存按屏幕实际分辨率生成；openfl 9.5.2 的缓存位图按对象
 * 逻辑尺寸 × `__pixelRatio`（取自 window.scale，真机上为 1）生成，
 * 舞台的整体放大在 `renderer.__worldTransform` 里、不进缓存位图尺寸
 * （openfl 9.5.2 src/openfl/display/DisplayObjectRenderer.hx
 * __updateCacheBitmap：filterWidth = ceil((rect.width + 1) * pixelRatio)，
 * rect 由 __getFilterBounds(rect, __cacheBitmapMatrix) 量自对象本地坐标；
 * __pixelRatio 赋值点 src/openfl/display/Stage.hx:1413
 * `= window.scale`——渲染器走舞台路径；draw 离屏路径同口径见
 * BitmapData.hx:967 `= Lib.current.stage.window.scale`）。真机 1024
 * 逻辑宽放大到 2340 物理像素（k ≈ 2.285，
 * PlayerBox.rasterScale() 同公式），凡走缓存路径的对象先按 1 倍画成小图
 * 再被舞台拉大 k 倍——真机「朦胧感」的根因（issue #328 所有者 2026-12-23
 * 真机反馈，PC 原版对比清晰）。受影响面：所有弹窗（PopUpLayer.addPopUp
 * 给每窗挂 DropShadowFilter——get_cacheAsBitmap 对带滤镜对象恒 true，
 * openfl 9.5.2 DisplayObject.hx:2054-2057）、农场背景
 * （legacy/decompiled/main3_v_221/scripts/module/mainScene/background/
 * BackgroundScreen.as:54 `this.cacheAsBitmap = true`）、作物/地块/道具
 * 图标与带描边的文字。issue 硬约束：只在 src/shim/ 解决，不逐个改翻译类，
 * 不改 haxelib 里的引擎。
 *
 * 本类只装**两个候选方案共享的纯逻辑**（单测受测面，契约由
 * test/shim/CacheHiResTest.hx 钉死）：
 *
 * 1. 密度门 densityFor/shouldIntercept——按舞台倍率 k 决定缓存位图该
 *    按几倍密度生成、以及 shim 该不该介入：
 *    - k > 1（真机放大）：density = k，介入——1x 缓存放大到屏幕必然欠
 *      采样发糊，这正是本单要修的；
 *    - k == 1（html5 与桌面 860 固定窗口）：density = 1，**不介入**——
 *      issue 验收硬行「倍率为 1 的 html5 和桌面逐像素不变」，零干预是
 *      唯一满足「逐像素不变」的形态（连 cacheAsBitmapMatrix/滤镜替换的
 *      恒等写都不做，写入本身即行为差）；
 *    - k < 1（宽于 860 的桌面窗口缩进信箱）：density = 1，不介入——1x
 *      缓存缩小上屏是**过采样**（更锐），按 k 降密度反而制造新发糊，
 *      本单不修不存在的问题；
 *    - k 为 NaN（窗口读数缺失的防御面，PlayerBox.rasterScale 读不到窗口
 *      时本已回 1，NaN 不该到达；裁决登记的保守语义）：density = 1，
 *      不介入——宁可不修也不引入未验证的放大。
 *
 * 2. 滤镜参数缩放 scaleFilter/scaleFilters——缓存位图按 k 倍密度生成
 *    后，位图里 1 像素 = 1/k 逻辑像素，而滤镜的模糊半径与偏移**以像素
 *    计**（issue 原文「滤镜的模糊半径和偏移以像素计，放大后要乘 k，
 *    否则阴影和描边会变细」）：不乘 k 时 k 密度位图里的阴影/描边视觉
 *    粗细变细为原来的 1/k。缩放表（哪些参数乘 k、哪些不动）：
 *    - GlowFilter：blurX/blurY ×k；color/alpha/strength/quality/inner/
 *      knockout 不动（strength 是强度乘数、quality 是迭代档、alpha 是
 *      不透明度——都不是像素量纲）；
 *    - DropShadowFilter：distance/blurX/blurY ×k（distance 即偏移量，
 *      angle 是方向角——distance 乘 k 而 angle 不动，偏移矢量方向不变、
 *      长度同比放大）；color/alpha/strength/quality/inner/knockout/
 *      hideObject 不动；
 *    - BlurFilter：blurX/blurY ×k；quality 不动（裁决登记——翻译代码
 *      未用此型，2026-12-24 全仓普查 src/ 零构造点；同为像素量纲参数
 *      按同一规则缩放是「像素参数乘 k」原则的直接推论，不是行为发明）；
 *    - BevelFilter：distance/blurX/blurY ×k；angle/strength/quality/
 *      highlightColor/highlightAlpha/shadowColor/shadowAlpha/knockout/
 *      type 不动（裁决登记，同 BlurFilter 的普查依据）；
 *    - ColorMatrixFilter/ConvolutionFilter/DisplacementMapFilter/
 *      ShaderFilter 及其余一切类型：原实例透传不动（裁决登记——
 *      ColorMatrix 无像素参数是事实；Convolution/DisplacementMap/
 *      Shader 未在翻译代码出现，其参数语义未逐个考证，保守不动优于
 *      猜错；将来若有模块用到，扩表须先考证该型参数的像素量纲）。
 *    语义细则：
 *    - 返回**新实例**（clone 语义），输入实例绝不改写——滤镜对象的
 *      clone() 在 openfl 9.5.2 逐型实现（DropShadowFilter.hx:254 等），
 *      eval 实测可构造可克隆；
 *    - k <= 1（含 NaN）时原实例透传——与密度门同闸，连克隆都不做；
 *    - 缩放后的 blur 封顶 255（openfl 值域上界；#437 修复要求 3 的
 *      内存兜底，见 capBlur 头注）；distance 不封（无值域文档）；
 *    - scaleFilters 对数组逐项映射、保序保长；数组本身不被改写；k <= 1
 *      时返回原数组引用（恒等即零变更）；null 入 null 出（openfl 用
 *      null 数组表示「无滤镜」，filters 读写契约）；数组内 null 元素
 *      原样透传（防御面，裁决登记）。
 *
 * —— 明确不进本契约的面（implement 自决 + issue 验收归渲染探针/真机）——
 * - 方案选型：issue 列了两个候选（cacheAsBitmapMatrix 按 k 倍缩放 /
 *   渲染器 __pixelRatio 设为 k）并要求「先在真机或等比放大的环境确认
 *   机制再选」；offsetX/offsetY 错位坑（cacheAsBitmapMatrix 分支引擎把
 *   k 空间的偏移直接加在逻辑位上）与裁剪区/CairoTextField 的验证义务
 *   都是 implement 的探针面。本契约只钉两案共享的密度门与滤镜缩放表，
 *   不替 implement 预选；
 * - 对象级接线：哪些对象介入（get_cacheAsBitmap 对带滤镜对象恒 true，
 *   DisplayObject.hx:2054——枚举口径与引擎一致即可覆盖弹窗族）、写入
 *   是持久还是逐帧事务、重复施加的幂等手段、install 接线与目标闸
 *   （html5 恒 1 不介入是密度门的直接推论）；
 * - 渲染验收：issue 验收第 1 条「舞台倍率约 2.285 时带滤镜容器与
 *   cacheAsBitmap 容器里文字/矢量边缘的清晰度量化判据」属渲染面——
 *   eval 单测无渲染通道（单测纪律不碰显示树渲染），按 #107/#323 先例
 *   归 implement 的 tools/ 探针 + CI/真机；
 * - 显存/帧率估算（issue 验收第 4 条，k² ≈ 5.2 倍缓存面积）归 PR 说明。
 *
 * —— implement 阶段（2026-12-24）补记：方案选型与接线裁决 ——
 *
 * **两候选都被引擎级缺陷堵死之外选了 __pixelRatio**，逐条核实记录：
 *
 * 1. `cacheAsBitmapMatrix` 候选（方案 A）**结构性错位不可用**：
 *    DisplayObjectRenderer.hx:491-500 非恒等支把 `offsetX/offsetY`
 *    （k 空间量出的滤镜边界）直接加进父空间的 tx/ty，摆放误差
 *    = offset·(1 − s/k)·k 设备像素（s 为对象在父级的缩放，普遍 1），
 *    内容边界为负（阴影滤镜恒如此）必错位；用户矩阵的平移分量被
 *    :365-367 `tx=0/ty=0` 无条件清零，无解空间。原文照抄 issue 的
 *    「没有除以 k」一致，弃。
 * 2. `__pixelRatio` 候选（方案 B）**裁剪区除法随附一坑**：OpenGLRenderer
 *    裁剪（:772/:843/:1014-1018 `clipRect / __pixelRatio`）以
 *    `context.__backBufferWantsBestResolution` 为闸。该闸语义是
 *    「backbuffer 已按 window.scale 放大、clip 是物理像素需除回逻辑」
 *    ——而 Stage 创建 context 时恒传 true（Stage.hx:1386/:3671 的
 *    wantsBestResolution 实参），pixelRatio 乘 k 后裁剪被除成 1/k
 *    逻辑尺寸、scrollRect 裁剪族（FarmLayer 视口）整屏裁废。**裁决：
 *    把该 flag 置 false**——glScissor 入参本来就是帧缓冲物理像素，
 *    不除才是恒正确；flag=false 后裁剪与 pixelRatio 完全解耦。
 *    configureBackBuffer 每次调用都重写该 flag（Context3D.hx:611/:676），
 *    Stage.__resize 每帧检查重调（:3664-3673），故接线每帧重申。
 *    BitmapData.hx:3237-3245 的 fillRect 除法以 window.scale 为除数
 *    与 flag 同闸：真机 window.scale=1 除不除无差，html5 本 shim 不介入
 *    （密度门 k=1 恒等）零影响。
 * 3. pixelRatio=k 的**其他消费点逐个核实为放大锐化方向**：
 *    - 缓存子渲染器尺寸/内部栅格化同源同值（:378/:561/:563 三处一致，
 *      引擎设计如此）；
 *    - 未缓存文本的 GL 路径经 Context3DTextField 拷给软件渲染器
 *      （Context3DTextField.hx:20），CairoTextField 按 pixelRatio 倍率
 *      出文字位图——真机上未缓存文字（如工具栏）同样从 1x 栅格化升到
 *      k 倍，方向与 issue 目标一致（更锐，非新增糊）；
 *    - Context3DGraphics 矢量族走 GPU 三角形不读 pixelRatio，不受影响。
 *
 * **滤镜缩放的对象级接线**（scanObject 静态面 + CacheHiResRuntime 实例面）：
 * 引擎滤镜在缓存位图里按像素生效（applyFilter 在 cache 空间），密度 k 后
 * 视觉粗细变细为 1/k——须把 blur/distance 乘 k（issue 原文验收行）。
 * 每帧 EXIT_FRAME 扫描（挂钩点裁决：priority 只在同一 dispatcher 内
 * 排序，广播按注册序跨 dispatcher 派发——ENTER_FRAME 挂钩对每帧重写
 * 滤镜的对象（实存 ResearchWin 呼吸 glow）会被同帧重写覆盖成永久变细；
 * EXIT_FRAME 在三广播连发段最末、渲染之前，一切帧内写入必先落定。
 * 完整论证在 CacheHiResRuntime 类头帧序节）；幂性靠「写入值的签名」
 * 对账：set_filters 会逐项 clone
 * （DisplayObject.hx:2092-2117），实例同一性不可用，值签名可用——引擎
 * 克隆保值，签名不变即上次写入未被游戏覆盖，跳过；变了按现值当基值
 * 重缩放重写。**读回面（2026-12-27 #437 修订，旧登记作废）**：旧版登记
 * 「全仓普查无读回改写、出现再裁决」——那次普查只看了翻译代码，漏了
 * src/shim/（TouchInputRuntime 辉光三写点恰是「读 filters → 增删一枚 →
 * 整组写回」形态，k>1 时读到缩放值写回 → 签名变化 → 整组再乘 k，
 * 10 帧一复扫每轮翻倍，blur 6 → 1952、缓存位图 ≈3.4GB，真机闪退）。
 * 化解：条目侧记**未缩放基值**（CacheHiResRuntime.bases + recentSigs
 * 行携带基值），读改写方经 CacheHiResRuntime.baseFiltersFor 取基值
 * 读取（三写点已接）；**新规则**——任何会读 filters/__filters 的代码
 * （含未来的 src/shim/）必须三选一：要基值走 baseFiltersFor、按值域
 * 双兼容匹配（PopUpShadowPadRuntime 先例）、或保证帧序先于本扫描跑
 * （TimelineGlowRuntime 顺序契约），读回面不再视作无人消费。只有透传型滤镜的对象整体跳过（无可缩放参数，
 * 零干预）。注册表逐帧剪除不在树上的对象，窗口生命周期内无泄漏——
 * 剪除的第二重坑（离树对象身上的引擎克隆保持已缩放值，复用实例再
 * 入树会被 entryless 重扫叠乘）由 CacheHiResRuntime.recentSigs 缩放
 * 记忆防住（该字段头注有完整论证）。
 * BitmapData.draw 离屏路径自建 pixelRatio=1 的渲染器（BitmapData.hx:967）。
 * 被 draw 的树上对象若带 shim 已缩放的像素量纲滤镜，缩放值在 1x 密度
 * 里栅格化——截获产物里该滤镜渲染得比真实视觉粗约 k 倍（相对截获的
 * 逻辑尺度）。draw 消费面普查（2026-12-24 复查，全仓 src/）：
 *    - 无暴露：Scale9Skin/S9bmp 九宫格皮肤切件、ResourceManager（ loader
 *      新载内容未入树、无 shim 缩放滤镜）；
 *    - 无观察面：Debug.bitmap（LocalConnection shim 空体，位图无处上报）；
 *    - 死码：DiyScene.makeMirror（原版 Master2 亦无调用方，全 legacy
 *      scripts 零调用点）；
 *    - 暴露面（k>1 时截获产物滤镜偏粗）：
 *      a) TweenEffect/Move.getSnap 过渡快照——**现行可达**：BaseWindow
 *         构造链 effect=Move（TitleWindow 的 popUpEffect 原版即恒 null
 *         未赋值，BaseWindow 后置赋值生效），PopUpLayer 关窗走
 *         EffectManager.Out→Move.Out→getSnap，快照绘制于 shim 已缩放
 *         阴影在树期间——弹窗关闭过渡位图里的阴影粗约 k 倍（开窗反向
 *         不受影响：addPopUp 每次先重写未缩放滤镜再快照）。过场淡变
 *         短暂，属瞬态失真；
 *      b) QuickShootController.buildPreview（农场场景翻拍）与
 *         ToolCommand.drawPic（牧场场景翻拍，legacy 调用方
 *         QuickShootWindow.as:164）——场景内悬停 glow 件
 *         （rollOverFilter 族 GlowFilter(…,10,10)：ProductContainer/
 *         GrassCutter/InsectScene/BBScene/Hunter/WildAnimal 悬停写入）
 *         点亮恰在截屏瞬间时截获产物 glow 偏粗；两 quickshoot 链路当前
 *         休眠交付未接线（牧场侧 QuickShootWindow 为签名 stub），接线
 *         后即达；悬停由触屏长按合成 ROLL_OVER 触发，android 可达。
 *    shim 无法在 draw 路径甄别并还原滤镜值（离屏渲染器是引擎内部自建，
 *    改引擎被 issue 明令禁止）——登记为已知边缘不修：触发条件苛刻（悬停
 *    glow 点亮恰在截屏瞬间/滤镜件入过渡快照）、范围有界（单张截获产物）。
 *
 * **install 不做编译期目标闸**（与 TouchInput 的 #if android 不同）：
 * 运行时密度门本身就是「k=1 零干预」的语义保证——html5/桌面逐像素不变
 * 靠 densityFor 恒等落实，同一份代码路径在 html5 冒烟里被实测，比编译
 * 期分叉少一层「测的和跑的不是同一份」。
 */
class CacheHiRes {
	/**
	 * 缓存位图的目标密度倍数：k > 1 → k；k <= 1 或 NaN → 1.0。
	 * k = 舞台倍率（1 设备像素 ÷ 1 逻辑像素，PlayerBox.rasterScale()
	 * 同口径；html5/桌面 860 固定窗恒 1，真机 2340 宽屏 ≈ 2.28515625）。
	 * 语义与出处见类头「密度门」节。
	 */
	public static function densityFor(k:Float):Float {
		if (!(k > 1)) return 1.0; // 含 NaN：!(NaN > 1) 为 true，保守不介入
		return k;
	}

	/**
	 * shim 是否该介入缓存路径：等价于 densityFor(k) != 1.0（k > 1 才介入；
	 * k == 1 逐像素不变是硬验收、k < 1 无糊可修、NaN 保守不介入——语义与
	 * 出处见类头「密度门」节）。
	 */
	public static function shouldIntercept(k:Float):Bool {
		return densityFor(k) != 1.0;
	}

	/**
	 * 单个滤镜按密度倍率 k 缩放像素量纲参数（缩放表见类头「滤镜参数
	 * 缩放」节）。返回新实例、输入不改写；不在缩放表的类型与 k <= 1
	 * （含 NaN）时原实例透传。
	 */
	public static function scaleFilter(filter:BitmapFilter, k:Float):BitmapFilter {
		if (filter == null) return null;
		// 恒等闸：k <= 1 与 NaN 原实例透传（!(k > 1) 对 NaN 为 true——
		// 与密度门同一道闸，连克隆都不做）
		if (!(k > 1)) return filter;
		if (Std.isOfType(filter, GlowFilter)) {
			var f = cast(filter, GlowFilter);
			return new GlowFilter(f.color, f.alpha, capBlur(f.blurX * k), capBlur(f.blurY * k), f.strength, f.quality, f.inner, f.knockout);
		}
		if (Std.isOfType(filter, DropShadowFilter)) {
			var f = cast(filter, DropShadowFilter);
			return new DropShadowFilter(f.distance * k, f.angle, f.color, f.alpha, capBlur(f.blurX * k), capBlur(f.blurY * k), f.strength,
				f.quality, f.inner, f.knockout, f.hideObject);
		}
		if (Std.isOfType(filter, BlurFilter)) {
			var f = cast(filter, BlurFilter);
			return new BlurFilter(capBlur(f.blurX * k), capBlur(f.blurY * k), f.quality);
		}
		if (Std.isOfType(filter, BevelFilter)) {
			var f = cast(filter, BevelFilter);
			return new BevelFilter(f.distance * k, f.angle, f.highlightColor, f.highlightAlpha, f.shadowColor, f.shadowAlpha, capBlur(f.blurX * k),
				capBlur(f.blurY * k), f.strength, f.quality, f.type, f.knockout);
		}
		// 缩放表外的一切类型（ColorMatrix/Convolution/DisplacementMap/Shader
		// 及未知型）：原实例透传——参数语义未考证，保守不动优于猜错（类头裁决）
		return filter;
	}

	/**
	 * 缩放后 blur 的上限兜底（// issue #437 修复要求 3）：openfl 滤镜文档
	 * 标明 blur 有效范围 0 到 255（GlowFilter.hx:84/:91、DropShadowFilter.hx
	 * :86/:92、BlurFilter.hx:75/:82，9.5.2 容器内核实；BevelFilter.hx 无该
	 * 文档行，但引擎按 blur 量滤镜边界 padding 与三型同源、失配外扩同形，
	 * 按同规则封顶——裁决登记）。这是**内存兜底不是视觉参数**：识别失配类
	 * 缺陷（#437 形态）会让 blur 指数外扩（issue 表：blur 854 → 位图
	 * ≈680MB、blur 1952 → ≈3.4GB），封在引擎值域内让任何未来同类失配停在
	 * 可分配范围、不再涨到耗尽纹理内存。distance 不在兜底内——它无值域
	 * 文档且是偏移量不是半径，#437 测试节明文「照缩放表乘不封」。
	 */
	static function capBlur(v:Float):Float {
		return v > 255 ? 255 : v;
	}

	/**
	 * 滤镜数组逐项映射 scaleFilter：保序保长、不改写输入数组；k <= 1
	 * （含 NaN）返回原数组引用；null 入 null 出；null 元素原样透传。
	 */
	public static function scaleFilters(filters:Null<Array<BitmapFilter>>, k:Float):Null<Array<BitmapFilter>> {
		if (filters == null) return null;
		if (!(k > 1)) return filters; // 恒等闸：连新数组都不建，原引用返回
		var out = new Array<BitmapFilter>();
		for (f in filters) {
			out.push(scaleFilter(f, k));
		}
		return out;
	}
}
