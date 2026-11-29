package mc.view.farm.land;

import mc.view.main.tip.Tip;

/**
 * mc.view.farm.land.ProductInfo —— ProductInfo.as 的签名面 stub
 * （issue #91 write-tests 扩面，implement 充真身——产物/饲料/窝棚/蚊
 * 悬停提示 196 loc：name 五分支流（food/flyContent1/flyContent2/
 * house1/house2/产物默认）html 拼装 + 生产中追加 + mY 上抬 50）。
 * 签名逐字取自
 * legacy/decompiled/Master2_v_142/scripts/mc/view/farm/land/ProductInfo.as。
 */
@:keep
class ProductInfo extends Tip {
	public function new() {
		super();
	}

	// ProductInfo.as:24-36（backing——farmData/mainData/productData/
	// pInfo 私有件声明：createEmptyInstance 真空注入须在类内存在）
	private var farmData:mc.model.FarmData;
	private var mainData:mc.model.MainData;
	private var productData:mc.model.ProductData;
	private var pInfo:openfl.display.MovieClip;

	// ProductInfo.as:71-181（data 覆写——food "饲料 剩余:"+n（<=10 追加
	// 饥饿警示、==MAX_FOOD 追加丰足）；flyContent "蚊子<br>数量："；
	// house1/2 按 HouseStatus 串 substring 取 ok/ing 尾段；默认产物
	// cName+产量；动物生产中追加 "动物生产中，请稍后收获！"）
	override public function set_data(param1:Dynamic):Dynamic {
		throw new openfl.errors.Error("not implemented");
	}

	// ProductInfo.as:183-187（mX 覆写——x=param1）
	override public function set_mX(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}

	// ProductInfo.as:189-193（mY 覆写——y=param1-50）
	override public function set_mY(param1:Float):Float {
		throw new openfl.errors.Error("not implemented");
	}
}
