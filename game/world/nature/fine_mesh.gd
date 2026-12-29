extends RefCounted
## NOTE, for everything the worker pool runs: every operator typed, no `object == null` (is_instance_valid), no `%` or `/` between ints (posmod, or
## floats). GDScript keeps those on an opcode that caches its function on the first run, types first and pointer last; two threads
## on a first run call null (tools/op_lint, tools/perf/operator_race).
## The hand that shapes a plant or a stone: limbs of flat-sided bark, folded leaves, masses cut in planes. FineFlora
## (fine_flora.gd) grows the forms with it, NaturePieces the set pieces of the woods. Lengths are metres.
##
## Vertex layout is voxel.gdshader's, read by nature_tree.gdshader: COLOR.rgb linear shade, COLOR.a openness to the sky,
## UV.x sway, UV.y surface kind (1 leaf, 2 stone, 3 wood), UV2 the leaf's own middle (x, z) so that it moves as one.

const LEAF := 1.0
const EVER := 1.25                    # a leaf that keeps its colour all year (LEAF turns with the season)
const STONE := 2.0
const GLOWS := 2.3                    # the gills of a great mushroom: they hold a light of their own at night
const WOOD := 3.0
const NEAR := 0
const MID := 1
const FAR := 2
const STOUT_M := 0.08                 # half the thickness of the thinnest bough that stops a shot
const ICO := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var ix := PackedInt32Array()
var gx := PackedInt32Array()          # triangles that glow (embers, charm beads)
var lod := NEAR
var sd := 1
var p := {}
var g := {}                           # role -> Array of linear Colors
var leaf_kind := EVER
var bark_gain := 1.35                 # bark is lifted this much over its data shade (trunks stand in their own shadow)
var glow := {}                        # role -> true
var strata := 0.0                      # metres: a limb of rock takes its colour from the level it stands at, in bands so thick (0: side by side)
var org := Vector3.ZERO               # added to every vertex: where the piece being built stands (NaturePieces)
var turn_y := 0.0                     # ... and how it is turned
var stout: Array = []                 # the wood thick enough to stop a shot: [from, to, half its thickness], for the collision boxes
var _k := 0
var _stream := 0
var bark_skin := ""                   # what a trunk's bark is marked with near by: "furrow", "plate", "scar", "dash", "lattice" or nothing
var airy := false                     # a light crown (birch, willow, a young ash): no dark heart, more leaves, the sky shows through
var _bole := false                    # the limb being built is a trunk: _skin() lays its moss, not limb()
var _rings: Array = []                # the last limb's rings and its sides' colours and normals, for _skin()
var _side_c := PackedColorArray()
var _side_n := PackedVector3Array()


func set_groups(groups: Dictionary) -> void:
	for role: String in groups:
		var cs: Array = []
		for hx: Variant in groups[role]:
			cs.append(hx if hx is Color else Color(String(hx)).srgb_to_linear())
		g[role] = cs


func result() -> Dictionary:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	var out := {"arrays": a, "stout": stout}
	if gx.is_empty():
		return out
	var remap := {}
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	var bc := PackedColorArray()
	var bu := PackedVector2Array()
	var b2 := PackedVector2Array()
	var bi := PackedInt32Array()
	for i in gx:
		if not remap.has(i):
			remap[i] = bv.size()
			bv.append(v[i])
			bn.append(n[i])
			bc.append(c[i])
			bu.append(uv[i])
			b2.append(uv2[i])
		bi.append(remap[i])
	b[Mesh.ARRAY_VERTEX] = bv
	b[Mesh.ARRAY_NORMAL] = bn
	b[Mesh.ARRAY_COLOR] = bc
	b[Mesh.ARRAY_TEX_UV] = bu
	b[Mesh.ARRAY_TEX_UV2] = b2
	b[Mesh.ARRAY_INDEX] = bi
	out["glow"] = b
	return out


# ------------------------------------------------------------------ numbers and colours

## Numbers come from streams of their own, so a plant's three levels grow the same limbs.
func stream(s: int) -> void:
	_stream = s
	_k = 0


func r() -> float:
	_k += 1
	return VoxelVolume.hash3(sd * 7 + _stream, _k * 31 + 7, 1913)


func rr(lo: float, hi: float) -> float:
	return lerpf(lo, hi, r())


func num(key: String, d: float) -> float:
	return float(p.get(key, d))


func has(role: String) -> bool:
	return g.has(role) and not (g[role] as Array).is_empty()


var lost := {}                 # shades a form asked for and no palette has: they come out plain grey (tests ask for none, MA3)


