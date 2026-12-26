// Reads the workout file that Hevy exports. No page code in here, so that node can test it.
import D from "./data.js";
import { uid, stamp, toKg, day } from "./logic.js";
const MAP = {
  bench: "Bench Press (Barbell)|Bench Press (Smith Machine)", "incline-bench": "Incline Bench Press (Barbell)|Incline Bench Press (Smith Machine)", "db-bench": "Bench Press (Dumbbell)", "incline-db": "Incline Bench Press (Dumbbell)",
  "chest-machine": "Chest Press (Machine)|Iso-Lateral Chest Press (Machine)", "pec-deck": "Pec Deck (Machine)|Butterfly (Pec Deck)|Chest Fly (Machine)", "cable-fly": "Cable Fly Crossovers|Seated Chest Flys (Cable)|Low Cable Fly Crossovers", dip: "Chest Dip|Triceps Dip|Chest Dip (Weighted)|Triceps Dip (Weighted)", "push-up": "Push Up",
  squat: "Squat (Barbell)|Full Squat", "front-squat": "Front Squat", "leg-press": "Leg Press (Machine)|Leg Press Horizontal (Machine)", "hack-squat": "Hack Squat (Machine)|Hack Squat", "leg-extension": "Leg Extension (Machine)", "split-squat": "Bulgarian Split Squat", lunge: "Lunge (Dumbbell)|Walking Lunge (Dumbbell)|Reverse Lunge (Dumbbell)",
  rdl: "Romanian Deadlift (Barbell)", "hip-thrust": "Hip Thrust (Barbell)|Hip Thrust (Machine)|Hip Thrust", "lying-curl": "Lying Leg Curl (Machine)", "seated-leg-curl": "Seated Leg Curl (Machine)", "calf-raise": "Standing Calf Raise (Machine)|Standing Calf Raise (Barbell)|Standing Calf Raise (Smith)", "seated-calf": "Seated Calf Raise",
  deadlift: "Deadlift (Barbell)|Sumo Deadlift", row: "Bent Over Row (Barbell)|Pendlay Row (Barbell)", "db-row": "Dumbbell Row|Bent Over Row (Dumbbell)", "pull-up": "Pull Up|Pull Up (Weighted)|Wide Pull Up", "chin-up": "Chin Up|Chin Up (Weighted)", pulldown: "Lat Pulldown (Cable)|Lat Pulldown (Machine)|Lat Pulldown - Close Grip (Cable)|Reverse Grip Lat Pulldown (Cable)",
  "cable-row": "Seated Cable Row - V Grip (Cable)|Seated Cable Row - Bar Grip|Seated Cable Row - Bar Wide Grip|Seated Row (Machine)", "tbar-row": "T Bar Row", shrug: "Shrug (Barbell)", "back-extension": "Back Extension (Hyperextension)",
  ohp: "Overhead Press (Barbell)|Standing Military Press (Barbell)|Seated Overhead Press (Barbell)", "db-press": "Shoulder Press (Dumbbell)|Overhead Press (Dumbbell)|Seated Shoulder Press (Dumbbell)|Arnold Press (Dumbbell)", "shoulder-machine": "Seated Shoulder Press (Machine)|Shoulder Press (Machine Plates)", "lateral-raise": "Lateral Raise (Dumbbell)|Single Arm Lateral Raise (Cable)", "rear-fly": "Rear Delt Reverse Fly (Dumbbell)", "face-pull": "Face Pull",
  "barbell-curl": "Bicep Curl (Barbell)|EZ Bar Biceps Curl", "db-curl": "Bicep Curl (Dumbbell)|Seated Incline Curl (Dumbbell)|Concentration Curl", "hammer-curl": "Hammer Curl (Dumbbell)", "preacher-curl": "Preacher Curl (Barbell)|Preacher Curl (Machine)", "cable-curl": "Bicep Curl (Cable)", pushdown: "Triceps Pushdown|Triceps Rope Pushdown",
  "skull-crusher": "Skullcrusher (Barbell)", "close-bench": "Bench Press - Close Grip (Barbell)", "overhead-ext": "Overhead Triceps Extension (Cable)|Triceps Extension (Cable)|Triceps Extension (Barbell)", "wrist-curl": "Seated Palms Up Wrist Curl|Behind the Back Bicep Wrist Curl (Barbell)",
  "cable-crunch": "Cable Crunch", "leg-raise": "Hanging Leg Raise|Hanging Knee Raise", "ab-wheel": "Ab Wheel", "sit-up": "Sit Up", "russian-twist": "Russian Twist (Bodyweight)", woodchop: "Cable Twist (Down to up)|Cable Twist (Up to down)",
};
const key = s => s.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim(), KNOWN = new Map(D.lifts.map(e => [key(e.name), e.id]));
for (const id in MAP) for (const n of MAP[id].split("|")) KNOWN.set(key(n), id);

