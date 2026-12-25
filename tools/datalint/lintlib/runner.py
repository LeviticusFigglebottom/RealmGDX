"""Runs every rule, applies the baseline and renders the report."""
from __future__ import annotations

import json
import os
import time
from collections import Counter

from . import (registries, rules_attacks, rules_dupes, rules_kinds, rules_links, rules_refs, rules_rng, rules_shape,
               rules_situations)
from .base import SEV_RANK, Finding, load_repo
from .contract import parse_contract

# id, title, function(repo, reg) -> [Finding]
RULES = [
    ("S001", "parse errors and BOMs", lambda repo, reg: rules_shape.rule_parse(repo)),
    ("S003", "required keys per area, ids match file names", lambda repo, reg: rules_shape.rule_shape(repo)),
    ("S005", "index files list exactly what exists", lambda repo, reg: rules_shape.rule_index(repo)),
    ("R101", "biome ids and families", rules_refs.rule_biome_refs),
    ("R102", "culture ids and theme culture files", rules_refs.rule_culture_refs),
    ("R103", "special buildings, structure types, variants, POIs", rules_refs.rule_structure_refs),
    ("R104", "material ids and refs", rules_refs.rule_material_refs),
    ("R105", "quest template ids vs dialogue beats", rules_refs.rule_quest_refs),
    ("R106", "deed, event and Situation kinds vs SIM_CONTRACT", rules_kinds.rule_kinds),
    ("R107", "theme-pack coverage of content tokens", rules_kinds.rule_theme_tokens),
    ("R108", "weapon, species, lair and item tokens used anywhere", rules_kinds.rule_content_tokens),
    ("R109", "POI situations vs situation kinds' POI lists, both ways", rules_links.rule_poi_situation_link),
    ("R110", "PolicyEnacted/PolicyRepealed subkinds vs declared policy tags", rules_kinds.rule_policy_tags),
    ("R111", "natural-attack references resolve on the species' archetype", rules_attacks.rule_attack_refs),
    ("R112", "situation/situations fields hold bare SituationKind ids", rules_situations.rule_situation_ids),
    ("U201", "duplicate ids", rules_dupes.rule_duplicate_ids),
    ("U202", "near-duplicate biomes and cultures; shared palette ramps", rules_dupes.rule_near_duplicates),
    ("K301", "RNG stream names vs SIM_CONTRACT and schema", rules_rng.rule_streams),
    ("K302", "knob names vs schema", rules_rng.rule_knobs),
]
# rules that emit more than one id
RULE_FAMILY = {"S001": ("S001", "S002"), "S003": ("S003", "S004"), "U202": ("U202", "U203")}


def run(data_dir, contract_path=None, schema_path=None, only=None):
    t0 = time.perf_counter()
    repo = load_repo(data_dir)
    if contract_path:
        repo.contract = parse_contract(contract_path)
    if schema_path:
        with open(schema_path, encoding="utf-8") as f:
            repo.schema = json.load(f)
        repo.schema_path = schema_path
    reg = registries.build(repo)
    findings = []
    for rid, _title, fn in RULES:
        if only and not any(r in only for r in RULE_FAMILY.get(rid, (rid,))):
            continue
        res = fn(repo, reg)
        if only:
            res = [f for f in res if f.rule in only]
        findings += res
    # de-duplicate identical findings (same key and message)
    uniq = {}
    for f in findings:
        uniq.setdefault((f.key, f.message, f.where), f)
    findings = sorted(uniq.values(), key=lambda f: (SEV_RANK[f.severity], f.rule, f.file, f.subject, f.where))
    stats = {"files": len(repo.files) + len(repo.parse_errors), "seconds": time.perf_counter() - t0}
    return findings, stats


def load_baseline(path):
    if not path or not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    return set(data.get("known", []))


def write_baseline(path, findings):
    keys = sorted({f.key for f in findings if f.severity == "error"})
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"doc": "Known datalint errors accepted on " + time.strftime("%Y-%m-%d")
                   + ". CI fails only on errors not listed here. Regenerate with --write-baseline after the data "
                     "owners fix or accept findings; never add new keys by hand.",
                   "known": keys}, f, indent=1)
        f.write("\n")


def render_text(findings, stats, baselined=0, stale=()):
    lines = []
    by_sev = Counter(f.severity for f in findings)
    for sev in ("error", "warn", "info"):
        group = [f for f in findings if f.severity == sev]
        if not group:
            continue
        lines.append(f"== {sev.upper()} ({len(group)})")
        for f in group:
            where = f" {f.where}" if f.where else ""
            lines.append(f"  {f.rule} {f.file}{where}: {f.message}")
    by_rule = Counter((f.rule, f.severity) for f in findings)
    lines.append("")
    lines.append("Summary by rule: " + ", ".join(f"{r}/{s}={n}" for (r, s), n in sorted(by_rule.items())) if by_rule
                 else "Summary by rule: none")
    tail = f"{by_sev.get('error', 0)} errors, {by_sev.get('warn', 0)} warnings, {by_sev.get('info', 0)} info"
    if baselined:
        tail += f" ({baselined} known errors hidden by the baseline)"
    lines.append(f"datalint: {stats['files']} files in {stats['seconds']:.2f} s; {tail}")
    for k in stale:
        lines.append(f"  baseline entry no longer found (fixed; regenerate the baseline): {k}")
    return "\n".join(lines)


def to_json(findings, stats):
    return {"stats": stats,
            "findings": [dict(rule=f.rule, severity=f.severity, file=f.file, where=f.where, subject=f.subject,
                              message=f.message, key=f.key) for f in findings]}
