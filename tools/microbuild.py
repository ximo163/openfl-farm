# -*- coding: utf-8 -*-
"""微批 html5 资产构建工具（issue #304——lessons 2026-12-19 微批 recipe 机械化）。

背景（lessons/index.md 2026-12-19 环境条、#249/#263/#265/#273/#277/#287 全链实证）：
`haxelib run openfl build` 内嵌的 swf 转换器（haxelib swf 库 run.n process）
在单进程里全量转换 4656 库：内存按资产累积（实测 8.7GB RSS+swap，8GB 容器顶死）、
构建返回后可能僵成 D 态不死、FD 缓冲不落盘制造截断 zip（kill 即全重来——
obj 缓存不增量复用的不是缓存机制本身，而是坏件过不了 mtime 命中后的消费）。

本工具把「转换」从构建里拆出来，三性齐备：
  * 单批内存有界：每个 swf 一个独立短命 neko 进程（lessons recipe 原语
    「批间等进程退净」的极限形态——批大小为 1，进程退出即内存全回收），
    -j 并行池宽度即内存上限（单转换峰值实测 ~124MB/100KB swf，-j4 ≈ 1GB 内）；
  * kill 后只补差集：转换产物先落 `<id>.part-<pid>.zip` 临时件、过三关校验后
    才原子 rename 成 `<id>.zip`——正式路径上出现的 zip 必然完好，进程被杀
    只留下可安全重转的临时件。重跑只转缺失/损坏/过期的差集（#287「3185 好件
    保留 + 8 微批补齐」形状的固化）；跨进程/跨会话的校验记忆在
    `obj/.microbuild-state.json`（zip 的 size+mtime 未变即免重验，重验成本
    ~128MB/s 只在 zip 变了之后付一次）；
  * 可后台长跑：无内部全局墙钟（单转换超时默认 300s——并行争 CPU 时单件
    实测 11s→36s 漂移，RenderGate 的 120s 门禁口径在并行场景会假超时），
    配合 Bash run_in_background 分段跑/断点续跑都安全。

转换产物放进 `export/html5/obj/libraries/<id>.zip` 后，`haxelib run openfl
build Project.xml html5` 内嵌的 swf 转换器按 mtime 缓存命中**零转换**（lime
AssetHelper.processLibraries → swf Tools.hx:1023-1041：zip.mtime 比 swf 与
run.n 都新即命中）——容器内 mini 工程实证（2026-12-23）：预置 zip 后构建日志
零 "Processing library" 行。#249 旁注的「cache-miss 机理未查明」未复现。

三关校验（与 RenderGate.mjs zip 腐蚀防护同形，lessons 2026-12-17/:3913 明训
「EOCD/namelist 粗检验不出 CRC 层腐败」）：
  ① zipfile.testzip() 全条目 CRC + 解压长度核验；
  ② data.json 真实 JSON 解析且为非空对象；
  ③ library.json 同款。
腐蚀重转至多 4 轮（RenderGate 同值，#249 实证 166/166 一轮内收敛）；4 轮仍坏
响亮红（资产名、第几轮、最后一轮形态三要素齐全），绝不静默跳过。

用法（仓库根目录）：
  python3 tools/microbuild.py                 # 差集转换 → openfl 构建 → bin/lib 校验修复
  python3 tools/microbuild.py --scan          # 只打印差集/状态统计，不动手
  python3 tools/microbuild.py --convert-only  # 只转换，不构建
  python3 tools/microbuild.py --build-only    # 跳过转换，直接构建（obj 需已备好）
  python3 tools/microbuild.py -j 6            # 并行度（默认 4）
  python3 tools/microbuild.py --dry-run       # 打印将执行的转换清单后退出
  python3 tools/microbuild.py --lock-timeout 60   # 构建互斥锁等待上限（默认 1800s；
                                              # #359——与扫描门自拉构建互斥，详注在
                                              # tools/buildmutex.py 头注）

退出码：0 全绿；1 转换/校验/修复有未收敛件或构建失败；2 用法/环境错误。
"""
import argparse
import atexit
import hashlib
import json
import os
import resource
import subprocess
import sys
import threading
import time
import zipfile
import xml.etree.ElementTree as ET

