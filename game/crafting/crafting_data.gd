class_name CraftingData
extends RefCounted
## Portable data loader & integrity validator for M5 Crafting.
## Loads ALL 16 data/crafting/*.json files, fantasy theme crafting nouns,
## data/monsters/loot.json, data/monsters/materials.json, data/magic/materials.json,
## data/combat/weapons.json, and data/combat/armour_pieces.json.
## Zero hardcoded per-item stat tables — every rule, clamp, material, quench,
## dish, alchemy base, quirk, part, palette, and loot table comes straight from JSON.

const _DataRoot := preload("res://core/data_root.gd")

const CRAFTING_FILES: Array[String] = [
	"_index",
	"properties",
	"materials",
	"ingredients",
	"processes",
	"derivation",
	"quirks",
	"parts",
	"palettes",
	"cooking",
	"cuisines",
	"alchemy",
	"knowledge",
	"npc_profiles",
	"inventory",
	"examples",
]

const THEME_CRAFTING_FILES: Array[String] = [
	"materials",
	"ingredients",
	"processes",
	"quirks",
	"dishes",
	"grammar",
]

const R104_MATERIALS: Array[String] = [
	"verdigris",
	"tarnish",
	"milk",
	"tallow",
	"char",
]

var data_dir: String = ""
var raw_crafting: Dictionary = {}         # stem -> parsed JSON Dict
var raw_theme: Dictionary = {}            # stem -> parsed JSON Dict
var raw_loot: Dictionary = {}             # data/monsters/loot.json
var raw_monster_mats: Dictionary = {}     # data/monsters/materials.json
var raw_magic_mats: Dictionary = {}       # data/magic/materials.json
var raw_weapons: Dictionary = {}          # data/combat/weapons.json
var raw_armour: Dictionary = {}           # data/combat/armour_pieces.json
var load_errors: Array[String] = []

# Indexed lookups built directly from loaded JSON
var materials: Dictionary = {}            # id -> row
var ingredients: Dictionary = {}          # id -> row
var heat_sources: Dictionary = {}         # id -> row
var quench_media: Dictionary = {}         # id -> row
var tempers: Dictionary = {}              # id -> row
var stations: Dictionary = {}             # id -> row
var quirks: Dictionary = {}               # id -> row
var quirk_order: Array[String] = []       # id list in file order
var alloys: Dictionary = {}               # id -> row
var techniques: Dictionary = {}           # id -> row
var part_templates: Dictionary = {}       # part -> row
var palettes: Dictionary = {}             # ramp id -> row
var cook_methods: Dictionary = {}         # id -> row
var dish_templates: Dictionary = {}       # id -> row
var drink_templates: Dictionary = {}      # id -> row
var cook_buffs: Dictionary = {}           # id -> row
var cuisines: Dictionary = {}             # culture id -> row
var alchemy_bases: Dictionary = {}        # id -> row
var alchemy_processes: Dictionary = {}    # id -> row
var containers: Dictionary = {}           # id -> row
var weapons: Dictionary = {}              # id -> row (melee + ranged + thrown)
var armour_pieces: Dictionary = {}        # id -> row
var armour_constructions: Dictionary = {} # id -> row
var quality_bands: Dictionary = {}        # band -> row
var durability_states: Array = []
var loot_items: Dictionary = {}           # id -> row
var loot_hoards: Dictionary = {}          # id -> row
var monster_materials: Dictionary = {}    # name -> props
var magic_materials: Dictionary = {}      # name -> props
var base_materials: Dictionary = {}       # name -> true (base_materials_assumed)
var property_clamps: Dictionary = {}      # axis -> [lo, hi]
var property_rules: Dictionary = {}       # axis -> combine rule
var essence_axes: Array[String] = []
var examples: Array = []
var biome_profiles: Dictionary = {}       # biome_id -> profile row
var biome_fuel: Dictionary = {}           # biome_id -> hs.*
var family_signature: Dictionary = {}     # family -> dict
var resource_to_material: Dictionary = {}
var resource_tendencies: Dictionary = {}


func _init(override_dir: String = "") -> void:
	if override_dir != "":
		data_dir = override_dir
	else:
		data_dir = _DataRoot.dir()
	reload()


