package common.view.window;

import com.qzone.qfa.model.AppData;
import common.GetCropID;
import common.view.MaterialProxy;
import module.FarmApplication;
import openfl.text.TextField;
import openfl.text.TextFieldAutoSize;
import openfl.text.TextFormatAlign;
import utest.Assert;

/**
 * GiftItem 礼包条目瓦件纯逻辑（issue #124 write-tests，对 stub 失败）：
 * ctor 两态 label 装配（big/small 坐标、尺寸、autoSize、TextFormat 逐字）与
 * update() 的两支标签装配（eType 支 / type·id·num 支：名称×数量、DECORATE
 * 恒 ×1）、WEAPON 缩放 0.85 的门只读 data["eType"]、setContent 边界参数。
 *
 * 出处：
 * - legacy/decompiled/main3_v_221/scripts/common/view/window/GiftItem.as
 *   （ctor :21-46——:25 TextFormat("SimSun",20,16737792,true,…,CENTER)、:26
 *   embedFonts false、:27 selectable false；big 支 :30-33 x=0/y=115/
 *   width=120/height=30；small 支 :37-40 x=-15/y=65/autoSize=CENTER/
 *   height=30；:43-45 MaterialProxy(big?BIG:SMALL) + y=-3。update :59-91——
 *   hasOwnProperty("eType") :62 分支门、eType 支 :64-72 / type·id·num 支
 *   :76-84 同形装配 `名 + "×" + (eType==ITEM_TYPE_DECORATE ? "1" : eNum/num)`、
 *   WEAPON 缩放 :86-90）
 * - legacy/deploy/QFarmFlash/source/core/source/nc/mod/feast_getpackagelist.php:6
 *   （taskid==0 新手礼包响应 item：[{"eNum":4,"eParam":1,"eType":3},
 *   {"eNum":2,"eParam":7,"eType":1}]——JSON 数字面；JSON.decode 就是
 *   haxe.Json.parse（src/com/adobe/serialization/json/JSON.hx:22），整型键
 *   落 Int。eType 3=ITEM_TYPE_TOOL（Consts.hx:300）、1=ITEM_TYPE_SEED
 *   （:299）、2=ITEM_TYPE_DECORATE（:311）、10=ITEM_TYPE_WEAPON（:316））
 * - GetCropID.as:44-58（_toolNameMap["1"]="化肥"）、:60-68（_weaponNameMap
 *   ["5"]="青铜飞刀"）、nc_data.php:6026（crop id 7 "name":"番茄"）；Spec：
 *   spec/modules/activities.json 免费礼物 GiftItem 条目
 * - AS3 调用边界隐式强转：setContent(param1:String, param2:Int, param3:Bool
 *   =true)（MaterialProxy.as:106）与 getNameByIDType(String, String)
 *   （GetCropID.as:475）的形参——JSON 解析出的 Int eType/eParam 在原版调用点
 *   被隐式转成 String（3 → "3"），`this.data["eType"] == Consts.ITEM_TYPE_*
 *   同受 AS3 `==` 数字↔串互比约束（3 == "2" 为假、10 == "10" 为真）。Haxe
 *   不做这两项强转（eval 严格比较 2 == "2" 为假），本测试以 Int 形态数据
 *   钉住翻译必须显式等价（As3.eqString / Std.string 一族），期望按原版
 *   语义给出。
 *
 * eval 适配（RedUpWindowTest 模式）：update() 的 setContent 在真
 * MaterialProxy 上会走 RSLManager.requestClass（素材库加载，单测禁资产/
 * 网络）——_materialProxy 钉 FakeMaterialProxy（覆写只记录边界参数，
 * Sprite 真身保 scaleX/scaleY 断言）。ctor 装配面用真构造（TextField/
 * TextFormat/MaterialProxy 在 eval 全可构造，MaterialProxyTest 先例）。
 * 番茄行经 GetCropIDTest 同款 crops 注入（GetCropID.theApp =
 * new FarmApplication() + AppData "crops"），teardown 置回 null（AppData
 * 进程级单例不外带，GetCropIDTest 同款）。
 * small 支 :40 的 height=30 写入：openfl 显示栈在 autoSize 非 none 时
 * 按布局回读（空文本读回 4），写入后读不出 30 是 eval 显示栈语义而非
 * 翻译面——不钉，CI 画面门禁承接。big 支无 autoSize，几何全钉。
 */
@:access(common.view.window.GiftItem)
class GiftItemTest {
	public function new() {}

