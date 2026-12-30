extends RefCounted
## Turns the journey's data (seed, Chronicle settlements, New Journey overrides) and the registries under data/
## into the one dictionary RegionPlanner.plan() takes (docs/slice/region/PLAN_FORMAT.md section 4).
## This is the only region script that touches files. Use: preload("res://world/region/region_plan_inputs.gd").

const RULES_REL := "world/region_rules.json"
const BASIN_REL := "world/region_basin.json"
## What the wide country changes in the rules, under the active theme. Not under data/world: that folder is the shipped caches' key.
const WIDE_REL := "lands/wide_country.json"
## The first country (RegionSwitch.first): what region_rules.json and _pois.json have changed since, as they were.
const FIRST_RULES := {"dungeons": {"per_km2": 0.75, "max": 12}}
const FIRST_MOUTHS: Array[String] = ["ruined_tower", "abandoned_mine", "cave_mouth", "monster_lair", "ice_cave", "buried_city", "lava_tube", "sinkhole",
	"sunken_temple", "overgrown_ziggurat", "haunted_manor"]      # theme-lint: ok (the ids of data/biomes/_pois.json as they were on 24 December: a kept journey's own)
const LandscapeBuilder := preload("res://scenes/valley/valley_landscape_builder.gd")
const P := preload("res://world/region/region_plan.gd")
const HomeLand := preload("res://world/region/home_land.gd")

## The knobs the planner honours: schema key -> key in inputs.knobs.
const KNOB_MAP := {
	"world.size": "size_km",
	"world.mountainousness": "mountainousness",
	"world.climate": "climate_c",
	"world.climate_spread": "climate_spread",
	"world.climate_axis": "climate_axis",
	"world.rainfall": "rainfall",
	"world.dungeon_density": "dungeon_density",
	"settlement.density": "settlement_density",
	"biomes.target_count": "biome_target_count",
	"biomes.enabled": "biomes_enabled",
	"biomes.weights": "biome_weights",
	"biomes.patch_scale_km": "biome_patch_scale_km",
	"biomes.climate_fidelity": "biome_climate_fidelity",
	"biomes.edge_blend_m": "biome_edge_blend_m",
	"biomes.overlay_rate": "biome_overlay_rate",
}


## Resolves the knobs of KNOB_MAP from the schema's defaults and `overrides` (schema key -> value, as the New
## Journey screen stores them). Enum knobs with a `values` table become their number. Returns {} when the schema
## cannot be read.
static func resolve_knobs(overrides: Dictionary = {}, schema_path := "") -> Dictionary:
	var schema: Variant = DataRoot.load_json(schema_path if schema_path != "" else DataRoot.schema_path())
	if not (schema is Dictionary):
		return {}
	var by_key := {}
	for k: Variant in (schema as Dictionary).get("knobs", []):
		if k is Dictionary:
			by_key[String((k as Dictionary).get("key", ""))] = k
	var out := {}
	for key: String in KNOB_MAP.keys():
		var def: Dictionary = by_key.get(key, {})
		var v: Variant = overrides.get(key, def.get("default"))
		var name := String(KNOB_MAP[key])
		match String(def.get("type", "")):
			"enum":
				var values: Dictionary = def.get("values", {})
				if key == "world.size" and String(v) == "custom":
					var km_def: Dictionary = by_key.get("world.size_km", {})
					out[name] = float(overrides.get("world.size_km", km_def.get("default", 4.0)))
				elif values.has(String(v)):
					out[name] = float(values[String(v)])
				elif values.is_empty():
					out[name] = String(v)
				else:
					out[name] = float(values[String(def.get("default"))])
			"int":
				out[name] = int(v)
			"float":
				out[name] = float(v)
			"biome_set":
				var ids: Array = []
				if v is Array:
					for e: Variant in (v as Array):
						ids.append(String(e))
					ids.sort()
				else:
					ids.append("*")
				out[name] = ids
			"weights":
				var w := {}
				if v is Dictionary:
					for wk: Variant in (v as Dictionary).keys():
						w[String(wk)] = float((v as Dictionary)[wk])
				out[name] = w
			_:
				out[name] = v
	# Carried only when moved: a default plan is byte for byte the plan it was before overlays were wired.
	if is_equal_approx(float(out.get("biome_overlay_rate", 1.0)), 1.0):
		out.erase("biome_overlay_rate")
	return out


