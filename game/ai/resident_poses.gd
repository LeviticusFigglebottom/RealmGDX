class_name ResidentPoses
extends RefCounted
## Activity pose loops for town people (AI spec 2.5). Each loop is added on top of the RigAnimator base pose (idle
## breathing, the walk cycle or the seated pose), in radians, and is a pure function of the loop's own time `t`, so a
## person's hammer blows do not depend on the frame rate. Conventions (rig_style_defaults.gd): upper arm -x swings the
## arm forward and up, lower arm -x bends the elbow, torso +x leans forward, head +x nods down, upper leg -x lifts the
## thigh forward, lower leg +x bends the knee.

const D := PI / 180.0
## The stroke at the player's anvil (body voxels): how far he bends over it (degrees), the hammer hand raised (the trunk's
## frame), the middle of the hammer's struck face from that fist along the haft and below it, and the tongs' hand from the iron.
const ANVIL_BEND := 24.0
const ANVIL_RAISED := Vector3(-5.2, 8.2, 3.4)
const ANVIL_HEAD := Vector2(4.25, 0.5)
const ANVIL_TONGS := Vector3(4.6, 0.4, -5.2)
const HOE_HANDS := 5.0             # voxels between the fists on a hoe (AiProps.FIT has the mark for the left one there)
## The most a shoulder may roll toward what a hand reaches for (metres). A fighter in a quilted coat has more room
## (RigPoseKit.MAX_PROTRACT); on a farm hand in a thin sleeve 9 cm showed daylight between the sleeve and the yoke.
const SHOULDER_ROLL := 0.032


