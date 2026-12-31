extends PlaceMoment
## The mirage pool: keep her level (MOMENTS_4.md 6). In the dry bed lies a boat, one side painted red and one white. Whoever stands on her
## boards in the heat has the lake under him, and she is not empty. Those who sit in her move about, each with his weight, and he stands on the
## other side from it. Five times; then she is over. Out of true too long, and everybody is in the lake, and he sits in dry clay.
## Along her he may stand where he likes; only across counts. +x of the body is her red side.
## Kept: `met`, `wet` (how often she went over), `over` (she lies at the other shore: he owes an answer).

const K := preload("res://world/pois/bodies/sk/shapes.gd")
const LONG := 6.8
const BEAM := 1.95                        # half her width
const FINE := 2.0

var _boat := Vector3.ZERO                 # her middle on the clay
var _floor := INF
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
	if ended() != 0 or _floor != floor_y:
		_floor = floor_y
		_boat = at(3.5 * side, -2.2)
	if ended() != 0:
		_boat = _far_shore()
		thing("damp", _boat - Vector3(0.0, 0.09, 0.0), yaw, Vector2(4.2, 5.2), 0.3, func(c: PoiCanvas) -> void:      # dark, wet clay, fraying out
			var clay := c.ids("soil")
			for k in range(-40, 41):
				for i in range(-32, 33):
					var d := sqrt(pow(float(i) / 32.0, 2.0) + pow(float(k) / 40.0, 2.0))
					var n := VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, 17)
					if d < 0.62 + 0.36 * n:
						c.fill_id(c.ids("water")[0] if n > 0.78 and d > 0.4 else clay[0], c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy, c.cz + k))
		if String(end_row().get("in_her", "")) != "":
			fine("in_her", _boat + Vector3(0.0, 0.17, 0.0), yaw, 4.0, Vector2(0.6, 0.6), 0.9, func(c: PoiCanvas) -> void:
				_draw_in_her(c, String(end_row()["in_her"])))
	thing("boards", _boat + Vector3(0.0, 0.04, 0.0), yaw, Vector2(BEAM + 0.1, LONG * 0.5), 0.4, func(c: PoiCanvas) -> void:      # they bear him, and lie over the clay
		for q in range(c.vk(-LONG * 0.46), c.vk(LONG * 0.46) + 1):
			var w := _beam(float(q - c.cz) * S / LONG * 2.0) * 0.86
			for i in range(c.vi(-w), c.vi(w) + 1):
				c.fill("timber" if posmod(i - c.cx, 3) == 0 else "plank", i, c.gy, q, i, c.gy, q), true)
	thing("boat", _boat - Vector3(0.0, 0.1, 0.0), yaw, Vector2(BEAM + 0.3, LONG * 0.5 + 0.3) * FINE, 1.1 * FINE, _draw_boat).scale = Vector3.ONE / FINE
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


## Twice as large as she is: thin planks, ribs, a rail, two thwarts.
func _draw_boat(c: PoiCanvas) -> void:
	K.role(c, "red", ["madder", "redpaint"])
	var n := int(LONG * 8.0 * FINE)
	for s in n + 1:
		var t := float(s) / float(n) * 2.0 - 1.0
		var w := _beam(t)
		var k := c.vk(t * LONG * 0.5 * FINE)
		var sheer := 0.5 + 0.4 * pow(absf(t), 3.0)
		var tall := int(sheer * 8.0 * FINE)
		var w2 := _beam(float(s + 1) / float(n) * 2.0 - 1.0)
		for j in tall + 1:                                   # she widens upwards; no gap where she runs to a point
			var f := 0.86 + 0.14 * float(j) / float(tall)
			var role := "timber" if j == tall or s % 14 == 0 else "plank"
			if j >= tall - 5 and j < tall:
				role = "side"
			for e: float in [-1.0, 1.0]:
				var r2 := role if role != "side" else ("red" if e > 0.0 else "snow")
				var a := c.vi(e * w * f * FINE)
				var b := c.vi(e * w2 * f * FINE)
				c.fill_id(c.ids(r2)[0], mini(a, b), c.gy + j, k, maxi(a, b), c.gy + j, k)
	for e: float in [-1.0, 1.0]:
		bar(c, "timber", Vector3(0.0, 0.0, e * LONG * 0.5) * FINE, Vector3(0.0, 1.05, e * (LONG * 0.5 + 0.12)) * FINE, 3)
	for z: float in [-2.1, 2.1]:
		var x := _beam(z / LONG * 2.0) * 0.92
		box(c, "timber", Vector3(-x, 0.34, z - 0.14) * FINE, Vector3(x, 0.39, z + 0.14) * FINE)


static func _beam(t: float) -> float:
	return maxf(BEAM * (1.0 - pow(absf(t), 2.8)), 0.1)


