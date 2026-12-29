package shim;

import openfl.display.DisplayObjectContainer;
import openfl.display.MovieClip;
import openfl.display.Sprite;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.UncaughtErrorEvents;
import openfl.geom.Rectangle;
import shim.Scale9Skin;
import utest.Assert;

/**
 * 九宫格补偿后皮肤的交互命中契约（issue #107 review-impl round 2 驳回点 1，
 * write-tests 补钉）。
 *
 * 为什么这归单测面：命中判定是纯几何/标志位计算——openfl 的交互命中
 *（DisplayObjectContainer.__hitTest，openfl 9.5.2
 * src/openfl/display/DisplayObjectContainer.hx:811-899）不渲染、不需要
 * 舞台、eval 上可全量复算（write-tests 探针实测：构造 compensate 全链
 * 在 --interp 跑通，Bitmap 命中走矩形几何 Bitmap.hx:162-189 不读像素），
 * 与 ButtonMakerTest「真 new Sprite() + dispatchEvent 驱动状态机」的
 * 内存态先例同款；像素/场景端由 node 探针与 CI 兜底（Scale9SkinTest 头注
 * 同分工）。
 *
 * 契约出处：
 * - issue #107 范围约束原文「本 issue 只修渲染这一处」+「修复不得改变无
 *   scale9 符号的现有行为」——补偿前的皮肤（Flash 原版矢量皮肤与 openfl
 *   copyFrom 矢量两种形态）在皮肤覆盖区内对鼠标命中可见：点击落在皮肤上、
 *   沿祖先链冒泡到监听者（Button 的 CLICK 监听挂在按钮本体上，
 *   legacy/decompiled/main3_v_221/scripts/com/qzone/qui/controls/
 *   Button.as:48-55 addEvent），不穿透到背后农场。修复渲染不得把这层
 *   交互行为改掉。
 * - 真实热区形状：Button.setSize 把皮肤铺满整个按钮尺寸（_skin.width =
 *   _width、_skin.height = _height，src/com/qzone/qui/controls/Button.hx
 *   :57-65，逐句对应 Button.as），而文本框内缩在 paddingH 内（Label.hx
 *   :57-71 `_textField.x = paddingH`、宽 _width - paddingH×2）——文本两侧
 *   的皮肤 padding 区在 Flash 里是按钮热区本体，点那里触发 onClick。
 *   120×25 实尺寸出处 TaskOverWindow.as:50-51、64×25 出处
 *   WelcomeTaskWindow.as:173-174（Scale9SkinTest 头注同）。
 * - 穿透的机制判据：openfl 交互命中的第一道门在命中对象自身——
 *   `interactiveOnly && !mouseEnabled && !mouseChildren → return false`
 *   （DisplayObjectContainer.hx:814，两标志**都** false 才跳过）；Stage
 *   鼠标分发恒以 interactiveOnly=true 命中（Stage.hx:3265/:3294 起
 *   `__hitTest(__mouseX, __mouseY, true, stack, true, this)`）。补偿换上
 *   的切片宿主若双 false，皮肤覆盖区整体对鼠标透明 → 点击穿透。
 *
 * 合成素材：42×21 矢量矩形 + ButtonOrange 的 scale9Grid——char#580
 * DefineScalingGrid RECT 字节实测 [85,745,110,295] twips ÷20（出处同
 * Scale9SkinTest 头注）。合成而非真实素材绑定：eval 容器没有素材库，
 * 契约测的是「补偿结构对命中可见」，与栅格化像素内容无关（命中走几何
 * 不走像素，见上）。
 *
 * 失败的判定（write-tests 阶段）：implement 现状给宿主同时设
 * mouseEnabled=false 与 mouseChildren=false（src/shim/Scale9Skin.hx
 * :257-258）——双 false 撞 :814 早退，下面前三个用例全红；review 裁决的
 * 修复（去掉 mouseEnabled=false、保留 mouseChildren=false，hitObject 落
 * 宿主不穿透也不把位图子件变事件目标）形态经 write-tests 探针实测全绿。
 *
 * attempt 3 复核（write-tests visit 3 attempt 3，证据固化）：
 * - 命中行为出处补链——原版 Button.as:45 `this.mouseChildren = false` 收在
 *   **按钮本体**（子件不成事件目标、按钮在皮肤覆盖区照常命中冒泡）；原版
 *   仅在收薄层用 mouseEnabled=false，且恒配 mouseChildren=true
 *   （PopUpLayer.as:23——本件跳过、内容子件照常命中），皮肤/底图这类内容
 *   面从未见过它。补偿宿主正确的形态（review 裁决）正是 Button.as:45 同款
 *   「mouseChildren=false + mouseEnabled 缺省 true」。
 * - openfl 命中遍历语义逐行核证（openfl 9.5.2
 *   src/openfl/display/DisplayObjectContainer.hx）：:814 早退需
 *   mouseEnabled 与 mouseChildren **双** false；:835-848
 *   mouseChildren=false 时子件以 stack=null 几何计命中、hitObject（宿主
 *   本身）进栈——与 Flash 的容器收薄语义同式。implement 现状
 *   （Scale9Skin.hx:257 mouseEnabled=false + :258 mouseChildren=false）
 *   双 false 撞 :814，宿主子树连几何一并跳过，皮肤覆盖区点击整体穿透——
 *   生产后果：按钮只有标签文本一点可点（qui Button mouseChildren=false
 *   靠皮肤几何撑热区，皮肤热区被摘后只剩 TextField 命中）、窗体底板覆盖
 *   区点击穿透到背后农场。
 * - 单行修复独立复现：attempt 3 在副本树仅删 Scale9Skin.hx:257
 *   （host.mouseEnabled = false;）重跑全套，Scale9SkinHitTest 零失败、
 *   无新增红——与 attempt 2 的副本树实证一致。残留测试失败全部属本行，
 *   无测试面缺陷（本阶段不改 src/shim/Scale9Skin.hx——implement attempt 1
 *   的受保护交付物）。
 *
 * attempt 2 补强（再入复核，探针实证钉死，结果见各用例注释）：
 * - 穿透回归场景（testClickInsideSkinNeverLandsOnSiblingBehind）逐字节
 *   复现用户可见 bug：皮肤盖在「农场形」背后对象上，implement 现状点击
 *   皮肤覆盖区时命中栈里没有皮肤链、**背后对象进栈**（点窗体背面误触
 *   农场）；review 裁决形态同场景背后对象不进栈、皮肤链进栈。
 * - 生产分发形态（shapeFlag=true，Stage.hx:3265-3294 鼠标分发恒 true）
 *   的命中覆盖此前只测了 shapeFlag=false——两形态在修复态都必须命中
 *   可见（探针实测：修复形态两 flag 下逐点结果一致）。
 * - 补偿前的命中基线实测补钉：带 scale9Grid 的 copyFrom 形态（swf 3.4.0
 *   AnimateTimeline 导出结构）在 width/height 写后覆盖区内命中可见
 *   （eval 探针：shapeFlag 两值下 (32,12.5)/(2,12.5) 均 true、(70,12.5)
 *   false）——即 #107 修复前 openfl 侧交互行为本就正确，implement 把
 *   它改坏是净回归，「只修渲染」的 issue 约束原文钉死。
 *
 * changed for #478（write-tests attempt 2 重写收敛驱动，attempt 1 在此
 * 被驳回）：本套件测的是「收敛后命中几何」——收敛本身不是被测行为，
 * 只是前置。原前置是离屏皮肤手动 dispatchEvent(ENTER_FRAME)：#478 起
 * 离屏实例不再挂帧监听（登记只在舞台期间，issue #478 原文），该前置在
 * 修复后必然失效；attempt 1 换 relayoutNow 又在 base 上撞 stub 抛
 * not implemented（relayoutNow 是 #478 的新 API，base 不存在——修复前
 * 后都必须绿的门不能依赖它）。现在的前置走**两态同一的收敛通道**：
 * 皮肤挂上假舞台（实例在屏）再派 ENTER_FRAME——base 上监听在
 * compensate 时无条件挂（Scale9Skin.hx:640 现状）、#478 后监听在
 * ADDED_TO_STAGE 挂（issue #478 原文），两态同路径收敛、几何期望值
 * 逐值不变（relayout 数学 #478 不动）。假舞台垫法与
 * Scale9SkinStageRegistrationTest 同款（Type.createEmptyInstance(Stage)
 * 跳 ctor + Reflect 补钉，window 恒 null 使 PlayerBox.rasterScale() 早退
 * 恒 k=1）。
 */
