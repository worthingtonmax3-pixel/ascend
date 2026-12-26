// The rules of the app, the same as Core/*.swift. No page code in here, so that node can test it.
import D from "./data.js";
// The iPhone app has 9 of these ranks, with the same floors. The others are only here so far.
export const TIERS = [["Wood", 0, "#A87B53", "#4B3422"], ["Stone", .12, "#A3A199", "#45443F"], ["Copper", .21, "#DE7544", "#642A10"], ["Bronze", .30, "#C9824F", "#5E3418"], ["Iron", .36, "#8C97AB", "#343B48"],
  ["Silver", .42, "#B4BFCC", "#4C5563"], ["Steel", .48, "#7DA9CB", "#25435B"], ["Gold", .55, "#E6B93D", "#6E500C"], ["Jade", .61, "#A6D05C", "#42601A"], ["Platinum", .68, "#3FC1A5", "#12574A"],
  ["Emerald", .74, "#2BD576", "#0B5A32"], ["Diamond", .80, "#5B8DF6", "#1E3C86"], ["Master", .85, "#9583FF", "#362B82"], ["Champion", .90, "#B469F0", "#51217A"], ["Legend", .95, "#F06BC0", "#7A1F58"],
  ["Titan", 1.0, "#E5484D", "#6B1518"], ["Mythic", 1.06, "#FF8142", "#7A2C0B"], ["Olympian", 1.12, "#7CE3F5", "#1C6A86"], ["Immortal", 1.21, "#FF6F91", "#6A1140"], ["Ascended", 1.30, "#FFE9A3", "#A8780F"]]
  .map(([name, floor, color, dark], i) => ({ i, name, floor, color, dark }));
