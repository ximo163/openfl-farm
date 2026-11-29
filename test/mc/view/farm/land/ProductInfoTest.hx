package mc.view.farm.land;

import common.LocalData;
import mc.model.MData;
import mc.model.MainData;
import mc.view.farm.land.ProductInfo;
import mc.view.farm.research.ResearchModel;
import openfl.display.Sprite;
import openfl.text.TextField;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.farm.land.ProductInfo 纯逻辑（issue #91 write-tests，对 stub
 * 失败）：产物/饲料/蚊/窝棚悬停提示的 name 五分支 html 拼装与生产中
 * 追加、mY 上抬 50。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ProductInfo.as
 * —— data setter :71-181（name 分支流：
 *   "food" → "饲料 剩余:"+animalFood（:92-100——<=10 追加 "<br>动物
 *   饥饿会停止生长，请及时补充饲料。"、==MainData.MAX_FOOD(1000) 追加
 *   "<br>饲料丰足，无需添加。"——两追加互斥、11-999 无追加是钉点）；
 *   "flyContent1"/"flyContent2" → "蚊子<br>数量："+flyData.flyNum1/2
 *   （:102-108）；
 *   "house1"/"house2" → HouseStatus["den"/"shed"] 串 substring 取
 *   lastIndexOf("_")+1 到 lastIndexOf(".") 段（:115-117）——"ok" →
 *   追加 "<br>点击收获动物。"、"ing" → "<br>点击查看结束时间"、余
 *   无尾段；主体 "窝/棚<br>您当前的窝/棚为"+级+"级<br>最多能住"+
 *   getAnimalNum(级,"窝/棚")+"只动物"（容量档位出处 MainData.hx:1046
 *   ——窝 1 级 2 只、8 级恒 10）；
 *   默认产物 → productData.getProduct(name).cName+"<br>产量："+amount
 *   （:144-147）；
 *   尾扫 :152-160——动物表有 status==SHENGCHAN(4) 且 cId==param1.name
 *   命中 → htmlText **追加** "动物生产中，请稍后收获！"（无 <br> 直
 *   接拼接是钉点））；
 * —— mY :189-193（y=param1-50——族内 -30/-50/-70 不对称钉点）。
 *
 * 驱动说明：ctor 取 MData 三单例无显示依赖（:39-43）可直接 new；
 * addProductInfo 依赖 "ProductInfo" 素材（:60）——test root 假面经
 * MaterialFakes 假域补齐，info 子件读取走 shim.As3.childOf 具名子件
 * 通道。HouseStatus 经 ResearchModel.gi() 单例注入（setter 真身直存
 * ——模型侧已被 #88 充真身的存取面）；food/house 分支的图标素材
 * （FoodTips/HTips1/ITips1）无假面——getMaterial 返 null 时 _icon
 * 空引在真身是素材链炸点，测试只钉 html 面不触图标断言（实现侧
 * 空图标跳过挂接即可达面——属 implement 期的素材缺失分支，与原版
 * 部署包素材齐全的实际运行面不偏差）。
 */
@:access(mc.view.farm.land.ProductInfo)
class ProductInfoTest {
	public function new() {}

	function setup() {
		MaterialFakes.install();
		if (LocalData.rollCollection == null) {
			LocalData.rollCollection = new Sprite();
		}
		LocalData.rollCollection.scrollRect = new openfl.geom.Rectangle(0, 0, 100, 100);
	}

	function teardown() {
		MaterialFakes.reset();
	}

	function readHtml(tip:ProductInfo):String {
		return cast(shim.As3.childOf(tip.pInfo, "info"), TextField).htmlText;
	}

	// —— food 分支组（:92-100）——

	// 饲料余量中段无追加（animalFood 500 → "饲料 剩余:500" 整串——
	// 11-999 区间两追加都不触）
	public function test_food_mid_range_no_suffix() {
		var fd = MData.getInstance().farmData;
		var old = fd.animalFood;
		fd.animalFood = 500;
		var tip = new ProductInfo();
		tip.data = {name: "food", x: 100, y: 100};
		fd.animalFood = old;
		Assert.equals("饲料 剩余:500", readHtml(tip));
	}

