"""What a pack's rows name must exist: a good, an item, a hoard, a spell (`refs` in data/packs/registries.json).

Mirrored by game/core/packs/data_pack_refs.gd. Asked on the merged document, for the rows a pack wrote.
"""
from __future__ import annotations

from .spec import dig

NAMES_SHOWN = 12


def named(row, field: str) -> list:
    """The names at `field` of a row: 'goal.good', 'table[].item' (each entry), 'ends[].take{}' (each key)."""
    here = [row]
    for part in field.split("."):
        name = part.replace("[]", "").replace("{}", "")
        got = []
        for v in here:
            if not isinstance(v, dict) or name not in v:
                continue
            v = v[name]
            vals = [v]
            for _ in range(part.count("[]")):
                vals = [x for y in vals if isinstance(y, list) for x in y]
            if part.endswith("{}"):
                vals = [k for y in vals if isinstance(y, dict) for k in y]
            got.extend(vals)
        here = got
    return [n for n in here if isinstance(n, str) and n != ""]


def known(ref: dict, rel: str, doc, spec, load) -> list | None:
    """The names there are, in order; None when the document that holds them is not there to ask."""
    if ref.get("market"):
        prices = spec.raw.get("market", {}).get("base_price")
        return list(prices) if prices else None
    parts = rel.split("/")
    other = ref["doc"].replace("*", parts[1]) if "*" in ref["doc"] and len(parts) > 2 else ref["doc"]
    rows = dig(doc if other == rel else load(other), ref["at"])
    if isinstance(rows, dict):
        return list(rows)
    if isinstance(rows, list):
        key = ref.get("key", "id")
        return [r[key] for r in rows if isinstance(r, dict) and isinstance(r.get(key), str)]
    return None


def problem(row, col: dict, rel: str, doc, spec, load, memo: dict) -> str:
    """'' when everything the row names exists, else the reason in plain words."""
    for ch in col.get("choices") or []:
        why = choice(row, ch)
        if why:
            return why
    for i, ref in enumerate(col.get("refs") or []):
        names = named(row, ref["field"])
        if not names:
            continue
        if "file" in ref:
            for n in names:
                if all(load(f.replace("{}", n)) is None for f in ref["file"]):
                    return "the %s '%s' has no file %s" % (ref["what"], n, ref["file"][0].replace("{}", n))
            continue
        key = (ref.get("doc", ""), ref.get("at", ""), ref.get("market", False))
        if key not in memo:
            memo[key] = known(ref, rel, doc, spec, load)
        have = memo[key]
        if have is None:
            continue
        for n in names:
            if n not in have:
                shown = ", ".join(have[:NAMES_SHOWN]) + (", ..." if len(have) > NAMES_SHOWN else "")
                return "there is no %s '%s' (%s); there are: %s" % (ref["what"], n, ref["field"], shown)
    return ""


def choice(row, ch: dict) -> str:
    """'' when the row is of a kind there is and says what that kind needs, else the reason. A row that has the
    field `unless` names is of another sort and is not asked (an errand a resident asks in talk ends by its `ways`)."""
    if ch.get("unless") and row.get(ch["unless"]):
        return ""
    *way, last = ch["field"].split(".")
    at = row
    for part in way:
        at = at.get(part) if isinstance(at, dict) else None
    if not isinstance(at, dict):
        return ""
    got = at.get(last, ch["default"])
    if not isinstance(got, str) or got not in ch["of"]:
        return "there is no %s '%s' (%s); there are: %s" % (ch["what"], got, ch["field"], ", ".join(ch["of"]))
    for need in ch["of"][got]:
        if at.get(need) is None or at.get(need) == "":
            return "the %s '%s' needs \"%s\" (%s)" % (ch["what"], got, need, ".".join(way))
    return ""


def refuse_unknown(doc, core, rel: str, owners: dict, file_owner: str, spec, load, report):
    """Takes every pack-written row that names something that is not there out of `doc` (a row of the game's goes back
    to what the game ships), and says so in the report."""
    reg = spec.registry_for(rel)
    if reg is None or not isinstance(doc, dict):
        return doc
    memo: dict = {}
    for col in reg.get("collections") or []:
        if not col.get("refs") and not col.get("choices"):
            continue
        rows = dig(doc, col["path"])
        if not isinstance(rows, (dict, list)):
            continue
        is_map = isinstance(rows, dict)
        ids = list(rows) if is_map else [r.get(col["key"], "") if isinstance(r, dict) else "" for r in rows]
        base = dig(core, col["path"]) if isinstance(core, dict) else None
        drop = []
        for i, rid in enumerate(ids):
            by = owners.get((col["path"], rid), file_owner)
            if not by.startswith("pack:"):
                continue
            row = rows[rid] if is_map else rows[i]
            why = problem(row, col, rel, doc, spec, load, memo)
            if not why:
                continue
            report.add("reject", by, rel, col["path"], rid, reason=why)
            if is_map:
                old = base.get(rid) if isinstance(base, dict) else None
            else:
                old = next((r for r in base if isinstance(r, dict) and r.get(col["key"]) == rid), None) \
                    if isinstance(base, list) else None
            if old is None:
                drop.append(rid if is_map else i)
            else:
                rows[rid if is_map else i] = old
        for k in reversed(drop):
            del rows[k]
    return doc


def losing_errands(errands: list, spec) -> list:
    """[(row id, words)] of the errands that pay less than their goods cost at the market's base price."""
    prices = spec.raw.get("market", {}).get("base_price", {})
    out = []
    for r in errands:
        goal, reward = (r.get("goal"), r.get("reward")) if isinstance(r, dict) else (None, None)
        if not isinstance(goal, dict) or not isinstance(reward, dict) or goal.get("good") not in prices:
            continue
        count, pay = goal.get("count", 0), reward.get("pay", 0)
        if not isinstance(count, (int, float)) or not isinstance(pay, (int, float)):
            continue
        cost = int(count * prices[goal["good"]])
        if pay < cost:
            out.append((r.get("id", ""), "pays %d, and %d %s cost %d at the base price (a market may ask several times "
                        "that): whoever does it loses money. Raise reward.pay" % (pay, count, goal["good"], cost)))
    return out
