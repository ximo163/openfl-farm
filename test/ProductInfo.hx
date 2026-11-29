package;

import openfl.display.MovieClip;
import openfl.text.TextField;

// ProductInfo —— HunterInfoTest/ProductInfoTest/AnimalInfoTest 的素材
// 假面（issue #91 write-tests）。HunterInfo.addProductInfo 与
// ProductInfo.addProductInfo 按 "ProductInfo" 名取素材
// （HunterInfo.as:49/ProductInfo.as:60），MaterialLib 假域注入按名字面
// 解析（support.MaterialFakes 头注释）——本类即以该名字面落 root 包；
// 子件命名 info 让 set data 的 `pInfo.info as TextField` 经
// As3.childOf 具名子件通道命中（childOf 先 Reflect 后
// getChildByName，As3.hx:86-95——eval 的 MovieClip 动态反射拿不到
// 子件须走 getChildByName 面）。真实符号在牧场 farmui 库（#pasture
// 资产片），本类不进 src/（不造产品树）。
@:keep
class ProductInfo extends MovieClip {
	public function new() {
		super();
		var info = new TextField();
		info.name = "info";
		addChild(info);
	}
}
