"""Regenerate the generated tables of docs/CONFIG_SCHEMA.md (§11 knobs, §12 RNG streams, §13 rules)
from data/config/schema.json, so the doc can never drift from the data.

Usage:  python -I tools/config_docs.py [--check]
--check exits 1 if the doc is out of date (CI), otherwise the doc is rewritten in place.
"""
import json, os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
DOC = os.path.join(ROOT, "docs", "CONFIG_SCHEMA.md")
schema = json.load(open(os.path.join(ROOT, "data/config/schema.json"), encoding="utf-8"))
knobs = schema["knobs"]

stream_of = {}
for s in schema["rng_streams"]:
    for k in s["knobs"]:
        stream_of.setdefault(k, []).append(s["stream"])


def num(v):
    return repr(v)


def range_col(k):
    t = k["type"]
    if t == "seed":
        return "`random` or u64"
    if t == "biome_set":
        return "`all` or biome ids"
    if t == "bool":
        out = ""
    elif t in ("enum", "set"):
        un = set(k.get("unavailable", []))
        out = " \\| ".join(f"~~{o}~~" if o in un else str(o) for o in k["options"])
    else:
        lo, hi = k["range"]
        out = f"{num(lo)}..{num(hi)}"
        if "supported_range" in k:
            out += f" (tested {num(k['supported_range'][0])}..{num(k['supported_range'][1])})"
    if "unit" in k:
        out += f" ({k['unit']})"
    return out


def knob_row(k):
    doc = k["doc"]
    if "owner_decision" in k:
        doc += f" **[owner #{k['owner_decision']}]**"
    if k.get("live"):
        doc += " *(live)*"
    if k.get("scope", "world") != "world":
        doc += f" *(scope: {k['scope']})*"
    if k.get("milestone"):
        doc += f" *(arrives {k['milestone']})*"
    if k.get("presets"):
        doc += " Presets: " + "; ".join(
            f"{o} = " + ", ".join(f"`{kk}={json.dumps(vv)}`" for kk, vv in w.items()) for o, w in k["presets"].items()) + "."
    return (f"| `{k['key']}` | {k['type']} | {range_col(k)} | `{json.dumps(k['default'])}` | {k['tier']} | "
            f"{', '.join(k['read_by'])} | {', '.join(stream_of.get(k['key'], [])) or '-'} | {doc} |")


def sec11():
    tiers = {t: sum(1 for k in knobs if k["tier"] == t) for t in ("basic", "advanced", "hidden")}
    live = sum(1 for k in knobs if k.get("live"))
    scopes = {s: sum(1 for k in knobs if k.get("scope", "world") == s) for s in ("world", "player", "machine")}
    out = ["## 11. Knob reference (generated from `schema.json`)", "",
           f"Schema version {schema['schema_version']}. There are {len(knobs)} knobs: {tiers['basic']} basic, "
           f"{tiers['advanced']} advanced and {tiers['hidden']} hidden ({live} flagged *live*, changeable during play). "
           f"By scope: {scopes['world']} world, {scopes['player']} player, {scopes['machine']} machine (§3). "
           "Strikethrough options are declared but unavailable.", ""]
    for g in schema["groups"]:
        ks = [k for k in knobs if k["group"] == g["id"]]
        if not ks:
            continue
        out += [f"### {g['label']} (`{g['id']}`)", "", g["doc"], "",
                "| Key | Type | Range / options | Default | Tier | Read by | RNG streams | Description |",
                "|---|---|---|---|---|---|---|---|"]
        out += [knob_row(k) for k in ks]
        out.append("")
    if schema.get("option_migrations") or schema.get("requested_aliases"):
        out += ["### Option migrations and aliases", "",
                "Old option names are rewritten on load (§5.4). Aliases are names other design docs requested; they "
                "resolve to the listed knob and are never written.", "",
                "| Knob or alias | Since schema | Mapping |", "|---|---|---|"]
        for key, m in schema.get("option_migrations", {}).items():
            out.append(f"| `{key}` | {m['since_schema']} | " + ", ".join(f"{a} → {b}" for a, b in m["map"].items()) + " |")
        for a, b in schema.get("requested_aliases", {}).items():
            out.append(f"| `{a}` (alias) | - | → `{b}` |")
        out.append("")
    return out


def sec12():
    out = ["## 12. RNG stream registry (generated)", "",
           "`world.seed` is the root of every stream and is deliberately not listed against one. Each stream below maps to "
           "at least one knob (lint L1). **Side**: `sim` streams are drawn by Chronicle through the C++ `Stream` constants "
           "listed (SIM_CONTRACT §4.3; lint L10 checks the two lists agree); `planner` streams are drawn by content "
           "planners from a plan seed that Chronicle derives on the listed `CNT_*` constant; `local` streams are the "
           "Bubble's `LocalRng`, outside the determinism contract (Invariant 2) but still parameterised.", "",
           "| Stream | Side | C++ `Stream` constants | Knobs that parameterise it | Note |",
           "|---|---|---|---|---|"]
    for s in schema["rng_streams"]:
        en = ", ".join(s.get("enum", [])) or "-"
        out.append(f"| `{s['stream']}` | {s.get('side', 'sim')} | {en} | "
                   f"{', '.join('`' + k + '`' for k in s['knobs'])} | {s.get('doc', '')} |")
    out.append("")
    return out


def cond(c, top=True):
    if "all" in c:
        s = " AND ".join(cond(x, False) for x in c["all"])
        return s if top else f"({s})"
    if "any" in c:
        s = " OR ".join(cond(x, False) for x in c["any"])
        return f"({s})"
    if "not" in c:
        return f"NOT {cond(c['not'], False)}"
    return f"`{c['k']} {c['op']} {json.dumps(c['v'])}`"


def sec13():
    out = ["## 13. Validation rules (generated)", "",
           "| Id | Severity | Fires when | Message / action |", "|---|---|---|---|"]
    for r in schema["rules"]:
        msg = r["message"]
        if r.get("suggest"):
            msg += " Suggest: " + ", ".join(f"`{k}={json.dumps(v)}`" for k, v in r["suggest"].items())
        if r.get("auto"):
            msg += f" Auto: `{r['auto']}`."
        out.append(f"| {r['id']} | {r['severity']} | {cond(r['when'])} | {msg} |")
    out.append("")
    return out


def main():
    text = open(DOC, encoding="utf-8").read()
    a = text.index("## 11. Knob reference")
    b = text.index("## 14. Open items")
    new = text[:a] + "\n".join(sec11() + sec12() + sec13()) + "\n" + text[b:]
    if "--check" in sys.argv:
        if new != text:
            print("CONFIG_SCHEMA.md §11-§13 out of date: run python -I tools/config_docs.py")
            sys.exit(1)
        print("CONFIG_SCHEMA.md §11-§13 up to date")
        return
    open(DOC, "w", encoding="utf-8", newline="\n").write(new)
    print("CONFIG_SCHEMA.md §11-§13 regenerated")


main()
