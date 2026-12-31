extends PlaceMoment
## The gibbet cage: turn me round (MOMENTS.md 16). He tells which way he would like to look; under the cage one turns it with the pole, an
## eighth at a time, and at the post one pushes in the pin. Wrong, and it swings back with his face to the town. Right, and he says where
## his share lies: so many paces the way he looks. The cage is one of ours, in place of the body's own, which is hidden meanwhile: it has
## a front (a sleeve through the bars; in the third tale a door). Kept: told, town, dir (eighths clockwise from north, and one), set, far.

const DOWN := 23                          # voxels from the hook to the cage's floor

var _hang := Vector3.ZERO                 # the hook it hangs from
var _post := Vector3.ZERO                 # the foot of the post it is made fast to, or of the nearest leg
var _legs := false                        # it hangs in the middle of three legs
var _floor := INF
var _town := -1
var _pin_spot := Vector3.INF
var _turned := 0.0                        # the way it hangs just now, on its way to where it was turned
var _hidden := 0
var _look := 0.0
var _called := false


func ready() -> void:
	_called = false
	_find()
	if _floor != floor_y:                  # (its ground has come: the pin stands on that)
		_floor = floor_y
		_pin_spot = Vector3.INF
	if _town < 0:
		_town = _town_dir()
	if num("town") != 0:
		_town = num("town") - 1
	_turned = _yaw_of(dir())
	_hide()
	_lamps()
	var open := is_open()
	var door := _home_is() == "post"
	thing("cage", _hang - Vector3(0.0, DOWN * S, 0.0), _turned, Vector2(1.1, 1.1), 3.2, func(c: PoiCanvas) -> void: _cage(c, door, open), false, int(open))
	thing("pin", foot(_pin_at().lerp(under() if _legs else _post, 0.35)), yaw, Vector2(0.4, 0.3), 1.3, func(c: PoiCanvas) -> void:
		c.post("timber", c.cx, c.cz, c.gy + 7, 1)
		c.fill("iron", c.cx - 1, c.gy + 6, c.cz, c.cx + 1, c.gy + 6, c.cz)      # theme-lint: ok (a palette role)
		c.fill("lamp", c.cx, c.gy + 3, c.cz + 1, c.cx, c.gy + 4, c.cz + 1))
	if ended() != 0:
		thing("hole", share(), yaw, Vector2(0.9, 0.9), 0.6, func(c: PoiCanvas) -> void:
			c.disc("dark", c.cx, c.cz, 3.0, c.gy - 1, c.gy, 1)
			lump(c, "soil", Vector3(0.45, 0.1, 0.3), Vector3(0.35, 0.22, 0.3), 0.2))


func _front() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


## Where the cage hangs and what holds it: from the body's own part and its hooks (the crow sits half a metre along the arm).
func _find() -> void:
	var ps: Array = pm.pl.bodies.made_of(id).get("parts", [])
	var n := pm.pl.bodies.node_of(id)
	_hang = n.global_transform * (ps[0]["at"] as Vector3) if n != null and not ps.is_empty() else over(2.0, 5.0, -1.0)
	var ground := Vector3(_hang.x, floor_y, _hang.z)
	var crow := hook("bird:day")
	var ghost := hook("ghost:night")
	var x := Vector3(cos(yaw), 0.0, -sin(yaw))
	_post = ground - x * 2.0
	if not crow.is_empty() and not ghost.is_empty():
		var s := signf(x.dot((crow["pos"] as Vector3) - (ghost["pos"] as Vector3)))
		var c: Vector3 = crow["pos"]
		_post = Vector3(c.x, floor_y, c.z) - x * 0.5 * s
	_legs = flat(_post, ground) < 0.6
	var told := hook("post:foot")
	if not told.is_empty():                # (three legs: the nearest leg's)
		_post = Vector3((told["pos"] as Vector3).x, floor_y, (told["pos"] as Vector3).z)
		return
	if _legs:                              # (the first leg's foot, ct/gibbet_cage.gd)
		var q := PoiBody.turn(Vector2(cos(0.5), sin(0.5)) * 2.0, yaw)
		_post = ground + Vector3(q.x, 0.0, q.y)


func _town_dir() -> int:
	var s := ValleyPlaces._session(lv)
	var best := INF
	var out := dir_of(_front())
	if s != null and s.chronicle != null and (s.chronicle as Object).has_method(&"get_settlements"):
		for t: Dictionary in pm.pl._news_towns(lv):
			var to := (t["pos"] as Vector2) - mid
			if to.length() < best:
				best = to.length()
				out = dir_of(Vector3(to.x, 0.0, to.y))
	return out


