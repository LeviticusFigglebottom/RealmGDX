extends RefCounted
## Turns the journey's data (seed, Chronicle settlements, New Journey overrides) and the registries under data/
## into the one dictionary RegionPlanner.plan() takes (docs/slice/region/PLAN_FORMAT.md section 4).
## This is the only region script that touches files. Use: preload("res://world/region/region_plan_inputs.gd").

const RULES_REL := "world/region_rules.json"
const BASIN_REL := "world/region_basin.json"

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
	return out


## The surface biomes of the registry, reduced to what the planner reads, sorted by id.
static func load_biomes(biomes_dir := "") -> Array:
	var dir := biomes_dir if biomes_dir != "" else DataRoot.biomes_dir()
	var index: Variant = DataRoot.load_json(dir.path_join("_index.json"))
	var out: Array = []
	if not (index is Dictionary):
		return out
	var ids: Array = []
	for e: Variant in (index as Dictionary).get("biomes", []):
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
		out.append({
			"id": int(d.get("id", 0)),
			"name": String(d.get("name", "")),
			"x": int(d.get("x", 0)),
			"z": int(d.get("z", 0)),
			"population": int(d.get("population", 0)),
			"tier": int(d.get("tier", 0)),
			"culture": String(d.get("culture", "")),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return out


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
static func build(seed: int, settlements: Array, focus_settlement_id: int = 0, overrides: Dictionary = {}) -> Dictionary:
	var knobs := resolve_knobs(overrides)
	if knobs.is_empty():
		return {"error": "config schema not found at %s" % DataRoot.schema_path()}
	var rules: Variant = DataRoot.load_json(RULES_REL)
	if not (rules is Dictionary):
		return {"error": "missing %s" % DataRoot.path(RULES_REL)}
	var basin: Variant = DataRoot.load_json(BASIN_REL)
	if not (basin is Dictionary):
		return {"error": "missing %s" % DataRoot.path(BASIN_REL)}
	var biomes := load_biomes()
	if biomes.is_empty():
		return {"error": "no biomes under %s" % DataRoot.biomes_dir()}
	return {
		"seed": seed,
		"settlements": reduce_settlements(settlements),
		"focus_settlement_id": focus_settlement_id,
		"knobs": knobs,
		"biomes": biomes,
		"pois": load_pois(),
		"rules": rules,
		"basin": basin,
	}