func col(role: String, t: float, k := 1.0) -> Color:
	if not g.has(role):
		lost[role] = true
	var a: Array = g.get(role, [Color(0.3, 0.3, 0.3)])
	var q: Color = a[clampi(int(t * float(a.size())), 0, a.size() - 1)]
	return Color(minf(q.r * k, 1.0), minf(q.g * k, 1.0), minf(q.b * k, 1.0), 1.0)


# ------------------------------------------------------------------ parts

## One triangle, wound to face along its normals. `sw` the sway of its corners.
func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, ca: Color, cb: Color, cd: Color, sw: Vector3, kind: float, mid: Vector2, both := false, lit := false) -> void:
	if turn_y != 0.0:
		a = a.rotated(Vector3.UP, turn_y)
		b = b.rotated(Vector3.UP, turn_y)
		d = d.rotated(Vector3.UP, turn_y)
		na = na.rotated(Vector3.UP, turn_y)
		mid = mid.rotated(-turn_y)
	var o := v.size()
	v.append(a + org)
	v.append(b + org)
	v.append(d + org)
	n.append(na)
	n.append(na)
	n.append(na)
	c.append(ca)
	c.append(cb)
	c.append(cd)
	uv.append(Vector2(sw.x, kind))
	uv.append(Vector2(sw.y, kind))
	uv.append(Vector2(sw.z, kind))
	var m2 := mid + Vector2(org.x, org.z)
	uv2.append(m2)
	uv2.append(m2)
	uv2.append(m2)
	var t := [o, o + 2, o + 1] if (b - a).cross(d - a).dot(na) > 0.0 else [o, o + 1, o + 2]
	var u := [t[0], t[2], t[1]]
	if lit:
		gx.append_array(t)
		if both:
			gx.append_array(u)
	else:
		ix.append_array(t)
		if both:
			ix.append_array(u)


## A tapered, flat-sided limb through `pts` with radius `rad` at each: every side is its own plane of bark.
func limb(pts: PackedVector3Array, rad: PackedFloat32Array, role: String, sides: int, bump := 0.0, moss := 0.0, open := 0.85) -> void:
	if lod == MID:
		sides = maxi(3, sides - 2)
	elif lod == FAR:
		sides = 3
	if lod == MID and pts[pts.size() - 1].y > pts[0].y - 0.5:
		_note_stout(pts, rad)
	var rings: Array = []
	var side := Vector3.RIGHT
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = side - d * side.dot(d)
		if side.length() < 0.01:
			side = d.cross(Vector3.BACK)
		side = side.normalized()
		var up := d.cross(side).normalized()
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * (float(s) + 0.17 * float(posmod(i, 2))) / float(sides)
			var q := rad[i] * (1.0 + (VoxelVolume.hash3(s * 13 + i * 5, sd, _stream + 31) - 0.5) * bump)
			ring.append(pts[i] + (side * cos(a) + up * sin(a)) * q)
		rings.append(ring)
	_rings = rings
	_side_c = PackedColorArray()
	_side_n = PackedVector3Array()
	for i in pts.size() - 1:
		var lo: PackedVector3Array = rings[i]
		var hi: PackedVector3Array = rings[i + 1]
		var axis := (pts[i] + pts[i + 1]) * 0.5
		for s in sides:
			var s2 := posmod(s + 1, sides)
			var a := lo[s]
			var b := lo[s2]
			var e := hi[s]
			var f := hi[s2]
			var nm := (b - a).cross(e - a) + (f - e).cross(f - b)      # the side's two halves, turning the same way
			var mid := (a + b + e + f) * 0.25
			if nm.length() < 1e-9:
				_side_c.append(Color.BLACK)
				_side_n.append(Vector3.UP)
				continue
			nm = nm.normalized()
			if nm.dot(mid - axis) < 0.0:
				nm = -nm
			var tone_i := 0 if _bole else i                # a trunk's side keeps its tone all the way up: no level line at a ring
			var h := VoxelVolume.hash3(s * 7 + _stream, tone_i * 11 + 3, sd + 5)
			var cc := col(role, h, bark_gain * (1.0 + 0.26 * VoxelVolume.hash3(s, tone_i + 40, sd)))
			if strata > 0.0:
				cc = col(role, VoxelVolume.hash3(int(floor(mid.y / strata)), 7, sd + 5), 1.0 + 0.10 * VoxelVolume.hash3(s, i + 40, sd))
			_side_c.append(cc)
			_side_n.append(nm)
			if moss > 0.0 and has("moss") and not _bole:
				# Moss on the shaded side and on whatever lies level.
				var m := clampf(moss * (0.20 + nm.y * 1.1 + (0.45 if nm.z < -0.2 else 0.0)) - maxf(mid.y - 0.8, 0.0) * 0.45, 0.0, 1.0)
				if h < m:
					cc = cc.lerp(col("moss", VoxelVolume.hash3(s, i, sd + 9), 0.62), 0.45 + 0.4 * h / maxf(m, 0.01))
			var top := Color(cc.r, cc.g, cc.b, open)
			var foot := Color(cc.r * 0.72, cc.g * 0.72, cc.b * 0.72, open * 0.8) if i == 0 and pts[0].y < 0.1 else top
			if _bole and lod != NEAR and i == 0 and moss > 0.0 and has("moss"):
				# From some way off the moss is a green breath round the foot that fades upward: no line, no more triangles.
				var gm := col("moss", h, 0.5)
				foot = foot.lerp(Color(gm.r, gm.g, gm.b, foot.a), clampf(moss * (1.2 if nm.z < -0.2 else 0.7), 0.0, 0.8))
			var m2 := Vector2(mid.x, mid.z)
			tri(a, e, b, nm, foot, top, foot, Vector3.ZERO, WOOD, m2)
			tri(b, e, f, nm, foot, top, top, Vector3.ZERO, WOOD, m2)


