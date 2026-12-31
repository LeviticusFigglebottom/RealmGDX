extends PlaceMoment
## The wishing well: before they get there. Toward evening somebody comes along the path with a lantern, throws in a copper, says a wish after it
## and goes home. The well says it once more to whoever leans over. What was wished lies near; it must lie before them on the path, and nobody
## may have laid it there: as far as the lantern shines they see. In one tale it is the other way about, and he ought to be seen.
## Kept: `wished` (somebody has been there), `heard` (he has leant over), `seen` (how often he was seen with it), `missed` (how often it was
## the wrong thing), `given` (it is done, all but the last word). An evening that a load cuts off begins again.

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")

enum {NOBODY, COMES, WISHES, GOES}

var mode := NOBODY
var way: Array[Vector3] = []              # from the well out on to the path, and home
var ear := Vector3.INF                    # where one leans over
var s := 0.0                              # so far along it they are
var carries := -1                         # which of the three he has
var laid := -1                            # which of them lies on the path
var laid_s := 0.0
var spoilt := false                       # this walk home counts for nothing any more
var _face := Vector3.BACK                 # the way they look
var _left := 0.0
var _lit := 0.0                           # so long the light has been on him
var _quiet := 0.0                         # so long yet he is not warned again
var _rested := false                      # they are home, and come again when he leans over
var _stops: Array[float] = []
var _on := false
var _lies: Array[Vector3] = []            # where the three are
var _floor := INF


func ready() -> void:
	if way.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		var door := at(0.0, half.y + 1.0)
		way = [hook_at("act:ritual", 0.0, 3.0), door, way_out(door, doc["home_m"])]
		ear = _by_the_kerb()
		_lies = [_room(-1.35), _room(1.5), _room(2.9)]
	mode = NOBODY
	carries = -1
	laid = -1
	spoilt = false
	_rested = false
	_on = in_hours()
	_lay()


## Where he leans over: at the front of the kerb, unless that is so near the place's own spot that its card would be in the way (or this in the
## way of the card); then to one side of it, where nothing stands.
func _by_the_kerb() -> Vector3:
	var h := hook("act:ritual")
	var clear := rule("clear_m")
	if h.is_empty() or flat(way[0], spot()) >= clear:
		return way[0]
	var in_ := Vector3(sin(float(h["yaw"])), 0.0, cos(float(h["yaw"])))
	var well := way[0] + in_ * rule("kerb_m")
	for a: float in [1.6, -1.6, 1.3, -1.3, 2.1, -2.1]:
		var off := -in_.rotated(Vector3.UP, a)
		var p := foot(well + off * (rule("kerb_m") + 0.1))
		if flat(p, spot()) >= clear and absf(p.y - way[0].y) < 0.35 and way_cost(p, off, 0.5) < 1.0 and way_cost(p, off.rotated(Vector3.UP, 1.2 * signf(a)), 0.5) < 1.0:
			return p
	return way[0]


## A clear place just outside the body, as near as may be to that angle from its front.
func _room(a0: float) -> Vector3:
	var best := at(sin(a0) * (half.x + 1.5), cos(a0) * (half.y + 1.5))
	var least := INF
	for off: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
		var d := Vector2(sin(a0 + off), cos(a0 + off))
		var k := minf(half.x / maxf(absf(d.x), 0.01), half.y / maxf(absf(d.y), 0.01)) + 0.4
		var from := at(d.x * k, d.y * k)
		var to := at(d.x * (k + 1.4), d.y * (k + 1.4))
		var bad := way_cost(from, Vector3(to.x - from.x, 0.0, to.z - from.z).normalized(), 1.5) + absf(off)
		if bad < least:
			least = bad
			best = to
	return best


# ------------------------------------------------------------------ the path

func long() -> float:
	return flat(way[0], way[1]) + flat(way[1], way[2])


## So many metres from the well, on the ground.
func on_way(m: float) -> Vector3:
	var one := flat(way[0], way[1])
	var p := way[0].lerp(way[1], clampf(m / one, 0.0, 1.0)) if m < one else way[1].lerp(way[2], clampf((m - one) / flat(way[1], way[2]), 0.0, 1.0))
	return Vector3(p.x, PlaceMoments.ground(lv, p), p.z)


