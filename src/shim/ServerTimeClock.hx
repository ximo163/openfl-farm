package shim;

/**
 * CommonData.serverTime 的计时器读取注入面（// issue #409；write-tests 阶段
 * 为 throw stub，implement 原地填充，并把 src/common/CommonData.hx 的两处
 * 计时器调用位（set_serverTime :153 / get_serverTime :167）改指本类——本
 * 类填了但 CommonData 未接线时契约测试照红，两条改动同属 implement 一个
 * 交付。契约由 test/mc/fBridge/FRequestDecorationTimeTest.hx 钉死，该文件
 * 类头写明每个行为断言的出处）。
 *
 * 为什么存在（#396 判定，#354 同族的非零定点残余）：FRequestTest 对装饰段
 * 断言具体非零数——farmTime=="1700000000"、pastureKey==SHA1("1700000000")
 * （legacy/decompiled/Master2_v_142/scripts/mc/FBridge/FRequest.as:145-147：
 * farmTime=String(int(CommonData.serverTime))、
 * pastureKey=MainData.getKey2()=SHA1(String(serverTime))，MainData.as:343-346）
 * ——锚点经公共 setter 重锚（CommonData.as:126-134：±1 守卫外落位
 * _serverTime、_clientTime=int(getTimer()/1000)），但 get_serverTime 非零
 * 分支叠 `floor(getTimer()/1000)-_clientTime` 整秒漂移（CommonData.as
 * :141-148 / src/common/CommonData.hx:163-167）——计时器读数随真实时钟整秒
 * 走，锚定与读数之间的窗跨整秒边界即红（#328 run 首轮实证
 * sha1('1700000001')、二轮复绿；#354 修 MainDataTest 时 write-tests 判定
 * 「FRequestTest 另单跟进」的同族残余）。
 *
 * #354 的 0 纯分支锚（tools.ServerTimePin）不能搬用：受控值必须钉 0 才走
 * `_serverTime == 0` 早退支、根本不触计时器——非零定点断言用不了该支
 * （#354 lesson「非零锚结构性带窗」）。#409 方向（issue 原文）：把被测路径
 * 里「读真实钟」的读取注入化——锚面注入已有先例（公共 set_serverTime 本
 * 就是测试的锚面，FRequestTest 旧 setup :48 同款），计时器读取同样给出注入
 * 面：**未 pin 时 getTimer() 逐值直通 openfl.Lib.getTimer（生产行为零差，
 * 唯一可观察差异只在测试 pin 之后）**；pin 后 setter 的 _clientTime 落位与
 * getter 的漂移项同钟源，锚定与读数之间窗恒为零——被测路径不再碰真实钟，
 * 跨秒边界与断言无关（issue 验收「可构造边界场景」基于本面）。
 *
 * 归树说明（#56 规矩）：本类是产品面不是 tools/ 验证基建——完工后
 * CommonData（生产代码）的计时器读取经此，必须存在于生产构建（Project.xml
 * 只 -cp src；受控值状态只能挂产品可见代码，tools/ 类不进生产构建）。
 * setter/getter 同钟源的 #245 约束自动保持：两处调用位共用本读点。
 * CommonData 的调用位改指本类属翻译类调用形态偏差（未 pin 直通、生产
 * 行为零差）：PORT-NOTE 随调用位改动落在 src/common/CommonData.hx 的
 * import 行（#245 在同一对行上改计时器量化并配 PORT-NOTE 的先例）；
 * deviations.json 登记型候选（本头注点名、事实照抄）走人维护路径的手工
 * PR 代登（CLAUDE.md 2026-12-04 授权；该行族对测试确定性的敏感已有
 * lesson 在案）。
 */
class ServerTimeClock {
	/** pin 态：false＝逐值直通真实计时器（生产行为零差）。 */
	static var pinned:Bool = false;

	/** 受控毫秒——pin 后 getTimer() 恒报此值。 */
	static var pinnedMs:Int = 0;

	/** 生产读点：CommonData set/get serverTime 的计时器读取（原直读
	 * openfl.Lib.getTimer）。未 pin 时逐值直通真实计时器（行为零差）；
	 * pin 后恒报受控毫秒、不触真实钟。 */
	public static function getTimer():Int {
		if (!pinned) {
			return openfl.Lib.getTimer();
		}
		return pinnedMs;
	}

	/** 钉受控毫秒（绝对值改钉、可重复调用）：此后 getTimer() 恒返回 ms。
	 * 改钉即受控钟「走了 |新-旧| 毫秒」——供测试构造「锚定后时钟跨过整秒
	 * 边界」的场景（等效 #354 ServerTimePin.crossSecondBoundaries 的推进
	 * 面，但推的是被测路径真读的那只钟）。 */
	public static function pin(ms:Int):Void {
		pinned = true;
		pinnedMs = ms;
	}

	/** 解除钉住：getTimer() 回到真实计时器直通——用例收尾卫生，受控态
	 * 不泄漏给后续用例/套件。 */
	public static function unpin():Void {
		pinned = false;
	}
}
