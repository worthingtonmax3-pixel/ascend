// Reads the lifts, foods and body shapes out of the iPhone app's code, so both versions rank the same: node web/build.mjs
import fs from "node:fs";
const read = f => fs.readFileSync(new URL("../" + f, import.meta.url), "utf8");
const cat = read("Core/Catalog.swift"), body = read("SharedUI/BodyShapes.swift");
const list = s => [...s.matchAll(/\.(\w+)/g)].map(m => m[1]);
const lifts = [...cat.matchAll(/e\("([^"]+)", "([^"]+)", \.(\w+), \[([^\]]*)\], \[([^\]]*)\], ([\d.]+), ([\d.]+)\)/g)]
  .map(m => ({ id: m[1], name: m[2], load: m[3], primary: list(m[4]), secondary: list(m[5]), male: +m[6], female: +m[7] }));
const templates = [...cat.matchAll(/Template\(name: "([^"]+)", icon: "[^"]+", exercises: \[([^\]]+)\]/g)]
  .map(m => ({ name: m[1], ids: [...m[2].matchAll(/"([^"]+)"/g)].map(x => x[1]) }));
const foods = [...cat.matchAll(/\("([^"]+)", "([^"]+)", ([\d.]+), ([\d.]+), ([\d.]+), ([\d.]+)\)/g)]
  .map(m => ({ name: m[1], portion: m[2], kcal: +m[3], protein: +m[4], carbs: +m[5], fat: +m[6] }));
const shapes = (a, b) => [...body.slice(body.indexOf(a), b ? body.indexOf(b) : undefined).matchAll(/\(\.(\w+), "([^"]+)"\)/g)].map(m => [m[1], m[2]]);
const out = { lifts, templates, foods, silhouette: body.match(/"(M[^"]+)"/)[1], front: shapes("static let front", "static let back"), back: shapes("static let back") };
if (lifts.length < 50 || foods.length < 50 || templates.length !== 6 || out.front.length < 10 || out.back.length < 10) throw new Error("The app's code could not be read");
fs.writeFileSync(new URL("data.js", import.meta.url), "// Made by build.mjs. Do not edit.\nexport default " + JSON.stringify(out) + "\n");
console.log(lifts.length, "lifts,", foods.length, "foods");