## How far along it a point is, on the part outside the well's own ground.
func along(p: Vector3) -> float:
	var d := Vector2(way[2].x - way[1].x, way[2].z - way[1].z)
	return flat(way[0], way[1]) + Vector2(p.x - way[1].x, p.z - way[1].z).dot(d.normalized())


func they() -> Vector3:
	return on_way(s) + (_across() * 0.9 if s < 1.0 else Vector3.ZERO)


func _across() -> Vector3:
	return Vector3(way[1].x - way[0].x, 0.0, way[1].z - way[0].z).normalized().cross(Vector3.UP)


## Does the lantern's light fall on that place, on the side to which they look?
func lights(p: Vector3, more := 0.0) -> bool:
	var w := they()
	var d := flat(p, w)
	if d < rule("near_m") and int(rule("open")) == 0:      # one hears somebody close behind one; but in the light he stands only in front
		return true
	return d > 0.1 and d < rule("sight_m") + more and _face.dot(Vector3(p.x - w.x, 0.0, p.z - w.z) / d) > cos(deg_to_rad(rule("sight_deg")))


func things() -> Array:
	return tale_row().get("things", doc["things"])


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	for i in 3:
		if ended() == 0 and num("given") == 0 and carries != i and laid != i:
			_small("thing%d" % i, _lies[i], String(things()[i]))
		else:
			gone("thing%d" % i)
	if laid >= 0:
		_small("laid", on_way(laid_s), String(things()[laid]))
	else:
		gone("laid")
	if mode == NOBODY and num("given") == 0:
		no_folk("wisher")
		gone("lantern")
	if ended() != 0:
		var what := String(end_row().get("stays", ""))
		var n := thing("stays", foot(way[0] - _across() * 1.3 * (1.0 if flat(ear, way[0] - _across() * 1.3) > 1.0 else -1.0)), yaw, Vector2(3.0, 2.4), 13.0 if what == "kite" else 3.0, func(c: PoiCanvas) -> void:
			_draw_stays(c, what), false, hash(what))
		n.scale = Vector3.ONE * 0.38


func _small(name: String, p: Vector3, what: String) -> void:
	var n := thing(name, p, yaw + 0.4, Vector2(2.6, 2.4), 2.4, func(c: PoiCanvas) -> void:
		_draw_small(c, what), false, hash(what))
	n.scale = Vector3.ONE * 0.3


