extends PlaceMoment
## The fairy ring: hunt the slipper. By night twelve small lights sit on their caps in the grass before the ring, and he stands in the middle.
## Something goes round behind their backs while small bells play: whoever has it burns warm, and ducks. When the bells stop they all look
## straight before them, and he goes to the one that has it. They cheat: it runs back the way it came, and from the third round on two of them
## go warm that have nothing; only they do not duck. Three found of five and it is his.
## Kept: `met` (they have told him), `wrongs` (how often he held out his hand to the wrong one), `lost` (how often he has not found three),
## `won` (it lies before him). A game that a load cuts off begins again.

enum {QUIET, BETWEEN, PLAYS, ASKS}

const Room := preload("res://world/wild/moments/moment_room.gd")
const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const N := 12
const F := 3.0                            # the small things are drawn so much larger than they are
const SEAT_M := 0.42                      # so high over the grass they sit

var mode := QUIET
var mid_ := Vector3.INF
var round_ := 0
var found := 0
var path: Array[int] = []                 # who has it, one after another
var step := 0
var liars: Array[int] = []
var _left := 0.0
var _show := 0.0                          # so long yet one can still see who has it
var _on := false
var _off := 0.0                           # so long he has been out of the middle
var _floor := INF
var _seats: Array[Vector3] = []
var _aside := Vector3.ZERO                # the one that stayed, moved over


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.even(self, doc["out_m"], rule("ring_m") + 1.2)
		_seats.clear()
		for i in N:
			var a := TAU * float(i) / float(N)
			_seats.append(foot(mid_ + Vector3(sin(a), 0.0, cos(a)) * rule("ring_m")))
	mode = QUIET
	round_ = 0
	found = 0
	path.clear()
	liars.clear()
	_show = 0.0
	_on = in_hours() and ended() == 0
	_lay()


func holder() -> int:                     # who has it now
	return path[step] if step < path.size() else -1


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var caps: Array[Transform3D] = []
	for i in N:
		caps.append(Transform3D(Basis(Vector3.UP, float(i) * 1.7).scaled(Vector3.ONE * (0.6 + 0.07 * float(i % 3)) / F), _seats[i]))
	many("caps", caps, Vector2(1.5, 1.5), 2.2, func(c: PoiCanvas) -> void:
		_draw_cap(c))
	if _on:
		var none: Array[Transform3D] = []
		var three: Array[Transform3D] = []
		for i in N:
			none.append(_light(i, 0.0, true))
		for i in 3:
			three.append(_light(0, 0.0, false))
		many("cool", none, Vector2(0.8, 0.8), 2.1, func(c: PoiCanvas) -> void:
			_draw_light(c, "crystal"))
		many("warm", three, Vector2(0.8, 0.8), 2.1, func(c: PoiCanvas) -> void:
			_draw_light(c, "lamp"))
		lamp("shine", mid_ + Vector3(0.0, 1.6, 0.0), "crystal", 0.9, 8.0)
	else:
		for k: String in ["cool", "warm", "shine", "blush"]:
			gone(k)
	if num("won") != 0 and ended() == 0:
		_small("prize", mid_, String(tale_row().get("prize", doc["prize"])))
	if ended() != 0:
		_small("stays", mid_, String(end_row().get("stays", "")))
		_sit(mid_)


func _small(name: String, p: Vector3, what: String) -> void:
	var n := thing(name, p, yaw, Vector2(3.2, 2.4), 4.0, func(c: PoiCanvas) -> void:
		_draw_small(c, what), false, hash(what))
	n.scale = Vector3.ONE * 0.5 / F


## The one that stayed.
func _sit(p: Vector3) -> void:
	var n := thing("one", p + Vector3(0.0, 0.28, 0.0), yaw, Vector2(0.8, 0.8), 2.4, func(c: PoiCanvas) -> void:
		_draw_light(c, PoiCanvas.BRIGHT)      # by day it burns too
		c.flame(F * Vector3(0.0, 0.66, 0.0), 0.9))
	n.scale = Vector3.ONE * 0.7 / F
	lamp("ones", p + Vector3(0.25, 0.75, 0.55).rotated(Vector3.UP, yaw), "lamp", 0.9, 3.5)


## A light on its cap: `down` metres lower, or not to be seen.
func _light(i: int, down: float, shown: bool) -> Transform3D:
	var p := _seats[i] + Vector3(0.0, SEAT_M - down + 0.04 * sin(time * 2.1 + float(i)), 0.0)
	return Transform3D(Basis(Vector3.UP, TAU * float(i) / float(N) + PI).scaled(Vector3.ONE * (0.9 / F if shown else 0.001)), p if shown else p - Vector3(0.0, 1.0, 0.0))


