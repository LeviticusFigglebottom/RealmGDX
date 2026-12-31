extends PlaceMoment
## The spore shrine: tread on it. Seven threads of light run out from under the altar to seven things that stand about, and cross on the
## way. Whoever stands on one closes it, and what hangs on it goes out; so he finds by his feet which leads where, and which is the one that
## does otherwise (tale: `sign`). That one he takes up and lays over to a small tree that gets nothing. In the third tale it ends at him.
## Kept: `met`, `wrong` (how many threads he has taken up that were not it).

const K := 0.45                           # how finely it is drawn
const N := 7
const SEGS := 13
const DARK := 7                           # the small one that gets nothing, after the seven
const FIXED := 7                          # his own thread lies still so far; from there on it comes to him
const SMALL := 0.001
const CROSSED: Array[Array] = [[3, 5, 0, 6, 1, 4, 2], [2, 4, 6, 1, 5, 0, 3], [4, 2, 5, 0, 6, 3, 1]]

var hub := Vector3.INF
var paths: Array[PackedVector3Array] = []
var on: Array[int] = []                   # the threads that he stands on
var stood := 0.0
var dust := 0.0                           # so long yet he sees them by day
var _ends: Array[Vector3] = []
var _floor := INF
var _out := 0.0                           # the way they run, as an angle in the world
var _said: Array[int] = []                # what was told last
var _look := 0.0
var _awake := false
var _tail := Vector3.INF


func ready() -> void:
	if hub == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_room()
	on.clear()
	_said.clear()
	stood = 0.0
	_tail = Vector3.INF
	_awake = awake()
	_lay()


# ------------------------------------------------------------------ where they run

func who() -> int:                        # the thread that is sought
	return int(draw01("who", false) * float(N)) % N


func his() -> bool:                       # it ends at him, wherever he stands
	return String(tale_row().get("sign", doc["sign"])) == "his"


## The evenest half round before the shrine, and where each thread runs in it.
func _room() -> void:
	hub = clear_of_spot([at(0.0, half.y + 1.3), at(0.0, half.y + 3.0), at(0.0, half.y + 5.0), at(0.0, half.y + 7.0)])
	var least := INF
	for a: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
		var bad := absf(a) * 0.5
		for q: float in [-1.6, -0.9, -0.3, 0.3, 0.9, 1.6]:
			bad += way_cost(hub, _way(yaw + a + q), rule("far_m"))
		if bad < least:
			least = bad
			_out = yaw + a
	_ends.clear()
	paths.clear()
	for i in N:
		_ends.append(foot(hub + _way(_out + lerpf(-1.2, 1.2, float(i) / float(N - 1))) * (rule("far_m") - 0.7 * float(i % 2))))
	_ends.append(foot(hub + _way(_out + (1.75 if draw01("dark", false) < 0.5 else -1.75)) * 5.6))
	var cross: Array = CROSSED[int(draw01("cross", false) * float(CROSSED.size())) % CROSSED.size()]
	for i in N:
		var from := lerpf(-1.2, 1.2, float(int(cross[i])) / float(N - 1))
		var to := lerpf(-1.2, 1.2, float(i) / float(N - 1))
		var way: PackedVector3Array = []
		for q in SEGS + 1:
			var t := float(q) / float(SEGS)
			var a := lerpf(from, to, smoothstep(0.2, 0.85, t)) + 0.05 * sin(t * 9.0 + float(i))
			var p := foot(hub + _way(_out + a) * lerpf(1.7, flat(hub, _ends[i]) - 0.5, t))
			way.append(p + Vector3(0.0, 0.04, 0.0))
		paths.append(way)


static func _way(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))


func end_at(i: int) -> Vector3:
	return _ends[i]


## What hangs on a thread, by name; "" where it is he himself.
func what(i: int) -> String:
	if i == who():
		return String((tale_row().get("special", doc["special"]) as Array)[0])
	return String((doc["ends_of"] as Array)[i if i < who() else i - 1])


func _looks(i: int) -> String:
	if i == who():
		return String((tale_row().get("special", doc["special"]) as Array)[1])
	return String((doc["looks"] as Array)[i if i < who() else i - 1])


## Where on a thread one stands on it and on no other: for whoever wants to be sure (and the walkthrough).
func clear_of_others(i: int) -> Vector3:
	var best := paths[i][1]
	var far := -INF
	for q in range(1, FIXED if his() and i == who() else SEGS - 2):
		var d := INF
		for o in N:
			if o != i:
				d = minf(d, _off(o, paths[i][q]))
		if d > far:
			far = d
			best = paths[i][q]
	return best


