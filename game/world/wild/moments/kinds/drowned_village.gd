extends PlaceMoment
## The drowned village: the ninth bell (GREAT_SIX.md 5). The stone on the bank says that eight strokes were rung that night. By day he frees
## the bell of its weed. At low light the eight come up from below, and if he rings the ninth when they are done the water goes down, what
## is sunk stands up out of the silt, and they are all at home: twelve of them and a dog, a table with one place more than there are
## people, and three who ask him something. When the bell goes again he ought to be on the boards or on the bank: with the fourth stroke
## the water is at his knees, with the eighth it is where it was.
## The land under a place cannot be dug, so the street is no pit: the water is a hand or two deep, and the houses come up.
## Kept: `stone` read, `clear` the bell, `night` the last evening it was broken off (the day), `up` while they stand (the body leaves its
## sunk roofs out then). The evening itself is never kept: after a load it begins again.

const HALF := Vector2(13.5, 9.0)          # the sheet of water, its middle at MID_Z
const MID_Z := 0.0
const CELL := 0.5
const HOUSE := Vector2(2.1, 1.7)
const FOOTING := 1.25                     # stone under a house's floor, down to where the land falls away
const DOWN_M := 1.3                       # so far the water sinks: under the lowest ground it lies on
const RISE_S := 9.0

var _ev := -1.0                           # when the ninth was rung, of this moment's time (-1: no evening is on)
var _bell := -1.0                         # when the bell began again
var _rung := 0                            # strokes that have sounded, of the first eight or of the last
var _next := 0.0                          # when the next of the first eight falls
var _asked: Array[int] = [0, 0, 0]        # 1 a true answer, 2 a kind one
var _asking := -1
var _sat := false
var _table := Vector3.INF
var _stand: Array[Vector3] = []           # where the twelve stand, the askers first
var _roofs: Array = []                    # [{pos, yaw}] where something is sunk
var _lvl := 0.0                           # the water's face, over the floor
var _y := 0.0                             # ... where it is now
var _knee := false


func ready() -> void:
	_ev = -1.0
	_bell = -1.0
	_rung = 0
	_next = 0.0
	_asked = [0, 0, 0]
	_asking = -1
	_sat = false
	_table = Vector3.INF
	_stand = []
	_knee = false
	if num("up") != 0:                    # it was broken off by a load, or is over
		put("up", 0)
	_roofs = pm.pl.bodies.hooks_of(id, "roof")
	_lvl = rule("water_m") - (0.12 if _how() == "told" else 0.0)
	_y = _lvl
	_lay_water()
	if _bell_gone():
		thing("bell", _belfry() + Vector3(0.0, 1.9, 0.0), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
			c.cone(PoiCanvas.BRIGHT, c.cx, c.cz, c.gy, 5, 3.0, 1.2)
			c.fill("rope", c.cx, c.gy + 5, c.cz, c.cx, c.gy + 6, c.cz))
	match _how():
		"told":
			if not _roofs.is_empty():
				_raise(0, 1.0)
		"supper":
			_lay_table(_by_bank(), true)


func _how() -> String:
	return String(end_row().get("id", ""))


## Has somebody let the bell down (the card's own search)? Then another hangs there.
func _bell_gone() -> bool:
	for p: Dictionary in pm.pl.bodies.made_of(id).get("parts", []):
		if String(p["id"]) == "bell":
			return false
	return true


func _belfry() -> Vector3:                # where he stands by the bell, clear of the stair's head
	var h := hook("inside")
	return h["pos"] if not h.is_empty() else at(0.0, 0.0)


func stone() -> Vector3:
	return hook_at("act:read", 2.6, 12.4)


func bank() -> Vector3:                   # dry land before the boards, wherever the place's own spot has been moved to
	var s := PoiBody.spot_of(kind)
	return at(s.x, s.y)


func door() -> Vector2:                   # before the tower's door, in the body's metres
	var h := hook("act:view")
	return local(h["pos"]) if not h.is_empty() else Vector2(7.0, 1.0)


