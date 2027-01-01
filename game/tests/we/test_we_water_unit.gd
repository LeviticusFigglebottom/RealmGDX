extends SceneTree
## Cloud WE, the rivers of the open country without a journey (docs/cloud/we/water.md).
##   R  the river's height: rain and a thaw bring it up, two dry days let it fall, frost and snow do not raise it; the knob
##      weather.consequences at 0 leaves it low
##   W  what a height means: low, high, flood; its rise, its pace and its brown grow with it
##   P  the picture is the rule: over one page of river, at low water, half way and in flood, each half metre where the drawn sheet
##      stands over the ground is water for RegionPager.water_y at the same level, and the other way about; its brim meets the
##      bank all round (no edge of the sheet hangs over lower ground); a lake and Belorgard take none of it
##   C  the current: as the drawn one at low water, twice as fast in flood, along the river, none out of it
##   D  a body in it: a swimmer goes with it, one who stands is moved only by quick water over his thighs, less by the bank
##   H  the horse, over the same page, metre by metre by her own answer to "may I go that way": at low water there is a way over the
##      river within a short ride of wherever he comes to it; in flood none; and from wherever she can be in it there is a way out
## Checks marked (fault) plant one. godot --headless --path game --script res://tests/we/test_we_water_unit.gd

const RegionWater := preload("res://world/region/region_water.gd")
const SEED := 11

var checks := 0
var fails := 0
var told := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


class Bank extends HorseTerrain:
	var rg: RegionPager = null
	var flood := false
	func ground_y(x: float, z: float) -> float:
		return rg.ground_y(x, z)
	func water_y(p: Vector3) -> float:
		return rg.water_y(p.x, p.z)
	func current(p: Vector3) -> Vector3:
		var c := rg.current(p.x, p.z)
		return Vector3(c.x, 0.0, c.y)
	func swims(p: Vector3) -> StringName:
		return &"flood" if flood else (&"" if RegionWater.share(p.x, p.z, rg.design) > 0.0 else &"deep")
	func on_road(_x: float, _z: float) -> bool:
		return false
	func inside(_x: float, _z: float) -> bool:
		return true


## A ford a hand deep with one deep furrow in it, narrower than the distance between her two looks (x 0.42 to 0.78), dry land on either side.
class Furrow extends HorseTerrain:
	func ground_y(x: float, _z: float) -> float:
		return 0.1 if absf(x) >= 6.0 else (-1.8 if x > 0.42 and x < 0.78 else -0.3)
	func water_y(p: Vector3) -> float:
		return 0.0 if absf(p.x) < 6.0 else -INF
	func current(_p: Vector3) -> Vector3:
		return Vector3.ZERO
	func swims(_p: Vector3) -> StringName:
		return &"flood"
	func on_road(_x: float, _z: float) -> bool:
		return false
	func inside(_x: float, _z: float) -> bool:
		return true


## The metres she may come to from `from`, inside `box`, by her own answer (as mounts/tests/test_horse_river.gd asks it).
func _reach(hb: HorseBody, from: Array[Vector2i], box: Rect2, fresh: bool) -> Dictionary:
	var seen := {}
	for c: Vector2i in from:
		seen[c] = true
	var open := from.duplicate()
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		hb.global_position = Vector3(c.x, hb.foot_y(c.x, c.y), c.y)
		if fresh and _deep(hb, c) < 0.05:
			hb._wet_at = Vector2.INF
		for k in 8:
			var n := c + Vector2i(roundi(sin(TAU * k / 8.0)), roundi(cos(TAU * k / 8.0)))
			if not seen.has(n) and box.has_point(Vector2(n)) and hb._blocked_along(Vector3(n.x - c.x, 0.0, n.y - c.y).normalized(), 1.0) == &"":
				seen[n] = true
				open.append(n)
	return seen


func _deep(hb: HorseBody, c: Vector2i) -> float:
	var g := hb.terrain.ground_y(c.x, c.y)
	var w := hb.terrain.water_y(Vector3(c.x, g, c.y))
	return maxf(0.0, w - g) if is_finite(w) else 0.0


