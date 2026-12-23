extends SceneTree
## Nothing hangs in a rider's face (the lead's rule, 2026-12-22): a street lamp by the road to the farmlands held its lit glass at
## 2.3 m, and at a gallop it filled the view. Over every way, and SIDE_M past its edge, the air from a rider's breast to a hand
## over the head is clear of every lamp, sign, awning, line of flags or other prop that stands by it.
##   OW1  Belorgard's own roads
##   OW2  every street of the towns of ten peoples (four seeds)
##   OW3  every kind of street lamp there is: what hangs out from its post hangs at HEAD_M or higher
##   OW4  planted: the old lamp, its glass at 2.3 m at the paving's edge, is named
##   OW5  the shade sail over a square is one cloth: no seam of it stands open to the sky (planted: one corner a millimetre off)
##   OW6  a house's window boxes bloom the same whether it is drawn by its own mesh (Belorgard) or handed on as bare surfaces (the
##        country's towns), in five peoples' towns (planted: the last surface left out)
## It judges the props' own voxels as they are placed, not the pictures and not the houses' walls (a house stands behind its lot's edge;
## test_ways_ridden and test_home_roads_ridden feel what bars a horse's trunk).
##   godot --headless --path game --script res://tests/world/test_over_the_way.gd

const CraftT := preload("res://world/grammar/voxel_craft.gd")
const CraftJobT := preload("res://world/grammar/voxel_craft_job.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const Ridden := preload("res://world/region/tests/test_ways_ridden.gd")
const SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const BREAST_M := 1.7
const HEAD_M := 3.0
const SIDE_M := 0.45                 # so far a rider at the way's edge leans out
const POST_M := 0.38                 # what is this near something that stands on the ground is a part of it: a rider sees it and rides round
const EAVES_M := 1.45                # a stall's cloth over its own keeper
const HORSE_M := 0.55                # half a horse's breadth and a rider's knee
const S := 1.0 / 16.0

var fails := 0
var craft: CraftT = null
var _bands: Dictionary = {}          # type|seed -> PackedVector2Array: the columns with something in the band


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The columns of a built prop in which something HANGS between a rider's breast and HEAD_M, in its own metres. What stands on the
## ground within POST_M of it (a well, a stall's counter, a post) is seen and ridden round, and is not a hanging thing;
## nor is what hangs where a horse cannot come at all: over a well's shaft, between a stall's posts and its counter.
## The eaves of a thing with a body of its own (a stall's awning over whoever buys, a well's roof) may reach EAVES_M beyond it.
static func band_of(built: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var vol: VoxelVolume = built.get("vol")
	if vol == null:
		return out
	var sz := vol.get_size()
	var gy := int(built["gy"])
	var feet := PackedByteArray()
	feet.resize(sz.x * sz.z)
	var lo := Vector2i(sz.x, sz.z)
	var hi := Vector2i.ZERO
	for z in sz.z:
		for x in sz.x:
			for y in range(gy + 4, gy + int(BREAST_M / S)):
				if vol.get_voxel(x, y, z) != 0:
					feet[z * sz.x + x] = 1
					lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
					break
	var broad := float(mini(hi.x - lo.x, hi.y - lo.y)) * S >= 1.0        # a body, not a post nor a line of posts
	var r := int((EAVES_M if broad else POST_M) / S)
	var hr := int(HORSE_M / S)
	var pad := hr * 2
	var gw := sz.x + pad * 2
	var gd := sz.z + pad * 2
	var stood := PackedByteArray()         # the feet, on the prop's box and a rim round it
	stood.resize(gw * gd)
	for z in sz.z:
		for x in sz.x:
			stood[(z + pad) * gw + x + pad] = feet[z * sz.x + x]
	var free := _grow(stood, gw, gd, hr)
	for i in free.size():
		free[i] = 1 - free[i]
	var ridden := _grow(free, gw, gd, hr)  # where any part of a horse can come
	var held := _grow(stood, gw, gd, r)
	var hung := {}                         # cords and cloths are no voxels: the columns they hang low in
	for q: Vector3 in (built.get("hung", PackedVector3Array()) as PackedVector3Array):
		if q.y > BREAST_M and q.y < HEAD_M:
			hung[Vector2i(int(roundf(q.x / S)) + sz.x / 2, int(roundf(q.z / S)) + sz.z / 2)] = true
	for z in sz.z:
		for x in sz.x:
			var at := (z + pad) * gw + x + pad
			if ridden[at] == 0 or held[at] != 0:
				continue
			if hung.has(Vector2i(x, z)):
				out.append(Vector2(float(x) - float(sz.x / 2), float(z) - float(sz.z / 2)) * S)
				continue
			for y in range(gy + int(BREAST_M / S), mini(gy + int(HEAD_M / S), sz.y)):
				if vol.get_voxel(x, y, z) != 0:
					out.append(Vector2(float(x) - float(sz.x / 2), float(z) - float(sz.z / 2)) * S)
					break
	return out


## `m` (w x h, 0 or 1) with every set cell grown to a disc of `r` cells.
static func _grow(m: PackedByteArray, w: int, h: int, r: int) -> PackedByteArray:
	var out := m.duplicate()
	for z in h:
		for x in w:
			var i := z * w + x
			if m[i] == 0 or (x > 0 and x < w - 1 and z > 0 and z < h - 1 and m[i - 1] != 0 and m[i + 1] != 0 and m[i - w] != 0 and m[i + w] != 0):
				continue            # only an edge grows
			for dz in range(maxi(-r, -z), mini(r, h - 1 - z) + 1):
				var half := int(sqrt(float(r * r - dz * dz)))
				for hx in range(maxi(0, x - half), mini(w - 1, x + half) + 1):
					out[(z + dz) * w + hx] = 1
	return out


func _band(type: String, sd: int) -> PackedVector2Array:
	var k := "%s|%d" % [type, sd]
	if not _bands.has(k):
		_bands[k] = band_of(craft.build_prop(type, sd))
	return _bands[k]


## How far `p` is inside the nearest of `ways` ([points, half width]) and its margin; 0 or less: clear.
static func inside(p: Vector2, ways: Array) -> float:
	var most := -INF
	for w: Array in ways:
		var pts: PackedVector2Array = w[0]
		for i in range(1, pts.size()):
			most = maxf(most, float(w[1]) + SIDE_M - p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])))
	return most


