package framework.net.core;

import com.qzone.qfa.managers.events.RequestEvent;
import com.qzone.qfa.managers.operation.HttpOperation;
import framework.net.CommandDefs;
import shim.As3.getTimer; // PORT-NOTE: 同 CommonData——eval 上 openfl getTimer 为负
import shim.DiagLog;
import openfl.events.Event;
import openfl.events.HTTPStatusEvent;
import openfl.events.IOErrorEvent;
import openfl.events.SecurityErrorEvent;
import openfl.events.TimerEvent;
import openfl.net.URLLoader;
import openfl.utils.Timer;

// framework.net.core.HttpOperationEx —— HttpOperationEx.as 逐句对应。
//（字段/方法名保持原版：测试直排 m_isHandled/m_timerValue/_timer 等私有成员）
class HttpOperationEx extends HttpOperation {
	// HttpOperationEx.as:12
	private static var _timer:Timer;

	// HttpOperationEx.as:14-22
	private var m_isHandled:Bool;
	private var m_requestNum:Int;
	private var m_reload:Bool;
	private var m_timeout:Int;
	private var m_timerValue:Int;

	// HttpOperationEx.as:30-43
	public function new(param1:String = "", param2:Dynamic = null) {
		super(param1, param2);
		m_timerValue = 0;
		m_timeout = 60 * 1000;
		m_requestNum = 0;
		m_reload = false;
		m_isHandled = false;
		if (_timer == null) {
			_timer = new Timer(1000);
			_timer.start();
		}
	}

	// HttpOperationEx.as:45-55
	private override function handleComplete(param1:Event):Void {
		var _loc2_:Dynamic = null;
		DiagLog.netEnd(param1.currentTarget); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		if (m_isHandled == false) {
			_loc2_ = Reflect.field(param1.currentTarget, "data");
			// PORT-NOTE: 偏差候选「请求超时改为逐请求有效」的复用保护（issue #463
			// 「防止回复处理时误伤新请求」）：RESULT 派发期间 CmdServiceRequest.destroy
			// 会把本对象 free 回池（CmdServiceRequest.hx:114-122 在 onRequestSuccess/
			// onRequestFailed 末尾同步执行），池复用链上借到同一个对象的新请求会
			// open() 换加载器、send() 重置状态——派发前后 _urlLoader 不再是同一个
			// 就说明本请求已不是对象的当前请求，后置的 m_isHandled 写回与 clearAll
			// 必须跳过，否则会摘掉新请求的监听、关死新请求的去重门，新请求永远
			// 没有回音。timerFn/ioerrorHandler/httpStatusHandler 同构
			var loaderAtSettle:URLLoader = _urlLoader;
			dispatchEvent(new RequestEvent(RequestEvent.RESULT, _loc2_));
			if (_urlLoader != loaderAtSettle) {
				return;
			}
			m_isHandled = true;
		}
		clearAll();
	}

	// HttpOperationEx.as:57-60
	private override function handleError(param1:Event):Void {
		clearAll();
	}

	// HttpOperationEx.as:62-81
	public override function send(param1:Dynamic = null):Void {
		var arg:Dynamic = param1;
		try {
			super.send(arg);
		} catch (e:openfl.errors.Error) {
			// PORT-NOTE: IOErrorEvent.NETWORK_ERROR 在 openfl 被裁（值 "networkError"
			// 恒定），此事件只直传 ioerrorHandler 读 .text，类型串不可观察
			var ev:IOErrorEvent = new IOErrorEvent("networkError");
			ev.text = e.message;
			ioerrorHandler(ev);
			return;
		}
		m_timerValue = getTimer();
		m_requestNum = 0;
		m_isHandled = false;
		_timer.addEventListener(TimerEvent.TIMER, timerFn, false, 0, true);
		// PORT-NOTE: 偏差候选「请求超时改为逐请求有效」（issue #463）：原版共享
		// 静态 _timer 只在这里挂监听、不重启动——clearAll/httpStatusHandler 的
		// _timer.stop() 一旦被任何一个请求的收尾触发，之后发出的所有请求都不再有
		// 超时兜底。修复后每次发送都确保计时在走（openfl 与 Flash 的 start() 对
		// 已在运行的计时器都是无操作，反复调无副作用）
		_timer.start();
	}

