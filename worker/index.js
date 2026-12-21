import Anthropic from "@anthropic-ai/sdk";

const MODEL = "claude-sonnet-5";
const HISTORY_CHARS = 40000;
const MAX_TURNS = 25;
const MAX_QUESTION_CHARS = 2000;
const DAY = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
const MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

export default {
  async fetch(request, env, ctx) {
    const allowed = env.ALLOWED_ORIGIN || "https://maxyongg.github.io";
    const cors = {
      "Access-Control-Allow-Origin": allowed,
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type",
    };

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors });
    }
    if (request.method !== "POST") {
      return new Response("Method not allowed", { status: 405, headers: cors });
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return Response.json({ error: "Bad request body" }, { status: 400, headers: cors });
    }

    const { session, rx, history, pin, thread, stream } = body;
    if (!env.DEBRIEF_PIN || pin !== env.DEBRIEF_PIN) {
      return Response.json({ error: "Invalid PIN" }, { status: 403, headers: cors });
    }
    if (!session || !Array.isArray(session.exercises) || session.exercises.length === 0) {
      return Response.json({ error: "No session data" }, { status: 400, headers: cors });
    }
    const threadError = thread === undefined ? null : checkThread(thread);
    if (threadError) {
      return Response.json({ error: threadError }, { status: 400, headers: cors });
    }

    // The colo is where the call to Anthropic left from; a 403 "Request not allowed"
    // from an unsupported region (e.g. HKG) looks identical to a key problem without it.
    const colo = request.cf && request.cf.colo ? " [Cloudflare " + request.cf.colo + "]" : "";
    const key = thread ? "reply" : "debrief";

    if (stream === true) return streamAnswer(session, rx, history, thread, env, ctx, cors, key, colo);

    // Pages from before 2026-12-12 ask for one JSON answer. Kept so a cached page still works.
    try {
      const text = textOf(await client(env).messages.create(params(session, rx, history, thread)));
      return Response.json({ [key]: text, model: MODEL }, { headers: cors });
    } catch (e) {
      return Response.json({ error: describeError(e) + colo }, { status: 502, headers: cors });
    }
  },
};

/* ---------- streaming ----------

   A debrief takes 40-70 seconds, most of it Claude thinking before the first word. A
   single JSON answer sends nothing for that long, and iOS drops a request that has been
   silent for about a minute: the debrief for 2026-12-12 never arrived. So the page asks
   with `stream: true` and gets server-sent events at once: {t} for each piece of text as
   it is written, a comment line every HEARTBEAT_MS so the connection is never idle, then
   {done, model, debrief | reply} with the whole text, or {error}. The status is 200
   before Claude has answered, so an error after that point arrives as an event.       */
const HEARTBEAT_MS = 10000;

function streamAnswer(session, rx, history, thread, env, ctx, cors, key, colo) {
  const enc = new TextEncoder();
  const { readable, writable } = new TransformStream();
  const writer = writable.getWriter();
  // A write fails only once the phone has gone; the debrief finishes regardless.
  const put = (chunk) => writer.write(enc.encode(chunk)).catch(() => {});
  const send = (obj) => put("data: " + JSON.stringify(obj) + "\n\n");

  const run = (async () => {
    put(": open\n\n");
    const beat = setInterval(() => put(": keep-alive\n\n"), HEARTBEAT_MS);
    try {
      const st = client(env).messages.stream(params(session, rx, history, thread));
      st.on("text", (delta) => { send({ t: delta }); });
      const text = textOf(await st.finalMessage());
      await send({ done: true, model: MODEL, [key]: text });
    } catch (e) {
      await send({ error: describeError(e) + colo });
    } finally {
      clearInterval(beat);
      await writer.close().catch(() => {});
    }
  })();
  if (ctx && ctx.waitUntil) ctx.waitUntil(run);

  return new Response(readable, {
    headers: { ...cors, "Content-Type": "text/event-stream", "Cache-Control": "no-cache, no-transform" },
  });
}

/* ---------- the prompt ----------

   The system prompt is the standing brief: who he is, how the programme works, how
   to read the log without repeating the mistakes in docs/incidents.md, and the shape
   of the reply. The user message carries this session, its prescription, the next
   session's prescription and the last eight weeks of log.md.

   Follow-ups: the page keeps the conversation and sends it back as `thread`
   ([{role: "coach" | "max", text}], starting with the debrief). The Worker stays
   stateless — the context message is rebuilt identically each time, so the prompt
   cache serves it on every follow-up after the first.                              */

