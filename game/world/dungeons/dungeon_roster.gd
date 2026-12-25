class_name DungeonRoster
extends RefCounted
## The dungeon roster: turns the dungeon sites of a region plan (docs/slice/region/PLAN_FORMAT.md section 8) into
## one dungeon spec per site, each with its own world slot (ValleyWorld.dungeon_origin), seed, origin story and
## generator choices, and builds a spec through the live generator (BarrowHalls over DungeonGrammar). Pure data:
## no nodes, no files except the one read of data/dungeons/site_kinds.json and the config schema.
##
## Nothing calls this yet. It is the groundwork for "multiple generated dungeons" (VERTICAL_SLICE_PLAN, GAME_PLAN
## 4.11); docs/slice/dungeon-roster/PROPOSAL.md says how it plugs in and what is still open.
##
## Determinism: every choice is a counter-based RealmRng draw on STREAM_CNT_DUNGEON_PLAN keyed by the world seed
## and the site's own seed, so the same plan and knobs always give the same roster (`digest`). Slot numbers follow
## the site ids, so they do not move when a site's choices change. No raw RNG and no player state
## (MULTIPLAYER_READY.md): content.gore is display only and is passed at build time, never folded into a spec.

const FORMAT := "realm-dungeon-roster"
const VERSION := 1
const KINDS_REL := "dungeons/site_kinds.json"

## RealmRng keys (STREAM_CNT_DUNGEON_PLAN, entity = the site's seed).
const DRAW_THEME := 1
const DRAW_BUILDER := 2
const DRAW_OCCUPANT := 3
const DRAW_HERO := 4
const DRAW_DEPTH := 5
const DRAW_SET_PIECES := 6

## The dungeon knobs of data/config/schema.json, read into a spec so their consumers find them in one place.
const DUNGEON_KNOBS := {
	"dungeon.depth": "depth",
	"dungeon.set_pieces": "set_pieces",
	"dungeon.era_layers": "era_layers",
	"dungeon.loop_ratio": "loop_ratio",
	"dungeon.trap_rate": "trap_rate",
	"dungeon.loot_richness": "loot_richness",
}
const MAX_ERA_LAYERS := 2                    # GAME_PLAN 4.11: era_layers[<=2]

const PACK_WHERE := ["hero_room", "side_room"]
const PACK_MATTER := ["", "web_hollow", "warren_bedding"]


## data/dungeons/site_kinds.json, or {} when it cannot be read.
static func load_kinds(rel: String = "") -> Dictionary:
	var v: Variant = DataRoot.load_json(rel if rel != "" else KINDS_REL)
	return v if v is Dictionary else {}


## The dungeon knobs from the schema's defaults and `overrides` (schema key -> value, as the New Journey screen
## stores them), clamped to each knob's `range`. int_range knobs come back as [lo, hi] with lo <= hi.
static func resolve_knobs(overrides: Dictionary = {}, schema_path: String = "") -> Dictionary:
	var schema: Variant = DataRoot.load_json(schema_path if schema_path != "" else DataRoot.schema_path())
	var by_key := {}
	if schema is Dictionary:
		for k: Variant in (schema as Dictionary).get("knobs", []):
			if k is Dictionary:
				by_key[String((k as Dictionary).get("key", ""))] = k
	var out := {}
	for key: String in DUNGEON_KNOBS.keys():
		var def: Dictionary = by_key.get(key, {})
		var v: Variant = overrides.get(key, def.get("default"))
		var rng: Array = def.get("range", [])
		var name := String(DUNGEON_KNOBS[key])
		match String(def.get("type", "")):
			"int_range":
				var pair: Array = v if v is Array else [1, 1]
				var lo := int(pair[0]) if pair.size() > 0 else 1
				var hi := int(pair[1]) if pair.size() > 1 else lo
				if rng.size() == 2:
					lo = clampi(lo, int(rng[0]), int(rng[1]))
					hi = clampi(hi, int(rng[0]), int(rng[1]))
				out[name] = [mini(lo, hi), maxi(lo, hi)]
			"int":
				var iv := int(v) if (v is int or v is float) else 0
				if rng.size() == 2:
					iv = clampi(iv, int(rng[0]), int(rng[1]))
				out[name] = iv
			_:
				var fv := float(v) if (v is int or v is float) else 0.0
				if rng.size() == 2:
					fv = clampf(fv, float(rng[0]), float(rng[1]))
				out[name] = fv
	if not out.has("depth"):
		out["depth"] = [1, 1]
	if not out.has("set_pieces"):
		out["set_pieces"] = [1, 1]
	out["era_layers"] = clampi(int(out.get("era_layers", 1)), 1, MAX_ERA_LAYERS)
	return out


