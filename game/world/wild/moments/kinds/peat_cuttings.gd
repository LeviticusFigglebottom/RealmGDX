extends PlaceMoment
## The peat cuttings: what the bog kept (MOMENTS.md 5). He takes the cutter's long iron and pushes it down in a pegged cut of 7 by 7 paces,
## eight times a day. Every push says how near it is, in the hand, in the ear and by the hazel stick that marks it: the nearer, the shorter.
## Where it knocks he digs, and what comes out he gives back or carries to town.

const N := 7
const PITCH := 1.0
const FIND := "find"

var plot := Vector3.ZERO                  # the middle of the pegged cut
var _side := 1.0
var _asked := ""                          # what the card said last: he may touch it first and choose after


func ready() -> void:
	_asked = ""
	var h := hook("person:cutter")
	_side = -1.0 if h.is_empty() or PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw).x < 0.0 else 1.0
	plot = at(_side * 7.0, half.y + 4.8)
	if ended() != 0:
		if String(end_row()["id"]) == "back":        # a green place among the black
			thing("closed", _cell_at(kept()), yaw, Vector2(1.5, 1.5), 0.6, func(c: PoiCanvas) -> void:
				c.disc("moss", c.cx, c.cz, 9.0, c.gy, c.gy, 1)
				for q in 9:
					var a := TAU * float(q) / 9.0
					c.fill("char", c.vi(cos(a) * 1.25), c.gy, c.vk(sin(a) * 1.25), c.vi(cos(a) * 1.25) + 1, c.gy + 1, c.vk(sin(a) * 1.25) + 1))
		else:
			_set_find(at(_side * 9.4, half.y + 0.4))
		return
	var e := (float(N) * 0.5 + 0.2) * PITCH
	for q in 4:
		thing("peg%d" % q, _in_plot(e if q % 2 == 0 else -e, e if q < 2 else -e), yaw, Vector2(0.2, 0.2), 1.1, func(c: PoiCanvas) -> void:
			c.post("timber", c.cx, c.cz, c.vy(0.8), 1)
			c.fill("cloth", c.cx, c.vy(0.8) + 1, c.cz, c.cx + 1, c.vy(0.8) + 1, c.cz))
	for q in 12:                              # the cut's edge: turfs laid between the pegs
		var u := (float(q % 3) - 1.0) * 2.0
		@warning_ignore("integer_division")
		var l: Vector2 = [Vector2(u, e), Vector2(u, -e), Vector2(e, u), Vector2(-e, u)][q / 3]
		thing("turf%d" % q, _in_plot(l.x, l.y), yaw + (PI * 0.5 if q >= 6 else 0.0), Vector2(0.7, 0.2), 0.4, func(c: PoiCanvas) -> void:
			c.fill("char", c.cx - 4, c.gy - 1, c.cz - 1, c.cx - 1, c.gy, c.cz)
			c.fill("dark", c.cx + 1, c.gy - 1, c.cz, c.cx + 4, c.gy, c.cz + 1))
	if num("iron") == 0:      # theme-lint: ok (a palette role)
		thing("iron", iron_at(), yaw, Vector2(0.3, 0.3), 2.2, func(c: PoiCanvas) -> void:      # theme-lint: ok (a palette role)
			c.post("iron", c.cx, c.cz, c.vy(1.7), 1)      # theme-lint: ok (a palette role)
			c.fill("timber", c.cx - 2, c.vy(1.7) + 1, c.cz, c.cx + 2, c.vy(1.7) + 1, c.cz))
	_sticks()
	if num("out") == 1:
		_set_find(_cell_at(kept()))


func iron_at() -> Vector3:
	return _in_plot(0.0, -(float(N) * 0.5 + 0.9) * PITCH)


