"""R106 deed, event and Situation kinds against docs/SIM_CONTRACT.md; R107 theme-pack token coverage;
R108 content tokens (weapons, species, items, lairs) used anywhere; R110 policy event subkinds vs policy tags."""
from __future__ import annotations

import re

from .base import Finding, dig, walk
from .rules_refs import IDENT, SENTINELS, SKIP_FILES, _idents, _scan

KIND_RE = re.compile(r"^[A-Z][A-Za-z]+$")
LEAD_KIND = re.compile(r"^([A-Z][A-Za-z]+)\b")
DEED_KEY = re.compile(r"^deed\.([A-Za-z]+)$")
EVENT_KEY = re.compile(r"^event\.([A-Za-z]+)$")
REQ_KIND = re.compile(r"^request\.kind\.([a-z_]+)$")
NOT_JUDGED = {"Death", "BuildingDamaged"}


def rule_kinds(repo, reg):
    out = []
    if not reg.deed_kinds:
        return out
    deeds, events = reg.deed_kinds, reg.event_kinds | reg.event_aliases
    surf = repo.get("surfacing/channels.json")
    notice_only = set()
    if isinstance(surf, dict) and isinstance(surf.get("notice_only_events"), dict):
        notice_only = {
            k for k, v in surf["notice_only_events"].items()
            if isinstance(k, str) and isinstance(v, str) and v.strip()
        }
    for rel, path, key, val in _scan(repo):
        ev_valid = events | notice_only if rel == "surfacing/channels.json" else events
        for rx, valid, what, sect in ((DEED_KEY, deeds, "DeedKind", "§10.1"),
                                      (EVENT_KEY, ev_valid, "EventKind or alias", "§6.12")):
            m = rx.match(key)
            if not m or m.group(1) in valid:
                continue
            name = m.group(1)
            proper = next((v for v in valid if v.lower() == name.lower()), None)
            if proper:
                out.append(Finding("R106", "warn", rel, key,
                                   f"'{key}' should be spelled '{key.split('.')[0]}.{proper}' as in SIM_CONTRACT {sect}",
                                   path))
            else:
                out.append(Finding("R106", "error", rel, key,
                                   f"'{key}': '{name}' is not a {what} in SIM_CONTRACT {sect}", path))
        m = REQ_KIND.match(key)
        if m and m.group(1) not in reg.situation_kinds:
            out.append(Finding("R106", "error", rel, key,
                               f"'{key}': '{m.group(1)}' is not a SituationKind in SIM_CONTRACT §6.11", path))
        if key == "deed_kind":
            for t in [val] if isinstance(val, str) else []:
                if KIND_RE.match(t) and t not in deeds:
                    out.append(Finding("R106", "error", rel, t, f"deed_kind '{t}' is not a DeedKind", path))
        elif key == "deed" and isinstance(val, str):
            lm = LEAD_KIND.match(val)
            if lm and lm.group(1) not in deeds and lm.group(1) not in events and lm.group(1) not in ("None", "No"):
                out.append(Finding("R106", "warn", rel, lm.group(1),
                                   f"deed text starts with '{lm.group(1)}', which is not a DeedKind", path))
        elif key in ("deeds", "deed_kinds_append") and isinstance(val, list):
            for t in val:
                if isinstance(t, str) and KIND_RE.match(t) and t not in deeds:
                    out.append(Finding("R106", "error", rel, t, f"'{t}' is not a DeedKind", path))
        elif key in ("event_kinds_append",) and isinstance(val, list):
            for t in val:
                if isinstance(t, str) and t not in events:
                    out.append(Finding("R106", "error", rel, t, f"requested event kind '{t}' is not in the contract",
                                       path))
        elif key == "events" and isinstance(val, list):
            for i, e in enumerate(val):
                k = e.get("kind") if isinstance(e, dict) else None
                if isinstance(k, str) and KIND_RE.match(k) and k not in events:
                    out.append(Finding("R106", "error", rel, k, f"event kind '{k}' is not an EventKind or alias",
                                       f"{path}[{i}]"))
        elif key == "situation_kind":   # `situation`/`situations` fields are R112's
            for t in _idents(val):
                if t not in reg.situation_kinds and t not in SENTINELS:
                    out.append(Finding("R106", "error", rel, t, f"'{t}' is not a SituationKind", path))

    # canonical judgement table coverage
    jrel = "dialogue/deed_surfacing.json"
    table = dig(repo.get(jrel) or {}, "judgement.deeds", None)
    if isinstance(table, dict):
        have = {k.split(".", 1)[1] for k in table if k.startswith("deed.")}
        for k in sorted(deeds - NOT_JUDGED - have, key=lambda x: repo.contract.enum("DeedKind")[x]):
            out.append(Finding("R106", "warn", jrel, f"deed.{k}",
                               f"DeedKind '{k}' has no row in the canonical judgement table (SIM_CONTRACT §10.1)",
                               "$.judgement.deeds"))
    # situation_kinds.json core list must match the enum and its core_index
    srel = "quests/situation_kinds.json"
    sk = repo.get(srel)
    enum = repo.contract.enum("SituationKind")
    if isinstance(sk, dict):
        for path, key, val in walk(sk):
            if isinstance(val, dict) and "core_index" in val:
                name = key if isinstance(key, str) else val.get("id")
                if name in enum and val["core_index"] != enum[name]:
                    out.append(Finding("R106", "error", srel, name,
                                       f"core_index {val['core_index']} for '{name}' differs from SituationKind "
                                       f"{enum[name]}", path))
                elif name not in enum:
                    out.append(Finding("R106", "error", srel, str(name),
                                       f"'{name}' has a core_index but is not a SituationKind", path))
    return out


