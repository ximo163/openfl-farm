package module.cardsgame;

import com.qzone.corelib.net.RSLManager;
import common.Settings;
import events.ViewEvent;
import openfl.events.MouseEvent;
import openfl.system.ApplicationDomain;
import support.FakeConfigModel;
import utest.Assert;

/**
 * CardsGameWindowItem 纯逻辑（issue #245 write-tests，全部用例对 stub
 * 失败——stub ctor 削到 bare super、registerListeners throw，ctor 形状条
 * 因此对 stub 红、对 implement 真身绿，才是有效门禁：review-tests round 1
 * 驳回点）。出处：legacy/decompiled/cards_v_1/
 * scripts/module/cardsgame/CardsGameWindowItem.as（行号按 FFDec 导出文件）。
 *
 * setMatetialContent 的 _material.setContent("6", …) 链走 Utils.getMaterial
 * → RSLManager.getClass 读 applicationDomain（null 即空指针炸）——钉
 * currentDomain 后 hasDefinition 恒 false → getMaterial 回 null →
 * setChildObject(null) 安全早退（GiftWindowTest 同款，MaterialProxy.hx
 * :392-397 有 null 门）。
 *
 * unverified（不在单测，见收尾 JSON）：GlowFilter 参数面（:95
 * 滤镜数组——openfl filters 读回经克隆不做逐字断言，视觉归 CI 画面比对）、
 * addTurnOverBg/addButton 的素材面（:110-126/:154-168 getMaterial 在 eval
 * 恒 null）。
 */
@:access(module.cardsgame.CardsGameWindowItem)
class CardsGameWindowItemTest {
	public function new() {}

	var savedDomain:ApplicationDomain;

	public function setup() {
		savedDomain = RSLManager.applicationDomain;
		RSLManager.applicationDomain = ApplicationDomain.currentDomain;
		Settings.getInstance().setConfigDataModel(null);
	}

	public function teardown() {
		RSLManager.applicationDomain = savedDomain;
		Settings.getInstance().setConfigDataModel(null);
	}

	// :19-23 事件常量 + :45-60 ctor 行为形状：光标/按钮位、素材代理落位
	// （对 stub 红——stub ctor 削到 bare super，随 implement 真身逐字落位后
	// 转绿；若真身被回退本条复红，才是有效门禁）
	public function test_event_constants_and_ctor_shape() {
		Assert.equals("childClick", CardsGameWindowItem.CHILD_CLICK);
		Assert.equals("childOut", CardsGameWindowItem.CHILD_OUT);
		Assert.equals("childOver", CardsGameWindowItem.CHILD_OVER);
		var item = new CardsGameWindowItem();
		Assert.isTrue(item.buttonMode);
		Assert.isTrue(item.useHandCursor);
		Assert.isTrue(item.mouseChildren);
		Assert.equals(5, item._material.x); // :51
		Assert.equals(1, item._material.y); // :52
		Assert.isTrue(item.contains(item._material)); // :53 addChild
	}

	// :62-74 returnTips 两文案逐字（含全角标点）：真值位
	// _num+_per+_giftName+"，已放入您的"+_storeName（:67）、假值位
	// _num+_per+_giftName+"，继续努力，明天再来试试吧！"（:71）；字段值
	// 取 nc_addon.php:209 金币行（num "100"/per "个"/name "金币"/store
	// "金币帐户"）
	public function test_returnTips_assembles_verbatim_strings() {
		var item = new CardsGameWindowItem();
		item._num = "100";
		item._per = "个";
		item._giftName = "金币";
		item._storeName = "金币帐户";
		Assert.equals("100个金币，已放入您的金币帐户", item.returnTips(true));
		Assert.equals("100个金币，继续努力，明天再来试试吧！", item.returnTips(false));
	}

	// :76-101 setMatetialContent：按 cardsGameRewards 配置行装载
	// _giftName/_storeName/_num/_per（:84-87 原样 String 位不数值化），
	// 角标文本 htmlText="×"+_num（:100）、textColor 4358144（:90）、
	// x=14/y=53（:92-93）、selectable=false（:94）、默认字体方正粗圆简体
	// 居中 16 粗体（:88-91）；行用 nc_addon.php:209 金币行
	public function test_setMatetialContent_loads_row_and_badge() {
		Settings.getInstance().setConfigDataModel(new FakeConfigModel({
			cardsGameRewards: {
				"3": {bid: "3", cId: "1", type: "6", name: "金币", num: "100", store: "金币帐户", per: "个"}
			}
		}));
		var item = new CardsGameWindowItem();
		item.setMatetialContent("3");
		Assert.equals("金币", item._giftName);
		Assert.equals("金币帐户", item._storeName);
		Assert.equals("100", item._num);
		Assert.equals("个", item._per);
		Assert.equals("×100", item._numTxt.htmlText);
		Assert.equals(4358144, item._numTxt.textColor);
		Assert.equals(14, item._numTxt.x);
		Assert.equals(53, item._numTxt.y);
		Assert.isFalse(item._numTxt.selectable);
		var fmt = item._numTxt.defaultTextFormat;
		Assert.equals("方正粗圆简体", fmt.font);
		Assert.equals(16, fmt.size);
		Assert.isTrue(fmt.bold);
		Assert.isTrue(item.contains(item._numTxt)); // :97 addChild 先于 htmlText
	}

	// :103-152 三监听转发：CLICK/MOUSE_OVER/ROLL_OUT → 同名 CHILD_* 的
	// ViewEvent（bubbles=true，data=_item）；_item 此版本恒 null（ctor :58），
	// 钉 null 透传与事件名/冒泡位
	public function test_mouse_events_forward_as_child_view_events() {
		var item = new CardsGameWindowItem();
		var seen:Array<String> = [];
		var datas:Array<Dynamic> = [];
		var bubbles:Array<Bool> = [];
		for (name in [CardsGameWindowItem.CHILD_CLICK, CardsGameWindowItem.CHILD_OVER, CardsGameWindowItem.CHILD_OUT]) {
			item.addEventListener(name, function(e:ViewEvent) {
				seen.push(e.type);
				datas.push(e.data);
				bubbles.push(e.bubbles);
			});
		}
		item.dispatchEvent(new MouseEvent(MouseEvent.CLICK));
		item.dispatchEvent(new MouseEvent(MouseEvent.MOUSE_OVER));
		item.dispatchEvent(new MouseEvent(MouseEvent.ROLL_OUT));
		Assert.equals(3, seen.length);
		Assert.isTrue(seen.indexOf(CardsGameWindowItem.CHILD_CLICK) != -1);
		Assert.isTrue(seen.indexOf(CardsGameWindowItem.CHILD_OVER) != -1);
		Assert.isTrue(seen.indexOf(CardsGameWindowItem.CHILD_OUT) != -1);
		for (b in bubbles) {
			Assert.isTrue(b); // :104/:142/:149 转发 bubbles=true
		}
		for (d in datas) {
			Assert.isNull(d); // data=_item，ctor 恒 null（:58）
		}
	}

	// :135-138 data getter：返回 _item 原值（ctor 恒 null）
	public function test_data_getter_returns_item_field() {
		var item = new CardsGameWindowItem();
		Assert.isNull(item.data);
	}
}
