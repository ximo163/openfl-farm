package shim;

import openfl.display.DisplayObject;
import openfl.display.MovieClip;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import utest.Assert;

/**
 * shim.HitAreaBridge 的命中桥契约（issue #477，write-tests）。
 *
 * 为什么这归单测面：openfl 的交互命中是纯几何/标志位计算
 *（DisplayObjectContainer.__hitTest，openfl 9.5.2
 * src/openfl/display/DisplayObjectContainer.hx:811-899）——不渲染、不需要
 * 舞台、eval 上可全量复算，与 Scale9SkinHitTest「真 new Sprite() +
 * @:privateAccess __hitTest 驱动」先例同款。复现件按 issue #477 测试节
 * 原文搭：父容器挂 CLICK 监听，子 MovieClip mouseEnabled=false、内有画了
 * 图形的 Shape——正是 WaterPool.createPool 的结构（legacy/decompiled/
 * pool_v_13/scripts/module/water/WaterPool.as:463-502：_water x=8 y=39
 * mouseEnabled=false :469-472，CLICK/MOUSE_MOVE/MOUSE_OUT/MOUSE_OVER 四个
 * 监听挂 WaterPool 自身 :498-501）。
 *
 * 契约出处（issue #477 的机制诊断，write-tests 容器内逐行核证）：
 * - Flash：子剪辑 mouseEnabled=false 时点在其图形上，事件目标是父容器
 *   ——原版鱼塘就靠这个工作（issue #477 原因节）。
 * - openfl：DisplayObjectContainer.__hitTest 的 interactiveOnly 遍历
 *   （:835-848）按 `interactive || (mouseEnabled && !hitTest)` 过滤子项；
 *   mouseEnabled=false 的 _water 里装的是 Shape（Shape 不是
 *   InteractiveObject，__getInteractive 恒 false）——两个条件都不满足，
 *   图形根本不参与检测，点击穿透到背景（issue #477 现象节：命中链全是
 *   BACKGROUND，没有一次进 __waterpool__）。write-tests 探针实证：复现件
 *   未接线时命中栈为空（len=0）。
 * - 目标语义：openfl 鼠标分发的目标是命中栈**栈顶**（Stage.hx:1564
 *   `event.target = stack[stack.length - 1]`，栈按祖先链由外向内排）——
 *   「事件以 WaterPool 为目标」（issue #477 要做什么 1）钉为
 *   stack 末位 == 容器。
 *
 * eval 命中精度的边界（write-tests 探针实证，写死在这里防止后人误读）：
 * Graphics.__hitTest（openfl 9.5.2 src/openfl/display/Graphics.hx:1692）
 * 的 shapeFlag 精确命中只有 js-html5 与 lime_cffi 两个实现分支——eval
 * 目标两者都不是，命中一律退化为**外接矩形**。所以「水面实际形状 vs
 * 外接矩形」的像素级曲线精确性在 eval 不可证（html5/cpp 由引擎精确路径
 * 承担，CI 画面比对兜底）；eval 上可证的契约边界是：命中域 = 形状源图形
 * 区域的**变换后外接矩形**——不空（穿透）、不大（整个容器范围）、不烤死
 * （跟随形状源变换）、不换目标（容器本体，不是形状源、不是垫层）。
 *
 * write-tests 阶段失败形态：shim.HitAreaBridge.wire 是 stub（throw
 * "not implemented"），接线用例全红；未接线对照（穿透引擎前提）与修复
 * 不得破坏项（交互子件照常点中）修复前后皆绿。
 */
class HitAreaBridgeTest {
	public function new() {}

	// —— 复现件（issue #477 测试节 1 原文结构）——
	// root（场景替身）→ parent（WaterPool 替身，挂 CLICK 监听）
	//   → water（_water 替身：MovieClip mouseEnabled=false，内有一个画了
	//     200×100 椭圆图形的 Shape）x=8 y=39（WaterPool.as:469-470 原值）
	var root:Sprite;
	var parent:Sprite;
	var water:MovieClip;
	var parentClicks:Int;

