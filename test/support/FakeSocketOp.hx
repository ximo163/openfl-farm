package support;

import framework.net.core.HttpOperationEx;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;

/**
 * HttpOperationEx 传输层替身（issue #463 write-tests，HttpOperationEx 超时
 * 隔离 / HttpConnectionPool 复用 / 扩建超时链路三个测试文件共用）：
 * 测试要驱动的是 HttpOperationEx 真身的超时状态机与收尾次序，只有传输层
 * （URLLoader.load 真发网络）必须换——eval 无 Lib.current，裸 load 直接崩
 * （RecordingURLLoader.hx 类头）。换法选 override open()：借出侧的
 * CmdServiceRequest.prepare 每次借出都调 open()（CmdServiceRequest.hx:107，
 * 原版如此），open() 无条件新建 _urlLoader——往池里预置 RecordingURLLoader
 * 撑不过一次借出，只有 open() 的产物本身是替身才能贯穿借出/复用全周期。
 * override 体逐字复制被测实现的 open()（HttpOperationEx.hx:83-96）只换
 * 构造的类：四个监听（COMPLETE/SECURITY_ERROR/IO_ERROR/HTTP_STATUS）的
 * 挂法保持原版——监听挂在哪个加载器上是复用验收的要件，替身不得简化。
 * 超时计时（_timer/timerFn）、m_isHandled 去重门、clearAll/close 收尾次序
 * 全是真身。
 */
class FakeSocketOp extends HttpOperationEx {
	public function new(param1:String = "", param2:Dynamic = null) {
		super(param1, param2);
	}

	// HttpOperationEx.hx:83-96 逐字，唯 `new URLLoader()` → `new RecordingURLLoader()`
	public override function open():Void {
		try {
			if (_urlLoader != null) {
				close();
			}
			_urlLoader = new RecordingURLLoader();
			_urlLoader.dataFormat = _format;
			_urlLoader.addEventListener(Event.COMPLETE, handleComplete, false, 0, true);
			_urlLoader.addEventListener(SecurityErrorEvent.SECURITY_ERROR, handleError, false, 0, true);
			_urlLoader.addEventListener(IOErrorEvent.IO_ERROR, ioerrorHandler, false, 0, true);
			_urlLoader.addEventListener(HTTPStatusEvent.HTTP_STATUS, httpStatusHandler, false, 0, true);
		} catch (e:openfl.errors.Error) {
			var ev:IOErrorEvent = new IOErrorEvent("networkError");
			ev.text = e.message;
			ioerrorHandler(ev);
		}
	}
}
