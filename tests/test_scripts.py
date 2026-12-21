"""The scripts that run with nobody watching: drain.py (Drain inbox Action), watch.py (Watch
upload Action), review.py (the load review and the picker) and represcribe.py (the nightly
routine's checks).

Each test copies the repo's scripts and data into a temporary folder with its own git repo
and runs the real scripts there, as the Actions do, so nothing in this checkout changes.

    pip install pytest
    python3 -m pytest -q
"""

import datetime as dt
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parent.parent
FILES = [".gitignore", "log.md", "plan.md", "rx.json", "state.json", "docs/represcribe-prompt.md",
         "data/health.json"]


def run(cwd, *args, ok=True):
    r = subprocess.run([sys.executable, *args], cwd=cwd, capture_output=True, text=True)
    if ok:
        assert r.returncode == 0, f"{args} failed:\n{r.stdout}\n{r.stderr}"
    return r


def git(cwd, *args):
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout


@pytest.fixture
def repo(tmp_path):
    for p in REPO.glob("*.py"):
        shutil.copy(p, tmp_path)
    for f in FILES:
        (tmp_path / f).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(REPO / f, tmp_path / f)
    if (REPO / "data" / "hr").is_dir():
        shutil.copytree(REPO / "data" / "hr", tmp_path / "data" / "hr")
    (tmp_path / "inbox").mkdir()
    git(tmp_path, "init", "-q")
    git(tmp_path, "-c", "user.name=t", "-c", "user.email=t@t", "add", "-A")
    git(tmp_path, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "start")
    return tmp_path


