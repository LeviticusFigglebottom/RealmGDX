extends PlaceMoment
## The sunken temple: the current. Beside the steps lies a round basin of black water, and the water goes its own way: two slow whirls and a drift,
## which leaves show, always. From one of six steps on the near rim he sets a small clay lamp on it, and it goes where the water goes. On the far
## rim stand three niches that wait for a light: what comes to one within REACH_M stays there and burns; what does not goes round, and out. From the
## same step a lamp goes the same way every time, so that it can be learnt. When three burn something comes back over the water.
## The current is a pure function of the place in the basin (`flow`), and a lamp goes in steps of TICK whatever the machine does.
## Kept: `met`, `lit` (the niches that burn, one bit each), `off` (lamps that went out), `won`.

const Room := preload("res://world/wild/moments/moment_room.gd")
const Water := preload("res://world/pois/bodies/poi_water.gd")
const WIDE := 4.6                         # the water's half breadth
const UP := 0.3                           # its height over the highest ground under it
const TICK := 1.0 / 30.0
const REACH_M := 0.6
const STEPS: Array[float] = [-80.0, -48.0, -16.0, 16.0, 48.0, 80.0]      # degrees from its front, to the right
const NICHES: Array[float] = [-130.0, 180.0, 130.0]
const LEAVES := 28

enum {QUIET, SAILS, COMES}

var mid_ := Vector3.INF
var mode := QUIET
var at_ := Vector2.ZERO                   # where the lamp is that sails
var step_ := 0
var _sailed := 0.0
var _rest := 0.0                          # time the lamp has still to make up
var _flow := PackedFloat32Array()
var _leaf: PackedVector2Array = []
var _leaf_age: PackedFloat32Array = []
var _even := false
var _floor := INF
var _came := 0.0
var _night := false
var _look := 0.0
var _around := 0.0                        # where the boat is on its round
var _by := Vector2.ZERO                   # ... and in the basin


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, WIDE + 1.5)
		var high := PlaceMoments.ground(lv, mid_)
		for q in 12:
			high = maxf(high, PlaceMoments.ground(lv, mid_ + Vector3(sin(TAU * float(q) / 12.0), 0.0, cos(TAU * float(q) / 12.0)) * (WIDE - 0.2)))
		mid_.y = high
	mode = QUIET
	_flow = flow_of(tale_row().get("whirls", doc["whirls"]), tale_row().get("drift", doc["drift"]), 1.0 if ended() == 0 else -1.0)
	_night = in_hours()
	_by = _boat_goes(0.0)
	gone("sails")
	gone("glow")
	_lay()


# ------------------------------------------------------------------ the water

static func rim(deg: float, r: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), cos(a)) * r


