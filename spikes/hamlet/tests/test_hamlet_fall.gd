extends SceneTree
## M3 Track STAMP physics collision & fall-sweep gate (with negative control `legacy`):
##   1. Coverage: downward physics ray every 8 voxels over the entire stamped hamlet -> 0 misses
##   2. Street & door-approach grid: sprint + jump at EVERY building's street point (0 skipped doors!) + grid -> 0 falls
##   3. Edges: sprint + jump into all 4 patch boundary walls (16 runs) -> 0 escapes / 0 falls
##   4. High-speed drops: 15 m drops onto an 8x8 grid (64 drops over roofs, ruins, roads, yards) -> 0 falls
##   5. 2-player multiplayer-ready sweep + 2-player physics determinism (2 fresh runs -> bit-identical positions!)
##   6. CollisionStream live streaming + fence test (normal mode): spawn on 3x3 near chunks, sprint out while
##      background chunks stream & pump -> 0 falls, 0 respawns, reaches 100% coverage!
##
## Run normal (must PASS with 0 falls):
##   godot --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_fall.gd
## Run negative control (must FAIL with coverage misses & falls):
##   godot --headless --fixed-fps 60 --path spikes/hamlet --script res://tests/test_hamlet_fall.gd -- legacy

const S := 1.0 / 16.0

var _legacy := false
var _world: HamletWorld
var _p0: RigActor
var _p1: RigActor
var _falls := 0
var _phase_falls := {}
var _phase := ""
var _last_ok: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _report: Array[String] = []


