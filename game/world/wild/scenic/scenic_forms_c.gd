extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, third hand (pine_upland to witchwood): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["resin_saint", "echo_saw", "ladder_town", "the_kiss", "drowned_bell", "silt_library", "ship_of_birds", "salt_widow", "judges_baobab",
	"elephants_road", "rain_from_below", "staircase_house", "sky_drum", "sauna_for_the_dead", "wolf_mother", "hedge_door", "aurora_strings",
	"horse_poles", "hay_cathedral",   # theme-lint: ok (ids of data/surfacing/scenic.json)
	"glow_stair", "slow_drop", "piano_field", "poppy_line", "gourd_council", "crooked_house"]

# colour roles of scenic_palette.json whose names the theme lint reads as goods
const GILT := "gold"   # theme-lint: ok (a colour role)
const PALE := "silver"   # theme-lint: ok (a colour role)
const STEEL := "iron"   # theme-lint: ok (a colour role)
const YELLOW := "brass"   # theme-lint: ok (a colour role)
const BELL := "bronze"   # theme-lint: ok (a colour role)
const CROOKED := "witch_tree"   # theme-lint: ok (a variant of biome_flora.json)


# ------------------------------------------------------------------ this hand's own tools

## A shaped skin: `pos` (u, v: 0..1) -> Vector3, `shade` (middle, normal, chance) -> Color, its alpha the openness; 0 leaves
## the facet out (a hole), over 1 lets it glow. `side` 1 or -1: which way it looks.
func h_sheet(nu: int, nv: int, pos: Callable, shade: Callable, side := 1.0, kind := STONE) -> void:
	var pts := PackedVector3Array()
	for j in nv + 1:
		for i in nu + 1:
			var q: Vector3 = pos.call(float(i) / float(nu), float(j) / float(nv))
			pts.append(q)
	var w := nu + 1
	for j in nv:
		for i in nu:
			var a := pts[j * w + i]
			var b := pts[j * w + i + 1]
			var d := pts[(j + 1) * w + i + 1]
			var e := pts[(j + 1) * w + i]
			if posmod(i + j, 2) == 0:
				_h_facet(a, b, d, shade, side, kind, i * 2 + j * 131)
				_h_facet(a, d, e, shade, side, kind, i * 2 + 1 + j * 131)
			else:
				_h_facet(a, b, e, shade, side, kind, i * 2 + j * 131)
				_h_facet(b, d, e, shade, side, kind, i * 2 + 1 + j * 131)


func _h_facet(a: Vector3, b: Vector3, d: Vector3, shade: Callable, side: float, kind: float, k: int) -> void:
	var nm := (b - a).cross(d - a) * side
	if nm.length() < 1e-7:
		return
	nm = nm.normalized()
	var cc: Color = shade.call((a + b + d) / 3.0, nm, VoxelVolume.hash3(k, sd, 77))
	if cc.a <= 0.0:
		return
	var lit := cc.a > 1.0
	cc.a = minf(cc.a, 1.0)
	tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, false, lit)


## Smooth chance in space, 0..1.
func h_noise(q: Vector3) -> float:
	var f := q.floor()
	var t := q - f
	t = t * t * (Vector3(3, 3, 3) - 2.0 * t)
	var x := int(f.x)
	var y := int(f.y)
	var z := int(f.z)
	var o := PackedFloat32Array()
	for k in 2:
		var a := lerpf(VoxelVolume.hash3(x, y, z + k), VoxelVolume.hash3(x + 1, y, z + k), t.x)
		var b := lerpf(VoxelVolume.hash3(x, y + 1, z + k), VoxelVolume.hash3(x + 1, y + 1, z + k), t.x)
		o.append(lerpf(a, b, t.y))
	return lerpf(o[0], o[1], t.z)


## The usual shade of a skin: one role, light above and dark below, `cap` on what lies level.
func h_plain(role: String, tone := 1.0, cap := "", cap_t := 0.7) -> Callable:
	return func(_mid: Vector3, nm: Vector3, h: float) -> Color:
		var cc := col(cap if cap != "" and nm.y > cap_t else role, h, tone * lerpf(0.72, 1.12, nm.y * 0.5 + 0.5))
		cc.a = lerpf(0.6, 1.0, nm.y * 0.5 + 0.5)
		return cc


## Rock in beds: a role to every `step` metres of height, the beds wandering a little.
func h_banded(roles: PackedStringArray, step: float, tone := 1.0, wander := 0.6) -> Callable:
	return func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var y := mid.y + wander * (h_noise(mid * 0.35) - 0.5) * 2.0
		var k := int(floor(y / step))
		var role := roles[posmod(int(VoxelVolume.hash3(k, 5, 19) * 97.0), roles.size())]
		var cc := col(role, h, tone * lerpf(0.74, 1.12, nm.y * 0.5 + 0.5) * (0.88 + 0.2 * VoxelVolume.hash3(k, 9, 3)))
		cc.a = lerpf(0.62, 1.0, nm.y * 0.5 + 0.5)
		return cc


## A flat shape in the plane of `t` (its x, y; it looks along z), a fan round its own middle.
func h_poly(t: Transform3D, pts: PackedVector2Array, role: String, tone := 1.0, lit := false, both := false, kind := STONE) -> void:
	var m := Vector2.ZERO
	for q in pts:
		m += q
	m /= float(pts.size())
	var nm := t.basis.z.normalized()
	var ce := t * Vector3(m.x, m.y, 0)
	var cc := col(role, r(), tone)
	cc.a = 0.95
	for i in pts.size():
		var a := pts[i]
		var b := pts[posmod(i + 1, pts.size())]
		tri(ce, t * Vector3(a.x, a.y, 0), t * Vector3(b.x, b.y, 0), nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


func h_disc(rx: float, ry: float, sides := 12, ox := 0.0, oy := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in sides:
		var a := TAU * float(i) / float(sides)
		o.append(Vector2(ox + cos(a) * rx, oy + sin(a) * ry))
	return o


## A stroke in the plane of `t`.
func h_stroke(t: Transform3D, a: Vector2, b: Vector2, w: float, role: String, tone := 1.0, lit := false) -> void:
	var s := (b - a).orthogonal().normalized() * w * 0.5
	h_poly(t, PackedVector2Array([a - s, b - s, b + s, a + s]), role, tone, lit)


func h_plane(at: Vector3, yaw := 0.0, lean := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), at)


## Blades: cheap grass, two triangles a blade. `keep` (x, z) -> bool leaves places out.
func h_blades(x: float, z: float, rx: float, rz: float, count: int, role: String, high: float, w := 0.05, keep := Callable(), tone := 1.0, square := false) -> void:
	for i in count:
		var px := rr(-1.0, 1.0)
		var pz := rr(-1.0, 1.0)
		var h := high * rr(0.65, 1.2)
		var lean_v := Vector3(rr(-0.35, 0.35), 1.0, rr(-0.35, 0.35))
		var a := r() * TAU
		var t := r()
		if (not square and px * px + pz * pz > 1.0) or (keep.is_valid() and not bool(keep.call(x + px * rx, z + pz * rz))):
			continue
		var o := on(x + px * rx, z + pz * rz, -0.02)
		var s := Vector3(cos(a), 0, sin(a)) * w
		var c0 := col(role, t, tone * 0.62)
		var c1 := col(role, t, tone * 1.12)
		c0.a = 0.6
		tri(o - s, o + s, o + lean_v * h, (Vector3.UP * 1.4 + s.cross(lean_v).normalized()).normalized(), c0, c0, c1, Vector3(0, 0, 0.6), leaf_kind, Vector2(o.x, o.z), true)


## A way over the ground through `pts` (x, z), `w` wide.
func h_path(pts: PackedVector2Array, w: float, role: String, lift := 0.035, tone := 1.0, step := 0.8) -> void:
	var fine := PackedVector2Array()
	for i in pts.size() - 1:
		var k := maxi(1, int(pts[i].distance_to(pts[i + 1]) / step))
		for j in k:
			fine.append(pts[i].lerp(pts[i + 1], float(j) / float(k)))
	fine.append(pts[pts.size() - 1])
	var rows: Array[PackedVector3Array] = []
	for i in fine.size():
		var d := (fine[mini(i + 1, fine.size() - 1)] - fine[maxi(i - 1, 0)]).normalized().orthogonal()
		var row := PackedVector3Array()
		for k in 5:
			var s := (float(k) - 2.0) * 0.5
			var edge := absf(s) > 0.9
			var q := fine[i] + d * w * 0.5 * s * (rr(0.8, 1.15) if edge else 1.0)
			row.append(on(q.x, q.y, 0.004 if edge else lift))
		rows.append(row)
	for i in rows.size() - 1:
		for k in 4:
			var cc := col(role, r(), tone * rr(0.94, 1.06)).lerp(col(role, 0.5, tone), 0.5)
			cc.a = 1.0
			quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, cc)


func h_water(a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	var m := (a + b + d + e) * 0.25
	for q: Vector3 in [m, a, b, m, b, d, m, d, e, m, e, a]:
		still.append(q.rotated(Vector3.UP, turn_y) + org)


## Water that lies level whatever the slope: a pool with a shore of its own shape, within a bank of `role`. Gives back the
## height of the water. `wild`: how far the shore wanders from the oval.
func h_basin(x: float, z: float, rx: float, rz: float, role: String, bank := 1.0, crest := 0.10, tone := 1.0, wild := 0.10) -> float:
	const N := 36
	var ph := VoxelVolume.hash3(int(x * 9.0), int(z * 9.0), sd) * TAU
	var shore := func(a: float) -> float:
		return 1.0 + wild * (0.6 * sin(2.0 * a + ph) + 0.7 * sin(3.0 * a + ph * 2.3) + 0.35 * sin(7.0 * a + ph) + 0.2 * sin(11.0 * a)) - wild * 0.9
	var top := gy(x, z)
	for i in 12:
		var a := TAU * float(i) / 12.0
		top = maxf(top, gy(x + cos(a) * rx, z + sin(a) * rz))
	top += 0.06
	for i in N:
		var a0 := TAU * float(i) / float(N)
		var a1 := TAU * float(posmod(i + 1, N)) / float(N)
		var k0: float = shore.call(a0)
		var k1: float = shore.call(a1)
		for q: Vector3 in [Vector3(x, top, z), Vector3(x + cos(a0) * rx * k0, top, z + sin(a0) * rz * k0), Vector3(x + cos(a1) * rx * k1, top, z + sin(a1) * rz * k1)]:
			still.append(q.rotated(Vector3.UP, turn_y) + org)
	var ring := func(u: float, w: float) -> Vector3:
		var i := posmod(roundi(u * float(N)), N)
		var a := TAU * float(i) / float(N)
		var n1 := VoxelVolume.hash3(i, 4, sd)
		var k := int(roundf(w * 3.0))
		var kk: float = shore.call(a)
		var out: float = [-0.25, 0.05 + 0.25 * n1, bank * 0.5, bank * (0.8 + 0.7 * n1)][k]
		var px := x + cos(a) * (rx * kk + out)
		var pz := z + sin(a) * (rz * kk + out)
		var g0 := gy(px, pz)
		var y: float = [top - 0.10, maxf(top + crest * (0.6 + 0.8 * n1), g0 + 0.02), lerpf(maxf(top + crest * 0.5, g0), g0, 0.4) + 0.03, g0 - 0.03][k]
		return Vector3(px, y, pz)
	h_sheet(N, 3, ring, h_plain(role, tone))
	return top


## A small bird on the wing: two bent wings and a forked tail.
func h_flying(at: Vector3, yaw: float, span: float, role: String, belly := "", tail := true, lift := 0.25) -> void:
	_put(at, yaw, func() -> void:
		var c0 := col(role, r(), 1.0)
		var c1 := col(belly if belly != "" else role, r(), 1.0)
		var l := span * 0.32
		tri(Vector3(0, 0, l), Vector3(-l * 0.28, 0.0, 0), Vector3(l * 0.28, 0.0, 0), Vector3.UP, c0, c0, c0, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(Vector3(0, 0, l), Vector3(-l * 0.28, 0.0, 0), Vector3(0, -l * 0.3, 0), Vector3(-1, -1, 0).normalized(), c1, c1, c1, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(Vector3(0, 0, l), Vector3(l * 0.28, 0.0, 0), Vector3(0, -l * 0.3, 0), Vector3(1, -1, 0).normalized(), c1, c1, c1, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(Vector3(-l * 0.28, 0, 0), Vector3(l * 0.28, 0, 0), Vector3(0, -l * 0.1, -l * 1.1), Vector3.UP, c0, c0, c0, Vector3.ZERO, STONE, Vector2.ZERO, true)
		for s: float in [-1.0, 1.0]:
			var elbow := Vector3(s * span * 0.24, span * lift, l * 0.35)
			var tip := Vector3(s * span * 0.52, span * lift * 0.7, -l * 0.7)
			tri(Vector3(0, 0, l * 0.5), Vector3(0, 0, -l * 0.35), elbow, Vector3(-s * 0.4, 1, 0).normalized(), c0, c0, c0, Vector3.ZERO, STONE, Vector2.ZERO, true)
			tri(elbow, Vector3(0, 0, -l * 0.35), tip, Vector3(-s * 0.2, 1, 0).normalized(), c0, c0, c0, Vector3.ZERO, STONE, Vector2.ZERO, true)
			if tail:
				tri(Vector3(0, -l * 0.1, -l * 0.7), Vector3(s * l * 0.12, -l * 0.1, -l * 0.8), Vector3(s * l * 0.45, -l * 0.1, -l * 1.8), Vector3.UP, c0, c0, c0, Vector3.ZERO, STONE, Vector2.ZERO, true))


## A wading bird on its legs, some 14 triangles: a drop of a body, a neck, a bill.
func h_wader(at: Vector3, yaw: float, s: float, role: String, back: String) -> void:
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(f.z, 0, -f.x) * s * 0.17
	var ce := at + Vector3(0, s * 0.46, 0)
	var nose := ce + f * s * 0.26 + Vector3(0, s * 0.10, 0)
	var tail := ce - f * s * 0.42 + Vector3(0, s * 0.03, 0)
	var top := ce + Vector3(0, s * 0.19, 0)
	var low := ce - Vector3(0, s * 0.17, 0)
	var cb := col(back, r(), 1.0)
	var cw := col(role, r(), 1.0)
	for k: float in [-1.0, 1.0]:
		var q := ce + side * k
		var o := side.normalized() * k
		tri(nose, top, q, (o + Vector3.UP + f).normalized(), cb, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(tail, top, q, (o + Vector3.UP - f).normalized(), cb, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(nose, low, q, (o + f).normalized(), cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(tail, low, q, (o - f).normalized(), cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO)
	var head := nose + f * s * 0.10 + Vector3(0, s * 0.26, 0)
	tri(nose - Vector3(0, s * 0.12, 0), top, head, side.normalized(), cw, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO, true)
	tri(nose - side * 0.6, nose + side * 0.6, head, f, cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO, true)
	var ck := col("beak", r(), 0.9)
	tri(head - Vector3(0, s * 0.05, 0), head + Vector3(0, s * 0.03, 0), head + f * s * 0.27 - Vector3(0, s * 0.05, 0), side.normalized(), ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO, true)
	tri(low - side * 0.25, low + side * 0.25, at, f, ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO, true)


func h_ladder(a: Vector3, b: Vector3, across: Vector3, rungs: int, rad := 0.035, role := "wood") -> void:
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([a + across * 0.5 * s, b + across * 0.42 * s]), PackedFloat32Array([rad, rad * 0.9]), role, 4)
	for k in rungs:
		var t := (float(k) + 0.6) / (float(rungs) + 0.2)
		var o := a.lerp(b, t)
		limb(PackedVector3Array([o - across * 0.52, o + across * 0.52]), PackedFloat32Array([rad * 0.7, rad * 0.7]), role, 4)


## A straight timber of square cut from a to b.
func h_beam(a: Vector3, b: Vector3, w: float, role: String, tone := 1.0) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.BACK if absf(d.z) < 0.8 else Vector3.UP).normalized() * w * 0.5
	var u := d.cross(s).normalized() * w * 0.5
	for q: Array in [[s, u], [-s, u], [u, s], [-u, s]]:
		var o: Vector3 = q[0]
		var e: Vector3 = q[1]
		var nm := o.normalized()
		var cc := col(role, r(), tone * lerpf(0.75, 1.1, nm.y * 0.5 + 0.5))
		cc.a = 0.9
		quad(a + o - e, a + o + e, b + o + e, b + o - e, nm, cc, WOOD)
	for e2: float in [0.0, 1.0]:
		var ce := a.lerp(b, e2)
		var cc2 := col(role, r(), tone * 1.15)
		quad(ce - s - u, ce + s - u, ce + s + u, ce - s + u, d * (e2 * 2.0 - 1.0), cc2, WOOD)


## A slope of shingles from the eave (a, b) up to the ridge (e, d), in courses that overlap.
func h_shingles(a: Vector3, b: Vector3, d: Vector3, e: Vector3, courses: int, wide: float, role: String, tone := 1.0, moss := 0.0) -> void:
	var nm := (b - a).cross(e - a).normalized()
	if nm.y < 0.0:
		nm = -nm
	for j in courses:
		var v0 := float(j) / float(courses)
		var v1 := minf(float(j + 1) / float(courses) + 0.03, 1.0)
		var lo0 := a.lerp(e, v0)
		var lo1 := b.lerp(d, v0)
		var hi0 := a.lerp(e, v1)
		var hi1 := b.lerp(d, v1)
		var k := maxi(1, int(lo0.distance_to(lo1) / wide))
		for i in k:
			var off := 0.5 * float(posmod(j, 2))
			var t0 := clampf((float(i) + off) / float(k), 0.0, 1.0)
			var t1 := clampf((float(i) + off + 0.94) / float(k), 0.0, 1.0)
			if i == 0:
				t0 = 0.0
			var drop := (lo0 - hi0) * rr(0.0, 0.10)
			var up := nm * rr(0.05, 0.10)
			var green := r() < moss
			var cc := col("moss" if green else role, r(), tone * rr(0.8, 1.15) * (0.5 if green else 1.0))
			cc.a = 0.95
			var p0 := lo0.lerp(lo1, t0) + drop + up
			var p1 := lo0.lerp(lo1, t1) + drop + up
			quad(p0, p1, hi0.lerp(hi1, t1), hi0.lerp(hi1, t0), nm, cc, WOOD)
			quad(p0, p1, p1 - up * 1.2, p0 - up * 1.2, (lo0 - hi0).normalized(), Color(cc.r * 0.55, cc.g * 0.55, cc.b * 0.55, 0.7), WOOD)


# ------------------------------------------------------------------ the places

## The oldest pine: a window of resin in its flank, light behind it, and a wooden saint within with folded hands.
func _resin_saint() -> void:
	const FOOT := Vector3(0, 0, -2.7)
	var f := FOOT + Vector3(0, gy(0, -2.7), 0)
	var hollow := func(da: float, y: float) -> float:
		return 1.0 - smoothstep(0.62, 1.0, sqrt(pow(da / 0.62, 2.0) + pow((y - 1.85) / 1.25, 2.0)))
	var skin := func(u: float, w: float) -> Vector3:
		var a := -PI * 0.5 + TAU * (u + 0.055 * sin(TAU * u))          # more facets where the hollow is
		var y := 15.0 * pow(w, 1.7) - 0.25
		var rad := lerpf(1.45, 0.42, pow(w, 0.9)) + 0.75 * exp(-maxf(y, 0.0) * 1.3) * (1.0 + 0.5 * sin(a * 5.0 + 1.0))
		rad *= 1.0 + 0.10 * absf(sin(a * 8.0 + h_noise(Vector3(a * 2.0, y * 0.8, 3)) * 3.0)) + 0.08 * (h_noise(Vector3(cos(a) * 3.0, y * 1.5, sin(a) * 3.0)) - 0.5)
		rad -= 0.72 * float(hollow.call(a - PI * 0.5, y))
		if w > 0.985:
			rad = 0.02
		return f + Vector3(cos(a) * rad + 0.35 * sin(y * 0.28), y, sin(a) * rad)
	var shade := func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - f
		q.x -= 0.35 * sin(q.y * 0.28)
		var deep: float = hollow.call(atan2(q.z, q.x) - PI * 0.5, q.y)
		if deep > 0.55:                                    # the sun comes through from behind
			var cl := col("flame" if deep > 0.93 and h > 0.35 else "amber", h, 0.82 if deep > 0.93 else 0.95)
			cl.a = 2.0
			return cl
		if deep > 0.05:
			return col("amber", h, 0.8)
		var cc := col("needle" if h_noise(q * 0.9) + q.y * 0.09 > 0.95 else "bark", h, 1.5 * lerpf(0.8, 1.15, nm.y * 0.5 + 0.5))
		cc.a = 0.9
		return cc
	h_sheet(44, 34, skin, shade, -1.0, WOOD)
	_solid(f + Vector3(0, 2.0, -0.1), Vector3(2.5, 4.0, 2.2))
	for i in 15:                                           # runs of resin: over the lintel, down the sides, off the sill
		var t := (float(i) + rr(-0.3, 0.3)) / 14.0 * 2.0 - 1.0
		var x := t * 0.95
		var top := rr(3.3, 5.0) - absf(t) * 0.5
		var low := (rr(2.45, 3.15) if absf(t) < 0.62 else rr(0.2, 1.7))
		var z0 := sqrt(maxf(1.60 - x * x, 0.1)) + 0.05
		var q := rr(0.05, 0.12)
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 6:
			var w := float(k) / 5.0
			pts.append(f + Vector3(x + 0.35 * sin(lerpf(top, low, w) * 0.28) + rr(-0.03, 0.03), lerpf(top, low, w), z0 - 0.10 + 0.10 * w))
			rs.append(q * lerpf(0.4, 1.15, w))
		limb(pts, rs, "amber", 6, 0.2)
		mass(pts[5], Vector3(q * 1.25, q * rr(1.6, 2.6), q * 1.25), GILT if posmod(i, 4) == 0 else "amber", 0.15, 1.3, 0.0, 1.0, STONE)
	for i in 6:                                            # the sill, and what it lets fall
		var x2 := -0.62 + 0.25 * float(i)
		mass(f + Vector3(x2 + 0.1, 0.72 - 0.1 * absf(x2), 1.36), Vector3(0.26, 0.17, 0.24), "amber", 0.25, 1.35, 0.0, 1.0, STONE)
		if posmod(i, 2) == 0:
			limb(PackedVector3Array([f + Vector3(x2 + 0.1, 0.7, 1.5), f + Vector3(x2 + 0.14, 0.35, 1.62), f + Vector3(x2 + 0.1, 0.02, 1.9)]), PackedFloat32Array([0.09, 0.07, 0.13]), "amber", 6, 0.2)
	_put(f + Vector3(0.10, 0.80, 1.02), 0.0, _h_saint.bind(1.55))
	for q2: Vector3 in [Vector3(0.52, 2.15, 1.18), Vector3(-0.47, 1.35, 1.22)]:          # the bee, and a fly for company
		var o := f + q2
		var s := 0.075 if q2.x > 0.0 else 0.04
		for k in 3:
			mass(o + Vector3(0.7 * s * (float(k) - 1.0), 0, 0), Vector3(s * 0.62, s * (0.8 - 0.1 * float(k)), s * 0.7), "char" if posmod(k, 2) == 0 else "yolk", 0.05, 1.0, 0.0, 1.0, STONE)
		for k: float in [-0.5, 0.6]:
			leaf(o + Vector3(0, s * 0.5, 0.02), Vector3(k, 1.0, 0.1), s * 2.6, s * 1.1, Vector3(0, 0.2, 1), col("white", 0.5), col("white", 0.5), 0.0)
	for i in 5:                                            # threads of it before the hollow, clear against the light
		var x3 := -0.50 + 0.27 * float(i) + rr(-0.05, 0.05)
		var up := rr(2.65, 2.85)
		var dn := rr(0.85, 1.3) if posmod(i, 2) == 0 else rr(2.0, 2.4)
		limb(PackedVector3Array([f + Vector3(x3, up, 1.30), f + Vector3(x3, dn, 1.34)]), PackedFloat32Array([0.03, 0.014]), GILT, 5)
		light(f + Vector3(x3, dn - 0.03, 1.34), 0.028, "flame")
	for i in 13:                                           # the crown: flat dark clouds of needles on red arms
		var y := 6.6 + 0.70 * float(i)
		var a := 2.4 * float(i) + 0.6
		var l := lerpf(4.6, 1.6, float(i) / 12.0) * rr(0.85, 1.15)
		var from := f + Vector3(0.35 * sin(y * 0.28), y, 0)
		var to := from + _ring_pt(a, l) + Vector3(0, rr(0.5, 1.3), 0)
		bough(from, to, 0.17, 0.05, "needle", 5, 0.06, 4)
		crown(to + Vector3(0, 0.25, 0), Vector3(1.75, 0.55, 1.45) * rr(0.8, 1.1), "jungle", 13.0, 0.36, -0.2, 0.34, 0.35, 0.62)
	for i in 8:                                            # roots over granite
		var a2 := TAU * float(i) / 8.0 + 0.2
		if absf(angle_difference(a2, PI * 0.5)) < 0.35:
			continue
		var e := f + _ring_pt(a2, 3.0)
		limb(PackedVector3Array([f + _ring_pt(a2, 1.2) + Vector3(0, 0.55, 0), f + _ring_pt(a2 + 0.1, 2.1) + Vector3(0, 0.18, 0), on(e.x, e.z, -0.1)]), PackedFloat32Array([0.34, 0.2, 0.05]), "bark", 6, 0.25, 0.6)
	patch(0, -2.2, 5.0, 4.4, "needle", 0.03, 4, 28, 0.2, 0.85)
	for q3: Vector3 in [Vector3(-3.1, 0.75, -2.4), Vector3(-2.5, 0.35, -0.9), Vector3(3.3, 0.55, -3.2), Vector3(2.9, 0.28, -0.6), Vector3(3.9, 0.3, -1.6)]:
		_stone(on(q3.x, q3.z, q3.y * 0.35), Vector3(q3.y * 1.35, q3.y, q3.y * 1.1), 0.25, true, "lichen")
	for i in 14:
		var o3 := on(rr(-3.4, 3.4), rr(-1.0, 1.8), 0.05)
		mass(o3, Vector3(0.05, 0.075, 0.05), "bark", 0.3, 1.2, 0.0, 1.0, STONE)
	for i in 4:
		_fern(on([-2.1, 2.2, -3.8, 4.3][i], [-0.4, -1.3, -1.2, -0.4][i]), rr(0.8, 1.1))


## A wooden saint of `h` metres: robe, hood, hands laid together, what is left of a gilt halo.
func _h_saint(h: float) -> void:
	limb(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.25, 0) * h, Vector3(0, 0.52, 0) * h, Vector3(0, 0.74, -0.01) * h, Vector3(0, 0.80, 0) * h]), PackedFloat32Array([0.17 * h, 0.135 * h, 0.12 * h, 0.125 * h, 0.06 * h]), "plank", 9, 0.12)
	for k in 5:                                            # folds
		var a := PI * (0.15 + 0.175 * float(k))
		limb(PackedVector3Array([_ring_pt(a, 0.165 * h), _ring_pt(a, 0.12 * h) + Vector3(0, 0.5, 0) * h]), PackedFloat32Array([0.026 * h, 0.012 * h]), "wood", 4)
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([Vector3(0.12 * s, 0.73, 0) * h, Vector3(0.155 * s, 0.56, 0.06) * h, Vector3(0.012 * s, 0.63, 0.155) * h]), PackedFloat32Array([0.045 * h, 0.05 * h, 0.028 * h]), "wood", 6)
		limb(PackedVector3Array([Vector3(0.012 * s, 0.61, 0.155) * h, Vector3(0.008 * s, 0.725, 0.16) * h]), PackedFloat32Array([0.02 * h, 0.009 * h]), "straw", 5)
	mass(Vector3(0, 0.885, 0.0) * h, Vector3(0.088, 0.105, 0.085) * h, "plank", 0.08, 0.9, 0.0, 1.0, STONE)
	mass(Vector3(0, 0.872, 0.035) * h, Vector3(0.06, 0.082, 0.065) * h, "wood", 0.05, 1.0, 0.0, 1.0, STONE)
	for s: float in [-1.0, 1.0]:
		h_stroke(h_plane(Vector3(0, 0.878, 0.102) * h), Vector2(0.012 * s, 0) * h, Vector2(0.036 * s, -0.004) * h, 0.010 * h, "char")
	for k in 11:
		var a2 := TAU * float(k) / 11.0
		h_poly(h_plane(Vector3(0, 0.90, -0.06) * h), PackedVector2Array([Vector2(cos(a2 - 0.2), sin(a2 - 0.2)) * 0.11 * h, Vector2(cos(a2), sin(a2)) * 0.20 * h, Vector2(cos(a2 + 0.2), sin(a2 + 0.2)) * 0.11 * h]), GILT, 1.1, false, true)


## A shingled mill on a cold stream: the wheel turns, and there is no saw in it, only one clean plank.
func _echo_saw() -> void:
	const X := 1.3
	const Z := -4.6
	var y := maxf(gy(X, Z), maxf(gy(X - 2.8, Z + 1.8), gy(X + 2.8, Z + 1.8))) + 0.45
	var o := Vector3(X, y, Z)
	for x: float in [-2.7, -0.9, 0.9, 2.7]:                # stone feet, floor
		for z: float in [-1.8, 1.8]:
			_block(o + Vector3(x, -0.4, z), Vector3(0.6, 0.9, 0.6), rr(-0.1, 0.1), "lichen", 0.0)
	for i in 11:
		box(o + Vector3(-2.75 + 0.55 * float(i), 0.0, 0), Vector3(0.52, 0.12, 4.1), "plank", 0.0, 0.0, 0.0, rr(0.85, 1.1))
	for x2: float in [-2.75, 0.0, 2.75]:
		for z2: float in [-1.85, 1.85]:
			if x2 == 0.0 and z2 > 0.0:
				continue
			h_beam(o + Vector3(x2, 0, z2), o + Vector3(x2, 2.7, z2), 0.22, "wood", 0.8)
	h_beam(o + Vector3(-3.0, 2.7, 1.85), o + Vector3(3.0, 2.7, 1.85), 0.24, "wood", 0.85)
	h_beam(o + Vector3(-3.0, 2.7, -1.85), o + Vector3(3.0, 2.7, -1.85), 0.24, "wood", 0.8)
	for s: float in [-1.0, 1.0]:
		h_beam(o + Vector3(2.75 * s, 2.05, 1.85), o + Vector3(2.0 * s, 2.7, 1.85), 0.14, "wood", 0.8)
		h_beam(o + Vector3(2.75 * s, 2.7, 1.85), o + Vector3(2.75 * s, 4.45, 0), 0.18, "wood", 0.8)
		h_beam(o + Vector3(2.75 * s, 2.7, -1.85), o + Vector3(2.75 * s, 4.45, 0), 0.18, "wood", 0.8)
	for i in 14:                                           # the back wall: boards, light between them
		if i == 9:
			continue
		box(o + Vector3(-2.6 + 0.40 * float(i), 1.35, -1.9), Vector3(rr(0.33, 0.37), 2.7, 0.06), "plank", 0.0, rr(-0.012, 0.012), 0.0, rr(0.7, 1.15))
	for i in 10:                                           # the side walls, the left one stops where the axle goes in
		var z3 := -1.7 + 0.38 * float(i)
		box(o + Vector3(2.82, 1.35 + 0.42 * (1.0 - absf(z3) / 1.9), z3), Vector3(0.06, 2.7 + 0.84 * (1.0 - absf(z3) / 1.9), 0.34), "plank", 0.0, 0.0, 0.0, rr(0.7, 1.1))
		if i < 7:
			box(o + Vector3(-2.82, 0.6, z3), Vector3(0.06, 1.2, 0.34), "plank", 0.0, 0.0, 0.0, rr(0.7, 1.1))
	h_shingles(o + Vector3(-3.3, 2.45, 2.35), o + Vector3(3.3, 2.45, 2.35), o + Vector3(3.2, 4.65, 0), o + Vector3(-3.2, 4.65, 0), 9, 0.34, "dead", 0.85, 0.16)
	h_shingles(o + Vector3(-3.3, 2.45, -2.35), o + Vector3(3.3, 2.45, -2.35), o + Vector3(3.2, 4.65, 0), o + Vector3(-3.2, 4.65, 0), 9, 0.34, "dead", 0.75, 0.4)
	h_beam(o + Vector3(-3.35, 4.72, 0), o + Vector3(3.35, 4.68, 0), 0.2, "plank", 0.9)
	_solid(o + Vector3(0, 0.0, 0), Vector3(5.8, 0.9, 4.1))
	_solid(o + Vector3(0, 1.7, -1.9), Vector3(5.8, 2.6, 0.25))
	_solid(o + Vector3(2.82, 1.7, 0), Vector3(0.25, 2.6, 4.0))
	# the bench: rails, dogs, and no saw: a slot where it went, and the plank
	for x3: float in [-1.7, 0.0, 1.7]:
		for z4: float in [0.15, 0.95]:
			h_beam(o + Vector3(x3, 0, z4), o + Vector3(x3, 0.82, z4), 0.13, "wood", 0.7)
	for z5: float in [0.15, 0.95]:
		h_beam(o + Vector3(-2.2, 0.86, z5), o + Vector3(2.2, 0.86, z5), 0.14, "wood", 0.75)
	box(o + Vector3(0.1, 1.00, 0.56), Vector3(3.5, 0.10, 0.52), "cream", 0.0, 0.0, 0.0, 1.25)
	h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), o + Vector3(0.1, 1.056, 0.56)), PackedVector2Array([Vector2(-1.7, -0.02), Vector2(1.7, 0.0), Vector2(1.7, 0.03), Vector2(-1.7, 0.02)]), "straw", 1.1)
	_solid(o + Vector3(0, 0.55, 0.55), Vector3(4.3, 1.0, 1.0))
	h_beam(o + Vector3(0.2, 1.75, -1.80), o + Vector3(1.9, 1.75, -1.80), 0.10, "wood", 1.1)          # two hats on two pegs
	for i in 2:
		var h := o + Vector3(0.55 + 0.95 * float(i), 1.72, -1.62)
		limb(PackedVector3Array([h - Vector3(0, 0, 0.16), h + Vector3(0, 0.05, 0.10)]), PackedFloat32Array([0.03, 0.025]), "wood", 5)
		_put(h + Vector3(0, -0.10, 0.10), 0.0, _h_hat.bind("char" if i == 0 else "clothgreen", 1.25))
	# the wheel, in the stream
	var wx := -2.75
	var wz := Z + 0.3
	var hub := Vector3(wx, y + 1.0, wz)
	limb(PackedVector3Array([hub - Vector3(0.75, 0, 0), hub + Vector3(1.6, 0, 0)]), PackedFloat32Array([0.15, 0.15]), "wood", 8)
	for s2: float in [-0.45, 0.45]:
		for k in 16:
			var a1 := TAU * float(k) / 16.0
			var a2 := TAU * float(k + 1) / 16.0
			for rad: float in [1.72, 1.25]:
				h_beam(hub + Vector3(s2, cos(a1) * rad, sin(a1) * rad), hub + Vector3(s2, cos(a2) * rad, sin(a2) * rad), 0.12, "wood", 0.75)
			if posmod(k, 2) == 0:
				h_beam(hub + Vector3(s2, 0, 0), hub + Vector3(s2, cos(a1) * 1.7, sin(a1) * 1.7), 0.10, "wood", 0.85)
	for k in 16:
		var a3 := TAU * (float(k) + 0.5) / 16.0
		_put(hub, 0.0, func() -> void:
			var u := Vector3(0, cos(a3), sin(a3))
			var cc := col("moss" if posmod(k, 5) == 0 else "plank", r(), 1.0)
			quad(u * 1.2 - Vector3(0.5, 0, 0), u * 1.2 + Vector3(0.5, 0, 0), u * 1.98 + Vector3(0.5, 0, 0), u * 1.98 - Vector3(0.5, 0, 0), Vector3(0, -sin(a3), cos(a3)), cc, WOOD, false, true))
		if cos(a3) < 0.2:
			for j in 2:                                      # the water that comes round with it
				gem(hub + Vector3(rr(-0.5, 0.5), cos(a3) * 1.95 - 0.1, sin(a3) * 1.95), 0.035, 0.09, "ice", false)
	_solid(hub, Vector3(1.4, 3.4, 3.6))
	h_beam(hub + Vector3(-0.72, -1.7, 0), hub + Vector3(-0.72, 0, 0), 0.22, "wood", 0.7)
	var mids := PackedVector3Array()                       # the stream
	for i in 14:
		var z6 := lerpf(-11.0, 4.6, float(i) / 13.0)
		mids.append(on(wx + 0.55 * sin(z6 * 0.6) * (0.3 if absf(z6 - wz) < 2.0 else 1.0), z6, 0.07))
	for i in 13:
		var w0 := Vector3(1.15 if i > 0 else 0.2, 0, 0)
		var w1 := Vector3(1.15 if i < 12 else 0.2, 0, 0)
		h_water(mids[i] - w0, mids[i] + w0, mids[i + 1] + w1, mids[i + 1] - w1)
	for i in 44:
		var q := along(mids, r())
		var k2 := rr(0.14, 0.42)
		var side := 1.0 if posmod(i, 2) == 0 else -1.0
		if absf(q.z - wz) < 2.0 and side > 0.0:
			continue
		var x5 := q.x + side * rr(1.05, 1.45)
		_stone(on(x5, q.z, k2 * 0.2), Vector3(k2 * 1.2, k2 * 0.7, k2), 0.6, false, "lichen" if posmod(i, 3) != 0 else "stone")
	for i in 5:                                            # sawdust gone to moss, a last log
		mass(on(3.0 + rr(-1.4, 1.5), -0.9 + rr(-0.8, 0.8), 0.05), Vector3(rr(0.6, 1.1), rr(0.25, 0.5), rr(0.5, 0.9)), "moss", 0.25, 0.6, 0.0, 1.0, STONE, -0.3, "straw", 0.93)
	for i in 3:
		var lz := -0.6 + 0.44 * float(i) if i < 2 else -0.38
		limb(PackedVector3Array([on(5.0, lz - 2.4, 0.22 + (0.38 if i == 2 else 0.0)), on(8.2, lz - 1.8, 0.22 + (0.38 if i == 2 else 0.0))]), PackedFloat32Array([0.25, 0.21]), "bark", 8, 0.12, 0.3)
	_solid(on(6.6, -2.4, 0.3), Vector3(3.3, 0.8, 1.2), -0.18)
	_tree(on(-5.6, -7.6), "pine_old", 1.0)
	_tree(on(6.6, -8.2), "scots_pine", 1.05)
	_tree(on(1.2, -10.4), "pine_old", 0.9)
	_tree(on(-6.6, -1.2), "pine_young", 0.9)
	for i in 6:
		_fern(on([-4.6, -4.4, 4.9, 2.2, -1.2, 5.6][i], [-3.0, 0.8, -0.4, -1.4, -9.0, -5.6][i]), rr(0.7, 1.1))


