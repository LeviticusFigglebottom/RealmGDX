class_name BeastLife
extends RefCounted
## Who is at a beasts' own place now, where and doing what: a pure answer of the hour, the season and what the place has become
## (data/surfacing/beast_places_life.json). It moves nobody by leaps: whoever goes, goes along the way his form has trodden
## (BeastPlaces `paths`), at his own pace, so that one who watches sees them leave and one who comes at noon finds them asleep.

const DATA_REL := "surfacing/beast_places_life.json"
const CLIP_S := 7.0                      # how long one of a list of clips lasts

static var _data: Dictionary = {}


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_data = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "beast_life.gd data:17")
	return _data


## One entry for each of `made.beasts` in the same order: {shown, at, yaw, clip}. `hour` 0..24, `hour_s`: seconds of the player's own
## time an hour of the day lasts, `t`: seconds of any clock (which clip of a list).
static func now(id: String, made: Dictionary, hour: float, hour_s: float, season: String, t := 0.0) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "beast_life.gd now:24")
	var place: Dictionary = (data().get("places", {}) as Dictionary).get(id, {})
	zzt = LoadTrace.zz(zzt, "beast_life.gd now:25")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "beast_life.gd now:26")
	for b: Dictionary in made["beasts"]:
		var role := String(b["role"])
		var nth := int(seen.get(role, 0))
		seen[role] = nth + 1
		var e := {"shown": true, "at": b["at"], "yaw": float(b["yaw"]), "clip": String(b["clip"])}
		out.append(e)
		if role == "young" and place.has("young") and not (place["young"] as Array).has(season):
			e["shown"] = false
			continue
		var rows: Array = (place.get("roles", {}) as Dictionary).get(role, [])
		if rows.is_empty():
			continue
		var i := rows.size() - 1
		for k in rows.size():
			if float((rows[k] as Array)[0]) <= hour:
				i = k
		_do(e, b, rows, i, nth, made["paths"], hour, hour_s, t, float((data().get("pace", {}) as Dictionary).get(String(b["species"]), 1.0)) * (0.8 if role == "young" else 1.0))
	zzt = LoadTrace.zz(zzt, "beast_life.gd now:43")
	return out


static func _do(e: Dictionary, b: Dictionary, rows: Array, i: int, nth: int, ways: Array, hour: float, hour_s: float, t: float, pace: float) -> void:
	var zzt := Time.get_ticks_usec()
	var row: Array = rows[i]
	zzt = LoadTrace.zz(zzt, "beast_life.gd _do:48")
	var what: Variant = row[1]
	# somebody due at a coming hour is on his way before it: `back` names when he is there
	zzt = LoadTrace.zz(zzt, "beast_life.gd _do:50")
	var j := i + 1
	zzt = LoadTrace.zz(zzt, "beast_life.gd _do:51")
	if j < rows.size() and String(str((rows[j] as Array)[1])) == "back":
		var way := _way(b["at"], ways, int((rows[j] as Array)[2]), nth)
		var left := (float((rows[j] as Array)[0]) - hour) * hour_s * pace - 2.6 * float(nth)      # one after another, not in a heap
		if left <= 0.0:                                 # the ones before are home already, and wait
			e["clip"] = "stand"
			return
		if left < _long(way):
			_on(e, way, left, true)
			return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _do:60")
	if what is Array:
		var l: Array = what
		e["clip"] = String(l[posmod(int(t / CLIP_S) + nth * 2, l.size())])
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _do:64")
	match String(what):
		"gone":
			if String(b["role"]) == "worker":
				_worker(e, b, rows, i, nth, ways, hour, hour_s, pace)
			else:
				e["shown"] = false
		"leave":
			var way := _way(b["at"], ways, int(row[2]), nth)
			var gone := (hour - float(row[0])) * hour_s * pace - 2.2 * float(nth)      # one after another, not in a heap
			if gone > _long(way):
				e["shown"] = false
			elif gone > 0.0:
				_on(e, way, gone, false)
		"circle":
			_circle(e, b, rows, i, nth, hour, hour_s, t)
		"round":
			_worker(e, b, rows, i, nth, ways, hour, hour_s, pace)
		"back":
			pass
		_:
			e["clip"] = String(what)


## A bird over the place (`round` of its entry: the middle of its ring and how wide that is): it rises from its perch when the hour
## comes, wheels on the wind, and is down on the perch again when the hour is over.
const RISE_S := 16.0
const WING_MPS := 3.4

