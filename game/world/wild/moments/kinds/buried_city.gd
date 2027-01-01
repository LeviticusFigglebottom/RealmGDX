extends PlaceMoment
## The buried city: the market of the roofs. After dark seven hatches stand open in the sand in a round, and out of each comes a hand with a
## thing in it, and another with a slate, on which it has drawn what it would like for it. He begins with a pebble and goes from hatch to
## hatch; whoever has his thing on the slate takes it and gives him the other. Two hatches ask for the same thing at one place of the chain, and the one of them
## leads round to the pebble. In the middle is a small one that has nothing to give, and for what it wants all of this is done.
## Whoever runs is running over their ceilings, and the hatches fall shut for a while.
## Kept: `met`, `mine` (what he has in his hand: one more than its number in `goods`), `missed` (held out where it was not wanted).

const Room := preload("res://world/wild/moments/moment_room.gd")
const N := 7
const RING_M := 3.5                       # the hatches, round the small one
const STAND_M := 2.6
const SMALL_M := 0.75                     # he stands so far before the small one
const OPEN_DEG := 68.0

enum {PEBBLE, ONION, BELL, SHOE, CANDLE, LAMP, COMB, KEY, EGG, CUP, THIMBLE, LOAF, DOOR}

var mid_ := Vector3.INF
var face := 0.0
var _floor := INF
var _seats: Array[Transform3D] = []       # the hatches, +z to the middle; the last one is the small one
var _feet: Array[Vector3] = []            # where he stands before each
var _open: Array[float] = []              # how far each lid is open just now
var _shut_till := -1.0
var _hint := -1                           # the hatch that holds its light up for him
var _hint_till := 0.0
var _told := {}                           # the hatches he has been at
var _on := false


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = Room.beside(self, 4.4)
		face = StandIns.yaw_to(mid_, spot())
		_seats.clear()
		_feet.clear()
		var order: Array[int] = []        # no street has them in the order of anybody's wishes
		for i in N:
			order.append(i)
		for i in range(N - 1, 0, -1):
			var j := mini(int(draw01("seat%d" % i, false) * float(i + 1)), i)
			var was := order[i]
			order[i] = order[j]
			order[j] = was
		for i in N:
			var a := face + TAU * (float(order[i]) + 0.5) / float(N)      # a gap lies toward the mouth
			var out := Vector3(sin(a), 0.0, cos(a))
			_seats.append(Transform3D(Basis(Vector3.UP, a + PI), foot(mid_ + out * RING_M)))
			_feet.append(foot(mid_ + out * STAND_M))
		_seats.append(Transform3D(Basis(Vector3.UP, face), foot(mid_)))
		_feet.append(foot(mid_ + Vector3(sin(face), 0.0, cos(face)) * SMALL_M))
	_on = in_hours()
	_shut_till = -1.0
	_hint = -1
	if _open.is_empty():
		for i in N + 1:
			_open.append(_wide())
	_lay()


func hatches() -> Array:                  # [what it has, what it wants]
	return tale_row().get("hatches", doc["hatches"])


func wanted() -> int:                     # what the small hand wants
	return int(rule("wanted"))


func mine() -> int:
	return num("mine") - 1


func good(i: int) -> String:
	return String((doc["goods"] as Array)[i])


## What he has after he has held `has` out at a hatch; -1 when it is not wanted there.
static func trade(has: int, h: Array) -> int:
	return int(h[0]) if int(h[1]) == has else -1


## The fewest hatches from `has` to what the small hand wants: their numbers; [] when no way leads there.
static func way(has: int, hs: Array, want: int) -> Array:
	var row: Array = [[has, []]]
	var seen := {has: true}
	while not row.is_empty():
		var at_: Array = row.pop_front()
		if int(at_[0]) == want:
			return at_[1]
		for i in hs.size():
			var to := trade(int(at_[0]), hs[i])
			if to >= 0 and not seen.has(to):
				seen[to] = true
				row.append([to, (at_[1] as Array) + [i]])
	return []


