extends PlaceMoment
## The bee garden: tell the bees (MOMENTS.md 10). When somebody has died in a house the bees must be told, or they leave. The keeper cannot
## say it, so he goes from stand to stand, walking: whoever runs among them is stung and begins again. Four hum when he knocks and speaks;
## one is silent, and under that one lies why. What he tells them, the truth or a kindness, he settles at the first stand, and they act on it.

const STANDS := 5
const TRUE := 1
const KIND := 2

var stands: Array[Vector3] = []           # where he stands before each: four benches, then the old wall
var hives: Array[Vector3] = []            # where the ribbon goes
var gate := Vector3.ZERO
var _keeper := Vector3.ZERO
var _fast := 0.0
var _met := false
var _asks := -1                           # the stand his answer is for
var _hum_from := -9.0
var _hum_at := -1


func ready() -> void:
	_places()
	var told := num("told")
	var over_now := ended()
	for i in STANDS:
		if told & (1 << i) or over_now != 0:
			thing("ribbon%d" % i, hives[i], yaw, Vector2(0.3, 0.2), 0.8, func(c: PoiCanvas) -> void:
				c.fill("dark", c.cx - 1, c.vy(0.35), c.cz, c.cx + 1, c.vy(0.45), c.cz)
				c.fill("dark", c.cx - 1, c.gy, c.cz, c.cx - 1, c.vy(0.35), c.cz)
				c.fill("dark", c.cx + 1, c.gy + 1, c.cz, c.cx + 1, c.vy(0.35), c.cz))
	if over_now != 0:
		var q := silent()
		thing("skep", foot(stands[q] + (hives[q] - stands[q]) * 0.6), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:      # the one he lifted, on its side
			c.taper("straw", Vector3(c.cx, c.gy + 2, c.cz - 3), Vector3(c.cx, c.gy + 2, c.cz + 3), 3.0, 1.0))
		if String(end_row()["id"]) == "told":
			thing("bees", gate + Vector3(0.0, 1.6, 0.0), yaw, Vector2(0.6, 0.6), 0.9, _draw_bees)


func _places() -> void:
	stands.clear()
	hives.clear()
	var benches: Array[Vector2] = []
	var walls: Array[Vector2] = []
	for h: Dictionary in pm.pl.bodies.hooks_of(id, "bees"):
		var l := PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw)
		(walls if _is_wall(l) else benches).append(l)
	benches.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y if absf(a.y - b.y) > 0.5 else a.x < b.x)
	while benches.size() < 4:
		@warning_ignore("integer_division")
		benches.append(Vector2(4.9 * (1.0 if benches.size() % 2 == 0 else -1.0), 2.0 - 4.4 * float(benches.size() / 2)))
	var side := 1.0
	var keeper := hook("person:beekeeper")
	if not keeper.is_empty() and PoiBody.turn(Vector2((keeper["pos"] as Vector3).x, (keeper["pos"] as Vector3).z) - mid, -yaw).x < 0.0:
		side = -1.0
	for b: Vector2 in benches.slice(0, 4):
		var s := signf(b.x)
		stands.append(at(s * 1.5, b.y + 0.2))      # from the walk: between a bench and the next bed there is hardly room
		hives.append(over(s * 3.2, 1.0, b.y - 0.05))
	var wz := walls[0].y if not walls.is_empty() else -half.y * 0.6
	stands.append(at(-side * 2.6, wz + 0.5))
	hives.append(over(-side * 2.6, 1.0, wz - 0.35))
	_keeper = keeper_at()
	gate = at(1.0, half.y - 2.4)


## The wall's hooks lie the farthest back, both at one depth.
func _is_wall(l: Vector2) -> bool:
	for h: Dictionary in pm.pl.bodies.hooks_of(id, "bees"):
		if PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw).y < l.y - 0.5:
			return false
	return true


func keeper_at() -> Vector3:
	var h := hook("person:beekeeper")
	if h.is_empty():
		return at(0.0, half.y - 6.0)
	var l := PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw)
	return at(l.x - signf(l.x) * 1.1, l.y)


## The one that knows already.
func silent() -> int:
	return int(draw01("silent", false) * float(STANDS))


