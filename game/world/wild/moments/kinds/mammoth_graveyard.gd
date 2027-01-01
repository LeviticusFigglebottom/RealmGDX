extends PlaceMoment
## The mammoth graveyard: they come by (MOMENTS.md 14). A hollow tusk, blown after sundown, and the herd goes through the mist on both sides
## of him; whoever stirs is noticed. Where each of them walks is reckoned from the seconds since they came, so that what he sees, the steps he
## hears, the pebbles that jump and the rule agree, with a display or without one. Nothing is kept half way: a load finds bones.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")

const TURN := -1.0                        # the tusk lies aslant, so that who comes up sees it from the side

enum {QUIET, CALLED, COME, GREET, LOOK}

var mode := QUIET
var began := 0.0                          # of this mode
var _from := Vector3.ZERO                 # where he stood when they came
var _fast := 0.0
var _walk := 0.0                          # metres the first one has come
var _next_step := 0.0
var _hop := 0.0
var _peb_y := 0.0
var _told := false
var _recs: Array = []                     # the beasts' records (none without a display)


func ready() -> void:
	mode = QUIET
	_recs = []
	thing("tusk", tusk(), yaw + TURN, Vector2(0.9, 1.3), 1.6, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		f.box("stone", Vector3(-0.22, -0.2, -0.75), Vector3(0.22, 0.4, -0.4))
		f.box("rubble", Vector3(-0.2, -0.2, 0.3), Vector3(0.2, 0.72, 0.6))
		var prev := Vector3(0.0, 0.5, -1.15)         # thick and cut off behind, up in a bow, thin where one blows
		for q in 6:
			var t := float(q + 1) / 6.0
			var p := Vector3(0.0, 0.5 + 0.6 * t * t + 0.12 * sin(t * PI), -1.15 + 2.1 * t)
			f.bar("bone", prev, p, lerpf(0.42, 0.18, t))
			prev = p
		f.box("dark", Vector3(-0.12, 0.42, -1.25), Vector3(0.12, 0.62, -1.1)), true)
	var s := at(1.6, 7.9)
	_peb_y = s.y
	thing("pebbles", s, yaw, Vector2(0.5, 0.5), 0.5, func(c: PoiCanvas) -> void:
		var f := D.Frame.new(c, Vector3.ZERO)
		for q: Vector2 in [Vector2(-0.3, 0.1), Vector2(0.05, -0.25), Vector2(0.28, 0.2)]:
			f.box("bone", Vector3(q.x, 0.0, q.y), Vector3(q.x + 0.14, 0.13, q.y + 0.14)))
	if ended() != 0:
		_draw_tracks()


func tusk() -> Vector3:
	return at(1.9, 6.4)


func mouth() -> Vector3:
	var q := Vector2(1.9, 6.4) + Vector2(sin(TURN), cos(TURN)) * 1.6
	return at(q.x, q.y)


func herd() -> Array:
	return tale_row().get("herd", doc["herd"])


func _go(to: int) -> void:
	mode = to
	began = time


func spots() -> Array:
	if ended() != 0:
		return []
	if mode == QUIET:
		return [{"key": "blow", "at": mouth(), "text": word("blow")}]
	if mode == GREET:
		return [{"key": "hand", "at": _from, "text": word("hand")}]
	return []


func use(key: String) -> void:
	if key == "hand":
		_over("hand")
		return
	sound("pe_horn_bone_1", tusk(), -6.0, 0.35)
	if not in_hours():
		say("by_day")
		sound("pl_raven_1", over(0.0, 5.0, -4.0))
		return
	_go(CALLED)
	_hop = 1.0
	say("blown")
	sound("pl_quake_1", tusk(), -8.0, 0.7, 80.0)


## Where the nth of them is now: metres along the way (the body's x) and beside him.
func _place(n: int) -> Vector2:
	var r: Array = herd()[n]
	return Vector2(minf(_walk - float(r[1]), INF if n < herd().size() - 1 else rule("far_m") - _stop_m()) - rule("far_m"), float(r[2]))


## How far before him the last one stops.
func _stop_m() -> float:
	return 0.9 if herd().size() > 1 else 2.2


func _over(how: String) -> void:
	_hide()
	mode = QUIET
	sound("pl_herd_far_2", _from, 0.0, 1.0, 120.0)
	end(how)


func _hide() -> void:
	for r: Dictionary in _recs:
		r["shown"] = false
	for i in 3:
		no_folk("hunter%d" % i)
	gone("pale")