## How far the hatches are to stand open now, 0 to 1.
func _wide() -> float:
	match String(end_row().get("id", "")):
		"one":
			return 1.0 if in_hours() else 0.0
		"other":
			return 0.0
	return 1.0 if in_hours() and time > _shut_till else 0.0


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or time <= _shut_till:
		return []
	if num("met") == 0 or not _on:
		return [{"key": "small", "at": _feet[N], "text": word("look" if _on else "look_day")}]
	var out: Array = [{"key": "small", "at": _feet[N], "reach": 1.0, "text": word("hold_out", {"mine": good(mine())}) if mine() == wanted() else word("look_slate")}]
	for i in N:
		var h: Array = hatches()[i]
		out.append({"key": "hatch%d" % i, "at": _feet[i], "reach": 1.0, "text": word("trade", {"has": good(int(h[0])), "wants": good(int(h[1])), "mine": good(mine())})})
	return out


func use(key: String) -> void:
	if not _on:
		say("by_day")
		cue("knock", _seats[N].origin, 0.0)
	elif key.begins_with("hatch"):
		_deal(int(key.right(1)))
	elif num("met") == 0:
		put("met", 1)
		put("mine", PEBBLE + 1)
		_hold()
		show(word("met_title"), word("met_text"))
	elif mine() == wanted():
		ask(word("offer_title"), word("offer_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}, {"id": "leave", "text": word("not_yet")}])
	else:
		say("small_wants")


func chose(c: String) -> void:
	if c in ["one", "other"] and mine() == wanted():
		end(c)


func _deal(i: int) -> void:
	var h: Array = hatches()[i]
	var to := trade(mine(), h)
	if to < 0:
		put("missed", mini(num("missed") + 1, 99))
		cue("no", _seats[i].origin, 0.0)
		if num("missed") == 1:
			say("wrong", {"wants": good(int(h[1]))})
		else:                             # somebody below calls across to where it is wanted
			say("wrong_more", {"mine": good(mine())})
			_hint = int(way(mine(), hatches(), wanted())[0]) if mine() != wanted() else N
			_hint_till = time + 25.0
		return
	var gave := good(mine())
	put("mine", to + 1)
	_hint = -1
	cue("deal", _seats[i].origin, 0.0)
	_hold()
	if to == PEBBLE:
		say("round")
	else:
		say("have_it" if to == wanted() else "got", {"gave": gave, "got": good(to)})


# ------------------------------------------------------------------ what is there

func _lay() -> void:
	var how := String(end_row().get("id", ""))
	var lit := _on and how != "other"
	for i in N + 1:
		var small := i == N
		var s := _seats[i]
		var turned := s.basis.get_euler().y
		carved("roof%d" % i, s.origin, turned, Vector2(1.45, 1.45) if not small else Vector2(0.6, 0.6), 1.9, func(c: PoiCanvas) -> void:
			_draw_roof(c, i, lit), false, i * 2 + int(lit))
		carved("lid%d" % i, s.origin, turned, Vector2(0.7, 0.8), 0.9, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "lid", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "k": 0.62 if small else 1.0, "draw": _draw_lid}), false, int(small))
		if ended() == 0 and _on:
			var h: Array = hatches()[i] if not small else [-1, wanted()]
			carved("arm%d" % i, s.origin, turned, Vector2(0.75, 0.75), 2.0, func(c: PoiCanvas) -> void:
				PoiFine.put(c, "arm", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "has": int(h[0]), "wants": int(h[1]), "i": i, "floury": tale == 1 and small, "small": small and tale == 0, "draw": _draw_arms}), false, hash([h, i, tale]))
		else:
			gone("arm%d" % i)
		if lit:
			lamp("shine%d" % i, s * Vector3(0.0, 0.75, 0.25), "lamp", 1.0, 3.0)
		else:
			gone("shine%d" % i)
		_set_lid(i)
	_hold()
	if int(end_row().get("door", 0)) == 1:      # it stands in the sand, in its frame, and goes nowhere
		carved("door", pt(0.0, -1.5), face + 0.25, Vector2(0.8, 0.6), 2.5, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "door", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": _draw_way_in}))
		if _on:
			lamp("hall", pt(0.0, -1.5) + Vector3(0.0, 1.3, 0.0) + _seats[N].basis.z * 0.5, "lamp", 1.3, 4.0)
		else:
			gone("hall")


func pt(x: float, z: float) -> Vector3:
	return foot(mid_ + Vector3(x, 0.0, z).rotated(Vector3.UP, face))


## What he has in his hand.
func _hold() -> void:
	var g := mine()
	if g < 0 or ended() != 0:
		gone("held")
		return
	carved("held", me() if me().is_finite() else mid_, face, Vector2(0.4, 0.3), 1.2, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "held", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "good": g, "draw": _draw_held}), false, g)


