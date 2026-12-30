class_name ValleyRoadAhead
extends RefCounted
## Cloud WE: the road ahead in this weather, told to whoever walks or rides it in the open country (docs/cloud/we/road_ahead.md).
## WeRoadAhead reckons; this one knows which way he goes and says it, through ValleyOpenSky's signs:
##   look    on a way, some hundred metres before a stretch deep in snow, in mud or in mist: what lies there, and what can be done
##           about it: the way round to the town the road goes to, or the hour it is over, or what it costs to go on
##   river   before a river that is up: where the next bridge is, and when it falls
##   says    a traveller who is asked tells of the road he comes from; if he has come through it, he says so
## Nothing is saved: the same sky, ground and road give the same words after a load.

const LOOK_S := 2.0
const COMPASS := 8

var net: WeRoadAhead.Net = null
var ahead := {}                      # the stretch before him: WeRoadAhead.stretch, with {round, over_h} (tests, others)
var river := {}                      # the river before him: {state, bridge, m, over_h}
var _net_task := -1
var _made: Array = [null]
var look_ms := 0.0
var _net_for := 0
var _bad := {}                       # land -> its trouble in this hour
var _bad_for := ""
var _overs := {}                     # what is over in how many hours, as reckoned in this hour: key -> [tick, hours]
var _next := 0
var design: RegionDesign = null
var _open: Array = [{}]             # [what the worker found]
var _task := -1
var _open_for := ""
var _left: Array[int] = []          # searches nobody asks for any more; their workers are let finish


static func of(host: Object) -> ValleyRoadAhead:
	var o := ValleyOpenSky.of(host)
	return o.road if o != null else null


static func words() -> Dictionary:
	return WeWeatherLife.doc().get("road_ahead", {})


static func word(key: String) -> String:
	return String(words().get(key, ""))


func on_loaded() -> void:
	ahead = {}
	river = {}
	_bad.clear()
	_overs.clear()
	_bad_for = ""
	_join()
	_open_for = ""
	_open = [{}]
	_next = 0


# ------------------------------------------------------------------ what he meets

