package;

import openfl.display.MovieClip;

// DataLoading —— PackBarTest/SelectWindowTest 的素材假面（issue #92
// write-tests）。mc.view.common.DataLoading ctor 按名取素材
// `MaterialLib.getInstance().getMaterial("DataLoading")` 并 `as MovieClip`
// 后 `.stop()`（DataLoading.as:23-26）——SelectWindow/BuyFoodWindow 的
// `dataLoading` 字段初始化器（SelectWindow.as:51、BuyFoodWindow.as:44）
// 在真 ctor 链里必跑，childClick/buyButtonClick 的被测支路 `new
// SelectWindow()`/`new BuyFoodWindow()`（PackBar.as:525、SelectWindow.
// as:321）无从绕开；素材库在 eval 为空时 null.stop() 即 Null Access。
// MaterialLib 假域注入按名字面解析（support.MaterialFakes 头注释）——
// 本类即以字面名落 root 包。空 MovieClip：测试只断言开窗事件与窗类型，
// 不涉加载动画时间轴；真实符号在牧场公共素材库（#pasture 资产片），
// 本类不进 src/（不造产品树）。
@:keep
class DataLoading extends MovieClip {
	public function new() {
		super();
	}
}
