#!/usr/bin/env bash
# 安装包版本带上 commit 和构建类型（issue #453）：报问题时能从手机的应用信息或文件名对上是哪一版。
# 只改 CI 的临时检出，仓库里的 Project.xml 保持 0.1.0。
#   stamp-version.sh stamp debug|release   Project.xml 的版本改成 <版本>-<commit 前 8 位>，调试版再加 -debug
#   stamp-version.sh check <apk>           从安装包读出版本和是否调试版核对，不一致即失败；最后一行输出 <commit>[-debug]
set -euo pipefail
cd "$(dirname "$0")/.."
sha=$(git rev-parse HEAD | cut -c1-8)
case "${1:-} ${2:-}" in
  "stamp debug"|"stamp release")
    tag=$sha; [ "$2" = debug ] && tag=$sha-debug
    sed -i -E "/<meta /s/version=\"([0-9.]+)\"/version=\"\\1-$tag\"/" Project.xml
    grep -qE "<meta .*version=\"[0-9.]+-$tag\"" Project.xml || { echo "::error::Project.xml 的版本没改上（<meta> 的写法变了？）" >&2; exit 1; } ;;
  "check "?*)
    aapt2=$(ls "${ANDROID_HOME:?}"/build-tools/*/aapt2 | sort -V | tail -1)
    info=$("$aapt2" dump badging "$2")
    name=$(sed -nE "s/^package:.* versionName='([^']*)'.*/\\1/p" <<< "$info")
    tag=$sha; grep -q '^application-debuggable' <<< "$info" && tag=$sha-debug
    echo "安装包版本：$name"
    case "$name" in *[0-9]-"$tag") ;; *) echo "::error::安装包版本 '$name' 与实际不符，应以 -$tag 结尾" >&2; exit 1 ;; esac
    echo "$tag" ;;
  *) echo "用法：stamp-version.sh stamp debug|release | check <apk>" >&2; exit 2 ;;
esac
