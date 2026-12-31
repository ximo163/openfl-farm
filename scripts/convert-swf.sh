#!/usr/bin/env bash
# 构建前先把全部 swf 图库并行转好，放到 openfl 会直接取用的位置；openfl 自带的转换是单进程逐个转，
# 图库几千个，要占掉构建的大半时间。
# 用法（haxelib 装好、sync-legacy-assets.sh 跑过之后，openfl build 之前）：
#   bash scripts/convert-swf.sh export/html5    # 或 export/android
# 转换结果留在 ~/swf-zips，由 CI 的 actions/cache 在各次构建之间共用（web.yml、android.yml、
# agent-testers.yml 用同一个键）。swf 内容变了的会重转，判断在 tools/microbuild.py（按 sha1）。
# 超时 1200 秒：diy/59.swf 单独转就要 388 秒（#459 实测），并行时更久。
set -euo pipefail
target=$1; cache=$HOME/swf-zips
mkdir -p "$cache/libraries" "$target/obj"
python3 tools/microbuild.py --convert-only -j "${SWF_JOBS:-$(nproc)}" --timeout 1200 --obj-dir "$cache/libraries"
cp -a "$cache/libraries" "$target/obj/"
echo "swf 图库：$(ls "$target/obj/libraries" | wc -l) 个，$(du -sm "$cache" | cut -f1) MB"
