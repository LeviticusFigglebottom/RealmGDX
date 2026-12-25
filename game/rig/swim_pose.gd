class_name SwimPose
extends RefCounted
## A body in the water (lane prod-motion): where the hands go and what the legs do through one stroke, and how the trunk
## lies. RigAnimator._swim_layer weighs the ways of swimming against each other and hands the sum here; RigActor owns the
## stroke's clock, because the push of the stroke is felt in the speed.
##
## Wrists are RigPoseKit's targets in the trunk's own frame (voxels; x out to the arm's own side, y toward the head, z out of
## the chest), so a trunk that lies flat carries its stroke with it: y is then ahead and z is down. One turn of the clock
## (0..1) is one breast stroke, or one stroke of each arm of the crawl, or two sweeps of the hands of one who treads water.

## Breast stroke: out, round and in under the chest, then ahead together; a kick behind them, and a glide as long as both.
const BREAST: Array[Vector4] = [Vector4(0.0, 2.3, 15.0, 3.6), Vector4(0.13, 6.4, 13.8, 4.4), Vector4(0.27, 9.6, 8.4, 5.2),
	Vector4(0.38, 5.8, 4.2, 5.8), Vector4(0.46, 2.6, 6.0, 5.8), Vector4(0.57, 1.9, 11.4, 5.2), Vector4(0.67, 2.3, 15.0, 3.6)]
## The crawl, one arm: it goes in all but straight ahead of the shoulder at 0, reaches on, pulls down and back beneath him as far
## as the hip, and comes over the water with the elbow high until it is stretched again.
const CRAWL: Array[Vector4] = [Vector4(0.0, 4.6, 15.4, 2.6), Vector4(0.10, 4.2, 15.0, 3.8), Vector4(0.29, 4.8, 8.4, 7.0),
	Vector4(0.44, 4.0, 1.6, 6.2), Vector4(0.56, 6.0, -2.6, 1.8), Vector4(0.68, 8.6, 1.6, -1.2), Vector4(0.80, 7.6, 8.6, -2.0), Vector4(0.92, 5.6, 14.6, 0.2)]
## Upright and going backwards: both palms push the water away before the chest, part, and come home at the sides.
const AWAY: Array[Vector4] = [Vector4(0.0, 4.2, 5.4, 4.6), Vector4(0.30, 4.6, 7.0, 8.4), Vector4(0.52, 8.6, 5.2, 7.4), Vector4(0.78, 8.4, 3.2, 3.6)]
## The frog's kick: thigh ahead of the trunk's line, legs apart, knee (degrees).
const FROG: Array[Vector4] = [Vector4(0.0, 2.0, 3.0, 5.0), Vector4(0.30, -2.0, 4.0, 14.0), Vector4(0.45, -42.0, 17.0, 104.0),
	Vector4(0.53, -34.0, 30.0, 74.0), Vector4(0.62, -4.0, 20.0, 12.0), Vector4(0.72, 4.0, 4.0, 4.0)]
const ENTERS_BREAST: Array[float] = [0.55]           # the clock when the hands go in ahead
const ENTERS_CRAWL: Array[float] = [0.0, 0.5]        # ... the left, the right


## The value on a closed ring of keys (x = when) at `u`, without a corner.
static func ring(keys: Array[Vector4], u: float) -> Vector3:
	var n := keys.size()
	u = fposmod(u, 1.0)
	var i := n - 1
	while i > 0 and keys[i].x > u:
		i -= 1
	var a := keys[i]
	var b := keys[(i + 1) % n]
	var pre := keys[(i - 1 + n) % n]
	var post := keys[(i + 2) % n]
	var span := fposmod(b.x - a.x, 1.0)
	var f := fposmod(u - a.x, 1.0) / maxf(span, 1e-4)
	var va := Vector3(a.y, a.z, a.w)
	var vb := Vector3(b.y, b.z, b.w)
	var ma := (vb - Vector3(pre.y, pre.z, pre.w)) * span / maxf(span + fposmod(a.x - pre.x, 1.0), 1e-4)
	var mb := (Vector3(post.y, post.z, post.w) - va) * span / maxf(span + fposmod(post.x - b.x, 1.0), 1e-4)
	var f2 := f * f
	var f3 := f2 * f
	return va * (2.0 * f3 - 3.0 * f2 + 1.0) + ma * (f3 - 2.0 * f2 + f) + vb * (3.0 * f2 - 2.0 * f3) + mb * (f3 - f2)


