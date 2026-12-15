// Matchday: the gym session Max is owed next, every slot with its load, from state.json on main.
// The picker is review.py's rule ("THE PICKER"), as index.html runs it.
// The weekly template and the football nights are his settled ones (CLAUDE.md): constants here.
// A press on the session, a lift or the week opens his phone page (the web app).
const FULL = { maxWidth: "infinity", maxHeight: "infinity" };
const system = ({ ground = { light: "#FFFFFF", dark: "#1F1F1F" }, well = { light: "#F4F4F4", dark: "#2C2C2C" }, ink = { light: "#1A1A1A", dark: "#EFEFEF" }, gray = { light: "#1A1A1AB3", dark: "#EFEFEFB3" }, accent = ink, muted = { light: "#1A1A1A9E", dark: "#EFEFEF8C" } } = {}) => {
  const t = (s, font, weight, o = {}) => Text(String(s), { font, weight, color: ink, lineLimit: 1, ...o }), pill = (label, color, { icon, font = 15, ...o }) => HStack({ spacing: 6, clip: "capsule", ...o }, icon ? Icon(icon, { font: 17, weight: "semibold", color }) : null, t(label, font, "semibold", { color, padding: { trailing: icon ? 4 : 0 } }));
  return { ground, well, ink, gray, accent, muted, t, second: (s, font = 15, o = {}) => t(s, font, "regular", { color: gray, ...o }),
    main: (label, action, args, o = {}) => Button({ action, args }, pill(label, ground, { height: 40, padding: { horizontal: 16 }, background: ink, ...o })),
    quiet: (label, action, args, o = {}) => Button({ action, args }, pill(label, ink, { height: 32, padding: { horizontal: 12 }, border: { color: { color: ink, opacity: 0.2 }, width: 1 }, ...o })),
    round: (icon, label, action, args, o = {}) => Button({ action, args }, Icon(icon, { label, font: 17, color: gray, width: 32, height: 32, ...o })),
    tile: (name, o = {}) => Icon(name, { font: 20, color: accent, width: 36, height: 36, background: well, cornerRadius: 12, ...o }),
    hero: (label, value, font = 34, o = {}) => VStack({ align: "leading", spacing: 2 }, t(label, 15, "regular", { color: gray }), t(value, font, "bold", { contentTransition: "numericText", accentable: true, ...o })),
    pair: (title, line, font = 15, o = {}) => VStack({ align: "leading", spacing: font > 13 ? 6 : 4, maxWidth: "infinity", frameAlign: "leading" }, t(title, font, "semibold", o), line ? t(line, font, "regular", { color: gray, ...o }) : null),
    chip: (value, font = 15, o = {}) => t(value, font, "bold", { color: ground, background: accent, cornerRadius: 10, height: 36, padding: { horizontal: 8 }, ...o }),
    box: (o, ...kids) => VStack({ align: "leading", spacing: 6, padding: 12, background: well, cornerRadius: 16, ...o }, kids),
    root: { containerBackground: { linear: [ground, ground] }, tint: accent, color: ink, lineGap: 3, padding: 4, ...FULL } }; };
const DAY = 86400000;
const dayAt = (year, month, day) => Date.UTC(year, month - 1, day) / DAY;
const FORMATS = new Map(), formatOf = (locale, options) => { const key = locale + JSON.stringify(options); if (!FORMATS.has(key)) FORMATS.set(key, new Intl.DateTimeFormat(locale, options)); return FORMATS.get(key); };
const dayOf = (when, zone) => {
  if (typeof when === "string" && /^\d{4}-\d{2}-\d{2}([T ][\d:.]+)?$/.test(when)) return dayAt(+when.slice(0, 4), +when.slice(5, 7), +when.slice(8, 10));
  if (typeof when === "number" && Math.abs(when) < 1e7) return when;
  const date = new Date(typeof when === "number" && when >= 1e9 && when < 4e9 ? when * 1000 : when ?? NaN), p = {};
  if (isNaN(date)) return NaN;
  for (const { type, value } of formatOf("en-US", { timeZone: zone, year: "numeric", month: "numeric", day: "numeric" }).formatToParts(date)) p[type] = +value;
  return dayAt(p.year, p.month, p.day);
};
const partsOf = day => { const d = new Date(day * DAY); return { year: d.getUTCFullYear(), month: d.getUTCMonth() + 1, n: d.getUTCDate(), weekday: d.getUTCDay() }; };
const sayDay = (day, locale, options = { weekday: "short", month: "short", day: "numeric" }) => formatOf(locale, { ...options, timeZone: "UTC" }).format(new Date(day * DAY));
const daysFrom = (first, n) => Array.from({ length: n }, (_, i) => first + i);
const midnights = (now, n = 3) => Array.from({ length: n }, (_, i) => { const d = new Date(now); return { at: new Date(d.getFullYear(), d.getMonth(), d.getDate() + i + 1).getTime() + 1000, state: {} }; });