## One spec per site of `sites` (a region plan's `sites`). Returns
## {format, version, ok, specs, errors, digest}; `errors` names what could not be decided (an unknown origin,
## a biome missing from the map, an empty weight table). A site with an error still gets a spec where it can, on
## the data's defaults, so one bad row never hides the others.
static func plan(sites: Array, world_seed: int, knobs: Dictionary, kinds: Dictionary) -> Dictionary:
	var out := {format = FORMAT, version = VERSION, ok = false, specs = [], errors = [], digest = ""}
	if kinds.is_empty():
		(out.errors as Array).append("no_site_kinds")
		return out
	var ordered: Array = []
	for s: Variant in sites:
		if s is Dictionary:
			ordered.append(s)
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _site_less(a, b))
	var base := int(kinds.get("reserved_slots", 1))
	var poi_origin: Dictionary = kinds.get("poi_origin", {})
	var origins: Dictionary = kinds.get("origins", {})
	var gbiome: Dictionary = kinds.get("grammar_biome", {})
	var default_origin := String(kinds.get("default_origin", ""))
	var errors: Array = out.errors
	var seen_ids := {}
	for i in ordered.size():
		var site: Dictionary = ordered[i]
		var sid := String(site.get("id", ""))
		if sid == "" or seen_ids.has(sid):
			errors.append("bad_site_id:%s" % sid)
			continue
		seen_ids[sid] = true
		var sseed := int(site.get("seed", 0))
		var poi := String(site.get("poi", ""))
		var biome := String(site.get("biome", ""))
		var origin := String(poi_origin.get(poi, ""))
		if origin == "":
			errors.append("unknown_poi:%s:%s" % [sid, poi])
			origin = default_origin
		var ow: Dictionary = origins.get(origin, {})
		if ow.is_empty():
			errors.append("unknown_origin:%s:%s" % [sid, origin])
		var gb := String(gbiome.get(biome, ""))
		if gb == "":
			errors.append("unmapped_biome:%s:%s" % [sid, biome])
			gb = String(DungeonGrammar.resolve_biome(StringName(biome)))
		var theme := _pick(ow.get("grammar_theme", {}), world_seed, sseed, DRAW_THEME)
		var builder := _pick(ow.get("builder_era", {}), world_seed, sseed, DRAW_BUILDER)
		var occupant := _pick(ow.get("occupant_era", {}), world_seed, sseed, DRAW_OCCUPANT)
		var hero := _pick(ow.get("hero_template", {}), world_seed, sseed, DRAW_HERO)
		for pair: Array in [["grammar_theme", theme], ["builder_era", builder], ["occupant_era", occupant], ["hero_template", hero]]:
			if String(pair[1]) == "":
				errors.append("empty_weights:%s:%s" % [sid, pair[0]])
		var depth: Array = knobs.get("depth", [1, 1])
		var pieces: Array = knobs.get("set_pieces", [1, 1])
		var pack_ids: Array = (kinds.get("occupant_packs", {}) as Dictionary).get(occupant, [])
		var pack: Array = []
		for pid: Variant in pack_ids:
			var line: Variant = (kinds.get("packs", {}) as Dictionary).get(String(pid), null)
			if line is Dictionary:
				pack.append((line as Dictionary).duplicate(true))
			else:
				errors.append("unknown_pack:%s:%s" % [sid, String(pid)])
		(out.specs as Array).append({
			id = sid,
			slot = base + i,
			seed = sseed,
			poi = poi,
			biome = biome,
			pos = site.get("pos", Vector2.ZERO),
			ground_y = float(site.get("ground_y", 0.0)),
			node = String(site.get("node", "")),
			origin_story = origin,
			grammar_biome = gb,
			grammar_theme = theme,
			builder_era = builder,
			occupant_era = occupant,
			hero_template = hero,
			depth = RealmRng.draw_int_range(world_seed, sseed, RealmRng.STREAM_CNT_DUNGEON_PLAN, DRAW_DEPTH, 0, int(depth[0]), int(depth[1])),
			set_pieces = RealmRng.draw_int_range(world_seed, sseed, RealmRng.STREAM_CNT_DUNGEON_PLAN, DRAW_SET_PIECES, 0, int(pieces[0]), int(pieces[1])),
			era_layers = int(knobs.get("era_layers", 1)),
			loop_ratio = float(knobs.get("loop_ratio", 0.0)),
			trap_rate = float(knobs.get("trap_rate", 1.0)),
			loot_richness = float(knobs.get("loot_richness", 1.0)),
			pack_ids = pack_ids.duplicate(),
			pack = pack,
		})
	out.digest = digest(out.specs)
	out.ok = errors.is_empty()
	return out


