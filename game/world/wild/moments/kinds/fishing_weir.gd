extends PlaceMoment
## The fishing weir: Grandmother (MOMENTS.md 4). He stands on the last plank and does not stir; what lives in the deep bay goes round, nearer
## each time; the float nods falsely some times and once goes under, and then the key, at once. What he has caught lies in his arms (`held`,
## kept) until he lets it go or sells it, and the bay shows which for good.

enum {STILL, WAITS}
const BACK := "back"

var mode := STILL
var stand := Vector3.ZERO                 # the last plank of the walk
var bay := Vector3.ZERO                   # the middle of her round, on the water
var round_no := 0
var falses := 2                           # so many false nods this time
var under := false                        # the float is down: now
var _next := 0.0
var _since := 0.0
var _nod := -9.0
var _tries := 0
var _side := 1.0
var _spoke := false


func ready() -> void:
	mode = STILL
	under = false
	stand = hook_at("act:help", 0.0, -5.6)
	var l := PoiBody.turn(Vector2(stand.x, stand.z) - mid, -yaw)
	var h := hook("person:fisher")
	_side = 1.0 if h.is_empty() or PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw).x < 0.0 else -1.0
	bay = _on_water(l.x + _side * 1.6, l.y - 3.0)
	if ended() == 0:
		thing("float", _on_water(l.x + _side * 0.4, l.y - 1.7), yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void:
			c.disc("bone", c.cx, c.cz, 1.0, c.gy - 1, c.gy, 1)
			c.disc("cloth", c.cx, c.cz, 1.0, c.gy + 1, c.gy + 2, 1)
			c.fill("feather", c.cx, c.gy + 3, c.cz, c.cx, c.gy + 3, c.cz))
	if ended() == 0 or _how() == "freed":
		thing(BACK, bay, yaw, Vector2(0.4, 1.0), 0.5, func(c: PoiCanvas) -> void: _draw_back(c, _skin()))
		_swim(0.0, 2.4, -0.3)
	if ended() == 0 and num("held") == 1:
		thing("catch", _beside(), yaw, Vector2(0.5, 1.1), 0.8, _draw_trap if posmod(tale, 3) == 2 else func(c: PoiCanvas) -> void: _draw_fish(c, _skin()), false, posmod(tale, 3))
		gone(BACK)
	if ended() != 0 and _how() != "freed":        # the fisher's hat, down from its nail
		thing("hat", at(l.x + _side * 1.6, l.y + 11.4), yaw, Vector2(0.4, 0.4), 1.8, func(c: PoiCanvas) -> void:
			c.post("timber", c.cx, c.cz, c.vy(1.2), 1)
			c.disc("hide", c.cx, c.cz, 2.6, c.vy(1.2) + 1, c.vy(1.2) + 1, 1)
			c.disc("hide", c.cx, c.cz, 1.6, c.vy(1.2) + 2, c.vy(1.2) + 3, 1))


func _skin() -> String:                     # a pike, a salmon, eels
	return ["moss", "iron", "dark"][posmod(tale, 3)]      # theme-lint: ok (a palette role)


func _how() -> String:
	return String(end_row().get("id", ""))


func _beside() -> Vector3:
	var q := PoiBody.turn(Vector2(0.0, 1.4), yaw)
	return foot(Vector3(stand.x + q.x, stand.y, stand.z + q.y))


## On the water: the pond's own is level with the body's floor, worldgen's lies where it laid it.
func _on_water(x: float, z: float) -> Vector3:
	var told := PoiBody.told(PoiBody.planned((pm.pl.bodies.rows[id] as Dictionary)["row"]))
	return over(x, float(told.get("water", 0.0)), z)


func spots() -> Array:
	if ended() != 0:
		return []
	if num("held") == 1:
		return [{"key": "look", "at": stand, "text": word("look")}]
	return [{"key": "wait", "at": stand, "text": word("wait")} if mode == STILL else {"key": "strike", "at": stand, "text": word("strike")}]


func use(key: String) -> void:
	match key:
		"look":
			_choose()
		"wait":
			if bool(sky().get("frost", false)):
				say("ice")
				return
			mode = WAITS
			_since = time
			_tries += 1
			round_no = 0
			under = false
			falses = 2 + int(draw01("false%d" % _tries) * 2.0)
			_next = time + rule("round_s") + 1.5
			say("still")
		"strike":
			if under:
				put("held", 1)
				sound("water_surface_1", bay, 2.0)
				again()
				_choose()
				return
			sound("water_splash_1", bay, 4.0)
			say("early")
			give({"hurt": 0.02, "minutes": 10})
			_off()


func _off() -> void:
	mode = STILL
	under = false
	_since = time


