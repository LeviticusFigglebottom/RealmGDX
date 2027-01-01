extends PlaceMoment
## The shipwreck: the passenger nobody had asked about. On a cask before the hold stands the ship's half-hour glass, whole. As long as its
## sand runs it is that other day: lamps along her side, wet men on the beach who are being counted, and somebody who knocks. There are three
## small doors in her side, and they are bolted from without. Where it knocks one hears, or the cook tells it; the bolt wants three pulls, and
## the sand waits for nobody. Run out, all of it is long ago again, and he can turn the glass once more.
## Kept: `turns` (how often he has turned it), `bad` (wrong doors), `late` (how often it ran out on him). What the sand holds is never kept.

enum {STILL, RUNS, HOLDS}

const DOORS := 3
const GLASS := 0.38                       # how large a voxel of the glass is, of the usual ones
const STEP_M := 0.95                      # so far before a door one stands

var mode := STILL
var left_s := 0.0
var pulls := 0
var doors: Array = []                     # [{pos: its foot against her side, out: away from her}], aft, amidships, forward
var tried := [false, false, false]        # which of the wrong ones are open, while this sand runs
var _pull_s := 0.0                        # so long he still hangs on the bolt
var _knock_s := 0.0
var _heard := [false, false]
var _floor := INF
var _level := -1


func ready() -> void:
	if doors.is_empty() or _floor != floor_y:          # (its ground has come)
		_floor = floor_y
		_find()
	_still()
	var how := String(end_row().get("id", ""))
	_glass(how == "with")
	for i in doors.size():
		_door(i, how != "" and i == right_one())
	if how != "":
		thing("left", foot(glass() + _to(Vector2(-1.9 if how == "go" else 0.85, 0.35 if how == "go" else 0.2))), yaw, Vector2(0.8, 0.6), 1.7, _draw_left.bind(posmod(tale, 3), how == "with"))


func _still() -> void:
	mode = STILL
	left_s = 0.0
	pulls = 0
	tried = [false, false, false]
	_heard = [false, false]
	_pull_s = 0.0
	_level = -1
	for k: String in ["mate", "cook", "wet1", "wet2", "someone"]:
		no_folk(k)
	for i in 4:
		gone("lamp%d" % i)
	gone("lanterns")


# ------------------------------------------------------------------ what is drawn

## The glass on its cask; `level` 3 full .. 0 run down, `lies` on its side. (It is drawn large and set down small: a glass out of whole voxels
## would be a cupboard.)
func _glass(lies: bool, level := 0) -> void:
	thing("cask", glass(), yaw, Vector2(0.7, 0.7), 1.1, _draw_cask, true)
	var n := thing("glass", glass() + Vector3(0.0, 0.88, 0.0), yaw, Vector2(1.0, 0.7), 2.2, _draw_glass.bind(level, lies), false, level * 2 + int(lies))
	n.scale = Vector3.ONE * GLASS


static func _draw_cask(c: PoiCanvas) -> void:
	c.ring("plank", c.cx, c.cz, 3.3, 0.0, c.gy, c.gy + 1)
	c.ring("plank", c.cx, c.cz, 3.9, 0.0, c.gy + 2, c.gy + 4)
	c.ring("rust", c.cx, c.cz, 3.9, 0.0, c.gy + 3, c.gy + 3)
	c.ring("plank", c.cx, c.cz, 3.3, 0.0, c.gy + 5, c.gy + 6)


static func _draw_glass(c: PoiCanvas, level: int, lies: bool) -> void:
	if lies:
		for x: int in [-7, 6]:
			c.fill("deadwood", c.cx + x, c.gy, c.cz - 3, c.cx + x, c.gy + 6, c.cz + 3)
		for b: int in [-6, 1]:
			c.fill("snow", c.cx + b, c.gy + 1, c.cz - 2, c.cx + b + 4, c.gy + 5, c.cz + 2)
			c.fill("sand", c.cx + b, c.gy + 1, c.cz - 2, c.cx + b + 4, c.gy + 1, c.cz + 2)
		c.fill("snow", c.cx - 1, c.gy + 3, c.cz, c.cx, c.gy + 3, c.cz)
		return
	for y: int in [0, 13]:
		c.fill("deadwood", c.cx - 3, c.gy + y, c.cz - 3, c.cx + 3, c.gy + y, c.cz + 3)
	for i: int in [-3, 3]:
		for k: int in [-3, 3]:
			c.fill("deadwood", c.cx + i, c.gy + 1, c.cz + k, c.cx + i, c.gy + 12, c.cz + k)
	for b2: int in [1, 8]:
		c.fill("snow", c.cx - 2, c.gy + b2, c.cz - 2, c.cx + 2, c.gy + b2 + 4, c.cz + 2)
	c.fill("snow", c.cx, c.gy + 6, c.cz, c.cx, c.gy + 7, c.cz)
	if level < 3:
		c.fill("sand", c.cx - 2, c.gy + 1, c.cz - 2, c.cx + 2, c.gy + 3 - level, c.cz + 2)
	if level > 0:
		c.fill("sand", c.cx - 2, c.gy + 8, c.cz - 2, c.cx + 2, c.gy + 7 + level, c.cz + 2)