## The prop's fault: how deep it hangs into a way, 0 when it does not.
static func deep(band: PackedVector2Array, pos: Vector2, rot: int, ways: Array) -> float:
	if band.is_empty() or inside(pos, ways) < -8.0:
		return 0.0
	var most := 0.0
	for c: Vector2 in band:
		most = maxf(most, inside(pos + SitePlanT.turn(rot, c), ways))
	return most


func _run() -> void:
	craft = CraftT.new()
	var ls := ValleyLandscapeBuilder.new()
	ls.prepare(1)
	_belorgard(ls)
	_towns(ls)
	_lamps()
	_sail()
	_boxes()
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _belorgard(ls: ValleyLandscapeBuilder) -> void:
	var plan := SitePlanT.new()
	plan.compute(ls, 1)
	var ways: Array = []
	for rid in plan.grammar.road_ids():
		var pts := PackedVector2Array()
		var s := 0.0
		while s < plan.grammar.length(rid):
			pts.append(plan.grammar.sample(rid, s)["pos"])
			s += 2.0
		ways.append([pts, 3.5 if plan.grammar.road_class(rid) == "arterial" else 1.6])
	var n := 0
	var bad: Array = []
	for st: Dictionary in plan.sites:
		if String(st["kind"]) == "structure":
			continue
		n += 1
		var d := deep(_band(String(st["type"]), int(st["seed"])), st["pos"], int(st["rot"]), ways)
		if d > 0.0:
			bad.append("%s (%s) at %s, %.2f m into the way" % [st["id"], st["type"], st["pos"], d])
	_ok("OW1", n > 60 and bad.is_empty(), "Belorgard: %d things by %d roads, %d in a rider's way" % [n, ways.size(), bad.size()])
	for b: String in bad:
		print("       " + b)
	# the lamp that was: glass from 2.25 m to 2.6 m on an arm, at the edge of a road 3.5 m to a side
	var old := PackedVector2Array([Vector2(0, 0.31), Vector2(0, 0.44)])
	var road := [[PackedVector2Array([Vector2(-20, 0), Vector2(20, 0)]), 3.5]]
	_ok("OW4", deep(old, Vector2(0, -4.0), 0, road) > 0.0 and deep(old, Vector2(0, -6.0), 0, road) <= 0.0, "a lamp's glass at a rider's face is named, the same set back is not")


