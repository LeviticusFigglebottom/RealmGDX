extends PlaceMoment
## The floodgate: your hand on the wheel (MOMENTS.md 7). A wheel with four places, and the water answers at once. At the fourth the pond
## runs out, and the keepers' basin on the bank with it: on its floor lies the wedge that holds the wheel, and a word about where it ought
## to be held. The fourth does not hold: the wheel creeps back, and the water with it. Where he drives the wedge in, there it stays.
## `dial` 0 shut, 1 a hand's breadth, 2 half, 3 up; `shelf` 1 when he has been down there.

const PLACES: Array[String] = ["shut", "hand", "half", "up"]
const DECK := 1.0
const RIM := 1.0                          # how high the basin's wall stands

var up_for := 0.0                         # seconds it has stood at the fourth place
var _level := RIM                         # the water in the basin, over its foot
var _turn := 0.0                          # the wheel, as it is seen
var _tick := 0.0
var _side := 4.1                          # the wing's middle, from the channel's


func ready() -> void:
	var toll := hook("act:toll")          # the coppers' post stands two and a half metres past the wall, whatever the channel measures
	if not toll.is_empty():
		_side = PoiBody.turn(Vector2((toll["pos"] as Vector3).x, (toll["pos"] as Vector3).z) - mid, -yaw).x - 2.5 + 0.75
	if num("dial") == 3:                   # nothing hangs on a load: it has crept back by then
		put("dial", 2)
	up_for = 0.0
	_level = _wants()
	_turn = _angle()
	thing("wheel_post", over(_side, DECK, -1.66), yaw, Vector2(0.4, 0.4), 1.6, func(c: PoiCanvas) -> void:
		c.fill("timber", c.cx - 1, c.gy, c.cz - 1, c.cx, c.gy + 8, c.cz), true)
	thing("wheel", _hub(), yaw, Vector2(0.75, 0.4), 1.6, _draw_wheel, false, 1 + ended())
	thing("basin", basin(), yaw, Vector2(1.2, 1.2), 1.4, _draw_basin, true)
	thing("basin_water", basin(), yaw, Vector2(1.0, 1.0), 0.5, func(c: PoiCanvas) -> void:
		c.disc("water", c.cx, c.cz, 5.4, c.gy, c.gy))
	if num("shelf") == 0:
		thing("shelf", basin() + Vector3(0.0, 0.15, 0.0), yaw, Vector2(0.6, 0.6), 0.6, func(c: PoiCanvas) -> void:
			c.fill("plank", c.cx - 3, c.gy, c.cz - 1, c.cx + 2, c.gy, c.cz + 1)
			c.fill("timber", c.cx - 1, c.gy + 1, c.cz, c.cx + 1, c.gy + 1, c.cz))
	_ramp()
	_run()
	_place_water()


## A gate that spans a channel of its own has no earth banked against it: where the land lies lower than its floor, trodden steps go down from
## the wing to it.
func _ramp() -> void:
	var low := at(_side, 6.8).y
	var h := floor_y - low
	if h < 0.2:
		return
	h = minf(h, 1.8)
	thing("ramp", over(_side, -h, 5.0), yaw, Vector2(1.1, 4.0), h + 0.6, func(c: PoiCanvas) -> void:
		for q in c.vn(h):                  # one voxel down for two along: a man walks it
			c.fill("path" if q % 3 != 1 else "soil", c.vi(-0.72), c.gy - 4, c.cz + q * 2, c.vi(0.72), c.gy + c.vn(h) - 1 - q, c.cz + q * 2 + 1), true, c_of(h))


static func c_of(h: float) -> int:
	return roundi(h / S)


func _hub() -> Vector3:
	return over(_side, DECK + 1.15, -1.45)


func basin() -> Vector3:
	return at(_side + 0.95, 7.8)


func at_wheel() -> Vector3:
	return over(_side, DECK, -1.0)


func at_rack() -> Vector3:
	return over(_side, DECK, 1.7)


func at_basin() -> Vector3:
	return at(_side + 1.75, 6.35)


static func _draw_wheel(c: PoiCanvas) -> void:
	for q in 32:                           # an upright ring, four spokes and one long hand painted white: the place it stands at
		var a := float(q) * TAU / 32.0
		var i := c.cx + roundi(sin(a) * 4.4)
		var y := c.gy + 6 + roundi(cos(a) * 4.4)
		c.fill("iron", i, y, c.cz, i, y, c.cz)      # theme-lint: ok (a palette role, or this place's own names)
	c.fill("iron", c.cx - 4, c.gy + 6, c.cz, c.cx + 4, c.gy + 6, c.cz)      # theme-lint: ok (a palette role, or this place's own names)
	c.fill("iron", c.cx, c.gy + 2, c.cz, c.cx, c.gy + 6, c.cz)      # theme-lint: ok (a palette role, or this place's own names)
	c.fill("bone", c.cx, c.gy + 7, c.cz, c.cx, c.gy + 11, c.cz)


static func _draw_basin(c: PoiCanvas) -> void:
	c.ring("stone", c.cx, c.cz, 8.2, 5.8, c.gy, c.gy + 7)
	c.fill("dark", c.cx - 4, c.gy, c.cz - 4, c.cx + 4, c.gy, c.cz + 4)
	for q in 7:                            # the little stair, round the inside and down
		var a := float(q) * 0.55
		c.fill("moss", c.cx + roundi(sin(a) * 5.0), c.gy + 7 - q, c.cz + roundi(cos(a) * 5.0), c.cx + roundi(sin(a) * 5.6), c.gy + 7 - q, c.cz + roundi(cos(a) * 5.6))


