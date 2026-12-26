// The rules of the app, the same as Core/*.swift. No page code in here, so that node can test it.
import D from "./data.js";
export const TIERS = [["Wood", 0, "#A87B53", "#4B3422"], ["Bronze", .30, "#C9824F", "#5E3418"], ["Silver", .42, "#B4BFCC", "#4C5563"], ["Gold", .55, "#E6B93D", "#6E500C"],
  ["Platinum", .68, "#3FC1A5", "#12574A"], ["Diamond", .80, "#5B8DF6", "#1E3C86"], ["Champion", .90, "#B469F0", "#51217A"], ["Titan", 1.0, "#E5484D", "#6B1518"], ["Olympian", 1.12, "#7CE3F5", "#1C6A86"]]
  .map(([name, floor, color, dark], i) => ({ i, name, floor, color, dark }));
export const rank = score => {
  const t = TIERS.findLast(t => score >= t.floor - 1e-9) ?? TIERS[0], top = TIERS[t.i + 1]?.floor ?? 1.30;
  return { score, ...t, next: TIERS[t.i + 1], lp: Math.max(0, Math.min(Math.trunc((score - t.floor) / (top - t.floor) * 100 + 1e-6), t.i === 8 ? 100 : 99)) };
};
export const GROUPS = { Chest: ["chest"], Back: ["lats", "midBack", "traps", "lowerBack"], Shoulders: ["frontDelts", "sideDelts", "rearDelts"], Arms: ["biceps", "triceps", "forearms"], Core: ["abs", "obliques"], Legs: ["quads", "hamstrings", "glutes", "calves"] };
export const muscleName = m => { const s = m.replace(/[A-Z]/g, c => " " + c.toLowerCase()); return s[0].toUpperCase() + s.slice(1); };

const pad = n => String(n).padStart(2, "0");
export const day = (d = new Date()) => (d = new Date(d), `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`);
export const month = d => day(d).slice(0, 7);
export const stamp = (d = new Date()) => new Date(d).toISOString().replace(/\.\d+Z$/, "Z"); // the form that the iPhone app reads
export const uid = () => crypto.randomUUID().toUpperCase();
export const addDays = (d, n) => (d = new Date(d), d.setDate(d.getDate() + n), d);
export const num = s => { const n = parseFloat(String(s ?? "").replace(",", ".").replace(/[^\d.-]/g, "")); return Number.isFinite(n) && n >= 0 ? n : 0; };

const LB = 2.2046226218;
export const fromKg = (kg, u) => u === "lb" ? kg * LB : kg;
export const toKg = (v, u) => u === "lb" ? v / LB : v;
export const fmt = (n, dec = 0) => (Math.round((n + Number.EPSILON) * 10 ** dec) / 10 ** dec).toLocaleString("en", { maximumFractionDigits: dec });
export const weight = (kg, u) => `${fmt(fromKg(kg, u), 1)} ${u}`;

export const oneRepMax = (w, reps) => reps > 0 && w > 0 ? w * 36 / (37 - Math.min(reps, 12)) : 0;
const scaled = (kg, sex) => { const r = sex === "male" ? 80 : 62; return r * (Math.max(kg, 30) / r) ** .67; };
export const measure = (ex, s, bw) => ex.load === "reps" ? s.reps : oneRepMax(s.weightKg + (ex.load === "bodyweight" ? bw : 0), s.reps);
export const score = (ex, m, bw, sex) => !(ex[sex] > 0 && m > 0) ? 0 : ex.load === "reps" ? m / ex[sex] : m / scaled(bw, sex) / ex[sex];
export const book = d => Object.fromEntries([...D.lifts, ...d.customExercises].map(e => [e.id, e]));
export const target = (tier, ex, reps, bw, sex) => {
  const w = tier.floor * ex[sex] * scaled(bw, sex) * (37 - Math.min(Math.max(reps, 1), 12)) / 36;
  return ex.load === "bodyweight" ? Math.max(0, w - bw) : w;
};
export const bestText = (b, ex, u) => ex.load === "reps" || (ex.load === "bodyweight" && !(b.weightKg > 0)) ? `${b.reps} reps` : `${ex.load === "bodyweight" ? "+" : ""}${weight(b.weightKg, u)} x ${b.reps}`;

