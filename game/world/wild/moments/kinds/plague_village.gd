extends PlaceMoment
## The plague village: carry it over the lane. Behind the first nailed door somebody knocks, and wants a word taken to another, whom one
## knows by what is to be heard behind the boards. That one has a word for the next. Nobody inside has spoken with a neighbour since the
## boards went up; he is the first who can go from door to door. Said at the wrong door a word is muddled and must be fetched again.
## When the fourth has spoken he can draw the nails, or go, and leave them as they are.
## Who sits behind which door is this place's own: `a`, who knocks, is nearest to the way in; `b`, `c`, `d` have changed houses.
## Kept: `step` (0 nobody asked; 1 to 3 so many words on their way; 4 all have spoken), `lost` (the word is muddled), `slips`.

const LETTERS := ["a", "b", "c", "d"]

var doors: Array[Vector3] = []            # where one stands before each: a, b, c, d
var heard := {}                           # letter -> he has had an ear to it (it is what the key says, no more)
var _noise := 1.0
var _turn := 0


func ready() -> void:
	doors = _doors()
	_noise = 1.0
	if ended() == 0:
		return
	if String(end_row()["id"]) == "leave":
		for i in doors.size():
			var p := foot(doors[i] + _across() * 0.95)
			thing("light%d" % i, p, yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void:
				lump(c, "stone", Vector3(0.0, 0.06, 0.0), Vector3(0.2, 0.09, 0.2), 0.1)
				box(c, "bone", Vector3(0.0, 0.12, 0.0), Vector3(0.1, 0.3, 0.1))
				c.flame(Vector3(0.06, 0.42, 0.06), 0.16))
			lamp("glow%d" % i, p + Vector3(0.0, 0.6, 0.0), "lamp", 0.8, 4.5)
	else:
		thing("heap", heap(), yaw + 0.3, Vector2(1.1, 0.8), 0.9, func(c: PoiCanvas) -> void:
			for q in 7:
				bar(c, "plank", Vector3(-0.85 + 0.05 * float(q % 3), 0.06 + 0.1 * float(q / 2), -0.4 + 0.22 * float(q % 4)), Vector3(0.8, 0.06 + 0.1 * float((q + 1) / 2), -0.3 + 0.2 * float((q + 1) % 4)), 2)
			for q2 in 9:
				box(c, PoiCanvas.METAL, Vector3(-0.4 + 0.12 * float(q2), 0.0, 0.52 + 0.1 * float(q2 % 2)), Vector3(-0.38 + 0.12 * float(q2), 0.02, 0.62 + 0.1 * float(q2 % 2))))


## The nailed doors, the one nearest to the way in first; the others change places from village to village.
func _doors() -> Array[Vector3]:
	var all: Array[Vector3] = []
	for h: Dictionary in pm.pl.bodies.hooks_of(id, "door"):
		all.append(foot(h["pos"]))
	all.sort_custom(func(p: Vector3, q: Vector3) -> bool: return local(p).y > local(q).y)
	if all.size() == 4:
		for i: int in [3, 2]:                      # (Fisher and Yates, from the second on)
			var j := 1 + int(draw01("door%d" % i, false) * float(i))
			var was := all[i]
			all[i] = all[j]
			all[j] = was
	return all


func _across() -> Vector3:
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func heap() -> Vector3:                   # what was taken from the doors, in the lane
	return at(0.6, 2.4)


func mouth() -> Vector3:                  # the way out, by the board with the word on it
	return hook_at("look:sign", 9.2, 17.2)


func order() -> Array:                    # who speaks, one after the other: letters, `a` first
	return tale_row()["order"]


func door_of(letter: String) -> Vector3:
	return doors[LETTERS.find(letter)]


func spots() -> Array:
	if ended() != 0 or doors.size() < 4:
		return []
	var step := num("step")
	if step == 0:
		return [{"key": "a", "at": doors[0], "reach": 1.8, "text": word("answer")}]
	if step >= 4:
		return [{"key": "open", "at": doors[0], "reach": 1.8, "text": word("open")}, {"key": "leave", "at": mouth(), "reach": 2.4, "text": word("leave")}]
	var out: Array = []
	for l: String in LETTERS:
		var text := "listen" if not heard.has(l) and l != "a" else "give"
		if num("lost") != 0:
			text = "fetch" if l == String(order()[step - 1]) else "listen"
		out.append({"key": l, "at": door_of(l), "reach": 1.8, "text": word(text)})
	return out


func use(key: String) -> void:
	var step := num("step")
	if key == "open":
		cue("nails", doors[0], 2.0, 0.8)
		end("open")
	elif key == "leave":
		end("leave")
	elif step == 0:
		put("step", 1)
		_speaks("a")
	elif num("lost") != 0:
		if key == String(order()[step - 1]):
			put("lost", 0)
			_speaks(key)
		else:
			_listens(key)
	elif not heard.has(key) and key != "a":
		_listens(key)
	elif key == String(order()[step]):
		put("step", step + 1)
		_speaks(key)
	else:
		put("lost", 1)
		put("slips", mini(num("slips") + 1, 99))
		cue("knuckle", door_of(key), 0.0)
		tell(word("wrong_" + key) + " " + word("muddled"))


## Somebody has stopped what he was doing, and speaks.
func _speaks(l: String) -> void:
	heard[l] = true
	sound("pl_timber_groan_1", door_of(l), -8.0)
	show(word("title_" + l), word("speaks_" + l))


func _listens(l: String) -> void:
	heard[l] = true
	_noise = 6.0
	cue(l if l == "a" else word("noise_" + l), door_of(l), 3.0, 1.0, 20.0)
	tell(word("hear_" + l))


## They go on with what they do in there: one hears it over the lane, now from this side and now from that.
func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or doors.size() < 4 or num("step") >= 4:
		return
	_noise -= dt
	if _noise > 0.0:
		return
	if num("step") == 0:
		_noise = 4.5
		if flat(p, doors[0]) < 60.0:
			cue("a", doors[0], 5.0, 0.9, 60.0)
		return
	_noise = 3.5
	_turn = (_turn + 1) % 3
	var l := String(LETTERS[1 + _turn])
	if flat(p, door_of(l)) < 26.0:
		cue(word("noise_" + l), door_of(l), 0.0, 1.0, 26.0)
