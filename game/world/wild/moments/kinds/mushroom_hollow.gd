extends PlaceMoment
## The mushroom hollow: mind your feet. In the grass before the small tenant's door stands a town as high as his boot: two walls of houses,
## one inside the other, a gate in each, and the gates are not opposite. Something has to go to the square in the middle, and he could carry
## it there in six steps if he knew where to set them. Whatever he treads on is broken, and mended, and crooked from then on.
## Kept: `met` (she has told him), `outer`, `inner` (which houses he has ever trodden on: a bit each), `stopped` (how often he was sent out).
## A way in that a load cuts off begins again at the rim.

const OUT := 0
const IN := 1

var mid_ := Vector3.INF                   # the square
var carries := false
var trip := 0                             # houses broken on this way in
var flat_now := {}                        # the houses that lie flat until he is out again: ring * 100 + number
var _floor := INF
var _quiet := 0.0                         # so long yet nobody complains
var _lies: Array[float] = []              # how the land lies along the street
var _walks: Array[float] = []             # where those who live there are, as angles


func ready() -> void:
	if mid_ == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		mid_ = _room()
		_lies.clear()
		for q in 48:
			_lies.append(foot(pt(TAU * float(q) / 48.0, street_m())).y)
	carries = false
	trip = 0
	flat_now = {}
	_lay()


# ------------------------------------------------------------------ where it lies

## The evenest round of ground before the house: over dry land, with nothing standing in it.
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
				bad += way_cost(c, Vector3(sin(TAU * float(q) / 8.0), 0.0, cos(TAU * float(q) / 8.0)), rule("outer_m") - 1.0)
			if bad < least:
				least = bad
				best = c
		if least < 1.0:
			break
	return foot(best)


func pt(angle: float, r: float) -> Vector3:
	return mid_ + Vector3(sin(angle), 0.0, cos(angle)) * r


func ring_m(ring: int) -> float:
	return rule("outer_m") if ring == OUT else rule("inner_m")


func street_m() -> float:                 # the street between the two
	return (rule("outer_m") + rule("inner_m")) * 0.5


func home_way() -> float:                 # from the square to her door
	var d := at(0.0, 0.0) - mid_
	return atan2(d.x, d.z)


func rim() -> Vector3:                    # where one kneels down
	return foot(pt(home_way(), rule("outer_m") + 1.3))


## The way out of the square through each wall: never the way he comes, never one behind the other.
func gate(ring: int) -> float:
	var side := 1.0 if draw01("side", false) < 0.5 else -1.0
	var out := home_way() + side * (1.1 + 0.9 * draw01("outer", false))
	return out if ring == OUT else out + side * (1.5 + 1.4 * draw01("inner", false))


func houses(ring: int) -> int:
	return int(TAU * ring_m(ring) / rule("house_m"))


## Is there a house at that place in the wall: not in a gate, nor where they have made him a street.
func stands(ring: int, i: int) -> bool:
	var a := TAU * float(i) / float(houses(ring))
	if absf(angle_difference(a, gate(ring))) * ring_m(ring) < rule("gate_m") * 0.5:
		return false
	return not (int(end_row().get("lane", 0)) != 0 and absf(angle_difference(a, home_way())) * ring_m(ring) < rule("gate_m") * 0.5)


func _bits(ring: int) -> int:
	return num("outer" if ring == OUT else "inner")


