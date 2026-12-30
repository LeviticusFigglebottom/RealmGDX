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
## One slant for every handle: it is in VoxelGear.GRIP_FRAME, and RigPoseKit turns the hand back by it.
const SLANT := VoxelGear.GRIP_SLANT
## Where the bowstring runs through the draw hand's hooked fingers, in this frame (the string itself runs along z).
const STRING_AT := Vector3(-0.0415, -0.1165, 0.0)

## Handles: half thickness and half depth, and how loosely they are held. The forms (voxel_gear_forms.json) are drawn to
## these where the hands go; test_hand_grip measures the gap on the built weapons.
const SHAPES := {
	&"open": {},
	&"grip": {handle = {hx = 0.0145, hy = 0.0168}},
	&"haft": {handle = {hx = 0.0175, hy = 0.0205}},
	&"thin": {handle = {hx = 0.0085, hy = 0.0095}},
	&"bow": {handle = {hx = 0.0180, hy = 0.0205}, loose = 0.22},
	# The thrust grip (lead's ruling 12-17): the same handles laid further across the palm (VoxelGear.THRUST_SLANT), so
	# blade and forearm can stand 150 to 170 degrees apart. Weapon hand only; VoxelRig shows them while `thrust_grip`.
	&"grip_thrust": {handle = {hx = 0.0145, hy = 0.0168}, thrust = true, right_only = true},
	&"haft_thrust": {handle = {hx = 0.0175, hy = 0.0205}, thrust = true, right_only = true},
	&"draw": {},
	&"cast": {},
	&"flat": {},                               # palm down on something: fingers long, a little spread, the thumb beside them
}
## How bright a bare hand is against the same person's face: who sits indoors or is waited on (FigureSpec: soft_hands), and who
## works out in the weather. FACE_TONE: where on its ramp a bare face lies, taken all over (test_body_rules measures it).
const KEEP_IN := 0.99
const KEEP_OUT := 0.95
const FACE_TONE := 1.1
## For first person only, beside SHAPES: the glove's cuff and a hand half closed.
const VIEW_SHAPES: Array[StringName] = [&"cuff", &"easy"]
## The two that everybody has at any distance; the rest are in the near mesh only and stand in as one of these.
const FAR := {&"open": &"open", &"cast": &"open", &"flat": &"open", &"draw": &"grip", &"grip": &"grip", &"haft": &"grip", &"thin": &"grip", &"bow": &"grip",
	&"grip_thrust": &"grip", &"haft_thrust": &"grip"}

## Fingers from the first to the little one: place across the palm, knuckle's distance from the wrist, the three
## segments, width. Real proportions, the whole a little large for the arm, the tips a little blunter.
const FINGERS := [
	{z = 0.0345, y = 0.0985, l = [0.0430, 0.0285, 0.0245], w = 0.0222},
	{z = 0.0115, y = 0.1015, l = [0.0475, 0.0315, 0.0255], w = 0.0228},
	{z = -0.0115, y = 0.0975, l = [0.0440, 0.0300, 0.0250], w = 0.0222},
	{z = -0.0338, y = 0.0895, l = [0.0355, 0.0220, 0.0215], w = 0.0205},
]
const THICK := 0.0215                          # a finger, back to pad
const PALM_T := 0.0310                         # the palm, back to face
const SOFT := 0.35
const GAP := 0.0006                            # what a finger keeps from what it holds

## &"skin", &"glove" or &"plate": what decides the planes. The colours come later (arrays), so one hand serves everybody.
var kind := &"skin"
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var tones := PackedFloat32Array()              # per corner, in ramp steps; NAIL and above: a nail of tone - NAIL
var idx := PackedInt32Array()
## Per corner, how far along the arm its face lies: 0.02 at the elbow, REACH_WRIST, 0.48 at the finger tips, the same over
## one face. It goes into UV.x of BARE skin only (arrays; under 0.5: above that UV.x means "this glows"), and tells the
## shader where soot, frost and rot lie (shaders/include/body_marks.gdshaderinc).
var reach := PackedFloat32Array()
var _along := -1.0                             # the finger segment being drawn, 0 knuckle .. 1 tip; -1: by the height
const REACH_WRIST := 0.20
var pads: Array[Vector3] = []                  # the middle of every holding face of every finger segment (tests)
var _mirror := false
var _k := 1.0
var _drop := 0.0                               # a small hand has the grip where a large one has it: its palm starts lower