## The numbers of a current in one row: each whirl's middle, strength, breadth and pull, then the drift; all turned about by `way`.
static func flow_of(whirls: Array, drift: Array, way: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for w: Array in whirls:
		out.append_array(PackedFloat32Array([float(w[0]), float(w[1]), float(w[2]) * way, float(w[3]), 0.06]))
	out.append_array(PackedFloat32Array([float(drift[0]) * way, float(drift[1]) * way]))
	return out


## Where the water goes at `q`, metres a second.
static func flow(q: Vector2, f: PackedFloat32Array) -> Vector2:
	var n := f.size()
	var v := Vector2(f[n - 2], f[n - 1])
	var i := 0
	while i < n - 2:
		var d := Vector2(q.x - f[i], q.y - f[i + 1])
		var w := f[i + 3]
		var g := exp(-d.length_squared() / (2.0 * w * w)) / w
		v += (Vector2(-d.y, d.x) * f[i + 2] - d * f[i + 4]) * g
		i += 5
	var r := q.length()
	if r > WIDE - 1.0:                                       # along the rim it goes along the rim
		var out := (v.x * q.x + v.y * q.y) / r
		if out > 0.0:
			v -= q * (out * minf((r - WIDE + 1.0) / 0.7, 1.0) / r)
	return v


## Which niche a lamp is at, -1 none.
static func at_niche(q: Vector2) -> int:
	for i in NICHES.size():
		if q.distance_squared_to(rim(NICHES[i], WIDE - 0.55)) < REACH_M * REACH_M:
			return i
	return -1


static func off_step(i: int) -> Vector2:
	return rim(STEPS[i], WIDE - 0.65)


## Where a lamp from that step comes to: [the niche or -1, seconds].
static func sail(i: int, f: PackedFloat32Array, most: float) -> Array:
	var q := off_step(i)
	var t := 0.0
	while t < most:
		q += flow(q, f) * TICK
		t += TICK
		var n := at_niche(q)
		if n >= 0:
			return [n, t]
	return [-1, t]


func has(i: int) -> bool:
	return (num("lit") >> i) & 1 == 1


# ------------------------------------------------------------------ what is there

## A place in the basin, on the water.
func wet(q: Vector2, up := 0.0) -> Vector3:
	var w := PoiBody.turn(q, yaw)
	return mid_ + Vector3(w.x, UP + up, w.y)


func here(q: Vector2) -> Vector3:
	var w := PoiBody.turn(q, yaw)
	return foot(Vector3(mid_.x + w.x, mid_.y, mid_.z + w.y))


func _lay() -> void:
	carved("rim", mid_, yaw, Vector2(5.7, 5.7), 1.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "rim", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_rim, "stops": _rim_stops()}), true)
	_water()
	var what := String(tale_row().get("waits", doc["waits"]))
	for i in NICHES.size():
		_niche(i, what)
	var cold: Array[Transform3D] = []
	for i in 9:                                              # those that others have sent, out in the middle
		var w := Vector2(_flow[0], _flow[1]) if i % 2 == 0 else Vector2(_flow[5], _flow[6])
		cold.append(Transform3D(Basis(Vector3.UP, float(i) * 1.7), wet(w + Vector2.from_angle(float(i) * 2.4) * (0.22 + 0.06 * float(i)), -0.03)))
	many("cold", cold, Vector2(0.35, 0.35), 0.4, func(c: PoiCanvas) -> void: _draw_lamp(c, 0), 0, true)
	if _leaf.is_empty():
		for i in LEAVES:
			_leaf.append(Vector2.from_angle(TAU * draw01("la%d" % i, false)) * (WIDE - 0.4) * sqrt(draw01("lr%d" % i, false)))
			_leaf_age.append(22.0 * draw01("lt%d" % i, false))
	var leaves: Array[Transform3D] = []
	for i in LEAVES:
		leaves.append(Transform3D(Basis(Vector3.UP, float(i)), wet(_leaf[i], 0.02)))
	many("leaves", leaves, Vector2(0.2, 0.2), 0.3, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "leaf", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_leaf}), 0, true)
	if _night:
		lamp("moon", mid_ + Vector3(0.0, 3.6, 0.0), "crystal", 2.4, 10.0)
	else:
		gone("moon")
	if ended() == 0:
		var who: Dictionary = tale_row().get("who", doc["who"])
		var w := here(rim(0.0, WIDE + 1.9) + Vector2(1.5, 0.0))
		folk("asks", who, w, StandIns.yaw_to(w, mid_), String(who.get("does", "idle_look")))
	_boat()
	_comes_lies()
	_hint()


func _niche(i: int, what: String) -> void:
	var q := rim(NICHES[i], WIDE + 0.45)
	var p := wet(q, -UP)
	var burns := (has(i) or ended() != 0) and _night
	carved("niche%d" % i, p, StandIns.yaw_to(p, mid_), Vector2(1.0, 0.9), 2.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "niche", Vector3.ZERO, Basis.IDENTITY, {"what": what, "draw": _draw_niche, "stops": [[Vector3(0.0, 0.6, -0.1), Vector3(1.0, 1.9, 0.6)]]})
		if burns:
			_draw_lamp(c, 1, Vector3(0.0, 0.54, 0.32)), true, int(burns))
	if burns:
		lamp("light%d" % i, p.lerp(mid_, 0.13) + Vector3(0.0, 1.0, 0.0), "lamp", 2.0, 4.5)
	else:
		gone("light%d" % i)
	if what == "singer" and burns:
		var s := here(rim(NICHES[i] + 9.0, WIDE + 1.45))
		ghost("sings%d" % i, (doc["choir"] as Array)[i], s, StandIns.yaw_to(s, mid_), "idle_look")
	else:
		no_folk("sings%d" % i)


