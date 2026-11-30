package mc.view.farm.packBar;

import mc.model.MainData;
import mc.view.ViewEvent;
import mc.view.farm.packBar.PackItem;
import openfl.display.MovieClip;
import openfl.events.MouseEvent;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.packBar.PackItem 纯逻辑（issue #92 write-tests，对 stub
 * 失败）：背包瓦片的 id 取位（cId 优先 tId 兜底）、lock 滤镜链、类型
 * 分派（"12" 科研件/"2"·"7_34" 灰卡）、setAmount 角标几何、CLICK 冒泡
 * 转派。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/packBar/PackItem.as
 * —— data setter :99-170（type=int(value.type)（有 type 键时）；id：
 *   **cId 键优先、否则 tId** :111-116；hasOwnProperty("lock") → 摘除
 *   CLICK 监听 + filters=MainData.lockFilter（[ColorMatrixFilter(
 *   0.3,0.7,0.11,...)]），否则 filters=null + 重挂监听 :122-129；
 *   type "12" → 素材 "Tool_12_"+id 入树 :139-142；type "2" 或
 *   ("7"&&id==34) → 素材 "Tool_2_"+id 入树 + 灰卡 ColorMatrixFilter
 *   [0.3,0.6,0.082,...] :143-148；type "10"&&appid=="353" → wp 武器
 *   件 :165-169；amount 键在 → setAmount）；
 * —— setAmount :178-196（TextField "embedFontA"/12/8999699/RIGHT/
 *   embedFonts/宽 30 高 16/autoSize LEFT/selectable=false/mouseEnabled
 *   =false；x=61-textWidth-5、y=61-height；GlowFilter(16777215,1,2,2,
 *   10,2)）；
 * —— childClick :69-74（转派 ViewEvent CHILD_CLICK bubbles=true
 *   data=_data——原事件是挂在瓦片自身的 CLICK 监听，data setter 非
 *   lock 支重挂的即是它）。
 *
 * 驱动说明：ctor(param1) 素材装配（stub 期掷）——
 * Type.createEmptyInstance 跳过 ctor + __children 补丁（eval 空实例
 * 的 DisplayObjectContainer 内表缺位，容器实测补丁后 addChild/
 * getChildByName/numChildren 可用）+ childObjcet/childObjcet2/wp
 * 字段不注入（测试支路不触 type "9"/默认支）。Tool_12_5/Tool_12_9/
 * Tool_2_1/Tool_2_34 假面经 MaterialFakes 假域命中。cId/tId 支用
 * 5/9 两个 id 区分：{cId:5,tId:9,type:"12"} 挂 Tool_12_5 证明 cId
 * 优先；{tId:9,type:"12"} 挂 Tool_12_9 证明 tId 兜底。
 */
@:access(mc.view.farm.packBar.PackItem)
class PackItemTest {
	public function new() {}

	function setup() {
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
	}

	function makeItem():PackItem {
		var item:PackItem = cast Type.createEmptyInstance(PackItem);
		Reflect.setField(item, "__children", []);
		// __transform 补丁（PackBarTest.makeHList 先例）：空实例跳过
		// DisplayObject ctor 后 __transform 为 null，平时无碍——但
		// dispatchEvent(MouseEvent) 走 openfl 的 __getRenderTransform→
		// __updateTransforms 链读 `local`（=__transform）的矩阵字段
		// （DisplayObject.hx:1196-1202/:1951-1996），CLICK 转派两个用例
		// 实测 field access on null；真构造里 Sprite.new 初始化它
		Reflect.setField(item, "__transform", new openfl.geom.Matrix());
		return item;
	}

	// 在瓦片子树里找名字面（时间轴具名件通道——测试假面子件名区分
	// cId/tId 支）
	function findNamed(item:PackItem, name:String):Bool {
		for (i in 0...item.numChildren) {
			var c = item.getChildAt(i);
			if (Std.isOfType(c, openfl.display.DisplayObjectContainer)) {
				var dc = cast(c, openfl.display.DisplayObjectContainer);
				if (dc.numChildren > 0 && dc.getChildAt(0).name == name) {
					return true;
				}
			}
		}
		return false;
	}

	// type "12" cId 优先（:111-116/:139-142——{cId:5,tId:9} 挂
	// Tool_12_5 不挂 Tool_12_9）
	public function test_data_type12_prefers_cid() {
		var item = makeItem();
		item.data = {type: "12", cId: 5, tId: 9};
		Assert.isTrue(findNamed(item, "t12c5"));
		Assert.isFalse(findNamed(item, "t12c9"));
	}

