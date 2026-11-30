package mc.view.farm;

import mc.model.MData;
import mc.view.farm.DiyScene;
import utest.Assert;

/**
 * mc.view.farm.DiyScene 纯逻辑（issue #92 write-tests，对 stub 失败）：
 * 窝棚场景的本类私有「限容表」getAnimalNum 与 nongliang 文案拼装。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/farm/DiyScene.as
 * —— getAnimalNum :516-535（**本类私有表，与 MainData.getAnimalNum
 *   的档位表不同，原版如此**：param2=="窝" 时 param1==2||param1==0
 *   → 2、否则 1；param2=="棚" 时 param1==0 → 3、否则 1；其余 param2
 *   缺省返 2；消费点在 reclaimPay 的「还需N只动物入住」提示串，
 *   :1224 `"num":this.getAnimalNum(LocalData.houseLevel, ...)`)——
 *   对照 MainData.getAnimalNum（MainData.as 的窝 1→2/2→3/≥3→+2、
 *   棚非 0→+2）表义全异，勿对齐；
 * —— getWoNongLiang :1019-1024（host.animal1 + "/" +
 *   mainData.getAnimalNum(level,"窝")——denominator 是 MainData 的表
 *   不是本类私有表）；
 * —— getPengNongLiang :433-438（host.animal2 + "/" +
 *   mainData.getAnimalNum(level,"棚")，同构）。
 *
 * DiyScene 主体（1273 行）其余面全是显示/事件/素材装配：reclaimClick
 * 的按钮名路由、onComp 的 DIY 装饰子树摆放、窝棚动画族
 * （showWoAnimation/speak/makeMirror）、UpgradeWindow/UpdataDen 开窗
 * 链——依 CLAUDE.md 测试规则不进纯逻辑单测，CI 场景连拍门禁承接。
 *
 * 驱动说明：ctor 素材装配（stub 期掷）——Type.createEmptyInstance
 * 跳过 ctor；getAnimalNum 是表驱动纯函数，无显示态依赖。getWoNongLiang/
 * getPengNongLiang 消费 mainData.getAnimalNum（真身已在仓）+ host
 * 的 animal1/animal2 注入；MainData.getAnimalNum 期望值出处
 * MainData.as:859-885（窝 level 1→2、棚 level 非 0→level+2）。
 */
@:access(mc.view.farm.DiyScene)
class DiySceneTest {
	var oldHost:Dynamic;

	public function new() {}

	function setup() {
		var md = MData.getInstance().mainData;
		oldHost = md.host;
	}

	function teardown() {
		MData.getInstance().mainData.host = oldHost;
	}

	function makeScene():DiyScene {
		return cast Type.createEmptyInstance(DiyScene);
	}

	// 私有表窝支（:519-523——窝 level 2→2、0→2、其余→1）
	public function test_getAnimalNum_wo_table() {
		var scene = makeScene();
		Assert.floatEquals(2, scene.getAnimalNum(2, "窝"));
		Assert.floatEquals(2, scene.getAnimalNum(0, "窝"));
		Assert.floatEquals(1, scene.getAnimalNum(1, "窝"));
		Assert.floatEquals(1, scene.getAnimalNum(8, "窝"));
	}

	// 私有表棚支（:524-531——棚 level 0→3、其余→1）
	public function test_getAnimalNum_peng_table() {
		var scene = makeScene();
		Assert.floatEquals(3, scene.getAnimalNum(0, "棚"));
		Assert.floatEquals(1, scene.getAnimalNum(1, "棚"));
		Assert.floatEquals(1, scene.getAnimalNum(8, "棚"));
	}

	// 私有表缺省支（:533-534——非窝非棚 param2 恒 2）
	public function test_getAnimalNum_default_returns_two() {
		var scene = makeScene();
		Assert.floatEquals(2, scene.getAnimalNum(0, "池"));
		Assert.floatEquals(2, scene.getAnimalNum(5, ""));
	}

	// getWoNongLiang 串（:1019-1024——animal1 + "/" + MainData 表：
	// level 1 窝→2，「3/2」）
	public function test_getWoNongLiang_string() {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", animal1: 3, animal2: 4};
		var scene = makeScene();
		Assert.equals("3/2", scene.getWoNongLiang(1));
	}

	// getPengNongLiang 串（:433-438——animal2 + "/" + MainData 表：
	// level 2 棚→2+2=4，「4/4」）
	public function test_getPengNongLiang_string() {
		var md = MData.getInstance().mainData;
		md.host = {uId: "100", animal1: 3, animal2: 4};
		var scene = makeScene();
		Assert.equals("4/4", scene.getPengNongLiang(2));
	}
}
