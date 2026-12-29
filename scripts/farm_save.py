"""Changes the test account of the farm backend on this runner, so that a test does not stop for want of gold.
Usage: python3 scripts/farm_save.py show
       python3 scripts/farm_save.py set gold=200000 yuanbao=500 level=10     any of them; the game restarts
       python3 scripts/farm_save.py set almost_level=6     a little experience short of level 6
       python3 scripts/farm_save.py set guide=0            the first-run guide and its tasks are over
       python3 scripts/farm_save.py set history=1          an account in use for months: harvest records, fruit, seeds, visits, messages
       python3 scripts/farm_save.py reset                  the save every run starts from: ripe crops, level 0, no gold
       python3 scripts/farm_save.py restart                only closes and opens the game again
Only the throw-away database that ci/legacy-backend-up.sh starts on this machine is ever touched."""
import json, os, re, subprocess, sys, time
from pathlib import Path

SNAPSHOT = Path(__file__).resolve().parent.parent / "legacy/snapshot/initialized.sql"
PASSWORD = "farm_ci_only"   # ci/legacy-backend-up.sh sets it, for this throw-away database only
TABLES = ("uchome_qqfarm_user", "uchome_qqfarm_nc", "uchome_qqfarm_mc")
LIMITS = {"gold": 100_000_000, "yuanbao": 1_000_000, "level": 60, "almost_level": 60, "guide": 0, "history": 1}


def needed(level):
    """Experience at which a level starts: qf_toExp in the backend's common.func.php."""
    return 100 * (level * level + level)


def history():
    """What months of play leave behind, in the backend's own form (nc/mod: farmlandstatus_harvest, chat_sendchat, feeds_select)."""
    crops = [2, 40, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]
    records = [{"cId": c, "harvestNumber": 100000 if c == 2 else 16 * c, "scroungeNumber": 3 * c % 17} for c in crops]
    amounts = {str(c): 999 if c == 2 else 1 + c % 7 for c in crops}
    out = [f"UPDATE uchome_qqfarm_nc SET repertory='{json.dumps(records)}', fruit='{json.dumps(amounts)}', package='{json.dumps(amounts)}' WHERE uid=1;",
           "DELETE FROM uchome_qqfarm_nclogs WHERE uid=1;", "DELETE FROM uchome_qqfarm_message WHERE toid=1;"]
    for i in range(40):   # 1 stole, 2 helped, 3 pests, 4 caught by the dog, 5 weeds
        kind = 1 + i % 5
        counts = {1: "2:3;4:1", 2: "1:2:3"}.get(kind, "")
        out.append("INSERT INTO uchome_qqfarm_nclogs (uid,type,count,fromid,time,cropid,isread,counts,money) "
                   f"VALUES (1,{kind},{5 + i},1,UNIX_TIMESTAMP()-{i * 7200},2,0,'{counts}','');")
    for i, text in enumerate(["来偷菜啦", "谢谢帮我浇水！", "Hello 123", "很长的留言" * 12, "记得收菜", "哈哈哈"] * 2):
        out.append("INSERT INTO uchome_qqfarm_message (toid,toname,fromid,fromname,msg,time,isreply,isread) "
                   f"VALUES (1,'admin',{1 + i % 2},'邻居{i}','{text}',UNIX_TIMESTAMP()-{i * 90000},{i % 2},0);")
    return out


def statements(asked):
    """SQL for {name: value}. `levelup` is where the backend next opens the level-up window (nc/plus/levelup.php)."""
    out = []
    if "gold" in asked:
        out.append(f"UPDATE uchome_qqfarm_user SET money={asked['gold']} WHERE uid=1;")
    if "yuanbao" in asked:
        out.append(f"UPDATE uchome_qqfarm_user SET yb={asked['yuanbao']} WHERE uid=1;")
    if "guide" in asked:   # user_run.php sends the guide at 0 and a task below 12
        out.append("UPDATE uchome_qqfarm_nc SET taskid=12 WHERE uid=1;")
    if asked.get("history"):
        out += history()
    if "almost_level" in asked:
        exp, up = needed(asked["almost_level"]) - 1, needed(asked["almost_level"])
    elif "level" in asked:
        exp, up = needed(asked["level"]), needed(asked["level"] + 1)
    else:
        return out
    return out + [f"UPDATE uchome_qqfarm_nc SET exp={exp}, levelup={min(up, 93001)} WHERE uid=1;"]