## A broad hat hung by its crown: it looks along +z.
func _h_hat(role: String, s: float) -> void:
	var t := Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3.ZERO)
	h_poly(t, h_disc(0.25 * s, 0.27 * s, 12), role, 0.9, false, true)
	for k in 10:
		var a0 := TAU * float(k) / 10.0
		var a1 := TAU * float(k + 1) / 10.0
		var cc := col(role, r(), 1.25)
		var p0 := Vector3(cos(a0) * 0.14 * s, sin(a0) * 0.15 * s, 0)
		var p1 := Vector3(cos(a1) * 0.14 * s, sin(a1) * 0.15 * s, 0)
		var up := Vector3(0, 0, 0.17 * s)
		quad(t * p0, t * p1, t * (p1 * 0.8 + up), t * (p0 * 0.8 + up), t.basis * ((p0 + p1).normalized() + Vector3(0, 0, 0.2)).normalized(), cc, LEAF)
		tri(t * (p0 * 0.8 + up), t * (p1 * 0.8 + up), t * (up * 0.85), t.basis.z, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)


## A red wall with a town in a hollow of it, high up; the ladders have been drawn up, the last rung out of reach.
func _ladder_town() -> void:
	const FLOOR := 17.0
	const CZ := -21.0
	var base := gy(0, -14)
	var alcove := func(x: float, y: float) -> float:       # 0 the wall's face .. 1 the hollow
		var e := (y - FLOOR) / 9.0
		if e < -0.01:
			return 0.0
		var hw := 12.6 * sqrt(maxf(1.0 - pow(e, 2.4), 0.0))
		return 1.0 - smoothstep(0.86, 1.0, absf(x + 0.8) / maxf(hw, 0.01))
	var skin := func(u: float, w: float) -> Vector3:
		var a := -PI * 0.5 + TAU * u
		var y := 34.0 * w
		var bed := floorf(y / 2.3)
		var ledge := (VoxelVolume.hash3(int(bed), 7, 5) - 0.4) * 1.3
		var k := 1.0 - 0.10 * w - 0.05 * smoothstep(0.93, 1.0, w)
		var ca := cos(a)
		var sa := sin(a)
		var px := signf(ca) * pow(absf(ca), 0.55) * 20.5 * k
		var pz := signf(sa) * pow(absf(sa), 0.55) * 8.0 * k
		var wear := (h_noise(Vector3(px * 0.22, y * 0.10, pz * 0.22)) - 0.5) * 3.4 + (h_noise(Vector3(px * 0.7, y * 0.5, pz * 0.7)) - 0.5) * 0.8
		var out := Vector3(ca, 0, sa) * (ledge * 0.55 + wear) * (1.0 - 0.6 * w)
		var q := Vector3(px, y, CZ + pz) + out
		q.x = clampf(q.x, -21.5, 21.5)
		if sa > 0.0:
			q.z -= 6.2 * float(alcove.call(q.x, y))
		if y < 0.1:
			q.y = gy(clampf(q.x, -20.0, 20.0), q.z) - base - 0.5
		return q + Vector3(0, base, 0)
	var beds := h_banded(PackedStringArray(["redrock", "clay", "redrock", "redrock", "sand", "redrock", "redrock"]), 1.7, 1.0, 0.9)
	var shade := func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var cc: Color = beds.call(mid, nm, h)
		var d: float = alcove.call(mid.x, mid.y - base) if mid.z > CZ else 0.0
		if d > 0.4:
			cc = cc * 0.72
			cc.a = 0.6
		elif nm.z > 0.3 and h_noise(Vector3(mid.x * 0.9, mid.y * 0.05, 7)) > 0.70:      # desert varnish, run down from the rim
			cc = cc.lerp(col("mud", h, 0.8), 0.62)
		return cc
	h_sheet(72, 30, skin, shade, -1.0)
	for i in 18:                                           # the top
		var a0 := TAU * float(i) / 18.0
		mass(Vector3(cos(a0) * 13.0, base + 33.2, CZ + sin(a0) * 3.6), Vector3(5.6, 1.6, 4.0), "redrock", 0.3, 1.0, 0.0, 1.0, STONE, -0.6, "ochre", 0.75)
	mass(Vector3(0, base + 33.2, CZ), Vector3(13.0, 1.7, 4.0), "redrock", 0.2, 1.0, 0.0, 1.0, STONE, -0.6, "ochre", 0.75)
	for x: float in [-13.0, 0.0, 13.0]:
		_solid(Vector3(x, base + 8.0, CZ), Vector3(13.0, 17.0, 15.0))
	var o := Vector3(-0.8, base + FLOOR, CZ)
	var lip := PackedVector3Array()                        # the hollow's floor, a rough lip to it
	for i in 25:
		lip.append(o + Vector3(-12.6 + 1.05 * float(i), 0.25 + rr(-0.15, 0.25), 7.0 + rr(-0.3, 0.7) - 1.6 * pow(absf(float(i) - 12.0) / 12.0, 3.0)))
	for i in 24:
		var cc := col("sand", r(), 0.95)
		quad(lip[i], lip[i + 1], lip[i + 1] - Vector3(0, 0, 8.5), lip[i] - Vector3(0, 0, 8.5), Vector3.UP, cc)
		quad(lip[i], lip[i + 1], lip[i + 1] - Vector3(0, 1.7, 1.2), lip[i] - Vector3(0, 1.7, 1.2), Vector3(0, -0.2, 1).normalized(), col("redrock", r(), 0.95))
	# two dozen houses: [x, z from the lip, floor height, wide, high]; the far rows stand on terraces
	var rows := [[-9.6, 1.9, 0.0, 2.0, 2.2], [-7.4, 1.4, 0.0, 2.3, 2.9], [-5.0, 1.2, 0.0, 2.2, 2.0], [-0.4, 1.2, 0.0, 2.3, 2.3], [2.0, 1.4, 0.0, 2.1, 3.1], [4.4, 1.3, 0.0, 2.4, 2.1], [6.8, 1.6, 0.0, 2.1, 2.7], [8.9, 2.2, 0.0, 1.9, 1.9],
		[-9.0, 3.6, 0.0, 2.2, 4.0], [-6.6, 3.4, 0.0, 2.3, 4.9], [-4.4, 3.2, 0.0, 2.1, 4.1], [-2.6, 3.4, 0.0, 1.8, 5.6], [-0.7, 3.3, 0.0, 2.1, 4.4], [1.5, 3.4, 0.0, 2.2, 5.2], [3.8, 3.3, 0.0, 2.3, 4.2], [6.2, 3.5, 0.0, 2.2, 4.8], [8.3, 3.7, 0.0, 2.0, 3.7],
		[-7.4, 5.0, 0.0, 2.4, 6.3], [-4.9, 5.0, 0.0, 2.3, 6.9], [-1.6, 5.1, 0.0, 2.3, 7.4], [0.8, 5.0, 0.0, 2.2, 6.6], [3.2, 5.1, 0.0, 2.3, 7.0], [5.6, 5.0, 0.0, 2.3, 6.1]]
	for q: Array in rows:
		_h_cliff_house(o + Vector3(float(q[0]) + 0.6, 0.3, 6.6 - float(q[1])), float(q[3]), float(q[4]))
	var tw := o + Vector3(-2.2, 0.3, 5.3)                    # the round tower: the four and twentieth, the one the eye finds
	lathe(tw, PackedVector2Array([Vector2(1.15, 0), Vector2(1.05, 3.0), Vector2(0.92, 6.0), Vector2(0.95, 6.1), Vector2(0.95, 6.35), Vector2(0.7, 6.3), Vector2(0, 6.2)]), "cream", 12)
	for q2: Vector2 in [Vector2(-0.15, 1.7), Vector2(0.25, 3.4), Vector2(-0.05, 4.9)]:
		h_poly(h_plane(tw + Vector3(q2.x, q2.y, 1.06 - q2.y * 0.02)), PackedVector2Array([Vector2(-0.17, -0.3), Vector2(0.17, -0.3), Vector2(0.17, 0.3), Vector2(-0.17, 0.3)]), "cinder", 0.6)
	# corn on the sills, and a line of it drying
	for i in 26:
		var c0 := o + Vector3(-9.8 + 0.78 * float(i), 0.62, 6.55 - 0.02 * float(i))
		limb(PackedVector3Array([c0, c0 + Vector3(0.03, -0.30, 0.02)]), PackedFloat32Array([0.075, 0.03]), ["yolk", "gourd", "cream"][posmod(i, 3)], 5)
	# the ladders: hung from the lip, drawn up, the last rung well over a man's reach
	var foot := base + 3.4
	h_ladder(Vector3(-4.6, foot + 5.6, -12.6), Vector3(-4.4, base + FLOOR + 1.4, -13.2), Vector3(0.85, 0, 0), 17, 0.07, "dead")
	h_ladder(Vector3(3.4, foot, -11.9), Vector3(3.2, foot + 7.4, -12.4), Vector3(0.95, 0, 0), 15, 0.08, "dead")
	for s: float in [-0.42, 0.42]:
		rope(Vector3(3.2 + s, foot + 7.0, -12.4), Vector3(3.0 + s, base + FLOOR + 0.4, -13.6), 0.0, 0.035, "rope", 3)
	h_ladder(Vector3(6.6, base + FLOOR + 0.3, -13.0), Vector3(7.0, base + FLOOR + 3.4, -15.0), Vector3(0.6, 0, 0), 8, 0.05, "dead")
	h_ladder(Vector3(-7.2, base + FLOOR + 0.3, -13.4), Vector3(-6.8, base + FLOOR + 4.4, -15.4), Vector3(0.6, 0, 0), 9, 0.05, "dead")
	# the river: a green ribbon at the foot of it
	for i in 16:
		var x0 := -20.0 + 2.5 * float(i)
		var z0 := -5.4 - 1.1 * sin(x0 * 0.25)
		var z1 := -5.4 - 1.1 * sin((x0 + 2.5) * 0.25)
		var w0 := 1.5 * sqrt(minf(float(i) / 2.0, 1.0)) + 0.05
		var w1 := 1.5 * sqrt(minf(float(15 - i) / 2.0, 1.0)) + 0.05
		w1 = minf(w1, 1.5 * sqrt(minf(float(i + 1) / 2.0, 1.0)) + 0.05)
		w0 = minf(w0, 1.5 * sqrt(minf(float(16 - i) / 2.0, 1.0)) + 0.05)
		h_water(on(x0, z0 - w0, 0.08), on(x0 + 2.5, z1 - w1, 0.08), on(x0 + 2.5, z1 + w1, 0.08), on(x0, z0 + w0, 0.08))
	h_blades(0, -5.6, 20.0, 3.8, 900, "palm", 0.8, 0.05, func(x: float, z: float) -> bool: return absf(z + 5.4 + 1.1 * sin(x * 0.25)) > 1.45 and absf(x) > 1.0, 1.0, true)
	for i in 16:                                           # fallen stone
		var k := rr(0.5, 1.5)
		var fx := rr(-19.0, 19.0)
		if absf(fx) < 1.6:
			fx += 3.4
		_stone(on(fx, rr(-11.0, -8.6), k * 0.3), Vector3(k * 1.3, k, k), 0.0, true, "redrock")
	_tree(on(-15.5, -2.0), "juniper_snag", 1.0)
	_tree(on(13.5, -2.6), "juniper_low", 1.1)


func _h_cliff_house(o: Vector3, w: float, h: float) -> void:
	var role: String = ["sand", "clay", "ochre", "cream"][int(r() * 3.99)]
	box(o + Vector3(0, h * 0.5, 0), Vector3(w, h, 1.7), role, rr(-0.05, 0.05), 0.0, 0.0, 1.0, STONE)
	box(o + Vector3(0, h + 0.08, 0), Vector3(w + 0.12, 0.2, 1.82), role, 0.0, 0.0, 0.0, 1.12, STONE)
	for k in 4:                                            # roof poles through the wall
		h_beam(o + Vector3(w * (-0.36 + 0.24 * float(k)), h - 0.28, 0.8), o + Vector3(w * (-0.36 + 0.24 * float(k)), h - 0.28, 1.12), 0.10, "plank", 0.7)
	var y := h - 1.15
	while y > 0.3:                                         # every storey has its window or its door
		var x := rr(-0.28, 0.22) * w
		var tall := 0.85 if y < 1.2 else 0.55
		h_poly(h_plane(o + Vector3(x, y, 0.88)), PackedVector2Array([Vector2(-0.22, -0.32), Vector2(0.22, -0.32), Vector2(0.25, tall - 0.3), Vector2(-0.25, tall - 0.3)]), "cinder", 0.6)
		box(o + Vector3(x, y - 0.37, 0.92), Vector3(0.66, 0.09, 0.18), role, 0.0, 0.0, 0.0, 1.15, STONE)
		y -= 1.75


## Two red towers that lean together over his head and do not touch: a hand of blue, and the kites it has caught.
func _the_kiss() -> void:
	var base := gy(0, -2.0)
	var beds := h_banded(PackedStringArray(["redrock", "redrock", "clay", "redrock", "sand", "redrock", "ochre", "redrock"]), 1.5, 1.08, 0.7)
	for s: float in [-1.0, 1.0]:
		var high := 26.5 if s < 0.0 else 23.6
		var near := 0.80 if s < 0.0 else 0.90                # how far up it comes nearest to the other
		var skin := func(u: float, w: float) -> Vector3:
			var a := TAU * u
			var y := high * w
			var bed := int(floorf(y / 1.5 + 0.8 * h_noise(Vector3(cos(a), y * 0.3, sin(a)))))
			var ledge := 0.80 + 0.30 * VoxelVolume.hash3(bed, int(s) + 3, 11)
			var ca := signf(cos(a)) * pow(absf(cos(a)), 0.6)
			var sa := signf(sin(a)) * pow(absf(sin(a)), 0.6)
			var fat := lerpf(2.9, 1.7, w) * ledge + 0.9 * exp(-w * 8.0)
			var deep := lerpf(5.2, 2.6, w) * lerpf(1.0, ledge, 0.6)
			if w > 0.93:
				fat *= lerpf(1.0, 0.35, (w - 0.93) / 0.07)
				deep *= lerpf(1.0, 0.35, (w - 0.93) / 0.07)
			var wear := 0.80 + 0.40 * h_noise(Vector3(cos(a) * 2.2 + s * 5.0, y * 0.16, sin(a) * 2.2))
			var inner := 6.6 * (1.0 - pow(minf(w / near, 1.0), 1.35 if s < 0.0 else 2.1)) + 0.05 + 7.0 * pow(maxf(w - near, 0.0), 1.2)
			var x := s * (inner + 2.0 * lerpf(1.45, 0.85, w)) + ca * fat * wear
			var stop := 0.06 + 0.8 * absf(w - near) * 6.0 * h_noise(Vector3(sa * 2.0, y * 0.6, s))
			x = maxf(x, stop) if s > 0.0 else minf(x, -stop)
			return Vector3(x, base + y - 0.6, -2.6 + s * 0.35 + sa * deep * wear)
		h_sheet(26, 46, skin, beds, -1.0)
		mass(Vector3(s * (1.5 + 7.0 * pow(1.0 - near, 1.2) + 0.2), base + high - 0.9, -2.6 + s * 0.35), Vector3(0.95, 0.9, 1.2), "redrock", 0.3, 1.0, 0.0, 1.0, STONE)
		for k in 4:                                        # what a body walks into: the feet, higher up they are out of reach
			_solid(Vector3(s * (10.2 - 0.5 * float(k)), base + 1.5 + 3.0 * float(k), -2.5), Vector3(5.6, 3.0, 8.4))
		for i in 7:
			var q := rr(0.4, 1.2)
			_stone(on(s * rr(5.6, 12.0), rr(2.4, 4.2), q * 0.3), Vector3(q * 1.3, q, q), 0.0, true, "redrock")
	patch(0, -1.0, 9.0, 9.5, "sand", 0.03, 5, 34, 0.12, 1.15)
	patch(0, -1.2, 4.2, 6.5, "cream", 0.06, 3, 26, 0.2, 1.0)
	for i in 6:                                            # the kites: three hang at the gap itself, their tails down in the light
		var top := Vector3([0.0, -0.3, 0.55, 0.25, -0.1, 0.5][i], base + float([21.0, 19.4, 17.8, 16.0, 20.6, 19.9][i]), [0.2, 0.0, 0.3, -0.4, -4.6, 0.6][i])
		_h_kite(top, ["skyblue", "yolk", "white", "turquoise", "poppy", "violet"][i], ["poppy", "turquoise", "red", "yolk", "white", "yolk"][i], 0.75 + 0.18 * float(posmod(i * 2, 3)), 5 + posmod(i, 4))
	var line := PackedVector3Array([Vector3(0.05, base + 22.0, -0.4), Vector3(0.5, base + 12.0, -0.2), Vector3(1.9, base + 3.0, 0.5), on(2.4, 0.9, 0.12)])
	limb(line, PackedFloat32Array([0.012, 0.012, 0.012, 0.012]), "white", 3)
	box(on(2.4, 0.9, 0.10), Vector3(0.34, 0.12, 0.12), "wood", 0.4)
	h_path(PackedVector2Array([Vector2(-0.09, -2.55), Vector2(0.09, -2.55)]), 0.02, "char")
	for i in 5:
		_stone(on(-0.9 + 0.45 * float(i), -3.4, 0.06), Vector3(0.16, 0.12, 0.14), 0.0, false, "chalk")
	h_blades(-6.0, 4.5, 4.0, 1.6, 60, "drygrass", 0.45)
	h_blades(6.0, 5.0, 4.0, 1.6, 60, "drygrass", 0.45)


func _h_kite(top: Vector3, a: String, b: String, s: float, bows: int) -> void:
	var t := Transform3D(Basis(Vector3.UP, rr(-0.4, 0.4)) * Basis(Vector3.BACK, rr(-0.35, 0.35)), top)
	h_poly(t, PackedVector2Array([Vector2(0, 0.7), Vector2(0.5, 0.15), Vector2(0, 0.15)]) * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO), a, 1.2, false, true)
	h_poly(t, PackedVector2Array([Vector2(0, 0.7), Vector2(-0.5, 0.15), Vector2(0, 0.15)]) * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO), b, 1.2, false, true)
	h_poly(t, PackedVector2Array([Vector2(0, -0.8), Vector2(0.5, 0.15), Vector2(0, 0.15)]) * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO), b, 1.05, false, true)
	h_poly(t, PackedVector2Array([Vector2(0, -0.8), Vector2(-0.5, 0.15), Vector2(0, 0.15)]) * Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO), a, 1.05, false, true)
	var q := t * Vector3(0, -0.8 * s, 0)
	for k in bows:
		var e := q + Vector3(rr(-0.18, 0.18), -0.42 * s, rr(-0.12, 0.12))
		limb(PackedVector3Array([q, e]), PackedFloat32Array([0.012, 0.012]), "white", 3)
		for d: float in [-1.0, 1.0]:
			leaf(e, Vector3(d, 0.12, 0.1), 0.24 * s, 0.17 * s, Vector3(0, 0.2, 1), col(a if posmod(k, 2) == 0 else b, 0.4, 1.0), col(a if posmod(k, 2) == 0 else b, 0.6, 1.2), 0.9)
		q = e


## A brown river, and in it the top of a tower: the bell, the tiles, the swallows. The town's ridges lie under the water.
func _drowned_bell() -> void:
	var wy := h_basin(0, -11.2, 15.5, 9.4, "silt", 2.0, 0.16)
	var o := Vector3(0, wy, -8.6)
	for sx: float in [-1.0, 1.0]:                          # four piers out of the water, arches between them
		for sz: float in [-1.0, 1.0]:
			for k in 5:
				_block(o + Vector3(1.55 * sx, -0.1 + 0.55 * float(k), 1.55 * sz), Vector3(0.82, 0.58, 0.82) * (1.0 if k > 0 else 1.12), rr(-0.03, 0.03), "plaster" if k > 1 else "silt", 0.45 if k < 2 else 0.05)
	for side in 4:
		_put(o, PI * 0.5 * float(side), func() -> void:
			for k in 9:
				var a := PI * (float(k) + 0.5) / 9.0
				box(Vector3(cos(a) * 1.22, 1.95 + sin(a) * 0.62, 1.58), Vector3(0.44, 0.30, 0.66), "tile" if posmod(k, 2) == 0 else "plaster", 0.0, a - PI * 0.5, 0.0, 1.0, STONE)
			box(Vector3(0, 3.02, 1.62), Vector3(3.9, 0.52, 0.62), "plaster", 0.0, 0.0, 0.0, 1.05, STONE)
			box(Vector3(0, 3.36, 1.78), Vector3(4.3, 0.16, 0.62), "tile", 0.0, 0.0, 0.0, 1.1, STONE)
			for k in 7:                                    # brackets under the eave, swallows' nests between
				box(Vector3(-1.7 + 0.57 * float(k), 3.18, 2.02), Vector3(0.13, 0.22, 0.30), "plank", 0.0, 0.0, 0.0, 0.9)
				if posmod(k, 2) == 0 or side == 0:
					mass(Vector3(-1.43 + 0.55 * float(k), 3.08, 1.98), Vector3(0.17, 0.15, 0.15), "mud", 0.25, 1.3, 0.0, 1.0, STONE, -2.0)
					h_poly(h_plane(Vector3(-1.43 + 0.55 * float(k), 3.13, 2.135)), h_disc(0.055, 0.04, 6), "cinder", 0.5)
			var rows := 8                                    # the roof, in tiles, curling a little at the foot
			for j in rows:
				var v0 := float(j) / float(rows)
				var v1 := float(j + 1) / float(rows)
				var w0 := 2.45 * pow(1.0 - v0, 1.15) + 0.06
				var w1 := 2.45 * pow(1.0 - v1, 1.15) + 0.04
				var y0 := 3.42 + 2.9 * v0 + 0.0
				var y1 := 3.42 + 2.9 * v1
				h_shingles(Vector3(-w0, y0, w0), Vector3(w0, y0, w0), Vector3(w1, y1, w1), Vector3(-w1, y1, w1), 1, 0.30, "tile", rr(0.9, 1.15), 0.05))
	limb(PackedVector3Array([o + Vector3(0, 6.2, 0), o + Vector3(0, 6.6, 0), o + Vector3(0, 7.5, 0)]), PackedFloat32Array([0.14, 0.06, 0.03]), "verdigris", 6)
	mass(o + Vector3(0, 6.75, 0), Vector3(0.17, 0.17, 0.17), GILT, 0.05, 1.1, 0.0, 1.0, STONE)
	h_poly(h_plane(o + Vector3(0.05, 7.35, 0), 0.5), PackedVector2Array([Vector2(-0.45, -0.05), Vector2(-0.1, 0.02), Vector2(0.45, 0.16), Vector2(0.30, 0.0), Vector2(0.45, -0.16), Vector2(-0.1, -0.1)]), GILT, 1.0, false, true)
	# the bell
	h_beam(o + Vector3(-1.5, 2.62, 0), o + Vector3(1.5, 2.62, 0), 0.24, "plank", 0.9)
	lathe(o + Vector3(0, 1.02, 0), PackedVector2Array([Vector2(0.86, 0.0), Vector2(0.90, 0.07), Vector2(0.78, 0.2), Vector2(0.62, 0.55), Vector2(0.54, 0.95), Vector2(0.42, 1.22), Vector2(0.16, 1.36), Vector2(0.10, 1.55), Vector2(0, 1.56)]), "verdigris", 16, STONE, false, 1.15, true)
	lathe(o + Vector3(0, 1.02, 0), PackedVector2Array([Vector2(0.69, 0.42), Vector2(0.715, 0.46), Vector2(0.675, 0.50)]), BELL, 16, STONE, false, 1.3)
	limb(PackedVector3Array([o + Vector3(0, 1.6, 0), o + Vector3(0.05, 0.92, 0.0)]), PackedFloat32Array([0.04, 0.05]), STEEL, 5)
	mass(o + Vector3(0.05, 0.86, 0), Vector3(0.13, 0.15, 0.13), STEEL, 0.05, 1.0, 0.0, 1.0, STONE)
	_solid(o + Vector3(0, 1.5, 0), Vector3(4.0, 4.0, 4.0))
	# the town below: ridges that just break the water, a chimney, a weathervane
	for q: Array in [[Vector3(-7.2, 0, -8.0), 5.0, 0.25], [Vector3(6.6, 0, -11.2), 5.6, -0.35], [Vector3(-5.2, 0, -14.4), 4.6, 0.05], [Vector3(9.8, 0, -7.2), 3.6, 0.7], [Vector3(2.6, 0, -15.6), 4.4, -0.1], [Vector3(-10.8, 0, -11.6), 3.6, -0.5]]:
		var ce: Vector3 = q[0]
		_put(Vector3(ce.x, wy - 0.38, ce.z), float(q[2]), _h_ridge.bind(float(q[1])))
	for i in 15:                                           # swallows
		var a2 := TAU * float(i) / 15.0 + rr(-0.2, 0.2)
		var d := rr(2.6, 6.2)
		h_flying(o + Vector3(cos(a2) * d, rr(1.0, 7.0), sin(a2) * d * 0.8 + 0.6), rr(0.0, TAU), rr(0.6, 0.85), "glassblack", "cream")
	for i in 26:                                           # papyrus on both banks
		var a3 := (rr(0.08, 0.40) if posmod(i, 2) == 0 else rr(0.60, 0.92)) * PI
		if i > 17:
			a3 = rr(-0.95, -0.05) * PI
		var px := cos(a3) * 16.0
		var pz := -11.2 + sin(a3) * 9.9
		_h_papyrus(on(px + rr(-0.5, 0.5), pz + rr(-0.5, 0.5)), rr(1.7, 3.0))
	h_blades(0, -1.0, 13.0, 1.8, 420, "reed", 0.55, 0.035, func(x: float, _z: float) -> bool: return absf(x) > 2.6)
	h_beam(on(-1.9, -0.6, -0.4), on(-1.95, -0.62, 1.0), 0.16, "dead")          # a ferryman's post, his oars at rest
	h_beam(on(-2.5, 0.0, 0.0), on(-1.85, -0.75, 2.3), 0.055, "wood")
	leaf(on(-1.86, -0.74, 2.2), Vector3(0.28, 1.0, -0.3), 0.75, 0.22, Vector3(0, 0, 1), col("wood", 0.4), col("wood", 0.7, 1.2), 0.0)