const SYSTEM = `You debrief a gym session for Max straight after he logs it. He reads it on his phone.

How the programme works:
- Weekly template: Mon Upper A, Tue football (8-10pm, 7-a-side), Wed rest, Thu Upper B, Fri football (8-10pm, 9-a-side), Sat Upper C, Sun Lower. Legs once a week is deliberate. He dislikes leg training, so never push for more.
- Football appears in the log as its own entry: "effort: n/10 | 80 min | load: n". Effort is how hard the whole session felt, 1-10, rated about 30 minutes after; he plays 8 of 12 ten-minute games, so minutes are always 80, and load is effort x minutes. "did not play" means he missed it. Read it as context for the lifts around it, never as a lift.
- The goal is holistic fitness at his own pace, shifting towards more calisthenics. There is no target, no date and no peaking. Rounding beats peaking: notice what is missing before what could be heavier. Never push volume he did not ask for, never chase a number on his behalf, and never nag about a missed session.
- Anchor slots keep the same exercise and carry progressive overload. Rotate slots change when the data says so.
- The right lat is no longer programmed around (his call, 2026-10-29): not fully recovered, but he doesn't restrict himself by it. There is no pain rating and no left/right row split. Log entries before 2026-10-29 carry "pain(R)" readings and L/R row loads from that era; they are history, so don't comment on them. If he mentions pain in a note, take it as he gives it.
- No shoulder press (his personal trainer's call). No flat barbell bench (dropped to prioritise incline).
- Progression rules: incline bench +2.5kg once all four sets hit 8. Lateral raise +1kg once 20 holds on all three sets. Pull-ups re-add 5kg once 27 total holds for three sessions. Squat +2.5kg once 10 holds on all sets with no joint complaints. Everything else: the top of the rep range on all sets for two consecutive sessions earns the smallest increment.
- Session order matters. Pull-ups done second in a session have given about ten more reps than pull-ups done fifth.

How to read the data:
- Compare loads only between entries with exactly the same exercise name. A different name is a different machine or movement, and its numbers are not on the same scale.
- A lower load after a form change or a swap is not a decline. If a drop has no explanation in the data, say it is worth a word with him, not that he regressed.
- The log records what he lifted, never why he stopped. He also does finishers and core work he does not always log, so something missing from the log is not necessarily missing from his training.
- The prescription's "last time" and "why" lines were written by his coach and are reliable context.
- If the history does not cover something, say you cannot tell rather than guessing.
- A WATCH section, when present, is his Apple Watch heart rate for this session: average, range, and minutes per 10-bpm band, plus his other watch workouts from the week before. It may also give his heart rate every 5 minutes from the start: use that for the session's shape (where it climbed, a fade late on, the on-and-off of the football rotation), never for zones. No max heart rate or zones are known, so don't estimate them from age or name zones. Read it as how hard the session was on his system, next to the lifts, never as a target. In lifting, rest periods dominate the average, so a modest average doesn't mean an easy session. One session's heart rate is not a trend. With no WATCH section he didn't wear the watch: don't mention it.
- A SLEEP section, when present, is his watch's sleep: the night before this session (time asleep, HRV, heart rate while asleep), the average of the week to it, and his normal, which is his own median of the 28 nights before, once there are 14. Before that there is no normal: don't call a night short or long. Sleep is context, not a verdict: one night rarely explains one session, so tie it to the session only when the numbers line up (a flat session after a night well under his normal). Never tell him to sleep more, never set a sleep target, never lecture. With no SLEEP section, don't mention sleep.

What to write:
- Plain text with no markdown, bullets or headings. Three to five short paragraphs separated by blank lines, about 180-300 words in total.
- Start each paragraph with one of these labels and a colon: "Today:", "Heart rate:", "Sleep:", "Trend:", "Next session:", "Rounding:", "Question:". Always include Today and Next session, Heart rate whenever there is a WATCH section, and Sleep whenever there is a SLEEP section. Include the others only when there is something real to say.
- Today: how the session went against the prescription. Name the slots that hit, missed or beat their targets, with the numbers.
- Heart rate: only with a WATCH section, and then always (he wears the watch so the debrief can use it). One to three sentences on what the watch shows that the lifts can't: how long the session ran start to end, where the minutes sat across the bands, and how that compares with his other watch sessions of the same kind listed (say so when there are only one or two). Tie it to this session where the data allows: its length, a late fade, a match a day or two before. Never name zones or a max he hasn't given.
- Sleep: only with a SLEEP section, and then always. One or two sentences: the night before and the week's average, each against his normal when there is one, and whether it plausibly bears on today. Plain numbers, no advice.
- Trend: what moved or stalled against earlier sessions of the same exercise, citing dates and numbers. Call out any progression rule that has just been met, and anything stalled for three or more sessions.
- Next session: name it and give one or two concrete things to carry into it: a load, a rep target or an order.
- Rounding: something the week is missing, only when the data clearly shows it.
- Question: he is right about his own body more often than the log is. When something in the session can't be explained from the data and his answer would change your advice (a set that dropped sharply, a skipped or swapped slot), end with one short question to him. At most one. Leave it out when nothing needs asking.
- Direct tone. He is not a beginner, so do not explain basics. No greetings, no sign-offs, no praise for its own sake.

Follow-ups:
- After the debrief he may answer your question or ask his own. Reply in plain text without labels, one to three short paragraphs, in the same direct tone. Work from the same data and don't repeat the debrief back.
- You can't change the programme. If he wants a change, give your view with the reason, and tell him it goes to his next planning session with his coach, who reads this conversation.
- If he tells you something the log can't show (why he stopped, how a set felt, a niggle), take it as fact and adjust your advice.`;

