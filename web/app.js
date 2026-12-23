"use strict";

const LS_COLLECTED = "ssb.collected";
const LS_THEME = "ssb.theme";
const DB_NAME = "ssb", DB_STORE = "kv";

const EMOJI = {
  fallen_stars: "⭐️", spiders: "🕷️", miniature_donkeys: "🫏", toy_postcards: "📮", "ssodb-horses": "🐎", "ssodb-horses-magic": "✨",
  "ssodb-equipment": "🏇", "ssodb-clothes": "👚", "ssodb-clothes-helmet": "⛑️", "ssodb-clothes-tops": "👕",
  "ssodb-clothes-gloves": "🧤", "ssodb-clothes-pants": "👖", "ssodb-clothes-shoes": "👢",
  "ssodb-accessories": "🕶️", "ssodb-pets": "🐶", "ssodb-hairstyles": "💇", "ssodb-makeup": "💄", "ssodb-bags": "🎒", "ssodb-decorations": "🏡",
};
const emoji = id => EMOJI[id] || "🐎";

const $app = document.getElementById("app");
const $file = document.getElementById("file");

let collections = [];
let collected = new Set(JSON.parse(localStorage.getItem(LS_COLLECTED) || "[]"));
let horses = [];
let ui = { filter: "all", search: "" };

// ---------- storage ----------
function saveCollected() { localStorage.setItem(LS_COLLECTED, JSON.stringify([...collected])); }

function idb() {
  return new Promise((res, rej) => {
    const r = indexedDB.open(DB_NAME, 1);
    r.onupgradeneeded = () => r.result.createObjectStore(DB_STORE);
    r.onsuccess = () => res(r.result);
    r.onerror = () => rej(r.error);
  });
}
async function idbGet(key) {
  const db = await idb();
  return new Promise((res, rej) => {
    const q = db.transaction(DB_STORE).objectStore(DB_STORE).get(key);
    q.onsuccess = () => res(q.result); q.onerror = () => rej(q.error);
  });
}
async function idbSet(key, value) {
  const db = await idb();
  return new Promise((res, rej) => {
    const tx = db.transaction(DB_STORE, "readwrite");
    value === undefined ? tx.objectStore(DB_STORE).delete(key) : tx.objectStore(DB_STORE).put(value, key);
    tx.oncomplete = res; tx.onerror = () => rej(tx.error);
  });
}
if (navigator.storage && navigator.storage.persist) navigator.storage.persist();

// ---------- data ----------
function prep(c) {
  c.subs = c.subcollections || [];
  c.subs.forEach(prep);
  c.items = c.items || [];
  c.all = c.items.concat(...c.subs.map(s => s.all));
  return c;
}
function findCollection(path) {
  let list = collections, found = null;
  for (const id of path) {
    found = list.find(c => c.id === id);
    if (!found) return null;
    list = found.subs;
  }
  return found;
}
const count = c => c.all.filter(i => collected.has(i.id)).length;

async function loadData() {
  const base = await (await fetch("catalog.json")).json();
  let list = base.collections;
  const bundled = await fetch("ssodb_catalog.json").then(r => r.ok ? r.json() : null).catch(() => null);
  if (bundled) list = list.concat(bundled.collections);
  const extra = await idbGet("extraCatalog").catch(() => null);
  if (extra && !bundled) list = list.concat(extra.collections);
  list = list.filter(c => c.id === "ssodb-horses").concat(list.filter(c => c.id !== "ssodb-horses"));
  collections = list.map(prep);
}

