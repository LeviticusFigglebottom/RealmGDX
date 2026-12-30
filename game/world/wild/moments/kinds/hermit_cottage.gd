extends PlaceMoment
## The hermit: follow the goat. A black goat stands before the yard with something in her mouth, and goes, and looks round. Too near and she
## bolts, too far and she waits; three frights and she has gone home. Where she stops lies why he left people. He is told, or he is not.
## Kept: `found` (he has seen it), `frights` (how often she went home without him). A walk that a load cuts off begins again.

enum {WAITS, LEADS, STANDS}

var mode := WAITS
var she := {}                             # the goat: {pos, yaw, clip}
var end_at := Vector3.INF                 # where it lies
var fright := 0
var _floor := INF
var _start := Vector3.ZERO
var _bolt := 0.0                          # so long yet she runs
var _calm := 0.0                          # so long yet she cannot be frightened again
var _alone := 0.0
var _warned := false


func ready() -> void:
	if end_at == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_start = at(1.2, half.y + 1.2)
		end_at = _far_end()
	mode = STANDS if num("found") != 0 and ended() == 0 else WAITS
	fright = 0
	_bolt = 0.0
	she = {"pos": foot(end_at + _back() * 2.2 + _across() * 1.4) if mode == STANDS else _start, "yaw": yaw, "clip": "graze", "coat": 1, "tint": Color(0.32, 0.3, 0.3)}      # theme-lint: ok (a black goat)
	host_of("goat", "goat", [she])
	_lay()


func how() -> String:
	return String(end_row().get("id", ""))


func _back() -> Vector3:                   # from the far end home
	var d := _start - end_at
	return Vector3(d.x, 0.0, d.z).normalized()


func _across() -> Vector3:
	return _back().cross(Vector3.UP)


## Dry, even ground before the yard with nothing in the way: the farthest that is there.
func _far_end() -> Vector3:
	var best := at(0.0, half.y + 24.0)
	var least := INF
	for m: Variant in doc["far_m"]:
		for a: float in [0.35, -0.35, 0.75, -0.75, 1.15, -1.15, 0.0]:
			var v := PoiBody.turn(Vector2(sin(a), cos(a)), yaw)
			var bad := _bad(Vector3(v.x, 0.0, v.y), float(m))
			if bad < least:
				least = bad
				best = _start + Vector3(v.x, 0.0, v.y) * float(m)
		if least < 1.0:
			break
	return Vector3(best.x, PlaceMoments.ground(lv, best), best.z)


## How hard that way is to go: water and walls count most, then steps in the ground.
func _bad(way: Vector3, far: float) -> float:
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	var pager := reg as Object if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y") else null
	var out := 0.0
	var was := _start.y
	var d := 2.0
	while d <= far + 3.0:
		var q := _start + way * d
		var y := PlaceMoments.ground(lv, q)
		out += maxf(absf(y - was) - 0.9, 0.0) * 2.0
		if pager != null and float(pager.call(&"water_y", q.x, q.z)) > -1000.0:
			out += 4.0
		was = y
		d += 2.0
	var a := lv.get(&"player_actor") as Node3D
	if a != null and a.is_inside_tree():
		for side: float in [-0.7, 0.7]:
			var off := way.cross(Vector3.UP) * side + Vector3(0.0, 1.0, 0.0)
			var to := _start + way * (far + 1.0)
			to.y = PlaceMoments.ground(lv, to)
			var ray := PhysicsRayQueryParameters3D.create(_start + off, to + off, 1)
			if a is CollisionObject3D:
				ray.exclude = [(a as CollisionObject3D).get_rid()]
			if not a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				out += 1.5
	return out


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var face := atan2(_back().x, _back().z)
	match tale:
		0:
			thing("root", end_at, face, Vector2(1.6, 1.2), 1.6, func(c: PoiCanvas) -> void:
				_root(c, how()), true, 1 + num(END))
		1:
			var ring: Array[Transform3D] = []
			for q in int(rule("carved")):
				var a := float(q) * TAU / rule("carved")
				ring.append(Transform3D(Basis(Vector3.UP, a + PI).scaled(Vector3(1.0, 0.75 + 0.09 * float(q * 5 % 7), 1.0)), foot(end_at + Vector3(sin(a), 0.0, cos(a)) * 1.7)))
			many("carved", ring, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				_carved(c, "timber"))
			thing("apart", foot(end_at + (_back() * 0.6 if how() == "tell" else _back() * -2.9)), face if how() == "tell" else face + PI, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				_carved(c, "bark"), false, num(END))
		2:
			thing("hearth", end_at, face, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
				c.ring("rubble", c.cx, c.cz, 4.0, 2.6, c.gy, c.gy + 1)
				c.flame(Vector3(0.0, 0.15, 0.0), 0.3))
			folk("other", doc["other"], foot(end_at - _back() * 1.3), face, "idle_look")
	if how() == "tell":                    # a second one to sit on, where there was one too few
		thing("second", foot(_seat() + (_start - _seat()).normalized() * 1.1), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
			c.disc("plank", c.cx, c.cz, 2.2, c.gy + 3, c.gy + 3)
			for q in 3:
				var a := float(q) * TAU / 3.0
				c.beam("timber", Vector3(c.cx + sin(a) * 1.8, c.gy, c.cz + cos(a) * 1.8), Vector3(c.cx + sin(a), c.gy + 3, c.cz + cos(a))))


