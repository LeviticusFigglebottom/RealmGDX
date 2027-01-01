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
	_names_off(off)
	_herds_off(off)
	var on := _build(true)
	_surface_on(on)
	_names_on(on)
	_herds_on(on)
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
	var on_boards := 0                       # in the walkable hall (since 30 December, lane AU): its planks are heard, not the ground under them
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
			if vw.landscape.in_tavern(at):
				on_boards += int(s == S.WOOD and ValleyGround.surface_at(vw, at) != S.WOOD)
			elif s == ValleyGround.surface_at(vw, at):
				same_as_mat += 1
	_ok(old_soil == n, "the old lookup answered soil at all %d points of the +-24 m square (it read an empty stub volume)" % n)
	_ok(on_boards > 0 and same_as_mat + on_boards == n, "LivingValley._resolve_valley_surface is ValleyGround.surface_at at %d points and wood at the %d in the hall, all %d: %s" % [same_as_mat, on_boards, n, str(kinds)])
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
	var hw := _foot(vw, 120.0, hz + 1.0)           # in the wheel track: tufts of grass stand on the crown between the ruts
	var s_hw := ValleyGround.surface_at(vw, hw)
	_ok(is_finite(hz) and (s_hw == S.SOIL or s_hw == S.STONE),
		"the east highroad at (120, %.2f): %s (mat %d), not turf" % [hz, _sname(s_hw), vw.ground_mat_at(120.0, hz + 1.0)])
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


# ------------------------------------------------------------------ 4 district names

const BEL_NAMES := ["Belorgard Village", "Watchtower Crag & Hollowbone Barrow", "Deepwood Glade & Standing Stones",
	"Northern Pine Uplands & Quarry", "West River Bend & Watermill", "East Terraced Farmlands", "Belorgard Valley"]


func _names_off(vw: ValleyWorld) -> void:
	print("-- 4 district names, region off")
	var bad := 0
	var n := 0
	for j in 25:
		for i in 25:
			var p := Vector3(-600.0 + 50.0 * float(i) + 0.3, 3.0, -600.0 + 50.0 * float(j) + 0.7)
			n += 1
			var want := vw.landscape.get_district_at(p)
			if vw.get_district_at(p) != want or vw.get_district_at(p, "Banks of the Wendle") != want:
				bad += 1
	_ok(bad == 0, "region off: the banner is Belorgard's own answer at all %d points over +-600 m (%d differ)" % [n, bad])


