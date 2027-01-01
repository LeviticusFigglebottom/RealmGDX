extends Node3D
## What of a room's own things can move (SiteShapes.Hand.moves): the heads of those who rowed a king here, their oars, his mast.
## Each is a mesh about the point it turns on. They only show; what they mean to the fight is the lord's event's (LordShip).

const TURN := deg_to_rad(82.0)
const DROOP := 0.62                       # how far a dead man's chin lies on his chest
const RATE := 2.6                         # how fast a head comes round, radians a second

var parts: Dictionary = {}                 # id -> {node, at, way (Vector3, where a head looks), kind, late}
var eye := Vector3.INF                    # what they look at (world); INF: nothing, and their chins sink again
var _since := 0.0
var _beats: Array = []                     # [seconds from now, how high]
var _beat := 0.0
var _lift := 0.0
var _falls: Array = []                     # [{id, from, to (Transform3D), t, s}]


## `list`: [{mesh, at (metres in the level's frame), id, kind, way}]; `dress` gives a MeshInstance3D its surface.
func setup(list: Array, dress: Callable) -> void:
	name = "SiteMovers"
	for q: Dictionary in list:
		if q.get("mesh") == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = String(q.id).validate_node_name()
		mi.mesh = q.mesh
		mi.position = q.at
		dress.call(mi)
		add_child(mi)
		parts[String(q.id)] = {node = mi, at = q.at, kind = String(q.kind), way = q.get("way", Vector3.BACK), late = 0.12 * float(parts.size() % 7), turn = 0.0, droop = 1.0, down = false}
	for id: String in parts:
		_pose(parts[id])
	set_process(false)


## They look up, one after another, and at whoever stands at `at` from now on.
func wake(at: Vector3) -> void:
	if not eye.is_finite():
		_since = 0.0
	eye = at
	set_process(true)


func rest() -> void:
	eye = Vector3.INF
	set_process(true)


## `n` strokes with the foot of every oar on the floor, `every` seconds apart.
func beat(n: int, every := 0.8) -> void:
	for i in n:
		_beats.append(every * i + 0.35)
	set_process(true)


## Part `id` goes to `to` (in the level's frame) in `s` seconds; at once with 0.
func fall(id: String, to: Transform3D, s: float) -> void:
	if not parts.has(id):
		return
	var p: Dictionary = parts[id]
	p.down = true
	if s <= 0.0:
		(p.node as Node3D).transform = to
		return
	_falls.append({id = id, from = (p.node as Node3D).transform, to = to, t = 0.0, s = s})
	set_process(true)


## Heads and oars within `r` metres of `at` (in the level's frame, on its floor) are struck down where they are.
func scatter(at: Vector3, r: float, floor_y: float, s := 0.5) -> int:
	var n := 0
	for id: String in parts:
		var p: Dictionary = parts[id]
		if bool(p.down) or not String(p.kind) in ["head", "oar"]:
			continue
		var here: Vector3 = p.at
		var off := (here - at) * Vector3(1, 0, 1)
		if off.length() > r:
			continue
		n += 1
		var out := off.normalized() if off.length() > 0.05 else Vector3.BACK
		var axis := Vector3.UP.cross(out).normalized()
		var lies := Basis(axis, PI * 0.5) if String(p.kind) == "oar" else Basis(axis, 2.1)
		fall(id, Transform3D(lies, Vector3(here.x, floor_y + (0.08 if String(p.kind) == "oar" else 0.16), here.z) + out * (0.5 + 0.12 * (n % 4))), s)
	return n


func _process(dt: float) -> void:
	_since += dt
	var busy := false
	for i in range(_beats.size() - 1, -1, -1):
		_beats[i] = float(_beats[i]) - dt
		if float(_beats[i]) <= 0.0:
			_beats.remove_at(i)
			_beat = 1.0
	if _beat > 0.0 or not _beats.is_empty():
		busy = true
		_beat = maxf(0.0, _beat - dt * 2.6)
	_lift = 0.20 * sin(PI * _beat) if _beat > 0.0 else 0.0          # up through their hands, and down
	for id: String in parts:
		var p: Dictionary = parts[id]
		if bool(p.down) or not String(p.kind) in ["head", "oar"]:
			continue
		if String(p.kind) == "head":
			var turn := 0.0
			var droop := 1.0
			if eye.is_finite() and _since >= float(p.late):
				var to := (eye - (p.node as Node3D).global_position) * Vector3(1, 0, 1)
				var way: Vector3 = p.way
				turn = clampf(angle_difference(atan2(way.x, way.z), atan2(to.x, to.z)), -TURN, TURN) if to.length() > 0.1 else 0.0
				droop = 0.0
			var t2 := move_toward(float(p.turn), turn, RATE * dt)
			var d2 := move_toward(float(p.droop), droop, 1.8 * dt)
			busy = busy or t2 != float(p.turn) or d2 != float(p.droop)
			p.turn = t2
			p.droop = d2
		_pose(p)
	for i2 in range(_falls.size() - 1, -1, -1):
		var f: Dictionary = _falls[i2]
		f.t = float(f.t) + dt
		var k := clampf(float(f.t) / float(f.s), 0.0, 1.0)
		var n: Node3D = parts[String(f.id)].node
		n.transform = (f.from as Transform3D).interpolate_with(f.to, k * k)              # slowly at first, as what is heavy falls
		if k >= 1.0:
			_falls.remove_at(i2)
		busy = true
	if not busy and not eye.is_finite():
		set_process(false)


func _pose(p: Dictionary) -> void:
	var n: Node3D = p.node
	match String(p.kind):
		"head":
			var way: Vector3 = p.way
			var aim := way.rotated(Vector3.UP, float(p.turn))
			n.basis = Basis(Vector3.UP.cross(aim).normalized(), DROOP * float(p.droop)) * Basis(Vector3.UP, float(p.turn))
		"oar":
			n.position = (p.at as Vector3) + Vector3.UP * _lift
