package support;

import openfl.net.URLLoader;
import openfl.net.URLRequest;

/**
 * URLLoader 记录型替身（issue #463 write-tests，HttpOperationEx 超时/复用
 * 测试共用）：openfl 9.5.2 真身 load() 首行读
 * `Lib.current.loaderInfo.url`，eval 无 Lib.current 应用实例，裸路径直接
 * null 字段访问崩（RecordingLoader.hx 类头已实证同族）。本类覆写 load
 * 只记 URLRequest 不出网；事件面（COMPLETE/IO_ERROR/HTTP_STATUS 的派发
 * 与监听）走 EventDispatcher 真身——测试要验的正是监听的挂/摘，不能替。
 * 构造零副作用（URLLoader 真 ctor 本就空转，可正常 new）。
 */
class RecordingURLLoader extends URLLoader {
	// 每次 load 的 URLRequest 顺序记录——「发出了新请求」断言的依据
	public var loads:Array<URLRequest> = [];

	public function new() {
		super();
	}

	public override function load(request:URLRequest):Void {
		loads.push(request);
	}
}
