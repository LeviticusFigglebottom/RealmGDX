"""What is wrong with an errand that has steps (docs/MODDING.md 8.4). The twin of game/quests/errand_shelf.gd `row_faults`:
the game leaves out a row with a fault, so mod_lint must name it first. The two are held together by
tools/mod_lint/tests/test_errands.py and game/tests/errands/test_errand_shelf.gd, which plant the same faults."""
from __future__ import annotations

import re

REL = "quests/errands.json"
DOES = ("talk", "look", "guard")
SIDE_KEYS = ("money", "goods", "flora", "made")
EFF_KEYS = ("mind", "standing", "price")
BANDS = ("glut", "cheap", "fair", "dear", "scarce")
GOODS = ("grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury")
FLORA = ("herbs", "mushrooms")
MADE = ("knife", "hatchet", "blade", "stew", "bread", "pie", "draught", "decoction")
STANDINGS = ("civic_service", "help_poor", "defend_town")


def _d(v):
    return v if isinstance(v, dict) else {}


def _l(v):
    return v if isinstance(v, list) else []


def _n(v):
    return int(v) if isinstance(v, (int, float)) and not isinstance(v, bool) else 0


def people(residents) -> set:
    """The keys an errand's cast may name: data/ai/belorgard_residents.json, a row of several people as key_0, key_1 ..."""
    out = set()
    for r in _l(_d(residents).get("residents")):
        n = max(1, _n(r.get("count", 1)))
        out |= {r["key"]} if n == 1 else {"%s_%d" % (r["key"], i) for i in range(n)}
    return out


def faults(doc, known=()) -> list[str]:
    """Every fault of the document's errands with steps, as '<id>: <what>'. known: the people of the town."""
    out: list[str] = []
    for row in _l(_d(doc).get("errands")):
        if isinstance(row, dict) and "steps" in row:
            out += row_faults(row, known)
    return out


def row_faults(r: dict, known=()) -> list[str]:
    out: list[str] = []
    rid = str(r.get("id", "?"))
    cast = _d(r.get("cast"))
    if r.get("giver", "") not in cast:
        out.append("%s: nobody gives it" % rid)
    out += ["%s: nobody in the town is %s" % (rid, k) for k in cast.values() if known and k not in known]
    if not r.get("offer"):
        out.append("%s: no offer" % rid)
    ask = r.get("ask", "board")
    if ask not in ("board", "talk"):
        out.append("%s: asked neither on the board nor in talk" % rid)
    if ask == "talk" and not r.get("asked"):
        out.append("%s: asked in talk without a word" % rid)
    for good, bands in _d(_d(r.get("when")).get("band")).items():
        if good not in GOODS:
            out.append("%s: when: no such good %s" % (rid, good))
        out += ["%s: when: no such price %s" % (rid, b) for b in _l(bands) if b not in BANDS]
    if not isinstance(r["steps"], list):
        return out + ["%s: steps is no list" % rid]
    for i, s in enumerate(r["steps"]):
        _step(out, "%s step %d" % (rid, i), _d(s), cast)
    choice = _d(r.get("choice"))
    if not choice and not r["steps"]:
        out.append("%s: nothing to do" % rid)
    if choice:
        if not choice.get("goal"):
            out.append("%s choice: no goal" % rid)
        _ways(out, "%s choice" % rid, choice, cast, choice.get("who", ""), _d(r.get("with_it")), True)
    _side(out, "%s with it" % rid, {"gives": r.get("with_it"), "eff": r.get("lapse")}, cast)
    _words(out, rid, r, cast)
    return out


def _step(out, at, s, cast):
    does = s.get("do", "")
    if does not in DOES:
        out.append("%s: no such deed '%s'" % (at, does))
    elif does == "talk" and s.get("who", "") not in cast:
        out.append("%s: speaks with nobody" % at)
    elif does != "talk" and len(_l(s.get("at"))) != 2:
        out.append("%s: is nowhere" % at)
    if does == "guard" and (not 0 < _n(s.get("minutes")) <= 180 or len(_l(s.get("hours"))) != 2):
        out.append("%s: a watch without hours or minutes" % at)
    out += ["%s: no %s" % (at, k) for k in ("goal", "label", "say") if not s.get(k)]
    _side(out, at, s, cast)


def _ways(out, at, c, cast, who, has, ends):
    ways = _d(c.get("ways"))
    if len(ways) < 2:
        out.append("%s: no choice to make" % at)
    free = False
    for key, way in ways.items():
        way = _d(way)
        a = "%s/%s" % (at, key)
        if way.get("who", who) not in cast:
            out.append("%s: said to nobody" % a)
        out += ["%s: no %s" % (a, k) for k in ("label", "say", "hint") if not way.get(k)]
        _side(out, a, way, cast)
        costs = _d(way.get("costs"))
        free = free or not ("money" in costs or "flora" in costs or ("goods" in costs and costs["goods"] != has.get("goods", {})))
        for i, s in enumerate(_l(way.get("then"))):
            _step(out, "%s then %d" % (a, i), _d(s), cast)
        if not ends:
            continue
        later = _d(way.get("later"))
        if not later or _n(later.get("days")) < 1 or later.get("who", "") not in cast or not later.get("say"):
            out.append("%s: nobody tells of it later" % a)
            continue
        _side(out, a + " later", later, cast)
        if "ways" in later:
            _ways(out, a + " later", later, cast, later["who"], {}, False)
    if ways and not free:
        out.append("%s: a man with nothing has no way out of it" % at)


def _side(out, at, s, cast):
    for side in ("needs", "costs", "gives"):
        d = _d(s.get(side))
        out += ["%s: unknown %s '%s'" % (at, side, k) for k in d if k not in SIDE_KEYS]
        if not 0 <= _n(d.get("money")) <= 40:
            out.append("%s: %s too much" % (at, side))
        out += ["%s: no such good %s" % (at, g) for g, n in _d(d.get("goods")).items() if g not in GOODS or not 1 <= _n(n) <= 5]
        out += ["%s: no such herb %s" % (at, g) for g, n in _d(d.get("flora")).items() if g not in FLORA or not 1 <= _n(n) <= 5]
        if "made" in d and (side == "gives" or d["made"] not in MADE):
            out.append("%s: nobody can make '%s'" % (at, d["made"]))
    e = _d(s.get("eff"))
    out += ["%s: unknown effect '%s'" % (at, k) for k in e if k not in EFF_KEYS]
    out += ["%s: moves the mind of nobody (%s)" % (at, k) for k, n in _d(e.get("mind")).items() if k not in cast or abs(_n(n)) > 200]
    if "standing" in e and e["standing"] not in STANDINGS:
        out.append("%s: unknown standing '%s'" % (at, e["standing"]))
    if "price" in e:
        p = _d(e["price"])
        if p.get("good") not in GOODS or not 0 < abs(_n(p.get("bp"))) <= 2000 or not 1 <= _n(p.get("days")) <= 14:
            out.append("%s: a price out of bounds" % at)


def _words(out, rid, v, cast):
    if isinstance(v, dict):
        for x in v.values():
            _words(out, rid, x, cast)
    elif isinstance(v, list):
        for x in v:
            _words(out, rid, x, cast)
    elif isinstance(v, str):
        out += ["%s: {%s} is never filled" % (rid, w) for w in re.findall(r"\{([^}]*)\}", v) if w not in cast]