## The same on a ring of `turns` turns.
static func bump_in(u: float, at: float, wide: float, turns: float) -> float:
	var d := absf(fposmod(u - at + turns * 0.5, turns) - turns * 0.5)
	return 0.5 + 0.5 * cos(PI * minf(d / wide, 1.0))


static func bump(u: float, at: float, wide: float) -> float:
	var d := absf(fposmod(u - at + 0.5, 1.0) - 0.5)
	return 0.5 + 0.5 * cos(PI * minf(d / wide, 1.0))


## What the stroke gives him at `u`, 1 over a whole turn: the pull, the kick, and the long glide between.
static func push(u: float, crawl: float) -> float:
	return lerpf(0.747 + 0.55 * bump(u, 0.31, 0.16) + 1.10 * bump(u, 0.62, 0.15), 1.0 + 0.10 * cos(u * TAU * 2.0 - 2.4), crawl)


## Nothing holds him any more: face down, the back uppermost, arms and legs hanging from it and moved by the water alone.
## `lies` 1 when the bed has him: flat on it.
static func limp(t: float, lies: float) -> Dictionary:
	var a := sin(t * 0.9)
	var b := sin(t * 0.7 + 1.3)
	var out := {}
	for side: float in [1.0, -1.0]:
		var sfx := "_l" if side > 0.0 else "_r"
		var w := (a if side > 0.0 else b) * (1.0 - lies)
		out[StringName("upper_arm" + sfx)] = Vector3(lerpf(-74.0 + 9.0 * w, -28.0 - 14.0 * side, lies), 0.0, side * lerpf(26.0 + 6.0 * w, 48.0, lies))
		out[StringName("lower_arm" + sfx)] = Vector3(lerpf(-30.0 - 7.0 * w, -22.0, lies), 0.0, 0.0)
		out[StringName("hand" + sfx)] = Vector3(lerpf(22.0, 4.0, lies), 0.0, 0.0)
		out[StringName("upper_leg" + sfx)] = Vector3(lerpf(-34.0 + 5.0 * w, 2.0, lies), 0.0, side * lerpf(9.0, 12.0, lies))
		out[StringName("lower_leg" + sfx)] = Vector3(lerpf(30.0 - 6.0 * w, 6.0, lies), 0.0, 0.0)
		out[StringName("foot" + sfx)] = Vector3(30.0, 0.0, 0.0)
	out[&"hips"] = Vector3(lerpf(66.0 + 3.0 * a, 87.0, lies), 0.0, 5.0 * b * (1.0 - lies))
	out[&"torso"] = Vector3(lerpf(12.0 + 2.0 * a, 0.0, lies), 0.0, 0.0)
	out[&"head"] = Vector3(lerpf(26.0, 4.0, lies), lerpf(4.0 * b, 34.0, lies), 0.0)
	return out


## One who goes under: the head thrown back for the mouth to stay up, the arms wide and beating the water one after the other,
## the trunk thrown from side to side, the legs running on nothing. `beat` the arms' clock (a turn is one blow of each), `fade` 0 at
## first .. 1 at the end of his strength, `gone` nothing is left: the arms float up over him, the head falls. `deep` 0 his face
## is up .. 1 he is a head under: then the hands reach a little higher, but still one after the other.
const BEAT_HITS := 0.34                              # of its turn: the left hand strikes the water; the right half a turn later
const BEAT: Array[Vector4] = [Vector4(0.0, 9.0, 19.0, 6.2), Vector4(0.18, 11.2, 14.4, 9.8), Vector4(0.34, 12.0, 7.4, 10.0),
	Vector4(0.54, 11.4, 4.0, 7.0), Vector4(0.74, 9.6, 7.4, 4.4), Vector4(0.89, 8.6, 15.2, 4.8)]


