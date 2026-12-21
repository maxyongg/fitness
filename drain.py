#!/usr/bin/env python3
"""
Drain inbox JSON files into log.md and update state.json.

Handles the mechanical transcription so a Claude session can skip
re-reading plan.md, rx.json and the full log. Run it, read
state.json and the stdout summary, then decide what to programme.

Does NOT modify rx.json or plan.md — prescriptions are still
a Claude decision, not automation.
"""

import json
import glob
import os
import re
import sys
from datetime import datetime

import review

ROOT = os.path.dirname(os.path.abspath(__file__))
INBOX = os.path.join(ROOT, "inbox")
LOG = os.path.join(ROOT, "log.md")
STATE = os.path.join(ROOT, "state.json")
RX_FILE = os.path.join(ROOT, "rx.json")

SESSION_NAMES = {
    "upper_a": "Upper A",
    "upper_b": "Upper B",
    "upper_c": "Upper C",
    "lower": "Lower",
}


def find_inbox_files():
    pattern = os.path.join(INBOX, "*.json")
    files = sorted(glob.glob(pattern))
    return files


def parse_inbox(path):
    with open(path) as f:
        return json.load(f)


def format_weight(w):
    if w == int(w):
        return str(int(w))
    return str(w)


def format_duration(secs):
    m, s = divmod(int(secs), 60)
    if m > 0:
        return f"{m}:{s:02d}"
    return f"0:{s:02d}"


def football_entry(data):
    """A football match: effort (session RPE, 1-10) times minutes on the pitch is its load.
    No exercise lines, so the Progress tab and the lift records never read it as a lift."""
    date = data["date"]
    day_name = datetime.strptime(date, "%Y-%m-%d").strftime("%a")
    fb = data.get("football", {})
    if fb.get("played", True):
        fields = [f"effort: {fb.get('effort')}/10", f"{fb.get('minutes')} min",
                  f"load: {fb.get('load')}"]
    else:
        fields = ["did not play"]
    fields.append(", ".join(x for x in (fb.get("format"), fb.get("venue")) if x))
    if data.get("notes"):
        fields.append(f"note: {data['notes']}")
    return f"## {date} · {day_name} · Football\n" + " | ".join(fields)


def to_log_entry(data):
    if data.get("session_id") == "football":
        return football_entry(data)
    date = data["date"]
    session = data.get("session", "")
    day_name = ""
    try:
        dt = datetime.strptime(date, "%Y-%m-%d")
        day_name = dt.strftime("%a")
    except ValueError:
        pass

    lines = []
    header = f"## {date} · {day_name} · {session}"
    lines.append(header)

    notes_parts = []
    if data.get("session_id") == "own":
        # His own workout (a class, the gym with others): how long and how hard, when given.
        own = data.get("own") or {}
        if own.get("minutes"):
            notes_parts.append(f"{own['minutes']} min")
        if own.get("effort"):
            notes_parts.append(f"effort: {own['effort']}/10")
        if own.get("load"):
            notes_parts.append(f"load: {own['load']}")
    extra_notes = data.get("notes", "")
    if extra_notes and extra_notes != "Imported from Strong":
        notes_parts.append(f"note: {extra_notes}")
    if data.get("short"):
        # The page's short version (flat day): the slots left out weren't skipped.
        notes_parts.append("short version")
    if notes_parts:
        lines.append(" | ".join(notes_parts))
    lines.extend(f"superset: {' + '.join(names)}" for names in supersets(data))

    for ex in data.get("exercises", []):
        line = format_exercise(ex)
        lines.append(f"- {line}")

    extra = data.get("extra", "").strip()
    if extra:
        lines.append(f"- Extra: {extra}")

    return "\n".join(lines)


def supersets(data):
    """The exercises done as supersets, each a list of names in the order done: those
    saved with the same `supersetGroup` (the phone page from 2026-12-21, and the Import
    tab's Strong sessions). In the log, one `superset: A + B` line each, under the note:
    done back to back, round by round, with the rest after the round, so a set that drops
    there is the short rest, not a stall."""
    groups = {}
    for ex in data.get("exercises", []):
        g = ex.get("supersetGroup")
        if g:
            groups.setdefault(g, []).append(ex["name"])
    return [names for names in groups.values() if len(names) > 1]