func _choose() -> void:
	ask(word("held_title"), word("held"), [{"id": "free", "text": word("free")}, {"id": "sell", "text": word("sell"), "hint": word("sell_hint")}])


func chose(choice: String) -> void:
	if num("held") != 1 or ended() != 0:
		return
	sound("pl_fish_jump_1" if choice == "free" else "pe_tool_pack_1", bay if choice == "free" else stand, 2.0)
	end("freed" if choice == "free" else "sold")


func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:
		if has_thing(BACK) and flat(p, stand) < 16.0:      # she comes when he does
			_swim(time * 0.55, 1.5, 0.02)
			if not _spoke and flat(p, stand) < 5.0:
				_spoke = true
				sound("pl_plop_1", bay)
				say("comes")
		return
	if num("held") == 1:
		return
	var t := time - _since
	if mode == STILL:
		_bob(0.0)
		_swim(time * 0.3, 2.4, -0.3 if t > 0.5 else -0.1)
		return
	if t > 1.5 and (pace() > rule("stir_mps") or flat(p, stand) > 1.9):
		say("stirred")
		sound("water_submerge_2", bay)
		_off()
		return
	var near_now := clampf(float(round_no) / float(falses), 0.0, 1.0)
	_swim(time * 0.9, lerpf(2.4, 1.1, near_now), lerpf(-0.12, 0.06, near_now))
	_bob(-0.34 if under else -0.12 * maxf(1.0 - absf(time - _nod - 0.2) / 0.2, 0.0))
	if time < _next:
		return
	if under:                                # too late: she has had the worm, and begins again
		under = false
		round_no = 0
		_next = time + rule("round_s")
		say("late")
		return
	round_no += 1
	if round_no <= falses:
		_nod = time
		sound("pl_plop_2", bay, -6.0, 1.3)
		say("nod%d" % mini(round_no, 3))
		_next = time + rule("round_s")
	else:
		under = true
		sound("water_submerge_1", bay, 6.0, 0.8)
		_next = time + rule("window_s")


func _bob(y: float) -> void:
	var f := get_thing("float")
	if f != null:
		f.position.y = bay.y + y + sin(time * 1.7) * 0.02


func _swim(a: float, r: float, y: float) -> void:
	var b := get_thing(BACK)
	if b != null:
		b.global_transform = Transform3D(Basis(Vector3.UP, -a), bay + Vector3(cos(a) * r, y, sin(a) * r))


static func _draw_back(c: PoiCanvas, skin: String) -> void:
	for q in 14:
		var u := absf(float(q) - 6.5) / 7.0
		var w := int(2.0 * (1.0 - u))
		c.fill(skin if q % 3 != 0 else "dark", c.cx - w, c.gy - 1, c.cz - 7 + q, c.cx + w, c.gy - 1 + int(1.6 * (1.0 - u)), c.cz - 7 + q)
	c.fill("dark", c.cx, c.gy + 1, c.cz + 1, c.cx, c.gy + 2, c.cz + 3)


static func _draw_fish(c: PoiCanvas, skin: String) -> void:
	for q in 15:
		var w := 1 if q < 3 or q > 11 else 2
		c.fill(skin if q % 4 != 0 else "bark", c.cx - w, c.gy + 1, c.cz - 7 + q, c.cx + w, c.gy + 2, c.cz - 7 + q)
		c.fill("bone", c.cx - w + 1, c.gy, c.cz - 7 + q, c.cx + w - 1, c.gy, c.cz - 7 + q)
	c.fill("bark", c.cx - 2, c.gy, c.cz + 8, c.cx + 2, c.gy + 1, c.cz + 8)
	c.fill("gold", c.cx - 1, c.gy + 3, c.cz - 5, c.cx - 1, c.gy + 3, c.cz - 5)      # theme-lint: ok (this place's own names)
	c.fill("gold", c.cx + 1, c.gy + 3, c.cz - 5, c.cx + 1, c.gy + 3, c.cz - 5)      # theme-lint: ok (this place's own names)


static func _draw_trap(c: PoiCanvas) -> void:
	c.taper("straw", Vector3(c.cx, c.gy + 2, c.cz - 7), Vector3(c.cx, c.gy + 2, c.cz + 6), 3.0, 1.4)
	for q in 4:
		c.fill("timber", c.cx - 2, c.gy, c.cz - 6 + q * 3, c.cx + 2, c.gy, c.cz - 6 + q * 3)
	for q2 in 5:
		c.fill("dark", c.cx - 2 + q2, c.gy + 4 + q2 % 2, c.cz - 4 + q2, c.cx - 2 + q2, c.gy + 4 + q2 % 2, c.cz - 2 + q2)
