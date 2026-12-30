#!/usr/bin/env python3
"""config_reach: the New Journey menu must not offer a rule nothing reads (lane c-config, docs/slice/config/README.md).

Every knob in data/config/schema.json carries `reach`:
  live       something the player meets reads it: the valley, the inn, the hamlet, combat, or the menu's own
             history page. It must name `proof`: headless tests (res:// paths) that show two values giving two
             observable results; each must exist, mention the knob, and be registered in the core headless list
             (tools/ci/run_godot_headless_ci.ps1, which the Linux runner parses too).
  chronicle  the Chronicle (the realm's history, map and people) draws on it. Its C++ must reference the knob
             (`KnobId::<id>` in chronicle/src outside the kBind table, whose constants "none ... is drawn yet").
             tests/config_live/test_config_chronicle_reach.gd grows two worlds per knob and checks they differ.
  pending    nothing the player meets reads it yet. The menu does not offer it (M6SchemaConfig.is_offered).
             `reach_waits_on` (optional) says what it waits for.

The menu offers a knob when its tier is not "hidden" and its reach is live or chronicle.

The country round Belorgard (the region: game/world/region/ and cloud F's settlements) is built only when the region
flag is on (ValleyWorld `opts.region` / REALM_REGION=1; New Journey does not set it yet). A knob the region reads
carries, beside its `reach` (what it does with the region off, the shipped default):
  reach_region  "live": with the region on, two values give two different countries on the valley path.
  proof_region  headless tests that show it (same rules as `proof`). With the region on the menu also offers these
                knobs (M6SchemaConfig.is_offered asks JourneyPlaces.region_on()).

A hidden-tier knob without `reach` (one appended by another lane, e.g. `start.place`) is counted pending, with a
warning: it is never offered, so nothing misleads the player.

  python -I -B tools/config_reach/config_reach.py check  [--root DIR] [--json OUT]   exit 1 on any error
  python -I -B tools/config_reach/config_reach.py report [--root DIR]                the table, by reach

Errors (fail the check):
  R1 a knob without a valid `reach`
  R2 a live knob without `proof`, or a proof that does not exist, does not mention the knob, or is not in the core list
  R3 a live knob nothing in game/ reads (no literal outside tests, the menu, tools and the knob registries)
  R4 a chronicle knob the Chronicle does not reference (macros: a target of `writes` that is not offered)
  R5 a pending knob that carries `proof` (claims of a test for a knob that is not live)
  R6 a `reach_region` other than "live", or a region-live knob whose `proof_region` is missing, absent, silent
     about the knob or not in the core list, or that nothing under game/world/ reads
  R7 a choice (one value of an enum or set) New Journey lists that no reader tells from the others: see dead_options
  R8 an entry of data/ui/out_of_play.json (knobs, knob_options, country_knobs, knob_needs) that names no rule or
     choice, gives no reason, or waits for something the page does not offer
  R9 a setting the page offers (the wide country's too) without its line in data/config/journey_words.json, or with one
     that is too short, too long for the page (LINE_MAX) or speaks of keys, files or modules
  R10 a line that claims the valley (`seen: valley`, or the word itself) for a setting only the history reads: such a
     setting is `realm`, `chronicle` or `crown`; `country` is for settings met only in the wide country
  R11 the first page (`first_page`): eight settings, each offered, met walking, named, with choices that hold its default
     and values it takes
  R12 a rule key read in code (out of the journey's overrides, through a *KNOB* / *OVERRIDE* constant, or named by a
     `knob_key` / `override_key` of a data file) that the schema lacks. Those kept on the game's side for now stand in
     tools/config_reach/off_schema_keys.json with a reason; that list may only shrink (a row nobody reads, or whose key
     the schema has by now, fails too)
Warnings: W1 a pending knob that has a reader in game/ or chronicle/src (a candidate to make live; not one whose
             `reach_waits_on` begins "never:", which another page already answers).
          W2 a hidden-tier knob without `reach` (counted pending).
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

REACHES = ("live", "chronicle", "pending")
SCHEMA = "data/config/schema.json"
CI_TABLE = "tools/ci/run_godot_headless_ci.ps1"
WORLDGEN = "chronicle/src/worldgen.cpp"
# Files that list knob keys without acting on them (registries, validators, menus, defaults), and test folders.
NOT_READERS = (
    "game/scenes/menu/",
    "game/core/config_override_validator.gd",
    "game/core/game_session.gd",
    "game/combat/combat_data.gd",
    "game/people/people_data.gd",
    "game/core/l10n_string_table.gd",
)


def ident(key: str) -> str:
    s = re.sub(r"[^A-Za-z0-9]", "_", key)
    return "k_" + s if s[0].isdigit() else s


def load_schema(root: str) -> dict:
    with open(os.path.join(root, SCHEMA), encoding="utf-8") as f:
        return json.load(f)


OUT_OF_PLAY = "data/ui/out_of_play.json"


def out_of_play(root: str) -> dict:
    """data/ui/out_of_play.json: `knobs` nothing a player meets reads, `knob_options` (single choices likewise),
    `country_knobs` (met only in the wide country), `knob_needs` (wait for another rule)."""
    try:
        with open(os.path.join(root, OUT_OF_PLAY), encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    return {k: (d.get(k) or {}) for k in ("knobs", "knob_options", "country_knobs", "knob_needs")}


_OOP = out_of_play(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def offered(kd: dict, region: bool = False, oop: dict | None = None) -> bool:
    o = _OOP if oop is None else oop
    if kd.get("tier") == "hidden" or kd.get("key") in o["knobs"]:
        return False
    if kd.get("key") in o["country_knobs"]:
        return region
    return kd.get("reach") in ("live", "chronicle") or (region and kd.get("reach_region") == "live")


def options_of(kd: dict, oop: dict | None = None) -> list:
    """The choices New Journey lists for an enum or set knob (M6SchemaConfig.offered_options)."""
    off = set(kd.get("unavailable") or []) | set((_OOP if oop is None else oop)["knob_options"].get(kd["key"], {}))
    return [o for o in kd.get("options") or [] if o not in off]


WORDS = "data/config/journey_words.json"
SEEN = ("valley", "realm", "crown", "chronicle", "country")
LINE_MIN, LINE_MAX = 20, 150
FIRST_PAGE = 8
_JARGON = re.compile(r"[a-z]+_[a-z_]+|[a-z]\.[a-z]|/|\bknob|\bsim\b|\bRNG\b|\bNPC|§|\bM\d")


def words_of(root: str) -> dict:
    try:
        with open(os.path.join(root, WORDS), encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def _takes(kd: dict, v, oop: dict) -> bool:
    t = kd.get("type")
    if t == "bool":
        return isinstance(v, bool)
    if t == "enum":
        return v in options_of(kd, oop)
    if t in ("int", "float") and isinstance(v, (int, float)) and not isinstance(v, bool):
        lo, hi = kd.get("range", [v, v])
        return lo <= v <= hi and (t == "float" or float(v).is_integer())
    return False


def word_errors(doc: dict, knobs: list, readers_of: dict, oop: dict) -> list:
    """R9 to R11: `doc` is journey_words.json, `readers_of` {key: files in game/ that read it}."""
    out = []
    rules = doc.get("rules") or {}
    by_key = {k["key"]: k for k in knobs}
    for key in rules:
        if key not in by_key:
            out.append(f"R9 {WORDS}: no such setting {key!r}")
    for kd in knobs:
        key = kd["key"]
        if not offered(kd, True, oop):
            continue
        row = rules.get(key) or {}
        line = str(row.get("line", "")).strip()
        seen = row.get("seen")
        if not LINE_MIN <= len(line) <= LINE_MAX:
            out.append(f"R9 {key}: needs one line of {LINE_MIN} to {LINE_MAX} letters in {WORDS} on what a player will see of it (has {len(line)})")
            continue
        if _JARGON.search(line):
            out.append(f"R9 {key}: its line speaks to the people who write the game: {line!r}")
        if seen not in SEEN:
            out.append(f"R9 {key}: `seen` must be one of {', '.join(SEEN)} (got {seen!r})")
            continue
        if not readers_of.get(key) and (seen == "valley" or "valley" in line.lower()):
            out.append(f"R10 {key}: only the realm's history reads it, yet its line claims the valley")
        in_country = key in oop["country_knobs"] or not offered(kd, False, oop)
        if (seen == "country") != in_country:
            out.append(f"R10 {key}: `seen: country` is for settings met only in the wide country (it is {'' if in_country else 'not '}one)")
    first = doc.get("first_page") or []
    if len(first) != FIRST_PAGE or len({r.get("key") for r in first}) != FIRST_PAGE:
        out.append(f"R11 {WORDS}: the first page holds {FIRST_PAGE} settings (has {len(first)})")
    for r in first:
        kd = by_key.get(r.get("key"))
        if kd is None or not offered(kd, False, oop) or (rules.get(kd["key"]) or {}).get("seen") != "valley":
            out.append(f"R11 first page: {r.get('key')!r} is not a setting the page offers and a player meets walking")
            continue
        vals = [c.get("value") for c in r.get("choices", [])]
        if not str(r.get("name", "")).strip() or len(vals) < 2 or any(not str(c.get("text", "")).strip() for c in r["choices"]):
            out.append(f"R11 {kd['key']}: needs a name and two or more choices with their words")
        if kd["default"] not in vals:
            out.append(f"R11 {kd['key']}: none of its choices is what a journey starts with ({kd['default']!r})")
        for v in vals:
            if not _takes(kd, v, oop):
                out.append(f"R11 {kd['key']}: it does not take the choice {v!r}")
    return out


def cpp_texts(root: str) -> str:
    out = []
    d = os.path.join(root, "chronicle/src")
    for fn in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if fn.endswith((".cpp", ".h")) and fn not in ("rules.cpp", "knobs.cpp", "knob_ids.h"):
            out.append(open(os.path.join(d, fn), encoding="utf-8").read())
    return "\n".join(out)


def dead_options(root: str, kd: dict, reader_texts: list, cpp: str, in_chronicle: bool, oop: dict) -> list:
    """The listed choices of `kd` no reader tells apart. A choice is read when
      - the schema gives it a number (`values`) no other listed choice shares, and the knob has a reader;
      - a file that reads the knob names it, or the Chronicle compares with it (`== "x"`, `KnobId::k, "x"`);
      - a data file whose rows are the choices holds it (`options_in`: a repo path, where the reader looks it up);
      - it is the one the reader falls to when it is none of the others: the default, or `option_rest`."""
    opts = options_of(kd, oop)
    vals = kd.get("values") or {}
    data = ""
    for rel in kd.get("options_in") or []:
        p = os.path.join(root, rel)
        data += open(p, encoding="utf-8").read() if os.path.isfile(p) else ""
    rest = kd.get("option_rest", kd.get("default") if kd["type"] == "enum" else None)
    has_reader = bool(reader_texts) or in_chronicle
    out = []
    for o in opts:
        lit = '"%s"' % o
        if o == rest and has_reader:
            continue
        if o in vals and has_reader and sum(1 for x in opts if vals.get(x) == vals[o]) == 1:
            continue
        if any(lit in t for t in reader_texts) or lit in data:
            continue
        if in_chronicle and re.search(r'(==\s*|KnobId::%s,\s*)%s' % (ident(kd["key"]), re.escape(lit)), cpp):
            continue
        out.append(o)
    return out


def _proof_errors(root: str, key: str, proof, core: set, field: str, code: str) -> list:
    out = []
    if not isinstance(proof, list) or not proof:
        return [f"{code} {key}: needs `{field}` (headless tests that show its effect)"]
    for res in proof:
        p = res_to_path(root, str(res))
        if not p or not os.path.exists(p):
            out.append(f"{code} {key}: {field} {res} does not exist")
            continue
        if key not in open(p, encoding="utf-8", errors="replace").read():
            out.append(f"{code} {key}: {field} {res} never mentions the knob")
        if res not in core:
            out.append(f"{code} {key}: {field} {res} is not in the core list ({CI_TABLE})")
    return out


def core_scripts(root: str) -> set:
    """res:// scripts named in the .ps1's core $godotSuites table (the block before the full-profile additions)."""
    path = os.path.join(root, CI_TABLE)
    if not os.path.exists(path):
        return set()
    text = open(path, encoding="utf-8").read()
    start = text.find("$godotSuites = @(")
    end = text.find("$godotSuites += @(", start)
    block = text[start:end if end > start else len(text)] if start >= 0 else ""
    return set(re.findall(r'Script\s*=\s*"(res://[^"]+)"', block))