const SOURCE = "https://raw.githubusercontent.com/maxyongg/fitness/main/state.json";
const PAGE = "https://maxyongg.github.io/fitness/";
const EVERY = 30;
const ORDER = ["upper_a", "upper_b", "upper_c", "lower"];
const NAME = { upper_a: "Upper A", upper_b: "Upper B", upper_c: "Upper C", lower: "Lower" };
const CODE = { upper_a: "Up A", upper_b: "Up B", upper_c: "Up C", lower: "Legs" };
const TAG = { upper_a: "A", upper_b: "B", upper_c: "C", lower: "L" };
// Weekday (0 is Sunday) of each lift, and the fixed football nights (start and end hour).
const LIFT_DAY = { upper_a: 1, upper_b: 4, upper_c: 6, lower: 0 };
const ON_DAY = { 1: "upper_a", 4: "upper_b", 6: "upper_c", 0: "lower" };
const BALL = { 2: { start: 20, end: 22, side: "7s", kind: "7-a-side", venue: "Shelton College" }, 5: { start: 20, end: 22, side: "9s", kind: "9-a-side", venue: "ICS@Clementi" } };

const { ground, well, ink, gray, muted, accent, t, second, round, chip, root: base } = system({
  ground: { light: "#075D42", dark: "#0A4733" }, well: { light: "#054A34", dark: "#073627" }, ink: "#FFFFFF",
  gray: "#FFFFFFB3", accent: "#CBF76A", muted: { light: "#FFFFFFB0", dark: "#FFFFFF94" } });
const LEFT = { maxWidth: "infinity", frameAlign: "leading" };
const go = node => Link(PAGE, node);   // opens the phone page
const off = wd => (wd + 6) % 7;   // Monday 0 ... Sunday 6
const short = n => String(n).replace(/\s*\((Barbell|Machine|Plate Loaded)\)$/, "").replace(/^(.*?)\s*\(Dumbbell\)$/, "DB $1").replace(/^(.*?)\s*\(Cable\)$/, "Cable $1");
const num = x => String(Math.round(x * 100) / 100);
const loadOf = e => (e.unit === "BW" ? (e.load > 0 ? "BW+" + num(e.load) : "BW") : num(e.load) + e.unit);
const setsOf = e => e.sets + " × " + e.reps.replace(/(\d)-(\d)/, "$1–$2");
const hours = (m, h12) => (h12 ? (m.start % 12 || 12) + "–" + (m.end % 12 || 12) + (m.end >= 12 ? "pm" : "am") : m.start + ":00–" + m.end + ":00");

// Lower on Sunday if not done that week; else the upper session due by that day and not done
// this week that has gone longest; on the first lift day with nothing due, the next one not done.
function pickFor(day, done, forward) {
  const wd = partsOf(day).weekday, monday = day - off(wd), week = sid => (done[sid] ?? -1e9) >= monday;
  const by = f => (a, b) => f(a) - f(b) || ORDER.indexOf(a) - ORDER.indexOf(b);
  if (ON_DAY[wd] === "lower" && !week("lower")) return "lower";
  const due = ORDER.filter(sid => sid !== "lower" && off(LIFT_DAY[sid]) <= off(wd) && !week(sid)).sort(by(sid => done[sid] ?? -1e9));
  if (due.length) return due[0];
  if (!forward) return null;
  return ORDER.filter(sid => !week(sid)).sort(by(sid => off(LIFT_DAY[sid])))[0] || null;
}

