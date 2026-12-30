extends SceneTree
## Cloud WE, the road ahead in this weather, without a journey (docs/cloud/we/road_ahead.md), over four countries.
##   N  the net of the ways: every town is reached from every other, and no way of it goes through a river but at a bridge
##   F  the hour that is named is the hour that comes: the ground foretold is the ground that lies there when the clock is run on,
##      where he is and (within three hours) in a land nobody is in; the river the same; looking moves nothing. (fault) a forecast that holds
##      today's sky for good names another hour
##   R  a way round goes from where he is to the town of his road, step by step on real ways, with little of the bad ground on it.
##      (fault) the straight road, taken for a way round, is caught
##   C  clay holds a wheel more than other mud, by the land's own data, and is told as such
##   J  when the hour turns in the middle of a search on a worker, the frame does not wait for it
##   T  a stretch is told before he is in it, never where he stands, never in a town; with weather.consequences 0 nothing
##   M  the mist over a marsh is seen from outside it at dawn, is gone at the hour named, and stands in the land when he comes in
##   W  every word is whole: nothing left in braces, the time names the part of the day the hour lies in
## godot --headless --path game --script res://tests/we/test_we_road_ahead.gd

const RegionWater := preload("res://world/region/region_water.gd")
const Probe := preload("res://world/region/tools/road_water_probe.gd")
const SEEDS := [1, 5, 11, 15]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, detail := "") -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s %s %s%s" % ["PASS" if cond else "FAIL", id, what, "  [" + detail + "]" if detail != "" else ""])


