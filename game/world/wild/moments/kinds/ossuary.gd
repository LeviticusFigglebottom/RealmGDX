extends PlaceMoment
## The ossuary: one too many. Brother Count has nine skulls on a shelf beside the mouth, none to be told from another but by the sign cut
## under each, and a scale as high as a man. He takes them up from the shelf (the one he stands before), lays them in the pans and lets go of
## the beam, three times and no more; then he brings the brother the one. One of them weighs more than the rest, or less; and in the third
## tale none does, but the brother's own thumb lies on the left pan, and the one too many is the brother.
## Kept: `met`, `at0`..`at8` (where each is: 0 shelf, 1 left pan, 2 right pan, 3 on his arm), `used` (weighings), `dip` (how the beam stands:
## 0 held, 1 left down, 2 right down, 3 level), `round` (counted anew so often: another one is the odd one), `won`.

const Room := preload("res://world/wild/moments/moment_room.gd")
const N := 9
const SHELF := Vector2(-0.9, -2.35)
const STEP_M := 0.6                       # from skull to skull
const STAND_Z := -1.5
const SCALE := Vector2(-0.9, 1.5)
const WORK_Z := 0.72                      # where he stands at the scale
const ARM := 1.9                          # half the beam
const PIVOT_M := 2.2
const HANG_M := 1.3
const SINKS := 0.17                       # how far the beam leans, radians
const TOP_M := 0.62
const MOST := 4                           # so many he can carry

enum {SHELF_AT, LEFT, RIGHT, ARMS}

var mid_ := Vector3.INF
var face := 0.0
var _floor := INF
var _shelf := Transform3D.IDENTITY
var _scale := Transform3D.IDENTITY
var _tilt := 0.0                          # as the beam leans just now
var _swing := 0.0
var _drawn := INF
var _nods := -1


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, 3.9)
		face = StandIns.yaw_to(mid_, spot())
	_shelf = Transform3D(Basis(Vector3.UP, face), pt(SHELF.x, SHELF.y))
	_scale = Transform3D(Basis(Vector3.UP, face), pt(SCALE.x, SCALE.y))
	_tilt = _leans()
	_swing = -10.0
	_drawn = INF
	_nods = -1
	_lay()


func pt(x: float, z: float) -> Vector3:
	return foot(mid_ + Vector3(x, 0.0, z).rotated(Vector3.UP, face))


func thumb() -> bool:
	return int(rule("odd")) == 0


func where_(i: int) -> int:
	return num("at%d" % i)


func those(place: int) -> Array[int]:
	var out: Array[int] = []
	for i in N:
		if where_(i) == place:
			out.append(i)
	return out


## Which one it is this time; -1 when it is none of them.
func odd() -> int:
	return -1 if thumb() else mini(int(draw01("odd%d" % num("round"), false) * float(N)), N - 1)


## How the beam comes to stand: 1 the left goes down, 2 the right, 3 neither. `way`: 1 the odd one is heavier, -1 lighter, 0 the thumb.
static func beam(left: Array, right: Array, which: int, way: int) -> int:
	var d := float(left.size() - right.size())
	if left.has(which):
		d += 0.5 * float(way)
	if right.has(which):
		d -= 0.5 * float(way)
	if way == 0:
		d += 0.5
	return 3 if absf(d) < 0.01 else (1 if d > 0.0 else 2)


# ------------------------------------------------------------------ where he stands

func brother_at() -> Vector3:
	return pt(SCALE.x + ARM + 0.62, SCALE.y + 0.5) if thumb() else pt(3.75, 0.15)


func by_brother() -> Vector3:
	return pt(SCALE.x + ARM + 1.75, SCALE.y + 0.75) if thumb() else pt(2.9, 0.1)


func by_pan(side: int) -> Vector3:
	return pt(SCALE.x + (ARM if side == LEFT else -ARM), WORK_Z)


func by_handle() -> Vector3:
	return pt(SCALE.x, WORK_Z)


func stand(i: int) -> Vector3:            # before one of the nine
	return pt(SHELF.x + STEP_M * (float(i) - 4.0), STAND_Z)


