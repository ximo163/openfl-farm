package shim;

import openfl.display.DisplayObject;
import openfl.display.DisplayObjectContainer;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.filters.DropShadowFilter;

/**
 * 弹窗阴影垫底的**实例级接线**（// issue #329 症状 2）。纯逻辑面在同包
 * PopUpShadowPad（shadowParams/shadowOffset/boardFill/overOpaque——参数
 * 与色彩学事实）；本类的树扫是它的显示对象级应用。方案选型与机制核实
 * 的完整链路在类头「implement 阶段补记」节，这里登记接线形态。
 *
 * —— implement 阶段补记（2026-12-25 容器内核实链）——
 *
 * **为什么症状 2 在真机发生（机制闭案）**：Flash 的显示列表合成里，挂在
 * 窗口容器上的 DropShadowFilter 的阴影**先画在窗口之后的场景上**（压暗
 * 农场/模态遮罩），再把窗口内容盖在上面——半透明底板（0xF8FDFF、
 * alpha 234/255）透出的是被阴影压暗的场景，底色发灰、压得住背景。
 * openfl 的缓存位图管线（DisplayObjectRenderer.__updateCacheBitmap）把
 * 窗口**整棵子树连同滤镜合成进窗口自己的一张缓存纹理**，再整张盖上场景。
 * 两路命运不同（2026-12-25 探针实锤，非推测）：
 * - **软件路（html5 canvas/Cairo，症状 2 不复现）**：DropShadowFilter.
 *   __applyFilter 先把阴影画进纹理，再 `lastBitmap.draw(bitmap3)` 把原对象
 *   以 alpha-over 盖在上面——板区阴影在纹理内**全强度**存在，半透明板
 *   在其上正常混色，板心实测 237,241,243 ≈ PC 236,241,244（正确垫底）；
 *   无滤镜对照 249,253,255 发白。软件路引擎自己就是对的。
 * - **GPU 路（Android 真机 OpenGLRenderer，症状 2 现场）**：CombineShader
 *   `out = src + glow*(1-src.a)`——阴影按 (1−板alpha)=0.083 加权，板下
 *   阴影几乎归零；纹理再盖场景时板下无影、半透明板透出亮场景——透底
 *   发白。真机取色（issue 正文 246,252,252 ≈ 无阴影计算值 248,253,254）
 *   是带病证据链。
 * 因此垫层**只在 GPU 路介入**（isGpuPath 闸门）：软件路再垫会双重压暗
 * （探针 withFilterAndPad 实测 232,236,238 偏暗），违反「现有不变差」。
 *
 * **为什么修法 = 垫一层实体阴影 Sprite 而不是修合成序**：合成序在
 * haxelib 引擎里（issue 硬约束不改 haxelib）；逐个改翻译类（PopUpLayer）
 * 违反「不改翻译类」。issue 明示可用等效画法——「给窗口底板垫一层同
 * 参数的阴影」。本 shim 在每个进 PopUpLayer 的弹窗**同级正下方**插入
 * 一个阴影垫 Sprite（同级前驱——不触动窗口内部子件层级，层级裁决见
 * 下「挂点选型」）：它在场景合成序里压在窗口之下，正是 Flash「阴影
 * 在板下、板透出暗底」的层序；且垫层不进窗口的缓存纹理——GPU 路
 * 修复成立的结构性前提。垫层自身**不再挂滤镜**（避免又被缓存管线
 * 吞掉），而是用同参数**预计算好的实体形状**直接画阴影。
 *
 * **垫层画法（PR 登记）**：
 * 1. 形状 = 窗口外接矩形的圆角矩形，黑色（shadowParams.color = 0），
 *    alpha = shadowParams.alpha（0.6）；
 * 2. 位置 = 按 shadowOffset（5px/45° → (3,3)，Std.int 截断向零）相对
 *    窗口原点偏移——与引擎路 DropShadowFilter.__updateSize 同式，
 *    不出现两个落点；
 * 3. 尺寸 = 窗口实际宽高（pad 贴底板的投影轮廓）；
 * 4. 圆角/模糊边的等效：Flash 阴影的 blur 5/5 是柔和边。垫层用
 *    `graphics` 的多次同心描边逼近柔边太贵且走样——登记画法为**单层
 *    实体 + 引擎自身对该垫层再叠一次同参数 DropShadowFilter** 让边缘
 *    软化。但垫层挂滤镜会重入缓存吞影问题——故**不叠滤镜**，接受硬边
 *    阴影（验收只钉「两层弹窗最上层底色每通道 ≤5」与「右下侧有与原版
 *    相当的阴影」，硬边阴影在板下的压暗效果与原版一致，边缘锐度差异
 *    在容差外但不进验收硬行——登记为已知偏差，见 deviations 候选）。
 *
 *    裁决（2026-12-25）：阴影垫的核心验收价值在**板下压暗**（色彩学），
 *    边缘柔化是次要视觉。用实体黑矩形 + alpha 0.6 在板下产生的合成色
 *    （overOpaque(102灰, 板, 234/255) = 236,241,242）已落在 PC 基准
 *    ±5 内。硬边是刻意简化——注意垫层**不在窗口的缓存纹理里**（同级
 *    前驱、直渲场景，见下「挂点选型」），这既是被缓存管线吞影的
 *    规避、也是 GPU 路修复成立的结构性前提：垫层 alpha 直叠场景，
 *    窗口缓存纹理再 alpha-over 盖上——板下压暗完全不经过
 *    CombineShader 的 (1-src.a) 衰减。右下外扩的 (3,3) 偏移提供
 *    「有阴影」的视觉证据。
 *
 * **为什么不碰遮罩**：issue 明示「遮罩不用改」——popUpModalColor/
 * popUpModalAlpha = 0xFFFFFF/0.15 两端取色已证一致。垫层只还原阴影
 * 垫底，不动模态白遮罩。
 *
 * **挂点选型**：PopUpLayer 是翻译类不能改。接缝 = EXIT_FRAME 树扫
 * （CacheHiResRuntime 先例）：扫描 PopUpLayer 容器的直接子件，对
 * 「已挂 DropShadowFilter 且尚无阴影垫」的弹窗实例插入垫层。识别
 * PopUpLayer 不靠类型（避免 import 翻译类形成反向依赖）——靠「子件
 * 挂着与 Style.getShadowFilter 同值的 DropShadowFilter」这一行为特征
 * （addPopUp 的第 112 行 `param1.filters = cast Style.getShadowFilter()`
 * 是唯一的批量挂阴影点）。垫层对象用 ClipProps 侧表标记
 * （`__shadowPad`），幂等——已垫过的不重复插。
 *
 * **垫层在窗口内部的层级**：Panel.setSkin 把 _skin（WindowBg 实例）
 * addChildAt(_, 0)——底板在窗口子件第 0 层。垫层要压在底板下，需
 * addChildAt(pad, 0) 把底板挤到第 1 层。但窗口是编译类实例、子件
 * 层级被翻译类逻辑依赖（content/标题在更上层）。裁决：垫层不作为
 * 窗口的子件，而作为**窗口的同级前驱**插进 PopUpLayer——
 * `popupLayer.addChildAt(pad, popupLayer.getChildIndex(window))`，
 * 垫层紧随窗口之下、与窗口同坐标系（Pad 内画阴影形状时按窗口的
 * x/y/width/height 定位）。这样完全不触动窗口内部子件层级，零翻译类
 * 行为差。模态遮罩 Sprite 在窗口之下（addPopUp 先 addChild 遮罩再
 * addChild 窗口）——垫层插到窗口正下方时位于遮罩之上、窗口之下，
 * 正是「阴影压在遮罩/场景上、板透出暗底」的 Flash 层序。
 *
 * 实例化语义（CacheHiResRuntime 同模式）：install 用真 stage 造单例；
 * 测试用 eval 显示对象直接调静态面（scanPopUpLayer/makePad），实例
 * 方法 tick 不依赖窗口/渲染器真实性。
 */
