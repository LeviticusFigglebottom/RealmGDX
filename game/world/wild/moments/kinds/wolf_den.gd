extends PlaceMoment
## The wolf den: where nobody answers. Some way off from the den, farther than its beasts look for strangers, lies a flat stone, and an old
## woman sits by it at night and counts wolves. He howls; they answer one after another, each from its own quarter of the round, and one of
## the six quarters stays empty. He turns till he looks to where nobody was, and howls once more, that way. Then he goes and finds who it is.
## Kept: `quarter` (which is the empty one, from the first howl on), `wrong` (how often he howled at somebody who had answered),
## `heard` (the sixth has answered). A round that a load cuts off is howled again.
## She keeps a fire by the stone, and what hunts by night holds off from a fire. While he howls, and from the sixth's answer until that
## night is over, the pack knows who he is, and starts on nobody (`peace`).

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")      # (its `role`: a dye by its own name)

enum {SITS, ANSWERS, LISTENS, HEARS}

const ROUND := 6
const ORDER: Array[int] = [2, 5, 1, 4, 3]     # in this order they answer, counted from the empty quarter

var mode := SITS
var stone := Vector3.INF
var there := Vector3.ZERO                  # where the sixth is
var empty_n := 0                          # the quarter in which nobody answers
var said_n := 0                           # how many of the five have been heard
var _t := 0.0
var _at_q := 0                            # to whom he howled last
var _floor := INF
var _in := Vector3.ZERO                   # from the stone to the den
var _dark := true
var _pack: Array = []


func ready() -> void:
	if stone == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		var from := at(0.0, half.y + 0.5)
		stone = way_out(from, doc["out_m"], [0.0, 0.35, -0.35, 0.7, -0.7])
		var b := at(0.0, 0.0) - stone
		_in = Vector3(b.x, 0.0, b.z).normalized()
		empty_n = num("quarter") - 1 if num("quarter") != 0 else _emptiest()
		there = _far_point()
	mode = SITS
	said_n = 0
	_t = 0.0
	_dark = in_hours()
	no_host("pack")
	gone("eyes")
	gone("worn")
	thing("stone", stone - Vector3(0.0, 0.05, 0.0), _face(), Vector2(1.2, 0.9), 0.7, func(c: PoiCanvas) -> void: _draw_stone(c), true)
	_who_sits()
	if ended() != 0:
		_kept()
	elif num("heard") != 0:
		_set_there()


func how() -> String:
	return String(end_row().get("id", ""))


func hearth() -> Vector3:                 # beside the stone, not between it and where he stands
	return _land(stone - _in.cross(Vector3.UP) * 1.75 + _in * 0.6)


func fire() -> Vector3:
	return hearth() if _dark and has_thing("fire") else Vector3.INF


func peace() -> bool:
	if not _dark:
		return false
	if ended() != 0:                      # till that night is over
		return day() == num("end_day") or day() == num("end_day") + 1 and hour() < 12.0
	return num("heard") != 0 or mode != SITS or by_her(me())


func by_her(p: Vector3) -> bool:          # so near her fire that they let him be
	return flat(p, hearth()) <= rule("fire_m")


# ------------------------------------------------------------------ where things are

## The way of a quarter from the stone, flat: they lie between the way to the den and the way from it, never on it.
func way_of(q: int) -> Vector3:
	return (-_in).rotated(Vector3.UP, -TAU * (float(q) + 0.5) / float(ROUND))


## The quarter that is emptiest to walk in, of the four that lead away from the den; which it is of equals is this place's own.
func _emptiest() -> int:
	var best := 0
	var least := INF
	for q: int in [0, 1, 4, 5]:
		var bad := way_cost(stone, way_of(q), 38.0) + draw01("quarter%d" % q, false) * 0.9
		if bad < least:
			least = bad
			best = q
	return best


func _far_point() -> Vector3:
	var l := PoiBody.turn(Vector2(way_of(empty_n).x, way_of(empty_n).z), -yaw)
	var a := atan2(l.x, l.y)
	return way_out(stone, doc["far_m"], [a, a + 0.2, a - 0.2])


func _face() -> float:
	return atan2(_in.x, _in.z)


func stand() -> Vector3:                  # where he howls: before the stone, on the den's side of it
	return _land(stone + _in * 1.7)


func _land(q: Vector3) -> Vector3:
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