## Is it an evening for them: low light, the bell free, and this night's not spent?
func calls() -> bool:
	return ended() == 0 and num("clear") == 1 and num("night") != day() + 1 and in_hours()


func on() -> bool:
	return _ev >= 0.0


# ------------------------------------------------------------------ the water

## A sheet over the low ground among the roofs, held in by a wet bank where the land falls away. It is only seen: it never bears him, nor
## drowns him.
func _lay_water() -> void:
	var cols := int(HALF.x * 2.0 / CELL)
	var rows := int(HALF.y * 2.0 / CELL)
	var land := PackedFloat32Array()
	land.resize(cols * rows)
	var wet := PackedByteArray()
	wet.resize(cols * rows)
	var sd := float(absi(hash(id)) % 97)
	for k in rows:
		for i in cols:
			var x := (float(i) + 0.5) * CELL - HALF.x
			var z := (float(k) + 0.5) * CELL - HALF.y
			var g := PlaceMoments.ground(lv, over(x, 0.0, z + MID_Z)) - floor_y
			land[i + k * cols] = g
			var edge := pow(absf(x / HALF.x), 4.0) + pow(absf(z / HALF.y), 4.0) + 0.16 * sin(x * 0.9 + sd) + 0.12 * sin(z * 1.3 + sd * 2.0)
			wet[i + k * cols] = int(edge < 0.8 and g < _lvl and g > _lvl - 1.1)
	thing("water", over(0.0, _lvl, MID_Z), yaw, HALF + Vector2(0.3, 0.3), 0.4, func(c: PoiCanvas) -> void:
		var sea := c.shade("water", 0)
		_cells(c, cols, rows, func(i: int, k: int, x0: int, z0: int, x1: int, z1: int) -> void:
			if wet[i + k * cols] != 0:
				c.fill_id(sea, x0, c.gy, z0, x1, c.gy, z1)))
	var low := _lvl - 1.3
	thing("bank", over(0.0, low, MID_Z), yaw, HALF + Vector2(0.3, 0.3), 2.0, func(c: PoiCanvas) -> void:
		_cells(c, cols, rows, func(i: int, k: int, x0: int, z0: int, x1: int, z1: int) -> void:
			if wet[i + k * cols] != 0 or land[i + k * cols] >= _lvl:
				return
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(i, k) + d
				if q.x >= 0 and q.y >= 0 and q.x < cols and q.y < rows and wet[q.x + q.y * cols] != 0:
					c.fill("soil", x0, c.gy, z0, x1, c.vy(_lvl - low), z1)
					c.fill("moss", x0, c.vy(_lvl - low) + 1, z0, x1, c.vy(_lvl - low) + 1 + int(c.h(i, k) * 1.9), z1)
					return))


static func _cells(c: PoiCanvas, cols: int, rows: int, what: Callable) -> void:
	for k in rows:
		for i in cols:
			var x0 := c.vi(float(i) * CELL - HALF.x)
			var z0 := c.vk(float(k) * CELL - HALF.y)
			what.call(i, k, x0, z0, x0 + int(CELL / S) - 1, z0 + int(CELL / S) - 1)


## How high the water stands `t` seconds into the evening, over the floor.
func _face() -> float:
	if _bell >= 0.0:
		var s := (time - _bell) / rule("stroke_s")
		if s < 3.0:
			return lerpf(_lvl - DOWN_M, 0.05, clampf(s / 3.0, 0.0, 1.0))
		return lerpf(0.05, 0.8, clampf((s - 3.0) / 5.0, 0.0, 1.0))
	if on():
		return lerpf(_lvl, _lvl - DOWN_M, smoothstep(0.0, RISE_S, time - _ev))
	return _lvl


# ------------------------------------------------------------------ the village