func _set_lid(i: int) -> void:
	var k := 0.62 if i == N else 1.0
	var hinge := Vector3(0.0, 0.17 * k, -0.36 * k)
	get_thing("lid%d" % i).global_transform = _seats[i] * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(OPEN_DEG) * _open[i]), hinge)
	var arm := get_thing("arm%d" % i)
	if arm != null:
		arm.visible = _open[i] > 0.25


func near(dt: float, p: Vector3) -> void:
	if in_hours() != _on:
		_on = in_hours()
		_lay()
	var flat_ := flat(p, mid_)
	if flat_ > 60.0:
		return
	for i in N + 1:
		var to := _wide()
		if _open[i] != to:                # one after another, and nobody slams his
			if ended() != 0 and i > 0 and absf(_open[i - 1] - to) > 0.5:
				continue
			_open[i] = move_toward(_open[i], to, dt * (1.6 if ended() == 0 else 0.9))
			_set_lid(i)
			if _open[i] == 0.0:
				cue("lid", _seats[i].origin, -4.0)
		var arm := get_thing("arm%d" % i)
		if arm != null:                   # a hand that is held up gets tired
			arm.global_position = _seats[i].origin + Vector3(0.0, 0.025 * sin(time * 1.3 + float(i) * 1.7) - 0.55 * (1.0 - _open[i]), 0.0)
		var l := get_thing("shine%d" % i) as OmniLight3D
		if l != null:
			l.light_energy = 1.0 if _hint != i else 2.6 + 0.8 * sin(time * 5.0)
	if _hint >= 0 and time > _hint_till:
		_hint = -1
	if ended() != 0 or not _on or num("met") == 0:
		return
	var held := get_thing("held")
	if held != null:
		var l2 := looks()
		var big := mine() == DOOR         # that one goes on his back
		held.global_transform = Transform3D(Basis(Vector3.UP, atan2(l2.x, l2.y)) * Basis(Vector3.RIGHT, 0.12 if big else 0.0), p + Vector3(l2.x, 0.0, l2.y) * (-0.34 if big else 0.45) + Vector3(0.0, 0.35 if big else 0.95, 0.0))
	if time > _shut_till:
		if flat_ < RING_M + 1.2 and legs() > rule("run_mps"):
			_shut_till = time + rule("shut_s")
			cue("lid", mid_, 2.0)
			say("ran")
			return
		for i in N:
			if not _told.has(i) and flat(p, _feet[i]) < 1.0:
				_told[i] = true
				say("h%d" % i)


# ------------------------------------------------------------------ how it is made

## What sticks out of the sand of a house: the last rows of its tiles, a frame with a light under it, and a chimney, a knob or a vane.
static func _draw_roof(c: PoiCanvas, i: int, lit: bool) -> void:
	PoiFine.put(c, "roof", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "i": i, "lit": lit, "small": i == N, "draw": _draw_tiles})


