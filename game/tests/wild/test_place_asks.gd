extends SceneTree
## The search for the country's places asks the ground tens of thousands of times (45 of the 80 seconds before a new journey's first step
## stood here). What it asks now, and in what order, must answer as the plain way does:
##   PA1  is a spot free of hamlet pads: RegionDesign.pad_weight against the whole answer of sample_biome, on the pads' rims above all
##   PA2  many heights at once are the heights one by one, pads and yards included
##   PA3  how a body lies (PoiBody.site), which leaves out ways that are behind already, against every way asked in full;
##        planted: ground that is told a hand too high
##   PA4  whether a body finds room (PoiBody.has_room), which stops at the first thing in the way and at the first clear way, against
##        what its lie says, asked for a fraction; planted: the whole ground taken
## Run: godot --headless --path game --script res://tests/wild/test_place_asks.gd [-- seed=2]

var fails := 0


class Told extends WildCountry.RegionTerrain:
	var lift := 0.0
	var asked := 0
	var edges := 0
	var full := false
	func grounds(xs: PackedFloat64Array, zs: PackedFloat64Array) -> PackedFloat64Array:
		var out := super(xs, zs)
		for i in out.size():
			out[i] += lift * float(i % 3)
		return out
	func taken(mid: Vector2, half: Vector2, yaw: float) -> bool:
		asked += 1
		return full or super(mid, half, yaw)
	func road_edge(x: float, z: float) -> float:
		edges += 1
		return super(x, z)


