extends SceneTree
## He is in the picture whole, or he is not in it (PlayerController, "THE RULE"), whoever is the host: a room without a view of its own
## (the inn, a shop, a hall), one with it (his house, a delve), and the open. He walks through a small room, a passage, a door and
## up a stair, turns with his back to a wall, sits; the lens is asked in every tick.
##   WG1  no tick shows part of his body: not his legs without his trunk, nor him with a part taken away (but at his own eye)
##   WG2  no tick has the lens within NEAR_M of the line of his body with him drawn
##   WG3  what he carries goes with him: weapon, shield, scabbard, strap
##   WG4  the lens does not leap: at most LEAP_M in a tick toward him or from him, the hand-over to his eye apart
##   WG5  with his back in a corner he is in the picture from the crown to the hips (RoomLens), or the view is his own, with his hands
##   WG7  he is not in it as a head and shoulders at the lower edge: with him drawn his hips are in the picture, but for at most CUT_S
##   WG8  a wall a hand off beside the lens does not fill it: nearer than CLOSE_M is at most WALL_SHARE of the picture, but for WALL_S
##   WG9  he is in it more than half the time on the Flagon's upper floor
##   WG6  planted (whole_or_gone false): WG1 is red without a view
## Run: godot --headless --path game --script res://actors/player/tests/test_whole_or_gone.gd   (exit = failed checks)

const DT := 1.0 / 60.0
const NEAR_M := 0.5
const LEAP_M := 0.45
const GONE := 0.97
const CUT_S := 0.12
const CLOSE_M := 0.6
const WALL_SHARE := 0.25
const WALL_S := 0.4

var _fails := 0
var _n := 0


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	_fails += 0 if good else 1
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	_run.call_deferred()


func _wall(at: Vector3, size: Vector3, into: Node3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	into.add_child(b)
	b.global_position = at


## A room 3.2 m square and 2.4 high, a door (0.9 by 2.0) in its +z wall into a passage 1.3 m wide and 6 m long, a stair in it.
func _house(at: Vector3, into: Node3D) -> void:
	_wall(at + Vector3(-1.8, 1.4, 0), Vector3(0.4, 2.8, 4.0), into)
	_wall(at + Vector3(1.8, 1.4, 0), Vector3(0.4, 2.8, 4.0), into)
	_wall(at + Vector3(0, 1.4, -1.8), Vector3(4.0, 2.8, 0.4), into)
	for sx: float in [-1.0, 1.0]:
		_wall(at + Vector3(sx * 1.225, 1.4, 1.7), Vector3(1.55, 2.8, 0.2), into)
	_wall(at + Vector3(0, 2.4, 1.7), Vector3(0.9, 0.8, 0.2), into)
	_wall(at + Vector3(0, 2.6, 0), Vector3(4.0, 0.4, 4.0), into)
	for sx: float in [-1.0, 1.0]:
		_wall(at + Vector3(sx * 0.85, 2.4, 4.8), Vector3(0.4, 4.8, 6.0), into)
	_wall(at + Vector3(0, 2.6, 2.8), Vector3(2.0, 0.4, 2.0), into)
	_wall(at + Vector3(0, 4.6, 5.8), Vector3(2.0, 0.4, 4.2), into)
	_wall(at + Vector3(0, 2.4, 8.0), Vector3(2.0, 4.8, 0.4), into)
	for i in 8:
		_wall(at + Vector3(0, 0.1 + 0.1 * i, 4.4 + 0.25 * i), Vector3(1.3, 0.2 + 0.2 * i, 0.25), into)


## The Flagon's upper floor as ROOMS builds it (FlagonUpper.ROOMS, DOORS; a sixteenth of a metre): a landing, a passage 1.5 m wide and
## four small rooms behind doorways a metre wide and 2.2 high, 2.5 m under the ceiling. `at`: its middle.
func _upper(at: Vector3, into: Node3D) -> void:
	var u := 1.0 / 16.0
	var box := func(x0: float, x1: float, z0: float, z1: float, y0 := 0.0, y1 := 41.0) -> void:
		_wall(at + Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5) * u, Vector3(x1 - x0, y1 - y0, z1 - z0) * u, into)
	box.call(-98.5, 97.5, -74.5, 79.5, -6.0, 0.0)          # its own boards, clear of the arena's ground
	box.call(-98.5, -92.5, -74.5, 79.5, 0.0, 84.0)
	box.call(91.5, 97.5, -74.5, 79.5)
	box.call(-98.5, 97.5, -74.5, -68.5, 0.0, 84.0)
	box.call(-98.5, 97.5, 73.5, 79.5, 0.0, 84.0)
	box.call(-51.5, 97.5, -74.5, 79.5, 40.0, 46.0)
	box.call(-98.5, -48.5, -74.5, 79.5, 84.0, 90.0)
	box.call(-51.5, -48.5, -68.5, -8.5, 0.0, 84.0)
	box.call(-51.5, -48.5, 15.5, 73.5, 0.0, 84.0)
	box.call(-51.5, -48.5, -8.5, 15.5, 40.0, 84.0)
	for row: Array in [[-11.5, -8.5, [[-48.5, 4.0], [19.0, 48.0], [63.0, 91.5]], [[4.0, 19.0], [48.0, 63.0]]], [15.5, 18.5, [[-48.5, -8.0], [7.0, 48.0], [63.0, 69.5]], [[-8.0, 7.0], [48.0, 63.0]]]]:
		for w: Array in row[2]:
			box.call(w[0], w[1], row[0], row[1])
		for d: Array in row[3]:
			box.call(d[0], d[1], row[0], row[1], 35.0, 41.0)
	box.call(66.5, 69.5, -8.5, 18.5)
	box.call(41.5, 44.5, -68.5, -11.5)
	box.call(27.5, 30.5, 18.5, 73.5)


