# -*- coding: utf-8 -*-
"""微批 html5 资产构建工具（issue #304——lessons 2026-12-19 微批 recipe 机械化）。

背景（lessons/index.md 2026-12-19 环境条、#249/#263/#265/#273/#277/#287 全链实证）：
`haxelib run openfl build` 内嵌的 swf 转换器（haxelib swf 库 run.n process）
在单进程里全量转换 4656 库：内存按资产累积（实测 8.7GB RSS+swap，8GB 容器顶死）、
构建返回后可能僵成 D 态不死、FD 缓冲不落盘制造截断 zip（kill 即全重来——
obj 缓存不增量复用的不是缓存机制本身，而是坏件过不了 mtime 命中后的消费）。

本工具把「转换」从构建里拆出来，四性齐备：
  * 单批内存有界：每个 swf 一个独立短命 neko 进程（lessons recipe 原语
    「批间等进程退净」的极限形态——批大小为 1，进程退出即内存全回收），
    -j 并行池宽度即内存上限（单转换峰值实测 ~124MB/100KB swf，-j4 ≈ 1GB 内）；
  * kill 后只补差集：转换产物先落 `<id>.part-<pid>-<rand>.zip` 临时件、过
    三关校验后才原子 rename 成 `<id>.zip`——正式路径上出现的 zip 必然完好，
    进程被杀只留下可安全重转的临时件。重跑只转缺失/损坏/过期的差集（#287
    「3185 好件保留 + 8 微批补齐」形状的固化）；跨进程/跨会话的校验记忆在
    `obj/.microbuild-state.json`（zip 的 size+mtime 未变即免重验，重验成本
    ~128MB/s 只在 zip 变了之后付一次）；
  * 写面原子化（issue #407，#381 判定的残余边界收窄）：锁主被 SIGKILL 后
    孤儿化的构建子进程对 zip 的**裸写**不再可能落半文件——obj/libraries 与
    bin/lib 两个转换 zip 落盘点在本工具链内只被临时件+rename 触碰：
      - obj 侧：convert_one 的 part 临时件（#304 已有，#407 补 pid+随机段
        防 pid 复用撞名）；
      - bin 侧：构建复制层（lime hxp copyAssetIfNewer → File.copy 直写
        目标路径）是唯一的裸写面，bin/lib **预发布**在构建前把 lime 的
        mtime 拷贝判据先算一遍、凡它会裸拷的改由我们原子落位并把 bin
        mtime 拨到严格新于 obj（neko FileSystem.stat 把 mtime 截到整秒
        ——判据在截断层比、拨 ≥+1s 才保证截断后仍严格新，镜像判据
        _lime_would_copy 同在截断层）——lime 复查时全跳，构建段对
        zip 零写，孤儿化构建树写不了任何 zip。收尾三关校验从「拦坏件」
        降级为纯保险（照跑不删）。lime/hxp 只读不可修（修复归上游/
        所有者），预发布是仓侧能做的根治形态。残余暴露面：扫描门自拉
        构建（debug.hxml 缺席时 lime 全量裸转换）、CI/手工 openfl
        build、--build-only 对陈旧 obj 的裸转换——这三处不在本工具
        流程内（followup 台账见 lessons #407 条）。
    临时件命名约定（残骸可留存、可安全丢弃；消费面一律按精确 id 取件、
    从不 glob，残骸进不了消费面）：obj/libraries 下 `<id>.part-<pid>-<rand>.zip`
    （必须 .zip 结尾——swf 工具对非 .zip 输出按目录处理）；bin/lib 下
    `<id>.zip.prepub-<pid>-<rand>` / `<id>.zip.repair-<pid>-<rand>` 与 ZipGate
    convtmp `<id>.convtmp-<pid>-<rand>/`（#428 起**目录**形态——借 swf 工具
    的目录行为当机制，见 ZipGate convertZip 头注；三者都不带 .zip 后缀，
    后缀 glob 永取不到）；残骸分别在 part 清场、预发布清场、convtmp 清残
    扫掉。状态件 save 同款（#428）：`.microbuild-state.json.tmp-<pid>-<rand>`
    ——--scan 不入锁也 save，固定名与 mutating 形互踩。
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
  python3 tools/microbuild.py --self-test     # 伪树夹具自检（#407 原子落位/SIGKILL
                                              # 写中途场景；#428 save 唯一 tmp 名；
                                              # 不动仓库真树、不拿锁）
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
import re
import resource
import secrets
import shutil
import subprocess
import sys
import tempfile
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


# ---------- 原子落位原语（issue #407：转换 zip 写面原子化）----------
# 不变式：最终路径只被 rename 触碰——任何中断/被杀（含锁主被 SIGKILL 后
# 孤儿化续跑的裸写被本通道替代后的一切写）落在最终面上的 zip 要么是旧件、
# 要么是完整新件，半文件不可能出现；残骸只可能是临时件（命名约定见文件头）。

# 原子拷贝的读写块大小（自检把 COPY_CHUNK 调小放大写窗，让 SIGKILL 夹具
# 必然落在写中途——生产恒 1MB）
COPY_CHUNK = 1 << 20

# bin/lib 临时件残骸形状（#407 前的老命名 `.repair-<pid>` 无随机段，一并扫）
_BIN_TMP_RE = re.compile(r"\.zip\.(?:prepub|repair)-\d+(?:-[0-9a-f]+)?$")


def _rand_seg():
    """临时件随机段：pid+8 hex。pid 段防并发撞名，随机段防 pid 复用撞名
    （#407：死孤儿与后来者互踩——pid 回收后同 part 名会互相覆写）。"""
    return f"{os.getpid()}-{secrets.token_hex(4)}"