const NAIL := 100.0
const CUFF_END := 0.126          # m from the wrist: where a glove's cuff ends (_cuff); the first-person sleeve's folds start there
static var _made := {}
static var _lock := Mutex.new()


## One hand, made once per shape, side, size and kind. `handle` {hx, hy} replaces the shape's own (tests).
static func build(shape: StringName, right: bool, size: float, what: StringName, coarse := false, lost := 0, handle := {}) -> HandMesh:
	var key := [shape, right, snappedf(size, 0.001), what, coarse, lost, handle].hash()
	_lock.lock()
	var h: HandMesh = _made.get(key)
	_lock.unlock()
	if is_instance_valid(h):
		return h
	h = HandMesh.new()
	h.kind = what
	h._mirror = right
	h._k = size
	h._drop = FIST / size - FIST
	if shape == &"cuff":
		h._cuff(coarse)
	elif shape == &"sleeve":
		h._long_sleeve()
	else:
		h._make(shape, handle, coarse, lost)
	_lock.lock()
	_made[key] = h
	_lock.unlock()
	return h


## What a person's hands wear, from his sculpting plan.
static func wear_of(sc: FigureSculpt) -> Dictionary:
	var skin: int = sc.spec.mats.get(&"skin", 0)
	var on: int = int(sc.spec.mats.get(&"glove", skin))
	var ramp := sc.ops.ramp_of(on)
	var surface := float(sc.ops._surfaces[on] & 255)
	if on == skin:
		return {ramp = ramp, surface = surface, kind = &"skin", keep = KEEP_IN if bool(sc.spec.get("soft_hands", false)) else KEEP_OUT}
	if int(surface) == VoxelPalette.Surface.METAL:
		return {ramp = ramp, surface = surface, kind = &"plate"}
	# leather worn soft: the boots' own dark hide, brought up and warmed, for a hand is seen close and in the light
	var c: Color = ramp[0]
	var worn: Array = []
	for k: float in [2.2, 1.42, 0.86, 0.5]:
		worn.append(Color(c.r * k, c.g * k * 1.02, c.b * k * 0.92))
	return {ramp = worn, surface = surface, kind = &"glove"}


## A person's hand against the one drawn here. A child's is small for its arm's sake, not only by its height.
static func size_of(sc: FigureSculpt) -> float:
	return float(sc.ops.physique.get("hand", RigPhysique.HAND)) / RigPhysique.HAND * (0.82 if str(sc.spec.age) == "child" else 1.0)


## STRING_AT for a hand of this size.
static func string_at(right: bool, size: float) -> Vector3:
	return Vector3(STRING_AT.x * (-size if right else size), STRING_AT.y * size - (FIST - FIST * size), 0.0)


## The shape a hand takes round an item: its own "hand_shape", or by what it is.
static func shape_for(item: Node3D) -> StringName:
	if item == null:
		return &"open"
	if item.has_meta(&"hand_shape"):
		return item.get_meta(&"hand_shape")
	if item.has_method(&"set_draw_amount"):
		return &"bow"
	if item.get_meta(&"gear_mount", &"") == &"shield_l":
		return &"thin"                           # the strap
	return &"haft" if int(item.get_meta(&"hands", 1)) == 2 and item.get_meta(&"archetype", "") != "bastard_longsword" else &"grip"


## Mesh arrays (Mesh.ARRAY_*, unskinned, about the wrist joint) in somebody's colours (wear_of).
func arrays(wear: Dictionary) -> Array:
	var ramp: Array = wear.ramp
	var seen := {}
	var cols := PackedColorArray()
	cols.resize(tones.size())
	for i in tones.size():
		var t := tones[i]
		if not seen.has(t):
			seen[t] = shade(ramp, t) if t < NAIL * 0.5 else _nail_of(ramp, t - NAIL)
		cols[i] = seen[t]
	if str(wear.kind) == "skin":
		# A bare hand has the face's own colour, a little darker: `keep` of it, and no other hue. A step down the ramp instead
		# (until 25 December) is a browner, redder skin, and the hand read as a leather glove on a child or a lady; the ramp
		# as it stands is lighter than a face and read as a white one (trades sheet, 12-19).
		var is_so := _mean_of(cols)
		var due := shade(ramp, FACE_TONE)
		var by := Color(due.r / maxf(is_so.r, 1e-4), due.g / maxf(is_so.g, 1e-4), due.b / maxf(is_so.b, 1e-4)) * float(wear.get("keep", KEEP_OUT))
		for i in cols.size():
			var c := cols[i]
			cols[i] = Color(minf(c.r * by.r, 1.0), minf(c.g * by.g, 1.0), minf(c.b * by.b, 1.0), c.a)
	var uvs := PackedVector2Array()
	uvs.resize(tones.size())
	uvs.fill(Vector2(0.0, wear.surface))
	if str(wear.kind) == "skin":
		for i in uvs.size():
			uvs[i].x = reach[i]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_INDEX] = idx
	return a


