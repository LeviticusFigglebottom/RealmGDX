extends PlaceMoment
## The plague pit: the nameless (MOMENTS.md 1). On the warning post hangs the sexton's sheet with five names; before the pit stand five
## blank stakes, and at each lies what somebody has left. A name hung where it does not belong has slid off as soon as he turns away; when
## all five hang, a bell rings under the lime. Which names hang where is kept (s0 to s4: the row of the sheet and one).

const STAKES := 5
## Where a stake may stand, from the likeliest on: the bodies differ, and what stands in the way of one stands free in the next.
const MAYBE := [[-4.4, 5.4], [4.4, 5.4], [-2.5, 3.6], [2.5, 3.6], [-6.2, 3.2], [6.2, 3.2], [-6.4, 5.8], [6.4, 5.8], [-2.8, 7.6], [2.8, 7.6], [-4.6, 3.2], [4.6, 3.2],
	[0.0, 9.0], [-3.0, 9.8], [3.0, 9.8], [-5.6, 9.6], [5.6, 9.6], [0.0, 11.4], [-3.0, 12.0], [3.0, 12.0]]
const APART := 2.2

var holds := -1                           # the row of the sheet whose slat he has in his hand
var _at: Array[Vector3] = []              # the stakes' feet, from the left
var _on: Array[int] = []                  # what hangs on each: the row and one, 0 nothing
var _sheet := Vector3.ZERO
var _floor := INF                         # the floor they were set out on
var _eyed: Array[bool] = []               # he has looked at what hangs there since he hung it
var _side := 1.0                          # which side of the way in the post stands


func ready() -> void:
	holds = -1
	var board := hook_at("act:names", -1.0, 6.0)
	var side := signf(PoiBody.turn(Vector2(board.x, board.z) - mid, -yaw).x)
	_sheet = at(side * 2.6, 6.1)          # on the post's far side: the place's own card keeps the near one
	_side = side
	_hang_sheet()
	if _at.is_empty() or _floor != floor_y:      # (its ground has come: they stand on that)
		_floor = floor_y
		_at = _places()
	_on.clear()
	_eyed.clear()
	_eyed.resize(STAKES)
	for i in STAKES:
		_on.append(num("s%d" % i))
		thing("stake%d" % i, _at[i], yaw, Vector2(0.3, 0.3), 1.3, func(c: PoiCanvas) -> void:
			c.post("timber", c.cx, c.cz, c.gy + 8, 1))
		var d := String(who_at(i)["draw"])
		thing("left%d" % i, foot(_at[i] + _front() * 0.45), yaw, Vector2(0.5, 0.5), 0.6, func(c: PoiCanvas) -> void: _left(c, d))
		_slat(i)
	if ended() != 0:
		for i in STAKES:
			thing("posy%d" % i, foot(_at[i] + _front() * 0.3 - Vector3(cos(yaw), 0.0, -sin(yaw)) * 0.75), yaw, Vector2(0.3, 0.3), 0.5, func(c: PoiCanvas) -> void:
				for q in 5:
					c.fill("moss", c.cx - 1 + q % 3, c.gy, c.cz + q % 2, c.cx - 1 + q % 3, c.gy + 1, c.cz + q % 2)
					c.fill("gold" if q % 2 == 0 else "bone", c.cx - 1 + q % 3, c.gy + 2, c.cz + q % 2, c.cx - 1 + q % 3, c.gy + 2, c.cz + q % 2))      # theme-lint: ok (a palette role)


func _front() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


## Five places before the pit with nothing on them, from the left. The same body gives the same five.
func _places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in STAKES:                      # the body keeps five places clear, in newer countries
		var h := hook("stake:%d" % i)
		if not h.is_empty():
			out.append(foot(h["pos"]))
	if out.size() < STAKES:
		out.clear()
	for tight: bool in [true, false]:     # (should there not be five free ones, the rest stand where they can)
		for q: Array in MAYBE:
			if out.size() >= STAKES:
				break
			var p := at(float(q[0]), float(q[1]))
			if out.any(func(o: Vector3) -> bool: return flat(o, p) < APART) or flat(p + _front() * 0.8, _sheet) < 2.4 or tight and not _free(p):      # (none in the lee of the post)
				continue
			out.append(p)
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return PoiBody.turn(Vector2(a.x, a.z) - mid, -yaw).x < PoiBody.turn(Vector2(b.x, b.z) - mid, -yaw).x)
	return out


