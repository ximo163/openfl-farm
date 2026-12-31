#!/usr/bin/env bash
# openfl-farm APK 构建（agent-testers workflow 的 BUILD_COMMAND；单仓形状：构建 job
# 的 cwd 已是 openfl-farm 检出根目录，脚本从仓根被调用）。配方照搬本仓
# .github/workflows/android.yml 的已验证步骤。
# 测试专用一处改动（只改本 runner 的临时检出，产品仓零改动）：
#   src/shim/AndroidBackend.hx 的 DEFAULT_BASE 从 http://10.1.1.22:8089（所有者局域网
#   真机后端）改成 http://10.0.2.2:8089 —— Android 模拟器的 host-loopback 别名，
#   后端是 agent job 里 bash ci/legacy-backend-up.sh 起的快照后端
#   （宿主 127.0.0.1:8089）。产物落 cwd 的 farm-debug.apk（build/android.sh 按它拷贝）。
set -euo pipefail

FARM_ROOT="${1:-.}"
cd "$FARM_ROOT"

echo "== [1/7] apt 重试配置 + haxe =="
echo 'Acquire::Retries "5";' | sudo tee /etc/apt/apt.conf.d/80-retries >/dev/null
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends haxe

echo "== [2/7] Android SDK/NDK（runner 预装 SDK，NDK 照产品 CI 钉版 26.3）=="
: "${ANDROID_HOME:=/usr/local/lib/android/sdk}"
export ANDROID_HOME
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_NDK_ROOT="$ANDROID_HOME/ndk/26.3.11579264"
sdkmgr=$(ls "$ANDROID_HOME"/cmdline-tools/*/bin/sdkmanager | sort -V | tail -1)
[ -n "$sdkmgr" ] || { echo "::error::找不到 sdkmanager"; exit 1; }
yes | "$sdkmgr" --licenses >/dev/null || true
"$sdkmgr" --install "platforms;android-34" "build-tools;34.0.0" "platform-tools" "ndk;26.3.11579264"

echo "== [3/7] haxelib 四库（lime 必须显式装：install 不带依赖；android C++ 用 libhxcpp）=="
haxelib setup "$HOME/haxelib"
haxelib install lime 8.3.2
haxelib install libhxcpp 6.0.0-rc.2
haxelib run libhxcpp setup
haxelib install openfl 9.5.2
haxelib install swf 3.4.0

echo "== [4/7] lime 的 Android 环境非交互写入 =="
haxelib run lime config ANDROID_SDK "$ANDROID_HOME"
haxelib run lime config ANDROID_NDK_ROOT "$ANDROID_NDK_ROOT"
haxelib run lime config JAVA_HOME "$JAVA_HOME"
haxelib run lime config ANDROID_SETUP true

echo "== [5/7] 测试基址一行改（10.1.1.22 → 10.0.2.2，仅本检出）=="
sed -i 's#http://10\.1\.1\.22:8089#http://10.0.2.2:8089#' src/shim/AndroidBackend.hx
grep -q 'DEFAULT_BASE:String = "http://10.0.2.2:8089"' src/shim/AndroidBackend.hx \
  || { echo "::error::测试基址 sed 没改上（AndroidBackend.DEFAULT_BASE 形态变了？）"; exit 1; }

echo "== [6/7] 同步资产副本（assets/legacy/ 不入库）+ 构建（-debug：闪退带 Called from 栈）=="
bash scripts/sync-legacy-assets.sh
# x86_64 only: native on the emulator, one compile instead of three. The -x86_64 flag alone is
# merged with lime's armv7+arm64 default, so those two are excluded in this checkout's Project.xml.
sed -i 's#</project>#<architecture exclude="armv7" /><architecture exclude="arm64" /></project>#' Project.xml
grep -q 'architecture exclude="arm64"' Project.xml || { echo "::error::could not limit the architectures in Project.xml"; exit 1; }
mkdir -p ~/.gradle && printf '\norg.gradle.jvmargs=-Xmx4g\n' >> ~/.gradle/gradle.properties   # packaging a debug library this large
bash scripts/stamp-version.sh stamp debug   # #453
bash scripts/convert-swf.sh export/android
haxelib run openfl build Project.xml android -debug -x86_64

echo "== [7/7] 归位产物 =="
apk=$(find export/android -name '*.apk' -type f | head -1)
[ -n "$apk" ] || { echo "::error::export/android 下没找到 APK"; exit 1; }
abis=$(unzip -l "$apk" | grep -oE 'lib/[^/]+/libApplicationMain' | cut -d/ -f2 | sort -u | tr '\n' ' ')
[ "$abis" = "x86_64 " ] || { echo "::error::expected an x86_64-only APK, got: $abis"; exit 1; }
bash scripts/stamp-version.sh check "$apk"
cp "$apk" farm-debug.apk
echo "farm APK ready: $(pwd)/farm-debug.apk"