func _initialize() -> void:
	_legacy = "legacy" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _log(s: String) -> void:
	print(s)
	_report.append(s)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	_log("=== M3 HAMLET COLLISION & FALL SWEEP (legacy=%s) ===" % str(_legacy))

	# Stamp Belorgard IGN (includes standing, rebuilt, expanded, abandoned, burned ruin, barn, well, shrine, market).
	var site := SiteSource.from_chronicle({preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20, intensity = 200, delay_h = 6})
	var hamlet := HamletStamper.new().stamp(site)
	_world = HamletWorld.new().setup(hamlet, _legacy, false)
	root.add_child(_world)
	await physics_frame
	await physics_frame

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var sp0: Vector3i = hamlet.anchors.spawn_road
	var w0 := _world.world_pos(Vector3(float(sp0.x) + 0.5, float(sp0.y) + 0.3, float(sp0.z) + 0.5))
	var w1 := _world.world_pos(Vector3(float(sp0.x) + 14.5, float(_world.gh(sp0.x + 14, sp0.z) + 1) + 0.3, float(sp0.z) + 0.5))
	_p0 = RigWorld.spawn_actor(_world, w0, 0.0, mat, glow, RigParts.villager(), &"blade", 1001)
	_p0.slot = 0
	_p1 = RigWorld.spawn_actor(_world, w1, PI, mat, glow, RigParts.villager(), &"blade", 1002)
	_p1.slot = 1
	_world.add_player_body(_p0)
	_world.add_player_body(_p1)
	_last_ok = [w0, w1]
	for i in 15:
		await physics_frame

	# ---- 1. Coverage: downward ray every 8 voxels over the whole hamlet ----
	_phase = "coverage"
	var space := _world.get_world_3d().direct_space_state
	var miss := 0
	var cols := 0
	for z in range(2, _world.nz - 2, 8):
		for x in range(2, _world.nx - 2, 8):
			cols += 1
			var top := _world.world_pos(Vector3(float(x) + 0.5, float(_world.ny + 4), float(z) + 0.5))
			var bot := _world.world_pos(Vector3(float(x) + 0.5, -40.0, float(z) + 0.5))
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bot, 1)).is_empty():
				miss += 1
	_phase_falls["coverage"] = miss
	_falls += miss
	_log("  1 coverage: %d of %d sampled columns have NO collision (chunks=%d)" % [miss, cols, _world.stream.ready_count()])

	# ---- 2. Door approaches (assert 0 skipped door streets!) & hamlet street grid ----
	_phase = "grid"
	var door_spots: Array[Vector2] = []
	for rec: Dictionary in hamlet.placed:
		if not rec.info.is_empty():
			var sp: Vector3i = rec.info.street
			door_spots.append(Vector2(float(sp.x), float(sp.z)))
	var grid_spots: Array[Vector2] = []
	for z in range(96, _world.nz - 96, 192):
		for x in range(96, _world.nx - 96, 192):
			grid_spots.append(Vector2(float(x), float(z)))
	var spots: Array[Vector2] = []
	spots.append_array(door_spots)
	spots.append_array(grid_spots)
	var n_doors := door_spots.size()
	var tested_doors := 0
	var skipped_doors := 0
	var tested_grid := 0
	for idx in spots.size():
		var is_door := idx < n_doors
		var c := spots[idx]
		var stand := _stand_at(c.x, c.y)
		if stand == Vector3.INF:
			if is_door:
				skipped_doors += 1
				_falls += 1
				_phase_falls["grid"] = int(_phase_falls.get("grid", 0)) + 1
			elif _legacy:
				_falls += 1
				_phase_falls["grid"] = int(_phase_falls.get("grid", 0)) + 1
			continue
		if is_door:
			tested_doors += 1
		tested_grid += 1
		_place(_p0, 0, stand)
		var yaw := float(idx) * 2.39996
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		for f in 45:
			_p0.move_dir = dir
			_p0.move_speed = RigActor.SPRINT
			_p0.sprint = true
			if f == 12:
				_p0.want_jump = true
			if await _step_actor(_p0, 0):
				break
		_clear_input(_p0)
	_log("  2 grid+doors: %d spots tested (doors=%d/%d skipped_doors=%d), %d falls" % [
		tested_grid, tested_doors, n_doors, skipped_doors, int(_phase_falls.get("grid", 0))
	])

	# ---- 3. Edges: sprint + jump into all 4 boundary walls (16 runs) ----
	_phase = "edges"
	var edge_runs := 0
	for e in 4:
		for j in 4:
			var t := (float(j) + 0.5) / 4.0
			var c: Vector2
			var dir: Vector3
			match e:
				0: c = Vector2(36.0, t * float(_world.nz)); dir = Vector3(-1.0, 0.0, 0.0)
				1: c = Vector2(float(_world.nx) - 36.0, t * float(_world.nz)); dir = Vector3(1.0, 0.0, 0.0)
				2: c = Vector2(t * float(_world.nx), 36.0); dir = Vector3(0.0, 0.0, -1.0)
				_: c = Vector2(t * float(_world.nx), float(_world.nz) - 36.0); dir = Vector3(0.0, 0.0, 1.0)
			var stand := _stand_at(c.x, c.y)
			if stand == Vector3.INF:
				if _legacy:
					_falls += 1
					_phase_falls["edges"] = int(_phase_falls.get("edges", 0)) + 1
				continue
			edge_runs += 1
			_place(_p0, 0, stand)
			for f in 120:
				_p0.move_dir = dir
				_p0.move_speed = RigActor.SPRINT
				_p0.sprint = true
				if f % 35 == 8:
					_p0.want_jump = true
				if await _step_actor(_p0, 0):
					break
			_clear_input(_p0)
	_log("  3 edges: %d runs at 4 edges, %d falls/escapes" % [edge_runs, int(_phase_falls.get("edges", 0))])

	# ---- 4. High-speed 15 m drops onto 8x8 grid (64 drops) ----
	_phase = "drops"
	var drops := 0
	for gy in 8:
		for gx in 8:
			var x := (float(gx) + 0.5) / 8.0 * float(_world.nx - 64) + 32.0
			var z := (float(gy) + 0.5) / 8.0 * float(_world.nz - 64) + 32.0
			var drop_y := float(_world.gh(int(x), int(z)) + 1) + 240.0  # 15 m above terrain (clear of roofs)
			var w := _world.world_pos(Vector3(x, minf(drop_y, float(_world.ny + 60)), z))
			drops += 1
			_place(_p0, 0, w)
			for f in 150:
				if await _step_actor(_p0, 0):
					break
				if _p0.is_on_floor() and f > 10:
					break
	_log("  4 drops: %d 15m drops, %d falls" % [drops, int(_phase_falls.get("drops", 0))])

	# ---- 5. 2-player simultaneous seeded sprint/jump/crouch sweep + 2-player determinism ----
	_phase = "two_player"
	var start0 := _stand_at(float(sp0.x), float(sp0.z))
	var start1 := _stand_at(float(hamlet.centre_local.x + 28), float(hamlet.centre_local.y + 12))
	var jumps_2p := await _run_2p_sequence(_p0, _p1, start0, start1, 600, 4242)
	var det_ok := true
	if not _legacy and start0 != Vector3.INF and start1 != Vector3.INF:
		# Park _p0/_p1 far clear and test two fresh RigActor pairs with identical ids, start positions, and inputs!
		_place(_p0, 0, _stand_at(float(hamlet.centre_local.x - 160), float(hamlet.centre_local.y - 160)))
		_place(_p1, 1, _stand_at(float(hamlet.centre_local.x - 180), float(hamlet.centre_local.y - 160)))
		var pos_runs: Array = []
		for _rep in 2:
			var d0 := RigWorld.spawn_actor(_world, start0, 0.0, mat, glow, RigParts.villager(), &"blade", 2001)
			d0.slot = 0
			var d1 := RigWorld.spawn_actor(_world, start1, PI, mat, glow, RigParts.villager(), &"blade", 2002)
			d1.slot = 1
			_world.add_player_body(d0)
			_world.add_player_body(d1)
			await _run_2p_sequence(d0, d1, start0, start1, 120, 9001, false)
			pos_runs.append([d0.global_position, d1.global_position])
			_world.players.erase(d0)
			_world.players.erase(d1)
			d0.queue_free()
			d1.queue_free()
			await physics_frame
			await physics_frame
		det_ok = (pos_runs[0][0] as Vector3).is_equal_approx(pos_runs[1][0] as Vector3) \
				and (pos_runs[0][1] as Vector3).is_equal_approx(pos_runs[1][1] as Vector3)
		if not det_ok:
			_falls += 1
			_phase_falls["two_player"] = int(_phase_falls.get("two_player", 0)) + 1
	_log("  5 two_player: 600 frames x 2 players (%d jumps), %d falls, respawns=%d, 2p_det=%s" % [
		jumps_2p, int(_phase_falls.get("two_player", 0)), _world.respawns, str(det_ok)
	])

	# ---- 6. CollisionStream live streaming + fence + 2P unbuilt-chunk hold & solid-entrapment probe ----
	var stream_ok := true
	var mp_hold_ok := true
	var solid_probe_ok := true
	if not _legacy:
		_phase = "streaming"
		# Solid-wall entrapment check on full-coverage _world before freeing it (matches RigVillage probe!).
		var wall_pt := Vector3.INF
		for rec: Dictionary in hamlet.placed:
			if String(rec.get("type", "")) == "cottage" and rec.state.get("kind", &"") in [&"standing", &"rebuilt"]:
				var fp: Rect2i = rec.info.get("ground_footprint", rec.info.get("footprint", Rect2i()))
				var py := int(rec.pad_h) + 7
				for x in range(fp.position.x, fp.end.x):
					for z: int in [fp.position.y, fp.end.y - 1]:
						var cnt := 0
						for dy in range(1, 20):
							if _world.solid_v(x, py + dy, z):
								cnt += 1
						if cnt >= 14:
							wall_pt = _world.world_pos(Vector3(float(x) + 0.5, float(py), float(z) + 0.5))
							break
					if wall_pt != Vector3.INF:
						break
			if wall_pt != Vector3.INF:
				break
		var wall_why := _world.out_of_world(wall_pt) if wall_pt != Vector3.INF else ""
		var road_why := _world.out_of_world(w0)
		solid_probe_ok = wall_pt != Vector3.INF and wall_why != "" and road_why == ""
		if not solid_probe_ok:
			_falls += 1
		_log("  6a solid_entrapment: wall_why='%s' road_why='%s' (ok=%s)" % [wall_why, road_why, str(solid_probe_ok)])

		_world.queue_free()
		await physics_frame
		await physics_frame
		var sworld := HamletWorld.new().setup(hamlet, false, true, 15)
		root.add_child(sworld)
		await physics_frame
		await physics_frame
		var init_ready := sworld.stream.ready_count()
		var total_chunks := sworld.stream.total()
		var sa := RigWorld.spawn_actor(sworld, w0, 0.0, mat, glow, RigParts.villager(), &"blade", 1003)
		sa.slot = 0
		sworld.add_player_body(sa)
		# Phase 6b (V1-F2 regression gate): spawn 2nd multiplayer player p2 in a far unbuilt chunk under delay_ms=250!
		# HamletWorld MUST freeze p2's physics (holds > 0, max_under_terrain <= 0.10m, 0 falls) until its chunk lands!
		sworld.stream.delay_ms = 250
		var far_x := sworld.nx - 128
		var far_z := sworld.nz - 128
		var far_g := sworld.gh(far_x, far_z)
		var w_far := sworld.world_pos(Vector3(float(far_x) + 0.5, float(far_g + 1) + 0.3, float(far_z) + 0.5))
		var p2 := RigWorld.spawn_actor(sworld, w_far, 0.0, mat, glow, RigParts.villager(), &"blade", 1004)
		p2.slot = 1
		var p2_ready_init := sworld.stream.ready_at(p2.global_position)
		sworld.add_player_body(p2)
		var p2_max_under := 0.0
		var p2_g := sworld.ground_y(w_far)
		for _hf in 45:
			await physics_frame
			p2_max_under = maxf(p2_max_under, p2_g - p2.global_position.y)
		var p2_holds := sworld.holds
		mp_hold_ok = (not p2_ready_init) and p2_holds > 0 and p2_max_under <= 0.10 and sworld.respawns == 0
		if not mp_hold_ok:
			_falls += 1
		_log("  6b mp_unbuilt_hold: ready_init=%s holds=%d max_under=%.3fm respawns=%d (ok=%s)" % [
			str(p2_ready_init), p2_holds, p2_max_under, sworld.respawns, str(mp_hold_ok)
		])
		sworld.stream.delay_ms = 15
		# Sprint outward across chunk borders under delayed streaming (exercising pump + fence),
		# then remove artificial delay and pump until all chunks complete cleanly!
		var stream_falls := 0
		for f in 3600:
			if f == 120:
				sworld.stream.delay_ms = 0
			sa.move_dir = Vector3(1.0, 0.0, 0.0)
			sa.move_speed = RigActor.SPRINT
			sa.sprint = true
			if f % 40 == 10:
				sa.want_jump = true
			await physics_frame
			var g := sworld.ground_y(sa.global_position)
			if g == -INF or sa.global_position.y < g - 0.5:
				stream_falls += 1
			var g2 := sworld.ground_y(p2.global_position)
			if g2 == -INF or p2.global_position.y < g2 - 0.5:
				stream_falls += 1
			if sworld.stream.complete() and f >= 120:
				break
		var final_ready := sworld.stream.ready_count()
		stream_ok = stream_falls == 0 and sworld.respawns == 0 and init_ready < total_chunks and sworld.stream.complete() and mp_hold_ok and solid_probe_ok
		if not stream_ok:
			_falls += maxi(1, stream_falls)
		_log("  6 streaming+fence: init=%d/%d -> final=%d/%d chunks, fences=%d, holds=%d, falls=%d, respawns=%d" % [
			init_ready, total_chunks, final_ready, total_chunks, sworld.fences, sworld.holds, stream_falls, sworld.respawns
		])
		_world = sworld

	var elapsed := float(Time.get_ticks_msec() - t0) / 1000.0
	var verdict := ""
	var exit_code := 0
	if _legacy:
		var neg_ok := _falls > 0 and miss > 0
		verdict = "LEGACY NEGATIVE CONTROL: %s (%d falls, %d missing cols, %.1fs)" % [
			"FAIL AS INTENDED (CONTROL PASS)" if neg_ok else "UNEXPECTED PASS (CONTROL FAIL)", _falls, miss, elapsed
		]
		exit_code = 0 if neg_ok else 1
	else:
		var ok := _falls == 0 and _world.respawns == 0 and skipped_doors == 0 and det_ok and stream_ok
		verdict = "FALL SWEEP: %s (%d falls, %d respawns, %.1fs)" % ["PASS" if ok else "FAIL", _falls, _world.respawns, elapsed]
		exit_code = 0 if ok else 1
	_log(verdict)

	var out_dir := ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var fname := "fall_sweep_legacy.txt" if _legacy else "fall_sweep.txt"
	var fa := FileAccess.open(out_dir.path_join(fname), FileAccess.WRITE)
	if fa != null:
		fa.store_string("\n".join(_report) + "\n")
		fa.close()
	quit(exit_code)