func reload() -> void:
	load_errors.clear()
	raw_crafting.clear()
	raw_theme.clear()
	materials.clear()
	ingredients.clear()
	heat_sources.clear()
	quench_media.clear()
	tempers.clear()
	stations.clear()
	quirks.clear()
	quirk_order.clear()
	alloys.clear()
	techniques.clear()
	part_templates.clear()
	palettes.clear()
	cook_methods.clear()
	dish_templates.clear()
	drink_templates.clear()
	cook_buffs.clear()
	cuisines.clear()
	alchemy_bases.clear()
	alchemy_processes.clear()
	containers.clear()
	weapons.clear()
	armour_pieces.clear()
	armour_constructions.clear()
	quality_bands.clear()
	durability_states.clear()
	loot_items.clear()
	loot_hoards.clear()
	monster_materials.clear()
	magic_materials.clear()
	base_materials.clear()
	property_clamps.clear()
	property_rules.clear()
	essence_axes.clear()
	examples.clear()
	biome_profiles.clear()
	biome_fuel.clear()
	family_signature.clear()
	resource_to_material.clear()
	resource_tendencies.clear()

	for stem: String in CRAFTING_FILES:
		var parsed := _load_json("crafting/%s.json" % stem)
		if parsed.ok:
			raw_crafting[stem] = parsed.data
	for stem: String in THEME_CRAFTING_FILES:
		var parsed := _load_json(DataPacks.theme_rel("crafting/%s.json" % stem))
		if parsed.ok:
			raw_theme[stem] = parsed.data

	var p_loot := _load_json("monsters/loot.json")
	if p_loot.ok:
		raw_loot = p_loot.data
	var p_mon := _load_json("monsters/materials.json")
	if p_mon.ok:
		raw_monster_mats = p_mon.data
	var p_mag := _load_json("magic/materials.json")
	if p_mag.ok:
		raw_magic_mats = p_mag.data
	var p_wpn := _load_json("combat/weapons.json")
	if p_wpn.ok:
		raw_weapons = p_wpn.data
	var p_arm := _load_json("combat/armour_pieces.json")
	if p_arm.ok:
		raw_armour = p_arm.data

	_build_indexes()


func _load_json(rel: String) -> Dictionary:
	var full := data_dir.path_join(rel)
	# Layered read (docs/prod/packs/DESIGN.md): with the canonical data root, a file that a theme override or a
	# data pack touches comes from DataPacks; an override_dir and untouched files are read below as before.
	if data_dir == _DataRoot.dir() and DataPacks.has_overlay(rel):
		var merged: Variant = DataPacks.load_json(rel)
		if not (merged is Dictionary):
			load_errors.append("missing file: %s" % rel)
			return {"ok": false, "data": {}}
		return {"ok": true, "data": merged}
	if not FileAccess.file_exists(full):
		load_errors.append("missing file: %s" % rel)
		return {"ok": false, "data": {}}
	var text := FileAccess.get_file_as_string(full)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		load_errors.append("invalid JSON root (expected Object): %s" % rel)
		return {"ok": false, "data": {}}
	return {"ok": true, "data": parsed}


