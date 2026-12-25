extends Node
## Whole-map fall-through sweep, run INSIDE the rig village scene (so it also runs in an exported build:
## `REALM_Prototype.exe --headless --fixed-fps 60 -- --test-sweep minutes=2`; rig_village.gd adds it).
## tests/test_fall.gd drives it from the editor binary. A "fall" is the player's feet more than 0.5 m
## under the terrain top of its column, or leaving the region / dropping under the kill plane. Every
## safety-net respawn also counts as a fall (the net is a backstop; the sweep wants zero).
##   0. hold: from the first frame the player is placed, before the background collision is done,
##      sprint and jump away from the spawn in 8 directions (the streaming's worst case): count the
##      frames the player was held, those held off the floor, and falls
##   1. coverage: a downward ray every 4 voxels over the whole region must hit collision
##   2. grid: a standing spot every 48 voxels; sprint 1.5 s from it with a jump
##   3. edges: sprint at each region edge from 4 spots per edge (walls must hold)
##   4. drops: fall from 15 m onto an 8 x 8 grid of the region (fast falls)
##   5. random: seeded walk / sprint / jump / dodge / crouch spam for `minutes`, re-seeded every 20 s
##      at a random standing spot so the whole map is visited
## Prints "FALL SWEEP: PASS|FAIL ..." and, with quit_when_done, quits with exit code 0 / 1.

signal finished(fails: int)

const S := 1.0 / 16.0
var village: Node3D
var quit_when_done := false
var minutes := 2.0
var seed_value := 4242
var falls := 0
var phase_falls := {}
var lines: Array[String] = []
var _phase := ""
var _last_ok := Vector3.ZERO
var _p: PlayerController
var _b: RegionBuilder


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("minutes="):
			minutes = a.substr(8).to_float()
		if a.begins_with("seed="):
			seed_value = a.substr(5).to_int()
	_run.call_deferred()


func log_line(s: String) -> void:
	print(s)
	lines.append(s)


func _wait(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


func _fallen() -> String:
	var pos := _p.global_position
	var g: float = village.ground_y(pos)
	if g == -INF:
		return "left the region"
	if pos.y < g - 0.5:
		return "%.2f m under the terrain" % (g - pos.y)
	return ""


## One physics frame, then the fall check. Returns true if the player fell (and puts it back).
func _step() -> bool:
	var r0: int = village.get("respawns") if not village.get("legacy") else 0
	await get_tree().physics_frame
	var why := _fallen()
	var r1: int = village.get("respawns") if not village.get("legacy") else 0
	if why == "" and r1 > r0:
		why = "safety-net respawn"
	if why == "":
		if _p.is_on_floor():
			_last_ok = _p.global_position
		return false
	falls += 1
	phase_falls[_phase] = phase_falls.get(_phase, 0) + 1
	if phase_falls[_phase] <= 6:
		log_line("    FALL (%s) at voxel %s: %s" % [_phase, village.vox(_p.global_position).round(), why])
	_place(_last_ok + Vector3(0, 0.05, 0))
	return true


func _place(w: Vector3) -> void:
	_p.global_position = w
	_p.velocity = Vector3.ZERO
	_p.knock = Vector3.ZERO
	_p.reset_physics_interpolation()
	if village.has_method("teleported"):
		village.teleported(w)
	_last_ok = w


func _release() -> void:
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"dodge", &"crouch"]:
		Input.action_release(a)


## A standing spot on the collision at column (x, z): the first upward face from the top with room for
## the capsule. Vector3.INF if none (inside a tree trunk, under a roof with no room, ...).
func stand_at(x: float, z: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = village.get_world_3d().direct_space_state
	var top: Vector3 = (Vector3(x, _b.ny + 4, z) + village.OFF) * S
	var bot: Vector3 = (Vector3(x, -8, z) + village.OFF) * S
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bot, 1))
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		return Vector3.INF
	var feet: Vector3 = hit.position + Vector3(0, 0.01, 0)
	var sq := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	sq.shape = cap
	sq.collision_mask = 1
	# Uneven voxel ground: lift up to 8 voxels until the standing capsule is clear (gravity settles it).
	for h in 9:
		var f := feet + Vector3(0, h * S, 0)
		sq.transform = Transform3D(Basis(), f + Vector3(0, RigActor.HEIGHT * 0.5 + 0.01, 0))
		if space.intersect_shape(sq, 1).is_empty():
			return f
	return Vector3.INF