func _towns(ls: ValleyLandscapeBuilder) -> void:
	var n := 0
	var towns := 0
	var bad: Array = []
	for k in 4:
		var spec: Array = Ridden.SETS[k]
		SettlementPlanner.tool_facts = spec.slice(1).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
		var d := RegionDesign.new()
		d.setup(ls, int(spec[0]), RegionDesign.make_plan(int(spec[0]), [], 0, {}), true)
		var town := {}
		for rec: Dictionary in d.settlement_recs:
			towns += 1
			var ways: Array = []
			for st: Dictionary in rec["streets"]:
				if int(st.get("level", 1)) <= 1:
					ways.append([st["points"], float(st["half_width"])])
			for sid: String in rec["sites"]:
				town[sid] = [rec, ways]
		for st: Dictionary in d.sites:
			if not town.has(String(st["id"])):
				continue
			for p: Dictionary in st["parts"]:
				if String(p["kind"]) != "prop":
					continue
				n += 1
				var dp := deep(_band(String(p["type"]), int(p["seed"])), p["pos"], int(p["rot"]), town[String(st["id"])][1])
				if dp > 0.0:
					bad.append("%s %s (%s) at %s, %.2f m into the way" % [(town[String(st["id"])][0] as Dictionary)["culture"], p["id"], p["type"], p["pos"], dp])
	SettlementPlanner.tool_facts = []
	_ok("OW2", towns >= 12 and n > 300 and bad.is_empty(), "%d towns: %d things by their streets, %d in a rider's way" % [towns, n, bad.size()])
	for i in mini(bad.size(), 40):
		print("       " + String(bad[i]))


func _lamps() -> void:
	var low: Array = []
	var kinds: Array = ["lamp_post"] + CultureProps.KINDS.filter(func(k: String) -> bool: return k.begins_with("lamp_"))
	for k: String in kinds:
		var out_m := 0.0
		for c: Vector2 in _band(k, 1):
			out_m = maxf(out_m, c.length())
		if out_m > 0.0:
			low.append("%s %.2f m out" % [k, out_m])
	_ok("OW3", kinds.size() >= 10 and low.is_empty(), "%d kinds of lamp, hanging too low: %s" % [kinds.size(), low])


## The edges inside the sail's hems that only one triangle has: there two pieces of the cloth do not meet.
static func _open_seams(v: PackedVector3Array, ix: PackedInt32Array) -> int:
	var box := AABB(v[ix[0]], Vector3.ZERO)
	for i in ix:
		box = box.expand(v[i])
	box = box.grow(-0.30)
	var seen := {}
	for t in range(0, ix.size(), 3):
		for k in 3:
			var a := v[ix[t + k]]
			var b := v[ix[t + (k + 1) % 3]]
			var key: Array = [a, b] if a < b else [b, a]
			seen[key] = int(seen.get(key, 0)) + 1
	var open := 0
	for key: Array in seen:
		var m: Vector3 = ((key[0] as Vector3) + (key[1] as Vector3)) * 0.5
		if int(seen[key]) == 1 and m.x > box.position.x and m.x < box.end.x and m.z > box.position.z and m.z < box.end.z:
			open += 1
	return open


func _sail() -> void:
	var mesh: ArrayMesh = craft.build_prop("shade_sail", 1)["mesh"]
	var a := mesh.surface_get_arrays(mesh.get_surface_count() - 1)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var n := _open_seams(v, ix)
	v[ix[ix.size() / 4]].y += 0.001
	var bad := _open_seams(v, ix)
	_ok("OW5", ix.size() > 1000 and n == 0 and bad > 0, "the shade sail, %d triangles: %d open seams (planted, one corner off: %d)" % [ix.size() / 3, n, bad])


static func _corners(pf: Dictionary) -> int:
	var n := 0
	for sf: Array in CraftJobT.prefab_surfaces(pf):
		n += ((sf[0] as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n


func _boxes() -> void:
	var rows: PackedStringArray = []
	var bad := 0
	var boxed := 0
	var planted := false
	for land: Array in [["hearthfolk", "temperate_meadow"], ["hearthfolk", "taiga"], ["hearthfolk", "desert_dunes"], ["hearthfolk", "fen"], ["hearthfolk", "highland_moor"]]:
		for sd in range(1, 9):
			var g := craft.grow_structure("cottage", sd, {"culture": land[0], "biome": land[1]})
			craft.surfaces_only = false
			var whole := craft.finish_structure(g)
			craft.surfaces_only = true
			var bare := craft.finish_structure(g)
			craft.surfaces_only = false
			var n := ((g["meta"] as Dictionary)["boxes"] as Array).size()
			if n == 0:
				continue
			boxed += 1
			if _corners(whole) != _corners(bare) or not bare.has("surfaces"):
				bad += 1
			var short := bare.duplicate()
			short["surfaces"] = (bare["surfaces"] as Array).slice(0, -1)
			planted = planted or _corners(short) != _corners(whole)
			rows.append("%s %d: %d" % [land[1], sd, n])
			break
	_ok("OW6", boxed >= 3 and bad == 0 and planted, "window boxes in %d of 5 lands, the same flowers by either road (%d not); planted: a house without its last surface is told apart (%s)  [%s]" % [boxed, bad, planted, ", ".join(rows)])
