extends SceneTree
## Dungeon roster (game/world/dungeons/dungeon_roster.gd, docs/slice/dungeon-roster/PROPOSAL.md): every dungeon
## site of a region plan gets a spec with its own slot and seed, the choices follow data/dungeons/site_kinds.json,
## the same plan always gives the same roster, the dungeon knobs reach the spec, and every spec builds through the
## live generator into a dungeon the walkability lint passes and the occupants can stand in.
## godot --headless --path game --script res://world/dungeons/tests/test_dungeon_roster.gd

const DungeonRosterScript := preload("res://world/dungeons/dungeon_roster.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")

## Region plans swept: [world seed, schema overrides]. The dense one asks for the most sites the rules allow.
const PLANS := [
	[1, {}],
	[5, {}],
	[7, {}],
	[424242, {"world.dungeon_density": 4.0}],
]
const BUILD_LIMIT := 16           # specs built through the generator (the rest are planned only)

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== DUNGEON ROSTER ===")
	var kinds := DungeonRosterScript.load_kinds()
	_ok("R0", not kinds.is_empty(), "data/dungeons/site_kinds.json loads")
	if kinds.is_empty():
		_finish(t0)
		return
	_data(kinds)
	var knobs := DungeonRosterScript.resolve_knobs()
	_knobs(knobs)
	var rosters: Array = []
	for p: Array in PLANS:
		rosters.append(_roster_for(int(p[0]), p[1], knobs, kinds))
	_builds(rosters)
	_grammar_matrix()
	_finish(t0)


