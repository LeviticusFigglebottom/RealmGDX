extends SceneTree
## The same as test_horse_comes_back.gd in the open country that lies nearest: round every village and town, every bridge and wherever
## a road comes to the river, within NEAR_M of Belorgard. Ground and walls are the game's own, come in as a rider comes.
##   CB1  nothing holds her    CB2  planted: a pit a metre deep beside a road does (she steps down so far, and up only in water)    CB3  the places looked at are named, and are enough
##   godot --headless --path game --script res://tests/world/test_horse_comes_back_country.gd -- [seed=1] [near=900]

const Ways := preload("res://tests/world/horse_ways.gd")
const HALF := 40                     # m: a place is looked at so far to every side


## Ground with a pit in it.
class Pitted extends HorseTerrain:
	var at := Vector2.INF

	func ground_y(x: float, z: float) -> float:
		return super.ground_y(x, z) - (1.0 if maxf(absf(x - at.x), absf(z - at.y)) < 2.6 else 0.0)


var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	fails += 0 if c else 1


## [what, where]: villages by their middle, bridges, and the points of roads nearest the river, 60 m apart at least.
func _places(d: RegionDesign, near: float) -> Array:
	var out: Array = []
	for rec: Dictionary in d.settlement_recs:
		var c: Vector2 = rec["pos"]
		if c.length() < near:
			for off: Vector2 in ([Vector2.ZERO] if str(rec["tier"]) == "hamlet" else [Vector2(-60, 0), Vector2(60, 0), Vector2(0, -60), Vector2(0, 60)]):
				out.append(["%s %s" % [rec["culture"], rec["tier"]], c + off])
	for b: Dictionary in d.bridges:
		if (b["pos"] as Vector2).length() < near:
			out.append(["bridge", b["pos"]])
	for rd: Dictionary in d.plan.get("roads", []):
		var pts: PackedVector2Array = rd["points"]
		var k := 0.0
		while k < SettlementPlanner.poly_len(pts):
			var p: Vector2 = SettlementPlanner.poly_at(pts, k)[0]
			k += 10.0
			if p.length() > near or maxf(absf(p.x), absf(p.y)) < RegionDesign.HALF_B + HALF:
				continue
			if d._query_river_info(p.x, p.y).x < 25.0 and not out.any(func(o: Array) -> bool: return (o[1] as Vector2).distance_to(p) < 60.0):
				out.append(["road by the river", p])
	return out


func _run() -> void:
	var seed_v := 1
	var near := 900.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.substr(5))
		elif a.begins_with("near="):
			near = float(a.substr(5))
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": seed_v})
	var rg := vw.region
	var d := rg.design
	var at := [Vector3(1.0e6, 5, 0)]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	var ground := Pitted.new(vw)
	var hb := HorseBody.new()
	hb.setup("probe", ground, false)
	vw.add_child(hb)
	var h := Ways.new(vw, hb)
	var held := 0
	var late := 0
	var reached := 0
	var kinds := {}
	var planted := false
	var t0 := Time.get_ticks_msec()
	for pl: Array in _places(d, near):
		var c: Vector2 = pl[1]
		at[0] = Vector3(c.x, 5, c.y)
		var corners := [c, c + Vector2(HALF, HALF), c + Vector2(-HALF, HALF), c + Vector2(HALF, -HALF), c - Vector2(HALF, HALF)]
		var live := func() -> bool:
			return corners.all(func(q: Vector2) -> bool: return maxf(absf(q.x), absf(q.y)) <= RegionDesign.HALF_B or rg.collision_live(q.x, q.y))
		var t1 := Time.get_ticks_msec()
		while not live.call() and Time.get_ticks_msec() - t1 < 240000:
			await process_frame
		if not live.call():
			late += 1
			print("       its ground never came: %s at %s" % [pl[0], c])
			continue
		await physics_frame
		await physics_frame
		var area := Rect2i(Vector2i(c.round()) - Vector2i(HALF, HALF), Vector2i(HALF, HALF) * 2)
		h.look(area, true)
		reached += h.fwd.size()
		kinds[pl[0]] = int(kinds.get(pl[0], 0)) + 1
		for one in h.pieces():
			if h.rides_out(one):
				continue
			held += 1
			var y := vw.ground_y_at(one[0].x, one[0].y)
			var why := {}
			for q: Vector2i in Ways.DIRS:
				if h.why.has([one[0], q]):
					why[h.why[[one[0], q]]] = int(why.get(h.why[[one[0], q]], 0)) + 1
			print("       held: %s at %s: %d squares at %s, y %.2f, water %.2f, %s" % [pl[0], c.round(), one.size(), one[0], y, vw.query_water_y(Vector3(one[0].x, y, one[0].y)), why])
		if not planted and h.road.size() > 40:
			for r: Vector2i in h.home:
				var level := func(q: Vector2i) -> bool:
					return h.fwd.has(r + q * 4) and not h.road.has(r + q * 4) and absf(vw.ground_y_at(r.x + q.x * 4, r.y + q.y * 4) - vw.ground_y_at(r.x, r.y)) < 0.3
				if h.road.has(r) or not Ways.DIRS.all(level):
					continue
				planted = true
				ground.at = Vector2(r)
				h.look(area, true)
				var pit := h.pieces().filter(func(one: Array) -> bool: return one.has(r))
				_ok("CB2", pit.size() == 1 and not h.rides_out(pit[0]), "planted: a pit a metre deep holds her (%s)" % [r])
				ground.at = Vector2.INF
				break
	_ok("CB2", planted, "planted: level turf was found for the pit")
	_ok("CB3", late == 0 and reached > 5000, "%s, %d squares she can come to, %d places without ground, %.0f s" % [kinds, reached, late, (Time.get_ticks_msec() - t0) / 1000.0])
	_ok("CB1", held == 0, "seed %d, within %.0f m: %d places hold her" % [seed_v, near, held])
	print("HORSE_COMES_BACK_COUNTRY: %s" % ("PASS" if fails == 0 else "FAIL %d" % fails))
	quit(mini(fails, 1))
