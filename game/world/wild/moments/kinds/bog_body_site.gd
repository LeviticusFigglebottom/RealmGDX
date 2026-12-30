extends PlaceMoment
## The body in the bog: do not look round (MOMENTS.md 8). By night, when he looks at the cord, something stands up behind him and wants to
## be led to the pale stone. It goes behind him, step and drip, and tells its story on the way. Looked at, it is not there; a short glance
## is forgiven, once warned. Until he has set out it keeps behind his back, whichever way he turns: he had to look at the pit to begin.
## Kept: tries (how often it has lain down again). A walk that a load cuts off begins anew.

enum {LIES, RISES, WALKS}

const PRINTS := 8

var mode := LIES
var it := Vector3.ZERO                    # where it stands
var _from := 0.0                          # how far the stone was when it stood up
var _saw := 0.0
var _still := 0.0
var _trod := 0.0
var _foot := 0
var _told := 0
var _done: Dictionary = {}                # the warnings given on this walk
var _stone := Vector3.INF
var _floor := INF
var _dripped := false


func ready() -> void:
	_lie_down()
	_dripped = false
	if _stone == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_stone = _stone_at()
	var home := (mid - Vector2(_stone.x, _stone.z)).normalized()
	var face := atan2(home.x, home.y)
	thing("stone", _stone, face, Vector2(0.8, 0.6), 1.6, func(c: PoiCanvas) -> void:
		lump(c, "stone", Vector3(0.0, 0.55, 0.0), Vector3(0.5, 0.75, 0.3), 0.15)
		lump(c, "bone", Vector3(0.05, 0.75, 0.1), Vector3(0.3, 0.4, 0.24), 0.2), true)
	if ended() != 0:
		thing("mound", foot(_stone + _to_pit() * 1.7), face, Vector2(1.6 if tale == 2 else 1.2, 1.5), 0.9, func(c: PoiCanvas) -> void:
			lump(c, "soil", Vector3(0.0, 0.02, 0.0), Vector3(1.2 if tale == 2 else 0.75, 0.32, 1.15), 0.12)
			for q in 9:
				var x := c.cx - 4 + q
				var z := c.cz - 3 + q * 5 % 7
				c.fill("straw" if tale == 0 else "moss", x, c.gy + 2, z, x, c.gy + (5 if tale == 0 else 3), z))
		var h := hook_at("act:respects", 0.5, -0.3)
		var side := -signf(PoiBody.turn(Vector2(hook_at("dig", -2.0, 5.6).x, hook_at("dig", -2.0, 5.6).z) - mid, -yaw).x)
		var pit := h + _turned(Vector2(side * 0.4, -1.25))
		thing("slid", Vector3(pit.x, h.y, pit.z), yaw, Vector2(1.8, 1.3), 1.4, func(c: PoiCanvas) -> void:      # the peat over the place where he lay
			lump(c, "soil", Vector3(0.0, 0.3, 0.0), Vector3(1.5, 0.75, 0.95), 0.2)
			lump(c, "ground", Vector3(0.5, 0.7, -0.2), Vector3(0.7, 0.45, 0.5), 0.2))


func _turned(v: Vector2) -> Vector3:
	var q := PoiBody.turn(v, yaw)
	return Vector3(q.x, 0.0, q.y)


func _to_pit() -> Vector3:
	var d := mid - Vector2(_stone.x, _stone.z)
	return Vector3(d.x, 0.0, d.y).normalized()


## The rise: before the bay, the highest ground that one comes to on dry and even land.
func _stone_at() -> Vector3:
	var best := Vector3.INF
	for m: Variant in doc["stone_m"]:
		for a: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
			var way := _turned(Vector2(sin(a), cos(a)))
			var p := Vector3(mid.x, floor_y, mid.y) + way * float(m)
			if _way_ok(way, float(m)):
				p.y = PlaceMoments.ground(lv, p)
				if best == Vector3.INF or p.y > best.y + 0.3:
					best = p
		if best != Vector3.INF:
			return best
	best = Vector3(mid.x, floor_y, mid.y) + _turned(Vector2(0.0, float((doc["stone_m"] as Array)[0])))
	return Vector3(best.x, PlaceMoments.ground(lv, best), best.z)


func _way_ok(way: Vector3, far: float) -> bool:
	var reg: Variant = lv.get(&"world").get(&"region")
	var pager := reg as Object if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y") else null
	var was := INF
	var d := half.y
	while d <= far + 1.0:
		var p := Vector3(mid.x, floor_y, mid.y) + way * d
		var y := PlaceMoments.ground(lv, p)
		if was != INF and absf(y - was) > 1.4 or pager != null and float(pager.call(&"water_y", p.x, p.z)) > -1000.0:
			return false
		was = y
		d += 2.0
	return true


