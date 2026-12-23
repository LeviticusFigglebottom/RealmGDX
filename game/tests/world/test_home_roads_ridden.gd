extends SceneTree
## Belorgard's own roads as a hoof meets them (the lead's rule, worldgen's test_ways_ridden does the same for the open country): rays go
## down on the collision every ten centimetres along each road's middle and 0.7 m to each side.
##   HR1  nothing on the way stands up more than LIP_M, on any road, the stone bridge and both its ends among them
##   HR2  a horse's trunk (1.6 x 1.5 x 1.1 m) passes along the middle of every road without a touch
##   HR3  planted: a step of half a metre in a run of heights is named
##   HR4  on the way from the square over the bridge to the mill, out to the farm and up to the watchtower (WAY) the ground nowhere falls or rises more than
##        DIP_M within a metre, along the road or across it, over its whole width and not only its middle (the pit at the mill's bend, (-84.3, 8.7), lay 1.5 m beside the middle)
##   HR5  a horse set down anywhere on that width takes the way on and the way back (a stall or a parapet she stops at is not the ground's fault)
##   HR7  ridden: she trots the middle of each of those roads from end to end and back, and is held nowhere
##   HR6  planted: a pit three quarters of a metre deep is felt on foot and refused by the horse
##   godot --headless --path game --script res://tests/world/test_home_roads_ridden.gd

const SitePlanT := preload("res://world/grammar/valley_site_plan.gd")
const LIP_M := 0.10
const STEP_M := 0.1
const DIP_M := 0.35
const WAY: Array[String] = ["west_bridge_mill", "east_caravan_highroad", "east_farmland_lane", "south_watchtower_switchback"]
const GRID_M := 0.25                 # the ground's cells are half a metre
const HOOF_M := 1.2                  # nearer the edge than this her flank hangs over it
const SIDE_M := 0.5                  # so much of the road's edge is its verge

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


static func _ground(space: PhysicsDirectSpaceState3D, p: Vector2, y: float) -> float:
	for off: Vector2 in [Vector2.ZERO, Vector2(0.02, 0.013), Vector2(-0.02, -0.013)]:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x + off.x, y + 2.4, p.y + off.y), Vector3(p.x + off.x, y - 4.0, p.y + off.y), 1))
		if not r.is_empty():
			return (r["position"] as Vector3).y
	return INF


