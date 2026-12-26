"""Turns a long USDA food description into a short, plain name such as "Chicken breast, grilled"."""
import re
# Headings that say nothing once the rest of the name is there.
GROUPS = {"fish", "beverages", "snacks", "candies", "nuts", "seeds", "spices", "cereals ready-to-eat", "cereals", "fast foods", "fast food", "restaurant", "mollusks", "crustaceans",
          "frozen novelties", "ice creams", "school lunch", "alcoholic beverage", "leavening agents", "sweeteners", "poultry", "game meat", "babyfood", "meat extender", "luncheon meat", "syrups", "frostings", "formulated bar"}
# "Rice, white" is said "White rice".
FLIP = {"rice", "bread", "cheese", "milk", "yogurt", "soup", "oil", "sauce", "gravy", "cookie", "cookies", "cake", "pie", "potato", "potatoes", "beans", "peppers", "cabbage", "squash", "mushrooms", "onions", "tea", "coffee", "crackers", "salad dressing",
        "wheat flour", "flour", "noodles", "pasta", "pudding", "puddings", "muffin", "muffins", "bagel", "bagels", "roll", "rolls", "pancakes", "waffle", "waffles", "pastry", "lettuce", "tomatoes", "juice", "cereal", "oatmeal", "popcorn", "pretzels",
        "corn", "sausage", "cream", "soft drink", "syrup", "croissants", "doughnuts", "tortillas", "chocolate candy", "candy", "pizza", "peas", "margarine", "cherries", "grapes", "sugar", "butter", "salad", "ham", "biscuits", "danish pastry", "sweet potato", "frankfurter", "pie crust", "toppings", "jams", "vinegar", "mustard", "seaweed", "shake", "egg substitute", "water", "carbonated beverage", "lentils", "plantains", "pickles", "olives", "melons", "radishes", "turnips", "soy sauce"}
# Parts that nobody looks for.
DROP = re.compile(re.sub(r"\n\s*", "", r"""^(commercially[ -]prepared|commercial|industrial|prepared[ -]from[ -]recipe|home[ -](prepared|recipe)|mixed species|all (classes|types|varieties|grades|commercial varieties|areas)|dry heat|moist heat|drained( solids)?|solids and liquids|(un)?enriched|fortified|regular( pack)?|retail parts|
 broilers? or fryers?|broilers|mature seeds|immature seeds|snap|as ingredient.*|family style|domesticated|from (fresh|frozen|canned|raw|dried|pre-cooked|whole bird|restaurant.*|fast food.*|school lunch)|fast food.*|restaurant|chinese restaurant|year round average|ready-to-(serve|eat|heat|drink)( .*)?|fluid|
 (with|without|no) salt( added)?|with(out)? (added )?(vitamin|calcium|ascorbic|solution|iron).*|with (added|high) .*|without added .*|added .*|salt added.*|no salt added|(un)?salted|lightly salted|sulfured|meat and skin with breading|breading.*|separable.*|trimmed.*|choice|select|other|100%|not reconstituted|liquid|flesh|
 (and )?dark-green.*|(and|and/or) .*|.*\bno potatoes\b.*|excluding .*|including .*|cooked with .*|made with .*|mars snackfood us|nestle|includes? .*|type not .*|not further.*|a?s? purchased|(frozen )?concentrate|undiluted|original|average.*|bottled|canned or bottled|with (or|and) without.*|puerto rican style|peel (not )?eaten|prepared with (equal volume )?water.*|made from .*|pasteurized( process)?|ns .*|latino|unspecified.*|usda.*|unflavored|refrigerated|shelf stable|chopped|sliced|cubed|diced|pieces|halves|boneless|with bone|bone[ -]in|stick/tub.*|not packed|traditional|classic|solid pack|water pack|juice pack|extra (light|heavy) syrup.*|cultured|partially defatted|decorticated|kernels|edible.*|low moisture|variety.*|assorted.*)$"""), re.I)
