class_name WeRoadAhead
extends RefCounted
## What the weather has made of the road ahead (cloud WE, docs/cloud/we/road_ahead.md): which stretch of it lies deep in snow, in
## mud or in the mist of a morning, the hour at which that is over, and the way round it over the country's own roads. Pure: over
## the design's ways and the sim's own ground and forecast; nothing is kept but the net of the ways, and asking moves nothing.
## ValleyRoadAhead walks the world and says it. Numbers: "road_ahead" in data/world/weather_acts.json.

const SNOW := &"snow"
const MUD := &"mud"
const CLAY := &"clay"                 # mud that clings (WeatherActs.clings)
const MIST := &"mist"
const NONE := &""
const STEP_M := 12.0                 # the net has a point this often along every way
const JOIN_M := 7.0                  # ends of ways this near each other are one crossroads


static func num(key: String, d: float) -> float:
	return float((WeatherActs.rules().get("road_ahead", {}) as Dictionary).get(key, d))


# ------------------------------------------------------------------ the ground of a land, now and to come

## What makes the ways of a land hard, by its ground [soak, snow, ice, ...] (0..10000): the names and the sums are WeatherActs' own.
static func ground_trouble(g: PackedInt32Array, k: float, bid := "") -> StringName:
	if k <= 0.0:
		return NONE
	if float(g[1]) / 10000.0 >= num("snow_from", 0.35):
		return SNOW
	var c := WeatherActs.clings(bid) if bid != "" else 1.0
	return NONE if mud_of(g) * c < num("mud_from", 0.5) else (CLAY if c > 1.0 else MUD)


## WeatherActs.mud01 for a ground that is not the one under him.
static func mud_of(g: PackedInt32Array) -> float:
	if g[2] > 4000:
		return 0.0
	var lo := float(WeatherActs.rules().get("mud_from", 0.25))
	return clampf((float(g[0]) / 10000.0 - lo) / maxf(0.01, 1.0 - lo), 0.0, 1.0)


## The share of his pace `who` keeps on the unpaved ways of such a ground (WeatherActs.pace).
static func pace_of(g: PackedInt32Array, who: StringName, k: float, bid: String) -> float:
	var p: Dictionary = WeatherActs.rules().get("pace", {})
	var loss := maxf(minf(1.0, mud_of(g) * float((p.get("mud", {}) as Dictionary).get(String(who), 0.0)) * WeatherActs.clings(bid)),
		clampf(float(g[1]) / 10000.0, 0.0, 1.0) * float((p.get("snow", {}) as Dictionary).get(String(who), 0.0)))
	return maxf(float(p.get("floor", 0.4)), clampf(1.0 - loss * k, 0.0, 2.0))


## What stands on the ways of land `bid` now: SNOW, MUD, CLAY, MIST or NONE. The ground goes before the air: mist lifts by itself.
static func trouble(ws: WeatherClimateSim, bid: String) -> StringName:
	var k := WeatherActs.strength(ws)
	if k <= 0.0 or bid == "":
		return NONE
	var g := ground_trouble(ws.ground_seen(bid), k, bid)
	return g if g != NONE else (MIST if WeOpenSky.mist_over(ws, bid) >= 0.5 else NONE)


