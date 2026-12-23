#!/usr/bin/env python3
"""Surfacing coverage lint (OFFLOAD JOB-033, docs/SURFACING.md).

GAME_PLAN 7.1 ranks "emergence nobody notices" as risk 1, and pillar P3 says a simulation variable may exist only
if the player can perceive it. data/surfacing/channels.json maps every Deed kind, every Situation kind (each stage
of its clock ladder, and its close) and every world Event kind to the channels where a player can notice it, with
an urgency and a plain-English example. This tool checks that table against the files that define those things:

  - DeedKind enum in docs/SIM_CONTRACT.md (section 10.1), plus every `judgement.deeds` key in
    data/dialogue/deed_surfacing.json
  - every Situation kind in data/quests/situation_kinds.json, with the stages of its ladder from
    data/quests/clocks.json
  - EventKind enum in docs/SIM_CONTRACT.md (section 6.12); without a contract, the `major_world_events` list in
    channels.json itself
  - the `notice_only_events` block of channels.json: events the game raises in the notice feed alone (from a deed),
    with no Chronicle EventKind and no digest; each needs a reason and must not name a real EventKind

Nothing is hardcoded about those lists: they are read from the files. What this tool does own is the channel and
urgency vocabulary (REQUIRED_CHANNELS, REQUIRED_URGENCIES), which channels.json must declare.

Errors (fail --strict):
  E01 an item in a source list has no entry           E02 an entry names an id no source defines
  E03 an entry has no non-dialogue channel            E04 an unknown channel id
  E05 an invalid urgency                              E06 an entry has no example
  E07 urgency `now` without on_screen_notice, or on_screen_notice without `now`
  E08 urgency `next_visit` without news_on_arrival or notice_board (the feed has nowhere to queue it)
  E09 channels.json does not declare a required channel or urgency, or declares one twice
  E10 a covered_elsewhere / not_surfaced row is invalid (unknown target, empty reason)
  E11 a `now` entry has no valid toast text in themes/*/dialogue/notices.json (or a theme dialogue pack lacks notices.json);
      a theme other than the default is layered over the default theme's pack (no file, or "layer": "over_default")
  E12 a `notice_only_events` row is invalid (names a real EventKind, or has no reason)
Warnings (reported, never fail): W01 a channel nobody feeds; W02 a channel listed twice in one entry;
W03 a `now` entry with no `toast_when` (the feed cannot tell when to fire the toast);
W04 an entry in themes/*/dialogue/notices.json that does not match any `now` entry in channels.json.
Info: ids that cannot be checked because the contract (or its enum) is missing (I04), and text gaps in other data files (a chronicle_page event with no chronicle text of its own, a Situation kind on
the notice board with no notice or proclamation text), so the data owners can fill them.

Read-only. Python 3.11+ standard library only.
Exit codes: 0 report written (and, with --strict, no errors); 1 --strict and at least one error;
2 inputs could not be loaded (missing or malformed JSON, missing contract file).
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys

TOOL_VERSION = "1.0"
SURFACING_REL = "surfacing/channels.json"
JUDGEMENT_REL = "dialogue/deed_surfacing.json"
SITUATIONS_REL = "quests/situation_kinds.json"
CLOCKS_REL = "quests/clocks.json"
THEME_DOCS_GLOB = "themes/*/dialogue/documents.json"
THEME_NOTICES_GLOB = "themes/*/dialogue/notices.json"
THEME_DIALOGUE_GLOB = "themes/*/dialogue"
THEME_QUEST_TEXT_GLOB = "themes/*/quests/text_kinds.json"

# The channel and urgency vocabulary is this tool's spec (JOB-033, JOB-037). channels.json must declare each one,
# with a description, and may not use any other.
REQUIRED_CHANNELS = ["dialogue", "rumour", "notice_board", "price_board", "chronicle_page", "news_on_arrival",
                     "on_screen_notice", "voxel_change", "npc_behaviour", "map_marker"]
REQUIRED_URGENCIES = ["now", "next_visit", "background"]
TOAST = "on_screen_notice"
QUEUES = ("news_on_arrival", "notice_board")

ENUM_MARK = re.compile(r"<!--\s*enum\s+(\w+)\s*-->")
ENUM_PAIR = re.compile(r"\b(\d+)\s+([A-Za-z_][A-Za-z0-9_]*)")
LADDER_ID = re.compile(r"^\s*([a-z_][a-z0-9_]*)")


class InputError(Exception):
    pass


# ----------------------------------------------------------------------------------------------- loading
def load_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        raise InputError(f"missing file: {path}")
    except (json.JSONDecodeError, UnicodeDecodeError) as e:
        raise InputError(f"malformed JSON in {path}: {e}")


def parse_contract(path):
    """Every `<!-- enum Name -->` block, as {name: {ident: number}}, plus the event-kind aliases paragraph."""
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except FileNotFoundError:
        raise InputError(f"missing contract: {path}")
    lines = text.splitlines()
    enums = {}
    for i, line in enumerate(lines):
        m = ENUM_MARK.search(line)
        if not m:
            continue
        vals = {}
        j = i + 1
        while j < len(lines) and not lines[j].strip().startswith("```"):
            j += 1
        j += 1
        while j < len(lines) and not lines[j].strip().startswith("```"):
            body = lines[j].strip()
            if "(" in body and not ENUM_PAIR.match(body):
                j += 1   # header line such as "DeedKind (u16, append-only)"
                continue
            for num, ident in ENUM_PAIR.findall(body):
                vals[ident] = int(num)
            j += 1
        enums[m.group(1)] = vals
    aliases = set()
    for para in re.split(r"\n\s*\n", text):
        if para.lstrip().startswith("**Aliases**"):
            aliases.update(re.findall(r"`([A-Z][A-Za-z]+)`", para))
    return enums, aliases


def ladder_id(raw):
    m = LADDER_ID.match(raw) if isinstance(raw, str) else None
    return m.group(1) if m else None


def gather_sources(data_dir, contract_path, table):
    """Returns the source lists. Each list value is (id -> where it came from)."""
    src = {"deeds": {}, "situations": {}, "ladders": {}, "events": {}, "event_aliases": set(),
           "has_event_enum": False, "has_deed_enum": False, "notes": [], "notice_only": {}}
    if contract_path:
        enums, aliases = parse_contract(contract_path)
        src["has_deed_enum"] = bool(enums.get("DeedKind"))
        for name, num in sorted(enums.get("DeedKind", {}).items(), key=lambda kv: kv[1]):
            if num != 0:
                src["deeds"][f"deed.{name}"] = "SIM_CONTRACT DeedKind"
        ek = enums.get("EventKind", {})
        if ek:
            src["has_event_enum"] = True
            for name, num in sorted(ek.items(), key=lambda kv: kv[1]):
                if num != 0:
                    src["events"][f"event.{name}"] = "SIM_CONTRACT EventKind"
        src["event_aliases"] = aliases
        if not enums.get("DeedKind"):
            src["notes"].append("the contract has no DeedKind enum; deeds come from the judgement table only")
    if not src["has_event_enum"]:
        for name in table.get("major_world_events") or []:
            if isinstance(name, str):
                src["events"][f"event.{name}"] = "channels.json major_world_events"
        src["notes"].append("no EventKind enum; world events come from channels.json major_world_events")
    # Notice-feed-only events: raised by the game session from a deed, never written to the Chronicle. They must be
    # mapped like any event (E01), and check() refuses one that shadows a real EventKind (E12).
    notice_only = table.get("notice_only_events") or {}
    if isinstance(notice_only, dict):
        for name, reason in notice_only.items():
            if isinstance(name, str):
                key = f"event.{name}"
                src["notice_only"][key] = reason
                src["events"].setdefault(key, "channels.json notice_only_events")

    judg = load_json(os.path.join(data_dir, JUDGEMENT_REL))
    rows = ((judg.get("judgement") or {}).get("deeds") or {}) if isinstance(judg, dict) else {}
    for key in rows:
        if isinstance(key, str) and key.startswith("deed."):
            src["deeds"].setdefault(key, "deed_surfacing.json judgement")

    sk = load_json(os.path.join(data_dir, SITUATIONS_REL))
    kinds = sk.get("kinds") if isinstance(sk, dict) else None
    if isinstance(kinds, dict):
        kinds = [dict(v, id=k) for k, v in kinds.items() if isinstance(v, dict)]
    for k in kinds or []:
        if isinstance(k, dict) and isinstance(k.get("id"), str):
            src["situations"][k["id"]] = ladder_id(k.get("ladder"))

    clocks_path = os.path.join(data_dir, CLOCKS_REL)
    if os.path.exists(clocks_path):
        clocks = load_json(clocks_path)
        for lad in (clocks.get("ladders") or []) if isinstance(clocks, dict) else []:
            if isinstance(lad, dict) and isinstance(lad.get("id"), str):
                src["ladders"][lad["id"]] = [s.get("id") for s in lad.get("stages") or []
                                             if isinstance(s, dict) and isinstance(s.get("id"), str)]
    else:
        src["notes"].append(f"{CLOCKS_REL} not found; Situation stages are not checked against ladders")
    return src


# ----------------------------------------------------------------------------------------------- checking
class Report:
    def __init__(self):
        self.errors, self.warnings, self.info = [], [], []

    def err(self, code, item, msg):
        self.errors.append((code, item, msg))

    def warn(self, code, item, msg):
        self.warnings.append((code, item, msg))

    def note(self, code, item, msg):
        self.info.append((code, item, msg))


def iter_entries(table):
    """Yields (category, item_id, entry) for every surfacing entry in channels.json."""
    for key, entry in (table.get("deeds") or {}).items():
        yield "deeds", key, entry
    for kind, block in (table.get("situations") or {}).items():
        if not isinstance(block, dict):
            yield "situations", f"situation.{kind}", block
            continue
        for stage, entry in (block.get("stages") or {}).items():
            yield "situations", f"situation.{kind}/{stage}", entry
        if "closed" in block:
            yield "situations", f"situation.{kind}/closed", block["closed"]
    for key, entry in (table.get("world_events") or {}).items():
        yield "world_events", key, entry


def check(table, src):
    rep = Report()
    # --- vocabulary
    chans = table.get("channels")
    urgs = table.get("urgencies")
    chan_ids, urg_ids = [], []
    if isinstance(chans, dict):
        chan_ids = list(chans)
    elif isinstance(chans, list):
        chan_ids = [c.get("id") for c in chans if isinstance(c, dict)]
    if isinstance(urgs, dict):
        urg_ids = list(urgs)
    elif isinstance(urgs, list):
        urg_ids = [u.get("id") for u in urgs if isinstance(u, dict)]
    for need, have, what in ((REQUIRED_CHANNELS, chan_ids, "channel"), (REQUIRED_URGENCIES, urg_ids, "urgency")):
        for n in need:
            if n not in have:
                rep.err("E09", n, f"channels.json does not declare the required {what} '{n}'")
        for h in sorted({h for h in have if have.count(h) > 1}):
            rep.err("E09", h, f"{what} '{h}' is declared twice")
    known_chans = set(chan_ids)
    known_urgs = set(urg_ids)
    counting = set()
    for cid in chan_ids:
        spec = chans[cid] if isinstance(chans, dict) else next(c for c in chans if c.get("id") == cid)
        if not isinstance(spec, dict) or spec.get("counts_as_surfacing", cid != "dialogue"):
            counting.add(cid)
    # dialogue never counts, whatever the file says: the whole point is a second way in
    counting.discard("dialogue")

    # --- entries
    seen = {"deeds": set(), "situations": {}, "world_events": set()}
    feeds = {c: {"deeds": 0, "situations": 0, "world_events": 0} for c in chan_ids}
    urg_count = {u: 0 for u in urg_ids}
    items = []
    for cat, item, entry in iter_entries(table):
        if not isinstance(entry, dict):
            rep.err("E06", item, "entry is not an object")
            continue
        items.append((cat, item, entry))
        chl = entry.get("channels")
        if not isinstance(chl, list) or not chl:
            rep.err("E03", item, "no channels")
            chl = []
        for c in sorted({c for c in chl if chl.count(c) > 1}, key=str):
            rep.warn("W02", item, f"channel '{c}' listed twice")
        for c in dict.fromkeys(chl):
            if c not in known_chans:
                rep.err("E04", item, f"unknown channel '{c}'" + _hint(c, known_chans))
            else:
                feeds[c][cat] += 1
        if chl and not any(c in counting for c in chl):
            rep.err("E03", item, "no non-dialogue channel: only dialogue would ever surface this")
        u = entry.get("urgency")
        if u not in known_urgs:
            rep.err("E05", item, f"invalid urgency {u!r} (one of {', '.join(sorted(known_urgs))})")
        else:
            urg_count[u] += 1
        ex = entry.get("example")
        if not isinstance(ex, str) or not ex.strip():
            rep.err("E06", item, "no example of what the player sees")
        if u == "now" and TOAST not in chl:
            rep.err("E07", item, "urgency 'now' but no on_screen_notice channel")
        if u == "now" and not (isinstance(entry.get("toast_when"), str) and entry["toast_when"].strip()):
            rep.warn("W03", item, "urgency 'now' but no toast_when: the feed will toast it for everyone who can see it")
        if TOAST in chl and u != "now":
            rep.err("E07", item, f"on_screen_notice with urgency {u!r}: a toast is only for 'now'")
        if u == "next_visit" and not any(q in chl for q in QUEUES):
            rep.err("E08", item, "urgency 'next_visit' needs news_on_arrival or notice_board to queue into")
        if cat == "deeds":
            seen["deeds"].add(item)
        elif cat == "world_events":
            seen["world_events"].add(item)
        else:
            kind, _, stage = item[len("situation."):].partition("/")
            seen["situations"].setdefault(kind, set()).add(stage)

    # --- unknown ids
    for item in sorted(seen["deeds"] - set(src["deeds"])):
        if src["has_deed_enum"]:
            rep.err("E02", item, "not a DeedKind or judgement key" + _hint(item, src["deeds"]))
        else:
            rep.note("I04", item, "not a judgement key; cannot check it against DeedKind without --contract")
    for kind in sorted(set(seen["situations"]) - set(src["situations"])):
        rep.err("E02", f"situation.{kind}", "not a Situation kind in quests/situation_kinds.json"
                + _hint(kind, src["situations"]))
    for kind, stages in sorted(seen["situations"].items()):
        lad = src["situations"].get(kind)
        allowed = src["ladders"].get(lad)
        if kind not in src["situations"] or allowed is None:
            continue
        for st in sorted(stages - set(allowed) - {"closed"}):
            rep.err("E02", f"situation.{kind}/{st}", f"'{st}' is not a stage of the '{lad}' ladder "
                    f"({', '.join(allowed)})")
    elsewhere = table.get("covered_elsewhere") or {}
    exempt = table.get("not_surfaced") or {}
    for item in sorted(seen["world_events"] - set(src["events"])):
        if not src["has_event_enum"]:
            rep.note("I04", item, "not in major_world_events; cannot check it against EventKind without the contract")
            continue
        why = "an alias of the Deed kind; map it under deeds" if item.split(".", 1)[-1] in src["event_aliases"] \
            else "not an EventKind" + _hint(item, src["events"])
        rep.err("E02", item, why)

    for key, reason in sorted(src["notice_only"].items()):
        if src["events"].get(key) != "channels.json notice_only_events":
            rep.err("E12", key, f"notice_only_events names a real EventKind ({src['events'][key]}); map it as a world event")
        if not isinstance(reason, str) or not reason.strip():
            rep.err("E12", key, "notice_only_events needs a reason (who raises it, and why no EventKind)")

    # --- covered_elsewhere / not_surfaced
    for key, target in elsewhere.items():
        if key not in src["events"] and src["has_event_enum"]:
            rep.err("E10", key, "covered_elsewhere names an unknown EventKind")
        if target not in ("deeds", "situations"):
            rep.err("E10", key, f"covered_elsewhere target {target!r} must be 'deeds' or 'situations'")
        if key in seen["world_events"]:
            rep.err("E10", key, "both mapped in world_events and listed in covered_elsewhere")
    for key, reason in exempt.items():
        if key not in src["events"] and src["has_event_enum"]:
            rep.err("E10", key, "not_surfaced names an unknown EventKind")
        if not isinstance(reason, str) or not reason.strip():
            rep.err("E10", key, "not_surfaced needs a reason")
        else:
            rep.note("I01", key, f"exempt from surfacing: {reason}")

    # --- missing items
    for item in src["deeds"]:
        if item not in seen["deeds"]:
            rep.err("E01", item, f"no surfacing entry ({src['deeds'][item]})")
    for kind, lad in src["situations"].items():
        if kind not in seen["situations"]:
            rep.err("E01", f"situation.{kind}", "no surfacing entry (quests/situation_kinds.json)")
            continue
        stages = src["ladders"].get(lad)
        if stages is None and src["ladders"]:
            rep.err("E01", f"situation.{kind}", f"ladder {lad!r} is not in quests/clocks.json")
        for st in (stages or []) + ["closed"]:
            if st not in seen["situations"][kind]:
                rep.err("E01", f"situation.{kind}/{st}", "no surfacing entry for this stage")
    for item in src["events"]:
        if item not in seen["world_events"] and item not in elsewhere and item not in exempt:
            rep.err("E01", item, f"no surfacing entry ({src['events'][item]})")
    for name in table.get("major_world_events") or []:
        if f"event.{name}" not in seen["world_events"]:
            rep.err("E01", f"event.{name}", "listed in major_world_events but not mapped in world_events")

    # --- unfed channels
    for c in chan_ids:
        if sum(feeds[c].values()) == 0:
            rep.warn("W01", c, "no item feeds this channel")
    return rep, feeds, urg_count, items


def _hint(name, pool):
    import difflib
    close = difflib.get_close_matches(str(name), sorted(pool), n=1, cutoff=0.75)
    return f" (did you mean '{close[0]}'?)" if close else ""


def _default_theme(data_dir):
    """The default theme's id (data/packs/registries.json theme.default; "fantasy" when it is not there)."""
    p = os.path.join(data_dir, "packs", "registries.json")
    try:
        with open(p, encoding="utf-8") as f:
            return str(json.load(f).get("theme", {}).get("default", "fantasy"))
    except (OSError, ValueError, AttributeError):
        return "fantasy"


