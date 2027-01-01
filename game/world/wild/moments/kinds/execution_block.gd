extends PlaceMoment
## The execution square: who was it (MOMENTS.md 2). Where he stands on the worn boards, at the rail and at the judge's stone he hears the
## same morning three times, line by line, while he stays there; whoever spoke is seen there meanwhile. When he has heard all three he can
## say one of three names at the block. The wrong one: the block is wet, and another day he must hear them again. Kept: which of the three
## he has heard (heard_knot, heard_rail, heard_seat), and the day from which the block is dry (dry).

const LEVEL_M := 0.4
const PLACES: Array[String] = ["rail", "seat", "knot"]
const GROUND := [[-3.4, 6.2], [3.4, 6.2], [-5.0, 6.0], [5.0, 6.0], [-3.0, 6.7], [3.0, 6.7], [-3.2, 4.2], [3.2, 4.2], [-4.4, 4.8], [4.4, 4.8], [-5.8, 3.6], [5.8, 3.6], [-3.0, 8.2], [3.0, 8.2], [-5.4, 7.2], [5.4, 7.2], [0.0, 8.8], [-6.8, 5.4], [6.8, 5.4]]
const CLEAR := 2.8                        # so far to the side of the steps

var plays := ""                           # the scene he hears just now
var _line := 0
var _next := 0.0
var _where: Dictionary = {}               # place -> where he stands
var _floor := INF                         # the floor they were set out on
var _deck := Vector3.ZERO                 # the middle of the scaffold's front, on its boards


func ready() -> void:
	plays = ""
	var a := hook("act:take")
	var b := hook("act:lay")
	_deck = ((a["pos"] as Vector3) + (b["pos"] as Vector3)) * 0.5 if not a.is_empty() and not b.is_empty() else over(0.0, 1.2, 0.0)
	var out := ((b["pos"] as Vector3) - _deck) if not b.is_empty() else _right()
	out.y = 0.0
	if _where.is_empty() or _floor != floor_y:      # (its ground has come: all stands on that)
		_floor = floor_y
		_where.clear()
		_where["knot"] = _on_deck(out.normalized() * 1.75)
		_ground_places()
		for w: Array in [["rail", 0.7, "bar"], ["seat", -0.9, "stone"]]:      # (no foot() here: the old rail bears for a moment yet, and the new one would stand on it)
			var q: Vector3 = _where[w[0]]
			var to := Vector3(_deck.x - q.x, 0.0, _deck.z - q.z).normalized()
			_where[w[2]] = q + to * float(w[1])
	var to_deck := func(p: Vector3) -> float: return atan2(_deck.x - p.x, _deck.z - p.z)
	thing("feet", (_where["knot"] as Vector3) + Vector3(0.0, 0.01, 0.0), yaw, Vector2(0.4, 0.4), 0.3, func(c: PoiCanvas) -> void:      # two feet and the knot between them
		for s: int in [-2, 1]:
			c.fill("dark", c.cx + s, c.gy - 1, c.cz - 1, c.cx + s, c.gy - 1, c.cz + 1)
		c.fill("bark", c.cx, c.gy - 1, c.cz + 2, c.cx, c.gy - 1, c.cz + 2))
	var r: Vector3 = _where["rail"]
	var ry: float = to_deck.call(r)
	thing("bar", _where["bar"], ry, Vector2(1.1, 0.3), 1.3, func(c: PoiCanvas) -> void:
		for s: int in [-7, 7]:
			c.post("timber", c.cx + s, c.cz, c.gy + 8, 1)
		c.fill("timber", c.cx - 7, c.gy + 7, c.cz, c.cx + 7, c.gy + 8, c.cz)
		c.fill("plank", c.cx - 2, c.gy + 8, c.cz, c.cx + 2, c.gy + 8, c.cz), true)      # worn pale by elbows
	var s2: Vector3 = _where["seat"]
	var sy: float = to_deck.call(s2)
	thing("stone", _where["stone"], sy, Vector2(0.6, 0.5), 1.4, func(c: PoiCanvas) -> void:
		c.fill("stone", c.cx - 4, c.gy, c.cz - 2, c.cx + 3, c.gy + 3, c.cz + 2)
		c.fill("stone", c.cx - 4, c.gy + 4, c.cz - 3, c.cx + 3, c.gy + 9, c.cz - 2)
		c.fill("cloth", c.cx - 3, c.gy + 4, c.cz - 1, c.cx + 2, c.gy + 4, c.cz + 2), true)
	gone("cut_name")
	gone("wet")
	if ended() != 0:
		thing("cut_name", _deck + _back() * 0.98 + Vector3(0.0, 0.2, 0.0), yaw, Vector2(0.9, 0.15), 0.6, func(c: PoiCanvas) -> void:
			for q in 11:                     # a line of cuts, fresh wood in them
				c.fill("bone", c.cx - 5 + q, c.gy + q * 3 % 2, c.cz, c.cx - 5 + q, c.gy + 2 - q * 5 % 2, c.cz))
	elif is_wet():
		_wet()


