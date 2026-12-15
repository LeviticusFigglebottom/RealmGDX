extends SceneTree
## Scripted third-person camera sweep through the real Living Valley (gate: no frame with the camera inside
## geometry). Headless; it needs physics and meshes, not a window.
##
## At each station (tavern door, tavern, market cross, well, smithy, granary, training yard, cottage yard,
## watermill yard, the bandit camp and its patrol points, the deepwood trees, the standing stones, the barn) the
## hero is put on every free spot of a 13 m x 13 m grid (2 m apart) and the camera is spun through a full turn
## while its pitch runs from looking down to looking up; then the hero walks four straight lines across the
## station with the camera trailing, the way a player crosses a doorway or passes a trunk. Every frame is tested:
##
##   A. behind collision: a ray from the hero's head to the lens, and to each corner of the near plane, meets
##      world collision (layer 1). The lens is then on the far side of a wall, floor or roof.
##   B. inside a mesh: the lens is inside a closed visual mesh (ray parity up and sideways against the mesh's
##      triangles), collider or not. This is what catches a trunk or a palisade log that has no collider.
##
## Run: godot --headless --path game --script res://actors/player/tests/camera_sweep.gd -- [out=<file.json>] [quick=1]
## Exit code = number of bad frames (capped at 100).

const DT := 1.0 / 60.0
const HEAD := Vector3(0.0, 1.40, 0.0)
const GRID_HALF := 6.0
const GRID_STEP := 2.0
const SPIN_FRAMES := 60
const WALK_STEP := 0.08

var _out := ""
var _quick := false
var _lv: Node
var _world: Variant
var _pc: PlayerController
var _actor: RigActor
var _space: PhysicsDirectSpaceState3D
var _capsule: CapsuleShape3D
var _meshes: Array[Dictionary] = []       # {aabb: AABB (world), xf: Transform3D, mesh: Mesh, name: String}
var _tri_cache: Dictionary = {}
var _fighters: Array[RID] = []
var _frames_total := 0
var _bad_collision := 0
var _bad_mesh := 0
var _bad_mesh_no_collider := 0
var _skipped_spots := 0
var _spots := 0
var _min_boom := INF
var _examples: Array[String] = []
var _seen_kinds: Dictionary = {}
var _by_station: Dictionary = {}
var _mesh_names: Dictionary = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a == "quick=1":
			_quick = true
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await physics_frame


func _collect_meshes(n: Node) -> void:
	if n == _actor or n is CanvasLayer or n is Control or n is RigActor or n is Camera3D or n is PlayerController:
		return
	if String(n.name) == "ValleyVillagers" or String(n.name) == "ValleyCombatEncounters":
		return                                   # people and animals are not geometry
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree() and mi.is_inside_tree():
			var bb := mi.mesh.get_aabb()
			if bb.size.x < 400.0 and bb.get_volume() > 0.001:
				_meshes.append({"aabb": mi.global_transform * bb, "xf": mi.global_transform, "mesh": mi.mesh, "name": String(mi.get_path()).right(70)})
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm != null and mm.mesh != null and mmi.is_visible_in_tree() and mm.transform_format == MultiMesh.TRANSFORM_3D:
			var bb2 := mm.mesh.get_aabb()
			var count := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if bb2.get_volume() > 0.02:                       # grass blades and petals are not geometry to be inside of
				for i in count:
					var xf := mmi.global_transform * mm.get_instance_transform(i)
					_meshes.append({"aabb": xf * bb2, "xf": xf, "mesh": mm.mesh, "name": String(mmi.get_path()).right(60) + "#%d" % i})
	for c: Node in n.get_children():
		_collect_meshes(c)


func _tri(mesh: Mesh) -> TriangleMesh:
	var id := mesh.get_instance_id()
	if not _tri_cache.has(id):
		_tri_cache[id] = mesh.generate_triangle_mesh()
	return _tri_cache[id]


static func _crossings(tm: TriangleMesh, from: Vector3, dir: Vector3) -> int:
	var n := 0
	var at := from
	for i in 48:
		var hit := tm.intersect_ray(at, dir)
		if hit.is_empty():
			break
		n += 1
		at = (hit["position"] as Vector3) + dir * 0.002
	return n