function plan(ctx) {
  const d = ctx.state.d;
  if (!d) return null;
  const zone = ctx.timeZone, today = dayOf(ctx.now, zone), done = {};
  for (const sid of ORDER) { const x = dayOf(d.done[sid], zone); if (!isNaN(x)) done[sid] = x; }
  const ls = dayOf(d.last.date, zone);
  if (ORDER.includes(d.last.type) && !isNaN(ls) && !(done[d.last.type] >= ls)) done[d.last.type] = ls;
  const lifted = ORDER.some(sid => done[sid] === today);
  let sid = "upper_a", day = today;
  for (let i = 0; i < 8; i++) {
    const x = today + i;
    if (!(partsOf(x).weekday in ON_DAY) || (i === 0 && lifted)) continue;
    const got = pickFor(x, done, i === 0);
    if (got) { sid = got; day = x; break; }
  }
  const i = day - today, loc = ctx.locale;
  const when = i === 0 ? "Today" : i === 1 ? "Tomorrow" : sayDay(day, loc, { weekday: "short" });
  const label = i < 2 ? when + ", " + sayDay(day, loc, { day: "numeric", month: "short" }) : sayDay(day, loc, { weekday: "long", day: "numeric", month: "short" });
  const rows = (d.slots[sid] || []).map(e => ({ name: short(e.name), load: loadOf(e), sets: setsOf(e) }));
  const hour = +formatOf("en-US", { hour: "numeric", hourCycle: "h23", timeZone: zone }).format(new Date(ctx.now)) % 24;
  let match = null;
  for (let k = 0; k < 8 && !match; k++) { const m = BALL[partsOf(today + k).weekday]; if (m && !(k === 0 && hour >= m.end)) match = { ...m, k, day: today + k }; }
  const pending = !!d.last.date && d.last.date + " " + d.last.name !== d.after && d.last.date >= d.after.slice(0, 10);
  return { sid, day, i, name: NAME[sid], when, label, rows, done, today, match, pending };
}

// The line under the hero: loads that wait for tonight's review, else the next match.
function infoOf(p, ctx) {
  if (p.pending) return { icon: "arrows-clockwise", label: "Loads pending", text: "New loads after 10pm" };
  const m = p.match;
  if (!m) return null;
  const at = m.k === 0 ? "Tonight" : m.k === 1 ? "Tomorrow" : sayDay(m.day, ctx.locale, { weekday: "short" });
  return { icon: "soccer-ball", label: "Football", text: at + " " + hours(m, ctx.units.hours === 12) };
}

const empty = (ctx, f) => VStack({ ...base, align: "leading" }, go(VStack({ align: "leading", spacing: 2, ...FULL },
  Icon("barbell", { font: 28, color: accent, style: "fill", label: "Gym" }), Spacer(),
  second("Next session", 15), t("Loading", f === "small" ? 17 : 28, "bold"))));

// A lift on 1 line: the load leads on a chip, the name, then sets × reps at the right edge.
const line = (r, h) => HStack({ spacing: 10, height: h, ...LEFT },
  chip(r.load, 13, { width: 76, height: 26, cornerRadius: 8, padding: 0, accentable: true }),
  t(r.name, 13, "semibold", { lineLimit: 2, lineGap: 0, ...LEFT }),
  second(r.sets, 13, { fixedSize: true }));

function top(p, ctx) {
  const info = infoOf(p, ctx);
  return HStack({ align: "top", spacing: 8, ...LEFT },
    go(VStack({ align: "leading", spacing: 2, ...LEFT },
      second(p.label, 15),
      t(p.name, 34, "bold", { accentable: true }),
      info ? HStack({ spacing: 6, ...LEFT }, Icon(info.icon, { font: 17, color: accent, label: info.label }), second(info.text, 15)) : null)),
    round("arrow-clockwise", "Refresh", "refresh", {}, { frameAlign: "topTrailing" }));
}

