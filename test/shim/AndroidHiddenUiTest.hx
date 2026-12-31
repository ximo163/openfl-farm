package shim;

import common.Consts;
import utest.Assert;

/**
 * shim.AndroidHiddenUi 隐藏面闭集（// issue #465 write-tests 阶段，对
 * throw stub 失败）。
 *
 * 被测是谁：android 界面隐藏面的判定核——原版没有的东西（port 层平台胶水，
 * 需求出处全部是 // issue #465，所有者 2026-12-29）：右侧「好友和同学」
 * 侧边栏（收起时的竖条和展开后的面板——同一 Consts.LAYER_FRIEND 层，
 * module/FarmStage.hx:214 建、ModuleFriends 装进去，FarmApplication.hx:922-
 * 925）与右下角绿色圆形刷新按钮（shim.RefreshButton 本体，挂
 * LAYER_TOPMOST）在 android 上「看不见，也点不到」，但**功能不动**——好友
 * 模块与按钮代码保留、照常加载、监听不动（// issue #465 行为表逐字行）。
 * html5 保持现状：场景测试（tools/scenario.mjs 的 clickRefresh、好友相关
 * 场景）和画面基线依赖两者可见（// issue #465 实现方向第 1/2 条）——隐藏
 * 只在 android 生效。
 *
 * 为什么钉闭集而不只钉两个正例：issue 的实现方向明写「把好友层整层
 * visible = false」「RefreshButton 照常安装，本体设为不可见」——隐藏面
 * 恰好两件、不得外溢。LAYER_TOPMOST 不隐是结构性需求（按钮挂它上面，
 * 但重载转圈遮罩 UserChangingBar 与 GameGuide 同层——整层隐了重载期间遮罩
 * 就没了）；其余十一个农场层（场景内容/工具/任务/窗口/提示/浮动/光标……）
 * 任何一个被隐都是别的模块的显示事故。闭集表把「只隐两件」钉死。
 *
 * 接线面不进单测：#if android 目标闸、farmView 层与按钮本体的 visible 翻
 * 转（FarmApplication.startup 末尾 install 旁的新接线点——issue 实现方
 * 向「只加一行」）都归 implement 的 runtime 面，eval 不可观察；本文件只
 * 钉平台中立的纯判定（issue 实现方向「隐藏逻辑若因 #if android 无法在
 * eval 测，把『该隐藏哪些』提成可单测的函数」的逐字落点）。
 *
 * stub 阶段失败点：shouldHide 是 throw stub，闭集表测红；
 * test_refreshButtonNameConstantMatchesButtonInstanceName 是常量锚定的稳定
 * 性契约（#462 TouchTipPlacementWiringTest「stub 阶段平凡绿，implement
 * 扩出跟随族即红」同款先例）——常量本身就是 write-tests 立的契约数据不
 * 是实现，stub 阶段按设计绿；implement 若把常量改得与 RefreshButton ctor
 * 的本体名漂移，android 隐藏接线按名找不到按钮，此测即红。
 */
class AndroidHiddenUiTest {
	public function new() {}

