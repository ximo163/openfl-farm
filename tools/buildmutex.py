# -*- coding: utf-8 -*-
"""构建互斥锁（issue #359）：microbuild 与扫描门自拉构建的 lockfile 互斥。

为什么需要（lessons 2026-12-23 #322 条一手实证，follow-up #334 立项）：扫描门
scan_dyn_access.sh/scan_cpp_typer.sh 在 debug.hxml 缺席时自拉
`haxelib run openfl build`，与在跑的 microbuild 并发时，两个进程的 lime
内嵌 swf 转换器对同一批 export/html5/obj/libraries/*.zip **非原子**覆写
（microbuild 自己的 convert_one 是 临时件+校验+rename 原子链，lime 内嵌的
不是）——赢家的整 zip 被输家的半 zip 盖掉（实证：size 63015/有效 6 秒后
被覆成 61440/无中央目录，133 件 4K 整数边界截断）。lessons 记的是事后收敛
（校验报告即损坏清单、逐件重转），本工具做事前互斥。同一锁也顺带给
「扫描门 vs 扫描门」「microbuild vs microbuild」两个活进程正常写交叉的
同族腐蚀上闸（#108 死进程遗留写是另一族，不在本锁面内）。

裁决登记（issue 完成标准「双向单向 agent 自决+登记」）：
  * 扫描门只在**自拉构建那一小段**持锁（构建完即放）——它真正写共享面
    的只有 openfl build 这一步；haxe typer 扫描只写各自 /tmp 工作目录，
    不入锁。无竞争时零开销：锁只在 debug.hxml 缺席的分支里出现。
  * microbuild **全程**持锁（转换+构建+修复三段都写 obj/bin 共享面），
    默认等到 1800s（扫描门自拉的冷构建最长也就这个量级）后拒跑并给指引；
    --scan/--dry-run 纯读形**不入锁**（不写 zip 内容，utime 复温/state
    簿记与任何构建读都无冲突面——登记此裁决）。
  * 扫描门默认等 30s（SCAN_BUILD_LOCK_TIMEOUT 可调，0=立即拒跑）后拒跑，
    指引「等 microbuild 收工再跑」——扫描门是 agent 交互式工具，拒跑比
    挂 40 分钟等 microbuild 全量转换更有用。

锁形态：`<repo>/export/html5/.build-mutex`（JSON 一行：pid/starttime/
owner/token/time）。
  * 放仓库 export 树内而不放 /tmp：互斥域是**本检出**的共享构建树——两个
    worktree/检出各有自己的 obj/libraries，不该互相串锁；export/ 与
    *.lock 都在 .gitignore 里，零入库风险。openfl 构建不清 export/html5
    （obj zip 跨构建存活正是 microbuild 缓存命中前提），锁件不会中途蒸发。
  * 陈锁自愈：持锁进程死了（SIGKILL 也含）锁件会留在盘上——判活用
    kill(pid,0) + /proc/<pid>/stat starttime 双重锚（pid 复用防护：
    starttime 不符＝原主已死 pid 被回收）。判定陈锁后 os.replace 原子
    摘尸（改名成功的一方独占回收权），绝不 deadlock。
  * 不用 flock：flock 的 fd 会被子进程继承——构建僵尸进程（lessons
    2026-12-19 实证存在 D 态不死的 run.n process）拿着继承 fd 不放，
    锁比持有者的命还长，恰恰在本仓库实证过的僵尸族上失效。
  * 写入中窗口：O_EXCL 创建与内容写完之间有微秒级空窗——读到空/半
    JSON 的锁件按 mtime 宽限 5s 内按「活着」论（不抢写了一半的锁），
    超宽限按残骸回收。
  * 已知边界（登记）：锁主进程被 SIGKILL 而其构建子进程（lime 内嵌
    转换器族）孤儿化续跑时，锁按陈腐回收、孤儿写不在保护面内——
    该形落在 #108「死进程遗留写」族。#407 起写面本身原子化：obj/libraries
    与 bin/lib 的 zip 落盘全走「临时件 → rename」（microbuild 转换 part、
    bin 预发布/修复、ZipGate converttmp），孤儿化构建树再也产不出半文件
    （缺 obj 时 lime 内嵌转换器的裸转、CI 直接 build 等残余面见 microbuild
    头注台账），质量兜底仍是 microbuild 收尾三关校验的事后收敛。pid 锁
    的防护边界如实记在这里。

用法：
  python3 tools/buildmutex.py acquire [--pid N] [--owner STR] [--timeout SEC]
                                      [--lock PATH]   # 拿到锁：stdout 单行 token
  python3 tools/buildmutex.py release TOKEN [--lock PATH]  # 放锁（幂等，恒退 0）
  python3 tools/buildmutex.py --self-test             # 伪进程夹具三场景+（互斥行为测试）

退出码：acquire 0 拿到 / 3 竞争超时拒跑 / 2 用法环境错；release 恒 0。
Python API（microbuild.py 内用）：acquire()/release()/Locked。
"""
import argparse
import json
import os
import secrets
import shutil
import subprocess
import sys
import tempfile
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# 写入中窗口宽限（秒）：读到解析不出的锁件，mtime 比这个年轻按「正在写入」
# 论（不抢），比这个老按残骸回收。5s 对微秒级的真实写窗是千倍余量。
WRITE_GRACE_SEC = 5.0

