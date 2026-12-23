extends SceneTree
## V174, V175 walked: the example mod's people and its land in the wide country (REALM_REGION=1). From the title by the
## buttons (New Journey, its rules, Begin Journey: tests/townlife/town_drive.gd says what is a player command), then on foot.
##   PC1  the journey begins with the mod's land and people among the realm's rules
##   PC2  a town of the country is the Heathkin's: the Chronicle's own number says so, its houses are built by their rules
##        and dressed for them, and the player hears heath names there (planted: the same town of the plain people has none)
##   PC3  the player stands on the Ember Heath: the banner says a name of the heath, the ground is heather and peat (planted:
##        without the mod's rows it is the neighbour's, and the log says so), and heath plants grow there
##   godot --headless --path game --script res://tests/modkit/test_pack_country_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LandRows := preload("res://world/region/land_rows.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const PACK := "heathland_kit"
const PEOPLE := "heathkin"
const LAND := "ember_heath"
const SEED := 5
const KNOBS := {"world.generator": "v2", "culture.weights": {PEOPLE: 8.0}, "biomes.weights": {LAND: 6.0}}

var u: Object
var d: TD
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_go.call_deferred()


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _go() -> void:
	u = U.new("pack_country_e2e")
	var mods := OS.get_user_data_dir().path_join("country_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), mods.path_join(PACK))
	var f := FileAccess.open(mods.path_join("enabled.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": [PACK]}))
	f.close()
	OS.set_environment("REALM_MODS_DIR", mods)
	OS.set_environment("REALM_NO_MODS", "")
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()

	d = TD.new(self, "pack_country")
	var b := await d.boot("", SEED, KNOBS)
	u.check(bool(b.get("ok", false)) and KNOBS.keys().all(func(k: String) -> bool: return bool(b.get("knob:" + k, false))), "PC1 the journey begins by New Journey's buttons and rules", b)
	if not bool(b.get("ok", false)):
		quit(u.finish())
		return
	v = d.v
	var design: RegionDesign = v.world.region.design
	print("     lands %s; towns %s" % [design.biome_ids, design.settlement_recs.map(func(r: Dictionary) -> String: return "%s %s %s" % [r.name, r.culture, r.biome])])
	await _town(design)
	await _heath(design)
	await d.finish()
	quit(u.finish())


func _town(design: RegionDesign) -> void:
	var rec := {}
	for r: Dictionary in design.settlement_recs:
		if String(r["culture"]) == PEOPLE and rec.is_empty():
			rec = r
	u.check(not rec.is_empty(), "PC2 a town of the country is the mod's people's")
	if rec.is_empty():
		return
	var ch: Object = v.session.chronicle
	var sd: Dictionary = ch.call(&"get_site_descriptor", int(rec["settlement_id"]))
	u.check(CultureRegistry.id_of(int(sd.get("culture", -1))) == PEOPLE, "PC2 the Chronicle founded %s as theirs (number %d)" % [rec["name"], int(sd.get("culture", -1))])
	var c: Vector3 = Vector3((rec["pos"] as Vector2).x, 0.0, (rec["pos"] as Vector2).y) if rec["pos"] is Vector2 else rec["pos"]
	LJ.stand(v, c + Vector3(30, 0, 0), c)
	await d.wait_ground()
	await d.run_to(c)
	await d.frames(60)
	u.check(v.world.get_district_at(v.player_actor.global_position) == String(rec["name"]), "PC2 the player walks into it: %s" % v.world.get_district_at(v.player_actor.global_position))
	var cast := SettlementPeople.cast(rec, design.seed_val)
	var plain := rec.duplicate()
	plain["culture"] = String(CultureRegistry.plain())
	u.check(_heath_names(cast) > 0 and _heath_names(SettlementPeople.cast(plain, design.seed_val)) == 0, "PC2 its families have names of the heath, planted: the plain people's have none",
		(cast["households"] as Array).slice(0, 5).map(func(h: Dictionary) -> String: return String(h["family"])))
	u.check(CultureDress.resolve_id(PEOPLE) == StringName(PEOPLE) and int((CultureDress.dress(PEOPLE).get("headwear", {}) as Dictionary).get("hood", 0)) == 4, "PC2 they wear their own clothes")
	var arch: Dictionary = SettlementPlanner.culture_rec(PEOPLE)["architecture"]
	var plan: BuildingPlan = CottageGrammar.plan_for({"type": "farmstead", "plan_seed": 7, "lot": [0, 0, 220, 220], "storeys": 1}, {"culture": int(sd["culture"]), "biome": LAND, "wealth": 1})
	u.check(String(plan.culture) == PEOPLE and float((arch["plan_shape"] as Dictionary)["long"]) > 1.0, "PC2 their houses follow their own rules (%s, long)" % plan.culture)
	u.check(CultureRegistry.said().is_empty(), "PC2 nothing had to be filled in", CultureRegistry.said())