// This week, Monday first: the lift or match of each day, a tick on lifts done, the next one lit.
function week(p, ctx, h) {
  const monday = p.today - off(partsOf(p.today).weekday);
  const cells = daysFrom(monday, 7).map(x => {
    const wd = partsOf(x).weekday, next = x === p.day, lift = next ? p.sid : ON_DAY[wd], ball = !lift && BALL[wd];
    const did = !!lift && !next && p.done[lift] >= monday, past = x < p.today, fg = next ? ground : ink;
    return VStack({ spacing: 4, padding: { vertical: 10 }, maxWidth: "infinity", maxHeight: "infinity", background: next ? accent : well, cornerRadius: 12, ...(x === p.today ? { border: { color: ink, width: 2 } } : {}) },
      t(sayDay(x, ctx.locale, { weekday: "narrow" }), 13, "regular", { color: next ? ground : gray }),
      t(String(partsOf(x).n), 15, "semibold", { color: fg }),
      Spacer({ minLength: 0 }),
      Icon(did ? "check" : "soccer-ball", { font: 17, weight: "bold", color: did ? accent : past ? muted : gray, hidden: !did && !ball, label: did ? NAME[lift] + " done" : "Football" }),
      t(lift ? TAG[lift] : ball ? ball.side : "–", 15, "bold", { color: next ? ground : past && !did ? muted : fg }));
  });
  return go(VStack({ align: "leading", spacing: 8, height: h, ...LEFT }, second("This week", 15), HStack({ spacing: 6, maxHeight: "infinity" }, cells)));
}

