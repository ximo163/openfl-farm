package framework.layers;

import common.Consts;
import common.view.floating.FloatControl;
import common.view.floating.FloatingBase;
import common.view.floating.HarvestAnimation;
import events.FloatingEvent;
import support.FakeMsgCenter;
import utest.Assert;

/**
 * framework.layers.FloatingLayer 的注册表查类 → 反射实例化 → start → 挂树
 * 链纯逻辑（issue #111，write-tests 阶段）：issue #110 探针归因点
 *（a）「FLOATING_OPEN 经注册表反射出的实例非空」的持绿钉——探针真机期已
 * 证实这一环完好（start×1、挂树 1、onTimer×23，见 // issue #110），
 * 本测试是回归护网，对现行实现即绿（#93 PropertyTextTest 先例）。
 *
 * 出处：legacy/decompiled/main3_v_221/scripts/framework/layers/
 * FloatingLayer.as——floatingOpen :51-76（注册名查类 :68-72、`new
 * _loc4_(m_msgCenter)` 反射实例化 :73、start(data) :74、addChild :75）、
 * findFloat 复用 :58-62（同名实例已在树里只 restart 不新建）。
 *
 * 环境说明：init() 的 FLOATING_OPEN 监听注册走 ADDED_TO_STAGE（BaseLayer
 * :19-23），eval 无舞台，直接调 floatingOpen 本体（同一条链的判定核心，
 * 监听装配是逐字直译，不在归因面上）。msgCenter 用 FakeMsgCenter——
 * FloatingBase.close 的派发只在 ENTER_FRAME 收敛后发生，eval 不泵帧，
 * 不触达。payload 的 text 用 ""（"16" 会进 setContent → MaterialProxy 苗图
 * 素材链，eval 无资源——那一链的断点是 #111 的另一归因点，不在本测试
 * 面上）；HarvestAnimation.start 对空文本恒听帧（HarvestAnimation.as:52），
 * 不依赖 text 内容。
 */
@:access(framework.layers.FloatingLayer)
class FloatingLayerTest {
	public function new() {}

	static function makeLayer():{layer:FloatingLayer, ctrl:FloatControl} {
		var center = new FakeMsgCenter();
		var ctrl = new FloatControl(center);
		return {layer: new FloatingLayer(ctrl), ctrl: ctrl};
	}

	// floatingOpen :51-76：未在树里 → 注册表查类（getClass :68-72）、
	// Type.createInstance 反射实例化（:73，`new _loc4_(m_msgCenter)` 的
	// 翻译形态）、start(data)、addChild——实例非空且即注册类、挂载一处
	public function test_floating_open_instantiates_registered_class_and_attaches() {
		var w = makeLayer();
		w.ctrl.register(Consts.FLOAT_TYPE_HA, HarvestAnimation);
		var evt = new FloatingEvent(FloatingEvent.FLOATING_OPEN);
		evt.floating = Consts.FLOAT_TYPE_HA;
		evt.fid = 0;
		evt.data = {"text": "", "type": "1", "cId": 2, "x": 100, "y": 200};
		w.layer.floatingOpen(evt);
		Assert.equals(1, w.layer.numChildren, "addChild 一次（FloatingLayer.as:75）");
		var f = w.layer.getChildAt(0);
		Assert.isTrue(Std.isOfType(f, HarvestAnimation), "实例即注册类 HarvestAnimation（:68-73 查类+反射构造）");
		Assert.equals(Consts.FLOAT_TYPE_HA, (cast f : FloatingBase).floatName,
			"floatName 是注册名（HarvestAnimation ctor 的 super.floatName，HarvestAnimation.as:26）");
	}

	// findFloat 复用（:58-62）：同名 float 已在树里 → 只 restart、不新建
	// 第二个实例（飘字是单例语义——收获连击时同一飘字位复用）
	public function test_floating_open_reuses_existing_instance_by_name() {
		var w = makeLayer();
		w.ctrl.register(Consts.FLOAT_TYPE_HA, HarvestAnimation);
		var evt = new FloatingEvent(FloatingEvent.FLOATING_OPEN);
		evt.floating = Consts.FLOAT_TYPE_HA;
		evt.fid = 0;
		evt.data = {"text": "", "type": "1", "cId": 2, "x": 100, "y": 200};
		w.layer.floatingOpen(evt);
		var first = w.layer.getChildAt(0);
		w.layer.floatingOpen(evt);
		Assert.equals(1, w.layer.numChildren, "复用不新建（FloatingLayer.as:58-62）");
		Assert.isTrue(w.layer.getChildAt(0) == first, "同一实例");
	}

	// 未注册名 → getClass null 静默早退（:64-66），不挂树不抛错
	public function test_floating_open_unregistered_name_is_silent_noop() {
		var w = makeLayer();
		var evt = new FloatingEvent(FloatingEvent.FLOATING_OPEN);
		evt.floating = "NoSuchFloat";
		evt.fid = 0;
		evt.data = {"text": "", "x": 1, "y": 2};
		w.layer.floatingOpen(evt);
		Assert.equals(0, w.layer.numChildren, "未注册名早退（FloatingLayer.as:69-71）");
	}
}