static func _draw_tiles(f: PoiFine, more: Dictionary) -> void:
	var k := 0.62 if bool(more["small"]) else 1.0
	for e: float in [-1.0, 1.0]:                       # the frame, and the light in it
		f.box(Vector3(e * 0.43, 0.06, 0.0) * k, Vector3(0.1, 0.22, 0.78) * k, "timber", 1.0)
		f.box(Vector3(0.0, 0.065, e * 0.36) * k, Vector3(0.96, 0.21, 0.1) * k, "timber", 1.12)
	f.box(Vector3(0.0, 0.03, 0.0) * k, Vector3(0.78, 0.08, 0.64) * k, "lamp" if bool(more["lit"]) else "dark", 1.25 if bool(more["lit"]) else 0.6)
	if bool(more["small"]):
		return
	for s: Array in [[-0.72, -0.68, 0.66, 0.3], [0.8, -0.74, 0.58, 0.33], [-0.3, -0.98, 0.9, 0.4], [0.35, -0.95, 0.85, 0.37], [0.74, -0.26, 0.5, 0.11], [-0.76, -0.22, 0.52, 0.1]]:      # sand blown against it, in soft heaps
		var w := float(s[2])
		var h := float(s[3])
		f.lathe(PackedVector2Array([Vector2(w, -0.02), Vector2(w * 0.8, h * 0.1), Vector2(w * 0.6, h * 0.34), Vector2(w * 0.42, h * 0.66), Vector2(w * 0.22, h * 0.92), Vector2(0.0, h)]), 30, "sand", 1.0, 0.5, Transform3D(Basis(Vector3.UP, 0.5 * (f.r01() - 0.5)), Vector3(float(s[0]), 0.0, float(s[1]))))
	var slope := Basis(Vector3.RIGHT, 0.5)
	for r in 3:                                        # tiles, one row over the other, up to the ridge
		for q in 6:
			var x := -0.8 + 0.32 * float(q) + (0.16 if r % 2 else 0.0)
			if x > 0.95:
				continue
			f.box(Vector3(x, 0.14 + 0.115 * float(r), -0.56 - 0.21 * float(r)), Vector3(0.3, 0.035, 0.28), "roof", 0.85 + 0.3 * f.r01(), slope * Basis(Vector3.BACK, 0.06 * (f.r01() - 0.5)))
	for q in 5:
		f.lathe(PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.08, 0.36)]), 8, "roof", 1.05 + 0.1 * float(q % 2), 0.8, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-0.56 + 0.36 * float(q), 0.46, -1.1)))
	match int(more["i"]) % 3:
		0:                                             # a chimney with its pot
			f.box(Vector3(0.55, 0.55, -1.02), Vector3(0.3, 0.6, 0.26), "stone", 0.95, Basis.IDENTITY, 0.96)
			f.box(Vector3(0.55, 0.87, -1.02), Vector3(0.38, 0.06, 0.34), "stone", 1.1)
			f.lathe(PackedVector2Array([Vector2(0.09, 0.9), Vector2(0.075, 1.12), Vector2(0.095, 1.14), Vector2(0.06, 1.14), Vector2(0.055, 1.0)]), 10, "roof", 0.9, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.55, 0.0, -1.02)))
		1:                                             # a knob that was high over the street once
			f.lathe(PackedVector2Array([Vector2(0.09, 0.44), Vector2(0.05, 0.56), Vector2(0.12, 0.68), Vector2(0.12, 0.76), Vector2(0.03, 0.9), Vector2(0.0, 1.12)]), 12, "gold", 0.8, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.0, -1.06)))      # theme-lint: ok (a palette role)
		_:                                             # a vane: a fish, and it has not turned for a long time
			f.pole(Vector3(0.45, 0.4, -1.06), Vector3(0.45, 1.1, -1.06), 0.016, 0.012, "iron")      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.06, -0.1), Vector2(0.075, 0.02), Vector2(0.02, 0.17), Vector2(0.075, 0.26), Vector2(0.0, 0.22)]), 8, "gold", 0.9, 0.3, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.45, 1.13, -1.06)))      # theme-lint: ok (a palette role)


## Its boards, drawn from the hinge on.
static func _draw_lid(f: PoiFine, more: Dictionary) -> void:
	var k := float(more["k"])
	for q in 5:
		f.box(Vector3(-0.38 + 0.19 * float(q), 0.02, 0.36) * k, Vector3(0.18, 0.04, 0.76) * k, "plank", 0.85 + 0.25 * f.r01())
	for z: float in [0.12, 0.6]:
		f.box(Vector3(0.0, 0.048, z) * k, Vector3(0.9, 0.025, 0.09) * k, "timber", 0.9)
	f.lathe(PackedVector2Array([Vector2(0.05, -0.01), Vector2(0.065, 0.0), Vector2(0.05, 0.01), Vector2(0.038, 0.0), Vector2(0.05, -0.01)]), 12, "iron", 1.2, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.07, 0.66) * k))      # theme-lint: ok (a palette role)


