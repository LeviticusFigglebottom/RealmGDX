extends SceneTree
## B1 callers (docs/slice/b1/CALLERS.md): ValleyWorld's terrain queries by world position.
##   1 region off: every query is Belorgard's field's own answer, bit for bit, inside Belorgard and past its edge;
##   2 region on, page (1, 0) not built: the queries answer from the region's design (the plan world), without error, anywhere;
##   3 region on, page (1, 0) built: a horse is on the plan's east highroad well past Belorgard's border and off it 30 m
##     beside, where Belorgard's clamped edge said otherwise; and how far the design's answers are from the field's.
## godot --headless --path game --script res://world/region/tests/test_region_callers.gd

const OPTS := {"build_visuals": false, "build_dungeon": false, "build_nav": false}
const ROAD_MATS := [VoxelTerrainField.Mat.DIRT, VoxelTerrainField.Mat.RUT, VoxelTerrainField.Mat.VERGE,
	VoxelTerrainField.Mat.COBBLE, VoxelTerrainField.Mat.COBBLE_Z, VoxelTerrainField.Mat.KERB, VoxelTerrainField.Mat.FLAG]

const SKIN_M := 0.5                     # two of the ground's steps: no deeper water may lie under the shore's skin
var fails := 0
var checks := 0
var _off_water := {}                  # Vector2 -> [query_water_y, water_level_at, is_walkable] with the region off
const Water := preload("res://world/region/region_water.gd")
var _sheet: Array = []                 # the reach as it is drawn (_drawn), and its quads by half metre
var _quads := {}
var _builder: ValleyLandscapeBuilder


## Points over Belorgard's north-west quarter, where its upper river runs: every 1.5 m across the channel's
## neighbourhood, every 12.5 m elsewhere.
static func _water_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in 41:
		for i in 41:
			out.append(Vector2(-250.0 + 12.5 * float(i) + 0.37, -250.0 + 12.5 * float(j) + 0.11))
	for j in 70:
		for i in 28:
			out.append(Vector2(-103.0 + 1.5 * float(i) + 0.13, -255.6 + 1.5 * float(j)))
	return out


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	await _region_off()
	await _region_on()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ 1 region off

func _region_off() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	var o := OPTS.duplicate()
	o["region"] = false
	vw.build_valley(null, 0, o)
	_ok(vw.region == null and vw.landscape != null and vw.landscape.voxel_field != null, "region off: Belorgard built, no pager")
	var f := vw.landscape.voxel_field
	var ht := HorseTerrain.new(vw)
	var bad := {}
	var n := 0
	# 49 x 49 points over [-300, 300]: Belorgard and the clamped country past its edge, off the cell grid.
	for j in 49:
		for i in 49:
			var x := -300.0 + 12.5 * float(i) + 0.37
			var z := -300.0 + 12.5 * float(j) + 0.11
			n += 1
			if vw.terrain_field_at(x, z) != f:
				bad["field"] = int(bad.get("field", 0)) + 1
			if vw.terrain_y_at(x, z) != f.surface_at(x, z):
				bad["height"] = int(bad.get("height", 0)) + 1
			if vw.road_edge_at(x, z) != f.road_edge_at(x, z):
				bad["road"] = int(bad.get("road", 0)) + 1
			if vw.river_edge_at(x, z) != f.river_edge_at(x, z):
				bad["river"] = int(bad.get("river", 0)) + 1
			if vw.height_range_at(x, z, 0.5, 0.5) != f.height_range(x, z, 0.5, 0.5) \
				or vw.height_range_at(x, z, 3.0, 1.25) != f.height_range(x, z, 3.0, 1.25):
				bad["range"] = int(bad.get("range", 0)) + 1
			if vw.ground_mat_at(x, z) != f.mat_at(x, z):
				bad["mat"] = int(bad.get("mat", 0)) + 1
			if vw.water_level_at(x, z) != f.water_level:
				bad["water_level"] = int(bad.get("water_level", 0)) + 1
			if ht.on_road(x, z) != (f.road_edge_at(x, z) <= 0.0):
				bad["on_road"] = int(bad.get("on_road", 0)) + 1
	_ok(bad.is_empty(), "region off: all queries equal Belorgard's field at %d points %s" % [n, str(bad)])
	for p in _water_points():
		_off_water[p] = [vw.query_water_y(Vector3(p.x, 0.0, p.y)), vw.water_level_at(p.x, p.y), vw.is_walkable(Vector3(p.x, 0.0, p.y))]
	vw.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ 2 and 3 region on