## How far a point is from a thread, flat.
func _off(i: int, p: Vector3) -> float:
	var best := INF
	var q := Vector2(p.x, p.z)
	var w := paths[i]
	for k in (FIXED if his() and i == who() else SEGS):
		best = minf(best, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, Vector2(w[k].x, w[k].z), Vector2(w[k + 1].x, w[k + 1].z))))
	return sqrt(best)


func _near_on(i: int, p: Vector3) -> Vector3:
	var best := paths[i][0]
	for k in SEGS:
		var c := Geometry3D.get_closest_point_to_segment(p, paths[i][k], paths[i][k + 1])
		if flat(c, p) < flat(best, p):
			best = c
	return best


func awake() -> bool:
	return dust > 0.0 or in_hours()


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var over_ := ended() != 0
	for i in N + 1:
		var how := "small" if i == DARK else _looks(i)
		if how != "":
			var n := i
			_fine("end%d" % i, end_at(i), _out + float(i) * 1.3, Vector2(1.4, 1.4), 4.4, func(c: PoiCanvas) -> void:
				_draw_end(c, how, n), hash(how) + i)
	pm.pl.bodies.elsewhere["%s/person:keeper" % id] = Time.get_ticks_msec() + 1500
	var beside := end_at(DARK).move_toward(hub, 0.5) + _way(_out) * 0.95 if over_ and int(end_row().get("sits", 0)) == 1 else hub + _way(_out + PI * 0.5) * 1.9
	folk("keeper", doc["keeper"], foot(beside), StandIns.yaw_to(beside, hub + _way(_out) * 4.0), "sit" if over_ and int(end_row().get("sits", 0)) == 1 else "idle_look", "" if over_ and int(end_row().get("sits", 0)) == 1 else "staff")
	if over_ and int(end_row().get("sits", 0)) == 1:
		_fine("shoes", foot(beside + _way(_out) * 0.7), _out + 0.4, Vector2(0.3, 0.3), 0.3, func(c: PoiCanvas) -> void:
			for x: float in [-0.14, 0.04]:
				_box(c, "cloth", Vector3(x, 0.0, -0.13), Vector3(x + 0.09, 0.04, 0.13))
				_box(c, "accent", Vector3(x, 0.06, 0.0), Vector3(x + 0.09, 0.08, 0.13)))
		_fine("seat", foot(beside), _out, Vector2(0.45, 0.45), 0.7, func(c: PoiCanvas) -> void:
			_lump(c, "stone", Vector3(0.0, 0.14, 0.0), Vector3(0.32, 0.28, 0.28), 0.2))
	if over_ and int(end_row().get("loop", 0)) == 1:
		_fine("loop", clear_of_others(who()), _out, Vector2(0.5, 0.5), 0.4, func(c: PoiCanvas) -> void:
			for q in 40:                       # one turn of it, over and under itself
				var a := TAU * float(q) / 40.0
				_box(c, "crystal", Vector3(sin(a) * 0.3, 0.05 + 0.06 * sin(a * 0.5), cos(a) * 0.3), Vector3(sin(a) * 0.3, 0.05 + 0.06 * sin(a * 0.5), cos(a) * 0.3)))
	_threads()


