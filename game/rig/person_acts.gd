class_name PersonActs
extends RefCounted
## What a person among the foes does that no weapon's clip holds: a chain swung low all round, a rope tugged at, a swing over the
## water on a rope (the smugglers' queen, docs/cloud/db/LORDS_THREE.md). Laid over the animator's pose of the same moment
## (PersonFoe.show): `phase` 0..1 of the act, LANDS the moment its blow lands at. Fists in the trunk's frame (RigPoseKit's board).

const LANDS := 0.55
const HAS: Array[StringName] = [&"chain", &"hook", &"hook_stuck", &"swings_over", &"sits", &"gets_up", &"wades", &"hangs", &"pulled_up", &"lets_go"]
const CALLED := {&"taken_out": &"pulled_up", &"sinks": &"lets_go"}      # what the hall calls it (docs/cloud/db/LORDS_THREE.md): what is drawn
## These go on until something else is shown: they come over what was before in so many seconds, not by the phase.
const HELD_IN := {&"sits": 0.0, &"wades": 0.35, &"hangs": 0.3}
const _D := PI / 180.0

## chain: how it lies at her side, drawn back, let fly and followed through.
const _CHAIN_BACK := {fist = Vector3(8.4, 1.6, -2.6), fwd = Vector3(0.3, -0.5, -0.8), up = Vector3(-0.6, 0.6, -0.5), pole = Vector3(0.6, -0.2, -0.8)}
const _CHAIN_OUT := {fist = Vector3(8.8, 2.4, 4.2), fwd = Vector3(0.8, -0.35, 0.5), up = Vector3(-0.5, 0.2, -0.85), pole = Vector3(0.8, -0.4, -0.4)}
const _BLADE_ASIDE := {fist = Vector3(-8.2, 4.4, -0.6), fwd = Vector3(-0.35, 0.75, -0.55), up = Vector3(0.3, -0.4, -0.85), pole = Vector3(-0.7, -0.5, -0.5)}
## hook_stuck: both fists on the rope, the left before, the right at her hip.
const _TUG_L := {fist = Vector3(1.4, 3.0, 6.6), fwd = Vector3(0.0, 0.2, 1.0), up = Vector3(0.5, 0.8, -0.2), pole = Vector3(0.9, -0.6, -0.3)}
const _TUG_R := {fist = Vector3(-3.6, 1.0, 3.2), fwd = Vector3(0.25, 0.25, 0.95), up = Vector3(-0.4, 0.8, -0.3), pole = Vector3(-0.9, -0.2, -0.7)}
## swings_over: right over left on the rope before her face.
const _HANG_R := {fist = Vector3(-0.8, 12.0, 4.2), fwd = Vector3(0.0, 1.0, 0.1), up = Vector3(-0.3, -0.1, -0.95), pole = Vector3(-0.9, -0.3, 0.2)}
const _HANG_L := {fist = Vector3(0.8, 9.4, 4.8), fwd = Vector3(0.0, 1.0, 0.1), up = Vector3(0.3, -0.1, -0.95), pole = Vector3(0.9, -0.6, 0.1)}

