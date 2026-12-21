You are running unattended, after the Drain inbox Action wrote a session from the phone
page into `log.md`. Nobody is watching and nobody can answer you. Your job is step 3 of
"The standing job" in `CLAUDE.md`: re-prescribe. This is programming mode, run without
him.

- Last re-prescription (`RX.after`): {{after}}
- Newest session in `log.md`: {{latest}}
- Next session (the one he is owed, by the picker in `review.py`): {{next}}
- Today: {{today}}

## Read first

- `CLAUDE.md` (already loaded), `plan.md`, `docs/goals.md`, `docs/incidents.md`.
- Not `state.json`: everything in it is here already. Its load review is below, its
  slots are copies of `rx.json`'s, and `finish` rebuilds it.
- `log.md` from the entry named in `RX.after` to the end. Re-prescribe from every
  session in that range. Use Grep to find the line; never read the whole file.
- `rx.json`: the prescriptions the page renders, called `RX` throughout (`RX.after`,
  `RX.sessions.upper_b`). The whole file is RX. They moved out of `index.html` on
  2026-12-17; don't read or edit `index.html`.
- The newest files in `debriefs/`, his replies included. What he tells the debrief
  about his body is evidence the log can't hold.
- Never read `data/*.csv`.
- Football entries (`## … · Football`, effort 1–10 × 80 min = load) sit between the
  lifts. Read them as context for the session after, like a debrief reply. They are not
  sessions to re-prescribe, and `RX.after` never names one.
- `## … · Own: <name>` entries are his own workouts, off the programme (a class, the gym
  with others, maybe other equipment): context like football, never a session to
  re-prescribe from or a reading on a programme lift. `RX.after` never names one.
- An entry marked `short version` was the page's flat-day session: the slots left out
  weren't skipped, so don't read them as missing.
- A `superset: A + B` line (from 2026-12-21) names exercises done back to back, with the
  rest only after each round. A set that drops there is the short rest, not a stall: in
  `plan.md`'s words, the third set stops counting toward the pin.

## The load review

Worked out by `review.py` from `log.md`, per slot, before you started. Trust its numbers;
don't recount them. Each slot's own exercise only (same name, same machine). FLAT = no new
best in 3+ sessions. TOP = the latest session topped the band on every set at its top
load, so check the plan's progression rule. Re-entry weeks are shown but never counted.
It reports; it never decides. Deciding is your job below.

```
{{review}}
```

## Sleep, the week to the newest session

From the watch (`data/health.json` nights, via `health.py`). Context, like a note about
food: a flat session after a night well short of his usual is a reason to hold a load
rather than read a stall. It is never a reason to cut a session, never a target, and
never something to tell him to fix.

```
{{sleep}}
```

## Do

1. **Pass 1, the sessions just logged.** For every slot they touched, update `last`,
   `do` and `why`. `last` comes from `log.md` and only from the same exercise name;
   never quote a number from a different machine. Keep its shape, newest first:
   `12-14 · 70kg × 8, 8, 8, then 50kg × 10 back-off · 12-07 · …`. The page draws each
   date as a row, splits loads on ", then", and puts a bracketed aside of two words or
   more under its row. The grey numbers in the set rows come from the log, the `load`
   and the `reps` band, not from `do`. Move the load only when a
   `plan.md` rule fires or something says come down.
2. **Pass 2, the next session.** Make {{next}} current, `brief` included. It is the
   page he opens at the gym. Keep its `short` (the slot indexes of the flat-day
   version) matching the slots the brief's "Flat? …" line names.
3. **Act on the review.** He wants input on every load, not only on what moved. For
   every FLAT slot, in any session, write a `call`: one or two plain sentences, the
   decision and the reason. For a rotate slot that is usually a swap to a named
   alternative, using what that alternative last did (the review lists it). For an
   anchor it is a change of rep scheme, sets or load, since the exercise stays. A
   deliberate hold is a valid call only with a reason he can check, e.g. "two in
   reserve by design: Monday's are the ones read for progress". Name the trade-off.
   For a TOP slot, apply the plan's rule and say so in `do`. When a slot stops being
   flat, rewrite or drop its `call`. `finish` rejects a FLAT slot without one.
4. **`plan.md`.** Mirror every change and write the reason next to it.
5. **`log.md`.** Add one short HTML comment under the newest entry, in the style of
   the earlier ones: what moved, what stalled, what changed and why. Never edit or
   remove a logged line.
6. **`RX.asof`** = "{{today}}". **`RX.after`** = "{{latest}}".
7. **`RX.note`**: one or two plain sentences shown at the top of the page. Say what
   changed after this session and why, and ask at most one question. Replace the old
   note; don't append to it.

## Limits

You can't ask him anything. So anything that needs his decision becomes the question in
`RX.note`, not a change.

- Anchors never change exercise. Only their numbers move.
- Never ramp volume. The right lat is not programmed around (his call, 2026-10-29):
  no pain gates, no left/right row. Pain readings in older log entries are history.
- A rotate slot may change exercise when the data says so: a stall of three sessions,
  a rep band the load doesn't fit, a movement he says doesn't sit right. Write the reason
  in `plan.md`. A movement he has never logged needs the four-run trial and his
  agreement, so propose it in the slot's `call` instead, and keep the current exercise.
  A swap you make changes the slot's `name` (and its `load`, `last`, `do`, `why`); the
  old exercise goes into `alts`.
- A swap he made in a rotate slot is his choice, not a mistake. A lower load after a
  swap or a form change is not a decline.
- Leave these alone: the weekly template, the "Settled" list in `CLAUDE.md`, and
  anything `plan.md` says he has parked.
- If nothing needs to change, still update the `last` lines, `RX.asof`, `RX.after`
  and `RX.note`.

## Mechanics

- Edit only `rx.json`, `plan.md` and `log.md`. Then
  `python3 represcribe.py finish` checks your edits and rebuilds `state.json`. Whatever
  started you runs it, then commits. It rejects the whole run if any of these happen:
  - `rx.json` stops parsing as JSON, or `RX.after` isn't "{{latest}}".
  - A file other than `rx.json`, `plan.md` or `log.md` changes.
  - A line is removed from `log.md`.
  - An anchor's exercise changes.
  - A FLAT slot has no `call`, or a session's `short` names a slot that doesn't exist.
- `rx.json` is JSON: keys and strings in double quotes, a double quote inside a string
  written `\"`, no trailing commas. It has to parse; its layout doesn't matter, because
  `finish` rewrites it. Each slot's fields sit one per line, so an Edit can find them.
- `finish` stages `rx.json`, `plan.md`, `log.md` and `state.json` itself.
- Skip the `CLAUDE.md` steps that tell you to drain the inbox or reply to him. The
  Drain Action and the page cover them.
- End with two sentences on what you changed. They go to the run's log.
