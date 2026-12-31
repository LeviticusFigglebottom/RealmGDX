extends PlaceMoment
## The monster lair: the wall. The old one sleeps by day. Its youngest, as large as a cow, has found out that it has a forehead, and plays
## some way off, where nobody there wakes. Apart from the lair stands a thing that wants breaking. He stands before it with his back to it;
## the young one trots round, paws, shuts its eyes and comes; he steps out of its line, and it finds the thing. Three such, and it breaks.
## Gone while it still paws, it follows him and is disappointed; there when it comes, he sits in the grass.
## Kept: `met`, `hits` (how often it has found the thing), `late`, `early`. A run that a load cuts off begins again.

enum {LIES, COMES, PAWS, RUNS, SITS}

const DOWN := Vector3(0.0, 0.06, 0.0)
const WANTS := 3
const FINE := 0.5                         # the stump and its bees are drawn twice as large and set down small
const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")      # (its `role`: a dye by its own name)

var mode := LIES
var young := {}                           # {pos, yaw, clip}
var target := Vector3.INF                 # the thing
var lane := Vector3.ZERO                  # the best way before it to stand and run
var _in := Vector3.ZERO                   # from the thing to the den
var _t := 0.0
var _from := Vector3.ZERO                 # its line, once it has chosen it
var _line := Vector3.ZERO
var _long := 0.0
var _gone := 0.0
var _stood := Vector3.ZERO                # where he stood when it began to paw
var _far := 0.0                           # so long nobody has stood where one stands
var _told_far := false
var _night := false
var _floor := INF
var _bees: Array[Transform3D] = []


func ready() -> void:
	if target == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		target = way_out(at(0.0, half.y + 0.5), doc["out_m"], [0.0, 0.35, -0.35, 0.7, -0.7])
		var b := at(0.0, 0.0) - target
		_in = Vector3(b.x, 0.0, b.z).normalized()
		lane = _best_lane()
	mode = LIES
	_t = 0.0
	_night = not in_hours()
	young = {"pos": beside(), "yaw": atan2(lane.x, lane.z), "clip": "rest", "coat": 1, "scale": rule("young_k")}
	host_of("young", "dire_boar", [young], 90.0)
	_lay()
	_dust_away()
	_speaker()


## Before the thing it should be even and open for as long as it runs, and not on the den's side.
func _best_lane() -> Vector3:
	var best := -_in
	var least := INF
	for q in 8:
		var way := (-_in).rotated(Vector3.UP, TAU * float(q) / 8.0)
		if way.dot(_in) > 0.5:
			continue
		var bad := way_cost(target, way, rule("run_m")) + 0.15 * float(mini(q, 8 - q))
		if bad < least:
			least = bad
			best = way
	return best


func _side() -> Vector3:
	return lane.cross(Vector3.UP)


func _land(q: Vector3) -> Vector3:
	return Vector3(q.x, PlaceMoments.ground(lv, q), q.z)


func beside() -> Vector3:
	return _land(target + _side() * 3.2)


func stand() -> Vector3:                  # where one stands, with one's back to it
	return _land(target + lane * 2.5)


# ------------------------------------------------------------------ what stands there

func _what() -> String:
	return String(tale_row().get("thing", doc["thing"]))


func _speaker() -> void:
	no_folk("speaker")
	if ended() == 0 and tale_row().get("speaker", doc.get("speaker")) != null and not _night:
		var p := _land(target - lane * 2.4 - _side() * 0.6)
		folk("speaker", tale_row().get("speaker", doc["speaker"]), p, StandIns.yaw_to(p, stand()))


func _lay() -> void:
	var how := String(end_row().get("id", ""))
	var stage := num("hits") if how == "" else (10 if how == "one" else 11)
	thing("target", target - DOWN, atan2(lane.x, lane.z), Vector2(2.4, 1.7), 2.6, _draw_target.bind(_what(), stage), stage < WANTS or _what() == "box", stage)
	gone("fine")
	gone("bees")
	if _what() == "stump":
		thing("fine", target - DOWN, atan2(lane.x, lane.z), Vector2(3.6, 3.0), 4.2, _draw_trunk.bind(stage), false, stage).scale = Vector3.ONE * FINE
		_bees = []
		for q in 9 if stage < 10 else 0:
			_bees.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.2), target))
		if not _bees.is_empty():
			many("bees", _bees, Vector2(0.5, 0.5), 0.6, func(c: PoiCanvas) -> void:
				D.role(c, "brass", ["saffron"])
				c.fill("brass", c.cx - 1, c.gy + 1, c.cz - 1, c.cx, c.gy + 1, c.cz)
				c.fill("dark", c.cx - 1, c.gy + 1, c.cz + 1, c.cx, c.gy + 1, c.cz + 1)
				c.fill("bone", c.cx - 2, c.gy + 2, c.cz, c.cx + 1, c.gy + 2, c.cz))
	if _what() == "log":
		thing("pit", target - DOWN + Vector3(0.0, 0.01, 0.0), atan2(lane.x, lane.z), Vector2(1.7, 1.7), 1.0, _draw_pit.bind(stage), false, stage)


