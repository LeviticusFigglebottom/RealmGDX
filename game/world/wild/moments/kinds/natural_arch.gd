extends PlaceMoment
## The natural arch: the hour of the light (MOMENTS.md 20). Once a day the sun stands in the line of the gate and lays a patch of light behind
## it, which wanders; there, where it falls at that hour, lies a small stone. Whoever stands still on it while the light is on him has two
## shadows; the second one grows, and points to something at the arch's foot. He takes it, or leaves it where the hand lies.
## The sun is AtmosphereRig's own: from 104 degrees (east) at six over the south to -104 at nineteen, 5 to 56 degrees high.
## `shown` 1: the shadow has pointed, and what it pointed at can be found.

const DAWN_DEG := 104.0                   # AtmosphereRig.SUN_YAW_DAWN_DEG; at 19 h the same the other way
const NEAR_STONE := 0.75

var _best := 12.0                         # the hour at which the light lies on the stone
var _far := 4.0                           # how far behind the gate it falls then
var _behind := -1.0                       # on which side of the arch
var _stood := 0.0                         # seconds he has stood still in it
var _told := false
var _sun := false
var _asked := -1.0


func ready() -> void:
	var line := wrapf(rad_to_deg(yaw), -180.0, 180.0)      # the way through the gate, and which of its two ends the sun comes to
	_behind = -1.0
	if absf(line) > 90.0:
		line = wrapf(line + 180.0, -180.0, 180.0)
		_behind = 1.0
	_best = 6.0 + 13.0 * (DAWN_DEG - line) / (2.0 * DAWN_DEG)
	_far = clampf(3.6 / tan(deg_to_rad(height_deg(_best))), 3.2, minf(half.y - 1.2, 5.6))
	_stood = 0.0
	_told = false
	thing("stone", stone(), yaw, Vector2(0.6, 0.6), 0.5, func(c: PoiCanvas) -> void:
		c.disc("stone", c.cx, c.cz, 3.6, c.gy, c.gy)
		for s: int in [-1, 1]:             # two hollows, as wide as feet
			c.fill("dark" if ended() != 0 else "rubble", c.cx + s, c.gy, c.cz - 1, c.cx + s, c.gy, c.cz + 1), false, int(ended() != 0))
	if ended() != 0 and String(end_row()["id"]) == "left":
		thing("gift", found(), yaw, Vector2(0.4, 0.4), 0.4, func(c: PoiCanvas) -> void:
			c.fill("gold", c.cx - 1, c.gy, c.cz, c.cx + 1, c.gy, c.cz))      # theme-lint: ok (a palette role, or this place's own names)


static func height_deg(h: float) -> float:
	return clampf(5.0 + sin(clampf((h - 5.5) / 13.5, 0.0, 1.0) * PI) * 51.0, 5.0, 60.0)


func stone() -> Vector3:
	return at(0.0, _behind * _far)


## At the arch's foot, on that side of the way where nobody rests: what the shadow's hand lies on.
func found() -> Vector3:
	var h := hook("act:rest")
	var s := 1.0
	if not h.is_empty():
		s = -signf(PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw).x)
	return at(s * 1.75, _behind * (_far - 2.2))


## How far the light lies beside the stone now, in metres (INF when the sun is on another side of the rock).
func aside() -> float:
	var h := hour()
	if h < 6.0 or h > 18.8:
		return INF
	var off := (_best - h) / 13.0 * 2.0 * DAWN_DEG
	return _behind * _far * tan(deg_to_rad(off)) if absf(off) < 40.0 else INF


func patch() -> Vector3:
	return over(aside(), 0.0, _behind * _far)


func shines() -> bool:                    # (the sky is asked twice a second)
	if _asked < 0.0 or time - _asked > 0.5:
		_asked = time
		_sun = String(sky()["state"]) in ["clear", "heatwave"]
	return _sun


## Is the light on the stone?
func on_stone() -> bool:
	return shines() and absf(aside()) < rule("wide_m")


func spots() -> Array:
	if ended() != 0:
		return [{"key": "names", "at": hook_at("act:ritual", 0.0, 0.2), "text": word("names")}] if shines() and absf(aside()) < 3.0 else []
	var out: Array = [{"key": "stone", "at": stone(), "text": word("stone"), "reach": 1.2}]
	if num("shown") == 1:
		out.append({"key": "hand", "at": found(), "text": word("hand"), "reach": 1.3})
	return out