def chronicle_refs(root: str) -> set:
    """KnobId identifiers the Chronicle's C++ uses, minus the kBind table (bound, never drawn)."""
    out = set()
    src_dir = os.path.join(root, "chronicle/src")
    if not os.path.isdir(src_dir):
        return out
    for fn in sorted(os.listdir(src_dir)):
        if not fn.endswith(".cpp") or fn in ("rules.cpp", "knobs.cpp"):
            continue                       # validation and the table itself are not effects
        text = open(os.path.join(src_dir, fn), encoding="utf-8").read()
        a = text.find("kBind[]")
        if a >= 0:
            b = text.find("};", a)
            text = text[:a] + text[b:]
        out.update(re.findall(r"KnobId::([A-Za-z0-9_]+)", text))
    return out


def gd_texts(root: str) -> dict:
    """{repo-relative path: text} of game/**/*.gd that may read knobs (no tests, menus, registries)."""
    out = {}
    base = os.path.join(root, "game")
    for dp, dns, fns in os.walk(base):
        dns[:] = [d for d in dns if d not in (".godot", "tests", "tools", "bin")]
        for fn in fns:
            if not fn.endswith(".gd") or fn.startswith("test_"):
                continue
            rel = os.path.relpath(os.path.join(dp, fn), root).replace(os.sep, "/")
            if rel.startswith(NOT_READERS):
                continue
            out[rel] = open(os.path.join(dp, fn), encoding="utf-8", errors="replace").read()
    return out