static func _draw_target(c: PoiCanvas, what: String, stage: int) -> void:
	match what:
		"stump":
			_draw_stump(c, stage)
		"box":
			_draw_cart(c, stage)
		"log":
			if stage < WANTS:
				bar(c, "bark", Vector3(-2.0, 0.62, 0.08 * float(stage)), Vector3(2.0, 0.62, 0.08 * float(stage)), 9)
				for s: float in [-1.0, 1.0]:
					lump(c, "plank", Vector3(s * 2.1, 0.62, 0.08 * float(stage)), Vector3(0.14, 0.42, 0.42), 0.0)
			else:
				lump(c, "soil", Vector3(-1.6, 0.05, -1.1), Vector3(0.7, 0.3, 0.4), 0.2)


## What of the stump bears a blow: the shape of it is drawn over this, finer (_draw_trunk).
static func _draw_stump(c: PoiCanvas, stage: int) -> void:
	if stage < WANTS:
		c.disc("dark", c.cx, c.cz, 5.6, c.gy, c.gy + 7)
	else:
		for s: float in [-1.0, 1.0]:
			box(c, "dark", Vector3(s * 0.55, 0.0, -0.2), Vector3(s * 1.5, 0.12, 0.2))


## A hollow oak that broke off above a man's belt: round, ribbed with bark, spread out into roots, its rim in splinters, pale inside; then
## with a crack down its front in which something yellow shines; then fallen open in two halves.
static func _draw_trunk(c: PoiCanvas, stage: int) -> void:
	D.role(c, "honey", ["saffron"])
	D.role(c, "bell", ["madder"])
	D.role(c, "stalk", ["tuft"])
	if stage < WANTS:
		for y in 25:
			for k in range(-23, 24):
				for i in range(-23, 24):
					var a := atan2(float(i), float(k))
					var root := maxf(cos(a * 6.0 + 0.5), 0.0)
					var rad := 13.6 + 1.0 * sin(a * 2.0 + 1.0) + 0.9 * absf(sin(a * 13.0)) + (3.0 + 6.5 * root) * exp(-float(y) / 3.6)
					var d := Vector2(i, k).length()
					var rim := 19.0 + 3.6 * sin(a * 3.0 + 0.7) + 2.6 * sin(a * 11.0)
					if d > rad or d < rad - 5.5 and d < 10.0 and y > 2 or float(y) > rim:
						continue
					var split := absf(float(i)) < 0.6 + 1.25 * float(stage) * float(y) / 14.0 and k > 0 and y > 9 - 3 * stage and stage > 0
					if split and d > 11.0:
						continue
					var what := "bark" if absf(sin(a * 13.0)) < 0.42 else "logwall"
					if d < rad - 2.4 or float(y) > rim - 1.6 and d < rad - 1.2:
						what = "straw" if d > 10.0 else "dark"
					if split:
						what = "honey"
					c.fill(what, c.cx + i, c.gy + y, c.cz + k, c.cx + i, c.gy + y, c.cz + k)
		for q in 5:                            # moss on the side where the rain comes from
			lump(c, "moss", Vector3(-1.55 + 0.12 * float(q), 0.35 + 0.42 * float(q % 3), -0.6 + 0.3 * float(q)), Vector3(0.2, 0.3, 0.3), 0.4)
		return
	for s: float in [-1.0, 1.0]:                 # two troughs, bark below, pale above, their broken ends outward
		for i in range(3, 27):
			var far := float(i)
			for k in range(-15, 16):
				for y in 16:
					var d2 := Vector2(float(k), float(y) - 12.5).length()
					var rad2 := 13.0 + 0.8 * absf(sin(float(k) * 0.9)) - 0.12 * far
					var a4 := atan2(float(k), float(y) - 12.5)
					if d2 > rad2 or d2 < rad2 - 3.2 or far > 23.0 + 3.0 * sin(a4 * 9.0):
						continue
					c.fill("straw" if d2 < rad2 - 1.5 else ("bark" if absf(sin(float(k) * 0.9)) < 0.4 else "logwall"), c.cx + int(s) * i, c.gy + y, c.cz + k, c.cx + int(s) * i, c.gy + y, c.cz + k)
		if stage < 10:                          # the combs, one behind the other
			for q in 4:
				lump(c, "honey", Vector3(s * (0.8 + 0.6 * float(q)), 1.25, 0.0), Vector3(0.2, 0.85, 1.05), 0.12)
	if stage == 10:                             # foxgloves
		for q in 7:
			var p := Vector3(-0.75 + 0.25 * float(q), 0.0, 0.35 * sin(float(q) * 2.1))
			var hv := 2.4 + 0.5 * float(q * 5 % 4)
			bar(c, "stalk", p, p + Vector3(0.06 * float(q - 3), hv, 0.0), 1)
			lump(c, "stalk", p + Vector3(0.0, 0.2, 0.0), Vector3(0.3, 0.2, 0.3), 0.4)
			for b in 6:
				var u := 0.42 + 0.1 * float(b)
				lump(c, "bell", p + Vector3(0.06 * float(q - 3) * u + 0.1 * (1.0 if b % 2 == 0 else -1.0), hv * u, 0.1), Vector3(0.15 - 0.012 * float(b), 0.13, 0.15 - 0.012 * float(b)), 0.0)