func _water() -> void:
	if has_thing("water"):
		return
	var n: MeshInstance3D = MeshInstance3D.new()
	if pm.pl.bodies.visuals:
		n = Water.sheet(Rect2(-WIDE - 0.2, -WIDE - 0.2, WIDE * 2.0 + 0.4, WIDE * 2.0 + 0.4), func(x: float, z: float) -> Array: return [1.5 if x * x + z * z < (WIDE + 0.15) * (WIDE + 0.15) else -1.0, 0.0, 0.0])
	n.name = "water"
	node.add_child(n)
	n.global_position = mid_ + Vector3(0.0, UP, 0.0)
	_things["water"] = n


func _hint() -> void:
	gone("hint")
	if ended() != 0 or num("won") != 0 or num("off") < int(rule("hint_from")) or not _night:
		return
	var i := good_step()
	if i >= 0:
		lamp("hint", wet(rim(STEPS[i], WIDE + 0.3), 0.5), "lamp", 1.6, 1.8)


## A step from which a lamp comes to a niche that is still dark, -1 none.
func good_step() -> int:
	for i in STEPS.size():
		var n := int(sail(i, _flow, rule("burns_s"))[0])
		if n >= 0 and not has(n):
			return i
	return -1


# ------------------------------------------------------------------ the boat, and what comes back

func _has_boat() -> bool:
	return String(tale_row().get("comes", doc["comes"])) == "boat"


## Round the one whirl, as he has been going for a long time; afterwards he lies at the near bank, or goes over and back.
func _boat_goes(dt: float) -> Vector2:
	if ended() != 0:
		if String(end_row()["id"]) == "three":
			return Vector2(0.0, 3.55)
		_around += dt * 0.05
		return Vector2(0.0, 3.3).lerp(Vector2(0.0, -2.6), 0.5 - 0.5 * cos(_around * TAU))
	if num("won") != 0 and mode != COMES:
		return Vector2(0.0, 3.55)
	_around += dt * 0.55 * signf(_flow[2])
	return Vector2(_flow[0], _flow[1]) + Vector2.from_angle(_around) * 1.15


func _boat() -> void:
	if not _has_boat():
		return
	var moored := ended() != 0 and String(end_row()["id"]) == "three"
	carved("boat", wet(_by), yaw, Vector2(0.9, 1.7), 1.3, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "boat", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_boat})
		if moored:
			_draw_lamp(c, 2, Vector3(0.0, 0.3, 1.1)), false, int(moored))
	if _night and not moored:
		ghost("rows", tale_row()["rows"], wet(_by, -0.05), yaw, "staff", "staff")
	else:
		no_folk("rows")


func _steer(dt: float) -> void:
	var was := _by
	var to := _boat_goes(dt)
	_by = was.move_toward(to, dt * 1.2) if was.distance_to(to) > 0.2 else to
	var n := get_thing("boat")
	var d := _by - was
	var way := n.global_rotation.y
	if d.length() > 0.0005:
		var w := PoiBody.turn(d, yaw)
		way = lerp_angle(way, atan2(w.x, w.y), minf(dt * 2.5, 1.0))
	n.global_transform = Transform3D(Basis(Vector3.UP, way) * Basis(Vector3.BACK, 0.03 * sin(time * 1.3)), wet(_by, 0.015 * sin(time * 1.1)))
	if folks.has_person("rows"):
		folks.move_person("rows", wet(_by, 0.02), way, 0.0)


## The thing that has come lies at the near bank until he says what becomes of it.
func _comes_lies() -> void:
	if ended() == 0 and num("won") != 0 and mode == QUIET:
		_back_at(1.0)
	elif ended() != 0 and String(end_row()["id"]) == "back" and not _has_boat() and _night and bool(tale_row().get("goes_round", true)):
		at_ = Vector2(0.0, 3.4)
		_sailing(3, at_)
	else:
		gone("back")


func _back_at(k: float) -> void:
	var q := Vector2(0.0, -3.7).lerp(Vector2(0.0, 3.95), smoothstep(0.0, 1.0, k)) + Vector2(sin(k * PI * 2.0) * 0.5, 0.0)
	if _has_boat():
		q = Vector2(0.0, 3.55)
		return
	carved("back", wet(q, -0.02), yaw, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void: _draw_lamp(c, 3))
	lamp("glow", wet(q, 0.4), "crystal", 1.6, 3.0)


func _sailing(kind_: int, q: Vector2) -> void:
	carved("sails", wet(q, -0.02), yaw + time * 0.5, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void: _draw_lamp(c, kind_), false, kind_)
	lamp("glow", wet(q, 0.4), "lamp" if kind_ != 3 else "crystal", 1.6, 3.0)


