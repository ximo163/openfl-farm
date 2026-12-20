// 探针件（#270 android 红自动开工单实弹验证用）：故意语法错——让 android
// 构建在 haxe 编译步红掉，触发 failure 分支开工单步。仅存在于探针分支，
// 永不进 main（探针跑完即从分支移除）。
class ProbeBreak270 {
	static function boom():Void {
		this is deliberately not valid haxe;
	}
}
