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
 * **垫层画法（PR 登记，2026-12-30 按 #451 重写——原 #329 画法
 * 「黑@0.6、窗口原点+shadowOffset(3,3) 偏移、窗口外接盒宽高」已作废，
 * 作废理由见文末 #451 节）**：
 * 1. 形状 = 矩形，填充 0x666666（102,102,102）不透明（alpha = 1，
 *    PopUpShadowPad.padFill——色彩学与出处见其函数头）：底板 0xF8FDFF
 *    以 234/255 盖在灰 102 上合成 236,241,242（overOpaque 口径），与
 *    PC 实测基准 236,241,244 每通道 ≤2、在 #329 验收带 ±5 内——效果
 *    等同把底板调成不透明（板色不变），但不改素材、不碰标题栏/边框/
 *    按钮。不透明让板色与后面画面无关：over 合成里背景项 (1−α)=0，
 *    黑/白/绿背景同算一色（机器契约 PopUpShadowPadOpaqueTest.
 *    test_board_composite_pinned_gray_independent_of_backdrop）。
 * 2. 位置与尺寸 = 底板皮肤（skinOf 找到的 WindowBg 实例）视觉边界的
 *    实际范围（`skin.getBounds(parent)`，父容器坐标——窗口移动、皮肤
 *    被 setSize 缩放都同源跟随），**四边向内收 skinInset = 4px**；不再
 *    用窗口原点/外接盒宽高，去掉 (3,3) 偏移——窗口自己的柔和阴影滤镜
 *    不摘，外圈那一圈柔影由它负责。
 * 3. 收幅依据（issue「取能藏住的最小值，依据写进类头」——素材事实
 *    2026-12-30 format 3.7.0 直读 char#551 回放，tools/ 一次性取证）：
 *    WindowBg 轮廓是顶角圆角、底角直角的矩形，描边 2px 不透明
 *    (40,174,221@255) 跨轮廓 ±1px——直边上垫层即使贴边也被描边全遮，
 *    绑定约束只在顶角豁口。顶角不是半径 8.8 的圆弧近似：控制点在角心
 *    (0,0) 的二次贝塞尔弧（端点 (0,8.75)/(8.8,0)）向角内弯，对角线穿越
 *    ≈(2.2,2.19)、最深处距角心 3.1px。豁口对角向不透明覆盖内缘 ≈ 距
 *    角心 2.1px（弧深 3.1 − 描边半宽 1），加抗锯齿余量后几何最小收幅
 *    ≈3px；取 4px——整数收口 + 余量，垫层角点（对角距 4.24 > 弧深
 *    3.1）落进底板填充本体，完全不依赖描边带覆盖。Scale9Skin 补偿下
 *    圆角/描边恒为素材逻辑像素、不随窗口缩放（角片固定轴 1.0）——
 *    收幅是父容器坐标常量，不按皮肤缩放换算。
 * 4. 底板过小时不画也不报错（issue 测试节 5）：收幅后宽高非正（或皮肤
 *    边界退化/非有限）→ 不插垫层；已有垫层则清空 graphics（窗口缩到
 *    过小不残画），宽高恢复正时重画。
 * 5. **已知偏差（deviations 候选——登记型）**：
 *    - **弹窗底板由半透明改为视觉上不透明**（issue #451 的方向，所有者
 *      2026-12-29 原话「为什么不直接调整背景透明度来解决」）：原版底板
 *      透出被阴影压暗的场景、叠层弹窗能隐约看到下层内容；垫层不透明后
 *      板色不变但不再透任何内容（底板下恒垫灰）。这是本单的有意偏差，
 *      也是它要解决的三条现象（硬黑边/工具栏压暗/透底显脏）的修法本体。
 *    - 板心合成色 236,241,242 vs PC 实测基准 236,241,244：B 通道差 2
 *      ——平底灰 102 的算术上限（B 至多 242.40，到不了 244；#329 验收带
 *      ±5 内，机器契约钉 ±1 计算值 + ±5 基准对账两锚）。
 *    - 垫层硬边（#329 起）与右下双重阴影（#329 round 1）两条旧偏差
 *      **随旧画法作废**：垫层不再外露出皮肤边界，硬边无处可露；(3,3)
 *      偏移去掉后右下不再有垫层与引擎软阴影的叠加面，窗口外圈只剩引擎
 *      自己的柔影——与原版形态一致。
 *
 *    色彩学裁决（#329 2026-12-25 原裁决保留）：垫层的核心验收价值在
 *    **板下压色**——注意垫层**不在窗口的缓存纹理里**（同级前驱、直渲
 *    场景，见下「挂点选型」），这既是被缓存管线吞影的规避、也是 GPU
 *    路修复成立的结构性前提：垫层 alpha 直叠场景，窗口缓存纹理再
 *    alpha-over 盖上——板下垫色完全不经过 CombineShader 的 (1-src.a)
 *    衰减。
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
 * 淡出，窗口仍在树上、isCarrier 照样判真——不跟随显隐则垫层矩形
 * 满强度独留屏幕；开窗 Move.In 同构（垫层插入即不可见才不
 * 抢先出现）。实现只动 syncPad：isCarrier/pruneOrphanPads 判据不动、
 * 不靠删建垫层实现显隐；过渡期阴影由快照位图自带，不做淡入淡出。
 *
 * —— #451 增补（2026-12-30，真机弹窗阴影三现象：右下硬黑边/工具栏
 * 被压暗/底板透底显脏）——
 *
 * 所有者裁决方向：「为什么不直接调整背景透明度来解决」——垫层改
 * 不透明灰、只垫底板下面，效果等同底板不透明但不改素材。三条现象
 * 与修法的对应：
 *
 * 1. **右下硬黑边**：旧画法垫层向右下偏移 (3,3)、尺寸取窗口外接盒——
 *    露出来的就是硬黑边。修法：偏移去掉、垫层四边内收进皮肤边界，
 *    无处可露；外圈柔影由窗口自己的 DropShadowFilter 负责（不摘）。
 * 2. **公告窗下方工具栏被压暗**：公告窗 PostWindowBG 的花饰伸到原点
 *    上方（b 列 y 自 −100 起，Scale9SkinTest.hx:130 原版事实）——旧
 *    画法宽高取了窗口外接盒（花饰撑大）、位置却取窗口原点，垫层从
 *    窗口下面多伸出一截正压工具栏。修法：垫层范围取**底板皮肤**的
 *    实际边界——花饰不进皮肤边界，伸出子件与垫层无关（机器契约
 *    test_pad_ignores_children_overhanging_origin）。
 * 3. **底板透出后面的窗口和文字**：旧垫层黑@0.6 半透明，背景照样透
 *    上来叠在板色里。修法：垫层不透明——板色与背景无关（结构性，
 *    不是靠选色碰巧）。
 *
 * **甄别第三关（底板皮肤必须 WindowBg）折进 isCarrier**：垫层不透明
 * 后会从其他皮肤的透明区域露出灰块（issue 要做什么 3 原文）——公告
 * PostWindowBG 花饰大片透明、下拉框 ListSkin 等都不垫。折进 isCarrier
 * 是要让 pruneOrphanPads 的判据（「上方邻居不再是载体」，一个字不动，
 * issue 硬约束）对皮肤变化同样生效。
 *
 * **公告窗裁决（issue 要做什么 3：「公告窗的底板是不是需要同样处理，
 * 由 agent 查 PostWindowBG 的填充后决定并写明」）**：2026-12-30 format
 * 3.7.0 直读 char#151/146 回放——PostWindowBG 全部填充是**不透明**线性
 * 渐变（五组 fill 的 stops 全 255/255：1A9CD0→83E2F3 蓝色 swoosh 族），
 * 底板没有半透明填充，「透底发白」的病在公告窗不存在、不需要同样
 * 处理；其花饰（y 自 −100 起的装饰区）大片透明，不透明灰垫层一旦垫
 * 上反会从花饰透明区露出灰块——**不垫即是正确处置**，且这正是甄别
 * 第三关存在的理由（issue 原文列举的同款结论，此处以素材事实复核
 * 确认，非照抄）。公告窗现象 2（工具栏被压暗）的根除不靠给公告窗
 * 垫层，而靠修法 2：公告窗不再被垫（旧画法垫了——黑@0.6 伸出界），
 * 压暗随垫层消失。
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
	 *
	 * **#451 增补第三关**：底板皮肤必须是 WindowBg（skinOf 非空）——垫层
	 * 变成不透明灰后，会从其他皮肤的透明区域露出灰块（公告 PostWindowBG
	 * 的花饰透明区、下拉框 ListSkin 等，issue 要做什么 3）。折进 isCarrier
	 * 而不是另设闸门，是要让 pruneOrphanPads 的「上方邻居不再是载体」
	 * 判据对它生效：窗口皮肤被换掉/摘掉（不会发生但防御面）时既有垫层
	 * 按原判据自动剪除——判据本身一个字不动（issue 硬约束）。
	 */
	public static function isCarrier(obj:DisplayObject, k:Float):Bool {
		if (obj == null) return false;
		if (!isShadowedPopUpAtK(obj, k)) return false;
		if (!Std.isOfType(obj.parent, PopUpLayer)) return false;
		return skinOf(obj) != null;
	}

	/**
	 * 底板皮肤查找（// issue #451）：弹窗直接子件里最底层的 WindowBg 实例，
	 * 即 Panel.setSkin `addChildAt(_skin, 0)`（Panel.hx:157-158）挂的那枚。
	 * 按「最低层 WindowBg」而不是钉死 child 0：子件堆叠后来可能变化（翻译
	 * 类不动时皮肤恒在 0 层，但垫层契约要的是「底板皮肤」这个事实不是
	 * 下标巧合）。只看直接子件——内容区里嵌套的 Panel/弹窗子件不混入。
	 * 非 WindowBg 皮肤（公告 PostWindowBG、PanelSkin、ListSkin、裸 Sprite）
	 * 返回 null → 不垫（issue 要做什么 3）。
	 */
	public static function skinOf(popup:DisplayObject):WindowBg {
		if (!Std.isOfType(popup, DisplayObjectContainer)) return null;
		var container:DisplayObjectContainer = cast popup;
		for (i in 0...container.numChildren) {
			var child = container.getChildAt(i);
			if (Std.isOfType(child, WindowBg)) return cast child;
		}
		return null;
	}

	/**
	 * 垫层的可画矩形（父容器坐标系）：底板皮肤视觉边界（getBounds 实际
	 * 范围——位置与尺寸同源，花饰等伸出子件不进皮肤边界、窗口外接盒与
	 * 之无关）四边内收 skinInset。皮肤缺位/边界非有限值（eval 零边界
	 * 皮肤的 Infinity 缩放形态）/收幅后宽高不正，一律 null——不画。
	 */
	static function drawableRect(popup:DisplayObject):openfl.geom.Rectangle {
		var skin = skinOf(popup);
		if (skin == null) return null;
		var parent = popup.parent;
		if (parent == null) return null;
		var sr = skin.getBounds(parent);
		if (!Math.isFinite(sr.x) || !Math.isFinite(sr.y) || !Math.isFinite(sr.width) || !Math.isFinite(sr.height)) return null;
		var inset = PopUpShadowPad.skinInset();
		var iw = sr.width - inset * 2;
		var ih = sr.height - inset * 2;
		if (!(iw > 0) || !(ih > 0)) return null;
		return new openfl.geom.Rectangle(sr.x + inset, sr.y + inset, iw, ih);
	}

	/**
	 * 剪除 PopUpLayer 里的孤儿垫层：ensurePad 的插入不变式是「垫层紧随
	 * 载体之下」，反之「上方邻居不再是载体」= 载体已离树/被删/摘了阴影
	 * ——垫层当场 removeChild（不剪即每次关窗留一块垫层色的永久方块——
	 * #329 时 60% 黑、#451 起不透明灰，review-impl round 1 缺陷 1）。
	 * 自愈面：双垫叠在一个载体下、垫层落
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
		// #451 第三关（与 isCarrier 同判据的函数级硬闸）：底板皮肤非
		// WindowBg 一律不垫——不透明灰垫层会从其他皮肤的透明区域露出
		if (skinOf(popup) == null) return false;
		// 已垫过（同级前驱里有标记的垫层）→ 只同步几何
		var existing = findPad(parent, popup);
		if (existing != null) {
			return syncPad(existing, popup);
		}
		// 底板过小（收幅后无正面积）时不插入垫层（issue #451 测试节 5
		// 「不画，也不报错」的择形：不插比插空垫干净——层里不留无载体
		// 功能的兄弟件）；窗口随后变大时下帧扫描自然插入
		if (drawableRect(popup) == null) return false;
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
	 * 造垫层 Sprite：不透明灰矩形（padFill 0x666666@1），尺寸随底板皮肤
	 * 范围四边内收。初始几何由 syncPad 落定。垫层 mouseEnabled/
	 * mouseChildren = false——纯视觉件，不吃触摸（否则挡住底下遮罩/场景
	 * 的点击）。
	 */
	public static function makePad(popup:DisplayObject):Sprite {
		var pad = new Sprite();
		pad.mouseEnabled = false;
		pad.mouseChildren = false;
		return pad;
	}

	/**
	 * 同步垫层几何与显隐到窗口当前状态：位置与形状 = 底板皮肤视觉边界
	 * 四边内收 skinInset 的矩形（// issue #451——(3,3) 偏移与窗口外接盒
	 * 宽高已作废）；填充 = 不透明灰 padFill；显隐 = 窗口 visible
	 * （// issue #439）。返回是否有实际变更（供测试观察幂性——重复同步
	 * 应 false）。
	 *
	 * 重画判据：窗口尺寸或位置变化才重画/移动。pad.x/pad.y 每次赋值
	 * 是恒等写则无 churn——但 graphics 重画有成本，故仅尺寸变化时
	 * 重画形状，位置每次直写（赋同值是恒等）。
	 *
	 * **显隐跟随（#439）**：关窗走 Move.Out——TweenEffect.setSnap 把真
	 * 窗口设为 visible=false、换快照位图用 0.3 秒上浮淡出，结束后才把
	 * 窗口移出显示树。这 0.3 秒里窗口仍在树上、仍挂着阴影滤镜——
	 * isCarrier 照样判真、垫层不会被剪除；若垫层不跟随显隐，垫层色
	 * 矩形以全强度独留屏幕（真机关窗残影——#439 观测时是 60% 黑，
	 * #451 起为不透明灰）。开窗 Move.In 同构：快照
	 * 淡入期间真窗 visible=false，垫层插入即不可见才不抢先出现。显隐
	 * 由同步实现（不靠删建垫层——isCarrier/pruneOrphanPads 判据不动）；
	 * 过渡期阴影由快照位图自带，垫层不做淡入淡出。**#442 增补**：GPU 路
	 * 开关窗动画改走 shim.PopUpRealMove 后真窗不再被 setSnap 藏起、全程
	 * 可见且 alpha 随缓动爬升——垫层多了下面一面 alpha 跟随；软件路仍走
	 * 原版 Move（真窗藏起、窗口 alpha 恒 1），该面退化成恒等写。
	 */
	public static function syncPad(pad:Sprite, popup:DisplayObject):Bool {
		var fill = PopUpShadowPad.padFill();
		var rect = drawableRect(popup);
		var changed = false;
		// 显隐跟随（#439）：窗口 hidden（Move.In/Out 快照动画期间）垫层
		// 同步隐藏，恢复可见时同步恢复——变化计入返回值、稳态幂等
		if (pad.visible != popup.visible) {
			pad.visible = popup.visible;
			changed = true;
		}
		// alpha 跟随（// issue #442）：GPU 路开关窗动画（shim.PopUpRealMove）
		// 真窗全程可见、alpha 自近零爬到 1——垫层若仍恒满 alpha，近零相位
		// 的窗口旁灰矩形以全强度独留/抢先（#439 现象的 alpha 通道版）。
		// 逐扫对齐窗口透明度、变化计入返回值、稳态幂等（恒等写无 churn）
		if (pad.alpha != popup.alpha) {
			pad.alpha = popup.alpha;
			changed = true;
		}
		// 形状重画判据（#451）：画出的宽高记进 ClipProps，变化才重画。
		// rect null（皮肤缺位/边界退化/收幅后过小）= 清空不画——窗口缩到
		// 过小后垫层不残画、也不报错（issue 测试节 5）；宽高回到正时
		// 重画恢复
		var w = rect == null ? 0.0 : rect.width;
		var h = rect == null ? 0.0 : rect.height;
		var lastW = ClipProps.get(pad, "w");
		var lastH = ClipProps.get(pad, "h");
		if (lastW != w || lastH != h) {
			pad.graphics.clear();
			if (w > 0 && h > 0) {
				pad.graphics.beginFill(fill.color, fill.alpha);
				pad.graphics.drawRect(0, 0, w, h);
				pad.graphics.endFill();
			}
			ClipProps.set(pad, "w", w);
			ClipProps.set(pad, "h", h);
			changed = true;
		}
		// 位置 = 皮肤范围四边内收后的左上角（垫层与窗口同父级、同坐标系，
		// getBounds(parent) 直接给父容器坐标）——rect null 时保持原位不动
		// （空画不可见，写 NaN 会把对象弄脏）
		if (rect != null) {
			if (pad.x != rect.x) {
				pad.x = rect.x;
				changed = true;
			}
			if (pad.y != rect.y) {
				pad.y = rect.y;
				changed = true;
			}
		}
		return changed;
	}
}