func _h_ridge(l: float) -> void:
	for s: float in [-1.0, 1.0]:
		h_shingles(Vector3(-l * 0.5, -0.35, 1.25 * s), Vector3(l * 0.5, -0.35, 1.25 * s), Vector3(l * 0.44, 0.95, 0), Vector3(-l * 0.44, 0.95, 0), 5, 0.32, "tile", 0.85, 0.18)
		tri(Vector3(l * 0.47 * s, -0.3, -1.1), Vector3(l * 0.47 * s, -0.3, 1.1), Vector3(l * 0.43 * s, 0.9, 0), Vector3(s, 0, 0), col("plaster", 0.2, 0.8), col("plaster", 0.2, 0.8), col("plaster", 0.6, 0.9), Vector3.ZERO, STONE, Vector2.ZERO)
	for k in int(l * 0.88 / 0.4):
		box(Vector3(-l * 0.44 + 0.2 + 0.4 * float(k), 1.0 - 0.10 * sin(PI * float(k) * 0.4 / l), 0), Vector3(0.37, 0.14, 0.24), "tile", 0.0, rr(-0.06, 0.06), 0.0, 0.95, STONE)
	box(Vector3(l * 0.22, 0.95, 0.35), Vector3(0.6, 1.3, 0.6), "clay", 0.0, 0.05, 0.0, 0.9, STONE)
	box(Vector3(l * 0.22 - 0.03, 1.63, 0.35), Vector3(0.76, 0.14, 0.76), "clay", 0.0, 0.05, 0.0, 1.05, STONE)


func _h_papyrus(o: Vector3, h: float) -> void:
	for k in 3:
		var top := o + Vector3(rr(-0.4, 0.4), h * rr(0.75, 1.1), rr(-0.4, 0.4))
		var s := o + Vector3(rr(-0.15, 0.15), 0, rr(-0.15, 0.15))
		limb(PackedVector3Array([s, top]), PackedFloat32Array([0.022, 0.014]), "palm", 3)
		for j in 11:
			var a := TAU * float(j) / 11.0
			var c0 := col("palm", r(), 0.85)
			var c1 := col("reed", r(), 1.25)
			var e := top + Vector3(cos(a) * 0.30, rr(0.02, 0.24), sin(a) * 0.30)
			var w := Vector3(-sin(a), 0, cos(a)) * 0.03
			tri(top, e - w, e + w, Vector3.UP, c0, c1, c1, Vector3(0.6, 0.9, 0.9), leaf_kind, Vector2(top.x, top.z), true)


## A long reed hall on a bank of mud, twelve tiers of letters in it, the lowest going back to the river.
func _silt_library() -> void:
	const L := 14.4
	var y := maxf(gy(0, -5.0), maxf(gy(-7.0, -4.0), gy(7.0, -4.0))) + 0.30
	var bank := func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var d := [1.0, 0.86, 0.0][int(roundf(w * 2.0))] as float
		var px := cos(a) * 10.4 * d * (1.0 + 0.08 * sin(a * 5.0))
		var pz := -5.6 + sin(a) * 4.9 * d * (1.0 + 0.10 * sin(a * 4.0 + 1.0))
		return Vector3(px, (gy(px, pz) - 0.05) if d > 0.95 else y, pz)
	h_sheet(30, 2, bank, h_plain("silt", 0.95), -1.0)
	_solid(Vector3(0, y - 0.35, -5.9), Vector3(17.0, 0.7, 6.0))
	var o := Vector3(0, y, -6.4)
	for i in 8:                                            # arches of bound reed, from the back over to the front, where they stand on posts
		var x := -L * 0.5 + L * float(i) / 7.0
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 11:
			var a := PI * float(k) / 10.0
			var py := 4.7 * pow(maxf(sin(a), 0.0), 0.62)
			pts.append(o + Vector3(x, maxf(py, 2.75 if k > 5 else -0.2), -cos(a) * 2.75))
			rs.append(0.21 if k < 9 else 0.17)
		pts = pts.slice(0, 10)
		rs = rs.slice(0, 10)
		limb(pts, rs, "reed", 7, 0.15)
		limb(PackedVector3Array([o + Vector3(x, -0.2, 2.55), o + Vector3(x, 2.95, 2.55)]), PackedFloat32Array([0.25, 0.17]), "reed", 7, 0.12)
		for k in 5:                                        # the cords round the bundles
			var q := o + Vector3(x, 0.3 + 0.6 * float(k), 2.55)
			limb(PackedVector3Array([q, q + Vector3(0, 0.09, 0)]), PackedFloat32Array([0.265 - 0.014 * float(k), 0.26 - 0.014 * float(k)]), "rope", 7)
		_solid(o + Vector3(x, 1.4, 2.55), Vector3(0.45, 2.8, 0.45))
	for j in 9:                                            # the mat of the roof
		var a0 := PI * (0.14 + 0.082 * float(j))
		var a1 := PI * (0.14 + 0.082 * float(j + 1))
		for i in 28:
			var x0 := -L * 0.5 - 0.5 + (L + 1.0) * float(i) / 28.0
			var x1 := x0 + (L + 1.0) / 28.0
			var p0 := o + Vector3(x0, 4.7 * pow(sin(a0), 0.62) + 0.2, -cos(a0) * 2.9)
			var p1 := o + Vector3(x0, 4.7 * pow(sin(a1), 0.62) + 0.2 + rr(0.0, 0.05), -cos(a1) * 2.9)
			var dx := Vector3(x1 - x0, 0, 0)
			var cc := col("thatch" if posmod(i + j, 3) != 0 else "hay", r(), rr(0.8, 1.05))
			quad(p0, p0 + dx, p1 + dx, p1, Vector3(0, sin(a0), -cos(a0)).normalized(), cc, WOOD)
			var cu := col("reed", r(), 0.55)
			cu.a = 0.5
			quad(p0 - Vector3(0, 0.1, 0), p0 + dx - Vector3(0, 0.1, 0), p1 + dx - Vector3(0, 0.1, 0), p1 - Vector3(0, 0.1, 0), Vector3(0, -sin(a0), cos(a0)).normalized(), cu, WOOD)
	for i in 90:                                           # its ragged eave
		var ex := rr(-L * 0.5 - 0.5, L * 0.5 + 0.5)
		leaf(o + Vector3(ex, 3.35 + rr(-0.05, 0.15), 2.55), Vector3(rr(-0.2, 0.2), -0.9, 0.55), rr(0.35, 0.65), 0.10, Vector3(0, 0.5, 1), col("thatch", r(), 0.8), col("hay", r(), 1.0), 0.3)
	# the shelves: twelve tiers. The lowest is half gone.
	box(o + Vector3(0, 1.75, -1.72), Vector3(L - 0.7, 3.9, 0.10), "silt", 0.0, 0.0, 0.0, 0.8, STONE)
	for k in 12:
		var sy := 0.12 + 0.285 * float(k)
		box(o + Vector3(0, sy - 0.03, -1.38), Vector3(L - 0.9, 0.045, 0.62), "plank", 0.0, 0.0, 0.0, 0.9)
		var x3 := -L * 0.5 + 0.62
		while x3 < L * 0.5 - 0.62:
			var w := rr(0.26, 0.40)
			var gone := k == 0 and (sin(x3 * 1.3) > -0.2)
			if not gone and r() > 0.05:
				_h_tablet(o + Vector3(x3 + w * 0.5, sy, -1.14), w - 0.035, rr(0.17, 0.225), ["clay", "clay", "silt", "clayrose", "claygreen"][int(r() * 4.99)] if k > 0 else "mud")
			x3 += w
	for i in 15:
		var x4 := rr(-L * 0.5 + 0.8, L * 0.5 - 0.8)
		if sin(x4 * 1.3) > -0.3:
			mass(o + Vector3(x4, 0.04, -1.0 + rr(-0.15, 0.2)), Vector3(rr(0.3, 0.65), rr(0.12, 0.24), rr(0.25, 0.4)), "mud", 0.25, 1.35, 0.0, 1.0, STONE, -0.3)
	_solid(o + Vector3(0, 1.75, -1.4), Vector3(L - 0.7, 3.5, 0.8))
	# the trough, the pens, a letter begun
	_put(Vector3(2.5, y, -2.7), 0.12, func() -> void:
		for s: float in [-1.0, 1.0]:
			box(Vector3(0, 0.30, 0.30 * s), Vector3(1.8, 0.5, 0.09), "plank")
			box(Vector3(0.9 * s, 0.30, 0), Vector3(0.09, 0.5, 0.68), "plank")
		box(Vector3(0, 0.38, 0), Vector3(1.72, 0.05, 0.52), "mud", 0.0, 0.0, 0.0, 1.5, STONE)
		for k in 6:
			limb(PackedVector3Array([Vector3(-0.7 + 0.1 * float(k), 0.4, 0.05), Vector3(-0.78 + 0.13 * float(k), 0.95 + 0.05 * float(posmod(k, 3)), -0.12)]), PackedFloat32Array([0.018, 0.012]), "hay", 4)
		_put(Vector3(0.45, 0.60, 0.26), 0.0, func() -> void: _h_tablet(Vector3.ZERO, 0.42, 0.30, "clay")))
	_solid(Vector3(2.5, y + 0.3, -2.7), Vector3(1.9, 0.6, 0.75), 0.12)
	box(Vector3(-2.6, y + 0.22, -2.7), Vector3(1.5, 0.44, 0.4), "reed", -0.1)
	# green channels round about
	for q: Array in [[-14.0, -3.8, 4.4, 5.2], [14.0, -4.6, 4.4, 5.4], [0.0, -14.4, 9.0, 2.6]]:
		var wx := float(q[0])
		var wz := float(q[1])
		var wy := h_basin(wx, wz, float(q[2]), float(q[3]), "silt", 0.9, 0.08, 0.9)
		for i in 9:
			var a2 := r() * TAU
			_h_papyrus(on(wx + cos(a2) * (float(q[2]) + 0.4), wz + sin(a2) * (float(q[3]) + 0.4)), rr(1.2, 2.2))
		for i in 7:
			var a3 := r() * TAU
			var d := sqrt(r()) * 0.8
			h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(wx + cos(a3) * d * float(q[2]), wy + 0.015, wz + sin(a3) * d * float(q[3]))), h_disc(0.22, 0.2, 7), "lily", 1.0)
	h_blades(0, -4.6, 13.0, 6.0, 420, "grass", 0.5, 0.035, func(x: float, z: float) -> bool: return Vector2(x / 11.4, (z + 5.6) / 5.9).length() > 1.0 and absf(x) < 9.6 and (absf(x) > 1.6))


## A brick of river mud somebody wrote on: a line or two of signs pressed in with a reed.
func _h_tablet(o: Vector3, w: float, h: float, role: String) -> void:
	var tone := rr(1.6, 2.2)
	var tilt := rr(-0.03, 0.03)
	var cc := col(role, r(), tone)
	cc.a = 0.9
	var x := Vector3(w * 0.5, tilt * w, 0)
	var up := Vector3(0, h, -0.03)
	quad(o - x, o + x, o + x + up, o - x + up, Vector3(0, 0.1, 1).normalized(), cc)
	var ct := col(role, r(), tone * 1.12)
	quad(o - x + up, o + x + up, o + x * 0.96 + up + Vector3(0, 0, -0.2), o - x * 0.96 + up + Vector3(0, 0, -0.2), Vector3.UP, ct)
	for s: float in [-1.0, 1.0]:
		quad(o + x * s, o + x * s + up, o + x * s + up + Vector3(0, 0, -0.2), o + x * s + Vector3(0, 0, -0.2), Vector3(s, 0, 0), Color(cc.r * 0.7, cc.g * 0.7, cc.b * 0.7, 0.7))
	var ck := col("mud", r(), 0.6)
	for k in 5:
		var q := o + up * (0.72 if k < 3 else 0.32) + Vector3(w * (-0.30 + 0.28 * float(posmod(k, 3))) + rr(-0.02, 0.02), 0, 0.012)
		var d := Vector3(rr(-0.05, 0.05), rr(-0.045, 0.045), 0)
		var e := Vector3(-d.y, d.x, 0).normalized() * 0.014
		tri(q - e, q + e, q + d + d.normalized() * 0.03, Vector3.BACK, ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO)


## Sixteen ribs of a ship in the mud, and between them her cargo: birds, thousands, all talking.
func _ship_of_birds() -> void:
	patch(0, -8.6, 11.0, 11.0, "silt", 0.03, 5, 34, 0.12, 0.8)
	patch(0.4, -8.6, 8.2, 9.2, "feather", 0.06, 4, 30, 0.2, 0.82)
	for q: Array in [[-5.6, -3.4, 2.4, 1.0], [6.4, -4.6, 1.9, 1.3], [-7.6, -11.4, 1.7, 2.0], [7.8, -11.0, 1.6, 2.2], [2.6, -1.0, 1.1, 0.45]]:
		h_basin(float(q[0]), float(q[1]), float(q[2]), float(q[3]), "feather", 0.5, 0.03, 0.8)
	var base := gy(0, -8.8)
	const YAW := -1.02
	_put(Vector3(0, 0, -8.8), YAW, func() -> void:
		limb(PackedVector3Array([Vector3(-8.2, base + 0.05, 0), Vector3(0, base + 0.22, 0), Vector3(8.6, base + 0.10, 0)]), PackedFloat32Array([0.22, 0.26, 0.24]), "tar", 6, 0.2, 0.3)
		for i in 8:
			var x := -6.9 + 1.97 * float(i)
			var full := 1.0 - 0.38 * pow(absf(x) / 7.4, 2.0)      # wide amidships, fine at the ends
			for s: float in [-1.0, 1.0]:
				var h := (4.3 + 0.35 * pow(absf(x) / 7.0, 2.0)) * rr(0.88, 1.05)
				var w := 2.75 * full
				var g0 := base
				var pts := PackedVector3Array([Vector3(x, g0 + 0.1, 0.2 * s), Vector3(x, g0 + 0.32, w * 0.62 * s), Vector3(x + rr(-0.05, 0.05), g0 + 1.25, w * 0.98 * s), Vector3(x + rr(-0.1, 0.1), g0 + 2.6, w * 1.08 * s), Vector3(x + rr(-0.16, 0.16), g0 + h, w * 0.92 * s)])
				limb(pts, PackedFloat32Array([0.21, 0.23, 0.20, 0.16, 0.09]), "tar", 6, 0.25, 0.25)
				_solid(Vector3(0, 0, -8.8) + Vector3(x, base + 1.8, w * s).rotated(Vector3.UP, YAW), Vector3(0.45, 3.6, 0.6), YAW)
				for k in 13:                                   # weed
					var q2 := along(pts, rr(0.25, 0.92))
					leaf(q2 + Vector3(rr(-0.12, 0.12), 0, 0.14 * s), Vector3(rr(-0.15, 0.15), -1.0, 0.1 * s), rr(0.35, 0.95), 0.13, Vector3(0, 0.3, s), col("jungle", r(), 0.55), col("moss", r(), 0.75), 0.5)
				h_wader(pts[4] + Vector3(0, 0.03, 0), rr(0, TAU), 0.42, "featherwhite", "cinder")
		for s2: float in [-1.0, 1.0]:                        # two strakes that still hold
			for k2 in 2:
				var yy := base + 0.95 + 0.5 * float(k2)
				h_beam(Vector3(-5.0 if s2 < 0.0 else 0.8, yy, 2.62 * s2), Vector3(0.9 if s2 < 0.0 else 5.0, yy + 0.06, 2.60 * s2), 0.16, "plank", 0.7)
		var stern := Vector3(8.6, base, 0)                    # the stern post, leaning, with her name (she lies stern to him)
		h_beam(stern - Vector3(0, 0.3, 0), stern + Vector3(1.5, 4.9, 0.1), 0.46, "tar", 1.4)
		_solid(Vector3(0, 0, -8.8) + Vector3(9.0, base + 1.6, 0).rotated(Vector3.UP, YAW), Vector3(0.9, 3.2, 0.6), YAW)
		var t := Transform3D(Basis(Vector3.BACK, -0.29), stern + Vector3(1.02, 3.35, 0.36))
		h_poly(t, PackedVector2Array([Vector2(-1.15, -0.27), Vector2(1.05, -0.33), Vector2(1.15, 0.27), Vector2(-1.05, 0.30)]), "wood", 1.1, false, true, WOOD)
		for k3 in 7:
			var u := -0.9 + 0.27 * float(k3)
			var tt := t
			tt.origin += t.basis.z * 0.012
			h_stroke(tt, Vector2(u, -0.15), Vector2(u + 0.02, 0.15), 0.045, GILT, 1.2)
			h_stroke(tt, Vector2(u, [0.13, 0.0, -0.13][posmod(k3, 3)]), Vector2(u + 0.15, [0.13, 0.12, -0.13][posmod(k3 * 2, 3)]), 0.04, GILT, 1.2)
		for i in 1150:                                       # the cargo
			var u2 := rr(-1.0, 1.0)
			var bx := u2 * 7.7
			var half := 2.55 * (1.0 - 0.38 * u2 * u2)
			var v2 := rr(-1.0, 1.0)
			var heap := 1.5 * (1.0 - v2 * v2) * (1.0 - u2 * u2) * (0.6 + 0.8 * h_noise(Vector3(bx * 0.6, 0, v2 * 2.0)))
			var white := h_noise(Vector3(bx * 0.8, 3, v2 * half * 0.8)) > 0.42
			h_wader(Vector3(bx, base + 0.08 + heap, v2 * half), rr(-0.9, 0.9) + (0.0 if r() < 0.7 else PI), rr(0.40, 0.56), "featherwhite", "featherwhite" if white and r() < 0.8 else "cinder"))
	_put(Vector3(0, base + 0.1, -8.8), YAW, func() -> void: mass(Vector3.ZERO, Vector3(6.9, 1.2, 2.1), "feather", 0.2, 0.7, 0.0, 1.0, STONE, -0.2))
	for i in 34:                                           # some of it always in the air
		h_flying(Vector3(rr(-9.0, 9.5), base + rr(4.4, 9.5), rr(-15.0, -4.0)), rr(0, TAU), rr(0.55, 0.9), "featherwhite" if posmod(i, 3) != 0 else "cinder", "featherwhite", false, rr(0.0, 0.4))
	for i in 40:
		var fx := rr(-10.0, 10.0)
		var fz := rr(-1.8, 1.6)
		if absf(fx) > 1.5:
			h_wader(on(fx, fz, 0.05), rr(0, TAU), rr(0.38, 0.52), "featherwhite", "cinder" if posmod(i, 2) == 0 else "featherwhite")
	for i in 16:                                           # samphire, turning
		var a := TAU * float(i) / 16.0 + rr(-0.15, 0.15)
		if absf(angle_difference(a, PI * 0.5)) < 0.25:
			continue
		h_blades(cos(a) * 10.6, -8.6 + sin(a) * 10.4, 1.5, 0.9, 44, ["heather", "clothgreen", "rose", "heather"][posmod(i, 4)], 0.32, 0.055)


## A woman of white salt who looks down the road; behind her the pans, squares full of sky.
func _salt_widow() -> void:
	var g0 := gy(0, -2.3)
	patch(0, -2.2, 3.4, 2.6, "salt", 0.05, 4, 26, 0.15, 0.92)
	_put(Vector3(0, g0, -2.3), 0.0, _h_widow)
	_solid(Vector3(0, g0 + 0.9, -2.3), Vector3(0.9, 1.8, 0.8))
	for i in 34:                                           # crystals at the hem, square as salt is
		var a := r() * TAU
		var d := rr(0.62, 1.25)
		var k := rr(0.05, 0.17) * (1.5 - d * 0.6)
		var q := on(cos(a) * d, -2.3 + sin(a) * d, k * 0.35)
		box(q, Vector3(k, k, k) * 1.3, "salt" if posmod(i, 5) != 0 else "ice", r() * TAU, rr(-0.5, 0.5), rr(-0.5, 0.5), 1.1, STONE)
	for j in 3:                                            # the pans
		for i in 5:
			var x := (float(i) - 2.0) * 5.1
			var z := -7.2 - 4.9 * float(j)
			var top := gy(x, z)
			for c4: Vector2 in [Vector2(-2.2, -2.1), Vector2(2.2, -2.1), Vector2(2.2, 2.1), Vector2(-2.2, 2.1)]:
				top = maxf(top, gy(x + c4.x, z + c4.y))
			top += 0.10
			var w := Vector3(2.22, 0, 0)
			var l := Vector3(0, 0, 2.12)
			var o := Vector3(x, top, z)
			if posmod(i * 2 + j, 5) == 3:                      # one that has dried out white
				box(o, Vector3(4.44, 0.06, 4.24), "salt", 0.0, 0.0, 0.0, 1.0, STONE)
			else:
				h_water(o - w - l, o + w - l, o + w + l, o - w + l)
				for k in 12:                                     # a crust along its edge
					var u := rr(-1.0, 1.0)
					mass(o + (Vector3(u * 2.1, 0.0, 2.02 * signf(rr(-1, 1))) if posmod(k, 2) == 0 else Vector3(2.12 * signf(rr(-1, 1)), 0.0, u * 2.0)), Vector3(rr(0.15, 0.4), 0.05, rr(0.12, 0.3)), "salt", 0.3, 1.0, 0.0, 1.0, STONE, -0.1)
			for s: float in [-1.0, 1.0]:                         # clay dykes
				var deep := maxf(top - minf(gy(x, z - 2.4), gy(x, z + 2.4)), 0.0) + 0.3
				box(o + Vector3(0, 0.08 - deep * 0.5, 2.36 * s), Vector3(5.0, deep + 0.14, 0.44), "silt", 0.0, 0.0, 0.0, 1.0, STONE)
				box(o + Vector3(2.46 * s, 0.08 - deep * 0.5, 0), Vector3(0.44, deep + 0.14, 4.4), "silt", 0.0, 0.0, 0.0, 1.0, STONE)
	for q2: Vector3 in [Vector3(-4.9, 0.7, -3.7), Vector3(-6.2, 0.5, -3.3), Vector3(5.6, 0.6, -3.7)]:      # heaps, raked up
		mass(on(q2.x, q2.z, q2.y * 0.2), Vector3(q2.y * 1.15, q2.y * 1.1, q2.y * 1.1), "salt", 0.12, 1.0, 0.0, 1.0, STONE, -0.18)
		_solid(on(q2.x, q2.z, q2.y * 0.4), Vector3(q2.y * 1.6, q2.y, q2.y * 1.6))
	var rk := on(1.75, -2.5)                                # the rake beside her
	h_beam(rk + Vector3(0.15, 0, 0.1), rk + Vector3(-0.18, 2.05, -0.12), 0.05, "wood", 1.1)
	h_beam(rk + Vector3(-0.62, 2.10, -0.05), rk + Vector3(0.26, 2.00, -0.20), 0.09, "wood", 0.9)
	for k in 7:
		h_beam(rk + Vector3(-0.56 + 0.125 * float(k), 2.10, -0.06), rk + Vector3(-0.54 + 0.125 * float(k), 2.28, 0.0), 0.032, "wood", 0.9)
	h_blades(-6.5, -2.2, 3.0, 1.6, 100, "heather", 0.3, 0.05)
	h_blades(6.8, -2.0, 3.0, 1.6, 100, "clothgreen", 0.3, 0.05)


func _h_widow() -> void:
	var skirt := func(u: float, w: float) -> Vector3:      # skirt and bodice in one skin, folds that die out at the waist
		var a := TAU * u
		var y := 1.42 * w
		var rad := lerpf(0.50, 0.17, pow(smoothstep(0.0, 0.70, w), 0.8)) + 0.075 * smoothstep(0.70, 0.90, w) - 0.10 * smoothstep(0.93, 1.0, w)
		rad += 0.05 * sin(a * 9.0 + 2.0 * w) * (1.0 - smoothstep(0.1, 0.62, w)) + 0.02 * (h_noise(Vector3(cos(a) * 4.0, y * 5.0, sin(a) * 4.0)) - 0.5)
		return Vector3(cos(a) * rad * 1.06, y, sin(a) * rad * lerpf(0.95, 0.74, w))
	h_sheet(36, 9, skirt, h_plain("salt", 1.0), -1.0)
	limb(PackedVector3Array([Vector3(0, 1.36, 0), Vector3(0, 1.48, 0.01)]), PackedFloat32Array([0.075, 0.062]), "salt", 7)
	mass(Vector3(0, 1.60, 0.015), Vector3(0.105, 0.135, 0.115), "salt", 0.05, 1.0, 0.0, 1.0, STONE)       # no face any more
	var scarf := func(u: float, w: float) -> Vector3:      # a kerchief, tied under the chin
		var a := PI * (-1.24 + 1.48 * u)
		var rad := 0.150 * sin(minf(w * 1.5, 1.0) * PI * 0.5) + 0.12 * smoothstep(0.62, 1.0, w)
		return Vector3(cos(a) * rad, 1.765 - 0.36 * w, sin(a) * rad * 1.08 - 0.012)
	h_sheet(14, 6, scarf, h_plain("snow", 0.95), 1.0)
	h_sheet(14, 6, scarf, h_plain("salt", 0.7), -1.0)
	for s: float in [-1.0, 1.0]:                           # shawl ends crossed on her breast
		limb(PackedVector3Array([Vector3(0.17 * s, 1.36, -0.02), Vector3(0.10 * s, 1.24, 0.13), Vector3(-0.07 * s, 1.02, 0.15)]), PackedFloat32Array([0.075, 0.06, 0.025]), "snow", 6, 0.1)
	limb(PackedVector3Array([Vector3(-0.19, 1.34, 0), Vector3(-0.31, 1.10, 0.02), Vector3(-0.22, 0.98, 0.20), Vector3(-0.10, 1.00, 0.26)]), PackedFloat32Array([0.065, 0.058, 0.042, 0.032]), "salt", 7, 0.05)
	limb(PackedVector3Array([Vector3(0.19, 1.34, 0), Vector3(0.36, 1.36, 0.04), Vector3(0.50, 1.50, 0.10), Vector3(0.30, 1.62, 0.17), Vector3(0.13, 1.67, 0.19)]), PackedFloat32Array([0.065, 0.058, 0.052, 0.04, 0.03]), "salt", 7, 0.05)
	h_poly(Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0.045, 1.655, 0.20)), PackedVector2Array([Vector2(-0.09, -0.05), Vector2(0.06, -0.07), Vector2(0.09, 0.03), Vector2(-0.07, 0.06)]), "salt", 1.0, false, true)   # her hand up against the light
	_put(Vector3(-0.36, 0.80, 0.13), 0.3, func() -> void:         # the basket on her arm
		lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.0, -0.13), Vector2(0.13, -0.13), Vector2(0.185, 0.02), Vector2(0.20, 0.05), Vector2(0.17, 0.05), Vector2(0.0, 0.03)]), "salt", 12, STONE, false, 0.88)
		for k in 7:
			var a0 := PI * float(k) / 7.0
			var a1 := PI * float(k + 1) / 7.0
			limb(PackedVector3Array([Vector3(cos(a0) * 0.185, 0.04 + sin(a0) * 0.24, 0), Vector3(cos(a1) * 0.185, 0.04 + sin(a1) * 0.24, 0)]), PackedFloat32Array([0.018, 0.018]), "salt", 5)
		for k in 7:
			mass(Vector3(rr(-0.11, 0.11), 0.07, rr(-0.11, 0.11)), Vector3(0.05, 0.05, 0.05), "snow", 0.2, 1.0, 0.0, 1.0, STONE))


