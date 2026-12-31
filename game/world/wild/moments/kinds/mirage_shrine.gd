extends PlaceMoment
## The mirage shrine: a correspondence. It stands there for an hour at dawn and an hour at dusk, body and all (its row's `bands`). What he lays
## in its bowl goes with it, and when it comes again an answer lies there: the wrong thing comes back, to the right one there is a new message.
## Three things are to be had for it outside, and a blanket on which one can sleep until it comes; all of that stands clear of the shrine's
## own ground, for the body does not come while somebody stands in it. Three messages, and then he may ask them over or go on writing.
## Kept: `met`, `step` (messages answered), `hand` (1 and up: what he has), `lies` (what he laid in, 1 and up), `since` (the hour of it, see
## `slot`, and 1), `wrongs`.

const WHAT: Array[String] = ["stalk", "pebble", "cup"]

var _floor := INF
var _bowl := Vector3.INF
var _bowl_t := -9.0
var _had := -1                            # was it there when we last looked
var _next := 0.0


func ready() -> void:
	_floor = floor_y
	_bowl_t = -9.0
	_had = int(there())
	_lay()


# ------------------------------------------------------------------ the hours

func there() -> bool:                     # by the clock
	return in_hours("dawn") or in_hours("dusk")


func stands() -> bool:                    # by the walls: the body has come (it does not while somebody stands in its place)
	return int(pm.pl.bodies.made_of(id).get("band", -1)) >= 0


## The hours that it comes, counted through the days: two a day. A thing laid in at one is answered from the next on.
func slot() -> int:
	return day() * 2 + (1 if hour() >= 12.0 else 0)


func answered() -> bool:                  # something lies in the bowl that is not his
	return there() and num("lies") != 0 and slot() + 1 > num("since")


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
	thing("blanket", blanket(), yaw + 0.3, Vector2(1.3, 0.9), 0.5, func(c: PoiCanvas) -> void:
		box(c, "cloth", Vector3(-1.0, 0.0, -0.5), Vector3(1.0, 0.04, 0.5))
		for x: float in [-0.8, 0.0, 0.8]:
			box(c, "accent", Vector3(x - 0.06, 0.05, -0.5), Vector3(x + 0.06, 0.05, 0.5))
		lump(c, "canvas", Vector3(-0.75, 0.14, 0.0), Vector3(0.18, 0.12, 0.34), 0.0))
	if ended() == 0:
		for i in 3:
			var n := i
			thing(WHAT[i], thing_at(i), yaw + float(i), Vector2(0.8, 0.8), 1.2, func(c: PoiCanvas) -> void:
				_draw_source(c, n), false, i)
	else:
		var what := String(end_row().get("stays", tale_row().get("stays", doc["stays"])))
		thing("stays", foot(at(1.4, half.y + 0.9)), yaw, Vector2(1.1, 1.1), 1.3, func(c: PoiCanvas) -> void:
			_draw_stays(c, what), false, hash(what))
	_in_bowl()


## What lies in the bowl, seen when the shrine stands there: over its rim, as high as the body has it.
func _in_bowl() -> void:
	var some := there() and stands() and (ended() != 0 or num("lies") != 0)
	if not some:
		gone("in_bowl")
		return
	var own := ended() == 0 and not answered()
	var how := num("lies") if own else 4
	thing("in_bowl", over(0.0, 1.42, 0.0), yaw, Vector2(0.5, 0.5), 0.6, func(c: PoiCanvas) -> void:
		_draw_in(c, how), false, how)


static func _draw_in(c: PoiCanvas, how: int) -> void:
	match how:
		1:
			bar(c, "crop", Vector3(-0.2, 0.0, 0.0), Vector3(0.25, 0.05, 0.05))
		2:
			lump(c, "bone", Vector3(0.0, 0.05, 0.0), Vector3(0.1, 0.08, 0.1), 0.0)
		3:
			_cup(c, 0.0, 0.0)
		_:
			box(c, "bone", Vector3(-0.2, 0.0, -0.14), Vector3(0.2, 0.02, 0.14))


static func _cup(c: PoiCanvas, x: float, z: float) -> void:
	c.ring("stone", c.vi(x), c.vk(z), 1.6, 0.7, c.gy, c.gy + 2)
	c.disc("water", c.vi(x), c.vk(z), 0.7, c.gy, c.gy + 1)


