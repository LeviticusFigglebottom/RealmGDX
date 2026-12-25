"""R rules: dangling cross-references between areas."""
from __future__ import annotations

import re

from .base import Finding, dig, walk

IDENT = re.compile(r"^[a-z][a-z0-9_]*$")
TOKEN = re.compile(r"^[a-z][a-z0-9_]*(\.[a-z0-9_*]+)+$")
SENTINELS = {"any", "all", "none", "local", "members", "mixed", "own", "host", "same", "random", ""}
SKIP_FILES = {"config/schema.json"}   # its strings are documentation of types, not references


def _scan(repo):
    """(rel, path, key, value) for every dict entry outside SKIP_FILES."""
    for rel, obj in sorted(repo.files.items()):
        if rel in SKIP_FILES:
            continue
        for path, key, val in walk(obj):
            if key is not None:
                yield rel, path, key, val


def _idents(v, dict_keys=False):
    """Identifier-shaped strings held by v. dict values that are dicts are ignored unless dict_keys."""
    if isinstance(v, str):
        return [v] if IDENT.match(v) else []
    if isinstance(v, list):
        return [x for x in v if isinstance(x, str) and IDENT.match(x)]
    if isinstance(v, dict) and dict_keys:
        return [k for k in v if IDENT.match(k)]
    return []


# ------------------------------------------------------------------ R101 biomes
BIOME_DICT_KEYS = {"homeland_biomes", "biome_variants", "habitat", "suggest_biomes", "biomes.weights"}
BIOME_LIST_KEYS = {"top_biomes", "biome_present", "biome", "biomes.enabled", "prefers", "avoids"}
FAMILY_DICT_KEYS = {"tolerated_families"}
FAMILY_LIST_KEYS = {"biome_families", "biome_family", "avoid_families", "biome.family"}
# Blocks named "biomes" that hold tunables, not biome ids: (file, path). The region planner's biome settings
# (auto_count, min_share, river_prefer_m, ...) live under region_rules.json $.biomes; the ids it places come from
# data/biomes and data/world/region_country.json, which this rule still checks.
TUNABLE_BIOME_BLOCKS = {("world/region_rules.json", "$.biomes"),
                        ("themes/fantasy/lands/wide_country.json", "$.rules.biomes")}      # the same block, laid over it for a wide country
# A rule's words, not its value: {"seen", "line"} by knob key (New Journey's line beside each setting).
WORDS_BY_KNOB = "config/journey_words.json"


def rule_biome_refs(repo, reg):
    out = []
    for rel, path, key, val in _scan(repo):
        if rel == WORDS_BY_KNOB:
            continue
        orig = val
        toks = []
        if key in BIOME_DICT_KEYS:
            toks = _idents(val, dict_keys=True)
        elif key in BIOME_LIST_KEYS:
            if key in ("prefers", "avoids") and not path.endswith(f"adjacency.{key}"):
                continue
            toks = _idents(val)
        elif key == "biomes" and not rel.startswith("biomes/") and (rel, path) not in TUNABLE_BIOME_BLOCKS:
            if isinstance(val, dict) and isinstance(val.get("families"), dict):
                # A fit table (the region's set pieces): {default: weight, families: {family: weight}, <biome>: weight}:
                # its families are checked as families below, its default is no id.
                val = {k: v for k, v in val.items() if k not in ("default", "families")}
            toks = _idents(val, dict_keys=True)
        toks = [t for t in toks if t != "doc"]       # a block's own note, not an id
        for t in toks:
            if t not in reg.biomes and t not in SENTINELS:
                out.append(Finding("R101", "error", rel, t, f"unknown biome id '{t}'", path))
        ftoks = []
        if key == "biomes" and isinstance(orig, dict) and isinstance(orig.get("families"), dict) and not rel.startswith("biomes/"):
            ftoks = _idents(orig["families"], dict_keys=True)
        elif key in FAMILY_DICT_KEYS:
            ftoks = _idents(val, dict_keys=True)
        elif key in FAMILY_LIST_KEYS:
            ftoks = _idents(val)
        for t in ftoks:
            if t not in reg.biome_families and t not in SENTINELS:
                out.append(Finding("R101", "error", rel, f"family:{t}",
                                   f"unknown biome family '{t}' (families come from biome files' `family`)", path))
    return out


