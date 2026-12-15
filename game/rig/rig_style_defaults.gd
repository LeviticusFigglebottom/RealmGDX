class_name RigStyleDefaults
extends RefCounted
## The authored numbers behind res://rig/styles/*.tres. rig/tools/make_styles.gd saves them; the game loads
## the .tres (so a style can be edited as data without touching code). make(&"default") / make(&"brute").
## Attack clip timings (windup / active / recover per family and direction) come from
## data/combat/movesets.json through CombatData, so the clips, the FSM and the design data agree.
## Pose conventions: see RigStyle. Attack poses only touch the upper body (torso, head, arms); the legs
## keep walking underneath.

const FAMILIES := [&"blade", &"heavy"]
const DIRS := [&"right", &"left", &"overhead", &"thrust"]


static func make(kind: StringName) -> RigStyle:
	var s := _default()
	if kind == &"brute":
		_brutify(s)
	s.style_name = kind
	return s


static func _v(x: float, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func _default() -> RigStyle:
	var s := RigStyle.new()
	s.gait = {
		walk_speed = 1.7, run_speed = 4.6,          # m/s the cycles are authored for (blend points)
		walk_stride = 0.95, run_stride = 1.7,       # metres per full cycle (two steps)
		crouch_stride = 0.6,
		leg_swing = 30.0, knee = 45.0, arm_swing = 24.0, elbow = -18.0, bob = 0.7,
		run_leg_swing = 50.0, run_knee = 85.0, run_arm_swing = 42.0, run_elbow = -75.0, run_lean = 14.0, run_bob = 1.3,
		hip_roll = 4.0, hip_yaw = 7.0, torso_twist = 6.0,
		turn_step = 0.22,                           # metres of "stepping" per radian turned on the spot
	}
	s.tuning = {
		breath_rate = 1.6, breath_amp = 1.6,
		land_time = 0.3, land_min_speed = 2.0,
		hit_amp = 24.0, hit_decay = 7.0,
		heavy_windup = 1.8, heavy_active = 1.15, heavy_recover = 1.35, heavy_wind_extra = 1.15,
		fp_arm_raise = -14.0, fp_forearm = -12.0,
		aim_torso = 0.35, aim_head = 0.65,
		death_fall = 1.0, limp_lag = 10.0,
	}
	var p := {}
	# ---------- full body ----------
	p[&"crouch"] = {hips_offset = _v(0, -4.1, -0.9), torso = _v(25), head = _v(-20),
		upper_leg_r = _v(-95, 0, -5), lower_leg_r = _v(140), foot_r = _v(-45),
		upper_leg_l = _v(-95, 0, 5), lower_leg_l = _v(140), foot_l = _v(-45),
		upper_arm_r = _v(-25, 0, -6), lower_arm_r = _v(-30), upper_arm_l = _v(-25, 0, 6), lower_arm_l = _v(-30)}
	p[&"sit"] = {hips_offset = _v(0, -3.0, -3.0), torso = _v(6), head = _v(-4),
		upper_leg_r = _v(-90, 0, -3), lower_leg_r = _v(90), upper_leg_l = _v(-90, 0, 3), lower_leg_l = _v(90),
		upper_arm_r = _v(-25, 0, -4), lower_arm_r = _v(-45), upper_arm_l = _v(-25, 0, 4), lower_arm_l = _v(-45)}
	p[&"sit_ground"] = {hips_offset = _v(0, -6.6, -5.2), torso = _v(-8), head = _v(6),
		upper_leg_r = _v(-82, 0, -8), lower_leg_r = _v(12), foot_r = _v(-10),
		upper_leg_l = _v(-82, 0, 8), lower_leg_l = _v(12), foot_l = _v(-10),
		upper_arm_r = _v(20, 0, -18), lower_arm_r = _v(-10), upper_arm_l = _v(20, 0, 18), lower_arm_l = _v(-10)}
	p[&"jump"] = {torso = _v(6), upper_leg_r = _v(-45), lower_leg_r = _v(70), foot_r = _v(-15),
		upper_leg_l = _v(-20), lower_leg_l = _v(45), foot_l = _v(-10),
		upper_arm_r = _v(-55, 0, -22), lower_arm_r = _v(-30), upper_arm_l = _v(-55, 0, 22), lower_arm_l = _v(-30)}
	p[&"fall"] = {torso = _v(-6), head = _v(6), upper_leg_r = _v(-25, 0, -6), lower_leg_r = _v(30),
		upper_leg_l = _v(-8, 0, 6), lower_leg_l = _v(18),
		upper_arm_r = _v(-35, 0, -48), lower_arm_r = _v(-20), upper_arm_l = _v(-35, 0, 48), lower_arm_l = _v(-20)}
	p[&"land"] = {hips_offset = _v(0, -2.6, -0.6), torso = _v(18), head = _v(-12),
		upper_leg_r = _v(-62, 0, -5), lower_leg_r = _v(95), foot_r = _v(-33),
		upper_leg_l = _v(-62, 0, 5), lower_leg_l = _v(95), foot_l = _v(-33),
		upper_arm_r = _v(-20, 0, -25), upper_arm_l = _v(-20, 0, 25)}
	p[&"dodge"] = {hips_offset = _v(0, -2.6, 0), torso = _v(20), head = _v(-12),
		upper_leg_r = _v(-55, 0, -8), lower_leg_r = _v(85), foot_r = _v(-30),
		upper_leg_l = _v(-30, 0, 8), lower_leg_l = _v(60), foot_l = _v(-30),
		upper_arm_r = _v(-40, 0, -25), lower_arm_r = _v(-30), upper_arm_l = _v(-40, 0, 25), lower_arm_l = _v(-30)}
	p[&"stagger_a"] = {hips_offset = _v(0, -0.6, -1.5), torso = _v(-24, 10, 8), head = _v(-18, -8, 0),
		upper_arm_r = _v(-45, 0, -55), lower_arm_r = _v(-20), upper_arm_l = _v(-30, 0, 55), lower_arm_l = _v(-25),
		upper_leg_r = _v(-28), lower_leg_r = _v(22), upper_leg_l = _v(15), lower_leg_l = _v(32), foot_l = _v(-12)}
	p[&"stagger_b"] = {hips_offset = _v(0, -1.6, -0.5), torso = _v(12, -6, -5), head = _v(10),
		upper_arm_r = _v(-25, 0, -28), lower_arm_r = _v(-25), upper_arm_l = _v(-25, 0, 28), lower_arm_l = _v(-25),
		upper_leg_r = _v(-40), lower_leg_r = _v(60), foot_r = _v(-20), upper_leg_l = _v(-15), lower_leg_l = _v(35), foot_l = _v(-20)}
	p[&"death_a"] = {hips_offset = _v(0, -1.5, 0), torso = _v(28, 0, 12), head = _v(32, 18),
		upper_arm_r = _v(18, 0, -18), lower_arm_r = _v(-12), upper_arm_l = _v(10, 0, 22), lower_arm_l = _v(-15),
		upper_leg_r = _v(-35), lower_leg_r = _v(55), foot_r = _v(-20), upper_leg_l = _v(-20), lower_leg_l = _v(35)}
	p[&"dead"] = {torso = _v(8), head = _v(22, 35, 0),
		upper_arm_r = _v(-15, 0, -72), lower_arm_r = _v(-25), upper_arm_l = _v(-5, 0, 64), lower_arm_l = _v(-10),
		upper_leg_r = _v(-6, 0, -10), lower_leg_r = _v(8), upper_leg_l = _v(-12, 0, 12), lower_leg_l = _v(18)}
	# ---------- blade (one-handed, right hand; the left hand guards) ----------
	var L_GUARD := {upper_arm_l = _v(-12, 0, 10), lower_arm_l = _v(-35)}
	p[&"blade_ready"] = _with(L_GUARD, {torso = _v(0, -8), head = _v(0, 8),
		upper_arm_r = _v(-30, 0, -8), lower_arm_r = _v(-60), hand_r = _v(15)})
	# 1st person: the same guard brought in toward the middle of the view (short Barony arms hang outside it).
	p[&"blade_ready_fp"] = _with(L_GUARD, {torso = _v(0, -4), upper_arm_r = _v(-50, 30, -5), lower_arm_r = _v(-40), hand_r = _v(68, 0, 12)})
	p[&"blade_carry"] = _with(L_GUARD, {upper_arm_r = _v(-8, 0, -6), lower_arm_r = _v(-25), hand_r = _v(70)})
	p[&"blade_block"] = {torso = _v(0, 10), head = _v(0, -10),
		upper_arm_r = _v(-70, 35, -5), lower_arm_r = _v(-45), hand_r = _v(25, 75),
		upper_arm_l = _v(-20, 0, 12), lower_arm_l = _v(-50)}
	# Cuts from the side are aimed at the chest and arms (GAME_PLAN §4.6 zones): the arm stays below the
	# horizontal and the chest bows into the cut, so the edge crosses the target at ~0.8-1.0 m.
	p[&"blade_right_wind"] = {torso = _v(4, -40), head = _v(0, 30),
		upper_arm_r = _v(-68, -50, -10), lower_arm_r = _v(-25), hand_r = _v(88),
		upper_arm_l = _v(-35, 0, 25), lower_arm_l = _v(-40)}
	p[&"blade_right_mid"] = _with(L_GUARD, {torso = _v(6), head = _v(-6), upper_arm_r = _v(-79, 5), lower_arm_r = _v(-8), hand_r = _v(90)})
	p[&"blade_right_end"] = {torso = _v(0, 38), head = _v(0, -28),
		upper_arm_r = _v(-75, 65), lower_arm_r = _v(-25), hand_r = _v(80),
		upper_arm_l = _v(-10, 0, 10), lower_arm_l = _v(-20)}
	p[&"blade_left_wind"] = {torso = _v(4, 38), head = _v(0, -28),
		upper_arm_r = _v(-66, 75, -5), lower_arm_r = _v(-50), hand_r = _v(92),
		upper_arm_l = _v(-10, 0, 10), lower_arm_l = _v(-20)}
	p[&"blade_left_mid"] = _with(L_GUARD, {torso = _v(12), head = _v(-10), upper_arm_r = _v(-68), lower_arm_r = _v(-8), hand_r = _v(92)})
	p[&"blade_left_end"] = {torso = _v(0, -35), head = _v(0, 25),
		upper_arm_r = _v(-80, -55, -10), lower_arm_r = _v(-15), hand_r = _v(80),
		upper_arm_l = _v(-35, 0, 25), lower_arm_l = _v(-40)}
	p[&"blade_overhead_wind"] = {torso = _v(-12, -10), head = _v(10, 10),
		upper_arm_r = _v(-165, 10, -12), lower_arm_r = _v(-35), hand_r = _v(35),
		upper_arm_l = _v(-60, 0, 15), lower_arm_l = _v(-40)}
	p[&"blade_overhead_mid"] = _with(L_GUARD, {torso = _v(0, 10), upper_arm_r = _v(-105, 22, -5), lower_arm_r = _v(-5), hand_r = _v(95)})
	p[&"blade_overhead_end"] = _with(L_GUARD, {torso = _v(22, 12), head = _v(-15, -10),
		upper_arm_r = _v(-40, 20, -5), hand_r = _v(45)})
	p[&"blade_thrust_wind"] = _with(L_GUARD, {torso = _v(0, -30), head = _v(0, 25),
		upper_arm_r = _v(15, 25, -10), lower_arm_r = _v(-100), hand_r = _v(95)})
	# The thrust drives at the middle of the chest: the arm swings in across the body to the centre line.
	p[&"blade_thrust_mid"] = _with(L_GUARD, {torso = _v(5, 5), upper_arm_r = _v(-55, 32, -5), lower_arm_r = _v(-45), hand_r = _v(100)})
	p[&"blade_thrust_end"] = _with(L_GUARD, {torso = _v(12, 15), head = _v(-8, -12),
		upper_arm_r = _v(-80, 30), hand_r = _v(88)})
	p[&"blade_shove_wind"] = {torso = _v(0, 18), head = _v(0, -15),
		upper_arm_r = _v(-25, 0, -10), lower_arm_r = _v(-55), hand_r = _v(15),
		upper_arm_l = _v(-30, 0, 10), lower_arm_l = _v(-100)}
	p[&"blade_shove_hit"] = {torso = _v(8, -12), head = _v(0, 10),
		upper_arm_r = _v(-25, 0, -10), lower_arm_r = _v(-55), hand_r = _v(15),
		upper_arm_l = _v(-88, -12), lower_arm_l = _v(-5), hand_l = _v(-20)}
	# ---------- heavy (two-handed: right hand low on the haft, the left reaches up it by IK) ----------
	p[&"heavy_ready"] = {torso = _v(0, -15), head = _v(0, 15),
		upper_arm_r = _v(-35, 40, -5), lower_arm_r = _v(-55), hand_r = _v(5, 40)}
	p[&"heavy_ready_fp"] = {torso = _v(0, -8), upper_arm_r = _v(-50, 42, -5), lower_arm_r = _v(-45), hand_r = _v(35, 40)}
	p[&"heavy_carry"] = {upper_arm_r = _v(-10, 0, -6), lower_arm_r = _v(-35), hand_r = _v(30)}
	p[&"heavy_block"] = {torso = _v(0, 10), head = _v(0, -10),
		upper_arm_r = _v(-55, 30, -10), lower_arm_r = _v(-50), hand_r = _v(0, 90)}
	p[&"heavy_right_wind"] = {torso = _v(4, -55), head = _v(0, 40),
		upper_arm_r = _v(-64, -55, -10), lower_arm_r = _v(-30), hand_r = _v(80)}
	p[&"heavy_right_mid"] = {torso = _v(8), head = _v(-8), upper_arm_r = _v(-70, 25), lower_arm_r = _v(-10), hand_r = _v(86)}
	p[&"heavy_right_end"] = {torso = _v(0, 50), head = _v(0, -38),
		upper_arm_r = _v(-70, 60), lower_arm_r = _v(-25), hand_r = _v(80)}
	p[&"heavy_left_wind"] = {torso = _v(4, 50), head = _v(0, -38),
		upper_arm_r = _v(-60, 70, -5), lower_arm_r = _v(-45), hand_r = _v(92)}
	p[&"heavy_left_mid"] = {torso = _v(14), head = _v(-12), upper_arm_r = _v(-62, 25), lower_arm_r = _v(-10), hand_r = _v(92)}
	p[&"heavy_left_end"] = {torso = _v(0, -50), head = _v(0, 38),
		upper_arm_r = _v(-75, -55, -10), lower_arm_r = _v(-20), hand_r = _v(80)}
	p[&"heavy_overhead_wind"] = {torso = _v(-18, -5), head = _v(15),
		upper_arm_r = _v(-170, 20, -8), lower_arm_r = _v(-30), hand_r = _v(25)}
	p[&"heavy_overhead_mid"] = {torso = _v(5, 10), upper_arm_r = _v(-110, 25, -5), lower_arm_r = _v(-5), hand_r = _v(100)}
	p[&"heavy_overhead_end"] = {hips_offset = _v(0, -2, 1), torso = _v(32, 10), head = _v(-25),
		upper_arm_r = _v(-35, 25, -5), hand_r = _v(15)}
	p[&"heavy_thrust_wind"] = {torso = _v(0, -25), head = _v(0, 20),
		upper_arm_r = _v(15, 30, -10), lower_arm_r = _v(-100), hand_r = _v(95)}
	p[&"heavy_thrust_mid"] = {torso = _v(6), upper_arm_r = _v(-52, 38), lower_arm_r = _v(-40), hand_r = _v(100)}
	p[&"heavy_thrust_end"] = {torso = _v(10, 10), head = _v(-6, -10),
		upper_arm_r = _v(-88, 22), lower_arm_r = _v(-5), hand_r = _v(92)}
	p[&"heavy_shove_wind"] = {torso = _v(0, 8), upper_arm_r = _v(-30, 20, -5), lower_arm_r = _v(-90), hand_r = _v(0, 90)}
	p[&"heavy_shove_hit"] = {torso = _v(10), upper_arm_r = _v(-80, 20), lower_arm_r = _v(-10), hand_r = _v(0, 90)}

	# Stance overlays (COMBAT §5, readable silhouettes): additive on top of the family's ready pose.
	# Guard = weapon high and forward, Press = leaning in with the weapon cocked, Flow = side-on, weapon low.
	p[&"stance_guard"] = {torso = _v(-4, 0), head = _v(4), upper_arm_r = _v(-16, 6), lower_arm_r = _v(-14), upper_arm_l = _v(-14, 0, 4), lower_arm_l = _v(-20)}
	p[&"stance_press"] = {hips_offset = _v(0, -0.6, 0.8), torso = _v(14, 6), head = _v(-12), upper_arm_r = _v(10, -10), lower_arm_r = _v(-12),
		upper_leg_r = _v(-12), lower_leg_r = _v(14), upper_leg_l = _v(8), lower_leg_l = _v(6)}
	p[&"stance_flow"] = {hips_offset = _v(0, -0.4, 0), torso = _v(4, -16), head = _v(0, 12), upper_arm_r = _v(18, 0, -6), lower_arm_r = _v(8),
		upper_leg_r = _v(-6, 0, -4), lower_leg_r = _v(10), upper_leg_l = _v(-6, 0, 4), lower_leg_l = _v(10)}
	# Yield: kneel, weapon lowered, hand raised.
	p[&"yield"] = {hips_offset = _v(0, -5.0, -1.0), torso = _v(18), head = _v(10),
		upper_leg_r = _v(-90, 0, -4), lower_leg_r = _v(90), foot_r = _v(0),
		upper_leg_l = _v(-20, 0, 4), lower_leg_l = _v(120), foot_l = _v(-30),
		upper_arm_r = _v(10, 0, -10), lower_arm_r = _v(-10), upper_arm_l = _v(-120, 0, 10), lower_arm_l = _v(-30)}
	# The swing keys are authored as fist targets (RigStances) and solved here; they replace the Euler guesses
	# above, which clipped (VOXEL_GEAR_SPEC 5.6).
	if not VoxelRig.legacy_gear:
		p.merge(RigStances.attack_poses(), true)
	s.poses = p

	var c := {}
	# Attacks: [0 ready] -> [windup: wind] -> [mid] -> [active end: end] -> [length: ready], timed from data.
	for f: StringName in FAMILIES:
		for d: StringName in DIRS:
			var w3 := CombatData.timing(f, d)
			var tm: Array = [w3[0], w3[0], w3[0] + w3[1], w3[0] + w3[1] + w3[2]]
			var pre := "%s_%s_" % [f, d]
			c[StringName("%s_%s" % [f, d])] = {mask = &"upper", loop = false, windup = tm[0], active = [tm[1], tm[2]], length = tm[3],
				keys = [[0.0, StringName("%s_ready" % f)], [tm[0], StringName(pre + "wind")],
					[(tm[1] + tm[2]) * 0.5, StringName(pre + "mid")], [tm[2], StringName(pre + "end")],
					[tm[3], StringName("%s_ready" % f)]]}
		c[StringName("%s_shove" % f)] = {mask = &"upper", loop = false, windup = 0.16, active = [0.18, 0.3], length = 0.55,
			keys = [[0.0, StringName("%s_ready" % f)], [0.16, StringName("%s_shove_wind" % f)],
				[0.28, StringName("%s_shove_hit" % f)], [0.55, StringName("%s_ready" % f)]]}
	c[&"stagger"] = {mask = &"full", loop = false, length = 0.85, fade = 0.12,
		keys = [[0.0, &"stagger_a"], [0.3, &"stagger_a"], [0.55, &"stagger_b"], [0.85, &"stagger_b"]]}
	c[&"dodge"] = {mask = &"full", loop = false, length = 0.42, fade = 0.08,
		keys = [[0.0, &"dodge"], [0.42, &"dodge"]]}
	c[&"death"] = {mask = &"full", loop = false, length = 0.9, fade = 0.06,
		keys = [[0.0, &"death_a"], [0.45, &"death_a"], [0.9, &"dead"]]}
	s.clips = c
	return s


static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r


## A heavier, swaggering style from the same data: wider, slower, bigger windups, a forward hunch.
static func _brutify(s: RigStyle) -> void:
	for k: StringName in [&"leg_swing", &"arm_swing", &"hip_roll", &"hip_yaw", &"bob", &"run_bob"]:
		s.gait[k] = float(s.gait[k]) * 1.35
	s.gait.walk_stride = 1.1
	s.gait.run_lean = 20.0
	s.tuning.heavy_windup = 2.0
	s.tuning.hit_amp = 16.0
	for name: StringName in s.poses:
		var p: Dictionary = s.poses[name]
		if String(name).ends_with("_wind"):
			for b in p:
				if b != &"hips_offset" and not b in RigAnimator.ARMS:
					p[b] = (p[b] as Vector3) * 1.12
		if name in [&"blade_ready", &"heavy_ready", &"blade_carry", &"heavy_carry"]:
			p[&"torso"] = (p.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(10, 0, 0)
			p[&"head"] = (p.get(&"head", Vector3.ZERO) as Vector3) + Vector3(-8, 0, 0)
	for name: StringName in s.clips:
		var c: Dictionary = s.clips[name]
		var k := 1.12
		for key: Array in c.keys:
			key[0] = float(key[0]) * k
		c.length = float(c.length) * k
		if c.has("windup"):
			c.windup = float(c.windup) * k
			c.active = [float(c.active[0]) * k, float(c.active[1]) * k]
