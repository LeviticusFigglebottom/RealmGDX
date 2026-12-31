extends PlaceMoment
## The glass garden: walk the song. Eight glasses stand in a ring before it. The wind plays a line, a gleam and a note at one after another;
## he walks past them in the same order, and each that is right stays bright behind him. Of the third line the wind knows only the
## beginning: the last three notes are whichever he walks past, and whether it ends on a tall glass or on a small one is how it ends.
## Kept: `met`, `line` (how many lines he has walked), `fails`, `own` (his three notes: 1 and three digits).
## A line that a load cuts off begins again in the middle.

const Shades := preload("res://world/pois/bodies/sk/shapes.gd")
const K := 0.3                            # how finely it is drawn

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
			var bad := absf(a) * 0.2 + (0.0 if flat(c, spot()) >= OWN_SPOT_M else 20.0)      # (there the key opens the place's card)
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
		var turned := StandIns.yaw_to(glass_at(i), mid_) + 0.25 * sin(float(i) * 2.1)      # broadside to the middle, so that its shape is seen from there
		_fine("glass%d" % i, glass_at(i), turned, Vector2(1.0, 0.25), HIGH[i] + 0.2, func(c: PoiCanvas) -> void:
			_glassy(c, "glass")
			_glassy(c, "thin")
			_glassy(c, "wet")
			_draw_glass(c, n, "glass", "thin", "wet"), i)
		var lit := _fine("lit%d" % i, glass_at(i), turned, Vector2(1.0, 0.25), HIGH[i] + 0.2, func(c: PoiCanvas) -> void:
			_glassy(c, "lit", true)
			_glassy(c, "gills", true)
			_glassy(c, "thin")
			_draw_glass(c, n, "gills", "lit", "thin"), i)
		lit.scale = Vector3(1.0, 1.0, 1.35) * K
		_glow(i)
	gone("note")
	var who: Dictionary = tale_row().get("who", doc["who"])
	var over_ := ended() != 0
	var aside := foot(mid_ + (pt(0, 1.0) - mid_).rotated(Vector3.UP, -PI / 8.0 + 0.9) * (rule("ring_m") + 1.7))
	if not who.is_empty() and not over_:
		folk("who", who, aside, StandIns.yaw_to(aside, mid_), String(tale_row().get("does", doc["does"])), String(tale_row().get("holds", "")))
	if tale == 0:                          # her stool, and afterwards a row of them
		for q in (5 if over_ and String(end_row()["id"]) == "rest" else (0 if over_ else 1)):
			var at_q := foot(mid_ + (aside - mid_).rotated(Vector3.UP, 0.24 * float(q)))
			_fine("stool%d" % q, at_q, StandIns.yaw_to(at_q, mid_), Vector2(0.35, 0.35), 0.7, func(c: PoiCanvas) -> void:
				_box(c, "plank", Vector3(-0.24, 0.4, -0.2), Vector3(0.24, 0.44, 0.18))
				for x: float in [-0.19, 0.16]:
					for z: float in [-0.16, 0.12]:
						_bar(c, "timber", Vector3(x * 1.15, 0.0, z * 1.15), Vector3(x, 0.4, z)))
	if int(rule("bird")) == 1:
		beast("songbird", glass_at(0) + Vector3(0.0, HIGH[0] - 0.02, 0.0), StandIns.yaw_to(glass_at(0), mid_), "perch", 1.5)
	if tale == 2 and over_:
		if String(end_row()["id"]) == "rest":
			_fine("drinker", mid_, yaw, Vector2(0.45, 0.45), 1.1, func(c: PoiCanvas) -> void:
				_glassy(c, "thin")
				_lump(c, "stone", Vector3(0.0, 0.2, 0.0), Vector3(0.34, 0.3, 0.3), 0.15)
				_box(c, "thin", Vector3(-0.09, 0.51, -0.09), Vector3(0.09, 0.51, 0.09))
				_box(c, "thin", Vector3(-0.005, 0.52, -0.005), Vector3(0.005, 0.7, 0.005))
				for q in 6:
					c.ring("thin", c.cx, c.cz, 1.6 + 0.35 * float(q), 0.7 + 0.35 * float(q) if q > 0 else 0.0, c.vy(0.7 / K) + q, c.vy(0.7 / K) + q))
		else:
			_fine("pipe", glass_at(0).move_toward(mid_, 0.3), StandIns.yaw_to(glass_at(0), mid_), Vector2(0.4, 0.5), 2.0, func(c: PoiCanvas) -> void:
				_bar(c, "rust", Vector3(0.0, 0.0, 0.34), Vector3(0.0, 1.8, -0.14))
				_bar(c, "timber", Vector3(0.0, 1.2, 0.02), Vector3(0.0, 1.55, -0.07), 2))


## A glass that gleams or stays bright is seen in its light, else in its own dark.
func _glow(i: int) -> void:
	var on := _gleam == i or _bright.has(i)
	(get_thing("lit%d" % i) as Node3D).visible = on
	(get_thing("glass%d" % i) as Node3D).visible = not on