## The threads, their lights and what burns at their ends: drawn once, too small to be seen while he does not see them.
func _threads() -> void:
	if ended() != 0 and int(end_row().get("laid", 0)) == 1:      # it has been laid over
		var from := paths[who()][2]
		for q in range(3, SEGS + 1):
			paths[who()][q] = foot(from.lerp(end_at(DARK), float(q - 2) / float(SEGS - 2) * 0.93)) + Vector3(0.0, 0.04, 0.0)
	var segs: Array[Transform3D] = []
	for i in N:
		for k in SEGS:
			segs.append(_seg(paths[i][k], paths[i][k + 1]))
	many("threads", segs, Vector2(0.3, 0.6), 0.4, func(c: PoiCanvas) -> void:
		box(c, "crystal", Vector3(0.0, 0.0, -0.5), Vector3(0.0, 0.0, 0.5)))
	var lights: Array[Transform3D] = []
	for q in N * 3:
		lights.append(_light(q))
	many("lights", lights, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
		lump(c, "lamp", Vector3(0.0, 0.08, 0.0), Vector3(0.12, 0.12, 0.12), 0.0))
	var held: Array[Transform3D] = []      # the thread under his foot, from end to end
	for q in SEGS * 2:
		held.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), hub))
	many("held", held, Vector2(0.3, 0.6), 0.4, func(c: PoiCanvas) -> void:
		box(c, "ember", Vector3(0.0, 0.0, -0.5), Vector3(0.0, 0.0, 0.5)))
	var fires: Array[Transform3D] = []
	for i in N + 1:
		fires.append(_burn(i))
	many("burning", fires, Vector2(0.8, 0.8), 1.1, func(c: PoiCanvas) -> void:
		for q in 16:                       # motes over a dome, a metre across
			var a := float(q) * 2.4
			var up := 1.0 - float(q) / 16.0
			var r := 0.55 * sqrt(1.0 - up * up)
			box(c, "lamp", Vector3(sin(a) * r, up * 0.5, cos(a) * r), Vector3(sin(a) * r, up * 0.5, cos(a) * r)))
	if ended() != 0 and int(end_row().get("hairs", 0)) == 1:
		var hairs: Array[Transform3D] = []
		for i in N:
			hairs.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), end_at(i)))
		many("hairs", hairs, Vector2(0.3, 0.6), 0.4, func(c: PoiCanvas) -> void:
			box(c, "crystal", Vector3(0.0, 0.0, -0.5), Vector3(0.0, 0.0, 0.5)))


## One piece of a thread from a to b (drawn a metre and a voxel long, one voxel thick).
func _seg(a: Vector3, b: Vector3, thick := 0.45) -> Transform3D:
	var d := b - a
	if not _awake or d.length() < 0.02:
		return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), a)
	return Transform3D(Basis.looking_at(d.normalized()) * Basis.from_scale(Vector3(thick, thick, d.length() / 1.1)), (a + b) * 0.5)


## Which one he stands on is seen: it glows red under his foot, from the altar to its end.
func _show_held() -> void:
	for q in SEGS * 2:
		var n := q / SEGS
		var k := q % SEGS
		var x := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), hub)
		if n < on.size():
			var up := Vector3(0.0, 0.03, 0.0)
			x = _seg(paths[on[n]][k] + up, paths[on[n]][k + 1] + up, 0.7)
		put_one("held", q, x)


## The lights go outward along their thread; along one that is closed nothing goes.
func _light(q: int) -> Transform3D:
	var i := q / 3
	if not _awake or i in on:
		return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), hub)
	var t := fposmod(time * 0.13 + float(q % 3) / 3.0 + float(i) * 0.17, 1.0) * (float(SEGS) - 0.01)
	var k := int(t)
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.5), paths[i][k].lerp(paths[i][k + 1], t - float(k)))


## How bright a thing burns just now.
func burns(i: int) -> float:
	var sign_ := String(tale_row().get("sign", doc["sign"]))
	if i == DARK or (i == who() and ended() != 0):
		return float((end_row()["burning"] as Array)[1 if i == DARK else 0]) if ended() != 0 else 0.0
	var it := who() in on and ended() == 0
	if i == who():
		return 0.0 if sign_ == "his" else ((1.5 if it else 0.45) if sign_ == "gives" else (0.0 if it else 1.0))
	if i in on:
		return 0.0
	if it and sign_ != "his":
		return 1.6 if sign_ == "takes" else 0.6
	return 0.9


func _burn(i: int) -> Transform3D:
	var k := burns(i) if _awake else 0.0
	var on_it := _high("small" if i == DARK else _looks(i))
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(k * on_it.y, SMALL)), end_at(i) + Vector3(0.0, on_it.x, 0.0))


## Where the light sits on it, and how wide: over the leaves, not within them.
static func _high(how: String) -> Vector2:
	match how:
		"stone":
			return Vector2(0.95, 0.9)
		"stump":
			return Vector2(0.6, 1.0)
		"small":
			return Vector2(0.7, 0.6)
		"thorn":
			return Vector2(1.45, 1.4)
		"birch":
			return Vector2(3.1, 1.3)
		"willow":
			return Vector2(2.55, 1.8)
		"pine":
			return Vector2(2.35, 1.5)
		"oak":
			return Vector2(3.2, 1.9)
	return Vector2(2.65, 1.45)