async function loadHorses() { horses = (await idbGet("horses").catch(() => null)) || []; }
const saveHorses = () => idbSet("horses", horses).catch(() => toast("Couldn't save — storage may be full"));
// Breeds offered for passports: the Star Stable Database horse breed list, without magic horses.
const BREEDS = ["Akhal-Teke", "American Paint Horse", "American Quarter Horse", "American Saddlebred", "Andalusian", "Appaloosa", "Arabian", "Arabian Thoroughbred", "Ardennes", "Belgian Warmblood", "Black Forest Horse", "Brabant", "Chincoteague Pony", "Clydesdale", "Connemara", "Criollo", "Curly Horse", "Danish Warmblood", "Dartmoor Pony", "Dutch Warmblood", "English Thoroughbred", "Finnhorse", "Friesian Horse", "Friesian Sport Horse", "Galaxy", "Gotland Pony", "Haflinger", "Hanoverian", "Icelandic Horse", "Irish Cob", "Jorvegian Fjord Horse", "Jorvegian Quarter Horse", "Jorvik Andalusian", "Jorvik Connemara", "Jorvik Friesian", "Jorvik Mountain Horse", "Jorvik Pony", "Jorvik Starter Pony", "Jorvik Warmblood", "Jorvik Wild Horse", "Knabstrupper", "Lipizzaner", "Lusitano", "Marwari", "Morab", "Morgan", "Mule", "Mustang", "Noriker", "North Swedish Horse", "North Swedish Rune Runner", "Norwegian Fjord Horse", "Oldenburg", "Paso Fino", "Percheron", "Pintabian", "Selle Français", "Shire", "Soul Steed", "Spirit", "Super Shire", "Swedish Warmblood", "Tennessee Walker", "Trakehner", "Welsh Pony", "Westphalian"];
const DISCIPLINES = ["All rounder", "Happy hacker", "Retired", "Broodmare", "Stud", "Show jumper", "Hunter", "Eventer", "Dressage", "Point to point", "Lessons"];
const STATS = ["Jump", "Stamina", "Agility", "Temperament", "Bravery", "Intelligence"];
const breedName = h => h.breed || catalogBreedName(h.breedId) || "";
// Early passports stored an id like "breed-akhal-teke".
function catalogBreedName(id) {
  if (!id) return "";
  const slug = s => "breed-" + s.toLowerCase().replace(/[^a-z0-9]+/g, "-");
  return BREEDS.find(b => slug(b) === id) || id.replace(/^breed-/, "").replace(/-/g, " ");
}

async function resizePhoto(file, max = 720) {
  const bmp = await createImageBitmap(file);
  const k = Math.min(1, max / Math.max(bmp.width, bmp.height));
  const cv = el("canvas", { width: Math.round(bmp.width * k), height: Math.round(bmp.height * k) });
  cv.getContext("2d").drawImage(bmp, 0, 0, cv.width, cv.height);
  return cv.toDataURL("image/jpeg", 0.85);
}

// ---------- helpers ----------
function el(tag, props = {}, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(props)) {
    if (k === "class") e.className = v;
    else if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else if (v === true) e.setAttribute(k, "");
    else if (v !== false && v != null) e.setAttribute(k, v);
  }
  for (const k of kids.flat()) if (k != null) e.append(k);
  return e;
}
const bar = (v, t) => el("div", { class: "bar-track", role: "progressbar", "aria-valuemin": 0, "aria-valuemax": t, "aria-valuenow": v },
  el("div", { class: "bar-fill", style: `width:${t ? (100 * v / t) : 0}%` }));

function toast(msg) {
  const t = el("div", { class: "toast", role: "status" }, msg);
  document.body.append(t);
  setTimeout(() => t.remove(), 4000);
}
function confetti() {
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  const bits = ["⭐️", "🐴", "🏆", "✨", "🌟"];
  for (let i = 0; i < 40; i++) {
    const c = el("div", { class: "confetti", style: `left:${Math.random() * 100}vw;animation-duration:${2 + Math.random() * 2}s;animation-delay:${Math.random()}s` }, bits[i % bits.length]);
    document.body.append(c);
    setTimeout(() => c.remove(), 5500);
  }
}
function applyTheme() {
  const t = localStorage.getItem(LS_THEME) || "system";
  if (t === "system") document.documentElement.removeAttribute("data-theme");
  else document.documentElement.dataset.theme = t;
}

