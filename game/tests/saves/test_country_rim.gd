extends SceneTree
## Belorgard's rim, where a rider goes out into the country: what is drawn there, what bears him and what the pages beyond draw are one
## ground, in every journey its own. The country bends the valley's rim to meet the land outside it, and that land is the journey's; the
## terrain mesh shipped with the game is the old valley's, with nothing round it (VoxelOverworld.rim_tiles).
## A journey of the country on the home ground the shipped mesh is of (seed 1), an old valley's save opened inside it, back again, and a
## second journey on the same home ground with another land round it: each by F9 or as the title opens it, each from the shipped mesh, from
## the player's own cache as it is written and as it is read.
##   godot --headless --path game --script res://tests/saves/test_country_rim.gd
## Its bite: the shipped mesh taken whole, as it was, must show the step.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Shipped := preload("res://core/shipped_cache.gd")
const FIX := "res://tests/saves/fixtures/released/"
const OLD := "playtest-2026-12-23_slopes_f3"
const SIDES: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const NODES := 1025                   # VoxelTerrainField.collision_heights: half a metre apart, both edges
const NEAR_M := 0.002

var fails := 0
var _names := {}                       # journey -> its user cache file


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	OS.unset_environment("REALM_REGION")
	M.ensure_tables()
	var tmp := OS.get_user_data_dir().path_join("country_rim_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 1})
	_ok(lv.world.region != null, "a new journey (1) stands in the country")
	_ok(bool(lv.action_quick_save().get("ok", false)), "it is saved")
	var country := tmp.path_join("country.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), country)
	_bite(lv)
	_check(lv, "country 1")
	_neighbours(lv, "country 1")

	var f := FileAccess.open(lv.quick_save_path(), FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + OLD + ".rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	_ok(bool(lv.action_quick_load().get("ok", false)) and lv.world.region == null, "F9 opens the old valley inside it")
	for _i in 10:
		await physics_frame
	_check(lv, "old valley")

	DirAccess.copy_absolute(country, lv.quick_save_path())
	_ok(bool(lv.action_quick_load().get("ok", false)) and lv.world.region != null, "F9 opens the country again")
	for _i in 10:
		await physics_frame
	_check(lv, "country 1 again")
	await Lib.close(self, lv)

	lv = await Lib.open(self, tmp, {"seed": 11, "home_land_seed": 1})
	_ok(lv.world.region != null and lv.session.home_land_seed == 1, "a journey with another land (11) round the same home ground")
	_check(lv, "country 11")
	_neighbours(lv, "country 11")
	await Lib.close(self, lv)

	_ok(_names["country 1"] == _names["country 1 again"], "the same country finds its own file in the player's cache")
	_ok(_names["country 1"] != _names["country 11"] and _names["country 1"] != _names["old valley"], "another country and the old valley have other files")
	print("COUNTRY RIM: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _overworld(lv: LivingValley) -> VoxelOverworld:
	var ow := VoxelOverworld.new()
	ow.field = lv.world.landscape.voxel_field
	return ow


## The three ways this journey's ground is drawn, each against every tile meshed anew, and against the floor that bears him.
func _check(lv: LivingValley, name: String) -> void:
	var fld := lv.world.landscape.voxel_field
	var maker := _overworld(lv)
	var t0 := Time.get_ticks_usec()
	var truth: Array = []
	truth.resize(F.TILES * F.TILES)
	var spans := PackedFloat32Array()
	spans.resize(truth.size())
	maker._mesh_terrain(truth, spans)
	var whole_ms := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	var rim: Array = truth.duplicate()
	maker._mesh_terrain(rim, spans.duplicate(), VoxelOverworld.rim_tiles())
	print("     %s: all tiles meshed in %.0f ms, the rim's %d in %.0f ms" % [name, whole_ms, VoxelOverworld.rim_tiles().size(), (Time.get_ticks_usec() - t0) / 1000.0])
	maker.free()

	var wrong := _old_named_file(fld)     # what an earlier build may have left: the other form, under the name without the rim
	for way: String in ["shipped", "written", "read"]:
		if way != "shipped":
			OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
		var ow := _overworld(lv)
		if way == "written":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ow.terrain_cache_path()))
		t0 = Time.get_ticks_usec()
		ow._start_terrain_read()
		var got: Dictionary = ow.terrain_tiles()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		ow._finish_terrain_write()
		var other: Array[int] = []
		for t in truth.size():
			if not _same(truth[t], (got["out"] as Array)[t]) or spans[t] != (got["relief"] as PackedFloat32Array)[t]:
				other.append(t)
		var from := String(ow.stats["terrain_cache"])
		_ok(other.is_empty(), "%s, %s (from: %s, %.0f ms): every tile is its own ground's, other are %s" % [name, way, from, ms, str(other)])
		var of_home := fld.source_key.begins_with("ship:")
		var want := {"written": "built", "read": "user", "shipped": "shipped" if of_home else "built"}
		_ok(from == want[way] and (of_home or not name.begins_with("country")), "%s, %s: from %s, as it should be" % [name, way, from])
		_names[name] = ow.terrain_cache_path()
		_ok(ow.terrain_cache_path() != wrong, "%s: the file named without the rim is not looked at" % name)
		_firm(lv, got["out"], name + ", " + way)
		ow.free()
		OS.unset_environment("REALM_NO_SHIPPED_CACHE")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(wrong))


## The name this field's mesh had before the rim was in it, with the shipped mesh (the old valley's form) under it.
func _old_named_file(fld: VoxelTerrainField) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("terrain v%d|%s|%s\n" % [VoxelOverworld.TERRAIN_CACHE_VERSION, Engine.get_version_info().get("string", ""), fld.source_key]).to_utf8_buffer())
	ctx.update(F.script_key_bytes(VoxelOverworld.MESHER_SCRIPT))
	var p := "%s/%s%s.bin" % [F.CACHE_DIR, VoxelOverworld.TERRAIN_CACHE_PREFIX, ctx.finish().hex_encode().substr(0, 24)]
	DirAccess.make_dir_recursive_absolute(F.CACHE_DIR)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(_shipped_mesh()))
	f.close()
	return p


