package support;

import com.qzone.qfa.interfaces.IModel;

/**
 * IModel 表替身（issue #245 write-tests，cards-game-ui 三个测试类共用——
 * 与 ShopModelTest 内的私有 FakeConfigModel 同构）：按构造时给的表对象
 * 应答 getData（Reflect.field 直查，键缺位回 null——Settings 侧
 * getCardsGameReward/IDs 的 null 门因此可被测到），其余接口方法空实现。
 * 测试经 Settings.setConfigDataModel 注入、teardown 置 null 复原。
 */
class FakeConfigModel implements IModel {
	var tables:Dynamic;

	public function new(tables:Dynamic) {
		this.tables = tables;
	}

	public function getData(param1:String):Dynamic {
		return Reflect.field(this.tables, param1);
	}

	public function flush():Void {}

	public function setData(param1:String, param2:Dynamic):Bool {
		return true;
	}

	public function notify(param1:String):Void {}

	public function removeNotifier(param1:String, param2:Dynamic):Void {}

	public function addNotifier(param1:String, param2:Dynamic):Void {}
}