func rim(q: int) -> Vector3:              # where one of them stands
	return _land(stone + way_of(q) * rule("rim_m"))


## The quarter he looks at.
func looked_at() -> int:
	var l := looks()
	var best := 0
	var most := -2.0
	for q in ROUND:
		var k := l.dot(Vector2(way_of(q).x, way_of(q).z))
		if k > most:
			most = k
			best = q
	return best


## Which side of him a point lies, in words.
func _where(to: Vector3) -> String:
	var l := looks()
	var d := Vector2(to.x - me().x, to.z - me().z).normalized()
	return word("where%d" % posmod(roundi(atan2(d.dot(Vector2(-l.y, l.x)), d.dot(l)) / (TAU / 8.0)), 8))


# ------------------------------------------------------------------ who is there

static func _draw_stone(c: PoiCanvas) -> void:
	D.role(c, "pale", ["drystone"])
	lump(c, "pale", Vector3(0.0, 0.1, 0.0), Vector3(0.95, 0.3, 0.62), 0.05)
	lump(c, "cloth", Vector3(0.62, 0.4, 0.2), Vector3(0.14, 0.14, 0.14), 0.0)      # the wool


## Drawn twice as large: stones round it, wood that leans together, and it burns.
static func _draw_fire(c: PoiCanvas) -> void:
	D.role(c, "pale", ["drystone"])
	c.disc("ash", c.cx, c.cz, 7.0, c.gy, c.gy)
	for q in 9:
		var a := TAU * float(q) / 9.0
		lump(c, "pale", Vector3(sin(a) * 1.0, 0.1, cos(a) * 1.0), Vector3(0.25, 0.22, 0.25), 0.15)
	for q in 5:
		var a2 := TAU * float(q) / 5.0 + 0.4
		bar(c, "logwall", Vector3(sin(a2) * 0.85, 0.1, cos(a2) * 0.85), Vector3(sin(a2) * 0.05, 0.75, cos(a2) * 0.05), 1)
	lump(c, "ember", Vector3(0.0, 0.2, 0.0), Vector3(0.5, 0.25, 0.5), 0.3)
	for q in 5:                                # tongues of it
		var a3 := TAU * float(q) / 5.0
		var foot_ := Vector3(sin(a3) * 0.28, 0.4, cos(a3) * 0.28)
		var high := 0.75 + 0.28 * float(q * 3 % 4)
		for b in 5:
			var u := float(b) / 4.0
			lump(c, "ember" if b > 2 else "lamp", foot_ + Vector3(-0.2 * sin(a3) * u, high * u, -0.2 * cos(a3) * u), Vector3(0.24 - 0.17 * u, 0.16, 0.24 - 0.17 * u), 0.0)


func _who_sits() -> void:
	no_folk("counter")
	gone("light")
	gone("fire")
	if _dark and not (ended() != 0 and int(end_row().get("alone", 0)) != 0):
		var p := _land(stone + _in.cross(Vector3.UP) * 1.6)
		folk("counter", doc["counter"], p, StandIns.yaw_to(p, stand()))
		thing("fire", hearth(), 0.0, Vector2(1.6, 1.6), 2.8, _draw_fire).scale = Vector3.ONE * 0.5
		lamp("light", hearth() + Vector3(0.0, 0.75, 0.0), "ember", 2.2, 9.0)


func _set_there() -> void:
	lamp("moon", there - way_of(empty_n) * 0.8 + Vector3(0.0, 2.2, 0.0), "snow", 2.4, 7.0)
	match String(tale_row().get("sixth", doc["sixth"])):
		"pup":
			host_of("sixth", "wolf", [{"pos": there, "yaw": StandIns.yaw_to(there, stone), "clip": "alert", "scale": 0.55}], 70.0)
			thing("bed", _land(there + _side() * 0.55), atan2(-_side().x, -_side().z), Vector2(2.2, 2.2), 1.8, func(c: PoiCanvas) -> void: _draw_snare(c, true)).scale = Vector3.ONE * 0.5
		"old":
			host_of("sixth", "dog", [{"pos": there, "yaw": StandIns.yaw_to(there, stone), "clip": "lie", "scale": 1.3, "tint": Color(float(doc["pale"][0]), float(doc["pale"][1]), float(doc["pale"][2]))}], 70.0)
			_leaves(0)
		"man":
			folk("sixth", doc["man"], there, StandIns.yaw_to(there, stone), "kneel")
			thing("bed", _land(there + _side() * 0.5), StandIns.yaw_to(there, stone), Vector2(2.2, 1.8), 1.4, func(c: PoiCanvas) -> void: _draw_bow(c)).scale = Vector3.ONE * 0.5
			thing("worn", there, StandIns.yaw_to(there, stone), Vector2(1.6, 2.2), 3.6, func(c: PoiCanvas) -> void: _draw_worn(c)).scale = Vector3.ONE * 0.5