func _shipped_mesh() -> String:
	for n: String in DirAccess.get_files_at(Shipped.DIR):
		if n.begins_with("terrain_") and n.ends_with(".bin"):
			return Shipped.DIR.path_join(n)
	return ""


func _same(a: Array, b: Array) -> bool:
	for slot: int in VoxelOverworld.TERRAIN_SLOTS:
		var x: Variant = a[slot]
		var y: Variant = b[slot]
		if typeof(x) == TYPE_NIL or typeof(y) == TYPE_NIL:
			if (typeof(x) != TYPE_NIL and x.size() > 0) or (typeof(y) != TYPE_NIL and y.size() > 0):
				return false
		elif x != y:
			return false
	return true


## Node along the border -> the height drawn there (the tops only, no wall), for the tiles of one side.
func _drawn(out: Array, at: float, along_z: bool, from: float) -> Dictionary:
	var tops := {}
	for arrays: Array in out:
		if typeof(arrays[Mesh.ARRAY_VERTEX]) == TYPE_NIL:
			continue
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var nm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in v.size():
			if nm[i].y < 0.4 or absf((v[i].x if along_z else v[i].z) - at) > 0.001:
				continue
			var s := ((v[i].z if along_z else v[i].x) - from) * 2.0
			if absf(s - roundf(s)) < 0.001:
				var k := int(roundf(s))
				tops[k] = maxf(float(tops.get(k, -INF)), v[i].y)
	return tops


