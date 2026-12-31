extends PlaceMoment
## The waterfall grotto: where the words are whole. Somebody up the river says a sentence, again and again, and it comes out at the hollow
## behind the curtain with holes in it. The nearer he stands to one place there, the fewer of its words are missing; the line shows it
## with its gaps each time it is spoken. Three sentences, each at another place; at the last of them he can say something back.
## Kept: `met` (he has listened outside), `heard` (how many sentences he has had whole).

const K := 0.22                           # how finely it is drawn
const GRID := 0.25
const WHOLE := 4

var cells: PackedVector3Array = []        # where he can stand: in the hollow and about the foot of the fall
var dry: PackedVector3Array = []          # ... and of those the ones in the hollow
var goals: PackedVector3Array = []        # the place of each sentence
var _bank := Vector3.INF
var _floor := INF
var _next := 0.0                          # when it is said again
var _soon := 0.0                          # ... and not before that, however he moves
var _was := -1
var _here := 0.0                          # so long he has stood where all of it is heard
var _poor := 0
var _bright := 0.0
var _in := false                          # (afterwards) he stands at the place, and has had his answer


func ready() -> void:
	if cells.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_bank = clear_of_spot([at(0.0, half.y + 2.2), at(3.8, half.y + 0.8), at(-3.8, half.y + 0.8), at(0.0, half.y + 4.6), at(5.2, half.y + 3.4), at(-5.2, half.y + 3.4), at(0.0, half.y + 7.5)])
		_room()
	_was = -1
	_here = 0.0
	_poor = 0
	_next = time + 1.5
	_lay()


# ------------------------------------------------------------------ where it is

func bank() -> Vector3:                   # before the place, where one hears that there is something
	return _bank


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
	for k in range(-5, 19):
		for i in range(-12, 13):
			y[Vector2i(i, k)] = _under(l.x + float(i) * GRID, l.y + float(k) * GRID, mouth.y)
	# From before the fall, step by step, as far as a man's own body goes: what lies behind a rock or in deep water is not reached.
	var ways: Array = pm.pl.bodies.hooks_of(id, "way")
	var from_l := local(ways[0]["pos"]) if not ways.is_empty() else l + Vector2(0.0, 3.0)
	var go: Array[Vector2i] = []
	for r in 3:                               # (its point may lie beside a flat stone)
		for dk in range(-r, r + 1):
			for di in range(-r, r + 1):
				var q := Vector2i(roundi((from_l.x - l.x) / GRID) + di, roundi((from_l.y - l.y) / GRID) + dk)
				if go.is_empty() and _stands(q, y, l, mouth.y):
					go.append(q)
	if go.is_empty():
		go.append(Vector2i.ZERO)
	var seen := {go[0]: true}
	var done := 0
	while done < go.size():
		var g := go[done]
		done += 1
		if absi(g.x) <= 9 and g.y >= -4 and g.y <= 11:
			var h: float = y[g]
			var q := over(l.x + float(g.x) * GRID, 0.0, l.y + float(g.y) * GRID)
			cells.append(Vector3(q.x, h, q.z))
			if g.y <= 0:                      # (well behind the water)
				dry.append(cells[-1])
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o := g + d
			if not seen.has(o) and y.has(o) and absf(float(y[o]) - float(y[g])) < 0.3 and _stands(o, y, l, mouth.y):
				seen[o] = true
				go.append(o)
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


## Has a man's own body room at that place of the grid, on a floor about as high as the hollow's, and is the water there no deeper than his belt?
func _stands(g: Vector2i, y: Dictionary, l: Vector2, near_y: float) -> bool:
	var h: float = y.get(g, INF)
	if h > near_y + 0.3 or h < near_y - 0.8:
		return false
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return true
	var p := over(l.x + float(g.x) * GRID, 0.0, l.y + float(g.y) * GRID)
	var w: Variant = lv.get(&"world")
	var reg: Variant = (w as Object).get(&"region") if w is Object else null
	if reg is Object and is_instance_valid(reg) and (reg as Object).has_method(&"water_y") and float((reg as Object).call(&"water_y", p.x, p.z)) > h + 0.9:
		return false
	var man := CapsuleShape3D.new()
	man.radius = 0.32
	man.height = 1.35
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = man
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, h + 0.34 + man.height * 0.5, p.z))      # over a step of a voxel or two
	q.collision_mask = 1
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	return a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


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
	gone("here")
	if ended() == 0:
		return
	var what := String(end_row().get("stays", tale_row().get("stays", doc["stays"])))
	var last := goals[-1]
	var best := last
	for c in dry:                             # beside the place, not on it
		if absf(flat(c, last) - 0.7) < absf(flat(best, last) - 0.7):
			best = c
	lamp("light", best + Vector3(0.0, 0.7, 0.0), "lamp", 0.5, 2.2)
	_fine("stays", best, yaw + 0.4, Vector2(0.6, 0.6), 0.8, func(c: PoiCanvas) -> void:
		_draw(c, what), hash(what))