export function stats(d) {
  const bests = {}, prs = [], bk = book(d), sex = d.profile.sex;
  for (const w of [...d.workouts].sort((a, b) => Date.parse(a.start) - Date.parse(b.start))) {
    const now = {};
    for (const e of w.exercises) {
      const ex = bk[e.exerciseID];
      if (ex) for (const s of e.sets) if (s.done && s.reps > 0) {
        const m = measure(ex, s, w.bodyweightKg);
        if (m > (now[ex.id]?.e1rm ?? 0)) now[ex.id] = { id: ex.id, score: score(ex, m, w.bodyweightKg, sex), e1rm: m, weightKg: s.weightKg, reps: s.reps, date: w.start };
      }
    }
    for (const id in now) {
      const b = now[id], old = bests[id];
      if (b.e1rm > (old?.e1rm ?? 0) + .001) {
        if (old) prs.unshift({ ...b, previous: old.e1rm });
        bests[id] = { ...b, score: Math.max(b.score, old?.score ?? 0) };
      } else if (old && b.score > old.score) old.score = b.score;
    }
  }
  const muscles = {};
  for (const b of Object.values(bests)) if (b.score > 0) {
    for (const m of bk[b.id].primary) muscles[m] = Math.max(muscles[m] ?? 0, b.score);
    for (const m of bk[b.id].secondary) muscles[m] = Math.max(muscles[m] ?? 0, b.score * .8);
  }
  const groups = Object.fromEntries(Object.entries(GROUPS).map(([g, ms]) => [g, Math.max(0, ...ms.map(m => muscles[m] ?? 0))]));
  return { bests, prs, muscles, groups, overall: rank(Object.values(groups).reduce((a, b) => a + b, 0) / 6) };
}

export const foodOn = (d, k) => d.foods.filter(f => day(f.date) === k).reduce((t, f) => (["kcal", "protein", "carbs", "fat"].forEach(x => t[x] += f[x]), t), { kcal: 0, protein: 0, carbs: 0, fat: 0 });
export function quests(d, k) {
  const p = d.profile, f = foodOn(d, k), st = d.steps[k] ?? 0, goal = Math.max(p.calorieGoal, 1);
  return [
    { id: "steps", name: `Walk ${fmt(p.stepGoal)} steps`, detail: `${fmt(st)} so far`, progress: st / Math.max(p.stepGoal, 1) },
    { id: "protein", name: `Eat ${p.proteinGoal} g of protein`, detail: `${fmt(f.protein)} g so far`, progress: f.protein / Math.max(p.proteinGoal, 1) },
    { id: "kcal", name: "Hit your calories", detail: `${fmt(f.kcal)} of ${fmt(goal)}`, progress: f.kcal >= goal * .9 && f.kcal <= goal * 1.1 ? 1 : Math.min(f.kcal / goal, .99) },
    ...d.habits.map(h => ({ id: h.id, habit: true, name: h.name, progress: h.days.includes(k) ? 1 : 0 })),
  ].map(q => ({ ...q, done: q.progress >= 1 }));
}
export const lockedIn = q => q.length > 0 && q.filter(x => x.done).length >= q.length * .6 - 1e-9;
export function streak(days, today = new Date()) {
  const s = new Set(days); let n = 0, d = addDays(today, 0);
  if (!s.has(day(d))) d = addDays(d, -1);
  while (s.has(day(d))) { n++; d = addDays(d, -1); }
  return n;
}
export const weekStart = (d = new Date()) => (d = new Date(d), d.setHours(0, 0, 0, 0), addDays(d, -((d.getDay() + 6) % 7)));
export const thisWeek = (d, now = new Date()) => { const a = +weekStart(now), b = +addDays(a, 7); return new Set(d.workouts.filter(w => Date.parse(w.start) >= a && Date.parse(w.start) < b).map(w => day(w.start))).size; };
export const total = (d, kind, k) => d.money.reduce((t, m) => m.kind === kind && month(m.date) === k ? t + m.amount : t, 0);
/** Adds each repeating item once per month, also for months in which the app stayed closed. */
export function repeat(d, now = new Date()) {
  for (const r of d.recurring) for (let i = 0; i < 120; i++) {
    const [y, m] = r.lastMonth.split("-").map(Number), days = new Date(y, m + 1, 0).getDate(), due = new Date(y, m, Math.min(r.day, days));
    if (!(due <= now)) break;
    d.money.push({ id: uid(), date: stamp(due), kind: r.kind, category: r.category, note: r.note, amount: r.amount, recurringID: r.id });
    r.lastMonth = month(due);
  }
}
/** Mifflin-St Jeor. Under 18 it never suggests eating less than the body needs. */
export function suggest(p) {
  const kcal = (10 * p.bodyweightKg + 6.25 * p.heightCm - 5 * p.age + (p.sex === "male" ? 5 : -161)) * 1.5 + (p.goal === "bulk" ? 300 : p.goal === "cut" && p.age >= 18 ? -350 : 0);
  return { calorieGoal: Math.max(Math.round(kcal / 50) * 50, p.sex === "male" ? 1700 : 1400), proteinGoal: Math.round(p.bodyweightKg * 1.8 / 5) * 5 };
}
export const fresh = () => ({
  profile: { name: "", sex: "male", age: 0, heightCm: 0, bodyweightKg: 0, goal: "maintain", unit: "kg", currency: "USD", calorieGoal: 2500, proteinGoal: 140, stepGoal: 8000, weeklyWorkouts: 4, incomeGoal: 0, onboarded: false },
  workouts: [], foods: [], money: [], recurring: [], steps: {}, weighIns: [], lockedDays: [], customExercises: [], routines: [],
  habits: [{ id: uid(), name: "Drink enough water", icon: "drop.fill", days: [] }, { id: uid(), name: "Sleep 8 hours", icon: "moon.fill", days: [] }],
});
/** A planned exercise as empty sets. With no planned weight, it takes the weight from last time. */
export const planned = d => e => {
  const last = [...d.workouts].sort((a, b) => Date.parse(b.start) - Date.parse(a.start)).flatMap(w => w.exercises).find(x => x.exerciseID === e.exerciseID)?.sets ?? [];
  return { id: uid(), exerciseID: e.exerciseID, sets: Array.from({ length: Math.max(1, e.sets) }, (_, i) => ({ id: uid(), weightKg: e.weightKg || (last[i] ?? last.at(-1))?.weightKg || 0, reps: e.reps || (last[i] ?? last.at(-1))?.reps || 0, done: false })) };
};
/** A plan with the sets and reps of a workout that was done, such as one from Hevy. */
export const routineFrom = w => ({ id: uid(), name: w.name, exercises: w.exercises.map(e => ({ exerciseID: e.exerciseID, sets: e.sets.length, reps: Math.max(...e.sets.map(s => s.reps)), weightKg: 0 })) });
/** Opens a saved log or a backup file. Throws if the text is something else. */
export function open(text) {
  const o = JSON.parse(text);
  if (!o || typeof o.profile !== "object" || !Array.isArray(o.workouts) || !Array.isArray(o.foods)) throw new Error("Not an Ascend backup");
  const f = fresh();
  return { ...f, ...o, profile: { ...f.profile, ...o.profile } };
}

