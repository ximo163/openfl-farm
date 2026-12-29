package shim;

import com.qzone.qui.managers.PopUpLayer;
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
 * 5. **已知偏差二条（PR 登记全文，deviations 候选——登记型）**：
 *    - 硬边：垫层是硬边矩形，Flash 原版是 blur 5/5 柔边（上文裁决）。
 *    - **右下双重阴影（round 1 补披露）**：窗口自己的引擎滤镜**不摘**
 *      （摘了要改翻译类/制造窗口闪变），GPU 路上它在窗口缓存纹理
 *      **外圈**仍全强度画软阴影（窗外 src.a=0，CombineShader 不过
 *      衰减）——垫层矩形在窗右下 (3,3) 偏移处与这圈引擎软阴影叠加，
 *      右下比原版**略浓**（原版只有一圈软阴影；修复后是软阴影+硬边
 *      垫的组合）。板下方向不受影响（引擎阴影被 (1−板alpha) 衰减到
 *      近零，板下压暗由垫层独撑——这正是修复的本意）。验收钉「右下
 *      侧有与原版相当的阴影」——双重叠加只会更浓不会消失，方向上
 *      安全；浓出程度在真机验收对照片里核对。
 *
 * **为什么不碰遮罩**：issue 明示「遮罩不用改」——popUpModalColor/
 * popUpModalAlpha = 0xFFFFFF/0.15 两端取色已证一致。垫层只还原阴影
 * 垫底，不动模态白遮罩。
 *
 * **挂点选型**：PopUpLayer 是翻译类不能改。接缝 = EXIT_FRAME 树扫
 * （CacheHiResRuntime 先例）：扫描显示树，对「父容器确为 PopUpLayer 且
 * 挂着与 Style.getShadowFilter 同值 DropShadowFilter、尚无阴影垫」的弹窗
 * 实例插入垫层（addPopUp 的第 112 行 `param1.filters = cast
 * Style.getShadowFilter()` 是唯一该垫的挂点）。垫层对象用 ClipProps 侧表
 * 标记（`__shadowPad`），幂等——已垫过的不重复插。
 *
 * —— review-impl round 1 驳改（round 2 落地，2026-12-25）——
 *
 * attempt 1 被驳回的两条代码级缺陷（契约已由 write-tests 回炉钉死在
 * test/shim/PopUpShadowPadLifecycleTest，13 断言对 attempt 1 即红）：
 *
 * 1. **载体甄别（缺陷 2：值元组匹配的假阳性面）**：同值元组在移植代码
 *    有**三处**挂点——PopUpLayer.hx:112（addPopUp，唯一该垫的点）、
 *    ToolTip.hx:81（QUI 工具提示 setSkin，真机经 #291 长按悬停合成真实
 *    显示）、FarmLandController.hx:324（PlaneWindow 直挂 stage）。值匹配
 *    无法区分三者：tooltip 底下被塞全包围盒硬黑方块（ToolTipSkin 圆角
 *    透明角+3px 外扩全是黑边），在没有病灶的地方制造 Artifact——而
 *    tooltip 的外圈阴影在 GPU 路本来就画得对（窗口纹理外 src.a=0，
 *    CombineShader 全强度）。修法 = 甄别按**父容器身份**
 *    （Std.isOfType(parent, PopUpLayer)，import 翻译类是 TouchInputRuntime
 *    既有先例——attempt 1 「不 import 翻译类」的洁癖给假阳性面让路）：
 *    ToolTip 的父级是 ToolTipLayer（:140-141 addChild(this._toolTip)）、
 *    PlaneWindow 的父级是 stage，都不是 PopUpLayer——零干预。**不得**改用
 *    「modal 兄弟在场」的结构特征收窄：ComboBox.hx:251 的
 *    `addPopUp(this._dropdwon, false, false, _loc1_)` 无 modal 兄弟但
 *    照样进 PopUpLayer、addPopUp:112 无条件挂阴影，仍是载体；而
 *    PlaneWindow（FarmLandController.hx:318-325 modal 先挂 stage、plane
 *    后挂）反而带 modal 兄弟——结构特征两头都会判错，只有父容器身份
 *    两头都对。
 *
 * 2. **垫层生命周期（缺陷 1：垫层永不清除）**：原版清理链不认识 shim
 *    私插的垫层——removePopUp 只删 modal（PopUpLayer.hx:60）与弹窗本体
 *    （:87-94 removedEffectEnd 的 parent.removeChild），ToolTipLayer 收尾只
 *    删提示本体——垫层是层里多出来的第三个兄弟子件，无人删它：每次关窗
 *    留一块 60% 黑、窗口原尺寸的方块，永久压在农场画面上、逐次累积
 *    （issue 验收场景两层弹窗走完关窗就留两块）。修法 = 扫描对账自剪
 *    （TimelineGlowRuntime 代际剪除同思路）：每帧对每个 PopUpLayer 剪除
 *    「上方邻居不再是载体」的垫层——垫层的移除责任在插入者（本扫描），
 *    不在翻译类。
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
 *
 * —— #439 增补（2026-12-28，真机关窗残影）——
 *
 * 垫层跟随窗口显隐（syncPad 同步 visible）：关窗 Move.Out 的 0.3 秒
 * 里 TweenEffect.setSnap 把真窗设为 visible=false、换快照位图上浮
 * 淡出，窗口仍在树上、isCarrier 照样判真——不跟随显隐则 60% 黑
 * 矩形满强度独留屏幕；开窗 Move.In 同构（垫层插入即不可见才不
 * 抢先出现）。实现只动 syncPad：isCarrier/pruneOrphanPads 判据不动、
 * 不靠删建垫层实现显隐；过渡期阴影由快照位图自带，不做淡入淡出。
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
	 * 显示树递归扫描：找「父容器确为 PopUpLayer 且挂着与
	 * Style.getShadowFilter 同值 DropShadowFilter」的显示对象（= 进
	 * PopUpLayer 的弹窗，见类头「review-impl round 1 驳改」缺陷 2），对其
	 * 确保有垫层并同步几何；同时对每个 PopUpLayer 剪除孤儿垫层（载体已
	 * 离树，缺陷 1）。返回是否发生插入/剪除/几何同步，供测试观察。
	 * gpuPath 参显式传渲染路——测试用 eval/node 显示对象没有真 GPU
	 * 渲染器，靠显式 true 模拟真机路；install 的 tick 已按 isGpuPath
	 * 闸门，扫描本体只按传入值行动。
	 */
	public static function scanTree(root:DisplayObject, gpuPath:Bool, ?k:Float):Bool {
		if (root == null) return false;
		if (!gpuPath) return false; // 软件路零干预（引擎自身已正确垫底）
		if (!(k > 0)) k = PlayerBox.rasterScale(); // 未显式传 k 时按平台取值（html5 恒 1）
		return scanNode(root, k);
	}

	/**
	 * 单节点：载体（isCarrier）确保垫层；PopUpLayer 容器剪孤儿垫层；
	 * 其后递归子件。与 attempt 1 的差别 = 两个驳回缺陷的修法都落在这层：
	 * 垫谁由父容器身份甄别，垫层的清除由本扫描对账承担（原版清理链
	 * 不认识垫层——removePopUp 只删 modal 与弹窗本体，见类头）。
	 */
	static function scanNode(obj:DisplayObject, k:Float):Bool {
		var changed = false;
		if (isCarrier(obj, k)) {
			if (ensurePad(obj)) changed = true;
		}
		if (Std.isOfType(obj, DisplayObjectContainer)) {
			var container:DisplayObjectContainer = cast obj;
			// 垫层生命周期：垫层只存在于 PopUpLayer 里（ensurePad 的父容器
			// 甄别保证）——剪除面只需覆盖 PopUpLayer
			if (Std.isOfType(container, PopUpLayer)) {
				if (pruneOrphanPads(container, k)) changed = true;
			}
			var children = @:privateAccess container.__children;
			if (children != null) {
				// 迭代中 ensurePad 可能往**本容器**的子表里插垫层（被检测
				// 的子件父级就是本容器）——先收集目标再处理，迭代面不被
				// 插入扰动
				var targets:Array<DisplayObject> = null;
				for (i in 0...children.length) {
					var child = children[i];
					if (Std.isOfType(child, DisplayObjectContainer) || isCarrier(child, k)) {
						if (targets == null) targets = [];
						targets.push(child);
					}
				}
				if (targets != null) {
					for (child in targets) {
						if (scanNode(child, k)) changed = true;
					}
				}
			}
		}
		return changed;
	}

	/**
	 * 载体甄别（review-impl round 1 缺陷 2 修法）：既是「挂 Style 同值
	 * 阴影」又是 **PopUpLayer 的直接子件**才算弹窗载体。同值元组的三处
	 * 挂点里只有 addPopUp（PopUpLayer.hx:112）的载体父容器是 PopUpLayer
	 * ——ToolTip.hx:81 的父级是 ToolTipLayer、FarmLandController.hx:324 的
	 * 父级是 stage，都不垫。不按「modal 兄弟在场」结构特征甄别：
	 * ComboBox.hx:251 非 modal 下拉仍是载体，PlaneWindow 反而带 modal 兄弟
	 * （契约钉在 test/shim/PopUpShadowPadLifecycleTest）。
	 */
	public static function isCarrier(obj:DisplayObject, k:Float):Bool {
		if (obj == null) return false;
		if (!isShadowedPopUpAtK(obj, k)) return false;
		return Std.isOfType(obj.parent, PopUpLayer);
	}

	/**
	 * 剪除 PopUpLayer 里的孤儿垫层：ensurePad 的插入不变式是「垫层紧随
	 * 载体之下」，反之「上方邻居不再是载体」= 载体已离树/被删/摘了阴影
	 * ——垫层当场 removeChild（不剪即每次关窗留一块 60% 黑的永久方块，
	 * review-impl round 1 缺陷 1）。自愈面：双垫叠在一个载体下、垫层落
	 * 到非载体兄弟上面，同判据一并清掉。
	 */
	static function pruneOrphanPads(layer:DisplayObjectContainer, k:Float):Bool {
		var n = layer.numChildren;
		if (n == 0) return false;
		var orphans:Array<DisplayObject> = null;
		for (i in 0...n) {
			var c = layer.getChildAt(i);
			if (!Std.isOfType(c, Sprite) || !ClipProps.has(c, PAD_FLAG)) continue;
			var above:DisplayObject = i + 1 < n ? layer.getChildAt(i + 1) : null;
			if (!isCarrier(above, k)) {
				if (orphans == null) orphans = [];
				orphans.push(c);
			}
		}
		var changed = false;
		if (orphans != null) {
			for (orphan in orphans) {
				layer.removeChild(orphan);
				ClipProps.remove(orphan, PAD_FLAG);
				changed = true;
			}
		}
		return changed;
	}

	/**
	 * 「挂 Style 同值阴影元组」的行为特征——**值元组半边**，载体判定还需
	 * isCarrier 的父容器甄别（同值元组在移植代码有三处挂点，只有
	 * PopUpLayer.hx:112 该垫，见类头「review-impl round 1 驳改」）。
	 * filters 里有一枚与 Style.getShadowFilter 同值的 DropShadowFilter。
	 * 逐字段比对（distance/angle/color/alpha/blurX/blurY 全同），排除翻译
	 * 代码其他阴影（census 时间轴阴影的 distance 多为 0、angle 44.999，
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
	 * 按显式 k 判「挂 Style 同值阴影元组」（值元组半边——是否真的垫由
	 * isCarrier 加「父容器确为 PopUpLayer」共同判定，ToolTip.hx:81/
	 * FarmLandController.hx:324 的同值元组不垫）：filters 里有一枚与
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
	 *
	 * 载体甄别的硬闸（review-impl round 1 缺陷 2）：父容器不是
	 * PopUpLayer 一律不垫——扫描路径 isCarrier 已甄别过一遍，这里再闸
	 * 一次让「垫层只进 PopUpLayer」成为本函数自身的不变式，任何未来
	 * 直调（ToolTip/PlaneWindow 形态的挂点）都进不来。
	 */
	public static function ensurePad(popup:DisplayObject):Bool {
		var parent = popup.parent;
		if (parent == null) return false;
		if (!Std.isOfType(parent, PopUpLayer)) return false;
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
	 * 同步垫层几何与显隐到窗口当前状态：位置 = 窗口位置 + shadowOffset
	 * 偏移；形状 = 窗口宽高的黑矩形（alpha = shadowParams.alpha）；
	 * 显隐 = 窗口 visible（// issue #439）。返回是否有实际变更（供测试
	 * 观察幂性——重复同步应 false）。
	 *
	 * 重画判据：窗口尺寸或位置变化才重画/移动。pad.x/pad.y 每次赋值
	 * 是恒等写则无 churn——但 graphics 重画有成本，故仅尺寸变化时
	 * 重画形状，位置每次直写（赋同值是恒等）。
	 *
	 * **显隐跟随（#439）**：关窗走 Move.Out——TweenEffect.setSnap 把真
	 * 窗口设为 visible=false、换快照位图用 0.3 秒上浮淡出，结束后才把
	 * 窗口移出显示树。这 0.3 秒里窗口仍在树上、仍挂着阴影滤镜——
	 * isCarrier 照样判真、垫层不会被剪除；若垫层不跟随显隐，60% 黑的
	 * 矩形以全强度独留屏幕（真机关窗残影）。开窗 Move.In 同构：快照
	 * 淡入期间真窗 visible=false，垫层插入即不可见才不抢先出现。显隐
	 * 由同步实现（不靠删建垫层——isCarrier/pruneOrphanPads 判据不动）；
	 * 过渡期阴影由快照位图自带，垫层不做淡入淡出。**#442 增补**：GPU 路
	 * 开关窗动画改走 shim.PopUpRealMove 后真窗不再被 setSnap 藏起、全程
	 * 可见且 alpha 随缓动爬升——垫层多了下面一面 alpha 跟随；软件路仍走
	 * 原版 Move（真窗藏起、窗口 alpha 恒 1），该面退化成恒等写。
	 */
	public static function syncPad(pad:Sprite, popup:DisplayObject):Bool {
		var sp = PopUpShadowPad.shadowParams();
		var off = PopUpShadowPad.shadowOffset(sp.distance, sp.angle);
		var w = popup.width;
		var h = popup.height;
		var changed = false;
		// 显隐跟随（#439）：窗口 hidden（Move.In/Out 快照动画期间）垫层
		// 同步隐藏，恢复可见时同步恢复——变化计入返回值、稳态幂等
		if (pad.visible != popup.visible) {
			pad.visible = popup.visible;
			changed = true;
		}
		// alpha 跟随（// issue #442）：GPU 路开关窗动画（shim.PopUpRealMove）
		// 真窗全程可见、alpha 自近零爬到 1——垫层若仍恒满 alpha，近零相位
		// 的窗口旁 60% 黑矩形以全强度独留/抢先（#439 现象的 alpha 通道版）。
		// 逐扫对齐窗口透明度、变化计入返回值、稳态幂等（恒等写无 churn）
		if (pad.alpha != popup.alpha) {
			pad.alpha = popup.alpha;
			changed = true;
		}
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
