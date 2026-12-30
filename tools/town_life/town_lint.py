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
    C14 an act that says its length in words ("an hour's carrying") without `minutes` or `from_hour`/`until_hour`, or with bad ones
    V01-V03 the traders of market day (visitors/<id>.json, a kind's shape): one file each and enough of them; no name of a
        kind of house; nothing on their shelves that a house sells
    C15 a fun act that can be done all day and pays on average (with a friend's best odds)
    C13 a `law` effect names no deed kind (PeopleEnums.DEED_KINDS), or a `standing` effect names neither a deed kind
        nor a FactionLedger.DEED_ALIASES key

and of `towns/matters.json` (what goes on in a town over days, TownMatter), when the folder has one:

    M01 a matter without its keys (id, name, needs, tell, step, end), or an id twice
    M02 a beat's `at` names fewer than two kinds, or an unknown kind
    M03 not exactly two sides, or the step has no text for a side
    M04 not two or three choices, a choice without an outcome (or an outcome without a choice), an outcome without a
        win and a lose text, or a chance (with any side's share) outside 0..1
    M05 an unknown effect in a choice or an outcome
    M06 a mark without an `about` line, with prices past settings.price_bp_cap, shelves outside 0..1 or an unknown kind
    M07 an unknown need, crisis or kind in `needs`
    M08 an unknown {token} in a text
    M09 fewer than three matters any town can have (a quiet town would run dry or repeat itself)
    M10 a matter about a crisis without `over` (text and about: what is said when the crisis ends first), or `over` on another

and of `towns/own.json` (a business of the player's own, TownOwn), when the folder has one:

    O01 a kind that can be founded is no kind of house, or has no goods in `found.stand`
    O03 fewer than six lines of `days` that fit any day, a line twice, or an unknown `if` (or a trait, markup or crisis not in the file)
    O02 `found.stand` names a prop that is not in data/ai/voxel_props.json, or no counter

and of `towns/blessings.json` (what a prayer gives, TownBlessing), when the folder has one:

    B01 a blessing without a name, its words or hours 1..24
    B02 a blessing that changes nothing, or carries a number (`*_bp`) nothing reads
    B03 an act's `bless`, or a wild shrine's `blessing` / pilgrims' `bless` (data/surfacing), names no blessing

and of `towns/fair.json` (the season's fair, TownFair), when the folder has one:

    F01 a trader without his one rare thing (`rare`: a stock row, one of it, doing something), or one sold anywhere else
    F02 hours out of order, no days' notice, fewer than four seasons' names, or games while the council sits (every fair's evening)
    F03 a mark that is not worth more and surer missed than the one before, or a chance outside 0..1
    F04 a rival who is no resident, or whose habit the arena does not know; fewer rivals than the field
    F05 no entry, a prize that is not bounded (sum 1..60, fame 1..6), or a skill that is no weapon skill
    F06 words: a game, mark, move, habit or wind without its words; a prop that is no model

and of `lands/quarters.json` (what a quarter of a place is made of), when the theme has one: Q01 to Q06, see validate_quarters; Q07: a small village serves every need, see validate_small_place
and of `towns/fronts.json` (signs and counters before the doors, TownFronts), when the folder has one: T01 to T03, see validate_fronts
and of `towns/prides.json` (what a country town is proud of, TownPride), when the folder has one: H01 to H07, see validate_prides
and of `towns/characters.json` (what makes a place unlike the others, PlaceCharacter): U01 to U08, see validate_characters
and of `lands/quarter_names.json` in every theme (QuarterNames): V01 to V04, see validate_quarter_names
and of `towns/board.json` (a country square's notice board, TownBoard), when the folder has one:
    B01 a thing to look for with no name, or found by neither a duty of duties.json nor known kinds
    B02 a crisis of crisis_order with no line; a word the code asks for that is missing
and of `towns/council_hall.json` (the council's chamber, TownCouncilHall), when the folder has one:

    H01 the evening's hours: from_hour < to_hour <= 23, both inside `open`'s end, and the vote's minutes 1..120
    H02 a word wins no vote, more than two, or a mind further off than a lobby may move (FactionLedger.SWAY_MAX, 60)
    H03 a motion the council may bring (faction_hall.json council.motions) without a line of each side, or lines for no motion
    H04 a word the code asks for is missing, or a prompt does not start with `[@interact] `
    H05 fewer than 8 hearers, or more than the floor holds (12)
and of `towns/election.json` (the town's election day, TownElection), when the folder has one:

    E01 the day clashes: with market day or its eve (data/ai/valley_clock.json), or with the council's sitting (faction_hall.json)
    E02 hours out of order (from, crowd, count, until, all before the inns' dusk), or an evening before that is no afternoon
    E03 not two pledges, or one without words, a platform of the sim's or a motion the hall gives an effect to
    E04 people: not a resident, an unknown leaning or one outside -100..100, fewer than two for a pledge, too few or an even
        number of voters
    E05 a plea that is no platform of the sim's, or without its words
    E06 a word the code asks for and the file lacks, or one nothing asks for
    E07 no bound on what one player may do, an offer under the sim's least, a chance outside 0..100, or no easing (to a tenth) where
        the promise is in force already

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

SKILLS = {p.stem for p in (ROOT / "data" / "progression" / "skill_trees").glob("*.json")} - {"rules", "bots"}
EFFECT_KEYS = {"coin", "good", "eat", "drink", "sleep", "cure", "buff", "friend", "fame", "standing", "law", "rumour",
               "toast", "steal", "till_take", "debt", "tire", "keep", "heal", "bless", "handler", "skill"}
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


def check_break_in(top: dict, deeds: tuple[set[str], set[str]] = (set(), set())) -> list[str]:
    """C16: what a barred door leaves a thief: a whole act, by night only, with a cost when it fails, one try a night."""
    b = top.get("break_in")
    if b is None:
        return []
    a = b.get("act", {})
    out = _check_act("break_in", a) + _check_time("break_in", a, False) + check_deeds({"break_in": {"acts": [a]}}, deeds)
    if a.get("open_only", True) or "from_hour" not in a or "minutes" not in a:
        out.append("C16 break_in: the act wants open_only false, a night's hours and its minutes")
    if not any(isinstance(e, dict) and "law" in e for e in a.get("chance", {}).get("lose", [])):
        out.append("C16 break_in: being caught breaks no law")
    held = [e["buff"].get("id") for e in a.get("effects", []) if isinstance(e, dict) and isinstance(e.get("buff"), dict)]
    if not b.get("watched") or b.get("watched") not in held:
        out.append("C16 break_in: `watched` is not a buff the act leaves, so nothing bounds the night")
    for k in b.get("not_at", []):
        if k not in top.get("kinds_order", []):
            out.append(f"C16 break_in: not_at {k} is no kind")
    return out


PENANCE_WORDS = ("row", "row_hint", "open", "serving", "early", "owed", "title", "body", "fact_weight", "alms", "alms_hint", "work", "work_hint", "word",
                 "word_hint", "alms_done", "work_done", "word_set", "word_toast", "lowered", "cleared", "unheard", "say", "warm", "cold")


def validate_penance(d: dict, kinds_order: list) -> list[str]:
    """P01 a house that is no kind; P02 a share outside 0..1, or the word worth less than coin; P03 a word missing; P04 the names of a bad name do not fit its cuts."""
    out = [f"P01 at {k} is no kind" for k in d.get("at", []) if k not in kinds_order] or ([] if d.get("at") else ["P01 nowhere to confess"])
    share = {k: d.get(k, {}).get("share", -1) for k in ("alms", "work", "word")}
    if any(not 0 < v <= 1 for v in share.values()) or not 0 < d.get("word", {}).get("share_cold", 0) <= share["word"]:
        out.append(f"P02 shares {share} are not in 0..1")
    elif not share["alms"] < share["work"] < share["word"]:
        out.append(f"P02 shares {share}: what is easiest must count for least")
    out += [f"P03 no word '{w}'" for w in PENANCE_WORDS if not d.get("words", {}).get(w)]
    cuts = d.get("cuts", [])
    if cuts != sorted(cuts) or len(d.get("weight", [])) != len(cuts) + 1:
        out.append("P04 weight wants one name more than there are cuts, in rising order")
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


def load_visitors(root: Path, top: dict) -> dict:
    """The traders who come on market day (visitors/<id>.json): a kind's shape, but no house of theirs."""
    return {v: json.loads((root / "visitors" / f"{v}.json").read_text(encoding="utf-8")) for v in top.get("visitors", {}).get("order", [])
            if (root / "visitors" / f"{v}.json").exists()}


def validate_visitors(top: dict, kinds: dict, visitors: dict) -> list[str]:
    cfg = top.get("visitors", {})
    if not cfg:
        return []
    out = validate(dict(top, kinds_order=list(visitors)), visitors)
    if len(visitors) != len(cfg.get("order", [])) or len(visitors) < cfg.get("per_market", 3):
        out.append(f"V01 visitors: {len(visitors)} files for {len(cfg.get('order', []))} in the order, {cfg.get('per_market')} a market")
    sold = {str(r.get(x)) for k in kinds.values() for r in k.get("stock", []) for x in ("id", "words")}
    for vid, v in visitors.items():
        if vid in kinds:
            out.append(f"V02 {vid}: a visitor and a kind of house by one name")
        for r in v.get("stock", []):
            if str(r.get("id")) in sold or str(r.get("words")) in sold:
                out.append(f"V03 {vid}: {r.get('id')} is sold in the town's own houses too")
    return out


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
        if k == "skill" and not (isinstance(e[k], list) and len(e[k]) == 2 and e[k][0] in SKILLS and 0 < float(e[k][1]) <= 900):
            out.append(f"C04 {kid}: act {aid} teaches no skill of the skill trees, or more than a lesson")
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


# An act that says how long it lasts in words must say it in minutes too (QA AUDIT_4: "an hour's carrying" took none).
TIME_WORDS = re.compile(r"\b(hours?|minutes|morning|afternoon|noon rush|night (?:watch|shift|vigil)|(?:for|a) day's? (?:drill|hauling|labour|task)|till dawn|by dawn|midnight|dark hours)\b", re.I)


def _check_time(kid: str, a: dict, repeats: bool) -> list[str]:
    out, aid = [], a.get("id", "?")
    sleeps = '"sleep"' in json.dumps(a)
    has = "minutes" in a or "until_hour" in a
    if "minutes" in a and not (isinstance(a["minutes"], int) and 0 <= a["minutes"] <= 720):
        out.append(f"C14 {kid}: act {aid} minutes {a['minutes']} are not 0..720")
    if ("from_hour" in a) != ("until_hour" in a) or any(h in a and not (isinstance(a[h], int) and 0 <= a[h] <= 23) for h in ("from_hour", "until_hour")):
        out.append(f"C14 {kid}: act {aid} needs from_hour and until_hour, each 0..23")
    m = TIME_WORDS.search(f"{a.get('label', '')} {a.get('hint', '')}")
    if m and not has and not sleeps and not a.get("handler"):
        out.append(f"C14 {kid}: act {aid} says '{m.group(0)}' and names no minutes")
    c = a.get("chance")
    if repeats and isinstance(c, dict) and not a.get("handler"):
        # best odds: a friend of the house (100) at a busy hour
        p = min(0.95, float(c.get("p", 0.5)) + 100 * c.get("friend_bp", 0) / 1e4 + max(0, c.get("busy_bp", 0)) / 1e4)
        worth = lambda lst: sum(e["coin"] for e in lst if isinstance(e, dict) and "coin" in e)  # noqa: E731
        ev = worth(a.get("effects", [])) - a.get("cost", 0) + p * worth(c.get("win", [])) + (1 - p) * worth(c.get("lose", []))
        if ev > 0:
            out.append(f"C15 {kid}: act {aid} can be done all day and pays {ev:+.2f} a time: once_per_day, or longer odds")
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
            if isinstance(a, dict):
                out += _check_time(kid, a, a in acts and not a.get("once_per_day"))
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


NEEDS = {"crises_any", "trades_any", "facts", "cultures", "families", "wealth_min", "wealth_max", "lacks_any", "neighbour", "rival"}
TOKENS = {"town", "neighbour", "lack", "name", "teller", "stepper", "ender", "teller_shop", "stepper_shop", "ender_shop", "item",
          "price", "money"}


def _texts(v) -> list[str]:
    if isinstance(v, str):
        return [v]
    if isinstance(v, dict):
        return [t for x in v.values() for t in _texts(x)]
    if isinstance(v, list):
        return [t for x in v for t in _texts(x)]
    return []


def validate_matters(d: dict, top: dict, kinds: dict) -> list[str]:
    out: list[str] = []
    known = set(kinds)
    cap = int(d.get("settings", {}).get("price_bp_cap", 2000))
    seen: set[str] = set()
    plain = 0

    def effects(mid: str, where: str, lst) -> None:
        for e in lst if isinstance(lst, list) else [None]:
            if not isinstance(e, dict) or len(e) != 1 or next(iter(e)) not in EFFECT_KEYS:
                out.append(f"M05 {mid}: {where} has an unknown effect {e}")

    for m in d.get("matters", []):
        mid = str(m.get("id", "?"))
        missing = [k for k in ("id", "name", "needs", "tell", "step", "end") if k not in m]
        if missing or mid in seen:
            out.append(f"M01 {mid}: missing {missing}" if missing else f"M01 {mid}: id twice")
        seen.add(mid)
        if missing:
            continue
        for beat in ("tell", "step", "end"):
            at = m[beat].get("at", [])
            if len(at) < 2 or any(k not in known for k in at):
                out.append(f"M02 {mid}: {beat} at {at}")
        sides = [str(s.get("id", "")) for s in m["tell"].get("sides", [])]
        if len(set(sides)) != 2 or any(not m["step"].get("text", {}).get(s) for s in sides):
            out.append(f"M03 {mid}: sides {sides} need two, each with a step text")
        choices = [str(c.get("id", "")) for c in m["step"].get("choices", [])]
        ends = m["end"].get("outcomes", {})
        if not 2 <= len(choices) <= 3 or set(choices) != set(ends):
            out.append(f"M04 {mid}: choices {choices}, outcomes {sorted(ends)}")
        for c in m["step"].get("choices", []):
            effects(mid, f"choice {c.get('id')}", c.get("effects", []))
        for cid, o in ends.items():
            ps = [float(o.get("p", -1))] + [float(o.get("p", -1)) + float(x) for x in o.get("p_side", {}).values()]
            if any(not 0.0 <= p <= 1.0 for p in ps) or any(s not in sides for s in o.get("p_side", {})):
                out.append(f"M04 {mid}: outcome {cid} chance {ps}")
            for r in ("win", "lose"):
                row = o.get(r, {})
                if not row.get("text"):
                    out.append(f"M04 {mid}: outcome {cid} has no {r} text")
                effects(mid, f"outcome {cid} {r}", row.get("effects", []))
                mk = row.get("mark", {})
                prices, shelves, friends = mk.get("prices", {}), mk.get("shelves", {}), mk.get("friends", {})
                if (not mk.get("about") or any(abs(int(x)) > cap for x in prices.values())
                        or any(not 0.0 <= float(x) <= 1.0 for x in shelves.values())
                        or any(k not in known and k != "*" for k in prices) or any(k not in known for k in [*shelves, *friends])):
                    out.append(f"M06 {mid}: outcome {cid} {r} mark {mk}")
        nd = m["needs"]
        bad = [k for k in nd if k not in NEEDS] + [c for c in nd.get("crises_any", []) if c not in top.get("crisis_order", [])]
        bad += [k for k in nd.get("lacks_any", []) if k not in known]
        if bad:
            out.append(f"M07 {mid}: needs {bad}")
        over = m.get("over")
        if bool(nd.get("crises_any")) != (isinstance(over, dict) and bool(over.get("text")) and bool(over.get("about"))):
            out.append(f"M10 {mid}: crises {nd.get('crises_any')}, over {over}")
        if not nd:
            plain += 1
        for t in _texts(m):
            for tok in re.findall(r"\{(\w*)\}", t):
                if tok not in TOKENS:
                    out.append(f"M08 {mid}: unknown token {{{tok}}}")
    if plain < 3:
        out.append(f"M09 {plain} matters any town can have (at least 3)")
    return out


BLESS_READ = {"stamina_bp", "price_bp"}   # TownBlessing.EFFECTS


def blessings_named(kinds: dict, surfacing: Path = ROOT / "data" / "surfacing") -> dict[str, str]:
    """where -> the blessing it gives, from the kinds' acts and the shrines of the wild and the road."""
    out: dict[str, str] = {}
    for kid, k in kinds.items():
        for a in list(k.get("acts", [])) + [k[r] for r in ("thief", "lord", "friend") if isinstance(k.get(r), dict)]:
            for e in _effect_list_of(a):
                if isinstance(e, dict) and "bless" in e:
                    out[f"{kid}/{a.get('id')}"] = str(e["bless"])
    for name in ("wild_places.json", "nature_acts.json"):
        for pid, p in json.loads((surfacing / name).read_text(encoding="utf-8")).get("places", {}).items():
            if p.get("template") == "shrine":
                out[pid] = str(p.get("blessing", ""))
    for cid, c in json.loads((surfacing / "wayside_life.json").read_text(encoding="utf-8")).get("choices", {}).items():
        if isinstance(c, dict) and "bless" in c:
            out[f"wayside/{cid}"] = str(c["bless"])
    return out


def validate_blessings(d: dict, named: dict[str, str]) -> list[str]:
    out: list[str] = []
    kinds = d.get("kinds", {})
    for bid, r in kinds.items():
        h = r.get("hours")
        if not r.get("name") or not r.get("said") or not (isinstance(h, int) and 1 <= h <= 24):
            out.append(f"B01 {bid}: name, said and hours 1..24")
        nums = {k for k in r if k.endswith("_bp")}
        if nums - BLESS_READ or not any(r[k] for k in nums & BLESS_READ):
            out.append(f"B02 {bid}: {sorted(nums) or 'no number'} (read: {sorted(BLESS_READ)})")
    for where, bid in named.items():
        if bid not in kinds:
            out.append(f"B03 {where}: blessing '{bid}' is not in blessings.json")
    return out


HALL_CODE = ROOT / "game" / "world" / "townlife" / "council_hall.gd"
FACTION_HALL = ROOT / "data" / "progression" / "faction_hall.json"
SWAY_MAX = 60       # FactionLedger.SWAY_MAX


NOT_WORDS = {"local_slot", "motion_kind", "motion_id", "verdict_passed", "verdict_failed"}      # other keys on the same lines, the hall's own words


def hall_words_asked(code: str) -> set[str]:
    """The word keys council_hall.gd asks for: every key-like string on a line that calls W(...); a key put together from a
    side ("says_" + mind) stands for all of its sides."""
    out: set[str] = set()
    for line in code.splitlines():
        if re.search(r"\bW\(", line):
            for k in re.findall(r'"([a-z]+(?:_[a-z]*)+|leave|won|stay|counted|nobody|business)"', line):
                out |= {k + s for s in ("aye", "nay", "abstain") if s != "abstain" or k == "says_"} if k.endswith("_") else {k}
    return out - NOT_WORDS


def validate_hall(d: dict, motions: set[str], asked: set[str]) -> list[str]:
    out: list[str] = []
    a, b, op = d.get("from_hour"), d.get("to_hour"), d.get("open", [0, 0])
    if not (isinstance(a, int) and isinstance(b, int) and op[0] <= a < b <= 23 and a < op[1]) or not 1 <= d.get("vote_minutes", 0) <= 120:
        out.append(f"H01 hours: {a}..{b}, open {op}, vote_minutes {d.get('vote_minutes')}")
    sp = d.get("speech", {})
    if not (1 <= sp.get("votes", 0) <= sp.get("votes_member", 0) <= 2 and 4 < sp.get("reach", 0) <= SWAY_MAX):
        out.append(f"H02 speech: {sp}")
    lines = d.get("speakers", {})
    for m in sorted(motions | set(lines)):
        if m not in motions or any(not lines.get(m, {}).get(s) for s in ("aye", "nay", "abstain")):
            out.append(f"H03 speakers: {m}")
    words = d.get("words", {})
    for k in sorted(asked - set(words)):
        out.append(f"H04 words: '{k}' is asked for and not there")
    for k, w in words.items():
        if k.startswith("prompt_") and not w.startswith("[@interact] "):
            out.append(f"H04 words: '{k}' is no prompt: {w}")
    if not 8 <= d.get("hearers", 0) <= 12:
        out.append(f"H05 hearers: {d.get('hearers')}")
    return out


def council_motions(path: Path = FACTION_HALL) -> set[str]:
    return set(json.loads(path.read_text(encoding="utf-8"))["council"]["motions"])


TRAITS = {"bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"}   # CompanionParty.TRAIT_AXES
ELECTION_CODE = ROOT / "game" / "world" / "townlife" / "parts" / "town_election.gd"


def election_refs(root: Path = ROOT) -> dict:
    """What an election stands on: the clock, the council, the sim's platforms, the residents, the words the code asks for."""
    def j(rel: str):
        return json.loads((root / "data" / rel).read_text(encoding="utf-8"))
    code = ELECTION_CODE.read_text(encoding="utf-8")
    calls = [m for line in code.splitlines() for m in re.findall(r"(?<!TownCatalog\.)\bword\((.*)", line)]
    asked = {w for c in calls for w in re.findall(r'"(\w+)"', c)}
    must = set(re.findall(r'(?<!TownCatalog\.)\bword\("(\w+)"', code))
    return {"clock": j("ai/valley_clock.json"), "council": j("progression/faction_hall.json")["council"],
            "sim": j("politics/election_campaigns.json"), "residents": {r["key"] for r in j("ai/belorgard_residents.json")["residents"]},
            "asked": asked, "must": must}


def validate_election(d: dict, refs: dict) -> list[str]:
    out: list[str] = []
    cy, h = d.get("cycle", {}), d.get("hours", {})
    every, off = cy.get("every_days", 0), cy.get("offset", -1)
    week, market = refs["clock"]["market_day_every_days"], refs["clock"]["market_day_offset"]
    sits = refs["council"]["sits_every_days"]
    if every < 7 or not 0 <= off < every:
        out.append(f"E01 cycle {cy}: every_days from 7, offset inside it")
    else:
        for day in range(off, off + every * week * sits, every):
            if day % week in (market, (market - 1) % week) or day % sits in (0, sits - 1):      # it sits the evening before it turns
                out.append(f"E01 day {day}: a market day, its eve or the council's sitting")
                break
    order = [h.get(k, -1) for k in ("from", "crowd", "count", "until")]
    if order != sorted(set(order)) or order[0] < 6 or order[-1] > 18 or not 12 <= h.get("eve", -1) <= 20:
        out.append(f"E02 hours {h}")
    platforms = {p["id"] for p in refs["sim"]["platforms"]}
    pledges = d.get("pledges", {})
    if len(pledges) != 2:
        out.append(f"E03 {len(pledges)} pledges, two stand")
    for pid, p in pledges.items():
        if pid not in platforms or p.get("motion") not in refs["council"]["motions"] or not all(p.get(k) for k in ("short", "says", "done", "already")):
            out.append(f"E03 {pid}: platform, motion, short, says, done and already")
    people = d.get("people", {})
    for key, p in people.items():
        t = p.get("traits", {})
        if key not in refs["residents"] or not t or set(t) - TRAITS or any(not -100 <= v <= 100 for v in t.values()):
            out.append(f"E04 {key}: a resident with leanings of {sorted(TRAITS)}")
    for pid in pledges:
        if sum(p.get("stands") == pid for p in people.values()) < 2:
            out.append(f"E04 {pid}: fewer than two may stand for it")
    if d.get("voters", 0) % 2 == 0 or len(people) - len(pledges) < d.get("voters", 0):
        out.append(f"E04 {d.get('voters')} voters of {len(people)} people")
    for pid, p in d.get("pleas", {}).items():
        if pid not in platforms or not p.get("label") or not p.get("care"):
            out.append(f"E05 {pid}: platform, label and care")
    words = d.get("words", {})
    for w in sorted((refs["must"] - set(words)) | (set(words) - refs["asked"])):
        out.append(f"E06 word '{w}'")
    lim, o = d.get("limits", {}), d.get("offer", {})
    if not all(1 <= lim.get(k, 0) <= 3 for k in ("speeches", "bribes")) or o.get("base", 0) < refs["sim"]["bribe_min_units"] \
            or not 0 <= o.get("told_min", -1) <= o.get("told_max", 101) <= 100 or not -1000 <= d.get("already_bp", 0) < 0:
        out.append(f"E07 limits {lim}, offer {o}")
    return out


def prop_models() -> set[str]:
    return set(json.loads((ROOT / "data/ai/voxel_props.json").read_text(encoding="utf-8"))["models"])


def validate_own(own: dict, kinds: dict, models: set[str]) -> list[str]:
    out = []
    found = own.get("found", {})
    stand = found.get("stand", {})
    for k in found.get("kinds", []):
        if k not in kinds or k not in stand:
            out.append(f"O01 {k}: can be founded, but is {'no kind' if k not in kinds else 'without goods in found.stand'}")
    days = own.get("days", [])
    texts = [d.get("text", "") for d in days]
    if sum(1 for d in days if not d.get("if")) < 6 or len(set(texts)) != len(texts) or "" in texts:
        out.append("O03 days: fewer than six lines for any day, an empty one, or one twice")
    known = {"trait": own.get("staff", {}).get("traits", {}), "markup": own.get("markup", {}).get("order", []),
             "rival_markup": own.get("markup", {}).get("order", []), "crisis": own.get("crisis_bp", {}), "nobody": [True], "rival": [True]}
    for d in days:
        for k, v in (d.get("if") or {}).items():
            if k not in known or v not in known[k]:
                out.append(f"O03 days: unknown condition {k}={v}")
    for k, props in stand.items():
        if not props or set(props) - models:
            out.append(f"O02 {k}: {sorted(set(props) - models) or 'no counter'}")
    return out


def validate_fair(d: dict, visitors: dict, kinds: dict, residents: set[str], models: set[str], sits_from: int = 24) -> list[str]:
    out: list[str] = []
    sold = {str(r.get(x)) for k in list(kinds.values()) + list(visitors.values()) for r in k.get("stock", []) for x in ("id", "words")}
    for vid, v in visitors.items():
        r = v.get("rare", {})
        if not r or r.get("qty") != [1, 1] or not r.get("price") or not set(r.get("use", {})) - {"keep"} or {str(r.get("id")), str(r.get("words"))} & sold:
            out.append(f"F01 {vid}: {r.get('id', 'nothing rare')}")
        else:
            out += [f.replace("C0", "F01 C0", 1) for f in _check_stock(vid, r)]
    h = d.get("hours", {})
    if not 6 <= h.get("from", 0) < h.get("until", 0) <= 18 or not 12 <= h.get("eve", 0) <= 20 or d.get("soon_days", 0) < 1 or len(d.get("seasons", [])) != 4 \
            or h.get("until", 24) > sits_from:
        out.append(f"F02 hours {h}, {d.get('soon_days')} days before, {len(d.get('seasons', []))} seasons")
    b, r = d.get("butts", {}), d.get("ring", {})
    marks = b.get("marks", [])
    for i, m in enumerate(marks):
        if not 0 < m["base"] < m["base"] + m["per"] <= 1 or (i and not (m["points"] > marks[i - 1]["points"] and m["base"] < marks[i - 1]["base"])):
            out.append(f"F03 {m['id']}")
    arena = kinds.get("arena", {}).get("arena", {})
    for g in (b, r):
        for key, row in g.get("rivals", {}).items():
            if key not in residents or (isinstance(row, dict) and row.get("habit") not in arena.get("habits", {})):
                out.append(f"F04 {key}")
    if len(b.get("rivals", {})) < b.get("field", 0) + 1 or len(r.get("rivals", {})) < 3:
        out.append("F04 too few to choose from")
    pz = d.get("prize", {})
    if not d.get("entry", 0) > 0 or not 1 <= pz.get("sum", 0) <= 60 or not 1 <= pz.get("fame", 0) <= 6 \
            or not {b.get("skill"), r.get("skill")} <= {"ranged", "unarmed", "blade", "heavy", "polearm", "short"}:
        out.append(f"F05 entry {d.get('entry')}, prize {pz}")
    w = d.get("words", {})
    need = [f"{a}_{g}" for g in ("butts", "ring") for a in ("title", "body", "prompt", "won", "lost")]
    need += [f"{a}_{m['id']}" for m in marks for a in ("mark", "hit")] + [f"wind{i}" for i in range(len(b.get("wind", [])))] + [f"miss{i}" for i in range(3)]
    need += [f"{a}_{m}" for m in arena.get("duel", {}).get("moves", []) for a in ("move", "hint")] + [f"habit_{x}" for x in arena.get("habits", {})]
    out += [f"F06 word {k}" for k in need if not w.get(k)]
    out += [f"F06 prop {p}" for ps in d.get("stand", {}).values() for p in ps if p not in models]
    return out


def validate_board(d: dict, top: dict, duties: set[str], asked: set[str]) -> list[str]:
    out: list[str] = []
    for r in d.get("find", []):
        ks = r.get("kinds", [])
        if not r.get("id") or not r.get("label") or not (r.get("duty") in duties or (ks and set(ks) <= set(top.get("kinds_order", [])))):
            out.append(f"B01 {r.get('id')}")
    out += [f"B02 crisis {c}" for c in top.get("crisis_order", []) if not d.get("crises", {}).get(c)]
    out += [f"B02 word {w}" for w in sorted(asked) if not d.get("words", {}).get(w)]
    return out


def signed_houses(path: Path = ROOT / "game/world/structures/culture_halls.gd") -> set[str]:
    """The forms of CultureHalls that draw a sign over the street (their `board`)."""
    out: set[str] = set()
    for part in re.split(r"^func _", path.read_text(encoding="utf-8"), flags=re.M)[1:]:
        name, body = part.split("(", 1)
        if re.search(r"^\t+(_sign\(|_hung_sign\(|board = )", body, re.M) and not name.endswith("sign"):
            out.add(name)
    return out


def validate_fronts(d: dict, kinds: dict, models: set[str]) -> list[str]:
    """T01 a kind that is none, T02 a thing that is no model, T03 a trade that may live in a home and has nothing before its door,
    T04 a house said to hang its own sign that draws none, or one that draws one and is not said to."""
    out = [f"T01 {k}" for k in list(d.get("kinds", {})) + d.get("poor_for", []) if k not in kinds]
    out += [f"T02 {k}: {m}" for k, r in d.get("kinds", {}).items() for m in r.values() if m not in models]
    if d.get("poor") not in models:
        out.append(f"T02 poor: {d.get('poor')}")
    drawn = signed_houses()
    said = {m for v in d.get("own_sign", {}).values() for m in v}
    out += [f"T04 {m}" for m in sorted(said ^ drawn)] + [f"T01 {k}" for k in d.get("own_sign", {}) if k not in kinds]
    top = json.loads((THEME / "town_life.json").read_text(encoding="utf-8"))
    at_home = [k for k, v in kinds.items() if v.get("frontage", True) and k not in top.get("own_house_kinds", [])]
    speaks = {"temple", "courthouse", "gaol", "guard_tower", "noble_house"}
    return out + [f"T03 {k}" for k in at_home if k not in speaks and not d.get("kinds", {}).get(k, {}).get("sign") and not d.get("kinds", {}).get(k, {}).get("front")]


PLAIN = {"cottage", "farmstead", "barn", "croft", "townhouse", "common_oven", "wash_house"}       # the planner's own houses, no builder's
QUARTER_SIZES = {"hamlet", "village", "town", "city", "seat"}


def quarter_types(q: dict) -> set[str]:
    return {t for r in q.get("must", []) for t in r} | set(q.get("may", [])) | set(q.get("may+", [])) | {t for v in q.get("wealth", {}).values() for t in v}


def validate_quarters(d: dict, kinds: dict, types: set[str]) -> list[str]:
    """Q01 a type nobody raises, Q02 a house of a quarter none of its businesses lives in, Q03 a business in no quarter, or in one without its own house,
    Q04 no common thing, purpose, place or sight, Q05 sizes, niches and peoples that name no quarter, Q06 a must that is also a never, Q08 a people whose quarters' gate nobody draws,
    Q09 a thing of the middle, on a jetty or across the way that nobody draws."""
    out: list[str] = []
    qs = d.get("quarters", {})
    raised = types | PLAIN | {"boat_longhouse"}
    kept = {k: set(v.get("types", [])) for k, v in kinds.items()}
    for qid, q in qs.items():
        ts = quarter_types(q)
        out += [f"Q01 {qid}: {t}" for t in sorted(ts - raised)]
        out += [f"Q02 {qid}: nobody keeps the {t}" for t in sorted(ts - PLAIN) if not any(t in kept.get(k, ()) for k in q.get("kinds", []))]
        out += [f"Q03 {qid}: {k}" for k in q.get("kinds", []) if k not in kinds or (not kinds[k].get("frontage", True) and not kept[k] & ts)]
        if not q.get("common") or not all(q.get(x) for x in ("label", "purpose", "where", "seen")) or not 0 <= q.get("homes", -1) <= 1 or not q.get("sizes") or set(q["sizes"]) - QUARTER_SIZES:
            out.append(f"Q04 {qid}")
        if "jetty" in q and (not all(q["jetty"].get(x) for x in ("head", "along", "land")) or not 0.8 <= q["jetty"].get("free_m", 0) <= 2.0):
            out.append(f"Q04 {qid}: its jetty")
        if ts & set(q.get("never", [])):
            out.append(f"Q06 {qid}: {sorted(ts & set(q['never']))}")
    out += [f"Q03 {k} is in no quarter" for k in sorted(set(kinds) - {k for q in qs.values() for k in q.get("kinds", [])})]
    for size in QUARTER_SIZES - set(d.get("sizes", {})):
        out.append(f"Q05 no size {size}")
    for size, r in d.get("sizes", {}).items():
        out += [f"Q01 {size}: {t}" for row in r.get("must", []) for t in row if t not in raised]
        out += [f"Q05 {size}: outlying {k}" for k in r.get("outlying_from", []) if k != "niche" and k not in qs]
        if ("outlying" in r) != ("outlying_houses" in r) or ("outlying" in r and not 0 <= r["outlying"][0] <= r["outlying"][1]):
            out.append(f"Q05 {size}: its outlying hamlets")
    named = [x for s in d.get("sizes", {}).values() for x in s.get("always", []) + s.get("some", [])] + [x for v in d.get("niches", {}).values() for x in v] + [x for p in d.get("peoples", {}).values() for x in p]
    out += [f"Q05 {x}" for x in sorted(set(named) - set(qs))]
    for pid, p in d.get("peoples", {}).items():
        if "clan" not in p:
            out.append(f"Q05 {pid} has no quarter of its own")
        for qid, q in p.items():
            out += [f"Q01 {pid} {qid}: {t}" for t in sorted(quarter_types(q) - raised)]
            out += [f"Q02 {pid} {qid}: nobody keeps the {t}" for t in sorted(quarter_types(q) - PLAIN) if not any(t in v for v in kept.values())]
    pens = "".join((ROOT / "game/world" / f).read_text(encoding="utf-8") for f in ("grammar/voxel_craft.gd", "settlement/dress/dress_props.gd", "structures/culture_forms.gd"))
    things = set(re.findall(r'&?"([a-z_]+)"\s*:', pens))
    for qid, q in [*qs.items(), *((f"{pid} {k}", v) for pid, p in d.get("peoples", {}).items() for k, v in p.items())]:
        named2 = q.get("common", []) + [t for k in ("head", "along", "land") for t in q.get("jetty", {}).get(k, [])] + [q[k] for k in ("across", "gate") if isinstance(q.get(k), str)]
        out += [f"Q09 {qid}: nobody draws a {t}" for t in named2 if t not in things | raised]
    drawn = set(re.findall(r"^func _(\w+)\(", (ROOT / "game/world/structures/culture_halls.gd").read_text(encoding="utf-8"), re.M))
    out += [f"Q08 {pid} has no gate that is drawn: {d.get('gates', {}).get(pid)}" for pid in d.get("peoples", {}) if d.get("gates", {}).get(pid) not in drawn]
    return out


SMALL_PLACE = {"general_shop", "inn", "town_hall"}      # all that a village laid in quarters is sure to have (quarters.json, the lead's word)


def validate_small_place(duties: dict, matters: dict) -> list[str]:
    """Q07 a service or a town's matter that no house of a small village would take: it needs a smith, a healer or a stable the place may lack."""
    return [f"Q07 service {r['id']}: {r['kinds']}" for r in duties.get("duties", []) if not SMALL_PLACE & set(r.get("kinds", []))] \
        + [f"Q07 matter {m['id']}: {m.get('step', {}).get('at')}" for m in matters.get("matters", []) if not SMALL_PLACE & set(m.get("step", {}).get("at", []))]


def wild_kinds(root: Path = ROOT) -> set[str]:
    return set(json.loads((root / "data/surfacing/wild_places.json").read_text(encoding="utf-8"))["places"])


def hamlet_matters(towns: Path) -> set[str]:
    p = towns.parent / "hamlets" / "matters.json"
    return {m["id"] for m in json.loads(p.read_text(encoding="utf-8"))["matters"]} if p.exists() else set()


def sound_cues(root: Path = ROOT) -> set[str]:
    """Every cue of the sound catalogues, its takes (`_1`, `_2`) folded into one name."""
    out = set()
    for f in sorted((root / "game/audio").glob("*sounds.json")):
        for x in json.loads(f.read_text(encoding="utf-8"))["sounds"]:
            out |= {x["name"], re.sub(r"_\d+$", "", x["name"])}
    return out


PRIDE_SORTS = {"trade": 5, "dish": 3, "house": 3, "saint": 3, "quarrel": 3, "beast": 3}
PRIDE_TOKENS = {"known": set(), "say": {"town"}, "near": {"near"}, "wild": {"wild"}, "act": {"town", "neighbour", "keeper", "house"}, "body": {"town", "neighbour", "keeper", "house"}}


def validate_prides(d: dict, top: dict, kinds: dict, poi: set[str], matters: set[str], models: set[str], cues: set[str]) -> list[str]:
    """H01 ids and sorts, H02 needs and hosts, H03 the thing, H04 the acts, H05 what is said, H06 the place outside, H07 matters and tokens."""
    out: list[str] = []
    ps, seen = d.get("prides", []), set()
    order = set(top.get("kinds_order", []))
    for sort, least in PRIDE_SORTS.items():
        if sum(p.get("sort") == sort for p in ps) < least:
            out.append(f"H01 fewer than {least} of {sort}")
    if sum(not p.get("needs") for p in ps) < 6:
        out.append("H01 fewer than six that any town may have")
    lines: dict[str, str] = {}

    def text(pid: str, kind: str, t: str) -> None:
        bad = set(re.findall(r"{(\w+)}", t or "")) - PRIDE_TOKENS[kind]
        if not t or bad:
            out.append(f"H07 {pid}: {kind} '{(t or '')[:40]}' {sorted(bad)}")

    for p in ps:
        pid = p.get("id", "?")
        if pid in seen or p.get("sort") not in PRIDE_SORTS:
            out.append(f"H01 {pid}: twice, or sort {p.get('sort')}")
        seen.add(pid)
        nd = p.get("needs", {})
        named = set(nd.get("kinds", [])) | set(nd.get("not_kinds", [])) | set(p.get("host", []))
        if set(nd) - {"trades", "families", "facts", "kinds", "not_kinds", "neighbour"} or named - order or not {"tavern", "inn"} & set(p.get("host", [])):
            out.append(f"H02 {pid}: needs {sorted(nd)}, kinds {sorted(named - order)}, or no inn to look after it")
        th = p.get("thing", {})
        if th.get("model") not in models or not 0.3 <= th.get("half", 0) <= 3.2 or "[@interact]" not in th.get("prompt", "") or not th.get("title"):
            out.append(f"H03 {pid}: {th.get('model')}")
        if p.get("sound") and p["sound"][0] not in cues:
            out.append(f"H03 {pid}: no sound {p['sound'][0]}")
        text(pid, "body", th.get("body", ""))
        text(pid, "known", p.get("known", ""))
        acts = p.get("acts", [])
        ids = {a.get("id") for a in acts}
        if not acts or ids != set(p.get("after", {})) or (p.get("sort") == "quarrel" and len(acts) < 2):
            out.append(f"H04 {pid}: acts {sorted(ids)}, after {sorted(p.get('after', {}))}")
        for a in acts:
            out += [f"H04 {x}" for x in _check_act(pid, a) + _check_time(pid, a, False)]
            if not a.get("once_per_day") or not set(a.get("or", [])) <= ids or (len(acts) > 1 and not a.get("or")):
                out.append(f"H04 {pid}: {a.get('id')} is not once a day, or its other side is missing")
            c = a.get("chance", {})
            for t in [a.get("label"), a.get("hint")] + ([c.get("win_text"), c.get("lose_text")] if c else [a.get("text")]):
                text(pid, "act", t)
        for t in p.get("after", {}).values():
            text(pid, "body", t)
        if len(p.get("say", [])) < 3 or len(p.get("near", [])) < 2 or {b for x in p.get("say", []) for b in x.get("who", ["child", "adult", "elder"])} < {"child", "adult", "elder"}:
            out.append(f"H05 {pid}: too little is said of it, or not by every age")
        for kind, ts in (("say", [x["t"] for x in p.get("say", [])]), ("near", p.get("near", []))):
            for t in ts:
                text(pid, kind, t)
                if t in lines:
                    out.append(f"H05 {pid}: '{t[:40]}' is {lines[t]}'s")
                lines[t] = pid
        if not all("{near}" in t for t in p.get("near", [])):
            out.append(f"H05 {pid}: a neighbour does not say of whom")
        w = p.get("wild", {})
        if not w or not set(w.get("poi", [])) <= poi or not w.get("poi"):
            out.append(f"H06 {pid}: {sorted(set(w.get('poi', [])) - poi)}")
        else:
            text(pid, "wild", w.get("t", ""))
            text(pid, "say", w.get("there", ""))
    if set(d.get("matters", {})) != matters:
        out.append(f"H07 matters {sorted(set(d.get('matters', {})) ^ matters)}")
    return out


def quirk_ids(path: Path = ROOT / "game/people/hamlet_people.gd") -> set[str]:
    """The quirks a grown resident of a country place may have in talk (HamletPeople.QUIRKS)."""
    m = re.search(r"^const QUIRKS := \[(.*?)\]", path.read_text(encoding="utf-8"), re.S | re.M)
    return set(re.findall(r'"([a-z_]+)"', m.group(1)))


HOURS_SAID = {6: "at six", 7: "at seven", 8: "at eight", 9: "at nine", 10: "at ten", 11: "at eleven", 12: "at noon", 13: "at one", 14: "at two", 15: "at three", 16: "at four", 17: "at five", 18: "at six"}


def validate_characters(d: dict, quirks: set[str], forms: set[str], middles: set[str], pieces: set[str], poi: set[str], crises: set[str], asked: set[str]) -> list[str]:
    """U01 a custom that would end in the dark (winter's dusk bell is at 17, and it lasts two hours), whose sentence does not say its hour, or whose act does not end within it
    U02 a custom at a thing no square has, off in no crisis there is, or that needs a thing and names none
    U03 its deed: a prompt without its key, a missing text, an effect that is not one, more than one copper, more fame or friendship than 3
    U04 a quirk of the country's people without words, or words for none
    U05 a form a place may have without words, or a middle no square has
    U06 a kind of place no stranger is sent to that is none
    U07 a word the code asks for that is missing
    U08 two customs of one name, one hour with one clause, or fewer than five (a near country has up to four places)"""
    out: list[str] = []
    acts = json.loads((ROOT / "data/surfacing/nature_acts.json").read_text(encoding="utf-8"))["places"]
    rows = d.get("customs", [])
    for r in rows:
        i, a = r.get("id"), r.get("act", {})
        h = r.get("hour", -1)
        if not 6 <= h <= 15 or HOURS_SAID.get(h, "?") + " " not in r.get("clause", "") or not 1 <= a.get("minutes", 99) <= 45:
            out.append(f"U01 {i}")
        if not set(r.get("at", [])) <= pieces or not r.get("off") or not set(r["off"]) <= crises or (r.get("needs_piece") and not r.get("at")) or not set(r.get("who", ["?"])) <= {"child", "youth", "adult", "elder"}:
            out.append(f"U02 {i}")
        ch = a.get("chance", {})
        effs = a.get("effects", []) + ch.get("win", []) + ch.get("lose", [])
        text = a.get("text") or (ch.get("win_text") and ch.get("lose_text"))
        if not r.get("prompt", "").startswith("[@interact] ") or not all([text, a.get("label"), a.get("hint"), r.get("title"), r.get("body"), r.get("after")]) or a.get("cost", 0) > 1 \
                or not effs or any(set(e) - {"fame", "friend", "eat", "drink", "tire"} or max(e.get("fame", 0), e.get("friend", 0)) > 3 for e in effs):
            out.append(f"U03 {i}")
    out += [f"U04 {q}" for q in sorted(quirks ^ set(d.get("traits", {})))]
    out += [f"U05 form {f}" for f in sorted(forms - {k for k, v in d.get("forms", {}).items() if v})]
    out += [f"U05 middle {k}" for k, v in d.get("middles", {}).items() if not v or k not in middles]
    out += [f"U06 {k}" for k in d.get("sight_not", []) if k not in poi and (not k.startswith("site:") or k not in acts)]
    out += [f"U07 {w}" for w in sorted(asked) if not d.get("words", {}).get(w)]
    if len({r.get("id") for r in rows}) != len(rows) or len({r.get("clause") for r in rows}) != len(rows) or len(rows) < 5:
        out.append("U08")
    return out


def validate_quarter_names(d: dict, kinds: set[str], outlying: set[str]) -> list[str]:
    """V01 a kind of quarter without a name of its own, or a hamlet's kind without one for a parish
    V02 a row that is not a name and a phrase, a phrase without a preposition, a name over the length a goal line holds
    V03 a kind that asks a group there is not, or a `lies` that leads nowhere
    V04 one name in two rows of the names drawn at large (place, spare, clan)"""
    out = [f"V01 {k}" for k in sorted(kinds) if not d.get("kinds", {}).get(k)]
    out += [f"V01 outlying {k}" for k in sorted(outlying) if not d.get("outlying", {}).get(k)]
    out += [f"V01 outlying {k}: {n}" for k, l in d.get("outlying", {}).items() for n in l if "{village}" not in n]
    prep = {"in", "at", "on", "by", "among", "under", "over", "down", "round", "up", "just", "outside"}
    rows = d.get("clan", []) + d.get("spare", []) + [r for g in ("kinds", "craft", "place") for l in d.get(g, {}).values() for r in l]
    for r in rows:
        if set(r) != {"name", "in"} or r["in"].split(" ")[0] not in prep or len(r["name"].replace("{clan}", "Ashdown")) > d.get("longest", 0) or d["longest"] > 18:
            out.append(f"V02 {r}")
    out += [f"V03 {k}" for k, l in d.get("asks", {}).items() if k not in kinds or not set(l) <= {"kinds", "clan", "craft", "place"}]
    out += [f"V03 lies {k}" for k, g in d.get("lies", {}).items() if g not in d.get("place", {})]
    wide = [r["name"] for r in d.get("clan", []) + d.get("spare", []) + [x for l in d.get("place", {}).values() for x in l] if "name" in r]
    out += [f"V04 {n}" for n in sorted({n for n in wide if wide.count(n) > 1})]
    return out


def characters_asked() -> tuple:
    """What validate_characters goes by: quirks, forms, middles, pieces of a square, wild places, crises, words the code asks for."""
    rules = json.loads((ROOT / "data/world/settlement_rules.json").read_text(encoding="utf-8"))
    shapes = json.loads((THEME.parent / "lands/village_shapes.json").read_text(encoding="utf-8"))["settlement"]["village_shapes"]["shapes"]
    pieces = set(re.findall(r'"([a-z_]+)"', json.dumps([rules, shapes])))      # every thing the planner's rules name
    code = "".join((ROOT / "game/world/townlife" / f).read_text(encoding="utf-8") for f in ("place_character.gd", "parts/town_character.gd"))
    asked = set(re.findall(r'word\("([a-z_]+)"', code)) | {"sentence", "sentence_short", "a", "an"}
    top = json.loads((THEME / "town_life.json").read_text(encoding="utf-8"))
    return quirk_ids(), set(shapes) | set(rules["patterns"]) | (set(rules["styles"]) - {"doc"}), pieces | {"walls"}, pieces, wild_kinds(), set(top["crisis_order"]), asked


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
    found = validate(top, kinds, args.min_kinds, structure_types(), files) + check_deeds(kinds, deed_names()) + check_break_in(top, deed_names())
    visitors = load_visitors(root, top)
    found += validate_visitors(top, kinds, visitors) + check_deeds(visitors, deed_names())
    mp = root / "matters.json"
    if mp.exists():
        found += validate_matters(json.loads(mp.read_text(encoding="utf-8")), top, kinds)
    op = root / "own.json"
    if op.exists():
        found += validate_own(json.loads(op.read_text(encoding="utf-8")), kinds, prop_models())
    pp = root / "penance.json"
    if pp.exists():
        found += validate_penance(json.loads(pp.read_text(encoding="utf-8")), top.get("kinds_order", []))
    bp = root / "blessings.json"
    if bp.exists():
        found += validate_blessings(json.loads(bp.read_text(encoding="utf-8")), blessings_named(kinds))
    fp = root / "fair.json"
    if fp.exists():
        residents = {r["key"] for r in json.loads((ROOT / "data/ai/belorgard_residents.json").read_text(encoding="utf-8"))["residents"]}
        found += validate_fair(json.loads(fp.read_text(encoding="utf-8")), visitors, kinds, residents, prop_models(),
                               json.loads((root / "council_hall.json").read_text(encoding="utf-8"))["from_hour"] if (root / "council_hall.json").exists() else 24)
    dp = root / "board.json"
    if dp.exists():
        code = (ROOT / "game/world/townlife/parts/town_board.gd").read_text(encoding="utf-8")
        asked = set(re.findall(r'word\("([a-z_]+)"', code)) | set(re.findall(r'if [^"\n]* else "([a-z_]+)"', code)) | {"cheap", "dear", "carry", "bring"}
        found += validate_board(json.loads(dp.read_text(encoding="utf-8")), top,
                                {r["id"] for r in json.loads((root / "duties.json").read_text(encoding="utf-8"))["duties"]}, asked)
    qp = root / "fronts.json"
    if qp.exists():
        found += validate_fronts(json.loads(qp.read_text(encoding="utf-8")), kinds, prop_models())
    zp = root.parent / "lands" / "quarters.json"
    if zp.exists():
        found += validate_quarters(json.loads(zp.read_text(encoding="utf-8")), kinds, structure_types() | {"exchange"})
        if (root / "duties.json").exists() and (root / "matters.json").exists():
            found += validate_small_place(*(json.loads((root / f).read_text(encoding="utf-8")) for f in ("duties.json", "matters.json")))
        np = root.parent / "lands" / "quarter_names.json"
        if np.exists():
            quarters = json.loads(zp.read_text(encoding="utf-8"))["quarters"]
            for f in sorted(root.parent.parent.glob("*/lands/quarter_names.json")):
                found += [f"{f.parts[-3]}: {x}" for x in validate_quarter_names(json.loads(f.read_text(encoding="utf-8")), set(quarters), {k for k, q in quarters.items() if "hamlet" in q["sizes"]})]
    cp = root / "characters.json"
    if cp.exists():
        found += validate_characters(json.loads(cp.read_text(encoding="utf-8")), *characters_asked())
    rp = root / "prides.json"
    if rp.exists():
        found += validate_prides(json.loads(rp.read_text(encoding="utf-8")), top, kinds, wild_kinds(), hamlet_matters(root), prop_models(), sound_cues())
    hp = root / "council_hall.json"
    if hp.exists():
        found += validate_hall(json.loads(hp.read_text(encoding="utf-8")), council_motions(), hall_words_asked(HALL_CODE.read_text(encoding="utf-8")))
    ep = root / "election.json"
    if ep.exists():
        found += validate_election(json.loads(ep.read_text(encoding="utf-8")), election_refs())
    for f in found:
        print(f)
    print(f"town_lint: {len(kinds)} kinds, {len(found)} findings")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