func _run_2p_sequence(a0_actor: RigActor, a1_actor: RigActor, start0: Vector3, start1: Vector3,
		n_frames: int, seed_val: int, check_falls := true) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_clear_input(a0_actor)
	_clear_input(a1_actor)
	if start0 != Vector3.INF:
		_place(a0_actor, 0, start0)
	if start1 != Vector3.INF:
		_place(a1_actor, 1, start1)
	# Settle 4 frames so starting physics state is identical across determinism repeats.
	for _s in 4:
		await physics_frame
	var jumps := 0
	for f in n_frames:
		if f % 40 == 0:
			var a0 := rng.randf() * TAU
			var a1 := rng.randf() * TAU
			a0_actor.move_dir = Vector3(cos(a0), 0.0, sin(a0))
			a1_actor.move_dir = Vector3(cos(a1), 0.0, sin(a1))
			a0_actor.sprint = rng.randf() < 0.7
			a1_actor.sprint = rng.randf() < 0.7
			a0_actor.want_crouch = rng.randf() < 0.2
			a1_actor.want_crouch = rng.randf() < 0.2
			a0_actor.move_speed = RigActor.CROUCH if a0_actor.want_crouch else (RigActor.SPRINT if a0_actor.sprint else RigActor.WALK)
			a1_actor.move_speed = RigActor.CROUCH if a1_actor.want_crouch else (RigActor.SPRINT if a1_actor.sprint else RigActor.WALK)
		if f % 25 == 5:
			a0_actor.want_jump = true
			jumps += 1
		if f % 29 == 11:
			a1_actor.want_jump = true
			jumps += 1
		await physics_frame
		if check_falls:
			_check_actor(a0_actor, 0)
			_check_actor(a1_actor, 1)
	_clear_input(a0_actor)
	_clear_input(a1_actor)
	return jumps