func broken() -> int:                     # how many he has ever trodden on
	var n := 0
	for ring in 2:
		var b := _bits(ring)
		while b != 0:
			n += b & 1
			b >>= 1
	return n


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	for ring in 2:
		var all: Array[Transform3D] = []
		for i in houses(ring):
			all.append(_house(ring, i))
		many("wall%d" % ring, all, Vector2(0.8, 0.8), 1.9, func(c: PoiCanvas) -> void:
			_draw_house(c), ring)
	var posts: Array[Transform3D] = []
	for ring in 2:
		for e: float in [-0.5, 0.5]:
			posts.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.4), foot(pt(gate(ring) + e * rule("gate_m") / ring_m(ring), ring_m(ring)))))
	many("posts", posts, Vector2(0.4, 0.4), 2.2, func(c: PoiCanvas) -> void:
		_draw_post(c))
	if _walks.is_empty():
		for q in int(rule("walkers")):
			_walks.append(TAU * (float(q) + 0.7 * draw01("w%d" % q, false)) / rule("walkers"))
	var small: Array[Transform3D] = []
	for q in _walks.size():
		small.append(_walker(q))
	many("small", small, Vector2(0.4, 0.4), 0.8, func(c: PoiCanvas) -> void:
		_draw_small(c))
	var what := String(end_row().get("stands", tale_row().get("stands", "tower")))
	_low("middle", mid_, what, 0.5)
	if ended() == 0:
		folk("tenant", doc["tenant"], foot(pt(home_way() + 0.22, rule("outer_m") + 1.7)), home_way() + PI, "idle_look")
		if not carries:
			_low("stool", foot(pt(home_way() - 0.16, rule("outer_m") + 0.9)), "stool_" + String(tale_row().get("load", "bell")), 0.6)
	elif String(end_row().get("rim", "")) != "":
		_low("at_rim", rim(), String(end_row()["rim"]), 0.5)


## A thing of theirs, drawn large and set down small: a voxel is a hand to them.
func _low(name: String, p: Vector3, what: String, k: float) -> void:
	var n := thing(name, p, home_way(), Vector2(0.9, 0.9), 2.4, func(c: PoiCanvas) -> void:
		_draw_thing(c, what), false, hash(what))
	n.scale = Vector3.ONE * k


func _house(ring: int, i: int) -> Transform3D:
	var a := TAU * float(i) / float(houses(ring))
	var p := foot(pt(a, ring_m(ring)))
	if not stands(ring, i):
		return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), p - Vector3(0.0, 0.5, 0.0))
	var k := 0.36 + 0.03 * float((i * 7 + ring * 3) % 4)
	var turned := Basis(Vector3.UP, a if ring == IN else a + PI)
	if flat_now.has(ring * 100 + i):
		return Transform3D(turned.scaled(Vector3(k * 1.15, k * 0.12, k * 1.15)), p)
	if (_bits(ring) >> i) & 1:                    # mended; one sees it
		return Transform3D(turned * Basis(Vector3(0.0, 0.0, 1.0), 0.2 if i % 2 == 0 else -0.2).scaled(Vector3(k, k * 0.88, k)), p)
	return Transform3D(turned.scaled(Vector3.ONE * k), p)


func _walker(q: int) -> Transform3D:
	var a := _walks[q]
	var p := pt(a, street_m() + 0.45 * sin(float(q) * 2.3))
	p.y = _lies[posmod(int(a / TAU * 48.0), 48)]
	return Transform3D(Basis(Vector3.UP, a + PI * 0.5).scaled(Vector3.ONE * 0.35), p)


static func _draw_house(c: PoiCanvas) -> void:
	box(c, "wall", Vector3(-0.5, 0.0, -0.36), Vector3(0.5, 0.75, 0.36))
	for q in 4:
		var w := 0.5 - 0.13 * float(q)
		box(c, "roof", Vector3(-0.58, 0.76 + 0.13 * float(q), -w), Vector3(0.58, 0.86 + 0.13 * float(q), w))
	box(c, "stone", Vector3(0.28, 0.9, -0.2), Vector3(0.42, 1.45, -0.06))
	box(c, "door", Vector3(-0.12, 0.0, 0.38), Vector3(0.12, 0.45, 0.42))
	for x: float in [-0.38, 0.28]:
		box(c, "lamp", Vector3(x, 0.32, 0.38), Vector3(x + 0.1, 0.5, 0.42))


static func _draw_post(c: PoiCanvas) -> void:
	box(c, "stone", Vector3(-0.2, 0.0, -0.2), Vector3(0.2, 1.4, 0.2))
	box(c, "roof", Vector3(-0.28, 1.42, -0.28), Vector3(0.28, 1.55, 0.28))
	box(c, "lamp", Vector3(-0.1, 1.6, -0.1), Vector3(0.1, 1.8, 0.1))


static func _draw_small(c: PoiCanvas) -> void:
	box(c, "cloth", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 0.32, 0.1))
	box(c, "bone", Vector3(-0.06, 0.36, -0.06), Vector3(0.06, 0.48, 0.06))
	box(c, "lamp", Vector3(0.16, 0.2, -0.06), Vector3(0.24, 0.34, 0.06))