	public function setup() {
		root = new Sprite();
		root.name = "root";
		parent = new Sprite();
		parent.name = "parent";
		parentClicks = 0;
		parent.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):Void {
			parentClicks++;
		}, false, 0, true);
		water = new MovieClip();
		water.name = "water";
		var shape = new Shape();
		shape.graphics.beginFill(0x2266AA);
		shape.graphics.drawEllipse(0, 0, 200, 100);
		shape.graphics.endFill();
		water.addChild(shape);
		water.mouseEnabled = false; // WaterPool.as:472
		water.x = 8; // WaterPool.as:469
		water.y = 39; // WaterPool.as:470
		parent.addChild(water);
		root.addChild(parent);
	}

	// Stage 鼠标分发的命中形态（Stage.hx:2802
	// `__hitTest(__mouseX, __mouseY, true, stack, true, this)`：
	// shapeFlag=true、interactiveOnly=true），root 当 hitObject——与生产
	// 的唯一差别是根不是 Stage 实例，遍历与过滤语义同一套引擎代码
	private function hitChain(x:Float, y:Float):Array<DisplayObject> {
		var stack:Array<DisplayObject> = [];
		@:privateAccess root.__hitTest(x, y, true, stack, true, root);
		return stack;
	}

	private function chainTop(stack:Array<DisplayObject>):DisplayObject {
		if (stack.length == 0) {
			return null;
		}
		return stack[stack.length - 1];
	}

	// water 局部坐标 → 全局（舞台）坐标。未挂真舞台时变换链在 root 截止，
	// 同一点经同一链进出，坐标一致（Scale9SkinHitTest 离屏命中先例）
	private function waterPoint(lx:Float, ly:Float):Point {
		return water.localToGlobal(new Point(lx, ly));
	}

	// 引擎前提对照（issue #477 原因节的逐字节复现）：未接线时，点在
	// mouseEnabled=false 子件的图形上，命中栈为空——点击穿透，父容器收不到。
	// 本用例修复前后皆绿：它钉的是「openfl 引擎分歧真实存在」这个前提本身
	//（探针实证：len=0）；若未来 openfl 升级修了引擎，本用例变红即提示
	// shim 可以退役
	public function test_unwired_click_on_disabled_child_content_misses_container() {
		var center = waterPoint(100, 50); // 水面正中（issue #477 现象节点击位置）
		var stack = hitChain(center.x, center.y);
		Assert.isFalse(chainTop(stack) == parent,
			"未接线对照：点水面正中不得命中父容器（openfl 引擎分歧前提，穿透复现）");
		Assert.equals(0, stack.length,
			"未接线对照：命中栈为空——mouseEnabled=false 子件的图形不参与检测");
	}

	// issue #477 要做什么 1：接线后，点在水面图形上的命中以容器（父）为
	// 目标，与 Flash 一致。栈顶=容器（Stage.hx:1564 的 target 槽位）、
	// 容器在栈内（冒泡链触达）。
	// write-tests 红：wire 是 stub，抛 not implemented
	public function test_wired_click_on_content_targets_container() {
		// issue #477（接线面：shim.HitAreaBridge 的契约）
		shim.HitAreaBridge.wire(parent, water);
		var center = waterPoint(100, 50);
		var stack = hitChain(center.x, center.y);
		Assert.equals(parent, chainTop(stack),
			"接线后点水面正中：命中栈顶必须是容器（事件目标与 Flash 一致落父容器）");
		Assert.isTrue(stack.indexOf(parent) >= 0,
			"容器必须在命中栈内（冒泡链触达挂在容器上的监听）");
	}

	// issue #477 要做什么 2 的反向半：命中域不超出形状源——水面图形之外
	// 不命中（不拖出幽灵热区）。取水面外接矩形外的点（局部 (250,150)，
	// 200×100 图形右下之外）
	public function test_wired_click_outside_content_misses() {
		shim.HitAreaBridge.wire(parent, water);
		var outside = waterPoint(250, 150);
		var stack = hitChain(outside.x, outside.y);
		Assert.isFalse(chainTop(stack) == parent, "水面图形之外：不得命中容器");
		Assert.isFalse(stack.indexOf(parent) >= 0, "水面图形之外：容器不得进命中栈");
	}

	// issue #477 要做什么 2 的边界半：命中域不是**整个容器范围**——容器内、
	// 形状源之外的区域（_stone 石框的同形态：mouseEnabled=false 兄弟件盖住
	// 更大区域，WaterPool.as:485-490 石框 x=-6 y=19 400×300 量级）不得命中。
	// 钉死「按形状源判断」而非「按容器外接矩形判断」：若有实现把命中域做成
	// 容器整幅（或给容器垫全幅矩形），水面旁边的荒地会被误吞
	public function test_hit_region_is_content_area_not_container_extent() {
		// 石框替身：mouseEnabled=false、盖住比水面大得多的区域
		//（WaterPool.as:488 mouseEnabled=false）
		var stone = new MovieClip();
		stone.name = "stone";
		var stoneShape = new Shape();
		stoneShape.graphics.beginFill(0x888888);
		stoneShape.graphics.drawRect(0, 0, 400, 300);
		stoneShape.graphics.endFill();
		stone.addChild(stoneShape);
		stone.mouseEnabled = false;
		parent.addChildAt(stone, 0); // 水面之下（createPool 的插层序 :473-491）

		shim.HitAreaBridge.wire(parent, water);
		// 石框上、水面之外的点：parent 局部 (300,200)——水面是 parent 局部
		// x 8-208/y 39-139，该点在石框内、水面外
		var onStone = parent.localToGlobal(new Point(300, 200));
		var stack = hitChain(onStone.x, onStone.y);
		Assert.isFalse(chainTop(stack) == parent,
			"石框区（水面图形之外）：不得命中容器——命中域以形状源为准，不是容器范围");
		// 对照：同一次接线后水面正中照常命中（排除「接线根本没生效」的误读）
		var center = waterPoint(100, 50);
		var stack2 = hitChain(center.x, center.y);
		Assert.equals(parent, chainTop(stack2), "对照：水面正中仍命中容器");
	}

	// 命中域跟随形状源（按引用消费，不是一次性拷贝/烤死的矩形）：接线后
	// 移动形状源，新位置命中、旧位置不命中。原版 _water 位置固定，本用例
	// 钉的是机制语义——「形状源」这个抽象本身（issue #477 透明区域方案
	// 与 hitArea 方案共有的下界：命中域必须是形状源当前的几何）
	public function test_hit_region_follows_shape_source_transform() {
		shim.HitAreaBridge.wire(parent, water);
		var before = waterPoint(100, 50);
		Assert.equals(parent, chainTop(hitChain(before.x, before.y)), "移动前：水面正中命中");
		water.x = 308; // 右移 300（原命中点落出图形）
		var after = waterPoint(100, 50);
		Assert.equals(parent, chainTop(hitChain(after.x, after.y)), "移动后：新位置水面正中命中");
		Assert.isFalse(chainTop(hitChain(before.x, before.y)) == parent,
			"移动后：旧位置不再命中——命中域不是接线时烤死的矩形");
	}

	// issue #477 要做什么 1 注记「开通前的木牌、鱼、成熟标记等子项能否照常
	// 点中要核实」的引擎层契约：容器上**交互**子件的命中链不得被接线破坏。
	// 木牌替身（WaterOpenBoard 同形态：mouseEnabled 缺省 true 的素材剪辑）
	// 盖在水面上，点后目标是木牌、容器在栈内（冒泡链与 Flash 一致：
	// board → parent）
	public function test_interactive_child_remains_hit_target_after_wiring() {
		var board = new Sprite();
		board.name = "board";
		board.graphics.beginFill(0x996633);
		board.graphics.drawRect(0, 0, 60, 40);
		board.graphics.endFill();
		// 木牌中心 parent 局部 (70,50) → water 局部 (62,11)，落在 200×100
		// 水面外接矩形内（x 8-208/y 39-139）：木牌与水面同区覆盖
		board.x = 40;
		board.y = 30;
		parent.addChild(board); // 水面之上（后加者在先，hitTest 倒序遍历）

		shim.HitAreaBridge.wire(parent, water);
		var onBoard = parent.localToGlobal(new Point(70, 50));
		var stack = hitChain(onBoard.x, onBoard.y);
		Assert.equals(board, chainTop(stack),
			"点木牌：目标是木牌自己（交互子件优先于命中桥，不被吞）");
		Assert.isTrue(stack.indexOf(parent) >= 0,
			"点木牌：容器在命中栈内（事件冒泡触达容器监听，与 Flash 一致）");
		// 对照：木牌盖不住的水面点仍命中容器（木牌 60×40 只遮一小块）
		var free = waterPoint(160, 80);
		var stack2 = hitChain(free.x, free.y);
		Assert.equals(parent, chainTop(stack2), "木牌外水面：照常命中容器");
	}

	// issue #477 测试节 4 的引擎层半：一次点击对容器监听恰好触发一次
	//（转发/垫层实现若叠了重派发会打出两次）。派发形态同生产：命中解析
	// 出目标后 openfl 原生 dispatchEvent（DisplayObject.dispatchEvent 走
	// __dispatchWithCapture，Stage 分发同通道）
	public function test_single_click_reaches_container_listener_exactly_once() {
		shim.HitAreaBridge.wire(parent, water);
		var center = waterPoint(100, 50);
		var stack = hitChain(center.x, center.y);
		var target = chainTop(stack);
		Assert.notNull(target, "接线后水面正中必须有命中目标");
		target.dispatchEvent(new MouseEvent(MouseEvent.CLICK, true));
		Assert.equals(1, parentClicks, "一次点击：容器 CLICK 监听恰好触发一次");
	}
}