## The ground of land `bid` at the end of each of the next `hours` hours, [soak, snow, ice, pass, river] each, by the weather the sim
## itself will bring: the turns it foretells where he is, elsewhere the land's own. Nothing is changed by looking.
@warning_ignore("integer_division")
static func forecast(ws: WeatherClimateSim, bid: String, hours: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	if ws == null or bid == "" or not ws.systems_weather_enabled or ws.surface_precipitation_blocked:
		return out
	var now := ws.current_tick
	var here := bid == ws.surface_land()
	var turns: Array = []                 # [from this tick on, state]
	if here:
		turns.append([now, ws.weather_state])
		for t: Dictionary in ws.peek_turns(mini(12, ceili(float(hours) / 6.0) + 1)):
			turns.append([now + int(t["in_ticks"]), String(t["state"])])
		hours = mini(hours, 66)           # the live chain is foretold twelve turns far
	else:
		var b0 := now / 360
		var sts := ws.land_states(bid, b0, b0 + ceili(float(hours) / 6.0) + 1)
		for i in sts.size():
			turns.append([(b0 + i) * 360, ws._dried(sts[i])])
	var g := ws.ground_seen(bid)
	var keep := [ws.biome_id, ws.weather_state, ws._unseen, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_ice_bps, ws.ground_pass_bps, ws.ground_river_bps]
	ws.biome_id = bid
	ws._unseen = true
	ws.ground_soak_bps = g[0]
	ws.ground_snow_bps = g[1]
	ws.ground_ice_bps = g[2]
	ws.ground_pass_bps = g[3]
	var h0 := now / 60
	var at := now
	for h in range(1, hours + 1):
		var to := (h0 + h) * 60
		# A turn that falls inside the hour (a front that gives way after a border) cuts it, as the sim's own clock does.
		for t: Array in turns:
			if int(t[0]) > at and int(t[0]) < to:
				ws.weather_state = _state_at(turns, at)
				ws._step_ground(at, int(t[0]))
				at = int(t[0])
		ws.weather_state = _state_at(turns, at)
		ws._step_ground(at, to)
		at = to
		out.append(PackedInt32Array([ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_ice_bps, ws.ground_pass_bps, ws.ground_river_bps]))
	ws.biome_id = keep[0]
	ws.weather_state = keep[1]
	ws._unseen = keep[2]
	ws.ground_soak_bps = keep[3]
	ws.ground_snow_bps = keep[4]
	ws.ground_ice_bps = keep[5]
	ws.ground_pass_bps = keep[6]
	ws.ground_river_bps = keep[7]
	return out


static func _state_at(turns: Array, tick: int) -> String:
	var st := String((turns[0] as Array)[1])
	for t: Array in turns:
		if int(t[0]) <= tick:
			st = String(t[1])
	return st


## In how many hours the ways of land `bid` are good again and stay so for `hold_h`: -1 when that lies past the forecast.
static func over_in_h(ws: WeatherClimateSim, bid: String, kind: StringName) -> float:
	if kind == MIST:
		var hrs: Array = WeOpenSky.rules("mist").get("hours", [4.0, 5.5, 8.0, 10.0])
		return maxf(0.0, (float(hrs[2]) + float(hrs[3])) * 0.5 - float(posmod(ws.current_tick, 1440)) / 60.0)
	var k := WeatherActs.strength(ws)
	return _good_from(ws, forecast(ws, bid, int(num("forecast_h", 72.0))), func(g: PackedInt32Array) -> bool: return ground_trouble(g, k, bid) == NONE)


## In how many hours the river is out of flood (`word` &"flood") or low again (&"high"), and stays so: -1 past the forecast.
static func river_falls_in_h(ws: WeatherClimateSim, word: StringName) -> float:
	var under := WeatherActs.river_num("flood", 0.65) if word == &"flood" else WeatherActs.river_num("high", 0.3)
	var k := minf(1.0, ws.knob_consequences)
	return _good_from(ws, forecast(ws, ws.surface_land(), int(num("forecast_h", 72.0))), func(g: PackedInt32Array) -> bool: return float(g[4]) / 10000.0 * k < under)


static func _good_from(ws: WeatherClimateSim, days: Array[PackedInt32Array], good: Callable) -> float:
	var hold := int(num("hold_h", 6.0))
	var run := 0
	for i in days.size():
		run = run + 1 if bool(good.call(days[i])) else 0
		if run >= hold:
			return float(i + 2 - hold) - float(posmod(ws.current_tick, 60)) / 60.0
	return -1.0


# ------------------------------------------------------------------ the net of the ways

class Net extends RefCounted:
	var star := AStar2D.new()            # every way of the country, a point each STEP_M; a point's weight is how bad it is
	var land := PackedStringArray()      # the land each point lies in
	var town := PackedInt32Array()       # the town (its row in `towns`) a point stands in, -1 none
	var towns: Array = []                # [{sid, name, pos, radius}]
	var bridges := PackedVector2Array()  # where the country's rivers can be crossed dry, Belorgard's own bridge among them


## The net of a design. `home`: the land the basin wears.
static func net_of(d: RegionDesign, home: String) -> Net:
	var n := Net.new()
	for h: Dictionary in d.plan["hamlets"]:
		var hub := bool(h["hub"])
		n.towns.append({"sid": int(h["settlement_id"]), "name": String(h["name"]), "pos": h["pos"], "radius": 54.0 if hub else float(h["radius_m"])})
	for b: Dictionary in d.plan["bridges"]:
		n.bridges.append(b["pos"])
	var cells := {}
	var ids: Array = d.road_splines.keys()
	ids.sort()
	for id: Variant in ids:
		var poly: PackedVector2Array = d.road_splines[id]
		var last := -1
		var run := 0.0
		for i in poly.size():
			var ends := i == 0 or i == poly.size() - 1
			if i > 0:
				var a := poly[i - 1]
				var b := poly[i]
				var len_ab := a.distance_to(b)
				var s := STEP_M - run
				while s < len_ab - 0.01:
					last = _point(d, n, cells, a.lerp(b, s / len_ab), last, home)
					s += STEP_M
				run = len_ab - (s - STEP_M)
			if ends:
				last = _point(d, n, cells, poly[i], last, home)
				run = 0.0
	# Ways that meet: a point joins those of other ways round it.
	for p in n.land.size():
		var at := n.star.get_point_position(p)
		var c := Vector2i((at / JOIN_M).floor())
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for q: int in cells.get(c + Vector2i(dx, dz), []):
					if q > p and at.distance_to(n.star.get_point_position(q)) <= JOIN_M and not n.star.are_points_connected(p, q):
						n.star.connect_points(p, q)
	return n


static func _point(d: RegionDesign, n: Net, cells: Dictionary, at: Vector2, last: int, home: String) -> int:
	var id := n.land.size()
	n.star.add_point(id, at)
	n.land.append(home if maxf(absf(at.x), absf(at.y)) <= RegionDesign.HALF_B else d.biome_at(at.x, at.y))
	var t := -1
	for i in n.towns.size():
		if at.distance_to(n.towns[i]["pos"]) <= float(n.towns[i]["radius"]):
			t = i
	n.town.append(t)
	var c := Vector2i((at / JOIN_M).floor())
	if not cells.has(c):
		cells[c] = []
	(cells[c] as Array).append(id)
	if last >= 0:
		n.star.connect_points(last, id)
	return id


## The way he is on, on along `way` as straight as it goes: the points of the net from the one by him, to the next town or its end.
## Empty when he is on no way or stands across it.
static func along(n: Net, at: Vector2, way: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	if n.land.is_empty() or way.length() < 0.1:
		return out
	var p := n.star.get_closest_point(at)
	if n.star.get_point_position(p).distance_to(at) > num("on_way_m", 14.0):
		return out
	var dir := way.normalized()
	var from_town := n.town[p]
	var seen := {p: true}
	out.append(p)
	while out.size() < 4000:
		var best := -1
		var turn := 0.2 if out.size() == 1 else -0.4          # he looks along it; later a sharp bend is still the way
		var here := n.star.get_point_position(p)
		for q: int in n.star.get_point_connections(p):
			if seen.has(q):
				continue
			var v := n.star.get_point_position(q) - here
			var c := v.normalized().dot(dir) if v.length() > 0.5 else 0.5
			if c > turn:
				turn = c
				best = q
		if best < 0:
			break
		for q: int in n.star.get_point_connections(p):       # a crossroads' other points are not gone back to
			seen[q] = true
		# The direction is the last few points' own, so that a joint of two ways does not throw it.
		out.append(best)
		seen[best] = true
		var back := n.star.get_point_position(out[maxi(0, out.size() - 4)])
		p = best
		dir = (n.star.get_point_position(p) - back).normalized()
		if n.town[p] < 0:
			from_town = -1
		elif n.town[p] != from_town:
			break                                  # the next town
	return out


## How long a run of points is (m).
static func length(n: Net, ids: PackedInt32Array) -> float:
	var m := 0.0
	for i in range(1, ids.size()):
		m += n.star.get_point_position(ids[i - 1]).distance_to(n.star.get_point_position(ids[i]))
	return m


## The first bad stretch on `path` within far_m: {kind, land, m (how far its edge), i, j (its points in the path), long}, or {}.
## `bad`: land -> what stands on its ways (`trouble`). A town's own streets are none.
static func stretch(n: Net, path: PackedInt32Array, bad: Callable) -> Dictionary:
	var m := 0.0
	for i in range(1, path.size()):
		m += n.star.get_point_position(path[i - 1]).distance_to(n.star.get_point_position(path[i]))
		if m > num("far_m", 640.0):
			break
		if n.town[path[i]] >= 0:
			continue
		var land := n.land[path[i]]
		var kind: StringName = bad.call(land)
		if kind == NONE:
			continue
		if land == n.land[path[0]]:              # he stands in that land: his feet know
			return {}
		var j := i
		while j + 1 < path.size() and n.town[path[j + 1]] < 0 and StringName(bad.call(n.land[path[j + 1]])) == kind:
			j += 1
		var long := length(n, path.slice(i, j + 1))
		if long >= num("least_m", 60.0):
			return {"kind": kind, "land": land, "m": m, "i": i, "j": j, "long": long}
	return {}


## A way round stretch `s` of `path` to the town the path comes to: {town (its row), m, path_m, via (a town's row it passes, or -1),
## fork (where it leaves the way he is on), toward (a point some way along it), back (it begins behind him)}, or {} when there is
## none worth the riding. All ways that are bad now count as bad on it, whatever lies on them.
static func round_way(n: Net, path: PackedInt32Array, bad: Callable) -> Dictionary:
	var goal := path[path.size() - 1]
	if n.town[goal] < 0:
		return {}
	var kinds := {}
	for p in n.land.size():
		var l := n.land[p]
		if not kinds.has(l):
			kinds[l] = StringName(bad.call(l)) != NONE
		n.star.set_point_weight_scale(p, num("bad_weight", 8.0) if kinds[l] and n.town[p] < 0 else 1.0)
	var other := n.star.get_id_path(path[0], goal)
	if other.is_empty():
		return {}
	var got := PackedInt32Array()
	for q in other:
		got.append(q)
	var straight := length(n, path)
	var m := length(n, got)
	if m > straight * num("round_most", 3.0) or bad_m(n, got, kinds) > bad_m(n, path, kinds) * num("round_left", 0.25):
		return {}
	var on := {}
	for p in path:
		on[p] = true
	var f := 0
	while f + 1 < got.size() and on.has(got[f + 1]):
		f += 1
	var k := f
	var run := 0.0
	while k + 1 < got.size() and run < 150.0:
		run += n.star.get_point_position(got[k]).distance_to(n.star.get_point_position(got[k + 1]))
		k += 1
	var via := -1
	for p in got:
		var t := n.town[p]
		if t >= 0 and t != n.town[goal] and t != n.town[path[0]] and via < 0:
			via = t
	for p in path:
		if via >= 0 and n.town[p] == via:
			via = -1
	return {"town": n.town[goal], "m": m, "path_m": straight, "via": via, "fork": n.star.get_point_position(got[f]), "toward": n.star.get_point_position(got[k]),
		"back": f == 0, "path": got}


## The road from the last good ground before stretch `s` of `path` to the first beyond it; empty when it does not come out into the good.
static func across(n: Net, path: PackedInt32Array, s: Dictionary, bad: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	var j := int(s["j"]) + 1
	if j < path.size() and StringName(bad.call(n.land[path[j]])) == NONE:
		for k in range(int(s["i"]) - 1, j + 1):
			out.append(n.star.get_point_position(path[k]))
	return out


## The numbers for whoever reckons on a worker: read on the main thread and handed over.
static func numbers() -> Dictionary:
	return (WeatherActs.rules()["road_ahead"] as Dictionary).duplicate(true)


## Round a bad stretch off the road, over open ground, from the first point of `line` (`across`) to its last: {m, path_m (the road's
## own way there), side (the point farthest from the road), from, to, path: PackedVector2Array}, or {}. By land that is not in `bad`
## (land -> true), dry, no steeper than a horse takes, inside the country; looked over again every few metres before it is told.
## Any thread: it reads the design and what it is given (`nums`: `numbers`).
static func round_open(d: RegionDesign, line: PackedVector2Array, bad: Dictionary, nums: Dictionary) -> Dictionary:
	if line.size() < 3:
		return {}
	var a := line[0]
	var b := line[line.size() - 1]
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(float(nums["open_aside_m"])).intersection(d.playable().grow(-30.0))
	var cell := maxf(30.0, maxf(box.size.x, box.size.y) / 60.0)
	if cell > 48.0 or not box.has_point(a) or not box.has_point(b):
		return {}
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, int(box.size.x / cell) + 1, int(box.size.y / cell) + 1)
	g.cell_size = Vector2(cell, cell)
	g.offset = box.position
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var w := g.region.size.x
	var xs := PackedFloat64Array()
	var zs := PackedFloat64Array()
	for y in g.region.size.y:
		for x in w:
			xs.append(box.position.x + cell * float(x))
			zs.append(box.position.y + cell * float(y))
	var hs := d.design_heights(xs, zs)
	var steep := float(nums["open_grade"]) * cell
	for y in g.region.size.y:
		for x in w:
			var k := y * w + x
			var up := 0.0
			if x > 0:
				up = absf(hs[k] - hs[k - 1])
			if y > 0:
				up = maxf(up, absf(hs[k] - hs[k - w]))
			if bad.has(d.biome_at(xs[k], zs[k])):
				g.set_point_weight_scale(Vector2i(x, y), float(nums["bad_weight"]))
			if up > steep or d._query_river_info(xs[k], zs[k]).x < cell * 0.75:
				g.set_point_solid(Vector2i(x, y))
	var from := Vector2i(((a - box.position) / cell).round()).clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)
	var to := Vector2i(((b - box.position) / cell).round()).clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)
	g.set_point_solid(from, false)
	g.set_point_solid(to, false)
	var got := g.get_point_path(from, to)
	if got.size() < 3:
		return {}
	got[0] = a
	got[got.size() - 1] = b
	var road := look_over(d, line, bad, nums)
	var seen := look_over(d, got, bad, nums)
	if not bool(seen["fit"]) or float(seen["m"]) > maxf(float(road["m"]) * float(nums["round_most"]), 300.0) or float(seen["bad_m"]) > float(road["bad_m"]) * float(nums["round_left"]):
		return {}
	var side := got[0]
	var most := -1.0
	for q in got:
		var off := absf((q - a).dot((b - a).normalized().orthogonal()))
		if off > most:
			most = off
			side = q
	return {"m": seen["m"], "path_m": road["m"], "side": side, "from": a, "to": b, "path": got}


