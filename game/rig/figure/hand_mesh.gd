class_name HandMesh
extends RefCounted
## A person's hand, drawn as planes: a palm block with a back, four fingers of three segments, a thumb, a wrist.
##
## People are sculpted in cells of 1/64 m, and a finger is one such cell thick, so a sculpted hand can only be a lump.
## This one is built from flat faces instead, each with one tone (and a few painted texels: seams, knuckles, nails),
## in the same vertex layout as the sculptor's output, so it goes into the same mesh and costs no draw call.
##
## Everything is worked out for ONE hand and mirrored for the other, so left and right are the same to the last digit.
## Frame (metres, at the wrist joint, size 1 = a grown man): y up the arm (fingers point to -y), z toward the thumb,
## x toward the back of the hand. The right hand's bone has the back at -x, so it is the mirrored one.
##
## Shapes (SHAPES): each is a way to hold something. Those that hold are given a handle (`hx`, `hy`: its half sizes
## across and along the palm) and the fingers CURL UNTIL THEY TOUCH it: nothing is placed by eye, so a thicker haft
## opens the hand and no finger passes through one.

const FIST := RigPhysique.FIST / 16.0         # wrist to the centre of what is gripped
## A handle lies across the palm from the heel of the hand to the first finger's knuckle, not square to the forearm:
## so a blade continues the arm with a wrist that is nearly straight. Radians about x, the blade end away from the arm.
const SLANT := 0.30
const STRING := 0.126                          # wrist to the bowstring in the draw hand's fingers

const HEFT := {hx = 0.0175, hy = 0.0235}       # a sword's grip
const SHAPES := {
	&"open": {},
	&"grip": {handle = HEFT, slant = SLANT},
	&"haft": {handle = {hx = 0.0215, hy = 0.0255}, slant = SLANT * 0.6},
	&"thin": {handle = {hx = 0.0085, hy = 0.0095}, slant = SLANT * 0.5},
	&"bow": {handle = {hx = 0.0215, hy = 0.0245}, slant = 0.12, loose = 0.30},
	&"draw": {},
	&"cast": {},
}

## Fingers from the first to the little one: place across the palm, knuckle's distance from the wrist, the three
## segments, width. Real proportions, the whole a little large for the arm, the tips a little blunter.
const FINGERS := [
	{z = 0.0345, y = 0.0985, l = [0.0430, 0.0270, 0.0235], w = 0.0222},
	{z = 0.0115, y = 0.1015, l = [0.0475, 0.0300, 0.0245], w = 0.0228},
	{z = -0.0115, y = 0.0975, l = [0.0440, 0.0285, 0.0240], w = 0.0222},
	{z = -0.0338, y = 0.0895, l = [0.0355, 0.0220, 0.0215], w = 0.0205},
]
const THICK := 0.0200                          # a finger, back to pad
const PALM_T := 0.0270                         # the palm, back to face
const SOFT := 0.35
const GAP := 0.0006                            # what a finger keeps from what it holds

## What the hand wears: {ramp: Array[Color] linear light to dark, surface: float, kind: &"skin" | &"glove" | &"plate",
## trim: ramp of the cuff or the plates, trim_surface}.
var dress := {}
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var idx := PackedInt32Array()
var pads: Array[Vector3] = []                  # the middle of every holding face of every finger segment (tests)
var _mirror := false
var _k := 1.0


## The arrays of one hand (Mesh.ARRAY_*, unskinned, at the wrist joint). `handle` {hx, hy} replaces the shape's own.
static func build(shape: StringName, right: bool, size: float, wear: Dictionary, handle := {}, coarse := false, lost := 0) -> HandMesh:
	var h := HandMesh.new()
	h.dress = wear
	h._mirror = right
	h._k = size
	if shape == &"cuff":
		h._cuff(coarse)
	else:
		h._make(shape, handle, coarse, lost)
	return h