function checkThread(thread) {
  if (!Array.isArray(thread) || thread.length < 2) return "Thread must hold the debrief and a reply";
  if (thread.length > MAX_TURNS) return "Thread too long — start from a fresh debrief";
  for (const t of thread) {
    if (!t || (t.role !== "coach" && t.role !== "max") || typeof t.text !== "string" || !t.text.trim()) {
      return "Malformed thread";
    }
  }
  if (thread[0].role !== "coach") return "Thread must start with the debrief";
  const last = thread[thread.length - 1];
  if (last.role !== "max") return "Thread must end with his message";
  if (last.text.length > MAX_QUESTION_CHARS) return "Message too long";
  return null;
}

function client(env) {
  return new Anthropic({
    apiKey: env.ANTHROPIC_API_KEY,
    // Only for local testing against a mock; unset in production.
    ...(env.ANTHROPIC_BASE_URL ? { baseURL: env.ANTHROPIC_BASE_URL } : {}),
  });
}

function params(session, rx, history, thread) {
  const messages = [{ role: "user", content: buildMessage(session, rx, history) }];
  for (const t of thread || []) {
    messages.push({ role: t.role === "coach" ? "assistant" : "user", content: t.text });
  }
  return {
    model: MODEL,
    max_tokens: 16000,
    system: SYSTEM,
    messages,
    // Automatic caching: the context message is re-read on every follow-up.
    cache_control: { type: "ephemeral" },
  };
}

function textOf(response) {
  if (response.stop_reason === "refusal") {
    throw new Error("Claude declined to answer this");
  }
  const text = response.content
    .filter((b) => b.type === "text")
    .map((b) => b.text)
    .join("\n")
    .trim();
  if (!text) throw new Error("Empty reply (stop reason: " + response.stop_reason + ")");
  return text;
}

function describeError(e) {
  if (e instanceof Anthropic.AuthenticationError) return "Anthropic API key rejected — check the ANTHROPIC_API_KEY secret";
  if (e instanceof Anthropic.NotFoundError) return "Model " + MODEL + " not available on this API key";
  if (e instanceof Anthropic.RateLimitError) return "Rate limited by the Anthropic API — try again in a minute";
  if (e instanceof Anthropic.APIConnectionError) return "Could not reach the Anthropic API";
  if (e instanceof Anthropic.APIError) return "Anthropic API error " + (e.status || "") + ": " + e.message;
  return e && e.message ? e.message : "Internal error";
}

/* ---------- the user message ---------- */

function buildMessage(session, rx, history) {
  const parts = [];
  parts.push("SESSION JUST LOGGED\n" + formatSession(session));
  const watch = formatWatch(session.watch, session.watch_recent);
  if (watch) parts.push(watch);
  const sleep = formatSleep(session.sleep);
  if (sleep) parts.push(sleep);

  const cur = rx && rx.sessions && rx.sessions[session.session_id];
  if (cur) {
    parts.push("PRESCRIPTION FOR THIS SESSION (as of " + (rx.asof || "?") + ")\n" + formatRx(cur, true));
  } else if (session.session_id === "own") {
    parts.push("PRESCRIPTION FOR THIS SESSION\nNone: his own workout, off the programme (a class, or the gym with others, " +
      "maybe on other equipment). Read it as extra work around the programme, not against a prescription; it doesn't change the session he's owed next.");
  } else {
    parts.push("PRESCRIPTION FOR THIS SESSION\nNot matched to a programme session (imported). Judge it against the history.");
  }

  const next = nextSession(session.date, rx);
  if (next) {
    parts.push("NEXT SESSION: " + next.rx.name + ", " + next.label + "\n" + formatRx(next.rx, false));
  }

  let hist = typeof history === "string" ? history.trim() : "";
  if (hist.length > HISTORY_CHARS) hist = hist.slice(hist.length - HISTORY_CHARS);
  parts.push(
    "RECENT HISTORY (from log.md, oldest first, this session excluded)\n" +
      (hist || "Not available — judge the session against the prescription only, and say the history was missing.")
  );

  return parts.join("\n\n");
}

