extends PlaceMoment
## The caravanserai: what goes out of the gate. He tells the keeper what he saw on the road, and it goes round the court from mouth to mouth,
## and at every mouth it grows. Whoever has it next is the one the teller turns to: if he stands there when it comes he can say how it was.
## By the gate sits somebody who takes it out into the world, and asks all four. Four times right, or four times grown: both are whole. What
## is half of either is nothing, and is sent back.
## Kept: `got` (1: it came to the gate grown, 5: it came as it was), `sent` (how often it was sent back). A round that a load cuts off begins again.

enum {QUIET, TOLD, HEARD}

const MOUTHS := ["pot", "hen", "basin", "rugs"]

var mode := QUIET
var order: Array = []                     # who has it first, second ..., of MOUTHS
var step := 0                             # how many have had it
var right := 0
var left_s := 0.0
var _seats: Dictionary = {}               # name -> where they sit
var _here := false                        # they are in the court


func ready() -> void:
	mode = QUIET
	_here = false
	_seats = {}
	_take_seats()
	if ended() != 0:
		var how := tale * 2 + (0 if String(end_row()["id"]) == "true" else 1)
		thing("board", seat("gate") + _back("gate") * 0.5, StandIns.yaw_to(seat("gate"), hub()), Vector2(0.7, 0.3), 1.9, func(c: PoiCanvas) -> void: _board(c, how), true, how)
	_court(in_hours())


# ------------------------------------------------------------------ who sits where

func hub() -> Vector3:                    # the way in, where it opens on the court
	return over(0.0, 0.0, 5.0)


## Four seats and one by the gate, wherever this court has room: level, in sight of the way in, and apart from each other.
func _take_seats() -> void:
	var taken: Array = []
	for s: Array in [["gate", -2.6, 6.6], ["pot", -5.0, 4.4], ["hen", 5.4, 5.0], ["basin", -3.4, 0.6], ["rugs", 4.6, 1.8]]:
		var best := at(0.0, 3.4)
		var least := INF
		for i in 13:
			for k in 11:
				var x := -7.5 + 1.25 * float(i)
				var z := -1.5 + 1.0 * float(k)
				if absf(x) < 1.7 or Vector2(x - 3.4, z - 7.4).length() < 2.2:      # the way in, and the keeper
					continue
				var off := Vector2(x - float(s[1]), z - float(s[2])).length()
				if off >= least:
					continue
				var p := over(x, 0.0, z)
				if taken.any(func(q: Vector3) -> bool: return flat(p, q) < 3.0) or not _free(p):
					continue
				least = off
				best = foot(p)
		taken.append(best)
		_seats[s[0]] = best


func _even(p: Vector3, r: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0.0), Vector2(-r, 0.0), Vector2(0.0, r), Vector2(0.0, -r)]:
		if absf(foot(p + Vector3(o.x, 0.0, o.y)).y - floor_y) > 0.2:      # (a rug lies on it, but no hearth)
			return false
	return true


## Beside them, `m` to the hand that has room for it.
func _beside(who: String, m: float) -> Vector3:
	var across := _back(who).cross(Vector3.UP)
	for d: float in [m, -m, m + 0.4, -m - 0.4]:
		var p := Vector3(seat(who).x, floor_y, seat(who).z) + across * d
		if _even(p, 0.35):
			return foot(p)
	return foot(seat(who) + across * m)


func _free(p: Vector3) -> bool:
	if not _even(p, 0.55):
		return false
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return true
	var way := Vector3(hub().x - p.x, 0.0, hub().z - p.z)
	var across := way.normalized().cross(Vector3.UP) * 0.4
	for h: float in [0.5, 1.4]:
		for k: float in [-1.0, 1.0]:
			var ray := PhysicsRayQueryParameters3D.create(p + across * k + Vector3(0.0, h, 0.0), hub() + across * k + Vector3(0.0, h, 0.0), 1)
			if a is CollisionObject3D:
				ray.exclude = [(a as CollisionObject3D).get_rid()]
			if not a.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return false
	return true


func seat(who: String) -> Vector3:
	return _seats.get(who, hub())


## Where one stands to speak to them: a step before them, on the side of the way in.
func before(who: String) -> Vector3:
	var p := seat(who)
	return foot(p - _back(who) * 1.1)