func _heath_names(cast: Dictionary) -> int:
	var words := ["Peat", "Turf", "Gorse", "Heather", "Ember", "Moor", "Whin", "Smoulder"]
	return (cast["households"] as Array).filter(func(h: Dictionary) -> bool: return words.any(func(w: String) -> bool: return String(h["family"]).begins_with(w))).size()


func _heath(design: RegionDesign) -> void:
	var bi := design.biome_ids.find(LAND)
	u.check(bi >= 0, "PC3 the country has the mod's land")
	if bi < 0:
		return
	# the middle of a stretch of heath, by the plan, away from roads, water and houses
	var names: Array = ((DataRoot.load_json("world/region_names.json") as Dictionary)["biomes"] as Dictionary)[LAND]
	var at := Vector3.INF
	var best := 0
	for i in range(-40, 41):
		for j in range(-40, 41):
			var x := float(i) * design.half / 41.0
			var z := float(j) * design.half / 41.0
			if design.biome_at(x, z) != LAND or not names.has(v.world.get_district_at(Vector3(x, 0, z))):
				continue
			var round := 0
			for k in 8:
				round += 1 if design.biome_at(x + cos(k * TAU / 8.0) * 50.0, z + sin(k * TAU / 8.0) * 50.0) == LAND else 0
			if round > best:
				best = round
				at = Vector3(x, 0, z)
	u.check(at != Vector3.INF, "PC3 there is a stretch of it with a name of its own", best)
	if at == Vector3.INF:
		return
	LJ.stand(v, at + Vector3(20, 0, 0), at)
	await d.wait_ground()
	await d.run_to(at)
	await d.frames(60)
	var p := v.player_actor.global_position
	u.check(design.biome_at(p.x, p.z) == LAND and absf(p.y - v.world.ground_y_at(p.x, p.z)) < 1.5, "PC3 the player stands on the Ember Heath at %s" % p.snapped(Vector3.ONE))
	u.check(names.has(v.world.get_district_at(p)), "PC3 the banner names it: %s" % v.world.get_district_at(p))
	var look: RegionBiomeLook = v.world.region.look
	var c := look.ground_colour(p.x, p.y, p.z, F.Mat.MEADOW * 4, false, false)
	u.check(c.r > c.g * 1.4 and c.b > c.g * 1.2, "PC3 its turf is heather", c)
	var bank: Object = preload("res://world/region/region_flora.gd").new(design, ThemeData.load_json("lands/biome_flora.json"))
	var under: Array = ((bank.get(&"entries") as Array)[bi] as Dictionary)["under"][0]
	u.check(under.has("heather") and under.has("gorse"), "PC3 heather and gorse grow there", under)
	# planted: a land without rows of its own
	var bare := {"biomes": (RegionBiomeLook.load_looks()["biomes"] as Dictionary).duplicate()}
	(bare["biomes"] as Dictionary).erase(LAND)
	LandRows.planted_off = true
	u.check(not (LandRows.whole(bare, [LAND], "x")["biomes"] as Dictionary).has(LAND), "PC3 planted: a land without rows had the start town's looks, in silence")
	LandRows.planted_off = false
	var lent: Dictionary = LandRows.whole(bare, [LAND], "the colours of its ground")["biomes"]
	u.check(lent.get(LAND) == (bare["biomes"] as Dictionary)["temperate_meadow"] and LandRows.said().values().has("temperate_meadow"), "PC3 now its neighbour's stand in, and the log says so", LandRows.said())
	u.check(is_same(LandRows.whole(bare, ["temperate_meadow"], "x"), bare), "PC3 and a table that lacks nothing is handed back as it is")
