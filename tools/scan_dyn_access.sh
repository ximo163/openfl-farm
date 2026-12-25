#!/usr/bin/env bash
# 类型感知机器门（issue #182；hxcpp 真机闪退族 #177/#178 的收口）：
# typed AST 扫 src 里「经 Dynamic / Reflect 访问 openfl 存取器属性」，
# 基线差集报红 + 注入自检。
#
# 为什么需要：#177（addValue.width = 100，接收者 Dynamic——hxcpp 上写不走
# setter 抛 Invalid field:width）与 #178（Reflect.field(this.content,
# "graphics")——hxcpp 上不调 getter 恒 null）同属一族。html5 因 openfljs 的
# defineProperties 存取器掩盖，eval/html5/web-smoke 全绿、唯真机现形，每轮
# 复现超 15 分钟。CLAUDE.md 的「禁止 Dynamic 接收者字段裸写」靠自觉照样漏
# （#9）；scan_dyn_writes.py 无类型信息（强类型接收者误报淹没真问题、只扫
# 写不扫读）；scan_cpp_typer.sh 只抓 typer 错误（Dynamic 访问类型层合法）。
# 本门在 cpp typer 全量 include 扫描（#61 同一 recipe）的同一次 typer 运行
# 挂 --macro，遍历 TypedExpr 判 FDynamic 写 / Reflect.field(常量串) 读写，
# 命中判据是机械导出的 openfl 存取器名集合（不走类型信息就退化成 grep）。
#
# 用法（仓库任意位置）：
#   bash tools/scan_dyn_access.sh              全量扫描 + 差集判定 + 注入自检
#   bash tools/scan_dyn_access.sh --self-check 只跑自检（fixture 小扫，快）
#   bash tools/scan_dyn_access.sh --register   全量扫描后把 src 命中再登记进基线
#   bash tools/scan_dyn_access.sh --ci-injection（#262 CI 接线步）一次全量扫描
#                                               同时出净树差集（内容门）与注入笔
#                                               恰红（牙齿证明——临时件步侧生
#                                               成/清理，勿入库），两腿判定
#
# 退出码（scan_cpp_typer.sh 同约定）：0 干净 / 1 基线外命中或自检红 / 2 环境错。
# 基线在 tools/dyn-access-baseline.json（键 file|fn|kind|prop、计数在值位——
# 行号漂移稳健）；基线外命中退 1 打 file:line，修掉存量只提示「可摘」不报红。
# 判据纯逻辑在 tools/tools/DynAccessVerdict.hx（契约 test/tools/DynAccessVerdictTest.hx），
# 宏扫描器 tools/tools/DynAccessMacro.hx，机读胶水 tools/tools/DynAccessScan.hx——
# 三层单源同 test-tree-gates 页的「判式单源」形。

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT" || exit 2

DEBUG_HXML="export/html5/haxe/debug.hxml"
BASELINE="tools/dyn-access-baseline.json"
MODE="judge"
case "${1:-}" in
    "") ;;
    --self-check) MODE="selfcheck" ;;
    --register) MODE="register" ;;
    --ci-injection) MODE="ciinjection" ;;
    *)
        echo "scan_dyn_access: 未知参数 $1（用法见脚本头注）" >&2
        exit 2
        ;;
esac

# 1) debug.hxml 不在先跑一次 html5 构建生成（scan_cpp_typer.sh 同一段——
#    行变换的起点是它，assets 未同步时构建只 warn 缺库文件、hxml 照样产出）
if [ ! -f "$DEBUG_HXML" ]; then
    echo "scan_dyn_access: $DEBUG_HXML 不在，先 haxelib run openfl build html5 生成" >&2
    # 构建互斥（issue #359，裁决登记在 tools/buildmutex.py 头注）：自拉构建与
    # 在跑的 microbuild 并发会把 obj/libraries/*.zip 交叉腐蚀（lime 内嵌转换器
    # 非原子覆写，lessons 2026-12-23 #322 条实证 133 件截断 zip）。锁只圈构建
    # 这一小段——下面的 typer 扫描只写本脚本 /tmp 工作目录、不入锁；无竞争时
    # 拿放毫秒级，输出逐字节不变。
    MUTEX_TOKEN=""
    if ! MUTEX_TOKEN="$(python3 tools/buildmutex.py acquire --pid $$ \
            --owner "scan_dyn_access 自拉构建" \
            --timeout "${SCAN_BUILD_LOCK_TIMEOUT:-30}")"; then
        echo "scan_dyn_access: 构建互斥锁拿不到（持锁方见上 buildmutex 行）——" >&2
        echo "  等持锁方收工再跑本扫描；microbuild 在跑的话它收工时产出" >&2
        echo "  debug.hxml 并修齐 obj/libraries，届时本扫描跳过构建直接扫" >&2
        echo "  （等待秒数 SCAN_BUILD_LOCK_TIMEOUT 可调，0=立即拒跑）" >&2
        exit 2
    fi
    # 中断/被杀放锁兜底（拿到锁才 arm；SIGKILL 则锁随进程死亡陈腐自愈）。
    # 注意本 trap 随后被 WORK 清理 trap 覆盖——覆盖前 release 已显式做过、
    # token 已清空，覆盖无损失。
    trap 'if [ -n "$MUTEX_TOKEN" ]; then python3 tools/buildmutex.py release "$MUTEX_TOKEN" 2>/dev/null; fi' EXIT
    BUILD_RC=0
    haxelib run openfl build Project.xml html5 >&2 || BUILD_RC=$?
    python3 tools/buildmutex.py release "$MUTEX_TOKEN" 2>/dev/null
    MUTEX_TOKEN=""
    if [ "$BUILD_RC" -ne 0 ]; then
        echo "scan_dyn_access: openfl build html5 失败，没有 debug.hxml 可扫" >&2
        exit 2
    fi
