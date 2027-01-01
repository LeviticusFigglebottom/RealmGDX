extends PlaceMoment
## The ruined tower: up where the birds sit. The stair ends on the third floor. At dusk the birds come home and settle in the air beyond
## it, for they know where the steps were, and where one of them has sat a step bears. So he stands still on the last one until a bird
## has come down before him, goes to that place, and stands still again. Whoever goes on without waiting treads on nothing, and is back
## on the last proper step. Up at the end sits somebody, and the last step turns out to have been for something.
## By day one sees only white marks hanging in the air, one above the other.
## Kept: `steps` (so many have borne him; they are there whenever he comes back), `falls`. His way up is not kept.

const PLATE := 0.55                       # half a step's width, metres

var way: Array[Vector3] = []              # the tops of the steps, the last where somebody sits
var start := Vector3.ZERO                 # the last proper place to stand
var going := false                        # the birds are home, and he has begun
var ready_n := 0                          # so many of the steps bear just now
var _dir := Vector3.BACK
var _on := -1                             # the step he stands on; -1 the tower's own floor
var _still_s := 0.0
var _fly_s := -1.0                        # the bird on its way down to step `ready_n`
var _from := Vector3.ZERO
var _birds: Array = []
var _floor := INF
var _sore_s := 0.0


func ready() -> void:
	going = false
	_on = -1
	_still_s = 0.0
	_fly_s = -1.0
	if _floor != floor_y or way.is_empty():        # (its ground has come)
		_floor = floor_y
		_plan()
	var how := String(end_row()["id"]) if ended() != 0 else ""
	ready_n = way.size() if how == "one" else num("steps")
	for i in way.size():
		if i < ready_n and how != "other" or how == "other" and i == way.size() - 1:
			_lay(i)
	if how == "":
		var at_: Array[Transform3D] = []
		for i in way.size():
			at_.append(Transform3D(Basis(Vector3.UP, float(i) * 1.9), way[i] + Vector3(0.0, 0.01, 0.0)))
		many("marks", at_, Vector2(0.4, 0.4), 0.5, _draw_mark)
	var home := in_hours()
	_birds = []
	if home:
		var n := way.size()
		for q: int in ([n - 1, n - 1, n - 1] if how == "other" else ([n - 2, n - 4, n - 5, n - 8] if how == "one" else [-1, -1, -1, -1])):
			var p := (way[q] + _side() * (0.3 - 0.3 * float(_birds.size() % 3)) if q >= 0 else _circle(_birds.size()))
			_birds.append({"pos": p, "yaw": atan2(_dir.x, _dir.z) + float(_birds.size()), "clip": "perch" if q >= 0 else "fly"})
	if _birds.is_empty():
		no_host("birds")
	else:
		host_of("birds", String(doc["bird"]), _birds, 140.0)


static func _draw_mark(c: PoiCanvas) -> void:
	lump(c, "snow", Vector3(0.0, 0.03, 0.0), Vector3(0.2, 0.1, 0.14), 0.4)
	lump(c, "snow", Vector3(0.2, 0.03, 0.16), Vector3(0.1, 0.08, 0.1), 0.4)


static func _draw_step(c: PoiCanvas) -> void:
	c.courses("stone", c.vi(-PLATE), c.gy, c.vk(-PLATE), c.vi(PLATE), c.gy + 1, c.vk(PLATE))
	box(c, "snow", Vector3(0.24, 0.13, 0.2), Vector3(0.34, 0.24, 0.34))


func _lay(i: int) -> void:
	thing("step%d" % i, way[i] - Vector3(0.0, 0.25, 0.0), atan2(_dir.x, _dir.z), Vector2(PLATE + 0.2, PLATE + 0.2), 0.6, _draw_step, true)


func _side() -> Vector3:
	return Vector3(-_dir.z, 0.0, _dir.x)