func _names_on(vw: ValleyWorld) -> void:
	print("-- 4 district names, region on")
	var d := vw.region.design
	var bad := 0
	var n := 0
	for j in 21:
		for i in 21:
			var p := Vector3(-255.0 + 25.5 * float(i), 3.0, -255.0 + 25.5 * float(j))
			n += 1
			if vw.get_district_at(p) != vw.landscape.get_district_at(p) or vw.get_district_at(p, "Banks of the Wendle") != vw.landscape.get_district_at(p):
				bad += 1
	_ok(bad == 0, "region on, inside Belorgard's square: Belorgard's own names at all %d points" % n)
	var rn0: Variant = vw._region_names
	vw.get_district_at(Vector3(600.0, 0.0, 600.0))
	var rn := vw._region_names
	_ok(rn0 == null and rn != null, "the country's names are built on the first ask outside the square")
	if rn == null:
		return
	var clash: Array[String] = []
	for nm in rn.all_names():
		if nm in BEL_NAMES or nm.contains("Belorgard") or nm.contains("_") or nm.strip_edges() == "":
			clash.append(nm)
	_ok(clash.is_empty(), "none of the %d names the table can give is Belorgard's or a developer's word %s" % [rn.all_names().size(), str(clash)])
	# Off the square, never a Belorgard name, at 1600 points over the open pages.
	var bel_out := 0
	var seen := {}
	n = 0
	for j in 40:
		for i in 40:
			var x := -1270.0 + 63.5 * float(i)
			var z := -1270.0 + 63.5 * float(j)
			if maxf(absf(x), absf(z)) < 256.0:
				continue
			n += 1
			var nm := vw.get_district_at(Vector3(x, 0.0, z))
			seen[nm] = int(seen.get(nm, 0)) + 1
			if nm in BEL_NAMES or nm == "":
				bel_out += 1
	_ok(bel_out == 0, "outside the square no Belorgard name (nor none) at %d points; %d names seen" % [n, seen.size()])
	print("     names over the country: %s" % str(seen))
	# Rides.
	for ride: Array in [[Vector2.ZERO, Vector2(900.0, 0.0)], [Vector2.ZERO, Vector2(-700.0, 600.0)]]:
		_ride(vw, ride[0], ride[1])
	var t0 := Time.get_ticks_usec()
	var shown := ""
	for k in 1000:
		shown = vw.get_district_at(Vector3(300.0 + float(k) * 0.6, 0.0, 120.0), shown)
	var t1 := Time.get_ticks_usec()
	for k in 200:
		rn.name_near(300.0 + float(k) * 3.0, 120.0, "Banks of the Wendle")
	print("     cost: %.1f us a frame riding (the name held), %.1f us at an edge (nine looks)" % [float(t1 - t0) / 1000.0, float(Time.get_ticks_usec() - t1) / 200.0])
	# Hamlets: the name on the pad.
	var named := 0
	for h: Dictionary in rn.places:
		var hp: Vector2 = h["pos"]
		if vw.get_district_at(Vector3(hp.x, 0.0, hp.y)) == String(h["name"]) and String(h["name"]) != "":
			named += 1
	_ok(named == rn.places.size() and named > 0, "on each of the %d outlying hamlets' pads the banner gives its name: %s" % [rn.places.size(), str(rn.places.map(func(h: Dictionary) -> String: return String(h["name"])))])
	# The same seed gives the same names; another seed other names somewhere.
	var again := RegionNames.new()
	again.setup(d, vw.region.seed_val, [])
	var other := RegionNames.new()
	other.setup(d, vw.region.seed_val + 1, [])
	var plain := RegionNames.new()
	plain.setup(d, vw.region.seed_val, [])
	var same := 0
	var differ := 0
	n = 0
	for j in 20:
		for i in 20:
			var x := -990.0 + 104.0 * float(i)
			var z := -990.0 + 104.0 * float(j)
			if maxf(absf(x), absf(z)) < 256.0:
				continue
			n += 1
			if again.name_at(x, z) == plain.name_at(x, z):
				same += 1
			if other.name_at(x, z) != plain.name_at(x, z):
				differ += 1
	_ok(same == n and differ > 0, "same seed: the same name at all %d points; seed + 1: other names at %d of them" % [n, differ])


## Rides a straight line in 2 m steps, asking as the banner does (with the name shown now), and checks the names hold.
func _ride(vw: ValleyWorld, a: Vector2, b: Vector2) -> void:
	var steps := int(a.distance_to(b) / 2.0)
	var shown := ""
	var segs: Array = []          # [name, from m, to m]
	var raw_changes := 0
	var raw_prev := ""
	var bel_out := 0
	for k in steps + 1:
		var p := a.lerp(b, float(k) / float(steps))
		var at := float(k) * 2.0
		var nm := vw.get_district_at(Vector3(p.x, 0.0, p.y), shown)
		var raw := vw.get_district_at(Vector3(p.x, 0.0, p.y))
		if raw != raw_prev:
			raw_changes += 1
			raw_prev = raw
		if maxf(absf(p.x), absf(p.y)) >= 256.5 and (nm in BEL_NAMES):
			bel_out += 1
		if nm != shown:
			segs.append([nm, at, at, maxf(absf(p.x), absf(p.y)) >= 256.0])
			shown = nm
		(segs[segs.size() - 1] as Array)[2] = at
	var txt := ""
	var short := 0
	var flicker := 0
	for i in segs.size():
		var sg: Array = segs[i]
		txt += "%s [%d-%d m]; " % [sg[0], int(sg[1]), int(sg[2])]
		if not bool(sg[3]):
			continue                  # Belorgard's own districts, as they always were
		if i > 0 and i < segs.size() - 1 and float(sg[2]) - float(sg[1]) < 60.0:
			short += 1
		if i > 1 and String((segs[i - 2] as Array)[0]) == String(sg[0]) and float((segs[i - 1] as Array)[2]) - float((segs[i - 1] as Array)[1]) < 100.0:
			flicker += 1
	print("     ride %s -> %s: %s" % [str(a), str(b), txt])
	_ok(bel_out == 0 and short == 0 and flicker == 0,
		"ride %s -> %s: %d names; past the square none under 60 m between two others, no A-B-A within 100 m, no Belorgard name past the square (%d changes without the hold)" % [str(a), str(b), segs.size(), raw_changes])