	static function pinCrops():Void {
		// GetCropID.theApp 只在 Main 启动链设置（Main.hx:246）；单测按
		// GetCropIDTest 先例装空配置 app 再注入 crops。nc_data.php:6026 的
		// id 7 番茄，仅留 getNameByIDType 读的 id/name 字段
		GetCropID.theApp = new FarmApplication();
		AppData.gi().setData("crops", [{"id": 7, "name": "番茄"}]);
	}

	public function teardown() {
		// AppData 进程级单例：crops 置回 null，别的 case 继续拿「无配置」
		//（GetCropIDTest 同款；getCropByID 的 getData==null 判定下 null 与
		// 缺键同义）
		AppData.gi().setData("crops", null);
	}

	// update() 用例的装配：真 ctor + _materialProxy 钉替身（类头注）
	private function buildItem(big:Bool):GiftItem {
		var item = new GiftItem(big);
		item._materialProxy = new FakeMaterialProxy();
		return item;
	}

	private function proxyOf(item:GiftItem):FakeMaterialProxy {
		return cast item._materialProxy;
	}

	// ctor :28-45：big/small 两态 label 坐标/尺寸/autoSize、TextFormat 逐字、
	// 素材代理尺寸档与 y=-3
	public function test_ctor_label_layout_big_and_small() {
		var big = new GiftItem(true);
		Assert.equals(0, big._label.x); // :30
		Assert.equals(115, big._label.y); // :31
		Assert.equals(120, big._label.width); // :32
		Assert.equals(30, big._label.height); // :33
		Assert.equals(TextFieldAutoSize.NONE, big._label.autoSize); // big 支不写 autoSize（AS3 默认 none）
		var small = new GiftItem(false);
		Assert.equals(-15, small._label.x); // :37
		Assert.equals(65, small._label.y); // :38
		Assert.equals(TextFieldAutoSize.CENTER, small._label.autoSize); // :39
		// :40 的 height=30 写入在 eval autoSize 布局读回下不可钉（类头注）

		for (label in [big._label, small._label]) {
			// :25 TextFormat("SimSun",20,16737792,true,…,CENTER) 逐字
			Assert.equals("SimSun", label.defaultTextFormat.font);
			Assert.equals(20, label.defaultTextFormat.size);
			Assert.equals(16737792, label.defaultTextFormat.color);
			Assert.isTrue(label.defaultTextFormat.bold);
			Assert.equals(TextFormatAlign.CENTER, label.defaultTextFormat.align);
			Assert.isFalse(label.embedFonts); // :26
			Assert.isFalse(label.selectable); // :27
		}

		// :43-45：素材代理按 big/small 落尺寸档并上移 3px
		Assert.equals(MaterialProxy.BIG, big._materialProxy.size);
		Assert.equals(MaterialProxy.SMALL, small._materialProxy.size);
		Assert.equals(-3, big._materialProxy.y);
		Assert.equals(-3, small._materialProxy.y);
	}

	// update() :62-72：eType 支标签装配（名×eNum；DECORATE 恒 ×1）、
	// :66 setContent(eType, eParam) 边界参数（AS3 隐式强转 Int → String 形参）、
	// :55 存原引用、:50 get data 回读
	public function test_update_eType_branch_label_assembly() {
		pinCrops(); // 番茄行走 getCropByID("7")（crops 配置注入）
		var cases:Array<{data:Dynamic, label:String, type:String, id:Int, why:String}> = [
			{
				data: {eNum: 4, eParam: 1, eType: 3},
				label: "化肥×4",
				type: "3",
				id: 1,
				why: "eType 3=TOOL → _toolNameMap[\"1\"] 化肥（GetCropID.as:44-58）；feast_getpackagelist.php:6 新手礼包第一条"
			},
			{
				data: {eNum: 2, eParam: 7, eType: 1},
				label: "番茄×2",
				type: "1",
				id: 7,
				why: "eType 1=SEED → crops[7] 番茄（nc_data.php:6026）；feast_getpackagelist.php:6 新手礼包第二条"
			},
			{
				data: {eNum: 99, eParam: 1, eType: 2},
				label: "装饰×1",
				type: "2",
				id: 1,
				why: "eType 2=DECORATE 恒 ×1、eNum 99 弃用（:71）"
			},
			{
				data: {eNum: 1, eParam: 5, eType: 10},
				label: "青铜飞刀×1",
				type: "10",
				id: 5,
				why: "eType 10=WEAPON → _weaponNameMap[\"5\"]（GetCropID.as:60-68）"
			}
		];
		for (c in cases) {
			var item = buildItem(false);
			var fake = proxyOf(item);
			item.data = c.data;
			Assert.equals(c.label, item._label.text, c.why);
			Assert.equals(c.type, fake.lastType, c.why); // :66 setContent(eType 强转 String 后, eParam)
			Assert.equals(c.id, fake.lastId, c.why);
			Assert.isTrue(fake.lastEnable, c.why); // MaterialProxy.as:106 缺省 enable=true
			Assert.equals(1, fake.callCount, c.why); // :66 恰一次
			Assert.equals(c.data, item.data, c.why); // :55 存原引用、:50 回读
		}
	}

