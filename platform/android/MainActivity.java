package ::APP_PACKAGE::;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.drawable.ColorDrawable;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.RelativeLayout;

import java.io.IOException;
import java.io.InputStream;

/**
 * lime 的 android/MainActivity.java 模板的替换版（Project.xml 的 template 声明）。
 * 引擎启动、画出第一帧之前，SDL 的画布是空白的；这里在它上面盖一张启动图，和游戏里
 * 进度画面的底图（assets/boot/bg.jpg）同一张、同样的铺法，换过去时看不出来。
 * 盖图不接收点击。
 * 另外：界面销毁时进程一起结束，见 onDestroy。
 * 还关掉了系统的焦点高亮，见 onCreate。
 */
public class MainActivity extends org.haxe.lime.GameActivity {

	// 平时由游戏通知撤掉（hideBootCover）。这是游戏一直没通知时的兜底：太短，手机慢时会露出白底
	private static final int COVER_MS = 15000;

	private static MainActivity current;
	private View cover;

	@Override protected void onCreate (Bundle state) {

		super.onCreate (state);
		current = this;
		// 收到实体键盘按键后，系统会给有焦点的画布画一圈高亮；画上以后底部一条（和导航栏同高）变黑，
		// 盖住工具栏，重开才好。游戏用不着这圈高亮，关掉（依据见 handbook/architecture/startup.md）
		if (mSurface != null && Build.VERSION.SDK_INT >= 26) mSurface.setDefaultFocusHighlightEnabled (false);
		if (!(mLayout instanceof RelativeLayout)) return;   // 本地库载入失败时 SDL 只弹提示，没有画布

		Bitmap image;
		try (InputStream in = getAssets ().open ("boot/bg.jpg")) {
			image = BitmapFactory.decodeStream (in);
		} catch (IOException e) {
			return;   // 没有图就照旧，不能因此进不了游戏
		}
		if (image == null) return;

		ImageView picture = new ImageView (this);
		picture.setImageBitmap (image);
		picture.setScaleType (ImageView.ScaleType.CENTER_CROP);
		mLayout.addView (picture, new ViewGroup.LayoutParams (ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
		cover = picture;
		new Handler (Looper.getMainLooper ()).postDelayed (new Runnable () {
			@Override public void run () { removeCover (); }
		}, COVER_MS);

	}

	// 界面销毁后，Android 会把进程留着备用；再点图标就在同一个进程里第二次运行游戏的 main，
	// 引擎不支持，画面一直黑着，只能强行停止（自动测试 run 52522446062：闪退后重开黑屏超过 60 秒）。
	// 进程跟着结束，下次就是全新启动。切到桌面不会销毁界面，不受影响。
	@Override protected void onDestroy () {

		super.onDestroy ();
		if (!isChangingConfigurations ()) android.os.Process.killProcess (android.os.Process.myPid ());

	}

	/** 游戏画出进度画面后经 JNI 调用（src/shim/BootProgress.hx）：任何线程都可以，调用多次无妨。 */
	public static void hideBootCover () {

		final MainActivity activity = current;
		if (activity == null) return;
		activity.runOnUiThread (new Runnable () {
			@Override public void run () { activity.removeCover (); }
		});

	}

	private void removeCover () {

		if (cover == null) return;
		ViewGroup parent = (ViewGroup)cover.getParent ();
		if (parent != null) parent.removeView (cover);
		cover = null;
		getWindow ().setBackgroundDrawable (new ColorDrawable (Color.BLACK));   // 键盘收起等时刻会露出窗口底色，恢复成原来的黑色

	}

}