## The hand's paint, each face by its size.
func _mean_of(cols: PackedColorArray) -> Color:
	var sum := Color(0, 0, 0, 0)
	var area := 0.0
	for i in range(0, idx.size(), 3):
		var by := (verts[idx[i + 1]] - verts[idx[i]]).cross(verts[idx[i + 2]] - verts[idx[i]]).length()
		sum += cols[idx[i]] * by
		area += by
	return sum / maxf(area, 1e-9)


# ---------- the hand ----------

func _make(shape: StringName, given: Dictionary, coarse: bool, lost: int) -> void:
	var sh: Dictionary = SHAPES.get(shape, {})
	var handle: Dictionary = (given if not given.is_empty() else sh.get("handle", {})).duplicate()
	var holds := not handle.is_empty()
	var slant := (SLANT + (VoxelGear.THRUST_SLANT if bool(sh.get("thrust", false)) else 0.0)) if holds else 0.0
	for key: String in handle:
		handle[key] = float(handle[key]) / _k
	# the palm's face lies against the handle; an empty hand's palm is about the arm's own middle
	var face: float = float(handle.hx) if holds else -PALM_T * 0.5
	var mid := face + PALM_T * 0.5
	_palm(mid, shape, coarse)
	if coarse:
		# from afar four fingers are one block with three dark lines in it
		_finger(Vector3(mid - 0.001, -0.0985 - _drop, 0.0), [0.0440, 0.0280, 0.0240], _bends(shape, 1, mid, handle, slant, sh), 0.0, 0.0900, 1, true)
	for i in (0 if coarse else 4):
		var f: Dictionary = FINGERS[i]
		var l: Array = f.l
		if lost > 0 and i >= 4 - lost:
			l = [float(l[0]) * 0.45]
		var root_p := _root(i, mid, sh)
		var bends := _bends(shape, i, mid, handle, slant, sh)
		var fan: float = [0.16, 0.04, -0.07, -0.20][i] if shape == &"cast" else [0.10, 0.03, -0.05, -0.15][i] if shape == &"flat" else ([0.02, 0.0, -0.015, -0.04][i] if not holds else _fan(sh))
		_finger(root_p, l, bends, fan, f.w, i, coarse)
	# where the first two fingers lie, for the thumb to lie on
	var rest: Array[Vector3] = []
	if holds and shape != &"thin" and shape != &"bow":
		for i in 2:
			var f: Dictionary = FINGERS[i]
			rest.append(_outside(_root(i, mid, sh), f.l, _bends(shape, i, mid, handle, slant, sh), 0.55 - 0.45 * i, _fan(sh)))
	_thumb(shape, handle, mid, coarse, rest)
	_wrist(mid, coarse)


## Where finger i leaves the palm. In the thrust grip the handle crosses the palm so steeply that with the knuckles in
## their usual line the first finger would lie past it (and run down it) and the little one could not reach back to it:
## the knuckle line turns with the handle (THRUST_KNUCKLE of the extra slant), as a hand cups round a diagonal grip.
const THRUST_KNUCKLE := 0.85


func _root(i: int, mid: float, sh: Dictionary) -> Vector3:
	var f: Dictionary = FINGERS[i]
	var dy := 0.0
	if bool(sh.get("thrust", false)):
		dy = -float(f.z) * (tan(SLANT + VoxelGear.THRUST_SLANT) - tan(SLANT)) * THRUST_KNUCKLE
	return Vector3(mid - 0.001, -float(f.y) - _drop + dy, f.z)