## Name of a closed visual mesh the point is inside of, or "".
func _inside_mesh(p: Vector3) -> String:
	for m: Dictionary in _meshes:
		if not (m["aabb"] as AABB).has_point(p):
			continue
		var tm := _tri(m["mesh"] as Mesh)
		if tm == null:
			continue
		var xf: Transform3D = m["xf"]
		var inv := xf.affine_inverse()
		var lp := inv * p
		var up := (inv.basis * Vector3.UP).normalized()
		if _crossings(tm, lp, up) % 2 == 0:
			continue
		var side := (inv.basis * Vector3(0.83, 0.07, 0.55)).normalized()
		var down := (inv.basis * Vector3(0.11, -0.97, 0.21)).normalized()
		if _crossings(tm, lp, side) % 2 == 1 and _crossings(tm, lp, down) % 2 == 1:
			return String(m["name"])
	return ""


## Name of the world collider between two points, or "". Fighters and animals are not geometry: their hit
## bodies (layer 5, and today layer 1 as well) are left out here and in the camera's own probe.
func _blocked(from: Vector3, to: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, _fighters)
	q.hit_back_faces = true
	q.hit_from_inside = true
	var hit := _space.intersect_ray(q)
	if hit.is_empty():
		return ""
	var c: Object = hit.get("collider", null)
	return String((c as Node).name) if c is Node else "collider"


## "" when the frame is clean, else what is wrong with it.
func _test_frame() -> String:
	var cam := _pc.cam
	var head := _actor.global_position + HEAD * _pc.body_scale      # a stretched hero's head is higher
	var cp := cam.global_position
	_min_boom = minf(_min_boom, cp.distance_to(head))
	var pts: Array[Vector3] = [cp]
	var near := cam.near
	var half_h := tan(deg_to_rad(cam.fov) * 0.5) * near
	var half_w := half_h * (16.0 / 9.0)
	var b := cam.global_basis
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			pts.append(cp - b.z * near + b.x * half_w * sx + b.y * half_h * sy)
	for p: Vector3 in pts:
		var what := _blocked(head, p)
		if what != "":
			return "behind collision (%s)" % what
	var inside := _inside_mesh(cp)
	if inside != "":
		return "inside mesh " + inside
	return ""


func _note_bad(station: String, what: String) -> void:
	var row: Dictionary = _by_station.get(station, {"frames": 0, "bad": 0})
	row["bad"] = int(row["bad"]) + 1
	_by_station[station] = row
	if what.begins_with("inside mesh"):
		_bad_mesh += 1
		# Is any collider at the lens? If not, the mesh is drawn solid here with no collision for a camera to find.
		var sq := PhysicsShapeQueryParameters3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.05
		sq.shape = sph
		sq.transform = Transform3D(Basis.IDENTITY, _pc.cam.global_position)
		sq.collision_mask = 1
		sq.exclude = _fighters
		if _space.intersect_shape(sq, 1).is_empty():
			_bad_mesh_no_collider += 1
		var nm := what.substr(12).get_slice("#", 0)
		_mesh_names[nm] = int(_mesh_names.get(nm, 0)) + 1
	else:
		_bad_collision += 1
	var seen_key := what.get_slice("#", 0)
	if not _seen_kinds.has(seen_key) or (_examples.size() < 60 and not what.begins_with("inside mesh")):
		_seen_kinds[seen_key] = true
		_examples.append("%s: %s | hero %s cam %s yaw %.2f pitch %.2f boom %.2f" % [station, what, _actor.global_position.snappedf(0.01),
			_pc.cam.global_position.snappedf(0.01), _pc.cam_yaw, _pc.cam_pitch, _pc.cam_hit_distance])
	elif _examples.size() < 24:
		_examples.append("%s: %s | hero %s cam %s yaw %.2f pitch %.2f boom %.2f" % [station, what, _actor.global_position.snappedf(0.01),
			_pc.cam.global_position.snappedf(0.01), _pc.cam_yaw, _pc.cam_pitch, _pc.cam_hit_distance])


func _count(station: String) -> void:
	_frames_total += 1
	var row: Dictionary = _by_station.get(station, {"frames": 0, "bad": 0})
	row["frames"] = int(row["frames"]) + 1
	_by_station[station] = row