## A baobab as wide as a barn, a door in it, and inside the round room where nobody may leave until it is settled.
func _judges_baobab() -> void:
	const CZ := -7.4
	var c := Vector3(0, gy(0, CZ), CZ)
	const DOOR := 0.24                                       # half the door's width, as an angle
	var lobes := func(a: float, y: float) -> float:
		var rad := lerpf(4.35, 2.9, smoothstep(1.0, 9.5, y)) + 0.9 * exp(-y * 0.9)
		rad *= 1.0 + 0.055 * sin(a * 7.0 + 0.8) + 0.035 * sin(a * 12.0 + y * 0.35) + 0.07 * (h_noise(Vector3(cos(a) * 2.5, y * 0.45, sin(a) * 2.5)) - 0.5)
		return rad * (1.0 - 0.72 * smoothstep(8.6, 10.6, y)) + 0.35 * exp(-pow(y - 7.6, 2.0) * 0.5)
	var at_door := func(a: float, y: float) -> bool:
		return absf(angle_difference(a, PI * 0.5)) < DOOR and y < 2.25
	var skin := func(u: float, w: float) -> Vector3:
		var a := PI * 0.5 + TAU * u + (0.0)
		var y := 10.6 * pow(w, 1.15)
		var rad: float = lobes.call(a, y)
		return c + Vector3(cos(a) * rad, y - (0.3 if w < 0.01 else 0.0), sin(a) * rad)
	h_sheet(60, 24, skin, func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - c
		if bool(at_door.call(atan2(q.z, q.x), q.y)):
			return Color(0, 0, 0, 0)
		var worn := smoothstep(0.55, 0.75, h_noise(q * 0.5 + Vector3(4, 0, 0)))
		var cc := col("fur", 0.2 + 0.45 * h, 1.45 * lerpf(0.78, 1.1, nm.y * 0.5 + 0.5)).lerp(col("clayrose", h, 0.9), 0.38 * worn)
		cc.a = 0.92
		return cc, -1.0, WOOD)
	h_sheet(30, 9, func(u: float, w: float) -> Vector3:      # the room: walls, and a dome with a hole to the sky
		var a := PI * 0.5 + TAU * u
		var y := 7.4 * w
		var rad := 3.35 * sqrt(maxf(1.0 - pow(w * 0.97, 3.0), 0.0))
		return c + Vector3(cos(a) * rad, y, sin(a) * rad), func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - c
		if bool(at_door.call(atan2(q.z, q.x), q.y - 0.3)):
			return Color(0, 0, 0, 0)
		var cc := col("clay", h, lerpf(1.1, 0.6, q.y / 7.0) + 0.1 * nm.y)
		cc.a = 0.8
		return cc, 1.0, WOOD)
	h_poly(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0.2, 6.6, -0.3)), h_disc(0.85, 0.7, 9), "white", 1.0, true)      # day, high up
	patch(0, CZ, 3.4, 3.4, "clay", 0.05, 3, 24, 0.02, 1.0)
	h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), c + Vector3(0.3, 0.09, 0.5)), h_disc(1.0, 0.8, 11), "cream", 1.0, true)     # ... and where it falls
	for i in 26:                                           # the bench, polished
		var a := PI * 0.5 + DOOR * 1.6 + (TAU - DOOR * 3.2) * (float(i) + 0.5) / 26.0
		box(c + _ring_pt(a, 2.95) + Vector3(0, 0.24, 0), Vector3(0.72, 0.48, 0.78), "clay", -a, 0.0, 0.0, 1.35, STONE)
	lathe(c + Vector3(-0.35, 0.05, -0.2), PackedVector2Array([Vector2(0.18, 0), Vector2(0.40, 0.28), Vector2(0.46, 0.55), Vector2(0.36, 0.86), Vector2(0.19, 1.0), Vector2(0.25, 1.12), Vector2(0.16, 1.10)]), "tile", 14, STONE, false, 1.25)
	lathe(c + Vector3(-0.35, 0.05, -0.2), PackedVector2Array([Vector2(0.455, 0.58), Vector2(0.44, 0.66)]), "cream", 14)
	_solid(c + Vector3(-0.35, 0.6, -0.2), Vector3(0.7, 1.1, 0.7))
	for i in 13:                                           # the wall a body feels: all but the door
		var a2 := PI * 0.5 + TAU * (float(i) + 1.0) / 14.0
		_solid(c + _ring_pt(a2, 3.85) + Vector3(0, 2.5, 0), Vector3(1.1, 5.0, 2.0), -a2)
	# the doorway: posts, lintel, reveals, and the door, open inwards
	var out: float = lobes.call(PI * 0.5, 1.0)
	for s: float in [-1.0, 1.0]:
		var p := c + Vector3(1.05 * s, 0, out - 0.05)
		h_beam(p - Vector3(0, 0.2, 0), p + Vector3(-0.06 * s, 2.35, -0.05), 0.34, "plank", 0.9)
		quad(p, p + Vector3(0, 2.4, 0), Vector3(p.x, c.y + 2.4, c.z + 3.0), Vector3(p.x, c.y, c.z + 3.0), Vector3(-s, 0, 0), col("clay", 0.4, 0.8), WOOD)
	h_beam(c + Vector3(-1.35, 2.42, out), c + Vector3(1.35, 2.36, out), 0.38, "plank", 1.0)
	quad(c + Vector3(-1.05, 2.25, out), c + Vector3(1.05, 2.25, out), c + Vector3(1.05, 2.25, 3.0), c + Vector3(-1.05, 2.25, 3.0), Vector3.DOWN, col("clay", 0.2, 0.6), WOOD)
	for k in 5:
		box(c + Vector3(-0.98 - 0.20 * float(k), 1.08, out + 0.32 + 0.145 * float(k)), Vector3(0.24, 2.05, 0.08), "wood", -0.63, 0.0, 0.0, rr(0.95, 1.2))
	for y3: float in [0.45, 1.7]:
		h_beam(c + Vector3(-0.92, y3, out + 0.36), c + Vector3(-1.85, y3, out + 1.02), 0.10, "plank", 0.8)
	_solid(c + Vector3(-1.38, 1.0, out + 0.62), Vector3(1.2, 2.0, 0.15), -0.63)
	# the crown: stubby arms, as if the roots were up there
	for i in 11:
		var a3 := 2.4 * float(i) + 0.5
		var l := rr(3.2, 5.6)
		var u := _ring_pt(a3, 1.0)
		var from := c + u * rr(0.5, 1.5) + Vector3(0, rr(8.4, 9.8), 0)
		var elbow := from + u * l * 0.62 + Vector3(0, rr(0.9, 2.2), 0)
		var tip := elbow + u * l * 0.34 + Vector3(rr(-0.6, 0.6), rr(1.0, 2.2), rr(-0.6, 0.6))
		limb(PackedVector3Array([from, from + u * l * 0.32 + Vector3(0, 0.3, 0), elbow, tip]), PackedFloat32Array([0.95, 0.66, 0.36, 0.13]), "fur", 7, 0.2)
		for k in 4:
			var b := a3 + (float(k) - 1.5) * 0.75
			var e := tip + _ring_pt(b, rr(0.7, 1.5)) + Vector3(0, rr(0.2, 1.1), 0)
			bough(tip if k > 0 else elbow, e, 0.11, 0.03, "fur", 4, 0.05, 2)
			crown(e, Vector3(0.78, 0.40, 0.72), "leaf", 11.0, 0.32, 0.0, 0.5, 0.4, 0.95)
		if posmod(i, 2) == 0:                                # its fruit
			for k2 in 2:
				var f := elbow + Vector3(rr(-0.6, 0.6), 0, rr(-0.6, 0.6))
				limb(PackedVector3Array([f, f - Vector3(0, 0.75, 0)]), PackedFloat32Array([0.015, 0.012]), "bark", 3)
				mass(f - Vector3(0, 0.95, 0), Vector3(0.13, 0.22, 0.13), "moss", 0.1, 1.0, 0.0, 1.0, STONE)
	for i in 16:                                           # bats, asleep like fruit too: under the lintel's brow and in the room
		var o := c + (Vector3(rr(-2.6, 2.6), rr(4.4, 5.4), rr(-1.8, 1.0)) if i < 9 else Vector3(-0.85 + 0.29 * float(i - 9), 2.24, out - 0.35 - 0.2 * float(posmod(i, 2))))
		if i < 9:
			o = c + _ring_pt(0.7 * float(i), 2.1) + Vector3(0, 5.6, 0)
		_h_bat(o, 0.30)
	for i in 9:
		_h_bat(c + Vector3(cos(0.35 * float(i) + 0.2) * 3.6, 9.35 + 0.1 * sin(float(i) * 2.0), sin(0.35 * float(i) + 0.2) * 3.3) + Vector3(0, 0.35, 0), 0.5)
	patch(0, 0.0, 3.6, 3.2, "clay", 0.03, 4, 26, 0.2, 1.05)
	h_path(PackedVector2Array([Vector2(0, -1.0), Vector2(0, -5.2)]), 2.5, "clay", 0.045, 1.05)
	h_blades(0, -3.5, 11.0, 8.5, 620, "drygrass", 0.55, 0.045, func(x: float, z: float) -> bool: return Vector2(x, z - CZ).length() > 5.4 and Vector2(x / 3.4, z / 3.2).length() > 1.0)


func _h_bat(o: Vector3, h: float) -> void:
	limb(PackedVector3Array([o, o - Vector3(0, h * 0.35, 0), o - Vector3(0, h * 0.8, 0), o - Vector3(0, h, 0)]), PackedFloat32Array([h * 0.05, h * 0.24, h * 0.20, h * 0.08]), "cinder", 5, 0.1)
	mass(o - Vector3(0, h * 1.02, 0), Vector3(h * 0.12, h * 0.13, h * 0.12), "rust", 0.1, 0.9, 0.0, 1.0, STONE)


## A road nobody made but the elephants: waist deep in red earth, dead straight, prints as wide as a shield.
func _elephants_road() -> void:
	const FROM := 7.0
	const LONG := 38.0
	for s: float in [-1.0, 1.0]:
		var bank := func(u: float, w: float) -> Vector3:
			var z := FROM - LONG * u
			var ends := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.90, 1.0, u))
			var k := int(roundf(w * 7.0))
			var wob := (h_noise(Vector3(z * 0.5, float(k), s * 4.0)) - 0.5)
			var x: float = float([1.35, 1.62, 1.86, 2.1, 2.7, 4.0, 5.8, 7.6][k]) + wob * (0.12 if k < 3 else 0.7)
			var y: float = [-0.05, 0.12, 0.52, 0.94, 1.16, 0.95, 0.42, -0.06][k]
			return on(x * s, z, (y + (wob * 0.22 if k > 2 and k < 7 else 0.0)) * (ends if y > 0.0 else 1.0))
		h_sheet(44, 7, bank, func(mid: Vector3, nm: Vector3, h: float) -> Color:
			var inner := absf(mid.x) < 2.05
			var cc := col("redrock" if inner else ("drygrass" if absf(mid.x) > 2.75 and h > 0.25 else "clay"), h if not inner else 0.3 + 0.4 * h, (1.12 if inner else 0.95) * lerpf(0.8, 1.1, nm.y * 0.5 + 0.5))
			cc.a = 0.95
			return cc, -s)
		for i in 6:
			_solid(on(2.75 * s, 3.4 - 5.6 * float(i), 0.5), Vector3(1.7, 1.1, 5.6))
		h_blades(4.4 * s, FROM - LONG * 0.5, 2.6, LONG * 0.47, 1500, "drygrass", 0.75, 0.045, func(x: float, z: float) -> bool: return h_noise(Vector3(x * 0.7, 1, z * 0.5)) > 0.24, 1.05, true)
	# the blades above stand on the ground; the banks' own grow on the crest
	for i in 520:
		var s2 := 1.0 if posmod(i, 2) == 0 else -1.0
		var x := rr(2.25, 3.9)
		var z := rr(FROM - LONG + 4.0, FROM - 4.0)
		var o := on(x * s2, z, 1.02 - 0.12 * absf(x - 2.8))
		var h := rr(0.5, 1.0)
		var t := r()
		var a := r() * TAU
		var w := Vector3(cos(a), 0, sin(a)) * 0.05
		var c1 := col("drygrass" if t < 0.6 else "hay", r(), 1.15)
		tri(o - w, o + w, o + Vector3(rr(-0.4, 0.4), 1.0, rr(-0.4, 0.4)) * h, Vector3(0, 1, 0.5).normalized(), col("drygrass", t, 0.65), col("drygrass", t, 0.65), c1, Vector3(0, 0, 0.7), leaf_kind, Vector2(o.x, o.z), true)
	h_path(PackedVector2Array([Vector2(0, FROM), Vector2(0, FROM - LONG)]), 3.7, "redrock", 0.03, 1.02, 1.2)
	for i in 21:                                           # the great round prints, hind on fore
		var z2 := 5.6 - 1.62 * float(i)
		var x2 := 0.62 * (1.0 if posmod(i, 2) == 0 else -1.0) + rr(-0.1, 0.1)
		_h_print(x2, z2, rr(0.36, 0.46))
		if posmod(i, 5) == 2:
			_h_print(-x2 * 0.7, z2 - 0.6, 0.20)              # a calf went too
	for i in 40:                                           # marula stones
		var o2 := on(rr(-1.2, 1.2), rr(-22.0, 5.0), 0.05)
		mass(o2, Vector3(0.05, 0.04, 0.05), "cream" if posmod(i, 3) != 0 else "yolk", 0.15, 1.0, 0.0, 1.0, STONE)
	var b := on(3.1, -4.6)                                  # the boulder they rub on, shining
	mass(b + Vector3(0, 1.05, 0), Vector3(1.55, 1.75, 1.75), "redrock", 0.13, 1.12, 0.0, 1.0, STONE, -0.75)
	mass(b + Vector3(-0.22, 1.15, 0.12), Vector3(1.48, 0.62, 1.70), "clayrose", 0.05, 1.3, 0.0, 1.0, STONE)
	_solid(b + Vector3(0, 1.2, 0), Vector3(2.5, 2.6, 2.8))
	_tree(on(-9.0, -15.0), "acacia", 1.05)
	_tree(on(10.0, -23.0), "acacia", 0.9)
	_tree(on(5.8, 0.6), "thornbush", 0.8)


func _h_print(x: float, z: float, rad: float) -> void:
	for i in 14:
		var a0 := TAU * float(i) / 14.0
		var a1 := TAU * float(i + 1) / 14.0
		var toe := 1.0 + (0.10 if sin(a0) < -0.3 and posmod(i, 2) == 0 else 0.0)
		var q0 := on(x + cos(a0) * rad, z + sin(a0) * rad * 1.12, 0.045)
		var q1 := on(x + cos(a1) * rad, z + sin(a1) * rad * 1.12, 0.045)
		var o0 := on(x + cos(a0) * rad * 1.16 * toe, z + sin(a0) * rad * 1.30 * toe, 0.10)
		var o1 := on(x + cos(a1) * rad * 1.16 * toe, z + sin(a1) * rad * 1.30 * toe, 0.10)
		var g0 := on(x + cos(a0) * rad * 1.4, z + sin(a0) * rad * 1.52, 0.035)
		var g1 := on(x + cos(a1) * rad * 1.4, z + sin(a1) * rad * 1.52, 0.035)
		var cd := col("tile", r(), 0.75)
		cd.a = 0.6
		tri(q0, q1, on(x, z, 0.04), Vector3.UP, cd, cd, cd, Vector3.ZERO, STONE, Vector2.ZERO)
		quad(q0, q1, o1, o0, Vector3(-cos(a0), 0.6, -sin(a0)).normalized(), col("tile", r(), 0.95))
		quad(o0, o1, g1, g0, Vector3(cos(a0), 1.6, sin(a0)).normalized(), col("redrock", r(), 1.18))


## A rock adrift: a lawn on top, a keel of stone below, roots that hang out of it with drops on them. `ce` the lawn's middle.
func h_isle(ce: Vector3, rx: float, rz: float, deep: float, hanging: int, long: float, lawn := "grass") -> void:
	var shore := func(a: float) -> float: return 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 5.0 + 2.0)
	h_sheet(30, 9, func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var i := roundi(u * 30.0)
		var k: float = shore.call(a)
		var lo := 1.0 - w                                   # 0 the rim .. 1 the keel
		var q := pow(maxf(1.0 - lo, 0.0), 0.72) * (1.0 + 0.05 * sin(lo * 20.0))
		var chip := 0.86 + 0.30 * VoxelVolume.hash3(posmod(i, 30), int(w * 9.0), sd + 3) if w < 0.95 else 1.0
		return ce + Vector3(cos(a) * rx * k * q * chip, -deep * lo * (0.9 + 0.2 * VoxelVolume.hash3(posmod(i, 30), int(w * 9.0), 8)), sin(a) * rz * k * q * chip),
		h_banded(PackedStringArray(["stone", "lichen", "stone", "dark", "stone"]), 0.9, 1.7, 0.5), -1.0)
	for j in 3:
		for i in 30:
			var a0 := TAU * float(i) / 30.0
			var a1 := TAU * float(posmod(i + 1, 30)) / 30.0
			var d0 := float(j) / 3.0
			var d1 := float(j + 1) / 3.0
			var k0: float = shore.call(a0)
			var k1: float = shore.call(a1)
			var y0 := 0.35 * (1.0 - d0 * d0)
			var y1 := 0.35 * (1.0 - d1 * d1)
			var cc := col(lawn, r(), rr(0.95, 1.1))
			quad(ce + Vector3(cos(a0) * rx * k0 * d0, y0, sin(a0) * rz * k0 * d0), ce + Vector3(cos(a1) * rx * k1 * d0, y0, sin(a1) * rz * k1 * d0),
				ce + Vector3(cos(a1) * rx * k1 * d1 * 1.03, y1, sin(a1) * rz * k1 * d1 * 1.03), ce + Vector3(cos(a0) * rx * k0 * d1 * 1.03, y1, sin(a0) * rz * k0 * d1 * 1.03), Vector3.UP, cc)
	for i in 60:                                           # turf hanging over the rim
		var a2 := r() * TAU
		var k2: float = shore.call(a2)
		var o := ce + Vector3(cos(a2) * rx * k2 * 1.02, 0.02, sin(a2) * rz * k2 * 1.02)
		leaf(o, Vector3(cos(a2) * 0.6, -1.0, sin(a2) * 0.6), rr(0.35, 0.9), 0.32, Vector3(cos(a2), 0.5, sin(a2)), col(lawn, r(), 1.0), col("moss", r(), 0.8), 0.4)
	for i in hanging:
		var a3 := TAU * (float(i) + rr(-0.3, 0.3)) / float(hanging)
		var d := rr(0.25, 0.9)
		var o2 := ce + Vector3(cos(a3) * rx * d, -deep * (1.0 - pow(d, 1.35)) * 0.86, sin(a3) * rz * d)
		var l := long * rr(0.5, 1.2)
		var e := o2 + Vector3(rr(-0.5, 0.5), -l, rr(-0.5, 0.5))
		limb(PackedVector3Array([o2 + Vector3(0, 0.3, 0), o2.lerp(e, 0.35) + Vector3(rr(-0.25, 0.25), 0, rr(-0.25, 0.25)), o2.lerp(e, 0.7) + Vector3(rr(-0.2, 0.2), 0, rr(-0.2, 0.2)), e]), PackedFloat32Array([0.10, 0.06, 0.035, 0.012]), "bark", 4, 0.3)
		gem(e - Vector3(0, 0.08, 0), 0.045, 0.10, "ice", true)


## The pool that rains: drops let go of the water and climb to a rock that hangs there; a tin cup waits, upside down.
func _rain_from_below() -> void:
	const CZ := -4.6
	var wy := h_basin(0, CZ, 3.1, 3.0, "stone", 0.7, 0.16, 1.0, 0.03)
	for i in 24:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / 24.0
		var k := rr(0.22, 0.46)
		if absf(angle_difference(a, PI * 0.5)) < 0.3:
			k *= 0.5
		_stone(on(cos(a) * 3.4, CZ + sin(a) * 3.3, k * 0.25), Vector3(k * 1.25, k * 0.8, k), 0.6, false, "lichen" if posmod(i, 3) == 0 else "stone")
	for s: float in [-1.0, 1.0]:
		_solid(Vector3(1.9 * s, wy + 0.1, CZ), Vector3(2.0, 0.7, 5.2))
	var rock := Vector3(0.3, wy + 11.6, CZ - 0.2)
	h_isle(rock, 3.5, 3.1, 4.2, 15, 2.2)
	_tree(rock + Vector3(-0.7, 0.2, 0.2), "krummholz", 0.75)
	for i in 6:
		_stone(rock + _ring_pt(1.1 * float(i), 2.3) + Vector3(0, 0.25, 0), Vector3(0.35, 0.3, 0.3), 0.6, false)
	for i in 19:                                           # nineteen columns of it, slow at the foot, drawn out as they climb
		var a2 := 2.4 * float(i)
		var d := 0.62 * sqrt(float(i) + 0.4)
		var x := cos(a2) * d
		var z := CZ + sin(a2) * d
		var y := wy + 0.10 + 0.4 * VoxelVolume.hash3(i, 1, 1)
		var step := 0.20
		var roof := rock.y - 4.2 * (1.0 - pow(minf(d / 3.4, 1.0), 1.35)) - 0.3
		while y < roof:
			var t := (y - wy) / 9.0
			gem(Vector3(lerpf(x, x * 0.8 + 0.06, t), y, z), lerpf(0.062, 0.032, t), lerpf(0.075, 0.22, t), "snow" if posmod(i, 4) == 0 else "ice", true)
			step = lerpf(0.30, 0.95, t)
			y += step * rr(0.8, 1.2)
		for ring in 2:                                       # rings that close where a drop has gone
			var rad := (0.16 + 0.17 * float(ring)) * rr(0.8, 1.2)
			for k2 in 12:
				var b0 := TAU * float(k2) / 12.0
				var b1 := TAU * float(k2 + 1) / 12.0
				var o := Vector3(x, wy + 0.012, z)
				quad(o + _ring_pt(b0, rad), o + _ring_pt(b1, rad), o + _ring_pt(b1, rad + 0.022), o + _ring_pt(b0, rad + 0.022), Vector3.UP, col("ice", 0.5, 1.2))
	var p := on(2.35, -0.9)                                 # her cup
	limb(PackedVector3Array([p - Vector3(0, 0.2, 0), p + Vector3(0.07, 1.6, 0.02), p + Vector3(0.02, 3.1, 0), p + Vector3(0.05, 4.3, 0)]), PackedFloat32Array([0.055, 0.048, 0.04, 0.03]), "dead", 6, 0.1)
	lathe(p + Vector3(0.05, 4.18, 0), PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.175, 0.03), Vector2(0.14, 0.32), Vector2(0.0, 0.33)]), PALE, 12, STONE, false, 1.1, true)
	for k3 in 6:
		var h0 := -1.0 + 2.0 * float(k3) / 6.0
		var h1 := -1.0 + 2.0 * float(k3 + 1) / 6.0
		var e := p + Vector3(0.05, 4.35, 0)
		limb(PackedVector3Array([e + Vector3(0.15 + 0.13 * sqrt(1.0 - h0 * h0), 0.1 * h0, 0), e + Vector3(0.15 + 0.13 * sqrt(1.0 - h1 * h1), 0.1 * h1, 0)]), PackedFloat32Array([0.018, 0.018]), PALE, 4)
	_solid(p + Vector3(0, 1.5, 0), Vector3(0.2, 3.0, 0.2))
	h_blades(0, CZ, 6.0, 5.6, 260, "grass", 0.32, 0.04, func(x2: float, z2: float) -> bool: return Vector2(x2, z2 - CZ).length() > 4.1 and absf(x2) > 0.7)


## Stones no bigger than a tray, up and round to an isle with an apple tree; the third is missing, and the plank is new.
func _staircase_house() -> void:
	var base := gy(0, -9.0)
	var isle := Vector3(1.0, base + 20.0, -13.6)
	h_isle(isle, 7.4, 6.6, 6.6, 20, 3.4)
	_solid(isle - Vector3(0, 0.8, 0), Vector3(11.5, 1.9, 10.0))
	var steps := PackedVector3Array()
	for i in 15:                                           # fourteen stones and the place of the third
		var t := float(i) / 14.0
		var a := lerpf(0.35, 4.35, t)                         # round to the left and in to the rim
		var rad := lerpf(8.2, 8.6, t)
		steps.append(Vector3(1.0 + cos(a) * rad + (1.0 - t) * -5.9, base + 0.5 + 19.3 * pow(t, 0.93), -9.8 + sin(a) * rad * 0.8 + (1.0 - t) * 4.2))
	for i in 15:
		var o := steps[i]
		if i == 2:
			continue
		var d := (steps[mini(i + 1, 14)] - steps[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		var yaw := atan2(-d.z, d.x)
		_put(o, yaw, func() -> void:
			mass(Vector3(0, -0.16, 0), Vector3(0.95, 0.34, 0.74), "stone", 0.28, 1.0, 0.0, 1.0, STONE)
			_block(Vector3(0, 0.05, 0), Vector3(1.7, 0.22, 1.25), 0.0, "lichen", 0.25)
			mass(Vector3(0.1, -0.52, 0), Vector3(0.42, 0.36, 0.34), "dark", 0.4, 1.1, 0.0, 1.0, STONE)
			for k in 3:
				var q := Vector3(rr(-0.6, 0.6), -0.3, rr(-0.4, 0.4))
				limb(PackedVector3Array([q, q + Vector3(rr(-0.1, 0.1), -rr(0.4, 1.0), 0)]), PackedFloat32Array([0.022, 0.006]), "bark", 3))
		_solid(o + Vector3(0, -0.1, 0), Vector3(1.6, 0.4, 1.2), yaw)
	var up := (steps[3] - steps[1]).normalized()
	h_beam(steps[1] + Vector3(0, 0.22, 0) - up * 0.25, steps[3] + Vector3(0, 0.22, 0) + up * 0.35, 0.10, "cream", 1.25)
	var across := up.cross(Vector3.UP).normalized() * 0.13
	for s: float in [-1.5, -0.5, 0.5, 1.5]:
		h_beam(steps[1] + Vector3(0, 0.22, 0) - up * 0.25 + across * s, steps[3] + Vector3(0, 0.22, 0) + up * 0.35 + across * s, 0.125, "cream", 1.25)
	# the garden: apple tree, a small house, washing, bean rows, a fence, the goat
	_tree(isle + Vector3(-2.6, 0.25, 1.4), "apple_wild", 1.05)
	for i in 16:
		gem(isle + Vector3(-2.6 + rr(-2.0, 2.0), 0.36, 1.4 + rr(-1.6, 2.0)), 0.075, 0.08, "apple", false)
	_put(isle + Vector3(2.4, 0.2, -0.4), -0.25, func() -> void:
		box(Vector3(0, 1.1, 0), Vector3(3.4, 2.2, 2.6), "plaster", 0.0, 0.0, 0.0, 1.05, STONE)
		for x: float in [-1.7, 0.0, 1.7]:
			h_beam(Vector3(x, 0, 1.32), Vector3(x, 2.2, 1.32), 0.14, "plank")
		h_poly(h_plane(Vector3(-0.8, 0.95, 1.33)), PackedVector2Array([Vector2(-0.4, -0.95), Vector2(0.4, -0.95), Vector2(0.4, 0.7), Vector2(0, 0.95), Vector2(-0.4, 0.7)]), "teal", 1.1, false, false, WOOD)
		h_poly(h_plane(Vector3(0.85, 1.25, 1.33)), PackedVector2Array([Vector2(-0.32, -0.3), Vector2(0.32, -0.3), Vector2(0.32, 0.3), Vector2(-0.32, 0.3)]), "flame", 0.9, true)
		h_beam(Vector3(0.85, 0.95, 1.35), Vector3(0.85, 1.55, 1.35), 0.05, "plank")
		for s: float in [-1.0, 1.0]:
			h_shingles(Vector3(-2.0, 1.95, 1.7 * s), Vector3(2.0, 1.95, 1.7 * s), Vector3(1.9, 3.7, 0), Vector3(-1.9, 3.7, 0), 6, 0.4, "thatch", 1.0, 0.12)
			tri(Vector3(1.7 * s, 2.15, -1.3), Vector3(1.7 * s, 2.15, 1.3), Vector3(1.7 * s, 3.6, 0), Vector3(s, 0, 0), col("plaster", 0.3), col("plaster", 0.3), col("plaster", 0.6), Vector3.ZERO, STONE, Vector2.ZERO)
		box(Vector3(1.1, 3.6, -0.4), Vector3(0.55, 1.5, 0.55), "stone", 0.0, 0.0, 0.0, 1.0, STONE))
	for i in 15:                                           # a fence along the rim he sees
		var a3 := lerpf(0.05, 2.35, float(i) / 14.0)
		var q2 := isle + Vector3(cos(a3) * 6.7, 0.1, sin(a3) * 5.9)
		h_beam(q2, q2 + Vector3(rr(-0.05, 0.05), 0.85, 0), 0.10, "dead")
		if i < 14:
			var a4 := lerpf(0.05, 2.35, float(i + 1) / 14.0)
			h_beam(q2 + Vector3(0, 0.6, 0), isle + Vector3(cos(a4) * 6.7, 0.7, sin(a4) * 5.9), 0.07, "dead")
	_put(isle + Vector3(-5.4, 0.12, 4.2), -0.65, _h_goat)
	patch(0, 0, 3.0, 2.6, "grass", 0.03, 3, 22, 0.2, 1.1)
	for i in 5:
		_stone(on([-2.4, 2.6, -3.1, 3.4, 2.0][i], [-1.6, -1.9, 0.6, 0.4, 1.8][i], 0.12), Vector3(0.42, 0.34, 0.38) * rr(0.7, 1.3), 0.7, false)
	h_blades(0, -2.0, 6.0, 4.5, 240, "grass", 0.34, 0.04, func(x5: float, z5: float) -> bool: return Vector2(x5, z5).length() > 2.6, 1.0)


## A white goat that leans out to see who it is: looks along +z.
func _h_goat() -> void:
	limb(PackedVector3Array([Vector3(0, 0.78, -0.55), Vector3(0, 0.80, -0.1), Vector3(0, 0.76, 0.40)]), PackedFloat32Array([0.20, 0.27, 0.22]), "featherwhite", 8, 0.1)
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.45, 0.32]:
			limb(PackedVector3Array([Vector3(x, 0.68, z), Vector3(x * 1.1, 0.34, z + 0.03), Vector3(x * 1.1, 0.0, z)]), PackedFloat32Array([0.09, 0.05, 0.045]), "featherwhite", 5)
	limb(PackedVector3Array([Vector3(0, 0.86, 0.42), Vector3(0, 1.06, 0.66), Vector3(0, 1.08, 0.80)]), PackedFloat32Array([0.15, 0.10, 0.09]), "featherwhite", 6)
	limb(PackedVector3Array([Vector3(0, 1.17, 0.74), Vector3(0, 1.10, 0.92), Vector3(0, 0.98, 1.10)]), PackedFloat32Array([0.10, 0.105, 0.05]), "featherwhite", 6)
	limb(PackedVector3Array([Vector3(0, 0.98, 1.0), Vector3(0, 0.76, 1.02)]), PackedFloat32Array([0.05, 0.008]), "cream", 5)
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([Vector3(0.05 * s, 1.24, 0.78), Vector3(0.10 * s, 1.44, 0.66), Vector3(0.17 * s, 1.50, 0.46)]), PackedFloat32Array([0.035, 0.026, 0.008]), "ochre", 5)
		leaf(Vector3(0.08 * s, 1.17, 0.78), Vector3(s, -0.2, -0.1), 0.2, 0.09, Vector3.UP, col("cream", 0.4), col("rose", 0.4), 0.0)
		gem(Vector3(0.095 * s, 1.13, 0.90), 0.018, 0.018, "char", false)
	limb(PackedVector3Array([Vector3(0, 0.88, -0.6), Vector3(0, 1.08, -0.72)]), PackedFloat32Array([0.05, 0.02]), "featherwhite", 4)