## How far each segment of finger i bends (radians, toward the palm).
func _bends(shape: StringName, i: int, mid: float, handle: Dictionary, slant: float, sh: Dictionary) -> Array:
	var f: Dictionary = FINGERS[i]
	if not handle.is_empty():
		if bool(sh.get("thrust", false)):
			# The fingers curl square to the diagonal handle (turned by _fan), so each meets it as in the plain grip: find
			# where along the turned finger the handle crosses, and wrap round it there with the plain grip's slant.
			var r := _root(i, mid, sh)
			var fan := _fan(sh)
			var drop := FIST + _drop
			var t := (r.y + r.z * tan(slant) + drop) / (cos(fan) - sin(fan) * tan(slant))
			var zv := -(r.y - t + drop) / tan(SLANT)
			return _wrap(r, f.l, zv, handle, SLANT, float(sh.get("loose", 0.0)) * (1.0 - 0.15 * i))
		return _wrap(_root(i, mid, sh), f.l, float(f.z), handle, slant, float(sh.get("loose", 0.0)) * (1.0 - 0.15 * i))
	if shape == &"draw":
		# three fingers hooked under the string at their first joint, the little one folded
		return [0.78, 1.58, 1.10] if i < 3 else [1.20, 1.60, 1.0]
	if shape == &"easy":
		# half closed: a hand that waits
		return [[0.50, 0.80, 0.45], [0.60, 0.88, 0.50], [0.70, 0.95, 0.52], [0.80, 1.00, 0.55]][i]
	if shape == &"flat":
		return [[0.08, 0.10, 0.03], [0.06, 0.10, 0.04], [0.08, 0.10, 0.04], [0.11, 0.12, 0.05]][i]
	if shape == &"cast":
		return [[0.10, 0.25, 0.15], [0.02, 0.18, 0.12], [0.12, 0.30, 0.20], [0.25, 0.42, 0.25]][i]
	return [[0.22, 0.34, 0.20], [0.28, 0.40, 0.24], [0.34, 0.46, 0.26], [0.40, 0.52, 0.28]][i]


## Bends that lay each segment on the handle: the furthest each can turn before its pad
## would enter it.
func _wrap(at: Vector3, l: Array, z: float, handle: Dictionary, slant: float, loose: float) -> Array:
	var c := Vector2(0.0, -FIST - _drop - z * tan(slant))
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
		while b <= float(MOST[s]):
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


## The middle of a finger's outer face, `part` of the way along its last segment.
func _outside(at: Vector3, l: Array, bends: Array, part: float, fan := 0.0) -> Vector3:
	var turn := 0.0
	var p := at
	var d := Vector3.DOWN
	var out := Vector3(1.0, 0.0, 0.0)
	for s in l.size():
		turn += float(bends[s])
		d = Vector3(-sin(turn), -cos(turn) * cos(fan), cos(turn) * sin(fan))
		out = Vector3(cos(turn), -sin(turn) * cos(fan), sin(turn) * sin(fan))
		p += d * float(l[s]) * (part if s == l.size() - 1 else 1.0)
	return p + out * THICK * 0.46


## The thrust grip turns the fingers toward the little finger by the extra slant, so they still curl square to the handle.
static func _fan(sh: Dictionary) -> float:
	return -VoxelGear.THRUST_SLANT if bool(sh.get("thrust", false)) else 0.0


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
		if last and not coarse:
			rings.append(_ring(pts[j], side, back, hw * 0.66, ht * 0.55, ht * 0.72, coarse))
	var n: int = (rings[0] as PackedVector3Array).size()
	for j in rings.size() - 1:
		var a: PackedVector3Array = rings[j]
		var b: PackedVector3Array = rings[j + 1]
		var mid := (_mean(a) + _mean(b)) * 0.5
		_along = clampf((j - 1.0) / maxf(rings.size() - 3.0, 1.0), 0.0, 1.0)
		if kind == &"plate" and not coarse:
			a = _swell(a, 1.16)                       # each lame stands out over the next
		for s in n:
			var t := (s + 1) % n
			var tone := _finger_tone(s, n, j, i, rings.size())
			if n == 4 and (s == 2 or s == 0) and j > 0:
				for q in 4:
					var dark := 0.0 if q % 2 == 0 else 0.35
					_quad(a[s].lerp(a[t], q / 4.0), a[s].lerp(a[t], (q + 1) / 4.0), b[s].lerp(b[t], (q + 1) / 4.0), b[s].lerp(b[t], q / 4.0), mid, tone + dark)
			elif kind == &"plate" and not coarse and s in [3, 4, 5]:
				_lame(a[s], a[t], b[t], b[s], mid, tone)
			elif s == 4 and j == rings.size() - 3 and n == 8 and kind == &"skin" and l.size() == 3:
				_nail(a[s], a[t], b[t], b[s], mid, tone)
			else:
				_quad(a[s], a[t], b[t], b[s], mid, tone)
		if j > 0 and j <= l.size():
			var db := (backs[j] + backs[mini(j + 1, backs.size() - 1)]).normalized()
			pads.append(mid - db * THICK * 0.5 * (1.0 - 0.07 * (j - 0.5)))
	_cap(rings[-1], _mean(rings[-2]), 1.05)
	_along = -1.0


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
		return t + float([0.55, 0.9, -0.1, 0.9][s])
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
			ring.append(Vector3(float(r[4]) + float(q[1]) * ht, -float(r[0]) - (_drop if float(r[0]) > 0.01 else 0.0) - lean * (float(q[0]) / 0.045 + (0.15 if absf(float(q[0])) < 0.02 else 0.0)), q[0]))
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
				tone += float([0.5, 0.25, 0.0, 0.4][s])
			else:
				tone += float([0.55, 0.45, 0.25, 0.1, -0.12, -0.05, 0.15, 0.45, 0.6][s])
			if not coarse and (s == 4 or s == 5) and j > 0 and kind == &"glove":
				_seamed(a[s], a[u], b[u], b[s], mid_p, tone, 0.34 if s == 4 else 0.64)
			else:
				_quad(a[s], a[u], b[u], b[s], mid_p, tone)
	_cap(rings[-1], _mean(rings[-2]), 1.5)