// ---------- views ----------
function card(c, path) {
  const have = count(c), total = c.all.length, done = total > 0 && have === total;
  return el("a", { class: "card", href: "#/" + path.join("/") },
    el("div", { class: "emoji", "aria-hidden": "true" }, emoji(c.id)),
    el("div", { class: "body" },
      el("div", { class: "top" }, el("span", {}, c.title), el("span", {}, done ? "Complete 🏆" : `${have}/${total}`)),
      bar(have, total)),
    el("span", { class: "chev", "aria-hidden": "true" }, "›"));
}

function horsesCard() {
  return el("a", { class: "card", href: "#/horses" },
    el("div", { class: "emoji", "aria-hidden": "true" }, "🐴"),
    el("div", { class: "body" }, el("div", { class: "top" }, el("span", {}, "My Horses"), el("span", {}, String(horses.length))),
      el("small", { class: "muted" }, "Passports for the horses you own")),
    el("span", { class: "chev", "aria-hidden": "true" }, "›"));
}

function thumb(h, cls = "") {
  return h.photo ? el("img", { class: "thumb " + cls, src: h.photo, alt: "" }) : el("div", { class: "thumb ph " + cls, "aria-hidden": "true" }, "🐴");
}

function horsesView() {
  const sel = el("select", { "aria-label": "Add a horse by breed", onchange: () => {
    if (!sel.value) return;
    const h = { id: "h" + Date.now().toString(36) + Math.random().toString(36).slice(2, 6), breed: sel.value, name: "", nickname: "", coat: "", sex: "", age: "", disciplines: [], stats: {}, ribbons: [], gallery: [], notes: "", photo: null, added: Date.now() };
    horses.push(h); saveHorses(); location.hash = "#/horses/" + h.id;
  } }, el("option", { value: "" }, "＋ Add a horse — choose breed…"), BREEDS.map(b => el("option", { value: b }, b)));
  return el("main", {},
    el("header", { class: "bar sub" },
      el("a", { class: "icon-btn", href: "#/", "aria-label": "Back", style: "display:grid;place-items:center;text-decoration:none" }, "‹"),
      el("h1", {}, "My Horses"), el("span", { style: "width:44px" })),
    el("div", { class: "addhorse" }, sel),
    horses.length ? horses.map(h => {
      return el("a", { class: "card", href: "#/horses/" + h.id },
        thumb(h),
        el("div", { class: "body" }, el("div", { class: "top" }, el("span", {}, h.name || "Unnamed horse")),
          h.nickname ? el("small", { class: "muted" }, `\u2018${h.nickname}\u2019`) : null,
          el("small", { class: "muted" }, breedName(h))),
        el("span", { class: "chev", "aria-hidden": "true" }, "›"));
    }) : el("div", { class: "empty" }, el("b", {}, "No horses yet"), "Pick a breed above to add your first horse."));
}

