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

out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "StarStableTracker", "catalog.json")
with open(out, "w") as f:
    json.dump({"collections": collections}, f, indent=1, ensure_ascii=False)
