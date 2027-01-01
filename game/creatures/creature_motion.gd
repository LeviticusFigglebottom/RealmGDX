class_name CreatureMotion
extends RefCounted
## Poses a creature from its clips. A clip (species JSON `clips`) is any mix of
##   pose   {bone: [rx, ry, rz, ox, oy, oz]}  a held pose (degrees, voxels)
##   osc    [{bone, ch: rx|ry|rz|x|y|z, amp, k, at}]  amp * cos(TAU * (k * phase - at)): nods, swishes, breath, wing beats
##   legs   {duty, lift, tuck, contact: {leg: phase}, reach, x}  a stepping cycle of `stride` metres
##   keys   [{t, pose, feet: {leg: [x, y, z, pitch]}}]  a one-shot (a lunge, a howl) eased from key to key
## Feet are solved by inverse kinematics from the hip to a point on the ground. While a foot is down it moves back
## under the body exactly as fast as the body goes forward (`stride` * `duty` in one stance), so hooves do not slide.
## Several clips can be added with weights; their feet blend on the ground, not in the joints.
##
## Use: begin(); add(clip, phase, weight) ...; rot[bone] / off[bone] may be nudged; then solve(). `xf` holds one
## transform per bone in the animal's own frame (metres), the skin's bone transforms.

const S := 1.0 / 16.0
const D2R := PI / 180.0
const PHI_N := 56
const PHI_LO := -0.35
const PHI_HI := 1.85
const SETTLE := 2.0                 # voxels
const CH := {"rx": 0, "ry": 1, "rz": 2, "x": 3, "y": 4, "z": 5}


class Leg extends RefCounted:
	var name := ""
	var parent := -1
	var ids: PackedInt32Array = []
	var hip := Vector3.ZERO            # in the parent bone's space (voxels)
	var segs: Array[Vector3] = []       # joint to joint, at rest
	var sole := Vector3.ZERO            # foot joint to sole, at rest
	var rest := Vector3.ZERO            # the sole at rest, model space
	var bend := PackedFloat32Array()
	var axis := Vector3.RIGHT
	var dist := PackedFloat32Array()    # distance hip to foot joint for each step of flex, falling
	var ends: Array[Vector3] = []
	var glide := 0.0                    # how much of the foot's swing the shoulder blade (or the pelvis) goes along with


class Clip extends RefCounted:
	var name := ""
	var index := 0
	var loop := true
	var stride := 0.0                   # metres per cycle (0: timed)
	var cycle_s := 1.0
	var pose: Array = []                # [bone, Vector3 rot (rad), Vector3 off]
	var osc: Array = []                 # [bone, channel, amp, k, at]
	var duty := 0.0
	var lift := 0.0
	var tuck := 0.0
	var contact := PackedFloat32Array()
	var leg_lift := PackedFloat32Array()
	var feet: Array[Vector3] = []       # a steady offset per foot
	var even := false                   # its keys are close and timed (tools/creatures/falls.py): straight from one to the next
	var keys: Array = []                # [t, {bone: [rot, off]}, [foot offset + pitch per leg]]
	var attach := 0.0                   # 1: the feet hang from the body (flight, a fall), 0: they stand on the ground


var names: PackedStringArray = []
var index: Dictionary = {}
var parent: PackedInt32Array = []
var local: Array[Vector3] = []
var legs: Array[Leg] = []
var leg_index: Dictionary = {}
var clips: Dictionary = {}
var clip_list: Array[Clip] = []
var leg_bone: PackedByteArray = []

var rot: Array[Vector3] = []
var off: Array[Vector3] = []
var foot: Array[Vector3] = []
var pitch := PackedFloat32Array()
var attach := 0.0
var size := 1.0                     # the species' `size`: everything, strides too, that much bigger or smaller
var xf: Array[Transform3D] = []


func _init(spec: Dictionary) -> void:
	size = float(spec.get("size", 1.0))
	var bones := CreatureSpec.bones(spec)
	for i in bones.size():
		names.append(String(bones[i]["name"]))
		index[String(bones[i]["name"])] = i
	for b in bones:
		var p := String(b["parent"])
		parent.append(int(index[p]) if p != "" else -1)
		local.append((b["at"] as Vector3) - ((bones[int(index[p])]["at"] as Vector3) if p != "" else Vector3.ZERO))
	leg_bone.resize(bones.size())
	for l_v in CreatureSpec.legs(spec):
		_add_leg(l_v)
	rot.resize(bones.size())
	off.resize(bones.size())
	xf.resize(bones.size())
	foot.resize(legs.size())
	pitch.resize(legs.size())
	var cd: Dictionary = spec.get("clips", {}) as Dictionary
	for n: Variant in cd:
		var c := _clip(String(n), cd[n] as Dictionary)
		c.index = clip_list.size()
		clip_list.append(c)
		clips[String(n)] = c
	begin()
	solve()


