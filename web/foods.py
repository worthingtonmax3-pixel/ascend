"""Makes foods.json from two public-domain USDA FoodData Central downloads: python web/foods.py <folder with the two zips>"""
import collections, csv, glob, io, json, re, sys, zipfile
import names
N = {"1008": 0, "208": 0, "1003": 1, "203": 1, "1005": 2, "205": 2, "1004": 3, "204": 3, "1018": 4, "221": 4}
SKIP_SR = {"3", "10", "13", "17", "35"}  # baby foods, long lists of raw cuts of meat, regional foods
def table(z, name):
    f = [n for n in z.namelist() if n.endswith("/" + name)][0]
    return csv.DictReader(io.TextIOWrapper(z.open(f), "utf8"))
def tidy(s):
    s = re.sub(r" \(Includes foods for USDA.*?\)", "", s)
    s = re.sub(r",? \(?(NFS|NS as to [^,;()]*|not further specified)\b\)?", "", s.strip())
    s = re.sub(r"\b[A-Z][A-Z'&]{3,}\b", lambda m: m[0].title().replace("'S", "'s"), s).replace("McDONALD'S", "McDonald's")
    return re.sub(r"\s+", " ", s).strip(" ,")
out, seen = [], set()
for pattern, survey in (("*survey_food*.zip", True), ("*sr_legacy*.zip", False)):
    z = zipfile.ZipFile(glob.glob(sys.argv[1] + "/" + pattern)[0])
    units = {r["id"]: r["name"] for r in table(z, "measure_unit.csv")}
    nut, por = collections.defaultdict(lambda: [None, 0, 0, 0, 0]), collections.defaultdict(list)
    for r in table(z, "food_nutrient.csv"):
        i = N.get(r["nutrient_id"])
        if i is not None and r["amount"]: nut[r["fdc_id"]][i] = float(r["amount"])
    for r in table(z, "food_portion.csv"):
        g = float(r["gram_weight"] or 0)
        if survey: t = r["portion_description"]
        else:
            u = units.get(r["measure_unit_id"], ""); u = "" if u == "undetermined" else u
            t = f'{float(r["amount"] or 1):g} {u} {r["modifier"]}'
        t = re.sub(r"\s+", " ", re.sub(r",? ?\(?\bNFS\b\)?", "", t)).strip()
        if g >= 1 and t and not re.search("not specified|guideline", t.lower()): por[r["fdc_id"]].append((int(r["seq_num"] or 0), t[:44], round(g, 1)))
    for r in table(z, "food.csv"):
        k, p, c, f, alcohol = nut[r["fdc_id"]]; name = tidy(r["description"]); low = name.lower()
        if k is None or alcohol > .5 or low in seen or len(name) > 110: continue
        if re.search(r"\bhuman\b|\bbaby\b|infant|toddler|formula|alcohol", low) or (not survey and r["food_category_id"] in SKIP_SR): continue
        seen.add(low); ps, had = [], set()
        for _, t, g in sorted(por[r["fdc_id"]]):
            if t.lower() not in had and len(ps) < 6: had.add(t.lower()); ps += [t, int(g) if g == int(g) else g]
        out.append([name, round(k), *(round(x, 1) for x in (p, c, f)), ps])
out, _ = names.rename(out)
json.dump(out, open(sys.argv[2], "w", encoding="utf8", newline="\n"), ensure_ascii=False, separators=(",", ":"))
print(len(out), "foods")
