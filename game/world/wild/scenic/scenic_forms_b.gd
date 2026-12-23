extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, second hand (desert_dunes to obsidian_fields): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["singing_slope", "door_in_sand", "lantern_row", "butter_hole", "breathing_ring", "post_office",
	"blue_nave", "the_waltz", "cairn_of_names", "two_crofts", "ladder_tree", "frog_choir",
	"needle_bridge", "river_goes_home", "upside_down_boat", "heron_court", "lamp_trees", "stilt_shrine", "stump_school",
	"borrowed_axe", "street_of_lamps", "kings_picnic", "sharing_stone", "palm_of_debts", "black_mirror", "ember_nursery"]
# the metals among the palette's roles, named once
const H_IRON := "iron"        # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_GOLD := "gold"        # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_BRASS := "brass"      # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_BRONZE := "bronze"    # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_SILVER := "silver"    # theme-lint: ok (a colour role's id in scenic_palette.json)


# ------------------------------------------------------------------ this hand's own tools

## A surface `at(u, v)` over the unit square in nu x nv facets, coloured at its corners by `paint(u, v)`; `side` -1 turns its face.
func h_sheet(at: Callable, nu: int, nv: int, paint: Callable, side := 1.0, kind := STONE, lit := false, both := false) -> void:
	var ps := PackedVector3Array()
	var cs := PackedColorArray()
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / float(nu)
			var w := float(j) / float(nv)
			var q: Vector3 = at.call(u, w)
			var cc: Color = paint.call(u, w)
			ps.append(q)
			cs.append(cc)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var d := b + nu + 1
			var e := a + nu + 1
			h_face(ps[a], ps[b], ps[d], cs[a], cs[b], cs[d], side, kind, lit, both)
			h_face(ps[a], ps[d], ps[e], cs[a], cs[d], cs[e], side, kind, lit, both)


## A Callable's answer as the vector it is (typed: worker threads compute with it).
func h_v(q: Vector3) -> Vector3:
	return q


func h_face(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color, side := 1.0, kind := STONE, lit := false, both := false) -> void:
	var nm := (b - a).cross(d - a) * side
	if nm.length() < 1e-7:
		return
	tri(a, b, d, nm.normalized(), ca, cb, cd, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


## A smooth noise over the plane, 0..1.
func h_noise(x: float, z: float) -> float:
	var i := floorf(x)
	var j := floorf(z)
	var fx := smoothstep(0.0, 1.0, x - i)
	var fz := smoothstep(0.0, 1.0, z - j)
	var a := lerpf(VoxelVolume.hash3(int(i), int(j), sd + 61), VoxelVolume.hash3(int(i) + 1, int(j), sd + 61), fx)
	var b := lerpf(VoxelVolume.hash3(int(i), int(j) + 1, sd + 61), VoxelVolume.hash3(int(i) + 1, int(j) + 1, sd + 61), fx)
	return lerpf(a, b, fz)


## A role's middle shade mixed towards another's.
func h_mix(a: String, b: String, t: float, k := 1.0) -> Color:
	return col(a, 0.5, k).lerp(col(b, 0.5, k), clampf(t, 0.0, 1.0))


## A flat strip along `pts`, `w` wide (threads, seams, streaks): lies with its face up when `up` says so.
func h_ribbon(pts: PackedVector3Array, w: float, role: String, lit := false, up := Vector3.UP, taper := 1.0, tone := 1.0) -> void:
	var last := float(pts.size() - 1)
	for i in pts.size() - 1:
		var s := (pts[i + 1] - pts[i]).cross(up).normalized() * w * 0.5
		var k0 := lerpf(1.0, taper, float(i) / last)
		var k1 := lerpf(1.0, taper, float(i + 1) / last)
		var cc := col(role, r(), tone)
		quad(pts[i] - s * k0, pts[i] + s * k0, pts[i + 1] + s * k1, pts[i + 1] - s * k1, up, cc, STONE, lit, true)


## Water whose level is the highest ground under it, with a bank that runs out onto the ground. Returns the level.
func h_tarn(x: float, z: float, rx: float, rz: float, bank: String, up := 0.06, wide := 1.2, high := 0.12) -> float:
	var y := gy(x, z)
	for i in 16:
		var a := TAU * float(i) / 16.0
		y = maxf(y, gy(x + cos(a) * rx, z + sin(a) * rz))
	y = minf(y, gy(x, z) + 0.9) + up
	pool(Vector3(x, y, z), rx * 0.95, rz * 0.95, 0.0, 34)
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var bump := 0.08 * sin(a * 5.0 + float(sd)) + 0.05 * sin(a * 11.0)
		var d := lerpf(0.92, 1.0 + bump * 0.6, w * 2.0) if w < 0.5 else 1.0 + bump * 0.6 + (w - 0.5) * 2.0 * wide / minf(rx, rz)
		var px := x + cos(a) * rx * d
		var pz := z + sin(a) * rz * d
		if w < 0.1:
			return Vector3(px, y - 0.10, pz)
		return Vector3(px, y + high * (1.0 + bump * 5.0), pz) if w < 0.6 else on(px, pz, -0.02)
		, 34, 2, func(u: float, w: float) -> Color: return col(bank, h_noise(u * 34.0, w * 5.0), 0.62 if w < 0.1 else lerpf(0.86, 1.1, h_noise(u * 30.0, 4.0))))
	return y


## Rushes or reeds standing out of water or ground round (x, z) at the height y.
func h_rushes(x: float, y: float, z: float, rad: float, count: int, high: float, role := "reed") -> void:
	for i in count:
		var o := Vector3(x + rr(-rad, rad), y - 0.05, z + rr(-rad, rad))
		var h := high * rr(0.6, 1.15)
		leaf(o, Vector3(rr(-0.2, 0.2), 1.0, rr(-0.2, 0.2)), h, 0.045, Vector3(0, 0.5, 1), col(role, r(), 0.65), col(role, r(), 1.15), 0.7)
		if posmod(i, 5) == 0:
			bough(o, o + Vector3(0.03, h * 1.02, 0), 0.010, 0.008, role, 3, 0.0, 1)
			limb(PackedVector3Array([o + Vector3(0.03, h * 1.02, 0), o + Vector3(0.04, h * 1.02 + 0.2, 0)]), PackedFloat32Array([0.032, 0.028]), "bark", 5)


## An iron lantern hanging from `o`: ring, cap, four bars, a foot, and its light.
func h_lantern(o: Vector3, s: float, glows := "flame", burning := true) -> void:
	bough(o, o - Vector3(0, 0.12 * s, 0), 0.015 * s, 0.015 * s, H_IRON, 3, 0.0, 1)
	lathe(o - Vector3(0, 0.34 * s, 0), PackedVector2Array([Vector2(0.21, 0.0) * s, Vector2(0.15, 0.09) * s, Vector2(0.06, 0.16) * s, Vector2(0.03, 0.24) * s]), H_IRON, 6)
	for k in 6:
		var q := _ring_pt(TAU * float(k) / 6.0, 0.14 * s)
		box(o + q - Vector3(0, 0.53 * s, 0), Vector3(0.022, 0.40, 0.022) * s, H_IRON)
	lathe(o - Vector3(0, 0.80 * s, 0), PackedVector2Array([Vector2(0.05, 0.0) * s, Vector2(0.18, 0.04) * s, Vector2(0.17, 0.09) * s, Vector2(0.0, 0.09) * s]), H_IRON, 6)
	if burning:
		light(o - Vector3(0, 0.52 * s, 0), 0.10 * s, glows)


## Sand in low wind ripples round (x, z), dying out at its rim.
func h_ripples(x: float, z: float, rx: float, rz: float, step := 0.55, high := 0.07) -> void:
	h_sheet(func(u: float, w: float) -> Vector3:
		var px := (u * 2.0 - 1.0)
		var pz := (w * 2.0 - 1.0)
		var edge := sqrt(maxf(1.0 - pz * pz, 0.0))
		var k := minf(1.0 - absf(px), 1.0 - absf(pz)) * 2.0
		var ax := px * edge * rx * (1.0 + 0.10 * sin(w * 19.0))
		var phase := (pz * rz + 0.5 * sin(ax * 0.55) + 0.22 * sin(ax * 1.7)) / step
		return on(x + ax, z + pz * rz, -0.02 + (0.05 + high * absf(sin(phase * PI))) * smoothstep(0.0, 0.35, k))
		, 22, int(rz * 2.0 / step * 3.0), func(u: float, w: float) -> Color: return h_mix("sand", "cream", 0.45 * h_noise(u * 9.0, w * 14.0), lerpf(0.88, 1.06, h_noise(u * 5.0 + 9.0, w * 40.0))), -1.0)


# ------------------------------------------------------------------ desert_dunes

func h_dune_crest(s: float) -> Vector3:
	var w := maxf(1.0 - s * s, 0.0)
	return Vector3(15.5 * s, 7.8 * pow(w, 0.85), -11.2 + 14.5 * s * s + 0.45 * sin(s * 6.0) * w)


func h_dune_lee(s: float, t: float) -> Vector3:
	var o := h_dune_crest(s)
	var d := Vector3(-s * 0.9, 0, 1).normalized() * (o.y * 1.34 + 0.05)
	var q := o + d * t
	return on(q.x, q.z, o.y * pow(1.0 - t, 1.12) - 0.04 * t)


## The dune that booms: a crescent with its arms round him, a razor edge, its steep side in ripples and one long slide.
func _singing_slope() -> void:
	h_sheet(func(u: float, w: float) -> Vector3:
		var q := h_dune_lee(u * 2.0 - 1.0, w)
		var k := sin(PI * w) * sin(PI * u) * smoothstep(0.03, 0.09, absf(u - 0.575 + 0.03 * w))
		return q + Vector3(0, 0.10 * k * sin(w * 78.0 + 2.2 * sin(u * 13.0)), 0)
		, 40, 48, func(u: float, w: float) -> Color:
			var rip := 0.5 + 0.5 * sin(w * 78.0 + 2.2 * sin(u * 13.0) + 0.9)
			return h_mix("sand", "violet", 0.38 * smoothstep(0.50, 0.95, u) * (1.0 - 0.4 * w), lerpf(0.84, 1.08, rip)), -1.0)
	h_sheet(func(u: float, w: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var o := h_dune_crest(s)
		var q := o + Vector3(s * 0.7, 0, -1).normalized() * (2.0 + o.y * 1.55) * w
		return on(q.x, q.z, o.y * pow(0.5 + 0.5 * cos(PI * w), 0.9) - 0.05 * w)
		, 40, 12, func(u: float, w: float) -> Color: return h_mix("sand", "cream", 0.55 * (1.0 - w) * h_noise(u * 8.0, w * 3.0) + 0.2, 1.05))
	h_sheet(func(u: float, w: float) -> Vector3:                              # the slide: a trough with its two banks, a heap at the foot
		var a := u * 2.0 - 1.0
		var s := 0.16 - 0.06 * w + 0.012 * sin(w * 9.0)
		var q := h_dune_lee(s, lerpf(0.015, 0.94, w)) + Vector3(a * lerpf(0.42, 0.72, w), 0, 0)
		var lip := 1.0 - absf(absf(a) - 0.66) / 0.34
		return q + Vector3(0, 0.12 + 0.20 * lip * minf(w * 6.0, 1.0) + 0.45 * smoothstep(0.86, 1.0, w) * (1.0 - a * a), 0)
		, 6, 34, func(u: float, w: float) -> Color: return h_mix("sand", "ochre", 0.45 * (1.0 - absf(u * 2.0 - 1.0)), lerpf(0.80, 1.12, absf(u * 2.0 - 1.0))), -1.0)
	for i in 150:                                                             # sand smoking off the edge, grain by grain
		var o := h_dune_crest(rr(-0.85, 0.85))
		var t := r() * r()
		gem(on(o.x + 1.2 * t, o.z + 2.2 * t, o.y + 0.05 + 0.75 * t * r() - 0.9 * t), rr(0.02, 0.045), 0.02, "sand", false)
	var edge := PackedVector3Array()
	for i in 41:
		var o := h_dune_crest(lerpf(-0.97, 0.97, float(i) / 40.0))
		edge.append(on(o.x, o.z, o.y + 0.02))
	h_ribbon(edge, 0.16, "cream", false, Vector3(0, 1, 0.3), 1.0, 1.05)
	h_ripples(0.0, 2.4, 8.5, 3.6, 0.6, 0.06)
	for k in 9:                                                               # one line of steps, to the foot and no further
		patch(-0.9 + 0.11 * float(k) + 0.16 * float(posmod(k, 2)), 4.6 - 0.52 * float(k), 0.09, 0.15, "ochre", 0.10, 1, 7, 0.1, 0.8)
	for x: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		var o := h_dune_crest(x / 15.5)
		_solid(on(x, o.z - 1.0, o.y * 0.35), Vector3(4.6, o.y * 0.8, o.y * 0.9))


## The door that is left of a house: blue, framed, freshly painted, with nothing on either side of it.
func _door_in_sand() -> void:
	h_ripples(0.0, -1.2, 9.5, 7.4, 0.62, 0.09)
	for q: Array in [[-7.5, -9.5, 8.0, 1.9, 0.25], [6.0, -11.5, 9.5, 2.6, -0.2], [13.0, -6.0, 5.5, 1.1, 0.5]]:       # dunes behind
		var x0 := float(q[0])
		var z0 := float(q[1])
		var l := float(q[2])
		var h := float(q[3])
		var turn := float(q[4])
		for face: float in [1.0, -1.0]:
			h_sheet(func(u: float, w: float) -> Vector3:
				var a := u * 2.0 - 1.0
				var c0 := maxf(1.0 - a * a, 0.0)
				var d := (0.9 * a * a - 0.3 + face * w * h * (1.5 if face > 0.0 else 2.4) * c0)
				return on(x0 + a * l + d * turn, z0 + d + a * l * turn, h * pow(c0, 0.9) * (pow(1.0 - w, 1.15) if face > 0.0 else 0.5 + 0.5 * cos(PI * w)) - 0.05)
				, 18, 9, func(u: float, w: float) -> Color: return h_mix("sand", "cream", 0.3 * h_noise(u * 9.0, w * 6.0), 0.96 if face > 0.0 else 1.05), -face)
	var o := on(0.0, -1.7)
	_put(o, 0.10, func() -> void:
		box(Vector3(0, 0.10, 0.05), Vector3(1.75, 0.20, 0.62), "stone", 0.0, 0.0, 0.0, 1.0, STONE)            # the sill, worn in its middle
		box(Vector3(0, 0.215, 0.18), Vector3(0.62, 0.03, 0.26), "chalk", 0.0, 0.0, 0.0, 0.95, STONE)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.68 * s, 1.36, 0), Vector3(0.24, 2.34, 0.30), "plank")
			box(Vector3(0.68 * s, 0.36, 0.02), Vector3(0.32, 0.34, 0.38), "plank", 0.0, 0.0, 0.0, 1.15)
			box(Vector3(0.68 * s, 2.42, 0.02), Vector3(0.34, 0.12, 0.38), "wood", 0.0, 0.0, 0.0, 1.1)
			for k in 7:                                                                                         # carved: a vine of lozenges up each post
				gem(Vector3((0.68 + 0.03 * (1.0 if posmod(k, 2) == 0 else -1.0)) * s, 0.72 + 0.25 * float(k), 0.155), 0.062, 0.105, "wood", false)
			limb(PackedVector3Array([Vector3(0.80 * s, 2.46, 0.0), Vector3(1.02 * s, 2.60, 0.0), Vector3(1.04 * s, 2.78, 0.0), Vector3(0.88 * s, 2.80, 0.0)]), PackedFloat32Array([0.09, 0.075, 0.055, 0.03]), "plank", 6)
		box(Vector3(0, 2.60, 0), Vector3(1.75, 0.26, 0.34), "plank")
		box(Vector3(0, 2.77, 0.02), Vector3(1.95, 0.09, 0.46), "wood", 0.0, 0.0, 0.0, 1.1)
		for k in 9:                                                                                             # the pediment: a rising sun in fretwork
			var a := PI * (float(k) + 0.5) / 9.0
			var a0 := PI * float(k) / 9.0
			var a1 := PI * float(k + 1) / 9.0
			var f := func(q: float, rad: float, zz: float) -> Vector3: return Vector3(cos(q) * rad, 2.81 + sin(q) * rad * 0.62, zz)
			var cc := col("wood" if posmod(k, 2) == 0 else "plank", r(), 1.1)
			for zz: float in [0.10, -0.10]:
				quad(f.call(a0, 0.20, zz), f.call(a1, 0.20, zz), f.call(a1, 0.86, zz), f.call(a0, 0.86, zz), Vector3(0, 0, signf(zz)), cc, WOOD)
			quad(f.call(a0, 0.86, -0.10), f.call(a1, 0.86, -0.10), f.call(a1, 0.86, 0.10), f.call(a0, 0.86, 0.10), Vector3(cos(a), sin(a), 0), cc, WOOD)
			gem(f.call(a, 0.60, 0.11), 0.05, 0.05, H_GOLD, false)
		mass(Vector3(0, 2.86, 0.05), Vector3(0.19, 0.17, 0.12), H_GOLD, 0.05, 1.0, 0.0, 1.0, STONE)
		box(Vector3(0, 1.33, -0.02), Vector3(1.12, 2.28, 0.09), "skyblue", 0.0, 0.0, 0.0, 0.86)                # the leaf, its panels
		for q: Array in [[-0.27, 1.92, 0.40, 0.84], [0.27, 1.92, 0.40, 0.84], [-0.27, 0.72, 0.40, 0.80], [0.27, 0.72, 0.40, 0.80]]:
			for zz: float in [0.03, -0.07]:
				box(Vector3(float(q[0]), float(q[1]), zz), Vector3(float(q[2]), float(q[3]), 0.05), "skyblue", 0.0, 0.0, 0.0, 1.16)
				box(Vector3(float(q[0]), float(q[1]), zz * 1.12), Vector3(float(q[2]) - 0.14, float(q[3]) - 0.14, 0.06), "skyblue", 0.0, 0.0, 0.0, 0.94)
		mass(Vector3(0, 1.56, 0.07), Vector3(0.075, 0.085, 0.06), H_BRASS, 0.1, 1.2, 0.0, 1.0, STONE)           # the knocker: a ring in a beast's mouth
		for k in 9:
			var a0 := TAU * float(k) / 9.0
			var a1 := TAU * float(k + 1) / 9.0
			limb(PackedVector3Array([Vector3(sin(a0) * 0.095, 1.44 + cos(a0) * 0.095, 0.11), Vector3(sin(a1) * 0.095, 1.44 + cos(a1) * 0.095, 0.11)]), PackedFloat32Array([0.018, 0.018]), H_BRASS, 4)
		gem(Vector3(0.44, 1.22, 0.07), 0.05, 0.05, H_BRASS, false))
	_solid(o + Vector3(0, 1.4, 0), Vector3(1.8, 2.8, 0.45), 0.10)
	for q: Array in [[-1.75, 0.36, 1.0], [1.35, 0.25, 0.8]]:                       # sand leaning against its feet
		mass(on(float(q[0]) * 0.72, -1.75, -0.05), Vector3(0.85, float(q[1]), 0.55), "sand", 0.10, 1.02, 0.0, 1.0, STONE, -0.2)
	var p0 := on(1.18, -1.05, 0.05)
	lathe(p0, PackedVector2Array([Vector2(0.12, 0), Vector2(0.17, 0.10), Vector2(0.17, 0.20), Vector2(0.14, 0.24), Vector2(0.15, 0.27), Vector2(0.12, 0.27), Vector2(0.11, 0.21), Vector2(0.0, 0.21)]), "clay", 10)
	lathe(p0, PackedVector2Array([Vector2(0.155, 0.27), Vector2(0.115, 0.285), Vector2(0.11, 0.225), Vector2(0, 0.225)]), "skyblue", 10)
	for k in 4:
		h_ribbon(PackedVector3Array([p0 + _ring_pt(1.1 + 0.4 * float(k), 0.16) + Vector3(0, 0.27, 0), p0 + _ring_pt(1.1 + 0.4 * float(k), 0.182) + Vector3(0, 0.27 - rr(0.06, 0.15), 0)]), 0.035, "skyblue", false, _ring_pt(1.1 + 0.4 * float(k), 1.0))
	bough(p0 + Vector3(0.02, 0.24, 0), p0 + Vector3(0.26, 0.47, 0.06), 0.014, 0.012, "wood", 4, 0.0, 1)
	bough(p0 + Vector3(-0.02, 0.20, 0), p0 + Vector3(0.05, 0.27, 0.01), 0.030, 0.022, "skyblue", 5, 0.0, 1)
	for k in 11:                                                               # she knocks, and she comes from two days away
		var t := float(k) / 10.0
		patch(lerpf(0.15, 2.6, t * t) + 0.14 * float(posmod(k, 2)), lerpf(-1.0, 4.6, t), 0.08, 0.14, "ochre", 0.12, 1, 7, 0.1, 0.8)


# ------------------------------------------------------------------ fen

## Eleven tarred posts out across black water, a green light on each that burns nothing.
func _lantern_row() -> void:
	var y := h_tarn(1.5, -13.2, 12.5, 11.4, "mud", 0.06, 1.8, 0.16)
	var pts := PackedVector3Array()
	for i in 11:
		var t := float(i) / 10.0
		pts.append(Vector3(-1.9 + 8.6 * sin(PI * t * 0.92), y, -2.5 - 18.6 * t))
	for i in 11:
		var o := pts[i]
		var lean_v := Vector3(rr(-0.42, 0.42), 0, rr(-0.28, 0.28))
		var h := rr(2.7, 3.3)
		var top := o + lean_v + Vector3(0, h, 0)
		limb(PackedVector3Array([o - Vector3(0, 0.6, 0), o + lean_v * 0.4 + Vector3(0, h * 0.45, 0), top]), PackedFloat32Array([0.17, 0.14, 0.11]), "tar", 7, 0.25)
		limb(PackedVector3Array([o + Vector3(0, -0.1, 0), o + lean_v * 0.06 + Vector3(0, 0.26, 0)]), PackedFloat32Array([0.18, 0.165]), "moss", 7, 0.4)
		var s := -1.0 if posmod(i, 2) == 0 else 1.0
		var arm := Vector3(0.62 * s, 0.05, 0.14)
		bough(top - Vector3(0, 0.22, 0), top + arm, 0.05, 0.04, "tar", 5, 0.0, 1)
		bough(top - Vector3(0, 0.68, 0), top + arm * 0.62 - Vector3(0, 0.05, 0), 0.03, 0.03, "tar", 4, 0.0, 1)
		h_lantern(top + arm * 0.92, 1.25, "wisp")
		for k in 5:                                                             # it lies on the water under each
			var q := Vector3(top.x + arm.x + rr(-0.10, 0.10), y + 0.012, o.z + 0.45 + 0.36 * float(k))
			if q.z > -3.2:
				continue
			h_ribbon(PackedVector3Array([q - Vector3(rr(0.06, 0.24) / (1.0 + 0.3 * float(k)), 0, 0), q + Vector3(rr(0.06, 0.24) / (1.0 + 0.3 * float(k)), 0, 0)]), 0.05, "wisp", true)
		_solid(o + Vector3(0, 1.3, 0), Vector3(0.4, 2.8, 0.4))
		if i == 10:
			continue
		var to := pts[i + 1] - o                                                # rotten planks between
		var yaw := atan2(-to.z, to.x)
		var n_boards := 7
		for k in n_boards:
			if r() < 0.12 + 0.045 * float(i):
				continue
			var q := o + to * (float(k) + 0.5) / float(n_boards) + Vector3(0, 0.36 + rr(-0.05, 0.03) - (0.22 if r() < 0.12 else 0.0), 0)
			box(q, Vector3(0.23, 0.05, rr(0.85, 1.15)), "dead" if r() < 0.4 else "plank", yaw + rr(-0.12, 0.12), rr(-0.08, 0.08), rr(-0.08, 0.08), rr(0.55, 0.85))
		for s2: float in [-0.36, 0.36]:
			var side := to.normalized().cross(Vector3.UP) * s2
			bough(o + side + Vector3(0, 0.27, 0), o + to + side + Vector3(0, 0.27, 0), 0.05, 0.045, "tar", 4, -0.02, 2)
	_put(pts[10] + Vector3(-3.4, 0.0, 1.6), 0.5, func() -> void:                 # the ferryman's own punt, awash
		h_hull(Vector3(0, -0.42, 0), 4.2, 0.62, 0.62, 1.0, "tar", 4, 0.13))
	for q: Array in [[-6.5, -4.5, 1.4], [-9.5, -10.0, 1.6], [9.5, -4.8, 1.5], [12.4, -11.5, 1.5], [-6.8, -20.5, 1.6], [6.0, -23.2, 1.7]]:
		h_rushes(float(q[0]), gy(float(q[0]), float(q[1])), float(q[1]), float(q[2]), 60, 1.9)
	for i in 12:
		var a := rr(0.0, TAU)
		h_pad(Vector3(1.5 + cos(a) * rr(8.0, 11.0), y + 0.012, -13.0 + sin(a) * rr(7.5, 10.0)), rr(0.2, 0.34), "lily", 0.7)


## A boat's hull along x, planked in strakes; up 1: afloat, its keel at o; -1: keel up, its rim at o. l long, b half its beam, d deep.
func h_hull(o: Vector3, l: float, b: float, d: float, up: float, role: String, strakes := 6, tilt := 0.0, tone := 1.0) -> void:
	var bs := Basis(Vector3.BACK, tilt)
	var f := func(u: float, s: float, out: float) -> Vector3:
		var w := b * pow(maxf(sin(PI * clampf(u, 0.0, 1.0)), 0.0), 0.62)
		var keel := d * 0.30 * pow(absf(u * 2.0 - 1.0), 3.0)
		var hh := lerpf(keel, d * (1.0 + 0.12 * pow(absf(u * 2.0 - 1.0), 2.0) * (1.0 if up > 0.0 else 0.0)), pow(absf(s), 1.55))
		var x := (u - 0.5) * l * lerpf(0.93, 1.0, absf(s))
		return o + bs * Vector3(x, hh if up > 0.0 else d - hh, signf(s) * (w * pow(sin(absf(s) * PI * 0.5), 0.75) + out * minf(w * 4.0, 1.0)))
	for sd2: float in [-1.0, 1.0]:
		for k in strakes:
			var s0 := float(k) / float(strakes) * sd2
			var s1 := (float(k) + 1.06) / float(strakes) * sd2
			for i in 16:
				var u0 := float(i) / 16.0
				var u1 := float(i + 1) / 16.0
				var a: Vector3 = f.call(u0, s0, 0.0)
				var e: Vector3 = f.call(u1, s0, 0.0)
				var g0: Vector3 = f.call(u1, s1, 0.045)
				var g1: Vector3 = f.call(u0, s1, 0.045)
				var nm := (e - a).cross(g1 - a) + (g0 - g1).cross(g0 - e)
				if nm.length() < 1e-7:
					continue
				nm = nm.normalized()
				if nm.dot(Vector3(0, -0.4 * up, sd2)) < 0.0:
					nm = -nm
				var board := posmod(i + k * 3, 6)
				var cc := col(role, VoxelVolume.hash3(k, int(sd2) + 4, floori(float(i + k * 3) / 6.0) + sd), tone * (1.0 if board != 0 else 0.84))
				quad(a, e, g0, g1, nm, cc, WOOD, false, up > 0.0)
				if up < 0.0 or k == strakes - 1:                               # the edge of the lap
					var g2: Vector3 = f.call(u0, s1, 0.0)
					var g3: Vector3 = f.call(u1, s1, 0.0)
					var dark := col(role, 0.5, tone * 0.45)
					quad(g1, g0, g3, g2, Vector3(0, -up, 0), dark, WOOD, false, true)
	var spine := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 13:
		spine.append(f.call(float(i) / 12.0, 0.0, 0.0))
		rs.append(0.075)
	limb(spine, rs, role, 4)


## A lily's leaf with its notch, its rim turned up when `rim` says so.
func h_pad(o: Vector3, s: float, role := "lily", tone := 1.0, rim := 0.0) -> void:
	var t0 := r() * TAU
	for k in 11:
		var a1 := t0 + TAU * float(k) / 12.0
		var a2 := t0 + TAU * float(k + 1) / 12.0
		var cc := col(role, r(), tone)
		var hub := col(role, 0.9, tone * 1.18)
		tri(o, o + _ring_pt(a1, s), o + _ring_pt(a2, s), Vector3.UP, hub, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		if rim > 0.0:
			quad(o + _ring_pt(a1, s), o + _ring_pt(a2, s), o + _ring_pt(a2, s * 1.06) + Vector3(0, rim, 0), o + _ring_pt(a1, s * 1.06) + Vector3(0, rim, 0), _ring_pt((a1 + a2) * 0.5, 1.0), col(role, r(), tone * 0.8), STONE, false, true)


## The bog's larder: a black round eye in ochre moss, twenty pegs with their twine going down.
func _butter_hole() -> void:
	const CZ := -2.7
	var base := gy(0.0, CZ)
	h_sheet(func(u: float, w: float) -> Vector3:                               # a cushion of moss, highest at the water
		var a := TAU * u
		var d := lerpf(1.42, 5.2, w) * (1.0 + 0.05 * sin(a * 6.0) + 0.07 * sin(a * 3.0 + 1.0) * w)
		var px := cos(a) * d * 1.08
		var pz := CZ + sin(a) * d * 0.86
		var lump := 0.13 * h_noise(px * 1.9 + 40.0, pz * 1.9 + 40.0)
		if w < 0.01:
			return Vector3(px, base + 0.08, pz)
		return on(px, pz, (0.34 * pow(1.0 - w, 1.5) + lump) * smoothstep(1.0, 0.7, w) - 0.03)
		, 44, 10, func(u: float, w: float) -> Color:
			var q := h_noise(cos(TAU * u) * 9.0 * (0.3 + w) + 30.0, sin(TAU * u) * 9.0 * (0.3 + w) + 30.0)
			return h_mix("ochre", "blood" if q < 0.4 else "moss", 0.8 * smoothstep(0.08, 0.42, absf(q - 0.45)), lerpf(0.78, 1.18, h_noise(u * 44.0, w * 17.0))))
	pool(Vector3(0, base + 0.15, CZ), 1.56, 1.36, 0.02, 30)
	patch(0, CZ, 1.5, 1.3, "tar", 0.10, 2, 20, 0.0, 0.5)
	for i in 34:                                                               # hummocks at its lip
		var a := TAU * float(i) / 34.0 + rr(-0.06, 0.06)
		var q := rr(0.13, 0.27)
		mass(on(cos(a) * 1.68, CZ + sin(a) * 1.40, 0.22), Vector3(q, q * 0.62, q), ["ochre", "moss", "ochre", "blood"][posmod(i * 7, 4)], 0.35, 1.05, 0.0, 1.0, LEAF)
	for i in 20:
		var a := TAU * (float(i) + rr(-0.25, 0.25)) / 20.0
		var o := on(cos(a) * 2.02, CZ + sin(a) * 1.72, 0.12)
		var old := posmod(i, 4) == 1
		var top := o + _ring_pt(a, rr(0.05, 0.16)) + Vector3(0, rr(0.62, 0.85) * (0.75 if old else 1.0), 0)
		limb(PackedVector3Array([o - Vector3(0, 0.15, 0), top]), PackedFloat32Array([0.045, 0.052]), "dead" if old else ["wood", "plank", "bark"][posmod(i, 3)], 6, 0.2)
		limb(PackedVector3Array([top - Vector3(0, 0.13, 0), top - Vector3(0, 0.07, 0)]), PackedFloat32Array([0.066, 0.066]), "tar", 6)
		var down := Vector3(cos(a + 0.15) * rr(0.85, 1.2), base + 0.13, CZ + sin(a + 0.15) * rr(0.75, 1.0))
		rope(top - Vector3(0, 0.10, 0), down, 0.07, 0.013, "tar", 4)
	var b := on(2.45, CZ + 1.15, 0.0)                                           # the ladle on its post
	limb(PackedVector3Array([b - Vector3(0, 0.2, 0), b + Vector3(0.05, 0.8, 0), b + Vector3(0.02, 1.62, 0)]), PackedFloat32Array([0.085, 0.07, 0.06]), "dead", 6, 0.2)
	bough(b + Vector3(0.02, 1.42, 0.02), b + Vector3(0.0, 1.40, 0.18), 0.018, 0.018, "wood", 4, 0.0, 1)
	bough(b + Vector3(0.0, 1.44, 0.13), b + Vector3(-0.05, 0.92, 0.13), 0.020, 0.024, "wood", 5, 0.0, 1)
	_put(b + Vector3(-0.06, 0.82, 0.14), 0.0, func() -> void: lathe(Vector3(0, -0.09, 0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.03), Vector2(0.125, 0.12), Vector2(0.105, 0.12), Vector2(0.0, 0.05)]), "wood", 9, WOOD))
	_solid(b + Vector3(0, 0.8, 0), Vector3(0.25, 1.6, 0.25))
	var t := on(-1.75, CZ + 1.55, 0.26)                                         # one crock drawn up, its butter in it
	lathe(t, PackedVector2Array([Vector2(0.13, 0), Vector2(0.17, 0.12), Vector2(0.15, 0.24), Vector2(0.13, 0.26), Vector2(0.12, 0.22), Vector2(0.0, 0.22)]), "plank", 9, WOOD)
	mass(t + Vector3(0, 0.23, 0), Vector3(0.115, 0.075, 0.115), "yolk", 0.2, 1.1)
	for i in 46:                                                               # cotton grass
		var a := rr(0.0, TAU)
		var d := rr(2.6, 5.6)
		if sin(a) > 0.55 and absf(cos(a)) < 0.65:
			continue
		var o := on(cos(a) * d * 1.05, CZ + sin(a) * d * 0.9, 0.05)
		for k in 3:
			var h := rr(0.45, 0.95)
			var q := o + Vector3(rr(-0.16, 0.16), 0, rr(-0.16, 0.16))
			var tip := q + Vector3(rr(-0.06, 0.12), h, rr(-0.05, 0.05))
			leaf(q, tip - q, h, 0.022, Vector3(0, 0.3, 1), col("reed", r(), 0.7), col("reed", r(), 1.0), 0.5)
			mass(tip, Vector3(0.055, 0.085, 0.055) * rr(0.8, 1.35), "featherwhite", 0.35, 1.0, 0.5)
	tufts(0, CZ, 5.6, 4.8, 60, "drygrass", 0.34, "", 2.5)


