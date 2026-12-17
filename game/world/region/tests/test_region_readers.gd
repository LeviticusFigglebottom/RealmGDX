extends SceneTree
## B1 readers (docs/slice/b1/READERS.md): the last readers of Belorgard-only data, now by world position.
##   1 footstep surface: the ground's material under the foot, decks and water, inside Belorgard, past +-24 m, on a
##     region page built and not built;
##   2 the legacy ground table: nothing in the game reads it;
##   4 district names: Belorgard's inside its square, the region plan's outside, stable along rides, seeded;
##   5 wildlife herds: by world position anywhere with the region on, unchanged with it off.
## godot --headless --path game --script res://world/region/tests/test_region_readers.gd

const OPTS := {"build_visuals": false, "build_dungeon": false, "build_nav": false}
const S := VoxelPalette.Surface

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	create_timer(1100.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1100 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	var off := _build(false)
	_surface_off(off)
	_table_off(off)
	var on := _build(true)
	_surface_on(on)
	_free(on)
	_free(off)
	await process_frame
	await process_frame
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _build(region: bool) -> ValleyWorld:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	var o := OPTS.duplicate()
	o["region"] = region
	vw.build_valley(null, 0, o)
	return vw


func _free(vw: ValleyWorld) -> void:
	if vw != null and is_instance_valid(vw):
		vw.get_parent().remove_child(vw)
		vw.free()


static func _sname(s: int) -> String:
	return String(S.keys()[s]) if s >= 0 and s < S.size() else str(s)


## The footstep lookup as it was: the legacy stub volume (16 voxels a side) read through the 768 x 768 frame.
static func _old_surface(vw: ValleyWorld, at: Vector3) -> int:
	var vp := vw.vox(at)
	var vx := clampi(floori(vp.x), 0, ValleyWorld.NX - 1)
	var vz := clampi(floori(vp.z), 0, ValleyWorld.NZ - 1)
	var vy := clampi(floori(vp.y) - 1, 0, ValleyWorld.NY - 1)
	var vid := vw.volume.get_voxel(vx, vy, vz)
	if vid == 0 and vy > 0:
		vid = vw.volume.get_voxel(vx, vy - 1, vz)
	if vid > 0 and vid < vw.pal._entries.size():
		var entry: Array = vw.pal._entries[vid]
		if entry.size() > 3:
			return int(entry[3])
	return S.SOIL


## A foot standing on the ground at (x, z).
static func _foot(vw: ValleyWorld, x: float, z: float) -> Vector3:
	return Vector3(x, vw.ground_y_at(x, z) + 0.05, z)


## The first point on a road bed (edge <= -0.5 m) along z at x, searching outward from z0.
static func _road_z(vw: ValleyWorld, x: float, z0: float, reach: float) -> float:
	for k in int(reach * 4.0):
		for sgn: float in [1.0, -1.0]:
			var z := z0 + sgn * float(k) * 0.25
			if vw.road_edge_at(x, z) <= -0.5:
				return z
	return INF


# ------------------------------------------------------------------ 1 footstep surface

func _surface_off(vw: ValleyWorld) -> void:
	print("-- 1 footstep surface, region off")
	var lv := LivingValley.new()
	lv.world = vw
	# Inside the old +-24 m square: the old lookup read a 16-voxel stub volume and answered soil everywhere.
	var old_soil := 0
	var n := 0
	var same_as_mat := 0
	var kinds := {}
	for j in 13:
		for i in 13:
			var x := -24.0 + 4.0 * float(i) + 0.3
			var z := -24.0 + 4.0 * float(j) + 0.2
			var at := _foot(vw, x, z)
			n += 1
			if _old_surface(vw, at) == S.SOIL:
				old_soil += 1
			var s := int(lv._resolve_valley_surface(null, at))
			kinds[_sname(s)] = int(kinds.get(_sname(s), 0)) + 1
			if s == ValleyGround.surface_at(vw, at):
				same_as_mat += 1
	_ok(old_soil == n, "the old lookup answered soil at all %d points of the +-24 m square (it read an empty stub volume)" % n)
	_ok(same_as_mat == n, "LivingValley._resolve_valley_surface is ValleyGround.surface_at at all %d points: %s" % [n, str(kinds)])
	# Known places inside +-24 m.
	var sq := _foot(vw, 0.3, -10.5)
	var green := _foot(vw, 6.0, 8.0)
	print("     market board (0.3, -10.5): mat %d -> %s; green (6, 8): mat %d -> %s" % [vw.ground_mat_at(sq.x, sq.z),
		_sname(ValleyGround.surface_at(vw, sq)), vw.ground_mat_at(green.x, green.z), _sname(ValleyGround.surface_at(vw, green))])
	_ok(ValleyGround.surface_at(vw, sq) == ValleyGround.MAT_SURFACE[vw.ground_mat_at(sq.x, sq.z)]
		and ValleyGround.surface_at(vw, green) == ValleyGround.MAT_SURFACE[vw.ground_mat_at(green.x, green.z)],
		"inside +-24 m the surface is the ground's own material")
	# Past +-24 m the old lookup read the edge column (of an empty volume); now the ground where the foot is.
	var hz := _road_z(vw, 120.0, -18.0, 30.0)
	var hw := _foot(vw, 120.0, hz)
	var s_hw := ValleyGround.surface_at(vw, hw)
	_ok(is_finite(hz) and (s_hw == S.SOIL or s_hw == S.STONE),
		"the east highroad at (120, %.2f): %s (mat %d), not turf" % [hz, _sname(s_hw), vw.ground_mat_at(120.0, hz)])
	var meadow := _foot(vw, 200.0, 150.0)
	var s_m := ValleyGround.surface_at(vw, meadow)
	_ok(s_m == S.GRASS, "meadow at (200, 150): %s (mat %d)" % [_sname(s_m), vw.ground_mat_at(200.0, 150.0)])
	# River shallows: a foot on the bed under the water's surface splashes.
	var wade := Vector3.INF
	var poly := vw.get_river_spline()
	for k in poly.size():
		var c := poly[k]
		if absf(c.x) > 200.0 or absf(c.y) > 170.0:
			continue
		for step in 40:
			var p := c + Vector2(float(step) * 0.5, 0.0)
			var wy := vw.query_water_y(Vector3(p.x, 0.0, p.y))
			var gy := vw.ground_y_at(p.x, p.y)
			if is_finite(wy) and gy < wy - 0.1 and gy > wy - 0.6:
				wade = Vector3(p.x, gy + 0.05, p.y)
				break
		if wade != Vector3.INF:
			break
	_ok(wade != Vector3.INF and ValleyGround.surface_at(vw, wade) == S.SEEP,
		"river shallows at %s: %s" % [str(wade), _sname(ValleyGround.surface_at(vw, wade)) if wade != Vector3.INF else "none found"])
	if wade != Vector3.INF:
		var dry := Vector3(wade.x, vw.query_water_y(wade) + 0.3, wade.z)
		_ok(ValleyGround.surface_at(vw, dry) != S.SEEP, "a foot 0.3 m above the same water does not splash")
	# The stone bridge and the jetty's planks.
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	var deck := Vector3(bc.x, vw.landscape.sample_bridge_deck_y(bc.x, bc.y) + 0.05, bc.y)
	_ok(ValleyGround.surface_at(vw, deck) == S.STONE, "on the three-arch bridge at (%.1f, %.2f, %.1f): stone" % [deck.x, deck.y, deck.z])
	var jd: Dictionary = vw.landscape.site_plan.decks[0]
	var jc := (jd["rect"] as Rect2).get_center()
	var jetty := Vector3(jc.x, float(jd["y"]) + 0.05, jc.y)
	_ok(ValleyGround.surface_at(vw, jetty) == S.WOOD, "on the jetty at (%.1f, %.2f, %.1f): wood" % [jetty.x, jetty.y, jetty.z])
	# The horse hears the same ground.
	var vm := ValleyMounts.new()
	vm.host = lv
	_ok(vm.ground_kind(hw - Vector3(0.0, 0.05, 0.0), true) in [&"dirt", &"stone"] and vm.ground_kind(meadow - Vector3(0.0, 0.05, 0.0)) == &"turf",
		"a hoof on the highroad is dirt or stone, on the meadow turf")
	vm.free()
	lv.free()


func _surface_on(vw: ValleyWorld) -> void:
	print("-- 1 footstep surface, region on")
	var rg := vw.region
	_ok(rg != null and rg.pages.has(Vector2i(1, 0)), "region on: the pager holds page (1, 0)")
	if rg == null or not rg.pages.has(Vector2i(1, 0)):
		return
	var d := rg.design
	var pg: Variant = rg.pages[Vector2i(1, 0)]
	pg.field = null
	pg.ready = false
	var on_road := _highroad_point(d, Vector2(560.0, 0.0), Rect2(300.0, -220.0, 430.0, 440.0))
	_ok(on_road != Vector2.INF, "a region highroad crosses page (1, 0) near (%.0f, %.0f)" % [on_road.x, on_road.y])
	if on_road == Vector2.INF:
		return
	var meadow := Vector2(on_road.x, on_road.y + 40.0)
	if vw.road_edge_at(meadow.x, meadow.y) < 15.0 or vw.river_edge_at(meadow.x, meadow.y) < 5.0:
		meadow = Vector2(on_road.x, on_road.y - 40.0)
	# Page not built: the design's coarse material.
	var s_r := ValleyGround.surface_at(vw, _foot(vw, on_road.x, on_road.y))
	var s_m := ValleyGround.surface_at(vw, _foot(vw, meadow.x, meadow.y))
	_ok(s_r == S.SOIL and s_m == S.GRASS, "page not built: the highroad at (%.0f, %.0f) is %s, 40 m off it %s" % [on_road.x, on_road.y, _sname(s_r), _sname(s_m)])
	# Page built: the field's material.
	var page := RegionPageField.new()
	page.setup_page(d, Vector2i(1, 0), rg.seed_val, rg.use_native)
	page.border[Vector2i(-1, 0)] = RegionPager._strip_of(vw.landscape.voxel_field, Vector2i(1, 0))
	page.build_page()
	pg.field = page
	pg.ready = true
	var bad := 0
	var n := 0
	for j in 16:
		for i in 16:
			var x := 256.0 + 32.0 * float(i) + 0.37
			var z := -256.0 + 32.0 * float(j) + 0.61
			var at := _foot(vw, x, z)
			if is_finite(vw.query_water_y(at)) and at.y < vw.query_water_y(at):
				continue
			if is_finite(d.deck_y_at(x, z)):
				continue
			n += 1
			if ValleyGround.surface_at(vw, at) != int(ValleyGround.MAT_SURFACE[page.mat_at(x, z)]):
				bad += 1
	_ok(n > 200 and bad == 0, "page built: the surface is the page field's material at all %d dry points (%d differ)" % [n, bad])
	# Across the highroad's bed, every 0.25 m: ruts and a grassy crown between them.
	var across := {}
	var hard := 0
	var bed := 0
	for k in 81:
		var q := Vector2(on_road.x, on_road.y - 10.0 + 0.25 * float(k))
		if vw.road_edge_at(q.x, q.y) > 0.0:
			continue
		bed += 1
		var sq := ValleyGround.surface_at(vw, _foot(vw, q.x, q.y))
		across[_sname(sq)] = int(across.get(_sname(sq), 0)) + 1
		if sq == S.SOIL or sq == S.STONE:
			hard += 1
	s_m = ValleyGround.surface_at(vw, _foot(vw, meadow.x, meadow.y))
	_ok(bed > 0 and hard * 2 >= bed and s_m == S.GRASS,
		"page built: across the highroad's bed at x %.0f %s, %d m off it %s (mat %d)" % [on_road.x, str(across), int(absf(meadow.y - on_road.y)), _sname(s_m), page.mat_at(meadow.x, meadow.y)])
	# A region bridge's planks, wherever the plan put one.
	if d.bridges.is_empty():
		_ok(true, "the plan has no region bridge to stand on (nothing to check)")
	else:
		var bg: Dictionary = d.bridges[0]
		var bp: Vector2 = bg["pos"]
		_ok(ValleyGround.surface_at(vw, Vector3(bp.x, float(bg["deck_y"]) + 0.05, bp.y)) == S.WOOD,
			"on the region bridge at (%.0f, %.0f): wood" % [bp.x, bp.y])


## The point of a region highroad (kind 1) nearest `near` inside `inside`; Vector2.INF when none is there.
static func _highroad_point(d: RegionDesign, near: Vector2, inside: Rect2) -> Vector2:
	var best := Vector2.INF
	for id: String in d.road_ids:
		if int(d.road_kinds.get(id, 0)) != 1:
			continue
		for p: Vector2 in (d.road_splines[id] as PackedVector2Array):
			if inside.has_point(p) and (best == Vector2.INF or p.distance_to(near) < best.distance_to(near)):
				best = p
	return best


# ------------------------------------------------------------------ 2 and 3 the legacy ground table

func _table_off(vw: ValleyWorld) -> void:
	print("-- 2 legacy anchors and the 768 ground table, region off")
	var moved: Array = [["hearth (SWIM_HEARTH_VOX)", ValleyWorld.SWIM_HEARTH_VOX], ["sweep: caravan_road", Vector3i(484, ValleyWorld.GROUND_Y + 1, 384)],
		["sweep: east_lane_south", Vector3i(484, ValleyWorld.GROUND_Y + 1, 664)]]
	var all_on := true
	for m: Array in moved:
		var v: Vector3i = m[1]
		var before := vw.world_pos(Vector3(v))
		var after := ValleyGround.on_ground(vw, v)
		print("     %s: before (%.3f, %.4f, %.3f), after (%.3f, %.4f, %.3f), %+.4f m" % [m[0], before.x, before.y, before.z, after.x, after.y, after.z, after.y - before.y])
		all_on = all_on and after.x == before.x and after.z == before.z and after.y == vw.ground_y_at(after.x, after.z)
	_ok(all_on, "the hearth and the sweep's two lane waypoints stand on ValleyWorld.ground_y_at, same x and z")
	# Nothing in the game (tests and tools aside) reads the table.
	var re := RegEx.create_from_string("(\\b(world|_world|vw|w|valley_world|host\\.world)\\.ground\\b(?!\\s*[_(])|_rebuild_ground_table|\\bsample_terrain_y\\b)")
	var hits: Array[String] = []
	_scan("res://", re, hits)
	var readers: Array[String] = []
	for h in hits:
		if not (h.begins_with("res://scenes/valley/valley_world.gd") or h.contains("sample_terrain_y")):
			readers.append(h)
	print("     sources naming the table or sample_terrain_y (tests and tools left out): %d" % hits.size())
	for h in hits:
		print("       " + h)
	_ok(readers.is_empty(), "no game script reads ValleyWorld.ground but valley_world.gd's own fill %s" % str(readers))


static func _scan(dir: String, re: RegEx, out: Array[String]) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for d in da.get_directories():
		if d.begins_with(".") or d == "tests" or d == "tools" or d == "addons":
			continue
		_scan(dir.path_join(d), re, out)
	for f in da.get_files():
		if not f.ends_with(".gd"):
			continue
		var path := dir.path_join(f)
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var ln := lines[i].strip_edges()
			if ln.begins_with("#"):
				continue
			if re.search(lines[i]) != null:
				out.append("%s:%d: %s" % [path, i + 1, lines[i].strip_edges().left(90)])
