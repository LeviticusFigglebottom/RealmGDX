extends PlaceMoment
## The mirage pool: keep her level (MOMENTS_4.md 6). In the dry bed lies a boat, one side painted red and one white. Whoever stands on her
## boards in the heat has the lake under him, and she is not empty. Those who sit in her move about, each with his weight, and he stands on the
## other side from it. Five times; then she is over. Out of true too long, and everybody is in the lake, and he sits in dry clay.
## Along her he may stand where he likes; only across counts. +x of the body is her red side.
## Kept: `met`, `wet` (how often she went over), `over` (she lies at the other shore: he owes an answer).

const K := preload("res://world/pois/bodies/sk/shapes.gd")
const LONG := 6.8
const BEAM := 1.95                        # half her width
const RED := 1.0

var _boat := Vector3.ZERO                 # her middle on the clay
var _afloat := -1.0                       # since when (-1: she lies)
var _x: Array[float] = []                 # where each of them is now, across her
var _to: Array[float] = []                # ... and wants to be
var _n := 0                               # shifts so far
var _true_s := 0.0                        # so long she has lain level since the last
var _out_s := 0.0                         # ... and so long not
var _lean := 0.0                          # as she is seen to lean
var _said := false                        # which side goes down, for this time
var _still := 0.0


func ready() -> void:
	_afloat = -1.0
	_n = 0
	_lean = 0.0
	_still = 0.0
	var side := K.side(pm.pl.bodies.spec_for(id))
	_boat = at(3.5 * side, -2.2)
	if ended() != 0:
		_boat = _far_shore()
		thing("damp", _boat + Vector3(0.0, 0.02, 0.0), yaw, Vector2(4.2, 5.0), 0.3, func(c: PoiCanvas) -> void:
			for q in 30:
				var a := float(q) * 2.4
				var r := 0.7 * sqrt(float(q))
				c.disc("soil" if q % 3 != 0 else "water", c.vi(sin(a) * r * 0.85), c.vk(cos(a) * r), 4.0 if q % 3 != 0 else 2.0, c.gy, c.gy))
		if String(end_row().get("in_her", "")) != "":
			thing("in_her", _boat + Vector3(0.0, 0.15, 0.0), yaw, Vector2(0.8, 0.8), 0.9, func(c: PoiCanvas) -> void:
				_draw_in_her(c, String(end_row()["in_her"])))
	thing("boat", _boat - Vector3(0.0, 0.1, 0.0), yaw, Vector2(BEAM + 0.4, LONG * 0.5 + 0.4), 1.4, _draw_boat)
	if ended() == 0:
		folk("old", doc["old"], old_at(), yaw + PI, "idle_look", "staff")


func old_at() -> Vector3:                 # at her head, on the side one comes from
	return foot(_boat + Vector3(-1.3, 0.0, LONG * 0.5 + 0.9).rotated(Vector3.UP, yaw))


## The evenest place past the bed's far edge.
func _far_shore() -> Vector3:
	var best := Vector3.ZERO
	var least := INF
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7]:
		var v := PoiBody.turn(Vector2(sin(a), -cos(a)), yaw)
		var p := over(0.0, 0.0, 0.0) + Vector3(v.x, 0.0, v.y) * rule("far_m")
		p.y = PlaceMoments.ground(lv, p)
		var bad := way_cost(p - Vector3(v.x, 0.0, v.y) * 5.0, Vector3(v.x, 0.0, v.y), 8.0) + absf(a) + 2.0 * absf(p.y - floor_y)
		if bad < least:
			least = bad
			best = p
	return foot(best)


func _draw_boat(c: PoiCanvas) -> void:
	var n := int(LONG * 8.0)
	for s in n + 1:
		var t := float(s) / float(n) * 2.0 - 1.0
		var w := _beam(t)
		var sheer := 0.5 + 0.35 * pow(absf(t), 3.0)
		if absf(t) < 0.9:
			box(c, "plank" if s % 3 != 0 else "timber", Vector3(-w, 0.0, t * LONG * 0.5), Vector3(w, 0.0, t * LONG * 0.5))
		for e: float in [-1.0, 1.0]:
			var i := c.vi(e * w)
			c.fill("plank", i, c.gy, c.vk(t * LONG * 0.5), i, c.vy(sheer - 0.25), c.vk(t * LONG * 0.5))
			c.fill("rust" if e > 0.0 else "snow", i, c.vy(sheer - 0.2), c.vk(t * LONG * 0.5), i, c.vy(sheer), c.vk(t * LONG * 0.5))
	for z: float in [-2.1, 2.1]:
		box(c, "timber", Vector3(-_beam(z / LONG * 2.0), 0.35, z - 0.12), Vector3(_beam(z / LONG * 2.0), 0.42, z + 0.12))