## Nine poles in a row on the bare grass, each worn by a halter; the turf before them cropped in half rounds.
func _horse_poles() -> void:
	for i in 9:
		var x := (float(i) - 4.0) * 2.9
		var z := -3.4
		var o := on(x, z)
		var h := rr(2.05, 2.25)
		var lean_v := Vector3(rr(-0.09, 0.09), 0, rr(-0.06, 0.06))
		var top := o + Vector3(0, h, 0) + lean_v
		var groove := 1.28 / h
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for q: Vector2 in [Vector2(-0.1, 0.17), Vector2(0.25, 0.145), Vector2(groove - 0.055, 0.145), Vector2(groove - 0.015, 0.085), Vector2(groove + 0.015, 0.085), Vector2(groove + 0.055, 0.14), Vector2(0.86, 0.135), Vector2(0.88, 0.09), Vector2(0.92, 0.16), Vector2(0.97, 0.15), Vector2(1.0, 0.03)]:
			pts.append(o.lerp(top, q.x))
			rs.append(q.y)
		limb(pts, rs, "dead", 8, 0.16)
		for k in 3:                                        # splits down the weather side
			var a0 := rr(0.3, 2.8)
			var y0 := rr(0.15, 0.5)
			var b0 := o.lerp(top, y0) + _ring_pt(a0, 0.135)
			var cc := col("char", 0.3, 0.8)
			tri(b0 - _ring_pt(a0 + PI * 0.5, 0.012), b0 + _ring_pt(a0 + PI * 0.5, 0.012), b0 + Vector3(0, rr(0.3, 0.6), 0), _ring_pt(a0, 1.0), cc, cc, cc, Vector3.ZERO, WOOD, Vector2.ZERO)
		for k in 9:                                        # horsehair in the splinters
			var a := rr(0.0, PI)
			var q2 := o.lerp(top, rr(groove - 0.03, groove + 0.10)) + _ring_pt(a, 0.12)
			leaf(q2, Vector3(cos(a) + 0.7, rr(-0.7, 0.1), sin(a)), rr(0.25, 0.55), 0.018, Vector3(0, 0.4, 1), col("hair" if posmod(i, 3) != 1 else "cream", r(), 0.9), col("hair" if posmod(i, 3) != 1 else "cream", r(), 1.2), 1.3)
		if posmod(i, 3) == 0:                                # an end of halter
			limb(PackedVector3Array([o.lerp(top, groove) + Vector3(0.10, 0, 0.05), o.lerp(top, groove) + Vector3(0.17, -0.25, 0.10), o.lerp(top, groove) + Vector3(0.14, rr(-0.75, -0.5), 0.10)]), PackedFloat32Array([0.022, 0.02, 0.026]), "rope", 4)
		_solid(o + Vector3(0, h * 0.5, 0), Vector3(0.3, h, 0.3))
		for ring in 3:                                       # the cropped half round, on his side of the pole
			for s in 12:
				var b1 := PI * float(s) / 12.0
				var b2 := PI * float(s + 1) / 12.0
				var d0 := 1.38 * float(ring) / 3.0
				var d1 := 1.38 * float(ring + 1) / 3.0
				quad(on(x + cos(b1) * d0, z + sin(b1) * d0 * 1.25, 0.035), on(x + cos(b2) * d0, z + sin(b2) * d0 * 1.25, 0.035), on(x + cos(b2) * d1, z + sin(b2) * d1 * 1.25, 0.03), on(x + cos(b1) * d1, z + sin(b1) * d1 * 1.25, 0.03), Vector3.UP,
					col("earth" if ring == 0 and s > 3 and s < 8 else "grass", r(), 0.82))
	var t := on(2.9, -3.4) + Vector3(0, 1.80, 0)            # the scarf, on the sixth
	limb(PackedVector3Array([t + Vector3(-0.17, 0.02, 0.05), t + Vector3(0.0, 0.0, 0.19), t + Vector3(0.18, 0.03, 0.04)]), PackedFloat32Array([0.05, 0.065, 0.05]), "skyblue", 6)
	mass(t + Vector3(0.16, 0.0, 0.10), Vector3(0.085, 0.085, 0.085), "skyblue", 0.2, 1.2, 0.0, 1.0, STONE)
	cloth(t + Vector3(0.18, 0.06, 0.10), t + Vector3(1.75, 0.10, 0.30), t + Vector3(1.70, -0.26, 0.42), t + Vector3(0.20, -0.08, 0.12), "skyblue", 0.26, 12, 0.9, 1.35)
	cloth(t + Vector3(0.18, 0.0, 0.08), t + Vector3(0.95, -0.32, 0.36), t + Vector3(0.85, -0.78, 0.40), t + Vector3(0.18, -0.12, 0.10), "turquoise", 0.12, 7, 0.9, 1.1)
	var keep := func(x3: float, z3: float) -> bool:
		if absf(x3) < 0.9 and z3 > -1.0:
			return false
		var near := x3 - roundf(x3 / 2.9) * 2.9
		return absf(x3) > 13.1 or not (z3 > -3.5 and Vector2(near, (z3 + 3.4) / 1.25).length() < 1.42)
	h_blades(0, -4.0, 16.0, 6.5, 4200, "lichen", 0.62, 0.045, keep, 1.0)
	h_blades(0, -4.4, 16.0, 6.5, 900, PALE, 0.85, 0.022, keep, 1.0)


## A drum as wide as a cart on the one rise there is, a sun and its horses on the skin, left out for the hail.
func _sky_drum() -> void:
	var c := Vector3(0, gy(0, -4.2), -4.2)
	h_sheet(34, 4, func(u: float, w: float) -> Vector3:     # the rise
		var a := TAU * u
		var d := 1.0 - w
		var px := cos(a) * 9.5 * d * (1.0 + 0.06 * sin(a * 3.0))
		var pz := sin(a) * (3.9 if sin(a) > 0.0 else 7.5) * d * (1.0 + 0.05 * sin(a * 4.0))
		var y := 0.95 * (1.0 - smoothstep(0.25, 1.0, d))
		return Vector3(px, gy(px, c.z + pz) + y - 0.02, c.z + pz), h_plain("drygrass", 0.88), -1.0)
	c.y += 0.95
	_solid(c - Vector3(0, 0.4, 0), Vector3(6.5, 0.8, 4.0))
	h_blades(0, -4.2, 10.0, 6.5, 700, "drygrass", 0.5, 0.04, func(x: float, z: float) -> bool: return Vector2(x, z + 4.2).length() > 3.6 and (absf(x) > 1.2 or z < -6.0))
	# the drum stands tilted, so that the sky can see it and so can he
	var b := Basis(Vector3.RIGHT, 0.88)                      # y of the drum leans to him
	var o := c + Vector3(0, 1.75, 0)
	var shell := func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var rad := 1.27 + 0.10 * sin(PI * w)
		return o + b * Vector3(cos(a) * rad, lerpf(-0.45, 0.45, w), sin(a) * rad)
	h_sheet(28, 3, shell, func(mid: Vector3, _nm: Vector3, h: float) -> Color:
		var q := b.inverse() * (mid - o)
		return col("red" if absf(q.y) < 0.14 else "plank", h, 1.05), -1.0, WOOD)
	for e: float in [-1.0, 1.0]:                             # the skins, laced over the edge
		var t := Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5 * e), o + b * Vector3(0, 0.46 * e, 0))
		h_poly(t, h_disc(1.30, 1.30, 28), "cream", 0.95)
		for i in 28:
			var a0 := TAU * float(i) / 28.0
			var a1 := TAU * float(i + 1) / 28.0
			quad(o + b * Vector3(cos(a0) * 1.30, 0.46 * e, sin(a0) * 1.30), o + b * Vector3(cos(a1) * 1.30, 0.46 * e, sin(a1) * 1.30), o + b * Vector3(cos(a1) * 1.33, 0.30 * e, sin(a1) * 1.33), o + b * Vector3(cos(a0) * 1.33, 0.30 * e, sin(a0) * 1.33), b * _ring_pt(a0, 1.0), col("clay", r(), 1.2))
	for i in 28:                                           # the lacing
		var a2 := TAU * float(i) / 28.0
		var a3 := TAU * (float(i) + 0.5) / 28.0
		limb(PackedVector3Array([o + b * Vector3(cos(a2) * 1.35, 0.31, sin(a2) * 1.35), o + b * Vector3(cos(a3) * 1.40, 0.0, sin(a3) * 1.40), o + b * Vector3(cos(a2) * 1.35, -0.31, sin(a2) * 1.35)]), PackedFloat32Array([0.014, 0.014, 0.014]), "rope", 3)
	var face := Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), o + b * Vector3(0, 0.475, 0))      # x right, y up the skin
	h_poly(face, h_disc(0.36, 0.36, 18), "red", 1.0)
	for i in 16:
		var a4 := TAU * float(i) / 16.0
		h_poly(face, PackedVector2Array([Vector2(cos(a4 - 0.10), sin(a4 - 0.10)) * 0.42, Vector2(cos(a4), sin(a4)) * (0.70 if posmod(i, 2) == 0 else 0.58), Vector2(cos(a4 + 0.10), sin(a4 + 0.10)) * 0.42]), "red" if posmod(i, 2) == 0 else "ochre", 1.0)
	h_stroke(face, Vector2(-0.16, 0.06), Vector2(-0.06, 0.06), 0.035, "cream")
	h_stroke(face, Vector2(0.06, 0.06), Vector2(0.16, 0.06), 0.035, "cream")
	h_stroke(face, Vector2(-0.10, -0.12), Vector2(0.10, -0.12), 0.03, "cream")
	for i in 8:                                            # horses running round the sun, some faded
		var a5 := TAU * float(i) / 8.0
		var th := face * Transform3D(Basis(Vector3.BACK, a5 - PI * 0.5), Vector3(cos(a5) * 0.95, sin(a5) * 0.95, 0.004))
		_h_horse(th, 0.24, ["char", "blood", "char", "ochre", "blood", "char", "clay", "blood"][i], 1.0)
	for i in 34:                                           # dents of the hail
		var a6 := r() * TAU
		var d6 := 1.2 * sqrt(r())
		var td := face
		td.origin += b.y * 0.008
		h_poly(td, h_disc(0.035, 0.028, 6, cos(a6) * d6, sin(a6) * d6), "clay", 0.75)
		h_poly(td, h_disc(0.030, 0.010, 5, cos(a6) * d6, sin(a6) * d6 - 0.024), "chalk", 1.1)
	# four carved legs: horses' necks that bear it
	for i in 4:
		var sx := -1.0 if posmod(i, 2) == 0 else 1.0
		var front := i < 2
		var foot := c + Vector3(1.28 * sx, -0.12, 0.62 if front else -0.78)
		var hold := o + b * Vector3(1.12 * sx, -0.30, 0.72 if front else -0.72)
		limb(PackedVector3Array([foot, foot.lerp(hold, 0.4) + Vector3(0.20 * sx, 0, 0), hold]), PackedFloat32Array([0.15, 0.13, 0.12]), "wood", 7, 0.1)
		mass(foot + Vector3(0, 0.14, 0), Vector3(0.23, 0.17, 0.25), "plank", 0.15, 0.9, 0.0, 1.0, STONE)
		if front:
			var hd := foot.lerp(hold, 0.62) + Vector3(0.24 * sx, 0.10, 0.10)
			limb(PackedVector3Array([hd + Vector3(-0.08 * sx, 0.10, -0.05), hd + Vector3(0.10 * sx, 0.12, 0.08), hd + Vector3(0.26 * sx, -0.10, 0.18)]), PackedFloat32Array([0.10, 0.10, 0.055]), "wood", 6, 0.1)
			for e2: float in [-0.04, 0.05]:
				gem(hd + Vector3(0.02 * sx + e2, 0.25, 0.04), 0.03, 0.08, "wood", false)
	h_beam(c + Vector3(-1.3, 0.35, -0.78), c + Vector3(1.3, 0.35, -0.78), 0.12, "wood", 0.8)
	_solid(o, Vector3(2.7, 2.2, 1.9))
	for i in 9:                                            # ribbons from the rim, all one way in the wind
		var a7 := TAU * float(i) / 9.0 + 0.3
		var p := o + b * Vector3(cos(a7) * 1.40, 0.1, sin(a7) * 1.40)
		var l := rr(0.8, 1.5)
		var role: String = ["skyblue", "yolk", "poppy", "white", "turquoise"][posmod(i, 5)]
		cloth(p, p + Vector3(0, 0.13, 0), p + Vector3(l, -0.30 + rr(-0.2, 0.2), rr(-0.2, 0.3)), p + Vector3(l, -0.44, 0.1), role, 0.14, 2, 1.0, 1.15)
	for i in 30:                                           # hail that has not gone yet
		var q3 := Vector3(rr(-4.5, 4.5), 0, rr(-1.6, 2.4))
		gem(on(q3.x, q3.z, 0.03), 0.035, 0.035, "snow", false)


## A horse at the run, painted flat, `s` metres long, nose to +x.
func _h_horse(t: Transform3D, s: float, role: String, tone: float) -> void:
	var k := s
	h_poly(t, PackedVector2Array([Vector2(-0.95, 0.10), Vector2(-0.55, -0.22), Vector2(0.45, -0.20), Vector2(0.75, 0.12), Vector2(0.45, 0.32), Vector2(-0.70, 0.34)]) * Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO), role, tone)
	h_stroke(t, Vector2(0.50, 0.12) * k, Vector2(1.02, 0.72) * k, 0.26 * k, role, tone)
	h_stroke(t, Vector2(0.95, 0.70) * k, Vector2(1.36, 0.46) * k, 0.20 * k, role, tone)
	h_stroke(t, Vector2(-0.80, 0.20) * k, Vector2(-1.40, 0.36) * k, 0.12 * k, role, tone)
	for q: Array in [[Vector2(0.55, -0.05), Vector2(1.10, -0.50)], [Vector2(0.40, -0.10), Vector2(0.72, -0.72)], [Vector2(-0.70, 0.0), Vector2(-1.18, -0.55)], [Vector2(-0.55, -0.05), Vector2(-0.80, -0.75)]]:
		h_stroke(t, (q[0] as Vector2) * k, (q[1] as Vector2) * k, 0.12 * k, role, tone)


## A black log house half under the snow, one red window; a hole in the ice, and bare feet that went one way.
func _sauna_for_the_dead() -> void:
	patch(0, -2.4, 11.0, 9.0, "snow", 0.05, 6, 36, 0.10, 0.9)
	var c := Vector3(1.6, maxf(gy(1.6, -5.6), gy(1.6, -3.6)) + 0.02, -5.6)
	const W := 2.3
	const D := 1.9
	for k in 8:                                            # logs, crossed at the corners
		var y := 0.18 + 0.27 * float(k)
		for s: float in [-1.0, 1.0]:
			var role := "char" if posmod(k + int(s), 3) != 0 else "tar"
			for part: Vector2 in ([Vector2(-W - 0.35, -1.45), Vector2(-0.55, W + 0.35)] if s > 0.0 and k < 6 else [Vector2(-W - 0.35, W + 0.35)]):
				limb(PackedVector3Array([c + Vector3(part.x, y, D * s), c + Vector3(part.y, y, D * s)]), PackedFloat32Array([0.17, 0.16]), role, 7, 0.12)
			limb(PackedVector3Array([c + Vector3(W * s, y + 0.13, -D - 0.35), c + Vector3(W * s, y + 0.13, D + 0.35)]), PackedFloat32Array([0.16, 0.17]), role, 7, 0.12)
		for sx: float in [-1.0, 1.0]:                        # sawn ends, paler
			h_poly(h_plane(c + Vector3(W * sx, y + 0.13, D + 0.36)), h_disc(0.13, 0.13, 7), "wood", 0.8, false, false, WOOD)
	for s2: float in [-1.0, 1.0]:                          # gables
		for k2 in 5:
			var y2 := 2.32 + 0.25 * float(k2)
			var half := D * (1.0 - float(k2) / 5.2)
			limb(PackedVector3Array([c + Vector3(W * s2, y2, -half), c + Vector3(W * s2, y2, half)]), PackedFloat32Array([0.15, 0.15]), "char", 6, 0.1)
	box(c + Vector3(0, 1.15, 0), Vector3(2.0 * W, 2.3, 2.0 * D), "cinder", 0.0, 0.0, 0.0, 0.8)      # no daylight between the logs
	# the door, low, ajar, red behind it
	h_poly(h_plane(c + Vector3(-1.0, 0.85, D - 0.10)), PackedVector2Array([Vector2(-0.42, -0.85), Vector2(0.42, -0.85), Vector2(0.42, 0.75), Vector2(-0.42, 0.75)]), "blood", 1.0)
	h_poly(h_plane(c + Vector3(-0.72, 0.85, D - 0.08)), PackedVector2Array([Vector2(-0.10, -0.85), Vector2(0.12, -0.85), Vector2(0.12, 0.72), Vector2(-0.10, 0.72)]), "ember", 1.0, true)
	for k3 in 4:
		box(c + Vector3(-1.38 + 0.165 * float(k3), 0.84, D + 0.10 + 0.05 * float(k3)), Vector3(0.18, 1.55, 0.07), "plank", -0.3, 0.0, 0.0, rr(0.8, 1.0))
	h_beam(c + Vector3(-1.55, 1.68, D + 0.05), c + Vector3(-0.45, 1.68, D + 0.05), 0.20, "tar", 1.3)
	# the window, no bigger than a book, and what it throws on the snow
	h_poly(h_plane(c + Vector3(0.95, 1.18, D + 0.18)), PackedVector2Array([Vector2(-0.24, -0.20), Vector2(0.24, -0.20), Vector2(0.24, 0.20), Vector2(-0.24, 0.20)]), "ember", 1.15, true)
	for q: Array in [[Vector3(0.66, 0.93, 0), Vector3(1.24, 0.93, 0)], [Vector3(0.66, 1.43, 0), Vector3(1.24, 1.43, 0)], [Vector3(0.68, 0.93, 0), Vector3(0.68, 1.43, 0)], [Vector3(1.22, 0.93, 0), Vector3(1.22, 1.43, 0)], [Vector3(0.95, 0.95, -0.02), Vector3(0.95, 1.4, -0.02)]]:
		h_beam(c + (q[0] as Vector3) + Vector3(0, 0, D + 0.19), c + (q[1] as Vector3) + Vector3(0, 0, D + 0.19), 0.09 if (q[0] as Vector3).z == 0.0 else 0.035, "tar", 1.2)
	# the roof under its snow
	for s3: float in [-1.0, 1.0]:
		h_sheet(12, 6, func(u: float, w: float) -> Vector3:
			var edge := absf(u - 0.5) * 2.0
			var y := lerpf(2.18, 3.75, w) + 0.42 * (1.0 - pow(edge, 6.0)) * (0.85 + 0.35 * h_noise(Vector3(u * 5.0, w * 2.0, s3 * 3.0))) * (0.55 if w < 0.05 else 1.0)
			return c + Vector3(lerpf(-W - 0.62, W + 0.62, u), y - (0.45 if w < 0.05 else 0.0), (D + 0.72 - (0.05 if w < 0.05 else 0.0)) * (1.0 - w) * s3), h_plain("snow", 0.97), s3)
		h_poly(Transform3D(Basis(Vector3.UP, PI * 0.5 * s3), c + Vector3((W + 0.6) * s3, 0, 0)), PackedVector2Array([Vector2(-D - 0.72, 2.15), Vector2(D + 0.72, 2.15), Vector2(D + 0.5, 2.45), Vector2(0, 4.05), Vector2(-D - 0.5, 2.45)]), "snow", 0.8)
		h_beam(c + Vector3(-W - 0.55, 2.12, (D + 0.62) * s3), c + Vector3(W + 0.55, 2.12, (D + 0.62) * s3), 0.12, "tar", 1.2)
	for i in 17:                                           # icicles, dripping where the heat gets out
		var o := c + Vector3(-W - 0.4 + 0.33 * float(i), 2.06, D + 0.66)
		var l := rr(0.15, 0.5)
		limb(PackedVector3Array([o, o - Vector3(0, l, 0)]), PackedFloat32Array([0.035, 0.004]), "ice", 4)
	for q2: Array in [[Vector3(3.0, 0.1, 0.6), Vector3(1.4, 1.25, 2.4)], [Vector3(-3.1, 0.0, -0.8), Vector3(1.2, 1.0, 2.2)], [Vector3(1.5, 0.0, 2.45), Vector3(1.4, 0.55, 0.8)], [Vector3(0.0, 0.2, -3.0), Vector3(3.6, 1.5, 1.6)]]:      # drifts
		mass(c + (q2[0] as Vector3), q2[1], "snow", 0.14, 0.96, 0.0, 1.0, STONE, -0.2)
	limb(PackedVector3Array([c + Vector3(0.9, 3.5, -0.4), c + Vector3(0.9, 4.75, -0.4)]), PackedFloat32Array([0.24, 0.22]), "ash", 7, 0.15)
	for i in 9:                                            # steam: off the eaves, and up from the vent
		var t := float(i) / 8.0
		mass(c + Vector3(0.95 + 0.9 * t + 0.35 * sin(t * 7.0), 5.0 + 3.6 * t, -0.4 - 0.3 * t), Vector3(0.24, 0.26, 0.24) * lerpf(0.9, 2.6, t) * (1.0 if i < 8 else 0.6), "snow", 0.35, 1.2, 0.3, 1.0, STONE)
	for i in 7:
		mass(c + Vector3(-W + 0.75 * float(i), 2.35 + 0.35 * float(posmod(i, 3)), D + 0.95), Vector3(0.24, 0.09, 0.10) * rr(0.7, 1.3), "snow", 0.35, 1.2, 0.3, 1.0, STONE)
	_solid(c + Vector3(0, 1.5, 0), Vector3(2.0 * W + 0.5, 3.0, 2.0 * D + 0.5))
	# towels, folded, and the birch twigs
	box(c + Vector3(0.1, 0.55, D + 0.55), Vector3(1.0, 0.08, 0.38), "plank")
	for k4 in 2:
		box(c + Vector3(-0.1 + 0.42 * float(k4), 0.66, D + 0.55), Vector3(0.36, 0.13, 0.28), "linen", 0.05, 0.0, 0.0, 1.1, STONE)
		box(c + Vector3(-0.1 + 0.42 * float(k4), 0.735, D + 0.55), Vector3(0.37, 0.02, 0.09), "red", 0.05, 0.0, 0.0, 1.0, STONE)
	for k5 in 14:
		leaf(c + Vector3(-0.42, 1.35, D + 0.24), Vector3(rr(-0.45, 0.45), -1.0, rr(0.0, 0.3)), rr(0.4, 0.62), 0.10, Vector3(0, 0.2, 1), col("straw", r(), 0.7), col("leaf", r(), 0.9), 0.2)
	# the ice, the hole, the ladder
	var ix0 := -4.2
	var iz := -2.6
	patch(ix0, iz, 3.6, 3.0, "ice", 0.09, 4, 26, 0.12, 0.95)
	for i in 9:                                            # cracks and scoured places
		var a := r() * TAU
		h_path(PackedVector2Array([Vector2(ix0 + cos(a) * 1.0, iz + sin(a) * 0.8), Vector2(ix0 + cos(a + 0.25) * 2.0, iz + sin(a + 0.25) * 1.6), Vector2(ix0 + cos(a) * 3.0, iz + sin(a) * 2.4)]), 0.06, "snow", 0.105)
	var hole := on(ix0, iz, 0.12)
	h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), hole), PackedVector2Array([Vector2(-0.85, -0.55), Vector2(0.85, -0.60), Vector2(0.90, 0.55), Vector2(-0.80, 0.60)]), "glassblack", 1.0)
	h_water(hole + Vector3(-0.8, 0.015, -0.5), hole + Vector3(0.8, 0.015, -0.5), hole + Vector3(0.8, 0.015, 0.5), hole + Vector3(-0.8, 0.015, 0.5))
	for q3: Array in [[Vector3(-0.95, 0.05, 0), Vector3(0.24, 0.20, 1.4)], [Vector3(0.98, 0.05, 0.1), Vector3(0.24, 0.18, 1.2)], [Vector3(0, 0.05, -0.68), Vector3(1.8, 0.2, 0.24)], [Vector3(-2.0, 0.22, -0.9), Vector3(1.0, 0.45, 0.6)], [Vector3(-1.75, 0.55, -1.0), Vector3(0.7, 0.35, 0.5)], [Vector3(-1.1, 0.18, -1.5), Vector3(0.7, 0.4, 0.5)]]:
		_block(hole + (q3[0] as Vector3), q3[1], rr(-0.2, 0.2), "icedeep" if (q3[1] as Vector3).y > 0.3 else "ice", 0.0)
	h_ladder(hole + Vector3(0.42, -0.10, 0.55), hole + Vector3(0.62, 1.25, 0.95), Vector3(0.50, 0, -0.1), 4, 0.04, "wood")
	for i in 17:                                           # bare feet, from the water to the door
		var t2 := float(i) / 16.0
		var p := Vector2(-3.2, -2.0).lerp(Vector2(0.55, -3.15), t2) + Vector2(0, 0.55 * sin(PI * t2))
		_h_foot(p.x, p.y, 1.35 + 0.35 * t2, 1.0 if posmod(i, 2) == 0 else -1.0)
	_tree(on(-5.0, -8.6), "spruce_snow", 0.95)
	_tree(on(6.8, -8.8), "spruce_snow", 1.1)
	_tree(on(7.6, -3.2), "spruce_snow", 0.6)


## One bare footprint in snow, toes to `yaw` (0: +z).
func _h_foot(x: float, z: float, yaw: float, side: float) -> void:
	var f := Vector2(sin(yaw), cos(yaw))
	var s := Vector2(f.y, -f.x) * side
	var o := Vector2(x, z) + s * 0.13
	for q: Array in [[0.0, 0.10, 0.07], [0.14, 0.08, 0.055], [0.0, 0.0, 0.0]]:
		if float(q[1]) <= 0.0:
			continue
		var ce := o + f * float(q[0])
		h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), on(ce.x, ce.y, 0.085)), h_disc(float(q[1]), float(q[1]), 8), "icedeep", 0.8)
	h_path(PackedVector2Array([o, o + f * 0.14]), 0.13, "icedeep", 0.084, 0.8, 0.1)
	for k in 5:
		var t := o + f * (0.265 - 0.018 * absf(float(k) - 0.5)) + s * (-0.07 + 0.035 * float(k))
		h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), on(t.x, t.y, 0.085)), h_disc(0.022, 0.026, 5), "icedeep", 0.8)


## A black spruce in the snow with a cradle in it, higher than a wolf can jump; the bark below rubbed bright.
func _wolf_mother() -> void:
	const TZ := -3.4
	var f := Vector3(0, gy(0, TZ), TZ)
	patch(0, -2.4, 9.5, 8.6, "snow", 0.06, 6, 36, 0.10, 0.9)
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 13:
		var t := float(i) / 12.0
		pts.append(f + Vector3(0.12 * sin(t * 5.0), 19.0 * t - 0.2, 0.08 * sin(t * 4.0)))
		rs.append(lerpf(0.62, 0.05, pow(t, 0.8)) * (1.35 if i == 0 else 1.0))
	limb(pts, rs, "thorn", 10, 0.18)
	for i in 8:                                            # roots
		var a := TAU * float(i) / 8.0 + 0.2
		limb(PackedVector3Array([f + _ring_pt(a, 0.4) + Vector3(0, 0.5, 0), f + _ring_pt(a, 1.0) + Vector3(0, 0.14, 0), f + _ring_pt(a, 1.6) - Vector3(0, 0.1, 0)]), PackedFloat32Array([0.24, 0.14, 0.04]), "thorn", 5, 0.2)
	limb(PackedVector3Array([f + Vector3(0.02, 0.42, 0.01), f + Vector3(0.03, 0.72, 0.01), f + Vector3(0.04, 1.05, 0.02), f + Vector3(0.05, 1.62, 0.02)]), PackedFloat32Array([0.70, 0.64, 0.61, 0.59]), "wood", 12, 0.04)     # polished
	for i in 22:                                           # fur caught where they passed
		var a2 := r() * TAU
		leaf(f + _ring_pt(a2, 0.60) + Vector3(0, rr(0.55, 1.35), 0), Vector3(cos(a2), rr(-0.6, 0.3), sin(a2)), rr(0.10, 0.2), 0.04, _ring_pt(a2, 1.0), col("fur", r(), 1.0), col(PALE, r(), 1.0), 0.8)
	_solid(f + Vector3(0, 2.0, 0), Vector3(1.1, 4.0, 1.1))
	for tier in 15:                                        # tiers of drooping boughs, snow on their backs
		var t2 := float(tier) / 14.0
		var y := lerpf(4.7, 18.2, pow(t2, 0.92))
		var l := lerpf(4.5, 0.55, pow(t2, 0.85)) * rr(0.92, 1.08)
		var k := 11 - int(t2 * 5.0)
		for j in k:
			var a3 := TAU * (float(j) + 0.5 * float(posmod(tier, 2)) + rr(-0.15, 0.15)) / float(k)
			if tier < 4 and absf(angle_difference(a3, 1.07)) < 0.62 - 0.08 * float(tier):
				continue                                           # where it hangs the tree has opened
			_h_spruce_bough(f + Vector3(0, y, 0), a3, l * rr(0.85, 1.12), lerpf(0.30, 0.12, t2))
	# the bough that holds it, and the cradle on its straps
	var hang := f + Vector3(0.95, 4.35, 1.75)
	limb(PackedVector3Array([f + Vector3(0.1, 3.9, 0.2), f + Vector3(0.55, 4.28, 0.95), hang, f + Vector3(1.35, 4.25, 2.7)]), PackedFloat32Array([0.20, 0.15, 0.11, 0.04]), "thorn", 7, 0.15)
	var cr := hang + Vector3(0, -1.35, 0)
	_put(cr, -0.35, func() -> void:
		h_sheet(12, 7, func(u: float, w: float) -> Vector3:    # a trough of birch bark
			var x := lerpf(-0.85, 0.85, u)
			var a4 := PI * lerpf(1.03, 1.97, w)
			var end := 1.0 - 0.35 * pow(absf(u - 0.5) * 2.0, 4.0)
			return Vector3(x, 0.12 + sin(a4) * 0.46 * end + 0.10 * pow(absf(u - 0.5) * 2.0, 2.0), cos(a4) * 0.40 * end), func(_m: Vector3, nm: Vector3, h: float) -> Color:
			var cc := col("bone" if h > 0.12 else "char", h, 1.18 * lerpf(0.75, 1.1, nm.y * 0.5 + 0.5) if h > 0.12 else 1.2)
			cc.a = 0.95
			return cc, -1.0, WOOD)
		for s: float in [-1.0, 1.0]:
			h_poly(Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(0.84 * s, 0.10, 0)), PackedVector2Array([Vector2(-0.27, 0.12), Vector2(-0.22, -0.18), Vector2(0, -0.27), Vector2(0.22, -0.18), Vector2(0.27, 0.12), Vector2(0, 0.30)]), "bone", 1.05, false, true, WOOD)
			limb(PackedVector3Array([Vector3(-0.85, 0.20, 0.38 * s), Vector3(0, 0.13, 0.41 * s), Vector3(0.85, 0.20, 0.38 * s)]), PackedFloat32Array([0.035, 0.035, 0.035]), "wood", 5)
		for i in 60:                                         # grey fur, spilling over the edge
			var q := Vector3(rr(-0.75, 0.75), rr(0.12, 0.24), rr(-0.36, 0.36))
			leaf(q, Vector3(q.x * 0.4 + rr(-0.4, 0.4), rr(-0.1, 0.8), signf(q.z) * rr(0.3, 1.0)), rr(0.16, 0.30), 0.08, Vector3.UP, col("fur", r(), 1.0), col(PALE, r(), 1.0), 0.4)
		for x2: float in [-0.55, 0.55]:                      # the straps
			limb(PackedVector3Array([Vector3(x2, 0.12, 0.42), Vector3(x2, -0.36, 0.0), Vector3(x2, 0.12, -0.42)]), PackedFloat32Array([0.035, 0.04, 0.035]), "red", 4)
			for s2: float in [-1.0, 1.0]:
				limb(PackedVector3Array([Vector3(x2, 0.12, 0.42 * s2), Vector3(x2 * 0.35, 1.30, 0.03 * s2)]), PackedFloat32Array([0.028, 0.026]), "red", 4))
	for ring in 3:                                         # the tracks: round and round
		var n1 := [30, 38, 26][ring] as int
		for i in n1:
			var a5 := TAU * float(i) / float(n1) + rr(-0.05, 0.05)
			var d := [2.2, 3.1, 4.3][ring] as float + rr(-0.16, 0.16)
			_h_paw(cos(a5) * d, TZ + sin(a5) * d * 0.95, -a5, rr(0.12, 0.16))
	for i in 9:                                            # and one line, going away
		_h_paw(3.6 + 0.62 * float(i) * 0.8, 0.2 + 0.25 * float(i) + 0.1 * float(posmod(i, 2)), 1.1, 0.14)
	for q4: Vector3 in [Vector3(-3.6, 0.7, -6.4), Vector3(4.4, 0.55, -5.8), Vector3(-5.6, 0.45, -1.4)]:
		mass(on(q4.x, q4.z, 0.05), Vector3(q4.y * 2.2, q4.y, q4.y * 1.7), "snow", 0.14, 0.95, 0.0, 1.0, STONE, -0.2)