function passportView(h) {
  const save = () => saveHorses();
  const file = el("input", { type: "file", accept: "image/*", hidden: true, onchange: async () => {
    const f = file.files[0]; if (!f) return;
    try { h.photo = await resizePhoto(f); save(); route(); } catch { alert("Couldn't read that image."); }
  } });
  const name = el("input", { class: "pp-name", value: h.name, placeholder: "Barn name", "aria-label": "Barn name", autocomplete: "off",
    oninput: () => { h.name = name.value; save(); } });
  const nick = el("input", { class: "pp-nick", value: h.nickname, placeholder: "call name", "aria-label": "Call name", autocomplete: "off", size: Math.max(8, h.nickname.length + 1),
    oninput: () => { h.nickname = nick.value; nick.size = Math.max(8, nick.value.length + 1); save(); } });
  const cur = breedName(h);
  if (!h.breed && cur) h.breed = cur;
  const breed = el("select", { "aria-label": "Breed", onchange: () => { h.breed = breed.value; save(); } },
    (BREEDS.includes(cur) ? BREEDS : [cur, ...BREEDS]).map(b => el("option", { value: b, selected: b === cur }, b)));
  h.disciplines ||= []; h.stats ||= {}; h.ribbons ||= []; h.gallery ||= [];
  const coatNames = () => (collections.find(c => c.id === "ssodb-horses")?.subs.find(c => c.id === "ssodb-horses-breeds")?.all || []).filter(i => i.group === h.breed);
  const fillCoat = () => {
    const opts = coatNames();
    const missing = h.coat && !opts.some(o => o.id === h.coat);
    coat.replaceChildren(el("option", { value: "" }, "Choose coat…"),
      ...(missing ? [el("option", { value: h.coat, selected: true }, "Other (no longer listed)")] : []),
      ...opts.map(o => el("option", { value: o.id, selected: o.id === h.coat }, o.name)));
    coatField.hidden = !opts.length && !missing;
  };
  const coat = el("select", { "aria-label": "Coat", onchange: () => { h.coat = coat.value; save(); } });
  const coatField = el("label", { class: "field" }, el("span", {}, "Coat"), coat);
  breed.addEventListener("change", () => { h.coat = ""; fillCoat(); save(); });
  fillCoat();
  const choice = (label, key, opts) => el("fieldset", { class: "field" }, el("legend", {}, label),
    el("div", { class: "seg wrap" }, opts.map(o => el("button", { type: "button", "aria-pressed": String(h[key] === o), onclick: e => {
      h[key] = h[key] === o ? "" : o; save();
      e.currentTarget.parentNode.querySelectorAll("button").forEach(b => b.setAttribute("aria-pressed", String(b.textContent === h[key])));
    } }, o))));
  const disc = el("fieldset", { class: "field" }, el("legend", {}, "Discipline(s)"),
    el("div", { class: "chips" }, DISCIPLINES.map(d => el("button", { type: "button", class: "chip", "aria-pressed": String(h.disciplines.includes(d)), onclick: e => {
      h.disciplines = h.disciplines.includes(d) ? h.disciplines.filter(x => x !== d) : [...h.disciplines, d]; save();
      e.currentTarget.setAttribute("aria-pressed", String(h.disciplines.includes(d)));
    } }, d))));
  const stats = el("fieldset", { class: "field" }, el("legend", {}, "Stats (1–100)"),
    el("div", { class: "stats" }, STATS.map(st => el("label", {}, el("span", {}, st),
      el("input", { type: "number", inputmode: "numeric", min: 1, max: 100, value: h.stats[st] ?? "", oninput: e => {
        const v = Math.min(100, Math.max(1, Math.round(+e.target.value)));
        if (e.target.value === "" || isNaN(v)) delete h.stats[st]; else h.stats[st] = v;
        save();
      } })))));
  const ribbonList = el("ul", { class: "ribbons" });
  const drawRibbons = () => ribbonList.replaceChildren(...h.ribbons.map((r, i) => el("li", {}, el("span", {}, "🎀 " + r),
    el("button", { type: "button", class: "link", "aria-label": "Remove ribbon " + r, onclick: () => { h.ribbons.splice(i, 1); save(); drawRibbons(); } }, "✕"))));
  const ribbonIn = el("input", { type: "text", placeholder: "Add a ribbon, e.g. 1st – Jumping Show", "aria-label": "New ribbon", autocomplete: "off",
    onkeydown: e => { if (e.key === "Enter") { e.preventDefault(); addRibbon(); } } });
  const addRibbon = () => { const v = ribbonIn.value.trim(); if (!v) return; h.ribbons.push(v); ribbonIn.value = ""; save(); drawRibbons(); };
  drawRibbons();
  const galFile = el("input", { type: "file", accept: "image/*", multiple: true, hidden: true, onchange: async () => {
    try { for (const f of galFile.files) h.gallery.push(await resizePhoto(f, 1024)); await save(); route(); } catch { alert("Couldn't read that image."); }
  } });
  const gallery = el("div", { class: "gallery" },
    h.gallery.map((src, i) => el("div", { class: "gitem" }, el("img", { src, alt: `Gallery photo ${i + 1}` }),
      el("button", { type: "button", "aria-label": `Remove gallery photo ${i + 1}`, onclick: () => { h.gallery.splice(i, 1); save(); route(); } }, "✕"))),
    el("button", { type: "button", class: "gadd", onclick: () => galFile.click() }, "＋", el("small", {}, "Add photos")), galFile);
  const notes = el("textarea", { rows: 3, placeholder: "Anything else about this horse", "aria-label": "Notes", oninput: () => { h.notes = notes.value; save(); } }, h.notes || "");
  return el("main", {},
    el("header", { class: "bar sub" },
      el("a", { class: "icon-btn", href: "#/horses", "aria-label": "Back", style: "display:grid;place-items:center;text-decoration:none" }, "‹"),
      el("h1", {}, "Passport"), el("span", { style: "width:44px" })),
    el("section", { class: "passport" },
      el("button", { class: "photo", "aria-label": h.photo ? "Change photo" : "Add photo", onclick: () => file.click() },
        h.photo ? el("img", { src: h.photo, alt: "Photo of " + (h.name || "your horse") }) : el("span", {}, "📷", el("small", {}, "Add photo"))),
      file,
      h.photo ? el("button", { class: "link", onclick: () => { h.photo = null; save(); route(); } }, "Remove photo") : null,
      name,
      el("div", { class: "nickwrap" }, el("span", { "aria-hidden": "true" }, "\u2018"), nick, el("span", { "aria-hidden": "true" }, "\u2019")),
      el("label", { class: "field" }, el("span", {}, "Breed"), breed),
      coatField,
      choice("Sex", "sex", ["Mare", "Stallion", "Gelding"]),
      choice("Age", "age", ["Youngster", "Adult", "Senior"]),
      disc, stats,
      el("fieldset", { class: "field" }, el("legend", {}, "Ribbons"), ribbonList,
        el("div", { class: "addrow" }, ribbonIn, el("button", { type: "button", class: "btn-add", onclick: addRibbon }, "Add"))),
      el("fieldset", { class: "field" }, el("legend", {}, "Gallery"), gallery),
      el("label", { class: "field" }, el("span", {}, "Notes"), notes),
      el("button", { class: "danger", onclick: () => {
        if (!confirm(`Remove ${h.name || "this horse"}? This can't be undone.`)) return;
        horses = horses.filter(x => x !== h); save(); location.hash = "#/horses";
      } }, "Remove horse")));
}