class Scale9SkinHitTest {
	// changed for #478：收敛前置的假舞台（见类头）。只当舞台锚用——
	// 不装钉 Lib.current.stage：stageHooked 是补偿类的一次性静态布尔，
	// 首次补偿时 Lib.current.stage 在哪个舞台上 RENDER 兜底就永久挂
	// 哪个；本套件不用 RENDER 通道（收敛全走实例级帧派发），把首次
	// 装钉让给 Scale9SkinStageRegistrationTest——它的遍历用例非空化
	// 依赖 RENDER 兜底挂在它自己的假舞台上（确定性挂钩分工）
	private static var sharedStage:Stage = null;
	// 测试根容器：真 Sprite（真 ctor 带全 __children/__removedChildren）
	// 挂假舞台，皮肤的 add 全落它身上（假舞台只当舞台锚）
	private static var root:Sprite = null;

	public function new() {}

	function setup() {
		if (sharedStage == null) {
			sharedStage = Type.createEmptyInstance(Stage);
			Reflect.setField(sharedStage, "stage", sharedStage);
			// addChild 落子容器字段（LevelUpWindowTest.makePopupStage 同款）
			Reflect.setField(sharedStage, "__children", []);
			// Stage.__dispatch 进门就读它（support.FakeStage 头注同条）
			Reflect.setField(sharedStage, "__uncaughtErrorEvents", new UncaughtErrorEvents());
			// window 恒 null：rasterScale() 的早退分支恒 k=1（Scale9SkinStageRegistrationTest 类头同条）
			Reflect.setField(sharedStage, "window", null);
			root = new Sprite();
			sharedStage.addChild(root);
		}
	}