func _h_spruce_bough(o: Vector3, a: float, l: float, w: float) -> void:
	var u := _ring_pt(a, 1.0)
	var s := Vector3(-u.z, 0, u.x)
	var mid := o + u * l * 0.55 - Vector3(0, l * 0.17, 0)
	var tip := o + u * l - Vector3(0, l * 0.46, 0)
	limb(PackedVector3Array([o, mid, tip]), PackedFloat32Array([w * 0.3, w * 0.2, 0.01]), "thorn", 3)
	for k in 6:                                            # sprays to both sides and below
		var t := 0.25 + 0.15 * float(k)
		var q := o.lerp(mid, t / 0.55) if t < 0.55 else mid.lerp(tip, (t - 0.55) / 0.45)
		for d: float in [-1.0, 1.0]:
			leaf(q, u * 0.8 + s * d * 0.9 - Vector3(0, 0.45, 0), l * 0.34 * (1.15 - t * 0.55), l * 0.15, Vector3.UP * 0.7 + u, col("jungle", r(), 0.17), col("jungle", r(), 0.34), 0.3)
	leaf(mid, u - Vector3(0, 0.62, 0), l * 0.62, l * 0.20, Vector3.UP * 0.7 + u, col("jungle", r(), 0.17), col("jungle", r(), 0.36), 0.3)
	leaf(o.lerp(mid, 0.35) + Vector3(0, 0.10, 0), mid - o, l * 0.56, l * 0.22, Vector3.UP, col("snow", 0.5, 0.95), col("snow", 0.2, 1.0), 0.2)
	leaf(mid + Vector3(0, 0.09, 0), tip - mid, l * 0.42, l * 0.18, Vector3.UP, col("snow", 0.5, 0.95), col("snow", 0.2, 1.0), 0.3)


func _h_paw(x: float, z: float, yaw: float, s: float) -> void:
	var f := Vector2(sin(yaw), cos(yaw))
	var e := Vector2(f.y, -f.x)
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	h_poly(Transform3D(flat, on(x, z, 0.095)), h_disc(s, s * 0.9, 7), "icedeep", 0.62)
	for k in 4:
		var q := Vector2(x, z) + f * s * (1.35 if k == 1 or k == 2 else 1.0) + e * s * (-0.95 + 0.63 * float(k))
		h_poly(Transform3D(flat, on(q.x, q.y, 0.095)), h_disc(s * 0.36, s * 0.45, 5), "icedeep", 0.62)


## A five-bar gate alone in deep hay: the hedge is gone, the footpaths still go through it.
func _hedge_door() -> void:
	const GZ := -2.6
	var g := on(0, GZ)
	for x: float in [-1.75, 1.75]:                         # the posts, silver with age
		var p := on(x, GZ)
		h_beam(p - Vector3(0, 0.3, 0), p + Vector3(0.03 * x, 1.75, 0), 0.27, "dead", 1.05)
		mass(p + Vector3(0.03 * x, 1.78, 0), Vector3(0.18, 0.12, 0.18), "dead", 0.1, 1.1, 0.0, 1.0, STONE)
		_solid(p + Vector3(0, 0.85, 0), Vector3(0.35, 1.7, 0.35))
	_put(g + Vector3(-1.60, 0, 0), -0.62, func() -> void:      # the gate, on its hinges, standing a little open to him
		for k in 5:
			var y: float = [0.24, 0.47, 0.72, 1.00, 1.32][k]
			h_beam(Vector3(0.05, y + 0.03, 0), Vector3(3.15, y, 0), 0.105, "dead", rr(0.95, 1.2))
		for x: float in [0.08, 3.10]:
			h_beam(Vector3(x, 0.12, 0), Vector3(x, 1.50 if x < 1.0 else 1.42, 0), 0.14, "dead", 1.05)
		h_beam(Vector3(0.14, 0.26, 0.07), Vector3(2.0, 1.30, 0.07), 0.09, "dead", 0.95)
		h_beam(Vector3(1.6, 0.24, 0.07), Vector3(1.6, 1.33, 0.07), 0.08, "dead", 0.95)
		for y2: float in [0.35, 1.24]:                         # long strap hinges
			h_beam(Vector3(-0.08, y2, 0.075), Vector3(0.95, y2, 0.085), 0.045, STEEL)
		h_beam(Vector3(2.75, 1.13, 0.10), Vector3(3.32, 1.13, 0.10), 0.05, PALE, 1.2)      # the latch, worn bright
		limb(PackedVector3Array([Vector3(2.95, 1.13, 0.11), Vector3(2.98, 1.32, 0.17), Vector3(3.06, 1.36, 0.17)]), PackedFloat32Array([0.022, 0.022, 0.03]), PALE, 5)
		_put(Vector3(2.2, 1.375, 0), 2.3, _h_robin))
	_solid(g + Vector3(-0.35, 0.75, 0.90), Vector3(3.1, 1.5, 0.15), -0.62)
	var ways := [PackedVector2Array([Vector2(0.5, GZ), Vector2(0.1, 0.0), Vector2(0.0, 7.5)]), PackedVector2Array([Vector2(0.4, GZ), Vector2(-2.6, 0.6), Vector2(-8.5, 4.2)]), PackedVector2Array([Vector2(0.6, GZ), Vector2(3.4, 0.2), Vector2(9.0, 3.0)]),
		PackedVector2Array([Vector2(0.5, GZ), Vector2(0.9, -7.0), Vector2(-0.4, -14.5)]), PackedVector2Array([Vector2(0.4, GZ), Vector2(-3.0, -6.6), Vector2(-9.0, -11.5)]), PackedVector2Array([Vector2(0.6, GZ), Vector2(4.0, -5.8), Vector2(9.6, -10.0)])]
	for w: PackedVector2Array in ways:
		h_path(w, 0.95, "clay", 0.07, 0.85)
	patch(0, -3.4, 10.6, 11.4, "drygrass", 0.03, 7, 40, 0.07, 0.62)
	patch(0.45, GZ, 1.7, 1.3, "clay", 0.08, 3, 20, 0.15, 0.85)
	var off_way := func(x: float, z: float) -> bool:
		for w: PackedVector2Array in ways:
			for i in w.size() - 1:
				var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), w[i], w[i + 1])
				if q.distance_to(Vector2(x, z)) < 0.56:
					return false
		return Vector2((x - 0.45) / 1.7, (z - GZ) / 1.3).length() > 0.95
	h_blades(0, -3.4, 10.0, 10.8, 6200, "hay", 0.86, 0.05, off_way, 0.92)
	h_blades(0, -3.4, 10.0, 10.8, 1500, "grass", 0.62, 0.05, off_way, 1.0)
	for i in 190:                                          # buttercups and a few poppies
		var x3 := rr(-9.0, 9.0)
		var z3 := rr(-12.0, 6.6)
		if not bool(off_way.call(x3, z3)):
			continue
		var o := on(x3, z3, rr(0.62, 0.92))
		var role := "yolk" if posmod(i, 9) != 0 else "poppy"
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.3
			leaf(o, Vector3(cos(a), 0.7, sin(a)), 0.085, 0.08, Vector3.UP, col(role, r(), 1.0), col(role, r(), 1.2), 0.7)
	for x4: float in [-6.0, 7.2]:                          # the stubs where the hedge was grubbed out
		_stump(on(x4, GZ - 0.2), 0.22, 0.34)
	_tree(on(-11.0, -17.0), "elm", 1.1)
	_tree(on(12.5, -18.5), "elm", 1.0)
	_put(on(5.2, -19.5), -0.2, func() -> void:                 # thatch, far off
		box(Vector3(0, 1.0, 0), Vector3(5.0, 2.2, 3.0), "plaster", 0.0, 0.0, 0.0, 1.0, STONE)
		for x5: float in [-1.4, 1.4]:
			h_poly(h_plane(Vector3(x5, 1.1, 1.52)), PackedVector2Array([Vector2(-0.3, -0.35), Vector2(0.3, -0.35), Vector2(0.3, 0.35), Vector2(-0.3, 0.35)]), "cinder", 1.0)
		h_poly(h_plane(Vector3(0, 0.85, 1.52)), PackedVector2Array([Vector2(-0.4, -0.95), Vector2(0.4, -0.95), Vector2(0.4, 0.95), Vector2(-0.4, 0.95)]), "clothgreen", 1.0)
		_h_thatch(5.8, 3.0, 1.9, 2.3)
		box(Vector3(1.6, 4.0, 0), Vector3(0.6, 1.3, 0.6), "tile", 0.0, 0.0, 0.0, 1.0, STONE))
	_solid(on(5.2, -19.5, 1.2), Vector3(5.2, 2.6, 3.2), -0.2)


## A round-backed roof of thatch over the origin: `l` long, `d` half deep, from `y0`, `h` high.
func _h_thatch(l: float, d2: float, y0: float, h: float) -> void:
	var d := d2 * 0.66
	h_sheet(12, 10, func(u: float, w: float) -> Vector3:
		var a := PI * w
		var hip := 1.0 - 0.10 * pow(absf(u - 0.5) * 2.0, 3.0)
		return Vector3((u - 0.5) * l * (1.0 - 0.14 * sin(a)), y0 + h * pow(sin(a), 0.8) * hip - (0.12 if w < 0.05 or w > 0.95 else 0.0), cos(a) * d * 1.0), func(_m: Vector3, nm: Vector3, hh: float) -> Color:
		return col("thatch", hh, 0.95 * lerpf(0.7, 1.12, nm.y * 0.5 + 0.5)), 1.0, WOOD)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for k in 9:
			var a := PI * float(k) / 8.0
			pts.append(Vector2(cos(a) * d, y0 + h * 0.9 * pow(maxf(sin(a), 0.0), 0.8)))
		h_poly(Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(l * 0.45 * s, 0, 0)), pts, "plaster", 0.85)


func _h_robin() -> void:
	mass(Vector3(0, 0.085, 0), Vector3(0.062, 0.066, 0.085), "capbrown", 0.05, 0.9, 0.0, 1.0, STONE)
	mass(Vector3(0, 0.10, 0.045), Vector3(0.05, 0.055, 0.05), "orange", 0.05, 1.1, 0.0, 1.0, STONE)
	mass(Vector3(0, 0.165, 0.045), Vector3(0.044, 0.042, 0.046), "capbrown", 0.05, 0.9, 0.0, 1.0, STONE)
	mass(Vector3(0, 0.155, 0.066), Vector3(0.034, 0.034, 0.034), "orange", 0.05, 1.1, 0.0, 1.0, STONE)
	gem(Vector3(0, 0.162, 0.105), 0.010, 0.012, "char", false)
	leaf(Vector3(0, 0.09, -0.05), Vector3(0, 0.35, -1.0), 0.11, 0.045, Vector3.UP, col("capbrown", 0.3, 0.8), col("capbrown", 0.3, 0.9), 0.0)
	for s: float in [-0.02, 0.02]:
		limb(PackedVector3Array([Vector3(s, 0, 0), Vector3(s, 0.04, 0)]), PackedFloat32Array([0.006, 0.006]), "char", 3)


## The last haystack: a loaf as high as a house under a cap of thatch, a ladder to it, a bed in the top, a cat below.
func _hay_cathedral() -> void:
	const CZ := -7.6
	var c := Vector3(0, gy(0, CZ), CZ)
	for i in 11:                                           # the mown field, in stripes
		var x := (float(i) - 5.0) * 2.7
		h_path(PackedVector2Array([Vector2(x, 4.6 - 0.10 * x * x * 0.5 + rr(-0.7, 0.7)), Vector2(x + 0.5, -15.0 + 0.05 * x * x + rr(-0.7, 0.7))]), 2.75, "drygrass" if posmod(i, 2) == 0 else "grass", 0.03 + 0.004 * float(posmod(i, 2)), 0.80 if posmod(i, 2) == 0 else 0.78, 1.3)
	var nook := func(x: float, y: float) -> float: return 1.0 - smoothstep(0.55, 1.0, Vector2((x - 2.9) / 1.15, (y - 0.35) / 1.0).length())
	var loaf := func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var y := 4.35 * w
		var ca := signf(cos(a)) * pow(absf(cos(a)), 0.62)
		var sa := signf(sin(a)) * pow(absf(sin(a)), 0.62)
		var belly := 1.0 + 0.13 * sin(PI * minf(w * 1.15 + 0.05, 1.0)) - 0.03 * w
		var tuft := 0.35 * (h_noise(Vector3(ca * 6.0, y * 1.6, sa * 5.0)) - 0.5) + 0.12 * sin(y * 5.5)
		var q := Vector3(ca * (5.5 * belly + tuft), y, sa * (3.3 * belly + tuft))
		if sa > 0.0:
			q.z -= 1.35 * float(nook.call(q.x, y))
		return c + q - Vector3(0, 0.15 if w < 0.01 else 0.0, 0)
	h_sheet(68, 17, loaf, func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - c
		var dark := float(nook.call(q.x, q.y)) if q.z > 0.0 else 0.0
		var cc := col("hay", h, lerpf(0.72, 1.12, nm.y * 0.5 + 0.5) * lerpf(1.0, 0.55, dark))
		cc.a = lerpf(0.95, 0.4, dark)
		return cc, -1.0, WOOD)
	var dent := func(x: float, z: float) -> float: return exp(-pow(x / 1.5, 2.0) - pow((z - 0.35) / 0.95, 2.0))
	h_sheet(36, 16, func(u: float, w: float) -> Vector3:     # the cap, dressed like a roof, with a dent for two
		var x := lerpf(-6.15, 6.15, u)
		var a := PI * w
		var e := absf(u - 0.5) * 2.0
		var hip := 1.0 - 0.55 * pow(e, 5.0)
		var z := cos(a) * 3.95 * (1.0 - 0.10 * pow(e, 4.0))
		var y := 4.05 + 3.0 * pow(sin(a), 0.75) * hip - (0.22 if w < 0.04 or w > 0.96 else 0.0)
		y -= 1.0 * float(dent.call(x, z))
		return c + Vector3(x + 0.05 * sin(z * 9.0), y + 0.05 * sin(x * 4.0), z), func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - c
		var soft: float = dent.call(q.x, q.z)
		var cc := col("hay" if soft > 0.35 else "thatch", h, (1.12 if soft > 0.35 else 0.98) * lerpf(0.68, 1.12, nm.y * 0.5 + 0.5))
		return cc, 1.0, WOOD)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for k in 13:
			var a3 := PI * float(k) / 12.0
			pts.append(Vector2(cos(a3) * 3.55, 3.85 + 1.5 * pow(maxf(sin(a3), 0.0), 0.75)))
		h_poly(Transform3D(Basis(Vector3.UP, PI * 0.5 * s), c + Vector3(6.12 * s, 0, 0)), pts, "hay", 0.85, false, true, WOOD)
	for i in 2:                                            # ropes over it, weighted with stones
		for s2: float in [-1.0, 1.0]:
			var x2 := 3.6 * s2 + 0.9 * float(i) * s2
			rope(c + Vector3(x2, 6.95, 0.6), c + Vector3(x2, 4.45, 3.9), -0.22, 0.035, "rope", 5)
			limb(PackedVector3Array([c + Vector3(x2, 4.45, 3.9), c + Vector3(x2, 3.35, 4.0)]), PackedFloat32Array([0.035, 0.035]), "rope", 4)
			mass(c + Vector3(x2, 3.15, 4.0), Vector3(0.24, 0.26, 0.2), "stone", 0.25, 1.0, 0.0, 1.0, STONE)
	for i in 420:                                          # stalks standing out all over
		var u2 := rr(0.0, 1.0)
		var w2 := rr(0.02, 0.95)
		var q2: Vector3 = loaf.call(u2, w2)
		var out := ((q2 - c) * Vector3(1, 0, 1.6)).normalized()
		leaf(q2, out + Vector3(rr(-0.8, 0.8), rr(-1.1, 0.2), rr(-0.8, 0.8)), rr(0.25, 0.65), 0.035, out, col("hay", r(), 0.85), col("hay", r(), 1.2), 0.25)
	for i in 110:                                          # the cap's fringe
		var x3 := rr(-6.1, 6.1)
		leaf(c + Vector3(x3, 4.1, 3.92 - 0.35 * pow(absf(x3) / 6.1, 4.0)), Vector3(rr(-0.25, 0.25), -1.0, 0.35), rr(0.3, 0.6), 0.12, Vector3(0, 0.4, 1), col("thatch", r(), 0.75), col("thatch", r(), 1.05), 0.2)
	for s3: float in [-1.0, 1.0]:                          # straw birds on the ridge's ends, as thatchers do
		var e2 := c + Vector3(4.9 * s3, 6.5, 0)
		limb(PackedVector3Array([e2, e2 + Vector3(0.05 * s3, 0.55, 0), e2 + Vector3(0.30 * s3, 0.85, 0)]), PackedFloat32Array([0.10, 0.09, 0.05]), "thatch", 6)
		mass(e2 + Vector3(0, 0.45, 0), Vector3(0.36, 0.19, 0.17), "thatch", 0.15, 1.1, 0.0, 1.0, STONE)
		leaf(e2 + Vector3(-0.25 * s3, 0.5, 0), Vector3(-s3, 0.7, 0), 0.55, 0.24, Vector3(0, 0.3, 1), col("thatch", 0.4), col("hay", 0.6), 0.0)
	h_ladder(on(-1.15, -2.45, -0.05), c + Vector3(-0.75, 6.75, 2.75), Vector3(0.62, 0, 0), 18, 0.05, "wood")
	for y5: float in [1.0, 3.0]:
		_solid(c + Vector3(0, y5, 0), Vector3(11.4, 2.0, 7.2))
	var cat := c + Vector3(2.9, 0.10, 2.65)                 # the cat, at home
	mass(cat + Vector3(0, -0.02, 0.1), Vector3(0.75, 0.12, 0.5), "hay", 0.2, 1.05, 0.0, 1.0, STONE, -0.3)
	_put(cat + Vector3(0, 0.08, 0.15), 0.3, _h_cat)
	for i in 13:                                           # swallows
		var a4 := TAU * float(i) / 13.0
		h_flying(c + Vector3(cos(a4) * rr(4.0, 8.5), rr(4.5, 9.5), sin(a4) * 4.0 + 2.0), rr(0, TAU), rr(0.6, 0.85), "glassblack", "cream")
	for q3: Vector2 in [Vector2(-6.8, -1.6), Vector2(7.4, -2.6)]:      # two forks and what they missed
		mass(on(q3.x, q3.y, 0.05), Vector3(0.95, 0.6, 0.8), "hay", 0.3, 1.0, 0.0, 1.0, STONE, -0.2)
	h_beam(on(-6.5, -1.4, 0.2), on(-6.1, -1.2, 1.9), 0.05, "wood")
	for k2: float in [-0.1, 0.0, 0.1]:
		h_beam(on(-6.5 + k2, -1.4, 0.45), on(-6.56 + k2, -1.43, 0.0), 0.02, STEEL)


## A cat curled up asleep, tail round, head on its paws.
func _h_cat() -> void:
	for k in 9:
		var a := lerpf(-0.3, 4.3, float(k) / 8.0)
		var q := _ring_pt(a, 0.17)
		mass(q + Vector3(0, 0.10, 0), Vector3(0.13, 0.115 * (0.8 + 0.4 * sin(float(k) * 0.4)), 0.13), "orange" if posmod(k, 3) != 2 else "gourd", 0.05, 1.0 if posmod(k, 2) == 0 else 1.25, 0.0, 1.0, STONE)
	var h := _ring_pt(1.1, 0.27) + Vector3(0.05, 0.12, 0)
	mass(h, Vector3(0.095, 0.082, 0.085), "orange", 0.05, 1.2, 0.0, 1.0, STONE)
	mass(h + Vector3(0, -0.03, 0.065), Vector3(0.045, 0.035, 0.035), "white", 0.05, 1.0, 0.0, 1.0, STONE)
	for s: float in [-1.0, 1.0]:
		gem(h + Vector3(0.055 * s, 0.075, 0), 0.03, 0.055, "orange", false)
	var pts := PackedVector3Array()
	for k in 6:
		pts.append(_ring_pt(lerpf(4.3, 1.5, float(k) / 5.0), 0.32) + Vector3(0, 0.05, 0))
	limb(pts, PackedFloat32Array([0.05, 0.05, 0.05, 0.048, 0.045, 0.03]), "gourd", 6)


## Twelve ribs of a mammoth in a fan, gut strung between them, little stones that turn; nobody plays it.
func _aurora_strings() -> void:
	patch(0, -3.4, 9.0, 6.5, "lichen", 0.03, 5, 32, 0.16, 0.8)
	patch(0, -4.0, 5.6, 3.0, "snow", 0.055, 4, 26, 0.28, 0.9)
	var tips: Array[PackedVector3Array] = []
	for i in 12:                                           # they rise in a half round and lean out as they go up, tall in the middle
		var t := (float(i) / 11.0) * 2.0 - 1.0
		var a := PI * 0.5 + 0.05 - t * 1.18
		var foot2 := Vector2(cos(a) * 3.7, -5.6 + (1.0 - sin(a)) * 2.6)
		var foot := on(foot2.x, foot2.y)
		var h := lerpf(3.75, 2.75, t * t) * rr(0.96, 1.04)
		var out := Vector3(cos(a), 0, 0)
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for k in 9:
			var w := float(k) / 8.0
			var bow := sin(w * PI * 0.62)
			pts.append(foot + Vector3(0, h * w - 0.15, 0) + out * (1.55 * w * w * 1.25 + 0.15 * bow) + Vector3(0, 0, -1.0 * bow + 1.35 * w * w))
			rs.append(lerpf(0.135, 0.030, pow(w, 1.3)) * (1.25 if k == 0 else 1.0))
		limb(pts, rs, "bone", 7, 0.14)
		tips.append(pts)
		for k in 5:
			var b := TAU * float(k) / 5.0
			_stone(on(foot2.x + cos(b) * 0.27, foot2.y + sin(b) * 0.27, 0.07), Vector3(0.17, 0.14, 0.15) * rr(0.8, 1.3), 0.2, false, "stone")
		_solid(foot + Vector3(0, 1.0, 0), Vector3(0.35, 2.0, 0.35))
	for i in 11:                                           # strings, from rib to rib
		for k in 7:
			var w0 := 0.26 + 0.105 * float(k)
			var p0 := along(tips[i], w0)
			var p1 := along(tips[i + 1], w0 - 0.05)
			var mid := p0.lerp(p1, 0.5) - Vector3(0, 0.02, 0)
			var side := (p1 - p0).cross(Vector3.BACK).normalized() * 0.016
			var cc := col("cream", r(), 1.25)
			for seg: Array in [[p0, mid], [mid, p1]]:
				var q0: Vector3 = seg[0]
				var q1: Vector3 = seg[1]
				quad(q0 - side, q0 + side, q1 + side, q1 - side, Vector3.BACK, cc, GLOWS, false, true)
			if posmod(i * 3 + k * 2, 7) == 0:                # snow that has settled on one
				mass(mid + Vector3(0, 0.02, 0), Vector3(0.12, 0.035, 0.045), "snow", 0.2, 1.0, 0.0, 1.0, STONE)
		var hang := along(tips[i], 0.26).lerp(along(tips[i + 1], 0.21), 0.5)
		var l := rr(0.28, 0.6)
		limb(PackedVector3Array([hang, hang - Vector3(0, l, 0)]), PackedFloat32Array([0.008, 0.008]), "cream", 3)
		_put(hang - Vector3(0, l + 0.07, 0), r() * TAU, func() -> void: _block(Vector3.ZERO, Vector3(0.13, 0.17, 0.05), 0.0, "dark", 0.0))
	for i in 12:                                           # carved notches, and a bead of the light on every tip
		var tp := tips[i][8]
		gem(tp + Vector3(0, 0.05, 0), 0.030, 0.06, "wisp", true)
	by_night(h_veil)                                       # what it answers, when it is dark
	h_blades(0, -3.0, 9.0, 6.5, 420, "drygrass", 0.24, 0.035, func(x2: float, z2: float) -> bool: return Vector2(x2 / 5.0, (z2 + 4.0) / 2.6).length() > 1.0 and absf(x2) > 0.7)
	h_blades(0, -3.0, 9.0, 6.5, 200, "red", 0.15, 0.05, func(x3: float, z3: float) -> bool: return Vector2(x3 / 5.0, (z3 + 4.0) / 2.6).length() > 1.0 and absf(x3) > 0.7)
	for i in 9:
		var a5 := TAU * float(i) / 9.0 + 0.4
		if absf(angle_difference(a5, PI * 0.5)) > 0.3:
			_stone(on(cos(a5) * 7.4, -3.4 + sin(a5) * 5.2, 0.1), Vector3(0.5, 0.35, 0.4) * rr(0.6, 1.4), 0.4, false, "lichen")


## A hall under the ground whose roof is all stars: glow-worms in drifts, their threads hung with beads, a black pool below.
func _glow_stair() -> void:
	const CZ := -8.2
	const RX := 13.2
	const RZ := 11.6
	const HIGH := 12.0
	var c := Vector3(0, gy(0, CZ), CZ)
	var inside := func(a: float, w: float) -> Vector3:     # w: 0 the floor .. 1 the crown
		var e := w * PI * 0.5
		var k := 0.90 + 0.20 * h_noise(Vector3(cos(a) * 3.0, w * 4.0, sin(a) * 3.0))
		return Vector3(cos(a) * RX * pow(cos(e), 0.7) * k, HIGH * sin(e) * lerpf(k, 1.0, 0.6), sin(a) * RZ * pow(cos(e), 0.7) * k)
	var mouth := func(q: Vector3) -> bool: return q.z > 3.0 and Vector2(q.x / 6.2, q.y / 7.0).length() < 1.0 + 0.10 * sin(q.x * 2.1)
	var skins := [0.0, 1.0]
	for sk: float in skins:
		h_sheet(52, 16, func(u: float, w: float) -> Vector3:
			var q: Vector3 = inside.call(TAU * u, minf(w, 0.999))
			if sk > 0.5:
				var n1 := h_noise(q * 0.45)
				q = q * (1.06 + 0.13 * n1) + Vector3(0, 0.5 * w, 0)
			if w < 0.01:
				q.y = gy(q.x, q.z + CZ) - c.y - 0.5
			return c + q, func(mid: Vector3, nm: Vector3, h: float) -> Color:
			if bool(mouth.call(mid - c)):
				return Color(0, 0, 0, 0)
			var cc := col("stone" if sk > 0.5 else "ash", h, (0.95 if sk > 0.5 else 0.55) * lerpf(0.75, 1.1, nm.y * 0.5 + 0.5))
			if sk > 0.5 and nm.y > 0.55 and h > 0.4:
				cc = col("moss", h, 0.55)
			cc.a = 0.9 if sk > 0.5 else 0.35
			return cc, -1.0 if sk > 0.5 else 1.0)
	for i in 19:                                           # the mouth's rough lip closes the gap between the two skins
		var a := PI * (float(i) + 0.5) / 19.0
		var x := cos(a) * 6.5
		var y := sin(a) * 7.1
		var z := RZ * sqrt(maxf(1.0 - pow(x / RX, 2.0) - pow(y / HIGH, 2.0) * 0.8, 0.05))
		mass(c + Vector3(x, y, z * 1.0 + 0.1), Vector3(0.95, 0.95, 1.15) * rr(0.8, 1.3), "stone", 0.45, 0.85, 0.0, 0.8, STONE, -2.0, "moss", 0.8)
	mass(c + Vector3(0, HIGH * 1.03, 0), Vector3(1.6, 0.5, 1.6), "ash", 0.3, 0.4, 0.0, 0.3, STONE)      # the crown, closed
	for i in 15:                                           # the walls a body meets
		var a2 := PI * 0.5 + 0.62 + (TAU - 1.24) * (float(i) + 0.5) / 15.0
		_solid(c + Vector3(cos(a2) * RX, 2.0, sin(a2) * RZ), Vector3(1.8, 4.6, 5.2), -a2)
	patch(0, CZ + 1.5, 12.5, 12.0, "ash", 0.02, 4, 32, 0.06, 0.55)
	var wy := h_basin(0, CZ - 1.6, 8.8, 5.4, "ash", 0.8, 0.05, 0.6, 0.12)      # the pool that doubles them
	var spine := func(t: float) -> Vector2:                  # the great drift: across the roof like the road of stars
		return Vector2(lerpf(0.30, 2.85, t) + PI, 0.30 + 0.62 * sin(PI * t) + 0.05 * sin(t * 17.0))
	for i in 1050:
		var a3 := 0.0
		var w := 0.0
		var big := 1.0
		if i < 620:                                          # drift
			var m: Vector2 = spine.call(r())
			var off := (r() + r() + r() - 1.5) * 0.75
			a3 = m.x + off * 0.55 + rr(-0.05, 0.05)
			w = m.y + off * 0.22
			big = rr(0.5, 1.25)
		elif i < 850:                                        # knots
			var kn := int(r() * 9.0)
			a3 = 3.3 + 0.72 * float(kn) + (r() + r() - 1.0) * 0.20
			w = 0.36 + 0.09 * float(posmod(kn * 3, 5)) + (r() + r() - 1.0) * 0.10
			big = rr(0.7, 1.5)
		else:
			a3 = r() * TAU
			w = pow(r(), 0.7)
			big = rr(0.35, 0.9)
		w = clampf(w, 0.14, 0.985)
		var q: Vector3 = inside.call(a3, w)
		if bool(mouth.call(q * 1.02)):
			continue
		var p := c + q * 0.972
		var s := 0.060 * big * (1.0 if posmod(i, 23) != 0 else 2.0)
		var role := "tealglow" if posmod(i, 5) != 0 else ("glow" if posmod(i, 2) == 0 else "wisp")
		var cc2 := col(role, r(), 1.0)
		var inn := -q.normalized()
		var e1 := inn.cross(Vector3.UP).normalized() * s
		var e2 := inn.cross(e1).normalized() * s
		tri(p - e1 - e2 * 0.6, p + e1 - e2 * 0.6, p + e2, inn, cc2, cc2, cc2, Vector3.ZERO, STONE, Vector2.ZERO, false, true)
		tri(p - e1 + e2 * 0.6, p + e1 + e2 * 0.6, p - e2, inn, cc2, cc2, cc2, Vector3.ZERO, STONE, Vector2.ZERO, false, true)
		if w > 0.40 and posmod(i, 5) == 0:                     # its thread, beads on it
			var l := rr(0.7, 2.7)
			var ct := col("tealglow", 0.2, 0.28)
			var sd2 := Vector3(0.006, 0, 0)
			quad(p - sd2, p + sd2, p + sd2 - Vector3(0, l, 0), p - sd2 - Vector3(0, l, 0), Vector3.BACK, ct, STONE, true, true)
			for b in 5:
				gem(p - Vector3(0, l * (0.2 + 0.2 * float(b)), 0), 0.020, 0.034, "tealglow", true)
	for i in 90:                                           # and the pool holds them again
		var a4 := r() * TAU
		var d := sqrt(r()) * 0.80
		var m2: Vector2 = spine.call(r())
		var x2 := cos(a4) * d * 8.4
		var z2 := sin(a4) * d * 5.0
		if i < 60:
			x2 = clampf(cos(m2.x) * 7.4, -7.6, 7.6) + rr(-0.5, 0.5)
			z2 = clampf(sin(m2.x) * 4.0 * (1.2 - m2.y), -4.0, 4.0) + rr(-0.4, 0.4)
		var o := Vector3(x2, wy + 0.01, CZ - 1.6 + z2)
		if Vector2(x2 / 8.8, z2 / 5.4).length() > 0.82:
			continue
		var cg := col("tealglow", r(), 0.55)
		var k2 := rr(0.02, 0.045)
		tri(o + Vector3(-k2 * 1.6, 0, k2 * 0.5), o + Vector3(k2 * 1.6, 0, k2 * 0.5), o - Vector3(0, 0, k2), Vector3.UP, cg, cg, cg, Vector3.ZERO, STONE, Vector2.ZERO, false, true)
	for i in 16:                                           # stones of the shore, spikes at the wall
		var a5 := TAU * float(i) / 16.0
		if absf(angle_difference(a5, PI * 0.5)) < 0.5:
			continue
		var g := on(cos(a5) * 11.0, CZ + sin(a5) * 9.4)
		var h3 := rr(0.7, 2.6)
		limb(PackedVector3Array([g - Vector3(0, 0.2, 0), g + Vector3(0, h3 * 0.4, 0), g + Vector3(0, h3, 0)]), PackedFloat32Array([0.55, 0.32, 0.03]), "ash", 7, 0.3)
	_put(on(0.85, -0.65), 0.35, _h_lamp)                    # his lamp, put down neatly, out