def part_path(obj_dir, lid):
    """obj/libraries 转换临时件路径。必须 .zip 结尾——swf 工具对非 .zip 的
    输出路径按**目录**处理（Tools.hx:658；ZipGate convtmp #428 起反而借这条
    目录行为当机制：它的临时件是目录、zip 落在内件，本处是文件、不能借）；
    随机段在 .zip 之前避免撞名，同目录保证 rename 原子（同文件系统）。"""
    return os.path.join(obj_dir, f"{lid}.part-{_rand_seg()}.zip")


def _atomic_copy(src, dst, role):
    """原子落位拷贝：字节先写 `<dst>.<role>-<pid>-<rand>` 临时件，rename 才
    触碰最终路径。rename 前不过校验（#407 裁决：校验归三关——scan/收尾
    保险/ZipGate 消费闸，写面不重复这道活）。落位后把 dst 的 mtime 拨到
    **严格新于** src：预发布要 lime 的拷贝判据（hxp isNewer 按
    source<dest 跳拷）看到 bin 恒新于 obj 而全跳；neko stat 的 mtime
    精度最坏截到秒，+1s 保证任何精度下都严格新。返回 None 或失败描述。"""
    tmp = f"{dst}.{role}-{_rand_seg()}"
    try:
        with open(src, "rb") as fi, open(tmp, "wb") as fo:
            while True:
                chunk = fi.read(COPY_CHUNK)
                if not chunk:
                    break
                fo.write(chunk)
        fresh = max(time.time(), os.stat(src).st_mtime + 1.0)
        os.replace(tmp, dst)
        os.utime(dst, (fresh, fresh))
    except OSError as e:
        try:
            os.remove(tmp)
        except OSError:
            pass
        return str(e)
    return None


def sweep_stale_bin_temps(bin_dir):
    """bin/lib 临时件清场：上次被 kill 的 prepub/repair 残骸（原子 rename
    语义保证它们永远是可安全丢弃的半成品）。返回清扫数。"""
    swept = 0
    try:
        names = os.listdir(bin_dir)
    except OSError:
        return 0
    for name in names:
        if not _BIN_TMP_RE.search(name):
            continue
        try:
            os.remove(os.path.join(bin_dir, name))
            swept += 1
        except OSError:
            pass
    return swept


