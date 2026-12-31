extends PlaceMoment
## The wolf den: where nobody answers. Some way off from the den, farther than its beasts look for strangers, lies a flat stone, and an old
## woman sits by it at night and counts wolves. He howls; they answer one after another, each from its own quarter of the round, and one of
## the six quarters stays empty. He turns till he looks to where nobody was, and howls once more, that way. Then he goes and finds who it is.
## Kept: `quarter` (which is the empty one, from the first howl on), `wrong` (how often he howled at somebody who had answered),
## `heard` (the sixth has answered). A round that a load cuts off is howled again.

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
	thing("stone", stone - Vector3(0.0, 0.05, 0.0), _face(), Vector2(1.2, 0.9), 0.7, func(c: PoiCanvas) -> void: _draw_stone(c), true)
	_who_sits()
	if ended() != 0:
		_kept()
	elif num("heard") != 0:
		_set_there()


func how() -> String:
	return String(end_row().get("id", ""))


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
	lump(c, "stone", Vector3(0.0, 0.1, 0.0), Vector3(0.95, 0.3, 0.62), 0.05)
	lump(c, "cloth", Vector3(0.62, 0.4, 0.2), Vector3(0.14, 0.14, 0.14), 0.0)      # the wool


func _who_sits() -> void:
	no_folk("counter")
	gone("light")
	if _dark and not (ended() != 0 and int(end_row().get("alone", 0)) != 0):
		var p := _land(stone + _in.cross(Vector3.UP) * 1.6)
		folk("counter", doc["counter"], p, StandIns.yaw_to(p, stand()))
		lamp("light", p + Vector3(0.0, 0.9, 0.0) + _in * 0.5, "ember", 0.7, 5.0)


func _set_there() -> void:
	lamp("moon", there + Vector3(0.0, 2.6, 0.0), "glow", 0.9, 7.0)
	match String(tale_row().get("sixth", doc["sixth"])):
		"pup":
			host_of("sixth", "wolf", [{"pos": there, "yaw": StandIns.yaw_to(there, stone), "clip": "alert", "scale": 0.42}], 70.0)
			thing("bed", _land(there + _side() * 0.7), 0.0, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
				box(c, "timber", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 0.55, 0.06))
				for q in 4:
					c.ring("path", c.cx, c.cz, 2.0 + 1.3 * float(q), 1.4 + 1.3 * float(q), c.gy, c.gy))
		"old":
			host_of("sixth", "dog", [{"pos": there, "yaw": StandIns.yaw_to(there, stone), "clip": "lie", "scale": 1.3, "tint": Color(float(doc["pale"][0]), float(doc["pale"][1]), float(doc["pale"][2]))}], 70.0)
			_leaves(0)
		"man":
			folk("sixth", doc["man"], there, StandIns.yaw_to(there, stone), "kneel")
			thing("bed", _land(there + way_of(empty_n) * 0.9), 0.0, Vector2(1.1, 0.8), 0.6, func(c: PoiCanvas) -> void: _draw_skin(c))


func _side() -> Vector3:
	return way_of(empty_n).cross(Vector3.UP)


func _leaves(what: int) -> void:
	thing("bed", _land(there + way_of(empty_n) * 0.3) - Vector3(0.0, 0.05, 0.0), atan2(way_of(empty_n).x, way_of(empty_n).z), Vector2(1.7, 1.4), 1.4, func(c: PoiCanvas) -> void: _draw_leaves(c, what), false, what)


static func _draw_leaves(c: PoiCanvas, what: int) -> void:
	lump(c, "deadwood", Vector3(0.0, 0.02, 0.0), Vector3(1.2, 0.14 if what != 1 else 0.34, 0.9), 0.35)
	if what == 1:                             # a ram's horn on the heap
		bar(c, "bone", Vector3(-0.3, 0.42, 0.0), Vector3(0.05, 0.62, 0.1), 1)
		bar(c, "bone", Vector3(0.05, 0.62, 0.1), Vector3(0.32, 0.45, 0.0), 1)
		bar(c, "bone", Vector3(0.32, 0.45, 0.0), Vector3(0.18, 0.36, -0.1), 1)
	elif what == 2:                           # two hollows, side by side
		for s: float in [-0.5, 0.5]:
			c.disc("dark", c.vi(s), c.cz, 3.0, c.gy + 1, c.gy + 1)
		box(c, "cloth", Vector3(0.4, 0.2, -0.1), Vector3(0.65, 0.3, 0.2))


static func _draw_skin(c: PoiCanvas) -> void:
	lump(c, "hide", Vector3(0.0, 0.08, 0.0), Vector3(0.8, 0.14, 0.45), 0.2)
	bar(c, "timber", Vector3(-0.8, 0.06, 0.55), Vector3(0.8, 0.06, 0.5), 1)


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
	put_one("eyes", i, Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), p + to * 0.95 + Vector3(0.0, 0.55, 0.0)))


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
			thing("bed", there, 0.0, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
				box(c, "timber", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 0.55, 0.06))
				bar(c, PoiCanvas.METAL, Vector3(0.06, 0.4, 0.0), Vector3(0.3, 0.02, 0.2), 1))
		"skin":
			thing("bed", there, 0.0, Vector2(1.1, 0.8), 0.6, func(c: PoiCanvas) -> void: _draw_skin(c))
