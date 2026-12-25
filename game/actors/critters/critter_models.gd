class_name CritterModels
extends CharacterKit
## Voxel models of the dungeon's small creatures, built from their anatomy at a finer grain than the
## world (a rat at 1/64 m, bugs, spiders and moths at 1/160 m, bats at 1/128 m) so they read as
## animals up close, never lumps.
##
## Bodies are lofted: a cross-section (centre height, half-width, half-height) given at stations
## along the body and swept between them, so they taper like animals do. Legs, antennae and bones
## are solid jointed tubes; wings and ears are filled plates.
##
## Two kinds of model:
##  - rigs (rat): named parts, each a voxel mesh around its own pivot, parented into a hierarchy so a
##    behaviour can swing legs, turn the head and wave the tail (CritterRig assembles them);
##  - flipbooks (beetle, roach, spider, moth, bat): one whole mesh per animation frame, drawn many
##    times over with MultiMesh.
## Model space: x across, y up from the ground (from the body's centre for flyers), z forward.
## Odd-width models are centred on x = 0.5 (one middle column), even ones on x = 0.

const RAT_VOXEL := 1.0 / 64.0
const BUG_VOXEL := 1.0 / 160.0
const BAT_VOXEL := 1.0 / 128.0

var _parts: Array[Dictionary] = []
var _v: VoxelVolume
var _lo := Vector3i.ZERO


func _init() -> void:
	super(VoxelPalette.new(&"critters"))


# ---------- drawing in model space ----------

func _begin(part_name: StringName, parent: StringName, pivot: Vector3, lo: Vector3i, size: Vector3i) -> void:
	_v = new_volume(size)
	_lo = lo
	_parts.append({name = part_name, parent = parent, pivot = pivot, lo = lo, size = size, vol = _v})


func _frame(lo: Vector3i, size: Vector3i) -> void:
	_v = new_volume(size)
	_lo = lo


## The model-space corner of the last flipbook frame built (its mesh offset).
func frame_lo() -> Vector3i:
	return _lo


## Every frame of a flipbook as meshes: kind = &"beetle", &"roach", &"spider", &"moth" or &"bat".
func flipbook(kind: StringName, frames: int) -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	var vox := BAT_VOXEL if kind == &"bat" else BUG_VOXEL
	for f in frames:
		var v: VoxelVolume = call(kind, f)
		out.append(CritterWorld.frame_mesh(v, vox, _lo))
	return out


## Sets one voxel (model coordinates); outside the volume is ignored.
func px(x: int, y: int, z: int, group: StringName, shade: int) -> void:
	var p := Vector3i(x, y, z) - _lo
	var s := _v.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < s.x and p.y < s.y and p.z < s.z:
		_px(_v, p.x, p.y, p.z, group, shade)