## Notes the thick part of a limb, two of its segments to a box where it runs straight. A bole counts though it is slim.
func _note_stout(pts: PackedVector3Array, rad: PackedFloat32Array) -> void:
	var least := STOUT_M * 0.5 if pts[0].y < 0.1 else STOUT_M
	var i := 0
	while i < pts.size() - 1:
		var j := mini(i + 2, pts.size() - 1)
		if j == i + 2 and Geometry3D.get_closest_point_to_segment(pts[i + 1], pts[i], pts[j]).distance_to(pts[i + 1]) > rad[i + 1] * 0.5:
			j = i + 1
		var r := (rad[i] + rad[j]) * 0.5
		if r >= least:
			stout.append([pts[i], pts[j], r * 0.9])
		i = j


## A straight or bowed limb from a to b.
func bough(a: Vector3, b: Vector3, r0: float, r1: float, role: String, sides := 5, sag := 0.0, steps := 3, moss := 0.0) -> void:
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	if lod != NEAR:
		steps = maxi(1, steps - 1)
	for i in steps + 1:
		var t := float(i) / float(steps)
		var w := sin(PI * t) * a.distance_to(b)
		pts.append(a.lerp(b, t) + Vector3((r() - 0.5) * 0.10 * w, sag * w, (r() - 0.5) * 0.10 * w))
		rad.append(lerpf(r0, r1, t))
	if lod == FAR and r0 < 0.09:
		return
	limb(pts, rad, role, sides, 0.18, moss)


## One folded leaf (or a small spray that reads as one), lit by the crown it belongs to.
func leaf(at_p: Vector3, dir: Vector3, length: float, w: float, crown_n: Vector3, c0: Color, c1: Color, sway := 0.5, open := 1.0, lit := false, fold := 0.22) -> void:
	var d := dir.normalized()
	var side := d.cross(crown_n)
	if side.length() < 0.05:
		side = d.cross(Vector3.RIGHT)
	side = side.normalized()
	var up := side.cross(d).normalized()
	if up.dot(crown_n) < 0.0:
		up = -up
	var belly := at_p + d * length * 0.46
	var tip := at_p + d * length
	var l := belly - side * w * 0.5 + up * fold * w
	var q := belly + side * w * 0.5 + up * fold * w
	var n1 := (crown_n * 1.3 + up * 0.55 + side * 0.40).normalized()
	var n2 := (crown_n * 1.3 + up * 0.55 - side * 0.40).normalized()
	var a0 := Color(c0.r, c0.g, c0.b, open)
	var a1 := Color(c1.r, c1.g, c1.b, open)
	var am := Color((c0.r + c1.r) * 0.5, (c0.g + c1.g) * 0.5, (c0.b + c1.b) * 0.5, open)
	var mid := Vector2(belly.x, belly.z)
	tri(at_p, l, tip, n1, a0, am, a1, Vector3(sway * 0.8, sway, sway * 1.15), leaf_kind, mid, true, lit)
	tri(at_p, tip, q, n2, a0, a1, am, Vector3(sway * 0.8, sway * 1.15, sway), leaf_kind, mid, true, lit)