## What a person's hands wear, from his sculpting plan; `bare` leaves the gloves off.
static func wear_of(sc: FigureSculpt, bare := false) -> Dictionary:
	var skin: int = sc.spec.mats.get(&"skin", 0)
	var on: int = skin if bare else int(sc.spec.mats.get(&"glove", skin))
	var ramp := sc.ops.ramp_of(on)
	var surface := float(sc.ops._surfaces[on] & 255)
	if on == skin:
		return {ramp = ramp, surface = surface, kind = &"skin"}
	if int(surface) == VoxelPalette.Surface.METAL:
		return {ramp = ramp, trim = ramp, surface = surface, kind = &"plate"}
	# leather worn soft: the boots' own dark hide, brought up and warmed, for a hand is seen close and in the light
	var c: Color = ramp[0]
	var worn: Array = []
	for k: float in [2.2, 1.42, 0.86, 0.5]:
		worn.append(Color(c.r * k, c.g * k * 1.02, c.b * k * 0.92))
	return {ramp = worn, trim = worn, surface = surface, kind = &"glove"}


func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_INDEX] = idx
	return a


# ---------- the hand ----------

func _make(shape: StringName, given: Dictionary, coarse: bool, lost: int) -> void:
	var sh: Dictionary = SHAPES.get(shape, {})
	var handle: Dictionary = given if not given.is_empty() else sh.get("handle", {})
	var holds := not handle.is_empty()
	var slant: float = sh.get("slant", 0.0)
	# the palm's face lies against the handle; an empty hand's palm is about the arm's own middle
	var face: float = float(handle.hx) if holds else -PALM_T * 0.5
	var mid := face + PALM_T * 0.5
	_palm(mid, shape, coarse)
	for i in 4:
		var f: Dictionary = FINGERS[i]
		var l: Array = f.l
		if lost > 0 and i < lost:
			l = [float(l[0]) * 0.45]
		var root_p := Vector3(mid - 0.001, -float(f.y), f.z)
		var bends: Array = []
		if holds:
			bends = _wrap(root_p, l, float(f.z), handle, slant, float(sh.get("loose", 0.0)) * (1.0 - 0.15 * i))
		elif shape == &"draw":
			# three fingers hooked under the string at their first joint, the little one folded
			bends = [0.30, 1.50, 0.75] if i < 3 else [0.95, 1.55, 0.9]
		elif shape == &"cast":
			bends = [[0.10, 0.25, 0.15], [0.02, 0.18, 0.12], [0.12, 0.30, 0.20], [0.25, 0.42, 0.25]][i]
		else:
			bends = [[0.22, 0.34, 0.20], [0.28, 0.40, 0.24], [0.34, 0.46, 0.26], [0.40, 0.52, 0.28]][i]
		var fan: float = [0.16, 0.04, -0.07, -0.20][i] if shape == &"cast" else ([0.02, 0.0, -0.015, -0.04][i] if not holds else 0.0)
		_finger(root_p, l, bends, fan, f.w, i, coarse)
	_thumb(shape, handle, slant, mid, coarse)
	_wrist(mid, coarse)


## Bends (radians, toward the palm) that lay each segment on the handle: the furthest each can turn before its pad
## would enter it.
func _wrap(at: Vector3, l: Array, z: float, handle: Dictionary, slant: float, loose: float) -> Array:
	var c := Vector2(0.0, -FIST - z * tan(slant))
	var hx := float(handle.hx) + GAP
	var hy := float(handle.hy) / cos(slant) + GAP
	var out: Array = []
	var p := Vector2(at.x, at.y)
	var turn := 0.0
	const MOST := [1.75, 1.95, 1.35]
	for s in l.size():
		var t := THICK * (0.5 - 0.035 * s)
		var best := 0.0
		var b := 0.0
		while b <= MOST[s]:
			var a := turn + b
			var d := Vector2(-sin(a), -cos(a))
			if _clear(p, d, float(l[s]) * (0.94 if s == 2 else 1.0), t, c, hx, hy):
				best = b
			elif b > best + 0.35 and best > 0.0:
				break
			b += 0.02
		best *= 1.0 - loose * (0.5 if s == 0 else 0.25)
		out.append(best)
		turn += best
		p += Vector2(-sin(turn), -cos(turn)) * float(l[s])
	return out


## Does a segment from p along d, its pad t in front of its middle, stay outside the handle (an ellipse)?
static func _clear(p: Vector2, d: Vector2, l: float, t: float, c: Vector2, hx: float, hy: float) -> bool:
	for i in 9:
		var q := p + d * (l * i / 8.0) - c
		if Vector2(q.x / (hx + t), q.y / (hy + t)).length_squared() < 1.0:
			return false
	return true