func cord() -> Vector3:
	return hook_at("act:respects", 0.5, -0.3)


func _hand() -> Vector3:
	return foot(_stone + _to_pit() * 1.1)


func spots() -> Array:
	if ended() != 0:
		return []
	if mode != LIES:
		return [{"key": "stone", "at": _hand(), "reach": 1.5, "text": word("stone")}]
	return [{"key": "cord", "at": cord(), "reach": 1.4, "text": word("cord")}, {"key": "idle", "at": _hand(), "reach": 1.4, "text": word("idle")}]


func use(key: String) -> void:
	match key:
		"idle":
			say("idle_say")
		"cord":
			if not in_hours():
				say("day")
				return
			_rise()
		"stone":
			if flat(me(), it) < rule("lost_m"):
				sound("pl_breath_near_1", it, 0.0, 0.8)
				_lie_down()
				end("led")


func _rise() -> void:
	mode = RISES
	_from = flat(me(), _stone)
	_saw = 0.0
	_still = 0.0
	_trod = 0.0
	_told = 0
	_done = {}
	it = _behind(me())
	sound("pl_gurgle_1", cord(), 2.0, 0.8)
	say("begin" if num("tries") == 0 else "begin_again", {"dir": pm.pl._dir_word(spot(), _stone)})
	lamp("pale", _stone + _to_pit() * 0.9 + Vector3(0.0, 1.3, 0.0), "bone", 1.0, 5.0)      # the stone is to be seen from there


func _behind(p: Vector3) -> Vector3:
	var l := looks()
	return p - Vector3(l.x, 0.0, l.y) * rule("follow_m")


func _lie_down() -> void:
	mode = LIES
	gone("pale")


func _lost(why: String) -> void:
	_lie_down()
	put("tries", mini(num("tries") + 1, 99))
	sound("pl_plop_1", cord(), 4.0, 0.7, 60.0)
	say(why)


func near(dt: float, p: Vector3) -> void:
	if mode == LIES:
		if not _dripped and ended() == 0 and flat(p, cord()) < rule("hear_m") and in_hours():
			_dripped = true
			sound("pl_drip_2", cord(), 2.0)
			say("drip")
		return
	if not in_hours():
		_lost("dawn")
		return
	var went := _from - flat(p, _stone)       # so much nearer to the stone
	if mode == RISES:
		it = _behind(p)
		if went > 2.0:
			mode = WALKS
			say("steps")
		elif went < -8.0:
			_lost("ran")
		return
	var d := flat(p, it)
	if d > rule("lost_m"):
		_lost("ran")
		return
	if d > rule("slow_m"):
		_once("slow")
	if d > rule("follow_m"):
		var step := minf(d - rule("follow_m"), rule("follow_mps") * dt)
		it += Vector3(p.x - it.x, 0.0, p.z - it.z).normalized() * step
		_walks(step)
	if _seen(dt, p):
		_lost("looked")
		return
	_still = _still + dt if pace() < 0.3 else 0.0
	if _still > 3.0:
		_once("stopped")
	var story: Array = tale_row()["story"]
	if _told < story.size() and went > (_from - 2.0) * (0.12 + 0.24 * float(_told)):
		tell(String(story[_told]))
		_told += 1


## He looks at it: warned at once, and lost when he goes on looking.
func _seen(dt: float, p: Vector3) -> bool:
	var to := Vector2(it.x - p.x, it.z - p.z)
	if to.length() > 0.4 and to.normalized().dot(looks()) > rule("look_dot"):
		_saw += dt
		if _saw > rule("glance_s") * 0.25:
			_once("glance")
	else:
		_saw = maxf(_saw - dt * 2.0, 0.0)
	return _saw > rule("glance_s")


func _once(key: String) -> void:
	if not _done.has(key):
		_done[key] = 1
		say(key)


## Its steps: heard, and the wet print that each leaves.
func _walks(step: float) -> void:
	_trod += step
	if _trod < 0.8:
		return
	_trod = 0.0
	_foot += 1
	sound("pe_step_mud_common_1" if _foot % 2 == 0 else "pe_step_mud_common_3", it, -4.0, 0.85)
	if _foot % 3 == 0:
		sound("pl_drip_1", it, -4.0)
	var way := Vector3(_stone.x - it.x, 0.0, _stone.z - it.z).normalized()
	thing("print%d" % (_foot % PRINTS), foot(it + way.cross(Vector3.UP) * (0.14 if _foot % 2 == 0 else -0.14)), atan2(way.x, way.z), Vector2(0.3, 0.3), 0.3, func(c: PoiCanvas) -> void:
		c.fill("dark", c.cx, c.gy - 1, c.cz - 1, c.cx, c.gy, c.cz + 1))