## ValleyOpenSky's hook, once a second in the open: `way` is where he goes (or looks, when he stands).
func look(lv: Node, sky: ValleyOpenSky, at: Vector3, way: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now < _next:
		return
	_next = now + int(LOOK_S * 1000.0)
	_clear_left()
	var t0 := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	ahead = {}
	river = {}
	var n := net_for(lv, false)
	if n == null or WeatherActs.strength(s) <= 0.0:
		return
	var p := Vector2(at.x, at.z)
	var dir := Vector2(way.x, way.z)
	ahead = before(s, n, p, dir, false)
	if not ahead.is_empty() and not (ahead["open"] as Dictionary).has("wait"):
		sky._sign(lv, "road:%s:%s" % [ahead["kind"], ahead["land"]], turn_of(s), tell(lv, n, ahead, p))
	river = river_before(lv, n, p, dir)
	if not river.is_empty():
		sky._sign(lv, "river:%s" % river["state"], turn_of(s), tell_river(lv, river, p))
	look_ms = maxf(look_ms, float(Time.get_ticks_usec() - t0) / 1000.0)


@warning_ignore("integer_division")
static func turn_of(s: ValleySession) -> int:
	return s.weather_sim.current_tick / 360


## The net of the country's ways, made once a world, on a worker (`now` false: null until it is there).
func net_for(lv: Node, now := true) -> WeRoadAhead.Net:
	var d := ValleyOpenSky._design(lv)
	if d == null:
		return null
	if _net_for != d.get_instance_id():
		_join()
		if _net_task >= 0:                # another world's net, still being made
			_left.append(_net_task)
		_net_for = d.get_instance_id()
		design = d
		net = null
		_made = [null]
		_net_task = WorkerThreadPool.add_task(_make_net.bind(d, (lv.get(&"session") as ValleySession).home_biome(), _made), false, "net of the ways")      # l10n: ok (a task in the profiler)
	if _net_task >= 0 and (now or WorkerThreadPool.is_task_completed(_net_task)):
		WorkerThreadPool.wait_for_task_completion(_net_task)
		_net_task = -1
		net = _made[0]
	return net


static func _make_net(d: RegionDesign, home: String, out: Array) -> void:
	out[0] = WeRoadAhead.net_of(d, home)


## land -> what stands on its ways, looked up once an hour of the clock.
func bad_of(s: ValleySession) -> Callable:
	var ws := s.weather_sim
	@warning_ignore("integer_division")
	var key := "%d %d %s %s %.2f" % [ws.get_instance_id(), ws.current_tick / 60, ws.surface_land(), ws.weather_state, WeatherActs.strength(ws)]
	if key != _bad_for:
		_bad_for = key
		_bad.clear()
		_overs.clear()
	return func(land: String) -> StringName:
		if not _bad.has(land):
			_bad[land] = WeRoadAhead.trouble(ws, land)
		return _bad[land]


## The bad stretch before somebody at `p` who goes `dir`, with what can be done about it, or {}. `now` false: the way over open ground
## is looked for on a worker, and `open` is {wait} until it is known.
func before(s: ValleySession, n: WeRoadAhead.Net, p: Vector2, dir: Vector2, now := true) -> Dictionary:
	var bad := bad_of(s)
	var path := WeRoadAhead.along(n, p, dir)
	var out := WeRoadAhead.stretch(n, path, bad)
	if out.is_empty():
		return out
	out["path"] = path
	out["round"] = WeRoadAhead.round_way(n, path, bad)
	out["over_h"] = _over_h("%s %s" % [out["land"], out["kind"]], s, func() -> float: return WeRoadAhead.over_in_h(s.weather_sim, String(out["land"]), out["kind"]))
	out["open"] = _open_way(n, path, out, bad, now) if (out["round"] as Dictionary).is_empty() and out["kind"] != WeRoadAhead.MIST else {}
	return out


## The hours until something is over, reckoned once an hour of the clock (three days of ground are ten milliseconds) and counted down.
func _over_h(key: String, s: ValleySession, reckon: Callable) -> float:
	var now := s.weather_sim.current_tick
	if not _overs.has(key):
		_overs[key] = [now, float(reckon.call())]
	var was: Array = _overs[key]
	return maxf(0.0, float(was[1]) - float(now - int(was[0])) / 60.0) if float(was[1]) >= 0.0 else -1.0


## The way round over open ground, reckoned once an hour for a stretch.
func _open_way(n: WeRoadAhead.Net, path: PackedInt32Array, a: Dictionary, bad: Callable, now: bool) -> Dictionary:
	var key := "%s %d %d" % [_bad_for, path[int(a["i"])], path[int(a["j"])]]
	if key != _open_for:
		if now:
			_join()
		elif _task >= 0:                  # the hour or the road has changed: what is being looked for is not wanted, and no frame waits for it
			_left.append(_task)
			_task = -1
		_open_for = key
		_open = [{}]
		var line := WeRoadAhead.across(n, path, a, bad)
		if design != null and not line.is_empty():
			var lands := {}
			for l: String in design.biome_ids:
				if StringName(bad.call(l)) != WeRoadAhead.NONE:
					lands[l] = true
			_task = WorkerThreadPool.add_task(_find_open.bind(design, line, lands, WeRoadAhead.numbers(), _open), false, "way round a bad stretch")      # l10n: ok (a task in the profiler)
	if _task >= 0:
		if not now and not WorkerThreadPool.is_task_completed(_task):
			return {"wait": true}
		_join()
	return _open[0]


static func _find_open(d: RegionDesign, line: PackedVector2Array, bad: Dictionary, nums: Dictionary, out: Array) -> void:
	out[0] = WeRoadAhead.round_open(d, line, bad, nums)


## Gives back the workers of `_left` that are done.
func _clear_left() -> void:
	for i in range(_left.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_left[i]):
			WorkerThreadPool.wait_for_task_completion(_left[i])
			_left.remove_at(i)


func _join() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for t: int in [_task, _net_task] + _left:
			if t >= 0:
				WorkerThreadPool.wait_for_task_completion(t)


## The river before somebody at `p` who goes `dir`, when it is up and no bridge stands where he would come to it, or {}.
func river_before(lv: Node, n: WeRoadAhead.Net, p: Vector2, dir: Vector2) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	bad_of(s)                             # what was reckoned in another hour is dropped
	var st := WeatherActs.river_state(s)
	var d := ValleyOpenSky._design(lv)
	if st == &"low" or d == null or dir.length() < 0.1:
		return {}
	var u := dir.normalized()
	var m := 0.0
	var here := p
	while m < WeRoadAhead.num("river_m", 150.0):
		m += 8.0
		here = p + u * m
		if maxf(absf(here.x), absf(here.y)) <= RegionDesign.HALF_B:          # Belorgard's river keeps its level
			return {}
		if d._query_river_info(here.x, here.y).x <= 0.0 and preload("res://world/region/region_water.gd").share(here.x, here.y, d) > 0.0:
			var b := WeRoadAhead.bridge_near(n, here)
			if b.is_finite() and b.distance_to(here) < WeRoadAhead.num("bridge_by_m", 40.0):
				return {}                       # he goes to the bridge
			return {"state": st, "at": here, "m": m, "bridge": b, "over_h": _over_h("river " + String(st), s, func() -> float: return WeRoadAhead.river_falls_in_h(s.weather_sim, st))}
	return {}


# ------------------------------------------------------------------ in words

func tell(lv: Node, n: WeRoadAhead.Net, a: Dictionary, p: Vector2) -> String:
	var s := lv.get(&"session") as ValleySession
	var out := String((words().get("lies", {}) as Dictionary).get(String(a["kind"]), "")).format([ValleyOpenSky.land_name(s.weather_sim, String(a["land"]))])
	return (out + " " + advice(s, n, a, p)).strip_edges() if out != "" else ""


## What can be done about it: the way round, the hour it is over, or what going on costs. Always one of them, each of them true.
func advice(s: ValleySession, n: WeRoadAhead.Net, a: Dictionary, p: Vector2) -> String:
	var parts := PackedStringArray()
	var r: Dictionary = a["round"]
	if not r.is_empty():
		var to := town_name(s, n, int(r["town"]))
		var key := "round_via" if int(r["via"]) >= 0 else ("round_back" if bool(r["back"]) else "round")
		var fork: Vector2 = r["fork"]
		parts.append(word(key).format({"to": to, "via": town_name(s, n, int(r["via"])) if int(r["via"]) >= 0 else "",
			"way": compass(fork if not bool(r["back"]) else p, r["toward"]), "more": paces(maxf(0.0, float(r["m"]) - float(r["path_m"])))}))
	var o: Dictionary = a["open"]
	if not o.is_empty():
		var mid := ((o["from"] as Vector2) + (o["to"] as Vector2)) * 0.5
		parts.append(word("round_open").format({"way": compass(mid, o["side"]), "more": paces(maxf(0.0, float(o["m"]) - float(o["path_m"])))}))
	if float(a["over_h"]) >= 0.0:
		parts.append(String((words().get("over", {}) as Dictionary).get(String(a["kind"]), "")).format([by_when(s, float(a["over_h"]))]))
	elif parts.is_empty():
		parts.append(word("holds"))
	return " ".join(parts)


func tell_river(lv: Node, r: Dictionary, p: Vector2) -> String:
	var s := lv.get(&"session") as ValleySession
	var out := String((words().get("river", {}) as Dictionary).get(String(r["state"]), ""))
	if out == "":
		return ""
	var b: Vector2 = r["bridge"]
	if b.is_finite():
		out += " " + word("bridge").format([paces(p.distance_to(b)), compass(p, b)])
	if float(r["over_h"]) >= 0.0:
		out += " " + word("falls").format([by_when(s, float(r["over_h"]))])
	elif not b.is_finite():
		out += " " + word("river_holds")
	return out


## What a traveller adds who is asked about the weather: the road he has come along, as it lies behind him ("" when it is good, or
## when he is no one of the road's).
static func says(host: Object, who: int) -> String:
	var o := of(host)
	var vl := ValleyLife.of(host as Node) if o != null else null
	var rl := vl.provider("roadlife") as RoadLife if vl != null else null
	if rl == null:
		return ""
	var s := host.get(&"session") as ValleySession
	var n := o.net_for(host as Node)
	if n == null or WeatherActs.strength(s) <= 0.0:
		return ""
	for p: Dictionary in rl.near():
		if absi(int(p.get("id", 0))) != who:
			continue
		var road: Dictionary = rl.roads(host as Node).get(String(p["road"]), {})
		if road.is_empty():
			return ""
		var at := Vector2((p["pos"] as Vector3).x, (p["pos"] as Vector3).z)
		return o.says_from(host as Node, n, at, back_dir(road, float(p["s"]), float(p["heading"])))
	return ""


## Which way lies the road somebody has come along who stands at `s` of `road` and goes by `heading`.
static func back_dir(road: Dictionary, s: float, heading: float) -> Vector2:
	var pts: PackedVector2Array = road["pts"]
	var cum: PackedFloat32Array = road["cum"]
	var i := clampi(cum.bsearch(s), 1, pts.size() - 1)
	return (pts[i] - pts[i - 1]).normalized() * -signf(heading)


func says_from(lv: Node, n: WeRoadAhead.Net, at: Vector2, dir: Vector2) -> String:
	var s := lv.get(&"session") as ValleySession
	var a := before(s, n, at, dir)
	if a.is_empty():
		return ""
	var out := String((words().get("says", {}) as Dictionary).get(String(a["kind"]), "")).format([ValleyOpenSky.land_name(s.weather_sim, String(a["land"]))])
	return (out + " " + advice(s, n, a, at)).strip_edges() if out != "" else ""


static func town_name(s: ValleySession, n: WeRoadAhead.Net, row: int) -> String:
	var t: Dictionary = n.towns[row]
	return s.settlement_name(int(t["sid"])) if int(t["sid"]) != 0 else String(t["name"])


## The compass word from `a` to `b`.
static func compass(a: Vector2, b: Vector2) -> String:
	return ValleySickness.way(Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y))