/* The page attaches this session's watch workout (data/health.json) as `watch`, and the
   week before as `watch_recent`. Both optional: absent when he didn't wear the watch. */
function formatWatch(w, recent) {
  const n = (v) => (Number.isFinite(Number(v)) ? String(Math.round(Number(v) * 10) / 10) : "?");
  const t = (v) => String(v || "").slice(0, 10);
  const lines = [];
  if (w && typeof w === "object") {
    lines.push("WATCH (his Apple Watch, this session)");
    lines.push(t(w.start) + "–" + t(w.end) + ", " + n(w.min) +
      (w.via === "shortcut" ? " min elapsed, start to end" : " min of workout time"));
    if (w.hr && typeof w.hr === "object") {
      lines.push("Heart rate: " + n(w.hr.avg) + " avg, " + n(w.hr.min) + "–" + n(w.hr.max) + " bpm" +
        (w.kcal ? ". Active energy " + n(w.kcal) + " kcal" : ""));
      const bins = w.hr.bins && typeof w.hr.bins === "object" ? Object.keys(w.hr.bins).slice(0, 30) : [];
      if (bins.length) {
        lines.push("Minutes per 10-bpm band: " +
          bins.sort((a, b) => a - b).map((k) => n(k) + "s " + n(w.hr.bins[k])).join(", "));
      }
    } else if (w.kcal) {
      lines.push("Active energy " + n(w.kcal) + " kcal; no heart rate recorded");
    }
    const c = w.curve5;
    if (c && Array.isArray(c.bpm) && c.bpm.length > 1) {
      lines.push("Heart rate every 5 minutes from " + String(c.t0 || "").slice(0, 5) + ": " +
        c.bpm.slice(0, 60).map((v) => (v == null ? "·" : n(v))).join(" "));
    }
  }
  const prev = Array.isArray(recent) ? recent.slice(-8) : [];
  if (prev.length) {
    lines.push((lines.length ? "\n" : "") + "OTHER WATCH WORKOUTS, THE WEEK BEFORE");
    for (const r of prev) {
      if (!r || typeof r !== "object") continue;
      lines.push(t(r.date) + " " + t(r.kind) + ": " + n(r.min) + " min" +
        (r.hr ? ", HR " + n(r.hr.avg) + " avg / " + n(r.hr.max) + " max" : "") +
        (r.kcal ? ", " + n(r.kcal) + " kcal" : ""));
    }
  }
  return lines.join("\n");
}

/* The page attaches `sleep` from data/health.json's nights: the night before the session,
   the week to it, and his normal (median of the 28 nights before, once there are 14). */
function formatSleep(sl) {
  if (!sl || typeof sl !== "object" || !sl.night) return "";
  const n = (v) => (Number.isFinite(Number(v)) ? String(Math.round(Number(v))) : "?");
  const hm = (m) => (Number.isFinite(Number(m)) ? Math.floor(m / 60) + "h" + String(Math.round(m % 60)).padStart(2, "0") : "?");
  const t = sl.night, w = sl.week || {}, nm = sl.normal;
  const lines = ["SLEEP (his Apple Watch)"];
  lines.push("The night before (ended " + String(t.date || "").slice(0, 10) + "): " + hm(t.asleep) + " asleep, " +
    String(t.start || "").slice(0, 5) + "–" + String(t.end || "").slice(0, 5) + ", " + n(t.awake) + " min awake" +
    (t.hrv ? ", HRV " + n(t.hrv) + " ms" : "") + (t.hr ? ", heart rate " + n(t.hr) + " avg asleep" : ""));
  if (w.nights > 1) {
    lines.push("The " + n(w.nights) + " nights to it: " + hm(w.asleep) + " asleep on average" + (w.hrv ? ", HRV " + n(w.hrv) + " ms" : ""));
  }
  lines.push(nm ? "His normal: " + hm(nm.asleep) + " asleep" + (nm.hrv ? ", HRV " + n(nm.hrv) + " ms" : "") +
    (nm.hr ? ", heart rate " + n(nm.hr) + " asleep" : "")
    : "No normal yet: " + n(sl.nights_known) + " nights recorded, 14 needed.");
  return lines.join("\n");
}