export function csv(text) {
  const rows = [[]]; let cell = "", quoted = false; text = text.replace(/^\uFEFF/, "");
  const first = text.split("\n", 1)[0], sep = [",", ";", "\t"].sort((a, b) => first.split(b).length - first.split(a).length)[0];
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) { if (c !== '"') cell += c; else if (text[i + 1] === '"') { cell += c; i++; } else quoted = false; }
    else if (c === '"') quoted = true;
    else if (c === sep) { rows.at(-1).push(cell); cell = ""; }
    else if (c === "\n") { rows.at(-1).push(cell); cell = ""; rows.push([]); }
    else if (c !== "\r") cell += c;
  }
  rows.at(-1).push(cell);
  return rows.filter(r => r.some(x => x.trim()));
}
const MONTHS = "jan feb mar apr may jun jul aug sep oct nov dec".split(" ");
/** "28 Mar 2025, 17:29", "Mar 28, 2025, 5:29 PM" and "2025-03-28 17:29:00". */
export function when(s = "") {
  s = s.replace(/[\u202f\u00a0]/g, " ").trim(); let y, m, d;
  const iso = s.match(/^(\d{4})-(\d\d)-(\d\d)/), a = s.match(/^(\d{1,2})\s+([a-z]{3})[a-z]*\.?,?\s+(\d{4})/i), b = s.match(/^([a-z]{3})[a-z]*\.?\s+(\d{1,2}),?\s+(\d{4})/i);
  if (iso) { if (/(z|[+-]\d\d:?\d\d)$/i.test(s)) { const t = new Date(s); return isNaN(t) ? null : t; } [y, m, d] = [+iso[1], iso[2] - 1, +iso[3]]; }
  else if (a) [y, m, d] = [+a[3], MONTHS.indexOf(a[2].toLowerCase()), +a[1]]; else if (b) [y, m, d] = [+b[3], MONTHS.indexOf(b[1].toLowerCase()), +b[2]]; else return null;
  const t = s.match(/(\d{1,2}):(\d\d)(?::(\d\d))?\s*([ap]m)?/i); let h = t ? +t[1] : 12;
  if (t?.[4]) h = h % 12 + (t[4].toLowerCase() === "pm" ? 12 : 0);
  return m < 0 ? null : new Date(y, m, d, h, t ? +t[2] : 0, +(t?.[3] ?? 0));
}
const n = s => { const v = parseFloat(String(s ?? "").replace(",", ".")); return Number.isFinite(v) ? v : 0; };