static func _lips(hs: Array, pts: Array) -> Array:
	var out: Array = []
	for i in range(1, hs.size()):
		if (pts[i] as Vector2).distance_to(pts[i - 1]) > STEP_M * 1.5 and hs.size() > 8:
			continue                              # a side track jumps where the line it is laid beside turns
		if is_finite(hs[i]) and is_finite(hs[i - 1]) and absf(float(hs[i]) - float(hs[i - 1])) > LIP_M:
			if out.is_empty() or (out[-1][0] as Vector2).distance_to(pts[i]) > 2.0:
				out.append([pts[i], snappedf(absf(float(hs[i]) - float(hs[i - 1])), 0.01)])
	return out


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": 1})
	for _i in 4:
		await physics_frame
	var ls: ValleyLandscapeBuilder = vw.landscape
	var space := vw.get_world_3d().direct_space_state
	var all: Array = []
	var looked := 0.0
	var bars: Array = []
	var box := BoxShape3D.new()
	box.size = Vector3(1.6, 1.5, 1.1)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	for id: String in ls.road_splines:
		var poly: PackedVector2Array = ls.road_splines[id]
		for t: float in [0.0, 0.7, -0.7]:
			var hs: Array = []
			var at: Array = []
			var y := vw.ground_y_at(poly[0].x, poly[0].y)
			for k in poly.size() - 1:
				var d := poly[k + 1] - poly[k]
				var n := maxi(1, int(round(d.length() / STEP_M)))
				var u := d.normalized()
				for i in n:
					var p := poly[k] + d * (float(i) / float(n)) + Vector2(-u.y, u.x) * t
					# The square is a place to go about in, round its well and stalls; a road's last steps end at what it leads to.
					if maxf(absf(p.x), absf(p.y)) > 250.0 or VoxelTerrainField.square_weight(p.x, p.y) > 0.0 or p.distance_to(poly[poly.size() - 1]) < 5.0:
						hs.append(INF)
						at.append(p)
						continue
					var g := _ground(space, p, y)
					hs.append(g)
					at.append(p)
					if is_finite(g):
						y = g
					looked += STEP_M
					if t == 0.0 and i % 4 == 0 and is_finite(g):
						q.transform = Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x)), Vector3(p.x, g + 0.6 + 0.75, p.y))
						if not space.intersect_shape(q, 1).is_empty():
							if bars.is_empty() or (bars[-1][0] as Vector2).distance_to(p) > 3.0:
								bars.append([p.snappedf(0.1), String((space.intersect_shape(q, 1)[0]["collider"] as Node).get_path()).right(60)])
			for l: Array in _lips(hs, at):
				all.append([id, t, (l[0] as Vector2).snappedf(0.1), l[1]])
	for l: Array in all.slice(0, 24):
		print("     ", l)
	_ok("HR1", all.is_empty() and looked > 1000.0, "%d lips over %.2f m along %.0f m of tracks" % [all.size(), LIP_M, looked])
	_ok("HR2", bars.is_empty(), "a horse's trunk touches nothing along any road's middle (%d places: %s)" % [bars.size(), str(bars.slice(0, 12))])
	_ok("HR3", _lips([1.0, 1.0, 1.5, 1.5], [Vector2.ZERO, Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)]).size() == 1, "planted: a step of half a metre is named")
	var pts: Array = []                  # [place, along, height, road] over every road's width
	for id: String in WAY:
		pts.append_array(_width(vw, space, id, ls.road_splines[id]))
	var dips := _dips(pts)
	for l: Array in dips.slice(0, 24):
		print("     ", l)
	_ok("HR4", dips.is_empty() and pts.size() > 20000, "%d places of %d where the road falls or rises more than %.2f m in a metre" % [dips.size(), pts.size(), DIP_M])
	var hb := HorseBody.new()
	hb.setup("probe", HorseTerrain.new(vw), false)
	vw.add_child(hb)
	hb.set_physics_process(false)
	var no := _refused(hb, pts.filter(func(g: Array) -> bool: return vw.road_edge_at((g[0] as Vector2).x, (g[0] as Vector2).y) < -HOOF_M))
	for l: Array in no.slice(0, 24):
		print("     ", l)
	_ok("HR5", no.is_empty(), "%d places on the roads' width a horse refuses" % no.size())
	var held: Array = []
	var far := 0.0
	for id: String in WAY:
		var poly: PackedVector2Array = ls.road_splines[id]
		for back: bool in [false, true]:
			if back:
				poly.reverse()
			far += _ride(hb, poly, id + (" back" if back else ""), held)
	for l: Array in held:
		print("     ", l)
	_ok("HR7", held.is_empty() and far > 1200.0, "a horse trots %.0f m along the roads' middle, there and back, and is held at %d places" % [far, held.size()])
	var pit := Vector2(-84.3, 8.7)
	var hurt: Array = []
	for g: Array in pts:
		if (g[0] as Vector2).distance_to(pit) < 6.0:
			var c := g.duplicate()
			c[2] = float(g[2]) - Pitted.depth(g[0], pit)
			hurt.append(c)
	var deep := Pitted.new(vw)
	deep.at = pit
	hb.terrain = deep
	_ok("HR6", not _dips(hurt).is_empty() and not _refused(hb, hurt).is_empty(), "planted: a pit 0.75 m deep at %s is felt on foot (%d places) and refused by the horse (%d)" % [pit, _dips(hurt).size(), _refused(hb, hurt).size()])
	print("HOME ROADS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)


class Pitted extends HorseTerrain:
	var at := Vector2.ZERO

	static func depth(p: Vector2, mid: Vector2) -> float:
		return 0.75 * (1.0 - smoothstep(0.5, 1.0, p.distance_to(mid)))

	func ground_y(x: float, z: float) -> float:
		return super.ground_y(x, z) - depth(Vector2(x, z), at)


## The road's bed from verge to verge in a grid of GRID_M: [place, along, height, road].
func _width(vw: ValleyWorld, space: PhysicsDirectSpaceState3D, id: String, poly: PackedVector2Array) -> Array:
	var out: Array = []
	var seen := {}
	for k in poly.size() - 1:
		var d := poly[k + 1] - poly[k]
		var u := d.normalized()
		for i in int(ceil(d.length() / GRID_M)):
			for j in range(-14, 15):
				var p := poly[k] + u * (GRID_M * float(i)) + u.orthogonal() * (GRID_M * float(j))
				var key := Vector2i((p / GRID_M).round())
				p = Vector2(key) * GRID_M
				if seen.has(key) or maxf(absf(p.x), absf(p.y)) > 250.0 or VoxelTerrainField.square_weight(p.x, p.y) > 0.0 or p.distance_to(poly[poly.size() - 1]) < 5.0:
					continue
				seen[key] = true
				if vw.road_edge_at(p.x, p.y) > -SIDE_M:
					continue
				var deck := (p - ValleyLandscapeBuilder.BRIDGE_CENTER).abs()
				if deck.x < ValleyLandscapeBuilder.BRIDGE_HALF_LEN + 1.0 and deck.y > ValleyLandscapeBuilder.BRIDGE_HALF_W - 0.85:
					continue                                              # the parapets and what lies under them
				if _by_quay(p, 1.0):
					continue                                              # the dressed wall over the mill's race: the road ends there on purpose
				var on := vw.ground_y_at(p.x, p.y)
				var g := _ground(space, p, on)
				if is_finite(g) and g - on < 0.6:               # a post is HR2's matter
					out.append([p, u, g, id])
	return out


static func _by_quay(p: Vector2, near: float) -> bool:
	var qu := SitePlanT.MILL_QUAY
	for k in qu.size() - 1:
		var n := (qu[k + 1] - qu[k]).normalized().orthogonal()            # toward the road or from it: whichever the road's middle is not
		if n.y < 0.0:
			n = -n
		if Geometry2D.get_closest_point_to_segment(p, qu[k], qu[k + 1]).distance_to(p) < near + maxf(0.0, (p - qu[k]).dot(n)):
			return true
	return false


static func _dips(pts: Array) -> Array:
	var h := {}
	for g: Array in pts:
		h[Vector2i(((g[0] as Vector2) / GRID_M).round())] = g[2]
	var out: Array = []
	var n := int(round(1.0 / GRID_M))
	for g: Array in pts:
		var c := Vector2i(((g[0] as Vector2) / GRID_M).round())
		for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			for q in range(1, n + 1):
				var o: float = h.get(c + way * q, INF)
				if is_finite(o) and absf(o - float(g[2])) > DIP_M:
					if out.is_empty() or out.all(func(l: Array) -> bool: return (l[1] as Vector2).distance_to(g[0]) > 1.5):
						out.append([g[3], g[0], snappedf(float(g[2]), 0.01), snappedf(o, 0.01)])
					break
	return out


## Trots along `poly`, looking three metres ahead; where she makes no way for three seconds she is held, noted, and set down past it.
static func _ride(hb: HorseBody, poly: PackedVector2Array, id: String, held: Array) -> float:
	const DT := 1.0 / 30.0
	var end := SettlementPlanner.poly_len(poly) - 5.0
	var s := 5.0
	var idle := 0.0
	var along: Vector2 = SettlementPlanner.poly_at(poly, s)[1]
	var p: Vector2 = SettlementPlanner.poly_at(poly, s)[0]
	hb.place(Vector3(p.x, 0.0, p.y), atan2(along.x, along.y))
	var t := 0.0
	while s < end and t < 900.0:
		t += DT
		var ahead: Vector2 = SettlementPlanner.poly_at(poly, minf(s + 3.0, end + 4.0))[0]
		if maxf(absf(ahead.x), absf(ahead.y)) > 248.0:                      # the valley's edge
			s += 1.0
			p = SettlementPlanner.poly_at(poly, minf(s, end))[0]
			hb.place(Vector3(p.x, 0.0, p.y), atan2(ahead.x - p.x, ahead.y - p.y))
			continue
		var at := Vector2(hb.global_position.x, hb.global_position.z)
		var d := ahead - at
		hb._step(Vector3(d.x, 0.0, d.y), false, false, DT, true, true)
		at = Vector2(hb.global_position.x, hb.global_position.z)
		var got := false
		while s < end and (SettlementPlanner.poly_at(poly, s)[0] as Vector2).distance_to(at) < 1.5:
			s += 0.25
			got = true
		idle = 0.0 if got else idle + DT
		if idle > 3.0:
			held.append([id, at.snappedf(0.1), String(hb.refusal)])
			s = minf(s + 6.0, end)
			p = SettlementPlanner.poly_at(poly, s)[0]
			along = SettlementPlanner.poly_at(poly, s)[1]
			hb.place(Vector3(p.x, 0.0, p.y), atan2(along.x, along.y))
			idle = 0.0
	return end - 5.0


static func _refused(hb: HorseBody, pts: Array) -> Array:
	var out: Array = []
	for g: Array in pts:
		var p: Vector2 = g[0]
		var u: Vector2 = g[1]
		if _by_quay(p, 1.6):
			continue                                                      # a stride from it she looks over its edge, and is right not to go
		hb.global_position = Vector3(p.x, hb.terrain.ground_y(p.x, p.y), p.y)
		for way: float in [1.0, -1.0]:
			var why := hb._blocked_along(Vector3(u.x, 0.0, u.y) * way, 1.0)
			if why != &"" and why != &"wall" and (out.is_empty() or out.all(func(l: Array) -> bool: return (l[1] as Vector2).distance_to(p) > 1.5)):
				out.append([g[3], p, String(why)])
	return out
