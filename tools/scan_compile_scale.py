# -*- coding: utf-8 -*-
"""编译尺度机器门（issue #269）：src/ 单函数体行数 / 数组字面量项数超阈值报红。

为什么需要：hxcpp 把 Haxe 函数 1:1 编成 C++ 函数——单个巨型函数体（尤其
返回巨型数组字面量的机械生成登记表）在 android armv7 debug（-fwrapv -g）
下让 clang-17 编译器**资源崩**（signal 11 → obj 缺失 → 链接红），类型
全对也没用。两次实证同签名：#249 的 PastureFrameScriptRegistry 单函数
8164 行 / 1622 项匿名结构数组字面量（android run 50293582526 与
2026-12-19 run 136344259726）；#215 的 3918 条类引用单数组并进
SymbolClass.cpp（run 48199072919，≤1138 条时代 green）。现有门全瞎：
scan_cpp_typer 抓类型错（本类病类型全对）、eval/html5/web 不走 cpp、
android CI 只在 main 合并后跑——合并前无任何闸。本门在合并前的
web-build（ci-gates.sh [4/5] 步）把尺度超阈值拦住。

尺度锚点（阈值区间的实证边界）：
  绿侧  函数 1262 行（#265 分块 chunkN，android 绿）；
        数组 1135 项类引用（SymbolClass.dceAnchor，常年绿）/
        801 项×3 块（DceAnchorCropStage1-3，绿）
  红侧  函数 8164 行（#249 单体 rows()，确定性炸）；
        数组 1622 项匿名结构（同上）/3918 项类引用（#215）
阈值取值在脚本头常量，两门都满足「锚死条款」：落在绿锚与红锚之间、
main 全树在门下绿。数组维宽容已知局限（同项数下匿名结构比类引用重），
由函数行数维兜底：百级项数的结构表行数必然先触行数门。

扫描是启发式（源码级、无类型信息，scan_dyn_writes.py 同款定位）：
词法层剥注释/串（串跨行合法——js.Syntax.code 族；~/ 正则字面量按
字符类感知识别）后对 {} [] () 配对计数。误报面宽（阈值距绿锚余量
数倍）；解析不了（配对错乱）的文件**响亮报错退 2**，不静默跳过——
配对都配不上的文件本来也编不过，何况跳过等于门开洞。

用法（仓库任意位置）：
  python3 tools/scan_compile_scale.py                全量扫描 + 阈值判定
  python3 tools/scan_compile_scale.py --self-check   注入样例 + 配对样例
                                                     （#360 无花括号 lambda
                                                     边界）双自检（快，不移
                                                     动 src——内嵌样例直喂解析）
  python3 tools/scan_compile_scale.py --ci-injection 净树判定 + 注入/配对自检
                                                     一次跑完（ci-gates.sh 接线
                                                     步用：临时件落 src/ 扫完
                                                     即删，finally 兜底勿入库）

退出码（scan_cpp_typer.sh 同约定）：0 干净 / 1 超阈值命中或注入自检失败 /
2 用法错、环境错或文件解析失败（CI 里同红——宁响不哑）。
未知参数（含 --help）一律响亮报错退 2 并打用法：CI 里参数笔误必须红，
不能静默放行（issue #269 完成标准 3）。
"""
import os
import sys

sys.stdout.reconfigure(encoding="utf-8")

# ---- 阈值（调整只改这里；取值论证见头注「尺度锚点」节，改动须同步更新该节）----
# 单函数体行数（开 { 到配对的闭 } 含两端，物理行）：绿锚 1262（#265 分块），
# 红锚 8164（#249 单体）——2000 给绿侧 1.6 倍余量、距红侧 4 倍，手写最大
# 函数 395 行（SymbolClass.bindAny）远在下方。
MAX_FUNCTION_LINES = 2000
# 单数组字面量项数（本帧顶层逗号计数）：绿锚 1135（SymbolClass.dceAnchor
# 类引用常年绿），红锚 1622（#249 结构字面量炸）/3918（#215 类引用炸）——
# 1300 给绿侧 165 项余量、距红锚 322 项。issue 建议 500 与本仓既有绿件
# （801 项×3 块 + 1135 项）冲突，门落地 main 必须全绿是锚死条款，取 1300。
MAX_ARRAY_ITEMS = 1300

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(REPO_ROOT, "src")
INJECT_REL = "CompileScaleInjectionTmp.hx"