/** Changes nothing. Gives back what would be added. */
export function read(text, d) {
  const [head, ...rows] = csv(text), col = Object.fromEntries((head ?? []).map((h, i) => [h.trim().toLowerCase(), i]));
  const lbs = col.weight_lbs ?? col.weight_lb, kgs = col.weight_kg, need = ["start_time", "exercise_title", "reps"].filter(c => col[c] === undefined);
  if (need.length || (lbs ?? kgs) === undefined) throw new Error("This is not a Hevy workout export. In Hevy, choose Export Workouts.");
  const get = (r, c) => (r[col[c]] ?? "").trim(), groups = new Map(); let skipped = 0, badDates = 0;
  for (const r of rows) {
    const reps = Math.round(n(get(r, "reps"))), type = get(r, "set_type").toLowerCase(), start = when(get(r, "start_time")), w = kgs !== undefined && r[kgs]?.trim() ? n(r[kgs]) : lbs !== undefined ? toKg(n(r[lbs]), "lb") : 0;
    if (!start) { badDates++; continue; }
    if (reps < 1 || type.startsWith("warm") || !get(r, "exercise_title")) { skipped++; continue; }
    const id = get(r, "start_time") + "|" + get(r, "title");
    if (!groups.has(id)) groups.set(id, { start, end: when(get(r, "end_time")) ?? start, name: get(r, "title") || "Workout", lifts: new Map() });
    const l = groups.get(id).lifts, t = get(r, "exercise_title"); if (!l.has(t)) l.set(t, []);
    l.get(t).push({ id: uid(), weightKg: Math.min(Math.max(w, 0), 1500), reps: Math.min(reps, 999), done: true });
  }
  if (!groups.size) throw new Error(badDates ? "The dates in this file could not be read. Nothing was added." : "This file has no sets with reps in it.");
  const custom = [], own = new Map(d.customExercises.map(e => [key(e.name), e.id])), heavy = new Set();
  for (const g of groups.values()) for (const [t, sets] of g.lifts) if (sets.some(x => x.weightKg > 0)) heavy.add(key(t));
  const idOf = t => {
    const k = key(t); if (KNOWN.has(k)) return KNOWN.get(k); if (own.has(k)) return own.get(k);
    const e = { id: "own-" + uid(), name: t.slice(0, 60), load: heavy.has(k) ? "weight" : "reps", primary: [], secondary: [], male: 0, female: 0 };
    custom.push(e); own.set(k, e.id); return e.id;
  };
  const have = new Set(d.workouts.map(w => day(w.start) + stamp(w.start).slice(11, 16) + w.name)), workouts = []; let again = 0;
  for (const g of [...groups.values()].sort((a, b) => a.start - b.start)) {
    if (have.has(day(g.start) + stamp(g.start).slice(11, 16) + g.name)) { again++; continue; }
    // Two Hevy names can be one lift here, so their sets go together.
    const by = new Map(); for (const [t, sets] of g.lifts) { const id = idOf(t); by.set(id, [...by.get(id) ?? [], ...sets]); }
    workouts.push({ id: uid(), name: g.name.slice(0, 60), start: stamp(g.start), end: stamp(g.end < g.start ? g.start : g.end), bodyweightKg: d.profile.bodyweightKg, exercises: [...by].map(([exerciseID, sets]) => ({ id: uid(), exerciseID, sets })) });
  }
  return { workouts, custom, again, skipped, badDates, sets: workouts.reduce((t, w) => t + w.exercises.reduce((a, e) => a + e.sets.length, 0), 0) };
}

/** Reads plans from text: a name on its own line, then "exercise | sets | reps | weight" lines. Changes nothing. */
export function routines(text, d) {
  const out = [], custom = [], own = new Map(d.customExercises.map(e => [key(e.name), e.id])); let bad = 0;
  for (let line of text.split("\n")) {
    line = line.replace(/[*#`]/g, "").trim(); if (!line) continue;
    const c = line.split("|").map(x => x.trim());
    if (c.length === 1) { out.push({ id: uid(), name: line.replace(/:$/, "").slice(0, 40), exercises: [] }); continue; }
    const k = key(c[0]), sets = Math.round(n((c[1].match(/\d+/) ?? [])[0])), w = n((c[3]?.match(/\d+([.,]\d+)?/) ?? [])[0]);
    if (!k || !sets) { bad++; continue; }
    if (!out.length) out.push({ id: uid(), name: "My workout", exercises: [] });
    let id = KNOWN.get(k) ?? own.get(k);
    if (!id) { id = "own-" + uid(); own.set(k, id); custom.push({ id, name: c[0].slice(0, 60), load: "weight", primary: [], secondary: [], male: 0, female: 0 }); }
    out.at(-1).exercises.push({ exerciseID: id, sets: Math.min(sets, 20), reps: Math.min(Math.round(n((c[2]?.match(/\d+/) ?? [])[0])), 999), weightKg: Math.min(toKg(w, /lb/i.test(c[3] ?? "") ? "lb" : /kg/i.test(c[3] ?? "") ? "kg" : d.profile.unit), 1500) });
  }
  return { routines: out.filter(r => r.exercises.length), custom, bad };
}