## Which way it went on: from somewhere on the boards between the head of the stair and where one looks out, straight out over the side that
## fell, as clear of walls and beams as can be had, and rather to the front, where one sees it from below.
func _plan() -> void:
	var see := hook_at("inside", 0.0, -1.0)
	var ups: Array = pm.pl.bodies.hooks_of(id, "way")
	var head: Vector3 = ups[-1]["pos"] if not ups.is_empty() else see
	var y := see.y
	head.y = y
	var n := int(rule("steps"))
	var least := INF
	for s in 5:
		var from := head.lerp(see, float(s) / 4.0)
		for q in 24:
			var a := TAU * float(q) / 24.0
			var d := Vector3(sin(a), 0.0, cos(a))
			var bad := (1.0 - PoiBody.turn(Vector2(d.x, d.z), -yaw).y) * 0.6
			for side: float in [-0.75, 0.0, 0.75]:
				for up: float in [0.35, 1.7]:
					bad += 3.0 * float(_meets(from + Vector3(-d.z, 0.0, d.x) * side + Vector3(0.0, up, 0.0), from + d * rule("apart_m") * float(n + 1) + Vector3(-d.z, 0.0, d.x) * side + Vector3(0.0, up + rule("rise_m") * float(n), 0.0)))
			for i in n:                           # over the boards it is no wonder that it bears
				var over_it := from + d * rule("apart_m") * float(i + 1) + Vector3(0.0, rule("rise_m") * float(i + 1) + 0.1, 0.0)
				bad += 0.3 * float(_meets(over_it, over_it - Vector3(0.0, 2.2, 0.0))) if bad < least else 0.0
			if bad < least:
				least = bad
				start = from
				_dir = d
	way.clear()
	for i in n:
		var off := (0.12 + 0.3 * draw01("off%d" % i, false)) * (1.0 if i % 2 == 0 else -1.0)
		way.append(start + _dir * rule("apart_m") * float(i + 1) + _side() * off + Vector3(0.0, rule("rise_m") * float(i + 1), 0.0))


func _meets(a: Vector3, b: Vector3) -> bool:
	var act := lv.get(&"player_actor") as Node3D
	if act == null or not act.is_inside_tree():
		return false
	var ray := PhysicsRayQueryParameters3D.create(a, b, 1)
	if act is CollisionObject3D:
		ray.exclude = [(act as CollisionObject3D).get_rid()]
	return not act.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func top() -> Vector3:
	return way[-1]


## Where the birds are while they wait: round and round over the end of it.
func _circle(i: int) -> Vector3:
	var a := time * 1.1 + float(i) * TAU / 4.0
	return way[way.size() / 2] + Vector3(cos(a) * (3.4 + 0.5 * float(i)), 3.2 + 0.5 * float(i) + 0.3 * sin(time + float(i)), sin(a) * (3.4 + 0.5 * float(i)))


func _somebody() -> void:
	var p := top() + _dir * 0.1 + _side() * 0.32
	if int(rule("sits")) != 0:                   # nobody here can be made to sit: she stands behind the edge, so far down that her feet hang over the country
		p = top() + _dir * (PLATE + 0.14) + _side() * 0.32 - Vector3(0.0, rule("sits_m"), 0.0)
	folk("up", tale_row()["who"], p, atan2(_dir.x, _dir.z), String(tale_row().get("does", "idle_look")))


func spots() -> Array:
	if ended() != 0 or way.is_empty():
		return []
	if not going:
		return [{"key": "wait", "at": start, "reach": 1.2, "text": word("wait")}]
	if _on == way.size() - 1:
		return [{"key": "up", "at": top(), "reach": 1.2, "text": word("up")}]
	return []