func _region_on() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	var o := OPTS.duplicate()
	o["region"] = true
	vw.build_valley(null, 0, o)
	var rg := vw.region
	_ok(rg != null and rg.pages.has(Vector2i(1, 0)), "region on: the pager holds page (1, 0)")
	if rg == null or not rg.pages.has(Vector2i(1, 0)):
		return
	var d := rg.design
	var bel := vw.landscape.voxel_field
	var ht := HorseTerrain.new(vw)
	var pg: Variant = rg.pages[Vector2i(1, 0)]
	pg.field = null
	pg.ready = false
	# ---- 2 not built: the design answers, on the open page and on closed ones
	var bad := {}
	var n := 0
	var probe: Array[Vector2] = []
	probe.append_array(_page_points(Vector2i(1, 0), 24))
	probe.append_array(_page_points(Vector2i(0, 1), 8))
	probe.append_array(_page_points(Vector2i(-3, 2), 6))
	probe.append(Vector2(5000.0, -7000.0))
	for p: Vector2 in probe:
		n += 1
		if vw.terrain_field_at(p.x, p.y) != null:
			bad["field"] = int(bad.get("field", 0)) + 1
		if vw.terrain_y_at(p.x, p.y) != d.sample_height(p.x, p.y):
			bad["height"] = int(bad.get("height", 0)) + 1
		if vw.road_edge_at(p.x, p.y) != minf(d._query_road_info(p.x, p.y).x, 99.0):
			bad["road"] = int(bad.get("road", 0)) + 1
		if vw.river_edge_at(p.x, p.y) != minf(d._query_river_info(p.x, p.y).x, 60.0):
			bad["river"] = int(bad.get("river", 0)) + 1
		var hr := vw.height_range_at(p.x, p.y, 0.5, 0.5)
		if not (is_finite(hr.x) and is_finite(hr.y) and hr.x <= hr.y):
			bad["range"] = int(bad.get("range", 0)) + 1
		var m := vw.ground_mat_at(p.x, p.y)
		if m < 0 or m > VoxelTerrainField.Mat.WET:
			bad["mat"] = int(bad.get("mat", 0)) + 1
		if vw.water_level_at(p.x, p.y) != d.water_at(p.x, p.y):
			bad["water_level"] = int(bad.get("water_level", 0)) + 1
	_ok(bad.is_empty(), "page not built: every query answers from the design at %d points, other pages and far off included %s" % [n, str(bad)])
	# The east highroad of the plan, from Belorgard's east gate out to the valley's edge (RegionDesign.highroad_from).
	var east: PackedVector2Array = d.highroad_from("gate_east")
	_ok(east.size() > 10, "the plan has an east highroad from the gate (%d points)" % east.size())
	var mid := Vector2.ZERO
	for p: Vector2 in east:
		if absf(p.x - 600.0) < absf(mid.x - 600.0):
			mid = p
	_ok(ht.on_road(mid.x, mid.y), "page not built: a horse on the highroad at (%.0f, %.0f) is on the road (design)" % [mid.x, mid.y])
	# The answer inside Belorgard never depends on the page.
	var inside_same := true
	for p: Vector2 in _page_points(Vector2i(0, 0), 16):
		if vw.terrain_field_at(p.x, p.y) != bel or vw.road_edge_at(p.x, p.y) != bel.road_edge_at(p.x, p.y) \
			or vw.terrain_y_at(p.x, p.y) != bel.surface_at(p.x, p.y):
			inside_same = false
	_ok(inside_same, "inside Belorgard the queries are Belorgard's field's own with the region on")
	_reach_water(vw, rg, bel)
	# ---- 3 the page built (as the pager builds it, handed to the pager as its finished field)
	var page := RegionPageField.new()
	page.setup_page(d, Vector2i(1, 0), rg.seed_val, rg.use_native)
	page.border[Vector2i(-1, 0)] = RegionPager._strip_of(bel, Vector2i(1, 0))
	var t := Time.get_ticks_msec()
	page.build_page()
	print("     page (1, 0) built in %d ms, native %s" % [Time.get_ticks_msec() - t, page.native != null])
	pg.field = page
	pg.ready = true
	_ok(vw.terrain_field_at(430.0, 10.0) == page and rg.page_field(430.0, 10.0) == page, "page built: its field answers on it")
	var near := Vector2.ZERO
	var nidx := 0
	var poly: PackedVector2Array = east
	for k in poly.size():
		if absf(poly[k].x - 430.0) < absf(near.x - 430.0):
			near = poly[k]
			nidx = k
	var dir := (poly[mini(nidx + 1, poly.size() - 1)] - poly[maxi(nidx - 1, 0)]).normalized()
	var side := Vector2(-dir.y, dir.x)
	if side.y < 0.0:
		side = -side                                     # toward +z, away from the wood lane that leaves at x = 430
	var beside := near + side * 30.0
	var old_near := bel.road_edge_at(near.x, near.y) <= 0.0
	_ok(near.x - 256.0 > 100.0 and ht.on_road(near.x, near.y),
		"on the east highroad at (%.1f, %.1f), %.0f m past the border: on the road (Belorgard's clamped edge said %s)" % [near.x, near.y, near.x - 256.0, old_near])
	_ok(not old_near, "... where the old reading of Belorgard's clamped edge missed the road")
	_ok(not ht.on_road(beside.x, beside.y), "30 m beside it at (%.1f, %.1f): off the road (edge %.1f m)" % [beside.x, beside.y, vw.road_edge_at(beside.x, beside.y)])
	_ok(ht.on_road(mid.x, mid.y) and not ht.on_road(mid.x, mid.y + 30.0), "at (%.0f, %.0f) on it, 30 m along +z off it" % [mid.x, mid.y])
	# Off the road, where Belorgard's clamped edge (its own highroad at x 254, z -18) says road.
	var ghost := Vector2(400.0, -18.0)
	_ok(bel.road_edge_at(ghost.x, ghost.y) <= 0.0 and not ht.on_road(ghost.x, ghost.y),
		"at (400, -18), 144 m past the border, the clamped edge said road; now off it (edge %.1f m)" % vw.road_edge_at(ghost.x, ghost.y))
	# Field and query agree exactly on the built page.
	bad = {}
	for p: Vector2 in _page_points(Vector2i(1, 0), 24):
		if vw.road_edge_at(p.x, p.y) != page.road_edge_at(p.x, p.y) or vw.terrain_y_at(p.x, p.y) != page.surface_at(p.x, p.y) \
			or vw.river_edge_at(p.x, p.y) != page.river_edge_at(p.x, p.y) or vw.ground_mat_at(p.x, p.y) != page.mat_at(p.x, p.y) \
			or vw.height_range_at(p.x, p.y, 0.5, 0.5) != page.height_range(p.x, p.y, 0.5, 0.5) or vw.water_level_at(p.x, p.y) != page.water_at(p.x, p.y):
			bad["any"] = int(bad.get("any", 0)) + 1
	_ok(bad.is_empty(), "page built: every query is the page field's own %s" % str(bad))
	_measure(page, d)
	vw.queue_free()
	await process_frame