_LIT = re.compile(r'["\']([A-Za-z0-9_]+(?:\.[A-Za-z0-9_]+)+)["\']')


_PREFIX = re.compile(r'["\']([A-Za-z0-9_]+\.)["\']\s*\+')
_WORD = re.compile(r'["\']([A-Za-z0-9_]+)["\']')


def literal_index(texts: dict) -> dict:
    """{quoted dotted literal: [files]} over `texts`. A file that builds keys from a group prefix
    (`"settlement." + k`) counts as naming `prefix + word` for every quoted bare word in it."""
    idx = {}
    for p in sorted(texts):
        lits = set(_LIT.findall(texts[p]))
        for pre in set(_PREFIX.findall(texts[p])):
            lits.update(pre + w for w in _WORD.findall(texts[p]))
        for lit in lits:
            idx.setdefault(lit, []).append(p)
    return idx


def readers(key: str, index: dict) -> list:
    return list(index.get(key, []))


def res_to_path(root: str, res: str) -> str:
    return os.path.join(root, "game", res[len("res://"):]) if res.startswith("res://") else ""


_KEY = r'["\']([a-z_]+\.[a-z0-9_]+)["\']'
_READS = (
    re.compile(r'\b(?:ov|_ov|\w*overrides\w*|\w*knobs|rules)\b(?:\([^()\n]*\))?(?:\s+as\s+Dictionary\))?\s*(?:\.(?:get|has)\(\s*|\[\s*)' + _KEY),
    re.compile(r'\bknob(?:_of|_value|_f|_i)?\([^\n]*?' + _KEY),
    re.compile(r'\bconst\s+\w*(?:KNOB|OVERRIDE)\w*\s*(?::\s*\w+\s*)?:?=\s*&?' + _KEY),
    re.compile(r'["\'](?:knob_key|override_key)["\']\s*[,:]\s*' + _KEY),
)
OFF_SCHEMA = "tools/config_reach/off_schema_keys.json"


