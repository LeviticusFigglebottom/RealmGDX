"""U rules: duplicate ids and near-duplicate biomes or cultures."""
from __future__ import annotations

import itertools
import json

from .base import Finding, dig, walk

NEAR_DUP_THRESHOLD = 0.90   # Jaccard over flattened leaf pairs


def rule_duplicate_ids(repo, reg):
    """U201: an id defined twice inside one list, or twice across the files of one registry."""
    out = []
    for rel, obj in sorted(repo.files.items()):
        for path, key, val in walk(obj):
            if not (isinstance(val, list) and len(val) > 1 and all(isinstance(x, dict) for x in val)):
                continue
            seen = {}
            for i, x in enumerate(val):
                xid = x.get("id")
                if not isinstance(xid, str):
                    continue
                if xid in seen:
                    out.append(Finding("U201", "error", rel, xid,
                                       f"id '{xid}' appears twice in {path} (items {seen[xid]} and {i})", path))
                else:
                    seen[xid] = i

    def across(name, sources):
        owner = {}
        for rel, ids in sources:
            for i in ids:
                if i in owner and owner[i] != rel:
                    out.append(Finding("U201", "error", rel, i, f"{name} id '{i}' is also defined in {owner[i]}"))
                owner.setdefault(i, rel)

    across("structure type", [(rel, [t.get("id") for t in (f or {}).get("types") or [] if isinstance(t, dict)])
                              for rel, f in repo.area("structures/types")])
    across("quest template", [(rel, [t.get("id") for t in (repo.get(rel) or {}).get("templates") or []
                                     if isinstance(t, dict)])
                              for rel in ("quests/story_templates.json", "quests/dark_templates.json")])
    w = repo.get("combat/weapons.json") or {}
    across("combat item", [("combat/weapons.json", [x.get("id") for s in ("melee", "ranged", "ammo", "thrown")
                                                    for x in w.get(s) or [] if isinstance(x, dict)]),
                           ("combat/shields.json", [x.get("id") for x in (repo.get("combat/shields.json") or {})
                                                    .get("shields") or [] if isinstance(x, dict)]),
                           ("combat/improvised.json", [x.get("id") or x.get("tag") for x in (repo.get("combat/improvised.json") or {})
                                                       .get("items") or [] if isinstance(x, dict)])])
    across("MatterSim material", [
        ("magic/materials.json", [m.get("name") for m in (repo.get("magic/materials.json") or {}).get("materials") or []
                                  if isinstance(m, dict)]),
        ("monsters/materials.json", list((repo.get("monsters/materials.json") or {}).get("materials") or {})),
    ])
    return out


def _leaves(o, prefix=""):
    """Flattened (path, value) pairs; lists are treated as sets of their leaves under the same path."""
    if isinstance(o, dict):
        for k, v in o.items():
            yield from _leaves(v, f"{prefix}.{k}")
    elif isinstance(o, list):
        for v in o:
            yield from _leaves(v, f"{prefix}[]")
    else:
        yield prefix, json.dumps(o, sort_keys=True)


def jaccard(a, b):
    sa, sb = set(_leaves(a)), set(_leaves(b))
    if not sa and not sb:
        return 1.0
    return len(sa & sb) / len(sa | sb)


def _hexes(biome):
    out = set()
    for g in (dig(biome, "palette.groups", {}) or {}).values():
        if isinstance(g, dict):
            out |= {h.lower() for h in g.get("hex") or [] if isinstance(h, str)}
    return out


def rule_near_duplicates(repo, reg, threshold=NEAR_DUP_THRESHOLD):
    """U202 near-identical biome palettes or settlement blocks, culture architecture or settlement blocks.
    U203 the same palette ramp declared by two biomes (BIOMES.md §4 rule 7: promote it to _shared_palette.json)."""
    out = []
    biomes = [(rel, b) for rel, b in repo.area("biomes", shared=False) if isinstance(b, dict)]
    for (ra, a), (rb, b) in itertools.combinations(biomes, 2):
        ha, hb = _hexes(a), _hexes(b)
        if ha and hb:
            pal = len(ha & hb) / len(ha | hb)
            if pal >= threshold:
                out.append(Finding("U202", "warn", ra, f"palette~{b.get('id')}",
                                   f"palette of '{a.get('id')}' is {pal:.0%} identical to '{b.get('id')}' ({rb})",
                                   "$.palette.groups"))
        if isinstance(a.get("settlement"), dict) and isinstance(b.get("settlement"), dict):
            s = jaccard(a["settlement"], b["settlement"])
            if s >= threshold:
                out.append(Finding("U202", "warn", ra, f"settlement~{b.get('id')}",
                                   f"settlement block of '{a.get('id')}' is {s:.0%} identical to '{b.get('id')}' ({rb})",
                                   "$.settlement"))
    ramps = {}
    for rel, b in biomes:
        for g, gv in (dig(b, "palette.groups", {}) or {}).items():
            if isinstance(gv, dict) and isinstance(gv.get("hex"), list) and gv["hex"]:
                ramp = tuple(h.lower() for h in gv["hex"] if isinstance(h, str))
                ramps.setdefault(ramp, []).append((b.get("id"), g, rel))
    for ramp, users in ramps.items():
        if len({u[0] for u in users}) > 1:
            names = ", ".join(f"{u[0]}.{u[1]}" for u in users)
            for bid, g, rel in users:
                out.append(Finding("U203", "warn", rel, f"ramp:{g}",
                                   f"palette group '{g}' has the same hex ramp as another biome ({names}); "
                                   "promote it to biomes/_shared_palette.json", f"$.palette.groups.{g}"))

    cultures = [(rel, c) for rel, c in repo.area("cultures", shared=False) if isinstance(c, dict)]
    for (ra, a), (rb, b) in itertools.combinations(cultures, 2):
        for block in ("architecture", "settlement"):
            if isinstance(a.get(block), dict) and isinstance(b.get(block), dict):
                s = jaccard(a[block], b[block])
                if s >= threshold:
                    out.append(Finding("U202", "warn", ra, f"{block}~{b.get('id')}",
                                       f"{block} block of culture '{a.get('id')}' is {s:.0%} identical to "
                                       f"'{b.get('id')}' ({rb})", f"$.{block}"))
    return out