## The one he stands before, along the shelf; -1 when he is not there.
func before(p: Vector3) -> int:
	var q := _shelf.affine_inverse() * p
	if q.z < 0.1 or q.z > 1.6 or absf(q.x) > STEP_M * 4.0 + 0.6:
		return -1
	return clampi(roundi(q.x / STEP_M + 4.0), 0, N - 1)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "brother", "at": by_brother(), "text": word("look")}]
	if num("won") != 0:
		return [{"key": "settle", "at": by_brother(), "text": word("settle")}]
	var arms := those(ARMS)
	var out: Array = [{"key": "brother", "at": by_brother(), "reach": 1.1, "text": word("give", {"mark": mark(arms[0])}) if arms.size() == 1 else word("talk")}]
	for side: int in [LEFT, RIGHT]:
		var side_ := word("left" if side == LEFT else "right")
		if not arms.is_empty():
			out.append({"key": "pan%d" % side, "at": by_pan(side), "reach": 0.95, "text": word("lay", {"mark": mark(arms[0]), "side": side_})})
		elif not those(side).is_empty():
			out.append({"key": "pan%d" % side, "at": by_pan(side), "reach": 0.95, "text": word("lift", {"side": side_})})
	if num("used") < int(rule("weighings")) and num("dip") == 0:
		out.append({"key": "beam", "at": by_handle(), "reach": 0.9, "text": word("beam")})
	var i := before(me())
	if i >= 0:
		if where_(i) == SHELF_AT and arms.size() < MOST:
			out.append({"key": "take", "at": stand_by(), "reach": 0.9, "text": word("take", {"mark": mark(i)})})
		elif not arms.is_empty():
			out.append({"key": "back", "at": stand_by(), "reach": 0.9, "text": word("back")})
	return out


## Along the shelf the key is wherever he is.
func stand_by() -> Vector3:
	var q := _shelf.affine_inverse() * me()
	var to := _shelf * Vector3(q.x, 0.0, STAND_Z - SHELF.y)
	return Vector3(to.x, me().y, to.z)


func mark(i: int) -> String:
	return String((doc["marks"] as Array)[i])


func use(key: String) -> void:
	match key:
		"brother":
			_brother()
		"settle":
			_offer()
		"beam":
			_weigh()
		"take":
			var i := before(me())
			if i >= 0 and where_(i) == SHELF_AT:
				put("at%d" % i, ARMS)
				cue("take", stand(i), -2.0)
		"back":
			for i in those(ARMS):
				put("at%d" % i, SHELF_AT)
			cue("lay", _shelf.origin, -2.0)
		_:
			var side := int(key.right(1))
			var arms := those(ARMS)
			if not arms.is_empty():
				put("at%d" % arms[0], side)
			else:
				for i in those(side):
					put("at%d" % i, ARMS)
			cue("lay", by_pan(side), -2.0)
			put("dip", 0)
	_place()


func _brother() -> void:
	var arms := those(ARMS)
	if num("met") == 0:
		put("met", 1)
		show(word("met_title"), word("met_text"))
	elif arms.size() == 1:
		if arms[0] == odd():
			_found()
		else:
			_vain()
	else:
		ask(word("talk_title"), word("talk_text"), [{"id": "none", "text": word("say_none")}, {"id": "thumb", "text": word("say_thumb")}, {"id": "again", "text": word("say_again")}, {"id": "leave", "text": word("say_nothing")}])


func chose(c: String) -> void:
	match c:
		"again":
			show(word("met_title"), word("met_text"))
		"none":
			say("none")
		"thumb":
			if thumb():
				_found()
			else:
				say("thumb")
		"one", "other":
			end(c)


func _weigh() -> void:
	var l := those(LEFT)
	var r := those(RIGHT)
	var d := beam(l, r, odd(), int(rule("odd")))
	put("dip", d)
	put("used", num("used") + 1)
	_swing = time
	cue("beam", _scale.origin, 2.0)
	var with := {"side": word("left" if d == 1 else "right"), "rest": word("rest%d" % (int(rule("weighings")) - num("used")))}
	if l.is_empty() and r.is_empty():
		say("empty_level" if d == 3 else "empty_sinks", with)
	else:
		say("level" if d == 3 else "sinks", with)


func _vain() -> void:
	put("round", num("round") + 1)
	_all_back()
	cue("count", _shelf.origin, 0.0)
	pass_minutes(int(rule("minutes")))
	say("vain" if num("round") == 1 else "vain_more")


func _all_back() -> void:
	for i in N:
		put("at%d" % i, SHELF_AT)
	put("used", 0)
	put("dip", 0)


func _found() -> void:
	put("won", 1)
	put("dip", 0 if not thumb() else 3)
	cue("found", brother_at(), 0.0)
	_lay()
	_offer()