## House `q` stands so far (0 sunk, 1 whole) out of the ground.
func _raise(q: int, k: float) -> void:
	var r: Dictionary = _roofs[q]
	var p: Vector3 = r["pos"]
	if not r.has("turned"):                # its door on free ground, and on the higher side: within, the floor covers the land
		var best := -INF
		for a: float in [0.0, PI]:
			var yaw_a := float(r["yaw"]) + a
			var o := p + Vector3(-0.5, 0.0, HOUSE.y + 1.3).rotated(Vector3.UP, yaw_a)
			var g := PlaceMoments.ground(lv, o)
			var good := (50.0 if _bare(local(o).x, local(o).y, 0.6) else 0.0) + g - floor_y
			if good > best:
				best = good
				r["turned"] = yaw_a
				r["floor"] = g
		var top := -INF
		for o2: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2.ZERO]:
			top = maxf(top, PlaceMoments.ground(lv, p + Vector3(o2.x * HOUSE.x, 0.0, o2.y * HOUSE.y).rotated(Vector3.UP, float(r["yaw"]))))
		r["floor"] = clampf(top + 0.05, float(r["floor"]) + 0.05, float(r["floor"]) + 0.22)      # no higher over the door's ground than a man steps
	var yaw_h := float(r["turned"])
	var y := float(r["floor"])
	thing("house%d" % q, Vector3(p.x, y - FOOTING - 4.8 * (1.0 - k), p.z), yaw_h, HOUSE + Vector2(0.6, 0.6), 4.8 + FOOTING, _draw_house.bind(q), true, 3)
	if k >= 1.0:
		lamp("light%d" % q, Vector3(p.x, y + 1.6, p.z), "lamp", 1.6, 7.0)
	else:
		gone("light%d" % q)


static func _draw_house(c: PoiCanvas, q: int) -> void:
	var w := HOUSE.x
	var d := HOUSE.y
	var u := Vector3(0.0, FOOTING, 0.0)
	box(c, "stone", Vector3(-w, 0.0, -d), Vector3(w, FOOTING - 0.13, d))
	box(c, "plank", Vector3(-w, FOOTING - 0.12, -d), Vector3(w, FOOTING - 0.01, d))
	box(c, "wall", Vector3(-w, 0.0, -d) + u, Vector3(w, 2.5, d) + u)
	c.clear(c.vi(-w + 0.25), c.vy(FOOTING), c.vk(-d + 0.25), c.vi(w - 0.25), c.vy(FOOTING + 2.45), c.vk(d - 0.25))      # one goes in: a room, a bed that has been turned down
	box(c, "timber", Vector3(-w + 0.3, 0.0, -d + 0.3) + u, Vector3(-w + 1.2, 0.4, -d + 2.2) + u)
	box(c, "canvas", Vector3(-w + 0.3, 0.4, -d + 0.3) + u, Vector3(-w + 1.2, 0.52, -d + 2.2) + u)
	box(c, "cloth", Vector3(-w + 0.3, 0.54, -d + 1.0) + u, Vector3(-w + 1.2, 0.62, -d + 2.2) + u)
	for y in range(c.vy(FOOTING), c.vy(FOOTING + 0.7)):                             # as high as it has stood in water
		for i in range(c.vi(-w), c.vi(w) + 1):
			if c.h(i, y, 3) < 0.6:
				c.fill("moss", i, y, c.vk(d), i, y, c.vk(d))
	for x: float in [-w, 0.75, w - 0.1]:
		box(c, "timber", Vector3(x, 0.0, d + 0.02) + u, Vector3(x + 0.12, 2.5, d + 0.12) + u)
	box(c, "timber", Vector3(-w, 2.4, d + 0.02) + u, Vector3(w, 2.55, d + 0.12) + u)
	c.clear(c.vi(-1.0), c.vy(FOOTING), c.vk(d - 0.3), c.vi(0.0), c.vy(FOOTING + 2.1), c.vk(d + 0.12))      # the door stands open
	box(c, "plank", Vector3(-1.2, 0.0, d + 0.05) + u, Vector3(-1.1, 2.0, d + 0.5) + u)
	box(c, "lamp", Vector3(1.05, 1.0, d - 0.02) + u, Vector3(1.65, 1.6, d + 0.06) + u)
	box(c, "timber", Vector3(1.3, 1.0, d + 0.02) + u, Vector3(1.38, 1.6, d + 0.1) + u)
	var n := 13
	for s in n:                                                  # a roof along x, some courses of it green
		var z := (d + 0.45) * (1.0 - float(s) / float(n))
		var y1 := 2.5 + 1.9 * float(s) / float(n)
		box(c, "roof" if (s + q) % 5 != 0 else "moss", Vector3(-w - 0.3, y1, -z) + u, Vector3(w + 0.3, y1 + 0.15, z) + u)
	box(c, "stone", Vector3(w - 0.7, 2.8, -0.3) + u, Vector3(w - 0.2, 4.6, 0.2) + u)