## They go in and out at the rim, and round it.
func _fly() -> void:
	for q in _bees.size():
		var a := time * (1.3 + 0.17 * float(q)) * (1.0 if q % 2 == 0 else -1.0) + float(q) * 2.4
		var rad := 0.55 + 0.4 * absf(sin(time * 0.7 + float(q)))
		var p := target + Vector3(sin(a) * rad, 1.35 + 0.35 * sin(time * 1.1 + float(q) * 1.7), cos(a) * rad)
		put_one("bees", q, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.2), p))


## A box on wheels, of oak, with bands round it; one wheel is gone, and it leans.
static func _draw_cart(c: PoiCanvas, stage: int) -> void:
	box(c, "plank", Vector3(-1.3, 0.5, -0.7), Vector3(1.3, 1.75, 0.7))
	box(c, "timber", Vector3(-1.45, 0.38, -0.8), Vector3(1.45, 0.5, 0.8))
	box(c, "timber", Vector3(-1.4, 1.75, -0.8), Vector3(1.4, 1.9, 0.8))
	for q in 3:
		if q >= stage or stage >= WANTS and q == 0:
			var x := -0.95 + 0.95 * float(q)
			box(c, "iron", Vector3(x - 0.07, 0.5, 0.7), Vector3(x + 0.07, 1.8, 0.82))        # theme-lint: ok (a palette role)
	for x: float in [-1.0, 0.95]:
		c.ring("timber", c.vi(x), c.vk(-0.95), 4.2, 3.0, c.gy, c.gy)
		box(c, "timber", Vector3(x - 0.45, 0.0, 0.84), Vector3(x + 0.45, 0.75 if x < 0.0 else 0.3, 0.95))
	box(c, "dark", Vector3(-0.14, 1.0, 0.7), Vector3(0.14, 1.3, 0.86))
	if stage < WANTS:
		return
	box(c, "dark", Vector3(-1.1, 0.62, 0.5), Vector3(1.1, 1.62, 0.84))                       # its side is down
	box(c, "plank", Vector3(-1.15, 0.0, 0.95), Vector3(1.15, 0.12, 1.55))
	if stage < 10:
		lump(c, "rust", Vector3(0.0, 0.18, 1.1), Vector3(1.0, 0.26, 0.45), 0.35)
		lump(c, "rust", Vector3(0.0, 0.72, 0.62), Vector3(0.8, 0.2, 0.2), 0.3)
	elif stage == 10:                            # a wren has moved in
		lump(c, "moss", Vector3(0.6, 0.82, 0.62), Vector3(0.28, 0.24, 0.2), 0.2)
		box(c, "dark", Vector3(0.56, 0.8, 0.8), Vector3(0.68, 0.92, 0.88))
	else:                                        # a board, and what has been left of it
		box(c, "bone", Vector3(-0.7, 1.25, 0.86), Vector3(0.7, 1.6, 0.94))
		box(c, "dark", Vector3(-0.5, 1.4, 0.94), Vector3(0.5, 1.46, 1.0))


