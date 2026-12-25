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
##   Headless the valley builds collision and no meshes, so B runs in a second process: phase one records
##   every frame's lens (and whether a collider touches it) to <out>.lenses.json; phase two builds the same
##   world (seed, settlement, biome, culture; checked by the voxel hash) with its meshes and no collision and
##   tests each recorded lens against them. Two processes, not two worlds in one: a valley is about 2 GB and
##   a freed one does not give its memory back.
##
## Run (window): godot --path game --script res://actors/player/tests/camera_sweep.gd -- [out=<file.json>] [quick=1]
## Run (headless): godot --headless --path game --script res://actors/player/tests/camera_sweep.gd -- out=<a.json> [quick=1]
##                 godot --headless --path game --script res://actors/player/tests/camera_sweep.gd -- phase2=<a.json>.lenses.json out=<b.json>
##   (phase one alone, `meshes=0`, is the old collision-only sweep and writes no lens file)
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
var _tri_cache: Dictionary = {}              # mesh id (whole) or entry name (cut for _station_c) -> [TriangleMesh, faces]
var _station_c := Vector3.ZERO
var _cam_info: Dictionary = {}
var _self_check_found := 0
var _self_check_total := 0
var _station_centres: Dictionary = {}       # station -> centre (phase two cuts the big meshes round it)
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
var _vis_world: Node3D                      # headless only: the valley's meshes, built for test B
var _headless_meshes := false
var _deferred: Array = []                    # headless phase one: [station, lens, hero, yaw, pitch, boom, collider at lens]
var _phase2_in := ""                        # phase2=<lens file>: the headless mesh pass
var _no_headless_meshes := false             # meshes=0: collision only (test A), as before


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a == "quick=1":
			_quick = true
		elif a == "meshes=0":
			_no_headless_meshes = true
		elif a.begins_with("phase2="):
			_phase2_in = a.substr(7)
	if _phase2_in != "":
		_run_phase_two.call_deferred()
	else:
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


## Big merged meshes (a whole town's craft, a terrain block: one of them is over 500 MB as a TriangleMesh) are
## cut to the faces near the current station; small ones (a trunk, a cart) are used whole and kept.
const CROP_OVER_M := 24.0                    # a mesh whose bounds are longer than this is cut per station
const STATION_R := 16.0                      # around a station: the 13 m grid, the 14 m walks and the boom
const RAY_M := 4.0                           # the inside test looks this far from the lens


func _begin_station(c: Vector3) -> void:
	_station_c = c
	for k: Variant in _tri_cache.keys():
		if k is String:                       # cut meshes belong to the station they were cut for
			_tri_cache.erase(k)


## [TriangleMesh, faces] for a mesh entry, in the mesh's own space, or [] when it has no faces near.
func _tri(m: Dictionary) -> Array:
	var mesh: Mesh = m["mesh"]
	var big := (m["aabb"] as AABB).size.length() > CROP_OVER_M
	var key: Variant = String(m["name"]) if big else mesh.get_instance_id()
	if _tri_cache.has(key):
		return _tri_cache[key]
	var faces := mesh.get_faces()
	if big:
		var r := STATION_R + RAY_M
		var box := (m["xf"] as Transform3D).affine_inverse() * AABB(_station_c - Vector3(r, r, r), Vector3(r, r, r) * 2.0)
		var lo := box.position
		var hi := box.end
		var keep := PackedVector3Array()
		for i in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i + 1]
			var c := faces[i + 2]
			if maxf(a.x, maxf(b.x, c.x)) < lo.x or minf(a.x, minf(b.x, c.x)) > hi.x:
				continue
			if maxf(a.y, maxf(b.y, c.y)) < lo.y or minf(a.y, minf(b.y, c.y)) > hi.y:
				continue
			if maxf(a.z, maxf(b.z, c.z)) < lo.z or minf(a.z, minf(b.z, c.z)) > hi.z:
				continue
			keep.append(a)
			keep.append(b)
			keep.append(c)
		faces = keep
	var out: Array = []
	if not faces.is_empty():
		var tm := TriangleMesh.new()
		if tm.create_from_faces(faces):
			out = [tm, faces]
	_tri_cache[key] = out
	return out


