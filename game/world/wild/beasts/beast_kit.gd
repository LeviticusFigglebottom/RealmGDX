extends "res://world/wild/scenic/scenic_kit.gd"
## The hand that builds the beasts' own places: ScenicKit's, and what beasts leave and make: bones with their knuckles,
## skulls, banks of earth with a way in, hills of clay. Metres; the place's spot at the origin, he comes from +z.
## What a form tells beside its mesh:
##   solids  [centre, size, yaw]: what a body cannot walk through
##   faces   triangles a body walks on (a bank, a hill's foot)
##   beasts  {species, at, yaw, clip, scale, role}: who is there now (role: old, young, watch, worker)
##   paths   PackedVector3Array: the ways they come and go, trodden into the ground
##   hooks   name -> Vector3: where its card's acts are done
## NOTE as in fine_mesh.gd: worker threads run this, so typed operators, no % between ints (posmod), no `== null`.

var state := {}                         # {looted, cleared, young, n}: what the place has become
var faces := PackedVector3Array()
var beasts: Array[Dictionary] = []
var paths: Array[PackedVector3Array] = []
var hooks := {}
var lamps: Array[Dictionary] = []


func beast(species: String, at_p: Vector3, yaw: float, clip := "stand", role := "old", k := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	beasts.append({"species": species, "at": on(at_p.x, at_p.z, at_p.y), "yaw": yaw, "clip": clip, "role": role, "scale": k})


## A wall goes where the piece that has it is put, and turns with it (NaturePieces' own stays where it is written).
func _solid(ce: Vector3, size: Vector3, yaw := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	solids.append([ce.rotated(Vector3.UP, turn_y) + org, size, yaw + turn_y])


## The ground under a piece that was put somewhere and turned (`_put`), in that piece's own axes: how high it lies over the piece's place.
func gy(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	if org == Vector3.ZERO and turn_y == 0.0:
		return super.gy(x, z)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd gy:33")
	var q := Vector3(x, 0, z).rotated(Vector3.UP, turn_y) + org
	zzt = LoadTrace.zz(zzt, "beast_kit.gd gy:34")
	return super.gy(q.x, q.z) - org.y


## What nobody makes out from a hundred metres is grown as ever, so that chance falls the same way after it, and left out:
## `_mark` before it, `_cut` after.
func _mark() -> Vector3i:
	var zzt := Time.get_ticks_usec()
	return Vector3i(v.size(), ix.size(), gx.size())


func _cut(a: Vector3i) -> void:
	var zzt := Time.get_ticks_usec()
	if lod != NEAR:
		v.resize(a.x)
		n.resize(a.x)
		c.resize(a.x)
		uv.resize(a.x)
		uv2.resize(a.x)
		ix.resize(a.y)
		gx.resize(a.z)


func tufts(x: float, z: float, rx: float, rz: float, n_tufts: int, role: String, high := 0.35, flower := "", keep := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _mark()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd tufts:56")
	super.tufts(x, z, rx, rz, n_tufts, role, high, flower, keep)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd tufts:57")
	_cut(a)


func rope(a: Vector3, b: Vector3, sag: float, rad := 0.018, role := "rope", steps := 10) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var m := _mark()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd rope:62")
	var got := super.rope(a, b, sag, rad, role, steps)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd rope:63")
	_cut(m)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd rope:64")
	return got


## A long bone, thicker at its two ends.
func bone(a: Vector3, b: Vector3, rad: float, role := "oldbone", sides := 6) -> void:
	var zzt := Time.get_ticks_usec()
	var d := b - a
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bone:70")
	limb(PackedVector3Array([a, a + d * 0.10, a + d * 0.26, a + d * 0.74, a + d * 0.90, b]),
		PackedFloat32Array([rad * 1.15, rad * 1.7, rad, rad * 0.92, rad * 1.55, rad * 1.05]), role, sides, 0.12)


## A curved, tapering thing: tusk, claw, horn. `bow`: how far its middle stands off the straight line.
func curve(a: Vector3, b: Vector3, bow: Vector3, r0: float, r1: float, role: String, sides := 6, steps := 6, bump := 0.06) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd curve:77")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd curve:78")
	for i in steps + 1:
		var t := float(i) / float(steps)
		pts.append(a.lerp(b, t) + bow * (4.0 * t * (1.0 - t)))
		rs.append(lerpf(r0, r1, t))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd curve:82")
	limb(pts, rs, role, sides, bump)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd curve:83")
	return pts


## One joint of a spine at `at_p`: its drum along `dir`, the blade that stands up from it, two short arms.
func joint(at_p: Vector3, dir: Vector3, size: float, blade: float, role := "oldbone") -> void:
	var zzt := Time.get_ticks_usec()
	var d := dir.normalized()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd joint:89")
	var out := d.cross(Vector3.UP).normalized()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd joint:90")
	var up := out.cross(d).normalized()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd joint:91")
	limb(PackedVector3Array([at_p - d * size * 0.62, at_p - d * size * 0.30, at_p + d * size * 0.30, at_p + d * size * 0.62]),
		PackedFloat32Array([size * 0.56, size * 0.42, size * 0.42, size * 0.56]), role, 7, 0.10)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd joint:93")
	if blade > 0.02:
		curve(at_p + up * size * 0.3, at_p + up * (size * 0.4 + blade) - d * blade * 0.45, d * blade * 0.12, size * 0.30, size * 0.07, role, 5, 3)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd joint:95")
	for s: float in [-1.0, 1.0]:
		curve(at_p + out * size * 0.3 * s, at_p + out * size * 1.05 * s + up * size * 0.25, up * size * 0.1, size * 0.20, size * 0.10, role, 4, 2)


## Ground raised over the ground: a grid of `cell` metres where `h.call(x, z)` answers more than nothing. Its steep faces are
## earth, what lies level wears `top`; a man walks on it. `beds`: (x, y over the ground, z) -> role, for earth laid down in stripes.
func bank(x0: float, z0: float, x1: float, z1: float, cell: float, h: Callable, top: String, side: String, steep := 0.72, walk := true, beds := Callable(), cell_z := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	var nx := maxi(1, int(ceilf((x1 - x0) / cell)))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bank:103")
	var nz := maxi(1, int(ceilf((z1 - z0) / (cell_z if cell_z > 0.0 else cell))))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bank:104")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bank:105")
	var hs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bank:106")
	for j in nz + 1:
		for i in nx + 1:
			var edge := i == 0 or j == 0 or i == nx or j == nz
			var x := x0 + (x1 - x0) * float(i) / float(nx) + (0.0 if edge else (VoxelVolume.hash3(i, j, sd + 3) - 0.5) * cell * 0.42)
			var z := z0 + (z1 - z0) * float(j) / float(nz) + (0.0 if edge else (VoxelVolume.hash3(i, j, sd + 4) - 0.5) * (cell_z if cell_z > 0.0 else cell) * 0.42)
			var y := 0.0 if edge else float(h.call(x, z))
			hs.append(y)
			pts.append(on(x, z, y if y > 0.0 else -0.12))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd bank:114")
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			var q: Array[int] = [a, a + 1, a + nx + 2, a + nx + 1]
			if hs[q[0]] <= 0.0 and hs[q[1]] <= 0.0 and hs[q[2]] <= 0.0 and hs[q[3]] <= 0.0:
				continue
			var cut: Array = [[0, 1, 2], [0, 2, 3]] if posmod(i + j, 2) == 0 else [[0, 1, 3], [1, 2, 3]]
			for t: Array in cut:
				var p0 := pts[q[int(t[0])]]
				var p1 := pts[q[int(t[1])]]
				var p2 := pts[q[int(t[2])]]
				var nm := (p1 - p0).cross(p2 - p0)
				if nm.length() < 1e-7:
					continue
				nm = nm.normalized()
				if nm.y < 0.0:
					nm = -nm
				var hh := VoxelVolume.hash3(i * 2 + int(t[0]), j * 3 + int(t[2]), sd + 13)
				var level := nm.y > steep + (hh - 0.5) * 0.12
				var cc := col(top if level else side, hh, 0.96 + 0.08 * hh).lerp(col(top if level else side, 0.5), 0.6)      # one earth, not a harlequin's coat
				if level and top == "land":                        # its turf is the ground's where it lies
					cc = _land_c((p0.x + p1.x + p2.x) / 3.0, (p0.z + p1.z + p2.z) / 3.0, hh, 0.97 + 0.06 * hh)
				var ca := cc
				var cb := cc
				var cd := cc
				if beds.is_valid() and not level:                  # each corner wears the bed it lies in: stripes, not tiles
					ca = _bed(beds, p0)
					cb = _bed(beds, p1)
					cd = _bed(beds, p2)
				var open := clampf(0.55 + 0.45 * nm.y, 0.4, 1.0)
				ca.a = open
				cb.a = open
				cd.a = open
				tri(p0, p1, p2, nm, ca, cb, cd, Vector3.ZERO, STONE, Vector2(p0.x, p0.z))
				if walk:
					for w: Vector3 in [p0, p2, p1] if (p1 - p0).cross(p2 - p0).y > 0.0 else [p0, p1, p2]:
						faces.append(w.rotated(Vector3.UP, turn_y) + org)


func _bed(beds: Callable, p: Vector3) -> Color:
	var zzt := Time.get_ticks_usec()
	var up := p.y - gy(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _bed:155")
	var h := VoxelVolume.hash3(int(p.x * 9.0), int(p.z * 9.0), sd)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _bed:156")
	var c := col(String(beds.call(p.x, up, p.z)), 0.4, 0.97 + 0.06 * h)
	# Its foot runs out into the land: grass creeps up it in tongues, the beds are washed down between them.
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _bed:158")
	var creep := 0.30 + 0.22 * sin(p.x * 1.9 + p.z * 0.7 + float(posmod(sd, 7))) + 0.16 * sin(p.z * 2.3 - p.x * 0.9) + 0.14 * (h - 0.5)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _bed:159")
	return _land_c(p.x, p.z, h, 0.96 + 0.08 * h).lerp(c, smoothstep(creep - 0.12, creep + 0.30, up))


## A way in: a hole with nothing to be seen in it, `w` wide and `h` high, standing at `at_p` and looking along `yaw` (0: +z),
## its rim of `role`.
func mouth(at_p: Vector3, yaw: float, w: float, h: float, role: String, rim := 0.12, deep := 0.35) -> void:
	var zzt := Time.get_ticks_usec()
	_put(at_p, yaw, func() -> void:
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for i in 9:
			var a := PI * float(i) / 8.0
			var k := 1.0 + (VoxelVolume.hash3(i, 5, sd + 61) - 0.5) * 0.16
			pts.append(Vector3(cos(a) * w * 0.5 * k, sin(a) * h * k - 0.05, 0.0))
			rs.append(rim * (0.8 + 0.5 * VoxelVolume.hash3(i, 9, sd + 61)))
		var dark := col("hollow", 0.1, 0.55)
		dark.a = 0.15
		var lip := col("hollow", 0.5, 1.7)
		lip.a = 0.35
		var back := Vector3(0, h * 0.30, -deep)
		for i in 8:
			var a := pts[i]
			var b := pts[i + 1]
			var a2 := a.lerp(back, 0.45)
			var b2 := b.lerp(back, 0.45)
			a2.z = -deep
			b2.z = -deep
			quad(a, b, b2, a2, (back - (a + b) * 0.5).normalized(), lip)
			tri(a2, b2, back, Vector3.BACK, dark, dark, dark, Vector3.ZERO, STONE, Vector2.ZERO)
		limb(pts, rs, role, 5, 0.3))


## A hill of clay: `prof` = [radius, height] from the foot up, `flutes` buttresses round it as deep as `cut` of its radius,
## fading upward; leans by `lean` at its top.
func clay(o: Vector3, prof: PackedVector2Array, flutes: int, cut: float, lean: Vector2, role: String, sides := 26, tone := 1.0, flat := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	if lod != NEAR:
		sides = maxi(8, sides / 2)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd clay:195")
	var rings: Array = []
	zzt = LoadTrace.zz(zzt, "beast_kit.gd clay:196")
	var top_y := prof[prof.size() - 1].y
	zzt = LoadTrace.zz(zzt, "beast_kit.gd clay:197")
	var ph := VoxelVolume.hash3(int(o.x * 13.0), int(o.z * 17.0), sd + 5) * TAU
	zzt = LoadTrace.zz(zzt, "beast_kit.gd clay:198")
	for i in prof.size():
		var ring := PackedVector3Array()
		var t := prof[i].y / maxf(top_y, 0.01)
		for s in sides:
			var a := TAU * float(s) / float(sides)
			var wave := cos((a + ph) * float(flutes) + sin(a * 2.0 + ph) * 0.8 + t * 1.3)
			var k := 1.0 + cut * (1.0 - t * 0.55) * wave * (0.6 + 0.8 * VoxelVolume.hash3(int(a * 1.7), 3, sd + 7)) + (VoxelVolume.hash3(s, i, sd + 21) - 0.5) * 0.10
			var y := prof[i].y * (1.0 + (VoxelVolume.hash3(s, i + 9, sd + 22) - 0.5) * 0.05 * minf(1.0, float(i)))
			ring.append(o + Vector3(cos(a) * prof[i].x * k + lean.x * t * t, y, sin(a) * prof[i].x * k * flat + lean.y * t * t))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd clay:208")
	for i in prof.size() - 1:
		var lo: PackedVector3Array = rings[i]
		var hi: PackedVector3Array = rings[i + 1]
		for s in sides:
			var s2 := posmod(s + 1, sides)
			var mid := (lo[s] + lo[s2] + hi[s] + hi[s2]) * 0.25
			var axis := o + Vector3(lean.x, 0, lean.y) * pow(prof[i].y / maxf(top_y, 0.01), 2.0)
			for f: Array in [[lo[s], lo[s2], hi[s2]], [lo[s], hi[s2], hi[s]]]:
				var nm := ((f[1] as Vector3) - (f[0] as Vector3)).cross((f[2] as Vector3) - (f[0] as Vector3))
				if nm.length() < 1e-7:
					continue
				nm = nm.normalized()
				if nm.dot(Vector3(mid.x - axis.x, 0.05, mid.z - axis.z)) < 0.0:
					nm = -nm
				# the hollows between two buttresses hold the wet, their backs dry pale
				var out_k := Vector2(mid.x - axis.x, mid.z - axis.z).length() / maxf((prof[i].x + prof[i + 1].x) * 0.5, 0.01)
				var hh := VoxelVolume.hash3(s, i, sd + 33)
				var r_use := role + "dark" if out_k < 1.0 - cut * 0.45 and has(role + "dark") else (role + "dry" if out_k > 1.0 + cut * 0.40 and hh > 0.45 and has(role + "dry") else role)
				var cc := col(r_use, hh, tone * (0.95 + 0.1 * VoxelVolume.hash3(s + 3, i, sd + 34))).lerp(col(role, 0.5, tone), 0.5)
				cc.a = clampf(0.62 + 0.38 * (out_k - 0.6), 0.45, 1.0)
				tri(f[0], f[1], f[2], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2(o.x, o.z))


## The land's own shade where the place lies (role `land`, told by whoever grows it), else its grass.
func _land_c(x: float, z: float, h: float, k := 1.0) -> Color:
	var zzt := Time.get_ticks_usec()
	if state.has("tint"):
		var q := Vector3(x, 0, z).rotated(Vector3.UP, turn_y) + org
		return ((state["tint"] as Callable).call(q.x, q.z) as Color) * k
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _land_c:236")
	return col("land" if has("land") else "grass", h, k)


## Turf on a lump of earth is the ground's where it lies.
func mass(ce: Vector3, rad: Vector3, role: String, rough: float, tone := 1.0, sway := 0.0, open := 0.9, kind := LEAF, cut := -1.0, cap_role := "", cap_t := 2.0) -> void:
	var zzt := Time.get_ticks_usec()
	if state.has("tint") and (role == "land" or cap_role == "land"):
		var here := _land_c(ce.x, ce.z, 0.5)
		set_groups({"land": [here, here, here, here]})
	zzt = LoadTrace.zz(zzt, "beast_kit.gd mass:244")
	super.mass(ce, rad, role, rough, tone, sway, open, kind, cut, cap_role, cap_t)


## Ground worn or laid bare: its rim wanders in and out in bays, the bare shade gives way to the land's own over the last third, and
## the edge itself goes under the grass. `bed`: what it lies in when that is no grass but bare ground already. (ScenicKit's own ends in a star.)
func patch(x: float, z: float, rx: float, rz: float, role: String, lift := 0.03, rings := 4, sides := 30, rough := 0.16, tone := 1.0, bed := "") -> void:
	var zzt := Time.get_ticks_usec()
	rings = maxi(rings, 3) + 2
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:251")
	sides = maxi(sides, 16) if maxf(rx, rz) < 1.2 else maxi(sides, 36)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:252")
	if lod != NEAR:
		sides = sides / 2
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:254")
	var p1 := VoxelVolume.hash3(int(x * 9.0), int(z * 9.0), sd + 51) * TAU
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:255")
	var p2 := VoxelVolume.hash3(int(x * 7.0), int(z * 5.0), sd + 52) * TAU
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:256")
	var p3 := VoxelVolume.hash3(int(x * 5.0), int(z * 7.0), sd + 53) * TAU
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:257")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:258")
	var cs := PackedColorArray()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:259")
	for k in rings + 1:
		var d := float(k) / float(rings) * 1.18
		for i in sides:
			var a := TAU * float(i) / float(sides)
			var bay := 1.0 + rough * (0.95 * sin(a * 2.0 + p1) + 0.65 * sin(a * 3.0 + p2) + 0.45 * sin(a * 7.0 + p3))
			var q := on(x + cos(a) * rx * d * bay, z + sin(a) * rz * d * bay, lift)
			var h := lerpf(0.5, VoxelVolume.hash3(i, k, sd + 29), smoothstep(0.25, 0.7, d))      # an even middle: no spokes run out of it
			var bare := clampf((1.0 - d) / 0.36 + 0.30 + (h - 0.5) * 0.7, 0.0, 1.0)
			if k == rings:
				q.y = gy(q.x, q.z) - 0.03
				bare = 0.0
			var under := _land_c(q.x, q.z, h, 0.96 + 0.08 * h) if bed == "" else col(bed, 0.5)
			var cc := under.lerp(col(role, h, tone * (0.95 + 0.10 * h)).lerp(col(role, 0.5, tone), 0.5), bare)
			cc.a = 1.0
			pts.append(q)
			cs.append(cc)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd patch:275")
	for k in rings:
		for i in sides:
			var i2 := posmod(i + 1, sides)
			var q: Array[int] = [k * sides + i, k * sides + i2, (k + 1) * sides + i2, (k + 1) * sides + i]
			tri(pts[q[0]], pts[q[1]], pts[q[2]], Vector3.UP, cs[q[0]], cs[q[1]], cs[q[2]], Vector3.ZERO, STONE, Vector2.ZERO)
			tri(pts[q[0]], pts[q[2]], pts[q[3]], Vector3.UP, cs[q[0]], cs[q[2]], cs[q[3]], Vector3.ZERO, STONE, Vector2.ZERO)


## The way they come and go: earth trodden through the grass from `a` to `b`, wandering, worn bare in the middle and lost in the
## grass at its rims and its far end, with prints in it.
func path(a: Vector3, b: Vector3, w: float, role := "trodden", bend := 1.2, prints := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:287")
	var n_s := maxi(6, int(a.distance_to(b) / 0.55))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:288")
	var out := (b - a).cross(Vector3.UP).normalized()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:289")
	var ph := r() * TAU
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:290")
	for i in n_s + 1:
		var t := float(i) / float(n_s)
		var q := a.lerp(b, t) + out * sin(t * PI) * sin(t * 4.0 + ph) * bend
		pts.append(on(q.x, q.z, 0.0))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:294")
	paths.append(pts)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:295")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:296")
	for i in pts.size():
		var t := float(i) / float(pts.size() - 1)
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)])
		var o := Vector3(d.z, 0, -d.x).normalized()
		var worn := smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.55, 1.0, t)) * (0.78 + 0.3 * VoxelVolume.hash3(i, 5, sd + 71))
		var row: Array = []
		for k: Array in [[-1.05, 0.0, -0.03], [-0.5, 0.75, 0.018], [0.0, 1.0, 0.024], [0.5, 0.75, 0.018], [1.05, 0.0, -0.03]]:
			var q := pts[i] + o * w * (float(k[0]) * rr(0.8, 1.15) + 0.12 * sin(t * 23.0 + ph))
			q.y = gy(q.x, q.z) + float(k[2])
			var h := r()
			row.append([q, _land_c(q.x, q.z, h, 0.96 + 0.08 * h).lerp(col(role, h, rr(0.94, 1.05)), clampf(float(k[1]) * worn, 0.0, 1.0))])
		rows.append(row)
		if prints > 0.0 and i > 0 and t < 0.8:
			for s: float in [-1.0, 1.0]:
				_print(pts[i] + o * w * 0.16 * s, atan2(d.x, d.z), prints)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd path:311")
	for i in rows.size() - 1:
		for k in 4:
			var p: Array = [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
			tri(p[0][0], p[1][0], p[2][0], Vector3.UP, p[0][1], p[1][1], p[2][1], Vector3.ZERO, STONE, Vector2.ZERO)
			tri(p[0][0], p[2][0], p[3][0], Vector3.UP, p[0][1], p[2][1], p[3][1], Vector3.ZERO, STONE, Vector2.ZERO)


## One pad and its toes, darker than the path.
func _print(at_p: Vector3, yaw: float, size: float) -> void:
	var zzt := Time.get_ticks_usec()
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _print:321")
	var sw := Vector3(fw.z, 0, -fw.x)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _print:322")
	var cc := col("soil", 0.7, 0.62)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd _print:323")
	for q: Vector3 in [Vector3(0, 0.55, 0), Vector3(-0.42, 0.26, 0.55), Vector3(-0.15, 0.24, 0.85), Vector3(0.15, 0.24, 0.85), Vector3(0.42, 0.26, 0.55)]:
		var m := at_p + (sw * q.x + fw * q.z) * size
		m.y = gy(m.x, m.z) + 0.032
		var h := q.y * size * 0.5
		quad(m - sw * h - fw * h, m + sw * h - fw * h, m + sw * h * 0.8 + fw * h, m - sw * h * 0.8 + fw * h, Vector3.UP, cc)


## Bones thrown about: `count` of them round (x, z).
func litter(x: float, z: float, rx: float, rz: float, count: int, size: float, role := "oldbone") -> void:
	var zzt := Time.get_ticks_usec()
	var m := _mark()
	zzt = LoadTrace.zz(zzt, "beast_kit.gd litter:333")
	_litter(x, z, rx, rz, count, size, role)
	zzt = LoadTrace.zz(zzt, "beast_kit.gd litter:334")
	_cut(m)


func _litter(x: float, z: float, rx: float, rz: float, count: int, size: float, role: String) -> void:
	var zzt := Time.get_ticks_usec()
	for i in count:
		var a := r() * TAU
		var d := sqrt(rr(0.1, 1.0))
		var o := on(x + cos(a) * rx * d, z + sin(a) * rz * d, size * 0.10)
		var yaw := r() * TAU
		var k := size * rr(0.6, 1.2)
		match posmod(i, 4):
			0, 1:
				var e := o + Vector3(cos(yaw), rr(-0.02, 0.14), sin(yaw)) * k
				bone(o, e, k * 0.055, role, 5)
			2:
				curve(o, o + Vector3(cos(yaw), 0, sin(yaw)) * k, Vector3(0, k * 0.26, 0), k * 0.045, k * 0.025, role, 4, 4)
			_:
				mass(o + Vector3(0, k * 0.06, 0), Vector3(0.16, 0.12, 0.22) * k, role, 0.35, 1.0, 0.0, 1.0, STONE)


## A grazer's skull lying at `at_p`, muzzle along `yaw`; `horns` metres of them.
func skull(at_p: Vector3, yaw: float, s: float, role := "oldbone", horns := 0.4) -> void:
	var zzt := Time.get_ticks_usec()
	_put(at_p, yaw, func() -> void:
		mass(Vector3(0, 0.17, -0.05) * s, Vector3(0.17, 0.16, 0.22) * s, role, 0.16, 1.0, 0.0, 1.0, STONE)
		limb(PackedVector3Array([Vector3(0, 0.17, 0.05) * s, Vector3(0, 0.13, 0.32) * s, Vector3(0, 0.09, 0.58) * s]), PackedFloat32Array([0.15 * s, 0.10 * s, 0.055 * s]), role, 6, 0.08)
		for e: float in [-1.0, 1.0]:
			mass(Vector3(0.125 * e, 0.21, 0.10) * s, Vector3(0.05, 0.05, 0.06) * s, "hollow", 0.1, 0.7, 0.0, 0.2, STONE)
			if horns > 0.0:
				curve(Vector3(0.10 * e, 0.28, -0.10) * s, Vector3((0.16 + horns) * e, 0.36 + horns * 0.5, -0.20) * s, Vector3(0.12 * e, -0.05, -0.08) * s, 0.05 * s, 0.012 * s, "horn", 5, 4))
