extends PlaceMoment
## The colony behind its wall: a ball comes over. In the grass before the wall lies a ball, and behind the coping a hat goes along. He throws
## it over to the hat, and it comes back, high, to somewhere else; whoever is under it when it comes down has caught it. Five in a row, and
## the hat stops and has something to say. A ball thrown past the hat goes into the best garden in the country, and the garden throws back.
## Inside the gate nobody plays: there is only a hat on the ground.
## Kept: `threw` (balls sent over, all in all), `won` (five in a row: only the talk is left). A row that a load cuts off begins again.

enum {LIES, HAS, OVER, RUNS, COMES}

var mode := LIES
var row := 0                              # caught, one after the other
var ball_at := Vector3.ZERO               # where it lies, or comes down
var hat_x := 4.0                          # where along the wall the hat is
var _goal_x := 4.0
var _from := Vector3.ZERO
var _fly := 0.0                           # seconds in the air
var _long := 1.0
var _wide := false                        # thrown past the hat
var _land: Array = []                     # where one can stand before the wall, in the body's own metres
var _ducked := false
var _n := 0


func ready() -> void:
	mode = LIES
	row = 0
	_ducked = false
	_find_land()
	ball_at = _spot_near(Vector2(-_s() * 3.4, 9.2))
	hat_x = -_s() * 3.6
	_goal_x = hat_x
	_ball(ball_at)
	if ended() == 0:
		_hat()
	else:
		gone("hat")
		gone("mark")
		var how := tale * 2 + (0 if String(end_row()["id"]) == "in" else 1)
		thing("chalk", over(-_s() * 4.0, 0.0, 7.29), yaw, Vector2(2.3, 0.3), 1.5, func(c: PoiCanvas) -> void: _chalk(c, 1 + 2 * (how % 2)), false, how)
		if how % 2 == 1:
			var worn: Array[Transform3D] = []
			for i in mini(_land.size(), 16):
				var q: Vector2 = _land[(i * 7) % _land.size()] + Vector2(0.37 * float(i % 3) - 0.3, 0.41 * float(i % 4) - 0.5)
				worn.append(Transform3D(Basis(Vector3.UP, float(i)), at(q.x, q.y) + Vector3(0.0, -0.09 + 0.004 * float(i % 5), 0.0)))
			many("worn", worn, Vector2(1.3, 1.1), 0.4, func(c: PoiCanvas) -> void: _worn(c))


## The side of the gate the bread stone is on: he plays on the other.
func _s() -> float:
	return -1.0 if local(hook_at("act:gift", 3.25, 11.2)).x < 0.0 else 1.0


func _find_land() -> void:
	_land = []
	for i in 9:
		for k in 5:
			var q := Vector2(-_s() * (2.4 + 1.0 * float(i)), 8.9 + 1.0 * float(k))
			if q.y < half.y - 0.6 and absf(q.x) < half.x - 1.5 and _free(q):
				_land.append(q)
	if _land.is_empty():
		_land = [Vector2(-_s() * 3.4, 9.4)]


## Even ground to stand on: not a stone or a bush, though the land before the wall may lie lower than the yard.
func _free(q: Vector2) -> bool:
	var y := at(q.x, q.y).y
	if y > floor_y + 0.35 or y < floor_y - 1.4:
		return false
	for o: Vector2 in [Vector2(0.6, 0.0), Vector2(-0.6, 0.0), Vector2(0.0, 0.6), Vector2(0.0, -0.6)]:
		if absf(at(q.x + o.x, q.y + o.y).y - y) > 0.35:
			return false
	return true


func _spot_near(q: Vector2) -> Vector3:
	var best: Vector2 = _land[0]
	for l: Vector2 in _land:
		if l.distance_to(q) < best.distance_to(q):
			best = l
	return at(best.x, best.y)


func hat() -> Vector3:
	return over(hat_x, 1.72, 6.35)


## Is he inside the gate?
func inside() -> bool:
	var l := local(me())
	return l.y < 7.2 and absf(l.x) < half.x and l.y > -half.y


