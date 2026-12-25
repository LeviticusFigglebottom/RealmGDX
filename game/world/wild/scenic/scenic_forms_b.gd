extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, second hand (desert_dunes to obsidian_fields): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["singing_slope", "butter_hole", "post_office", "the_waltz", "ladder_tree", "frog_choir", "needle_bridge", "upside_down_boat",  # theme-lint: ok (place ids of data/surfacing/scenic.json)
	"stilt_shrine", "kings_picnic", "sharing_stone", "palm_of_debts", "ember_nursery"]  # theme-lint: ok (place ids of data/surfacing/scenic.json)
# the metals among the palette's roles, named once
const H_IRON := "iron"        # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_GOLD := "gold"        # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_BRASS := "brass"      # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_BRONZE := "bronze"    # theme-lint: ok (a colour role's id in scenic_palette.json)
const H_SILVER := "silver"    # theme-lint: ok (a colour role's id in scenic_palette.json)


# ------------------------------------------------------------------ this hand's own tools

## A surface `at(u, v)` over the unit square in nu x nv facets, coloured at its corners by `paint(u, v)`; `side` -1 turns its face.
func h_sheet(at: Callable, nu: int, nv: int, paint: Callable, side := 1.0, kind := STONE, lit := false, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	var ps := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_sheet:19")
	var cs := PackedColorArray()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_sheet:20")
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / float(nu)
			var w := float(j) / float(nv)
			var q: Vector3 = at.call(u, w)
			var cc: Color = paint.call(u, w)
			ps.append(q)
			cs.append(cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_sheet:28")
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
	var zzt := Time.get_ticks_usec()
	return q


func h_face(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color, side := 1.0, kind := STONE, lit := false, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	var nm := (b - a).cross(d - a) * side
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_face:45")
	if nm.length() < 1e-7:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_face:47")
	tri(a, b, d, nm.normalized(), ca, cb, cd, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


## A smooth noise over the plane, 0..1.
func h_noise(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var i := floorf(x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:53")
	var j := floorf(z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:54")
	var fx := smoothstep(0.0, 1.0, x - i)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:55")
	var fz := smoothstep(0.0, 1.0, z - j)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:56")
	var a := lerpf(VoxelVolume.hash3(int(i), int(j), sd + 61), VoxelVolume.hash3(int(i) + 1, int(j), sd + 61), fx)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:57")
	var b := lerpf(VoxelVolume.hash3(int(i), int(j) + 1, sd + 61), VoxelVolume.hash3(int(i) + 1, int(j) + 1, sd + 61), fx)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_noise:58")
	return lerpf(a, b, fz)


## A role's middle shade mixed towards another's.
func h_mix(a: String, b: String, t: float, k := 1.0) -> Color:
	var zzt := Time.get_ticks_usec()
	return col(a, 0.5, k).lerp(col(b, 0.5, k), clampf(t, 0.0, 1.0))


## A flat strip along `pts`, `w` wide (threads, seams, streaks): lies with its face up when `up` says so.
func h_ribbon(pts: PackedVector3Array, w: float, role: String, lit := false, up := Vector3.UP, taper := 1.0, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var last := float(pts.size() - 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_ribbon:69")
	for i in pts.size() - 1:
		var s := (pts[i + 1] - pts[i]).cross(up).normalized() * w * 0.5
		var k0 := lerpf(1.0, taper, float(i) / last)
		var k1 := lerpf(1.0, taper, float(i + 1) / last)
		var cc := col(role, r(), tone)
		quad(pts[i] - s * k0, pts[i] + s * k0, pts[i + 1] + s * k1, pts[i + 1] - s * k1, up, cc, STONE, lit, true)


## Water whose level is the highest ground under it, with a bank that runs out onto the ground. Returns the level.
func h_tarn(x: float, z: float, rx: float, rz: float, bank: String, up := 0.06, wide := 1.2, high := 0.12) -> float:
	var zzt := Time.get_ticks_usec()
	var y := gy(x, z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tarn:80")
	for i in 16:
		var a := TAU * float(i) / 16.0
		y = maxf(y, gy(x + cos(a) * rx, z + sin(a) * rz))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tarn:83")
	y = minf(y, gy(x, z) + 0.9) + up
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tarn:84")
	pool(Vector3(x, y, z), rx * 0.95, rz * 0.95, 0.0, 34)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tarn:85")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tarn:95")
	return y


## Rushes or reeds standing out of water or ground round (x, z) at the height y.
func h_rushes(x: float, y: float, z: float, rad: float, count: int, high: float, role := "reed") -> void:
	var zzt := Time.get_ticks_usec()
	for i in count:
		var o := Vector3(x + rr(-rad, rad), y - 0.05, z + rr(-rad, rad))
		var h := high * rr(0.6, 1.15)
		leaf(o, Vector3(rr(-0.2, 0.2), 1.0, rr(-0.2, 0.2)), h, 0.045, Vector3(0, 0.5, 1), col(role, r(), 0.65), col(role, r(), 1.15), 0.7)
		if posmod(i, 5) == 0:
			bough(o, o + Vector3(0.03, h * 1.02, 0), 0.010, 0.008, role, 3, 0.0, 1)
			limb(PackedVector3Array([o + Vector3(0.03, h * 1.02, 0), o + Vector3(0.04, h * 1.02 + 0.2, 0)]), PackedFloat32Array([0.032, 0.028]), "bark", 5)


## An iron lantern hanging from `o`: ring, cap, four bars, a foot, and its light.
func h_lantern(o: Vector3, s: float, glows := "flame", burning := true) -> void:
	var zzt := Time.get_ticks_usec()
	bough(o, o - Vector3(0, 0.12 * s, 0), 0.015 * s, 0.015 * s, H_IRON, 3, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_lantern:112")
	lathe(o - Vector3(0, 0.34 * s, 0), PackedVector2Array([Vector2(0.21, 0.0) * s, Vector2(0.15, 0.09) * s, Vector2(0.06, 0.16) * s, Vector2(0.03, 0.24) * s]), H_IRON, 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_lantern:113")
	for k in 6:
		var q := _ring_pt(TAU * float(k) / 6.0, 0.14 * s)
		box(o + q - Vector3(0, 0.53 * s, 0), Vector3(0.022, 0.40, 0.022) * s, H_IRON)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_lantern:116")
	lathe(o - Vector3(0, 0.80 * s, 0), PackedVector2Array([Vector2(0.05, 0.0) * s, Vector2(0.18, 0.04) * s, Vector2(0.17, 0.09) * s, Vector2(0.0, 0.09) * s]), H_IRON, 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_lantern:117")
	if burning:
		light(o - Vector3(0, 0.52 * s, 0), 0.10 * s, glows)


## Sand in low wind ripples round (x, z), dying out at its rim.
func h_ripples(x: float, z: float, rx: float, rz: float, step := 0.55, high := 0.07) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var w := maxf(1.0 - s * s, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dune_crest:138")
	return Vector3(15.5 * s, 7.8 * pow(w, 0.85), -11.2 + 14.5 * s * s + 0.45 * sin(s * 6.0) * w)


func h_dune_lee(s: float, t: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var o := h_dune_crest(s)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dune_lee:143")
	var d := Vector3(-s * 0.9, 0, 1).normalized() * (o.y * 1.34 + 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dune_lee:144")
	var q := o + d * t
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dune_lee:145")
	return on(q.x, q.z, o.y * pow(1.0 - t, 1.12) - 0.04 * t)


## The dune that booms: a crescent with its arms round him, a razor edge, its steep side in ripples and one long slide.
func _singing_slope() -> void:
	var zzt := Time.get_ticks_usec()
	h_sheet(func(u: float, w: float) -> Vector3:
		var q := h_dune_lee(u * 2.0 - 1.0, w)
		var k := sin(PI * w) * sin(PI * u) * smoothstep(0.03, 0.09, absf(u - 0.575 + 0.03 * w))
		return q + Vector3(0, 0.10 * k * sin(w * 78.0 + 2.2 * sin(u * 13.0)), 0)
		, 40, 48, func(u: float, w: float) -> Color:
			var rip := 0.5 + 0.5 * sin(w * 78.0 + 2.2 * sin(u * 13.0) + 0.9)
			return h_mix("sand", "violet", 0.38 * smoothstep(0.50, 0.95, u) * (1.0 - 0.4 * w), lerpf(0.84, 1.08, rip)), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:157")
	h_sheet(func(u: float, w: float) -> Vector3:
		var s := u * 2.0 - 1.0
		var o := h_dune_crest(s)
		var q := o + Vector3(s * 0.7, 0, -1).normalized() * (2.0 + o.y * 1.55) * w
		return on(q.x, q.z, o.y * pow(0.5 + 0.5 * cos(PI * w), 0.9) - 0.05 * w)
		, 40, 12, func(u: float, w: float) -> Color: return h_mix("sand", "cream", 0.55 * (1.0 - w) * h_noise(u * 8.0, w * 3.0) + 0.2, 1.05))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:163")
	h_sheet(func(u: float, w: float) -> Vector3:                              # the slide: a trough with its two banks, a heap at the foot
		var a := u * 2.0 - 1.0
		var s := 0.16 - 0.06 * w + 0.012 * sin(w * 9.0)
		var q := h_dune_lee(s, lerpf(0.015, 0.94, w)) + Vector3(a * lerpf(0.42, 0.72, w), 0, 0)
		var lip := 1.0 - absf(absf(a) - 0.66) / 0.34
		return q + Vector3(0, 0.12 + 0.20 * lip * minf(w * 6.0, 1.0) + 0.45 * smoothstep(0.86, 1.0, w) * (1.0 - a * a), 0)
		, 6, 34, func(u: float, w: float) -> Color: return h_mix("sand", "ochre", 0.45 * (1.0 - absf(u * 2.0 - 1.0)), lerpf(0.80, 1.12, absf(u * 2.0 - 1.0))), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:170")
	for i in 150:                                                             # sand smoking off the edge, grain by grain
		var o := h_dune_crest(rr(-0.85, 0.85))
		var t := r() * r()
		gem(on(o.x + 1.2 * t, o.z + 2.2 * t, o.y + 0.05 + 0.75 * t * r() - 0.9 * t), rr(0.02, 0.045), 0.02, "sand", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:174")
	var edge := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:175")
	for i in 41:
		var o := h_dune_crest(lerpf(-0.97, 0.97, float(i) / 40.0))
		edge.append(on(o.x, o.z, o.y + 0.02))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:178")
	h_ribbon(edge, 0.16, "cream", false, Vector3(0, 1, 0.3), 1.0, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:179")
	h_ripples(0.0, 2.4, 8.5, 3.6, 0.6, 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:180")
	for k in 9:                                                               # one line of steps, to the foot and no further
		patch(-0.9 + 0.11 * float(k) + 0.16 * float(posmod(k, 2)), 4.6 - 0.52 * float(k), 0.09, 0.15, "ochre", 0.10, 1, 7, 0.1, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _singing_slope:182")
	for x: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		var o := h_dune_crest(x / 15.5)
		_solid(on(x, o.z - 1.0, o.y * 0.35), Vector3(4.6, o.y * 0.8, o.y * 0.9))


# ------------------------------------------------------------------ fen

## A boat's hull along x, planked in strakes; up 1: afloat, its keel at o; -1: keel up, its rim at o. l long, b half its beam, d deep.
func h_hull(o: Vector3, l: float, b: float, d: float, up: float, role: String, strakes := 6, tilt := 0.0, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var bs := Basis(Vector3.BACK, tilt)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:192")
	var f := func(u: float, s: float, out: float) -> Vector3:
		var w := b * pow(maxf(sin(PI * clampf(u, 0.0, 1.0)), 0.0), 0.62)
		var keel := d * 0.30 * pow(absf(u * 2.0 - 1.0), 3.0)
		var hh := lerpf(keel, d * (1.0 + 0.12 * pow(absf(u * 2.0 - 1.0), 2.0) * (1.0 if up > 0.0 else 0.0)), pow(absf(s), 1.55))
		var x := (u - 0.5) * l * lerpf(0.93, 1.0, absf(s))
		return o + bs * Vector3(x, hh if up > 0.0 else d - hh, signf(s) * (w * pow(sin(absf(s) * PI * 0.5), 0.75) + out * minf(w * 4.0, 1.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:198")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:223")
	var spine := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:224")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:225")
	for i in 13:
		spine.append(f.call(float(i) / 12.0, 0.0, 0.0))
		rs.append(0.075)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_hull:228")
	limb(spine, rs, role, 4)


## A lily's leaf with its notch, its rim turned up when `rim` says so.
func h_pad(o: Vector3, s: float, role := "lily", tone := 1.0, rim := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	var t0 := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pad:234")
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
	var zzt := Time.get_ticks_usec()
	const CZ := -2.7
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:247")
	var base := gy(0.0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:248")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:260")
	pool(Vector3(0, base + 0.15, CZ), 1.56, 1.36, 0.02, 30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:261")
	patch(0, CZ, 1.5, 1.3, "tar", 0.10, 2, 20, 0.0, 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:262")
	for i in 34:                                                               # hummocks at its lip
		var a := TAU * float(i) / 34.0 + rr(-0.06, 0.06)
		var q := rr(0.13, 0.27)
		mass(on(cos(a) * 1.68, CZ + sin(a) * 1.40, 0.22), Vector3(q, q * 0.62, q), ["ochre", "moss", "ochre", "blood"][posmod(i * 7, 4)], 0.35, 1.05, 0.0, 1.0, LEAF)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:266")
	for i in 20:
		var a := TAU * (float(i) + rr(-0.25, 0.25)) / 20.0
		var o := on(cos(a) * 2.02, CZ + sin(a) * 1.72, 0.12)
		var old := posmod(i, 4) == 1
		var top := o + _ring_pt(a, rr(0.05, 0.16)) + Vector3(0, rr(0.62, 0.85) * (0.75 if old else 1.0), 0)
		limb(PackedVector3Array([o - Vector3(0, 0.15, 0), top]), PackedFloat32Array([0.045, 0.052]), "dead" if old else ["wood", "plank", "bark"][posmod(i, 3)], 6, 0.2)
		limb(PackedVector3Array([top - Vector3(0, 0.13, 0), top - Vector3(0, 0.07, 0)]), PackedFloat32Array([0.066, 0.066]), "tar", 6)
		var down := Vector3(cos(a + 0.15) * rr(0.85, 1.2), base + 0.13, CZ + sin(a + 0.15) * rr(0.75, 1.0))
		rope(top - Vector3(0, 0.10, 0), down, 0.07, 0.013, "tar", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:275")
	var b := on(2.45, CZ + 1.15, 0.0)                                           # the ladle on its post
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:276")
	limb(PackedVector3Array([b - Vector3(0, 0.2, 0), b + Vector3(0.05, 0.8, 0), b + Vector3(0.02, 1.62, 0)]), PackedFloat32Array([0.085, 0.07, 0.06]), "dead", 6, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:277")
	bough(b + Vector3(0.02, 1.42, 0.02), b + Vector3(0.0, 1.40, 0.18), 0.018, 0.018, "wood", 4, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:278")
	bough(b + Vector3(0.0, 1.44, 0.13), b + Vector3(-0.05, 0.92, 0.13), 0.020, 0.024, "wood", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:279")
	_put(b + Vector3(-0.06, 0.82, 0.14), 0.0, func() -> void: lathe(Vector3(0, -0.09, 0), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.03), Vector2(0.125, 0.12), Vector2(0.105, 0.12), Vector2(0.0, 0.05)]), "wood", 9, WOOD))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:280")
	_solid(b + Vector3(0, 0.8, 0), Vector3(0.25, 1.6, 0.25))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:281")
	var t := on(-1.75, CZ + 1.55, 0.26)                                         # one crock drawn up, its butter in it
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:282")
	lathe(t, PackedVector2Array([Vector2(0.13, 0), Vector2(0.17, 0.12), Vector2(0.15, 0.24), Vector2(0.13, 0.26), Vector2(0.12, 0.22), Vector2(0.0, 0.22)]), "plank", 9, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:283")
	mass(t + Vector3(0, 0.23, 0), Vector3(0.115, 0.075, 0.115), "yolk", 0.2, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:284")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _butter_hole:296")
	tufts(0, CZ, 5.6, 4.8, 60, "drygrass", 0.34, "", 2.5)


# ------------------------------------------------------------------ fungal_forest

## One great cap from its stem's foot: `h` to the rim, `rad` wide. Its lamellae hold the light.
func h_great_cap(o: Vector3, h: float, rad: float, lean: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var top := o + lean + Vector3(0, h, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:304")
	limb(PackedVector3Array([o - Vector3(0, 0.1, 0), o + Vector3(0, h * 0.12, 0), o + lean * 0.35 + Vector3(0, h * 0.5, 0), top + Vector3(0, 0.05, 0)]),
		PackedFloat32Array([rad * 0.30, rad * 0.21, rad * 0.145, rad * 0.17]), "mushstem", 10, 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:306")
	lathe(o + lean * 0.62 + Vector3(0, h * 0.70, 0), PackedVector2Array([Vector2(rad * 0.33, -0.10), Vector2(rad * 0.24, 0.0), Vector2(rad * 0.13, 0.05)]), "mushstem", 10, STONE, false, 1.05, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:307")
	lathe(top, PackedVector2Array([Vector2(rad * 0.90, -0.10 * rad), Vector2(rad, -0.03 * rad), Vector2(rad * 0.99, 0.10 * rad), Vector2(rad * 0.88, 0.28 * rad), Vector2(rad * 0.66, 0.44 * rad), Vector2(rad * 0.38, 0.55 * rad), Vector2(rad * 0.12, 0.62 * rad), Vector2(0, 0.62 * rad)]), "teal", 18, STONE, false, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:308")
	var n_fins := 26
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:309")
	for k in n_fins:                                                            # the lamellae
		var a := TAU * float(k) / float(n_fins)
		var u := _ring_pt(a, 1.0)
		var cc := col("tealglow", r(), rr(0.55, 0.85))
		quad(top + u * rad * 0.16 + Vector3(0, -0.02, 0), top + u * rad * 0.90 + Vector3(0, -0.10 * rad, 0), top + u * rad * 0.90 + Vector3(0, 0.03 * rad, 0), top + u * rad * 0.16 + Vector3(0, 0.17 * rad, 0), u.cross(Vector3.UP), cc, STONE, true, true)
		var a2 := TAU * float(k + 1) / float(n_fins)
		var u2 := _ring_pt(a2, 1.0)
		var dk := h_mix("teal", "tealglow", 0.35, 0.7)
		quad(top + u * rad * 0.14 + Vector3(0, 0.16 * rad, 0), top + u2 * rad * 0.14 + Vector3(0, 0.16 * rad, 0), top + u2 * rad * 0.92 + Vector3(0, 0.02 * rad, 0), top + u * rad * 0.92 + Vector3(0, 0.02 * rad, 0), Vector3.DOWN, dk)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_great_cap:318")
	for k in 15:                                                                # pale freckles, thinning to the rim
		var a := 2.4 * float(k) + r()
		var t := sqrt((float(k) + 0.5) / 15.0) * 0.86
		var y := (0.62 - 0.50 * t * t) * rad
		mass(top + _ring_pt(a, t * rad) + Vector3(0, y - 0.02 * rad, 0), Vector3(0.10, 0.045, 0.10) * rad * rr(0.6, 1.2) * (1.2 - 0.5 * t), "ice" if posmod(k, 3) != 0 else "chalk", 0.25, 1.0)


## The threads of the post office: they fork as they go out, and lie on the ground.
func h_thread(x: float, z: float, a: float, l: float, w: float, depth: int) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:328")
	var n_steps := maxi(4, int(l * 2.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:329")
	var px := x
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:330")
	var pz := z
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:331")
	var b := a
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:332")
	for i in n_steps + 1:
		pts.append(on(px, pz, 0.075 - 0.02 * float(i) / float(n_steps)))
		b += rr(-0.26, 0.26)
		b = lerpf(b, a, 0.25)
		px += cos(b) * l / float(n_steps)
		pz += sin(b) * l / float(n_steps)
		if depth > 0 and i > 0 and r() < (0.34 if depth == 2 else 0.24):
			h_thread(px, pz, b + (0.62 if r() < 0.5 else -0.62) * rr(0.7, 1.3), l * (1.0 - float(i) / float(n_steps)) * rr(0.45, 0.8) + 0.35, w * 0.58, depth - 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:340")
	h_ribbon(pts, w, "mushstem", true, Vector3.UP, 0.3, rr(0.70, 0.95))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_thread:341")
	if depth > 0:                                                               # the news on its way in
		for k in (3 if depth == 2 else 1):
			var q := along(pts, rr(0.1, 0.9))
			gem(q + Vector3(0, 0.03, 0), w * 1.0, 0.055, "tealglow", true)


## The stump where everything is known: threads of light from all sides run into it.
func _post_office() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -3.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:350")
	var c0 := on(0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:351")
	patch(0, -1.6, 10.2, 8.8, "cinder", 0.03, 6, 40, 0.10, 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:352")
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var rib := 0.5 + 0.5 * cos(a * 9.0 + 0.8 * sin(a * 2.0))
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var d := 1.32 + (0.95 + 0.75 * rib) * pow(1.0 - w, 3.2) + 0.13 * rib
		return c0 + Vector3(cos(a) * d, top * w - 0.08, sin(a) * d)
		, 54, 8, func(u: float, w: float) -> Color: return h_mix("bark", "mushstem", 0.75 * pow(h_noise(u * 54.0, w * 5.0), 2.0) * (1.2 - w) + 0.05, lerpf(0.55, 1.25, h_noise(u * 60.0, 3.0))), -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:359")
	h_sheet(func(u: float, w: float) -> Vector3:                               # its rotten bowl
		var a := TAU * u
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var rib := 0.5 + 0.5 * cos(a * 9.0 + 0.8 * sin(a * 2.0))
		return c0 + Vector3(cos(a) * lerpf(1.32 + 0.13 * rib, 0.0, w), lerpf(top - 0.08, 1.05, minf(w * 2.4, 1.0)), sin(a) * lerpf(1.32 + 0.13 * rib, 0.0, w))
		, 54, 5, func(u: float, w: float) -> Color: return h_mix("bark", "tealglow", 0.6 * smoothstep(0.35, 1.0, w), lerpf(1.1, 0.7, minf(w * 2.0, 1.0))), -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:365")
	_solid(c0 + Vector3(0, 0.8, 0), Vector3(3.3, 1.8, 3.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:366")
	for i in 420:                                                              # its fur, thickest at the foot
		var a := rr(0.0, TAU)
		var t := pow(r(), 1.7)
		var d := 1.42 + 1.5 * pow(1.0 - t, 3.2)
		var u := _ring_pt(a, 1.0)
		leaf(c0 + u * d + Vector3(0, 0.05 + t * 1.5, 0), u + Vector3(rr(-0.4, 0.4), rr(-0.3, 0.7), rr(-0.4, 0.4)), rr(0.09, 0.24), 0.020, u, col("mushstem", r(), 0.6), col("mushstem", r(), 1.0), 0.15, 1.0, posmod(i, 2) == 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:372")
	for i in 17:
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / 17.0
		h_thread(cos(a) * 2.0, CZ + sin(a) * 2.0, a, rr(5.0, 7.0) if sin(a) > -0.4 else rr(3.0, 4.4), rr(0.055, 0.105), 2)
		var pts := PackedVector3Array()                                         # and up the bark to the rim
		for k in 7:
			var t := float(k) / 6.0
			pts.append(c0 + _ring_pt(a + 0.12 * sin(t * 6.0 + float(i)), 1.50 + 1.35 * pow(1.0 - t, 3.0)) + Vector3(0, 0.06 + 1.55 * t, 0))
		h_ribbon(pts, 0.05, "mushstem", true, _ring_pt(a, 1.0), 0.5, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:380")
	for i in 30:                                                               # orange cups on the rim
		var a := rr(0.0, TAU)
		var top := 1.35 + 0.75 * h_noise(cos(a) * 2.2 + 20.0, sin(a) * 2.2 + 20.0) + 0.55 * h_noise(cos(a) * 7.0 + 50.0, sin(a) * 7.0) - 0.35 * sin(a)
		var s := rr(0.05, 0.11)
		lathe(c0 + _ring_pt(a, 1.38) + Vector3(0, top - 0.12, 0), PackedVector2Array([Vector2(s * 0.2, 0), Vector2(s * 0.8, s * 0.9), Vector2(s, s * 1.7), Vector2(s * 0.75, s * 1.5), Vector2(0, s * 0.7)]), "orange", 7, STONE, false, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _post_office:385")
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
	var zzt := Time.get_ticks_usec()
	return Vector3(2.3 * sin(w * 1.5) * w, 0, -1.3 - 20.0 * w)


## The two in the ice: the snow is swept from a tilted window, and behind it they are still turning.
func _the_waltz() -> void:
	var zzt := Time.get_ticks_usec()
	var up := Vector3(0, 0.84, -0.54).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:413")
	var fr := Vector3(0, 0.54, 0.84).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:414")
	var ce := on(0, -3.15, 1.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:415")
	var rim := func(a: float, k: float) -> Vector3: return ce + Vector3(cos(a) * 1.62 * k, 0, 0) + up * (sin(a) * 1.82 * k)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:416")
	h_sheet(func(u: float, w: float) -> Vector3:                               # the depth behind it
		var q: Vector3 = rim.call(TAU * u, cos(w * PI * 0.5))
		return q - fr * (1.55 * pow(sin(w * PI * 0.5), 0.7)) + Vector3(0, 0.05, 0)
		, 30, 8, func(u: float, w: float) -> Color: return h_mix("ice", "crystalblue", smoothstep(0.0, 0.35, w), 0.9).lerp(col("teal", 0.5, 0.35), smoothstep(0.2, 0.85, w + 0.16 * sin(TAU * u * 3.0))), 1.0, STONE, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:420")
	h_sheet(func(u: float, w: float) -> Vector3:                               # the bank of snow it looks out of
		var a := TAU * u
		var q: Vector3 = rim.call(a, 0.975)
		var wide := 1.0 + 0.14 * sin(a * 3.0 + 1.0)
		var g0 := on(cos(a) * 5.2 * wide, -4.1 - sin(a) * (4.4 if sin(a) > 0.0 else 2.75) * wide, -0.05)
		var m := q.lerp(g0, pow(w, 0.9))
		return m + (fr * 0.35 + Vector3(0, 0.55, 0)) * sin(PI * pow(w, 0.6)) * (0.75 + 0.5 * h_noise(cos(a) * 2.5 + 9.0, sin(a) * 2.5 + w * 3.0 + 9.0)) * (1.0 if sin(a) > -0.5 else 0.45)
		, 40, 8, func(u: float, w: float) -> Color: return h_mix("snow", "ice", 0.5 * h_noise(u * 18.0, w * 7.0) * (1.0 - w) + (0.4 if w < 0.05 else 0.0), 0.99), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:428")
	for i in 54:                                                               # the edge he wiped it back to
		var a := TAU * (float(i) + rr(-0.5, 0.5)) / 54.0
		var q := rr(0.05, 0.20)
		mass(h_v(rim.call(a, rr(1.0, 1.10))) - fr * 0.05, Vector3(q * rr(1.0, 1.5), q * 1.1, q * 1.2), "snow", 0.35, 1.0, 0.0, 1.0, LEAF)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:432")
	h_dancers(ce - fr * 0.62 - up * 0.98, Vector3.RIGHT, up, fr)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:433")
	for i in 64:                                                               # breath, going up round them in a turn
		var t := float(i) / 64.0
		var a := t * TAU * 2.6
		var q := ce - fr * (0.62 + sin(a) * 0.42) + Vector3(cos(a) * (0.95 + 0.25 * t), 0, 0) + up * lerpf(-1.15, 1.25, t)
		gem(q, 0.012 + 0.024 * r(), 0.02, "snow", true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:438")
	for q: Array in [[-1.1, 0.85, -0.35, 1.35], [-0.95, 0.55, -0.45, 1.05], [0.75, -1.25, 1.25, -0.7]]:                # the pane itself: a gleam, and one crack
		h_ribbon(PackedVector3Array([ce + Vector3(float(q[0]), 0, 0) + up * float(q[1]), ce + Vector3(float(q[2]), 0, 0) + up * float(q[3])]), 0.055, "snow", true, fr, 0.25, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:440")
	var crack := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:441")
	for k in 8:
		crack.append(ce + Vector3(1.55 - 0.19 * float(k), 0, 0) + up * (0.15 + 0.10 * float(k) + 0.09 * float(posmod(k, 2))) + fr * 0.01)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:443")
	h_ribbon(crack, 0.022, "ice", true, fr, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:444")
	h_ribbon(PackedVector3Array([crack[3], crack[3] + up * 0.32 + Vector3(0.10, 0, 0), crack[3] + up * 0.52 + Vector3(0.02, 0, 0)]), 0.016, "ice", true, fr, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:445")
	_solid(on(0, -4.6, 1.2), Vector3(5.0, 2.6, 3.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:446")
	_put(on(1.95, -0.35, 0.12), 0.7, func() -> void:                            # what the fiddler left on the snow
		for q: Array in [[0.0, 0.15], [0.21, 0.115]]:
			mass(Vector3(float(q[0]), 0, 0), Vector3(float(q[1]), 0.045, float(q[1]) * 0.95), "orange", 0.05, 0.62, 0.0, 1.0, STONE)
		box(Vector3(0.46, 0.03, 0), Vector3(0.40, 0.03, 0.045), "char")
		mass(Vector3(0.68, 0.03, 0), Vector3(0.05, 0.04, 0.04), "bark", 0.1)
		box(Vector3(0.12, 0.05, 0), Vector3(0.32, 0.015, 0.035), "char")
		bough(Vector3(-0.22, 0.02, 0.26), Vector3(0.55, 0.06, 0.20), 0.010, 0.008, "wood", 4, 0.0, 1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _the_waltz:453")
	patch(0, 1.0, 4.8, 2.6, "snow", 0.05, 3, 30, 0.12)


## Two waltzers a man's height, on the axes given: he in his dark coat, she with her skirt and her hair out on the turn.
func h_dancers(o: Vector3, ax: Vector3, up: Vector3, fr: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var f := func(x: float, y: float, z: float) -> Vector3: return o + ax * x + up * y + fr * z
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:459")
	limb(PackedVector3Array([f.call(-0.24, 0.92, 0), f.call(-0.25, 1.20, 0), f.call(-0.20, 1.46, 0), f.call(-0.17, 1.55, 0)]), PackedFloat32Array([0.13, 0.14, 0.17, 0.07]), H_IRON, 8)          # he
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:460")
	limb(PackedVector3Array([f.call(-0.29, 0.62, 0.02), f.call(-0.25, 0.80, 0), f.call(-0.24, 1.0, 0)]), PackedFloat32Array([0.19, 0.17, 0.14]), H_IRON, 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:461")
	limb(PackedVector3Array([f.call(-0.20, 0.85, 0.05), f.call(-0.13, 0.46, 0.10), f.call(-0.22, 0.05, 0.08)]), PackedFloat32Array([0.09, 0.07, 0.05]), "char", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:462")
	limb(PackedVector3Array([f.call(-0.30, 0.85, -0.05), f.call(-0.42, 0.48, -0.05), f.call(-0.66, 0.16, -0.08)]), PackedFloat32Array([0.09, 0.07, 0.05]), "char", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:463")
	for q: Array in [[-0.17, 0.02, 0.08], [-0.72, 0.13, -0.08]]:
		mass(f.call(float(q[0]), float(q[1]), float(q[2])), Vector3(0.12, 0.05, 0.055), "char", 0.1, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:465")
	mass(f.call(-0.15, 1.69, 0.0), Vector3(0.095, 0.12, 0.10), "skin", 0.06, 1.05, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:466")
	mass(f.call(-0.19, 1.75, -0.01), Vector3(0.105, 0.09, 0.11), "hair", 0.2, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:467")
	limb(PackedVector3Array([f.call(-0.18, 1.45, 0.14), f.call(-0.02, 1.27, 0.24), f.call(0.27, 1.25, 0.16)]), PackedFloat32Array([0.055, 0.045, 0.035]), H_IRON, 6)                         # one hand at her back
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:468")
	mass(f.call(0.31, 1.25, 0.15), Vector3(0.05, 0.045, 0.03), "skin", 0.05, 1.1, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:469")
	limb(PackedVector3Array([f.call(-0.20, 1.46, -0.12), f.call(-0.42, 1.52, 0.02), f.call(-0.62, 1.66, 0.12)]), PackedFloat32Array([0.055, 0.042, 0.03]), H_IRON, 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:470")
	limb(PackedVector3Array([f.call(0.19, 1.05, 0), f.call(0.20, 1.22, 0), f.call(0.17, 1.40, 0), f.call(0.12, 1.49, 0)]), PackedFloat32Array([0.095, 0.105, 0.115, 0.045]), "red", 8)          # she
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:471")
	limb(PackedVector3Array([f.call(0.14, 1.38, 0.08), f.call(-0.20, 1.48, 0.20), f.call(-0.62, 1.68, 0.14)]), PackedFloat32Array([0.04, 0.034, 0.026]), "skin", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:472")
	limb(PackedVector3Array([f.call(0.20, 1.40, -0.06), f.call(0.02, 1.50, -0.16), f.call(-0.16, 1.47, -0.15)]), PackedFloat32Array([0.04, 0.034, 0.026]), "skin", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:473")
	mass(f.call(0.10, 1.61, 0.02), Vector3(0.085, 0.11, 0.09), "skin", 0.06, 1.12, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:474")
	h_sheet(func(u: float, w: float) -> Vector3:                               # the skirt, still swinging: its hem flies out to her right
		var a := TAU * u
		var fold := 1.0 + 0.16 * sin(a * 9.0) * w
		var fling := 0.62 + 0.38 * cos(a - 0.35)
		var d := lerpf(0.10, 0.86, pow(w, 0.8)) * fold * lerpf(1.0, fling + 0.25, w)
		return f.call(0.19 + cos(a) * d + 0.16 * w, 1.07 - 0.82 * pow(w, 1.35) * (1.0 - 0.36 * w * cos(a - 0.35)), sin(a) * d * 0.62)
		, 36, 6, func(u: float, w: float) -> Color: return h_mix("poppy", "red", 0.5 + 0.5 * sin(TAU * u * 9.0 + 1.0), lerpf(0.75, 1.25, 0.5 + 0.5 * sin(TAU * u * 9.0))), 1.0, STONE, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:481")
	for s: float in [0.10, 0.34]:
		limb(PackedVector3Array([f.call(0.20, 0.7, 0.0), f.call(s, 0.35, 0.04), f.call(s + 0.05, 0.07, 0.05)]), PackedFloat32Array([0.05, 0.045, 0.028]), "skin", 5)
		mass(f.call(s + 0.02, 0.04, 0.06), Vector3(0.075, 0.03, 0.035), "red", 0.05, 0.8, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:484")
	for i in 30:                                                               # her hair, loose
		var a := rr(-0.55, 0.65)
		var root: Vector3 = f.call(0.14 + rr(-0.03, 0.03), 1.67 + rr(-0.06, 0.05), rr(-0.07, 0.07))
		var l := rr(0.34, 0.66)
		var m: Vector3 = root + ax * l * 0.55 + up * (a * 0.35 + 0.08)
		limb(PackedVector3Array([root, m, root + ax * l + up * (a * l * 0.9 - 0.05) + fr * rr(-0.12, 0.12)]), PackedFloat32Array([0.026, 0.020, 0.004]), "needle" if posmod(i, 3) == 0 else "hair", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_dancers:490")
	mass(f.call(0.145, 1.67, -0.005), Vector3(0.09, 0.10, 0.10), "hair", 0.15, 1.1, 0.0, 1.0, STONE)


# ------------------------------------------------------------------ highland_moor

## A dry stone wall from a to b: `high.call(t)` its height, `gap` the opening [from, to, top] along it in metres.
func h_wall(a: Vector3, b: Vector3, high: Callable, thick: float, gap: Vector3, role := "stone", moss := 0.25) -> void:
	var zzt := Time.get_ticks_usec()
	var l := Vector2(b.x - a.x, b.z - a.z).length()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_wall:498")
	var d := (b - a) / l
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_wall:499")
	var yaw := atan2(-d.z, d.x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_wall:500")
	var y := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_wall:501")
	var row := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_wall:502")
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


## A hearth in a wall, its mouth to +z of the turn: dark back, two cheeks, a slab, embers that are not out.
func h_hearth(o: Vector3, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var at := func(u: float, w: float) -> Vector3:
		var s := absf(w * 2.0 - 1.0)
		return Vector3(lerpf(x0, x1, u), lerpf(ridge, eave, pow(s, 1.12)) - 0.16 * sin(PI * u) + 0.10 * h_noise(u * 9.0, w * 9.0), lerpf(z0, z1, w))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_croft_roof:552")
	h_sheet(at, 16, 12, func(u: float, w: float) -> Color: return h_mix("grass", "moss" if h_noise(u * 7.0, w * 7.0 + 4.0) < 0.5 else "drygrass", 0.55 * h_noise(u * 14.0, w * 12.0 + 7.0), lerpf(0.82, 1.12, h_noise(u * 21.0, w * 17.0))))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_croft_roof:553")
	for w: float in [0.0, 1.0]:
		h_sheet(func(u: float, t: float) -> Vector3:
			var q: Vector3 = at.call(u, w)
			return q - Vector3(0, 0.26 * t + 0.05 * sin(u * 40.0) * t, 0.06 * t * (1.0 if w < 0.5 else -1.0)), 24, 1, func(_u: float, _t: float) -> Color: return col("earth", r(), 0.95), 1.0, STONE, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_croft_roof:557")
	for u: float in [0.0, 1.0]:
		h_sheet(func(w: float, t: float) -> Vector3:
			var q: Vector3 = at.call(u, w)
			return q - Vector3(0, 0.26 * t, 0), 12, 1, func(_u: float, _t: float) -> Color: return col("earth", r(), 0.9), 1.0, STONE, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_croft_roof:561")
	for i in 90:
		var q: Vector3 = at.call(rr(0.02, 0.98), r())
		for k in 3:
			leaf(q, Vector3(rr(-0.5, 0.5), 1, rr(-0.5, 0.5)), rr(0.16, 0.36), 0.05, Vector3.UP, col("grass", r(), 0.85), col("drygrass", r(), 1.05), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_croft_roof:565")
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
	var zzt := Time.get_ticks_usec()
	limb(PackedVector3Array([o + Vector3(0, 0.12, 0) * s, o + Vector3(0, 0.05, 0.10) * s, o + Vector3(0, -0.13, 0.17) * s]), PackedFloat32Array([0.095 * s, 0.085 * s, 0.045 * s]), "bone", 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_ram_skull:582")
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
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	for k in 9:
		var a := TAU * float(k) / 9.0 + r() * 0.4
		leaf(o, _ring_pt(a, 1.0) + Vector3(0, rr(0.3, 1.2), 0), s * rr(0.7, 1.1), s * 0.17, Vector3.UP, col("jungle", r(), 0.9), col("palm", r(), 1.15), 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_epiphyte:623")
	for k in 5:
		var a := rr(0.0, TAU)
		var m := o + _ring_pt(a, 0.55 * s) + Vector3(0, rr(-0.5, 0.35) * s, 0)
		for j in 5:
			leaf(m, Vector3(cos(TAU * float(j) / 5.0), sin(TAU * float(j) / 5.0), 0.35).rotated(Vector3.UP, PI * 0.5 - a), s * 0.21, s * 0.17, _ring_pt(a, 1.0) + Vector3(0, 0.2, 0), col(flower, r(), 1.0), col(flower, r(), 1.15), 0.4)


## The kapok: evening at its foot, noon half way, a sea wind in its top; a boy's ladder of creepers up the front of it.
func _ladder_tree() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -7.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:633")
	var o := on(0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:634")
	var pts := PackedVector3Array([o - Vector3(0, 0.3, 0), o + Vector3(0.1, 4, 0), o + Vector3(0.5, 11, 0.1), o + Vector3(0.5, 19, -0.2), o + Vector3(-0.2, 27, 0), o + Vector3(-0.4, 34, 0.3), o + Vector3(0.1, 39.5, 0)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:635")
	limb(pts, PackedFloat32Array([2.1, 1.65, 1.4, 1.25, 1.15, 0.95, 0.4]), "dead", 12, 0.10, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:636")
	_solid(o + Vector3(0, 3, 0), Vector3(3.2, 7, 3.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:637")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:658")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:668")
	for i in 22:
		var a := rr(0.0, TAU)
		_fern(on(cos(a) * rr(3.6, 7.5), CZ + sin(a) * rr(3.4, 5.8)), rr(1.0, 1.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:671")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:687")
	for i in 13:                                                               # the top, wide and flat, in the wind
		var a := 2.4 * float(i)
		var d := 0.0 if i == 0 else (5.0 if i < 5 else rr(9.0, 11.5))
		var f := along(pts, rr(0.80, 0.97))
		var tip := o + _ring_pt(a, d) + Vector3(0, 42.0 - 0.034 * d * d + rr(-0.7, 0.7), 0)
		if i > 0:
			bough(f, tip, 0.45, 0.14, "dead", 6, -0.04, 4)
		crown(tip, Vector3(4.6, 1.75, 4.4) * rr(0.86, 1.05), "moss" if posmod(i, 3) == 0 else "leaf", 1.5, 1.05, 0.05, 0.55, 0.7, 1.28)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:695")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ladder_tree:712")
	for i in 9:                                                                # wings, crossing the middle
		var t := float(i) / 8.0
		h_macaw(o + Vector3(lerpf(-9.0, 9.5, t), 17.0 + 6.0 * sin(t * 5.0) + rr(-1.0, 1.0), 4.5 + 2.0 * cos(t * 7.0)), rr(1.7, 2.2), PI * 0.5 + rr(-0.3, 0.3), [0.9, -0.5, 0.5, 1.1][posmod(i, 4)],
			["red", H_GOLD, "red"][posmod(i, 3)], ["skyblue", "skyblue", H_GOLD][posmod(i, 3)], ["blue", "turquoise", "blue"][posmod(i, 3)])


## A frog, `s` long, in one bright colour.
func h_frog(o: Vector3, s: float, yaw: float, role: String) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	const CZ := -3.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:733")
	const HALF := 2.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:734")
	var base := on(0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:735")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:761")
	_solid(base + Vector3(0, 0.35, 0), Vector3(4.6, 0.7, 4.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:762")
	pool(base + Vector3(0, 0.62, 0), 3.0, 3.0, 0.0, 28)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:763")
	var spots: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:764")
	for q: Array in [[-1.45, 1.35, 0.62], [0.15, 1.55, 0.50], [1.45, 1.15, 0.66], [-0.55, 0.25, 0.78], [0.95, -0.15, 0.55], [-1.75, -0.45, 0.50], [1.75, -1.25, 0.52], [-1.05, -1.45, 0.62], [0.35, -1.35, 0.42], [2.0, 0.2, 0.32], [-0.45, 1.05, 0.26], [0.45, 0.75, 0.24]]:
		var c0 := base + Vector3(float(q[0]), 0.64, float(q[1]))
		h_pad(c0, float(q[2]), "jungle" if float(q[2]) > 0.3 else "lily", 1.25, 0.09 if float(q[2]) > 0.4 else 0.0)
		spots.append(c0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:768")
	for q: Array in [[-0.05, 0.78], [-1.9, 0.6], [1.45, 0.42]]:                    # its lilies
		for ring in 2:
			for k in 9:
				var b := TAU * (float(k) + 0.5 * float(ring)) / 9.0
				leaf(base + Vector3(float(q[0]), 0.67, float(q[1])), Vector3(cos(b), 0.6 + 0.9 * float(ring), sin(b)), 0.24, 0.10, Vector3.UP, col("pink", 0.2, 1.0), col("rose" if ring == 0 else "white", 0.9, 1.05), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:773")
	var jewels := ["red", "skyblue", "yolk", "orange", "turquoise", "jade", "rose", "poppy", H_GOLD]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:774")
	for i in 26:
		var c0 := spots[posmod(i, spots.size())]
		var a := 2.4 * float(i)
		h_frog(c0 + _ring_pt(a, 0.10 + 0.20 * r()) + Vector3(0, 0.01, 0), rr(0.13, 0.19), rr(-0.9, 0.9), jewels[posmod(i * 4 + 1, 9)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:778")
	for i in 15:                                                               # and those along the edge, facing him
		var x := -2.3 + 0.33 * float(i)
		h_frog(base + Vector3(x, 0.89, HALF + rr(-0.14, 0.18)), rr(0.12, 0.17), rr(-0.6, 0.6), jewels[posmod(i * 5, 9)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:781")
	h_serpent(base + Vector3(0.0, 0.0, -HALF - 0.35))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:782")
	_solid(base + Vector3(0, 1.4, -HALF - 0.5), Vector3(1.4, 2.8, 1.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:783")
	var tree := on(4.6, CZ - 3.4)                                               # the fig that is swallowing it
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:784")
	limb(PackedVector3Array([tree - Vector3(0, 0.2, 0), tree + Vector3(-0.2, 2.0, 0), tree + Vector3(-0.7, 4.6, 0.3), tree + Vector3(-0.4, 7.2, 0)]), PackedFloat32Array([1.05, 0.70, 0.55, 0.25]), "dead", 9, 0.35, 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:785")
	_solid(tree + Vector3(0, 1.5, 0), Vector3(1.6, 3.2, 1.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:786")
	for i in 5:
		var a := 2.4 * float(i) + 2.0
		var tip := tree + Vector3(-0.5, 7.6, 0) + _ring_pt(a, 1.0 if i == 0 else 2.7) + Vector3(0, rr(-0.6, 0.9), 0)
		bough(tree + Vector3(-0.6, 5.0, 0.2), tip, 0.26, 0.08, "dead", 5, 0.03, 3, 0.4)
		crown(tip, Vector3(2.1, 1.1, 2.0), "jungle" if posmod(i, 2) == 0 else "leaf", 5.5, 0.55, 0.15, 0.55, 0.5, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:791")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:805")
	for i in 20:
		var a := rr(0.0, TAU)
		if sin(a) > 0.6 and absf(cos(a)) < 0.5:
			continue
		_fern(base + Vector3(cos(a) * rr(3.4, 4.6), gy(cos(a) * 4.0, CZ + sin(a) * 4.0) - base.y, sin(a) * rr(3.4, 4.6)), rr(0.8, 1.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _frog_choir:810")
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
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array([Vector3(0, 0, -0.2), Vector3(0.05, 0.9, -0.30), Vector3(0.0, 1.7, -0.38), Vector3(-0.03, 2.35, -0.12), Vector3(0, 2.62, 0.36), Vector3(0, 2.52, 0.78)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:826")
	var ps := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:827")
	for q in pts:
		ps.append(o + q)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:829")
	limb(ps, PackedFloat32Array([0.62, 0.52, 0.44, 0.40, 0.38, 0.30]), "stone", 9, 0.12, 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:830")
	for k in 9:                                                                # scales down its breast
		var q := along(ps, 0.05 + 0.085 * float(k))
		box(q + Vector3(0, 0, lerpf(0.50, 0.40, float(k) / 8.0)), Vector3(0.52, 0.15, 0.12), "lichen", 0.0, 0.0, -0.25, 0.86, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:833")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:843")
	limb(PackedVector3Array([o + Vector3(0, 2.68, 0.55), o + Vector3(0, 2.70, 1.0), o + Vector3(0, 2.64, 1.30)]), PackedFloat32Array([0.36, 0.25, 0.12]), "stone", 7, 0.1, 0.5)                    # the jaws
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:844")
	limb(PackedVector3Array([o + Vector3(0, 2.36, 0.55), o + Vector3(0, 2.24, 0.88), o + Vector3(0, 2.24, 1.12)]), PackedFloat32Array([0.26, 0.17, 0.09]), "stone", 7, 0.1, 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:845")
	for e: float in [-0.15, 0.15]:
		limb(PackedVector3Array([o + Vector3(e, 2.52, 1.10), o + Vector3(e, 2.30, 1.14)]), PackedFloat32Array([0.045, 0.008]), "bone", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:847")
	var crack := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:848")
	for k in 7:
		crack.append(o + Vector3(-0.42 + 0.14 * float(k), 1.55 + 0.13 * float(posmod(k, 2)) + 0.03 * float(k), 0.10 + 0.10 * sin(PI * float(k) / 6.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:850")
	h_ribbon(crack, 0.06, "char", false, Vector3(0, 0, 1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:851")
	var fall := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:852")
	for k in 9:
		var t := float(k) / 8.0
		fall.append(o + Vector3(0, 2.36 - 1.70 * t * t, 1.02 + 0.50 * t))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:855")
	for a: float in [0.0, 1.2]:
		h_ribbon(fall, 0.055, "ice", false, Vector3(sin(a), 0.1, cos(a)), 0.7, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_serpent:857")
	for k in 7:
		gem(fall[8] + _ring_pt(TAU * float(k) / 7.0, rr(0.08, 0.2)) + Vector3(0, rr(0.02, 0.14), 0), 0.018, 0.026, "snow", false)


# ------------------------------------------------------------------ karst

## The radius of a limestone needle at the angle a and the share t of its height: fluted by rain, waisted, ledged.
func h_needle_rad(a: float, t: float, rad: float, salt: float) -> float:
	var zzt := Time.get_ticks_usec()
	var ledge := 0.14 * smoothstep(0.55, 0.95, h_noise(t * 9.0 + salt, a * 0.8 + salt))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle_rad:866")
	var flute := 0.09 * cos(a * 8.0 + 1.6 * sin(t * 7.0 + salt)) + 0.05 * cos(a * 17.0 + salt)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle_rad:867")
	return rad * (lerpf(1.18, 0.66, pow(t, 0.8)) + 0.13 * sin(t * 11.0 + salt) * (1.0 - t * 0.5) + ledge + flute) * (1.0 if t < 0.93 else lerpf(1.0, 0.62, (t - 0.93) / 0.07))


func h_needle(o: Vector3, h: float, rad: float, lean: Vector3, salt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var at := func(u: float, w: float) -> Vector3:
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := h_needle_rad(a, w, rad, salt)
		return o + lean * w * w + Vector3(cos(a) * d, h * w - 0.4, sin(a) * d)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:875")
	h_sheet(at, 40, 26, func(u: float, w: float) -> Color:
		var a := TAU * (u if u < 1.0 else 0.0)
		var streak := h_noise(cos(a) * 9.0 + 20.0, sin(a) * 9.0 + w * 1.5 + 20.0)
		var green := smoothstep(0.62, 0.80, h_noise(cos(a) * 4.0 + 50.0, w * 14.0 + sin(a) * 4.0)) * 0.85
		var cc := h_mix("lichen" if h_noise(w * 11.0 + 3.0, u * 2.0) > 0.42 else "chalk", "dark", smoothstep(0.38, 0.72, streak) * 0.85 + 0.20 * (1.0 - w), lerpf(0.78, 1.0, w))
		return cc.lerp(col("moss", 0.2, 0.75), maxf(green, smoothstep(0.93, 1.0, w))), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:881")
	var top := o + lean + Vector3(0, h - 0.4, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:882")
	mass(top - Vector3(0, 0.3, 0), Vector3(rad * 0.62, 1.1, rad * 0.62), "moss", 0.3, 0.75, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:883")
	for i in 8:                                                                # its green cap, spilling
		var a := 2.4 * float(i) + salt
		var d := rad * (0.15 if i == 0 else rr(0.35, 0.62))
		crown(top + _ring_pt(a, d) + Vector3(0, rr(0.4, 1.6) - d * 0.15, 0), Vector3(1.7, 1.15, 1.6) * rr(0.8, 1.15), "jungle" if posmod(i, 3) == 0 else "leaf", 5.0, 0.55, 0.25, 0.55, 0.5, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:887")
	for i in 3:
		var a := 2.1 * float(i) + salt
		var f := top + _ring_pt(a, rad * 0.3)
		var tip := f + _ring_pt(a, 1.3) + Vector3(0, rr(2.6, 3.6), 0)
		limb(PackedVector3Array([f, f.lerp(tip, 0.5) - _ring_pt(a, 0.5), tip]), PackedFloat32Array([0.20, 0.14, 0.06]), "bark", 5, 0.2)
		crown(tip, Vector3(1.6, 0.6, 1.4), "leaf", 6.0, 0.45, 0.0, 0.5, 0.6, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:893")
	for i in 34:                                                               # what grows down its sides
		var u := r()
		var t := rr(0.35, 0.97)
		var q: Vector3 = at.call(u, t)
		var n0 := _ring_pt(TAU * u, 1.0)
		for k in 4:
			leaf(q + Vector3(rr(-0.3, 0.3), -0.35 * float(k), rr(-0.3, 0.3)) + n0 * 0.05, n0 * 0.5 + Vector3(rr(-0.4, 0.4), -1.0, rr(-0.4, 0.4)), rr(0.5, 0.95), 0.32, n0, col("jungle", r(), 0.8), col("leaf", r(), 1.15), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:900")
	for q: Array in [[0.0, 2.6, 3.4], [0.35, 1.9, 2.8], [0.7, 2.2, 3.1], [-0.4, 1.5, 2.7]]:       # blocks fallen at the foot
		var a := float(q[0]) * TAU + salt
		if sin(a) < 0.8:
			_stone(o + _ring_pt(a, rad * 1.35) + Vector3(0, float(q[1]) * 0.25, 0), Vector3(float(q[1]) * 0.55, float(q[1]) * 0.5, float(q[2]) * 0.4), 0.45)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:904")
	_solid(o + Vector3(0, 6.0, 0), Vector3(rad * 1.7, 13.0, rad * 1.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_needle:905")
	_solid(o + Vector3(0, 6.0, 0), Vector3(rad * 1.6, 13.0, rad * 1.6), PI * 0.25)


## Two needles of stone and one bridge between them, grown, not built.
func _needle_bridge() -> void:
	var zzt := Time.get_ticks_usec()
	const Z := -12.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:911")
	h_needle(on(-12.4, Z), 31.0, 4.4, Vector3(1.4, 0, 0.3), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:912")
	h_needle(on(12.6, Z - 0.6), 28.5, 4.7, Vector3(-1.6, 0, 0.2), 5.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:913")
	var a := Vector3(-8.3, 23.0 + gy(-12.4, Z), Z + 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:914")
	var b := Vector3(8.3, 22.2 + gy(12.6, Z), Z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:915")
	var line := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 3.3 * 4.0 * t * (1.0 - t), 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:916")
	for k in 6:                                                                # the braid he walks on
		var ps := PackedVector3Array()
		var rs := PackedFloat32Array()
		for i in 35:
			var t := lerpf(-0.10, 1.10, float(i) / 34.0)
			var ph := TAU * (float(k) / 6.0 + t * 3.0)
			ps.append(h_v(line.call(t)) + Vector3(0, 0.20 * sin(ph), 0.62 * cos(ph)))
			rs.append(lerpf(0.26, 0.15, sin(PI * clampf(t, 0.0, 1.0))) * (1.0 if posmod(k, 2) == 0 else 0.75))
		limb(ps, rs, "bark" if posmod(k, 3) != 0 else "dead", 6, 0.3, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:925")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:939")
	for i in 46:                                                               # rootlets and moss under it
		var t := rr(0.02, 0.98)
		var q: Vector3 = h_v(line.call(t)) + Vector3(0, -0.2, rr(-0.6, 0.6))
		if posmod(i, 2) == 0:
			var l := rr(0.8, 3.4)
			bough(q, q + Vector3(rr(-0.15, 0.15), -l, rr(-0.1, 0.1)), 0.035, 0.008, "bark", 3, 0.0, 2)
			leaf(q - Vector3(0, l * 0.5, 0), Vector3(0.3, -1, 0.2), 0.42, 0.18, Vector3(0, 0.2, 1), col("leaf", r(), 0.9), col("leaf", r(), 1.2), 0.8)
		else:
			leaf(q, Vector3(rr(-0.3, 0.3), -1, 0), rr(0.5, 1.0), 0.32, Vector3(0, 0.3, 1), col("moss", r(), 0.7), col("moss", r(), 1.1), 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:948")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:964")
	var wed := PackedVector3Array()                                            # the wedding's garland, on the near rail
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:965")
	for i in 25:
		var t := lerpf(0.24, 0.76, float(i) / 24.0)
		wed.append(h_v(line.call(t)) + Vector3(0, 1.12 - 0.30 * absf(sin(t * 24.0)), 1.03))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:968")
	for i in 24:
		mass(wed[i], Vector3(0.13, 0.12, 0.10), "poppy" if posmod(i, 3) != 0 else H_GOLD, 0.3, 1.1)
		if posmod(i, 4) == 2:
			cloth(wed[i] + Vector3(-0.09, 0, 0.05), wed[i] + Vector3(0.09, 0, 0.05), wed[i] + Vector3(0.16, -rr(0.9, 1.5), 0.15), wed[i] + Vector3(0.0, -rr(0.9, 1.4), 0.15), "red", 0.08, 2, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:972")
	for i in 17:                                                               # swiftlets, below him who crosses
		var q := Vector3(rr(-6.0, 6.0), rr(7.0, 18.0), Z + rr(-3.0, 4.0))
		var yw := rr(0.0, TAU)
		var sp := rr(0.35, 0.55)
		for s: float in [-1.0, 1.0]:
			var d := Vector3(s, 0.35, -0.45).rotated(Vector3.UP, yw)
			leaf(q, d, sp, sp * 0.24, Vector3.UP, col("char", r(), 1.2), col("char", r(), 1.6), 0.0, 1.0, false, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:979")
	for i in 24:
		var px := rr(-10.0, 10.0)
		var pz := rr(-14.0, -3.5)
		_fern(on(px, pz), rr(0.8, 1.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _needle_bridge:983")
	for i in 7:
		var q := rr(0.4, 0.9)
		_stone(on((2.2 + rr(0.0, 5.0)) * (1.0 if posmod(i, 2) == 0 else -1.0), rr(-9.0, -2.0), q * 0.3), Vector3(q * 1.2, q * 0.8, q), 0.8)


# ------------------------------------------------------------------ lakeland

## The man who was to die by water: his boat, keel up, with a door in it, and his washing out.
func _upside_down_boat() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -3.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:993")
	var o := on(0, CZ, 0.36)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:994")
	for i in 22:                                                               # the footing under the rim
		var t := float(i) / 22.0
		var a := TAU * t
		var x := signf(cos(a)) * pow(absf(cos(a)), 0.75) * 3.2
		var z := sin(a) * 1.32
		if z > 1.2 and absf(x) < 0.6:
			continue
		_stone(on(x, CZ + z, 0.15), Vector3(0.36, 0.25, 0.26), 0.5, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1002")
	h_hull(o, 7.4, 1.55, 2.15, -1.0, "tar", 8, 0.02, 1.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1003")
	bough(o + Vector3(-3.35, 1.55, 0), o + Vector3(3.35, 1.62, 0), 0.07, 0.07, "tar", 4, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1004")
	for e: float in [-1.0, 1.0]:                                               # stem and stern posts
		limb(PackedVector3Array([o + Vector3(3.20 * e, 1.50, 0), o + Vector3(3.62 * e, 0.8, 0), o + Vector3(3.74 * e, -0.25, 0)]), PackedFloat32Array([0.10, 0.11, 0.09]), "plank", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1006")
	_solid(o + Vector3(0, 0.6, 0), Vector3(6.6, 2.0, 2.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1007")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1032")
	_put(o + Vector3(-1.75, 0.62, 1.40), 0.0, func() -> void:                   # a porthole, lamplit
		lathe_z(Vector3.ZERO, PackedVector2Array([Vector2(0.30, -0.25), Vector2(0.30, 0.06), Vector2(0.21, 0.08), Vector2(0.20, 0.03)]), H_BRASS, 12)
		for k in 12:
			var a := TAU * float(k) / 12.0
			var a2 := TAU * float(k + 1) / 12.0
			tri(Vector3(0, 0, 0.03), Vector3(cos(a), sin(a), 0) * 0.21 + Vector3(0, 0, 0.03), Vector3(cos(a2), sin(a2), 0) * 0.21 + Vector3(0, 0, 0.03), Vector3(0, 0, 1), col("flame", 0.5, 0.95), col("amber", 0.5, 0.9), col("amber", 0.5, 0.9), Vector3.ZERO, STONE, Vector2.ZERO, false, true)
		box(Vector3(0, 0, 0.05), Vector3(0.42, 0.03, 0.03), H_BRASS)
		box(Vector3(0, 0, 0.05), Vector3(0.03, 0.42, 0.03), H_BRASS))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1040")
	limb(PackedVector3Array([o + Vector3(1.75, 1.45, 0.1), o + Vector3(1.75, 2.35, 0.1), o + Vector3(2.02, 2.62, 0.12), o + Vector3(1.98, 3.30, 0.1)]), PackedFloat32Array([0.15, 0.14, 0.14, 0.135]), H_IRON, 8)       # the crooked chimney
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1041")
	lathe(o + Vector3(1.75, 1.72, 0.1), PackedVector2Array([Vector2(0.30, -0.05), Vector2(0.24, 0.04), Vector2(0.15, 0.09)]), "rust", 9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1042")
	lathe(o + Vector3(1.98, 3.42, 0.1), PackedVector2Array([Vector2(0.27, 0), Vector2(0.05, 0.16), Vector2(0, 0.17)]), H_IRON, 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1043")
	for k in 3:
		bough(o + Vector3(1.98, 3.26, 0.1) + _ring_pt(TAU * float(k) / 3.0, 0.12), o + Vector3(1.98, 3.44, 0.1) + _ring_pt(TAU * float(k) / 3.0, 0.14), 0.012, 0.012, H_IRON, 3, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1045")
	var c0 := on(1.35, CZ + 2.05)                                               # geraniums in the bailer, on a crate
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1046")
	box(c0 + Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 0.46), "plank", 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1047")
	_put(c0 + Vector3(0, 0.44, 0), 0.4, func() -> void:
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0), Vector2(0.22, 0.20), Vector2(0.20, 0.20), Vector2(0.0, 0.17)]), "wood", 9, WOOD)
		bough(Vector3(0.2, 0.14, 0), Vector3(0.52, 0.30, 0), 0.028, 0.022, "wood", 5, 0.0, 1)
		crown(Vector3(0, 0.34, 0), Vector3(0.26, 0.16, 0.26), "leaf", 60.0, 0.11, 0.0, 0.9, 0.2)
		for k in 13:
			var q := Vector3(rr(-0.24, 0.24), rr(0.42, 0.60), rr(-0.22, 0.24))
			for j in 6:
				leaf(q, Vector3(rr(-1, 1), rr(-0.1, 1), rr(-1, 1)), 0.085, 0.075, Vector3.UP, col("poppy", r()), col("red", r(), 1.3), 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1055")
	var b0 := on(-1.0, CZ + 2.05)                                               # what he drinks
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1056")
	lathe(b0, PackedVector2Array([Vector2(0.24, 0), Vector2(0.30, 0.22), Vector2(0.30, 0.42), Vector2(0.25, 0.64), Vector2(0.0, 0.64)]), "wood", 11, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1057")
	for y: float in [0.12, 0.50]:
		lathe(b0, PackedVector2Array([Vector2(0.285, y - 0.03), Vector2(0.300, y + 0.03)]), H_IRON, 11)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1059")
	lathe(b0 + Vector3(0.05, 0.64, 0.05), PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.16), Vector2(0.06, 0.16), Vector2(0, 0.13)]), H_SILVER, 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1060")
	mass(b0 + Vector3(0.05, 0.81, 0.05), Vector3(0.075, 0.045, 0.075), "white", 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1061")
	_tree(on(-10.2, -5.6), "willow", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1062")
	_solid(on(-10.2, -5.6, 1.5), Vector3(1.0, 3.0, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1063")
	var h0 := o + Vector3(-3.35, 1.62, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1064")
	var h1 := on(-9.7, -5.2, 2.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1065")
	var line := rope(h0, h1, 0.30, 0.015, "rope", 14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1066")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1076")
	var y := h_tarn(0.5, -14.0, 13.5, 6.4, "grass", 0.05, 1.8, 0.14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1077")
	for q: Array in [[-9.0, -9.2, 1.7], [-4.8, -8.4, 1.3], [5.0, -8.3, 1.4], [9.8, -9.8, 1.7], [12.8, -14.0, 1.5], [-12.2, -15.0, 1.4]]:
		h_rushes(float(q[0]), gy(float(q[0]), float(q[1])), float(q[1]), float(q[2]), 46, 1.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1079")
	for i in 9:
		h_pad(Vector3(rr(-9.0, 9.0), y + 0.012, rr(-17.5, -10.0)), rr(0.2, 0.36))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1081")
	for k in 2:                                                                # the oars, that he has no use for
		var x := 2.7 + 0.35 * float(k)
		bough(on(x, CZ + 1.62), o + Vector3(x - 0.75, 1.40, 0.95), 0.030, 0.030, "wood", 5, 0.0, 1)
		leaf(on(x + 0.03, CZ + 1.66, -0.02), (o + Vector3(x - 0.75, 1.4, 0.95)) - on(x, CZ + 1.62), 0.62, 0.20, Vector3(0, 0.2, 1), col("wood", 0.4), col("wood", 0.8, 1.1), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _upside_down_boat:1085")
	tufts(0, -3.0, 8.0, 4.0, 60, "grass", 0.40, "", 2.4)


## Vessels lying on their side: as `lathe`, but turned round the z axis (portholes, bells on a wall, drum ends).
func lathe_z(o: Vector3, prof: PackedVector2Array, role: String, sides := 12, kind := STONE, lit := false, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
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


# ------------------------------------------------------------------ mangrove

## One great mangrove on its toes: arched roots to the water, a short bole, a broad crown full of lights.
func h_mangrove(o: Vector3, h: float, reach: float, n_crowns: int) -> void:
	var zzt := Time.get_ticks_usec()
	var neck := o + Vector3(0, h * 0.36, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_mangrove:1126")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_mangrove:1136")
	limb(PackedVector3Array([neck - Vector3(0, 0.9, 0), neck + Vector3(0.1, 0.5, 0), neck + Vector3(0.25, h * 0.20, 0.1)]), PackedFloat32Array([0.42, 0.52, 0.42]), "bark", 9, 0.25, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_mangrove:1137")
	_solid(o + Vector3(0, 1.2, 0), Vector3(reach * 1.1, 2.6, reach * 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_mangrove:1138")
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


## The grandmother's house: a doll's gable on four tall legs, a ladder, her pipe, her rice, and a saucer for the crocodile.
func _stilt_shrine() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -3.3
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1153")
	var y := h_tarn(0.3, -5.6, 7.0, 4.6, "mud", 0.05, 1.3, 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1154")
	var o := Vector3(0, y, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1155")
	var deck := 3.05
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1156")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:                                          # bamboo: its joints show
			var foot := o + Vector3(0.92 * sx, -0.5, 0.74 * sz)
			var head := o + Vector3(0.58 * sx, deck + (1.02 if sz > 0.0 else 0.05), 0.46 * sz)
			for k in 7:
				var a := foot.lerp(head, float(k) / 7.0)
				var b := foot.lerp(head, float(k + 1) / 7.0)
				limb(PackedVector3Array([a, b - (b - a) * 0.06, b]), PackedFloat32Array([0.062, 0.058, 0.074]), "reed" if posmod(k + int(sx), 3) != 0 else "straw", 7)
			_solid(foot + Vector3(-0.1 * sx, 1.3, -0.1 * sz), Vector3(0.2, 2.6, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1165")
	for sz: float in [-1.0, 1.0]:
		bough(o + Vector3(-0.86, 0.7, 0.70 * sz), o + Vector3(0.66, 2.3, 0.53 * sz), 0.032, 0.03, "straw", 5, 0.0, 1)
		bough(o + Vector3(0.86, 0.7, 0.70 * sz), o + Vector3(-0.66, 2.3, 0.53 * sz), 0.032, 0.03, "straw", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1168")
	for k in 9:
		box(o + Vector3(-0.72 + 0.18 * float(k), deck, 0.06), Vector3(0.165, 0.05, 1.36), "wood" if posmod(k, 2) == 0 else "plank", 0.0, 0.0, 0.0, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1170")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1211")
	for k in 11:                                                               # ribbons, new ones over faded ones
		var x := -0.72 + 0.144 * float(k)
		var t := o + Vector3(x, deck - 0.02, 0.76)
		var l := rr(0.45, 1.05)
		cloth(t - Vector3(0.035, 0, 0), t + Vector3(0.035, 0, 0), t + Vector3(0.10, -l, 0.10), t + Vector3(0.03, -l, 0.10), ["red", "rose", "yolk", "linen", "turquoise", "orange"][posmod(k * 5, 6)], 0.05, 1, 1.0, 1.0 if posmod(k, 3) == 0 else 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1216")
	var l0 := on(0.12, -1.0, -0.1)                                              # the thin ladder
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1217")
	var l1 := o + Vector3(0.05, deck + 0.35, 0.82)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1218")
	for s: float in [-0.19, 0.19]:
		bough(l0 + Vector3(s * 1.25, 0, 0), l1 + Vector3(s, 0, 0), 0.032, 0.028, "straw", 5, 0.0, 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1220")
	for k in 10:
		var q := l0.lerp(l1, (float(k) + 0.8) / 11.0)
		bough(q + Vector3(-0.26, 0, 0), q + Vector3(0.26, rr(-0.02, 0.02), 0), 0.022, 0.022, "reed", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1223")
	var st := o + Vector3(-1.45, 0.62, 0.55)                                    # the lower step, and the saucer nobody has seen emptied
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1224")
	for q: Array in [[-0.42, -0.3], [0.42, -0.3], [-0.42, 0.3], [0.42, 0.3]]:
		bough(st + Vector3(float(q[0]), -1.1, float(q[1])), st + Vector3(float(q[0]) * 0.9, 0, float(q[1]) * 0.9), 0.04, 0.04, "straw", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1226")
	for k in 5:
		box(st + Vector3(-0.40 + 0.20 * float(k), 0.02, 0), Vector3(0.185, 0.045, 0.82), "plank", 0.0, 0.0, 0.0, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1228")
	lathe(st + Vector3(0, 0.045, 0.02), PackedVector2Array([Vector2(0.13, 0), Vector2(0.33, 0.05), Vector2(0.36, 0.09), Vector2(0.32, 0.075), Vector2(0, 0.03)]), "skyblue", 14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1229")
	mass(st + Vector3(0.02, 0.10, 0.02), Vector3(0.17, 0.05, 0.13), H_SILVER, 0.35, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1230")
	_put(Vector3(-3.6, y - 0.05, -4.4), 0.95, func() -> void:                    # he is punctual
		limb(PackedVector3Array([Vector3(0, -0.02, -1.5), Vector3(0, 0.02, -0.7), Vector3(0, 0.05, 0.0), Vector3(0, 0.05, 0.42)]), PackedFloat32Array([0.05, 0.17, 0.23, 0.15]), "clothgreen", 7, 0.2)
		limb(PackedVector3Array([Vector3(0, 0.04, 0.35), Vector3(0, 0.03, 0.75), Vector3(0, 0.03, 1.12)]), PackedFloat32Array([0.16, 0.12, 0.09]), "clothgreen", 6, 0.2)
		for k in 11:
			for s: float in [-0.07, 0.07]:
				gem(Vector3(s, 0.18 + 0.07 * sin(PI * float(k) / 11.0), 0.15 - 0.14 * float(k)), 0.035, 0.07, "clothgreen", false)
		for s: float in [-0.085, 0.085]:
			mass(Vector3(s, 0.20, 0.42), Vector3(0.055, 0.06, 0.07), "clothgreen", 0.1, 1.1)
			gem(Vector3(s * 1.25, 0.22, 0.47), 0.026, 0.028, "yolk", false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1239")
	for i in 20:
		var a := rr(0.0, TAU)
		h_pad(Vector3(0.3 + cos(a) * rr(3.0, 6.3), y + 0.012, -5.6 + sin(a) * rr(1.5, 4.2)), rr(0.14, 0.32), "moss")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stilt_shrine:1242")
	for q: Array in [[-5.9, -7.0, 1.0], [6.3, -6.4, 1.1], [3.0, -9.6, 1.0]]:
		h_rushes(float(q[0]), y, float(q[1]), float(q[2]), 34, 1.7)


# ------------------------------------------------------------------ mixed_forest

## A slate in its frame, ghosts of sums on it, moss over a corner.
func h_slate(o: Vector3, w: float, yaw: float, lean: float, sums: int) -> void:
	var zzt := Time.get_ticks_usec()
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


## A coat hung by its collar: `o` the peg. Moths have been at it.
func h_coat(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var body := func(u: float, w: float, puff: float) -> Vector3:
		var a := TAU * u
		var half := lerpf(0.05, 0.25, smoothstep(0.0, 0.16, w)) + 0.13 * w * w
		var deep := lerpf(0.035, 0.085, smoothstep(0.0, 0.25, w)) + 0.07 * w
		var fold := 1.0 + 0.13 * sin(a * 7.0 + 0.8) * w
		return o + Vector3(cos(a) * half * fold + 0.03 * sin(w * 3.0), 0.03 - 1.06 * w - 0.05 * absf(cos(a)) * smoothstep(0.0, 0.2, w), sin(a) * deep * fold + puff)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_coat:1276")
	h_sheet(func(u: float, w: float) -> Vector3: return body.call(u, w, 0.0), 26, 13, func(u: float, w: float) -> Color:
		var hole := h_noise(u * 26.0 + 11.0, w * 13.0 + 5.0) > 0.86
		var front := absf(u - 0.25) < 0.02
		return h_mix("clothgreen", "char", 0.85 if hole or front else 0.0, lerpf(0.75, 1.15, 0.5 + 0.5 * sin(TAU * u * 7.0 + 0.8)) * (0.9 if w > 0.93 else 1.0)), 1.0, WOOD, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_coat:1280")
	for e: float in [-1.0, 1.0]:
		limb(PackedVector3Array([o + Vector3(0.19 * e, -0.13, 0.0), o + Vector3(0.30 * e, -0.42, 0.03), o + Vector3(0.33 * e, -0.74, 0.09)]), PackedFloat32Array([0.075, 0.07, 0.062]), "clothgreen", 7, 0.15)
		limb(PackedVector3Array([o + Vector3(0.326 * e, -0.68, 0.078), o + Vector3(0.334 * e, -0.77, 0.096)]), PackedFloat32Array([0.074, 0.072]), "cloth", 7)
		leaf(o + Vector3(0.015 * e, 0.03, 0.05), Vector3(0.42 * e, -0.9, 0.15), 0.24, 0.11, Vector3(0, 0.1, 1), col("cloth", 0.4), col("cloth", 0.8), 0.0)
		box(o + Vector3(0.16 * e, -0.66, 0.155), Vector3(0.14, 0.045, 0.02), "cloth", 0.25 * e)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_coat:1285")
	for k in 4:
		gem(o + Vector3(0.035, -0.28 - 0.17 * float(k), 0.115 + 0.018 * float(k)), 0.018, 0.018, H_BRASS, false)


# ------------------------------------------------------------------ necropolis_plain

## A tomb by a man who had only ever built houses. Its front to +z, 2.7 m wide. `k` which of them.
func h_tomb(k: int) -> void:
	var zzt := Time.get_ticks_usec()
	var wallrole: String = ["grave", "stone", "plaster", "grave", "lichen"][posmod(k * 3, 5)]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1294")
	var roofrole: String = [H_IRON, "tile", "dark", "tile", H_IRON][posmod(k * 2, 5)]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1295")
	var doorrole: String = ["red", "blue", "clothgreen", "ochre", "violet", "teal"][posmod(k * 5, 6)]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1296")
	var w := 2.70
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1297")
	var d := 2.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1298")
	var h := 1.95 + 0.14 * float(posmod(k * 7, 4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1299")
	var side_on := posmod(k, 3) == 1                                            # some turn their gable to the street, some their eaves
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1300")
	for y in 5:                                                                # coursed walls: front in stones, the rest plain
		var ch := h / 5.0
		var off := 0.24 * float(posmod(y, 2))
		var x := -w * 0.5
		while x < w * 0.5 - 0.05:
			var x1 := minf(x + (0.42 + off if x < -w * 0.5 + 0.01 else rr(0.42, 0.62)), w * 0.5)
			if not (y < 4 and x1 > -0.42 and x < 0.42):
				_block(Vector3((x + x1) * 0.5, (float(y) + 0.5) * ch, d * 0.5 - 0.12), Vector3((x1 - x) * 1.03, ch * 1.03, 0.30), 0.0, wallrole, 0.04)
			x = x1
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1309")
	box(Vector3(0, h * 0.5, -0.12), Vector3(w - 0.08, h, d - 0.30), wallrole, 0.0, 0.0, 0.0, 0.92, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1310")
	for s: float in [-1.0, 1.0]:                                               # quoins
		for y in 4:
			_block(Vector3(s * (w * 0.5 - 0.06), (float(y) + 0.5) * h / 4.0, d * 0.5 - 0.02), Vector3(0.34 if posmod(y, 2) == 0 else 0.24, h / 4.3, 0.24), 0.0, "chalk", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1313")
	var rise := 1.15 if posmod(k, 2) == 0 else 0.85
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1314")
	var e0 := w * 0.5 + 0.22
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1315")
	var z0 := d * 0.5 + 0.24
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1316")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1334")
	if posmod(k, 4) != 3:
		var cx := 0.72 * (1.0 if posmod(k, 2) == 0 else -1.0)
		box(Vector3(cx, h + rise * 0.72, -0.45), Vector3(0.42, 1.25, 0.42), wallrole, 0.0, 0.0, 0.0, 0.86, STONE)
		box(Vector3(cx, h + rise * 0.72 + 0.66, -0.45), Vector3(0.54, 0.10, 0.54), "dark", 0.0, 0.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1338")
	var f := d * 0.5 + 0.03                                                     # the front door, and the step swept
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1339")
	box(Vector3(0, 0.80, f - 0.10), Vector3(0.78, 1.56, 0.08), doorrole, 0.0, 0.0, 0.0, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1340")
	for q: Array in [[-0.17, 1.12], [0.17, 1.12], [-0.17, 0.48], [0.17, 0.48]]:
		box(Vector3(float(q[0]), float(q[1]), f - 0.05), Vector3(0.25, 0.50, 0.03), doorrole, 0.0, 0.0, 0.0, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1342")
	gem(Vector3(0.28, 0.80, f - 0.01), 0.035, 0.035, H_BRASS, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1343")
	for s: float in [-1.0, 1.0]:
		box(Vector3(0.46 * s, 0.80, f), Vector3(0.14, 1.62, 0.16), "chalk", 0.0, 0.0, 0.0, 0.92, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1345")
	box(Vector3(0, 1.67, f + 0.02), Vector3(1.16, 0.17, 0.24), "chalk", 0.0, 0.0, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1346")
	box(Vector3(0, 1.67, f + 0.15), Vector3(0.52, 0.10, 0.02), "dark", 0.0, 0.0, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1347")
	_block(Vector3(0, 0.07, f + 0.28), Vector3(1.10, 0.18, 0.52), 0.0, "chalk", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1348")
	var lit_w := posmod(k * 3, 7) == 1
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1349")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1361")
	for s: float in [-0.13, 0.13]:                                             # the scraper
		box(Vector3(-0.82 + s, 0.11, f + 0.34), Vector3(0.03, 0.24, 0.03), H_IRON, 0.0, 0.0, 0.0, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1363")
	box(Vector3(-0.82, 0.15, f + 0.34), Vector3(0.27, 0.045, 0.02), H_IRON, 0.0, 0.0, 0.0, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1364")
	var lp := Vector3(1.12, 0, f + 0.62)                                        # the lamp
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1365")
	lathe(lp, PackedVector2Array([Vector2(0.13, 0), Vector2(0.11, 0.10), Vector2(0.045, 0.18), Vector2(0.035, 1.75), Vector2(0.06, 1.80), Vector2(0, 1.84)]), H_IRON, 6, STONE, false, 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1366")
	bough(lp + Vector3(0, 1.78, 0), lp + Vector3(0, 2.24, 0), 0.022, 0.022, H_IRON, 4, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1367")
	bough(lp + Vector3(0, 2.24, 0), lp + Vector3(-0.27, 2.30, 0), 0.022, 0.022, H_IRON, 4, 0.10, 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1368")
	h_lantern(lp + Vector3(-0.27, 2.30, 0), 0.82, "flame", posmod(k * 7, 5) < 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_tomb:1369")
	if posmod(k, 5) == 2:                                                      # somebody brings geraniums
		lathe(Vector3(0.42, 0.15, f + 0.36), PackedVector2Array([Vector2(0.07, 0), Vector2(0.10, 0.16), Vector2(0.08, 0.16), Vector2(0, 0.14)]), "clay", 8)
		crown(Vector3(0.42, 0.40, f + 0.36), Vector3(0.13, 0.11, 0.13), "leaf", 60.0, 0.10)
		for j in 4:
			mass(Vector3(0.42 + rr(-0.09, 0.09), 0.48, f + 0.36 + rr(-0.08, 0.09)), Vector3(0.04, 0.035, 0.04), "poppy", 0.3, 1.1)


## A round barrow's skin: grass over earth, a flat crown if `flat` says so.
func h_barrow(c0: Vector3, rad: float, high: float, flat: float, top: String, foot: String, tone: float, bow := 1.25) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	const CZ := -5.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1392")
	const HIGH := 2.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1393")
	var o := on(0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1394")
	h_barrow(o, 4.5, HIGH, 0.26, "grass", "grass", 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1395")
	_solid(o + Vector3(0, 0.55, 0), Vector3(4.4, 1.2, 4.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1396")
	_solid(o + Vector3(0, 0.55, 0), Vector3(4.4, 1.2, 4.4), PI * 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1397")
	var crownp := o + Vector3(0, HIGH, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1398")
	h_sheet(func(u: float, w: float) -> Vector3:                               # worn by sitting
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := 0.92 * (1.0 - w) * (1.0 + 0.08 * sin(a * 5.0))
		return crownp + Vector3(cos(a) * d * 1.15, 0.075 - 0.10 * smoothstep(0.1, 0.8, w), 0.10 + sin(a) * d)
		, 20, 3, func(u: float, w: float) -> Color: return h_mix("drygrass", "earth", smoothstep(0.0, 0.5, w), 1.05), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1403")
	for k in 9:                                                                # a trodden way up it
		var t := float(k) / 8.0
		var z := lerpf(4.2, 1.15, t)
		var y := HIGH * (0.5 + 0.5 * cos(PI * pow(clampf((z / 4.5 - 0.26) / 0.74, 0.0, 1.0), 1.25)))
		_block(o + Vector3(0.12 * sin(t * 8.0), y + 0.02, z), Vector3(rr(0.55, 0.75), 0.13, 0.30), rr(-0.12, 0.12), "grave", 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1408")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1421")
	_put(crownp + Vector3(0, 0.06, 0.15), 0.0, func() -> void:                    # nine bowls, set out towards the nine
		cloth(Vector3(0.62, 0.02, -0.28), Vector3(1.10, 0.0, -0.28), Vector3(1.12, -0.10, 0.36), Vector3(0.62, 0.0, 0.36), "linen", 0.01, 4)
		mass(Vector3(0.82, 0.08, 0.02), Vector3(0.15, 0.085, 0.10), "ochre", 0.1, 1.0, 0.0, 1.0, STONE)
		for k in 9:
			var a := PI + PI * (float(k) + 0.5) / 9.0
			lathe(Vector3(cos(a) * 0.72, -0.02, sin(a) * 0.62 + 0.05), PackedVector2Array([Vector2(0.035, 0), Vector2(0.085, 0.05), Vector2(0.09, 0.075), Vector2(0.07, 0.065), Vector2(0, 0.03)]), "clay" if posmod(k, 2) == 0 else H_BRONZE, 8))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1427")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1458")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _kings_picnic:1472")
	tufts(0, -4.0, 9.0, 7.0, 70, "drygrass", 0.38, "", 4.8)


# ------------------------------------------------------------------ oasis

## The measure of the water: a black stone with its hundred notches, six runnels going out from it under the palms.
func _sharing_stone() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -3.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1480")
	const RAD := 2.35
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1481")
	var o := on(0, CZ, 0.30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1482")
	h_sheet(func(u: float, w: float) -> Vector3:                               # clear water over a bright floor
		var a := TAU * (u if u < 1.0 else 0.0)
		var d := RAD * (1.0 - w)
		return o + Vector3(cos(a) * d, 0.012 * sin(d * 9.0 + sin(a * 3.0)), sin(a) * d)
		, 30, 9, func(u: float, w: float) -> Color:
			var q := h_noise(cos(TAU * u) * 6.0 * (1.0 - w) + 20.0, sin(TAU * u) * 6.0 * (1.0 - w) + 20.0)
			return h_mix("turquoise", "teal", smoothstep(0.35, 0.95, w) * 0.8, 1.05).lerp(col("ice", 0.6), smoothstep(0.66, 0.80, q) * 0.55), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1489")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1501")
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		if sin(a) < 0.7:
			_solid(o + _ring_pt(a, RAD + 0.17), Vector3(0.5, 0.7, 1.7), -a)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1505")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1528")
	var top := 1.36                                                            # the stone
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1529")
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * floorf(u * 6.0 + 0.001) / 6.0 + PI / 6.0
		var d := lerpf(0.46, 0.35, w) * (1.0 + 0.03 * sin(w * 17.0 + a * 3.0))
		return o + Vector3(cos(a) * d, -0.15 + (top + 0.15) * w + (0.07 * cos(a * 1.0 + 2.0) if w > 0.99 else 0.0), sin(a) * d)
		, 6, 9, func(u: float, w: float) -> Color: return h_mix("dark", "glassblack", 0.45 + 0.35 * h_noise(u * 6.0, w * 9.0), 1.0).lerp(col("teal", 0.5), 0.5 * smoothstep(0.25, 0.10, w)), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1534")
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u + PI / 6.0
		return o + Vector3(cos(a) * 0.35 * (1.0 - w), top + 0.07 * cos(a + 2.0) * (1.0 - w), sin(a) * 0.35 * (1.0 - w)), 6, 1, func(_u: float, _w: float) -> Color: return h_mix("dark", "stone", 0.35, 1.05), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1537")
	_solid(o + Vector3(0, 0.6, 0), Vector3(0.9, 1.5, 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1538")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1555")
	lathe(o + Vector3(0, 1.22, 0), PackedVector2Array([Vector2(0.375, 0), Vector2(0.405, 0.03), Vector2(0.375, 0.07)]), H_BRASS, 12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1556")
	for k in 5:                                                                # the cups, on their chains
		var a := [0.15, 1.15, 2.05, 3.3, 4.9][k] as float
		var f := o + _ring_pt(a, 0.40) + Vector3(0, 1.25, 0)
		var l: float = [0.55, 0.72, 0.48, 0.6, 0.6][k]
		for j in 9:
			gem(f + _ring_pt(a, 0.02 + 0.05 * float(j) / 9.0) - Vector3(0, l * (float(j) + 0.5) / 9.0, 0), 0.016, 0.034, H_BRONZE, false)
		var cp := f + _ring_pt(a, 0.10) - Vector3(0, l + 0.14, 0)
		lathe(cp, PackedVector2Array([Vector2(0.045, 0), Vector2(0.075, 0.05), Vector2(0.085, 0.14), Vector2(0.075, 0.14), Vector2(0.0, 0.05)]), H_BRASS, 9, STONE, false, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1564")
	for q: Array in [[-5.4, -6.6, 1.05], [-2.6, -9.2, 1.25], [3.3, -8.8, 1.1], [6.0, -5.6, 1.2], [-6.9, -1.4, 0.95], [6.8, -0.4, 0.9]]:
		_tree(on(float(q[0]), float(q[1])), "palm", float(q[2]) * 0.72)
		_solid(on(float(q[0]), float(q[1]), 1.5), Vector3(0.6, 3.0, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _sharing_stone:1567")
	patch(0, CZ, 9.2, 7.4, "grass", 0.02, 5, 36, 0.06, 0.62)


## Which way the k-th runnel goes: none of them across his path.
func h_runnel(k: int) -> float:
	var zzt := Time.get_ticks_usec()
	return PI * 0.5 + (0.62 + (TAU - 1.24) * float(k) / 5.0)


## A frond of a date palm: `l` long, bowed over by its own weight.
func h_frond(o: Vector3, dir: Vector3, l: float, droop: float, tone := 1.0) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_frond:1578")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_frond:1579")
	for i in 8:
		var t := float(i) / 7.0
		pts.append(o + dir * l * t - Vector3(0, droop * l * t * t, 0))
		rs.append(lerpf(0.055, 0.012, t))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_frond:1583")
	limb(pts, rs, "palm", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_frond:1584")
	for i in 17:
		var t := lerpf(0.12, 1.0, float(i) / 16.0)
		var f := along(pts, t)
		var fwd := (along(pts, minf(t + 0.05, 1.0)) - along(pts, t - 0.05)).normalized()
		var side := fwd.cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			leaf(f, side * s + fwd * 0.75 + Vector3(0, -0.28, 0), l * 0.23 * (1.0 - 0.55 * absf(t - 0.45)), 0.10, Vector3.UP, col("palm", r(), 0.62 * tone), col("palm", r(), 1.12 * tone), 0.6, 1.0, false, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_frond:1591")
	return pts


func h_dove(o: Vector3, yaw: float, flying := false) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var foot := on(-2.9, -4.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1611")
	var head := foot + Vector3(3.7, 9.4, 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1612")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1613")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1614")
	for i in 39:                                                               # the trunk, ringed by every frond it ever had
		var t := float(i) / 38.0
		var q := foot.lerp(head, t)
		q.x = foot.x + 3.7 * pow(t, 1.55)
		q.y = foot.y - 0.2 + 9.6 * sin(t * PI * 0.5 * 0.94) / sin(PI * 0.5 * 0.94)
		pts.append(q)
		rs.append(lerpf(0.52, 0.27, pow(t, 0.6)) * (1.11 if posmod(i, 2) == 0 else 0.92))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1621")
	limb(pts, rs, "wood", 9, 0.16)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1622")
	var top := pts[38]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1623")
	mass(top + Vector3(0, 0.1, 0), Vector3(0.42, 0.55, 0.42), "bark", 0.3, 1.1, 0.0, 1.0, LEAF)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1624")
	_solid(foot + Vector3(0.2, 1.3, 0), Vector3(0.9, 2.6, 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1625")
	var ribs: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1626")
	for i in 30:
		var a := 2.4 * float(i)
		var up := lerpf(1.15, -0.35, float(i) / 29.0)
		ribs.append(h_frond(top + Vector3(0, 0.35 * up, 0), (_ring_pt(a, 1.0) + Vector3(0, up, 0)).normalized(), rr(3.5, 4.4), 0.42 + 0.15 * r(), lerpf(1.15, 0.8, float(i) / 29.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1630")
	for k in 7:                                                                # dates, in their season
		var a := 0.9 * float(k)
		var q := top + _ring_pt(a, 0.62) - Vector3(0, 0.45, 0)
		bough(top, q, 0.03, 0.02, "orange", 4, 0.1, 2)
		for j in 9:
			mass(q + Vector3(rr(-0.13, 0.13), -0.05 - 0.055 * float(j), rr(-0.13, 0.13)), Vector3(0.055, 0.075, 0.055), "amber" if posmod(j, 3) != 0 else "needle", 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1636")
	var dyes := ["ochre", "blue", "red", "linen", "orange", "violet", "jade", "skyblue", "rose", "yolk", "cloth", "turquoise"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1637")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1651")
	var s0 := top + Vector3(-0.75, -0.35, 0.95)                                  # the red silk, with its one knot
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1652")
	bough(top + Vector3(0, 0.05, 0.1), s0, 0.05, 0.035, "wood", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1653")
	var sl := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1654")
	for k in 12:
		sl.append(s0 + Vector3(0.10 * sin(float(k) * 0.9), -0.36 * float(k), 0.05 * cos(float(k))))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1656")
	for a: float in [0.0, 1.3]:
		h_ribbon(sl, 0.13, "poppy", false, Vector3(sin(a), 0, cos(a)), 1.0, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1658")
	mass(sl[6], Vector3(0.18, 0.15, 0.17), "poppy", 0.25, 1.15, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1659")
	for k in 8:
		leaf(sl[11], Vector3(rr(-0.35, 0.35), -1, rr(-0.35, 0.35)), 0.36, 0.05, Vector3(0, 0, 1), col("poppy", r()), col("red", r(), 1.2), 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1661")
	for k in 17:                                                               # pegs up the lean of it
		var t := 0.10 + 0.047 * float(k)
		var q := along(pts, t)
		var side := Vector3(0, 0, 1) if posmod(k, 2) == 0 else Vector3(-0.75, 0.25, 0.65)
		bough(q + side * 0.2, q + side * (lerpf(0.52, 0.30, t) + 0.30), 0.035, 0.028, "dead", 5, 0.04, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1666")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1679")
	for q: Array in [[-1.55, -4.5, 0.48, 0.4], [-2.35, -3.65, 0.48, 1.4], [-3.6, -3.75, 0.48, -0.5], [1.6, -2.6, 0.02, -1.2], [2.0, -2.2, 0.02, 2.2], [1.2, -3.1, 0.02, 0.6], [2.7, -3.2, 0.02, -2.4], [-1.7, -2.1, 0.02, 0.9]]:
		h_dove(on(float(q[0]), float(q[1]), float(q[2])), float(q[3]))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1681")
	for q: Array in [[2.9, 3.4, -2.6, 1.2], [3.8, 4.4, -3.6, 0.9], [-3.9, 5.2, -2.4, -0.7]]:
		h_dove(Vector3(float(q[0]), float(q[1]), float(q[2])), float(q[3]), true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1683")
	patch(0, -4.0, 6.6, 5.2, "sand", 0.025, 4, 32, 0.08, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _palm_of_debts:1684")
	tufts(-1.0, -5.5, 6.0, 4.0, 40, "palm", 0.34, "", 2.4)


# ------------------------------------------------------------------ obsidian_fields

## A blade of volcanic glass: `h` high, `rad` wide at the foot, its point off by `lean`. `warm`: how much fire lies on it from `from`.
func h_shard(o: Vector3, h: float, rad: float, lean: Vector3, warm := 0.0, from := Vector3.ZERO) -> void:
	var zzt := Time.get_ticks_usec()
	var sides := 4 + int(r() * 2.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1692")
	var t0 := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1693")
	var ring := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1694")
	var mid := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1695")
	for k in sides:
		var a := t0 + TAU * (float(k) + rr(-0.25, 0.25)) / float(sides)
		ring.append(o + _ring_pt(a, rad * rr(0.75, 1.15)) - Vector3(0, 0.15, 0))
		mid.append(o + lean * 0.45 + _ring_pt(a + 0.12, rad * rr(0.55, 0.85)) + Vector3(0, h * rr(0.42, 0.62), 0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1699")
	var tip := o + lean + Vector3(0, h, 0) + _ring_pt(t0, rad * 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_shard:1700")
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


## One of her pots: t 0 a seed in bare earth, 0.6 in full flower, 1 a brown stalk.
func h_pot(o: Vector3, t: float, flower: String, fire: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var s := rr(0.95, 1.30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1723")
	var to := (fire - o)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1724")
	to.y = 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1725")
	var u := to.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1726")
	lathe(o, PackedVector2Array([Vector2(0.105, 0), Vector2(0.150, 0.18), Vector2(0.175, 0.19), Vector2(0.175, 0.25), Vector2(0.145, 0.25), Vector2(0.135, 0.215), Vector2(0, 0.215)]) if s > 1.0 else
		PackedVector2Array([Vector2(0.09, 0), Vector2(0.155, 0.10), Vector2(0.145, 0.20), Vector2(0.165, 0.24), Vector2(0.14, 0.24), Vector2(0.13, 0.21), Vector2(0, 0.21)]), ["clay", "clayrose", "tile"][int(r() * 2.99)], 10, STONE, false, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1728")
	lathe(o + Vector3(0, 0.218, 0), PackedVector2Array([Vector2(0.135, 0), Vector2(0, 0.02)]), "earth", 10, STONE, false, 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1729")
	var side := u.cross(Vector3.UP)                                              # the fire on its near cheek
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1730")
	for k in 3:
		var b := (u + side * (float(k) - 1.0) * 0.45).normalized()
		var b1 := (u + side * (float(k) - 1.5) * 0.45).normalized()
		var b2 := (u + side * (float(k) - 0.5) * 0.45).normalized()
		quad(o + b1 * 0.122 + Vector3(0, 0.02, 0), o + b2 * 0.122 + Vector3(0, 0.02, 0), o + b2 * 0.172 + Vector3(0, 0.17, 0), o + b1 * 0.172 + Vector3(0, 0.17, 0), b, h_mix("ember", "clay", 0.45, 0.8), STONE, true, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1735")
	var e := o + Vector3(0, 0.22, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1736")
	if t < 0.12:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1738")
	if t < 0.30:                                                               # up overnight
		for k in 2 + int(t * 14.0):
			var a := 2.4 * float(k)
			leaf(e + Vector3(0, 0.03 * float(k), 0), _ring_pt(a, 1.0) + Vector3(0, 0.9, 0), 0.10 + 0.35 * t, 0.06, Vector3.UP, col("palm", r(), 1.0), col("palm", r(), 1.3), 0.1)
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1743")
	var age := clampf((t - 0.68) / 0.32, 0.0, 1.0)                               # 0 in flower, 1 dead
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1744")
	var h := lerpf(0.34, 0.84, smoothstep(0.28, 0.55, t)) * s
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1745")
	var bend := Vector3(rr(-0.06, 0.06), 0, rr(-0.06, 0.06)) + _ring_pt(rr(0.0, TAU), 0.24 * age)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1746")
	var top := e + Vector3(0, h * (1.0 - 0.30 * age), 0) + bend
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1747")
	var green := "palm" if age < 0.35 else ("drygrass" if age < 0.75 else "bark")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1748")
	var st := PackedVector3Array([e, e + Vector3(0, h * 0.6, 0) + bend * 0.2, top + Vector3(0, 0.05 * age, 0) - bend * 0.25, top - Vector3(0, 0.16 * age, 0)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1749")
	limb(st, PackedFloat32Array([0.018, 0.014, 0.012, 0.010]), green, 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1750")
	for k in 7:
		var f := along(st, 0.10 + 0.085 * float(k))
		leaf(f, _ring_pt(2.4 * float(k), 1.0) + Vector3(0, 0.55 - 1.9 * age, 0), 0.26 - 0.015 * float(k), 0.095 * (1.0 - 0.45 * age), Vector3.UP, col(green, r(), 0.8), col(green, r(), 1.15), 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1753")
	if t < 0.44:                                                               # in bud
		gem(st[3] + Vector3(0, 0.05, 0), 0.040, 0.075, flower, false)
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1756")
	var full := smoothstep(0.42, 0.56, t)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1757")
	var fc := flower if age < 0.70 else "needle"
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1758")
	var hd := st[3]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1759")
	for ring in 2:
		for k in 9:
			var a := TAU * (float(k) + 0.5 * float(ring)) / 9.0
			if age > 0.3 and r() < age * 0.7:                                       # its petals are on the ground
				leaf(on(o.x + rr(-0.3, 0.3), o.z + rr(-0.3, 0.3), 0.06), Vector3(rr(-1, 1), 0.05, rr(-1, 1)), 0.09, 0.06, Vector3.UP, col(fc, r(), 0.9), col(fc, r(), 0.9), 0.0)
				continue
			leaf(hd, (_ring_pt(a, 1.0) + u * 0.12 + Vector3(0, 0.25 + 0.6 * float(ring) - 1.7 * age, 0)), 0.24 * full * (1.0 - 0.25 * age), 0.12 * full, Vector3.UP, col(fc, r(), 0.85), col(fc, r(), 1.2), 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1766")
	mass(hd + Vector3(0, 0.02, 0), Vector3(0.060, 0.045, 0.060) * full, "yolk" if age < 0.5 else "bark", 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_pot:1767")
	for k in 5:                                                                # and red light under the petals
		var a := TAU * float(k) / 5.0
		if age < 0.4:
			leaf(hd - Vector3(0, 0.022, 0), _ring_pt(a, 1.0) + Vector3(0, 0.10, 0), 0.10, 0.05, Vector3.DOWN, col("ember", r(), 0.8), col("ember", r(), 0.65), 0.15, 1.0, true)


## Her nursery: one warm crack in all that glass, and round it every age a flower has.
func _ember_nursery() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -2.55
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1776")
	var fire := on(0, CZ, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1777")
	patch(0, -2.2, 5.6, 4.6, "glassblack", 0.02, 4, 30, 0.10, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1778")
	for i in 26:                                                               # plates of glass, tilted up at the crack
		var a := TAU * (float(i) + rr(-0.3, 0.3)) / 26.0
		var d := 1.0 if posmod(i, 2) == 0 else rr(1.6, 1.9)
		var q := on(cos(a) * (0.75 + 1.05 * d), CZ + sin(a) * (0.12 + 0.62 * d), 0.03)
		mass(q, Vector3(rr(0.30, 0.52), 0.075, rr(0.24, 0.40)), "glassblack", 0.4, 1.7, 0.0, 1.0, LEAF)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1783")
	var wide := func(x: float) -> float: return maxf(0.17 * pow(maxf(1.0 - pow(absf(x) / 0.98, 2.2), 0.0), 0.7) * 1.4 + 0.035 * sin(x * 23.0) * (1.0 - absf(x)), 0.004)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1784")
	var mid := func(x: float) -> float: return 0.12 * sin(x * 3.4) + 0.05 * sin(x * 11.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1785")
	for lay: Array in [[1.0, 0.115, "ember", 0.55], [0.74, 0.125, "ember", 1.0], [0.36, 0.135, "flame", 1.0]]:         # the fissure: red, orange, white-gold
		h_sheet(func(u: float, w: float) -> Vector3:
			var x := (u * 2.0 - 1.0) * 0.98 * lerpf(0.86, 1.0, float(lay[0]))
			return on(x, CZ + float(mid.call(x)) + (w * 2.0 - 1.0) * float(wide.call(x)) * float(lay[0]), float(lay[1]))
			, 26, 2, func(u: float, w: float) -> Color: return col(String(lay[2]), h_noise(u * 13.0, w * 2.0), float(lay[3])), -1.0, STONE, true, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1790")
	for e: float in [-1.0, 1.0]:                                               # its lips
		for k in 13:
			var x := lerpf(-1.02, 1.02, float(k) / 12.0)
			var q := on(x, CZ + float(mid.call(x)) + e * (float(wide.call(x)) + 0.09), 0.09)
			h_shard(q, rr(0.10, 0.24), rr(0.07, 0.13), Vector3(rr(-0.05, 0.05), 0, e * 0.06), 0.9, on(x, CZ, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1795")
	var tints := ["poppy", "yolk", "violet", "white", "orange", "skyblue", "pink", H_GOLD]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1796")
	for i in 20:                                                               # twenty pots, a life in a ring
		var a := PI * 0.5 + TAU * (float(i) + 0.5) / 20.0
		var q := on(cos(a) * 2.25, CZ + sin(a) * 1.42, 0.06)
		h_pot(q, float(i) / 19.0, tints[posmod(i * 3, 8)], fire)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1800")
	for i in 26:                                                               # sparks and heat going up
		var t := r()
		gem(fire + Vector3(rr(-0.8, 0.8) * (1.0 - 0.4 * t), 0.1 + 1.9 * t * t, rr(-0.12, 0.12)), rr(0.008, 0.017), 0.022, "ember" if t > 0.4 else "flame", true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1803")
	for i in 19:                                                               # the cold glass standing round, with its back to the wind
		var a := PI * (1.0 + (float(i) + 0.5) / 19.0)
		var d := rr(1.0, 1.25) * (1.0 if posmod(i, 2) == 0 else 1.28)
		var q := on(cos(a) * 3.35 * d, CZ + 0.15 + sin(a) * 2.35 * d)
		h_shard(q, rr(0.9, 1.7) + 1.35 * pow(-sin(a), 2.0) * (1.0 if posmod(i, 2) == 0 else 0.7), rr(0.30, 0.50), Vector3(cos(a), 0, sin(a)) * rr(0.25, 0.7), 1.25, fire + Vector3(0, 0.2, 0))
		_solid(q + Vector3(0, 0.6, 0), Vector3(0.7, 1.6, 0.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1809")
	_put(on(-1.55, -0.45, 0.03), 0.5, func() -> void:                            # tomorrow's: a basket, a pot, a paper of seed, her can
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.17, 0), Vector2(0.23, 0.14), Vector2(0.25, 0.17), Vector2(0.21, 0.17), Vector2(0, 0.10)]), "straw", 10)
		for k in 9:
			var a := PI * float(k) / 9.0
			var a2 := PI * float(k + 1) / 9.0
			bough(Vector3(cos(a) * 0.23, 0.15 + sin(a) * 0.24, 0), Vector3(cos(a2) * 0.23, 0.15 + sin(a2) * 0.24, 0), 0.016, 0.016, "straw", 4, 0.0, 1)
		for k in 3:
			box(Vector3(-0.09 + 0.09 * float(k), 0.19, 0.02), Vector3(0.075, 0.11, 0.015), "linen", 0.2 * float(k), 0.1, -0.3)
			gem(Vector3(-0.09 + 0.09 * float(k), 0.20, 0.035), 0.016, 0.018, ["poppy", "yolk", "violet"][k], false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _ember_nursery:1818")
	_put(on(1.75, -0.55, 0.03), -0.6, func() -> void:
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 0), Vector2(0.15, 0.24), Vector2(0.10, 0.29), Vector2(0.07, 0.29), Vector2(0, 0.24)]), "verdigris", 10)
		limb(PackedVector3Array([Vector3(0.13, 0.07, 0), Vector3(0.28, 0.20, 0), Vector3(0.38, 0.33, 0)]), PackedFloat32Array([0.030, 0.022, 0.020]), "verdigris", 6)
		lathe(Vector3(0.39, 0.33, 0), PackedVector2Array([Vector2(0.02, 0), Vector2(0.055, 0.035), Vector2(0, 0.04)]), H_BRASS, 8)
		limb(PackedVector3Array([Vector3(-0.13, 0.08, 0), Vector3(-0.27, 0.16, 0), Vector3(-0.22, 0.32, 0), Vector3(-0.06, 0.30, 0)]), PackedFloat32Array([0.016, 0.018, 0.018, 0.016]), "verdigris", 5))


## The one in the glass: a man seen flat and dark, his shoulder to us, his head already turned away.
func h_late(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var dim := h_mix("glassblack", "feather", 0.20, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1828")
	var pale := h_mix("glassblack", "skin", 0.38, 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1829")
	var disc := func(c0: Vector3, rx: float, ry: float, lean: float, cc: Color) -> void:
		for k in 14:
			var a := TAU * float(k) / 14.0
			var a2 := TAU * float(k + 1) / 14.0
			h_face(c0, c0 + Vector3(cos(a) * rx, sin(a) * ry, 0).rotated(Vector3.BACK, lean), c0 + Vector3(cos(a2) * rx, sin(a2) * ry, 0).rotated(Vector3.BACK, lean), cc, cc, cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1834")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1844")
	strip.call([Vector2(-0.12, 0.0), Vector2(-0.10, 0.45), Vector2(-0.07, 0.90)], [0.055, 0.065, 0.10], dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1845")
	strip.call([Vector2(0.17, 0.0), Vector2(0.11, 0.45), Vector2(0.07, 0.90)], [0.055, 0.065, 0.10], dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1846")
	strip.call([Vector2(0.0, 0.72), Vector2(0.0, 1.02), Vector2(0.01, 1.32), Vector2(0.02, 1.44), Vector2(0.03, 1.53)], [0.19, 0.155, 0.215, 0.18, 0.06], dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1847")
	strip.call([Vector2(-0.18, 1.38), Vector2(-0.29, 1.12), Vector2(-0.20, 0.88)], [0.055, 0.05, 0.035], dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1848")
	strip.call([Vector2(0.20, 1.38), Vector2(0.36, 1.22), Vector2(0.22, 1.46)], [0.055, 0.045, 0.035], dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1849")
	disc.call(o + Vector3(0.045, 1.655, 0.001), 0.095, 0.125, -0.12, pale)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1850")
	disc.call(o + Vector3(0.018, 1.695, 0.002), 0.105, 0.105, 0.2, dim)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1851")
	disc.call(o + Vector3(0.21, 1.49, 0.002), 0.035, 0.04, 0.0, pale)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd h_late:1852")
	strip.call([Vector2(0.20, 1.50), Vector2(0.11, 1.60)], [0.014, 0.010], h_mix("glassblack", H_SILVER, 0.8))