## The floor under (x, z) near height `y_hint`, and whether a standing hero fits there. {ok, pos}.
func _spot(x: float, z: float, y_hint: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y_hint + 2.0, z), Vector3(x, y_hint - 6.0, z), 1, _fighters)
	var hit := _space.intersect_ray(q)
	if hit.is_empty():
		return {"ok": false}
	var floor_p: Vector3 = hit["position"]
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = _capsule
	sq.collision_mask = 1
	sq.exclude = _fighters
	sq.transform = Transform3D(Basis.IDENTITY, floor_p + Vector3(0.0, 1.0, 0.0))
	if not _space.intersect_shape(sq, 1).is_empty():
		return {"ok": false}
	return {"ok": true, "pos": floor_p + Vector3(0.0, 0.02, 0.0)}


func _put(pos: Vector3) -> void:
	_actor.global_position = pos
	_actor.velocity = Vector3.ZERO


func _station(name: String, cx: float, cz: float) -> void:
	var gy := float(_world.call("ground_y_at", cx, cz))
	_world.call("teleport_player", _actor, Vector3(cx, gy + 0.5, cz))
	await _wait(6)
	_space = _actor.get_world_3d().direct_space_state
	# 1. the grid, a full turn of the camera at every free spot
	var x := -GRID_HALF
	while x <= GRID_HALF + 0.001:
		var z := -GRID_HALF
		while z <= GRID_HALF + 0.001:
			var s := _spot(cx + x, cz + z, float(_world.call("ground_y_at", cx + x, cz + z)))
			z += GRID_STEP * (2.0 if _quick else 1.0)
			if not bool(s["ok"]):
				_skipped_spots += 1
				continue
			_spots += 1
			_put(s["pos"] as Vector3)
			_pc._reset_tp_blend()
			for i in 3:
				_pc.update_camera(DT)             # settle after the jump (a jump is the script's, not the player's)
			for f in SPIN_FRAMES:
				_put(s["pos"] as Vector3)
				_pc.cam_yaw = TAU * float(f) / float(SPIN_FRAMES)
				_pc.cam_pitch = lerpf(-0.95, 0.55, 0.5 + 0.5 * sin(TAU * float(f) / float(SPIN_FRAMES) * 3.0))
				_pc.update_camera(DT)
				_count(name)
				var bad := _test_frame()
				if bad != "":
					_note_bad(name, bad)
		x += GRID_STEP * (2.0 if _quick else 1.0)
		await process_frame
	# 2. four walks across the station, the camera trailing
	for line: Array in [[Vector2(1, 0), 0.0], [Vector2(0, 1), 0.0], [Vector2(0.7071, 0.7071), 0.0], [Vector2(-0.7071, 0.7071), 0.0]]:
		var dir: Vector2 = line[0]
		for sign_v: float in [1.0, -1.0]:
			var d := dir * sign_v
			var fresh := true
			var t := -7.0
			var last_y := gy
			while t <= 7.0:
				var s2 := _spot(cx + d.x * t, cz + d.y * t, last_y)
				t += WALK_STEP
				if not bool(s2["ok"]):
					fresh = true
					continue
				var pos: Vector3 = s2["pos"]
				if absf(pos.y - last_y) > 0.6 and not fresh:
					fresh = true                   # a ledge the hero could not have walked: treat as a jump
				last_y = pos.y
				_put(pos)
				_pc.cam_yaw = atan2(-d.x, -d.y)
				_pc.cam_pitch = PlayerController.TP_INITIAL_PITCH
				if fresh:
					_pc._reset_tp_blend()
					for i in 3:
						_pc.update_camera(DT)
					fresh = false
				_pc.update_camera(DT)
				_count(name)
				var bad2 := _test_frame()
				if bad2 != "":
					_note_bad(name, bad2)
			await process_frame
	var row: Dictionary = _by_station.get(name, {"frames": 0, "bad": 0})
	print("  %-22s %6d frames, %d bad" % [name, row["frames"], row["bad"]])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	for i in 240:
		await process_frame
	_world = _lv.get("world")
	_pc = _lv.get("player_ctrl") as PlayerController
	_actor = _lv.get("player_actor") as RigActor
	if _pc == null or _actor == null or _pc.cam == null:
		print("CAMERA SWEEP: the valley has no player camera in this run")
		quit(99)
		return
	_pc.input_enabled = false
	_pc.set_view(&"tp")
	_lv.set_process(false)                       # the sweep drives the hero and the camera itself
	_lv.set_physics_process(false)
	_actor.set_physics_process(false)
	_pc.set_process(false)
	_pc.set_physics_process(false)
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.30
	_capsule.height = 1.50
	_collect_meshes(_lv)
	_lv.call("_refresh_camera_probe_exclude")
	_fighters = _pc.probe_exclude.duplicate()
	print("CAMERA SWEEP: %d visual meshes indexed, %d fighter bodies ignored; view %s, boom %.2f m, pivot %.2f m, FOV %.0f" % [_meshes.size(), _fighters.size(), _pc.view, _pc.tp_distance, _pc.tp_height, _pc.tp_fov_deg])

	var lm: Dictionary = _world.call("get_landmarks")
	var ca: Dictionary = _world.call("get_combat_anchors")
	var stations: Array = []
	for k: String in ["tavern_door", "tavern", "market_cross", "village_well", "smithy", "granary", "training_yard", "farmland_barn", "standing_stones", "stone_bridge"]:
		if lm.has(k):
			stations.append([k, (lm[k] as Vector3).x, (lm[k] as Vector3).z])
	stations.append(["cottage_yard", 14.0, 4.25])
	stations.append(["watermill_yard", -14.0, 4.25])
	var camp: Dictionary = ca.get("watchtower_bandit_camp", {})
	var cc: Vector3 = camp.get("center", Vector3(-42, 20.6, 172))
	stations.append(["bandit_palisade", cc.x, cc.z])
	var pi := 0
	for pp_v: Variant in camp.get("patrol_points", []):
		pi += 1
		stations.append(["bandit_patrol_%d" % pi, (pp_v as Vector3).x, (pp_v as Vector3).z])
	var wolves: Dictionary = ca.get("deepwood_wolf_pack", {})
	var wc: Vector3 = wolves.get("center", Vector3(108, 6.4, 136))
	stations.append(["deepwood_trunks", wc.x, wc.z])
	var stags: Dictionary = ca.get("woodland_stags", {})
	if stags.has("center"):
		stations.append(["woodland_trunks", (stags["center"] as Vector3).x, (stags["center"] as Vector3).z])
	if _quick:
		stations = stations.slice(0, 3)
	for st: Array in stations:
		await _station(String(st[0]), float(st[1]), float(st[2]))

	var bad_total := _bad_collision + _bad_mesh
	print("CAMERA SWEEP: %d stations, %d hero spots (%d blocked spots skipped), %d frames" % [stations.size(), _spots, _skipped_spots, _frames_total])
	print("CAMERA SWEEP: %d frames behind collision, %d frames inside a visual mesh (%d of them with no collider at the lens), shortest boom %.2f m" % [_bad_collision, _bad_mesh, _bad_mesh_no_collider, _min_boom])
	for e: String in _examples:
		print("    ", e)
	for k: Variant in _mesh_names.keys():
		print("    mesh entered: %s (%d frames)" % [k, _mesh_names[k]])
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"stations": _by_station, "hero_spots": _spots, "blocked_spots_skipped": _skipped_spots, "frames": _frames_total,
				"frames_behind_collision": _bad_collision, "frames_inside_visual_mesh": _bad_mesh, "inside_mesh_with_no_collider_at_lens": _bad_mesh_no_collider, "shortest_boom_m": snappedf(_min_boom, 0.01),
				"visual_meshes_indexed": _meshes.size(), "meshes_entered": _mesh_names, "examples": _examples,
				"camera": {"distance_m": _pc.tp_distance, "pivot_m": _pc.tp_height, "vfov_deg": _pc.tp_fov_deg, "probe_radius_m": PlayerController.TP_PROBE_RADIUS}}, "  ") + "\n")
			f.close()
	print("CAMERA SWEEP %s" % ("PASS" if bad_total == 0 else "FAIL"))
	_lv.queue_free()
	await process_frame
	quit(mini(bad_total, 100))