func _run() -> void:
	_p = village.get("player")
	_b = village.get("builder")
	var t0 := Time.get_ticks_msec()
	# ---- 0. hold ---- (before the background collision is done)
	var waited := 0
	while not village.get("spawned") and waited < 60 * 30:
		await get_tree().physics_frame
		waited += 1
	_phase = "hold"
	_last_ok = _p.global_position
	var h0: int = village.get("holds") if not village.get("legacy") else 0
	var ha0: int = village.get("holds_air") if not village.get("legacy") else 0
	var start := _p.global_position
	var hold_frames := 0
	var done_at := -1
	for dir in 8:
		_place(start)
		_p.cam_yaw = dir * TAU / 8.0
		_p.cam_pitch = 0.0
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		for f in 150:
			if f % 30 == 0:
				Input.action_press(&"jump")
			elif f % 30 == 2:
				Input.action_release(&"jump")
			hold_frames += 1
			if done_at < 0 and village.collision_done():
				done_at = hold_frames
			if await _step():
				break
		_release()
	var held: int = (village.get("holds") if not village.get("legacy") else 0) - h0
	var held_air: int = (village.get("holds_air") if not village.get("legacy") else 0) - ha0
	log_line("  0 hold: %d frames sprinting and jumping from the spawn before the region collision was complete (done at frame %s): held %d frames, %d of them off the floor; fenced %d frames; %d falls" % [
			hold_frames, str(done_at) if done_at >= 0 else "never", held, held_air, village.get("fences") if not village.get("legacy") else 0, phase_falls.get("hold", 0)])
	# Wait for the background collision (legacy: nothing to wait for).
	while not (village.get("spawned") and village.collision_done()) and waited < 60 * 120:
		await get_tree().physics_frame
		waited += 1
	_place(start)
	log_line("FALL SWEEP: region %d x %d voxels, legacy=%s, waited %d frames for collision, spawn on floor %s" % [_b.nx, _b.nz, village.get("legacy"), waited, _p.is_on_floor()])
	_last_ok = _p.global_position
	_phase = "spawn"
	for i in 60:
		await _step()

	# ---- 1. coverage ----
	var space: PhysicsDirectSpaceState3D = village.get_world_3d().direct_space_state
	var miss := 0
	var cols := 0
	for z in range(1, _b.nz, 4):
		for x in range(1, _b.nx, 4):
			cols += 1
			var top: Vector3 = (Vector3(x + 0.5, _b.ny + 4, z + 0.5) + village.OFF) * S
			var bot: Vector3 = (Vector3(x + 0.5, -40, z + 0.5) + village.OFF) * S
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bot, 1)).is_empty():
				miss += 1
	phase_falls["coverage"] = miss
	falls += miss
	log_line("  1 coverage: %d of %d sampled columns have NO collision" % [miss, cols])

	# ---- 2. grid ----
	_phase = "grid"
	var spots := 0
	var k := 0
	for z in range(24, _b.nz, 48):
		for x in range(24, _b.nx, 48):
			var w := stand_at(x + 0.5, z + 0.5)
			if w == Vector3.INF:
				w = stand_at(x + 8.5, z + 8.5)
			if w == Vector3.INF:
				continue
			spots += 1
			_place(w)
			_p.cam_yaw = k * 2.39996
			k += 1
			_p.cam_pitch = 0.0
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			for f in 90:
				if f == 20:
					Input.action_press(&"jump")
				elif f == 22:
					Input.action_release(&"jump")
				if await _step():
					break
			_release()
	log_line("  2 grid: %d spots, %d falls" % [spots, phase_falls.get("grid", 0)])

	# ---- 3. edges ----
	_phase = "edges"
	var escaped := 0
	for e in 4:
		for j in 4:
			var t := (j + 0.5) / 4.0
			var c: Vector2
			var yaw: float
			match e:
				0: c = Vector2(40, t * _b.nz); yaw = PI / 2.0        # west: face -x
				1: c = Vector2(_b.nx - 40, t * _b.nz); yaw = -PI / 2.0
				2: c = Vector2(t * _b.nx, 40); yaw = 0.0             # north: face -z
				_: c = Vector2(t * _b.nx, _b.nz - 40); yaw = PI
			var w := Vector3.INF
			for d in [0, 6, -6, 12, -12, 20, -20]:
				var cc := c + (Vector2(0, d) if e < 2 else Vector2(d, 0))
				w = stand_at(cc.x, cc.y)
				if w != Vector3.INF:
					break
			if w == Vector3.INF:
				continue
			_place(w)
			_p.cam_yaw = yaw
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			for f in 240:
				if f % 40 == 5:
					Input.action_press(&"jump")
				elif f % 40 == 7:
					Input.action_release(&"jump")
				if await _step():
					escaped += 1
					break
			_release()
	log_line("  3 edges: 16 runs at the region edges, %d escaped or fell" % escaped)

	# ---- 4. drops ----
	_phase = "drops"
	var landed := 0
	for gz in 8:
		for gx in 8:
			var x := 20 + gx * (_b.nx - 40) / 7
			var z := 20 + gz * (_b.nz - 40) / 7
			var w := stand_at(x + 0.5, z + 0.5)
			if w == Vector3.INF:
				continue
			_place(w + Vector3(0, 15.0, 0))
			for f in 240:
				if await _step():
					break
				if _p.is_on_floor():
					landed += 1
					break
	log_line("  4 drops: 15 m drops, %d landed, %d falls" % [landed, phase_falls.get("drops", 0)])

	# ---- 5. random ----
	_phase = "random"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var frames := int(minutes * 60.0 * 60.0)
	var jumps := 0
	for f in frames:
		if f % 1200 == 0:
			for tries in 40:
				var w := stand_at(rng.randf_range(8, _b.nx - 8), rng.randf_range(8, _b.nz - 8))
				if w != Vector3.INF:
					_place(w)
					break
		if f % 45 == 0:
			_release()
			_p.cam_yaw = rng.randf() * TAU
			Input.action_press(&"move_forward")
			if rng.randf() < 0.6:
				Input.action_press(&"sprint")
			if rng.randf() < 0.12:
				Input.action_press(&"crouch")
		if f % 45 == 10 and rng.randf() < 0.6:
			Input.action_press(&"jump")
			jumps += 1
		if f % 45 == 12:
			Input.action_release(&"jump")
		if f % 90 == 30 and rng.randf() < 0.3:
			Input.action_press(&"dodge")
		if f % 90 == 32:
			Input.action_release(&"dodge")
		await _step()
	_release()
	log_line("  5 random: %.1f min, %d jumps, %d falls; step-ups %d, mantles %d, fall guards %d" % [minutes, jumps, phase_falls.get("random", 0), _p.ground_steps, _p.air_steps, _p.get("fall_guards") if _p.get("fall_guards") != null else -1])
	var respawns: int = village.get("respawns") if not village.get("legacy") else 0
	log_line("FALL SWEEP: %s - %d falls %s; safety-net respawns %d; held frames %d (%d off the floor); %.1f s wall" % [
		"PASS" if falls == 0 else "FAIL", falls, phase_falls, respawns, village.get("holds"), village.get("holds_air") if not village.get("legacy") else 0, (Time.get_ticks_msec() - t0) / 1000.0])
	finished.emit(falls)
	if quit_when_done:
		get_tree().quit(1 if falls > 0 else 0)
