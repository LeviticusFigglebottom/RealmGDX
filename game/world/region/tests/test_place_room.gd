extends SceneTree
## The room each body gets at its place (PlaceGround; docs/slice/region/PLACES_GROUND.md), over all 88 kinds and 40 countries:
##   the ground is as wide as its body's own row asks (data/surfacing/bodies, else data/world/place_ground.json);
##   a level floor has no slope through its walls, and nothing of the 88 stands on another, a town, a road or in water;
##   no trunk stands in it or in the way to its front, with the very call that scatters the wide country's trees;
##   its front is walked up to: dry, and no step a man cannot take;
##   each check catches a planted fault.
## Half the countries ask their own lands' kinds, the other half are asked for each kind in turn, so that rare ones are met.
## SEEDS=1,2 asks other countries; SCATTER=n: so many of each kind are looked at with their trees (3).
##
## Run: godot --headless --path game --script res://world/region/tests/test_place_room.gd

const D := preload("res://world/region/region_design.gd")
const Poi := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")
const Ground := preload("res://world/region/tests/test_place_ground.gd")
const STEP_UP := 0.62                  # over half a metre: steeper than the hero climbs
const CLIMATES := ["", "frozen", "hot", ""]

var _bad := 0
var vw: ValleyWorld


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_bad += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _run() -> void:
	vw = ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var seeds: Array = Array(OS.get_environment("SEEDS").split(",", false)).map(func(x: String) -> int: return int(x)) if OS.get_environment("SEEDS") != "" else range(1, 41)
	var want := int(OS.get_environment("SCATTER")) if OS.get_environment("SCATTER") != "" else 3
	var all: Array = WildPlaces.registry_ids()
	all.sort()
	var met := {}
	var treed := {}
	var faults: Array[String] = []
	var trunks := 0
	var n := 0
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var first: RegionDesign = null
	var t0 := Time.get_ticks_msec()
	for q in seeds.size():
		var sv: int = seeds[q]
		var cl: String = CLIMATES[(sv + sv / 4) % 4]
		WildCountry.only = [] if q % 2 == 0 else _least(all, met, 24)
		var d := D.new()
		d.setup(bel, sv, D.make_plan(sv, [], 0, {} if cl == "" else {"world.climate": cl}), true)
		if first == null:
			first = d
		for row: Dictionary in d.places:
			var g: Dictionary = row.get("ground", {})
			if g.is_empty():
				continue
			n += 1
			var kind := String(g["kind"])
			met[kind] = int(met.get(kind, 0)) + 1
			for f: String in room_faults(d, g):
				faults.append("seed %d %s: %s" % [sv, cl, f])
			if int(treed.get(kind, 0)) < want and (g["parts"] as Array).is_empty():
				treed[kind] = int(treed.get(kind, 0)) + 1
				var got := _trunks(d, g)
				trunks += int(got[1])
				for f2: String in got[0]:
					faults.append("seed %d %s: %s" % [sv, cl, f2])
	WildCountry.only = []
	for f3: String in faults.slice(0, 60):
		print("         ", f3)
	var never := all.filter(func(k: String) -> bool: return not met.has(k))
	print("       %d places of %d kinds in %d countries, %.0f s; trees looked at round %d of them; never met: %s" % [n, met.size(), seeds.size(), (Time.get_ticks_msec() - t0) / 1000.0,
			treed.values().reduce(func(a: int, b: int) -> int: return a + b, 0), never])
	_ok(faults.is_empty(), "no slope through a wall, no trunk inside, the way to the door open: %d faults" % faults.size())
	_ok(trunks > 200, "%d trunks stand within 24 m round them" % trunks)
	_ok(seeds.size() < 40 or never.size() <= 8, "%d of %d kinds were met" % [met.size(), all.size()])
	_planted(first)
	print("SUMMARY %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	vw.queue_free()
	quit(0 if _bad == 0 else 1)


## The kinds met least so far.
func _least(all: Array, met: Dictionary, n: int) -> Array:
	var a := all.duplicate()
	a.sort_custom(func(x: String, y: String) -> bool: return int(met.get(x, 0)) < int(met.get(y, 0)) if met.get(x, 0) != met.get(y, 0) else x < y)
	return a.slice(0, n)


## What is wrong with the room of a laid place, its trees aside.
static func room_faults(d: RegionDesign, g: Dictionary) -> Array[String]:
	var out: Array[String] = Ground.faults_of(d, g)
	var id := String(g["id"])
	var kind := String(g["kind"])
	var row := PlaceGround.row_of(kind)
	var lh: Vector2 = g["half"]
	var b := PlaceGround.body_of(kind)
	var need: Array = b.get("half", row["half"])
	if lh.x < float(need[0]) - 0.01 or lh.y < float(need[1]) - 0.01:
		out.append("%s has room for %s, its body needs %s" % [id, lh, need])
	var word := String(g["ground"])
	if row.has("floor"):                                  # its whole floor is level, whatever word it has
		for i in 9:
			for j in 9:
				var p := (g["pos"] as Vector2) + Poi.turn_yaw(float(g["yaw"]), Vector2(lerpf(-lh.x, lh.x, i / 8.0), lerpf(-lh.y, lh.y, j / 8.0)))
				if absf(d.sample_height(p.x, p.y) - float(g["y"])) > 0.3:
					out.append("%s: a slope goes through its wall at %s" % [id, p])
					return out
	if word in ["bridge", "channel"] or PlaceGround.front_is_water(row):
		return out
	# The way to its front: from six metres before it to its edge.
	var f := Poi.turn_yaw(float(g["yaw"]), Vector2(0.0, 1.0))
	var last := INF
	for k in 13:
		var w := (g["pos"] as Vector2) + f * (lh.y + 6.0 - k * 0.5)
		var h := d.sample_height(w.x, w.y)
		if k >= 6 and Poi.wet(d, w.x, w.y):
			out.append("%s: water before its front" % id)
			break
		if k > 6 and absf(h - last) > STEP_UP:
			out.append("%s: a step of %.2f m before its front" % [id, h - last])
			break
		last = h
	return out


## [[faults], trunks near]: the trees of the blocks round it, scattered as the pager does.
func _trunks(d: RegionDesign, g: Dictionary) -> Array:
	var c: Vector2 = g["pos"]
	var lh: Vector2 = g["half"]
	var out: Array[String] = []
	var near := 0
	var reach := Rect2(c, Vector2.ZERO).grow(lh.length() + 4.0)
	var page := RegionGrid.page_at(c.x, c.y)
	var f := RegionPageField.new()
	f.setup_page(d, page, 1, true)
	f.build_page()
	for bz in RegionGrid.BLOCKS:
		for bx in RegionGrid.BLOCKS:
			var br := RegionGrid.block_rect(page, Vector2i(bx, bz))
			if not br.intersects(reach):
				continue
			var gen := VoxelOverworld.new()
			gen.setup_page(d, f, vw.overworld, 1 + page.x * 7919 + page.y * 104729)
			var ko := RegionSites.keep_outs(d.grounds(), br)
			gen.keep_rects = ko[0]
			gen.keep_clear = ko[1]
			var buckets := {}
			gen.scatter_flora(buckets, br)
			gen.free()
			for key: String in buckets:
				if not vw.overworld.bank.is_tree(key.get_slice("|", 2)):
					continue
				for tr: Transform3D in buckets[key]:
					var p := Vector2(tr.origin.x, tr.origin.z)
					near += 1 if p.distance_to(c) < lh.length() + 24.0 else 0
					var why := trunk_in(g, p)
					if why != "":
						out.append("%s: a trunk (%s) %s at %s" % [g["id"], key.get_slice("|", 2), why, p])
	return [out, near]


## Where a trunk at `p` stands of a place, "" where it bars nothing.
static func trunk_in(g: Dictionary, p: Vector2) -> String:
	var l := Poi.turn_yaw(-float(g["yaw"]), p - (g["pos"] as Vector2))
	var lh: Vector2 = g["half"]
	if absf(l.x) < lh.x + 1.0 and absf(l.y) < lh.y + 1.0:
		return "inside"
	if p.distance_to(g["call"]) < 1.5:
		return "where one stands before it"
	var way: PackedVector2Array = g["way"]
	if way.size() == 2 and Geometry2D.get_closest_point_to_segment(p, way[0], way[1]).distance_to(p) < 1.2:
		return "in the way to it"
	return ""


func _planted(d: RegionDesign) -> void:
	var lev: Array = d.places.filter(func(r: Dictionary) -> bool: return bool((r.get("ground", {}) as Dictionary).get("level", false)) and not String(r["ground"]["ground"]) in ["bank", "cliff"])
	var g: Dictionary = (lev[0]["ground"] as Dictionary).duplicate(true)
	_ok(trunk_in(g, g["pos"]) == "inside" and trunk_in(g, (g["pos"] as Vector2) + Vector2(200, 0)) == "", "planted: a trunk in the middle of a place is named, one far off is not")
	var wide := g.duplicate(true)
	wide["half"] = (g["half"] as Vector2) + Vector2(9, 9)
	_ok(not room_faults(d, wide).is_empty(), "planted: walls nine metres past the plot are named")
	var small := g.duplicate(true)
	small["half"] = (g["half"] as Vector2) * 0.5
	_ok(room_faults(d, small).any(func(x: String) -> bool: return x.contains("its body needs")), "planted: half the room is named")
	# The very scatter, with nothing kept free: trees do come where the places are.
	var kept := d._grounds
	d._grounds = []
	var hit := 0
	for r2: Dictionary in d.places:
		var g2: Dictionary = r2.get("ground", {})
		if not g2.is_empty() and d.woods((g2["pos"] as Vector2).x, (g2["pos"] as Vector2).y) > 0.1:
			hit += (_trunks(d, g2)[0] as Array).size()
	d._grounds = kept
	_ok(hit > 0, "planted: with nothing kept free %d trunks stand in places and ways" % hit)