func _offer() -> void:
	ask(word("won_title"), word("won_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var how := String(end_row().get("stays", ""))
	carved("shelf", _shelf.origin, face, Vector2(3.1, 0.7), 1.6, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "shelf", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_shelf, "stops": [[Vector3(0.0, 0.3, 0.0), Vector3(5.7, 0.62, 0.46)]]})
		for e: float in [-1.0, 1.0]:
			c.flame(Vector3(e * 2.86, TOP_M + 0.24, 0.0), 0.09), true)
	for e in 2:
		lamp("candle%d" % e, _shelf * Vector3(-2.7 + 5.4 * float(e), TOP_M + 0.55, 0.4), "lamp", 1.1, 4.2)
	carved("post", _scale.origin, face, Vector2(0.7, 0.6), 2.9, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "post", Vector3.ZERO, Basis.IDENTITY, {"draw": _draw_post, "stops": [[Vector3(0.0, 1.0, 0.0), Vector3(0.2, 2.0, 0.2)]]}), true)
	lamp("lantern", _scale * Vector3(0.0, 1.66, -0.45), "lamp", 1.2, 4.5)
	carved("beam", _scale * Vector3(0.0, PIVOT_M, 0.0), face, Vector2(2.2, 0.3), 0.7, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "beam", Vector3(0.0, 0.25, 0.0), Basis.IDENTITY, {"solid": false, "draw": _draw_beam}))
	for s in 2:
		carved("pan%d" % s, _scale.origin, face, Vector2(0.6, 0.6), 1.7, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "pan", Vector3(0.0, 0.1, 0.0), Basis.IDENTITY, {"solid": false, "draw": _draw_pan}), false, s)
	_drawn = INF
	var rows: Array[Transform3D] = []
	rows.resize(N + (1 if how == "ten" else 0))
	rows.fill(_shelf)
	many("skulls", rows, Vector2(0.25, 0.25), 0.4, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "skull", Vector3.ZERO, Basis.IDENTITY.scaled(Vector3.ONE * 1.5), {"solid": false}), 0, true)
	if how == "oak":
		carved("oak", _seat(N), face, Vector2(0.25, 0.25), 0.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "oak", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_oak}))
	if int(end_row().get("mug", 0)) == 1:
		carved("mug", _seat(maxi(odd(), 0)), face, Vector2(0.2, 0.2), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "mug", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_mug}))
	var who: Dictionary = doc["brother"]
	no_folk("brother")
	var turned := StandIns.yaw_to(brother_at(), pt(SCALE.x + ARM, SCALE.y) if thumb() else pt(0.0, -0.2))
	if ended() == 0:
		if thumb() and num("won") != 0:   # now one sees it
			ghost("brother", who, brother_at(), turned)
		else:
			folk("brother", who, brother_at(), turned)
	if thumb() and how != "ten":          # the one sign that is there from the first: his supper, full to the brim, and a brown leaf lies on it
		carved("soup", pt(SCALE.x + ARM + 0.95, SCALE.y + 1.0), face, Vector2(0.3, 0.3), 0.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "soup", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_soup}))
	else:
		gone("soup")
	if how == "counts":                   # he goes on with it, before the shelf
		ghost("brother", who, pt(SHELF.x - 1.0, STAND_Z + 0.3), face + PI, "tally")
	_place()


## Where on the shelf the i-th lies; ten of them move up a little.
func _seat(i: int) -> Vector3:
	var x := STEP_M * (float(i) - 4.0)
	if String(end_row().get("stays", "")) in ["ten", "oak"] and i >= 8:
		x = 2.2 if i == 8 else 2.53
	return _shelf * Vector3(x, TOP_M, 0.02)


func _leans() -> float:                   # less than 0: the left end is down (he works with the shelf behind him: +x is on his left)
	return [0.0, -SINKS, SINKS, 0.0][num("dip")]


func _pan(side: int) -> Vector3:          # its middle, as the beam leans now
	var e := 1.0 if side == LEFT else -1.0
	return _scale * Vector3(e * ARM * cos(_tilt), PIVOT_M - HANG_M + e * ARM * sin(_tilt), 0.0)