## SHA-256 (hex) over the decided fields of every spec, in slot order. Positions are left out: they belong to the
## region plan, which has its own digest.
static func digest(specs: Array) -> String:
	var lines := PackedStringArray()
	for s: Dictionary in specs:
		lines.append("%s|%d|%d|%s|%s|%s|%s|%s|%s|%s|%s|%d|%d|%d|%s" % [
			s.id, int(s.slot), int(s.seed), s.poi, s.biome, s.origin_story, s.grammar_biome, s.grammar_theme,
			s.builder_era, s.occupant_era, s.hero_template, int(s.depth), int(s.set_pieces), int(s.era_layers),
			",".join(PackedStringArray(s.pack_ids)),
		])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update("\n".join(lines).to_utf8_buffer())
	return ctx.finish().hex_encode()


## The spec of `slot`, or {} when the roster has none.
static func spec_for_slot(roster: Dictionary, slot: int) -> Dictionary:
	for s: Dictionary in roster.get("specs", []):
		if int(s.slot) == slot:
			return s
	return {}


## The layout of a spec through the live generator (the one the Hollowbone Barrow uses).
static func grammar_plan(spec: Dictionary, gore: StringName = &"low") -> DungeonGrammar.Plan:
	return BarrowHalls.plan_for(int(spec.seed), StringName(spec.grammar_biome), StringName(spec.grammar_theme), gore, spec.get("pack", []) as Array)


## The voxels of a spec (DungeonGrammar.build at the volume origin), ready for DungeonWalkability and
## DungeonOccupants exactly as ValleyWorld._build_embedded_dungeon uses them.
static func build(spec: Dictionary, gore: StringName = &"low") -> Dictionary:
	return DungeonGrammar.build(grammar_plan(spec, gore), null, Vector3i.ZERO)


## The same spec through the M5 mission-graph generator (eras and hero template), for the comparison the
## proposal asks for. Not used by the live path.
static func mission_plan(spec: Dictionary, gore: StringName = &"low") -> MissionGraph.Plan:
	return MissionGraph.generate(int(spec.seed), StringName(spec.builder_era), StringName(spec.occupant_era), StringName(spec.hero_template), gore)