## A lofted body: `prof` is [[z, centre_y, half_width, half_height], ...] in rising z; the section is
## an ellipse, interpolated between stations. `paint` (optional) may recolour a voxel:
## paint.call(x, y, z, n) -> [group, shade] or [] for the default shading.
func loft(prof: Array, cx: float, group: StringName, paint := Callable()) -> void:
	var z0: float = prof[0][0]
	var z1: float = prof[prof.size() - 1][0]
	for z in range(floori(z0), ceili(z1)):
		var zc := z + 0.5
		if zc < z0 or zc > z1:
			continue
		var k := 0
		while k < prof.size() - 2 and zc > prof[k + 1][0]:
			k += 1
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var t := clampf((zc - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
		var cy := lerpf(a[1], b[1], t)
		var rx := lerpf(a[2], b[2], t)
		var ry := lerpf(a[3], b[3], t)
		var slope: float = ((b[2] - a[2]) + (b[3] - a[3])) * 0.5 / maxf(b[0] - a[0], 0.001)
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for x in range(floori(cx - rx), ceili(cx + rx) + 1):
				var nx := (x + 0.5 - cx) / rx
				var ny := (y + 0.5 - cy) / ry
				var d := nx * nx + ny * ny
				if d > 1.0:
					continue
				var n := Vector3(nx, ny, -slope * 1.5 * sqrt(d))
				if zc - z0 < 1.0:
					n.z -= 1.0
				elif z1 - zc < 1.0:
					n.z += 1.0
				var g := group
				var s := _shade(n, group)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				px(x, y, z, g, s)


## Shaded ellipsoid (same `paint` hook as loft).
func ell(c: Vector3, r: Vector3, group: StringName, paint := Callable()) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for z in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
			for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
				var n := Vector3((x + 0.5 - c.x) / r.x, (y + 0.5 - c.y) / r.y, (z + 0.5 - c.z) / r.z)
				if n.length() > 1.0:
					continue
				var g := group
				var s := _shade(n, group)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				px(x, y, z, g, s)


## A solid tube from a to b, radius ra -> rb, never thinner than one connected voxel; `shade` >= 0
## paints it flat in that shade instead of form shading.
func tube(a: Vector3, b: Vector3, ra: float, rb: float, group: StringName, shade := -1) -> void:
	ra = maxf(ra, 0.75)
	rb = maxf(rb, 0.75)
	var r := maxf(ra, rb) + 1.0
	var ab := b - a
	for y in range(floori(minf(a.y, b.y) - r), ceili(maxf(a.y, b.y) + r)):
		for z in range(floori(minf(a.z, b.z) - r), ceili(maxf(a.z, b.z) + r)):
			for x in range(floori(minf(a.x, b.x) - r), ceili(maxf(a.x, b.x) + r)):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5)
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				var q := a + ab * t
				if p.distance_to(q) <= lerpf(ra, rb, t):
					px(x, y, z, group, shade if shade >= 0 else _shade(p - q, group))


## A thin plate hinged on a line along z through `hinge`, swung up by `ang` (radians) on `side`
## (-1 left, +1 right). `inside.call(u, v)` decides each voxel: u = distance out along the plate,
## v = z; it returns [group, shade] or [].
func plate(hinge: Vector3, side: int, ang: float, inside: Callable) -> void:
	var d := Vector3(side * cos(ang), sin(ang), 0.0)
	var nrm := Vector3(-side * sin(ang), cos(ang), 0.0)
	var s := _v.get_size()
	for y in s.y:
		for z in s.z:
			for x in s.x:
				var p := Vector3(x + _lo.x + 0.5, y + _lo.y + 0.5, z + _lo.z + 0.5) - hinge
				if absf(p.dot(nrm)) > 0.72:
					continue
				var u := p.dot(d)
				if u < 0.0:
					continue
				var o: Array = inside.call(u, p.z)
				if not o.is_empty():
					_px(_v, x, y, z, o[0], o[1])


static func _in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	var j := poly.size() - 1
	for i in poly.size():
		if (poly[i].y > p.y) != (poly[j].y > p.y) and p.x < (poly[j].x - poly[i].x) * (p.y - poly[i].y) / (poly[j].y - poly[i].y) + poly[i].x:
			inside = not inside
		j = i
	return inside


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# ---------- the rat (a rig) ----------

## A big dungeon rat: a lofted body, heavy over the haunches and narrowing to the neck; a long head
## tapering to a pink nose with whiskers, beady eyes, round ears with pink insides, yellow incisors;
## slender fore-legs with pink hands, haunches over long pink hind feet; a ringed tail in eight links.
func rat() -> Dictionary:
	_parts = []
	var fur := func(x: int, y: int, z: int, n: Vector3) -> Array:
		if n.y < -0.4:
			return [&"ratbelly", 1 if n.y < -0.75 else 0]
		var s := _shade(n, &"ratfur")
		if n.y > 0.6 and absf(n.x) < 0.45:
			s += 1                                          # the darker line down the back
		if VoxelVolume.hash3(x, y, z) < 0.16:
			s += 1                                          # coarse, uneven fur
		return [&"ratfur", mini(s, 3)]
	_begin(&"body", &"", Vector3(0, 5.0, 0), Vector3i(-6, 0, -12), Vector3i(12, 10, 20))
	loft([[-11.5, 4.6, 1.2, 1.3], [-10.5, 4.8, 2.8, 3.0], [-8.0, 5.0, 3.7, 3.9], [-5.0, 5.0, 3.9, 4.0],
			[-1.0, 4.9, 3.4, 3.6], [2.0, 4.9, 2.9, 3.2], [5.0, 5.1, 2.4, 2.7], [6.5, 5.2, 2.1, 2.4]], 0.0, &"ratfur", fur)
	# Haunches: the thighs swell out of the rump's sides.
	for side: int in [-1, 1]:
		ell(Vector3(side * 2.4, 4.4, -6.5), Vector3(1.8, 2.6, 2.8), &"ratfur", fur)
	_begin(&"head", &"body", Vector3(0, 5.4, 5.5), Vector3i(-6, 1, 4), Vector3i(12, 10, 13))
	loft([[5.0, 5.4, 2.2, 2.5], [7.0, 5.5, 2.6, 2.6], [9.0, 5.2, 2.3, 2.2], [11.0, 4.8, 1.7, 1.7],
			[13.0, 4.4, 1.15, 1.2], [14.6, 4.2, 0.75, 0.85]], 0.0, &"ratfur", fur)
	for x: int in [-1, 0]:
		px(x, 4, 15, &"pink", 0)                            # the nose
		px(x, 3, 14, &"tooth", 0)                           # incisors
	for side: int in [-1, 1]:
		var e := -3 if side < 0 else 2                      # one column out from the cheek
		px(e, 6, 9, &"beady", 0)                            # eye, bulging
		px(e - side, 7, 9, &"ratfur", 3)                    # brow
		px(-2 if side < 0 else 1, 4, 13, &"ratbelly", 1)    # whisker pads on the muzzle
		# Ear: a round cup behind the eye, a rim of fur, pink inside facing forward.
		for y in range(7, 10):
			for k in range(0, 3):
				var x := (-2 - k) if side < 0 else (1 + k)
				var r := Vector2(k - 1.0, y - 8.2).length()
				if r > 1.45:
					continue
				px(x, y, 6, &"ratfur", 2)                   # the back of the ear
				px(x, y, 7, &"pink" if r < 1.0 else &"ratfur", 0 if r < 1.0 else 1)
	for side: int in [-1, 1]:
		var sx := float(side)
		_begin(&"leg_fl" if side < 0 else &"leg_fr", &"body", Vector3(2.2 * sx, 4.0, 3.0), Vector3i(-5, 0, 1), Vector3i(10, 6, 7))
		tube(Vector3(2.2 * sx, 4.0, 3.0), Vector3(2.4 * sx, 1.2, 3.8), 1.2, 0.85, &"ratfur")
		for z in range(4, 7):
			px(-3 if side < 0 else 2, 0, z, &"pink", 0 if z == 6 else 1)   # little hands
		_begin(&"leg_hl" if side < 0 else &"leg_hr", &"body", Vector3(2.6 * sx, 4.0, -6.5), Vector3i(-6, 0, -12), Vector3i(12, 6, 9))
		tube(Vector3(2.8 * sx, 3.0, -8.0), Vector3(2.8 * sx, 1.0, -7.0), 1.1, 0.8, &"ratfur")
		for z in range(-9, -3):
			px(-3 if side < 0 else 2, 0, z, &"pink", 0 if z == -4 else 1)  # long hind foot, lighter toes
	# The tail: eight links, thick at the root, ringed pink-grey.
	var parent := &"body"
	for i in 8:
		var z0 := -11.0 - 2.5 * i
		var r := lerpf(1.2, 0.5, i / 7.0)
		var pname := StringName("tail%d" % i)
		_begin(pname, parent, Vector3(0, 4.2, z0), Vector3i(-2, 2, floori(z0) - 4), Vector3i(4, 5, 5))
		var zs := floori(z0)
		for z in range(zs - 3, zs + 1):
			for y in range(2, 7):
				for x in range(-2, 2):
					var q := Vector2(x + 0.5, y + 0.5 - 4.2)
					if q.length() <= maxf(r, 0.6) and z + 0.5 >= z0 - 2.6 and z + 0.5 <= z0 + 0.1:
						px(x, y, z, &"tail", posmod(z, 2) + (1 if q.y < 0.0 else 0))
		parent = pname
	return {voxel = RAT_VOXEL, parts = _parts.duplicate()}


# ---------- flipbooks ----------

## A ground beetle: grooved, domed wing-cases with a seam and a green sheen, a pronotum, a head with
## curved mandibles, eyes and elbowed antennae; six jointed legs in a tripod gait (frames 0 / 1).
func beetle(frame: int) -> VoxelVolume:
	_frame(Vector3i(-13, 0, -10), Vector3i(27, 9, 26))
	var shell := func(x: int, _y: int, z: int, n: Vector3) -> Array:
		if x == 0 and n.y > 0.2 and z < 2:
			return [&"shell", 3]                            # the seam between the wing-cases
		var s := _shade(n, &"shell")
		if n.y > 0.3 and posmod(x, 2) == 0:
			s += 1                                          # grooves along the wing-cases
		if n.y > 0.7 and absf(n.x) < 0.35:
			s = 0                                           # the sheen down the back
		return [&"shell", mini(s, 3)]
	loft([[-8.0, 5.0, 1.5, 1.5], [-7.0, 5.0, 3.5, 2.6], [-5.0, 5.0, 4.8, 3.4], [-2.0, 5.0, 5.2, 3.6],
			[0.0, 5.0, 5.0, 3.4], [1.5, 5.0, 4.6, 3.0], [2.2, 5.0, 4.0, 2.4]], 0.5, &"shell", shell)
	loft([[2.4, 5.0, 3.6, 2.3], [4.0, 5.1, 4.1, 2.6], [5.5, 5.0, 3.7, 2.3], [6.2, 4.9, 3.0, 1.8]], 0.5, &"shell")
	loft([[6.2, 4.6, 2.2, 1.6], [7.5, 4.5, 2.4, 1.6], [9.0, 4.3, 1.6, 1.2]], 0.5, &"chitin")
	for side: int in [-1, 1]:
		var c := 0.5 + side * 2.6
		px(floori(c), 5, 7, &"beady", 1)                    # eyes
		tube(Vector3(0.5 + side * 1.0, 4.0, 8.6), Vector3(0.5 + side * 2.2, 3.8, 10.6), 0.8, 0.7, &"chitin", 0)   # mandibles,
		tube(Vector3(0.5 + side * 2.2, 3.8, 10.6), Vector3(0.5 + side * 0.9, 3.8, 11.8), 0.7, 0.6, &"chitin", 0)  # curving in
		tube(Vector3(0.5 + side * 1.6, 5.2, 8.4), Vector3(0.5 + side * 3.6, 6.6, 10.6), 0.6, 0.6, &"chitin", 1)   # antenna,
		tube(Vector3(0.5 + side * 3.6, 6.6, 10.6), Vector3(0.5 + side * 6.0, 6.8, 13.4), 0.6, 0.6, &"chitin", 1)  # elbowed
	_legs(frame, [4.6, 1.0, -2.2], [4.0, -0.5, -5.0], 2.8, 3.4, 7.0, 10.5, 6.0)
	return _v


## A sewer roach: flat and long, glossy red-brown wings with a seam, a shield with a pale rim over a
## tucked head, very long antennae, cerci at the tail, splayed legs (frames 0 / 1).
func roach(frame: int) -> VoxelVolume:
	_frame(Vector3i(-15, 0, -14), Vector3i(31, 7, 38))
	var wing := func(x: int, _y: int, z: int, n: Vector3) -> Array:
		if x == 0 and n.y > 0.3 and z < 4:
			return [&"roach", 3]
		if n.y > 0.65 and absf(n.x) < 0.4:
			return [&"roach", 0]
		return []
	loft([[-10.0, 3.2, 1.5, 1.0], [-9.0, 3.4, 3.6, 1.6], [-6.0, 3.6, 5.0, 2.0], [-2.0, 3.6, 5.3, 2.1],
			[1.0, 3.6, 5.0, 2.0], [3.0, 3.6, 4.6, 1.8], [4.2, 3.5, 4.0, 1.4]], 0.5, &"roach", wing)
	var shield := func(_x: int, _y: int, _z: int, n: Vector3) -> Array:
		if absf(n.x) > 0.7 or n.z > 0.5:
			return [&"rim", 0 if n.y > 0.0 else 1]
		return [&"roach", 2 if n.y > 0.5 else 3]
	loft([[4.0, 3.8, 4.6, 1.5], [5.5, 3.9, 4.8, 1.6], [7.0, 3.8, 4.2, 1.4], [8.2, 3.6, 3.0, 1.0]], 0.5, &"roach", shield)
	loft([[7.5, 2.8, 2.0, 1.2], [9.0, 2.6, 1.8, 1.1], [10.2, 2.4, 1.0, 0.8]], 0.5, &"chitin")
	for side: int in [-1, 1]:
		px(floori(0.5 + side * 1.7), 3, 9, &"beady", 0)
		tube(Vector3(0.5 + side * 1.0, 3.0, 9.6), Vector3(0.5 + side * 4.0, 3.6, 16.0), 0.55, 0.55, &"chitin", 0)   # antennae
		tube(Vector3(0.5 + side * 4.0, 3.6, 16.0), Vector3(0.5 + side * 9.0, 3.6, 23.0), 0.55, 0.55, &"chitin", 1)
		tube(Vector3(0.5 + side * 1.5, 3.2, -9.5), Vector3(0.5 + side * 2.6, 3.4, -12.5), 0.6, 0.55, &"roach", 3)  # cerci
	_legs(frame, [3.6, 0.0, -3.0], [3.0, -2.0, -8.0], 2.6, 2.6, 8.0, 12.5, 4.6)
	return _v


## Six jointed legs: hips at `hips` z on each side (height hip_y, out hip_x), knees up and out to
## knee_x / knee_y, feet on the ground at foot_x; each pair raked forward / back by `rake`.
## Tripod gait: front-left, middle-right and hind-left step together.
func _legs(frame: int, hips: Array, rake: Array, hip_x: float, hip_y: float, knee_x: float, foot_x: float, knee_y: float) -> void:
	for side: int in [-1, 1]:
		for i in 3:
			var swing := 1.0 if ((i + (0 if side < 0 else 1)) % 2 == frame) else -1.0
			var hz: float = hips[i]
			var rk: float = rake[i]
			var hip := Vector3(0.5 + side * hip_x, hip_y, hz)
			var knee := Vector3(0.5 + side * knee_x, knee_y + (0.8 if swing > 0 else 0.0), hz + rk * 0.4 + swing * 1.0)
			var foot := Vector3(0.5 + side * foot_x, 0.6 + (1.0 if swing > 0 else 0.0), hz + rk + swing * 1.5)
			tube(hip, knee, 0.9, 0.8, &"chitin", 0)
			tube(knee, foot, 0.75, 0.6, &"chitin", 1)


## A cellar spider the size of a hand: a big abdomen with pale chevrons, a narrow waist, a front body
## with a cluster of red eyes, dark red fangs and palps; eight banded legs, knees high (frames 0 / 1).
func spider(frame: int) -> VoxelVolume:
	_frame(Vector3i(-19, 0, -26), Vector3i(39, 17, 46))
	var marks := func(x: int, _y: int, z: int, n: Vector3) -> Array:
		if n.y > 0.4 and (posmod(z + absi(x), 5) == 0 or (x == 0 and posmod(z, 2) == 0)):
			return [&"spidermark", 0 if n.y > 0.75 else 1]  # the folium down the back
		return []
	loft([[-14.0, 7.0, 2.0, 2.0], [-12.5, 7.2, 4.6, 4.4], [-9.0, 7.5, 5.8, 5.4], [-6.0, 7.3, 5.4, 5.0],
			[-3.5, 6.8, 4.0, 3.6], [-2.0, 6.5, 2.2, 2.2]], 0.5, &"spider", marks)
	loft([[-2.0, 6.0, 1.3, 1.3], [-1.0, 6.0, 1.3, 1.3]], 0.5, &"spider")
	loft([[-1.0, 6.0, 3.0, 2.4], [1.0, 6.0, 4.0, 3.0], [4.0, 6.0, 4.0, 2.9], [6.0, 5.8, 3.2, 2.3], [7.0, 5.6, 2.2, 1.6]], 0.5, &"spider")
	for e: Array in [[-1, 7, 7, 0], [2, 7, 7, 0], [-2, 8, 6, 1], [3, 8, 6, 1], [0, 8, 7, 1], [1, 8, 7, 1]]:
		px(e[0], e[1], e[2], &"spidereye", e[3])
	for side: int in [-1, 1]:
		tube(Vector3(0.5 + side * 1.0, 5.0, 7.0), Vector3(0.5 + side * 1.0, 3.2, 8.2), 0.9, 0.7, &"spidereye", 1)   # fangs
		tube(Vector3(0.5 + side * 2.0, 5.0, 6.5), Vector3(0.5 + side * 3.5, 4.6, 9.5), 0.7, 0.6, &"spider", 1)      # palps
		tube(Vector3(0.5 + side * 3.5, 4.6, 9.5), Vector3(0.5 + side * 3.5, 1.8, 10.5), 0.6, 0.6, &"spider", 2)
		for i in 4:
			var swing := 1.0 if ((i + (0 if side < 0 else 1)) % 2 == frame) else -1.0
			var hz := 5.0 - i * 2.0
			var rk := [10.0, 3.0, -4.0, -11.0][i] as float
			var hip := Vector3(0.5 + side * 3.0, 6.0, hz)
			var knee := Vector3(0.5 + side * 10.0, 14.0 + (0.8 if swing > 0 else 0.0), hz + rk * 0.5 + swing * 1.0)
			var foot := Vector3(0.5 + side * 17.0, 0.6 + (1.2 if swing > 0 else 0.0), hz + rk + swing * 1.6)
			var mid := knee.lerp(foot, 0.5)
			tube(hip, knee, 1.0, 0.85, &"spider", 1)        # banded: dark femur, pale knee, dark shin, pale foot
			px(floori(knee.x), floori(knee.y), floori(knee.z), &"spidermark", 1)
			tube(knee, mid, 0.8, 0.7, &"spider", 2)
			tube(mid, foot, 0.7, 0.6, &"spider", 3)
			px(floori(mid.x), floori(mid.y), floori(mid.z), &"spidermark", 1)
	return _v


## A dusty moth: furry banded body, a fluffy head, feathered antennae; forewings with wavy bands and
## an eye-spot over rounder hindwings. frame 0 = wings up, 1 = level, 2 = down. Origin at its centre.
func moth(frame: int) -> VoxelVolume:
	_frame(Vector3i(-17, -14, -10), Vector3i(35, 29, 18))
	var bands := func(_x: int, _y: int, z: int, n: Vector3) -> Array:
		return [&"mothbody", 1 if posmod(z, 2) == 0 and z < 0 else (0 if n.y > 0.0 else 1)]
	loft([[-6.0, 0.0, 0.8, 0.8], [-4.0, 0.0, 1.8, 1.8], [-1.0, 0.0, 2.0, 2.0], [1.0, 0.1, 2.1, 2.1], [2.0, 0.2, 1.7, 1.7]], 0.5, &"mothbody", bands)
	ell(Vector3(0.5, 0.4, 3.4), Vector3(1.7, 1.6, 1.4), &"mothbody")
	var ang := [0.95, 0.05, -0.6][frame] as float
	var fore := PackedVector2Array([Vector2(0, 3.5), Vector2(15, 1.5), Vector2(16, -1.5), Vector2(13, -4.5), Vector2(6, -3.5), Vector2(0, -1.0)])
	var hind := PackedVector2Array([Vector2(0, -1.0), Vector2(7, -3.0), Vector2(10, -6.0), Vector2(7, -9.0), Vector2(2, -8.0), Vector2(0, -4.0)])
	for side: int in [-1, 1]:
		px(0 if side < 0 else 1, 1, 4, &"beady", 0)
		px(-1 if side < 0 else 2, 1, 4, &"beady", 0)
		tube(Vector3(0.5 + side * 0.8, 1.5, 4.2), Vector3(0.5 + side * 3.5, 3.0, 7.5), 0.55, 0.55, &"moth", 2)
		tube(Vector3(0.5 + side * 2.0, 2.4, 6.0), Vector3(0.5 + side * 3.2, 2.4, 5.6), 0.5, 0.5, &"moth", 2)   # a barb
		plate(Vector3(0.5 + side * 1.6, 0.6, 0.0), side, ang, func(u: float, v: float) -> Array:
			var p := Vector2(u, v)
			if _in_poly(p, fore):
				var spot := p.distance_to(Vector2(10.0, -1.0))
				if spot < 1.3:
					return [&"spider", 3]                   # the eye-spot, dark
				if spot < 2.2:
					return [&"moth", 0]                     # ringed pale
				if sin(u * 0.9 + v * 0.6) > 0.82:
					return [&"moth", 2]                     # wavy bands
				return [&"moth", 3 if u > 13.0 else 1]      # dusky tips
			if _in_poly(p, hind):
				return [&"moth", 2 if p.distance_to(Vector2(4, -5)) < 2.0 else 1]
			return [])
	return _v


## A bat: furry body, a pug face with tall ears, finger-boned wings with a scalloped trailing edge,
## feet trailing behind. Frames 0..3 are the flap (up, level, down, level); frame 4 has the wings
## folded down its sides for hanging. Origin at the body's centre.
func bat(frame: int) -> VoxelVolume:
	_frame(Vector3i(-24, -22, -12), Vector3i(49, 45, 24))
	var fur := func(x: int, y: int, z: int, n: Vector3) -> Array:
		var s := _shade(n, &"batfur") + (1 if VoxelVolume.hash3(x, y, z) < 0.2 else 0)
		return [&"batfur", mini(s, 3)]
	loft([[-5.0, 0.0, 1.2, 1.2], [-3.5, 0.0, 2.4, 2.2], [-1.0, 0.0, 2.8, 2.6], [1.5, 0.2, 2.6, 2.4], [3.0, 0.4, 2.2, 2.0]], 0.5, &"batfur", fur)
	loft([[3.0, 0.5, 2.2, 2.0], [5.0, 0.6, 2.4, 2.2], [6.5, 0.4, 1.8, 1.7], [7.6, 0.1, 1.2, 1.1], [8.2, 0.0, 0.8, 0.8]], 0.5, &"batfur", fur)
	px(0, 0, 8, &"membrane", 0)                             # pug nose
	px(1, 0, 8, &"membrane", 0)
	for side: int in [-1, 1]:
		px(-2 if side < 0 else 3, 1, 6, &"beady", 0)
		tube(Vector3(0.5 + side * 1.4, 2.0, 5.0), Vector3(0.5 + side * 2.8, 6.4, 4.2), 1.1, 0.6, &"membrane", 0)   # tall ears
		tube(Vector3(0.5 + side * 1.0, -1.6, -4.5), Vector3(0.5 + side * 1.6, -2.4, -7.0), 0.7, 0.6, &"batbone", 1) # feet
	var folded := frame == 4
	var ang := [0.9, 0.08, -0.8, 0.3, -1.45][frame] as float
	var k := 0.38 if folded else 1.0
	var wrist := Vector2(8.0, 3.0) * Vector2(k, 1.0)
	var tips: Array[Vector2] = [Vector2(20, 0), Vector2(18, -6), Vector2(13, -9), Vector2(7.5, -8)]
	var poly := PackedVector2Array([Vector2(0, 1.5), wrist])
	for i in tips.size():
		poly.append(tips[i] * Vector2(k, 1.0))
		if i < tips.size() - 1:
			poly.append(((tips[i] + tips[i + 1]) * 0.5 - (tips[i + 1] - tips[i]).orthogonal().normalized() * 1.8) * Vector2(k, 1.0))
	poly.append(Vector2(0, -5.0))
	for side: int in [-1, 1]:
		plate(Vector3(0.5 + side * 2.0, 0.6, 0.5), side, ang, func(u: float, v: float) -> Array:
			var p := Vector2(u, v)
			if not _in_poly(p, poly):
				return []
			if _seg_dist(p, Vector2(0, 1.5), wrist) < 0.8:
				return [&"batbone", 0]                      # the forearm, leading edge
			for t: Vector2 in tips:
				if _seg_dist(p, wrist, t * Vector2(k, 1.0)) < 0.6:
					return [&"batbone", 1]                  # finger bones
			return [&"membrane", 1 + int(u / (20.0 * k) * 1.99)])
	return _v
