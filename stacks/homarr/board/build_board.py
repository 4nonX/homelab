"""Rebuild the homarr board "home": dynamic sections (titled, never collapsed), compact row tiles, three layouts.

Not read by the deploy (Komodo only watches compose.yaml). Run from any machine that reaches homarr:

    export HOMARR_KEY=<api key>        # Management > Tools > API; revoke it afterwards
    export HOMARR_URL=https://homarr.example.com
    python build_board.py --dry        # writes board-plan.json, changes nothing
    python build_board.py              # layouts + modules + tiles
    python apply_style.py              # colors, logo, title, board.css

Edit MODULES to move or add tiles; a new tile needs its app to exist in homarr first (Management > Apps) under
exactly that name, and on the board once. Changing a layout's column count makes homarr recalculate every item and
can time out (504); run the script again afterwards, it skips the layout step once the columns match.
board.css targets homarr 1.77 markup; check it after a homarr major update.
"""
import json, math, secrets, string, sys
from hapi import call

DRY = "--dry" in sys.argv
def cid(): return "".join(secrets.choice(string.ascii_lowercase + string.digits) for _ in range(24))

b = call("board.getBoardByName", {"name": "home"})
apps = {a["id"]: a for a in call("app.all")}
name2app = {}
for it in b["items"]:
    if it["kind"] == "app":
        a = apps.get(it["options"]["appId"])
        if a: name2app[a["name"]] = a["id"]

NO_PING = {"Proxmox"}  # resolves to the internal Traefik from inside, which has no route for it
MODULES = [
    ("Media", ["Emby", "Seerr", "Navidrome", "Swing Music", "Stremio", "Audiobookshelf", "Grimmory", "Pinchflat"]),
    ("Media automation", ["Sonarr", "Radarr", "Lidarr", "Prowlarr", "Bazarr", "qBittorrent", "Maintainerr", "ReadMeABook", "Bookkeep"]),
    ("Files", ["Nextcloud", "Immich", "Paperless", "Office", "BentoPDF"]),
    ("Notes", ["Trilium", "Memos", "BookStack"]),
    ("Projects", ["Forgejo", "danvas", "typehaus", "Haven", "Portfolio", "DPlaneOS site"]),
    ("Money and time", ["Sure", "Wallos", "Calendar"]),
    ("Operations", ["Proxmox", "Pangolin", "authentik", "Dockpeek", "NetBox", "SearXNG"]),
]
missing = [n for _, ns in MODULES for n in ns if n not in name2app]
if missing: raise SystemExit(f"apps not found: {missing}")

# layouts: keep ids, change names / columns / breakpoints
L = {l["name"]: l["id"] for l in b["layouts"]}
L = {"large": L.get("large", L.get("desktop")), "medium": L.get("medium", L.get("tablet")), "small": L.get("small", L.get("phone"))}
layouts = [
    {"id": L["large"], "name": "desktop", "columnCount": 24, "breakpoint": 1200},
    {"id": L["medium"], "name": "tablet", "columnCount": 24, "breakpoint": 700},
    {"id": L["small"], "name": "phone", "columnCount": 8, "breakpoint": 0},
]
LID = {l["name"]: l["id"] for l in layouts}

# module placement per layout: (x, y, width, tiles per row, tile width)
def desktop():
    spec = {"Media": (0, 0, 12), "Media automation": (12, 0, 12), "Files": (0, 3, 8), "Notes": (8, 3, 8),
            "Projects": (16, 3, 8), "Money and time": (0, 6, 8), "Operations": (8, 6, 16)}
    return {m: (x, y, w, 4) for m, (x, y, w) in spec.items()}
def stacked(width, tile):
    out, y = {}, 0
    for m, ns in MODULES:
        out[m] = (0, y, width, tile); y += math.ceil(len(ns) / (width // tile))
    return out
PLACE = {"desktop": desktop(), "tablet": stacked(24, 6), "phone": stacked(8, 4)}

empty = next(s for s in b["sections"] if s["kind"] == "empty")
root = {"id": empty["id"], "kind": "empty", "xOffset": 0, "yOffset": 0}
sections, items = [root], []
for m, ns in MODULES:
    sid = cid()
    sec = {"id": sid, "kind": "dynamic", "options": {"title": m, "customCssClasses": ["module"], "borderColor": ""}, "layouts": []}
    tiles = {n: {"id": cid(), "kind": "app", "integrationIds": [],
                 "advancedOptions": {"title": None, "customCssClasses": ["tile"], "borderColor": ""},
                 "options": {"appId": name2app[n], "openInNewTab": False, "pingEnabled": n not in NO_PING, "showTitle": True,
                             "layout": "row", "descriptionDisplayMode": "hidden"}, "layouts": []} for n in ns}
    for lname, place in PLACE.items():
        x, y, w, tw = place[m]; per = w // tw; h = math.ceil(len(ns) / per)
        sec["layouts"].append({"layoutId": LID[lname], "xOffset": x, "yOffset": y, "width": w, "height": h, "parentSectionId": root["id"]})
        for i, n in enumerate(ns):
            tiles[n]["layouts"].append({"layoutId": LID[lname], "xOffset": (i % per) * tw, "yOffset": i // per,
                                        "width": tw, "height": 1, "sectionId": sid})
    sections.append(sec); items += tiles.values()

print(f"{len(sections)-1} modules, {len(items)} tiles, layouts {[l['name'] for l in layouts]}")
if DRY: json.dump({"sections": sections, "items": items}, open("board-plan.json", "w"), indent=1); sys.exit()
if sorted((l["id"],l["columnCount"]) for l in b["layouts"]) != sorted((l["id"],l["columnCount"]) for l in layouts):
    call("board.saveLayouts", {"id": b["id"], "layouts": layouts}, mutation=True)
call("board.saveBoard", {"id": b["id"], "sections": sections, "items": items}, mutation=True)
after = call("board.getBoardByName", {"name": "home"})
print("saved:", [(s["kind"], (s.get("options") or {}).get("title")) for s in after["sections"]], len(after["items"]), "items")