def parse(words):
    asked = {}
    for w in words:
        m = re.fullmatch(r"([a-z_]+)=(\d{1,9})", w)
        if not m or m[1] not in LIMITS or int(m[2]) > LIMITS[m[1]]:
            sys.exit(f"cannot set {w!r}: use " + ", ".join(f"{k}=0..{v}" for k, v in LIMITS.items()))
        asked[m[1]] = int(m[2])
    if not asked or {"level", "almost_level"} <= set(asked) or asked.get("almost_level") == 0:
        sys.exit(__doc__)
    return asked


def saved_rows():
    """The rows of the test account in the snapshot, as statements that put them back."""
    out = []
    for line in SNAPSHOT.read_text(encoding="utf-8", errors="surrogateescape").splitlines():
        m = re.match(r"INSERT INTO `(\w+)` VALUES", line)
        if m and m[1] in TABLES:
            out.append("REPLACE" + line[len("INSERT"):])
    if len(out) != len(TABLES):
        sys.exit("the snapshot does not hold the test account as expected")
    return out


def sql(text):
    db = subprocess.run(["docker", "ps", "-q", "--filter", "ancestor=mysql:5.5"], capture_output=True, text=True, timeout=30).stdout.split()
    if len(db) != 1:
        sys.exit("the backend's database is not running on this machine")
    r = subprocess.run(["docker", "exec", "-i", "-e", f"MYSQL_PWD={PASSWORD}", db[0], "mysql", "-uroot", "-N", "--default-character-set=utf8", "qqfarm"],
                       input=text.encode("utf-8", "surrogateescape"), capture_output=True, timeout=60)
    if r.returncode:
        sys.exit("database: " + r.stderr.decode("utf-8", "replace")[:300])
    return r.stdout.decode("utf-8", "replace").strip()


def show():
    gold, yb, exp = sql("SELECT u.money, u.yb, n.exp FROM uchome_qqfarm_user u JOIN uchome_qqfarm_nc n ON n.uid=u.uid WHERE u.uid=1;").split("\t")
    level = max(n for n in range(200) if needed(n) <= int(exp))
    print(f"in the database: gold={gold} yuanbao={yb} level={level} experience={exp}")


def restart():
    app = os.environ.get("APP_ID", "com.qfarm.openflfarm")
    if not re.fullmatch(r"[A-Za-z0-9._]+", app):
        sys.exit("bad APP_ID")
    notes = os.environ.get("ECR_ACTION_LOG")
    if notes:   # an agent is testing: what its taps hit goes to the one who checks its report
        sys.path.insert(0, str(Path(__file__).resolve().parent / "android"))
        import farm_log
        farm_log.keep(app, Path(notes).parent / "taps.log")
    subprocess.run(["adb", "shell", "am", "force-stop", app], timeout=60)
    time.sleep(1)
    subprocess.run(["adb", "shell", "monkey", "-p", app, "-c", "android.intent.category.LAUNCHER", "1"], capture_output=True, timeout=60)
    print("the game was closed and opened again: wait for it to load, then take a screenshot")


def main(argv=None):
    args = sys.argv[1:] if argv is None else argv
    if args == ["show"]:
        return show()
    if args == ["restart"]:
        return restart()
    if args == ["reset"]:
        sql("\n".join(saved_rows() + ["DELETE FROM uchome_qqfarm_nclogs WHERE uid=1;", "DELETE FROM uchome_qqfarm_message WHERE toid=1;"]))
    elif len(args) > 1 and args[0] == "set":
        sql("\n".join(statements(parse(args[1:]))))
    else:
        sys.exit(__doc__)
    show()
    restart()


if __name__ == "__main__":
    main()