import buildmutex

sys.stdout.reconfigure(encoding="utf-8")

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# 与 tools/ZipGate.mjs 的 ZIP_CONVERT_MAX_ROUNDS 同值同义（4 轮是给导出器
# 非确定性腐败的安全余量；#358 起机制本体与常量迁 ZipGate，RenderGate/TimelineGate
# 同源复用）。转换超时 300s：ZipGate 缺省（ZIP_CONVERT_TIMEOUT_MS，#358 由 120s
# 抬到 300s）同值同源——120s 是按重资产 7s 给 ~17 倍的门禁机单转口径，微批并行
# 转换互相争 CPU 时单件实测 11s→36s 漂移（2026-12-23 容器实证，同 swf 空载/4
# 并行对比），120s 余量被吃到 3 倍级，重资产并行场景会假超时。300s 仍远小于
# 「真挂死」的代价（超时进程按腐蚀轮重转，最多浪费 rounds×timeout）。
MAX_ROUNDS = 4
CONVERT_TIMEOUT_SEC = 300

STATE_VERSION = 1

_log_lock = threading.Lock()


def log(msg):
    with _log_lock:
        print(msg, flush=True)


# ---------- 工程解析 ----------

def parse_project(project_path):
    """解析 Project.xml：<app path> + <library> 声明，跟随一层 <include path>。

    lime 的 include 语义是被 include 文件合并进工程（本仓库 libraries.xml 一层，
    不递归——递归 include 本仓库没有，遇到了按一层合并已是超集）。只收 .swf
    的 <library>（swc/animate 本仓库没有；<assets> 不是库）。
    """
    def parse_xml(path):
        try:
            return ET.parse(path).getroot()
        except ET.ParseError as e:
            die(f"工程文件 XML 解析失败：{path}：{e}", code=2)

    base_dir = os.path.dirname(os.path.abspath(project_path))
    root = parse_xml(project_path)

    app_path = "export"
    app = root.find("app")
    if app is not None and app.get("path"):
        app_path = app.get("path")

    xml_files = [project_path]
    for inc in root.iter("include"):
        inc_path = inc.get("path")
        if inc_path:
            full = os.path.join(base_dir, inc_path)
            if os.path.exists(full):
                xml_files.append(full)

    libraries = []  # (id, swf 绝对路径)
    seen = set()
    for xf in xml_files:
        xroot = parse_xml(xf) if xf != project_path else root
        for lib in xroot.iter("library"):
            rel = lib.get("path")
            lid = lib.get("id")
            if not rel or not lid:
                continue
            if os.path.splitext(rel)[1].lower() != ".swf":
                continue
            # library path 相对其所在 xml 的目录（lime 对 include 文件
            # 同样按工程根解析——本仓库 libraries.xml 在根目录，两者一致；
            # 用工程根目录解析，与 lime 实际行为对齐）
            swf = os.path.normpath(os.path.join(base_dir, rel))
            if lid in seen:
                continue
            seen.add(lid)
            libraries.append((lid, swf))
    return app_path, libraries


def find_run_n(override):
    """定位 swf haxelib 的 run.n。haxelib path swf 输出首行是 src/ 目录，
    run.n 在其父目录（swf 3,4,0 布局实证）。"""
    if override:
        if os.path.exists(override):
            return os.path.abspath(override)
        die(f"--run-n 指向的文件不存在：{override}", code=2)
    try:
        out = subprocess.run(["haxelib", "path", "swf"], capture_output=True,
                             text=True, timeout=30).stdout
        for line in out.splitlines():
            line = line.strip()
            if line.startswith("-"):
                continue
            for cand in (os.path.join(line, "run.n"),
                         os.path.join(os.path.dirname(line.rstrip("/")), "run.n")):
                if os.path.exists(cand):
                    return os.path.abspath(cand)
    except (OSError, subprocess.TimeoutExpired):
        pass
    die("找不到 swf haxelib 的 run.n（haxelib path swf 无果）——"
        "用 --run-n 显式指定", code=2)