func _side() -> Vector3:
	return way_of(empty_n).cross(Vector3.UP)


func _leaves(what: int) -> void:
	thing("bed", _land(there + way_of(empty_n) * 0.3) - Vector3(0.0, 0.05, 0.0), atan2(way_of(empty_n).x, way_of(empty_n).z), Vector2(3.2, 2.7), 2.6, func(c: PoiCanvas) -> void: _draw_leaves(c, what), false, what).scale = Vector3.ONE * 0.5


## Drawn twice as large: dry leaves of three colours scratched together; a ram's horn on them, or two hollows side by side.
static func _draw_leaves(c: PoiCanvas, what: int) -> void:
	for k in range(-19, 20):
		for i in range(-23, 24):
			var d := Vector2(float(i) / 21.0, float(k) / 17.0).length() + (VoxelVolume.value_noise(float(i) / 4.0, float(k) / 4.0, 3) - 0.5) * 0.35
			if d > 1.0:
				continue
			var high := (1.0 - d) * (5.0 if what == 1 else 2.2)
			if what == 2:                      # hollows: a rim round each
				var r := minf(Vector2(i - 9, k).length(), Vector2(i + 9, k).length())
				high = 3.0 if absf(r - 8.0) < 2.0 else 0.4
			var n := int(c.h(i + 40, 0, k + 40) * 4.0)
			c.fill(["roof", "rust", "hide", "deadwood"][n], c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy + int(high + c.h(i, 3, k)), c.cz + k)
	if what == 1:                             # a ram's horn, wound
		for q in 22:
			var a := float(q) * 0.36
			var r2 := 0.72 - 0.026 * float(q)
			lump(c, "bone", Vector3(cos(a) * r2, 0.98 + sin(a) * r2, 0.03 * float(q) - 0.3), Vector3(0.23 - 0.007 * float(q), 0.23 - 0.007 * float(q), 0.2), 0.0)
	elif what == 2:                           # her cushion
		box(c, "cloth", Vector3(0.9, 0.1, -0.35), Vector3(1.4, 0.35, 0.35))


## Drawn twice as large. A stake of fresh-cut wood; round it a ring trodden bare; the wire goes round it, and from it to the front (+z),
## where somebody sits in the loop. Open, the loop lies empty.
static func _draw_snare(c: PoiCanvas, holds: bool) -> void:
	for k in range(-15, 16):
		for i in range(-15, 16):
			var d := Vector2(i, k).length()
			var path_ := 9.5 + 0.8 * sin(atan2(float(i), float(k)) * 3.0)
			if absf(d - path_) < 1.7 + 0.8 * VoxelVolume.value_noise(float(i) / 3.0, float(k) / 3.0, 5):
				c.fill("rope", c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy, c.cz + k)
	box(c, "bone", Vector3(-0.12, 0.0, -0.12), Vector3(0.12, 0.95, 0.12))
	box(c, "straw", Vector3(-0.12, 0.95, -0.12), Vector3(0.12, 1.1, 0.12))
	c.ring("web", c.cx, c.cz, 2.4, 1.5, c.gy + 3, c.gy + 4)
	bar(c, "web", Vector3(0.2, 0.5, 0.0), Vector3(0.0, 0.16, 0.9), 1)
	if not holds:
		c.ring("web", c.cx, c.vk(1.15), 2.6, 1.7, c.gy + 1, c.gy + 1)


