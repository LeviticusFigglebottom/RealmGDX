class_name RoomWay
extends RefCounted
## The floor of the old Flagon room as whoever walks it finds it: squares of a quarter metre, free or not by the room's own collision,
## a few of them asked each tick, and the engine's grid search over them. Who fights, runs out or goes to a body finds round the
## tables, benches and the bar here (InnNpc._go). A burnt wall or a shut door is asked again with `stale`.

const C := 0.25
const BODY_R := 0.26                # a person's own is 0.28 (RigActor.RADIUS): a bench he brushes is no wall
const KNEE_M := 0.32                # lower things he steps over (RigActor.MAX_STEP)
const HEAD_M := 1.5
const A_TICK := 60                  # squares asked in one physics tick
const NEAR := 8                     # so many squares off is the nearest free one looked for

static var planted_none := false    # op_lint: static ok, tests only: straight at him, as until 29 December

var _grid := AStarGrid2D.new()
var _r := Rect2i()
var _y := 0.0
var _next := 0
var _whole := false                 # every square has been asked once
var _q := PhysicsShapeQueryParameters3D.new()


## `room`: the floor in world metres (x, z); `floor_y` its height.
func begin(room: Rect2, floor_y: float) -> void:
	_y = floor_y
	_r = Rect2i(Vector2i((room.position / C).floor()), Vector2i((room.size / C).ceil()))
	_grid.region = _r
	_grid.cell_size = Vector2.ONE * C
	_grid.offset = Vector2.ONE * C * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var sh := CapsuleShape3D.new()
	sh.radius = BODY_R
	sh.height = HEAD_M - KNEE_M
	_q.shape = sh
	_q.collision_mask = 1
	_next = 0


func begun() -> bool:
	return _r.has_area()


## Asked again, square by square; till then the old answers hold.
func stale() -> void:
	_next = 0


func ready() -> bool:
	return _whole and not planted_none


func tick(space: PhysicsDirectSpaceState3D) -> void:
	if not _r.has_area() or space == null:
		return
	for _i in A_TICK:
		if _next >= _r.get_area():
			_whole = true
			return
		var c := _r.position + Vector2i(_next % _r.size.x, _next / _r.size.x)
		_next += 1
		_q.transform = Transform3D(Basis(), Vector3((c.x + 0.5) * C, _y + (KNEE_M + HEAD_M) * 0.5, (c.y + 0.5) * C))
		_grid.set_point_solid(c, not space.intersect_shape(_q, 1).is_empty())


func _free(p: Vector3) -> Vector2i:
	var c := Vector2i(floori(p.x / C), floori(p.z / C))
	var best := Vector2i.MAX
	var least := INF
	for x in range(-NEAR, NEAR + 1):
		for z in range(-NEAR, NEAR + 1):
			var k := c + Vector2i(x, z)
			var d := Vector2((k.x + 0.5) * C - p.x, (k.y + 0.5) * C - p.z).length()
			if d < least and _r.has_point(k) and not _grid.is_point_solid(k):
				least = d
				best = k
	return best


## From `a` to `b` by the corners, the last one the nearest he can come to `b`; empty when there is no way at all.
func way(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := _free(a)
	var to := _free(b)
	if from == Vector2i.MAX or to == Vector2i.MAX:
		return out
	var ids := _grid.get_id_path(from, to, true)
	var i := 0
	while i < ids.size():
		out.append(Vector3((ids[i].x + 0.5) * C, a.y, (ids[i].y + 0.5) * C))
		if i == ids.size() - 1:
			break
		var j := ids.size() - 1
		while j > i + 1 and not _clear(ids[i], ids[j]):
			j -= 1
		i = j
	return out


func _clear(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for k in range(1, n):
		var p := Vector2(a).lerp(Vector2(b), float(k) / n) + Vector2.ONE * 0.5
		if _grid.is_point_solid(Vector2i(p.floor())):
			return false
	return true