## What is drawn along the four sides against the floor under his feet (the live collision's own map).
func _firm(lv: LivingValley, out: Array, name: String) -> void:
	var fld := lv.world.landscape.voxel_field
	var body := lv.world.find_child("ValleyTerrainCollision", true, false)
	if body == null:
		_ok(false, "%s: the valley's floor is there" % name)
		return
	var map := ((body.get_node("ValleyHeightMapShape") as CollisionShape3D).shape as HeightMapShape3D).map_data
	var side_n := NODES
	var worst := 0.0
	var where := Vector2.ZERO
	var n := 0
	var steps := 0
	for side in SIDES:
		var along_z := side.x != 0
		var drawn := _drawn(out, 256.0 * float(side.x + side.y), along_z, -256.0)
		for k: int in drawn:
			if k <= 0 or k >= side_n - 1:
				continue
			var ni := (0 if side.x < 0 else side_n - 1) if along_z else k
			var nj := k if along_z else (0 if side.y < 0 else side_n - 1)
			if is_nan(fld._bend_node(ni, nj)):
				steps += 1                    # a road, a pad, a sheer wall: drawn in steps, borne on their middle
				continue
			n += 1
			var off := absf(float(drawn[k]) - map[nj * side_n + ni] * 0.5)
			if off > worst:
				worst = off
				where = Vector2(-256.0 + ni * 0.5, -256.0 + nj * 0.5)
	# With nothing round it the valley's last cells bend to nothing: they keep their steps, and a wall stands before them.
	_ok((n > 500 or lv.world.region == null) and worst <= NEAR_M, "%s: drawn and firm are one ground along the rim, %d points, most %.4f m at %s (%d points on steps are not judged)" % [name, n, worst, where, steps])


## The pages beyond, meshed as the pager does it, against the valley's own rim.
func _neighbours(lv: LivingValley, name: String) -> void:
	var region: RegionPager = lv.world.region
	var ow := _overworld(lv)
	ow._start_terrain_read()
	var out: Array = ow.terrain_tiles()["out"]
	ow.free()
	for side in SIDES:
		var pg := RegionPager.Page.new()
		pg.id = side
		region._page_task(pg)
		var f: RegionPageField = pg.field
		var theirs: Array = []
		for k in F.TILES:
			var t := (k * F.TILES + (0 if side.x > 0 else F.TILES - 1)) if side.x != 0 else (k + (0 if side.y > 0 else F.TILES * (F.TILES - 1)))
			theirs.append(M.build_tile(f, t))
		var at := 256.0 * float(side.x + side.y)
		var a := _drawn(out, at, side.x != 0, -256.0)
		var b := _drawn(theirs, at, side.x != 0, -256.0)
		var worst := 0.0
		var where := 0
		var n := 0
		for k: int in a:
			var ni := (0 if side.x < 0 else NODES - 1) if side.x != 0 else k
			var nj := k if side.x != 0 else (0 if side.y < 0 else NODES - 1)
			if not b.has(k) or is_nan(lv.world.landscape.voxel_field._bend_node(ni, nj)):
				continue
			n += 1
			if absf(float(a[k]) - float(b[k])) > worst:
				worst = absf(float(a[k]) - float(b[k]))
				where = k
		_ok(n > 50 and worst <= NEAR_M, "%s: the page beyond %s draws the same edge, %d points, most %.4f m at %.1f along it" % [name, side, n, worst, -256.0 + where * 0.5])


## The mesh as it was taken before, the shipped one whole: how far it lies off the floor, and where most.
func _bite(lv: LivingValley) -> void:
	var fld := lv.world.landscape.voxel_field
	var got: Dictionary = VoxelOverworld._terrain_file_read(_shipped_mesh(), F.TILES * F.TILES)
	var rows: Array = []
	for side in SIDES:
		var drawn := _drawn(got.get("out", []), 256.0 * float(side.x + side.y), side.x != 0, -256.0)
		for k: int in drawn:
			var ni := (0 if side.x < 0 else NODES - 1) if side.x != 0 else k
			var nj := k if side.x != 0 else (0 if side.y < 0 else NODES - 1)
			if k > 0 and k < NODES - 1 and not is_nan(fld._bend_node(ni, nj)):
				rows.append([absf(float(drawn[k]) - fld._bend_node(ni, nj)), Vector2(-256.0 + ni * 0.5, -256.0 + nj * 0.5), float(drawn[k]), fld._bend_node(ni, nj)])
	rows.sort()
	rows.reverse()
	var over := rows.filter(func(r: Array) -> bool: return float(r[0]) > 0.02).size()
	for r: Array in rows.slice(0, 5):
		print("     the shipped mesh whole: %.3f m off at %s (drawn %.3f, floor %.3f)" % [r[0], r[1], r[2], r[3]])
	_ok(not rows.is_empty() and float(rows[0][0]) > 0.02 and fld.source_key.begins_with("ship:"), "planted: the shipped mesh taken whole lies off the floor, by 2 cm and more at %d of %d points" % [over, rows.size()])