def read_keys(root: str, texts: dict) -> dict:
    """{rule key: [files]}: the dotted keys code reads out of a journey's rules, and those data files name for it."""
    out = {}
    docs = dict(texts)
    for dp, dns, fns in os.walk(os.path.join(root, "data")):
        dns[:] = [d for d in dns if d != "packs"]
        for fn in fns:
            if fn.endswith(".json"):
                p = os.path.join(dp, fn)
                docs[os.path.relpath(p, root).replace(os.sep, "/")] = open(p, encoding="utf-8", errors="replace").read()
    for p in sorted(docs):
        text = docs[p]
        if p.endswith(".gd"):
            text = "\n".join(l for l in text.split("\n") if not l.lstrip().startswith("#"))
        for rx in (_READS if p.endswith(".gd") else _READS[3:]):
            for m in rx.finditer(text):
                if p not in out.setdefault(m[1], []):
                    out[m[1]].append(p)
    return out


def off_schema_errors(root: str, schema: dict, texts: dict) -> list:
    known = {k["key"] for k in schema.get("knobs", [])} | set(schema.get("renamed") or {}) | set(schema.get("requested_aliases") or {})
    groups = {k.split(".")[0] for k in known}
    p = os.path.join(root, "data/config/client_prefs.json")
    if os.path.isfile(p):
        known |= {r.get("key") for r in json.load(open(p, encoding="utf-8")).get("prefs", []) if isinstance(r, dict)}
    p = os.path.join(root, OFF_SCHEMA)
    kept = json.load(open(p, encoding="utf-8"))["keys"] if os.path.isfile(p) else {}
    found = {k: v for k, v in read_keys(root, texts).items() if k.split(".")[0] in groups and k not in known}
    out = [f"R12 {k}: read by {', '.join(v)}, but the schema has no such key" for k, v in sorted(found.items()) if k not in kept]
    for k, why in sorted(kept.items()):
        if k not in found:
            out.append(f"R12 {OFF_SCHEMA}: {k} is read by nothing, or stands in the schema by now; take its row out")
        elif len(str(why)) < 12:
            out.append(f"R12 {OFF_SCHEMA}: {k} has no reason")
    return out


