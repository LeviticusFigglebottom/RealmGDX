extends PlaceMoment
## The mirage shrine: a correspondence. It stands there for an hour at dawn and an hour at dusk, body and all (its row's `bands`). What he lays
## in its bowl goes with it, and when it comes again an answer lies there: the wrong thing comes back, to the right one there is a new message.
## Three things are to be had for it outside, and a blanket on which one can sleep until it comes; all of that stands clear of the shrine's
## own ground, for the body does not come while somebody stands in it. Three messages, and then he may ask them over or go on writing.
## Kept: `met`, `step` (messages answered), `hand` (1 and up: what he has), `lies` (what he laid in, 1 and up), `since` (the hour of it, see
## `slot`, and 1), `wrongs`.

const K := 0.25                           # how finely it is drawn
const WHAT: Array[String] = ["stalk", "pebble", "cup"]

var _prints := Vector3.INF
var _floor := INF
var _bowl := Vector3.INF
var _bowl_t := -9.0
var _had := -1                            # was it there when we last looked
var _next := 0.0


func ready() -> void:
	if _prints == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_prints = clear_of_spot([at(0.0, half.y + 1.9), at(3.2, half.y + 0.4), at(-2.6, half.y + 0.4), at(0.0, half.y + 4.4), at(5.2, half.y + 3.4), at(-5.2, half.y + 3.4), at(0.0, half.y + 7.5)])
	_floor = floor_y
	_bowl_t = -9.0
	_had = int(there())
	_lay()


# ------------------------------------------------------------------ the hours

func there() -> bool:                     # by the clock: its hour
	return in_hours("dawn") or in_hours("dusk")


## By the walls: the body has come. It does not while somebody stands in its place, nor does it go from under him: what is in the bowl can
## be read for as long as it stands, whatever the clock says.
func stands() -> bool:
	return int(pm.pl.bodies.made_of(id).get("band", -1)) >= 0


## The hours that it comes, counted through the days: two a day. A thing laid in at one is answered from the next on.
func slot() -> int:
	return day() * 2 + (1 if hour() >= 12.0 else 0)


func answered() -> bool:                  # something lies in the bowl that is not his
	return stands() and num("lies") != 0 and slot() + 1 > num("since")


## The minute of the day that he sees. The hour that the places go by runs after it in whole steps, by up to an hour: whoever reckons with that
## one sleeps too long.
func minute() -> int:
	return posmod(ValleyOrientation.visible_minute(lv), 1440)


## So many minutes from `now` until shortly after it has come the next time (`late` minutes): while its hour runs, the one after that.
static func until_next(now: int, comes: Array[int], late: int) -> int:
	var least := 1440
	for c in comes:
		var m := posmod(c + late - now, 1440)
		if m > late:                              # (else its hour has only just begun, and he is in time for this one)
			least = mini(least, m)
	return least


func wants() -> int:
	return int((tale_row().get("wants", doc["wants"]) as Array)[mini(num("step"), 2)])


# ------------------------------------------------------------------ where things are

func bowl() -> Vector3:                   # where one stands before it: up the steps when it is there
	if time - _bowl_t > 0.4:
		_bowl_t = time
		_bowl = hook_at("act:ritual", 0.0, 1.05)
	return _bowl


func thing_at(i: int) -> Vector3:         # what is to be had, outside its ground
	return at([-1.9, 1.6, 4.4][i], half.y + [2.7, 2.9, 1.4][i])


func blanket() -> Vector3:
	return at(-4.6, half.y + 1.7)


func _within(p: Vector3) -> bool:
	var q := local(p).abs()
	return q.x <= half.x and q.y <= half.y


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	_fine("blanket", blanket(), yaw + 0.3, Vector2(1.2, 0.7), 0.4, func(c: PoiCanvas) -> void:
		_box(c, "cloth", Vector3(-1.0, 0.0, -0.5), Vector3(1.0, 0.0, 0.5))
		for q in 6:                        # stripes at both ends, one broad and two narrow
			var x := [0.62, 0.78, 0.86, -0.36, -0.2, -0.12][q] as float
			_box(c, "accent" if q % 3 == 0 else "canvas", Vector3(x, 0.03, -0.5), Vector3(x + (0.1 if q % 3 == 0 else 0.0), 0.03, 0.5))
		for q in 17:                       # its fringe
			for x: float in [-1.07, 1.02]:
				_box(c, "canvas", Vector3(x, 0.0, -0.5 + 0.0625 * float(q)), Vector3(x + 0.05, 0.0, -0.49 + 0.0625 * float(q)))
		_lump(c, "canvas", Vector3(-0.74, 0.1, 0.0), Vector3(0.17, 0.1, 0.34), 0.0))
	if ended() == 0:
		for i in 3:
			var n := i
			_fine(WHAT[i], thing_at(i), yaw + (float(i) if i < 2 else 0.0), Vector2(0.8, 0.8), 1.2, func(c: PoiCanvas) -> void:
				_draw_source(c, n), i)
	else:
		var what := String(end_row().get("stays", tale_row().get("stays", doc["stays"])))
		_fine("stays", board(), yaw, Vector2(1.2, 1.2), 0.8, func(c: PoiCanvas) -> void:
			_draw_stays(c, what), hash(what))
	_in_bowl()


