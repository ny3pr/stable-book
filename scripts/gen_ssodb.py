"""Builds StarStableTracker/ssodb_catalog.json from the Star Stable Database (ssodb.bplaced.net).

Usage:
    python3 scripts/gen_ssodb.py [--cache DIR] [output.json]

With --cache, raw downloads are stored in / reused from DIR so the site is only hit once.
"""
import argparse, html, json, os, re, sys, time, urllib.request

BASE = "https://ssodb.bplaced.net/db/en"
UA = "StarStableTracker/1.0"
TOKENS = ["Shillings", "Spring Tokens", "Summer Tokens", "Autumn Tokens", "Winter Tokens", "Light"]
COLORS = ["black", "gray", "white", "brown", "red", "orange", "yellow/gold", "green",
          "turquoise", "blue", "purple/violet", "pink/rose"]

# name -> (collection title, column layout, stat labels)
EQUIP = dict(type=1, sub=2, title=3, desc=4, color=5, cur=6, js=7, sc=8, lvl=9, rep=10, site=15, shop=16,
             stats=[11, 12, 13, 14])
SECTIONS = {
    "equipment": ("Tack & Equipment", EQUIP, ["Speed", "Strength", "Agility", "Discipline"]),
    "clothes": ("Clothes", EQUIP, ["Ride", "Jump", "Command", "Care"]),
    "accessories": ("Accessories", dict(type=1, title=2, desc=3, color=4, cur=6, js=7, sc=8, lvl=9, rep=10,
                                         site=11, shop=12), []),
    "pets": ("Pets", dict(type=1, title=2, desc=3, color=4, cur=5, js=6, sc=7, rep=8, site=9, shop=10), []),
    "bags": ("Bags", dict(type=1, title=2, desc=3, color=4, cur=5, js=6, sc=7, lvl=8, rep=9, site=10, shop=11), []),
    "decorations": ("Horse Decorations", dict(type=1, title=2, desc=3, color=4, cur=5, js=6, sc=7, lvl=8, rep=9,
                                                site=10, shop=11), []),
}


def fetch(section, cache):
    path = os.path.join(cache, section + ".json") if cache else None
    if path and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    # The server only serves data to requests that come from its own pages.
    req = urllib.request.Request(
        f"{BASE}/data/db-en.{section}.json",
        headers={"User-Agent": UA, "Referer": f"{BASE}/{section}.html", "X-Requested-With": "XMLHttpRequest"},
    )
    with urllib.request.urlopen(req, timeout=60) as r:
        raw = r.read()
    data = json.loads(raw)
    if path:
        os.makedirs(cache, exist_ok=True)
        with open(path, "wb") as f:
            f.write(raw)
    time.sleep(2)
    return data


def get(row, layout, key, default=0):
    i = layout.get(key)
    return row[i] if i is not None and i < len(row) else default