## Drawn twice as large: a wolf's skin, its head and four legs flat on the ground, and a bow beside it.
static func _draw_skin(c: PoiCanvas) -> void:
	D.role(c, "pelt", ["ash"])
	lump(c, "pelt", Vector3(0.0, 0.1, 0.0), Vector3(1.1, 0.16, 0.5), 0.15)
	lump(c, "pelt", Vector3(1.3, 0.2, 0.0), Vector3(0.36, 0.26, 0.26), 0.0)
	lump(c, "pelt", Vector3(1.65, 0.14, 0.0), Vector3(0.24, 0.14, 0.14), 0.0)
	for z: float in [-0.16, 0.16]:
		box(c, "dark", Vector3(1.2, 0.42, z - 0.05), Vector3(1.3, 0.58, z + 0.05))
	bar(c, "pelt", Vector3(-1.0, 0.1, 0.0), Vector3(-1.7, 0.1, 0.2), 1)
	for x: float in [-0.75, 0.75]:
		for z: float in [-1.0, 1.0]:
			bar(c, "pelt", Vector3(x, 0.08, z * 0.3), Vector3(x + 0.15, 0.08, z * 0.95), 1)
	_draw_bow(c)


static func _draw_bow(c: PoiCanvas) -> void:
	var was := Vector3(-1.3, 0.1, 1.25)
	for q in 9:
		var u := float(q) / 8.0
		var now := Vector3(-1.3 + 2.6 * u, 0.1, 1.25 + 0.38 * sin(PI * u))
		bar(c, "straw", was, now, 1)
		was = now
	bar(c, "web", Vector3(-1.3, 0.1, 1.25), Vector3(1.3, 0.1, 1.25), 1)


## Drawn twice as large, over a man on his knees: the skin down his back, its head on his, with ears, and its teeth over his brow.
static func _draw_worn(c: PoiCanvas) -> void:
	D.role(c, "pelt", ["ash"])
	for q in 9:                                # down the back, wider below
		var u := float(q) / 8.0
		lump(c, "pelt", Vector3(0.0, 1.95 - 1.75 * u, -0.45 - 0.55 * u), Vector3(0.62 + 0.3 * u, 0.24, 0.24), 0.15)
	for s: float in [-1.0, 1.0]:
		for q in 5:                            # over the shoulders
			lump(c, "pelt", Vector3(s * 0.62, 1.75 - 0.2 * float(q), -0.3 + 0.12 * float(q)), Vector3(0.2, 0.2, 0.26), 0.1)
		bar(c, "pelt", Vector3(s * 0.32, 2.65, -0.1), Vector3(s * 0.38, 3.0, -0.12), 1)
		box(c, "dark", Vector3(s * 0.24 - 0.06, 2.5, 0.42), Vector3(s * 0.24 + 0.06, 2.62, 0.52))
	lump(c, "pelt", Vector3(0.0, 2.42, 0.0), Vector3(0.52, 0.36, 0.56), 0.0)
	lump(c, "pelt", Vector3(0.0, 2.38, 0.72), Vector3(0.24, 0.18, 0.4), 0.0)
	lump(c, "dark", Vector3(0.0, 2.44, 1.1), Vector3(0.1, 0.1, 0.1), 0.0)
	for x: float in [-0.2, -0.07, 0.07, 0.2]:
		box(c, "bone", Vector3(x - 0.02, 2.06, 0.86), Vector3(x + 0.02, 2.2, 0.9))


## The five that answer: grey shapes, and their eyes. Each comes into sight when it has been heard.
func _lay_pack() -> void:
	_pack = []
	var eyes: Array[Transform3D] = []
	for i in ORDER.size():
		var q := posmod(empty_n + ORDER[i], ROUND)
		_pack.append({"pos": rim(q), "yaw": StandIns.yaw_to(rim(q), stone), "clip": "alert", "coat": i % 3, "shown": false, "q": q})
		eyes.append(Transform3D(Basis.IDENTITY, Vector3(rim(q).x, floor_y - 60.0, rim(q).z)))
	host_of("pack", "wolf", _pack, 60.0)
	many("eyes", eyes, Vector2(0.4, 0.4), 0.6, func(c: PoiCanvas) -> void:
		c.fill("lamp", c.cx - 1, c.gy + 2, c.cz, c.cx - 1, c.gy + 2, c.cz)
		c.fill("lamp", c.cx + 1, c.gy + 2, c.cz, c.cx + 1, c.gy + 2, c.cz))