## Where each bone is at rest, in metres.
func rest_m() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in local.size():
		out.append(local[i] * S + (out[parent[i]] if parent[i] >= 0 else Vector3.ZERO))      # (a parent stands before its child)
	return out


func _add_leg(d: Dictionary) -> void:
	var l := Leg.new()
	l.name = String(d["name"])
	var js: Array = d["joints"]
	l.parent = int(index[String(d["parent"])]) if String(d["parent"]) != "" else -1
	for i in js.size() - 1:
		var id := int(index["%s%d" % [l.name, i]])
		l.ids.append(id)
		leg_bone[id] = 1
	l.hip = local[l.ids[0]]
	for i in js.size() - 2:
		l.segs.append((js[i + 1] as Vector3) - (js[i] as Vector3))
	l.sole = (js[js.size() - 1] as Vector3) - (js[js.size() - 2] as Vector3)
	l.rest = js[js.size() - 1]
	l.axis = d["axis"]
	l.glide = float(d.get("glide", 0.0))
	var bd: Array = d["bend"]
	for i in l.segs.size():
		l.bend.append((float(bd[i]) if i < bd.size() else 0.0) * D2R)
	for k in PHI_N:
		var e := _end(l, lerpf(PHI_LO, PHI_HI, float(k) / (PHI_N - 1)))
		l.ends.append(e)
		l.dist.append(e.length())
	# Only the stretch where more flex brings the foot nearer is of use.
	var first := 0
	for k in range(1, PHI_N):
		if l.dist[k] > l.dist[first]:
			first = k
		else:
			break
	for k in first:
		l.dist[k] = l.dist[first]
		l.ends[k] = l.ends[first]
	for k in range(first + 1, PHI_N):
		l.dist[k] = minf(l.dist[k], l.dist[k - 1])
	leg_index[l.name] = legs.size()
	legs.append(l)


static func _end(l: Leg, phi: float) -> Vector3:
	var e := Vector3.ZERO
	var a := 0.0
	for i in l.segs.size():
		a += l.bend[i] * phi
		e += l.segs[i].rotated(l.axis, a)
	return e


func _pose_list(d: Dictionary) -> Array:
	var out: Array = []
	for bn: Variant in d:
		if not index.has(String(bn)):
			push_error("CreatureMotion: no bone %s" % str(bn))
			continue
		var v: Array = d[bn]
		out.append([int(index[String(bn)]), CreatureSpec.v3(v) * D2R, Vector3(float(v[3]), float(v[4]), float(v[5])) if v.size() >= 6 else Vector3.ZERO])
	return out


func _clip(n: String, d: Dictionary) -> Clip:
	var c := Clip.new()
	c.name = n
	c.loop = not bool(d.get("once", false))
	c.stride = float(d.get("stride", 0.0)) * size
	c.cycle_s = float(d.get("cycle_s", 1.0))
	c.attach = float(d.get("attach", 0.0))
	c.even = bool(d.get("even", false))
	c.pose = _pose_list(d.get("pose", {}) as Dictionary)
	for o: Dictionary in (d.get("osc", []) as Array):
		for bn: Variant in (o["bones"] as Array if o.has("bones") else [o["bone"]]):
			if not index.has(String(bn)):
				push_error("CreatureMotion: %s: no bone %s" % [n, bn])
				continue
			var ch := int(CH[String(o["ch"])])
			c.osc.append([int(index[String(bn)]), ch, float(o["amp"]) * (D2R if ch < 3 else 1.0), float(o.get("k", 1.0)), float(o.get("at", 0.0))])
	var lg: Dictionary = d.get("legs", {}) as Dictionary
	c.duty = float(lg.get("duty", 0.0))
	c.lift = float(lg.get("lift", 0.0))
	c.tuck = float(lg.get("tuck", 0.0)) * D2R
	for l in legs:
		c.contact.append(float((lg.get("contact", {}) as Dictionary).get(l.name, 0.0)))
		c.leg_lift.append(float((lg.get("lift_of", {}) as Dictionary).get(l.name, 1.0)))
		c.feet.append(CreatureSpec.v3((d.get("feet", {}) as Dictionary).get(l.name)))
	for k: Dictionary in (d.get("keys", []) as Array):
		var ps := {}
		for e: Array in _pose_list(k.get("pose", {}) as Dictionary):
			ps[e[0]] = [e[1], e[2]]
		var ft: Array = []
		for l in legs:
			var f: Variant = (k.get("feet", {}) as Dictionary).get(l.name)
			ft.append(Vector4(float(f[0]), float(f[1]), float(f[2]), (float(f[3]) if (f as Array).size() > 3 else 0.0) * D2R) if f is Array else Vector4.ZERO)
		c.keys.append([float(k["t"]), ps, ft, float(k.get("attach", c.attach))])
	return c