## A small door in her side, low, with a frame round it and a bolt across; open it hangs on one hinge.
func _door(i: int, open: bool) -> void:
	var d: Dictionary = doors[i]
	var out: Vector3 = d["out"]
	thing("door%d" % i, d["pos"], atan2(out.x, out.z), Vector2(1.4, 1.2), 2.0, _draw_door.bind(open), false, int(open))


static func _draw_door(c: PoiCanvas, open: bool) -> void:
	for x: float in [-0.68, 0.56]:
		box(c, "timber", Vector3(x, 0.0, -0.7), Vector3(x + 0.12, 1.5, 0.0))
	box(c, "timber", Vector3(-0.75, 1.5, -0.7), Vector3(0.75, 1.62, 0.06))
	box(c, "dark", Vector3(-0.55, 0.0, -0.4), Vector3(0.55, 1.45, -0.3))
	if open:
		box(c, "sand", Vector3(-0.55, 0.0, -0.28), Vector3(0.55, 0.3, -0.05))
		for q in 4:
			box(c, "plank" if q % 2 == 0 else "deadwood", Vector3(0.7, 0.05, 0.1 + 0.25 * float(q)), Vector3(0.78, 1.4, 0.3 + 0.25 * float(q)))
		return
	for q2 in 4:
		box(c, "plank" if q2 % 2 == 0 else "deadwood", Vector3(-0.55 + 0.28 * float(q2), 0.0, -0.2), Vector3(-0.3 + 0.28 * float(q2), 1.45, -0.08))
	box(c, "rust", Vector3(-0.5, 0.75, -0.02), Vector3(0.62, 0.85, 0.06))
	box(c, "rust", Vector3(0.2, 0.65, -0.02), Vector3(0.3, 0.95, 0.1))


## What is there from then on, by the tale and the end.
static func _draw_left(c: PoiCanvas, n: int, through: bool) -> void:
	match n:
		0:
			if through:                          # two small shoes
				for x: float in [-0.25, 0.1]:
					box(c, "hide", Vector3(x, 0.0, -0.18), Vector3(x + 0.14, 0.1, 0.2))
					box(c, "hide", Vector3(x, 0.1, -0.18), Vector3(x + 0.14, 0.24, -0.04))
			else:                                # a bowl on a stone
				lump(c, "stone", Vector3(0.0, 0.2, 0.0), Vector3(0.42, 0.4, 0.36), 0.12)
				c.disc("bone", c.cx, c.cz, 2.2, c.vy(0.62), c.vy(0.62))
				c.ring("bone", c.cx, c.cz, 2.8, 1.8, c.vy(0.72), c.vy(0.72))
		1:
			if through:                          # a pair of irons, open
				for x2: float in [-0.35, 0.1]:
					box(c, "rust", Vector3(x2, 0.0, -0.12), Vector3(x2 + 0.26, 0.06, -0.06))
					box(c, "rust", Vector3(x2, 0.0, -0.12), Vector3(x2 + 0.06, 0.06, 0.16))
					box(c, "rust", Vector3(x2 + 0.2, 0.0, -0.12), Vector3(x2 + 0.26, 0.06, 0.16))
			else:                                # a post with the irons on it, and three strokes
				box(c, "timber", Vector3(-0.08, 0.0, -0.08), Vector3(0.08, 1.5, 0.08))
				box(c, "plank", Vector3(-0.4, 1.0, 0.09), Vector3(0.4, 1.4, 0.14))
				for q in 3:
					box(c, "dark", Vector3(-0.2 + 0.17 * float(q), 1.1, 0.16), Vector3(-0.15 + 0.17 * float(q), 1.3, 0.2))
				box(c, "rust", Vector3(-0.3, 0.5, 0.09), Vector3(-0.1, 0.95, 0.14))
				box(c, "rust", Vector3(0.1, 0.6, 0.09), Vector3(0.3, 0.95, 0.14))
		2:
			if through:                          # a knitted cover, folded
				box(c, "cloth", Vector3(-0.26, 0.0, -0.2), Vector3(0.26, 0.14, 0.2))
			else:                                # two needles, crossed, on a stone
				lump(c, "stone", Vector3(0.0, 0.1, 0.0), Vector3(0.5, 0.3, 0.4), 0.12)
				bar(c, "bone", Vector3(-0.42, 0.4, 0.0), Vector3(0.34, 1.0, 0.0))
				bar(c, "bone", Vector3(-0.42, 1.0, 0.12), Vector3(0.34, 0.4, 0.12))
				lump(c, "cloth", Vector3(-0.2, 0.42, 0.1), Vector3(0.2, 0.16, 0.18), 0.1)


