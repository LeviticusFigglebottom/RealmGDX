extends PlaceMoment
## The bandit camp: the school. Outside the gap, off the road, hangs a coat with bells on its seams from the arm of a post, and turns, now this
## way and now that. It has seven pockets. He stands before it and does not move his feet, and takes when a pocket with something in it
## stands open right before him; he does not go to the pocket, the pocket comes to him. A step, or a hand in plain cloth, and all the bells
## ring, and the last thing goes back. Five of the seven, and he has learned something.
## Kept: `met`, `got` (a bit for each pocket that is his), `last` (the pocket he had last, and one), `rings` (how often it rang).

const POCKETS := 7
const WANTS := 5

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
		coat = _land(_hang + _back * 0.75)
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
	thing("post", coat, face, Vector2(0.6, 1.2), 3.2, _draw_post.bind(how), true, hash(how))
	thing("keg", keg(), face, Vector2(0.9, 0.6), 1.3, _draw_keg.bind(how), false, hash(how))
	_was = num("got") + (1000 if ended() != 0 else 0)
	thing("coat", _land(_hang) + Vector3(0.0, 0.55, 0.0), angle, Vector2(0.8, 0.8), 2.2, _draw_coat.bind(num("got"), ended() != 0), false, _was)
	for n: String in ["master", "lad"]:
		no_folk(n)
	if _night or int(end_row().get("alone", 0)) != 0:
		return
	var p := _land(keg() + _back.cross(Vector3.UP) * 0.75)
	folk("master", doc["master"], p, StandIns.yaw_to(p, stand()))
	if bool(tale_row().get("lad", false)) and ended() == 0:
		var q := _land(p + _back.cross(Vector3.UP) * 0.9 - _back * 0.5)
		folk("lad", doc["lad"], q, StandIns.yaw_to(q, stand()))


static func _draw_post(c: PoiCanvas, how: String) -> void:
	box(c, "timber", Vector3(-0.09, 0.0, -0.09), Vector3(0.09, 2.7, 0.09))
	bar(c, "timber", Vector3(0.0, 2.6, 0.0), Vector3(0.0, 2.75, 0.85), 1)
	bar(c, "timber", Vector3(0.0, 2.0, 0.05), Vector3(0.0, 2.6, 0.5), 1)
	if how == "loaf":                          # in a cloth, by the post
		lump(c, "canvas", Vector3(0.3, 0.05, 0.5), Vector3(0.28, 0.08, 0.24), 0.1)
		lump(c, "crop", Vector3(0.3, 0.18, 0.5), Vector3(0.2, 0.13, 0.15), 0.0)


static func _draw_keg(c: PoiCanvas, how: String) -> void:
	c.disc("plank", c.cx, c.cz, 2.6, c.gy, c.gy)
	c.disc("plank", c.cx, c.cz, 3.0, c.gy + 1, c.gy + 3)
	c.disc("plank", c.cx, c.cz, 2.6, c.gy + 4, c.gy + 4)
	if how == "sign":
		box(c, "plank", Vector3(-0.35, 0.62, -0.1), Vector3(0.35, 1.05, 0.0))
		box(c, "dark", Vector3(-0.25, 0.86, 0.0), Vector3(0.25, 0.9, 0.06))
		box(c, "dark", Vector3(-0.25, 0.74, 0.0), Vector3(0.1, 0.78, 0.06))


## A big man's coat on a hoop, bells on its seams; a full pocket gapes, and there is something bright in it, the others are buttoned up.
static func _draw_coat(c: PoiCanvas, got: int, still: bool) -> void:
	c.ring("cloth", c.cx, c.cz, 3.6, 2.4, c.gy, c.gy + 3)
	c.ring("cloth", c.cx, c.cz, 3.0, 1.8, c.gy + 4, c.gy + 8)
	c.disc("cloth", c.cx, c.cz, 2.4, c.gy + 9, c.gy + 10)
	c.ring("dark", c.cx, c.cz, 2.0, 0.8, c.gy + 11, c.gy + 11)
	bar(c, "rope", Vector3(0.0, 1.4, 0.0), Vector3(0.0, 2.1, 0.0), 1)
	for q in 12:
		var a := TAU * float(q) / 12.0
		if q % 2 == 0:
			lump(c, "straw", Vector3(sin(a) * 0.46, 0.0, cos(a) * 0.46), Vector3(0.07, 0.07, 0.07), 0.0)
	for q in POCKETS:
		var a := TAU * float(q) / float(POCKETS)
		var p := Vector3(sin(a) * 0.44, 0.42, cos(a) * 0.44)
		if got & (1 << q) != 0 or still:
			lump(c, "dark", p, Vector3(0.09, 0.09, 0.09), 0.0)
		else:
			lump(c, "canvas", p + Vector3(0.0, -0.08, 0.0), Vector3(0.16, 0.12, 0.16), 0.0)
			lump(c, "lamp", p + Vector3(sin(a) * 0.05, 0.12, cos(a) * 0.05), Vector3(0.09, 0.09, 0.09), 0.0)
	if still:                                  # his mark in it
		lump(c, "bone", Vector3(0.0, 0.95, 0.36), Vector3(0.12, 0.12, 0.06), 0.0)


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
	thing("coat", _land(_hang) + Vector3(0.0, 0.55, 0.0), angle, Vector2(0.8, 0.8), 2.2, _draw_coat.bind(num("got"), false), false, _was)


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
	get_thing("coat").global_transform = Transform3D(Basis(Vector3.UP, angle), _land(_hang) + Vector3(0.0, 0.55 + 0.02 * sin(time * 2.0), 0.0))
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
