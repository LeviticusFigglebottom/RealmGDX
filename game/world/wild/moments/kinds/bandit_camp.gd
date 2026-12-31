extends PlaceMoment
## The bandit camp: the school. Outside the gap, off the road, hangs a coat with bells on its seams from the arm of a post, and turns, now this
## way and now that. It has seven pockets. He stands before it and does not move his feet, and takes when a pocket with something in it
## stands open right before him; he does not go to the pocket, the pocket comes to him. A step, or a hand in plain cloth, and all the bells
## ring, and the last thing goes back. Five of the seven, and he has learned something.
## Kept: `met`, `got` (a bit for each pocket that is his), `last` (the pocket he had last, and one), `rings` (how often it rang).

const POCKETS := 7
const WANTS := 5
const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")      # (its `role`: a dye by its own name)
const COAT_K := 0.3333                    # the coat is drawn three times as large and set down small: a voxel of it is two fingers wide
const COAT_UP := 0.42                     # its hem over the ground
const KEG_K := 0.4
const ARM_M := 1.15                       # the post stands so far to the side of the coat: from the front one sees the arm that it hangs from

var coat := Vector3.INF                   # the post's foot; the coat hangs before it
var angle := 0.0                          # how far it has turned
var turns := 1.0                          # and which way, and how fast it does just now
var stands_s := 0.0                       # so long he has stood still at it
var _hang := Vector3.ZERO                 # the middle of the coat, on the ground
var _back := Vector3.ZERO                 # from the coat to the camp
var _learns := false                      # he has begun: his feet are watched
var _stood := Vector3.ZERO
var _rest := 0.0                          # after a ring nobody counts, for a moment
var _was := 0                             # what it was drawn from
var _night := false
var _floor := INF


func ready() -> void:
	if coat == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		var away := int(state().get("cleared_until", -1)) >= day()      # nobody is at home: he hangs it farther down the road
		_hang = way_out(at(0.0, half.y), doc["far_m"] if away else doc["out_m"], [0.45, -0.45, 0.8, -0.8, 0.2, -0.2])
		var b := at(0.0, 0.0) - _hang
		_back = Vector3(b.x, 0.0, b.z).normalized()
		coat = _land(_hang - _back.cross(Vector3.UP) * ARM_M + _back * 0.25)
	_learns = false
	stands_s = 0.0
	_rest = 0.0
	_night = not in_hours()
	_lay()


func _land(q: Vector3) -> Vector3:
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


func stand() -> Vector3:                  # where one stands before it
	return _land(_hang - _back * 1.15)


func keg() -> Vector3:
	return _land(_hang + _back.cross(Vector3.UP) * 2.1 + _back * 0.2)


func has(q: int) -> bool:                 # that pocket is his already
	return num("got") & (1 << q) != 0


func count() -> int:
	var n := 0
	for q in POCKETS:
		n += int(has(q))
	return n


## Which full pocket stands right before a point (-1: none).
func before(p: Vector3) -> int:
	var to := atan2(p.x - _hang.x, p.z - _hang.z)
	for q in POCKETS:
		if not has(q) and absf(angle_difference(angle + TAU * float(q) / float(POCKETS), to)) < rule("wide_rad"):
			return q
	return -1


# ------------------------------------------------------------------ what hangs there

func _lay() -> void:
	var face := atan2(-_back.x, -_back.z)
	var how := String(end_row().get("stays", ""))
	var arm := _hang - coat
	thing("post", coat, atan2(arm.x, arm.z), Vector2(0.7, 1.6), 3.2, _draw_post.bind(how), true, hash(how))
	_low("keg", keg(), face, Vector2(1.1, 1.1), 2.8, _draw_keg.bind(how), hash(how), KEG_K)
	_was = num("got") + (1000 if ended() != 0 else 0)
	_hang_coat()
	for n: String in ["master", "lad"]:
		no_folk(n)
	if _night or int(end_row().get("alone", 0)) != 0:
		return
	var p := _land(keg() + _back.cross(Vector3.UP) * 0.75)
	folk("master", doc["master"], p, StandIns.yaw_to(p, stand()))
	if bool(tale_row().get("lad", false)) and ended() == 0:
		var q := _land(p + _back.cross(Vector3.UP) * 0.9 - _back * 0.5)
		folk("lad", doc["lad"], q, StandIns.yaw_to(q, stand()))