static func _draw_small(c: PoiCanvas, what: String) -> void:
	Kit.role(c, "red", "madder")
	Kit.role(c, "wax", "woad")
	match what:
		"kite":
			_kite(c, Vector3(0.0, 0.1, 0.0), true)
		"hoop":
			c.ring("rust", c.cx, c.cz, 11.6, 10.4, c.gy, c.gy + 1)
		"cap":
			for q in 6:
				var t := float(q) / 5.0
				c.disc("red", c.cx, c.cz, 6.4 * sqrt(1.0 - t * t * 0.95), c.gy + q, c.gy + q)
			box(c, "red", Vector3(-0.55, 0.0, 0.7), Vector3(0.55, 0.05, 1.15))
			box(c, "red", Vector3(-0.35, 0.0, 1.15), Vector3(0.35, 0.05, 1.3))
			box(c, "straw", Vector3(-0.06, 0.75, -0.06), Vector3(0.06, 0.8, 0.06))
		"sealed":                              # folded, with a round of wax on it
			box(c, "bone", Vector3(-1.0, 0.0, -0.65), Vector3(1.0, 0.1, 0.65))
			for q in 15:
				var t := float(q) / 14.0
				for x: float in [-1.0 + t, 1.0 - t]:
					box(c, "canvas", Vector3(x, 0.14, -0.65 + 0.75 * t), Vector3(x + 0.05, 0.15, -0.6 + 0.75 * t))
			c.disc("wax", c.cx, c.cz + 1, 2.4, c.gy + 1, c.gy + 2)
		"page":                                # torn on one side, with the moon on it
			for z in 11:
				box(c, "canvas", Vector3(-0.6 + 0.06 * float(z * 5 % 3), 0.02 * float(z % 2), -0.7 + 0.125 * float(z)), Vector3(0.6, 0.03, -0.6 + 0.125 * float(z)))
			for q in 4:
				c.disc("dark" if q % 2 == 0 else "straw", c.cx - 2 + 3 * (q % 2), c.cz - 3 + 5 * (q / 2), 1.2, c.gy + 1, c.gy + 1)
		"bill":
			box(c, "canvas", Vector3(-0.42, 0.0, -1.1), Vector3(0.42, 0.05, 1.1))
			for q in 7:
				box(c, "dark", Vector3(-0.32, 0.13, -0.95 + 0.28 * float(q)), Vector3(-0.02 + 0.1 * float(q * 2 % 3), 0.14, -0.94 + 0.28 * float(q)))
				box(c, "dark", Vector3(0.24, 0.13, -0.95 + 0.28 * float(q)), Vector3(0.34, 0.14, -0.94 + 0.28 * float(q)))
			box(c, PoiCanvas.METAL, Vector3(0.7, 0.0, -0.2), Vector3(0.75, 0.05, 0.5))      # and one of the nails
		"jug":                                 # on its side
			lump(c, "rust", Vector3(0.0, 0.5, -0.2), Vector3(0.52, 0.52, 0.66), 0.0)
			c.taper("rust", _vox(c, Vector3(0.0, 0.5, 0.3)), _vox(c, Vector3(0.0, 0.5, 0.9)), 2.2, 2.6)
			c.disc("dark", c.cx, c.vk(1.05), 0.6, c.vy(0.4), c.vy(0.6))
			for q in 7:
				var a := PI * float(q) / 6.0
				lump(c, "rust", Vector3(0.0, 1.0 + 0.22 * sin(a), 0.1 + 0.4 * cos(a)), Vector3(0.09, 0.09, 0.09), 0.0)
		"stool":                               # one leg shorter than the others
			c.disc("plank", c.cx, c.cz, 6.4, c.gy + 9, c.gy + 10)
			for q in 3:
				var a := TAU * float(q) / 3.0
				bar(c, "timber", Vector3(sin(a) * 0.75, 0.0, cos(a) * 0.75), Vector3(sin(a) * 0.35, 1.15, cos(a) * 0.35), 2)
		"hat":
			c.disc("straw", c.cx, c.cz, 10.0, c.gy, c.gy)
			c.cone("straw", c.cx, c.cz, c.gy + 1, 5, 5.2, 4.2)
			c.disc("red", c.cx, c.cz, 5.6, c.gy + 1, c.gy + 1)
			box(c, "dark", Vector3(0.7, 0.0, -0.9), Vector3(1.0, 0.05, -0.6))      # something has been eating it


