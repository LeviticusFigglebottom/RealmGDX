#!/usr/bin/env python3
"""M4 ("The Living Valley") data and contract readiness checker.

Audits data/** and the design docs against the concrete M4 requirements in
docs/GAME_PLAN.md section 6 (M4) and prints a Markdown + JSON gap report.

Four check groups (docs/M4_READINESS.md explains each rule):
  1. structures  - the 13 M4 lite structure types, plus biome signatures for
                   every biome shipped by M4 (STRUCTURES section 10, lint S7)
  2. quests      - the 6 M4 quest kinds: beat templates, visible clock ladders,
                   complications, consequences, dialogue surface forms
  3. goods       - the basic 8 economy goods: crafting, price and caravan hooks
  4. contract    - M4-tagged SIM_CONTRACT tables and fields (ANML, schedules,
                   local prices, save deltas) against config knobs and data

Read-only. Python 3.11+ standard library only.

Exit codes: 0 = report written (findings may exist); 1 = --strict and at least
one error-severity finding; 2 = the inputs could not be loaded.
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys
import time

TOOL_VERSION = "1.0"
MILESTONE = "M4"
MILESTONE_ORDER = ["M0", "M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9", "M10", "M11", "M12"]
TIERS_FALLBACK = ["hamlet", "village", "town", "city", "metropolis"]

# The 13 M4 lite types as the job spec names them (docs/OFFLOAD_JOBS.md JOB-023) and
# GAME_PLAN section 6 M4 lists them in prose. Three spec names differ from the data ids;
# the alias resolves them and the report says so.
SPEC_M4_TYPES = [
    "granary", "mill", "smithy", "market_cross", "general_store", "tavern", "chapel",
    "sacred_grove", "charcoal_camp", "sawmill", "fishery", "mine_head", "bridge",
]
SPEC_ALIASES = {"mill": "watermill", "general_store": "trading_post", "sacred_grove": "grove_sanctuary"}

# The basic 8 goods (STRUCTURES section 9.1) in core order (chronicle/src/core_tokens.h:
# STAPLE, FARE, FUEL, BUILD, METAL, TOOL, CLOTH, LUXURY) with their core good tags
# (kGoodTags). The tags pick the theme noun pool (themes/*/quests/nouns.json goods_by_tag)
# and the shop vocabulary (type function.sells / buys).
BASIC8_FALLBACK = ["grain", "meat_fish", "timber", "stone", "iron", "tools_weapons", "cloth", "luxury"]
GOOD_TAGS = {
    "grain": ["food"],
    "meat_fish": ["food"],
    "timber": ["fuel", "build"],
    "stone": ["build"],
    "iron": ["metal"],
    "tools_weapons": ["tool", "military"],
    "cloth": ["cloth"],
    "luxury": ["luxury"],
}

# M4 streams whose SIM_CONTRACT section 13.3 row and schema registry entry must exist.
M4_STREAMS = [
    "GEN_AnimalTraits", "PPL_Schedule", "PPL_CatchUp", "ECO_Production", "ECO_Price",
    "ECO_Caravan", "ECO_Trade", "QST_Detect", "QST_Beat", "QST_Twist", "QST_Moot",
    "QST_Complication", "QST_Callback", "QST_Reward",
]
VISIBLE_SURFACE_PREFIXES = ("voxel.", "map.", "proclamation", "notice", "request.", "book.")
SURFACE_FLOOR = 8          # ">= 8 dialogue surface forms" (DESIGN_DATA_INDEX variety rule)
MAX_FOOTPRINT_BAYS = 48    # STRUCTURES section 3 (component Building slot cap)
SPREAD_FLOOR = 0.25        # caravan margin: biome economy weight spread across M4 biomes


# --------------------------------------------------------------------------- helpers
def ms_index(ms):
    try:
        return MILESTONE_ORDER.index(str(ms))
    except ValueError:
        return None


def by_m4(ms):
    i = ms_index(ms)
    return i is not None and i <= ms_index(MILESTONE)


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def read_text(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def count_lines(obj):
    """Count leaf strings in a pool (a str, a list of str, or a dict of pools)."""
    if isinstance(obj, str):
        return 1
    if isinstance(obj, list):
        return sum(count_lines(x) for x in obj)
    if isinstance(obj, dict):
        return sum(count_lines(v) for v in obj.values())
    return 0


def md_section(text, heading_re):
    """Return the body of the first Markdown section whose heading matches heading_re."""
    lines = text.splitlines()
    start = level = None
    for i, ln in enumerate(lines):
        m = re.match(r"^(#+)\s+(.*)$", ln)
        if not m:
            continue
        if start is None and re.search(heading_re, m.group(2)):
            start, level = i + 1, len(m.group(1))
        elif start is not None and len(m.group(1)) <= level:
            return "\n".join(lines[start:i])
    return "\n".join(lines[start:]) if start is not None else None


class Report:
    def __init__(self):
        self.findings = []
        self.sections = {}

    def add(self, check, severity, subject, message):
        self.findings.append({"check": check, "severity": severity, "subject": subject, "message": message})

    def err(self, check, subject, message):
        self.add(check, "error", subject, message)

    def warn(self, check, subject, message):
        self.add(check, "warn", subject, message)

    def info(self, check, subject, message):
        self.add(check, "info", subject, message)

    def counts(self, prefix=None):
        out = {"error": 0, "warn": 0, "info": 0}
        for f in self.findings:
            if prefix is None or f["check"].split(".")[0] == prefix:
                out[f["severity"]] += 1
        return out


class Inputs:
    """Everything the checks read, loaded once. Missing optional files stay None."""

    def __init__(self, data, docs):
        self.data, self.docs = data, docs
        j = lambda *p: os.path.join(data, *p)
        self.struct_index = load_json(j("structures", "_index.json"))
        self.vocab = load_json(j("structures", "_vocab.json"))
        self.matrix = load_json(j("structures", "variation_matrix.json"))
        self.types = {}
        for f in sorted(glob.glob(j("structures", "types", "*.json"))):
            for t in load_json(f).get("types", []):
                self.types[t["id"]] = t
        self.biomes = {}
        for f in sorted(glob.glob(j("biomes", "*.json"))):
            if os.path.basename(f).startswith("_"):
                continue
            b = load_json(f)
            self.biomes[b.get("id", os.path.basename(f)[:-5])] = b
        self.quest_kinds = load_json(j("quests", "quest_kinds_m4.json"))
        self.situations = {k["id"]: k for k in load_json(j("quests", "situation_kinds.json")).get("kinds", [])}
        self.clocks = load_json(j("quests", "clocks.json"))
        self.story_templates = {t["id"]: t for t in load_json(j("quests", "story_templates.json")).get("templates", [])}
        self.dark_templates = {t["id"]: t for t in load_json(j("quests", "dark_templates.json")).get("templates", [])}
        self.consequences = load_json(j("quests", "consequences.json")).get("rows", {})
        self.approaches = {a["id"] for a in load_json(j("quests", "approaches.json")).get("approaches", [])}
        self.schema = load_json(j("config", "schema.json"))
        self.knobs = {k["key"] for k in self.schema.get("knobs", [])}
        self.registry = self.schema.get("rng_streams", [])
        self.materials = load_json(j("crafting", "materials.json")).get("materials", [])
        self.topics = self.opt_json(j("dialogue", "topics.json"))
        theme = j("themes", "fantasy")
        self.theme_types = self.opt_json(os.path.join(theme, "structures", "types.json")) or {}
        self.text_kinds = self.opt_json(os.path.join(theme, "quests", "text_kinds.json")) or {}
        self.text_templates = (self.opt_json(os.path.join(theme, "quests", "text_templates.json")) or {}).get("templates", {})
        self.text_consequences = (self.opt_json(os.path.join(theme, "quests", "text_consequences.json")) or {}).get("lines", {})
        self.nouns = self.opt_json(os.path.join(theme, "quests", "nouns.json")) or {}
        d = lambda n: os.path.join(docs, n)
        self.contract = read_text(d("SIM_CONTRACT.md"))
        self.game_plan = self.opt_text(d("GAME_PLAN.md"))
        self.structures_doc = self.opt_text(d("STRUCTURES.md"))

    @staticmethod
    def opt_json(path):
        return load_json(path) if os.path.exists(path) else None

    @staticmethod
    def opt_text(path):
        return read_text(path) if os.path.exists(path) else None

    @property
    def tiers(self):
        return self.struct_index.get("tiers") or TIERS_FALLBACK

    @property
    def roles(self):
        return set(self.struct_index.get("core_roles", [])) | set(self.struct_index.get("requested_roles", []))

    def m4_biomes(self):
        return sorted(
            (bid for bid, row in self.matrix.get("biomes", {}).items() if by_m4(row.get("milestone"))),
            key=lambda b: list(self.matrix["biomes"]).index(b),
        )

    def m4_types_from_docs(self):
        """STRUCTURES section 11: '- **M4** (13, lite): `granary`, ...'."""
        if not self.structures_doc:
            return None
        m = re.search(r"^- \*\*M4\*\*[^:\n]*:(.*)$", self.structures_doc, re.M)
        return re.findall(r"`([a-z0-9_]+)`", m.group(1)) if m else None

    def basic8(self):
        if self.structures_doc:
            for m in re.finditer(r"basic 8 goods\*\*\s*\(([^)]*)\)", self.structures_doc):
                goods = [g.strip() for g in m.group(1).split(",") if g.strip()]
                if len(goods) == 8 and all(re.fullmatch(r"[a-z_]+", g) for g in goods):
                    return goods, "docs/STRUCTURES.md section 9.1"
        return list(BASIC8_FALLBACK), "built-in list (STRUCTURES.md section 9.1 not found)"


# --------------------------------------------------------------------------- 1. structures
def check_structures(inp, rep):
    sec = {"types": [], "biomes": [], "ops": {}}
    docs_list = inp.m4_types_from_docs()
    expected = [SPEC_ALIASES.get(s, s) for s in SPEC_M4_TYPES]
    for spec, real in SPEC_ALIASES.items():
        rep.info("structures.alias", spec, f"job spec name `{spec}` is data id `{real}`")
    if docs_list is not None and sorted(docs_list) != sorted(expected):
        rep.warn("structures.docs", "STRUCTURES.md 11",
                 f"docs M4 list {sorted(set(docs_list) ^ set(expected))} differs from the job spec's 13")
    data_m4 = sorted(t for t, v in inp.types.items() if v.get("rollout") == MILESTONE)
    for extra in sorted(set(data_m4) - set(expected)):
        rep.warn("structures.extra", extra, "rolled out at M4 in data but not one of the 13 M4 lite types")

    room_kinds = inp.vocab.get("rooms", {})
    hours = inp.vocab.get("hours", {})
    theme_types = inp.theme_types.get("types", {})
    tiers = inp.tiers
    new_ops = []
    for tid in expected:
        row = {"id": tid, "spec": next((s for s, r in SPEC_ALIASES.items() if r == tid), tid), "ok": True, "problems": []}
        sec["types"].append(row)

        def bad(msg, sev="error"):
            row["problems"].append(msg)
            if sev == "error":
                row["ok"] = False
            rep.add("structures.type", sev, tid, msg)

        t = inp.types.get(tid)
        if t is None:
            bad("missing from data/structures/types")
            continue
        row["role"], row["rollout"] = t.get("role"), t.get("rollout")
        if t.get("rollout") != MILESTONE:
            bad(f"rollout is {t.get('rollout')!r}, expected {MILESTONE!r}")
        # footprint
        fp = t.get("footprint_bays")
        ok_fp = (isinstance(fp, list) and len(fp) == 2 and all(
            isinstance(r, list) and len(r) == 2 and all(isinstance(x, int) for x in r) and 1 <= r[0] <= r[1] for r in fp))
        if not ok_fp:
            bad(f"footprint_bays {fp!r} is not [[x_min,x_max],[z_min,z_max]] with 1 <= min <= max")
        elif t.get("footprint_is") != "compound_envelope" and max(fp[0][1], fp[1][1]) > MAX_FOOTPRINT_BAYS:
            bad(f"footprint {fp} exceeds {MAX_FOOTPRINT_BAYS} bays")
        else:
            row["footprint"] = fp
        # role + tags
        if t.get("role") not in inp.roles:
            bad(f"role {t.get('role')!r} is neither a core nor a requested role")
        tags = t.get("tags")
        if not (isinstance(tags, list) and tags and all(isinstance(x, str) for x in tags)):
            bad("tags[] is empty or not a list of tokens")
        # room program
        rooms = t.get("rooms")
        if not isinstance(rooms, list):
            bad("room program (rooms[]) is missing")
            rooms = []
        elif not rooms and (t.get("function") or {}).get("staff"):
            bad("room program (rooms[]) is empty but the type has staff")
        elif not rooms:
            rep.info("structures.type", tid, "no interior (rooms[] empty, no staff): exterior-only type")
        work_slot = sleep_slot = False
        for r in rooms:
            n = r.get("n")
            if not (isinstance(n, int) and n >= 0 or isinstance(n, list) and len(n) == 2
                    and all(isinstance(x, int) for x in n) and 0 <= n[0] <= n[1]):
                bad(f"room {r.get('room')!r} has invalid n {n!r}")
            for kind in str(r.get("room", "")).split("|"):
                rk = room_kinds.get(kind)
                if rk is None:
                    bad(f"room kind {kind!r} is not in _vocab.rooms")
                    continue
                slots = rk.get("slots") or {}
                work_slot |= bool(slots.get("work"))
                sleep_slot |= bool(slots.get("sleep"))
        row["rooms"] = len(rooms)
        fn = t.get("function") or {}
        if fn.get("staff") and rooms and not work_slot:
            bad("has staff but no room with a work slot (GAPS G-24 schedules anchor on work slots)", "warn")
        if "rent_room" in (fn.get("player") or []) and not sleep_slot:
            bad("offers rent_room but no room has a sleep slot", "warn")
        if fn.get("hours") and fn["hours"] not in hours:
            bad(f"hours template {fn['hours']!r} is not in _vocab.hours")
        # lite block
        lite = t.get("lite")
        if not isinstance(lite, dict) or lite.get("at") != MILESTONE:
            bad("missing lite block with at = M4")
        else:
            new_ops += [(tid, op) for op in lite.get("new_ops", [])]
            if not lite.get("full_at"):
                bad("lite.full_at is missing", "warn")
        # theme text
        if tid not in theme_types:
            bad("no theme text in themes/fantasy/structures/types.json", "warn")
        # requires.tier
        tier = (t.get("requires") or {}).get("tier")
        if not (isinstance(tier, list) and len(tier) == 2 and all(x in tiers for x in tier)
                and tiers.index(tier[0]) <= tiers.index(tier[1])):
            bad(f"requires.tier {tier!r} is not a valid [min,max] tier range")
    # ops budget (STRUCTURES section 11: the M4 set uses 12 new planned ops)
    budget = (inp.struct_index.get("ops_budget") or {}).get("new_ops_by_milestone", {}).get(MILESTONE)
    distinct = sorted({op for _, op in new_ops})
    sec["ops"] = {"declared_budget": budget, "lite_new_ops": distinct, "count": len(distinct)}
    if budget is not None and len(distinct) > budget:
        rep.err("structures.ops", "lite.new_ops", f"{len(distinct)} distinct new ops exceed the M4 budget of {budget}")
    elif budget is not None and len(distinct) != budget:
        rep.warn("structures.ops", "lite.new_ops",
                 f"{len(distinct)} distinct lite.new_ops across the 13 types vs ops_budget {budget}")
    check_biome_signatures(inp, rep, sec)
    rep.sections["structures"] = sec


def resolve_signature(inp, biome_id, row, token, max_tier):
    """Return (counts, note). counts=True when token is a valid M4 signature for this biome."""
    if token.startswith("no_"):
        tid = token[3:]
        if tid not in inp.types:
            return False, f"absence of unknown type {tid!r}"
        if tid not in (row.get("excluded") or []):
            return False, f"claims no {tid} but {tid} is not in the biome's excluded list"
        return True, "absence"
    tid, _, variant = token.partition(":")
    t = inp.types.get(tid)
    if t is None:
        return False, f"unknown type {tid!r}"
    if not by_m4(t.get("rollout")):
        return False, f"{tid} rolls out at {t.get('rollout')}"
    tiers = inp.tiers
    tmin = ((t.get("requires") or {}).get("tier") or [tiers[0]])[0]
    if max_tier in tiers and tmin in tiers and tiers.index(tmin) > tiers.index(max_tier):
        return False, f"{tid} needs {tmin} but the biome tops out at {max_tier}"
    if variant:
        specials = row.get("specials") or {}
        in_specials = any(isinstance(v, list) and v[:2] == [tid, variant] for v in specials.values())
        vdef = (t.get("variants") or {}).get(variant)
        if vdef is None and not in_specials:
            return False, f"variant {tid}:{variant} is neither a type variant nor a biome special"
        if isinstance(vdef, dict) and vdef.get("rollout") and not by_m4(vdef["rollout"]):
            return False, f"variant {tid}:{variant} rolls out at {vdef['rollout']}"
        return True, "variant"
    boost = (row.get("boost") or {}).get(tid)
    if boost is None or boost < 1.5:
        return True, f"boost {boost} below the x1.5 signature rule"  # counted, flagged below
    return True, "boosted"


def check_biome_signatures(inp, rep, sec):
    m4 = inp.m4_biomes()
    sec["m4_biome_count"] = len(m4)
    if len(m4) < 6:
        rep.err("structures.biomes", "variation_matrix", f"only {len(m4)} biomes ship by M4; GAME_PLAN asks for >= 6")
    for bid in m4:
        row = inp.matrix["biomes"][bid]
        biome = inp.biomes.get(bid)
        max_tier = ((biome or {}).get("settlement") or {}).get("max_tier", inp.tiers[-1])
        out = {"id": bid, "milestone": row.get("milestone"), "max_tier": max_tier, "valid": [], "rejected": []}
        if biome is None:
            rep.err("structures.biomes", bid, "no data/biomes file")
        for token in row.get("signature_types") or []:
            ok, note = resolve_signature(inp, bid, row, token, max_tier)
            (out["valid"] if ok else out["rejected"]).append({"token": token, "note": note})
            if ok and "below" in note:
                rep.warn("structures.signature", bid, f"{token}: {note}")
        out["ok"] = len(out["valid"]) >= 2
        if not out["ok"]:
            rep.err("structures.signature", bid,
                    f"{len(out['valid'])} valid M4 signature types (need >= 2); rejected: "
                    + "; ".join(f"{r['token']} ({r['note']})" for r in out["rejected"]))
        else:
            for r in out["rejected"]:
                rep.info("structures.signature", bid, f"{r['token']} does not count at M4: {r['note']}")
        sec["biomes"].append(out)


# --------------------------------------------------------------------------- 2. quests
def check_quests(inp, rep):
    sec = {"kinds": []}
    qk = inp.quest_kinds
    kinds = qk.get("kinds") or []
    if qk.get("milestone") != MILESTONE:
        rep.warn("quests.file", "quest_kinds_m4.json", f"milestone is {qk.get('milestone')!r}")
    if len(kinds) != 6:
        rep.err("quests.file", "quest_kinds_m4.json", f"{len(kinds)} quest kinds; M4 needs exactly 6")
    ladders = {l["id"]: l for l in inp.clocks.get("ladders", [])}
    text_qk = inp.text_kinds.get("quest_kinds") or {}
    text_sk = inp.text_kinds.get("kinds") or {}
    showcase = False
    for k in kinds:
        kid = k.get("id", "?")
        row = {"id": kid, "ok": True, "templates": 0, "complications": 0, "outcomes": 0}
        sec["kinds"].append(row)

        def bad(check, msg, sev="error"):
            if sev == "error":
                row["ok"] = False
            rep.add(f"quests.{check}", sev, kid, msg)

        showcase |= "moot_showcase" in k
        sk_id = k.get("situation_kind")
        sk = inp.situations.get(sk_id)
        if sk is None:
            bad("situation", f"situation_kind {sk_id!r} is not in situation_kinds.json")
            sk = {}
        elif kid not in (sk.get("quest_kinds") or []):
            bad("situation", f"situation kind {sk_id} does not list {kid} in quest_kinds", "warn")
        if not (k.get("goal") or k.get("goal_variants")):
            bad("goal", "no goal predicate (goal or goal_variants)")
        if not k.get("givers"):
            bad("goal", "no givers")
        for s in k.get("suggested") or []:
            if s.get("approach") not in inp.approaches:
                bad("approach", f"suggested approach {s.get('approach')!r} is not in approaches.json")
        # beat templates
        tpls = k.get("templates") or []
        row["templates"] = len(tpls)
        if not tpls:
            bad("beats", "no beat templates")
        complete = 0
        for tid in tpls:
            t = inp.story_templates.get(tid) or inp.dark_templates.get(tid)
            if t is None:
                bad("beats", f"template {tid!r} is in neither story_templates nor dark_templates")
                continue
            beats = t.get("beats") or []
            if not beats or any(not (b.get("id") and b.get("trigger")) for b in beats):
                bad("beats", f"template {tid}: beats missing or a beat lacks id/trigger")
                continue
            silent = [b["id"] for b in beats if not b.get("surfaces")]
            if silent:
                bad("beats", f"template {tid}: beat(s) {silent} list no surfaces (how the player sees them)", "warn")
            if sk_id and sk_id not in (t.get("applies_to") or []):
                bad("beats", f"template {tid} does not apply_to situation {sk_id}", "warn")
            if tid not in inp.text_templates:
                bad("beats", f"template {tid} has no theme text (text_templates.json)", "warn")
            complete += 1
        row["templates_complete"] = complete
        # clock ladder
        clock = k.get("clock") or {}
        lid = clock.get("ladder")
        ladder = ladders.get(lid)
        row["clock"] = lid
        if ladder is None:
            bad("clock", f"clock ladder {lid!r} is not in clocks.json")
            stage_ids = set()
        else:
            stages = ladder.get("stages") or []
            stage_ids = {s.get("id") for s in stages}
            ats = [s.get("at") for s in stages]
            if len(stages) < 2 or ats[0] != 0.0 or ats[-1] != 1.0 or ats != sorted(ats):
                bad("clock", f"ladder {lid}: stages must rise from at 0.0 to 1.0 (got {ats})")
            surfaces = [x for s in stages for x in (s.get("surfaces") or [])]
            visible = [x for x in surfaces if x.startswith(VISIBLE_SURFACE_PREFIXES)]
            row["visible_surfaces"] = len(visible)
            if not visible:
                bad("clock", f"ladder {lid} has no visible surface (voxel/map/notice/proclamation)")
            if any(not s.get("surfaces") for s in stages):
                bad("clock", f"ladder {lid} has a stage with no surfaces", "warn")
            if sk.get("ladder") and sk["ladder"] != lid:
                bad("clock", f"quest ladder {lid} differs from situation ladder {sk['ladder']}", "warn")
        bd = clock.get("base_days")
        if not (isinstance(bd, list) and len(bd) == 2 and 0 < bd[0] <= bd[1]):
            bad("clock", f"base_days {bd!r} is not a [min,max] day range")
        # complications
        comps = sk.get("complications") or []
        row["complications"] = len(comps)
        if not comps:
            bad("complications", f"situation {sk_id} lists no complications")
        for c in comps:
            if c.get("kind") not in inp.situations:
                bad("complications", f"complication kind {c.get('kind')!r} is not a situation kind")
            if stage_ids and c.get("when") not in stage_ids:
                bad("complications", f"complication {c.get('kind')} fires at {c.get('when')!r}, not a {lid} stage", "warn")
        # consequences
        outs = k.get("outcomes") or []
        row["outcomes"] = len(outs)
        if not outs:
            bad("consequences", "no outcomes")
        ids = {o.get("id") for o in outs}
        if "moot" not in ids:
            bad("consequences", "no moot outcome (M4: every kind can go moot)")
        if "failed" not in ids:
            bad("consequences", "no failed outcome", "warn")
        for o in outs:
            cid = o.get("consequence")
            crow = inp.consequences.get(cid)
            if crow is None:
                bad("consequences", f"outcome {o.get('id')}: consequence {cid!r} is not in consequences.json")
                continue
            if not crow.get("events") or not crow.get("surfaces"):
                bad("consequences", f"consequence {cid} lacks events or surfaces", "warn")
            chron = crow.get("chronicle")
            if chron and chron not in inp.text_consequences:
                bad("consequences", f"consequence {cid}: chronicle line {chron!r} has no theme text", "warn")
        # dialogue surface forms
        tq = text_qk.get(kid) or {}
        giver = {p: count_lines(tq.get(p)) for p in ("offer", "thanks", "moot", "moot_clock_lines")}
        ts = text_sk.get(sk_id) or {}
        ambient = {p: count_lines(v) for p, v in ts.items()}
        row["giver_lines"] = sum(giver.values())
        row["ambient_lines"] = sum(ambient.values())
        row["surface_forms"] = row["giver_lines"] + row["ambient_lines"]
        if not tq:
            bad("dialogue", "no theme text in text_kinds.json quest_kinds")
        if row["surface_forms"] < SURFACE_FLOOR:
            bad("dialogue", f"{row['surface_forms']} dialogue surface forms (need >= {SURFACE_FLOOR})")
        if row["giver_lines"] < SURFACE_FLOOR:
            bad("dialogue", f"only {row['giver_lines']} quest-specific giver lines (offer {giver['offer']}, "
                f"thanks {giver['thanks']}, moot {giver['moot'] + giver['moot_clock_lines']}); "
                f"{row['ambient_lines']} more come from the {sk_id} situation rumours and barks", "warn")
    if kinds and not showcase:
        rep.err("quests.clock", "quest_kinds_m4.json", "no kind carries moot_showcase (M4 needs one visible moot clock)")
    rep.sections["quests"] = sec


# --------------------------------------------------------------------------- 3. goods
def check_goods(inp, rep):
    goods, source = inp.basic8()
    sec = {"source": source, "goods": []}
    if len(goods) != 8:
        rep.err("goods.list", "basic8", f"{len(goods)} goods found, expected 8")
    m4_types = {tid: t for tid, t in inp.types.items() if by_m4(t.get("rollout"))}
    makers, users, sellers = {}, {}, {}
    for tid, t in sorted(m4_types.items()):
        fn = t.get("function") or {}
        rec = fn.get("npc_recipe") or {}
        if isinstance(rec, dict):
            for g in (rec.get("out") or {}):
                makers.setdefault(g, []).append(tid)
            for g in (rec.get("in") or {}):
                users.setdefault(g, []).append(tid)
        for tag in (fn.get("sells") or []) + (fn.get("buys") or []):
            sellers.setdefault(tag, set()).add(tid)
    mat_goods = {}
    for m in inp.materials:
        g = (m.get("economy") or {}).get("good")
        if g:
            mat_goods.setdefault(g, []).append(m.get("id", "?"))
    for g in sorted(set(mat_goods) - set(goods)):
        rep.warn("goods.crafting", g, f"{len(mat_goods[g])} crafting material(s) use good id {g!r}, which is not "
                 f"one of the basic 8 (e.g. {mat_goods[g][0]})")
    for g in sorted(set(makers) | set(users)):
        if g not in goods:
            rep.err("goods.crafting", g, f"npc_recipe uses {g!r}, not a basic-8 good ({sorted(set(makers.get(g, []) + users.get(g, [])))})")
    price_board = sorted(tid for tid, t in m4_types.items()
                         if "price_board" in [x.rstrip("?") for x in (t.get("exterior") or [])]
                         or "price_board" in json.dumps(t.get("grammar", {})))
    sec["price_board_types"] = price_board
    if not price_board:
        rep.err("goods.price", "price_board", "no M4 type carries a price_board")
    prices_topic = any(t.get("id") == "prices" for t in (inp.topics or {}).get("topics", [])) if inp.topics else False
    if inp.topics is not None and not prices_topic:
        rep.warn("goods.price", "dialogue", "dialogue topics.json has no 'prices' topic")
    nouns = inp.nouns.get("goods_by_tag") or {}
    m4b = inp.m4_biomes()
    for g in goods:
        row = {"id": g, "tags": GOOD_TAGS.get(g, []), "made_by": makers.get(g, []), "used_by": users.get(g, []),
               "materials": len(mat_goods.get(g, [])), "ok": True}
        sec["goods"].append(row)

        def bad(check, msg, sev="error"):
            if sev == "error":
                row["ok"] = False
            rep.add(f"goods.{check}", sev, g, msg)

        # crafting hook
        row["crafting"] = bool(row["made_by"] or row["used_by"] or row["materials"])
        if not row["crafting"]:
            bad("crafting", "no M3/M4 npc_recipe makes or uses it and no crafting material maps to it")
        elif not row["made_by"]:
            bad("crafting", "no type rolled out by M4 produces it (supply is raw province output only)", "warn")
        # price hook
        tags = GOOD_TAGS.get(g)
        if tags is None:
            bad("price", "no core good tag known for this good")
            tags = []
        pools = {t: len(nouns.get(t) or []) for t in tags}
        row["noun_pools"] = pools
        if tags and not any(pools.values()):
            bad("price", f"no theme noun pool for tag(s) {tags} in nouns.goods_by_tag; price talk and quests "
                "cannot name it (#good#)")
        shops = sorted(set().union(*[sellers.get(t, set()) for t in tags])) if tags else []
        row["shops"] = shops
        if not shops:
            bad("price", f"no M4 type sells or buys tag(s) {tags}: the price board lists it but no shop trades it", "warn")
        # caravan hook
        weights = {b: ((inp.biomes.get(b, {}).get("settlement") or {}).get("economy") or {}).get(g) for b in m4b}
        known = {b: w for b, w in weights.items() if isinstance(w, (int, float))}
        row["biome_weights"] = known
        supply = bool(row["made_by"]) or any(w > 0 for w in known.values())
        spread = (max(known.values()) - min(known.values())) if known else 0.0
        row["weight_spread"] = round(spread, 3) if known else None
        if not supply:
            bad("caravan", "nothing supplies it in the M4 valley (no producer type, no M4 biome weight)")
        elif known and spread < SPREAD_FLOOR and not row["made_by"]:
            bad("caravan", f"M4 biome weights barely differ (spread {spread:.2f}); caravans have no margin", "warn")
        elif not known:
            inputs = sorted({i for tid in row["made_by"]
                             for i in ((m4_types[tid].get("function") or {}).get("npc_recipe") or {}).get("in", {})})
            rep.info("goods.caravan", g, f"no biome economy weight; price gradient comes from its inputs {inputs}")
        row["caravan"] = supply
    rep.sections["goods"] = sec


# --------------------------------------------------------------------------- 4. contract
def contract_stream_rows(text):
    """SIM_CONTRACT 13.3: '| STREAM, STREAM | `registry` | `knob`, `knob` | ...'."""
    body = md_section(text, r"^13\.3 ") or ""
    rows = {}
    for ln in body.splitlines():
        cells = [c.strip() for c in ln.strip().strip("|").split("|")]
        if len(cells) < 3 or not re.match(r"[A-Z]{2,4}_", cells[0]):
            continue
        knobs = re.findall(r"`([a-z_]+\.[a-z0-9_.]+)`", cells[2])
        for s in re.findall(r"[A-Z]{2,4}_[A-Za-z]+", cells[0]):
            rows[s] = knobs
    return rows


def check_contract(inp, rep):
    text = inp.contract
    sec = {"areas": []}

    def area(name):
        a = {"area": name, "checks": 0, "failed": 0}
        sec["areas"].append(a)

        def ok(cond, subject, msg, sev="error"):
            a["checks"] += 1
            if not cond:
                if sev == "error":
                    a["failed"] += 1
                rep.add(f"contract.{name}", sev, subject, msg)
            return cond
        return ok

    registry_by_enum = {}
    for r in inp.registry:
        for e in r.get("enum", []):
            registry_by_enum[e] = r
    rows = contract_stream_rows(text)
    streams43 = md_section(text, r"^4\.3 ") or ""

    def stream_ok(ok, s):
        dom, _, sub = s.partition("_")
        listed = bool(re.search(rf"\b{dom}\b[^\n]*\b{sub}\b", streams43)) or s in streams43
        ok(listed, s, "stream is not listed in SIM_CONTRACT 4.3")
        reg = registry_by_enum.get(s)
        if ok(reg is not None, s, "stream has no data/config/schema.json rng_streams entry"):
            for kn in reg.get("knobs", []):
                ok(kn in inp.knobs, s, f"registry knob {kn!r} is not in schema.json knobs")
        if s in rows:
            for kn in rows[s]:
                ok(kn in inp.knobs, s, f"13.3 knob {kn!r} is not in schema.json knobs")
        else:
            ok(False, s, "stream has no SIM_CONTRACT 13.3 row (each stream must list its knobs)", "warn")

    # ANML: the Animal table and chunk
    ok = area("anml")
    s613 = md_section(text, r"^6\.13 Animal")
    ok(s613 is not None, "6.13", "no '6.13 Animal' section")
    ok(s613 is not None and "[M4]" in (re.search(r"^#+ 6\.13[^\n]*", text, re.M) or [""])[0], "6.13",
       "Animal section is not tagged [M4]", "warn")
    for fld in ("species", "kind", "owner", "health", "value"):
        ok(bool(s613) and re.search(rf"^\|\s*{fld}\b", s613, re.M) is not None, "6.13", f"Animal field {fld!r} missing")
    chunks = md_section(text, r"^15\.2 ") or ""
    ok("ANML" in chunks, "15.2", "chunk ANML is not in the save chunk table")
    stream_ok(ok, "GEN_AnimalTraits")
    ok("people.trait_spread" in inp.knobs, "GEN_AnimalTraits", "knob people.trait_spread (Animal genesis) missing")

    # schedules: the Person phase field, the stream, room slots and hours
    ok = area("schedules")
    ok(re.search(r"\|\s*schedule_phase", text) is not None, "6.2", "Person.schedule_phase field missing")
    ok("schedule_of(" in text, "Godot API", "schedule_of() is not in the Godot API table")
    for s in ("PPL_Schedule", "PPL_CatchUp"):
        stream_ok(ok, s)
    rooms = inp.vocab.get("rooms", {})
    no_scope = sorted(r for r, v in rooms.items() if "owner_scope" not in (v.get("slots") or {}))
    ok(not no_scope, "_vocab.rooms", f"{len(no_scope)} room kinds lack slots.owner_scope: {no_scope[:6]}")
    m4 = [inp.types[t] for t in sorted(inp.types) if inp.types[t].get("rollout") == MILESTONE]
    for t in m4:
        h = (t.get("function") or {}).get("hours")
        if (t.get("function") or {}).get("staff"):
            ok(bool(h) and h in inp.vocab.get("hours", {}), t["id"],
               f"staffed M4 type has no resolvable hours template ({h!r}) for NPC schedules")

    # local prices
    ok = area("local_prices")
    s64 = md_section(text, r"^6\.4 Settlement") or ""
    ok(re.search(r"^\|\s*price,\s*price_smoothed", s64, re.M) is not None, "6.4", "Settlement price/price_smoothed fields missing")
    ok(re.search(r"^\|\s*stock,\s*demand", s64, re.M) is not None, "6.4", "Settlement stock/demand fields missing")
    ok("prices(settlement)" in text, "Godot API", "prices(settlement) is not in the Godot API table")
    for s in ("ECO_Production", "ECO_Price", "ECO_Caravan", "ECO_Trade"):
        stream_ok(ok, s)
    for kn in ("economy.goods_set", "economy.volatility", "economy.caravan_density"):
        ok(kn in inp.knobs, kn, "economy knob missing from schema.json")
    ok(bool(rep.sections.get("goods", {}).get("price_board_types")), "price_board", "no M4 type shows a price board")

    # save deltas
    ok = area("save_deltas")
    ok(md_section(text, r"^15\.3 Snapshot plus deltas") is not None, "15.3", "no '15.3 Snapshot plus deltas' section")
    ok(md_section(text, r"Delta encoders") is not None, "20.5", "no delta encoder section")
    for ch in ("SITU", "QUST", "ANML", "SETL", "BLDG"):
        ok(ch in chunks, "15.2", f"chunk {ch} is not in the save chunk table")
    quest_row = re.search(r"^\|\s*\*\*Quest\*\*\s*\*\*\[M4\]\*\*", text, re.M)
    ok(quest_row is not None, "6.11", "Quest side table is not tagged [M4]", "warn")

    # quest streams and knobs named by M4 quest data
    ok = area("quest_streams")
    for s in ("QST_Detect", "QST_Beat", "QST_Twist", "QST_Moot", "QST_Complication", "QST_Callback", "QST_Reward"):
        stream_ok(ok, s)
    named = set()
    for k in inp.quest_kinds.get("kinds", []):
        gd = k.get("giver_draw") or {}
        if gd.get("stream"):
            named.add(("stream", gd["stream"], k["id"]))
        if gd.get("knob"):
            named.add(("knob", gd["knob"], k["id"]))
    shared = inp.quest_kinds.get("shared") or {}
    if shared.get("reward_stream"):
        named.add(("stream", shared["reward_stream"], "shared"))
    for kn in re.findall(r"\b([a-z_]+\.[a-z_]+)\b", str(shared.get("reward_knob", ""))):
        named.add(("knob", kn, "shared"))
    for kind, val, who in sorted(named):
        if kind == "stream":
            ok(val in registry_by_enum, who, f"quest data names stream {val!r}, not in the schema registry")
        else:
            ok(val in inp.knobs, who, f"quest data names knob {val!r}, not in schema.json")
    rep.sections["contract"] = sec


def check_plan_text(inp, rep):
    """Doc drift: the GAME_PLAN M4 section still states the numbers this tool checks."""
    gp = inp.game_plan
    if not gp:
        rep.warn("plan.docs", "GAME_PLAN.md", "not found; skipping doc drift checks")
        return
    m4 = md_section(gp, r"^M4[: ]") or ""
    for needle, what in ((r"13 types", "13 structure types"), (r"6 biomes", "6 biomes"),
                         (r"first 6 quest kinds", "6 quest kinds"), (r"8 goods", "8 goods")):
        if not re.search(needle, m4):
            rep.warn("plan.docs", "GAME_PLAN 6 M4", f"section no longer says {what!r}; this checker may be stale")


# --------------------------------------------------------------------------- report
def run(data, docs):
    t0 = time.perf_counter()
    inp = Inputs(data, docs)
    rep = Report()
    check_plan_text(inp, rep)
    check_structures(inp, rep)
    check_quests(inp, rep)
    check_goods(inp, rep)
    check_contract(inp, rep)
    rep.elapsed = time.perf_counter() - t0
    return rep


def to_json(rep):
    groups = ["structures", "quests", "goods", "contract", "plan"]
    order = {"error": 0, "warn": 1, "info": 2}
    return {
        "tool": "m4_check", "version": TOOL_VERSION, "milestone": MILESTONE,
        "summary": {"total": rep.counts(), **{g: rep.counts(g) for g in groups}},
        "sections": rep.sections,
        "findings": sorted(rep.findings, key=lambda f: (order[f["severity"]], f["check"], f["subject"], f["message"])),
    }


def esc(s):
    return str(s).replace("|", "\\|")


def to_markdown(doc):
    s, sec = doc["summary"], doc["sections"]
    out = ["# M4 readiness report", "",
           f"Generated by `tools/m4_check/check_m4.py` v{doc['version']}. Read-only audit of `data/**` and `docs/` "
           "against GAME_PLAN section 6 M4. Rules: `docs/M4_READINESS.md`.", "",
           "| Area | Errors | Warnings | Info |", "|---|---|---|---|"]
    for g in ("structures", "quests", "goods", "contract", "plan"):
        out.append(f"| {g} | {s[g]['error']} | {s[g]['warn']} | {s[g]['info']} |")
    out.append(f"| **total** | **{s['total']['error']}** | **{s['total']['warn']}** | {s['total']['info']} |")

    st = sec.get("structures", {})
    out += ["", "## 1. Structures (13 M4 lite types)", "",
            "| Type (spec name) | Role | Footprint | Rooms | OK |", "|---|---|---|---|---|"]
    for r in st.get("types", []):
        name = r["id"] if r["spec"] == r["id"] else f"{r['id']} ({r['spec']})"
        out.append(f"| {name} | {r.get('role', '-')} | {r.get('footprint', '-')} | {r.get('rooms', '-')} | "
                   f"{'yes' if r['ok'] else 'NO'} |")
    ops = st.get("ops", {})
    out += ["", f"Lite new ops: {ops.get('count')} distinct (budget {ops.get('declared_budget')}): "
            f"{', '.join(ops.get('lite_new_ops', [])) or '-'}.", "",
            f"### Biome signatures ({st.get('m4_biome_count', 0)} biomes ship by M4; need >= 6, each >= 2 signatures)", "",
            "| Biome | Ships | Valid signatures | Not counted at M4 | OK |", "|---|---|---|---|---|"]
    for b in st.get("biomes", []):
        out.append(f"| {b['id']} | {b['milestone']} | {', '.join(v['token'] for v in b['valid']) or '-'} | "
                   f"{esc(', '.join(r['token'] for r in b['rejected']) or '-')} | {'yes' if b['ok'] else 'NO'} |")

    q = sec.get("quests", {})
    out += ["", "## 2. Quest kinds (6)", "",
            "| Kind | Templates (complete) | Clock | Complications | Outcomes | Surface forms (giver + ambient) | OK |",
            "|---|---|---|---|---|---|---|"]
    for r in q.get("kinds", []):
        out.append(f"| {r['id']} | {r['templates']} ({r.get('templates_complete', 0)}) | {r.get('clock')} | "
                   f"{r['complications']} | {r['outcomes']} | {r.get('surface_forms', 0)} "
                   f"({r.get('giver_lines', 0)} + {r.get('ambient_lines', 0)}) | {'yes' if r['ok'] else 'NO'} |")

    gd = sec.get("goods", {})
    out += ["", f"## 3. Economy goods (basic 8, from {gd.get('source')})", "",
            "| Good | Made by (M3/M4) | Used by | Materials | Shops | M4 biome weight spread | OK |",
            "|---|---|---|---|---|---|---|"]
    for r in gd.get("goods", []):
        out.append(f"| {r['id']} | {', '.join(r['made_by']) or '-'} | {', '.join(r['used_by']) or '-'} | "
                   f"{r['materials']} | {', '.join(r.get('shops', [])) or '-'} | "
                   f"{'-' if r.get('weight_spread') is None else r['weight_spread']} | "
                   f"{'yes' if r['ok'] else 'NO'} |")
    out += ["", f"Price board on: {', '.join(gd.get('price_board_types', [])) or 'none'}."]

    c = sec.get("contract", {})
    out += ["", "## 4. SIM_CONTRACT M4 cross-check", "", "| Area | Checks | Failed |", "|---|---|---|"]
    for a in c.get("areas", []):
        out.append(f"| {a['area']} | {a['checks']} | {a['failed']} |")

    for sev, title in (("error", "Errors"), ("warn", "Warnings"), ("info", "Info")):
        rows = [f for f in doc["findings"] if f["severity"] == sev]
        out += ["", f"## {title} ({len(rows)})", ""]
        if not rows:
            out.append("None.")
            continue
        out += ["| Check | Subject | Finding |", "|---|---|---|"]
        out += [f"| {f['check']} | {esc(f['subject'])} | {esc(f['message'])} |" for f in rows]
    return "\n".join(out) + "\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--data", default="data", help="data/ directory (default: data)")
    ap.add_argument("--docs", default="docs", help="docs/ directory (default: docs)")
    ap.add_argument("--out", help="write the Markdown report here (default: stdout)")
    ap.add_argument("--json", help="write the JSON report here")
    ap.add_argument("--strict", action="store_true", help="exit 1 when any error-severity finding exists")
    ap.add_argument("--quiet", action="store_true", help="print only the one-line summary")
    a = ap.parse_args(argv)
    try:
        rep = run(a.data, a.docs)
    except (OSError, ValueError, KeyError) as e:
        print(f"m4_check: cannot load inputs: {type(e).__name__}: {e}", file=sys.stderr)
        return 2
    doc = to_json(rep)
    md = to_markdown(doc)
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(md)
    elif not a.quiet:
        sys.stdout.write(md)
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as f:
            json.dump(doc, f, indent=2, sort_keys=True)
            f.write("\n")
    t = doc["summary"]["total"]
    print(f"m4_check: {t['error']} errors, {t['warn']} warnings, {t['info']} info "
          f"({rep.elapsed:.2f} s)", file=sys.stderr)
    return 1 if a.strict and t["error"] else 0


if __name__ == "__main__":
    sys.exit(main())