## Two arms out of the light: the one holds up what there is, the other a slate with what it is to cost.
static func _draw_arms(f: PoiFine, more: Dictionary) -> void:
	var i := int(more["i"])
	var child := bool(more["small"])
	var floury := bool(more["floury"])
	var k := 0.66 if child else 1.0
	var sleeve: String = ["cloth", "canvas", "hide", "door", "rope", "feather", "cloth", "canvas"][i]
	var skin := "bone" if floury else "hide"
	var tone := 1.3 if floury else 1.35 + 0.12 * float(i % 4)
	var tight := i == N                                # the small one's frame
	var palm := Vector3(0.13 if tight else 0.24, 0.56 * k, 0.2)
	_arm(f, Vector3(0.08 if tight else 0.2, 0.0, 0.0), palm, sleeve, skin, tone, k)
	for q in 4:                                        # the fingers, half closed round it
		var a := -1.0 + 0.5 * float(q)
		var root := palm + Vector3(sin(a) * 0.055, 0.012, cos(a) * 0.055) * k
		var knuckle := root + Vector3(sin(a) * 0.04, 0.045, cos(a) * 0.04) * k
		f.pole(root, knuckle, 0.016 * k, 0.014 * k, skin, tone, 6)
		f.pole(knuckle, knuckle + Vector3(-sin(a) * 0.006, 0.04, -cos(a) * 0.006) * k, 0.014 * k, 0.01 * k, skin, tone * 1.05, 6)
	f.pole(palm + Vector3(-0.05, 0.0, -0.02) * k, palm + Vector3(-0.1, 0.06, 0.0) * k, 0.017 * k, 0.012 * k, skin, tone, 6)
	var was := f.t
	if int(more["has"]) >= 0:
		f.t = was * Transform3D(Basis(Vector3.UP, 0.25).scaled(Vector3.ONE * (1.25 if int(more["has"]) != DOOR else 1.0)), palm + Vector3(0.0, 0.03, 0.0))
		_good(f, int(more["has"]), false)
		f.t = was
	var at_ := Vector3(-0.15 if tight else -0.24, 0.5 * k, 0.14)
	_arm(f, Vector3(-0.1 if tight else -0.22, 0.0, 0.0), at_ + Vector3(0.0, -0.06, 0.0) * k, sleeve, skin, tone, k)
	var size := 0.8 if tight else 1.0
	f.t = was * Transform3D((Basis(Vector3.UP, 0.18) * Basis(Vector3.RIGHT, -0.5)).scaled(Vector3.ONE * size), at_)
	f.box(Vector3(0.0, 0.2, -0.012), Vector3(0.36, 0.42, 0.018), "dark", 0.42)      # the slate, in its frame
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.19, 0.2, 0.0), Vector3(0.034, 0.47, 0.05), "plank", 1.5)
		f.box(Vector3(0.0, 0.2 + e * 0.222, 0.0), Vector3(0.35, 0.034, 0.05), "plank", 1.35)
	for q in 3:
		f.pole(Vector3(-0.05 + 0.045 * float(q), -0.05, 0.012), Vector3(-0.05 + 0.045 * float(q), 0.03, 0.016), 0.015, 0.011, skin, tone, 6)
	var what := int(more["wants"])
	var own := f.t
	var big := 1.3 if what != DOOR else 0.36
	if what in [PEBBLE, THIMBLE]:
		big = 1.6
	f.t = own * Transform3D(Basis.IDENTITY.scaled(Vector3(big, big, 0.06)), Vector3(0.0, 0.07 if what not in [PEBBLE, EGG, THIMBLE] else 0.13, 0.002))
	_good(f, what, true)
	f.t = was