## The body's own cage out of sight while ours hangs there, and back when this moment is over. It is made anew now and then.
func _hide() -> void:
	var n := pm.pl.bodies.node_of(id)
	var ps: Array = pm.pl.bodies.made_of(id).get("parts", [])
	var hub := n.get_node_or_null("Part_" + String(ps[0]["id"])) as Node3D if n != null and not ps.is_empty() else null
	if hub == null or hub.get_instance_id() == _hidden and not hub.visible:
		return
	hub.visible = false
	_hidden = hub.get_instance_id()
	var iid := _hidden
	node.tree_exiting.connect(func() -> void:
		if is_instance_id_valid(iid):
			(instance_from_id(iid) as Node3D).visible = true)


## By night a lantern hangs at the pin, and about him there is a little light of his own while he talks: one has to see which way he hangs.
func _lamps() -> void:
	var k := ValleyPlaces.darkness(hour())
	lamp("lantern", _pin_at().lerp(under() if _legs else _post, 0.2) + Vector3(0.0, 1.25, 0.0), "lamp", 1.1 * k, 5.0)
	lamp("his", _hang - Vector3(0.0, 1.6, 0.0) + Vector3(sin(_turned), 0.0, cos(_turned)) * 0.9, "bone", 0.0 if ended() != 0 or is_open() else 0.9 * k, 3.0)


# ------------------------------------------------------------------ eighths

static func dir_of(v: Vector3) -> int:
	return posmod(roundi(atan2(v.x, -v.z) / (TAU / 8.0)), 8)


static func way(d: int) -> Vector3:
	return Vector3(sin(d * TAU / 8.0), 0.0, -cos(d * TAU / 8.0))


static func _yaw_of(d: int) -> float:
	return atan2(way(d).x, way(d).z)


## Which way he looks: to the town, until somebody turns him.
func dir() -> int:
	var d := num("dir")
	return d - 1 if d != 0 else _start()


func _start() -> int:
	return _town if _town != home() else posmod(_town + 4, 8)


func _home_is() -> String:
	return String(tale_row()["home"])


## Which way he would like to look.
func home() -> int:
	match _home_is():
		"town":
			return posmod(_town + 4, 8)
		"post":
			return dir_of(_post - Vector3(_hang.x, _post.y, _hang.z))
	var d := int(draw01("home", false) * 4.0) * 2
	return posmod(d + 2, 8) if d == _town else d


func _clue() -> String:
	return word("clue_" + (["n", "", "e", "", "s", "", "w", ""][home()] if _home_is() == "sun" else _home_is()))


func is_open() -> bool:
	return _home_is() == "post" and num("set") == 1


func talks() -> bool:
	var h: Array = tale_row().get("hours", doc["hours"])
	return PoiBodyStand.hour_in(hour(), float(h[0]), float(h[1]))


# ------------------------------------------------------------------ what is done

func under() -> Vector3:
	return foot(Vector3(_hang.x, floor_y, _hang.z))


## Where he stands to push in the pin: before the post, or to one side of it when something stands there.
func _pin_at() -> Vector3:
	if _pin_spot != Vector3.INF:
		return _pin_spot
	var from := under() if _legs else _post
	for tight: bool in [true, false]:
		for a: float in [0.0, 0.6, -0.6, 1.1, -1.1, PI, 2.4, -2.4]:
			var p := foot(from + _front().rotated(Vector3.UP, a) * (2.3 if _legs else 1.9))
			if _pin_spot == Vector3.INF and (not tight or _free(p) and flat(p, under()) > 1.7 and flat(p, spot()) > 1.3):
				_pin_spot = p
	return _pin_spot


func share() -> Vector3:
	var fs: Array = doc["share_m"]
	return foot(under() + way(home()) * float(fs[clampi(num("far"), 0, fs.size() - 1)]))


func spots() -> Array:
	if ended() != 0:
		return []
	var u := under()
	if num("set") == 1:
		var out: Array = [{"key": "dig", "at": share(), "reach": 1.9, "text": word("dig")}]
		if not is_open():
			out.append({"key": "hear", "at": u, "reach": 1.3, "text": word("hear_more")})
		return out
	if not talks():
		return [{"key": "day", "at": u, "reach": 1.3, "text": word("day")}]
	if num("told") == 0:
		return [{"key": "hear", "at": u, "reach": 1.3, "text": word("hear")}]
	return [{"key": "turn", "at": u, "reach": 1.3, "text": word("turn")}, {"key": "pin", "at": _pin_at(), "reach": 1.2, "text": word("pin")},
		{"key": "hear", "at": foot(u - _front() * 1.5), "reach": 1.0, "text": word("hear_more")}]


