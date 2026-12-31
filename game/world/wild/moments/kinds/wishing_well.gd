extends PlaceMoment
## The wishing well: before they get there. Toward evening somebody comes along the path with a lantern, throws in a copper, says a wish after it
## and goes home. The well says it once more to whoever leans over. What was wished lies near; it must lie before them on the path, and nobody
## may have laid it there: as far as the lantern shines they see. In one tale it is the other way about, and he ought to be seen.
## Kept: `wished` (somebody has been there), `heard` (he has leant over), `seen` (how often he was seen with it), `missed` (how often it was
## the wrong thing), `given` (it is done, all but the last word). An evening that a load cuts off begins again.

enum {NOBODY, COMES, WISHES, GOES}

var mode := NOBODY
var way: Array[Vector3] = []              # from the well out on to the path, and home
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
		_lies = [_room(-1.35), _room(1.5), _room(2.9)]
	mode = NOBODY
	carries = -1
	laid = -1
	spoilt = false
	_rested = false
	_on = in_hours()
	_lay()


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
		thing("stays", foot(way[0] - _across() * 1.3), yaw, Vector2(1.2, 1.0), 4.4, func(c: PoiCanvas) -> void:
			_draw_stays(c, what), false, hash(what))


func _small(name: String, p: Vector3, what: String) -> void:
	var n := thing(name, p, yaw + 0.4, Vector2(1.4, 1.2), 1.6, func(c: PoiCanvas) -> void:
		_draw_small(c, what), false, hash(what))
	n.scale = Vector3.ONE * 0.6


static func _draw_small(c: PoiCanvas, what: String) -> void:
	match what:
		"kite":
			_kite(c, Vector3(0.0, 0.12, 0.0), true)
		"hoop":
			c.ring("rust", c.cx, c.cz, 5.6, 4.4, c.gy, c.gy)
		"cap":
			lump(c, "accent", Vector3(0.0, 0.1, 0.0), Vector3(0.34, 0.24, 0.3), 0.05)
			box(c, "accent", Vector3(-0.2, 0.0, 0.25), Vector3(0.2, 0.05, 0.5))
		"sealed":
			box(c, "bone", Vector3(-0.45, 0.0, -0.3), Vector3(0.45, 0.05, 0.3))
			box(c, "crystal", Vector3(-0.08, 0.12, -0.08), Vector3(0.08, 0.14, 0.08))
		"page":
			for q in 3:
				box(c, "canvas", Vector3(-0.35 + 0.1 * float(q), 0.12 * float(q), -0.3), Vector3(0.25 + 0.1 * float(q), 0.12 * float(q) + 0.02, 0.25))
		"bill":
			box(c, "canvas", Vector3(-0.2, 0.0, -0.45), Vector3(0.2, 0.05, 0.45))
			for q in 3:
				box(c, "rust", Vector3(-0.14, 0.12, -0.3 + 0.25 * float(q)), Vector3(0.1, 0.13, -0.28 + 0.25 * float(q)))
		"jug":
			lump(c, "rust", Vector3(0.0, 0.3, 0.0), Vector3(0.3, 0.32, 0.3), 0.05)
			box(c, "rust", Vector3(-0.12, 0.6, -0.12), Vector3(0.12, 0.78, 0.12))
		"stool":
			c.disc("plank", c.cx, c.cz, 3.0, c.gy + 4, c.gy + 4)
			for q in 3:
				var a := TAU * float(q) / 3.0
				bar(c, "timber", Vector3(sin(a) * 0.35, 0.0, cos(a) * 0.35), Vector3(sin(a) * 0.15, 0.5, cos(a) * 0.15))
		"hat":
			c.disc("straw", c.cx, c.cz, 4.4, c.gy, c.gy)
			lump(c, "straw", Vector3(0.0, 0.2, 0.0), Vector3(0.28, 0.24, 0.28), 0.0)


static func _kite(c: PoiCanvas, at_: Vector3, lies_down: bool) -> void:
	for q in range(-6, 7):
		var w := (6 - absi(q)) * (0.5 if q < 0 else 0.8)
		var o := float(q) * S
		if lies_down:
			box(c, "accent", at_ + Vector3(-w * S, 0.0, o), at_ + Vector3(w * S, 0.02, o + 0.02))
		else:
			box(c, "accent", at_ + Vector3(-w * S, o, 0.0), at_ + Vector3(w * S, o + 0.02, 0.02))
	if lies_down:
		bar(c, "rope", at_ + Vector3(0.0, -0.1, -0.7), at_ + Vector3(0.6, -0.1, -1.0))


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	match what:
		"kite":                                # tied to a peg, and it stands
			box(c, "timber", Vector3(-0.4, 0.0, 0.0), Vector3(-0.35, 0.4, 0.05))
			bar(c, "rope", Vector3(-0.38, 0.4, 0.0), Vector3(0.1, 2.7, 0.0))
			_kite(c, Vector3(0.1, 3.3, 0.0), false)
		"sealed":                              # in a crack of a stone from the kerb
			lump(c, "stone", Vector3(0.0, 0.2, 0.0), Vector3(0.5, 0.36, 0.34), 0.1)
			box(c, "bone", Vector3(-0.15, 0.5, 0.0), Vector3(0.2, 0.85, 0.05))
			box(c, "crystal", Vector3(0.0, 0.62, 0.12), Vector3(0.05, 0.7, 0.14))
		"cups", "three":
			lump(c, "stone", Vector3(0.0, 0.15, 0.0), Vector3(0.8, 0.26, 0.42), 0.05)
			for q in (2 if what == "cups" else 3):
				var x := -0.45 + 0.4 * float(q)
				box(c, "rust", Vector3(x, 0.42, -0.08), Vector3(x + 0.16, 0.62, 0.1))
			if what == "three":
				lump(c, "bone", Vector3(0.62, 0.48, 0.15), Vector3(0.09, 0.1, 0.09), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("given") != 0:
		return [{"key": "last", "at": way[0], "reach": 1.7, "text": word("last")}]
	var out: Array = [{"key": "lean", "at": way[0], "reach": 1.7, "text": word("lean")}]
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