func _finger(at: Vector3, l: Array, bends: Array, fan: float, w: float, i: int, coarse: bool) -> void:
	# the joints, then a ring at each, square to the half angle there
	# the finger begins inside the palm, so the knuckle is a bend like the others and no gap opens over it
	var up := Vector3(0, -cos(fan * 0.5), sin(fan * 0.5))
	var pts: Array[Vector3] = [at - up * 0.016, at]
	var dirs: Array[Vector3] = [up]
	var turn := 0.0
	var across := Vector3(0, sin(fan), cos(fan))            # the finger's own width axis
	for s in l.size():
		turn += float(bends[s])
		var d := Vector3(-sin(turn), -cos(turn) * cos(fan), cos(turn) * sin(fan)).normalized()
		dirs.append(d)
		pts.append(pts[-1] + d * float(l[s]))
	var rings: Array = []
	var backs: Array[Vector3] = []
	for j in pts.size():
		var d0 := dirs[maxi(j - 1, 0)]
		var d1 := dirs[mini(j, dirs.size() - 1)]
		var d := (d0 + d1).normalized()
		var side := (across - d * across.dot(d)).normalized()
		var back := side.cross(d).normalized()
		if back.dot(Vector3(1, 0, 0)) < 0.0 and j == 0:
			back = -back
		if j > 0 and back.dot(backs[-1]) < 0.0:
			back = -back
		backs.append(back)
		var stretch := 1.0 / maxf(d0.dot(d), 0.62)              # a mitre keeps the thickness through the bend
		var k := maxi(j - 1, 0)
		var hw := w * 0.5 * (1.0 - 0.055 * k)
		var ht := THICK * 0.5 * (1.0 - 0.07 * k)
		var c := pts[j]
		if j == 0:
			c -= back * 0.002
		# the knuckle stands a little proud on the back
		var proud := ht * float([1.10, 1.22, 1.10, 1.08, 1.0][mini(j, 4)]) * stretch
		var flat := ht * stretch
		var last := j == pts.size() - 1
		if last:
			c -= d * 0.005
		rings.append(_ring(c, side, back, hw, proud, flat, coarse))
		if last:
			rings.append(_ring(pts[j], side, back, hw * 0.66, ht * 0.55, ht * 0.72, coarse))
	var n: int = (rings[0] as PackedVector3Array).size()
	for j in rings.size() - 1:
		var a: PackedVector3Array = rings[j]
		var b: PackedVector3Array = rings[j + 1]
		var mid := (_mean(a) + _mean(b)) * 0.5
		if dress.kind == &"plate" and not coarse:
			a = _swell(a, 1.13)                       # each lame stands out over the next
		for s in n:
			var t := (s + 1) % n
			var tone := _finger_tone(s, n, j, i, rings.size())
			if s == 4 and j == rings.size() - 3 and n == 8 and dress.kind == &"skin" and l.size() == 3:
				_nail(a[s], a[t], b[t], b[s], mid, tone)
			else:
				_quad(a[s], a[t], b[t], b[s], mid, tone, dress.ramp)
		if j > 0 and j <= l.size():
			var db := (backs[j] + backs[mini(j + 1, backs.size() - 1)]).normalized()
			pads.append(mid - db * THICK * 0.5 * (1.0 - 0.07 * (j - 0.5)))
	_cap(rings[-1], _mean(rings[-2]), 1.05)


## A finger in section: a flat pad, straight sides, two bevels and a flat back. Runs round from the pad.
static func _ring(c: Vector3, side: Vector3, back: Vector3, hw: float, up: float, down: float, coarse: bool) -> PackedVector3Array:
	if coarse:
		return PackedVector3Array([c - side * hw - back * down, c + side * hw - back * down, c + side * hw * 0.8 + back * up, c - side * hw * 0.8 + back * up])
	return PackedVector3Array([
		c - side * hw * 0.72 - back * down, c + side * hw * 0.72 - back * down,
		c + side * hw - back * down * 0.45, c + side * hw + back * up * 0.35,
		c + side * hw * 0.56 + back * up, c - side * hw * 0.56 + back * up,
		c - side * hw + back * up * 0.35, c - side * hw - back * down * 0.45])