func told_count() -> int:
	var n := 0
	for i in STANDS:
		n += (num("told") >> i) & 1
	return n


func spots() -> Array:
	if ended() != 0:
		return []
	if num("ribbons") == 0:
		return [{"key": "ask", "at": _keeper, "text": word("ask")}]
	var out: Array = []
	for i in STANDS:
		if not num("told") & (1 << i):
			out.append({"key": "h%d" % i, "at": stands[i], "text": word("lift" if i == silent() and told_count() == STANDS - 1 else "knock"), "reach": 1.9})
	return out


func use(key: String) -> void:
	if not in_hours():
		say("dark")
		return
	if key == "ask":
		put("ribbons", 1)
		sound("pl_sob_1", _keeper, -6.0)
		show(word("ask_title"), word("asked"))
		return
	var i := int(key.trim_prefix("h"))
	sound("pe_door_knock_2", hives[i], -4.0, 1.3)
	if i == silent():
		if told_count() < STANDS - 1:
			say("silence")
			return
		put("told", num("told") | (1 << i))
		sound("pl_hive", hives[i], -8.0, 0.8, 14.0)
		end("told" if num("said") == TRUE else "lied")
		return
	if num("said") == 0:
		_asks = i
		ask(word("tell_title"), word("tell"), [{"id": "true", "text": word("true_row")}, {"id": "kind", "text": word("kind_row")}])
		return
	_tell(i)


func chose(choice: String) -> void:
	if _asks < 0 or ended() != 0 or not choice in ["true", "kind"]:
		return
	put("said", TRUE if choice == "true" else KIND)
	_tell(_asks)
	_asks = -1


func _tell(i: int) -> void:
	put("told", num("told") | (1 << i))
	sound("pl_hive", hives[i], 2.0, 1.0 if num("said") == TRUE else 1.35, 16.0)
	var n := told_count()
	ready()
	if num("said") == TRUE:
		say(["hum1", "hum2", "hum3", "hum4"][clampi(n - 1, 0, 3)])
	else:
		say(["shrill1", "shrill2", "shrill3", "shrill4"][clampi(n - 1, 0, 3)])
	_hum_at = i
	_hum_from = time


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		var b := get_thing("bees")
		if b == null:
			return
		if flat(p, gate) < 7.0:                # they come to the gate, and then along
			b.global_position = b.global_position.lerp(p + Vector3(0.45, 1.35 + sin(time * 2.0) * 0.1, 0.0), minf(dt * 1.5, 1.0))
			b.rotate_y(dt * 1.7)
			if not _met:
				_met = true
				sound("pl_bees", gate, 0.0, 1.0, 14.0)
				say("gate")
		else:
			b.global_position = b.global_position.lerp(gate + Vector3(0.0, 1.6, 0.0), minf(dt, 1.0))
		return
	if _hum_at >= 0:                         # the ribbon trembles while they hum
		var r := get_thing("ribbon%d" % _hum_at)
		if r != null:
			r.rotation.z = sin(time * 40.0) * 0.06 * maxf(1.0 - (time - _hum_from) / 4.0, 0.0)
	if num("ribbons") == 0:
		return
	if legs() <= rule("fast_mps") or not _among(p):
		_fast = 0.0
		return
	_fast += dt
	if _fast < rule("fast_s"):
		return
	_fast = -1.5
	sound("pl_bees", p, 6.0, 1.3, 14.0)
	give({"hurt": rule("sting_hurt")})
	if num("told") == 0:
		say("stung")
		return
	put("told", 0)
	put("said", 0)
	again()
	say("stung_all")


func _among(p: Vector3) -> bool:
	for s: Vector3 in stands:
		if flat(p, s) < rule("near_m"):
			return true
	return false


static func _draw_bees(c: PoiCanvas) -> void:
	for q in 9:
		var a := TAU * float(q) / 9.0 * 2.0
		var r := 0.12 + 0.04 * float(q)
		var i := c.vi(cos(a) * r)
		var k := c.vk(sin(a) * r)
		var y := c.gy + 1 + (q * 5) % 6
		c.fill("gold" if q % 2 == 0 else "dark", i, y, k, i, y, k)      # theme-lint: ok (this place's own names)