## Ground that is free for half a metre round, off the boards: where the land itself is what one stands on.
func _bare(x: float, z: float, r: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0.0), Vector2(-r, 0.0), Vector2(0.0, r), Vector2(0.0, -r), Vector2(r, r) * 0.7, Vector2(-r, -r) * 0.7, Vector2(r, -r) * 0.7, Vector2(-r, r) * 0.7]:
		var p := at(x + o.x, z + o.y)
		if p.y - PlaceMoments.ground(lv, p) > 0.2:
			return false
	return true


## Where the table stands and where the people: the free ground nearest before the tower's door, off the way.
func _find_street() -> void:
	var from := door() + Vector2(signf(door().x) * 1.5, 3.0)
	var free: Array[Vector2] = []
	for j in range(3, 11):
		for i in range(-13, 14):
			if _bare(float(i), float(j), 0.55):
				free.append(Vector2(i, j))
	free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	var t := Vector2.INF
	for q in free:
		if q.distance_to(door()) > 3.0 and _bare(q.x, q.y, 1.5):
			t = q
			break
	if t == Vector2.INF:
		t = free[0] if not free.is_empty() else Vector2(0.0, 11.0)
	_table = at(t.x, t.y)
	_stand = []
	var took: Array[Vector2] = []
	var need := (tale_row().get("asks", doc["asks"]) as Array).size()
	for pass_n in 2:                       # the askers a few steps apart, then the rest between them
		for q in free:
			if _stand.size() >= (need if pass_n == 0 else int(rule("people"))):
				break
			var apart := 2.6 if pass_n == 0 else 0.95
			if q.distance_to(t) < 2.3 or took.any(func(o: Vector2) -> bool: return o.distance_to(q) < apart):
				continue
			took.append(q)
			_stand.append(at(q.x, q.y))


func _lay_table(p: Vector3, alone := false) -> void:
	thing("table", p, yaw, Vector2(1.5, 1.2), 1.2, func(c: PoiCanvas) -> void:
		box(c, "plank", Vector3(-1.2, 0.72, -0.4), Vector3(1.2, 0.8, 0.4))
		for x: float in [-0.95, 0.85]:
			box(c, "timber", Vector3(x, 0.0, -0.3), Vector3(x + 0.12, 0.72, 0.3))
		for s: float in [-0.95, 0.8]:
			box(c, "timber", Vector3(-1.1 if not alone else 0.2, 0.38, s), Vector3(1.1, 0.46, s + 0.2))
			for x2: float in [0.25, 0.95] if alone else [-1.0, 0.95]:
				box(c, "timber", Vector3(x2, 0.0, s), Vector3(x2 + 0.1, 0.38, s + 0.15))
		for q in (1 if alone else 8):       # one place more than there are people to sit
			var i := c.vi(-0.95 + 0.6 * float(q % 4) if not alone else 0.6)
			var k := c.vk(-0.22 if q % 2 == 0 else 0.22)
			c.fill("bone", i, c.vy(0.82), k, i + 1, c.vy(0.82), k + 1)
		if not alone:
			c.fill("lamp", c.cx, c.vy(0.82), c.cz, c.cx, c.vy(0.82) + 2, c.cz)
			c.fill("wood", c.cx + 3, c.vy(0.82), c.cz - 1, c.cx + 5, c.vy(0.82) + 1, c.cz + 1), true, int(alone))
	if not alone:
		lamp("table_light", p + Vector3(0.0, 1.3, 0.0), "lamp", 1.5, 7.0)