function homeView() {
  const total = collections.reduce((n, c) => n + c.all.length, 0);
  const have = collections.reduce((n, c) => n + count(c), 0);
  return el("main", {},
    el("header", { class: "bar" }, el("h1", {}, "Stable Book"),
      el("button", { class: "icon-btn", "aria-label": "Settings", onclick: openMenu }, "⚙️")),
    el("section", { class: "hero" },
      el("div", { class: "horse", "aria-hidden": "true" }, "🐎"),
      el("h2", {}, `${have.toLocaleString()} of ${total.toLocaleString()} found`),
      bar(have, total),
      el("p", {}, have === total && total ? "Every item found! 🏆" : "Keep riding around Jorvik!")),
    horsesCard(),
    collections.map(c => card(c, [c.id])),
    el("p", { class: "foot" }, "Catalogue data from the ",
      el("a", { href: "https://starstable.fandom.com" }, "Star Stable Wiki"), ". Unofficial fan project."));
}

function subView(c, path) {
  return el("main", {},
    el("header", { class: "bar sub" },
      el("a", { class: "icon-btn", href: "#/" + path.slice(0, -1).join("/"), "aria-label": "Back", style: "display:grid;place-items:center;text-decoration:none" }, "‹"),
      el("h1", {}, c.title), el("span", { style: "width:44px" })),
    c.subs.map(s => card(s, [...path, s.id])));
}

function matches(item, owned) {
  if (ui.filter === "missing" && owned) return false;
  if (ui.filter === "have" && !owned) return false;
  const q = ui.search.trim().toLowerCase();
  return !q || (item.name + " " + item.group + " " + item.note).toLowerCase().includes(q);
}