static func _draw_end(c: PoiCanvas, how: String, n: int) -> void:
	match how:
		"stone":
			_lump(c, "stone", Vector3(0.0, 0.4, 0.0), Vector3(0.6, 0.6, 0.5), 0.2)
			_lump(c, "moss", Vector3(0.0, 0.92, 0.0), Vector3(0.45, 0.12, 0.4), 0.2)
		"stump":
			c.disc("bark", c.cx, c.cz, 0.66 / K * PoiCanvas.INV, c.gy, c.vy(0.5 / K))
			for q in 5:                      # its years
				c.disc("bone" if q % 2 == 0 else "timber", c.cx, c.cz, (0.58 - 0.12 * float(q)) / K * PoiCanvas.INV, c.vy(0.5 / K) + 1, c.vy(0.5 / K) + 1)
		"small":
			_box(c, "bark", Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 0.8, 0.03))
			for q in 4:
				var a := float(q) * 1.7
				_bar(c, "leaf", Vector3(0.0, 0.45 + 0.1 * float(q), 0.0), Vector3(sin(a) * 0.3, 0.6 + 0.1 * float(q), cos(a) * 0.3))
		"thorn":
			_bar(c, "bark", Vector3(0.0, 0.0, 0.0), Vector3(0.2, 1.1, 0.0), 1)
			_lump(c, "leaf", Vector3(0.3, 1.4, 0.0), Vector3(0.8, 0.45, 0.6), 0.4)
		"birch":
			_box(c, "bone", Vector3(-0.08, 0.0, -0.08), Vector3(0.08, 2.4, 0.08))
			for q in 4:
				_box(c, "dark", Vector3(-0.08, 0.4 + 0.5 * float(q), 0.08), Vector3(0.02, 0.44 + 0.5 * float(q), 0.08))
			_lump(c, "leaf", Vector3(0.0, 2.9, 0.0), Vector3(0.6, 1.0, 0.6), 0.35)
		"pine":
			_bar(c, "bark", Vector3(0.0, 0.0, 0.0), Vector3(-0.4, 1.5, 0.0), 2)
			_bar(c, "bark", Vector3(-0.4, 1.5, 0.0), Vector3(0.1, 2.6, 0.0), 1)
			for q in 3:
				_lump(c, "moss", Vector3(-0.2 + 0.15 * float(q), 2.2 + 0.6 * float(q), 0.0), Vector3(0.9 - 0.24 * float(q), 0.2, 0.8 - 0.2 * float(q)), 0.25)
		"willow":
			_box(c, "bark", Vector3(-0.16, 0.0, -0.16), Vector3(0.16, 2.0, 0.16))
			_lump(c, "leaf", Vector3(0.0, 2.5, 0.0), Vector3(1.0, 0.5, 1.0), 0.3)
			for q in 12:
				var a := TAU * float(q) / 12.0
				var x := Vector3(sin(a) * 1.0, 2.3, cos(a) * 1.0)
				_bar(c, "leaf", x, Vector3(x.x, 1.2 + 0.3 * float(q % 3), x.z))
		"oak":
			_box(c, "bark", Vector3(-0.3, 0.0, -0.3), Vector3(0.3, 2.3, 0.3))
			_bar(c, "bark", Vector3(0.0, 2.0, 0.0), Vector3(1.0, 2.9, 0.2), 1)
			_bar(c, "bark", Vector3(0.0, 2.0, 0.0), Vector3(-0.9, 3.0, -0.3), 1)
			for q in 5:
				_lump(c, "leaf", Vector3(sin(float(q) * 1.26) * 0.7, 3.2 + 0.15 * float(q % 2), cos(float(q) * 1.26) * 0.7), Vector3(0.5, 0.4, 0.5), 0.45)
		_:
			_box(c, "bark", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 1.9, 0.1))
			_lump(c, "leaf", Vector3(0.0, 2.5, 0.0), Vector3(0.75, 0.75, 0.75), 0.35 + 0.02 * float(n))

## Drawn at 1/K of its size and set down K times as large: a voxel is then a finger, not a hand. In metres of the thing itself.
static func _box(c: PoiCanvas, role: String, a: Vector3, b: Vector3) -> void:
	box(c, role, a / K, b / K)


static func _bar(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	bar(c, role, a / K, b / K, thick)


static func _lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.1) -> void:
	lump(c, role, p / K, r / K, rough)


func _fine(name: String, p: Vector3, turn_yaw: float, half_m: Vector2, high: float, draw: Callable, sig := 0) -> Node3D:
	var n := thing(name, p, turn_yaw, half_m / K, high / K, draw, false, sig)
	n.scale = Vector3.ONE * K
	return n



# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": hub, "reach": 1.8, "text": word("look_night" if in_hours() else "look")}]
	if not awake():
		return [{"key": "breathe", "at": hub, "reach": 1.8, "text": word("breathe")}]
	if on.size() == 1 and stood >= rule("sure_s"):
		return [{"key": "lay", "at": _near_on(on[0], me()), "reach": 1.2, "text": word("lay")}]
	return []


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			dust = rule("dust_s")
			cue("breath", hub)
			show(word("met_title"), word("met_text"))
		"breathe":
			dust = rule("dust_s")
			cue("breath", hub)
			say("dust")
		"lay":
			_take_up(on[0])


func _take_up(i: int) -> void:
	cue("lift", me())
	if i == who():
		ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
		return
	put("wrong", mini(num("wrong") + 1, 99))
	say("refuse" if num("wrong") == 1 else "refuse2", {"what": WildPlaces.cap(what(i))})


func chose(id_c: String) -> void:
	if id_c in ["one", "other"]:
		cue("lays", end_at(DARK))
		on.clear()
		end(id_c)


# ------------------------------------------------------------------ his feet

func near(dt: float, p: Vector3) -> void:
	dust = maxf(dust - dt, 0.0)
	var d := flat(p, hub)
	if d > 45.0:
		return
	_look -= dt
	var slow := _look <= 0.0
	if slow:
		_look = 0.1
		pm.pl.bodies.elsewhere["%s/person:keeper" % id] = Time.get_ticks_msec() + 1500
	if awake() != _awake:
		_awake = awake()
		on.clear()
		stood = 0.0
		_show_all()
		if not _awake and ended() == 0 and num("met") != 0 and d < 14.0:
			say("day")
	if not _awake:
		return
	for q in N * 3:
		put_one("lights", q, _light(q))
	if not slow:
		stood += dt
		return
	stood += dt
	if his():
		_follow(p, d)
	if num("met") != 0 and ended() == 0:
		_tread(p, d)


func _tread(p: Vector3, d: float) -> void:
	var now: Array[int] = []
	if d < rule("far_m") + 1.0:
		for i in N:
			if _off(i, p) < rule("tread_m"):
				now.append(i)
	if now != on:
		on = now
		stood = 0.0
		_show_held()
		for i in N + 1:
			put_one("burning", i, _burn(i))
		return
	if on.is_empty():
		if stood > 1.5:
			_said.clear()                      # he has been off it: next time it is told again
		return
	if stood < rule("sure_s") or on == _said:
		return
	_said = on.duplicate()
	if on.size() > 1:
		if not (who() in on and his()):      # (his own has no name to say)
			say("cross", {"a": what(on[0]), "b": what(on[1])})
	elif on[0] == who():
		cue("up", p)
		say("found", {"what": what(on[0])})
	else:
		cue("out", end_at(on[0]))
		say("tread", {"what": what(on[0])})


## The thread that ends at him: it comes along, and shines about his boots unless he stands on it.
func _follow(p: Vector3, d: float) -> void:
	var over_ := ended() != 0
	if over_ and int(end_row().get("hairs", 0)) == 1:
		for i in N:
			if i != who():
				put_one("hairs", i, _seg(end_at(i) + Vector3(0.0, 0.1, 0.0), p + Vector3(0.0, 0.08, 0.0), 0.12) if d < 16.0 else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SMALL), end_at(i)))
	elif not over_ or int(end_row().get("follows", 0)) == 1:
		var w := who()
		var to := p if d < 16.0 else end_at(w)
		if _tail == Vector3.INF or flat(to, _tail) > 0.08:
			_tail = to
			var from := paths[w][FIXED]
			for k in range(FIXED + 1, SEGS + 1):
				var t := float(k - FIXED) / float(SEGS - FIXED)
				var q := from.lerp(to + Vector3(0.0, 0.05, 0.0), t)
				paths[w][k] = q + _way(_out + PI * 0.5) * 0.25 * sin(t * TAU)
			for k in range(FIXED, SEGS):
				put_one("threads", w * SEGS + k, _seg(paths[w][k], paths[w][k + 1]))
	if d < 16.0 and not (who() in on):
		lamp("boots", p + Vector3(0.0, 0.25, 0.0), "crystal", 0.8, 2.6)
	else:
		gone("boots")


func _show_all() -> void:
	_show_held()
	for i in N:
		for k in SEGS:
			put_one("threads", i * SEGS + k, _seg(paths[i][k], paths[i][k + 1]))
	for i in N + 1:
		put_one("burning", i, _burn(i))
	for q in N * 3:
		put_one("lights", q, _light(q))
	if not _awake:
		gone("boots")