def _lime_would_copy(obj_zip, bin_zip):
    """lime 构建复制层的拷贝判据镜像（lime 8.3.2 HTML5Platform.hx:468 →
    AssetHelper.copyAssetIfNewer → hxp System.isNewer）：源缺失 → Log.error
    后**不拷**（dest 不动）；dest 缺失 → 拷；否则截到整秒后
    source < dest 才跳过——**相等也拷**（严格小于，hxp System.hx:476 原文）。
    精度必须在 neko 的截断层比：实测 neko FileSystem.stat 把 mtime 截到整秒
    （毫秒位恒 .000，实验见 lessons #407），只比浮点会漏「同秒内浮点更新」
    的件——那种件 lime 照拷、镜像却说跳过，构建段就漏一件裸写。返回
    (会拷吗, obj 浮点 mtime)。"""
    try:
        obj_mtime = os.stat(obj_zip).st_mtime
    except OSError:
        return False, None
    try:
        bin_mtime = os.stat(bin_zip).st_mtime
    except OSError:
        return True, obj_mtime
    return not (int(obj_mtime) < int(bin_mtime)), obj_mtime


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
        # tmp 名带 pid+随机段（#428 对齐 #407 约定）：--scan/--dry-run 不入锁
        # 也会 save（#359 纯读形裁决），与持锁 mutating 形并发时固定 .tmp 名
        # 互踩——一方 open(tmp,"w") 截断另一方写一半的 tmp、再把它 replace
        # 进最终路径，状态件坏（设计上自愈：坏了当没有、代价全量重验，但
        # 唯一名后这窗口根本不存在）。残骸 .tmp-<pid>-<rand> 消费面按精确
        # 路径读状态件、从不 glob，惰性留存无害（成功路径 os.replace 本就
        # 吃掉自己的 tmp，失败路径下方自清）。
        tmp = f"{self.path}.tmp-{_rand_seg()}"
        try:
            os.makedirs(os.path.dirname(self.path), exist_ok=True)
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(data, f)
            os.replace(tmp, self.path)
        except OSError:
            try:
                os.remove(tmp)  # 与 _atomic_copy 同款：OSError 路径自清残骸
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
    # 临时件名带 pid+随机段（#407）：pid 段防并发撞名、随机段防 pid 复用撞名
    # （死孤儿与后来者互踩）；随机段在 .zip 之前，后缀仍满足 swf 工具的
    # 「输出路径必须 .zip 结尾，否则按目录处理」硬约束（Tools.hx:658）
    part = part_path(obj_dir, lid)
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
        # bin 路径被目录残渣占住：rename 只能原子盖文件、盖不了目录，先清
        # （残渣定义与预发布一致）
        if os.path.isdir(bin_zip):
            try:
                shutil.rmtree(bin_zip)
            except OSError as e:
                return (lid, f"bin 目录残渣清不掉：{e}")
        # obj 好件原子覆盖 bin 坏件（构建进程已退出，没有缓冲覆盖竞争——
        # lessons 2026-12-19：构建活着时修 zip 是浪费，本步恒在构建后跑）。
        # 走 _atomic_copy（#407）：临时件名带 pid+随机段防孤儿互踩，OSError
        # 路径自清残骸（老内联拷贝失败时会留无随机段的 tmp）
        err = _atomic_copy(obj_zip, bin_zip, "repair")
        if err is not None:
            return (lid, f"修复拷贝失败：{err}")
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


# ---------- bin/lib 预发布（issue #407：构建段对 zip 零写）----------

def pre_publish_bin_libraries(libraries, obj_dir, bin_dir, jobs):
    """构建前把 lime 构建复制层会写的件先由本工具原子落位。

    lime 的复制判据是纯 mtime（hxp System.isNewer：source < destination 才
    跳过），落盘走 hxp File.copy 直写——构建段被 SIGKILL（或锁主被杀后构建
    树孤儿化续跑，#108 死进程遗留写族）就可能在最终面留下半 zip。本步按
    _lime_would_copy **逐字镜像**该判据算差集，凡 lime 会裸拷的改由
    _atomic_copy 原子落位、bin mtime 拨到严格新于 obj（≥+1s：neko stat 的
    mtime 精度最坏截到秒，+1s 保证截断后仍严格新）——lime 复查时全跳，
    构建段对 zip 零写，孤儿化构建树再也触碰不了最终面。

    镜像纯 mtime 判据、**不校验内容、不写校验记忆**（#407 裁决：rename 前
    不过校验，校验仍归收尾三关——预发布未经校验就 mark_good 会把三关的
    记忆簿变成盲区）。obj 缺位的件跳过并记账：lime 会走它自己的缓存未
    命中路径（内嵌转换器对 obj 的裸写——残余面，头注登记），obj/bin 质量
    交给收尾三关兜底。返回 (落位数, obj缺位跳过数, 失败数)。
    """
    os.makedirs(bin_dir, exist_ok=True)
    swept = sweep_stale_bin_temps(bin_dir)
    if swept:
        log(f"清场：{swept} 个上次残留的 bin 临时件已删除")

    ids = [lid for lid, _ in libraries]
    idx = [0]
    lock = threading.Lock()
    counts = {"copied": 0, "obj_missing": 0, "errors": 0}

    def worker():
        while True:
            with lock:
                if idx[0] >= len(ids):
                    return
                i = idx[0]
                idx[0] += 1
            lid = ids[i]
            obj_zip = os.path.join(obj_dir, lid + ".zip")
            bin_zip = os.path.join(bin_dir, lid + ".zip")
            # obj 缺位先记账跳过（lime 会走它自己的转换路径，残余面头注登记）
            if not os.path.exists(obj_zip):
                with lock:
                    counts["obj_missing"] += 1
                continue
            # bin 路径被目录残渣占住：当「需要拷」处理（rename 盖不了目录）；
            # 判据先于镜像检查，避免拿目录 mtime 去跟 obj 比出假「不用拷」
            if os.path.isdir(bin_zip):
                try:
                    shutil.rmtree(bin_zip)
                except OSError as e:
                    with lock:
                        counts["errors"] += 1
                    log(f"[prepub] {lid}：bin 目录残渣清不掉：{e}")
                    continue
            else:
                would, _obj_mtime = _lime_would_copy(obj_zip, bin_zip)
                if not would:
                    continue
            err = _atomic_copy(obj_zip, bin_zip, "prepub")
            with lock:
                if err is None:
                    counts["copied"] += 1
                else:
                    counts["errors"] += 1
                    log(f"[prepub] {lid}：{err}")

    threads = [threading.Thread(target=worker, daemon=True)
               for _ in range(max(1, jobs))]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    return counts["copied"], counts["obj_missing"], counts["errors"]


