package support;

import openfl.display.MovieClip;
import openfl.utils.AssetLibrary;

/**
 * 资产库假件（issue #470 write-tests，原版没有的测试基建，出处
 * // issue #470）：LocalSwfLoader 完成契约测试喂进 libraryLoader 注入缝
 * 的库替身。openfl.utils.AssetLibrary 本体 getMovieClip 恒 null
 *（AssetLibrary.hx:191-195），null 内容会让 Loader_onComplete 走
 * __dispatchError 支（Loader.hx:768-772）冒充不了「加载成功」——本类覆写
 * getMovieClip 返回现造的空 MovieClip（无素材时间轴的空壳，够断言 COMPLETE
 * 派发与 content 就位——ModuleWaterContainerTest「eval 空壳安全」同型前提）。
 */
class FakeSwfLibrary extends AssetLibrary {
	public function new() {
		super();
	}

	override public function getMovieClip(id:String):MovieClip {
		return new MovieClip();
	}
}