def check_notices(data_dir, items, rep):
    """Validate that every theme dialogue pack defines non-empty toast text in notices.json for every `now` entry."""
    theme_dirs = sorted(d for d in glob.glob(os.path.join(data_dir, THEME_DIALOGUE_GLOB)) if os.path.isdir(d))
    if not theme_dirs:
        return
    now_ids = {item.replace("/", "."): item for _cat, item, entry in items if entry.get("urgency") == "now"}
    for tdir in theme_dirs:
        if not any(fn.endswith(".json") for fn in os.listdir(tdir)):
            continue
        theme_name = os.path.basename(os.path.dirname(tdir))
        rel = f"themes/{theme_name}/dialogue/notices.json"
        npath = os.path.join(tdir, "notices.json")
        # B5 layering (TextGrammar, ThemeData.over_default): a theme other than the default is read over the default
        # theme's dialogue pack, so a pack without its own notices.json, or one marked "layer": "over_default",
        # speaks the default theme's toast text for what it does not word. The default theme's pack must be whole.
        default_theme = _default_theme(data_dir)
        layered = theme_name != default_theme and os.path.isdir(os.path.join(data_dir, "themes", default_theme, "dialogue"))
        base_notices = {}
        if layered:
            bpath = os.path.join(data_dir, "themes", default_theme, "dialogue", "notices.json")
            bdoc = load_json(bpath) if os.path.exists(bpath) else {}
            base_notices = bdoc.get("notices", {}) if isinstance(bdoc, dict) and isinstance(bdoc.get("notices"), dict) else {}
        if not os.path.exists(npath):
            if layered:
                continue   # the default theme's pack is checked on its own
            rep.err("E11", rel, "theme dialogue pack has no notices.json for 'now' entries")
            continue
        doc = load_json(npath)
        notices = doc.get("notices") if isinstance(doc, dict) else None
        if not isinstance(notices, dict):
            rep.err("E11", rel, "notices.json must contain a 'notices' object")
            continue
        if layered and doc.get("layer") == "over_default":
            notices = {**base_notices, **notices}
        for nid in sorted(now_ids):
            if nid not in notices:
                rep.err("E11", nid, f"urgency 'now' entry has no toast text in {rel}")
                continue
            val = notices[nid]
            ok = (isinstance(val, str) and bool(val.strip())) or (
                isinstance(val, list) and len(val) > 0 and all(isinstance(s, str) and bool(s.strip()) for s in val)
            )
            if not ok:
                rep.err("E11", nid, f"toast text in {rel} must be a non-empty string or non-empty list of non-empty strings")
        for extra in sorted(set(notices) - set(now_ids)):
            rep.warn("W04", extra, f"in {rel}, but not a 'now' entry in channels.json")