# ------------------------------------------------------------------ R102 cultures
CULTURE_KEYS = {"culture_ref", "culture", "cultures", "culture.enabled", "birth_culture", "home_culture"}


def rule_culture_refs(repo, reg):
    out = []
    for rel, path, key, val in _scan(repo):
        if key not in CULTURE_KEYS:
            continue
        if key == "cultures" and rel.startswith("cultures/"):
            continue
        for t in _idents(val, dict_keys=(key == "cultures")):
            if t == "doc":
                continue                             # a block's own note, not an id
            if t not in reg.cultures and t not in SENTINELS:
                out.append(Finding("R102", "error", rel, t, f"unknown culture id '{t}'", path))
    # theme pack must not name a culture the core does not have, and vice versa
    theme = {o.get("culture") for _, o in repo.area("themes/fantasy/cultures", shared=False) if isinstance(o, dict)}
    for t in sorted(reg.cultures - theme):
        out.append(Finding("R102", "error", "themes/fantasy/cultures", t,
                           f"culture '{t}' has no theme file themes/fantasy/cultures/{t}.json"))
    for t in sorted(x for x in theme - reg.cultures if x):
        out.append(Finding("R102", "error", f"themes/fantasy/cultures/{t}.json", t,
                           f"theme culture '{t}' has no core culture"))
    return out


# ------------------------------------------------------------------ R103 structures
PAIR_KINDS = {"feature", "poi", "condition"}


def _check_pair(out, reg, rel, where, special, pair):
    if not (isinstance(pair, list) and len(pair) >= 1 and isinstance(pair[0], str)):
        out.append(Finding("R103", "error", rel, special, f"mapping for '{special}' is not [type, variant]", where))
        return
    typ = pair[0]
    var = pair[1] if len(pair) > 1 and isinstance(pair[1], str) else ""
    var_id = var.split(" ")[0]
    if typ not in reg.structure_types and typ not in PAIR_KINDS:
        out.append(Finding("R103", "error", rel, f"{special}->{typ}",
                           f"'{special}' maps to structure type '{typ}', which is not defined in data/structures/types",
                           where))
        return
    if typ == "poi":
        if var_id and var_id not in reg.pois:
            out.append(Finding("R103", "error", rel, f"{special}->poi:{var_id}",
                               f"'{special}' maps to POI '{var_id}', which is not in biomes/_pois.json", where))
    elif typ in reg.structure_types and var_id:
        if var_id not in reg.structure_variants_theme and var_id not in reg.structure_type_variants.get(typ, set()):
            out.append(Finding("R103", "warn", rel, f"{special}->{typ}:{var_id}",
                               f"variant '{var_id}' of '{typ}' (for '{special}') has no theme name in "
                               "themes/fantasy/structures/types.json variants", where))
    elif typ == "feature" and var_id:
        if var_id not in reg.exterior_features and var_id not in reg.structure_variants_theme:
            out.append(Finding("R103", "warn", rel, f"{special}->feature:{var_id}",
                               f"feature '{var_id}' (for '{special}') is neither an exterior feature in "
                               "structures/_vocab.json nor a themed variant", where))