## True when the first face a ray from `lp` meets within RAY_M is seen from its back: the point is inside a
## closed mesh. Godot's front faces wind clockwise, so (b - a) x (c - a) points into the solid.
static func _ray_inside(tf: Array, lp: Vector3, dir: Vector3, max_d: float) -> bool:
	var hit := (tf[0] as TriangleMesh).intersect_ray(lp, dir)
	if hit.is_empty() or ((hit["position"] as Vector3) - lp).length() > max_d:
		return false
	var faces: PackedVector3Array = tf[1]
	var i := int(hit["face_index"]) * 3
	if i < 0 or i + 2 >= faces.size():
		return false
	var a := faces[i]
	return (faces[i + 1] - a).cross(faces[i + 2] - a).dot(dir) < 0.0


## Name of a closed visual mesh the point is inside of, or "". Three rays (up, sideways, down) must all
## leave through a back face.
func _inside_mesh(p: Vector3) -> String:
	for m: Dictionary in _meshes:
		if not (m["aabb"] as AABB).has_point(p):
			continue
		var tf := _tri(m)
		if tf.is_empty():
			continue
		var xf: Transform3D = m["xf"]
		var inv := xf.affine_inverse()
		var lp := inv * p
		var max_d := RAY_M * inv.basis.get_scale().x
		if not _ray_inside(tf, lp, (inv.basis * Vector3.UP).normalized(), max_d):
			continue
		var side := (inv.basis * Vector3(0.83, 0.07, 0.55)).normalized()
		var down := (inv.basis * Vector3(0.11, -0.97, 0.21)).normalized()
		if _ray_inside(tf, lp, side, max_d) and _ray_inside(tf, lp, down, max_d):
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
func _test_frame(station: String) -> String:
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
	if _headless_meshes:
		_deferred.append([station, cp, _actor.global_position, _pc.cam_yaw, _pc.cam_pitch, _pc.cam_hit_distance, _collider_at(cp)])
		return ""
	var inside := _inside_mesh(cp)
	if inside != "":
		return "inside mesh " + inside
	return ""


## Whether any world collider touches the lens (a 5 cm ball).
func _collider_at(p: Vector3) -> bool:
	var sq := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.05
	sq.shape = sph
	sq.transform = Transform3D(Basis.IDENTITY, p)
	sq.collision_mask = 1
	sq.exclude = _fighters
	return not _space.intersect_shape(sq, 1).is_empty()


func _note_bad(station: String, what: String) -> void:
	var cp := _pc.cam.global_position
	_note_bad_at(station, what, cp, _actor.global_position, _pc.cam_yaw, _pc.cam_pitch, _pc.cam_hit_distance,
		_collider_at(cp) if what.begins_with("inside mesh") else true)


func _note_bad_at(station: String, what: String, cp: Vector3, hero: Vector3, yaw: float, pitch: float, boom: float, collider_at_lens: bool) -> void:
	var row: Dictionary = _by_station.get(station, {"frames": 0, "bad": 0})
	row["bad"] = int(row["bad"]) + 1
	_by_station[station] = row
	if what.begins_with("inside mesh"):
		_bad_mesh += 1
		# No collider at the lens: the mesh is drawn solid here with no collision for a camera to find.
		if not collider_at_lens:
			_bad_mesh_no_collider += 1
		var nm := what.substr(12).get_slice("#", 0)
		_mesh_names[nm] = int(_mesh_names.get(nm, 0)) + 1
	else:
		_bad_collision += 1
	var seen_key := what.get_slice("#", 0)
	var line := "%s: %s | hero %s cam %s yaw %.2f pitch %.2f boom %.2f" % [station, what, hero.snappedf(0.01), cp.snappedf(0.01), yaw, pitch, boom]
	if not _seen_kinds.has(seen_key) or (_examples.size() < 60 and not what.begins_with("inside mesh")):
		_seen_kinds[seen_key] = true
		_examples.append(line)
	elif _examples.size() < 24:
		_examples.append(line)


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
	_begin_station(Vector3(cx, gy, cz))
	_station_centres[name] = Vector3(cx, gy, cz)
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
				var bad := _test_frame(name)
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
				var bad2 := _test_frame(name)
				if bad2 != "":
					_note_bad(name, bad2)
			await process_frame
	var row: Dictionary = _by_station.get(name, {"frames": 0, "bad": 0})
	print("  %-22s %6d frames, %d bad" % [name, row["frames"], row["bad"]])