## A thing drawn large and set down small.
func _low(name: String, p: Vector3, turn: float, half_m: Vector2, high: float, draw: Callable, sig: int, k: float) -> void:
	thing(name, p, turn, half_m, high, draw, false, sig).scale = Vector3.ONE * k


func _hang_coat() -> void:
	_low("coat", _land(_hang) + Vector3(0.0, COAT_UP, 0.0), angle, Vector2(2.3, 2.0), 7.2, _draw_coat.bind(num("got"), ended() != 0), _was, COAT_K)


## A young tree with the bark off, dug in askew, and an arm on it. The rope from the arm turns with the coat.
static func _draw_post(c: PoiCanvas, how: String) -> void:
	bar(c, "deadwood", Vector3(0.0, -0.2, -0.3), Vector3(0.0, 2.95, 0.0), 1)
	bar(c, "deadwood", Vector3(0.0, 2.7, -0.25), Vector3(0.0, 2.8, 1.3), 1)
	bar(c, "deadwood", Vector3(0.0, 2.05, -0.05), Vector3(0.0, 2.7, 0.65), 1)
	for q in 5:
		lump(c, "rubble", Vector3(0.28 * sin(float(q) * 1.26), 0.04, -0.3 + 0.28 * cos(float(q) * 1.26)), Vector3(0.16, 0.13, 0.16), 0.2)
	if how == "loaf":                          # in a cloth, by the post
		lump(c, "canvas", Vector3(0.45, 0.04, 0.3), Vector3(0.3, 0.07, 0.26), 0.1)
		lump(c, "crop", Vector3(0.45, 0.16, 0.3), Vector3(0.22, 0.13, 0.15), 0.0)


## Staves, two hoops and a lid.
static func _draw_keg(c: PoiCanvas, how: String) -> void:
	D.role(c, "hoop", ["ashlar"])
	for y in 15:
		var rad := 5.6 + 1.5 * sin(PI * (float(y) + 0.5) / 15.0)
		for k in range(-8, 9):
			for i in range(-8, 9):
				var d := Vector2(i, k).length()
				if d > rad:
					continue
				var stave := int(floorf((atan2(float(i), float(k)) + PI) / TAU * 14.0))
				var what := "hide" if stave % 2 == 0 else "plank"
				if d > rad - 1.1 and (y == 3 or y == 11):
					what = "hoop"
				elif y == 14:
					what = "plank" if posmod(i, 4) != 0 else "logwall"
				c.fill(what, c.cx + i, c.gy + y, c.cz + k, c.cx + i, c.gy + y, c.cz + k)
	if how == "sign":
		box(c, "plank", Vector3(-0.8, 1.9, -0.2), Vector3(0.8, 2.75, 0.0))
		for y2: float in [2.1, 2.35, 2.55]:
			box(c, "bone", Vector3(-0.6, y2, 0.0), Vector3(0.6 if y2 > 2.2 else 0.1, y2 + 0.1, 0.13))


## How wide the coat is at a height (0 its hem, 1 its shoulders): to the side and to the front, in its own large metres.
static func _girth(u: float) -> Vector2:
	if u > 0.84:                               # the shoulders fall off to the neck
		var v := (u - 0.84) / 0.16
		return Vector2(lerpf(1.2, 0.42, v * v), lerpf(0.62, 0.36, v))
	return Vector2(lerpf(1.32, 0.86, minf(u / 0.55, 1.0)) if u < 0.55 else lerpf(0.86, 1.2, (u - 0.55) / 0.29), lerpf(1.2, 0.72, minf(u / 0.55, 1.0)) if u < 0.55 else lerpf(0.72, 0.62, (u - 0.55) / 0.29))