def rule_structure_refs(repo, reg):
    out = []
    vm = repo.get("structures/variation_matrix.json") or {}
    vrel = "structures/variation_matrix.json"
    vm_b = vm.get("biomes") if isinstance(vm.get("biomes"), dict) else {}
    vm_c = vm.get("cultures") if isinstance(vm.get("cultures"), dict) else {}

    def known_building(tok, specials):
        return (tok in specials or tok in reg.structure_types or tok in reg.structure_variants_theme
                or tok in reg.exterior_features)

    # mapping tables themselves
    for sec_name, sec in (("biomes", vm_b), ("cultures", vm_c)):
        for owner, row in sec.items():
            for special, pair in ((row or {}).get("specials") or {}).items():
                _check_pair(out, reg, vrel, f"$.{sec_name}.{owner}.specials.{special}", special, pair)
    for sec_name in ("burial", "execution", "plague_response"):
        for k, pair in (vm.get(sec_name) or {}).items():
            _check_pair(out, reg, vrel, f"$.{sec_name}.{k}", k, pair)
    for role, types in (vm.get("role_binding") or {}).items():
        for t in types if isinstance(types, list) else []:
            if isinstance(t, str) and t not in reg.structure_types:
                out.append(Finding("R103", "error", vrel, f"role:{role}->{t}",
                                   f"role_binding '{role}' lists unknown structure type '{t}'", f"$.role_binding.{role}"))

    # biome specials
    for rel, b in repo.area("biomes", shared=False):
        if not isinstance(b, dict):
            continue
        bid = b.get("id")
        specials = (vm_b.get(bid) or {}).get("specials") or {}
        for sb in dig(b, "settlement.special_buildings", []) or []:
            if isinstance(sb, str) and sb not in specials:
                sev = "warn" if known_building(sb, {}) else "error"
                out.append(Finding("R103", sev, rel, sb,
                                   f"special building '{sb}' has no mapping in variation_matrix.biomes.{bid}.specials",
                                   "$.settlement.special_buildings"))
        for i, p in enumerate(b.get("pois") or []):
            pid = p.get("poi") if isinstance(p, dict) else None
            if isinstance(pid, str) and pid not in reg.pois:
                out.append(Finding("R103", "error", rel, f"poi:{pid}", f"POI '{pid}' is not in biomes/_pois.json",
                                   f"$.pois[{i}]"))

    # culture specials, role variants and dark places
    for rel, c in repo.area("cultures", shared=False):
        if not isinstance(c, dict):
            continue
        cid = c.get("id")
        cspec = (vm_c.get(cid) or {}).get("specials") or {}
        for sb in dig(c, "architecture.special_buildings", []) or []:
            if isinstance(sb, str) and not known_building(sb, cspec):
                out.append(Finding("R103", "error", rel, sb,
                                   f"special building '{sb}' maps to no type, variant or feature "
                                   f"(variation_matrix.cultures.{cid}.specials)", "$.architecture.special_buildings"))
        for bid, bv in (c.get("biome_variants") or {}).items():
            bspec = dict(cspec)
            bspec.update((vm_b.get(bid) or {}).get("specials") or {})
            for sb in (bv or {}).get("special_buildings") or []:
                if isinstance(sb, str) and not known_building(sb, bspec):
                    out.append(Finding("R103", "error", rel, sb,
                                       f"biome_variants.{bid} special building '{sb}' maps to no type, variant or feature",
                                       f"$.biome_variants.{bid}.special_buildings"))
        for role, var in (dig(c, "architecture.role_variants", {}) or {}).items():
            if role not in (vm.get("role_binding") or {}):
                out.append(Finding("R103", "warn", rel, f"role:{role}",
                                   f"role '{role}' is not in variation_matrix.role_binding",
                                   "$.architecture.role_variants"))
            if isinstance(var, str) and IDENT.match(var) and not known_building(var, cspec):
                out.append(Finding("R103", "warn", rel, f"role:{role}->{var}",
                                   f"role variant '{var}' has no theme name and is not a type",
                                   "$.architecture.role_variants"))
        for src, sec in (("death_customs.burial", "burial"), ("death_customs.plague_response", "plague_response"),
                         ("settlement.dark_places.burial", "burial"),
                         ("settlement.dark_places.execution", "execution"),
                         ("settlement.dark_places.plague_pit", "plague_response")):
            for k in (dig(c, src, {}) or {}):
                if k not in (vm.get(sec) or {}):
                    out.append(Finding("R103", "error", rel, f"{sec}:{k}",
                                       f"{src} '{k}' has no row in variation_matrix.{sec}", f"$.{src}"))

    # poi_ref anywhere
    for rel, path, key, val in _scan(repo):
        if key == "poi_ref":
            for t in _idents(val):
                if t not in reg.pois:
                    out.append(Finding("R103", "error", rel, f"poi:{t}", f"poi_ref '{t}' is not in biomes/_pois.json",
                                       path))
    return out


# ------------------------------------------------------------------ R104 materials
MATTER_KEYS = {"material", "body_material", "web_material", "fuel_material"}
INTO = re.compile(r"_into$")
REF = re.compile(r"^(data/[\w/]+\.json)#(.+)$")


