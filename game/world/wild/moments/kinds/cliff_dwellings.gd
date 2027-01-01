extends PlaceMoment
## The cliff dwellings: hands on the walls. By the first door, at the height of a knee, is a child's hand, and there is something about it by
## which one would know it again. The same hand is on the painted rock, on the first roof, in the room behind, always among others, each time
## larger and higher up. Whoever lays his own in the right one finds it warm; the wrong ones are cold, and hold on. When he has followed it
## all the way, a ladder that has been up for nine hundred years comes down over the edge, and it is a real one: he climbs it.
## Kept: `found` (0 to 4 so many hands; at 4 the ladder is down), `wrong` (how often he took a stranger's hand).

const PLACES := 4
const HIGH := [0.55, 0.95, 0.85, 1.25]      # how high the hand is over the floor, by the place
const BIG := [0.24, 0.3, 0.36, 0.38]      # ... and how large a voxel of it is (of the usual ones)
const APART := 0.95

var walls: Array = []                     # for each place [{pos: on the wall, out: off it, floor: where one stands}], one to three of them
var line: ClimbLine = null
var foot_at := Vector3.ZERO               # the ladder: its foot, its head, the way out from the wall
var head_at := Vector3.ZERO
var out := Vector3.BACK
var base_y := 0.0                         # the terrace: on falling land it lies well over the body's own floor
var _floor := INF
var _glow_s := 0.0
var bad_ := 0.0                           # how badly the ladder stands in this build (0: well)


func ready() -> void:
	if walls.is_empty() or _floor != floor_y:          # (its ground has come)
		_floor = floor_y
		_find()
	_glow_s = 0.0
	_no_line()
	var how := String(end_row().get("id", ""))
	for n in PLACES:
		for i in (walls[n] as Array).size():
			if how != "" or n <= num("found"):
				_hand(n, i)
	if how == "down" or how == "" and num("found") >= PLACES:
		_let_down()
	else:
		var lie := head_at - out * 0.35 + Vector3(0.0, 0.12, 0.0)
		thing("ladder_up", lie, atan2(out.x, out.z), Vector2(0.6, 1.9), 0.6, _draw_lying)
	_rim(how)


func _no_line() -> void:
	if is_instance_valid(line):
		line.remove_from_group(ClimbLine.GROUP)
		line.queue_free()
	line = null


func _let_down() -> void:
	gone("ladder_up")
	thing("ladder", foot_at, atan2(out.x, out.z), Vector2(0.6, 0.5), head_at.y - foot_at.y + 1.2, _draw_ladder.bind(head_at.y - foot_at.y + 0.7))
	_no_line()
	line = ClimbLine.put(node, foot_at, Vector3(foot_at.x, head_at.y + 0.02, foot_at.z), out, &"ladder", 0.5, 0.375)


# ------------------------------------------------------------------ what is drawn

static func _draw_ladder(c: PoiCanvas, high: float) -> void:
	for x: float in [-0.25, 0.25]:
		bar(c, "plank", Vector3(x, 0.0, 0.0), Vector3(x, high, 0.0))
	for q in range(1, int(high / 0.375)):
		bar(c, "plank", Vector3(-0.25, 0.375 * float(q), 0.0), Vector3(0.25, 0.375 * float(q), 0.0))


## Pulled up: it lies on the roof, and its two ends look out over the edge.
static func _draw_lying(c: PoiCanvas) -> void:
	for x: float in [-0.25, 0.25]:
		bar(c, "plank", Vector3(x, 0.06, -1.2), Vector3(x, 0.06, 1.2))
	for q in 6:
		bar(c, "plank", Vector3(-0.25, 0.06, -1.05 + 0.4 * float(q)), Vector3(0.25, 0.06, -1.05 + 0.4 * float(q)))