## Nothing stands on or close round it, and it is the ground and no heap.
func _free(p: Vector3) -> bool:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return true
	for o: Vector3 in [Vector3.ZERO, _front() * 0.45, _front() * 0.9, Vector3(0.5, 0.0, 0.0), Vector3(-0.5, 0.0, 0.0), Vector3(0.0, 0.0, 0.5), Vector3(0.0, 0.0, -0.5)]:
		if foot(p + o).y - PlaceMoments.ground(lv, p + o) > 0.2:
			return false
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	for f: Vector3 in [Vector3.ZERO, _front() * 0.8]:      # the stake, and where he stands before it
		q.transform = Transform3D(Basis.IDENTITY, foot(p + f) + Vector3(0.0, 0.95, 0.0))
		if not a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return false
	return true


func dead() -> Array:
	return tale_row()["dead"]


## Whose stake it is: the row of the sheet.
func row_at(stake: int) -> int:
	for n in dead().size():
		if int(dead()[n]["at"]) == stake:
			return n
	return 0


func who_at(stake: int) -> Dictionary:
	return dead()[row_at(stake)]


func is_right(stake: int) -> bool:
	return _on[stake] == row_at(stake) + 1


## The sheet at the edge of the warning board, and on a cord under it the slats that nobody has hung up yet.
func _hang_sheet() -> void:
	var left := 0
	for n in STAKES:
		left += 1 if ended() == 0 and not range(STAKES).any(func(i: int) -> bool: return num("s%d" % i) == n + 1) else 0
	thing("sheet", over(_side * 2.55, 0.0, 5.55), yaw, Vector2(0.6, 0.3), 2.6, func(c: PoiCanvas) -> void:
		c.fill("bone", c.cx - 2, c.gy + 13, c.cz, c.cx + 3, c.gy + 20, c.cz)
		for q in 3:
			c.fill("char", c.cx - 1, c.gy + 14 + q * 2, c.cz + 1, c.cx + 1 + q % 2, c.gy + 14 + q * 2, c.cz + 1)
		c.fill("rope", c.cx, c.gy + 2, c.cz, c.cx, c.gy + 12, c.cz)
		for q in left:
			c.fill("plank", c.cx - 3, c.gy + 10 - q * 2, c.cz + 1, c.cx + 3, c.gy + 10 - q * 2, c.cz + 1), false, left)


func _slat(i: int) -> void:
	if _on[i] == 0:
		gone("slat%d" % i)
		return
	thing("slat%d" % i, _at[i] + _front() * 0.14 + Vector3(0.0, 0.55, 0.0), yaw, Vector2(0.55, 0.2), 0.5, func(c: PoiCanvas) -> void:
		c.fill("plank", c.cx - 3, c.gy, c.cz, c.cx + 3, c.gy + 1, c.cz)
		for q in 3:
			c.fill("char", c.cx - 2 + q * 2, c.gy + (q + _on[i]) % 2, c.cz + 1, c.cx - 2 + q * 2, c.gy + (q + _on[i]) % 2, c.cz + 1), false, _on[i])


func _hang(i: int, row: int) -> void:
	_on[i] = row + 1
	_eyed[i] = false
	put("s%d" % i, row + 1)
	_slat(i)
	_hang_sheet()


func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = [{"key": "sheet", "at": _sheet, "reach": 1.4, "text": word("sheet" if num("read") == 0 else "sheet_more")}]
	for i in STAKES:
		if _on[i] == 0:
			var w := {"left": String(who_at(i)["left"])}
			if holds >= 0:
				w["who"] = String(dead()[holds]["who"])
			out.append({"key": "stake%d" % i, "at": _at[i] + _front() * 0.8, "reach": 1.2, "text": word("look", w) if holds < 0 else word("set", w)})
	return out


func use(key: String) -> void:
	if key == "sheet":
		put("read", 1)
		holds = -1
		var rows: Array = []
		for n in dead().size():
			if not (n + 1) in _on:
				rows.append({"id": "n%d" % n, "text": String(dead()[n]["line"])})
		rows.append({"id": "leave", "text": PlaceMoments.common("on")})
		sound("page_turn", _sheet)
		ask(word("title"), word("read" if rows.size() > STAKES else "read_more"), rows)
		return
	var i := int(key.trim_prefix("stake"))
	if holds < 0:
		say("seen", {"left": String(who_at(i)["left"])})
		return
	var who := String(dead()[holds]["who"])
	_hang(i, holds)
	holds = -1
	sound("hand_wood_1", _at[i])
	for n in STAKES:
		if not is_right(n):
			say("hung", {"who": who})
			return
	sound("pe_bell_small_1", at(0.0, -1.5), 2.0, 0.7, 60.0)
	say("full")
	end("named")


