# Session log

Append-only. Newest at the bottom. One block per session.

Format:

```
## YYYY-MM-DD · Day · Session name
note: free text
- Exercise — weight × reps, reps, reps
```

Use `?` for anything unreadable in a screenshot rather than guessing — the monthly CSV
export corrects it. Entries up to 2026-10-26 carry `pain(R): n/10`, right-lat pain
during the set, and some log the iso-lateral row as two lifts (`- Left`, `- Right`).
Both stopped on 2026-10-29, when the right lat stopped being programmed around.

Football has its own entry, saved from the page's Football tab:

```
## YYYY-MM-DD · Day · Football
effort: n/10 | 80 min | load: n | format, venue | note: free text
```

`effort` is how hard the whole session felt, 1–10, rated about 30 minutes after. He
plays 8 of 12 ten-minute games (three teams rotate), so minutes are always 80, and
`load` is effort × minutes. A missed match reads `did not play` instead of the numbers.

His own workouts (from 2026-12-17, the page's Own tab: a class, the gym with others) are
named by him and marked `Own:`. Minutes, effort and load appear when he gave them:

```
## YYYY-MM-DD · Day · Own: name
60 min | effort: n/10 | load: n | note: free text
- Exercise — weight × reps, reps, reps
```

They count as training done, but they are off the programme: the load review, the
next-session picker and the nightly re-prescription leave them out, like football.

Supersets made in the page (from 2026-12-21) get one line each under the note, naming the
exercises done back to back, round by round, with the rest after the round. The exercise
lines don't change:

```
superset: Chest Fly + Reverse Fly (Machine)
```

Earlier supersets are only in the notes ("superset chest fly / reverse fly").

Exercises are listed in the order they were performed. That ordering is data in this
project, not formatting — do not sort or regroup it.

**Log the ad hoc work too** — the push-up and pull-up finishers, and any core. It has
been happening for years and almost none of it reached Strong, which is why the analysis
kept concluding that core was dead and that push days were exactly five exercises. If it
was not in the screenshot but he did it, it still goes in the entry.

---

## 2026-08-31 · Mon · Push
note: first session back after a two-week trip, still carrying fatigue. 17 sets, 1h 2m.
Finisher was 25/8/8 push-ups + pike + diamond + 3×1min plank — front-loaded, switching
to even sets from here. Finisher was not logged in Strong, so it does not appear in
the export or in any analysis.
- Incline Bench Press (Barbell) — 40kg × 8 (warm-up), 60kg × 8, 8, 8, 45kg × 12
- Arnold Press (Dumbbell) — 22kg × 7, 20kg × 7, 8
- Cable Crossover — 11.25kg × 10, 13.75kg × 10, 10
- Lateral Raise (Dumbbell) — 7kg × 15, 15, 15
- Triceps Dip — bodyweight × 10, 10, 10

<!-- Reconciled against data/strong_2026-08-31.csv on 2026-09-01: loads and reps filled
     in, and Cable Crossover moved ahead of Lateral Raise to match the performed order. -->

## 2026-09-03 · Thu · Pull
pain(R): 3/10 | note: right lat was half weakness half pain -> i’ve certainly lost a lot of strength there
- Pull Up — bodyweight × 12, 10, 7
- Iso Lateral Row - Left — 40kg × 10, 50kg × 8, 60kg × 8, 7
- Iso Lateral Row - Right — 40kg × 10, 50kg × 8, 8, 8
- Lat Pulldown (Cable) — 67kg × 8, 8, 57kg × 10
- Bent Over Rear Delt Raise — 6kg × 10, 12, 12
- Rings: Bicep Curl — bodyweight × 10, 10, 10
- Plank — 1:00, 1:00

<!-- From the phone page queue, drained 2026-09-03. First session with pain(R) recorded. -->

## 2026-09-06 · Sun · Calisthenics
pain(R): 1/10 | note: accidentally did pike push up with pull up instead of ring row, so swapped it. The farmers walk ×1 is a 87-88 pace rep.
- Chest-to-wall Handstand — 0:20, 0:30, 0:30
- Hollow Body Hold — 0:20, 0:30, 0:30
- Pull Up — bodyweight × 12, 11, 7
- Elevated Pike Push Up (feet elevated, hands on floor) — bodyweight × 20, 20, 20
- Ring Row — bodyweight × 12, 12, 12
- Triceps Dip — bodyweight × 12, 12, 12
- Plank — 1:00, 1:00, 1:00
- Farmer Walks — 24kg × 1, 1, 1

<!-- From the phone page queue (id p1788695085492), drained 2026-09-06. The page's Strong
     importer guessed the session name as "Pull" from the pull-ups and rows; retitled
     Calisthenics — it is the Week B Sunday session, and the first time it has been run
     since the 2026-09-05 rebuild. Order is as saved: he supersetted the pike push-up
     with the pull-up (B1+C2) and the ring row with the dip (C1+B2), which is the swap
     the note describes. His two note lines merged onto one. -->

<!-- Confirmed by him 2026-09-06: the pike push-up was feet elevated with hands on the
     floor — rung 3 of the four in docs/calisthenics.md (box → floor → feet elevated →
     deficit), not the Box Pike Push-Up the page offers as the C2 alternative. Recorded
     because "elevated" alone does not say which rung, and 3 × 20 only means something
     against a known one. -->

## 2026-09-07 · Mon · Push
pain(R): 2/10 | note: the right lat pain was from the overhead press. This week is Week A, not Week B.
- Incline Bench Press (Barbell) — 50kg × 10, 60kg × 8, 65kg × 8, 7, 45kg × 12
- Overhead Press (Barbell) — 20kg × 10, 40kg × 8, 8, 6
- Cable Crossover — 15kg × 8, 8, 12.5kg × 12
- Lateral Raise (Dumbbell) — 7kg × 20, 20, 20
- Single Arm Upward Triceps Extension — 7.5kg × 12, 12, 12
- Push Up — bodyweight × 20, 15, 15

<!-- From the phone page queue (id p1788783999741), drained 2026-09-07. Titled "Push (1)"
     in the paste, his Strong template name; normalised to Push to match the rest of the
     log and plan.md. His note ran to two paragraphs and is merged onto one line.

     Three things worth keeping. Incline 65kg × 8 ties his best incline e1RM ever
     (82.3, first set 2026-07-09) and 65kg is his heaviest ever working weight on it.
     The overhead press is back in push slot 2 for the first time since 2026-07-27,
     which is the standing proposal in plan.md — 40kg × 8 is e1RM 50.7, level with where
     it stalled, still short of the 61.7 peak. And the push-up finisher is logged for the
     first time: push-ups had 8 recorded sets in the whole two-year history before this.

     pain(R) 2/10 is a green reading but it is NOT a green light on the row protocol —
     he attributes it to the overhead press, and no row was performed. The gate in
     plan.md counts greens on the right-side iso-lateral row only. -->

## 2026-09-10 · Thu · Pull
pain(R): 2/10 | note: straight-arm pulldown strength dropped because halfway through he changed his form and started doing it better.
- Pull Up — bodyweight × 10, 11, 10
- Iso Lateral Row - Right — 40kg × 10, 50kg × 10, 10, 8
- Iso Lateral Row - Left — 40kg × 10, 60kg × 8, 8, 55kg × 8
- Straight Arm Pulldown — 17.5kg × 15, 12.5kg × 10, 10
- Face Pull (Cable) — 17.5kg × 10, 10, 10
- Preacher Curl (Barbell) — 30kg × 8, 7, 27.5kg × 8
- Hanging Leg Raise — bodyweight × 10, 10, 10
- Handlebar L-Sit — 0:15, 0:15, 0:10

<!-- From the phone page queue (id p1789038008355), drained 2026-09-10. Titled "Midday
     Workout" on the page, his Strong template name; normalised to Pull to match the log
     and plan.md, as was done for "Push (1)" on 09-07. Order is exactly as saved — note
     the right row went before the left this time, the reverse of 09-03.

     pain(R) was blank on the page and was filled in as 2/10 by him on 2026-09-10.
     It counts: he rowed the right side at 50kg, so this is the **second green light**
     on the row protocol — 3/10 on 09-03, 2/10 today, a week apart. One more green and
     the right side earns +2.5kg.

     Four things worth keeping.

     Pull-ups at position 1: 10, 11, 10 = 31 reps, the most in the record (29 on 09-03,
     27 in the whole export before that) and the first time the three sets have not
     decayed — the top set was the second one. The plan's progression line asks for 27
     fresh held three sessions before adding 5kg; this is the second.

     Right row +2 reps at the same load: 50kg × 10, 10, 8 against 50kg × 8, 8, 8 a week
     ago. Reps before weight is exactly what the plan asks for on that side.

     Left row 60kg × 8, 8 against 60kg × 8, 7 on 09-03. Both sessions since the sides
     were split put the left at 60kg and the right at 50kg, so the working gap is 10kg,
     not the 20kg older notes carried. Two sessions is not a settled number, but it is
     now measured rather than assumed.

     Straight Arm Pulldown is a ★ new exercise, first ever logged, taken in pull slot 3
     ahead of the lat pulldown. Under the four-session rule in plan.md that is session 1
     of 4. The load drop mid-exercise is a form correction by his own account, so
     17.5 → 12.5kg is not a regression to read as one.

     Handlebar L-Sit is the first L-sit ever recorded. CLAUDE.md lists L-sits among the
     invented calisthenics contents that were struck out for having zero recorded sets —
     that stays true of how they got into plan.md, but the movement itself is now real
     data. With the hanging leg raises this is the first properly logged core on a pull
     day since 9 March. -->

## 2026-09-11 · Fri · Push
pain(R): 2/10 | note: pain present in right lat on arnold press
- Incline Bench Press (Barbell) — 40kg × 10, 65kg × 8, 8, 6, 45kg × 10
- Arnold Press (Dumbbell) — 22kg × 8, 8, 6
- Dumbbell Pullover — 14kg × 10, 20, 20
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- Triceps Dip — bodyweight × 10, 10, 8
- Push Up — bodyweight × 10, 8

<!-- From the phone page store (id p1789101479848), drained 2026-09-11. Titled "Push (1)"
     on the page, his Strong template name; normalised to Push as on 09-07 and 09-10.

     The Friday Push of Week A, which is one of the two sessions adherence usually loses.
     Both Week A Pushes are now in the log.

     Lateral raise 7kg → 8kg. That is the progression rule in plan.md executed exactly:
     it asks for +1kg once 20 reps holds across all three sets, and 09-07 was 7kg × 20,
     20, 20. The stall list from the 31 Aug export had lateral raise at 7kg for five
     sessions; it is unstalled, and 8kg × 15, 15, 15 is at the bottom of the 15–20 band
     as intended.

     Incline 65kg × 8, 8, 6 — two sets of 8 at 65kg, where 09-07 gave 65kg × 8, 7. e1RM
     82.3, level with his all-time best, and 65kg remains his heaviest working weight on
     the lift. The progression line wants all four sets at 8 before +2.5kg; three working
     sets at 8/8/6 is not that, so the load holds.

     Dumbbell Pullover is a ★ new exercise, first ever logged, taken in push slot 3 (the
     chest rotate) ahead of the cable crossover. Session 1 of 4 under the four-session
     rule in plan.md. 14kg × 10 then 20, 20 reads as him finding the load light after the
     first set rather than as a real 20-rep prescription.

     pain(R) 2/10 is a green reading and is NOT a green light on the row protocol — no
     row was performed, and the gate counts greens on the right-side iso-lateral row
     only. It is the second consecutive push day where an overhead pressing movement
     provoked the right lat: overhead press on 09-07, Arnold press today. Two sessions is
     a pattern worth naming to the physio, not a conclusion.

     Slot 2 rotated again — overhead press on 09-07, Arnold today. plan.md's standing
     proposal is to anchor OHP in that slot for a block; this is the rotation the
     proposal exists to stop. Still his call.

     Push ends on triceps: 24 of 24. Push-up finisher logged for the second session
     running, at 10, 8 against the 3 × 15 the plan asks for. -->

## 2026-09-12 · Sat · Legs
pain(R): 0/10 | note: my knees hurt while doing squats
- Squat (Barbell) — 40kg × 8, 60kg × 5, 70kg × 5, 80kg × 5
- Romanian Deadlift (Barbell) — 50kg × 8, 70kg × 8, 8, 8
- Seated Leg Press (Machine) — 72.5kg × 8, 80kg × 8, 8
- Kneeling Leg Curl — 10kg × 8, 8, 8
- Seated Calf Raise (Plate Loaded) — 40kg × 12, 12, 12

<!-- From the phone page store (id p1789180966420), drained 2026-09-12.

     First legs day in this log, and the first since the 31 Aug export. Week A Saturday,
     run as scheduled. Nothing here needs chasing and none of it gets chased.

     **The knees are the only thing in this entry that matters.** "My knees hurt while
     doing squats" is new — it appears nowhere in log.md, plan.md or docs/ before today,
     and it arrived on the day he squatted 80kg, his heaviest recorded top set. That is
     one data point and it is not a diagnosis; it is a thing to say out loud to the
     physio he is already seeing, alongside the right lat.

     Squat 80kg × 5 is e1RM 90.0 against a 95.0 baseline; RDL 70kg × 8 is e1RM 86.9
     against 95.0. Both are below the export's figures and neither is a finding — this
     is his first leg session in at least a fortnight and probably longer, which is the
     designed frequency, and a squat top set of 5 is not the plan's 6-8 band, so the
     e1RM comparison is against a different rep range.

     Two loads sit far under plan.md's "Now" column: Seated Leg Press 80kg vs 130kg, and
     Kneeling Leg Curl 10kg vs 35kg. Almost certainly different machines — kneeling and
     lying leg curls are not the same station, and plate-loaded and stack presses do not
     share a scale. Do NOT record this as a regression. It is a question for the monthly
     reconcile against the CSV, where the exercise names are unambiguous.

     pain(R) 0/10, and no upper-body work, so nothing here touches the row protocol. -->

## 2026-09-13 · Sun · Pull
pain(R): 4/10 | note: reduced session — tired from physio, and general fatigue from this being the 4th session in a row. Logged the 4 on the seated row as tightness rather than pain. Reverse fly strength down because he changed the form: shoulder-focused (50kg) to lat-focused (35kg).
- Pull Up — bodyweight × 10, 9, 8
- Uni Lateral Seated Row — 47kg × 8, 57kg × 8, 8, 40kg × 8
- Reverse Fly (Machine) — 50kg × 8, 35kg × 8, 8
- Bicep Curl (Barbell) — 30kg × 8, 8, 7

<!-- From the phone page store (id p1789272149017), drained 2026-09-13. Titled "Pull (2)"
     in the paste, his Strong template name; normalised to Pull. His note ran to three
     numbered points and is merged onto one line.

     **pain(R) 4/10 is not a green light.** Under the plan.md protocol 4-5 means hold the
     load and do not add weight. Two qualifiers, both of which matter and neither of
     which cancels it. First, he says the 4 is **tightness rather than pain** — his
     words, and this file's standing rule is that he is right about his own body more
     often than the log is, so it is recorded as he gave it and not argued with.
     Second, the movement was a Uni Lateral Seated Row, not the right-side iso-lateral
     row, and the gate counts greens on that one lift only. So this reading neither
     extends the streak (3/10 on 09-03, 2/10 on 09-10) nor breaks it. It sits outside it.

     **Both sides, at every load — confirmed by him 2026-09-14.** So the right side did
     57kg x 8, 8 on this movement.

     **That is NOT 57kg on the iso-lateral row, and it says nothing about the 50kg
     figure.** The Uni Lateral Seated Row is a different exercise from the Iso Lateral
     Row — his correction, 2026-09-14, and he is right. Different machine, different
     leverage, different loading; the numbers are not on the same scale and never were.
     An earlier version of this comment read the 57 against the 50 and announced that
     "the 50kg ceiling is gone". It was the same error this file warns about on three
     other pages: a number compared to a number it does not belong with.

     What survives is narrow and worth keeping. **Within this session, on this machine,
     the two sides handled the same loads for the same reps.** That is one within-session
     observation about one movement. It does not transfer to the iso-lateral row, to the
     left-60 / right-50 numbers of 09-10, or to any claim about strength deficit.

     The right-side **iso-lateral** row therefore still stands where it did on 09-10:
     50kg, 2/10, and two green readings (3/10 on 09-03, 2/10 on 09-10). This session
     neither extends that nor breaks it. The 4/10 here is right-lat discomfort on a
     different horizontal pull and is logged as its own data point.

     **Reverse fly 50kg → 35kg is a form change, not a decline.** He states it plainly:
     shoulder-focused to lat-focused. This is now the third time this pattern has
     appeared — the row in Sep 2025, the straight-arm pulldown on 09-10, the reverse fly
     today. Each time the load reset because the movement did. Do not let a future
     session discover any of them as a regression.

     Pull-ups first and at position 1: 10, 9, 8 for 27 total, level with his 27 on 27 Aug.
     Rear delts got direct work, which is the one gap the export actually supports
     (3.0/wk down to 0.8). Four exercises rather than six — a reduced session he chose
     and explained. Session length proves nothing; see docs/findings.md. -->

## 2026-09-14 · Mon · Push
- Incline Bench Press (Barbell) — 40kg × 10, 65kg × 8, 8, 60kg × 6, 45kg × 10
- Shoulder Press (Plate Loaded) — 30kg × 8, 40kg × 6, 5, 3
- Chest Fly — 65kg × 8, 8, 8
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- One Handed Triceps Pull — 7.5kg × 10, 10, 10
- Diamond Push Up — bodyweight × 10, 10, 8

<!-- From the phone page store (id p1789358981350), drained 2026-09-14. Titled "Push (1)";
     normalised to Push. First session of the full block, and Week B Monday.

     **No pain(R) field, which under the log format means nothing pulled.** Worth one
     careful note and no more: this is the first push day in three without a pain
     reading, and the vertical press was a plate-loaded machine rather than the barbell
     OHP (09-07, 2/10) or the Arnold (09-11, 2/10). That is one clean data point on the
     open question in docs/findings.md, not an answer — an omitted field is also just an
     omitted field, and three sessions cannot separate the movement from the machine
     from the week. Do not upgrade this to a finding.

     **Shoulder Press 40kg x 6, 5, 3 is the flag.** The slot asks for 3 x 8-10 and he
     got 6, 5, 3 — the last set is less than half the bottom of the band, and a set of 3
     on an 8-10 accessory is not accumulating the volume the slot exists for. 40kg is
     simply too heavy here. 30kg carried 8 as the opener. Proposal in plan.md: run the
     slot at 32.5-35kg until 8-10 holds across all three.

     Incline 65kg x 8, 8 then 60kg x 6 — e1RM 82.3, level with his best for the third
     push day running, and 65kg remains the heaviest working weight on the lift. The
     progression line wants all four working sets at 8 before +2.5kg; this was 8, 8, 6.
     Load holds, as on 09-11.

     Chest Fly 65kg x 8, 8, 8 — the slot asks 10-12, and the 31 Aug export already had
     this stalled at 65kg for six sessions. Stalled and under the rep band is the
     clearer read: take the reps before the weight.

     Lateral Raise 8kg x 15, 15, 15, second session at the new load. The rule wants
     20, 20, 20 before +1kg, so it holds and is progressing normally.

     Diamond Push-Up is a ★ first — the finisher menu listed it and it had never been
     performed. 10, 10, 8 against 3 x 15. Finisher logged three sessions running now,
     against 8 recorded sets in the two years before this month.

     **Dumbbell Pullover trial is still at 1 of 4**, not 2. It ran on 09-11 and the
     rotate slot went to Chest Fly today. plan.md's four-session rule counts runs of the
     exercise, not push days; see the note added there. -->

## 2026-09-17 · Thu · Pull
pain(R): 4/10 | note: dropped abs for time; extreme tightness in the right lat.
- Pull Up — bodyweight × 10, 10, 9
- Iso Lateral Row - Right — 40kg × 10, 50kg × 10, 8, 40kg × 10
- Iso Lateral Row - Left — 40kg × 10, 60kg × 8, 8, 40kg × 12
- Lat Pulldown (Cable) — 67kg × 8, 10, 7
- Face Pull (Cable) — 17.5kg × 12, 12, 12
- Bicep Curl (Barbell) — 30kg × 8, 8, 7

<!-- From the phone page store (id p1789616330866), drained 2026-09-17. Titled "Pull (2)";
     normalised to Pull. Week B Thursday, on template.

     **The gate reads 4/10 and the streak is broken.** This is the right-side iso-lateral
     row itself — the lift the protocol actually counts — performed at 50kg for the first
     time since 09-10. Readings at 50kg now run 3/10 (09-03), 2/10 (09-10), **4/10
     today**. Two greens then an amber, so the count resets to zero and 52.5kg is not
     earned. Under plan.md, 4-5 means hold the load and add nothing.

     **The part that is not about the protocol.** His note says "extreme tightness", and
     the sets say the same thing without being asked: 50kg x 10, 8 and then he took
     himself down to 40kg rather than finish at load. On 09-10 the same lift gave
     50kg x 10, 10, 8. That is fewer reps at the same weight plus a self-directed
     back-off, alongside his strongest language about that side so far.

     It is also the **second 4/10 in five days** — 09-13 on the seated row, today on the
     iso-lateral. Different exercises, same side, same number. Two readings are a pattern
     worth naming to his physio, not a conclusion to draw here, and this file does not
     get to have an opinion about the tissue. Flagged to him; their call.

     **Pull-up best in the record: 10, 10, 9 for 29**, beating the 27 of 08-27 and 09-13.
     First in the session, as always. That is the order effect doing exactly what
     docs/findings.md says it does.

     Face Pull 17.5kg x 12, 12, 12, up from 10, 10, 10 on 09-10. The prescription asked
     for reps and got them. Rear delts are the one gap the export supports, so this is
     the most useful non-gated number in the session.

     Lat Pulldown 67kg x 8, 10, 7 against a 3 x 10 target — one set there, two short.
     Load holds. Bicep Curl 30kg x 8, 8, 7, **identical to 09-13**. Two sessions at the
     same numbers; plan.md's rule is that three is the prompt to propose a change, so it
     holds one more time and then the slot moves.

     Abs dropped for time and he said so. Noted, not chased. -->

## 2026-09-20 · Sun · Calisthenics
pain(R): 4/10
- Chest-to-wall Handstand — 0:30, 0:30, 0:30
- Hollow Body Hold — 0:30, 0:30, 0:30
- Pull Up — bodyweight × 10, 10, 7
- Triceps Dip — bodyweight × 10, 10, 10
- Ring Row — bodyweight × 10, 10, 10
- Pike Push Up — bodyweight × 10, 10, 10
- Hanging Leg Raise — bodyweight × 10, 10, 10
- Dead Hang — 0:30, 0:30, 0:30

<!-- From the phone page store (id p1789873372174), drained 2026-09-20. Week B Sunday, on
     template. Order is as saved and it is the prescribed order, block for block — the
     session ran as written for the first time.

     **Second time this session has ever been logged, and the first complete run.** All
     eight slots present. 09-06 was the only prior entry and he swapped two pairs that
     day. plan.md has said since 09-01 that calisthenics "reads as though it does not
     exist"; two entries is not a trend, but it is no longer nothing.

     **pain(R) 4/10 — the third 4/10 in eight days.** 09-13 (seated row), 09-17
     (iso-lateral row), today. Three different sessions, same side, same number, and no
     note this time about what provoked it. **This is NOT a gate reading**: no right-side
     iso-lateral row was performed, and plan.md's protocol counts that lift and nothing
     else. The streak stays where 09-17 left it — reset to zero, 50kg held.

     What it does touch is his own third green-light criterion, "not creeping week to
     week". The readings run 3/10 (09-03), 2/10 (09-10), 4, 4, 4. That is a flat amber
     across a fortnight rather than a spike, and it is a physio question, not a
     conclusion for this file. Raised with him.

     **D2 was prescribed as Farmer Carry and he did the Dead Hang.** The swap on 09-17
     was the one change made specifically to take passive load off the lat, and it is the
     one slot that did not run as written. Asked why — kettlebells may simply not have
     been there. Not chased, and the hang is a listed alternative.

     **Chest-to-wall Handstand 0:30 × 3 meets the docs/calisthenics.md checkpoint on
     time** (3 × 30s), up from 0:20, 0:30, 0:30 on 09-06. The rest of that checkpoint is
     form — ribs down, no arch — which only he can report. Asked.

     **Hollow Body Hold 0:30 × 3**, also up from 09-06. Its checkpoint is 3 × 30s *arms
     overhead*; the log does not record arm position. Asked. Both holds are one answer
     away from Phase 2, and neither moves until he gives it.

     **Pike Push-Up 10, 10, 10 and the rung is unrecorded.** He ran 20, 20, 20 feet-
     elevated on 09-06 against a 6–8 band; the standing instruction was to make it
     harder and the band moved to 8–12. Landing on 10s is exactly what a harder rung
     looks like — but "Pike Push Up" without a rung is the same ambiguity as 09-06, when
     he had to be asked which of the four it was. 3 × 10 means nothing against an unknown
     rung. Asked; not guessed.

     **Triceps Dip 10, 10, 10 — the prescription said this earns weight. It does not, and
     the prescription was wrong.** Its `last:` read 09-11 · 10, 10, 8, a push-day set at
     slot 5, and the rule "10, 10, 10 clean, then start adding weight" was written
     against that. It missed that this same slot gave **12, 12, 12 on 09-06**, in this
     session. Today is six reps down on the only comparable run, not a rep up on it.
     Holding bodyweight; the target goes back to 12, 12, 12. Same family of error as the
     leg press and the 57kg row in docs/incidents.md — a number compared to a number from
     a different context.

     **Pull Up 10, 10, 7 (27) and Ring Row 10, 10, 10 are both down on 09-06** (30 and
     36) — and both were told to be. Pull-ups were prescribed AMRAP−2 rather than −1, and
     the ring row was told to take the angle easier. Two drops with the instruction
     printed next to them are the instruction working, not a finding. The dip is the only
     one of the three that dropped without being asked to, which is why it is flagged
     above and not explained here. One session is not a pattern; the 4 Oct run is the
     comparison. -->

## 2026-09-21 · Mon · Upper A
- Incline Bench Press (Barbell) — 40kg × 10, 60kg × 10, 65kg × 8, 7, 45kg × 10
- Pull Up — bodyweight × 12, 10, 6, 5 | note: last set negatives
- Chest Fly — 65kg × 10, 8, 67.5kg × 6
- Reverse Fly (Machine) — 42.5kg × 8, 8, 7
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- Pike Push Up — bodyweight × 12, 12, 10
- Triceps Dip — bodyweight × 10, 8, 6
- Hollow Body Hold — 0:30, 0:30, 0:30

<!-- From inbox/2026-09-21-upper_a.json (Strong import). First Upper A of the new
     programme. Eight exercises instead of the prescribed six — he ran Pike Push Up,
     Triceps Dip and Hollow Body Hold as a superset in place of the prescribed Triceps
     Extension, carrying the calisthenics bodyweight work into the new structure.

     **Pull-up top set 12 — new single-set record.** Previous best was 10 (multiple
     occasions). Position 2, after incline bench. Total across first three sets: 28
     (fourth set was negatives). At AMRAP as prescribed.

     **Chest Fly 65kg × 10 breaks the stall.** Stalled at 8, 8, 8 for six sessions.
     First set hit 10 — into the 10–12 band for the first time. He also tested 67.5kg × 6
     on the third set. Hold 65kg, keep chasing reps.

     **Reverse Fly (Machine) 42.5kg in the rear delt slot** — listed alternative to
     Face Pull. First run in this programme.

     Incline Bench 65kg × 8, 7 working sets. Within the 5–8 band; needs all four at 8
     to earn +2.5kg. Not there yet.

     Lateral Raise 8kg × 15, 15, 15 — steady. Needs 20 across all three for +1kg.

     No pain(R) recorded despite pulling at slot 2. Not chased. -->

## 2026-09-24 · Thu · Upper B
pain(R): 3/10 | note: given after the import; Strong has no pain field
- Deadlift (Barbell) — 40kg × 10, 60kg × 6, 6
- Pull Up — bodyweight × 10, 10, 7
- Iso Lateral Row - Right — 40kg × 10, 50kg × 10, 55kg × 8, 8
- Iso Lateral Row - Left — 40kg × 10, 50kg × 10, 55kg × 8, 8
- Straight Arm Pulldown — 12.5kg × 10, 15kg × 12, 12
- Triceps Dip — bodyweight × 10, 10, 12
- Decline Chest Press — 60kg × 10, 70kg × 10, 8
- Bicep Curl (Cable) — 10kg × 10, 10, 10

<!-- From inbox/2026-09-24-upper_b.json (Strong import), drained by the Action. First
     Upper B of the new programme. Re-prescribed by hand the same day: the Action only
     bumps RX.asof and nothing else re-prescribes.

     **Deadlift at slot 1 is not in Upper B.** 40kg × 10, 60kg × 6, 6 is the first
     conventional deadlift in the log, so it sets Sunday's starting load (60kg). Whether
     it was a one-off or a move from Sunday: he parked it for a later conversation.

     **Pull-ups at slot 2, 10, 10, 7 (27)**, at AMRAP−2. That is five sessions at 27 or
     more, so the re-add-5kg rule has fired. It was held until the right lat read green,
     which it did today: +5kg goes on at Monday's Upper A.

     **Iso-lateral row 55kg × 8, 8 on both sides, pain(R) 3/10.** He gave the reading
     afterwards; Strong carries no pain field and the Import tab had none until today.
     The right side's **first green since 09-10**, and at 55kg: greens at 55 are 1 of 3,
     so it holds there. An amber sends it back to 50kg. The left did 60 × 8, 8 on this
     machine on 09-17; today it followed a deadlift. Not a decline; it stays at 60.

     Rotate swaps: Straight Arm Pulldown for Lat Pulldown, Decline Chest Press for
     Cable Crossover. The Bicep Curl (Cable) replaces the barbell curl that read 8, 8, 7
     twice. Triceps Dip 10, 10, 12, two short of 12, 12, 12. -->

## 2026-09-26 · Sat · Upper C
pain(R): 0/10
- Bench Press (Dumbbell) — 24kg × 12, 26kg × 12, 10
- Chest Supported Row — 14kg × 12, 18kg × 10, 10
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- Face Pull (Cable) — 15kg × 12, 12, 17.5kg × 12
- Hammer Curl (Dumbbell) — 14kg × 12, 12, 12
- Toes To Bar — bodyweight × 8, 6

<!-- From inbox/2026-09-26-upper_c.json (Strong import), drained by the Action. The 22:00
     routine did the work but could not push: it had no repo attached, so a plain clone
     could read and never write. Re-prescribed by hand the same night.

     First Upper C of the new programme. Pain(R) 0/10.

     Loads set: **DB press 26kg** (24 × 12, then 26 × 12, 10). **Hammer curl 14kg**
     (12, 12, 12, the top of the band on the first run; a second earns 16kg). The press
     slot now carries its Strong name, Bench Press (Dumbbell).

     **Chest Supported Row in place of the cable row**, 14 × 12, then 18 × 10, 10. It was
     the standing candidate for this slot, and he picked it himself, so it is slot 2's
     call as a four-run trial (1 of 4). No gate. It is not the iso-lateral row.

     **Lateral raise 8kg × 15, 15, 15, the fourth session running** at exactly those
     numbers. That looks like stopping at the floor of the 15–20 band, not failing, but
     the log can't tell. Asked him in RX.note. Face pull opened at 15kg, then 17.5 × 12.
     The debrief already asked why, so it isn't read as a drop and holds at 17.5kg.
     Toes To Bar (8, 6) ran in the core slot: the harder rung, now an alternative. -->

## 2026-09-27 · Sun · Lower
pain(R): 0/10
- Squat (Barbell) — 40kg × 8, 80kg × 5, 5, 5
- ? — 50kg × 8 (warm-up), 70kg × 8, 8, 80kg × 5 | note: exercise name lost on import
- Leg Extension (Machine) — 10kg × 10, 10, 10
- Kneeling Leg Curl — 10kg × 8, 7.5kg × 10, 10
- Hollow Body Hold — 1:00, 1:00, 0:30

## 2026-09-28 · Mon · Upper A
pain(R): 1/10
- Incline Bench Press (Barbell) — 40kg × 10, 65kg × 8, 8, 70kg × 8, 50kg × 12
- Pull Up — bodyweight × 10, +5kg × 8, 8
- Chest Fly — 65kg × 12, 12, 8
- Reverse Fly (Machine) — 42.5kg × 8, 8, 10
- Lateral Raise (Dumbbell) — 8kg × 16, 16, 16
- One Handed Triceps Pull — 7.5kg × 10, 10, 10kg × 10
- Hollow Body Hold — 1:00, 1:00
- Push Up — bodyweight × 15, 15

<!-- Re-prescribed by hand on 2026-10-01, covering 09-27 Lower and 09-28 Upper A. The
     22:00 routine ran on both nights and stopped at step 1 each time: it still has no
     repo attached, so it can't push. The page read "Prescribed after Upper C" for
     three days.

     **Incline 65 × 8, 8, 70 × 8, then 50 × 12.** He told the debrief the last set is
     always a back-off, and every incline entry ends that way. Every working set hit 8,
     so the rule fired: **67.5kg from 10-05.** Pull-ups +5kg × 8, 8 at 1/10; the weight
     stays. Chest fly 12, 12, 8: hold 65. **Lateral raise 16, 16, 16**, the first move
     off 15 in five sessions.

     **Rotate calls follow his picks on Upper A.** The reverse fly machine ran both
     Mondays (42.5 × 8, 8, 7, then 8, 8, 10), and the one-handed triceps pull ran
     09-14 and 09-28 (7.5 × 10, 10, then 10 × 10). Both are now the calls, at 42.5kg
     and 10kg.

     **Lower 09-27:** squat 80 × 5, 5, 5 against a 70kg prescription. The knees aren't
     recorded, so it holds at 70 and the page asks. The second lift's name was lost on
     import; asked in RX.note, not guessed. **Kneeling leg curl to 7.5kg**: 10kg gave
     8s twice, and he dropped it himself. Hollow body hold reached 1:00 on both days, up
     from 0:30.

     **Upper B today:** right row holds 55kg (1 of 3; off-row greens don't count), left
     60. Cable crossover set at 12.5kg from 09-07. -->

## 2026-10-01 · Thu · Upper B
pain(R): 6/10
- Deadlift (Barbell) — 40kg × 8, 60kg × 8, 70kg × 5, 6
- Pull Up — +8kg × 8, 8, 8
- Seated Row (Cable) — 40kg × 10, 57kg × 10, 10, 10
- Straight Arm Pulldown — 15kg × 12, 17.5kg × 10, 10
- Triceps Dip — bodyweight × 12, 12, 12
- Single Arm Cable Chest Fly — 3.75kg × 10, 6.25kg × 10, 10
- Bicep Curl (Barbell) — 30kg × 8, 8, 8

<!-- Re-prescribed by hand on 2026-10-02. Saved from Strong as "B - Pull", but the import
     matched exercise names alone and called it Upper A, so the log, the debrief and the
     page all read it as Monday's session. The header above was relabelled on 10-02 and
     the Upper A debrief removed; the import now reads the Strong title and the date
     first, and shows the pick before saving.

     **Pain(R) 6/10, the highest reading in the log.** No iso-lateral row: the seated
     cable row ran instead (57kg × 10, 10, 10), a different machine. The log can't say
     which lift the 6/10 came on, so RX.note asks. **The right row resets to 50kg, 0 of
     3**: an amber that size on the right isn't read past, whichever lift it was.
     Pull-ups +8kg × 8, 8, 8 at slot 2: Thursday stays bodyweight, and Monday's +5kg
     goes on only if Saturday and Sunday read 3 or under. Deadlift 70kg × 5, 6 after
     60 × 8; Sunday holds 60kg until the 6/10 is placed.

     **Rotate calls on Upper B follow his picks.** Straight-arm pulldown both Thursdays
     (15 × 12, 12, then 17.5 × 10, 10): now slot 3's call at 17.5kg. **Triceps dip
     12, 12, 12**, the block's first, and slot 4 takes the Strong name. Single-arm cable
     chest fly (6.25kg × 10, 10) added to slot 5's swaps. Barbell curl 30kg × 8, 8, 8,
     the first clean 8s at that load.

     **Upper C Saturday:** the chest-supported row opens with a 14kg check set, and the
     hollow body hold covers the hanging leg raise if the hang bothers the right side. -->

<!-- 2026-10-02, his answer: **the 6/10 came on the seated cable row.** The row reset
     stands (right 50kg, 0 of 3), and the cable and seated rows are off Upper C's swaps.
     The deadlift and pull-ups are cleared. **Deadlift to 70kg from Sunday**, where he
     took it himself (70 × 5, 6), and Monday keeps +5kg on pull-ups. The 09-13 Uni
     Lateral Seated Row 4/10 was a different machine, logged as tightness: not a pattern. -->

## 2026-10-02 · Fri · Lower
pain(R): 0/10
- Squat (Barbell) — 40kg × 8, 80kg × 5, 5, 5
- Romanian Deadlift (Barbell) — 50kg × 8 (warm-up), 80kg × 5, 7, 5
- Leg Extension (Machine) — 10kg × 10, 10, 10
- Kneeling Leg Curl — 10kg × 8, 8, 8
- Seated Calf Raise (Plate Loaded) — 40kg × 10, 10, 10
- Hanging Leg Raise — bodyweight × 10, 10, 10

<!-- Re-prescribed by hand on 2026-10-02. Run on Friday: he skipped football, and Upper C
     moved to Sunday. Pain(R) 0/10, a day after the 6/10, hanging leg raises included.

     **RDL 80kg × 5, 7, 5**, 24h after Thursday's 70kg deadlift. **He made it Lower's
     anchor** (his call, 10-02): slot 2 behind the squat, 80kg, 3 × 6–8. Squat 80kg ×
     5, 5, 5 again, knees unrecorded: holds at 70kg, asked. Leg extension is now slot 3's
     call (his pick both Lowers). Leg curl 10kg × 8, 8, 8, the third time: band moves to
     8–10 at the load he keeps choosing. Calves 40kg × 10, 10, 10, under the band twice.

     **Upper C, Sunday:** the hang is back on after Friday's 0/10; the chest-supported
     row keeps its 14kg check set. -->

## 2026-10-04 · Sun · Upper C
pain(R): 3/10
- Bench Press (Dumbbell) — 28kg × 8, 8, 8
- Chest Supported Row — 18kg × 10, 10, 10
- Lateral Raise (Cable) — 5kg × 10, 10, 10
- Face Pull (Cable) — 17.5kg × 12, 12, 12
- Hammer Curl (Dumbbell) — 16kg × 10, 10, 10
- Hanging Leg Raise — bodyweight × 10, 10, 10

<!-- Re-prescribed by hand on 2026-10-04. Run Sunday, after Friday's Lower. Pain(R) 3/10:
     green, on the chest-supported row's trial run 2 (18kg × 10, 10, 10). Monday's
     pull-ups keep +5kg. **DB press 28kg × 8, 8, 8 and hammer curl 16kg × 10, 10, 10**:
     both loads he took himself, so both become the loads. Face pull 17.5kg × 12, 12, 12.
     **Lateral raise ran on the cable** (5kg × 10, 10, 10): a different machine, not a
     reading on the dumbbell anchor, which stays 8kg from 09-28.

     Same day he asked for evidence-based rep ranges per exercise; the proposal is in
     docs/findings.md and waits on his decision. Bands here are unchanged until then. -->

## 2026-10-19 · Mon · Upper A
- Incline Bench Press (Barbell) — 40kg × 10, 60kg × 8, 8, 8, 40kg × 8
- Pull Up — bodyweight × 8, 8, 8
- Chest Fly — 57.5kg × 10, 12
- Reverse Fly (Machine) — 42.5kg × 10, 10
- Lateral Raise (Dumbbell) — 7kg × 15, 15, 15
- One Handed Triceps Pull — 7.5kg × 12, 12, 12

<!-- Re-prescribed 2026-10-19 after Upper A (re-entry). Incline 60kg × 8, 8, 8 held through
     the break; no increase off a re-entry session, so Upper A returns to 67.5kg on 10-26.
     Reverse fly stays 42.5kg (he took it himself, 10, 10). Triceps pull 12, 12, 12 at
     7.5kg is the first full-band set, 10kg planned anyway. No pain reading logged, so the
     pull-up +5kg gate still needs a Monday number from him plus Thursday. -->

## 2026-10-22 · Thu · Upper B
pain(R): 1/10 | note: iso lateral row weight dropped because i swapped from unilateral to bilateral rowing and adjusted my form
- Deadlift (Barbell) — 40kg × 8, 70kg × 8, 8, 8
- Pull Up — bodyweight × 10, 8, 8
- Iso-Lateral Row (Machine) — 40kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 10, 10, 10
- Triceps Dip — bodyweight × 12, 10
- Push Up — bodyweight × 20, 15
- Bicep Curl (Barbell) — 30kg × 8, 26kg × 8

<!-- Re-prescribed 2026-10-22 after Upper B. Deadlift 70 × 8 ×3 beat the 62.5 re-entry ask, so 70kg
     holds (no increase off re-entry). Straight-arm pulldown 17.5 × 10 ×3 is back at table load. Row went
     bilateral at 40kg after a form change: not a decline, not a reading on the gated row, which holds
     L 52.5 / R 50. Crossover did not run, curl swapped to barbell. Pain 1/10; Monday still unreported. -->

## 2026-10-26 · Mon · Upper A
pain(R): 1/10
- Incline Bench Press (Barbell) — 40kg × 10, 60kg × 8, 65kg × 8, 8, 45kg × 10
- Wide Pull Up — bodyweight × 8, 8, 8
- Chest Fly — 65kg × 10, 10, 4, 57.5kg × 4
- Reverse Fly (Machine) — 42.5kg × 10, 10, 10
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 7kg × 15
- One Handed Triceps Pull — 10kg × 10, 10, 10
- Hollow Body Hold — 0:30, 0:30, 0:30
- Plank — 0:30, 0:30, 0:30
- Push Up — bodyweight × 15, 15, 15

<!-- Re-prescribed 2026-10-26 after Upper A. Pain 1/10 here and 1/10 on 10-22 clears the pull-up +5kg gate
     for the next Upper A. Incline 65 x 8, 8 on a tired day, 67.5kg still untested and stays the ask.
     Chest fly and lateral raise dropped late (tired, eccentric focus): loads hold, not a decline.
     Triceps pull 10kg x 10 x3 and reverse fly 42.5 x 10 x3 hold. Upper B 10-29 stays at table loads. -->

<!-- 2026-10-29, his call: the right lat is no longer programmed around. "I'm not exactly
     recovered but I'm not restricting myself by my right lat specifically anymore."
     Where he is now is the baseline. Pain rating, L/R row and row protocol removed. The
     row is Iso-Lateral Row (Machine), bilateral, from 40kg × 8, 8, 8 (10-22). -->

## 2026-10-29 · Thu · Upper B
- Deadlift (Barbell) — 40kg × 8, 70kg × 8, 80kg × 6, 6
- Pull Up — +8kg × 7, 6, bodyweight × 6
- Iso-Lateral Row (Machine) — 40kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 10, 10, 10
- Triceps Dip — +10kg × 8, 8, 8
- Cable Crossover — 11.25kg × 12, 12, 12
- Bicep Curl (Barbell) — 30kg × 8, 8, 7

<!-- Re-prescribed 2026-10-29 after Upper B. Deadlift 80 x 6, 6 beat the 70kg ask, so 80kg is the
     load. Row (40 x 8 x3) and pulldown (17.5 x 10 x3) hold, second week flat. Crossover 11.25 x 12 x3
     goes back to 12.5kg. Barbell curl twice in a row takes the biceps slot. Weighted dips and +8kg
     pull-ups were his picks, prescriptions unchanged. Upper C 10-31 back to table loads. -->

## 2026-10-31 · Sat · Upper C
- Bench Press (Dumbbell) — 24kg × 8 (warm-up), 28kg × 8, 10, 10
- Chest Supported Row — 18kg × 10, 10, 10
- Lateral Raise (Cable) — 5kg × 8, 8, 8
- Face Pull (Cable) — 17.5kg × 15, 15, 15
- Hammer Curl (Dumbbell) — 16kg × 8, 8, 8
- Hanging Leg Raise — bodyweight × 10, 10

<!-- Re-prescribed 2026-10-31 after Upper C. Press 28 x 8, 10, 10 holds (12s earn 30kg). Row 18 x 10 x3 holds,
     last trial run next. Face pull 17.5 x 15 x3 is the first top of the band, one more earns 20kg. Hammer curl
     16 x 8 x3 after 10s: one reading, holds. Cable raise 5 x 8 is its own scale (dumbbell is Monday). Lower 11-01
     stays on re-entry loads, first legs in four weeks. -->

## 2026-10-30 · Fri · Football
effort: 7/10 | 80 min | load: 560 | 9-a-side, ICS@Clementi

## 2026-11-03 · Tue · Football
effort: 5/10 | 80 min | load: 400 | 7-a-side, Shelton College, Telok Blangah

## 2026-11-05 · Thu · Upper B
note: haven’t eaten today
- Deadlift (Barbell) — 40kg × 10, 80kg × 5, 5, 5
- Pull Up — bodyweight × 8, 8, 7
- Iso-Lateral Row (Machine) — 40kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 12, 12, 9
- Triceps Dip — bodyweight × 12, 12, 12
- Cable Crossover — 13.75kg × 8, 8, 8
- Bicep Curl (Barbell) — 30kg × 8, 26kg × 8, 8

<!-- Re-prescribed 2026-11-05 after Upper B. Deadlift 80 x 5, 5, 5 holds, 82.5 after one more clean
     session. Pulldown 12, 12 earns 20kg. Crossover 13.75 x 8s goes back to 12.5kg. Dips BW 12 x3 again
     (2 of 3 toward weighted). Row and curl flat, hold. Upper C 11-07 unchanged. No 11-01 Lower or
     11-02 Upper A in the log; asked. -->

## 2026-11-07 · Sat · Upper C
- Bench Press (Dumbbell) — 30kg × 8, 8, 8
- Chest Supported Row — 18kg × 12, 12, 12
- Lateral Raise (Cable) — 5kg × 10, 10, 10
- Face Pull (Cable) — 21kg × 10, 10, 10
- Hammer Curl (Dumbbell) — 16kg × 10, 10, 10
- Hanging Leg Raise — bodyweight × 10, 10, 10

<!-- Re-prescribed 2026-11-07 after Upper C. Chest-supported row 12 x3 ends the trial: kept, 20kg next.
     Press (30 x 8s) and face pull (21 x 10s) were his picks above the ask and under band: back to 28 and
     17.5. Hammer curl, cable raise and leg raise hold. Lower 11-08 unchanged (re-entry loads); 11-01 asked. -->

## 2026-11-12 · Thu · Upper A
note: so tired today. i also worked out without eating
- Incline Bench Press (Barbell) — 40kg × 10, 67.5kg × 7, 7, 7, 50kg × 8
- Pull Up — +5kg × 8, 8, 8
- Chest Fly — 65kg × 10, 10, 6
- Reverse Fly (Machine) — 42.5kg × 10, 8
- Lateral Raise (Dumbbell) — 7kg × 15, 15, 15
- One Handed Triceps Pull — 10kg × 10, 10, 10

<!-- Re-prescribed 2026-11-12 after Upper A (Thursday, his swapped week). Incline 67.5 x 7, 7, 7 first test,
     holds; 3 working + back-off is the design, the page had said four plus a back-off. Pull-ups +5 x 8 x3,
     fly, reverse fly, raise, triceps hold. Rotate slots on A/B/C back to 3 sets (re-entry 2s never reverted).
     Upper B Sat 11-14 next as planned. -->

## 2026-11-13 · Fri · Football
effort: 5/10 | 80 min | load: 400 | 9-a-side, ICS@Clementi

## 2026-11-14 · Sat · Upper B
- Pull Up — bodyweight × 8, 8, 8
- Iso-Lateral Row (Machine) — 40kg × 10, 10, 10
- Straight Arm Pulldown — 21kg × 8, 8, 17.5kg × 10
- Triceps Dip — bodyweight × 10, +10kg × 8, 10
- Cable Crossover — 11.25kg × 12, 12.5kg × 10, 10
- Bicep Curl (Barbell) — 30kg × 8, 8, 7

<!-- Re-prescribed 2026-11-14 after Upper B (Saturday, swapped week, morning after the 9-a-side).
     Deadlift not run (his call, football the night before): 80 holds, 82.5 after one more clean 5, 5, 5.
     Row 40 x 10, 10, 10 fires the rule: 42.5kg. Pulldown 21 x 8, 8 (his pick over 20): 21kg for 10s.
     Dips +10kg twice by his pick, BW 12s twice: slot moves to +10kg. Barbell curl flat since 10-01
     (load review): biceps slot swaps to the cable curl, 10kg. Upper B pull-ups flat by design (BW, two
     short): held, the call offers +2.5kg. Lower 11-15 stays re-entry, two sets. First run of review.py. -->

## 2026-11-15 · Sun · Lower
- Pendulum Squat — 0kg × 8, 20kg × 8, 25kg × 8, 8
- Romanian Deadlift (Barbell) — 50kg × 8 (warm-up), 80kg × 6, 6, 6
- Leg Press — 130kg × 8, 8, 8
- Kneeling Leg Curl — 10kg × 8, 8, 8

<!-- Re-prescribed 2026-11-15 after Lower (the re-entry, run at full weight).
     RDL 80 x 6, 6, 6 over three sets: first fair 80kg reading, in band, holds until 8s.
     Pendulum squat and leg press were his picks, first runs: into the swaps, slots keep barbell
     squat 70 and leg extension 10, asked in RX.note. Leg press 130 is not the 09-12 seated leg
     press. Leg curl 10 x 8s again (3 of 4 towards Nordics). Calves, leg raises not logged.
     Lower 11-22 back to full: three sets at plan loads. Upper A 11-16 unchanged. -->

## 2026-11-16 · Mon · Upper A
note: felt strong today
- Incline Bench Press (Barbell) — 40kg × 10, 70kg × 5, 5, 5, 50kg × 10
- Pull Up — +10kg × 7, 7, bodyweight × 8
- Chest Fly — 65kg × 10, 10, 10
- Reverse Fly (Machine) — 47.5kg × 10, 10, 42.5kg × 10
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- One Handed Triceps Pull — 10kg × 12, 12, 12

<!-- Re-prescribed 2026-11-16 after Upper A ("felt strong"). His own jumps, all in band, become the loads:
     incline 70 x 5, 5, 5 (8s earn 72.5), pull-ups +10kg x 7, 7, reverse fly 47.5 x 10, 10. Triceps pull
     12s x3, first top of band, one more for 12.5. Chest fly 10, 10, 10 holds (third set closing). Lateral
     raise flat at 15s since 09-28: last set to failure, no load change. Upper B 11-19 unchanged. -->

## 2026-11-17 · Tue · Football
effort: 6/10 | 80 min | load: 480 | 7-a-side, Shelton College, Telok Blangah

## 2026-11-19 · Thu · Upper B
- Deadlift (Barbell) — 40kg × 8, 80kg × 5, 5, 5
- Pull Up — bodyweight × 8, 8, 7
- Seated Row (Cable) — 47kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 10, 10, 10
- Triceps Dip — +10kg × 10, 10, 9
- Cable Crossover — 12.5kg × 12, 12, 12
- Bicep Curl (Cable) — 10kg × 10, 10, 10

<!-- Re-prescribed 2026-11-19 after Upper B. Deadlift 80 x 5, 5, 5 twice (11-05, 11-19): 82.5kg next.
     Iso-lateral row machine taken (his answer), seated cable row 47kg x 8, 8, 8 is a substitute,
     not a reading; 42.5kg still owed. Cable curl 10s x3 twice: next pin. Crossover 12s x3, first top
     of band, holds 12.5 one more (13.75 gave 8s on 11-05). Dips +10kg 10, 10, 9, climbing. SAP his pick
     17.5kg x 10s, 21kg stays the call. Pull-ups B flat by design. Upper C 11-21 loads unchanged. -->

## 2026-11-20 · Fri · Football
effort: 8/10 | 80 min | load: 640 | 9-a-side, ICS@Clementi

## 2026-11-21 · Sat · Upper C
- Bench Press (Dumbbell) — 24kg × 10 (warm-up), 30kg × 10, 10, 8
- Chest Supported Row — 20kg × 10, 10, 10
- Lateral Raise (Cable) — 5kg × 12, 12, 12
- Face Pull (Cable) — 21kg × 12, 12, 12
- Hammer Curl (Dumbbell) — 16kg × 10, 10, 10

<!-- Re-prescribed 2026-11-21 after Upper C. DB press 30 x 10, 10, 8 and face pull 21 x 12, 12, 12, his loads
     over the ask twice; he said yes to tracking them (debrief), so 30kg and 21kg are the plan. Row 20 x 10s
     x3, holds. Cable raise 5 x 12s, best yet, holds. Hammer curl 16 x 10s x3, flat since 10-04: last set to
     failure, no swap. Leg raise not logged. Lower 11-22 full session, loads as set 11-15. -->

## 2026-11-22 · Sun · Lower
- Squat (Barbell) — 40kg × 8, 80kg × 5, 5, 5
- Romanian Deadlift (Barbell) — 40kg × 8 (warm-up), 80kg × 7, 7, 7
- Leg Extension (Machine) — 10kg × 10, 12, 12
- Kneeling Leg Curl — 10kg × 9, 9, 9
- Seated Calf Raise (Plate Loaded) — 40kg × 10, 10, 10

<!-- Re-prescribed 2026-11-22 after Lower. Squat 80 x 5, 5, 5, knees ok (his word): squats are heavy and
     low-rep, his call, so the slot is 3 x 3-5 at 80kg and 8-10 is retired; one more clean 5s for 82.5.
     RDL 80 x 7, 7, 7, up from 6s, holds; 6-8 kept after researching the range at his ask (plan.md).
     Leg extension 10, 12, 12 holds. Leg curl 9s x3 ends its four runs: Nordic curl proposed. Calves
     40 x 10s again: band to 10-12 at his load. Leg raise not logged. Upper A 11-23 unchanged. -->

## 2026-11-23 · Mon · Upper A
- Incline Bench Press (Barbell) — 40kg × 10, 70kg × 6, 6, 6, 50kg × 12
- Pull Up — +10kg × 8, 7, bodyweight × 7
- Chest Fly — 67.5kg × 12, 10, 10
- Reverse Fly (Machine) — 47.5kg × 10, 10, 10
- Lateral Raise (Dumbbell) — 8kg × 17, 17, 15
- One Handed Triceps Pull — 10kg × 12, 12, 12

<!-- Re-prescribed 2026-11-23 after Upper A. Every slot moved. Incline 70 x 6, 6, 6, up from 5s, holds. Pull-ups
     +10 x 8, 7, holds. Chest fly ran at 67.5kg unaware (debrief) for 12, 10, 10, best yet: 67.5kg is the load.
     Reverse fly 47.5 x 10s x3, holds. Laterals 17, 17, 15 with the failure set: off 15s at last, holds 8kg.
     Triceps pull 12s twice: 12.5kg. Upper B 11-26 unchanged: deadlift 82.5, row 42.5 owed, curl 11.25. -->

## 2026-11-24 · Tue · Football
effort: 8/10 | 80 min | load: 640 | 7-a-side, Shelton College, Telok Blangah

## 2026-11-26 · Thu · Upper B
note: My deadlift form is poor. Might either remove from next session onward or go for much lower weights.

Also was extremely tired today
- Deadlift (Barbell) — 40kg × 8, 85kg × 5, 3, 40kg × 5
- Pull Up — bodyweight × 8, 8, 8
- Iso-Lateral Row (Machine) — 42.5kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 10, 10, 10
- Triceps Dip — bodyweight × 15, 15, 12
- Cable Crossover — 12.5kg × 12, 12, 12
- Bicep Curl (Cable) — 11.25kg × 10, 10, 10kg × 10

<!-- Re-prescribed 2026-11-26 after Upper B. Deadlift 85 x 5, 3: form off from the warm-up and remarked on
     by someone else, extremely tired (HRV 99). Not a reading: 60kg x 5 x 3 form rebuild, +5kg a session
     while clean; keep or drop asked in RX.note. Row 42.5 x 8s x3, first run, holds. SAP 17.5 x 10s twice,
     his load: 17.5kg tracked. Crossover 12s x3 twice: 13.75kg. Dips BW 15, 15, 12, his tired-day pick,
     +10kg stays. Cable curl 11.25 holds. Pull-ups B flat by design. Upper C 11-28 loads unchanged. -->

## 2026-11-27 · Fri · Lower
note: lower back hurt a bit from doing rdl
- Squat (Barbell) — 40kg × 8, 80kg × 5, 5, 5
- Romanian Deadlift (Barbell) — 40kg × 8 (warm-up), 80kg × 8, 8, 7
- Leg Extension (Machine) — 10kg × 10, 10, 10
- Nordic Curl — bodyweight × 8, 8, 8

<!-- Re-prescribed 2026-11-28 after Lower (Friday, moved off Sunday). Squat 80 x 5, 5, 5 twice
     (11-22, 11-27), knees quiet: 82.5kg. RDL 80 x 8, 8, 7, lower back hurt a bit: holds 80, 75 if
     it still talks; asked tightness vs changed the sets. Leg ext 10 x 10s holds. Nordic curl BW
     x 8, 8, 8, his answer to the proposal: takes slot 4, run 1 of 4, 3 x 6-8; leg curl to swaps.
     Upper B deadlift rebuild gets a 40kg fallback for the back. Upper C 11-28 loads unchanged. -->

## 2026-11-30 · Mon · Upper A
note: worked out with friends today, so did some extras here and there
- Incline Bench Press (Barbell) — 40kg × 10, 70kg × 7, 7, 6, 40kg × 12
- Pull Up — +10kg × 8, 7, 5
- Chest Fly — 67.5kg × 12, 10, 10
- Reverse Fly (Machine) — 47.5kg × 8, 8, 8
- Lateral Raise (Dumbbell) — 8kg × 15, 15, 15
- One Handed Triceps Pull — 12.5kg × 8, 10, 8
- Hollow Body Hold — 1:00, 1:00

<!-- Re-prescribed 2026-11-30 after Upper A (with friends, extras; 6h22 sleep). Incline 70 x 7, 7, 6
     and pull-ups +10 x 8, 7, 5 new bests: hold, build reps. Chest fly 12, 10, 10 again, holds.
     Reverse fly 8s after 10s, in band on a social day: holds. Triceps pull 12.5 x 8, 10, 8 first run
     at the pin: one more Monday, 10kg if the first set is under 10 again. Upper B 12-03 unchanged;
     asked whether the RDL back is quiet, which decides 60kg deadlift sets vs 40kg technique. -->

## 2026-12-01 · Tue · Football
effort: 7/10 | 80 min | load: 560 | 7-a-side, Shelton College, Telok Blangah

## 2026-12-03 · Thu · Upper B
- Pull Up — bodyweight × 9, 9, 8
- Iso-Lateral Row (Machine) — 42.5kg × 9, 9, 9
- Straight Arm Pulldown — 17.5kg × 10, 11, 11
- Triceps Dip — +10kg × 10, 10, 10
- Cable Crossover — 13.75kg × 10, 10, 10
- Bicep Curl (Cable) — 11.25kg × 10, 10, 10

<!-- Re-prescribed 2026-12-03 after Upper B (6h22 sleep, HRV 99). No deadlift, no note: 60kg rebuild
     stays, keep or drop asked in RX.note. Pull-ups BW 9, 9, 8 from slot 1, held by design. Row 42.5
     x 9s (10s earn 45). SAP 17.5 x 10, 11, 11, flat only vs 21kg: holds. Dips +10 x 10s, crossover
     13.75 x 10s, both in band. Cable curl 11.25 x 10s, top once. Upper C 12-05 unchanged. -->

## 2026-12-04 · Fri · Football
effort: 9/10 | 80 min | load: 720 | 9-a-side, ICS@Clementi

## 2026-12-05 · Sat · Upper C
- Bench Press (Dumbbell) — 24kg × 10, 30kg × 10, 10, 10
- Chest Supported Row — 20kg × 10, 10, 10
- Lateral Raise (Cable) — 5kg × 12, 12, 12
- Face Pull (Cable) — 21kg × 12, 12, 12
- Hammer Curl (Dumbbell) — 16kg × 10, 10, 18
- Hanging Leg Raise — bodyweight × 10, 10, 10

<!-- Re-prescribed 2026-12-05 after Upper C (morning after 9/10 football, HRV 67). Press 30 x 10s,
     first full band: holds. Row 20, cable raise 5, face pull 21 all repeated 11-21: hold, not a
     stall. Hammer curl failure set 18: ask is 12s at 16kg. Leg raise flat 10s x4 since 10-04:
     Upper C core to toes to bar (logged 09-26). Lower 12-06: squat 82.5 first run, rest unchanged. -->

## 2026-12-07 · Mon · Upper A
- Incline Bench Press (Barbell) — 40kg × 10, 70kg × 8, 8, 6, 50kg × 12
- Pull Up — +10kg × 8, 8, 5, bodyweight × 3
- Chest Fly — 67.5kg × 12, 12, 8
- Reverse Fly (Machine) — 47.5kg × 10, 10, 8
- Lateral Raise (Dumbbell) — 8kg × 17, 17, 17
- One Handed Triceps Pull — 12.5kg × 10, 10, 10kg × 10

<!-- Re-prescribed 2026-12-07 after Upper A (7h00, HRV 135). Incline 70 x 8, 8, 6 and pull-ups +10
     x 8, 8, 5, new bests, third sets the gap: hold. Lateral 8kg x 17s, best yet. Fly 12, 12, 8,
     reverse fly 10, 10, 8, triceps pull 12.5 x 10, 10: hold. Deadlift dropped for the time being,
     his answer in the debrief: Upper B 12-10 opens with pull-ups, row second, rest unchanged. -->

## 2026-12-08 · Tue · Football
effort: 4/10 | 80 min | load: 320 | 7-a-side, Shelton College, Telok Blangah

## 2026-12-10 · Thu · Upper B
- Pull Up — bodyweight × 10, 10, 9
- Iso-Lateral Row (Machine) — 42.5kg × 10, 10, 10
- Straight Arm Pulldown — 17.5kg × 12, 12, 11
- Triceps Dip — +10kg × 10, 10, 10
- Cable Crossover — 13.75kg × 12, 12, 12
- Bicep Curl (Barbell) — 30kg × 8, 8, 26kg × 12

<!-- Re-prescribed 2026-12-10 after Upper B (6h57, HRV 89). No deadlift, as decided. Pull-ups
     BW x 10, 10, 9 from slot 1, best Thursday; straight-arm pulldown 12, 12, 11, best yet: both
     calls dropped. Row 42.5 x 10 x3 fired the rule: 45kg from 12-17. Crossover 13.75 x 12 x3,
     top once. Dips +10 x 10 x3, holds. Curl on the barbell (30 x 8, 8): a swap, cable stays the
     call, asked why. Upper C 12-12 unchanged. -->

## 2026-12-11 · Fri · Lower
note: lower back strained after RDLs. nordic curl hit my calves so i stopped. raise a note to the coach to find alternatives for rdl. i don’t think i will do any until i can fix my form
- Squat (Barbell) — 40kg × 8, 85kg × 4, 3, 80kg × 5
- Romanian Deadlift (Barbell) — 40kg × 8 (warm-up), 80kg × 8, 8, 40kg × 8
- Leg Extension (Machine) — 10kg × 11, 11, 11
- Nordic Curl — bodyweight × 10, 8, 8

## 2026-12-12 · Sat · Upper C
- Bench Press (Dumbbell) — 24kg × 10, 30kg × 12, 10, 8
- Chest Supported Row — 22kg × 8, 8, 8
- Lateral Raise (Cable) — 5kg × 12, 12, 12
- Face Pull (Cable) — 21kg × 12, 12, 12
- Hammer Curl (Dumbbell) — 16kg × 12, 12, 12

<!-- Re-prescribed 2026-12-12 after Lower 12-11 and Upper C 12-12 (7h56, HRV 109). Lower: squat
     85 x 4, 3 then 80 x 5 against 82.5, a best, 82.5 stays the ask. RDL 80 x 8, 8, lower back
     strained: out at his word until the form is fixed, back at 60kg filmed; leg curl in the slot
     proposed in RX.note. Nordic 10, 8, 8, calves ended it, holds (run 2 of 4). Upper C: press 30 x
     12, 10, 8, holds. Row 22 x 8, 8, 8, his pick, one more run there. Cable raises and face pull
     12s for the third Saturday: failure set owed on the raise, 13s asked on the face pull. Hammer
     curl 12s x3, once; again earns 18kg. Upper A 12-14 holds 12-07's loads. -->

## 2026-12-14 · Mon · Upper A
note: chest fly and reverse fly were a superset so i toned it down on the third set since i didn’t rest much
- Incline Bench Press (Barbell) — 40kg × 10, 70kg × 8, 8, 8, 50kg × 10
- Pull Up — +11kg × 8, 7, 4, bodyweight × 4
- Chest Fly — 67.5kg × 12, 12, 57.5kg × 12
- Reverse Fly (Machine) — 47.5kg × 12, 12, 42.5kg × 12
- Lateral Raise (Dumbbell) — 8kg × 17, 17, 17
- One Handed Triceps Pull — 12.5kg × 12, 10kg × 12, 12

<!-- Re-prescribed 2026-12-14 after Upper A 12-14 (7h33, HRV 82). Incline 70 x 8, 8, 8: every
     working set at 8, the rule fired, 72.5kg from 12-21. Pull-ups +11kg x 8, 7, 4, his pick,
     a best: +11kg is the load. Fly and reverse fly supersetted, 12, 12 on both before the short
     rest cut the third set: fly reads flat but the third set is the only gap, so it holds as
     straight sets (call written); reverse fly a best, holds. Lateral raise 17s again, triceps
     pull 12 then 10kg 12s: hold. Upper B 12-17 unchanged: row 45kg, pull-ups lead. -->

## 2026-12-15 · Tue · Football
effort: 4/10 | 80 min | load: 320 | 7-a-side, Shelton College, Telok Blangah

## 2026-12-17 · Thu · Upper B
- Pull Up — bodyweight × 12, 10, 10
- Iso-Lateral Row (Machine) — 45kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 12, 12, 10
- Triceps Dip — +10kg × 12, 12, 10
- Cable Crossover — 13.75kg × 12, 12, 12
- Bicep Curl (Cable) — 11.25kg × 8, 10, 10

<!-- Re-prescribed 2026-12-17 after Upper B 12-17 (7h42, HRV 97). No deadlift, as decided.
     Pull-ups BW x 12, 10, 10 from slot 1, the best Thursday yet. Row 45 x 8, 8, 8, first run,
     in band, holds. Pulldown 17.5 x 12, 12, 10 and dips +10 x 12, 12, 10: third set the gap,
     hold. Crossover 13.75 x 12 x3 twice: rule fired, 15kg from 12-24. Cable curl 8, 10, 10
     holds; back on the cable, so the barbell question is dropped. Upper C 12-19 unchanged. -->

## 2026-12-21 · Mon · Upper A
note: superset chest fly / reverse fly and lateral raise / triceps pull
- Incline Bench Press (Barbell) — 40kg × 10, 72.5kg × 5, 5, 5, 50kg × 10
- Pull Up — +11kg × 8, 7, 5
- Chest Fly — 67.5kg × 12, 12, 12
- Reverse Fly (Machine) — 47.5kg × 12, 12, 12
- Lateral Raise — 7kg × 17, 17, 15
- One Handed Triceps Pull — 12.5kg × 12, 10, 10kg × 12

<!-- Re-prescribed 2026-12-21 after Upper A 12-21 (6h42, HRV 134). Incline 72.5 x 5, 5, 5,
     first run at the pin, in band: holds. Pull-ups +11 x 8, 7, 5, best: holds. Chest fly
     67.5 and reverse fly 47.5 both 12 x3 in the superset, top of band once each: flat call on
     the fly dropped, once more earns the pin. Lateral raise ran 7kg (debrief asked why); 8kg
     stays. Triceps pull 12, 10 at 12.5: holds. Upper B 12-24 unchanged, crossover 15kg. -->

## 2026-12-22 · Tue · Football
effort: 9/10 | 80 min | load: 720 | 7-a-side, Shelton College, Telok Blangah

## 2026-12-24 · Thu · Upper B
- Pull Up — bodyweight × 12, 11, 10
- Iso-Lateral Row (Machine) — 45kg × 8, 8, 8
- Straight Arm Pulldown — 17.5kg × 12, 12, 12
- Triceps Dip — +10kg × 10, 10, 10
- Cable Crossover — 15kg × 10, 10, 10
- Bicep Curl (Cable) — 11.25kg × 10, 10, 10

<!-- Re-prescribed 2026-12-24 after Upper B 12-24 (7h24, HRV 117). Pull-ups BW x 12, 11, 10,
     best Thursday. Row 45 x 8, 8, 8 again, holds. Pulldown 17.5 x 12 x3, top once: again
     earns 21kg. Dips +10 x 10 x3, down from 12, 12, 10, tired (debrief): holds. Crossover 15 x
     10 x3, first run, holds. Cable curl 11.25 x 10 x3, second time (12-03, not back to back):
     12.5kg from 12-31, as the page said. Upper C 12-26: loads unchanged, 12-19 not logged. -->

## 2026-12-26 · Sat · Upper C
note: 32kg on the dumbbell bench was due to 30kga and 28kgs being taken.

want to remove the chest supported row, don’t feel like it’s doing much
- Bench Press (Dumbbell) — 26kg × 10, 32kg × 8, 8, 8
- Chest Supported Row — 22kg × 10, 10, 10
- Lateral Raise — 5kg × 16, 12, 11
- Face Pull — 21kg × 15, 15, 15
- Hammer Curl — 16kg × 10, 12, 12

<!-- Re-prescribed 2026-12-26 after Upper C 12-26 (6h52, HRV 176). Chest supported row out at his
     word, on its best (22 x 10 x3): seated cable row takes the slot, 47kg, 8-12. Press 32 x 8 x3
     only because the 30s and 28s were taken: 30kg stays. Cable raise 5 x 16, 12, 11: band to
     12-15. Face pull 21 x 15 x3, top once: again earns the next pin. Hammer curl 10, 12, 12:
     18kg waits. Toes to bar not logged. Lower 12-27: squat 82.5, pendulum squat if the back
     talks on the warm-up; RDL still out, leg curl in its slot asked again in RX.note. -->

## 2026-12-27 · Sun · Lower
superset: Seated Calf Raise + Hanging Leg Raise
- Squat (Barbell) — 40kg × 10, 82.5kg × 5, 5, 5
- Romanian Deadlift (Barbell) — 40kg × 8, 8, 50kg × 8
- Leg Press — 130kg × 8, 8, 150kg × 8
- Nordic Curl — bodyweight × 10, 10, 10
- Seated Calf Raise — 40kg × 11, 11, 11
- Hanging Leg Raise — bodyweight × 10, 11, 11

<!-- Re-prescribed 2026-12-27 after Lower 12-27 (7h31, HRV 174). Squat 82.5 x 5, 5, 5, first full
     session there: one of two for 85kg. RDL back at his own pick, 40 x 8, 8, 50 x 8: 50kg next,
     +5kg a session, leg curl proposal dropped, back asked in RX.note. Leg press swap (130 x 8,
     8, 150 x 8): leg extension stays the call. Nordic 10 x3, run 3 of 4, top of band again:
     slower lowering, same sets. Calves 11s and leg raise 10, 11, 11, both up, hold; the leg
     raise's flat call dropped. Nothing stalled. Upper A 12-28: loads unchanged. -->

## 2026-12-28 · Mon · Upper A
- Incline Bench Press (Barbell) — 40kg × 8, 72.5kg × 6, 5, 5, 40kg × 15
- Chin Up — +11kg × 8, 8, 7
- Chest Fly — 67.5kg × 12, 12, 12
- Reverse Fly (Machine) — 50kg × 8, 8, 8
- Lateral Raise — 8kg × 15, 15, 15
- One Handed Triceps Pull — 12.5kg × 12, 12, 10kg × 12

<!-- Re-prescribed 2026-12-28 after Upper A 12-28 (6h26, HRV 120, "so tired today" in the
     debrief). Incline 72.5 x 6, 5, 5, a best, holds. Chin Up because the pull-up bars were
     taken (his answer): not a pull-up reading, +11kg stays. Chest fly 67.5 x 12 x3 twice
     running: 70kg from 01-04. Reverse fly 50 x 8 x3, his pick, in band: 50kg is the load.
     Lateral raise 8 x 15s after 17s, tired: holds. Triceps pull 12, 12 at 12.5, third set
     at 10: holds. Nothing stalled. Upper B 12-31: loads unchanged; cable curl back to 11.25
     if still flat. Back after Sunday's RDL asked again in RX.note. -->

<!-- Baseline at handover, from the Strong export of 8 May 2024 – 31 Aug 2026:
     382 sessions · 7,323 working sets · 3.16 sessions/week lifetime, 2.67 over the last 12 weeks.
     e1RM: bench 93.3 · incline bench 82.3 · OHP 50.7 (peak 61.7 in Feb) · squat 95.0
     · RDL 95.0 · lat pulldown 92.4 (current quarter; lifetime best 97.5 in Q2) · barbell curl 39.7
     Pull-up: 27 reps total / top set 10 when performed 2nd in session.
     Single-arm iso-lateral row: 80kg mid-2025 → 50kg now. (Retired as the number to watch
     2026-10-29: the row is bilateral from 40kg, the new baseline.)
     (The Sep 2025 step down from 80kg is a form change, not the injury — his call,
      confirmed 2026-09-01. The right-lat injury is separate, from June 2026.)
     Legs: 6.9% of all working sets ever. Core: planks only, unlogged.
     Corrected 2026-09-01: legs read 7.5% here, analyse.py on this same export gives 6.9%. -->
