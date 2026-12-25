class_name RigAnimator
extends RefCounted
## Procedural animation for a VoxelRig, in layers, from a RigStyle's data:
##   1. base: idle breathing / walk / run (a phase-driven gait), turning on the spot (feet shuffle),
##      crouch, sit (bench or ground), air (jump -> fall), landing squash;
##   2. stance: the weapon family's ready (or carry) pose on the arms;
##   3. action clip from the ActionFSM (attacks, shove: upper body; dodge, stagger, death: full body),
##      blocking, and a short cross-fade whenever the clip changes;
##   4. aim pitch into torso and head; 1st-person arm lift; additive hit reactions;
##   5. death topple ("ragdoll-lite": the body falls about the feet under gravity, limbs lag on springs);
##   6. seated hand actions in VoxelNpc's vocabulary (drink, wipe, talk, strum, dice, sleep);
##   7. (M2) stance overlays (guard / flow / press, COMBAT §5, blended over the 0.3 s switch), the yield
##      kneel, and `authored` (a kit figure's pose as its builder drew it, e.g. the seated patron at
##      rest), blended in by authored_w.
## Set the inputs, then evaluate(dt) -> pose (radians) for VoxelRig.set_pose().

const S := 1.0 / 16.0
const UPPER := [&"torso", &"head", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const ARMS := [&"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l"]
const LIMP := [&"upper_arm_r", &"lower_arm_r", &"upper_arm_l", &"lower_arm_l", &"head"]

var style: RigStyle
var fsm: ActionFSM

# ---- inputs (the actor sets these every tick) ----
var speed := 0.0              # horizontal speed, m/s
var local_vel := Vector3.ZERO # velocity in the figure's frame (+z forward): strafing turns the gait sideways
var vy := 0.0
var on_floor := true
var swimming := false
var crouch := false
var sit := &""                # &"" | &"sit" | &"sit_ground"
var action := &""             # seated hand action
var yaw_rate := 0.0           # rad/s
var aim_pitch := 0.0          # rad, + = looking up
var family := &""             # &"blade" | &"heavy" | &"" (unarmed)
var ready := true             # weapon raised (else carried low)
var fp := false               # seen from the 1st-person camera (lift the arms into view)
var stance := &""             # &"guard" | &"flow" | &"press" | &"" (none)
var authored := {}            # bone -> Vector3 radians: the figure as its builder drew it (RigParts authored_pose)
var authored_w := 0.0         # 1 = stand exactly as authored (kit figures at rest)

# ---- state ----
var phase := 0.0
var t := 0.0
var gait_w := 0.0             # 0 standing .. 1 moving (smoothed)
var run_w := 0.0
var crouch_w := 0.0
var sit_w := 0.0
var air_w := 0.0
var swim_w := 0.0
var land_t := 0.0
var land_k := 0.0
var block_w := 0.0
var yield_w := 0.0
var stance_w := {}            # stance -> weight (smoothed over the switch time)
var hit := Vector3.ZERO       # additive hit reaction: x = side, z = front/back (figure frame), decays
var topple := 0.0             # death: angle fallen (rad)
var topple_v := 0.0
var topple_dir := Vector3(0, 0, -1)   # figure frame direction the body falls toward
var _limp := {}               # bone -> [angle Vector3, velocity Vector3] (death spring lag)
var _was_floor := true
var _last_clip := &""
var _xfade := 0.0
var _xfrom := {}
var _last := {}               # last output pose (degrees), for cross-fades


func _init(s: RigStyle, f: ActionFSM = null) -> void:
	style = s
	fsm = f


## Called by the actor on a hit: `from_dir` = direction the blow travels, in the figure's frame.
func hit_react(from_dir: Vector3, strength: float) -> void:
	hit += Vector3(from_dir.x, 0.0, from_dir.z).normalized() * clampf(strength, 0.2, 1.5)


func reset_death() -> void:
	topple = 0.0
	topple_v = 0.0
	_limp.clear()


func evaluate(dt: float) -> Dictionary:
	t += dt
	var dead := fsm != null and fsm.is_down()
	var p := _base(dt)
	if authored_w > 0.001 and not authored.is_empty():
		var ap := {}
		for b in authored:
			var r: Vector3 = authored[b]
			ap[b] = Vector3(rad_to_deg(r.x), rad_to_deg(r.y), rad_to_deg(r.z))
		var keep := p.duplicate()
		_blend_into(p, ap, authored_w, true)
		# Breathing and the hips' bob stay on top of the authored pose.
		_add(p, &"torso", (keep.get(&"torso", Vector3.ZERO) as Vector3) * 0.5 * authored_w)
	var yielding := fsm != null and fsm.state == ActionFSM.State.YIELDED
	yield_w = lerpf(yield_w, 1.0 if yielding else 0.0, 1.0 - exp(-8.0 * dt))
	if yield_w > 0.001:
		_blend_into(p, style.pose(&"yield"), yield_w, false)
	_stance(p, dt)
	_clip_layer(p, dt)
	if not dead:
		_add(p, &"torso", Vector3(-rad_to_deg(aim_pitch) * style.t(&"aim_torso", 0.35), 0, 0))
		_add(p, &"head", Vector3(-rad_to_deg(aim_pitch) * style.t(&"aim_head", 0.65), clampf(-yaw_rate * 4.0, -20.0, 20.0), 0))
		if fp and family != &"" and sit_w < 0.5:
			var lift := style.t(&"fp_arm_raise", -14.0)
			_add(p, &"upper_arm_r", Vector3(lift, 0, 0))
			_add(p, &"lower_arm_r", Vector3(style.t(&"fp_forearm", -12.0), 0, 0))
			if family == &"blade":
				_add(p, &"upper_arm_l", Vector3(lift * 0.6, 0, 0))
	# Hit reaction: the chest and head are knocked along the blow, then spring back.
	hit = hit * exp(-style.t(&"hit_decay", 7.0) * dt)
	var amp := style.t(&"hit_amp", 24.0)
	_add(p, &"torso", Vector3(hit.z * amp, 0, -hit.x * amp * 0.6))
	_add(p, &"head", Vector3(hit.z * amp * 1.3, hit.x * amp * 0.5, -hit.x * amp * 0.4))
	if sit != &"" and action != &"":
		_act(p)
	if dead:
		_death(p, dt)
	_last = p
	return _to_radians(p)


# ---------- 1. base ----------

func _base(dt: float) -> Dictionary:
	var g := style
	var k := 1.0 - exp(-10.0 * dt)
	var turning := absf(yaw_rate) * g.g(&"turn_step", 0.22)
	var eff := speed + (turning if speed < 0.3 else 0.0)
	gait_w = lerpf(gait_w, clampf(eff / g.g(&"walk_speed", 1.7), 0.0, 1.0), k)
	run_w = lerpf(run_w, clampf((speed - g.g(&"walk_speed", 1.7)) / (g.g(&"run_speed", 4.6) - g.g(&"walk_speed", 1.7)), 0.0, 1.0), k)
	crouch_w = lerpf(crouch_w, 1.0 if crouch and sit == &"" else 0.0, 1.0 - exp(-12.0 * dt))
	sit_w = lerpf(sit_w, 1.0 if sit != &"" else 0.0, 1.0 - exp(-6.0 * dt))
	swim_w = lerpf(swim_w, 1.0 if swimming else 0.0, 1.0 - exp(-10.0 * dt))
	air_w = lerpf(air_w, 0.0 if (on_floor or swimming) else 1.0, 1.0 - exp(-(14.0 if (on_floor or swimming) else 9.0) * dt))
	if on_floor and not _was_floor and -vy > style.t(&"land_min_speed", 2.0):
		land_t = style.t(&"land_time", 0.3)
		land_k = clampf(-vy / 6.0, 0.3, 1.0)
	_was_floor = on_floor
	land_t = maxf(0.0, land_t - dt)
	var stride := lerpf(g.g(&"walk_stride", 0.95), g.g(&"run_stride", 1.7), run_w)
	if crouch_w > 0.5:
		stride = g.g(&"crouch_stride", 0.6)
	phase = fmod(phase + eff * dt / maxf(stride, 0.1) * TAU, TAU * 64.0)

	var p := {}
	# Idle breathing.
	var br := sin(t * style.t(&"breath_rate", 1.6)) * style.t(&"breath_amp", 1.6) * (1.0 - gait_w * 0.7)
	p[&"torso"] = Vector3(-br, 0, 0)
	p[&"head"] = Vector3(br * 0.6, 0, 0)
	p[&"upper_arm_r"] = Vector3(0, 0, -2.0 - br * 0.6)
	p[&"upper_arm_l"] = Vector3(0, 0, 2.0 + br * 0.6)
	p[&"hips_offset"] = Vector3(0, br * 0.08, 0)
	# Gait (additive on top of standing / crouching).
	var w := gait_w
	var s := sin(phase)
	var c := cos(phase)
	var leg := lerpf(g.g(&"leg_swing", 30.0), g.g(&"run_leg_swing", 50.0), run_w) * w
	var knee := lerpf(g.g(&"knee", 45.0), g.g(&"run_knee", 85.0), run_w) * w
	var arm := lerpf(g.g(&"arm_swing", 24.0), g.g(&"run_arm_swing", 42.0), run_w) * w
	var elbow := lerpf(g.g(&"elbow", -18.0), g.g(&"run_elbow", -75.0), run_w) * w
	var bob := lerpf(g.g(&"bob", 0.7), g.g(&"run_bob", 1.3), run_w) * w
	var cw := 1.0 - crouch_w * 0.45
	# Walking backwards or sideways: the swing turns with the direction of travel.
	var mv := Vector2(local_vel.x, local_vel.z)
	var fwd := 1.0
	var side := 0.0
	if mv.length() > 0.2:
		mv = mv.normalized()
		fwd = mv.y
		side = mv.x
	var ul_r := -leg * s * fwd * cw
	var ul_l := leg * s * fwd * cw
	var kr := knee * maxf(0.0, c) * cw + 4.0 * w
	var kl := knee * maxf(0.0, -c) * cw + 4.0 * w
	var gait := {
		&"upper_leg_r": Vector3(ul_r, 0, -leg * 0.5 * s * side),
		&"upper_leg_l": Vector3(ul_l, 0, leg * 0.5 * s * side),
		&"lower_leg_r": Vector3(kr, 0, 0),
		&"lower_leg_l": Vector3(kl, 0, 0),
		&"foot_r": Vector3(-(ul_r + kr) * 0.55, 0, 0),
		&"foot_l": Vector3(-(ul_l + kl) * 0.55, 0, 0),
		&"upper_arm_r": Vector3(arm * s * fwd, 0, -3.0 * w),
		&"upper_arm_l": Vector3(-arm * s * fwd, 0, 3.0 * w),
		&"lower_arm_r": Vector3(elbow + minf(0.0, -arm * 0.4 * s), 0, 0),
		&"lower_arm_l": Vector3(elbow + minf(0.0, arm * 0.4 * s), 0, 0),
		&"hips": Vector3(0, g.g(&"hip_yaw", 7.0) * s * w, g.g(&"hip_roll", 4.0) * s * w),
		&"torso": Vector3(g.g(&"run_lean", 14.0) * run_w * fwd, -g.g(&"torso_twist", 6.0) * s * w - g.g(&"hip_yaw", 7.0) * s * w, -g.g(&"hip_roll", 4.0) * s * w * 0.8),
		&"hips_offset": Vector3(0, bob * 0.5 * (cos(2.0 * phase) - 1.0), 0) * S,
	}
	var stand := _scaled_pose(&"crouch", crouch_w)
	for b in stand:
		_add(p, b, stand[b])
	for b in gait:
		_add(p, b, (gait[b] as Vector3) * (1.0 - sit_w))
	# Sitting replaces the legs (the seat takes the weight).
	if sit_w > 0.001:
		var sp := style.pose(sit if sit != &"" else &"sit")
		_blend_into(p, sp, sit_w, false)
	# Swimming / treading water replaces the air-fall pose with breaststroke arm sweep & frog/flutter kick.
	if swim_w > 0.001:
		var stroke := sin(t * (4.6 if speed > 0.25 else 2.4))
		var kick := cos(t * (5.2 if speed > 0.25 else 2.8))
		var sp_base := style.pose(&"swim_tread")
		if sp_base.is_empty():
			sp_base = {
				hips_offset = Vector3(0.0, -0.5, 0.0),
				torso = Vector3(16.0, 0.0, 0.0),
				head = Vector3(-14.0, 0.0, 0.0),
				upper_arm_r = Vector3(-42.0, 28.0, -36.0),
				lower_arm_r = Vector3(-38.0, 0.0, 0.0),
				upper_arm_l = Vector3(-42.0, -28.0, 36.0),
				lower_arm_l = Vector3(-38.0, 0.0, 0.0),
				upper_leg_r = Vector3(-18.0, 0.0, -8.0),
				lower_leg_r = Vector3(36.0, 0.0, 0.0),
				upper_leg_l = Vector3(12.0, 0.0, 8.0),
				lower_leg_l = Vector3(28.0, 0.0, 0.0),
			}
		var sw := sp_base.duplicate()
		sw[&"upper_arm_r"] = (sw.get(&"upper_arm_r", Vector3.ZERO) as Vector3) + Vector3(stroke * 18.0, stroke * 22.0, -stroke * 14.0)
		sw[&"upper_arm_l"] = (sw.get(&"upper_arm_l", Vector3.ZERO) as Vector3) + Vector3(stroke * 18.0, -stroke * 22.0, stroke * 14.0)
		sw[&"lower_arm_r"] = (sw.get(&"lower_arm_r", Vector3.ZERO) as Vector3) + Vector3(-maxf(0.0, -stroke) * 20.0, 0.0, 0.0)
		sw[&"lower_arm_l"] = (sw.get(&"lower_arm_l", Vector3.ZERO) as Vector3) + Vector3(-maxf(0.0, -stroke) * 20.0, 0.0, 0.0)
		sw[&"upper_leg_r"] = (sw.get(&"upper_leg_r", Vector3.ZERO) as Vector3) + Vector3(kick * 22.0, 0.0, 0.0)
		sw[&"upper_leg_l"] = (sw.get(&"upper_leg_l", Vector3.ZERO) as Vector3) + Vector3(-kick * 22.0, 0.0, 0.0)
		sw[&"torso"] = (sw.get(&"torso", Vector3.ZERO) as Vector3) + Vector3(8.0 * clampf(speed / 2.0, 0.0, 1.0), 0.0, stroke * 3.0)
		_blend_into(p, sw, swim_w, false)
	# In the air: tuck while rising, spread while falling.
	if air_w > 0.001:
		var fall_k := clampf(0.5 - vy / 4.0, 0.0, 1.0)
		var ap := _lerp_pose(style.pose(&"jump"), style.pose(&"fall"), fall_k)
		_blend_into(p, ap, air_w, false)
	if land_t > 0.0:
		var lw := sin(land_t / style.t(&"land_time", 0.3) * PI * 0.5) * land_k
		_blend_into(p, style.pose(&"land"), lw, false)
	return p


# ---------- 2-3. stance, clips, block ----------

func _stance(p: Dictionary, dt: float) -> void:
	if family == &"" or sit_w > 0.5:
		return
	var st := style.pose(StringName("%s_%s" % [family, &"ready" if ready else &"carry"]))
	if fp and ready and style.poses.has(StringName("%s_ready_fp" % family)):
		st = style.pose(StringName("%s_ready_fp" % family))
	_overlay(p, st, 1.0 - sit_w)
	# Stance silhouettes: additive, blended toward the current stance over the switch time.
	for sid: StringName in [&"guard", &"flow", &"press"]:
		var target := 1.0 if stance == sid and ready else 0.0
		var w := lerpf(float(stance_w.get(sid, 0.0)), target, 1.0 - exp(-10.0 * dt))
		stance_w[sid] = w
		if w > 0.001:
			var sp := style.pose(StringName("stance_%s" % sid))
			for b in sp:
				_add(p, b, (sp[b] as Vector3) * w * (S if b == &"hips_offset" else 1.0) * (1.0 - sit_w))
	var blocking := fsm != null and fsm.state == ActionFSM.State.BLOCK
	block_w = lerpf(block_w, 1.0 if blocking else 0.0, 1.0 - exp(-22.0 * dt))
	if block_w > 0.001:
		_overlay(p, style.pose(StringName("%s_block" % family)), block_w)


func _clip_layer(p: Dictionary, dt: float) -> void:
	var name := fsm.clip if fsm else &""
	if name != _last_clip:
		_xfrom = _last.duplicate()
		_xfade = 1.0 if not _xfrom.is_empty() else 0.0
		_last_clip = name
	if name != &"":
		var c := style.clip(name)
		if not c.is_empty():
			var cp := _sample(c, fsm.clip_t)
			# A held (charged) swing winds deeper.
			if fsm.is_attack() and fsm.charge() > 0.0 and fsm.clip_t >= float(c.get("windup", 0.0)) - 0.001:
				cp = _scaled(cp, lerpf(1.0, style.t(&"heavy_wind_extra", 1.15), fsm.charge()))
			var fade := float(c.get("fade", 0.0))
			var w := 1.0
			if fade > 0.0 and name != &"death":
				w = clampf(fsm.clip_t / fade, 0.0, 1.0) * clampf((float(c.length) - fsm.clip_t) / fade, 0.0, 1.0)
			if c.get("mask", &"upper") == &"upper":
				_overlay(p, cp, w)
			else:
				_blend_into(p, cp, w, true)
	if _xfade > 0.0:
		_xfade = maxf(0.0, _xfade - dt / 0.09)
		var k := _xfade * _xfade
		for b in _xfrom:
			if b in UPPER:
				p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(_xfrom[b], k)


## Samples a clip's keyframes at time ct (smoothstep between keys).
func _sample(c: Dictionary, ct: float) -> Dictionary:
	var keys: Array = c.keys
	if keys.is_empty():
		return {}
	if ct <= float(keys[0][0]):
		return style.pose(keys[0][1])
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if ct <= float(b[0]):
			var f := (ct - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			f = f * f * (3.0 - 2.0 * f)
			return _lerp_pose(style.pose(a[1]), style.pose(b[1]), f)
	return style.pose(keys[-1][1])


# ---------- 5. death ----------

func _death(p: Dictionary, dt: float) -> void:
	# The body topples about the feet like a falling pole: angular accel ~ (g / h) sin(angle).
	var h := 0.9
	var g := 9.8 * style.t(&"death_fall", 1.0)
	if topple < PI * 0.5:
		topple_v += (g / h) * sin(maxf(topple, 0.08)) * dt
		topple += topple_v * dt
		if topple >= PI * 0.5:
			topple = PI * 0.5
			topple_v = -topple_v * 0.18      # a small bounce on the ground
	else:
		topple_v = 0.0
	if topple_v < 0.0:
		topple += topple_v * dt
		topple_v += (g / h) * dt
		if topple >= PI * 0.5:
			topple = PI * 0.5
			topple_v = 0.0
	var d := topple_dir.normalized()
	# Falling toward -z (backwards) is a negative turn about x; toward +x a negative turn about z.
	p[&"root_rot"] = Vector3(d.z * topple, 0, -d.x * topple)
	p[&"root_pivot"] = Vector3(d.x, 0, d.z) * 3.0 * S
	p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(0, -sin(topple) * 1.5 * S, 0)
	# Limbs lag the fall on springs, then flop.
	var lag := style.t(&"limp_lag", 10.0)
	for b: StringName in LIMP:
		var target: Vector3 = p.get(b, Vector3.ZERO)
		if not _limp.has(b):
			_limp[b] = [target, Vector3.ZERO]
		var st: Array = _limp[b]
		var acc := (target - (st[0] as Vector3)) * lag * lag - (st[1] as Vector3) * lag * 0.9
		acc += Vector3(-topple_v * 60.0 * d.z, 0, topple_v * 60.0 * d.x)
		st[1] = (st[1] as Vector3) + acc * dt
		st[0] = (st[0] as Vector3) + (st[1] as Vector3) * dt
		p[b] = st[0]


# ---------- 6. seated hand actions (VoxelNpc's vocabulary on real arms) ----------

func _act(p: Dictionary) -> void:
	match action:
		&"drink":
			var c := fmod(t, 9.0)
			var lift := smoothstep(0.0, 0.9, c) * (1.0 - smoothstep(2.6, 3.4, c))
			p[&"upper_arm_r"] = Vector3(lerpf(-30.0, -75.0, lift), lerpf(0.0, 25.0, lift), -6)
			p[&"lower_arm_r"] = Vector3(lerpf(-55.0, -110.0, lift), 0, 0)
			p[&"hand_r"] = Vector3(lerpf(0.0, -40.0, lift), 0, 0)
			_add(p, &"head", Vector3(-25.0 * lift, 0, 0))
		&"wipe":
			var w := t * 3.2
			var hold := smoothstep(0.85, 1.0, sin(t * 0.35))
			p[&"upper_arm_r"] = Vector3(-40.0 + cos(w) * 6.0 - hold * 25.0, 15.0 + sin(w) * 8.0, -5)
			p[&"lower_arm_r"] = Vector3(-60.0 - hold * 20.0, 0, 0)
			p[&"upper_arm_l"] = Vector3(-40.0 - sin(w) * 5.0 - hold * 25.0, -15.0, 5)
			p[&"lower_arm_l"] = Vector3(-60.0 - hold * 20.0, 0, 0)
		&"talk":
			var g := maxf(0.0, sin(t * 0.7))
			p[&"upper_arm_r"] = Vector3(-30.0 - g * 25.0 + sin(t * 2.3) * 10.0 * g, sin(t * 2.3) * 20.0 * g, -8.0 - g * 10.0)
			p[&"lower_arm_r"] = Vector3(-50.0 - sin(t * 3.1) * 15.0 * g, 0, 0)
			p[&"hand_r"] = Vector3(0, sin(t * 2.3) * 25.0 * g, 0)
			_add(p, &"head", Vector3(maxf(0.0, sin(t * 5.0)) * 4.0 * g, 0, 0))
		&"strum":
			p[&"upper_arm_r"] = Vector3(-35, 20, -6)
			p[&"lower_arm_r"] = Vector3(-70.0 + sin(t * 7.0) * 8.0, 0, 0)
			p[&"upper_arm_l"] = Vector3(-55, -30, 10)
			p[&"lower_arm_l"] = Vector3(-80, 0, 0)
		&"dice":
			var c := fmod(t, 6.0)
			var shake := 1.0 if c < 1.4 else 0.0
			var throw := smoothstep(1.4, 1.6, c) * (1.0 - smoothstep(1.9, 2.6, c))
			p[&"upper_arm_r"] = Vector3(-40.0 - throw * 25.0 + sin(t * 30.0) * 5.0 * shake, 10, -6)
			p[&"lower_arm_r"] = Vector3(-60.0 + throw * 30.0, 0, 0)
			p[&"hand_r"] = Vector3(throw * 35.0, 0, sin(t * 30.0) * 12.0 * shake)
		&"sleep":
			_add(p, &"head", Vector3(32.0 + sin(t * 0.9) * 2.0, 0, 8))
			p[&"upper_arm_r"] = Vector3(-35, 30, -4)
			p[&"lower_arm_r"] = Vector3(-80, 0, 0)
			p[&"upper_arm_l"] = Vector3(-35, -30, 4)
			p[&"lower_arm_l"] = Vector3(-80, 0, 0)


# ---------- pose helpers (degrees; hips_offset in voxels inside styles, metres here) ----------

func _add(p: Dictionary, b: StringName, v: Vector3) -> void:
	p[b] = (p.get(b, Vector3.ZERO) as Vector3) + v


## A style pose with hips_offset turned into metres, scaled by w.
func _scaled_pose(name: StringName, w: float) -> Dictionary:
	var out := {}
	if w <= 0.0001:
		return out
	var sp := style.pose(name)
	for b in sp:
		out[b] = (sp[b] as Vector3) * w * (S if b == &"hips_offset" else 1.0)
	return out


static func _scaled(pose: Dictionary, k: float) -> Dictionary:
	var out := {}
	for b in pose:
		out[b] = (pose[b] as Vector3) * (1.0 if b == &"hips_offset" else k)
	return out


static func _lerp_pose(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = (a[k] as Vector3).lerp(b.get(k, Vector3.ZERO), f)
	for k in b:
		if not out.has(k):
			out[k] = Vector3.ZERO.lerp(b[k], f)
	return out


## Upper-body overlay: arms take the pose (lerp by w); torso and head add to what is underneath, so the
## gait's twist and bob carry on beneath a swing. hips_offset (voxels) adds too.
func _overlay(p: Dictionary, pose: Dictionary, w: float) -> void:
	if w <= 0.0001:
		return
	for b in pose:
		var v: Vector3 = pose[b]
		if b in ARMS:
			p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(v, w)
		elif b == &"hips_offset":
			_add(p, b, v * S * w)
		else:
			_add(p, b, v * w)


## Full-body blend toward a pose (style data: hips_offset in voxels). `all` = bones missing from the pose
## blend back to rest as well.
func _blend_into(p: Dictionary, pose: Dictionary, w: float, all: bool) -> void:
	var keys := pose.keys()
	if all:
		for b in p:
			if not pose.has(b):
				keys.append(b)
	for b in keys:
		var target: Vector3 = pose.get(b, Vector3.ZERO)
		if b == &"hips_offset":
			target *= S
		p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(target, w)


static func _to_radians(p: Dictionary) -> Dictionary:
	var out := {}
	for b in p:
		var v: Vector3 = p[b]
		if b == &"hips_offset" or b == &"root_pivot":
			out[b] = v
		elif b == &"root_rot":
			out[b] = v
		else:
			out[b] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
	return out