# ----------------------------------------------------------------------------------------------- text gaps (info)
def text_gaps(data_dir, items, src, rep):
    """Info only: places where the table promises a written surface that the theme text does not have yet."""
    chron = set()
    for path in sorted(glob.glob(os.path.join(data_dir, THEME_DOCS_GLOB))):
        try:
            blob = json.dumps(load_json(path))
        except InputError:
            continue
        chron |= set(re.findall(r"chron\.entry\.([A-Za-z]+)", blob))
    if chron:
        for cat, item, entry in items:
            if cat == "world_events" and "chronicle_page" in (entry.get("channels") or []):
                kind = item.split(".", 1)[1]
                if kind not in chron:
                    rep.note("I02", item, "chronicle_page, but no chron.entry text for this kind "
                             "(falls back to chron.entry.generic)")
    qtext = {}
    for path in sorted(glob.glob(os.path.join(data_dir, THEME_QUEST_TEXT_GLOB))):
        try:
            kinds = (load_json(path) or {}).get("kinds") or {}
        except InputError:
            continue
        for k, v in kinds.items():
            if isinstance(v, dict):
                qtext.setdefault(k, set()).update(v)
    if qtext:
        on_board = {}
        for cat, item, entry in items:
            if cat == "situations" and "notice_board" in (entry.get("channels") or []):
                on_board.setdefault(item[len("situation."):].partition("/")[0], []).append(item.rpartition("/")[2])
        for kind in src["situations"]:
            if kind not in qtext:
                rep.note("I03", f"situation.{kind}", "no rumour, bark or notice text in themes/*/quests/text_kinds.json")
            elif kind in on_board and not ({"notice", "proclamation"} & qtext[kind]):
                rep.note("I03", f"situation.{kind}", "on the notice board at stage(s) "
                         f"{', '.join(on_board[kind])}, but text_kinds.json has no notice or proclamation text")