func _ok(id: String, good: bool, what: String) -> void:
	fails += int(not good)
	print("%s %s %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	_run.call_deferred()


## Every way it can face, each asked for everything.
func _plainly(t: WildPlaces.Terrain, kind: String, at: Vector2) -> Dictionary:
	var half := PoiBody.half_of(kind)
	var spot := PoiBody.spot_of(kind)
	var open := String(PoiBody.row(kind).get("lay", "level")) == "open"
	var best := {}
	var best_s := INF
	for k in 16 * (1 + PoiBody.SHIFTS):
		if k == 16 and bool(best["clear"]):
			break
		var yaw := TAU * float(k % 16) / 16.0
		var mid := at - PoiBody.turn(spot, yaw)
		if k >= 16:
			mid += Vector2.from_angle(TAU * float(k / 16 - 1) / float(PoiBody.SHIFTS)) * PoiBody.SHIFT_M
		var lo := INF
		var hi := -INF
		var s := 0.0
		var clear := true
		var hs := PackedFloat32Array()
		for j in 5:
			for i in 5:
				var q := mid + PoiBody.turn(Vector2((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y), yaw)
				var h := t.height(q.x, q.y)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				hs.append(h)
		var way := PoiBody.crossed(t, mid, half, yaw)
		if way > 0:
			s += 40.0 * float(way)
			clear = false
		if t.taken(mid, half, yaw):
			s += 400.0
			clear = false
		if not open:
			var foot := mid + PoiBody.turn(Vector2(spot.x, half.y + PoiBody.BANK_M - 1.0), yaw)
			var down := PoiBody.floor_of(hs) - t.height(foot.x, foot.y)
			if down > PoiBody.DOWN_M or down < -PoiBody.UP_M or hi - lo > PoiBody.FALL_M:
				s += 60.0 + 20.0 * absf(down)
				clear = false
		elif hi - lo > PoiBody.OPEN_FALL_M * maxf(half.x, half.y) / 10.0:
			s += 60.0
			clear = false
		s += (hi - lo) * (1.0 if open else 4.0)
		if bool(PoiBody.row(kind).get("in_hill", false)):
			var up := 0.0
			for i in 5:
				up += (hs[i] - hs[20 + i]) / 5.0
			s -= 1.5 * clampf(up, -2.5, 2.5)
		s += 3.0 if k >= 16 else 0.0
		s -= clampf(t.road_edge(mid.x, mid.y) - t.road_edge(at.x, at.y), -6.0, 6.0) * 0.15
		if s < best_s - 0.0001:
			best_s = s
			best = {"mid": mid, "yaw": yaw, "y": t.height(mid.x, mid.y) if open else PoiBody.floor_of(hs), "fall": hi - lo, "clear": clear}
	return best


func _run() -> void:
	var sd := 2
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
	PoiBody.warm()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
	var towns := RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, [])
	var t := Told.new(d, towns)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots: Array[Vector2] = []
	for i in 3000:
		if i % 3 == 0:
			spots.append(Vector2(rng.randf_range(-d.half, d.half), rng.randf_range(-d.half, d.half)))
		elif i % 3 == 1:
			var h: Dictionary = towns[i / 3 % towns.size()]
			spots.append((h["pos"] as Vector2) + Vector2.from_angle(rng.randf() * TAU) * (float(h.get("radius_m", 50.0)) + rng.randf_range(-6.0, 30.0)))
		else:
			var st: Dictionary = d.sites[i / 3 % d.sites.size()]
			spots.append((st["pos"] as Vector2) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 30.0))
	var apart := 0
	var on_pads := 0
	for q in spots:
		var whole := bool((d.sample_biome(q.x, q.y) as Dictionary)["building_clear"])
		apart += int(whole != t.building_clear(q.x, q.y))
		on_pads += int(not whole)
	_ok("PA1", apart == 0 and on_pads > 100, "%d of %d spots answered otherwise than by the whole question (%d on pads)" % [apart, spots.size(), on_pads])
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for q in spots:
		xs.append(q.x)
		zs.append(q.y)
	var many := t.grounds(xs, zs)
	var off := 0
	var padded := 0
	for i in spots.size():
		off += int(many[i] != d.sample_height(xs[i], zs[i]))
		padded += int(d.sample_height(xs[i], zs[i]) != d.design_height(xs[i], zs[i]))
	_ok("PA2", off == 0 and padded > 50, "%d of %d heights are others asked together (%d on yards)" % [off, spots.size(), padded])
	var kinds: Array = []
	for poi: Variant in WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL))).places:
		if PoiBody.has_body(String(poi)):
			kinds.append(String(poi))
	kinds.sort()
	var differ: Array = []
	var differ_planted := 0
	var asked := [0, 0]
	for i in 120:
		var kind: String = kinds[i % kinds.size()]
		var at := spots[i]
		var r := {"poi": kind, "pos": Vector3(at.x, 0.0, at.y)}
		t.asked = 0
		var got := PoiBody.site(t, kind, r)
		asked[0] += t.asked
		t.asked = 0
		var plain := _plainly(t, kind, at)
		asked[1] += t.asked
		if got != plain:
			differ.append([kind, at, got, plain])
		t.lift = 0.3
		differ_planted += int(PoiBody.site(t, kind, r) != plain)
		t.lift = 0.0
	_ok("PA3", differ.is_empty() and differ_planted > 60 and asked[0] < asked[1], "120 bodies of %d kinds lie as with every way asked in full %s; the dearest question put %d times, not %d; planted, %d lie otherwise" % [kinds.size(), str(differ.slice(0, 2)), asked[0], asked[1], differ_planted])
	var wrong := 0
	var roomy := 0
	var wrong_planted := 0
	var edges := [0, 0]
	for i in 600:
		var kind: String = kinds[i % kinds.size()]
		var at := spots[i * 5]
		t.edges = 0
		var room := PoiBody.has_room(t, kind, at)
		edges[0] += t.edges
		t.edges = 0
		var lie := bool(PoiBody.site(t, kind, {"poi": kind, "pos": Vector3(at.x, 0.0, at.y)})["clear"])
		edges[1] += t.edges
		wrong += int(room != lie)
		roomy += int(lie)
		if i < 100:
			t.full = true
			wrong_planted += int(PoiBody.has_room(t, kind, at) != lie)
			t.full = false
	_ok("PA4", wrong == 0 and roomy > 60 and roomy < 540 and wrong_planted > 10 and edges[0] < edges[1], "%d of 600 bodies told otherwise than their lie (%d have room); roads asked after %d times, not %d; planted %d of 100" % [wrong, roomy, edges[0], edges[1], wrong_planted])
	print("PLACE ASKS: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))
