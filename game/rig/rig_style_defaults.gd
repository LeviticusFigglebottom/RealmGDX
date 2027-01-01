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
const LIKE := {&"slant": &"right", &"under": &"overhead", &"low": &"right"}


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
		walk_stride = 1.38, run_stride = 2.45,      # metres per full cycle (two steps)
		crouch_stride = 0.9,
		leg_swing = 25.5, knee = 42.0, arm_swing = 24.0, elbow = -18.0, bob = 0.7,
		run_leg_swing = 43.0, run_knee = 82.0, run_arm_swing = 42.0, run_elbow = -75.0, run_lean = 14.0, run_bob = 1.3,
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
	# Riding (combat-anim round two; RigAnimator._ride_pose). Astride: the thighs spread round her barrel and
	# forward and down, the knees below the hips (the lead, 12-17: a long leg, not a jockey's), the shins hugging her
	# sides and the heels under the hips, down in the stirrups; seated deep and upright.
	# The arms come from RigStances.RIDE (rein fists at the pommel), not from here.
	p[&"ride"] = {hips_offset = _v(0, 2.0, -0.4), hips = _v(-4), torso = _v(6), head = _v(-6),
		upper_leg_r = _v(-58, -4, -30), lower_leg_r = _v(84, 0, -18), foot_r = _v(-30, 0, 0),
		upper_leg_l = _v(-58, 4, 30), lower_leg_l = _v(84, 0, 18), foot_l = _v(-30, 0, 0)}
	# The rise of the posting trot: up out of the saddle and forward over the knee on every other beat.
	p[&"ride_post"] = {hips_offset = _v(0, 4.6, 1.0), hips = _v(8), torso = _v(16), head = _v(-14),
		upper_leg_r = _v(-67, 17, -53), lower_leg_r = _v(105, 0, -4), foot_r = _v(-46, 0, 0),
		upper_leg_l = _v(-67, -17, 53), lower_leg_l = _v(105, 0, 4), foot_l = _v(-46, 0, 0)}
	# The gallop's forward seat (two-point): seat off the saddle, the trunk folded low over her withers, the
	# stirrups short (knees well bent), the head up looking between her ears.
	p[&"ride_gallop"] = {hips_offset = _v(0, 4.0, 1.6), hips = _v(14), torso = _v(34), head = _v(-34),
		upper_leg_r = _v(-64, -30, -13), lower_leg_r = _v(95, 0, -25), foot_r = _v(-53, 0, 0),
		upper_leg_l = _v(-64, 30, 13), lower_leg_l = _v(95, 0, 25), foot_l = _v(-53, 0, 0)}
	# Mounting from her left side (mirrored from the right): the left foot up into the stirrup, both hands to the
	# pommel, leaning in; then standing in the stirrup with the right leg swung high over her croup.
	p[&"mount_a"] = {torso = _v(18, -16, 10), head = _v(-14, 12, 0),
		upper_leg_l = _v(-88, -6, -6), lower_leg_l = _v(104), foot_l = _v(-20),
		upper_leg_r = _v(6, 0, -4), lower_leg_r = _v(14), foot_r = _v(-12),
		upper_arm_r = _v(-120, 0, -8), lower_arm_r = _v(-22), upper_arm_l = _v(-115, 0, -22), lower_arm_l = _v(-26)}
	p[&"mount_b"] = {hips = _v(10), torso = _v(30, -10, 8), head = _v(-26, 8, 0),
		upper_leg_l = _v(-40, -6, -4), lower_leg_l = _v(70), foot_l = _v(-30),
		upper_leg_r = _v(46, 0, -62), lower_leg_r = _v(36), foot_r = _v(10),
		upper_arm_r = _v(-70, 0, -6), lower_arm_r = _v(-40), upper_arm_l = _v(-76, 0, -16), lower_arm_l = _v(-40)}
	# Stepping down on her left: the right leg back over, weight on the left stirrup, then the right foot reaching
	# for the ground with the hands still on the saddle.
	p[&"dismount_b"] = {hips = _v(-4), torso = _v(14, -14, 6), head = _v(-8, 10, 0),
		upper_leg_r = _v(-6, 0, -10), lower_leg_r = _v(8), foot_r = _v(-6),
		upper_leg_l = _v(-62, 8, -10), lower_leg_l = _v(84), foot_l = _v(-22),
		upper_arm_r = _v(-96, 0, -12), lower_arm_r = _v(-30), upper_arm_l = _v(-90, 0, -22), lower_arm_l = _v(-34)}
	# The whistle that calls her: two fingers of the free hand to the mouth, the head lifted.
	p[&"whistle"] = {torso = _v(-4, 6, 0), head = _v(-10, -6, 0)}
	# The leap (RigAnimator._leap_pose; written with the right knee leading, mirrored by the foot he pushes off with). Rising: the leading
	# knee driven up, the other leg stretched out behind the push, toes down, the arms against the legs. At the top both knees are
	# drawn up. Coming down the legs reach for the ground, one before the other, the hands a little out for his balance.
	p[&"jump"] = {torso = _v(9, 7, 0), head = _v(-8, -5, 0),
		upper_leg_r = _v(-74, 0, -3), lower_leg_r = _v(88), foot_r = _v(10), upper_leg_l = _v(12, 0, 3), lower_leg_l = _v(20), foot_l = _v(34),
		upper_arm_r = _v(24, 0, -15), lower_arm_r = _v(-58), upper_arm_l = _v(-58, 0, 10), lower_arm_l = _v(-74)}
	p[&"tuck"] = {torso = _v(15, 4, 0), head = _v(-12, -3, 0),
		upper_leg_r = _v(-70, 0, -5), lower_leg_r = _v(98), foot_r = _v(12), upper_leg_l = _v(-36, 0, 4), lower_leg_l = _v(86), foot_l = _v(24),
		upper_arm_r = _v(-4, 0, -20), lower_arm_r = _v(-62), upper_arm_l = _v(-40, 0, 17), lower_arm_l = _v(-66)}
	p[&"fall"] = {torso = _v(4, 2, 0), head = _v(8, -2, 0),
		upper_leg_r = _v(-36, 0, -4), lower_leg_r = _v(34), foot_r = _v(-8), upper_leg_l = _v(-10, 0, 4), lower_leg_l = _v(32), foot_l = _v(10),
		upper_arm_r = _v(-14, 0, -29), lower_arm_r = _v(-50), upper_arm_l = _v(-26, 0, 27), lower_arm_l = _v(-46)}
	# Running he goes over it in a stride.
	p[&"jump_run"] = {torso = _v(13, 10, 0), head = _v(-11, -7, 0),
		upper_leg_r = _v(-84, 0, -3), lower_leg_r = _v(74), foot_r = _v(4), upper_leg_l = _v(34, 0, 3), lower_leg_l = _v(38), foot_l = _v(36),
		upper_arm_r = _v(40, 0, -13), lower_arm_r = _v(-72), upper_arm_l = _v(-60, 0, 8), lower_arm_l = _v(-86)}
	p[&"fall_run"] = {torso = _v(8, 5, 0), head = _v(2, -4, 0),
		upper_leg_r = _v(-50, 0, -3), lower_leg_r = _v(28), foot_r = _v(-10), upper_leg_l = _v(10, 0, 3), lower_leg_l = _v(52), foot_l = _v(20),
		upper_arm_r = _v(12, 0, -24), lower_arm_r = _v(-60), upper_arm_l = _v(-36, 0, 22), lower_arm_l = _v(-60)}
	p[&"land"] = {hips_offset = _v(0, -2.6, -0.6), torso = _v(18), head = _v(-12),
		upper_leg_r = _v(-62, 0, -5), lower_leg_r = _v(95), foot_r = _v(-33),
		upper_leg_l = _v(-62, 0, 5), lower_leg_l = _v(95), foot_l = _v(-33),
		upper_arm_r = _v(-20, 0, -25), upper_arm_l = _v(-20, 0, 25)}
	p[&"dodge"] = {hips_offset = _v(0, -2.6, 0), torso = _v(20), head = _v(-12),
		upper_leg_r = _v(-55, 0, -8), lower_leg_r = _v(85), foot_r = _v(-30),
		upper_leg_l = _v(-30, 0, 8), lower_leg_l = _v(60), foot_l = _v(-30),
		upper_arm_r = _v(-40, 0, -25), lower_arm_r = _v(-30), upper_arm_l = _v(-40, 0, 25), lower_arm_l = _v(-30)}
	# Stagger (combat-anim): rocked back off the front foot with the arms thrown wide and the head snapped back,
	# a stumbling step back onto the rear foot that catches the weight bent over, then up again.
	p[&"stagger_a"] = {hips_offset = _v(0, -0.8, -2.2), hips = _v(-6, 6, 0), torso = _v(-26, 12, 8), head = _v(-22, -10, 0),
		# (one arm goes out for his balance, the other before his body: both thrown out to the sides he looked like a cross, 25 December)
		upper_arm_r = _v(-58, 0, -34), lower_arm_r = _v(-62), upper_arm_l = _v(-24, 0, 42), lower_arm_l = _v(-48),
		upper_leg_r = _v(24, 0, -4), lower_leg_r = _v(18), foot_r = _v(-34), upper_leg_l = _v(-22), lower_leg_l = _v(30), foot_l = _v(-8)}
	p[&"stagger_b"] = {hips_offset = _v(0, -2.2, -1.0), hips = _v(4, -4, 0), torso = _v(18, -8, -6), head = _v(8),
		upper_arm_r = _v(-35, 0, -45), lower_arm_r = _v(-30), upper_arm_l = _v(-30, 0, 40), lower_arm_l = _v(-30),
		upper_leg_r = _v(14, 0, -6), lower_leg_r = _v(55), foot_r = _v(-46), upper_leg_l = _v(-48), lower_leg_l = _v(62), foot_l = _v(-14)}
	p[&"stagger_c"] = {hips_offset = _v(0, -0.8, -0.3), torso = _v(6), head = _v(2),
		upper_arm_r = _v(-22, 0, -18), lower_arm_r = _v(-35), upper_arm_l = _v(-20, 0, 18), lower_arm_l = _v(-35),
		upper_leg_r = _v(-8), lower_leg_r = _v(14), foot_r = _v(-6), upper_leg_l = _v(-10), lower_leg_l = _v(16), foot_l = _v(-6)}
	# Knockdown: off the feet onto the backside, propped on the hands, a beat down, up through a kneel.
	p[&"kd_fall"] = {hips_offset = _v(0, -9.4, -3.0), torso = _v(-42), head = _v(28),
		upper_arm_r = _v(42, 0, -32), lower_arm_r = _v(-8), upper_arm_l = _v(42, 0, 32), lower_arm_l = _v(-8),
		upper_leg_r = _v(-82, 0, -10), lower_leg_r = _v(22), foot_r = _v(-6), upper_leg_l = _v(-74, 0, 12), lower_leg_l = _v(34), foot_l = _v(-10)}
	p[&"kd_down"] = {hips_offset = _v(0, -9.4, -3.0), torso = _v(-30), head = _v(20),
		upper_arm_r = _v(38, 0, -28), lower_arm_r = _v(-10), upper_arm_l = _v(38, 0, 28), lower_arm_l = _v(-10),
		upper_leg_r = _v(-84, 0, -8), lower_leg_r = _v(40), foot_r = _v(-12), upper_leg_l = _v(-60, 0, 10), lower_leg_l = _v(80), foot_l = _v(-20)}
	# Struck down flat (a couched lance): on his back, the arms flung wide, the blade along the ground, one knee drawn up.
	p[&"kd_flat"] = {hips_offset = _v(0, -9.0, -4.0), hips = _v(-84, 0, 0), torso = _v(-2, 0, 4), head = _v(4, 24, 0),
		upper_arm_r = _v(4, 0, -64), lower_arm_r = _v(-4), hand_r = _v(86), upper_arm_l = _v(-8, 0, 52), lower_arm_l = _v(-22),
		upper_leg_r = _v(-3, 0, -10), lower_leg_r = _v(7), foot_r = _v(12), upper_leg_l = _v(-34, 0, 8), lower_leg_l = _v(62), foot_l = _v(-26)}
	p[&"kd_kneel"] = {hips_offset = _v(0, -5.0, -1.0), torso = _v(24), head = _v(-6),
		upper_leg_r = _v(-90, 0, -4), lower_leg_r = _v(90), foot_r = _v(0),
		upper_leg_l = _v(-20, 0, 4), lower_leg_l = _v(120), foot_l = _v(-30),
		upper_arm_r = _v(-30, 0, -14), lower_arm_r = _v(-30), upper_arm_l = _v(-55, 0, 18), lower_arm_l = _v(-40)}
	p[&"death_a"] = {hips_offset = _v(0, -1.5, 0), torso = _v(28, 0, 12), head = _v(32, 18),
		upper_arm_r = _v(18, 0, -18), lower_arm_r = _v(-12), upper_arm_l = _v(10, 0, 22), lower_arm_l = _v(-15),
		upper_leg_r = _v(-35), lower_leg_r = _v(55), foot_r = _v(-20), upper_leg_l = _v(-20), lower_leg_l = _v(35)}
	p[&"dead"] = {torso = _v(8), head = _v(22, 35, 0),
		# (one arm lies out, the other over his body)
		upper_arm_r = _v(-6, 14, -16), lower_arm_r = _v(-78), upper_arm_l = _v(-5, 0, 58), lower_arm_l = _v(-24),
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
	# The thrust drives at the middle of the chest: the arm swings in across the body to the centre line.
	# ---------- heavy (two-handed: right hand low on the haft, the left reaches up it by IK) ----------
	p[&"heavy_ready"] = {torso = _v(0, -15), head = _v(0, 15),
		upper_arm_r = _v(-35, 40, -5), lower_arm_r = _v(-55), hand_r = _v(5, 40)}
	p[&"heavy_ready_fp"] = {torso = _v(0, -8), upper_arm_r = _v(-50, 42, -5), lower_arm_r = _v(-45), hand_r = _v(35, 40)}
	p[&"heavy_carry"] = {upper_arm_r = _v(-10, 0, -6), lower_arm_r = _v(-35), hand_r = _v(30)}
	p[&"heavy_block"] = {torso = _v(0, 10), head = _v(0, -10),
		upper_arm_r = _v(-55, 30, -10), lower_arm_r = _v(-50), hand_r = _v(0, 90)}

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
	# The swing keys are authored as fist targets (RigStances) and solved here (VOXEL_GEAR_SPEC 5.7).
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
		for d: StringName in LIKE:                         # drawn another way, timed as the blow they stand for
			var like: Dictionary = c[StringName("%s_%s" % [f, LIKE[d]])]
			if p.has(StringName("%s_%s_wind" % [f, d])):
				c[StringName("%s_%s" % [f, d])] = like.merged({keys = like.keys.map(func(k: Array) -> Array:
					return [k[0], StringName(String(k[1]).replace("_%s_" % LIKE[d], "_%s_" % d))])}, true)
		c[StringName("%s_shove" % f)] = {mask = &"upper", loop = false, windup = 0.16, active = [0.18, 0.3], length = 0.55,
			keys = [[0.0, StringName("%s_ready" % f)], [0.16, StringName("%s_shove_wind" % f)],
				[0.28, StringName("%s_shove_hit" % f)], [0.55, StringName("%s_ready" % f)]]}
	c[&"stagger"] = {mask = &"full", loop = false, length = 0.85, fade = 0.12,
		keys = [[0.0, &"stagger_a"], [0.2, &"stagger_a"], [0.48, &"stagger_b"], [0.66, &"stagger_b"], [0.85, &"stagger_c"]]}
	c[&"knockdown"] = {mask = &"full", loop = false, length = 1.4, fade = 0.12,
		keys = [[0.0, &"stagger_a"], [0.12, &"stagger_a"], [0.42, &"kd_fall"], [0.78, &"kd_down"], [1.12, &"kd_kneel"], [1.4, &"stagger_c"]]}
	# `lie`: where a longer fall waits before he gets up (ActionFSM).
	c[&"laid_out"] = {mask = &"full", loop = false, length = 2.1, fade = 0.12, lie = 0.8,
		keys = [[0.0, &"stagger_a"], [0.08, &"stagger_a"], [0.34, &"kd_fall"], [0.58, &"kd_flat"], [0.95, &"kd_flat"], [1.38, &"kd_down"],
			[1.8, &"kd_kneel"], [2.1, &"stagger_c"]]}
	c[&"dodge"] = {mask = &"full", loop = false, length = 0.42, fade = 0.08,
		keys = [[0.0, &"dodge"], [0.42, &"dodge"]]}
	c[&"death"] = {mask = &"full", loop = false, length = 0.9, fade = 0.06,
		keys = [[0.0, &"death_a"], [0.45, &"death_a"], [0.9, &"dead"]]}
	# Riding (RigAnimator._mount_layer): &"" is standing. The hips travel from where they stood to the saddle (or
	# back) on their own arc; these keys are the limbs.
	c[&"mount"] = {mask = &"full", loop = false, length = 1.0,
		keys = [[0.0, &""], [0.26, &"mount_a"], [0.62, &"mount_b"], [1.0, &"ride"]]}
	c[&"dismount"] = {mask = &"full", loop = false, length = 0.8,
		keys = [[0.0, &"ride"], [0.2, &"mount_b"], [0.5, &"dismount_b"], [0.8, &""]]}
	c[&"whistle"] = {mask = &"upper", loop = false, length = 1.0,
		keys = [[0.0, &""], [0.16, &"whistle"], [0.78, &"whistle"], [1.0, &""]]}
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