## A hand: palm, four fingers and a thumb. `mark`: 0 whole, 1 the little finger is short, 2 the middle finger is, 3 the left hand, 4 six
## fingers, 5 no thumb, 6 the first finger is short.
static func _draw_hand(c: PoiCanvas, mark: int, role: String) -> void:
	var m := -1 if mark == 3 else 1
	var tall := [4, 5, 5, 4]                                  # from the thumb's side outwards
	if mark == 1:
		tall[3] = 1
	elif mark == 2:
		tall[1] = 2
	elif mark == 6:
		tall[0] = 1
	elif mark == 4:
		tall.append(4)
	var x0 := -3
	var x1 := x0 + tall.size() * 2 - 2
	c.fill(role, c.cx + mini(m * x0, m * x1), c.gy + 2, c.cz, c.cx + maxi(m * x0, m * x1), c.gy + 6, c.cz)
	c.fill(role, c.cx + mini(m * (x0 + 1), m * (x1 - 1)), c.gy + 1, c.cz, c.cx + maxi(m * (x0 + 1), m * (x1 - 1)), c.gy + 1, c.cz)
	for f in tall.size():
		var x := c.cx + m * (x0 + f * 2)
		c.fill(role, x, c.gy + 7, c.cz, x, c.gy + 6 + int(tall[f]), c.cz)
	if mark != 5:
		c.fill(role, c.cx + m * (x0 - 1), c.gy + 3, c.cz, c.cx + m * (x0 - 1), c.gy + 5, c.cz)
		c.fill(role, c.cx + m * (x0 - 2), c.gy + 5, c.cz, c.cx + m * (x0 - 2), c.gy + 7, c.cz)


func _print(name: String, b: Basis, p: Vector3, mark: int, big: float, role: String) -> void:
	var n := thing(name, p, 0.0, Vector2(1.0, 0.5), 2.2, _draw_hand.bind(mark, role), false, mark * 10 + (1 if role == "ember" else 0))
	n.global_transform = Transform3D(b * Basis.from_scale(Vector3(big, big, big * 0.3)), p)      # (paint is thin)


## The `i`th hand at the `n`th place.
func _hand(n: int, i: int) -> void:
	var w: Dictionary = walls[n][i]
	var o: Vector3 = w["out"]
	var hers := i == right_one(n)
	var mark := int(rule("mark"))
	if not hers:
		var others: Array = (doc["others"] as Array).filter(func(q: Variant) -> bool: return int(q) != mark)
		mark = int(others[(n + i * 2) % others.size()])
	_print("hand%d_%d" % [n, i], Basis(Vector3.UP, atan2(o.x, o.z)), w["pos"], mark, float(BIG[n]), "ember" if hers and (n < num("found") or ended() != 0) else String(doc["paint"]))


## What is at the edge up there: two of them side by side, or a great many, or one that is wet; and one more afterwards, by the tale.
func _rim(how: String) -> void:
	var over_it := Basis(out.cross(Vector3.UP), out, Vector3.UP)      # flat on the roof, the fingers outwards
	var side := _roof_side()
	var n := int(rule("rim"))
	var q := 0
	for row in 3:
		for k in 10:                          # beside the ladder, and wherever there is roof along the edge
			for e: float in [1.0, -1.0]:
				var p := head_at - out * (0.42 + 0.3 * float(row)) + side * e * (0.55 + 0.32 * float(k))
				if q < n and _roof(p):
					_print("rim%d" % q, over_it, p + Vector3(0.0, 0.03, 0.0), 0 if n > 2 else (3 if q == 1 else int(rule("mark"))), 0.26, String(doc["paint"]))
					q += 1
	if how != "":
		_print("rim_more", over_it, head_at - out * 1.0 + side * 0.4 + Vector3(0.0, 0.03, 0.0), int(rule("more")), 0.34, "ember")


## Is there roof under that point, at the height of the edge?
func _roof(p: Vector3) -> bool:
	var hit := _ray(p + Vector3(0.0, 0.5, 0.0), p - Vector3(0.0, 0.4, 0.0))
	return not hit.is_empty() and absf((hit["position"] as Vector3).y - head_at.y) < 0.15


## Along the edge from the ladder's head, to the side on which the roof goes on.
func _roof_side() -> Vector3:
	var side := out.cross(Vector3.UP)
	return side if _roof(head_at - out * 0.75 + side * 0.95) or not _roof(head_at - out * 0.75 - side * 0.95) else -side


func _she() -> void:                      # she sits up there, if this is her tale
	var p := head_at - out * 0.75 + _roof_side() * 0.85
	folk("she", tale_row()["who"], p, atan2(out.x, out.z), "idle_look")


# ------------------------------------------------------------------ where things are

func right_one(n: int) -> int:
	var most := (walls[n] as Array).size()
	return int(draw01("hand%d" % n, false) * float(most)) % most


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var act := lv.get(&"player_actor") as Node3D
	if act == null or not act.is_inside_tree():
		return {}
	var ray := PhysicsRayQueryParameters3D.create(a, b, 1)
	if act is CollisionObject3D:
		ray.exclude = [(act as CollisionObject3D).get_rid()]
	return act.get_world_3d().direct_space_state.intersect_ray(ray)