	// changed for #478：两态同一的收敛通道（类头 #478 条）——挂舞台 →
	// 派 ENTER_FRAME → 摘下。挂：base 的监听在 compensate 时无条件挂、
	// #478 后的监听在 ADDED_TO_STAGE 挂，两态下帧派发都触发同一
	// relayout 数学。摘：命中断言必须在修复前的原形态（无父链皮肤）上
	// 跑——挂在假舞台上的父链会在命中变换求解时走进跳 ctor 的 Stage
	// 空实例（渲染字段未初始化）；摘下不回退已收敛的铺装（移除只动
	// 登记簿记，宿主/切片落位是持久变换），base 与 #478 后同值
	private function convergeOnStage(skin:MovieClip):Void {
		root.addChild(skin);
		skin.dispatchEvent(new Event(Event.ENTER_FRAME));
		root.removeChild(skin);
	}

	// 合成 ButtonOrange 形态皮肤并补偿（key 逐用例唯一——补偿按 库:符号 键
	// 缓存切片位图，复用键会让前一用例的栅格化产物串进本用例）。
	//  compensate 参数语义：libraryId/symbolName 只作缓存键（Scale9Skin.hx
	// :168-172），合成皮肤无真实库可绑
	private function buildCompensatedSkin(key:String):MovieClip {
		var skin = new MovieClip();
		skin.graphics.beginFill(0xF7941E);
		skin.graphics.drawRect(0, 0, 42, 21);
		skin.graphics.endFill();
		// char#580 [85,745,110,295] twips ÷20（farmui_full_v_40.swf 字节实测）
		skin.scale9Grid = new Rectangle(4.25, 5.5, 33.0, 9.25);
		Scale9Skin.compensate(skin, "hitTest", key);
		return skin;
	}

	// openfl 交互命中入口（interactiveOnly=true＝Stage 鼠标分发同款形态，
	// Stage.hx:3265/:3294）；hitObject 传被测对象自身、stack=null 只问挡不挡
	private function hit(obj:MovieClip, x:Float, y:Float):Bool {
		return @:privateAccess obj.__hitTest(x, y, false, null, true, obj);
	}

	// shapeFlag=true 变体——Stage 鼠标分发的真实形态（Stage.hx:3265 的第
	// 三个参数 true 即 shapeFlag）；矩形几何入口（hit()）之外的补充覆盖
	private function hitShape(obj:MovieClip, x:Float, y:Float):Bool {
		return @:privateAccess obj.__hitTest(x, y, true, null, true, obj);
	}