def die(msg, code=1):
    print(f"microbuild: 错误：{msg}", file=sys.stderr, flush=True)
    sys.exit(code)


# ---------- zip 三关校验 ----------

def validate_zip(path):
    """三关校验。返回 None 表示完好，否则返回失败形态描述串。

    ① testzip 全条目 CRC + 解压长度；②③ data.json/library.json 真 JSON 解析
    且为非空对象。与 RenderGate.mjs 同形（lessons：粗检验不出 CRC 层腐败）。
    """
    try:
        if os.path.getsize(path) == 0:
            return "零字节文件"
        with zipfile.ZipFile(path) as zf:
            bad = zf.testzip()
            if bad is not None:
                return f"CRC/解压失败（条目 {bad}）"
            names = set(zf.namelist())
            for required in ("data.json", "library.json"):
                if required not in names:
                    return f"缺条目 {required}"
                try:
                    obj = json.loads(zf.read(required).decode("utf-8"))
                except Exception as e:
                    return f"{required} JSON.parse 失败：{e}"
                if not isinstance(obj, dict) or not obj:
                    return f"{required} 不是非空对象"
    except zipfile.BadZipFile as e:
        return f"zip 容器坏：{e}"
    except Exception as e:
        return f"校验异常：{e}"
    return None


# ---------- 校验状态记忆 ----------

class ValidateState:
    """`obj/.microbuild-state.json`：zip 的 (size, mtime_ns) → 校验通过记录，
    并记转换时源 swf 的 sha1（touch 复温的正确性锚——lessons 2026-12-23
    #302 rerun「zip 内容由源 swf 字节决定、与 mtime 无关」的机械化：mtime
    失效但 swf 字节未变的 zip 内容仍然有效，touch 刷新 mtime 即恢复缓存
    命中，秒级成本替代全量重转；swf 字节变了则必须重转，touch 是错缓存）。
    zip 内容未变（size+mtime 未变）即免重验——重验只在 zip 变了之后付一次。"""

    def __init__(self, path):
        self.path = path
        self.lock = threading.Lock()
        self.entries = {}
        if os.path.exists(path):
            try:
                with open(path, "r", encoding="utf-8") as f:
                    data = json.load(f)
                if data.get("version") == STATE_VERSION:
                    self.entries = data.get("zips", {})
            except Exception:
                pass  # 状态件坏了当没有——代价只是全量重验一遍

    def _key(self, path):
        try:
            st = os.stat(path)
        except OSError:
            return None
        return (os.path.relpath(path, REPO), st.st_size, st.st_mtime_ns)

    def is_known_good(self, path):
        key = self._key(path)
        if key is None:
            return False
        with self.lock:
            ent = self.entries.get(key[0])
        return bool(ent and ent[0] == key[1] and ent[1] == key[2])

    def mark_good(self, path, swf_sha1=None):
        key = self._key(path)
        if key is None:
            return
        with self.lock:
            old = self.entries.get(key[0])
            sha = swf_sha1 or (old[2] if old and len(old) > 2 else None)
            self.entries[key[0]] = (key[1], key[2], sha)

    def swf_sha1_of(self, path):
        key = self._key(path)
        if key is None:
            return None
        with self.lock:
            ent = self.entries.get(key[0])
        if ent and len(ent) > 2:
            return ent[2]
        return None

    def save(self):
        with self.lock:
            data = {"version": STATE_VERSION, "zips": self.entries}
        tmp = self.path + ".tmp"
        try:
            os.makedirs(os.path.dirname(self.path), exist_ok=True)
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(data, f)
            os.replace(tmp, self.path)
        except OSError:
            pass  # 状态写不进去不致命——下次全量重验而已


