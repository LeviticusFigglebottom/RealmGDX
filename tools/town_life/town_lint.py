#!/usr/bin/env python3
"""Town life lint (cloud CT): the business catalogue a town's buildings run on.

Checks the theme's `towns/town_life.json` and every `towns/kinds/<id>.json` it names, with the same finding codes as
`TownCatalog.validate()` in game/world/townlife/town_catalog.gd, plus the lane's coverage rule:

    C01 a kind file's id differs from its file name
    C02 a required key is missing (top or kind)
    C03 a stock row is malformed (id, words, price > 0, qty [lo, hi] with 0 <= lo <= hi)
    C04 an effect key is unknown, or an effect is not a one-key object
    C05 an act is malformed (id and label; chance p in 0..1 with win and lose; does something)
    C06 hours outside 0..24
    C07 a stock row or act id twice in one kind
    C08 a wealth table that is not four rows
    C09 a crisis id (a kind's, or an act's `crises`) not in crisis_order
    C10 fewer than two fun acts
    C11 coverage: fewer working kinds than `--min-kinds` (default 0; the lane's gate asks 30)
    C12 a kind's host type is not a structure type in data/structures/_index.json
    C13 a `law` effect names no deed kind (PeopleEnums.DEED_KINDS), or a `standing` effect names neither a deed kind
        nor a FactionLedger.DEED_ALIASES key

    python3 -I -B tools/town_life/town_lint.py --check [--min-kinds 30]
    python3 -I -B tools/town_life/town_lint.py --check --root tools/town_life/fixtures/C04_effect   (a planted fault)
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
THEME = ROOT / "data" / "themes" / "fantasy" / "towns"
STRUCTURES = ROOT / "data" / "structures" / "_index.json"
SETTLEMENT_RULES = ROOT / "data" / "world" / "settlement_rules.json"

EFFECT_KEYS = {"coin", "good", "eat", "drink", "sleep", "cure", "buff", "friend", "fame", "standing", "law", "rumour",
               "toast", "steal", "till_take", "debt", "tire", "keep", "heal", "handler"}
TOP_REQ = ("kinds_order", "tiers", "words", "friend", "restock", "crisis_order")
KIND_REQ = ("types", "tier_min", "words", "staff", "hours", "stock", "acts", "wealth", "crisis")


def deed_names(root: Path = ROOT) -> tuple[set[str], set[str]]:
    """(deed kinds, standing aliases) read from the game's own lists."""
    kinds: set[str] = set()
    aliases: set[str] = set()
    try:
        t = (root / "game" / "people" / "people_enums.gd").read_text(encoding="utf-8")
        m = re.search(r"const DEED_KINDS[^=]*=\s*\[(.*?)\]", t, re.S)
        if m:
            kinds = set(re.findall(r'&"(\w+)"', m.group(1)))
        t2 = (root / "game" / "progression" / "faction_ledger.gd").read_text(encoding="utf-8")
        m2 = re.search(r"const DEED_ALIASES[^{]*\{(.*?)\n\}", t2, re.S)
        if m2:
            aliases = set(re.findall(r'"(\w+)":', m2.group(1)))
    except OSError:
        pass
    return kinds, aliases


def _effect_list_of(a) -> list:
    out = []
    if isinstance(a, dict):
        out += a.get("effects", []) if isinstance(a.get("effects"), list) else []
        c = a.get("chance")
        if isinstance(c, dict):
            for k in ("win", "lose"):
                out += c.get(k, []) if isinstance(c.get(k), list) else []
    return out


def check_deeds(kinds: dict, deeds: tuple[set[str], set[str]]) -> list[str]:
    dk, al = deeds
    if not dk:
        return []
    out = []
    for kid, k in kinds.items():
        acts = list(k.get("acts", [])) + [k[r] for r in ("thief", "lord", "friend") if isinstance(k.get(r), dict)]
        for a in acts:
            for e in _effect_list_of(a):
                if not isinstance(e, dict) or len(e) != 1:
                    continue
                key, v = next(iter(e.items()))
                if key == "law" and v not in dk:
                    out.append(f"C13 {kid}: act {a.get('id')} law deed {v} is not a deed kind")
                if key == "standing" and v not in dk and v not in al:
                    out.append(f"C13 {kid}: act {a.get('id')} standing deed {v} is not a deed kind or alias")
    return out


def structure_types(path: Path = STRUCTURES) -> set[str]:
    try:
        d = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return set()
    out: set[str] = set()
    for v in d.get("groups", {}).values():
        out.update(v)
    try:   # the settlement planner's own building models (cottage, shop_house, townhouse, ...)
        out.update(json.loads(SETTLEMENT_RULES.read_text(encoding="utf-8")).get("footprints", {}).keys())
    except (OSError, ValueError):
        pass
    return out


def load(root: Path) -> tuple[dict, dict]:
    top = json.loads((root / "town_life.json").read_text(encoding="utf-8"))
    kinds = {}
    for kid in top.get("kinds_order", []):
        p = root / "kinds" / f"{kid}.json"
        if p.exists():
            kinds[kid] = json.loads(p.read_text(encoding="utf-8"))
    return top, kinds


def _check_effects(kid: str, aid: str, lst) -> list[str]:
    if not isinstance(lst, list):
        return [f"C05 {kid}: act {aid} effects are not a list"]
    out = []
    for e in lst:
        if not isinstance(e, dict) or len(e) != 1:
            out.append(f"C04 {kid}: act {aid} has an effect that is not one key")
            continue
        k = next(iter(e))
        if k not in EFFECT_KEYS:
            out.append(f"C04 {kid}: act {aid} uses unknown effect {k}")
    return out