static func _draw_cap(c: PoiCanvas) -> void:
	c.taper("bone", _vox(c, F * Vector3(0.0, 0.0, 0.0)), _vox(c, F * Vector3(0.02, 0.4, 0.0)), F * 0.09 / S, F * 0.06 / S)
	for q in 5:                                # a cap like a hat that has been sat on
		var t := float(q) / 4.0
		c.disc("bone", c.cx, c.cz, F * (0.4 - 0.26 * t * t) / S, c.vy(F * (0.4 + 0.2 * t)), c.vy(F * (0.4 + 0.2 * t)) + 1)
	for q in 7:
		var a := float(q) * 2.4
		var r := 0.12 + 0.035 * float(q)
		var y := 0.4 + 0.2 * sqrt(maxf(0.0, (0.4 - r) / 0.26))
		lump(c, "hide", F * Vector3(sin(a) * r, y + 0.03, cos(a) * r), Vector3(0.12, 0.1, 0.12), 0.0)


static func _draw_light(c: PoiCanvas, role: String) -> void:
	lump(c, role, F * Vector3(0.0, 0.2, 0.0), F * Vector3(0.17, 0.2, 0.17), 0.0)
	c.taper(role, _vox(c, F * Vector3(0.0, 0.3, 0.0)), _vox(c, F * Vector3(0.0, 0.62, 0.0)), F * 0.13 / S, F * 0.015 / S)
	for x: float in [-0.07, 0.07]:
		box(c, "dark", F * Vector3(x, 0.2, 0.15), F * Vector3(x, 0.26, 0.17))


static func _draw_small(c: PoiCanvas, what: String) -> void:
	Kit.role(c, "shoe", "woad")
	match what:
		"slipper":
			_slipper(c, Vector3.ZERO)
		"hour":
			lump(c, "lamp", F * Vector3(0.0, 0.5, 0.0), F * Vector3(0.36, 0.5, 0.36), 0.0)
			box(c, "plank", F * Vector3(-0.2, 0.4, 0.33), F * Vector3(0.2, 0.44, 0.38))      # and the bench in it
			for x: float in [-0.16, 0.14]:
				box(c, "plank", F * Vector3(x, 0.26, 0.31), F * Vector3(x + 0.03, 0.4, 0.36))
		"laugh":
			for q in 26:
				var a := float(q) * 0.55
				var r := 0.42 - 0.011 * float(q)
				lump(c, "lamp" if q % 4 else "straw", F * Vector3(sin(a) * r, 0.08 + 0.04 * float(q), cos(a) * r), Vector3(0.13, 0.13, 0.13), 0.0)
		"bench":
			_draw_cap(c)
			box(c, "plank", F * Vector3(0.6, 0.3, -0.45), F * Vector3(0.85, 0.35, 0.45))
			box(c, "plank", F * Vector3(0.88, 0.5, -0.45), F * Vector3(0.92, 0.62, 0.45))
			for z: float in [-0.38, 0.34]:
				box(c, "timber", F * Vector3(0.62, 0.0, z), F * Vector3(0.68, 0.3, z + 0.05))
				box(c, "timber", F * Vector3(0.86, 0.0, z), F * Vector3(0.91, 0.62, z + 0.05))
		"cap_slipper":
			_draw_cap(c)
			_slipper(c, Vector3(0.72, 0.0, 0.1))
		_:
			_draw_cap(c)


