extends PlaceMoment
## The resonance spire: what the sand draws (MOMENTS_4.md 17). Out before it lies a round of sand, six worn marks about it. The spire hums a
## figure into it; so does he, from the mark he stands on, and so does a stone that he can roll to another mark. Two marks are the right ones,
## and each of them draws its own half of a picture; the other four are only pretty. So he sees at once when he stands right, leaves the stone
## there, and looks for the second himself.
## Kept: `met`, `stone` (the mark it lies on, and one), `seen` (how many marks that draw nothing he has tried), `whole` (it has lain there: he
## owes an answer).

const K := preload("res://world/pois/bodies/sk/shapes.gd")
const MARKS := 6
const GRAINS := 204                        # half of them to each half of the picture
const AT_ONCE := 34                        # grains moved in a frame

var mid_ := Vector3.INF                    # the middle of the sand
var rolling := false
var _floor := INF
var _on := -1                              # the mark he stands on (-1: none)
var _on_s := 0.0
var _hums: Array[int] = []                 # what sounds just now, as the sand has it
var _where: Array[Vector2] = []            # each grain, in the sand's own metres; +y away from the slate
var _goal: Array[Vector2] = []
var _up_now := 0.0                         # which way is up in the picture: away from whoever stands there
var _next := 0
var _moves := 0.0                          # so long still
var _held := 0.0                           # so long the whole picture has lain there
var _best := 0
var _tried := {}
var _eyes: Array[Vector2] = []
var _base: Array[Vector2] = []             # the picture without what he does to it
var _stone_at := Vector3.ZERO
var _over_m := 0.0


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:
		_floor = floor_y
		mid_ = _room()
	rolling = false
	_on = -1
	_on_s = 0.0
	_held = 0.0
	if num("stone") == 0:
		put("stone", 1 + int((doc["first"] as Array)[0]))
	_stone_at = mark(stone_on())
	_over_m = 0.0
	thing("sand", mid_, _up(), Vector2(3.1, 3.1) * 2.0, 0.6, func(c: PoiCanvas) -> void:
		var one: int = c.ids("sand")[0]
		for k in range(-46, 47):
			var w := int(sqrt(46.0 * 46.0 - float(k * k)))
			c.fill_id(one, c.cx - w, c.gy, c.cz + k, c.cx + w, c.gy, c.cz + k)
		c.ring("rubble", c.cx, c.cz, 48.0, 45.6, c.gy, c.gy + 1)).scale = Vector3.ONE * 0.5
	var row: Array[Transform3D] = []
	for k in MARKS:
		row.append(Transform3D(Basis(Vector3.UP, _angle(k)), mark(k) + Vector3(0.0, -0.05, 0.0)))
	many("marks", row, Vector2(0.7, 0.7), 0.4, func(c: PoiCanvas) -> void:
		c.disc("stone", c.cx, c.cz, 3.6, c.gy, c.gy)
		c.disc("path", c.cx, c.cz, 1.8, c.gy, c.gy))
	if _where.is_empty():
		for i in GRAINS:
			_where.append(Vector2.ZERO)
			_goal.append(Vector2.ZERO)
	_hums = [stone_on()]
	_up_now = _up()
	_figure()
	for i in GRAINS:
		_where[i] = _goal[i]
	_moves = 0.0
	var grains: Array[Transform3D] = []
	for i in GRAINS:
		grains.append(_grain(i))
	many("grains", grains, Vector2(0.3, 0.3), 0.4, func(c: PoiCanvas) -> void:
		c.disc("dark", c.cx, c.cz, 1.5, c.gy, c.gy))
	_lay_stone()
	if ended() == 0 or String(end_row().get("stays", "")) != "":
		folk("listener", tale_row().get("who", doc["who"]), _who_at(), _up() if int(end_row().get("turned", 0)) == 0 else _up() - PI * 0.5, String(end_row().get("does", "idle_look")))
	if ended() == 0:
		fine("slate", _slate_at(), _up() + PI, 4.0, Vector2(0.75, 0.3), 1.6, _draw_slate, tale)
	elif String(end_row().get("rim", "")) != "":
		fine("at_rim", _slate_at(), _up() + PI, 3.0, Vector2(0.7, 0.8), 1.8, func(c: PoiCanvas) -> void:
			_draw_rim(c, String(end_row()["rim"])))