## Twice as large as it is: two sticks, and between them the cloth, and a tail with bows.
static func _kite(c: PoiCanvas, at_: Vector3, lies_down: bool) -> void:
	for q in range(-12, 8):
		var w := (float(12 + q) / 13.0 if q < 1 else float(8 - q) / 7.0) * 0.85
		var o := float(q) * S
		if lies_down:
			box(c, "red", at_ + Vector3(-w, 0.0, o), at_ + Vector3(w, 0.02, o))
		else:
			box(c, "red", at_ + Vector3(-w, o, 0.0), at_ + Vector3(w, o, 0.02))
	var up := Vector3(0.0, 0.13, 0.0) if lies_down else Vector3(0.0, 0.0, 0.13)
	var long := Vector3(0.0, 0.0, 1.0) if lies_down else Vector3(0.0, 1.0, 0.0)
	bar(c, "bone", at_ + up - long * 1.5, at_ + up + long * 0.9)
	bar(c, "bone", at_ + up - Vector3(0.85, 0.0, 0.0), at_ + up + Vector3(0.85, 0.0, 0.0))
	var was := at_ - long * 1.5 - (Vector3(0.0, 0.1, 0.0) if lies_down else Vector3.ZERO)
	for q in 5:
		var to := was - long * (0.12 if lies_down else 0.34) + Vector3((0.34 if q % 2 == 0 else -0.2), 0.0, 0.0)
		bar(c, "rope", was, to)
		box(c, "canvas" if q % 2 == 0 else "red", to - Vector3(0.14, 0.0, 0.0), to + Vector3(0.14, 0.02, 0.02))
		was = to


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	Kit.role(c, "red", "madder")
	Kit.role(c, "wax", "woad")
	match what:
		"kite":                                # tied to a peg, and it stands
			box(c, "timber", Vector3(-1.2, 0.0, 0.0), Vector3(-1.1, 0.9, 0.1))
			bar(c, "rope", Vector3(-1.15, 0.8, 0.0), Vector3(-0.7, 4.6, 0.0))
			bar(c, "rope", Vector3(-0.7, 4.6, 0.0), Vector3(0.4, 10.2, 0.0))
			_kite(c, Vector3(0.4, 10.6, 0.0), false)
		"sealed":                              # in a crack of a stone from the kerb
			lump(c, "stone", Vector3(0.0, 0.45, 0.0), Vector3(1.3, 0.8, 0.85), 0.12)
			box(c, "bone", Vector3(-0.5, 1.1, 0.1), Vector3(0.55, 2.0, 0.2))
			for q in 9:
				var t := float(q) / 8.0
				for x: float in [-0.5 + 0.5 * t, 0.55 - 0.5 * t]:
					box(c, "canvas", Vector3(x, 2.0 - 0.45 * t, 0.26), Vector3(x, 2.0 - 0.45 * t, 0.27))
			lump(c, "wax", Vector3(0.02, 1.52, 0.28), Vector3(0.18, 0.18, 0.1), 0.0)
		"cups", "three":
			lump(c, "stone", Vector3(0.0, 0.3, 0.0), Vector3(2.1, 0.65, 1.0), 0.08)
			c.disc("stone2", c.cx, c.cz, 7.0, c.vy(0.95), c.vy(0.95))
			for q in (2 if what == "cups" else 3):
				var x := -0.75 + 0.62 * float(q)
				var z := 0.15 if q < 2 else -0.45
				c.ring("rust", c.vi(x), c.vk(z), 1.7, 0.0, c.vy(1.05), c.vy(1.15))
				c.ring("rust", c.vi(x), c.vk(z), 1.4, 0.0, c.vy(1.25), c.vy(1.5))
			if what == "three":                    # an egg, an onion
				lump(c, "bone", Vector3(1.05, 1.18, -0.3), Vector3(0.16, 0.2, 0.16), 0.0)
				lump(c, "hide", Vector3(1.05, 1.16, 0.25), Vector3(0.19, 0.16, 0.19), 0.0)
				box(c, "straw", Vector3(1.04, 1.3, 0.24), Vector3(1.06, 1.5, 0.26))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("given") != 0:
		return [{"key": "last", "at": ear, "reach": 1.7, "text": word("last")}]
	var out: Array = [{"key": "lean", "at": ear, "reach": 1.6, "text": word("lean")}]
	if num("heard") == 0:
		return out
	for i in 3:
		if i != carries and i != laid:
			out.append({"key": "take%d" % i, "at": _lies[i], "reach": 1.6, "text": word("take_" + String(things()[i]))})
	if carries >= 0 and mode == GOES and not spoilt and laid < 0:
		var p := me()
		var k := along(p)
		if k > s + 3.0 and k < long() - 1.0 and flat(on_way(k), p) < 2.2:
			out.append({"key": "lay", "at": on_way(k), "reach": 2.3, "text": word("lay")})
	return out


func use(key: String) -> void:
	match key:
		"lean":
			_lean()
		"lay":
			laid = carries
			carries = -1
			laid_s = along(me())
			cue("lay", on_way(laid_s), -2.0)
			_lay()
			say("lies")
		"last":
			_offer()
		_:
			if key.begins_with("take"):
				carries = int(key.trim_prefix("take"))
				cue("take", _lies[carries], -2.0)
				_lay()
				say("taken")


func _lean() -> void:
	if not _on:
		say("by_day")
		return
	if num("wished") == 0:
		if mode == NOBODY:
			_come(minf(long(), 24.0))
		say("nobody")
		return
	put("heard", 1)
	cue("says", way[0], 0.0)
	var back := mode == NOBODY or spoilt
	if back:
		_come(minf(long(), 24.0) if mode == NOBODY else s)
	show(word("wish_title"), (word("wish_text") + " " + (word("back") if back else "")).strip_edges())