static func _arm(f: PoiFine, from: Vector3, palm: Vector3, sleeve: String, skin: String, tone: float, k: float) -> void:
	var wrist := palm + Vector3(0.0, -0.07, -0.03) * k
	var cuff := from.lerp(wrist, 0.62)
	f.pole(from, cuff, 0.062 * k, 0.072 * k, sleeve, 1.9, 10)
	f.pole(cuff - (wrist - from).normalized() * 0.03, cuff + (wrist - from).normalized() * 0.012, 0.076 * k, 0.078 * k, sleeve, 1.4, 10)
	f.pole(cuff, wrist, 0.036 * k, 0.028 * k, skin, tone * 0.95, 8)
	f.pole(wrist, palm + Vector3(0.0, -0.012, 0.0), 0.03 * k, 0.05 * k, skin, tone, 8)
	f.lathe(PackedVector2Array([Vector2(0.0, -0.014), Vector2(0.056, -0.01), Vector2(0.06, 0.008), Vector2(0.0, 0.014)]), 10, skin, tone * 1.05, 0.9, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), palm))


static func _draw_held(f: PoiFine, more: Dictionary) -> void:
	f.t = f.t * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3.ZERO)
	_good(f, int(more["good"]), false)


## The goods, each as broad as a hand, its side to +z; `chalk`: as it is drawn on a slate, one flat shape with a few lines in it.
static func _good(f: PoiFine, what: int, chalk: bool) -> void:
	var ro := func(role: String) -> String: return "bone" if chalk else role
	var li := func(role: String) -> String: return "dark" if chalk else role
	var b := 1.25 if chalk else 1.0
	match what:
		PEBBLE:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.008), Vector2(0.058, 0.03), Vector2(0.04, 0.054), Vector2(0.0, 0.062)]), 12, ro.call("stone"), 1.3 * b, 0.8)
			if not chalk:
				f.lathe(PackedVector2Array([Vector2(0.056, 0.022), Vector2(0.06, 0.03), Vector2(0.053, 0.038)]), 12, "bone", 1.1, 0.8)
		ONION:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.015), Vector2(0.078, 0.055), Vector2(0.06, 0.1), Vector2(0.018, 0.13), Vector2(0.012, 0.16), Vector2(0.0, 0.16)]), 14, ro.call("roof"), 1.35 * b)
			for q in 3:
				f.pole(Vector3(0.0, 0.14, 0.0), Vector3(-0.05 + 0.05 * float(q), 0.235 - 0.02 * absf(float(q) - 1.0), 0.0), 0.009, 0.004, ro.call("moss"), 1.4 * b, 5)
			if chalk:
				for e: float in [-1.0, 1.0]:
					f.pole(Vector3(e * 0.01, 0.12, 0.09), Vector3(e * 0.034, 0.03, 0.09), 0.004, 0.004, "dark", 0.8, 4)
		BELL:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.075, 0.03), Vector2(0.09, 0.02), Vector2(0.066, 0.07), Vector2(0.056, 0.13), Vector2(0.03, 0.165), Vector2(0.0, 0.17)]), 16, ro.call("gold"), 1.0 * b)      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.012), Vector2(0.014, 0.034), Vector2(0.0, 0.04)]), 8, ro.call("iron"), 1.0 * b)      # theme-lint: ok (a palette role)
			f.pole(Vector3(0.0, 0.16, 0.0), Vector3(0.0, 0.25, 0.0), 0.014, 0.018, ro.call("timber"), b, 8)
		SHOE:
			f.box(Vector3(0.0, 0.01, 0.0), Vector3(0.21, 0.02, 0.07), ro.call("timber"), 0.8 * b)
			f.lathe(PackedVector2Array([Vector2(0.0, -0.09), Vector2(0.03, -0.075), Vector2(0.036, 0.0), Vector2(0.03, 0.075), Vector2(0.0, 0.1)]), 10, ro.call("door"), 1.1 * b, 1.0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, 0.045, 0.0)))
			f.box(Vector3(0.055, 0.09, 0.0), Vector3(0.085, 0.1, 0.064), ro.call("door"), 1.1 * b, Basis.IDENTITY, 1.1)
			f.box(Vector3(0.055, 0.145, 0.0), Vector3(0.07, 0.006, 0.05), "dark", 0.7)
			f.pole(Vector3(-0.02, 0.078, 0.034), Vector3(0.02, 0.1, 0.036), 0.006, 0.006, li.call("bone"), 1.0, 4)
		CANDLE:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.085, 0.02), Vector2(0.04, 0.014), Vector2(0.03, 0.04), Vector2(0.0, 0.04)]), 14, ro.call("iron"), 1.2 * b)      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.026, 0.03), Vector2(0.025, 0.17), Vector2(0.018, 0.178), Vector2(0.0, 0.172)]), 10, ro.call("bone"), 1.3)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.185), Vector2(0.014, 0.2), Vector2(0.008, 0.225), Vector2(0.0, 0.245)]), 8, ro.call("ember"), 1.2)
		LAMP:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.045, 0.02), Vector2(0.085, 0.05), Vector2(0.08, 0.085), Vector2(0.03, 0.1), Vector2(0.0, 0.1)]), 14, ro.call("gold"), 1.15 * b, 0.8)      # theme-lint: ok (a palette role)
			f.pole(Vector3(-0.06, 0.06, 0.0), Vector3(-0.14, 0.095, 0.0), 0.03, 0.016, ro.call("gold"), 1.15 * b, 8)      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.018, 0.12), Vector2(0.01, 0.15), Vector2(0.0, 0.18)]), 8, ro.call("ember"), 1.5, 1.0, Transform3D(Basis.IDENTITY, Vector3(-0.142, 0.0, 0.0)))
			for q in 7:                                # its ring
				var a0 := -1.3 + 2.6 * float(q) / 7.0
				var a1 := -1.3 + 2.6 * float(q + 1) / 7.0
				f.pole(Vector3(0.08 + cos(a0) * 0.045, 0.07 + sin(a0) * 0.045, 0.0), Vector3(0.08 + cos(a1) * 0.045, 0.07 + sin(a1) * 0.045, 0.0), 0.009, 0.009, ro.call("gold"), 1.0 * b, 5)      # theme-lint: ok (a palette role)
		COMB:
			f.box(Vector3(0.0, 0.14, 0.0), Vector3(0.2, 0.05, 0.016), ro.call("bone"), 1.1 * b)
			for q in 9:
				if q != 5:
					f.box(Vector3(-0.09 + 0.0225 * float(q), 0.075, 0.0), Vector3(0.011, 0.1, 0.012), ro.call("bone"), b, Basis.IDENTITY, 1.3)
		KEY:
			f.pole(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.15, 0.0), 0.011, 0.012, ro.call("iron"), 1.9 * b, 8)      # theme-lint: ok (a palette role)
			for q in 10:
				var a := TAU * float(q) / 10.0
				var a1 := TAU * float(q + 1) / 10.0
				f.pole(Vector3(sin(a) * 0.045, 0.195 + cos(a) * 0.045, 0.0), Vector3(sin(a1) * 0.045, 0.195 + cos(a1) * 0.045, 0.0), 0.011, 0.011, ro.call("iron"), 1.9 * b, 6)      # theme-lint: ok (a palette role)
			for q in 2:
				f.box(Vector3(0.032, 0.014 + 0.034 * float(q), 0.0), Vector3(0.05, 0.016, 0.014), ro.call("iron"), 1.9 * b)      # theme-lint: ok (a palette role)
		EGG:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.038, 0.01), Vector2(0.056, 0.045), Vector2(0.046, 0.088), Vector2(0.022, 0.116), Vector2(0.0, 0.122)]), 14, ro.call("egg"), 1.15 * b)
		CUP:
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.04, 0.014), Vector2(0.066, 0.05), Vector2(0.076, 0.125), Vector2(0.066, 0.125), Vector2(0.056, 0.05), Vector2(0.0, 0.03)]), 16, ro.call("wall"), 1.1 * b)
			f.lathe(PackedVector2Array([Vector2(0.0715, 0.085), Vector2(0.077, 0.087), Vector2(0.077, 0.1), Vector2(0.073, 0.1)]), 16, li.call("door"), 1.0)
			for s: Array in [[0.066, 0.1, 0.115, 0.095], [0.115, 0.095, 0.115, 0.055], [0.115, 0.055, 0.06, 0.04]]:
				f.pole(Vector3(s[0], s[1], 0.0), Vector3(s[2], s[3], 0.0), 0.01, 0.01, ro.call("wall"), b, 6)
		THIMBLE:
			f.lathe(PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.046, 0.004), Vector2(0.044, 0.014), Vector2(0.038, 0.016), Vector2(0.03, 0.07), Vector2(0.018, 0.082), Vector2(0.0, 0.084)]), 14, ro.call("gold"), 1.1 * b)      # theme-lint: ok (a palette role)
			for r in 3:
				for q in 5:
					var a := -0.8 + 0.4 * float(q)
					var wide := 0.0375 - 0.0025 * float(r)
					f.box(Vector3(sin(a) * wide, 0.028 + 0.015 * float(r), cos(a) * wide), Vector3(0.005, 0.005, 0.005), "dark", 0.8)
		LOAF:
			var was := f.t
			if not chalk:                              # held so that one sees the cross
				f.t = was * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0.0, 0.05, 0.0))
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.125, 0.03), Vector2(0.105, 0.075), Vector2(0.05, 0.1), Vector2(0.0, 0.105)]), 16, ro.call("straw"), 0.8 * b)
			for e: float in [-1.0, 1.0]:               # a cross cut in it
				f.box(Vector3(0.0, 0.1, 0.0) if not chalk else Vector3(0.0, 0.06, 0.1), Vector3(0.13, 0.016, 0.016), li.call("bone"), 1.1, Basis(Vector3.UP if not chalk else Vector3.BACK, e * 0.78))
			f.t = was
		_:                                             # the door, and that one is no handful
			for q in 4:
				f.box(Vector3(-0.19 + 0.126 * float(q), 0.48, 0.0), Vector3(0.12, 0.95, 0.03), ro.call("plank"), (0.9 + 0.12 * float(q % 2)) * (b if not chalk else 1.2))
			for y: float in [0.16, 0.8]:
				f.box(Vector3(0.0, y, 0.022), Vector3(0.5, 0.06, 0.016), li.call("iron"), 1.0)      # theme-lint: ok (a palette role)
			f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.008), Vector2(0.026, 0.03), Vector2(0.0, 0.045)]), 8, li.call("gold"), 1.2, 1.0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.18, 0.47, 0.015)))      # theme-lint: ok (a palette role)


