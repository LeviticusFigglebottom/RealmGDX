extends SceneTree
## Phase 5 Dedicated Verification Suite: Fluid, Weighty Locomotion, Procedural Articulation & Camera Feel.
##
## Verifies:
##   P5-01: Smooth sprint ramp-up (monotonic 0.35s ease curve, no 1-frame snap), crisp foot-plant decel,
##          floor_max_angle >= 45 deg (48 deg), floor_snap_length >= 0.30 (0.35 m), continuous rolling slope traversal.
##   P5-02: Coyote time (0.11 s grace jump + late negative control + no double-jump), jump input buffer (0.12 s),
##          and landing impact + damped landing_dip spring + brief velocity absorption.
##   P5-03: Smooth critically-damped character turning (non-linear acceleration/deceleration, zero overshoot)
##          and strafe banking angle (move_bank_rad non-zero during strafe, opposite L/R signs, decays to 0 at rest).
##   P5-04: RigAnimator distinct alternating left/right footstep events synced to gait phase, plus
##          upper/lower-body stance split across all 8 weapon-family stances (28/28 pairwise distinct).
##   P5-05: RigParts sculpted medieval craft attachments (pauldrons, surcoat, belt, cloak, greaves, helm visor)
##          with OrganicPropMaterials PBR shaders + 1st-person hide-layer hygiene.
##   P5-06: PlayerController 1st-person sprint FOV breathe, strafe roll tilt, footstep-coupled figure-8 sway,
##          ViewModel.add_look_impulse wiring, 3rd-person smooth anti-popping spring recovery, and
##          accessibility.motion_reduction zeroing all sway/tilt/dip/FOV-kick cleanly.
##   P5-07: 2x bit-identical deterministic SHA-256 digest and 0 leaked orphan nodes.
##
## Run headless:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_overhaul_p5_locomotion.gd

const DT := 1.0 / 60.0
const S := 1.0 / 16.0
const LOWER_BONES: Array[StringName] = [
	&"hips", &"upper_leg_r", &"lower_leg_r", &"foot_r",
	&"upper_leg_l", &"lower_leg_l", &"foot_l",
]
const UPPER_BONES: Array[StringName] = [
	&"torso", &"head",
	&"upper_arm_r", &"lower_arm_r", &"hand_r",
	&"upper_arm_l", &"lower_arm_l", &"hand_l",
]