static func _circle(e: Dictionary, b: Dictionary, rows: Array, i: int, nth: int, hour: float, hour_s: float, t: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not b.has("round"):
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:95")
	var to := float((rows[i + 1] as Array)[0]) if i + 1 < rows.size() else 24.0
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:96")
	var up := (hour - float((rows[i] as Array)[0])) * hour_s - 4.0 * float(nth)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:97")
	var down := (to - hour) * hour_s - 4.0 * float(nth)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:98")
	var k := smoothstep(0.0, RISE_S, minf(up, down))
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:99")
	if k <= 0.0:
		e["clip"] = "perch"
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:102")
	var mid: Vector3 = (b["round"] as Array)[0]
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:103")
	var wide := float((b["round"] as Array)[1])
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:104")
	var turn := t * WING_MPS / wide + 2.1 * float(nth)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:105")
	var ring := mid + Vector3(cos(turn) * wide, 0.8 * sin(turn * 0.5 + float(nth)), sin(turn) * wide * 0.8)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:106")
	e["at"] = (b["at"] as Vector3).lerp(ring, k)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:107")
	e["yaw"] = atan2(-sin(turn), cos(turn) * 0.8)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _circle:108")
	e["clip"] = "fly" if k < 0.95 or posmod(int(t / 3.0) + nth, 4) == 0 else "glide"


## Taken fright `secs` ago: he runs for the nearest end of a way, and is gone beyond it.
const RUN_MPS := 5.2

static func run_off(e: Dictionary, ways: Array, secs: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(e["shown"]) or ways.is_empty() or secs <= 0.0 or String(e["clip"]) in ["fly", "glide", "perch", "peck"]:      # a bird does not care
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:117")
	var at: Vector3 = e["at"]
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:118")
	var best := 0
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:119")
	for k in ways.size():
		if (ways[k] as PackedVector3Array)[0].distance_to(at) < (ways[best] as PackedVector3Array)[0].distance_to(at):
			best = k
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:122")
	var way := _way(at, ways, best, 0)
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:123")
	if secs * RUN_MPS > _long(way):
		e["shown"] = false
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:126")
	_on(e, way, secs * RUN_MPS, false)
	zzt = LoadTrace.zz(zzt, "beast_life.gd run_off:127")
	e["clip"] = "run"


## To and fro between the door and the end of a way, from the hour the work begins; when it ends, whoever is out comes home first.
static func _worker(e: Dictionary, b: Dictionary, rows: Array, i: int, nth: int, ways: Array, hour: float, hour_s: float, pace: float) -> void:
	var zzt := Time.get_ticks_usec()
	if String(b["clip"]) != "walk" or ways.is_empty():
		return                                             # the one at the log stays with it
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:134")
	var at_work := String(str((rows[i] as Array)[1])) == "round"
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:135")
	var from := i if at_work else i - 1
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:136")
	var start := float((rows[from] as Array)[0])
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:137")
	var h := hour
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:138")
	if from == 0 and String(str((rows[rows.size() - 1] as Array)[1])) == "round":      # the evening's work goes on past midnight
		start = float((rows[rows.size() - 1] as Array)[0])
		h += 24.0
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:141")
	var way: PackedVector3Array = ways[posmod(nth, ways.size())]
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:142")
	var l := _long(way)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:143")
	var d := (h - start) * hour_s * pace - float(nth) * 2.7
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:144")
	if not at_work:
		var stop := (float((rows[i] as Array)[0]) + (24.0 if h > 24.0 or start > float((rows[i] as Array)[0]) else 0.0) - start) * hour_s * pace - float(nth) * 2.7
		if stop < 0.0 or d > ceilf(stop / (l * 2.0)) * l * 2.0:
			e["shown"] = false
			return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:149")
	if d < 0.0:
		e["shown"] = false
		return
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:152")
	d = fposmod(d, l * 2.0)
	zzt = LoadTrace.zz(zzt, "beast_life.gd _worker:153")
	_on(e, way, d if d < l else l * 2.0 - d, d >= l)


## From his own spot on to the way, and out along it.
static func _way(at: Vector3, ways: Array, n: int, _nth: int) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector3Array([at])
	zzt = LoadTrace.zz(zzt, "beast_life.gd _way:159")
	if not ways.is_empty():
		var w: PackedVector3Array = ways[clampi(n, 0, ways.size() - 1)]
		var near := 0
		for k in w.size():
			if w[k].distance_to(at) < w[near].distance_to(at):
				near = k
		out.append_array(w.slice(near))
	zzt = LoadTrace.zz(zzt, "beast_life.gd _way:166")
	return out


static func _long(w: PackedVector3Array) -> float:
	var zzt := Time.get_ticks_usec()
	var l := 0.0
	zzt = LoadTrace.zz(zzt, "beast_life.gd _long:171")
	for k in w.size() - 1:
		l += w[k].distance_to(w[k + 1])
	zzt = LoadTrace.zz(zzt, "beast_life.gd _long:173")
	return l


static func _on(e: Dictionary, w: PackedVector3Array, d: float, home: bool) -> void:
	var zzt := Time.get_ticks_usec()
	for k in w.size() - 1:
		var l := w[k].distance_to(w[k + 1])
		if d <= l or k == w.size() - 2:
			e["at"] = w[k].lerp(w[k + 1], clampf(d / maxf(l, 0.001), 0.0, 1.0))
			var f := (w[k] - w[k + 1]) if home else (w[k + 1] - w[k])
			e["yaw"] = atan2(f.x, f.z)
			break
		d -= l
	zzt = LoadTrace.zz(zzt, "beast_life.gd _on:185")
	e["clip"] = "walk"