func _right() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func _back() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func _on_deck(off: Vector3) -> Vector3:
	return foot(_deck + off)


## Where one goes up: the foot of the steps and their top (the walkthrough's way, and nothing hangs on it here).
func steps() -> Array[Vector3]:
	return [foot(Vector3(_deck.x, floor_y, _deck.z) - _back() * 4.4), _deck - _back() * 0.2]


## The rail and the judge's stone: on free ground before the scaffold, well apart, and off the place's own spot.
func _ground_places() -> void:
	for wishes: int in [2, 1, 0]:                        # room and level ground; level ground; what there is
		for what: String in ["rail", "seat"]:
			for q: Array in GROUND:
				var p := at(float(q[0]), float(q[1]))
				if _where.has(what) or flat(p, spot()) < 2.2 or _where.has("rail") and flat(p, _where["rail"]) < 4.0 or absf(_right().dot(p - _deck)) < CLEAR and _back().dot(p - _deck) > -5.2 or wishes >= 1 and not _level(p) or wishes == 2 and not _roomy(p):
					continue
				_where[what] = p


## Level with the floor, and so all the way to the place's own spot (from there the body has its way to the steps): on falling land the
## scaffold stands in a hollow, up to 0.85 m deep on seeds 5 and 11, and whoever stood at a rail in it did not get out by walking.
func _level(p: Vector3) -> bool:
	var to := spot() - p
	for t: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
		var q := p + to * t
		if absf(foot(Vector3(q.x, floor_y, q.z)).y - floor_y) > LEVEL_M:
			return false
	return true


## Room for himself and behind him, and not where one reads the sentence: he must get in between that post and the rail.
func _roomy(p: Vector3) -> bool:
	var h := hook("look:sentence")
	if not h.is_empty() and flat(p, h["pos"]) < 3.0:
		return false
	var to := Vector3(_deck.x - p.x, 0.0, _deck.z - p.z).normalized()
	return _free(p) and _free(foot(p - to)) and _free(foot(p - to * 1.9))


func _free(p: Vector3) -> bool:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return true
	if p.y - PlaceMoments.ground(lv, p) > 0.4:
		return false
	var ball := SphereShape3D.new()
	ball.radius = 0.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 1.3, 0.0))
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	return a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _wet() -> void:
	thing("wet", _deck + _back() * 1.45 + Vector3(0.0, 0.74, 0.0), yaw, Vector2(0.9, 0.5), 0.3, func(c: PoiCanvas) -> void:
		c.fill("water", c.cx - 6, c.gy, c.cz - 3, c.cx + 6, c.gy, c.cz + 3))


func is_wet() -> bool:
	return num("dry") > day()


func heard(place: String) -> bool:
	return num("heard_" + place) == 1