func _draw_in_her(c: PoiCanvas, what: String) -> void:      # five times as large as it is
	match what:
		"cups":
			for q in 3:
				var i := c.vi(-1.5 + 1.5 * float(q))
				var z := c.vk(0.5 * float(q % 2))
				for j in 5:
					c.disc("hide", i, z, 3.6 - 0.3 * float(j), c.gy + j, c.gy + j)
				c.disc("dark", i, z, 1.6, c.gy + 5, c.gy + 5)
		"shoes":
			for q in 4:
				var x := -1.7 + 0.62 * float(q % 2) + 2.0 * float(q / 2)
				var role := "snow" if q < 2 else "dark"
				lump(c, role, Vector3(x, 0.14, 0.25), Vector3(0.25, 0.2, 0.5), 0.0)
				c.ring(role, c.vi(x), c.vk(-0.3), 2.4, 1.2, c.gy, c.gy + 3)
				box(c, role, Vector3(x - 0.12, 0.0, -0.62), Vector3(x + 0.12, 0.4 if q < 2 else 0.15, -0.5))
		"cushion":
			lump(c, "cloth", Vector3(0.0, 0.4, 0.0), Vector3(1.4, 0.45, 1.2), 0.0)
			box(c, "accent", Vector3(-0.1, 0.8, -0.1), Vector3(0.1, 0.9, 0.1))
		"line":
			bar(c, "timber", Vector3(-1.5, 0.1, -1.5), Vector3(1.4, 3.4, 1.6), 1)
			bar(c, "bone", Vector3(1.4, 3.4, 1.6), Vector3(2.4, 0.0, 2.4), 1)
			c.ring("rope", c.vi(-1.3), c.vk(0.6), 5.0, 3.6, c.gy, c.gy + 1)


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
	return _boat + Vector3(_x[k], 0.17, float(crew()[k]["z"])).rotated(Vector3.UP, yaw)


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
	no_folk("old")                           # (he stands where the water is now)
	thing("lake", Vector3(_boat.x, _boat.y + 0.03, _boat.z), yaw, Vector2(8.6, 8.6), 0.6, func(c: PoiCanvas) -> void:
		c.disc("water", c.cx, c.cz, 66.0, c.gy, c.gy)
		for s in int(LONG * 8.0):
			var t := (float(s) + 0.5) / (LONG * 8.0) * 2.0 - 1.0
			c.clear(c.vi(-_beam(t)), c.gy, c.vk(t * LONG * 0.5), c.vi(_beam(t)), c.gy + 2, c.vk(t * LONG * 0.5)))
	for k in crew().size():
		var r: Dictionary = crew()[k]
		if r.has("look"):
			folk("aboard%d" % k, r["look"], _row_at(k), yaw + float(r.get("yaw", PI)), String(r.get("does", "idle_look")))
	if rule("fish") > 0.0:
		thing("fish", _fish_at(), yaw, Vector2(0.8, 2.9) * FINE, 0.8 * FINE, func(c: PoiCanvas) -> void:      # as long as the boat, nearly
			for q in 40:
				var t := float(q) / 39.0
				var r := 0.5 * pow(sin(PI * clampf(t * 0.93 + 0.05, 0.0, 1.0)), 0.7) + 0.05
				lump(c, "moss" if q % 6 != 0 else "leaf", Vector3(0.0, 0.2, 2.5 - 4.6 * t) * FINE, Vector3(r, r * 0.5, 0.14) * FINE, 0.0)
			for s: float in [-0.75, 0.75]:
				bar(c, "leaf", Vector3(0.0, 0.2, -2.0) * FINE, Vector3(s, 0.2, -2.8) * FINE, 3)
			box(c, "leaf", Vector3(-0.03, 0.4, -0.8) * FINE, Vector3(0.03, 0.75, 0.6) * FINE)
			for s: float in [-0.36, 0.36]:
				lump(c, "bone", Vector3(s, 0.32, 1.9) * FINE, Vector3(0.1, 0.1, 0.12) * FINE, 0.0)
				lump(c, "dark", Vector3(s * 1.15, 0.34, 1.92) * FINE, Vector3(0.05, 0.05, 0.05) * FINE, 0.0)).scale = Vector3.ONE / FINE
	say("comes")


func _fish_at() -> Vector3:               # just outside the side that she is pulled to
	var x := _x[1] if _x.size() > 1 else 0.0
	return _boat + Vector3(clampf(x * 3.8, -2.95, 2.95), 0.05, 0.4 * sin(time * 0.8)).rotated(Vector3.UP, yaw)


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
	b.global_transform = Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -_lean * deg_to_rad(rule("tilt_deg")) + 0.02 * sin(time * 1.7))).scaled(Vector3.ONE / FINE), _boat + Vector3(0.0, -0.08 + 0.03 * sin(time * 1.1), 0.0))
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