static func _draw(c: PoiCanvas, what: String) -> void:
	match what:
		"cushion":                         # with half a stocking on it, and the needles
			_lump(c, "cloth", Vector3(0.0, 0.06, 0.0), Vector3(0.3, 0.1, 0.26), 0.0)
			_box(c, "accent", Vector3(-0.05, 0.16, -0.14), Vector3(0.06, 0.2, 0.1))
			_box(c, "accent", Vector3(-0.05, 0.16, 0.06), Vector3(0.16, 0.2, 0.14))
			_bar(c, "bone", Vector3(-0.17, 0.2, -0.16), Vector3(0.18, 0.22, -0.08))
			_bar(c, "bone", Vector3(-0.15, 0.22, -0.04), Vector3(0.16, 0.2, -0.17))
		"cup":
			c.disc("hide", c.cx, c.cz, 2.4, c.gy, c.gy)
			c.ring("hide", c.cx, c.cz, 3.4, 2.4, c.gy + 1, c.gy + 5)
			c.ring("bone", c.cx, c.cz, 3.4, 2.4, c.gy + 5, c.gy + 5)
			c.disc("dark", c.cx, c.cz, 2.4, c.gy + 1, c.gy + 1)
			_box(c, "hide", Vector3(0.1, 0.05, -0.015), Vector3(0.15, 0.12, 0.015))
		"prints":                          # small bare feet, out towards the water
			for q in 7:
				var z := -0.5 + 0.15 * float(q)
				var x := -0.09 if q % 2 == 0 else 0.05
				_box(c, "water", Vector3(x, 0.0, z), Vector3(x + 0.05, 0.0, z + 0.09))
				for toe in 3:
					_box(c, "water", Vector3(x + 0.028 * float(toe), 0.0, z + 0.12), Vector3(x + 0.028 * float(toe), 0.0, z + 0.12))
		"strokes":                         # a long number on a slab, and a line under it
			_box(c, "stone", Vector3(-0.44, 0.0, -0.07), Vector3(0.44, 0.44, 0.03))
			_box(c, "stone", Vector3(-0.38, 0.44, -0.07), Vector3(0.36, 0.5, 0.03))
			for q in 9:
				var x := -0.36 + 0.085 * float(q)
				_box(c, "bone", Vector3(x, 0.22, 0.06), Vector3(x, 0.36, 0.06))
				if q % 3 != 1:
					_box(c, "bone", Vector3(x, 0.36 if q % 2 == 0 else 0.22, 0.06), Vector3(x + 0.05, 0.36 if q % 2 == 0 else 0.22, 0.06))
			_box(c, "bone", Vector3(-0.38, 0.13, 0.06), Vector3(0.38, 0.13, 0.06))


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
		var at_it := flat(p, goals[-1]) < 0.9 and absf(p.y - goals[-1].y) < 1.6
		if at_it and not _in and time >= _next:
			_next = time + rule("again_s")
			tell(String(end_row().get("echo", "")))
			cue("whole", goals[-1], -4.0)
			_in = true
		elif not at_it:
			_in = false
		return
	if num("met") == 0 or num("heard") >= wants():
		return
	var st := step_at(p)
	_here = _here + dt if st == WHOLE else 0.0
	if time > _bright:
		gone("here")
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
		_bright = time + 3.0                      # one sees it as well: the wet stone about him lights up
		lamp("here", goals[n] + Vector3(0.0, 0.9, 0.0), "glow", 1.6, 4.0)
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