KEYWORDS = {
    "abstract", "break", "case", "cast", "catch", "class", "continue", "default",
    "do", "dynamic", "else", "enum", "extends", "extern", "false", "final",
    "for", "function", "if", "implements", "import", "in", "inline", "interface",
    "macro", "new", "null", "operator", "overload", "override", "package",
    "private", "public", "return", "static", "super", "switch", "this", "throw",
    "trace", "true", "try", "typedef", "untyped", "using", "var", "while",
}
# 值关键字（其后 [ 按索引）：this/true/false/null/super 之外的关键字后面
# 出现的 [ 是字面量（return [、case x: [、in [ 等）。
NON_VALUE_KEYWORDS = KEYWORDS - {"this", "true", "false", "null", "super"}


class ParseFailure(Exception):
    """配对错乱/未终止串——响亮报错（退 2），不许静默跳过该文件。"""


def lex(text):
    """(kind, text, line) 序列；kind ∈ ident/num/str/punct。注释与白空吃掉。"""
    toks = []
    i, n, line = 0, len(text), 1
    while i < n:
        c = text[i]
        if c == "\n":
            line += 1
            i += 1
            continue
        if c in " \t\r":
            i += 1
            continue
        if text.startswith("//", i):
            j = text.find("\n", i)
            if j < 0:
                break
            i = j
            continue
        if text.startswith("/*", i):
            j = text.find("*/", i + 2)
            if j < 0:
                raise ParseFailure(f"line {line}: 未终止的块注释")
            line += text.count("\n", i, j)
            i = j + 2
            continue
        if c in "\"'":
            q = c
            start_line = line
            j = i + 1
            while j < n and text[j] != q:
                if text[j] == "\\":
                    j += 1
                elif text[j] == "\n":
                    line += 1  # Haxe 串可跨行（js.Syntax.code 族）
                j += 1
            if j >= n:
                raise ParseFailure(f"line {start_line}: 未终止的字符串")
            toks.append(("str", text[i:j + 1], start_line))
            i = j + 1
            continue
        if text.startswith("~/", i):
            # EReg 字面量 ~/.../flags：字符类 [...] 内的 / 不终止
            start_line = line
            j = i + 2
            inclass = False
            while j < n:
                ch = text[j]
                if ch == "\\":
                    j += 1
                elif ch == "[":
                    inclass = True
                elif ch == "]":
                    inclass = False
                elif ch == "/" and not inclass:
                    break
                elif ch == "\n":
                    break
                j += 1
            k = j + 1
            while k < n and text[k].isalpha():
                k += 1
            toks.append(("str", text[i:k], start_line))
            i = k
            continue
        if c.isdigit():
            j = i + 1
            while j < n and (text[j].isalnum() or text[j] in "._"):
                j += 1
            toks.append(("num", text[i:j], line))
            i = j
            continue
        if c.isalpha() or c == "_":
            j = i + 1
            while j < n and (text[j].isalnum() or text[j] == "_"):
                j += 1
            toks.append(("ident", text[i:j], line))
            i = j
            continue
        toks.append(("punct", c, line))
        i += 1
    return toks