def validated(path, state):
    """带状态记忆的校验。返回 None（完好）或失败形态串。"""
    if state is not None and state.is_known_good(path):
        return None
    result = validate_zip(path)
    if result is None and state is not None:
        state.mark_good(path)
    return result


# ---------- 差集扫描 ----------

def sha1_file(path):
    h = hashlib.sha1()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(1 << 20)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def scan_diff(libraries, obj_dir, run_n_mtime, state):
    """逐库判定：valid（跳过）/ missing / corrupt / stale / foreign。

    stale（mtime 失效）不直接重转：先过三关校验 + swf sha1 比对，字节未变
    即 touch 复温（lessons 2026-12-23 #302 rerun 复温法机械化——秒级成本
    替代全量重转；sha1 未登记的外来件按「内容可信但出处不明」采信并登记，
    T2/T3 的内容指纹指纹对拍是这层采信的兜底——zip 内容错配在那两闸必现形）。
    返回 dict：{id: (swf, 原因)} 与统计。
    """
    todo = {}
    stats = {"valid": 0, "missing": 0, "corrupt": 0, "stale": 0, "foreign": 0,
             "swf-missing": 0, "rewarm": 0}
    rewarmed = []
    for lid, swf in libraries:
        zpath = os.path.join(obj_dir, lid + ".zip")
        if not os.path.exists(swf):
            stats["swf-missing"] += 1
            todo[lid] = (swf, "swf 不存在（先跑 scripts/sync-legacy-assets.sh？）")
            continue
        if not os.path.exists(zpath):
            stats["missing"] += 1
            todo[lid] = (swf, "missing")
            continue
        swf_mtime = os.stat(swf).st_mtime
        zip_mtime = os.stat(zpath).st_mtime
        if zip_mtime <= swf_mtime or zip_mtime <= run_n_mtime:
            # mtime 失效链（#302 rerun）：内容可能仍然有效——校验 + sha1 裁决。
            failure = validated(zpath, state)
            if failure is not None:
                stats["corrupt"] += 1
                todo[lid] = (swf, f"corrupt（{failure}）")
                continue
            swf_sha1 = sha1_file(swf)
            recorded = state.swf_sha1_of(zpath) if state else None
            if recorded is None or recorded == swf_sha1:
                now = time.time()
                os.utime(zpath, (now, now))
                if state:
                    state.mark_good(zpath, swf_sha1)
                stats["rewarm"] += 1
                stats["valid"] += 1
                rewarmed.append(lid)
                continue
            stats["stale"] += 1
            todo[lid] = (swf, "stale（swf 字节已变，touch 会是错缓存，必须重转）")
            continue
        failure = validated(zpath, state)
        if failure is None:
            # 新鲜好件也做 sha1 核验：cp -p 保 mtime 的同步会把「swf 内容
            # 变了」藏进 mtime 盲区（deploy 原件换版链）。逐件 sha1 全量
            # 4656 件 ~2-3s，比漏一次错缓存便宜太多。
            swf_sha1 = sha1_file(swf)
            recorded = state.swf_sha1_of(zpath) if state else None
            if recorded is None:
                if state:
                    state.mark_good(zpath, swf_sha1)
                stats["valid"] += 1
                stats["foreign"] += 1  # 采信登记的外来件（统计口径）
            elif recorded == swf_sha1:
                stats["valid"] += 1
            else:
                stats["stale"] += 1
                todo[lid] = (swf, "swf 字节已变（sha1 不符），必须重转")
        else:
            # 本工具写的 zip 必过校验（原子 rename 前已验），所以校验不过的
            # 一定是外来件或真腐蚀——统一重转，统计上不分彼此。
            stats["corrupt"] += 1
            todo[lid] = (swf, f"corrupt（{failure}）")
    return todo, stats, rewarmed