func use(key: String) -> void:
	match key:
		"wait":
			if not in_hours():
				say("by_day")
				return
			going = true
			_on = -1
			_still_s = 0.0
			if _birds.is_empty():
				for i in 4:
					_birds.append({"pos": _circle(i), "yaw": 0.0, "clip": "fly"})
				host_of("birds", String(doc["bird"]), _birds, 140.0)
			_somebody()
			cue("caw", _circle(0), 2.0)
			say("begins" if num("falls") == 0 and num("steps") == 0 else "begins_again")
		"up":
			ask(word("top_title"), word("top_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	if going and id_c in ["one", "other"]:
		going = false
		no_folk("up")
		if id_c == "other":                      # the steps behind him are gone then
			_down()
		end(id_c)


## He is back where the stair is a stair.
func _down() -> void:
	var a := lv.get(&"player_actor") as Node3D
	bear(start + Vector3(0.0, 0.12, 0.0) - me())
	if a is CharacterBody3D:
		(a as CharacterBody3D).velocity = Vector3.ZERO
	_on = -1
	_still_s = 0.0


func near(dt: float, p: Vector3) -> void:
	_fly(dt)
	if not going or pm._asking == self:
		return
	_sore_s -= dt
	if flat(p, start) > rule("gone_m") or p.y < start.y - 1.2 and _stands():      # down the tower's own stair again
		again()
		return
	for i in ready_n:
		if flat(p, way[i]) < 0.8 and absf(p.y - way[i].y) < 0.6 and (_on < 0 or i >= _on or flat(p, way[i]) < flat(p, way[_on])):
			if i != _on:
				_on = i
				_still_s = 0.0
				if i + 1 > num("steps"):
					_bears(i)
	if flat(p, start) < 0.7 and p.y > start.y - 0.4 and _on >= 0 and flat(p, way[_on]) > 0.7:
		_on = -1
	var stood := way[_on] if _on >= 0 else start
	if p.y < stood.y - rule("fall_m") and not _stands():
		_falls()
		return
	if _on != ready_n - 1 or ready_n >= way.size() or _fly_s >= 0.0:
		return
	if _on < 0 and flat(p, start) > 0.9:
		return
	_still_s = _still_s + dt if pace() < 0.25 else 0.0
	if _still_s > rule("still_s"):               # he has stood still: one of them comes down before him
		_fly_s = 0.0
		_from = _birds[0]["pos"]


## Has he ground under him? (On a stage nobody has a body that falls: there he has none as soon as he is too low.)
func _stands() -> bool:
	var a := lv.get(&"player_actor") as CharacterBody3D
	return a != null and is_instance_valid(a) and a.velocity.y > -2.5


## A step that has borne him bears for good.
func _bears(i: int) -> void:
	put("steps", i + 1)
	cue("stone", way[i], -4.0, 0.9 + 0.03 * float(i))
	_birds[0]["clip"] = "fly"
	cue("wing", way[i], 0.0)
	if i == 0:
		say("bears")
	elif i == way.size() / 2:
		say("half_way")
	elif i == way.size() - 1:
		cue("caw", way[i], 0.0)


## The birds: round and round, and one of them down to where he is to go next. (`_at` taken away: they fly, they do not walk.)
func _fly(dt: float) -> void:
	for i in _birds.size():
		var b: Dictionary = _birds[i]
		if ended() != 0 or not in_hours() and not going:
			continue
		if i == 0 and going and ready_n > maxi(_on + 1, 0) and _fly_s < 0.0 and String(b["clip"]) == "perch":
			continue                              # sits, and waits for him
		b.erase("_at")
		var was: Vector3 = b["pos"]
		if i == 0 and _fly_s >= 0.0:
			_fly_s += dt / 0.9
			var u := clampf(_fly_s, 0.0, 1.0)
			b["pos"] = _from.lerp(way[ready_n] + Vector3(0.0, 0.02, 0.0), smoothstep(0.0, 1.0, u)) + Vector3(0.0, 0.7 * sin(u * PI), 0.0)
			if u >= 1.0:
				_fly_s = -1.0
				b["clip"] = "perch"
				_lay(ready_n)
				ready_n += 1
				cue("claws", way[ready_n - 1], 0.0)
		else:
			b["clip"] = "fly"
			b["pos"] = was.lerp(_circle(i), minf(1.0, dt * 2.2))
		var v: Vector3 = (b["pos"] as Vector3) - was
		if Vector2(v.x, v.z).length() > 0.0005:
			b["yaw"] = atan2(v.x, v.z)


## He has trodden where nobody sat.
func _falls() -> void:
	put("falls", mini(num("falls") + 1, 99))
	cue("wing", me(), 6.0, 0.8)
	cue("caw", me(), 4.0, 0.9)
	_down()
	if _sore_s <= 0.0:                            # (whoever runs out there again at once has learned nothing, and is not beaten for it)
		give({"hurt": 0.03})
	_sore_s = 12.0
	if ready_n > num("steps"):                    # the one that sat there is gone too
		ready_n = num("steps")
		gone("step%d" % ready_n)
	_fly_s = -1.0
	_birds[0]["clip"] = "fly"
	say("caught")