	// 饲料 <=10 追加饥饿警示（:95-97——10 边界取等号进闸）
	public function test_food_low_appends_hunger_warning() {
		var fd = MData.getInstance().farmData;
		var old = fd.animalFood;
		fd.animalFood = 10;
		var tip = new ProductInfo();
		tip.data = {name: "food", x: 100, y: 100};
		fd.animalFood = old;
		Assert.equals("饲料 剩余:10<br>动物饥饿会停止生长，请及时补充饲料。", readHtml(tip));
	}

	// 饲料 ==MAX_FOOD 追加丰足（:98-100——MAX_FOOD=1000 出处
	// MainData.hx:84）
	public function test_food_full_appends_abundant() {
		var fd = MData.getInstance().farmData;
		var old = fd.animalFood;
		fd.animalFood = 1000;
		var tip = new ProductInfo();
		tip.data = {name: "food", x: 100, y: 100};
		fd.animalFood = old;
		Assert.equals("饲料 剩余:1000<br>饲料丰足，无需添加。", readHtml(tip));
	}

	// —— flyContent 分支组（:102-108）——

	// 蚊子数量直拼（flyData.flyNum1=7 → "蚊子<br>数量：7"）
	public function test_flyContent_counts() {
		var fd = MData.getInstance().farmData;
		var old = fd.flyData;
		fd.flyData = {flyNum1: 7, flyNum2: 3};
		var tip = new ProductInfo();
		tip.data = {name: "flyContent1", x: 100, y: 100};
		var html = readHtml(tip);
		var tip2 = new ProductInfo();
		tip2.data = {name: "flyContent2", x: 100, y: 100};
		var html2 = readHtml(tip2);
		fd.flyData = old;
		Assert.equals("蚊子<br>数量：7", html);
		Assert.equals("蚊子<br>数量：3", html2);
	}

	// —— house 分支组（:110-140）——

	// 窝 ok 尾段（HouseStatus.den 串 "..._ok.x" substring 取 "ok"
	// ——升级完成态追加 "<br>点击收获动物。"；窝 8 级容量恒 10 出处
	// MainData.hx:1046-1085 getAnimalNum >=8 档）
	public function test_house1_ok_suffix() {
		var rm = ResearchModel.gi();
		var oldHs:Dynamic = null;
		try {
			oldHs = rm.HouseStatus;
		} catch (e:Dynamic) {}
		rm.HouseStatus = {den: "a/b_upgrade_ok.png", shed: "a/b_ing.x"};
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {house1: 8, house2: 0, uId: "9"};
		var tip = new ProductInfo();
		tip.data = {name: "house1", x: 100, y: 100};
		md.host = oldHost;
		rm.HouseStatus = oldHs;
		Assert.equals("窝<br>您当前的窝为8级<br>最多能住10只动物<br>点击收获动物。", readHtml(tip));
	}

	// 棚 ing 尾段（:132-134——施工态追加 "<br>点击查看结束时间"；棚
	// 1 级容量 level+2=3——非 0 级档位出处同上）
	public function test_house2_ing_suffix() {
		var rm = ResearchModel.gi();
		var oldHs:Dynamic = null;
		try {
			oldHs = rm.HouseStatus;
		} catch (e:Dynamic) {}
		rm.HouseStatus = {den: "x", shed: "a/b_upgrade_ing.png"};
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {house1: 0, house2: 1, uId: "9"};
		var tip = new ProductInfo();
		tip.data = {name: "house2", x: 100, y: 100};
		md.host = oldHost;
		rm.HouseStatus = oldHs;
		Assert.equals("棚<br>您当前的棚为1级<br>最多能住3只动物<br>点击查看结束时间", readHtml(tip));
	}

