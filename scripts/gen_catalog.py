"""Regenerates StarStableTracker/catalog.json from the Star Stable fan wiki.

Usage: python3 scripts/gen_catalog.py [output.json]
"""
import json, os, re, sys, urllib.request, urllib.parse

API = "https://starstable.fandom.com/api.php"
UA = {"User-Agent": "Mozilla/5.0"}

def get(params):
    url = API + "?" + urllib.parse.urlencode({**params, "format": "json"})
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA)) as r:
        return json.load(r)

def wikitext(page):
    return get({"action": "parse", "page": page, "prop": "wikitext"})["parse"]["wikitext"]["*"]

def clean(s):
    s = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r"\1", s)
    s = re.sub(r"<[^>]+>", "", s)
    s = s.replace("'''", "").replace("''", "")
    return re.sub(r"\s+", " ", s).strip()

def numbered_items(page):
    text = wikitext(page)
    area = None
    items = []
    # split into headings and rows
    for block in re.split(r"\n(?==+[^=].*?=+\s*\n)", text):
        m = re.match(r"=+\s*([^=]+?)\s*=+\s*\n", block)
        if m:
            area = clean(m.group(1))
        for row in block.split("\n|-"):
            cells = [c for c in re.split(r"\n\|", row) if c.strip()]
            if len(cells) < 2:
                continue
            num = clean(cells[0].lstrip("|"))
            nm = re.match(r"^(\d+)\.?$", num)
            if not nm or not area or area.lower() in ("locations", "rewards"):
                continue
            cells = [c.strip() for c in cells if not c.strip().startswith("}")]
            if len(cells) < 2:
                continue
            cells[-1] = re.sub(r"\n?\|\}.*$", "", cells[-1], flags=re.S)
            note = clean(cells[-1])
            coord = clean(cells[1]) if len(cells) >= 3 else ""
            if coord and not coord.lower().startswith("see") and coord != note:
                note = f"({coord}) {note}".strip() if note else f"({coord})"
            if len(note) < 3 or not re.search(r"[A-Za-z]", note):
                note = ""
            items.append({"area": area, "number": int(nm.group(1)), "note": note[:300]})
    return items

collections = []
for title, page, noun in [
    ("Fallen Stars", "Fallen_Stars", "Star"),
    ("Spiders", "Spiders", "Spider"),
    ("Miniature Donkeys", "Miniature_Donkeys", "Donkey"),
    ("Toy Postcards", "Toy_Postcards", "Postcard"),
]:
    items = numbered_items(page)
    out = []
    counters = {}
    for it in items:
        counters[it["area"]] = counters.get(it["area"], 0) + 1
        out.append({
            "id": f"{page.lower()}-{re.sub(r'[^a-z0-9]+','-',it['area'].lower())}-{it['number']}",
            "name": f"{noun} {it['number']}",
            "group": it["area"],
            "note": it["note"],
        })
    print(title, len(out), file=sys.stderr)
    collections.append({"id": page.lower(), "title": title, "items": out})

members = []
cont = {}
while True:
    d = get({"action": "query", "list": "categorymembers", "cmtitle": "Category:Horse Breeds", "cmlimit": 500, **cont})
    members += [m["title"] for m in d["query"]["categorymembers"]]
    if "continue" in d:
        cont = d["continue"]
    else:
        break
breeds = sorted(t for t in members if "/" not in t and ":" not in t)

def strip_templates(t):
    prev = None
    while prev != t:
        prev = t
        t = re.sub(r"\{\{[^{}]*\}\}", "", t)
    return t

def field(box, *keys):
    for k in keys:
        m = re.search(r"\|\s*" + k + r"\s*=\s*\|?\s*([^|]*)", box)
        if not m:
            continue
        v = m.group(1)
        g3 = re.search(r"(\d+)\s*\(Gen(?:eration)?\s*3", v)
        if g3:
            return g3.group(1)
        n = re.search(r"\d+", v)
        if n:
            return n.group(0)
    return None

def breed_note(title):
    try:
        raw = wikitext(title)
    except Exception:
        return ""
    flat = re.sub(r"\s+", " ", raw)
    m = re.search(r"\{\{\s*(?:Infobox[ _]Breed|Breed)\b(.*?)\}\}(?!\})", flat, re.I)
    if m:
        box = m.group(1)
        parts = []
        for label, keys in [("Level", ("player_level",)), ("Coins", ("star_coins",)),
                            ("Speed", ("speed",)), ("Strength", ("strength",)),
                            ("Agility", ("agility",)), ("Endurance", ("endurance", "end")),
                            ("Discipline", ("discipline", "disc"))]:
            v = field(box, *keys)
            if v:
                parts.append(f"{label} {v}")
        ab = re.search(r"\|\s*abilities\s*=\s*(.*?)(?:\|\s*\w+\s*=|$)", box)
        abilities = ""
        if ab:
            names = [clean(x).strip(" |") for x in re.split(r"\*", ab.group(1)) if clean(x).strip(" |")]
            abilities = ", ".join(names[:4])
        if parts:
            return " · ".join(parts) + (f" — {abilities}" if abilities else "")
    t = re.sub(r"<ref[^>]*?/>|<ref.*?</ref>", "", strip_templates(raw), flags=re.S)
    t = re.sub(r"\[\[(File|Image):[^\]]*\]\]", "", t)
    for para in t.split("\n"):
        para = clean(para)
        if len(para) > 30 and not para.startswith(("=", "|", "{", "!", "*", "#", "__", "Category")):
            return first_sentence(para)
    return ""

def first_sentence(t):
    m = re.match(r"(.+?[.!?])(\s|$)", t)
    return (m.group(1) if m else t)[:220]

descs = {b: breed_note(b) for b in breeds}

collections.append({
    "id": "horse-breeds",
    "title": "Horse Breeds",
    "items": [{"id": "breed-" + re.sub(r"[^a-z0-9]+", "-", b.lower()), "name": b, "group": "Breeds", "note": descs.get(b, "")} for b in breeds],
})
print("breeds", len(breeds), file=sys.stderr)

out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "StarStableTracker", "catalog.json")
with open(out, "w") as f:
    json.dump({"collections": collections}, f, indent=1, ensure_ascii=False)
