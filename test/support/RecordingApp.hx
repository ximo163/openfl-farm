package support;

import com.qzone.qfa.control.Application;

/**
 * Application 记录型替身（issue #245 write-tests，签到翻牌模块请求侧
 * 测试用）：NetHelper.sendRequest 逐字尾调
 * `theApp.run(CommandList.SERVICE_REQUEST, Utils.buildRequest(cmd,args),
 * "", null, success, fail)`（NetHelper.hx:42-59），真身 Application.run
 * （Application.hx:66-87）会同步 Type.createInstance + execute() 那条
 * Command——eval 单测不联网也不跑命令链（CLAUDE.md 测试规则）。本类覆写
 * run 只记 param2（buildRequest 产物 {cmdID,__body,__method,__format}，
 * Utils.hx:33-45）不出网；覆写签名重复默认参数值合法（write-tests 探针
 * 实证编译通过）。测试把 NetHelper.theApp 置换为本类实例截获入参（钉
 * 「同 mod 不同 cmd 参数面」——spec/modules/cards-game-ui.json note 6），
 * setup/teardown 存取复原。
 */
class RecordingApp extends Application {
	// run 截获的 param2 序列（每次 sendRequest 一条）
	public var requests:Array<Dynamic>;

	public function new() {
		super();
		this.requests = new Array();
	}

	public override function run(param1:Class<Dynamic>, param2:Dynamic = null, param3:String = "", param4:Dynamic = null, param5:Dynamic = null,
			param6:Dynamic = null):Void {
		this.requests.push(param2);
	}
}
