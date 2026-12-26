import fs from "node:fs";
import assert from "node:assert/strict";
import * as L from "./logic.js";
import D from "./data.js";
import * as H from "./hevy.js";
const w = (id, kg, reps, date, done = true, bw = 80) => ({ id: L.uid(), name: "T", start: date, end: date, bodyweightKg: bw, exercises: [{ id: L.uid(), exerciseID: id, sets: [{ id: L.uid(), weightKg: kg, reps, done }] }] });
const at = (y, m, d) => new Date(y, m - 1, d, 12);
const t = {};
t.oneRep = () => { assert.equal(L.oneRepMax(100, 1), 100); assert.equal(L.oneRepMax(100, 5), 112.5); assert.equal(L.oneRepMax(100, 12), L.oneRepMax(100, 40)); };
t.tiers = () => { for (const x of L.TIERS) { assert.equal(L.rank(x.floor).i, x.i); assert.equal(L.rank(x.floor).lp, 0); } assert.equal(L.rank(.5499).lp, 99); assert.equal(L.rank(5).lp, 100); };
t.prs = () => {
  const d = L.fresh(); d.workouts = [w("bench", 100, 1, "2026-01-01T12:00:00Z"), w("bench", 110, 1, "2026-02-01T12:00:00Z"), w("bench", 105, 1, "2026-03-01T12:00:00Z"), w("bench", 200, 1, "2026-04-01T12:00:00Z", false)];
  let s = L.stats(d); assert.equal(s.bests.bench.e1rm, 110); assert.equal(s.prs.length, 1); assert.equal(s.prs[0].previous, 100);
  d.workouts.splice(1, 1); assert.equal(L.stats(d).bests.bench.e1rm, 105);
};
t.targets = () => { const b = D.lifts[0]; for (const x of L.TIERS.slice(1)) assert.equal(L.rank(L.score(b, L.measure(b, { weightKg: L.target(x, b, 5, 90, "male"), reps: 5 }, 90), 90, "male")).i, x.i); };
t.map = () => { const ids = new Set(D.lifts.map(x => x.id)); for (const m of Object.values(L.GROUPS).flat()) { assert(D.lifts.some(x => x.primary.includes(m)), m); assert([...D.front, ...D.back].some(x => x[0] === m), m); } for (const x of D.templates) for (const i of x.ids) assert(ids.has(i), i); };
t.streak = () => { const n = at(2026, 3, 10); assert.equal(L.streak(["2026-03-09", "2026-03-08"], n), 2); assert.equal(L.streak(["2026-03-10", "2026-03-09"], n), 2); assert.equal(L.streak(["2026-03-08"], n), 0); };
t.repeat = () => {
  const d = L.fresh(); d.recurring = [{ id: L.uid(), kind: "income", category: "Job", note: "", amount: 100, day: 31, lastMonth: "2026-01" }];
  L.repeat(d, at(2026, 4, 15)); assert.deepEqual(d.money.map(m => L.day(m.date)), ["2026-02-28", "2026-03-31"]); L.repeat(d, at(2026, 4, 15)); assert.equal(d.money.length, 2);
  L.repeat(d, at(2027, 1, 31)); assert.equal(d.recurring[0].lastMonth, "2027-01"); assert.equal(d.money.length, 12);
};
t.young = () => { const p = { ...L.fresh().profile, age: 16, bodyweightKg: 70, heightCm: 178, goal: "cut" }; assert.equal(L.suggest(p).calorieGoal, L.suggest({ ...p, goal: "maintain" }).calorieGoal); };
t.backup = () => { const d = L.fresh(); assert.deepEqual(L.open(JSON.stringify(d)), d); assert.throws(() => L.open("{}")); assert.throws(() => L.open("null")); assert.match(L.stamp(), /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$/); };
t.lb = () => { assert.equal(L.weight(L.toKg(315, "lb"), "lb"), "315 lb"); assert.equal(L.num("82,5"), 82.5); assert.equal(L.num("abc"), 0); };
const HEAD = '"title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_kg","reps","distance_km","duration_seconds","rpe"\n';
t.hevy = () => {
  const row = (title, at, ex, type, kg, reps) => `"${title}","${at}","28 Mar 2025, 18:29","","${ex}",,"said ""easy"", then\nhard",0,"${type}",${kg},${reps},,,\n`;
  const text = "\uFEFF" + HEAD + row("Push, day 1", "28 Mar 2025, 17:29", "Bench Press (Barbell)", "warmup", 40, 10) + row("Push, day 1", "28 Mar 2025, 17:29", "Bench Press (Barbell)", "normal", 100, 5) + row("Push, day 1", "28 Mar 2025, 17:29", "Pull Up", "normal", "", 8) + row("Push, day 1", "28 Mar 2025, 17:29", "Zottman <Curl>", "failure", 12.5, 9) + row("B", "1 Apr 2025, 7:05", "Plank", "normal", "", "") + row("B", "1 Apr 2025, 7:05", "Squat (Barbell)", "normal", 120, 3);
  const d = L.fresh(); d.profile.bodyweightKg = 80; const r = H.read(text, d);
  assert.equal(r.workouts.length, 2); assert.equal(r.skipped, 2); assert.equal(r.sets, 4); assert.equal(r.workouts[0].name, "Push, day 1"); assert.equal(r.custom[0].name, "Zottman <Curl>");
  assert.equal(d.workouts.length, 0); d.workouts.push(...r.workouts); d.customExercises.push(...r.custom);
  const s = L.stats(d); assert.equal(s.bests.bench.weightKg, 100); assert(s.bests["pull-up"].score > 0); assert.equal(new Date(d.workouts[0].start).getHours(), 17);
  const two = H.read(text, d); assert.equal(two.workouts.length, 0); assert.equal(two.again, 2); assert.equal(two.custom.length, 0);
  assert(Math.abs(H.read(text.replace("weight_kg", "weight_lbs"), L.fresh()).workouts[0].exercises[0].sets[0].weightKg - 45.36) < .01);
  assert.throws(() => H.read("a,b\n1,2", d)); assert.throws(() => H.read("", d));
};
t.dates = () => { const x = +new Date(2025, 2, 28, 17, 29); for (const s of ["28 Mar 2025, 17:29", "Mar 28, 2025, 5:29 PM", "March 28, 2025 at 5:29\u202fPM", "2025-03-28 17:29:00"]) assert.equal(+H.when(s), x, s); assert.equal(H.when("soon"), null); assert.equal(H.when("1 Jan 2025, 12:05 AM").getHours(), 0); };
t.plan = () => {
  const d = L.fresh(); d.workouts = [w("bench", 80, 6, "2026-01-01T12:00:00Z")];
  const p = L.planned(d); let e = p({ exerciseID: "bench", sets: 4, reps: 8, weightKg: 0 }); assert.equal(e.sets.length, 4); assert.deepEqual([e.sets[3].weightKg, e.sets[3].reps, e.sets[3].done], [80, 8, false]);
  assert.equal(p({ exerciseID: "bench", sets: 0, reps: 8, weightKg: 90 }).sets[0].weightKg, 90); assert.equal(p({ exerciseID: "squat", sets: 2, reps: 5, weightKg: 0 }).sets[1].weightKg, 0);
  assert.deepEqual(L.routineFrom(d.workouts[0]).exercises[0], { exerciseID: "bench", sets: 1, reps: 6, weightKg: 0 });
  const old = L.fresh(); delete old.routines; assert.deepEqual(L.open(JSON.stringify(old)).routines, []);
};
const F = JSON.parse(fs.readFileSync(new URL("foods.json", import.meta.url), "utf8"));
t.foods = () => {
  assert(F.length > 10000); for (const f of F) { assert(f[0] && f[0].length <= 110 && f[1] >= 0 && f[1] <= 905 && f[5].length % 2 === 0, f[0]); for (const [n, g] of L.portionsOf(f)) assert(n && g > 0, f[0]); }
  const top = q => L.findFoods(F, q).map(i => F[i][0]);
  for (const [q, want] of [["banana", /^Banana, raw/], ["bananas", /^Banana, raw/], ["big mac", /Big Mac/], ["chicken breast", /^Chicken breast/], ["breast chicken", /^Chicken breast/], ["mcdonalds fries", /McDonald.*fries/i], ["peanut but", /^Peanut butter/], ["greek yogurt", /yogurt.*greek/i], ["white rice", /^Rice, white/i]]) assert(top(q).slice(0, 3).some(n => want.test(n)), q + ": " + top(q).slice(0, 3).join(" / "));
  assert.equal(top("zzzz").length, 0); assert.equal(top("").length, 0); assert(top("chicken").length <= 40);
  assert.deepEqual(L.eaten(["x", 200, 10, 5, 2.5, []], 150), { kcal: 300, protein: 15, carbs: 7.5, fat: 3.8 });
};
t.gym = () => { const d = L.fresh(), x = (m, dd, h) => w("bench", 50, 5, L.stamp(new Date(2026, m - 1, dd, h))); d.workouts = [x(3, 1, 0), x(3, 31, 23), x(3, 9, 8), x(3, 9, 18), x(4, 1, 0)]; assert.deepEqual(Object.keys(L.gymDays(d, "2026-03")).sort(), ["2026-03-01", "2026-03-09", "2026-03-31"]); assert.equal(Object.keys(L.gymDays(d, "2026-02")).length, 0); };
t.paste = () => {
  const d = L.fresh(), r = H.routines("**Push day**\r\nBench Press (Barbell) | 4 sets | 8-10 | 60 kg\nPush Up | 3 | 12\nWeird Lift | 2 | 15 | 22,5\nbroken | x\n\nLegs:\nSquat (Barbell) | 3 | 5 | 225 lbs\nWeird lift | 1 | 5", d);
  assert.deepEqual(r.routines.map(x => [x.name, x.exercises.length]), [["Push day", 3], ["Legs", 2]]); assert.equal(r.bad, 1); assert.equal(r.custom.length, 1);
  const [a, b, c] = r.routines[0].exercises; assert.deepEqual(a, { exerciseID: "bench", sets: 4, reps: 8, weightKg: 60 }); assert.equal(b.exerciseID, "push-up"); assert.equal(b.weightKg, 0); assert.equal(c.weightKg, 22.5);
  assert(Math.abs(r.routines[1].exercises[0].weightKg - 102.06) < .01); assert.equal(r.routines[1].exercises[1].exerciseID, c.exerciseID); assert.equal(H.routines("hello", d).routines.length, 0);
};
let bad = 0;
for (const k in t) try { await t[k](); console.log("ok  ", k); } catch (e) { bad++; console.log("FAIL", k, e.message); }
process.exit(bad ? 1 : 0);
