package mc.view.main.levelup;

import mc.view.main.levelup.LevelUpModel;
import utest.Assert;

/**
 * mc.view.main.levelup.LevelUpModel 纯逻辑（issue #90 write-tests，对
 * stub 失败）：升级弹窗数据模型的四表逐字、常量 URL 与黄钻判式。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModel.as
 * —— 四表 :10-16（DEN_UPDATE_INFO=[0,1,4,8,12,16,20,24,30,36,43,51,59]
 * 13 位；SHED_UPDATE_INFO=[2,6,10,14,18,22,26,28,33,39,47,55,64] 13
 * 位错开；DEN_UPDATE_INFO_NUM=[2,1,2,1,1,1,1,1]、SHED_UPDATE_INFO_NUM
 * =[3,1,1,1,1,1,1,1] 各只 8 位——两表长度相异本身是钉点：>8 级科研
 * 线不读 NUM 表）。
 * —— getYellowURL :35-38（恒 "tools.php?mod=vip"——无参无条件）。
 * —— getLevelUpPicURL :46-49（恒 "module/mc/icon/levelUp.jpg"）。
 * —— isYellow :40-44（mainData.host 存在且 host.yellowstatus>=1 才真——
 * yellowstatus 0/缺位皆假）。
 *
 * 驱动说明：ctor 掷 stub（LevelUpModel.as:26-28 原版 ctor 读 config
 * 存 _config——stub 期掷），测试经 Type.createEmptyInstance 跳过；
 * 常量表是 static final 直读（无需实例）。isYellow 依赖 mainData.host
 * ——MData/MainData 真身已充（issue #88），测试锚 host 样本驱动。
 */
@:access(mc.view.main.levelup.LevelUpModel)
class LevelUpModelTest {
	public function new() {}

	// 四表逐字（:10-16）——DEN 窝表 13 位全序列
	public function test_den_update_info_verbatim() {
		Assert.equals(13, LevelUpModel.DEN_UPDATE_INFO.length);
		var expect = [0, 1, 4, 8, 12, 16, 20, 24, 30, 36, 43, 51, 59];
		for (i in 0...expect.length) {
			Assert.equals(expect[i], LevelUpModel.DEN_UPDATE_INFO[i]);
		}
	}

	// SHED 棚表 13 位错开（:11——同级棚比窝晚 2 级起步）
	public function test_shed_update_info_verbatim() {
		Assert.equals(13, LevelUpModel.SHED_UPDATE_INFO.length);
		var expect = [2, 6, 10, 14, 18, 22, 26, 28, 33, 39, 47, 55, 64];
		for (i in 0...expect.length) {
			Assert.equals(expect[i], LevelUpModel.SHED_UPDATE_INFO[i]);
		}
	}

	// NUM 加养表只 8 位（:13-16——长度相异钉点：窝 2,1,2,1,1,1,1,1 /
	// 棚 3,1,1,1,1,1,1,1——棚首 3 窝首 2 是不对称钉点）
	public function test_num_tables_verbatim_length_eight() {
		Assert.equals(8, LevelUpModel.DEN_UPDATE_INFO_NUM.length);
		Assert.equals(8, LevelUpModel.SHED_UPDATE_INFO_NUM.length);
		var denExpect = [2, 1, 2, 1, 1, 1, 1, 1];
		var shedExpect = [3, 1, 1, 1, 1, 1, 1, 1];
		for (i in 0...8) {
			Assert.equals(denExpect[i], LevelUpModel.DEN_UPDATE_INFO_NUM[i]);
			Assert.equals(shedExpect[i], LevelUpModel.SHED_UPDATE_INFO_NUM[i]);
		}
	}

	// getYellowURL 恒定串（:36-37）
	public function test_getYellowURL_constant() {
		var m = cast(Type.createEmptyInstance(LevelUpModel), LevelUpModel);
		Assert.equals("tools.php?mod=vip", m.getYellowURL());
	}

	// getLevelUpPicURL 恒定串（:47-48）
	public function test_getLevelUpPicURL_constant() {
		var m = cast(Type.createEmptyInstance(LevelUpModel), LevelUpModel);
		Assert.equals("module/mc/icon/levelUp.jpg", m.getLevelUpPicURL());
	}

	// isYellow yellowstatus>=1 真（:41-43——host.yellowstatus 数值 1）
	public function test_isYellow_true_when_status_one() {
		var m = cast(Type.createEmptyInstance(LevelUpModel), LevelUpModel);
		var md = mc.model.MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {yellowstatus: 1};
		var r = m.isYellow();
		md.host = oldHost;
		Assert.isTrue(r);
	}

	// isYellow yellowstatus 0 假（:41-43 `>=1` 判式——0 不进）
	public function test_isYellow_false_when_status_zero() {
		var m = cast(Type.createEmptyInstance(LevelUpModel), LevelUpModel);
		var md = mc.model.MData.getInstance().mainData;
		var oldHost:Dynamic = md.host;
		md.host = {yellowstatus: 0};
		var r = m.isYellow();
		md.host = oldHost;
		Assert.isFalse(r);
	}
}