func _place() -> void:
	if not has_thing("skulls"):
		return
	var how := String(end_row().get("stays", ""))
	for side: int in [LEFT, RIGHT]:
		get_thing("pan%d" % (side - 1)).global_position = _pan(side) - Vector3(0.0, 0.1, 0.0)
	var b := _scale.basis * Basis(Vector3.BACK, _tilt)
	get_thing("beam").global_transform = Transform3D(b, _scale * Vector3(0.0, PIVOT_M, 0.0) - b * Vector3(0.0, 0.25, 0.0))
	var k: Array[int] = [0, 0, 0, 0]
	for i in N:
		var place := where_(i) if ended() == 0 else int(SHELF_AT)
		if place == SHELF_AT:
			var turned := Basis(Vector3.UP, face + 0.08 * sin(float(i) * 2.7)) * Basis(Vector3.RIGHT, -0.16 if i == _nods else 0.0)
			var sunk := how == "gap" and i == maxi(odd(), 0)
			put_one("skulls", i, Transform3D(turned, _seat(i) + Vector3(0.0, -4.0 if sunk else (0.07 if i == _nods else 0.0), 0.0)))
		elif place != ARMS:
			var n := k[place]
			k[place] = n + 1
			var ring := Vector3.ZERO if those(place).size() == 1 else Vector3(sin(float(n) * 2.1), 0.0, cos(float(n) * 2.1)) * 0.2
			put_one("skulls", i, Transform3D(Basis(Vector3.UP, face + PI + ring.x), _pan(place) + Vector3(0.0, 0.05 + 0.22 * float(n / 3), 0.0) + ring.rotated(Vector3.UP, face)))
	if how == "ten":
		put_one("skulls", N, Transform3D(Basis(Vector3.UP, face - 0.25), _seat(N)))


func near(dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	var i := before(p) if num("met") != 0 and num("won") == 0 else -1
	if i >= 0 and where_(i) != SHELF_AT:
		i = -1
	var moved := i != _nods               # the one he stands before looks up at him
	_nods = i
	var since := time - _swing            # the beam sways, and comes to rest
	if num("dip") == 0 or num("won") != 0:
		_tilt = move_toward(_tilt, 0.0, dt * 0.25)
	else:
		_tilt = _leans() * (1.0 - exp(-since * 1.5) * cos(since * 4.0))
	if absf(_tilt - _drawn) > 0.002 or moved:
		_drawn = _tilt
		_place()
	var k := 0
	var l := looks()
	for q in those(ARMS):
		put_one("skulls", q, Transform3D(Basis(Vector3.UP, atan2(l.x, l.y)), p + Vector3(l.x * 0.42, 0.95 + 0.24 * float(k / 2), l.y * 0.42) + Vector3(l.y, 0.0, -l.x) * (0.13 - 0.26 * float(k % 2))))
		k += 1


# ------------------------------------------------------------------ how it is made

static func _draw_shelf(f: PoiFine, _more: Dictionary) -> void:
	for q in 7:                                        # piers, and between them long bones laid crosswise
		f.box(Vector3(-2.7 + 0.9 * float(q), 0.2, 0.0), Vector3(0.2, 0.68, 0.44), "stone", 0.92 + 0.06 * float(q % 2), Basis.IDENTITY, 0.96)
	f.box(Vector3(0.0, 0.24, -0.1), Vector3(5.4, 0.6, 0.1), "stone", 0.6)
	for q in 6:
		var x := -2.25 + 0.9 * float(q)
		for e: float in [-1.0, 1.0]:
			_long_bone(f, Vector3(x - 0.26 * e, 0.07, 0.06 + 0.04 * e), Vector3(x + 0.26 * e, 0.42, 0.06 + 0.04 * e))
	f.box(Vector3(0.0, 0.515, 0.0), Vector3(5.72, 0.05, 0.5), "stone", 0.75)
	f.box(Vector3(0.0, 0.55, 0.0), Vector3(5.86, 0.14, 0.58), "stone", 1.15, Basis.IDENTITY, 0.994)
	for q in N:
		_sign(f, q, Vector3(STEP_M * (float(q) - 4.0), 0.55, 0.291))
	for e: float in [-1.0, 1.0]:
		f.lathe(PackedVector2Array([Vector2(0.0, TOP_M), Vector2(0.07, TOP_M), Vector2(0.065, TOP_M + 0.02), Vector2(0.036, TOP_M + 0.03), Vector2(0.034, TOP_M + 0.2), Vector2(0.02, TOP_M + 0.21), Vector2(0.0, TOP_M + 0.19)]), 10, "bone", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(e * 2.86, 0.0, 0.0)))


