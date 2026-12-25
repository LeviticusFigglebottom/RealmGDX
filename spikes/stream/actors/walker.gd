class_name StreamWalker
extends CharacterBody3D
## A scripted player body on streamed collision, with the fall-through lessons from spikes/rig (BACKLOG "Fall-through"):
##  1. fence: physics is held while any column within 1 of the player has no collision yet (TerrainStreamer.collision_ready);
##  2. safe spawn: physics starts only after a downward probe finds an upward face, then lifts until the capsule is clear;
##  3. safety net: a ring of the last 8 safe spots (>= 0.5 m apart); respawn below the kill plane or when stuck > 1 m
##     under the column's ground for 6 frames;
##  4. MAX_FALL 15 m/s and a continuous-collision backstop ray (fall guard).
##  5. prediction before freezing (round 2): the body reports its wished velocity, so the streamer builds collision
##     along it first (collision_lookahead_ms); when the ready ground ahead (TerrainStreamer.collision_reach) is
##     shorter than LOOK_T seconds of motion the speed is capped to it (slowed smoothly, counted in `slowed`). The
##     fence (1.) stays as the last-resort safety net and is counted in `holds`.
## Collision itself is built nearest-first around every actor by VoxelWorld (collision radius in sections).
## Positions in metres; the streamer works in voxels (S = 1/16 m).

const S := 1.0 / 16.0
const GRAVITY := 20.0
const MAX_FALL := 15.0
const RADIUS := 0.28
const HEIGHT := 1.7
const JUMP_V := 6.5
const LOOK_T := 0.4          # s of motion that must stay on ready collision (else the speed is capped)
const RECOVER := 3.0         # speed-scale recovery per second after a cap (smooth speed-up)

var streamer: TerrainStreamer
var actor_id := 0
var fence := true
var net := true
var guard := true
var slow := true             # prediction: cap the speed to the ready reach instead of running into the fence
var live := false
var wish := Vector3.ZERO     # desired horizontal velocity (m/s), set by the driver
var jump := false
var holds := 0               # physics frames held by the fence (frozen)
var slowed := 0              # physics frames with the speed capped by the collision reach
var stopped := 0             # of those, frames capped to (almost) zero: frozen in effect, reported with holds
var speed_scale := 1.0
var speed_sum := 0.0         # sum of (actual / wished) horizontal speed over moving frames
var speed_frames := 0
var spawn_holds := 0
var respawns := 0
var fall_guards := 0
var falls := 0               # fall episodes: feet > 0.5 m under the ground top
var in_fall := false
var max_depth := 0.0         # deepest feet-under-ground seen (m)
var safe: Array[Vector3] = []
var under := 0
var events: Array = []
var accum_phys_us := 0


func _init() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RADIUS
	cap.height = HEIGHT
	cs.shape = cap
	cs.position = Vector3(0, HEIGHT * 0.5, 0)
	add_child(cs)
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	max_slides = 6


func setup(s: TerrainStreamer, id: int, pos: Vector3, p_fence := true, p_net := true, p_guard := true, p_slow := true) -> void:
	streamer = s
	actor_id = id
	fence = p_fence
	net = p_net
	guard = p_guard
	slow = p_slow and p_fence
	global_position = pos
	live = false


func teleported(p: Vector3) -> void:
	global_position = p
	velocity = Vector3.ZERO
	live = false
	safe.clear()
	in_fall = false
	under = 0


## Lift a live body straight up by h metres and let it fall (no re-spawn, so no snap to the ground). The fall sweep's
## drops use this: teleported() re-spawns, and with the fence on the spawn snaps the body to the ray-hit ground, so a
## "15 m drop" through teleported() never left the ground (verification F2, 2026-12-11).
func lift(h: float) -> void:
	global_position.y += h
	velocity = Vector3.ZERO
	in_fall = false
	under = 0


func ground_top(p: Vector3) -> float:
	return float(streamer.ground_height(int(floor(p.x / S)), int(floor(p.z / S))) + 1) * S


func _vox() -> Vector3:
	return global_position / S