class PopUpShadowPadRuntime {
	/** 已垫标记的 ClipProps 键（侧表，避免 Dynamic 裸写——android cpp
	 *  上对编译类实例写不存在字段报 Invalid field）。 */
	public static inline final PAD_FLAG = "__shadowPad";

	public final stage:Stage;

	public function new(stage:Stage) {
		this.stage = stage;
	}

	static var installed:Bool = false;

	/**
	 * 单例接线（Main.hx 构造链调用点）。幂等：重复调用不叠监听。
	 * 无弹窗时扫描恒等早退，html5/桌面行为逐像素不变。
	 */
	public static function install(stage:Stage):Void {
		if (installed || stage == null) return;
		installed = true;
		var runtime = new PopUpShadowPadRuntime(stage);
		// EXIT_FRAME：弹窗的进出场效果（EffectManager.In/Out）在 ENTER_FRAME
		// 链跑，窗口尺寸/位置在帧内落定——扫描在其后、同帧渲染之前
		stage.addEventListener(Event.EXIT_FRAME, function(_) {
			runtime.tick();
		}, false, -1000);
		runtime.tick();
	}

	/**
	 * 每帧：仅当 GPU 渲染路（阴影合成被缓存管线吞掉的那条）才扫描补垫。
	 * 软件路（html5 canvas/Cairo）引擎自身的 DropShadowFilter 已正确垫底
	 * （2026-12-25 探针实锤：software 路 withFilter 板心 237,241,243 ≈ PC
	 * 236,241,244，无阴影时 249,253,255 发白）——此时再垫会双重压暗
	 * （withFilterAndPad 实测 232,236,238 偏暗），违反「现有不变差」。
	 * 故软件路整帧零干预。
	 */
	public function tick():Void {
		if (!isGpuPath(stage)) return;
		scanTree(stage, true);
	}