def measure_text(text):
    """返回 (funcs, arrays)：funcs = (行数, 函数名, 开括号行, 闭括号行)，
    arrays = (项数, 开括号行)。解析失败抛 ParseFailure。"""
    toks = lex(text)
    funcs = []
    arrays = []
    stack = []
    pending_fn = None
    i = 0
    prev_kind, prev_text = None, None

    def close_frame(idx):
        fr = stack.pop()
        if fr["kind"] == "[" and fr.get("lit", True) and fr["content"]:
            items = fr["commas"] + 1
            if fr.get("trailing_comma"):
                items -= 1  # [1,2,] 尾逗号不多算
            arrays.append((items, fr["line"]))
        if stack:
            stack[-1]["content"] = True
        if fr.get("fninfo"):
            span = toks[idx][2] - fr["line"] + 1
            funcs.append((span, fr["fninfo"]["name"], fr["line"], toks[idx][2]))

    while i < len(toks):
        kind, t, ln = toks[i]
        is_close = kind == "punct" and t in ")]}"
        if stack and not is_close:
            # 内容标记：开帧令牌算父帧的内容、闭帧令牌不算（[] 恒空数组）
            stack[-1]["content"] = True
            stack[-1]["trailing_comma"] = False
        if kind == "ident" and t == "function":
            # 形参表之后的第一个 { 才是体（中间可能夹返回类型/宏类型参数）；
            # 先遇 ; 的是抽象声明（extern 接口族），无体不计
            j = i + 1
            name = "<匿名>"
            if j < len(toks) and toks[j][0] == "ident":
                name = toks[j][1]
                j += 1
            while j < len(toks) and toks[j][1] != "(":
                j += 1
            if j >= len(toks):
                raise ParseFailure(f"line {ln}: function 后找不到形参表")
            depth = 0
            while j < len(toks):
                if toks[j][1] == "(":
                    depth += 1
                elif toks[j][1] == ")":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            if j >= len(toks):
                raise ParseFailure(f"line {ln}: 形参表未闭合")
            j += 1
            if j < len(toks) and toks[j][1] not in (":", "{"):
                # 无花括号 lambda（#360 修正）：形参表后既非返回类型 : 也非
                # 体 {，体是表达式——不做任何跳扫，直接从首个体令牌恢复主
                # 循环。表达式边界由主循环自身的配对账目自然收口：深度 0 的
                # ,/)/]/;/} 属于外层上下文（实参分隔/调用闭合/语句终止），
                # 照常处理就是正确的体终止。原实现在这里做找 { 的跳扫，把体
                # 连同后续实参一路吞到语句级 ;——外层调用的闭 ) 被跳掉，
                # 配对栈残留 ( 与后续 } 不配对必红（#328 attempt-1 CI 实证）。
                # 体不跳过的附带收益：体内数组字面量/嵌套带体函数照常入账。
                i = j
                prev_kind, prev_text = kind, t
                continue
            # 返回类型跳过：形参表后以 : 起头的返回类型到体的 { 为止（类型
            # 参数 <...> 里的结构类型（Null<{ascentEm:Float}> 族——
            # src/shim/DeviceFontMetrics.hx:55 实证）与直接结构类型
            # （):{x:Int}）的 { 都不是体；先遇 ; 的是抽象声明（extern 接口
            # 族），无体不计）。brace/angle 深度跟踪；箭头类型 A->B 的 >
            # 不吃进 angle（prev 是 - 时跳过）
            angle = 0
            brace = 0
            pj = j - 1
            while j < len(toks):
                tt = toks[j][1]
                if tt == "{" and brace == 0 and angle == 0 and toks[pj][1] not in (":", ",", "<"):
                    break  # 体的 {
                if tt == "{":
                    brace += 1
                elif tt == "}":
                    brace -= 1
                elif tt == "<":
                    angle += 1
                elif tt == ">" and toks[pj][1] != "-":
                    angle = max(0, angle - 1)
                elif tt == ";" and brace == 0 and angle == 0:
                    break
                pj = j
                j += 1
            if j < len(toks) and toks[j][1] == "{":
                pending_fn = {"name": name}
                i = j  # 落在 { 上由统一开帧路径处理
                continue
            i = j
            prev_kind, prev_text = kind, t
            continue
        if kind == "punct":
            if t in "([{":
                is_lit = True
                if t == "[":
                    if prev_kind in ("str", "num"):
                        is_lit = False
                    elif prev_kind == "punct" and prev_text in (")", "]"):
                        is_lit = False  # arr[i]、foo()[0] 按索引
                    elif prev_kind == "ident" and prev_text not in NON_VALUE_KEYWORDS:
                        is_lit = False  # arr[、this[
                fr = {"kind": t, "line": ln, "commas": 0, "content": False,
                      "fninfo": None, "lit": is_lit, "trailing_comma": False}
                if t == "{" and pending_fn is not None:
                    fr["fninfo"] = pending_fn
                    pending_fn = None
                stack.append(fr)
            elif is_close:
                open_kind = {")": "(", "]": "[", "}": "{"}[t]
                if not stack:
                    raise ParseFailure(f"line {ln}: 没有开帧的 {t}")
                if stack[-1]["kind"] != open_kind:
                    raise ParseFailure(
                        f"line {ln}: {t} 与 line {stack[-1]['line']} 的 "
                        f"{stack[-1]['kind']} 不配对")
                close_frame(i)
            elif t == ",":
                if stack and stack[-1]["kind"] == "[" and stack[-1].get("lit"):
                    stack[-1]["commas"] += 1
                    stack[-1]["trailing_comma"] = True
            elif t == ";":
                pending_fn = None
        i += 1
        prev_kind, prev_text = kind, t
    if stack:
        raise ParseFailure(
            f"line {stack[-1]['line']} 的 {stack[-1]['kind']} 到文件尾未闭合")
    return funcs, arrays