# ------------------------------------------------------------------ the key

func stand(i: int) -> Vector2:
	return rim(STEPS[i], WIDE + 0.95)


var _feet: Dictionary = {}

func _foot_at(i: int) -> Vector3:
	if not _feet.has(i):
		_feet[i] = here(stand(i) if i >= 0 else Vector2(0.0, WIDE + 0.95))
	return _feet[i]


func spots() -> Array:
	if ended() != 0 or mode != QUIET:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": _foot_at(-1), "reach": 1.7, "text": word("look")}]
	if num("won") != 0:
		return [{"key": "take", "at": _foot_at(-1), "reach": 1.6, "text": word("take")}]
	var out: Array = []
	for i in STEPS.size():
		out.append({"key": "step%d" % i, "at": _foot_at(i), "reach": 1.2, "text": word("launch" if _night else "launch_day")})
	return out


func use(key: String) -> void:
	if key == "look":
		put("met", 1)
		show(word("met_title"), word("met_text"))
	elif key == "take":
		_ask()
	elif not _night:
		say("by_day")
	else:
		_launch(int(key.trim_prefix("step")))


func _launch(i: int) -> void:
	mode = SAILS
	step_ = i
	_sailed = 0.0
	_rest = 0.0
	at_ = off_step(i)
	_sailing(1, at_)
	cue("launch", wet(at_), -4.0)
	if num("lit") == 0 and num("off") == 0:
		say("goes")


func _ask() -> void:
	ask(word("back_title"), word("back_text"), [{"id": "three", "text": word("three")}, {"id": "back", "text": word("back")}])


func chose(c: String) -> void:
	if num("won") != 0 and c in ["three", "back"]:
		end(c)


func near(dt: float, _p: Vector3) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.7
		if _night != in_hours():
			_night = not _night
			if mode == SAILS:
				mode = QUIET
			gone("sails")
			gone("glow")
			_lay()
	_drift(dt)
	if _has_boat() and has_thing("boat") and (_night or num("won") != 0):
		_steer(dt)
	match mode:
		SAILS:
			_rest += dt
			while _rest >= TICK and mode == SAILS:
				_rest -= TICK
				_tick()
			if mode == SAILS:
				_put_sail()
		COMES:
			var k := clampf((time - _came) / rule("comes_s"), 0.0, 1.0)
			_back_at(k)
			if k >= 1.0:
				mode = QUIET
				_lay()
				say("there")
		QUIET:
			if ended() != 0 and has_thing("sails"):           # it goes round, and begins again
				_sailed += dt
				at_ += flow(at_, _flow) * dt
				if _sailed > 30.0:
					_sailed = 0.0
					at_ = Vector2(0.0, 3.4)
				_put_sail()


func _put_sail() -> void:
	var n := get_thing("sails")
	var l := get_thing("glow")
	if n != null and l != null:
		n.global_transform = Transform3D(Basis(Vector3.UP, yaw + time * 0.5), wet(at_, -0.02 + 0.012 * sin(time * 2.1)))
		l.global_position = wet(at_, 0.4)


func _tick() -> void:
	at_ += flow(at_, _flow) * TICK
	_sailed += TICK
	var n := at_niche(at_)
	if n >= 0:
		_lands(n)
	elif _sailed >= rule("burns_s"):
		mode = QUIET
		gone("sails")
		gone("glow")
		cue("out", wet(at_), -2.0)
		put("off", mini(num("off") + 1, 99))
		say("out" if num("off") == 1 else ("more" if num("off") == 2 else "out_again"))
		_hint()
		if num("off") == int(rule("hint_from")):
			say("shows")


func _lands(n: int) -> void:
	mode = QUIET
	gone("sails")
	gone("glow")
	if has(n):
		say("has_one")
		return
	put("lit", num("lit") | (1 << n))
	cue("lit", wet(at_), 0.0, 1.0 + 0.12 * float(n))
	_niche(n, String(tale_row().get("waits", doc["waits"])))
	_hint()
	match num("lit"):
		7:
			put("won", 1)
			mode = COMES
			_came = time
			say("third")
		1, 2, 4:
			say("first")
		_:
			say("second")