func chose(choice: String) -> void:
	holds = int(choice.trim_prefix("n"))
	say("taken", {"who": String(dead()[holds]["who"])})


## What hangs wrong stays up while he is close by, until he has looked at it and looks away.
func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	for i in STAKES:
		if _on[i] == 0 or is_right(i):
			continue
		var to := Vector2(_at[i].x - p.x, _at[i].z - p.z)
		var dot := to.normalized().dot(looks())
		_eyed[i] = _eyed[i] or dot > 0.5
		if to.length() > rule("gone_m") or to.length() > 0.5 and _eyed[i] and dot < -0.2:
			var who := String(dead()[_on[i] - 1]["who"])
			_on[i] = 0
			put("s%d" % i, 0)
			_slat(i)
			_hang_sheet()
			sound("impact_wood", _at[i], -6.0)
			say("slid", {"who": who})


## What somebody has left there.
static func _left(c: PoiCanvas, what: String) -> void:
	var x := c.cx
	var y := c.gy
	var z := c.cz
	match what:
		"collar":
			c.ring("hide", x, z, 2.4, 1.4, y, y)
			c.fill("iron", x + 2, y, z, x + 2, y + 1, z)      # theme-lint: ok (a palette role)
			c.clear(x - 2, y, z - 1, x - 2, y, z - 1)
		"wreath":
			c.ring("straw", x, z, 3.0, 1.8, y, y)
			c.fill("bone", x - 1, y + 1, z + 2, x, y + 1, z + 3)
		"pebbles":
			for q in 9:
				c.fill("stone" if q % 2 == 0 else "bone", x - 4 + q, y, z, x - 4 + q, y + (1 if q > 6 else 0), z)
		"loaf":
			c.fill("char", x - 2, y, z - 1, x + 2, y + 1, z + 1)
			c.fill("bark", x - 1, y + 2, z, x + 1, y + 2, z)
		"rope":
			c.fill("rope", x - 3, y, z, x + 1, y, z)
			c.fill("cloth", x + 1, y, z - 1, x + 3, y + 1, z)
		"oar":
			c.fill("plank", x - 1, y, z - 3, x + 1, y, z + 2)
			c.fill("timber", x, y + 1, z + 2, x, y + 2, z + 3)
		"cork":
			c.fill("bark", x - 1, y, z - 1, x, y + 1, z)
			c.fill("bone", x, y + 2, z, x, y + 2, z)
			c.fill("bone", x + 1, y, z, x + 3, y, z)
		"boot":
			c.fill("hide", x - 1, y, z - 1, x, y + 3, z)
			c.fill("hide", x - 1, y, z + 1, x, y + 1, z + 2)
		"bell":
			c.fill("gold", x - 1, y, z - 1, x, y + 1, z)      # theme-lint: ok (a palette role)
			c.ring("hide", x + 1, z, 2.6, 1.8, y, y)
			c.disc("moss", x, z, 3.6, y - 1, y - 1, 1)
		"strings":
			for q in 3:
				c.ring("bone", x - 2 + q * 2, z + q % 2, 1.5, 0.7, y, y)
		"slate":
			c.fill("dark", x - 2, y, z - 1, x + 2, y, z + 2)
			c.fill("bone", x - 1, y + 1, z, x + 1, y + 1, z)
			c.fill("bone", x - 1, y + 1, z + 2, x, y + 1, z + 2)
		"wax":
			c.fill("gold", x - 1, y, z - 1, x + 1, y + 1, z + 1)      # theme-lint: ok (a palette role)
			c.fill("dark", x, y + 2, z, x, y + 2, z)
		"shoe":
			c.ring("iron", x, z, 2.8, 1.6, y, y)      # theme-lint: ok (a palette role)
			c.clear(x - 1, y, z + 1, x + 1, y, z + 3)
		"caps":
			c.disc("cloth", x, z, 2.2, y, y + 1, 1)
			c.disc("bone", x, z, 1.4, y + 2, y + 2, 1)
		"jug":
			c.disc("stone", x, z, 1.4, y, y + 2, 1)
			c.fill("moss", x, y + 3, z, x, y + 3, z)
			c.fill("gold", x - 1, y + 4, z, x + 1, y + 4, z)      # theme-lint: ok (a palette role)