func board() -> Vector3:                  # what stays, before the shrine
	return foot(at(1.7, half.y + 0.9))


## What lies in the bowl, seen when the shrine stands there: on its rim, as high as the body has it, and in a light of its own.
func _in_bowl() -> void:
	var here := stands()
	if String(end_row().get("stays", "")) == "chair":      # (he comes over of an evening, and brings his chair)
		if here and hour() >= 12.0:
			var p := foot(board() + Vector3(sin(yaw + 1.2), 0.0, cos(yaw + 1.2)) * 0.95)
			var to := StandIns.yaw_to(p, board())
			if not folks.has_person("gate"):
				folk("gate", doc["gate_look"], p, to, "sit")
			_fine("chair", p, to, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				_box(c, "plank", Vector3(-0.22, 0.4, -0.22), Vector3(0.22, 0.44, 0.2))
				for x: float in [-0.22, 0.19]:
					_box(c, "timber", Vector3(x, 0.0, 0.16), Vector3(x + 0.03, 0.4, 0.19))
					_box(c, "timber", Vector3(x, 0.0, -0.24), Vector3(x + 0.03, 0.95, -0.21))
				for q in 3:
					_box(c, "plank", Vector3(-0.2, 0.6 + 0.13 * float(q), -0.24), Vector3(0.2, 0.67 + 0.13 * float(q), -0.22)))
		else:
			no_folk("gate")
			gone("chair")
	if not here or (ended() == 0 and num("lies") == 0):
		gone("in_bowl")
		gone("shine")
		return
	var own := ended() == 0 and not answered()
	var how := num("lies") if own else 4 + tale
	_fine("in_bowl", over(0.0, 1.39, 0.0), yaw + 0.3, Vector2(0.45, 0.45), 0.6, func(c: PoiCanvas) -> void:
		_draw_in(c, how), how)
	lamp("shine", over(0.0, 2.05, 0.35), "lamp", 0.7, 2.6)


static func _draw_in(c: PoiCanvas, how: int) -> void:
	match how:
		1:
			_stalk(c, Vector3(-0.3, 0.02, 0.0), Vector3(0.3, 0.05, 0.08))
		2:
			_lump(c, "bone", Vector3(0.0, 0.05, 0.0), Vector3(0.07, 0.055, 0.06), 0.0)
		3:
			_cup(c, 0.0, 0.0)
		4:                                 # a slate with a game on it, and half a biscuit
			_box(c, "dark", Vector3(-0.24, 0.0, -0.18), Vector3(0.24, 0.02, 0.18))
			_men(c, 0.04, 0.09)
			_lump(c, "straw", Vector3(0.3, 0.02, 0.12), Vector3(0.07, 0.03, 0.06), 0.0)
		5:                                 # a tile with red chalk on it
			_box(c, "bone", Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 0.02, 0.2))
			_lump(c, "accent", Vector3(0.0, 0.03, -0.12), Vector3(0.12, 0.02, 0.05), 0.0)
			for q in 9:
				_box(c, "accent", Vector3(-0.14 + 0.13 * float(q % 3), 0.04, -0.03 + 0.07 * float(q / 3)), Vector3(-0.13 + 0.13 * float(q % 3), 0.04, 0.0 + 0.07 * float(q / 3)))
		_:                                 # a note
			_box(c, "bone", Vector3(-0.2, 0.0, -0.14), Vector3(0.2, 0.0, 0.14))
			_box(c, "bone", Vector3(-0.2, 0.03, -0.14), Vector3(-0.02, 0.05, 0.14))
			for q in 4:
				_box(c, "dark", Vector3(0.02, 0.03, -0.1 + 0.055 * float(q)), Vector3(0.17 - 0.05 * float(q % 2), 0.03, -0.1 + 0.055 * float(q)))