static func _draw_thing(c: PoiCanvas, what: String) -> void:
	match what:
		"stool_bell", "stool_shawl", "stool_paper":      # a toadstool, with what has to go in lying on it
			box(c, "bone", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 0.5, 0.1))
			lump(c, "door", Vector3(0.0, 0.62, 0.0), Vector3(0.5, 0.16, 0.5), 0.05)
			match what:
				"stool_bell":
					box(c, "straw", Vector3(-0.1, 0.8, -0.1), Vector3(0.1, 0.98, 0.1))
				"stool_shawl":
					box(c, "accent", Vector3(-0.2, 0.8, -0.14), Vector3(0.2, 0.86, 0.14))
				"stool_paper":
					box(c, "bone", Vector3(-0.14, 0.8, -0.1), Vector3(0.14, 0.86, 0.1))
		"tower", "tower_bell", "tower_flag", "tower_foot":
			for x: float in [-0.4, 0.3]:
				for z: float in [-0.4, 0.3]:
					box(c, "timber", Vector3(x, 0.0, z), Vector3(x + 0.1, 1.5, z + 0.1))
			box(c, "plank", Vector3(-0.42, 0.8, -0.42), Vector3(0.42, 0.86, 0.42))
			for q in 3:
				box(c, "roof", Vector3(-0.5 + 0.15 * float(q), 1.5 + 0.13 * float(q), -0.5 + 0.15 * float(q)), Vector3(0.5 - 0.15 * float(q), 1.6 + 0.13 * float(q), 0.5 - 0.15 * float(q)))
			if what != "tower":
				lump(c, "straw", Vector3(0.0, 1.15, 0.0), Vector3(0.2, 0.22, 0.2), 0.0)
			if what == "tower_flag":
				box(c, "timber", Vector3(0.0, 1.85, 0.0), Vector3(0.05, 2.3, 0.05))
				box(c, "cloth", Vector3(0.08, 2.05, 0.0), Vector3(0.5, 2.28, 0.05))
			elif what == "tower_foot":
				box(c, "timber", Vector3(0.0, 1.85, 0.0), Vector3(0.05, 2.1, 0.05))
				box(c, "straw", Vector3(-0.3, 2.1, 0.0), Vector3(0.35, 2.16, 0.05))
				box(c, "straw", Vector3(-0.3, 2.1, 0.0), Vector3(-0.15, 2.3, 0.05))
		"house", "house_moss":
			_draw_house(c)
			box(c, "moss", Vector3(-0.14, 0.0, 0.4), Vector3(0.14, 0.45, 0.44))      # (the green door)
			if what == "house_moss":
				lump(c, "moss", Vector3(0.0, 0.0, 0.72), Vector3(0.6, 0.1, 0.16), 0.05)
		"table":
			c.disc("plank", c.cx, c.cz, 3.6, c.gy + 3, c.gy + 3)
			box(c, "timber", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 0.4, 0.1))
			for x: float in [-0.7, 0.62]:
				box(c, "door", Vector3(x, 0.0, -0.1), Vector3(x + 0.1, 0.5, 0.1))
		"boot":
			box(c, "hide", Vector3(-0.25, 0.35, -0.5), Vector3(0.25, 1.5, 0.0))
			box(c, "hide", Vector3(-0.25, 0.12, -0.5), Vector3(0.25, 0.5, 0.65))
			box(c, "dark", Vector3(-0.28, 0.0, -0.54), Vector3(0.28, 0.1, 0.68))
			for q in 4:
				box(c, "straw", Vector3(-0.15, 0.6 + 0.2 * float(q), 0.02), Vector3(0.15, 0.66 + 0.2 * float(q), 0.04))
		"heel":
			c.disc("stone", c.cx, c.cz, 6.4, c.gy, c.gy)
			c.disc("water", c.cx, c.cz, 5.2, c.gy, c.gy + 1)
			box(c, "straw", Vector3(-0.2, 0.2, -0.1), Vector3(0.1, 0.28, 0.1))
		"thimble":
			c.ring("stone", c.cx, c.cz, 3.0, 1.8, c.gy, c.gy + 4)
			c.disc("cloth", c.cx, c.cz, 1.8, c.gy, c.gy + 2)
		"slippers":
			for x: float in [-0.35, 0.1]:
				box(c, "cloth", Vector3(x, 0.0, -0.35), Vector3(x + 0.25, 0.1, 0.35))
				box(c, "cloth", Vector3(x, 0.1, 0.0), Vector3(x + 0.25, 0.24, 0.35))


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": rim(), "reach": 1.9, "text": word("look")}]
	if not carries:
		return [{"key": "take", "at": rim(), "reach": 1.7, "text": word("take")}]
	return [{"key": "set", "at": mid_, "reach": 1.3, "text": word("set")}]