func _build_indexes() -> void:
	# Base & Magic MatterSim materials
	for bname: Variant in raw_magic_mats.get("base_materials_assumed", []):
		base_materials[String(bname)] = true
	for row: Variant in raw_magic_mats.get("materials", []):
		if row is Dictionary and (row as Dictionary).has("name"):
			magic_materials[String((row as Dictionary)["name"])] = row
	# Monster MatterSim materials
	var mm: Variant = raw_monster_mats.get("materials", {})
	if mm is Dictionary:
		for k: Variant in (mm as Dictionary):
			monster_materials[String(k)] = (mm as Dictionary)[k]

	# Properties axes, clamps & combine rules
	var pdoc: Dictionary = raw_crafting.get("properties", {})
	for group_key: String in ["shared", "craft"]:
		for row: Variant in pdoc.get(group_key, []):
			if row is Dictionary and (row as Dictionary).has("axis"):
				var rd: Dictionary = row
				var ax := String(rd["axis"])
				property_clamps[ax] = rd.get("clamp", [0.0, 1.0])
				property_rules[ax] = String(rd.get("combine", "mean"))
	for eax: Variant in (pdoc.get("essence", {}) as Dictionary).get("axes", []):
		essence_axes.append(String(eax))

	# Materials & ingredients
	for row: Variant in (raw_crafting.get("materials", {}) as Dictionary).get("materials", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			materials[String((row as Dictionary)["id"])] = row
	for row: Variant in (raw_crafting.get("ingredients", {}) as Dictionary).get("ingredients", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			ingredients[String((row as Dictionary)["id"])] = row

	# Processes: heat sources, quench media, tempers, stations
	var pr: Dictionary = raw_crafting.get("processes", {})
	for row: Variant in pr.get("heat_sources", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			heat_sources[String((row as Dictionary)["id"])] = row
	for row: Variant in pr.get("quench_media", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			quench_media[String((row as Dictionary)["id"])] = row
	for row: Variant in pr.get("tempers", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			tempers[String((row as Dictionary)["id"])] = row
	for row: Variant in pr.get("stations", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			stations[String((row as Dictionary)["id"])] = row

	# Derivation alloys & techniques
	var dv: Dictionary = raw_crafting.get("derivation", {})
	for row: Variant in dv.get("alloys", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			alloys[String((row as Dictionary)["id"])] = row
	for row: Variant in dv.get("techniques", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			techniques[String((row as Dictionary)["id"])] = row

	# Quirks
	for row: Variant in (raw_crafting.get("quirks", {}) as Dictionary).get("quirks", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			var qid := String((row as Dictionary)["id"])
			quirks[qid] = row
			quirk_order.append(qid)

	# Parts & palettes
	for row: Variant in (raw_crafting.get("parts", {}) as Dictionary).get("part_templates", []):
		if row is Dictionary and (row as Dictionary).has("part"):
			part_templates[String((row as Dictionary)["part"])] = row
	var ramps: Variant = (raw_crafting.get("palettes", {}) as Dictionary).get("ramps", {})
	if ramps is Dictionary:
		for k: Variant in (ramps as Dictionary):
			palettes[String(k)] = (ramps as Dictionary)[k]

	# Cooking & cuisines
	var ck: Dictionary = raw_crafting.get("cooking", {})
	for row: Variant in ck.get("methods", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			cook_methods[String((row as Dictionary)["id"])] = row
	for row: Variant in ck.get("dish_templates", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			dish_templates[String((row as Dictionary)["id"])] = row
	for row: Variant in ck.get("drink_templates", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			drink_templates[String((row as Dictionary)["id"])] = row
	for row: Variant in ck.get("buffs", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			cook_buffs[String((row as Dictionary)["id"])] = row
	var cs: Variant = (raw_crafting.get("cuisines", {}) as Dictionary).get("cultures", {})
	if cs is Dictionary:
		for k: Variant in (cs as Dictionary):
			cuisines[String(k)] = (cs as Dictionary)[k]

	# Alchemy
	var al: Dictionary = raw_crafting.get("alchemy", {})
	for row: Variant in al.get("bases", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			alchemy_bases[String((row as Dictionary)["id"])] = row
	for row: Variant in al.get("processes", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			alchemy_processes[String((row as Dictionary)["id"])] = row

	# Inventory containers
	for row: Variant in (raw_crafting.get("inventory", {}) as Dictionary).get("containers", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			var rd: Dictionary = row
			var cid := String(rd["id"])
			if cid.contains("/"):
				var parts_arr := cid.split("/")
				var vols: Array = rd.get("volume_l", []) if rd.get("volume_l") is Array else []
				var kgs: Array = rd.get("max_kg", []) if rd.get("max_kg") is Array else []
				for idx in parts_arr.size():
					var sub_id := parts_arr[idx].strip_edges()
					containers[sub_id] = {
						"id": sub_id,
						"volume_l": float(vols[idx]) if idx < vols.size() else 60.0,
						"max_kg": float(kgs[idx]) if idx < kgs.size() else 80.0,
						"flags": rd.get("flags", []),
						"doc": rd.get("doc", ""),
					}
			else:
				containers[cid] = rd

	# Combat weapons & armour
	var qb: Variant = raw_weapons.get("quality", {})
	if qb is Dictionary:
		for k: Variant in (qb as Dictionary):
			if (qb as Dictionary)[k] is Dictionary:
				quality_bands[String(k)] = (qb as Dictionary)[k]
	durability_states = raw_weapons.get("durability_states", [])
	for grp: String in ["melee", "ranged", "thrown"]:
		for row: Variant in raw_weapons.get(grp, []):
			if row is Dictionary and (row as Dictionary).has("id"):
				var wcopy: Dictionary = (row as Dictionary).duplicate(true)
				if not wcopy.has("family") or wcopy["family"] == null or String(wcopy["family"]) == "":
					wcopy["family"] = grp
				weapons[String(wcopy["id"])] = wcopy
	for row: Variant in raw_armour.get("constructions", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			armour_constructions[String((row as Dictionary)["id"])] = row
	for row: Variant in raw_armour.get("pieces", []):
		if row is Dictionary and (row as Dictionary).has("id"):
			armour_pieces[String((row as Dictionary)["id"])] = row

	# Loot items & hoards
	var li: Variant = raw_loot.get("items", {})
	if li is Dictionary:
		for k: Variant in (li as Dictionary):
			loot_items[String(k)] = (li as Dictionary)[k]
	var lh: Variant = raw_loot.get("hoards", {})
	if lh is Dictionary:
		for k: Variant in (lh as Dictionary):
			loot_hoards[String(k)] = (lh as Dictionary)[k]

	# Examples & NPC regional profiles
	examples = (raw_crafting.get("examples", {}) as Dictionary).get("examples", [])
	var np: Dictionary = raw_crafting.get("npc_profiles", {})
	var bp: Variant = np.get("per_biome_profiles", {})
	if bp is Dictionary:
		biome_profiles = bp
	var bf: Variant = (np.get("biome_fuel", {}) as Dictionary).get("table", {})
	if bf is Dictionary:
		biome_fuel = bf
	var fs: Variant = (np.get("family_signature", {}) as Dictionary).get("table", {})
	if fs is Dictionary:
		family_signature = fs
	var rtm: Variant = np.get("resource_to_material", {})
	if rtm is Dictionary:
		resource_to_material = rtm
	var rt: Variant = (np.get("resource_tendencies", {}) as Dictionary).get("resources", {})
	if rt is Dictionary:
		resource_tendencies = rt


## Resolve any MatterSim material name across base, magic, monster, and crafting registries.
func resolve_matter_by_name(mat_name: String) -> Dictionary:
	if magic_materials.has(mat_name):
		return (magic_materials[mat_name] as Dictionary).duplicate(true)
	if monster_materials.has(mat_name):
		return (monster_materials[mat_name] as Dictionary).duplicate(true)
	for mid: String in materials:
		var m: Dictionary = materials[mid]
		var mt: Dictionary = m.get("matter", {})
		if String(mt.get("name", "")) == mat_name:
			return resolve_material_matter(mid)
	if base_materials.has(mat_name):
		return {"name": mat_name, "_base": true}
	return {}


## Resolve a crafting material's effective MatterSim props (ref wins, then base defaults, then props).
func resolve_material_matter(mat_id: String) -> Dictionary:
	var row: Dictionary = materials.get(mat_id, {})
	if row.is_empty():
		row = ingredients.get(mat_id, {})
	if row.is_empty():
		return {}
	var mt: Dictionary = row.get("matter", {})
	var out := {
		"density": 1.0,
		"hardness": 0.5,
		"brittle": 0.0,
		"resist": 0.5,
		"electric": 0.0,
		"conductivity": 1.0,
		"sanctity": 0.0,
		"melt": 1500.0,
		"ignite": 1000000000.0,
		"fuel": 0.0,
		"porosity": 0.0,
		"emission": 0.0,
	}
	var ref_str := String(mt.get("ref", ""))
	if ref_str != "":
		var resolved := _resolve_ref(ref_str)
		for k: Variant in resolved:
			out[String(k)] = resolved[k]
	var base_name := String(mt.get("base", ""))
	if base_name != "" and ref_str == "":
		if monster_materials.has(base_name):
			var bm: Dictionary = monster_materials[base_name]
			for k: Variant in bm:
				out[String(k)] = bm[k]
		elif magic_materials.has(base_name):
			var mm: Dictionary = magic_materials[base_name]
			for k: Variant in mm:
				out[String(k)] = mm[k]
	var props: Variant = mt.get("props", {})
	if props is Dictionary:
		for k: Variant in (props as Dictionary):
			out[String(k)] = (props as Dictionary)[k]
	if mt.has("name"):
		out["name"] = String(mt["name"])
	return out


func _resolve_ref(ref_str: String) -> Dictionary:
	var hash_pos := ref_str.find("#")
	if hash_pos < 0:
		return {}
	var path_part := ref_str.substr(0, hash_pos)
	var key_part := ref_str.substr(hash_pos + 1)
	if path_part.ends_with("monsters/materials.json"):
		return monster_materials.get(key_part, {})
	if path_part.ends_with("magic/materials.json"):
		return magic_materials.get(key_part, {})
	if path_part.ends_with("crafting/materials.json"):
		if materials.has(key_part):
			var mt: Dictionary = (materials[key_part] as Dictionary).get("matter", {})
			return mt.get("props", {})
	return {}


## Check whether a (station_id, heat_source_id) pair is legal per processes.json (rule C1).
func is_station_heat_legal(station_id: String, hs_id: String) -> bool:
	if not stations.has(station_id) or not heat_sources.has(hs_id):
		return false
	var hs: Dictionary = heat_sources[hs_id]
	var st: Dictionary = stations[station_id]
	if bool(hs.get("any_station", false)):
		for alw: Variant in st.get("allows", []):
			if String(alw).begins_with("forge"):
				return true
		return false
	var allowed_hs: Array = st.get("heat_sources", [])
	return hs_id in allowed_hs


## Check if a station allows a crafting/cooking/alchemy method tag (supports "cook.*", "forge.*", "alch.*").
func is_station_method_legal(station_id: String, method_tag: String) -> bool:
	if not stations.has(station_id):
		return false
	var st: Dictionary = stations[station_id]
	for alw: Variant in st.get("allows", []):
		var pat := String(alw)
		if pat == method_tag:
			return true
		if pat.ends_with(".*"):
			var pref := pat.substr(0, pat.length() - 1)
			if method_tag.begins_with(pref):
				return true
	return false


## Theme noun helpers (strict theme boundary: nouns come from data/themes/fantasy/crafting/).
func material_noun(mat_id: String, culture: String = "") -> String:
	var nouns: Dictionary = (raw_theme.get("materials", {}) as Dictionary).get("nouns", {})
	var row: Dictionary = nouns.get(mat_id, {})
	if row.is_empty():
		return mat_id
	var variants: Dictionary = row.get("variants", {})
	if culture != "" and variants.has(culture):
		return String(variants[culture])
	return String(row.get("name", mat_id))


func ingredient_noun(ing_id: String, biome: String = "") -> String:
	var nouns: Dictionary = (raw_theme.get("ingredients", {}) as Dictionary).get("nouns", {})
	var row: Dictionary = nouns.get(ing_id, {})
	if row.is_empty():
		return ing_id
	var bmap: Dictionary = row.get("biomes", {})
	if biome != "" and bmap.has(biome):
		return String(bmap[biome])
	return String(row.get("name", ing_id))


func process_noun(group: String, token_id: String) -> String:
	var p: Dictionary = raw_theme.get("processes", {})
	var grp: Dictionary = p.get(group, {})
	return String(grp.get(token_id, token_id))


func quirk_info(quirk_id: String) -> Dictionary:
	var q: Dictionary = (raw_theme.get("quirks", {}) as Dictionary).get("quirks", {})
	return q.get(quirk_id, {"name": quirk_id, "line": ""})


func dish_noun(template_id: String, culture: String = "", base_ing_noun: String = "") -> String:
	var d: Dictionary = raw_theme.get("dishes", {})
	var cnames: Dictionary = d.get("culture_names", {})
	var tmpl := ""
	if culture != "" and cnames.has(culture) and (cnames[culture] as Dictionary).has(template_id):
		tmpl = String((cnames[culture] as Dictionary)[template_id])
	else:
		tmpl = String((d.get("templates", {}) as Dictionary).get(template_id, template_id))
	if base_ing_noun != "":
		tmpl = tmpl.replace("{base}", base_ing_noun)
	return tmpl


func weapon_noun(base_id: String) -> String:
	var pretty := {
		"wpn.blade.arming": "arming sword",
		"wpn.blade.long": "longsword",
		"wpn.blade.curved": "sabre",
		"wpn.blade.great": "greatsword",
		"wpn.blade.thin": "rapier",
		"wpn.blade.chopper": "machete",
		"wpn.short.knife": "knife",
		"wpn.short.dagger": "dagger",
		"wpn.short.stiletto": "stiletto",
		"wpn.short.sickle": "sickle",
		"wpn.short.parrying": "parrying dagger",
		"wpn.heavy.hatchet": "hatchet",
		"wpn.heavy.axe": "battle axe",
		"wpn.heavy.great_axe": "greataxe",
		"wpn.heavy.war_pick": "war pick",
		"wpn.heavy.woodaxe": "woodaxe",
		"wpn.blunt.club": "club",
		"wpn.blunt.mace": "mace",
		"wpn.blunt.flail": "flail",
		"wpn.blunt.warhammer": "warhammer",
		"wpn.blunt.maul": "maul",
		"wpn.blunt.staff": "quarterstaff",
		"wpn.polearm.spear": "spear",
		"wpn.polearm.boar_spear": "boar spear",
		"wpn.polearm.glaive": "glaive",
		"wpn.polearm.halberd": "halberd",
		"wpn.polearm.pitchfork": "pitchfork",
		"wpn.polearm.billhook": "billhook",
		"wpn.ranged.shortbow": "shortbow",
		"wpn.ranged.longbow": "longbow",
		"wpn.ranged.crossbow": "crossbow",
		"wpn.ranged.sling": "sling",
	}
	if pretty.has(base_id):
		return String(pretty[base_id])
	if base_id.begins_with("arm."):
		return base_id.substr(4).replace("_", " ")
	return base_id.replace(".", " ").replace("_", " ")


## Full cross-reference & schema integrity audit across all crafting, magic, monster, and loot JSONs.
func validate_integrity() -> Dictionary:
	var errors: Array[String] = []
	for e: String in load_errors:
		errors.append(e)

	for stem: String in CRAFTING_FILES:
		if not raw_crafting.has(stem):
			errors.append("crafting/%s.json failed to load" % stem)

	var r104_resolved: Dictionary = {}
	for rmat: String in R104_MATERIALS:
		var in_magic := magic_materials.has(rmat) or base_materials.has(rmat)
		r104_resolved[rmat] = in_magic
		if not in_magic:
			errors.append("R104 material '%s' missing from data/magic/materials.json" % rmat)

	var mat_refs_checked := 0
	for mid: String in materials:
		var row: Dictionary = materials[mid]
		var mt: Dictionary = row.get("matter", {})
		var ref_str := String(mt.get("ref", ""))
		if ref_str != "":
			mat_refs_checked += 1
			if _resolve_ref(ref_str).is_empty():
				errors.append("material '%s' unresolved matter.ref '%s'" % [mid, ref_str])
		var props: Dictionary = mt.get("props", {})
		for link_k: String in ["corrode_into", "burn_into"]:
			if props.has(link_k):
				var tgt := String(props[link_k])
				if tgt != "" and tgt != "none" and resolve_matter_by_name(tgt).is_empty():
					errors.append("material '%s' %s='%s' unresolved in MatterSim materials" % [mid, link_k, tgt])
		var pal_ramp := String((row.get("palette", {}) as Dictionary).get("ramp", ""))
		if pal_ramp != "" and not palettes.has(pal_ramp):
			errors.append("material '%s' palette.ramp '%s' missing from palettes.json" % [mid, pal_ramp])

	for iid: String in ingredients:
		var row: Dictionary = ingredients[iid]
		var mt: Dictionary = row.get("matter", {})
		var ref_str := String(mt.get("ref", ""))
		if ref_str != "":
			mat_refs_checked += 1
			if _resolve_ref(ref_str).is_empty():
				errors.append("ingredient '%s' unresolved matter.ref '%s'" % [iid, ref_str])
		var mname := String(mt.get("name", ""))
		if mname != "" and mname != "organic" and resolve_matter_by_name(mname).is_empty():
			errors.append("ingredient '%s' matter.name '%s' unresolved" % [iid, mname])

	for qid: String in quench_media:
		var qm: Dictionary = quench_media[qid]
		var mname := String(qm.get("material", ""))
		if mname != "" and resolve_matter_by_name(mname).is_empty():
			errors.append("quench '%s' material '%s' unresolved in MatterSim materials" % [qid, mname])

	for bid: String in alchemy_bases:
		var brow: Dictionary = alchemy_bases[bid]
		var mname := String(brow.get("material", ""))
		if mname.contains(" "):
			mname = mname.split(" ")[0]
		if mname != "" and mname != "spirits" and resolve_matter_by_name(mname).is_empty():
			errors.append("alchemy base '%s' material '%s' unresolved in MatterSim materials" % [bid, mname])

	for ex: Variant in examples:
		if not (ex is Dictionary):
			continue
		var ed: Dictionary = ex
		var ex_name := String(ed.get("name", "?"))
		var base_id := String(ed.get("base", ""))
		if not weapons.has(base_id) and not armour_pieces.has(base_id):
			errors.append("example '%s' unknown base '%s'" % [ex_name, base_id])
		for inp: Variant in ed.get("inputs", []):
			var mid := String((inp as Dictionary).get("material", ""))
			if not materials.has(mid):
				errors.append("example '%s' unknown material '%s'" % [ex_name, mid])
		var proc: Dictionary = ed.get("process", {})
		var hs_id := String(proc.get("hs", ""))
		var q_id := String(proc.get("quench", ""))
		var t_id := String(proc.get("temper", ""))
		var st_id := String(proc.get("station", ""))
		if not heat_sources.has(hs_id):
			errors.append("example '%s' unknown heat_source '%s'" % [ex_name, hs_id])
		if not quench_media.has(q_id):
			errors.append("example '%s' unknown quench '%s'" % [ex_name, q_id])
		if not tempers.has(t_id):
			errors.append("example '%s' unknown temper '%s'" % [ex_name, t_id])
		if not stations.has(st_id):
			errors.append("example '%s' unknown station '%s'" % [ex_name, st_id])
		var is_cold := (st_id == "st.knapping_stone")
		if not is_cold and stations.has(st_id) and heat_sources.has(hs_id):
			if not is_station_heat_legal(st_id, hs_id):
				errors.append("example '%s' illegal (station=%s, hs=%s) pair" % [ex_name, st_id, hs_id])

	for biome_id: String in biome_profiles:
		var row: Dictionary = biome_profiles[biome_id]
		var st_id := String(row.get("station", ""))
		var hs_id := String(row.get("heat_source", ""))
		var q_id := String(row.get("quench", ""))
		var t_id := String(row.get("temper", ""))
		var cult := String(row.get("culture", ""))
		if not stations.has(st_id) or not heat_sources.has(hs_id) or not is_station_heat_legal(st_id, hs_id):
			errors.append("npc_profile '%s' illegal (station=%s, hs=%s)" % [biome_id, st_id, hs_id])
		if not quench_media.has(q_id):
			errors.append("npc_profile '%s' unknown quench '%s'" % [biome_id, q_id])
		if not tempers.has(t_id):
			errors.append("npc_profile '%s' unknown temper '%s'" % [biome_id, t_id])
		if not cuisines.has(cult):
			errors.append("npc_profile '%s' unknown culture '%s'" % [biome_id, cult])
		for pair: Variant in row.get("inputs", []):
			var mid := String((pair as Array)[0])
			if not materials.has(mid):
				errors.append("npc_profile '%s' unknown material '%s'" % [biome_id, mid])

	var loot_refs_checked := 0
	for hid: String in loot_hoards:
		var hrow: Dictionary = loot_hoards[hid]
		for entry: Variant in hrow.get("table", []):
			loot_refs_checked += 1
			var iid := String((entry as Dictionary).get("item", ""))
			if not loot_items.has(iid):
				errors.append("loot hoard '%s' references missing item '%s'" % [hid, iid])
	for iid: String in loot_items:
		var irow: Dictionary = loot_items[iid]
		var mat_name := String(irow.get("material", ""))
		if mat_name != "":
			loot_refs_checked += 1
			if resolve_matter_by_name(mat_name).is_empty():
				errors.append("loot item '%s' references missing material '%s'" % [iid, mat_name])

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"counts": {
			"crafting_files": raw_crafting.size(),
			"theme_files": raw_theme.size(),
			"materials": materials.size(),
			"ingredients": ingredients.size(),
			"heat_sources": heat_sources.size(),
			"quench_media": quench_media.size(),
			"tempers": tempers.size(),
			"stations": stations.size(),
			"quirks": quirks.size(),
			"palettes": palettes.size(),
			"dishes": dish_templates.size(),
			"drinks": drink_templates.size(),
			"cuisines": cuisines.size(),
			"alchemy_bases": alchemy_bases.size(),
			"alchemy_processes": alchemy_processes.size(),
			"containers": containers.size(),
			"weapons": weapons.size(),
			"armour_pieces": armour_pieces.size(),
			"biome_profiles": biome_profiles.size(),
			"examples": examples.size(),
			"loot_items": loot_items.size(),
			"loot_hoards": loot_hoards.size(),
			"matter_refs_checked": mat_refs_checked,
			"loot_refs_checked": loot_refs_checked,
		},
		"r104_resolved": r104_resolved,
	}


## Helper: check finite numeric Variant (rejects bool, NaN, Inf, non-numeric).
static func is_finite_number(v: Variant) -> bool:
	if v is bool or not (v is int or v is float):
		return false
	var f := float(v)
	return not is_nan(f) and not is_inf(f)


## Validate a single forging recipe specification before derivation (negative-control gate).
func validate_forge_spec(spec: Dictionary) -> Dictionary:
	var errs: Array[String] = []
	var base_id := String(spec.get("base", ""))
	if base_id == "" or (not weapons.has(base_id) and not armour_pieces.has(base_id)):
		errs.append("unknown base item id '%s'" % base_id)
	var is_armour := armour_pieces.has(base_id)
	if is_armour and spec.has("construction") and spec["construction"] != null and String(spec["construction"]) != "":
		var con_id := String(spec["construction"])
		if not armour_constructions.has(con_id):
			errs.append("unknown armour construction '%s'" % con_id)

	var dom_base_id := ""
	var dom_base_share := -1.0
	var inputs_v: Variant = spec.get("inputs", [])
	if not (inputs_v is Array) or (inputs_v as Array).is_empty():
		errs.append("inputs must be a non-empty array")
	else:
		var inp_arr: Array = inputs_v
		if inp_arr.size() > 5:
			errs.append("too many inputs (%d > 5 max)" % inp_arr.size())
		var has_base := false
		var seen_mats: Dictionary = {}
		var raw_sum := 0.0
		var quant_sum := 0
		var shares_ok := true
		for entry: Variant in inp_arr:
			if not (entry is Dictionary):
				errs.append("input entry must be Dictionary")
				shares_ok = false
				continue
			var ed: Dictionary = entry
			var mid := String(ed.get("material", ""))
			var sh_v: Variant = ed.get("share", 0.0)
			if not is_finite_number(sh_v):
				errs.append("non-finite share for material '%s'" % mid)
				shares_ok = false
				continue
			var sh := float(sh_v)
			if seen_mats.has(mid):
				errs.append("duplicate material id '%s' in inputs" % mid)
			seen_mats[mid] = true
			if not materials.has(mid):
				errs.append("unknown material id '%s'" % mid)
			else:
				var mkind := String((materials[mid] as Dictionary).get("kind", ""))
				if mkind in ["fuel", "liquid"]:
					errs.append("material '%s' (kind=%s) cannot be used as a forge input" % [mid, mkind])
				elif mkind != "additive":
					has_base = true
					if sh > dom_base_share:
						dom_base_share = sh
						dom_base_id = mid
			if sh <= 0.0 or sh > 1.0 + 1e-6:
				errs.append("invalid share %.4f for material '%s' (must be in (0, 1])" % [sh, mid])
				shares_ok = false
			else:
				raw_sum += sh
				quant_sum += maxi(1, int(round(sh * 16.0)))
		if shares_ok and (absf(raw_sum - 1.0) > 1e-3 or quant_sum != 16):
			errs.append("input shares must sum to 1.0 (16/16), got %.4f (%d/16)" % [raw_sum, quant_sum])
		if not has_base and errs.is_empty():
			errs.append("at least one non-additive base material is required")

	var proc: Variant = spec.get("process", {})
	if not (proc is Dictionary):
		errs.append("process must be a Dictionary")
	else:
		var pd: Dictionary = proc
		var hs_id := String(pd.get("hs", "hs.charcoal"))
		var q_id := String(pd.get("quench", "q.air"))
		var t_id := String(pd.get("temper", "t.none"))
		var st_id := String(pd.get("station", "st.forge"))
		var folds_v: Variant = pd.get("folds", 0)
		var skill_v: Variant = pd.get("skill", 40.0)
		var tool_q_v: Variant = pd.get("tool_q", 0.5)
		var soak_v: Variant = pd.get("soak_ratio", 1.0)
		if not heat_sources.has(hs_id):
			errs.append("unknown heat source '%s'" % hs_id)
		if not quench_media.has(q_id):
			errs.append("unknown quench medium '%s'" % q_id)
		if not tempers.has(t_id):
			errs.append("unknown temper '%s'" % t_id)
		if not stations.has(st_id):
			errs.append("unknown station '%s'" % st_id)
		if not is_finite_number(folds_v):
			errs.append("folds must be a finite number")
		else:
			var folds := int(folds_v)
			if folds < 0 or folds > 12:
				errs.append("folds %d out of range [0, 12]" % folds)
		if not is_finite_number(skill_v) or float(skill_v) < 0.0 or float(skill_v) > 100.0:
			errs.append("skill %s out of range [0, 100]" % str(skill_v))
		if not is_finite_number(tool_q_v) or float(tool_q_v) < 0.0 or float(tool_q_v) > 1.0:
			errs.append("tool_q %s out of range [0, 1]" % str(tool_q_v))
		if not is_finite_number(soak_v) or float(soak_v) < 0.0 or float(soak_v) > 4.0:
			errs.append("soak_ratio %s out of range [0, 4]" % str(soak_v))
		var enforce_station: bool = bool(spec.get("enforce_station_heat", true))
		var dom_method := ""
		if dom_base_id != "" and materials.has(dom_base_id):
			dom_method = String(((materials[dom_base_id] as Dictionary).get("process", {}) as Dictionary).get("method", "forge"))
		var is_cold_mat := dom_method in ["knap", "grind", "carve", "lace", "sew", "tan"]
		var cold_station := (st_id in ["st.knapping_stone", "st.tannery", "st.workbench", "st.loom"])
		if enforce_station and stations.has(st_id):
			if cold_station and not is_cold_mat and dom_base_id != "":
				errs.append("hot material '%s' cannot be worked at cold station '%s'" % [dom_base_id, st_id])
			elif not is_cold_mat and heat_sources.has(hs_id):
				if not is_station_heat_legal(st_id, hs_id):
					errs.append("illegal (station='%s', hs='%s') pair per processes.json" % [st_id, hs_id])

	var tech_v: Variant = spec.get("technique", null)
	if tech_v != null and String(tech_v) != "":
		var tech_s := String(tech_v)
		if not techniques.has(tech_s):
			errs.append("unknown crafting technique '%s'" % tech_s)
		elif tech_s == "inlay":
			var inlay_mat := String(spec.get("inlay_material", "noble.gold"))
			if not materials.has(inlay_mat):
				errs.append("unknown inlay_material '%s'" % inlay_mat)
			if spec.has("inlay_share"):
				var ish_v: Variant = spec["inlay_share"]
				if not is_finite_number(ish_v) or float(ish_v) <= 0.0 or float(ish_v) > 0.125 + 1e-6:
					errs.append("invalid inlay_share %s (must be in (0, 0.125])" % str(ish_v))

	if spec.has("culture") and spec["culture"] != null and String(spec["culture"]) != "":
		var cult_s := String(spec["culture"])
		if not cuisines.has(cult_s):
			errs.append("unknown culture '%s'" % cult_s)

	var meas_v: Variant = spec.get("measured", null)
	if meas_v != null:
		if not (meas_v is Dictionary):
			errs.append("measured must be a Dictionary or null")
		else:
			var md: Dictionary = meas_v
			if md.has("peak_c") and md["peak_c"] != null:
				if not is_finite_number(md["peak_c"]) or float(md["peak_c"]) < 0.0 or float(md["peak_c"]) > 5000.0:
					errs.append("measured.peak_c %s out of range [0, 5000]" % str(md["peak_c"]))
			if md.has("evenness") and md["evenness"] != null:
				if not is_finite_number(md["evenness"]) or float(md["evenness"]) < 0.0 or float(md["evenness"]) > 1.0:
					errs.append("measured.evenness %s out of range [0, 1]" % str(md["evenness"]))
			if md.has("soak_ratio") and md["soak_ratio"] != null:
				if not is_finite_number(md["soak_ratio"]) or float(md["soak_ratio"]) < 0.0 or float(md["soak_ratio"]) > 4.0:
					errs.append("measured.soak_ratio %s out of range [0, 4]" % str(md["soak_ratio"]))

	for knob_k: String in ["power_cap", "variance_knob", "secondary_mass_mult"]:
		if spec.has(knob_k):
			var kv: Variant = spec[knob_k]
			if not is_finite_number(kv):
				errs.append("non-finite %s: %s" % [knob_k, str(kv)])
			elif knob_k == "secondary_mass_mult" and float(kv) <= 0.0:
				errs.append("secondary_mass_mult must be > 0")
			elif knob_k == "variance_knob" and float(kv) < 0.0:
				errs.append("variance_knob must be >= 0")

	if spec.has("parts") and spec["parts"] != null:
		var parts_v: Variant = spec["parts"]
		if not (parts_v is Dictionary):
			errs.append("parts must be a Dictionary")
		else:
			for pk: Variant in (parts_v as Dictionary):
				var pmat := String((parts_v as Dictionary)[pk])
				if pmat == "mix" or pmat == "mix above" or pmat == "":
					continue
				var clean_mat := pmat.split(" ")[0]
				if not materials.has(clean_mat):
					errs.append("unknown part material '%s' on part '%s'" % [clean_mat, String(pk)])
	return {"ok": errs.is_empty(), "errors": errs}