# ---------- 转换 worker ----------

def convert_one(lid, swf, obj_dir, run_n, timeout, rounds, state):
    """单资产转换：临时件 → 三关校验 → 原子 rename → mtime 触碰。

    返回 (lid, ok, detail, seconds, rounds_used)。每轮独立 neko 进程——
    内存随进程退出全回收，杀进程只留 part 临时件，正式路径绝不留坏件。
    """
    final = os.path.join(obj_dir, lid + ".zip")
    part = os.path.join(obj_dir, f"{lid}.part-{os.getpid()}.zip")
    last_shape = "未运行"
    start = time.time()
    for rnd in range(1, rounds + 1):
        for stale_part in (part,):
            try:
                if os.path.exists(stale_part):
                    os.remove(stale_part)
            except OSError:
                pass
        try:
            proc = subprocess.run(
                ["neko", run_n, "process", swf, part, obj_dir],
                capture_output=True, timeout=timeout)
            rc = proc.returncode
        except subprocess.TimeoutExpired:
            last_shape = f"转换超时（>{timeout}s）"
            continue
        except OSError as e:
            last_shape = f"neko 启动失败：{e}"
            continue
        if not os.path.exists(part):
            tail = (proc.stderr or proc.stdout or b"").decode(
                "utf-8", "replace")[-200:]
            last_shape = f"无产物（rc={rc}）：{tail.strip()}"
            continue
        failure = validate_zip(part)
        if failure is not None:
            last_shape = failure
            continue
        # 原子落位 + mtime 触碰（ zip 必须比 swf 与 run.n 都新 lime 才命中；
        # 转换读 swf 本身可能把 atime/mtime 关系搞乱，显式触碰最稳）
        try:
            os.replace(part, final)
            now = time.time()
            os.utime(final, (now, now))
        except OSError as e:
            last_shape = f"落位失败：{e}"
            continue
        if state is not None:
            state.mark_good(final, sha1_file(swf))
        return (lid, True, "", time.time() - start, rnd)
    try:
        if os.path.exists(part):
            os.remove(part)
    except OSError:
        pass
    return (lid, False, last_shape, time.time() - start, rounds)


def convert_all(todo, obj_dir, run_n, jobs, timeout, rounds, state, verbose):
    """线程池并行转换。线程只是 subprocess 的壳，真正的内存进程是
    每资产一个的短命 neko——并行度即内存上限。"""
    total = len(todo)
    if total == 0:
        return [], []
    os.makedirs(obj_dir, exist_ok=True)
    items = list(todo.items())
    idx = [0]
    idx_lock = threading.Lock()
    results = []
    results_lock = threading.Lock()
    done_count = [0]
    start = time.time()

    def worker(wid):
        while True:
            with idx_lock:
                if idx[0] >= len(items):
                    return
                i = idx[0]
                idx[0] += 1
            lid, (swf, _reason) = items[i]
            try:
                res = convert_one(lid, swf, obj_dir, run_n, timeout, rounds,
                                  state)
            except Exception as e:
                # worker 线程死了条目就静默丢（完成计数永不满）——异常按
                # 失败件记账，响亮红在收尾汇总，绝不静默。
                res = (lid, False, f"worker 异常：{e}", 0.0, 0)
            with results_lock:
                results.append(res)
                done_count[0] += 1
                n = done_count[0]
            elapsed = time.time() - start
            if res[1]:
                if verbose or n % 25 == 0 or n == total:
                    rate = n / elapsed if elapsed > 0 else 0
                    eta = (total - n) / rate if rate > 0 else 0
                    log(f"[convert {n}/{total}] {lid} ok"
                        f"（{res[3]:.1f}s，第 {res[4]} 轮）"
                        f"——{rate * 60:.0f} 件/分，ETA {eta / 60:.1f} 分")
            else:
                log(f"[convert {n}/{total}] {lid} 失败：{res[2]}"
                    f"（第 {res[4]} 轮用尽）")

    threads = []
    for w in range(max(1, jobs)):
        t = threading.Thread(target=worker, args=(w,), daemon=True)
        t.start()
        threads.append(t)
    for t in threads:
        t.join()

    oks = [r for r in results if r[1]]
    fails = [r for r in results if not r[1]]
    return oks, fails