## A mass of leaves over an ellipsoid. `dens` leaves a square metre at the near level, `size` a leaf's length.
func crown(ce: Vector3, rad: Vector3, role: String, dens: float, size: float, droop := 0.0, wide := 0.62, sway := 0.5, tone := 1.0) -> void:
	if lod == FAR:
		var turn_f := r() * TAU
		if not airy and bark_skin != "lattice":                 # the ash is no lump either
			mass(ce, rad * 1.02, role, 0.20, tone, sway * 0.5)
			return
		# A thin crown is sprays with sky between, far off too: a dozen great leaves cover what the small ones do and keep its ragged outline.
		var keep_f := _k
		var sprays := 12 if airy else 15
		for i in sprays:
			var yf := 1.0 - 2.0 * (float(i) + 0.5) / float(sprays)
			var qf := sqrt(maxf(1.0 - yf * yf, 0.0))
			var af := PI * (3.0 - sqrt(5.0)) * float(i) + turn_f
			var nf := Vector3(cos(af) * qf / rad.x, yf / rad.y, sin(af) * qf / rad.z).normalized()
			var pf := ce + Vector3(cos(af) * qf * rad.x, yf * rad.y, sin(af) * qf * rad.z) * rr(0.62, 0.86)
			var side_f := nf.cross(Vector3.UP if absf(nf.y) < 0.9 else Vector3.RIGHT).normalized()
			var wf := r() * TAU
			var df := (side_f * cos(wf) + nf.cross(side_f) * sin(wf) + nf * rr(0.1, 0.7) - Vector3(0, droop + 0.12, 0)).normalized()
			var sf := (rad.x + rad.y) * 0.55 * rr(0.8, 1.2)
			var lf := lerpf(0.66, 1.20, yf * 0.5 + 0.5) * 0.95 * tone
			var hf := r()
			leaf(pf - df * sf * 0.4, df, sf, sf * wide, nf, col(role, hf, lf * 0.80), col(role, hf, lf * 1.14), sway * 0.5, clampf(0.55 + 0.5 * yf + 0.25 * qf, 0.3, 1.0))
		_k = keep_f
		return
	var area := 4.0 * PI * pow((pow(rad.x * rad.y, 1.6) + pow(rad.x * rad.z, 1.6) + pow(rad.y * rad.z, 1.6)) / 3.0, 1.0 / 1.6)
	var count := int(area * dens * (1.30 if lod == NEAR else 0.24) * (1.30 if airy else 1.0))
	var sz := size * (1.18 if lod == NEAR else 2.6)
	# A darker heart, so a crown is deep and not a shell; gaps between the masses still let the sky through.
	if not airy:
		mass(ce - Vector3(0, rad.y * 0.05, 0), rad * 0.54, role, 0.34, tone * 0.58, sway * 0.5, 0.35)
	var gold := PI * (3.0 - sqrt(5.0))
	var turn := r() * TAU
	var keep := _k
	for i in count:
		var y := 1.0 - 2.0 * (float(i) + 0.5) / float(count)
		var q := sqrt(maxf(1.0 - y * y, 0.0))
		var a := gold * float(i) + turn
		var d := Vector3(cos(a) * q, y, sin(a) * q)
		var lump := 0.86 + 0.24 * VoxelVolume.hash3(int((d.x + 1.0) * 2.6), int((d.y + 1.0) * 2.6), int((d.z + 1.0) * 2.6) + sd)
		var depth := (rr(0.80, 1.06) if posmod(i, 3) != 0 else rr(0.52, 0.80)) * lump      # a third fill the crown behind its face
		var pos := ce + Vector3(d.x * rad.x, d.y * rad.y, d.z * rad.z) * depth
		var nm := Vector3(d.x / rad.x, d.y / rad.y, d.z / rad.z).normalized()
		var tw := r() * TAU
		var flat := nm.cross(Vector3.UP if absf(nm.y) < 0.9 else Vector3.RIGHT).normalized()
		var tang := flat * cos(tw) + nm.cross(flat) * sin(tw)
		var dir := (tang + nm * rr(0.05, 0.75) + Vector3(0, -droop - 0.12, 0)).normalized()
		var lit_k := lerpf(0.66, 1.20, clampf(d.y * 0.5 + 0.5, 0.0, 1.0)) * lerpf(0.72, 1.06, clampf((depth - 0.68) / 0.4, 0.0, 1.0)) * tone
		var h := r()
		var s := sz * rr(0.75, 1.25)
		leaf(pos - dir * s * 0.4, dir, s, s * wide, nm, col(role, h, lit_k * 0.80), col(role, h, lit_k * 1.14), sway, clampf(0.55 + 0.5 * d.y + 0.25 * q, 0.3, 1.0))
	_k = keep                                      # what follows draws the same numbers at every level


