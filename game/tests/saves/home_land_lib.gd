extends RefCounted
## Opens the Living Valley as the game does and says what ground it stands on (test_home_land.gd, make_home_land_fixture.gd).

const VoxelField := preload("res://world/grammar/voxel_terrain_field.gd")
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


## Is an old journey's ground still the one whose digest is `was`? One thing is dug into it that it did not have: the stair in
## the barrow's mouth. So the ground is made once more without that stair, which must be `was` to the last cell, and the two
## may differ nowhere outside the box the stair's own pads cut. `spoil`: a cell a metre outside the box is changed (the plant).
static func same_ground(lv: LivingValley, was: String, spoil := false) -> Dictionary:
	var ls := lv.world.landscape
	var now := ls.voxel_field
	var stair := ls.site_plan.barrow_stair_pads()
	var bare := VoxelField.new()
	bare.build(ls, ls.seed_val, ls.site_plan.pads().filter(func(p: Array) -> bool: return not stair.has(p)))
	var box: Rect2 = ls.site_plan.barrow_cut()
	var cell := VoxelField.CELL
	if spoil:
		var at := Vector2i(floori((box.position.x - 1.0 - now.x0) / cell), floori((box.position.y - now.z0) / cell))
		var tile := (at.y >> 8) * VoxelField.TILES + (at.x >> 8)
		var h: PackedInt32Array = now.tiles_h[tile]
		h[(at.y & 255) * VoxelField.TILE + (at.x & 255)] += 1
		now.tiles_h[tile] = h
	var cut := 0
	var outside: Array[Vector2] = []
	for t in now.tiles_h.size():
		if now.tiles_h[t] == bare.tiles_h[t] and now.tiles_m[t] == bare.tiles_m[t] and now.tiles_r[t] == bare.tiles_r[t]:
			continue
		for i in VoxelField.TILE * VoxelField.TILE:
			if now.tiles_h[t][i] == bare.tiles_h[t][i] and now.tiles_m[t][i] == bare.tiles_m[t][i] and now.tiles_r[t][i] == bare.tiles_r[t][i]:
				continue
			var c := Vector2i((t % VoxelField.TILES) * VoxelField.TILE + (i % VoxelField.TILE), (t / VoxelField.TILES) * VoxelField.TILE + i / VoxelField.TILE)
			var p := Vector2(now.x0 + (c.x + 0.5) * cell, now.z0 + (c.y + 0.5) * cell)
			if box.has_point(p):
				cut += 1
			else:
				outside.append(p)
	var steps := 0
	for p: Array in stair:
		var m: Vector2 = p[0]
		steps += 1 if absf(now.height_at(m.x, m.y) - float(p[3])) < 0.01 else 0
	return {"ok": bare.digest() == was and outside.is_empty() and steps == stair.size(), "words": "without the stair %s (was %s), %d cells cut in %s, %d changed outside it %s, %d of %d steps" % [
		bare.digest(), was, cut, str(box), outside.size(), str(outside.slice(0, 4)), steps, stair.size()]}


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