## The leaves go with it, every second frame each.
func _drift(dt: float) -> void:
	_even = not _even
	var i := 0 if _even else 1
	while i < _leaf.size():
		var q := _leaf[i] + flow(_leaf[i], _flow) * dt * 2.0
		_leaf_age[i] += dt * 2.0
		if _leaf_age[i] > 22.0:                               # sunk; another has come down
			_leaf_age[i] = 0.0
			q = rim(float((i * 47 + int(time)) % 360), WIDE - 0.5 - 0.1 * float(i % 9))
		_leaf[i] = q
		put_one("leaves", i, Transform3D(Basis(Vector3.UP, float(i) + time * 0.25).scaled(Vector3.ONE * clampf((22.0 - _leaf_age[i]) * 0.5, 0.05, 1.0) * 1.4), wet(q, 0.015)))
		i += 2


# ------------------------------------------------------------------ how it is drawn (true metres)

static func _rim_stops() -> Array:
	var out: Array = []
	for q in 28:
		var p := rim(360.0 * float(q) / 28.0, WIDE + 0.22)
		out.append([Vector3(p.x, 0.0, p.y), Vector3(0.62, 0.84, 0.62)])
	return out


## Dressed blocks in a ring, green at the water; at six of them a step leads up, and two lamps stand ready.
static func _draw_rim(f: PoiFine, _more: Dictionary) -> void:
	const BLOCKS := 36
	for q in BLOCKS:
		var deg := 360.0 * float(q) / float(BLOCKS) + 5.0
		var a := deg_to_rad(deg)
		var b := Basis(Vector3.UP, a)
		var out_ := Vector3(sin(a), 0.0, cos(a))
		f.box(out_ * (WIDE + 0.2) + Vector3(0.0, -0.32, 0.0), Vector3(0.86, 1.3, 0.44), "stone", f.rr(0.7, 0.85), b, 1.0)
		f.box(out_ * (WIDE + 0.22) + Vector3(0.0, 0.37, 0.0), Vector3(f.rr(0.82, 0.87), 0.14, 0.58), "stone", f.rr(0.95, 1.2), b * Basis(Vector3.BACK, f.rr(-0.015, 0.015)), 0.97)
		f.box(out_ * (WIDE - 0.015) + Vector3(0.0, 0.3, 0.0), Vector3(0.84, 0.09, 0.02), "moss", f.rr(1.0, 1.6), b)
		if q % 5 == 2:
			f.box(out_ * (WIDE + 0.47) + Vector3(0.0, 0.1, 0.0), Vector3(f.rr(0.3, 0.6), f.rr(0.3, 0.6), 0.03), "moss", f.rr(0.9, 1.4), b)
	for deg in STEPS:
		var a := deg_to_rad(deg)
		var b := Basis(Vector3.UP, a)
		var out_ := Vector3(sin(a), 0.0, cos(a))
		var side := Vector3(cos(a), 0.0, -sin(a))
		f.box(out_ * (WIDE + 0.72) + Vector3(0.0, -0.2, 0.0), Vector3(1.0, 0.7, 0.42), "stone2", 1.7, b, 0.96)
		f.box(out_ * (WIDE + 0.2) + Vector3(0.0, 0.445, 0.0), Vector3(0.62, 0.02, 0.4), "stone", 1.5, b)
		for s: float in [-0.4, 0.42]:
			_bowl(f, out_ * (WIDE + 0.28) + side * s + Vector3(0.0, 0.44, 0.0), a + s * 3.0, 1.0)
	f.lathe(PackedVector2Array([Vector2(WIDE + 0.1, 0.02), Vector2(0.0, 0.02)]), 30, "char", 0.6)      # its bed


## A lamp of clay, as large as two hands: a bowl pinched to a spout.
static func _bowl(f: PoiFine, p: Vector3, turn_: float, tone: float) -> void:
	var x := Transform3D(Basis(Vector3.UP, turn_).scaled(Vector3.ONE * 1.35), p)
	f.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.105, 0.035), Vector2(0.115, 0.075), Vector2(0.085, 0.085), Vector2(0.06, 0.05), Vector2(0.0, 0.045)]), 12, "rust", 1.5 * tone, 1.0, x)
	f.box(x * Vector3(0.0, 0.062, 0.115), Vector3(0.08, 0.054, 0.12), "rust", 1.35 * tone, Basis(Vector3.UP, turn_), 0.9)
	f.pole(x * Vector3(0.0, 0.07, -0.09), x * Vector3(0.0, 0.1, -0.16), 0.016, 0.012, "rust", 1.3 * tone, 6)