func _show() -> void:
	if _recs.is_empty():
		for r: Array in herd():
			var b := beast(String(r[0]), over(-rule("far_m"), 0.0, 0.0), yaw, "stand", float(r[3]))
			if not b.is_empty():
				_recs.append(b)
	for r: Dictionary in _recs:
		r["shown"] = true
	if int(rule("hunters")) == 1:
		for i in 3:
			var q := _from + _turned(Vector3([-3.4, -4.6, -4.0][i], 0.0, [2.6, 0.8, -1.8][i]))
			folk("hunter%d" % i, {&"role": &"hunter", &"sex": &"m" if i != 1 else &"f"}, foot(q), StandIns.yaw_to(q, _from), "idle_look", "spear" if i != 1 else "")


func _turned(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, yaw)


func near(dt: float, p: Vector3) -> void:
	var peb := get_thing("pebbles")
	if peb != null and _hop > 0.0:
		_hop = maxf(_hop - dt * 3.0, 0.0)
		peb.position.y = _peb_y + sin(_hop * PI) * 0.14
	if mode == QUIET:
		return
	var since := time - began
	match mode:
		CALLED:
			if since >= rule("call_s"):
				_from = p
				_walk = 0.0
				_next_step = 0.0
				_fast = 0.0
				_told = false
				_go(COME)
				_show()
				say("come")
				sound("pl_herd_far_1", _from + _turned(Vector3(-20.0, 0.0, 0.0)), 2.0, 0.8, 120.0)
		COME, GREET:
			_fast = _fast + dt if pace() > rule("stir_mps") else 0.0
			if flat(p, _from) > rule("stir_m") or _fast > 0.15:
				_go(LOOK)
				say("noticed")
				sound("deer_alarm_1", _from + _turned(Vector3(0.0, 0.0, 4.0)), -2.0, 0.35)
				give({"hurt": 0.02})
				return
			if mode == COME:
				_come(dt)
			elif since >= rule("greet_s"):
				_over("still")
		LOOK:
			if since >= rule("look_s"):
				mode = QUIET
				_hide()
				sound("pl_bone_fall_1", _from, -6.0, 0.8)


func _come(dt: float) -> void:
	_walk += rule("mps") * dt
	var last := herd().size() - 1
	_next_step -= dt
	if _next_step <= 0.0:                        # the step of whoever is nearest: heard, and the pebbles jump
		_next_step = rule("step_s") * (1.0 if last > 0 else 1.5)
		var best := 0
		for i in herd().size():
			if absf(_place(i).x) < absf(_place(best).x):
				best = i
		var q := _place(best)
		sound("step_heavy_1", _from + _turned(Vector3(q.x, 0.0, q.y)), 4.0, 0.6, 70.0)
		_hop = 1.0
	if not _told and _place(0).x > -3.0:
		_told = true
		say("pass")
	for i in _recs.size():
		var q := _place(i)
		var r: Dictionary = _recs[i]
		var g := _from + _turned(Vector3(q.x, 0.0, q.y))
		r["pos"] = Vector3(g.x, PlaceMoments.ground(lv, g), g.z)
		r["shown"] = q.x < rule("far_m")
	lamp("pale", _from + _turned(Vector3(_place(last).x, 2.6, 2.5)), "bone", 0.9, 16.0)
	if _place(last).x >= -_stop_m() - 0.01:
		if not _recs.is_empty():
			_recs[last]["yaw"] = StandIns.yaw_to(_recs[last]["pos"], _from)
		_go(GREET)
		say("last")
		sound("pl_breath_near_1", _from, 0.0, 0.7)


## The tracks that no thaw takes away: a round print as wide as a cartwheel, one after another, right across,
## with frost in its rim.
func _draw_tracks() -> void:
	for i in 12:
		var q := foot(over(-12.6 + 2.3 * float(i), 0.0, 9.6 + 0.55 * (1.0 if i % 2 == 0 else -1.0)))
		thing("track%d" % i, q, yaw, Vector2(0.7, 0.7), 0.4, func(c: PoiCanvas) -> void:
			c.ring("snow", c.cx, c.cz, 4.6, 3.4, c.gy - 1, c.gy)
			c.disc("dark", c.cx, c.cz, 3.4, c.gy, c.gy)
			for x: int in [-2, 0, 2]:
				c.fill("snow", c.cx + x, c.gy - 1, c.cz + 5, c.cx + x, c.gy, c.cz + 5))
