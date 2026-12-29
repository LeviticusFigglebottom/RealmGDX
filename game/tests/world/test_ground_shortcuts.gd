extends SceneTree
## The short ways through the valley's ground and water (ValleyWorld, HorseTerrain, VoxelTerrainField, EarthLedger) answer what the
## long way answers, everywhere: over a grid of the whole home valley, on the field's own node lines, and finely round the bridge, the
## jetties and the river; on ground as made, dug and filled again.
##   GS1  the bent surface                 GS2  the ground (decks and bridge)   GS3  the water, with and without a horse's step
##   GS4  the disk a horse holds for clear is clear                             GS5  the same on dug ground, at once
##   GS7  what is underfoot (ValleyGround.surface_at), the material and the road's edge, on the ground, on a deck and under it, bare and with
##        the river frozen by a spell; PLANTED: rock told as soil is found
##   GS6  heights kept elsewhere go when the ground is dug (EarthLedger.ground_rev)
##   godot --headless --path game --script res://tests/world/test_ground_shortcuts.gd [-- --planted]

var vw: ValleyWorld
var ls: ValleyLandscapeBuilder
var vf: VoxelTerrainField
var fails := 0
var planted := false


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The surface as it was written before the short way.
func _surface(x: float, z: float) -> float:
	var u := (x - vf.x0) * VoxelTerrainField.INV_CELL
	var w := (z - vf.z0) * VoxelTerrainField.INV_CELL
	var ci := int(floor(u))
	var cj := int(floor(w))
	if ci >= 0 and cj >= 0 and ci < VoxelTerrainField.N and cj < VoxelTerrainField.N and vf.cell_bends(ci, cj):
		return vf.bend_at(u, w) * VoxelTerrainField.CELL
	return float(vf.cell_h(ci, cj)) * VoxelTerrainField.CELL


func _ground(x: float, z: float) -> float:
	if vw.earth != null:
		var e := vw.earth.ledger
		var t: int = e.tops.get(Vector2i(floori(x / EarthLedger.CELL), floori(z / EarthLedger.CELL)), EarthLedger.NONE)
		if t != EarthLedger.NONE:
			return vw.earth.changed_y(x, z)
	return ls.ground_y_at(x, z)


func _water(x: float, z: float) -> float:
	if vw.region != null:
		var reach: float = vw.region.reach_water_y(x, z)
		if reach > -INF:
			return reach
	if ls._query_river_info(x, z).x > 1.5:
		return -INF
	var bed := _surface(x, z)
	if z < -176.0:
		return 10.95 if bed < 10.9 else -INF
	return vw.water_level if bed < vw.water_level - 0.08 else -INF


func _same(a: float, b: float) -> bool:
	return a == b or absf(a - b) < 1e-4


func _points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in 341:
		for i in 341:
			out.append(Vector2(-255.0 + i * 1.5, -255.0 + j * 1.5))              # among them the lattice's own lines
	for j in 160:
		for i in 260:
			out.append(Vector2(-110.0 + i * 0.25 + 0.03, -45.0 + j * 0.25 + 0.03))   # the bridge
	for r: Dictionary in ls.site_plan.decks if ls.site_plan != null else []:
		var rect: Rect2 = (r["rect"] as Rect2).grow(1.0)
		var x := rect.position.x
		while x < rect.end.x:
			var z := rect.position.y
			while z < rect.end.y:
				out.append(Vector2(x, z))
				z += 0.2
			x += 0.2
	for k in ls.river_spline.size():
		var c: Vector2 = ls.river_spline[k]
		for a in 24:
			for d in 14:
				var p: Vector2 = c + Vector2.from_angle(a * TAU / 24.0) * (ls.river_widths[k] - 2.0 + d * 0.5)
				if absf(p.x) < 255.0 and absf(p.y) < 255.0:
					out.append(p)
	return out