## A big man's long coat on a hanger, on a rope: a collar, sleeves that hang down empty, a red lining where it falls open, bells of brass
## along the hem, the sleeves and the front. A pocket that is still full gapes, with something bright in it; an empty one is buttoned.
static func _draw_coat(c: PoiCanvas, got: int, still: bool) -> void:
	D.role(c, "coat", ["woad"])
	D.role(c, "lining", ["madder"])
	D.role(c, "brass", ["saffron"])
	D.role(c, "flap", ["tunic"])
	const TALL := 4.0
	var rows := c.vn(TALL)
	for y in rows:
		var u := (float(y) + 0.5) / float(rows)
		var g := _girth(u) / S
		for k in range(-ceili(g.y), ceili(g.y) + 1):
			for i in range(-ceili(g.x), ceili(g.x) + 1):
				var e := Vector2(float(i) / g.x, float(k) / g.y).length()
				if e > 1.0 or e < 0.74 and u < 0.95:
					continue
				var front := k > 0 and absf(float(i)) < 1.0 + 3.4 * maxf(0.45 - u, 0.0) + 3.0 * maxf(u - 0.8, 0.0) * 5.0
				if front and e > 0.88:
					continue                   # it falls open below, and at the neck
				c.fill("lining" if e < 0.88 else "coat", c.cx + i, c.gy + y, c.cz + k, c.cx + i, c.gy + y, c.cz + k)
	for s: float in [-1.0, 1.0]:                 # sleeves, and the collar's two ends
		var a := Vector3(s * 1.12, TALL * 0.9, 0.0)
		var b := Vector3(s * 1.78, TALL * 0.4, 0.12)
		for q in 34:
			var t := float(q) / 33.0
			lump(c, "coat" if t < 0.88 else "lining", a.lerp(b, t) + Vector3(s * 0.12 * sin(t * PI), 0.0, 0.0), Vector3(0.27, 0.16, 0.29), 0.0)
		for q in 3:
			lump(c, "brass", b + Vector3(s * 0.05 - 0.2 + 0.2 * float(q), -0.24, 0.06), Vector3(0.1, 0.12, 0.1), 0.0)
		bar(c, "coat", Vector3(s * 0.42, TALL + 0.05, -0.1), Vector3(s * 0.2, TALL - 0.35, 0.5), 2)
	bar(c, "deadwood", Vector3(-0.9, TALL - 0.16, 0.0), Vector3(0.9, TALL - 0.16, 0.0), 2)      # the hanger
	bar(c, "rope", Vector3(0.0, TALL - 0.1, 0.0), Vector3(0.0, 7.1, 0.0), 2)
	for q in 16:                               # bells at the hem
		var a2 := TAU * (float(q) + 0.5) / 16.0
		lump(c, "brass", Vector3(sin(a2) * 1.28, 0.02 if q % 2 == 0 else 0.1, cos(a2) * 1.16), Vector3(0.12, 0.13, 0.12), 0.0)
	for q in 4:                                # and down the front
		var g2 := _girth(0.36 + 0.13 * float(q))
		lump(c, "brass", Vector3(0.26, TALL * (0.36 + 0.13 * float(q)), g2.y * 0.98), Vector3(0.1, 0.1, 0.09), 0.0)
	for q in POCKETS:
		var a3 := TAU * float(q) / float(POCKETS)
		var full := got & (1 << q) == 0 and not still
		var g3 := _girth(0.2)
		var way := Vector3(sin(a3), 0.0, cos(a3))
		var out_ := 1.0 / Vector2(way.x / g3.x, way.z / g3.y).length()
		var side := Vector3(way.z, 0.0, -way.x)
		for w in range(-2, 3):                 # a patch with a flap: closed it lies flat, open it stands off
			for h in 6:
				var at_ := way * (out_ + (0.06 if not full else 0.1 + 0.03 * float(h))) + side * 0.115 * float(w) + Vector3(0.0, 0.46 + 0.125 * float(h), 0.0)
				var v := _vox(c, at_)
				c.fill("hide" if full else "flap", int(v.x), int(v.y), int(v.z), int(v.x), int(v.y), int(v.z))
		if full:
			lump(c, "lamp", way * (out_ + 0.16) + Vector3(0.0, 1.24, 0.0), Vector3(0.2, 0.17, 0.2), 0.0)
		else:
			lump(c, "brass", way * (out_ + 0.13) + Vector3(0.0, 0.8, 0.0), Vector3(0.08, 0.08, 0.08), 0.0)
	if still:                                  # his mark in it: a small white hand
		lump(c, "bone", Vector3(-0.42, TALL * 0.72, 0.6), Vector3(0.15, 0.17, 0.1), 0.0)
		for x: float in [-0.52, -0.42, -0.32]:
			bar(c, "bone", Vector3(x, TALL * 0.72, 0.64), Vector3(x, TALL * 0.72 + 0.3, 0.64), 1)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if count() >= WANTS:
		return [{"key": "five", "at": stand(), "reach": 2.0, "text": word("five")}]
	if _learns:
		return [{"key": "grab", "at": stand(), "reach": 2.2, "text": word("grab")}]
	return [{"key": "look", "at": stand(), "reach": 1.6, "text": word("look" if num("met") == 0 else "again")}]