## The door in the sand, ajar; behind it there is a light, and round behind it there is only its other side.
static func _draw_way_in(f: PoiFine, _more: Dictionary) -> void:
	for e: float in [-1.0, 1.0]:
		f.box(Vector3(e * 0.56, 1.0, 0.0), Vector3(0.14, 2.2, 0.2), "timber", 1.0)
	f.box(Vector3(0.0, 2.13, 0.0), Vector3(1.34, 0.16, 0.24), "timber", 1.15)
	f.box(Vector3(0.0, 0.03, 0.06), Vector3(1.2, 0.1, 0.36), "stone", 1.0)
	f.box(Vector3(0.0, 1.07, -0.05), Vector3(0.98, 1.98, 0.02), "lamp", 0.95)      # the hall
	for q in 3:                                        # with coats
		f.box(Vector3(-0.32 + 0.2 * float(q), 1.25, -0.032), Vector3(0.15, 0.62 - 0.1 * float(q % 2), 0.015), ["cloth", "hide", "door"][q], 0.8, Basis.IDENTITY, 0.55)
	var was := f.t
	f.t = was * Transform3D(Basis(Vector3.UP, 0.85).scaled(Vector3(1.9, 2.06, 1.4)), Vector3(0.49, 0.08, 0.1)) * Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.0, 0.0))
	_good(f, DOOR, false)
	f.t = was