static func _put(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_put_q22(p, bone, deg)
	ValleyLife.QE("resident_poses._put", _qt)


static func _put_q22(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	p[bone] = deg * D


static func _plus(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_plus_q22(p, bone, deg)
	ValleyLife.QE("resident_poses._plus", _qt)


static func _plus_q22(p: Dictionary, bone: StringName, deg: Vector3) -> void:
	p[bone] = (p.get(bone, Vector3.ZERO) as Vector3) + deg * D


## 0..1..0 over a window [a, b] of a cycle position u (0..1), eased.
static func _pulse(u: float, a: float, b: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _pulse_q22(u, a, b)
	ValleyLife.QE("resident_poses._pulse", _qt)
	return _qr


static func _pulse_q22(u: float, a: float, b: float) -> float:
	if u <= a or u >= b:
		return 0.0
	var x := (u - a) / (b - a)
	return sin(x * PI)


## Arms by where the fist (or wrist) is, solved on the body the way the fighters' are (RigPoseKit: board voxels, torso
## frame, x + = the figure's left). Only the arms named in `spec` are set.
static func _arms(p: Dictionary, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_arms_q22(p, spec)
	ValleyLife.QE("resident_poses._arms", _qt)


static func _arms_q22(p: Dictionary, spec: Dictionary) -> void:
	var a := RigPoseKit.pose(spec)
	for b: StringName in a:
		var s := String(b)
		if s.begins_with("shoulder_"):
			p[b] = ((a[b] as Vector3) / 16.0).limit_length(SHOULDER_ROLL)
		elif s.begins_with("upper_arm") or s.begins_with("lower_arm") or s.begins_with("hand"):
			p[b] = (a[b] as Vector3) * D


## Which way the wrist lies from a fist (body voxels) when the elbow hangs loosely below the shoulder: a grip given this
## `up` keeps the hand in line with the forearm instead of bending it back at the wrist.
static func _wrist_dir(side: int, fist: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _wrist_dir_q22(side, fist)
	ValleyLife.QE("resident_poses._wrist_dir", _qt)
	return _qr


static func _wrist_dir_q22(side: int, fist: Vector3) -> Vector3:
	return (Vector3(4.4 * float(side), 1.0, -0.1) - fist).normalized()


## A point on the body (voxels, torso frame) as a board target.
static func _bd(v: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _bd_q22(v)
	ValleyLife.QE("resident_poses._bd", _qt)
	return _qr


static func _bd_q22(v: Vector3) -> Vector3:
	return RigPoseKit.to_board(v)


static func _ease_out(x: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ease_out_q22(x)
	ValleyLife.QE("resident_poses._ease_out", _qt)
	return _qr


static func _ease_out_q22(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


## `iron`: for the work at the anvil, where it lies from the trunk's joint (body voxels, upright: left, up, forward).
## True for loops that replace the arms entirely (so the walk swing must not be added under them).
static func apply(p: Dictionary, kind: StringName, t: float, leg_drop_m: float = 0.5, iron := Vector3(-1.0, 0.0, 11.5)) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = apply_q22(p, kind, t, leg_drop_m, iron)
	ValleyLife.QE("resident_poses.apply", _qt)
	return _qr


static func apply_q22(p: Dictionary, kind: StringName, t: float, leg_drop_m: float = 0.5, iron := Vector3(-1.0, 0.0, 11.5)) -> Dictionary:
	if kind in [&"kneel", &"crouch_fire"]:
		# (people lane) The legs are this loop's: VoxelRig must not plant the feet flat under the stance it inherited
		# from the animator's idle, or the kneeling feet are turned up into the trouser hems (test_cover, canopy_kin).
		p.erase(&"plant")
		p.erase(&"feet")
		p.erase(&"step")
	if kind in [&"sweep", &"hoe", &"mow"]:
		p[&"gear_ik"] = Vector3(1.0, 0.0, 0.0)      # both hands on the haft (VoxelRig: the left one goes to the tool's "GripL")
	match kind:
		&"hammer":
			# 1.1 s: raise 0.5 s, strike, rest (spec 2.5).
			var u := fposmod(t, 1.1) / 1.1
			var raise := _ease_out(u / 0.45) if u < 0.45 else (1.0 - _ease_out((u - 0.45) / 0.08) if u < 0.53 else 0.0)
			var struck := 1.0 if (u >= 0.50 and u < 0.62) else 0.0
			_put(p, &"upper_arm_r", Vector3(-28.0 - 108.0 * raise, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-24.0 - 52.0 * raise, 0.0, 0.0))
			# The other hand holds the work on the anvil, flat and open, a hand's width left of where the blow lands, through
			# the whole stroke: the anvil does not move when the trunk rises with the hammer, so the hand's place is fixed
			# below the waist (as at the blow, trunk bent 22 degrees) and carried into the trunk's frame of the moment.
			var bend := 12.0 - 8.0 * raise + 10.0 * struck
			var lean := Basis(Vector3.RIGHT, deg_to_rad(bend - 22.0))
			_arms(p, {l = {wrist = _bd(lean * RigPoseKit.to_body(Vector3(2.0, 2.2, 5.4))), out = lean * Vector3(0.0, 1.0, 0.1), pole = Vector3(1.0, -0.4, -0.6)}})
			_plus(p, &"torso", Vector3(bend, -6.0 * raise, 0.0))
			_plus(p, &"head", Vector3(14.0, 0.0, 0.0))
		&"anvil":
			# The player at the yard's own anvil (ValleyAnvil): the same stroke in the same time, but both hands are set from
			# where the iron lies (`iron`), so the head meets it and the tongs hold its end, whatever his height.
			var u := fposmod(t, 1.1) / 1.1
			var raise := _ease_out(u / 0.45) if u < 0.45 else (1.0 - _ease_out((u - 0.45) / 0.08) if u < 0.53 else 0.0)
			var bend := ANVIL_BEND - 10.0 * raise
			var trunk := Basis(Vector3.RIGHT, deg_to_rad(-bend))           # from the upright frame into the bent trunk's
			var haft := trunk * Vector3(0.2, -0.22, 0.95)
			var up := trunk * Vector3.UP
			var fist := trunk * iron - haft * ANVIL_HEAD.x + up * ANVIL_HEAD.y
			_arms(p, {r = {fist = _bd(fist.lerp(ANVIL_RAISED, raise)), fwd = haft.slerp(Vector3(0.1, 0.98, 0.2), raise), up = up.lerp(Vector3(0.0, 0.2, -1.0), raise), pole = Vector3(-1.0, -0.5, -0.5)},
				l = {fist = _bd(trunk * (iron + ANVIL_TONGS)), fwd = trunk * Vector3(-0.6, 0.0, 0.8), up = trunk * Vector3(0.4, 0.5, -0.7), pole = Vector3(1.0, -0.6, -0.4)}})
			_plus(p, &"torso", Vector3(bend, 0.0, 0.0))
			_plus(p, &"head", Vector3(12.0, 0.0, 0.0))
		&"quench":
			_put(p, &"upper_arm_r", Vector3(-52.0, 0.0, -6.0))
			_put(p, &"lower_arm_r", Vector3(-18.0 + 6.0 * sin(t * 2.4), 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-20.0, 0.0, 8.0))
			_plus(p, &"torso", Vector3(26.0, 0.0, 0.0))
			_plus(p, &"head", Vector3(16.0, 0.0, 0.0))
		&"stoke":
			var s := sin(t * 2.1)
			_put(p, &"upper_arm_r", Vector3(-58.0 - 12.0 * s, 0.0, -6.0))
			_put(p, &"lower_arm_r", Vector3(-30.0 + 14.0 * s, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-46.0 - 8.0 * s, 0.0, 6.0))
			_put(p, &"lower_arm_l", Vector3(-52.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(20.0 + 4.0 * s, 0.0, 0.0))
			_plus(p, &"head", Vector3(10.0, 0.0, 0.0))
		&"sweep":
			var s := sin(t * 2.6)
			_put(p, &"upper_arm_r", Vector3(-40.0, 14.0 * s, -10.0))
			_put(p, &"lower_arm_r", Vector3(-46.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-58.0, 14.0 * s, 10.0))
			_put(p, &"lower_arm_l", Vector3(-70.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(16.0, 16.0 * s, 0.0))
			_plus(p, &"head", Vector3(18.0, -8.0 * s, 0.0))
		&"sit_drink", &"stand_drink":
			# A pull at the tankard every 7 s; the cup rests on the knee or at the belt between.
			var u := fposmod(t, 7.0) / 7.0
			var lift := _pulse(u, 0.05, 0.30)
			_put(p, &"upper_arm_r", Vector3(-30.0 - 38.0 * lift, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-62.0 - 62.0 * lift, 0.0, 0.0))
			_plus(p, &"head", Vector3(-12.0 * lift, 18.0 * sin(t * 0.37), 0.0))
			_plus(p, &"torso", Vector3(-4.0 * lift, 6.0 * sin(t * 0.37), 0.0))
		&"sit_talk":
			# Talking over a drink: the cup is down on the knee, clear of the face.
			_put(p, &"upper_arm_r", Vector3(-6.0, 0.0, -10.0))
			_put(p, &"lower_arm_r", Vector3(-46.0, 0.0, 0.0))
		&"sit_give":
			var u := fposmod(t, 9.0) / 9.0
			var reach := _pulse(u, 0.10, 0.45)
			_put(p, &"upper_arm_l", Vector3(-28.0 - 44.0 * reach, 0.0, 6.0))
			_put(p, &"lower_arm_l", Vector3(-50.0 + 22.0 * reach, 0.0, 0.0))
			_plus(p, &"head", Vector3(6.0, 24.0 * reach, 0.0))
			_plus(p, &"torso", Vector3(8.0 * reach, 10.0 * reach, 0.0))
		&"carry":
			_put(p, &"upper_arm_r", Vector3(-30.0, 0.0, -10.0))
			_put(p, &"lower_arm_r", Vector3(-84.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-30.0, 0.0, 10.0))
			_put(p, &"lower_arm_l", Vector3(-84.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(-4.0, 0.0, 0.0))
		&"idle_look":
			_plus(p, &"head", Vector3(2.0 * sin(t * 0.9), 32.0 * sin(t * 0.33), 0.0))
			_plus(p, &"torso", Vector3(0.0, 8.0 * sin(t * 0.33), 2.0 * sin(t * 0.5)))
			_plus(p, &"upper_arm_l", Vector3(-8.0, 0.0, 6.0))
		&"mourn":
			# Head bowed, the hands one over the other; a slow breath, a look at the ground and back.
			_put(p, &"upper_arm_r", Vector3(-20.0, 0.0, 4.0))
			_put(p, &"lower_arm_r", Vector3(-46.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-20.0, 0.0, -4.0))
			_put(p, &"lower_arm_l", Vector3(-46.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(3.0 + 1.0 * sin(t * 1.1), 0.0, 0.0))
			_plus(p, &"head", Vector3(24.0 + 5.0 * sin(t * 0.31), 6.0 * sin(t * 0.23), 0.0))
		&"hawk":
			# Calls the square: an open-hand beckon every 4 s, the other hand on the counter.
			var u := fposmod(t, 4.0) / 4.0
			var wave := _pulse(u, 0.0, 0.5)
			_put(p, &"upper_arm_r", Vector3(-34.0 - 60.0 * wave, 0.0, -14.0 - 18.0 * wave))
			_put(p, &"lower_arm_r", Vector3(-50.0 - 28.0 * wave + 14.0 * sin(t * 9.0) * wave, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-36.0, 0.0, 8.0))
			_put(p, &"lower_arm_l", Vector3(-58.0, 0.0, 0.0))
			_plus(p, &"head", Vector3(-4.0 * wave, 26.0 * sin(t * 0.45), 0.0))
			_plus(p, &"torso", Vector3(4.0, 10.0 * sin(t * 0.45), 0.0))
		&"pack":
			var s := sin(t * 1.7)
			_put(p, &"upper_arm_r", Vector3(-48.0 + 16.0 * s, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-40.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-48.0 - 16.0 * s, 0.0, 8.0))
			_put(p, &"lower_arm_l", Vector3(-40.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(24.0 + 6.0 * absf(s), 8.0 * s, 0.0))
			_plus(p, &"head", Vector3(14.0, 0.0, 0.0))
		&"kneel":
			# Both knees on the ground, hands together, head bowed; a slow breath only.
			p[&"hips_offset"] = Vector3(0.0, -leg_drop_m, 0.0)
			_put(p, &"upper_leg_r", Vector3(4.0, 0.0, -3.0))
			_put(p, &"upper_leg_l", Vector3(4.0, 0.0, 3.0))
			_put(p, &"lower_leg_r", Vector3(88.0, 0.0, 0.0))
			_put(p, &"lower_leg_l", Vector3(88.0, 0.0, 0.0))
			_put(p, &"foot_r", Vector3(40.0, 0.0, 0.0))
			_put(p, &"foot_l", Vector3(40.0, 0.0, 0.0))
			_put(p, &"upper_arm_r", Vector3(-38.0, 22.0, -4.0))
			_put(p, &"lower_arm_r", Vector3(-96.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-38.0, -22.0, 4.0))
			_put(p, &"lower_arm_l", Vector3(-96.0, 0.0, 0.0))
			_put(p, &"torso", Vector3(12.0 + 2.0 * sin(t * 0.8), 0.0, 0.0))
			_put(p, &"head", Vector3(24.0, 0.0, 0.0))
		&"tend":
			var s := sin(t * 1.3)
			_put(p, &"upper_arm_r", Vector3(-56.0 + 10.0 * s, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-38.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-44.0 - 10.0 * s, 0.0, 8.0))
			_put(p, &"lower_arm_l", Vector3(-48.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(18.0, 6.0 * s, 0.0))
			_plus(p, &"head", Vector3(12.0, 0.0, 0.0))
		&"hoe":
			# Stooped, a chop every 1.8 s (the walk carries the farmer down the row).
			var u := fposmod(t, 1.8) / 1.8
			var up := _pulse(u, 0.0, 0.55)
			# Both hands on the haft, the left nearer the butt (AiProps.FIT grip_l: gear_ik holds it there), the blade down and
			# toward the feet when it bites. A fist takes a haft square to the forearm: a haft that runs on in the forearm's own
			# line, as this one did, breaks the wrist. So the elbows stand out a little and the haft leans across the body, and
			# the blade sits a quarter round from the wrist (AiProps.FIT roll). Places, turns and elbows are a search's
			# best: on no body is a wrist bent more than 42 degrees (test_worn_tools WT3).
			var el := lerpf(-0.54, 0.95, up)
			var az := lerpf(-0.53, -0.26, up)
			var head := Vector3(cos(el) * sin(az), sin(el), cos(el) * cos(az))
			var under := Vector3(0.0, -head.z, head.y)
			under = (under - head * under.dot(head)).normalized()
			var fist := Vector3(-0.5, 1.3, 7.1).lerp(Vector3(-0.1, 3.1, 6.0), up)
			var sh := RigPoseKit.SHOULDER
			var elbow_l := Vector3(4.7, 0.5, 1.3).lerp(Vector3(5.1, 0.8, 1.7), up)
			p[&"grip_pole"] = Vector3(9.0, 0.0, 0.0).lerp(Vector3(7.0, 3.0, -3.0), up) / 16.0     # toward it, on every body (measured on six)
			_arms(p, {r = {fist = _bd(fist), fwd = -head, up = under.rotated(head, lerpf(-1.42, -1.87, up)),
					pole = Vector3(-4.3, 2.5, 4.0).lerp(Vector3(-4.9, 3.4, 4.3), up) - Vector3(-sh.x, sh.y, sh.z)},
				l = {fist = _bd(fist - head * HOE_HANDS), fwd = -head, up = under.rotated(head, lerpf(0.78, 2.05, up)),
					pole = elbow_l - sh}})
			# So many degrees whoever it is: a stooped elder's own bend on top put the blade a hand's breadth into the ground.
			# Short legs stand straighter to the same haft (leg_drop_m tells them).
			var stoop := remap(clampf(leg_drop_m, 0.142, 0.18), 0.142, 0.18, 17.0, 26.0)
			_put(p, &"torso", Vector3(lerpf(stoop, 9.0, up), 0.0, 0.0))
			_plus(p, &"head", Vector3(8.0, 0.0, 0.0))
		&"mow":
			# The scythe: a slow wind to the right, a level sweep across to the left, 2.2 s a stroke.
			var u := fposmod(t, 2.2) / 2.2
			var sw := (_ease_out(u / 0.5) if u < 0.5 else 1.0 - _ease_out((u - 0.5) / 0.5)) * 2.0 - 1.0     # -1 wound .. +1 swept
			_put(p, &"upper_arm_r", Vector3(-38.0, 0.0, -10.0 - 16.0 * sw))
			_put(p, &"lower_arm_r", Vector3(-48.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-52.0, 0.0, 14.0 - 12.0 * sw))
			_put(p, &"lower_arm_l", Vector3(-30.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(20.0, 26.0 * sw, 0.0))
			_plus(p, &"head", Vector3(10.0, -10.0 * sw, 0.0))
		&"drill":
			# A practice cut every 2.4 s: a raise that holds, the cut, the recovery.
			var u := fposmod(t, 2.4) / 2.4
			var raise := 0.0
			var cut := 0.0
			if u < 0.35:
				raise = _ease_out(u / 0.25)
			elif u < 0.45:
				raise = 1.0 - (u - 0.35) / 0.10
				cut = (u - 0.35) / 0.10
			elif u < 0.70:
				cut = 1.0 - _ease_out((u - 0.45) / 0.25)
			_put(p, &"upper_arm_r", Vector3(-40.0 - 95.0 * raise + 50.0 * cut, -20.0 * raise + 30.0 * cut, -12.0))
			_put(p, &"lower_arm_r", Vector3(-40.0 - 10.0 * raise + 22.0 * cut, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-30.0, 0.0, 14.0))
			_put(p, &"lower_arm_l", Vector3(-70.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(-8.0 * raise + 14.0 * cut, -18.0 * raise + 24.0 * cut, 0.0))
			_plus(p, &"upper_leg_l", Vector3(-14.0, 0.0, 0.0))
			_plus(p, &"upper_leg_r", Vector3(10.0, 0.0, 0.0))
		&"guard":
			_put(p, &"upper_arm_r", Vector3(-22.0, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-72.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(6.0, 0.0, 14.0))
			_put(p, &"lower_arm_l", Vector3(-30.0, 0.0, 0.0))
			_plus(p, &"head", Vector3(0.0, 38.0 * sin(t * 0.28), 0.0))
		&"guard_talk":
			# The spear upright and out to the side, the face kept for whoever speaks.
			_put(p, &"upper_arm_r", Vector3(-14.0, 0.0, -30.0))
			_put(p, &"lower_arm_r", Vector3(-72.0, 0.0, 0.0))
		&"patrol":
			_put(p, &"upper_arm_r", Vector3(-22.0, 0.0, -8.0))
			_put(p, &"lower_arm_r", Vector3(-72.0, 0.0, 0.0))
			_plus(p, &"head", Vector3(0.0, 22.0 * sin(t * 0.4), 0.0))
		&"lantern":
			_put(p, &"upper_arm_l", Vector3(-46.0, 0.0, 12.0))
			_put(p, &"lower_arm_l", Vector3(-42.0, 0.0, 0.0))
		&"talk":
			var s := sin(t * 1.9)
			var g := _pulse(fposmod(t, 3.4) / 3.4, 0.0, 0.5)
			_put(p, &"upper_arm_l", Vector3(-26.0 - 34.0 * g, 0.0, 10.0 + 10.0 * g))
			_put(p, &"lower_arm_l", Vector3(-50.0 - 30.0 * g, 0.0, 0.0))
			_plus(p, &"head", Vector3(6.0 * s * g, 8.0 * sin(t * 0.6), 0.0))
			_plus(p, &"torso", Vector3(2.0 * s * g, 0.0, 0.0))
		&"tally":
			# The ledger lies open on the left palm and forearm, low at the chest and tipped toward the face (AiProps turns
			# it to lie along the hand); the right hand writes across it, and now and then the clerk looks up.
			var look := _pulse(fposmod(t, 6.0) / 6.0, 0.6, 0.95)
			var pen := Vector3(-0.5 + 0.35 * sin(t * 1.3), 0.08 * sin(t * 7.0), 0.0) * (1.0 - look)
			_arms(p, {l = {fist = _bd(Vector3(1.6, -0.4, 5.0)), fwd = Vector3(1.0, 0.0, 0.0), up = Vector3(0.0, -0.3, -0.95), pole = Vector3(0.35, -1.0, -0.6)},
				r = {fist = _bd(Vector3(-1.0, 1.5, 5.0) + pen + Vector3(0.0, 0.5, -0.3) * look), fwd = Vector3(0.1, 0.85, -0.5), up = Vector3(-0.7, 0.2, -0.7), pole = Vector3(-1.0, -0.6, -0.3)}})
			_plus(p, &"head", Vector3(26.0 - 24.0 * look, 0.0, 0.0))
		&"warm_hands":
			# Standing at a fire: both palms out and low, a slow rub now and then, weight shifting.
			var rub := _pulse(fposmod(t, 6.0) / 6.0, 0.55, 0.85) * sin(t * 9.0)
			_put(p, &"upper_arm_r", Vector3(-52.0 + 3.0 * rub, 14.0, -4.0))
			_put(p, &"lower_arm_r", Vector3(-22.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-52.0 - 3.0 * rub, -14.0, 4.0))
			_put(p, &"lower_arm_l", Vector3(-22.0, 0.0, 0.0))
			_plus(p, &"torso", Vector3(9.0, 0.0, 2.0 * sin(t * 0.5)))
			_plus(p, &"head", Vector3(12.0, 8.0 * sin(t * 0.23), 0.0))
		&"crouch_fire":
			# One knee down by the fire, a hand out to it, the other on the raised knee.
			p[&"hips_offset"] = Vector3(0.0, -leg_drop_m * 0.86, 0.0)
			_put(p, &"upper_leg_r", Vector3(6.0, 0.0, -3.0))
			_put(p, &"lower_leg_r", Vector3(92.0, 0.0, 0.0))
			_put(p, &"foot_r", Vector3(40.0, 0.0, 0.0))
			_put(p, &"upper_leg_l", Vector3(-84.0, 0.0, 4.0))
			_put(p, &"lower_leg_l", Vector3(86.0, 0.0, 0.0))
			_put(p, &"foot_l", Vector3(0.0, 0.0, 0.0))
			_put(p, &"upper_arm_r", Vector3(-58.0 + 4.0 * sin(t * 0.9), 6.0, -4.0))
			_put(p, &"lower_arm_r", Vector3(-16.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-46.0, -8.0, 6.0))
			_put(p, &"lower_arm_l", Vector3(-58.0, 0.0, 0.0))
			_put(p, &"torso", Vector3(14.0 + 2.0 * sin(t * 0.7), 0.0, 0.0))
			_plus(p, &"head", Vector3(8.0, 10.0 * sin(t * 0.31), 0.0))
		&"lean_rest":
			# Weight on one leg beside a milestone, arms folded, looking up and down the road.
			_put(p, &"upper_leg_l", Vector3(-10.0, 0.0, 5.0))
			_put(p, &"lower_leg_l", Vector3(20.0, 0.0, 0.0))
			_put(p, &"upper_arm_r", Vector3(-34.0, 30.0, -6.0))
			_put(p, &"lower_arm_r", Vector3(-98.0, 0.0, 0.0))
			_put(p, &"upper_arm_l", Vector3(-30.0, -30.0, 6.0))
			_put(p, &"lower_arm_l", Vector3(-92.0, 0.0, 0.0))
			_plus(p, &"hips", Vector3(0.0, 0.0, -4.0))
			_plus(p, &"torso", Vector3(-3.0 + 1.5 * sin(t * 0.8), 0.0, 5.0))
			_plus(p, &"head", Vector3(0.0, 34.0 * sin(t * 0.28), 0.0))
		&"shoulder":
			# Walking with a hoe or a scythe: the haft over the right shoulder, the blade behind, the fist before the
			# shoulder; the left arm keeps its swing.
			# (the head leaves the fist on the little-finger side, AiProps.FIT: the grip's axis points forward, the head back)
			_arms(p, {r = {fist = _bd(Vector3(-3.4, 3.5, 3.2)), fwd = Vector3(-0.05, -0.35, 0.94), up = Vector3(0.0, -0.8, -0.5), pole = Vector3(-0.6, -1.0, 0.2)}})
		&"staff":
			# A walking staff in the right hand, upright beside him, its foot swung forward and leaned on by turns with the
			# step (`t`: the walk's phase): it was carried level, like a lance.
			var lean := 0.16 * sin(t)
			_arms(p, {r = {fist = _bd(Vector3(-7.2, 1.6, 4.4 + 1.2 * sin(t))), fwd = Vector3(-0.13, 0.98, 0.02 - lean), up = Vector3(0.35, 0.1, -0.9), pole = Vector3(-0.7, -1.0, -0.4)}})
		&"sack":
			# A sack over the right shoulder (AiProps "sack"): the fist before the shoulder has it by the neck, the back gives
			# to it a little, the left arm swings.
			_arms(p, {r = {fist = _bd(Vector3(-3.4, 3.9, 3.0)), fwd = Vector3(-0.05, -0.35, 0.94), up = Vector3(0.0, -0.8, -0.5), pole = Vector3(-0.6, -1.0, 0.2)}})
			_plus(p, &"torso", Vector3(4.0, 0.0, 2.0))
			_plus(p, &"head", Vector3(-3.0, 0.0, -1.5))
		&"run_play":
			_plus(p, &"upper_arm_r", Vector3(0.0, 0.0, -18.0))
			_plus(p, &"upper_arm_l", Vector3(0.0, 0.0, 18.0))
		_:
			pass
	return p


static func is_known(kind: StringName) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_known_q22(kind)
	ValleyLife.QE("resident_poses.is_known", _qt)
	return _qr


static func is_known_q22(kind: StringName) -> bool:
	return kind in [&"hammer", &"anvil", &"quench", &"stoke", &"sweep", &"sit_drink", &"sit_talk", &"stand_drink", &"sit_give", &"carry",
		&"idle_look", &"hawk", &"pack", &"kneel", &"tend", &"hoe", &"drill", &"guard", &"guard_talk", &"patrol", &"lantern", &"talk",
		&"tally", &"shoulder", &"sack", &"staff", &"run_play", &"sit", &"warm_hands", &"crouch_fire", &"lean_rest", &"mourn", &""]


# ------------------------------------------------------------------ the sick (cloud WE, docs/cloud/we/sickness.md)

const ILL_PACE := 0.72             # how fast the sick walk, against their own pace
const ILL_PALLOR := 0.55
const COUGH_EVERY_S := 7.5
const COUGH_S := 1.9


## Somebody sick, over whatever pose they have: stooped, the head down, the arms drawn in, and every few seconds a cough
## into the fist (`free_hand`: nothing in the right one). `k` 0..1: how much of it.
static func ill(p: Dictionary, t: float, free_hand := true, k := 1.0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ill_q22(p, t, free_hand, k)
	ValleyLife.QE("resident_poses.ill", _qt)
	return _qr


static func ill_q22(p: Dictionary, t: float, free_hand := true, k := 1.0) -> Dictionary:
	var c := cough_at(t) * k
	var jerk := c * absf(sin(t * 9.5))
	_plus(p, &"torso", Vector3((13.0 + 1.5 * sin(t * 1.9)) * k + 8.0 * c + 6.0 * jerk, 0.0, 1.5 * sin(t * 0.7) * k))
	_plus(p, &"head", Vector3(9.0 * k + 5.0 * c + 7.0 * jerk, 0.0, 0.0))
	_plus(p, &"upper_arm_l", Vector3(-6.0 * k, 0.0, -3.0 * k))
	if free_hand and c > 0.0:
		IdleManners._arm(p, -1, Vector3(-0.6, 6.3, 4.2), Vector3(-1.0, -0.6, 0.2), c)
	return p


## How far into a cough somebody is at `t` of their own clock (0: not coughing).
static func cough_at(t: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = cough_at_q22(t)
	ValleyLife.QE("resident_poses.cough_at", _qt)
	return _qr


static func cough_at_q22(t: float) -> float:
	var u := fposmod(t, COUGH_EVERY_S)
	return smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(COUGH_S - 0.4, COUGH_S, u))