static func _draw_lantern(c: PoiCanvas) -> void:
	box(c, "timber", Vector3(-0.05, 0.0, -0.05), Vector3(0.05, 1.7, 0.05))
	box(c, "timber", Vector3(-0.05, 1.7, -0.05), Vector3(0.05, 1.76, 0.36))
	box(c, "lamp", Vector3(-0.1, 1.36, 0.22), Vector3(0.1, 1.62, 0.42))


# ------------------------------------------------------------------ where things are

func glass() -> Vector3:
	return at(0.95, 4.4)


func mate() -> Vector3:
	return at(-0.95, 7.4)


func cook() -> Vector3:
	return at(0.9, 10.4)


func _to(v: Vector2) -> Vector3:
	var q := PoiBody.turn(v, yaw)
	return Vector3(q.x, 0.0, q.y)


func right_one() -> int:                  # behind which of them it knocks
	return int(draw01("door", false) * float(DOORS)) % DOORS


func door_at(i: int) -> Vector3:          # where one stands before it
	return foot((doors[i]["pos"] as Vector3) + (doors[i]["out"] as Vector3) * STEP_M)


## Her side, from the beach: she lies otherwise in every build. The three places where the wall is most even and nothing stands before it,
## well apart, in their order from the stern to the bow.
func _find() -> void:
	doors.clear()
	var view := local(hook_at("act:view", -3.5, 7.0)).x
	var aft := signf(view) if absf(view) > 0.5 else -1.0          # (the gangplank goes up to the half with the cabin)
	var all: Array = []
	for q in 47:
		var x := -9.2 + 0.4 * float(q)
		if absf(x - view) < 1.4:
			continue                                              # the gangplank
		var zs: Array[float] = []
		for side: float in [-0.55, 0.0, 0.55]:
			for up: float in [0.5, 1.0, 1.4]:
				zs.append(_wall(x + side, up))
		var front := float(zs.max())
		var bad := (front - float(zs.min())) * 1.5 + maxf(front - 3.6, 0.0) * 4.0 + maxf(-0.6 - front, 0.0) * 4.0
		for up2: float in [0.35, 1.1]:                            # can one come to it from the beach?
			for side2: float in [-0.45, 0.0, 0.45]:
				bad += 2.0 * float(_wall(x + side2, up2, 8.5) > front + 0.45)
		var clear := at(x, front + 1.2)                           # (its foot is on the sand, not on what is over it)
		all.append({"pos": Vector3(over(x, 0.0, front + 0.12).x, clear.y, over(x, 0.0, front + 0.12).z), "out": _to(Vector2(0.0, 1.0)), "bad": bad, "x": x})
	all.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["bad"]) < float(q["bad"]))
	for d: Dictionary in all:
		if doors.size() < DOORS and doors.all(func(q: Dictionary) -> bool: return absf(float(q["x"]) - float(d["x"])) > 1.9):
			doors.append(d)
	doors.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["x"]) * aft > float(q["x"]) * aft)


## How far down the beach the first thing solid stands at `x`, `up` metres over the sand.
func _wall(x: float, up: float, from_z := 7.0) -> float:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return 2.5
	var ray := PhysicsRayQueryParameters3D.create(over(x, up, from_z), over(x, up, -3.0), 1)
	if a is CollisionObject3D:
		ray.exclude = [(a as CollisionObject3D).get_rid()]
	var hit := a.get_world_3d().direct_space_state.intersect_ray(ray)
	return local(hit["position"]).y if not hit.is_empty() else -3.0


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		STILL:
			var out: Array = [{"key": "turn", "at": foot(glass() + _to(Vector2(-0.2, 1.0))), "reach": 1.5, "text": word("turn")}]
			for i in doors.size():
				out.append({"key": "old%d" % i, "at": door_at(i), "reach": 1.2, "text": word("old")})
			return out
		RUNS:
			var now: Array = [{"key": "mate", "at": mate() + _to(Vector2(0.0, 1.0)), "text": word("mate")}, {"key": "cook", "at": cook() + _to(Vector2(0.0, 1.0)), "text": word("cook")}]
			if _pull_s <= 0.0:
				for i in doors.size():
					if not tried[i]:
						now.append({"key": "bolt%d" % i, "at": door_at(i), "text": word("bolt" if pulls == 0 or i != right_one() else "pull")})
			return now
		HOLDS:
			return [{"key": "talk", "at": door_at(right_one()), "reach": 2.0, "text": word("talk")}]
	return []


