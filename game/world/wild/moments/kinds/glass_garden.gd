extends PlaceMoment
## The glass garden: walk the song. Eight glasses stand in a ring before it. The wind plays a line, a gleam and a note at one after another;
## he walks past them in the same order, and each that is right stays bright behind him. Of the third line the wind knows only the
## beginning: the last three notes are whichever he walks past, and whether it ends on a tall glass or on a small one is how it ends.
## Kept: `met`, `line` (how many lines he has walked), `fails`, `own` (his three notes: 1 and three digits).
## A line that a load cuts off begins again in the middle.

enum {WAITS, PLAYS, WALKS}
const N := 8
const HIGH: Array[float] = [2.7, 2.35, 2.05, 1.8, 1.55, 1.3, 1.05, 0.75]

var mid_ := Vector3.INF                   # the ring's middle
var mode := WAITS
var walked := ""                          # the glasses he has walked past in this line
var _seat: Array[int] = []                # which place in the ring each glass has
var _feet: Array[Vector3] = []
var _seq := ""                            # what the wind is playing
var _t := 0.0
var _on := -1                             # the glass he is at
var _bright := {}                         # those that stay bright
var _gleam := -1                          # the one that gleams just now
var _fade := 0.0
var _floor := INF
var _next := 0.0
var _told := false                        # (afterwards) he has been told what it is that plays


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = _room()
		_seat.clear()
		_feet.clear()
		for i in N:
			_seat.append(i)
		for i in range(N - 1, 0, -1):      # no staircase: every garden has them otherwise
			var j := int(draw01("seat%d" % i, false) * float(i + 1)) % (i + 1)
			var was := _seat[i]
			_seat[i] = _seat[j]
			_seat[j] = was
		for i in N:
			_feet.append(foot(pt(_seat[i], rule("ring_m"))))
	mode = WAITS
	walked = ""
	_t = 0.0
	_on = -1
	_bright = {}
	_gleam = -1
	_told = false
	_lay()


## The evenest round of ground before the garden: dry, with nothing standing in it.
func _room() -> Vector3:
	var best := Vector3.INF
	var least := INF
	for m: Variant in doc["out_m"]:
		for a: float in [0.0, 0.4, -0.4, 0.8, -0.8]:
			var way := PoiBody.turn(Vector2(sin(a), cos(a)), yaw)
			var c := at(0.0, half.y) + Vector3(way.x, 0.0, way.y) * float(m)
			c.y = PlaceMoments.ground(lv, c)
			var bad := absf(a) * 0.2
			for q in 8:
				bad += way_cost(c, Vector3(sin(TAU * float(q) / 8.0), 0.0, cos(TAU * float(q) / 8.0)), rule("ring_m") + 0.5)
			if bad < least:
				least = bad
				best = c
		if least < 1.0:
			break
	return foot(best)


func pt(place: int, r: float) -> Vector3:
	var a := yaw + TAU * (float(place) + 0.5) / float(N)      # a gap, not a glass, where he comes in and where the garden lies
	return mid_ + Vector3(sin(a), 0.0, cos(a)) * r


func glass_at(i: int) -> Vector3:
	return _feet[i]


## Which glass is meant by the nth note of a line; -1: that one is his to choose.
func note(line: int, n: int) -> int:
	var s := String((tale_row().get("song", doc["song"]) as Array)[line])
	return int(s[n]) if n < s.length() else -1


func line_len(line: int) -> int:
	return String((tale_row().get("song", doc["song"]) as Array)[line]).length() + (int(rule("own")) if line == 2 else 0)