## A miner's lamp gone to rust: base, glass, cage, ring.
func _h_lamp() -> void:
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0.0), Vector2(0.14, 0.05), Vector2(0.11, 0.09), Vector2(0.075, 0.10), Vector2(0.09, 0.17), Vector2(0.075, 0.25), Vector2(0.10, 0.26), Vector2(0.095, 0.30), Vector2(0.04, 0.37), Vector2(0, 0.38)]), "rust", 10, STONE, false, 1.6)
	for k in 5:
		var a := TAU * float(k) / 5.0
		limb(PackedVector3Array([_ring_pt(a, 0.12) + Vector3(0, 0.06, 0), _ring_pt(a, 0.115) + Vector3(0, 0.27, 0)]), PackedFloat32Array([0.008, 0.008]), "orange", 3)
	for k in 6:
		var a0 := PI * float(k) / 6.0
		var a1 := PI * float(k + 1) / 6.0
		limb(PackedVector3Array([Vector3(cos(a0) * 0.09, 0.36 + sin(a0) * 0.13, 0), Vector3(cos(a1) * 0.09, 0.36 + sin(a1) * 0.13, 0)]), PackedFloat32Array([0.009, 0.009]), "rust", 4)


## Two spikes of pale stone, three metres each, their points a finger apart; one drop between; a child's chair before them.
func _slow_drop() -> void:
	const CZ := -3.6
	var c := Vector3(0, gy(0, CZ), CZ)
	const GAP := 3.06
	var spike := func(up: bool) -> void:
		var skin := func(u: float, w: float) -> Vector3:     # w 0 the foot .. 1 the point
			var a := TAU * u
			var rad := 0.95 * pow(1.0 - w, 1.35) + 0.16 * (1.0 - w) + 0.55 * exp(-w * 9.0)
			rad *= 1.0 + 0.09 * sin(w * 41.0) + 0.07 * sin(a * 5.0 + w * 3.0) + 0.05 * sin(a * 9.0)
			var y := (GAP - 0.04) * w
			return c + Vector3(cos(a) * rad, y if up else 2.0 * GAP + 0.02 - y, sin(a) * rad)
		h_sheet(18, 26, skin, func(mid: Vector3, nm: Vector3, h: float) -> Color:
			var y := absf(mid.y - c.y - GAP)
			var band := posmod(int(floorf(y / 0.235 + 0.3 * h_noise(mid * 2.0))), 5)
			var role: String = ["cream", "chalk", "sand", "chalk", "clayrose"][band]
			var cc := col(role, h, (1.02 if up else 1.55) * lerpf(0.78, 1.1, nm.y * 0.5 + 0.5))
			cc.a = 0.95
			return cc, -1.0 if up else 1.0)
	spike.call(true)
	spike.call(false)
	light(c + Vector3(0, GAP + 0.055, 0), 0.030, "ice")      # the drop, on the point of the upper one
	gem(c + Vector3(0, GAP + 0.03, 0), 0.045, 0.05, "snow", true)
	_solid(c + Vector3(0, 1.2, 0), Vector3(1.3, 2.4, 1.3))
	# the grotto that keeps them: a wall behind and a roof over, open to him
	var room := func(u: float, w: float, grow: float) -> Vector3:
		var a := PI * lerpf(-0.13, 1.13, u) + PI              # the half round at the back
		var e := minf(w * 1.75, 1.0)
		var over := clampf((w - 0.571) / 0.429, 0.0, 1.0)      # beyond that it comes forward as a roof
		var n1 := h_noise(Vector3(cos(a) * 3.0, w * 7.0, sin(a) * 3.0))
		var rad := (5.4 + 0.9 * (n1 - 0.5)) * (1.0 + 0.08 * sin(PI * e)) + grow
		var y := (6.35 + grow * 0.9) * pow(e, 0.9)
		var q := Vector3(cos(a) * rad * 1.12, y, sin(a) * rad)
		if over > 0.0:
			var to := Vector3(cos(a) * rad * 0.75, 6.25 + 0.5 * n1 + grow * 1.3, 2.6 + 0.8 * n1)
			q = q.lerp(to, over)
			q.y += (0.5 + grow * 0.4) * sin(PI * over)
		return c + q
	for sk: float in [0.0, 1.0]:
		h_sheet(34, 16, func(u: float, w: float) -> Vector3:
			var q: Vector3 = room.call(u, w, sk * (1.1 + 0.8 * h_noise(Vector3(u * 9.0, w * 6.0, 4))) * (0.3 + 0.7 * minf(u * (1.0 - u) * 9.0, 1.0)))
			if w < 0.01:
				q.y = gy(q.x, q.z) - 0.4
			return q, func(mid: Vector3, nm: Vector3, h: float) -> Color:
			var cc := col("stone" if sk > 0.5 else "ash", h, (1.0 if sk > 0.5 else 1.15) * lerpf(0.75, 1.1, nm.y * 0.5 + 0.5))
			if sk > 0.5 and nm.y > 0.6 and h > 0.3:
				cc = col("moss", h, 0.55)
			elif sk < 0.5 and h_noise(Vector3(mid.x * 1.5, mid.y * 0.12, mid.z * 1.5)) > 0.72:
				cc = col("silt", h, 0.85)                        # where the water runs down
			cc.a = 0.9 if sk > 0.5 else 0.7
			return cc, 1.0 if sk < 0.5 else -1.0)
	for i in 40:                                           # the broken edge
		var t := float(i) / 39.0
		var q3: Vector3 = room.call(t, 1.0, 0.7)
		mass(q3 - Vector3(0, 0.1, 0.2), Vector3(0.95, 1.05, 1.0) * rr(0.8, 1.3), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -2.0, "moss", 0.8)
	for s: float in [0.0, 1.0]:
		for k in 19:
			var q4: Vector3 = room.call(s, float(k) / 19.0, 0.6)
			mass(q4, Vector3(1.0, 0.8, 1.0) * (rr(0.8, 1.3) + 0.35 * (1.0 - float(k) / 19.0)), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -2.0, "moss", 0.8)
	for i in 9:
		var a4 := PI + PI * (float(i) + 0.5) / 9.0
		_solid(c + Vector3(cos(a4) * 6.6, 2.0, sin(a4) * 6.0), Vector3(1.6, 4.4, 2.4), -a4)
	for i in 22:                                           # their little cousins
		var a5 := PI + PI * r()
		var d := rr(2.4, 4.6)
		var h2 := rr(0.3, 1.5)
		var p := c + Vector3(cos(a5) * d, 0, sin(a5) * d)
		if posmod(i, 2) == 0:
			p.y = gy(p.x, p.z)
			limb(PackedVector3Array([p - Vector3(0, 0.1, 0), p + Vector3(0, h2 * 0.35, 0), p + Vector3(0, h2 * 0.8, 0)]), PackedFloat32Array([0.24, 0.13, 0.015]), "silt", 7, 0.2)
		else:
			p.y = c.y + 6.6
			limb(PackedVector3Array([p + Vector3(0, 0.3, 0), p - Vector3(0, h2 * 0.5, 0), p - Vector3(0, h2 * 1.2, 0)]), PackedFloat32Array([0.24, 0.11, 0.012]), "silt", 7, 0.2)
	for i in 62:                                           # the tally of those who come and measure
		var u5 := 0.17 + 0.0060 * float(i) + 0.014 * floorf(float(i) / 5.0)
		for row in 2:
			var q6: Vector3 = room.call(u5, 0.150 + 0.066 * float(row), -0.09)
			var q7: Vector3 = room.call(u5, 0.192 + 0.066 * float(row), -0.09)
			var tilt := Vector3(0, 0, 0)
			if posmod(i, 5) == 4:                                # the fifth stroke goes across the four
				q6 = (room.call(u5 - 0.026, 0.158 + 0.066 * float(row), -0.10) as Vector3) + tilt
			var out2 := (c - q6) * Vector3(1, 0, 1)
			var sd3 := out2.normalized().cross(Vector3.UP) * 0.022
			var cw := col("chalk", r(), 1.0)
			quad(q6 - sd3, q6 + sd3, q7 + sd3, q7 - sd3, out2.normalized(), cw, STONE, false, true)
	_put(on(0.95, -1.15), PI + 0.32, _h_child_chair)
	patch(0, -2.6, 5.4, 4.6, "silt", 0.03, 4, 28, 0.08, 0.72)
	h_basin(-1.75, -3.4, 0.75, 0.5, "silt", 0.3, 0.03, 0.9, 0.06)


func _h_child_chair() -> void:                            # it looks along +z
	for x: float in [-0.17, 0.17]:
		h_beam(Vector3(x, 0, 0.15), Vector3(x, 0.32, 0.15), 0.055, "wood", 1.1)
		h_beam(Vector3(x, 0, -0.17), Vector3(x * 1.05, 0.80, -0.22), 0.055, "wood", 1.1)
		mass(Vector3(x * 1.05, 0.83, -0.22), Vector3(0.04, 0.05, 0.04), "wood", 0.1, 1.2, 0.0, 1.0, STONE)
	box(Vector3(0, 0.33, -0.01), Vector3(0.44, 0.05, 0.42), "wood", 0.0, 0.0, 0.0, 1.2)
	box(Vector3(0, 0.66, -0.21), Vector3(0.36, 0.22, 0.035), "wood", 0.0, 0.0, -0.08, 1.2)
	h_poly(h_plane(Vector3(0, 0.66, -0.235), PI), h_disc(0.05, 0.075, 8), "ice", 1.0)
	mass(Vector3(0, 0.385, -0.01), Vector3(0.20, 0.07, 0.19), "moss", 0.15, 1.1, 0.0, 1.0, STONE)


## A gilded harpsichord on three legs and a drum, out in the mud between the craters; one key is clean.
func _piano_field() -> void:
	patch(0, -3.0, 12.0, 10.0, "mud", 0.03, 6, 36, 0.14, 1.15)
	for q: Array in [[-5.2, -2.6, 1.7, 1.4], [5.6, -6.2, 2.1, 1.7], [-3.4, -9.2, 1.6, 1.3], [5.0, 0.4, 1.1, 0.9]]:      # craters, rain in them
		var x := float(q[0])
		var z := float(q[1])
		h_basin(x, z, float(q[2]), float(q[3]), "mud", 1.5, 0.42, 1.35, 0.12)
	var o := on(0.15, -2.7)
	_put(o, -0.30, _h_harpsichord)
	_solid(o + Vector3(0.1, 0.6, -0.6), Vector3(1.7, 1.2, 2.6), -0.30)
	for i in 26:                                           # pikes, most of them broken
		var a := r() * TAU
		var d := rr(3.6, 9.5)
		var p := on(cos(a) * d, -3.4 + sin(a) * d * 0.8)
		if absf(p.x) < 1.6 and p.z > -2.4:
			continue
		var l := rr(1.0, 3.4)
		var lean_v := Vector3(rr(-0.7, 0.7), rr(0.8, 1.3), rr(-0.6, 0.6)).normalized() * l
		limb(PackedVector3Array([p - lean_v * 0.1, p + lean_v]), PackedFloat32Array([0.032, 0.026]), "wood", 5)
		if posmod(i, 3) == 0:
			leaf(p + lean_v * 0.98, lean_v, 0.42, 0.10, Vector3(0, 0.2, 1), col(STEEL, r(), 1.2), col(PALE, r(), 0.9), 0.0)
		else:                                                # splinters
			for k in 3:
				leaf(p + lean_v * 0.98, lean_v.normalized() + Vector3(rr(-0.25, 0.25), 0, rr(-0.25, 0.25)), rr(0.12, 0.25), 0.03, Vector3(0, 0.2, 1), col("straw", r(), 1.0), col("straw", r(), 1.2), 0.0)
	for i in 5:                                            # wheels and shields, half under
		var b := 1.3 * float(i) + 0.7
		_put(on(cos(b) * 7.0, -4.0 + sin(b) * 5.4, 0.12), r() * TAU, func() -> void:
			h_poly(Transform3D(Basis(Vector3.RIGHT, -1.1), Vector3.ZERO), h_disc(0.45, 0.55, 12), ["cloth", "blue"][posmod(i, 2)], 1.0, false, true, WOOD)
			mass(Vector3(0, 0.05, 0.04), Vector3(0.10, 0.10, 0.10), STEEL, 0.1, 1.2, 0.0, 1.0, STONE))
	# a flagpole, snapped; the crows have it
	var f := on(-3.3, -5.6)
	limb(PackedVector3Array([f - Vector3(0, 0.3, 0), f + Vector3(0.12, 4.3, 0)]), PackedFloat32Array([0.10, 0.08]), "plank", 7, 0.05)
	limb(PackedVector3Array([f + Vector3(0.12, 4.25, 0), f + Vector3(1.55, 3.15, 0.15), f + Vector3(2.9, 1.7, 0.3)]), PackedFloat32Array([0.075, 0.065, 0.05]), "plank", 7, 0.05)
	for k in 5:
		leaf(f + Vector3(0.12, 4.28, 0), Vector3(rr(-0.4, 0.4), 1.0, rr(-0.3, 0.3)), rr(0.2, 0.45), 0.05, Vector3(0, 0.2, 1), col("straw", r(), 0.9), col("straw", r(), 1.2), 0.0)
	cloth(f + Vector3(1.6, 3.10, 0.17), f + Vector3(2.85, 1.77, 0.31), f + Vector3(2.55, 0.55, 0.5), f + Vector3(1.55, 1.75, 0.3), "cloth", 0.16, 7, 0.9, 1.2)
	_solid(f + Vector3(0, 2.0, 0), Vector3(0.3, 4.0, 0.3))
	for q2: Vector3 in [Vector3(0.55, 4.02, 0.06), Vector3(1.05, 3.62, 0.10), Vector3(2.35, 2.36, 0.24)]:
		_put(f + q2, rr(-0.8, 0.8), _h_crow)
	_put(on(2.6, -1.0), 2.2, _h_crow)
	h_flying(on(3.4, -6.0, 5.4), 0.8, 1.1, "cinder", "", false)
	# poppies: a drift of them round it and up through the pedals
	for i in 210:
		var a2 := r() * TAU
		var d2 := sqrt(r()) * (2.4 if i < 120 else 8.5)
		var p2 := Vector2(0.4 + cos(a2) * d2, -4.0 + sin(a2) * d2 * 0.85)
		if absf(p2.x) < 0.8 and p2.y > -1.9:
			continue
		_h_poppy(on(p2.x, p2.y), rr(0.35, 0.75), rr(0.09, 0.13))
	h_blades(0, -3.0, 11.0, 9.0, 260, "drygrass", 0.4, 0.035, func(x3: float, _z: float) -> bool: return absf(x3) > 1.2, 0.8)


## A poppy: a stem and a cup of four, some 7 triangles.
func _h_poppy(o: Vector3, h: float, s: float) -> void:
	var top := o + Vector3(rr(-0.08, 0.08), h, rr(-0.08, 0.08))
	var cs := col("grass", r(), 0.9)
	var mid := Vector2(top.x, top.z)
	tri(o - Vector3(0.012, 0, 0), o + Vector3(0.012, 0, 0), top, Vector3(0, 0.6, 1).normalized(), cs, cs, cs, Vector3(0, 0, 0.6), leaf_kind, mid, true)
	var a := r() * TAU
	var tip := Vector3(rr(-0.3, 0.3), 1, rr(-0.1, 0.5)).normalized()
	var u := tip.cross(Vector3(cos(a), 0, sin(a))).normalized()
	var w := tip.cross(u)
	var t := r()
	for k in 4:
		var d0 := (u if k == 0 else (w if k == 1 else (-u if k == 2 else -w)))
		var d1 := (w if k == 0 else (-u if k == 1 else (-w if k == 2 else u)))
		var c0 := col("poppy", t, 0.72)
		var c1 := col("poppy", t, 1.15 if posmod(k, 2) == 0 else 0.95)
		tri(top, top + (d0 + tip * 0.45) * s, top + (d1 + tip * 0.45) * s, (tip + (d0 + d1) * 0.2).normalized(), c0, c1, c1, Vector3(0.6, 0.7, 0.7), leaf_kind, mid, true)


func _h_crow() -> void:
	mass(Vector3(0, 0.20, 0), Vector3(0.12, 0.13, 0.22), "glassblack", 0.08, 1.6, 0.0, 1.0, STONE)
	mass(Vector3(0, 0.36, 0.17), Vector3(0.085, 0.085, 0.10), "glassblack", 0.05, 1.6, 0.0, 1.0, STONE)
	leaf(Vector3(0, 0.36, 0.25), Vector3(0, -0.25, 1.0), 0.17, 0.05, Vector3.UP, col(STEEL, 0.5), col(STEEL, 0.9), 0.0)
	leaf(Vector3(0, 0.20, -0.12), Vector3(0, -0.15, -1.0), 0.32, 0.14, Vector3.UP, col("cinder", 0.5), col("cinder", 0.9), 0.0)
	for s: float in [-1.0, 1.0]:
		leaf(Vector3(0.10 * s, 0.27, 0.08), Vector3(0.05 * s, -0.25, -1.0), 0.36, 0.15, Vector3(s, 0.6, 0), col("glassblack", 0.5, 1.5), col("cinder", 0.5), 0.0)
		limb(PackedVector3Array([Vector3(0.05 * s, 0, 0.02), Vector3(0.05 * s, 0.10, 0)]), PackedFloat32Array([0.012, 0.012]), STEEL, 3)


## The harpsichord: its keys to +z, its long tail behind, the lid up; warped by years of rain.
func _h_harpsichord() -> void:
	const Y0 := 0.78
	const DEEP := 0.26
	# its outline from above: straight on the left, the bent side on the right
	var plan := PackedVector2Array([Vector2(-0.62, 0.55), Vector2(0.62, 0.55), Vector2(0.62, -0.10), Vector2(0.50, -0.55), Vector2(0.18, -1.05), Vector2(-0.12, -1.45), Vector2(-0.30, -1.95), Vector2(-0.62, -2.05)])
	var warp := func(q: Vector2, y: float) -> Vector3: return Vector3(q.x, y + 0.055 * sin(q.y * 2.2 + q.x) - 0.04 * q.x, q.y)
	for i in plan.size():
		var a := plan[i]
		var b := plan[posmod(i + 1, plan.size())]
		var out := Vector3(-(b - a).orthogonal().x, 0, -(b - a).orthogonal().y).normalized()
		if i == 0:
			out = Vector3.BACK
		if out.dot(Vector3((a.x + b.x) * 0.5 + 0.2, 0, (a.y + b.y) * 0.5 + 0.7)) < 0.0:
			out = -out
		if i == 0:                                           # the front is open: only a sill under the keys
			quad(warp.call(a, Y0), warp.call(b, Y0), warp.call(b, Y0 + 0.08), warp.call(a, Y0 + 0.08), out, col(GILT, 0.5, 1.1), WOOD, false, true)
			continue
		for band: Array in [[0.0, 0.05, GILT], [0.05, 0.20, "teal"], [0.20, DEEP, GILT]]:
			quad(warp.call(a, Y0 + float(band[0])), warp.call(b, Y0 + float(band[0])), warp.call(b, Y0 + float(band[1])), warp.call(a, Y0 + float(band[1])), out, col(String(band[2]), r(), 1.15), WOOD, false, true)
		var m := (a + b) * 0.5                                # gilt flourishes
		if a.distance_to(b) > 0.5:
			var p: Vector3 = warp.call(m, Y0 + 0.125)
			for s: float in [-1.0, 1.0]:
				leaf(p + out * 0.012, Vector3((b - a).x, 0, (b - a).y).normalized() * s + Vector3(0, 0.12, 0), 0.24, 0.07, out, col(GILT, 0.5, 1.2), col(GILT, 0.8, 1.3), 0.0)
	var ce := Vector2(-0.25, -0.75)
	for i in plan.size():                                  # belly and soundboard
		var a2 := plan[i]
		var b2 := plan[posmod(i + 1, plan.size())]
		tri(warp.call(a2, Y0), warp.call(b2, Y0), warp.call(ce, Y0), Vector3.DOWN, col("plank", 0.4, 0.8), col("plank", 0.4, 0.8), col("plank", 0.4, 0.8), Vector3.ZERO, WOOD, Vector2.ZERO, true)
		if a2.y < 0.2 or b2.y < 0.2:
			var a3 := Vector2(a2.x, minf(a2.y, 0.12))
			var b3 := Vector2(b2.x, minf(b2.y, 0.12))
			tri(warp.call(a3, Y0 + 0.17), warp.call(b3, Y0 + 0.17), warp.call(ce, Y0 + 0.17), Vector3.UP, col("straw", 0.2, 0.95), col("straw", 0.5, 0.95), col("straw", 0.8, 0.95), Vector3.ZERO, WOOD, Vector2.ZERO)
	for k in 17:                                           # strings, a few of them sprung
		var x := -0.54 + 0.064 * float(k)
		var far := lerpf(-1.90, -0.30, pow(float(k) / 16.0, 0.8))
		var cc := col(YELLOW, r(), 1.2)
		if posmod(k, 6) == 4:
			limb(PackedVector3Array([warp.call(Vector2(x, 0.08), Y0 + 0.22), Vector3(x + 0.12, Y0 + 0.55, -0.1), Vector3(x + 0.30, Y0 + 0.62, 0.12), Vector3(x + 0.22, Y0 + 0.45, 0.25)]), PackedFloat32Array([0.006, 0.006, 0.006, 0.004]), YELLOW, 3)
			continue
		quad(warp.call(Vector2(x - 0.005, 0.08), Y0 + 0.215), warp.call(Vector2(x + 0.005, 0.08), Y0 + 0.215), warp.call(Vector2(x + 0.005, far), Y0 + 0.215), warp.call(Vector2(x - 0.005, far), Y0 + 0.215), Vector3.UP, cc, STONE)
	h_poly(h_plane(warp.call(Vector2(0, 0.14), Y0 + 0.19)), PackedVector2Array([Vector2(-0.6, -0.07), Vector2(0.6, -0.07), Vector2(0.6, 0.07), Vector2(-0.6, 0.07)]), GILT, 1.0, false, true, WOOD)
	for k in 22:                                           # the keys: grey with weather, one of them clean; some have sunk
		var x2 := -0.545 + 0.052 * float(k)
		var clean := k == 13
		var dip := 0.0 if clean or posmod(k * 5, 7) != 0 else 0.03
		var p2: Vector3 = warp.call(Vector2(x2, 0.36), Y0 + 0.10 - dip)
		box(p2 + Vector3(0, 0.012 if clean else 0.0, 0), Vector3(0.047, 0.035, 0.40), "white" if clean else "dead", 0.0, 0.0, 0.0, 1.25 if clean else 0.95, STONE)
		if not [2, 6].has(posmod(k, 7)):
			box(p2 + Vector3(0.026, 0.032, -0.09), Vector3(0.026, 0.035, 0.22), "glassblack", 0.0, 0.0, 0.0, 1.4, STONE)
	for x3: float in [-0.60, 0.60]:
		box(warp.call(Vector2(x3, 0.35), Y0 + 0.13), Vector3(0.05, 0.20, 0.42), GILT, 0.0, 0.0, 0.0, 1.1)
	# the lid, up on its stick; inside it somebody painted a sky
	var hinge := func(q: Vector2) -> Vector3:
		var k := q.x + 0.62                                   # it turns up about the straight side
		return (warp.call(Vector2(-0.62, q.y), Y0 + DEEP + 0.01) as Vector3) + Vector3(k * 0.42, k * 0.95 + 0.03 * sin(q.y * 3.0), 0)
	for i in plan.size():
		var a4: Vector3 = hinge.call(Vector2(plan[i].x, minf(plan[i].y, 0.12)))
		var b4: Vector3 = hinge.call(Vector2(plan[posmod(i + 1, plan.size())].x, minf(plan[posmod(i + 1, plan.size())].y, 0.12)))
		var m4: Vector3 = hinge.call(ce)
		var ins := Vector3(0.95, -0.42, 0).normalized()
		tri(a4, b4, m4, ins, col("skyblue", r(), 1.15), col("skyblue", r(), 1.15), col("cream", 0.5, 1.1), Vector3.ZERO, WOOD, Vector2.ZERO)
		tri(a4 - ins * 0.03, b4 - ins * 0.03, m4 - ins * 0.03, -ins, col("teal", r(), 1.0), col("teal", r(), 1.0), col("teal", r(), 1.0), Vector3.ZERO, WOOD, Vector2.ZERO)
		limb(PackedVector3Array([a4, b4]), PackedFloat32Array([0.024, 0.024]), GILT, 4)
	limb(PackedVector3Array([warp.call(Vector2(0.45, -0.25), Y0 + DEEP), hinge.call(Vector2(0.40, -0.25))]), PackedFloat32Array([0.018, 0.018]), GILT, 5)
	for q3: Vector2 in [Vector2(-0.50, 0.40), Vector2(0.50, 0.40), Vector2(-0.48, -1.80)]:      # three turned legs ...
		if q3.y < 0.0:
			continue
		lathe(Vector3(q3.x, -0.05, q3.y), PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.10), Vector2(0.035, 0.16), Vector2(0.055, 0.42), Vector2(0.09, 0.62), Vector2(0.05, 0.68), Vector2(0.08, 0.84)]), GILT, 8, WOOD, false, 1.1)
	lathe(Vector3(0.42, -0.05, -0.45), PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.10), Vector2(0.035, 0.16), Vector2(0.055, 0.42), Vector2(0.09, 0.62), Vector2(0.05, 0.68), Vector2(0.08, 0.84)]), GILT, 8, WOOD, false, 1.1)
	lathe(Vector3(-0.42, -0.04, -1.55), PackedVector2Array([Vector2(0.34, 0), Vector2(0.35, 0.10), Vector2(0.33, 0.10), Vector2(0.33, 0.66), Vector2(0.35, 0.66), Vector2(0.35, 0.76), Vector2(0, 0.77)]), "blue", 14, WOOD, false, 1.25)      # ... and a drum
	for k in 14:
		var a5 := TAU * float(k) / 14.0
		var a6 := TAU * (float(k) + 0.5) / 14.0
		limb(PackedVector3Array([Vector3(-0.42 + cos(a5) * 0.345, 0.07, -1.55 + sin(a5) * 0.345), Vector3(-0.42 + cos(a6) * 0.345, 0.62, -1.55 + sin(a6) * 0.345), Vector3(-0.42 + cos(a5 + TAU / 14.0) * 0.345, 0.07, -1.55 + sin(a5 + TAU / 14.0) * 0.345)]), PackedFloat32Array([0.01, 0.01, 0.01]), "white", 3)
	for x4: float in [-0.12, 0.12]:                          # pedals, poppies through them
		h_beam(Vector3(x4, 0.06, 0.30), Vector3(x4, 0.12, 0.62), 0.07, YELLOW)
	limb(PackedVector3Array([Vector3(0, 0.05, 0.25), Vector3(0, Y0, 0.15)]), PackedFloat32Array([0.03, 0.03]), GILT, 5)
	for k in 9:
		_h_poppy(Vector3(rr(-0.35, 0.35), 0, rr(0.35, 0.75)), rr(0.35, 0.7), 0.10)