def build(section, data):
    title, layout, stat_labels = SECTIONS[section]
    meta = data["aoSSO"]
    types = meta.get("aTypes", {})
    sites, shops, fract = meta.get("aSites", {}), meta.get("aShops", {}), meta.get("aFract", {})
    subtypes = meta.get("aSubTypes")
    base_type = min(int(k) for k in types) if types else 0

    items = []
    for row in data["aaData"]:
        name = html.unescape(str(get(row, layout, "title", ""))).strip()
        if not name:
            continue
        site, shop = str(get(row, layout, "site")), str(get(row, layout, "shop"))
        site_name = sites.get(site, "Unknown")
        where = site_name if int(site or 0) >= 98 else f"{site_name} / {shops.get(shop, 'Unknown')}"

        kind = types.get(str(get(row, layout, "type")), "")
        sub = ""
        if subtypes and "sub" in layout:
            ti, si = int(get(row, layout, "type")) - base_type, get(row, layout, "sub")
            if 0 <= ti < len(subtypes) and 0 <= si < len(subtypes[ti]):
                sub = subtypes[ti][si].strip()

        cur, js, sc = get(row, layout, "cur"), get(row, layout, "js"), get(row, layout, "sc")
        lvl, rep = get(row, layout, "lvl"), get(row, layout, "rep")
        price = []
        if js > 0:
            price.append(f"{js:,} {TOKENS[cur] if 0 <= cur < len(TOKENS) else 'Shillings'}")
        elif js < 0:
            price.append(f"sells for {-js:,}")
        if sc > 0:
            price.append(f"{sc:,} Star Coins")
        if not price:
            price.append("not for sale")
        if rep > 0:
            faction = fract.get(str(rep // 100), "a faction")
            price.append(f"reputation {rep % 100} with {faction}")
        elif lvl > 0:
            price.append(f"level {lvl}")

        stats = [f"{label} +{row[i]}" for label, i in zip(stat_labels, layout.get("stats", []))
                 if i < len(row) and row[i]]
        colors = []
        for c in str(get(row, layout, "color", "")).split(","):
            m = re.fullmatch(r"c(\d+)", c.strip())
            if m and 11 <= int(m.group(1)) <= 22:
                colors.append(COLORS[int(m.group(1)) - 11])

        desc = re.sub(r"\s+", " ", html.unescape(str(get(row, layout, "desc", "")))).strip()
        if len(desc) > 160:
            desc = desc[:157].rstrip() + "..."
        lines = [" · ".join(x for x in [kind, sub, ", ".join(colors)] if x),
                 " · ".join(price + stats), desc]
        items.append({
            "id": "ssodb-" + str(row[0]),
            "name": name,
            "group": where,
            "note": "\n".join(l for l in lines if l),
            "_sort": (int(site or 0), int(shop or 0), name.lower()),
            "_typeid": int(get(row, layout, "type") or 0),
            "_kind": kind,
        })
    items.sort(key=lambda i: i.pop("_sort"))
    return {"id": "ssodb-" + section, "title": title, "items": items}


COAT_COLORS = {"f11": "black", "f12": "gray", "f13": "white", "f14": "creamy", "f15": "red brown",
               "f16": "light brown", "f17": "brown", "f18": "dark brown"}
COAT_PATTERNS = {"p21": "pied", "p22": "spotty", "p23": "patterned"}
MAGIC_TYPE = 698
NOT_AVAILABLE_SITE = 98  # "not available anymore" in the database


def horses_collection(data):
    """One item per coat of each breed. Coats that can no longer be bought are left out."""
    meta = data["aoSSO"]
    types, sites, subtypes = meta["aTypes"], meta["aSites"], meta["aSubTypes"]
    coats = {}
    for row in data["aaData"]:
        rid, typ, sub, code, sc, lvl, site = row[0], int(row[1]), int(row[2]), str(row[3]), row[4], row[5], int(row[12])
        key = (typ, sub, code)
        e = coats.setdefault(key, {"sites": [], "sc": sc, "lvl": lvl})
        if site != NOT_AVAILABLE_SITE:
            name = sites.get(str(site), "Unknown")
            if name not in e["sites"]:
                e["sites"].append(name)
    groups = {"Breeds": {}, "Magic Horses": {}}
    for (typ, sub, code), e in coats.items():
        if not e["sites"]:
            continue
        parts = code.split(",")
        colors = " & ".join(COAT_COLORS[p] for p in parts if p in COAT_COLORS)
        pats = ", ".join(COAT_PATTERNS.get(p, p) for p in parts if p.startswith("p"))
        coat = (colors + (" · " + pats if pats else "")).capitalize()
        sub_name = ""
        magic = typ == MAGIC_TYPE
        if magic:
            breed = subtypes[str(MAGIC_TYPE - 600)][sub]
        else:
            breed = types[str(typ)]
            s = subtypes.get(str(typ - 600))
            if sub and isinstance(s, dict):
                sub_name = s.get(str(sub), "")
        label = f"{sub_name} – {coat}" if sub_name else coat
        price = f"{e['sc']:,} Star Coins" if e["sc"] else "not for sale"
        if e["lvl"]:
            price += f" · level {e['lvl']}"
        item = {"id": f"ssodb-horse-{typ}-{sub}-{code.replace(',', '_')}", "name": label,
                "group": breed, "note": f"{price}\n{' / '.join(e['sites'])}"}
        groups["Magic Horses" if magic else "Breeds"].setdefault(breed, []).append(item)
    subs = []
    for title, by_breed in groups.items():
        items = [i for b in sorted(by_breed, key=str.lower) for i in sorted(by_breed[b], key=lambda x: x["name"])]
        subs.append({"id": "ssodb-horses-" + title.split()[0].lower(), "title": title, "items": items})
    return {"id": "ssodb-horses", "title": "Horses", "items": [], "subcollections": subs}


def hair_colors(code):
    out = []
    for c in code.split(","):
        m = re.fullmatch(r"c+(\d\d)(\d?)", c.strip())
        if m and 11 <= int(m.group(1)) <= 22:
            name = COLORS[int(m.group(1)) - 11]
            out.append(name + (f" (shade {m.group(2)})" if m.group(2) else ""))
    return " & ".join(out)


def price_text(js, sc):
    price = []
    if js > 0:
        price.append(f"{js:,} Shillings")
    if sc > 0:
        price.append(f"{sc:,} Star Coins")
    return " · ".join(price) or "not for sale"


def hairstyles_collection(data):
    meta = data["aoSSO"]
    types, sites, shops = meta["aTypes"], meta["aSites"], meta["aShops"]
    items = []
    for rid, typ, col, js, sc, site, shop, *_ in data["aaData"]:
        style = html.unescape(types.get(str(typ), "Hairstyle")).strip()
        style = style[:1].upper() + style[1:]
        where = f"{sites.get(str(site), 'Unknown')} / {shops.get(str(shop), 'Unknown')}"
        items.append({"id": f"ssodb-hair-{rid}", "name": hair_colors(col) or "Default colour", "group": style,
                      "note": f"{price_text(js, sc)}\n{where}"})
    items.sort(key=lambda i: (i["group"].lower(), i["name"]))
    return {"id": "ssodb-hairstyles", "title": "Hairstyles", "items": items}


def makeup_collection(data):
    sites, shops = data["aoSSO"]["aSites"], data["aoSSO"]["aShops"]
    items = []
    for n, row in enumerate(data["aaData"], 1):
        rid, js, sc, notes, site_ids, shop_ids = row[0], row[1], row[2], row[9], row[10], row[11]
        where = " / ".join(sorted({f"{sites.get(str(sid), 'Unknown')} - {shops.get(str(sh), 'Unknown')}"
                                   for sh in shop_ids for sid in [sh // 100]})) or "Unknown"
        label = f"Make-up {rid}" + (f" ({', '.join(notes)})" if notes else "")
        items.append({"id": f"ssodb-makeup-{rid}", "name": label, "group": "Make-up",
                      "note": f"{price_text(js, sc)}\n{where}"})
    return {"id": "ssodb-makeup", "title": "Make-Up", "items": items}


CLOTHES_PLURALS = {"Helmet": "Helmets"}


def strip(items):
    return [{k: v for k, v in i.items() if not k.startswith("_")} for i in items]


def clothes_collection(clothes, accessories):
    """Clothes becomes a parent whose children are each clothing type plus Accessories."""
    kinds = {}
    for item in clothes["items"]:
        kinds.setdefault((item["_typeid"], item["_kind"]), []).append(item)
    children = [
        {"id": "ssodb-clothes-" + re.sub(r"[^a-z0-9]+", "-", kind.lower()),
         "title": CLOTHES_PLURALS.get(kind, kind), "items": strip(items)}
        for (_, kind), items in sorted(kinds.items())
    ]
    children.append({"id": accessories["id"], "title": accessories["title"], "items": strip(accessories["items"])})
    return {"id": clothes["id"], "title": clothes["title"], "items": [], "subcollections": children}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache")
    ap.add_argument("output", nargs="?", default=os.path.join(
        os.path.dirname(os.path.abspath(__file__)), "..", "StarStableTracker", "ssodb_catalog.json"))
    args = ap.parse_args()

    built = {section: build(section, fetch(section, args.cache)) for section in SECTIONS}
    collections = []
    for section, c in built.items():
        if section == "accessories":
            continue  # lives inside Clothes
        if section == "clothes":
            c = clothes_collection(c, built["accessories"])
        else:
            c["items"] = strip(c["items"])
        collections.append(c)

    collections.insert(0, horses_collection(fetch("horses", args.cache)))
    collections.append(hairstyles_collection(fetch("hairstyles", args.cache)))
    collections.append(makeup_collection(fetch("makeup", args.cache)))

    for c in collections:
        subs = c.get("subcollections") or [c]
        print(f"{c['title']}: {sum(len(x['items']) for x in subs)} items"
              + (" (" + ", ".join(f"{x['title']} {len(x['items'])}" for x in subs) + ")" if "subcollections" in c else ""),
              file=sys.stderr)
    with open(args.output, "w", encoding="utf-8") as f:
        json.dump({"collections": collections}, f, ensure_ascii=False, separators=(",", ":"))


if __name__ == "__main__":
    main()