	// 隐藏面闭集表（// issue #465）：逐层名 + 按钮本体名遍历——恰好
	// LAYER_FRIEND 与 REFRESH_BUTTON_NAME 两件判真，其余全假。层名全集出处
	// src/common/Consts.hx:38-49（农场场景层的完整清单，FarmStage.hx 建层
	// 时按这些常量钉 name）
	public function test_shouldHideClosedSetOnlyFriendLayerAndRefreshButton() {
		var rows:Array<{label:String, name:String, want:Bool, src:String}> = [
			{
				label: "好友层（LAYER_FRIEND）",
				name: Consts.LAYER_FRIEND, want: true,
				src: "// issue #465「右侧『好友和同学』侧边栏（收起时的竖条和展开后的面板）：看不见，也点不到」+ 实现方向「把好友层整层 visible = false」"
			},
			{
				label: "刷新按钮本体名",
				name: AndroidHiddenUi.REFRESH_BUTTON_NAME, want: true,
				src: "// issue #465「右下角绿色圆形刷新按钮：看不见，也点不到」+ 实现方向「RefreshButton 照常安装，本体设为不可见。监听必须保留，它还要负责同步金币」"
			},
			{
				label: "LAYER_TOPMOST（按钮所在层，不隐——遮罩/GameGuide 同层）",
				name: Consts.LAYER_TOPMOST, want: false,
				src: "// issue #465 隐藏面闭集不隐所在层——UserChangingBar 转圈遮罩与 GameGuide 同挂 LAYER_TOPMOST（FarmApplication.hx:973，src/shim/RefreshButton.hx 显示面注）"
			},
			{
				label: "LAYER_SCENE_CONTENT（场景内容层）",
				name: Consts.LAYER_SCENE_CONTENT, want: false,
				src: "// issue #465 隐藏面闭集：农场场景本体照常可见"
			},
			{
				label: "LAYER_TOOLS（工具层）",
				name: Consts.LAYER_TOOLS, want: false,
				src: "// issue #465 隐藏面闭集：底部工具条照常可见可点"
			},
			{
				label: "LAYER_TASK（任务层）",
				name: Consts.LAYER_TASK, want: false,
				src: "// issue #465 隐藏面闭集"
			},
			{
				label: "LAYER_WILD（野兽层）",
				name: Consts.LAYER_WILD, want: false,
				src: "// issue #465 隐藏面闭集"
			},
			{
				label: "LAYER_DAILYMISSION（每日任务层）",
				name: Consts.LAYER_DAILYMISSION, want: false,
				src: "// issue #465 隐藏面闭集"
			},
			{
				label: "LAYER_STRONG_GUIDE（强引导层）",
				name: Consts.LAYER_STRONG_GUIDE, want: false,
				src: "// issue #465 隐藏面闭集"
			},
			{
				label: "LAYER_WINDOW（窗口层）",
				name: Consts.LAYER_WINDOW, want: false,
				src: "// issue #465 隐藏面闭集：商店/仓库/弹窗照常"
			},
			{
				label: "LAYER_TIP（提示层）",
				name: Consts.LAYER_TIP, want: false,
				src: "// issue #465 隐藏面闭集：长按提示照常（#462）"
			},
			{
				label: "LAYER_FLOATING（飘字层）",
				name: Consts.LAYER_FLOATING, want: false,
				src: "// issue #465 隐藏面闭集：±N 飘字照常（金币同步的可视通道）"
			},
			{
				label: "LAYER_CURSOR（光标层）",
				name: Consts.LAYER_CURSOR, want: false,
				src: "// issue #465 隐藏面闭集"
			},
			{
				label: "未知名字（闭集外一律不隐）",
				name: "__no_such_widget__", want: false,
				src: "// issue #465「隐藏掉即可」只点了两件——闭集外任何名字都不隐，外溢即是别的模块的显示事故"
			}
		];
		for (row in rows) {
			Assert.equals(row.want, AndroidHiddenUi.shouldHide(row.name),
				'shouldHide(${row.name}) —— ${row.label}（${row.src}）');
		}
	}

	// 按钮名常量锚定（// issue #465）：REFRESH_BUTTON_NAME 必须与
	// RefreshButton ctor 钉的名逐字一致（src/shim/RefreshButton.hx:114
	// `this.name = "__refresh__"`——tools/scenario.mjs clickRefresh 执行器
	// 与探针同键）。判定核与接线按名找按钮，字面漂移两边就找不到彼此
	public function test_refreshButtonNameConstantMatchesButtonInstanceName() {
		Assert.equals("__refresh__", AndroidHiddenUi.REFRESH_BUTTON_NAME,
			"REFRESH_BUTTON_NAME == \"__refresh__\"（shim.RefreshButton.hx:114 ctor 钉的本体名；scenario.mjs clickRefresh 同键——html5 探针与 android 隐藏接线共用此字面，// issue #465 隐藏面定位键）");
	}
}
