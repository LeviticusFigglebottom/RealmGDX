class_name MonsterData
extends RefCounted
## Canonical loader and validator for `data/monsters/*.json` (M5 Bestiary v1).
## Reads all 12 core monster data files via portable `core/data_root.gd` (`../../data`)
## plus theme display names from `data/themes/fantasy/monsters/`.
##
## Canonical M5 Bestiary v1 species (docs/MONSTERS.md §14):
##   1. wolf           (pack_hunter, quadruped_canid, fire-shy MatterSim heat repulsion)
##   2. goblin_tribe   (goblinkin, biped_barony, goblin_warren tribe, torch-throw ignition)
##   3. skeleton       (restless_dead, biped_barony, mon_gravebone sanctity corrosion, crush-weak)
##   4. giant_spider   (web_weaver, insectoid_8, MatterSim-exploiting mon_web builder & fire counterplay)
##   5. hearth_drake   (drake, dragon_winged cat-sized, MatterSim-exploiting fire/fuel igniter & town_fire_sparks)
##   6. restless_ghost (haunting, spirit, mon_ectoplasm sanctity repulsion, murder-house haunt with human detail)

const DataRoot := preload("res://core/data_root.gd")

const V1_SPECIES: Array[String] = [
	"wolf",
	"goblin_tribe",
	"skeleton",
	"giant_spider",
	"hearth_drake",
	"restless_ghost",
]

var loaded := false
var index_data: Dictionary = {}
var palette_groups: Dictionary = {}
var materials: Dictionary = {}
var body_plans: Dictionary = {}
var body_scale_rules: Dictionary = {}
var humanoid_proportions: Dictionary = {}
var behaviours: Dictionary = {}
var archetypes: Dictionary = {}
var species: Dictionary = {}
var lairs: Dictionary = {}
var lair_classes: Dictionary = {}
var loot_items: Dictionary = {}
var loot_hoards: Dictionary = {}
var ecology: Dictionary = {}
var tribes: Dictionary = {}
var spawn_rows: Array = []
var sim_responses: Dictionary = {}

var theme_species: Dictionary = {}
var theme_lairs: Dictionary = {}
var theme_tribes: Dictionary = {}

var load_errors: Array[String] = []


static func _read_json(rel_path: String) -> Dictionary:
	var full := DataRoot.dir().path_join(rel_path)
	var f := FileAccess.open(full, FileAccess.READ)
	if f == null:
		return {"_error": "cannot_open:" + full}
	var j := JSON.new()
	var err := j.parse(f.get_as_text())
	if err != OK:
		return {"_error": "json_parse:%s:line_%d:%s" % [rel_path, j.get_error_line(), j.get_error_message()]}
	if typeof(j.data) != TYPE_DICTIONARY:
		return {"_error": "json_root_not_dict:" + rel_path}
	return j.data


func load_all() -> Dictionary:
	load_errors.clear()
	loaded = false

	var miss := DataRoot.missing_error()
	if miss != "":
		load_errors.append(miss)
		return {"ok": false, "errors": load_errors.duplicate(), "counts": {}}

	index_data = _load_required("monsters/_index.json")
	var pal_doc := _load_required("monsters/palette.json")
	palette_groups = pal_doc.get("groups", {})
	var mat_doc := _load_required("monsters/materials.json")
	materials = mat_doc.get("materials", {})
	var body_doc := _load_required("monsters/bodies.json")
	body_plans = body_doc.get("plans", {})
	body_scale_rules = body_doc.get("scale_rules", {})
	humanoid_proportions = body_doc.get("humanoid_proportions", {})
	var beh_doc := _load_required("monsters/behaviours.json")
	behaviours = beh_doc.get("behaviours", {})
	var arch_doc := _load_required("monsters/archetypes.json")
	archetypes = arch_doc.get("archetypes", {})
	var sp_doc := _load_required("monsters/species.json")
	species = sp_doc.get("species", {})
	var lair_doc := _load_required("monsters/lairs.json")
	lairs = lair_doc.get("lairs", {})
	lair_classes = lair_doc.get("classes", {})
	var loot_doc := _load_required("monsters/loot.json")
	loot_items = loot_doc.get("items", {})
	loot_hoards = loot_doc.get("hoards", {})
	ecology = _load_required("monsters/ecology.json")
	var tribe_doc := _load_required("monsters/tribes.json")
	tribes = tribe_doc.get("tribes", {})
	var spawn_doc := _load_required("monsters/spawn_rows.json")
	spawn_rows = spawn_doc.get("rows", [])
	var sr_doc := _load_required("monsters/sim_responses.json")
	sim_responses = sr_doc.get("responses", {})

	# Optional theme nouns (P6 Theme is data: core systems work with tokens even without theme).
	var tsp := _read_json("themes/fantasy/monsters/species.json")
	if not tsp.has("_error"):
		theme_species = tsp.get("species", {})
	var tl := _read_json("themes/fantasy/monsters/lairs.json")
	if not tl.has("_error"):
		theme_lairs = tl.get("lairs", {})
	var tt := _read_json("themes/fantasy/monsters/tribes.json")
	if not tt.has("_error"):
		theme_tribes = tt.get("tribes", {})

	loaded = load_errors.is_empty()
	return {
		"ok": loaded,
		"errors": load_errors.duplicate(),
		"counts": get_counts(),
	}