## The border: poppies to a line as straight as a ruler, and beyond it only grass.
func _poppy_line() -> void:
	var roll := func(x: float, z: float) -> float:          # the field's own waves, still where he stands
		return 0.55 * sin(x * 0.33 + 0.6) * sin(z * 0.27 + 0.4) * smoothstep(2.0, 6.0, Vector2(x, z - 1.0).length()) + 0.02
	const NEAR_Z := 5.0
	const FAR_Z := -31.0
	for side: float in [-1.0, 1.0]:
		h_sheet(8, 26, func(u: float, w: float) -> Vector3:
			var x := side * 10.5 * u
			var z := lerpf(NEAR_Z, FAR_Z, w)
			if u > 0.95:
				x += rr(-0.6, 0.6)
			if (w < 0.01 or w > 0.99) and u > 0.05:
				z += rr(-0.8, 0.8)
			var edge := minf(minf(1.0, (1.0 - u) * 4.0), minf(w * 9.0, (1.0 - w) * 9.0))
			return on(x, z, 0.03 + maxf(float(roll.call(x, z)), -0.0) * edge * 1.0), func(m: Vector3, nm: Vector3, h: float) -> Color:
			var cc := col("grass", 0.3 + 0.3 * h, lerpf(0.62, 0.74, h))
			if side < 0.0:
				cc = col("grass", 0.3, 0.55).lerp(col("poppy", h, 0.75), lerpf(0.25, 0.75, 1.0 - smoothstep(-16.0, 2.0, m.z)) * lerpf(0.8, 1.0, h))
			cc = cc * lerpf(0.85, 1.05, nm.y)
			cc.a = 1.0
			return cc, side)
	for i in 2500:                                         # dense, right up to it, and not one over
		var t := r()
		var x2 := -0.10 - 10.0 * pow(r(), 1.25)
		var z2 := lerpf(NEAR_Z - 0.4, FAR_Z + 0.6, pow(t, 1.15))
		if x2 > -0.75 and z2 > -1.2:
			continue
		var h2 := maxf(float(roll.call(x2, z2)), 0.0)
		_h_poppy(on(x2, z2, h2 * minf((10.5 + x2) / 2.6, 1.0)), rr(0.42, 0.70), rr(0.12, 0.17))
	for i in 1500:
		var x3 := 0.12 + 10.0 * r()
		var z3 := rr(FAR_Z + 0.5, NEAR_Z - 0.3)
		if x3 < 0.75 and z3 > -1.2:
			continue
		var o := on(x3, z3, maxf(float(roll.call(x3, z3)), 0.0) * minf((10.5 - x3) / 2.6, 1.0))
		var c0 := col("grass", r(), 0.7)
		var c1 := col("grass", r(), 1.25)
		var a := r() * PI
		var w3 := Vector3(cos(a), 0, sin(a)) * 0.05
		tri(o - w3, o + w3, o + Vector3(rr(-0.12, 0.12), rr(0.22, 0.42), rr(-0.12, 0.12)), Vector3(0, 1, 0.4).normalized(), c0, c0, c1, Vector3(0, 0, 0.5), leaf_kind, Vector2(o.x, o.z), true)
	for i in 11:                                           # helmets, half sunk along it
		var z4 := -2.9 - 2.45 * float(i) + rr(-0.5, 0.5)
		var p := on(rr(0.12, 0.42), z4, maxf(float(roll.call(0.0, z4)), 0.0))
		_put(p, r() * TAU, _h_helmet.bind(rr(-0.5, 0.5)))
	var s := on(1.0, -2.0)                                  # the spade
	h_beam(s + Vector3(0, 0.25, 0), s + Vector3(0.10, 1.30, -0.05), 0.05, "wood", 1.25)
	h_beam(s + Vector3(-0.05, 1.32, -0.05), s + Vector3(0.25, 1.30, -0.05), 0.055, "wood", 1.25)
	h_poly(h_plane(s + Vector3(0.0, 0.10, 0.0), 0.15, -0.05), PackedVector2Array([Vector2(-0.15, 0.26), Vector2(0.15, 0.26), Vector2(0.15, -0.10), Vector2(0, -0.22), Vector2(-0.15, -0.10)]), STEEL, 1.7, false, true)
	mass(s + Vector3(0.35, 0.02, 0.05), Vector3(0.36, 0.14, 0.28), "earth", 0.35, 1.0, 0.0, 1.0, STONE, -0.2)


func _h_helmet(tilt: float) -> void:
	var b := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, tilt * 0.6)
	for j in 4:
		for i in 12:
			var e0 := PI * 0.5 * float(j) / 4.0
			var e1 := PI * 0.5 * float(j + 1) / 4.0
			var a0 := TAU * float(i) / 12.0
			var a1 := TAU * float(i + 1) / 12.0
			var q := func(a: float, e: float) -> Vector3: return b * Vector3(cos(a) * cos(e) * 0.25, sin(e) * 0.29 + 0.02, sin(a) * cos(e) * 0.31)
			quad(q.call(a0, e0), q.call(a1, e0), q.call(a1, e1), q.call(a0, e1), b * Vector3(cos(a0), e0 + 0.1, sin(a0)).normalized(), col("rust" if r() < 0.6 else "needle", r(), 1.35), STONE, false, true)
	for i in 14:                                           # its brim
		var a2 := TAU * float(i) / 14.0
		var a3 := TAU * float(i + 1) / 14.0
		quad(b * Vector3(cos(a2) * 0.25, 0.03, sin(a2) * 0.31), b * Vector3(cos(a3) * 0.25, 0.03, sin(a3) * 0.31), b * Vector3(cos(a3) * 0.36, -0.02, sin(a3) * 0.44), b * Vector3(cos(a2) * 0.36, -0.02, sin(a2) * 0.44), Vector3.UP, col("rust", r(), 1.5), STONE, false, true)


## Nineteen gourds with faces in a ring on the leaves, lit; he stands in the empty place, by the stool and the knife.
func _gourd_council() -> void:
	const CZ := -3.9
	const RAD := 3.9
	patch(0, CZ, 7.6, 6.6, "earth", 0.02, 4, 30, 0.12, 0.75)
	for i in 760:                                          # fallen leaves
		var a := r() * TAU
		var d := sqrt(r())
		var o := on(cos(a) * d * 7.6, CZ + sin(a) * d * 6.8, 0.05 + 0.05 * r())
		var role := "orange" if posmod(i, 3) != 0 else (GILT if posmod(i, 2) == 0 else "tile")
		var c0 := col(role, r(), 0.95)
		var f := Vector3(rr(-1, 1), rr(-0.1, 0.25), rr(-1, 1)).normalized() * rr(0.09, 0.16)
		var s := f.cross(Vector3.UP).normalized() * f.length() * 0.45
		quad(o - f, o + s, o + f, o - s, Vector3.UP, c0)
	for i in 19:
		var a2 := PI * 0.5 + 0.30 + (TAU - 0.60) * (float(i) + 0.5) / 19.0      # the gap is his
		var x := cos(a2) * RAD
		var z := CZ + sin(a2) * RAD
		var back := 0.5 - 0.5 * sin(a2)                       # those across from him sit higher, on stumps
		var seat := 0.0
		if posmod(i, 2) == 0 or back > 0.8:
			seat = 0.16 + 0.42 * back * rr(0.7, 1.2)
			_stump(on(x, z), 0.34, seat)
		var yaw := atan2(-cos(a2), -sin(a2))
		_put(on(x, z, seat + 0.0), yaw + rr(-0.12, 0.12), _h_gourd.bind(i, rr(0.34, 0.47)))
		if z < -2.0:
			_solid(on(x, z, 0.4), Vector3(0.7, 0.9, 0.7))
	# her place: a stool, a gourd with no face yet, a small bright knife
	var st := on(1.02, -0.35)
	for k in 3:
		var b := TAU * float(k) / 3.0
		h_beam(st + _ring_pt(b, 0.26), st + _ring_pt(b, 0.15) + Vector3(0, 0.42, 0), 0.06, "plank")
	lathe(st + Vector3(0, 0.42, 0), PackedVector2Array([Vector2(0, -0.04), Vector2(0.24, -0.04), Vector2(0.25, 0.03), Vector2(0, 0.04)]), "wood", 12, WOOD, false, 1.2)
	_put(on(-1.05, -0.5), 0.0, _h_gourd.bind(-1, 0.40))
	_put(st + Vector3(0.0, 0.475, 0.02), 0.7, func() -> void:
		h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(0.0, -0.028), Vector2(0.22, -0.02), Vector2(0.29, 0.03), Vector2(0.0, 0.03)]), "snow", 1.2)
		limb(PackedVector3Array([Vector3(-0.16, 0.01, 0), Vector3(0.0, 0.01, 0)]), PackedFloat32Array([0.022, 0.018]), "red", 5))
	for q: Array in [[-6.8, -6.6, 1.05], [6.6, -7.4, 1.15], [-1.2, -10.6, 1.25], [7.8, -1.6, 0.85], [-7.9, -1.2, 0.9]]:
		_tree(on(float(q[0]), float(q[1])), CROOKED, float(q[2]))
	for i in 5:                                            # a few lights hung where the branches would be
		var p := on([-3.6, 3.9, 0.6, -5.4, 5.2][i], [-9.2, -9.4, -9.9, -4.4, -4.8][i])
		_h_shroom_group(p)


func _h_shroom_group(p: Vector3) -> void:
	for k in 3:
		_mushroom(p + Vector3(rr(-0.3, 0.3), 0, rr(-0.3, 0.3)), rr(0.12, 0.3), rr(0.09, 0.17), "capbrown")


## A carved gourd that looks along +z. `who` 0..18: one of the friends, each with a face of its own; -1: the blank one.
func _h_gourd(who: int, s: float) -> void:
	var k := maxi(who, 0)
	var tall: float = [1.0, 0.78, 1.28, 0.9, 1.12, 0.70, 1.45][posmod(k * 3, 7)] if who >= 0 else 1.0
	var pear := (0.22 if posmod(k, 4) == 1 else 0.0)
	var wide := s * (1.0 if tall < 1.2 else 0.84)
	var high := s * 0.86 * tall
	var surf := func(a: float, y: float, lift: float) -> Vector3:      # a: 0 is its front, y: -1 .. 1
		var e := asin(clampf(y, -1.0, 1.0))
		var rad := pow(maxf(cos(e), 0.0), 0.72) * (1.0 - pear * y) * (1.0 + 0.055 * absf(cos(a * 5.0)) - 0.03) + lift
		return Vector3(sin(a) * wide * rad, high * (0.94 + y * 0.94), cos(a) * wide * rad)
	var skin := "gourd" if posmod(k, 5) != 3 else "orange"
	if who < 0:
		skin = "straw"
	h_sheet(20, 9, func(u: float, w: float) -> Vector3: return surf.call(TAU * u, lerpf(-1.0, 1.0, w), 0.0), func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var rib := absf(cos(atan2(mid.x, mid.z) * 5.0))
		return col(skin, 0.3 + 0.3 * h, lerpf(0.66, 1.1, nm.y * 0.5 + 0.5) * lerpf(0.80, 1.08, rib)), 1.0)
	limb(PackedVector3Array([Vector3(0, high * 1.82, 0), Vector3(0.03, high * 1.88 + s * 0.12, 0), Vector3(rr(-0.16, 0.16), high * 1.88 + s * 0.30, rr(-0.05, 0.05))]), PackedFloat32Array([0.075, 0.05, 0.035]), "moss", 6, 0.1)
	if who < 0:
		return
	var cut := func(pts: PackedVector2Array) -> void:        # an opening: a dark edge, and the flame behind it
		var m := Vector2.ZERO
		for q in pts:
			m += q
		m /= float(pts.size())
		var hot := col("flame", 0.1 + 0.8 * r(), 1.0)
		var rim := col("ember", 0.9, 0.85)
		for i in pts.size():
			var a := pts[i]
			var b := pts[posmod(i + 1, pts.size())]
			var o0 := m + (a - m) * 1.0 + (a - m).normalized() * 0.055
			var o1 := m + (b - m) * 1.0 + (b - m).normalized() * 0.055
			var nm := (surf.call(m.x, m.y, 0.0) as Vector3 - Vector3(0, high * 0.94, 0)).normalized()
			tri(surf.call(m.x, m.y, 0.035), surf.call(a.x, a.y, 0.035), surf.call(b.x, b.y, 0.035), nm, hot, rim, rim, Vector3.ZERO, STONE, Vector2.ZERO, false, true)
			quad(surf.call(a.x, a.y, 0.032), surf.call(b.x, b.y, 0.032), surf.call(o1.x, o1.y, 0.020), surf.call(o0.x, o0.y, 0.020), nm, col("tile", r(), 0.75))
	var ex := 0.42 + 0.06 * float(posmod(k, 3))
	var ey := 0.26 + 0.05 * float(posmod(k * 2, 3))
	for side: float in [-1.0, 1.0]:
		var es := 0.235 + 0.03 * float(posmod(k * 5, 4))
		if side > 0.0 and posmod(k, 6) == 4:                   # one always winks
			cut.call(PackedVector2Array([Vector2(ex - es, ey - 0.03), Vector2(ex, ey + 0.07), Vector2(ex + es, ey - 0.03), Vector2(ex, ey + 0.01)]))
			continue
		cut.call(_h_gourd_eye(posmod(k, 7), side, ex * side, ey, es))
	if posmod(k, 3) != 1:                                    # a nose
		cut.call(PackedVector2Array([Vector2(-0.07, -0.05), Vector2(0.07, -0.05), Vector2(0.0, 0.10)]) if posmod(k, 2) == 0 else PackedVector2Array([Vector2(-0.05, -0.02), Vector2(0, -0.08), Vector2(0.05, -0.02), Vector2(0, 0.10)]))
	_h_gourd_mouth(cut, posmod(k * 4 + 1, 9), 0.60 + 0.05 * float(posmod(k, 4)))


func _h_gourd_eye(kind: int, side: float, x: float, y: float, s: float) -> PackedVector2Array:
	if kind == 0:                                          # cross
		return PackedVector2Array([Vector2(x - side * s, y - 0.02), Vector2(x + side * s, y - 0.06), Vector2(x + side * s, y + 0.20)])
	if kind == 1:                                          # round, astonished
		return h_disc(s * 0.85, s * 1.05, 9, x, y + 0.04)
	if kind == 2:                                          # sad
		return PackedVector2Array([Vector2(x - side * s, y + 0.16), Vector2(x + side * s, y - 0.02), Vector2(x + side * s * 0.4, y - 0.12), Vector2(x - side * s, y - 0.06)])
	if kind == 3:                                          # laughing: an arch
		return PackedVector2Array([Vector2(x - s, y - 0.06), Vector2(x - s * 0.7, y + 0.10), Vector2(x, y + 0.17), Vector2(x + s * 0.7, y + 0.10), Vector2(x + s, y - 0.06), Vector2(x, y + 0.03)])
	if kind == 4:                                          # square
		return PackedVector2Array([Vector2(x - s * 0.8, y - 0.09), Vector2(x + s * 0.8, y - 0.09), Vector2(x + s * 0.8, y + 0.13), Vector2(x - s * 0.8, y + 0.13)])
	if kind == 5:                                          # a triangle
		return PackedVector2Array([Vector2(x - s, y - 0.09), Vector2(x + s, y - 0.09), Vector2(x, y + 0.20)])
	return PackedVector2Array([Vector2(x - s * 1.1, y), Vector2(x, y + 0.055), Vector2(x + s * 1.1, y), Vector2(x, y - 0.055)])      # narrowed


func _h_gourd_mouth(cut: Callable, kind: int, w: float) -> void:
	const N := 8
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in N + 1:
		var t := float(i) / float(N) * 2.0 - 1.0
		var bend := 0.0
		var open := 0.0
		if kind == 0 or kind == 5:                             # a wide grin
			bend = 0.22 * t * t
			open = 0.20 * (1.0 - t * t) + 0.02
		elif kind == 1:                                        # turned down
			bend = -0.20 * t * t
			open = 0.10 * (1.0 - t * t) + 0.03
		elif kind == 2:                                        # an O
			open = 0.30 * sqrt(maxf(1.0 - t * t, 0.0))
			bend = 0.0
		elif kind == 3:                                        # a zigzag, sewn up
			bend = 0.07 * (1.0 if posmod(i, 2) == 0 else -1.0)
			open = 0.075
		elif kind == 4:                                        # a smirk
			bend = 0.16 * t + 0.10 * t * t
			open = 0.09 * (1.0 - t * t) + 0.03
		elif kind == 6:                                        # shouting
			bend = 0.10 * t * t
			open = 0.34 * (1.0 - pow(absf(t), 3.0)) + 0.02
		else:                                                  # a thin line, and a thin smile
			bend = 0.02 if kind == 7 else 0.12 * t * t
			open = 0.06
		var x := t * w * (0.45 if kind == 2 else 1.0)
		var tooth := 0.45 if (kind == 0 or kind == 6 or kind == 5) and posmod(i + kind, 3) == 1 else 1.0
		top.append(Vector2(x, -0.33 + bend + open * 0.5 * tooth))
		low.append(Vector2(x, -0.33 + bend - open * 0.5 * (0.45 if kind == 5 and posmod(i, 3) == 0 else 1.0)))
	for i in N:
		cut.call(PackedVector2Array([low[i], low[i + 1], top[i + 1], top[i]]))


## A bent black cottage that has walked: it leans over the track to see who comes, its bird's feet tucked under the porch.
func _crooked_house() -> void:
	const CZ := -5.6
	var c := Vector3(0.3, maxf(gy(0.3, CZ), gy(0.3, CZ + 2.0)) + 0.95, CZ)
	# everything of it goes through this bend: it leans to him and to the left, more the higher
	var bent := func(q: Vector3) -> Vector3:
		var y := q.y
		var tw := 0.055 * y
		var p := Vector3(q.x * cos(tw) - q.z * sin(tw), y, q.x * sin(tw) + q.z * cos(tw))
		return c + p + Vector3(-0.055 * y * y + 0.10 * sin(y * 1.4), 0.10 * q.x * 0.5, 0.060 * y * y)
	var beam := func(a: Vector3, b: Vector3, w: float, role: String, tone: float) -> void:
		for k in 3:
			h_beam(bent.call(a.lerp(b, float(k) / 3.0)), bent.call(a.lerp(b, float(k + 1) / 3.0 + 0.01)), w, role, tone)
	const W := 1.75
	const D := 1.45
	const H := 2.35
	for side in 4:                                         # walls of black boards
		var from: Vector3 = [Vector3(-W, 0, D), Vector3(W, 0, D), Vector3(W, 0, -D), Vector3(-W, 0, -D)][side]
		var to: Vector3 = [Vector3(W, 0, D), Vector3(W, 0, -D), Vector3(-W, 0, -D), Vector3(-W, 0, D)][side]
		var boards := 11 if posmod(side, 2) == 0 else 9
		for i in boards:
			var a := from.lerp(to, float(i) / float(boards))
			var b := from.lerp(to, float(i + 1) / float(boards))
			var tone := rr(0.95, 1.7)
			var cc := col("tar" if posmod(i, 4) != 1 else "char", r(), tone)
			var topa := H + (1.75 * (1.0 - absf(lerpf(-1.0, 1.0, float(i) / float(boards)))) if posmod(side, 2) == 0 else 0.0)
			var topb := H + (1.75 * (1.0 - absf(lerpf(-1.0, 1.0, float(i + 1) / float(boards)))) if posmod(side, 2) == 0 else 0.0)
			for k in 4:
				var y0 := float(k) / 4.0
				var y1 := float(k + 1) / 4.0
				var out := Vector3(a.z - b.z, 0, b.x - a.x)
				if out.dot(a + b) < 0.0:
					out = -out
				quad(bent.call(a + Vector3(0, topa * y0, 0)), bent.call(b + Vector3(0, topb * y0, 0)), bent.call(b + Vector3(0, topb * y1, 0)), bent.call(a + Vector3(0, topa * y1, 0)), out.normalized(), cc, WOOD, false, true)
	for x: float in [-W, W]:
		for z: float in [-D, D]:
			beam.call(Vector3(x, -0.1, z), Vector3(x, H, z), 0.24, "plank", 0.95)
	beam.call(Vector3(-W - 0.1, 0.05, D + 0.03), Vector3(W + 0.1, 0.05, D + 0.03), 0.24, "plank", 0.9)
	beam.call(Vector3(-W - 0.1, H, D + 0.05), Vector3(W + 0.1, H, D + 0.05), 0.20, "plank", 1.0)
	beam.call(Vector3(W * 0.95, 0.1, D + 0.06), Vector3(0.35, H, D + 0.06), 0.13, "plank", 1.0)
	for s: float in [-1.0, 1.0]:                           # the roof: steep, and its peak nods
		for part in 5:
			var t0 := float(part) / 5.0
			var t1 := float(part + 1) / 5.0
			var e0 := Vector3(s * lerpf(W + 0.62, 0.0, t0), lerpf(H - 0.55, H + 2.15, pow(t0, 1.25)), 0)
			var e1 := Vector3(s * lerpf(W + 0.62, 0.0, t1), lerpf(H - 0.55, H + 2.15, pow(t1, 1.25)), 0)
			var f0 := Vector3(0, 0, D + 0.55 + 0.35 * t0)
			var f1 := Vector3(0, 0, D + 0.55 + 0.35 * t1)
			var k0 := Vector3(0, 0, -D - 0.4)
			h_shingles(bent.call(e0 + f0), bent.call(e0 + k0), bent.call(e1 + k0), bent.call(e1 + f1), 2, 0.33, "cinder" if posmod(part, 2) == 0 else "ash", rr(1.0, 1.3), 0.12)
			quad(bent.call(e0 + f0), bent.call(e0 + k0), bent.call(e1 + k0), bent.call(e1 + f1), Vector3(-s, -0.7, 0).normalized(), col("tar", 0.3, 0.8), WOOD)
			h_beam(bent.call(e0 + f0), bent.call(e1 + f1), 0.17, "plank", 1.15)
	# the eye: a round window, lit, with a lid of shingle over it and a sill like a bag under it
	var eye_at := func(q: Vector2, lift: float) -> Vector3: return bent.call(Vector3(0.05 + q.x, 2.55 + q.y, D + lift))
	for i in 16:
		var a0 := TAU * float(i) / 16.0
		var a1 := TAU * float(i + 1) / 16.0
		var hot := col("flame", 0.0, 1.0)
		var edge := col("ember", 0.4, 1.0)
		tri(eye_at.call(Vector2.ZERO, 0.05), eye_at.call(Vector2(cos(a0), sin(a0)) * 0.50, 0.05), eye_at.call(Vector2(cos(a1), sin(a1)) * 0.50, 0.05), Vector3.BACK, hot, edge, edge, Vector3.ZERO, STONE, Vector2.ZERO, false, true)
		h_beam(eye_at.call(Vector2(cos(a0), sin(a0)) * 0.55, 0.08), eye_at.call(Vector2(cos(a1), sin(a1)) * 0.55, 0.08), 0.12, "plank", 1.35)
		if i < 8:
			h_beam(eye_at.call(Vector2(cos(a0) * 0.74, sin(a0) * 0.70 + 0.08), 0.16), eye_at.call(Vector2(cos(a1) * 0.74, sin(a1) * 0.70 + 0.08), 0.16), 0.17, "cinder", 1.5)
	h_beam(eye_at.call(Vector2(0, -0.5), 0.09), eye_at.call(Vector2(0, 0.5), 0.09), 0.055, "tar", 1.0)
	h_beam(eye_at.call(Vector2(-0.5, 0.02), 0.09), eye_at.call(Vector2(0.5, 0.02), 0.09), 0.055, "tar", 1.0)
	# the door, under a little porch
	var door := PackedVector2Array([Vector2(-1.15, 0.12), Vector2(-0.35, 0.12), Vector2(-0.35, 1.45), Vector2(-0.52, 1.68), Vector2(-0.75, 1.76), Vector2(-0.98, 1.68), Vector2(-1.15, 1.45)])
	var dm: Vector3 = bent.call(Vector3(-0.75, 0.9, D + 0.05))
	for i in door.size():
		var p0 := door[i]
		var p1 := door[posmod(i + 1, door.size())]
		var cd := col("cloth", 0.4, 0.9)
		tri(dm, bent.call(Vector3(p0.x, p0.y, D + 0.05)), bent.call(Vector3(p1.x, p1.y, D + 0.05)), Vector3.BACK, cd, cd, cd, Vector3.ZERO, WOOD, Vector2.ZERO)
		h_beam(bent.call(Vector3(p0.x, p0.y, D + 0.07)), bent.call(Vector3(p1.x, p1.y, D + 0.07)), 0.12, "plank", 1.2)
	mass(bent.call(Vector3(-0.46, 0.9, D + 0.12)), Vector3(0.05, 0.05, 0.05), YELLOW, 0.0, 1.2, 0.0, 1.0, STONE)
	for i in 6:                                            # the porch: a tongue of boards, a roof on two sticks
		h_beam(bent.call(Vector3(-1.45 + 0.27 * float(i), 0.0, D)), bent.call(Vector3(-1.45 + 0.27 * float(i), -0.05, D + 1.05)), 0.21, "plank", rr(0.8, 1.2))
	for x2: float in [-1.5, 0.0]:
		h_beam(bent.call(Vector3(x2, 0, D + 1.0)), bent.call(Vector3(x2 + 0.05, 1.78, D + 0.85)), 0.11, "plank", 1.0)
	h_shingles(bent.call(Vector3(-1.75, 1.62, D + 1.25)), bent.call(Vector3(0.25, 1.70, D + 1.25)), bent.call(Vector3(0.15, 2.02, D + 0.05)), bent.call(Vector3(-1.65, 2.02, D + 0.05)), 4, 0.3, "ash", 1.2, 0.15)
	for i in 3:
		h_beam(c + Vector3(-1.2, -0.28 - 0.27 * float(i), D + 1.30 + 0.24 * float(i)), c + Vector3(-0.25, -0.25 - 0.27 * float(i), D + 1.30 + 0.24 * float(i)), 0.20, "plank", 0.9)
	# its feet: a hen's, made of root
	for s2: float in [-1.0, 1.0]:
		for z3: float in [0.75, -0.95]:
			var hip := c + Vector3(1.15 * s2, 0.05, z3)
			var heel := on(c.x + 1.42 * s2, CZ + z3 - 0.35, 0.62)
			var ball := on(c.x + 1.35 * s2, CZ + z3 + 0.25, 0.20)
			limb(PackedVector3Array([hip, hip + Vector3(0.22 * s2, -0.12, 0.35), heel, ball]), PackedFloat32Array([0.30, 0.24, 0.15, 0.17]), "bark", 7, 0.25, 0.2)
			for k in 4:
				var a3: float = [0.55, 0.0, -0.55, PI][k]
				var dir := Vector3(sin(a3), 0, cos(a3))
				var l := 0.95 if k < 3 else 0.5
				var kn := ball + dir * l * 0.5 + Vector3(0, 0.12, 0)
				var tip := ball + dir * l
				tip.y = gy(tip.x, tip.z) + 0.03
				limb(PackedVector3Array([ball, kn, tip]), PackedFloat32Array([0.13, 0.105, 0.075]), "bark", 6, 0.2, 0.1)
				limb(PackedVector3Array([tip, tip + dir * 0.20 + Vector3(0, 0.03, 0), tip + dir * 0.34 - Vector3(0, 0.08, 0)]), PackedFloat32Array([0.07, 0.045, 0.006]), "bone", 5)
	_solid(c + Vector3(0, 0.9, 0), Vector3(3.8, 3.8, 3.3))
	# a crooked chimney, and what it asks
	var ch0: Vector3 = bent.call(Vector3(0.95, H + 0.6, -0.4))
	for k in 6:
		_block(ch0 + Vector3(0.05 * float(k) - 0.02 * float(k * k), 0.33 * float(k), 0.04 * float(k)), Vector3(0.52 - 0.02 * float(k), 0.36, 0.52), 0.18 * float(k), "stone", 0.2, -0.05 * float(k))
	var top := ch0 + Vector3(-0.2, 2.15, 0.2)
	for k in 26:                                           # the smoke: a question mark
		var t := float(k) / 25.0
		var q := Vector2.ZERO
		if k < 3:
			q = Vector2(0.0, 0.10 + 0.0 * t)
			if k > 0:
				continue
		elif k < 7:
			q = Vector2(0.0, 0.62 + 0.18 * float(k - 3))
		else:
			var a4 := lerpf(-1.15, PI + 0.25, float(k - 7) / 18.0)
			q = Vector2(0.0, 2.12) + Vector2(cos(a4) * 0.72, sin(a4) * 0.72 + 0.05)
		mass(top + Vector3(q.x, q.y, 0.05 * sin(t * 9.0)), Vector3(0.20, 0.20, 0.18) * (0.85 + 0.35 * r()) * (1.25 if k == 0 else 1.0), PALE, 0.25, 0.95, 0.3, 1.0, STONE)
	# where it came from: furrows in the leaves, and the gap in the trees
	for s3: float in [-1.0, 1.0]:
		for w3: float in [-0.28, 0.0, 0.28]:
			h_path(PackedVector2Array([Vector2(c.x + 1.35 * s3 + w3, CZ - 1.0), Vector2(c.x + 1.2 * s3 + w3 + 0.9, CZ - 5.0), Vector2(c.x + 1.3 * s3 + w3 * 0.8 + 0.4, CZ - 11.0)]), 0.17, "mud", 0.05, 0.75)
	h_path(PackedVector2Array([Vector2(0.0, 6.0), Vector2(0.0, 0.0), Vector2(0.5, -6.0), Vector2(1.4, -10.6), Vector2(0.8, -17.0)]), 3.6, "earth", 0.025, 0.85)
	for i in 620:
		var x5 := rr(-7.0, 7.0)
		var z5 := rr(-16.0, 4.5)
		var o5 := on(x5, z5, 0.06 + 0.04 * r())
		var f5 := Vector3(rr(-1, 1), rr(-0.1, 0.2), rr(-1, 1)).normalized() * rr(0.08, 0.15)
		var s5 := f5.cross(Vector3.UP).normalized() * f5.length() * 0.45
		quad(o5 - f5, o5 + s5, o5 + f5, o5 - s5, Vector3.UP, col(["orange", GILT, "tile", "needle"][posmod(i, 4)], r(), 0.85))
	for q6: Array in [[-3.4, -15.0, 1.15], [5.2, -15.4, 1.2], [-6.2, -9.0, 1.0], [7.4, -8.4, 1.05], [-7.2, -1.8, 0.8]]:
		_tree(on(float(q6[0]), float(q6[1])), CROOKED, float(q6[2]))


## The green rays over the harp: only after dark (ScenicView shows them then).
func h_veil() -> void:
	for i in 110:                                          # what it answers: a veil of green rays over it, seen when it is dark
		var t2 := float(i) / 109.0
		var x := lerpf(-9.5, 9.5, t2) + rr(-0.12, 0.12)
		var z := -9.0 + 2.2 * sin(t2 * 8.0) + 0.7 * sin(t2 * 23.0)
		var y := 7.0 + 1.6 * sin(t2 * 6.0 + 1.0)
		var l2 := (3.0 + 2.6 * h_noise(Vector3(t2 * 14.0, 2, 2))) * rr(0.55, 1.2) * smoothstep(0.0, 0.12, t2) * (1.0 - smoothstep(0.88, 1.0, t2))
		var base2 := on(x, z, y)
		var c0 := col("tealglow" if posmod(i, 7) == 0 else "wisp", r(), 0.95)
		var c1 := col("ice", r(), 0.9)
		tri(base2 - Vector3(0.055, 0, 0), base2 + Vector3(0.055, 0, 0), base2 + Vector3(0.1, l2 + 0.1, -0.3), Vector3.BACK, c0, c0, c1, Vector3.ZERO, GLOWS, Vector2.ZERO, true)
