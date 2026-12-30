extends PlaceMoment
## The standing stones: count them, and count them again. One is too many, and it is behind him. It goes only while nobody looks, and it
## goes after him; whoever knows that can lead it home, backwards, to the empty hole in the way in.
## Kept: `counts` (0 to 3; from 3 the stone is abroad), `leant` (how often it has leant on him). A walk that a load cuts off begins again.

var at_ := Vector3.ZERO                   # where it stands
var seen := true
var _from := Vector3.INF
var _floor := INF
var _near_s := 0.0
var _went := 0.0
var _step_m := 0.0
var _said_moves := false
var _said_home := false


func ready() -> void:
	if _from == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_from = way_out(at(0.0, half.y + 0.5), doc["out_m"], [0.45, -0.45, 0.2, -0.2, 0.7, -0.7])
	at_ = _from
	_near_s = 0.0
	_said_home = false
	if ended() == 0:
		thing("hole", socket(), yaw, Vector2(0.8, 0.8), 0.4, func(c: PoiCanvas) -> void:
			c.disc("dark", c.cx, c.cz, 3.6, c.gy, c.gy)
			c.ring("soil", c.cx, c.cz, 5.2, 3.8, c.gy, c.gy + 1))
		if num("counts") >= 3:
			_set_down()
	else:
		var home := String(end_row()["id"]) == "home"
		at_ = foot(socket()) if home else foot(way_mark())
		_set_down()


func socket() -> Vector3:                 # the hole, in the way in
	return at(0.0, rule("socket_z"))


func way_mark() -> Vector3:               # let go: where the land goes on, as far as one sees it from the ring
	return _from + (_from - at(0.0, 0.0)).normalized() * 6.0


func middle() -> Vector3:
	return at(0.0, 2.0)


func _set_down() -> void:
	var p := foot(at_) if ended() != 0 else at_
	thing("walker", p - Vector3(0.0, 0.1, 0.0), yaw, Vector2(0.8, 0.6), 2.9, func(c: PoiCanvas) -> void:
		lump(c, "stone", Vector3(0.0, 1.0, 0.0), Vector3(0.5, 1.25, 0.34), 0.18)
		lump(c, "stone", Vector3(0.12, 2.1, 0.0), Vector3(0.34, 0.5, 0.28), 0.18)
		lump(c, "moss", Vector3(-0.2, 1.5, 0.26), Vector3(0.18, 0.3, 0.1), 0.2), true)


func abroad() -> bool:
	return num("counts") >= 3 and ended() == 0


func at_home() -> bool:
	return flat(at_, socket()) < rule("fits_m")


func spots() -> Array:
	if ended() != 0:
		return []
	if num("counts") < 3:
		return [{"key": "count", "at": middle(), "reach": 2.2, "text": word("count" if num("counts") == 0 else "count_again")}]
	if at_home() and seen:
		var to := Vector3(me().x - at_.x, 0.0, me().z - at_.z).normalized()
		return [{"key": "hold", "at": foot(at_ + to * 1.15), "reach": 1.8, "text": word("hold")}]      # on the side he comes from
	return []


func use(key: String) -> void:
	match key:
		"count":
			put("counts", num("counts") + 1)
			sound("pl_stone_settle_1", at_ if num("counts") >= 3 else middle(), -4.0)
			say("count%d" % num("counts"))
			if num("counts") >= 3:
				at_ = _from
				seen = true
				_set_down()
				sound("stone_grate_1", at_, 2.0, 0.7, 60.0)
		"hold":
			ask(word("hold_title"), word("hold_text"), [{"id": "home", "text": word("home")}, {"id": "loose", "text": word("loose")}])


func chose(id_c: String) -> void:
	if id_c in ["home", "loose"] and abroad():
		sound("stone_drop_1", at_, 4.0, 0.8, 60.0)
		end(id_c)


func near(dt: float, p: Vector3) -> void:
	if not abroad() or pm._asking == self:
		return
	var to := Vector2(at_.x - p.x, at_.z - p.z)
	var was := seen
	seen = to.length() > 0.2 and to.normalized().dot(looks()) > rule("look_dot")
	if seen:
		_near_s = 0.0
		if not was and _went > 0.8:         # he has turned round, and it stands otherwise than it stood
			if not _said_moves:
				_said_moves = true
				say("moved")
			elif at_home() and not _said_home:
				_said_home = true
				say("at_hole")
		_went = 0.0 if not was else _went
		return
	var d := to.length()
	if d > rule("lost_m"):                   # it has no wish to walk to the next town: it waits where it was first
		at_ = _from
		_set_down()
		return
	if d <= rule("keep_m") + 0.05:             # (it comes to stand a hair off: exactly there it would never have come)
		_near_s += dt
		if _near_s > rule("lean_s"):
			_near_s = -6.0
			put("leant", mini(num("leant") + 1, 99))
			sound("stone_drop_2", at_, 0.0)
			give({"hurt": 0.03})
			say("leans")
		return
	var step := minf(rule("goes_mps") * dt, d - rule("keep_m"))
	var q := at_ - Vector3(to.x, 0.0, to.y).normalized() * step
	at_ = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	_went += step
	_step_m += step
	var n := get_thing("walker")
	if n != null:
		n.global_position = at_ - Vector3(0.0, 0.1, 0.0)
	if _step_m > 1.4:
		_step_m = 0.0
		sound("hand_grind_1", at_, 0.0, 0.6, 30.0)