def commit(repo, msg="step"):
    git(repo, "-c", "user.name=t", "-c", "user.email=t@t", "add", "-A")
    git(repo, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", msg)


def inbox(repo, name, data):
    (repo / "inbox" / name).write_text(json.dumps(data), encoding="utf-8")


def rx(repo):
    return json.loads((repo / "rx.json").read_text(encoding="utf-8"))


def state(repo):
    return json.loads((repo / "state.json").read_text(encoding="utf-8"))


def next_date(after, weekday):
    """The first date after `after` (YYYY-MM-DD) on `weekday` (Mon=0), so a new session is
    always newer than anything in the copied log."""
    d = dt.date.fromisoformat(after) + dt.timedelta(days=1)
    while d.weekday() != weekday:
        d += dt.timedelta(days=1)
    return d.isoformat()


def newest_log_date(repo):
    return max(re.findall(r"^## (\d{4}-\d{2}-\d{2}) ·", (repo / "log.md").read_text(encoding="utf-8"), re.M))


def upper_a(date):
    """An Upper A as the page's collectData() saves it."""
    return {
        "date": date, "session": "Upper A", "session_id": "upper_a",
        "exercises": [
            {"name": "Incline Bench Press (Barbell)", "weight": 72.5, "sets": [
                {"weight": 50, "reps": 10, "warmup": True},
                {"weight": 72.5, "reps": 8}, {"weight": 72.5, "reps": 7}, {"weight": 72.5, "reps": 6},
                {"weight": 50, "reps": 10}]},
            {"name": "Pull Up", "weight": 0, "bodyweight": True, "sets": [
                {"weight": 11, "reps": 8}, {"weight": 11, "reps": 7}, {"weight": 0, "reps": 6}]},
            {"name": "Chest Fly", "weight": 67.5, "sets": [{"weight": 67.5, "reps": 12}] * 3},
            {"name": "Plank", "weight": 0, "bodyweight": True, "sets": [{"duration": 60}, {"duration": 45}]},
        ],
        "notes": "felt good",
        "extra": "push-ups 20, 15",
    }


# --- drain.py --------------------------------------------------------------------------

def test_drain_empty_inbox(repo):
    r = run(repo, "drain.py")
    assert "Inbox empty" in r.stdout
    assert git(repo, "status", "--porcelain") == ""


def test_drain_lift_session(repo):
    date = next_date(newest_log_date(repo), 0)
    inbox(repo, f"{date}-upper-a.json", upper_a(date))
    r = run(repo, "drain.py")
    assert f"Commit subject: log: {date} Upper A" in r.stdout

    log = (repo / "log.md").read_text(encoding="utf-8")
    block = f"""## {date} · Mon · Upper A
felt good
- Incline Bench Press (Barbell) — 50kg × 10 (warm-up), 72.5kg × 8, 7, 6, 50kg × 10
- Pull Up — +11kg × 8, 7, bodyweight × 6
- Chest Fly — 67.5kg × 12, 12, 12
- Plank — 1:00, 0:45
- Extra: push-ups 20, 15""".replace("felt good", "note: felt good")
    assert block in log
    # New entries go above the baseline comment at the foot of the log, never below it.
    assert log.index(block) < log.index("<!-- Baseline at handover")

    s = state(repo)
    assert s["last_session"]["date"] == date and s["last_session"]["type"] == "upper_a"
    assert s["last_done"]["upper_a"] == date
    assert s["next_session"]["type"] in {"upper_b", "upper_c", "lower"}
    assert "Pull-up: top set 8, total 21" in s["flags"]
    # Prescriptions are copied from rx.json, untouched by a drain.
    assert s["rx_after"] == rx(repo)["after"]
    assert [e["name"] for e in s["slots"]["upper_a"]] == [e["name"] for e in rx(repo)["sessions"]["upper_a"]["exercises"]]
    assert git(repo, "status", "--porcelain", "rx.json", "plan.md") == ""


def test_drain_writes_supersets(repo):
    """The page's supersets (2026-12-21) go into the log as one line each, under the note,
    and the exercise lines stay as they were, so every parser still reads them."""
    date = next_date(newest_log_date(repo), 0)
    data = upper_a(date)
    data["exercises"].insert(3, {"name": "Reverse Fly (Machine)", "weight": 47.5,
                                 "sets": [{"weight": 47.5, "reps": 12}] * 3})
    data["exercises"][2]["supersetGroup"] = 1
    data["exercises"][3]["supersetGroup"] = 1
    data["exercises"][4]["supersetGroup"] = 2   # a superset of one: nothing to write
    inbox(repo, f"{date}-upper-a.json", data)
    r = run(repo, "drain.py")
    assert "Superset: Chest Fly + Reverse Fly (Machine)" in r.stdout

    log = (repo / "log.md").read_text(encoding="utf-8")
    assert f"""## {date} · Mon · Upper A
note: felt good
superset: Chest Fly + Reverse Fly (Machine)
- Incline Bench Press (Barbell) — 50kg × 10 (warm-up), 72.5kg × 8, 7, 6, 50kg × 10""" in log
    assert "- Chest Fly — 67.5kg × 12, 12, 12\n- Reverse Fly (Machine) — 47.5kg × 12, 12, 12\n" in log
    assert state(repo)["last_session"]["supersets"] == [["Chest Fly", "Reverse Fly (Machine)"]]
    # The load review still reads all five exercises of the session.
    sys.path.insert(0, str(repo))
    try:
        import review as rv
        entry = [e for e in rv.parse_log(log) if e["date"] == date][0]
    finally:
        sys.path.remove(str(repo))
        sys.modules.pop("review", None)
    assert len(entry["exs"]) == 5


def test_state_json_review_comes_last(repo):
    """CLAUDE.md's logging mode reads state.json down to its `review` key: everything a logging
    session needs has to sit above it."""
    date = next_date(newest_log_date(repo), 0)
    inbox(repo, f"{date}-upper-a.json", upper_a(date))
    run(repo, "drain.py")
    text = (repo / "state.json").read_text(encoding="utf-8")
    top = text[:text.index('"review"')]
    for key in ('"last_session"', '"next_session"', '"slots"', '"rx_after"', '"flags"', '"last_done"'):
        assert key in top
    assert list(state(repo))[-1] == "review"


def test_drain_resave_replaces_not_duplicates(repo):
    """The page re-saves a session to correct it: one entry, the corrected one."""
    date = next_date(newest_log_date(repo), 0)
    inbox(repo, f"{date}-upper-a.json", upper_a(date))
    run(repo, "drain.py")
    fixed = upper_a(date)
    fixed["exercises"][2]["sets"] = [{"weight": 67.5, "reps": 12}, {"weight": 67.5, "reps": 11}]
    inbox(repo, f"{date}-upper-a.json", fixed)
    r = run(repo, "drain.py")
    assert "replaced" in r.stdout
    log = (repo / "log.md").read_text(encoding="utf-8")
    assert log.count(f"## {date} · Mon · Upper A") == 1
    assert "- Chest Fly — 67.5kg × 12, 11" in log


def test_drain_football_sits_beside_the_lifts(repo):
    before = state(repo)["last_session"]
    date = next_date(newest_log_date(repo), 1)
    inbox(repo, f"{date}-football.json", {
        "date": date, "session": "Football", "session_id": "football", "exercises": [],
        "football": {"played": True, "format": "7-a-side", "venue": "Shelton College",
                     "minutes": 80, "effort": 7, "load": 560}})
    run(repo, "drain.py")
    log = (repo / "log.md").read_text(encoding="utf-8")
    assert f"## {date} · Tue · Football\neffort: 7/10 | 80 min | load: 560 | 7-a-side, Shelton College" in log
    s = state(repo)
    assert s["last_session"] == before          # never the session re-prescription works from
    assert s["last_football"]["effort"] == 7


def test_drain_own_workout_is_not_a_programme_session(repo):
    before = state(repo)["last_session"]
    date = next_date(newest_log_date(repo), 2)
    inbox(repo, f"{date}-own.json", {
        "date": date, "session": "Own: Gym with Sam", "session_id": "own",
        "own": {"name": "Gym with Sam", "minutes": 50, "effort": 6, "load": 300},
        "exercises": [{"name": "Leg Press", "weight": 100, "sets": [{"weight": 100, "reps": 10}] * 2}]})
    run(repo, "drain.py")
    log = (repo / "log.md").read_text(encoding="utf-8")
    assert f"## {date} · Wed · Own: Gym with Sam\n50 min | effort: 6/10 | load: 300\n- Leg Press — 100kg × 10, 10" in log
    s = state(repo)
    assert s["last_session"] == before
    assert s["last_own"]["name"] == "Gym with Sam"


# --- review.py -------------------------------------------------------------------------

def test_review_covers_every_slot(repo):
    out = run(repo, "review.py").stdout
    for s in rx(repo)["sessions"].values():
        assert s["name"] in out
        for e in s["exercises"]:
            assert e["name"] in out, f"{s['name']}: {e['name']} missing from the review"


def test_review_next_names_a_lift(repo):
    out = run(repo, "review.py", "--next").stdout
    assert re.match(r"Next: (Upper A|Upper B|Upper C|Lower) on \d{4}-\d{2}-\d{2}", out)


def test_picker_takes_the_missed_session(repo):
    """plan.md, "When life interferes": a missed Monday makes Thursday Upper A."""
    sys.path.insert(0, str(repo))
    try:
        import review
        done = {"upper_a": "2026-12-07", "upper_b": "2026-12-10", "upper_c": "2026-12-12", "lower": "2026-12-13"}
        thursday = dt.date(2026, 12, 17)
        assert review.pick_next(thursday, done) == ("upper_a", "2026-12-17")   # after a missed Monday
        done["upper_a"] = "2026-12-14"
        assert review.pick_next(thursday, done) == ("upper_b", "2026-12-17")   # an ordinary Thursday
    finally:
        sys.path.remove(str(repo))
        sys.modules.pop("review", None)


# --- represcribe.py --------------------------------------------------------------------

def drained(repo):
    """A new Upper A drained and committed, as the Drain inbox Action leaves it."""
    date = next_date(newest_log_date(repo), 0)
    inbox(repo, f"{date}-upper-a.json", upper_a(date))
    run(repo, "drain.py")
    (repo / "inbox" / f"{date}-upper-a.json").unlink()
    commit(repo, "drain")
    return f"{date} Upper A"


def represcribed(repo, latest, **change):
    """What the routine's edit does at the least: RX.after moves, every slot has a call."""
    r = rx(repo)
    r["after"], r["asof"] = latest, latest[:10]
    for s in r["sessions"].values():
        for e in s["exercises"]:
            e.setdefault("call", "test: hold")
    for k, v in change.items():
        r[k] = v
    (repo / "rx.json").write_text(json.dumps(r, ensure_ascii=False, indent=1), encoding="utf-8")
    return r


def caught_up(repo):
    """RX.after on the newest lift in the copied log, as after a night's re-prescription.
    The live repo is behind from a save until 22:00, and so is its copy."""
    log = (repo / "log.md").read_text(encoding="utf-8")
    lifts = [h for h in re.findall(r"^## (\d{4}-\d{2}-\d{2}) · \w+ · (.+?)\s*$", log, re.M)
             if h[1] != "Football" and not h[1].startswith("Own:")]
    r = rx(repo)
    r["after"] = " ".join(lifts[-1])
    (repo / "rx.json").write_text(json.dumps(r, indent=2, ensure_ascii=False), encoding="utf-8")


def test_pending_after_a_drain(repo):
    caught_up(repo)
    assert "pending=false" in run(repo, "represcribe.py", "pending").stdout
    drained(repo)
    assert "pending=true" in run(repo, "represcribe.py", "pending").stdout


def test_prompt_fills_every_field(repo):
    latest = drained(repo)
    out = run(repo, "represcribe.py", "prompt").stdout
    assert "{{" not in out
    assert latest in out


def test_finish_accepts_a_clean_represcription(repo):
    latest = drained(repo)
    represcribed(repo, latest)
    r = run(repo, "represcribe.py", "finish")
    assert f"rx: re-prescribe after {latest}" in r.stdout
    assert state(repo)["rx_after"] == latest
    assert "pending=false" in run(repo, "represcribe.py", "pending").stdout


def test_finish_rejects_a_wrong_after(repo):
    drained(repo)
    represcribed(repo, "2000-01-01 Upper A")
    r = run(repo, "represcribe.py", "finish", ok=False)
    assert r.returncode == 1 and "RX.after" in r.stderr


def test_finish_rejects_an_anchor_change(repo):
    latest = drained(repo)
    r = represcribed(repo, latest)
    anchor = next(e for e in r["sessions"]["upper_a"]["exercises"] if e.get("type") == "anchor")
    anchor["name"] = "Bench Press (Barbell)"
    (repo / "rx.json").write_text(json.dumps(r), encoding="utf-8")
    out = run(repo, "represcribe.py", "finish", ok=False)
    assert out.returncode == 1 and "anchor" in out.stderr


def test_finish_rejects_a_removed_log_line(repo):
    latest = drained(repo)
    represcribed(repo, latest)
    log = (repo / "log.md").read_text(encoding="utf-8").replace("- Chest Fly — 67.5kg × 12, 12, 12\n", "", 1)
    (repo / "log.md").write_text(log, encoding="utf-8")
    out = run(repo, "represcribe.py", "finish", ok=False)
    assert out.returncode == 1 and "removed from log.md" in out.stderr


def test_finish_rejects_other_files(repo):
    latest = drained(repo)
    represcribed(repo, latest)
    with open(repo / "docs" / "represcribe-prompt.md", "a", encoding="utf-8") as f:
        f.write("changed\n")
    out = run(repo, "represcribe.py", "finish", ok=False)
    assert out.returncode == 1 and "represcribe-prompt.md" in out.stderr


def test_finish_rejects_a_flat_slot_without_a_call(repo):
    latest = drained(repo)
    r = represcribed(repo, latest)
    flat = json.loads(run(repo, "-c", "import json, review; print(json.dumps(review.review(review.read_log(), "
                                     "json.load(open('rx.json')))))").stdout)
    rows = [(sid, row["slot"]) for sid, rs in flat.items() for row in rs if row["status"] == "flat"]
    if not rows:
        pytest.skip("no flat slot in the log as it stands")
    sid, slot = rows[0]
    r["sessions"][sid]["exercises"][slot - 1]["call"] = ""
    (repo / "rx.json").write_text(json.dumps(r), encoding="utf-8")
    out = run(repo, "represcribe.py", "finish", ok=False)
    assert out.returncode == 1 and "no `call`" in out.stderr


# --- watch.py --------------------------------------------------------------------------

def upload(start, minutes, bpm=128):
    """A shortcut upload: sparse readings through the day, then a workout's dense ones."""
    hr, times = [], []
    t = start - dt.timedelta(hours=3)
    while t < start:                                  # one every 5 minutes: not a workout
        hr.append(70); times.append(t); t += dt.timedelta(minutes=5)
    t = start
    k = 0
    while t < start + dt.timedelta(minutes=minutes):  # one every 5 s: a workout
        hr.append(bpm + (k % 20) - 10); times.append(t); t += dt.timedelta(seconds=5); k += 1
    lines = ["matchday-watch 1", f"sent: {(t + dt.timedelta(minutes=5)).isoformat()}", "hr:"]
    lines += [str(b) for b in hr] + ["times:"] + [x.isoformat() for x in times]
    return "\n".join(lines) + "\n"


def test_watch_upload_becomes_a_workout(repo):
    sgt = dt.timezone(dt.timedelta(hours=8))
    start = dt.datetime(2030, 1, 7, 19, 0, tzinfo=sgt)   # after anything in the copied data
    (repo / "inbox" / "watch-2030-01-07.txt").write_text(upload(start, 45), encoding="utf-8")
    run(repo, "watch.py")
    assert not (repo / "inbox" / "watch-2030-01-07.txt").exists()
    health = json.loads((repo / "data" / "health.json").read_text(encoding="utf-8"))
    mine = [w for w in health["workouts"] if w["date"] == "2030-01-07"]
    assert len(mine) == 1 and mine[0]["via"] == "shortcut" and mine[0]["start"] == "19:00"
    assert 40 <= mine[0]["min"] <= 46 and mine[0]["hr"]["max"] >= 130
    assert (repo / "data" / "hr" / "2030-01.json").exists()


def test_watch_upload_it_cannot_read_stays_and_fails(repo):
    bad = repo / "inbox" / "watch-bad.txt"
    bad.write_text("not an upload\n", encoding="utf-8")
    r = run(repo, "watch.py", ok=False)
    assert r.returncode == 1 and bad.exists()