func _find() -> void:
	var ways: Array = pm.pl.bodies.hooks_of(id, "way")
	var front := at(0.0, half.y - 3.0)
	var door: Vector3 = ways[2]["pos"] if ways.size() > 2 else front
	base_y = door.y - 0.125
	var roof: Vector3 = ways[-2]["pos"] if ways.size() > 6 else door      # the head of the stair: from there one sees both fronts
	walls = [_wall_round(door, 0, 1), _wall_round(hook_at("act:read", 6.0, 1.0), 1, 3), _wall_round(roof, 2, 3), _wall_round(hook("inside").get("pos", roof), 3, 2)]
	_find_ladder(signf(local(door).x + 0.001))


## `want` even bits of wall round a place he can stand at, APART from one another, each with floor before it and nothing between.
func _wall_round(o: Vector3, n: int, want: int) -> Array:
	var up := Vector3(0.0, float(HIGH[n]) + 0.15, 0.0)
	var got: Array = []
	for q in 180:
		var d := Vector3(sin(TAU * float(q) / 180.0), 0.0, cos(TAU * float(q) / 180.0))
		var hit := _ray(o + up, o + up + d * 4.2)
		if hit.is_empty():
			continue
		var nrm: Vector3 = hit["normal"]
		var p: Vector3 = hit["position"]
		if absf(nrm.y) > 0.2:
			continue
		nrm = Vector3(nrm.x, 0.0, nrm.z).normalized()
		if nrm.dot(-d) < 0.35:
			continue
		var even := true                                      # no doorway, no corner, no beam
		for s: float in [-0.18, 0.18]:
			for y: float in [-0.12, 0.3]:
				var a := p + nrm * 0.5 + nrm.cross(Vector3.UP) * s + Vector3(0.0, y, 0.0)
				var h2 := _ray(a, a - nrm * 0.62)
				even = even and not h2.is_empty() and absf((h2["position"] as Vector3).distance_to(a) - 0.5) < 0.07
		if not even:
			continue
		var stand := p + nrm * 0.45 - up
		var down := _ray(stand + Vector3(0.0, 0.9, 0.0), stand - Vector3(0.0, 0.5, 0.0))
		var y0 := maxf((down["position"] as Vector3).y, PlaceMoments.ground(lv, stand)) if not down.is_empty() else PlaceMoments.ground(lv, stand)
		if absf(y0 - o.y) > 0.32:
			continue
		stand.y = y0
		var cost := flat(stand, o) + (0.6 * float(looks_back(nrm)))
		got.append({"pos": p + nrm * 0.03 - Vector3(0.0, 0.25, 0.0), "out": nrm, "floor": stand, "cost": cost})
	got.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["cost"]) < float(b["cost"]))
	for t: Array in ([[want, APART], [want, 0.8], [2, APART], [2, 0.7]] if want > 1 else [[1, 0.0]]):      # rather two of them than three too close
		var some: Array = []
		for w: Dictionary in got:
			if some.size() < int(t[0]) and some.all(func(s: Dictionary) -> bool: return flat(s["floor"], w["floor"]) >= float(t[1])):
				some.append(w)
		if some.size() == int(t[0]):
			return some
	while got.size() < want:                                  # no wall there at all: on the ground before his feet
		got.append({"pos": o + Vector3(0.7 * float(got.size()), 0.6, 0.0), "out": Vector3.BACK, "floor": o + Vector3(0.7 * float(got.size()), 0.0, 0.6)})
	return got.slice(0, want)


## A wall that looks away from the front is seen last.
func looks_back(nrm: Vector3) -> bool:
	return PoiBody.turn(Vector2(nrm.x, nrm.z), -yaw).y < -0.3