## A length as a walker says it: in round hundreds of paces.
static func paces(m: float) -> String:
	var n := maxi(1, roundi(m / 75.0))              # a pace is three quarters of a metre
	var names: Array = (WeWeatherLife.doc().get("hours", {}) as Dictionary).get("names", [])
	if n < 10:
		return word("hundred").format([String(names[n]) if n > 1 and n < names.size() else word("a")])
	var k := roundi(float(n) / 10.0)
	return (word("thousand") if k > 1 else word("one_thousand")).format([String(names[k]) if k < names.size() else str(k)])


## The time `in_hours` from now: "by noon", "by tomorrow evening", "in two days".
static func by_when(s: ValleySession, in_hours: float) -> String:
	var at := s.weather_sim.current_tick
	var then := at + int(in_hours * 60.0)
	@warning_ignore("integer_division")
	var days := then / 1440 - at / 1440
	var minute := float(posmod(at, 1440))
	if in_hours <= 1.5:
		return word("soon")
	if days == 0 or days == 1 and posmod(then, 1440) < 300:
		return WeWeatherLife.when_word(minute, in_hours)
	if days == 1:
		return word("tomorrow_" + part_of(posmod(then, 1440)))
	return word("two_days" if days == 2 else "three_days")


static func part_of(minute: int) -> String:
	var h := float(minute) / 60.0
	return "morning" if h < 10.0 else ("noon" if h < 13.0 else "evening")