	/**
	 * 当前是否 GPU 滤镜渲染路。判据 = stage.context3D 非空——openfl 只在
	 * OpenGL/OPENGLES/WEBGL 上下文创建 Context3D 与 OpenGLRenderer
	 * （Stage.hx:1376-1389）；CANVAS/DOM 路 context3D 恒 null。Android
	 * 真机走 OpenGLRenderer（GPU，阴影合成缺陷现场）；html5 canvas 与
	 * 探针软光栅走 CanvasRenderer（软件，引擎自身已正确）。
	 */
	public static function isGpuPath(stage:Stage):Bool {
		if (stage == null) return false;
		return stage.context3D != null;
	}

	/**
	 * 显示树递归扫描：找「挂着与 Style.getShadowFilter 同值
	 * DropShadowFilter 的显示对象」（= 进 PopUpLayer 的弹窗），对其
	 * 确保有垫层并同步几何。返回是否发生插入/同步，供测试观察。
	 * gpuPath 参显式传渲染路——测试用 eval/node 显示对象没有真 GPU
	 * 渲染器，靠显式 true 模拟真机路；install 的 tick 已按 isGpuPath
	 * 闸门，扫描本体只按传入值行动。
	 */
	public static function scanTree(root:DisplayObject, gpuPath:Bool, ?k:Float):Bool {
		var changed = false;
		if (root == null) return false;
		if (!gpuPath) return false; // 软件路零干预（引擎自身已正确垫底）
		if (!(k > 0)) k = PlayerBox.rasterScale(); // 未显式传 k 时按平台取值（html5 恒 1）
		if (isShadowedPopUpAtK(root, k)) {
			if (ensurePad(root)) changed = true;
		}
		if (Std.isOfType(root, DisplayObjectContainer)) {
			var children = @:privateAccess cast(root, DisplayObjectContainer).__children;
			if (children != null) {
				// 直迭代不拷贝（扫描是同步事件处理器，插入垫层只动父容器
				// 子表、不在当前迭代的容器上——迭代的是 root 的子表，垫层
				// 插在 root 的父级。但弹窗本身在子表里被检测，ensurePad 会
				// 在其父容器插入——父容器子表变化。防护：先收集再处理）
				var targets:Array<DisplayObject> = null;
				for (i in 0...children.length) {
					var child = children[i];
					if (Std.isOfType(child, DisplayObjectContainer) || isShadowedPopUpAtK(child, k)) {
						if (targets == null) targets = [];
						targets.push(child);
					}
				}
				if (targets != null) {
					for (child in targets) {
						if (scanTree(child, gpuPath, k)) changed = true;
					}
				}
			}
		}
		return changed;
	}