# ------------------------------------------------------------------ fungal_forest

## One great cap from its stem's foot: `h` to the rim, `rad` wide. Its lamellae hold the light.
func h_great_cap(o: Vector3, h: float, rad: float, lean: Vector3) -> void:
	var top := o + lean + Vector3(0, h, 0)
	limb(PackedVector3Array([o - Vector3(0, 0.1, 0), o + Vector3(0, h * 0.12, 0), o + lean * 0.35 + Vector3(0, h * 0.5, 0), top + Vector3(0, 0.05, 0)]),
		PackedFloat32Array([rad * 0.30, rad * 0.21, rad * 0.145, rad * 0.17]), "mushstem", 10, 0.10)
	lathe(o + lean * 0.62 + Vector3(0, h * 0.70, 0), PackedVector2Array([Vector2(rad * 0.33, -0.10), Vector2(rad * 0.24, 0.0), Vector2(rad * 0.13, 0.05)]), "mushstem", 10, STONE, false, 1.05, true)
	lathe(top, PackedVector2Array([Vector2(rad * 0.90, -0.10 * rad), Vector2(rad, -0.03 * rad), Vector2(rad * 0.99, 0.10 * rad), Vector2(rad * 0.88, 0.28 * rad), Vector2(rad * 0.66, 0.44 * rad), Vector2(rad * 0.38, 0.55 * rad), Vector2(rad * 0.12, 0.62 * rad), Vector2(0, 0.62 * rad)]), "teal", 18, STONE, false, 1.5)
	var n_fins := 26
	for k in n_fins:                                                            # the lamellae
		var a := TAU * float(k) / float(n_fins)
		var u := _ring_pt(a, 1.0)
		var cc := col("tealglow", r(), rr(0.55, 0.85))
		quad(top + u * rad * 0.16 + Vector3(0, -0.02, 0), top + u * rad * 0.90 + Vector3(0, -0.10 * rad, 0), top + u * rad * 0.90 + Vector3(0, 0.03 * rad, 0), top + u * rad * 0.16 + Vector3(0, 0.17 * rad, 0), u.cross(Vector3.UP), cc, STONE, true, true)
		var a2 := TAU * float(k + 1) / float(n_fins)
		var u2 := _ring_pt(a2, 1.0)
		var dk := h_mix("teal", "tealglow", 0.35, 0.7)
		quad(top + u * rad * 0.14 + Vector3(0, 0.16 * rad, 0), top + u2 * rad * 0.14 + Vector3(0, 0.16 * rad, 0), top + u2 * rad * 0.92 + Vector3(0, 0.02 * rad, 0), top + u * rad * 0.92 + Vector3(0, 0.02 * rad, 0), Vector3.DOWN, dk)
	for k in 15:                                                                # pale freckles, thinning to the rim
		var a := 2.4 * float(k) + r()
		var t := sqrt((float(k) + 0.5) / 15.0) * 0.86
		var y := (0.62 - 0.50 * t * t) * rad
		mass(top + _ring_pt(a, t * rad) + Vector3(0, y - 0.02 * rad, 0), Vector3(0.10, 0.045, 0.10) * rad * rr(0.6, 1.2) * (1.2 - 0.5 * t), "ice" if posmod(k, 3) != 0 else "chalk", 0.25, 1.0)


## Seven caps in a ring, all at one breath; he stands in the middle of it.
func _breathing_ring() -> void:
	patch(0, 0, 6.6, 6.2, "mud", 0.03, 5, 34, 0.12, 0.62)
	for i in 7:
		var a := PI * 0.5 + TAU * (float(i) + 0.5) / 7.0
		var o := on(cos(a) * 4.0, sin(a) * 3.8)
		var h: float = [1.55, 2.05, 2.55, 3.05, 2.70, 2.15, 1.65][i]
		h_great_cap(o, h, rr(1.05, 1.22) + 0.05 * h, _ring_pt(a, 0.22))
		_solid(o + Vector3(0, h * 0.5, 0), Vector3(0.6, h, 0.6))
		var fold := 5                                                          # what they breathe out: a slow whorl from under each cap
		for k in 9:
			var b := a + PI + rr(-0.9, 0.9)
			var q := o + _ring_pt(b, rr(0.4, 2.1)) + Vector3(0, h - rr(0.0, 1.1), 0)
			gem(q, 0.028 * rr(0.6, 1.4), 0.036, "tealglow", true)
		for k in fold:                                                          # their young at the foot
			var b := rr(0.0, TAU)
			var q := o + _ring_pt(b, rr(0.42, 0.95))
			_mushroom(q, rr(0.10, 0.30), rr(0.07, 0.16), "teal", false, false)
	for i in 26:                                                               # dust hanging over the ring
		var t := float(i) / 26.0
		gem(on(cos(t * 15.0) * (2.8 - 1.2 * t), sin(t * 15.0) * (2.6 - 1.2 * t), 0.7 + 3.6 * t), 0.030, 0.045, "tealglow", true)
	for k in 3:                                                                # three ripples trodden in the loam, where they stood in quarrel
		var d := 1.15 + 0.62 * float(k)
		h_sheet(func(u: float, w: float) -> Vector3: return on(cos(TAU * u) * (d + (w - 0.5) * 0.34), sin(TAU * u) * (d + (w - 0.5) * 0.34) * 0.95, 0.045 + 0.055 * sin(PI * w)), 30, 2,
			func(u: float, w: float) -> Color: return h_mix("mud", "teal", 0.28 * h_noise(u * 20.0, float(k)), 0.62 + 0.3 * w))
	for i in 40:
		var a := rr(0.0, TAU)
		var o := on(cos(a) * rr(4.6, 6.8), sin(a) * rr(4.4, 6.4))
		if posmod(i, 3) == 0:
			_fern(o, rr(0.4, 0.75))
		else:
			_mushroom(o, rr(0.06, 0.22), rr(0.05, 0.13), "mush", false, posmod(i, 9) == 1)


## The threads of the post office: they fork as they go out, and lie on the ground.
func h_thread(x: float, z: float, a: float, l: float, w: float, depth: int) -> void:
	var pts := PackedVector3Array()
	var n_steps := maxi(4, int(l * 2.6))
	var px := x
	var pz := z
	var b := a
	for i in n_steps + 1:
		pts.append(on(px, pz, 0.075 - 0.02 * float(i) / float(n_steps)))
		b += rr(-0.26, 0.26)
		b = lerpf(b, a, 0.25)
		px += cos(b) * l / float(n_steps)
		pz += sin(b) * l / float(n_steps)
		if depth > 0 and i > 0 and r() < (0.34 if depth == 2 else 0.24):
			h_thread(px, pz, b + (0.62 if r() < 0.5 else -0.62) * rr(0.7, 1.3), l * (1.0 - float(i) / float(n_steps)) * rr(0.45, 0.8) + 0.35, w * 0.58, depth - 1)
	h_ribbon(pts, w, "mushstem", true, Vector3.UP, 0.3, rr(0.70, 0.95))
	if depth > 0:                                                               # the news on its way in
		for k in (3 if depth == 2 else 1):
			var q := along(pts, rr(0.1, 0.9))
			gem(q + Vector3(0, 0.03, 0), w * 1.0, 0.055, "tealglow", true)


## The stump where everything is known: threads of light from all sides run into it.
func _post_office() -> void:
	const CZ := -3.4
	var c0 := on(0, CZ)
	patch(0, -1.6, 10.2, 8.8, "cinder", 0.03, 6, 40, 0.10, 0.75)
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var rib := 0.5 + 0.5 * cos(a * 9.0 + 0.8 * sin(a * 2.0))
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var d := 1.32 + (0.95 + 0.75 * rib) * pow(1.0 - w, 3.2) + 0.13 * rib
		return c0 + Vector3(cos(a) * d, top * w - 0.08, sin(a) * d)
		, 54, 8, func(u: float, w: float) -> Color: return h_mix("bark", "mushstem", 0.75 * pow(h_noise(u * 54.0, w * 5.0), 2.0) * (1.2 - w) + 0.05, lerpf(0.55, 1.25, h_noise(u * 60.0, 3.0))), -1.0, WOOD)
	h_sheet(func(u: float, w: float) -> Vector3:                               # its rotten bowl
		var a := TAU * u
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var rib := 0.5 + 0.5 * cos(a * 9.0 + 0.8 * sin(a * 2.0))
		return c0 + Vector3(cos(a) * lerpf(1.32 + 0.13 * rib, 0.0, w), lerpf(top - 0.08, 1.05, minf(w * 2.4, 1.0)), sin(a) * lerpf(1.32 + 0.13 * rib, 0.0, w))
		, 54, 5, func(u: float, w: float) -> Color: return h_mix("bark", "tealglow", 0.6 * smoothstep(0.35, 1.0, w), lerpf(1.1, 0.7, minf(w * 2.0, 1.0))), -1.0, WOOD)
	_solid(c0 + Vector3(0, 0.8, 0), Vector3(3.3, 1.8, 3.3))
	for i in 420:                                                              # its fur, thickest at the foot
		var a := rr(0.0, TAU)
		var t := pow(r(), 1.7)
		var d := 1.42 + 1.5 * pow(1.0 - t, 3.2)
		var u := _ring_pt(a, 1.0)
		leaf(c0 + u * d + Vector3(0, 0.05 + t * 1.5, 0), u + Vector3(rr(-0.4, 0.4), rr(-0.3, 0.7), rr(-0.4, 0.4)), rr(0.09, 0.24), 0.020, u, col("mushstem", r(), 0.6), col("mushstem", r(), 1.0), 0.15, 1.0, posmod(i, 2) == 0)
	for i in 17:
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / 17.0
		h_thread(cos(a) * 2.0, CZ + sin(a) * 2.0, a, rr(5.0, 7.0) if sin(a) > -0.4 else rr(3.0, 4.4), rr(0.055, 0.105), 2)
		var pts := PackedVector3Array()                                         # and up the bark to the rim
		for k in 7:
			var t := float(k) / 6.0
			pts.append(c0 + _ring_pt(a + 0.12 * sin(t * 6.0 + float(i)), 1.50 + 1.35 * pow(1.0 - t, 3.0)) + Vector3(0, 0.06 + 1.55 * t, 0))
		h_ribbon(pts, 0.05, "mushstem", true, _ring_pt(a, 1.0), 0.5, 0.95)
	for i in 30:                                                               # orange cups on the rim
		var a := rr(0.0, TAU)
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var s := rr(0.05, 0.11)
		lathe(c0 + _ring_pt(a, 1.38) + Vector3(0, top - 0.12, 0), PackedVector2Array([Vector2(s * 0.2, 0), Vector2(s * 0.8, s * 0.9), Vector2(s, s * 1.7), Vector2(s * 0.75, s * 1.5), Vector2(0, s * 0.7)]), "orange", 7, STONE, false, 1.15)
	for q: Array in [[-5.6, -7.4, 6.2, 0.5], [5.2, -8.2, 7.4, -0.4]]:           # two dead trees the threads have climbed
		var o := on(float(q[0]), float(q[1]))
		var h := float(q[2])
		var tip := o + Vector3(float(q[3]), h, 0)
		limb(PackedVector3Array([o - Vector3(0, 0.2, 0), o + Vector3(0, 0.6, 0), o + Vector3(float(q[3]) * 0.8, h * 0.5, 0.1), tip]), PackedFloat32Array([0.62, 0.40, 0.30, 0.05]), "char", 8, 0.3)
		_solid(o + Vector3(0, 1.5, 0), Vector3(0.8, 3.0, 0.8))
		for k in 6:
			var f := o.lerp(tip, 0.42 + 0.09 * float(k))
			bough(f, f + _ring_pt(2.4 * float(k), rr(0.7, 1.7)) + Vector3(0, rr(0.2, 0.9), 0), 0.09, 0.015, "char", 5, 0.05, 3)
		for k in 4:
			var pts := PackedVector3Array()
			for m in 12:
				var t := float(m) / 11.0
				var a := float(k) * 1.6 + t * 4.5
				pts.append(o + Vector3(float(q[3]) * 1.5 * t * (1.6 - t) * 0.72, 0.08 + h * 0.62 * t, 0) + _ring_pt(a, lerpf(0.60, 0.29, minf(t * 3.0, 1.0))))
			h_ribbon(pts, 0.05, "mushstem", true, Vector3(0, 0.1, 1), 0.3, 0.9)
		h_thread(o.x, o.z, atan2(CZ - o.z, -o.x), 4.0, 0.09, 1)


# ------------------------------------------------------------------ glacier

func h_nave_mid(w: float) -> Vector3:
	return Vector3(2.3 * sin(w * 1.5) * w, 0, -1.3 - 20.0 * w)


## The hall in the ice: its walls are scooped like the inside of a shell, and the light comes through them.
func _blue_nave() -> void:
	var wall := func(u: float, w: float, out: float) -> Vector3:
		var a := PI * u
		var m := h_nave_mid(w)
		var hw := lerpf(2.75, 1.7, w) + 0.25 * sin(w * 8.0)
		var hh := lerpf(5.0, 3.3, w) + 0.3 * sin(w * 6.0 + 1.0)
		var scoop := 0.17 * absf(sin(w * 24.0 + 2.0 * sin(a * 3.0))) * (0.4 + absf(sin(a * 4.0 + floorf(w * 7.6))))
		var k := 1.0 + scoop / hw + out
		return on(m.x + cos(a) * hw * k, m.z, pow(maxf(sin(a), 0.0), 0.78) * hh * k - 0.03)
	h_sheet(func(u: float, w: float) -> Vector3: return wall.call(u, w, 0.0), 26, 62, func(u: float, w: float) -> Color:
		var rib := absf(sin(w * 24.0 + 2.0 * sin(PI * u * 3.0)))
		var deep := h_mix("ice", "crystalblue", smoothstep(0.0, 0.30, w), 1.0).lerp(col("icedeep", 0.5, 1.0), smoothstep(0.45, 0.9, w) * 0.6)
		deep = deep.lerp(col("ice", 0.5, 1.0), smoothstep(0.80, 1.0, w) * 0.9)
		var k := lerpf(0.36, 0.98, rib) * lerpf(0.62, 1.0, sin(PI * u))
		return Color(deep.r * k * 0.8, deep.g * k * 0.92, deep.b * k)
		, 1.0, STONE, true)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the far end, thin as a shell: the day behind it
		var q: Vector3 = wall.call(u, 1.0, 0.0)
		var m := h_nave_mid(1.0)
		return q.lerp(on(m.x, m.z - 0.7, 1.2), w)
		, 18, 3, func(u: float, w: float) -> Color: return h_mix("ice", "snow", w, lerpf(0.72, 1.0, w)), 1.0, STONE, true)
	var rim := func(u: float, back: float) -> Vector3:
		var a := PI * u
		var rag := 0.78 + 0.42 * h_noise(u * 9.0 + 3.0, back * 0.5 + 7.0)
		var w := lerpf(7.2, 8.6, back)
		return Vector3(cos(a) * w * (0.94 + 0.12 * h_noise(u * 13.0, back * 5.0)), pow(maxf(sin(a), 0.0), 0.62) * lerpf(8.6, 5.4, back) * rag, 0)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the broken face
		var i0: Vector3 = wall.call(u, 0.0, 0.0)
		var o0: Vector3 = rim.call(u, 0.0)
		var q := i0.lerp(Vector3(o0.x, o0.y + gy(o0.x, -1.8), -1.9), w)
		return q + Vector3(0, 0, (h_noise(u * 17.0, w * 6.0 + 2.0) - 0.62) * 1.5 * sin(PI * w) - 0.9 * w)
		, 30, 6, func(u: float, w: float) -> Color: return h_mix("ice" if h_noise(u * 21.0, w * 9.0) < 0.55 else "icedeep", "snow", smoothstep(0.55, 1.0, w) * smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.8, u), lerpf(0.82, 1.06, h_noise(u * 30.0, w * 12.0))), -1.0)
	h_sheet(func(u: float, w: float) -> Vector3:                               # its back, under old snow
		var o0: Vector3 = rim.call(u, w)
		var m := h_nave_mid(w)
		return on(o0.x + m.x * 0.8, -2.8 - 19.6 * w, o0.y * (1.0 - 0.12 * w * w))
		, 30, 12, func(u: float, w: float) -> Color: return h_mix("snow", "icedeep", smoothstep(0.24, 0.02, minf(u, 1.0 - u)) * 0.85 + 0.25 * h_noise(u * 20.0, w * 18.0), 0.98))
	h_sheet(func(u: float, w: float) -> Vector3:
		var o0: Vector3 = rim.call(u, 1.0)
		var m := h_nave_mid(1.0)
		return on(lerpf(o0.x + m.x * 0.8, m.x, w), -22.4 - 0.9 * w, o0.y * 0.88 * (1.0 - w)), 18, 2, func(u: float, w: float) -> Color: return h_mix("ice", "snow", u, 0.95))
	h_sheet(func(u: float, w: float) -> Vector3:                               # the floor: polished, a thread of melt down its middle
		var m := h_nave_mid(w)
		var hw := lerpf(3.15, 2.2, w)
		return on(m.x + (u * 2.0 - 1.0) * hw, m.z + 0.3, 0.05 + 0.10 * pow(absf(u * 2.0 - 1.0), 2.0))
		, 8, 22, func(u: float, w: float) -> Color: return h_mix("ice", "icedeep", smoothstep(0.5, 0.1, absf(u * 2.0 - 1.0 + 0.3 * sin(w * 14.0))), lerpf(0.95, 0.6, w)))
	for i in 5:
		var w := (float(i) + 0.5) / 5.0
		var m := h_nave_mid(w)
		for s: float in [-1.0, 1.0]:
			var hw := lerpf(2.75, 1.7, w)
			_solid(on(m.x + s * (hw + 1.35), m.z, 1.8), Vector3(2.5, 4.2, 4.3))
	_solid(on(h_nave_mid(1.0).x, -22.3, 1.6), Vector3(5.0, 3.6, 1.0))
	for line in 9:                                                             # bubbles, strung in lines in the walls
		var u0 := rr(0.10, 0.90)
		var w0 := rr(0.02, 0.4)
		for k in 14:
			var q: Vector3 = wall.call(u0 + 0.004 * float(k), w0 + 0.013 * float(k), -0.035)
			gem(q, rr(0.02, 0.05), rr(0.02, 0.05), "snow", true)
	var b := h_nave_mid(0.23) + Vector3(2.05, gy(2.0, -6.0), 0)                  # the pilgrims' bench, gone with the ice
	_put(b, 0.0, func() -> void:
		box(Vector3(0.10, 0.58, 0), Vector3(0.95, 0.17, 2.7), "ice", 0.0, 0.0, 0.16, 1.05, STONE)
		for s: float in [-0.95, 0.95]:
			box(Vector3(0.18, 0.24 + 0.15 * s * -1.0, s), Vector3(0.6, 0.62, 0.32), "ice", 0.0, 0.0, 0.16, 0.86, STONE)
		box(Vector3(0.52, 1.15, 0), Vector3(0.12, 1.0, 2.6), "ice", 0.0, 0.0, 0.16, 0.9, STONE)
		for k in 3:
			for j in 6:                                                         # a sun cut in the back for each who sat there
				var a := TAU * float(j) / 6.0
				gem(Vector3(0.45, 1.24 + 0.13 * float(1 - k) + 0.15 * sin(a), 0.8 * float(k - 1) + 0.15 * cos(a)), 0.035, 0.05, "icedeep", false)
			gem(Vector3(0.45, 1.24 + 0.13 * float(1 - k), 0.8 * float(k - 1)), 0.07, 0.08, "icedeep", false))
	_solid(b + Vector3(0.2, 0.5, 0), Vector3(1.0, 1.0, 2.7))
	for i in 17:                                                               # its teeth, and the one that drips
		var u := 0.16 + 0.68 * float(i) / 16.0
		var q: Vector3 = wall.call(u, 0.004, -0.01)
		var l := rr(0.25, 0.95) if i != 6 else 1.5
		limb(PackedVector3Array([q + Vector3(0, 0.12, 0), q - Vector3(0, l * 0.4, 0), q - Vector3(0, l, 0)]), PackedFloat32Array([0.10, 0.06, 0.008]), "ice", 5, 0.2)
		if i == 6:
			gem(q - Vector3(0, l + 0.35, 0), 0.035, 0.07, "snow", true)
			for k in 2:
				var d := 0.16 + 0.17 * float(k)
				h_sheet(func(u2: float, w2: float) -> Vector3: return on(q.x + cos(TAU * u2) * (d + 0.035 * w2), q.z + 0.1 + sin(TAU * u2) * (d + 0.035 * w2), 0.10), 14, 1, func(_u: float, _w: float) -> Color: return col("snow", 0.5))
	for i in 9:                                                                # fallen blocks before the face
		var s := -1.0 if posmod(i, 2) == 0 else 1.0
		var q := rr(0.3, 1.1)
		var c0 := on(s * rr(4.2, 8.0), rr(-1.4, 1.2), q * 0.3)
		mass(c0, Vector3(q, q * 0.9, q * 0.8), "ice", 0.45, 1.0, 0.0, 1.0, STONE, -0.4, "snow", 0.75)
		_solid(c0, Vector3(q, q, q) * 1.4)


## The two in the ice: the snow is swept from a tilted window, and behind it they are still turning.
func _the_waltz() -> void:
	var up := Vector3(0, 0.84, -0.54).normalized()
	var fr := Vector3(0, 0.54, 0.84).normalized()
	var ce := on(0, -3.15, 1.95)
	var rim := func(a: float, k: float) -> Vector3: return ce + Vector3(cos(a) * 1.62 * k, 0, 0) + up * (sin(a) * 1.82 * k)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the depth behind it
		var q: Vector3 = rim.call(TAU * u, cos(w * PI * 0.5))
		return q - fr * (1.55 * pow(sin(w * PI * 0.5), 0.7)) + Vector3(0, 0.05, 0)
		, 30, 8, func(u: float, w: float) -> Color: return h_mix("ice", "crystalblue", smoothstep(0.0, 0.35, w), 0.9).lerp(col("teal", 0.5, 0.35), smoothstep(0.2, 0.85, w + 0.16 * sin(TAU * u * 3.0))), 1.0, STONE, true)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the bank of snow it looks out of
		var a := TAU * u
		var q: Vector3 = rim.call(a, 0.975)
		var wide := 1.0 + 0.14 * sin(a * 3.0 + 1.0)
		var g0 := on(cos(a) * 5.2 * wide, -4.1 - sin(a) * (4.4 if sin(a) > 0.0 else 2.75) * wide, -0.05)
		var m := q.lerp(g0, pow(w, 0.9))
		return m + (fr * 0.35 + Vector3(0, 0.55, 0)) * sin(PI * pow(w, 0.6)) * (0.75 + 0.5 * h_noise(cos(a) * 2.5 + 9.0, sin(a) * 2.5 + w * 3.0 + 9.0)) * (1.0 if sin(a) > -0.5 else 0.45)
		, 40, 8, func(u: float, w: float) -> Color: return h_mix("snow", "ice", 0.5 * h_noise(u * 18.0, w * 7.0) * (1.0 - w) + (0.4 if w < 0.05 else 0.0), 0.99), -1.0)
	for i in 54:                                                               # the edge he wiped it back to
		var a := TAU * (float(i) + rr(-0.5, 0.5)) / 54.0
		var q := rr(0.05, 0.20)
		mass(h_v(rim.call(a, rr(1.0, 1.10))) - fr * 0.05, Vector3(q * rr(1.0, 1.5), q * 1.1, q * 1.2), "snow", 0.35, 1.0, 0.0, 1.0, LEAF)
	h_dancers(ce - fr * 0.62 - up * 0.98, Vector3.RIGHT, up, fr)
	for i in 64:                                                               # breath, going up round them in a turn
		var t := float(i) / 64.0
		var a := t * TAU * 2.6
		var q := ce - fr * (0.62 + sin(a) * 0.42) + Vector3(cos(a) * (0.95 + 0.25 * t), 0, 0) + up * lerpf(-1.15, 1.25, t)
		gem(q, 0.012 + 0.024 * r(), 0.02, "snow", true)
	for q: Array in [[-1.1, 0.85, -0.35, 1.35], [-0.95, 0.55, -0.45, 1.05], [0.75, -1.25, 1.25, -0.7]]:                # the pane itself: a gleam, and one crack
		h_ribbon(PackedVector3Array([ce + Vector3(float(q[0]), 0, 0) + up * float(q[1]), ce + Vector3(float(q[2]), 0, 0) + up * float(q[3])]), 0.055, "snow", true, fr, 0.25, 0.95)
	var crack := PackedVector3Array()
	for k in 8:
		crack.append(ce + Vector3(1.55 - 0.19 * float(k), 0, 0) + up * (0.15 + 0.10 * float(k) + 0.09 * float(posmod(k, 2))) + fr * 0.01)
	h_ribbon(crack, 0.022, "ice", true, fr, 0.2)
	h_ribbon(PackedVector3Array([crack[3], crack[3] + up * 0.32 + Vector3(0.10, 0, 0), crack[3] + up * 0.52 + Vector3(0.02, 0, 0)]), 0.016, "ice", true, fr, 0.2)
	_solid(on(0, -4.6, 1.2), Vector3(5.0, 2.6, 3.4))
	_put(on(1.95, -0.35, 0.12), 0.7, func() -> void:                            # what the fiddler left on the snow
		for q: Array in [[0.0, 0.15], [0.21, 0.115]]:
			mass(Vector3(float(q[0]), 0, 0), Vector3(float(q[1]), 0.045, float(q[1]) * 0.95), "orange", 0.05, 0.62, 0.0, 1.0, STONE)
		box(Vector3(0.46, 0.03, 0), Vector3(0.40, 0.03, 0.045), "char")
		mass(Vector3(0.68, 0.03, 0), Vector3(0.05, 0.04, 0.04), "bark", 0.1)
		box(Vector3(0.12, 0.05, 0), Vector3(0.32, 0.015, 0.035), "char")
		bough(Vector3(-0.22, 0.02, 0.26), Vector3(0.55, 0.06, 0.20), 0.010, 0.008, "wood", 4, 0.0, 1))
	patch(0, 1.0, 4.8, 2.6, "snow", 0.05, 3, 30, 0.12)


## Two waltzers a man's height, on the axes given: he in his dark coat, she with her skirt and her hair out on the turn.
func h_dancers(o: Vector3, ax: Vector3, up: Vector3, fr: Vector3) -> void:
	var f := func(x: float, y: float, z: float) -> Vector3: return o + ax * x + up * y + fr * z
	limb(PackedVector3Array([f.call(-0.24, 0.92, 0), f.call(-0.25, 1.20, 0), f.call(-0.20, 1.46, 0), f.call(-0.17, 1.55, 0)]), PackedFloat32Array([0.13, 0.14, 0.17, 0.07]), H_IRON, 8)          # he
	limb(PackedVector3Array([f.call(-0.29, 0.62, 0.02), f.call(-0.25, 0.80, 0), f.call(-0.24, 1.0, 0)]), PackedFloat32Array([0.19, 0.17, 0.14]), H_IRON, 8)
	limb(PackedVector3Array([f.call(-0.20, 0.85, 0.05), f.call(-0.13, 0.46, 0.10), f.call(-0.22, 0.05, 0.08)]), PackedFloat32Array([0.09, 0.07, 0.05]), "char", 6)
	limb(PackedVector3Array([f.call(-0.30, 0.85, -0.05), f.call(-0.42, 0.48, -0.05), f.call(-0.66, 0.16, -0.08)]), PackedFloat32Array([0.09, 0.07, 0.05]), "char", 6)
	for q: Array in [[-0.17, 0.02, 0.08], [-0.72, 0.13, -0.08]]:
		mass(f.call(float(q[0]), float(q[1]), float(q[2])), Vector3(0.12, 0.05, 0.055), "char", 0.1, 1.0, 0.0, 1.0, STONE)
	mass(f.call(-0.15, 1.69, 0.0), Vector3(0.095, 0.12, 0.10), "skin", 0.06, 1.05, 0.0, 1.0, STONE)
	mass(f.call(-0.19, 1.75, -0.01), Vector3(0.105, 0.09, 0.11), "hair", 0.2, 1.0, 0.0, 1.0, STONE)
	limb(PackedVector3Array([f.call(-0.18, 1.45, 0.14), f.call(-0.02, 1.27, 0.24), f.call(0.27, 1.25, 0.16)]), PackedFloat32Array([0.055, 0.045, 0.035]), H_IRON, 6)                         # one hand at her back
	mass(f.call(0.31, 1.25, 0.15), Vector3(0.05, 0.045, 0.03), "skin", 0.05, 1.1, 0.0, 1.0, STONE)
	limb(PackedVector3Array([f.call(-0.20, 1.46, -0.12), f.call(-0.42, 1.52, 0.02), f.call(-0.62, 1.66, 0.12)]), PackedFloat32Array([0.055, 0.042, 0.03]), H_IRON, 6)
	limb(PackedVector3Array([f.call(0.19, 1.05, 0), f.call(0.20, 1.22, 0), f.call(0.17, 1.40, 0), f.call(0.12, 1.49, 0)]), PackedFloat32Array([0.095, 0.105, 0.115, 0.045]), "red", 8)          # she
	limb(PackedVector3Array([f.call(0.14, 1.38, 0.08), f.call(-0.20, 1.48, 0.20), f.call(-0.62, 1.68, 0.14)]), PackedFloat32Array([0.04, 0.034, 0.026]), "skin", 6)
	limb(PackedVector3Array([f.call(0.20, 1.40, -0.06), f.call(0.02, 1.50, -0.16), f.call(-0.16, 1.47, -0.15)]), PackedFloat32Array([0.04, 0.034, 0.026]), "skin", 6)
	mass(f.call(0.10, 1.61, 0.02), Vector3(0.085, 0.11, 0.09), "skin", 0.06, 1.12, 0.0, 1.0, STONE)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the skirt, still swinging: its hem flies out to her right
		var a := TAU * u
		var fold := 1.0 + 0.16 * sin(a * 9.0) * w
		var fling := 0.62 + 0.38 * cos(a - 0.35)
		var d := lerpf(0.10, 0.86, pow(w, 0.8)) * fold * lerpf(1.0, fling + 0.25, w)
		return f.call(0.19 + cos(a) * d + 0.16 * w, 1.07 - 0.82 * pow(w, 1.35) * (1.0 - 0.36 * w * cos(a - 0.35)), sin(a) * d * 0.62)
		, 36, 6, func(u: float, w: float) -> Color: return h_mix("poppy", "red", 0.5 + 0.5 * sin(TAU * u * 9.0 + 1.0), lerpf(0.75, 1.25, 0.5 + 0.5 * sin(TAU * u * 9.0))), 1.0, STONE, false, true)
	for s: float in [0.10, 0.34]:
		limb(PackedVector3Array([f.call(0.20, 0.7, 0.0), f.call(s, 0.35, 0.04), f.call(s + 0.05, 0.07, 0.05)]), PackedFloat32Array([0.05, 0.045, 0.028]), "skin", 5)
		mass(f.call(s + 0.02, 0.04, 0.06), Vector3(0.075, 0.03, 0.035), "red", 0.05, 0.8, 0.0, 1.0, STONE)
	for i in 30:                                                               # her hair, loose
		var a := rr(-0.55, 0.65)
		var root: Vector3 = f.call(0.14 + rr(-0.03, 0.03), 1.67 + rr(-0.06, 0.05), rr(-0.07, 0.07))
		var l := rr(0.34, 0.66)
		var m: Vector3 = root + ax * l * 0.55 + up * (a * 0.35 + 0.08)
		limb(PackedVector3Array([root, m, root + ax * l + up * (a * l * 0.9 - 0.05) + fr * rr(-0.12, 0.12)]), PackedFloat32Array([0.026, 0.020, 0.004]), "needle" if posmod(i, 3) == 0 else "hair", 3)
	mass(f.call(0.145, 1.67, -0.005), Vector3(0.09, 0.10, 0.10), "hair", 0.15, 1.1, 0.0, 1.0, STONE)