def scan_tree(srcdir):
    """返回 (hits, errors, nfiles)。hits = (file, line, dim, value, detail)。"""
    hits = []
    errors = []
    nfiles = 0
    for root, _dirs, files in os.walk(srcdir):
        for name in sorted(files):
            if not name.endswith(".hx"):
                continue
            nfiles += 1
            path = os.path.join(root, name)
            rel = os.path.relpath(path, REPO_ROOT)
            try:
                with open(path, "r", encoding="utf-8") as f:
                    funcs, arrays = measure_text(f.read())
            except ParseFailure as e:
                errors.append((rel, str(e)))
                continue
            for span, fname, l1, _l2 in funcs:
                if span > MAX_FUNCTION_LINES:
                    hits.append((rel, l1, "函数行数", span,
                                 f"函数 {fname} 体 {span} 行 > {MAX_FUNCTION_LINES}"))
            for items, ln in arrays:
                if items > MAX_ARRAY_ITEMS:
                    hits.append((rel, ln, "数组项数", items,
                                 f"数组字面量 {items} 项 > {MAX_ARRAY_ITEMS}"))
    return hits, errors, nfiles


def print_hits(hits, label):
    print(f"scan_compile_scale: {label}超阈值命中 {len(hits)} 处：")
    for rel, ln, dim, value, detail in hits:
        print(f"  {rel}:{ln}  [{dim}] {detail}")


def inject_source():
    """注入样例：一个 >MAX_FUNCTION_LINES 行的函数 + 一个 >MAX_ARRAY_ITEMS
    项的数组字面量，两维各打一针。行内容是什么不重要（扫描是尺度不是语义），
    但保持语法合法——万一残件没清掉，openfl 构建不该被它带红。"""
    fn_lines = MAX_FUNCTION_LINES + 100
    arr_items = MAX_ARRAY_ITEMS + 100
    parts = [
        "// scan_compile_scale --ci-injection 的临时注入件——勿入库：扫描器",
        "// 自检流程生成/删除（finally 兜底）。它存在的唯一意义是被门抓住。",
        "class CompileScaleInjectionTmp {",
        "\tpublic static function giantFunction():Int {",
    ]
    for k in range(fn_lines):
        parts.append(f"\t\tvar v{k}:Int = {k};")
    parts += [
        "\t\treturn 0;",
        "\t}",
        "\tpublic static var giantArray:Array<Int> = [",
    ]
    parts.append(",".join(str(k) for k in range(arr_items)))
    parts += [
        "];",
        "}",
    ]
    return "\n".join(parts) + "\n"