	// 其他尾段无追加（den 串无 _ok/_ing 段 → 主体三行整——else 分支
	// :135-137）
	public function test_house1_other_no_suffix() {
		var rm = ResearchModel.gi();
		var oldHs:Dynamic = null;
		try {
			oldHs = rm.HouseStatus;
		} catch (e:Dynamic) {}
		rm.HouseStatus = {den: "plainstring", shed: "x"};
		var md = MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {house1: 1, house2: 0, uId: "9"};
		var tip = new ProductInfo();
		tip.data = {name: "house1", x: 100, y: 100};
		md.host = oldHost;
		rm.HouseStatus = oldHs;
		Assert.equals("窝<br>您当前的窝为1级<br>最多能住2只动物", readHtml(tip));
	}

	// —— 生产中追加组（:152-160）——

	// 命中生产动物追加无 br（food 名与动物 cId 同名场景不真——用默认
	// 产物分支承载：productData.getProduct 无该产物返 null 会炸——
	// 改为 house 分支同扫描；cId "house1" 不会命中。正确承载面：动物
	// cId 与产物名一致——name "1100" 类产物名。getProduct 缺产物时
	// 返兜底对象（ProductData.hx:73 cName 兜名）——钉追加串即可）
	public function test_producing_animal_appends_no_br() {
		var md = MData.getInstance().mainData;
		var oldArr = md.animalData;
		var arr:Array<Dynamic> = [];
		arr[0] = {serial: 0, cId: "1100", status: 4};
		md.animalData = arr;
		// 产物面播种——getProduct("1100") 返兜底引用（ProductData.as:53-56
		// 直返无兜底——测试经 addProduct 种入；cName 由 GetCropID 兜名
		// 不进断言面）
		var pd = MData.getInstance().productData;
		@:access(mc.model.ProductData) {
			var prods:Dynamic = pd.products;
			if (Reflect.field(prods, "1100") == null) {
				Reflect.setField(prods, "1100", {cName: "雪怪崽", amount: 2, cando: 0});
			}
		}
		var rm = ResearchModel.gi();
		var oldHs:Dynamic = null;
		try {
			oldHs = rm.HouseStatus;
		} catch (e:Dynamic) {}
		rm.HouseStatus = {den: "x", shed: "x"};
		var tip = new ProductInfo();
		tip.data = {name: "1100", x: 100, y: 100};
		md.animalData = oldArr;
		rm.HouseStatus = oldHs;
		var html = readHtml(tip);
		// 追加串直拼无 <br>（:157——htmlText += 拼接钉点）
		Assert.isTrue(html.indexOf("动物生产中，请稍后收获！") >= 0);
		Assert.isFalse(html.indexOf("<br>动物生产中") >= 0);
	}

	// 无生产动物不追加（status 3 不命中 SHENGCHAN 闸）
	public function test_no_producing_animal_no_append() {
		var md = MData.getInstance().mainData;
		var oldArr = md.animalData;
		var arr:Array<Dynamic> = [];
		arr[0] = {serial: 0, cId: "1100", status: 3};
		md.animalData = arr;
		var pd = MData.getInstance().productData;
		@:access(mc.model.ProductData) {
			var prods:Dynamic = pd.products;
			if (Reflect.field(prods, "1100") == null) {
				Reflect.setField(prods, "1100", {cName: "雪怪崽", amount: 2, cando: 0});
			}
		}
		var tip = new ProductInfo();
		tip.data = {name: "1100", x: 100, y: 100};
		md.animalData = oldArr;
		var html = readHtml(tip);
		Assert.isFalse(html.indexOf("动物生产中") >= 0);
	}

	// —— mY 定位组（:189-193）——

	// mY 上抬 50（y=param1-50——族内 -30/-50/-70 不对称钉点）
	public function test_mY_offsets_50() {
		var tip = new ProductInfo();
		tip.mY = 200;
		Assert.equals(150, tip.y);
	}
}