def format_exercise(ex):
    name = ex["name"]
    sets = ex.get("sets", [])
    is_bw = ex.get("bodyweight", False)
    ex_weight = ex.get("weight", 0)

    has_duration = any(s.get("duration", 0) > 0 for s in sets)

    if has_duration:
        parts = []
        for s in sets:
            dur = s.get("duration", 0)
            if dur > 0:
                parts.append(format_duration(dur))
            elif s.get("reps", 0) > 0:
                parts.append(str(s["reps"]))
        return f"{name} — {', '.join(parts)}"

    if is_bw:
        # Added load (+5kg) or assistance (-10kg) on a bodyweight lift, per set.
        if any(s.get("weight", 0) for s in sets) or any(s.get("warmup") for s in sets):
            return format_weighted(name, sets, bw=True)
        reps = group_reps_bw(sets)
        return f"{name} — bodyweight × {reps}"

    has_per_set_weight = any(s.get("weight", 0) > 0 for s in sets)

    if has_per_set_weight:
        return format_weighted(name, sets)

    if ex_weight and ex_weight > 0:
        reps = [str(s.get("reps", 0)) for s in sets if s.get("reps", 0) > 0]
        return f"{name} — {format_weight(ex_weight)}kg × {', '.join(reps)}"

    reps = group_reps_bw(sets)
    return f"{name} — bodyweight × {reps}"


def group_reps_bw(sets):
    reps = [s.get("reps", 0) for s in sets if s.get("reps", 0) > 0]
    return ", ".join(str(r) for r in reps)


def format_load(w, bw=False):
    if not bw:
        return f"{format_weight(w)}kg"
    if w == 0:
        return "bodyweight"
    return f"{'+' if w > 0 else '-'}{format_weight(abs(w))}kg"


def format_weighted(name, sets, bw=False):
    groups = []
    i = 0
    while i < len(sets):
        s = sets[i]
        w = s.get("weight", 0)
        warm = bool(s.get("warmup"))
        reps_at_weight = []
        while (i < len(sets) and sets[i].get("weight", 0) == w
               and bool(sets[i].get("warmup")) == warm):
            r = sets[i].get("reps", 0)
            if r > 0:
                reps_at_weight.append(str(r))
            i += 1
        if reps_at_weight:
            group = f"{format_load(w, bw)} × {', '.join(reps_at_weight)}"
            groups.append(group + (" (warm-up)" if warm else ""))

    return f"{name} — {', '.join(groups)}"


def append_to_log(entry_text):
    """Append the session's block, or replace the block already logged for the same date
    and session: the phone page re-saves a session to correct it, and a correction must
    not log it twice. Only the header and the lines under it up to the first blank line
    are replaced, so a programming comment below the block survives."""
    with open(LOG, "r") as f:
        content = f.read()

    header = entry_text.split("\n", 1)[0]
    lines = content.split("\n")
    if header in lines:
        start = end = lines.index(header)
        while end < len(lines) and lines[end].strip():
            end += 1
        lines[start:end] = entry_text.split("\n")
        with open(LOG, "w") as f:
            f.write("\n".join(lines))
        return "replaced"

    baseline_marker = "<!-- Baseline at handover"
    if baseline_marker in content:
        pos = content.index(baseline_marker)
        before = content[:pos].rstrip()
        after = content[pos:]
        new_content = before + "\n\n" + entry_text + "\n\n" + after
    else:
        new_content = content.rstrip() + "\n\n" + entry_text + "\n"

    with open(LOG, "w") as f:
        f.write(new_content)
    return "appended"


def load_rx():
    """The prescriptions: rx.json, which the page renders and the re-prescription edits."""
    try:
        with open(RX_FILE, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, json.JSONDecodeError) as e:
        print(f"Could not read rx.json: {e}", file=sys.stderr)
        return None