## The surface biomes of the registry, reduced to what the planner reads, sorted by id.
static func load_biomes(biomes_dir := "") -> Array:
	var dir := biomes_dir if biomes_dir != "" else DataRoot.biomes_dir()
	var index: Variant = DataRoot.load_json(dir.path_join("_index.json"))
	var out: Array = []
	if not (index is Dictionary):
		return out
	# The country's own word on the registry (DataRoot.country_registry): three more biomes, wider envelopes. The Chronicle never reads it.
	var own: Dictionary = DataRoot.country_registry() if biomes_dir == "" else {}
	var listed: Array = (index as Dictionary).get("biomes", [])
	if not DataRoot.country_on():                  # a plan asked for by hand (tests, tools): the list came without them
		var more: Array = own.get("add", [])
		listed = listed.duplicate()
		listed.append_array(more)
	var ids: Array = []
	for e: Variant in listed:
		if e is Dictionary and not bool((e as Dictionary).get("overlay", false)) \
				and String((e as Dictionary).get("layer", "surface")) == "surface":
			ids.append(String((e as Dictionary).get("id", "")))
	ids.sort()
	for id: String in ids:
		var b: Variant = DataRoot.load_json(dir.path_join(id + ".json"))
		if not (b is Dictionary):
			continue
		var pl: Dictionary = (b as Dictionary).get("placement", {})
		if pl.has("overlay"):
			continue
		if (own.get("placement", {}) as Dictionary).has(id):
			pl = pl.merged(own["placement"][id], true)
		var pois: Array = []
		for p: Variant in (b as Dictionary).get("pois", []):
			if p is Dictionary:
				pois.append({"poi": String((p as Dictionary).get("poi", "")), "weight": float((p as Dictionary).get("weight", 1.0))})
		out.append({
			"id": id,
			"default_weight": float((b as Dictionary).get("default_weight", 1.0)),
			"habitability": float((b as Dictionary).get("habitability", 0.5)),
			"temperature_c": _range(pl.get("temperature_c"), -50.0, 50.0),
			"rainfall": _range(pl.get("rainfall"), 0.0, 1.0),
			"elevation_m": _range(pl.get("elevation_m"), -1000.0, 9000.0),
			"river": String(pl.get("river", "any")),
			"coast": String(pl.get("coast", "any")),
			"pois": pois,
		})
	return out


## The overlay biomes the land's own making lays over a host (placement.overlay, trigger "worldgen": an oasis in the
## desert, a blight, a skyshard field), sorted by id: {def (as load_biomes gives), hosts, max_share}. A war scar comes of
## a battle in the Chronicle, never of this. What the Chronicle may also bring (a blight) comes last, marked "asked": the
## land makes it by itself only where biomes.overlay_rate is turned up.
static func load_overlays(biomes_dir := "") -> Array:
	var dir := biomes_dir if biomes_dir != "" else DataRoot.biomes_dir()
	var index: Variant = DataRoot.load_json(dir.path_join("_index.json"))
	var out: Array = []
	if not (index is Dictionary):
		return out
	for e: Variant in (index as Dictionary).get("biomes", []):
		if not (e is Dictionary) or not bool((e as Dictionary).get("overlay", false)):
			continue
		var id := String((e as Dictionary).get("id", ""))
		var b: Variant = DataRoot.load_json(dir.path_join(id + ".json"))
		if not (b is Dictionary):
			continue
		var ov: Dictionary = ((b as Dictionary).get("placement", {}) as Dictionary).get("overlay", {})
		var trig := String(ov.get("trigger", ""))
		if trig != "worldgen" and trig != "worldgen_or_chronicle":
			continue
		var pois: Array = []
		for p: Variant in (b as Dictionary).get("pois", []):
			if p is Dictionary:
				pois.append({"poi": String((p as Dictionary).get("poi", "")), "weight": float((p as Dictionary).get("weight", 1.0))})
		out.append({"def": {"id": id, "habitability": float((b as Dictionary).get("habitability", 0.3)), "pois": pois},
			"hosts": ov.get("hosts", ["*"]), "max_share": float(ov.get("max_share", 0.03)), "asked": trig != "worldgen"})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return String(x["def"]["id"]) < String(y["def"]["id"]) if bool(x["asked"]) == bool(y["asked"]) else not bool(x["asked"]))
	return out