## Tones in ramp steps. The sides of a finger are its shadow lines: they are what separates four fingers at a distance.
func _finger_tone(s: int, n: int, j: int, i: int, rings: int) -> float:
	var t: float = 1.0 + float([0.0, -0.10, 0.04, 0.12][i])
	if n == 4:
		return t + [0.55, 0.9, -0.1, 0.9][s]
	match s:
		0, 1, 7:
			t += 0.45
		2, 6:
			t += 1.05
		3, 5:
			t += 0.12
		4:
			t -= 0.22
	if j == 1 and s == 4:
		t -= 0.15                                # light catches the knuckles
	return t


static func _swell(ring: PackedVector3Array, by: float) -> PackedVector3Array:
	var m := _mean(ring)
	var out := PackedVector3Array()
	for v in ring:
		out.append(m + (v - m) * by)
	return out


func _palm(mid: float, shape: StringName, coarse: bool) -> void:
	var t := PALM_T * 0.5
	var spread := 0.0015 if shape == &"cast" else 0.0
	# [distance from the wrist, half thickness, z of the little finger's side, z of the thumb's side, x]
	var rows := [[0.004, 0.0190, -0.0235, 0.0255, mid * 0.25], [0.030, t * 1.02, -0.0345, 0.0375, mid * 0.75],
		[0.064, t, -0.0440 - spread, 0.0455 + spread, mid], [0.094, t * 0.94, -0.0445 - spread, 0.0460 + spread, mid]]
	var rings: Array = []
	for r: Array in rows:
		var ring := PackedVector3Array()
		var z0: float = r[2]
		var z1: float = r[3]
		var ht: float = r[1]
		# the end of the palm runs along the knuckles, not square
		var lean := 0.0105 if float(r[0]) > 0.09 else (0.004 if float(r[0]) > 0.06 else 0.0)
		for q: Array in ([[z0 + 0.007, -1.0], [z1 - 0.007, -1.0], [z1, -0.4], [z1, 0.35], [z1 - 0.010, 0.92], [0.0, 1.10], [z0 + 0.010, 0.88], [z0, 0.3], [z0, -0.4]] if not coarse else [[z0, -1.0], [z1, -1.0], [z1, 0.8], [z0, 0.8]]):
			ring.append(Vector3(float(r[4]) + float(q[1]) * ht, -float(r[0]) - lean * (float(q[0]) / 0.045 + (0.15 if absf(float(q[0])) < 0.02 else 0.0)), q[0]))
		rings.append(ring)
	var n: int = (rings[0] as PackedVector3Array).size()
	for j in rings.size() - 1:
		var a: PackedVector3Array = rings[j]
		var b: PackedVector3Array = rings[j + 1]
		var mid_p := (_mean(a) + _mean(b)) * 0.5
		for s in n:
			var u := (s + 1) % n
			var tone := 1.0
			if coarse:
				tone += [0.5, 0.25, 0.0, 0.4][s]
			else:
				tone += [0.55, 0.45, 0.25, 0.1, -0.12, -0.05, 0.15, 0.45, 0.6][s]
			if not coarse and (s == 4 or s == 5) and j > 0 and dress.kind == &"glove":
				_seamed(a[s], a[u], b[u], b[s], mid_p, tone, 0.34 if s == 4 else 0.64)
			else:
				_quad(a[s], a[u], b[u], b[s], mid_p, tone, dress.ramp)
	_cap(rings[-1], _mean(rings[-2]), 1.5)


## The back of a glove: stitched seams run up from between the knuckles.
func _seamed(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float, at: float) -> void:
	var cut: Array[float] = [0.0, at, at + 0.055, 1.0]
	for i in 3:
		_quad(a.lerp(b, cut[i]), a.lerp(b, cut[i + 1]), d.lerp(c, cut[i + 1]), d.lerp(c, cut[i]), inside, tone + (1.35 if i == 1 else 0.0), dress.ramp)