func _seen_now(i: int) -> void:
	_pack[i]["shown"] = true
	_pack[i]["clip"] = "howl"
	var p: Vector3 = _pack[i]["pos"]
	var to := Vector3(stone.x - p.x, 0.0, stone.z - p.z).normalized()
	put_one("eyes", i, Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)).scaled(Vector3.ONE * 1.3), p + to * 0.95 + Vector3(0.0, 0.55, 0.0)))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("heard") != 0:
		return [{"key": "find", "at": there, "reach": 2.4, "text": word("find")}, {"key": "which", "at": stand(), "reach": 2.0, "text": word("which")}]
	match mode:
		SITS:
			return [{"key": "sit", "at": stand(), "reach": 2.2, "text": word("sit" if _dark else "sit_day")}]
		LISTENS:
			return [{"key": "howl", "at": stand(), "reach": 2.6, "text": word("howl")}]
	return []


func use(key: String) -> void:
	match key:
		"sit":
			if not in_hours():
				say("by_day")
			else:
				ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])
		"howl":
			_at_q = looked_at()
			mode = HEARS
			_t = 2.4
			cue("own", me(), 0.0)
		"which":
			say("way", {"dir": pm.pl._dir_word(stone, there), "n": str(_paces())})
		"find":
			ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func _paces() -> int:
	return roundi(flat(stone, there) / 0.8 / 5.0) * 5


func chose(id_c: String) -> void:
	if id_c == "go" and num("heard") == 0:
		put("quarter", empty_n + 1)
		mode = ANSWERS
		said_n = 0
		_t = 3.0
		_lay_pack()
		cue("own", me(), 0.0)
		say("howled")
	elif id_c in ["one", "other"] and num("heard") != 0:
		end(id_c)


# ------------------------------------------------------------------ who answers

func near(dt: float, p: Vector3) -> void:
	if _dark != in_hours():
		_dark = not _dark
		_who_sits()
		if ended() != 0:
			_kept()
	if ended() != 0 or mode == SITS or pm._asking == self:
		return
	if flat(p, stone) > rule("lost_m"):
		no_host("pack")
		gone("eyes")
		mode = SITS
		say("left")
		return
	_t -= minf(dt, 0.1)
	if _t > 0.0:
		return
	if mode == ANSWERS:
		if said_n < ORDER.size():
			var q := int(_pack[said_n]["q"])
			_seen_now(said_n)
			sound("wolf_howl_%d" % (1 + said_n % 2), rim(q), 2.0, 0.8 + 0.12 * float(said_n), 90.0)
			tell(word("a%d" % (said_n + 1), {"where": _where(rim(q))}))
			said_n += 1
			_t = rule("answer_s")
		else:
			mode = LISTENS
			say("five")
	elif mode == HEARS:
		if _at_q == empty_n:
			_sixth()
			return
		mode = LISTENS
		put("wrong", mini(num("wrong") + 1, 99))
		sound("wolf_howl_1", rim(_at_q), 2.0, 0.72, 90.0)
		say("wrong%d" % mini(num("wrong"), 3), {"dir": pm.pl._dir_word(stone, there)})


func _sixth() -> void:
	mode = SITS
	put("heard", 1)
	cue("sixth", there, 0.0, 1.5, 90.0)
	no_host("pack")
	gone("eyes")
	_set_there()
	say("right", {"dir": pm.pl._dir_word(stone, there), "n": str(_paces())})


# ------------------------------------------------------------------ for good

func _kept() -> void:
	no_host("stays")
	no_folk("friend")
	var stays := String(end_row().get("stays", "wolf"))
	if _dark and stays in ["wolf", "two"]:
		var p := _land(stone - _in * 1.6)
		host_of("stays", "wolf", [{"pos": p, "yaw": StandIns.yaw_to(p, stand()), "clip": "alert", "scale": 0.8}])
		if stays == "two":
			var q := _land(stone - _in * 1.4 - _in.cross(Vector3.UP) * 1.3)
			folk("friend", doc["man"], q, StandIns.yaw_to(q, stand()), "kneel")
	match String(end_row().get("bed", "")):
		"horn":
			_leaves(1)
		"two":
			_leaves(2)
		"stake":
			thing("bed", there, 0.0, Vector2(2.2, 2.2), 1.8, func(c: PoiCanvas) -> void: _draw_snare(c, false)).scale = Vector3.ONE * 0.5
		"skin":
			thing("bed", there, 0.0, Vector2(2.2, 1.8), 1.4, func(c: PoiCanvas) -> void: _draw_skin(c)).scale = Vector3.ONE * 0.5