fi

# 2) 临时件（scan_cpp_typer.sh 同一形：单工作目录、trap 一次清干净）。
#    INJECT_PATH：#262 ci-injection 的临时注入件（src/ 下真临时件勿入库，
#    typer 跑完即删、trap 兜底中断/残件不留在 src——路径由胶水单源打印）
WORK="$(mktemp -d /tmp/dynscan.XXXXXX)" || exit 2
SCAN_HXML="$WORK/scan.hxml"
OUT_TXT="$WORK/out.txt"
CPP_OUT="$WORK/cpp"
INJECT_PATH=""
mkdir -p "$CPP_OUT" || exit 2
trap 'rm -rf "$WORK"; if [ -n "$INJECT_PATH" ]; then rm -f "$REPO_ROOT/$INJECT_PATH"; fi' EXIT

# 3) 扫描 hxml 装配（CppTyperPlan 行变换 + 本门 include/install 挂载）
PLAN_EXTRA=""
if [ "$MODE" = "selfcheck" ]; then
    PLAN_EXTRA="--self-check-only"
fi
if ! haxe -cp tools --run tools.DynAccessScan plan "$DEBUG_HXML" "$CPP_OUT" "$SCAN_HXML" $PLAN_EXTRA >&2; then
    echo "scan_dyn_access: 扫描 hxml 生成失败" >&2
    exit 2
fi

# 4) cpp typer 全量 include 扫描（2>&1 合并捕获；退出码不判——hxcpp 未装时
#    判据绿 haxe 也退 1，文本判据归判式）。ciinjection 模式：临时注入件
#    先落 src/ 再扫（同一棵树一次 typer 同时喂净树差集与注入差集两面——
#    注入件是独立新模块，不扰动其他文件的发射），扫完立刻删
if [ "$MODE" = "ciinjection" ]; then
    if ! INJECT_PATH="$(haxe -cp tools --run tools.DynAccessScan inject)"; then
        echo "scan_dyn_access: 临时注入件生成失败" >&2
        exit 2
    fi
fi
haxe "$SCAN_HXML" >"$OUT_TXT" 2>&1
if [ -n "$INJECT_PATH" ]; then
    rm -f "$REPO_ROOT/$INJECT_PATH"
fi

# 5) 收尾分派
case "$MODE" in
    judge)
        haxe -cp tools --run tools.DynAccessScan judge "$OUT_TXT" "$BASELINE"
        exit $?
        ;;
    selfcheck)
        haxe -cp tools --run tools.DynAccessScan selfcheck "$OUT_TXT"
        exit $?
        ;;
    register)
        # 再登记：写基线前留一眼 diff——登记账被整盘覆盖不是小事（错扫/
        # 残树登记会把门变哑）。尾巴校验在胶水侧已做（残树直接退 2 不落盘）
        NEW_JSON="$(haxe -cp tools --run tools.DynAccessScan register "$OUT_TXT")" || exit 2
        if [ -f "$BASELINE" ]; then
            echo "scan_dyn_access: 基线 diff（旧 → 新）："
            diff <(cat "$BASELINE") <(printf '%s\n' "$NEW_JSON") | head -40 || true
        fi
        printf '%s\n' "$NEW_JSON" > "$BASELINE"
        echo "scan_dyn_access: 已登记 $BASELINE（$(printf '%s' "$NEW_JSON" | python3 -c 'import json,sys; print(len(json.load(sys.stdin).get("entries",{})))' 2>/dev/null || echo '?') 键）"
        exit 0
        ;;
    ciinjection)
        # #262 ci-gates.sh 接线步的收尾：净树差集（内容门）+ 注入笔恰红
        # （牙齿证明）两腿判定，fixture 自检同跑；临时件已在上面删过
        # （trap 兜底），判式只收命中清单
        haxe -cp tools --run tools.DynAccessScan ciinjection "$OUT_TXT" "$BASELINE"
        exit $?
        ;;
esac
