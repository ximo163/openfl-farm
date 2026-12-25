package tools;

import common.CommonData;

/**
 * issue #354：serverTime 受控值注入面（write-tests 阶段为 throw stub，
 * implement 原地填充；契约由 test/mc/model/MainDataGetKey2Test.hx 钉死，
 * 该文件类头写明本面每个方法的行为出处）。
 *
 * 为什么存在：MainDataTest.test_getKey2_sha1_of_server_time 期望值对定点
 * 1700000000 求 SHA1，但 CommonData.get_serverTime（src/common/CommonData.hx
 * :163-167）非零分支是 `_serverTime + (Math.floor(getTimer()/1000) -
 * _clientTime)`——锚点与读数跨整秒边界即漂 1 秒（#328 run 首轮实证
 * sha1('1700000001')、二轮复绿），墙钟竞态 flaky，且传递性违反「单测不
 * 读真实时间」纪律（CLAUDE.md 测试规则）。
 *
 * 受控值为什么是 0（纯分支锚，本面选型登记）：非零锚点下 getter 的
 * floor(getTimer()/1000) 项随真实时钟整秒推进，注入与读数之间必然开着
 * 墙钟窗口——不存在钉死它的钉法（CommonData 是翻译类不许动，
 * openfl.Lib.getTimer 也拦不进测试侧）。唯一无窗通道是 get_serverTime
 * 的 `_serverTime == 0` 早退支（CommonData.hx:164-165：直接 return 0，
 * 根本不读 getTimer）——注入面钉的就是这个态。issue 给的两个选型
 * （构造前 setter / 给测试用的注入面）里走后者：公共 setter 的 ±1
 * 摄动守卫（CommonData.hx:142-145，|新值-旧值|<=1 时 no-op）在
 * _serverTime 落在 0 邻域时静默吞掉赋值（如残留 0.5），纯分支没钉上、
 * 墙钟窗口悄悄回归，setter 另有 _clientTime=floor(getTimer()/1000) 的
 * 真表读；直写两个静态位（@:access，HealthModelTest /
 * CardsGameControllerTest 先例）把态钉死。
 *
 * 原版没有的测试基建，出处 // issue #354。按「stub 归树」规矩放
 * tools/tools/（test/ 对 implement 是 append-only 定稿区，骨架放进去
 * 填不了——#56 教训；test.hxml 已 -cp tools）。
 */
@:access(common.CommonData)
class ServerTimePin {
	static var savedServerTime:Float = 0;
	static var savedClientTime:Float = 0;

	/** 注入受控值：钉 `CommonData._serverTime = 0`、`_clientTime = 0`
	 * （get_serverTime 的 _serverTime==0 纯分支——此后 getter 恒报 0、
	 * 不触 getTimer），返回受控值。两次调用跨整秒边界不再影响任何期望。 */
	public static function inject():Float {
		CommonData._serverTime = 0;
		CommonData._clientTime = 0;
		return CommonData._serverTime;
	}

	/** 模拟跨整秒边界：漂移项 floor(getTimer()/1000)-_clientTime 等效推进
	 * n 秒（直写 `_clientTime -= n`，不读真实时间、不 sleep）——供用例内
	 * 自证「注入与读数之间过了秒边界，期望不变」。 */
	public static function crossSecondBoundaries(n:Int):Void {
		CommonData._clientTime -= n;
	}

	/** 保存/还原 CommonData 的两个静态位（用例首尾卫生，HealthModelTest
	 * 的 setup/teardown 保存还原同款）——注入不污染后续用例。 */
	public static function save():Void {
		savedServerTime = CommonData._serverTime;
		savedClientTime = CommonData._clientTime;
	}

	public static function restore():Void {
		CommonData._serverTime = savedServerTime;
		CommonData._clientTime = savedClientTime;
	}
}