# ------------------------------------------------------------------ where it lies

## The evenest round of ground out before the spire's own.
func _room() -> Vector3:
	var best := Vector3.INF
	var least := INF
	for m: Variant in doc["out_m"]:
		for a: float in [0.0, 0.45, -0.45, 0.9, -0.9]:
			var way := PoiBody.turn(Vector2(sin(a), cos(a)), yaw)
			var c := at(0.0, half.y) + Vector3(way.x, 0.0, way.y) * float(m)
			c.y = PlaceMoments.ground(lv, c)
			var bad := absf(a) * 0.2
			for q in 8:
				var f := Vector3(sin(TAU * float(q) / 8.0), 0.0, cos(TAU * float(q) / 8.0))
				bad += way_cost(c, f, rule("mark_m") - 1.0) + 2.0 * maxf(absf(PlaceMoments.ground(lv, c + f * rule("mark_m")) - c.y) - 0.25, 0.0)
			if bad < least:
				least = bad
				best = c
		if least < 1.0:
			break
	return foot(best)


## The way out of the sand that is up in the picture: at the spire, away from whoever comes.
func _up() -> float:
	var d := at(0.0, 0.0) - mid_
	return atan2(d.x, d.z)


func _angle(k: int) -> float:
	return _up() + PI + TAU * (float(k) + 0.5) / float(MARKS)


func mark(k: int) -> Vector3:
	var a := _angle(k)
	return foot(mid_ + Vector3(sin(a), 0.0, cos(a)) * rule("mark_m"))


func _slate_at() -> Vector3:              # between the first mark and the last, where he comes from
	var a := _up() + PI
	return foot(mid_ + Vector3(sin(a), 0.0, cos(a)) * (rule("mark_m") + 0.7))


func _who_at() -> Vector3:
	var a := _up() + PI - 0.32
	if int(end_row().get("turned", 0)) != 0:      # where the picture points, now that it has come round
		a = _up() + PI * 0.5
	return foot(mid_ + Vector3(sin(a), 0.0, cos(a)) * (rule("mark_m") + 1.3))


func stone_on() -> int:
	return num("stone") - 1


## The two marks that draw the picture: another pair at every place, and never the one that the stone lies on at first.
func pair() -> Array[int]:
	var free: Array[int] = []
	for k in MARKS:
		if k != int((doc["first"] as Array)[0]):
			free.append(k)
	var a: int = free[int(draw01("a", false) * 4.999)]
	free.erase(a)
	return [a, free[int(draw01("b", false) * 3.999)]]


# ------------------------------------------------------------------ the figure

## How many of the two right marks sound.
func right_now() -> int:
	var n := 0
	for k in pair():
		if k in _hums:
			n += 1
	return n


func strokes(half_no: int) -> Array:
	return (end_row().get("draws", tale_row().get("draws", doc["draws"])) as Array)[half_no]


## Where every grain wants to lie, by what sounds.
func _figure() -> void:
	var two := pair()
	var key := 1
	for k in _hums:
		key += 3 * k * k + 5
	_eyes.clear()
	_base.clear()
	var per := GRAINS / 2
	var side := -1.0 if ended() != 0 and int(end_row().get("turned", 0)) != 0 else 1.0
	for h in 2:
		var is_drawn: bool = two[h] in _hums or ended() != 0
		var pts := _along(strokes(h), per) if is_drawn else PackedVector2Array()
		var petals := 2 + (key + h) % 5
		for i in per:
			var g: Vector2
			if is_drawn:
				g = pts[i] * 2.5 * Vector2(side, side)
			else:                                         # rings and flowers, on this half of the sand
				var a := PI * float(i) / float(per) + (PI * 0.5 if h == 0 else -PI * 0.5)
				var r := 1.55 + 0.85 * cos(float(petals * 2) * a)
				if i % 4 == 0:
					r = 0.45 + 0.2 * float(key % 3)
				g = Vector2(sin(a + PI * 0.5), cos(a + PI * 0.5)) * r
			_goal[h * per + i] = g
	_base = _goal.duplicate()
	_moves = rule("sand_s")