## Which bank of the river `p` is on, by its nearest stretch: +1 the side its `orthogonal` points to.
func _side_of(d: RegionDesign, p: Vector2) -> float:
	var best := INF
	var out := 0.0
	for i in d._rx.size() - 1:
		var a := Vector2(d._rx[i], d._rz[i])
		var b := Vector2(d._rx[i + 1], d._rz[i + 1])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if p.distance_squared_to(q) < best:
			best = p.distance_squared_to(q)
			var u := (b - a) if d._rs[i] > d._rs[i + 1] else (a - b)
			out = signf((p - q).dot(u.orthogonal()))
	return out


func _horse(rg: RegionPager, page: Rect2) -> void:
	var hb := HorseBody.new()
	get_root().add_child(hb)
	hb.set_physics_process(false)
	var bank := Bank.new()
	bank.rg = rg
	hb.terrain = bank
	hb.mode = &"ridden"
	var d := rg.design
	for r: float in [0.0, 0.5, 1.0]:
		var w := WeatherActs.river_ways(r)
		rg.set_river(w["rise"], w["quick"], w["silt"])
		bank.flood = WeatherActs.river_word(r) == &"flood"
		var at := 0
		var over := 0
		var caught: Array[String] = []
		for i in range(2, d._rx.size() - 2):
			var mid := Vector2(d._rx[i], d._rz[i])
			var box := Rect2(mid - Vector2(24.0, 24.0), Vector2(48.0, 48.0))
			if not page.grow(-2.0).encloses(box) or i % 2 != 0:
				continue
			var fl := rg.water_flow.at(mid.x, mid.y).normalized()
			var side := fl.orthogonal()
			var land: Array[Vector2i] = []
			for x in range(int(box.position.x) + 1, int(box.end.x)):
				for z in range(int(box.position.y) + 1, int(box.end.y)):
					if (Vector2(x, z) - mid).dot(side) > 10.0 and _deep(hb, Vector2i(x, z)) < 0.05 and _side_of(d, Vector2(x, z)) > 0.0:
						land.append(Vector2i(x, z))
			at += 1
			hb._wet_at = Vector2.INF
			var seen := _reach(hb, land, box, true)
			var got := seen.keys().any(func(c: Vector2i) -> bool: return _side_of(d, Vector2(c)) < 0.0 and _deep(hb, c) < 0.05)
			over += 1 if got else 0
			hb._wet_at = mid
			var out := _reach(hb, [Vector2i(mid)], box, false)
			if not out.keys().any(func(c: Vector2i) -> bool: return absf((Vector2(c) - mid).dot(side)) > 10.0 and _deep(hb, c) < 0.05):
				caught.append(str(mid.round()))
		if bank.flood:
			_ok("H", at > 3 and over == 0 and caught.is_empty(), "river at %.1f: no way in for her at %d of %d places; from the middle she comes out everywhere (caught at %s)" % [r, at - over, at, caught])
			# The deep cell between her two looks (it was at (119, -747) on this seed, and an even river may have none): one is dug for her.
			hb.terrain = Furrow.new()
			var ford: Array = []
			for asks: bool in [true, false]:
				HorseBody.water_between = asks
				hb._wet_at = Vector2.INF
				ford.append(_reach(hb, [Vector2i(-9, 0)], Rect2(-12.0, -6.0, 24.0, 12.0), true).keys().any(func(c: Vector2i) -> bool: return c.x > 6))
			HorseBody.water_between = true
			hb.terrain = bank
			_ok("H", not ford[0] and ford[1], "a furrow in a flooded ford, narrower than her stride, stops her (over: %s); (fault) with a cell before her that she never asked about she slips through: %s" % ford)
		else:
			_ok("H", at > 3 and over * 10 >= at * 8 and caught.is_empty(), "river at %.1f: she comes over within 24 m of %d of %d places; from the middle she comes out everywhere (caught at %s)" % [r, over, at, caught])
	HorseBody.scramble = false
	rg.set_river(0.0, 1.0, 0.0)
	bank.flood = false
	var held := 0
	for i in range(2, d._rx.size() - 2, 4):
		var mid := Vector2(d._rx[i], d._rz[i])
		var box := Rect2(mid - Vector2(24.0, 24.0), Vector2(48.0, 48.0))
		if page.grow(-2.0).encloses(box):
			var side := rg.water_flow.at(mid.x, mid.y).normalized().orthogonal()
			var out := _reach(hb, [Vector2i(mid)], box, false)
			held += 0 if out.keys().any(func(c: Vector2i) -> bool: return absf((Vector2(c) - mid).dot(side)) > 10.0 and _deep(hb, c) < 0.05) else 1
	HorseBody.scramble = true
	_ok("H", held > 0, "(fault) a horse that does not scramble up a bank is caught in the river at %d places" % held)
	hb.free()