func _offer() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c in ["one", "other"] and num("given") != 0:
		end(id_c)


# ------------------------------------------------------------------ whoever wishes

func _come(from: float) -> void:
	s = from
	mode = COMES
	spoilt = false
	_rested = false
	_lit = 0.0
	laid = -1
	_stops = [long() * 0.3, long() * 0.58]
	_lay()
	folk("wisher", tale_row().get("wisher", doc["wisher"]), they(), 0.0, "idle_look")


func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or num("given") != 0:
		return
	var on := in_hours()
	if on != _on:
		_on = on
		if not on and mode != NOBODY:            # it has got late over it: whoever is out is let go home
			mode = NOBODY
			laid = -1
			_lay()
	if not _on or pm._asking == self:
		return
	_quiet = maxf(_quiet - dt, 0.0)
	match mode:
		NOBODY:
			if not _rested and flat(p, way[0]) < rule("comes_m"):
				_come(minf(long(), 24.0))
				if num("wished") == 0:
					say("comes")
			return
		COMES:
			_walk(-1.0, rule("come_mps"), dt)
			if s <= 0.0:
				mode = WISHES
				_left = 4.0
				cue("drops", way[0], 0.0)
				if num("wished") == 0:
					say("wishes")
		WISHES:
			_left -= dt
			_face = Vector3(mid.x - way[0].x, 0.0, mid.y - way[0].z).normalized()
			folks.move_person("wisher", they(), atan2(_face.x, _face.z), 0.0)
			if _left <= 0.0:
				put("wished", 1)
				mode = GOES
				_left = 0.0
		GOES:
			_go_home(dt, p)
	if mode != NOBODY:
		lamp("lantern", they() + _face * 0.35 + Vector3(0.0, 0.9, 0.0), "lamp", 2.4, rule("sight_m"))


func _walk(by: float, mps: float, dt: float) -> void:
	var was := on_way(s)
	s = clampf(s + by * mps * dt, 0.0, long())
	var now := on_way(s)
	var d := Vector3(now.x - was.x, 0.0, now.z - was.z)
	if d.length() > 0.0001:
		_face = d.normalized()
	folks.move_person("wisher", they(), atan2(_face.x, _face.z), mps)


func _go_home(dt: float, p: Vector3) -> void:
	if _left > 0.0:                            # a shoe has come undone, or there is a moth
		_left -= dt
		folks.move_person("wisher", they(), atan2(_face.x, _face.z), 0.0)
	else:
		_walk(1.0, rule("hurry_mps") if spoilt else rule("go_mps"), dt)
		if not _stops.is_empty() and s > _stops[0] and not spoilt:
			_stops.remove_at(0)
			_left = rule("stop_s")
	if not spoilt and _seen(dt, p):
		return
	if laid >= 0 and s >= laid_s - 0.9:
		_finds()
	elif s >= long() - 0.1:
		mode = NOBODY
		_rested = true
		_lay()
		say("home")


## True when this walk is over by it.
func _seen(dt: float, p: Vector3) -> bool:
	var open := int(rule("open")) != 0       # he ought to be seen
	if num("heard") == 0 or (not open and carries < 0 and laid < 0):
		return false
	if not lights(p):
		_lit = 0.0
		if not open and _quiet <= 0.0 and lights(p, 3.5):
			_quiet = 9.0
			say("edge")
		return false
	_lit += dt
	if _lit < rule("seen_s"):
		return false
	if open:
		_done()
		return true
	put("seen", mini(num("seen") + 1, 99))
	spoilt = true
	carries = -1
	laid = -1
	_lay()
	cue("startled", they(), 0.0)
	say("seen" if num("seen") == 1 else "seen_more")
	return false


func _finds() -> void:
	if laid == int(rule("want", -1.0)):
		_done()
		return
	put("missed", mini(num("missed") + 1, 99))
	laid = -1
	spoilt = true
	_lay()
	cue("lay", they(), -2.0)
	say("wrong" if num("missed") == 1 else "wrong_more")


func _done() -> void:
	put("given", 1)
	carries = -1
	laid = -1
	_lay()
	folks.move_person("wisher", they(), atan2(_face.x, _face.z), 0.0)
	cue("finds", they(), 0.0)
	_offer()
