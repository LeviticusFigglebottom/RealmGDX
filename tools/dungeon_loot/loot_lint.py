#!/usr/bin/env python3
"""loot_lint: the data gate of cloud DB part 3, loot worth the trip (docs/cloud/db/LOOT.md).

Checks data/dungeons/db/loot_rules.json (core bounds) and data/themes/<theme>/dungeons/loot.json (the catalogue of
meant things) against each other and against the rest of the data. No showers of junk: a hoard, a room or a goods
row that could give more than its caps is an error. Rules (each has a planted fault in tests/test_loot_lint.py):

  L01  rules: every cap present; tier arrays hold six tiers; an ordinary boss hoard sits under the ceilings
  L02  a kind of reward room draws no more than room_things (+ secret_draws) and no more goods stacks than the cap
  L03  goods rows: counts within room_goods_count; a dweller's coin times the biggest room multiplier within
       room_cp_max_mult; every good is one of the market's eight or a non-unique data/monsters/loot.json item
  L04  boss hoards: worst-case coin (cp high x the biggest boss_tier_mult) within boss_cp_max, a grand hoard's within
       ceiling_hoard_cp; things within boss_things (grand: ceiling_hoard_things); worst site + grand hoard within
       ceiling_site_cp
  L05  every kind (kinds.json and the kinds part's twelve) has a boss hoard, a unique and a book; every faction of
       kinds.json maps to dwellers that have a goods row
  L06  rows: a name; a value inside its class's tier band at every tier it can come from; a unique has a maker, a
       past and kinds; a tool is grapnel, lantern or key_ring
  L07  gear bases exist (wpn./arm. in data/combat, shd. in data/combat shields, clo. and things in
       game/items/data/items.json, or 'curio'); a set's pieces have distinct bases
  L08  keepsakes: owners are valley_cast.json keys; return, kept and sold lines; reward within keepsake_reward_max
  L09  book_teaches is empty or a species id of data/monsters/species.json (the bosses part's hook)

Usage: python3 -I -B tools/dungeon_loot/loot_lint.py [--root .] [--theme fantasy] [--report out.md]
Exit 0 clean, 1 on errors.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

NEW_KINDS = ["crypt", "dragon_roost", "beast_nest", "insect_hive", "oubliette", "smugglers_cove", "haunted_manor",
             "ice_cavern", "fey_hollow", "cult_shrine", "siege_tunnel", "vault_library"]
MARKET_GOODS = {"grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"}
TOOLS = {"grapnel", "lantern", "key_ring"}
WARDS = {"cut", "pierce", "crush", "all"}
CAP_INTS = ["room_things", "room_goods_stacks", "room_goods_count", "site_uniques", "boss_things", "boss_uniques",
            "boss_cp_max", "boss_goods_stacks", "ceiling_hoard_cp", "ceiling_hoard_things", "ceiling_hoard_uniques",
            "ceiling_goods_count", "ceiling_site_cp", "keepsake_reward_max"]
SECTIONS = [("uniques", "unique"), ("relics", "relic"), ("keepsakes", "keepsake"), ("lore", "lore"),
            ("tools", "tool"), ("charts", "chart"), ("sets", "set"), ("trophies", "trophy"),
            ("history", "history")]


def _load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def _ids(d):
    return sorted(k for k in d if not k.startswith("_"))


def load_docs(root, theme="fantasy"):
    return {
        "rules": _load(os.path.join(root, "data/dungeons/db/loot_rules.json")),
        "cat": _load(os.path.join(root, "data/themes", theme, "dungeons/loot.json")),
        "kinds": _load(os.path.join(root, "data/themes", theme, "dungeons/kinds.json")),
        "loot": _load(os.path.join(root, "data/monsters/loot.json")),
        "species": _load(os.path.join(root, "data/monsters/species.json")),
        "items": _load(os.path.join(root, "game/items/data/items.json")),
        "armour": _load(os.path.join(root, "data/combat/armour_pieces.json")),
        "cast": _load(os.path.join(root, "game/people/data/valley_cast.json")),
        "weapons": _weapon_ids(root),
    }


def _weapon_ids(root):
    ids = set()
    for dirpath, _dirs, files in os.walk(os.path.join(root, "data/combat")):
        for fn in files:
            if not fn.endswith(".json"):
                continue
            try:
                d = _load(os.path.join(dirpath, fn))
            except (OSError, ValueError):
                continue
            _collect_ids(d, ids)
    return ids


def _collect_ids(v, ids):
    if isinstance(v, dict):
        i = v.get("id")
        if isinstance(i, str) and (i.startswith("wpn.") or i.startswith("shd.")):
            ids.add(i)
        for k, x in v.items():
            if isinstance(k, str) and (k.startswith("wpn.") or k.startswith("shd.")):
                ids.add(k)
            _collect_ids(x, ids)
    elif isinstance(v, list):
        for x in v:
            _collect_ids(x, ids)


def lint(docs):
    e = []
    rules, cat = docs["rules"], docs["cat"]
    caps = rules.get("caps", {})
    # L01
    for k in CAP_INTS:
        if not isinstance(caps.get(k), (int, float)) or caps.get(k) < 0:
            e.append(("L01", "caps.%s missing" % k))
    for k in ["room_cp", "site_things", "site_cp"]:
        if not isinstance(caps.get(k), list) or len(caps[k]) != 6:
            e.append(("L01", "caps.%s must hold six tiers" % k))
    if e:
        return e
    if caps["boss_cp_max"] > caps["ceiling_hoard_cp"] or caps["boss_things"] > caps["ceiling_hoard_things"]:
        e.append(("L01", "an ordinary boss hoard passes the ceilings"))
    for t in range(6):
        if caps["site_cp"][t] > caps["ceiling_site_cp"]:
            e.append(("L01", "caps.site_cp tier %d passes ceiling_site_cp" % (t + 1)))
    # L02
    classes = set(rules.get("classes", []))
    rooms = rules.get("rooms", {})
    room_mult = max([float(r.get("cp", 0)) for k, r in rooms.items() if not k.startswith("_")] or [0])
    for rk in _ids(rooms):
        r = rooms[rk]
        if int(r.get("draws", 0)) + int(rules.get("secret_draws", 0)) > caps["room_things"] + 1:
            e.append(("L02", "rooms.%s: %d draws, room_things %d" % (rk, r.get("draws", 0), caps["room_things"])))
        if int(r.get("goods", 0)) > caps["room_goods_stacks"]:
            e.append(("L02", "rooms.%s: %d goods stacks, cap %d" % (rk, r.get("goods", 0), caps["room_goods_stacks"])))
        for c in r.get("things", {}):
            if c != "none" and c not in classes:
                e.append(("L02", "rooms.%s: unknown class %s" % (rk, c)))
    # L03
    loot_items = docs["loot"].get("items", {})
    goods = cat.get("goods", {})
    for dw in _ids(goods):
        g = goods[dw]
        if float(g.get("cp", 1)) * room_mult > float(caps.get("room_cp_max_mult", 2.0)) + 1e-9:
            e.append(("L03", "goods.%s: coin x%.2f passes room_cp_max_mult" % (dw, float(g.get("cp", 1)) * room_mult)))
        for row in g.get("goods", []):
            gid = row.get("id", "")
            lo, hi = row.get("count", [1, 1])
            if hi > caps["room_goods_count"] or lo > hi or lo < 1:
                e.append(("L03", "goods.%s.%s: count %s passes room_goods_count %d" % (dw, gid, [lo, hi], caps["room_goods_count"])))
            if gid not in MARKET_GOODS and (gid not in loot_items or loot_items[gid].get("unique")):
                e.append(("L03", "goods.%s.%s: not a market good nor a non-unique loot item" % (dw, gid)))
    # L04
    bm = max(rules.get("boss_tier_mult", [1.0]))
    bh = cat.get("boss_hoards", {})
    grand_max = 0
    for k in _ids(bh) + (["_default"] if "_default" in bh else []):
        b = bh[k]
        grand = bool(b.get("grand", False))
        lo, hi = b.get("cp", [0, 0])
        if grand:
            grand_max = max(grand_max, hi)
            if hi > caps["ceiling_hoard_cp"]:
                e.append(("L04", "boss_hoards.%s: %d cp passes ceiling_hoard_cp %d" % (k, hi, caps["ceiling_hoard_cp"])))
        elif hi * bm > caps["boss_cp_max"]:
            e.append(("L04", "boss_hoards.%s: up to %d cp passes boss_cp_max %d" % (k, int(hi * bm), caps["boss_cp_max"])))
        th_cap = caps["ceiling_hoard_things"] if grand else caps["boss_things"]
        if int(b.get("things", 0)) > th_cap:
            e.append(("L04", "boss_hoards.%s: %d things, cap %d" % (k, b.get("things", 0), th_cap)))
        dw = b.get("dwellers")
        if dw is not None and dw not in goods:
            e.append(("L04", "boss_hoards.%s: dwellers %s have no goods row" % (k, dw)))
    if max(caps["site_cp"]) + max(grand_max, caps["boss_cp_max"]) > caps["ceiling_site_cp"]:
        e.append(("L04", "the richest site and the biggest hoard pass ceiling_site_cp"))
    # L05
    kinds = sorted(set(_ids(docs["kinds"].get("kinds", {}))) | set(NEW_KINDS))
    uniques = cat.get("uniques", {})
    lore = cat.get("lore", {})
    for kind in kinds:
        if kind not in bh:
            e.append(("L05", "kind %s has no boss hoard" % kind))
        if not any(kind in uniques[u].get("kinds", []) for u in _ids(uniques)):
            e.append(("L05", "kind %s has no unique" % kind))
        if not any(kind in lore[b].get("kinds", []) for b in _ids(lore)):
            e.append(("L05", "kind %s has no book" % kind))
    dwm = cat.get("dwellers", {})
    for f in _ids(docs["kinds"].get("factions", {})):
        if f not in dwm.get("by_faction", {}):
            e.append(("L05", "faction %s has no dwellers" % f))
    for src in ["by_faction", "by_kind"]:
        for k, v in dwm.get(src, {}).items():
            if v not in goods:
                e.append(("L05", "dwellers.%s.%s: %s has no goods row" % (src, k, v)))
    # L06
    bands = rules.get("tier_value_band", {})
    for sec, cls in SECTIONS:
        rows = cat.get(sec, {})
        band = bands.get(cls)
        for rid in _ids(rows):
            r = rows[rid]
            if not r.get("name"):
                e.append(("L06", "%s.%s: no name" % (sec, rid)))
            if isinstance(band, list) and len(band) == 6:
                v = float(r.get("value", 0))
                for t in range(max(1, int(r.get("min_tier", 1))), 7):
                    lo, hi = band[t - 1]
                    if not lo <= v <= hi:
                        e.append(("L06", "%s.%s: value %.2f outside the tier %d band %s" % (sec, rid, v, t, band[t - 1])))
                        break
            else:
                e.append(("L06", "tier_value_band.%s missing" % cls))
    for u in _ids(uniques):
        r = uniques[u]
        if not r.get("maker") or not r.get("past") or not r.get("kinds"):
            e.append(("L06", "uniques.%s: needs a maker, a past and kinds" % u))
    for t in _ids(cat.get("tools", {})):
        if cat["tools"][t].get("tool") not in TOOLS:
            e.append(("L06", "tools.%s: unknown tool %s" % (t, cat["tools"][t].get("tool"))))
    hist = cat.get("history", {})
    for h in _ids(hist):
        line = hist[h].get("past" if h == "h_plain" else "line", "")
        if not line or (h != "h_plain" and ("{victim}" not in line or "{killer}" not in line)):
            e.append(("L06", "history.%s: its line must say whom and by whom" % h))
    if "h_plain" not in hist:
        e.append(("L06", "history.h_plain missing"))
    # L07
    wear = docs["items"].get("wear", {})
    things = docs["items"].get("things", {})
    armour = {p["id"] for p in docs["armour"].get("pieces", [])}
    bases = cat.get("bases", {})

    def base_ok(b):
        if b == "curio":
            return True
        if b.startswith("arm."):
            return b in armour
        if b.startswith("wpn.") or b.startswith("shd."):
            return b in docs["weapons"]
        if b.startswith("clo."):
            return b in wear
        return b in things

    for sec in ["uniques", "tools", "keepsakes", "history"]:
        for rid in _ids(cat.get(sec, {})):
            b = cat[sec][rid].get("base", "")
            if not base_ok(b):
                e.append(("L07", "%s.%s: unknown base %s" % (sec, rid, b)))
    for cls in _ids(bases):
        if not base_ok(bases[cls]):
            e.append(("L07", "bases.%s: unknown base %s" % (cls, bases[cls])))
    for sid in _ids(cat.get("sets", {})):
        s = cat["sets"][sid]
        pcs = s.get("pieces", [])
        if len(pcs) < 2 or len({p.get("base") for p in pcs}) != len(pcs):
            e.append(("L07", "sets.%s: two or more pieces of distinct bases" % sid))
        if s.get("ward") not in WARDS:
            e.append(("L07", "sets.%s: unknown ward %s" % (sid, s.get("ward"))))
        for p in pcs:
            if not base_ok(p.get("base", "")):
                e.append(("L07", "sets.%s.%s: unknown base %s" % (sid, p.get("id"), p.get("base"))))
    # L08
    cast = {p.get("key") for p in docs["cast"].get("people", [])}
    for kid in _ids(cat.get("keepsakes", {})):
        k = cat["keepsakes"][kid]
        if not k.get("owners") or any(o not in cast for o in k.get("owners", [])):
            e.append(("L08", "keepsakes.%s: owners %s not all in valley_cast.json" % (kid, k.get("owners"))))
        for line in ["ask", "return_line", "kept_line", "sold_line"]:
            if not k.get(line):
                e.append(("L08", "keepsakes.%s: no %s" % (kid, line)))
        if int(k.get("reward_cp", 0)) > caps["keepsake_reward_max"]:
            e.append(("L08", "keepsakes.%s: reward %d passes keepsake_reward_max" % (kid, k.get("reward_cp", 0))))
    # L09
    species = docs["species"].get("species", docs["species"])
    for bid in _ids(lore):
        t = lore[bid].get("book_teaches", "")
        if t and t not in species:
            e.append(("L09", "lore.%s: book_teaches %s is not a species" % (bid, t)))
    return e


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
    ap.add_argument("--theme", default="fantasy")
    ap.add_argument("--report", default="")
    a = ap.parse_args(argv)
    errs = lint(load_docs(a.root, a.theme))
    lines = ["# loot_lint", "", "%d errors" % len(errs), ""] + ["- %s %s" % x for x in errs]
    if a.report:
        with open(a.report, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
    for r, m in errs:
        print("%s %s" % (r, m))
    print("loot_lint: %d errors" % len(errs))
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