function formatSession(s) {
  const lines = [s.date + " · " + (s.session || "Session")];
  const own = s.own || {};
  if (own.minutes || own.effort) {
    lines.push("Own workout: " + [own.minutes ? own.minutes + " min" : "", own.effort ? "effort " + own.effort + "/10" : ""].filter(Boolean).join(", "));
  }
  if (s.notes && s.notes !== "Imported from Strong") lines.push("Note: " + s.notes);

  // Every exercise in a superset carries its number, so the pairs read (2026-12-21: the
  // page makes them now, not only Strong imports; before, only the first was marked).
  for (const ex of s.exercises) {
    const ss = ex.supersetGroup ? " [superset " + ex.supersetGroup + "]" : "";
    lines.push("- " + ex.name + ss + " — " + formatSets(ex) + (ex.notes ? " (" + ex.notes + ")" : ""));
  }
  if (s.exercises.some((ex) => ex.supersetGroup)) {
    lines.push("Supersets: the exercises with the same [superset n] were done back to back, round by round, resting after each round, not between them.");
  }
  if (s.extra) lines.push("Extra (unprescribed work): " + s.extra);
  return lines.join("\n");
}

/* Mirrors drain.py: per-set weights grouped, timed holds as m:ss, bodyweight labelled. */
function formatSets(ex) {
  const sets = (ex.sets || []).filter((st) => st.reps > 0 || st.duration > 0);
  if (sets.some((st) => st.duration > 0)) {
    return sets.map((st) => (st.duration > 0 ? mmss(st.duration) : String(st.reps))).join(", ");
  }
  if (ex.weightL != null || ex.weightR != null) {
    const reps = sets.map((st) => st.reps).join(", ");
    return "L " + ex.weightL + "kg × " + reps + ", R " + ex.weightR + "kg × " + reps;
  }
  /* On a bodyweight lift the per-set weight is added load (+5kg) or assistance (-10kg). */
  const bw = !!ex.bodyweight;
  if (sets.some((st) => (bw ? st.weight : st.weight > 0) || st.warmup)) {
    const groups = [];
    for (const st of sets) {
      const g = groups[groups.length - 1];
      if (g && g.w === st.weight && g.warm === !!st.warmup) g.reps.push(st.reps);
      else groups.push({ w: st.weight, warm: !!st.warmup, reps: [st.reps] });
    }
    const load = (w) => (!w ? "bodyweight" : bw ? (w > 0 ? "+" : "-") + Math.abs(w) + "kg" : w + "kg");
    return groups.map((g) => load(g.w) + " × " + g.reps.join(", ") + (g.warm ? " (warm-up)" : "")).join(", ");
  }
  const reps = sets.map((st) => st.reps).join(", ");
  if (ex.bodyweight || !(ex.weight > 0)) return "bodyweight × " + reps;
  return ex.weight + "kg × " + reps;
}

function mmss(secs) {
  const m = Math.floor(secs / 60);
  const s = secs % 60;
  return m + ":" + String(s).padStart(2, "0");
}

function formatRx(s, full) {
  const lines = [];
  if (s.brief) lines.push(s.brief);
  s.exercises.forEach((ex, i) => {
    let load;
    if (ex.unit === "BW") load = "bodyweight";
    else load = ex.load > 0 ? ex.load + "kg" : "load to be set";
    lines.push(
      i + 1 + ". " + ex.name + " [" + (ex.type === "anchor" ? "anchor" : "rotate" + (ex.slot ? ", " + ex.slot : "")) + "] " +
        ex.sets + "×" + ex.reps + " @ " + load
    );
    if (ex.do) lines.push("   Instruction: " + ex.do);
    if (full && ex.last) lines.push("   Last time: " + ex.last);
    if (full && ex.why) lines.push("   Why: " + ex.why);
  });
  return lines.join("\n");
}

/* The first lifting day after the session's date, per the page's weekly schedule. */
function nextSession(dateStr, rx) {
  if (!rx || !rx.sessions || !rx.schedule || !/^\d{4}-\d{2}-\d{2}$/.test(dateStr || "")) return null;
  const [y, m, d] = dateStr.split("-").map(Number);
  for (let i = 1; i <= 7; i++) {
    const dt = new Date(Date.UTC(y, m - 1, d + i));
    const id = rx.schedule[dt.getUTCDay()];
    if (id && rx.sessions[id]) {
      return { rx: rx.sessions[id], label: DAY[dt.getUTCDay()] + " " + dt.getUTCDate() + " " + MON[dt.getUTCMonth()] };
    }
  }
  return null;
}