static func _beam(t: float) -> float:
	return maxf(BEAM * (1.0 - pow(absf(t), 2.8)), 0.1)


func _draw_in_her(c: PoiCanvas, what: String) -> void:
	match what:
		"cups":
			for x: float in [-0.35, 0.0, 0.35]:
				box(c, "hide", Vector3(x - 0.08, 0.0, -0.08), Vector3(x + 0.08, 0.18, 0.08))
		"shoes":
			for x: float in [-0.4, 0.15]:
				for s: float in [0.0, 0.18]:
					box(c, "accent" if x < 0.0 else "dark", Vector3(x + s, 0.0, -0.15), Vector3(x + s + 0.08, 0.1, 0.15))
		"cushion":
			lump(c, "cloth", Vector3(0.0, 0.1, 0.0), Vector3(0.35, 0.14, 0.3), 0.05)
		"line":
			box(c, "timber", Vector3(-0.05, 0.0, -0.4), Vector3(0.05, 0.7, -0.3))
			bar(c, "rope", Vector3(0.0, 0.6, -0.4), Vector3(0.0, 0.0, 0.7), 1)


# ------------------------------------------------------------------ who sits in her

func crew() -> Array:
	return tale_row().get("crew", doc.get("crew", []))


## Which way and how much she is pulled over, in metres of his own weight: he stands as far on the other side.
func load_x(where: Array[float]) -> float:
	var out := 0.0
	for k in crew().size():
		out += where[k] * float(crew()[k]["w"])
	return out


func across() -> float:                   # where he stands
	return (me() - _boat).rotated(Vector3.UP, -yaw).x


func aboard(p: Vector3) -> bool:
	var q := (p - _boat).rotated(Vector3.UP, -yaw)
	return absf(q.x) < BEAM + 0.15 and absf(q.z) < LONG * 0.5 and absf(p.y - _boat.y) < 1.5


func true_now() -> bool:
	return absf(load_x(_x) + across()) <= rule("true_m")


## Where he has to stand when all are where they want to be.
func wants_x() -> float:
	return clampf(-load_x(_to), -1.2, 1.2)


func _row_at(k: int) -> Vector3:
	return _boat + Vector3(_x[k], 0.1, float(crew()[k]["z"])).rotated(Vector3.UP, yaw)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or _afloat >= 0.0:
		return []
	if num("over") != 0:
		return [{"key": "answer", "at": _boat, "reach": 2.4, "text": word("answer")}]
	if num("met") == 0:
		return [{"key": "look", "at": old_at().lerp(_boat, 0.25), "reach": 2.4, "text": word("look")}]
	return [{"key": "stand", "at": _boat, "reach": 1.5, "text": word("stand")}]


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"stand":
			if in_hours():
				_lift()
			else:
				say("not_hot")
		"answer":
			_ask()


func _ask() -> void:
	ask(word("end_title"), word("end_text"), [{"id": "ashore", "text": word("ashore")}, {"id": "aboard", "text": word("aboard")}])


func chose(c: String) -> void:
	if num("over") != 0 and c in ["ashore", "aboard"]:
		end(c)


# ------------------------------------------------------------------ on the lake