# ------------------------------------------------------------------ highland_moor

## The cairn as high as a house: every stone laid by somebody, a hand's hollow worn round it by one of them.
func _cairn_of_names() -> void:
	const CZ := -4.9
	const HIGH := 5.0
	var o := on(0, CZ)
	var prof := func(t: float) -> float: return 3.15 * pow(1.0 - t, 0.82) + 0.10
	lathe(o, PackedVector2Array([Vector2(2.75, -0.3), Vector2(2.3, 1.0), Vector2(1.62, 2.2), Vector2(0.9, 3.5), Vector2(0.1, 4.6)]), "dark", 14, STONE, false, 0.55)
	var y := 0.05
	var course := 0
	while y < HIGH - 0.35:
		var t := y / HIGH
		var worn := course == 3
		var d: float = prof.call(t)
		var size := lerpf(0.40, 0.27, t) * rr(0.94, 1.06)
		var count := maxi(3, int(TAU * d / (size * 1.62)))
		for i in count:
			var a := TAU * (float(i) + 0.5 * float(posmod(course, 2)) + rr(-0.18, 0.18)) / float(count)
			var q := o + _ring_pt(a, d - size * 0.4 - (0.24 if worn else rr(-0.09, 0.09))) + Vector3(0, y + size * 0.3, 0)
			var tone := 0.62 if worn else rr(0.84, 1.14)
			if posmod(i * 3 + course, 5) < 2 and not worn:
				_block(q, Vector3(size * 1.25, size * rr(0.75, 1.1), size * rr(1.5, 2.1)), -a + rr(-0.2, 0.2), "stone", 0.04, rr(-0.16, 0.16))
			else:
				mass(q, Vector3(size * rr(0.85, 1.1), size * rr(0.50, 0.72), size * rr(0.85, 1.15)), "dark" if worn else ("stone" if r() < 0.72 else "grave"), 0.34, tone, 0.0, 0.92, STONE if r() < 0.5 else LEAF, -1.0, "" if worn else "lichen", 0.90)
		y += size * (0.92 if not worn else 0.80)
		course += 1
	mass(o + Vector3(0.0, HIGH - 0.35, 0), Vector3(0.34, 0.24, 0.3), "stone", 0.3, 1.0, 0.0, 1.0, STONE)
	_block(o + Vector3(0.02, HIGH - 0.02, 0), Vector3(0.24, 0.42, 0.18), 0.4, "stone", 0.0, 0.06)
	mass(o + Vector3(0.20, HIGH * 0.80, 1.0), Vector3(0.30, 0.23, 0.25), "salt", 0.22, 1.25, 0.0, 1.0, STONE)                                  # the white one
	_solid(o + Vector3(0, 1.2, 0), Vector3(4.6, 2.6, 4.6))
	_solid(o + Vector3(0, 1.0, 0), Vector3(4.6, 2.2, 4.6), PI * 0.25)
	for i in 34:                                                               # those that did not stay up, and those not laid yet
		var a := rr(-0.6, PI + 0.6)
		var d := rr(3.3, 5.6)
		var q := rr(0.10, 0.26)
		if absf(cos(a) * d) < 0.7 and sin(a) > 0.0:
			continue
		mass(on(cos(a) * d, CZ + sin(a) * d, q * 0.25), Vector3(q * 1.2, q * 0.75, q), "stone", 0.35, rr(0.85, 1.1), 0.0, 1.0, LEAF, -0.4, "moss", 0.75)
	patch(0, CZ, 4.0, 3.8, "mud", 0.04, 3, 26, 0.10, 0.8)
	for i in 34:
		var a := TAU * (float(i) + rr(-0.4, 0.4)) / 34.0
		var d := rr(4.4, 8.2)
		var px := cos(a) * d * 1.15
		var pz := CZ + sin(a) * d
		if absf(px) < 1.3 and pz > -1.5:
			continue
		var q := rr(0.35, 0.75)
		crown(on(px, pz, q * 0.25), Vector3(q, q * 0.55, q), "heather" if posmod(i, 4) != 0 else "heath", 24.0, 0.17, -0.25, 0.4, 0.4, rr(0.85, 1.15))
	tufts(0, -3.0, 8.0, 7.0, 60, "drygrass", 0.42, "", 2.0)
	var b := on(1.9, -1.35, 0.0)                                                # the pedlar's tray, and a ribbon he never sold
	box(b + Vector3(0, 0.14, 0), Vector3(0.62, 0.06, 0.40), "wood", 0.4)
	for s: float in [-1.0, 1.0]:
		box(b + Vector3(0, 0.20, 0) + Vector3(0, 0, 0.19 * s).rotated(Vector3.UP, 0.4), Vector3(0.62, 0.10, 0.03), "plank", 0.4)
	mass(b + Vector3(-0.12, 0.22, 0.02), Vector3(0.07, 0.05, 0.07), "red", 0.1, 1.0, 0.0, 1.0, STONE)
	mass(b + Vector3(0.10, 0.21, -0.05), Vector3(0.06, 0.05, 0.06), "skyblue", 0.1, 1.0, 0.0, 1.0, STONE)
	h_ribbon(PackedVector3Array([b + Vector3(0.05, 0.22, 0.10), b + Vector3(0.20, 0.25, 0.20), b + Vector3(0.34, 0.12, 0.28), b + Vector3(0.52, 0.05, 0.27), b + Vector3(0.66, 0.06, 0.38)]), 0.06, "red")


## A dry stone wall from a to b: `high.call(t)` its height, `gap` the opening [from, to, top] along it in metres.
func h_wall(a: Vector3, b: Vector3, high: Callable, thick: float, gap: Vector3, role := "stone", moss := 0.25) -> void:
	var l := Vector2(b.x - a.x, b.z - a.z).length()
	var d := (b - a) / l
	var yaw := atan2(-d.z, d.x)
	var y := 0.0
	var row := 0
	while y < 6.0:
		var ch := rr(0.24, 0.33)
		var s := -0.3 * r()
		var any := false
		while s < l:
			var w := rr(0.38, 0.80)
			var x0 := maxf(s, 0.0)
			var x1 := minf(s + w, l)
			s += w
			var h: float = high.call((x0 + x1) * 0.5 / l)
			if y + ch * 0.6 > h:
				continue
			any = true
			if y + ch * 0.5 < gap.z:
				if x0 >= gap.x and x1 <= gap.y:
					continue
				if x0 < gap.x and x1 > gap.x:
					x1 = gap.x
				elif x0 < gap.y and x1 > gap.y:
					x0 = gap.y
			if x1 - x0 < 0.08:
				continue
			_block(a + d * (x0 + x1) * 0.5 + Vector3(0, y + ch * 0.5, 0), Vector3((x1 - x0) * 1.05, ch * 1.08, thick * rr(0.95, 1.06)), yaw, role, moss, rr(-0.02, 0.02))
		y += ch
		row += 1
		if not any:
			break


## Two crofts, back to back, one chimney: a roof and a light on the one side, the sky and the same fire on the other.
func _two_crofts() -> void:
	const FZ := -2.9
	const BZ := -6.5
	const LONG := 5.0
	var base := on(0, -4.7)
	_put(base + Vector3(0, 0, 4.7), 0.0, func() -> void:
		var full := func(_t: float) -> float: return 1.95
		var gable := func(t: float) -> float: return 1.95 + 1.55 * (1.0 - absf(t * 2.0 - 1.0))
		h_wall(Vector3(0.4, 0, FZ), Vector3(LONG, 0, FZ), full, 0.55, Vector3(1.75, 2.75, 1.75), "stone", 0.15)              # the kept one
		h_wall(Vector3(0.4, 0, BZ), Vector3(LONG, 0, BZ), full, 0.55, Vector3.ZERO, "stone", 0.3)
		h_wall(Vector3(LONG, 0, FZ), Vector3(LONG, 0, BZ), gable, 0.55, Vector3.ZERO, "stone", 0.2)
		var broke := func(t: float) -> float: return 0.55 + 1.5 * pow(t, 3.0) + 0.45 * h_noise(t * 7.0, 3.0)
		var low := func(t: float) -> float: return 0.42 + 1.55 * smoothstep(0.38, 0.52, t) * smoothstep(0.84, 0.76, t) + 0.28 * h_noise(t * 8.0, 9.0)
		h_wall(Vector3(-0.4, 0, FZ), Vector3(-LONG, 0, FZ), low, 0.55, Vector3(2.35, 3.25, 1.75), "stone", 0.55)                # the empty one
		h_wall(Vector3(-LONG, 0, BZ), Vector3(-0.4, 0, BZ), broke, 0.55, Vector3.ZERO, "stone", 0.6)
		h_wall(Vector3(-LONG, 0, FZ), Vector3(-LONG, 0, BZ), func(t: float) -> float: return 0.8 + 1.3 * h_noise(t * 5.0, 1.0), 0.55, Vector3.ZERO, "stone", 0.6)
		h_wall(Vector3(0, 0, FZ - 0.1), Vector3(0, 0, BZ + 0.1), gable, 0.95, Vector3.ZERO, "stone", 0.15)                       # the wall between, and the chimney of both
		for k in 5:
			var y := 3.25 + 0.27 * float(k)
			for q: Array in [[-0.32, 0.38, 0.62, 0.5], [0.32, 0.38, 0.62, 0.5], [-0.32, -0.38, 0.62, 0.5], [0.32, -0.38, 0.62, 0.5]]:
				_block(Vector3(float(q[0]) + rr(-0.03, 0.03), y, (FZ + BZ) * 0.5 + float(q[1]) * 1.05), Vector3(0.70, 0.29, 0.84), 0.0, "stone", 0.12)
		_block(Vector3(0, 4.62, (FZ + BZ) * 0.5), Vector3(1.62, 0.14, 1.85), 0.0, "dark", 0.0)
		lathe(Vector3(0, 4.68, (FZ + BZ) * 0.5), PackedVector2Array([Vector2(0.27, 0), Vector2(0.22, 0.42), Vector2(0.27, 0.46), Vector2(0.16, 0.46), Vector2(0.0, 0.2)]), "clay", 9)
		h_croft_roof(0.35, LONG + 0.35, FZ + 0.42, BZ - 0.42, 1.90, 3.62)
		box(Vector3(2.65, 0.88, FZ + 0.0), Vector3(1.0, 1.75, 0.10), "char")                                                      # his door: half open, the fire behind
		for k in 6:
			var t := float(k) / 5.0
			quad(Vector3(2.17, 0.02, FZ + 0.06), Vector3(2.38 + 0.6 * t, 0.02, FZ + 0.06), Vector3(2.38 + 0.6 * t, 1.70 - 0.2 * t, FZ + 0.06), Vector3(2.17, 1.70, FZ + 0.06), Vector3(0, 0, 1), h_mix("amber", "ember", 0.3 + 0.3 * t, 0.42), STONE, k == 0)
		for k in 4:
			box(Vector3(3.10 + 0.10 * float(k), 0.87, FZ + 0.42 + 0.21 * float(k)), Vector3(0.24, 1.66, 0.05), "clothgreen", -1.12, 0.0, 0.0, 0.95)
		_block(Vector3(2.65, 1.80, FZ), Vector3(1.5, 0.22, 0.60), 0.0, "stone", 0.0)
		box(Vector3(4.12, 1.15, FZ + 0.27), Vector3(0.62, 0.62, 0.06), "amber", 0.0, 0.0, 0.0, 0.8, STONE, true)
		for q: Array in [[0.0, 0.0, 0.05, 0.66], [0.0, 0.0, 0.66, 0.05], [0.0, 0.34, 0.76, 0.08], [0.0, -0.34, 0.76, 0.08], [0.34, 0.0, 0.08, 0.7], [-0.34, 0.0, 0.08, 0.7]]:
			box(Vector3(4.12 + float(q[0]), 1.15 + float(q[1]), FZ + 0.30), Vector3(float(q[2]), float(q[3]), 0.07), "plank")
		h_hearth(Vector3(-0.78, 0, (FZ + BZ) * 0.5 + 0.1), -0.85)
		for s: float in [-1.42, -2.32]:                                                                                          # the dead man's doorway, its lintel, the ram
			_block(Vector3(-1.32 + s, 0.9, FZ), Vector3(0.26, 1.8, 0.62), 0.0, "stone", 0.35)
		_block(Vector3(-3.2, 1.92, FZ + 0.02), Vector3(1.55, 0.28, 0.66), 0.0, "stone", 0.35)
		h_ram_skull(Vector3(-3.2, 2.32, FZ + 0.16), 2.0)
		for q: Array in [[-4.6, 1.6, -1.3, 0.12], [-3.4, 1.7, -0.7, 0.15]]:                                                         # what is left of the roof
			bough(Vector3(float(q[0]), float(q[1]), BZ + 0.1), Vector3(float(q[2]) - 0.5, float(q[3]), FZ - 0.9), 0.085, 0.06, "char", 5, 0.03, 3, 0.6)
		bough(Vector3(-0.5, 3.0, -4.7), Vector3(-3.6, 0.95, -5.6), 0.10, 0.07, "bark", 5, -0.03, 3, 0.7)
		for i in 16:
			_fern(Vector3(rr(-4.5, -1.4), 0.02, rr(BZ + 0.5, FZ - 0.5)), rr(0.45, 0.85)))
	_solid(base + Vector3(3.9, 1.2, 4.7 + FZ), Vector3(2.3, 2.6, 0.7))
	_solid(base + Vector3(1.25, 1.2, 4.7 + FZ), Vector3(1.6, 2.6, 0.7))
	_solid(base + Vector3(2.7, 1.2, 4.7 + BZ), Vector3(4.8, 2.6, 0.7))
	_solid(base + Vector3(LONG, 1.4, 0), Vector3(0.7, 2.9, 3.8))
	_solid(base + Vector3(0, 1.4, 0), Vector3(1.1, 3.0, 3.8))
	_solid(base + Vector3(-LONG, 0.7, 0), Vector3(0.7, 1.5, 3.8))
	_solid(base + Vector3(-2.6, 0.7, 4.7 + BZ), Vector3(4.8, 1.5, 0.7))
	_solid(base + Vector3(-4.35, 0.7, 4.7 + FZ), Vector3(1.5, 1.5, 0.7))
	_solid(base + Vector3(-1.5, 0.4, 4.7 + FZ), Vector3(2.2, 1.0, 0.7))
	for i in 38:                                                               # heather up to both doors
		var px := rr(-9.0, 9.0)
		var pz := rr(-9.5, 3.4)
		if absf(px) < 6.0 and pz < -2.0 and pz > -7.4:
			continue
		if (absf(px) < 1.2 or absf(px - 2.6) < 0.8) and pz > -3.0:
			continue
		var q := rr(0.32, 0.70)
		crown(on(px, pz, q * 0.25), Vector3(q, q * 0.6, q), "heather" if posmod(i, 5) != 0 else "heath", 24.0, 0.17, -0.25, 0.4, 0.4, rr(0.85, 1.15))
	for i in 9:                                                                # one path, kept clear
		_block(on(2.65 - 0.27 * float(i) + rr(-0.1, 0.1), -2.2 + 0.50 * float(i), 0.0), Vector3(rr(0.5, 0.75), 0.12, 0.40), rr(-0.3, 0.3), "stone", 0.2)
	tufts(0, -3.0, 9.0, 7.0, 40, "drygrass", 0.4, "", 3.0)


## A hearth in a wall, its mouth to +z of the turn: dark back, two cheeks, a slab, embers that are not out.
func h_hearth(o: Vector3, yaw: float) -> void:
	_put(o, yaw, func() -> void:
		box(Vector3(0, 0.62, -0.02), Vector3(1.25, 1.15, 0.12), "char", 0.0, 0.0, 0.0, 0.6, STONE)
		for s: float in [-0.72, 0.72]:
			_block(Vector3(s, 0.6, 0.14), Vector3(0.26, 1.25, 0.46), 0.0, "stone", 0.0)
		_block(Vector3(0, 1.32, 0.16), Vector3(1.85, 0.26, 0.55), 0.0, "stone", 0.1)
		_block(Vector3(0, 0.05, 0.42), Vector3(1.6, 0.14, 0.95), 0.0, "dark", 0.0)
		mass(Vector3(0, 0.14, 0.24), Vector3(0.50, 0.13, 0.26), "ash", 0.4, 1.1, 0.0, 1.0, LEAF)
		for k in 15:
			gem(Vector3(rr(-0.36, 0.36), rr(0.20, 0.30), rr(0.14, 0.42)), rr(0.04, 0.085), rr(0.03, 0.06), "ember", true)
		for k in 5:
			var x := -0.25 + 0.12 * float(k)
			leaf(Vector3(x, 0.24, 0.22), Vector3(rr(-0.2, 0.2), 1, 0), rr(0.2, 0.42), 0.13, Vector3(0, 0, 1), col("ember", 0.4), col("flame", r()), 0.3, 1.0, true))


## A turf roof over x0..x1, z0..z1: sagging, thick at the eaves, grass and weights on it.
func h_croft_roof(x0: float, x1: float, z0: float, z1: float, eave: float, ridge: float) -> void:
	var at := func(u: float, w: float) -> Vector3:
		var s := absf(w * 2.0 - 1.0)
		return Vector3(lerpf(x0, x1, u), lerpf(ridge, eave, pow(s, 1.12)) - 0.16 * sin(PI * u) + 0.10 * h_noise(u * 9.0, w * 9.0), lerpf(z0, z1, w))
	h_sheet(at, 16, 12, func(u: float, w: float) -> Color: return h_mix("grass", "moss" if h_noise(u * 7.0, w * 7.0 + 4.0) < 0.5 else "drygrass", 0.55 * h_noise(u * 14.0, w * 12.0 + 7.0), lerpf(0.82, 1.12, h_noise(u * 21.0, w * 17.0))))
	for w: float in [0.0, 1.0]:
		h_sheet(func(u: float, t: float) -> Vector3:
			var q: Vector3 = at.call(u, w)
			return q - Vector3(0, 0.26 * t + 0.05 * sin(u * 40.0) * t, 0.06 * t * (1.0 if w < 0.5 else -1.0)), 24, 1, func(_u: float, _t: float) -> Color: return col("earth", r(), 0.95), 1.0, STONE, false, true)
	for u: float in [0.0, 1.0]:
		h_sheet(func(w: float, t: float) -> Vector3:
			var q: Vector3 = at.call(u, w)
			return q - Vector3(0, 0.26 * t, 0), 12, 1, func(_u: float, _t: float) -> Color: return col("earth", r(), 0.9), 1.0, STONE, false, true)
	for i in 90:
		var q: Vector3 = at.call(rr(0.02, 0.98), r())
		for k in 3:
			leaf(q, Vector3(rr(-0.5, 0.5), 1, rr(-0.5, 0.5)), rr(0.16, 0.36), 0.05, Vector3.UP, col("grass", r(), 0.85), col("drygrass", r(), 1.05), 0.5)
	for i in 5:                                                                # ropes over it, a stone at each end
		var u := 0.12 + 0.19 * float(i)
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 9:
			var q: Vector3 = at.call(u, float(k) / 8.0)
			pts.append(q + Vector3(0, 0.05, 0))
			rs.append(0.022)
		limb(pts, rs, "rope", 4)
		for e in 2:
			var q := pts[0 if e == 0 else 8] + Vector3(0, -0.38, 0.05 if e == 0 else -0.05)
			bough(q + Vector3(0, 0.38, 0), q, 0.018, 0.018, "rope", 3, 0.0, 1)
			mass(q, Vector3(0.12, 0.14, 0.10), "stone", 0.3, 1.0, 0.0, 1.0, LEAF)


func h_ram_skull(o: Vector3, s: float) -> void:
	limb(PackedVector3Array([o + Vector3(0, 0.12, 0) * s, o + Vector3(0, 0.05, 0.10) * s, o + Vector3(0, -0.13, 0.17) * s]), PackedFloat32Array([0.095 * s, 0.085 * s, 0.045 * s]), "bone", 7)
	for e: float in [-1.0, 1.0]:
		gem(o + Vector3(0.065 * e, 0.07, 0.135) * s, 0.032 * s, 0.035 * s, "char", false)
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 11:
			var t := float(k) / 10.0
			var a := t * TAU * 0.98
			pts.append(o + Vector3(e * (0.08 + 0.20 * t + 0.02), 0.15 + 0.15 * sin(a) * (1.0 - 0.35 * t), -0.02 - 0.15 * (1.0 - cos(a)) * (1.0 - 0.35 * t) + 0.12 * t) * s)
			rs.append(lerpf(0.058, 0.012, t) * s)
		limb(pts, rs, "straw", 6, 0.3)


# ------------------------------------------------------------------ jungle

## A parrot on the wing, `s` its length from beak to tail.
func h_macaw(o: Vector3, s: float, yaw: float, lift: float, body: String, wing: String, edge: String) -> void:
	_put(o, yaw, func() -> void:
		limb(PackedVector3Array([Vector3(0, 0, 0.32) * s, Vector3(0, 0.01, 0.18) * s, Vector3(0, 0, 0.0) * s, Vector3(0, -0.01, -0.18) * s]), PackedFloat32Array([0.03 * s, 0.07 * s, 0.075 * s, 0.03 * s]), body, 6)
		gem(Vector3(0, -0.02, 0.35) * s, 0.03 * s, 0.05 * s, "char", false)
		for e: float in [-1.0, 1.0]:
			var a := Vector3(0.05 * e, 0.02, 0.10) * s
			var b := Vector3(0.05 * e, 0.02, -0.10) * s
			var m := Vector3(0.30 * e, 0.02 + 0.20 * lift, 0.14) * s
			var m2 := Vector3(0.30 * e, 0.02 + 0.16 * lift, -0.12) * s
			var tip := Vector3(0.62 * e, 0.02 + 0.30 * lift, -0.08) * s
			var c0 := col(body, r(), 1.05)
			var c1 := col(wing, r(), 1.1)
			var c2 := col(edge, r(), 1.05)
			var nm := Vector3(-0.3 * e * lift, 1, 0).normalized()
			tri(a, m, m2, nm, c0, c1, c2, Vector3.ZERO, STONE, Vector2.ZERO, true)
			tri(a, m2, b, nm, c0, c2, c0, Vector3.ZERO, STONE, Vector2.ZERO, true)
			tri(m, tip, m2, nm, c1, c2, c2, Vector3.ZERO, STONE, Vector2.ZERO, true)
		for e: float in [-0.5, 0.0, 0.5]:
			leaf(Vector3(0, 0, -0.14) * s, Vector3(0.12 * e, -0.05, -1), 0.60 * s, 0.06 * s, Vector3.UP, col(body, r()), col(wing if e == 0.0 else body, r(), 1.1), 0.0))


## A flowering plant that lives on a bough: straps in a whorl, and orchids out of it on their wires.
func h_epiphyte(o: Vector3, s: float, flower: String) -> void:
	for k in 9:
		var a := TAU * float(k) / 9.0 + r() * 0.4
		leaf(o, _ring_pt(a, 1.0) + Vector3(0, rr(0.3, 1.2), 0), s * rr(0.7, 1.1), s * 0.17, Vector3.UP, col("jungle", r(), 0.9), col("palm", r(), 1.15), 0.4)
	for k in 5:
		var a := rr(0.0, TAU)
		var m := o + _ring_pt(a, 0.55 * s) + Vector3(0, rr(-0.5, 0.35) * s, 0)
		for j in 5:
			leaf(m, Vector3(cos(TAU * float(j) / 5.0), sin(TAU * float(j) / 5.0), 0.35).rotated(Vector3.UP, PI * 0.5 - a), s * 0.21, s * 0.17, _ring_pt(a, 1.0) + Vector3(0, 0.2, 0), col(flower, r(), 1.0), col(flower, r(), 1.15), 0.4)


## The kapok: evening at its foot, noon half way, a sea wind in its top; a boy's ladder of creepers up the front of it.
func _ladder_tree() -> void:
	const CZ := -7.6
	var o := on(0, CZ)
	var pts := PackedVector3Array([o - Vector3(0, 0.3, 0), o + Vector3(0.1, 4, 0), o + Vector3(0.5, 11, 0.1), o + Vector3(0.5, 19, -0.2), o + Vector3(-0.2, 27, 0), o + Vector3(-0.4, 34, 0.3), o + Vector3(0.1, 39.5, 0)])
	limb(pts, PackedFloat32Array([2.1, 1.65, 1.4, 1.25, 1.15, 0.95, 0.4]), "dead", 12, 0.10, 0.25)
	_solid(o + Vector3(0, 3, 0), Vector3(3.2, 7, 3.2))
	for i in 8:                                                                # roots like walls
		var a := PI * 0.5 + TAU * (float(i) + 0.5) / 8.0
		var reach := rr(3.3, 5.2) if sin(a) < 0.5 else rr(3.0, 3.8)
		var high := rr(5.0, 8.0)
		var side := _ring_pt(a + PI * 0.5, 1.0)
		var bend := rr(-0.6, 0.6)
		var edge := func(u: float) -> Vector3: return _ring_pt(a, 1.2 + reach * u) + side * bend * u * u * 1.6 + Vector3(0, high * pow(1.0 - u, 2.0) + 0.12, 0)
		for e: float in [-1.0, 1.0]:
			h_sheet(func(u: float, w: float) -> Vector3:
				var q: Vector3 = edge.call(u)
				return o + Vector3(q.x, q.y * w, q.z) + side * e * lerpf(0.34, 0.10, w) * (1.1 - 0.7 * u)
				, 9, 4, func(u: float, w: float) -> Color: return h_mix("dead", "moss", 0.65 * (1.0 - w) * h_noise(u * 9.0, w * 5.0 + float(i)), lerpf(0.55, 0.9, w)), -e, WOOD, false, true)
		var ps := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 9:
			var q: Vector3 = edge.call(float(k) / 8.0)
			ps.append(o + q)
			rs.append(lerpf(0.20, 0.07, float(k) / 8.0))
		limb(ps, rs, "dead", 5, 0.1, 0.5)
		if sin(a) < 0.95:
			_solid(o + _ring_pt(a, 1.5 + reach * 0.35) + Vector3(0, 1.2, 0), Vector3(reach * 0.75, 2.6, 0.5), -a)
	for i in 9:                                                                # evening: broad dark leaves and ferns at the foot
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / 9.0
		if sin(a) > 0.75:
			continue
		var q := on(cos(a) * rr(5.5, 8.0), CZ + sin(a) * rr(4.5, 7.0))
		for k in 13:                                                           # great blades on their own stalks
			var b := rr(0.0, TAU)
			var tip := q + _ring_pt(b, rr(0.3, 1.0)) + Vector3(0, rr(0.7, 2.6), 0)
			bough(q, tip, 0.04, 0.025, "jungle", 3, 0.05, 2)
			leaf(tip, _ring_pt(b, 1.0) + Vector3(0, rr(-0.5, 0.2), 0), rr(1.0, 1.7), rr(0.6, 0.95), Vector3.UP, col("jungle", r(), 0.55), col("jungle", r(), 0.9), 0.4, 1.0, false, 0.12)
	for i in 22:
		var a := rr(0.0, TAU)
		_fern(on(cos(a) * rr(3.6, 7.5), CZ + sin(a) * rr(3.4, 5.8)), rr(1.0, 1.9))
	for i in 11:                                                               # noon: boughs like gardens
		var a := 2.4 * float(i) + 0.5
		var y := 14.0 + 1.35 * float(i)
		var f := along(pts, y / 39.5)
		var l := rr(4.5, 7.5)
		var tip := f + _ring_pt(a, l) + Vector3(0, rr(1.0, 2.2), 0)
		bough(f, tip, 0.42, 0.12, "dead", 6, 0.07, 4, 0.6)
		crown(tip + Vector3(0, 0.4, 0), Vector3(2.7, 1.0, 2.4), "palm" if posmod(i, 2) == 0 else "leaf", 2.6, 0.80, 0.1, 0.5, 0.5, 1.12)
		for k in 3:
			h_epiphyte(f.lerp(tip, 0.25 + 0.24 * float(k)) + Vector3(0, 0.45, 0), rr(0.8, 1.25), ["pink", "orange", "violet"][posmod(i + k, 3)])
		for k in 2:                                                            # what hangs from them
			var h0 := f.lerp(tip, 0.4 + 0.4 * float(k)) + Vector3(0, 0.3, 0)
			var drop := rr(4.0, 11.0)
			rope(h0, h0 + Vector3(rr(-0.8, 0.8), -drop, rr(-0.5, 0.5)), 0.0, 0.045, "bark", 5)
			for j in 6:
				leaf(h0 - Vector3(0, drop * float(j + 1) / 7.0, 0), Vector3(rr(-1, 1), -0.8, rr(-1, 1)), 0.55, 0.24, Vector3(0, 0.3, 1), col("jungle", r(), 0.9), col("leaf", r(), 1.2), 0.8)
	for i in 13:                                                               # the top, wide and flat, in the wind
		var a := 2.4 * float(i)
		var d := 0.0 if i == 0 else (5.0 if i < 5 else rr(9.0, 11.5))
		var f := along(pts, rr(0.80, 0.97))
		var tip := o + _ring_pt(a, d) + Vector3(0, 42.0 - 0.034 * d * d + rr(-0.7, 0.7), 0)
		if i > 0:
			bough(f, tip, 0.45, 0.14, "dead", 6, -0.04, 4)
		crown(tip, Vector3(4.6, 1.75, 4.4) * rr(0.86, 1.05), "moss" if posmod(i, 3) == 0 else "leaf", 1.5, 1.05, 0.05, 0.55, 0.7, 1.28)
	for q: Array in [[-0.30, 17.5], [1.0, 9.5]]:                                 # his ladders
		var x0 := float(q[0])
		var h := float(q[1])
		var foot := on(x0 + 0.2, CZ + 2.75)
		var head := Vector3(o.x + x0 + 0.35, o.y + h, o.z + 1.45)
		var prev := [Vector3.ZERO, Vector3.ZERO]
		var steps := int(h * 1.7)
		for k in steps + 1:
			var t := float(k) / float(steps)
			var m := foot.lerp(head, t) - Vector3(0, 0, 0.75 * sin(PI * minf(t * 1.6, 1.0)) * (1.0 - t)) + Vector3(0.25 * sin(t * 9.0), 0, 0.12)
			var l0 := m + Vector3(-0.25, 0, 0)
			var r0 := m + Vector3(0.25, rr(-0.05, 0.05), 0)
			if k > 0:
				bough(prev[0], l0, 0.05, 0.05, "bark", 4, 0.0, 1, 0.5)
				bough(prev[1], r0, 0.05, 0.05, "bark", 4, 0.0, 1, 0.5)
			bough(l0 - Vector3(0.05, 0, 0), r0 + Vector3(0.05, 0, 0), 0.035, 0.035, "wood", 4, 0.0, 1)
			prev = [l0, r0]
	for i in 9:                                                                # wings, crossing the middle
		var t := float(i) / 8.0
		h_macaw(o + Vector3(lerpf(-9.0, 9.5, t), 17.0 + 6.0 * sin(t * 5.0) + rr(-1.0, 1.0), 4.5 + 2.0 * cos(t * 7.0)), rr(1.7, 2.2), PI * 0.5 + rr(-0.3, 0.3), [0.9, -0.5, 0.5, 1.1][posmod(i, 4)],
			["red", H_GOLD, "red"][posmod(i, 3)], ["skyblue", "skyblue", H_GOLD][posmod(i, 3)], ["blue", "turquoise", "blue"][posmod(i, 3)])