def _check_act(kid: str, a) -> list[str]:
    if not isinstance(a, dict):
        return [f"C05 {kid}: an act is not an object"]
    aid = str(a.get("id", ""))
    out = []
    if not aid or not a.get("label"):
        out.append(f"C05 {kid}: act {aid} has no id or label")
    if "effects" in a:
        out += _check_effects(kid, aid, a["effects"])
    if "chance" in a:
        c = a["chance"]
        p = c.get("p", -1.0) if isinstance(c, dict) else -1.0
        if not isinstance(c, dict) or "win" not in c or "lose" not in c or not (0.0 <= float(p) <= 1.0):
            out.append(f"C05 {kid}: act {aid} chance malformed")
        else:
            out += _check_effects(kid, aid, c["win"]) + _check_effects(kid, aid, c["lose"])
    if "effects" not in a and "chance" not in a and "handler" not in a:
        out.append(f"C05 {kid}: act {aid} does nothing (effects, chance or handler)")
    return out


def _check_stock(kid: str, r) -> list[str]:
    if not isinstance(r, dict):
        return [f"C03 {kid}: a stock row is not an object"]
    out = []
    q = r.get("qty")
    ok = (r.get("id") and r.get("words") and int(r.get("price", 0)) > 0 and isinstance(q, list) and len(q) == 2
          and 0 <= int(q[0]) <= int(q[1]))
    if not ok:
        out.append(f"C03 {kid}: stock {r.get('id', '?')} malformed")
    use = r.get("use", {})
    if isinstance(use, dict):
        for k in use:
            if k not in EFFECT_KEYS:
                out.append(f"C04 {kid}: stock {r.get('id', '?')} uses unknown effect {k}")
    return out


def _check_hours(kid: str, h) -> list[str]:
    if not isinstance(h, dict):
        return [f"C06 {kid}: hours not an object"]
    o, c = int(h.get("open", -1)), int(h.get("close", -1))
    if not (0 <= o <= 24 and 0 <= c <= 24):
        return [f"C06 {kid}: hours {o}..{c} out of 0..24"]
    return []


def validate(top: dict, kinds: dict, min_kinds: int = 0, types: set[str] | None = None, files: dict | None = None) -> list[str]:
    out: list[str] = []
    for k in TOP_REQ:
        if k not in top:
            out.append(f"C02 top: missing {k}")
    crises = top.get("crisis_order", [])
    for kid in top.get("kinds_order", []):
        if kid not in kinds:
            continue
        k = kinds[kid]
        if k.get("id") != kid:
            out.append(f"C01 {kid}: id is {k.get('id')}")
        for req in KIND_REQ:
            if req not in k:
                out.append(f"C02 {kid}: missing {req}")
        rows = list(k.get("stock", []))
        for w in k.get("wealth", []):
            rows += w.get("add", []) if isinstance(w, dict) else []
        for c in k.get("culture", {}).values():
            rows += c.get("add", []) if isinstance(c, dict) else []
        for r in rows:
            out += _check_stock(kid, r)
        seen = set()
        for r in k.get("stock", []):
            sid = "s:" + str(r.get("id", "")) if isinstance(r, dict) else "s:?"
            if sid in seen:
                out.append(f"C07 {kid}: stock {sid[2:]} twice")
            seen.add(sid)
        acts = k.get("acts", [])
        if len(acts) < 2:
            out.append(f"C10 {kid}: {len(acts)} fun acts (at least 2)")
        all_acts = list(acts) + [k[r] for r in ("thief", "lord", "friend") if isinstance(k.get(r), dict)]
        for a in all_acts:
            out += _check_act(kid, a)
            for c in (a.get("crises", []) if isinstance(a, dict) and isinstance(a.get("crises"), list) else []):
                if c not in crises:
                    out.append(f"C09 {kid}: act {a.get('id')} crisis {c} not in crisis_order")
            aid = "a:" + str(a.get("id", "")) if isinstance(a, dict) else "a:?"
            if aid in seen:
                out.append(f"C07 {kid}: act {aid[2:]} twice")
            seen.add(aid)
        out += _check_hours(kid, k.get("hours", {}))
        if len(k.get("wealth", [])) != 4:
            out.append(f"C08 {kid}: wealth has {len(k.get('wealth', []))} rows (4)")
        for cid, cr in k.get("crisis", {}).items():
            if cid not in crises:
                out.append(f"C09 {kid}: crisis {cid} not in crisis_order")
            if isinstance(cr, dict) and "hours" in cr:
                out += _check_hours(kid, cr["hours"])
        if types:
            for t in k.get("types", []):
                if t not in types:
                    out.append(f"C12 {kid}: host type {t} is not a structure type")
    if files is not None:
        for name, fid in files.items():
            if fid != name:
                out.append(f"C01 {name}: id is {fid}")
    if len(kinds) < min_kinds:
        out.append(f"C11 coverage: {len(kinds)} working kinds (at least {min_kinds})")
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--root", default=str(THEME), help="a towns folder (town_life.json + kinds/)")
    ap.add_argument("--min-kinds", type=int, default=0)
    args = ap.parse_args(argv)
    root = Path(args.root)
    top, kinds = load(root)
    files = {}
    for p in sorted((root / "kinds").glob("*.json")):
        files[p.stem] = json.loads(p.read_text(encoding="utf-8")).get("id")
        if p.stem not in top.get("kinds_order", []):
            print(f"C01 {p.stem}: a kind file not named in kinds_order")
            return 1
    found = validate(top, kinds, args.min_kinds, structure_types(), files) + check_deeds(kinds, deed_names())
    for f in found:
        print(f)
    print(f"town_lint: {len(kinds)} kinds, {len(found)} findings")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