func _run() -> void:
	_rises()
	_words()
	_picture()
	_carries()
	print("test_we_water_unit: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## The river's height after `hours` of `state`.
func _after(ws: WeatherClimateSim, state: String, hours: int) -> float:
	for _h in hours:
		ws.set_weather_override(state)
		ws.step_hours(1)
	return WeatherActs.river01(ws)


func _rises() -> void:
	var ws := WeatherClimateSim.new(SEED, "temperate_meadow", 720, true)
	ws.apply_knobs({"time.start_season": "spring"})
	ws.ground_snow_bps = 0
	ws.ground_soak_bps = 0
	ws.ground_river_bps = 0
	var dry := _after(ws, "clear", 24)
	var one := _after(ws, "rain", 24)
	var two := _after(ws, "rain", 24)
	var fell := _after(ws, "clear", 48)
	_ok("R", WeatherActs.river_word(dry) == &"low" and WeatherActs.river_word(one) != &"low" and WeatherActs.river_word(two) == &"flood" and WeatherActs.river_word(fell) == &"low",
		"dry %.2f, a day's rain %.2f, two days' %.2f, two dry days after %.2f" % [dry, one, two, fell])
	ws.ground_snow_bps = 9000
	ws.ground_river_bps = 0
	var thaw := 0.0
	for _h in 48:
		thaw = maxf(thaw, _after(ws, "clear", 1))
	_ok("R", thaw > 0.1, "deep snow melting brings it up without rain: %.2f" % thaw)
	ws.apply_knobs({"time.start_season": "winter"})
	ws.ground_snow_bps = 0
	ws.ground_river_bps = 0
	var frost := _after(ws, "snow", 24)
	_ok("R", frost < 0.1, "falling snow does not: %.2f" % frost)
	ws.ground_river_bps = 9000
	ws.knob_consequences = 0.0
	_ok("R", WeatherActs.river01(ws) == 0.0, "the knob at 0: low for good")


func _words() -> void:
	var lo := WeatherActs.river_ways(0.0)
	var mid := WeatherActs.river_ways(0.5)
	var hi := WeatherActs.river_ways(1.0)
	_ok("W", lo["rise"] == 0.0 and lo["quick"] == 1.0 and lo["silt"] == 0.0 and mid["rise"] > 0.1 and hi["rise"] > mid["rise"] and hi["quick"] > mid["quick"] and hi["silt"] == 1.0,
		"low as drawn, then higher, faster, browner (%s, %s)" % [mid, hi])
	_ok("W", hi["rise"] <= RegionWater.RISE_M, "no higher than the sheet is made for (%.2f of %.2f)" % [hi["rise"], RegionWater.RISE_M])


## [cells where only the rule has water, only the picture has it, cells of both, of them at another level, edges of the sheet over
## lower ground] over tile `t` of the field at the pager's river. `lift`: what the material adds to the sheet.
func _compare(rg: RegionPager, f: RegionPageField, t: int, a: Array, lift: float) -> Array:
	var L := RegionWater.L
	var drawn := PackedFloat32Array()
	drawn.resize(L * L)
	drawn.fill(-1000.0)
	var skin := drawn.duplicate()          # the soft bank that is laid over the ground's steps: where it stands over the water, it is the bank
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var x0 := f.x0 + float(t % 8) * 64.0
	var z0 := f.z0 + float(t / 8) * 64.0
	for q in range(0, v.size(), 4):
		if c[q].a < 0.5:
			skin[roundi((v[q].z - z0) * 2.0) * L + roundi((v[q].x - x0) * 2.0)] = maxf(maxf(v[q].y, v[q + 1].y), maxf(v[q + 2].y, v[q + 3].y))
			continue
		if absf(n[q].y) < 0.5:
			continue
		var y := (v[q].y + v[q + 2].y) * 0.5 + lift * c[q].b      # at its middle: the river goes down over it
		for i in range(roundi((v[q].x - x0) * 2.0), roundi((v[q + 1].x - x0) * 2.0)):
			drawn[roundi((v[q].z - z0) * 2.0) * L + i] = y
	var where := ""
	var out: Array = [0, 0, 0, 0, 0]
	for j in L:
		for i in L:
			var x := x0 + (float(i) + 0.5) * 0.5
			var z := z0 + (float(j) + 0.5) * 0.5
			var hi := -1.0e9
			var lo := 1.0e9
			for q in 4:
				var y := f.surface_at(x + (0.12 if q & 1 else -0.12), z + (0.12 if q & 2 else -0.12))
				hi = maxf(hi, y)
				lo = minf(lo, y)
			var seen := drawn[j * L + i]
			var rule := rg.water_y(x, z)
			# A cell the waterline runs through (its ground within a step of the water) may be either; the rest may not.
			if is_finite(rule) and hi < rule - 0.3 and lo > -1.0e8:
				if seen < -999.0 and skin[j * L + i] > rule - 0.05:
					continue
				if seen < -999.0:
					out[0] += 1
					where = "(%.1f, %.1f) water %.2f ground %.2f..%.2f skin %.2f" % [x, z, rule, lo, hi, skin[j * L + i]]
				else:
					out[2] += 1
					out[3] += 1 if absf(seen - rule) > 0.011 else 0
			elif not is_finite(rule) and seen > hi + 0.3:
				out[1] += 1
			if seen > -999.0 and seen > hi and i > 0 and j > 0 and i < L - 1 and j < L - 1:
				for o: int in [-1, 1, -L, L]:
					if drawn[j * L + i + o] < -999.0:
						var nx := x + (0.5 * signf(o) if absi(o) == 1 else 0.0)
						var nz := z + (0.5 * signf(o) if absi(o) > 1 else 0.0)
						out[4] += 1 if maxf(f.surface_at(nx, nz), skin[j * L + i + o]) < seen - 0.1 else 0
	if int(out[0]) + int(out[4]) > 0 and told < 12:
		told += 1
		print("       tile %d: %s, first %s" % [t, out, where])
	return out


func _picture() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(SEED, &"temperate_meadow", true)
	var rg := RegionPager.new()
	var d := RegionDesign.new()
	# (of water, a swimmer and a horse, over one page of a river whose banks and fords the planted faults know: the last near country)
	d.country_rev = RegionSwitch.GROUNDED
	d.setup(bel, SEED, RegionDesign.make_plan(SEED, [], 0, {}, "?", RegionSwitch.GROUNDED), true)
	rg.design = d
	rg.bel = bel
	rg.water_flow = RegionWater.flow_of(d)
	# The river's page north of Belorgard's own.
	var mid := Vector2.INF
	for i in d._rx.size():
		var p := Vector2(d._rx[i], d._rz[i])
		if p.y < -400.0 and p.y > -640.0:
			mid = p
	var pid := RegionGrid.page_at(mid.x, mid.y)
	var f := RegionPageField.new()
	f.setup_page(d, pid, SEED)
	f.build_page()
	var pg := RegionPager.Page.new()
	pg.field = f
	pg.ready = true
	rg.pages[pid] = pg
	var tiles: Array = []
	var t0 := Time.get_ticks_msec()
	for t in 64:
		var a := RegionWater.tile(f, t, rg.water_flow)
		if not a.is_empty():
			tiles.append([t, a])
	print("     page %s: %d tiles of water in %d ms" % [pid, tiles.size(), Time.get_ticks_msec() - t0])
	for r: float in [0.0, 0.5, 1.0]:
		var w := WeatherActs.river_ways(r)
		rg.set_river(w["rise"], w["quick"], w["silt"])
		var sum: Array = [0, 0, 0, 0, 0]
		for ta: Array in tiles:
			var got := _compare(rg, f, ta[0], ta[1], rg.river_rise)
			for k in 5:
				sum[k] = int(sum[k]) + int(got[k])
		_ok("P", int(sum[2]) > 5000 and int(sum[0]) + int(sum[1]) + int(sum[3]) == 0 and int(sum[4]) * 500 < int(sum[2]),
			"river at %.1f: %d half metres of water in both; only the rule %d, only the picture %d, at another level %d; edges over lower ground %d" % [r, sum[2], sum[0], sum[1], sum[3], sum[4]])
		if r == 1.0:
			var bad: Array = [0, 0, 0, 0, 0]
			for ta: Array in tiles:
				var got := _compare(rg, f, ta[0], ta[1], 0.0)
				for k in 5:
					bad[k] = int(bad[k]) + int(got[k])
			_ok("P", int(bad[3]) > 5000, "(fault) a sheet that stays down while the rule rises: %d at another level" % bad[3])
			var plain := 0
			for ta: Array in tiles:
				var tops := _no_brim(f, ta[0], rg.water_flow)
				var got := _compare(rg, f, ta[0], tops, rg.river_rise)
				plain += int(got[0]) + int(got[4])
			_ok("P", plain > 100, "(fault) a sheet that ends where low water did: %d gaps at its banks" % plain)
	_horse(rg, RegionGrid.page_rect(pid))
	rg.set_river(0.45, 2.0, 1.0)
	# Belorgard and the lakes.
	var still := 0
	for lk: Dictionary in d.lakes:
		var lp: Vector2 = lk["pos"]
		still += 1 if rg.river_up(lp.x, lp.y) == 0.0 and rg.current(lp.x, lp.y) == Vector2.ZERO else 0
	_ok("P", rg.river_up(-82.0, -200.0) == 0.0 and rg.river_up(-80.0, 28.0) == 0.0 and still == d.lakes.size(), "Belorgard's river and pond and %d lakes keep their level" % still)
	var up := rg.river_up(mid.x, mid.y)
	_ok("P", absf(up - rg.river_rise) < 0.001 and up > 0.4, "the country's river has all of the rise (%.2f m)" % up)
	var quick := rg.current(mid.x, mid.y)
	rg.set_river(0.0, 1.0, 0.0)
	var slow := rg.current(mid.x, mid.y)
	var drawn := rg.water_flow.at(mid.x, mid.y)
	_ok("C", slow.is_equal_approx(drawn) and slow.length() > 0.5 and quick.is_equal_approx(slow * 2.0), "low %.2f m/s, in flood %.2f" % [slow.length(), quick.length()])
	_ok("C", rg.current(mid.x + 60.0, mid.y) == Vector2.ZERO, "none on dry land")
	rg.pages.clear()
	rg.free()


func _no_brim(f: RegionPageField, t: int, flow: WaterFlow) -> Array:
	var L := RegionWater.L
	var G := RegionWater.G
	var side := L + G * 2
	var tops := PackedFloat32Array()
	tops.resize(side * side)
	for j in side:
		for i in side:
			tops[j * side + i] = RegionWater.top(f, (t % 8) * L + i - G, (t / 8) * L + j - G)
	var d := f.landscape as RegionDesign
	return WaterSurface.mesh(f, tops, (t % 8) * L, (t / 8) * L, L, L, flow, Callable(), Callable(), Callable(), Callable(), Callable(), Callable(), RegionWater.share.bind(d))


func _run_of(_p: Vector3) -> Vector3:
	return Vector3(2.0, 0.0, 0.0)


func _bank_run(_p: Vector3) -> Vector3:
	return Vector3(0.5, 0.0, 0.0)


func _carries() -> void:
	var sc := SwimController.new()
	_ok("D", sc._drift(Vector3.ZERO, 1.5, 0.9, false) == Vector3.ZERO, "still water carries nobody")
	sc.current_query = _run_of
	var swim := sc._drift(Vector3.ZERO, 1.5, 0.9, false).x
	var thigh := sc._drift(Vector3.ZERO, 0.6, 0.6 / SwimController.BODY_HEIGHT, false).x
	var ankle := sc._drift(Vector3.ZERO, 0.3, 0.3 / SwimController.BODY_HEIGHT, false).x
	var held := sc._drift(Vector3.ZERO, 1.5, 0.9, true).x
	_ok("D", swim == 2.0 and thigh > 0.3 and thigh < 1.4 and ankle == 0.0 and held < swim * 0.5, "swimming %.2f m/s, to the thighs %.2f, ankles %.2f, by the bank %.2f" % [swim, thigh, ankle, held])
	sc.current_query = _bank_run
	_ok("D", sc._drift(Vector3.ZERO, 0.7, 0.7 / SwimController.BODY_HEIGHT, false) == Vector3.ZERO, "slack water leaves him standing")