# ------------------------------------------------------------------ posing

func begin() -> void:
	rot.fill(Vector3.ZERO)
	off.fill(Vector3.ZERO)
	foot.fill(Vector3.ZERO)
	pitch.fill(0.0)
	attach = 0.0


## Adds a clip at `phase` (0..1 of its cycle, or of its length when it plays once). `sweep` is how far (voxels) the
## ground passes under a foot in one stance (INF: the clip's own stride), `turn` how far it turns (radians), `down` the share
## of the cycle a foot is down (below 0: the clip's own).
func add(c: Clip, phase: float, w := 1.0, sweep := INF, turn := 0.0, down := -1.0, treads := true) -> void:
	if w <= 0.0005:
		return
	for e: Array in c.pose:
		rot[e[0]] += (e[1] as Vector3) * w
		off[e[0]] += (e[2] as Vector3) * w
	for o: Array in c.osc:
		var v := float(o[2]) * cos(TAU * (float(o[3]) * phase - float(o[4]))) * w
		var ch: int = o[1]
		if ch < 3:
			rot[o[0]][ch] += v
		else:
			off[o[0]][ch - 3] += v
	var att := c.attach
	if not c.keys.is_empty():
		att = _add_keys(c, phase, w)
	attach += att * w
	if c.duty <= 0.0 or not treads:      # (the steps come from `tread`, leg by leg)
		for i in legs.size():
			foot[i] += c.feet[i] * w
		return
	var duty := c.duty if down <= 0.0 else down
	var len := c.stride / (S * size) * duty if sweep == INF else sweep
	for i in legs.size():
		foot[i] += c.feet[i] * w
		tread(i, fposmod(phase - c.contact[i], 1.0), duty, len, turn, c.lift * c.leg_lift[i], c.tuck, w)


## Where in its step a leg is, `s` of the stride after it landed: +0.5 at landing .. -0.5 at leaving, and forward again in the air.
static func along(s: float, duty: float) -> float:
	if s < duty:
		return 0.5 - s / duty
	var u := (s - duty) / (1.0 - duty)
	var m := -0.55 * (1.0 - duty) / duty
	var u2 := u * u
	var u3 := u2 * u
	return (2.0 * u3 - 3.0 * u2 + 1.0) * -0.5 + (u3 - 2.0 * u2 + u) * m + (-2.0 * u3 + 3.0 * u2) * 0.5 + (u3 - u2) * m


## One leg's step, `s` of the stride after it landed: `duty` of it on the ground, going back `length` voxels under her there.
## `slip` voxels further forward than that.
func tread(i: int, s: float, duty: float, length: float, turn: float, lift: float, tuck: float, w := 1.0, slip := 0.0) -> void:
	var at := along(s, duty)
	var up := 0.0
	var pt := 0.0
	if s < duty:
		var u := s / duty
		pt = tuck * 0.35 * pow(maxf(0.0, (u - 0.72) / 0.28), 2.0)     # rolling over the toe
	else:
		var u := (s - duty) / (1.0 - duty)
		up = pow(sin(PI * pow(u, 0.85)), 1.2) * lift
		pt = tuck * (0.35 * (1.0 - smoothstep(0.0, 0.3, u)) + sin(PI * minf(1.0, u * 1.1 + 0.04)) * (1.0 - 0.45 * u))
	var rest := legs[i].rest
	var p := Vector3(0.0, up, at * length + slip)
	if turn != 0.0:
		p += (rest + p).rotated(Vector3.UP, turn * at) - (rest + p)
	foot[i] += p * w
	pitch[i] += pt * w


func _add_keys(c: Clip, t: float, w: float) -> float:
	var i := 0
	while i < c.keys.size() - 2 and t > float(c.keys[i + 1][0]):
		i += 1
	var a: Array = c.keys[i]
	var b: Array = c.keys[mini(i + 1, c.keys.size() - 1)]
	var u := clampf((t - float(a[0])) / maxf(1e-4, float(b[0]) - float(a[0])), 0.0, 1.0)
	if not c.even:
		u = smoothstep(0.0, 1.0, u)
	for side: Array in [[a, (1.0 - u) * w], [b, u * w]]:
		var k: Array = side[0]
		var kw: float = side[1]
		var ps: Dictionary = k[1]
		for bi: int in ps:
			rot[bi] += (ps[bi][0] as Vector3) * kw
			off[bi] += (ps[bi][1] as Vector3) * kw
		var ft: Array = k[2]
		for j in ft.size():
			var f: Vector4 = ft[j]
			foot[j] += Vector3(f.x, f.y, f.z) * kw
			pitch[j] += f.w * kw
	return lerpf(float(a[3]), float(b[3]), u)