## A faceted solid mass: a far crown, a leafy heart, a stone. An icosahedron cut once, its corners knocked about.
## `cut` (of its half height) flattens the underside where it stands on the ground; `cap_role` lies on faces that look
## up more than `cap_t`.
func mass(ce: Vector3, rad: Vector3, role: String, rough: float, tone := 1.0, sway := 0.0, open := 0.9, kind := LEAF, cut := -1.0, cap_role := "", cap_t := 2.0) -> void:
	const T := 1.618034
	if kind == LEAF:
		kind = leaf_kind
	var base := [Vector3(-1, T, 0), Vector3(1, T, 0), Vector3(-1, -T, 0), Vector3(1, -T, 0), Vector3(0, -1, T), Vector3(0, 1, T), Vector3(0, -1, -T), Vector3(0, 1, -T),
		Vector3(T, 0, -1), Vector3(T, 0, 1), Vector3(-T, 0, -1), Vector3(-T, 0, 1)]
	var salt := sd * 3 + _stream * 17 + int(ce.x * 91.0) + int(ce.y * 57.0) + int(ce.z * 37.0)
	var fine := lod == NEAR and (kind == STONE or rad.x > 0.6)      # a far tree is 100 to 300 triangles
	var known := {}
	var put := func(d: Vector3) -> Vector3:
		var u := d.normalized()
		var key := Vector3i((u * 50.0).round())
		if known.has(key):
			return known[key]
		var q := 1.0 - rough * 0.5 + rough * VoxelVolume.hash3(key.x + salt, key.y + 71, key.z + salt * 3)
		var o := Vector3(u.x * rad.x, u.y * rad.y, u.z * rad.z) * q
		if cut > -1.0:
			o.y = maxf(o.y, cut * rad.y)
		known[key] = ce + o
		return ce + o
	for f in range(0, 60, 3):
		var a: Vector3 = base[ICO[f]].normalized()
		var b: Vector3 = base[ICO[f + 1]].normalized()
		var d: Vector3 = base[ICO[f + 2]].normalized()
		var tris: Array = [[a, b, d]]
		if fine:
			var ab := (a + b).normalized()
			var bd := (b + d).normalized()
			var da := (d + a).normalized()
			tris = [[a, ab, da], [ab, b, bd], [da, bd, d], [ab, bd, da]]
		for t: Array in tris:
			var q0: Vector3 = put.call(t[0])
			var q1: Vector3 = put.call(t[1])
			var q2: Vector3 = put.call(t[2])
			var mid := (q0 + q1 + q2) / 3.0
			var nm := (q1 - q0).cross(q2 - q0)
			if nm.length() < 1e-8:
				continue
			nm = nm.normalized()
			if nm.dot(mid - ce) < 0.0:
				nm = -nm
			if cut > -1.0 and nm.y < -0.9:
				continue                                  # its flat foot lies on the ground
			var h2 := VoxelVolume.hash3(int(mid.x * 53.0), int(mid.y * 47.0) + salt, int(mid.z * 59.0))
			var cc := col(role, h2, tone * lerpf(0.72, 1.14, clampf(nm.y * 0.5 + 0.5, 0.0, 1.0)))
			if cap_role != "" and has(cap_role) and nm.y + (h2 - 0.5) * 0.5 > cap_t:
				var lying := col(cap_role, h2, 1.0)            # snow lies bright, whatever grows there is darker than turf
				cc = cc.lerp(lying if lying.get_luminance() > 0.5 else Color(lying.r * 0.68, lying.g * 0.68, lying.b * 0.68), 0.88)
			cc.a = open * lerpf(0.55, 1.0, clampf(nm.y * 0.6 + 0.5, 0.0, 1.0))
			tri(q0, q1, q2, nm, cc, cc, cc, Vector3(sway, sway, sway), kind, Vector2(ce.x, ce.z))


## A small eight-sided drop.
func gem(ce: Vector3, w: float, h: float, role: String, lit: bool, kind := STONE) -> void:
	for i in 4:
		var a := Vector3(cos(TAU * float(i) / 4.0), 0, sin(TAU * float(i) / 4.0)) * w
		var b := Vector3(cos(TAU * float(i + 1) / 4.0), 0, sin(TAU * float(i + 1) / 4.0)) * w
		for s: float in [1.0, -1.0]:
			var nm := ((a + b).normalized() + Vector3(0, 0.6 * s, 0)).normalized()
			var cc := col(role, r(), 1.0)
			tri(ce + a, ce + b, ce + Vector3(0, h * s, 0), nm, cc, cc, cc, Vector3.ZERO, kind, Vector2(ce.x, ce.z), false, lit)