def dump_rx(rx):
    """rx.json's layout: one key per line, except lists of plain values and small objects
    of plain values (the schedule, a football slot), which stay on one line. Long strings
    stay whole on their line, so an edit can find them. represcribe.py finish rewrites the
    file this way, so a hand edit's layout never matters."""
    def plain(v):
        return not isinstance(v, (dict, list))

    def one(v):
        return json.dumps(v, ensure_ascii=False, separators=(", ", ": "))

    def out(v, pad):
        inner = pad + "  "
        if isinstance(v, dict):
            if not v:
                return "{}"
            if all(plain(x) for x in v.values()) and len(one(v)) <= 130 and len(v) <= 8:
                return one(v)
            rows = [f"{inner}{json.dumps(k, ensure_ascii=False)}: {out(x, inner)}" for k, x in v.items()]
            return "{\n" + ",\n".join(rows) + "\n" + pad + "}"
        if isinstance(v, list):
            if all(plain(x) for x in v):
                return one(v)
            return "[\n" + ",\n".join(inner + out(x, inner) for x in v) + "\n" + pad + "]"
        return json.dumps(v, ensure_ascii=False)

    return out(rx, "") + "\n"


def build_state(data, rx):
    state = {}
    state["_generated"] = datetime.now().strftime("%Y-%m-%dT%H:%M:%S")
    state["_by"] = "drain.py"

    state["last_session"] = {
        "date": data["date"],
        "type": data.get("session_id", ""),
        "name": data.get("session", ""),
        "exercise_count": len(data.get("exercises", [])),
    }
    if supersets(data):
        state["last_session"]["supersets"] = supersets(data)

    top_sets = []
    for ex in data.get("exercises", []):
        sets = ex.get("sets", [])
        best_rep = max((s.get("reps", 0) for s in sets), default=0)
        w = ex.get("weight", 0)
        if ex.get("bodyweight"):
            loads = [s.get("weight", 0) for s in sets if s.get("weight", 0)]
            w = "BW"
            if loads:
                top = max(loads, key=abs)
                w += f"{'+' if top > 0 else '-'}{format_weight(abs(top))}"
        top_sets.append({
            "name": ex["name"],
            "weight": w,
            "best_reps": best_rep,
            "set_count": len(sets),
        })
    state["last_session"]["top_sets"] = top_sets

    state["next_session"] = {}
    if rx and "sessions" in rx:
        apply_rx(state, rx)

    state["flags"] = build_flags(data)
    refresh_review(state, rx)

    return state


def refresh_review(state, rx):
    """From log.md as it stands (review.py): `next_session`, the one he's owed after the
    newest lift; `last_done` per session, which the widget's picker reads; and `review`,
    the per-slot load review the page and the nightly brief show. Run after every drain and
    every re-prescription, so none of them lags the log or RX."""
    log = review.read_log(LOG)
    done = review.last_done(log)
    state["last_done"] = done
    if done:
        sid, when = review.next_after(log, max(done.values()), rx)
        state["next_session"] = {"type": sid, "name": SESSION_NAMES.get(sid, sid), "expected_date": when}
    if rx and "sessions" in rx:
        state.pop("review", None)              # last, so the top of the file stays the briefing
        state["review"] = review.review(log, rx)


def write_state(state):
    """state.json: indented, except `review`, one slot per line, at the end. It is for the
    page and the nightly brief; a logging session can stop reading at it."""
    rev = state.get("review")
    body = {k: v for k, v in state.items() if k != "review"}
    text = json.dumps(body, indent=2, ensure_ascii=False)
    if rev is not None:
        parts = []
        for sid, rows in rev.items():
            inner = ",\n".join("      " + json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in rows)
            parts.append(f"    {json.dumps(sid)}: [\n{inner}\n    ]")
        text = text[:-2] + ',\n  "review": {\n' + ",\n".join(parts) + "\n  }\n}"
    with open(STATE, "w", encoding="utf-8") as f:
        f.write(text + "\n")


