extends RefCounted
## Opens the Living Valley as the game does and says what ground it stands on (test_home_land.gd, make_home_land_fixture.gd).

const SCENE := "res://scenes/valley/living_valley.tscn"


static func open(tree: SceneTree, dir: String, cfg: Dictionary) -> LivingValley:
	var lv: LivingValley = (ResourceLoader.load(SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config(cfg)
	lv.autosave_root = dir
	lv.prefs_dir = dir
	lv.enable_autosave = false
	lv.quick_save_base = dir.path_join("home_land.rlmsav")
	tree.root.add_child(lv)
	for _i in 30:
		await tree.physics_frame
	return lv


static func close(tree: SceneTree, lv: LivingValley) -> void:
	lv.queue_free()
	for _i in 3:
		await tree.process_frame


## The ground, the plots with their houses, and where the hero stands above that ground.
static func facts(lv: LivingValley) -> Dictionary:
	var w: ValleyWorld = lv.world
	var houses: Array = []
	var sunk := 0
	for r: Dictionary in w.landscape.building_records:
		var p: Vector3 = r["pos"]
		houses.append("%s %.2f %.2f %.2f" % [String(r["name"]), p.x, p.y, p.z])
		sunk += 0 if bool(r["grounded"]) else 1
	var at := lv.player_actor.global_position
	return {"ground": w.landscape.voxel_field.digest(), "houses": houses, "sunk": sunk, "seed": lv.session.world_seed,
		"hero": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)],
		"hero_over": snappedf(at.y - w.ground_y_at(at.x, at.z), 0.01), "field": w.landscape.voxel_field.source_key,
		"field_ms": w.landscape.voxel_field.build_ms, "year": int(lv.session.chronicle.call(&"get_year")),
		"history": String(lv.session.chronicle.call(&"state_hash"))}
