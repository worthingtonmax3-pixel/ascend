// Draws SharedUI/BodyShapes.swift as an SVG page: node scripts/preview-body.mjs out.html
import fs from "node:fs";
const src = fs.readFileSync(new URL("../SharedUI/BodyShapes.swift", import.meta.url), "utf8");
const part = (a, b) => src.slice(src.indexOf(a), b ? src.indexOf(b) : undefined);
const C = ["#8A6242","#C07A47","#AEB9C6","#E6B93D","#3FC1A5","#5B8DF6","#B469F0","#E5484D","#7CE3F5"];
const names = [...new Set([...src.matchAll(/\(\.(\w+), "/g)].map(m => m[1]))];
const both = d => `<path d="${d}"/><path d="${d}" transform="matrix(-1 0 0 1 200 0)"/>`;
const sil = part("static let silhouette", "static let front").match(/"M[^"]+"/)[0].slice(1, -1);
const body = t => `<svg viewBox="0 0 200 424" height="760"><g fill="#262C38">${both(sil)}</g>` +
  [...t.matchAll(/\(\.(\w+), "([^"]+)"\)/g)].map(m => `<g fill="${C[(names.indexOf(m[1]) * 4 + 2) % 9]}">${both(m[2])}</g>`).join("") + "</svg>";
fs.writeFileSync(process.argv[2], `<body style="margin:0;background:#0C0E13;display:flex;gap:60px;justify-content:center;padding:20px">${body(part("static let front", "static let back"))}${body(part("static let back"))}</body>`);