static func _men(c: PoiCanvas, y: float, apart: float) -> void:
	for q: Vector2 in [Vector2(-1.5, -1.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(1.5, 0.5), Vector2(0.5, 1.5)]:
		_lump(c, "bone", Vector3(q.x * apart, y, q.y * apart), Vector3(0.03, 0.025, 0.03), 0.0)


static func _stalk(c: PoiCanvas, a: Vector3, b: Vector3) -> void:
	_bar(c, "crop", a, b)
	for q in 3:
		var p := a.lerp(b, 0.35 + 0.2 * float(q))
		_bar(c, "moss", p, p + (b - a) * 0.22 + Vector3(0.0, 0.03, 0.07 if q % 2 == 0 else -0.07))
	_lump(c, "straw", b, Vector3(0.04, 0.04, 0.04), 0.1)


static func _cup(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x / K)
	var k := c.vk(z / K)
	c.disc("stone", i, k, 1.5, c.gy, c.gy)
	c.ring("stone", i, k, 2.6, 1.7, c.gy + 1, c.gy + 4)
	c.disc("water", i, k, 1.7, c.gy + 1, c.gy + 3)


static func _draw_source(c: PoiCanvas, i: int) -> void:
	match i:
		0:
			for q in 26:
				var a := float(q) * 2.4
				var r := 0.065 * sqrt(float(q))
				var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
				var top := p * 1.9 + Vector3(0.05, 0.4 + 0.12 * float((q * 5) % 4), 0.05)
				_bar(c, "moss" if q % 4 != 0 else "crop", p, top)
				if q % 2 == 0:
					_lump(c, "straw", top, Vector3(0.025, 0.07, 0.025), 0.0)
		1:
			for q in 30:
				var a := float(q) * 2.4
				var r := 0.09 * sqrt(float(q))
				_lump(c, "bone" if q % 4 != 0 else "stone", Vector3(sin(a) * r, 0.02, cos(a) * r), Vector3(0.05 + 0.02 * float(q % 3), 0.045, 0.05), 0.0)
		2:                                 # the pilgrims' jar, and a cup beside it
			for q in 13:
				var t := float(q) / 12.0
				var r := (0.13 + 0.17 * sin(PI * minf(t * 1.15 + 0.12, 1.0))) / K * PoiCanvas.INV
				c.ring("hide" if q != 7 else "accent", c.cx, c.cz, r, maxf(r - 1.6, 0.0), c.vy(0.72 * t / K), c.vy(0.72 * (t + 0.084) / K))
			c.disc("water", c.cx, c.cz, 0.09 / K * PoiCanvas.INV, c.vy(0.62 / K), c.vy(0.62 / K))
			_cup(c, 0.42, 0.3)


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	match what:
		"slate", "chair":                  # a board set up on a box
			_box(c, "plank", Vector3(-0.32, 0.0, -0.32), Vector3(0.32, 0.4, 0.32))
			for y: float in [0.1, 0.3]:
				_box(c, "timber", Vector3(-0.35, y, -0.35), Vector3(0.35, y + 0.04, 0.35))
			_box(c, "dark", Vector3(-0.4, 0.42, -0.4), Vector3(0.4, 0.45, 0.4))
			for q in 5:
				_box(c, "stone", Vector3(-0.36 + 0.18 * float(q), 0.47, -0.36), Vector3(-0.36 + 0.18 * float(q), 0.47, 0.36))
				_box(c, "stone", Vector3(-0.36, 0.47, -0.36 + 0.18 * float(q)), Vector3(0.36, 0.47, -0.36 + 0.18 * float(q)))
			for q: Vector2 in [Vector2(-1.5, -1.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(1.5, 0.5), Vector2(0.5, 1.5)]:
				_lump(c, "bone", Vector3(q.x * 0.18, 0.52, q.y * 0.18), Vector3(0.055, 0.045, 0.055), 0.0)
		"cups":
			for q in 7:
				_cup(c, -0.96 + 0.32 * float(q), 0.12 * sin(float(q) * 2.0))
		"dance":                           # a child's bare feet, round and round
			for q in 22:
				var a := TAU * float(q) / 11.0 + 0.13 * float(q % 2)
				var r := (0.42 if q < 11 else 0.85) + 0.07 * float(q % 2)
				var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
				_box(c, "soil", p, p + Vector3(0.05, 0.0, 0.1))
				_box(c, "soil", p + Vector3(-0.01, 0.0, 0.13), p + Vector3(0.06, 0.0, 0.13))
		"notes":                           # under a stone, so that they do not blow away
			for q in 3:
				_box(c, "bone", Vector3(-0.24 + 0.09 * float(q), 0.03 * float(q), -0.2 + 0.05 * float(q)), Vector3(0.12 + 0.09 * float(q), 0.03 * float(q), 0.08 + 0.05 * float(q)))
			_lump(c, "stone", Vector3(0.0, 0.14, 0.0), Vector3(0.11, 0.08, 0.09), 0.1)


## Drawn at 1/K of its size and set down K times as large: a voxel is then a finger, not a hand. In metres of the thing itself.
static func _box(c: PoiCanvas, role: String, a: Vector3, b: Vector3) -> void:
	box(c, role, a / K, b / K)


static func _bar(c: PoiCanvas, role: String, a: Vector3, b: Vector3, thick := 1) -> void:
	bar(c, role, a / K, b / K, thick)


static func _lump(c: PoiCanvas, role: String, p: Vector3, r: Vector3, rough := 0.1) -> void:
	lump(c, role, p / K, r / K, rough)


func _fine(name: String, p: Vector3, turn_yaw: float, half_m: Vector2, high: float, draw: Callable, sig := 0) -> Node3D:
	var n := thing(name, p, turn_yaw, half_m / K, high / K, draw, false, sig)
	n.scale = Vector3.ONE * K
	return n



# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return [{"key": "later", "at": bowl(), "reach": 1.3, "text": word("see")}] if stands() and num("read_on") != slot() + 1 else []
	if num("met") == 0:
		return [{"key": "look", "at": _prints, "reach": 1.8, "text": word("look")}]
	var out: Array = []
	if stands():
		if num("step") >= 3 or answered():
			out.append({"key": "see", "at": bowl(), "reach": 1.4, "text": word("see")})
		elif num("lies") == 0 and num("hand") != 0:
			out.append({"key": "lay", "at": bowl(), "reach": 1.4, "text": word("lay" + str(num("hand") - 1))})
	if num("lies") == 0 and num("step") < 3:
		for i in 3:
			if num("hand") != i + 1:
				out.append({"key": "take%d" % i, "at": thing_at(i), "reach": 1.2, "text": word("take" + str(i))})
	if not stands() or (num("lies") != 0 and not answered()):
		out.append({"key": "blanket", "at": blanket(), "reach": 1.4, "text": word("blanket")})
	return out


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"lay":
			put("lies", num("hand"))
			put("since", slot() + 1)
			put("hand", 0)
			cue("lays", bowl())
			say("laid")
			_in_bowl()
		"see":
			_read()
		"later":
			put("read_on", slot() + 1)
			cue("sees", bowl())
			var all: Array = tale_row().get("later", doc["later"])
			tell(String(all[slot() % all.size()]))
		"blanket":
			_sleep()
		_:
			var i := int(key.right(1))
			put("hand", i + 1)
			sound(String((doc["cues"] as Dictionary)[key]), thing_at(i))
			tell(word("in_hand" + str(i)))


func _read() -> void:
	cue("sees", bowl())
	if num("step") < 3:
		var it := num("lies") - 1
		put("lies", 0)
		if it != wants():
			put("wrongs", mini(num("wrongs") + 1, 99))
			_in_bowl()
			show(word("q_title"), word("back" + str(it)) + (" " + word("more" + str(num("step"))) if num("wrongs") >= 2 else ""))
			return
		put("step", num("step") + 1)
		_in_bowl()
		if num("step") < 3:
			show(word("q_title"), word("q" + str(num("step"))))
			return
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if num("step") >= 3 and id_c in ["one", "other"]:
		cue("comes", bowl())
		put("read_on", slot() + 1)
		end(id_c)


## Until shortly after it has come. He is woken in its hour or not at all: should the places' own hour lag behind yet, he sleeps on a little.
func _sleep() -> void:
	var comes: Array[int] = [int(float((doc["dawn"] as Array)[0]) * 60.0), int(float((doc["dusk"] as Array)[0]) * 60.0)]
	var was := ValleyOrientation.visible_minute(lv)
	pass_minutes(until_next(minute(), comes, int(rule("late_min"))))
	for i in 20:
		if there():
			break
		pass_minutes(3)
	if ValleyOrientation.visible_minute(lv) - was < 5:
		say("no_sleep")
		return
	cue("comes", bowl())
	say("slept")


# ------------------------------------------------------------------ it comes and goes

func near(_dt: float, p: Vector3) -> void:
	var now := int(there()) + 2 * int(stands()) + 4 * int(in_hours("dusk"))
	if now != _had:
		_had = now
		_bowl_t = -9.0
		_in_bowl()
	if there() and not stands() and num("met") != 0 and time >= _next and _within(p):
		_next = time + 12.0
		say("stands_in")