## n x n points over a page, off the cell grid.
static func _page_points(p: Vector2i, n: int) -> Array[Vector2]:
	var r := RegionGrid.page_rect(p)
	var out: Array[Vector2] = []
	for j in n:
		for i in n:
			out.append(r.position + Vector2((float(i) + 0.43) * r.size.x / float(n), (float(j) + 0.61) * r.size.y / float(n)))
	return out


## How far the design's answers (a page not built) are from the field's (built), over 4096 points of page (1, 0).
## (Walkability is not compared within 2 m of Belorgard's border: there it reads the neighbour page's ground
## through the border strip, region on, whatever the reach does.)
## The river's surface over a point of that channel, read off the very triangles that are drawn there (Water.reach), or -1000.
func _drawn(d: RegionDesign, bel: VoxelTerrainField, x: float, z: float) -> float:
	if _sheet.is_empty():
		_sheet = Water.reach(d, bel, WaterFlow.belorgard(_builder))
		var pts: PackedVector3Array = _sheet[Mesh.ARRAY_VERTEX]
		var up: PackedVector3Array = _sheet[Mesh.ARRAY_NORMAL]
		var col: PackedColorArray = _sheet[Mesh.ARRAY_COLOR]
		for q in range(0, pts.size(), 4):
			if col[q].a >= 0.5 and up[q].y > 0.5:          # water, no upright and no wet shore
				for i in roundi((pts[q + 1].x - pts[q].x) * 2.0):
					_quads[Vector2i(roundi(pts[q].x * 2.0) + i, roundi(pts[q].z * 2.0))] = q
	var at := Vector2i(int(floor(x * 2.0)), int(floor(z * 2.0)))
	if not _quads.has(at):
		return -1000.0
	var v: PackedVector3Array = _sheet[Mesh.ARRAY_VERTEX]
	var k: int = _quads[at]
	var u := (x - v[k].x) / (v[k + 1].x - v[k].x)
	var w := (z - v[k].z) / (v[k + 2].z - v[k].z)
	if u > w:
		return v[k].y + (v[k + 1].y - v[k].y) * u + (v[k + 2].y - v[k + 1].y) * w
	return v[k].y + (v[k + 2].y - v[k + 3].y) * u + (v[k + 3].y - v[k].y) * w