# ---------- bin/lib 校验与修复 ----------

def repair_bin_libraries(libraries, obj_dir, bin_dir, state, jobs):
    """构建后校验 bin/lib zip。损坏/缺失的从 obj 原子拷入修复（obj 也没有了
    的报错——重跑本工具转换差集即可）。返回失败清单。"""
    if not os.path.isdir(bin_dir):
        return [(lid, f"bin 目录不存在：{bin_dir}") for lid, _ in libraries]

    def check_one(lid):
        bin_zip = os.path.join(bin_dir, lid + ".zip")
        obj_zip = os.path.join(obj_dir, lid + ".zip")
        need = None
        if not os.path.exists(bin_zip):
            need = "缺失"
        else:
            failure = validated(bin_zip, state)
            if failure is not None:
                need = failure
        if need is None:
            return None
        if not os.path.exists(obj_zip):
            return (lid, f"bin 件{need}且 obj 件不存在——重跑转换")
        obj_failure = validated(obj_zip, state)
        if obj_failure is not None:
            return (lid, f"bin 件{need}且 obj 件也坏（{obj_failure}）——重跑转换")
        # obj 好件原子覆盖 bin 坏件（构建进程已退出，没有缓冲覆盖竞争——
        # lessons 2026-12-19：构建活着时修 zip 是浪费，本步恒在构建后跑）
        tmp = bin_zip + f".repair-{os.getpid()}"
        try:
            with open(obj_zip, "rb") as fi, open(tmp, "wb") as fo:
                while True:
                    chunk = fi.read(1 << 20)
                    if not chunk:
                        break
                    fo.write(chunk)
            os.replace(tmp, bin_zip)
        except OSError as e:
            return (lid, f"修复拷贝失败：{e}")
        failure = validate_zip(bin_zip)
        if failure is not None:
            return (lid, f"修复后仍坏：{failure}")
        if state is not None:
            state.mark_good(bin_zip)
        log(f"[bin-repair] {lid}：{need} → 已从 obj 修复")
        return None

    failures = []
    lock = threading.Lock()
    idx = [0]
    ids = [lid for lid, _ in libraries]

    def worker():
        while True:
            with lock:
                if idx[0] >= len(ids):
                    return
                i = idx[0]
                idx[0] += 1
            r = check_one(ids[i])
            if r is not None:
                with lock:
                    failures.append(r)

    threads = [threading.Thread(target=worker, daemon=True)
               for _ in range(max(1, jobs))]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    return failures


# ---------- main ----------