## `state`: 0 cold, 1 as he lights them, 2 an old one of bronze, 3 another's: its flame is another colour.
static func _draw_lamp(c: PoiCanvas, state: int, p := Vector3.ZERO) -> void:
	PoiFine.put(c, "lamp", p, Basis.IDENTITY, {"solid": false, "state": state, "draw": _lamp_of})
	if state in [1, 2]:
		c.flame(p + Vector3(0.0, 0.12, 0.17), 0.2)


static func _lamp_of(f: PoiFine, more: Dictionary) -> void:
	var state := int(more["state"])
	_bowl(f, Vector3.ZERO, 0.0, 1.0 if state != 0 else 0.7)
	if state == 3:
		f.lathe(PackedVector2Array([Vector2(0.0, 0.08), Vector2(0.035, 0.12), Vector2(0.025, 0.19), Vector2(0.0, 0.28)]), 8, "glow", 1.0, 1.0, Transform3D(Basis(Vector3.BACK, 0.22).scaled(Vector3.ONE * 1.5), Vector3(0.0, 0.0, 0.15)))
		f.lathe(PackedVector2Array([Vector2(0.158, 0.054), Vector2(0.167, 0.074), Vector2(0.158, 0.095)]), 12, "gold", 1.2)      # theme-lint: ok (a palette role of PoiStyle)


static func _draw_leaf(f: PoiFine, _more: Dictionary) -> void:
	var tip := Vector3(0.0, 0.012, 0.13)
	var end_ := Vector3(0.0, 0.0, -0.1)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(0.062 * s, 0.022, 0.0)
		f.tri(end_, Vector3(0.0, 0.004, 0.02), side, Vector3(0.0, -1.0, 0.0), f.shade("straw", end_, 1.7), f.shade("straw", end_, 1.4), f.shade("straw", side, 2.2), f._uv("straw"))
		f.tri(Vector3(0.0, 0.004, 0.02), tip, side, Vector3(0.0, -1.0, 0.0), f.shade("straw", end_, 1.4), f.shade("straw", tip, 2.0), f.shade("straw", side, 2.2), f._uv("straw"))
	f.pole(end_, end_ + Vector3(0.0, 0.01, -0.05), 0.005, 0.004, "bark", 1.2, 4)