def rule_material_refs(repo, reg):
    out = []
    craft_prefixes = {m.split(".")[0] for m in reg.craft_materials if "." in m}
    all_mats = reg.matter | reg.craft_materials | reg.gear_materials
    for rel, path, key, val in _scan(repo):
        if key == "ref" and isinstance(val, str):
            m = REF.match(val)
            if m:
                ids = reg.material_files.get(m.group(1))
                if ids is None:
                    out.append(Finding("R104", "error", rel, val, f"ref '{val}' points at an unknown material file",
                                       path))
                elif m.group(2) not in ids:
                    out.append(Finding("R104", "error", rel, val, f"ref '{val}': no material '{m.group(2)}' there",
                                       path))
            continue
        if key in MATTER_KEYS or INTO.search(key):
            for t in _idents(val):
                if t in SENTINELS:
                    continue
                if key == "breaks_into":
                    continue
                if t not in all_mats:
                    out.append(Finding("R104", "warn", rel, f"{key}:{t}",
                                       f"{key} '{t}' is not a MatterSim material (magic/monster/crafting materials "
                                       "or magic base_materials_assumed)", path))
        if key == "gear_class" or key == "resource_to_material":
            for t in (val.values() if isinstance(val, dict) else [val]):
                if isinstance(t, str) and TOKEN.match(t) and t not in (reg.gear_materials if key == "gear_class" else reg.craft_materials):
                    out.append(Finding("R104", "error", rel, f"{key}:{t}", f"{key} '{t}' is not registered", path))
        # any string that looks like a material token in a known namespace
        for s in ([val] if isinstance(val, str) else [x for x in val if isinstance(x, str)] if isinstance(val, list)
                  else []):
            if not TOKEN.match(s):
                continue
            head = s.split(".")[0]
            if head == "gear" and s not in reg.gear_materials and not s.endswith("*"):
                out.append(Finding("R104", "error", rel, s, f"gear material '{s}' is not in combat/gear_materials.json",
                                   path))
            elif head in craft_prefixes and "palette" not in path and rel.startswith(("crafting/", "themes/fantasy/crafting/")) \
                    and s not in reg.craft_materials and not s.endswith("*") and head not in ("add",):
                out.append(Finding("R104", "warn", rel, s,
                                   f"'{s}' looks like a crafting material id but is not in crafting/materials.json",
                                   path))
    return out


# ------------------------------------------------------------------ R105 quests <-> dialogue
BEAT = re.compile(r"^request\.beat\.([a-z0-9_]+)$")


def rule_quest_refs(repo, reg):
    out = []
    rel = "themes/fantasy/dialogue/request.json"
    syms = (repo.get(rel) or {}).get("symbols") or {}
    beats = set()
    for s in syms:
        m = BEAT.match(s)
        if m:
            beats.add(m.group(1))
            if m.group(1) not in reg.quest_templates:
                out.append(Finding("R105", "error", rel, s,
                                   f"beat symbol '{s}' names no quest template in quests/story_templates.json or "
                                   "dark_templates.json", f"$.symbols.{s}"))
    trel = "themes/fantasy/quests/text_templates.json"
    tt = (repo.get(trel) or {}).get("templates") or {}
    for t in tt:
        if t not in reg.quest_templates:
            out.append(Finding("R105", "error", trel, t, f"text template '{t}' names no quest template",
                               f"$.templates.{t}"))
    for t in sorted(reg.quest_templates):
        if t not in beats and t not in tt:
            out.append(Finding("R105", "warn", "quests", t,
                               f"quest template '{t}' has neither a request.beat.{t} symbol nor a text_templates "
                               "entry, so the giver has no line"))
    # every symbol reference "#request.beat.x#" style inside any dialogue grammar
    for frel, obj in repo.under("themes/fantasy"):
        for path, key, val in walk(obj):
            for s in ([key] if isinstance(key, str) else []) + ([val] if isinstance(val, str) else []):
                for m in re.finditer(r"request\.beat\.([a-z0-9_]+)", s):
                    if m.group(1) not in reg.quest_templates and frel != rel:
                        out.append(Finding("R105", "error", frel, m.group(0),
                                           f"'{m.group(0)}' names no quest template", path))
    return out
