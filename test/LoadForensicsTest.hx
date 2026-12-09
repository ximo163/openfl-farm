package;

import shim.LoadForensics;
import utest.Assert;

/**
 * boot-stall 取证注册表的纯逻辑（issue #211）：「已发起、未完成」判定
 * （endAt==null，报错也是终态）、终态只闭未闭项（同 id 顺序两次加载互不
 * 串扰）、bootReport 拷贝语义（改拷贝不动注册表）。
 *
 * 出处：取证基建（shim/LoadForensics.hx，原版无对应物，#181 登记的 boot-stall
 * flake 的取证链——why 见其头注）。eval 目标上 recordStart 走 #else 分支
 * （无 window/注入路径），照常入表、返回恒 false——注入形态的演示走
 * SCENARIO_SWALLOW_LIB 场景跑，不进单测。
 *
 * 时钟约束：registry 内部取钟，断言对钟值不敏感（只断结构 + startAt<=endAt
 * 的偏序——同源时钟读数，任何真实时刻下恒成立），不读/不断言绝对时间。
 */
class LoadForensicsTest {
	public function new() {}

	private function entriesOf(rep:Dynamic, id:String):Array<Dynamic> {
		var out:Array<Dynamic> = [];
		for (l in (rep.loads : Array<Dynamic>)) {
			if (Reflect.field(l, "id") == id) {
				out.push(l);
			}
		}
		return out;
	}

	public function test_recordStart_marks_pending_until_terminal() {
		var url = "http://test/module/__forensics_a.swf";
		// 非 html5（eval 测试线）无注入路径：recordStart 恒返回 false（照常入表）
		Assert.isFalse(LoadForensics.recordStart("__forensics_a", url));
		var mine = entriesOf(LoadForensics.bootReport(), "__forensics_a");
		Assert.equals(1, mine.length);
		Assert.equals(url, Reflect.field(mine[0], "url"));
		Assert.isTrue(Reflect.field(mine[0], "endAt") == null);
		LoadForensics.recordEnd("__forensics_a");
		// 完成是终态：条目数不变、endAt 落定、无报错
		LoadForensics.recordEnd("__forensics_a");
		LoadForensics.recordEnd("__forensics_a");
		mine = entriesOf(LoadForensics.bootReport(), "__forensics_a");
		Assert.equals(1, mine.length);
		Assert.isTrue(Reflect.field(mine[0], "endAt") != null);
		Assert.isTrue(Reflect.field(mine[0], "startAt") <= Reflect.field(mine[0], "endAt"));
		Assert.isTrue(Reflect.field(mine[0], "error") == null);
	}

	public function test_recordError_is_terminal_and_only_closes_pending() {
		LoadForensics.recordStart("__forensics_b1", "http://test/module/__forensics_b1.swf");
		LoadForensics.recordStart("__forensics_b2", "http://test/module/__forensics_b2.swf");
		LoadForensics.recordError("__forensics_b1", "io #2100");
		var b1 = entriesOf(LoadForensics.bootReport(), "__forensics_b1");
		var b2 = entriesOf(LoadForensics.bootReport(), "__forensics_b2");
		Assert.equals(1, b1.length);
		Assert.equals(1, b2.length);
		Assert.equals("io #2100", Reflect.field(b1[0], "error"));
		Assert.isTrue(Reflect.field(b1[0], "endAt") != null);
		// 未涉及项不受影响（另一个 swf 仍 pending——stall 报告据此区分卡在哪个）
		Assert.isTrue(Reflect.field(b2[0], "endAt") == null);
		// 终态后再 recordEnd 不改写（只闭未闭项）
		LoadForensics.recordEnd("__forensics_b1");
		b1 = entriesOf(LoadForensics.bootReport(), "__forensics_b1");
		Assert.equals("io #2100", Reflect.field(b1[0], "error"));
	}

	public function test_same_id_sequential_loads_get_separate_entries() {
		LoadForensics.recordStart("__forensics_c", "http://test/module/__forensics_c.swf");
		LoadForensics.recordEnd("__forensics_c");
		LoadForensics.recordStart("__forensics_c", "http://test/module/__forensics_c.swf");
		var mine = entriesOf(LoadForensics.bootReport(), "__forensics_c");
		Assert.equals(2, mine.length);
		Assert.isTrue(Reflect.field(mine[0], "endAt") != null);
		Assert.isTrue(Reflect.field(mine[1], "endAt") == null);
		LoadForensics.recordEnd("__forensics_c");
		mine = entriesOf(LoadForensics.bootReport(), "__forensics_c");
		Assert.isTrue(Reflect.field(mine[1], "endAt") != null);
		Assert.isTrue(Reflect.field(mine[0], "endAt") <= Reflect.field(mine[1], "endAt"));
	}

	public function test_bootReport_returns_copy_not_live_registry() {
		var rep:Dynamic = LoadForensics.bootReport();
		var before:Int = (rep.loads : Array<Dynamic>).length;
		(rep.loads : Array<Dynamic>).pop();
		(rep.loads : Array<Dynamic>).push({id: "tampered"});
		var after:Dynamic = LoadForensics.bootReport();
		Assert.equals(before, (after.loads : Array<Dynamic>).length);
		Assert.equals(0, entriesOf(after, "tampered").length);
	}
}