func _in_plot(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return foot(Vector3(plot.x + q.x, plot.y, plot.z + q.y))


# ------------------------------------------------------------------ the cut

## Where it lies: a cell of the cut, never in its outermost row.
func kept() -> int:
	return (1 + int(draw01("x", false) * float(N - 2))) + (1 + int(draw01("z", false) * float(N - 2))) * N


func _cell_at(n: int) -> Vector3:
	@warning_ignore("integer_division")
	return _in_plot((float(n % N) - float(N - 1) * 0.5) * PITCH, (float(n / N) - float(N - 1) * 0.5) * PITCH)


## The cell under his feet, the nearest one when he stands outside.
func cell_of(p: Vector3) -> int:
	var l := PoiBody.turn(Vector2(p.x - plot.x, p.z - plot.z), -yaw) / PITCH + Vector2.ONE * float(N - 1) * 0.5
	return clampi(roundi(l.x), 0, N - 1) + clampi(roundi(l.y), 0, N - 1) * N


static func apart(a: int, b: int) -> int:
	@warning_ignore("integer_division")
	return maxi(absi(a % N - b % N), absi(a / N - b / N))


func pushes() -> int:
	return num("tries") if num("day", -1) == day() else 0


# ------------------------------------------------------------------ what he does

func spots() -> Array:
	if ended() != 0:
		return []
	if num("out") == 1:
		return [{"key": "look", "at": _still(_cell_at_flat(kept())), "text": word("look")}]
	if num("found") == 1:
		return [{"key": "dig", "at": _still(_cell_at_flat(kept())), "text": word("dig")}]
	if num("iron") == 0:      # theme-lint: ok (a palette role)
		return [{"key": "iron", "at": _still(_flat(0.0, -(float(N) * 0.5 + 0.9) * PITCH)), "text": word("iron")}]      # theme-lint: ok (a palette role)
	return [{"key": "push", "at": _still(_cell_at_flat(cell_of(me()))), "text": word("push"), "reach": 0.8}]


## The same without a look at the ground (it is asked every frame): as high as he stands when he stands there.
func _flat(x: float, z: float) -> Vector3:
	var q := PoiBody.turn(Vector2(x, z), yaw)
	return Vector3(plot.x + q.x, plot.y, plot.z + q.y)


func _cell_at_flat(n: int) -> Vector3:
	@warning_ignore("integer_division")
	return _flat((float(n % N) - float(N - 1) * 0.5) * PITCH, (float(n / N) - float(N - 1) * 0.5) * PITCH)


func _still(p: Vector3) -> Vector3:
	var m := me()
	return Vector3(p.x, m.y, p.z) if m.is_finite() and flat(m, p) < 2.0 and absf(m.y - p.y) < 3.0 else p


func use(key: String) -> void:
	match key:
		"iron":      # theme-lint: ok (a palette role)
			put("iron", 1)      # theme-lint: ok (a palette role)
			gone("iron")      # theme-lint: ok (a palette role)
			sound("hand_strain_1", plot)
			say("taken")
		"push":
			_push(cell_of(me()))
		"dig":
			sound("pe_tool_spade_1", plot, 2.0)
			give({"minutes": int(rule("dig_minutes"))})
			put("out", 1)
			_sticks()
			_set_find(_cell_at(kept()))
			sound("pl_gurgle_1", _cell_at(kept()), 2.0, 0.7)
			_choose(word("found"))
		"look":
			_choose(word("found"))


func _push(n: int) -> void:
	if num("day", -1) != day():
		for q in int(rule("pushes")):
			put("p%d" % q, -1)
		put("day", day())
		put("tries", 0)
	var done := num("tries")
	if done >= int(rule("pushes")):
		say("enough")
		return
	put("p%d" % done, n)
	put("tries", done + 1)
	var d := apart(n, kept())
	var at_it := _cell_at(n)
	_sticks()
	if d == 0:
		put("found", 1)
		sound("pl_far_knock_1", at_it, 8.0, 1.1)
		say("knock")
		return
	sound(["", "pe_step_mud_heavy_1", "pe_step_mud_common_1", "pe_step_mud_light_1"][mini(d, 3)], at_it, 2.0, [1.0, 1.5, 1.15, 0.8][mini(d, 3)])
	if d == 1:                               # nearly: the iron hums on it
		sound("pl_timber_groan_2", at_it, -8.0, 1.5)
	say("feel%d" % mini(d, 4))
	if done + 1 >= int(rule("pushes")):
		say("last")


## A hazel stick at each push of the day: as long as it was far off.
func _sticks() -> void:
	for q in int(rule("pushes")):
		var n := num("p%d" % q, -1)
		if n < 0 or num("day", -1) != day() or num("out") == 1:
			gone("stick%d" % q)
			continue
		var tall := 0.25 + 0.2 * float(mini(apart(n, kept()), 5))
		thing("stick%d" % q, _cell_at(n), yaw, Vector2(0.2, 0.2), 1.6, func(c: PoiCanvas) -> void:
			c.post("bark", c.cx, c.cz, c.vy(tall), 1)
			c.fill("leaf", c.cx, c.vy(tall) + 1, c.cz, c.cx, c.vy(tall) + 1, c.cz), false, roundi(tall * 100.0))


func _choose(text: String) -> void:
	_asked = text
	ask(word("found_title"), text, [{"id": "touch", "text": word("touch")}, {"id": "back", "text": word("back")}, {"id": "carry", "text": word("carry"), "hint": word("carry_hint")}])


func chose(choice: String) -> void:
	if num("out") != 1 or ended() != 0:
		return
	if choice == "touch":
		sound("pe_door_locked_1" if posmod(tale, 3) == 0 else "pl_breath_near_1", _cell_at(kept()))
		_choose(word("touched"))
		return
	sound("pl_gurgle_2" if choice == "back" else "hand_strain_2", _cell_at(kept()), 4.0, 0.7)
	end("back" if choice == "back" else "carried")


## A door that stands, a boat with a bed in it, a god with one white eye.
func _set_find(p: Vector3) -> void:
	thing(FIND, p, yaw, Vector2(1.5, 1.5), 2.6, [_draw_door, _draw_boat, _draw_god][posmod(tale, 3)], true, posmod(tale, 3))


static func _draw_door(c: PoiCanvas) -> void:
	c.fill("dark", c.vi(-0.65), c.gy, c.cz - 1, c.vi(0.65), c.vy(2.2), c.cz + 1)
	c.clear(c.vi(-0.45), c.gy, c.cz - 1, c.vi(0.45), c.vy(2.0), c.cz + 1)
	c.bands("deadwood", c.vi(-0.45), c.gy, c.cz, c.vi(0.45), c.vy(2.0), c.cz)
	c.fill("iron", c.vi(0.3), c.vy(1.0), c.cz + 1, c.vi(0.4), c.vy(1.1), c.cz + 1)      # theme-lint: ok (a palette role)
	for y: float in [0.4, 1.6]:
		c.fill("rust", c.vi(-0.45), c.vy(y), c.cz + 1, c.vi(0.1), c.vy(y), c.cz + 1)
	c.disc("char", c.cx, c.cz, 7.0, c.gy, c.gy, 1)


static func _draw_boat(c: PoiCanvas) -> void:
	for q in 20:
		var u := absf(float(q) - 9.5) / 10.0
		var w := int(4.4 * sqrt(1.0 - u * u * 0.9))
		c.fill("dark", c.cx - w, c.gy, c.cz - 10 + q, c.cx + w, c.gy, c.cz - 10 + q)
		c.fill("deadwood", c.cx - w, c.gy + 1, c.cz - 10 + q, c.cx - w, c.gy + 3 + int(u * 2.0), c.cz - 10 + q)
		c.fill("deadwood", c.cx + w, c.gy + 1, c.cz - 10 + q, c.cx + w, c.gy + 3 + int(u * 2.0), c.cz - 10 + q)
	c.fill("cloth", c.cx - 2, c.gy + 1, c.cz - 5, c.cx + 2, c.gy + 2, c.cz + 3)
	c.fill("bone", c.cx - 2, c.gy + 1, c.cz + 4, c.cx + 2, c.gy + 3, c.cz + 6)


static func _draw_god(c: PoiCanvas) -> void:
	c.taper("dark", Vector3(c.cx, c.gy, c.cz), Vector3(c.cx, c.vy(1.7), c.cz), 2.6, 2.0)
	c.disc("dark", c.cx, c.cz, 2.8, c.vy(1.7), c.vy(2.1), 1)
	c.disc("deadwood", c.cx, c.cz, 2.0, c.vy(2.1) + 1, c.vy(2.1) + 2, 1)
	c.fill("bone", c.cx + 1, c.vy(1.9), c.cz + 2, c.cx + 1, c.vy(1.9) + 1, c.cz + 3)      # the eye
	c.fill("char", c.cx - 1, c.vy(1.9), c.cz + 2, c.cx - 1, c.vy(1.9), c.cz + 3)
	c.fill("char", c.cx - 1, c.vy(1.75), c.cz + 2, c.cx + 1, c.vy(1.75), c.cz + 3)
	c.disc("char", c.cx, c.cz, 5.0, c.gy, c.gy, 1)