## So many points set evenly along some strokes [x0, y0, x1, y1].
static func _along(lines: Array, n: int) -> PackedVector2Array:
	var all := 0.0
	for l: Array in lines:
		all += Vector2(float(l[0]), float(l[1])).distance_to(Vector2(float(l[2]), float(l[3])))
	var out := PackedVector2Array()
	for i in n:
		var d := all * (float(i) + 0.5) / float(n)
		for l: Array in lines:
			var a := Vector2(float(l[0]), float(l[1]))
			var b := Vector2(float(l[2]), float(l[3]))
			var m := a.distance_to(b)
			if d <= m or l == lines[-1]:
				out.append(a.lerp(b, clampf(d / maxf(m, 0.001), 0.0, 1.0)))
				break
			d -= m
	return out


func _grain(i: int) -> Transform3D:
	var p := Vector3(-_where[i].x, 0.0, _where[i].y).rotated(Vector3.UP, _up_now)
	return Transform3D(Basis(Vector3.UP, float(i) * 0.7).scaled(Vector3(0.38, 0.38, 0.38)), mid_ + p + Vector3(0.0, 0.045, 0.0))


func _run_sand(dt: float) -> void:
	if _moves <= 0.0:
		return
	_moves -= dt
	var k := 1.0 if _moves <= 0.0 else minf(dt * float(GRAINS) / float(AT_ONCE) * 3.5, 1.0)
	for q in (GRAINS if _moves <= 0.0 else AT_ONCE):
		_next = (_next + 1) % GRAINS
		if _where[_next].distance_squared_to(_goal[_next]) > 0.0001:
			_where[_next] = _where[_next].lerp(_goal[_next], k)
			put_one("grains", _next, _grain(_next))


## Its eyes go after him: the grains of the last strokes of each half lean to where he stands.
func _look_after(p: Vector3) -> void:
	var n := int(rule("eyes"))
	if n == 0 or _moves > 0.0 or right_now() < 2 and ended() == 0:
		return
	var d := (p - mid_).rotated(Vector3.UP, -_up_now)
	var to := Vector2(-d.x, d.z).limit_length(4.0) * 0.045
	for h in 2:
		for i in n:
			var g := GRAINS / 2 * (h + 1) - 1 - i
			var want := _base[g] + to
			if _where[g].distance_to(want) > 0.02:
				_where[g] = _where[g].move_toward(want, 0.012)
				put_one("grains", g, _grain(g))


# ------------------------------------------------------------------ what stands there

func _lay_stone() -> void:
	fine("stone", _stone_at, _over_m * 1.3, 3.0, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
		lump(c, "stone2", Vector3(0.0, 1.1, 0.0), Vector3(1.2, 1.12, 1.2), 0.1)
		for q in 5:                                      # the vein that hums
			lump(c, "glow", Vector3(1.15 * cos(float(q) * 0.5), 0.5 + 0.35 * float(q), 1.15 * sin(float(q) * 0.5)), Vector3(0.16, 0.2, 0.16), 0.0))


