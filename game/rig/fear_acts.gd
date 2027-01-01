class_name FearActs
extends RefCounted
## What fear and a wound do to a person's body, laid by the animator over whatever he does (RigAnimator.fear, .hurt): so the cheap
## figure of a townsman and the fighting body he gets are the same in the same moment.
##   startled   he starts back: hands up before the breast, palms out, head drawn away, knees given
##   begs       on one knee before whoever stands over him, both hands raised and open, head bowed, trembling
##   flees      (over his run) bent forward, elbows out, and he looks back over his shoulder again and again
##   hurt       a hand pressed on the wound in his side, bent over it, as he stands, walks or kneels
## Poses in degrees, fists in the trunk's frame (RigPoseKit's board).

const KINDS: Array[StringName] = [&"startled", &"begs", &"flees"]
const COMES := {&"startled": 8.5, &"begs": 6.0, &"flees": 5.0}      # 1/s
const GOES := 5.0
const HURT_K := 6.0
const LOOKS_BACK_S := 2.3

const _START_R := {fist = Vector3(-4.6, 5.4, 5.6), fwd = Vector3(0.9, 0.25, 0.1), up = Vector3(-0.2, -0.9, -0.4), pole = Vector3(-0.9, -0.7, -0.1)}
const _START_L := {fist = Vector3(5.0, 4.2, 5.0), fwd = Vector3(-0.9, 0.25, 0.1), up = Vector3(0.2, -0.9, -0.4), pole = Vector3(0.9, -0.7, -0.1)}
const _BEG_R := {fist = Vector3(-5.4, 10.6, 4.4), fwd = Vector3(0.95, 0.1, 0.1), up = Vector3(-0.15, -0.95, -0.25), pole = Vector3(-0.9, -0.6, -0.1)}
const _BEG_L := {fist = Vector3(5.4, 11.0, 4.4), fwd = Vector3(-0.95, 0.1, 0.1), up = Vector3(0.15, -0.95, -0.25), pole = Vector3(0.9, -0.6, -0.1)}
const _HOLD_AT := Vector3(3.3, 0.8, 2.9)      # (body voxels: on the flank, before)
const _HOLD_L := {fwd = Vector3(-0.35, 0.85, 0.35), up = Vector3(0.85, 0.35, -0.4), pole = Vector3(0.9, -0.2, -0.8)}

static var _solved := {}


static func _pose(id: StringName, spec: Dictionary) -> Dictionary:
	if not _solved.has(id):
		var out := {}
		var arms := RigPoseKit.pose(spec)
		for b: StringName in arms:
			var n := String(b)
			if n.begins_with("upper_arm") or n.begins_with("lower_arm") or n.begins_with("hand") or n.begins_with("shoulder_"):
				out[b] = arms[b]
		_solved[id] = out
	return _solved[id]


static func _arms(p: Dictionary, to: Dictionary, w: float) -> void:
	for b: StringName in to:
		var was: Vector3 = p.get(b, Vector3.ZERO)
		if String(b).begins_with("shoulder_"):
			p[b] = was.lerp(to[b], w)
		else:
			var q := Quaternion.from_euler(was * (PI / 180.0)).slerp(Quaternion.from_euler((to[b] as Vector3) * (PI / 180.0)), w)
			p[b] = q.get_euler() * (180.0 / PI)


static func _add(p: Dictionary, b: StringName, v: Vector3) -> void:
	p[b] = (p.get(b, Vector3.ZERO) as Vector3) + v


## Over the pose `p` (degrees, hips_offset in metres). `w`: each kind's weight; `kneel`: the style's pose of one who yields; `going`: 0 .. 1.
static func lay(p: Dictionary, w: Dictionary, hurt: float, kneel: Dictionary, going: float, t: float) -> void:
	var f := smoothstep(0.0, 1.0, float(w.get(&"flees", 0.0))) * going
	if f > 0.001:
		_add(p, &"torso", Vector3(9.0, 0.0, 0.0) * f)
		for m: float in [-1.0, 1.0]:
			var s := "_r" if m < 0.0 else "_l"
			_add(p, StringName("upper_arm" + s), Vector3(-10.0, 0.0, 14.0 * m) * f)
			_add(p, StringName("lower_arm" + s), Vector3(-22.0, 0.0, 0.0) * f)
		var u := fposmod(t, LOOKS_BACK_S) / LOOKS_BACK_S
		var back := smoothstep(0.30, 0.46, u) * (1.0 - smoothstep(0.66, 0.84, u))
		var side := 1.0 if fposmod(t, LOOKS_BACK_S * 2.0) < LOOKS_BACK_S else -1.0
		_add(p, &"head", Vector3(-6.0, 62.0 * side * back, 0.0) * f)
		_add(p, &"torso", Vector3(0.0, 14.0 * side * back, 0.0) * f)
	var b := smoothstep(0.0, 1.0, float(w.get(&"begs", 0.0)))
	if b > 0.001:
		for k: StringName in kneel:
			if not String(k).contains("arm"):
				p[k] = (p.get(k, Vector3.ZERO) as Vector3).lerp((kneel[k] as Vector3) * (1.0 / 16.0 if k == &"hips_offset" else 1.0), b)
		_arms(p, _pose(&"begs", {r = _BEG_R, l = _BEG_L}), b)
		var shakes := Vector3(sin(t * 31.0), 0.0, sin(t * 26.0 + 1.0)) * 0.9 * b
		_add(p, &"lower_arm_r", shakes)
		_add(p, &"lower_arm_l", -shakes)
	var s := smoothstep(0.0, 1.0, float(w.get(&"startled", 0.0)))
	if s > 0.001:
		_arms(p, _pose(&"startled", {r = _START_R, l = _START_L}), s)
		_add(p, &"torso", Vector3(-11.0, 6.0, 0.0) * s)
		_add(p, &"head", Vector3(-4.0, -10.0, 4.0) * s)
	if hurt > 0.001:
		var h := smoothstep(0.0, 1.0, hurt)
		_arms(p, _pose(&"hurt", {l = _HOLD_L.merged({fist = RigPoseKit.to_board(_HOLD_AT)})}), h * (1.0 - maxf(s, b)))
		_add(p, &"torso", Vector3(19.0, 0.0, -8.0) * h)
		_add(p, &"head", Vector3(-6.0, 0.0, 4.0) * h)