# ------------------------------------------------------------------ 5 wildlife herds

## Integration's herds on Belorgard, seed 1, through the same 300 ticks, measured on unmodified integration 5c7e1292
## (creatures stood animals on level ground -> e35c0161a4bb0dc7; updated to dde65441bdbb1b43 on 6453f306+ after
## wildlife/region-terrain updates; to 89e8423529ea5e08 when Belorgard's ground by the falls and the barrow road was bent;
## same 116 animals and 54 bolts).
const HERDS_OFF_DIGEST := "89e8423529ea5e08"


static func _herds_digest(w: WildlifeHerds) -> String:
	var s := ""
	for a in w.animals:
		s += "%d|%s|%d|%.5f,%.5f,%.5f|%.4f;" % [a.id, a.species, a.herd, a.pos.x, a.pos.y, a.y, a.yaw]
	var th := [{"pos": Vector3(60.0, 3.0, 40.0), "gait": "sprint"}, {"pos": Vector3(-120.0, 3.0, -60.0), "gait": "walk"}]
	for k in 300:
		w.tick(1.0 / 30.0, th)
		var tgt: WildlifeHerds.Animal = w.animals[(k / 20 * 7) % w.animals.size()]
		th[0]["pos"] = Vector3(tgt.home.x + 3.0, 3.0, tgt.home.y)
	for a in w.animals:
		s += "%d|%d|%.5f,%.5f,%.5f;" % [a.id, a.state, a.pos.x, a.pos.y, a.y]
	return s.sha256_text().left(16)


func _herds_off(vw: ValleyWorld) -> void:
	print("-- 5 wildlife herds, region off")
	var w := WildlifeHerds.new()
	root.add_child(w)
	w.setup(vw, {"world_seed": 1, "visuals": false})
	var n := w.animals.size()
	var t0 := Time.get_ticks_usec()
	var th := [{"pos": Vector3(170.0, 3.0, -20.0), "gait": "walk"}]
	for k in 60:
		w.tick(1.0 / 30.0, th)
	print("     %.0f us a tick with %d animals (region off)" % [float(Time.get_ticks_usec() - t0) / 60.0, n])
	w.teardown()
	root.remove_child(w)
	w.free()
	w = WildlifeHerds.new()
	root.add_child(w)
	w.setup(vw, {"world_seed": 1, "visuals": false})
	var dg := _herds_digest(w)
	_ok(not w.streamed and n == 116 and dg == HERDS_OFF_DIGEST and w.flee_events == 54,
		"region off: the same %d animals, placed at setup, and the same 300 ticks as the base code (digest %s, %d bolts)" % [n, dg, w.flee_events])
	w.teardown()
	root.remove_child(w)
	w.free()