static func _draw_pit(c: PoiCanvas, stage: int) -> void:
	if stage < WANTS:                            # a lid of sticks and leaves
		for q in 9:
			bar(c, "deadwood", Vector3(-1.2 + 0.3 * float(q), 0.08, -1.2), Vector3(-1.1 + 0.28 * float(q), 0.08, 1.2), 1)
		lump(c, "leaf", Vector3(0.0, 0.08, 0.0), Vector3(1.2, 0.08, 1.1), 0.4)
		return
	if stage == 10:                              # filled in, and planted
		c.disc("soil", c.cx, c.cz, 9.0, c.gy, c.gy)
		for q in 8:
			var a := float(q) * TAU / 8.0
			lump(c, "leaf", Vector3(sin(a) * 0.7, 0.2, cos(a) * 0.7), Vector3(0.16, 0.2, 0.16), 0.3)
			lump(c, "cloth", Vector3(sin(a) * 0.7, 0.06, cos(a) * 0.7), Vector3(0.12, 0.1, 0.12), 0.0)
		return
	c.disc("dark", c.cx, c.cz, 7.6, c.gy, c.gy)
	c.ring("soil", c.cx, c.cz, 10.4, 7.6, c.gy, c.gy + 1)
	if stage == 11:                              # steps go down into it
		for q in 4:
			box(c, "soil", Vector3(-0.45, 0.0, 0.95 - 0.38 * float(q)), Vector3(0.45, 0.14, 0.75 - 0.38 * float(q)))
			box(c, "plank", Vector3(-0.45, 0.12, 0.95 - 0.38 * float(q)), Vector3(0.45, 0.2, 0.87 - 0.38 * float(q)))


## Dust at its feet: seven puffs along the line that it has chosen.
func _dust(show: bool) -> void:
	var rows: Array[Transform3D] = []
	for q in 7:
		var p := _land(_from + _line * (0.5 + 0.75 * float(q))) if show else Vector3(target.x, floor_y - 60.0, target.z)
		rows.append(Transform3D(Basis(Vector3.UP, float(q) * 1.7).scaled(Vector3.ONE * (1.25 - 0.13 * float(q))), p))
	many("dust", rows, Vector2(0.7, 0.7), 0.8, func(c: PoiCanvas) -> void:
		lump(c, "path", Vector3(0.0, 0.14, 0.0), Vector3(0.4, 0.22, 0.34), 0.5))


func _dust_away() -> void:
	_dust(false)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("hits") >= WANTS:
		return [{"key": "open", "at": stand(), "reach": 2.6, "text": word("open")}]
	if mode == LIES:
		return [{"key": "look", "at": stand(), "reach": 2.4, "text": word("look" if num("met") == 0 else "again")}]
	return []


func use(key: String) -> void:
	match key:
		"look":
			if not in_hours():
				say("by_night")
			elif num("met") == 0:
				ask(word("met_title"), word("met_text"), [{"id": "go", "text": word("go")}, {"id": "leave", "text": word("not_now")}])
			else:
				_play()
		"open":
			ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if id_c == "go" and num("hits") < WANTS:
		put("met", 1)
		_play()
	elif id_c in ["one", "other"] and num("hits") >= WANTS:
		end(id_c)


func _play() -> void:
	mode = COMES
	_far = 0.0
	_told_far = false
	cue("glad", young["pos"], 0.0, 1.2)
	say("stands")


# ------------------------------------------------------------------ its game

## Does he stand where one stands: before the thing, near enough that it is behind him?
func in_place(p: Vector3) -> bool:
	var d := flat(p, target)
	return d > rule("back_m") and d < rule("near_m")


func start() -> Vector3:                  # over against him, the thing at his back
	var p := me()
	var way := Vector3(p.x - target.x, 0.0, p.z - target.z)
	way = way.normalized() if way.length() > 0.3 else lane
	return _land(target + way * rule("run_m"))