## A frog, `s` long, in one bright colour.
func h_frog(o: Vector3, s: float, yaw: float, role: String) -> void:
	_put(o, yaw, func() -> void:
		mass(Vector3(0, 0.34, -0.05) * s, Vector3(0.30, 0.26, 0.42) * s, role, 0.08, 1.05)
		mass(Vector3(0, 0.46, 0.30) * s, Vector3(0.25, 0.19, 0.24) * s, role, 0.08, 1.15)
		for e: float in [-1.0, 1.0]:
			gem(Vector3(0.15 * e, 0.63, 0.32) * s, 0.085 * s, 0.09 * s, "yolk", false)
			gem(Vector3(0.18 * e, 0.63, 0.38) * s, 0.05 * s, 0.055 * s, "char", false)
			limb(PackedVector3Array([Vector3(0.20 * e, 0.28, -0.28) * s, Vector3(0.46 * e, 0.34, -0.08) * s, Vector3(0.44 * e, 0.03, 0.02) * s, Vector3(0.52 * e, 0.02, 0.22) * s]), PackedFloat32Array([0.13 * s, 0.09 * s, 0.05 * s, 0.05 * s]), role, 4)
			limb(PackedVector3Array([Vector3(0.18 * e, 0.28, 0.20) * s, Vector3(0.32 * e, 0.14, 0.30) * s, Vector3(0.30 * e, 0.02, 0.42) * s]), PackedFloat32Array([0.07 * s, 0.05 * s, 0.05 * s]), role, 4))


## The rain god's basin: the priests are gone, the serpent is cracked, the congregation is green, red, blue and gold.
func _frog_choir() -> void:
	const CZ := -3.9
	const HALF := 2.5
	var base := on(0, CZ)
	for k in 4:                                                                # the four walls: a plinth, carved blocks, a lip
		var a := PI * 0.5 * float(k)
		_put(base, a, func() -> void:
			for i in 6:
				var x := -HALF + 0.42 + 0.833 * float(i)
				if k == 1 and i == 4:
					_block(Vector3(x + 0.1, 0.2, HALF + 0.42), Vector3(0.78, 0.56, 0.44), 0.35, "stone", 0.7, 0.2)                # one has been pushed out
					continue
				_block(Vector3(x, 0.34, HALF), Vector3(0.84, 0.74, 0.52), 0.0, "stone", 0.32)
				_block(Vector3(x + rr(-0.02, 0.02), 0.80, HALF), Vector3(0.86, 0.20, 0.72), 0.0, "stone", 0.62)
				var ce := Vector3(x, 0.38, HALF + 0.27)                             # a glyph in each: a sun, a wave, a face
				match posmod(i + k, 3):
					0:
						for j in 8:
							gem(ce + Vector3(cos(TAU * float(j) / 8.0), sin(TAU * float(j) / 8.0), 0) * 0.19, 0.045, 0.05, "lichen", false)
						mass(ce, Vector3(0.10, 0.10, 0.04), "lichen", 0.05, 0.9, 0.0, 1.0, LEAF)
					1:
						for j in 3:
							bough(ce + Vector3(-0.24, -0.16 + 0.15 * float(j), 0), ce + Vector3(0.24, -0.10 + 0.15 * float(j), 0), 0.035, 0.035, "lichen", 4, 0.06, 3)
					_:
						box(ce, Vector3(0.40, 0.42, 0.06), "lichen", 0.0, 0.0, 0.0, 0.82, STONE)
						for e: float in [-0.10, 0.10]:
							box(ce + Vector3(e, 0.07, 0.03), Vector3(0.08, 0.08, 0.04), "char", 0.0, 0.0, 0.0, 1.0, STONE)
						box(ce + Vector3(0, -0.11, 0.03), Vector3(0.22, 0.06, 0.04), "char", 0.0, 0.0, 0.0, 1.0, STONE)
			mass(Vector3(HALF, 0.72, HALF), Vector3(0.44, 0.52, 0.44), "stone", 0.2, 1.0, 0.0, 1.0, STONE, -1.0, "moss", 0.35))
		_solid(base + Vector3(0, 0.5, HALF).rotated(Vector3.UP, a), Vector3(5.6, 1.2, 0.7), a)
	_solid(base + Vector3(0, 0.35, 0), Vector3(4.6, 0.7, 4.6))
	pool(base + Vector3(0, 0.62, 0), 3.0, 3.0, 0.0, 28)
	var spots: Array[Vector3] = []
	for q: Array in [[-1.45, 1.35, 0.62], [0.15, 1.55, 0.50], [1.45, 1.15, 0.66], [-0.55, 0.25, 0.78], [0.95, -0.15, 0.55], [-1.75, -0.45, 0.50], [1.75, -1.25, 0.52], [-1.05, -1.45, 0.62], [0.35, -1.35, 0.42], [2.0, 0.2, 0.32], [-0.45, 1.05, 0.26], [0.45, 0.75, 0.24]]:
		var c0 := base + Vector3(float(q[0]), 0.64, float(q[1]))
		h_pad(c0, float(q[2]), "jungle" if float(q[2]) > 0.3 else "lily", 1.25, 0.09 if float(q[2]) > 0.4 else 0.0)
		spots.append(c0)
	for q: Array in [[-0.05, 0.78], [-1.9, 0.6], [1.45, 0.42]]:                    # its lilies
		for ring in 2:
			for k in 9:
				var b := TAU * (float(k) + 0.5 * float(ring)) / 9.0
				leaf(base + Vector3(float(q[0]), 0.67, float(q[1])), Vector3(cos(b), 0.6 + 0.9 * float(ring), sin(b)), 0.24, 0.10, Vector3.UP, col("pink", 0.2, 1.0), col("rose" if ring == 0 else "white", 0.9, 1.05), 0.0)
	var jewels := ["red", "skyblue", "yolk", "orange", "turquoise", "jade", "rose", "poppy", H_GOLD]
	for i in 26:
		var c0 := spots[posmod(i, spots.size())]
		var a := 2.4 * float(i)
		h_frog(c0 + _ring_pt(a, 0.10 + 0.20 * r()) + Vector3(0, 0.01, 0), rr(0.13, 0.19), rr(-0.9, 0.9), jewels[posmod(i * 4 + 1, 9)])
	for i in 15:                                                               # and those along the edge, facing him
		var x := -2.3 + 0.33 * float(i)
		h_frog(base + Vector3(x, 0.89, HALF + rr(-0.14, 0.18)), rr(0.12, 0.17), rr(-0.6, 0.6), jewels[posmod(i * 5, 9)])
	h_serpent(base + Vector3(0.0, 0.0, -HALF - 0.35))
	_solid(base + Vector3(0, 1.4, -HALF - 0.5), Vector3(1.4, 2.8, 1.2))
	var tree := on(4.6, CZ - 3.4)                                               # the fig that is swallowing it
	limb(PackedVector3Array([tree - Vector3(0, 0.2, 0), tree + Vector3(-0.2, 2.0, 0), tree + Vector3(-0.7, 4.6, 0.3), tree + Vector3(-0.4, 7.2, 0)]), PackedFloat32Array([1.05, 0.70, 0.55, 0.25]), "dead", 9, 0.35, 0.7)
	_solid(tree + Vector3(0, 1.5, 0), Vector3(1.6, 3.2, 1.6))
	for i in 5:
		var a := 2.4 * float(i) + 2.0
		var tip := tree + Vector3(-0.5, 7.6, 0) + _ring_pt(a, 1.0 if i == 0 else 2.7) + Vector3(0, rr(-0.6, 0.9), 0)
		bough(tree + Vector3(-0.6, 5.0, 0.2), tip, 0.26, 0.08, "dead", 5, 0.03, 3, 0.4)
		crown(tip, Vector3(2.1, 1.1, 2.0), "jungle" if posmod(i, 2) == 0 else "leaf", 5.5, 0.55, 0.15, 0.55, 0.5, 1.0)
	for q: Array in [[[3.6, 0.9, -4.8], [2.7, 1.05, -2.6], [2.75, 0.95, 0.6], [3.0, 0.1, 2.9]], [[3.6, 0.8, -5.0], [1.7, 1.05, -2.7], [0.9, 0.62, -1.7], [0.2, 0.5, -1.0]],
			[[3.9, 0.5, -4.4], [3.5, 0.35, -1.6], [2.7, 0.98, 1.6], [2.0, 0.75, 1.95], [1.4, 0.55, 1.4]], [[3.4, 1.1, -5.1], [0.6, 1.25, -3.0], [-1.9, 1.05, -2.75], [-3.0, 0.7, -2.2], [-3.3, 0.0, -0.6]], [[4.2, 0.4, -4.2], [4.4, 0.2, -1.0], [3.5, 0.15, 2.2], [3.9, 0.0, 4.0]]]:
		var ps := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in q.size():
			var e: Array = q[k]
			ps.append(base + Vector3(float(e[0]), float(e[1]) + 0.06, float(e[2])))
			rs.append(lerpf(0.26, 0.06, float(k) / float(q.size() - 1)))
		var fine := PackedVector3Array()
		var fr := PackedFloat32Array()
		for k in 13:
			fine.append(along(ps, float(k) / 12.0) + Vector3(rr(-0.07, 0.07), rr(-0.03, 0.05), rr(-0.07, 0.07)))
			fr.append(lerpf(0.25, 0.05, float(k) / 12.0))
		limb(fine, fr, "dead", 6, 0.25, 0.8)
	for i in 20:
		var a := rr(0.0, TAU)
		if sin(a) > 0.6 and absf(cos(a)) < 0.5:
			continue
		_fern(base + Vector3(cos(a) * rr(3.4, 4.6), gy(cos(a) * 4.0, CZ + sin(a) * 4.0) - base.y, sin(a) * rr(3.4, 4.6)), rr(0.8, 1.5))
	_put(base + Vector3(-3.35, 0.62, 2.5), 0.5, func() -> void:                  # the gong
		_put(Vector3.ZERO, 0.0, func() -> void:
			var rings := [0.64, 0.58, 0.44, 0.30, 0.20, 0.0]
			var deep := [-0.06, 0.05, 0.02, 0.06, 0.05, 0.15]
			for j in 5:
				for s in 18:
					var a0 := TAU * float(s) / 18.0
					var a1 := TAU * float(s + 1) / 18.0
					var f := func(a: float, k: int) -> Vector3: return Vector3(cos(a) * float(rings[k]), sin(a) * float(rings[k]) * 0.96, float(deep[k]) - sin(a) * float(rings[k]) * 0.28)
					var old := h_noise(cos(a0) * 3.0 * float(rings[j]) + 9.0, sin(a0) * 3.0 * float(rings[j]) + 9.0) < 0.42
					quad(f.call(a0, j), f.call(a1, j), f.call(a1, j + 1), f.call(a0, j + 1), Vector3(0.0, 0.3, 1.0).normalized(), col("verdigris" if old else (H_BRASS if j > 2 else H_BRONZE), r(), 1.1), STONE, false, true)))


## A stone serpent rearing out of the wall: feathered collar, open jaws, a crack through its neck, a thread of water from its mouth.
func h_serpent(o: Vector3) -> void:
	var pts := PackedVector3Array([Vector3(0, 0, -0.2), Vector3(0.05, 0.9, -0.30), Vector3(0.0, 1.7, -0.38), Vector3(-0.03, 2.35, -0.12), Vector3(0, 2.62, 0.36), Vector3(0, 2.52, 0.78)])
	var ps := PackedVector3Array()
	for q in pts:
		ps.append(o + q)
	limb(ps, PackedFloat32Array([0.62, 0.52, 0.44, 0.40, 0.38, 0.30]), "stone", 9, 0.12, 0.6)
	for k in 9:                                                                # scales down its breast
		var q := along(ps, 0.05 + 0.085 * float(k))
		box(q + Vector3(0, 0, lerpf(0.50, 0.40, float(k) / 8.0)), Vector3(0.52, 0.15, 0.12), "lichen", 0.0, 0.0, -0.25, 0.86, STONE)
	for e: float in [-1.0, 1.0]:                                              # the collar of stone feathers
		for k in 6:
			var a := lerpf(-0.5, 1.45, float(k) / 5.0)
			var root := o + Vector3(0.22 * e, 2.35, 0.0)
			var tip := root + Vector3(cos(a) * e, sin(a), -0.20) * rr(0.72, 0.92)
			var m := (root + tip) * 0.5 + Vector3(0, 0, 0.10)
			limb(PackedVector3Array([root, m, tip]), PackedFloat32Array([0.09, 0.15, 0.03]), "verdigris" if posmod(k, 2) == 0 else "stone", 4, 0.1)
		mass(o + Vector3(0.25 * e, 2.78, 0.62), Vector3(0.10, 0.11, 0.10), H_GOLD, 0.05, 1.05, 0.0, 1.0, STONE)                    # its eyes, still gilt
		gem(o + Vector3(0.31 * e, 2.79, 0.68), 0.045, 0.06, "char", false)
		limb(PackedVector3Array([o + Vector3(0.17 * e, 2.90, 0.50), o + Vector3(0.30 * e, 3.18, 0.28), o + Vector3(0.26 * e, 3.38, 0.0)]), PackedFloat32Array([0.10, 0.07, 0.02]), "stone", 5)
	limb(PackedVector3Array([o + Vector3(0, 2.68, 0.55), o + Vector3(0, 2.70, 1.0), o + Vector3(0, 2.64, 1.30)]), PackedFloat32Array([0.36, 0.25, 0.12]), "stone", 7, 0.1, 0.5)                    # the jaws
	limb(PackedVector3Array([o + Vector3(0, 2.36, 0.55), o + Vector3(0, 2.24, 0.88), o + Vector3(0, 2.24, 1.12)]), PackedFloat32Array([0.26, 0.17, 0.09]), "stone", 7, 0.1, 0.5)
	for e: float in [-0.15, 0.15]:
		limb(PackedVector3Array([o + Vector3(e, 2.52, 1.10), o + Vector3(e, 2.30, 1.14)]), PackedFloat32Array([0.045, 0.008]), "bone", 4)
	var crack := PackedVector3Array()
	for k in 7:
		crack.append(o + Vector3(-0.42 + 0.14 * float(k), 1.55 + 0.13 * float(posmod(k, 2)) + 0.03 * float(k), 0.10 + 0.10 * sin(PI * float(k) / 6.0)))
	h_ribbon(crack, 0.06, "char", false, Vector3(0, 0, 1))
	var fall := PackedVector3Array()
	for k in 9:
		var t := float(k) / 8.0
		fall.append(o + Vector3(0, 2.36 - 1.70 * t * t, 1.02 + 0.50 * t))
	for a: float in [0.0, 1.2]:
		h_ribbon(fall, 0.055, "ice", false, Vector3(sin(a), 0.1, cos(a)), 0.7, 1.05)
	for k in 7:
		gem(fall[8] + _ring_pt(TAU * float(k) / 7.0, rr(0.08, 0.2)) + Vector3(0, rr(0.02, 0.14), 0), 0.018, 0.026, "snow", false)


# ------------------------------------------------------------------ karst

## The radius of a limestone needle at the angle a and the share t of its height: fluted by rain, waisted, ledged.
func h_needle_rad(a: float, t: float, rad: float, salt: float) -> float:
	var ledge := 0.14 * smoothstep(0.55, 0.95, h_noise(t * 9.0 + salt, a * 0.8 + salt))
	var flute := 0.09 * cos(a * 8.0 + 1.6 * sin(t * 7.0 + salt)) + 0.05 * cos(a * 17.0 + salt)
	return rad * (lerpf(1.18, 0.66, pow(t, 0.8)) + 0.13 * sin(t * 11.0 + salt) * (1.0 - t * 0.5) + ledge + flute) * (1.0 if t < 0.93 else lerpf(1.0, 0.62, (t - 0.93) / 0.07))


func h_needle(o: Vector3, h: float, rad: float, lean: Vector3, salt: float) -> void:
	var at := func(u: float, w: float) -> Vector3:
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := h_needle_rad(a, w, rad, salt)
		return o + lean * w * w + Vector3(cos(a) * d, h * w - 0.4, sin(a) * d)
	h_sheet(at, 40, 26, func(u: float, w: float) -> Color:
		var a := TAU * (u if u < 1.0 else 0.0)
		var streak := h_noise(cos(a) * 9.0 + 20.0, sin(a) * 9.0 + w * 1.5 + 20.0)
		var green := smoothstep(0.62, 0.80, h_noise(cos(a) * 4.0 + 50.0, w * 14.0 + sin(a) * 4.0)) * 0.85
		var cc := h_mix("lichen" if h_noise(w * 11.0 + 3.0, u * 2.0) > 0.42 else "chalk", "dark", smoothstep(0.38, 0.72, streak) * 0.85 + 0.20 * (1.0 - w), lerpf(0.78, 1.0, w))
		return cc.lerp(col("moss", 0.2, 0.75), maxf(green, smoothstep(0.93, 1.0, w))), -1.0)
	var top := o + lean + Vector3(0, h - 0.4, 0)
	mass(top - Vector3(0, 0.3, 0), Vector3(rad * 0.62, 1.1, rad * 0.62), "moss", 0.3, 0.75, 0.0, 1.0, STONE)
	for i in 8:                                                                # its green cap, spilling
		var a := 2.4 * float(i) + salt
		var d := rad * (0.15 if i == 0 else rr(0.35, 0.62))
		crown(top + _ring_pt(a, d) + Vector3(0, rr(0.4, 1.6) - d * 0.15, 0), Vector3(1.7, 1.15, 1.6) * rr(0.8, 1.15), "jungle" if posmod(i, 3) == 0 else "leaf", 5.0, 0.55, 0.25, 0.55, 0.5, 1.05)
	for i in 3:
		var a := 2.1 * float(i) + salt
		var f := top + _ring_pt(a, rad * 0.3)
		var tip := f + _ring_pt(a, 1.3) + Vector3(0, rr(2.6, 3.6), 0)
		limb(PackedVector3Array([f, f.lerp(tip, 0.5) - _ring_pt(a, 0.5), tip]), PackedFloat32Array([0.20, 0.14, 0.06]), "bark", 5, 0.2)
		crown(tip, Vector3(1.6, 0.6, 1.4), "leaf", 6.0, 0.45, 0.0, 0.5, 0.6, 1.15)
	for i in 34:                                                               # what grows down its sides
		var u := r()
		var t := rr(0.35, 0.97)
		var q: Vector3 = at.call(u, t)
		var n0 := _ring_pt(TAU * u, 1.0)
		for k in 4:
			leaf(q + Vector3(rr(-0.3, 0.3), -0.35 * float(k), rr(-0.3, 0.3)) + n0 * 0.05, n0 * 0.5 + Vector3(rr(-0.4, 0.4), -1.0, rr(-0.4, 0.4)), rr(0.5, 0.95), 0.32, n0, col("jungle", r(), 0.8), col("leaf", r(), 1.15), 0.5)
	for q: Array in [[0.0, 2.6, 3.4], [0.35, 1.9, 2.8], [0.7, 2.2, 3.1], [-0.4, 1.5, 2.7]]:       # blocks fallen at the foot
		var a := float(q[0]) * TAU + salt
		if sin(a) < 0.8:
			_stone(o + _ring_pt(a, rad * 1.35) + Vector3(0, float(q[1]) * 0.25, 0), Vector3(float(q[1]) * 0.55, float(q[1]) * 0.5, float(q[2]) * 0.4), 0.45)
	_solid(o + Vector3(0, 6.0, 0), Vector3(rad * 1.7, 13.0, rad * 1.7))
	_solid(o + Vector3(0, 6.0, 0), Vector3(rad * 1.6, 13.0, rad * 1.6), PI * 0.25)


## Two needles of stone and one bridge between them, grown, not built.
func _needle_bridge() -> void:
	const Z := -12.5
	h_needle(on(-12.4, Z), 31.0, 4.4, Vector3(1.4, 0, 0.3), 1.0)
	h_needle(on(12.6, Z - 0.6), 28.5, 4.7, Vector3(-1.6, 0, 0.2), 5.0)
	var a := Vector3(-8.3, 23.0 + gy(-12.4, Z), Z + 0.3)
	var b := Vector3(8.3, 22.2 + gy(12.6, Z), Z)
	var line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 3.3 * 4.0 * t * (1.0 - t), 0)
	for k in 6:                                                                # the braid he walks on
		var ps := PackedVector3Array()
		var rs := PackedFloat32Array()
		for i in 35:
			var t := lerpf(-0.10, 1.10, float(i) / 34.0)
			var ph := TAU * (float(k) / 6.0 + t * 3.0)
			ps.append(h_v(line.call(t)) + Vector3(0, 0.20 * sin(ph), 0.62 * cos(ph)))
			rs.append(lerpf(0.26, 0.15, sin(PI * clampf(t, 0.0, 1.0))) * (1.0 if posmod(k, 2) == 0 else 0.75))
		limb(ps, rs, "bark" if posmod(k, 3) != 0 else "dead", 6, 0.3, 0.9)
	for side: float in [-1.0, 1.0]:                                            # rails of the thinner roots, and what ties them in
		for lvl in 2:
			var ps := PackedVector3Array()
			var rs := PackedFloat32Array()
			for i in 25:
				var t := lerpf(-0.06, 1.06, float(i) / 24.0)
				ps.append(h_v(line.call(t)) + Vector3(0, 0.62 + 0.55 * float(lvl) + 0.06 * sin(t * 31.0 + side), side * (0.85 + 0.12 * float(lvl))))
				rs.append(0.085 if lvl == 1 else 0.05)
			limb(ps, rs, "bark", 5, 0.3, 0.5)
		for i in 26:
			var t := (float(i) + 0.5) / 26.0
			var q: Vector3 = line.call(t)
			var q2: Vector3 = line.call(t + (0.022 if posmod(i, 2) == 0 else -0.022))
			bough(q + Vector3(0, 0.0, side * 0.6), q2 + Vector3(0, 1.18, side * 0.97), 0.045, 0.03, "bark", 4, 0.0, 2)
	for i in 46:                                                               # rootlets and moss under it
		var t := rr(0.02, 0.98)
		var q: Vector3 = h_v(line.call(t)) + Vector3(0, -0.2, rr(-0.6, 0.6))
		if posmod(i, 2) == 0:
			var l := rr(0.8, 3.4)
			bough(q, q + Vector3(rr(-0.15, 0.15), -l, rr(-0.1, 0.1)), 0.035, 0.008, "bark", 3, 0.0, 2)
			leaf(q - Vector3(0, l * 0.5, 0), Vector3(0.3, -1, 0.2), 0.42, 0.18, Vector3(0, 0.2, 1), col("leaf", r(), 0.9), col("leaf", r(), 1.2), 0.8)
		else:
			leaf(q, Vector3(rr(-0.3, 0.3), -1, 0), rr(0.5, 1.0), 0.32, Vector3(0, 0.3, 1), col("moss", r(), 0.7), col("moss", r(), 1.1), 0.7)
	for e in 2:                                                                # the figs at its ends, holding on with everything they have
		var s := -1.0 if e == 0 else 1.0
		var f: Vector3 = h_v(line.call(-0.07 if e == 0 else 1.07)) + Vector3(0, 0.2, 0.6)
		limb(PackedVector3Array([f - Vector3(0, 0.8, 0), f + Vector3(-0.2 * s, 1.4, 0.2), f + Vector3(-0.8 * s, 3.2, 0.3), f + Vector3(-1.1 * s, 4.6, 0.3)]), PackedFloat32Array([0.75, 0.50, 0.38, 0.15]), "bark", 8, 0.3, 0.6)
		for k in 4:
			var ang := 2.4 * float(k) + 0.6
			crown(f + Vector3(-1.0 * s, 4.6, 0.3) + _ring_pt(ang, 1.5) + Vector3(0, rr(-0.5, 0.8), 0), Vector3(1.8, 1.0, 1.6), "leaf", 5.0, 0.5, 0.15, 0.55, 0.5, 1.12)
		for k in 9:
			var ps := PackedVector3Array()
			var rs := PackedFloat32Array()
			var dz := rr(-2.6, 2.6)
			for j in 7:
				var t := float(j) / 6.0
				ps.append(f + Vector3(s * (0.4 + 0.3 * sin(t * 5.0 + float(k))) + s * 0.3 * absf(dz) * t, 0.3 - lerpf(0.0, rr(5.0, 9.5), t), dz * sqrt(t) + 1.1 * t))
				rs.append(lerpf(0.21, 0.03, t))
			limb(ps, rs, "bark", 5, 0.3, 0.5)
	var wed := PackedVector3Array()                                            # the wedding's garland, on the near rail
	for i in 25:
		var t := lerpf(0.24, 0.76, float(i) / 24.0)
		wed.append(h_v(line.call(t)) + Vector3(0, 1.12 - 0.30 * absf(sin(t * 24.0)), 1.03))
	for i in 24:
		mass(wed[i], Vector3(0.13, 0.12, 0.10), "poppy" if posmod(i, 3) != 0 else H_GOLD, 0.3, 1.1)
		if posmod(i, 4) == 2:
			cloth(wed[i] + Vector3(-0.09, 0, 0.05), wed[i] + Vector3(0.09, 0, 0.05), wed[i] + Vector3(0.16, -rr(0.9, 1.5), 0.15), wed[i] + Vector3(0.0, -rr(0.9, 1.4), 0.15), "red", 0.08, 2, 0.8)
	for i in 17:                                                               # swiftlets, below him who crosses
		var q := Vector3(rr(-6.0, 6.0), rr(7.0, 18.0), Z + rr(-3.0, 4.0))
		var yw := rr(0.0, TAU)
		var sp := rr(0.35, 0.55)
		for s: float in [-1.0, 1.0]:
			var d := Vector3(s, 0.35, -0.45).rotated(Vector3.UP, yw)
			leaf(q, d, sp, sp * 0.24, Vector3.UP, col("char", r(), 1.2), col("char", r(), 1.6), 0.0, 1.0, false, 0.05)
	for i in 24:
		var px := rr(-10.0, 10.0)
		var pz := rr(-14.0, -3.5)
		_fern(on(px, pz), rr(0.8, 1.7))
	for i in 7:
		var q := rr(0.4, 0.9)
		_stone(on((2.2 + rr(0.0, 5.0)) * (1.0 if posmod(i, 2) == 0 else -1.0), rr(-9.0, -2.0), q * 0.3), Vector3(q * 1.2, q * 0.8, q), 0.8)