func own_notes() -> String:
	return str(num("own")).substr(1) if num("own") > 0 else ("210" if String(end_row().get("id", "rest")) == "rest" else "567")


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	for i in N:
		var n := i
		thing("glass%d" % i, glass_at(i), yaw + float(_seat[i]) * 1.9, Vector2(0.8, 0.8), 3.0, func(c: PoiCanvas) -> void:
			_draw_glass(c, n, "dark", "crystal"), false, i)
	var all: Array[Transform3D] = []
	for i in N:
		all.append(_glow(i))
	many("gleam", all, Vector2(0.5, 0.5), 1.4, func(c: PoiCanvas) -> void:
		lump(c, "lamp", Vector3(0.0, 0.6, 0.0), Vector3(0.12, 0.55, 0.12), 0.0))
	gone("note")
	var who: Dictionary = tale_row().get("who", doc["who"])
	var aside := foot(mid_ + (pt(0, 1.0) - mid_).rotated(Vector3.UP, -PI / 8.0 + 0.9) * (rule("ring_m") + 1.7))
	if not who.is_empty() and ended() == 0:
		folk("who", who, aside, StandIns.yaw_to(aside, mid_), String(doc["does"]), String(tale_row().get("holds", "")))
	if tale == 0:                          # her stool, and afterwards a row of them
		for q in (4 if ended() != 0 and String(end_row()["id"]) == "rest" else 1):
			thing("stool%d" % q, foot(mid_ + (aside - mid_).rotated(Vector3.UP, 0.18 + 0.22 * float(q))), yaw, Vector2(0.4, 0.4), 0.8, func(c: PoiCanvas) -> void:
				box(c, "plank", Vector3(-0.22, 0.4, -0.18), Vector3(0.22, 0.46, 0.18))
				for x: float in [-0.2, 0.14]:
					box(c, "timber", Vector3(x, 0.0, -0.1), Vector3(x + 0.06, 0.4, 0.1)))
	if int(rule("bird")) == 1:
		beast("songbird", glass_at(0) + Vector3(0.0, HIGH[0], 0.0), StandIns.yaw_to(glass_at(0), mid_), "perch")
	if tale == 2 and ended() != 0:
		if String(end_row()["id"]) == "rest":
			thing("drinker", mid_, yaw, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				lump(c, "stone", Vector3(0.0, 0.16, 0.0), Vector3(0.3, 0.24, 0.26), 0.1)
				box(c, "crystal", Vector3(-0.03, 0.4, -0.03), Vector3(0.03, 0.62, 0.03))
				c.ring("crystal", c.cx, c.cz, 1.6, 0.6, c.vy(0.62), c.vy(0.82)))
		else:
			thing("pipe", glass_at(0).move_toward(mid_, 0.45), StandIns.yaw_to(glass_at(0), mid_), Vector2(0.6, 0.6), 2.2, func(c: PoiCanvas) -> void:
				bar(c, "rust", Vector3(0.0, 0.0, 0.3), Vector3(0.0, 1.9, -0.35)))


## The light in a glass: there when it gleams or stays bright, else too small to be seen.
func _glow(i: int) -> Transform3D:
	var on := _gleam == i or _bright.has(i)
	return Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, HIGH[i] / 1.3, 1.0) if on else Vector3.ONE * 0.001), glass_at(i))


## Each has its own shape, by which one can call it.
static func _draw_glass(c: PoiCanvas, i: int, glass: String, rim: String) -> void:
	var h := HIGH[i]
	var w := 0.16 + 0.03 * h
	match i:
		2:                                 # it leans
			bar(c, glass, Vector3(-0.25, 0.0, 0.0), Vector3(0.35, h, 0.0), 2)
			bar(c, rim, Vector3(-0.1, 0.0, 0.0), Vector3(0.5, h, 0.0), 1)
		3:                                 # forked
			bar(c, glass, Vector3(0.0, 0.0, 0.0), Vector3(0.0, h * 0.5, 0.0), 2)
			for s: float in [-1.0, 1.0]:
				bar(c, glass, Vector3(0.0, h * 0.45, 0.0), Vector3(0.42 * s, h, 0.0), 1)
				bar(c, rim, Vector3(0.36 * s, h * 0.8, 0.0), Vector3(0.44 * s, h, 0.0), 1)
		4:                                 # broad
			box(c, glass, Vector3(-0.5, 0.0, -0.06), Vector3(0.5, h * 0.9, 0.06))
			box(c, rim, Vector3(-0.42, h * 0.9, -0.06), Vector3(0.42, h, 0.06))
		5:                                 # with a hole in it
			box(c, glass, Vector3(-0.32, 0.0, -0.06), Vector3(0.32, h, 0.06))
			box(c, rim, Vector3(-0.32, h, -0.06), Vector3(0.32, h + 0.05, 0.06))
			c.clear(c.vi(-0.13), c.vy(h * 0.5), c.vk(-0.1), c.vi(0.13), c.vy(h * 0.76), c.vk(0.1))
		_:
			for q in 5:
				var t := float(q) / 5.0
				box(c, glass, Vector3(-w * (1.0 - 0.7 * t), h * t, -0.08), Vector3(w * (1.0 - 0.7 * t), h * (t + 0.2), 0.08))
			if i != 1:                     # (the second has lost its tip)
				box(c, rim, Vector3(-0.05, h * 0.8, -0.05), Vector3(0.05, h, 0.05))
			else:
				box(c, glass, Vector3(-w, h * 0.7, -0.1), Vector3(w * 0.4, h * 0.86, 0.1))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or num("met") != 0:
		return []
	return [{"key": "listen", "at": mid_, "reach": 2.1, "text": word("listen")}]