SWAP = [(r"^prepared from .* mix$", ""), (r"^fat added$", "with oil"), (r"^(meat only.*|skin and breading removed|skin / coating not eaten)$", "no skin"), (r"^(meat and skin|skin / coating eaten)$", "with skin"), (r"^(extra )?heavy syrup( pack)?$", "in syrup"), (r"^low calorie$", "diet"), (r"\bNFS\b", ""), (r"\blowfat\b", "low fat"), (r"\bnonfat\b|\bfat[- ]free\b", "fat free"), (r"\blow calorie sweetener\b", "sweetener"), (r"\bsteak sandwich or sub\b", "steak sandwich"), (r"\bEgg omelet or scrambled egg\b", "Omelet or scrambled egg"), (r"\bfrankfurters?\b", "hot dog"), (r"\bFrankfurters?\b", "Hot dog"),
        (r"\b(broccoli|spinach|vegetables)\b other than .*", r"\1"), (r"\bvegetables (including|excluding|other).*", "vegetables"), (r" or (home fries|fryers|broiled|fried|cupcake|pate)\b", ""), (r"\bbaked or broiled\b", "baked"), (r"\bflavors other than chocolate\b", "not chocolate"), (r"-flavor(ed)?\b| flavor(ed)?\b", ""), (r"\bpancakes? plain\b", "pancakes"),
        (r"\bTurrnip\b", "Turnip"), (r"\bdecaffeinated\b", "decaf"), (r"\blong-grain\b", "long grain"), (r"\bcereal- and vegetable protein-based\b", ""), (r"\s*;.*", ""), (r" / ", " or "), (r"\bwheat or cracked wheat\b", "wheat"), (r"\bfrozen dessert\b", "dessert"), (r"\bdry mix\b", "mix"), (r"\bcooked or canned\b", "cooked"), (r"\bskin not eaten\b", "no skin"), (r"\bskin eaten\b", "with skin"), (r"\bno added fat\b", "no oil"), (r"\bcream substitute\b", "creamer")]
PREP = {"cooked", "raw", "boiled", "fried", "roasted", "baked", "grilled", "stewed", "steamed", "braised", "broiled", "simmered", "toasted", "smoked", "pickled", "dried", "dry", "canned", "frozen", "powder", "powdered", "brewed", "instant", "plain", "scrambled", "poached", "mix", "unprepared", "uncooked", "coated", "breaded", "dry roasted", "oil roasted", "rotisserie",
        "with skin", "no skin", "no oil", "with oil", "in syrup", "fresh", "ground", "diet", "microwaved", "sauteed", "mashed", "hot", "iced", "condensed", "reconstituted", "decaf", "tub", "stick", "prepared", "drained", "whipped", "sweetened", "unsweetened", "light", "fat free", "low fat", "reduced fat", "sugar free", "low sodium", "reduced sodium", "reduced sugar", "no sauce", "no dressing", "no cheese", "meatless", "soft", "hard", "large", "small", "medium"}
BRANDS = {"mcdonald's", "burger king", "wendy's", "kfc", "popeyes", "taco bell", "subway", "denny's", "pizza hut", "domino's", "papa john's", "applebee's", "cracker barrel", "t.g.i. friday's", "olive garden", "on the border", "carrabba's italian grill", "arby's", "chick-fil-a"}
FATS = {"whole", "low fat", "fat free", "reduced fat", "light"}
# Without these words a dry powder would pass for the drink or meal that it makes.
VITAL = {"dry", "mix", "powder", "powdered", "dried", "condensed", "raw", "uncooked", "unprepared", "frozen concentrate"}
def parts(s):
    s = re.sub(r"baked, broiled,? or roasted", "baked", s, flags=re.I); s = re.sub(r"baked,? broiled,? or fried", "cooked", s, flags=re.I); s = s.replace("BIG MAC", "Big Mac").replace("BIG N' TASTY", "Big N' Tasty").replace("(McDonalds)", "(McDonald's)")
    s = re.sub(r"^Egg, whole,", "Egg,", s); s = re.sub(r"\bpre-sweetened\b", "sweetened", s)
    if re.match("Yogurt", s): s = re.sub(r"\b(lowfat|low fat|nonfat|fat free) milk\b", r"\1", s)
    keep = re.findall(r"\(((?:[A-Z][\w'&.-]*[ ,]*)+)\)", s)               # a brand, such as (Cheez-It)
    s = re.sub(r"\s*\([^()]*\)", "", s); s = re.sub(r"\s*\(.*", "", s)
    p = [x.strip() for x in s.split(",")]; out = []
    for x in p:
        if x and DROP.match(x) and (out or len(p) > 1 and x is not p[0]): continue
        for a, b in SWAP: x = re.sub(a, b, x)
        x = re.sub(r"\s+", " ", x).strip(" ,;")
        if x and x.lower() not in {o.lower() for o in out}: out.append(x)
    return out, keep[0].strip(" ,") if keep and "Native" not in keep[0] and "Navajo" not in keep[0] and "Hopi" not in keep[0] else ""