## The hole where the river goes: it comes out of the rock behind, crosses a stone shelf, and steps in.
func _river_goes_home() -> void:
	const CZ := -5.3
	const RAD := 2.75
	var base := on(0, CZ)
	var lip := func(a: float) -> float: return lerpf(0.34, 2.35, smoothstep(0.62, -0.55, sin(a))) + 0.10 * sin(a * 5.0)
	var notch := func(a: float) -> float: return smoothstep(0.80, 0.90, -sin(a)) * 0.34
	h_sheet(func(u: float, w: float) -> Vector3:                               # the shaft: polished at the lip, black below
		var a := TAU * (u if u < 1.0 else 0.0)
		var h: float = float(lip.call(a)) - float(notch.call(a))
		var d := RAD * (1.0 + 0.04 * sin(a * 3.0) + 0.02 * sin(a * 9.0))
		if w < 0.3:
			var q := w / 0.3 * PI * 0.5
			return base + Vector3(cos(a) * (d + 0.42 * (1.0 - sin(q))), h - 0.30 * (1.0 - cos(q)), sin(a) * (d + 0.42 * (1.0 - sin(q))))
		var t := (w - 0.3) / 0.7
		return base + Vector3(cos(a) * d * (1.0 - 0.10 * t + 0.04 * sin(t * 9.0 + a * 2.0)), lerpf(h - 0.30, 0.02, t), sin(a) * d * (1.0 - 0.10 * t))
		, 44, 9, func(u: float, w: float) -> Color:
			var up: float = lip.call(TAU * u)
			return h_mix("lichen", "glassblack", smoothstep(0.30, 0.95, w), lerpf(0.98, 0.55, w) * lerpf(0.90, 1.08, h_noise(u * 40.0, w * 3.0))) if up > 1.0 else h_mix("lichen", "glassblack", smoothstep(0.3, 0.6, w), 0.95), -1.0)
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u
		return base + Vector3(cos(a) * RAD * (1.0 - w), 0.05, sin(a) * RAD * (1.0 - w)), 24, 1, func(_u: float, _w: float) -> Color: return col("glassblack", 0.9, 0.4), -1.0)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the shelf of rock round it, running back to the cliff
		var a := TAU * (u if u < 1.0 else 0.0)
		var back := smoothstep(0.1, -0.9, sin(a))
		var far := lerpf(4.6, 11.5, back) + 1.2 * absf(cos(a)) + 0.5 * h_noise(cos(a) * 3.0 + 9.0, sin(a) * 3.0 + 9.0)
		var d := lerpf(RAD + 0.40, far, w)
		var h: float = float(lip.call(a)) - float(notch.call(a)) * 1.0
		var x := cos(a) * d
		var step := floorf(h_noise(x * 0.5 + 30.0, sin(a) * d * 0.5 + 30.0) * 4.0) * 0.10
		var fall := pow(1.0 - w, 0.55 if back < 0.5 else 0.25) if w < 1.0 else 0.0
		var y := (h - 0.02) * fall - step * sin(PI * w)
		if back > 0.6 and absf(x) < 2.3:
			y = minf(y, 1.86)
		return Vector3(x, lerpf(base.y + y, gy(x, CZ + sin(a) * d) - 0.05, smoothstep(0.0, 1.0, w)), CZ + sin(a) * d)
		, 48, 8, func(u: float, w: float) -> Color:
			var q := h_noise(cos(TAU * u) * (2.0 + 6.0 * w) + 20.0, sin(TAU * u) * (2.0 + 6.0 * w) + 20.0)
			return h_mix("stone", "moss", smoothstep(0.45, 0.75, q) * smoothstep(0.1, 0.4, w) * 0.85, lerpf(1.05, 0.88, w) * lerpf(0.9, 1.08, h_noise(u * 48.0, w * 8.0))))
	var river := func(u: float, w: float) -> Vector3:                          # the river, and its one step down
		var x := (u * 2.0 - 1.0) * 1.95
		if w < 0.55:
			var t := w / 0.55
			return Vector3(x * lerpf(0.75, 1.0, t) + 0.9 * (1.0 - t) * (1.0 - t), base.y + 2.10 + 0.05 * sin(t * 20.0 + u * 7.0) - 0.05 * t, lerpf(-15.8, CZ - RAD * sqrt(maxf(1.0 - pow(x / RAD, 2.0), 0.0)) - 0.25, t))
		var t := (w - 0.55) / 0.45
		var z0 := CZ - RAD * sqrt(maxf(1.0 - pow(x / RAD, 2.0), 0.0)) - 0.25
		return Vector3(x * (1.0 - 0.12 * t), base.y + 2.05 - 2.0 * pow(t, 1.8), z0 + 1.25 * pow(t, 0.62) + 0.07 * sin(u * 23.0))
	h_sheet(river, 18, 30, func(u: float, w: float) -> Color:
		var streak := h_noise(u * 19.0, w * (5.0 if w < 0.55 else 2.0))
		if w < 0.52:
			return h_mix("teal", "turquoise", streak, 1.05).lerp(col("ice", 0.5), smoothstep(0.68, 0.9, streak) * 0.7)
		var t := (w - 0.52) / 0.48
		return h_mix("turquoise", "snow", smoothstep(0.25, 0.7, streak) * smoothstep(0.0, 0.2, t) + 0.15, 1.05).lerp(col("glassblack", 0.5), smoothstep(0.55, 1.0, t))
		, 1.0, STONE, false, true)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the cliff it comes from, in beds, its arms coming round
		var a := u * 2.0 - 1.0
		var high := (6.4 - 3.3 * a * a) * (0.82 + 0.36 * h_noise(u * 11.0, 2.0))
		var x := a * 9.6
		var z := -16.4 + 5.4 * a * a
		if w > 0.80:
			return on(x * (1.0 + 0.6 * (w - 0.8)), z - 13.0 * (w - 0.8) * (1.0 - 0.5 * a * a), high * (1.0 - pow((w - 0.8) / 0.2, 2.0)) - 0.1)
		var y := high * w / 0.8
		var bed := h_noise(y * 1.7 + 4.0, u * 3.0) - 0.4
		return on(x, z + 0.95 * bed + 0.8 * (h_noise(u * 17.0, floorf(y * 1.1)) - 0.5) - 0.18 * y, y - 0.1)
		, 40, 20, func(u: float, w: float) -> Color:
			var q := h_noise(u * 40.0, w * 4.0)
			return h_mix("lichen" if h_noise(w * 15.0, u * 2.0) > 0.5 else "stone", "moss" if w > 0.72 or q > 0.68 else "dark", (0.85 if w > 0.76 else 0.6 * smoothstep(0.4, 0.8, q)), lerpf(0.75, 1.0, w)))
	for x: float in [-7.4, -4.0, 0.0, 4.0, 7.4]:
		_solid(on(x, -17.4 + 5.4 * x * x / 92.0, 1.6), Vector3(4.2, 4.2, 2.6))
	mass(base + Vector3(0.75, 2.5, -10.55), Vector3(1.8, 0.95, 0.7), "char", 0.15, 0.6, 0.0, 0.5, STONE)
	for i in 5:
		var a := -0.8 + 0.4 * float(i)
		var q := on(a * 9.6, -17.3 + 5.4 * a * a, 5.6 - 3.0 * a * a)
		bough(q - Vector3(0, 0.8, 0), q + Vector3(0.3, 2.2, 0.2), 0.20, 0.09, "bark", 6, 0.0, 3)
		crown(q + Vector3(0.3, 2.4, 0.2), Vector3(1.9, 1.1, 1.5), "leaf", 5.0, 0.5, 0.25, 0.55, 0.5, 0.95)
	var bow := ["red", "orange", H_GOLD, "jade", "skyblue", "violet"]          # the bow, in drops
	for k in 6:
		for i in 70:
			var a := PI * (0.06 + 0.88 * (float(i) + r()) / 70.0)
			var d := 2.62 - 0.105 * float(k)
			gem(base + Vector3(cos(a) * d, 0.62 + sin(a) * d * 0.98, -0.55 + rr(-0.05, 0.05)), 0.026, 0.034, bow[k], true)
	for i in 70:                                                               # spray
		var a := rr(0.0, TAU)
		gem(base + Vector3(cos(a) * rr(0.0, 1.9), rr(0.3, 2.9), -1.4 + sin(a) * rr(0.0, 0.8)), 0.018, 0.026, "snow", false)
	for i in 40:                                                               # ferns hung round it
		var a := TAU * (float(i) + r()) / 40.0
		if -sin(a) > 0.66 or sin(a) > 0.86:
			continue
		var h: float = lip.call(a)
		var q := base + _ring_pt(a, RAD + rr(0.05, 0.7)) + Vector3(0, h - 0.10, 0)
		_fern(q, rr(0.55, 1.05))
		for k in 3:
			leaf(base + _ring_pt(a + 0.05 * float(k), RAD - 0.02) + Vector3(0, h - 0.25, 0), -_ring_pt(a, 0.35) + Vector3(rr(-0.2, 0.2), -1, 0), rr(0.5, 1.0), 0.17, -_ring_pt(a, 1.0), col("fern", r(), 0.8), col("fern", r(), 1.2), 0.6)
	for k in 10:                                                               # nobody walks into it by mistake
		var a := TAU * float(k) / 10.0
		if sin(a) < 0.85:
			_solid(base + _ring_pt(a, RAD + 0.5) + Vector3(0, 0.6, 0), Vector3(0.7, 1.8, 1.9), -a)
	_solid(base + Vector3(0, 0.3, 2.95), Vector3(2.2, 0.8, 0.5))
	_put(on(2.35, -1.55), -0.25, func() -> void:                                # the post that says so
		box(Vector3(0, 0.95, 0), Vector3(0.30, 2.1, 0.24), "wood", 0.0, 0.03)
		lathe(Vector3(0.03, 1.98, 0), PackedVector2Array([Vector2(0.21, 0), Vector2(0.24, 0.10), Vector2(0.12, 0.26), Vector2(0, 0.40)]), "plank", 6, WOOD)
		box(Vector3(0, 1.45, 0.10), Vector3(0.92, 0.72, 0.07), "plank", 0.0, 0.03, 0.0, 1.05)
		gem(Vector3(-0.02, 1.67, 0.16), 0.075, 0.08, "bone", false)
		for q: Array in [[-0.02, 1.60, -0.02, 1.36], [-0.02, 1.54, -0.24, 1.70], [-0.02, 1.54, 0.20, 1.70], [-0.02, 1.36, -0.17, 1.21], [-0.02, 1.36, 0.14, 1.21]]:
			bough(Vector3(float(q[0]), float(q[1]), 0.15), Vector3(float(q[2]), float(q[3]), 0.15), 0.026, 0.024, "bone", 4, 0.0, 1)
		for k in 3:
			for e: float in [-1.0, 1.0]:
				bough(Vector3(0.09 * e, 1.0 - 0.17 * float(k), 0.14), Vector3(0, 0.90 - 0.17 * float(k), 0.14), 0.024, 0.024, "red", 4, 0.0, 1))
	_solid(on(2.35, -1.55, 1.0), Vector3(0.45, 2.1, 0.45))
	_put(on(-2.7, -1.35, 0.33), 0.6, func() -> void:                            # and the barrel the dye was in
		for k in 13:
			if k == 3 or k == 4:
				continue
			var a := TAU * float(k) / 13.0
			var u := Vector3(0, cos(a), sin(a))
			limb(PackedVector3Array([Vector3(-0.42, 0, 0) + u * 0.27, u * 0.34, Vector3(0.42, 0, 0) + u * 0.27]), PackedFloat32Array([0.075, 0.085, 0.075]), "red" if posmod(k, 3) != 0 else "wood", 4)
		for x: float in [-0.30, 0.30]:
			for k in 13:
				var a := TAU * float(k) / 13.0
				var a2 := TAU * float(k + 1) / 13.0
				bough(Vector3(x, cos(a) * 0.37, sin(a) * 0.37), Vector3(x, cos(a2) * 0.37, sin(a2) * 0.37), 0.022, 0.022, H_IRON, 4, 0.0, 1))


# ------------------------------------------------------------------ lakeland

## The man who was to die by water: his boat, keel up, with a door in it, and his washing out.
func _upside_down_boat() -> void:
	const CZ := -3.6
	var o := on(0, CZ, 0.36)
	for i in 22:                                                               # the footing under the rim
		var t := float(i) / 22.0
		var a := TAU * t
		var x := signf(cos(a)) * pow(absf(cos(a)), 0.75) * 3.2
		var z := sin(a) * 1.32
		if z > 1.2 and absf(x) < 0.6:
			continue
		_stone(on(x, CZ + z, 0.15), Vector3(0.36, 0.25, 0.26), 0.5, false)
	h_hull(o, 7.4, 1.55, 2.15, -1.0, "tar", 8, 0.02, 1.7)
	bough(o + Vector3(-3.35, 1.55, 0), o + Vector3(3.35, 1.62, 0), 0.07, 0.07, "tar", 4, 0.0, 1)
	for e: float in [-1.0, 1.0]:                                               # stem and stern posts
		limb(PackedVector3Array([o + Vector3(3.20 * e, 1.50, 0), o + Vector3(3.62 * e, 0.8, 0), o + Vector3(3.74 * e, -0.25, 0)]), PackedFloat32Array([0.10, 0.11, 0.09]), "plank", 5)
	_solid(o + Vector3(0, 0.6, 0), Vector3(6.6, 2.0, 2.6))
	_put(o + Vector3(0.15, -0.30, 1.62), 0.0, func() -> void:                   # the door, in a porch cut through the strakes
		var pts := PackedVector3Array()
		for k in 9:
			var a := PI * float(k) / 8.0
			pts.append(Vector3(cos(a) * 0.52, 1.28 + sin(a) * 0.52, 0))
		for k in 8:
			var a := pts[k]
			var b := pts[k + 1]
			quad(a, b, Vector3(b.x, 0.9, 0), Vector3(a.x, 0.9, 0), Vector3(0, 0, 1), col("skyblue" if posmod(k, 2) == 0 else "blue", r(), 0.95), WOOD)
			var a1 := a * 1.0 + (a - Vector3(0, 1.28, 0)).normalized() * 0.16
			var b1 := b * 1.0 + (b - Vector3(0, 1.28, 0)).normalized() * 0.16
			var f := Vector3(0, 0, 0.16)
			var cc := col("wood", r(), 1.1)
			quad(a + f, b + f, b1 + f, a1 + f, Vector3(0, 0, 1), cc, WOOD)
			quad(a1 + f, b1 + f, b1 - Vector3(0, 0, 1.0), a1 - Vector3(0, 0, 1.0), (a1 - Vector3(0, 1.28, 0)).normalized(), col("plank", r(), 0.9), WOOD, false, true)
			quad(a + f, b + f, b, a, -(a - Vector3(0, 1.28, 0)).normalized(), col("plank", r(), 0.7), WOOD, false, true)
		for k in 5:
			box(Vector3(-0.42 + 0.21 * float(k), 0.64, -0.01), Vector3(0.205, 1.30, 0.05), "skyblue" if posmod(k, 2) == 0 else "blue", 0.0, 0.0, 0.0, 0.95)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.60 * s, 0.64, -0.36), Vector3(0.16, 1.30, 1.02), "wood", 0.0, 0.0, 0.0, 1.05)
		for y: float in [0.35, 1.15]:
			box(Vector3(-0.12, y, 0.03), Vector3(0.68, 0.06, 0.02), H_IRON)
		gem(Vector3(0.34, 0.80, 0.05), 0.045, 0.045, H_BRASS, false)
		_block(Vector3(0, 0.0, 0.35), Vector3(1.35, 0.16, 0.7), 0.0, "stone", 0.1)
		h_ribbon(PackedVector3Array([Vector3(-0.16, 1.66, 0.18), Vector3(0.0, 1.52, 0.18), Vector3(0.16, 1.66, 0.18)]), 0.05, H_IRON, false, Vector3(0, 0, 1)))
	_put(o + Vector3(-1.75, 0.62, 1.40), 0.0, func() -> void:                   # a porthole, lamplit
		lathe_z(Vector3.ZERO, PackedVector2Array([Vector2(0.30, -0.25), Vector2(0.30, 0.06), Vector2(0.21, 0.08), Vector2(0.20, 0.03)]), H_BRASS, 12)
		for k in 12:
			var a := TAU * float(k) / 12.0
			var a2 := TAU * float(k + 1) / 12.0
			tri(Vector3(0, 0, 0.03), Vector3(cos(a), sin(a), 0) * 0.21 + Vector3(0, 0, 0.03), Vector3(cos(a2), sin(a2), 0) * 0.21 + Vector3(0, 0, 0.03), Vector3(0, 0, 1), col("flame", 0.5, 0.95), col("amber", 0.5, 0.9), col("amber", 0.5, 0.9), Vector3.ZERO, STONE, Vector2.ZERO, false, true)
		box(Vector3(0, 0, 0.05), Vector3(0.42, 0.03, 0.03), H_BRASS)
		box(Vector3(0, 0, 0.05), Vector3(0.03, 0.42, 0.03), H_BRASS))
	limb(PackedVector3Array([o + Vector3(1.75, 1.45, 0.1), o + Vector3(1.75, 2.35, 0.1), o + Vector3(2.02, 2.62, 0.12), o + Vector3(1.98, 3.30, 0.1)]), PackedFloat32Array([0.15, 0.14, 0.14, 0.135]), H_IRON, 8)       # the crooked chimney
	lathe(o + Vector3(1.75, 1.72, 0.1), PackedVector2Array([Vector2(0.30, -0.05), Vector2(0.24, 0.04), Vector2(0.15, 0.09)]), "rust", 9)
	lathe(o + Vector3(1.98, 3.42, 0.1), PackedVector2Array([Vector2(0.27, 0), Vector2(0.05, 0.16), Vector2(0, 0.17)]), H_IRON, 8)
	for k in 3:
		bough(o + Vector3(1.98, 3.26, 0.1) + _ring_pt(TAU * float(k) / 3.0, 0.12), o + Vector3(1.98, 3.44, 0.1) + _ring_pt(TAU * float(k) / 3.0, 0.14), 0.012, 0.012, H_IRON, 3, 0.0, 1)
	var c0 := on(1.35, CZ + 2.05)                                               # geraniums in the bailer, on a crate
	box(c0 + Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 0.46), "plank", 0.15)
	_put(c0 + Vector3(0, 0.44, 0), 0.4, func() -> void:
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0), Vector2(0.22, 0.20), Vector2(0.20, 0.20), Vector2(0.0, 0.17)]), "wood", 9, WOOD)
		bough(Vector3(0.2, 0.14, 0), Vector3(0.52, 0.30, 0), 0.028, 0.022, "wood", 5, 0.0, 1)
		crown(Vector3(0, 0.34, 0), Vector3(0.26, 0.16, 0.26), "leaf", 60.0, 0.11, 0.0, 0.9, 0.2)
		for k in 13:
			var q := Vector3(rr(-0.24, 0.24), rr(0.42, 0.60), rr(-0.22, 0.24))
			for j in 6:
				leaf(q, Vector3(rr(-1, 1), rr(-0.1, 1), rr(-1, 1)), 0.085, 0.075, Vector3.UP, col("poppy", r()), col("red", r(), 1.3), 0.2))
	var b0 := on(-1.0, CZ + 2.05)                                               # what he drinks
	lathe(b0, PackedVector2Array([Vector2(0.24, 0), Vector2(0.30, 0.22), Vector2(0.30, 0.42), Vector2(0.25, 0.64), Vector2(0.0, 0.64)]), "wood", 11, WOOD)
	for y: float in [0.12, 0.50]:
		lathe(b0, PackedVector2Array([Vector2(0.285, y - 0.03), Vector2(0.300, y + 0.03)]), H_IRON, 11)
	lathe(b0 + Vector3(0.05, 0.64, 0.05), PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.16), Vector2(0.06, 0.16), Vector2(0, 0.13)]), H_SILVER, 8)
	mass(b0 + Vector3(0.05, 0.81, 0.05), Vector3(0.075, 0.045, 0.075), "white", 0.2)
	_tree(on(-10.2, -5.6), "willow", 1.0)
	_solid(on(-10.2, -5.6, 1.5), Vector3(1.0, 3.0, 1.0))
	var h0 := o + Vector3(-3.35, 1.62, 0.0)
	var h1 := on(-9.7, -5.2, 2.7)
	var line := rope(h0, h1, 0.30, 0.015, "rope", 14)
	for q: Array in [[0.16, 0.95, 0.62, "linen", 0], [0.36, 0.62, 0.78, "red", 1], [0.53, 0.34, 0.36, "ochre", 0], [0.60, 0.13, 0.42, "blue", 2], [0.645, 0.13, 0.42, "blue", 2], [0.78, 1.05, 0.85, "cream", 0]]:
		var m := along(line, float(q[0]))
		var d := (h1 - h0).normalized() * float(q[1]) * 0.5
		var low := Vector3(0.05, -float(q[2]), 0.12)
		cloth(m - d, m + d, m + d * 1.04 + low, m - d * 0.98 + low, String(q[3]), 0.09, 5, 0.7)
		if int(q[4]) == 1:                                                      # a shirt has arms
			cloth(m - d, m - d * 0.6, m - d * 1.5 + low * 0.75, m - d * 1.9 + low * 0.55, "red", 0.03, 2, 0.8)
			cloth(m + d * 0.6, m + d, m + d * 1.9 + low * 0.55, m + d * 1.5 + low * 0.75, "red", 0.03, 2, 0.8)
		if int(q[4]) == 2:
			leaf(m + low, Vector3(0.7, -0.35, 0.3), 0.22, 0.12, Vector3(0, 0.4, 1), col("blue", r()), col("blue", r(), 1.1), 0.9)
	var y := h_tarn(0.5, -14.0, 13.5, 6.4, "grass", 0.05, 1.8, 0.14)
	for q: Array in [[-9.0, -9.2, 1.7], [-4.8, -8.4, 1.3], [5.0, -8.3, 1.4], [9.8, -9.8, 1.7], [12.8, -14.0, 1.5], [-12.2, -15.0, 1.4]]:
		h_rushes(float(q[0]), gy(float(q[0]), float(q[1])), float(q[1]), float(q[2]), 46, 1.8)
	for i in 9:
		h_pad(Vector3(rr(-9.0, 9.0), y + 0.012, rr(-17.5, -10.0)), rr(0.2, 0.36))
	for k in 2:                                                                # the oars, that he has no use for
		var x := 2.7 + 0.35 * float(k)
		bough(on(x, CZ + 1.62), o + Vector3(x - 0.75, 1.40, 0.95), 0.030, 0.030, "wood", 5, 0.0, 1)
		leaf(on(x + 0.03, CZ + 1.66, -0.02), (o + Vector3(x - 0.75, 1.4, 0.95)) - on(x, CZ + 1.62), 0.62, 0.20, Vector3(0, 0.2, 1), col("wood", 0.4), col("wood", 0.8, 1.1), 0.0)
	tufts(0, -3.0, 8.0, 4.0, 60, "grass", 0.40, "", 2.4)


## Vessels lying on their side: as `lathe`, but turned round the z axis (portholes, bells on a wall, drum ends).
func lathe_z(o: Vector3, prof: PackedVector2Array, role: String, sides := 12, kind := STONE, lit := false, tone := 1.0) -> void:
	for i in prof.size() - 1:
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			var p0 := prof[i]
			var p1 := prof[i + 1]
			var am := (a0 + a1) * 0.5
			var nm := Vector3(cos(am) * (p1.y - p0.y), sin(am) * (p1.y - p0.y), p0.x - p1.x)
			nm = nm.normalized() if nm.length() > 1e-6 else Vector3.BACK
			quad(o + Vector3(cos(a0) * p0.x, sin(a0) * p0.x, p0.y), o + Vector3(cos(a1) * p0.x, sin(a1) * p0.x, p0.y), o + Vector3(cos(a1) * p1.x, sin(a1) * p1.x, p1.y), o + Vector3(cos(a0) * p1.x, sin(a0) * p1.x, p1.y),
				nm, col(role, r(), tone), kind, lit, true)


## A grey heron on one leg, its neck drawn down into its collar.
func h_heron(o: Vector3, h: float, yaw: float) -> void:
	_put(o, yaw, func() -> void:
		var e := 1.0 if r() < 0.5 else -1.0
		limb(PackedVector3Array([Vector3(0, -0.03, 0) * h, Vector3(0.01, 0.20, -0.02) * h, Vector3(0, 0.42, 0.01) * h]), PackedFloat32Array([0.016 * h, 0.018 * h, 0.022 * h]), "ochre", 4)
		limb(PackedVector3Array([Vector3(0.05 * e, 0.44, 0) * h, Vector3(0.06 * e, 0.31, 0.10) * h, Vector3(0.02 * e, 0.36, 0.02) * h]), PackedFloat32Array([0.022 * h, 0.015 * h, 0.010 * h]), "ochre", 4)
		limb(PackedVector3Array([Vector3(0, 0.38, -0.34) * h, Vector3(0, 0.47, -0.14) * h, Vector3(0, 0.56, 0.05) * h, Vector3(0, 0.63, 0.13) * h]), PackedFloat32Array([0.012 * h, 0.095 * h, 0.115 * h, 0.05 * h]), "feather", 7)
		for s: float in [-1.0, 1.0]:                                           # the folded wing, dark at its edge
			leaf(Vector3(0.085 * s, 0.60, 0.06) * h, Vector3(0.05 * s, -0.42, -1.0), 0.46 * h, 0.19 * h, Vector3(s, 0.35, 0), col("feather", r(), 1.05), col(H_IRON, r(), 1.0), 0.0)
		limb(PackedVector3Array([Vector3(0, 0.60, 0.10) * h, Vector3(0, 0.70, 0.19) * h, Vector3(0, 0.79, 0.12) * h, Vector3(0, 0.87, 0.10) * h, Vector3(0, 0.93, 0.14) * h]), PackedFloat32Array([0.062 * h, 0.045 * h, 0.034 * h, 0.030 * h, 0.038 * h]), "featherwhite", 6)
		for k in 4:
			leaf(Vector3(rr(-0.02, 0.02), 0.68, 0.19) * h, Vector3(rr(-0.2, 0.2), -1, 0.15), 0.20 * h, 0.03 * h, Vector3(0, 0.2, 1), col("featherwhite", r()), col("feather", r(), 1.1), 0.2)
		limb(PackedVector3Array([Vector3(0, 0.945, 0.10) * h, Vector3(0, 0.94, 0.19) * h, Vector3(0, 0.90, 0.42) * h]), PackedFloat32Array([0.036 * h, 0.028 * h, 0.004 * h]), "beak", 5)
		leaf(Vector3(0, 0.965, 0.16) * h, Vector3(0, 0.10, -1), 0.30 * h, 0.05 * h, Vector3.UP, col("char", r()), col("char", r()), 0.2)
		for s: float in [-1.0, 1.0]:
			gem(Vector3(0.032 * s, 0.948, 0.15) * h, 0.010 * h, 0.012 * h, "yolk", false))


## The court: three bare trees on an islet, thirty herons in them on one leg, all of them looking at whoever has come.
func _heron_court() -> void:
	const CZ := -11.0
	var y := h_tarn(0, CZ, 13.2, 10.6, "grass", 0.05, 1.6, 0.13)
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := lerpf(7.6, 0.0, w) * (1.0 + 0.05 * sin(a * 5.0) + 0.05 * sin(a * 2.0))
		return Vector3(cos(a) * d, y - 0.10 + 1.15 * (1.0 - pow(1.0 - w, 2.2)) + 0.12 * h_noise(cos(a) * d + 30.0, sin(a) * d + 30.0) * smoothstep(0.0, 0.2, w), CZ + sin(a) * d * 0.82)
		, 34, 8, func(u: float, w: float) -> Color: return h_mix("mud" if w < 0.12 else "grass", "chalk" if h_noise(cos(TAU * u) * 8.0 * (1.0 - w) + 40.0, sin(TAU * u) * 8.0 * (1.0 - w) + 40.0) > 0.70 else "drygrass", 0.38, lerpf(0.72, 0.95, h_noise(u * 34.0, w * 8.0))), -1.0)
	var perch: Array[Vector3] = []
	var top_y := y + 1.0
	for t in 3:
		var o: Vector3 = [Vector3(-3.7, top_y - 0.45, CZ + 0.9), Vector3(0.5, top_y - 0.05, CZ - 1.4), Vector3(4.1, top_y - 0.45, CZ + 0.4)][t]
		var h: float = [6.2, 8.4, 6.9][t]
		var lean_v: Vector3 = [Vector3(-0.9, 0, 0.2), Vector3(0.3, 0, 0), Vector3(1.0, 0, 0.1)][t]
		var pts := PackedVector3Array([o - Vector3(0, 0.5, 0), o + lean_v * 0.1 + Vector3(0.1, h * 0.25, 0), o + lean_v * 0.45 + Vector3(-0.15, h * 0.55, 0.1), o + lean_v * 0.8 + Vector3(0.1, h * 0.8, 0), o + lean_v + Vector3(0, h, 0)])
		limb(pts, PackedFloat32Array([0.55, 0.34, 0.27, 0.18, 0.07]), "dead", 8, 0.25)
		_solid(o + Vector3(0, 1.5, 0), Vector3(0.9, 3.0, 0.9))
		perch.append(pts[4] + Vector3(0, 0.04, 0))
		for k in 5:                                                            # what thirty birds leave on a tree
			var a := rr(0.1, PI - 0.1)
			var rib := PackedVector3Array()
			var from := rr(0.45, 0.95)
			for j in 5:
				var tt := from - rr(0.25, 0.45) * float(j) / 4.0
				rib.append(along(pts, tt) + _ring_pt(a, lerpf(0.50, 0.16, tt)))
			h_ribbon(rib, 0.09, "chalk", false, _ring_pt(a, 1.0), 0.3, 1.05)
		for k in 7:
			var a := 0.35 + 2.55 * float(k) + float(t)
			var tt := lerpf(0.42, 0.88, float(k) / 6.0)
			var f := along(pts, tt)
			var l := lerpf(3.0, 1.6, float(k) / 6.0) * rr(0.9, 1.1)
			var u := Vector3(cos(a), 0, sin(a) * 0.65).normalized()
			var elbow := f + u * l * 0.5 + Vector3(0, 0.85, 0)
			var tip := f + u * l + Vector3(0, 1.0 + rr(-0.1, 0.35), 0)
			limb(PackedVector3Array([f, elbow, tip]), PackedFloat32Array([0.15, 0.10, 0.055]), "dead", 5, 0.2)
			h_ribbon(PackedVector3Array([f + Vector3(0, 0.13, 0), elbow + Vector3(0, 0.105, 0), tip + Vector3(0, 0.06, 0)]), 0.09, "chalk", false, Vector3.UP, 0.8)
			for j in 2:
				bough(elbow.lerp(tip, 0.4), elbow.lerp(tip, 0.4) + u.rotated(Vector3.UP, 0.7 - 1.4 * float(j)) * rr(0.5, 0.9) + Vector3(0, rr(0.2, 0.6), 0), 0.045, 0.012, "dead", 4, 0.0, 2)
			perch.append(tip + Vector3(0, 0.05, 0))
			if k < 1 or k == 3:
				perch.append(elbow + Vector3(0, 0.09, 0))
		for q: float in [0.60, 0.86]:                                           # nests like badly stacked firewood
			var c0 := along(pts, q) + Vector3(rr(-0.2, 0.2), 0.1, 0.12)
			for k in 34:
				var a := rr(0.0, TAU)
				var d := rr(0.30, 0.58)
				var at_p := c0 + _ring_pt(a, d) + Vector3(0, rr(-0.12, 0.20) + d * 0.25, 0)
				var dir := (_ring_pt(a + PI * 0.5, 1.0) + Vector3(rr(-0.4, 0.4), rr(-0.25, 0.25), rr(-0.4, 0.4))) * rr(0.25, 0.45)
				bough(at_p - dir, at_p + dir, 0.018, 0.014, "bark" if posmod(k, 2) == 0 else "dead", 3, 0.0, 1)
			mass(c0 + Vector3(0, 0.02, 0), Vector3(0.45, 0.16, 0.45), "bark", 0.3, 0.7, 0.0, 0.7, LEAF)
	for q: Array in [[-1.6, 3.4], [2.0, 3.0], [-5.6, 2.2], [5.9, 1.6], [0.4, 1.4]]:
		var d := Vector2(float(q[0]) / 7.6, float(q[1]) / 6.2).length()
		perch.append(Vector3(float(q[0]), y - 0.06 + 1.15 * (1.0 - pow(d, 2.2)), CZ + float(q[1])))
	for i in 30:                                                               # the bench: thirty, and all turned the one way
		h_heron(perch[posmod(i, perch.size())], rr(1.12, 1.30), 0.42 + rr(-0.10, 0.10))
	var f0 := Vector3(0.1, 0, -0.75)                                            # the plaintiff's plank
	var f1 := Vector3(-0.3, y + 0.30, CZ + 5.6)
	f0.y = maxf(gy(0.1, -0.75), y + 0.08) + 0.14
	for s: float in [-0.17, 0.17]:
		bough(f0 + Vector3(s, 0, 0), f1 + Vector3(s, 0, 0), 0.05, 0.05, "plank", 4, 0.02, 3)
	for k in 13:
		var q := f0.lerp(f1, (float(k) + 0.5) / 13.0) + Vector3(0, 0.12, 0)
		box(q, Vector3(0.62, 0.045, 0.33), "wood" if posmod(k, 3) != 0 else "dead", rr(-0.05, 0.05), rr(-0.03, 0.03))
	for i in 30:
		var a := rr(0.0, TAU)
		var q := Vector3(cos(a) * rr(8.6, 12.2), y + 0.012, CZ + sin(a) * rr(6.9, 9.6))
		if absf(q.x) < 0.9 and q.z > CZ:
			continue
		h_pad(q, rr(0.28, 0.52))
		if posmod(i, 3) == 0:
			for k in 9:
				var b := TAU * float(k) / 9.0
				leaf(q + Vector3(0, 0.02, 0), Vector3(cos(b), 0.9, sin(b)), 0.24, 0.09, Vector3.UP, col("white", 0.1), col("blossom", 0.5, 1.05), 0.0)
	for q: Array in [[-11.6, -6.0, 1.4], [11.8, -6.4, 1.4], [-6.6, -16.6, 1.2], [7.6, -17.4, 1.3]]:
		h_rushes(float(q[0]), y, float(q[1]), float(q[2]), 46, 1.9)


# ------------------------------------------------------------------ mangrove