## Checks site_kinds against the registries: every biome id mapped to a DungeonGrammar profile, every POI's origin
## known, every weight key a real theme / era / template, every pack line a species the dungeon bestiary can field.
## `biome_ids` and `species_ids` come from the registries; `fieldable` is the set DungeonBestiary has bodies for.
static func validate_kinds(kinds: Dictionary, biome_ids: Array, species_ids: Array, fieldable: Array) -> Array:
	var errs: Array = []
	var gbiome: Dictionary = kinds.get("grammar_biome", {})
	for b: Variant in biome_ids:
		var g := String(gbiome.get(String(b), ""))
		if g == "":
			errs.append("biome_not_mapped:%s" % String(b))
		elif not DungeonGrammar.BIOME_PROFILE.has(StringName(g)):
			errs.append("no_grammar_profile:%s->%s" % [String(b), g])
	for b: Variant in gbiome.keys():
		if not (String(b) in biome_ids):
			errs.append("unknown_biome:%s" % String(b))
	var origins: Dictionary = kinds.get("origins", {})
	for poi: Variant in (kinds.get("poi_origin", {}) as Dictionary).keys():
		var o := String((kinds.poi_origin as Dictionary)[poi])
		if not origins.has(o):
			errs.append("poi_origin_unknown:%s->%s" % [String(poi), o])
	if not origins.has(String(kinds.get("default_origin", ""))):
		errs.append("default_origin_unknown")
	var allowed := {
		"grammar_theme": DungeonGrammar.THEMES,
		"builder_era": MissionGraph.BUILDER_ERAS,
		"occupant_era": MissionGraph.OCCUPANT_ERAS,
		"hero_template": MissionGraph.HERO_TEMPLATES,
	}
	for o: Variant in origins.keys():
		var od: Dictionary = origins[o]
		for field: String in allowed.keys():
			var w: Dictionary = od.get(field, {})
			if w.is_empty():
				errs.append("no_weights:%s.%s" % [String(o), field])
			for key: Variant in w.keys():
				if not (StringName(String(key)) in (allowed[field] as Array)):
					errs.append("bad_choice:%s.%s:%s" % [String(o), field, String(key)])
				elif not (float(w[key]) > 0.0):
					errs.append("bad_weight:%s.%s:%s" % [String(o), field, String(key)])
	var packs: Dictionary = kinds.get("packs", {})
	for pid: Variant in packs.keys():
		var line: Dictionary = packs[pid]
		var sp := String(line.get("species", ""))
		if not (sp in species_ids):
			errs.append("pack_species_unknown:%s:%s" % [String(pid), sp])
		if not (sp in fieldable):
			errs.append("pack_species_not_fieldable:%s:%s" % [String(pid), sp])
		if not (String(line.get("where", "")) in PACK_WHERE):
			errs.append("pack_where:%s" % String(pid))
		if not (String(line.get("matter", "")) in PACK_MATTER):
			errs.append("pack_matter:%s" % String(pid))
		var c: Array = line.get("count", [])
		if c.size() != 2 or int(c[0]) < 1 or int(c[1]) < int(c[0]) or int(c[1]) > 6:
			errs.append("pack_count:%s" % String(pid))
	for era: Variant in MissionGraph.OCCUPANT_ERAS:
		var ids: Array = (kinds.get("occupant_packs", {}) as Dictionary).get(String(era), [])
		if ids.is_empty():
			errs.append("era_without_packs:%s" % String(era))
		var hero := 0
		var species_seen := {}
		for pid: Variant in ids:
			if not packs.has(String(pid)):
				errs.append("era_pack_unknown:%s:%s" % [String(era), String(pid)])
				continue
			var line: Dictionary = packs[String(pid)]
			hero += int(String(line.get("where", "")) == "hero_room")
			var sp := String(line.get("species", ""))
			# DungeonOccupants keys lair rooms by species: one line per species in a dungeon.
			if species_seen.has(sp):
				errs.append("era_species_twice:%s:%s" % [String(era), sp])
			species_seen[sp] = true
		if hero != 1:
			errs.append("era_hero_lines:%s:%d" % [String(era), hero])
	return errs


## Weighted pick over a {choice: weight} table, keys sorted so dictionary order never matters. "" when empty.
static func _pick(table: Variant, world_seed: int, entity: int, key: int) -> String:
	if not (table is Dictionary) or (table as Dictionary).is_empty():
		return ""
	var keys: Array = (table as Dictionary).keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var weights: Array = []
	for k: Variant in keys:
		weights.append(float((table as Dictionary)[k]))
	var i := RealmRng.pick_weighted(weights, world_seed, entity, RealmRng.STREAM_CNT_DUNGEON_PLAN, key, 0)
	return String(keys[i]) if i >= 0 else ""


## Sites in id order, "site_2" before "site_10".
static func _site_less(a: Dictionary, b: Dictionary) -> bool:
	var ia := String(a.get("id", ""))
	var ib := String(b.get("id", ""))
	var na := ia.get_slice("_", ia.get_slice_count("_") - 1)
	var nb := ib.get_slice("_", ib.get_slice_count("_") - 1)
	if na.is_valid_int() and nb.is_valid_int() and ia.trim_suffix(na) == ib.trim_suffix(nb):
		return int(na) < int(nb)
	return ia < ib