static func _draw_source(c: PoiCanvas, i: int) -> void:
	match i:
		0:
			for q in 9:
				var a := float(q) * 2.4
				var r := 0.12 * sqrt(float(q))
				bar(c, "crop" if q % 3 != 0 else "moss", Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(a) * r + 0.12, 0.35 + 0.05 * float(q % 4), cos(a) * r + 0.08))
		1:
			for q in 11:
				var a := float(q) * 2.4
				var r := 0.16 * sqrt(float(q))
				lump(c, "bone" if q % 3 != 0 else "stone", Vector3(sin(a) * r, 0.04, cos(a) * r), Vector3(0.1, 0.07, 0.09), 0.0)
		2:
			lump(c, "hide", Vector3(0.0, 0.4, 0.0), Vector3(0.32, 0.46, 0.32), 0.0)
			c.ring("hide", c.cx, c.cz, 1.9, 0.9, c.vy(0.8), c.vy(0.95))
			c.disc("water", c.cx, c.cz, 1.0, c.vy(0.85), c.vy(0.85))
			_cup(c, 0.55, 0.2)


static func _draw_stays(c: PoiCanvas, what: String) -> void:
	match what:
		"slate", "chair":
			box(c, "timber", Vector3(-0.4, 0.0, -0.4), Vector3(0.4, 0.3, 0.4))
			box(c, "dark", Vector3(-0.44, 0.32, -0.44), Vector3(0.44, 0.36, 0.44))
			for q in 5:
				lump(c, "bone", Vector3(-0.3 + 0.2 * float(q % 4), 0.42, -0.24 + 0.24 * float(q % 3)), Vector3(0.05, 0.04, 0.05), 0.0)
			if what == "chair":
				box(c, "plank", Vector3(0.62, 0.38, -0.2), Vector3(0.98, 0.44, 0.2))
				box(c, "plank", Vector3(0.92, 0.44, -0.2), Vector3(0.98, 1.0, 0.2))
				for z: float in [-0.18, 0.12]:
					box(c, "timber", Vector3(0.62, 0.0, z), Vector3(0.68, 0.38, z + 0.06))
					box(c, "timber", Vector3(0.92, 0.0, z), Vector3(0.98, 0.38, z + 0.06))
		"cups":
			for q in 5:
				_cup(c, -0.88 + 0.44 * float(q), 0.12 * float(q % 2))
		"dance":
			for q in 14:
				var a := TAU * float(q) / 7.0 + 0.2 * float(q % 2)
				var r := 0.5 if q < 7 else 0.9
				box(c, "soil", Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(a) * r + 0.06, 0.02, cos(a) * r + 0.16))
		"notes":
			for q in 3:
				box(c, "bone", Vector3(-0.3 + 0.1 * float(q), 0.04 * float(q), -0.2), Vector3(0.1 + 0.1 * float(q), 0.02 + 0.04 * float(q), 0.14))
			lump(c, "stone", Vector3(0.0, 0.22, 0.0), Vector3(0.14, 0.12, 0.12), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return [{"key": "later", "at": bowl(), "reach": 1.3, "text": word("see")}] if there() and num("read_on") != slot() + 1 else []
	if num("met") == 0:
		return [{"key": "look", "at": at(0.0, half.y - 1.7), "reach": 1.8, "text": word("look")}]
	var out: Array = []
	if there():
		if num("step") >= 3 or answered():
			out.append({"key": "see", "at": bowl(), "reach": 1.4, "text": word("see")})
		elif num("lies") == 0 and num("hand") != 0:
			out.append({"key": "lay", "at": bowl(), "reach": 1.4, "text": word("lay" + str(num("hand") - 1))})
	if num("lies") == 0 and num("step") < 3:
		for i in 3:
			if num("hand") != i + 1:
				out.append({"key": "take%d" % i, "at": thing_at(i), "reach": 1.2, "text": word("take" + str(i))})
	if not there() or (num("lies") != 0 and not answered()):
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


## Until shortly after it has come the next time: not this hour, if it is here already.
func _sleep() -> void:
	var h := hour()
	var least := 99.0
	for k: String in ["dawn", "dusk"]:
		var to := float((doc[k] as Array)[0]) + rule("late_min") / 60.0
		if not in_hours(k):
			least = minf(least, fposmod(to - h, 24.0))
	var was := slot()
	pass_minutes(ceili(least * 60.0))
	if slot() == was:
		say("no_sleep")
		return
	cue("comes", bowl())
	say("slept")


# ------------------------------------------------------------------ it comes and goes

func near(_dt: float, p: Vector3) -> void:
	var now := int(there()) + 2 * int(stands())
	if now != _had:
		_had = now
		_bowl_t = -9.0
		_in_bowl()
	if there() and not stands() and num("met") != 0 and time >= _next and _within(p):
		_next = time + 12.0
		say("stands_in")