## To `to` (sixteenths) on foot, the view following his way as a player's does.
func _to(pc: PlayerController, mid: Vector3, to: Vector2, where: String) -> void:
	var goal := mid + Vector3(to.x, 0.0, to.y) / 16.0
	for i in 420:
		var d := (goal - pc.actor.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.15:
			break
		var lens := pc.cam.global_position
		var own := pc.own_view_t
		pc.cam_yaw = rotate_toward(pc.cam_yaw, atan2(d.x, d.z) + PI, 2.6 * DT)
		pc.actor.command(&"move", {"dir": d.normalized(), "sprint": false})
		await physics_frame
		pc.update_camera(DT)
		pc._update_vm(DT)
		_look(pc, lens, own, "%s after %.2f s" % [where, i * DT])
	pc.actor.command(&"move", {"dir": Vector3.ZERO, "sprint": false})


func _upstairs(arena: Node3D, at: Vector3, mat: Material, glow: Material, view: bool) -> void:
	var set_ := Node3D.new()
	arena.add_child(set_)
	at += Vector3.UP * 8.0
	_upper(at, set_)
	await physics_frame
	var pc: PlayerController = RigWorld.spawn_player(arena, at + Vector3(-68, 0, -40) / 16.0, 0.0, mat, glow)
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.set_process(false)
	if view:
		pc.enter_interior(InteriorView.new())
	_bad = {}
	_on_end = {}
	pc.cam_yaw = PI
	for leg: Array in [["the landing", [Vector2(-68, 4)]], ["the passage", [Vector2(12, 4)]], ["the drovers' room", [Vector2(12, -12), Vector2(4, -34)]], ["the passage's end", [Vector2(12, -10), Vector2(12, 4), Vector2(56, 4)]],
			["Marta's room", [Vector2(56, -12), Vector2(70, -36)]], ["the hero's room", [Vector2(56, -10), Vector2(56, 18), Vector2(56, 40)]], ["the merchant's room", [Vector2(56, 14), Vector2(50, 4), Vector2(0, 4), Vector2(0, 18), Vector2(-4, 44)]]]:
		for p: Vector2 in leg[1]:
			await _to(pc, at, p, "to " + String(leg[0]))
		await _go(pc, Vector3.ZERO, TAU / 4.0, 4.0, "looks round in " + String(leg[0]))
	_own_share = float(_owned) / maxi(_ticks, 1)
	if view:
		pc.enter_interior(null)
	pc.actor.queue_free()
	pc.queue_free()
	set_.queue_free()
	await physics_frame


var _bad := {}
var _on_end := {}                  # check -> ticks it has been wrong on end
var _ticks := 0
var _owned := 0
var _own_share := 0.0


func _long(k: String, wrong: bool, most_s: float, where: String) -> void:
	_on_end[k] = int(_on_end.get(k, 0)) + 1 if wrong else 0
	if float(_on_end[k]) * DT > most_s:
		_note(k, float(_on_end[k]) * DT, "%.2f s on end, %s" % [float(_on_end[k]) * DT, where])


## How much of the picture is stone nearer than CLOSE_M.
func _share(pc: PlayerController) -> float:
	var space := pc.actor.get_world_3d().direct_space_state
	var k := tan(deg_to_rad(pc.cam.fov) * 0.5)
	var n := 0
	for ix in 8:
		for iy in 5:
			var way := pc.cam.global_basis.orthonormalized() * Vector3(((ix + 0.5) / 4.0 - 1.0) * k * 16.0 / 9.0, ((iy + 0.5) / 2.5 - 1.0) * k, -1.0).normalized()
			var q := PhysicsRayQueryParameters3D.create(pc.cam.global_position, pc.cam.global_position + way * CLOSE_M, 1, [pc.actor.get_rid()])
			q.hit_back_faces = false
			n += int(not space.intersect_ray(q).is_empty())
	return n / 40.0


func _note(k: String, by: float, where: String) -> void:
	var w: Array = _bad.get_or_add(k, [0, 0.0, ""])
	w[0] += 1
	if by >= float(w[1]):
		w[1] = by
		w[2] = where


## One tick of the picture.
func _look(pc: PlayerController, was: Vector3, own_was: float, where: String) -> void:
	var a := pc.actor
	var rig := a.rig
	var lens := pc.cam.global_position
	var own := pc.own_view_t
	var shown := 0
	var parts := 0
	for b: StringName in rig.meshes:
		var m := rig.meshes[b] as MeshInstance3D
		if m != null and m.mesh != null:
			parts += 1
			shown += int((m.layers & pc.cam.cull_mask) != 0)
	var solid := rig.fade < GONE
	var says := "%s, own view %.2f, faded %.2f, arm %.2f" % [where, own, rig.fade, pc.cam_hit_distance]
	if solid and own < 1.0 and shown > 0 and shown < parts:
		_note("WG1", 1.0, "%d of %d parts, %s" % [shown, parts, says])
	var hips := (rig.bones[&"hips"] as Node3D).global_position
	var head := (rig.bones[&"head"] as Node3D).global_transform * Vector3(0, 0.15, 0)
	var near := minf(Geometry3D.get_closest_point_to_segment(lens, a.global_position, hips).distance_to(lens), Geometry3D.get_closest_point_to_segment(lens, hips, head).distance_to(lens))
	if solid and shown > 0 and own < 1.0 and near < NEAR_M:
		_note("WG2", NEAR_M - near, "%.2f m, %s" % [near, says])
	for at: Node in rig.sockets.values() + [(rig.bones[&"torso"] as Node3D).get_node_or_null(^"SlingStrap")]:
		if at == null:
			continue
		for g: Node in [at] + at.find_children("*", "GeometryInstance3D", true, false):
			if g is GeometryInstance3D and (g as Node3D).is_visible_in_tree() and rig.fade >= GONE:
				var f: Variant = (g as GeometryInstance3D).get_instance_shader_parameter(&"fade")
				var mat := (g as MeshInstance3D).get_active_material(0) if g is MeshInstance3D and (g as MeshInstance3D).mesh != null else null
				if not (f is float and float(f) >= GONE) or mat is BaseMaterial3D and (g as GeometryInstance3D).transparency < GONE:
					_note("WG3", 1.0, "%s, %s" % [g.name, says])
	_ticks += 1
	_owned += int(own > 0.0 or rig.fade >= 0.5)
	var belt := pc.cam.global_transform.affine_inverse() * (rig.bones[&"torso"] as Node3D).global_position
	var half := tan(deg_to_rad(pc.cam.fov) * 0.5) * maxf(-belt.z, 0.01)
	_long("WG7", rig.fade < 0.5 and own <= 0.0 and (belt.z > 0.0 or absf(belt.y) > half or absf(belt.x) > half * 16.0 / 9.0), CUT_S, says)
	var stone := _share(pc) if own <= 0.0 else 0.0
	_long("WG8", stone > WALL_SHARE, WALL_S, "%.0f %% of it, %s" % [stone * 100.0, says])
	if was.is_finite() and own <= 0.0 and own_was <= 0.0 and rig.fade < 0.5:
		var leap := absf(lens.distance_to(head) - was.distance_to(head))
		if leap > LEAP_M:
			_note("WG4", leap, "%.2f m, %s" % [leap, says])


func _go(pc: PlayerController, dir: Vector3, turn: float, secs: float, where: String) -> void:
	for i in int(secs / DT):
		var lens := pc.cam.global_position
		var own := pc.own_view_t
		pc.cam_yaw += turn * DT
		pc.actor.command(&"move", {"dir": dir, "sprint": false})
		await physics_frame
		pc.update_camera(DT)
		pc._update_vm(DT)
		_look(pc, lens, own, "%s after %.2f s" % [where, i * DT])


func _story(arena: Node3D, at: Vector3, mat: Material, glow: Material, view: bool) -> Array:
	var set_ := Node3D.new()
	arena.add_child(set_)
	_house(at, set_)
	var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, mat, glow)
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.set_process(false)
	ArmsWorn.hang(pc.actor.rig, [GearHolds.make("bastard_longsword")], pc.actor.weapon)
	if view:
		pc.enter_interior(InteriorView.new())
	_bad = {}
	_on_end = {}
	var on := Vector3.BACK
	pc.cam_yaw = PI                                        # looking to +z, the door
	await _go(pc, Vector3.ZERO, 0.0, 0.8, "stands in the room")
	await _go(pc, Vector3.ZERO, TAU / 4.0, 4.0, "looks round in the room")
	pc.cam_yaw = PI
	await _go(pc, on, 0.0, 2.6, "through the door and up the stair")
	await _go(pc, Vector3.ZERO, TAU / 3.0, 3.0, "looks round on the stair")
	pc.cam_yaw = 0.0
	await _go(pc, -on, 0.0, 3.4, "down and back")
	pc.cam_yaw = PI * 0.75                                 # his back in the corner, looking out of it
	await _go(pc, Vector3(-1, 0, -1).normalized(), 0.0, 1.6, "into the corner")
	await _go(pc, Vector3.ZERO, 0.0, 1.2, "his back in the corner")
	var own := pc.own_view_t
	var hands := pc.vm != null and pc.vm.enabled
	if view:
		pc.enter_interior(null)
	pc.actor.queue_free()
	pc.queue_free()
	set_.queue_free()
	await physics_frame
	return [own, hands]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var at := arena.ground(60, 100, 0.0)
	for view: bool in [false, true]:
		var name := "a host with its own view" if view else "a host without one"
		var end := await _story(arena, at, arena.mat, arena.glow, view)
		for id: String in ["WG1", "WG2", "WG3", "WG4", "WG7", "WG8"]:
			_ok(id, not _bad.has(id), "%s: %s" % [name, "never" if not _bad.has(id) else "%d ticks, the worst: %s" % [_bad[id][0], _bad[id][2]]])
		_ok("WG5", float(end[0]) >= 1.0 and bool(end[1]) or float(end[0]) <= 0.0 and not _bad.has("WG7"), "%s: in the corner the view is his own %.2f, his hands %s" % [name, end[0], end[1]])
		_ticks = 0
		_owned = 0
		await _upstairs(arena, at, arena.mat, arena.glow, view)
		for id: String in ["WG1", "WG2", "WG3", "WG4", "WG7", "WG8"]:
			_ok(id, not _bad.has(id), "the Flagon's upper floor, %s: %s" % [name, "never" if not _bad.has(id) else "%d ticks, the worst: %s" % [_bad[id][0], _bad[id][2]]])
		_ok("WG9", _own_share < 0.5, "the Flagon's upper floor, %s: he is out of the picture %.0f %% of the time" % [name, _own_share * 100.0])
	PlayerController.whole_or_gone = false
	await _story(arena, at, arena.mat, arena.glow, false)
	_ok("WG6", _bad.has("WG1"), "planted, the head's rule of before: %s" % [_bad.get("WG1", ["never"])])
	PlayerController.whole_or_gone = true
	print("WHOLE OR GONE: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
