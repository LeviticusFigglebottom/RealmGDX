class_name SgData
extends RefCounted
## Canonical repository data loader for M5 Track 6 (`M5_STEALTH_GATHER`).
## Reads real repo registries from `data/crafting/materials.json`, `data/crafting/ingredients.json`,
## `data/monsters/species.json`, and `data/biomes/*.json` so all mined ores/soils, foraged flora,
## and hunted game yields reference verified repository IDs.

const DataRoot = preload("res://core/data_root.gd")

const TARGET_BIOMES: PackedStringArray = [
	"temperate_meadow",
	"mixed_forest",
	"pine_upland",
	"lakeland",
	"deepwood",
	"underdeep",
]

const FORAGE_CATEGORIES: PackedStringArray = [
	"herb",
	"fungus",
	"fruit",
	"veg",
	"grain",
	"reagent",
]

var materials_by_id: Dictionary = {}
var materials_by_matter_name: Dictionary = {}
var ingredients_by_id: Dictionary = {}
var monster_species_by_id: Dictionary = {}
var biomes_by_id: Dictionary = {}
var loaded := false


func load_all() -> Dictionary:
	materials_by_id.clear()
	materials_by_matter_name.clear()
	ingredients_by_id.clear()
	monster_species_by_id.clear()
	biomes_by_id.clear()
	loaded = false

	var errors: Array[String] = []
	var miss := DataRoot.missing_error()
	if miss != "":
		errors.append(miss)
		return {ok = false, errors = errors, counts = {}}

	var root_dir := DataRoot.dir()

	# 1. Load data/crafting/materials.json
	var mat_doc: Variant = _read_json(root_dir.path_join("crafting/materials.json"), errors)
	if mat_doc is Dictionary:
		var arr: Variant = (mat_doc as Dictionary).get("materials", [])
		if arr is Array:
			for row: Variant in (arr as Array):
				if row is Dictionary:
					var d: Dictionary = row
					var mid := String(d.get("id", ""))
					if mid != "":
						materials_by_id[mid] = d
						var mdict: Variant = d.get("matter", {})
						if mdict is Dictionary:
							var mname := String((mdict as Dictionary).get("name", ""))
							if mname != "":
								materials_by_matter_name[mname] = mid

	# 2. Load data/crafting/ingredients.json
	var ing_doc: Variant = _read_json(root_dir.path_join("crafting/ingredients.json"), errors)
	if ing_doc is Dictionary:
		var arr: Variant = (ing_doc as Dictionary).get("ingredients", [])
		if arr is Array:
			for row: Variant in (arr as Array):
				if row is Dictionary:
					var d: Dictionary = row
					var iid := String(d.get("id", ""))
					if iid != "":
						ingredients_by_id[iid] = d

	# 3. Load data/monsters/species.json
	var sp_doc: Variant = _read_json(root_dir.path_join("monsters/species.json"), errors)
	if sp_doc is Dictionary:
		var sp_map: Variant = (sp_doc as Dictionary).get("species", {})
		if sp_map is Dictionary:
			for k: Variant in (sp_map as Dictionary).keys():
				var sk := String(k)
				var sv: Variant = (sp_map as Dictionary)[k]
				if sv is Dictionary:
					monster_species_by_id[sk] = sv

	# 4. Load the 6 target biomes from data/biomes/*.json
	for b_id: String in TARGET_BIOMES:
		var b_doc: Variant = _read_json(root_dir.path_join("biomes/%s.json" % b_id), errors)
		if b_doc is Dictionary:
			biomes_by_id[b_id] = b_doc

	# Validate essential material & ingredient references used by Dig/Mine/Forage/Hunt
	for req_mat: String in [
		"ferrous.bog", "ferrous.bloom", "cuprous.copper", "cuprous.tin",
		"noble.silver", "fuel.coal", "stone.flint", "glassy.obsidian",
		"fuel.peat", "add.lime", "wood.oak", "hide.raw", "fur.pelt", "mon.bone",
	]:
		if not materials_by_id.has(req_mat):
			errors.append("missing_material:%s" % req_mat)

	for req_ing: String in [
		"meat.game", "meat.fowl", "fish.lean", "fat.animal", "mushroom.common",
		"berry", "nut", "herb.mild", "herb.bitter", "root_veg",
		"greens", "grain.fine", "grain.hardy", "grain.paddy",
		"monster.fungal_flesh",
	]:
		if not ingredients_by_id.has(req_ing):
			errors.append("missing_ingredient:%s" % req_ing)

	loaded = errors.is_empty()
	return {
		ok = loaded,
		errors = errors,
		counts = {
			materials = materials_by_id.size(),
			ingredients = ingredients_by_id.size(),
			monster_species = monster_species_by_id.size(),
			biomes = biomes_by_id.size(),
		},
	}


