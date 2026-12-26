import D from "./data.js";
import * as L from "./logic.js";
import * as Hevy from "./hevy.js";
const { fmt, num, day, month, stamp, uid, rank } = L;
const $ = s => document.querySelector(s), KEY = "ascend";
const esc = s => String(s ?? "").replace(/[&<>"']/g, c => `&#${c.charCodeAt(0)};`);

// ---- The log
let d, s, broken = false;
try { const t = localStorage.getItem(KEY); d = t ? L.open(t) : L.fresh(); }
catch (e) { broken = true; d = L.fresh(); }
let plan = null, tab = "today", foodDay = new Date(), cashMonth = new Date(), picked = null, view = null, restEnd = 0, editing = false;

function save() {
  const k = day(), hit = L.lockedIn(L.quests(d, k));
  d.lockedDays = d.lockedDays.filter(x => x !== k).concat(hit ? [k] : []);
  s = L.stats(d);
  if (broken) return;
  try { localStorage.setItem(KEY, JSON.stringify(d)); } catch (e) { toast("Saving failed. Check that your iPhone has free space."); }
}
let timer;
function toast(t) { const e = $("#toast"); e.textContent = t; e.classList.add("on"); clearTimeout(timer); timer = setTimeout(() => e.classList.remove("on"), 3200); }
const cash = v => { try { return new Intl.NumberFormat("en", { style: "currency", currency: d.profile.currency, minimumFractionDigits: v % 1 ? 2 : 0, maximumFractionDigits: v % 1 ? 2 : 0 }).format(v); } catch (e) { return fmt(v, 2); } };
const date = (x, o = { weekday: "short", day: "numeric", month: "short" }) => new Date(x).toLocaleDateString("en", o);

// ---- Small parts
const PATHS = { today: "M5 5h14v15H5zM5 10h14M9 3v4M15 3v4", train: "M3 9v6M6 6v12M18 6v12M21 9v6M6 12h12", ranks: "M12 3l8 4.5v9L12 21l-8-4.5v-9zM8.5 13.5L12 10l3.5 3.5", food: "M7 3v7a2 2 0 004 0V3M9 12v9M17 21v-7h-2V6c0-2 1-3 2-3z", money: "M12 3v18M16.5 7.5C16 6 14 5.5 12 5.5c-5 0-5.500 6 0 6.500 5.500.500 5.500 6.500 0 6.500-2 0-4-.500-4.500-2",
  gear: "M4 7h10M18 7h2M4 17h2M10 17h10M14 5v4M6 15v4M4 12h16", x: "M6 6l12 12M18 6L6 18", check: "M5 12.500l4.500 4.500L19 7.500", left: "M15 5l-7 7 7 7", right: "M9 5l7 7-7 7", trash: "M5 7h14M10 4h4M7 7l1 13h8l1-13" };
const icon = n => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${PATHS[n]}"/></svg>`;
const bar = (p, c) => `<div class="bar"${c ? ` style="--c:${c}"` : ""}><i style="width:${Math.max(0, Math.min(p || 0, 1)) * 100}%"></i></div>`;
const btn = (a, label, cls = "soft", v = "", more = "") => `<button class="${cls}" data-a="${a}" data-v="${esc(v)}" ${more}>${label}</button>`;
const card = (title, body) => `<section class="card">${title ? `<h2>${title}</h2>` : ""}${body}</section>`;
const field = (id, label, value = "", more = "") => `<label>${label}<input id="${id}" value="${esc(value)}" autocomplete="off" ${more}></label>`;
const DEC = 'inputmode="decimal"', INT = 'inputmode="numeric"';
const pick = (id, label, rows, value) => `<label>${label}<select id="${id}">${rows.map(([v, t]) => `<option value="${esc(v)}"${v === value ? " selected" : ""}>${esc(t)}</option>`).join("")}</select></label>`;
const MARKS = ["M50 34C64 42 64 60 50 68 36 60 36 42 50 34zM50 44v28", "M36 57L50 43 64 57", "M36 53L50 39 64 53M36 67L50 53 64 67", "M50 34L55 45.500 67 46.500 58 54.500 61 66.500 50 60 39 66.500 42 54.500 33 46.500 45 45.500z", "M37 38L50 34 63 38V51C63 60 57 65 50 68 43 65 37 60 37 51z", "M40 38H60L67 48 50 68 33 48zM33 48H67", "M35 63V42L43 50 50 37 57 50 65 42V63z", "M50 32C53 42 64 46 62 58 60 66 55 68 50 68 45 68 38 65 38 57 38 51 43 49 44 43 48 45 50 40 50 32z", "M54 31L36 53H48L45 70 64 46H52z"];
const LINE = new Set([1, 2]);
let gid = 0;
function emblem(t, size) {
  const id = "g" + gid++, hex = r => Array.from({ length: 6 }, (_, i) => { const a = i * Math.PI / 3 - Math.PI / 2; return `${(50 + r * Math.cos(a)).toFixed(1)} ${(50 + r * Math.sin(a)).toFixed(1)}`; }).join("L");
  const n = Math.trunc(Math.max(0, t.i - 1) / 2) + (t.i >= 2 ? 1 : 0); let f = "";
  for (let i = 0; i < n; i++) { const y = 50 + 17 - i * 11.5, l = 31 + i * 5; f += `M70 ${y}Q${60 + l} ${y + 2} ${64 + l} ${y - 13 - i * 3.5}Q${62 + l} ${y + 10} 70 ${y + 9.5}Z`; }
  return `<svg viewBox="-4 0 108 100" width="${size}" height="${size}" style="flex:none" role="img" aria-label="${t.name} rank"><defs><linearGradient id="${id}" x2="0" y2="1"><stop stop-color="${t.color}"/><stop offset="1" stop-color="${t.dark}"/></linearGradient><linearGradient id="${id}b" x2="0" y2="1"><stop stop-color="${t.dark}"/><stop offset="1" stop-color="${t.color}" stop-opacity=".8"/></linearGradient></defs>
  <g fill="${t.color}"><path d="${f}"/><path d="${f}" transform="matrix(-1 0 0 1 100 0)"/></g><path d="M${hex(35)}Z" fill="url(#${id})"/><path d="M${hex(28)}Z" fill="${t.dark}"/><path d="M${hex(28)}Z" fill="url(#${id}b)"/><path d="${MARKS[t.i]}" ${LINE.has(t.i) ? 'fill="none" stroke="#fff" stroke-width="6"' : `fill="#fff" stroke="${t.i === 0 || t.i === 5 ? t.dark : "none"}" stroke-width="2"`} stroke-linejoin="round"/></svg>`;
}
const head = (title, right = "") => `<div class="row"><h1 class="grow">${esc(title)}</h1>${right}</div>`;
const sheetHead = (title, close = "close") => `<div class="row"><h1 class="grow">${esc(title)}</h1><button class="icon" data-a="${close}" aria-label="Close">${icon("x")}</button></div>`;
const mover = (a, label, atEnd) => `<div class="row"><button class="icon" data-a="${a}" data-v="-1" aria-label="Back">${icon("left")}</button><b class="grow" style="text-align:center">${label}</b><button class="icon" data-a="${a}" data-v="1" aria-label="Forward" ${atEnd ? "disabled" : ""}>${icon("right")}</button></div>`;

// ---- Screens
const pages = {
  today() {
    const k = day(), q = L.quests(d, k), r = s.overall, n = L.streak(d.lockedDays), st = d.steps[k] ?? 0, goal = d.profile.stepGoal;
    const days = Array.from({ length: 7 }, (_, i) => L.addDays(new Date(), i - 6)), top = Math.max(goal, ...days.map(x => d.steps[day(x)] ?? 0), 1), a = L.weekStart();
    const log = [...d.weighIns].sort((x, y) => Date.parse(x.date) - Date.parse(y.date)), diff = log.length > 1 ? log.at(-1).kg - log[0].kg : null, u = d.profile.unit;
    return head(d.profile.name ? `Hey, ${d.profile.name}` : "Today", `<button class="icon" data-a="settings" aria-label="Settings">${icon("gear")}</button>`) +
    `<button class="hero" data-a="tab" data-v="ranks"><div class="row">${emblem(r, 104)}<div class="grow"><div class="big" style="font-size:28px">${r.name}</div><p>${r.next ? `${r.lp} LP, ${100 - r.lp} to ${r.next.name}` : `${r.lp} LP, top rank`}</p></div></div>${bar(r.lp / 100)}<b>${n ? `${n} day${n > 1 ? "s" : ""} locked in` : "Finish 60% of today's goals to start a streak"}</b></button>` +
    card(`Today's goals: ${q.filter(x => x.done).length} of ${q.length}`, q.map(x => `<button class="item ${x.done ? "done" : ""}" data-a="${x.habit ? "habit" : x.id === "steps" ? "steps" : "tab"}" data-v="${x.habit ? esc(x.id) : "food"}" ${x.habit ? `aria-pressed="${x.done}"` : ""}><span class="grow"><span class="name">${esc(x.name)}</span>${x.habit ? "" : `${bar(x.progress)}<span class="dim small">${x.detail}</span>`}</span><span class="tick">${icon("check")}</span></button>${editing && x.habit ? btn("delhabit", `Delete "${esc(x.name)}"`, "danger", x.id) : ""}`).join("") +
      (editing ? `<div class="row"><input id="habit" class="grow" placeholder="New habit, such as Read 10 pages" aria-label="New habit" maxlength="60">${btn("addhabit", "Add", "link")}</div>` : "") + btn("edithabits", editing ? "Done editing" : "Edit habits", "link")) +
    card("Steps", `<div class="row"><p class="grow"><span class="big">${fmt(st)}</span> <span class="dim">of ${fmt(goal)}</span></p>${btn("steps", "Enter", "link")}</div><div class="week">${days.map(x => { const v = d.steps[day(x)] ?? 0; return `<div class="${v >= goal ? "hit" : ""}"><i style="height:${Math.max(4, 66 * v / top)}px"></i>${date(x, { weekday: "narrow" })}</div>`; }).join("")}</div>`) +
    card("Bodyweight", `<div class="row"><div class="unit grow"><input id="kg" ${DEC} placeholder="${fmt(L.fromKg(d.profile.bodyweightKg, u), 1)}" aria-label="Bodyweight"><span>${u}</span></div>${btn("weigh", "Log", "link")}</div>${diff === null ? "" : `<p class="dim small">${diff < 0 ? "Down" : "Up"} ${L.weight(Math.abs(diff), u)} since ${date(log[0].date)}</p>`}`) +
    card("Last 12 weeks", `<div class="heat" role="img" aria-label="${d.lockedDays.length} days locked in, all time">${Array.from({ length: 84 }, (_, i) => { const x = L.addDays(a, i - 77), on = d.lockedDays.includes(day(x)); return `<i class="${on ? "on" : ""} ${x > new Date() ? "later" : ""}"></i>`; }).join("")}</div>`);
  },
  train() {
    const n = L.thisWeek(d), goal = d.profile.weeklyWorkouts, h = [...d.workouts].sort((a, b) => Date.parse(b.start) - Date.parse(a.start));
    const mine = d.routines.map(r => `<div class="row"><button class="item grow" data-a="startmine" data-v="${esc(r.id)}" ${d.active ? "disabled" : ""}><span class="grow"><b>${esc(r.name || "My workout")}</b><br><span class="dim small">${r.exercises.length} exercises</span></span><span style="color:var(--tier);font-weight:600">Start</span></button>${btn("editplan", "Edit", "link", r.id)}</div>`).join("");
    return head("Train") + card(`${n} of ${goal} workouts this week`, bar(n / Math.max(goal, 1)) + (d.active ? btn("workout", `Continue ${esc(d.active.name)}`, "main") : btn("start", "Start an empty workout", "main"))) +
      card("My workouts", (mine || `<p class="dim">Put in your own plan: the exercises, sets, reps and weight for each workout.</p>`) + btn("newplan", "Make a workout")) +
      (d.active ? "" : `<div class="two">${D.templates.map(t => `<button class="tile" data-a="start" data-v="${t.name}"><b>${t.name}</b><span class="dim small">${t.ids.length} exercises</span></button>`).join("")}</div>`) +
      card("New PRs", (s.prs.slice(0, 5).map(pr).join("") || `<p class="dim">Beat a lift you've logged before and it shows up here.</p>`) + (Object.keys(s.bests).length ? btn("records", "All personal records", "link") : "")) +
      card("History", h.slice(0, 40).map(w => `<button class="item" data-a="past" data-v="${esc(w.id)}"><span class="grow"><b>${esc(w.name)}</b><br><span class="dim small">${date(w.start)}, ${mins(w)} min</span></span><span class="end">${sets(w)} sets<br><span class="dim small">${L.weight(volume(w), d.profile.unit)}</span></span></button>`).join("") || `<p class="dim">Your finished workouts go here.</p>`) + btn("hevy", "Import from Hevy");
  },
  ranks() {
    const r = s.overall, top = Object.values(s.bests).filter(b => b.score > 0).sort((a, b) => b.score - a.score), mr = picked && s.muscles[picked] !== undefined ? rank(s.muscles[picked]) : null;
    return head("Ranks") + `<section class="hero"><div class="row">${emblem(r, 96)}<div><p>Overall rank</p><div class="big">${r.name}</div><b style="color:${r.color}">${r.lp} LP</b></div></div>${bar(r.lp / 100)}<div class="body">${body(D.front, "Front")}${body(D.back, "Back")}</div><b style="text-align:center;color:${mr?.color ?? "#fff"}">${picked ? `${L.muscleName(picked)}: ${mr ? `${mr.name}, ${mr.lp} LP` : "not trained yet"}` : "Tap a muscle to see its rank"}</b></section>` +
      card("Muscle groups", Object.entries(s.groups).map(([g, v]) => { const k = rank(v); return `<div class="row"><span style="opacity:${v ? 1 : .35}">${emblem(k, 46)}</span><div class="grow"><div class="row"><span class="grow">${g}</span><span class="small" style="color:${v ? k.color : "var(--dim)"}">${v ? `${k.name}, ${k.lp} LP` : "No lift yet"}</span></div>${bar(v ? k.lp / 100 : 0, k.color)}</div></div>`; }).join("")) +
      card("Best lifts", top.slice(0, 5).map(lift).join("") || `<p class="dim">Log a workout to get your first rank.</p>`) +
      card("The ladder", `<div class="three">${L.TIERS.map(t => `<div style="opacity:${t.i <= r.i ? 1 : .55}">${emblem(t, 76)}<div class="small" style="color:${t.color};font-weight:700">${t.name}</div></div>`).join("")}</div>`) +
      card("How ranks work", `<p class="dim">Each lift is compared with your bodyweight and sex. Your best lift for a muscle sets its rank. Your overall rank is the average of the 6 muscle groups, so a group you skip pulls it down. The scale is this app's own, not an official standard.</p>`);
  },
  food() {
    const k = day(foodDay), f = L.foodOn(d, k), p = d.profile, left = p.calorieGoal - f.kcal, rows = d.foods.filter(x => day(x.date) === k);
    const m = (n, v, of, c, g) => `<div><b class="small" style="color:${c}">${n}</b><br><b>${fmt(v)}</b> <span class="dim small">${of}</span>${g ? bar(v / g, c) : ""}</div>`;
    return head("Food") + mover("foodday", k === day() ? "Today" : date(foodDay, { weekday: "long", day: "numeric", month: "short" }), k === day()) +
      card("", `<div class="row" style="gap:20px"><div class="ring"><svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="44" fill="none" stroke="#FF8A4C30" stroke-width="10"/><circle cx="50" cy="50" r="44" fill="none" stroke="#FF8A4C" stroke-width="10" stroke-linecap="round" pathLength="100" stroke-dasharray="${Math.min(f.kcal / Math.max(p.calorieGoal, 1), 1) * 100} 200" ${f.kcal ? "" : 'visibility="hidden"'}/></svg><div><span class="big" style="font-size:26px">${fmt(Math.abs(left))}</span><span class="dim small">kcal ${left >= 0 ? "left" : "over"}</span></div></div><div class="grow" style="display:grid;gap:10px">${m("Protein", f.protein, `of ${p.proteinGoal} g`, "var(--protein)", p.proteinGoal)}${m("Carbs", f.carbs, "g", "var(--money)")}${m("Fat", f.fat, "g", "var(--bad)")}</div></div>`) +
      btn("scan", "Scan a food photo", "main", "", 'style="--c:var(--kcal)"') + btn("addfood", "Add food by hand") + (rows.length ? "" : `<p class="dim" style="text-align:center">Nothing logged on this day.</p>`) +
      MEALS.map(meal => { const l = rows.filter(x => x.meal === meal); return l.length ? card(`${cap(meal)}, ${fmt(l.reduce((t, x) => t + x.kcal, 0))} kcal`, l.map(x => `<button class="item" data-a="editfood" data-v="${esc(x.id)}">${foodLine(x)}<b>${fmt(x.kcal)}</b></button>`).join("")) : ""; }).join("");
  },
  money() {
    const k = month(cashMonth), inc = L.total(d, "income", k), out = L.total(d, "expense", k), goal = d.profile.incomeGoal, now = k === month(new Date());
    const rows = d.money.filter(m => month(m.date) === k).sort((a, b) => Date.parse(b.date) - Date.parse(a.date)), src = {};
    rows.filter(m => m.kind === "income").forEach(m => src[m.category] = (src[m.category] ?? 0) + m.amount);
    const ms = Array.from({ length: 6 }, (_, i) => { const x = new Date(); x.setDate(1); x.setMonth(x.getMonth() + i - 5); return [x, L.total(d, "income", month(x)), L.total(d, "expense", month(x))]; }), top = Math.max(1, ...ms.flatMap(x => [x[1], x[2]]));
    return head("Money") + mover("cashmonth", date(cashMonth, { month: "long", year: "numeric" }), now) +
      `<section class="hero" style="--dark:#4A380C"><b style="color:var(--money)">Income</b><div class="big" style="font-size:42px">${cash(inc)}</div>${goal ? bar(inc / goal, "var(--money)") + `<p>${inc >= goal ? "Monthly goal reached" : `${cash(goal - inc)} to your ${cash(goal)} goal`}</p>` : ""}<div class="two"><div><span class="small">Spent</span><br><b>${cash(out)}</b></div><div><span class="small">Kept</span><br><b style="color:${inc >= out ? "var(--steps)" : "var(--bad)"}">${cash(inc - out)}</b></div></div></section>` +
      `<div class="two">${btn("addcash", "Add income", "main", "income", 'style="--c:var(--money)"')}${btn("addcash", "Add spending", "soft", "expense")}</div>` +
      card("Last 6 months", `<div class="months">${ms.map(([x, a, b]) => `<div title="${cash(a)} in, ${cash(b)} out"><span><i style="height:${a / top * 100}%"></i><i style="height:${b / top * 100}%"></i></span>${date(x, { month: "short" })}</div>`).join("")}</div><p class="dim small">Yellow is income, grey is spending.</p>`) +
      (inc ? card("Where it came from", Object.entries(src).sort((a, b) => b[1] - a[1]).map(([c, v]) => `<div><div class="row"><span class="grow">${esc(c)}</span><span class="dim">${cash(v)}</span></div>${bar(v / inc, "var(--money)")}</div>`).join("")) : "") +
      card("Entries", (rows.map(m => `<button class="item" data-a="editcash" data-v="${esc(m.id)}"><span class="grow">${esc(m.note || m.category)}<br><span class="dim small">${esc(m.category)}, ${date(m.date)}${m.recurringID ? ", monthly" : ""}</span></span><b style="color:${m.kind === "income" ? "var(--steps)" : "#fff"}">${m.kind === "income" ? "+" : "-"}${cash(m.amount)}</b></button>`).join("") || `<p class="dim">Nothing logged this month.</p>`) + (d.recurring.length ? btn("repeats", "Monthly items", "link") : ""));
  },
};
const MEALS = ["breakfast", "lunch", "dinner", "snack"], cap = x => x[0].toUpperCase() + x.slice(1);
const mealNow = () => { const h = new Date().getHours(); return h >= 4 && h < 11 ? "breakfast" : h >= 11 && h < 16 ? "lunch" : h >= 16 && h < 22 ? "dinner" : "snack"; };
const CATS = { income: ["Job", "Side hustle", "Business", "Sales", "Content", "Gift", "Other"], expense: ["Food", "Gym", "Rent", "Transport", "Subscriptions", "Fun", "Other"] };
const foodLine = f => `<span class="grow">${esc(f.name)}<br><span class="dim small">${f.portion ? esc(f.portion) + ", " : ""}${fmt(f.protein)} g protein</span></span>`;
const doneSets = w => w.exercises.flatMap(e => e.sets).filter(x => x.done), sets = w => doneSets(w).length, volume = w => Math.round(doneSets(w).reduce((t, x) => t + x.weightKg * x.reps, 0)), mins = w => Math.max(1, Math.trunc((Date.parse(w.end ?? w.start) - Date.parse(w.start)) / 6e4));
const lift = b => { const ex = L.book(d)[b.id], r = rank(b.score); return `<button class="item" data-a="lift" data-v="${esc(b.id)}">${ex.male > 0 ? emblem(r, 46) : ""}<span class="grow">${esc(ex.name)}${ex.male > 0 ? `<br><span class="small" style="color:${r.color}">${r.name}, ${r.lp} LP</span>` : ""}</span><b>${L.bestText(b, ex, d.profile.unit)}</b></button>`; };
const pr = p => { const ex = L.book(d)[p.id], up = p.e1rm - p.previous, u = d.profile.unit; return `<div class="item"><span class="grow">${esc(ex.name)}<br><span class="dim small">${date(p.date)}</span></span><span class="end"><b>${L.bestText(p, ex, u)}</b><br><span class="small" style="color:var(--steps)">+${ex.load === "reps" ? `${up} reps` : `${L.weight(up, u)} est. 1-rep max`}</span></span></div>`; };
const body = (shapes, label) => `<svg viewBox="0 0 200 424" role="group" aria-label="${label}"><g fill="#262C38" style="cursor:default"><path d="${D.silhouette}"/><path d="${D.silhouette}" transform="matrix(-1 0 0 1 200 0)"/></g>${shapes.map(([m, p]) => `<g data-a="muscle" data-v="${m}" class="${picked && picked !== m ? "fade" : ""}" fill="${s.muscles[m] === undefined ? "#3A4252" : rank(s.muscles[m]).color}"><path d="${p}"/><path d="${p}" transform="matrix(-1 0 0 1 200 0)"/></g>`).join("")}</svg>`;

// ---- Sheets
const sheets = {
  welcome: () => `<div class="center" style="display:grid;gap:8px;padding-top:12px"><div class="row" style="gap:0">${emblem(L.TIERS[3], 76)}${emblem(L.TIERS[8], 128)}${emblem(L.TIERS[7], 76)}</div><h1 style="font-size:38px">Ascend</h1><p class="dim">Rank up your lifts, food, steps and money.</p></div>` +
    (matchMedia("(display-mode: standalone)").matches || navigator.standalone ? "" : card("Add it to your Home Screen first", `<ol><li>Tap Safari's <b>Share</b> button.</li><li>Choose <b>Add to Home Screen</b>, then <b>Add</b>.</li><li>Open Ascend from its new icon and set it up there.</li></ol><p class="dim small">The Home Screen app keeps its own log, so anything you enter here in Safari does not move over.</p>`)) +
    card("About you", profileFields(d.profile)) + btn("begin", "Start", "main", "", 'style="--c:#7CE3F5"') + `<p class="dim small">Everything you enter stays on this device.</p>`,
  settings: () => { const p = d.profile; return sheetHead("Settings", "savesettings") + card("You", profileFields(p)) +
    card("Goals", `<div class="two">${field("g-kcal", "Calories a day", p.calorieGoal, INT)}${field("g-protein", "Protein a day, g", p.proteinGoal, INT)}${field("g-steps", "Steps a day", p.stepGoal, INT)}${field("g-week", "Workouts a week", p.weeklyWorkouts, INT)}${field("g-income", "Income a month", p.incomeGoal || "", DEC)}${pick("g-cur", "Currency", ["USD", "EUR", "GBP", "CAD", "AUD", "NZD", "INR", "ZAR", "BRL", "MXN", "PLN", "SEK", "NOK", "DKK", "CHF", "JPY"].map(x => [x, x]), p.currency)}</div>${btn("suggest", "Use suggested food goals", "link")}<p class="dim small">Suggestions come from your body details. Under 18, they never go below what your body needs. They are a starting point, not medical advice.</p>`) + btn("savesettings", "Save", "main") +
    card("Backup", `<p class="dim">Your log is only on this device. Save a backup now and then. The iPhone app can open the same file.</p>${btn("backup", "Save a backup")}<label class="soft" style="color:#fff;font-size:16px;cursor:pointer">Restore a backup<input id="restore" type="file" accept=".json,application/json" hidden></label>`); },
  workout: () => { const w = d.active, bk = L.book(d), u = d.profile.unit; return sheetHead(w.name) + `<p class="dim">Started ${new Date(w.start).toLocaleTimeString("en", { hour: "numeric", minute: "2-digit" })}. Closing this keeps your workout open.</p>` +
    w.exercises.map((e, i) => { const ex = bk[e.exerciseID], b = s.bests[ex.id]; return card("", `<div class="row"><div class="grow"><h2>${esc(ex.name)}</h2><p class="dim small">${b ? `Best: ${L.bestText(b, ex, u)}` : { weight: "Total weight", perHand: "Weight of one dumbbell", bodyweight: "Added weight, 0 for none", reps: "Reps only" }[ex.load]}</p></div><button class="icon" data-a="delex" data-v="${i}" aria-label="Remove ${esc(ex.name)}">${icon("trash")}</button></div>` +
      e.sets.map((x, j) => `<div class="set ${x.done ? "ok" : ""} ${ex.load === "reps" ? "reps" : ""}"><b class="dim">${j + 1}</b>${ex.load === "reps" ? "" : `<div class="unit"><input data-set="${i},${j},w" ${DEC} value="${x.weightKg ? fmt(L.fromKg(x.weightKg, u), 1).replace(/,/g, "") : ""}" placeholder="0" aria-label="Weight, set ${j + 1}"><span>${ex.load === "bodyweight" ? "+" : ""}${u}</span></div>`}<div class="unit"><input data-set="${i},${j},r" ${INT} value="${x.reps || ""}" placeholder="0" aria-label="Reps, set ${j + 1}"><span>reps</span></div><button data-a="tick" data-v="${i},${j}" aria-pressed="${x.done}" aria-label="Set ${j + 1} done">${icon("check")}</button></div>`).join("") +
      `<div class="row">${btn("addset", "Add set", "link", i)}<span class="grow"></span>${e.sets.length > 1 ? btn("delset", "Remove last", "link", i) : ""}</div>`); }).join("") +
    btn("pickex", "Add exercise") + btn("finish", "Finish workout", "main") + btn("discard", "Discard workout", "danger"); },
  plan: () => { const r = d.routines.find(x => x.id === plan), bk = L.book(d), u = d.profile.unit, box = (i, k, v, label, unit, mode) => `<label>${label}<div class="unit"><input data-plan="${i},${k}" ${mode} value="${v || ""}" placeholder="0"><span>${unit}</span></div></label>`;
    return sheetHead("My workout", "planback") + field("planname", "Name, such as Push day", r.name, 'maxlength="40"') + r.exercises.map((e, i) => { const ex = bk[e.exerciseID]; return card("", `<div class="row"><h2 class="grow">${esc(ex?.name ?? "Exercise")}</h2>${i ? `<button class="icon" data-a="planup" data-v="${i}" aria-label="Move ${esc(ex?.name)} up"><svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 19V5M6 11l6-6 6 6"/></svg></button>` : ""}<button class="icon" data-a="plandel" data-v="${i}" aria-label="Remove ${esc(ex?.name)}">${icon("trash")}</button></div><div class="${ex?.load === "reps" ? "two" : "three"}" style="text-align:left">${box(i, "sets", e.sets, "Sets", "", INT)}${box(i, "reps", e.reps, "Reps", "", INT)}${ex?.load === "reps" ? "" : box(i, "weightKg", e.weightKg ? fmt(L.fromKg(e.weightKg, u), 1).replace(/,/g, "") : "", ex?.load === "bodyweight" ? "Added weight" : "Weight", u, DEC)}</div>`); }).join("") +
    btn("pickex", "Add exercise") + btn("planback", "Save", "main") + btn("delplan", "Delete this workout", "danger") + `<p class="dim small">Leave the weight empty to use what you lifted last time.</p>`; },
  picker: () => sheetHead("Add exercise", plan ? "planopen" : "workout") + `<input id="q" type="search" placeholder="Search exercises" aria-label="Search exercises"><div id="list" style="display:grid;gap:14px"></div>`,
  foods: () => sheetHead("Add food") + pick("meal", "Meal", MEALS.map(m => [m, cap(m)]), mealNow()) + `<input id="q" type="search" placeholder="Search food" aria-label="Search food">` + btn("newfood", "Type in a new food") + `<div id="list" style="display:grid;gap:14px"></div>`,
  scan: () => sheetHead("Scan a food photo") + card("Snap it", `<p class="dim">Take a photo, let ChatGPT read it, then come back here and paste.</p>${btn("snap", "Take a photo", "main", "", 'style="--c:var(--kcal)"')}${btn("pasteask", "Paste the answer")}${btn("snaphelp", "Set this up once", "link")}`) +
    card("Or use the ChatGPT app", `<p class="dim">Paste the question into ChatGPT with your food photo, then copy its answer and paste it above.</p><div class="two">${btn("copyask", "Copy the question")}<a class="soft" href="https://chatgpt.com/" target="_blank" rel="noopener noreferrer" style="color:#fff;text-decoration:none">Open ChatGPT</a></div>`) +
    card("Paste not working?", `<textarea id="answer" rows="4" placeholder="Hold here and tap Paste" aria-label="ChatGPT's answer"></textarea>${btn("readask", "Read the answer")}`) + `<p class="dim small">Keep faces and private things out of the photo.</p>`,
  snaphelp: () => sheetHead("Set up Take a photo", "scan") + `<p class="dim">You make a small shortcut one time. It needs an iPhone with Apple Intelligence: iPhone 15 Pro or any iPhone 16 or newer.</p>` +
    card("1. Turn on ChatGPT", `<p>In iPhone <b>Settings</b>, open <b>Apple Intelligence &amp; Siri</b> (or <b>Siri</b>), tap <b>ChatGPT</b> and set it up.</p>`) +
    card("2. Make the shortcut", `<ol><li>Open Apple's <b>Shortcuts</b> app and tap <b>+</b>.</li><li>Tap the name at the top and rename it to exactly <b>Scan Food</b>.</li><li>Search for <b>Take Photo</b> and add it.</li><li>Search for <b>Use Model</b> and add it. Change the model to <b>ChatGPT</b> (it may say <b>Extension Model</b>).</li><li>Tap the button below, then paste the question into the model's request box.</li><li>At the end of that text, tap <b>Photo</b> above the keyboard to add your photo.</li><li>Search for <b>Copy to Clipboard</b> and add it last.</li><li>Tap the tick or <b>Done</b>.</li></ol>${btn("copyask", "Copy the question")}`) + card("3. Try it", `<p class="dim">Your iPhone asks for permission the first time. Tap Allow.</p>${btn("scan", "Back to scanning", "main", "", 'style="--c:var(--kcal)"')}`),
  guess: g => sheetHead("Check your food", "scan") + card(`About <span id="sum">${fmt(g.reduce((t, x) => t + x.kcal, 0))}</span> kcal`, `<p class="dim small">This is an estimate. Fix any calories that look wrong.</p>` + g.map((x, i) => `<div class="row">${foodLine(x)}<div class="unit" style="width:112px"><input data-guess="${i}" ${DEC} value="${Math.round(x.kcal)}" aria-label="Calories in ${esc(x.name)}"><span>kcal</span></div><button class="icon" data-a="delguess" data-v="${i}" aria-label="Remove ${esc(x.name)}">${icon("x")}</button></div>`).join("") + pick("meal", "Meal", MEALS.map(m => [m, cap(m)]), mealNow())) + btn("addguess", "Add to my log", "main", "", 'style="--c:var(--kcal)"'),
  food: f => sheetHead(f.isNew ? "New food" : "Edit food", f.isNew ? "addfood" : "close") + card("", field("f-name", "Name", f.name, 'maxlength="80"') + field("f-portion", "Portion, such as 200 g", f.portion, 'maxlength="40"') + pick("f-meal", "Meal", MEALS.map(m => [m, cap(m)]), f.meal) + `<div class="two">${field("f-kcal", "Calories", f.kcal || "", DEC)}${field("f-protein", "Protein, g", f.protein || "", DEC)}${field("f-carbs", "Carbs, g", f.carbs || "", DEC)}${field("f-fat", "Fat, g", f.fat || "", DEC)}</div>`) + btn("savefood", "Save", "main", "", 'style="--c:var(--kcal)"') + (f.isNew ? "" : btn("delfood", "Delete", "danger")),
  cash: m => sheetHead(`${m.isNew ? "Add" : "Edit"} ${m.kind === "income" ? "income" : "spending"}`) + card("", field("m-amount", `Amount, ${d.profile.currency}`, m.amount || "", DEC) + pick("m-cat", "Category", CATS[m.kind].map(x => [x, x]), m.category) + field("m-note", "Note", m.note, 'maxlength="80"') + field("m-date", "Date", day(m.date), `type="date" max="${day()}"`) + (m.isNew ? pick("m-repeat", "Repeat", [["no", "Just once"], ["yes", "Every month"]], "no") : "")) + btn("savecash", "Save", "main", "", 'style="--c:var(--money)"') + (m.isNew ? "" : btn("delcash", "Delete", "danger")),
  repeats: () => sheetHead("Monthly items") + d.recurring.map(r => card("", `<div class="row"><div class="grow"><b>${esc(r.note || r.category)}, ${cash(r.amount)}</b><p class="dim small">${r.kind === "income" ? "Income" : "Spending"} on day ${r.day} of each month</p></div>${btn("delrepeat", "Stop", "link", r.id)}</div>`)).join("") + `<p class="dim">Entries that were already added stay.</p>`,
  steps: () => sheetHead("Steps today") + card("", field("n-steps", "Steps", d.steps[day()] || "", INT) + `<p class="dim small">Find the number in the Health app, under Steps.</p>`) + btn("savesteps", "Save", "main", "", 'style="--c:var(--steps)"'),
  hevy: () => sheetHead("Import from Hevy") + card("In Hevy", `<ol><li>Open <b>Profile</b>, then <b>Settings</b>.</li><li>Tap <b>Export &amp; Import Data</b>, then <b>Export Data</b>.</li><li>Choose <b>Export Workouts</b> and save the file to <b>Files</b>.</li></ol>`) + `<label class="main" style="color:#0C0E13;font-size:16px;cursor:pointer">Choose the Hevy file<input id="hevyfile" type="file" accept=".csv,text/csv,text/comma-separated-values,text/plain" hidden></label><p class="dim small">You see what was found before anything is added. Importing the same file twice doesn't add workouts twice.</p>`,
  hevycheck: r => sheetHead(r.workouts.length ? "Ready to import" : "Nothing new to import") + (r.workouts.length ? card("", `<div class="three"><div><b class="big">${r.workouts.length}</b><br><span class="dim small">workouts</span></div><div><b class="big">${fmt(r.sets)}</b><br><span class="dim small">sets</span></div><div><b class="big">${new Set(r.workouts.flatMap(w => w.exercises.map(e => e.exerciseID))).size}</b><br><span class="dim small">exercises</span></div></div><p>From ${date(r.workouts[0].start, { day: "numeric", month: "short", year: "numeric" })} to ${date(r.workouts.at(-1).start, { day: "numeric", month: "short", year: "numeric" })}</p>`) : "") +
    card("", `${r.again ? `<p>${r.again} workouts are already in Ascend, so they are left out.</p>` : ""}${r.skipped ? `<p>${r.skipped} warm-up, timed or empty sets are left out.</p>` : ""}${r.badDates ? `<p style="color:var(--bad)">${r.badDates} rows have a date that could not be read.</p>` : ""}<p class="dim small">Ranks for old workouts use the bodyweight you have now, ${L.weight(d.profile.bodyweightKg, d.profile.unit)}. Dumbbell weights count as one dumbbell.</p>`) +
    (r.custom.length ? card("Tracked without a rank", `<p class="dim">These still count for history and PRs: ${r.custom.map(e => esc(e.name)).join(", ")}.</p>`) : "") + (r.workouts.length ? btn("importhevy", `Add ${r.workouts.length} workouts`, "main") : btn("close", "Done", "main")),
  records: () => sheetHead("Personal records") + card("", Object.values(s.bests).sort((a, b) => b.score - a.score).map(lift).join("")),
  past: w => { const bk = L.book(d), u = d.profile.unit; return sheetHead(w.name) + `<p class="dim">${date(w.start)}, ${mins(w)} min, ${sets(w)} sets, ${L.weight(volume(w), u)} lifted</p>` + w.exercises.map(e => card(esc(bk[e.exerciseID]?.name ?? "Exercise"), e.sets.map((x, i) => `<div class="row"><span class="grow dim">Set ${i + 1}</span>${bk[e.exerciseID]?.load === "reps" ? `${x.reps} reps` : `${L.weight(x.weightKg, u)} x ${x.reps}`}</div>`).join(""))).join("") + (d.active ? "" : btn("again", "Do this workout again", "main", w.id)) + btn("keepplan", "Save to My workouts", "soft", w.id) + btn("delpast", "Delete workout", "danger", w.id); },
  lift: ex => {
    const b = s.bests[ex.id], r = rank(b.score), u = d.profile.unit, p = d.profile;
    const pts = [...d.workouts].sort((a, c) => Date.parse(a.start) - Date.parse(c.start)).map(w => [w.start, Math.max(0, ...w.exercises.filter(e => e.exerciseID === ex.id).flatMap(e => e.sets).filter(x => x.done).map(x => L.measure(ex, x, w.bodyweightKg)))]).filter(x => x[1] > 0);
    const lo = Math.min(...pts.map(x => x[1])), hi = Math.max(...pts.map(x => x[1])), t0 = Date.parse(pts[0][0]), t1 = Date.parse(pts.at(-1)[0]), xy = pts.map(([t, v]) => [10 + 300 * (Date.parse(t) - t0) / (t1 - t0 || 1), 120 - 100 * (v - lo) / (hi - lo || 1)]), show = v => ex.load === "reps" ? `${v} reps` : L.weight(v, u);
    return sheetHead(ex.name) + (ex.male > 0 ? `<section class="hero center" style="--dark:${r.dark}">${emblem(r, 130)}<div class="big" style="color:${r.color}">${r.name}, ${r.lp} LP</div><p>Best set: ${L.bestText(b, ex, u)}</p>${r.next ? `<b>${ex.load === "reps" ? `${Math.ceil(r.next.floor * ex[p.sex])} reps` : `${ex.load === "bodyweight" ? "+" : ""}${L.weight(L.target(r.next, ex, 5, p.bodyweightKg, p.sex), u)} x 5`} for ${r.next.name}</b>` : ""}</section>` : card("Best set", L.bestText(b, ex, u))) +
      card(ex.load === "reps" ? "Best reps" : "Estimated 1-rep max", pts.length < 2 ? `<p class="dim">Log this lift twice to see your progress.</p>` : `<svg viewBox="0 0 320 135" role="img" aria-label="From ${show(pts[0][1])} to ${show(pts.at(-1)[1])}"><polyline points="${xy.join(" ")}" fill="none" stroke="${r.color}" stroke-width="3" stroke-linejoin="round"/>${xy.map(([x, y]) => `<circle cx="${x}" cy="${y}" r="4" fill="${r.color}"/>`).join("")}</svg><div class="row small dim"><span class="grow">${date(pts[0][0], { day: "numeric", month: "short" })}: ${show(pts[0][1])}</span><span>${date(pts.at(-1)[0], { day: "numeric", month: "short" })}: ${show(pts.at(-1)[1])}</span></div>`);
  },
  result: r => `<div class="center" style="display:grid;gap:8px;padding-top:30px">${emblem(r.after, 190)}<h1>${r.after.i > r.before.i ? `Ranked up to ${r.after.name}` : `${r.after.name}, ${r.after.lp} LP`}</h1><p class="dim">${r.after.score > r.before.score + .0005 ? "This workout raised your rank." : "Workout saved. Beat a best lift to raise your rank."}</p></div>` + card("", `<div class="three"><div><b>${mins(r.w)}</b><br><span class="dim small">minutes</span></div><div><b>${sets(r.w)}</b><br><span class="dim small">sets</span></div><div><b>${L.weight(volume(r.w), d.profile.unit)}</b><br><span class="dim small">lifted</span></div></div>`) + (r.prs.length ? card("New PRs", r.prs.map(pr).join("")) : "") + btn("close", "Done", "main", "", `style="--c:${r.after.color}"`),
  ask: a => `<div style="height:20vh"></div><h1 class="center">${a.text}</h1>${btn("yes", a.yes, "main", "", 'style="--c:var(--bad)"')}${btn("no", "Cancel")}`,
};
function profileFields(p) {
  const u = p.unit;
  return field("p-name", "First name", p.name, 'maxlength="30"') + `<div class="two">${pick("p-unit", "Units", [["kg", "kg"], ["lb", "lb"]], u)}${pick("p-sex", "Sex, for strength ranks", [["male", "Male"], ["female", "Female"]], p.sex)}${field("p-age", "Age", p.age || "", INT)}${field("p-height", "Height, cm", p.heightCm ? fmt(p.heightCm, 1) : "", DEC)}${field("p-weight", `Bodyweight, <span id="p-u">${u}</span>`, p.bodyweightKg ? fmt(L.fromKg(p.bodyweightKg, u), 1) : "", DEC)}${pick("p-goal", "Goal", [["cut", "Lose fat"], ["maintain", "Maintain"], ["bulk", "Build muscle"]], p.goal)}</div>`;
}
function readProfile() {
  const p = { ...d.profile, name: $("#p-name").value.trim(), unit: $("#p-unit").value, sex: $("#p-sex").value, age: Math.round(num($("#p-age").value)), heightCm: num($("#p-height").value), goal: $("#p-goal").value };
  p.bodyweightKg = L.toKg(num($("#p-weight").value), p.unit);
  const bad = p.age < 10 || p.age > 100 ? "Enter your age." : p.heightCm < 100 || p.heightCm > 230 ? "Enter your height in cm, such as 178." : p.bodyweightKg < 30 || p.bodyweightKg > 300 ? "Enter your bodyweight." : "";
  if (bad) toast(bad);
  return bad ? null : p;
}
function logWeight(kg) { const k = day(); d.weighIns = d.weighIns.filter(w => day(w.date) !== k).concat({ id: uid(), date: stamp(), kg }); d.profile.bodyweightKg = kg; }

// ---- Drawing
function draw() {
  const r = s.overall; document.documentElement.style.setProperty("--tier", r.color); document.documentElement.style.setProperty("--dark", r.dark);
  $("#page").innerHTML = (broken ? card("Your log could not be opened", `<p>Nothing was changed or deleted. Save a copy of it, then restore a backup.</p>${btn("rescue", "Save a copy")}`) : "") + pages[tab]();
  $("#tabs").innerHTML = ["today", "train", "ranks", "food", "money"].map(t => `<button data-a="tab" data-v="${t}" ${t === tab ? 'aria-current="page"' : ""}>${icon(t)}${cap(t)}</button>`).join("");
}
function show(name, arg, keep) {
  const e = $("#sheet"), y = keep ? e.scrollTop : 0; view = name ? { name, arg } : null;
  e.hidden = !name; document.body.style.overflow = name ? "hidden" : "";
  if (name) { e.innerHTML = `<div class="sheet">${sheets[name](arg)}</div>`; e.scrollTop = y; if ($("#list")) list(); } else { e.innerHTML = ""; draw(); }
}
const ask = (text, yes, run) => { const back = view; show("ask", { text, yes, run, back }); };
function list() {
  const q = $("#q").value.trim().toLowerCase(), hit = x => x.name.toLowerCase().includes(q);
  if (view.name === "picker") {
    const all = [...D.lifts, ...d.customExercises].filter(hit), row = e => `<button class="item" data-a="addex" data-v="${esc(e.id)}"><span class="grow">${esc(e.name)}</span><span class="dim small">${s.bests[e.id] ? L.bestText(s.bests[e.id], e, d.profile.unit) : ""}</span></button>`;
    const own = all.filter(e => !e.primary.length);
    $("#list").innerHTML = Object.entries(L.GROUPS).map(([g, ms]) => { const l = all.filter(e => ms.includes(e.primary[0])); return l.length ? card(g, l.map(row).join("")) : ""; }).join("") + (own.length ? card("Your own", own.map(row).join("")) : "") + (q ? btn("newex", `Create "${esc($("#q").value.trim())}"`) : "");
  } else {
    const seen = new Set(), old = [...d.foods].sort((a, b) => Date.parse(b.date) - Date.parse(a.date)).filter(f => !seen.has(f.name.toLowerCase()) && seen.add(f.name.toLowerCase())).slice(0, 25).filter(hit);
    const row = (f, from, i) => `<button class="item" data-a="quick" data-v="${from},${esc(i)}">${foodLine(f)}<b>${fmt(f.kcal)}</b><span class="link" aria-hidden="true">Add</span></button>`;
    $("#list").innerHTML = (old.length ? card("Eaten before", old.map(f => row(f, "old", f.id)).join("")) : "") + card("Common foods", D.foods.map((f, i) => hit(f) ? row(f, "lib", i) : "").join("") || `<p class="dim">No match. Type it in as a new food.</p>`);
  }
}
const when = x => { const t = new Date(x); if (day(t) === day()) return stamp(); t.setHours(12, 0, 0, 0); return stamp(t); };
const newSets = id => { const last = [...d.workouts].sort((a, b) => Date.parse(b.start) - Date.parse(a.start)).flatMap(w => w.exercises).find(e => e.exerciseID === id)?.sets; return { id: uid(), exerciseID: id, sets: (last?.length ? last : [{}, {}, {}]).map(x => ({ id: uid(), weightKg: x.weightKg ?? 0, reps: x.reps ?? 0, done: false })) }; };
function begin(name, ids) { d.active = { id: uid(), name, start: stamp(), bodyweightKg: d.profile.bodyweightKg, exercises: ids.map(newSets) }; save(); draw(); show("workout"); }
function file(name, text) {
  const f = new File([text], name, { type: "application/json" });
  if (navigator.canShare?.({ files: [f] })) return navigator.share({ files: [f] }).catch(e => { if (e.name !== "AbortError") toast("The backup could not be saved. Try again."); });
  const a = document.createElement("a"); a.href = URL.createObjectURL(f); a.download = name; a.click(); setTimeout(() => URL.revokeObjectURL(a.href), 1e4);
}

// ---- Taps
const act = {
  tab(v) { tab = v; picked = null; editing = false; draw(); scrollTo(0, 0); }, close() { show(); }, settings() { show("settings"); }, records() { show("records"); }, hevy() { show("hevy"); },
  importhevy() { const r = view.arg; d.workouts.push(...r.workouts); d.customExercises.push(...r.custom); save(); show(); toast(`${r.workouts.length} workouts added. You are ${s.overall.name}.`); }, repeats() { show("repeats"); }, steps() { show("steps"); }, workout() { show("workout"); }, addfood() { show("foods"); }, pickex() { show("picker"); },
  no() { const b = view.arg.back; b ? show(b.name, b.arg) : show(); }, yes() { const a = view.arg; show(); a.run(); },
  habit(v) { const h = d.habits.find(x => x.id === v), k = day(); h.days = h.days.includes(k) ? h.days.filter(x => x !== k) : [...h.days, k]; save(); draw(); },
  edithabits() { editing = !editing; draw(); }, addhabit() { const n = $("#habit").value.trim(); if (n) { d.habits.push({ id: uid(), name: n, icon: "star.fill", days: [] }); save(); draw(); } },
  delhabit(v) { const h = d.habits.find(x => x.id === v); ask(`Delete the habit "${esc(h.name)}"?`, "Delete", () => { d.habits = d.habits.filter(x => x !== h); save(); draw(); }); },
  savesteps() { d.steps[day()] = Math.min(Math.round(num($("#n-steps").value.replace(/,/g, ""))), 200000); save(); show(); },
  weigh() { const kg = L.toKg(num($("#kg").value), d.profile.unit); if (kg < 30 || kg > 300) return toast("Enter your bodyweight."); logWeight(kg); save(); draw(); toast("Bodyweight logged"); },
  begin() { const p = readProfile(); if (!p) return; d.profile = { ...p, ...L.suggest(p), onboarded: true }; logWeight(p.bodyweightKg); save(); navigator.storage?.persist?.().catch(() => {}); show(); scrollTo(0, 0); },
  savesettings() {
    const p = readProfile(); if (!p) return; const kg = d.profile.bodyweightKg, g = i => num($(i).value.replace(/,(?=\d{3})/g, ""));
    d.profile = { ...p, calorieGoal: Math.round(g("#g-kcal")) || d.profile.calorieGoal, proteinGoal: Math.round(g("#g-protein")) || d.profile.proteinGoal, stepGoal: Math.round(g("#g-steps")) || d.profile.stepGoal, weeklyWorkouts: Math.min(Math.round(g("#g-week")) || d.profile.weeklyWorkouts, 7), incomeGoal: g("#g-income"), currency: $("#g-cur").value };
    if (Math.abs(p.bodyweightKg - kg) > .06) logWeight(p.bodyweightKg); else d.profile.bodyweightKg = kg;
    save(); show(); toast("Saved");
  },
  suggest() { const p = readProfile(); if (!p) return; const g = L.suggest(p); $("#g-kcal").value = g.calorieGoal; $("#g-protein").value = g.proteinGoal; },
  start(v) { const t = D.templates.find(x => x.name === v); begin(t?.name ?? "Workout", t?.ids ?? []); if (!t) show("picker"); },
  addset(v) { const e = d.active.exercises[v], l = e.sets.at(-1); e.sets.push({ id: uid(), weightKg: l?.weightKg ?? 0, reps: l?.reps ?? 0, done: false }); save(); show("workout", null, true); },
  delset(v) { d.active.exercises[v].sets.pop(); save(); show("workout", null, true); },
  delex(v) { d.active.exercises.splice(v, 1); save(); show("workout", null, true); },
  tick(v) { const [i, j] = v.split(","), e = d.active.exercises[i], x = e.sets[j], load = L.book(d)[e.exerciseID].load; if (!x.done && (!x.reps || (!x.weightKg && (load === "weight" || load === "perHand")))) return toast(x.reps ? "Enter the weight first." : "Enter your reps first."); x.done = !x.done; if (x.done) restEnd = Date.now() + 12e4; save(); show("workout", null, true); rest(); },
  newplan() { const r = { id: uid(), name: "", exercises: [] }; d.routines.push(r); plan = r.id; show("plan"); }, editplan(v) { plan = v; show("plan"); }, planopen() { show("plan"); },
  planback() { const r = d.routines.find(x => x.id === plan); if (!r.exercises.length) { d.routines = d.routines.filter(x => x !== r); if (r.name) toast("Add an exercise to save a workout."); } else if (!r.name.trim()) r.name = "My workout"; plan = null; save(); show(); },
  delplan() { const id = plan; ask("Delete this workout plan? Workouts you already did stay.", "Delete", () => { plan = null; d.routines = d.routines.filter(x => x.id !== id); save(); draw(); }); },
  plandel(v) { d.routines.find(x => x.id === plan).exercises.splice(v, 1); save(); show("plan", null, true); }, planup(v) { const l = d.routines.find(x => x.id === plan).exercises; [l[v - 1], l[v]] = [l[v], l[v - 1]]; save(); show("plan", null, true); },
  startmine(v) { const r = d.routines.find(x => x.id === v); begin(r.name, r.exercises.map(e => e.exerciseID)); d.active.exercises = r.exercises.map(L.planned(d)); save(); show("workout"); },
  keepplan(v) { const w = d.workouts.find(x => x.id === v), r = L.routineFrom(w); d.routines.push(r); save(); plan = r.id; show("plan"); toast("Saved to My workouts"); },
  addex(v) { if (plan) { d.routines.find(x => x.id === plan).exercises.push({ exerciseID: v, sets: 3, reps: 10, weightKg: 0 }); save(); show("plan"); $("#sheet").scrollTop = 1e6; return; } d.active.exercises.push(newSets(v)); save(); show("workout"); $("#sheet").scrollTop = 1e6; },
  newex() { const e = { id: "own-" + uid(), name: $("#q").value.trim().slice(0, 60), load: "weight", primary: [], secondary: [], male: 0, female: 0 }; d.customExercises.push(e); act.addex(e.id); },
  discard() { ask("Discard this workout? Its sets are not saved.", "Discard", () => { delete d.active; restEnd = 0; rest(); save(); draw(); }); },
  finish() {
    const w = d.active, before = s.overall; if (!sets(w)) return toast("Tick a set to finish the workout.");
    w.end = stamp(); w.exercises = w.exercises.map(e => ({ ...e, sets: e.sets.filter(x => x.done && x.reps > 0) })).filter(e => e.sets.length);
    delete d.active; d.workouts.push(w); restEnd = 0; rest(); save(); show("result", { w, before, after: s.overall, prs: s.prs.filter(p => p.date === w.start) });
  },
  past(v) { show("past", d.workouts.find(w => w.id === v)); }, again(v) { const w = d.workouts.find(x => x.id === v); begin(w.name, w.exercises.map(e => e.exerciseID)); },
  delpast(v) { ask("Delete this workout? Your ranks and PRs are worked out again without it.", "Delete", () => { d.workouts = d.workouts.filter(w => w.id !== v); save(); draw(); }); },
  lift(v) { show("lift", L.book(d)[v]); }, muscle(v) { picked = picked === v ? null : v; draw(); }, stoprest() { restEnd = 0; rest(); },
  foodday(v) { foodDay = L.addDays(foodDay, +v); if (foodDay > new Date()) foodDay = new Date(); draw(); },
  quick(v) { const i = v.indexOf(","), key = v.slice(i + 1), f = v.startsWith("lib") ? D.foods[key] : d.foods.find(x => x.id === key); d.foods.push({ id: uid(), date: when(foodDay), meal: $("#meal").value, name: f.name, portion: f.portion, kcal: f.kcal, protein: f.protein, carbs: f.carbs, fat: f.fat }); save(); toast(`${f.name} added`); },
  scan() { show("scan"); }, snaphelp() { show("snaphelp"); },
  snap() { location.href = "shortcuts://run-shortcut?name=Scan%20Food"; setTimeout(() => { if (!document.hidden && view?.name === "scan") toast("Nothing opened? Tap Set this up once."); }, 3000); },
  async copyask() { try { await navigator.clipboard.writeText(L.ASK); toast("Question copied"); } catch (e) { toast("Copying failed. Try again."); } },
  async pasteask() { let t; try { t = await navigator.clipboard.readText(); } catch (e) { return toast("Paste it into the box below instead."); } if (view?.name === "scan") { $("#answer").value = t; act.readask(); } },
  readask() { const g = L.readFoods($("#answer").value); g.length ? show("guess", g) : toast("No food found in that text. Copy ChatGPT's whole answer."); },
  delguess(v) { const m = $("#meal").value; view.arg.splice(v, 1); if (!view.arg.length) return show("scan"); show("guess", view.arg, true); $("#meal").value = m; },
  addguess() { const g = view.arg, meal = $("#meal").value; d.foods.push(...g.map(x => ({ id: uid(), date: when(foodDay), meal, ...x }))); save(); show(); toast(g.length === 1 ? `${g[0].name} added` : `${g.length} foods added`); },
  newfood() { show("food", { isNew: true, name: $("#q").value.trim(), portion: "", meal: $("#meal").value }); }, editfood(v) { show("food", d.foods.find(f => f.id === v)); },
  savefood() { const o = view.arg, n = $("#f-name").value.trim(); if (!n) return toast("Give the food a name."); const f = { id: o.id ?? uid(), date: o.date ?? when(foodDay), meal: $("#f-meal").value, name: n, portion: $("#f-portion").value.trim(), ...Object.fromEntries(["kcal", "protein", "carbs", "fat"].map(k => [k, Math.min(num($("#f-" + k).value), 9999)])) }; d.foods = o.isNew ? [...d.foods, f] : d.foods.map(x => x.id === f.id ? f : x); save(); show(); },
  delfood() { d.foods = d.foods.filter(f => f.id !== view.arg.id); save(); show(); },
  cashmonth(v) { cashMonth = new Date(cashMonth.getFullYear(), cashMonth.getMonth() + +v, 1); draw(); },
  addcash(v) { show("cash", { isNew: true, kind: v, category: CATS[v][0], note: "", date: month(cashMonth) === month(new Date()) ? new Date() : cashMonth }); }, editcash(v) { show("cash", d.money.find(m => m.id === v)); },
  savecash() {
    const o = view.arg, amount = Math.round(num($("#m-amount").value) * 100) / 100, on = $("#m-date").value; if (!amount) return toast("Enter an amount."); if (!on || on > day()) return toast("Pick a date up to today.");
    const [y, mo, da] = on.split("-").map(Number), at = !o.isNew && day(o.date) === on ? o.date : when(new Date(y, mo - 1, da, 12)), m = { id: o.id ?? uid(), date: at, kind: o.kind, category: $("#m-cat").value, note: $("#m-note").value.trim(), amount }; if (o.recurringID) m.recurringID = o.recurringID;
    if ($("#m-repeat")?.value === "yes") { const r = { id: uid(), kind: m.kind, category: m.category, note: m.note, amount, day: da, lastMonth: on.slice(0, 7) }; d.recurring.push(r); m.recurringID = r.id; }
    d.money = o.isNew ? [...d.money, m] : d.money.map(x => x.id === m.id ? m : x); L.repeat(d); save(); show();
  },
  delcash() { d.money = d.money.filter(m => m.id !== view.arg.id); save(); show(); }, delrepeat(v) { d.recurring = d.recurring.filter(r => r.id !== v); save(); d.recurring.length ? show("repeats") : show(); },
  backup() { file(`Ascend backup ${day()}.json`, JSON.stringify(d)); }, rescue() { file("Ascend damaged log.json", localStorage.getItem(KEY) ?? ""); },
};
document.addEventListener("click", e => { const b = e.target.closest("[data-a]"); if (b && !b.disabled) act[b.dataset.a](b.dataset.v); });
document.addEventListener("input", e => {
  const t = e.target;
  if (t.id === "q") list();
  if (t.id === "planname") { d.routines.find(x => x.id === plan).name = t.value; save(); }
  if (t.dataset.plan) { const [i, k] = t.dataset.plan.split(","), e = d.routines.find(x => x.id === plan).exercises[i], v = num(t.value); e[k] = k === "weightKg" ? Math.min(L.toKg(v, d.profile.unit), 1500) : Math.min(Math.round(v), k === "sets" ? 20 : 999); save(); }
  if (t.dataset.guess) { view.arg[t.dataset.guess].kcal = Math.min(num(t.value), 9999); $("#sum").textContent = fmt(view.arg.reduce((a, x) => a + x.kcal, 0)); }
  if (t.dataset.set) { const [i, j, f] = t.dataset.set.split(","), x = d.active.exercises[i].sets[j]; if (f === "w") x.weightKg = Math.min(L.toKg(num(t.value), d.profile.unit), 1500); else x.reps = Math.min(Math.round(num(t.value)), 999); save(); }
});

document.addEventListener("change", async e => {
  if (e.target.id === "p-unit") { const w = $("#p-weight"), to = e.target.value, from = $("#p-u").textContent, v = num(w.value); if (v && from !== to) w.value = fmt(L.fromKg(L.toKg(v, from), to), 1); $("#p-u").textContent = to; }
  if (e.target.id === "hevyfile" && e.target.files[0]) {
    try { show("hevycheck", Hevy.read(await e.target.files[0].text(), d)); } catch (x) { toast(x.message); e.target.value = ""; }
  }
  if (e.target.id === "restore" && e.target.files[0]) {
    try { const n = L.open(await e.target.files[0].text()); ask("Replace what is on this device with the backup?", "Replace", () => { const old = localStorage.getItem(KEY); if (old) try { localStorage.setItem(KEY + "-before-restore", old); } catch (x) {} d = n; broken = false; L.repeat(d); save(); draw(); toast("Your backup is restored."); }); }
    catch (x) { toast("That file is not an Ascend backup. Nothing was changed."); }
  }
});
function rest() { const e = $("#rest"), left = Math.ceil((restEnd - Date.now()) / 1000); e.hidden = !restEnd; if (restEnd) e.innerHTML = `${left > 0 ? `Rest ${Math.trunc(left / 60)}:${String(left % 60).padStart(2, "0")}` : "Rest is over, next set"}${btn("stoprest", left > 0 ? "Skip" : "Close", "")}`; }
setInterval(() => { if (restEnd) rest(); }, 500);
let shown = day();
document.addEventListener("visibilitychange", () => { if (!document.hidden && shown !== day()) { shown = day(); foodDay = new Date(); cashMonth = new Date(); L.repeat(d); save(); if (!view) draw(); } });

if (!d.profile.onboarded) d.profile.currency = { AU: "AUD", GB: "GBP", CA: "CAD", NZ: "NZD", IN: "INR", ZA: "ZAR", IE: "EUR", DE: "EUR", FR: "EUR", ES: "EUR", IT: "EUR", NL: "EUR" }[navigator.language.split("-").at(-1)] ?? "USD";
L.repeat(d); save(); draw();
if (!d.profile.onboarded && !broken) show("welcome");
if ("serviceWorker" in navigator && location.protocol === "https:") navigator.serviceWorker.register("sw.js").catch(() => {});