func use(key: String) -> void:
	match key:
		"day":
			say("by_day")
		"hear":
			if num("set") == 1:
				_tell_paces()
				return
			put("told", 1)
			put("town", _town + 1)
			sound("pl_breath_near_1", _hang, 0.0, 0.8)
			say("ask", {"clue": _clue()})
		"turn":
			put("dir", posmod(dir() + 1, 8) + 1)
			sound("pl_chain_1", _hang, 0.0, 0.9)
			say("looks", {"dir": String((pm.pl.wp.data["words"]["dirs"] as Array)[dir()])})
		"pin":
			_pin()
		"dig":
			sound("pe_tool_spade_1", share())
			say("found")
			pass_minutes(10)
			end("paid")


func _pin() -> void:
	var past := posmod(dir() - home(), 8)
	sound("hand_metal_1", _pin_at())
	if past != 0:
		tell(String((tale_row()["wrong"] as Array)[past - 1]))
		say("back")
		put("dir", _start() + 1)
		sound("pl_chain_2", _hang, 2.0, 1.1)
		return
	put("dir", home() + 1)
	put("far", _where_free())
	put("set", 1)
	sound("bars_rattle" if _home_is() == "post" else "pl_moan_2", _hang, -4.0, 1.0)
	again()
	_tell_paces()


func _tell_paces() -> void:
	say("paces", {"n": String((doc["paces"] as Array)[num("far")])})


## The first of its distances where the ground is free.
func _where_free() -> int:
	var fs: Array = doc["share_m"]
	for i in fs.size():
		var p := foot(under() + way(home()) * float(fs[i]))
		if flat(p, spot()) >= 1.8 and PlaceMoments.ground(lv, p) > p.y - 0.3 and _free(p):
			return i
	return 0


## A man can stand there: no wall or heap in it, and nothing higher than the post's own steps under it.
func _free(p: Vector3) -> bool:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return true
	if p.y - PlaceMoments.ground(lv, p) > 0.4:
		return false
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.95, 0.0))
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	return a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func near(dt: float, p: Vector3) -> void:
	_look += dt
	if _look > 0.5:
		_look = 0.0
		_hide()
		_lamps()
		if ended() == 0 and num("told") == 0 and not _called and flat(p, _hang) < rule("call_m") and talks():
			_called = true
			sound("pl_chain_1", _hang)
			say("call")
	var n := get_thing("cage")
	if n == null:
		return
	_turned = lerp_angle(_turned, _yaw_of(dir()), minf(dt * 3.0, 1.0))
	var sway := 0.0 if ended() != 0 else 0.05 * sin(time * 1.7)
	n.global_transform = Transform3D(Basis(Vector3.RIGHT, sway) * Basis(Vector3.UP, _turned), _hang) * Transform3D(Basis.IDENTITY, Vector3(0.0, -DOWN * S, 0.0))


## An iron cage on its chain, its front to +z.
static func _cage(c: PoiCanvas, door: bool, open: bool) -> void:
	var x := c.cx
	var y := c.gy
	var z := c.cz
	c.disc("iron", x, z, 3.4, y, y, 1)      # theme-lint: ok (a palette role)
	for r: int in [6, 14]:
		c.ring("rust" if r == 6 else "iron", x, z, 3.6, 2.6, y + r, y + r)      # theme-lint: ok (a palette role)
	for a in 8:
		if a == 2 and door:                  # (its front is the door)
			continue
		var bx := x + roundi(cos(a * TAU / 8.0) * 3.0)
		var bz := z + roundi(sin(a * TAU / 8.0) * 3.0)
		c.fill("iron", bx, y + 1, bz, bx, y + 14, bz)      # theme-lint: ok (a palette role)
	c.fill("iron", x - 2, y + 15, z - 2, x + 2, y + 15, z + 2)      # theme-lint: ok (a palette role)
	c.fill("iron", x, y + 16, z, x, y + DOWN, z)      # theme-lint: ok (a palette role)
	if not open:                              # who sits there
		c.fill("cloth", x - 1, y + 1, z - 1, x + 1, y + 6, z + 1)
		c.fill("hide" if door else "bone", x - 1, y + 7, z - 1, x + 1, y + 9, z + 1)
		c.fill("dark", x - 1, y + 8, z + 1, x - 1, y + 8, z + 1)
		c.fill("dark", x + 1, y + 8, z + 1, x + 1, y + 8, z + 1)
	if door:
		var i := x + 2 if open else x - 1      # it stands open to one side
		for q in 3:
			var at_i := i + (0 if open else q)
			var at_k := z + 3 + (q if open else 0)
			c.fill("rust", at_i, y + 1, at_k, at_i, y + 13, at_k)
		if not open:
			c.fill("gold", x, y + 6, z + 4, x + 1, y + 7, z + 4)      # theme-lint: ok (a palette role)
	else:
		c.fill("cloth", x + 1, y + 6, z + 2, x + 1, y + 6, z + 6)      # the sleeve through the bars
		c.fill("cloth", x + 1, y + 4, z + 5, x + 1, y + 5, z + 5)
		c.fill("bone", x + 1, y + 6, z + 7, x + 1, y + 6, z + 7)