def check(root: str) -> dict:
    schema = load_schema(root)
    knobs = schema.get("knobs", [])
    by_key = {k["key"]: k for k in knobs}
    core = core_scripts(root)
    crefs = chronicle_refs(root)
    texts = gd_texts(root)
    index = literal_index(texts)
    cpp = cpp_texts(root)
    oop = out_of_play(root)
    errors, warnings, rows = [], [], []
    for kd in knobs:
        key = kd["key"]
        reach = kd.get("reach")
        rd = readers(key, index)
        row = {"key": key, "tier": kd.get("tier"), "reach": reach, "offered": offered(kd, False, oop), "readers": rd,
               "proof": kd.get("proof", []), "waits_on": kd.get("reach_waits_on", ""),
               "reach_region": kd.get("reach_region", ""), "offered_region": offered(kd, True, oop)}
        rows.append(row)
        if kd.get("type") in ("enum", "set") and row["offered_region"]:
            row["options"] = options_of(kd, oop)
            for o in dead_options(root, kd, [texts[p] for p in rd], cpp, ident(key) in crefs, oop):
                errors.append(f"R7 {key}: nothing tells the choice '{o}' from the others (read it, or list it with its reason "
                              f"under knob_options in {OUT_OF_PLAY})")
            if kd["type"] == "enum" and len(row["options"]) < 2:
                errors.append(f"R7 {key}: fewer than two choices are left; take the whole rule off instead")
        if reach is None and kd.get("tier") == "hidden":
            warnings.append(f"W2 {key}: hidden and without `reach` (counted pending; give it one when it is shown)")
            row["reach"] = "pending"
            continue
        if reach not in REACHES:
            errors.append(f"R1 {key}: reach must be one of {', '.join(REACHES)} (got {reach!r})")
            continue
        proof = kd.get("proof", [])
        if "reach_region" in kd:
            if kd["reach_region"] != "live":
                errors.append(f"R6 {key}: reach_region must be \"live\" when given (got {kd['reach_region']!r})")
            else:
                errors.extend(_proof_errors(root, key, kd.get("proof_region"), core, "proof_region", "R6"))
                if not any(r.startswith("game/world/") for r in rd):
                    errors.append(f"R6 {key}: reach_region live, but nothing under game/world/ reads it")
        elif "proof_region" in kd:
            errors.append(f"R6 {key}: names proof_region without reach_region")
        if reach == "live":
            if not isinstance(proof, list) or not proof:
                errors.append(f"R2 {key}: a live knob needs `proof` (headless tests that show its effect)")
            else:
                errors.extend(_proof_errors(root, key, proof, core, "proof", "R2"))
            if not rd:
                errors.append(f"R3 {key}: marked live, but nothing in game/ reads it")
        elif reach == "chronicle":
            if kd.get("type") == "macro":
                for stop in kd.get("writes", []):
                    for tk in (stop.get("set", {}) if isinstance(stop, dict) else {}):
                        if tk not in by_key or by_key[tk].get("reach") not in ("live", "chronicle"):
                            errors.append(f"R4 {key}: the slider writes {tk}, which nothing reads")
            elif ident(key) not in crefs:
                errors.append(f"R4 {key}: marked chronicle, but the Chronicle never references KnobId::{ident(key)}")
        else:
            if proof:
                errors.append(f"R5 {key}: pending, yet it names proof {proof}")
            if (rd or ident(key) in crefs) and kd.get("reach_region") != "live" and not str(kd.get("reach_waits_on", "")).startswith("never:"):
                warnings.append(f"W1 {key}: pending, but read by {', '.join(rd) or 'chronicle/src'} (a candidate to make live)")
    for sect in ("knobs", "knob_options", "country_knobs", "knob_needs"):
        for key, why in oop[sect].items():
            base, _, opt = key.partition("=")
            kd = by_key.get(base)
            if kd is None or (opt and opt not in (kd.get("options") or [])):
                errors.append(f"R8 {OUT_OF_PLAY} {sect}: no such rule or choice {key!r}")
            elif sect == "knob_options":
                for o, w in why.items():
                    if o not in (kd.get("options") or []) or len(str(w)) < 12:
                        errors.append(f"R8 {OUT_OF_PLAY} {sect}: {key}={o} is no choice of that rule, or has no reason")
            elif sect == "knob_needs":
                for other, vs in (why.get("when") or {}).items():
                    if other not in by_key or not offered(by_key[other], True, oop) or not set(vs) <= set(options_of(by_key[other], oop)):
                        errors.append(f"R8 {OUT_OF_PLAY} {sect}: {key} waits for {other}={vs}, which New Journey does not offer")
                if not why.get("when") or len(str(why.get("why", ""))) < 12:
                    errors.append(f"R8 {OUT_OF_PLAY} {sect}: {key} needs `when` and a `why`")
            elif len(str(why)) < 12:
                errors.append(f"R8 {OUT_OF_PLAY} {sect}: {key} has no reason")
    if os.path.isfile(os.path.join(root, WORDS)) or os.path.isfile(os.path.join(root, "game/scenes/menu/journey_words.gd")):
        errors.extend(word_errors(words_of(root), knobs, {r["key"]: r["readers"] for r in rows}, oop))
    errors.extend(off_schema_errors(root, schema, texts))
    counts = {r: sum(1 for x in rows if x["reach"] == r) for r in REACHES}
    counts["offered"] = sum(1 for x in rows if x["offered"])
    counts["options"] = sum(len(x.get("options", [])) for x in rows if x["offered"])
    counts["region_live"] = sum(1 for x in rows if x["reach_region"] == "live")
    counts["offered_region"] = sum(1 for x in rows if x["offered_region"])
    return {"errors": errors, "warnings": warnings, "counts": counts, "rows": rows}


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("cmd", choices=("check", "report"))
    ap.add_argument("--root", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")))
    ap.add_argument("--json", default="")
    a = ap.parse_args(argv)
    res = check(a.root)
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as f:
            json.dump(res, f, indent=2)
    c = res["counts"]
    if a.cmd == "report":
        for reach in REACHES:
            print(f"== {reach} ({c[reach]})")
            for r in res["rows"]:
                if r["reach"] == reach:
                    extra = ", ".join(r["proof"]) if reach == "live" else r["waits_on"]
                    if r["reach_region"]:
                        extra = ("[region on: live] " + extra).strip()
                    print(f"  {r['key']:<36} {r['tier']:<9} {'offered' if r['offered'] else 'not offered':<12} {extra}")
    for w in res["warnings"]:
        print("warning:", w)
    for e in res["errors"]:
        print("error:", e)
    print(f"config_reach: {c['live']} live, {c['chronicle']} chronicle, {c['pending']} pending; "
          f"{c['offered']} offered by the menu with {c['options']} choices ({c['offered_region']} with the region on, {c['region_live']} region-live); "
          f"{len(res['errors'])} errors, {len(res['warnings'])} warnings")
    return 1 if res["errors"] else 0


if __name__ == "__main__":
    sys.exit(main())