# ---------- 自检夹具（#407：原子落位/SIGKILL 写中途；不动真树、不拿锁）----------

SELFTEST_SENTINEL = b"OLD-FULL-CONTENT"


def _selftest_fail(msg):
    print(f"self-test 失败：{msg}", file=sys.stderr, flush=True)
    sys.exit(1)


def _selftest_make_zip(path, payload=b"payload"):
    """造一枚能过三关的 zip（data.json/library.json 非空对象 + CRC 全绿）。"""
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("library.json", '{"symbols":{"mc1":{}}}')
        zf.writestr("data.json", '{"fr":{"f1":{}}}')
        zf.writestr("payload.bin", payload)


def _selftest_child(argv):
    """SIGKILL 夹具的慢写子进程，由父进程在写中途 kill -9（验收①机械形态）：
      bare   —— #407 前 lime hxp File.copy 的直写形态（对照面）：字节直接流
                进最终路径，杀在写中途 = 半文件落最终面；
      atomic —— 生产通道 _atomic_copy：字节进临时件，rename 才碰最终路径。
    块恒 1KB（bare 硬编码 / atomic 覆写 COPY_CHUNK）：64MB 源 = 6.5 万块，
    写窗远大于父进程 2ms 轮询间隔，kill 必然落在写中途。"""
    mode, src, dst = argv
    if mode == "bare":
        with open(src, "rb") as fi, open(dst, "wb") as fo:
            while True:
                chunk = fi.read(1024)
                if not chunk:
                    break
                fo.write(chunk)
    elif mode == "atomic":
        global COPY_CHUNK
        COPY_CHUNK = 1024
        err = _atomic_copy(src, dst, "prepub")
        print(f"child-done:{err}", flush=True)
    else:
        print(f"child: 未知模式 {mode}", file=sys.stderr, flush=True)
        sys.exit(2)
    sys.exit(0)


def _selftest_kill_midwrite(mode, src, dst):
    """起慢写子进程，按信号在写中途 SIGKILL。信号：bare 看最终路径尺寸偏离
    哨兵值（truncate 或部分写都已偏离）；atomic 看临时件出现（rename 是唯一
    最终面触点，出现即写窗打开）。返回被杀子进程的退出码（-9 即 SIGKILL）。"""
    proc = subprocess.Popen(
        [sys.executable, os.path.abspath(__file__), "--self-test-child",
         mode, src, dst])
    sentinel_size = os.path.getsize(dst)
    dst_dir = os.path.dirname(dst)
    tmp_prefix = os.path.basename(dst) + ".prepub-"
    deadline = time.time() + 60
    while time.time() < deadline:
        if mode == "bare":
            try:
                hit = os.path.getsize(dst) != sentinel_size
            except OSError:
                hit = False
        else:
            hit = any(n.startswith(tmp_prefix) for n in os.listdir(dst_dir))
        if hit:
            proc.kill()  # SIGKILL——写中途
            proc.wait()
            return proc.returncode
        if proc.poll() is not None:
            _selftest_fail(f"{mode} 子进程在 kill 前就退出——写窗太短，夹具失真")
        time.sleep(0.002)
    proc.kill()
    proc.wait()
    _selftest_fail(f"{mode} 子进程 60s 内未出现写窗信号")


