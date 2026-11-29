package mc.view.main.levelup;

/**
 * mc.view.main.levelup.LevelUpModel —— LevelUpModel.as 的签名面 stub
 * （issue #90 write-tests 立，implement 充真身）。
 * legacy 出处：decompiled/Master2_v_142/scripts/mc/view/main/levelup/LevelUpModel.as
 * （53 行——升级弹窗数据模型：DEN/SHED_UPDATE_INFO 窝棚升级等级表 +
 * DEN/SHED_UPDATE_INFO_NUM 加养数表（**两表长度 13 vs 8**——窝棚表 13
 * 级、加养表只到第 8 级，>8 级科研线 DenShedItemRender 按 level-8 拼
 * "X级科研"不读本表）；getPanelURL 读 config.@url 经 GetCropID.addPrefix；
 * isYellow 读 host.yellowstatus>=1）。
 */
@:keep
class LevelUpModel {
	// LevelUpModel.as:10-16（四表逐字——DEN 窝 13 级 0,1,4,8,12,16,20,24,
	// 30,36,43,51,59；SHED 棚错开 2,6,10,14,18,22,26,28,33,39,47,55,64；
	// NUM 表各只 8 位——窝 2,1,2,1,1,1,1,1 / 棚 3,1,1,1,1,1,1,1）
	public static final DEN_UPDATE_INFO:Array<Dynamic> = [0, 1, 4, 8, 12, 16, 20, 24, 30, 36, 43, 51, 59];
	public static final SHED_UPDATE_INFO:Array<Dynamic> = [2, 6, 10, 14, 18, 22, 26, 28, 33, 39, 47, 55, 64];
	public static final DEN_UPDATE_INFO_NUM:Array<Dynamic> = [2, 1, 2, 1, 1, 1, 1, 1];
	public static final SHED_UPDATE_INFO_NUM:Array<Dynamic> = [3, 1, 1, 1, 1, 1, 1, 1];

	public function new() {
		throw new openfl.errors.Error("not implemented");
	}

	// LevelUpModel.as:30-33（getPanelURL——GetCropID.addPrefix(config.@url)）
	public function getPanelURL():String {
		throw new openfl.errors.Error("not implemented");
	}

	// LevelUpModel.as:35-38（getYellowURL——恒 "tools.php?mod=vip"）
	public function getYellowURL():String {
		throw new openfl.errors.Error("not implemented");
	}

	// LevelUpModel.as:40-44（isYellow——host.yellowstatus!=undefined&&>=1）
	public function isYellow():Bool {
		throw new openfl.errors.Error("not implemented");
	}

	// LevelUpModel.as:46-49（getLevelUpPicURL——恒 "module/mc/icon/levelUp.jpg"）
	public function getLevelUpPicURL():String {
		throw new openfl.errors.Error("not implemented");
	}
}