func _load_required(rel_path: String) -> Dictionary:
	var doc := _read_json(rel_path)
	if doc.has("_error"):
		load_errors.append(String(doc._error))
		return {}
	return doc


func get_counts() -> Dictionary:
	return {
		"palette_groups": palette_groups.size(),
		"materials": materials.size(),
		"body_plans": body_plans.size(),
		"behaviours": behaviours.size(),
		"archetypes": archetypes.size(),
		"species": species.size(),
		"lairs": lairs.size(),
		"loot_items": loot_items.size(),
		"loot_hoards": loot_hoards.size(),
		"tribes": tribes.size(),
		"spawn_rows": spawn_rows.size(),
		"sim_responses": sim_responses.size(),
	}


static func get_v1_species_ids() -> PackedStringArray:
	return PackedStringArray(V1_SPECIES)


func has_species(species_id: String) -> bool:
	return loaded and species_id != "" and species.has(species_id)


func find_tribe_for_species(species_id: String) -> String:
	var tids := tribes.keys()
	tids.sort()
	for tid_var in tids:
		var tid := String(tid_var)
		var t: Dictionary = tribes[tid]
		var s_list: Array = t.get("species", [])
		if species_id in s_list:
			return tid
	return ""


func find_spawn_row(species_id: String) -> Dictionary:
	for row: Dictionary in spawn_rows:
		if String(row.get("species", "")) == species_id:
			return row.duplicate(true)
	return {}