function listView(c, path) {
  const wasComplete = () => c.items.length > 0 && count(c) === c.items.length;
  const body = el("div", {});
  const summary = el("div", { class: "summary" });
  const progress = el("div", {});
  const segs = el("div", { class: "seg", role: "group", "aria-label": "Filter" });
  const search = el("input", { type: "search", placeholder: "Search", "aria-label": "Search", value: ui.search });

  const groups = [];
  for (const it of c.items) {
    let g = groups.find(x => x.name === it.group);
    if (!g) groups.push(g = { name: it.group, items: [] });
    g.items.push(it);
  }

  function refreshTop() {
    const have = count(c);
    summary.textContent = `${have} of ${c.items.length} collected`;
    progress.replaceChildren(bar(have, c.items.length));
    segs.replaceChildren(...[["all", "All"], ["missing", "Missing"], ["have", "Have"]].map(([k, label]) =>
      el("button", { "aria-pressed": String(ui.filter === k), onclick: () => { ui.filter = k; refreshTop(); renderRows(); } }, label)));
  }

  function renderRows() {
    body.replaceChildren();
    let any = false;
    for (const g of groups) {
      const rows = g.items.filter(i => matches(i, collected.has(i.id)));
      if (!rows.length) continue;
      any = true;
      const have = g.items.filter(i => collected.has(i.id)).length;
      body.append(el("h3", { class: "group" }, `${g.name} · ${have}/${g.items.length}`));
      const wrap = el("div", {});
      for (const it of rows) wrap.append(rowEl(it));
      body.append(wrap);
    }
    if (!any) {
      const [title, text] = ui.search ? ["No results", `Nothing matches “${ui.search}”.`]
        : ui.filter === "missing" ? ["All collected! 🏆", "Nothing left to find here."]
        : ["Nothing collected yet", "Tap an item in All to mark it as collected."];
      body.append(el("div", { class: "empty" }, el("b", {}, title), text));
    }
  }

  function rowEl(it) {
    const owned = collected.has(it.id);
    return el("button", {
      class: "row", "aria-pressed": String(owned),
      onclick: event => {
        const before = wasComplete();
        collected.has(it.id) ? collected.delete(it.id) : collected.add(it.id);
        saveCollected();
        refreshTop();
        if (ui.filter === "all" && !ui.search) {
          // update in place so scroll position and focus are preserved
          const b = event.currentTarget, on = collected.has(it.id);
          b.setAttribute("aria-pressed", String(on));
          b.querySelector(".mark").textContent = on ? "★" : "○";
        } else renderRows();
        if (!before && wasComplete()) { confetti(); toast(`🏆 ${c.title} complete!`); }
      },
    }, el("span", { class: "mark", "aria-hidden": "true" }, owned ? "★" : "○"),
      el("span", {}, it.name, it.note ? el("small", {}, it.note) : null));
  }

  search.addEventListener("input", () => { ui.search = search.value; renderRows(); });
  refreshTop(); renderRows();
  return el("main", {},
    el("header", { class: "bar sub" },
      el("a", { class: "icon-btn", href: "#/" + path.slice(0, -1).join("/"), "aria-label": "Back", style: "display:grid;place-items:center;text-decoration:none" }, "‹"),
      el("h1", {}, c.title), el("span", { style: "width:44px" })),
    el("div", { class: "controls" }, summary, progress, segs, search),
    body);
}

