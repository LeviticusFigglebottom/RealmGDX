extends "res://world/nature/nature_pieces.gd"
## The hand that builds the scenic places' forms (docs/cloud/y/SCENIC.md): the nature lane's (limbs, masses, blocks, leaves,
## trees) and what people leave behind: posts, planks, cloth, vessels, small houses, figures, lights. Metres, y 0 on the
## ground, the place's own spot at the origin, which stays open to stand on; he comes from +z. Colours by role: nature_palette.json
## `pieces` and scenic_palette.json `pieces`, never written here. `solids`: [centre, size, yaw] of what a body cannot walk through.
## NOTE as in fine_mesh.gd: worker threads run this, so typed operators, no % between ints (posmod), no `== null`.

var ground := Callable()                # (x, z) in the form's own axes -> height over the origin's ground; flat when unset
var still := PackedVector3Array()       # triangles of still water in the ground's own dip (the pool's water)


var night_ix := PackedInt32Array()       # triangles seen only after dark


## Runs `fn`; what it builds is seen only after dark, and shines (an aurora, a spirit light).
func by_night(fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	var a := ix.size()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:18")
	var b := gx.size()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:19")
	fn.call()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:20")
	night_ix.append_array(ix.slice(a))
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:21")
	night_ix.append_array(gx.slice(b))
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:22")
	ix.resize(a)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd by_night:23")
	gx.resize(b)


## The ground's height at (x, z) of the form, so that what is spread wide lies on the slope it is on.
func gy(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(ground.call(x, z)) if ground.is_valid() else 0.0


func on(x: float, z: float, up := 0.0) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(x, gy(x, z) + up, z)


## Straight-sided box with clean edges (joinery, tiles): `_block` is for knocked masonry.
func box(ce: Vector3, size: Vector3, role: String, yaw := 0.0, tilt := 0.0, lean := 0.0, tone := 1.0, kind := WOOD, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, lean)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd box:38")
	var h := size * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd box:39")
	var t0 := tone * rr(0.92, 1.08)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd box:40")
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.BACK], [Vector3.UP, Vector3.BACK, Vector3.RIGHT],
			[Vector3.DOWN, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.RIGHT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var nm: Vector3 = f[0]
		var u: Vector3 = (f[1] as Vector3) * h
		var w: Vector3 = (f[2] as Vector3) * h
		var o: Vector3 = nm * h
		var shade := t0 * (1.06 if nm.y > 0.5 else (0.62 if nm.y < -0.5 else 0.92))
		var cc := col(role, r(), shade)
		cc.a = 0.95 if nm.y > 0.5 else 0.8
		quad(ce + b * (o - u - w), ce + b * (o - u + w), ce + b * (o + u + w), ce + b * (o + u - w), b * nm, cc, kind, lit)


## Four corners in order round the face, one flat shade, seen from the side of `nm` (`both`: from either).
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nm: Vector3, cc: Color, kind := STONE, lit := false, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd quad:55")
	tri(a, d, e, nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


## A turned form (pots, bells, domes, drums, cups): `prof` = [radius, height] from the foot up, `sides` round.
func lathe(o: Vector3, prof: PackedVector2Array, role: String, sides := 12, kind := STONE, lit := false, tone := 1.0, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	if lod != NEAR:
		sides = maxi(6, sides - 4)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd lathe:62")
	for i in prof.size() - 1:
		var p0 := prof[i]
		var p1 := prof[i + 1]
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			var am := (a0 + a1) * 0.5
			var up := (p0.x - p1.x)
			var nm := Vector3(cos(am) * (p1.y - p0.y), up, sin(am) * (p1.y - p0.y))
			nm = nm.normalized() if nm.length() > 1e-6 else Vector3.UP
			var cc := col(role, VoxelVolume.hash3(s, i, sd + 17), tone * (0.94 + 0.12 * VoxelVolume.hash3(s + 5, i, sd)))
			cc.a = 0.92
			quad(o + _ring_pt(a0, p0.x) + Vector3(0, p0.y, 0), o + _ring_pt(a1, p0.x) + Vector3(0, p0.y, 0),
				o + _ring_pt(a1, p1.x) + Vector3(0, p1.y, 0), o + _ring_pt(a0, p1.x) + Vector3(0, p1.y, 0), nm, cc, kind, lit, both)


## A hanging or lying cloth: corners a, b (the held edge) and d, e (the free edge below them), `sag` its belly, cut in strips.
func cloth(a: Vector3, b: Vector3, d: Vector3, e: Vector3, role: String, sag := 0.1, strips := 6, sway := 0.0, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var out := (b - a).cross(e - a).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd cloth:81")
	for i in strips:
		for k in 2:
			var t0 := float(i) / float(strips)
			var t1 := float(i + 1) / float(strips)
			var u0 := float(k) * 0.5
			var u1 := u0 + 0.5
			var pts: Array[Vector3] = []
			for q: Vector2 in [Vector2(t0, u0), Vector2(t1, u0), Vector2(t1, u1), Vector2(t0, u1)]:
				var w := a.lerp(b, q.x).lerp(e.lerp(d, q.x), q.y)
				pts.append(w + out * (sag * sin(PI * q.x) * q.y + sag * 0.35 * sin(q.x * 9.0) * q.y))
			var nm := (pts[1] - pts[0]).cross(pts[3] - pts[0]).normalized()
			var cc := col(role, VoxelVolume.hash3(i, k, sd + 23), tone * (0.9 + 0.2 * VoxelVolume.hash3(i, k + 7, sd)))
			cc.a = 0.9
			var lo := Vector3(sway * u0, sway * u0, sway * u1)
			tri(pts[0], pts[1], pts[2], nm, cc, cc, cc, lo, LEAF if sway > 0.0 else STONE, Vector2(pts[0].x, pts[0].z), true)
			tri(pts[0], pts[2], pts[3], nm, cc, cc, cc, lo, LEAF if sway > 0.0 else STONE, Vector2(pts[0].x, pts[0].z), true)


## A rope or wire from a to b, hanging `sag` metres at its middle. Returns its points (things hang from them).
func rope(a: Vector3, b: Vector3, sag: float, rad := 0.018, role := "rope", steps := 10) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd rope:102")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd rope:103")
	for i in steps + 1:
		var t := float(i) / float(steps)
		pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
		rs.append(rad)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd rope:107")
	limb(pts, rs, role, 4)
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd rope:108")
	return pts


## Still water: a disc or an oval at the height `y`, its rim broken a little.
func pool(ce: Vector3, rx: float, rz: float, rough := 0.06, sides := 26) -> void:
	var zzt := Time.get_ticks_usec()
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(posmod(i + 1, sides)) / float(sides)
		var k0 := 1.0 + (VoxelVolume.hash3(i, 3, sd + 41) - 0.5) * 2.0 * rough
		var k1 := 1.0 + (VoxelVolume.hash3(posmod(i + 1, sides), 3, sd + 41) - 0.5) * 2.0 * rough
		for q: Vector3 in [ce, ce + Vector3(cos(a0) * rx * k0, 0, sin(a0) * rz * k0), ce + Vector3(cos(a1) * rx * k1, 0, sin(a1) * rz * k1)]:
			still.append(q.rotated(Vector3.UP, turn_y) + org)


## A flat patch lying on the ground (sand, petals' ground, snow, scraped chalk): a disc that follows the slope, `lift` over it.
func patch(x: float, z: float, rx: float, rz: float, role: String, lift := 0.03, rings := 4, sides := 30, rough := 0.16, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	for k in rings:
		for i in sides:
			var pts: Array[Vector3] = []
			var cs: Array[Color] = []
			for q: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var s := posmod(q.x, sides)
				var a := TAU * (float(s) + 0.6 * (VoxelVolume.hash3(s, q.y, sd + 57) - 0.5)) / float(sides)
				var d := float(q.y) / float(rings) * (1.0 + (VoxelVolume.hash3(s, 9, sd + 51) - 0.5) * 2.0 * rough)
				pts.append(on(x + cos(a) * rx * d, z + sin(a) * rz * d, lift * (1.0 if q.y < rings else 0.1)))
				# shades run from corner to corner: ground, not a wheel of tiles
				var h := VoxelVolume.hash3(s if q.y > 0 else 0, q.y, sd + 29)
				var cc := col(role, h, tone * (0.93 + 0.14 * VoxelVolume.hash3(s, q.y + 3, sd))).lerp(col(role, 0.5, tone), 0.5)
				cc.a = 1.0
				cs.append(cc)
			tri(pts[0], pts[1], pts[2], Vector3.UP, cs[0], cs[1], cs[2], Vector3.ZERO, STONE, Vector2.ZERO)
			tri(pts[0], pts[2], pts[3], Vector3.UP, cs[0], cs[2], cs[3], Vector3.ZERO, STONE, Vector2.ZERO)


## A small light: a flame or bead that glows by itself.
func light(ce: Vector3, size: float, role := "flame") -> void:
	var zzt := Time.get_ticks_usec()
	gem(ce, size, size * 2.0, role, true)


## A plain person of so many metres, standing, sitting or lying: for statues, the frozen, the sleeping. role: body; head: head.
func figure(o: Vector3, h: float, yaw: float, role: String, head := "", pose := "stand") -> void:
	var zzt := Time.get_ticks_usec()
	var hd := head if head != "" else role
	zzt = LoadTrace.zz(zzt, "scenic_kit.gd figure:150")
	_put(o, yaw, _body.bind(h, role, hd, pose))


func _body(h: float, role: String, hd: String, pose: String) -> void:
	var zzt := Time.get_ticks_usec()
	match pose:
		"sit":
			limb(PackedVector3Array([Vector3(0, 0.24, 0) * h, Vector3(0, 0.42, -0.02) * h, Vector3(0, 0.60, 0) * h]), PackedFloat32Array([0.13 * h, 0.12 * h, 0.08 * h]), role, 7)
			for s: float in [-1.0, 1.0]:
				limb(PackedVector3Array([Vector3(0.06 * s, 0.27, 0.03) * h, Vector3(0.08 * s, 0.28, 0.24) * h, Vector3(0.08 * s, 0.02, 0.27) * h]), PackedFloat32Array([0.07 * h, 0.06 * h, 0.04 * h]), role, 5)
				limb(PackedVector3Array([Vector3(0.12 * s, 0.56, 0) * h, Vector3(0.15 * s, 0.40, 0.08) * h, Vector3(0.05 * s, 0.33, 0.18) * h]), PackedFloat32Array([0.04 * h, 0.035 * h, 0.028 * h]), role, 5)
			mass(Vector3(0, 0.70, 0.01) * h, Vector3(0.062, 0.078, 0.068) * h, hd, 0.08, 1.0, 0.0, 1.0, STONE)
		"lie":
			limb(PackedVector3Array([Vector3(0, 0.07, -0.46) * h, Vector3(0, 0.09, 0.0) * h, Vector3(0, 0.09, 0.30) * h]), PackedFloat32Array([0.06 * h, 0.12 * h, 0.09 * h]), role, 7)
			mass(Vector3(0, 0.09, 0.42) * h, Vector3(0.062, 0.062, 0.078) * h, hd, 0.08, 1.0, 0.0, 1.0, STONE)
		_:
			limb(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.34, 0) * h, Vector3(0, 0.52, 0) * h, Vector3(0, 0.80, 0) * h]), PackedFloat32Array([0.13 * h, 0.10 * h, 0.085 * h, 0.06 * h]), role, 8)
			for s: float in [-1.0, 1.0]:
				limb(PackedVector3Array([Vector3(0.09 * s, 0.77, 0) * h, Vector3(0.14 * s, 0.58, 0.02) * h, Vector3(0.11 * s, 0.44, 0.07) * h]), PackedFloat32Array([0.045 * h, 0.038 * h, 0.028 * h]), role, 5)
			mass(Vector3(0, 0.90, 0.005) * h, Vector3(0.062, 0.08, 0.068) * h, hd, 0.08, 1.0, 0.0, 1.0, STONE)


## Grass, herbs or flowers in a scatter: `n_tufts` within rx, rz of (x, z), `high` metres, on the ground.
func tufts(x: float, z: float, rx: float, rz: float, n_tufts: int, role: String, high := 0.35, flower := "", keep := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	for i in n_tufts:
		var a := r() * TAU
		var d := sqrt(r())
		var px := cos(a) * rx * d
		var pz := sin(a) * rz * d
		if Vector2(px, pz).length() < keep:
			continue
		var o := on(x + px, z + pz)
		for k in 4:
			var dir := Vector3(rr(-0.4, 0.4), 1.0, rr(-0.4, 0.4))
			leaf(o + Vector3(rr(-0.06, 0.06), 0, rr(-0.06, 0.06)), dir, high * rr(0.7, 1.15), 0.045 + high * 0.05, Vector3.UP, col(role, r(), 0.75), col(role, r(), 1.1), 0.4)
		if flower != "":
			for k in 4:
				var b := TAU * float(k) / 4.0 + r()
				leaf(o + Vector3(0, high * 0.95, 0), Vector3(cos(b), 0.45, sin(b)), 0.07, 0.06, Vector3.UP, col(flower, r(), 0.95), col(flower, r(), 1.1), 0.4)