	// HttpOperationEx.as:83-105
	public override function open():Void {
		try {
			if (_urlLoader != null) {
				close();
			}
			_urlLoader = new URLLoader();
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

	// HttpOperationEx.as:107-146
	private function timerFn(param1:TimerEvent):Void {
		var _loc2_:Int = getTimer();
		var _loc3_:Dynamic = null;
		if (m_reload == true) {
			if (_loc2_ - m_timerValue > m_timeout && m_requestNum == 0) {
				_urlLoader.load(_urlReq);
				m_timerValue = _loc2_;
				m_requestNum = 1;
			} else if (_loc2_ - m_timerValue > m_timeout && m_requestNum == 1) {
				if (m_isHandled == false) {
					_loc3_ = {
						"errorType": CommandDefs.HTTP_ERR_TIMEOUT,
						"content": ""
					};
					DiagLog.netEnd(this._urlLoader, "timeout"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——须在 clearAll 置空 _urlLoader 前记录
					// PORT-NOTE: 复用保护同 handleComplete（issue #463）
					var loaderAtSettle:URLLoader = _urlLoader;
					dispatchEvent(new RequestEvent(RequestEvent.FAULT, _loc3_));
					if (_urlLoader != loaderAtSettle) {
						return;
					}
					m_isHandled = true;
				}
				clearAll();
			}
		} else if (_loc2_ - m_timerValue > m_timeout) {
			if (m_isHandled == false) {
				_loc3_ = {
					"errorType": CommandDefs.HTTP_ERR_TIMEOUT,
					"content": ""
				};
				DiagLog.netEnd(this._urlLoader, "timeout"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）——须在 clearAll 置空 _urlLoader 前记录
				// PORT-NOTE: 复用保护同 handleComplete（issue #463）
				var loaderAtSettle:URLLoader = _urlLoader;
				dispatchEvent(new RequestEvent(RequestEvent.FAULT, _loc3_));
				if (_urlLoader != loaderAtSettle) {
					return;
				}
				m_isHandled = true;
			}
			clearAll();
		}
	}

	// HttpOperationEx.as:148-174
	private function httpStatusHandler(param1:HTTPStatusEvent):Void {
		var _loc2_:Dynamic = null;
		DiagLog.netStatus(param1.currentTarget, param1.status); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		if (param1.status > 400 && param1.status <= 510) {
			if (m_isHandled == false) {
				_loc2_ = {
					"errorType": CommandDefs.HTTP_ERR_HTTPSTATUS,
					"errorContent": param1.status
				};
				// PORT-NOTE: 复用保护同 handleComplete（issue #463）——本路径原版
				// 不走 clearAll 而是自己摘监听/停表，复用期间这些收尾同样会误伤
				// 新请求（摘掉新请求刚挂回去的计时监听、清掉新加载器），同闸跳过
				var loaderAtSettle:URLLoader = _urlLoader;
				dispatchEvent(new RequestEvent(RequestEvent.FAULT, _loc2_));
				if (_urlLoader != loaderAtSettle) {
					return;
				}
				m_isHandled = true;
			}
			if (_timer != null) {
				// PORT-NOTE: 偏差候选「请求超时改为逐请求有效」（issue #463）：原版
				// 先 _timer.stop() 再摘监听——共享静态计时器被单个请求的收尾停掉，
				// 之后所有在等回复的请求再无超时。改为只摘本请求的监听，没有人再
				// 等回复时才停表（先摘后判，次序与原版相反是判据成立的前提）
				_timer.removeEventListener(TimerEvent.TIMER, timerFn);
				if (_timer.hasEventListener(TimerEvent.TIMER) == false) {
					_timer.stop();
				}
			}
			if (_urlLoader != null) {
				_urlLoader.removeEventListener(Event.COMPLETE, handleComplete);
				_urlLoader.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, handleError);
				_urlLoader.removeEventListener(HTTPStatusEvent.HTTP_STATUS, httpStatusHandler);
			}
		}
	}

	// HttpOperationEx.as:176-179
	public var reload(get, set):Bool;

	private function get_reload():Bool {
		return m_reload;
	}

	// HttpOperationEx.as:181-189
	private function clearAll():Void {
		close();
		if (_timer != null) {
			// PORT-NOTE: 偏差候选「请求超时改为逐请求有效」（issue #463）：原版
			// 无条件 _timer.stop()——共享静态计时器被任何一个请求的收尾停掉，
			// 之后所有在等回复的请求再无超时。改为只摘本请求的监听，没有人再等
			// 回复时才停表（先摘后判，次序与原版相反是判据成立的前提）；
			// hasEventListener 经 openfl Listener.match 的 Reflect.compareMethods
			// 判同实例同方法（eval 实测成立），与 addEventListener 去重同通道
			_timer.removeEventListener(TimerEvent.TIMER, timerFn);
			if (_timer.hasEventListener(TimerEvent.TIMER) == false) {
				_timer.stop();
			}
		}
	}

	// HttpOperationEx.as:191-204
	private function ioerrorHandler(param1:IOErrorEvent):Void {
		var _loc2_:Dynamic = null;
		DiagLog.netEnd(param1.currentTarget, "ioError"); // PORT-NOTE: 诊断打点，不改行为（// issue #184）
		if (m_isHandled == false) {
			_loc2_ = {
				"errorType": CommandDefs.HTTP_ERR_IOERROR,
				"errorContent": param1.text
			};
			// PORT-NOTE: 复用保护同 handleComplete（issue #463）
			var loaderAtSettle:URLLoader = _urlLoader;
			dispatchEvent(new RequestEvent(RequestEvent.FAULT, _loc2_));
			if (_urlLoader != loaderAtSettle) {
				return;
			}
			m_isHandled = true;
		}
		clearAll();
	}

	// HttpOperationEx.as:206-217
	public override function close():Void {
		if (_urlLoader == null) {
			return;
		}
		_urlLoader.removeEventListener(Event.COMPLETE, handleComplete);
		_urlLoader.removeEventListener(SecurityErrorEvent.SECURITY_ERROR, handleError);
		_urlLoader.removeEventListener(IOErrorEvent.IO_ERROR, ioerrorHandler);
		_urlLoader.removeEventListener(HTTPStatusEvent.HTTP_STATUS, httpStatusHandler);
		_urlLoader = null;
	}

	// HttpOperationEx.as:219-222
	private function set_reload(param1:Bool):Bool {
		m_reload = param1;
		return param1;
	}
}