## Four times as large as it is. What is on it is a third of the picture, as it will lie.
func _draw_slate(c: PoiCanvas) -> void:
	for x: float in [-0.5, 0.5]:
		bar(c, "timber", Vector3(x, 0.0, 0.1) * 4.0, Vector3(x * 0.75, 1.5, -0.12) * 4.0, 2)
	bar(c, "timber", Vector3(-0.5, 0.5, 0.0) * 4.0, Vector3(0.5, 0.5, 0.0) * 4.0, 2)
	box(c, "timber", Vector3(-0.66, 0.54, -0.02) * 4.0, Vector3(0.66, 1.52, 0.02) * 4.0)
	box(c, "dark", Vector3(-0.6, 0.6, 0.03) * 4.0, Vector3(0.6, 1.46, 0.05) * 4.0)
	for l: Array in tale_row().get("slate", doc["slate"]):
		bar(c, "snow", Vector3(float(l[0]) * 0.5, 1.02 + float(l[1]) * 0.4, 0.085) * 4.0, Vector3(float(l[2]) * 0.5, 1.02 + float(l[3]) * 0.4, 0.085) * 4.0, 1)


func _draw_rim(c: PoiCanvas, what: String) -> void:      # three times as large
	match what:
		"chair":
			box(c, "timber", Vector3(-0.72, 1.3, -0.72), Vector3(0.72, 1.42, 0.72))
			for x: float in [-0.66, 0.66]:
				bar(c, "timber", Vector3(x, 0.0, 0.62), Vector3(x, 1.3, 0.62), 1)
				bar(c, "timber", Vector3(x, 0.0, -0.66), Vector3(x, 3.0, -0.8), 1)
			for y: float in [2.0, 2.5, 3.0]:
				box(c, "timber", Vector3(-0.66, y, -0.8), Vector3(0.66, y + 0.2, -0.76))
		"spade":
			bar(c, "timber", Vector3(0.0, 0.7, 0.0), Vector3(0.3, 3.9, -0.4), 1)
			box(c, "timber", Vector3(0.0, 3.9, -0.45), Vector3(0.6, 4.05, -0.35))
			box(c, "rust", Vector3(-0.35, 0.0, -0.06), Vector3(0.35, 0.9, 0.06))
		"bag":
			lump(c, "canvas", Vector3(0.0, 0.85, 0.0), Vector3(0.9, 0.85, 0.75), 0.05)
			c.disc("canvas", c.cx, c.cz, 2.6, c.vy(1.6), c.vy(1.95))
			c.ring("rope", c.cx, c.cz, 3.4, 2.2, c.vy(1.62), c.vy(1.7))
		"lid":
			bar(c, "timber", Vector3(0.0, 0.0, 0.0), Vector3(0.0, 4.6, 0.0), 1)
			bar(c, "timber", Vector3(0.0, 4.6, 0.0), Vector3(0.0, 4.9, -1.9), 1)
			bar(c, "rope", Vector3(0.0, 4.9, -1.9), Vector3(0.0, 4.0, -1.9), 1)
			lump(c, "snow", Vector3(0.0, 3.55, -1.9), Vector3(0.55, 0.55, 0.1), 0.0)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("whole") != 0:
		return [{"key": "answer", "at": _slate_at(), "reach": 2.2, "text": word("answer")}]
	if num("met") == 0:
		return [{"key": "look", "at": _slate_at(), "reach": 2.2, "text": word("look")}]
	if rolling:
		var k := _near_mark(me())
		return [{"key": "lay", "at": mark(k), "reach": 1.3, "text": word("lay")}] if k >= 0 else []
	var out: Array = [{"key": "roll", "at": _stone_at, "reach": 1.5, "text": word("roll")}]
	if flat(me(), _slate_at()) < 1.5 and flat(me(), _stone_at) > 1.5:
		out.append({"key": "again", "at": _slate_at(), "reach": 1.5, "text": word("look_on")})
	return out