## The back of a glove: stitched seams run up from between the knuckles.
func _seamed(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float, at: float) -> void:
	var cut: Array[float] = [0.0, at, at + 0.055, 1.0]
	for i in 3:
		_quad(a.lerp(b, cut[i]), a.lerp(b, cut[i + 1]), d.lerp(c, cut[i + 1]), d.lerp(c, cut[i]), inside, tone + (1.35 if i == 1 else 0.0))


## A gauntlet's plate: a bright lip where it overlaps the one before, its own face, the dark under the next.
func _lame(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float) -> void:
	var cut: Array[float] = [0.0, 0.16, 0.86, 1.0]
	var tones: Array[float] = [-0.9, 0.0, 1.5]
	for i in 3:
		_quad(a.lerp(d, cut[i]), b.lerp(c, cut[i]), b.lerp(c, cut[i + 1]), a.lerp(d, cut[i + 1]), inside, tone + tones[i])


## The last plane of a bare finger's back carries the nail.
func _nail(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float) -> void:
	var m0 := a.lerp(d, 0.42)
	var m1 := b.lerp(c, 0.42)
	_quad(a, b, m1, m0, inside, tone)
	_face(PackedVector3Array([m0, m1, c, d]), inside, NAIL + tone)


func _thumb(shape: StringName, handle: Dictionary, mid: float, coarse: bool, rest: Array[Vector3]) -> void:
	var pts: Array
	if not handle.is_empty():
		# over the fingers: past the handle on its arm side, then down across the first two, resting on them
		var hx: float = handle.hx
		if shape == &"bow":
			pts = [[mid - 0.012, -0.026, 0.022], [-0.004, -0.040, 0.045], [-hx - 0.009, -0.054, 0.050], [-hx - 0.014, -0.090, 0.051]]        # forward, beside the bow
		elif shape == &"thin":
			# along the top of a rein, pressing it onto the first finger
			pts = [[mid - 0.010, -0.026, 0.022], [0.000, -0.045, 0.043], [-0.010, -0.064, 0.050], [-0.016, -0.090, 0.046]]
		else:
			# pressed onto the first two fingers, where they are: nothing is left open between
			var a := rest[0] + Vector3(-0.0095, _drop, 0.004)
			var b := rest[1] + Vector3(-0.0100, _drop, -0.008)
			pts = [[mid - 0.014, -0.020, 0.018], [0.000, -0.033, 0.037], [a.x, a.y, a.z], [b.x, b.y, b.z]]
	elif shape == &"draw":
		pts = [[mid - 0.008, -0.026, 0.022], [-0.020, -0.042, 0.030], [-0.034, -0.062, 0.014], [-0.036, -0.074, -0.012]]        # folded across the palm
	elif shape == &"flat":
		pts = [[mid - 0.006, -0.026, 0.020], [-0.004, -0.050, 0.047], [-0.007, -0.078, 0.062], [-0.010, -0.106, 0.069]]
	elif shape == &"cast":
		pts = [[mid - 0.008, -0.026, 0.020], [-0.010, -0.050, 0.052], [-0.020, -0.078, 0.076], [-0.026, -0.103, 0.088]]
	else:
		pts = [[mid - 0.008, -0.026, 0.020], [-0.010, -0.052, 0.046], [-0.020, -0.082, 0.058], [-0.026, -0.109, 0.055]]
	var w := [0.0215, 0.0172, 0.0132, 0.0114]
	var p: Array[Vector3] = []
	for q: Array in pts:
		p.append(Vector3(q[0], float(q[1]) - _drop, q[2]))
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
		_along = clampf((j - 1.0) / maxf(rings.size() - 3.0, 1.0), 0.0, 1.0)
		for s in n:
			var t := (s + 1) % n
			_quad(a[s], a[t], b[t], b[s], mid_p, _finger_tone(s, n, j + 1, 0, rings.size()) - 0.05)
	_cap(rings[-1], _mean(rings[-2]), 0.95)
	_along = -1.0