STATE_VERSION = 1


def default_lock_path():
    return os.path.join(REPO, "export", "html5", ".build-mutex")


def proc_starttime(pid):
    """/proc/<pid>/stat 的 starttime（field 22）——pid 复用防护锚。
    comm 段可含空格与括号，以最后一个 ) 切。读不到（非 Linux/进程已死）
    返回 None——判活侧保守按活论（宁等不错杀）。"""
    try:
        with open(f"/proc/{pid}/stat") as f:
            data = f.read()
    except OSError:
        return None
    rparen = data.rfind(")")
    if rparen < 0:
        return None
    rest = data[rparen + 2:].split()
    if len(rest) < 20:
        return None
    try:
        return int(rest[19])
    except ValueError:
        return None


def process_alive(pid, starttime):
    """pid 活着且（有 starttime 锚时）还是同一个进程。starttime 读不到
    时保守按活论——错杀活锁（两人同时进临界区）比错等死锁（等超时拒跑）
    代价大得多。"""
    if not isinstance(pid, int) or pid <= 0:
        return False
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    except OSError:
        return True
    if starttime is not None:
        now = proc_starttime(pid)
        if now is not None and now != starttime:
            return False  # pid 已被复用——原主死了
    return True


def _write_payload(lock_path, pid, owner, token):
    payload = json.dumps({
        "version": STATE_VERSION,
        "pid": pid,
        "starttime": proc_starttime(pid),
        "owner": owner,
        "token": token,
        "time": time.time(),
    })
    fd = os.open(lock_path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o644)
    try:
        os.write(fd, payload.encode("utf-8"))
    finally:
        os.close(fd)