## On the bank, for good: the table he sat at.
func _by_bank() -> Vector3:
	for x: float in [-4.5, 4.5, -6.5, 6.5, -8.5, 8.5, -3.5, 3.5]:
		if _bare(x, 13.4, 1.4):
			return at(x, 13.4)
	return at(-4.5, 14.5)


func asks() -> Array:                     # [{who, at: "street" | "loft"}]
	return tale_row().get("asks", doc["asks"])


func asker(q: int) -> Vector3:
	if String(asks()[q]["at"]) == "loft":
		return hook_at("act:search", 0.0, 0.0)
	return _stand[q] if q < _stand.size() else _table


func _people(here: bool) -> void:
	if not here:
		folks.clear()
		return
	var mind := _table
	for q in asks().size():
		var p := asker(q)
		folk("ask%d" % q, asks()[q]["who"], p, atan2(mind.x - p.x, mind.z - p.z), "idle_look", String(asks()[q].get("holds", "")))
	var others: Array = doc["others"]
	for q in range(asks().size(), _stand.size()):
		var p := _stand[q]
		folk("p%d" % q, others[q % others.size()], p, atan2(mind.x - p.x, mind.z - p.z), "idle_look")
	beast("dog", _table + Vector3(0.9, 0.0, 1.0).rotated(Vector3.UP, yaw), yaw + 2.0, "stand")


# ------------------------------------------------------------------ what he does

func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = []
	if not on():
		if num("stone") == 0:
			out.append({"key": "stone", "at": stone(), "text": word("stone")})
		out.append({"key": "bell", "at": _belfry(), "text": word("clear" if num("clear") == 0 else "ring")})
		return out
	if time - _ev < RISE_S or _bell >= 0.0 and time - _bell > rule("stroke_s") * 4.0:
		return []
	for q in asks().size():
		if _asked[q] == 0:
			out.append({"key": "ask%d" % q, "at": asker(q), "text": word("q%d" % q)})
	if not _sat:
		out.append({"key": "sit", "at": _table + Vector3(0.0, 0.0, 1.5).rotated(Vector3.UP, yaw), "text": word("sit")})
	return out


func use(key: String) -> void:
	if key.begins_with("ask"):
		_asking = int(key.right(1))
		var q := "q%d_" % _asking
		ask(word(q + "who"), word(q + "text", {"year": str(_year())}), [{"id": "true", "text": word(q + "true", {"year": str(_year())})}, {"id": "kind", "text": word(q + "kind")}])
		return
	match key:
		"stone":
			put("stone", 1)
			show(word("stone_title"), word("stone_text"))
		"sit":
			_sat = true
			sound("pe_door_knock_1", _table, -8.0)
			say("sat")
			if _bell < 0.0:
				_bell = time + 6.0
		"bell":
			_pull()


func _pull() -> void:
	if num("clear") == 0:
		put("clear", 1)
		sound("hand_water", _belfry())
		say("cleared")
		return
	sound("pe_bell_town_1", _belfry(), 2.0, 0.9, 160.0)
	if not calls():
		say("spent" if num("night") == day() + 1 and in_hours() else "by_day")
	elif _rung < 8:                       # he rang into them: they begin again
		say("into" if _rung > 0 else "too_soon")
		_rung = 0
		_next = time + rule("stroke_s") * 2.0
	else:
		_begin()


func _begin() -> void:
	_ev = time
	_rung = 0
	put("up", 1)
	_find_street()
	sound("pl_far_water", over(0.0, 0.0, 4.0), 6.0, 0.8, 90.0)
	sound("pl_door_deep_1", over(0.0, 0.0, 0.0), 2.0, 0.7, 60.0)
	say("goes_down")


func chose(c: String) -> void:
	if _asking < 0 or not on():
		return
	var q := "q%d_" % _asking
	_asked[_asking] = 1 if c == "true" else 2
	tell(word(q + c + "_a"))
	folks.turn("ask%d" % _asking, atan2(_table.x - asker(_asking).x, _table.z - asker(_asking).z))
	_asking = -1
	if not 0 in _asked and _bell < 0.0:
		_bell = time + rule("after_s")