## The wrist goes up into the sleeve or the cuff; a glove has a turned cuff of its own.
func _wrist(mid: float, coarse: bool) -> void:
	# round about the joint, so a bent wrist stays shut in the cuff's mouth and no stub comes out at its side
	var rows := [[0.024, 0.0110, 0.0130, 0.0], [0.015, 0.0215, 0.0235, 0.0], [0.001, 0.0240, 0.0270, 0.0], [-0.013, 0.0205, 0.0275, mid * 0.4]]
	_sleeve(rows, 8, 1.1, coarse)


## The turned cuff of a glove, or a gauntlet's flared one. It sits on the end of the SLEEVE (the forearm's bone), so it
## stays on the wrist while the hand turns in it. Same frame as the hand: the wrist joint.
func _cuff(coarse: bool) -> void:
	# the mouth is closed behind the wrist: at a bend one looks into it
	var mouth := PackedVector3Array()
	for s in 8:
		mouth.append(Vector3(cos(TAU * (s + 0.5) / 8) * 0.0285, 0.009, sin(TAU * (s + 0.5) / 8) * 0.0315))
	_cap(mouth, Vector3(0.0, 0.04, 0.0), 2.0)
	if kind == &"plate":
		_sleeve([[0.090, 0.0300, 0.0320, 0.0], [0.098, 0.0560, 0.0580, 0.0], [0.090, 0.0560, 0.0580, 0.0]], 8, -1.2, coarse)
		_sleeve([[0.090, 0.0545, 0.0565, 0.0], [0.040, 0.0335, 0.0360, 0.0]], 8, 0.9, coarse)
		_sleeve([[0.040, 0.0350, 0.0375, 0.0], [0.005, 0.0290, 0.0320, 0.0], [0.006, 0.0215, 0.0245, 0.0]], 8, 1.2, coarse)
		return
	# long enough to lie over the end of any sleeve: the bodies' sleeves stop up to 9 cm short of the wrist
	_sleeve([[0.124, 0.0355, 0.0370, 0.0], [0.126, 0.0420, 0.0435, 0.0], [0.114, 0.0420, 0.0435, 0.0]], 8, 2.0, coarse)
	_sleeve([[0.114, 0.0408, 0.0422, 0.0], [0.045, 0.0345, 0.0365, 0.0], [0.006, 0.0288, 0.0318, 0.0], [0.007, 0.0215, 0.0245, 0.0]], 8, 0.7, coarse)