func all_heard() -> bool:
	return heard("knot") and heard("rail") and heard("seat")


func spots() -> Array:
	if ended() != 0 or plays != "":
		return []
	var b := _deck + _back() * 0.5
	if is_wet():
		return [{"key": "wet", "at": b, "reach": 1.2, "text": word("wet")}]
	var out: Array = []
	for w in PLACES:
		out.append({"key": w, "at": _where[w], "reach": 1.2, "text": word(("again_" if heard(w) else "") + w)})
	out.append({"key": "name", "at": b, "reach": 1.2, "text": word("name")} if all_heard() else {"key": "block", "at": b, "reach": 1.2, "text": word("block")})
	return out


func use(key: String) -> void:
	match key:
		"wet":
			say("wet_say")
		"block":
			say("hint")
		"name":
			var parts := PackedStringArray([word("ask")])
			for w: String in ["knot", "rail", "seat"]:
				parts.append(word("from_" + w, {"what": String(tale_row()["recap"][w])}))
			var rows: Array = []
			for i in (tale_row()["names"] as Array).size():
				rows.append({"id": "who%d" % i, "text": String(tale_row()["names"][i]["who"])})
			rows.append({"id": "leave", "text": PlaceMoments.common("on")})
			ask(word("title"), "\n".join(parts), rows)
		_:
			_begin(key)


func _begin(place: String) -> void:
	plays = place
	_line = 0
	_next = time + 0.4
	var p: Vector3 = _where[place]
	match place:
		"knot":
			sound("pe_drum_skin_1", p, -6.0, 0.8)
			var q := _deck + _back() * 1.4 - (p - _deck)
			folk("headsman", {"role": &"guard", "sex": &"m"}, _on_deck(q - _deck), atan2(p.x - q.x, p.z - q.z))
		"rail":
			sound("pe_crowd_30", p, -6.0, 0.9)
			var side := (_deck - p).normalized().cross(Vector3.UP)
			for s: float in [-1.0, 1.0]:
				folk("one%d" % int(s), {"sex": &"f" if s > 0.0 else &"m"}, foot(p + side * s * 1.1), atan2(_deck.x - p.x, _deck.z - p.z))
		"seat":
			sound("pl_murmur_1", p, -4.0)
			var by := p + (_deck - p).normalized().cross(Vector3.UP) * 0.9
			folk("cloves", {"role": &"merchant", "sex": &"m", "age_band": &"old"}, foot(by), atan2(p.x - by.x, p.z - by.z))


func near(_dt: float, p: Vector3) -> void:
	if plays == "" or time < _next and flat(p, _where[plays]) <= rule("leave_m"):
		return
	if flat(p, _where[plays]) > rule("leave_m"):
		_stop()
		say("broken")
		return
	var lines: Array = tale_row()["scenes"][plays]
	if _line < lines.size():
		var l := String(lines[_line])
		tell(l)
		sound("pl_murmur_2", _where[plays], -12.0)
		_line += 1
		_next = time + rule("line_s") + float(l.length()) / rule("signs_s")
		return
	put("heard_" + plays, 1)
	_stop()
	var n := 0
	for w in PLACES:
		n += 1 if heard(w) else 0
	say("three" if n >= 3 else ("two" if n == 2 else "one"))
	if n >= 3:
		sound("pl_timber_groan_1", _deck, 0.0, 0.9)


func _stop() -> void:
	plays = ""
	folks.clear()


func chose(choice: String) -> void:
	var i := int(choice.trim_prefix("who"))
	if i == int(tale_row()["truth"]):
		sound("pl_timber_groan_2", _deck, 2.0)
		end("righted")
		return
	put("dry", day() + 1)
	for w in PLACES:
		put("heard_" + w, 0)
	sound("pl_drip_1", _deck, 2.0)
	say("wrong", {"who": String(tale_row()["names"][i]["who"]).get_slice(",", 0)})
	_wet()