## The spread of a trunk's foot into roots.
func roots(count: int, reach: float, rad: float, high: float, role: String, moss := 0.6) -> void:
	if lod == FAR:
		return
	stream(900)
	for i in count:
		var a := TAU * (float(i) + rr(-0.25, 0.25)) / float(count)
		var u := Vector3(cos(a), 0, sin(a))
		var l := reach * rr(0.75, 1.25)
		limb(PackedVector3Array([u * rad * 0.35 + Vector3(0, high, 0), u * (rad + l * 0.32) + Vector3(0, high * 0.36, 0), u * (rad + l) - Vector3(0, 0.10, 0)]),
			PackedFloat32Array([rad * 0.50, rad * 0.36, rad * 0.10]), role, 4, 0.2, moss)


## A trunk from the ground to `h`, leaning and kinked. Returns its points, evenly spaced.
func trunk(h: float, r0: float, r1: float, lean: Vector3, kink: float, role: String, sides := 8, steps := 6, moss := 0.6) -> PackedVector3Array:
	stream(100)
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	var ph := r() * TAU
	var bow := Vector3(r() - 0.5, 0, r() - 0.5).normalized() * kink * 0.42      # one slow S, then small turns
	for i in steps + 1:
		var t := float(i) / float(steps)
		var off := (bow * sin(t * 4.4 + ph) - bow * sin(ph) + Vector3((r() - 0.5) * kink, 0, (r() - 0.5) * kink) * 0.22) * minf(t * 2.0, 1.0)
		pts.append(Vector3(0, -0.12 if i == 0 else h * t, 0) + lean * t * t + off)
		rad.append(lerpf(r0, r1, pow(t, 0.85)) * (1.30 if i == 0 else 1.0))
	_bole = true
	limb(pts, rad, role, sides, 0.20, moss)
	_bole = false
	if lod == NEAR:
		var was := Vector2i(_stream, _k)              # the limbs grown after it draw the numbers they always drew
		_skin(h / float(steps), moss if has("moss") else 0.0)
		_stream = was.x
		_k = was.y
	return pts


## A point on side `s` of the last limb: `u` across it, `at` along the limb in rings, `lift` metres off the wood.
func _on_bark(s: int, u: float, at: float, lift: float) -> Vector3:
	var i := clampi(int(at), 0, _rings.size() - 2)
	var t := clampf(at - float(i), 0.0, 1.0)
	var lo: PackedVector3Array = _rings[i]
	var hi: PackedVector3Array = _rings[i + 1]
	var s2 := posmod(s + 1, lo.size())
	var q := lo[s] + (lo[s2] - lo[s]) * u + (hi[s] - lo[s]) * t if u + t <= 1.0 else hi[s2] + (hi[s] - hi[s2]) * (1.0 - u) + (lo[s2] - hi[s2]) * (1.0 - t)
	return q + _side_n[i * lo.size() + s] * lift


## A patch on side `s`, `u` its left and right edge below and above, from `a0` to `a1` along the limb. It is cut at each ring, so it lies
## on the wood where the trunk bends.
func _patch(s: int, below: Vector2, above: Vector2, a0: float, a1: float, c0: Color, c1: Color, lift: float) -> void:
	var at := maxf(a0, 0.0)
	var end := minf(a1, float(_rings.size() - 1) - 0.01)
	while at < end - 0.001:
		var next := minf(floorf(at + 0.001) + 1.0, end)
		var f0 := (at - a0) / maxf(a1 - a0, 0.001)
		var f1 := (next - a0) / maxf(a1 - a0, 0.001)
		var e0 := below.lerp(above, f0)
		var e1 := below.lerp(above, f1)
		var nm := _side_n[int(at + 0.001) * (_rings[0] as PackedVector3Array).size() + s]
		var p0 := _on_bark(s, e0.x, at + 0.0005, lift)
		var p1 := _on_bark(s, e0.y, at + 0.0005, lift)
		var p2 := _on_bark(s, e1.x, next - 0.0005, lift)
		var p3 := _on_bark(s, e1.y, next - 0.0005, lift)
		var k0 := c0.lerp(c1, f0)
		var k1 := c0.lerp(c1, f1)
		var m := Vector2((p0.x + p3.x) * 0.5, (p0.z + p3.z) * 0.5)
		tri(p0, p2, p1, nm, k0, k1, k0, Vector3.ZERO, WOOD, m)
		tri(p1, p2, p3, nm, k0, k1, k1, Vector3.ZERO, WOOD, m)
		at = next