static func beating(beat: float, t: float, fade: float, gone: float, deep: float) -> Dictionary:
	var spec := {}
	var out := {}
	var hard := 1.0 - 0.45 * fade
	for side: float in [1.0, -1.0]:
		var left := side > 0.0
		var u := beat + (0.0 if left else 0.5)
		var m := Vector3(side, 1.0, 1.0)
		var wrist := ring(BEAT, u)
		wrist = Vector3(10.2, 9.0, 7.6).lerp(wrist, hard)
		wrist = wrist.lerp(Vector3(6.6, 19.6, 5.6) + Vector3(1.6, 1.8, 1.4) * sin(u * TAU), deep * lerpf(0.10, 0.28, fade))
		var w := sin(t * 0.8 + side)
		wrist = wrist.lerp(Vector3(8.4 + 0.8 * w, 17.4 + 0.9 * w, 5.4), gone)
		var palm := Vector3(0.15, 1.0, 0.25).lerp(Vector3(0.0, 0.3, -1.0), deep).lerp(Vector3(0.3, 0.6, -0.7), gone).normalized()
		spec["l" if left else "r"] = {wrist = wrist * m, out = palm * m * side, pole = Vector3(1.0, -0.35, -0.5).normalized() * m}
		var e := (beat * 1.5 + (0.0 if left else 0.5)) * TAU
		var leg := Vector3(-30.0 + 27.0 * hard * sin(e), 9.0, 40.0 + 28.0 * hard * cos(e))
		leg = leg.lerp(Vector3(-20.0 + 5.0 * w, 8.0, 30.0 - 6.0 * w), gone)
		var sfx := "_l" if left else "_r"
		out[StringName("upper_leg" + sfx)] = Vector3(leg.x, 0.0, leg.y * side)
		out[StringName("lower_leg" + sfx)] = Vector3(maxf(leg.z, 2.0), 0.0, 0.0)
		out[StringName("foot" + sfx)] = Vector3(24.0, 0.0, 0.0)
	out.merge(RigPoseKit.pose(spec))
	var throw := sin(beat * TAU) * hard * (1.0 - gone)
	out[&"hips"] = Vector3(lerpf(-13.0, 30.0 + 4.0 * sin(t * 0.7), gone), 9.0 * throw, 5.0 * throw)
	out[&"torso"] = Vector3(lerpf(-9.0 + 5.0 * cos(beat * TAU * 2.0) * hard, 10.0, gone), 10.0 * throw, 7.0 * throw)
	out[&"head"] = Vector3(lerpf(-34.0 - 8.0 * deep, 24.0, gone), -14.0 * throw + 6.0 * gone * sin(t * 0.6), -6.0 * throw)
	return out