## The last plane of a bare finger's back carries the nail.
func _nail(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float) -> void:
	var m0 := a.lerp(d, 0.42)
	var m1 := b.lerp(c, 0.42)
	_quad(a, b, m1, m0, inside, tone, dress.ramp)
	_face(PackedVector3Array([m0, m1, c, d]), inside, shade(dress.ramp, tone).lerp(Color(0.86, 0.66, 0.58), 0.45))


func _thumb(shape: StringName, handle: Dictionary, slant: float, mid: float, coarse: bool) -> void:
	var pts: Array
	if not handle.is_empty():
		# over the fingers: past the handle on its arm side, then down across the first two
		var hx: float = handle.hx
		var front := -hx - THICK * 1.02
		var thin := hx < 0.012
		if shape == &"bow":
			pts = [[mid - 0.010, -0.026, 0.026], [0.004, -0.044, 0.050], [-hx * 0.9 - 0.004, -0.058 , 0.058], [-hx - 0.016, -0.078, 0.046]]
		elif thin:
			# along the top of a rein, pressing it onto the first finger
			pts = [[mid - 0.008, -0.026, 0.026], [0.000, -0.047, 0.047], [-0.010, -0.066, 0.056], [-0.016, -0.090, 0.050]]
		else:
			pts = [[mid - 0.012, -0.024, 0.024], [-0.004, -0.038, 0.047], [front - 0.002, -0.054, 0.046], [front - 0.0085, -0.083, 0.021]]
	elif shape == &"draw":
		pts = [[mid - 0.006, -0.026, 0.026], [-0.010, -0.050, 0.040], [-0.028, -0.074, 0.030], [-0.034, -0.092, 0.012]]
	elif shape == &"cast":
		pts = [[mid - 0.004, -0.026, 0.026], [-0.012, -0.050, 0.056], [-0.020, -0.078, 0.076], [-0.026, -0.103, 0.088]]
	else:
		pts = [[mid - 0.004, -0.026, 0.026], [-0.012, -0.052, 0.050], [-0.020, -0.082, 0.058], [-0.026, -0.109, 0.055]]
	var w := [0.0190, 0.0150, 0.0126, 0.0110]
	var p: Array[Vector3] = []
	for q: Array in pts:
		p.append(Vector3(q[0], q[1], q[2]))
	# the nail looks away from the fist (held) or out to the side (open)
	var out_way := Vector3(-0.55, 0.15, 1.0) if not handle.is_empty() and shape != &"thin" else Vector3(0.75, 0.1, 0.8)
	var rings: Array = []
	for j in p.size():
		var d0 := (p[j] - p[maxi(j - 1, 0)]).normalized() if j > 0 else (p[1] - p[0]).normalized()
		var d1 := (p[mini(j + 1, p.size() - 1)] - p[j]).normalized() if j < p.size() - 1 else d0
		var d := (d0 + d1).normalized()
		var want := out_way if handle.is_empty() or shape == &"thin" or j < 2 else Vector3(-1.0, 0.05, 0.35)
		var back := (want - d * want.dot(d)).normalized()
		var side := d.cross(back).normalized()
		var hw: float = w[j]
		var c := p[j]
		if j == p.size() - 1:
			c -= d * 0.006
		rings.append(_ring(c, side, back, hw, hw * 0.92, hw * 0.88, coarse))
		if j == p.size() - 1:
			rings.append(_ring(p[j], side, back, hw * 0.66, hw * 0.5, hw * 0.62, coarse))
	var n: int = (rings[0] as PackedVector3Array).size()
	for j in rings.size() - 1:
		var a: PackedVector3Array = rings[j]
		var b: PackedVector3Array = rings[j + 1]
		var mid_p := (_mean(a) + _mean(b)) * 0.5
		for s in n:
			var t := (s + 1) % n
			_quad(a[s], a[t], b[t], b[s], mid_p, _finger_tone(s, n, j + 1, 0, rings.size()) - 0.05, dress.ramp)
	_cap(rings[-1], _mean(rings[-2]), 0.95)


## The wrist goes up into the sleeve or the cuff; a glove has a turned cuff of its own.
func _wrist(mid: float, coarse: bool) -> void:
	var rows := [[0.030, 0.0185, 0.0230, 0.0], [0.006, 0.0190, 0.0245, mid * 0.2], [-0.012, 0.0185, 0.0270, mid * 0.45]]
	_sleeve(rows, 8, 1.1, dress.ramp, coarse)