func use(key: String) -> void:
	match key:
		"look":
			if not in_hours():
				say("by_night")
			elif num("met") == 0:
				ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])
			else:
				_begin()
		"grab":
			_grab()
		"five":
			_question()


func chose(id_c: String) -> void:
	if id_c == "go" and count() < WANTS:
		put("met", 1)
		_begin()
	elif id_c in ["one", "other"] and count() >= WANTS:
		end(id_c)


func _question() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func _begin() -> void:
	_learns = true
	stands_s = 0.0
	_rest = 0.0
	say("begins" if num("rings") == 0 else "begins_on")


func _grab() -> void:
	if _rest > 0.0:
		return
	var q := before(me())
	if q < 0:
		_ring("cloth")
		return
	put("got", num("got") | (1 << q))
	put("last", q + 1)
	_rest = 0.35
	cue("take", _hang, -8.0)
	_redraw()
	say("got%d" % count())
	if count() >= WANTS:
		_learns = false
		_question()


func _redraw() -> void:
	_was = num("got")
	_hang_coat()


## All its bells; the thing he had last goes back into its pocket.
func _ring(why: String) -> void:
	put("rings", mini(num("rings") + 1, 99))
	var back := num("last") > 0 and has(num("last") - 1)
	if back:
		put("got", num("got") & ~(1 << (num("last") - 1)))
		put("last", 0)
		_redraw()
	cue("ring", _hang, 3.0)
	_rest = 1.6
	stands_s = 0.0
	say(("ring_" + why) if num("rings") < 2 else ("more_" + why), {"back": word("back" if back else "back_none")})


# ------------------------------------------------------------------ it turns

func near(dt: float, p: Vector3) -> void:
	if _night == in_hours():
		_night = not _night
		_learns = false
		_lay()
	if ended() != 0:
		return
	var t := minf(dt, 0.1)
	# Now this way and now that, never quite at one pace; between the two it hangs still for a moment.
	turns = move_toward(turns, rule("turn_rad") * (1.0 if sin(time * 0.31) > -0.35 else -1.0), t * 0.8)
	if _night or pm._asking == self:
		return
	angle = wrapf(angle + turns * t, -PI, PI)
	get_thing("coat").global_transform = Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * COAT_K), _land(_hang) + Vector3(0.0, COAT_UP, 0.0))
	if not _learns:
		return
	_rest = maxf(_rest - t, 0.0)
	var d := flat(p, _hang)
	if d > rule("gone_m"):
		_learns = false
		say("left")
		return
	if d > rule("arm_m"):
		stands_s = 0.0
		return
	if _rest > 0.6:                            # it still rings: nobody minds his feet
		_stood = p
		return
	if stands_s < rule("settle_s"):            # he may come up to it, and find his place
		stands_s = stands_s + t if legs() < 0.3 else 0.0
		_stood = p
		return
	if flat(p, _stood) > rule("step_m"):
		_ring("step")
		_stood = p