## Where the ladder goes up: from the first roof to the second, or from the terrace to the roof on the other side; there must be floor behind
## the edge, room over it, and wall under it.
func _find_ladder(side: float) -> void:
	out = Vector3(PoiBody.turn(Vector2(0.0, 1.0), yaw).x, 0.0, PoiBody.turn(Vector2(0.0, 1.0), yaw).y)
	var least := INF
	for t: Array in doc["ladder_at"]:                         # [x (on the higher side), z before the wall, from, to]
		var x := float(t[0]) * side
		var bad := float(t[4])
		var top_y := -INF
		for dx: float in [-0.2, 0.2]:
			for dz: float in [0.35, 0.8]:
				var a := _up(x + dx, float(t[3]) + 1.75, float(t[1]) - dz)
				var hit := _ray(a, a - Vector3(0.0, 2.4, 0.0))
				if hit.is_empty() or absf((hit["position"] as Vector3).y - base_y - float(t[3])) > 0.3:
					bad += 3.0
				else:
					top_y = maxf(top_y, (hit["position"] as Vector3).y)
				bad += 3.0 * float(not _ray(_up(x + dx, float(t[3]) + 0.3, float(t[1]) - dz), a).is_empty())
		for y: float in [0.4, 1.2, 1.7]:                      # room before the wall to climb in
			var from := _up(x, float(t[2]) + y, float(t[1]) + 1.0)
			var w := _ray(from, from - out * 0.9)
			bad += 2.0 * float(not w.is_empty())
			var w2 := _ray(from, from - out * 1.4)
			bad += 0.5 * float(w2.is_empty())
		for off: Vector2 in [Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(-0.26, 0.0), Vector2(0.0, 0.24), Vector2(0.0, -0.2)]:      # and over him all the way up: a beam's end stops him at the first rung (1 January)
			var low := _up(x + off.x, float(t[2]) + 0.45, float(t[1]) + 0.32 + LineClimb.OFF + off.y)
			bad += 3.0 * float(not _ray(low, low + Vector3(0.0, float(t[3]) - float(t[2]) + 1.3, 0.0)).is_empty())
		if bad < least:
			least = bad
			bad_ = bad
			foot_at = _up(x, float(t[2]), float(t[1]) + 0.32)
			var base := _ray(foot_at + Vector3(0.0, 0.8, 0.2), foot_at - Vector3(0.0, 0.8, -0.2))
			if not base.is_empty():
				foot_at.y = (base["position"] as Vector3).y
			head_at = _up(x, float(t[3]), float(t[1]))
			if top_y > -INF:
				head_at.y = top_y


func _up(x: float, y: float, z: float) -> Vector3:      # a point of the body, its height over the terrace's ground
	return over(x, y + base_y - floor_y, z)


func last_at() -> Vector3:                # where one stands up there
	return head_at - out * 0.55


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	var n := num("found")
	if n >= PLACES:
		return [{"key": "last", "at": last_at(), "reach": 1.3, "text": word("last")}]
	var all: Array = []
	for i in (walls[n] as Array).size():
		all.append({"key": "h%d_%d" % [n, i], "at": walls[n][i]["floor"], "reach": 0.9, "text": word("hand")})
	return all


func use(key: String) -> void:
	if key == "last":
		ask(word("last_title"), word("last_text"), [{"id": "down", "text": word("down")}, {"id": "up", "text": word("up")}])
		return
	var n := num("found")
	var i := int(key.right(1))
	var w: Dictionary = walls[n][i]
	if i != right_one(n):
		put("wrong", mini(num("wrong") + 1, 99))
		cue("cold", w["pos"], 0.0, 0.8)
		say("cold%d" % (1 + num("wrong") % 3))
		pass_minutes(int(rule("wrong_min")))
		return
	put("found", n + 1)
	_glow_s = 5.0
	lamp("warm", (w["pos"] as Vector3) + (w["out"] as Vector3) * 0.5 + Vector3(0.0, 0.3, 0.0), "ember", 1.4, 4.0)
	cue("warm%d" % (n % 2 + 1), w["pos"])
	_hand(n, i)
	say("warm%d" % n)
	if n + 1 < PLACES:
		for q in (walls[n + 1] as Array).size():
			_hand(n + 1, q)
		return
	cue("ladder", head_at, 6.0, 0.9, 60.0)
	_let_down()
	if int(rule("lives")) != 0:
		_she()


func chose(id_c: String) -> void:
	if num("found") < PLACES or not id_c in ["down", "up"]:
		return
	if id_c == "up":                      # he is down again before it goes up
		var a := lv.get(&"player_actor") as Node3D
		bear(foot_at + out * 1.1 + Vector3(0.0, 0.12, 0.0) - me())
		if a is CharacterBody3D:
			(a as CharacterBody3D).velocity = Vector3.ZERO
		cue("ladder", head_at, 6.0, 1.05, 60.0)
	no_folk("she")
	end(id_c)


func near(dt: float, _p: Vector3) -> void:
	if ended() == 0 and num("found") >= PLACES and int(rule("lives")) != 0 and not folks.has_person("she"):
		_she()
	if _glow_s > 0.0:
		_glow_s -= dt
		var l := get_thing("warm") as OmniLight3D
		if l != null:
			l.light_energy = 1.4 * clampf(_glow_s / 3.0, 0.0, 1.0)
		if _glow_s <= 0.0:
			gone("warm")
