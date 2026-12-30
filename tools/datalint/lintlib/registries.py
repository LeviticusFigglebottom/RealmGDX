"""Id registries built once from the loaded data, the contract and the config schema."""
from __future__ import annotations

from dataclasses import dataclass, field

from .base import dig


@dataclass
class Registries:
    biomes: set = field(default_factory=set)
    biome_families: set = field(default_factory=set)
    cultures: set = field(default_factory=set)
    pois: set = field(default_factory=set)
    structure_types: set = field(default_factory=set)
    structure_variants_theme: set = field(default_factory=set)
    structure_type_variants: dict = field(default_factory=dict)   # type -> set(variant ids)
    exterior_features: set = field(default_factory=set)
    species: set = field(default_factory=set)
    animal_bodies: set = field(default_factory=set)  # data/creatures/<id>.json: the animal kit's bodies
    loot_items: set = field(default_factory=set)
    lairs: set = field(default_factory=set)
    combat_items: set = field(default_factory=set)   # wpn.* ammo.* shd.* kit.*
    gear_materials: set = field(default_factory=set)
    craft_materials: set = field(default_factory=set)
    matter: set = field(default_factory=set)         # MatterSim material names
    material_files: dict = field(default_factory=dict)  # rel path -> set(ids) for "path#id" refs
    quest_templates: set = field(default_factory=set)
    knobs: set = field(default_factory=set)
    rng_registry: set = field(default_factory=set)
    stream_constants: set = field(default_factory=set)
    stream_domains: set = field(default_factory=set)
    situation_kinds: set = field(default_factory=set)
    deed_kinds: set = field(default_factory=set)
    event_kinds: set = field(default_factory=set)
    event_aliases: set = field(default_factory=set)


def _ids(lst, key="id"):
    return {x.get(key) for x in (lst or []) if isinstance(x, dict) and isinstance(x.get(key), str)}


def build(repo) -> Registries:
    r = Registries()
    for _, b in list(repo.area("biomes", shared=False)) + list(repo.area("world/region_biomes", shared=False)):
        if isinstance(b, dict) and isinstance(b.get("id"), str):
            r.biomes.add(b["id"])
            if isinstance(b.get("family"), str):
                r.biome_families.add(b["family"])
    # ... and the country's own biomes, which the Chronicle's registry does not list (world/region_registry.json)
    for b in (dig(repo.get("biomes/_index.json") or {}, "biomes", []) or []) + (dig(repo.get("world/region_registry.json") or {}, "add", []) or []):
        if isinstance(b, dict) and isinstance(b.get("family"), str):
            r.biome_families.add(b["family"])
    for _, c in repo.area("cultures", shared=False):
        if isinstance(c, dict) and isinstance(c.get("id"), str):
            r.cultures.add(c["id"])
    r.pois = _ids(dig(repo.get("biomes/_pois.json") or {}, "pois", []))

    for _, f in repo.area("structures/types"):
        for t in (f or {}).get("types") or []:
            if isinstance(t, dict) and isinstance(t.get("id"), str):
                r.structure_types.add(t["id"])
                v = t.get("variants")
                r.structure_type_variants[t["id"]] = set(v) if isinstance(v, dict) else set()
    tt = repo.get("themes/fantasy/structures/types.json") or {}
    if isinstance(tt.get("variants"), dict):
        r.structure_variants_theme = set(tt["variants"])
    vocab = repo.get("structures/_vocab.json") or {}
    r.exterior_features = {x for x in vocab.get("exterior_features") or [] if isinstance(x, str)}

    r.species = set(dig(repo.get("monsters/species.json") or {}, "species", {}) or {})
    # Tame and ridden animals (data/ai/yard_animals.json, data/ai/mounts.json) name a body of the animal kit,
    # one file per species under data/creatures/, not a monster species.
    # The bodies of the land's herds and flocks (fauna.json names them) are files beside it.
    for _, c in repo.area("creatures", shared=False) + repo.area("themes/fantasy/lands/fauna_creatures", shared=False):
        if isinstance(c, dict) and isinstance(c.get("id"), str):
            r.animal_bodies.add(c["id"])
    r.loot_items = set(dig(repo.get("monsters/loot.json") or {}, "items", {}) or {})
    r.lairs = set(dig(repo.get("monsters/lairs.json") or {}, "lairs", {}) or {})

    w = repo.get("combat/weapons.json") or {}
    for sec in ("melee", "ranged", "ammo", "thrown"):
        r.combat_items |= _ids(w.get(sec))
    r.combat_items |= _ids((repo.get("combat/shields.json") or {}).get("shields"))
    imp = (repo.get("combat/improvised.json") or {}).get("items")
    r.combat_items |= _ids(imp) | _ids(imp, "tag")
    r.gear_materials = _ids((repo.get("combat/gear_materials.json") or {}).get("materials"))

    cm = (repo.get("crafting/materials.json") or {}).get("materials") or []
    r.craft_materials = _ids(cm)
    mag = repo.get("magic/materials.json") or {}
    mon = repo.get("monsters/materials.json") or {}
    r.matter |= _ids(mag.get("materials"), "name")
    r.matter |= {x for x in mag.get("base_materials_assumed") or [] if isinstance(x, str)}
    r.matter |= set(mon.get("materials") or {})
    for m in cm:
        if isinstance(m, dict):
            nm = dig(m, "matter.name")
            if isinstance(nm, str):
                r.matter.add(nm)
    r.material_files = {
        "data/crafting/materials.json": r.craft_materials,
        "data/magic/materials.json": _ids(mag.get("materials"), "name"),
        "data/monsters/materials.json": set(mon.get("materials") or {}),
        "data/combat/gear_materials.json": r.gear_materials,
    }

    for rel in ("quests/story_templates.json", "quests/dark_templates.json"):
        r.quest_templates |= _ids((repo.get(rel) or {}).get("templates"))

    if repo.schema:
        r.knobs = {k.get("key") for k in repo.schema.get("knobs") or [] if isinstance(k, dict)}
        r.rng_registry = {s.get("stream") for s in repo.schema.get("rng_streams") or [] if isinstance(s, dict)}
    if repo.contract:
        c = repo.contract
        r.stream_constants = set(c.streams)
        r.stream_domains = set(c.domains)
        r.situation_kinds = set(c.enum("SituationKind"))
        r.deed_kinds = set(c.enum("DeedKind")) - {"None"}
        r.event_kinds = set(c.enum("EventKind")) - {"None"}
        r.event_aliases = set(c.event_aliases)
    return r
