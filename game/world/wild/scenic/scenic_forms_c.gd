extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, third hand (pine_upland to witchwood): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["silt_library", "ship_of_birds", "salt_widow", "judges_baobab", "elephants_road", "staircase_house", "sky_drum", "sauna_for_the_dead",  # theme-lint: ok (place ids of data/surfacing/scenic.json)
	"wolf_mother", "horse_poles", "glow_stair", "slow_drop", "piano_field", "poppy_line"]  # theme-lint: ok (place ids of data/surfacing/scenic.json)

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
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_sheet:22")
	for j in nv + 1:
		for i in nu + 1:
			var q: Vector3 = pos.call(float(i) / float(nu), float(j) / float(nv))
			pts.append(q)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_sheet:26")
	var w := nu + 1
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_sheet:27")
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
	var zzt := Time.get_ticks_usec()
	var nm := (b - a).cross(d - a) * side
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:43")
	if nm.length() < 1e-7:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:45")
	nm = nm.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:46")
	var cc: Color = shade.call((a + b + d) / 3.0, nm, VoxelVolume.hash3(k, sd, 77))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:47")
	if cc.a <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:49")
	var lit := cc.a > 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:50")
	cc.a = minf(cc.a, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_facet:51")
	tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, false, lit)


## Smooth chance in space, 0..1.
func h_noise(q: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var f := q.floor()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:57")
	var t := q - f
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:58")
	t = t * t * (Vector3(3, 3, 3) - 2.0 * t)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:59")
	var x := int(f.x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:60")
	var y := int(f.y)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:61")
	var z := int(f.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:62")
	var o := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:63")
	for k in 2:
		var a := lerpf(VoxelVolume.hash3(x, y, z + k), VoxelVolume.hash3(x + 1, y, z + k), t.x)
		var b := lerpf(VoxelVolume.hash3(x, y + 1, z + k), VoxelVolume.hash3(x + 1, y + 1, z + k), t.x)
		o.append(lerpf(a, b, t.y))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_noise:67")
	return lerpf(o[0], o[1], t.z)


## The usual shade of a skin: one role, light above and dark below, `cap` on what lies level.
func h_plain(role: String, tone := 1.0, cap := "", cap_t := 0.7) -> Callable:
	var zzt := Time.get_ticks_usec()
	return func(_mid: Vector3, nm: Vector3, h: float) -> Color:
		var cc := col(cap if cap != "" and nm.y > cap_t else role, h, tone * lerpf(0.72, 1.12, nm.y * 0.5 + 0.5))
		cc.a = lerpf(0.6, 1.0, nm.y * 0.5 + 0.5)
		return cc


## Rock in beds: a role to every `step` metres of height, the beds wandering a little.
func h_banded(roles: PackedStringArray, step: float, tone := 1.0, wander := 0.6) -> Callable:
	var zzt := Time.get_ticks_usec()
	return func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var y := mid.y + wander * (h_noise(mid * 0.35) - 0.5) * 2.0
		var k := int(floor(y / step))
		var role := roles[posmod(int(VoxelVolume.hash3(k, 5, 19) * 97.0), roles.size())]
		var cc := col(role, h, tone * lerpf(0.74, 1.12, nm.y * 0.5 + 0.5) * (0.88 + 0.2 * VoxelVolume.hash3(k, 9, 3)))
		cc.a = lerpf(0.62, 1.0, nm.y * 0.5 + 0.5)
		return cc


## A flat shape in the plane of `t` (its x, y; it looks along z), a fan round its own middle.
func h_poly(t: Transform3D, pts: PackedVector2Array, role: String, tone := 1.0, lit := false, both := false, kind := STONE) -> void:
	var zzt := Time.get_ticks_usec()
	var m := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:92")
	for q in pts:
		m += q
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:94")
	m /= float(pts.size())
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:95")
	var nm := t.basis.z.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:96")
	var ce := t * Vector3(m.x, m.y, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:97")
	var cc := col(role, r(), tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:98")
	cc.a = 0.95
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_poly:99")
	for i in pts.size():
		var a := pts[i]
		var b := pts[posmod(i + 1, pts.size())]
		tri(ce, t * Vector3(a.x, a.y, 0), t * Vector3(b.x, b.y, 0), nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


func h_disc(rx: float, ry: float, sides := 12, ox := 0.0, oy := 0.0) -> PackedVector2Array:
	var zzt := Time.get_ticks_usec()
	var o := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_disc:107")
	for i in sides:
		var a := TAU * float(i) / float(sides)
		o.append(Vector2(ox + cos(a) * rx, oy + sin(a) * ry))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_disc:110")
	return o


## A stroke in the plane of `t`.
func h_stroke(t: Transform3D, a: Vector2, b: Vector2, w: float, role: String, tone := 1.0, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	var s := (b - a).orthogonal().normalized() * w * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_stroke:116")
	h_poly(t, PackedVector2Array([a - s, b - s, b + s, a + s]), role, tone, lit)


func h_plane(at: Vector3, yaw := 0.0, lean := 0.0) -> Transform3D:
	var zzt := Time.get_ticks_usec()
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), at)


## Blades: cheap grass, two triangles a blade. `keep` (x, z) -> bool leaves places out.
func h_blades(x: float, z: float, rx: float, rz: float, count: int, role: String, high: float, w := 0.05, keep := Callable(), tone := 1.0, square := false) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var fine := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_path:145")
	for i in pts.size() - 1:
		var k := maxi(1, int(pts[i].distance_to(pts[i + 1]) / step))
		for j in k:
			fine.append(pts[i].lerp(pts[i + 1], float(j) / float(k)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_path:149")
	fine.append(pts[pts.size() - 1])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_path:150")
	var rows: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_path:151")
	for i in fine.size():
		var d := (fine[mini(i + 1, fine.size() - 1)] - fine[maxi(i - 1, 0)]).normalized().orthogonal()
		var row := PackedVector3Array()
		for k in 5:
			var s := (float(k) - 2.0) * 0.5
			var edge := absf(s) > 0.9
			var q := fine[i] + d * w * 0.5 * s * (rr(0.8, 1.15) if edge else 1.0)
			row.append(on(q.x, q.y, 0.004 if edge else lift))
		rows.append(row)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_path:160")
	for i in rows.size() - 1:
		for k in 4:
			var cc := col(role, r(), tone * rr(0.94, 1.06)).lerp(col(role, 0.5, tone), 0.5)
			cc.a = 1.0
			quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, cc)


func h_water(a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var m := (a + b + d + e) * 0.25
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_water:169")
	for q: Vector3 in [m, a, b, m, b, d, m, d, e, m, e, a]:
		still.append(q.rotated(Vector3.UP, turn_y) + org)


## Water that lies level whatever the slope: a pool with a shore of its own shape, within a bank of `role`. Gives back the
## height of the water. `wild`: how far the shore wanders from the oval.
func h_basin(x: float, z: float, rx: float, rz: float, role: String, bank := 1.0, crest := 0.10, tone := 1.0, wild := 0.10) -> float:
	var zzt := Time.get_ticks_usec()
	const N := 36
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:177")
	var ph := VoxelVolume.hash3(int(x * 9.0), int(z * 9.0), sd) * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:178")
	var shore := func(a: float) -> float:
		return 1.0 + wild * (0.6 * sin(2.0 * a + ph) + 0.7 * sin(3.0 * a + ph * 2.3) + 0.35 * sin(7.0 * a + ph) + 0.2 * sin(11.0 * a)) - wild * 0.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:180")
	var top := gy(x, z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:181")
	for i in 12:
		var a := TAU * float(i) / 12.0
		top = maxf(top, gy(x + cos(a) * rx, z + sin(a) * rz))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:184")
	top += 0.06
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:185")
	for i in N:
		var a0 := TAU * float(i) / float(N)
		var a1 := TAU * float(posmod(i + 1, N)) / float(N)
		var k0: float = shore.call(a0)
		var k1: float = shore.call(a1)
		for q: Vector3 in [Vector3(x, top, z), Vector3(x + cos(a0) * rx * k0, top, z + sin(a0) * rz * k0), Vector3(x + cos(a1) * rx * k1, top, z + sin(a1) * rz * k1)]:
			still.append(q.rotated(Vector3.UP, turn_y) + org)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:192")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:204")
	h_sheet(N, 3, ring, h_plain(role, tone))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_basin:205")
	return top


## A small bird on the wing: two bent wings and a forked tail.
func h_flying(at: Vector3, yaw: float, span: float, role: String, belly := "", tail := true, lift := 0.25) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var f := Vector3(sin(yaw), 0, cos(yaw))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:230")
	var side := Vector3(f.z, 0, -f.x) * s * 0.17
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:231")
	var ce := at + Vector3(0, s * 0.46, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:232")
	var nose := ce + f * s * 0.26 + Vector3(0, s * 0.10, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:233")
	var tail := ce - f * s * 0.42 + Vector3(0, s * 0.03, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:234")
	var top := ce + Vector3(0, s * 0.19, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:235")
	var low := ce - Vector3(0, s * 0.17, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:236")
	var cb := col(back, r(), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:237")
	var cw := col(role, r(), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:238")
	for k: float in [-1.0, 1.0]:
		var q := ce + side * k
		var o := side.normalized() * k
		tri(nose, top, q, (o + Vector3.UP + f).normalized(), cb, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(tail, top, q, (o + Vector3.UP - f).normalized(), cb, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(nose, low, q, (o + f).normalized(), cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(tail, low, q, (o - f).normalized(), cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:245")
	var head := nose + f * s * 0.10 + Vector3(0, s * 0.26, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:246")
	tri(nose - Vector3(0, s * 0.12, 0), top, head, side.normalized(), cw, cb, cb, Vector3.ZERO, STONE, Vector2.ZERO, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:247")
	tri(nose - side * 0.6, nose + side * 0.6, head, f, cw, cw, cw, Vector3.ZERO, STONE, Vector2.ZERO, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:248")
	var ck := col("beak", r(), 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:249")
	tri(head - Vector3(0, s * 0.05, 0), head + Vector3(0, s * 0.03, 0), head + f * s * 0.27 - Vector3(0, s * 0.05, 0), side.normalized(), ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_wader:250")
	tri(low - side * 0.25, low + side * 0.25, at, f, ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO, true)


func h_ladder(a: Vector3, b: Vector3, across: Vector3, rungs: int, rad := 0.035, role := "wood") -> void:
	var zzt := Time.get_ticks_usec()
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([a + across * 0.5 * s, b + across * 0.42 * s]), PackedFloat32Array([rad, rad * 0.9]), role, 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_ladder:256")
	for k in rungs:
		var t := (float(k) + 0.6) / (float(rungs) + 0.2)
		var o := a.lerp(b, t)
		limb(PackedVector3Array([o - across * 0.52, o + across * 0.52]), PackedFloat32Array([rad * 0.7, rad * 0.7]), role, 4)


## A straight timber of square cut from a to b.
func h_beam(a: Vector3, b: Vector3, w: float, role: String, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var d := (b - a).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_beam:265")
	var s := d.cross(Vector3.BACK if absf(d.z) < 0.8 else Vector3.UP).normalized() * w * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_beam:266")
	var u := d.cross(s).normalized() * w * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_beam:267")
	for q: Array in [[s, u], [-s, u], [u, s], [-u, s]]:
		var o: Vector3 = q[0]
		var e: Vector3 = q[1]
		var nm := o.normalized()
		var cc := col(role, r(), tone * lerpf(0.75, 1.1, nm.y * 0.5 + 0.5))
		cc.a = 0.9
		quad(a + o - e, a + o + e, b + o + e, b + o - e, nm, cc, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_beam:274")
	for e2: float in [0.0, 1.0]:
		var ce := a.lerp(b, e2)
		var cc2 := col(role, r(), tone * 1.15)
		quad(ce - s - u, ce + s - u, ce + s + u, ce - s + u, d * (e2 * 2.0 - 1.0), cc2, WOOD)


## A slope of shingles from the eave (a, b) up to the ridge (e, d), in courses that overlap.
func h_shingles(a: Vector3, b: Vector3, d: Vector3, e: Vector3, courses: int, wide: float, role: String, tone := 1.0, moss := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	var nm := (b - a).cross(e - a).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_shingles:283")
	if nm.y < 0.0:
		nm = -nm
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_shingles:285")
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

func _h_papyrus(o: Vector3, h: float) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	const L := 14.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:329")
	var y := maxf(gy(0, -5.0), maxf(gy(-7.0, -4.0), gy(7.0, -4.0))) + 0.30
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:330")
	var bank := func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var d := [1.0, 0.86, 0.0][int(roundf(w * 2.0))] as float
		var px := cos(a) * 10.4 * d * (1.0 + 0.08 * sin(a * 5.0))
		var pz := -5.6 + sin(a) * 4.9 * d * (1.0 + 0.10 * sin(a * 4.0 + 1.0))
		return Vector3(px, (gy(px, pz) - 0.05) if d > 0.95 else y, pz)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:336")
	h_sheet(30, 2, bank, h_plain("silt", 0.95), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:337")
	_solid(Vector3(0, y - 0.35, -5.9), Vector3(17.0, 0.7, 6.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:338")
	var o := Vector3(0, y, -6.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:339")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:356")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:370")
	for i in 90:                                           # its ragged eave
		var ex := rr(-L * 0.5 - 0.5, L * 0.5 + 0.5)
		leaf(o + Vector3(ex, 3.35 + rr(-0.05, 0.15), 2.55), Vector3(rr(-0.2, 0.2), -0.9, 0.55), rr(0.35, 0.65), 0.10, Vector3(0, 0.5, 1), col("thatch", r(), 0.8), col("hay", r(), 1.0), 0.3)
	# the shelves: twelve tiers. The lowest is half gone.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:374")
	box(o + Vector3(0, 1.75, -1.72), Vector3(L - 0.7, 3.9, 0.10), "silt", 0.0, 0.0, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:375")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:385")
	for i in 15:
		var x4 := rr(-L * 0.5 + 0.8, L * 0.5 - 0.8)
		if sin(x4 * 1.3) > -0.3:
			mass(o + Vector3(x4, 0.04, -1.0 + rr(-0.15, 0.2)), Vector3(rr(0.3, 0.65), rr(0.12, 0.24), rr(0.25, 0.4)), "mud", 0.25, 1.35, 0.0, 1.0, STONE, -0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:389")
	_solid(o + Vector3(0, 1.75, -1.4), Vector3(L - 0.7, 3.5, 0.8))
	# the trough, the pens, a letter begun
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:391")
	_put(Vector3(2.5, y, -2.7), 0.12, func() -> void:
		for s: float in [-1.0, 1.0]:
			box(Vector3(0, 0.30, 0.30 * s), Vector3(1.8, 0.5, 0.09), "plank")
			box(Vector3(0.9 * s, 0.30, 0), Vector3(0.09, 0.5, 0.68), "plank")
		box(Vector3(0, 0.38, 0), Vector3(1.72, 0.05, 0.52), "mud", 0.0, 0.0, 0.0, 1.5, STONE)
		for k in 6:
			limb(PackedVector3Array([Vector3(-0.7 + 0.1 * float(k), 0.4, 0.05), Vector3(-0.78 + 0.13 * float(k), 0.95 + 0.05 * float(posmod(k, 3)), -0.12)]), PackedFloat32Array([0.018, 0.012]), "hay", 4)
		_put(Vector3(0.45, 0.60, 0.26), 0.0, func() -> void: _h_tablet(Vector3.ZERO, 0.42, 0.30, "clay")))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:399")
	_solid(Vector3(2.5, y + 0.3, -2.7), Vector3(1.9, 0.6, 0.75), 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:400")
	box(Vector3(-2.6, y + 0.22, -2.7), Vector3(1.5, 0.44, 0.4), "reed", -0.1)
	# green channels round about
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:402")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _silt_library:413")
	h_blades(0, -4.6, 13.0, 6.0, 420, "grass", 0.5, 0.035, func(x: float, z: float) -> bool: return Vector2(x / 11.4, (z + 5.6) / 5.9).length() > 1.0 and absf(x) < 9.6 and (absf(x) > 1.6))


## A brick of river mud somebody wrote on: a line or two of signs pressed in with a reed.
func _h_tablet(o: Vector3, w: float, h: float, role: String) -> void:
	var zzt := Time.get_ticks_usec()
	var tone := rr(1.6, 2.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:419")
	var tilt := rr(-0.03, 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:420")
	var cc := col(role, r(), tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:421")
	cc.a = 0.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:422")
	var x := Vector3(w * 0.5, tilt * w, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:423")
	var up := Vector3(0, h, -0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:424")
	quad(o - x, o + x, o + x + up, o - x + up, Vector3(0, 0.1, 1).normalized(), cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:425")
	var ct := col(role, r(), tone * 1.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:426")
	quad(o - x + up, o + x + up, o + x * 0.96 + up + Vector3(0, 0, -0.2), o - x * 0.96 + up + Vector3(0, 0, -0.2), Vector3.UP, ct)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:427")
	for s: float in [-1.0, 1.0]:
		quad(o + x * s, o + x * s + up, o + x * s + up + Vector3(0, 0, -0.2), o + x * s + Vector3(0, 0, -0.2), Vector3(s, 0, 0), Color(cc.r * 0.7, cc.g * 0.7, cc.b * 0.7, 0.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:429")
	var ck := col("mud", r(), 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_tablet:430")
	for k in 5:
		var q := o + up * (0.72 if k < 3 else 0.32) + Vector3(w * (-0.30 + 0.28 * float(posmod(k, 3))) + rr(-0.02, 0.02), 0, 0.012)
		var d := Vector3(rr(-0.05, 0.05), rr(-0.045, 0.045), 0)
		var e := Vector3(-d.y, d.x, 0).normalized() * 0.014
		tri(q - e, q + e, q + d + d.normalized() * 0.03, Vector3.BACK, ck, ck, ck, Vector3.ZERO, STONE, Vector2.ZERO)


## Sixteen ribs of a ship in the mud, and between them her cargo: birds, thousands, all talking.
func _ship_of_birds() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -8.6, 11.0, 11.0, "silt", 0.03, 5, 34, 0.12, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:440")
	patch(0.4, -8.6, 8.2, 9.2, "feather", 0.06, 4, 30, 0.2, 0.82)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:441")
	for q: Array in [[-5.6, -3.4, 2.4, 1.0], [6.4, -4.6, 1.9, 1.3], [-7.6, -11.4, 1.7, 2.0], [7.8, -11.0, 1.6, 2.2], [2.6, -1.0, 1.1, 0.45]]:
		h_basin(float(q[0]), float(q[1]), float(q[2]), float(q[3]), "feather", 0.5, 0.03, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:443")
	var base := gy(0, -8.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:444")
	const YAW := -1.02
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:445")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:484")
	_put(Vector3(0, base + 0.1, -8.8), YAW, func() -> void: mass(Vector3.ZERO, Vector3(6.9, 1.2, 2.1), "feather", 0.2, 0.7, 0.0, 1.0, STONE, -0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:485")
	for i in 34:                                           # some of it always in the air
		h_flying(Vector3(rr(-9.0, 9.5), base + rr(4.4, 9.5), rr(-15.0, -4.0)), rr(0, TAU), rr(0.55, 0.9), "featherwhite" if posmod(i, 3) != 0 else "cinder", "featherwhite", false, rr(0.0, 0.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:487")
	for i in 40:
		var fx := rr(-10.0, 10.0)
		var fz := rr(-1.8, 1.6)
		if absf(fx) > 1.5:
			h_wader(on(fx, fz, 0.05), rr(0, TAU), rr(0.38, 0.52), "featherwhite", "cinder" if posmod(i, 2) == 0 else "featherwhite")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _ship_of_birds:492")
	for i in 16:                                           # samphire, turning
		var a := TAU * float(i) / 16.0 + rr(-0.15, 0.15)
		if absf(angle_difference(a, PI * 0.5)) < 0.25:
			continue
		h_blades(cos(a) * 10.6, -8.6 + sin(a) * 10.4, 1.5, 0.9, 44, ["heather", "clothgreen", "rose", "heather"][posmod(i, 4)], 0.32, 0.055)


## A woman of white salt who looks down the road; behind her the pans, squares full of sky.
func _salt_widow() -> void:
	var zzt := Time.get_ticks_usec()
	var g0 := gy(0, -2.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:502")
	patch(0, -2.2, 3.4, 2.6, "salt", 0.05, 4, 26, 0.15, 0.92)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:503")
	_put(Vector3(0, g0, -2.3), 0.0, _h_widow)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:504")
	_solid(Vector3(0, g0 + 0.9, -2.3), Vector3(0.9, 1.8, 0.8))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:505")
	for i in 34:                                           # crystals at the hem, square as salt is
		var a := r() * TAU
		var d := rr(0.62, 1.25)
		var k := rr(0.05, 0.17) * (1.5 - d * 0.6)
		var q := on(cos(a) * d, -2.3 + sin(a) * d, k * 0.35)
		box(q, Vector3(k, k, k) * 1.3, "salt" if posmod(i, 5) != 0 else "ice", r() * TAU, rr(-0.5, 0.5), rr(-0.5, 0.5), 1.1, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:511")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:533")
	for q2: Vector3 in [Vector3(-4.9, 0.7, -3.7), Vector3(-6.2, 0.5, -3.3), Vector3(5.6, 0.6, -3.7)]:      # heaps, raked up
		mass(on(q2.x, q2.z, q2.y * 0.2), Vector3(q2.y * 1.15, q2.y * 1.1, q2.y * 1.1), "salt", 0.12, 1.0, 0.0, 1.0, STONE, -0.18)
		_solid(on(q2.x, q2.z, q2.y * 0.4), Vector3(q2.y * 1.6, q2.y, q2.y * 1.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:536")
	var rk := on(1.75, -2.5)                                # the rake beside her
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:537")
	h_beam(rk + Vector3(0.15, 0, 0.1), rk + Vector3(-0.18, 2.05, -0.12), 0.05, "wood", 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:538")
	h_beam(rk + Vector3(-0.62, 2.10, -0.05), rk + Vector3(0.26, 2.00, -0.20), 0.09, "wood", 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:539")
	for k in 7:
		h_beam(rk + Vector3(-0.56 + 0.125 * float(k), 2.10, -0.06), rk + Vector3(-0.54 + 0.125 * float(k), 2.28, 0.0), 0.032, "wood", 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:541")
	h_blades(-6.5, -2.2, 3.0, 1.6, 100, "heather", 0.3, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _salt_widow:542")
	h_blades(6.8, -2.0, 3.0, 1.6, 100, "clothgreen", 0.3, 0.05)


func _h_widow() -> void:
	var zzt := Time.get_ticks_usec()
	var skirt := func(u: float, w: float) -> Vector3:      # skirt and bodice in one skin, folds that die out at the waist
		var a := TAU * u
		var y := 1.42 * w
		var rad := lerpf(0.50, 0.17, pow(smoothstep(0.0, 0.70, w), 0.8)) + 0.075 * smoothstep(0.70, 0.90, w) - 0.10 * smoothstep(0.93, 1.0, w)
		rad += 0.05 * sin(a * 9.0 + 2.0 * w) * (1.0 - smoothstep(0.1, 0.62, w)) + 0.02 * (h_noise(Vector3(cos(a) * 4.0, y * 5.0, sin(a) * 4.0)) - 0.5)
		return Vector3(cos(a) * rad * 1.06, y, sin(a) * rad * lerpf(0.95, 0.74, w))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:552")
	h_sheet(36, 9, skirt, h_plain("salt", 1.0), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:553")
	limb(PackedVector3Array([Vector3(0, 1.36, 0), Vector3(0, 1.48, 0.01)]), PackedFloat32Array([0.075, 0.062]), "salt", 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:554")
	mass(Vector3(0, 1.60, 0.015), Vector3(0.105, 0.135, 0.115), "salt", 0.05, 1.0, 0.0, 1.0, STONE)       # no face any more
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:555")
	var scarf := func(u: float, w: float) -> Vector3:      # a kerchief, tied under the chin
		var a := PI * (-1.24 + 1.48 * u)
		var rad := 0.150 * sin(minf(w * 1.5, 1.0) * PI * 0.5) + 0.12 * smoothstep(0.62, 1.0, w)
		return Vector3(cos(a) * rad, 1.765 - 0.36 * w, sin(a) * rad * 1.08 - 0.012)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:559")
	h_sheet(14, 6, scarf, h_plain("snow", 0.95), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:560")
	h_sheet(14, 6, scarf, h_plain("salt", 0.7), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:561")
	for s: float in [-1.0, 1.0]:                           # shawl ends crossed on her breast
		limb(PackedVector3Array([Vector3(0.17 * s, 1.36, -0.02), Vector3(0.10 * s, 1.24, 0.13), Vector3(-0.07 * s, 1.02, 0.15)]), PackedFloat32Array([0.075, 0.06, 0.025]), "snow", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:563")
	limb(PackedVector3Array([Vector3(-0.19, 1.34, 0), Vector3(-0.31, 1.10, 0.02), Vector3(-0.22, 0.98, 0.20), Vector3(-0.10, 1.00, 0.26)]), PackedFloat32Array([0.065, 0.058, 0.042, 0.032]), "salt", 7, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:564")
	limb(PackedVector3Array([Vector3(0.19, 1.34, 0), Vector3(0.36, 1.36, 0.04), Vector3(0.50, 1.50, 0.10), Vector3(0.30, 1.62, 0.17), Vector3(0.13, 1.67, 0.19)]), PackedFloat32Array([0.065, 0.058, 0.052, 0.04, 0.03]), "salt", 7, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:565")
	h_poly(Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3(0.045, 1.655, 0.20)), PackedVector2Array([Vector2(-0.09, -0.05), Vector2(0.06, -0.07), Vector2(0.09, 0.03), Vector2(-0.07, 0.06)]), "salt", 1.0, false, true)   # her hand up against the light
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_widow:566")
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
	var zzt := Time.get_ticks_usec()
	const CZ := -7.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:579")
	var c := Vector3(0, gy(0, CZ), CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:580")
	const DOOR := 0.24                                       # half the door's width, as an angle
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:581")
	var lobes := func(a: float, y: float) -> float:
		var rad := lerpf(4.35, 2.9, smoothstep(1.0, 9.5, y)) + 0.9 * exp(-y * 0.9)
		rad *= 1.0 + 0.055 * sin(a * 7.0 + 0.8) + 0.035 * sin(a * 12.0 + y * 0.35) + 0.07 * (h_noise(Vector3(cos(a) * 2.5, y * 0.45, sin(a) * 2.5)) - 0.5)
		return rad * (1.0 - 0.72 * smoothstep(8.6, 10.6, y)) + 0.35 * exp(-pow(y - 7.6, 2.0) * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:585")
	var at_door := func(a: float, y: float) -> bool:
		return absf(angle_difference(a, PI * 0.5)) < DOOR and y < 2.25
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:587")
	var skin := func(u: float, w: float) -> Vector3:
		var a := PI * 0.5 + TAU * u + (0.0)
		var y := 10.6 * pow(w, 1.15)
		var rad: float = lobes.call(a, y)
		return c + Vector3(cos(a) * rad, y - (0.3 if w < 0.01 else 0.0), sin(a) * rad)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:592")
	h_sheet(60, 24, skin, func(mid: Vector3, nm: Vector3, h: float) -> Color:
		var q := mid - c
		if bool(at_door.call(atan2(q.z, q.x), q.y)):
			return Color(0, 0, 0, 0)
		var worn := smoothstep(0.55, 0.75, h_noise(q * 0.5 + Vector3(4, 0, 0)))
		var cc := col("fur", 0.2 + 0.45 * h, 1.45 * lerpf(0.78, 1.1, nm.y * 0.5 + 0.5)).lerp(col("clayrose", h, 0.9), 0.38 * worn)
		cc.a = 0.92
		return cc, -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:600")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:611")
	h_poly(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0.2, 6.6, -0.3)), h_disc(0.85, 0.7, 9), "white", 1.0, true)      # day, high up
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:612")
	patch(0, CZ, 3.4, 3.4, "clay", 0.05, 3, 24, 0.02, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:613")
	h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), c + Vector3(0.3, 0.09, 0.5)), h_disc(1.0, 0.8, 11), "cream", 1.0, true)     # ... and where it falls
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:614")
	for i in 26:                                           # the bench, polished
		var a := PI * 0.5 + DOOR * 1.6 + (TAU - DOOR * 3.2) * (float(i) + 0.5) / 26.0
		box(c + _ring_pt(a, 2.95) + Vector3(0, 0.24, 0), Vector3(0.72, 0.48, 0.78), "clay", -a, 0.0, 0.0, 1.35, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:617")
	lathe(c + Vector3(-0.35, 0.05, -0.2), PackedVector2Array([Vector2(0.18, 0), Vector2(0.40, 0.28), Vector2(0.46, 0.55), Vector2(0.36, 0.86), Vector2(0.19, 1.0), Vector2(0.25, 1.12), Vector2(0.16, 1.10)]), "tile", 14, STONE, false, 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:618")
	lathe(c + Vector3(-0.35, 0.05, -0.2), PackedVector2Array([Vector2(0.455, 0.58), Vector2(0.44, 0.66)]), "cream", 14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:619")
	_solid(c + Vector3(-0.35, 0.6, -0.2), Vector3(0.7, 1.1, 0.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:620")
	for i in 13:                                           # the wall a body feels: all but the door
		var a2 := PI * 0.5 + TAU * (float(i) + 1.0) / 14.0
		_solid(c + _ring_pt(a2, 3.85) + Vector3(0, 2.5, 0), Vector3(1.1, 5.0, 2.0), -a2)
	# the doorway: posts, lintel, reveals, and the door, open inwards
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:624")
	var out: float = lobes.call(PI * 0.5, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:625")
	for s: float in [-1.0, 1.0]:
		var p := c + Vector3(1.05 * s, 0, out - 0.05)
		h_beam(p - Vector3(0, 0.2, 0), p + Vector3(-0.06 * s, 2.35, -0.05), 0.34, "plank", 0.9)
		quad(p, p + Vector3(0, 2.4, 0), Vector3(p.x, c.y + 2.4, c.z + 3.0), Vector3(p.x, c.y, c.z + 3.0), Vector3(-s, 0, 0), col("clay", 0.4, 0.8), WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:629")
	h_beam(c + Vector3(-1.35, 2.42, out), c + Vector3(1.35, 2.36, out), 0.38, "plank", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:630")
	quad(c + Vector3(-1.05, 2.25, out), c + Vector3(1.05, 2.25, out), c + Vector3(1.05, 2.25, 3.0), c + Vector3(-1.05, 2.25, 3.0), Vector3.DOWN, col("clay", 0.2, 0.6), WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:631")
	for k in 5:
		box(c + Vector3(-0.98 - 0.20 * float(k), 1.08, out + 0.32 + 0.145 * float(k)), Vector3(0.24, 2.05, 0.08), "wood", -0.63, 0.0, 0.0, rr(0.95, 1.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:633")
	for y3: float in [0.45, 1.7]:
		h_beam(c + Vector3(-0.92, y3, out + 0.36), c + Vector3(-1.85, y3, out + 1.02), 0.10, "plank", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:635")
	_solid(c + Vector3(-1.38, 1.0, out + 0.62), Vector3(1.2, 2.0, 0.15), -0.63)
	# the crown: stubby arms, as if the roots were up there
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:637")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:655")
	for i in 16:                                           # bats, asleep like fruit too: under the lintel's brow and in the room
		var o := c + (Vector3(rr(-2.6, 2.6), rr(4.4, 5.4), rr(-1.8, 1.0)) if i < 9 else Vector3(-0.85 + 0.29 * float(i - 9), 2.24, out - 0.35 - 0.2 * float(posmod(i, 2))))
		if i < 9:
			o = c + _ring_pt(0.7 * float(i), 2.1) + Vector3(0, 5.6, 0)
		_h_bat(o, 0.30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:660")
	for i in 9:
		_h_bat(c + Vector3(cos(0.35 * float(i) + 0.2) * 3.6, 9.35 + 0.1 * sin(float(i) * 2.0), sin(0.35 * float(i) + 0.2) * 3.3) + Vector3(0, 0.35, 0), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:662")
	patch(0, 0.0, 3.6, 3.2, "clay", 0.03, 4, 26, 0.2, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:663")
	h_path(PackedVector2Array([Vector2(0, -1.0), Vector2(0, -5.2)]), 2.5, "clay", 0.045, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _judges_baobab:664")
	h_blades(0, -3.5, 11.0, 8.5, 620, "drygrass", 0.55, 0.045, func(x: float, z: float) -> bool: return Vector2(x, z - CZ).length() > 5.4 and Vector2(x / 3.4, z / 3.2).length() > 1.0)


func _h_bat(o: Vector3, h: float) -> void:
	var zzt := Time.get_ticks_usec()
	limb(PackedVector3Array([o, o - Vector3(0, h * 0.35, 0), o - Vector3(0, h * 0.8, 0), o - Vector3(0, h, 0)]), PackedFloat32Array([h * 0.05, h * 0.24, h * 0.20, h * 0.08]), "cinder", 5, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_bat:669")
	mass(o - Vector3(0, h * 1.02, 0), Vector3(h * 0.12, h * 0.13, h * 0.12), "rust", 0.1, 0.9, 0.0, 1.0, STONE)


## A road nobody made but the elephants: waist deep in red earth, dead straight, prints as wide as a shield.
func _elephants_road() -> void:
	var zzt := Time.get_ticks_usec()
	const FROM := 7.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:675")
	const LONG := 38.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:676")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:694")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:705")
	h_path(PackedVector2Array([Vector2(0, FROM), Vector2(0, FROM - LONG)]), 3.7, "redrock", 0.03, 1.02, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:706")
	for i in 21:                                           # the great round prints, hind on fore
		var z2 := 5.6 - 1.62 * float(i)
		var x2 := 0.62 * (1.0 if posmod(i, 2) == 0 else -1.0) + rr(-0.1, 0.1)
		_h_print(x2, z2, rr(0.36, 0.46))
		if posmod(i, 5) == 2:
			_h_print(-x2 * 0.7, z2 - 0.6, 0.20)              # a calf went too
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:712")
	for i in 40:                                           # marula stones
		var o2 := on(rr(-1.2, 1.2), rr(-22.0, 5.0), 0.05)
		mass(o2, Vector3(0.05, 0.04, 0.05), "cream" if posmod(i, 3) != 0 else "yolk", 0.15, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:715")
	var b := on(3.1, -4.6)                                  # the boulder they rub on, shining
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:716")
	mass(b + Vector3(0, 1.05, 0), Vector3(1.55, 1.75, 1.75), "redrock", 0.13, 1.12, 0.0, 1.0, STONE, -0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:717")
	mass(b + Vector3(-0.22, 1.15, 0.12), Vector3(1.48, 0.62, 1.70), "clayrose", 0.05, 1.3, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:718")
	_solid(b + Vector3(0, 1.2, 0), Vector3(2.5, 2.6, 2.8))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:719")
	_tree(on(-9.0, -15.0), "acacia", 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:720")
	_tree(on(10.0, -23.0), "acacia", 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _elephants_road:721")
	_tree(on(5.8, 0.6), "thornbush", 0.8)


func _h_print(x: float, z: float, rad: float) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	var shore := func(a: float) -> float: return 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.07 * sin(a * 5.0 + 2.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_isle:745")
	h_sheet(30, 9, func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var i := roundi(u * 30.0)
		var k: float = shore.call(a)
		var lo := 1.0 - w                                   # 0 the rim .. 1 the keel
		var q := pow(maxf(1.0 - lo, 0.0), 0.72) * (1.0 + 0.05 * sin(lo * 20.0))
		var chip := 0.86 + 0.30 * VoxelVolume.hash3(posmod(i, 30), int(w * 9.0), sd + 3) if w < 0.95 else 1.0
		return ce + Vector3(cos(a) * rx * k * q * chip, -deep * lo * (0.9 + 0.2 * VoxelVolume.hash3(posmod(i, 30), int(w * 9.0), 8)), sin(a) * rz * k * q * chip),
		h_banded(PackedStringArray(["stone", "lichen", "stone", "dark", "stone"]), 0.9, 1.7, 0.5), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_isle:754")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_isle:767")
	for i in 60:                                           # turf hanging over the rim
		var a2 := r() * TAU
		var k2: float = shore.call(a2)
		var o := ce + Vector3(cos(a2) * rx * k2 * 1.02, 0.02, sin(a2) * rz * k2 * 1.02)
		leaf(o, Vector3(cos(a2) * 0.6, -1.0, sin(a2) * 0.6), rr(0.35, 0.9), 0.32, Vector3(cos(a2), 0.5, sin(a2)), col(lawn, r(), 1.0), col("moss", r(), 0.8), 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd h_isle:772")
	for i in hanging:
		var a3 := TAU * (float(i) + rr(-0.3, 0.3)) / float(hanging)
		var d := rr(0.25, 0.9)
		var o2 := ce + Vector3(cos(a3) * rx * d, -deep * (1.0 - pow(d, 1.35)) * 0.86, sin(a3) * rz * d)
		var l := long * rr(0.5, 1.2)
		var e := o2 + Vector3(rr(-0.5, 0.5), -l, rr(-0.5, 0.5))
		limb(PackedVector3Array([o2 + Vector3(0, 0.3, 0), o2.lerp(e, 0.35) + Vector3(rr(-0.25, 0.25), 0, rr(-0.25, 0.25)), o2.lerp(e, 0.7) + Vector3(rr(-0.2, 0.2), 0, rr(-0.2, 0.2)), e]), PackedFloat32Array([0.10, 0.06, 0.035, 0.012]), "bark", 4, 0.3)
		gem(e - Vector3(0, 0.08, 0), 0.045, 0.10, "ice", true)


## Stones no bigger than a tray, up and round to an isle with an apple tree; the third is missing, and the plank is new.
func _staircase_house() -> void:
	var zzt := Time.get_ticks_usec()
	var base := gy(0, -9.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:785")
	var isle := Vector3(1.0, base + 20.0, -13.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:786")
	h_isle(isle, 7.4, 6.6, 6.6, 20, 3.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:787")
	_solid(isle - Vector3(0, 0.8, 0), Vector3(11.5, 1.9, 10.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:788")
	var steps := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:789")
	for i in 15:                                           # fourteen stones and the place of the third
		var t := float(i) / 14.0
		var a := lerpf(0.35, 4.35, t)                         # round to the left and in to the rim
		var rad := lerpf(8.2, 8.6, t)
		steps.append(Vector3(1.0 + cos(a) * rad + (1.0 - t) * -5.9, base + 0.5 + 19.3 * pow(t, 0.93), -9.8 + sin(a) * rad * 0.8 + (1.0 - t) * 4.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:794")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:808")
	var up := (steps[3] - steps[1]).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:809")
	h_beam(steps[1] + Vector3(0, 0.22, 0) - up * 0.25, steps[3] + Vector3(0, 0.22, 0) + up * 0.35, 0.10, "cream", 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:810")
	var across := up.cross(Vector3.UP).normalized() * 0.13
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:811")
	for s: float in [-1.5, -0.5, 0.5, 1.5]:
		h_beam(steps[1] + Vector3(0, 0.22, 0) - up * 0.25 + across * s, steps[3] + Vector3(0, 0.22, 0) + up * 0.35 + across * s, 0.125, "cream", 1.25)
	# the garden: apple tree, a small house, washing, bean rows, a fence, the goat
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:814")
	_tree(isle + Vector3(-2.6, 0.25, 1.4), "apple_wild", 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:815")
	for i in 16:
		gem(isle + Vector3(-2.6 + rr(-2.0, 2.0), 0.36, 1.4 + rr(-1.6, 2.0)), 0.075, 0.08, "apple", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:817")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:828")
	for i in 15:                                           # a fence along the rim he sees
		var a3 := lerpf(0.05, 2.35, float(i) / 14.0)
		var q2 := isle + Vector3(cos(a3) * 6.7, 0.1, sin(a3) * 5.9)
		h_beam(q2, q2 + Vector3(rr(-0.05, 0.05), 0.85, 0), 0.10, "dead")
		if i < 14:
			var a4 := lerpf(0.05, 2.35, float(i + 1) / 14.0)
			h_beam(q2 + Vector3(0, 0.6, 0), isle + Vector3(cos(a4) * 6.7, 0.7, sin(a4) * 5.9), 0.07, "dead")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:835")
	_put(isle + Vector3(-5.4, 0.12, 4.2), -0.65, _h_goat)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:836")
	patch(0, 0, 3.0, 2.6, "grass", 0.03, 3, 22, 0.2, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:837")
	for i in 5:
		_stone(on([-2.4, 2.6, -3.1, 3.4, 2.0][i], [-1.6, -1.9, 0.6, 0.4, 1.8][i], 0.12), Vector3(0.42, 0.34, 0.38) * rr(0.7, 1.3), 0.7, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _staircase_house:839")
	h_blades(0, -2.0, 6.0, 4.5, 240, "grass", 0.34, 0.04, func(x5: float, z5: float) -> bool: return Vector2(x5, z5).length() > 2.6, 1.0)


## A white goat that leans out to see who it is: looks along +z.
func _h_goat() -> void:
	var zzt := Time.get_ticks_usec()
	limb(PackedVector3Array([Vector3(0, 0.78, -0.55), Vector3(0, 0.80, -0.1), Vector3(0, 0.76, 0.40)]), PackedFloat32Array([0.20, 0.27, 0.22]), "featherwhite", 8, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:845")
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.45, 0.32]:
			limb(PackedVector3Array([Vector3(x, 0.68, z), Vector3(x * 1.1, 0.34, z + 0.03), Vector3(x * 1.1, 0.0, z)]), PackedFloat32Array([0.09, 0.05, 0.045]), "featherwhite", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:848")
	limb(PackedVector3Array([Vector3(0, 0.86, 0.42), Vector3(0, 1.06, 0.66), Vector3(0, 1.08, 0.80)]), PackedFloat32Array([0.15, 0.10, 0.09]), "featherwhite", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:849")
	limb(PackedVector3Array([Vector3(0, 1.17, 0.74), Vector3(0, 1.10, 0.92), Vector3(0, 0.98, 1.10)]), PackedFloat32Array([0.10, 0.105, 0.05]), "featherwhite", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:850")
	limb(PackedVector3Array([Vector3(0, 0.98, 1.0), Vector3(0, 0.76, 1.02)]), PackedFloat32Array([0.05, 0.008]), "cream", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:851")
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([Vector3(0.05 * s, 1.24, 0.78), Vector3(0.10 * s, 1.44, 0.66), Vector3(0.17 * s, 1.50, 0.46)]), PackedFloat32Array([0.035, 0.026, 0.008]), "ochre", 5)
		leaf(Vector3(0.08 * s, 1.17, 0.78), Vector3(s, -0.2, -0.1), 0.2, 0.09, Vector3.UP, col("cream", 0.4), col("rose", 0.4), 0.0)
		gem(Vector3(0.095 * s, 1.13, 0.90), 0.018, 0.018, "char", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_goat:855")
	limb(PackedVector3Array([Vector3(0, 0.88, -0.6), Vector3(0, 1.08, -0.72)]), PackedFloat32Array([0.05, 0.02]), "featherwhite", 4)


## Nine poles in a row on the bare grass, each worn by a halter; the turf before them cropped in half rounds.
func _horse_poles() -> void:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:895")
	var t := on(2.9, -3.4) + Vector3(0, 1.80, 0)            # the scarf, on the sixth
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:896")
	limb(PackedVector3Array([t + Vector3(-0.17, 0.02, 0.05), t + Vector3(0.0, 0.0, 0.19), t + Vector3(0.18, 0.03, 0.04)]), PackedFloat32Array([0.05, 0.065, 0.05]), "skyblue", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:897")
	mass(t + Vector3(0.16, 0.0, 0.10), Vector3(0.085, 0.085, 0.085), "skyblue", 0.2, 1.2, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:898")
	cloth(t + Vector3(0.18, 0.06, 0.10), t + Vector3(1.75, 0.10, 0.30), t + Vector3(1.70, -0.26, 0.42), t + Vector3(0.20, -0.08, 0.12), "skyblue", 0.26, 12, 0.9, 1.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:899")
	cloth(t + Vector3(0.18, 0.0, 0.08), t + Vector3(0.95, -0.32, 0.36), t + Vector3(0.85, -0.78, 0.40), t + Vector3(0.18, -0.12, 0.10), "turquoise", 0.12, 7, 0.9, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:900")
	var keep := func(x3: float, z3: float) -> bool:
		if absf(x3) < 0.9 and z3 > -1.0:
			return false
		var near := x3 - roundf(x3 / 2.9) * 2.9
		return absf(x3) > 13.1 or not (z3 > -3.5 and Vector2(near, (z3 + 3.4) / 1.25).length() < 1.42)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:905")
	h_blades(0, -4.0, 16.0, 6.5, 4200, "lichen", 0.62, 0.045, keep, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _horse_poles:906")
	h_blades(0, -4.4, 16.0, 6.5, 900, PALE, 0.85, 0.022, keep, 1.0)


## A drum as wide as a cart on the one rise there is, a sun and its horses on the skin, left out for the hail.
func _sky_drum() -> void:
	var zzt := Time.get_ticks_usec()
	var c := Vector3(0, gy(0, -4.2), -4.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:912")
	h_sheet(34, 4, func(u: float, w: float) -> Vector3:     # the rise
		var a := TAU * u
		var d := 1.0 - w
		var px := cos(a) * 9.5 * d * (1.0 + 0.06 * sin(a * 3.0))
		var pz := sin(a) * (3.9 if sin(a) > 0.0 else 7.5) * d * (1.0 + 0.05 * sin(a * 4.0))
		var y := 0.95 * (1.0 - smoothstep(0.25, 1.0, d))
		return Vector3(px, gy(px, c.z + pz) + y - 0.02, c.z + pz), h_plain("drygrass", 0.88), -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:919")
	c.y += 0.95
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:920")
	_solid(c - Vector3(0, 0.4, 0), Vector3(6.5, 0.8, 4.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:921")
	h_blades(0, -4.2, 10.0, 6.5, 700, "drygrass", 0.5, 0.04, func(x: float, z: float) -> bool: return Vector2(x, z + 4.2).length() > 3.6 and (absf(x) > 1.2 or z < -6.0))
	# the drum stands tilted, so that the sky can see it and so can he
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:923")
	var b := Basis(Vector3.RIGHT, 0.88)                      # y of the drum leans to him
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:924")
	var o := c + Vector3(0, 1.75, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:925")
	var shell := func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var rad := 1.27 + 0.10 * sin(PI * w)
		return o + b * Vector3(cos(a) * rad, lerpf(-0.45, 0.45, w), sin(a) * rad)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:929")
	h_sheet(28, 3, shell, func(mid: Vector3, _nm: Vector3, h: float) -> Color:
		var q := b.inverse() * (mid - o)
		return col("red" if absf(q.y) < 0.14 else "plank", h, 1.05), -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:932")
	for e: float in [-1.0, 1.0]:                             # the skins, laced over the edge
		var t := Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5 * e), o + b * Vector3(0, 0.46 * e, 0))
		h_poly(t, h_disc(1.30, 1.30, 28), "cream", 0.95)
		for i in 28:
			var a0 := TAU * float(i) / 28.0
			var a1 := TAU * float(i + 1) / 28.0
			quad(o + b * Vector3(cos(a0) * 1.30, 0.46 * e, sin(a0) * 1.30), o + b * Vector3(cos(a1) * 1.30, 0.46 * e, sin(a1) * 1.30), o + b * Vector3(cos(a1) * 1.33, 0.30 * e, sin(a1) * 1.33), o + b * Vector3(cos(a0) * 1.33, 0.30 * e, sin(a0) * 1.33), b * _ring_pt(a0, 1.0), col("clay", r(), 1.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:939")
	for i in 28:                                           # the lacing
		var a2 := TAU * float(i) / 28.0
		var a3 := TAU * (float(i) + 0.5) / 28.0
		limb(PackedVector3Array([o + b * Vector3(cos(a2) * 1.35, 0.31, sin(a2) * 1.35), o + b * Vector3(cos(a3) * 1.40, 0.0, sin(a3) * 1.40), o + b * Vector3(cos(a2) * 1.35, -0.31, sin(a2) * 1.35)]), PackedFloat32Array([0.014, 0.014, 0.014]), "rope", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:943")
	var face := Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), o + b * Vector3(0, 0.475, 0))      # x right, y up the skin
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:944")
	h_poly(face, h_disc(0.36, 0.36, 18), "red", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:945")
	for i in 16:
		var a4 := TAU * float(i) / 16.0
		h_poly(face, PackedVector2Array([Vector2(cos(a4 - 0.10), sin(a4 - 0.10)) * 0.42, Vector2(cos(a4), sin(a4)) * (0.70 if posmod(i, 2) == 0 else 0.58), Vector2(cos(a4 + 0.10), sin(a4 + 0.10)) * 0.42]), "red" if posmod(i, 2) == 0 else "ochre", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:948")
	h_stroke(face, Vector2(-0.16, 0.06), Vector2(-0.06, 0.06), 0.035, "cream")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:949")
	h_stroke(face, Vector2(0.06, 0.06), Vector2(0.16, 0.06), 0.035, "cream")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:950")
	h_stroke(face, Vector2(-0.10, -0.12), Vector2(0.10, -0.12), 0.03, "cream")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:951")
	for i in 8:                                            # horses running round the sun, some faded
		var a5 := TAU * float(i) / 8.0
		var th := face * Transform3D(Basis(Vector3.BACK, a5 - PI * 0.5), Vector3(cos(a5) * 0.95, sin(a5) * 0.95, 0.004))
		_h_horse(th, 0.24, ["char", "blood", "char", "ochre", "blood", "char", "clay", "blood"][i], 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:955")
	for i in 34:                                           # dents of the hail
		var a6 := r() * TAU
		var d6 := 1.2 * sqrt(r())
		var td := face
		td.origin += b.y * 0.008
		h_poly(td, h_disc(0.035, 0.028, 6, cos(a6) * d6, sin(a6) * d6), "clay", 0.75)
		h_poly(td, h_disc(0.030, 0.010, 5, cos(a6) * d6, sin(a6) * d6 - 0.024), "chalk", 1.1)
	# four carved legs: horses' necks that bear it
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:963")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:975")
	h_beam(c + Vector3(-1.3, 0.35, -0.78), c + Vector3(1.3, 0.35, -0.78), 0.12, "wood", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:976")
	_solid(o, Vector3(2.7, 2.2, 1.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:977")
	for i in 9:                                            # ribbons from the rim, all one way in the wind
		var a7 := TAU * float(i) / 9.0 + 0.3
		var p := o + b * Vector3(cos(a7) * 1.40, 0.1, sin(a7) * 1.40)
		var l := rr(0.8, 1.5)
		var role: String = ["skyblue", "yolk", "poppy", "white", "turquoise"][posmod(i, 5)]
		cloth(p, p + Vector3(0, 0.13, 0), p + Vector3(l, -0.30 + rr(-0.2, 0.2), rr(-0.2, 0.3)), p + Vector3(l, -0.44, 0.1), role, 0.14, 2, 1.0, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sky_drum:983")
	for i in 30:                                           # hail that has not gone yet
		var q3 := Vector3(rr(-4.5, 4.5), 0, rr(-1.6, 2.4))
		gem(on(q3.x, q3.z, 0.03), 0.035, 0.035, "snow", false)


## A horse at the run, painted flat, `s` metres long, nose to +x.
func _h_horse(t: Transform3D, s: float, role: String, tone: float) -> void:
	var zzt := Time.get_ticks_usec()
	var k := s
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_horse:991")
	h_poly(t, PackedVector2Array([Vector2(-0.95, 0.10), Vector2(-0.55, -0.22), Vector2(0.45, -0.20), Vector2(0.75, 0.12), Vector2(0.45, 0.32), Vector2(-0.70, 0.34)]) * Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO), role, tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_horse:992")
	h_stroke(t, Vector2(0.50, 0.12) * k, Vector2(1.02, 0.72) * k, 0.26 * k, role, tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_horse:993")
	h_stroke(t, Vector2(0.95, 0.70) * k, Vector2(1.36, 0.46) * k, 0.20 * k, role, tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_horse:994")
	h_stroke(t, Vector2(-0.80, 0.20) * k, Vector2(-1.40, 0.36) * k, 0.12 * k, role, tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_horse:995")
	for q: Array in [[Vector2(0.55, -0.05), Vector2(1.10, -0.50)], [Vector2(0.40, -0.10), Vector2(0.72, -0.72)], [Vector2(-0.70, 0.0), Vector2(-1.18, -0.55)], [Vector2(-0.55, -0.05), Vector2(-0.80, -0.75)]]:
		h_stroke(t, (q[0] as Vector2) * k, (q[1] as Vector2) * k, 0.12 * k, role, tone)


## A black log house half under the snow, one red window; a hole in the ice, and bare feet that went one way.
func _sauna_for_the_dead() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -2.4, 11.0, 9.0, "snow", 0.05, 6, 36, 0.10, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1002")
	var c := Vector3(1.6, maxf(gy(1.6, -5.6), gy(1.6, -3.6)) + 0.02, -5.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1003")
	const W := 2.3
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1004")
	const D := 1.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1005")
	for k in 8:                                            # logs, crossed at the corners
		var y := 0.18 + 0.27 * float(k)
		for s: float in [-1.0, 1.0]:
			var role := "char" if posmod(k + int(s), 3) != 0 else "tar"
			for part: Vector2 in ([Vector2(-W - 0.35, -1.45), Vector2(-0.55, W + 0.35)] if s > 0.0 and k < 6 else [Vector2(-W - 0.35, W + 0.35)]):
				limb(PackedVector3Array([c + Vector3(part.x, y, D * s), c + Vector3(part.y, y, D * s)]), PackedFloat32Array([0.17, 0.16]), role, 7, 0.12)
			limb(PackedVector3Array([c + Vector3(W * s, y + 0.13, -D - 0.35), c + Vector3(W * s, y + 0.13, D + 0.35)]), PackedFloat32Array([0.16, 0.17]), role, 7, 0.12)
		for sx: float in [-1.0, 1.0]:                        # sawn ends, paler
			h_poly(h_plane(c + Vector3(W * sx, y + 0.13, D + 0.36)), h_disc(0.13, 0.13, 7), "wood", 0.8, false, false, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1014")
	for s2: float in [-1.0, 1.0]:                          # gables
		for k2 in 5:
			var y2 := 2.32 + 0.25 * float(k2)
			var half := D * (1.0 - float(k2) / 5.2)
			limb(PackedVector3Array([c + Vector3(W * s2, y2, -half), c + Vector3(W * s2, y2, half)]), PackedFloat32Array([0.15, 0.15]), "char", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1019")
	box(c + Vector3(0, 1.15, 0), Vector3(2.0 * W, 2.3, 2.0 * D), "cinder", 0.0, 0.0, 0.0, 0.8)      # no daylight between the logs
	# the door, low, ajar, red behind it
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1021")
	h_poly(h_plane(c + Vector3(-1.0, 0.85, D - 0.10)), PackedVector2Array([Vector2(-0.42, -0.85), Vector2(0.42, -0.85), Vector2(0.42, 0.75), Vector2(-0.42, 0.75)]), "blood", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1022")
	h_poly(h_plane(c + Vector3(-0.72, 0.85, D - 0.08)), PackedVector2Array([Vector2(-0.10, -0.85), Vector2(0.12, -0.85), Vector2(0.12, 0.72), Vector2(-0.10, 0.72)]), "ember", 1.0, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1023")
	for k3 in 4:
		box(c + Vector3(-1.38 + 0.165 * float(k3), 0.84, D + 0.10 + 0.05 * float(k3)), Vector3(0.18, 1.55, 0.07), "plank", -0.3, 0.0, 0.0, rr(0.8, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1025")
	h_beam(c + Vector3(-1.55, 1.68, D + 0.05), c + Vector3(-0.45, 1.68, D + 0.05), 0.20, "tar", 1.3)
	# the window, no bigger than a book, and what it throws on the snow
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1027")
	h_poly(h_plane(c + Vector3(0.95, 1.18, D + 0.18)), PackedVector2Array([Vector2(-0.24, -0.20), Vector2(0.24, -0.20), Vector2(0.24, 0.20), Vector2(-0.24, 0.20)]), "ember", 1.15, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1028")
	for q: Array in [[Vector3(0.66, 0.93, 0), Vector3(1.24, 0.93, 0)], [Vector3(0.66, 1.43, 0), Vector3(1.24, 1.43, 0)], [Vector3(0.68, 0.93, 0), Vector3(0.68, 1.43, 0)], [Vector3(1.22, 0.93, 0), Vector3(1.22, 1.43, 0)], [Vector3(0.95, 0.95, -0.02), Vector3(0.95, 1.4, -0.02)]]:
		h_beam(c + (q[0] as Vector3) + Vector3(0, 0, D + 0.19), c + (q[1] as Vector3) + Vector3(0, 0, D + 0.19), 0.09 if (q[0] as Vector3).z == 0.0 else 0.035, "tar", 1.2)
	# the roof under its snow
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1031")
	for s3: float in [-1.0, 1.0]:
		h_sheet(12, 6, func(u: float, w: float) -> Vector3:
			var edge := absf(u - 0.5) * 2.0
			var y := lerpf(2.18, 3.75, w) + 0.42 * (1.0 - pow(edge, 6.0)) * (0.85 + 0.35 * h_noise(Vector3(u * 5.0, w * 2.0, s3 * 3.0))) * (0.55 if w < 0.05 else 1.0)
			return c + Vector3(lerpf(-W - 0.62, W + 0.62, u), y - (0.45 if w < 0.05 else 0.0), (D + 0.72 - (0.05 if w < 0.05 else 0.0)) * (1.0 - w) * s3), h_plain("snow", 0.97), s3)
		h_poly(Transform3D(Basis(Vector3.UP, PI * 0.5 * s3), c + Vector3((W + 0.6) * s3, 0, 0)), PackedVector2Array([Vector2(-D - 0.72, 2.15), Vector2(D + 0.72, 2.15), Vector2(D + 0.5, 2.45), Vector2(0, 4.05), Vector2(-D - 0.5, 2.45)]), "snow", 0.8)
		h_beam(c + Vector3(-W - 0.55, 2.12, (D + 0.62) * s3), c + Vector3(W + 0.55, 2.12, (D + 0.62) * s3), 0.12, "tar", 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1038")
	for i in 17:                                           # icicles, dripping where the heat gets out
		var o := c + Vector3(-W - 0.4 + 0.33 * float(i), 2.06, D + 0.66)
		var l := rr(0.15, 0.5)
		limb(PackedVector3Array([o, o - Vector3(0, l, 0)]), PackedFloat32Array([0.035, 0.004]), "ice", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1042")
	for q2: Array in [[Vector3(3.0, 0.1, 0.6), Vector3(1.4, 1.25, 2.4)], [Vector3(-3.1, 0.0, -0.8), Vector3(1.2, 1.0, 2.2)], [Vector3(1.5, 0.0, 2.45), Vector3(1.4, 0.55, 0.8)], [Vector3(0.0, 0.2, -3.0), Vector3(3.6, 1.5, 1.6)]]:      # drifts
		mass(c + (q2[0] as Vector3), q2[1], "snow", 0.14, 0.96, 0.0, 1.0, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1044")
	limb(PackedVector3Array([c + Vector3(0.9, 3.5, -0.4), c + Vector3(0.9, 4.75, -0.4)]), PackedFloat32Array([0.24, 0.22]), "ash", 7, 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1045")
	for i in 9:                                            # steam: off the eaves, and up from the vent
		var t := float(i) / 8.0
		mass(c + Vector3(0.95 + 0.9 * t + 0.35 * sin(t * 7.0), 5.0 + 3.6 * t, -0.4 - 0.3 * t), Vector3(0.24, 0.26, 0.24) * lerpf(0.9, 2.6, t) * (1.0 if i < 8 else 0.6), "snow", 0.35, 1.2, 0.3, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1048")
	for i in 7:
		mass(c + Vector3(-W + 0.75 * float(i), 2.35 + 0.35 * float(posmod(i, 3)), D + 0.95), Vector3(0.24, 0.09, 0.10) * rr(0.7, 1.3), "snow", 0.35, 1.2, 0.3, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1050")
	_solid(c + Vector3(0, 1.5, 0), Vector3(2.0 * W + 0.5, 3.0, 2.0 * D + 0.5))
	# towels, folded, and the birch twigs
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1052")
	box(c + Vector3(0.1, 0.55, D + 0.55), Vector3(1.0, 0.08, 0.38), "plank")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1053")
	for k4 in 2:
		box(c + Vector3(-0.1 + 0.42 * float(k4), 0.66, D + 0.55), Vector3(0.36, 0.13, 0.28), "linen", 0.05, 0.0, 0.0, 1.1, STONE)
		box(c + Vector3(-0.1 + 0.42 * float(k4), 0.735, D + 0.55), Vector3(0.37, 0.02, 0.09), "red", 0.05, 0.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1056")
	for k5 in 14:
		leaf(c + Vector3(-0.42, 1.35, D + 0.24), Vector3(rr(-0.45, 0.45), -1.0, rr(0.0, 0.3)), rr(0.4, 0.62), 0.10, Vector3(0, 0.2, 1), col("straw", r(), 0.7), col("leaf", r(), 0.9), 0.2)
	# the ice, the hole, the ladder
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1059")
	var ix0 := -4.2
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1060")
	var iz := -2.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1061")
	patch(ix0, iz, 3.6, 3.0, "ice", 0.09, 4, 26, 0.12, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1062")
	for i in 9:                                            # cracks and scoured places
		var a := r() * TAU
		h_path(PackedVector2Array([Vector2(ix0 + cos(a) * 1.0, iz + sin(a) * 0.8), Vector2(ix0 + cos(a + 0.25) * 2.0, iz + sin(a + 0.25) * 1.6), Vector2(ix0 + cos(a) * 3.0, iz + sin(a) * 2.4)]), 0.06, "snow", 0.105)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1065")
	var hole := on(ix0, iz, 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1066")
	h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), hole), PackedVector2Array([Vector2(-0.85, -0.55), Vector2(0.85, -0.60), Vector2(0.90, 0.55), Vector2(-0.80, 0.60)]), "glassblack", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1067")
	h_water(hole + Vector3(-0.8, 0.015, -0.5), hole + Vector3(0.8, 0.015, -0.5), hole + Vector3(0.8, 0.015, 0.5), hole + Vector3(-0.8, 0.015, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1068")
	for q3: Array in [[Vector3(-0.95, 0.05, 0), Vector3(0.24, 0.20, 1.4)], [Vector3(0.98, 0.05, 0.1), Vector3(0.24, 0.18, 1.2)], [Vector3(0, 0.05, -0.68), Vector3(1.8, 0.2, 0.24)], [Vector3(-2.0, 0.22, -0.9), Vector3(1.0, 0.45, 0.6)], [Vector3(-1.75, 0.55, -1.0), Vector3(0.7, 0.35, 0.5)], [Vector3(-1.1, 0.18, -1.5), Vector3(0.7, 0.4, 0.5)]]:
		_block(hole + (q3[0] as Vector3), q3[1], rr(-0.2, 0.2), "icedeep" if (q3[1] as Vector3).y > 0.3 else "ice", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1070")
	h_ladder(hole + Vector3(0.42, -0.10, 0.55), hole + Vector3(0.62, 1.25, 0.95), Vector3(0.50, 0, -0.1), 4, 0.04, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1071")
	for i in 17:                                           # bare feet, from the water to the door
		var t2 := float(i) / 16.0
		var p := Vector2(-3.2, -2.0).lerp(Vector2(0.55, -3.15), t2) + Vector2(0, 0.55 * sin(PI * t2))
		_h_foot(p.x, p.y, 1.35 + 0.35 * t2, 1.0 if posmod(i, 2) == 0 else -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1075")
	_tree(on(-5.0, -8.6), "spruce_snow", 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1076")
	_tree(on(6.8, -8.8), "spruce_snow", 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _sauna_for_the_dead:1077")
	_tree(on(7.6, -3.2), "spruce_snow", 0.6)


## One bare footprint in snow, toes to `yaw` (0: +z).
func _h_foot(x: float, z: float, yaw: float, side: float) -> void:
	var zzt := Time.get_ticks_usec()
	var f := Vector2(sin(yaw), cos(yaw))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_foot:1083")
	var s := Vector2(f.y, -f.x) * side
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_foot:1084")
	var o := Vector2(x, z) + s * 0.13
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_foot:1085")
	for q: Array in [[0.0, 0.10, 0.07], [0.14, 0.08, 0.055], [0.0, 0.0, 0.0]]:
		if float(q[1]) <= 0.0:
			continue
		var ce := o + f * float(q[0])
		h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), on(ce.x, ce.y, 0.085)), h_disc(float(q[1]), float(q[1]), 8), "icedeep", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_foot:1090")
	h_path(PackedVector2Array([o, o + f * 0.14]), 0.13, "icedeep", 0.084, 0.8, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_foot:1091")
	for k in 5:
		var t := o + f * (0.265 - 0.018 * absf(float(k) - 0.5)) + s * (-0.07 + 0.035 * float(k))
		h_poly(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), on(t.x, t.y, 0.085)), h_disc(0.022, 0.026, 5), "icedeep", 0.8)


## A black spruce in the snow with a cradle in it, higher than a wolf can jump; the bark below rubbed bright.
func _wolf_mother() -> void:
	var zzt := Time.get_ticks_usec()
	const TZ := -3.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1099")
	var f := Vector3(0, gy(0, TZ), TZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1100")
	patch(0, -2.4, 9.5, 8.6, "snow", 0.06, 6, 36, 0.10, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1101")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1102")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1103")
	for i in 13:
		var t := float(i) / 12.0
		pts.append(f + Vector3(0.12 * sin(t * 5.0), 19.0 * t - 0.2, 0.08 * sin(t * 4.0)))
		rs.append(lerpf(0.62, 0.05, pow(t, 0.8)) * (1.35 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1107")
	limb(pts, rs, "thorn", 10, 0.18)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1108")
	for i in 8:                                            # roots
		var a := TAU * float(i) / 8.0 + 0.2
		limb(PackedVector3Array([f + _ring_pt(a, 0.4) + Vector3(0, 0.5, 0), f + _ring_pt(a, 1.0) + Vector3(0, 0.14, 0), f + _ring_pt(a, 1.6) - Vector3(0, 0.1, 0)]), PackedFloat32Array([0.24, 0.14, 0.04]), "thorn", 5, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1111")
	limb(PackedVector3Array([f + Vector3(0.02, 0.42, 0.01), f + Vector3(0.03, 0.72, 0.01), f + Vector3(0.04, 1.05, 0.02), f + Vector3(0.05, 1.62, 0.02)]), PackedFloat32Array([0.70, 0.64, 0.61, 0.59]), "wood", 12, 0.04)     # polished
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1112")
	for i in 22:                                           # fur caught where they passed
		var a2 := r() * TAU
		leaf(f + _ring_pt(a2, 0.60) + Vector3(0, rr(0.55, 1.35), 0), Vector3(cos(a2), rr(-0.6, 0.3), sin(a2)), rr(0.10, 0.2), 0.04, _ring_pt(a2, 1.0), col("fur", r(), 1.0), col(PALE, r(), 1.0), 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1115")
	_solid(f + Vector3(0, 2.0, 0), Vector3(1.1, 4.0, 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1116")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1127")
	var hang := f + Vector3(0.95, 4.35, 1.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1128")
	limb(PackedVector3Array([f + Vector3(0.1, 3.9, 0.2), f + Vector3(0.55, 4.28, 0.95), hang, f + Vector3(1.35, 4.25, 2.7)]), PackedFloat32Array([0.20, 0.15, 0.11, 0.04]), "thorn", 7, 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1129")
	var cr := hang + Vector3(0, -1.35, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1130")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1149")
	for ring in 3:                                         # the tracks: round and round
		var n1 := [30, 38, 26][ring] as int
		for i in n1:
			var a5 := TAU * float(i) / float(n1) + rr(-0.05, 0.05)
			var d := [2.2, 3.1, 4.3][ring] as float + rr(-0.16, 0.16)
			_h_paw(cos(a5) * d, TZ + sin(a5) * d * 0.95, -a5, rr(0.12, 0.16))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1155")
	for i in 9:                                            # and one line, going away
		_h_paw(3.6 + 0.62 * float(i) * 0.8, 0.2 + 0.25 * float(i) + 0.1 * float(posmod(i, 2)), 1.1, 0.14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wolf_mother:1157")
	for q4: Vector3 in [Vector3(-3.6, 0.7, -6.4), Vector3(4.4, 0.55, -5.8), Vector3(-5.6, 0.45, -1.4)]:
		mass(on(q4.x, q4.z, 0.05), Vector3(q4.y * 2.2, q4.y, q4.y * 1.7), "snow", 0.14, 0.95, 0.0, 1.0, STONE, -0.2)


func _h_spruce_bough(o: Vector3, a: float, l: float, w: float) -> void:
	var zzt := Time.get_ticks_usec()
	var u := _ring_pt(a, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1163")
	var s := Vector3(-u.z, 0, u.x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1164")
	var mid := o + u * l * 0.55 - Vector3(0, l * 0.17, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1165")
	var tip := o + u * l - Vector3(0, l * 0.46, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1166")
	limb(PackedVector3Array([o, mid, tip]), PackedFloat32Array([w * 0.3, w * 0.2, 0.01]), "thorn", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1167")
	for k in 6:                                            # sprays to both sides and below
		var t := 0.25 + 0.15 * float(k)
		var q := o.lerp(mid, t / 0.55) if t < 0.55 else mid.lerp(tip, (t - 0.55) / 0.45)
		for d: float in [-1.0, 1.0]:
			leaf(q, u * 0.8 + s * d * 0.9 - Vector3(0, 0.45, 0), l * 0.34 * (1.15 - t * 0.55), l * 0.15, Vector3.UP * 0.7 + u, col("jungle", r(), 0.17), col("jungle", r(), 0.34), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1172")
	leaf(mid, u - Vector3(0, 0.62, 0), l * 0.62, l * 0.20, Vector3.UP * 0.7 + u, col("jungle", r(), 0.17), col("jungle", r(), 0.36), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1173")
	leaf(o.lerp(mid, 0.35) + Vector3(0, 0.10, 0), mid - o, l * 0.56, l * 0.22, Vector3.UP, col("snow", 0.5, 0.95), col("snow", 0.2, 1.0), 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_spruce_bough:1174")
	leaf(mid + Vector3(0, 0.09, 0), tip - mid, l * 0.42, l * 0.18, Vector3.UP, col("snow", 0.5, 0.95), col("snow", 0.2, 1.0), 0.3)


func _h_paw(x: float, z: float, yaw: float, s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var f := Vector2(sin(yaw), cos(yaw))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_paw:1179")
	var e := Vector2(f.y, -f.x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_paw:1180")
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_paw:1181")
	h_poly(Transform3D(flat, on(x, z, 0.095)), h_disc(s, s * 0.9, 7), "icedeep", 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_paw:1182")
	for k in 4:
		var q := Vector2(x, z) + f * s * (1.35 if k == 1 or k == 2 else 1.0) + e * s * (-0.95 + 0.63 * float(k))
		h_poly(Transform3D(flat, on(q.x, q.y, 0.095)), h_disc(s * 0.36, s * 0.45, 5), "icedeep", 0.62)


## A hall under the ground whose roof is all stars: glow-worms in drifts, their threads hung with beads, a black pool below.
func _glow_stair() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -8.2
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1190")
	const RX := 13.2
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1191")
	const RZ := 11.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1192")
	const HIGH := 12.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1193")
	var c := Vector3(0, gy(0, CZ), CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1194")
	var inside := func(a: float, w: float) -> Vector3:     # w: 0 the floor .. 1 the crown
		var e := w * PI * 0.5
		var k := 0.90 + 0.20 * h_noise(Vector3(cos(a) * 3.0, w * 4.0, sin(a) * 3.0))
		return Vector3(cos(a) * RX * pow(cos(e), 0.7) * k, HIGH * sin(e) * lerpf(k, 1.0, 0.6), sin(a) * RZ * pow(cos(e), 0.7) * k)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1198")
	var mouth := func(q: Vector3) -> bool: return q.z > 3.0 and Vector2(q.x / 6.2, q.y / 7.0).length() < 1.0 + 0.10 * sin(q.x * 2.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1199")
	var skins := [0.0, 1.0]
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1200")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1216")
	for i in 19:                                           # the mouth's rough lip closes the gap between the two skins
		var a := PI * (float(i) + 0.5) / 19.0
		var x := cos(a) * 6.5
		var y := sin(a) * 7.1
		var z := RZ * sqrt(maxf(1.0 - pow(x / RX, 2.0) - pow(y / HIGH, 2.0) * 0.8, 0.05))
		mass(c + Vector3(x, y, z * 1.0 + 0.1), Vector3(0.95, 0.95, 1.15) * rr(0.8, 1.3), "stone", 0.45, 0.85, 0.0, 0.8, STONE, -2.0, "moss", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1222")
	mass(c + Vector3(0, HIGH * 1.03, 0), Vector3(1.6, 0.5, 1.6), "ash", 0.3, 0.4, 0.0, 0.3, STONE)      # the crown, closed
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1223")
	for i in 15:                                           # the walls a body meets
		var a2 := PI * 0.5 + 0.62 + (TAU - 1.24) * (float(i) + 0.5) / 15.0
		_solid(c + Vector3(cos(a2) * RX, 2.0, sin(a2) * RZ), Vector3(1.8, 4.6, 5.2), -a2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1226")
	patch(0, CZ + 1.5, 12.5, 12.0, "ash", 0.02, 4, 32, 0.06, 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1227")
	var wy := h_basin(0, CZ - 1.6, 8.8, 5.4, "ash", 0.8, 0.05, 0.6, 0.12)      # the pool that doubles them
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1228")
	var spine := func(t: float) -> Vector2:                  # the great drift: across the roof like the road of stars
		return Vector2(lerpf(0.30, 2.85, t) + PI, 0.30 + 0.62 * sin(PI * t) + 0.05 * sin(t * 17.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1230")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1269")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1284")
	for i in 16:                                           # stones of the shore, spikes at the wall
		var a5 := TAU * float(i) / 16.0
		if absf(angle_difference(a5, PI * 0.5)) < 0.5:
			continue
		var g := on(cos(a5) * 11.0, CZ + sin(a5) * 9.4)
		var h3 := rr(0.7, 2.6)
		limb(PackedVector3Array([g - Vector3(0, 0.2, 0), g + Vector3(0, h3 * 0.4, 0), g + Vector3(0, h3, 0)]), PackedFloat32Array([0.55, 0.32, 0.03]), "ash", 7, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _glow_stair:1291")
	_put(on(0.85, -0.65), 0.35, _h_lamp)                    # his lamp, put down neatly, out


## A miner's lamp gone to rust: base, glass, cage, ring.
func _h_lamp() -> void:
	var zzt := Time.get_ticks_usec()
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, 0), Vector2(0.13, 0.0), Vector2(0.14, 0.05), Vector2(0.11, 0.09), Vector2(0.075, 0.10), Vector2(0.09, 0.17), Vector2(0.075, 0.25), Vector2(0.10, 0.26), Vector2(0.095, 0.30), Vector2(0.04, 0.37), Vector2(0, 0.38)]), "rust", 10, STONE, false, 1.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_lamp:1297")
	for k in 5:
		var a := TAU * float(k) / 5.0
		limb(PackedVector3Array([_ring_pt(a, 0.12) + Vector3(0, 0.06, 0), _ring_pt(a, 0.115) + Vector3(0, 0.27, 0)]), PackedFloat32Array([0.008, 0.008]), "orange", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_lamp:1300")
	for k in 6:
		var a0 := PI * float(k) / 6.0
		var a1 := PI * float(k + 1) / 6.0
		limb(PackedVector3Array([Vector3(cos(a0) * 0.09, 0.36 + sin(a0) * 0.13, 0), Vector3(cos(a1) * 0.09, 0.36 + sin(a1) * 0.13, 0)]), PackedFloat32Array([0.009, 0.009]), "rust", 4)


## Two spikes of pale stone, three metres each, their points a finger apart; one drop between; a child's chair before them.
func _slow_drop() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -3.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1309")
	var c := Vector3(0, gy(0, CZ), CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1310")
	const GAP := 3.06
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1311")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1325")
	spike.call(true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1326")
	spike.call(false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1327")
	light(c + Vector3(0, GAP + 0.055, 0), 0.030, "ice")      # the drop, on the point of the upper one
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1328")
	gem(c + Vector3(0, GAP + 0.03, 0), 0.045, 0.05, "snow", true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1329")
	_solid(c + Vector3(0, 1.2, 0), Vector3(1.3, 2.4, 1.3))
	# the grotto that keeps them: a wall behind and a roof over, open to him
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1331")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1344")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1357")
	for i in 40:                                           # the broken edge
		var t := float(i) / 39.0
		var q3: Vector3 = room.call(t, 1.0, 0.7)
		mass(q3 - Vector3(0, 0.1, 0.2), Vector3(0.95, 1.05, 1.0) * rr(0.8, 1.3), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -2.0, "moss", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1361")
	for s: float in [0.0, 1.0]:
		for k in 19:
			var q4: Vector3 = room.call(s, float(k) / 19.0, 0.6)
			mass(q4, Vector3(1.0, 0.8, 1.0) * (rr(0.8, 1.3) + 0.35 * (1.0 - float(k) / 19.0)), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -2.0, "moss", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1365")
	for i in 9:
		var a4 := PI + PI * (float(i) + 0.5) / 9.0
		_solid(c + Vector3(cos(a4) * 6.6, 2.0, sin(a4) * 6.0), Vector3(1.6, 4.4, 2.4), -a4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1368")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1379")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1391")
	_put(on(0.95, -1.15), PI + 0.32, _h_child_chair)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1392")
	patch(0, -2.6, 5.4, 4.6, "silt", 0.03, 4, 28, 0.08, 0.72)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _slow_drop:1393")
	h_basin(-1.75, -3.4, 0.75, 0.5, "silt", 0.3, 0.03, 0.9, 0.06)


func _h_child_chair() -> void:                            # it looks along +z
	var zzt := Time.get_ticks_usec()
	for x: float in [-0.17, 0.17]:
		h_beam(Vector3(x, 0, 0.15), Vector3(x, 0.32, 0.15), 0.055, "wood", 1.1)
		h_beam(Vector3(x, 0, -0.17), Vector3(x * 1.05, 0.80, -0.22), 0.055, "wood", 1.1)
		mass(Vector3(x * 1.05, 0.83, -0.22), Vector3(0.04, 0.05, 0.04), "wood", 0.1, 1.2, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_child_chair:1401")
	box(Vector3(0, 0.33, -0.01), Vector3(0.44, 0.05, 0.42), "wood", 0.0, 0.0, 0.0, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_child_chair:1402")
	box(Vector3(0, 0.66, -0.21), Vector3(0.36, 0.22, 0.035), "wood", 0.0, 0.0, -0.08, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_child_chair:1403")
	h_poly(h_plane(Vector3(0, 0.66, -0.235), PI), h_disc(0.05, 0.075, 8), "ice", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_child_chair:1404")
	mass(Vector3(0, 0.385, -0.01), Vector3(0.20, 0.07, 0.19), "moss", 0.15, 1.1, 0.0, 1.0, STONE)


## A gilded harpsichord on three legs and a drum, out in the mud between the craters; one key is clean.
func _piano_field() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -3.0, 12.0, 10.0, "mud", 0.03, 6, 36, 0.14, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1410")
	for q: Array in [[-5.2, -2.6, 1.7, 1.4], [5.6, -6.2, 2.1, 1.7], [-3.4, -9.2, 1.6, 1.3], [5.0, 0.4, 1.1, 0.9]]:      # craters, rain in them
		var x := float(q[0])
		var z := float(q[1])
		h_basin(x, z, float(q[2]), float(q[3]), "mud", 1.5, 0.42, 1.35, 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1414")
	var o := on(0.15, -2.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1415")
	_put(o, -0.30, _h_harpsichord)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1416")
	_solid(o + Vector3(0.1, 0.6, -0.6), Vector3(1.7, 1.2, 2.6), -0.30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1417")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1431")
	for i in 5:                                            # wheels and shields, half under
		var b := 1.3 * float(i) + 0.7
		_put(on(cos(b) * 7.0, -4.0 + sin(b) * 5.4, 0.12), r() * TAU, func() -> void:
			h_poly(Transform3D(Basis(Vector3.RIGHT, -1.1), Vector3.ZERO), h_disc(0.45, 0.55, 12), ["cloth", "blue"][posmod(i, 2)], 1.0, false, true, WOOD)
			mass(Vector3(0, 0.05, 0.04), Vector3(0.10, 0.10, 0.10), STEEL, 0.1, 1.2, 0.0, 1.0, STONE))
	# a flagpole, snapped; the crows have it
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1437")
	var f := on(-3.3, -5.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1438")
	limb(PackedVector3Array([f - Vector3(0, 0.3, 0), f + Vector3(0.12, 4.3, 0)]), PackedFloat32Array([0.10, 0.08]), "plank", 7, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1439")
	limb(PackedVector3Array([f + Vector3(0.12, 4.25, 0), f + Vector3(1.55, 3.15, 0.15), f + Vector3(2.9, 1.7, 0.3)]), PackedFloat32Array([0.075, 0.065, 0.05]), "plank", 7, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1440")
	for k in 5:
		leaf(f + Vector3(0.12, 4.28, 0), Vector3(rr(-0.4, 0.4), 1.0, rr(-0.3, 0.3)), rr(0.2, 0.45), 0.05, Vector3(0, 0.2, 1), col("straw", r(), 0.9), col("straw", r(), 1.2), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1442")
	cloth(f + Vector3(1.6, 3.10, 0.17), f + Vector3(2.85, 1.77, 0.31), f + Vector3(2.55, 0.55, 0.5), f + Vector3(1.55, 1.75, 0.3), "cloth", 0.16, 7, 0.9, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1443")
	_solid(f + Vector3(0, 2.0, 0), Vector3(0.3, 4.0, 0.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1444")
	for q2: Vector3 in [Vector3(0.55, 4.02, 0.06), Vector3(1.05, 3.62, 0.10), Vector3(2.35, 2.36, 0.24)]:
		_put(f + q2, rr(-0.8, 0.8), _h_crow)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1446")
	_put(on(2.6, -1.0), 2.2, _h_crow)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1447")
	h_flying(on(3.4, -6.0, 5.4), 0.8, 1.1, "cinder", "", false)
	# poppies: a drift of them round it and up through the pedals
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1449")
	for i in 210:
		var a2 := r() * TAU
		var d2 := sqrt(r()) * (2.4 if i < 120 else 8.5)
		var p2 := Vector2(0.4 + cos(a2) * d2, -4.0 + sin(a2) * d2 * 0.85)
		if absf(p2.x) < 0.8 and p2.y > -1.9:
			continue
		_h_poppy(on(p2.x, p2.y), rr(0.35, 0.75), rr(0.09, 0.13))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _piano_field:1456")
	h_blades(0, -3.0, 11.0, 9.0, 260, "drygrass", 0.4, 0.035, func(x3: float, _z: float) -> bool: return absf(x3) > 1.2, 0.8)


## A poppy: a stem and a cup of four, some 7 triangles.
func _h_poppy(o: Vector3, h: float, s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var top := o + Vector3(rr(-0.08, 0.08), h, rr(-0.08, 0.08))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1462")
	var cs := col("grass", r(), 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1463")
	var mid := Vector2(top.x, top.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1464")
	tri(o - Vector3(0.012, 0, 0), o + Vector3(0.012, 0, 0), top, Vector3(0, 0.6, 1).normalized(), cs, cs, cs, Vector3(0, 0, 0.6), leaf_kind, mid, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1465")
	var a := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1466")
	var tip := Vector3(rr(-0.3, 0.3), 1, rr(-0.1, 0.5)).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1467")
	var u := tip.cross(Vector3(cos(a), 0, sin(a))).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1468")
	var w := tip.cross(u)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1469")
	var t := r()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_poppy:1470")
	for k in 4:
		var d0 := (u if k == 0 else (w if k == 1 else (-u if k == 2 else -w)))
		var d1 := (w if k == 0 else (-u if k == 1 else (-w if k == 2 else u)))
		var c0 := col("poppy", t, 0.72)
		var c1 := col("poppy", t, 1.15 if posmod(k, 2) == 0 else 0.95)
		tri(top, top + (d0 + tip * 0.45) * s, top + (d1 + tip * 0.45) * s, (tip + (d0 + d1) * 0.2).normalized(), c0, c1, c1, Vector3(0.6, 0.7, 0.7), leaf_kind, mid, true)


func _h_crow() -> void:
	var zzt := Time.get_ticks_usec()
	mass(Vector3(0, 0.20, 0), Vector3(0.12, 0.13, 0.22), "glassblack", 0.08, 1.6, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_crow:1480")
	mass(Vector3(0, 0.36, 0.17), Vector3(0.085, 0.085, 0.10), "glassblack", 0.05, 1.6, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_crow:1481")
	leaf(Vector3(0, 0.36, 0.25), Vector3(0, -0.25, 1.0), 0.17, 0.05, Vector3.UP, col(STEEL, 0.5), col(STEEL, 0.9), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_crow:1482")
	leaf(Vector3(0, 0.20, -0.12), Vector3(0, -0.15, -1.0), 0.32, 0.14, Vector3.UP, col("cinder", 0.5), col("cinder", 0.9), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_crow:1483")
	for s: float in [-1.0, 1.0]:
		leaf(Vector3(0.10 * s, 0.27, 0.08), Vector3(0.05 * s, -0.25, -1.0), 0.36, 0.15, Vector3(s, 0.6, 0), col("glassblack", 0.5, 1.5), col("cinder", 0.5), 0.0)
		limb(PackedVector3Array([Vector3(0.05 * s, 0, 0.02), Vector3(0.05 * s, 0.10, 0)]), PackedFloat32Array([0.012, 0.012]), STEEL, 3)


## The harpsichord: its keys to +z, its long tail behind, the lid up; warped by years of rain.
func _h_harpsichord() -> void:
	var zzt := Time.get_ticks_usec()
	const Y0 := 0.78
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1491")
	const DEEP := 0.26
	# its outline from above: straight on the left, the bent side on the right
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1493")
	var plan := PackedVector2Array([Vector2(-0.62, 0.55), Vector2(0.62, 0.55), Vector2(0.62, -0.10), Vector2(0.50, -0.55), Vector2(0.18, -1.05), Vector2(-0.12, -1.45), Vector2(-0.30, -1.95), Vector2(-0.62, -2.05)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1494")
	var warp := func(q: Vector2, y: float) -> Vector3: return Vector3(q.x, y + 0.055 * sin(q.y * 2.2 + q.x) - 0.04 * q.x, q.y)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1495")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1513")
	var ce := Vector2(-0.25, -0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1514")
	for i in plan.size():                                  # belly and soundboard
		var a2 := plan[i]
		var b2 := plan[posmod(i + 1, plan.size())]
		tri(warp.call(a2, Y0), warp.call(b2, Y0), warp.call(ce, Y0), Vector3.DOWN, col("plank", 0.4, 0.8), col("plank", 0.4, 0.8), col("plank", 0.4, 0.8), Vector3.ZERO, WOOD, Vector2.ZERO, true)
		if a2.y < 0.2 or b2.y < 0.2:
			var a3 := Vector2(a2.x, minf(a2.y, 0.12))
			var b3 := Vector2(b2.x, minf(b2.y, 0.12))
			tri(warp.call(a3, Y0 + 0.17), warp.call(b3, Y0 + 0.17), warp.call(ce, Y0 + 0.17), Vector3.UP, col("straw", 0.2, 0.95), col("straw", 0.5, 0.95), col("straw", 0.8, 0.95), Vector3.ZERO, WOOD, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1522")
	for k in 17:                                           # strings, a few of them sprung
		var x := -0.54 + 0.064 * float(k)
		var far := lerpf(-1.90, -0.30, pow(float(k) / 16.0, 0.8))
		var cc := col(YELLOW, r(), 1.2)
		if posmod(k, 6) == 4:
			limb(PackedVector3Array([warp.call(Vector2(x, 0.08), Y0 + 0.22), Vector3(x + 0.12, Y0 + 0.55, -0.1), Vector3(x + 0.30, Y0 + 0.62, 0.12), Vector3(x + 0.22, Y0 + 0.45, 0.25)]), PackedFloat32Array([0.006, 0.006, 0.006, 0.004]), YELLOW, 3)
			continue
		quad(warp.call(Vector2(x - 0.005, 0.08), Y0 + 0.215), warp.call(Vector2(x + 0.005, 0.08), Y0 + 0.215), warp.call(Vector2(x + 0.005, far), Y0 + 0.215), warp.call(Vector2(x - 0.005, far), Y0 + 0.215), Vector3.UP, cc, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1530")
	h_poly(h_plane(warp.call(Vector2(0, 0.14), Y0 + 0.19)), PackedVector2Array([Vector2(-0.6, -0.07), Vector2(0.6, -0.07), Vector2(0.6, 0.07), Vector2(-0.6, 0.07)]), GILT, 1.0, false, true, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1531")
	for k in 22:                                           # the keys: grey with weather, one of them clean; some have sunk
		var x2 := -0.545 + 0.052 * float(k)
		var clean := k == 13
		var dip := 0.0 if clean or posmod(k * 5, 7) != 0 else 0.03
		var p2: Vector3 = warp.call(Vector2(x2, 0.36), Y0 + 0.10 - dip)
		box(p2 + Vector3(0, 0.012 if clean else 0.0, 0), Vector3(0.047, 0.035, 0.40), "white" if clean else "dead", 0.0, 0.0, 0.0, 1.25 if clean else 0.95, STONE)
		if not [2, 6].has(posmod(k, 7)):
			box(p2 + Vector3(0.026, 0.032, -0.09), Vector3(0.026, 0.035, 0.22), "glassblack", 0.0, 0.0, 0.0, 1.4, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1539")
	for x3: float in [-0.60, 0.60]:
		box(warp.call(Vector2(x3, 0.35), Y0 + 0.13), Vector3(0.05, 0.20, 0.42), GILT, 0.0, 0.0, 0.0, 1.1)
	# the lid, up on its stick; inside it somebody painted a sky
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1542")
	var hinge := func(q: Vector2) -> Vector3:
		var k := q.x + 0.62                                   # it turns up about the straight side
		return (warp.call(Vector2(-0.62, q.y), Y0 + DEEP + 0.01) as Vector3) + Vector3(k * 0.42, k * 0.95 + 0.03 * sin(q.y * 3.0), 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1545")
	for i in plan.size():
		var a4: Vector3 = hinge.call(Vector2(plan[i].x, minf(plan[i].y, 0.12)))
		var b4: Vector3 = hinge.call(Vector2(plan[posmod(i + 1, plan.size())].x, minf(plan[posmod(i + 1, plan.size())].y, 0.12)))
		var m4: Vector3 = hinge.call(ce)
		var ins := Vector3(0.95, -0.42, 0).normalized()
		tri(a4, b4, m4, ins, col("skyblue", r(), 1.15), col("skyblue", r(), 1.15), col("cream", 0.5, 1.1), Vector3.ZERO, WOOD, Vector2.ZERO)
		tri(a4 - ins * 0.03, b4 - ins * 0.03, m4 - ins * 0.03, -ins, col("teal", r(), 1.0), col("teal", r(), 1.0), col("teal", r(), 1.0), Vector3.ZERO, WOOD, Vector2.ZERO)
		limb(PackedVector3Array([a4, b4]), PackedFloat32Array([0.024, 0.024]), GILT, 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1553")
	limb(PackedVector3Array([warp.call(Vector2(0.45, -0.25), Y0 + DEEP), hinge.call(Vector2(0.40, -0.25))]), PackedFloat32Array([0.018, 0.018]), GILT, 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1554")
	for q3: Vector2 in [Vector2(-0.50, 0.40), Vector2(0.50, 0.40), Vector2(-0.48, -1.80)]:      # three turned legs ...
		if q3.y < 0.0:
			continue
		lathe(Vector3(q3.x, -0.05, q3.y), PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.10), Vector2(0.035, 0.16), Vector2(0.055, 0.42), Vector2(0.09, 0.62), Vector2(0.05, 0.68), Vector2(0.08, 0.84)]), GILT, 8, WOOD, false, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1558")
	lathe(Vector3(0.42, -0.05, -0.45), PackedVector2Array([Vector2(0.05, 0), Vector2(0.075, 0.10), Vector2(0.035, 0.16), Vector2(0.055, 0.42), Vector2(0.09, 0.62), Vector2(0.05, 0.68), Vector2(0.08, 0.84)]), GILT, 8, WOOD, false, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1559")
	lathe(Vector3(-0.42, -0.04, -1.55), PackedVector2Array([Vector2(0.34, 0), Vector2(0.35, 0.10), Vector2(0.33, 0.10), Vector2(0.33, 0.66), Vector2(0.35, 0.66), Vector2(0.35, 0.76), Vector2(0, 0.77)]), "blue", 14, WOOD, false, 1.25)      # ... and a drum
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1560")
	for k in 14:
		var a5 := TAU * float(k) / 14.0
		var a6 := TAU * (float(k) + 0.5) / 14.0
		limb(PackedVector3Array([Vector3(-0.42 + cos(a5) * 0.345, 0.07, -1.55 + sin(a5) * 0.345), Vector3(-0.42 + cos(a6) * 0.345, 0.62, -1.55 + sin(a6) * 0.345), Vector3(-0.42 + cos(a5 + TAU / 14.0) * 0.345, 0.07, -1.55 + sin(a5 + TAU / 14.0) * 0.345)]), PackedFloat32Array([0.01, 0.01, 0.01]), "white", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1564")
	for x4: float in [-0.12, 0.12]:                          # pedals, poppies through them
		h_beam(Vector3(x4, 0.06, 0.30), Vector3(x4, 0.12, 0.62), 0.07, YELLOW)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1566")
	limb(PackedVector3Array([Vector3(0, 0.05, 0.25), Vector3(0, Y0, 0.15)]), PackedFloat32Array([0.03, 0.03]), GILT, 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_harpsichord:1567")
	for k in 9:
		_h_poppy(Vector3(rr(-0.35, 0.35), 0, rr(0.35, 0.75)), rr(0.35, 0.7), 0.10)


## The border: poppies to a line as straight as a ruler, and beyond it only grass.
func _poppy_line() -> void:
	var zzt := Time.get_ticks_usec()
	var roll := func(x: float, z: float) -> float:          # the field's own waves, still where he stands
		return 0.55 * sin(x * 0.33 + 0.6) * sin(z * 0.27 + 0.4) * smoothstep(2.0, 6.0, Vector2(x, z - 1.0).length()) + 0.02
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1575")
	const NEAR_Z := 5.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1576")
	const FAR_Z := -31.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1577")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1593")
	for i in 2500:                                         # dense, right up to it, and not one over
		var t := r()
		var x2 := -0.10 - 10.0 * pow(r(), 1.25)
		var z2 := lerpf(NEAR_Z - 0.4, FAR_Z + 0.6, pow(t, 1.15))
		if x2 > -0.75 and z2 > -1.2:
			continue
		var h2 := maxf(float(roll.call(x2, z2)), 0.0)
		_h_poppy(on(x2, z2, h2 * minf((10.5 + x2) / 2.6, 1.0)), rr(0.42, 0.70), rr(0.12, 0.17))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1601")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1612")
	for i in 11:                                           # helmets, half sunk along it
		var z4 := -2.9 - 2.45 * float(i) + rr(-0.5, 0.5)
		var p := on(rr(0.12, 0.42), z4, maxf(float(roll.call(0.0, z4)), 0.0))
		_put(p, r() * TAU, _h_helmet.bind(rr(-0.5, 0.5)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1616")
	var s := on(1.0, -2.0)                                  # the spade
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1617")
	h_beam(s + Vector3(0, 0.25, 0), s + Vector3(0.10, 1.30, -0.05), 0.05, "wood", 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1618")
	h_beam(s + Vector3(-0.05, 1.32, -0.05), s + Vector3(0.25, 1.30, -0.05), 0.055, "wood", 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1619")
	h_poly(h_plane(s + Vector3(0.0, 0.10, 0.0), 0.15, -0.05), PackedVector2Array([Vector2(-0.15, 0.26), Vector2(0.15, 0.26), Vector2(0.15, -0.10), Vector2(0, -0.22), Vector2(-0.15, -0.10)]), STEEL, 1.7, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _poppy_line:1620")
	mass(s + Vector3(0.35, 0.02, 0.05), Vector3(0.36, 0.14, 0.28), "earth", 0.35, 1.0, 0.0, 1.0, STONE, -0.2)


func _h_helmet(tilt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var b := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, tilt * 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_helmet:1625")
	for j in 4:
		for i in 12:
			var e0 := PI * 0.5 * float(j) / 4.0
			var e1 := PI * 0.5 * float(j + 1) / 4.0
			var a0 := TAU * float(i) / 12.0
			var a1 := TAU * float(i + 1) / 12.0
			var q := func(a: float, e: float) -> Vector3: return b * Vector3(cos(a) * cos(e) * 0.25, sin(e) * 0.29 + 0.02, sin(a) * cos(e) * 0.31)
			quad(q.call(a0, e0), q.call(a1, e0), q.call(a1, e1), q.call(a0, e1), b * Vector3(cos(a0), e0 + 0.1, sin(a0)).normalized(), col("rust" if r() < 0.6 else "needle", r(), 1.35), STONE, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_helmet:1633")
	for i in 14:                                           # its brim
		var a2 := TAU * float(i) / 14.0
		var a3 := TAU * float(i + 1) / 14.0
		quad(b * Vector3(cos(a2) * 0.25, 0.03, sin(a2) * 0.31), b * Vector3(cos(a3) * 0.25, 0.03, sin(a3) * 0.31), b * Vector3(cos(a3) * 0.36, -0.02, sin(a3) * 0.44), b * Vector3(cos(a2) * 0.36, -0.02, sin(a2) * 0.44), Vector3.UP, col("rust", r(), 1.5), STONE, false, true)


func _h_gourd_eye(kind: int, side: float, x: float, y: float, s: float) -> PackedVector2Array:
	var zzt := Time.get_ticks_usec()
	if kind == 0:                                          # cross
		return PackedVector2Array([Vector2(x - side * s, y - 0.02), Vector2(x + side * s, y - 0.06), Vector2(x + side * s, y + 0.20)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1642")
	if kind == 1:                                          # round, astonished
		return h_disc(s * 0.85, s * 1.05, 9, x, y + 0.04)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1644")
	if kind == 2:                                          # sad
		return PackedVector2Array([Vector2(x - side * s, y + 0.16), Vector2(x + side * s, y - 0.02), Vector2(x + side * s * 0.4, y - 0.12), Vector2(x - side * s, y - 0.06)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1646")
	if kind == 3:                                          # laughing: an arch
		return PackedVector2Array([Vector2(x - s, y - 0.06), Vector2(x - s * 0.7, y + 0.10), Vector2(x, y + 0.17), Vector2(x + s * 0.7, y + 0.10), Vector2(x + s, y - 0.06), Vector2(x, y + 0.03)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1648")
	if kind == 4:                                          # square
		return PackedVector2Array([Vector2(x - s * 0.8, y - 0.09), Vector2(x + s * 0.8, y - 0.09), Vector2(x + s * 0.8, y + 0.13), Vector2(x - s * 0.8, y + 0.13)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1650")
	if kind == 5:                                          # a triangle
		return PackedVector2Array([Vector2(x - s, y - 0.09), Vector2(x + s, y - 0.09), Vector2(x, y + 0.20)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_eye:1652")
	return PackedVector2Array([Vector2(x - s * 1.1, y), Vector2(x, y + 0.055), Vector2(x + s * 1.1, y), Vector2(x, y - 0.055)])      # narrowed


func _h_gourd_mouth(cut: Callable, kind: int, w: float) -> void:
	var zzt := Time.get_ticks_usec()
	const N := 8
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_mouth:1657")
	var top := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_mouth:1658")
	var low := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_mouth:1659")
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
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _h_gourd_mouth:1688")
	for i in N:
		cut.call(PackedVector2Array([low[i], low[i + 1], top[i + 1], top[i]]))


## The green rays over the harp: only after dark (ScenicView shows them then).
func h_veil() -> void:
	var zzt := Time.get_ticks_usec()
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