func _back(who: String) -> Vector3:
	var d := seat(who) - hub()
	return Vector3(d.x, 0.0, d.z).normalized()


func keeper() -> Vector3:
	return hook_at("person:keeper", 3.4, 7.4)


## The court fills at the hour, and is empty before.
func _court(on: bool) -> void:
	_here = on
	if not on:
		folks.clear()
		no_host("hen")
		for k: String in ["pot", "basin", "rugs", "lamp"]:
			gone(k)
		return
	var looks_: Dictionary = doc["people"]
	for who: String in MOUTHS:
		var r: Dictionary = looks_[who]
		folk(who, r["look"], seat(who), StandIns.yaw_to(seat(who), hub()), String(r["does"]), String(r.get("holds", "")))
	if ended() == 0:
		var g: Dictionary = tale_row().get("gate", looks_["gate"])
		folk("gate", g["look"], seat("gate"), StandIns.yaw_to(seat("gate"), hub()), String(g["does"]), String(g.get("holds", "")))
	host_of("hen", "hen", [{"pos": _beside("hen", 0.8), "yaw": yaw + 1.0, "clip": "stand"}])
	thing("pot", _beside("pot", 0.8), yaw, Vector2(0.5, 0.5), 1.0, func(c: PoiCanvas) -> void: _pot(c))
	thing("basin", foot(seat("basin") - _back("basin") * 0.55), yaw, Vector2(0.5, 0.5), 0.5, func(c: PoiCanvas) -> void: _basin(c))
	thing("rugs", _beside("rugs", 0.95), yaw, Vector2(0.8, 0.6), 0.9, func(c: PoiCanvas) -> void: _rugs(c))
	if ended() == 0:
		thing("lamp", _beside("gate", 0.6), yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void: _lamp(c))


static func _pot(c: PoiCanvas) -> void:
	for q in 3:
		bar(c, "timber", Vector3(-0.3 + 0.3 * float(q), 0.06, -0.3), Vector3(0.3 - 0.3 * float(q), 0.06, 0.3))
	box(c, "ember", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 0.1, 0.1))
	c.ring(PoiCanvas.METAL, c.cx, c.cz, 3.0, 2.0, c.gy + 2, c.gy + 4)
	c.disc(PoiCanvas.METAL, c.cx, c.cz, 2.6, c.gy + 1, c.gy + 1)
	c.disc("crop", c.cx, c.cz, 1.8, c.gy + 3, c.gy + 3)


static func _basin(c: PoiCanvas) -> void:
	c.ring("timber", c.cx, c.cz, 3.4, 2.4, c.gy, c.gy + 2)
	c.disc("water", c.cx, c.cz, 2.4, c.gy, c.gy + 1)


static func _rugs(c: PoiCanvas) -> void:
	for q in 5:
		var role: String = ["cloth", "hide", "accent", "canvas", "cloth"][q]
		box(c, role, Vector3(-0.55 + 0.06 * float(q % 2), 0.125 * float(q), -0.35), Vector3(0.5 + 0.06 * float(q % 3), 0.125 * float(q) + 0.06, 0.35))


static func _lamp(c: PoiCanvas) -> void:
	c.disc("rust", c.cx, c.cz, 1.4, c.gy, c.gy)
	c.fill("lamp", c.cx, c.gy + 1, c.cz, c.cx, c.gy + 2, c.cz)
	c.lamp_light("lamp", c.at_m(c.cx, c.gy + 3, c.cz), 0.9, 4.0)


## What they have drawn by the gate, in chalk: two for each tale, as it was and as it grew.
static func _board(c: PoiCanvas, how: int) -> void:
	for x: float in [-0.5, 0.5]:
		box(c, "timber", Vector3(x, 0.0, -0.06), Vector3(x, 1.65, 0.0))
	box(c, "timber", Vector3(-0.6, 0.7, 0.0), Vector3(0.6, 1.65, 0.06))
	var art: Array = [
		["........", ".#...#..", ".#####..", ".#.#.#..", "########"],
		["#......#", ".#.##.#.", "..####..", ".##..##.", "#.####.#"],
		["...##...", "..####..", "..#..#..", "..####..", "...##..."],
		["...#....", "...##...", "...###..", "...#....", ".######."],
		["........", "...##..#", "..#####.", "...###..", "...#.#.."],
		[".#####..", "#..#..#.", "#######.", ".##.##..", "..###..."]][how]
	for r in 5:
		for q in 8:
			if String(art[r])[q] == "#":
				c.fill("bone", c.cx - 4 + q, c.gy + 12 - r, c.cz + 1, c.cx - 4 + q, c.gy + 12 - r, c.cz + 1)