static func _root(c: PoiCanvas, end_id: String) -> void:
	lump(c, "bark", Vector3(0.0, 0.35, -0.3), Vector3(1.1, 0.75, 0.55), 0.25)
	bar(c, "deadwood", Vector3(-0.6, 0.7, -0.2), Vector3(-1.3, 0.1, 0.6), 2)
	bar(c, "deadwood", Vector3(0.6, 0.7, -0.2), Vector3(1.2, 0.1, 0.7), 2)
	box(c, "dark", Vector3(-0.4, 0.0, 0.12), Vector3(0.4, 0.5, 0.35))
	if end_id == "keep":
		box(c, "stone", Vector3(-0.45, 0.0, 0.3), Vector3(0.45, 0.6, 0.5))
	elif end_id == "":
		for q in 5:
			box(c, "canvas" if q % 2 == 0 else "bone", Vector3(-0.3 + 0.05 * float(q % 3), 0.08 * float(q), 0.25), Vector3(0.2, 0.08 * float(q) + 0.05, 0.5))


static func _carved(c: PoiCanvas, role: String) -> void:
	lump(c, role, Vector3(0.0, 0.3, 0.0), Vector3(0.17, 0.34, 0.14), 0.1)
	lump(c, role, Vector3(0.0, 0.72, 0.02), Vector3(0.12, 0.14, 0.12), 0.05)
	c.fill("dark", c.cx - 1, c.vy(0.74), c.vk(0.13), c.cx - 1, c.vy(0.74), c.vk(0.13))
	c.fill("dark", c.cx + 1, c.vy(0.74), c.vk(0.13), c.cx + 1, c.vy(0.74), c.vk(0.13))


## Where he sits by day, and by night.
func _seat() -> Vector3:
	return hook_at("person:day" if PoiBodyStand.hour_in(hour(), 6.0, 19.0) else "person:night", -2.4, 1.6)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or mode == LEADS:
		return []
	if num("found") != 0:
		return [{"key": "him", "at": _seat(), "reach": 2.0, "text": word("him")}]
	if mode == STANDS:
		return [{"key": "look", "at": foot(end_at + _back() * 1.0), "text": word("look")}]
	return [{"key": "goat", "at": she["pos"], "reach": 2.2, "text": word("goat")}]


func use(key: String) -> void:
	match key:
		"goat":
			mode = LEADS
			fright = 0
			_bolt = 1.6
			_calm = 4.0
			_warned = false
			sound("goat_bleat_1", she["pos"])
			say("goes" if num("frights") == 0 else "goes_again", {"dir": pm.pl._dir_word(_start, end_at)})
		"look":
			put("found", 1)
			sound("pe_step_leaves_common_1", end_at)
			show(word("look_title"), word("look_text"))
		"him":
			ask(word("him_title"), word("him_text"), [{"id": "tell", "text": word("tell")}, {"id": "keep", "text": word("keep")}])


func chose(id_c: String) -> void:
	if id_c in ["tell", "keep"]:
		end(id_c)


# ------------------------------------------------------------------ the goat

func near(dt: float, p: Vector3) -> void:
	if mode != LEADS:
		return
	var at_: Vector3 = she["pos"]
	var d := flat(p, at_)
	_bolt = maxf(_bolt - dt, 0.0)
	_calm = maxf(_calm - dt, 0.0)
	if d < rule("near_m") and _calm <= 0.0:
		fright += 1
		if fright >= int(rule("frights")):
			_home("home")
			return
		_bolt = 1.4
		_calm = 3.0
		sound("goat_alarm_1", at_)
		say("bolts")
	if d > rule("lost_m"):
		_home("lost")
		return
	if d > rule("far_m_off") and _bolt <= 0.0:
		_alone += dt
		she["clip"] = "alert"
		if _alone > 2.5:
			_alone = -6.0
			sound("goat_bleat_2", at_, 4.0, 1.0, 70.0)
			if not _warned:
				_warned = true
				say("waits")
		return
	_alone = minf(_alone, 0.0) if d <= rule("far_m_off") * 0.8 else _alone
	var to := end_at + _back() * 2.2 + _across() * 1.4
	var left := flat(at_, to)
	if left < 0.3:
		mode = STANDS
		she["clip"] = "graze"
		sound("goat_bleat_3", at_)
		say("there")
		return
	var step := minf((rule("bolt_mps") if _bolt > 0.0 else rule("goat_mps")) * dt, left)
	var q := at_ + Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized() * step
	she["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	she["yaw"] = atan2(to.x - at_.x, to.z - at_.z)


## She has had enough of him: there she stands again, before the yard.
func _home(why: String) -> void:
	mode = WAITS
	put("frights", mini(num("frights") + 1, 99))
	sound("goat_alarm_1", she["pos"])
	she["pos"] = _start
	she["clip"] = "graze"
	say(why)