func _lift() -> void:
	_afloat = time
	_n = 0
	_true_s = 0.0
	_out_s = 0.0
	_said = false
	_x.clear()
	_to.clear()
	for r: Dictionary in crew():
		_x.append(float(r["x"]))
		_to.append(float(r["x"]))
	cue("lake", _boat, 2.0)
	thing("lake", Vector3(_boat.x, _boat.y - 0.06, _boat.z), yaw, Vector2(8.6, 8.6), 0.6, func(c: PoiCanvas) -> void:
		c.disc("water", c.cx, c.cz, 66.0, c.gy, c.gy)
		for q in 40:                                         # light on it
			var a := float(q) * 2.4
			var r := 1.25 * sqrt(float(q) + 3.0)
			c.fill("snow", c.vi(sin(a) * r), c.gy, c.vk(cos(a) * r), c.vi(sin(a) * r) + 3 + q % 4, c.gy, c.vk(cos(a) * r))
		for s in int(LONG * 8.0):
			var t := (float(s) + 0.5) / (LONG * 8.0) * 2.0 - 1.0
			c.clear(c.vi(-_beam(t)), c.gy, c.vk(t * LONG * 0.5), c.vi(_beam(t)), c.gy + 2, c.vk(t * LONG * 0.5)))
	for k in crew().size():
		var r: Dictionary = crew()[k]
		if r.has("look"):
			folk("aboard%d" % k, r["look"], _row_at(k), yaw + float(r.get("yaw", PI)), String(r.get("does", "idle_look")))
	if rule("fish") > 0.0:
		thing("fish", _fish_at(), yaw, Vector2(0.9, 2.9), 0.9, func(c: PoiCanvas) -> void:
			lump(c, "moss", Vector3(0.0, 0.1, 0.3), Vector3(0.5, 0.22, 1.9), 0.05)
			lump(c, "leaf", Vector3(0.0, 0.2, 0.4), Vector3(0.2, 0.2, 1.2), 0.05)
			for s: float in [-0.35, 0.35]:
				bar(c, "moss", Vector3(0.0, 0.1, -1.5), Vector3(s, 0.1, -2.4), 2)
			box(c, "lamp", Vector3(-0.35, 0.22, 1.6), Vector3(-0.25, 0.3, 1.72))
			box(c, "lamp", Vector3(0.25, 0.22, 1.6), Vector3(0.35, 0.3, 1.72)))
	say("comes")


func _fish_at() -> Vector3:               # just outside the side that she is pulled to
	var x := _x[1] if _x.size() > 1 else 0.0
	return _boat + Vector3(x / 1.1 * 3.0, -0.05, 0.4 * sin(time * 0.8)).rotated(Vector3.UP, yaw)


## Everything he saw is gone; the boat lies as she lay.
func _dry(line: String) -> void:
	again()
	if line != "":
		say(line)


func near(dt: float, p: Vector3) -> void:
	if ended() == 0:
		pm.pl.bodies.elsewhere["%s/person:waiting" % id] = Time.get_ticks_msec() + 1500
	var b := get_thing("boat")
	if _afloat < 0.0:
		if b != null and num("met") != 0 and num("over") == 0 and ended() == 0:      # who stands still there long enough needs no key
			_still = _still + dt if aboard(p) and absf(across()) < 1.2 and pace() < 0.3 and in_hours() else 0.0
			if _still > rule("still_s"):
				_still = 0.0
				_lift()
		return
	if not aboard(p):
		_dry("stepped")
		return
	var moving := false
	for k in _x.size():
		var r: Dictionary = crew()[k]
		var was := _x[k]
		_x[k] = move_toward(was, _to[k], dt * rule("shift_mps"))
		moving = moving or not is_equal_approx(_x[k], _to[k])
		if r.has("look") and (was != _x[k] or not is_equal_approx(was, _to[k])):
			folks.move_person("aboard%d" % k, _row_at(k), yaw + (PI * 0.5 if _to[k] > was else -PI * 0.5), rule("shift_mps"))
			if is_equal_approx(_x[k], _to[k]):
				folks.move_person("aboard%d" % k, _row_at(k), yaw + float(r.get("yaw", PI)), 0.0)
	if has_thing("fish"):
		get_thing("fish").global_position = _fish_at()
	var pull := load_x(_x) + across()
	_lean = lerpf(_lean, clampf(pull / 1.2, -1.0, 1.0), minf(dt * 3.0, 1.0))
	b.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -_lean * deg_to_rad(rule("tilt_deg")) + 0.02 * sin(time * 1.7)), _boat + Vector3(0.0, -0.08 + 0.03 * sin(time * 1.1), 0.0))
	if true_now():
		_out_s = 0.0
		_said = false
		if not moving:
			_true_s += dt
	elif not moving:
		_true_s = 0.0
		_out_s += dt
		if not _said and _out_s > rule("tell_s"):
			_said = true
			cue("lean", p, -2.0)
			say("red_down" if pull > 0.0 else "white_down")
		if _out_s > rule("tip_s"):
			put("wet", mini(num("wet") + 1, 99))
			cue("over", p, 4.0)
			_dry("tipped")
			if num("wet") >= 2:
				say("more")
			return
	if _true_s < rule("rest_s"):
		return
	_true_s = 0.0
	var ss: Array = doc["shifts"] if not tale_row().has("shifts") else tale_row()["shifts"]
	if _n >= ss.size():
		put("over", 1)
		cue("shore", _boat, 2.0)
		_dry("")
		_ask()
		return
	_to[int(ss[_n][0])] = float(ss[_n][1])
	_n += 1
	cue("moves", _boat, -6.0)
	say("shift%d" % _n)