func use(key: String) -> void:
	match key:
		"look":
			put("met", 1)
			show(word("met_title"), word("met_text"))
		"take":
			carries = true
			trip = 0
			gone("stool")
			cue("take", rim(), -4.0, 1.6)
			say("taken")
		"set":
			cue("set", mid_, 0.0, 1.9)
			ask(word("ask_title"), word("ask_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if carries and id_c in ["one", "other"]:
		var n := broken()
		end(id_c, {"trod": word("trod0") if n == 0 else (word("trod1") if n == 1 else word("trod_more"))})


# ------------------------------------------------------------------ his feet

func near(dt: float, p: Vector3) -> void:
	_quiet = maxf(_quiet - dt, 0.0)
	var d := flat(p, mid_)
	if d < 40.0:
		_stroll(dt, p, d)
	if ended() == 0:
		for hook_n: String in ["person:day", "person:night"]:      # she is out here
			pm.pl.bodies.elsewhere["%s/%s" % [id, hook_n]] = Time.get_ticks_msec() + 1500
	if d > rule("outer_m") + 0.8:
		if not flat_now.is_empty() and d > rule("outer_m") + 1.0:      # he is out: they mend what lies there
			flat_now.clear()
			_lay()
		if carries and d > rule("away_m"):
			_back("away")
		return
	if absf(p.y - mid_.y) > 2.5:
		return
	var wide := rule("tread_run_m") if legs() > rule("run_mps") else rule("tread_m")
	for ring in 2:
		if absf(d - ring_m(ring)) < wide:
			_tread(ring, p, wide)


func _tread(ring: int, p: Vector3, wide: float) -> void:
	var n := houses(ring)
	var mine := roundi(fposmod(atan2(p.x - mid_.x, p.z - mid_.z), TAU) / TAU * float(n))
	for k in range(-2, 3):
		var i := posmod(mine + k, n)
		if flat_now.has(ring * 100 + i) or not stands(ring, i) or flat(p, pt(TAU * float(i) / float(n), ring_m(ring))) > wide:
			continue
		flat_now[ring * 100 + i] = true
		trip += 1
		if ended() == 0:
			put("outer" if ring == OUT else "inner", _bits(ring) | (1 << i))
		put_one("wall%d" % ring, i, _house(ring, i))
		cue("crunch", p, -2.0, 1.7 + 0.1 * float(i % 4))
		if ended() == 0 and carries and trip >= int(rule("most")):
			put("stopped", mini(num("stopped") + 1, 99))
			_back("stop")
			return
		if _quiet <= 0.0:
			_quiet = 3.0
			say("ran" if wide > rule("tread_m") + 0.01 else "crunch" + str(1 + posmod(broken() - 1, 4)))


func _back(why: String) -> void:
	carries = false
	cue("stop", mid_, 2.0, 1.5)
	_quiet = 6.0
	say(why)
	_lay()


## They go about their business in the street, and out of his way.
func _stroll(dt: float, p: Vector3, d: float) -> void:
	var his := atan2(p.x - mid_.x, p.z - mid_.z)
	for q in _walks.size():
		var way := 1.0 if q % 2 == 0 else -1.0
		var mps := 0.22
		if d < rule("outer_m"):
			var off := angle_difference(his, _walks[q]) * street_m()
			if absf(off) < 1.1:
				way = 1.0 if off > 0.0 else -1.0
				mps = 1.6
		_walks[q] = fposmod(_walks[q] + way * mps * dt / street_m(), TAU)
		put_one("small", q, _walker(q))