# ------------------------------------------------------------------ the round

func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		QUIET:
			var out: Array = [{"key": "tell", "at": foot(keeper() + Vector3(hub().x - keeper().x, 0.0, hub().z - keeper().z).normalized() * 1.1), "reach": 1.7, "text": word("tell" if num("sent") == 0 else "tell_again")}]
			if num("got") != 0 and _here:
				out.append({"key": "gate", "at": before("gate"), "text": word("gate")})
			return out
		HEARD:
			return [{"key": "right", "at": before(order[step]), "reach": 2.0, "text": word("right")}]
	return []


func use(key: String) -> void:
	match key:
		"tell":
			if not in_hours():
				say("by_day")
				return
			_begin()
		"right":
			right += 1
			cue("huff", seat(order[step]), -4.0)
			say("fixed_" + String(order[step]))
			_next()
		"gate":
			_at_gate()


func _begin() -> void:
	put("got", 0)
	right = 0
	step = 0
	order = MOUTHS.duplicate()
	for i in range(3, 0, -1):             # another way round each time he sends it out
		var k := mini(int(draw01("round%d|%d" % [num("sent"), i]) * float(i + 1)), i)
		var was: String = order[i]
		order[i] = order[k]
		order[k] = was
	mode = TOLD
	left_s = rule("tell_s")
	cue("tells", keeper(), 0.0)
	say("begins", {"to": word("n_" + String(order[0]))})


func _next() -> void:
	var from: String = order[step]
	step += 1
	mode = TOLD
	left_s = rule("tell_s")
	var to: String = order[step] if step < order.size() else "gate"
	folks.turn(from, StandIns.yaw_to(seat(from), seat(to)))
	cue("tells", seat(from), 0.0)
	var who := word("n_" + from)
	say("goes_on", {"who": who.left(1).to_upper() + who.substr(1), "to": word("n_" + to)})


func near(dt: float, p: Vector3) -> void:
	if in_hours() != _here:
		if not in_hours():
			mode = QUIET
		_court(in_hours())
	if mode == QUIET or pm._asking == self:
		return
	if flat(p, hub()) > rule("lost_m"):      # nobody tells a story after a man who has gone
		mode = QUIET
		return
	left_s -= dt
	if left_s > 0.0:
		return
	if mode == TOLD:
		if step >= order.size():
			_come_out()
			return
		mode = HEARD
		left_s = rule("hear_s")
		cue("hears", seat(order[step]), -2.0)
		return
	if flat(p, seat(order[step])) <= rule("ear_m"):
		var who := word("n_" + String(order[step]))
		tell(word("grows%d" % (step + 1), {"who": who.left(1).to_upper() + who.substr(1)}))
	else:
		say("too_far")
	cue("laughs", seat(order[step]), 0.0)
	_next()


## It has come to the gate: whole one way or the other, or sent back.
func _come_out() -> void:
	mode = QUIET
	if right == 0 or right == order.size():
		put("got", 1 + right)
		cue("hears", seat("gate"), 0.0)
		say("waits")
		return
	put("sent", mini(num("sent") + 1, 99))
	var cost := int(rule("tea_cp"))
	if can_pay(cost):
		give({"cost_cp": cost})
	cue("laughs", seat("gate"), 0.0)
	say("half")


func _at_gate() -> void:
	var how := "true" if num("got") > 1 else "grown"
	ask(word("gate_title"), word("gate_" + how), [{"id": how, "text": word("so_" + how)}, {"id": "again", "text": word("again")}])


func chose(id_c: String) -> void:
	if id_c == "again":
		put("got", 0)
		put("sent", mini(num("sent") + 1, 99))
	elif id_c in ["true", "grown"]:
		end(id_c)