## hook: whirled over her head, drawn back, let fly; the left hand has the coil.
const _WHIRL := {fist = Vector3(-4.4, 10.6, 1.2), fwd = Vector3(0.1, 0.9, 0.4), up = Vector3(-0.3, 0.4, -0.85), pole = Vector3(-0.95, 0.1, 0.0)}
const _THROW_BACK := {fist = Vector3(-6.2, 9.4, -1.6), fwd = Vector3(0.0, 0.9, -0.3), up = Vector3(-0.2, -0.3, -0.9), pole = Vector3(-0.95, 0.0, -0.3)}
const _THROWN := {wrist = Vector3(-3.0, 8.4, 7.4), out = Vector3(-0.2, 0.9, 0.4), pole = Vector3(-0.8, -0.7, 0.0)}      # the arm long after it, the hand open
const _COIL := {fist = Vector3(3.6, 1.4, 3.4), fwd = Vector3(-0.3, 0.3, 0.9), up = Vector3(0.4, 0.8, -0.3), pole = Vector3(0.9, -0.4, -0.5)}
## By the wrist, the hands empty: over a book on the table, on a quay's edge, up to a shelf, down to the sandglass.
const _READS_R := {wrist = Vector3(-3.0, 5.3, 4.2), out = Vector3(-0.2, 1.0, 0.0), pole = Vector3(-0.8, -0.7, -0.1)}
const _READS_L := {wrist = Vector3(3.0, 5.3, 4.2), out = Vector3(0.2, 1.0, 0.0), pole = Vector3(0.8, -0.7, -0.1)}
const _LEAF_R := {wrist = Vector3(0.6, 5.8, 4.4), out = Vector3(-0.3, 1.0, 0.2), pole = Vector3(-0.8, -0.6, 0.0)}
const _SHUT_R := {wrist = Vector3(-1.2, 5.6, 4.3), out = Vector3(-0.8, 0.5, 0.0), pole = Vector3(-0.8, -0.7, -0.1)}
const _SHUT_L := {wrist = Vector3(1.2, 5.6, 4.3), out = Vector3(0.8, 0.5, 0.0), pole = Vector3(0.8, -0.7, -0.1)}
const _SHELF_R := {wrist = Vector3(-4.4, 12.0, 2.6), out = Vector3(-0.8, 0.3, -0.5), pole = Vector3(-0.9, -0.3, 0.0)}
const _GLASS_L := {wrist = Vector3(4.4, 1.6, 3.8), out = Vector3(0.7, 0.7, 0.0), pole = Vector3(0.8, -0.4, -0.5)}
const _SIDE_R := {wrist = Vector3(-6.4, 0.6, 1.0), out = Vector3(-1.0, 0.1, 0.0), pole = Vector3(-0.6, -0.3, -0.8)}
const _SIDE_L := {wrist = Vector3(6.4, 0.6, 1.0), out = Vector3(1.0, 0.1, 0.0), pole = Vector3(0.6, -0.3, -0.8)}
const _EDGE_R := {wrist = Vector3(-2.2, 5.7, 4.0), out = Vector3(0.0, 1.0, 0.1), pole = Vector3(-0.9, -0.1, 0.3)}
const _EDGE_L := {wrist = Vector3(1.4, 5.7, 4.4), out = Vector3(0.0, 1.0, 0.1), pole = Vector3(0.9, -0.1, 0.3)}
const _PRESS_R := {wrist = Vector3(-4.6, 0.6, 3.2), out = Vector3(-0.3, 0.6, 0.7), pole = Vector3(-0.8, 0.1, -0.7)}
const _PRESS_L := {wrist = Vector3(4.6, 0.6, 3.2), out = Vector3(0.3, 0.6, 0.7), pole = Vector3(0.8, 0.1, -0.7)}
const _CLUTCH_R := {wrist = Vector3(-3.4, 9.6, 3.6), out = Vector3(-0.4, 0.3, -0.8), pole = Vector3(-0.9, -0.3, 0.1)}
const _CLUTCH_L := {wrist = Vector3(3.8, 10.4, 2.8), out = Vector3(0.4, 0.3, -0.8), pole = Vector3(0.9, -0.3, 0.1)}
## The quay's edge (m over her feet as she hangs), how far she hangs under her standing height, how far in she is drawn.
const EDGE_H := 1.0
const HANGS_M := 0.06
const PULLED_IN := 0.55
const KNEELS_M := 0.34           # on the stone she is on her knee: so much lower than her drawn up legs alone would leave her
const SINKS_M := 1.7


static func has(clip: String) -> bool:
	return HAS.has(drawn(clip))


static func drawn(clip: String) -> StringName:
	return CALLED.get(StringName(clip), StringName(clip))