	// 拉伸形态（Button.setSize 写 64×25 的实尺寸，WelcomeTaskWindow.as
	// :173-174）下，皮肤覆盖区内任意点必须命中可见——左右 padding 区
	//（文本框内缩后的两侧空白，Label.hx:62 内缩、皮肤铺满 Button.hx:57-65）
	// 是 Flash 里按钮热区本体。
	// changed for #478: 收敛前置换成「尺寸写 + 挂假舞台派 ENTER_FRAME +
	// 摘下」（convergeOnStage，两态同一通道，类头 #478 条），修复前后
	// 几何期望值逐值不变；命中断言在无父链的原形态上跑
	function testCompensatedSkinStaysHitVisibleInsideStretchedPadding() {
		var skin = buildCompensatedSkin("ButtonOrange64");
		skin.width = 64;
		skin.height = 25;
		convergeOnStage(skin);
		Assert.isTrue(hit(skin, 32, 12.5), "中心点 (32,12.5)：皮肤覆盖区内必须命中");
		Assert.isTrue(hit(skin, 2, 12.5), "左 padding (2,12.5)：皮肤铺满整宽，padding 区是热区本体");
		Assert.isTrue(hit(skin, 62, 12.5), "右 padding (62,12.5)：同上");
		Assert.isTrue(hit(skin, 32, 1), "上边条 (32,1)：上下边条同样在皮肤覆盖区内");
		Assert.isTrue(hit(skin, 32, 24), "下边条 (32,24)：同上");
	}

	// 反向门：皮肤矩形之外必须不命中——命中域恰好是皮肤覆盖区，既不穿透也
	// 不外溢（外溢会把皮肤周边变成幽灵热区，同样是改了交互行为）
	function testHitOutsideStretchedSkinRectStaysFalse() {
		var skin = buildCompensatedSkin("ButtonOrange64neg");
		// changed for #478: 同 testCompensatedSkinStaysHitVisibleInsideStretchedPadding
		skin.width = 64;
		skin.height = 25;
		convergeOnStage(skin);
		Assert.isFalse(hit(skin, 70, 12.5), "右界外 (70,12.5)：64 宽之外不得命中");
		Assert.isFalse(hit(skin, -5, 12.5), "左界外 (-5,12.5)：负坐标不得命中");
		Assert.isFalse(hit(skin, 32, 30), "下界外 (32,30)：25 高之外不得命中");
	}

	// 未拉伸初态（attach 时 Panel/Button 还没写尺寸的瞬时态）同样要命中
	// 可见——identity 尺寸下宿主反缩放是恒等，双 false 早退一样穿透
	function testCompensatedSkinHitVisibleAtIdentitySize() {
		var skin = buildCompensatedSkin("ButtonOrangeIdent");
		// changed for #478: identity 无尺寸写、帧派发恒 no-op，走同一
		// convergeOnStage 通道只为与其余用例同型（类头 #478 条）
		convergeOnStage(skin);
		Assert.isTrue(hit(skin, 21, 10.5), "素材中心 (21,10.5)：identity 下必须命中");
		Assert.isTrue(hit(skin, 2, 2), "左上角内 (2,2)");
		Assert.isTrue(hit(skin, 41, 20), "右下角内 (41,20)");
	}

	// 冒泡链契约：经父容器命中（Stage 分发的真实形态——命中栈沿显示树
	// 上推，Button 的 CLICK 监听靠祖先链冒泡触达）时命中必须成立且栈非空。
	// 对照：修复前探针实测 hit=false、stackLen=0（write-tests 容器复跑同值）
	function testHitThroughParentResolvesInsideSkinChain() {
		var skin = buildCompensatedSkin("ButtonOrangeParent");
		// changed for #478: 收敛前置同条；随后皮肤移进本用例自己的离屏
		// parent 容器（无父链/单级父链——修复前命中断言的原形态，不进
		// 假舞台父链）
		skin.width = 64;
		skin.height = 25;
		convergeOnStage(skin);
		var parent = new Sprite();
		parent.addChild(skin);
		var stack:Array<openfl.display.DisplayObject> = [];
		var hitResult = @:privateAccess parent.__hitTest(32, 12.5, false, stack, true, parent);
		Assert.isTrue(hitResult, "经父容器命中皮肤覆盖区：不得穿透到背后");
		Assert.isTrue(stack.length > 0, "命中栈非空：冒泡链上有可派发对象");
	}

	// 对照锚点：未补偿的同形矢量皮肤（＝原版 Flash 皮肤与 openfl copyFrom
	// 形态的命中基线）在覆盖区内命中可见。该断言在修复前后都绿——它钉的是
	// 「原版行为」参照系本身，补偿后皮肤的命中语义向它对齐
	function testUncompensatedVectorSkinBaselineIsHitVisible() {
		var plain = new MovieClip();
		plain.graphics.beginFill(0xF7941E);
		plain.graphics.drawRect(0, 0, 42, 21);
		plain.graphics.endFill();
		Assert.isTrue(hit(plain, 21, 10.5), "矢量皮肤基线：覆盖区内命中可见");
	}