## Its outline: from where to where it reaches on both sides of its foot, at the part `t` of its height (metres; two of them round a gap).
static func _reach(i: int, t: float) -> Array[Vector2]:
	var blade := (0.5 + 0.7 * sin(PI * minf(t * 1.1 + 0.12, 1.0))) * (1.0 - 0.95 * pow(t, 3.0))
	match i:
		1:                                 # it has lost its tip: broken off aslant
			var w := 0.25 * (0.6 + 0.6 * sin(PI * minf(t * 0.8 + 0.12, 1.0)))
			return [Vector2(-w, w if t < 0.78 else lerpf(w, -w, (t - 0.78) / 0.22))]
		2:                                 # it leans
			var x := -0.42 + 1.2 * pow(t, 1.25)
			return [Vector2(x - 0.17 * blade, x + 0.17 * blade)]
		3:                                 # forked
			if t < 0.4:
				return [Vector2(-0.15, 0.15)]
			var u := (t - 0.4) / 0.6
			var off := 0.1 + 0.42 * pow(u, 0.75)
			var w3 := 0.14 * (1.0 - 0.85 * u * u)
			return [Vector2(-off - w3, -off + w3), Vector2(off - w3, off + w3)]
		4:                                 # broad, as a fan is
			var w4 := 0.1 + 0.62 * smoothstep(0.05, 0.62, t) if t < 0.62 else 0.72 * sqrt(maxf(1.0 - pow((t - 0.62) / 0.38, 2.0), 0.0))
			return [Vector2(-w4, w4)]
		5:                                 # with a hole in it
			var d := absf(t - 0.64)
			var w5 := maxf(0.4 * sqrt(maxf(1.0 - pow(d / 0.36, 2.0), 0.0)), 0.1 if t < 0.4 else 0.0)
			if d >= 0.2:
				return [Vector2(-w5, w5)]
			var hole := 0.23 * sqrt(1.0 - pow(d / 0.2, 2.0))
			return [Vector2(-w5, -hole), Vector2(hole, w5)]
		6:                                 # short and stout
			var w6 := 0.27 * sqrt(maxf(1.0 - pow(t, 3.0), 0.0))
			return [Vector2(-w6, w6)]
		7:                                 # the smallest: a stalk with a drop on it
			var w7 := 0.05 if t < 0.55 else 0.15 * sqrt(maxf(1.0 - pow((t - 0.78) / 0.23, 2.0), 0.0))
			return [Vector2(-w7, w7)]
	var x0 := 0.3 * pow(t, 3.0)              # the tallest: one blade, a little bowed
	return [Vector2(x0 - 0.2 * blade, x0 + 0.2 * blade)]


## Dark where it is thick, green at the rim where it is thin, and a gleam that runs up through it.
static func _draw_glass(c: PoiCanvas, i: int, thick_: String, rim: String, vein: String) -> void:
	var n := c.vn(HIGH[i] / K)
	var rims := c.ids(rim)
	for q in n + 1:
		var t := float(q) / float(n)
		var deep := 2 if t < 0.35 else (1 if t < 0.8 else 0)
		for r: Vector2 in _reach(i, t):
			if r.y - r.x < 0.004 and t > 0.05:
				continue
			var a := c.vi(r.x / K)
			var b := c.vi(r.y / K)
			var edge := maxi(1, int(float(b - a) * 0.22))
			for x in range(a, b + 1):
				var from := mini(x - a, b - x)          # how far in from its rim
				var d := mini(deep, from)
				var id_v := rims[mini((from + q / 9) % 2, rims.size() - 1)]
				if from >= edge and t < 0.93:
					var streak := posmod(x - a - int(float(q) * 0.45), maxi(b - a, 6))
					id_v = c.shade(vein, x, q / 7) if streak == 0 or (streak == 1 and q % 5 < 3) else c.shade(thick_, x / 3, q / 8)
				c.fill_id(id_v, x, c.gy + q, c.cz - d, x, c.gy + q, c.cz + d)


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


## A shade that the styles have no role for (_sk_shades.json), as glass.
static func _glassy(c: PoiCanvas, id_c: String, lit := false) -> void:
	c.roles = c.roles.duplicate()
	c.pal.register_group(StringName("mo_" + id_c), ((PoiStyle._json(Shades.SHADES)["groups"] as Dictionary)[id_c] as Array), 0.0, lit, -1 if lit else VoxelPalette.Surface.GLASS)
	c.roles[id_c] = StringName("mo_" + id_c)
	c.pal.apply_to(c.vol)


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
			_glow(q)
	if i >= 0:
		lamp("note", glass_at(i).move_toward(mid_, 0.5) + Vector3(0.0, HIGH[i] * 0.6, 0.0), "crystal", 1.8, 5.0)
	else:
		gone("note")


func _dark() -> void:
	_bright = {}
	_gleam = -1
	gone("note")
	walked = ""
	for i in N:
		_glow(i)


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