## First person: the whole arm behind the hand, from the wrist to out of the view, in long clean planes of one tone each.
## `kind`: &"plate" (metal: overlapping bands), &"skin", &"cloth" with a turned hem, or &"tucked" into a glove.
func _long_sleeve() -> void:
	if kind == &"plate":
		for i in 6:
			var y := 0.030 + 0.048 * i
			var w := 0.0330 + 0.0030 * i
			_sleeve([[y, w - 0.004, w - 0.002, 0.0], [y, w, w + 0.002, 0.0], [y + 0.052, w + 0.0015, w + 0.0035, 0.0]], 8, 0.8 if i % 2 == 0 else 1.15, false)
		# beyond the vambrace, mail or lames in short overlapping rows to the shoulder: one long tube here was a grey slab
		# across a side of the view in the two-handed wind-ups
		var ym := 0.31
		var k := 0
		while ym < 1.30:
			var ym1 := minf(ym + 0.05 + 0.03 * clampf((ym - 0.31) / 0.5, 0.0, 1.0), 1.30)
			var w0 := lerpf(0.047, 0.064, (ym - 0.31) / 0.99)
			var w1 := lerpf(0.047, 0.064, (ym1 - 0.31) / 0.99)
			_sleeve([[ym, w0, w0 + 0.002, 0.0], [ym1 - 0.010, w1 * 1.05, w1 * 1.05 + 0.002, 0.0]], 12, 0.0 if k % 2 == 0 else 1.0, false)
			_sleeve([[ym1 - 0.010, w1 * 1.05, w1 * 1.05 + 0.002, 0.0], [ym1, w1 * 0.98, w1 * 0.98 + 0.002, 0.0]], 12, 2.3, false)   # the row's shadowed lip
			ym = ym1
			k += 1
		return
	var slim := 0.88 if kind == &"skin" else 1.0
	if kind == &"cloth":                                # over a bare wrist; in a glove's cuff the sleeve just goes in
		_sleeve([[0.028, 0.026, 0.028, 0.0], [0.028, 0.0345, 0.0365, 0.0], [0.050, 0.0360, 0.0380, 0.0], [0.050, 0.0330, 0.0350, 0.0]], 8, 0.45, false)
	# (round 7, windowed print: the view model has the banded mesh, but on screen it is mostly the forearm next to the
	# wrist, which was one plain 12.5 cm segment; the bands now start where a glove's cuff ends. Under the cuff (to
	# CUFF_END) the sleeve is a plain thin tube inside it: banded folds there poked through the cuff's eight flats as
	# brown diamonds, round 7.)
	var y0 := 0.005 if kind == &"skin" else 0.045
	var c0 := 0.0290 * slim
	var c1 := 0.0330 * slim
	_sleeve([[y0, c0, c0 + 0.002, 0.0], [CUFF_END, c1, c1 + 0.002, 0.0]], 12, 1.0, false)
	if kind == &"skin":
		# What sleeve_of reads as skin is often a close-fitting sleeve the colour of the body (the soldier's, round 6
		# planted test): eight long planes read as a slab. Round in twelve sides, in short segments that swell a little
		# in their middles and alternate a half step of tone, tapering past the elbow.
		var ys := CUFF_END
		var j := 0
		while ys < 1.30:
			var ye := minf(ys + 0.05 + 0.03 * clampf((ys - 0.17) / 0.6, 0.0, 1.0), 1.30)
			var a0 := _sleeve_r(ys) * slim
			var a1 := _sleeve_r(ye) * slim
			var am := (a0 + a1) * 0.5 * (1.05 if j % 2 == 0 else 1.025)
			_sleeve([[ys, a0, a0 + 0.002, 0.0], [(ys + ye) * 0.5, am, am + 0.002, 0.0], [ye, a1, a1 + 0.002, 0.0]], 12, [0.0, 1.0, 0.0, 1.0][j % 4], false)
			ys = ye
			j += 1
		return
	# Cloth from the forearm up: in a two-handed blow the arm passes close to the eye, where one long plane of one tone
	# read as a flat slab. Short bands of cloth instead, each a little fuller in its middle (a fold) and of its own tone,
	# round in twelve sides. They stay short all the way up (long bands past the elbow still read as a slab in the
	# wind-ups, round 6), and the sleeve tapers past the elbow instead of widening to the shoulder.
	var yb := CUFF_END
	var i := 0
	while yb < 1.30:
		var len_b := 0.045 + 0.03 * clampf((yb - 0.17) / 0.6, 0.0, 1.0)
		var y1 := minf(yb + len_b, 1.30)
		var r0 := _sleeve_r(yb)
		var r1 := _sleeve_r(y1)
		var full := 1.09 if i % 2 == 0 else 1.045
		var rm := (r0 + r1) * 0.5 * full
		# each band in its own tone, in whole ramp steps (a thin dark seam ring between them showed as brown diamonds
		# where the folds stood proud of it, round 7)
		_sleeve([[yb, r0, r0 + 0.002, 0.0], [(yb + y1) * 0.5, rm, rm + 0.002, 0.0], [y1, r1, r1 + 0.002, 0.0]], 12, [0.0, 1.0, 2.0, 1.0][i % 4], false)
		yb = y1
		i += 1