def main():
    ap = argparse.ArgumentParser(
        prog="microbuild.py",
        description="微批 html5 资产构建（转换差集 → openfl build → bin 校验修复）")
    ap.add_argument("--scan", action="store_true", help="只扫描打印差集统计")
    ap.add_argument("--convert-only", action="store_true", help="只转换不构建")
    ap.add_argument("--build-only", action="store_true", help="跳过转换直接构建")
    ap.add_argument("--dry-run", action="store_true", help="打印转换清单后退出")
    ap.add_argument("-j", "--jobs", type=int, default=4,
                    help="并行转换进程数（默认 4；单转换峰值实测 ~124MB）")
    ap.add_argument("--timeout", type=int, default=CONVERT_TIMEOUT_SEC,
                    help=f"单资产转换超时秒数（默认 {CONVERT_TIMEOUT_SEC}）")
    ap.add_argument("--rounds", type=int, default=MAX_ROUNDS,
                    help=f"腐蚀重转轮数上限（默认 {MAX_ROUNDS}）")
    ap.add_argument("--project", default=os.path.join(REPO, "Project.xml"),
                    help="工程文件路径")
    ap.add_argument("--run-n", default=None, help="swf haxelib run.n 路径覆写")
    ap.add_argument("--obj-dir", default=None, help="obj/libraries 目录覆写")
    ap.add_argument("--bin-dir", default=None, help="bin/lib 目录覆写")
    ap.add_argument("--verbose", action="store_true", help="逐件打印转换进度")
    ap.add_argument("--lock-timeout", type=float, default=1800.0,
                    help="构建互斥锁竞争等待上限秒数（默认 1800；0=立即拒跑）")
    args = ap.parse_args()

    # 构建互斥（issue #359，裁决登记在 tools/buildmutex.py 头注）：本工具的
    # 转换+构建+修复三段都写 obj/bin 共享面，而扫描门（scan_dyn_access.sh/
    # scan_cpp_typer.sh）debug.hxml 缺席时会自拉 openfl 构建——并发即交叉
    # 腐蚀（lessons 2026-12-23 #322 条实证 133 件截断 zip，本工单即该次
    # 「任务自己踩的腐蚀面」的事前互斥化）。mutating 形全程持锁；
    # --scan/--dry-run 是纯读形（不写 zip 内容，state 簿记 os.replace 原子、
    # utime 复温对任何构建读都无冲突面）不入锁——登记此裁决。释放走
    # atexit：sys.exit 的任何路径（die 转换不收敛/构建失败含）都会放，
    # 避免为包 try/finally 重排全函数缩进；SIGKILL 则锁随进程死亡陈腐
    # 自愈（pid+starttime 双锚，tools/buildmutex.py 头注）。
    if not args.scan and not args.dry_run:
        try:
            mutex_token = buildmutex.acquire(
                timeout=args.lock_timeout, owner="microbuild",
                log=lambda m: log(m))
        except buildmutex.Locked as e:
            die(f"构建互斥锁拿不到（{e}）——等持锁方收工再跑；"
                "扫描门自拉构建最长不过一次冷构建的量级，"
                "超时仍拒跑请核实持锁进程是否僵死（pid 见上）", code=2)
        atexit.register(buildmutex.release, buildmutex.default_lock_path(),
                        mutex_token)
        log("microbuild：构建互斥锁已持有（扫描门自拉构建将等待/拒跑）")

    run_n = find_run_n(args.run_n)
    run_n_mtime = os.stat(run_n).st_mtime
    app_path, libraries = parse_project(args.project)
    if not libraries:
        die("工程里没有 swf <library> 声明", code=2)

    html5_dir = os.path.join(os.path.dirname(os.path.abspath(args.project)),
                             app_path, "html5")
    obj_dir = args.obj_dir or os.path.join(html5_dir, "obj", "libraries")
    bin_dir = args.bin_dir or os.path.join(html5_dir, "bin", "lib")
    obj_parent = os.path.dirname(os.path.normpath(obj_dir))
    state = ValidateState(os.path.join(obj_parent, ".microbuild-state.json"))

    log(f"microbuild：{len(libraries)} 库，obj={obj_dir}")
    log(f"run.n={run_n}")

    # ---- 扫描差集 ----
    scan_start = time.time()
    todo, stats, rewarmed = scan_diff(libraries, obj_dir, run_n_mtime, state)
    scan_secs = time.time() - scan_start
    log(f"扫描（{scan_secs:.1f}s）：完好跳过 {stats['valid']}"
        f"（含 touch 复温 {stats['rewarm']}、外来采信 {stats['foreign']}），"
        f"差集 {len(todo)}（缺失 {stats['missing']}，腐蚀 {stats['corrupt']}，"
        f"过期 {stats['stale']}），swf 缺位 {stats['swf-missing']}")

    swf_missing = {lid: v for lid, v in todo.items()
                   if v[1].startswith("swf 不存在")}
    if swf_missing:
        for lid, (_, why) in sorted(swf_missing.items())[:5]:
            print(f"  swf 缺位：{lid}：{why}", file=sys.stderr)
        die(f"{len(swf_missing)} 个库的 swf 不在磁盘上——"
            "先跑 bash scripts/sync-legacy-assets.sh", code=2)

    # part 临时件清场（上次被 kill 的残骸；正式路径原子 rename 语义保证
    # part 件永远是可安全丢弃的半成品）
    if os.path.isdir(obj_dir):
        swept = 0
        try:
            for name in os.listdir(obj_dir):
                if ".part-" in name and name.endswith(".zip"):
                    try:
                        os.remove(os.path.join(obj_dir, name))
                        swept += 1
                    except OSError:
                        pass
        except OSError:
            pass
        if swept:
            log(f"清场：{swept} 个上次残留的 part 临时件已删除")

    if args.scan:
        for lid, (_, why) in sorted(todo.items())[:50]:
            print(f"  差集：{lid}：{why}")
        if len(todo) > 50:
            print(f"  ……共 {len(todo)} 件")
        state.save()
        return

    if args.dry_run:
        for lid, (swf, why) in sorted(todo.items()):
            print(f"{lid}\t{why}\t{swf}")
        print(f"共 {len(todo)} 件待转")
        state.save()
        return

    # ---- 转换差集 ----
    fails = []
    if not args.build_only:
        conv_start = time.time()
        oks, fails = convert_all(todo, obj_dir, run_n, args.jobs,
                                 args.timeout, args.rounds, state, args.verbose)
        conv_secs = time.time() - conv_start
        state.save()
        peak_kb = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
        log(f"转换完成：{len(oks)} 件 / {conv_secs / 60:.1f} 分钟"
            f"（子进程峰值 RSS {peak_kb // 1024}MB）")
        if fails:
            print(f"microbuild: 错误：{len(fails)} 件转换 {args.rounds} 轮不收敛：",
                  file=sys.stderr)
            for lid, shape, _, rnd in sorted(
                    (f[0], f[2], f[3], f[4]) for f in fails)[:20]:
                print(f"  {lid}：第 {rnd} 轮仍 {shape}", file=sys.stderr)
            die(f"转换未收敛 {len(fails)} 件——响亮红，不进入构建")

    if args.convert_only or args.scan or args.dry_run:
        state.save()
        return

    # ---- openfl 构建（obj/libraries 全量就绪，swf 转换器缓存命中零转换）----
    log("构建：haxelib run openfl build Project.xml html5"
        "（缓存命中，内嵌转换零工作量）")
    build_start = time.time()
    build = subprocess.run(
        ["haxelib", "run", "openfl", "build",
         os.path.basename(args.project), "html5"],
        cwd=os.path.dirname(os.path.abspath(args.project)))
    build_secs = time.time() - build_start
    if build.returncode != 0:
        die(f"openfl 构建失败（rc={build.returncode}，{build_secs / 60:.1f} 分钟）"
            "——obj 好件全保留，修好重跑只补差")
    log(f"构建完成（{build_secs / 60:.1f} 分钟）")

    # ---- bin/lib zip 校验修复（构建复制层的 FD 腐蚀兜底，lessons #263 同族）----
    log("校验 bin/lib zip……")
    bin_fails = repair_bin_libraries(libraries, obj_dir, bin_dir, state, args.jobs)
    state.save()
    if bin_fails:
        print(f"microbuild: 错误：{len(bin_fails)} 件 bin/lib zip 修复不收敛：",
              file=sys.stderr)
        for lid, why in sorted(bin_fails)[:20]:
            print(f"  {lid}：{why}", file=sys.stderr)
        die(f"bin/lib 未收敛 {len(bin_fails)} 件")
    log("microbuild：全绿——obj/libraries 与 bin/lib 全量校验通过")


if __name__ == "__main__":
    main()