## One great mangrove on its toes: arched roots to the water, a short bole, a broad crown full of lights.
func h_mangrove(o: Vector3, h: float, reach: float, n_crowns: int) -> void:
	var neck := o + Vector3(0, h * 0.36, 0)
	for i in 15:
		var a := TAU * (float(i) + rr(-0.35, 0.35)) / 15.0
		var d := reach * rr(0.55, 1.0)
		var u := _ring_pt(a, 1.0)
		var from := neck + Vector3(0, rr(-0.9, 0.5), 0) + u * 0.22
		var fork := from.lerp(o + u * d, 0.62) + Vector3(0, h * 0.13, 0)
		limb(PackedVector3Array([from, from + u * d * 0.36 + Vector3(0, 0.10, 0), fork, o + u * d * 0.95 + Vector3(0, h * 0.07, 0), o + u * d - Vector3(0, 0.35, 0)]), PackedFloat32Array([0.20, 0.16, 0.13, 0.10, 0.08]), "bark", 6, 0.2, 0.25)
		if posmod(i, 2) == 0:
			var u2 := u.rotated(Vector3.UP, 0.45)
			limb(PackedVector3Array([fork, fork + u2 * d * 0.25 - Vector3(0, h * 0.05, 0), o + u2 * d * 1.12 - Vector3(0, 0.35, 0)]), PackedFloat32Array([0.10, 0.08, 0.06]), "bark", 5, 0.2, 0.2)
	limb(PackedVector3Array([neck - Vector3(0, 0.9, 0), neck + Vector3(0.1, 0.5, 0), neck + Vector3(0.25, h * 0.20, 0.1)]), PackedFloat32Array([0.42, 0.52, 0.42]), "bark", 9, 0.25, 0.3)
	_solid(o + Vector3(0, 1.2, 0), Vector3(reach * 1.1, 2.6, reach * 1.1))
	for i in n_crowns:
		var a := 2.4 * float(i) + o.x
		var d := 0.0 if i == 0 else (reach * (0.55 if i < 4 else 1.02))
		var tip := neck + _ring_pt(a, d) + Vector3(0.2, h * (0.56 if i == 0 else (0.48 if i < 4 else 0.31)) + rr(-0.3, 0.3), 0)
		bough(neck + Vector3(0.22, h * 0.17, 0.1), tip, 0.24, 0.08, "bark", 5, 0.05, 3)
		var rad := Vector3(1.75, 1.05, 1.65) * rr(0.9, 1.12)
		crown(tip, rad, "jungle" if posmod(i, 3) != 1 else "leaf", 4.6, 0.46, 0.0, 0.6, 0.45, 0.92)
		for k in 34:
			var u := Vector3(rr(-1, 1), rr(-0.8, 1), rr(-1, 1)).normalized()
			light(tip + u * rad * rr(0.98, 1.10), rr(0.028, 0.050), "firefly")


func _lamp_trees() -> void:
	var y := h_tarn(0, -11.4, 14.6, 9.9, "mud", 0.05, 1.8, 0.10)
	h_mangrove(Vector3(-6.6, y, -10.4), 7.6, 3.5, 8)
	h_mangrove(Vector3(1.2, y, -13.6), 9.6, 4.1, 9)
	h_mangrove(Vector3(7.9, y, -9.4), 7.0, 3.2, 7)
	for i in 46:                                                               # doubled in the channel
		var c0: Vector2 = [Vector2(-6.0, -6.2), Vector2(1.0, -7.0), Vector2(7.6, -5.4)][posmod(i, 3)]
		var q := Vector3(c0.x + rr(-2.7, 2.7), y + 0.012, c0.y + rr(-1.4, 1.6))
		h_ribbon(PackedVector3Array([q - Vector3(rr(0.03, 0.11), 0, 0), q + Vector3(rr(0.03, 0.11), 0, 0)]), 0.045, "firefly", true, Vector3.UP, 1.0, 0.75)
	for i in 60:                                                               # breathing roots standing out of the mud
		var a := rr(0.0, TAU)
		var q := Vector3(cos(a) * rr(9.0, 15.0), 0, -11.4 + sin(a) * rr(6.5, 10.4))
		if absf(q.x) < 1.2 and q.z > -3.5:
			continue
		q.y = maxf(gy(q.x, q.z), y - 0.05)
		bough(q - Vector3(0, 0.1, 0), q + Vector3(rr(-0.05, 0.05), rr(0.18, 0.55), 0), 0.035, 0.012, "bark", 4, 0.0, 1)
	var p0 := on(1.75, -1.2)                                                    # the pole, worn by those who waited
	limb(PackedVector3Array([p0 - Vector3(0, 0.4, 0), p0 + Vector3(0.05, 1.05, -0.05), p0 + Vector3(0.12, 1.35, -0.10), p0 + Vector3(0.30, 3.3, -0.25)]), PackedFloat32Array([0.075, 0.055, 0.048, 0.060]), "wood", 8, 0.05)
	limb(PackedVector3Array([p0 + Vector3(0.055, 1.02, -0.05), p0 + Vector3(0.12, 1.38, -0.10)]), PackedFloat32Array([0.058, 0.052]), "cream", 8)
	_solid(p0 + Vector3(0.1, 1.2, 0), Vector3(0.25, 2.4, 0.25))
	_put(Vector3(3.9, y - 0.16, -3.9), 0.35, func() -> void:                     # and a boat, made fast to it
		h_hull(Vector3.ZERO, 3.9, 0.55, 0.55, 1.0, "plank", 4, 0.0, 1.1)
		for x: float in [-0.8, 0.5]:
			box(Vector3(x, 0.40, 0), Vector3(0.24, 0.04, 0.88), "wood"))
	rope(p0 + Vector3(0.06, 0.95, -0.05), Vector3(2.15, y + 0.42, -3.2), 0.22, 0.016)


## The grandmother's house: a doll's gable on four tall legs, a ladder, her pipe, her rice, and a saucer for the crocodile.
func _stilt_shrine() -> void:
	const CZ := -3.3
	var y := h_tarn(0.3, -5.6, 7.0, 4.6, "mud", 0.05, 1.3, 0.10)
	var o := Vector3(0, y, CZ)
	var deck := 3.05
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:                                          # bamboo: its joints show
			var foot := o + Vector3(0.92 * sx, -0.5, 0.74 * sz)
			var head := o + Vector3(0.58 * sx, deck + (1.02 if sz > 0.0 else 0.05), 0.46 * sz)
			for k in 7:
				var a := foot.lerp(head, float(k) / 7.0)
				var b := foot.lerp(head, float(k + 1) / 7.0)
				limb(PackedVector3Array([a, b - (b - a) * 0.06, b]), PackedFloat32Array([0.062, 0.058, 0.074]), "reed" if posmod(k + int(sx), 3) != 0 else "straw", 7)
			_solid(foot + Vector3(-0.1 * sx, 1.3, -0.1 * sz), Vector3(0.2, 2.6, 0.2))
	for sz: float in [-1.0, 1.0]:
		bough(o + Vector3(-0.86, 0.7, 0.70 * sz), o + Vector3(0.66, 2.3, 0.53 * sz), 0.032, 0.03, "straw", 5, 0.0, 1)
		bough(o + Vector3(0.86, 0.7, 0.70 * sz), o + Vector3(-0.66, 2.3, 0.53 * sz), 0.032, 0.03, "straw", 5, 0.0, 1)
	for k in 9:
		box(o + Vector3(-0.72 + 0.18 * float(k), deck, 0.06), Vector3(0.165, 0.05, 1.36), "wood" if posmod(k, 2) == 0 else "plank", 0.0, 0.0, 0.0, 1.05)
	_put(o + Vector3(0, deck + 0.03, -0.05), 0.0, func() -> void:
		box(Vector3(0, 0.42, -0.42), Vector3(1.04, 0.86, 0.05), "teal", 0.0, 0.0, 0.0, 1.35)
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.52 * s, 0.42, -0.10), Vector3(0.05, 0.86, 0.68), "turquoise", 0.0, 0.0, 0.0, 1.0)
			box(Vector3(0.50 * s, 0.42, 0.24), Vector3(0.09, 0.86, 0.09), "red")
			box(Vector3(0.36 * s, 0.70, 0.25), Vector3(0.24, 0.18, 0.03), H_GOLD, 0.0, -0.55 * s)
		box(Vector3(0, 0.83, 0.25), Vector3(1.1, 0.10, 0.06), "red")
		for e: float in [0.27, -0.46]:                                          # gable ends
			tri(Vector3(-0.56, 0.86, e), Vector3(0.56, 0.86, e), Vector3(0, 1.52, e), Vector3(0, 0, 1), col("ochre", 0.2), col("ochre", 0.2), col(H_GOLD, 0.5), Vector3.ZERO, WOOD, Vector2.ZERO, true)
		gem(Vector3(0, 1.10, 0.30), 0.09, 0.10, H_GOLD, false)
		for s: float in [-1.0, 1.0]:                                           # the roof sweeps up at its ends
			h_sheet(func(u: float, w: float) -> Vector3:
				var z := (u * 2.0 - 1.0) * (0.78 + 0.12 * (1.0 - w)) - 0.09
				var end := pow(absf(u * 2.0 - 1.0), 2.5)
				return Vector3(s * 0.86 * w, 1.62 - 0.98 * pow(w, 0.82) + 0.20 * end * (1.0 - 0.4 * w) + 0.02 * sin(w * 26.0), z)
				, 14, 8, func(u: float, w: float) -> Color: return h_mix("thatch", "bark", 0.35 * h_noise(u * 14.0, w * 9.0) + 0.25 * w, lerpf(1.05, 0.82, absf(sin(w * 13.0)))), -s, WOOD, false, true)
			for k in 24:
				var u := float(k) / 23.0
				var end := pow(absf(u * 2.0 - 1.0), 2.5)
				leaf(Vector3(s * 0.82, 0.68 + 0.12 * end, (u * 2.0 - 1.0) * 0.78 - 0.09), Vector3(s * 0.45, -1, 0), rr(0.12, 0.2), 0.05, Vector3(s, 0.4, 0), col("thatch", r(), 0.8), col("thatch", r(), 1.1), 0.3)
		for e: float in [-1.0, 1.0]:                                           # crossed finials
			for s: float in [-1.0, 1.0]:
				bough(Vector3(-0.12 * s, 1.58, 0.80 * e - 0.09), Vector3(0.22 * s, 2.12, 0.92 * e - 0.09), 0.03, 0.018, "red", 5, 0.05, 2)
		mass(Vector3(-0.10, 0.17, -0.16), Vector3(0.20, 0.17, 0.17), "clay", 0.08, 1.0, 0.0, 1.0, STONE)                      # she herself, in clay
		limb(PackedVector3Array([Vector3(-0.10, 0.10, -0.16), Vector3(-0.10, 0.36, -0.17), Vector3(-0.10, 0.44, -0.16)]), PackedFloat32Array([0.17, 0.11, 0.06]), "clay", 8)
		mass(Vector3(-0.10, 0.53, -0.14), Vector3(0.095, 0.105, 0.095), "clay", 0.06, 1.12, 0.0, 1.0, STONE)
		mass(Vector3(-0.10, 0.62, -0.19), Vector3(0.06, 0.05, 0.06), "clay", 0.1, 0.8, 0.0, 1.0, STONE)
		for e: float in [-0.036, 0.036]:
			gem(Vector3(-0.10 + e, 0.545, -0.052), 0.012, 0.010, "char", false)
		bough(Vector3(-0.08, 0.49, -0.05), Vector3(0.03, 0.45, 0.14), 0.011, 0.011, "bark", 4, 0.0, 1)
		lathe(Vector3(0.03, 0.44, 0.15), PackedVector2Array([Vector2(0.022, 0), Vector2(0.036, 0.05), Vector2(0.026, 0.05), Vector2(0, 0.03)]), "bark", 7)
		light(Vector3(0.03, 0.485, 0.15), 0.015, "ember")
		lathe(Vector3(0.24, 0.0, 0.08), PackedVector2Array([Vector2(0.05, 0), Vector2(0.12, 0.05), Vector2(0.135, 0.12), Vector2(0.115, 0.12), Vector2(0, 0.10)]), "bark", 10)      # rice in its shell
		mass(Vector3(0.24, 0.115, 0.08), Vector3(0.108, 0.06, 0.108), "white", 0.15, 1.05)
		for k in 1:
			var ps := PackedVector3Array()
			for j in 6:
				ps.append(Vector3(0.20 + 0.04 * float(k) + 0.03 * sin(float(j) * 1.3 + float(k) * 2.0), 0.19 + 0.085 * float(j), 0.08 + 0.02 * float(k)))
			h_ribbon(ps, 0.018, "white", false, Vector3(0, 0, 1), 0.2)
		light(Vector3(-0.38, 0.14, 0.10), 0.030, "flame")
		limb(PackedVector3Array([Vector3(-0.38, 0.0, 0.10), Vector3(-0.38, 0.09, 0.10)]), PackedFloat32Array([0.028, 0.025]), "cream", 6))
	for k in 11:                                                               # ribbons, new ones over faded ones
		var x := -0.72 + 0.144 * float(k)
		var t := o + Vector3(x, deck - 0.02, 0.76)
		var l := rr(0.45, 1.05)
		cloth(t - Vector3(0.035, 0, 0), t + Vector3(0.035, 0, 0), t + Vector3(0.10, -l, 0.10), t + Vector3(0.03, -l, 0.10), ["red", "rose", "yolk", "linen", "turquoise", "orange"][posmod(k * 5, 6)], 0.05, 1, 1.0, 1.0 if posmod(k, 3) == 0 else 0.85)
	var l0 := on(0.12, -1.0, -0.1)                                              # the thin ladder
	var l1 := o + Vector3(0.05, deck + 0.35, 0.82)
	for s: float in [-0.19, 0.19]:
		bough(l0 + Vector3(s * 1.25, 0, 0), l1 + Vector3(s, 0, 0), 0.032, 0.028, "straw", 5, 0.0, 2)
	for k in 10:
		var q := l0.lerp(l1, (float(k) + 0.8) / 11.0)
		bough(q + Vector3(-0.26, 0, 0), q + Vector3(0.26, rr(-0.02, 0.02), 0), 0.022, 0.022, "reed", 5, 0.0, 1)
	var st := o + Vector3(-1.45, 0.62, 0.55)                                    # the lower step, and the saucer nobody has seen emptied
	for q: Array in [[-0.42, -0.3], [0.42, -0.3], [-0.42, 0.3], [0.42, 0.3]]:
		bough(st + Vector3(float(q[0]), -1.1, float(q[1])), st + Vector3(float(q[0]) * 0.9, 0, float(q[1]) * 0.9), 0.04, 0.04, "straw", 5, 0.0, 1)
	for k in 5:
		box(st + Vector3(-0.40 + 0.20 * float(k), 0.02, 0), Vector3(0.185, 0.045, 0.82), "plank", 0.0, 0.0, 0.0, 1.1)
	lathe(st + Vector3(0, 0.045, 0.02), PackedVector2Array([Vector2(0.13, 0), Vector2(0.33, 0.05), Vector2(0.36, 0.09), Vector2(0.32, 0.075), Vector2(0, 0.03)]), "skyblue", 14)
	mass(st + Vector3(0.02, 0.10, 0.02), Vector3(0.17, 0.05, 0.13), H_SILVER, 0.35, 1.0)
	_put(Vector3(-3.6, y - 0.05, -4.4), 0.95, func() -> void:                    # he is punctual
		limb(PackedVector3Array([Vector3(0, -0.02, -1.5), Vector3(0, 0.02, -0.7), Vector3(0, 0.05, 0.0), Vector3(0, 0.05, 0.42)]), PackedFloat32Array([0.05, 0.17, 0.23, 0.15]), "clothgreen", 7, 0.2)
		limb(PackedVector3Array([Vector3(0, 0.04, 0.35), Vector3(0, 0.03, 0.75), Vector3(0, 0.03, 1.12)]), PackedFloat32Array([0.16, 0.12, 0.09]), "clothgreen", 6, 0.2)
		for k in 11:
			for s: float in [-0.07, 0.07]:
				gem(Vector3(s, 0.18 + 0.07 * sin(PI * float(k) / 11.0), 0.15 - 0.14 * float(k)), 0.035, 0.07, "clothgreen", false)
		for s: float in [-0.085, 0.085]:
			mass(Vector3(s, 0.20, 0.42), Vector3(0.055, 0.06, 0.07), "clothgreen", 0.1, 1.1)
			gem(Vector3(s * 1.25, 0.22, 0.47), 0.026, 0.028, "yolk", false))
	for i in 20:
		var a := rr(0.0, TAU)
		h_pad(Vector3(0.3 + cos(a) * rr(3.0, 6.3), y + 0.012, -5.6 + sin(a) * rr(1.5, 4.2)), rr(0.14, 0.32), "moss")
	for q: Array in [[-5.9, -7.0, 1.0], [6.3, -6.4, 1.1], [3.0, -9.6, 1.0]]:
		h_rushes(float(q[0]), y, float(q[1]), float(q[2]), 34, 1.7)


# ------------------------------------------------------------------ mixed_forest

## A slate in its frame, ghosts of sums on it, moss over a corner.
func h_slate(o: Vector3, w: float, yaw: float, lean: float, sums: int) -> void:
	_put(o, yaw, func() -> void:
		var h := w * 0.72
		box(Vector3.ZERO, Vector3(w, h, 0.03), H_IRON, 0.0, 0.0, lean, 0.62, STONE)
		var b := Basis(Vector3.RIGHT, lean)
		for q: Array in [[0.0, h * 0.5, w + 0.05, 0.05], [0.0, -h * 0.5, w + 0.05, 0.05]]:
			box(b * Vector3(float(q[0]), float(q[1]), 0.0), Vector3(float(q[2]), float(q[3]), 0.05), "wood", 0.0, 0.0, lean, 1.1)
		for s: float in [-0.5, 0.5]:
			box(b * Vector3(s * w, 0, 0), Vector3(0.05, h, 0.05), "wood", 0.0, 0.0, lean, 1.1)
		for k in sums:
			var y := h * (0.30 - 0.60 * float(k) / float(maxi(sums - 1, 1)))
			var x := -w * 0.40
			while x < w * rr(0.12, 0.38):
				var l := w * rr(0.04, 0.10)
				h_ribbon(PackedVector3Array([b * Vector3(x, y - 0.02 * r(), 0.021), b * Vector3(x + l * 0.5, y + w * rr(-0.02, 0.05), 0.021), b * Vector3(x + l, y, 0.021)]), w * 0.020, "chalk", false, b * Vector3(0, 0, 1), 1.0, rr(0.55, 0.9))
				x += l + w * 0.045
		mass(b * Vector3(w * 0.42, -h * 0.42, 0.02), Vector3(w * 0.22, h * 0.22, 0.035), "moss", 0.4, 0.95))


func _stump_school() -> void:
	patch(0, -4.0, 7.4, 6.2, "grass", 0.02, 5, 36, 0.07, 0.72)
	for q: Array in [[-3.2, -2.2], [-1.75, -2.35], [1.75, -2.35], [3.2, -2.2], [-3.05, -4.0], [-1.55, -4.15], [1.55, -4.15], [3.05, -4.0], [-1.5, -5.9], [0.0, -5.95], [1.5, -5.9]]:
		var o := on(float(q[0]) + rr(-0.12, 0.12), float(q[1]) + rr(-0.12, 0.12))
		var h := rr(0.36, 0.48)
		_stump(o, rr(0.31, 0.38), h)
		h_slate(o + Vector3(rr(-0.05, 0.05), h + 0.09, 0.02), 0.40, rr(-0.3, 0.3), -1.05, 3)
		mass(o + Vector3(0.18, h * 0.45, 0.27), Vector3(0.20, 0.16, 0.12), "moss", 0.4, 0.9)
		for k in 2:
			var a := rr(0.0, TAU)
			var f := o + _ring_pt(a, 0.62)
			if absf(f.x) > 0.7:
				_fern(f, rr(0.4, 0.75))
	var t := on(0, -8.5)                                                        # the tall one
	_stump(t, 0.62, 1.12)
	h_slate(t + Vector3(0, 1.62, -0.12), 1.25, 0.0, -0.16, 5)
	bough(t + Vector3(0, 1.1, -0.42), t + Vector3(0, 1.75, -0.22), 0.04, 0.035, "wood", 5, 0.0, 1)
	mass(t + Vector3(0.36, 1.21, 0.28), Vector3(0.085, 0.08, 0.085), "apple", 0.08, 1.1, 0.0, 1.0, STONE)
	bough(t + Vector3(0.36, 1.27, 0.28), t + Vector3(0.38, 1.34, 0.28), 0.008, 0.008, "bark", 3, 0.0, 1)
	for k in 3:
		box(t + Vector3(-0.32 + 0.07 * float(k), 1.145, 0.36), Vector3(0.10, 0.022, 0.022), "chalk", rr(-1.0, 1.0), 0.0, 0.0, 1.0, STONE)
	bough(t + Vector3(-0.55, 1.14, 0.30), t + Vector3(0.25, 1.17, 0.45), 0.012, 0.008, "wood", 4, 0.0, 1)
	var oak := on(-7.2, -8.0)                                                   # the bell, in its branch
	_tree(oak, "oak_old", 1.0)
	_solid(oak + Vector3(0, 1.5, 0), Vector3(1.2, 3.0, 1.2))
	var bend := PackedVector3Array([oak + Vector3(0.1, 2.5, 0.1), oak + Vector3(1.6, 3.35, 0.4), oak + Vector3(3.2, 3.45, 0.7), oak + Vector3(4.7, 3.85, 0.7)])
	limb(bend, PackedFloat32Array([0.30, 0.21, 0.14, 0.05]), "bark", 7, 0.2, 0.7)
	for k in 5:
		crown(bend[3] + Vector3(-0.4 * float(k) + 0.2, 0.35 + rr(-0.1, 0.4), rr(-0.5, 0.5)), Vector3(0.55, 0.35, 0.5), "leaf", 24.0, 0.20)
	var bl := bend[2] + Vector3(0, -0.14, 0)
	bough(bl + Vector3(0, 0.12, 0), bl - Vector3(0, 0.22, 0), 0.02, 0.02, H_IRON, 5, 0.0, 1)
	lathe(bl - Vector3(0, 0.80, 0), PackedVector2Array([Vector2(0.33, 0), Vector2(0.27, 0.10), Vector2(0.21, 0.32), Vector2(0.17, 0.48), Vector2(0.08, 0.58), Vector2(0, 0.60)]), H_IRON, 12, STONE, false, 1.1, true)
	gem(bl - Vector3(0, 0.82, 0), 0.06, 0.08, "rust", false)
	rope(bl - Vector3(0, 0.86, 0), bl - Vector3(0.05, 1.95, 0), 0.0, 0.014, "rope", 3)
	for q: Array in [[6.8, -9.0, "beech", 0.9], [9.0, -3.6, "oak_a", 0.8], [2.6, -13.2, "birch_a", 1.0], [-3.0, -13.0, "birch_a", 0.9], [-9.6, -2.6, "beech_young", 1.0]]:
		_tree(on(float(q[0]), float(q[1])), String(q[2]), float(q[3]))
		_solid(on(float(q[0]), float(q[1]), 1.5), Vector3(0.8, 3.0, 0.8))
	tufts(0, -4.0, 7.0, 6.0, 80, "grass", 0.30, "", 0.0)
	tufts(0, -4.0, 6.6, 5.6, 26, "grass", 0.26, "yolk", 1.0)
	for i in 12:
		var a := rr(0.0, TAU)
		_fern(on(cos(a) * rr(5.6, 7.4), -5.0 + sin(a) * rr(5.2, 6.6)), rr(0.8, 1.2))


## An axe in a living oak: the bark has closed round its head, and its handle has become a peg.
func _borrowed_axe() -> void:
	const CZ := -2.95
	var o := on(0, CZ)
	h_sheet(func(u: float, w: float) -> Vector3:                               # the bole, in deep plaits of bark
		var a := TAU * (u if u < 1.0 else 0.0)
		var y := 6.2 * w
		var rib := absf(sin(a * 6.5 + 0.9 * sin(y * 1.1 + a))) + 0.4 * absf(sin(a * 13.0 - y * 0.8))
		var lobe := 0.5 + 0.5 * cos(a * 5.0 + 4.2)
		var d := 1.04 + (1.3 * lobe + 0.35) * exp(-y * 1.7) + 0.10 * rib - 0.045 * y + 0.10 * sin(y * 1.3 + a * 2.0)
		return Vector3(o.x + cos(a) * d + 0.05 * y, o.y + y - 0.15 * (1.0 - w), o.z + sin(a) * d)
		, 60, 20, func(u: float, w: float) -> Color:
			var a := TAU * u
			var y := 6.2 * w
			var rib := absf(sin(a * 6.5 + 0.9 * sin(y * 1.1 + a)))
			return h_mix("bark", "moss", clampf(0.75 - y * 0.55, 0.0, 0.5) * h_noise(u * 40.0, w * 9.0), lerpf(0.62, 1.55, rib)), -1.0, WOOD)
	_solid(o + Vector3(0, 1.5, 0), Vector3(2.0, 3.2, 2.0))
	for i in 9:                                                                # the crown over it
		var a := 2.4 * float(i) + 0.4
		var f := o + Vector3(0.25, rr(4.4, 6.0), 0) + _ring_pt(a, 0.3)
		var d := rr(3.0, 4.6) if i > 1 else 1.2
		var tip := o + _ring_pt(a, d) + Vector3(0.3, rr(6.6, 8.2) if i > 1 else 9.4, 0)
		limb(PackedVector3Array([f, f.lerp(tip, 0.5) + Vector3(rr(-0.4, 0.4), rr(0.1, 0.5), rr(-0.4, 0.4)), tip]), PackedFloat32Array([0.44, 0.27, 0.10]), "bark", 7, 0.25, 0.5)
		crown(tip, Vector3(2.5, 1.55, 2.4) * rr(0.9, 1.1), "leaf", 5.0, 0.42, 0.05, 0.6, 0.45, 1.05)
	var hd := Vector3(o.x + 0.06, o.y + 1.42, CZ + 1.12)                         # the head: only its poll and its eye are left outside
	_put(hd, 0.0, func() -> void:
		for q: Array in [[0.30, 0.25, 0.10, 0.02], [0.21, 0.17, 0.085, 0.10]]:      # two lips of new wood
			var ps := PackedVector3Array()
			var rs := PackedFloat32Array()
			for k in 15:
				var a := TAU * float(k) / 14.0
				ps.append(Vector3(cos(a) * float(q[0]), sin(a) * float(q[1]), float(q[3]) + 0.02 * sin(a * 3.0)))
				rs.append(float(q[2]) * (1.0 + 0.15 * sin(a * 2.0 + 1.0)))
			limb(ps, rs, "needle" if float(q[3]) > 0.05 else "bark", 6, 0.12)
		box(Vector3(0, 0, 0.17), Vector3(0.17, 0.23, 0.26), H_IRON, 0.0, 0.0, 0.0, 1.05, STONE)
		box(Vector3(0, 0, 0.315), Vector3(0.20, 0.26, 0.05), H_SILVER, 0.0, 0.0, 0.0, 0.72, STONE)
		var ha := PackedVector3Array([Vector3(-0.15, 0.03, 0.20), Vector3(0.20, -0.01, 0.21), Vector3(0.62, -0.04, 0.25), Vector3(0.98, 0.0, 0.30), Vector3(1.14, -0.07, 0.32)])
		limb(ha, PackedFloat32Array([0.034, 0.034, 0.030, 0.034, 0.046]), "straw", 8)
		h_coat(Vector3(0.66, -0.02, 0.27)))
	var st := on(1.75, -1.35, 0.13)                                             # where she ate her bread
	mass(st, Vector3(0.58, 0.17, 0.42), "stone", 0.2, 1.05, 0.0, 1.0, STONE, -0.5, "moss", 0.92)
	_put(st + Vector3(-0.05, 0.165, 0.02), 0.5, func() -> void:
		cloth(Vector3(-0.24, 0.005, -0.18), Vector3(0.24, 0.005, -0.18), Vector3(0.26, 0.0, 0.20), Vector3(-0.24, 0.0, 0.18), "red", 0.02, 3)
		mass(Vector3(-0.05, 0.065, 0), Vector3(0.15, 0.075, 0.10), "ochre", 0.10, 1.0, 0.0, 1.0, STONE)
		mass(Vector3(0.095, 0.055, 0), Vector3(0.018, 0.055, 0.075), "cream", 0.1, 1.05)
		for k in 9:
			gem(Vector3(rr(0.10, 0.34), 0.012, rr(-0.16, 0.18)), 0.012, 0.010, "cream", false))
	for k in 5:
		gem(on(rr(1.1, 2.2), rr(-0.9, -0.5), 0.012), 0.014, 0.010, "cream", false)
	_put(on(1.35, -0.72, 0.05), 2.4, func() -> void:                             # a sparrow at the crumbs
		mass(Vector3(0, 0.05, 0), Vector3(0.045, 0.045, 0.07), "capbrown", 0.1)
		mass(Vector3(0, 0.10, 0.055), Vector3(0.032, 0.032, 0.035), "bark", 0.1)
		leaf(Vector3(0, 0.055, -0.05), Vector3(0, 0.25, -1), 0.09, 0.03, Vector3.UP, col("bark", 0.5), col("bark", 0.5), 0.0))
	patch(0.4, -0.7, 2.0, 1.1, "earth", 0.025, 3, 22, 0.12, 0.9)                 # a hundred pairs of boots
	for i in 18:
		var a := rr(0.0, TAU)
		if sin(a) > 0.35:
			continue
		_fern(o + _ring_pt(a, rr(2.2, 3.8)), rr(0.8, 1.3))
	for i in 9:
		_mushroom(o + _ring_pt(rr(1.9, 4.4), rr(1.9, 2.7)), rr(0.08, 0.18), rr(0.07, 0.13), "capbrown")
	tufts(0, -1.6, 4.8, 4.2, 40, "grass", 0.26, "", 1.8)


## A coat hung by its collar: `o` the peg. Moths have been at it.
func h_coat(o: Vector3) -> void:
	var body := func(u: float, w: float, puff: float) -> Vector3:
		var a := TAU * u
		var half := lerpf(0.05, 0.25, smoothstep(0.0, 0.16, w)) + 0.13 * w * w
		var deep := lerpf(0.035, 0.085, smoothstep(0.0, 0.25, w)) + 0.07 * w
		var fold := 1.0 + 0.13 * sin(a * 7.0 + 0.8) * w
		return o + Vector3(cos(a) * half * fold + 0.03 * sin(w * 3.0), 0.03 - 1.06 * w - 0.05 * absf(cos(a)) * smoothstep(0.0, 0.2, w), sin(a) * deep * fold + puff)
	h_sheet(func(u: float, w: float) -> Vector3: return body.call(u, w, 0.0), 26, 13, func(u: float, w: float) -> Color:
		var hole := h_noise(u * 26.0 + 11.0, w * 13.0 + 5.0) > 0.86
		var front := absf(u - 0.25) < 0.02
		return h_mix("clothgreen", "char", 0.85 if hole or front else 0.0, lerpf(0.75, 1.15, 0.5 + 0.5 * sin(TAU * u * 7.0 + 0.8)) * (0.9 if w > 0.93 else 1.0)), 1.0, WOOD, false, true)
	for e: float in [-1.0, 1.0]:
		limb(PackedVector3Array([o + Vector3(0.19 * e, -0.13, 0.0), o + Vector3(0.30 * e, -0.42, 0.03), o + Vector3(0.33 * e, -0.74, 0.09)]), PackedFloat32Array([0.075, 0.07, 0.062]), "clothgreen", 7, 0.15)
		limb(PackedVector3Array([o + Vector3(0.326 * e, -0.68, 0.078), o + Vector3(0.334 * e, -0.77, 0.096)]), PackedFloat32Array([0.074, 0.072]), "cloth", 7)
		leaf(o + Vector3(0.015 * e, 0.03, 0.05), Vector3(0.42 * e, -0.9, 0.15), 0.24, 0.11, Vector3(0, 0.1, 1), col("cloth", 0.4), col("cloth", 0.8), 0.0)
		box(o + Vector3(0.16 * e, -0.66, 0.155), Vector3(0.14, 0.045, 0.02), "cloth", 0.25 * e)
	for k in 4:
		gem(o + Vector3(0.035, -0.28 - 0.17 * float(k), 0.115 + 0.018 * float(k)), 0.018, 0.018, H_BRASS, false)


# ------------------------------------------------------------------ necropolis_plain