func _near_mark(p: Vector3) -> int:
	for k in MARKS:
		if flat(p, mark(k)) < 1.3:
			return k
	return -1


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"again":
			say("slate")
		"roll":
			rolling = true
			cue("roll", _stone_at, -4.0)
			say("rolls")
		"lay":
			var k := _near_mark(me())
			if k < 0:
				return
			rolling = false
			put("stone", k + 1)
			_stone_at = mark(k)
			_lay_stone()
			cue("lay", _stone_at, -2.0)
			_on_s = 0.0
		"answer":
			_ask()


func _ask() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(c: String) -> void:
	if num("whole") != 0 and c in ["one", "other"]:
		end(c)


# ------------------------------------------------------------------ every frame

func near(dt: float, p: Vector3) -> void:
	if ended() == 0:
		pm.pl.bodies.elsewhere["%s/person:listener" % id] = Time.get_ticks_msec() + 1500
	if flat(p, mid_) > 40.0:
		return
	_run_sand(dt)
	_look_after(p)
	if ended() != 0 or num("whole") != 0:
		return
	if rolling:
		_roll(dt, p)
	var k := _near_mark(p) if flat(p, mid_) > rule("mark_m") - 1.0 else -1
	if k >= 0 and flat(p, mark(k)) > 0.85:
		k = -1
	_on_s = _on_s + dt if k == _on else 0.0
	_on = k
	if _on_s < rule("hum_s") or num("met") == 0:
		return
	var now: Array[int] = []
	if not rolling:
		now.append(stone_on())
	if _on >= 0 and not _on in now:
		now.append(_on)
	now.sort()
	if now != _hums:
		_change(now)
	if right_now() == 2 and _on >= 0 and not rolling:
		_held += dt
		if _held > rule("sand_s") + 1.2:
			put("whole", 1)
			cue("whole", mid_, 4.0, 0.7)
			_ask()
	else:
		_held = 0.0


## Another figure. What it is he is told in words as well, the first time for each kind of it.
func _change(now: Array[int]) -> void:
	_hums = now
	_held = 0.0
	if _on >= 0:                              # it turns to him; no grain jumps for that, they run
		var to := _angle(_on) + PI
		for i in GRAINS:
			var q := Vector3(-_where[i].x, 0.0, _where[i].y).rotated(Vector3.UP, _up_now - to)
			_where[i] = Vector2(-q.x, q.z)
		_up_now = to
	_figure()
	cue("sand", mid_, -4.0, 0.9 + 0.05 * float(now.size()))
	var n := right_now()
	if n == 2:
		say("whole")
	elif n == 1:
		if _best < 1 or _on in pair() and not _tried.has(_on):
			_best = 1
			say("half" if _on in pair() else "half_stone")
			_tried[_on] = true
	elif _on >= 0 and not _tried.has(_on):
		_tried[_on] = true
		put("seen", mini(num("seen") + 1, 9))
		say("none" if num("seen") != 2 else "more")


## It goes along before his feet; left behind, it lies where it lies.
func _roll(dt: float, p: Vector3) -> void:
	var d := flat(p, _stone_at)
	if d > rule("lost_m"):
		rolling = false
		var best := 0
		for k in MARKS:
			if flat(_stone_at, mark(k)) < flat(_stone_at, mark(best)):
				best = k
		put("stone", best + 1)
		_stone_at = mark(best)
		_lay_stone()
		say("left_it")
		return
	var ahead := looks()
	var want := p + Vector3(ahead.x, 0.0, ahead.y) * 0.95
	if d > 0.7 and legs() < 0.3:
		return
	var was := _stone_at
	var q := _stone_at.move_toward(Vector3(want.x, _stone_at.y, want.z), dt * maxf(legs() + 1.0, 2.0))
	_over_m += flat(was, q)
	_stone_at = foot(q) if flat(was, q) > 0.01 else q
	var s := get_thing("stone")
	s.global_transform = Transform3D((Basis(Vector3.UP, atan2(ahead.x, ahead.y)) * Basis(Vector3.RIGHT, 0.35 * sin(_over_m * 2.4))).scaled(Vector3.ONE / 3.0), _stone_at)