func use(key: String) -> void:
	match key:
		"turn":
			_turn()
		"mate", "cook":
			var n := 0 if key == "mate" else 1
			cue(key, mate() if n == 0 else cook(), -4.0)
			_heard[n] = true
			say("says_" + key, {"where": word("where" + str(right_one()))})
		"talk":
			_talk()
		_:
			if key.begins_with("old"):
				cue("sand", door_at(int(key.right(1))), -4.0)
				say("old_says")
			elif key.begins_with("bolt"):
				_pull(int(key.right(1)))


func _turn() -> void:
	mode = RUNS
	left_s = rule("sand_s")
	pulls = 0
	_knock_s = 1.2
	put("turns", mini(num("turns") + 1, 99))
	cue("turn", glass(), 2.0)
	cue("surf", over(0.0, 1.0, -4.0), 4.0, 0.9, 90.0)
	var at_: Array[Transform3D] = []
	var n := 0
	for x: float in [-7.0, -2.3, 2.3, 7.0]:
		var p := foot(at(x, 5.6))
		at_.append(Transform3D(Basis(Vector3.UP, yaw), p))
		lamp("lamp%d" % n, p + Vector3(0.0, 1.5, 0.0) + _to(Vector2(0.0, 0.35)), "lamp", 1.5, 8.0)
		n += 1
	many("lanterns", at_, Vector2(0.4, 0.6), 2.0, _draw_lantern)
	folk("mate", doc["who_mate"], mate(), StandIns.yaw_to(mate(), at(0.4, 12.4)), "idle_look")
	folk("cook", doc["who_cook"], cook(), StandIns.yaw_to(cook(), at(0.4, 13.4)), "idle_look")
	for q in 2:
		var w := foot(at(-0.6 + 1.3 * float(q), 13.3 + 0.4 * float(q)))
		folk("wet%d" % (q + 1), doc["who_wet"], w, StandIns.yaw_to(w, mate()), "idle_look")
	say("begins" if num("turns") == 1 else "begins_again")


func _pull(i: int) -> void:
	cue("bolt", door_at(i), 0.0, 0.9 + 0.1 * float(pulls))
	if i != right_one():
		tried[i] = true
		put("bad", mini(num("bad") + 1, 99))
		left_s -= rule("wrong_s")
		_door(i, true)
		cue("wrong%d" % (1 + num("bad") % 2), door_at(i))
		say("wrong%d" % (1 + num("bad") % 2))
		return
	pulls += 1
	if pulls < int(rule("pulls")):
		_pull_s = rule("pull_s")
		say("pull%d" % mini(pulls, 2))
		return
	mode = HOLDS                          # a grain has stuck in the neck of the glass
	_door(i, true)
	cue("opens", door_at(i), 2.0)
	var d: Dictionary = doors[i]
	var by := foot((d["pos"] as Vector3) + (d["out"] as Vector3) * 0.1)
	folk("someone", tale_row()["who"], by, atan2((d["out"] as Vector3).x, (d["out"] as Vector3).z), "idle_look")
	_talk()


func _talk() -> void:
	ask(word("ask_title"), word("ask_text"), [{"id": "go", "text": word("go")}, {"id": "with", "text": word("with")}])


func chose(id_c: String) -> void:
	if mode == HOLDS and id_c in ["go", "with"]:
		_still()
		cue("surf", over(0.0, 1.0, -4.0), 4.0, 0.9, 90.0)
		end(id_c)


# ------------------------------------------------------------------ the sand

func near(dt: float, p: Vector3) -> void:
	if mode != RUNS or pm._asking == self:
		return
	left_s -= dt
	_pull_s -= dt
	_knock_s -= dt
	var d: Dictionary = doors[right_one()]
	if _knock_s <= 0.0:
		_knock_s = rule("knock_s")
		if pulls == 0:
			cue("knock", d["pos"], 6.0, 1.0, 45.0)
	var n := get_thing("door%d" % right_one())      # it shakes a little when somebody strikes it
	if n != null:
		n.global_position = (d["pos"] as Vector3) + (d["out"] as Vector3) * (0.04 if _knock_s > rule("knock_s") - 0.25 and pulls == 0 else 0.0)
	var level := clampi(int(ceilf(left_s / rule("sand_s") * 3.0)), 0, 3)
	if level != _level:
		_level = level
		_glass(false, level)
		if level == 1:
			say("thin")
	if left_s <= 0.0 or flat(p, glass()) > rule("gone_m"):
		_runs_out()


func _runs_out() -> void:
	var near_by := flat(me(), glass()) < rule("gone_m")
	put("late", mini(num("late") + 1, 99))
	again()
	if near_by:
		cue("wave", me(), 4.0)
		give({"hurt": 0.02})
		say("run_out")