## A little house for a light, on the far rim: two pillars, an arch, a shelf, and who waits in it. It looks along +z, over the water.
static func _draw_niche(f: PoiFine, more: Dictionary) -> void:
	f.box(Vector3(0.0, 0.0, 0.0), Vector3(1.15, 1.0, 0.8), "stone", 0.85)
	f.box(Vector3(0.0, 0.5, 0.06), Vector3(1.25, 0.1, 0.92), "stone", 1.25)
	for s: float in [-1.0, 1.0]:
		f.lathe(PackedVector2Array([Vector2(0.12, 0.55), Vector2(0.09, 0.62), Vector2(0.08, 1.2), Vector2(0.12, 1.28), Vector2(0.0, 1.29)]), 12, "stone", 1.25, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.44 * s, 0.0, 0.2)))
		f.box(Vector3(0.48 * s, 0.95, -0.12), Vector3(0.14, 0.82, 0.45), "stone", 0.95)
	f.box(Vector3(0.0, 1.0, -0.32), Vector3(0.95, 1.0, 0.1), "stone2", 0.9)
	for q in 9:                                              # the arch
		var a := PI * (float(q) + 0.5) / 9.0
		f.box(Vector3(cos(a) * 0.44, 1.3 + sin(a) * 0.36, 0.05), Vector3(0.17, 0.2, 0.62), "stone", f.rr(1.0, 1.25), Basis(Vector3.BACK, a - PI * 0.5), 0.85)
	f.box(Vector3(0.0, 1.72, 0.05), Vector3(0.24, 0.22, 0.66), "stone", 1.35, Basis.IDENTITY, 1.2)
	match String(more["what"]):
		"singer":                                              # cut in stone, with the mouth open
			f.lathe(PackedVector2Array([Vector2(0.17, 0.55), Vector2(0.15, 0.75), Vector2(0.1, 0.92), Vector2(0.13, 1.0), Vector2(0.05, 1.07)]), 12, "stone", 1.4, 0.8, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.1)))
			f.lathe(PackedVector2Array([Vector2(0.03, 1.03), Vector2(0.08, 1.1), Vector2(0.085, 1.18), Vector2(0.05, 1.26), Vector2(0.0, 1.28)]), 12, "stone", 1.5, 1.0, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.0, 0.03)))
			f.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.0, 0.01)]), 10, "dark", 1.0, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.0, -0.005)))
			f.box(Vector3(0.0, 0.82, 0.06), Vector3(0.24, 0.02, 0.15), "stone", 1.7, Basis(Vector3.RIGHT, 0.5))
		"ring":                                                # a landing: a ring to tie up at, and a bell
			f.lathe(PackedVector2Array([Vector2(0.07, 0.55), Vector2(0.06, 0.85), Vector2(0.09, 0.9), Vector2(0.0, 0.93)]), 10, "timber", 1.6)
			f.pole(Vector3(0.0, 1.42, 0.0), Vector3(0.0, 1.3, 0.0), 0.01, 0.01, "iron")      # theme-lint: ok (a palette role of PoiStyle)
			f.lathe(PackedVector2Array([Vector2(0.1, 1.08), Vector2(0.075, 1.14), Vector2(0.06, 1.25), Vector2(0.0, 1.3)]), 12, "gold", 1.0)      # theme-lint: ok (a palette role of PoiStyle)
			for q in 9:
				var a := TAU * float(q) / 9.0
				var b := TAU * float(q + 1) / 9.0
				f.pole(Vector3(cos(a) * 0.09, 0.76 + sin(a) * 0.09, 0.085), Vector3(cos(b) * 0.09, 0.76 + sin(b) * 0.09, 0.085), 0.014, 0.014, "rust", 1.3, 5)
		_:                                                     # a bowl for a light, empty
			f.lathe(PackedVector2Array([Vector2(0.07, 0.55), Vector2(0.04, 0.6), Vector2(0.05, 0.68), Vector2(0.19, 0.78), Vector2(0.2, 0.82), Vector2(0.15, 0.8), Vector2(0.0, 0.72)]), 16, "bone", 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.06)))


## A ferry for three people and a goat: planks over ribs, a flat stern, a post in the bow.
static func _draw_boat(f: PoiFine, _more: Dictionary) -> void:
	const N_ := 12
	for s: float in [-1.0, 1.0]:
		for row in 3:
			for q in N_:
				var a := _hull(float(q) / float(N_), row, s)
				var b := _hull(float(q + 1) / float(N_), row, s)
				var c := _hull(float(q) / float(N_), row + 1, s)
				var d := _hull(float(q + 1) / float(N_), row + 1, s)
				for face: float in [-1.0, 1.0]:
					var core := (a + d) * 0.5 - Vector3(s * face, 0.0, 0.0)
					var tone := 1.0 + 0.18 * float(row)
					f.tri(a, b, c, core, f.shade("plank", a, tone), f.shade("plank", b, tone), f.shade("plank", c, tone), f._uv("plank"))
					f.tri(b, d, c, core, f.shade("plank", b, tone), f.shade("plank", d, tone), f.shade("plank", c, tone), f._uv("plank"))
		for q in N_:
			f.pole(_hull(float(q) / float(N_), 3, s), _hull(float(q + 1) / float(N_), 3, s), 0.03, 0.03, "timber", 1.5, 5)
	f.box(Vector3(0.0, 0.03, 0.0), Vector3(0.8, 0.04, 2.3), "plank", 0.9)
	f.box(Vector3(0.0, 0.16, -1.42), Vector3(0.66, 0.42, 0.05), "plank", 1.1)
	for z: float in [-0.75, 0.55]:
		f.box(Vector3(0.0, 0.26, z), Vector3(1.0, 0.04, 0.2), "plank", 1.35)
	f.pole(Vector3(0.0, 0.0, 1.42), Vector3(0.0, 0.62, 1.52), 0.04, 0.03, "timber", 1.4)


static func _hull(t: float, row: int, s: float) -> Vector3:
	var wide := lerpf(0.36, 0.5, minf(t * 3.0, 1.0)) * (1.0 - pow(maxf(t - 0.45, 0.0) / 0.55, 2.2))
	var up := float(row) / 3.0
	return Vector3(s * maxf(wide * (0.72 + 0.28 * up), 0.012), -0.06 + 0.42 * up + 0.16 * t * t, -1.42 + 2.88 * t)