func use(_key: String) -> void:
	put("met", 1)
	_t = -0.6
	show(word("met_title"), word("met_text"))


# ------------------------------------------------------------------ the wind, and his feet

func near(dt: float, p: Vector3) -> void:
	_t += dt
	if _fade > 0.0:
		_fade -= dt
		if _fade <= 0.0 and mode != PLAYS:
			_shine(-1)
	if ended() != 0:
		_by_itself(p)
		return
	if num("met") == 0:
		return
	match mode:
		WAITS:
			if _t > 1.2 and flat(p, mid_) < rule("mid_m"):
				var line := num("line")
				_play(String((tale_row().get("song", doc["song"]) as Array)[line]))
		PLAYS:
			_go_on()
		WALKS:
			_feet_at(p)
			if _t > rule("idle_s") and flat(p, mid_) < rule("mid_m"):      # he has lost the thread: it is played once more
				_dark()
				mode = WAITS


func _play(seq: String) -> void:
	_dark()
	_seq = seq
	mode = PLAYS
	_t = 0.0


func _go_on() -> void:
	var each := rule("slow_s") if num("fails") >= 2 and ended() == 0 else rule("note_s")
	var n := int(_t / each)
	if n >= _seq.length():
		_shine(-1)
		mode = WALKS if ended() == 0 else WAITS
		_t = 0.0
		return
	var i := int(_seq[n])
	var part := _t / each - float(n)
	if part < 0.75 and _gleam != i:
		_shine(i)
		_ring(i)
	elif part >= 0.75 and _gleam != -1:      # a gap, so that one glass twice is two notes
		_shine(-1)


func _ring(i: int) -> void:
	cue("note", glass_at(i) + Vector3(0.0, 1.0, 0.0), 0.0, float((doc["notes"] as Array)[i]) * 1.2)


func _shine(i: int) -> void:
	var was := _gleam
	_gleam = i
	for q: int in [was, i]:
		if q >= 0:
			put_one("gleam", q, _glow(q))
	if i >= 0:
		lamp("note", glass_at(i) + Vector3(0.0, HIGH[i] * 0.6, 0.0), "lamp", 1.6, 5.0)
	else:
		gone("note")


func _dark() -> void:
	_bright = {}
	_gleam = -1
	gone("note")
	walked = ""
	for i in N:
		put_one("gleam", i, _glow(i))


## Which glass he is at, and what comes of it when it is another than before.
func _feet_at(p: Vector3) -> void:
	if _on >= 0 and flat(p, glass_at(_on)) > rule("off_m"):
		_on = -1
	if _on >= 0:
		return
	for i in N:
		if flat(p, glass_at(i)) < rule("near_m") and absf(p.y - glass_at(i).y) < 2.0:
			_on = i
			_pass(i)
			return


func _pass(i: int) -> void:
	var line := num("line")
	var want := note(line, walked.length())
	_t = 0.0
	if want >= 0 and want != i:
		var last := int(walked[-1]) if walked != "" else -1
		put("fails", mini(num("fails") + 1, 99))
		_dark()
		mode = WAITS
		cue("wrong", glass_at(i) + Vector3(0.0, 1.0, 0.0))
		var names: Array = doc["glasses"]
		if num("fails") < 2:
			say("wrong1")
		elif last < 0:
			say("wrong_first", {"b": names[want]})
		else:
			say("wrong2", {"a": names[last], "b": names[want]})
		return
	walked += str(i)
	_bright[i] = true
	_shine(i)
	_ring(i)
	_fade = 0.7
	if want >= 0 and line == 2 and walked.length() == line_len(2) - int(rule("own")):
		say("yours")
	if walked.length() < line_len(line):
		return
	if line == 2:
		put("own", int("1" + walked.right(int(rule("own")))))
		cue("last", glass_at(i))
		end("rest" if i < N / 2 else "open")
		return
	put("line", line + 1)
	cue("line", mid_)
	mode = WAITS
	_t = -2.5
	say("line1" if line == 0 else "line2")


## Every evening it plays by itself, with his ending.
func _by_itself(p: Vector3) -> void:
	if mode == PLAYS:
		_go_on()
	elif time >= _next and flat(p, mid_) < 30.0 and in_hours("evening"):
		_next = time + rule("again_s")
		_play(String((tale_row().get("song", doc["song"]) as Array)[2]) + own_notes())
	if mode == PLAYS and not _told and flat(p, mid_) < 14.0:
		_told = true
		say("evening")