def selftest():
    """#407 写面原子化 + #428 临时件卫生的夹具自检（全在 tempfile 临时树里
    跑，不碰仓库真树、不拿构建锁、不依赖 neko/haxelib）。"""
    with tempfile.TemporaryDirectory(prefix="microbuild-selftest.") as root:
        # 固定时基（可控小数位）：判据用例不碰真实时钟
        T = 1798200000.25

        # —— 1. _lime_would_copy 判据镜像（neko 整秒截断层）——
        d1 = os.path.join(root, "criterion")
        os.makedirs(d1)
        obj = os.path.join(d1, "a.zip")
        bin_ = os.path.join(d1, "a.bin.zip")
        _selftest_make_zip(obj)
        os.utime(obj, (T, T))
        if _lime_would_copy(os.path.join(d1, "nope.zip"), bin_) != (False, None):
            _selftest_fail("源缺失应 (False, None)——lime Log.error 后不拷")
        if _lime_would_copy(obj, bin_) != (True, T):
            _selftest_fail("dest 缺失应 (True, obj_mtime)")
        open(bin_, "wb").write(b"x")
        os.utime(bin_, (T - 10, T - 10))
        if not _lime_would_copy(obj, bin_)[0]:
            _selftest_fail("bin 旧 10s 应拷")
        os.utime(bin_, (T + 10, T + 10))
        if _lime_would_copy(obj, bin_)[0]:
            _selftest_fail("bin 新 10s 应跳")
        os.utime(bin_, (T, T))
        if not _lime_would_copy(obj, bin_)[0]:
            _selftest_fail("mtime 相等应拷——hxp isNewer 严格小于才跳的镜像")
        os.utime(bin_, (T + 0.5, T + 0.5))
        if not _lime_would_copy(obj, bin_)[0]:
            _selftest_fail("同秒内浮点更新应拷——neko 截断层二者相等照样拷，"
                           "只比浮点会漏一件裸写")
        os.utime(bin_, (T + 1.5, T + 1.5))
        if _lime_would_copy(obj, bin_)[0]:
            _selftest_fail("bin 新 1.5s 应跳（截断层严格小于成立）")
        print("ok: _lime_would_copy 镜像六态（缺源/缺dest/旧/新/相等/同秒浮点）")

        # —— 2. _atomic_copy：内容落位、mtime ≥+1s、判据反转、成功无残骸 ——
        d2 = os.path.join(root, "atomic")
        os.makedirs(d2)
        src = os.path.join(d2, "s.zip")
        _selftest_make_zip(src, b"ATOM")
        os.utime(src, (T, T))
        dst = os.path.join(d2, "d.zip")
        with open(dst, "wb") as f:
            f.write(SELFTEST_SENTINEL)
        err = _atomic_copy(src, dst, "prepub")
        if err is not None:
            _selftest_fail(f"_atomic_copy 应成功却报错：{err}")
        with open(dst, "rb") as f, open(src, "rb") as g:
            if f.read() != g.read():
                _selftest_fail("落位内容 != 源内容")
        if os.stat(dst).st_mtime - os.stat(src).st_mtime < 1.0 - 1e-6:
            _selftest_fail("落位 mtime 应 ≥ 源+1s（neko 截断后仍严格新）")
        if _lime_would_copy(src, dst)[0]:
            _selftest_fail("落位后 lime 判据应跳过")
        if any(_BIN_TMP_RE.search(n) for n in os.listdir(d2)):
            _selftest_fail("成功路径不应留残骸")
        err = _atomic_copy(os.path.join(d2, "nope.zip"), dst, "prepub")
        if err is None:
            _selftest_fail("源缺失应报错不落位")
        with open(dst, "rb") as f, open(src, "rb") as g:
            if f.read() != g.read():
                _selftest_fail("失败路径不得动最终面")
        print("ok: _atomic_copy 内容/mtime≥+1s/判据反转/无残骸/失败不碰面")

        # —— 3. 临时件命名约定 ——
        d3 = os.path.join(root, "naming")
        os.makedirs(d3)
        name1 = os.path.basename(part_path(d3, "main3"))
        name2 = os.path.basename(part_path(d3, "main3"))
        if not name1.endswith(".zip"):
            _selftest_fail("obj part 必须以 .zip 结尾（swf 工具硬约束 Tools.hx:658）")
        if ".part-" not in name1:
            _selftest_fail("part 命名应能被启动清场模式（.part- 前缀）匹配")
        if name1 == name2:
            _selftest_fail("两次调用应得不同临时件名（随机段防 pid 复用撞名）")
        tmp_bin = os.path.basename(f"{dst}.prepub-{_rand_seg()}")
        if tmp_bin.endswith(".zip"):
            _selftest_fail("bin 临时件不得以 .zip 结尾（任何 glob/消费面取不到）")
        if not _BIN_TMP_RE.search(tmp_bin):
            _selftest_fail("bin 临时件应被 _BIN_TMP_RE 匹配（清场扫得到）")
        if not _BIN_TMP_RE.search("x.zip.repair-1234"):
            _selftest_fail("_BIN_TMP_RE 应兼容 #407 前老命名 .repair-<pid>")
        if _BIN_TMP_RE.search("main3.zip"):
            _selftest_fail("_BIN_TMP_RE 不得匹配正式件")
        print("ok: 命名约定（part .zip 后缀/随机段/bin 临时件无 .zip/老命名兼容）")

        # —— 4. 残骸清场只扫临时件 ——
        d4 = os.path.join(root, "sweep")
        os.makedirs(d4)
        _selftest_make_zip(os.path.join(d4, "keep.zip"))
        open(os.path.join(d4, "keep.zip.prepub-111-aaaa1111"), "wb").write(b"junk")
        open(os.path.join(d4, "keep.zip.repair-222"), "wb").write(b"junk")
        open(os.path.join(d4, "other.txt"), "wb").write(b"junk")
        if sweep_stale_bin_temps(d4) != 2:
            _selftest_fail("清场应恰好扫掉 2 个临时件残骸")
        if sorted(os.listdir(d4)) != ["keep.zip", "other.txt"]:
            _selftest_fail(f"清场误删正式件：{sorted(os.listdir(d4))}")
        print("ok: 清场只扫临时件残骸（新命名+老命名兼容），正式件不动")

        # —— 5. SIGKILL 写中途：bare 对照面落半文件，原子通道最终面原封不动 ——
        big = os.path.join(root, "big.src")
        with open(big, "wb") as f:
            for _ in range(64):
                f.write(b"\0" * (1 << 20))
        big_size = os.path.getsize(big)

        d5a = os.path.join(root, "kill-bare")
        os.makedirs(d5a)
        bare = os.path.join(d5a, "bare.zip")
        with open(bare, "wb") as f:
            f.write(SELFTEST_SENTINEL)
        _selftest_kill_midwrite("bare", big, bare)
        with open(bare, "rb") as f:
            data = f.read()
        if data == SELFTEST_SENTINEL:
            _selftest_fail("对照夹具失效：bare 直写被杀后最终面仍是旧完整件"
                           "（没造出半文件——夹具没有牙齿）")
        if len(data) >= big_size:
            _selftest_fail("kill 没落在写中途（尺寸=全量）——夹具写窗不足")
        print(f"ok: bare 直写（#407 前形态）杀在写中途 → 最终面半文件"
              f"（{len(data)}/{big_size} 字节）——问题形态可复现")

        d5b = os.path.join(root, "kill-atomic")
        os.makedirs(d5b)
        atom = os.path.join(d5b, "atomic.zip")
        with open(atom, "wb") as f:
            f.write(SELFTEST_SENTINEL)
        _selftest_kill_midwrite("atomic", big, atom)
        with open(atom, "rb") as f:
            data = f.read()
        if data != SELFTEST_SENTINEL:
            _selftest_fail("原子通道被 SIGKILL 后最终面被改动——写面原子性破了")
        debris = [n for n in os.listdir(d5b) if _BIN_TMP_RE.search(n)]
        if not debris:
            _selftest_fail("原子通道应留 .prepub 临时件残骸（半成品只配在这）")
        if sweep_stale_bin_temps(d5b) != len(debris):
            _selftest_fail("残骸应被清场全数扫掉")
        if os.listdir(d5b) != ["atomic.zip"]:
            _selftest_fail(f"清场后 bin 目录应只剩正式件：{os.listdir(d5b)}")
        print("ok: 原子通道杀在写中途 → 最终面原封不动，只剩残骸且可清（验收①）")

        # —— 6. pre_publish：差集四态 + obj 缺位跳过 ——
        d6o = os.path.join(root, "pp-obj")
        d6b = os.path.join(root, "pp-bin")
        os.makedirs(d6o)
        os.makedirs(d6b)
        libs = []
        for lid in ("A", "B", "C", "D"):
            _selftest_make_zip(os.path.join(d6o, lid + ".zip"), lid.encode())
            os.utime(os.path.join(d6o, lid + ".zip"), (T, T))
            libs.append((lid, os.path.join(d6o, lid + ".swf")))
        libs.append(("E", os.path.join(d6o, "E.swf")))  # obj 缺位
        # A 缺失 / B 过期 / C 新鲜 / D 目录残渣 / E obj 缺位+bin 过期
        open(os.path.join(d6b, "B.zip"), "wb").write(b"stale-B")
        os.utime(os.path.join(d6b, "B.zip"), (T - 10, T - 10))
        _selftest_make_zip(os.path.join(d6b, "C.zip"), b"fresh-C")
        os.utime(os.path.join(d6b, "C.zip"), (T + 10, T + 10))
        os.makedirs(os.path.join(d6b, "D.zip"))
        open(os.path.join(d6b, "D.zip", "junk"), "wb").write(b"x")
        open(os.path.join(d6b, "E.zip"), "wb").write(b"stale-E")
        os.utime(os.path.join(d6b, "E.zip"), (T - 10, T - 10))
        c_mtime = os.stat(os.path.join(d6b, "C.zip")).st_mtime
        e_mtime = os.stat(os.path.join(d6b, "E.zip")).st_mtime

        copied, obj_missing, errors = pre_publish_bin_libraries(
            libs, d6o, d6b, jobs=4)
        if (copied, obj_missing, errors) != (3, 1, 0):
            _selftest_fail(f"预发布应 (3,1,0)——缺A+过期B+目录D=3 拷、E 缺位=1，"
                           f"实得 ({copied},{obj_missing},{errors})")
        for lid in ("A", "B", "D"):
            with open(os.path.join(d6b, lid + ".zip"), "rb") as f, \
                    open(os.path.join(d6o, lid + ".zip"), "rb") as g:
                if f.read() != g.read():
                    _selftest_fail(f"{lid} 落位内容 != obj 内容")
            if os.stat(os.path.join(d6b, lid + ".zip")).st_mtime \
                    - os.stat(os.path.join(d6o, lid + ".zip")).st_mtime < 1.0 - 1e-6:
                _selftest_fail(f"{lid} bin mtime 应 ≥ obj+1s")
            if _lime_would_copy(os.path.join(d6o, lid + ".zip"),
                                os.path.join(d6b, lid + ".zip"))[0]:
                _selftest_fail(f"{lid} 落位后 lime 判据应跳过")
        if os.stat(os.path.join(d6b, "C.zip")).st_mtime != c_mtime:
            _selftest_fail("新鲜件 C 不应被动（lime 本来就会跳，少写一件是一件）")
        if os.stat(os.path.join(d6b, "E.zip")).st_mtime != e_mtime:
            _selftest_fail("obj 缺位的 E 不应动 bin（留给 lime 自己的转换路径）")
        if any(_BIN_TMP_RE.search(n) for n in os.listdir(d6b)):
            _selftest_fail("预发布成功路径不应留残骸")
        print("ok: pre_publish 差集四态（缺A/过期B/新鲜C不动/目录D）+ E 缺位跳过，"
              "落位后 lime 判据全跳")

        # —— 7. repair 走原子通道：坏件修复后过三关 + 校验记忆正确登记 ——
        d7o = os.path.join(root, "rp-obj")
        d7b = os.path.join(root, "rp-bin")
        os.makedirs(d7o)
        os.makedirs(d7b)
        _selftest_make_zip(os.path.join(d7o, "R.zip"), b"good-R")
        bad = os.path.join(d7b, "R.zip")
        with open(bad, "wb") as f:
            f.write(b"truncated-not-a-zip")
        state = ValidateState(os.path.join(root, "state.json"))
        roles = []
        orig_copy = _atomic_copy

        def _spy(src_, dst_, role_):
            roles.append(role_)
            return orig_copy(src_, dst_, role_)

        globals()["_atomic_copy"] = _spy
        try:
            failures = repair_bin_libraries(
                [("R", os.path.join(d7o, "R.swf"))], d7o, d7b, state, jobs=4)
        finally:
            globals()["_atomic_copy"] = orig_copy
        if failures:
            _selftest_fail(f"修复应无失败：{failures}")
        if "repair" not in roles:
            _selftest_fail("修复应走 _atomic_copy 原子通道")
        if validate_zip(bad) is not None:
            _selftest_fail("修复后 bin 件应过三关")
        if not state.is_known_good(bad):
            _selftest_fail("修复后应登记校验记忆（三关的记忆簿不盲）")
        print("ok: repair 走原子通道（role=repair）+ 修复后过三关 + 记忆登记")

        # —— 8. ValidateState.save 唯一 tmp 名（#428：--scan 不入锁也 save，
        #    固定 .tmp 名下与 mutating 形并发互踩——一方把另一方写一半的
        #    tmp replace 进最终路径；夹具把「并发方写一半」钉成哨兵）——
        d8 = os.path.join(root, "state-save")
        os.makedirs(d8)
        spath = os.path.join(d8, ".microbuild-state.json")
        zpath = os.path.join(d8, "z.zip")
        _selftest_make_zip(zpath)
        st = ValidateState(spath)
        st.mark_good(zpath, "0" * 40)
        # 固定名 .tmp 预置「并发方写一半的 JSON」——save 后哨兵原样还在 =
        # 写通道不经过共享固定名（pre-fix：open(tmp,"w") 截断哨兵再把它
        # replace 进最终路径，哨兵消失、半内容可达最终面）
        half = b'{"version": 1, "zips": {"z.zip": [1, 2'
        with open(spath + ".tmp", "wb") as f:
            f.write(half)
        st.save()
        if not os.path.exists(spath + ".tmp"):
            _selftest_fail("save 消费了固定名 .tmp——并发方写一半的 tmp 会被"
                           "覆写/搬进最终路径（#428 ①的互踩面还在）")
        with open(spath + ".tmp", "rb") as f:
            if f.read() != half:
                _selftest_fail("固定名 .tmp 的哨兵被改动——save 仍经共享名写")
        # 最终状态件完整落位且新实例可读回（半内容不得进最终路径）
        st2 = ValidateState(spath)
        if not st2.is_known_good(zpath):
            _selftest_fail("save 后状态件应完整可读回（记忆簿丢了）")
        if st2.swf_sha1_of(zpath) != "0" * 40:
            _selftest_fail("save 应保留 swf sha1 锚（touch 复温的正确性锚）")
        after = sorted(os.listdir(d8))
        if after != [".microbuild-state.json", ".microbuild-state.json.tmp",
                     "z.zip"]:
            _selftest_fail(f"save 后目录形状不对（应有且只有状态件+哨兵+zip）："
                           f"{after}")
        print("ok: ValidateState.save 唯一 tmp 名（固定名哨兵不被触碰、"
              "状态件完整落位、sha1 锚存活）")

    print("microbuild self-test 全绿（#407：判据镜像/原子落位/SIGKILL 写中途/"
          "预发布差集/修复通道/命名约定/残骸清场；#428：save 唯一 tmp 名）")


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
    ap.add_argument("--self-test", action="store_true",
                    help="伪树夹具自检（#407 原子落位/SIGKILL 写中途场景；"
                         "#428 save 唯一 tmp 名；"
                         "不动仓库真树、不拿锁、不依赖 neko）")
    args = ap.parse_args()

    # --self-test 在拿锁/解析工程之前早退：夹具全在 tempfile 临时树里跑，
    # 不碰真树、不与在跑的构建抢锁（#407）
    if args.self_test:
        selftest()
        return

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

    # part 临时件清场挪到了 scan/dry-run 早退之后（#407）：清场是写操作，
    # --scan/--dry-run 是不拿锁的纯读形，扫到这里会把并发在跑转换的活
    # part（原子写的进行时）当残骸删掉——白烧一轮转换；残骸只可能由会
    # 写 obj 的 mutating 形产生，mutating 形恒持锁，清场与转换天然互斥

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

    # part 临时件清场（上次被 kill 的残骸；正式路径原子 rename 语义保证
    # part 件永远是可安全丢弃的半成品。--scan/--dry-run 早退后这里只剩
    # mutating 形，恒持锁，不会碰并发在跑转换的活 part——见挪动注释）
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

    # ---- bin/lib 预发布（#407 写面原子化：让构建段对 zip 零写）----
    # 持锁态跑（#359 语义不动）：写的是共享 bin 面。--build-only 也走——
    # 它跳过的是转换差集，不是这步
    pre_start = time.time()
    copied, obj_missing, pre_errors = pre_publish_bin_libraries(
        libraries, obj_dir, bin_dir, args.jobs)
    log(f"bin 预发布：{copied} 件原子落位、obj 缺位跳过 {obj_missing} 件、"
        f"失败 {pre_errors} 件（{time.time() - pre_start:.1f}s）"
        "——lime 复查全跳，构建段对 zip 零写")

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
    # self-test 的慢写子进程走专有旗标、不经 main/argparse（#407 SIGKILL 夹具）
    if len(sys.argv) > 1 and sys.argv[1] == "--self-test-child":
        _selftest_child(sys.argv[2:])
    main()