func _run() -> void:
	_forecast()
	_mist()
	_words()
	_ring()
	var rounds := 0
	for row: Array in [[1, 0], [5, 0], [11, 0], [15, 0], [15, RegionSwitch.WIDE]]:
		var sd: int = row[0]
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd, &"temperate_meadow", true)
		var d := RegionDesign.new()
		d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}, "?", int(row[1])), true)
		var t0 := Time.get_ticks_usec()
		var n := WeRoadAhead.net_of(d, "temperate_meadow")
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		_net(sd, d, n, ms)
		rounds += _rounds(sd, d, n)
	_ok("R", rounds >= 20, "ways round are found in these countries", str(rounds))
	print("WE ROAD AHEAD: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ the net

func _net(sd: int, d: RegionDesign, n: WeRoadAhead.Net, ms: float) -> void:
	var at := []
	for t in n.towns.size():
		at.append(n.town.find(t))
	var cut := 0
	for t in n.towns.size():
		if int(at[t]) < 0 or n.star.get_id_path(int(at[0]), int(at[t])).is_empty():
			cut += 1
	_ok("N", cut == 0 and n.towns.size() >= 4, "seed %d: every town is reached by road" % sd, "%d points, %d towns, %.0f ms" % [n.land.size(), n.towns.size(), ms])
	var wet := 0
	for p in n.land.size():
		for q: int in n.star.get_point_connections(p):
			var mid := (n.star.get_point_position(p) + n.star.get_point_position(q)) * 0.5
			if q > p and maxf(absf(mid.x), absf(mid.y)) > RegionDesign.HALF_B and d._query_river_info(mid.x, mid.y).x < 0.0 \
					and RegionWater.share(mid.x, mid.y, d) > 0.0 and WeRoadAhead.bridge_near(n, mid).distance_to(mid) > 30.0:
				wet += 1
	var pr := Probe.probe(d)
	_ok("N", int(pr["wet"]) == 0 and int(pr["points"]) > 500, "seed %d: no road crosses water but on a bridge (no ford)" % sd, str(pr).left(220))
	var i := 0
	while maxf(absf(d._rx[i]), absf(d._rz[i])) > d.half - 40.0:
		i += 1
	_ok("N", int(Probe.probe(d, Vector2(d._rx[i], d._rz[i]))["wet"]) == int(pr["wet"]) + 1, "seed %d: (fault) a road laid through the river is caught" % sd)
	_ok("N", wet == 0, "seed %d: none of it goes through a river but at a bridge" % sd, "%d of %d bridges" % [wet, n.bridges.size()])


## A town, a fork, two roads to the other town: one through the bad land, one that goes round it.
func _ring() -> void:
	var n := WeRoadAhead.Net.new()
	n.towns = [{"sid": 0, "name": "A", "pos": Vector2.ZERO, "radius": 10.0}, {"sid": 0, "name": "B", "pos": Vector2(480, 0), "radius": 10.0}]
	var at: Array[Vector2] = []
	for i in 41:
		at.append(Vector2(float(i) * 12.0, 0.0))
	for i in range(1, 60):                                  # from the point at 60 m, round by the south, to the point at 420 m
		var t := float(i) / 60.0
		at.append(Vector2(lerpf(60.0, 420.0, t), sin(t * PI) * 190.0))
	for i in at.size():
		n.star.add_point(i, at[i])
		n.land.append("fen" if i > 10 and i < 30 else "steppe")
		n.town.append(0 if i == 0 else (1 if i == 40 else -1))
		if i > 0 and i != 41:
			n.star.connect_points(i - 1, i)
	n.star.connect_points(5, 41)
	n.star.connect_points(at.size() - 1, 35)
	var bad := func(l: String) -> StringName: return WeRoadAhead.MUD if l == "fen" else WeRoadAhead.NONE
	var path := WeRoadAhead.along(n, Vector2(14, 0), Vector2.RIGHT)
	var s := WeRoadAhead.stretch(n, path, bad)
	var r := WeRoadAhead.round_way(n, path, bad)
	_ok("R", path[-1] == 40 and int(n.town[path[-1]]) == 1 and s.get("land", "") == "fen" and absf(float(s["m"]) - 120.0) < 13.0, "a road through a fen to the next town", str(s))
	_ok("R", not r.is_empty() and (r["fork"] as Vector2).distance_to(Vector2(60, 0)) < 1.0 and (r["toward"] as Vector2).y > 60.0 and not bool(r["back"]), "the road that forks before it goes round", str(r).left(200))
	# the hour turns while a worker still looks for a way over the land: the old search is let go, no frame waits for it
	var ra := ValleyRoadAhead.new()
	var gate := Semaphore.new()
	ra._bad_for = "this hour"
	ra._open_for = "the hour before"
	ra._task = WorkerThreadPool.add_task(func() -> void: gate.wait(), false, "a slow search")
	var opened := [false]
	var help := Thread.new()                # were it waited for, the gate would be opened only after three seconds
	help.start(func() -> void:
		OS.delay_msec(3000)
		opened[0] = true
		gate.post())
	ra._open_way(n, path, s, bad, false)
	_ok("J", not opened[0] and ra._left.size() == 1 and ra._task == -1, "a search nobody asks for any more is not waited for", str(ra._left.size()))
	help.wait_to_finish()
	while not WorkerThreadPool.is_task_completed(ra._left[0]):
		OS.delay_msec(5)
	ra._clear_left()
	_ok("J", ra._left.is_empty(), "and is cleared away when it is done")
	n.star.disconnect_points(5, 41)
	_ok("R", WeRoadAhead.round_way(n, path, bad).is_empty(), "(fault) with that road cut there is none")


## Every road of the country, from many places on it, with each land in turn bad: what is told, and the way round by road or over the land.
func _rounds(sd: int, d: RegionDesign, n: WeRoadAhead.Net) -> int:
	var got := 0
	var roads := 0
	var told := 0
	var wrong: Array[String] = []
	var fault := 0
	var worst := 0.0
	var lands := {}
	for l in n.land:
		lands[l] = true
	var tried := {}
	for p in range(0, n.land.size(), 5):
		if n.town[p] >= 0:
			continue
		var from := n.star.get_point_position(p)
		for q: int in n.star.get_point_connections(p):
			var path := WeRoadAhead.along(n, from, n.star.get_point_position(q) - from)
			for land: String in lands:
				var bad := func(l: String) -> StringName: return WeRoadAhead.SNOW if l == land else WeRoadAhead.NONE
				var s := WeRoadAhead.stretch(n, path, bad)
				if s.is_empty():
					continue
				told += 1
				if n.land[path[0]] == land or n.land[path[int(s["i"])]] != land or n.town[path[int(s["i"])]] >= 0 or float(s["m"]) > 640.0:
					wrong.append("a stretch where he stands or in a town")
				var key := "%d %d" % [path[int(s["i"])], path[int(s["j"])]]
				if tried.has(key) or tried.size() > 160:
					continue
				tried[key] = true
				var r := WeRoadAhead.round_way(n, path, bad)
				if not r.is_empty():
					roads += 1
					var why := _amiss(n, path, r["path"], land)
					if why != "":
						wrong.append(why)
				var t0 := Time.get_ticks_usec()
				var road := WeRoadAhead.across(n, path, s, bad)
				var o := WeRoadAhead.round_open(d, road, {land: true}, WeRoadAhead.numbers())
				worst = maxf(worst, float(Time.get_ticks_usec() - t0) / 1000.0)
				if o.is_empty():
					continue
				got += 1
				# walked over again, closer than the rule looked: dry, never a wall, and little of it in that land
				var line: PackedVector2Array = o["path"]
				var bad_w := 0.0
				for i in range(1, line.size()):
					var parts := maxi(1, ceili(line[i - 1].distance_to(line[i]) / 2.0))
					for u in parts:
						var at := line[i - 1].lerp(line[i], float(u) / float(parts))
						if d.water_at(at.x, at.y) > d.sample_height(at.x, at.y) + 0.35:
							wrong.append("water on it at %s" % str(at.round()))
						bad_w += line[i - 1].distance_to(line[i]) / float(parts) if d.biome_at(at.x, at.y) == land else 0.0
				if bad_w > float(s["long"]) * 0.3:
					wrong.append("%.0f m of the same snow" % bad_w)
				if line[0].distance_to(n.star.get_point_position(path[int(s["i"]) - 1])) > 1.0 or line[-1].distance_to(n.star.get_point_position(path[int(s["j"]) + 1])) > 1.0:
					wrong.append("it does not come back to the road")
				if float(WeRoadAhead.look_over(d, road, {land: true}, WeRoadAhead.numbers())["bad_m"]) > float(s["long"]) * 0.3:
					fault += 1
	_ok("T", told > 0 and wrong.is_empty(), "seed %d: what is told lies before him, and every way round is one" % sd, "%d stretches (%d looked over), %d by road, %d over the land, %.1f ms at the longest %s" % [told, tried.size(), roads, got, worst, str(wrong.slice(0, 3))])
	if got > 0:
		_ok("R", fault == got, "seed %d: (fault) the road itself, taken for a way round, is caught" % sd, "%d of %d" % [fault, got])
	return got + roads


func _amiss(n: WeRoadAhead.Net, path: PackedInt32Array, other: PackedInt32Array, land: String) -> String:
	if other[0] != path[0] or n.town[other[-1]] != n.town[path[-1]]:
		return "it does not lead there"
	for i in range(1, other.size()):
		if not n.star.are_points_connected(other[i - 1], other[i]) or n.star.get_point_position(other[i - 1]).distance_to(n.star.get_point_position(other[i])) > 14.0:
			return "a gap in it"
	var kinds := {land: true}
	if WeRoadAhead.bad_m(n, other, kinds) > WeRoadAhead.bad_m(n, path, kinds) * 0.26:
		return "the same snow on it"
	return ""


# ------------------------------------------------------------------ the hours

func _sim(land: String, sd: int, day: int, hour: int) -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(sd, land, day * 1440 + hour * 60 + 17, true)
	ws._season_offset = 0
	ws._sync_calendar_from_tick()
	ws.prime_ground()
	ws.step_day(4)
	return ws


func _ground(ws: WeatherClimateSim) -> PackedInt32Array:
	return PackedInt32Array([ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_ice_bps, ws.ground_pass_bps, ws.ground_river_bps])


func _forecast() -> void:
	var off := 0
	var moved := 0
	var hours := 0
	var named := 0
	var late := 0
	var fooled := 0
	var rivers := 0
	var river_off := 0
	for sd: int in SEEDS:
		for land: String in ["fen", "highland_moor", "alpine", "badlands"]:
			for day: int in [10, 60, 100, 200, 280, 330]:
				var ws := _sim(land, sd, day, 9)
				var was := var_to_str(ws.export_state_dict(true))
				var f := WeRoadAhead.forecast(ws, land, 48)
				var bad := WeRoadAhead.trouble(ws, land)
				var over := WeRoadAhead.over_in_h(ws, land, bad) if bad in [WeRoadAhead.SNOW, WeRoadAhead.MUD, WeRoadAhead.CLAY] else -1.0
				var rv := WeatherActs.river_state(ws)
				var falls := WeRoadAhead.river_falls_in_h(ws, rv) if rv != &"low" else -1.0
				moved += 0 if var_to_str(ws.export_state_dict(true)) == was else 1
				var lazy := _lazy(ws, land, bad)
				var good_h := -1
				var low_h := -1
				for h in 72:
					ws.advance_to_tick((floori(float(ws.current_tick) / 60.0) + 1) * 60)
					if h < f.size():
						hours += 1
						off += 0 if _ground(ws) == f[h] else 1
					if WeRoadAhead.ground_trouble(_ground(ws), 1.0, land) != WeRoadAhead.NONE:
						good_h = -1
					elif good_h < 0:
						good_h = h + 1
					if over >= 0.0 and h + 1 == roundi(over + 17.0 / 60.0) + 5:
						named += 1
						late += 0 if good_h == h + 1 - 5 else 1
						fooled += 0 if absf(lazy - over) < 2.0 else 1
					var now_low := WeatherActs.river01(ws) < WeatherActs.river_num("flood" if rv == &"flood" else "high", 0.3)
					low_h = -1 if not now_low else (h + 1 if low_h < 0 else low_h)
					if falls >= 0.0 and h + 1 == roundi(falls + 17.0 / 60.0) + 5:
						rivers += 1
						river_off += 0 if low_h == h + 1 - 5 else 1
	_ok("F", hours > 1000 and off == 0, "the ground foretold is the ground that comes, hour by hour", "%d of %d hours off" % [off, hours])
	_ok("F", moved == 0, "and looking moves nothing", str(moved))
	_ok("F", named >= 8 and late == 0, "at the hour named the road is good, and not an hour before", "%d named, %d wrong" % [named, late])
	_ok("F", fooled * 2 >= named, "(fault) a forecast that holds today's sky names another hour", "%d of %d" % [fooled, named])
	_ok("F", rivers >= 4 and river_off == 0, "the river falls at the hour named", "%d named, %d wrong" % [rivers, river_off])
	# a land nobody is in
	var seen := 0
	var far := 0
	for sd: int in SEEDS:
		for land: String in ["fen", "highland_moor", "alpine"]:
			for day: int in [20, 75, 290, 340]:
				var ws := _sim("temperate_meadow", sd, day, 9)
				var bad := WeRoadAhead.trouble(ws, land)
				if not (bad in [WeRoadAhead.SNOW, WeRoadAhead.MUD, WeRoadAhead.CLAY]):
					continue
				var over := WeRoadAhead.over_in_h(ws, land, bad)
				if over < 4.0:
					continue
				seen += 1
				ws.advance_ticks(int((over - 3.0) * 60.0))
				var before := WeRoadAhead.ground_trouble(ws.ground_seen(land), 1.0, land)
				ws.advance_ticks(6 * 60)
				if before == WeRoadAhead.NONE or WeRoadAhead.ground_trouble(ws.ground_seen(land), 1.0, land) != WeRoadAhead.NONE:
					far += 1
	_ok("F", seen >= 4 and far * 10 <= seen, "in a land seen from afar it holds within three hours", "%d of %d off" % [far, seen])


## What a forecast would say that thinks today's weather stays.
func _lazy(ws: WeatherClimateSim, land: String, bad: StringName) -> float:
	if bad == WeRoadAhead.NONE:
		return -1.0
	var twin := WeatherClimateSim.new(ws.world_seed, land, ws.current_tick, true)
	twin.import_state_dict(ws.export_state_dict(true), true)
	for h in 66:
		twin.hold_to_tick(twin.current_tick + 60)
		if WeRoadAhead.ground_trouble(_ground(twin), 1.0, land) == WeRoadAhead.NONE:
			return float(h + 1)
	return -1.0


# ------------------------------------------------------------------ mist

func _mist() -> void:
	var seen := 0
	var in_it := 0
	var gone := 0
	var capped := 0
	for sd: int in SEEDS:
		for day in range(20, 50):
			var ws := WeatherClimateSim.new(sd, "temperate_meadow", day * 1440 + 6 * 60 + 30, true)
			ws._season_offset = 0
			ws._sync_calendar_from_tick()
			ws.prime_ground()
			if WeOpenSky.mist_over(ws, "fen") < 0.5:
				continue
			seen += 1
			var over := WeRoadAhead.over_in_h(ws, "fen", WeRoadAhead.MIST)
			capped += 1 if WeOpenSky.seen_over(ws, "fen") == "fog" or WeatherActs.state(ws) == "fog" else 0
			var there := WeatherClimateSim.new(sd, "fen", ws.current_tick, true)
			there._season_offset = 0
			there._sync_calendar_from_tick()
			there.weather_state = ws.land_state_now("fen")
			there._recompute_microclimate(0)
			in_it += 1 if WeOpenSky.mist01(there) >= 0.5 else 0
			ws.advance_ticks(int(over * 60.0) + 5)
			gone += 1 if WeOpenSky.mist_over(ws, "fen") < 0.5 else 0
	_ok("M", seen >= 5 and in_it * 10 >= seen * 9, "the marsh's mist is seen from outside, and is there", "%d mornings, %d there" % [seen, in_it])
	_ok("M", capped == seen, "it stands over the land for who looks that way", "%d of %d" % [capped, seen])
	_ok("M", gone == seen, "it is gone at the hour named", "%d of %d" % [gone, seen])
	var noon := WeatherClimateSim.new(1, "temperate_meadow", 30 * 1440 + 720, true)
	_ok("M", WeOpenSky.mist_over(noon, "fen") == 0.0, "(fault) no mist at noon")
	var ws2 := _sim("alpine", 1, 330, 9)
	var was := WeRoadAhead.trouble(ws2, "alpine")
	ws2.knob_consequences = 0.0
	_ok("T", was == WeRoadAhead.SNOW and WeRoadAhead.trouble(ws2, "alpine") == WeRoadAhead.NONE, "with weather.consequences 0 no road is bad", str(was))
	ws2.knob_consequences = 1.0
	for who: StringName in [WeatherActs.FOOT, WeatherActs.MOUNT, WeatherActs.HAUL]:
		_ok("T", is_equal_approx(WeRoadAhead.pace_of(ws2.ground_seen("alpine"), who, 1.0, "alpine"), WeatherActs.pace(ws2, who)), "the pace is WeatherActs' own", String(who))


	# the clay road: the same rain on two lands, one of which has clay
	var day := _sim("badlands", 1, 40, 9)
	var fen := _sim("fen", 1, 40, 9)
	for ws3: WeatherClimateSim in [day, fen]:
		ws3.ground_snow_bps = 0
		ws3.ground_ice_bps = 0
		ws3.ground_soak_bps = 6000        # (5000 until wet earth was no mud before 0.7: clay is there at half of that)
	var c := WeatherActs.pace(day, WeatherActs.HAUL)
	var m := WeatherActs.pace(fen, WeatherActs.HAUL)
	_ok("C", c < m - 0.1 and WeRoadAhead.trouble(day, "badlands") == WeRoadAhead.CLAY and WeRoadAhead.trouble(fen, "fen") == WeRoadAhead.NONE,
		"the same rain: clay holds a cart where other soil lets it by", "x%.2f on clay, x%.2f" % [c, m])
	_ok("C", is_equal_approx(WeRoadAhead.pace_of(day.ground_seen("badlands"), WeatherActs.HAUL, 1.0, "badlands"), c), "and it is told as it is felt")
	_ok("C", not is_equal_approx(WeRoadAhead.pace_of(day.ground_seen("badlands"), WeatherActs.HAUL, 1.0, "fen"), c), "(fault) clay taken for any soil is caught")


# ------------------------------------------------------------------ words

func _words() -> void:
	var s := ValleySession.new()
	s.weather_sim = WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var bad: Array[String] = []
	for hour: int in [0, 6, 11, 16, 22]:
		s.weather_sim.current_tick = 40 * 1440 + hour * 60
		for h in range(1, 71):
			var w := ValleyRoadAhead.by_when(s, float(h))
			var at := posmod(hour + h, 24)
			var part := ""
			for p: String in ["morning", "noon", "evening", "tonight", "afternoon"]:
				if w.contains(p):
					part = p
			var fits := part == "" or part == "morning" and at >= 5 and at < 10 or part == "tonight" and (at >= 21 or at < 5) or part == "noon" and at >= 10 and at < 13 \
				or part == "afternoon" and at >= 13 and at < 17 or part == "evening" and at >= 13
			if w.strip_edges() == "" or w.contains("{") or not fits:
				bad.append("%d + %d: %s" % [hour, h, w])
	_ok("W", bad.is_empty(), "the time named is the time meant", str(bad.slice(0, 5)))
	var miss: Array[String] = []
	for m: float in [40.0, 80.0, 300.0, 700.0, 1400.0, 5000.0]:
		var w := ValleyRoadAhead.paces(m)
		if not w.ends_with("paces") or w.contains("{"):
			miss.append(w)
	for key: String in ["round_open", "round", "round_back", "round_via", "holds", "bridge", "falls", "river_holds"]:
		var t := ValleyRoadAhead.word(key).format({"to": "A", "way": "north", "more": "x", "via": "B", "0": "y", "1": "z"})
		if t == "" or t.contains("{"):
			miss.append(key)
	for group: String in ["lies", "says", "over"]:
		for kind: StringName in [WeRoadAhead.SNOW, WeRoadAhead.MUD, WeRoadAhead.CLAY, WeRoadAhead.MIST]:
			if String((ValleyRoadAhead.words()[group] as Dictionary).get(String(kind), "")) == "":
				miss.append(group + " " + String(kind))
	_ok("W", miss.is_empty(), "every word is there and whole", str(miss))