def pairing_suite():
    """配对样例自检（#360）：无花括号 lambda 的体按表达式边界收口——原实现
    找 { 的跳扫把体连同后续实参一路吞到语句级 ;，外层调用的闭 ) 被跳掉，
    配对栈残留 ( 与后续 } 不配对，退 2 必红（#328 implement attempt-1 的
    CI 红形；当时 lessons 记的 workaround 是 src/ 内 lambda 一律写花括号
    体，扫描器修正后该约束解除）。样例三层：原红形转绿（实参位/语句位/
    嵌套/数组字面量位/末参各形态）、计量面锁定（体内数组字面量、嵌套带体
    函数必须照常入账——修配对不许顺手改测量面）、既有绿形不回归（花括号
    workaround 形、返回类型带结构类型、extern 抽象声明）。
    返回 (失败列表, 样例总数)。期望值逐条按扫描语义手推：funcs=(体行数,
    函数名, 开行, 闭行)，arrays=(项数, 开行)；嵌套函数先闭先记（funcs 按
    闭帧序 append）。样例形态全部先过 haxe --interp 编译探针再定稿——
    守门的样例本身得是真实 Haxe（首批草稿里 `function(_) [1,2,3]` 的
    「体为数组字面量」被探针证伪：Haxe 把 `[` 解析成空体后续，不是体）。"""
    samples = [
        ("issue 原红形：实参位无花括号 lambda，体后还有后续实参",
         "class T {\n"
         "    function outer() {\n"
         "        foo(function(_) bar(), x);\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], []),
        ("语句位：多形参、体到 ; 终止，同函数后续语句照常解析",
         "class T {\n"
         "    function outer() {\n"
         "        var cb = function(a:Int, b:Int) a + b;\n"
         "        cb(1, 2);\n"
         "    }\n"
         "}\n",
         [(4, "outer", 2, 5)], []),
        ("嵌套：无花括号体里再套无花括号 lambda，各自边界正确",
         "class T {\n"
         "    function outer() {\n"
         "        foo(function(_) bar(function(_) baz(), 1), x);\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], []),
        ("数组字面量位：第一个体到 , 终止、第二个到 ] 终止，项数照常计",
         "class T {\n"
         "    function outer() {\n"
         "        var a = [function(_) one(), function(_) two()];\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], [(2, 3)]),
        ("嵌套带体函数照常入账：无花括号体里的 function() { … } 仍计行",
         "class T {\n"
         "    function outer() {\n"
         "        foo(function(_) bar(function() { return 1; }), x);\n"
         "    }\n"
         "}\n",
         [(1, "<匿名>", 3, 3), (3, "outer", 2, 4)], []),
        ("体内调用实参里的数组字面量照常计项（修配对不许把测量面跳掉）",
         "class T {\n"
         "    function outer() {\n"
         "        foo(function(_) bar([1, 2, 3]), x);\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], [(3, 3)]),
        ("末参位：体到外层调用的闭 ) 终止",
         "class T {\n"
         "    function outer() {\n"
         "        arr.map(function(i) makeObj(i));\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], []),
        ("既有绿形不回归：花括号体 workaround 形仍计行",
         "class T {\n"
         "    function outer() {\n"
         "        foo(function(_) { bar(); }, x);\n"
         "    }\n"
         "}\n",
         [(1, "<匿名>", 3, 3), (3, "outer", 2, 4)], []),
        ("既有绿形不回归：返回类型的结构类型 {…} 不误认成体",
         "class T {\n"
         "    function outer():{v:Int} {\n"
         "        return {v:1};\n"
         "    }\n"
         "}\n",
         [(3, "outer", 2, 4)], []),
        ("既有绿形不回归：extern 接口抽象声明到 ; 不误计函数",
         "interface I {\n"
         "    function m(a:Int):Void;\n"
         "}\n",
         [], []),
    ]
    fails = []
    for label, src, want_funcs, want_arrays in samples:
        try:
            funcs, arrays = measure_text(src)
        except ParseFailure as e:
            fails.append(f"{label}：解析失败退 2——{e}")
            continue
        if funcs != want_funcs:
            fails.append(f"{label}：funcs 实测 {funcs} ≠ 期望 {want_funcs}")
        if arrays != want_arrays:
            fails.append(f"{label}：arrays 实测 {arrays} ≠ 期望 {want_arrays}")
    return fails, len(samples)


def judge_clean_tree():
    hits, errors, nfiles = scan_tree(SRC)
    if errors:
        print(f"scan_compile_scale: {len(errors)} 个文件解析失败（配对错乱/未终止串——"
              "响亮报错不静默跳过，门宁响不哑）：", file=sys.stderr)
        for rel, msg in errors:
            print(f"  {rel}: {msg}", file=sys.stderr)
        return 2
    if hits:
        print_hits(hits, "净树")
        print(f"scan_compile_scale: 命中即超阈值（函数 >{MAX_FUNCTION_LINES} 行 / "
              f"数组字面量 >{MAX_ARRAY_ITEMS} 项）——巨型单函数/字面量在 hxcpp "
              "静态目标炸编译器（clang armv7 signal 11，#215/#249 两族实证），"
              "分块/拆分后才准合并。阈值论证与尺度锚点见脚本头注。")
        return 1
    print(f"scan_compile_scale: 净树绿（{nfiles} 个 .hx，函数 ≤{MAX_FUNCTION_LINES} 行、"
          f"数组字面量 ≤{MAX_ARRAY_ITEMS} 项零命中）")
    return 0


def self_check():
    """不移动 src 的快速牙齿检查：内嵌样例直喂解析——注入样例两维必须被抓，
    配对样例（#360）必须全绿。"""
    fails = []
    funcs, arrays = measure_text(inject_source())
    fn_hit = any(span > MAX_FUNCTION_LINES for span, _n, _l1, _l2 in funcs)
    ar_hit = any(items > MAX_ARRAY_ITEMS for items, _ln in arrays)
    if not (fn_hit and ar_hit):
        fails.append(f"注入样例未被抓全（函数维命中={fn_hit}，"
                     f"数组维命中={ar_hit}）：门禁失牙")
    pair_fails, pair_total = pairing_suite()
    fails += pair_fails
    if fails:
        print("scan_compile_scale: 自检红——", file=sys.stderr)
        for f in fails:
            print(f"  {f}", file=sys.stderr)
        return 1
    fn_span = max(s for s, _n, _l1, _l2 in funcs)
    ar_items = max(it for it, _l in arrays)
    print(f"scan_compile_scale: 自检绿——注入样例被抓（函数 {fn_span} 行 / "
          f"数组 {ar_items} 项，两维命中）＋ 配对样例 {pair_total} 组全过"
          f"（#360 无花括号 lambda 表达式边界）")
    return 0


def ci_injection():
    """净树判定 + 注入/配对自检一次跑完（ci-gates.sh [4/5] 步）：临时件落
    src/，全树一次扫描同时证两面——命中恰为注入件两笔（门有牙齿且净树
    绿）；配对样例（#360）同进程直喂解析，扫描器解析面回退当场红。
    临时件 finally 兜底必删，残件在后续每次扫描里都是响亮红，藏不住。"""
    inject_path = os.path.join(SRC, INJECT_REL)
    # 旧残件（被 SIGKILL 的上轮）先清——它还在的话注入判定会数出双倍命中
    if os.path.exists(inject_path):
        print(f"scan_compile_scale: 发现上轮注入残件 src/{INJECT_REL}，先删除"
              "（上轮被硬杀的残留——本件不该入库）", file=sys.stderr)
        os.unlink(inject_path)
    rc = 0
    try:
        with open(inject_path, "w", encoding="utf-8") as f:
            f.write(inject_source())
        hits, errors, nfiles = scan_tree(SRC)
    finally:
        try:
            os.unlink(inject_path)
        except OSError:
            pass
    if errors:
        print(f"scan_compile_scale: {len(errors)} 个文件解析失败（退 2，同净树判定）：",
              file=sys.stderr)
        for rel, msg in errors:
            print(f"  {rel}: {msg}", file=sys.stderr)
        return 2
    inj_hits = [h for h in hits if h[0].endswith(INJECT_REL)]
    other_hits = [h for h in hits if not h[0].endswith(INJECT_REL)]
    dims = {h[2] for h in inj_hits}
    if other_hits:
        print_hits(other_hits, "净树")
        print("scan_compile_scale: 净树自身超阈值——与注入无关，先修净树"
              "（分块/拆分，见脚本头注）", file=sys.stderr)
        rc = 1
    if len(inj_hits) != 2 or dims != {"函数行数", "数组项数"}:
        print(f"scan_compile_scale: 注入自检红——临时件 src/{INJECT_REL} 应恰出"
              f"两笔命中（函数行数 + 数组项数），实出 {len(inj_hits)} 笔 "
              f"{sorted(dims)}：门禁失牙或注入件形状漂移", file=sys.stderr)
        for h in inj_hits:
            print(f"  {h[0]}:{h[1]}  [{h[2]}] {h[4]}", file=sys.stderr)
        rc = 1
    pair_fails, pair_total = pairing_suite()
    if pair_fails:
        print("scan_compile_scale: 配对样例红（#360 无花括号 lambda 表达式边界）"
              "——扫描器解析面回退：", file=sys.stderr)
        for f in pair_fails:
            print(f"  {f}", file=sys.stderr)
        rc = 1
    if rc == 0:
        print(f"scan_compile_scale: 净树绿（{nfiles - 1} 个 .hx 零命中）＋ 注入笔恰红"
              f"（src/{INJECT_REL} 函数行数 + 数组项数两维各一笔，已删）"
              f"＋ 配对样例 {pair_total} 组全过（#360）")
    return rc


def usage():
    print(__doc__.strip())
    print(f"当前阈值：函数 >{MAX_FUNCTION_LINES} 行 / 数组字面量 >{MAX_ARRAY_ITEMS} 项")


def main():
    if len(sys.argv) > 2:
        print(f"scan_compile_scale: 参数过多（{len(sys.argv) - 1} 个）——误用响亮报错：\n",
              file=sys.stderr)
        usage()
        return 2
    arg = sys.argv[1] if len(sys.argv) == 2 else ""
    if arg == "":
        return judge_clean_tree()
    if arg == "--self-check":
        return self_check()
    if arg == "--ci-injection":
        return ci_injection()
    print(f"scan_compile_scale: 未知参数 {arg}——误用响亮报错：\n", file=sys.stderr)
    usage()
    return 2


if __name__ == "__main__":
    sys.exit(main())