func _compare(pts: PackedVector2Array, t: HorseTerrain, step: bool) -> Dictionary:
	var bad := {"surface": [], "ground": [], "stand": [], "horse": [], "water": [], "horse_water": []}
	for p: Vector2 in pts:
		if step:
			t.prepare_step(p.x, p.y, 18.0)
		var g := _ground(p.x, p.y)
		var w := _water(p.x, p.y)
		for row: Array in [["surface", vf.surface_at(p.x, p.y), _surface(p.x, p.y)], ["ground", vw.ground_y_at(p.x, p.y), g], ["stand", vw.stand_y_at(p.x, p.y), g],
				["horse", t.ground_y(p.x, p.y), g], ["water", vw.query_water_y(Vector3(p.x, 12.0, p.y)), w], ["horse_water", t.water_y(Vector3(p.x, 12.0, p.y)), w]]:
			if not _same(row[1], row[2]):
				(bad[row[0]] as Array).append([p, row[1], row[2]])
	t.finish_step()
	return bad


func _tell(id: String, what: String, bad: Dictionary, keys: Array, n: int) -> void:
	var all := []
	for k: String in keys:
		all.append_array(bad[k])
	_ok(id, all.is_empty() and n > 1000, "%s: %d of %d points differ (%s)" % [what, all.size(), n, str(all.slice(0, 3))])