## A tomb by a man who had only ever built houses. Its front to +z, 2.7 m wide. `k` which of them.
func h_tomb(k: int) -> void:
	var wallrole: String = ["grave", "stone", "plaster", "grave", "lichen"][posmod(k * 3, 5)]
	var roofrole: String = [H_IRON, "tile", "dark", "tile", H_IRON][posmod(k * 2, 5)]
	var doorrole: String = ["red", "blue", "clothgreen", "ochre", "violet", "teal"][posmod(k * 5, 6)]
	var w := 2.70
	var d := 2.6
	var h := 1.95 + 0.14 * float(posmod(k * 7, 4))
	var side_on := posmod(k, 3) == 1                                            # some turn their gable to the street, some their eaves
	for y in 5:                                                                # coursed walls: front in stones, the rest plain
		var ch := h / 5.0
		var off := 0.24 * float(posmod(y, 2))
		var x := -w * 0.5
		while x < w * 0.5 - 0.05:
			var x1 := minf(x + (0.42 + off if x < -w * 0.5 + 0.01 else rr(0.42, 0.62)), w * 0.5)
			if not (y < 4 and x1 > -0.42 and x < 0.42):
				_block(Vector3((x + x1) * 0.5, (float(y) + 0.5) * ch, d * 0.5 - 0.12), Vector3((x1 - x) * 1.03, ch * 1.03, 0.30), 0.0, wallrole, 0.04)
			x = x1
	box(Vector3(0, h * 0.5, -0.12), Vector3(w - 0.08, h, d - 0.30), wallrole, 0.0, 0.0, 0.0, 0.92, STONE)
	for s: float in [-1.0, 1.0]:                                               # quoins
		for y in 4:
			_block(Vector3(s * (w * 0.5 - 0.06), (float(y) + 0.5) * h / 4.0, d * 0.5 - 0.02), Vector3(0.34 if posmod(y, 2) == 0 else 0.24, h / 4.3, 0.24), 0.0, "chalk", 0.0)
	var rise := 1.15 if posmod(k, 2) == 0 else 0.85
	var e0 := w * 0.5 + 0.22
	var z0 := d * 0.5 + 0.24
	if side_on:
		for s: float in [-1.0, 1.0]:
			h_sheet(func(u: float, t: float) -> Vector3:
				var row := floorf(t * 5.0 + 0.001)
				return Vector3((u * 2.0 - 1.0) * e0, h + rise * (1.0 - t) - 0.05 + 0.045 * (t * 5.0 - row), s * z0 * t + s * 0.02), 9, 10,
				func(u: float, t: float) -> Color: return col(roofrole, h_noise(u * 30.0 + float(k), t * 21.0), 0.85 + 0.3 * h_noise(u * 27.0, t * 15.0 + float(k))), -s, STONE, false, true)
			tri(Vector3(s * w * 0.5, h, -d * 0.5), Vector3(s * w * 0.5, h, d * 0.5), Vector3(s * w * 0.5, h + rise * 0.96, 0), Vector3(s, 0, 0), col(wallrole, 0.4), col(wallrole, 0.4), col(wallrole, 0.7), Vector3.ZERO, STONE, Vector2.ZERO)
		box(Vector3(0, h + rise, 0), Vector3(e0 * 2.0, 0.12, 0.20), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
	else:
		for s: float in [-1.0, 1.0]:
			h_sheet(func(u: float, t: float) -> Vector3:
				var row := floorf(t * 5.0 + 0.001)
				return Vector3(s * e0 * t + s * 0.02, h + rise * (1.0 - t) - 0.05 + 0.045 * (t * 5.0 - row), (u * 2.0 - 1.0) * z0), 9, 10,
				func(u: float, t: float) -> Color: return col(roofrole, h_noise(u * 30.0 + float(k), t * 21.0), 0.85 + 0.3 * h_noise(u * 27.0, t * 15.0 + float(k))), s, STONE, false, true)
			tri(Vector3(-w * 0.5, h, s * d * 0.5), Vector3(w * 0.5, h, s * d * 0.5), Vector3(0, h + rise * 0.96, s * d * 0.5), Vector3(0, 0, s), col(wallrole, 0.4), col(wallrole, 0.4), col(wallrole, 0.7), Vector3.ZERO, STONE, Vector2.ZERO)
		box(Vector3(0, h + rise, 0), Vector3(0.20, 0.12, z0 * 2.0), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
		mass(Vector3(0, h + rise * 0.42, d * 0.5 + 0.02), Vector3(0.17, 0.17, 0.05), "chalk", 0.05, 1.0, 0.0, 1.0, LEAF)             # the sleeper's own sign in the gable
		gem(Vector3(0, h + rise * 0.42, d * 0.5 + 0.08), 0.07, 0.09, [H_GOLD, "verdigris", "blue"][posmod(k, 3)], false)
	if posmod(k, 4) != 3:
		var cx := 0.72 * (1.0 if posmod(k, 2) == 0 else -1.0)
		box(Vector3(cx, h + rise * 0.72, -0.45), Vector3(0.42, 1.25, 0.42), wallrole, 0.0, 0.0, 0.0, 0.86, STONE)
		box(Vector3(cx, h + rise * 0.72 + 0.66, -0.45), Vector3(0.54, 0.10, 0.54), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
	var f := d * 0.5 + 0.03                                                     # the front door, and the step swept
	box(Vector3(0, 0.80, f - 0.10), Vector3(0.78, 1.56, 0.08), doorrole, 0.0, 0.0, 0.0, 0.95)
	for q: Array in [[-0.17, 1.12], [0.17, 1.12], [-0.17, 0.48], [0.17, 0.48]]:
		box(Vector3(float(q[0]), float(q[1]), f - 0.05), Vector3(0.25, 0.50, 0.03), doorrole, 0.0, 0.0, 0.0, 1.2)
	gem(Vector3(0.28, 0.80, f - 0.01), 0.035, 0.035, H_BRASS, false)
	for s: float in [-1.0, 1.0]:
		box(Vector3(0.46 * s, 0.80, f), Vector3(0.14, 1.62, 0.16), "chalk", 0.0, 0.0, 0.0, 0.92, STONE)
	box(Vector3(0, 1.67, f + 0.02), Vector3(1.16, 0.17, 0.24), "chalk", 0.0, 0.0, 0.0, 0.95, STONE)
	box(Vector3(0, 1.67, f + 0.15), Vector3(0.52, 0.10, 0.02), "dark", 0.0, 0.0, 0.0, 0.8, STONE)
	_block(Vector3(0, 0.07, f + 0.28), Vector3(1.10, 0.18, 0.52), 0.0, "chalk", 0.0)
	var lit_w := posmod(k * 3, 7) == 1
	for s: float in [-1.0, 1.0]:                                               # shutters: stone, painted, one pair open on a light
		var x := 0.92 * s
		if lit_w:
			box(Vector3(x, 1.18, f - 0.015), Vector3(0.30, 0.52, 0.05), "amber", 0.0, 0.0, 0.0, 0.85, STONE, true)
			for e: float in [-1.0, 1.0]:
				box(Vector3(x + 0.21 * e, 1.18, f + 0.05), Vector3(0.05, 0.56, 0.16), doorrole, 0.25 * e, 0.0, 0.0, 1.0)
			box(Vector3(x, 1.18, f + 0.015), Vector3(0.03, 0.52, 0.02), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
			box(Vector3(x, 1.18, f + 0.015), Vector3(0.30, 0.03, 0.02), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
		else:
			for e: float in [-1.0, 1.0]:
				box(Vector3(x + 0.105 * e, 1.18, f + 0.005), Vector3(0.20, 0.56, 0.05), doorrole, 0.0, 0.0, 0.0, 0.88)
		box(Vector3(x, 0.86, f + 0.04), Vector3(0.50, 0.07, 0.16), "chalk", 0.0, 0.0, 0.0, 0.95, STONE)
	for s: float in [-0.13, 0.13]:                                             # the scraper
		box(Vector3(-0.82 + s, 0.11, f + 0.34), Vector3(0.03, 0.24, 0.03), H_IRON, 0.0, 0.0, 0.0, 0.8)
	box(Vector3(-0.82, 0.15, f + 0.34), Vector3(0.27, 0.045, 0.02), H_IRON, 0.0, 0.0, 0.0, 0.8)
	var lp := Vector3(1.12, 0, f + 0.62)                                        # the lamp
	lathe(lp, PackedVector2Array([Vector2(0.13, 0), Vector2(0.11, 0.10), Vector2(0.045, 0.18), Vector2(0.035, 1.75), Vector2(0.06, 1.80), Vector2(0, 1.84)]), H_IRON, 6, STONE, false, 0.85)
	bough(lp + Vector3(0, 1.78, 0), lp + Vector3(0, 2.24, 0), 0.022, 0.022, H_IRON, 4, 0.0, 1)
	bough(lp + Vector3(0, 2.24, 0), lp + Vector3(-0.27, 2.30, 0), 0.022, 0.022, H_IRON, 4, 0.10, 2)
	h_lantern(lp + Vector3(-0.27, 2.30, 0), 0.82, "flame", posmod(k * 7, 5) < 3)
	if posmod(k, 5) == 2:                                                      # somebody brings geraniums
		lathe(Vector3(0.42, 0.15, f + 0.36), PackedVector2Array([Vector2(0.07, 0), Vector2(0.10, 0.16), Vector2(0.08, 0.16), Vector2(0, 0.14)]), "clay", 8)
		crown(Vector3(0.42, 0.40, f + 0.36), Vector3(0.13, 0.11, 0.13), "leaf", 60.0, 0.10)
		for j in 4:
			mass(Vector3(0.42 + rr(-0.09, 0.09), 0.48, f + 0.36 + rr(-0.08, 0.09)), Vector3(0.04, 0.035, 0.04), "poppy", 0.3, 1.1)


## The street where the dead are at home: ten doors a side, ten lamps a side, and the gravel raked.
func _street_of_lamps() -> void:
	h_sheet(func(u: float, w: float) -> Vector3: return on((u * 2.0 - 1.0) * 2.55, 15.0 - 40.0 * w, 0.03 + 0.07 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) + 0.012 * cos(u * 24.0 * PI)), 24, 60,
		func(u: float, w: float) -> Color: return h_mix("lichen", "sand", 0.35 + 0.4 * h_noise(u * 41.0, w * 160.0), lerpf(0.60, 0.92, 0.5 * h_noise(u * 24.0 + 3.0, w * 60.0) + 0.25 + 0.25 * cos(u * 24.0 * PI))))
	for s: float in [-1.0, 1.0]:
		for i in 40:
			_block(on(s * 2.62, 14.5 - float(i), 0.04), Vector3(0.20, 0.17, 0.97), 0.0, "grave", 0.0)
	for i in 10:
		for e in 2:
			var s := -1.0 if e == 0 else 1.0
			var z := 12.8 - 4.0 * float(i)
			var k := i * 2 + e
			var o := on(s * 5.25, z)
			o.y = minf(o.y, gy(s * 3.6, z)) + 0.02
			_put(o, -s * PI * 0.5, h_tomb.bind(k))
			_solid(o + Vector3(0, 1.3, 0), Vector3(2.8, 3.0, 2.9))
			_solid(on(s * 3.33, z - s * 1.12 * -1.0, 0.9), Vector3(0.2, 1.8, 0.2))
			if i < 9:                                                          # a railing between one and the next
				for j in 5:
					bough(on(s * 4.0, z - 1.55 - 0.24 * float(j)), on(s * 4.0, z - 1.55 - 0.24 * float(j), 0.80), 0.018, 0.008, H_IRON, 4, 0.0, 1)
				box(on(s * 4.0, z - 2.02, 0.58), Vector3(0.03, 0.03, 1.2), H_IRON, 0.0, 0.0, 0.0, 0.8)
	for s: float in [-1.0, 1.0]:                                               # the lane is closed by two cypresses
		_tree(on(s * 1.9, -26.2), "cypress", 0.8)
	_put(on(0, -26.4), 0.0, func() -> void:                                     # and a bench between them, for whoever waits
		_block(Vector3(0, 0.44, 0), Vector3(1.9, 0.14, 0.55), 0.0, "chalk", 0.0)
		for x: float in [-0.7, 0.7]:
			_block(Vector3(x, 0.19, 0), Vector3(0.24, 0.40, 0.46), 0.0, "grave", 0.1))
	_put(on(-3.45, 0.62, 0.17), 0.9, func() -> void:                             # the cat, who lives at number seven
		mass(Vector3(0, 0.09, 0), Vector3(0.16, 0.09, 0.12), "char", 0.1, 1.4)
		mass(Vector3(0.13, 0.13, 0.06), Vector3(0.065, 0.06, 0.06), "char", 0.1, 1.4)
		for x: float in [0.10, 0.165]:
			gem(Vector3(x, 0.20, 0.06), 0.02, 0.035, "char", false)
		limb(PackedVector3Array([Vector3(-0.13, 0.05, 0.02), Vector3(-0.10, 0.04, 0.15), Vector3(0.06, 0.04, 0.17)]), PackedFloat32Array([0.028, 0.026, 0.018]), "char", 5))


## A round barrow's skin: grass over earth, a flat crown if `flat` says so.
func h_barrow(c0: Vector3, rad: float, high: float, flat: float, top: String, foot: String, tone: float, bow := 1.25) -> void:
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := rad * (1.0 - w) * (1.0 + 0.025 * sin(a * 4.0 + rad * 9.0))
		var t := clampf((d / rad - flat) / (1.0 - flat), 0.0, 1.0)
		var x := c0.x + cos(a) * d
		var z := c0.z + sin(a) * d
		var y := high * (0.5 + 0.5 * cos(PI * pow(t, bow)))
		return Vector3(x, lerpf(c0.y, gy(x, z), smoothstep(0.6, 1.0, d / rad)) + y - 0.06 * smoothstep(0.9, 1.0, d / rad) + 0.03 * high * (h_noise(x * 0.8 + 70.0, z * 0.8 + 70.0) - 0.5), z)
		, 32, 11, func(u: float, w: float) -> Color: return h_mix(foot, top, smoothstep(0.05, 0.75, w + 0.25 * (h_noise(u * 21.0, w * 7.0) - 0.5)), tone * lerpf(0.86, 1.08, h_noise(u * 32.0, w * 10.0))), -1.0)


## The cook's barrow: the smallest on the plain, worn on top by sitting, her ladle for a headstone, her nine kings beyond.
func _kings_picnic() -> void:
	const CZ := -5.9
	const HIGH := 2.0
	var o := on(0, CZ)
	h_barrow(o, 4.5, HIGH, 0.26, "grass", "grass", 0.95)
	_solid(o + Vector3(0, 0.55, 0), Vector3(4.4, 1.2, 4.4))
	_solid(o + Vector3(0, 0.55, 0), Vector3(4.4, 1.2, 4.4), PI * 0.25)
	var crownp := o + Vector3(0, HIGH, 0)
	h_sheet(func(u: float, w: float) -> Vector3:                               # worn by sitting
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := 0.92 * (1.0 - w) * (1.0 + 0.08 * sin(a * 5.0))
		return crownp + Vector3(cos(a) * d * 1.15, 0.075 - 0.10 * smoothstep(0.1, 0.8, w), 0.10 + sin(a) * d)
		, 20, 3, func(u: float, w: float) -> Color: return h_mix("drygrass", "earth", smoothstep(0.0, 0.5, w), 1.05), -1.0)
	for k in 9:                                                                # a trodden way up it
		var t := float(k) / 8.0
		var z := lerpf(4.2, 1.15, t)
		var y := HIGH * (0.5 + 0.5 * cos(PI * pow(clampf((z / 4.5 - 0.26) / 0.74, 0.0, 1.0), 1.25)))
		_block(o + Vector3(0.12 * sin(t * 8.0), y + 0.02, z), Vector3(rr(0.55, 0.75), 0.13, 0.30), rr(-0.12, 0.12), "grave", 0.1)
	_put(crownp + Vector3(0.0, 0, -0.82), 0.0, func() -> void:                   # the ladle, bowl up
		limb(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0, 0.7, 0), Vector3(0, 1.38, 0.02), Vector3(0.0, 1.62, 0.10)]), PackedFloat32Array([0.062, 0.05, 0.045, 0.055]), H_IRON, 7)
		var bowl := func(u: float, w: float) -> Vector3:
			var a := TAU * u
			var q := PI * 0.5 * w
			return Vector3(cos(a) * 0.36 * cos(q), 1.94 + sin(a) * 0.36 * cos(q), 0.20 - 0.26 * sin(q))
		h_sheet(bowl, 16, 5, func(_u: float, w: float) -> Color: return h_mix(H_SILVER, H_IRON, 0.35 + 0.65 * w, 1.0), -1.0, STONE, false, true)
		for k in 16:
			var a := TAU * float(k) / 16.0
			var a2 := TAU * float(k + 1) / 16.0
			bough(Vector3(cos(a) * 0.36, 1.94 + sin(a) * 0.36, 0.20), Vector3(cos(a2) * 0.36, 1.94 + sin(a2) * 0.36, 0.20), 0.028, 0.028, H_IRON, 4, 0.0, 1)
		for k in 6:
			_stone(Vector3(rr(-0.3, 0.3), 0.03, rr(-0.18, 0.22)), Vector3(0.14, 0.11, 0.12), 0.0, false, "grave"))
	_put(crownp + Vector3(0, 0.06, 0.15), 0.0, func() -> void:                    # nine bowls, set out towards the nine
		cloth(Vector3(0.62, 0.02, -0.28), Vector3(1.10, 0.0, -0.28), Vector3(1.12, -0.10, 0.36), Vector3(0.62, 0.0, 0.36), "linen", 0.01, 4)
		mass(Vector3(0.82, 0.08, 0.02), Vector3(0.15, 0.085, 0.10), "ochre", 0.1, 1.0, 0.0, 1.0, STONE)
		for k in 9:
			var a := PI + PI * (float(k) + 0.5) / 9.0
			lathe(Vector3(cos(a) * 0.72, -0.02, sin(a) * 0.62 + 0.05), PackedVector2Array([Vector2(0.035, 0), Vector2(0.085, 0.05), Vector2(0.09, 0.075), Vector2(0.07, 0.065), Vector2(0, 0.03)]), "clay" if posmod(k, 2) == 0 else H_BRONZE, 8))
	for i in 120:                                                              # her kitchen herbs, gone wild in a ring
		var a := TAU * (float(i) + rr(-0.4, 0.4)) / 120.0
		if sin(a) > 0.97:
			continue
		var d := rr(4.0, 5.1)
		var q := o + _ring_pt(a, d)
		q.y = gy(q.x, q.z) + 0.06
		match posmod(int(h_noise(float(i) * 0.21, 6.0) * 60.0), 6):
			0:                                                                 # sage
				crown(q + Vector3(0, 0.16, 0), Vector3(0.24, 0.20, 0.24), "lichen", 34.0, 0.15, 0.0, 0.5, 0.3, 0.85)
			1:                                                                 # lavender
				for k in 9:
					var tip := q + Vector3(rr(-0.2, 0.2), rr(0.42, 0.68), rr(-0.2, 0.2))
					leaf(q, tip - q, 0.5, 0.02, Vector3(0, 0.3, 1), col("lichen", r(), 0.8), col("lichen", r(), 0.9), 0.4)
					gem(tip, 0.028, 0.10, "violet", false)
			2:                                                                 # parsley
				_fern(q, 0.55)
			3:                                                                 # chives in flower
				for k in 9:
					var tip := q + Vector3(rr(-0.14, 0.14), rr(0.28, 0.42), rr(-0.14, 0.14))
					leaf(q, tip - q, 0.40, 0.018, Vector3(0, 0.3, 1), col("fern", r(), 0.8), col("fern", r(), 1.0), 0.3)
					if posmod(k, 2) == 0:
						mass(tip, Vector3(0.045, 0.045, 0.045), "rose", 0.3)
			4:                                                                 # marigold
				tufts(q.x, q.z, 0.2, 0.2, 3, "leaf", 0.26, "orange")
			_:                                                                 # fennel, taller than the rest
				for k in 3:
					var tip := q + Vector3(rr(-0.15, 0.15), rr(0.8, 1.15), rr(-0.15, 0.15))
					bough(q, tip, 0.014, 0.008, "fern", 3, 0.0, 2)
					for j in 7:
						leaf(tip, _ring_pt(TAU * float(j) / 7.0, 1.0) + Vector3(0, 0.45, 0), 0.15, 0.06, Vector3.UP, col("yolk", r()), col("yolk", r(), 1.1), 0.4)
	for q: Array in [[-16.6, -8.8, 5.8, 4.4], [-15.2, -17.6, 7.0, 6.3], [-9.6, -20.6, 6.2, 5.2], [-5.4, -24.6, 7.4, 7.6], [0.6, -21.8, 6.0, 5.7], [6.0, -25.0, 7.6, 8.2], [10.4, -20.0, 6.0, 5.1], [15.4, -17.2, 7.0, 6.6], [16.8, -8.4, 5.7, 4.6]]:      # the nine
		var c0 := on(float(q[0]), float(q[1]))
		var rad := float(q[2])
		var h := float(q[3])
		h_barrow(c0, rad, h, 0.04, "heather", "heath" if posmod(int(h * 10.0), 2) == 0 else "violet", 0.56, 0.98)
		_solid(c0 + Vector3(0, h * 0.3, 0), Vector3(rad * 1.25, h * 0.7, rad * 1.25))
		var turn := atan2(-c0.x, CZ + 3.0 - c0.z)                                 # each with its stone door, towards her
		_put(c0 + Vector3(sin(turn), 0, cos(turn)) * rad * 0.76, turn, func() -> void:
			box(Vector3(0, 0.95, -0.10), Vector3(1.0, 1.9, 0.5), "char", 0.0, 0.0, 0.0, 0.5, STONE)
			for s: float in [-0.78, 0.78]:
				_block(Vector3(s, 1.0, 0.1), Vector3(0.55, 2.3, 0.9), 0.0, "grave", 0.0)
			_block(Vector3(0, 2.3, 0.1), Vector3(2.5, 0.55, 1.05), 0.0, "grave", 0.0))
		for k in 5:                                                            # and a crown of stones
			_block(c0 + Vector3(0, h - 0.05, 0) + _ring_pt(TAU * float(k) / 5.0 + rad, 0.72), Vector3(0.34, rr(0.8, 1.3), 0.26), TAU * float(k) / 5.0, "grave", 0.0, rr(-0.1, 0.1))
	tufts(0, -4.0, 9.0, 7.0, 70, "drygrass", 0.38, "", 4.8)


# ------------------------------------------------------------------ oasis

## The measure of the water: a black stone with its hundred notches, six runnels going out from it under the palms.
func _sharing_stone() -> void:
	const CZ := -3.5
	const RAD := 2.35
	var o := on(0, CZ, 0.30)
	h_sheet(func(u: float, w: float) -> Vector3:                               # clear water over a bright floor
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := RAD * (1.0 - w)
		return o + Vector3(cos(a) * d, 0.012 * sin(d * 9.0 + sin(a * 3.0)), sin(a) * d)
		, 30, 9, func(u: float, w: float) -> Color:
			var q := h_noise(cos(TAU * u) * 6.0 * (1.0 - w) + 20.0, sin(TAU * u) * 6.0 * (1.0 - w) + 20.0)
			return h_mix("turquoise", "teal", smoothstep(0.35, 0.95, w) * 0.8, 1.05).lerp(col("ice", 0.6), smoothstep(0.66, 0.80, q) * 0.55), -1.0)
	for i in 36:                                                               # the rim: a stone kerb, blue tiles on it, no two neighbours alike
		var a := TAU * float(i) / 36.0
		var gate := false
		for k in 6:
			if absf(angle_difference(a, h_runnel(k))) < 0.10:
				gate = true
		if gate:
			continue
		_block(o + _ring_pt(a, RAD + 0.17) + Vector3(0, -0.12, 0), Vector3(0.36, 0.44, 0.46), -a, "sand", 0.0)
		box(o + _ring_pt(a, RAD + 0.17) + Vector3(0, 0.115, 0), Vector3(0.34, 0.045, 0.40), ["blue", "skyblue", "turquoise", "blue", "white"][posmod(i, 5)], -a, 0.0, 0.0, 1.05, STONE)
		gem(o + _ring_pt(a, RAD + 0.17) + Vector3(0, 0.135, 0), 0.085, 0.018, ["white", "yolk", "blue", "skyblue", "blue"][posmod(i, 5)], false)
		box(o + _ring_pt(a, RAD + 0.36) + Vector3(0, -0.10, 0), Vector3(0.03, 0.28, 0.38), "skyblue" if posmod(i, 2) == 0 else "white", -a, 0.0, 0.0, 0.95, STONE)
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		if sin(a) < 0.7:
			_solid(o + _ring_pt(a, RAD + 0.17), Vector3(0.5, 0.7, 1.7), -a)
	for k in 6:                                                                # the runnels
		var a := h_runnel(k)
		var ps := PackedVector3Array()
		var l := 6.2 + 0.6 * float(posmod(k * 2, 3))
		for i in 13:
			var t := float(i) / 12.0
			var q := _ring_pt(a + 0.10 * sin(t * 4.0 + float(k)), RAD - 0.1 + l * t)
			ps.append(Vector3(q.x, lerpf(o.y - 0.03, gy(q.x, CZ + q.z) + 0.07, smoothstep(0.0, 0.18, t)), CZ + q.z))
		h_ribbon(ps, 0.34, "turquoise", false, Vector3.UP, 0.8, 1.05)
		for s: float in [-1.0, 1.0]:
			for i in 12:
				var m := (ps[i] + ps[i + 1]) * 0.5
				var d := (ps[i + 1] - ps[i])
				var yaw := atan2(-d.z, d.x)
				var side := Vector3(-d.z, 0, d.x).normalized() * 0.25 * s
				_block(m + side + Vector3(0, -0.01, 0), Vector3(d.length() * 1.02, 0.18, 0.15), yaw, "sand", 0.0)
		var g0 := ps[1]                                                        # each with its little gate, and its owner's colour
		box(g0 + Vector3(0, 0.20, 0), Vector3(0.05, 0.34, 0.40), "wood", -a)
		for s: float in [-0.23, 0.23]:
			bough(g0 + Vector3(0, -0.05, s).rotated(Vector3.UP, -a), g0 + Vector3(0, 0.52, s).rotated(Vector3.UP, -a), 0.03, 0.03, "wood", 4, 0.0, 1)
		bough(g0 + Vector3(0, 0.50, -0.30).rotated(Vector3.UP, -a), g0 + Vector3(0, 0.50, 0.30).rotated(Vector3.UP, -a), 0.03, 0.03, ["red", "yolk", "violet", "orange", "white", "jade"][k], 5, 0.0, 1)
		var e := ps[12]
		tufts(e.x, e.z, 1.2, 1.0, 14, "leaf", 0.42, ["poppy", "yolk", "violet", "orange", "white", "rose"][k])
	var top := 1.36                                                            # the stone
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * floorf(u * 6.0 + 0.001) / 6.0 + PI / 6.0
		var d := lerpf(0.46, 0.35, w) * (1.0 + 0.03 * sin(w * 17.0 + a * 3.0))
		return o + Vector3(cos(a) * d, -0.15 + (top + 0.15) * w + (0.07 * cos(a * 1.0 + 2.0) if w > 0.99 else 0.0), sin(a) * d)
		, 6, 9, func(u: float, w: float) -> Color: return h_mix("dark", "glassblack", 0.45 + 0.35 * h_noise(u * 6.0, w * 9.0), 1.0).lerp(col("teal", 0.5), 0.5 * smoothstep(0.25, 0.10, w)), -1.0)
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u + PI / 6.0
		return o + Vector3(cos(a) * 0.35 * (1.0 - w), top + 0.07 * cos(a + 2.0) * (1.0 - w), sin(a) * 0.35 * (1.0 - w)), 6, 1, func(_u: float, _w: float) -> Color: return h_mix("dark", "stone", 0.35, 1.05), -1.0)
	_solid(o + Vector3(0, 0.6, 0), Vector3(0.9, 1.5, 0.9))
	for i in 100:                                                              # a hundred notches, every tenth a long one, and whose each is
		var row := float(i) / 100.0
		var face := posmod(i, 2)
		var y := 0.10 + 1.14 * row
		var d := lerpf(0.455, 0.35, (y + 0.15) / (top + 0.15)) * 0.875
		var long_one := posmod(i, 10) == 0
		var x := (-0.10 if face == 0 else 0.02) - (0.02 if long_one else 0.0)
		box(o + Vector3(x, y, d), Vector3(0.17 if long_one else 0.09, 0.0065 if not long_one else 0.013, 0.012), H_GOLD if long_one else "chalk", 0.0, 0.0, -0.07, 1.0, STONE)
		if posmod(i, 5) == 2:
			var c0 := o + Vector3(0.145, y, d + 0.004)
			match posmod(i, 4):
				0: gem(c0, 0.022, 0.022, H_GOLD, false)
				1: box(c0, Vector3(0.05, 0.010, 0.01), H_GOLD, 0.0, 0.7, 0.0, 1.0, STONE)
				2:
					box(c0, Vector3(0.045, 0.010, 0.01), H_GOLD, 0.0, 0.0, 0.0, 1.0, STONE)
					box(c0, Vector3(0.010, 0.045, 0.01), H_GOLD, 0.0, 0.0, 0.0, 1.0, STONE)
				_: box(c0, Vector3(0.032, 0.032, 0.01), H_GOLD, 0.0, 0.0, 0.0, 1.0, STONE)
	lathe(o + Vector3(0, 1.22, 0), PackedVector2Array([Vector2(0.375, 0), Vector2(0.405, 0.03), Vector2(0.375, 0.07)]), H_BRASS, 12)
	for k in 5:                                                                # the cups, on their chains
		var a := [0.15, 1.15, 2.05, 3.3, 4.9][k] as float
		var f := o + _ring_pt(a, 0.40) + Vector3(0, 1.25, 0)
		var l: float = [0.55, 0.72, 0.48, 0.6, 0.6][k]
		for j in 9:
			gem(f + _ring_pt(a, 0.02 + 0.05 * float(j) / 9.0) - Vector3(0, l * (float(j) + 0.5) / 9.0, 0), 0.016, 0.034, H_BRONZE, false)
		var cp := f + _ring_pt(a, 0.10) - Vector3(0, l + 0.14, 0)
		lathe(cp, PackedVector2Array([Vector2(0.045, 0), Vector2(0.075, 0.05), Vector2(0.085, 0.14), Vector2(0.075, 0.14), Vector2(0.0, 0.05)]), H_BRASS, 9, STONE, false, 1.15)
	for q: Array in [[-5.4, -6.6, 1.05], [-2.6, -9.2, 1.25], [3.3, -8.8, 1.1], [6.0, -5.6, 1.2], [-6.9, -1.4, 0.95], [6.8, -0.4, 0.9]]:
		_tree(on(float(q[0]), float(q[1])), "palm", float(q[2]) * 0.72)
		_solid(on(float(q[0]), float(q[1]), 1.5), Vector3(0.6, 3.0, 0.6))
	patch(0, CZ, 9.2, 7.4, "grass", 0.02, 5, 36, 0.06, 0.62)


## Which way the k-th runnel goes: none of them across his path.
func h_runnel(k: int) -> float:
	return PI * 0.5 + (0.62 + (TAU - 1.24) * float(k) / 5.0)


