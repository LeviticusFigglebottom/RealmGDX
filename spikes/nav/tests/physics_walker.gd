class_name NavPhysicsWalker
extends CharacterBody3D
## Faithful RigActor physics walker for Track NAV gates (game/actors/player/rig_actor.gd).
## Uses identical CapsuleShape3D (R=4.5 vox, H=26 vox, safe_margin=0.01 m), gravity, floor_snap,
## and _step_up / _step_over logic in both player (step_over=true) and NPC (step_over=false) modes.

const S := 1.0 / 16.0
const HEIGHT := 26.0 * S
const RADIUS := 4.5 * S
const GRAVITY := 9.8
const MAX_FALL := 15.0
const MAX_STEP := 4
const AIR_STEP := 8
const WALK := 2.8
const SPRINT := 5.0

var step_over := true
var ground_steps := 0
var air_steps := 0
var wall_frames := 0
var _slid := false


static func build_world_collision(parent: Node3D, vol: VoxelVolume) -> StaticBody3D:
	var sz := vol.get_size()
	var faces := vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	cs.shape = shape
	sb.add_child(cs)
	parent.add_child(sb)
	return sb


func configure(start_vox: Vector3, is_player_step_over := true) -> void:
	step_over = is_player_step_over
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 5.0 * S
	floor_max_angle = deg_to_rad(50.0)
	safe_margin = 0.01
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position.y = HEIGHT * 0.5
	add_child(cs)
	global_position = (start_vox + Vector3(0.0, 0.2, 0.0)) * S
	velocity = Vector3.ZERO
	ground_steps = 0
	air_steps = 0
	wall_frames = 0


func tick_move(move_dir: Vector3, speed: float, dt: float) -> void:
	var on_floor := is_on_floor()
	var want := Vector3(move_dir.x, 0.0, move_dir.z)
	if want.length() > 0.001:
		want = want.normalized() * speed
	var accel := 14.0 if on_floor else 3.0
	velocity.x = lerpf(velocity.x, want.x, 1.0 - exp(-accel * dt))
	velocity.z = lerpf(velocity.z, want.z, 1.0 - exp(-accel * dt))
	if not on_floor:
		velocity.y = maxf(velocity.y - GRAVITY * dt, -MAX_FALL)
	var before := global_position
	var was_floor := on_floor
	move_and_slide()
	if is_on_wall():
		wall_frames += 1
	_step_up(before, want, dt, was_floor)


func _step_up(before: Vector3, want: Vector3, dt: float, was_floor: bool) -> void:
	var flat := Vector3(want.x, 0.0, want.z)
	if flat.length() < 0.05 or not is_on_wall():
		return
	var moved := Vector3(global_position.x - before.x, 0.0, global_position.z - before.z)
	if moved.length() > flat.length() * dt * 0.8:
		return
	if get_wall_normal().dot(flat.normalized()) > 0.3:
		return
	var reach := MAX_STEP if was_floor else AIR_STEP
	var xf := Transform3D(global_transform.basis, before)
	for h in range(1, reach + 1):
		var up := Vector3(0.0, h * S, 0.0)
		if test_move(xf, up):
			return
		var step_v: Vector3
		if step_over:
			step_v = _step_over(Transform3D(xf.basis, before + up), flat, dt, was_floor)
			if step_v == Vector3.INF:
				continue
		else:
			_slid = false
			step_v = flat.normalized() * maxf(flat.length() * dt, 3.0 * S)
			if test_move(Transform3D(xf.basis, before + up), step_v):
				continue
		var slid := _slid
		var was := global_position
		global_position = before + up + step_v
		var kc := KinematicCollision3D.new()
		var landed := test_move(global_transform, Vector3(0.0, -h * S, 0.0), kc)
		if landed:
			global_position += kc.get_travel()
		var rise := global_position.y - before.y
		if step_over and (not landed or (was_floor and rise < 0.25 * S) or (slid and not _floor_under_centre())):
			global_position = was
			continue
		if velocity.y < 0.0:
			velocity.y = 0.0
		apply_floor_snap()
		if was_floor:
			ground_steps += 1
		else:
			air_steps += 1
		return


func _step_over(from: Transform3D, flat: Vector3, dt: float, slide_ok: bool) -> Vector3:
	var dir := flat.normalized()
	var kc := KinematicCollision3D.new()
	_slid = false
	var first := true
	for dist: float in [maxf(flat.length() * dt, 3.0 * S), 2.0 * S, 1.0 * S]:
		var step_v := dir * dist
		if not test_move(from, step_v, kc):
			_slid = not first
			return step_v
		first = false
		var n := kc.get_normal()
		n.y = 0.0
		if not slide_ok or n.length() < 0.5:
			continue
		n = n.normalized()
		if absf(n.dot(dir)) > 0.5:
			continue
		var slide := step_v - n * minf(step_v.dot(n), 0.0) + n * 0.15 * S
		if slide.length() > 0.5 * S and not test_move(from, slide):
			_slid = true
			return slide
	return Vector3.INF


func _floor_under_centre() -> bool:
	var from := global_position + Vector3(0.0, S, 0.0)
	var to := global_position - Vector3(0.0, (MAX_STEP + 1.5) * S, 0.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.7


## Follow a voxel-space waypoint polyline at 60 Hz until reaching the final goal or timing out.
func walk_path(tree: SceneTree, points: PackedVector3Array, speed := WALK, max_frames := 1500) -> Dictionary:
	if points.is_empty():
		return {arrived = false, mantles = 0, frames = 0, max_y = 0.0, end_vox = Vector3.ZERO, wp = 0}
	for _s in 12:
		tick_move(Vector3.ZERO, 0.0, 1.0 / 60.0)
		await tree.physics_frame
	var m0 := air_steps
	var g0 := ground_steps
	var w0 := wall_frames
	var wp := 1 if points.size() > 1 else 0
	var max_y := global_position.y / S
	var arrived := false
	var f_used := 0
	var stall := 0
	var prev_pos := global_position
	for f in max_frames:
		f_used = f + 1
		var pv := global_position / S
		max_y = maxf(max_y, pv.y)
		var tgt := points[wp]
		var d2 := Vector2(tgt.x - pv.x, tgt.z - pv.z)
		var dy := absf(tgt.y - pv.y)
		var is_last := wp == points.size() - 1
		var tol_xz := 3.5 if is_last else 2.2
		var tol_y := 4.0 if is_last else 8.0
		if d2.length() <= tol_xz and dy <= tol_y and (not is_last or is_on_floor()):
			if is_last:
				arrived = true
				break
			wp += 1
			stall = 0
			continue
		var dir := Vector3(d2.x, 0.0, d2.y)
		tick_move(dir, speed, 1.0 / 60.0)
		await tree.physics_frame
		if global_position.distance_to(prev_pos) < 0.002:
			stall += 1
			if stall > 120:
				break
		else:
			stall = 0
			prev_pos = global_position
	return {
		arrived = arrived,
		mantles = air_steps - m0,
		ground_steps = ground_steps - g0,
		wall_frames = wall_frames - w0,
		frames = f_used,
		max_y = max_y,
		end_vox = global_position / S,
		wp = wp,
		wp_total = points.size(),
	}
