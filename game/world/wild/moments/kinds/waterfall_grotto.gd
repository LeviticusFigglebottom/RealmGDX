extends PlaceMoment
## The waterfall grotto: where the words are whole. Somebody up the river says a sentence, again and again, and it comes out at the hollow
## behind the curtain with holes in it. The nearer he stands to one place there, the fewer of its words are missing; the line shows it
## with its gaps each time it is spoken. Three sentences, each at another place; at the last of them he can say something back.
## Kept: `met` (he has listened outside), `heard` (how many sentences he has had whole).

const WHOLE := 4

var cells: PackedVector3Array = []        # where he can stand: in the hollow and about the foot of the fall
var dry: PackedVector3Array = []          # ... and of those the ones in the hollow
var goals: PackedVector3Array = []        # the place of each sentence
var _floor := INF
var _next := 0.0                          # when it is said again
var _soon := 0.0                          # ... and not before that, however he moves
var _was := -1
var _here := 0.0                          # so long he has stood where all of it is heard
var _poor := 0
var _in := false                          # (afterwards) he stands at the place, and has had his answer


func ready() -> void:
	if cells.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_room()
	_was = -1
	_here = 0.0
	_poor = 0
	_next = time + 1.5
	_lay()


# ------------------------------------------------------------------ where it is

func bank() -> Vector3:                   # before the pool, where one hears that there is something
	return at(0.0, 4.4)


## Even floor with room over his head, asked of the walls: in the hollow, and in the pool about the foot of the fall, where the hollow alone
## is too small to look for anything in. Three places in it, well apart; the last of them is in the hollow.
func _room() -> void:
	cells.clear()
	dry.clear()
	goals.clear()
	var h0 := hook("inside")                  # (its own height: asked from above, the rock over it answers)
	var mouth: Vector3 = h0["pos"] if not h0.is_empty() else at(0.0, -2.75)
	var l := local(mouth)
	var y := {}
	for k in range(-5, 15):
		for i in range(-12, 13):
			y[Vector2i(i, k)] = _under(l.x + float(i) * 0.25, l.y + float(k) * 0.25, mouth.y)
	for k in range(-4, 14):
		for i in range(-11, 12):
			var h: float = y[Vector2i(i, k)]
			var ok := h < mouth.y + 0.3 and h > mouth.y - 0.8
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				ok = ok and absf(float(y[Vector2i(i, k) + d]) - h) < 0.3
			if ok:
				var q := over(l.x + float(i) * 0.25, 0.0, l.y + float(k) * 0.25)
				cells.append(Vector3(q.x, h, q.z))
				if k <= 2:
					dry.append(cells[-1])
	if dry.is_empty():
		cells.append(mouth)
		dry.append(mouth)
	var from := mouth
	var all := (tale_row().get("sentences", doc["sentences"]) as Array).size()
	for n in all:
		var in_ := dry if n == all - 1 else cells
		var far := 0.0
		for c in in_:
			far = maxf(far, flat(c, from))
		var fit: Array[Vector3] = []
		for c in in_:
			if flat(c, from) >= far * rule("apart"):
				fit.append(c)
		from = fit[mini(int(draw01("goal%d" % n, false) * float(fit.size())), fit.size() - 1)]
		goals.append(from)


## The floor under the height of his head there; INF where the rock leaves him no room.
func _under(x: float, z: float, near_y: float) -> float:
	var a := lv.get(&"player_actor") as Node3D
	var p := over(x, 0.0, z)
	if a == null or not a.is_inside_tree():
		return near_y
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, near_y + 1.6, p.z), Vector3(p.x, near_y - 1.2, p.z), 1)
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit["position"] as Vector3).y) if not hit.is_empty() else INF


func wants() -> int:
	return goals.size()


func goal() -> Vector3:
	return goals[clampi(num("heard"), 0, wants() - 1)]


## How much of it he hears where he stands: 4 all, 0 nothing but water.
func step_at(p: Vector3) -> int:
	if absf(p.y - goal().y) > 1.6:
		return 0
	var d := flat(p, goal())
	var ms: Array = doc["steps_m"]
	for i in ms.size():
		if d <= float(ms[i]):
			return WHOLE - i
	return 0