low1 = lambda x: x if re.match(r"[A-Z][\w']*[A-Z]|[A-Z]\w*'s|[A-Z]\b|(\S+ )+[A-Z]|Greek|Italian|French|English|Irish|Spanish|Mexican|Chinese|Swiss|American|Quaker|Post|Kellogg|Chobani|Atlantic|Pacific", x) else x[0].lower() + x[1:]
cap1 = lambda x: x[0].upper() + x[1:]
def options(s):
    """Short names for one food, plainest first. Each next one tells a little more."""
    p, brand = parts(s)
    if not p: return [s]
    if p[0].lower() in GROUPS and len(p) > 1: p = p[1:]
    if len(p) > 1 and p[0].lower() in BRANDS: p = [f"{p[0]} {low1(p[1]) if p[1][1:] == p[1][1:].lower() else p[1]}"] + p[2:]
    elif len(p) > 1 and p[0].lower() in ("milk", "yogurt") and p[1].lower() in FATS: p = [f"{p[1]} {p[0].lower()}"] + p[2:]
    elif len(p) > 1:
        a, b = p[0], p[1]; al, bl = a.lower(), b.lower(); stem = lambda w: w.rstrip("s")
        joins = bl in PREP or re.match(r"(with|without|no|from|in|on|made|low|reduced|prepared|cooked|for|or|and|as|to)\b", bl)
        if al in {"chicken", "turkey", "beef", "pork", "duck", "lamb", "veal", "ostrich", "emu", "goose", "bison"} and bl not in PREP and not joins and len(b.split()) < 4:
            p = [b if stem(al) in bl else f"{a} {low1(b)}"] + p[2:]
        elif (stem(al) in bl or bl.split()[-1] in al.split()) and not joins and len(b.split()) < 5: p = [b] + p[2:]
        elif al in FLIP and not joins and len(b.split()) < 4: p = [f"{b} {low1(a)}"] + p[2:]
    p = [cap1(p[0])] + [x if x.split()[0].isupper() else low1(x) for x in p[1:]]
    # "Roasted" says that it's cooked, so only the more exact word stays.
    if any(x in PREP and x in {"boiled", "fried", "roasted", "baked", "grilled", "stewed", "steamed", "braised", "broiled", "simmered", "toasted", "microwaved", "rotisserie", "sauteed", "scrambled"} for x in p): p = [x for x in p if x != "cooked"]
    p = [x for i, x in enumerate(p) if i == 0 or x != "plain"]
    if not re.search(r"chicken|turkey|duck|goose|fish|salmon|cod|trout|wing|thigh|drumstick|breast", p[0], re.I): p = [x for x in p if x not in ("with skin", "no skin")]
    # What changes the calories most comes first.
    order = sorted(range(1, len(p)), key=lambda i: (i != 1, p[i] not in PREP and len(p[i]) > 22, i))
    tail = f" ({brand})" if brand and brand.lower() not in p[0].lower() else ""; res = []
    for n in range(0, len(order) + 1): res.append(", ".join([p[0]] + [p[i] for i in sorted(order[:n])]) + tail)
    return res
def fit(n, most=40): return len(n) <= most
def rename(foods, most=40):
    """Short names for all foods. Foods that end up with one name and about the same calories become one food."""
    used, out, lost = {}, [], 0
    near = lambda a, b: abs(a[1] - b[1]) <= max(12, .12 * max(a[1], b[1])) and all(abs(a[i] - b[i]) <= 4 for i in (2, 3, 4))
    for f in foods:
        if re.search(r"\bsp\.|\((Alaska|Navajo|Hopi|Apache|Northern|Shoshone|Southwest|Native)", f[0]): lost += 1; continue
        opts = options(f[0]); need = [x for x in VITAL if re.search(rf"\b{x}\b", opts[-1])]; ok = [o for o in opts if all(re.search(rf"\b{x}\b", o, re.I) for x in need)]
        want = [o for o in reversed(ok) if fit(o, most)] or ok[:1]
        if len(want[0]) > 60: lost += 1; continue
        for name in want:
            old = used.get(name.lower())
            if old is None: used[name.lower()] = f; out.append([name, *f[1:]]); break
            if near(old, f): lost += 1; break
        else: lost += 1
    return out, lost
if __name__ == "__main__":
    import json, random, sys, io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, "utf8")
    f = json.load(open(sys.argv[1], encoding="utf8")); o, lost = rename(f); L = sorted(len(x[0]) for x in o)
    print(len(f), "->", len(o), "dropped", lost, "| median", L[len(L)//2], "p90", L[int(len(L)*.9)], "max", L[-1]); random.seed(int(sys.argv[2])); src = {json.dumps(x[1:]): x[0] for x in f}
    for x in random.sample(o, 75): print(f"{x[0]}   <- {src[json.dumps(x[1:])][:95]}")
    print("LONG", [x[0] for x in o if len(x[0]) > 44][:25])
