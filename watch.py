#!/usr/bin/env python3
"""Shortcut uploads from the watch (inbox/watch-*.txt) → workout summaries in data/health.json.

    python3 watch.py            # every inbox/watch-*.txt; the Watch upload Action runs this
    python3 watch.py FILE ...   # just these, left in place (for testing)
    python3 watch.py --from-git # curves for data/health.json's workouts, and the nights and
                                # their timelines, rebuilt from the uploads in git history

The iPhone shortcut ("Matchday watch", set up in docs/workflows.md) runs when a watch
workout ends, or by hand. Shortcuts can't read a workout record out of Health, only
samples, so it sends the watch's heart-rate readings, each with
its time, and optionally the active-energy readings, for the last day (Shortcuts' date
filters can't go shorter). The file looks like:

    matchday-watch 1
    sent: <date>
    hr:
    <one bpm per line>
    times:
    <one date per line, same order>
    kcal:            (optional)
    <one kcal per line>
    kcal times:
    <one date per line>
    sleep:           (optional, from 2026-11-14: the night, for the morning upload)
    <one Sleep Analysis value per line: Core, Deep, REM, Awake, In Bed… or 0-5>
    sleep start:
    <one date per line>
    sleep end:
    <one date per line>
    rhr:             (optional: Apple's resting heart rate, one per day)
    <bpm>
    rhr times:
    <date>
    hrv:             (optional: the watch's HRV readings, SDNN in ms)
    <ms>
    hrv times:
    <date>

Each night becomes one record in data/health.json's "nights" (nights() says what's in it),
and its timeline goes to data/hr/sleep-YYYY-MM.json for the page's Sleep tab (timeline() says
what's in that). Nothing in those sections can fail an upload: a night that can't be read is named in the
log and skipped, and the upload stays in git history for --from-git once it's fixed.

A variable may sit on its label's line ("hr: <first bpm>", then one per line), which is
how his Text action is laid out (2026-11-05). The dates are however Shortcuts prints
them on his phone (ISO, "30 Oct 2026 at 8:03 PM",
"Today at 20:03", with or without seconds), so parse_when() takes any of those.

A workout shows up as a block of dense readings: about one every 5s while a workout is
recording, against one every few minutes otherwise. A minute with 3+ readings is
dense; dense minutes with gaps of up to 10 minutes are one block. A block is a workout
when it has 10+ dense minutes, is dense for at least two-thirds of its length, has 10+
dense minutes in a row, and its heart rate reaches 100 bpm. A real one is dense end to
end and peaks well above that: every workout to 11-30, lifting and football, was dense
in every minute and peaked at 132+. The other rules drop what isn't a workout:
  - the share rule (2026-11-16): the watch's stray bursts of fast readings outside a
    workout once made 10 dense minutes scattered over 22 at lunch read as a lift;
  - the run rule (2026-11-30): bursts of 2-4 dense minutes, 10 of 15 in all, passed the
    share rule at exactly two-thirds and logged a 14-minute "lift" at 12:43 when he
    wasn't training. The longest dense run in any stray block so far is 6 minutes;
  - the peak rule (2026-11-30): a workout started on the watch by mistake records
    densely, end to end, but at rest. That 12:43 block peaked at 86.
A block that fails is named in the log, not stored. A workout's summary has the same
shape as the Health-export import (index.html, Import tab), plus "via": "shortcut". `min` here is elapsed time, start to
end; the export's is workout time, which leaves out pauses.

Merging: an export record (no "via") for the same stretch of time always wins. A newer
shortcut record replaces an older one for the same stretch, since a later upload has had
longer for the watch to sync. A file that can't be read stays in inbox/ and the exit
code is 1.

From build 19 (1.2) the app uploads by itself, in the background when Health wakes it
(ios/Matchday/Sync.swift): the nights in this format, and any workout the watch handed over
while the app wasn't open as Apple's own record, one JSON per line after a label:

    workouts:        (optional: the app, from build 19)
    {"a": {<Workout> attributes as Health.swift writes them}, "stats": {...}, "hr": [[epoch ms, bpm], ...]}

apple_workout() reads each exactly as the page's healthWorkout() does (index.html), so the
record matches the one the page saves when it reads the same workout: start, end and type
are Apple's, nothing is found in the readings, and no "via". merge_apple() merges the way
the page's saveWorkouts() does: it replaces a shortcut record for the same stretch and a
record under the same date, start, type and source.

The curve: each workout's heart rate as 15-second means, for the page's graph, kept in
data/hr/YYYY-MM.json under the workout's "date start" (as data/health.json has it). Only
the workout's own minutes; the rest of the upload (the night, the day) is dropped with
the inbox file. An export record without a curve takes the shortcut's for the same
stretch. A curve whose workout is no longer in health.json is pruned.
"""
import calendar
import datetime as dt
import glob
import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
HEALTH = os.path.join(ROOT, "data", "health.json")
CURVES = os.path.join(ROOT, "data", "hr")
STEP = 15                                   # seconds per curve point
CURVE_NOTE = ("Heart rate per workout as 15-second means (bpm; null where the watch has no reading), "
              "from t0. Keyed by the workout's date and start in data/health.json. Workout minutes "
              "only. Shortcut uploads time readings to the minute, so within a minute their place is "
              "spread evenly. Written by watch.py and the page's Health import; read via health.py --curve.")
SLEEP_NOTE = ("Each night's timeline for the page's Sleep tab, keyed by the date it ended (as data/health.json's "
              "nights). t0: local time the timeline starts. stages: [from, to, stage] in minutes from t0, the watch's "
              "own samples (awake, rem, core, deep; asleep = unspecified). inbed: [from, to]. hr: [minute, bpm], "
              "the mean of that minute's readings. hrv: [minute, ms], the watch's SDNN readings inside the sleep. "
              "Written by watch.py.")