## The sentence as it is heard at that step.
func sentence(n: int, step: int) -> String:
	var out := ""
	var gap := false
	for run: String in String((tale_row().get("sentences", doc["sentences"]) as Array)[n]).split("~", false):
		if int(run.left(1)) <= step:
			if gap:
				out += "... "
			out += run.substr(1).strip_edges() + " "
			gap = false
		else:
			gap = true
	return (out + ("..." if gap else "")).strip_edges()


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	if ended() == 0:
		return
	var what := String(end_row().get("stays", tale_row().get("stays", doc["stays"])))
	var last := goals[-1]
	var best := last
	for c in dry:                             # beside the place, not on it
		if absf(flat(c, last) - 0.7) < absf(flat(best, last) - 0.7):
			best = c
	var n := thing("stays", best, yaw, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
		_draw(c, what), false, hash(what))
	n.scale = Vector3.ONE * 0.6


static func _draw(c: PoiCanvas, what: String) -> void:
	match what:
		"cushion":
			box(c, "cloth", Vector3(-0.4, 0.0, -0.34), Vector3(0.4, 0.16, 0.34))
			box(c, "accent", Vector3(-0.1, 0.18, -0.2), Vector3(0.12, 0.24, 0.22))
			bar(c, "bone", Vector3(-0.25, 0.26, -0.1), Vector3(0.3, 0.26, 0.2))
		"cup":
			c.ring("stone", c.cx, c.cz, 2.4, 1.2, c.gy, c.gy + 3)
			c.disc("dark", c.cx, c.cz, 1.4, c.gy, c.gy)
		"prints":
			for q in 6:
				var z := -0.75 + 0.27 * float(q)
				var x := -0.2 if q % 2 == 0 else 0.14
				box(c, "water", Vector3(x, 0.0, z), Vector3(x + 0.08, 0.02, z + 0.2))
		"strokes":
			box(c, "stone", Vector3(-0.5, 0.0, -0.12), Vector3(0.5, 0.62, 0.12))
			for q in 6:
				box(c, "bone", Vector3(-0.42 + 0.15 * float(q), 0.3, 0.14), Vector3(-0.4 + 0.15 * float(q), 0.5, 0.18))
			box(c, "bone", Vector3(-0.44, 0.14, 0.14), Vector3(0.42, 0.18, 0.18))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "listen", "at": bank(), "reach": 1.9, "text": word("listen")}]
	if num("heard") >= wants():
		return [{"key": "answer", "at": goals[-1], "reach": 1.1, "text": word("answer")}]
	return []


func use(key: String) -> void:
	if key == "listen":
		put("met", 1)
		_next = time + 2.0
		show(word("met_title"), word("met_text"))
	else:
		ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if num("heard") >= wants() and id_c in ["one", "other"]:
		cue("says", goals[-1])
		end(id_c)


# ------------------------------------------------------------------ his ears

func near(dt: float, p: Vector3) -> void:
	if goals.is_empty():
		return
	if ended() != 0:
		var at_it := flat(p, goals[-1]) < 0.7 and absf(p.y - goals[-1].y) < 1.6
		if at_it and not _in and time >= _next:
			_next = time + rule("again_s")
			tell(String(end_row().get("echo", "")))
			cue("whole", goals[-1], -4.0)
		_in = at_it
		return
	if num("met") == 0 or num("heard") >= wants():
		return
	var st := step_at(p)
	_here = _here + dt if st == WHOLE else 0.0
	if st == 0 or time < _soon or (time < _next and st == _was) or (st == WHOLE and _here < rule("dwell_s")):
		return
	_was = st
	_say_it(st, p)


func _say_it(st: int, p: Vector3) -> void:
	var n := num("heard")
	_next = time + rule("every_s")
	_soon = time + 1.6
	cue("voice", goal(), -14.0 + 3.0 * float(st), 1.0, 14.0)
	var text := "\"%s\"" % sentence(n, st)
	if st == WHOLE:
		put("heard", n + 1)
		_poor = 0
		_was = -1
		_here = 0.0
		_soon = time + 4.0
		_next = _soon
		cue("whole", goals[n], 0.0)
		text += " " + (word("all_said") if n + 1 >= wants() else (word("turns1") if n == 0 else word("turns2")))
	else:
		_poor += 1
		if _poor == int(rule("poor")):
			text += " " + word("more1")
		elif _poor > int(rule("poor")) and _poor % 3 == 0:
			text += " " + word("more2", {"way": _whither(p)})
	tell(text)


## In plain words where the place lies from him, for one who comes in from the water.
func _whither(p: Vector3) -> String:
	var d := local(goal()) - local(p)
	if absf(d.x) > absf(d.y):
		return word("way_left") if d.x < 0.0 else word("way_right")
	return word("way_in") if d.y < 0.0 else word("way_out")