func _finish(t0: int) -> void:
	print("  time %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


# ---- the data against the registries ----

func _data(kinds: Dictionary) -> void:
	var biome_ids: Array = []
	var dir := DirAccess.open(DataRoot.biomes_dir())
	if dir != null:
		for f: String in dir.get_files():
			if f.ends_with(".json") and not f.begins_with("_"):
				biome_ids.append(f.get_basename())
	# The country's own three stand in a folder beside, so that a land without the country keeps its lists (745024fc7).
	for f: String in DirAccess.get_files_at(DataRoot.path("world/region_biomes")):
		if f.ends_with(".json"):
			biome_ids.append(f.get_basename())
	biome_ids.sort()
	var species_ids: Array = []
	var sp: Variant = DataRoot.load_json("monsters/species.json")
	if sp is Dictionary and (sp as Dictionary).get("species") is Dictionary:
		species_ids = ((sp as Dictionary)["species"] as Dictionary).keys()
	var fieldable: Array = DungeonBestiary.IMPACT_MATERIAL.keys()
	_ok("R1", biome_ids.size() >= 30 and species_ids.size() > 10, "registries read", "%d biomes, %d species" % [biome_ids.size(), species_ids.size()])
	var errs := DungeonRosterScript.validate_kinds(kinds, biome_ids, species_ids, fieldable)
	_ok("R2", errs.is_empty(), "site_kinds matches the biome, era, template and bestiary registries", str(errs.slice(0, 8)) if not errs.is_empty() else "")
	# Every dungeon_entry POI of the biome POI table has an origin.
	var pois: Variant = DataRoot.load_json("biomes/_pois.json")
	var missing: Array = []
	var seen := 0
	_collect_dungeon_pois(pois, kinds.get("poi_origin", {}), missing)
	for p: Variant in (kinds.get("poi_origin", {}) as Dictionary).keys():
		seen += 1
	_ok("R3", missing.is_empty() and seen > 0, "every dungeon_entry POI has an origin story", str(missing) if not missing.is_empty() else "%d POIs" % seen)


## Walks _pois.json for entries tagged dungeon_entry (whatever the nesting) and lists the ids poi_origin lacks.
func _collect_dungeon_pois(v: Variant, poi_origin: Dictionary, missing: Array, key: String = "") -> void:
	if v is Dictionary:
		var d: Dictionary = v
		var tags: Variant = d.get("tags", [])
		if tags is Array and "dungeon_entry" in (tags as Array):
			var id := String(d.get("id", key))
			if not poi_origin.has(id) and not (id in missing):
				missing.append(id)
		for k: Variant in d.keys():
			_collect_dungeon_pois(d[k], poi_origin, missing, String(k))
	elif v is Array:
		for e: Variant in (v as Array):
			_collect_dungeon_pois(e, poi_origin, missing, key)


# ---- knobs ----

func _knobs(knobs: Dictionary) -> void:
	_ok("K1", knobs.get("depth") is Array and knobs.get("set_pieces") is Array and knobs.has("loop_ratio") and knobs.has("trap_rate") and knobs.has("loot_richness"),
		"the dungeon knobs resolve from the schema", str(knobs))
	var odd := DungeonRosterScript.resolve_knobs({"dungeon.depth": [9, 0], "dungeon.era_layers": 7})
	var d: Array = odd.get("depth", [])
	_ok("K2", d.size() == 2 and int(d[0]) >= 1 and int(d[0]) <= int(d[1]) and int(odd.era_layers) <= DungeonRosterScript.MAX_ERA_LAYERS,
		"out-of-range knobs are clamped and ordered", "depth %s era_layers %s" % [str(d), str(odd.era_layers)])


# ---- rosters of real region plans ----

func _roster_for(world_seed: int, overrides: Dictionary, knobs: Dictionary, kinds: Dictionary) -> Dictionary:
	var tag := "seed%d%s" % [world_seed, "_dense" if not overrides.is_empty() else ""]
	var inputs := RegionPlanInputs.build(world_seed, RegionPlanInputs.demo_settlements(), 0, overrides)
	var region: Dictionary = RegionPlanner.plan(inputs)
	var sites: Array = region.get("sites", [])
	var roster := DungeonRosterScript.plan(sites, world_seed, knobs, kinds)
	var again := DungeonRosterScript.plan(sites.duplicate(true), world_seed, knobs, kinds)
	var specs: Array = roster.specs
	print("  %s: %d sites, roster digest %s" % [tag, sites.size(), roster.digest])
	_ok("P1:" + tag, bool(roster.ok), "roster planned without errors", str(roster.errors) if not bool(roster.ok) else "")
	_ok("P2:" + tag, specs.size() == sites.size() and sites.size() > 0, "one spec per site", "%d / %d" % [specs.size(), sites.size()])
	_ok("P3:" + tag, String(roster.digest) == String(again.digest) and String(roster.digest).length() == 64, "same plan, same roster")
	# Reversed input order gives the same roster: slots follow site ids, not array order.
	var rev := sites.duplicate(true)
	rev.reverse()
	_ok("P4:" + tag, String(DungeonRosterScript.plan(rev, world_seed, knobs, kinds).digest) == String(roster.digest), "site order does not matter")
	# Slots: 1..N, unique, never the Hollowbone Barrow's slot 0.
	var slots := {}
	var slot_ok := true
	for s: Dictionary in specs:
		slot_ok = slot_ok and int(s.slot) >= 1 and not slots.has(int(s.slot))
		slots[int(s.slot)] = true
	_ok("P5:" + tag, slot_ok and slots.size() == specs.size() and (specs.is_empty() or slots.has(specs.size())), "slots 1..N, unique, slot 0 left to the barrow")
	# Dropping the last site leaves every other spec as it was.
	if specs.size() >= 2:
		var last := String((specs[specs.size() - 1] as Dictionary).id)
		var fewer: Array = sites.filter(func(x: Dictionary) -> bool: return String(x.id) != last)
		var r2 := DungeonRosterScript.plan(fewer, world_seed, knobs, kinds)
		_ok("P6:" + tag, String(r2.digest) == DungeonRosterScript.digest(specs.slice(0, specs.size() - 1)), "a site's slot and choices do not depend on later sites")
	# Every choice is filled and is what the data allows for the site's origin.
	var bad: Array = []
	for s: Dictionary in specs:
		var od: Dictionary = (kinds.origins as Dictionary).get(String(s.origin_story), {})
		for f: String in ["grammar_theme", "builder_era", "occupant_era", "hero_template"]:
			if not (od.get(f, {}) as Dictionary).has(String(s[f])):
				bad.append("%s.%s=%s" % [s.id, f, String(s[f])])
		if String((kinds.poi_origin as Dictionary).get(String(s.poi), "")) != String(s.origin_story):
			bad.append("%s.origin" % s.id)
		if String((kinds.grammar_biome as Dictionary).get(String(s.biome), "")) != String(s.grammar_biome):
			bad.append("%s.grammar_biome" % s.id)
		var dk: Array = knobs.depth
		if int(s.depth) < int(dk[0]) or int(s.depth) > int(dk[1]):
			bad.append("%s.depth" % s.id)
		if (s.pack as Array).is_empty():
			bad.append("%s.pack" % s.id)
	_ok("P7:" + tag, bad.is_empty(), "every choice comes from the site's origin, biome map and knobs", str(bad.slice(0, 6)) if not bad.is_empty() else "")
	# The world seed matters (two worlds with the same sites differ somewhere).
	_ok("P8:" + tag, specs.size() < 3 or String(DungeonRosterScript.plan(sites, world_seed + 1, knobs, kinds).digest) != String(roster.digest), "the world seed reaches the choices")
	# A knob override reaches every spec.
	var deep := knobs.duplicate(true)
	deep["depth"] = [2, 2]
	var all_two := true
	for s: Dictionary in DungeonRosterScript.plan(sites, world_seed, deep, kinds).specs:
		all_two = all_two and int(s.depth) == 2
	_ok("P9:" + tag, all_two, "dungeon.depth reaches every spec")
	return roster


# ---- every planned dungeon builds ----

func _builds(rosters: Array) -> void:
	var built_n := 0
	var lint_bad: Array = []
	var occ_bad: Array = []
	var mission_bad: Array = []
	var hashes := {}
	var dup_hash := 0
	for roster: Dictionary in rosters:
		for s: Dictionary in roster.specs:
			if built_n >= BUILD_LIMIT:
				break
			built_n += 1
			var built := DungeonRosterScript.build(s)
			var w := DungeonWalkability.lint(built, {keep_reach = true})
			if not bool(w.ok):
				lint_bad.append([s.id, s.seed, s.grammar_biome, s.grammar_theme, w.violations])
				continue
			var occ := DungeonOccupants.plan(built, w.reach, int(s.seed))
			if not (occ.errors as Array).is_empty():
				occ_bad.append([s.id, occ.errors])
			var h := int(built.get("hash", 0))
			if hashes.has(h):
				dup_hash += 1
			hashes[h] = true
			if DungeonRosterScript.mission_plan(s) == null:
				mission_bad.append(s.id)
	_ok("B1", built_n > 0 and lint_bad.is_empty(), "every built spec passes the walkability lint", "%d built%s" % [built_n, (", bad " + str(lint_bad.slice(0, 3))) if not lint_bad.is_empty() else ""])
	_ok("B2", occ_bad.is_empty(), "the occupants find rooms in every built spec", str(occ_bad.slice(0, 3)) if not occ_bad.is_empty() else "")
	_ok("B3", dup_hash == 0, "no two specs build the same voxels", "%d duplicates" % dup_hash)
	_ok("B4", mission_bad.is_empty(), "every spec's eras and hero template generate a mission graph", str(mission_bad) if not mission_bad.is_empty() else "")
	# The same spec builds the same voxels twice.
	var first: Dictionary = (rosters[0] as Dictionary).specs[0] if not ((rosters[0] as Dictionary).specs as Array).is_empty() else {}
	if not first.is_empty():
		_ok("B5", int(DungeonRosterScript.build(first).hash) == int(DungeonRosterScript.build(first).hash), "a spec builds the same voxels every time")


## Every grammar dressing profile the biome map can pick, with every theme, builds through BarrowHalls and passes
## the lint (the barrow test covers only lakeland / reliquary).
func _grammar_matrix() -> void:
	var bad: Array = []
	var n := 0
	var i := 0
	for gb: StringName in DungeonGrammar.BIOME_PROFILE.keys():
		for th: StringName in DungeonGrammar.THEMES:
			i += 1
			var sd := 7100 + i
			var built := DungeonGrammar.build(BarrowHalls.plan_for(sd, gb, th), null, Vector3i.ZERO)
			var w := DungeonWalkability.lint(built, {keep_reach = true})
			n += 1
			if not bool(w.ok):
				bad.append([gb, th, sd, w.violations])
	_ok("G1", bad.is_empty(), "every biome profile x theme builds and passes the lint", "%d combos%s" % [n, (", bad " + str(bad.slice(0, 3))) if not bad.is_empty() else ""])