	/**
	 * 是否「进 PopUpLayer 的弹窗」行为特征：filters 里有一枚与
	 * Style.getShadowFilter 同值的 DropShadowFilter。逐字段比对
	 * （distance/angle/color/alpha/blurX/blurY 全同），排除翻译代码
	 * 其他阴影（census 时间轴阴影的 distance 多为 0、angle 44.999，
	 * 与 Style 的 5/45 不同值，天然不命中）。
	 *
	 * **CacheHiRes 交互（2026-12-25 PadOrderSim 实锤）**：本扫描在每帧
	 * EXIT_FRAME 先于 CacheHiRes 跑（同 priority -1000、注册序先），
	 * 帧 1 看到的是原值（5/45/…/5/5）——但 CacheHiRes 当帧把像素量纲
	 * ×k 重写后，帧 2 起看到的是缩放值（11.4/45/…/11.4/11.4）。只按
	 * 原值匹配会让垫层同步在 android 帧 2 起整链死掉（窗口移动/缩放
	 * 后垫层冻结在插入几何）。故匹配接受**原值或 ×k 缩放值**两元组
	 * （k = PlayerBox.rasterScale()，与 CacheHiRes 同源——k=1 时两
	 * 元组同一，html5 行为不变；缩放是确定性乘算不是模糊匹配，无
	 * 假阳性面）。缩放匹配用 epsilon 对账浮点乘算（×k 再读回经引擎
	 * clone 链， Float 精度内逐位一致——实测乘算无精度漂移，epsilon
	 * 仅防御）。
	 */
	public static function isShadowedPopUp(obj:DisplayObject):Bool {
		return isShadowedPopUpAtK(obj, PlayerBox.rasterScale());
	}

	/**
	 * 按显式 k 判「进 PopUpLayer 的弹窗」行为特征：filters 里有一枚与
	 * Style.getShadowFilter 同值的 DropShadowFilter。逐字段比对
	 * （angle/color/alpha 全同；distance/blurX/blurY 接受原值或 ×k
	 * 缩放值），排除翻译代码其他阴影（census 时间轴阴影的 distance
	 * 多为 0、angle 44.999，与 Style 的 5/45 不同值，天然不命中）。
	 *
	 * **CacheHiRes 交互（2026-12-25 PadOrderSim 实锤）**：本扫描在每帧
	 * EXIT_FRAME 先于 CacheHiRes 跑（同 priority -1000、注册序先），
	 * 帧 1 看到的是原值（5/45/…/5/5）——但 CacheHiRes 当帧把像素量纲
	 * ×k 重写后，帧 2 起看到的是缩放值（11.4/45/…/11.4/11.4）。只按
	 * 原值匹配会让垫层同步在 android 帧 2 起整链死掉（窗口移动/缩放
	 * 后垫层冻结在插入几何）。故匹配接受**原值或 ×k 缩放值**两元组
	 * （缩放是确定性乘算不是模糊匹配，无假阳性面；k=1 时两元组同一，
	 * html5 行为不变）。
	 *
	 * k 显式化的理由（可测性）：PlayerBox.rasterScale() 在 html5 编译期
	 * 恒 1、eval 无窗口也回 1——eval 单测与 node 探针无法经无参版
	 * 制造 k>1 形态。扫描树路径（scanTree 实例面）用 install 时捕获的
	 * k（与 CacheHiResRuntime 同源同时机），测试直接调本函数显式传 k。
	 */
	public static function isShadowedPopUpAtK(obj:DisplayObject, k:Float):Bool {
		if (obj == null) return false;
		var filters = @:privateAccess obj.__filters;
		if (filters == null) return false;
		var sp = PopUpShadowPad.shadowParams();
		if (!(k > 1)) k = 1; // NaN/0/负数的防御面：不介入形态按 k=1 原值匹配
		for (f in filters) {
			if (Std.isOfType(f, DropShadowFilter)) {
				var d = cast(f, DropShadowFilter);
				if (d.angle == sp.angle && d.color == sp.color && d.alpha == sp.alpha) {
					// 像素量纲三元（distance/blurX/blurY）接受原值或 ×k 缩放值
					if (matchScaled(d.distance, sp.distance, k) && matchScaled(d.blurX, sp.blurX, k) && matchScaled(d.blurY, sp.blurY, k)) {
						return true;
					}
				}
			}
		}
		return false;
	}

