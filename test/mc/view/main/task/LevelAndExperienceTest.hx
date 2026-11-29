package mc.view.main.task;

import mc.view.main.task.LevelAndExperience;
import support.MaterialFakes;
import utest.Assert;

/**
 * mc.view.main.task.LevelAndExperience 纯逻辑（issue #90 write-tests，
 * 对 stub 失败）：等级经验说明窗的 ctor 预置参数面。
 *
 * 期望值出处：legacy/decompiled/Master2_v_142/scripts/mc/view/main/task/LevelAndExperience.as
 * —— ctor :11-30 逐字（width=470、height=290——**覆写 Task 基窗的
 * 370x260**；titleIMG=getClass("LExpTitle")；operationAction=
 * closeWindow——**基窗的 fun 位在 ctor 即被钉子类方法引用**；
 * operationButtonLabel="确定"（覆写缺省「接受」）；addCancelButton=
 * false——**只留单钮**（Task 缺省双钮，本窗是单 operation 形态）；
 * getMaterial("LevelAndExperienss") 非 null 时 y=55/x=30/mouseEnabled
 * =false 经 taskAddChild 入缓存——**素材名 LevelAndExperienss 的
 * 双 s 拼写是原版逐字**（非笔误修正对象）；素材缺位（null）则不进
 * if——无任何件入缓存）。
 *
 * 驱动说明：ctor 是全部行为面（无其他方法）——write-tests 对 stub 的
 * 失败形态：Task 基类 setter 族 stub 期掷（operationAction=/addCancel
 * Button=/operationButtonLabel= 三句必经）。测试经真 ctor 驱动——实现
 * 充真身后 ctor 跑通，断言落 setter 写进的 backing 字段（@:access 读
 * Task._operationButtonLabel 等）与 addChildCache 的缓存件位。
 * LevelAndExperienss 素材假面：MaterialFakes 假域 + test root 零参
 * Sprite 假类（本目录平铺锚入编译表）——素材名按字面解析，双 s 拼写
 * 错一位假域取空、缓存不入件，测试据此红。
 */
@:access(mc.view.main.task.Task)
class LevelAndExperienceTest {
	// 素材锚在 MaterialFakes.anchor（本批 #90 四件已入——见其类头注）：
	// LevelAndExperienss 是 src/ 真身符号绑定类（bind eval 留痕不做事，
	// ctor 空 MovieClip 即假面语义，SuccessIcon 同款先例）；LExpTitle
	// 是 test root 平假面
	static var anchor:Array<Class<Dynamic>> = [LevelAndExperienss, LExpTitle];

	public function new() {}

	function setup() {
		MaterialFakes.install();
	}

	function teardown() {
		MaterialFakes.reset();
	}

	// 尺寸覆写（:14-15——470x290 覆写基窗 370x260）
	public function test_ctor_dimensions_override() {
		var win = new LevelAndExperience();
		Assert.equals(470, win.width);
		Assert.equals(290, win.height);
	}

	// 单钮预置（:18-19——operationButtonLabel "确定" 覆写缺省「接受」；
	// addCancelButton=false 只留单 operation 钮）
	public function test_ctor_single_button_preset() {
		var win = new LevelAndExperience();
		Assert.equals("确定", win._operationButtonLabel);
		Assert.isFalse(win._addCancelButton);
	}

	// operationAction 钉 closeWindow（:17——fun 位非 null：基窗
	// operation 的 `fun!=null` 门必过，点击即关窗链）
	public function test_ctor_operation_action_wired() {
		var win = new LevelAndExperience();
		Assert.notNull(win.fun);
	}

	// 素材入缓存三件写位（:21-27——LevelAndExperienss 假面在假域时：
	// 件入 addChildCache、y=55/x=30/mouseEnabled=false 逐字）
	// changed for #90 write-tests 修正（implement round 1 驳回点——eval
	// Dynamic 读 openfl 访问器恒 null 族）：缓存件以 Dynamic 接收后裸读
	// `cached.y`/`cached.x`/`cached.mouseEnabled` 恒 null（eval 无
	// implements Dynamic，访问器读不到——probe 实证）。断言改走类型化
	// 通道：for-in 循环变量先经 Std.isOfType 分流后 cast DisplayObject
	// 读回——写位本身是 ctor 里 `_loc1_:Sprite` 类型化写，读回同通道
	public function test_ctor_material_cached_with_positions() {
		var win = new LevelAndExperience();
		var cached:openfl.display.Sprite = null;
		for (c in win.addChildCache) {
			if (Std.isOfType(c, LevelAndExperienss)) cached = cast(c, openfl.display.Sprite);
		}
		Assert.notNull(cached);
		Assert.equals(55, cached.y);
		Assert.equals(30, cached.x);
		Assert.isFalse(cached.mouseEnabled);
	}

	// 素材经 taskAddChild 不直入显示树（:27——taskAddChild 缓存语义：
	// ctor 后件**不在** numChildren——init 才统一落）
	public function test_ctor_material_not_on_display_list_yet() {
		var win = new LevelAndExperience();
		var onTree = false;
		for (i in 0...win.numChildren) {
			if (Std.isOfType(win.getChildAt(i), LevelAndExperienss)) onTree = true;
		}
		Assert.isFalse(onTree);
	}

	// 素材缺位不进缓存（:22 `!=null` 判——假域复位后 getMaterial 返
	// null：addChildCache 空——缺素材部署的直通语义）
	public function test_ctor_missing_material_skips_cache() {
		MaterialFakes.reset();
		// 复位后重建空表无 HouseIcon/LevelAndExperienss 任何假面
		var win = new LevelAndExperience();
		var found = false;
		for (c in win.addChildCache) {
			if (Std.isOfType(c, LevelAndExperienss)) found = true;
		}
		Assert.isFalse(found);
	}
}
