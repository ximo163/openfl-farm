#!/usr/bin/env bash
# 安装包版本带上 commit（issue #453）：报问题时能从手机的应用信息或文件名对上是哪一版。
# 只改 CI 的临时检出，仓库里的 Project.xml 保持 0.1.0。
#   stamp-version.sh stamp        把 Project.xml 的版本改成 <版本>-<commit 前 8 位>，输出该 commit
#   stamp-version.sh check <apk>  从安装包读出版本核对，不一致即失败
set -euo pipefail
cd "$(dirname "$0")/.."
sha=$(git rev-parse HEAD | cut -c1-8)
case "${1:-}" in
  stamp)
    sed -i -E "/<meta /s/version=\"([0-9.]+)\"/version=\"\\1-$sha\"/" Project.xml
    grep -qE "<meta .*version=\"[0-9.]+-$sha\"" Project.xml || { echo "::error::Project.xml 的版本没改上（<meta> 的写法变了？）" >&2; exit 1; }
    echo "$sha" ;;
  check)
    aapt2=$(ls "${ANDROID_HOME:?}"/build-tools/*/aapt2 | sort -V | tail -1)
    name=$("$aapt2" dump badging "$2" | sed -nE "s/^package:.* versionName='([^']*)'.*/\\1/p")
    echo "安装包版本：$name"
    case "$name" in *-"$sha") ;; *) echo "::error::安装包版本 '$name' 不带本次 commit $sha" >&2; exit 1 ;; esac ;;
  *) echo "用法：stamp-version.sh stamp | check <apk>" >&2; exit 2 ;;
esac