	// update() :74-85：无 eType 键走 type/id/num 同形支——标签与 :78
	// setContent(type, id) 边界参数同 eType 支形态，键名换 type/id/num；
	// DECORATE 同样恒 ×1（:83 三元读 type）
	public function test_update_type_branch_label_assembly() {
		pinCrops();
		var cases:Array<{data:Dynamic, label:String, type:String, id:Int, why:String}> = [
			{
				data: {num: 4, id: 1, type: 3},
				label: "化肥×4",
				type: "3",
				id: 1,
				why: "type 3=TOOL → 化肥；与 eType 支同形（:78/:80/:83 对照 :66/:68/:71）"
			},
			{
				data: {num: 2, id: 7, type: 1},
				label: "番茄×2",
				type: "1",
				id: 7,
				why: "type 1=SEED → crops[7] 番茄（nc_data.php:6026）"
			},
			{
				data: {num: 99, id: 1, type: 2},
				label: "装饰×1",
				type: "2",
				id: 1,
				why: "type 2=DECORATE 恒 ×1、num 99 弃用（:83）"
			}
		];
		for (c in cases) {
			var item = buildItem(false);
			var fake = proxyOf(item);
			item.data = c.data;
			Assert.equals(c.label, item._label.text, c.why);
			Assert.equals(c.type, fake.lastType, c.why); // :78 setContent(type 强转 String 后, id)
			Assert.equals(c.id, fake.lastId, c.why);
			Assert.equals(1, fake.callCount, c.why);
		}
	}

	// update() :86-90：WEAPON 缩放门只读 data["eType"]——eType 支 eType==10
	// 时 scaleX/scaleY=0.85；非 WEAPON 不动；type 支即便 type==10 也不缩
	//（:86 读的是 eType——type 支缺 eType 键，原版 undefined == "10" 为假）
	public function test_update_weapon_scale_gate_reads_eType_only() {
		var weapon = buildItem(false);
		weapon.data = {eNum: 1, eParam: 5, eType: 10};
		Assert.equals(0.85, proxyOf(weapon).scaleX); // :88
		Assert.equals(0.85, proxyOf(weapon).scaleY); // :89

		var tool = buildItem(false);
		tool.data = {eNum: 4, eParam: 1, eType: 3};
		Assert.equals(1, proxyOf(tool).scaleX); // 非 WEAPON 不进 :88-89
		Assert.equals(1, proxyOf(tool).scaleY);

		// type 支：标签走 :83 的 num 装配照出，但缩放门不缩
		var typeWeapon = buildItem(false);
		typeWeapon.data = {num: 1, id: 5, type: 10};
		Assert.equals("青铜飞刀×1", typeWeapon._label.text); // :83
		Assert.equals(1, proxyOf(typeWeapon).scaleX); // :86 读 eType 缺键 → 假
		Assert.equals(1, proxyOf(typeWeapon).scaleY);
	}
}

// MaterialProxy 替身：真身 setContent 会走 RSLManager.requestClass（素材库
// 加载，单测禁资产/网络，MaterialProxyTest 也只覆盖 "5"/"6"/"7" 内置路）。
// 覆写只记录边界参数；构造走真身（ctor 纯字段赋值，eval 可构造），
// Sprite 真实 scaleX/scaleY 保 :88-89 缩放断言。
private class FakeMaterialProxy extends MaterialProxy {
	public var lastType:String = null;
	public var lastId:Int = 0;
	public var lastEnable:Bool = false;
	public var callCount:Int = 0;

	public function new() {
		super();
	}

	override public function setContent(param1:String, param2:Int, param3:Bool = true):Void {
		this.callCount++;
		this.lastType = param1;
		this.lastId = param2;
		this.lastEnable = param3;
	}
}