func _physics_process(dt: float) -> void:
	if streamer == null:
		return
	var _t0 := Time.get_ticks_usec()
	streamer.set_actor(actor_id, _vox(), Vector3(wish.x, 0, wish.z) / S)
	if not live:
		if fence and not streamer.collision_ready(_vox(), 1):
			spawn_holds += 1
			accum_phys_us += Time.get_ticks_usec() - _t0
			return
		_spawn()
		accum_phys_us += Time.get_ticks_usec() - _t0
		return
	if fence and not streamer.collision_ready(_vox(), 1):
		holds += 1
		accum_phys_us += Time.get_ticks_usec() - _t0
		return
	var spd := Vector2(wish.x, wish.z).length()
	var scale := 1.0
	if slow and spd > 0.01:
		var need := spd * LOOK_T
		var reach := streamer.collision_reach(_vox(), Vector3(wish.x, 0, wish.z) / S, need / S + 64.0, 1) * S
		var cap := clampf(reach / need, 0.0, 1.0)
		# drop at once (safety), recover smoothly
		speed_scale = cap if cap < speed_scale else minf(cap, speed_scale + RECOVER * dt)
		scale = speed_scale
		if scale < 0.98:
			slowed += 1
		if scale < 0.05:
			stopped += 1
	if spd > 0.01:
		speed_sum += scale
		speed_frames += 1
	velocity.x = wish.x * scale
	velocity.z = wish.z * scale
	if is_on_floor():
		velocity.y = JUMP_V if jump else velocity.y
	else:
		velocity.y = maxf(velocity.y - GRAVITY * dt, -MAX_FALL)
	jump = false
	var before := global_position
	move_and_slide()
	if guard:
		_fall_guard(before)
	_check_fall()
	if net:
		_safety_net()
	accum_phys_us += Time.get_ticks_usec() - _t0


## Safe spawn: probe down from above for an upward face, then lift until the standing capsule is clear.
func _spawn() -> void:
	var space := get_world_3d().direct_space_state
	var p := global_position
	var top := ground_top(p)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, top + 30.0, p.z), Vector3(p.x, top - 6.0, p.z))
	var hit := space.intersect_ray(q)
	if fence and (hit.is_empty() or hit.normal.y < 0.7):
		spawn_holds += 1
		return
	var y: float = hit.position.y if not hit.is_empty() else p.y
	var shp := PhysicsShapeQueryParameters3D.new()
	shp.shape = (get_child(0) as CollisionShape3D).shape
	for k in 9:
		shp.transform = Transform3D(Basis(), Vector3(p.x, y + 0.02 + k * S + HEIGHT * 0.5, p.z))
		shp.exclude = [get_rid()]
		if space.intersect_shape(shp, 1).is_empty():
			y += 0.02 + k * S
			break
	global_position = Vector3(p.x, y if fence else p.y, p.z)
	velocity = Vector3.ZERO
	live = true


func _fall_guard(before: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(before + Vector3(0, 0.9, 0), global_position)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and hit.normal.y >= 0.7 and hit.position.y > global_position.y + 0.01:
		global_position.y = hit.position.y
		velocity.y = 0.0
		fall_guards += 1


func _check_fall() -> void:
	var depth := ground_top(global_position) - global_position.y
	max_depth = maxf(max_depth, depth)
	if depth > 0.5:
		if not in_fall:
			in_fall = true
			falls += 1
			events.append({t = Time.get_ticks_msec(), kind = "fall", pos = global_position, depth = depth})
	elif depth < 0.1:
		in_fall = false


func _safety_net() -> void:
	var top := ground_top(global_position)
	var depth := top - global_position.y
	if is_on_floor() and depth < 0.1:
		if safe.is_empty() or safe[-1].distance_to(global_position) >= 0.5:
			safe.append(global_position)
			if safe.size() > 8:
				safe.pop_front()
	under = under + 1 if depth > 1.0 else 0
	if depth > 4.0 or under > 6:
		var to: Vector3 = safe[0] if not safe.is_empty() else Vector3(global_position.x, top + 0.5, global_position.z)
		respawns += 1
		var msg := "walker %d respawn: feet %.2f m under ground at %s -> %s" % [actor_id, depth, global_position, to]
		print(msg)
		push_warning(msg)
		events.append({t = Time.get_ticks_msec(), kind = "respawn", pos = global_position, depth = depth})
		global_position = to + Vector3(0, 0.1, 0)
		velocity = Vector3.ZERO
		under = 0
		in_fall = false


func counters() -> Dictionary:
	return {falls = falls, respawns = respawns, fence_holds = holds, slowed_frames = slowed, stopped_frames = stopped, spawn_holds = spawn_holds,
			fall_guards = fall_guards, max_depth_m = max_depth,
			mean_speed_scale = speed_sum / speed_frames if speed_frames > 0 else 1.0}