func _run() -> void:
	planted = "--planted" in OS.get_cmdline_user_args()
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	vw = ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(sess, 0, {build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = true, build_nav = false})
	for _i in 4:
		await physics_frame
	ls = vw.landscape
	vf = ls.voxel_field
	print("   region %s, %d decks, earth %s" % [vw.region != null, ls.site_plan.decks.size() if ls.site_plan != null else 0, vw.earth != null])
	var t := HorseTerrain.new(vw)
	var pts := _points()
	var wet := 0
	for p: Vector2 in pts:
		wet += 1 if _water(p.x, p.y) > -INF else 0
	if planted:
		for i in vf.d_river.size():
			vf.d_river[i] += 4.0        # the field says the river is farther than it is
	var bad := _compare(pts, t, false)
	_tell("GS1", "the bent surface", bad, ["surface"], pts.size())
	_tell("GS2", "the ground, and where one stands", bad, ["ground", "stand", "horse"], pts.size())
	_tell("GS3", "the water (%d points wet)" % wet, bad, ["water", "horse_water"], wet)
	bad = _compare(pts, t, true)
	_tell("GS3", "the same within a horse's step", bad, ["horse", "horse_water"], pts.size())
	# GS4: walked in small steps, for the disk is kept from one step to the next
	var held := 0
	var no: Array = []
	for lane in 77:
		var z := -230.0 + lane * 6.0
		var x := -230.0
		while x < 230.0:
			t.prepare_step(x, z, 18.0)
			if t._step_clear_vf != null:
				held += 1
				for a in 12:
					for r: float in [6.0, 12.0, 17.9]:
						var q := Vector2(x, z) + Vector2.from_angle(a * TAU / 12.0) * r
						if _water(q.x, q.y) > -INF or not _same(_ground(q.x, q.y), vf.surface_at(q.x, q.y)):
							no.append([Vector2(x, z), q])
			x += 0.7
	t.finish_step()
	_ok("GS4", held > 2000 and no.is_empty(), "%d steps on ground held for clear, %d points in it that are not (%s)" % [held, no.size(), str(no.slice(0, 2))])
	await _underfoot(pts)
	var e := ValleyEarth.new()
	root.add_child(e)
	e.build(vw, false)
	e.set_process(false)
	e.set_physics_process(false)
	await _dug(t)
	print("GROUND SHORTCUTS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)


## What is underfoot, as it was asked before the short way.
func _foot(at: Vector3) -> int:
	var wy := -INF if vw.ice != null and vw.ice.covers(at) else _water(at.x, at.z)
	if is_finite(wy) and at.y < wy:
		return VoxelPalette.Surface.SEEP
	if vw.overworld != null and int(vw.overworld.stats.get("ice_boxes", 0)) > 0 and vw.overworld.on_ice(at):
		return VoxelPalette.Surface.GLASS
	var by := ls.sample_bridge_deck_y(at.x, at.z)
	if is_finite(by) and at.y >= by - ValleyGround.DECK_REACH_M:
		return VoxelPalette.Surface.STONE
	for d: Dictionary in ls.site_plan.decks if ls.site_plan != null else []:
		if (d["rect"] as Rect2).has_point(Vector2(at.x, at.z)) and at.y >= float(d["y"]) - ValleyGround.DECK_REACH_M:
			return VoxelPalette.Surface.WOOD
	return int(ValleyGround.MAT_SURFACE.get(vf.mat_at(at.x, at.z), VoxelPalette.Surface.SOIL))


func _foot_wrong(pts: PackedVector2Array, seen: Dictionary) -> Array:
	var bad: Array = []
	for i in range(0, pts.size(), 3):
		var p := pts[i]
		if vw.ground_mat_at(p.x, p.y) != vf.mat_at(p.x, p.y) or vw.road_edge_at(p.x, p.y) != vf.road_edge_at(p.x, p.y):
			bad.append([p, "material or road"])
		var g := _ground(p.x, p.y)
		for dy: float in [0.0, 0.5, -1.2]:
			var at := Vector3(p.x, g + dy, p.y)
			var want := _foot(at)
			seen[want] = int(seen.get(want, 0)) + 1
			if ValleyGround.surface_at(vw, at) != want:
				bad.append([at, ValleyGround.surface_at(vw, at), want])
	return bad


func _underfoot(pts: PackedVector2Array) -> void:
	var seen := {}
	var bad := _foot_wrong(pts, seen)
	var ice := RiverIce.new(null)
	for p: Vector2 in pts:
		if (floori(p.x / 6.0) + floori(p.y / 6.0)) % 2 == 0 and _water(p.x, p.y) > -INF:
			ice._top[Vector2i(floori(p.x), floori(p.y))] = _water(p.x, p.y) + 0.05
	vw.ice = ice
	var n_ice: int = ice._top.size()
	bad.append_array(_foot_wrong(pts, {}))
	for i in range(0, pts.size(), 3):
		var p := pts[i]
		var top := ice.top_at(p.x, p.y)
		if not _same(vw.stand_y_at(p.x, p.y), top if top > -INF else _ground(p.x, p.y)):
			bad.append([p, "standing on ice"])
	vw.ice = null
	_ok("GS7", bad.is_empty() and seen.size() >= 4 and n_ice > 20, "underfoot: %d told wrong; kinds met %s, %d metres frozen (%s)" % [bad.size(), seen, n_ice, str(bad.slice(0, 3))])
	var had := ValleyGround._mat_lut.duplicate()
	ValleyGround._mat_lut[VoxelTerrainField.Mat.ROCK] = VoxelPalette.Surface.SOIL
	var found := _foot_wrong(pts, {}).size()
	ValleyGround._mat_lut = had
	_ok("GS7p", found > 0, "PLANTED: rock told as soil is found (%d)" % found)


func _dug(t: HorseTerrain) -> void:
	if vw.earth == null:
		_ok("GS5", false, "the world has no earth to dig")
		return
	var e := vw.earth.ledger
	var at := Vector2(24.0, 60.0)
	while _water(at.x, at.y) > -INF:
		at.x += 5.0
	t.prepare_step(at.x + 5.0, at.y, 18.0)              # she holds this ground for clear
	var rev := EarthLedger.ground_rev
	var cells := 0
	var c0 := EarthLedger.cell_of(Vector3(at.x, 0.0, at.y))
	for i in 4:
		for j in 4:
			var top := e.top(c0.x + i, c0.z + j)
			for d in 1 + 3:
				cells += 1 if e.set_cell(Vector3i(c0.x + i, top - 1 - d, c0.z + j), 0) else 0
	var pts := PackedVector2Array()
	for i in 40:
		for j in 40:
			pts.append(at + Vector2(i - 15, j - 15) * 0.13)
	t.prepare_step(at.x + 5.0, at.y, 18.0)
	var held := t._step_clear_vf != null
	var bad: Array = []
	var low := 0
	for p: Vector2 in pts:
		var g := _ground(p.x, p.y)
		low += 1 if g < vf.surface_at(p.x, p.y) - 0.2 else 0
		if not _same(t.ground_y(p.x, p.y), g) or not _same(vw.stand_y_at(p.x, p.y), g) or not _same(vw.ground_y_at(p.x, p.y), g):
			bad.append([p, t.ground_y(p.x, p.y), g])
	_ok("GS5", low > 20 and bad.is_empty() and not held, "a pit of %d cells: %d points lower, %d told wrong, held for clear: %s (%s)" % [cells, low, bad.size(), held, str(bad.slice(0, 2))])
	_ok("GS6", EarthLedger.ground_rev > rev, "whoever keeps a height hears of it")
	t.finish_step()