const words = s => s.toLowerCase().replace(/['\u2019]/g, "").split(/[^a-z0-9%]+/).filter(Boolean).map(w => w.length > 3 ? w.replace(/(?<!s)s$/, "") : w);
/** Best matches first. A food is [name, kcal, protein, carbs, fat, [portion, grams, ...]], for 100 g. */
export function findFoods(list, text, most = 40) {
  const q = words(text), hits = [];
  if (!q.length) return hits;
  list.forEach((f, i) => {
    const w = f.words ??= words(f[0]), lead = f.lead ??= words(f[0].split(",")[0]).join(" "); let score = w.length;
    for (const x of q) { let at = w.indexOf(x); if (at < 0) { at = w.findIndex(y => y.startsWith(x)); if (at < 0) return; score += 3; } score += at * 2; }
    if (lead === q.join(" ")) score -= 12;
    hits.push([score, i]);
  });
  return hits.sort((a, b) => a[0] - b[0] || a[1] - b[1]).slice(0, most).map(h => h[1]);
}
export const portionsOf = f => [...Array.from({ length: f[5].length / 2 }, (_, i) => [f[5][i * 2], f[5][i * 2 + 1]]), ["100 g", 100], ["1 g", 1]];
export const eaten = (f, grams) => { const r = x => Math.round(x * grams / 10) / 10; return { kcal: Math.round(f[1] * grams / 100), protein: r(f[2]), carbs: r(f[3]), fat: r(f[4]) }; };
/** The days of a month with a finished workout, each with that workout's id. Two workouts in a day count once. */
export const gymDays = (d, k) => Object.fromEntries(d.workouts.filter(w => month(w.start) === k).map(w => [day(w.start), w.id]));