## The water that comes under the gates, below them: none, a thread, a sheet, all of it.
func _run() -> void:
	gone("run")
	var d := num("dial")
	if d == 0:
		return
	var hw := [0.0, 0.5, 1.4, 2.6][d] as float
	thing("run", over(0.0, 0.06, -4.6), yaw, Vector2(3.0, 2.8), 0.6, func(c: PoiCanvas) -> void:
		var n := c.vn(hw)
		for k in range(c.cz - 18, c.cz + 18):
			for i in range(c.cx - n, c.cx + n + 1):
				if c.h(i, k, 7) < 0.3 + 0.12 * float(d):
					c.fill("snow", i, c.gy, k, i, c.gy, k), false, d)


func _angle() -> float:
	return -float(num("dial")) * PI * 0.5


## How high the basin stands for the place of the wheel.
func _wants() -> float:
	return [0.86, 0.74, 0.55, 0.0][num("dial")] as float


func _place_water() -> void:
	var w := get_thing("basin_water")
	if w != null:
		w.global_position = basin() + Vector3(0.0, _level, 0.0)
		w.visible = _level > 0.12
	var h := get_thing("wheel")
	if h != null:                          # it turns about its hub, which its drawing has six voxels over its foot
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, _turn)
		h.global_transform = Transform3D(b, _hub() - b * Vector3(0.0, 6.5 * S, 0.0))


## Does the floor of the basin lie bare; is the water on its way back?
func bare() -> bool:
	return num("dial") == 3 and up_for > rule("falls_s") and not rising()


func rising() -> bool:
	return num("dial") == 3 and up_for > rule("hold_s") - rule("warn_s")


func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = [{"key": "turn", "at": at_wheel(), "text": word("turn", {"next": word("to_" + PLACES[(num("dial") + 1) % 4])}), "reach": 1.3}]
	if num("shelf") == 1:
		if num("dial") < 3:
			out.append({"key": "wedge", "at": at_rack(), "text": word("wedge", {"now": word("at_" + PLACES[num("dial")])}), "reach": 1.3})
	else:
		out.append({"key": "reach", "at": at_basin(), "text": word("reach")} if num("dial") == 3 and up_for > rule("falls_s") else {"key": "look", "at": at_basin(), "text": word("look")})
	return out


func use(key: String) -> void:
	match key:
		"turn":
			put("dial", (num("dial") + 1) % 4)
			up_for = 0.0
			sound("hand_wheel_1", _hub(), 0.0)
			_answer()
			if num("dial") == 3:
				sound("pl_gurgle_1", basin(), 4.0, 0.7, 40.0)
		"look":
			sound("pl_plop_1", basin())
			say("full" if num("dial") < 3 else "sinking")
		"reach":
			if bare():
				put("shelf", 1)
				gone("shelf")
				sound("hand_wood_1", basin())
				show(word("shelf_title"), word("shelf"))
			else:
				sound("water_splash_1", basin(), 0.0, 0.8)
				say("wet")
				give({"hurt": 0.03})
		"wedge":
			var want := int(rule("right_at"))
			var d := num("dial")
			sound("impact_wood", at_rack(), 2.0)
			end("kept" if d == want else ("above" if d < want else "below"))


func _answer() -> void:
	var d := num("dial")
	_run()
	if d == 0:
		sound("pl_drip_1", over(0.0, 0.0, -2.5), 0.0)
	elif d == 1:
		sound("pl_gurgle_2", over(0.0, 0.0, -2.5), 0.0)
	elif d == 2:
		sound("hand_water", over(0.0, 0.0, -2.5), 4.0)
	else:
		sound("fall_surges", over(0.0, 0.0, -2.5), 6.0, 0.9, 90.0)
	say("is_" + PLACES[d])


func near(dt: float, p: Vector3) -> void:
	var want := _wants()
	if num("dial") == 3 and ended() == 0:
		var was := up_for
		up_for += dt
		if up_for > rule("hold_s"):         # the pawl is worn: it does not hold up there
			put("dial", 2)
			up_for = 0.0
			sound("hand_wheel_2", _hub(), 4.0, 0.8)
			say("back" if num("shelf") == 0 else "slips")
			_run()
		elif rising():
			want = 0.5 * (up_for - rule("hold_s") + rule("warn_s")) / rule("warn_s")
			if was <= rule("hold_s") - rule("warn_s"):
				sound("tide_turn", basin(), 6.0, 1.1, 40.0)
				if num("shelf") == 0:
					say("comes")
	_level = move_toward(_level, want, dt * 0.35)
	_turn = lerp_angle(_turn, _angle() + (0.2 * sin(time * 9.0) if rising() else 0.0), minf(dt * 5.0, 1.0))
	_tick -= dt
	if _tick <= 0.0 and ended() == 0 and flat(p, basin()) < 25.0:          # it clucks to itself: what is heard first here
		_tick = 7.0
		if num("shelf") == 0 and num("dial") < 3:
			sound("pl_gurgle_3", basin(), -2.0, 1.2, 25.0)
	_place_water()
