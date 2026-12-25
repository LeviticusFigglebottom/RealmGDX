"""R111: natural-attack references resolve on the species' own archetype.

A species names its archetype (`monsters/species.json` -> species.<id>.archetype), and the archetype holds the
natural attacks (`monsters/archetypes.json` -> archetypes.<id>.attacks[].id). A field inside a species that names
an attack (today the `throws` hook's `attack`, see species.json -> hook_kinds.throws) must name an attack of
*that* archetype; an attack that only exists on another archetype is still an error. A species whose archetype is
not defined is an error too.
"""
from __future__ import annotations

from .base import Finding, dig, walk

SPECIES_REL = "monsters/species.json"
ARCHETYPES_REL = "monsters/archetypes.json"
# keys, anywhere inside one species entry, whose value names one of the archetype's attacks
ATTACK_REF_KEYS = {"attack", "attack_id", "attack_ids"}
# hook kinds that are a natural attack and must say which one
ATTACK_HOOK_KINDS = {"throws"}


def _attack_ids(arch):
    """Attack ids of one archetype; attacks[] holds dicts with an `id` (or bare strings)."""
    out = set()
    lst = arch.get("attacks") if isinstance(arch, dict) else None
    for a in lst if isinstance(lst, list) else []:
        if isinstance(a, dict) and isinstance(a.get("id"), str):
            out.add(a["id"])
        elif isinstance(a, str):
            out.add(a)
    return out


def rule_attack_refs(repo, reg):
    out = []
    species = dig(repo.get(SPECIES_REL) or {}, "species", None)
    if not isinstance(species, dict):
        return out
    arch_file = repo.get(ARCHETYPES_REL)
    archetypes = dig(arch_file or {}, "archetypes", None)
    archetypes = archetypes if isinstance(archetypes, dict) else {}
    where_reg = f"{ARCHETYPES_REL} → archetypes" + ("" if arch_file is not None else " (file missing)")
    attacks = {aid: _attack_ids(a) for aid, a in archetypes.items()}
    owners = {}   # attack id -> archetypes that have it, for the message
    for aid, ids in attacks.items():
        for i in ids:
            owners.setdefault(i, []).append(aid)

    for sid, sp in sorted(species.items()):
        if not isinstance(sp, dict):
            continue
        base = f"$.species.{sid}"
        arch = sp.get("archetype")
        known_arch = isinstance(arch, str) and arch in attacks
        if not known_arch and "archetype" in sp:
            out.append(Finding("R111", "error", SPECIES_REL, f"archetype:{sid}:{arch}",
                               f"species '{sid}' has archetype '{arch}', which is not in {where_reg}",
                               f"{base}.archetype"))
        for path, key, val in walk(sp, base):
            if isinstance(val, dict) and val.get("kind") in ATTACK_HOOK_KINDS \
                    and not any(k in val for k in ATTACK_REF_KEYS):
                out.append(Finding("R111", "warn", SPECIES_REL, f"{sid}:{val['kind']}",
                                   f"species '{sid}' has a '{val['kind']}' hook with no 'attack'; it should name "
                                   f"an attack of its archetype", path))
            if key not in ATTACK_REF_KEYS:
                continue
            refs = [val] if not isinstance(val, list) else val
            for t in refs:
                if not known_arch:
                    if "archetype" not in sp:   # an unknown archetype is already reported once above
                        out.append(Finding("R111", "error", SPECIES_REL, f"{sid}:{t}",
                                           f"species '{sid}' names attack '{t}' but has no archetype, so the "
                                           "attack cannot resolve", path))
                elif not isinstance(t, str) or t not in attacks[arch]:
                    elsewhere = owners.get(t) if isinstance(t, str) else None
                    hint = f" (it is an attack of {', '.join(sorted(elsewhere))})" if elsewhere else ""
                    have = ", ".join(sorted(attacks[arch])) or "none"
                    out.append(Finding("R111", "error", SPECIES_REL, f"{sid}:{t}",
                                       f"species '{sid}' names attack '{t}', which is not an attack of its "
                                       f"archetype '{arch}' (has: {have}){hint}", path))
    return out