## `over` laid over a copy of `base`, table by table; a list or a number is replaced whole.
static func laid_over(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate()
	for k: Variant in over:
		out[k] = laid_over(out[k], over[k]) if over[k] is Dictionary and out.get(k) is Dictionary else over[k]
	return out


static func _range(v: Variant, lo: float, hi: float) -> Array:
	if v is Array and (v as Array).size() >= 2:
		return [float(v[0]), float(v[1])]
	return [lo, hi]


static func load_pois(biomes_dir := "") -> Array:
	var dir := biomes_dir if biomes_dir != "" else DataRoot.biomes_dir()
	var cat: Variant = DataRoot.load_json(dir.path_join("_pois.json"))
	var out: Array = []
	if not (cat is Dictionary):
		return out
	for p: Variant in (cat as Dictionary).get("pois", []):
		if p is Dictionary:
			var tags: Array = []
			for t: Variant in (p as Dictionary).get("tags", []):
				tags.append(String(t))
			out.append({"id": String((p as Dictionary).get("id", "")), "tags": tags})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	return out


## The settlement records reduced to what the planner reads, sorted by id.
static func reduce_settlements(settlements: Array) -> Array:
	var out: Array = []
	for s: Variant in settlements:
		if not (s is Dictionary):
			continue
		var d: Dictionary = s
		if bool(d.get("founded_by_player", false)):
			continue                             # lane DG: a place he built himself is already in the country; the plan stays the journey's
		var row := {
			"id": int(d.get("id", 0)),
			"name": String(d.get("name", "")),
			"x": int(d.get("x", 0)),
			"z": int(d.get("z", 0)),
			"population": int(d.get("population", 0)),
			"tier": int(d.get("tier", 0)),
			"culture": String(d.get("culture", "")),
		}
		for word: String in RULERS:                       # (only with_rulers says them)
			if bool(d.get(word, false)):
				row[word] = true
		if String(d.get("founded_for", "")) != "":
			row["founded_for"] = String(d["founded_for"])
		if bool(d.get("seat", false)):
			row["realm_share"] = snappedf(float(d.get("realm_share", 0.0)), 0.001)
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return out


const RULERS: Array[String] = ["seat", "own"]
const FOUNDED: Array[String] = ["", "fields", "pasture", "woods", "quarry", "mine", "harbour", "crossroads"]      # the Chronicle's FoundReason, in its order

## The Chronicle's rows with a word more, for a journey whose country has a realm's seat in it (RegionSwitch.TOWNED): `seat`, a living
## realm is ruled from there; `own`, it answers to the realm of the journey's home; `founded_for`, why people settled there. Any other journey's rows are as they came.
static func with_rulers(rows: Array, chronicle: Object, focus: int, rev: int) -> Array:
	if rev < RegionSwitch.TOWNED or chronicle == null or not chronicle.has_method(&"get_realms"):
		return rows
	var capitals := {}
	for rm: Dictionary in chronicle.call(&"get_realms"):
		if bool(rm.get("alive", false)) and int(rm.get("capital", 0)) != 0:
			capitals[int(rm["capital"])] = int(rm["id"])
	var places := {}                                    # realm -> how many places answer to it
	var most := 1
	for r0: Dictionary in rows:
		var of := int(r0.get("owner", 0))
		if of != 0:
			places[of] = int(places.get(of, 0)) + 1
			most = maxi(most, int(places[of]))
	var home := 0
	for r: Dictionary in rows:
		if int(r.get("id", 0)) == focus:
			home = int(r.get("owner", 0))
	return rows.map(func(r2: Dictionary) -> Dictionary:
		var out := r2.duplicate()
		var owner := int(r2.get("owner", 0))
		out["seat"] = owner != 0 and int(capitals.get(int(r2.get("id", 0)), 0)) == owner
		out["own"] = owner != 0 and owner == home
		out["realm_share"] = float(places.get(owner, 0)) / float(most)      # how large its realm is beside the largest
		out["founded_for"] = FOUNDED[clampi(int(r2.get("founding_reason", 0)), 0, FOUNDED.size() - 1)]
		return out)


## Six made-up settlement records for tools and tests that have no Chronicle at hand.
static func demo_settlements() -> Array:
	return [
		{"id": (3 << 56) | 1, "name": "Demo Hub", "x": 100, "z": 100, "population": 240, "tier": 2},
		{"id": (3 << 56) | 2, "name": "Demo East", "x": 160, "z": 90, "population": 80, "tier": 1},
		{"id": (3 << 56) | 3, "name": "Demo North-west", "x": 70, "z": 40, "population": 120, "tier": 1},
		{"id": (3 << 56) | 4, "name": "Demo South-west", "x": 60, "z": 170, "population": 60, "tier": 0},
		{"id": (3 << 56) | 5, "name": "Demo South-east", "x": 150, "z": 190, "population": 300, "tier": 2},
		{"id": (3 << 56) | 6, "name": "Demo Far", "x": 400, "z": 400, "population": 900, "tier": 3},
	]


## Builds the planner's inputs. `settlements` is Chronicle.get_settlements() (or any array of such records);
## `overrides` holds schema keys ("world.size": "tiny"). Returns {"error": "..."} when a data file is missing.
## `country_rev` (RegionSwitch.WIDE): the near country by region_rules.json; a wide one has wide_country.json laid over it; the first one the few rules that were others then.
## `home_rev`: the ground number of the journey's home land (ValleySession.home_land_rev), whose river bed the plan is laid to.
## The basin is the land it wears in this climate (HomeLand): `home_land` when a journey says which, else as a new journey draws it.
static func build(seed: int, settlements: Array, focus_settlement_id: int = 0, overrides: Dictionary = {}, home_land := "?", country_rev := RegionSwitch.NEW_JOURNEYS, home_rev := LandscapeBuilder._VoxelFieldT.NEWEST_REV) -> Dictionary:
	var knobs := resolve_knobs(overrides)
	if knobs.is_empty():
		return {"error": "config schema not found at %s" % DataRoot.schema_path()}
	var rules: Variant = DataRoot.load_json(RULES_REL)
	if not (rules is Dictionary):
		return {"error": "missing %s" % DataRoot.path(RULES_REL)}
	if RegionSwitch.first(country_rev):
		rules = laid_over(rules as Dictionary, FIRST_RULES)
	if country_rev >= RegionSwitch.GROUNDED:
		rules = laid_over(rules as Dictionary, VillageShape.over().get("region", {}))
	if RegionSwitch.wide(country_rev):
		var wide: Variant = ThemeData.load_json(WIDE_REL)
		if not (wide is Dictionary) or not ((wide as Dictionary).get("rules") is Dictionary):
			return {"error": "missing %s" % WIDE_REL}
		rules = laid_over(rules as Dictionary, (wide as Dictionary)["rules"])
	if country_rev >= RegionSwitch.QUARTERED or Quarter.tool_on and country_rev >= RegionSwitch.GROUNDED:
		rules = laid_over(rules as Dictionary, Quarter.region())
	if country_rev >= RegionSwitch.TOWNED:
		rules = laid_over(rules as Dictionary, Quarter.region("region_towns"))
	var basin: Variant = DataRoot.load_json(BASIN_REL)
	if not (basin is Dictionary):
		return {"error": "missing %s" % DataRoot.path(BASIN_REL)}
	var wears := home_land if home_land != "?" else HomeLand.of(overrides, seed)
	if wears != "":
		basin = (basin as Dictionary).merged({"biome": wears}, true)
	var biomes := load_biomes()
	if biomes.is_empty():
		return {"error": "no biomes under %s" % DataRoot.biomes_dir()}
	var pois := load_pois()
	if RegionSwitch.first(country_rev):
		for p: Dictionary in pois:
			if not String(p["id"]) in FIRST_MOUTHS:
				(p["tags"] as Array).erase("dungeon_entry")
	return {
		"seed": seed,
		"settlements": reduce_settlements(settlements),
		"focus_settlement_id": focus_settlement_id,
		"knobs": knobs,
		"biomes": biomes,
		"overlays": load_overlays(),
		"pois": pois,
		"rules": rules,
		"basin": basin,
		"basin_reach": basin_reach(seed, basin as Dictionary, rules as Dictionary, home_rev),
	}


## Belorgard's river bed above its falls, as the live landscape builder makes it for `seed` (its ground depends on
## the seed): stations every `river.reach_step_m` along the basin's river from the basin's north border down to the
## first surface step (the falls), each with the highest ground within `river.reach_probe_m` of the river's middle,
## rounded to the voxel field's 0.25 m. It stops early where the channel is already cut under the basin's upper
## water (Belorgard's own water from there on). The planner keeps the river's surface over these beds (planner_rev 3).
## {"z": PackedFloat64Array, "bed": PackedFloat64Array}, z rising downstream; empty arrays when there is no reach.
static func basin_reach(seed: int, basin: Dictionary, rules: Dictionary, home_rev := LandscapeBuilder._VoxelFieldT.NEWEST_REV) -> Dictionary:
	var zs := PackedFloat64Array()
	var beds := PackedFloat64Array()
	var rr: Dictionary = rules.get("river", {})
	var step := float(rr.get("reach_step_m", P.REACH_STEP_M))
	var probe := float(rr.get("reach_probe_m", P.REACH_PROBE_M))
	var steps: Array = basin["river"]["surface_steps"]
	var lip_z := float((steps[0] as Dictionary)["z_below"])
	var upper_y := float((steps[0] as Dictionary)["surface_y"])
	var half := float(basin["half_m"])
	var b = LandscapeBuilder.new()
	b.seed_val = seed
	b.land_rev = home_rev                 # by the newest bed the whole country of an older journey lay some centimetres lower
	b.call("_build_splines_and_buckets")
	var sp: PackedVector2Array = b.river_spline
	var lanes := int(round(probe / step))
	var carry := 0.0
	var done := false
	for i in sp.size() - 1:
		var a := sp[i]
		var c := sp[i + 1]
		var l := a.distance_to(c)
		if l < 0.001:
			continue
		var dir := (c - a) / l
		var t := carry
		while t < l:
			var p := a + dir * t
			t += step
			if maxf(absf(p.x), absf(p.y)) >= half:
				continue
			if p.y >= lip_z:
				done = true
				break
			var hi := -1.0e9
			var lo := 1.0e9
			for q in range(-lanes, lanes + 1):
				var s := p + Vector2(-dir.y, dir.x) * (float(q) * step)
				var h := roundf(float(b.sample_height(s.x, s.y)) * 4.0) / 4.0
				hi = maxf(hi, h)
				lo = minf(lo, h)
			if lo < upper_y - 0.1:
				done = true
				break
			zs.append(p.y)
			beds.append(hi)
		if done:
			break
		carry = t - l
	return {"z": zs, "bed": beds}