## Headless test B: free the valley, build its meshes alone, test every recorded lens against them.
func _camera_info() -> Dictionary:
	return {"distance_m": _pc.tp_distance, "pivot_m": _pc.tp_height, "vfov_deg": _pc.tp_fov_deg, "probe_radius_m": PlayerController.TP_PROBE_RADIUS}


## The inside test must bite: a point a third of the way up a tree trunk's bounds, on its axis, is inside the
## trunk. Up to 40 trunks; at least half must be found (a trunk can lean off its bounds' axis).
func _self_check() -> void:
	for m: Dictionary in _meshes:
		if _self_check_total >= 40:
			break
		if not String(m["name"]).contains("TreeTrunks"):
			continue
		var bb: AABB = m["aabb"]
		var p := bb.get_center()
		p.y = bb.position.y + bb.size.y * 0.33
		_begin_station(p)
		_self_check_total += 1
		if _inside_mesh(p) != "":
			_self_check_found += 1


## Headless phase one's hand-over: everything phase two needs to finish the report.
func _write_lenses(stations_n: int) -> String:
	var path := (_out if _out != "" else OS.get_user_data_dir() + "/camera_sweep.json") + ".lenses.json"
	var rows: Array = []
	for r: Array in _deferred:
		var c: Vector3 = r[1]
		var h: Vector3 = r[2]
		rows.append([r[0], [c.x, c.y, c.z], [h.x, h.y, h.z], r[3], r[4], r[5], r[6]])
	var cen := {}
	for k: String in _station_centres:
		var v: Vector3 = _station_centres[k]
		cen[k] = [v.x, v.y, v.z]
	var w: Object = _world
	var doc := {"world": {"seed": int(_lv.get("session").get("world_seed")) + int(_lv.get("_hamlet_idx")) * 97,
			"settlement_id": w.get("settlement_id"), "settlement_name": w.get("settlement_name"),
			"biome": String(w.get("biome_id")), "culture": String(w.get("culture_id")), "voxel_hash": w.get("hamlet_voxel_hash")},
		"stations_n": stations_n, "station_centres": cen, "by_station": _by_station, "hero_spots": _spots,
		"blocked_spots_skipped": _skipped_spots, "frames": _frames_total, "frames_behind_collision": _bad_collision,
		"shortest_boom_m": _min_boom, "examples": _examples, "camera": _camera_info(), "lenses": rows}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(doc))
	f.close()
	return path