## Resolves a complete, validated species record merging archetype + species overrides +
## body plan + behaviours + sim_responses + lairs + body material + tribe + theme display name.
## Returns {"ok": false, "error": "..."} for unknown or invalid species IDs.
func resolve_species(species_id: String) -> Dictionary:
	if not loaded:
		return {"ok": false, "error": "monster_data_not_loaded"}
	if species_id == "" or not species.has(species_id):
		return {"ok": false, "error": "unknown_species:" + species_id}

	var sp: Dictionary = species[species_id]
	var arch_id := String(sp.get("archetype", ""))
	if not archetypes.has(arch_id):
		return {"ok": false, "error": "unknown_archetype:" + arch_id}
	var arch: Dictionary = archetypes[arch_id]

	# Body plan resolution
	var body_override: Dictionary = {}
	var body_plan_id := String(arch.get("body", ""))
	if sp.has("body") and typeof(sp.body) == TYPE_DICTIONARY:
		body_override = sp.body
		if body_override.has("plan"):
			body_plan_id = String(body_override.plan)
	if not body_plans.has(body_plan_id):
		return {"ok": false, "error": "unknown_body_plan:" + body_plan_id}
	var body_plan: Dictionary = body_plans[body_plan_id]

	# Behaviours resolution (archetype + species extra_behaviours)
	var beh_ids: Array[String] = []
	var beh_map: Dictionary = {}
	for b in arch.get("behaviours", []):
		var bs := String(b)
		if bs not in beh_ids:
			beh_ids.append(bs)
	for b in sp.get("extra_behaviours", []):
		var bs := String(b)
		if bs not in beh_ids:
			beh_ids.append(bs)
	for bs in beh_ids:
		if not behaviours.has(bs):
			return {"ok": false, "error": "unknown_behaviour:" + bs}
		beh_map[bs] = behaviours[bs]

	# Sim responses resolution
	var sr_ids: Array[String] = []
	var sr_map: Dictionary = {}
	for r in sp.get("sim_responses", []):
		var rs := String(r)
		if not sim_responses.has(rs):
			return {"ok": false, "error": "unknown_sim_response:" + rs}
		sr_ids.append(rs)
		sr_map[rs] = sim_responses[rs]

	# Lairs resolution
	var lair_ids: Array[String] = []
	var lair_map: Dictionary = {}
	for lid in sp.get("lairs", []):
		var ls := String(lid)
		if not lairs.has(ls):
			return {"ok": false, "error": "unknown_lair:" + ls}
		lair_ids.append(ls)
		lair_map[ls] = lairs[ls]

	# Merge matter affinities (archetype + species overrides)
	var arch_matter: Dictionary = arch.get("matter", {})
	var weak: Dictionary = (arch_matter.get("weak", {}) as Dictionary).duplicate(true)
	if sp.has("weak") and typeof(sp.weak) == TYPE_DICTIONARY:
		for wk: String in sp.weak:
			weak[wk] = sp.weak[wk]
	var resist: Dictionary = (arch_matter.get("resist", {}) as Dictionary).duplicate(true)
	if sp.has("resist") and typeof(sp.resist) == TYPE_DICTIONARY:
		for rk: String in sp.resist:
			resist[rk] = sp.resist[rk]

	var body_mat_id := String(arch_matter.get("body_material", ""))
	if body_mat_id == "":
		# Infer canonical material when archetype omits explicit body_material (e.g. wolf -> mon_fur, goblin -> mon_hide).
		match species_id:
			"wolf":
				body_mat_id = "mon_fur"
			"goblin_tribe":
				body_mat_id = "mon_hide"
			_:
				body_mat_id = "mon_hide"
	var body_mat_props: Dictionary = materials.get(body_mat_id, {})

	# Merge hooks + repelled_by
	var hooks: Array = []
	for h in sp.get("hooks", []):
		if typeof(h) == TYPE_DICTIONARY:
			hooks.append((h as Dictionary).duplicate(true))
	var repelled_by: Array = []
	for rb in arch_matter.get("repelled_by", []):
		if typeof(rb) == TYPE_DICTIONARY:
			repelled_by.append((rb as Dictionary).duplicate(true))
	for h: Dictionary in hooks:
		if String(h.get("kind", "")) == "repelled_by":
			var dup := false
			for existing: Dictionary in repelled_by:
				if String(existing.get("field", "")) == String(h.get("field", "")):
					dup = true
					break
			if not dup:
				repelled_by.append(h.duplicate(true))

	# Stats with size/tier scaling for small overrides (e.g. cat-sized tier-1 hearth_drake over huge tier-4 drake)
	var arch_tier := int(arch.get("tier", 1))
	var sp_tier := int(sp.get("tier", arch_tier))
	var sp_size := String(sp.get("size", arch.get("size", "large")))
	var stats: Dictionary = (arch.get("stats", {}) as Dictionary).duplicate(true)
	if sp_size == "small" and String(arch.get("size", "")) == "huge":
		# Cat-sized hearth drake scales down from adult drake archetype cleanly.
		stats["health"] = 65
		stats["damage"] = 14
		stats["armour"] = 0.2
		stats["speed_mps"] = 7.5
		stats["morale"] = 55

	# Humanoid proportion overrides
	var prop_key := String(body_override.get("proportions", ""))
	if prop_key == "" and species_id == "skeleton":
		prop_key = "dead"
	var props_dict: Dictionary = humanoid_proportions.get(prop_key, {})

	# Tribe lookup
	var tribe_id := find_tribe_for_species(species_id)
	var tribe_dict: Dictionary = tribes.get(tribe_id, {}) if tribe_id != "" else {}

	# Theme display name
	var display_name := species_id.capitalize()
	if theme_species.has(species_id):
		display_name = String((theme_species[species_id] as Dictionary).get("name", display_name))

	# Classify active MatterSim traits for clear inspection and AI dispatch
	var matter_traits: Array[String] = []
	for h: Dictionary in hooks:
		var k := String(h.get("kind", ""))
		if k == "builds":
			matter_traits.append("builds:" + String(h.get("material", "")))
		elif k == "emits":
			matter_traits.append("emits:" + String(h.get("substance", "")))
		elif k == "ignites_when_angered":
			matter_traits.append("ignites_fuel:" + String(h.get("target", "building")))
		elif k == "carries_light":
			matter_traits.append("carries_light:" + String(h.get("item", "torch")))
		elif k == "reassembles":
			matter_traits.append("reassembles")
		elif k == "bound_to_wrong":
			matter_traits.append("bound_to_wrong")
	for rb: Dictionary in repelled_by:
		matter_traits.append("repelled_by:" + String(rb.get("field", "")))

	var pal_list: Array[String] = []
	for pg in sp.get("palette", []):
		pal_list.append(String(pg))

	var world_params: Dictionary = (arch.get("world", {}) as Dictionary).duplicate(true)
	if sp_size == "small" and String(arch.get("size", "")) == "huge":
		world_params["party_strength_per_head"] = 0.8
		world_params["territory_km"] = 1.0
		world_params["raid_propensity"] = 0.25

	return {
		"ok": true,
		"id": species_id,
		"display_name": display_name,
		"archetype_id": arch_id,
		"archetype": arch,
		"family": String(sp.get("family", "")),
		"tier": sp_tier,
		"size": sp_size,
		"tone": (sp.get("tone", {"whimsy": 0.5, "dread": 0.5}) as Dictionary).duplicate(true),
		"temperament": (arch.get("temperament", [0, 0, 0, 0, 0, 0, 0, 0]) as Array).duplicate(),
		"social": String(arch.get("social", "solitary")),
		"group_size": (sp.get("group_size", arch.get("group_size", [1, 1])) as Array).duplicate(),
		"diet": String(arch.get("diet", "carnivore")),
		"activity": String(arch.get("activity", "any")),
		"night_only": bool(sp.get("night_only", false)),
		"stats": stats,
		"attacks": (arch.get("attacks", []) as Array).duplicate(true),
		"body_plan_id": body_plan_id,
		"body_plan": body_plan,
		"body_override": body_override,
		"humanoid_proportions": props_dict,
		"palette_groups": pal_list,
		"behaviour_ids": beh_ids,
		"behaviours": beh_map,
		"sim_response_ids": sr_ids,
		"sim_responses": sr_map,
		"lair_ids": lair_ids,
		"lairs": lair_map,
		"hooks": hooks,
		"matter": {
			"weak": weak,
			"resist": resist,
			"repelled_by": repelled_by,
			"body_material": body_mat_id,
			"body_material_props": body_mat_props,
		},
		"matter_traits": matter_traits,
		"world": world_params,
		"tribe_id": tribe_id,
		"tribe": tribe_dict,
		"spawn_row": find_spawn_row(species_id),
		"tells": (sp.get("tells", []) as Array).duplicate(),
		"marks": (sp.get("marks", []) as Array).duplicate(),
		"loot": (sp.get("loot", []) as Array).duplicate(true),
		"habitat": (sp.get("habitat", {}) as Dictionary).duplicate(true),
	}


