class_name PersonActs
extends RefCounted
## What a person among the foes does that no weapon's clip holds: a chain swung low all round, a rope tugged at, a swing over the
## water on a rope (the smugglers' queen, docs/cloud/db/LORDS_THREE.md). Laid over the animator's pose of the same moment
## (PersonFoe.show): `phase` 0..1 of the act, LANDS the moment its blow lands at. Fists in the trunk's frame (RigPoseKit's board).

const LANDS := 0.55
const HAS: Array[StringName] = [&"chain", &"hook_stuck", &"swings_over"]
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


static func has(clip: String) -> bool:
	return HAS.has(StringName(clip))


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


static func _bend(p: Dictionary, b: StringName, deg: Vector3, w: float) -> void:
	p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(deg * _D, w)


## Where in her turn she is, radians against her front (chain): once round with the blow. The chain flies out this way.
static func chain_turn(phase: float) -> float:
	return -TAU * smoothstep(LANDS - 0.17, LANDS + 0.2, phase)


## Where she stands in the act: `xf`, turned over her right foot as far as the chain has carried her round. (The pose's own root would
## not do: a body with one is in the air, its feet are not planted.)
const HEEL := Vector3(-0.193, 0.0, -0.031)
static func placed(xf: Transform3D, clip: StringName, phase: float) -> Transform3D:
	if clip != &"chain":
		return xf
	var b := Basis(Vector3.UP, chain_turn(phase))
	return xf * Transform3D(b, HEEL - b * HEEL)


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