SGT = dt.timezone(dt.timedelta(hours=8))
MONTHS = {m: i + 1 for i, m in enumerate(
    ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"])}
HEALTH_BY = "index.html (Apple Health import) + watch.py (shortcut uploads)"
HEALTH_NOTE = ("Workout summaries, and one summary per night. hr.bins: minutes per 10-bpm band, keyed by "
               "its lower bound. via: shortcut = from a Shortcut upload, where min is elapsed time. Nights: "
               "minutes asleep and awake, HRV (ms) and heart rate inside the sleep, Apple's resting heart "
               "rate. Read via health.py. Each workout's heart-rate curve is in data/hr/YYYY-MM.json, each "
               "night's stages and heart rate in data/hr/sleep-YYYY-MM.json.")
DENSE_PER_MIN, MAX_GAP_MIN, MIN_DENSE_MIN, MIN_FOOTBALL_OVERLAP = 3, 10, 10, 45
MIN_DENSE_SHARE = 2 / 3   # of a block's minutes that must be dense; real workouts are ~1.0
MIN_DENSE_RUN = 10        # dense minutes in a row; real workouts run end to end, stray bursts 2-4
MIN_PEAK_BPM = 100        # a block that never reaches this is the watch at rest; real peaks 132+

TIME_RE = re.compile(r"(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([ap])?\.?\s*m?\.?(?![a-z])", re.I)
LABEL_RE = re.compile(r"^(sleep\s+start|sleep\s+end|sleep|rhr\s+times|rhr|hrv\s+times|hrv|kcal\s+times|times|kcal|hr|sent|workouts)\s*:\s*(.*)$", re.I)
# Sleep Analysis values as Shortcuts may print them (a word, or HealthKit's number).
SLEEP_WORDS = [("in bed", "inbed"), ("inbed", "inbed"), ("awake", "awake"), ("deep", "deep"),
               ("rem", "rem"), ("core", "core"), ("unspecified", "asleep"), ("asleep", "asleep")]
SLEEP_CODES = {0: "inbed", 1: "asleep", 2: "awake", 3: "core", 4: "deep", 5: "rem"}
ASLEEP = {"asleep", "core", "deep", "rem"}
NIGHT_GAP_H = 2          # sleep samples further apart than this are separate sleeps
MIN_NIGHT_MIN = 60       # a sleep shorter than this isn't a night (a nap, a stray sample)
ISO_RE = re.compile(r"(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?(?:\.\d+)?\s*(Z|[+-]\d{2}:?\d{2})?")


def parse_when(text, ref):
    """A date as Shortcuts printed it → aware datetime (SGT unless it says otherwise).
    ref is roughly when it was sent: it settles "Today"/"Yesterday", a missing year, and
    whether 03/11 is 3 Nov or 11 Mar (whichever lands nearer ref)."""
    s = text.replace(" ", " ").replace(" ", " ").strip()
    m = ISO_RE.search(s)
    if m:
        y, mo, d, h, mi, sec, tz = m.groups()
        if tz in (None, ""):
            tzinfo = SGT
        elif tz == "Z":
            tzinfo = dt.timezone.utc
        else:
            tz = tz.replace(":", "")
            tzinfo = dt.timezone((1 if tz[0] == "+" else -1) * dt.timedelta(hours=int(tz[1:3]), minutes=int(tz[3:5])))
        return dt.datetime(int(y), int(mo), int(d), int(h), int(mi), int(sec or 0), tzinfo=tzinfo).astimezone(SGT)

    t = TIME_RE.search(s)
    if not t:
        return None
    h, mi, sec, ap = int(t.group(1)), int(t.group(2)), int(t.group(3) or 0), (t.group(4) or "").lower()
    if ap == "p" and h < 12:
        h += 12
    elif ap == "a" and h == 12:
        h = 0
    rest = (s[:t.start()] + " " + s[t.end():]).lower()

    if "today" in rest or "yesterday" in rest:
        day = ref.date() - dt.timedelta(days=1 if "yesterday" in rest else 0)
        return dt.datetime(day.year, day.month, day.day, h, mi, sec, tzinfo=SGT)

    candidates = []
    word = re.search(r"\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\b", rest)
    if word:
        nums = [int(n) for n in re.findall(r"\d+", rest)]
        day = next((n for n in nums if 1 <= n <= 31), None)
        year = next((n for n in nums if n >= 1000), None)
        if day is not None:
            years = [year] if year else [ref.year, ref.year - 1]
            candidates = [(yy, MONTHS[word.group(1)], day) for yy in years]
    else:
        nums = [int(n) for n in re.findall(r"\d+", rest)]
        if len(nums) >= 2:
            a, b = nums[0], nums[1]
            year = nums[2] if len(nums) > 2 else ref.year
            year = year + 2000 if year < 100 else year
            candidates = [(year, b, a), (year, a, b)]      # day-first first: en_SG
    best = None
    for y, mo, d in candidates:
        try:
            when = dt.datetime(y, mo, d, h, mi, sec, tzinfo=SGT)
        except ValueError:
            continue
        if best is None or abs((when - ref).total_seconds()) < abs((best - ref).total_seconds()) - 86400:
            best = when
    return best


def read_upload(path, ref):
    """inbox file → (heart-rate [(datetime, bpm)], energy [(datetime, kcal)])."""
    hr, kcal, _, _ = read_all(path, ref)
    return hr, kcal


def read_all(path, ref):
    """inbox file → (heart rate, energy, the night's sections as raw text lists, ref).
    The night's sections (sleep, rhr, hrv) never fail the upload: nights() reads them."""
    sections, cur = {}, None
    for raw in open(path, encoding="utf-8-sig"):
        line = raw.strip()
        label = LABEL_RE.match(line)
        if label:
            key, rest = re.sub(r"\s+", " ", label.group(1).lower()), label.group(2).strip()
            if key == "sent":
                ref = parse_when(rest, ref) or ref
                cur = None
                continue
            cur = sections.setdefault(key, [])
            if rest:                     # "hr: 152": the list's first item shares the label's line
                cur.append(rest)
        elif line and cur is not None:
            cur.append(line)

    def pairs(values, times):
        if len(values) != len(times):
            raise ValueError(f"{len(values)} values but {len(times)} times")
        out = []
        for v, t in zip(values, times):
            num = re.search(r"\d+(?:[.,]\d+)?", v)
            when = parse_when(t, ref)
            if not num or not when:
                raise ValueError(f"can't read {v!r} at {t!r}")
            out.append((when, float(num.group(0).replace(",", "."))))
        # By time only: the sort is stable, so readings that share a minute (his phone
        # prints no seconds) keep the order the watch recorded them in. make_curve needs it.
        return sorted(out, key=lambda p: p[0])

    if "hr" not in sections or "times" not in sections:
        raise ValueError("no hr:/times: sections, so not a shortcut upload")
    hr = pairs(sections["hr"], sections["times"])
    kcal = pairs(sections.get("kcal", []), sections.get("kcal times", [])) if "kcal" in sections else []
    rest = {k: v for k, v in sections.items() if k.startswith(("sleep", "rhr", "hrv", "workouts"))}
    return hr, kcal, rest, ref


def stage(text):
    t = text.strip().lower()
    if re.fullmatch(r"\d+", t):
        return SLEEP_CODES.get(int(t))
    return next((v for k, v in SLEEP_WORDS if k in t), None)


def union_min(spans):
    """Minutes covered by [(start, end)], overlaps counted once."""
    total, cur_s, cur_e = 0.0, None, None
    for a, b in sorted(spans):
        if cur_e is None or a > cur_e:
            if cur_e is not None:
                total += (cur_e - cur_s).total_seconds()
            cur_s, cur_e = a, b
        else:
            cur_e = max(cur_e, b)
    if cur_e is not None:
        total += (cur_e - cur_s).total_seconds()
    return round(total / 60)


def nights(sec, ref, hr):
    """An upload's sleep/rhr/hrv sections → ([records], note). His phone's "in the last 1
    day" reaches back to the start of yesterday, so an upload holds up to two nights; each
    one is kept, and a later upload's reading of the same night replaces it.
    A record is one sleep of an hour or more: when it ran (first to last sleep
    sample), minutes asleep (core, deep, REM and unspecified, overlaps counted once),
    minutes awake inside it, each stage's minutes, HRV as the mean of the watch's
    readings inside it, the heart rate the upload holds for it (average and the median
    of its five lowest readings), and Apple's resting heart rate for that day, which
    Apple often writes only later in the day. Dated by the morning it ended. Lenient on purpose: a section it can't read is left
    out and named in the note, never fails the upload.
    Returns (records, {date: timeline}, note)."""
    notes = []
    vals, starts, ends = sec.get("sleep", []), sec.get("sleep start", []), sec.get("sleep end", [])
    if not vals:
        return [], {}, "the sleep: section is empty" if "sleep" in sec else "no sleep: section"
    if not (len(vals) == len(starts) == len(ends)):
        return [], {}, f"sleep has {len(vals)} values, {len(starts)} starts, {len(ends)} ends"
    samples = []
    for v, a, b in zip(vals, starts, ends):
        st, s0, s1 = stage(v), parse_when(a, ref), parse_when(b, ref)
        if not st or not s0 or not s1:
            return [], {}, f"can't read sleep sample {v!r} {a!r}–{b!r}"
        if s1 < s0:
            s1 += dt.timedelta(days=1)
        samples.append((s0, s1, st))
    sleeps, cur = [], []
    for smp in sorted(x for x in samples if x[2] != "inbed"):
        if cur and (smp[0] - max(c[1] for c in cur)).total_seconds() > NIGHT_GAP_H * 3600:
            sleeps.append(cur)
            cur = []
        cur.append(smp)
    if cur:
        sleeps.append(cur)
    sleeps = [c for c in sleeps if union_min([(a, b) for a, b, t in c if t in ASLEEP]) >= MIN_NIGHT_MIN]
    if not sleeps:
        return [], {}, f"{len(samples)} sleep samples but no sleep of {MIN_NIGHT_MIN}+ minutes"
    inbed = [(a, b) for a, b, t in samples if t == "inbed"]
    def read(label):
        out = []
        for v, t in zip(sec.get(label, []), sec.get(label + " times", [])):
            num, when = re.search(r"\d+(?:[.,]\d+)?", v), parse_when(t, ref)
            if num and when:
                out.append((when, float(num.group(0).replace(",", "."))))
        if len(sec.get(label, [])) != len(sec.get(label + " times", [])):
            notes.append(f"{label}: values and times differ in number")
        return sorted(out, key=lambda p: p[0])

    hrv_all, rhr_all, out, tls = read("hrv"), read("rhr"), [], {}
    for c in sleeps:
        start, end = min(a for a, _, _ in c), max(b for _, b, _ in c)
        rec = {"date": end.date().isoformat(), "start": start.strftime("%H:%M"), "end": end.strftime("%H:%M"),
               "asleep": union_min([(a, b) for a, b, t in c if t in ASLEEP]),
               "awake": union_min([(a, b) for a, b, t in c if t == "awake"]),
               "stages": {t: union_min([(a, b) for a, b, u in c if u == t])
                          for t in ("core", "deep", "rem") if any(u == t for _, _, u in c)},
               "via": "shortcut"}
        inside = sorted(v for w, v in hr if start <= w <= end)
        if len(inside) >= 5:
            rec["hr"] = {"avg": round(sum(inside) / len(inside)), "low": round(inside[:5][2]), "n": len(inside)}
        hrv = [v for w, v in hrv_all if start <= w <= end]
        if hrv:
            rec["hrv"], rec["hrv_n"] = round(sum(hrv) / len(hrv)), len(hrv)
        rhr = [v for w, v in rhr_all if w.date() == end.date()]
        if rhr:
            rec["rhr"] = round(rhr[-1])
        out.append(rec)
        tls[rec["date"]] = timeline(c, inbed, hr, hrv_all)
    return out, tls, "; ".join(notes)


def timeline(c, inbed, hr, hrv):
    """One sleep's samples → the page's timeline for it (SLEEP_NOTE): the watch's stages as
    it wrote them, the in-bed spans that touch the sleep, the heart-rate readings from the
    first in-bed or sleep sample to the last sleep sample (one point per minute, its mean),
    and the HRV readings inside the sleep. Minutes are counted from t0, so the page needs
    no date arithmetic and a sleep that starts before midnight draws the same way."""
    start, end = min(a for a, _, _ in c), max(b for _, b, _ in c)
    beds = sorted((a, b) for a, b in inbed if a < end and b > start - dt.timedelta(hours=NIGHT_GAP_H))
    t0 = min([start] + [a for a, _ in beds]).replace(second=0, microsecond=0)
    off = lambda w: round((w - t0).total_seconds() / 60)
    stages = []
    for a, b, t in sorted(c):
        s0, s1 = off(a), off(b)
        if s1 <= s0:
            continue
        if stages and stages[-1][2] == t and stages[-1][1] == s0:
            stages[-1][1] = s1                       # one stage written as two touching samples
        else:
            stages.append([s0, s1, t])
    per_min = {}
    for w, v in hr:
        if t0 <= w <= end:
            per_min.setdefault(off(w), []).append(v)
    tl = {"t0": t0.strftime("%Y-%m-%dT%H:%M"), "stages": stages}
    if beds:
        tl["inbed"] = [[off(a), off(b)] for a, b in beds]
    if per_min:
        tl["hr"] = [[m, round(sum(vs) / len(vs))] for m, vs in sorted(per_min.items())]
    inside = [[off(w), round(v, 1)] for w, v in hrv if start <= w <= end]
    if inside:
        tl["hrv"] = inside
    return tl


def load_sleep(month):
    try:
        return json.load(open(os.path.join(CURVES, "sleep-" + month + ".json"), encoding="utf-8")).get("nights", {})
    except (OSError, ValueError):
        return {}


def store_sleep(new):
    """new: {date: timeline}. Merged into each touched month the way merge_night merges:
    the newer reading wins, but keeps what it lacks (heart rate an upload couldn't see)."""
    for month in sorted({d[:7] for d in new}):
        tls = load_sleep(month)
        for d, tl in new.items():
            if d[:7] == month:
                tls[d] = dict(tls.get(d, {}), **tl)
                if tls[d].get("t0") != tl["t0"]:     # stale minutes from another t0: drop them
                    tls[d] = tl
        os.makedirs(CURVES, exist_ok=True)
        body = ",\n".join(f"    {json.dumps(k)}: {json.dumps(tls[k], separators=(',', ':'))}" for k in sorted(tls))
        with open(os.path.join(CURVES, "sleep-" + month + ".json"), "w", encoding="utf-8") as f:
            f.write("{\n" + f'  "_note": {json.dumps(SLEEP_NOTE)},\n' + '  "nights": {\n' + body + "\n  }\n}\n")


def merge_night(nights, rec):
    """A newer upload's reading of the same night replaces the older one's fields, but
    keeps what the newer one lacks: a morning upload's heart rate starts at midnight, so it
    can't see the sleep before it, and Apple's resting heart rate often comes later."""
    for i, n in enumerate(nights):
        if n["date"] == rec["date"]:
            nights[i] = dict(n, **rec)
            return "updated"
    nights.append(rec)
    return "added"


def blocks(hr):
    """Runs of dense minutes → [(start, end)] of each workout."""
    return [(s, e) for s, e, why in candidates(hr) if not why]


def longest_run(minutes):
    """The most consecutive minutes in a sorted list of whole minutes."""
    best = cur = 0
    for i, m in enumerate(minutes):
        cur = cur + 1 if i and (m - minutes[i - 1]).total_seconds() == 60 else 1
        best = max(best, cur)
    return best


def candidates(hr):
    """Every block of 10+ dense minutes → [(start, end, why)]; why is None for a workout,
    else the reason it isn't one (the module docstring has the rules). Shorter blocks are
    the watch's everyday noise and aren't listed."""
    per_min = {}
    for when, _ in hr:
        per_min.setdefault(when.replace(second=0, microsecond=0), []).append(when)
    dense = sorted(m for m, ws in per_min.items() if len(ws) >= DENSE_PER_MIN)
    runs, cur = [], []
    for m in dense:
        if cur and (m - cur[-1]).total_seconds() / 60 > MAX_GAP_MIN:
            runs.append(cur)
            cur = []
        cur.append(m)
    if cur:
        runs.append(cur)
    out = []
    for r in runs:
        if len(r) < MIN_DENSE_MIN:
            continue
        start, end = min(per_min[r[0]]), max(per_min[r[-1]])
        share = len(r) / ((r[-1] - r[0]).total_seconds() / 60 + 1)
        run = longest_run(r)
        peak = max((v for w, v in hr if start <= w <= end), default=0)
        why = (None if share >= MIN_DENSE_SHARE and run >= MIN_DENSE_RUN and peak >= MIN_PEAK_BPM else
               f"dense for {share:.0%} of it" if share < MIN_DENSE_SHARE else
               f"at most {run} dense minutes in a row" if run < MIN_DENSE_RUN else
               f"heart rate never above {peak:.0f}")
        out.append((start, end, why))
    return out


def summarise(start, end, hr, kcal, rx):
    inside = [(w, v) for w, v in hr if start <= w <= end]
    seconds = any(w.second for w, _ in inside)
    per_min = {}
    for w, _ in inside:
        k = w.replace(second=0)
        per_min[k] = per_min.get(k, 0) + 1
    weights = []
    for i, (w, v) in enumerate(inside):
        if seconds:
            nxt = inside[i + 1][0] if i + 1 < len(inside) else end
            weights.append(min((nxt - w).total_seconds(), 60))
        else:          # minute-resolution times: share the minute among its readings
            weights.append(60 / per_min[w.replace(second=0)])
    total = sum(weights) or 1
    bins = {}
    for (w, v), wt in zip(inside, weights):
        b = int(v // 10 * 10)
        bins[b] = bins.get(b, 0) + wt
    vals = [v for _, v in inside]
    rec = {
        "date": start.date().isoformat(), "start": start.strftime("%H:%M"), "end": end.strftime("%H:%M"),
        "kind": kind(start, end, rx), "type": "Workout", "source": "Apple Watch", "via": "shortcut",
        "min": round((end - start).total_seconds() / 60),
    }
    energy = sum(v for w, v in kcal if start <= w <= end)
    if energy > 0:
        rec["kcal"] = round(energy)
    rec["hr"] = {
        "avg": round(sum(v * wt for (_, v), wt in zip(inside, weights)) / total),
        "min": round(min(vals)), "max": round(max(vals)), "n": len(inside),
        "bins": {str(k): round(bins[k] / 60, 1) for k in sorted(bins) if bins[k] / 60 >= 0.1},
    }
    return rec


def make_curve(start, end, hr):
    """15-second means of the readings from start to end: {"t0": "HH:MM:SS", "bpm": [...]}.
    When the times carry no seconds (how his phone prints them), each minute's readings are
    spread evenly across that minute, in the order the watch took them: the values are the
    watch's, only their place inside the minute is estimated."""
    inside = [(w, v) for w, v in hr if start <= w <= end]
    if inside and not any(w.second for w, _ in inside):
        per_min = {}
        for w, v in inside:
            per_min.setdefault(w, []).append(v)
        inside = [(m + dt.timedelta(seconds=(i + 0.5) * 60 / len(vs)), v)
                  for m, vs in per_min.items() for i, v in enumerate(vs)]
    n = int((end - start).total_seconds() // STEP) + 4
    sums, counts = [0.0] * n, [0] * n
    for when, v in inside:
        i = int((when - start).total_seconds() // STEP)
        if 0 <= i < n:
            sums[i] += v
            counts[i] += 1
    bpm = [round(t / c) if c else None for t, c in zip(sums, counts)]
    while bpm and bpm[-1] is None:
        bpm.pop()
    return {"t0": start.strftime("%H:%M:%S"), "bpm": bpm}


def curve_key(w):
    return f"{w['date']} {w['start']}"


def load_curves(month):
    try:
        return json.load(open(os.path.join(CURVES, month + ".json"), encoding="utf-8")).get("curves", {})
    except (OSError, ValueError):
        return {}


def save_curves(month, curves):
    os.makedirs(CURVES, exist_ok=True)
    head = [f'  "_note": {json.dumps(CURVE_NOTE)},', f'  "step": {STEP},']
    body = ",\n".join(f"    {json.dumps(k)}: {json.dumps(curves[k], separators=(',', ':'))}"
                      for k in sorted(curves))
    with open(os.path.join(CURVES, month + ".json"), "w", encoding="utf-8") as f:
        f.write("{\n" + "\n".join(head) + '\n  "curves": {\n' + body + "\n  }\n}\n")


def store_curves(new, workouts):
    """new: {key: curve}. Writes each touched month, pruning curves with no workout."""
    keep = {curve_key(w) for w in workouts}
    for month in sorted({k[:7] for k in new}):
        curves = load_curves(month)
        curves.update({k: v for k, v in new.items() if k[:7] == month})
        save_curves(month, {k: v for k, v in curves.items() if k in keep})


def kind(start, end, rx):
    """Football fills 45+ minutes of an RX.football slot; otherwise a lift day's workout is lifting."""
    js_dow = str((start.weekday() + 1) % 7)
    fb = (rx or {}).get("football", {}).get(js_dow)
    if fb:
        lo = start.replace(hour=int(fb["start"][:2]), minute=int(fb["start"][3:]), second=0)
        hi = start.replace(hour=int(fb["end"][:2]), minute=int(fb["end"][3:]), second=0)
        if (min(end, hi) - max(start, lo)).total_seconds() / 60 >= MIN_FOOTBALL_OVERLAP:
            return "football"
    session = (rx or {}).get("schedule", {}).get(js_dow, "")
    return "lifting" if session.startswith(("upper", "lower")) else "other"


# ---- the app's workouts (build 19): Apple's own records, read as the page reads them ----

HR_IMPORT_DAYS = 180        # the page's: a curve only for workouts newer than this
STRENGTH_RE = re.compile(r"^(Traditional|Functional) Strength Training$")


def js_round(x):
    """JavaScript's Math.round: halves go up. Python's round() sends them to even."""
    return int(math.floor(x + 0.5))


def tenths(x):
    """Math.round(x * 10) / 10, written as JSON writes it: 12 rather than 12.0."""
    v = js_round(x * 10) / 10
    return int(v) if v == int(v) else v


def hk_time(s):
    """"2026-10-30 20:05:12 +0800" (export.xml's dates, and Health.swift's) → epoch ms."""
    t = calendar.timegm((int(s[0:4]), int(s[5:7]), int(s[8:10]), int(s[11:13]), int(s[14:16]), int(s[17:19]))) * 1000
    off = (int(s[21:23]) * 60 + int(s[23:25])) * 60000
    return t + off if s[20] == "-" else t - off


def is_watch_source(a):
    return bool(re.search("watch", a.get("sourceName") or "", re.I) or re.search("model:Watch", a.get("device") or ""))


def apple_kind(w, rx):
    """index.html's healthKind: Soccer is football, the strength types lifting, and anything
    filling 45+ minutes of a football slot football; the rest other."""
    if w["type"] == "Soccer":
        return "football"
    if STRENGTH_RE.match(w["type"]):
        return "lifting"
    js_dow = str((dt.date.fromisoformat(w["date"]).weekday() + 1) % 7)
    fb = (rx or {}).get("football", {}).get(js_dow)
    if fb:
        hm = lambda t: int(t[:2]) * 60 + int(t[3:5])
        if min(hm(w["end"]), hm(fb["end"])) - max(hm(w["start"]), hm(fb["start"])) >= MIN_FOOTBALL_OVERLAP:
            return "football"
    return "other"


def apple_workout(x, rx, now_ms):
    """One workout from the app ({a, stats, hr}) → (its summary, its curve or None), the
    page's healthWorkout() line for line, so both write the same record."""
    a, stats = x.get("a") or {}, x.get("stats") or {}
    if not a.get("startDate") or not a.get("endDate") or not a.get("workoutActivityType"):
        return None, None
    stat = lambda k: stats.get(k)
    typ = re.sub(r"([a-z])([A-Z])", r"\1 \2", re.sub(r"^HKWorkoutActivityType", "", a["workoutActivityType"]))
    t0, t1 = hk_time(a["startDate"]), hk_time(a["endDate"])
    try:
        mins = float(a.get("duration"))
    except (TypeError, ValueError):
        mins = float("nan")
    unit = a.get("durationUnit")
    mins = mins / 60 if unit == "s" else mins * 60 if unit == "hr" else mins
    if not mins > 0:
        mins = (t1 - t0) / 60000

    out = {"date": a["startDate"][:10], "start": a["startDate"][11:16], "end": a["endDate"][11:16],
           "kind": "", "type": typ, "source": "", "min": js_round(mins)}
    src = a.get("sourceName") or ""
    out["source"] = "Apple Watch" if is_watch_source(a) else "iPhone" if re.search("iphone", src, re.I) else src[:40]

    en, kcal = stat("HKQuantityTypeIdentifierActiveEnergyBurned"), None
    if en and en.get("sum"):
        kcal = float(en["sum"]) / (4.184 if en.get("unit") == "kJ" else 1)
    elif a.get("totalEnergyBurned"):
        kcal = float(a["totalEnergyBurned"]) / (4.184 if a.get("totalEnergyBurnedUnit") == "kJ" else 1)
    if kcal is not None and kcal > 0:
        out["kcal"] = js_round(kcal)

    dist, du = None, ""
    for k in ("DistanceWalkingRunning", "DistanceCycling", "DistanceSwimming"):
        s = stat("HKQuantityTypeIdentifier" + k)
        if s and s.get("sum"):
            dist, du = float(s["sum"]), s.get("unit")
            break
    if dist is None and a.get("totalDistance"):
        dist, du = float(a["totalDistance"]), a.get("totalDistanceUnit")
    if dist is not None:
        dist = dist * 1.609344 if du == "mi" else dist / 1000 if du == "m" else dist * 0.0009144 if du == "yd" else dist
        if dist > 0.05:
            out["km"] = tenths(dist)

    # heart rate: the watch's readings inside the workout window, as the page holds them
    hr = sorted((float(t), min(255, js_round(float(v)))) for t, v in (x.get("hr") or []))
    T, V = [t for t, _ in hr], [v for _, v in hr]
    lo = next((i for i, t in enumerate(T) if t >= t0), len(T))
    bins, n, wsum, vsum, vmin, vmax = {}, 0, 0.0, 0.0, 999, 0
    i = lo
    while i < len(T) and T[i] <= t1:
        nxt = T[i + 1] if i + 1 < len(T) and T[i + 1] <= t1 else t1
        wt = min(nxt - T[i], 60000)
        b = V[i] // 10 * 10
        bins[b] = bins.get(b, 0) + wt
        n += 1
        wsum += wt
        vsum += V[i] * wt
        vmin, vmax = min(vmin, V[i]), max(vmax, V[i])
        i += 1
    hs = stat("HKQuantityTypeIdentifierHeartRate")
    have = n >= 2 and wsum > 0
    if hs and hs.get("average"):
        out["hr"] = {"avg": js_round(float(hs["average"]))}
        if hs.get("minimum") or have:
            out["hr"]["min"] = js_round(float(hs["minimum"]) if hs.get("minimum") else vmin)
        if hs.get("maximum") or have:
            out["hr"]["max"] = js_round(float(hs["maximum"]) if hs.get("maximum") else vmax)
    elif have:
        out["hr"] = {"avg": js_round(vsum / wsum), "min": vmin, "max": vmax}
    curve = None
    if "hr" in out and have and out["source"] == "Apple Watch" and t0 > now_ms - HR_IMPORT_DAYS * 864e5:
        nb = int((t1 - t0) // (STEP * 1000)) + 1
        sums, cnt = [0.0] * nb, [0] * nb
        j = lo
        while j < len(T) and T[j] <= t1:
            bi = int(math.floor((T[j] - t0) / (STEP * 1000)))
            if 0 <= bi < nb:
                sums[bi] += V[j]
                cnt[bi] += 1
            j += 1
        bpm = [js_round(sums[q] / cnt[q]) if cnt[q] else None for q in range(nb)]
        while bpm and bpm[-1] is None:
            bpm.pop()
        if len(bpm) > 1:
            curve = {"t0": a["startDate"][11:19], "bpm": bpm}
    if "hr" in out and have:
        out["hr"]["n"] = n
        out["hr"]["bins"] = {}
        for k in sorted(bins):
            m = js_round(bins[k] / 6000) / 10          # Math.round(ms / 6000) / 10, as the page
            m = int(m) if m == int(m) else m
            if m >= 0.1:
                out["hr"]["bins"][str(k)] = m
    out["kind"] = apple_kind(out, rx)
    return out, curve


def health_key(w):
    return f"{w['date']} {w['start']} {w['type']} {w['source']}"


def merge_apple(workouts, rec):
    """The page's saveWorkouts() for one record: a shortcut record (via) for the same stretch
    gives way to it, and it replaces whatever has its date, start, type and source.
    Returns what happened."""
    ns, ne = span(rec)
    keep = [w for w in workouts if not (w.get("via") and span(w)[0] < ne and ns < span(w)[1])]
    dropped = len(workouts) - len(keep)
    workouts[:] = keep
    for i, w in enumerate(workouts):
        if health_key(w) == health_key(rec):
            if w == rec and not dropped:
                return "already in"
            workouts[i] = rec
            return "updated"
    workouts.append(rec)
    return "replaced the shortcut's reading" if dropped else "added"


def span(w):
    s = dt.datetime.fromisoformat(w["date"] + "T" + w["start"])
    e = dt.datetime.fromisoformat(w["date"] + "T" + w["end"])
    return s, e + dt.timedelta(days=1) if e < s else e


def merge(workouts, new):
    """Add one shortcut record. Returns what happened, for the summary line, and the
    record that now stands for that stretch of time (its curve goes under its key)."""
    ns, ne = span(new)
    for i, w in enumerate(workouts):
        ws, we = span(w)
        if ws < ne and ns < we:
            if not w.get("via"):
                return "already in the Health import", w
            workouts[i] = new
            return "updated", new
    workouts.append(new)
    return "added", new


def load_health():
    try:
        return json.load(open(HEALTH, encoding="utf-8"))
    except (OSError, ValueError):
        return {"workouts": []}


def save_health(data):
    data["workouts"].sort(key=lambda w: w["date"] + w["start"])
    nights = sorted(data.get("nights", []), key=lambda n: n["date"])
    head = {
        "_generated": dt.datetime.now(SGT).strftime("%Y-%m-%dT%H:%M:%S"),
        "_by": HEALTH_BY,
        "_note": HEALTH_NOTE,
        "exported": data.get("exported", ""),
    }
    lines = [f"  {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}," for k, v in head.items()]
    body = ",\n".join("    " + json.dumps(w, separators=(",", ":"), ensure_ascii=False) for w in data["workouts"])
    os.makedirs(os.path.dirname(HEALTH), exist_ok=True)
    with open(HEALTH, "w", encoding="utf-8") as f:
        f.write("{\n" + "\n".join(lines) + '\n  "workouts": [\n' + body + "\n  ]"
                + (',\n  "nights": [\n' + ",\n".join("    " + json.dumps(n, separators=(",", ":"), ensure_ascii=False)
                                                   for n in nights) + "\n  ]" if nights else "")
                + "\n}\n")


def from_git():
    """Every upload the Action ever processed is still in git history (committed to inbox/,
    then deleted). Rebuild the curve of each Apple Watch workout in health.json from the
    newest upload that covers it. For curves the Action didn't keep, or a format fix."""
    import subprocess
    import tempfile
    git = lambda *a: subprocess.run(["git", *a], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    uploads, sha = [], None
    for line in git("log", "--diff-filter=A", "--format=%H %cI", "--name-only", "--", "inbox/watch-*.txt").splitlines():
        if line.startswith("inbox/"):
            uploads.append((sha[1], sha[0], line))
        elif line.strip():
            sha = line.split()
    data, found, nights_found, tls_found = load_health(), {}, [], {}
    watch_ws = [w for w in data["workouts"] if w.get("source") == "Apple Watch"]
    with tempfile.TemporaryDirectory() as tmp:
        for when, commit, path in sorted(uploads):
            f = os.path.join(tmp, "upload.txt")
            with open(f, "w", encoding="utf-8") as out:
                out.write(git("show", f"{commit}:{path}"))
            try:
                hr, _, sec, sref = read_all(f, dt.datetime.fromisoformat(when).astimezone(SGT))
                apple = [json.loads(line) for line in sec.pop("workouts", [])]
            except ValueError as e:
                print(f"{path}: can't read it ({e})")
                continue
            for x in apple:                         # the app's workouts (build 19) carry their own readings
                rec, curve = apple_workout(x, None, dt.datetime.now().timestamp() * 1000)
                if rec and curve and any(curve_key(w) == curve_key(rec) for w in watch_ws):
                    found[curve_key(rec)] = curve
            if sec:
                recs, tls, note = nights(sec, sref, hr)
                for rec in recs:
                    merge_night(data.setdefault("nights", []), rec)
                    nights_found.append(rec["date"])
                for d, tl in tls.items():           # oldest upload first, so the merge runs as it did live
                    tls_found[d] = dict(tls_found.get(d, {}), **tl) if tls_found.get(d, {}).get("t0") == tl["t0"] else tl
                if note:
                    print(f"{path}: {note}")
            for start, end in blocks(hr):
                ns, ne = span({"date": start.date().isoformat(), "start": start.strftime("%H:%M"),
                               "end": end.strftime("%H:%M")})
                match = [w for w in watch_ws if span(w)[0] < ne and ns < span(w)[1]]
                if match:
                    found[curve_key(match[0])] = make_curve(start, end, hr)
    if found:
        store_curves(found, data["workouts"])
    if nights_found:
        save_health(data)
    if tls_found:
        store_sleep(tls_found)
    print(f"Curves from git history: {len(found)} ({', '.join(sorted(found)) or 'none'})")
    print(f"Nights from git history: {len(set(nights_found))} ({', '.join(sorted(set(nights_found))) or 'none'})")
    print(f"Sleep timelines from git history: {len(tls_found)}")
    return 0


def main():
    args = sys.argv[1:]
    if args == ["--from-git"]:
        return from_git()
    files = args or sorted(glob.glob(os.path.join(ROOT, "inbox", "watch-*.txt")))
    if not files:
        print("No watch uploads in inbox/.")
        return 0
    try:
        sys.path.insert(0, ROOT)
        from drain import load_rx
        rx = load_rx()
    except Exception as e:                       # football falls back to "other" if RX won't parse
        print(f"RX unreadable ({e}); kinds are guesses.")
        rx = None

    data, bad, subjects, curves, sleep_tls = load_health(), 0, [], {}, {}
    now_ms = dt.datetime.now().timestamp() * 1000
    for path in files:
        name = os.path.basename(path)
        ref = dt.datetime.fromtimestamp(os.path.getmtime(path), SGT)
        try:
            hr, kcal, sec, sref = read_all(path, ref)
            apple = [json.loads(line) for line in sec.pop("workouts", [])]
        except (OSError, ValueError) as e:
            print(f"{name}: can't read it ({e}). Left in inbox/.")
            bad += 1
            continue
        if sec:
            recs, tls, note = nights(sec, sref, hr)
            sleep_tls.update(tls)
            for rec in recs:
                what = merge_night(data.setdefault("nights", []), rec)
                print(f"{name}: night of {rec['date']}, {rec['start']}–{rec['end']}, {rec['asleep']} min asleep, "
                      f"HRV {rec.get('hrv', '—')}, resting HR {rec.get('rhr', '—')}: {what}")
            if recs:
                subjects.append(f"{recs[-1]['date']} sleep")
            if note:
                print(f"{name}: " + ("" if recs else "night not read: ") + note
                      + ("" if recs else ". The upload stays in git history; fix and run --from-git."))
        cands = candidates(hr)
        found = [(s, e) for s, e, why in cands if not why]
        for s, e, why in cands:
            if why:
                print(f"{name}: {s:%d %b %H:%M}–{e:%H:%M} not a workout ({why}), skipped.")
        for x in apple:
            rec, curve = apple_workout(x, rx, now_ms)
            if not rec:
                print(f"{name}: a workout with no start, end or type, skipped.")
                continue
            what = merge_apple(data["workouts"], rec)
            print(f"{name}: {rec['date']} {rec['start']}–{rec['end']} {rec['kind']} ({rec['type']}), {rec['min']} min"
                  + (f", HR {rec['hr']['avg']} avg" if rec.get("hr") else "") + f", Apple's record: {what}")
            if curve:
                curves[curve_key(rec)] = curve
            if what != "already in":
                subjects.append(f"{rec['date']} {rec['kind']}")
        if not hr and apple:
            pass                                  # the app's workouts carry their own heart rate
        elif not hr:
            # Locked, iOS returns nothing at all. With the night in, Health was readable and
            # the heart-rate step's date window missed: the 12-08 match, sent at 01:40.
            print(f"{name}: no heart-rate readings in it" + (
                ", though the night is, so Health was readable: the heart-rate step's date filter "
                "missed (docs/workflows.md, 'night but no heart rate')." if any(sec.values())
                else " (phone locked when it ran?)."))
        elif not found:
            print(f"{name}: {len(hr)} readings, {hr[0][0]:%d %b %H:%M}–{hr[-1][0]:%H:%M}, but no workout among them.")
        for start, end in found:
            rec = summarise(start, end, hr, kcal, rx)
            what, kept = merge(data["workouts"], rec)
            print(f"{name}: {rec['date']} {rec['start']}–{rec['end']} {rec['kind']}, {rec['min']} min, "
                  f"HR {rec['hr']['avg']} avg / {rec['hr']['max']} max ({rec['hr']['n']} readings): {what}")
            if kept is rec or curve_key(kept) not in load_curves(kept["date"][:7]):
                curves[curve_key(kept)] = make_curve(start, end, hr)
            if what != "already in the Health import":
                subjects.append(f"{rec['date']} {rec['kind']}")
        if not args:
            os.remove(path)
    if subjects:
        save_health(data)
    if curves:
        store_curves(curves, data["workouts"])
    if sleep_tls:
        store_sleep(sleep_tls)
    subject = "health: watch " + (", ".join(dict.fromkeys(subjects)) if subjects else "upload, nothing new")
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a") as f:
            f.write(f"subject={subject}\n")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