static func _bell(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


static func _arms(p: Dictionary, r: Dictionary, l: Dictionary, w: float) -> void:
	var a := RigPoseKit.pose({r = r, l = l})
	for b: StringName in a:
		var s := String(b)
		if s.begins_with("shoulder_"):
			p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp((a[b] as Vector3) / 16.0, w)
		elif s.begins_with("upper_arm") or s.begins_with("lower_arm") or s.begins_with("hand"):
			var q := Quaternion.from_euler(p.get(b, Vector3.ZERO) as Vector3).slerp(Quaternion.from_euler((a[b] as Vector3) * _D), w)
			p[b] = q.get_euler()
	p.erase(&"gear_ik")


## Between two specs of one arm (k 0 the first, 1 the second).
static func _mix(side: String, a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	return RigPoseKit.mix(RigPoseKit.canon({side: a}), RigPoseKit.canon({side: b}), clampf(k, 0.0, 1.0))[side]


static func _off_the_ground(p: Dictionary) -> void:
	for k: StringName in [&"step", &"step_w", &"foot_turn", &"foot_lift"]:
		p.erase(k)
	p[&"plant"] = Vector3(0.0, 0.08, 0.0)


## Both legs, degrees: thigh, knee, foot; `apart` how much the left differs from the right.
static func _legs(p: Dictionary, thigh: float, knee: float, toe: float, apart: float, w: float) -> void:
	for sd: String in ["r", "l"]:
		var o := apart if sd == "l" else -apart
		_bend(p, StringName("upper_leg_" + sd), Vector3(thigh + o, 0.0, -3.0 if sd == "r" else 3.0), w)
		_bend(p, StringName("lower_leg_" + sd), Vector3(maxf(knee - o * 0.8, 0.0), 0.0, 0.0), w)
		_bend(p, StringName("foot_" + sd), Vector3(toe, 0.0, 0.0), w)


static func _sink(p: Dictionary, by: Vector3) -> void:
	p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + by


static func _bend(p: Dictionary, b: StringName, deg: Vector3, w: float) -> void:
	p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(deg * _D, w)


## Where in her turn she is, radians against her front (chain): once round, her front where she aims as the blow lands, for the chain
## flies out this way; its pull carries her on past that, and she turns back.
const CHAIN_ROUND := 0.36          # of the act: the turn before the blow ...
const CHAIN_PAST := 0.4            # ... and the pull after it
static func chain_turn(phase: float) -> float:
	var x := clampf((phase - (LANDS - CHAIN_ROUND)) / CHAIN_ROUND, 0.0, 1.0)
	var u := clampf((phase - LANDS) / CHAIN_PAST, 0.0, 1.0)
	return -TAU * x * x * (1.7 - 0.7 * x) - TAU * 1.3 * CHAIN_PAST / CHAIN_ROUND * u * pow(1.0 - u, 4.0)


## Where she stands in the act: `xf`, turned over her right foot as far as the chain has carried her round. (The pose's own root would
## not do: a body with one is in the air, its feet are not planted.)
const HEEL := Vector3(-0.193, 0.0, -0.031)
static func placed(xf: Transform3D, clip: StringName, phase: float) -> Transform3D:
	match clip:
		&"pulled_up":            # over the edge and in upon the quay: at the end she stands there
			return xf * Transform3D(Basis(), Vector3(0.0, EDGE_H * smoothstep(0.08, 0.72, phase) - KNEELS_M * pow(kneels(phase) * (1.0 - smoothstep(0.62, 0.95, phase)), 1.7) * smoothstep(0.42, 0.6, phase), PULLED_IN * smoothstep(0.45, 0.95, phase)))
		&"lets_go":
			return xf * Transform3D(Basis(), Vector3(0.0, -SINKS_M * pow(smoothstep(0.18, 1.15, phase), 1.3) / pow(smoothstep(0.18, 1.15, 1.0), 1.3), -0.25 * smoothstep(0.1, 0.6, phase)))
	if clip != &"chain":
		return xf
	var b := Basis(Vector3.UP, chain_turn(phase))
	return xf * Transform3D(b, HEEL - b * HEEL)


## How far her legs are drawn up under her as she comes over the edge (pulled_up).
static func kneels(phase: float) -> float:
	return _bell(phase, 0.3, 0.62, 0.68, 0.96)


## Lays `clip` at `phase` over the pose `p` (radians, as evaluate() gives it); `t` seconds, for what goes on in a held one.
static func lay(p: Dictionary, clip: StringName, phase: float, t: float) -> void:
	match clip:
		&"chain":
			var w := _bell(phase, 0.0, 0.14, 0.88, 1.0)
			var out := smoothstep(LANDS - 0.17, LANDS - 0.04, phase)
			var deep := _bell(phase, 0.0, 0.3, 0.8, 1.0)
			_arms(p, _BLADE_ASIDE, RigPoseKit.mix(RigPoseKit.canon({l = _CHAIN_BACK}), RigPoseKit.canon({l = _CHAIN_OUT}), out)["l"], w)
			_bend(p, &"torso", Vector3(26.0, lerpf(34.0, -16.0, out), lerpf(0.0, -8.0, out)), w)
			_bend(p, &"head", Vector3(-20.0, lerpf(-30.0, 10.0, out), 0.0), w)
			p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(0.0, -0.17 * deep, 0.0)
			p[&"plant"] = Vector3(1.0, 0.3, 0.0)
			p[&"feet"] = Vector3(1.6, 1.0, 16.0)
			var by := chain_turn(phase)
			p[&"foot_turn"] = Vector3.ZERO                                                       # (the turn itself: placed())
			p[&"foot_lift"] = Vector3(0.0, 0.07 * sin(PI * clampf(by / -TAU, 0.0, 1.0)), 0.0)      # (round on the ball of the right foot)
		&"hook_stuck":
			var w := _bell(phase, 0.0, 0.08, 0.94, 1.0)
			var pull := pow(0.5 + 0.5 * sin(t * TAU / 0.8), 2.0)                                  # she sets herself, and heaves
			var l := _TUG_L.duplicate()
			var r := _TUG_R.duplicate()
			l.fist = (l.fist as Vector3) + Vector3(0.0, -0.4, -1.1) * pull
			r.fist = (r.fist as Vector3) + Vector3(-0.3, 0.1, -1.3) * pull
			_arms(p, r, l, w)
			_bend(p, &"torso", Vector3(lerpf(4.0, -20.0, pull), -10.0, 0.0), w)
			_bend(p, &"head", Vector3(lerpf(2.0, 16.0, pull), 8.0, 4.0 * sin(t * 9.0) * pull), w)
			p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(0.0, -0.10 - 0.05 * pull, -0.05 - 0.07 * pull) * w
			p[&"plant"] = Vector3(1.0, 0.3, 0.0)
			p[&"feet"] = Vector3(1.2, -5.0 * w, 18.0)                                               # the left foot braced before her
		&"swings_over":
			var w := _bell(phase, 0.0, 0.14, 0.8, 1.0)
			var air := _bell(phase, 0.03, 0.2, 0.72, 0.95)
			_arms(p, _HANG_R, _HANG_L, w)
			var way := lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, phase))                                  # behind the rope's foot, then before it
			_bend(p, &"torso", Vector3(6.0 - 10.0 * way, 0.0, 0.0), w)
			_bend(p, &"head", Vector3(-8.0 + 8.0 * way, 0.0, 0.0), w)
			for k: StringName in [&"step", &"step_w", &"foot_turn", &"foot_lift"]:
				p.erase(k)
			var on := p.get(&"plant", Vector3(1.0, 0.08, 0.0)) as Vector3
			p[&"plant"] = Vector3(on.x * (1.0 - smoothstep(0.0, 0.5, air)), on.y, on.z)
			var tuck := lerpf(74.0, 42.0, smoothstep(0.55, 0.88, phase))                               # knees up, and down for the quay
			for sd: String in ["r", "l"]:
				var o := 1.0 if sd == "r" else 0.86
				_bend(p, StringName("upper_leg_" + sd), Vector3(-tuck * o, 0.0, -4.0 if sd == "r" else 4.0), air)
				_bend(p, StringName("lower_leg_" + sd), Vector3(tuck * 1.15 * o, 0.0, 0.0), air)
				_bend(p, StringName("foot_" + sd), Vector3(14.0, 0.0, 0.0), air)
			p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(0.0, -0.16 * _bell(phase, 0.86, 0.95, 0.96, 1.0), 0.0)
		&"hook":
			var w := _bell(phase, 0.0, 0.18, 0.82, 1.0)
			var back := smoothstep(0.30, 0.42, phase)
			var out := smoothstep(LANDS - 0.12, LANDS, phase)
			_arms(p, _mix("r", _mix("r", _WHIRL, _THROW_BACK, back), _THROWN, out), _COIL, w)
			# Twice round over her head, from the elbow and the wrist (on the solved arm: solved anew each tick the elbow leapt).
			var by := TAU * 2.0 * phase / 0.42
			var round_ := Vector3(sin(by), 0.0, cos(by)) * _bell(phase, 0.06, 0.16, 0.30, 0.42) * _D
			for q: Array in [[&"upper_arm_r", 7.0], [&"lower_arm_r", 16.0], [&"hand_r", 18.0]]:
				p[q[0]] = (p[q[0]] as Vector3) + round_ * float(q[1])
			_bend(p, &"torso", Vector3(lerpf(-6.0, 20.0, out), lerpf(lerpf(-8.0, -26.0, back), 20.0, out), 0.0), w)
			_bend(p, &"head", Vector3(lerpf(2.0, -14.0, out), lerpf(lerpf(8.0, 26.0, back), -18.0, out), 0.0), w)
			_sink(p, Vector3(0.0, -0.06 - 0.05 * out, lerpf(-0.05, 0.09, out)) * w)
			p[&"plant"] = Vector3(1.0, 0.3, 0.0)
			p[&"feet"] = Vector3(1.2, -5.0 * w, 18.0)                                                   # (as hook_stuck stands, which follows)
		&"sits":                                                                                      # (the seat: PersonFoe, anim.sit)
			var leaf := fposmod(t, 6.5)
			var turn := _bell(leaf, 4.6, 5.1, 5.5, 6.1)
			_arms(p, _mix("r", _READS_R, _LEAF_R, turn), _READS_L, 1.0)
			var line := 5.0 * (0.5 - fposmod(t, 1.3) / 1.3) * (1.0 - turn)                            # the eyes go along the lines, the head hardly
			_bend(p, &"torso", Vector3(13.0, 0.0, 0.0), 1.0)
			_bend(p, &"head", Vector3(24.0, line, 0.0), 1.0)
		&"gets_up":
			var shut := smoothstep(0.0, 0.14, phase)
			var up := smoothstep(0.16, 0.36, phase)
			var shelf := _bell(phase, 0.22, 0.44, 0.52, 0.66)
			var glass := _bell(phase, 0.50, 0.66, 0.74, 0.88)
			var w := 1.0 - smoothstep(0.84, 1.0, phase)
			var r := _mix("r", _mix("r", _READS_R, _SHUT_R, shut), _SIDE_R, smoothstep(0.5, 0.68, phase))
			var l := _mix("l", _mix("l", _READS_L, _SHUT_L, shut), _SIDE_L, up)
			_arms(p, _mix("r", r, _SHELF_R, shelf), _mix("l", l, _GLASS_L, glass), w)
			_bend(p, &"torso", Vector3(lerpf(13.0, 24.0, _bell(phase, 0.12, 0.2, 0.24, 0.36)) * (1.0 - shelf) * (1.0 - up * 0.8) + 8.0 * glass, -14.0 * shelf + 16.0 * glass, 0.0), w)
			_bend(p, &"head", Vector3(lerpf(24.0, 0.0, up) - 16.0 * shelf + 18.0 * glass, -12.0 * shelf + 14.0 * glass, 0.0), w)
		&"wades":                                                                                     # knee-deep: the arms out over the water, each step pulled up
			var w := smoothstep(0.0, HELD_IN[&"wades"], t)
			_bend(p, &"torso", Vector3(9.0, 0.0, 0.0), w * 0.7)
			for sd: String in ["r", "l"]:
				var side := -1.0 if sd == "r" else 1.0
				var arm := StringName("upper_arm_" + sd)
				p[arm] = (p.get(arm, Vector3.ZERO) as Vector3) + Vector3(0.0, 0.0, side * 24.0 * _D * w)
				_bend(p, StringName("lower_arm_" + sd), Vector3(-34.0, 0.0, 0.0), 0.6 * w)
				var step := StringName("step_" + sd)
				if p.has(step):                                                                       # (step: along, up, foot; VoxelRig.walk_legs)
					var q := p[step] as Vector3
					p[step] = Vector3(q.x, q.y * (1.0 + 1.6 * w), q.z)
		&"hangs", &"pulled_up", &"lets_go":
			var pulled := phase if clip == &"pulled_up" else 0.0
			var lost := phase if clip == &"lets_go" else 0.0
			var in_ := smoothstep(0.0, HELD_IN[&"hangs"], t) if clip == &"hangs" else 1.0
			_off_the_ground(p)
			var drop := HANGS_M * (1.0 - smoothstep(0.1, 0.6, pulled))
			_sink(p, Vector3(0.0, -drop + 0.012 * sin(t * TAU / 1.7) * (1.0 - pulled), 0.0) * in_)
			var press := smoothstep(0.05, 0.38, pulled)
			var out := smoothstep(0.62, 0.95, pulled)
			var slip := smoothstep(0.0, 0.3, lost)
			var r := _mix("r", _mix("r", _EDGE_R, _PRESS_R, press), _CLUTCH_R, slip)
			var l := _mix("l", _mix("l", _EDGE_L, _PRESS_L, press), _CLUTCH_L, smoothstep(0.08, 0.4, lost))
			_arms(p, r, l, in_ * (1.0 - out))
			var tired := 5.0 * sin(t * TAU / 1.7)
			_bend(p, &"torso", Vector3(lerpf(12.0, 42.0, _bell(pulled, 0.1, 0.42, 0.55, 0.9)) * (1.0 - slip) - 10.0 * slip, 6.0 * (1.0 - press), 0.0), in_ * (1.0 - out))
			_bend(p, &"head", Vector3(lerpf(-20.0 + tired, -30.0, press) - 8.0 * slip, 0.0, 5.0 * (1.0 - press)), in_ * (1.0 - out))
			var kick := 9.0 * sin(t * TAU / 2.3) * (1.0 - press) + 16.0 * sin(t * TAU / 0.9) * _bell(lost, 0.05, 0.2, 0.55, 0.9)
			var kneel := kneels(pulled)
			_legs(p, lerpf(6.0, -96.0, kneel), lerpf(22.0, 104.0, kneel), lerpf(38.0, 10.0, kneel), kick, in_ * (1.0 - out))
			if clip == &"pulled_up":                                                                   # one foot, then the other, on the stone
				p[&"plant"] = Vector3(smoothstep(0.86, 1.0, pulled), 0.08, 0.0)