widget = {
  layout: 2,
  initialState: { d: null, at: 0 },
  refreshMinutes: EVERY,
  leftOut: { small: ["refresh"] },
  async load(ctx) {
    const r = await fetch(SOURCE);
    if (!r.ok) throw new Error("HTTP " + r.status + " for state.json: " + (await r.text()).slice(0, 200));
    const j = await r.json();
    if (!j || !j.slots || typeof j.slots !== "object") throw new Error("state.json has no slots");
    const slots = {}, done = {}, ls = j.last_session || {}, ld = j.last_done || {};
    for (const sid of ORDER) {
      slots[sid] = (Array.isArray(j.slots[sid]) ? j.slots[sid] : []).filter(e => e && e.name).slice(0, 12).map(e => ({ name: String(e.name), sets: +e.sets || 0, reps: String(e.reps ?? ""), load: +e.load || 0, unit: String(e.unit || "kg") }));
      if (typeof ld[sid] === "string") done[sid] = ld[sid];
    }
    ctx.state.d = { slots, done, last: { date: String(ls.date || ""), type: String(ls.type || ""), name: String(ls.name || "") }, after: String(j.rx_after || "") };
    ctx.state.at = ctx.now;
  },
  timeline(ctx) {
    const d = new Date(ctx.now), ends = [0, 1, 2].filter(k => BALL[(d.getDay() + k) % 7]).map(k => new Date(d.getFullYear(), d.getMonth(), d.getDate() + k, 22, 0, 1).getTime());
    return [...midnights(ctx.now).map(e => e.at), ...ends].filter(at => at > ctx.now).sort((a, b) => a - b).map(at => ({ at, state: {} }));
  },
  actions: { async refresh(ctx) { await widget.load(ctx); } },
  render(ctx) {
    const f = ctx.family, p = plan(ctx);
    if (!p) return empty(ctx, f);
    const listRoot = { ...base, padding: { top: 0, bottom: 4, horizontal: 4 } };
    if (f === "small") return List({ ...listRoot, id: "lifts", spacing: 0 },
      Header({ height: 32 }, t(p.name, 15, "semibold", { ...LEFT, minScale: 0.8 })),
      p.rows.map(r => VStack({ align: "leading", spacing: 0, height: ctx.height - 68, ...LEFT },
        VStack({ align: "leading", spacing: 6, ...LEFT }, t(r.name, 15, "semibold", { lineLimit: 2, lineGap: 0 }), second(r.sets, 13)),
        Spacer({ minLength: 0 }),
        go(chip(r.load, 20, { height: 36, padding: { horizontal: 10 }, maxWidth: "infinity", frameAlign: "leading", margin: { horizontal: -4 }, accentable: true })))));
    if (f === "medium") return ZStack({ ...listRoot, align: "topTrailing" },
      List({ id: "lifts", spacing: 0 },
        Header({ height: 32, padding: { trailing: 32 } }, go(t(p.name + " · " + p.when, 15, "semibold", { ...LEFT, height: 32, minScale: 0.8 }))),
        p.rows.map(r => go(HStack({ spacing: 10, height: Math.floor((ctx.height - 68) / 2), ...LEFT },
          chip(r.load, 15, { width: 84, padding: 0, accentable: true }),
          VStack({ align: "leading", spacing: 4, ...LEFT }, t(r.name, 13, "semibold"), second(r.sets, 13)))))),
      round("arrow-clockwise", "Refresh", "refresh", {}, { frameAlign: "trailing" }));
    const n = Math.max(p.rows.length, 1), TOP = 84, WEEK = f === "extraLarge" ? 150 : 0;
    const h = Math.floor((ctx.height - 40 - TOP - 8 - (WEEK ? WEEK + 8 : 0)) / n);
    return VStack({ ...base, align: "leading", spacing: 8 },
      top(p, ctx),
      WEEK ? week(p, ctx, WEEK) : null,
      List({ id: "lifts", spacing: 0 }, p.rows.map(r => go(line(r, Math.min(Math.max(h, 32), 44))))));
  },
  lockScreen: {
    circular: ctx => {
      const p = plan(ctx);
      if (!p) return VStack({ spacing: 0 }, Icon("barbell", { font: 20, label: "Gym" }), Text("Gym", { font: 13, color: "secondary" }));
      if (p.match && p.match.k === 0) return VStack({ spacing: 0 }, Icon("soccer-ball", { font: 20, label: "Football tonight" }), Text(hours(p.match, ctx.units.hours === 12).split("–")[0] + (ctx.units.hours === 12 ? "pm" : ""), { font: 13, lineLimit: 1, minScale: 0.6 }));
      return VStack({ spacing: 0 }, Text(p.when === "Tomorrow" ? "Tmrw" : p.when, { font: 13, color: "secondary", lineLimit: 1, minScale: 0.6 }), Text(CODE[p.sid], { font: 17, weight: "bold", lineLimit: 1, minScale: 0.6 }));
    },
    rectangular: ctx => {
      const p = plan(ctx), L = { font: 15, lineLimit: 1, minScale: 0.6 };
      const box = (...kids) => VStack({ align: "leading", spacing: 0, ...LEFT }, kids);
      if (!p) return box(Text("Gym plan", { ...L, weight: "semibold" }), Text("Loading", { ...L, color: "secondary" }));
      const m = p.match;
      if (m && m.k === 0) return box(Text("Football tonight", { ...L, weight: "semibold" }), Text(hours(m, ctx.units.hours === 12) + " · " + m.kind, L), Text(m.venue, { ...L, color: "secondary", privacy: true }));
      const [a, b] = p.rows;
      return box(Text(p.name + " · " + p.when, { ...L, weight: "semibold" }),
        a ? Text(a.name + " " + a.load, L) : Text("No lifts set", L),
        b ? Text(b.name + " " + b.load, { ...L, color: "secondary" }) : null);
    },
    inline: ctx => {
      const p = plan(ctx);
      if (!p) return Text("Gym plan loading");
      if (p.match && p.match.k === 0) return Text("Football tonight " + hours(p.match, ctx.units.hours === 12).split("–")[0] + (ctx.units.hours === 12 ? "pm" : ""));
      return Text("Gym: " + p.name + " " + p.when);
    },
  },
};