func validate_v1_roster() -> Dictionary:
	var errors: Array[String] = []
	var resolved: Dictionary = {}
	if not loaded:
		errors.append("MonsterData not loaded")
		return {"ok": false, "errors": errors, "resolved": resolved}

	# Verify canonical materials.json physical invariants.
	if not materials.has("mon_hide") or String((materials.mon_hide as Dictionary).get("burn_into", "")) != "char":
		errors.append("materials.json: mon_hide.burn_into != 'char'")
	if not materials.has("mon_web") or float((materials.mon_web as Dictionary).get("ignite", 0.0)) != 200.0:
		errors.append("materials.json: mon_web.ignite != 200")
	if not materials.has("mon_gravebone") or float((materials.mon_gravebone as Dictionary).get("sanctity", 0.0)) >= 0.0:
		errors.append("materials.json: mon_gravebone.sanctity must be negative")
	if not materials.has("mon_ectoplasm") or float((materials.mon_ectoplasm as Dictionary).get("sanctity", 0.0)) >= 0.0:
		errors.append("materials.json: mon_ectoplasm.sanctity must be negative")
	if not materials.has("mon_ember_core") or float((materials.mon_ember_core as Dictionary).get("emit_temp", 0.0)) < 500.0:
		errors.append("materials.json: mon_ember_core.emit_temp < 500")

	var matter_exploiters := 0
	for sid: String in V1_SPECIES:
		var r := resolve_species(sid)
		if not bool(r.get("ok", false)):
			errors.append("v1 species %s failed: %s" % [sid, String(r.get("error", "unknown"))])
			continue
		if (r.palette_groups as Array).is_empty():
			errors.append("v1 species %s has empty palette" % sid)
		if (r.behaviour_ids as Array).is_empty():
			errors.append("v1 species %s has no behaviours" % sid)
		if (r.lair_ids as Array).is_empty():
			errors.append("v1 species %s has no lair" % sid)
		if (r.sim_response_ids as Array).is_empty():
			errors.append("v1 species %s has no sim_responses" % sid)
		for tr: String in r.matter_traits:
			if tr.begins_with("builds:") or tr.begins_with("emits:") or tr.begins_with("ignites_fuel:"):
				matter_exploiters += 1
				break
		resolved[sid] = r

	if matter_exploiters < 2:
		errors.append("expected >= 2 MatterSim-exploiting species in v1 roster, got %d" % matter_exploiters)

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"resolved": resolved,
		"matter_exploiters": matter_exploiters,
	}