## Works out every bone's transform from what was added. Positions come out in metres.
func solve() -> void:
	for i in parent.size():
		if leg_bone[i] == 1:
			continue
		var b := Basis.from_euler(rot[i]) if rot[i] != Vector3.ZERO else Basis.IDENTITY
		var t := Transform3D(b, local[i] + off[i])
		xf[i] = xf[parent[i]] * t if parent[i] >= 0 else t
	# Legs at full stretch let the body down a little, as they do in life, rather than leave a foot short of its place.
	if attach < 0.5 and not legs.is_empty():
		var low := 0.0
		for i in legs.size():
			low = maxf(low, _short_of(legs[i], foot[i], pitch[i]))
		low = _settled(minf(low, SETTLE) * (1.0 - attach * 2.0))
		if low > 0.0:
			for i in xf.size():
				if leg_bone[i] == 0:
					xf[i].origin.y -= low
	for i in legs.size():
		_solve_leg(legs[i], foot[i], pitch[i])
	var k := S * size
	for i in xf.size():
		xf[i].origin *= k
		if size != 1.0:
			xf[i].basis = xf[i].basis.scaled(Vector3.ONE * size)


## So far she is let down. While she steps (`step_dt` over 0, CreatureRig.advance) it is one height for the whole stride: a hoof that came
## down at full stretch pulled her back down by its three or four centimetres in a thirtieth of a second, with whoever sat on it, at
## every step.
var step_dt := 0.0
var _low := 0.0
static var kicks := false          # tests: true = as it was

func _settled(low: float) -> float:
	if step_dt <= 0.0 or kicks:
		_low = low
	elif low > _low:
		_low += (low - _low) * (1.0 - exp(-12.0 * step_dt))
	else:
		_low = maxf(low, _low - 0.6 * step_dt)
	return _low


func _hip(l: Leg, f: Vector3) -> Vector3:
	var px := xf[l.parent] if l.parent >= 0 else Transform3D.IDENTITY
	return px * (l.hip + off[l.ids[0]] + Vector3(0.0, 0.0, f.z * l.glide))


## How far down the body must come for this leg to reach its foot (voxels).
func _short_of(l: Leg, f: Vector3, pt: float) -> float:
	var to := l.rest + f - Basis(l.axis, pt) * l.sole - _hip(l, f)
	var r := l.dist[0] * 0.998
	var flat := to.x * to.x + to.z * to.z
	if to.length_squared() <= r * r or flat >= r * r:
		return 0.0
	return maxf(0.0, -to.y - sqrt(r * r - flat))


func _solve_leg(l: Leg, f: Vector3, pt: float) -> void:
	var px := xf[l.parent] if l.parent >= 0 else Transform3D.IDENTITY
	var hip := _hip(l, f)
	var want := l.rest + f
	var fb := Basis(l.axis, pt)
	if attach > 0.001:
		var hang := px * (l.hip + (l.rest - _rest_hip(l)) + f)
		want = want.lerp(hang, attach)
		fb = Basis(Basis.IDENTITY.get_rotation_quaternion().slerp(px.basis.get_rotation_quaternion(), clampf(attach, 0.0, 1.0))) * fb
	var to := want - fb * l.sole - hip
	var d := to.length()
	# The flex that puts the foot joint at that distance.
	var lo := 0
	var hi := PHI_N - 1
	if d >= l.dist[0]:
		hi = 1
	elif d <= l.dist[hi]:
		lo = hi - 1
	else:
		while hi - lo > 1:
			var mid := (lo + hi) >> 1
			if l.dist[mid] >= d:
				lo = mid
			else:
				hi = mid
	var span := l.dist[lo] - l.dist[hi]
	var u := clampf((l.dist[lo] - d) / span, 0.0, 1.0) if span > 1e-5 else 0.0
	var phi := lerpf(PHI_LO, PHI_HI, (float(lo) + u) / (PHI_N - 1))
	var e := l.ends[lo].lerp(l.ends[hi], u)
	var aim := Basis(Quaternion(e.normalized(), to / d)) if d > 1e-3 and e.length() > 1e-3 else Basis.IDENTITY
	var p := hip
	var a := 0.0
	for k in l.segs.size():
		a += l.bend[k] * phi
		var b := aim * Basis(l.axis, a)
		xf[l.ids[k]] = Transform3D(b, p)
		p += b * l.segs[k]
	xf[l.ids[l.ids.size() - 1]] = Transform3D(fb, p)


func _rest_hip(l: Leg) -> Vector3:
	var p := l.rest - l.sole
	for s in l.segs:
		p -= s
	return p


## Where a foot's sole is now (metres, the animal's frame).
func sole_at(i: int) -> Vector3:
	var l := legs[i]
	var x := xf[l.ids[l.ids.size() - 1]]
	return x.origin + x.basis * l.sole * S