	// type "12" tId 兜底（:114-116——cId 键缺位走 tId）
	public function test_data_type12_falls_back_tid() {
		var item = makeItem();
		item.data = {type: "12", tId: 9};
		Assert.isTrue(findNamed(item, "t12c9"));
	}

	// lock 链（:122-126——hasOwnProperty("lock") → filters =
	// MainData.lockFilter 一枚 ColorMatrix）
	public function test_data_lock_applies_lockfilter() {
		var item = makeItem();
		item.data = {type: "12", cId: 5, lock: true};
		Assert.equals(1, item.filters.length);
	}

	// 非 lock 支滤镜空化（:127-129——filters=null）
	public function test_data_no_lock_nulls_filters() {
		var item = makeItem();
		item.data = {type: "12", cId: 5};
		Assert.isTrue(item.filters == null || item.filters.length == 0);
	}

	// type "2" 灰卡（:143-148——素材入树 + 灰矩阵滤镜挂上卡面）
	public function test_data_type2_gray_card() {
		var item = makeItem();
		item.data = {type: "2", tId: 1};
		var card:MovieClip = null;
		for (i in 0...item.numChildren) {
			var c = item.getChildAt(i);
			if (Std.isOfType(c, MovieClip)) card = cast c;
		}
		Assert.notNull(card);
		Assert.equals(1, card.filters.length);
	}

	// type "7" 只有 id==34 走灰卡支（:143——`"7" && id == 34` 合取：
	// id 34 挂 Tool_2_34）
	public function test_data_type7_id34_gray_card() {
		var item = makeItem();
		item.data = {type: "7", tId: 34};
		Assert.isTrue(findNamed(item, "t2c34"));
	}

	// setAmount 文本与滤镜（:178-196——text 字符串化 + GlowFilter 一枚）
	public function test_setAmount_text_and_glow() {
		var item = makeItem();
		item.setAmount(42);
		Assert.notNull(item.amountText);
		Assert.equals("42", item.amountText.text);
		Assert.equals(1, item.amountText.filters.length);
		Assert.isFalse(item.amountText.selectable);
		Assert.isFalse(item.amountText.mouseEnabled);
	}

	// setAmount 几何（:190-191——x=61-textWidth-5、y=61-height）：赋值
	// 时刻的 textWidth/height 都要经 autoSize=LEFT 重测（:180-184 先
	// height=16 再 autoSize 再赋 text，重测后 18-19px、字体度量环境
	// 相关——eval 实测 19，与 45 常量不符），故两断言都钉关系不钉
	// 常量：textWidth>=0 → x<=56；y==61-重测后 height
	public function test_setAmount_geometry() {
		var item = makeItem();
		item.setAmount(7);
		Assert.floatEquals(61 - item.amountText.height, item.amountText.y);
		Assert.isTrue(item.amountText.x <= 56);
	}

	// setAmount amount 键自动触发（:171-174——data 带 amount →
	// setAmount(amount)）
	public function test_data_amount_key_sets_amount() {
		var item = makeItem();
		item.data = {type: "12", cId: 5, amount: 3};
		Assert.equals("3", item.amountText.text);
	}

	// CLICK 转派（:69-74/:127-129——非 lock 支重挂的瓦片 CLICK →
	// ViewEvent CHILD_CLICK bubbles=true data=_data）
	public function test_childClick_redispatches_child_click() {
		var item = makeItem();
		var data = {type: "12", cId: 5};
		item.data = data;
		var hits = 0;
		var gotData:Dynamic = null;
		// 冒泡观测：挂父级——bubbles=true 才到得了
		var parent = new openfl.display.Sprite();
		parent.addChild(item);
		parent.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) {
			hits++;
			gotData = e.data;
		});
		item.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		Assert.equals(1, hits);
		Assert.equals(data, gotData);
	}

	// lock 支摘除 CLICK 监听（:122-124——lock 件点击不转派）
	public function test_locked_item_no_click_redispatch() {
		var item = makeItem();
		item.data = {type: "12", cId: 5, lock: true};
		var hits = 0;
		var parent = new openfl.display.Sprite();
		parent.addChild(item);
		parent.addEventListener(ViewEvent.CHILD_CLICK, function(e:ViewEvent) hits++);
		item.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		Assert.equals(0, hits);
	}
}