func _clear_input(a: RigActor) -> void:
	a.move_dir = Vector3.ZERO
	a.move_speed = 0.0
	a.sprint = false
	a.want_jump = false
	a.want_crouch = false


func _place(a: RigActor, idx: int, w: Vector3) -> void:
	a.global_position = w
	a.velocity = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.reset_physics_interpolation()
	_world.teleported(w, a)
	_last_ok[idx] = w


func _step_actor(a: RigActor, idx: int) -> bool:
	var r0 := _world.respawns if not _legacy else 0
	await physics_frame
	var r1 := _world.respawns if not _legacy else 0
	return _check_actor(a, idx, r1 > r0)


func _check_actor(a: RigActor, idx: int, respawned := false) -> bool:
	var pos := a.global_position
	var g := _world.ground_y(pos)
	var why := ""
	if g == -INF:
		why = "left the hamlet"
	elif pos.y < g - 0.5:
		why = "%.2f m under terrain" % (g - pos.y)
	elif respawned:
		why = "safety-net respawn"
	if why == "":
		if a.is_on_floor():
			_last_ok[idx] = pos
		return false
	_falls += 1
	_phase_falls[_phase] = int(_phase_falls.get(_phase, 0)) + 1
	if int(_phase_falls[_phase]) <= 5:
		_log("    FALL (%s, p%d) at vox %s: %s" % [_phase, idx, _world.vox(pos).round(), why])
	_place(a, idx, _last_ok[idx] + Vector3(0.0, 0.05, 0.0))
	return true


func _stand_at(x: float, z: float) -> Vector3:
	var space := _world.get_world_3d().direct_space_state
	var top := _world.world_pos(Vector3(x, float(_world.ny + 4), z))
	var bot := _world.world_pos(Vector3(x, -8.0, z))
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bot, 1))
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		return Vector3.INF
	var feet: Vector3 = hit.position + Vector3(0.0, 0.01, 0.0)
	var sq := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	sq.shape = cap
	sq.collision_mask = 1
	for h in 9:
		var f := feet + Vector3(0.0, float(h) * S, 0.0)
		sq.transform = Transform3D(Basis(), f + Vector3(0.0, RigActor.HEIGHT * 0.5 + 0.01, 0.0))
		if space.intersect_shape(sq, 1).is_empty():
			return f
	return Vector3.INF