func _ball(p: Vector3) -> void:
	thing("ball", p, yaw, Vector2(0.3, 0.3), 0.4, func(c: PoiCanvas) -> void: _draw_ball(c))


## Turf that nine children have been over: a patch with ragged edges.
static func _worn(c: PoiCanvas) -> void:
	for i in range(-9, 10):
		for k in range(-7, 8):
			var d := Vector2(float(i) / 9.0, float(k) / 7.0).length()
			if d < 0.62 or (d < 1.0 and c.h(i, k) > d):
				c.fill("path", c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy, c.cz + k)


static func _draw_ball(c: PoiCanvas) -> void:
	c.fill("hide", c.cx - 1, c.gy, c.cz, c.cx + 1, c.gy + 2, c.cz)
	c.fill("hide", c.cx, c.gy, c.cz - 1, c.cx, c.gy + 2, c.cz + 1)
	c.fill("hide", c.cx - 1, c.gy + 1, c.cz - 1, c.cx + 1, c.gy + 1, c.cz + 1)
	c.fill("canvas", c.cx, c.gy, c.cz - 1, c.cx, c.gy + 2, c.cz + 1)      # the seam


## Straw over a kerchief, and as much of the forehead as one sees over a wall.
func _hat() -> void:
	var p := over(hat_x, 1.42, 6.35) if not _ducked else at(hat_x, 5.6)
	var low := _ducked
	thing("hat", p, yaw, Vector2(0.6, 0.6), 0.9, func(c: PoiCanvas) -> void: _draw_hat(c, low), false, int(low))


static func _draw_hat(c: PoiCanvas, low: bool) -> void:
	var y := c.gy
	if not low:
		c.fill("cloth", c.cx - 1, c.gy, c.cz - 1, c.cx + 1, c.gy + 1, c.cz + 1)
		y = c.gy + 2
	c.disc("straw", c.cx, c.cz, 3.4, y, y)
	c.disc("straw", c.cx, c.cz, 1.7, y + 1, y + 2)
	c.ring("accent", c.cx, c.cz, 2.0, 1.2, y + 1, y + 1)


## What the wall has on it for good, in chalk: strokes, and a line through them for each five.
static func _chalk(c: PoiCanvas, fives: int) -> void:
	for g in fives:
		var x := c.cx - fives * 5 + g * 10
		for q in 4:
			c.fill("bone", x + q * 2, c.gy + 5, c.cz, x + q * 2, c.gy + 8, c.cz)
		c.fill("bone", x, c.gy + 6, c.cz, x + 7, c.gy + 6, c.cz)


func spots() -> Array:
	if ended() != 0 or (inside() and mode != LIES):
		return []
	match mode:
		LIES:
			if num("won") != 0:
				return [{"key": "talk", "at": at(hat_x, 8.4), "reach": 2.0, "text": word("talk")}]
			return [{"key": "pick", "at": ball_at, "reach": 1.7, "text": word("pick")}]
		HAS:
			return [{"key": "throw", "at": me(), "reach": 2.0, "text": word("throw")}]
	return []


func use(key: String) -> void:
	match key:
		"pick":
			if not in_hours():
				say("by_night")
				return
			gone("ball")
			cue("take", ball_at, -4.0)
			mode = HAS
			row = 0
			if num("threw") == 0:
				say("first")
		"throw":
			_throw()
		"talk":
			_question()


func _throw() -> void:
	var to := Vector2(hat().x - me().x, hat().z - me().z).normalized()
	_wide = to.dot(looks()) < cos(deg_to_rad(rule("aim_deg")))
	put("threw", mini(num("threw") + 1, 999))
	mode = OVER
	_fly = 0.0
	_from = me() + Vector3(0.0, 1.3, 0.0)
	var f := looks()
	ball_at = hat() if not _wide else over(local(me() + Vector3(f.x, 0.0, f.y) * 7.0).x, 0.4, 3.4)
	_long = clampf(_from.distance_to(ball_at) / 6.0, 0.7, 1.5)
	cue("throw", me(), -2.0)
	_ball(_from)


