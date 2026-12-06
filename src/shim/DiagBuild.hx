package shim;

/**
 * shim.DiagBuild —— 诊断会话头的构建信息烘焙（// issue #184，平台胶水，
 * 原版没有，与 shim.DiagLog 同属一条需求）。
 *
 * 为什么存在：DiagLog 会话头要记「构建 git sha、构建时间」（issue A 节），
 * 而 Project.xml 受保护（不给加 -D 定义的口子）、构建工具链也不会注入。
 * Haxe 的 macro 函数是唯一不碰工程文件的编译期通道：每次编译（html5 构建、
 * CI 出 APK）求值一次，把值直接烤进产物。两个函数都纯只读、任何失败一律
 * 回落字面量，绝不让诊断信息把构建弄红。运行期读不到 .git（浅克隆、
 * 残缺检出）不是错误——"unknown" 本身就是诚实的会话头字段。
 */
class DiagBuild {
	/**
	 * 构建时的 git sha（前 12 位，足以定位 commit）。读法兼容 .git 的两种
	 * 形态：普通克隆/CI checkout 的目录、worktree 的 "gitdir: <path>"
	 * 指针文件。HEAD 是 "ref: <ref>" 时读 ref 文件；ref 被 pack（
	 * packed-refs）时读不到，回落 unknown——CI 的 fresh checkout ref 是
	 * 散文件，不受影响。
	 */
	macro public static function sha():haxe.macro.Expr {
		var value:String = "unknown";
		try {
			var gitDir:String = ".git";
			if (sys.FileSystem.exists(".git") && !sys.FileSystem.isDirectory(".git")) {
				var pointer:String = StringTools.trim(sys.io.File.getContent(".git"));
				if (StringTools.startsWith(pointer, "gitdir:")) {
					gitDir = StringTools.trim(pointer.substr("gitdir:".length));
				}
			}
			var headPath:String = gitDir + "/HEAD";
			if (sys.FileSystem.exists(headPath)) {
				var head:String = StringTools.trim(sys.io.File.getContent(headPath));
				if (StringTools.startsWith(head, "ref: ")) {
					var refPath:String = gitDir + "/" + head.substr(5);
					if (sys.FileSystem.exists(refPath)) {
						value = StringTools.trim(sys.io.File.getContent(refPath));
					}
				} else {
					value = head;
				}
			}
			if (value != "unknown" && value.length > 12) {
				value = value.substr(0, 12);
			}
		} catch (e:Dynamic) {
			value = "unknown";
		}
		return macro $v{value};
	}

	/** 构建时刻（编译机本地时间，Date.toString() 形态；CI 出 APK 时即 CI 时间）。 */
	macro public static function stamp():haxe.macro.Expr {
		return macro $v{Date.now().toString()};
	}
}