## A mark that lies round the trunk like an eye: from `u` on side `s` over `span` sides, thickest in its middle (`half`, in rings) and
## out to nothing at both ends. It is cut at each edge, so it lies on the wood.
func _dash(s: int, u: float, span: float, at: float, half: float, cc: Color) -> void:
	if at - half < 0.02 or at + half > float(_rings.size() - 1) - 0.02 or floorf(at - half) != floorf(at + half):
		return                                         # over a bend it would sink into the wood
	var sides: int = (_rings[0] as PackedVector3Array).size()
	var x := u
	var end := u + span
	var mid := u + span * 0.5
	while x < end - 0.001:
		var next := minf(floorf(x + 0.001) + 1.0, end)
		if x < mid - 0.001 and next > mid:
			next = mid
		var on := floorf(x + 0.001)
		var side := posmod(s + int(on), sides)
		var h0 := half * (1.0 - absf(x - mid) / (span * 0.5))
		var h1 := half * (1.0 - absf(next - mid) / (span * 0.5))
		var nm := _side_n[int(at) * sides + side]
		var p0 := _on_bark(side, x - on, at - h0, 0.004)
		var p1 := _on_bark(side, next - on, at - h1, 0.004)
		var p2 := _on_bark(side, x - on, at + h0, 0.004)
		var p3 := _on_bark(side, next - on, at + h1, 0.004)
		var m := Vector2((p0.x + p3.x) * 0.5, (p0.z + p3.z) * 0.5)
		if h0 > 0.0001:
			tri(p0, p2, p1, nm, cc, cc, cc, Vector3.ZERO, WOOD, m)
		if h1 > 0.0001:
			tri(p1, p2, p3, nm, cc, cc, cc, Vector3.ZERO, WOOD, m)
		x = next


## The bark's own quiet marks, and the moss that climbs it: tongues of two tones, each to a height of its own, higher on the side
## the sun does not reach. `ring_m` metres from ring to ring.
func _skin(ring_m: float, moss: float) -> void:
	var sides: int = (_rings[0] as PackedVector3Array).size()
	var high := minf(float(_rings.size() - 1) * 0.72, 4.2 / ring_m)       # where one stands before it
	stream(150)
	if bark_skin == "lattice":
		_lattice(ring_m, high, sides)
	var count: int = {"furrow": 64, "plate": 38, "scar": 9, "dash": int(num("marks", 24.0) * 2.2)}.get(bark_skin, 0)
	for i in count:
		var s := int(r() * 0.999 * float(sides))
		var at := rr(0.12, high)
		var base := _side_c[int(at) * sides + s]
		var u := r()
		var tone := r()
		var wide := r()
		var long := r()
		if bark_skin == "dash":
			# Birch: lying dashes, thin to their ends, thick near the foot and fine above, some round half the trunk.
			at = rr(0.05, float(_rings.size() - 1) * 0.80) if tone > 0.35 else rr(0.05, 2.2 / ring_m)
			var low := 1.0 - clampf(at / (float(_rings.size() - 1) * 0.6), 0.0, 1.0)
			var round_m := float(sides) * (lerpf(0.15, 0.32, wide) if long < 0.75 else lerpf(0.42, 0.62, wide))
			var ink := col("mark", r(), 1.2)
			_dash(s, u, round_m, at, lerpf(0.005, 0.015, low) * lerpf(0.6, 1.4, r()) / ring_m, Color(ink.r, ink.g, ink.b, 0.85))
		elif bark_skin == "furrow":
			# A furrow is a narrow cleft that opens and closes again, never a painted bar with square ends.
			var w := lerpf(0.05, 0.13, wide)
			var u0 := lerpf(0.05, 0.95 - w, u)
			var k := 0.70 if tone < 0.6 else 1.24
			var cc := Color(base.r * k, base.g * k, base.b * k, 0.8)
			var tall := lerpf(0.30, 0.95, long) / ring_m
			var open := at + tall * lerpf(0.30, 0.55, wide)
			_patch(s, Vector2(u0 + w * 0.45, u0 + w * 0.55), Vector2(u0, u0 + w), at, open, cc, cc, 0.010)
			_patch(s, Vector2(u0, u0 + w), Vector2(u0 + w * 0.62, u0 + w * 0.70), open, at + tall, cc, cc, 0.010)
		elif bark_skin == "plate":
			var w2 := lerpf(0.34, 0.62, wide)
			var u1 := lerpf(0.04, 0.96 - w2, u)
			var k2 := 0.58 if tone < 0.55 else 1.36
			var c2 := Color(base.r * k2, base.g * k2, base.b * k2, 0.82)
			_patch(s, Vector2(u1, u1 + w2), Vector2(u1 + 0.05, u1 + w2 - 0.04), at, at + lerpf(0.14, 0.34, long) / ring_m, c2, c2, 0.010)
		else:
			# A branch once grew here: a wide flat eye, and a thinner brow over it, no two alike.
			var span := lerpf(0.55, 1.25, wide)
			var eye := lerpf(0.022, 0.050, long)
			_dash(s, u - span * 0.5, span, at, eye / ring_m, Color(base.r * 0.74, base.g * 0.74, base.b * 0.74, 0.84))
			_dash(s, u - span * lerpf(0.60, 0.72, tone), span * 1.32, at + (eye * 2.0 + 0.035) / ring_m, eye * 0.32 / ring_m, Color(base.r * 0.82, base.g * 0.82, base.b * 0.82, 0.84))
	if moss <= 0.0:
		return
	stream(170)
	for s in sides:
		# One closed coat round the foot, and out of it tongues that run up and end in the bark's own colour. (Tongues from the ground up,
		# with bare wood between them, striped a trunk green and black like a mattress.)
		var shade := clampf(0.5 - _side_n[s].z * 0.7, 0.0, 1.0)
		var cut := rr(0.36, 0.64)
		var wood := _side_c[s]
		var reach := moss * lerpf(0.55, 2.3, shade)
		var coat := reach * rr(0.42, 0.56)
		var g0 := col("moss", r(), 0.62)
		var g1 := wood.lerp(col("moss", r(), 0.84), 0.45)
		g0.a = 0.62
		g1.a = 0.8
		_patch(s, Vector2(0.0, 1.0), Vector2(0.0, 1.0), 0.0, coat / ring_m, g0, g1, 0.014)
		for j in 2:
			var span := Vector2(0.0, cut) if j == 0 else Vector2(cut, 1.0)
			var wide_m := span.y - span.x
			var tip := span.x + wide_m * rr(0.25, 0.75)
			var c4 := wood.lerp(g1, 0.25)
			c4.a = 0.85
			_patch(s, span, Vector2(tip - wide_m * 0.09, tip + wide_m * 0.09), coat / ring_m, (coat + reach * rr(0.20, 0.95)) / ring_m, g1, c4, 0.0138)


