"""S rules: parse errors, duplicate JSON keys and required keys per area."""
from __future__ import annotations

import os

from .base import Finding, dig

# Required keys per area, inferred from docs/BIOMES.md §3, docs/CULTURES.md and the keys every current file shares.
# Dotted names are nested paths. Only keys the engine or another area reads are listed, so
# new optional blocks stay free.
BIOME_REQUIRED = [
    "id", "name", "family", "rollout", "tagline", "placement", "terrain", "palette", "palette.groups",
    "palette.roles", "flora", "pois", "settlement", "settlement.special_buildings", "settlement.max_tier",
    "quirks", "distinct_from", "rng_streams",
]
CULTURE_REQUIRED = [
    "id", "kind", "rollout", "language_family", "theme_text", "seeding", "trait_means", "names",
    "architecture", "settlement", "faith", "law", "death_customs", "biome_variants",
]
THEME_CULTURE_REQUIRED = ["culture", "display", "names"]
PALETTE_GROUP_REQUIRED = ["hex", "sway", "glow", "surface"]
QUIRK_REQUIRED = ["id", "kind", "doc"]
POI_REQUIRED = ["poi", "weight"]
STRUCTURE_TYPE_REQUIRED = ["id", "group", "role", "rollout"]
QUEST_TEMPLATE_REQUIRED = ["id", "applies_to", "beats"]
SPECIES_REQUIRED = ["archetype"]


def _missing(obj, keys):
    return [k for k in keys if dig(obj, k, _MISSING) is _MISSING]


_MISSING = object()


def rule_parse(repo):
    """S001 parse errors and S002 duplicate keys inside one JSON object."""
    out = []
    for rel, msg in sorted(repo.parse_errors.items()):
        sev = "warn" if msg.startswith("UTF-8 byte-order mark") and rel in repo.files else "error"
        out.append(Finding("S001", sev, rel, "parse", msg))
    for rel, path, key in repo.dup_keys:
        out.append(Finding("S002", "error", rel, f"{path}.{key}",
                           f"key '{key}' appears twice in {path}; JSON keeps only the last value"))
    return out


def rule_shape(repo):
    """S003 required keys per area, S004 file id must match the file name."""
    out = []

    def need(rel, obj, keys, what):
        if not isinstance(obj, dict):
            out.append(Finding("S003", "error", rel, what, f"{what} is not a JSON object"))
            return
        for k in _missing(obj, keys):
            out.append(Finding("S003", "error", rel, f"{what}:{k}", f"{what} is missing required key '{k}'"))

    for rel, b in repo.area("biomes", shared=False):
        need(rel, b, BIOME_REQUIRED, "biome")
        if not isinstance(b, dict):
            continue
        stem = os.path.splitext(os.path.basename(rel))[0]
        if b.get("id") not in (None, stem):
            out.append(Finding("S004", "error", rel, str(b.get("id")),
                               f"biome id '{b.get('id')}' does not match file name '{stem}'"))
        groups = dig(b, "palette.groups", {})
        if isinstance(groups, dict):
            for g, gv in groups.items():
                need(rel, gv, PALETTE_GROUP_REQUIRED, f"palette group {g}")
        for i, q in enumerate(b.get("quirks") or []):
            need(rel, q, QUIRK_REQUIRED, f"quirks[{i}]")
        for i, p in enumerate(b.get("pois") or []):
            need(rel, p, POI_REQUIRED, f"pois[{i}]")

    for rel, c in repo.area("cultures", shared=False):
        need(rel, c, CULTURE_REQUIRED, "culture")
        stem = os.path.splitext(os.path.basename(rel))[0]
        if isinstance(c, dict) and c.get("id") not in (None, stem):
            out.append(Finding("S004", "error", rel, str(c.get("id")),
                               f"culture id '{c.get('id')}' does not match file name '{stem}'"))

    for rel, c in repo.area("themes/fantasy/cultures", shared=False):
        need(rel, c, THEME_CULTURE_REQUIRED, "theme culture")
        stem = os.path.splitext(os.path.basename(rel))[0]
        if isinstance(c, dict) and c.get("culture") not in (None, stem):
            out.append(Finding("S004", "error", rel, str(c.get("culture")),
                               f"theme culture '{c.get('culture')}' does not match file name '{stem}'"))

    for rel, f in repo.area("structures/types"):
        for i, t in enumerate((f or {}).get("types") or []):
            need(rel, t, STRUCTURE_TYPE_REQUIRED, f"types[{i}]")

    for rel in ("quests/story_templates.json", "quests/dark_templates.json"):
        for i, t in enumerate((repo.get(rel) or {}).get("templates") or []):
            need(rel, t, QUEST_TEMPLATE_REQUIRED, f"templates[{i}]")

    species = dig(repo.get("monsters/species.json") or {}, "species", {})
    if isinstance(species, dict):
        for sid, s in species.items():
            need("monsters/species.json", s, SPECIES_REQUIRED, f"species {sid}")
    return out


def rule_index(repo):
    """S005 registry index files list exactly the files/entries that exist."""
    out = []

    def compare(index_rel, listed, actual, what):
        for x in sorted(set(listed) - set(actual)):
            out.append(Finding("S005", "error", index_rel, x, f"{what} '{x}' is listed in the index but not defined"))
        for x in sorted(set(actual) - set(listed)):
            out.append(Finding("S005", "error", index_rel, x, f"{what} '{x}' is defined but missing from the index"))
        seen = set()
        for x in listed:
            if x in seen:
                out.append(Finding("S005", "error", index_rel, x, f"{what} '{x}' is listed twice in the index"))
            seen.add(x)

    bi = repo.get("biomes/_index.json")
    if isinstance(bi, dict) and isinstance(bi.get("biomes"), list):
        compare("biomes/_index.json", [b.get("id") for b in bi["biomes"] if isinstance(b, dict)],
                [b.get("id") for _, b in repo.area("biomes", shared=False) if isinstance(b, dict)], "biome")
    ci = repo.get("cultures/_index.json")
    if isinstance(ci, dict) and isinstance(ci.get("cultures"), list):
        compare("cultures/_index.json", [c.get("id") for c in ci["cultures"] if isinstance(c, dict)],
                [c.get("id") for _, c in repo.area("cultures", shared=False) if isinstance(c, dict)], "culture")
    si = repo.get("structures/_index.json")
    if isinstance(si, dict) and isinstance(si.get("registry"), list):
        actual = []
        for _, f in repo.area("structures/types"):
            actual += [t.get("id") for t in (f or {}).get("types") or [] if isinstance(t, dict)]
        compare("structures/_index.json", [r.get("id") for r in si["registry"] if isinstance(r, dict)],
                actual, "structure type")
    return out