static func _long_bone(f: PoiFine, a: Vector3, b: Vector3) -> void:
	f.pole(a, b, 0.02, 0.02, "bone", 0.95, 7)
	var y := (b - a).normalized()
	for end_: Vector3 in [a, b]:
		for e: float in [-1.0, 1.0]:
			f.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.026, -0.014), Vector2(0.026, 0.014), Vector2(0.0, 0.03)]), 7, "bone", 1.0, 1.0, Transform3D(Basis.IDENTITY, end_ + Vector3(-y.y, y.x, 0.0) * 0.022 * e))


## The nine signs cut into the edge, one under each.
static func _sign(f: PoiFine, i: int, at_: Vector3) -> void:
	var lines: Array = []                              # [x, y, long, turn]
	match i:
		0: lines = [[0.0, 0.0, 0.066, 0.0], [0.0, 0.0, 0.066, PI * 0.5]]
		1: lines = [[0.0, 0.0, 0.066, 0.0]]
		2: lines = [[0.0, 0.0, 0.02, 0.0], [0.0, 0.0, 0.02, PI * 0.5]]
		3:
			for q in 8:
				var a := TAU * float(q) / 8.0
				lines.append([sin(a) * 0.028, cos(a) * 0.028, 0.024, -a + PI * 0.5])
		4: lines = [[-0.02, 0.0, 0.066, 0.0], [0.02, 0.0, 0.066, 0.0]]
		5: lines = [[0.0, 0.0, 0.066, 0.0], [0.02, 0.028, 0.044, PI * 0.5]]
		6: lines = [[0.0, 0.0, 0.066, 0.0], [0.0, 0.0, 0.066, PI / 3.0], [0.0, 0.0, 0.066, -PI / 3.0]]
		7: lines = [[-0.045, 0.0, 0.045, -0.7], [-0.015, 0.0, 0.045, 0.7], [0.015, 0.0, 0.045, -0.7], [0.045, 0.0, 0.045, 0.7]]
		_: lines = [[-0.027, 0.0, 0.064, 0.0], [0.027, 0.0, 0.064, 0.0], [0.0, 0.027, 0.06, PI * 0.5], [0.0, -0.027, 0.06, PI * 0.5]]
	for l: Array in lines:
		f.box(at_ + Vector3(float(l[0]) * 1.6, float(l[1]) * 1.5, 0.0), Vector3(0.018, float(l[2]) * 1.55, 0.012), "bone", 1.2, Basis(Vector3.BACK, float(l[3])))


static func _draw_post(f: PoiFine, _more: Dictionary) -> void:
	f.box(Vector3(0.0, 0.02, 0.0), Vector3(0.9, 0.22, 0.6), "stone", 0.9, Basis.IDENTITY, 0.95)
	f.box(Vector3(0.0, 0.18, 0.0), Vector3(0.6, 0.12, 0.42), "stone", 1.1, Basis.IDENTITY, 0.95)
	f.lathe(PackedVector2Array([Vector2(0.14, 0.24), Vector2(0.15, 0.3), Vector2(0.085, 0.38), Vector2(0.07, 1.2), Vector2(0.1, 1.24), Vector2(0.1, 1.3), Vector2(0.066, 1.34), Vector2(0.055, 2.0), Vector2(0.09, 2.05), Vector2(0.09, 2.1), Vector2(0.0, 2.12)]), 14, "timber", 1.0)
	for e: float in [-1.0, 1.0]:                       # the fork the beam lies in, and a finger to read it by
		f.box(Vector3(0.0, 2.2, e * 0.075), Vector3(0.11, 0.26, 0.025), "iron", 1.1)      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 2.3, 0.075), Vector3(0.0, 2.62, 0.075), 0.02, 0.004, "gold", 1.1)      # theme-lint: ok (a palette role)
	f.box(Vector3(0.0, 1.66, -0.19), Vector3(0.1, 0.13, 0.1), "lamp", 1.1)      # a lantern on it, over the handle
	f.box(Vector3(0.0, 1.75, -0.19), Vector3(0.14, 0.05, 0.14), "iron", 1.0, Basis.IDENTITY, 0.5)      # theme-lint: ok (a palette role)
	f.box(Vector3(0.0, 1.58, -0.19), Vector3(0.13, 0.025, 0.13), "iron", 1.0)      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 1.86, -0.03), Vector3(0.0, 1.78, -0.19), 0.01, 0.01, "iron")      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 1.02, -0.06), Vector3(0.0, 1.06, -0.34), 0.02, 0.026, "iron", 1.2)      # theme-lint: ok (a palette role: the handle, on his side)