## The cloth sleeve's half width at a distance from the wrist (m): the forearm swells to the elbow, the upper arm beyond.
static func _sleeve_r(y: float) -> float:
	if y <= 0.17:
		return lerpf(0.0360, 0.0430, clampf((y - CUFF_END) / (0.17 - CUFF_END), 0.0, 1.0))
	if y <= 0.29:
		return lerpf(0.0430, 0.0480, clampf((y - 0.17) / 0.12, 0.0, 1.0))
	return lerpf(0.0480, 0.0540, clampf((y - 0.29) / 1.01, 0.0, 1.0))


## What the sculpted forearm wears, read from its own arrays (FigureModel.bone_arrays): the tone and surface that cover most of it.
static func sleeve_of(a: Array) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var area := {}
	var sum := {}
	for t in range(0, ix.size(), 3):
		var w := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length()
		var kind_at := int(uv[ix[t]].y) & 255
		var c := col[ix[t]]
		area[kind_at] = float(area.get(kind_at, 0.0)) + w
		sum[kind_at] = (sum.get(kind_at, Color(0, 0, 0, 0)) as Color) + Color(c.r * w, c.g * w, c.b * w, 0.0)
	var most := -1
	for k: int in area:
		if most < 0 or float(area[k]) > float(area[most]):
			most = k
	var all: Color = sum[most]
	var n := float(area[most])
	var ramp: Array = []
	for k: float in [1.18, 1.0, 0.80, 0.62]:
		ramp.append(Color(all.r / n * k, all.g / n * k, all.b / n * k))
	return {ramp = ramp, surface = float(most), kind = &"plate" if most == VoxelPalette.Surface.METAL else &"skin" if most == VoxelPalette.Surface.SKIN else &"cloth"}


func _sleeve(rows: Array, sides: int, tone: float, coarse: bool) -> void:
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
			_quad(rings[j][s], rings[j][t], rings[j + 1][t], rings[j + 1][s], mid_p, tone)


# ---------- faces ----------

static func _mean(p: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for v in p:
		s += v
	return s / p.size()


## A tone on the ramp: 0 its lightest, 1 the working tone.
## A nail is its own finger's skin, lighter and pinker, and never lighter than the skin allows (on a dark hand a pale
## nail read as a white tip).
static func _nail_of(ramp: Array, tone: float) -> Color:
	var c := shade(ramp, tone)
	var pink := (ramp[0] as Color) * Color(1.12, 1.0, 0.98)
	return c.lerp(pink, 0.55)


static func shade(ramp: Array, tone: float) -> Color:
	if tone < 0.0:
		return (ramp[0] as Color).lerp(Color(1, 1, 1), -0.35 * tone)      # a bright lip
	var t := clampf(tone, 0.0, ramp.size() - 1.0)
	var i := mini(int(t), ramp.size() - 2) if ramp.size() > 1 else 0
	return (ramp[i] as Color).lerp(ramp[mini(i + 1, ramp.size() - 1)], t - i)


## One flat face, turned to look away from `inside`.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, tone: float) -> void:
	_face(PackedVector3Array([a, b, c, d]), inside, tone)


func _cap(ring: PackedVector3Array, inside: Vector3, tone: float) -> void:
	_face(ring, inside, tone)


## A face's `reach`, with a small grain of its own, so a mark ends in a ragged line and not in a ring.
func _reach_at(y: float, n: int) -> float:
	var r := REACH_WRIST - 0.18 * clampf(y / 0.29, 0.0, 1.0) if y > 0.0 else REACH_WRIST + 0.12 * clampf(-y / 0.10, 0.0, 1.0)
	if _along >= 0.0:
		r = REACH_WRIST + 0.12 + 0.15 * _along
	return clampf(snappedf(r + ((n * 37) % 25 - 12) * 0.001, 0.001), 0.02, 0.48)


func _face(p: PackedVector3Array, inside: Vector3, tone: float) -> void:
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
	var r := _reach_at(m.y, base)
	for q: Vector3 in p:
		reach.append(r)
		verts.append(Vector3(-q.x if _mirror else q.x, q.y, q.z) * _k)
		norms.append(n)
		tones.append(tone)
	for i in range(1, p.size() - 1):
		# Godot's front faces run clockwise seen from outside
		idx.append_array(PackedInt32Array([base, base + i, base + i + 1] if flip else [base, base + i + 1, base + i]))