func _herds_on(vw: ValleyWorld) -> void:
	print("-- 5 wildlife herds, region on")
	var w := WildlifeHerds.new()
	root.add_child(w)
	w.setup(vw, {"world_seed": 1, "visuals": false})
	_ok(w.streamed and w.animals.is_empty(), "region on: nothing is placed until a player comes")
	var far_a := Vector3(620.0, 0.0, -140.0)
	var far_b := Vector3(-560.0, 0.0, 520.0)
	var th := [{"pos": far_a, "gait": "walk"}]
	var t0 := Time.get_ticks_usec()
	var ticks := 0
	for k in 150:
		w.tick(1.0 / 30.0, th)
		ticks += 1
	var per_tick := float(Time.get_ticks_usec() - t0) / float(ticks)
	var near_a := 0
	var ground_ok := 0
	var area_ok := 0
	for a: WildlifeHerds.Animal in w.animals:
		if a.pos.distance_to(Vector2(far_a.x, far_a.z)) <= WildlifeHerds.STREAM_R_M + 64.0:
			near_a += 1
		if is_equal_approx(a.y, vw.ground_y_at(a.pos.x, a.pos.y)):
			ground_ok += 1
		if vw.world_bounds.has_point(a.pos):
			area_ok += 1
	var n := w.animals.size()
	print("     at (620, -140): %d animals in %d cells; %s; %.0f us a tick over the first 5 s (placing)" % [n, w._live_cells.size(), str(w.counts), per_tick])
	_ok(n > 20 and near_a == n and ground_ok == n and area_ok == n,
		"a player at (620, -140), 364 m past Belorgard: %d animals round them, all on ValleyWorld.ground_y_at, all on open pages" % n)
	# The same cell placed again is the same herd.
	var snap := {}
	for a: WildlifeHerds.Animal in w.animals:
		snap[a.id] = [a.species, a.home]
	# A second player far off: herds round both.
	th.append({"pos": far_b, "gait": "walk"})
	for k in 150:
		w.tick(1.0 / 30.0, th)
	var near_b := 0
	for a: WildlifeHerds.Animal in w.animals:
		if a.pos.distance_to(Vector2(far_b.x, far_b.z)) <= WildlifeHerds.STREAM_R_M + 64.0:
			near_b += 1
	_ok(near_b > 10 and w.animals.size() > n, "a second player at (-560, 520): herds round both (%d by the second, %d in all)" % [near_b, w.animals.size()])
	# The first player leaves: their herds are let go, the second's stay; counts follow.
	th = [{"pos": far_b, "gait": "walk"}]
	for k in 8:
		w.tick(1.0 / 30.0, th)
	var left_a := 0
	var tally := {}
	for a: WildlifeHerds.Animal in w.animals:
		tally[a.species] = int(tally.get(a.species, 0)) + 1
		if a.pos.distance_to(Vector2(far_a.x, far_a.z)) <= 300.0:
			left_a += 1
	var counts_ok := true
	for sp: String in WildlifeHerds.SPECIES:
		counts_ok = counts_ok and int(w.counts[sp]) == int(tally.get(sp, 0))
	_ok(left_a == 0 and counts_ok, "when the first player leaves, the herds round (620, -140) are let go and the counts follow (%s)" % str(tally))
	# Coming back: the same herds, the same animals.
	th = [{"pos": far_a, "gait": "walk"}]
	for k in 150:
		w.tick(1.0 / 30.0, th)
	var same := 0
	var back := 0
	for a: WildlifeHerds.Animal in w.animals:
		if snap.has(a.id):
			back += 1
			if String(snap[a.id][0]) == a.species and (snap[a.id][1] as Vector2) == a.home:
				same += 1
	_ok(back == snap.size() and same == back, "back at (620, -140): the same %d animals where they were (%d of %d)" % [snap.size(), same, back])
	t0 = Time.get_ticks_usec()
	for k in 60:
		w.tick(1.0 / 30.0, th)
	print("     %.0f us a tick with %d animals live and nothing to place" % [float(Time.get_ticks_usec() - t0) / 60.0, w.animals.size()])
	# A sprinting player scares a deer in the country; it runs on the ground, inside the open pages.
	var deer: WildlifeHerds.Animal = null
	for a: WildlifeHerds.Animal in w.animals:
		if a.species == "deer" and a.state == WildlifeHerds.GRAZE:
			deer = a
			break
	if deer == null:
		_ok(true, "no grazing deer near (620, -140) to scare at seed 1 (nothing to check)")
	else:
		var from := Vector3(deer.pos.x + 8.0, 0.0, deer.pos.y)
		var y_ok := true
		var start := deer.pos
		for k in 90:
			w.tick(1.0 / 30.0, [{"pos": from, "gait": "sprint"}])
			if deer.species == "deer" and not is_equal_approx(deer.y, vw.ground_y_at(deer.pos.x, deer.pos.y)):
				y_ok = false
		_ok(deer.pos.distance_to(start) > 5.0 and y_ok and vw.world_bounds.has_point(deer.flee_to),
			"a sprint 8 m from a deer at (%.0f, %.0f) sends it %.1f m away, on the ground all the way" % [start.x, start.y, deer.pos.distance_to(start)])
	var bodies := 0
	for c in w.find_children("*", "PhysicsBody3D", true, false):
		bodies += 1
	_ok(bodies == 0, "the herds are no physics bodies")
	w.teardown()
	root.remove_child(w)
	w.free()