## The whole pose in degrees. `u` the clock, `t` seconds; weights 0..1: `flat` he lies and strokes (else he treads water),
## `crawl` the fast stroke, `back` he goes backwards, `spent` tired or short of breath, `drown` no breath left.
## `turn` which of three turns of the clock this is (the crawl breathes at every third stroke, now left, now right), `eyes` 1
## when he looks out of his own eyes: treading water his hands then come far enough ahead to be seen now and then.
## `pitch` how far the trunk lies forward, `bank` into the turn, `under` under the water.
static func pose(u: float, t: float, flat: float, crawl: float, back: float, spent: float, drown: float, pitch: float, bank: float, under: float, turn := 0, eyes := 0.0) -> Dictionary:
	var still := 1.0 - flat
	var br := sin(t * lerpf(1.7, 4.2, spent))
	var spec := {}
	var legs := {}
	var roll := cos(u * TAU) * 24.0 * crawl * flat           # the shoulder of the arm that reaches goes down with it
	for side: float in [1.0, -1.0]:
		var left := side > 0.0
		var v := u if left else u + 0.5
		# the arms
		var frog := ring(BREAST, u)
		frog += Vector3(0.9, 0.0, -1.8) * eyes * smoothstep(8.0, 13.0, frog.y)      # (his own eyes stand high over short arms)
		var over := ring(CRAWL, v)
		var seen := eyes * bump(v, 0.02, 0.26)                # ... and the arm that reaches comes from below his face, not across it
		over += Vector3(-0.8, 0.0, -0.8) * seen
		var c := u * TAU * 2.0 + (0.0 if left else 0.5)
		# low and to the sides, out and in, a flat eight; the palm leans into each sweep
		var hard := 1.0 + 0.7 * spent                        # tired he works for it: wider sweeps that press down
		var scull := Vector3(10.4 + 2.2 * hard * sin(c), 0.9 + (0.5 + 1.6 * spent) * cos(c * 2.0) + 0.3 * br, 2.6 + 1.8 * hard * cos(c))
		var fore := bump(u * 0.5 + 0.5 * float(turn % 2) + (0.0 if left else 0.5), 0.5, 0.42)
		scull = scull.lerp(Vector3(6.4 + 2.0 * sin(c), 7.4, 8.0), eyes * fore)
		scull = scull.lerp(ring(AWAY, u), back)
		var claw := Vector3(5.6 + 1.6 * cos(v * TAU), 5.5 + 6.0 * sin(v * TAU * 2.0), 5.4 + 1.4 * sin(v * TAU))
		scull = scull.lerp(claw, drown)
		var wrist := scull.lerp(frog.lerp(over, crawl), flat)
		var lifted := smoothstep(0.5, -1.2, over.z)            # the hand is out of the water, the elbow above it
		var out := Vector3(0.45 * cos(c), 1.0, 0.1).lerp(Vector3(0.1, 0.35, -1.0), back).lerp(Vector3(0.0, 0.5, -0.5), drown)
		var out_frog := Vector3(0.1, 0.1, -1.0).lerp(Vector3(0.7, 0.7, 0.3), bump(u, 0.36, 0.2))
		var out_over := Vector3(0.1, 0.5, -0.9).lerp(Vector3(0.9, 0.1, -0.4), lifted)
		out = out.lerp(out_frog.lerp(out_over, crawl), flat).normalized()
		var tuck := bump(u, 0.62, 0.26)                      # forward side by side: the elbows under the forearms, not out
		var pole := Vector3(0.7, -1.0, -0.6).lerp(Vector3(1.0, 0.15, -0.55).lerp(Vector3(0.12, -0.7, 0.8), tuck).lerp(Vector3(0.8, 0.0, lerpf(-0.6, -1.2, lifted)).lerp(Vector3(0.35, -0.6, 0.8), seen), crawl), flat).normalized()
		var m := Vector3(side, 1.0, 1.0)
		# (RigPoseKit's `out` is the bone's own x: the back of the left hand, the palm of the right)
		spec["l" if left else "r"] = {wrist = wrist * m, out = out * m * side, pole = pole * m}
		# the legs
		var e := (u + (0.0 if left else 0.5)) * TAU             # treading: one leg after the other, slowly, the knee trailing the thigh
		var tread := Vector3(-17.0 + 23.0 * sin(e), 5.0 + 2.0 * cos(e), 30.0 + 20.0 * cos(e))
		tread = tread.lerp(Vector3(-52.0 + 16.0 * sin(e), 9.0, 46.0 + 30.0 * cos(e)), back)
		tread = tread.lerp(Vector3(-24.0 + 17.0 * sin(e * 2.0), 5.0, 22.0 + 14.0 * cos(e * 2.0)), drown)
		var beat := (u * 3.0 + (0.0 if left else 0.5)) * TAU
		var flutter := Vector3(-5.0 + 11.0 * sin(beat), 3.0, 11.0 + 8.0 * cos(beat))
		var leg := tread.lerp(ring(FROG, u).lerp(flutter, crawl), flat)
		var toes := lerpf(34.0 - 48.0 * bump(u, 0.48, 0.16), 34.0, crawl)      # drawn up for the kick, pointed behind it
		var sfx := "_l" if left else "_r"
		legs[StringName("upper_leg" + sfx)] = Vector3(leg.x, 0.0, leg.y * side)
		legs[StringName("lower_leg" + sfx)] = Vector3(maxf(leg.z, 2.0), 0.0, 0.0)
		legs[StringName("foot" + sfx)] = Vector3(lerpf(16.0, toes, flat), 0.0, 0.0)
	var arch := (12.0 + 9.0 * bump(u, 0.42, 0.2) * (1.0 - crawl)) * flat           # the chest comes up as the hands come in
	var p := RigPoseKit.pose(spec)
	p.merge(legs)
	p[&"hips"] = Vector3(pitch, roll * 0.7, -bank)
	p[&"torso"] = Vector3(-arch + (3.0 + (1.5 + 2.5 * spent) * br) * still + 6.0 * back, roll * 0.5, sin(u * TAU) * 2.0 * still)
	# He looks where he goes: up out of the trunk's line, less of it under water. In the crawl he turns for air at every third stroke.
	var up := pitch - arch
	var n := u + float(turn % 3)
	var breath := (bump_in(n, 0.78, 0.2, 3.0) - bump_in(n, 2.28, 0.2, 3.0)) * crawl * flat * (1.0 - under)
	p[&"head"] = Vector3(-minf(up * lerpf(0.80, 0.45, under), 62.0) - 24.0 * maxf(drown, spent * 0.7) * still + 8.0 * crawl * flat, -roll * 0.9 + 48.0 * breath, 0.0)
	return p