## For a left foot, with a heel, and through at the toe.
static func _slipper(c: PoiCanvas, o: Vector3) -> void:
	for q in 11:
		var t := float(q) / 12.0
		var z := -0.55 + 1.1 * t
		var w := 0.13 + 0.09 * sin(t * PI * 0.9)
		var y := 0.2 * maxf(0.0, 1.0 - t * 2.2)
		box(c, "hide", F * (o + Vector3(-w, y, z)), F * (o + Vector3(w, y + 0.03, z + 0.08)))
		if t < 0.6:                            # its sides, and open above
			for x: float in [-w, w]:
				box(c, "shoe", F * (o + Vector3(x, y + 0.04, z)), F * (o + Vector3(x, y + 0.2, z + 0.08)))
	box(c, "shoe", F * (o + Vector3(-0.12, 0.2, -0.57)), F * (o + Vector3(0.12, 0.46, -0.54)))
	box(c, "hide", F * (o + Vector3(-0.06, 0.0, -0.52)), F * (o + Vector3(0.06, 0.18, -0.42)))
	lump(c, "shoe", F * (o + Vector3(0.0, 0.1, 0.3)), F * Vector3(0.23, 0.14, 0.3), 0.0)
	lump(c, "straw", F * (o + Vector3(0.0, 0.25, 0.2)), F * Vector3(0.07, 0.05, 0.05), 0.0)
	lump(c, "dark", F * (o + Vector3(0.06, 0.12, 0.54)), F * Vector3(0.05, 0.05, 0.05), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("won") != 0:
		return [{"key": "prize", "at": mid_, "reach": 1.8, "text": word("prize")}]
	if not _on:
		return [{"key": "day", "at": mid_, "reach": 1.8, "text": word("day")}]
	if mode == QUIET:
		return [{"key": "middle", "at": mid_, "reach": 2.0, "text": word("middle" if num("met") == 0 else "again")}]
	if mode == ASKS and _show <= 0.0:
		var out: Array = []
		for i in N:
			out.append({"key": "light%d" % i, "at": _seats[i], "reach": 1.3, "text": word("this")})
		return out
	return []


func use(key: String) -> void:
	match key:
		"day":
			say("by_day")
		"middle":
			if num("met") == 0:
				put("met", 1)
				cue("bells", mid_, -4.0)
				ask(word("met_title"), word("met_text"), [{"id": "play", "text": word("play")}])
			else:
				_begin()
		"prize":
			_offer()
		_:
			if key.begins_with("light"):
				_choose(int(key.trim_prefix("light")))


func _offer() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c == "play" and ended() == 0:
		_begin()
	elif id_c in ["one", "other"] and num("won") != 0:
		end(id_c)


# ------------------------------------------------------------------ the game

func _begin() -> void:
	round_ = 0
	found = 0
	_off = 0.0
	mode = BETWEEN
	_left = 1.2


## It goes round: so many steps, the one way, and from the second round on it turns back, once and then twice.
func _pass_round() -> void:
	var tag := "%d|%d" % [num("lost"), round_]
	var n := int(rule("steps")) + int(draw01("n" + tag) * 6.0)
	var by := 1 if draw01("by" + tag) < 0.5 else -1
	var turns: Array[int] = []
	for q in mini(round_, 2):
		turns.append(4 + int(draw01("t%d" % q + tag) * float(n - 6)))
	var i := int(draw01("i" + tag) * float(N))
	path.clear()
	for q in n:
		path.append(posmod(i, N))
		if q in turns:
			by = -by
		i += by
	liars.clear()
	if round_ >= 2:
		var last := path[n - 1]
		for off: int in [2 + int(draw01("l" + tag) * 3.0), 7 + int(draw01("m" + tag) * 3.0)]:
			liars.append(posmod(last + off, N))
	step = 0
	mode = PLAYS
	_off = 0.0
	_left = beat() * 2.0
	cue("bells", mid_, 0.0, 1.0 + 0.08 * float(round_))
	if round_ == 0:
		say("begins")
	elif round_ == 2:
		say("liars")


func beat() -> float:
	var b: Array = doc["beat_s"]
	return float(b[mini(round_, b.size() - 1)])


func _choose(i: int) -> void:
	if mode != ASKS:
		return
	var right_ := i == holder()
	mode = BETWEEN
	_left = 1.6
	_show = 1.4                                # now one may see it
	liars.clear()
	round_ += 1
	if right_:
		found += 1
		cue("found", _seats[i], 0.0)
		if found >= int(rule("need")):
			put("won", 1)
			mode = QUIET
			_lay()
			_offer()
			return
		say("found%d" % found)
	else:
		put("wrongs", mini(num("wrongs") + 1, 99))
		cue("laughs", mid_, 0.0, 1.5)
		say("wrong" if num("wrongs") == 1 else "wrong_more")
	if found + int(rule("rounds")) - round_ < int(rule("need")):      # not to be made good any more
		put("lost", mini(num("lost") + 1, 99))
		mode = QUIET
		say("lost")


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		_move_over(dt, p)
		return
	var on := in_hours()
	if on != _on:
		_on = on
		mode = QUIET
		_lay()
	if not _on or flat(p, mid_) > 45.0:
		return
	_show = maxf(_show - dt, 0.0)
	_draw_lights()
	if mode == QUIET or pm._asking == self:
		return
	var d := flat(p, mid_)
	if d > rule("lost_m"):
		_stop()
		return
	match mode:
		BETWEEN:
			if d > rule("middle_m"):
				return
			_left -= dt
			if _left <= 0.0:
				_pass_round()
		PLAYS:
			if d > rule("middle_m") + 0.6:       # they wait for him, but not for ever
				_off += dt
				if _off > 6.0:
					_stop()
				return
			_off = 0.0
			_left -= dt
			if _left > 0.0:
				return
			if step + 1 < path.size():
				step += 1
				_left = beat()
				cue("step", _seats[holder()], -8.0, 1.0 + 0.04 * float(step % 6))
			else:
				mode = ASKS
				_show = rule("look_s")
				say("stops")


func _stop() -> void:
	mode = QUIET
	say("left")


func _draw_lights() -> void:
	var has := holder() if mode == PLAYS or _show > 0.0 else -1
	var warm: Array[int] = []
	if has >= 0:
		warm.append(has)
		if (mode == PLAYS and step >= path.size() - 5) or mode == ASKS:
			for i in liars:
				if i != has:
					warm.append(i)
	for i in N:
		put_one("cool", i, _light(i, 0.0, not i in warm))
	for q in 3:
		put_one("warm", q, _light(warm[q] if q < warm.size() else 0, rule("duck_m") if q == 0 else 0.0, q < warm.size()))


## In daylight too it sits there on the cap, and makes room for whoever comes close.
func _move_over(dt: float, p: Vector3) -> void:
	var d := flat(p, mid_)
	if d > 12.0:
		return
	var off := Vector3(mid_.x - p.x, 0.0, mid_.z - p.z)
	var to := off.normalized() * 0.55 if d < 1.1 and d > 0.01 else Vector3.ZERO
	if to.distance_to(_aside) > 0.01:
		_aside = _aside.lerp(to, minf(1.0, dt * 3.0))
		_sit(mid_ + _aside)