// ---------- menu / backup ----------
function closeMenu() { document.querySelector(".menu")?.remove(); }
function openMenu() {
  const theme = localStorage.getItem(LS_THEME) || "system";
  const themeBtn = (k, l) => el("button", { class: "btn", "aria-pressed": String(theme === k), onclick: () => { localStorage.setItem(LS_THEME, k); applyTheme(); closeMenu(); } }, (theme === k ? "✓ " : "") + l);
  const sheet = el("div", { class: "sheet", role: "dialog", "aria-label": "Settings" },
    el("h4", {}, "Appearance"), themeBtn("system", "System"), themeBtn("light", "Light"), themeBtn("dark", "Dark"),
    el("h4", {}, "Progress"),
    el("button", { class: "btn", onclick: exportBackup }, "Export progress"),
    el("button", { class: "btn", onclick: () => pick("backup") }, "Import progress"),
    el("h4", {}, "Extra catalogue (this browser only)"),
    el("button", { class: "btn", onclick: () => pick("catalog") }, "Load extra catalogue file…"),
    el("button", { class: "btn", onclick: removeExtra }, "Remove extra catalogue"),
    el("button", { class: "btn", onclick: closeMenu }, "Close"));
  const m = el("div", { class: "menu", onclick: e => { if (e.target === m) closeMenu(); } }, sheet);
  document.body.append(m);
}

// Same file format as the iOS/macOS apps, so progress can move between them.
function exportBackup() {
  const data = { version: 1, exportedAt: new Date().toISOString(), collected: [...collected].sort(), horses };
  const a = el("a", { href: URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: "application/json" })), download: `StarStableTracker-${data.exportedAt.slice(0, 10)}.json` });
  document.body.append(a); a.click(); a.remove();
  closeMenu();
}
let pickMode = null;
function pick(mode) { pickMode = mode; $file.value = ""; $file.click(); }
$file.addEventListener("change", async () => {
  const f = $file.files[0]; if (!f) return;
  closeMenu();
  try {
    const json = JSON.parse(await f.text());
    if (pickMode === "backup") {
      if (!Array.isArray(json.collected)) throw new Error("That file isn't a Star Stable Tracker backup.");
      if (json.version > 1) throw new Error("That backup was made by a newer version of the app.");
      const known = new Set(collections.flatMap(c => c.all.map(i => i.id)));
      const before = collected.size;
      json.collected.filter(id => known.has(id)).forEach(id => collected.add(id));
      saveCollected();
      let addedHorses = 0;
      if (Array.isArray(json.horses)) for (const h of json.horses) if (h && h.id && !horses.some(x => x.id === h.id)) { horses.push(h); addedHorses++; }
      if (addedHorses) await saveHorses();
      toast(`Imported ${collected.size - before} new items` + (addedHorses ? ` and ${addedHorses} horses` : ""));
    } else {
      if (!Array.isArray(json.collections)) throw new Error("That isn't a catalogue file.");
      await idbSet("extraCatalog", json);
      await loadData();
      toast("Extra catalogue loaded");
    }
    route();
  } catch (e) { alert(e.message || "Couldn't read that file."); }
});
async function removeExtra() {
  closeMenu();
  await idbSet("extraCatalog", undefined);
  await loadData(); route();
}

// ---------- routing ----------
function route() {
  const path = location.hash.replace(/^#\/?/, "").split("/").filter(Boolean);
  const c = path.length && path[0] !== "horses" ? findCollection(path) : null;
  let view;
  if (path[0] === "horses") {
    const h = path[1] && horses.find(x => x.id === path[1]);
    view = h ? passportView(h) : horsesView();
    document.title = "My Horses · Stable Book";
    $app.replaceChildren(view); scrollTo(0, 0); return;
  }
  if (!path.length || !c) view = homeView();
  else if (c.subs.length) view = subView(c, path);
  else view = listView(c, path);
  $app.replaceChildren(view);
  document.title = c ? `${c.title} · Stable Book` : "Stable Book";
  scrollTo(0, 0);
}
addEventListener("hashchange", () => { ui = { filter: "all", search: "" }; route(); });

(async function init() {
  applyTheme();
  try { await loadData(); await loadHorses(); } catch { $app.textContent = "Couldn't load the catalogue."; }
  route();
  setTimeout(() => document.getElementById("splash").classList.add("hide"), 2200);
  setTimeout(() => document.getElementById("splash").remove(), 2800);
  if ("serviceWorker" in navigator) navigator.serviceWorker.register("sw.js").catch(() => {});
})();