var _passed := 0
var _failed := 0
var _base_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(tag: String, cond: bool, msg: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [tag, msg, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [tag, msg, ("" if detail == "" else " -- " + detail)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _release_all() -> void:
	for a: StringName in PlayerController.ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)


func _make_box_body(parent: Node3D, pos: Vector3, sz: Vector3, rot_euler: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	cs.shape = box
	body.add_child(cs)
	body.position = pos
	body.rotation = rot_euler
	parent.add_child(body)
	return body


func _make_actor(parent: Node3D, at: Vector3, yaw: float = 0.0, id: int = 5001) -> RigActor:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	var a := RigWorld.spawn_actor(parent, at, yaw, mat, glow, RigParts.villager(), &"blade", id)
	a.standalone = false
	return a


func _run() -> void:
	print("==========================================================================")
	print("PHASE 5 VERIFICATION: FLUID LOCOMOTION, PROCEDURAL GAIT & CAMERA FEEL")
	print("==========================================================================")
	await _render_frames(2)
	await _frames(2)
	_base_orphans = _orphans()

	await _test_locomotion_curves_and_slopes()
	await _test_coyote_buffer_and_landing()
	await _test_turning_and_strafe_banking()
	_test_animator_footsteps_and_stances()
	await _test_rig_parts_pbr_craft()
	await _test_player_controller_camera_feel()

	# Determinism: 2x bit-identical simulation digest
	var d1 := await _run_deterministic_digest()
	var d2 := await _run_deterministic_digest()
	_gate("P5-DET", d1.length() == 64 and d1 == d2,
		"2x consecutive deterministic locomotion/animator/camera runs produce bit-identical SHA-256 digest",
		"d1=%s d2=%s" % [d1.substr(0, 16), d2.substr(0, 16)])
	print("P5_LOCOMOTION_DIGEST=%s" % d1)

	_release_all()
	await _render_frames(4)
	await _frames(2)
	var orphan_delta := _orphans() - _base_orphans
	_gate("P5-ORPH", orphan_delta == 0,
		"Full test teardown leaves 0 leaked orphan nodes",
		"orphan_delta=%d (now=%d base=%d)" % [orphan_delta, _orphans(), _base_orphans])

	print("==========================================================================")
	print("P5_LOCOMOTION_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# P5-01: Smooth sprint ramp-up, crisp deceleration, slope config & rolling hills
# ==============================================================================

func _test_locomotion_curves_and_slopes() -> void:
	print("\n=== P5-01: Ground Accel/Decel, Sprint Ramp & Continuous Slopes ===")
	var world := Node3D.new()
	root.add_child(world)
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(80.0, 1.0, 80.0))
	await _frames(2)

	var a := _make_actor(world, Vector3(0.0, 0.05, 0.0), 0.0, 5101)
	for _i in 10:
		a.tick(DT)
		await _frames(1)

	# 1A. Slope & snap configuration
	_gate("P5-01A",
		a.floor_max_angle >= deg_to_rad(45.0) and a.floor_snap_length >= 0.30,
		"CharacterBody3D slope/snap configured for rolling hills (angle>=45 deg, snap>=0.30 m)",
		"angle=%.1f deg snap=%.3f m" % [rad_to_deg(a.floor_max_angle), a.floor_snap_length])

	# 1B. Walk up to steady pace, then trigger sprint -> smooth monotonic 0.35 s ramp, NO 1-frame snap!
	a.anim.ready = false
	a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": false})
	for _i in 45:
		a.tick(DT)
		await _frames(1)
	var walk_v := Vector2(a.velocity.x, a.velocity.z).length()

	a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": true})
	var ramp_speeds: Array[float] = []
	var ramp_vals: Array[float] = []
	for _i in 25: # ~0.417 s covering the 0.35 s ramp
		a.tick(DT)
		await _frames(1)
		ramp_speeds.append(Vector2(a.velocity.x, a.velocity.z).length())
		ramp_vals.append(a.sprint_ramp)
	# Continue slightly longer so velocity settles near SPRINT
	for _i in 20:
		a.tick(DT)
		await _frames(1)
	var sprint_v := Vector2(a.velocity.x, a.velocity.z).length()

	var monotonic := true
	for i in range(1, ramp_speeds.size()):
		if ramp_speeds[i] < ramp_speeds[i - 1] - 0.002:
			monotonic = false
			break
	var no_one_frame_snap := ramp_speeds[0] < walk_v + 0.35 and ramp_vals[0] < 0.15
	var smooth_mid := ramp_vals[10] > 0.35 and ramp_vals[10] < 0.70
	_gate("P5-01B",
		monotonic and no_one_frame_snap and smooth_mid and sprint_v > 4.6 and walk_v > 2.4,
		"Sprint ramps monotonically over 0.35 s without 1-frame velocity snap",
		"walk=%.2f frame1=%.2f mid_ramp=%.2f sprint=%.2f mono=%s" % [walk_v, ramp_speeds[0], ramp_vals[10], sprint_v, str(monotonic)])

	# 1C. Crisp foot-plant deceleration on input release (no ice-skating)
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	var v_after_6 := 0.0
	var v_after_24 := 0.0
	for i in 24:
		a.tick(DT)
		await _frames(1)
		if i == 5:
			v_after_6 = Vector2(a.velocity.x, a.velocity.z).length()
		if i == 23:
			v_after_24 = Vector2(a.velocity.x, a.velocity.z).length()
	_gate("P5-01C",
		RigActor.GROUND_DECEL > RigActor.GROUND_ACCEL and v_after_6 < sprint_v * 0.45 and v_after_24 < 0.25,
		"Crisp foot-plant deceleration stops cleanly without ice-skating",
		"accel=%.1f decel=%.1f v0=%.2f v6=%.2f v24=%.3f" % [RigActor.GROUND_ACCEL, RigActor.GROUND_DECEL, sprint_v, v_after_6, v_after_24])

	# 1D. Continuous sculpted slope traversal (flush 22 deg uphill + flat crest + flush 22 deg downhill, zero micro-hops!)
	var slope_angle := deg_to_rad(22.0)
	var ramp_len := 6.0
	var thick := 0.4
	var rise := ramp_len * sin(slope_angle)
	var run := ramp_len * cos(slope_angle)
	var z0 := 4.0
	var z1 := z0 + run
	var z2 := z1 + 4.0
	var z3 := z2 + run
	_make_box_body(world, Vector3(12.0, rise * 0.5 - thick * 0.5 * cos(slope_angle), (z0 + z1) * 0.5 + thick * 0.5 * sin(slope_angle)),
		Vector3(6.0, thick, ramp_len), Vector3(-slope_angle, 0.0, 0.0))
	_make_box_body(world, Vector3(12.0, rise - thick * 0.5, (z1 + z2) * 0.5),
		Vector3(6.0, thick, z2 - z1), Vector3.ZERO)
	_make_box_body(world, Vector3(12.0, rise * 0.5 - thick * 0.5 * cos(slope_angle), (z2 + z3) * 0.5 - thick * 0.5 * sin(slope_angle)),
		Vector3(6.0, thick, ramp_len), Vector3(slope_angle, 0.0, 0.0))
	await _frames(2)

	var s_actor := _make_actor(world, Vector3(12.0, 0.05, 1.5), 0.0, 5102)
	s_actor.anim.ready = false
	for _i in 8:
		s_actor.tick(DT)
		await _frames(1)
	s_actor.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": true})
	var air_ticks := 0
	var max_y := 0.0
	var min_y_after_peak := 99.0
	for _i in 260:
		s_actor.tick(DT)
		await _frames(1)
		if not s_actor.is_on_floor():
			air_ticks += 1
		if s_actor.global_position.y > max_y:
			max_y = s_actor.global_position.y
		if s_actor.global_position.z > z3:
			min_y_after_peak = minf(min_y_after_peak, s_actor.global_position.y)
	_gate("P5-01D",
		max_y > rise - 0.1 and min_y_after_peak < 0.15 and air_ticks == 0 and s_actor.global_position.z > z3 + 0.5,
		"Sprinting up and down a 22 deg rolling hill maintains continuous floor contact with 0 micro-hops",
		"max_y=%.2f after_y=%.2f z=%.2f air_ticks=%d" % [max_y, min_y_after_peak, s_actor.global_position.z, air_ticks])

	world.queue_free()
	await _frames(2)


# ==============================================================================
# P5-02: Coyote time, jump input buffer, and landing impact / dip spring
# ==============================================================================

func _test_coyote_buffer_and_landing() -> void:
	print("\n=== P5-02: Coyote Time, Jump Buffer & Landing Dip Spring ===")
	var world := Node3D.new()
	root.add_child(world)
	# Elevated ledge from z = -4..0 (top at y = 2.0), lower floor at y = 0.0
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	_make_box_body(world, Vector3(0.0, 1.5, -2.0), Vector3(8.0, 1.0, 4.0))
	await _frames(2)

	# 2A. Coyote time: walk off ledge, wait 4 frames (~0.067 s < 0.11 s) airborne, jump succeeds!
	var a := _make_actor(world, Vector3(0.0, 2.05, -0.4), 0.0, 5201)
	for _i in 10:
		a.tick(DT)
		await _frames(1)
	a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": false})
	var air_after_ledge := 0
	var coyote_jumped := false
	var coyote_vy := 0.0
	for _i in 80:
		a.tick(DT)
		await _frames(1)
		if not a.is_on_floor():
			air_after_ledge += 1
			if air_after_ledge == 4:
				a.command(&"jump")
				a.tick(DT)
				await _frames(1)
				coyote_vy = a.velocity.y
				coyote_jumped = coyote_vy > 2.5
				break
	# Verify no double-jump after coyote jump!
	a.command(&"jump")
	a.tick(DT)
	await _frames(1)
	var no_double_jump := a.velocity.y < coyote_vy

	# Negative control: wait 9 frames (~0.15 s > 0.11 s) off ledge -> coyote expired, jump must NOT fire.
	var b := _make_actor(world, Vector3(2.0, 2.05, -0.4), 0.0, 5202)
	for _i in 10:
		b.tick(DT)
		await _frames(1)
	b.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": false})
	var b_air := 0
	var late_jumped := false
	for _i in 90:
		b.tick(DT)
		await _frames(1)
		if not b.is_on_floor():
			b_air += 1
			if b_air == 9:
				var vy_pre := b.velocity.y
				b.command(&"jump")
				b.tick(DT)
				await _frames(1)
				late_jumped = b.velocity.y > vy_pre + 1.0
				break
	_gate("P5-02A",
		coyote_jumped and no_double_jump and not late_jumped,
		"Coyote time (0.11 s) permits grace ledge jump without double-jump and expires cleanly",
		"coyote_vy=%.2f no_double=%s late_blocked=%s" % [coyote_vy, str(no_double_jump), str(not late_jumped)])

	# 2B. Jump input buffering (0.12 s): send jump 4 frames BEFORE touching down -> jumps immediately on land!
	var c := _make_actor(world, Vector3(-4.0, 0.75, 4.0), 0.0, 5203)
	var sent_buf := false
	var touched_floor := false
	var rebounded := false
	var rebound_vy := 0.0
	for _i in 80:
		c.tick(DT)
		await _frames(1)
		if not sent_buf and not c.is_on_floor() and c.global_position.y < 0.25 and c.velocity.y < -1.0:
			c.command(&"jump")
			sent_buf = true
		elif sent_buf and c.is_on_floor() and not touched_floor:
			touched_floor = true
		elif touched_floor:
			if c.velocity.y > 2.5:
				rebounded = true
				rebound_vy = c.velocity.y
				break
	_gate("P5-02B",
		sent_buf and touched_floor and rebounded,
		"Jump input buffer (0.12 s) triggers jump immediately upon touch-down",
		"sent=%s landed=%s rebound_vy=%.2f" % [str(sent_buf), str(touched_floor), rebound_vy])

	# 2C. Landing squash, landing_impact, damped landing_dip spring & velocity absorption
	var d := _make_actor(world, Vector3(-8.0, 2.2, 4.0), 0.0, 5204)
	var landed_impacts: Array[float] = []
	d.landed.connect(func(imp: float, _fs: float) -> void: landed_impacts.append(imp))
	d.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": false})
	var min_dip := 0.0
	var max_dip_overshoot := 0.0
	var dip_settled := false
	var frames_after_land := 0
	for _i in 120:
		d.tick(DT)
		await _frames(1)
		min_dip = minf(min_dip, d.landing_dip)
		max_dip_overshoot = maxf(max_dip_overshoot, d.landing_dip)
		if not landed_impacts.is_empty():
			frames_after_land += 1
			if frames_after_land >= 45 and absf(d.landing_dip) < 0.002:
				dip_settled = true
	_gate("P5-02C",
		not landed_impacts.is_empty() and landed_impacts[0] > 0.45 and min_dip < -0.025 and max_dip_overshoot < 0.005 and dip_settled,
		"Hard landing emits landing_impact and drives critically-damped landing_dip spring without overshoot",
		"impact=%.2f min_dip=%.4f overshoot=%.4f settled=%s" % [
			landed_impacts[0] if not landed_impacts.is_empty() else 0.0,
			min_dip, max_dip_overshoot, str(dip_settled)
		])

	world.queue_free()
	await _frames(2)


# ==============================================================================
# P5-03: Critically-damped angular spring turning & strafe banking
# ==============================================================================

func _test_turning_and_strafe_banking() -> void:
	print("\n=== P5-03: Critically-Damped Character Turning & Strafe Banking ===")
	var world := Node3D.new()
	root.add_child(world)
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	await _frames(2)

	var a := _make_actor(world, Vector3(0.0, 0.05, 0.0), 0.0, 5301)
	for _i in 8:
		a.tick(DT)
		await _frames(1)

	# 3A. Turn 90 degrees with critically-damped angular spring
	var target_yaw := PI * 0.5
	a.command(&"look", {"yaw": target_yaw, "pitch": 0.0, "rate": 10.0})
	var step_deltas: Array[float] = []
	var prev_y := a.rotation.y
	var peak_vel := 0.0
	var max_overshoot := 0.0
	for _i in 50:
		a.tick(DT)
		await _frames(1)
		var dy := angle_difference(prev_y, a.rotation.y)
		step_deltas.append(dy)
		prev_y = a.rotation.y
		peak_vel = maxf(peak_vel, absf(a.turn_velocity))
		var past := angle_difference(target_yaw, a.rotation.y)
		if past > 0.0:
			max_overshoot = maxf(max_overshoot, past)
	var final_err := absf(angle_difference(a.rotation.y, target_yaw))
	var smooth_profile := step_deltas[3] > step_deltas[0] * 1.1 and step_deltas[20] < step_deltas[4] * 0.5
	_gate("P5-03A",
		smooth_profile and peak_vel > 2.0 and max_overshoot < 0.01 and final_err < 0.01,
		"Critically-damped angular spring turns smoothly with momentum and zero overshoot",
		"d0=%.4f d3=%.4f d20=%.4f peak_v=%.2f over=%.4f err=%.4f" % [
			step_deltas[0], step_deltas[3], step_deltas[20], peak_vel, max_overshoot, final_err
		])

	# 3B. Strafe banking: non-zero opposite signs for left vs right strafe, decays cleanly to 0 at rest
	a.command(&"look", {"yaw": 0.0, "pitch": 0.0, "rate": 30.0})
	for _i in 15:
		a.tick(DT)
		await _frames(1)
	# Facing +Z: local +X is left, local -X is right.
	a.command(&"move", {"dir": Vector3(1.0, 0.0, 0.0), "sprint": false})
	for _i in 24:
		a.tick(DT)
		await _frames(1)
	var bank_left := a.move_bank_rad

	a.command(&"move", {"dir": Vector3(-1.0, 0.0, 0.0), "sprint": false})
	for _i in 30:
		a.tick(DT)
		await _frames(1)
	var bank_right := a.move_bank_rad

	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	for _i in 45:
		a.tick(DT)
		await _frames(1)
	var bank_rest := a.move_bank_rad

	_gate("P5-03B",
		absf(bank_left) > 0.04 and absf(bank_right) > 0.04 and (bank_left * bank_right) < 0.0 and absf(bank_rest) < 0.002,
		"Strafe banking angle deflects symmetrically L/R during strafe and decays smoothly to 0 at rest",
		"left=%.4f right=%.4f rest=%.5f" % [bank_left, bank_right, bank_rest])

	world.queue_free()
	await _frames(2)


# ==============================================================================
# P5-04: RigAnimator footstep events & 8 weapon-family upper-body stances
# ==============================================================================

func _test_animator_footsteps_and_stances() -> void:
	print("\n=== P5-04: RigAnimator Footsteps & 8 Weapon-Family Upper/Lower Split ===")
	var st := RigWorld.style(&"default")
	var fsm := ActionFSM.new(st)
	var anim := RigAnimator.new(st, fsm)
	anim.speed = 2.8
	anim.local_vel = Vector3(0.0, 0.0, 2.8)
	anim.on_floor = true

	var events: Array[int] = []
	var phases_right: Array[float] = []
	var phases_left: Array[float] = []
	var none_ticks := 0
	for _i in 120:
		anim.evaluate(DT)
		var ev := anim.consume_footstep_event()
		if ev == RigAnimator.FOOTSTEP_NONE:
			none_ticks += 1
		else:
			events.append(ev)
			if ev == RigAnimator.FOOTSTEP_RIGHT:
				phases_right.append(anim.get_gait_phase())
			elif ev == RigAnimator.FOOTSTEP_LEFT:
				phases_left.append(anim.get_gait_phase())
	var alternated := events.size() >= 6
	for i in range(1, events.size()):
		if events[i] == events[i - 1]:
			alternated = false
			break
	var synced_r := not phases_right.is_empty() and absf(phases_right[0] - PI * 0.5) < 0.45
	var synced_l := not phases_left.is_empty() and absf(phases_left[0] - PI * 1.5) < 0.45
	_gate("P5-04A",
		alternated and not phases_right.is_empty() and not phases_left.is_empty() and synced_r and synced_l and none_ticks > 90,
		"RigAnimator emits alternating left/right footstep events synced to gait phase",
		"events=%d R=%d L=%d pR=%.2f pL=%.2f" % [
			events.size(), phases_right.size(), phases_left.size(),
			phases_right[0] if not phases_right.is_empty() else -1.0,
			phases_left[0] if not phases_left.is_empty() else -1.0
		])

	# 4B. All 9 weapon-family stances: distinct upper-body poses + identical active lower-body gait!
	var stances := RigAnimator.WEAPON_STANCES
	var upper_sigs := {}
	var lower_ref: Dictionary = {}
	var lower_match_all := true
	var legs_moving := false

	for ws: StringName in stances:
		var a2 := RigAnimator.new(st, ActionFSM.new(st))
		a2.speed = 2.8
		a2.local_vel = Vector3(0.0, 0.0, 2.8)
		a2.on_floor = true
		a2.ready = true
		a2.set_weapon_stance(ws)
		var pose := {}
		# A side-on guard turns the hips only while standing; that turn moves to the torso as the gait
		# comes in (RigAnimator._stance), so let the gait settle fully before comparing the legs.
		for _f in 126:
			pose = a2.evaluate(DT)
		# Snapshot upper-body signature
		var uvec: Array[Vector3] = []
		for ub: StringName in UPPER_BONES:
			uvec.append(pose.get(ub, Vector3.ZERO) as Vector3)
		upper_sigs[ws] = uvec
		# Verify lower-body gait matches identically across all 8 stances and legs actively swing
		if lower_ref.is_empty():
			for lb: StringName in LOWER_BONES:
				lower_ref[lb] = pose.get(lb, Vector3.ZERO) as Vector3
			legs_moving = absf((pose.get(&"upper_leg_r", Vector3.ZERO) as Vector3).x) > deg_to_rad(10.0)
		else:
			for lb: StringName in LOWER_BONES:
				var diff := ((pose.get(lb, Vector3.ZERO) as Vector3) - (lower_ref[lb] as Vector3)).length()
				if diff > 0.0005:
					lower_match_all = false

	var distinct_pairs := 0
	var total_pairs := 0
	var min_pair_diff := 999.0
	for i in stances.size():
		for j in range(i + 1, stances.size()):
			total_pairs += 1
			var va: Array = upper_sigs[stances[i]]
			var vb: Array = upper_sigs[stances[j]]
			var dsum := 0.0
			for k in va.size():
				dsum += (va[k] as Vector3).distance_to(vb[k] as Vector3)
			min_pair_diff = minf(min_pair_diff, dsum)
			if dsum > 0.35: # > ~20 deg combined bone separation
				distinct_pairs += 1

	_gate("P5-04B",
		stances.size() == 9 and distinct_pairs == total_pairs and lower_match_all and legs_moving,
		"All 9 weapon-family stances produce pairwise distinct upper-body poses while preserving lower-body gait",
		"distinct=%d/%d min_sep=%.2f rad lower_split_ok=%s legs_moving=%s" % [
			distinct_pairs, total_pairs, min_pair_diff, str(lower_match_all), str(legs_moving)
		])


# ==============================================================================
# P5-05: the single-draw voxel rig (the retired Craft_* overlays must stay gone)
# ==============================================================================

func _test_rig_parts_pbr_craft() -> void:
	print("\n=== P5-05: Single-Draw Voxel Rig, No Craft Overlays, Voxel Armour Kits ===")
	var world := Node3D.new()
	root.add_child(world)
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(20.0, 1.0, 20.0))
	await _frames(2)

	var a := _make_actor(world, Vector3(0.0, 0.05, 0.0), 0.0, 5501)
	# The overhaul retired the smooth Craft_* overlays (VOXEL_GEAR_SPEC 3, G-1): a character is ONE baked
	# voxel mesh on ONE shared material at scale 1.0, and clothing and armour are voxels inside it. This gate
	# used to assert the overlays existed; it now asserts they cannot come back.
	# (RigParts' four no-op craft entry points were deleted in the feel pass; the name scan below is the gate.)
	var craft_meshes: Array[MeshInstance3D] = []
	var craft_named := 0
	var drawn := 0
	var stack: Array[Node] = [a.rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if String(n.name).begins_with(RigParts.CRAFT_PREFIX):
			craft_named += 1
		if n is MeshInstance3D and (n as MeshInstance3D).visible and (n as MeshInstance3D).mesh != null \
				and not (a.weapon != null and (n == a.weapon or a.weapon.is_ancestor_of(n))):
			drawn += 1      # every mesh of the body that can draw (held gear is its own draw)
		stack.append_array(n.get_children(true))   # the skin is an internal child of the rig
	var one_skin := a.rig.skins.size() == 1 and drawn == 1 \
		and (a.rig.skins[0] as MeshInstance3D).mesh.get_surface_count() == 1 \
		and (a.rig.skins[0] as MeshInstance3D).mesh.surface_get_material(0) == RigBake.material()
	var proxies_hidden := true
	for b: StringName in a.rig.meshes:
		if (a.rig.meshes[b] as MeshInstance3D).visible:
			proxies_hidden = false

	# The dressed hero: every armour kit builds on the same 15 bones and adds voxels to the body.
	var plain_tris := RigBake.triangle_count((a.rig.skins[0] as MeshInstance3D).mesh)
	var kits_ok := true
	var kit_tris := {}
	for kit: String in GearLayers.KITS:
		var hero := VoxelRig.new()
		world.add_child(hero)
		hero.build(GearLayers.hero_desc(kit), null, null)
		var tris := RigBake.triangle_count((hero.skins[0] as MeshInstance3D).mesh) if hero.skins.size() == 1 else 0
		kit_tris[kit] = tris
		if hero.skins.size() != 1 or hero.bones.size() != 15 or tris <= plain_tris or hero.scale != Vector3.ONE:
			kits_ok = false
		world.remove_child(hero)
		hero.free()

	# Attach PlayerController: the upper body moves to FP_HIDE_LAYER as a second skin (still no overlays)
	var pc := PlayerController.new()
	pc.hosted = true
	world.add_child(pc)
	pc.attach(a, null, 0)
	var head_craft_hidden := a.rig.skins.size() == 2
	var layers_seen := {}
	for sk: MeshInstance3D in a.rig.skins:
		layers_seen[sk.layers] = true
	head_craft_hidden = head_craft_hidden and layers_seen.has(PlayerController.FP_HIDE_LAYER)

	_gate("P5-05A",
		craft_meshes.is_empty() and craft_named == 0 and one_skin and proxies_hidden and kits_ok
		and a.rig.scale == Vector3.ONE
		and a.rig.bones.size() == 15 and a.rig.meshes.size() == 15 and head_craft_hidden,
		"Rig is one baked voxel mesh on the shared rig material at scale 1.0: no Craft_* overlays, armour kits are voxels, 1st-person layer hygiene",
		"craft=%d craft_named=%d skins_drawn=%d bones=%d meshes=%d kits=%s (plain %d tris) fp_hidden=%s" % [
			craft_meshes.size(), craft_named, drawn, a.rig.bones.size(), a.rig.meshes.size(), kit_tris, plain_tris, str(head_craft_hidden)
		])

	world.queue_free()
	await _frames(2)


# ==============================================================================
# P5-06: PlayerController FP FOV/tilt/sway/ViewModel-inertia, TP spring & Motion Reduction
# ==============================================================================

func _test_player_controller_camera_feel() -> void:
	print("\n=== P5-06: PlayerController FP/TP Feel, ViewModel Inertia & Motion Reduction ===")
	var world := Node3D.new()
	root.add_child(world)
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(80.0, 1.0, 80.0))
	# Wall at z = 1.15 behind player spawned at z = 0 looking toward -Z (back is +Z)
	var wall := _make_box_body(world, Vector3(0.0, 1.5, 1.35), Vector3(6.0, 4.0, 0.5))
	await _frames(2)

	var host := ActorHost.new()
	host.paused = true
	world.add_child(host)
	var a := _make_actor(world, Vector3(0.0, 0.05, 0.0), PI, 5601)
	var s0 := host.join_player(a, 0)
	var ps := ClientPrefsStore.new(true)
	var ib := InputBinder.new(true)
	ps.set_pref(s0, "camera.head_bob", 0.85)
	ps.set_pref(s0, "accessibility.motion_reduction", false)
	ib.register_defaults_to_input_map()
	var pc := host.add_controller(a, s0, true, {"prefs_store": ps, "input_binder": ib})
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	pc.apply_client_prefs(false)

	for _i in 10:
		host.step(DT)
		await _frames(1)

	# 6A. 1st-person ViewModel.add_look_impulse wiring via mouse motion
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(36.0, -18.0)
	pc._unhandled_input(mm)
	pc.vm.update(pc.cam, DT)
	pc.vm.update(pc.cam, DT)
	var sway_after_look := pc.vm.sway_offset.length() + pc.vm.sway_rot.length()
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	for _i in 40:
		pc.vm.update(pc.cam, DT)
	var sway_decayed := pc.vm.sway_offset.length() + pc.vm.sway_rot.length()
	_gate("P5-06A",
		sway_after_look > 0.008 and sway_decayed < sway_after_look * 0.25,
		"1st-person mouse look feeds ViewModel.add_look_impulse inertia lag and springs back",
		"peak=%.4f decayed=%.5f" % [sway_after_look, sway_decayed])

	# 6B. 1st-person sprint FOV breathe (+4 deg) + footstep-coupled figure-8 sway
	var base_fov := pc.fov_deg
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var peak_fov := base_fov
	var max_bob_x := 0.0
	var max_bob_y := 0.0
	for _i in 55:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
		peak_fov = maxf(peak_fov, pc.cam.fov)
		max_bob_x = maxf(max_bob_x, absf(pc.head_bob_offset.x))
		max_bob_y = maxf(max_bob_y, absf(pc.head_bob_offset.y))
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	for _i in 55:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
	var settled_fov := pc.cam.fov
	_gate("P5-06B",
		peak_fov > base_fov + 2.8 and peak_fov <= base_fov + 4.2 and absf(settled_fov - base_fov) < 0.25
		and max_bob_x > 0.006 and max_bob_y > 0.008 and pc.last_footstep_seen > 0,
		"1st-person sprint FOV breathes +4 deg smoothly and figure-8 camera sway couples to footsteps",
		"base=%.1f peak=%.2f settled=%.2f bob=(%.4f,%.4f) steps=%d" % [
			base_fov, peak_fov, settled_fov, max_bob_x, max_bob_y, pc.last_footstep_seen
		])

	# 6C. 1st-person strafe camera roll tilt (±1.5 deg damped, symmetric L/R)
	Input.action_press(&"move_right")
	for _i in 24:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
	var roll_right := pc.cam_roll_rad
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	for _i in 32:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
	var roll_left := pc.cam_roll_rad
	Input.action_release(&"move_left")
	for _i in 45:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
	var roll_rest := pc.cam_roll_rad
	var max_lim := deg_to_rad(PlayerController.STRAFE_TILT_MAX_DEG) + 0.002
	_gate("P5-06C",
		absf(roll_right) > 0.008 and absf(roll_left) > 0.008 and (roll_right * roll_left) < 0.0
		and absf(roll_right) <= max_lim and absf(roll_left) <= max_lim and absf(roll_rest) < 0.001,
		"1st-person strafe roll tilts symmetrically within +-1.5 deg and decays to 0 at rest",
		"R=%.2f deg L=%.2f deg rest=%.4f deg" % [rad_to_deg(roll_right), rad_to_deg(roll_left), rad_to_deg(roll_rest)])

	# 6D. Motion Reduction accessibility gate zeroes sway, tilt, landing dip, FOV breathe & VM sway
	ps.set_pref(s0, "accessibility.motion_reduction", true)
	pc.apply_client_prefs(false)
	Input.action_press(&"move_forward")
	Input.action_press(&"move_right")
	Input.action_press(&"sprint")
	var red_bob := 0.0
	var red_roll := 0.0
	var red_fov_off := 0.0
	var red_dip := 0.0
	for _i in 35:
		host.step(DT)
		pc.update_camera(DT)
		await _frames(1)
		red_bob = maxf(red_bob, pc.head_bob_offset.length())
		red_roll = maxf(red_roll, absf(pc.cam_roll_rad))
		red_fov_off = maxf(red_fov_off, absf(pc.current_fov_offset))
		red_dip = maxf(red_dip, absf(pc.landing_dip_offset))
	Input.action_release(&"sprint")
	Input.action_release(&"move_right")
	Input.action_release(&"move_forward")
	_gate("P5-06D",
		is_zero_approx(red_bob) and is_zero_approx(red_roll) and is_zero_approx(red_fov_off)
		and is_zero_approx(red_dip) and not pc.vm.look_sway_enabled,
		"Motion Reduction cleanly zeroes sway, strafe tilt, landing dip, FOV breathe & VM look sway",
		"bob=%.5f roll=%.5f fov_off=%.5f dip=%.5f vm_sway=%s" % [
			red_bob, red_roll, red_fov_off, red_dip, str(pc.vm.look_sway_enabled)
		])

	# 6E. 3rd-person anti-popping collision pull-in & smooth spring recovery
	ps.set_pref(s0, "accessibility.motion_reduction", false)
	pc.apply_client_prefs(false)
	a.global_position = Vector3(0.0, 0.05, 0.0)
	a.velocity = Vector3.ZERO
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	pc.set_view(&"tp")
	await _frames(2)
	pc.update_camera(DT)
	var pulled_dist := pc.cam_hit_distance

	# Remove wall behind the camera -> camera MUST recover smoothly across frames (not pop in 1 frame!)
	wall.queue_free()
	await _frames(3)
	var rec_dists: Array[float] = []
	# The new spring arm holds for PlayerController.TP_RECOVER_DELAY (0.25 s) once the way is clear, then
	# eases out at 4 m/s, so a pillar passing behind the hero does not pump the boom. 100 frames cover it.
	for _i in 100:
		pc.update_camera(DT)
		rec_dists.append(pc.cam_hit_distance)
	var rec_monotonic := true
	for i in range(1, rec_dists.size()):
		if rec_dists[i] < rec_dists[i - 1] - 0.001:
			rec_monotonic = false
			break
	var no_pop := rec_dists[0] < pc.tp_distance - 0.5 and rec_dists[5] < rec_dists[0] + 0.05 and rec_dists[40] > rec_dists[0] + 0.15
	var reached_full := absf(rec_dists[-1] - pc.tp_distance) < 0.08
	_gate("P5-06E",
		pulled_dist < pc.tp_distance * 0.65 and rec_monotonic and no_pop and reached_full,
		"3rd-person camera pulls in immediately on wall contact and recovers smoothly without popping",
		"pulled=%.2f f0=%.2f f5=%.2f f40=%.2f f99=%.2f target=%.2f" % [
			pulled_dist, rec_dists[0], rec_dists[5], rec_dists[40], rec_dists[-1], pc.tp_distance
		])

	_release_all()
	world.queue_free()
	await _frames(2)


# ==============================================================================
# P5-07: Deterministic SHA-256 Digest
# ==============================================================================

func _run_deterministic_digest() -> String:
	var world := Node3D.new()
	root.add_child(world)
	_make_box_body(world, Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))
	await _frames(2)

	var a := _make_actor(world, Vector3(0.0, 0.05, 0.0), 0.0, 5701)
	var samples := []
	for f in 90:
		match f:
			5:
				a.command(&"move", {"dir": Vector3(0.0, 0.0, 1.0), "sprint": true})
				a.command(&"look", {"yaw": 0.45, "pitch": -0.1, "rate": 10.0})
			30:
				a.command(&"jump")
			50:
				a.command(&"move", {"dir": Vector3(1.0, 0.0, 0.0), "sprint": false})
				a.set_weapon_stance(&"bow_draw")
			72:
				a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
		a.tick(DT)
		await _frames(1)
		if f % 10 == 0 or f == 89:
			samples.append({
				"f": f,
				"h": a.state_hash(),
				"sr": int(round(a.sprint_blend * 10000.0)),
				"bk": int(round(a.move_bank_rad * 10000.0)),
				"ld": int(round(a.landing_dip * 10000.0)),
				"gp": int(round(a.anim.get_gait_phase() * 10000.0)),
				"fs": a.anim.footstep_seq,
			})

	world.queue_free()
	await _frames(2)
	return RealmRng.hash_variant({"samples": samples})