func _year() -> int:
	var s := ValleyPlaces._session(lv)
	var ch: Object = s.chronicle if s != null else null
	return int(ch.call(&"get_year")) if ch != null and ch.has_method(&"get_year") else 0


## Is he out of the water's way: on the boards, on a stair, on the bank?
func safe(p: Vector3) -> bool:
	return p.y - floor_y > 0.4 and p.y - PlaceMoments.ground(lv, p) > 0.3 or local(p).y > 9.3 or flat(p, Vector3(mid.x, 0.0, mid.y)) > 15.5


## It is over for tonight, and nothing is decided.
func _break(key: String) -> void:
	put("night", day() + 1)
	put("up", 0)
	say(key)
	again()


func _over(p: Vector3) -> void:
	if _sat and flat(p, _table) < 4.0:
		bear(bank() - p)
		sound("pl_drowned", bank(), 0.0)
		end("supper")
	elif not safe(p):
		sound("water_submerge_1", p, 4.0)
		sound("cough", p)
		bear(bank() - p)
		give({"hurt": 0.05})
		_break("caught")
	elif 0 in _asked:
		_break("unasked")
	else:
		sound("pl_far_water", over(0.0, 0.0, 4.0), 4.0, 0.7, 90.0)
		end("told" if _asked.count(1) >= 2 else "kind")


func near(_dt: float, p: Vector3) -> void:
	_move_water()
	if not on():
		_eight(p)
		_lights(ended() != 0 and _how() == "kind" and in_hours())
		return
	var t := time - _ev
	if flat(p, over(0.0, 0.0, 0.0)) > 60.0:      # he went off, and did not wait
		_break("unasked")
		return
	if _bell < 0.0:
		var k := clampf(t / RISE_S, 0.0, 1.0)
		if k < 1.0 or not has_thing("table"):
			for q in _roofs.size():
				_raise(q, smoothstep(0.0, 1.0, k))
		if k >= 1.0 and not has_thing("table"):
			_lay_table(_table)
			_people(true)
			sound("pe_crowd_10", _table, -4.0)
			say("home")
		if t > rule("street_s"):
			_bell = time
		return
	var s := (time - _bell) / rule("stroke_s")
	if s >= float(_rung) and _rung < 8:
		_rung += 1
		sound("pe_bell_town_2", _belfry(), 2.0, 0.8, 160.0)
		if _rung == 1:
			say("again")
		elif _rung == 4:
			_knee = true
			_people(false)
			gone("table_light")
			sound("water_lap", p, 4.0)
			say("knees" if not safe(p) else "from_boards")
	if s >= 3.0:
		for q in _roofs.size():
			_raise(q, 1.0 - 0.98 * smoothstep(3.0, 8.0, s))
	if s >= 8.0:
		_over(p)


## The eight that come up from below at low light, for whoever is near enough to hear them.
func _eight(p: Vector3) -> void:
	if not calls():
		_rung = 0
		_next = 0.0
		return
	if _rung >= 8 or flat(p, over(0.0, 0.0, 0.0)) > 45.0 or time < _next:
		return
	if _next == 0.0:
		_next = time + 3.0
		return
	_rung += 1
	_next = time + rule("stroke_s")
	sound("pl_bell_far_1", over(0.0, -1.0, -3.0), 6.0, 0.72, 80.0)
	if _rung == 1:
		say("first")
	elif _rung == 8:
		say("eighth")


func _move_water() -> void:
	_y = _face()
	var w := get_thing("water")
	if w != null:
		w.global_position = over(0.0, _y + 0.02 * sin(time * 1.1), MID_Z)


## They will ask again: of an evening there are lights where the roofs are, under the water.
func _lights(burn: bool) -> void:
	for q in _roofs.size():
		if burn:
			lamp("under%d" % q, (_roofs[q]["pos"] as Vector3) + Vector3(0.0, 0.3, 2.4), "lamp", 0.7 + 0.1 * sin(time * 0.7 + float(q)), 5.0)
		else:
			gone("under%d" % q)