## The turned cuff of a glove, or a gauntlet's flared one. It sits on the end of the SLEEVE (the forearm's bone), so it
## stays on the wrist while the hand turns in it. Same frame as the hand: the wrist joint.
func _cuff(coarse: bool) -> void:
	if dress.kind == &"plate":
		_sleeve([[0.080, 0.0385, 0.0405, 0.0], [0.081, 0.0435, 0.0455, 0.0], [0.074, 0.0430, 0.0450, 0.0]], 8, 0.3, dress.trim, coarse)
		_sleeve([[0.074, 0.0425, 0.0445, 0.0], [0.040, 0.0335, 0.0360, 0.0]], 8, 0.9, dress.trim, coarse)
		_sleeve([[0.040, 0.0350, 0.0375, 0.0], [0.010, 0.0285, 0.0325, 0.0], [0.009, 0.0200, 0.0250, 0.0]], 8, 1.2, dress.trim, coarse)
		return
	_sleeve([[0.050, 0.0290, 0.0300, 0.0], [0.051, 0.0345, 0.0360, 0.0], [0.044, 0.0345, 0.0360, 0.0]], 8, 2.0, dress.trim, coarse)
	_sleeve([[0.044, 0.0340, 0.0355, 0.0], [0.012, 0.0288, 0.0322, 0.0], [0.011, 0.0200, 0.0250, 0.0]], 8, 0.7, dress.trim, coarse)


func _sleeve(rows: Array, sides: int, tone: float, ramp: Array, coarse: bool) -> void:
	var n := 6 if coarse else sides
	var rings: Array = []
	for r: Array in rows:
		var ring := PackedVector3Array()
		for s in n:
			var a := TAU * (s + 0.5) / n
			ring.append(Vector3(float(r[3]) + cos(a) * float(r[1]) * 1.06, r[0], sin(a) * float(r[2]) * 1.06))
		rings.append(ring)
	for j in rings.size() - 1:
		var mid_p := (_mean(rings[j]) + _mean(rings[j + 1])) * 0.5
		for s in n:
			var t := (s + 1) % n
			_quad(rings[j][s], rings[j][t], rings[j + 1][t], rings[j + 1][s], mid_p, tone, ramp)


# ---------- faces ----------

static func _mean(p: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for v in p:
		s += v
	return s / p.size()


## A tone on the ramp: 0 its lightest, 1 the working tone.
static func shade(ramp: Array, tone: float) -> Color:
	var t := clampf(tone, 0.0, ramp.size() - 1.0)
	var i := mini(int(t), ramp.size() - 2) if ramp.size() > 1 else 0
	return (ramp[i] as Color).lerp(ramp[mini(i + 1, ramp.size() - 1)], t - i)


## One flat face, turned to look away from `inside`.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float, ramp: Array) -> void:
	_face(PackedVector3Array([a, b, c, d]), inside, shade(ramp, tone))


func _cap(ring: PackedVector3Array, inside: Vector3, tone: float) -> void:
	_face(ring, inside, shade(dress.ramp, tone))


func _face(p: PackedVector3Array, inside: Vector3, col: Color) -> void:
	var m := _mean(p)
	var n := Vector3.ZERO
	for i in p.size():
		n += (p[i] - m).cross(p[(i + 1) % p.size()] - m)
	if n.length_squared() < 1e-16:
		return
	n = n.normalized()
	# a plane keeps its edge, but leans a little the way the whole form turns: no finger goes black at one step
	var soft := (n * signf(n.dot(m - inside)) + (m - inside).normalized() * SOFT).normalized()
	var flip := n.dot(m - inside) < 0.0
	n = soft
	if _mirror:
		n.x = -n.x
		flip = not flip
	var base := verts.size()
	for q: Vector3 in p:
		verts.append(Vector3(-q.x if _mirror else q.x, q.y, q.z) * _k)
		norms.append(n)
		cols.append(col)
		uvs.append(Vector2(0.0, dress.get("surface", 8.0)))
	for i in range(1, p.size() - 1):
		# Godot's front faces run clockwise seen from outside
		idx.append_array(PackedInt32Array([base, base + i, base + i + 1] if flip else [base, base + i + 1, base + i]))