# ------------------------------------------------------------------ R107 theme coverage
def _theme_dict(repo, rel, key):
    v = dig(repo.get(rel) or {}, key, None)
    return set(v) if isinstance(v, dict) else None


def rule_theme_tokens(repo, reg):
    out = []
    checks = [
        ("species", reg.species, "themes/fantasy/monsters/species.json", "species"),
        ("item", reg.loot_items, "themes/fantasy/monsters/items.json", "items"),
        ("lair", reg.lairs, "themes/fantasy/monsters/lairs.json", "lairs"),
        ("weapon shape", reg.combat_items, "themes/fantasy/combat/weapons.json", "nouns"),
        ("building type", reg.structure_types, "themes/fantasy/structures/types.json", "types"),
    ]
    for what, core, trel, key in checks:
        theme = _theme_dict(repo, trel, key)
        if theme is None:
            if core:
                out.append(Finding("R107", "error", trel, key, f"theme file or its '{key}' block is missing"))
            continue
        for t in sorted(core - theme):
            out.append(Finding("R107", "error", trel, t, f"{what} token '{t}' has no theme entry in {trel} → {key}"))
        for t in sorted(theme - core):
            out.append(Finding("R107", "warn", trel, t, f"theme {what} '{t}' has no core token (orphan noun)"))
    return out


# ------------------------------------------------------------------ R108 content tokens used anywhere
COMBAT_TOKEN = re.compile(r"^(wpn|ammo|shd|kit)\.[a-z0-9_.*]+$")
# The book of voices also holds cues that belong to no one species: the stone that grates when a hoard's keeper is roused
# (living_valley.gd cries it for whichever species keeps the hoard). Known in that one file only.
VOICES_OF_NO_SPECIES = {"hoard_keeper"}
SPECIES_KEYS = {"species", "prey", "species_set", "members_species", "spawn_species"}


def rule_content_tokens(repo, reg):
    out = []
    for rel, path, key, val in _scan(repo):
        for s in ([val] if isinstance(val, str) else [x for x in val if isinstance(x, str)] if isinstance(val, list)
                  else []) + ([k for k in val if isinstance(k, str)] if isinstance(val, dict) else []):
            if COMBAT_TOKEN.match(s):
                ok = s in reg.combat_items or (s.endswith("*") and any(c.startswith(s.rstrip("*")) for c in reg.combat_items))
                if not ok:
                    out.append(Finding("R108", "error", rel, s, f"weapon/shield/kit token '{s}' is not defined in "
                                       "combat/weapons.json, shields.json or improvised.json", path))
        if rel.startswith("themes/"):
            continue   # theme files hold nouns; R107 checks their coverage
        if key in SPECIES_KEYS and ".flora[" not in path and not (rel in ("monsters/species.json", "themes/fantasy/monsters/species.json")
                                        and path == "$.species"):
            for t in _idents(val, dict_keys=True):
                if rel == "ai/animal_voices.json" and t in VOICES_OF_NO_SPECIES:
                    continue
                if t not in reg.species and t not in reg.animal_bodies and t not in SENTINELS:
                    out.append(Finding("R108", "error", rel, f"species:{t}", f"unknown species token '{t}' (not in "
                                       "monsters/species.json nor a data/creatures/<id>.json body)", path))
        if key in ("lair", "lair_kind", "lairs") and not (rel in ("monsters/lairs.json", "themes/fantasy/monsters/lairs.json")
                                                         and path == "$.lairs"):
            for t in _idents(val, dict_keys=True):
                if t not in reg.lairs and t not in SENTINELS:
                    out.append(Finding("R108", "error", rel, f"lair:{t}", f"unknown lair token '{t}'", path))
        if key in ("loot", "items", "drops", "item") and rel.startswith("monsters/") and rel != "monsters/loot.json":
            for t in _idents(val, dict_keys=True):
                if t not in reg.loot_items and t not in SENTINELS:
                    out.append(Finding("R108", "warn", rel, f"item:{t}", f"unknown loot item token '{t}'", path))
    return out


# ------------------------------------------------------------------ R110 policy event subkinds vs policy tags
POLICY_EVENTS = ("PolicyEnacted", "PolicyRepealed")
POLICY_REGISTRY = "cultures/_shared.json"


def rule_policy_tags(repo, reg):
    """A PolicyEnacted/PolicyRepealed event carries its policy tag as `subkind` (SIM_CONTRACT §6.12), and every
    such tag must be declared in cultures/_shared.json -> policy_tags."""
    out = []
    tags = dig(repo.get(POLICY_REGISTRY) or {}, "policy_tags", None)
    known = set(tags) if isinstance(tags, dict) else set()
    where = f"{POLICY_REGISTRY} → policy_tags" + ("" if isinstance(tags, dict) else " (missing)")
    for rel, obj in sorted(repo.files.items()):
        if rel in SKIP_FILES:
            continue
        for path, _key, val in walk(obj):
            if not isinstance(val, dict) or val.get("kind") not in POLICY_EVENTS:
                continue
            kind = val["kind"]
            sub = val.get("subkind")
            if sub is None:
                out.append(Finding("R110", "warn", rel, kind,
                                   f"{kind} event has no subkind; it should name the policy tag", path))
                continue
            for t in [sub] if isinstance(sub, str) else sub if isinstance(sub, list) else [repr(sub)]:
                if not isinstance(t, str) or t not in known:
                    out.append(Finding("R110", "error", rel, f"policy:{t}",
                                       f"{kind} subkind '{t}' is not a policy tag in {where}", path))
    return out