func near(dt: float, p: Vector3) -> void:
	if _night == in_hours():
		_night = not _night
		_speaker()
	if not _bees.is_empty() and has_thing("bees"):
		_fly()
	if ended() != 0:
		_kept(p)
		return
	if mode == LIES or pm._asking == self:
		return
	var t := minf(dt, 0.1)
	if mode != RUNS and flat(p, target) > rule("lost_m"):
		mode = LIES
		_dust_away()
		young["pos"] = beside()
		young["clip"] = "rest"
		say("left")
		return
	_t -= t
	match mode:
		COMES:
			young["clip"] = "stand"
			if not in_place(p):
				_go(_land(target + lane * 5.0 + _side() * 3.0), 3.0, t)
				_face(p)
				_far += t
				if _far > 5.0 and not _told_far:
					_told_far = true
					say("far")
				return
			_far = 0.0
			_go(start(), 4.4, t)
			if flat(young["pos"], start()) < 0.4 and legs() < 1.2:
				mode = PAWS
				_t = rule("paws_s")
				_stood = p
				_from = young["pos"]
				_line = Vector3(p.x - _from.x, 0.0, p.z - _from.z).normalized()
				_face(p, 1.0)
				young["clip"] = "rear"
				cue("paws", _from, 2.0)
				say("paws")
		PAWS:
			_face(p)
			if flat(p, _stood) > rule("early_m"):
				put("early", mini(num("early") + 1, 99))
				mode = COMES
				_t = 0.0
				cue("sad", young["pos"], 0.0)
				say("early1" if num("early") < 2 else "early2")
				return
			if _t <= 0.0:                      # now it shuts its eyes: the line is chosen
				mode = RUNS
				_from = young["pos"]
				_line = Vector3(p.x - _from.x, 0.0, p.z - _from.z).normalized()
				_long = flat(_from, target) - rule("stops_m")
				_gone = 0.0
				young["yaw"] = atan2(_line.x, _line.z)
				_dust(true)
				cue("runs", _from, 4.0)
				say("runs")
		RUNS:
			_run(t, p)
		SITS:
			if _t <= 0.0:
				mode = COMES


func _run(t: float, p: Vector3) -> void:
	_gone += rule("run_mps") * t
	young["pos"] = _land(_from + _line * minf(_gone, _long))
	young["yaw"] = atan2(_line.x, _line.z)
	young["clip"] = "run"
	var d := Vector3(p.x - _from.x, 0.0, p.z - _from.z)
	var ahead := d.dot(_line)
	var beside_ := absf(d.dot(_line.cross(Vector3.UP)))
	if beside_ < rule("wide_m") and ahead > _gone - 0.6 and ahead < _gone + 0.9:
		_dust_away()
		mode = SITS
		_t = 3.5
		young["clip"] = "stand"
		put("late", mini(num("late") + 1, 99))
		give({"hurt": 0.03})
		cue("late", p, 3.0)
		say("late1" if num("late") < 2 else "late2")
		return
	if _gone < _long:
		return
	_dust_away()
	mode = SITS
	_t = 3.5
	young["clip"] = "stand"
	put("hits", num("hits") + 1)
	cue("hit", target, 6.0, 0.8, 90.0)
	_lay()
	if num("hits") >= WANTS:
		mode = LIES
		cue("breaks", target, 6.0, 1.0, 90.0)
	say("hit%d" % num("hits"))


func _face(p: Vector3, k := 0.15) -> void:
	young["yaw"] = lerp_angle(float(young["yaw"]), atan2(p.x - young["pos"].x, p.z - young["pos"].z), k)


func _go(to: Vector3, mps: float, dt: float) -> void:
	var at_: Vector3 = young["pos"]
	var left := flat(at_, to)
	if left < 0.05:
		return
	var way := Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized()
	if flat(at_ + way * 1.0, target) < 2.6:      # round the thing, not through it
		way = (way + Vector3(at_.x - target.x, 0.0, at_.z - target.z).normalized() * 0.9 + way.cross(Vector3.UP) * 0.5).normalized()
	young["pos"] = _land(at_ + way * minf(mps * dt, left))
	young["yaw"] = lerp_angle(float(young["yaw"]), atan2(way.x, way.z), 0.2)


## For good it lies there by day, and gets up when he comes.
func _kept(p: Vector3) -> void:
	var up := not _night and flat(p, young["pos"]) < 9.0
	young["clip"] = "stand" if up else "rest"
	if up:
		_face(p, 0.06)