func use(key: String) -> void:
	match key:
		"stone":
			sound("hand_scrape_1", stone(), -8.0)
			if on_stone():
				say("now" if num("shown") == 0 else "points")
			elif not shines() and absf(aside()) < 6.0:
				say("no_sun")
			elif absf(aside()) < 6.0:
				say("near", {"side": word("side_%s" % ("e" if hour() < _best else "w"))})
			else:
				say("when", {"when": word("at_" + _part(_best))})
		"hand":
			sound("hand_scrape_2", found())
			ask(word("found_title"), word("found_text"), [{"id": "take", "text": word("take")}, {"id": "let", "text": word("let")}])
		"names":
			sound("pl_whispers", hook_at("act:ritual", 0.0, 0.2), -10.0)
			tell(String((doc["names"] as Array)[posmod(day() + tale, (doc["names"] as Array).size())]))


static func _part(h: float) -> String:
	if h < 9.5:
		return "morning"
	if h < 11.5:
		return "forenoon"
	if h < 13.5:
		return "noon"
	return "afternoon" if h < 16.5 else "evening"


func chose(id_c: String) -> void:
	end("took" if id_c == "take" else "left")


func near(dt: float, p: Vector3) -> void:
	var a := aside()
	if not is_finite(a) or absf(a) > 5.0 or not shines():
		for n: String in ["light", "light_low", "second"]:
			gone(n)
		_stood = 0.0
		return
	var q := patch()
	if not has_thing("light"):
		q = foot(q) - Vector3(0.0, 0.07, 0.0)          # no more than a skin of it over the ground
	else:
		q.y = get_thing("light").global_position.y if absf(a) < 3.0 else q.y
	thing("light", q, yaw, Vector2(1.1, 0.8), 0.3, func(c: PoiCanvas) -> void:
		for k in range(c.vk(-0.7), c.vk(0.7)):
			for i in range(c.vi(-1.0), c.vi(1.0)):
				if (i + k) % 3 == 0 and Vector2(float(i - c.cx) / 8.0, float(k - c.cz) / 5.6).length() < 1.0:
					c.fill("snow", i, c.gy, k, i, c.gy, k))
	lamp("light_low", q + Vector3(0.0, 0.7, 0.0), "lamp", 2.6, 2.8)
	if ended() != 0:
		return
	# He stands in it, and still.
	var on := on_stone() and flat(p, stone()) < NEAR_STONE
	if on and pace() < 0.25:
		if _stood <= 0.0:
			sound("pl_breath_near_1", stone(), -6.0)
			say("two")
		_stood += dt
		if _stood >= rule("still_s") and num("shown") == 0:
			put("shown", 1)
			sound("pl_crystal_chime_2", found(), -4.0, 0.8)
			say("points")
	elif _stood > 0.0 and num("shown") == 0:                 # it is shy
		_stood = 0.0
		sound("pl_breath_near_2", stone(), -6.0, 1.2)
		say("flinch")
	if (_stood > 0.0 or num("shown") == 1) and on_stone():
		_shadow(1.0 if num("shown") == 1 else clampf(_stood / rule("still_s"), 0.1, 1.0))
	else:
		gone("second")


## The second shadow: thin on the ground, from the stone towards the thing; it grows as he keeps still, and one arm goes out when it points.
func _shadow(k: float) -> void:
	var from := stone()
	var to := found()
	var step := int(k * 4.0)
	thing("second", from - Vector3(0.0, 0.05, 0.0), atan2(to.x - from.x, to.z - from.z), Vector2(0.7, 2.6), 0.3, func(c: PoiCanvas) -> void:
		var long := 6 + step * 3
		c.fill("dark", c.cx - 1, c.gy, c.cz + 2, c.cx - 1, c.gy, c.cz + long / 2)
		c.fill("dark", c.cx + 1, c.gy, c.cz + 2, c.cx + 1, c.gy, c.cz + long / 2)
		c.fill("dark", c.cx - 1, c.gy, c.cz + long / 2, c.cx + 1, c.gy, c.cz + long - 3)
		c.disc("dark", c.cx, c.cz + long - 1, 1.5, c.gy, c.gy)
		if step >= 4:
			c.fill("dark", c.cx + 2, c.gy, c.cz + long - 5, c.cx + 2, c.gy, c.vk(2.3)), false, step)