## Headless phase two: build the valley's meshes alone and test every lens phase one recorded.
func _run_phase_two() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(_phase2_in))
	if not (doc is Dictionary):
		print("CAMERA SWEEP: cannot read %s" % _phase2_in)
		quit(98)
		return
	var d: Dictionary = doc
	var wd: Dictionary = d["world"]
	_vis_world = ValleyWorld.new()
	_vis_world.name = "SweepVisualWorld"
	root.add_child(_vis_world)
	_vis_world.build_valley(null, 0, {build_visuals = true, build_collision = false, build_nav = false,
		build_dungeon = false, enable_streamer = false, seed = int(wd["seed"]), settlement_id = int(wd["settlement_id"]),
		settlement_name = String(wd["settlement_name"]), biome = String(wd["biome"]), culture = String(wd["culture"])})
	for i in 2:
		await process_frame
	var same := String(_vis_world.get("hamlet_voxel_hash")) == String(wd["voxel_hash"])
	print("CAMERA SWEEP: phase two, the same voxel world as phase one: %s (%s)" % [same, String(wd["voxel_hash"]).left(16)])
	_collect_meshes(_vis_world)
	_self_check()
	_by_station = d["by_station"]
	_spots = int(d["hero_spots"])
	_skipped_spots = int(d["blocked_spots_skipped"])
	_frames_total = int(d["frames"])
	_bad_collision = int(d["frames_behind_collision"])
	_min_boom = float(d["shortest_boom_m"])
	for e: Variant in d["examples"]:
		_examples.append(String(e))
	_cam_info = d["camera"]
	for k: String in (d["station_centres"] as Dictionary):
		var a: Array = d["station_centres"][k]
		_station_centres[k] = Vector3(a[0], a[1], a[2])
	var lenses: Array = d["lenses"]
	print("CAMERA SWEEP: phase two, %d visual meshes indexed, %d recorded lens positions" % [_meshes.size(), lenses.size()])
	var cur := ""
	for r: Array in lenses:
		if String(r[0]) != cur:
			cur = String(r[0])
			_begin_station(_station_centres[cur] as Vector3)
		var cp := Vector3(r[1][0], r[1][1], r[1][2])
		var inside := _inside_mesh(cp)
		if inside != "":
			_note_bad_at(cur, "inside mesh " + inside, cp, Vector3(r[2][0], r[2][1], r[2][2]), float(r[3]), float(r[4]), float(r[5]), bool(r[6]))
	for st: String in _by_station:
		print("  %-22s %6d frames, %d bad" % [st, int(_by_station[st]["frames"]), int(_by_station[st]["bad"])])
	if not same:
		_bad_collision += 1                  # not the world phase one swept: the result would mean nothing
	await _finish(int(d["stations_n"]))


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
	_headless_meshes = _meshes.size() < 100 and DisplayServer.get_name() == "headless" and not _no_headless_meshes
	if _lv.has_method("_refresh_camera_probe_exclude"):     # gone since AI round two: hit bodies are on layer 5 only
		_lv.call("_refresh_camera_probe_exclude")
	_fighters = _pc.probe_exclude.duplicate()
	print("CAMERA SWEEP: %d visual meshes indexed%s, %d fighter bodies ignored; view %s, boom %.2f m, pivot %.2f m, FOV %.0f" % [_meshes.size(), " (headless: the meshes are built in phase two)" if _headless_meshes else "", _fighters.size(), _pc.view, _pc.tp_distance, _pc.tp_height, _pc.tp_fov_deg])

	if not _headless_meshes and not _meshes.is_empty():
		_self_check()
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
	if _headless_meshes:
		var lens_path := _write_lenses(stations.size())
		print("CAMERA SWEEP: phase one done, %d frames behind collision; %d lens positions written to %s" % [_bad_collision, _deferred.size(), lens_path])
		print("CAMERA SWEEP: phase two (lens inside a drawn mesh): godot --headless --path game --script res://actors/player/tests/camera_sweep.gd -- phase2=%s out=<file.json>" % lens_path)
		_lv.queue_free()
		await process_frame
		quit(mini(_bad_collision, 100) if lens_path != "" else 97)
		return
	await _finish(stations.size())


func _finish(stations_n: int) -> void:
	var bad_total := _bad_collision + _bad_mesh
	if _self_check_total > 0 and _self_check_found * 2 < _self_check_total:
		bad_total += 1                       # the inside test did not bite: the run proves nothing about meshes
	print("CAMERA SWEEP: inside-mesh self-check, %d of %d points in the lower trunk of a tree found inside it" % [_self_check_found, _self_check_total])
	print("CAMERA SWEEP: %d stations, %d hero spots (%d blocked spots skipped), %d frames" % [stations_n, _spots, _skipped_spots, _frames_total])
	print("CAMERA SWEEP: %d frames behind collision, %d frames inside a visual mesh (%d of them with no collider at the lens), shortest boom %.2f m" % [_bad_collision, _bad_mesh, _bad_mesh_no_collider, _min_boom])
	for e: String in _examples:
		print("    ", e)
	for k: Variant in _mesh_names.keys():
		print("    mesh entered: %s (%d frames)" % [k, _mesh_names[k]])
	if _out != "":
		var cam_info := _cam_info if not _cam_info.is_empty() else _camera_info()
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"stations": _by_station, "hero_spots": _spots, "blocked_spots_skipped": _skipped_spots, "frames": _frames_total,
				"frames_behind_collision": _bad_collision, "frames_inside_visual_mesh": _bad_mesh, "inside_mesh_with_no_collider_at_lens": _bad_mesh_no_collider, "shortest_boom_m": snappedf(_min_boom, 0.01),
				"visual_meshes_indexed": _meshes.size(), "meshes_entered": _mesh_names, "examples": _examples,
				"inside_mesh_self_check": {"found": _self_check_found, "of": _self_check_total},
				"camera": cam_info}, "  ") + "\n")
			f.close()
	print("CAMERA SWEEP %s" % ("PASS" if bad_total == 0 else "FAIL"))
	if is_instance_valid(_lv):
		_lv.queue_free()
	if _vis_world != null:
		_vis_world.queue_free()
	await process_frame
	quit(mini(bad_total, 100))