def read_lock(lock_path):
    """解析锁件；任何畸形（空件/半 JSON/字段类型不对）返回 None。"""
    try:
        with open(lock_path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return None
    if not isinstance(data, dict):
        return None
    if not isinstance(data.get("pid"), int) or not isinstance(data.get("token"), str):
        return None
    return data


class Locked(Exception):
    """竞争超时拒跑——消息里带 owner/pid/锁龄三要素，指引由调用方补。"""


def _describe(lock_path, info):
    try:
        age = time.time() - os.stat(lock_path).st_mtime
    except OSError:
        age = -1
    if info is not None:
        return (f"持锁方 owner={info.get('owner')!r} pid={info.get('pid')} "
                f"锁龄 {age:.0f}s")
    return f"锁件畸形（写入中窗口或残骸），锁龄 {age:.0f}s"


def acquire(lock_path=None, timeout=30.0, owner="", pid=None, log=None,
            grace=WRITE_GRACE_SEC, poll=0.2):
    """拿锁，成功返回 token（release 凭它验主）。竞争超时抛 Locked。

    pid 参数：CLI 路径必须传**调用方长命进程**的 pid（bash 传 $$）——
    本工具 CLI 自己拿完锁就退出，写自己的 pid 等于没锁（microbuild 是
    库内调用，os.getpid() 即长命进程，不传也行）。
    """
    lock_path = lock_path or default_lock_path()
    pid = os.getpid() if pid is None else pid
    token = secrets.token_hex(8)
    deadline = time.monotonic() + timeout
    try:
        os.makedirs(os.path.dirname(lock_path), exist_ok=True)
    except OSError:
        pass
    next_notice = 0.0
    while True:
        try:
            _write_payload(lock_path, pid, owner, token)
            return token
        except FileExistsError:
            pass
        except OSError as e:
            raise Locked(f"锁件创建环境错：{e}")
        info = read_lock(lock_path)
        if info is not None:
            alive = process_alive(info["pid"], info.get("starttime"))
        else:
            # 畸形件：写入中窗口（年轻）按活论，老件按残骸回收
            try:
                age = time.time() - os.stat(lock_path).st_mtime
            except OSError:
                age = grace + 1
            alive = age < grace
        if not alive:
            # 陈锁回收：os.replace 原子摘尸——改名成功即独占回收权，
            # 失败（别人先摘/原主其实活着又写了一手）回循环重判。
            corpse = lock_path + f".reclaim-{os.getpid()}-{secrets.token_hex(4)}"
            try:
                os.replace(lock_path, corpse)
            except OSError:
                continue
            try:
                os.unlink(corpse)
            except OSError:
                pass
            continue
        if time.monotonic() >= deadline:
            raise Locked(_describe(lock_path, info))
        if log is not None and time.monotonic() >= next_notice:
            log(f"buildmutex: 锁被占用（{_describe(lock_path, info)}），"
                f"等待中（上限 {timeout}s）……")
            next_notice = time.monotonic() + 15.0
        time.sleep(poll)


def release(lock_path, token):
    """放锁：token 验主防误删别人的锁。幂等、全吞错——调用方在退出
    路径上跑，绝不能因为放锁失败把真错误盖掉。"""
    try:
        info = read_lock(lock_path)
        if info is not None and info.get("token") == token:
            os.unlink(lock_path)
    except OSError:
        pass


# ---------- 互斥行为测试（伪进程夹具；issue #359 完成标准 1）----------

def _plant(lock, payload):
    """夹具种锁：伪持锁进程形态的锁件直写——目录先行（正常路径是
    acquire 内 makedirs，夹具绕过 acquire 直接写要自己补）。"""
    os.makedirs(os.path.dirname(lock), exist_ok=True)
    with open(lock, "w", encoding="utf-8") as f:
        f.write(payload)


def _spawn_sleeper():
    return subprocess.Popen(["sleep", "60"])


def _reap(proc):
    proc.kill()
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        pass


def _t1_uncontended(lock):
    """场景零（基线）：无竞争拿到-放-再拿，全程亚秒——无竞争零开销的实证。"""
    t0 = time.monotonic()
    token = acquire(lock, timeout=2.0, owner="selftest")
    info = read_lock(lock)
    assert info is not None and info["pid"] == os.getpid() and info["token"] == token, \
        "锁件内容不是本进程"
    release(lock, token)
    assert not os.path.exists(lock), "release 后锁件还在"
    token2 = acquire(lock, timeout=2.0, owner="selftest")
    release(lock, token2)
    elapsed = time.monotonic() - t0
    assert elapsed < 1.0, f"无竞争拿放两轮 {elapsed:.2f}s——零开销不成立"
    return f"两轮拿放 {elapsed * 1000:.0f}ms，内容/验主/清理全对"


def _t2_contention_refused(lock):
    """场景一（拒跑）：活进程持锁——竞争者超时拒跑，锁件不被偷。"""
    holder = _spawn_sleeper()
    try:
        payload = json.dumps({
            "version": STATE_VERSION, "pid": holder.pid,
            "starttime": proc_starttime(holder.pid),
            "owner": "fake-microbuild", "token": "held", "time": time.time(),
        })
        _plant(lock, payload)
        t0 = time.monotonic()
        try:
            acquire(lock, timeout=1.2, owner="selftest-contender")
        except Locked as e:
            elapsed = time.monotonic() - t0
            assert elapsed >= 1.2, f"等了 {elapsed:.2f}s 不到超时上限就拒——提前放弃"
            assert "fake-microbuild" in str(e) and str(holder.pid) in str(e), \
                f"拒跑消息缺 owner/pid 指引要素：{e}"
        else:
            raise AssertionError("活锁竞争下竟然拿到了锁——互斥失效")
        info = read_lock(lock)
        assert info is not None and info["token"] == "held", \
            "竞争者把活锁偷了——锁件内容被换"
        return f"等满 1.2s 超时拒跑，消息带 owner/pid，锁件原样"
    finally:
        _reap(holder)


def _t3_stale_reclaim(lock):
    """场景二（陈锁回收）：持锁进程已死——锁件被原子摘尸，后来者立即拿到。"""
    dead = _spawn_sleeper()
    dead_starttime = proc_starttime(dead.pid)
    _reap(dead)  # kill+wait：进程确死，pid 留在盘上的是陈锁
    payload = json.dumps({
        "version": STATE_VERSION, "pid": dead.pid,
        "starttime": dead_starttime,
        "owner": "fake-dead-microbuild", "token": "corpse", "time": time.time(),
    })
    _plant(lock, payload)
    t0 = time.monotonic()
    token = acquire(lock, timeout=3.0, owner="selftest-reclaimer")
    elapsed = time.monotonic() - t0
    info = read_lock(lock)
    assert info is not None and info["token"] == token and info["pid"] == os.getpid(), \
        "陈锁回收后锁件不是新主的"
    release(lock, token)
    assert not os.path.exists(lock) or read_lock(lock) is None or \
        read_lock(lock).get("token") != "corpse", "陈锁尸体残留"
    assert not os.path.exists(lock), "release 后锁件还在"
    assert elapsed < 1.0, f"陈锁回收耗时 {elapsed:.2f}s——该是一次摘尸即拿"
    return f"死进程锁 {elapsed * 1000:.0f}ms 内回收并换主，不 deadlock"


def _t4_pid_reuse(lock):
    """场景二补（pid 复用防护）：pid 活着但 starttime 不符——记录的进程
    已死、pid 被复用——按陈锁回收，不把无关活进程当锁主死等。"""
    holder = _spawn_sleeper()
    try:
        real_start = proc_starttime(holder.pid)
        payload = json.dumps({
            "version": STATE_VERSION, "pid": holder.pid,
            "starttime": (real_start or 1000) + 999999,  # 锚不符＝原主已死
            "owner": "fake-reused", "token": "reused", "time": time.time(),
        })
        _plant(lock, payload)
        t0 = time.monotonic()
        token = acquire(lock, timeout=3.0, owner="selftest-reuse")
        elapsed = time.monotonic() - t0
        release(lock, token)
        assert elapsed < 1.0, f"pid 复用锁 {elapsed:.2f}s 才放——把复用者当活锁主死等了"
        return f"starttime 锚不符按陈锁 {elapsed * 1000:.0f}ms 回收"
    finally:
        _reap(holder)


def _t5_write_grace(lock):
    """畸形件两态：新鲜空件＝写入中窗口（不抢，超时拒跑）；老空件＝残骸
    （回收）。5s 宽限两側都要对。"""
    _plant(lock, "")  # O_EXCL 创建后、payload 写完前的被撞见形态
    t0 = time.monotonic()
    try:
        acquire(lock, timeout=1.0, owner="selftest-grace")
    except Locked:
        pass
    else:
        raise AssertionError("新鲜空件被抢——写入中窗口防护失效")
    assert time.monotonic() - t0 >= 1.0, "新鲜空件没等满超时就拒"
    # 老件：mtime 拨回 10s 前——残骸，回收
    old = time.time() - 10
    os.utime(lock, (old, old))
    t0 = time.monotonic()
    token = acquire(lock, timeout=3.0, owner="selftest-grace")
    release(lock, token)
    assert time.monotonic() - t0 < 1.0, "老空件残骸没立即回收"
    return "新鲜空件等满拒跑（写入中窗口不抢），老空件立即回收"


def _t6_token_release(lock):
    """release 验主：错 token 不动锁，对 token 才放。"""
    token = acquire(lock, timeout=2.0, owner="selftest-token")
    release(lock, "wrong-token")
    assert os.path.exists(lock), "错 token 把锁放了——验主失效"
    release(lock, token)
    assert not os.path.exists(lock), "对 token 没放掉锁"
    release(lock, token)  # 幂等：再放一次不炸
    return "错 token 不动锁/对 token 放锁/幂等重放不炸"


def _t7_cli_surface(lock):
    """CLI 面（扫描门实际调用形态）：acquire 拿锁 stdout 单行 token；
    活锁竞争退 3；release 恒退 0。"""
    holder = _spawn_sleeper()
    try:
        # 活锁（伪持锁进程：写入 holder 的 pid，锁主是 sleeper 不是本进程）
        env = dict(os.environ)
        r1 = subprocess.run(
            [sys.executable, os.path.join(REPO, "tools", "buildmutex.py"),
             "acquire", "--pid", str(holder.pid), "--owner", "fake-cli-microbuild",
             "--timeout", "2", "--lock", lock],
            capture_output=True, text=True, timeout=30, env=env)
        assert r1.returncode == 0, f"CLI acquire 无竞争退 {r1.returncode}：{r1.stderr}"
        token = r1.stdout.strip()
        assert len(token) == 16 and "\n" not in token, f"token 形状不对：{token!r}"
        # 竞争者：同一个锁再 acquire——holder 活着，必须退 3 且 stderr 带 owner
        r2 = subprocess.run(
            [sys.executable, os.path.join(REPO, "tools", "buildmutex.py"),
             "acquire", "--pid", str(os.getpid()), "--owner", "cli-contender",
             "--timeout", "1", "--lock", lock],
            capture_output=True, text=True, timeout=30, env=env)
        assert r2.returncode == 3, f"CLI 活锁竞争退 {r2.returncode}（应 3）：{r2.stderr}"
        assert "fake-cli-microbuild" in r2.stderr, f"CLI 拒跑消息缺 owner：{r2.stderr}"
        # release：对 token 退 0 且锁消失；错 token 也退 0（幂等）但锁不动
        subprocess.run(
            [sys.executable, os.path.join(REPO, "tools", "buildmutex.py"),
             "release", "wrong", "--lock", lock],
            capture_output=True, timeout=30, env=env)
        assert os.path.exists(lock), "CLI 错 token 把锁放了"
        r3 = subprocess.run(
            [sys.executable, os.path.join(REPO, "tools", "buildmutex.py"),
             "release", token, "--lock", lock],
            capture_output=True, timeout=30, env=env)
        assert r3.returncode == 0 and not os.path.exists(lock), \
            f"CLI release 退 {r3.returncode} 锁在={os.path.exists(lock)}"
        return "CLI acquire/竞争退3/release 验主全对"
    finally:
        _reap(holder)
        try:
            os.unlink(lock)
        except OSError:
            pass


def self_test():
    tests = [
        ("无竞争零开销", _t1_uncontended),
        ("竞争拒跑", _t2_contention_refused),
        ("陈锁回收", _t3_stale_reclaim),
        ("pid复用防护", _t4_pid_reuse),
        ("写入中窗口", _t5_write_grace),
        ("release验主", _t6_token_release),
        ("CLI表面", _t7_cli_surface),
    ]
    fails = 0
    for name, fn in tests:
        tmpdir = tempfile.mkdtemp(prefix="buildmutex-selftest-")
        lock = os.path.join(tmpdir, "export", "html5", ".build-mutex")
        try:
            detail = fn(lock)
            print(f"  PASS [{name}] {detail}")
        except Exception as e:
            fails += 1
            print(f"  FAIL [{name}] {e}", file=sys.stderr)
        finally:
            shutil.rmtree(tmpdir, ignore_errors=True)
    if fails:
        print(f"buildmutex: 自检红——{fails}/{len(tests)} 场景挂", file=sys.stderr)
        return 1
    print(f"buildmutex: 自检绿——{len(tests)} 场景全过"
          "（无竞争零开销/竞争拒跑/陈锁回收+pid复用/写入中窗口/验主/CLI）")
    return 0


# ---------- CLI ----------

def main():
    ap = argparse.ArgumentParser(
        prog="buildmutex.py",
        description="构建互斥锁（microbuild × 扫描门自拉构建，issue #359）")
    ap.add_argument("cmd", nargs="?", choices=["acquire", "release"])
    ap.add_argument("token", nargs="?", default=None)
    ap.add_argument("--pid", type=int, default=None,
                    help="锁主进程 pid——bash 调用方必须传 $$（本 CLI 拿完就退，"
                         "写自己的 pid 等于没锁）")
    ap.add_argument("--owner", default="", help="持锁方描述（拒跑指引用）")
    ap.add_argument("--timeout", type=float, default=30.0,
                    help="竞争等待上限秒数（默认 30；0=立即拒跑）")
    ap.add_argument("--lock", default=None, help="锁件路径覆写（默认 export/html5/.build-mutex）")
    ap.add_argument("--self-test", action="store_true",
                    help="互斥行为测试（伪进程夹具驱动锁竞争三场景+）")
    args = ap.parse_args()

    if args.self_test:
        sys.exit(self_test())

    lock_path = args.lock or default_lock_path()

    def wait_log(msg):
        print(msg, file=sys.stderr, flush=True)

    if args.cmd == "acquire":
        try:
            token = acquire(lock_path, timeout=args.timeout,
                            owner=args.owner or f"pid-{args.pid or os.getpid()}",
                            pid=args.pid, log=wait_log)
        except Locked as e:
            print(f"buildmutex: 竞争超时拒跑——{e}", file=sys.stderr)
            sys.exit(3)
        print(token)
        sys.exit(0)
    if args.cmd == "release":
        if not args.token:
            print("buildmutex: release 缺 token 参数", file=sys.stderr)
            sys.exit(2)
        release(lock_path, args.token)
        sys.exit(0)
    ap.print_help(sys.stderr)
    sys.exit(2)


if __name__ == "__main__":
    main()