## A frond of a date palm: `l` long, bowed over by its own weight.
func h_frond(o: Vector3, dir: Vector3, l: float, droop: float, tone := 1.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 8:
		var t := float(i) / 7.0
		pts.append(o + dir * l * t - Vector3(0, droop * l * t * t, 0))
		rs.append(lerpf(0.055, 0.012, t))
	limb(pts, rs, "palm", 4)
	for i in 17:
		var t := lerpf(0.12, 1.0, float(i) / 16.0)
		var f := along(pts, t)
		var fwd := (along(pts, minf(t + 0.05, 1.0)) - along(pts, t - 0.05)).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			leaf(f, side * s + fwd * 0.75 + Vector3(0, -0.28, 0), l * 0.23 * (1.0 - 0.55 * absf(t - 0.45)), 0.10, Vector3.UP, col("palm", r(), 0.62 * tone), col("palm", r(), 1.12 * tone), 0.6, 1.0, false, 0.1)
	return pts


func h_dove(o: Vector3, yaw: float, flying := false) -> void:
	_put(o, yaw, func() -> void:
		limb(PackedVector3Array([Vector3(0, 0.09, -0.15), Vector3(0, 0.10, -0.04), Vector3(0, 0.13, 0.07), Vector3(0, 0.20, 0.10)]), PackedFloat32Array([0.018, 0.062, 0.070, 0.032]), "featherwhite", 7)
		mass(Vector3(0, 0.235, 0.115), Vector3(0.038, 0.036, 0.044), "featherwhite", 0.05)
		gem(Vector3(0, 0.23, 0.165), 0.010, 0.012, "beak", false)
		for s: float in [-1.0, 1.0]:
			leaf(Vector3(0.02 * s, 0.09, -0.12), Vector3(0.25 * s, 0.0, -1), 0.17, 0.09, Vector3.UP, col("featherwhite", r()), col("featherwhite", r(), 0.9), 0.0)
			if flying:
				leaf(Vector3(0.04 * s, 0.14, 0.04), Vector3(s, 0.75, -0.15), 0.40, 0.20, Vector3.UP, col("featherwhite", r()), col(H_SILVER, r()), 0.0)
			else:
				leaf(Vector3(0.05 * s, 0.14, 0.08), Vector3(0.10 * s, -0.25, -1), 0.24, 0.10, Vector3(s, 0.6, 0), col("featherwhite", r(), 0.95), col(H_SILVER, r(), 0.95), 0.0)
			bough(Vector3(0.025 * s, 0.06, 0.02), Vector3(0.025 * s, 0.0, 0.03), 0.007, 0.007, "red", 3, 0.0, 1))


## The palm of debts: what everyone owes, hanging from its crown like rain, and one red silk cord nobody has come for.
func _palm_of_debts() -> void:
	var foot := on(-2.9, -4.9)
	var head := foot + Vector3(3.7, 9.4, 0.6)
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 39:                                                               # the trunk, ringed by every frond it ever had
		var t := float(i) / 38.0
		var q := foot.lerp(head, t)
		q.x = foot.x + 3.7 * pow(t, 1.55)
		q.y = foot.y - 0.2 + 9.6 * sin(t * PI * 0.5 * 0.94) / sin(PI * 0.5 * 0.94)
		pts.append(q)
		rs.append(lerpf(0.52, 0.27, pow(t, 0.6)) * (1.11 if posmod(i, 2) == 0 else 0.92))
	limb(pts, rs, "wood", 9, 0.16)
	var top := pts[38]
	mass(top + Vector3(0, 0.1, 0), Vector3(0.42, 0.55, 0.42), "bark", 0.3, 1.1, 0.0, 1.0, LEAF)
	_solid(foot + Vector3(0.2, 1.3, 0), Vector3(0.9, 2.6, 0.9))
	var ribs: Array[PackedVector3Array] = []
	for i in 30:
		var a := 2.4 * float(i)
		var up := lerpf(1.15, -0.35, float(i) / 29.0)
		ribs.append(h_frond(top + Vector3(0, 0.35 * up, 0), (_ring_pt(a, 1.0) + Vector3(0, up, 0)).normalized(), rr(3.5, 4.4), 0.42 + 0.15 * r(), lerpf(1.15, 0.8, float(i) / 29.0)))
	for k in 7:                                                                # dates, in their season
		var a := 0.9 * float(k)
		var q := top + _ring_pt(a, 0.62) - Vector3(0, 0.45, 0)
		bough(top, q, 0.03, 0.02, "orange", 4, 0.1, 2)
		for j in 9:
			mass(q + Vector3(rr(-0.13, 0.13), -0.05 - 0.055 * float(j), rr(-0.13, 0.13)), Vector3(0.055, 0.075, 0.055), "amber" if posmod(j, 3) != 0 else "needle", 0.1)
	var dyes := ["ochre", "blue", "red", "linen", "orange", "violet", "jade", "skyblue", "rose", "yolk", "cloth", "turquoise"]
	for i in 290:                                                              # the cords
		var rib := ribs[posmod(i * 7, 30)]
		var f := along(rib, rr(0.10, 0.86)) + Vector3(rr(-0.35, 0.35), 0, rr(-0.35, 0.35))
		var low := maxf(gy(f.x, f.z) + rr(2.2, 5.4), foot.y + 1.9)
		var l := f.y - low
		if l < 0.6:
			continue
		var role: String = dyes[posmod(i * 5 + int(r() * 3.0), 12)]
		var e := f + Vector3(rr(-0.06, 0.12), -l, rr(-0.06, 0.06))
		limb(PackedVector3Array([f, e]), PackedFloat32Array([0.014, 0.014]), role, 3)
		var kn := 1 + int(r() * 4.0)
		for k in kn:
			gem(f.lerp(e, 0.97 - 0.10 * float(k) - 0.05 * r()), 0.040, 0.050, role, false)
		leaf(e, Vector3(rr(-0.1, 0.1), -1, 0), 0.13, 0.055, Vector3(0, 0, 1), col(role, r()), col(role, r(), 1.1), 0.5)
	var s0 := top + Vector3(-0.75, -0.35, 0.95)                                  # the red silk, with its one knot
	bough(top + Vector3(0, 0.05, 0.1), s0, 0.05, 0.035, "wood", 5, 0.0, 1)
	var sl := PackedVector3Array()
	for k in 12:
		sl.append(s0 + Vector3(0.10 * sin(float(k) * 0.9), -0.36 * float(k), 0.05 * cos(float(k))))
	for a: float in [0.0, 1.3]:
		h_ribbon(sl, 0.13, "poppy", false, Vector3(sin(a), 0, cos(a)), 1.0, 1.1)
	mass(sl[6], Vector3(0.18, 0.15, 0.17), "poppy", 0.25, 1.15, 0.0, 1.0, STONE)
	for k in 8:
		leaf(sl[11], Vector3(rr(-0.35, 0.35), -1, rr(-0.35, 0.35)), 0.36, 0.05, Vector3(0, 0, 1), col("poppy", r()), col("red", r(), 1.2), 0.6)
	for k in 17:                                                               # pegs up the lean of it
		var t := 0.10 + 0.047 * float(k)
		var q := along(pts, t)
		var side := Vector3(0, 0, 1) if posmod(k, 2) == 0 else Vector3(-0.75, 0.25, 0.65)
		bough(q + side * 0.2, q + side * (lerpf(0.52, 0.30, t) + 0.30), 0.035, 0.028, "dead", 5, 0.04, 1)
	for k in 8:                                                                # the bench: tiled, a star's eight sides
		var a := TAU * (float(k) + 0.5) / 8.0
		var u := _ring_pt(a, 1.0)
		var ce := foot + u * 1.42
		ce.y = foot.y
		box(ce + Vector3(0, 0.21, 0), Vector3(0.52, 0.46, 1.16), "plaster", -a, 0.0, 0.0, 1.0, STONE)
		for j in 5:
			for i in 2:
				var off := Vector3(-0.135 + 0.27 * float(i), 0, -0.44 + 0.22 * float(j)).rotated(Vector3.UP, -a)
				box(ce + off + Vector3(0, 0.455, 0), Vector3(0.255, 0.035, 0.205), ["blue", "white", "turquoise", "yolk"][posmod(i * 2 + j + k, 4)], -a, 0.0, 0.0, 1.05, STONE)
			var q := ce + u * 0.265 + Vector3(0, 0, -0.44 + 0.22 * float(j)).rotated(Vector3.UP, -a)
			box(q + Vector3(0, 0.26, 0), Vector3(0.02, 0.20, 0.20), "skyblue" if posmod(j + k, 2) == 0 else "white", -a, 0.0, 0.0, 1.0, STONE)
		_solid(ce + Vector3(0, 0.25, 0), Vector3(0.55, 0.5, 1.2), -a)
	for q: Array in [[-1.55, -4.5, 0.48, 0.4], [-2.35, -3.65, 0.48, 1.4], [-3.6, -3.75, 0.48, -0.5], [1.6, -2.6, 0.02, -1.2], [2.0, -2.2, 0.02, 2.2], [1.2, -3.1, 0.02, 0.6], [2.7, -3.2, 0.02, -2.4], [-1.7, -2.1, 0.02, 0.9]]:
		h_dove(on(float(q[0]), float(q[1]), float(q[2])), float(q[3]))
	for q: Array in [[2.9, 3.4, -2.6, 1.2], [3.8, 4.4, -3.6, 0.9], [-3.9, 5.2, -2.4, -0.7]]:
		h_dove(Vector3(float(q[0]), float(q[1]), float(q[2])), float(q[3]), true)
	patch(0, -4.0, 6.6, 5.2, "sand", 0.025, 4, 32, 0.08, 0.95)
	tufts(-1.0, -5.5, 6.0, 4.0, 40, "palm", 0.34, "", 2.4)


# ------------------------------------------------------------------ obsidian_fields

## A blade of volcanic glass: `h` high, `rad` wide at the foot, its point off by `lean`. `warm`: how much fire lies on it from `from`.
func h_shard(o: Vector3, h: float, rad: float, lean: Vector3, warm := 0.0, from := Vector3.ZERO) -> void:
	var sides := 4 + int(r() * 2.0)
	var t0 := r() * TAU
	var ring := PackedVector3Array()
	var mid := PackedVector3Array()
	for k in sides:
		var a := t0 + TAU * (float(k) + rr(-0.25, 0.25)) / float(sides)
		ring.append(o + _ring_pt(a, rad * rr(0.75, 1.15)) - Vector3(0, 0.15, 0))
		mid.append(o + lean * 0.45 + _ring_pt(a + 0.12, rad * rr(0.55, 0.85)) + Vector3(0, h * rr(0.42, 0.62), 0))
	var tip := o + lean + Vector3(0, h, 0) + _ring_pt(t0, rad * 0.2)
	for k in sides:
		var k2 := posmod(k + 1, sides)
		for q: Array in [[ring[k], ring[k2], mid[k2]], [ring[k], mid[k2], mid[k]], [mid[k], mid[k2], tip]]:
			var a: Vector3 = q[0]
			var b: Vector3 = q[1]
			var d: Vector3 = q[2]
			var nm := (b - a).cross(d - a).normalized()
			if nm.dot((a + b + d) / 3.0 - (o + lean * 0.4 + Vector3(0, h * 0.35, 0))) < 0.0:
				nm = -nm
			var sheen := pow(r(), 2.2) * 0.38 + maxf(nm.y, 0.0) * 0.18
			var tone: Array[Color] = []
			for c0: Vector3 in [a, b, d]:
				var cc := h_mix("glassblack", H_IRON if r() < 0.6 else "icedeep", sheen, 1.0)
				if warm > 0.0:
					var to := from - c0
					cc = cc.lerp(col("ember", 0.9), clampf(warm * maxf(nm.dot(to.normalized()), 0.0) / (0.6 + to.length_squared() * 0.45), 0.0, 0.58))
				tone.append(cc)
			tri(a, b, d, nm, tone[0], tone[1], tone[2], Vector3.ZERO, STONE, Vector2.ZERO)


## The black glass: flat as water, standing up in a frozen flow. Someone is in it, and has not quite caught up.
func _black_mirror() -> void:
	const Z := -3.1
	const W := 3.5
	const H := 3.05
	var o := on(0, Z, 0.12)
	var edge := func(x: float) -> float: return H - 0.15 + 0.62 * absf(fposmod(x * 0.62 + 0.30, 1.0) - 0.62) + 0.30 * absf(fposmod(x * 1.7, 1.0) - 0.35)
	var seen := func(u: float, w: float) -> Color:
		var x := (u * 2.0 - 1.0) * W * 0.5
		var y := w * H
		var sky := h_mix("glassblack", "skyblue", lerpf(0.42, 0.14, smoothstep(0.35, 1.0, w)), 1.0)
		var cloud := smoothstep(0.50, 0.80, h_noise(x * 0.9 + 6.0 + y * 0.5, y * 3.4 + 2.0))
		sky = sky.lerp(col(H_SILVER, 0.3, 0.75), cloud * 0.34)
		sky = sky.lerp(col("orange", 0.4, 0.8), 0.34 * smoothstep(0.62, 0.36, w))
		var ridge := 0.98 + 0.10 * sin(x * 3.1) + 0.12 * absf(sin(x * 2.0 + 1.0))
		var cc := sky if y > ridge else h_mix("glassblack", H_IRON, 0.10 + 0.10 * h_noise(x * 5.0, y * 9.0), 1.0)
		cc.a = 1.0
		return cc
	var glass := func(u: float, w: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * W * 0.5
		return o + Vector3(x, float(edge.call(x)) * w, 0)
	h_sheet(glass, 46, 46, seen, 1.0)
	h_late(o + Vector3(0.24, 0.10, 0.010))
	_solid(o + Vector3(0, 1.4, -0.35), Vector3(W + 0.6, 3.0, 0.8))
	h_ribbon(PackedVector3Array([o + Vector3(-1.62, 2.55, 0.012), o + Vector3(-0.98, 3.0, 0.012)]), 0.05, H_SILVER, false, Vector3(0, 0, 1), 0.2)
	h_ribbon(PackedVector3Array([o + Vector3(-1.62, 2.30, 0.012), o + Vector3(-1.12, 2.68, 0.012)]), 0.022, H_SILVER, false, Vector3(0, 0, 1), 0.2)
	var seam := PackedVector3Array()                                            # the orange seam
	for k in 20:
		var x := lerpf(-2.35, 2.35, float(k) / 19.0)
		seam.append(on(x, Z + 0.16 + 0.07 * float(posmod(k, 2)) + rr(-0.04, 0.04), 0.10))
	h_ribbon(seam, 0.17, "ember", true, Vector3(0, 0.9, 0.45), 0.5)
	h_ribbon(seam, 0.06, "flame", true, Vector3(0, 0.85, 0.5), 0.5)
	h_sheet(func(u: float, w: float) -> Vector3: return o + Vector3((u * 2.0 - 1.0) * W * 0.5, 0.42 * w, 0.006), 16, 2, func(u: float, w: float) -> Color: return h_mix("glassblack", "ember", 0.5 * pow(1.0 - w, 2.0) * lerpf(0.6, 1.0, h_noise(u * 16.0, 1.0)), 1.0), 1.0)
	for i in 30:                                                               # the flow, jagged round it and behind
		var a := PI * (float(i) + r()) / 30.0
		var side := cos(a)
		var d := rr(0.0, 1.0)
		var q := on(side * (2.25 + 2.9 * d), Z - 0.35 - sin(a) * (0.35 + 2.4 * d) + (0.9 * d if absf(side) > 0.8 else 0.0))
		h_shard(q, rr(1.5, 3.9) * (1.12 - 0.62 * d), rr(0.38, 0.72), Vector3(side * rr(0.15, 1.0), 0, -rr(0.0, 0.6)), 0.42, on(clampf(q.x, -1.6, 1.6), Z + 0.2, 0.1))
	for i in 24:                                                               # broken plates of it over the ground
		var a := rr(0.0, TAU)
		var px := cos(a) * rr(1.6, 5.4)
		var pz := -1.6 + sin(a) * rr(1.5, 3.4)
		if absf(px) < 0.9 and pz > -1.8 or (absf(px) < 1.9 and pz < -2.4):
			continue
		if posmod(i, 3) == 0:
			h_shard(on(px, pz), rr(0.25, 0.7), rr(0.15, 0.32), Vector3(rr(-0.2, 0.2), 0, rr(-0.2, 0.2)))
		else:
			mass(on(px, pz, 0.02), Vector3(rr(0.35, 0.8), 0.09, rr(0.3, 0.6)), "glassblack", 0.35, 1.6, 0.0, 1.0, LEAF)
	patch(0, -1.4, 5.6, 4.0, "cinder", 0.02, 4, 32, 0.12, 0.8)
	var lg := on(2.05, -2.35)                                                   # the ledge, the bowl, the razor
	h_shard(lg + Vector3(0.35, 0, -0.35), 1.7, 0.45, Vector3(0.25, 0, -0.1))
	box(lg + Vector3(0, 0.46, 0), Vector3(0.86, 0.94, 0.52), "glassblack", 0.25, 0.0, 0.0, 1.5, STONE)
	box(lg + Vector3(0, 0.955, 0), Vector3(0.98, 0.07, 0.62), H_IRON, 0.25, 0.0, 0.0, 0.7, STONE)
	_solid(lg + Vector3(0, 0.5, 0), Vector3(0.95, 1.0, 0.6), 0.25)
	lathe(lg + Vector3(-0.20, 0.99, 0.02), PackedVector2Array([Vector2(0.07, 0), Vector2(0.09, 0.02), Vector2(0.155, 0.10), Vector2(0.165, 0.13), Vector2(0.145, 0.13), Vector2(0.06, 0.035), Vector2(0, 0.03)]), "cream", 12)
	_put(lg + Vector3(0.17, 1.005, 0.08), 0.35, func() -> void:
		box(Vector3(-0.09, 0.012, 0), Vector3(0.18, 0.022, 0.030), "bone", 0.0, 0.0, 0.0, 1.05)
		box(Vector3(0.09, 0.012, -0.045), Vector3(0.19, 0.007, 0.048), H_SILVER, 0.45, 0.0, 0.0, 1.25, STONE)
		gem(Vector3(0, 0.022, 0), 0.012, 0.012, H_BRASS, false))
	bough(lg + Vector3(0.02, 1.0, 0.17), lg + Vector3(0.10, 1.02, 0.20), 0.018, 0.020, "wood", 5, 0.0, 1)
	mass(lg + Vector3(0.13, 1.025, 0.21), Vector3(0.035, 0.022, 0.024), "cream", 0.2)
	cloth(lg + Vector3(-0.40, 0.995, 0.24), lg + Vector3(-0.16, 0.995, 0.30), lg + Vector3(-0.17, 0.62, 0.36), lg + Vector3(-0.41, 0.66, 0.30), "linen", 0.02, 3)


## One of her pots: t 0 a seed in bare earth, 0.6 in full flower, 1 a brown stalk.
func h_pot(o: Vector3, t: float, flower: String, fire: Vector3) -> void:
	var s := rr(0.95, 1.30)
	var to := (fire - o)
	to.y = 0.0
	var u := to.normalized()
	lathe(o, PackedVector2Array([Vector2(0.105, 0), Vector2(0.150, 0.18), Vector2(0.175, 0.19), Vector2(0.175, 0.25), Vector2(0.145, 0.25), Vector2(0.135, 0.215), Vector2(0, 0.215)]) if s > 1.0 else
		PackedVector2Array([Vector2(0.09, 0), Vector2(0.155, 0.10), Vector2(0.145, 0.20), Vector2(0.165, 0.24), Vector2(0.14, 0.24), Vector2(0.13, 0.21), Vector2(0, 0.21)]), ["clay", "clayrose", "tile"][int(r() * 2.99)], 10, STONE, false, 1.05)
	lathe(o + Vector3(0, 0.218, 0), PackedVector2Array([Vector2(0.135, 0), Vector2(0, 0.02)]), "earth", 10, STONE, false, 0.75)
	var side := u.cross(Vector3.UP)                                              # the fire on its near cheek
	for k in 3:
		var b := (u + side * (float(k) - 1.0) * 0.45).normalized()
		var b1 := (u + side * (float(k) - 1.5) * 0.45).normalized()
		var b2 := (u + side * (float(k) - 0.5) * 0.45).normalized()
		quad(o + b1 * 0.122 + Vector3(0, 0.02, 0), o + b2 * 0.122 + Vector3(0, 0.02, 0), o + b2 * 0.172 + Vector3(0, 0.17, 0), o + b1 * 0.172 + Vector3(0, 0.17, 0), b, h_mix("ember", "clay", 0.45, 0.8), STONE, true, true)
	var e := o + Vector3(0, 0.22, 0)
	if t < 0.12:
		return
	if t < 0.30:                                                               # up overnight
		for k in 2 + int(t * 14.0):
			var a := 2.4 * float(k)
			leaf(e + Vector3(0, 0.03 * float(k), 0), _ring_pt(a, 1.0) + Vector3(0, 0.9, 0), 0.10 + 0.35 * t, 0.06, Vector3.UP, col("palm", r(), 1.0), col("palm", r(), 1.3), 0.1)
		return
	var age := clampf((t - 0.68) / 0.32, 0.0, 1.0)                               # 0 in flower, 1 dead
	var h := lerpf(0.34, 0.84, smoothstep(0.28, 0.55, t)) * s
	var bend := Vector3(rr(-0.06, 0.06), 0, rr(-0.06, 0.06)) + _ring_pt(rr(0.0, TAU), 0.24 * age)
	var top := e + Vector3(0, h * (1.0 - 0.30 * age), 0) + bend
	var green := "palm" if age < 0.35 else ("drygrass" if age < 0.75 else "bark")
	var st := PackedVector3Array([e, e + Vector3(0, h * 0.6, 0) + bend * 0.2, top + Vector3(0, 0.05 * age, 0) - bend * 0.25, top - Vector3(0, 0.16 * age, 0)])
	limb(st, PackedFloat32Array([0.018, 0.014, 0.012, 0.010]), green, 4)
	for k in 7:
		var f := along(st, 0.10 + 0.085 * float(k))
		leaf(f, _ring_pt(2.4 * float(k), 1.0) + Vector3(0, 0.55 - 1.9 * age, 0), 0.26 - 0.015 * float(k), 0.095 * (1.0 - 0.45 * age), Vector3.UP, col(green, r(), 0.8), col(green, r(), 1.15), 0.15)
	if t < 0.44:                                                               # in bud
		gem(st[3] + Vector3(0, 0.05, 0), 0.040, 0.075, flower, false)
		return
	var full := smoothstep(0.42, 0.56, t)
	var fc := flower if age < 0.70 else "needle"
	var hd := st[3]
	for ring in 2:
		for k in 9:
			var a := TAU * (float(k) + 0.5 * float(ring)) / 9.0
			if age > 0.3 and r() < age * 0.7:                                       # its petals are on the ground
				leaf(on(o.x + rr(-0.3, 0.3), o.z + rr(-0.3, 0.3), 0.06), Vector3(rr(-1, 1), 0.05, rr(-1, 1)), 0.09, 0.06, Vector3.UP, col(fc, r(), 0.9), col(fc, r(), 0.9), 0.0)
				continue
			leaf(hd, (_ring_pt(a, 1.0) + u * 0.12 + Vector3(0, 0.25 + 0.6 * float(ring) - 1.7 * age, 0)), 0.24 * full * (1.0 - 0.25 * age), 0.12 * full, Vector3.UP, col(fc, r(), 0.85), col(fc, r(), 1.2), 0.15)
	mass(hd + Vector3(0, 0.02, 0), Vector3(0.060, 0.045, 0.060) * full, "yolk" if age < 0.5 else "bark", 0.2)
	for k in 5:                                                                # and red light under the petals
		var a := TAU * float(k) / 5.0
		if age < 0.4:
			leaf(hd - Vector3(0, 0.022, 0), _ring_pt(a, 1.0) + Vector3(0, 0.10, 0), 0.10, 0.05, Vector3.DOWN, col("ember", r(), 0.8), col("ember", r(), 0.65), 0.15, 1.0, true)


## Her nursery: one warm crack in all that glass, and round it every age a flower has.
func _ember_nursery() -> void:
	const CZ := -2.55
	var fire := on(0, CZ, 0.25)
	patch(0, -2.2, 5.6, 4.6, "glassblack", 0.02, 4, 30, 0.10, 1.5)
	for i in 26:                                                               # plates of glass, tilted up at the crack
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / 26.0
		var d := 1.0 if posmod(i, 2) == 0 else rr(1.6, 1.9)
		var q := on(cos(a) * (0.75 + 1.05 * d), CZ + sin(a) * (0.12 + 0.62 * d), 0.03)
		mass(q, Vector3(rr(0.30, 0.52), 0.075, rr(0.24, 0.40)), "glassblack", 0.4, 1.7, 0.0, 1.0, LEAF)
	var wide := func(x: float) -> float: return maxf(0.17 * pow(maxf(1.0 - pow(absf(x) / 0.98, 2.2), 0.0), 0.7) * 1.4 + 0.035 * sin(x * 23.0) * (1.0 - absf(x)), 0.004)
	var mid := func(x: float) -> float: return 0.12 * sin(x * 3.4) + 0.05 * sin(x * 11.0)
	for lay: Array in [[1.0, 0.115, "ember", 0.55], [0.74, 0.125, "ember", 1.0], [0.36, 0.135, "flame", 1.0]]:         # the fissure: red, orange, white-gold
		h_sheet(func(u: float, w: float) -> Vector3:
			var x := (u * 2.0 - 1.0) * 0.98 * lerpf(0.86, 1.0, float(lay[0]))
			return on(x, CZ + float(mid.call(x)) + (w * 2.0 - 1.0) * float(wide.call(x)) * float(lay[0]), float(lay[1]))
			, 26, 2, func(u: float, w: float) -> Color: return col(String(lay[2]), h_noise(u * 13.0, w * 2.0), float(lay[3])), -1.0, STONE, true, true)
	for e: float in [-1.0, 1.0]:                                               # its lips
		for k in 13:
			var x := lerpf(-1.02, 1.02, float(k) / 12.0)
			var q := on(x, CZ + float(mid.call(x)) + e * (float(wide.call(x)) + 0.09), 0.09)
			h_shard(q, rr(0.10, 0.24), rr(0.07, 0.13), Vector3(rr(-0.05, 0.05), 0, e * 0.06), 0.9, on(x, CZ, 0.2))
	var tints := ["poppy", "yolk", "violet", "white", "orange", "skyblue", "pink", H_GOLD]
	for i in 20:                                                               # twenty pots, a life in a ring
		var a := PI * 0.5 + TAU * (float(i) + 0.5) / 20.0
		var q := on(cos(a) * 2.25, CZ + sin(a) * 1.42, 0.06)
		h_pot(q, float(i) / 19.0, tints[posmod(i * 3, 8)], fire)
	for i in 26:                                                               # sparks and heat going up
		var t := r()
		gem(fire + Vector3(rr(-0.8, 0.8) * (1.0 - 0.4 * t), 0.1 + 1.9 * t * t, rr(-0.12, 0.12)), rr(0.008, 0.017), 0.022, "ember" if t > 0.4 else "flame", true)
	for i in 19:                                                               # the cold glass standing round, with its back to the wind
		var a := PI * (1.0 + (float(i) + 0.5) / 19.0)
		var d := rr(1.0, 1.25) * (1.0 if posmod(i, 2) == 0 else 1.28)
		var q := on(cos(a) * 3.35 * d, CZ + 0.15 + sin(a) * 2.35 * d)
		h_shard(q, rr(0.9, 1.7) + 1.35 * pow(-sin(a), 2.0) * (1.0 if posmod(i, 2) == 0 else 0.7), rr(0.30, 0.50), Vector3(cos(a), 0, sin(a)) * rr(0.25, 0.7), 1.25, fire + Vector3(0, 0.2, 0))
		_solid(q + Vector3(0, 0.6, 0), Vector3(0.7, 1.6, 0.7))
	_put(on(-1.55, -0.45, 0.03), 0.5, func() -> void:                            # tomorrow's: a basket, a pot, a paper of seed, her can
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.17, 0), Vector2(0.23, 0.14), Vector2(0.25, 0.17), Vector2(0.21, 0.17), Vector2(0, 0.10)]), "straw", 10)
		for k in 9:
			var a := PI * float(k) / 9.0
			var a2 := PI * float(k + 1) / 9.0
			bough(Vector3(cos(a) * 0.23, 0.15 + sin(a) * 0.24, 0), Vector3(cos(a2) * 0.23, 0.15 + sin(a2) * 0.24, 0), 0.016, 0.016, "straw", 4, 0.0, 1)
		for k in 3:
			box(Vector3(-0.09 + 0.09 * float(k), 0.19, 0.02), Vector3(0.075, 0.11, 0.015), "linen", 0.2 * float(k), 0.1, -0.3)
			gem(Vector3(-0.09 + 0.09 * float(k), 0.20, 0.035), 0.016, 0.018, ["poppy", "yolk", "violet"][k], false))
	_put(on(1.75, -0.55, 0.03), -0.6, func() -> void:
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.24), Vector2(0.10, 0.29), Vector2(0.07, 0.29), Vector2(0, 0.24)]), "verdigris", 10)
		limb(PackedVector3Array([Vector3(0.13, 0.07, 0), Vector3(0.28, 0.20, 0), Vector3(0.38, 0.33, 0)]), PackedFloat32Array([0.030, 0.022, 0.020]), "verdigris", 6)
		lathe(Vector3(0.39, 0.33, 0), PackedVector2Array([Vector2(0.02, 0), Vector2(0.055, 0.035), Vector2(0, 0.04)]), H_BRASS, 8)
		limb(PackedVector3Array([Vector3(-0.13, 0.08, 0), Vector3(-0.27, 0.16, 0), Vector3(-0.22, 0.32, 0), Vector3(-0.06, 0.30, 0)]), PackedFloat32Array([0.016, 0.018, 0.018, 0.016]), "verdigris", 5))


## The one in the glass: a man seen flat and dark, his shoulder to us, his head already turned away.
func h_late(o: Vector3) -> void:
	var dim := h_mix("glassblack", "feather", 0.20, 0.8)
	var pale := h_mix("glassblack", "skin", 0.38, 0.85)
	var disc := func(c0: Vector3, rx: float, ry: float, lean: float, cc: Color) -> void:
		for k in 14:
			var a := TAU * float(k) / 14.0
			var a2 := TAU * float(k + 1) / 14.0
			h_face(c0, c0 + Vector3(cos(a) * rx, sin(a) * ry, 0).rotated(Vector3.BACK, lean), c0 + Vector3(cos(a2) * rx, sin(a2) * ry, 0).rotated(Vector3.BACK, lean), cc, cc, cc)
	var strip := func(ps: Array, ws: Array, cc: Color) -> void:
		for i in ps.size() - 1:
			var p0: Vector2 = ps[i]
			var p1: Vector2 = ps[i + 1]
			var side := Vector2(-(p1 - p0).y, (p1 - p0).x).normalized()
			var a := p0 - side * float(ws[i])
			var b := p0 + side * float(ws[i])
			var d := p1 + side * float(ws[i + 1])
			var e := p1 - side * float(ws[i + 1])
			quad(o + Vector3(a.x, a.y, 0), o + Vector3(b.x, b.y, 0), o + Vector3(d.x, d.y, 0), o + Vector3(e.x, e.y, 0), Vector3.BACK, cc, STONE)
	strip.call([Vector2(-0.12, 0.0), Vector2(-0.10, 0.45), Vector2(-0.07, 0.90)], [0.055, 0.065, 0.10], dim)
	strip.call([Vector2(0.17, 0.0), Vector2(0.11, 0.45), Vector2(0.07, 0.90)], [0.055, 0.065, 0.10], dim)
	strip.call([Vector2(0.0, 0.72), Vector2(0.0, 1.02), Vector2(0.01, 1.32), Vector2(0.02, 1.44), Vector2(0.03, 1.53)], [0.19, 0.155, 0.215, 0.18, 0.06], dim)
	strip.call([Vector2(-0.18, 1.38), Vector2(-0.29, 1.12), Vector2(-0.20, 0.88)], [0.055, 0.05, 0.035], dim)
	strip.call([Vector2(0.20, 1.38), Vector2(0.36, 1.22), Vector2(0.22, 1.46)], [0.055, 0.045, 0.035], dim)
	disc.call(o + Vector3(0.045, 1.655, 0.001), 0.095, 0.125, -0.12, pale)
	disc.call(o + Vector3(0.018, 1.695, 0.002), 0.105, 0.105, 0.2, dim)
	disc.call(o + Vector3(0.21, 1.49, 0.002), 0.035, 0.04, 0.0, pale)
	strip.call([Vector2(0.20, 1.50), Vector2(0.11, 1.60)], [0.014, 0.010], h_mix("glassblack", H_SILVER, 0.8))