## A line over the land every six metres: {m, bad_m (in lands that are bad now), fit (dry, and nowhere too steep)}.
static func look_over(d: RegionDesign, line: PackedVector2Array, bad: Dictionary, nums: Dictionary) -> Dictionary:
	var out := {"m": 0.0, "bad_m": 0.0, "fit": true, "why": ""}
	var was := NAN
	for i in range(1, line.size()):
		var l := line[i - 1].distance_to(line[i])
		var parts := maxi(1, ceili(l / 6.0))
		for u in parts:
			var q := line[i - 1].lerp(line[i], float(u + 1) / float(parts))
			var h := d.design_height(q.x, q.y)
			if d.water_at(q.x, q.y) > h + 0.1:
				out["fit"] = false
				out["why"] = "water at %s" % str(q.round())
			if is_finite(was) and absf(h - was) > l / float(parts) * float(nums["open_steep"]):
				out["fit"] = false
				out["why"] = "steep at %s" % str(q.round())
			was = h
			out["bad_m"] = float(out["bad_m"]) + (l / float(parts) if bad.has(d.biome_at(q.x, q.y)) else 0.0)
		out["m"] = float(out["m"]) + l
	return out


static func bad_m(n: Net, ids: PackedInt32Array, kinds: Dictionary) -> float:
	var m := 0.0
	for i in range(1, ids.size()):
		if bool(kinds.get(n.land[ids[i]], false)) and n.town[ids[i]] < 0:
			m += n.star.get_point_position(ids[i - 1]).distance_to(n.star.get_point_position(ids[i]))
	return m


## The nearest bridge to `at`: its place, or INF where the country has none.
static func bridge_near(n: Net, at: Vector2) -> Vector2:
	var best := Vector2.INF
	for b in n.bridges:
		if not best.is_finite() or at.distance_to(b) < at.distance_to(best):
			best = b
	return best