## Ash: ridges that part and meet again and leave upright hollows between them. The strands of two sides meet at their shared edge, each
## time at another height, thick and thin, and many are missing, so that it is a bark and no net. A young stem is nearly smooth.
func _lattice(ring_m: float, high: float, sides: int) -> void:
	var foot: PackedVector3Array = _rings[1]
	var side_m := foot[0].distance_to(foot[1])
	var cell := maxf(side_m * 2.2, 0.24) / ring_m
	var rows := int(high / cell)
	var gaps := lerpf(0.62, 0.26, clampf((side_m - 0.07) / 0.09, 0.0, 1.0))
	var meet := PackedFloat32Array()                      # where the strands meet on each edge, row by row
	for s in sides:
		for k in rows + 1:
			meet.append((float(k) + 0.2 + rr(-0.34, 0.34)) * cell)
	for s in sides:
		var s2 := posmod(s + 1, sides)
		for k in rows:
			var base := _side_c[int((float(k) + 0.2) * cell) * sides + s]
			for j in 2:
				var w := rr(0.07, 0.25)
				var w2 := w * rr(0.45, 1.0)
				var dark := rr(0.56, 0.76)
				if r() < gaps:
					continue
				var a0 := meet[(s if j == 0 else s2) * (rows + 1) + k]
				var a1 := meet[(s2 if j == 0 else s) * (rows + 1) + k + 1]
				var left := Vector2(0.0, w)
				var right := Vector2(1.0 - w, 1.0)
				var left2 := Vector2(0.0, w2)
				var right2 := Vector2(1.0 - w2, 1.0)
				var cc := Color(base.r * dark, base.g * dark, base.b * dark, 0.82)
				_patch(s, left if j == 0 else right, right2 if j == 0 else left2, a0, a1, cc, cc, 0.010 + 0.002 * float(j))
			if r() > gaps + 0.25:
				var k2 := rr(1.14, 1.34) if r() < 0.6 else rr(0.62, 0.78)
				var c2 := Color(base.r * k2, base.g * k2, base.b * k2, 0.8)
				var at := (float(k) + rr(0.2, 0.9)) * cell
				var u := rr(0.12, 0.72)
				_patch(s, Vector2(u, u + rr(0.08, 0.18)), Vector2(u + 0.03, u + rr(0.06, 0.12)), at, at + rr(0.4, 1.1) * cell, c2, c2, 0.008)


static func along(pts: PackedVector3Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * float(pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - float(i))