## Two millimetres: the mesh is stored in 32 bits, the answer in 64.
static func _off(told: float, drawn: float) -> bool:
	return absf(told - drawn) > 0.002


## Water that is drawn is water to the game: down Belorgard's upper channel every water query answers the surface
## the reach's mesh draws, and away from it Belorgard's answers are what they are with the region off.
func _reach_water(vw: ValleyWorld, rg: RegionPager, bel: VoxelTerrainField) -> void:
	var d := rg.design
	_builder = vw.landscape
	if d.bel_reach.is_empty():
		_ok(true, "Belorgard has no dry upper reach at this seed")
		return
	var sx: PackedFloat64Array = d.bel_reach["x"]
	var sz: PackedFloat64Array = d.bel_reach["z"]
	var lv: PackedFloat64Array = d.bel_reach["level"]
	var bad := 0
	var shown: Array[String] = []
	for k in 10:
		var st := int(float(k) * float(sx.size() - 1) / 9.0)
		var x := sx[st]
		var z := sz[st]
		var drawn := _drawn(d, bel, x, z)
		var q := vw.query_water_y(Vector3(x, 0.0, z))
		if _off(q, drawn) or drawn < lv[st] - 0.16 or vw.water_level_at(x, z) != lv[st] or rg.reach_water_y(x, z) != q:
			bad += 1
		shown.append("%.2f" % q)
	_ok(bad == 0, "down Belorgard's upper channel query_water_y is the drawn surface at 10 stations from the border to the lip (%d differ): %s" % [bad, ", ".join(shown)])
	# What the game does with water reads it there too: the session's swimmer (wading, swimming, breath; the HUD and the
	# fire that a wet body puts out read its in_water), footfalls and splashes (ValleyGround: water under the foot) and
	# the horse (HorseTerrain asks query_water_y). A foot on the bed at each station: wet, and the swimmer's surface
	# is the drawn one.
	var swim := SwimController.new(vw.query_water_y)
	var dry_feet := 0
	for k in 10:
		var st := int(float(k) * float(sx.size() - 1) / 9.0)
		var foot := Vector3(sx[st], vw.terrain_y_at(sx[st], sz[st]) + 0.02, sz[st])
		var drawn := _drawn(d, bel, foot.x, foot.z)
		if _off(swim.query_water_y(foot), drawn) or ValleyGround.surface_at(vw, foot) != VoxelPalette.Surface.SEEP or foot.y >= drawn:
			dry_feet += 1
	_ok(dry_feet == 0, "a foot on the bed of Belorgard's upper channel is in water to the swimmer, to footfalls and splashes (%d of 10 stations dry)" % dry_feet)
	# Everywhere else in that quarter of Belorgard: as with the region off. In the reach: the drawn surface.
	var changed := 0
	var wet := 0
	var wrong := 0
	var deep := 0
	var worst := 0.0
	var under := 0                         # the ground lies under the river there and the shore's soft skin over it: no sheet is drawn (WaterSurface.mesh, `drowned`)
	var under_wrong := 0
	var under_deep := 0.0
	var sunk := 0
	var beside := 0                        # planted: the level at the point itself instead of the sheet between its corners
	for p: Vector2 in _off_water:
		var was: Array = _off_water[p]
		var drawn := _drawn(d, bel, p.x, p.y)
		var q := vw.query_water_y(Vector3(p.x, 0.0, p.y))
		var walk := vw.is_walkable(Vector3(p.x, 0.0, p.y))
		if drawn > -999.0:
			wet += 1
			worst = maxf(worst, absf(q - drawn))
			wrong += int(_off(q, drawn))
			beside += int(_off(d.river_fall(p.x, p.y, d.bel_reach_level(p.x, p.y)), drawn))
			if bool(was[2]) and not walk:
				deep += 1
		elif Water.reach_top(d, bel, int(floor((p.x - bel.x0) * 2.0)), int(floor((p.y - bel.z0) * 2.0))) > -999.0:
			# Its answer is the river's surface as everywhere in the country (RegionPager.water_y: water is where the ground lies under it).
			under += 1
			var over_bed := q - vw.terrain_y_at(p.x, p.y)
			under_deep = maxf(under_deep, over_bed)
			if _off(q, Water.drawn(d, p.x, p.y, Water.reach_top(d, bel, int(floor((p.x - bel.x0) * 2.0)), int(floor((p.y - bel.z0) * 2.0))))) or walk != bool(was[2]):
				under_wrong += 1
			if over_bed > SKIN_M:
				sunk += 1
				print("     under the shore's skin at %s: water %.2f, %.2f m over the bed, walkable %s (was %s)" % [p, q, over_bed, walk, was[2]])
		elif q != float(was[0]) or (walk != bool(was[2]) and maxf(absf(p.x), absf(p.y)) < 254.0) or (d.bel_reach_level(p.x, p.y) < -999.0 and vw.water_level_at(p.x, p.y) != float(was[1])):
			changed += 1
			print("     changed at %s: water %s (was %s), level %s (was %s), walkable %s (was %s)" % [p, q, was[0], vw.water_level_at(p.x, p.y), was[1], walk, was[2]])
	_ok(changed == 0 and wrong == 0 and wet > 100, "at %d points of Belorgard's north-west quarter: %d lie in the reach's water and answer its surface (%d wrong; %d of them too deep to walk now), the other %d answer as with the region off (%d changed)" % [_off_water.size(), wet, wrong, deep, _off_water.size() - wet - under, changed])
	_ok(under_wrong == 0 and under * 5 < wet * 2, "%d points lie under the shore's skin beside it: %d of them answer another surface or are no longer walked on" % [under, under_wrong])
	# OPEN, not judged here: the skin lies smooth over a bed in steps, and a man stands in it to the knee where a step falls away under it. The
	# cure is the skin's own (WaterSurface.mesh), for every shore.
	print("     OPEN: %d of them have more than %.2f m of water under that skin, the deepest %.2f m" % [sunk, SKIN_M, under_deep])
	_ok(beside > 0, "planted, the level at the point itself: %d of %d are seen to be off the sheet (the game's own answer is off by %.3f m at most)" % [beside, wet, worst])