export const rank = score => {
  const t = TIERS.findLast(t => score >= t.floor - 1e-9) ?? TIERS[0], top = TIERS[t.i + 1]?.floor ?? 1.40;
  return { score, ...t, next: TIERS[t.i + 1], lp: Math.max(0, Math.min(Math.trunc((score - t.floor) / (top - t.floor) * 100 + 1e-6), t.i === TIERS.length - 1 ? 100 : 99)) };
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
/** Calories used in a day, from people whose energy use was measured: the 2023 Dietary Reference Intakes for Energy, as Health Canada lists them.
    [base, per year of age, per cm, per kg] for each activity level. Up to age 18 the body also needs a little to grow. */
const ENERGY = {
  young: { male: [[-447.51, 3.68, 13.01, 13.15], [19.12, 3.68, 8.62, 20.28], [-388.19, 3.68, 12.66, 20.46], [-671.75, 3.68, 15.38, 23.25]], female: [[55.59, -22.25, 8.43, 17.07], [-297.54, -22.25, 12.77, 14.73], [-189.55, -22.25, 11.74, 18.34], [-709.59, -22.25, 18.22, 14.25]] },
  adult: { male: [[753.07, -10.83, 6.50, 14.10], [581.47, -10.83, 8.30, 14.94], [1004.82, -10.83, 6.52, 15.91], [-517.88, -10.83, 15.61, 19.11]], female: [[584.90, -7.01, 5.72, 11.71], [575.77, -7.01, 6.60, 12.14], [710.25, -7.01, 6.54, 12.34], [511.83, -7.01, 9.07, 12.56]] },
};
export const ACTIVITY = [["sitting", "Mostly sitting"], ["hour", "About 1 hour of walking or sport a day"], ["two", "About 2 hours of sport a day"], ["hard", "Over 2 hours of hard sport a day"]];
/** Older choices called training on most days "high", which is the hour, not the two hours that the research means. */
export const activity = p => ({ low: "sitting", mid: "hour", high: "hour" })[p.activity] ?? p.activity ?? "hour";
export function energy(p) {
  const [base, age, cm, kg] = ENERGY[p.age < 19 ? "young" : "adult"][p.sex][Math.max(0, ACTIVITY.findIndex(a => a[0] === activity(p)))];
  return base + age * p.age + cm * p.heightCm + kg * p.bodyweightKg + (p.age >= 19 ? 0 : p.age >= 14 ? 20 : p.sex === "male" ? 25 : 30);
}
/** Under 18 it never suggests eating less than the body uses. */
export function suggest(p) {
  const kcal = energy(p) + (p.goal === "bulk" ? 300 : p.goal === "cut" && p.age >= 18 ? -350 : p.recomp && p.age >= 18 ? -200 : 0);
  return { calorieGoal: Math.max(Math.round(kcal / 50) * 50, p.sex === "male" ? 1700 : 1400), proteinGoal: Math.round(p.bodyweightKg * 1.8 / 5) * 5 };
}
export const fresh = () => ({
  profile: { name: "", sex: "male", age: 0, heightCm: 0, bodyweightKg: 0, goal: "maintain", unit: "kg", currency: "USD", calorieGoal: 2500, proteinGoal: 140, stepGoal: 8000, weeklyWorkouts: 4, incomeGoal: 0, onboarded: false },
  workouts: [], foods: [], money: [], recurring: [], steps: {}, weighIns: [], lockedDays: [], customExercises: [], routines: [],
  habits: [{ id: uid(), name: "Drink enough water", icon: "drop.fill", days: [] }, { id: uid(), name: "Sleep 8 hours", icon: "moon.fill", days: [] }],
});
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
const typed = (w, id) => w.name === "My lift" && w.exercises[0]?.exerciseID === id;
/** Keeps a best set that was typed in. A lower one corrects the last one that was typed, so mistakes can be fixed. */
export function setLift(d, id, weightKg, reps, now = new Date()) {
  const ex = book(d)[id], value = s => measure(ex, s, d.profile.bodyweightKg), k = day(now);
  d.workouts = d.workouts.filter(w => !typed(w, id) || (day(w.start) !== k && measure(ex, w.exercises[0].sets[0], w.bodyweightKg) <= value({ weightKg, reps })));
  d.workouts.push({ id: uid(), name: "My lift", start: stamp(now), end: stamp(now), bodyweightKg: d.profile.bodyweightKg, exercises: [{ id: uid(), exerciseID: id, sets: [{ id: uid(), weightKg, reps, done: true }] }] });
}
export const dropLift = (d, id) => d.workouts.filter(w => !typed(w, id));

/** Search results from Open Food Facts as foods in the shape of foods.json. People type that database in,
    so what has no calories, or calories that don't fit its protein, carbs and fat, is left out, and so are copies. */
export function onlineFoods(json, text) {
  const best = new Map(), q = words(text), ok = v => Number.isFinite(+v) && +v >= 0 ? +v : null, r = v => Math.round(v * 10) / 10;
  (json.hits ?? []).forEach((h, at) => {
    const n = h.nutriments ?? {}, kcal = ok(n["energy-kcal_100g"]) ?? (ok(n["energy-kj_100g"]) ?? NaN) / 4.184, [p, c, f] = ["proteins", "carbohydrates", "fat"].map(k => ok(n[k + "_100g"]) ?? 0);
    if (!(kcal <= 905) || p > 100 || c > 100 || f > 100 || p + c + f > 105 || Math.abs(kcal - 4 * p - 4 * c - 9 * f) > Math.max(20, kcal * .2)) return;
    let name = String(h.product_name_en || h.product_name || "").replace(/\s+/g, " ").trim(); if (!/\p{L}{2}/u.test(name)) return;
    if (name === name.toUpperCase()) name = name.toLowerCase(); name = name[0].toUpperCase() + name.slice(1);
    let brand = [].concat(h.brands ?? [])[0]; brand = String(brand ?? "").split(",")[0].replace(/^\w\w:/, "").replace(/-/g, " ").trim(); if (brand && brand === brand.toLowerCase()) brand = brand.replace(/(^| )\p{L}/gu, x => x.toUpperCase());
    if (name.length > 45) name = name.slice(0, 45).replace(/\s+\S*$/, "").replace(/[\s,;&(-]+$/, "");
    if (brand && brand.length < 25 && !words(brand).every(w => words(name).includes(w))) name += ` (${brand})`;
    const all = words(name); if (!q.every(w => all.some(x => x.startsWith(w)))) return;
    const g = ok(h.serving_quantity), portion = g >= 1 && g <= 1500 ? [Math.abs(g - 100) < .5 ? "100 g" : "1 serving", r(g)] : [], food = [name, Math.round(kcal), r(p), r(c), r(f), portion[0] === "1 serving" ? portion : []];
    const k = all.sort().join(" "), row = { food, at, scans: +h.unique_scans_n || 0 }, old = best.get(k);
    if (!old) best.set(k, row); else if (row.scans > old.scans) best.set(k, { ...row, at: old.at });
  });
  return [...best.values()].sort((a, b) => a.at - b.at).slice(0, 40).map(x => x.food);
}