func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or pm._asking == self:
		return
	var duck := inside()
	if duck != _ducked:
		_ducked = duck
		if duck:
			say("ducks")
			if mode != LIES:
				_drop()
		_hat()
	if mode == LIES or mode == HAS:
		if flat(p, at(0.0, 9.0)) > rule("lost_m") and mode == HAS:
			_drop()
		return
	var t := minf(dt, 0.1)                # (where the machine is slower than the game his legs are, too)
	if mode == RUNS:
		_runs(t)
		return
	_fly += t
	var k := clampf(_fly / _long, 0.0, 1.0)
	var high := (rule("high_m") if mode == COMES else 1.6) * 4.0 * k * (1.0 - k)
	_ball(_from.lerp(ball_at, k) + Vector3(0.0, high, 0.0))
	if k < 1.0:
		return
	if mode == OVER:
		if _wide:
			_garden()
			return
		cue("catch", hat(), -4.0)
		gone("ball")
		mode = RUNS
		_goal_x = _next_x()
	else:
		_down(p)


## The hat goes along behind the wall to where it will throw from.
func _runs(t: float) -> void:
	var left := _goal_x - hat_x
	var by := clampf(left, -rule("hat_mps") * t, rule("hat_mps") * t)
	hat_x += by
	_hat()
	if absf(left - by) > 0.05:
		return
	mode = COMES
	_fly = 0.0
	_long = rule("fly_s")
	_from = hat()
	ball_at = _next_land()
	cue("throw", hat(), 0.0)
	thing("mark", ball_at + Vector3(0.0, -0.08, 0.0), yaw, Vector2(0.5, 0.5), 0.4, func(c: PoiCanvas) -> void: c.disc("dark", c.cx, c.cz, 1.6, c.gy, c.gy))      # its shadow
	_ball(_from)


func _r(what: String) -> float:
	_n += 1
	return draw01("%s%d|%d" % [what, num("threw"), _n])


func _next_x() -> float:
	return -_s() * lerpf(2.2, minf(half.x - 5.0, 9.0), _r("x"))


## Farther from him the longer the row is, and never farther than he can go while it flies.
func _next_land() -> Vector3:
	var p := local(me())
	var want := minf(rule("near_m") + rule("more_m") * float(row), rule("far_m"))
	var best: Vector2 = _land[0]
	var least := INF
	for l: Vector2 in _land:
		var bad := absf(l.distance_to(p) - want) + _r("l") * 1.4
		if bad < least:
			least = bad
			best = l
	return at(best.x, best.y)


func _down(p: Vector3) -> void:
	gone("mark")
	if flat(p, ball_at) > rule("catch_m"):
		cue("bounce", ball_at, 0.0)
		cue("laugh", hat(), -2.0)
		say("missed" if row == 0 else "missed_row", {"n": word("count%d" % row)})
		mode = LIES
		row = 0
		return
	row += 1
	cue("catch", ball_at, 0.0)
	gone("ball")
	if row < int(rule("wants")):
		mode = HAS
		say("caught%d" % row)
		return
	put("won", 1)
	mode = LIES
	ball_at = at(local(p).x, local(p).y)
	_ball(ball_at)
	_question()


## Past the hat: something that grew there comes back, and then the ball.
func _garden() -> void:
	cue("cabbage", ball_at, 2.0)
	mode = LIES
	row = 0
	ball_at = _spot_near(local(me()))
	_ball(ball_at)
	give({"hurt": 0.02})
	say("garden%d" % (num("threw") % 3 + 1))


func _drop() -> void:
	mode = LIES
	row = 0
	gone("mark")
	ball_at = _spot_near(Vector2(-_s() * 3.4, 9.2))
	_ball(ball_at)


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "in", "text": word("in")}, {"id": "over", "text": word("over")}])


func chose(id_c: String) -> void:
	if id_c in ["in", "over"]:
		end(id_c)