func _measure(page: RegionPageField, d: RegionDesign) -> void:
	var dh := PackedFloat32Array()
	var droad_near := PackedFloat32Array()
	var driver_near := PackedFloat32Array()
	var droad_max := 0.0
	var road_flip := 0
	var road_n := 0
	var mat_same := 0
	var road_class_same := 0
	var span := PackedFloat32Array()
	var pts := _page_points(Vector2i(1, 0), 64)
	for p in pts:
		var fh := page.height_at(p.x, p.y)
		var gh := d.sample_height(p.x, p.y)
		dh.append(absf(fh - gh))
		var fr := page.road_edge_at(p.x, p.y)
		var gr := minf(d._query_road_info(p.x, p.y).x, 99.0)
		droad_max = maxf(droad_max, absf(fr - gr))
		if minf(fr, gr) < 10.0:
			droad_near.append(absf(fr - gr))
		if (fr <= 0.0) != (gr <= 0.0):
			road_flip += 1
		if fr <= 0.0 or gr <= 0.0:
			road_n += 1
		var fv := page.river_edge_at(p.x, p.y)
		var gv := minf(d._query_river_info(p.x, p.y).x, 60.0)
		if minf(fv, gv) < 20.0:
			driver_near.append(absf(fv - gv))
		var fm := page.mat_at(p.x, p.y)
		var gm := VoxelTerrainField.Mat.GRAVEL if gv <= 0.5 else (VoxelTerrainField.Mat.DIRT if gr < 0.0 else VoxelTerrainField.Mat.MEADOW)
		if fm == gm:
			mat_same += 1
		if (fm in ROAD_MATS) == (gm == VoxelTerrainField.Mat.DIRT):
			road_class_same += 1
		var hr := page.height_range(p.x, p.y, 0.5, 0.5)
		span.append(hr.y - hr.x)
	print("     design vs field on page (1, 0), %d points:" % pts.size())
	print("       height  |field - design|: %s" % _stats(dh))
	print("       road edge, either within 10 m (%d pts): %s; max anywhere %.3f m; on-road answers differ at %d of %d road points" % [droad_near.size(), _stats(droad_near), droad_max, road_flip, road_n])
	print("       water edge, either within 20 m (%d pts): %s" % [driver_near.size(), _stats(driver_near)])
	print("       material: same id %.1f%%, same road / not-road class %.1f%%" % [100.0 * mat_same / pts.size(), 100.0 * road_class_same / pts.size()])
	print("       field height span under 1 m x 1 m: %s" % _stats(span))
	_ok(road_flip <= road_n / 10 + 2, "design and field agree on 'on the road' at all but %d of %d road points" % [road_flip, road_n])


static func _stats(a: PackedFloat32Array) -> String:
	if a.is_empty():
		return "none"
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += v
	return "mean %.3f, median %.3f, p95 %.3f, p99 %.3f, max %.3f m" % [sum / s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[s.size() - 1]]