def apply_rx(state, rx):
    """Copy the prescriptions from RX into state.json. Also run after an unattended
    re-prescription (represcribe.py), so state.json never lags the page."""
    slots = {}
    for sid, sdata in rx["sessions"].items():
        slot_list = []
        for ex in sdata.get("exercises", []):
            entry = {
                "name": ex["name"],
                "type": ex.get("type", "rotate"),
                "sets": ex.get("sets", 3),
                "reps": ex.get("reps", ""),
                "load": ex.get("load", 0),
                "unit": ex.get("unit", "kg"),
            }
            if ex.get("alts"):
                entry["alts"] = ex["alts"]
            slot_list.append(entry)
        slots[sid] = slot_list
    state["slots"] = slots
    state["rx_asof"] = rx.get("asof", "")
    state["rx_after"] = rx.get("after", "")
    state.pop("row_protocol", None)


def build_flags(data):
    flags = []
    for ex in data.get("exercises", []):
        name = ex["name"]
        sets = ex.get("sets", [])
        if "Pull Up" in name:
            total = sum(s.get("reps", 0) for s in sets)
            top = max((s.get("reps", 0) for s in sets), default=0)
            flags.append(f"Pull-up: top set {top}, total {total}")

    return flags


def build_editorial(data, state):
    lines = []
    lines.append(f"Session: {data['date']} {data.get('session', '')}")
    lines.append(f"Exercises: {len(data.get('exercises', []))}")
    for names in supersets(data):
        lines.append(f"Superset: {' + '.join(names)}")

    nxt = state.get("next_session", {})
    lines.append(f"Next: {nxt.get('name', '?')} ({nxt.get('expected_date', '?')})")

    if state.get("flags"):
        lines.append("Flags:")
        for f in state["flags"]:
            lines.append(f"  - {f}")

    return "\n".join(lines)


def last_logged_date():
    try:
        with open(STATE) as f:
            return json.load(f)["last_session"]["date"]
    except (OSError, ValueError, KeyError):
        return ""


def main():
    files = find_inbox_files()
    if not files:
        print("Inbox empty — nothing to drain.")
        return

    rx = load_rx()

    for path in files:
        fname = os.path.basename(path)
        print(f"Draining {fname}...")

        data = parse_inbox(path)
        entry = to_log_entry(data)
        print(f"  → {append_to_log(entry)} in log.md")

        # His own workout ("Own: <name>", a class or the gym with others) is logged but sits
        # beside the programme like football: never last_session, never a re-prescription.
        if data.get("session_id") == "own":
            with open(STATE) as f:
                state = json.load(f)
            own = data.get("own") or {}
            state["last_own"] = {"date": data["date"], "name": own.get("name", ""),
                                 "minutes": own.get("minutes"), "effort": own.get("effort"),
                                 "exercises": [ex["name"] for ex in data.get("exercises", [])]}
            write_state(state)
            print(f"  → state.json last_own updated")
            print(f"\n{entry}\n")
            print(f"Files to commit: log.md, state.json")
            print(f"Files to delete: {fname}")
            print(f"Commit subject: log: {data['date']} {data.get('session', 'Own')}")
            continue

        # Football sits beside the lifts in state.json, never in last_session: that is
        # the lift re-prescription works from.
        if data.get("session_id") == "football":
            with open(STATE) as f:
                state = json.load(f)
            state["last_football"] = dict(data.get("football", {}), date=data["date"],
                                          notes=data.get("notes", ""))
            write_state(state)
            print(f"  → state.json last_football updated")
            print(f"\n{entry}\n")
            print(f"Files to commit: log.md, state.json")
            print(f"Files to delete: {fname}")
            print(f"Commit subject: log: {data['date']} Football")
            continue

        state = build_state(data, rx)
        if data["date"] >= last_logged_date():
            write_state(state)
            print(f"  → state.json updated")
        else:
            print(f"  → state.json kept: a correction to an older session")

        editorial = build_editorial(data, state)
        print()
        print("--- editorial summary ---")
        print(editorial)
        print("---")
        print()
        print(f"Files to commit: log.md, state.json")
        print(f"Files to delete: {fname}")
        print(f"Commit subject: log: {data['date']} {data.get('session', '')}")


if __name__ == "__main__":
    main()