# ----------------------------------------------------------------------------------------------- report
def render(rep, feeds, urg_count, items, src, table, strict):
    cats = ("deeds", "situations", "world_events")
    by_cat = {c: sum(1 for i in items if i[0] == c) for c in cats}
    sit_kinds = len({i[1][len("situation."):].partition("/")[0] for i in items if i[0] == "situations"})
    status = "FAIL" if (strict and rep.errors) else "PASS" if not rep.errors else "ERRORS (not strict)"
    out = [f"# Surfacing coverage report (surfacing_lint {TOOL_VERSION})", "",
           f"**Status: {status}**: {len(rep.errors)} errors, {len(rep.warnings)} warnings, {len(rep.info)} info.", "",
           "## Sources", "",
           f"- Deed kinds: {len(src['deeds'])} (SIM_CONTRACT DeedKind and deed_surfacing.json judgement keys)",
           f"- Situation kinds: {len(src['situations'])} (quests/situation_kinds.json), "
           f"{sum(len(src['ladders'].get(l) or []) + 1 for l in src['situations'].values())} stage and close entries "
           f"expected from quests/clocks.json ladders",
           f"- World event kinds: {len(src['events'])} "
           + ("(SIM_CONTRACT EventKind)" if src["has_event_enum"] else "(channels.json major_world_events)")
           + f"; {len(table.get('covered_elsewhere') or {})} covered elsewhere, "
           f"{len(table.get('not_surfaced') or {})} exempt"]
    out += [f"- Note: {n}" for n in src["notes"]]
    out += ["", "## Entries mapped", "",
            f"- deeds: {by_cat['deeds']}", f"- situation stages and closes: {by_cat['situations']} "
            f"across {sit_kinds} kinds", f"- world events: {by_cat['world_events']}",
            "- by urgency: " + ", ".join(f"{u} {n}" for u, n in urg_count.items()), "",
            "## Coverage per channel", "",
            "| channel | deeds | situations | world events | total |", "|---|---:|---:|---:|---:|"]
    for c, f in feeds.items():
        tot = sum(f.values())
        flag = " **(nobody feeds this)**" if tot == 0 else ""
        out.append(f"| `{c}`{flag} | {f['deeds']} | {f['situations']} | {f['world_events']} | {tot} |")
    unfed = [c for c, f in feeds.items() if sum(f.values()) == 0]
    out += ["", "Channels nobody feeds: " + (", ".join(f"`{c}`" for c in unfed) if unfed else "none"), ""]
    for title, rows in (("Errors", rep.errors), ("Warnings", rep.warnings), ("Info", rep.info)):
        out += [f"## {title} ({len(rows)})", ""]
        out += [f"- {code} `{item}`: {msg}" for code, item, msg in rows] or ["- none"]
        out.append("")
    return "\n".join(out)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0],
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", default="data", help="data root (default: data)")
    ap.add_argument("--contract", default=None, help="docs/SIM_CONTRACT.md (DeedKind and EventKind enums)")
    ap.add_argument("--table", default=None, help=f"surfacing table (default: <data>/{SURFACING_REL})")
    ap.add_argument("--out", default=None, help="write the Markdown report here (default: stdout only)")
    ap.add_argument("--json", default=None, help="also write findings and counts as JSON")
    ap.add_argument("--strict", action="store_true", help="exit 1 on any error")
    args = ap.parse_args(argv)
    try:
        table = load_json(args.table or os.path.join(args.data, SURFACING_REL))
        if not isinstance(table, dict):
            raise InputError("the surfacing table must be a JSON object")
        for block in ("deeds", "situations", "world_events"):
            if not isinstance(table.get(block, {}), dict):
                raise InputError(f"the surfacing table's '{block}' must be an object")
        src = gather_sources(args.data, args.contract, table)
        rep, feeds, urg_count, items = check(table, src)
        check_notices(args.data, items, rep)
    except InputError as e:
        print(f"surfacing_lint: {e}", file=sys.stderr)
        return 2
    text_gaps(args.data, items, src, rep)
    md = render(rep, feeds, urg_count, items, src, table, args.strict)
    if args.out:
        with open(args.out, "w", encoding="utf-8", newline="") as f:
            f.write(md + "\n")
    if args.json:
        payload = {"tool_version": TOOL_VERSION, "errors": rep.errors, "warnings": rep.warnings, "info": rep.info,
                   "feeds": feeds, "urgency": urg_count,
                   "unfed": [c for c, f in feeds.items() if sum(f.values()) == 0]}
        with open(args.json, "w", encoding="utf-8", newline="") as f:
            json.dump(payload, f, indent=2)
            f.write("\n")
    unfed = [c for c, f in feeds.items() if sum(f.values()) == 0]
    print(f"surfacing_lint: {len(items)} entries; {len(rep.errors)} errors, {len(rep.warnings)} warnings, "
          f"{len(rep.info)} info; unfed channels: {', '.join(unfed) or 'none'}")
    for code, item, msg in rep.errors[:40]:
        print(f"  {code} {item}: {msg}")
    if len(rep.errors) > 40:
        print(f"  ... {len(rep.errors) - 40} more (see the report)")
    if args.out:
        print(f"report: {args.out}")
    return 1 if (args.strict and rep.errors) else 0


if __name__ == "__main__":
    sys.exit(main())