	// 穿透回归场景（issue #107 「修复不得改变现有行为」的反向钉死，用户
	// 可见 bug 的逐字节复现）：皮肤盖在「农场形」背后对象上时，点击皮肤
	// 覆盖区**不得落到背后**。implement 现状（探针实测）：命中栈无皮肤链、
	// 背后对象进栈——点窗体皮肤/按钮 padding 误触农场；Flash 原版与 #107
	// 修复前 openfl 都是皮肤挡住（皮肤本身命中可见，见类头基线条）。
	// 反向对照：皮肤矩形之外、背后矩形之内的点必须照常命中背后——修复
	// 不得把皮肤周边变成幽灵遮挡。
	function testClickInsideSkinNeverLandsOnSiblingBehind() {
		var parent = new Sprite();
		var back = new MovieClip();
		back.graphics.beginFill(0x00FF00);
		back.graphics.drawRect(0, 0, 200, 200);
		back.graphics.endFill();
		parent.addChild(back);
		var skin = buildCompensatedSkin("ButtonOrangePassthru");
		// changed for #478: 收敛前置同 testHitThroughParentResolvesInsideSkinChain
		skin.width = 64;
		skin.height = 25;
		convergeOnStage(skin);
		parent.addChild(skin);

		var stack:Array<openfl.display.DisplayObject> = [];
		var hitResult = @:privateAccess parent.__hitTest(32, 12.5, false, stack, true, parent);
		Assert.isTrue(hitResult, "穿透场景 (32,12.5)：父容器整体必须命中（无论落在谁身上）");
		Assert.isFalse(stack.indexOf(back) >= 0, "点击皮肤覆盖区：背后对象不得进命中栈（穿透回归）");

		var outside:Array<openfl.display.DisplayObject> = [];
		var hitOutside = @:privateAccess parent.__hitTest(32, 100, false, outside, true, parent);
		Assert.isTrue(hitOutside, "皮肤矩形之外 (32,100)：背后对象照常命中（无幽灵遮挡）");
		Assert.isTrue(outside.indexOf(back) >= 0, "皮肤矩形之外：命中栈应含背后对象");
	}

	// 生产分发形态钉死：Stage 鼠标分发恒以 shapeFlag=true 命中（Stage.hx
	// :3265/:3294 `__hitTest(__mouseX, __mouseY, true, stack, true, this)`
	// ——第二个 true 即 shapeFlag）。此前用例全走 shapeFlag=false 矩形几何；
	// 两形态在皮肤覆盖区内必须一致命中可见（探针实测修复形态逐点同结果）。
	// Bitmap.hx:162-189 的命中在 shapeFlag 两值下都走矩形/alpha 几何，
	// 不透明填充矩形的素材中心/padding/边条点两形态等价
	function testHitVisibleUnderProductionShapeFlagTrue() {
		var skin = buildCompensatedSkin("ButtonOrangeShapeFlag");
		// changed for #478: 同 testCompensatedSkinStaysHitVisibleInsideStretchedPadding
		skin.width = 64;
		skin.height = 25;
		convergeOnStage(skin);
		Assert.isTrue(hitShape(skin, 32, 12.5), "shapeFlag=true 中心点 (32,12.5)：生产分发形态必须命中");
		Assert.isTrue(hitShape(skin, 2, 12.5), "shapeFlag=true 左 padding (2,12.5)：同上");
		Assert.isTrue(hitShape(skin, 32, 24), "shapeFlag=true 下边条 (32,24)：同上");
		Assert.isFalse(hitShape(skin, 70, 12.5), "shapeFlag=true 界外 (70,12.5)：不得命中");
	}

	// 无 scale9Grid 符号不受补偿影响（issue #107 硬约束「修复不得改变无
	// scale9 符号的现有行为」）：compensate 后 numChildren 不变、命中行为
	// 与未补偿基线一致（PanelCloseButton char#649 天然对照的同形合成）
	function testNonScale9SymbolUntouchedByCompensate() {
		var skin = new MovieClip();
		skin.graphics.beginFill(0xFF0000);
		skin.graphics.drawRect(0, 0, 16, 16);
		skin.graphics.endFill();
		Scale9Skin.compensate(skin, "hitTest", "PanelCloseButton");
		Assert.equals(0, skin.numChildren, "无 grid 符号：compensate 不得改结构（未加子件）");
		Assert.isTrue(hit(skin, 8, 8), "无 grid 符号：矢量命中行为不变");
	}
}