static func _draw_beam(f: PoiFine, _more: Dictionary) -> void:
	for e: float in [-1.0, 1.0]:
		f.pole(Vector3(0.0, 0.0, 0.0), Vector3(e * ARM, 0.0, 0.0), 0.06, 0.032, "timber", 1.15, 10)
		f.lathe(PackedVector2Array([Vector2(0.0, -0.05), Vector2(0.045, -0.04), Vector2(0.05, 0.0), Vector2(0.045, 0.04), Vector2(0.0, 0.05)]), 10, "iron", 1.1, 1.0, Transform3D(Basis.IDENTITY, Vector3(e * ARM, 0.0, 0.0)))      # theme-lint: ok (a palette role)
		f.box(Vector3(e * 0.55, 0.0, 0.0), Vector3(0.05, 0.13, 0.13), "iron", 1.1)      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 0.0, -0.12), Vector3(0.0, 0.0, 0.12), 0.035, 0.035, "iron", 1.2, 10)      # theme-lint: ok (a palette role)
	f.pole(Vector3(0.0, 0.05, -0.075), Vector3(0.0, 0.34, -0.075), 0.016, 0.004, "gold", 1.2)      # theme-lint: ok (a palette role)


static func _draw_pan(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.4, 0.05), Vector2(0.45, 0.1), Vector2(0.435, 0.105), Vector2(0.38, 0.07), Vector2(0.2, 0.03), Vector2(0.0, 0.03)]), 22, "gold", 0.62)      # theme-lint: ok (a palette role)
	for q in 3:
		var a := TAU * (float(q) + 0.25) / 3.0
		f.pole(Vector3(sin(a) * 0.43, 0.1, cos(a) * 0.43), Vector3(0.0, HANG_M - 0.02, 0.0), 0.009, 0.009, "rope", 1.0, 5)


## A head of oak, with hoops: a cooper made it.
static func _draw_oak(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.11, 0.09), Vector2(0.115, 0.17), Vector2(0.085, 0.25), Vector2(0.0, 0.27)]), 14, "plank", 0.95, 1.1)
	for y: float in [0.05, 0.215]:
		var r := 0.103 if y < 0.1 else 0.106
		f.lathe(PackedVector2Array([Vector2(r - 0.006, y - 0.012), Vector2(r + 0.006, y - 0.012), Vector2(r + 0.006, y + 0.012), Vector2(r - 0.006, y + 0.012)]), 14, "iron", 1.1, 1.1)      # theme-lint: ok (a palette role)
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.042, 0.155, 0.118), Vector3(0.028, 0.02, 0.012), "dark", 0.7)
		f.box(Vector3(e * 0.118, 0.14, 0.0), Vector3(0.018, 0.06, 0.04), "plank", 0.8)
	f.box(Vector3(0.0, 0.12, 0.13), Vector3(0.026, 0.05, 0.03), "plank", 1.1)
	f.box(Vector3(0.0, 0.082, 0.118), Vector3(0.06, 0.01, 0.01), "dark", 0.8)


static func _draw_mug(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.066, 0.01), Vector2(0.056, 0.13), Vector2(0.05, 0.14), Vector2(0.0, 0.14)]), 14, "plank", 0.9)
	f.lathe(PackedVector2Array([Vector2(0.063, 0.03), Vector2(0.07, 0.03), Vector2(0.069, 0.05), Vector2(0.062, 0.05)]), 14, "iron", 1.0)      # theme-lint: ok (a palette role)
	for t: Array in [[0.06, 0.035, 0.1, 0.045], [0.1, 0.045, 0.1, 0.1], [0.1, 0.1, 0.056, 0.11]]:
		f.pole(Vector3(t[0], t[1], 0.0), Vector3(t[2], t[3], 0.0), 0.009, 0.009, "plank", 0.8, 5)


static func _draw_soup(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.15, 0.08), Vector2(0.165, 0.11), Vector2(0.15, 0.11), Vector2(0.145, 0.1), Vector2(0.0, 0.1)]), 16, "roof", 1.5)
	f.lathe(PackedVector2Array([Vector2(0.145, 0.1), Vector2(0.0, 0.103)]), 16, "straw", 1.2)
	f.box(Vector3(0.0, 0.118, 0.0), Vector3(0.36, 0.012, 0.022), "timber", 1.6, Basis(Vector3.UP, 0.25))
	f.box(Vector3(0.05, 0.109, 0.07), Vector3(0.07, 0.006, 0.045), "rust", 1.3, Basis(Vector3.UP, 0.9), 0.5)