func has_material(mat_id: String) -> bool:
	return materials_by_id.has(mat_id)


func has_ingredient(ing_id: String) -> bool:
	return ingredients_by_id.has(ing_id)


func has_crafting_id(cid: String) -> bool:
	return materials_by_id.has(cid) or ingredients_by_id.has(cid)


func has_biome(biome_id: String) -> bool:
	return biomes_by_id.has(biome_id)


func get_material(mat_id: String) -> Dictionary:
	return materials_by_id.get(mat_id, {})


func get_ingredient(ing_id: String) -> Dictionary:
	return ingredients_by_id.get(ing_id, {})


func get_biome(biome_id: String) -> Dictionary:
	return biomes_by_id.get(biome_id, {})


## Returns deterministic sorted forage pool for a biome from real `data/crafting/ingredients.json` weights.
## Native biome entries receive full weight; wildcard `*` entries receive reduced fallback weight (0.20x)
## and are excluded from subterranean `underdeep` so underground caves only grow subterranean flora/fungi.
func biome_forage_pool(biome_id: String) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	if not biomes_by_id.has(biome_id):
		return pool
	var keys: Array = ingredients_by_id.keys()
	keys.sort()
	for k: Variant in keys:
		var iid := String(k)
		var row: Dictionary = ingredients_by_id[iid]
		var cat := String(row.get("category", ""))
		if not FORAGE_CATEGORIES.has(cat):
			continue
		# Exclude non-wild alchemy reagents unless directly tied to the biome
		var sources: Variant = row.get("sources", {})
		if not (sources is Dictionary):
			continue
		var bmap: Variant = (sources as Dictionary).get("biomes", {})
		if not (bmap is Dictionary):
			continue
		var bm: Dictionary = bmap
		var weight := 0.0
		var native := false
		if bm.has(biome_id):
			weight = float(bm[biome_id])
			native = true
		elif bm.has("*") and biome_id != "underdeep" and cat != "reagent":
			weight = float(bm["*"]) * 0.20
		if weight <= 0.0:
			continue
		var econ_v: Variant = row.get("economy", {})
		var econ: Dictionary = econ_v if econ_v is Dictionary else {}
		pool.append({
			ingredient_id = iid,
			category = cat,
			weight = weight,
			native = native,
			good = String(econ.get("good", "food")),
			value = float(econ.get("value", 0.2)),
		})
	return pool


## Returns canonical wildlife game list from `data/biomes/<biome>.json -> fauna.game[]`.
func biome_game_species(biome_id: String) -> Array[String]:
	var out: Array[String] = []
	var b: Dictionary = biomes_by_id.get(biome_id, {})
	var fauna: Variant = b.get("fauna", {})
	if fauna is Dictionary:
		var game: Variant = (fauna as Dictionary).get("game", [])
		if game is Array:
			for g: Variant in (game as Array):
				var gs := String(g)
				if gs != "":
					out.append(gs)
	return out


func _read_json(abs_path: String, errors: Array[String]) -> Variant:
	if not FileAccess.file_exists(abs_path):
		errors.append("missing_file:%s" % abs_path)
		return null
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		errors.append("unreadable_file:%s" % abs_path)
		return null
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK:
		errors.append("invalid_json:%s" % abs_path)
		return null
	return parser.data