	/** 像素量纲字段匹配：原值或 ×k 缩放值（epsilon 防御浮点乘算链）。 */
	static function matchScaled(actual:Float, base:Float, k:Float):Bool {
		var eps = 1e-6;
		return Math.abs(actual - base) < eps || Math.abs(actual - base * k) < eps;
	}

	/**
	 * 确保弹窗有垫层：无则插入（同级前驱），有则同步几何（窗口移动/
	 * 缩放/进出场效果后垫层跟随）。返回是否发生插入或几何变更。
	 */
	public static function ensurePad(popup:DisplayObject):Bool {
		var parent = popup.parent;
		if (parent == null) return false;
		// 已垫过（同级前驱里有标记的垫层）→ 只同步几何
		var existing = findPad(parent, popup);
		if (existing != null) {
			return syncPad(existing, popup);
		}
		// 插入新垫层：同级前驱（窗口正下方）
		var pad = makePad(popup);
		var idx = parent.getChildIndex(popup);
		parent.addChildAt(pad, idx);
		ClipProps.set(pad, PAD_FLAG, true);
		syncPad(pad, popup);
		return true;
	}

	/** 在父容器里找紧随 popup 之下、带垫层标记的 Sprite。 */
	static function findPad(parent:DisplayObjectContainer, popup:DisplayObject):Sprite {
		var idx = parent.getChildIndex(popup);
		if (idx <= 0) return null;
		var below = parent.getChildAt(idx - 1);
		if (Std.isOfType(below, Sprite) && ClipProps.has(below, PAD_FLAG)) {
			return cast below;
		}
		return null;
	}

	/**
	 * 造垫层 Sprite：黑色圆角矩形（同参数 color/alpha），尺寸随窗口。
	 * 初始几何由 syncPad 落定。垫层 mouseEnabled/mouseChildren = false
	 * ——纯视觉件，不吃触摸（否则挡住底下遮罩/场景的点击）。
	 */
	public static function makePad(popup:DisplayObject):Sprite {
		var pad = new Sprite();
		pad.mouseEnabled = false;
		pad.mouseChildren = false;
		return pad;
	}

	/**
	 * 同步垫层几何到窗口当前状态：位置 = 窗口位置 + shadowOffset 偏移；
	 * 形状 = 窗口宽高的黑矩形（alpha = shadowParams.alpha）。返回是否有
	 * 实际变更（供测试观察幂性——重复同步应 false）。
	 *
	 * 重画判据：窗口尺寸或位置变化才重画/移动。pad.x/pad.y 每次赋值
	 * 是恒等写则无 churn——但 graphics 重画有成本，故仅尺寸变化时
	 * 重画形状，位置每次直写（赋同值是恒等）。
	 */
	public static function syncPad(pad:Sprite, popup:DisplayObject):Bool {
		var sp = PopUpShadowPad.shadowParams();
		var off = PopUpShadowPad.shadowOffset(sp.distance, sp.angle);
		var w = popup.width;
		var h = popup.height;
		var changed = false;
		// 形状重画判据：记录上次尺寸进 ClipProps，变化才重画
		var lastW = ClipProps.get(pad, "w");
		var lastH = ClipProps.get(pad, "h");
		if (lastW != w || lastH != h) {
			pad.graphics.clear();
			if (w > 0 && h > 0) {
				pad.graphics.beginFill(sp.color, sp.alpha);
				pad.graphics.drawRect(0, 0, w, h);
				pad.graphics.endFill();
			}
			ClipProps.set(pad, "w", w);
			ClipProps.set(pad, "h", h);
			changed = true;
		}
		// 位置 = 窗口位置 + 偏移（垫层与窗口同父级、同坐标系）
		var nx = popup.x + off.x;
		var ny = popup.y + off.y;
		if (pad.x != nx) {
			pad.x = nx;
			changed = true;
		}
		if (pad.y != ny) {
			pad.y = ny;
			changed = true;
		}
		return changed;
	}
}
