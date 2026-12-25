extends RefCounted
## The shapes of the biome flora variants (data/themes/fantasy/lands/biome_flora.json, docs/cloud/l/FLORA.md): each
## form grows one plant or rock in a VoxelVolume from shape fills, as the Flora kit grows Belorgard's trees, in the
## same 1/16 m voxels. A form knows roles (bark, leaf, strand, stone...), never species: the data names the variant
## and picks the palette group of every role. Every number of a variant is in its `p`; the rest is hashed from its
## seed (Flora.rnd), so a variant is the same on every machine and every run.
##
## Coordinates: `c` the column of the trunk (x = z = c), `gy` the ground top (the first air is gy + 1), y up.

const CLEAR := 30.0                  # Flora.CLEAR: a person walks under every bough of a tree that keeps it

var vol: VoxelVolume
var size: Vector3i
var g := {}                          # role -> PackedInt32Array of palette ids
var c := 64
var gy := 2
var sd := 1
var p := {}


static func rnd(s: int, k: int) -> float:
	return VoxelVolume.hash3(s, k * 31 + 7, 913)


func r(k: int) -> float:
	return rnd(sd, k)


func num(key: String, dflt: float) -> float:
	return float(p.get(key, dflt))


func has(role: String) -> bool:
	return g.has(role) and not (g[role] as PackedInt32Array).is_empty()


func one(role: String, k: int) -> PackedInt32Array:
	var ids: PackedInt32Array = g[role]
	return PackedInt32Array([ids[k % ids.size()]])


func build(form: String) -> void:
	match form:
		"birch": _birch()
		"spire": _spire()
		"windbent": _windbent()
		"round": _round()
		"knees", "stilts": _knees()
		"flat_crown": _flat_crown()
		"palm": _palm()
		"column": _column()
		"snag": _snag()
		"buttress": _buttress()
		"tree_fern": _tree_fern()
		"twisted": _twisted()
		"weeping": _weeping()
		"mound": _mound()
		"clump": _clump()
		"tangle": _tangle()
		"bigleaf": _bigleaf()
		"tor": _tor()
		"rounded", "bedded": _rounded()
		"hoodoo": _hoodoo()
		"columns": _columns()
		"bearded": _bearded()
		"paddles": _paddles()
		"rosette": _rosette()
		"whips": _whips()
		"shards", "ice": _shards()
		"cap": _toadstool()
		"graves": _graves()
		"deadfall": _log()
		_: push_warning("biome flora: unknown form %s" % form)


func _base() -> Vector3:
	return Vector3(c + 0.5, gy - 2, c + 0.5)


## A crooked limb as a chain of tapers through `pts`, radius from ra to rb.
func _chain(pts: Array, ra: float, rb: float, ids: PackedInt32Array, s: int) -> void:
	var n := pts.size() - 1
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		vol.fill_taper(pts[i], pts[i + 1], lerpf(ra, rb, t0), lerpf(ra, rb, t1), ids, s + i)


## A hanging strand from `top` straight down `length` voxels (two voxels thick, so the 1/8 m mesh keeps it), never
## below `lowest`. Returns its lowest point.
func _strand(top: Vector3, length: float, ids: PackedInt32Array, lowest: float, s: int) -> Vector3:
	var bottom := top - Vector3(0, length, 0)
	bottom.y = maxf(bottom.y, lowest)
	if bottom.y >= top.y - 1.0:
		return top
	var sway := Vector3((rnd(s, 1) - 0.5) * 2.0, 0, (rnd(s, 2) - 0.5) * 2.0)
	vol.fill_taper(top, top.lerp(bottom, 0.5) + sway, 1.05, 1.0, ids, s)
	vol.fill_taper(top.lerp(bottom, 0.5) + sway, bottom + sway * 1.5, 1.0, 0.95, ids, s + 1)
	return bottom + sway * 1.5


# ------------------------------------------------------------------ trees

## True birch: a slender chalk-white trunk, black at the foot and barred with black marks, upswept branches, an airy
## crown of many small leaf clusters and fine weeping twigs.
func _birch() -> void:
	var h := num("height", 96) * (0.9 + r(1) * 0.2)
	var bend := Vector3(r(2) - 0.5, 0, r(3) - 0.5) * 10.0
	var base := _base()
	var mid := base + Vector3(0, h * 0.5, 0) + bend * 0.35
	var top := base + Vector3(0, h, 0) + bend
	vol.fill_taper(base, mid, 3.0, 2.4, g["bark"], sd)
	vol.fill_taper(mid, top, 2.4, 1.0, g["bark"], sd + 1)
	# The black foot: rough dark bark up the first half metre.
	vol.fill_taper(base, base + Vector3(0, 9 + r(4) * 4, 0) + bend * 0.03, 3.4, 2.7, g["mark"], sd + 2)
	# Black marks: short horizontal bars on the white.
	var marks := int(num("marks", 24))
	for i in marks:
		var t := 0.08 + 0.82 * r(100 + i)
		var at := base.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(top, (t - 0.5) * 2.0)
		var rad := lerpf(2.9, 1.4, t)
		var a := r(200 + i) * TAU
		var span := 0.7 + r(300 + i) * 0.8
		var p1 := at + Vector3(cos(a), 0, sin(a)) * (rad - 0.2)
		var p2 := at + Vector3(cos(a + span), 0, sin(a + span)) * (rad - 0.2)
		vol.fill_taper(p1, p2, 0.85, 0.85, one("mark", i), sd + 400 + i)
	var n := 8 + int(r(5) * 3.0)
	var lo := minf(0.95, (CLEAR + 6.0) / h)
	for i in n:
		var t := lerpf(maxf(0.45, lo), 0.95, float(i) / n)
		var a := i * 2.4 + r(10 + i)
		var at := base.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(top, (t - 0.5) * 2.0)
		var reach := 11.0 * (1.15 - t) + 5.0
		var end := at + Vector3(cos(a) * reach, 7.0 + r(20 + i) * 4.0, sin(a) * reach)
		vol.fill_taper(at, end, 1.2, 0.7, g["bark"], sd + i)
		if num("bare", 0.0) > 0.5:
			for w in 3:
				vol.fill_taper(at.lerp(end, 0.6 + 0.2 * w), end + Vector3(cos(a + w - 1.0) * 6.0, 5.0 + w * 2.0, sin(a + w - 1.0) * 6.0), 0.8, 0.5, g["bark"], sd + i * 9 + w)
			continue
		# An airy crown: a few small rough clusters per branch, never one ball.
		for k in 3:
			var cc := at.lerp(end, 0.55 + 0.25 * k) + Vector3((r(30 + i * 5 + k) - 0.5) * 6.0, 2.0 + k * 2.0, (r(40 + i * 5 + k) - 0.5) * 6.0)
			var rr := 3.6 + r(50 + i * 5 + k) * 2.2
			vol.fill_blob(cc, Vector3(rr, rr * 0.75, rr), g["leaf"], 0.58, sd + i * 7 + k, true)
		# Weeping twigs from the branch end.
		if has("twig") and i % 2 == 0:
			_strand(end + Vector3(0, -1, 0), 8.0 + r(60 + i) * 8.0, g["twig"], gy + 1 + CLEAR + 2.0, sd + 500 + i)


## Spire conifers: a straight bole under many narrow tiers that taper to a point. `droop` lengthens each tier into a
## skirt (spruce); `rough` opens the tiers (larch); with a snow role the top of every tier carries snow.
func _spire() -> void:
	var h := num("height", 120) * (0.92 + r(1) * 0.16)
	var base := _base()
	vol.fill_taper(base, base + Vector3(0, h, 0), 3.2, 0.8, g["bark"], sd)
	var tiers := int(num("tiers", 10))
	var start := maxf(h * 0.2, CLEAR + 2.0)
	var width := num("width", 16) * (0.9 + r(4) * 0.2)
	var step := (h - start) / (tiers + 0.5)
	var droop := num("droop", 1.5)
	var rough := num("rough", 0.25)
	for i in tiers:
		var t := float(i) / tiers
		var rad := width * (1.0 - t * num("taper", 0.85))
		var by := base.y + start + i * step
		vol.fill_cone(Vector3(base.x, by, base.z), step * droop, rad, 1.0, g["needle"], rough, sd + i * 13, true)
	vol.fill_cone(Vector3(base.x, base.y + h - step * 0.5, base.z), step * 1.6, 2.6, 0.5, g["needle"], 0.1, sd + 99, true)
	if has("snow"):
		_snow(g["needle"], g["snow"], num("snow", 0.8))


## Snow on every face of `on` that looks at the sky (and a voxel more on most): white ledges on each tier.
func _snow(on: PackedInt32Array, snow: PackedInt32Array, frac: float) -> void:
	var set_on := {}
	for id in on:
		set_on[id] = true
	var d := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	for z in size.z:
		for x in sx:
			for y in range(size.y - 2, gy, -1):
				var i := x + sx * z + sxz * y
				if set_on.has(d[i]) and d[i + sxz] == 0:
					var hsh := VoxelVolume.hash3(x, y + sd, z)
					if hsh < frac:
						d[i] = snow[int(hsh * 17.0) % snow.size()]
						if hsh < frac * 0.55:
							d[i + sxz] = snow[0]
	vol.set_data(d)


## Wind-bent: a trunk thrown downwind (+x) in a few crooked steps, the crown streaming after it in flat pads, bare
## dead stubs on the weather side. `umbrella` lifts it into a tall stunted pine with a flat sheared top.
func _windbent() -> void:
	var h := num("height", 40) * (0.9 + r(1) * 0.2)
	var reach := num("reach", 26)
	var crown := num("crown", 11)
	var base := _base()
	var umb := num("umbrella", 0) > 0.5
	var pts: Array = [base]
	var lift := h if umb else h * 0.75
	pts.append(base + Vector3(reach * 0.1, lift * 0.45, (r(2) - 0.5) * 4.0))
	pts.append(base + Vector3(reach * 0.3, lift * 0.8, (r(3) - 0.5) * 6.0))
	pts.append(base + Vector3(reach * 0.65, lift * 1.0, (r(4) - 0.5) * 6.0))
	pts.append(base + Vector3(reach, lift * (0.95 if umb else 0.88), (r(5) - 0.5) * 6.0))
	_chain(pts, 4.2 if umb else 4.6, 1.4, g["bark"], sd)
	# Crown pads streaming downwind, flat on top.
	var pads := 5 if umb else 4
	for i in pads:
		var t := 0.35 + 0.65 * float(i) / (pads - 1)
		var at: Vector3 = _along(pts, t)
		var rr := crown * (0.75 + r(10 + i) * 0.4) * (1.0 - 0.25 * absf(t - 0.7))
		var flat := 0.34 if umb else 0.5
		var cc := at + Vector3(rr * 0.35, rr * flat * 0.6, (r(20 + i) - 0.5) * 4.0)
		vol.fill_blob(cc, Vector3(rr * 1.15, rr * flat, rr * 0.8), g["leaf"], 0.32, sd + i, true)
	# Low skirts for the krummholz: the mat that hugs the ground on the lee side.
	if not umb:
		for i in 2:
			var cc2 := base + Vector3(reach * (0.35 + 0.35 * i), 6.0 + r(30 + i) * 2.0, (r(31 + i) - 0.5) * 8.0)
			vol.fill_blob(cc2, Vector3(crown * 0.9, crown * 0.45, crown * 0.7), g["leaf"], 0.35, sd + 40 + i, true)
	if has("dead"):
		for i in 2 + int(r(6) * 2.0):
			var at2: Vector3 = _along(pts, 0.3 + 0.5 * r(50 + i))
			var to := at2 + Vector3(-8.0 - r(60 + i) * 6.0, 3.0 + r(70 + i) * 5.0, (r(80 + i) - 0.5) * 8.0)
			vol.fill_taper(at2, to, 1.3, 0.7, g["dead"], sd + 90 + i)


## A point a fraction `t` along a polyline.
static func _along(pts: Array, t: float) -> Vector3:
	var n := pts.size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


## Round-crowned broadleaf: one dense dome over a straight bole and a few limbs; `tall` stretches the dome upright;
## berries freckle its outside.
func _round() -> void:
	var h := num("height", 56) * (0.9 + r(1) * 0.2)
	var base := _base()
	var lean := Vector3(r(2) - 0.5, 0, r(3) - 0.5) * 5.0
	var top := base + Vector3(0, h, 0) + lean
	vol.fill_taper(base, top, 3.8, 2.0, g["bark"], sd)
	for k in 3:
		var a := k * TAU / 3.0 + r(4 + k)
		vol.fill_taper(base + Vector3(0, 4, 0), base + Vector3(cos(a) * 7.0, 0.5, sin(a) * 7.0), 2.4, 1.0, g["bark"], sd + 10 + k)
	var crown := num("crown", 18)
	var tall := num("tall", 1.0)
	var limbs := int(num("limbs", 3))
	var cy := maxf(top.y, gy + 1 + CLEAR + crown * tall * 0.75)
	for i in limbs:
		var a2 := i * TAU / limbs + r(20 + i)
		var from := base.lerp(top, 0.7)
		from.y = maxf(from.y, gy + 1 + CLEAR + 3.0)
		vol.fill_taper(from, Vector3(base.x + cos(a2) * crown * 0.5, cy - 2.0, base.z + sin(a2) * crown * 0.5), 2.0, 1.1, g["bark"], sd + 30 + i)
	var cc := Vector3(top.x, cy, top.z)
	if num("lumps", 0.0) > 0.0:
		# A crown of boughs, each its own clump with sky between: a smooth ball reads as clipped topiary.
		var levels := maxi(2, int(round(tall * 2.0)))
		for lv in levels:
			_lumps(cc + Vector3((r(60 + lv) - 0.5) * crown * 0.5, (float(lv) - 0.5 * float(levels - 1)) * crown * 0.62, (r(66 + lv) - 0.5) * crown * 0.5),
				crown * (1.0 - 0.22 * absf(float(lv) - 0.35 * float(levels - 1))), sd + 40 + lv * 120)
	else:
		vol.fill_blob(cc, Vector3(crown, crown * tall * 0.78, crown), g["leaf"], 0.22, sd + 40, true)
	for i in (0 if num("lumps", 0.0) > 0.0 else 3):
		var a3 := i * TAU / 3.0 + r(50 + i)
		vol.fill_blob(cc + Vector3(cos(a3) * crown * 0.5, crown * tall * 0.25, sin(a3) * crown * 0.5), Vector3(crown * 0.6, crown * tall * 0.5, crown * 0.6), g["leaf"], 0.3, sd + 51 + i, true)
	if has("berry"):
		_freckle(g["leaf"], g["berry"], num("berries", 0.08), 3 if num("lumps", 0.0) > 0.0 else 2)


## Swaps a share of the outward-facing voxels of `on` for `accent`.
func _freckle(on: PackedInt32Array, accent: PackedInt32Array, frac: float, grain := 2, whole_cell := false) -> void:
	var set_on := {}
	for id in on:
		set_on[id] = true
	var d := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	for y in range(1, size.y - 1):
		for z in range(1, size.z - 1):
			for x in range(1, sx - 1):
				var i := x + sx * z + sxz * y
				if not set_on.has(d[i]):
					continue
				if d[i + 1] != 0 and d[i - 1] != 0 and d[i + sx] != 0 and d[i - sx] != 0 and d[i + sxz] != 0:
					continue
				var hsh := VoxelVolume.hash3(x / grain + sd, y / grain, z / grain)
				if hsh < frac:
					var aid: int = accent[int(hsh * 31.0) % accent.size()]
					if whole_cell:
						# Every solid voxel of the 1/8 m cell takes the accent, so the mesh grid keeps it (glow).
						var x0 := (x / 2) * 2
						var y0 := (y / 2) * 2
						var z0 := (z / 2) * 2
						for cy in 2:
							for cz in 2:
								for cx in 2:
									var j := (x0 + cx) + sx * (z0 + cz) + sxz * (y0 + cy)
									if j < d.size() and d[j] != 0:
										d[j] = aid
					else:
						d[i] = aid
	vol.set_data(d)


## Bog tree: a swollen, buttressed foot standing in a ring of knees, a tall narrow crown, moss hanging from the
## lower boughs.
func _knees() -> void:
	var h := num("height", 92) * (0.9 + r(1) * 0.2)
	var base := _base()
	vol.fill_cone(base, 16.0, 9.5, 3.4, g["bark"], 0.25, sd)
	vol.fill_taper(base, base + Vector3(0, h, 0), 3.6, 1.0, g["bark"], sd + 1)
	var knees := int(num("knees", 6))
	for i in knees:
		var a := i * TAU / knees + r(10 + i) * 0.8
		var d := 11.0 + r(20 + i) * 8.0
		var kb := Vector3(base.x + cos(a) * d, base.y, base.z + sin(a) * d)
		vol.fill_cone(kb, 6.0 + r(30 + i) * 6.0, 2.4, 0.8, g["bark"], 0.1, sd + 40 + i)
		# A root runs from the foot to each knee, just under the surface.
		vol.fill_taper(base + Vector3(0, 2.5, 0), kb + Vector3(0, 2.5, 0), 1.8, 1.4, g["bark"], sd + 50 + i)
	# An open, uneven crown: clusters on boughs at hashed heights round the upper bole, wider and longer low down,
	# a few leaning one way, some gaps; moss hangs from the lowest boughs.
	var lo := maxf(h * 0.4, CLEAR + 8.0)
	var lean := Vector3(r(5) - 0.5, 0, r(6) - 0.5) * 6.0
	var n := 13
	for k in n:
		var t := clampf(float(k) / (n - 1) + (r(60 + k) - 0.5) * 0.12, 0.0, 1.0)
		var y := base.y + lerpf(lo, h, t)
		var aq := r(70 + k) * TAU
		var reach := lerpf(14.0, 3.0, t) * (0.6 + r(75 + k) * 0.7)
		var from := Vector3(base.x, y - 5.0, base.z) + lean * t
		var bough := from + Vector3(cos(aq) * reach, 3.0 + r(78 + k) * 4.0, sin(aq) * reach)
		vol.fill_taper(from, bough, 1.4, 0.8, g["bark"], sd + 80 + k)
		var cr := lerpf(8.5, 4.0, t) * (0.7 + r(85 + k) * 0.6)
		vol.fill_blob(bough + Vector3(0, cr * 0.25, 0), Vector3(cr * (0.9 + r(87 + k) * 0.4), cr * 0.6, cr * (0.9 + r(89 + k) * 0.4)), g["leaf"], 0.52, sd + 90 + k, true)
		if t < 0.35 and has("moss"):
			for m in 2:
				var at := bough.lerp(from, 0.3 + 0.4 * m) - Vector3(0, 1.5, 0)
				_strand(at, 8.0 + r(110 + k * 3 + m) * 10.0, g["moss"], gy + 1 + CLEAR, sd + 120 + k * 3 + m)
	vol.fill_blob(base + Vector3(0, h + 1.0, 0) + lean, Vector3(3.5, 3.0, 3.5), g["leaf"], 0.4, sd + 140, true)


## Flat crown: a short bole forking into angled limbs that hold one wide, thin, flat-topped canopy.
func _flat_crown() -> void:
	var h := num("height", 56) * (0.9 + r(1) * 0.2)
	var spread := num("spread", 26)
	var base := _base()
	var fork := base + Vector3((r(2) - 0.5) * 4.0, h * 0.5, (r(3) - 0.5) * 4.0)
	vol.fill_taper(base, fork, 3.6, 2.6, g["bark"], sd)
	var limbs := 3
	var top_y := base.y + h
	for i in limbs:
		var a := i * TAU / limbs + r(10 + i)
		var d := spread * (0.45 + r(20 + i) * 0.25)
		var end := Vector3(base.x + cos(a) * d, top_y - r(30 + i) * 4.0, base.z + sin(a) * d)
		var knee := fork.lerp(end, 0.5) + Vector3(0, -2.0, 0)
		_chain([fork, knee, end], 2.4, 1.2, g["bark"], sd + 40 + i * 3)
		vol.fill_blob(end + Vector3(0, 2.5, 0), Vector3(spread * 0.55, 3.6, spread * 0.5), g["leaf"], 0.28, sd + 60 + i, true)
	vol.fill_blob(Vector3(base.x, top_y + 2.5, base.z), Vector3(spread * 0.7, 3.2, spread * 0.65), g["leaf"], 0.3, sd + 70, true)


## Palm: a ringed trunk curving up from a lean, a fountain of arching fronds with leaflets, a cluster of fruit.
func _palm() -> void:
	var h := num("height", 110) * (0.9 + r(1) * 0.2)
	var lean := num("lean", 16) * (0.6 + r(2) * 0.6)
	var a0 := r(3) * TAU
	var dir := Vector3(cos(a0), 0, sin(a0))
	var base := _base()
	var segs := 14
	var prev := base
	for i in segs:
		var t := float(i + 1) / segs
		var pt := base + dir * lean * t * t + Vector3(0, h * t, 0)
		var role := "ring" if i % 2 == 1 else "bark"
		vol.fill_taper(prev, pt, lerpf(3.4, 2.3, float(i) / segs), lerpf(3.4, 2.3, t), one(role, i / 2), sd + i)
		prev = pt
	var top := prev
	vol.fill_blob(top + Vector3(0, 1, 0), Vector3(3.6, 3.0, 3.6), g["leaf"], 0.2, sd + 30, true)
	var fronds := int(num("fronds", 9))
	for f in fronds:
		var a := f * TAU / fronds + r(40 + f) * 0.5
		var fd := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-fd.z, 0, fd.x)
		var length := 26.0 + r(50 + f) * 10.0
		var rise := 5.0 + r(60 + f) * 4.0
		var pts: Array = []
		for k in 7:
			var u := float(k) / 6.0
			pts.append(top + fd * length * u + Vector3(0, rise * sin(u * PI * 0.8) - u * u * 14.0, 0))
		_chain(pts, 1.4, 1.0, g["leaf"], sd + 70 + f * 9)
		# Leaflets hang from both edges of the rib.
		for k in range(2, 6):
			var at: Vector3 = pts[k]
			for sgn: float in [-1.0, 1.0]:
				vol.fill_taper(at, at + side * sgn * 4.0 + Vector3(0, -3.5, 0) + fd * 1.5, 1.0, 0.8, g["leaf"], sd + 200 + f * 13 + k, true)
	if has("fruit"):
		for k in 4:
			var aa := k * TAU / 4.0 + r(300 + k)
			vol.fill_blob(top + Vector3(cos(aa) * 3.0, -3.0, sin(aa) * 3.0), Vector3(1.8, 1.8, 1.8), g["fruit"], 0.1, sd + 310 + k)


## Columnar succulent: a ribbed column with arms that turn up, a crown of pale flowers.
func _column() -> void:
	var h := num("height", 80) * (0.85 + r(1) * 0.3)
	var base := _base()
	var rad := 4.6
	vol.fill_taper(base, base + Vector3(0, h, 0), rad, rad * 0.92, g["body"], sd)
	vol.fill_blob(base + Vector3(0, h, 0), Vector3(rad * 0.92, 3.2, rad * 0.92), g["body"], 0.05, sd + 1)
	var arms := int(num("arms", 2))
	var tips: Array = [base + Vector3(0, h + 2.0, 0)]
	for i in arms:
		var a := i * TAU / arms + r(10 + i) * 1.4
		var d := Vector3(cos(a), 0, sin(a))
		var y0 := h * (0.3 + r(20 + i) * 0.3)
		var out := 9.0 + r(30 + i) * 4.0
		var up := 14.0 + r(40 + i) * 16.0
		var p0 := base + Vector3(0, y0, 0)
		var p1 := p0 + d * out + Vector3(0, 2.0, 0)
		var p2 := p1 + Vector3(0, up, 0)
		vol.fill_taper(p0, p1, 3.3, 3.2, g["body"], sd + 50 + i)
		vol.fill_taper(p1, p2, 3.3, 3.0, g["body"], sd + 60 + i)
		vol.fill_blob(p2, Vector3(3.0, 2.2, 3.0), g["body"], 0.05, sd + 70 + i)
		tips.append(p2 + Vector3(0, 2.0, 0))
	# Ribs: darker vertical lines round the main column.
	for k in 10:
		var a2 := k * TAU / 10.0
		var o := Vector3(cos(a2), 0, sin(a2)) * (rad - 0.2)
		vol.fill_taper(base + o, base + o * 0.95 + Vector3(0, h - 1.0, 0), 0.75, 0.7, one("rib", k), sd + 80 + k)
	if has("flower"):
		for t: Vector3 in tips:
			for k in 3:
				var aa := k * TAU / 3.0 + r(90 + k)
				vol.fill_box(Vector3i(t + Vector3(cos(aa) * 1.5, 0, sin(aa) * 1.5)), Vector3i(t + Vector3(cos(aa) * 1.5, 1, sin(aa) * 1.5)), (g["flower"] as PackedInt32Array)[k % (g["flower"] as PackedInt32Array).size()])


## Snag: a twisted, wind-scoured trunk on splayed roots, crooked bare limbs; a few live tufts (a juniper) or ember
## cracks glowing in charred wood.
func _snag() -> void:
	var h := num("height", 60) * (0.9 + r(1) * 0.2)
	var base := _base()
	var pts: Array = [base]
	var off := Vector3.ZERO
	for k in 4:
		off += Vector3((r(10 + k) - 0.5) * 9.0, 0, (r(20 + k) - 0.5) * 9.0)
		pts.append(base + Vector3(0, h * float(k + 1) / 4.0, 0) + off)
	_chain(pts, 4.6, 1.4, g["bark"], sd)
	var roots := int(num("roots", 3))
	for i in roots:
		var a := i * TAU / roots + r(30 + i)
		var mid := base + Vector3(cos(a) * 7.0, 4.0, sin(a) * 7.0)
		_chain([base + Vector3(0, 6, 0), mid, base + Vector3(cos(a) * 15.0, 1.0, sin(a) * 15.0)], 2.6, 1.0, g["bark"], sd + 40 + i * 3)
	var ends: Array = []
	for i in 4:
		var at: Vector3 = _along(pts, 0.5 + 0.13 * i)
		var a2 := i * 1.9 + r(50 + i) * 2.0
		var mid2 := at + Vector3(cos(a2) * 8.0, 6.0 + r(60 + i) * 5.0, sin(a2) * 8.0)
		var end := mid2 + Vector3(cos(a2 + 0.9) * 6.0, 4.0 + r(70 + i) * 4.0, sin(a2 + 0.9) * 6.0)
		_chain([at, mid2, end], 1.8, 0.8, g["bark"], sd + 80 + i * 3)
		ends.append(end)
	var tufts := int(num("tufts", 0))
	if has("leaf"):
		for i in mini(tufts, ends.size()):
			var e: Vector3 = ends[i]
			vol.fill_blob(e + Vector3(0, 1.5, 0), Vector3(5.0, 3.6, 5.0), g["leaf"], 0.3, sd + 120 + i, true)
	if has("ember"):
		_freckle(g["bark"], g["ember"], num("embers", 0.04), 2, true)


## Emergent jungle giant: a pale bole on tall plank buttresses, a high spreading crown in flat layers, lianas hanging
## from its limbs, red epiphytes in the forks.
func _buttress() -> void:
	var h := num("height", 210) * (0.95 + r(1) * 0.1)
	var base := _base()
	var top := base + Vector3((r(2) - 0.5) * 6.0, h * 0.82, (r(3) - 0.5) * 6.0)
	vol.fill_taper(base, top, 7.5, 4.0, g["bark"], sd)
	var fins := int(num("fins", 5))
	for f in fins:
		var a := f * TAU / fins + r(10 + f) * 0.6
		var d := Vector3(cos(a), 0, sin(a))
		var reach := 22.0 + r(20 + f) * 10.0
		var high := 34.0 + r(30 + f) * 16.0
		# A plank: tapers from the bole at falling heights to the ground at growing distances.
		for k in 9:
			var u := float(k) / 8.0
			var from := base + Vector3(0, high * (1.0 - u) + 3.0, 0) + d * 4.0
			var to := base + d * (6.0 + reach * u) + Vector3(0, 2.0, 0)
			vol.fill_taper(from, to, 1.5, 1.3, g["bark"], sd + 40 + f * 9 + k)
	# Limbs and the layered crown.
	var limbs := 5
	var ends: Array = []
	for i in limbs:
		var a2 := i * TAU / limbs + r(60 + i) * 0.9
		var from2 := base.lerp(top, 0.78 + r(70 + i) * 0.2)
		var len2 := 30.0 + r(80 + i) * 22.0
		var end := from2 + Vector3(cos(a2) * len2, 18.0 + r(90 + i) * 14.0, sin(a2) * len2)
		var mid := from2.lerp(end, 0.5) + Vector3(0, 3.0, 0)
		_chain([from2, mid, end], 3.2, 1.6, g["bark"], sd + 100 + i * 3)
		ends.append(end)
		_lumps(end + Vector3(0, 4.0, 0), 15.0 * (0.85 + r(110 + i) * 0.3), sd + 1000 + i * 40)
		if has("accent"):
			vol.fill_blob(from2.lerp(end, 0.3) + Vector3(0, 3.0, 0), Vector3(2.4, 2.0, 2.4), g["accent"], 0.2, sd + 130 + i, true)
	vol.fill_taper(top, top + Vector3(0, 24.0, 0), 4.0, 2.4, g["bark"], sd + 139)
	_lumps(top + Vector3(0, 27.0, 0), 18.0, sd + 1400)
	# Lianas: from the limbs straight down, ending over head height.
	if has("liana"):
		var n := int(num("lianas", 12))
		for k in n:
			var e: Vector3 = ends[k % ends.size()]
			var from3: Vector3 = (top as Vector3).lerp(e, 0.35 + 0.6 * r(150 + k))
			from3.y -= 2.0
			_strand(from3, 50.0 + r(160 + k) * 90.0, g["liana"], gy + 1 + CLEAR + 4.0, sd + 170 + k * 2)


## An emergent crown: a heap of overlapping lumpy clusters of mixed size round `c`, the higher ones narrower, so
## it reads as layered and deep from the side and ragged from below, never one disc.
func _lumps(cc: Vector3, rad: float, s: int) -> void:
	vol.fill_blob(cc, Vector3(rad * 0.75, rad * 0.5, rad * 0.75), g["leaf"], 0.45, s, true)
	for k in 9:
		var a := k * 2.4 + rnd(s, k) * 0.8
		var ring := rad * (0.45 + rnd(s, 20 + k) * 0.55)
		var up := (rnd(s, 40 + k) - 0.35) * rad * 0.55
		var lr := rad * (0.32 + rnd(s, 60 + k) * 0.3) * (1.0 - 0.3 * clampf(up / rad, 0.0, 1.0))
		vol.fill_blob(cc + Vector3(cos(a) * ring, up, sin(a) * ring), Vector3(lr, lr * (0.55 + rnd(s, 80 + k) * 0.25), lr), g["leaf"], 0.5, s + 1 + k, true)


## Tree fern: a slim fibrous trunk and a crown of long fronds arching out and down, leaflets along each.
func _tree_fern() -> void:
	var h := num("height", 60) * (0.9 + r(1) * 0.2)
	var base := _base()
	var bend := Vector3(r(2) - 0.5, 0, r(3) - 0.5) * 8.0
	var top := base + Vector3(0, h, 0) + bend
	_chain([base, base.lerp(top, 0.5) + bend * 0.2, top], 2.8, 2.2, g["bark"], sd)
	vol.fill_blob(top + Vector3(0, 1.0, 0), Vector3(3.2, 2.4, 3.2), g["leaf"], 0.2, sd + 5, true)
	var fronds := int(num("fronds", 10))
	for f in fronds:
		var a := f * TAU / fronds + r(10 + f) * 0.4
		var fd := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-fd.z, 0, fd.x)
		var length := 20.0 + r(20 + f) * 8.0
		var pts: Array = []
		for k in 6:
			var u := float(k) / 5.0
			pts.append(top + fd * length * u + Vector3(0, 5.0 * sin(u * PI * 0.9) - u * u * 9.0, 0))
		_chain(pts, 1.1, 0.9, g["leaf"], sd + 30 + f * 7)
		for k in range(1, 5):
			var at: Vector3 = pts[k]
			for sgn: float in [-1.0, 1.0]:
				vol.fill_taper(at, at + side * sgn * (4.0 - k * 0.5) + Vector3(0, -1.5, 0), 0.9, 0.7, g["leaf"], sd + 100 + f * 11 + k, true)


## Witchwood: a black trunk twisting as it climbs on clutching roots, branches that crook and curl back, sparse ember
## leaves, and strands hanging from the boughs, each with a bead at its end.
func _twisted() -> void:
	var h := num("height", 100) * (0.9 + r(1) * 0.2)
	var base := _base()
	var phase := r(2) * TAU
	var pts: Array = [base]
	var segs := 6
	for i in segs:
		var t := float(i + 1) / segs
		var sw := 7.0 * sin(t * 1.6)
		pts.append(base + Vector3(cos(phase + t * 4.2) * sw, h * t, sin(phase + t * 4.2) * sw))
	_chain(pts, 6.0, 1.4, g["bark"], sd)
	for i in 5:
		var a := i * TAU / 5.0 + r(10 + i)
		var d := Vector3(cos(a), 0, sin(a))
		_chain([base + Vector3(0, 8, 0), base + d * 8.0 + Vector3(0, 6.0, 0), base + d * 14.0 + Vector3(0, 1.0, 0), base + d * 18.0 + Vector3(0, -1.0, 0)], 3.0, 1.0, g["bark"], sd + 20 + i * 4)
	var branches := int(num("branches", 6))
	var hooks: Array = []
	for i in branches:
		var t := lerpf(maxf(0.42, (CLEAR + 6.0) / h), 0.9, float(i) / branches)
		var at: Vector3 = _along(pts, t)
		var a2 := phase + i * 2.3 + r(40 + i)
		var cur := at
		var bp: Array = [cur]
		var reach := 9.0 + r(50 + i) * 6.0
		for k in 4:
			a2 += 0.55 + r(60 + i * 4 + k) * 0.4          # every crook turns the same way: a curl
			cur += Vector3(cos(a2) * reach * (1.0 - k * 0.18), 5.0 - k * 2.6, sin(a2) * reach * (1.0 - k * 0.18))
			bp.append(cur)
		_chain(bp, 2.2, 0.9, g["bark"], sd + 80 + i * 5)
		hooks.append(bp)
		var lc: Vector3 = bp[int(num("leaf_at", 2))]
		var lr := num("leaf_r", 5.0)
		vol.fill_blob(lc + Vector3(0, lr * 0.6, 0), Vector3(lr, lr * 0.72, lr) * (0.8 + r(110 + i) * 0.4), g["leaf"], num("leaf_rough", 0.55), sd + 120 + i, true)
		for q in int(num("leaf_more", 0)):
			var lq: Vector3 = (bp[1 + q % 3] as Vector3).lerp(bp[2 + q % 3], 0.5)
			vol.fill_blob(lq + Vector3(0, lr * 0.5, 0), Vector3(lr, lr * 0.7, lr) * (0.7 + r(130 + i * 3 + q) * 0.4), g["leaf"], num("leaf_rough", 0.55), sd + 160 + i * 3 + q, true)
	if has("strand"):
		var charms := int(num("charms", 5))
		for k in charms:
			var bp2: Array = hooks[k % hooks.size()]
			var at2: Vector3 = bp2[1 + (k % 3)]
			var st := at2 - Vector3(0, 1.0, 0)
			var bottom := _strand(st, 10.0 + r(140 + k) * 12.0, g["strand"], gy + 1 + CLEAR + 2.0, sd + 150 + k * 2)
			if has("bead") and bottom != st:
				var b := Vector3i(bottom)
				var b0 := Vector3i((b.x / 2) * 2, (b.y / 2) * 2 - 2, (b.z / 2) * 2)
				vol.fill_box(b0, b0 + Vector3i(1, 3, 1), (g["bead"] as PackedInt32Array)[k % (g["bead"] as PackedInt32Array).size()])


## Weeping tree: a thick leaning bole, limbs arching up and out, a crown from which a curtain of long strands falls
## nearly to the ground.
func _weeping() -> void:
	var h := num("height", 76) * (0.9 + r(1) * 0.2)
	var base := _base()
	var lean := Vector3(r(2) - 0.5, 0, r(3) - 0.5) * 10.0
	var fork := base + Vector3(0, h * 0.45, 0) + lean
	vol.fill_taper(base, fork, 5.4, 3.8, g["bark"], sd)
	var limbs := 5
	var ends: Array = []
	for i in limbs:
		var a := i * TAU / limbs + r(10 + i) * 0.7
		var end := fork + Vector3(cos(a) * (14.0 + r(20 + i) * 6.0), h * 0.5 + r(30 + i) * 8.0, sin(a) * (14.0 + r(20 + i) * 6.0))
		_chain([fork, fork.lerp(end, 0.5) + Vector3(0, 6.0, 0), end], 2.8, 1.4, g["bark"], sd + 40 + i * 3)
		ends.append(end)
		vol.fill_blob(end, Vector3(13.0, 7.0, 13.0), g["leaf"], 0.35, sd + 60 + i, true)
	var n := int(num("strands", 40))
	var lift := num("lift", 0.0)           # how far off the ground the strands end: a walker sees under them
	for k in n:
		var e: Vector3 = ends[k % ends.size()]
		var a2 := r(100 + k) * TAU
		var rr := 3.0 + r(200 + k) * 8.0
		var top := e + Vector3(cos(a2) * rr, -2.0, sin(a2) * rr)
		top.x = clampf(top.x, 2.0, size.x - 3.0)
		top.z = clampf(top.z, 2.0, size.z - 3.0)
		_strand(top, top.y - (gy + 8.0 + lift + r(300 + k) * (10.0 + lift)), g["strand"], gy + 6.0, sd + 400 + k * 2)


# ------------------------------------------------------------------ understory

## Low shrub mounds (heather, gorse, juniper): a few flattened rough blobs, flowers on the outside.
func _mound() -> void:
	var n := int(num("mounds", 3))
	var rad := num("r", 8)
	var flat := num("flat", 0.6)
	var rough := num("rough", 0.4)
	for i in n:
		var rr := rad * (0.7 + r(10 + i) * 0.5)
		var spread := minf(float(size.x) * 0.5 - rr - 3.0, num("spread", rad * 1.6))
		var cx := c + (r(20 + i) - 0.5) * 2.0 * spread * (0.0 if i == 0 else 1.0)
		var cz := c + (r(30 + i) - 0.5) * 2.0 * spread * (0.0 if i == 0 else 1.0)
		vol.fill_blob(Vector3(cx, gy + 1 + rr * flat * 0.55, cz), Vector3(rr, rr * flat, rr), g["leaf"], rough, sd + i, true)
	if has("flower"):
		var shade := int(num("bloom_shade", -1))
		var fl: PackedInt32Array = g["flower"] if shade < 0 else one("flower", shade)
		_freckle(g["leaf"], fl, num("bloom", 0.3), int(num("grain", 2)))


## Tall grass, reed or fern clumps: tufts of blades (leaning when `lean`), with seed heads or bulrush heads on some.
func _clump() -> void:
	var n := int(num("tufts", 5))
	var rad := int(num("r", 2))
	var tall := num("tall", 14)
	var lean := num("lean", 0) > 0.5
	var blade: PackedInt32Array = g["blade"]
	for t in n:
		var cx := clampi(c + int((r(t * 3 + 1) - 0.5) * 24.0), 6, size.x - 7)
		var cz := clampi(c + int((r(t * 3 + 2) - 0.5) * 24.0), 6, size.z - 7)
		var shade := blade[t % blade.size()]
		var top_y := 0
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d > float(rad) + 0.3:
					continue
				var jit := VoxelVolume.hash3(cx + dx, sd + t, cz + dz)
				var hh := int(tall * (0.45 + 0.55 * jit) * (1.0 - 0.35 * d / (rad + 1.0)))
				if d < 0.5:
					hh = int(tall)
				if lean and d > 0.5:
					# A blade bends away from the tuft's heart: up, then out one voxel every few.
					var ox := int(signf(dx))
					var oz := int(signf(dz))
					for y in range(1, hh + 1):
						var k := y / 4
						vol.set_voxel(cx + dx + ox * k, gy + y, cz + dz + oz * k, shade)
				else:
					vol.fill_column(cx + dx, cz + dz, gy + 1, gy + hh, shade)
				top_y = maxi(top_y, gy + hh)
		if has("head") and t < int(num("heads", 0)):
			var hid: int = (g["head"] as PackedInt32Array)[t % (g["head"] as PackedInt32Array).size()]
			vol.fill_box(Vector3i(cx, top_y - 4, cz), Vector3i(cx + 1, top_y - 1, cz), hid)


## A tangle of crooked thin stems from one root, sparse leaves, berries on some tips.
func _tangle() -> void:
	var n := int(num("stems", 8))
	var reach := num("reach", 14)
	var root := Vector3(c + 0.5, gy, c + 0.5)
	for i in n:
		var a := i * TAU / n + r(10 + i) * 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var p1 := root + d * reach * 0.3 + Vector3(0, reach * (0.4 + r(20 + i) * 0.4), 0)
		var p2 := p1 + d.rotated(Vector3.UP, (r(30 + i) - 0.5) * 1.4) * reach * 0.5 + Vector3(0, reach * (0.1 + r(40 + i) * 0.35), 0)
		var p3 := p2 + d.rotated(Vector3.UP, (r(50 + i) - 0.5) * 2.0) * reach * 0.3 + Vector3(0, -2.0, 0)
		p3.y = maxf(p3.y, gy + 3.0)
		_chain([root, p1, p2, p3], 1.2, 0.8, g["stem"], sd + i * 4)
		# Thorny spurs.
		vol.fill_taper(p1, p1 + d.rotated(Vector3.UP, 1.4) * 3.0 + Vector3(0, 1.5, 0), 0.8, 0.6, g["stem"], sd + 100 + i)
		if has("leaf") and r(60 + i) < num("leaves", 0.4):
			vol.fill_blob(p2.lerp(p3, 0.5), Vector3(2.6, 2.0, 2.6), g["leaf"], 0.4, sd + 120 + i, true)
		if has("berry") and r(70 + i) < num("berries", 0.3):
			var b := Vector3i(p3)
			vol.fill_box(b, b + Vector3i(1, 1, 0), (g["berry"] as PackedInt32Array)[i % (g["berry"] as PackedInt32Array).size()])


## Broad-leaved understory: leaves on curved stalks, each a chain of flat plates drooping at the tip.
func _bigleaf() -> void:
	var n := int(num("leaves", 6))
	var reach := num("reach", 14)
	var root := Vector3(c + 0.5, gy, c + 0.5)
	for i in n:
		var a := i * TAU / n + r(10 + i) * 0.6
		var d := Vector3(cos(a), 0, sin(a))
		var stalk := root + d * reach * 0.35 + Vector3(0, 9.0 + r(20 + i) * 10.0, 0)
		vol.fill_taper(root, stalk, 1.2, 0.9, g["stem"], sd + i)
		for k in 4:
			var u := float(k) / 3.0
			var cc := stalk + d * reach * 0.55 * u + Vector3(0, 1.5 - u * u * 6.0, 0)
			var w := 4.2 * sin((u * 0.8 + 0.2) * PI)
			vol.fill_blob(cc, Vector3(w, 1.1, w), g["leaf"], 0.15, sd + 30 + i * 4 + k, true)


# ------------------------------------------------------------------ rocks

## Tor: square-jointed blocks piled in a few courses, each block a little off the one below, the courses narrowing;
## edges chipped, lichen, turf or flint on top.
func _tor() -> void:
	var layers := int(num("layers", 3))
	var w := num("w", 18)
	var y := gy - 3
	var stone: PackedInt32Array = g["stone"]
	for k in layers:
		var ww := w * (1.0 - 0.2 * k)
		var hh := int(7.0 + r(30 + k) * 5.0) + (3 if k == 0 else 0)
		var blocks := 2 if k < layers - 1 else 1
		for b in blocks:
			var bw := int(ww * (0.55 + r(40 + k * 3 + b) * 0.3))
			var bd := int(ww * (0.5 + r(50 + k * 3 + b) * 0.35))
			var ox := int((r(60 + k * 3 + b) - 0.5) * ww * 0.7) + (int(ww * 0.35) * (1 if b == 1 else -1) if blocks > 1 else 0) / 2
			var oz := int((r(70 + k * 3 + b) - 0.5) * ww * 0.5)
			var lo := Vector3i(c + ox - bw / 2, y, c + oz - bd / 2)
			var hi := Vector3i(c + ox + bw / 2, y + hh, c + oz + bd / 2)
			vol.fill_box(lo, hi, stone[(k + b) % stone.size()])
			# Chip the vertical edges and the top rim: rounded by weather, still square.
			for cx in [lo.x, hi.x]:
				for cz in [lo.z, hi.z]:
					vol.fill_box(Vector3i(cx, y + 1, cz), Vector3i(cx, y + hh, cz), 0)
			for xx in range(lo.x, hi.x + 1):
				for zz in [lo.z, hi.z]:
					if VoxelVolume.hash3(xx, k + sd, zz) < 0.5:
						vol.set_voxel(xx, y + hh, zz, 0)
			for zz2 in range(lo.z, hi.z + 1):
				for xx2 in [lo.x, hi.x]:
					if VoxelVolume.hash3(xx2, k + sd + 9, zz2) < 0.5:
						vol.set_voxel(xx2, y + hh, zz2, 0)
		y += hh + 1
	# A few fallen blocks (clitter) at the foot.
	for q in 3:
		var a := r(90 + q) * TAU
		var d := w * (0.55 + r(95 + q) * 0.3)
		var cb := Vector3i(int(c + cos(a) * d), gy - 1, int(c + sin(a) * d))
		var sz := 2 + int(r(99 + q) * 3.0)
		vol.fill_box(cb - Vector3i(sz, 0, sz - 1), cb + Vector3i(sz, sz + 1, sz - 1), stone[q % stone.size()])
	if has("cap"):
		_cap(g["cap"], 0.6)
	if has("fleck"):
		_freckle(g["stone"], g["fleck"], 0.06)


## Puts `cap` on the sky-facing voxels with odds `frac` (moss, lichen, turf, snow).
func _cap(cap: PackedInt32Array, frac: float) -> void:
	var d := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	for z in size.z:
		for x in sx:
			for y in range(size.y - 2, gy, -1):
				var i := x + sx * z + sxz * y
				if d[i] != 0:
					if d[i + sxz] == 0 and VoxelVolume.value_noise(x / 5.0, z / 5.0, sd + 7) * 0.7 + VoxelVolume.hash3(x, y, z) * 0.3 < frac:
						d[i] = cap[int(VoxelVolume.hash3(x, sd, z) * 13.0) % cap.size()]
					break
	vol.set_data(d)


## Rounded stones, banded by height when `bands` (sandstone), with a cap and ferns between them.
## A trunk on the ground, a bough or two still on it.
func _log() -> void:
	var half := num("length", 2.7) * 8.0
	var rad := num("girth", 0.24) * 16.0
	var y := gy + rad * 0.8
	vol.fill_taper(Vector3(c - half, y, c), Vector3(c + half, y, c), rad, rad * 0.65, g["bark"], sd)
	for i in 2:
		var from := Vector3(c + half * (0.1 + 0.5 * float(i)), y, c)
		vol.fill_taper(from, from + Vector3(3.0, 6.0 + r(10 + i) * 4.0, (r(20 + i) - 0.5) * 12.0), 1.6, 1.0, g["bark"], sd + 3 + i)


func _rounded() -> void:
	var n := int(num("stones", 3))
	var rad := num("r", 9)
	for i in n:
		var rr := rad * (1.0 if i == 0 else 0.45 + r(10 + i) * 0.4)
		var a := r(20 + i) * TAU
		var d := 0.0 if i == 0 else rad * (0.9 + r(30 + i) * 0.4)
		var cx := clampf(c + cos(a) * d, rr + 2.0, size.x - rr - 2.0)
		var cz := clampf(c + sin(a) * d, rr + 2.0, size.z - rr - 2.0)
		vol.fill_blob(Vector3(cx, gy + rr * 0.3, cz), Vector3(rr * 1.2, rr * 0.8, rr), g["stone"], 0.35, sd + i)
	if num("bands", 0) > 0.5:
		_bands(g["stone"])
	if has("cap"):
		_cap(g["cap"], num("cap", 0.6))
	if has("fern"):
		for k in int(num("ferns", 2)):
			var a2 := r(50 + k) * TAU
			var fx := c + int(cos(a2) * rad * 1.3)
			var fz := c + int(sin(a2) * rad * 1.3)
			var fern: PackedInt32Array = g["fern"]
			for f in 6:
				var fa := f * TAU / 6.0 + r(60 + k)
				for s in range(1, 6):
					var fy := gy + 1 + mini(s, 6 - s)
					vol.fill_box(Vector3i(fx + roundi(cos(fa) * s), fy, fz + roundi(sin(fa) * s)), Vector3i(fx + roundi(cos(fa) * s), fy + 1, fz + roundi(sin(fa) * s)), fern[mini(2, s / 2) % fern.size()])


## Recolours the voxels of `grp` in horizontal bands (strata), wobbling a little round the rock.
func _bands(grp: PackedInt32Array, thick := 3.0, wobble := 3.0) -> void:
	var set_on := {}
	for id in grp:
		set_on[id] = true
	var d := vol.get_data()
	var sx := size.x
	var sxz := size.x * size.z
	for y in size.y:
		for z in size.z:
			for x in sx:
				var i := x + sx * z + sxz * y
				if set_on.has(d[i]):
					var yy := float(y) + VoxelVolume.value_noise(x / 9.0, z / 9.0, sd + 3) * wobble
					d[i] = grp[int(floor(yy / thick)) % grp.size()]
	vol.set_data(d)


## Hoodoo: an irregular wind-cut column of soft stone, its axis wandering, waisted where the softer beds wore back
## and bulging at the harder ones, under a wide, flat, uneven capstone; a shorter eroded stump beside it and talus at
## the foot. Strata are subtle: close earthy shades in thick wavy beds.
func _hoodoo() -> void:
	var h := num("height", 90) * (0.9 + r(1) * 0.15)
	var rad := num("r", 7)
	for which in 2:
		var hh := h if which == 0 else h * (0.38 + r(2) * 0.12)
		var rr := rad if which == 0 else rad * 0.8
		var cx := float(c) if which == 0 else c + rad * 2.0
		var cz := float(c) if which == 0 else c - rad * 1.0
		var y := float(gy - 3)
		var k := 0
		var drift := Vector2.ZERO
		while y < gy + hh:
			var seg := 6.0 + r(10 + k + which * 30) * 4.0
			var tt := (y - gy) / hh
			# Hard beds bulge, soft ones are cut back; the column thins a little upward, the waist sits under the cap.
			var hard := VoxelVolume.value_noise(y / 16.0, float(which) * 7.0, sd + 5)
			var w := rr * (0.8 + 0.28 * hard) * (1.0 - 0.18 * tt) * (0.8 if tt > 0.78 and tt < 0.95 else 1.0)
			drift += Vector2(r(40 + k + which * 30) - 0.5, r(60 + k + which * 30) - 0.5) * 1.2
			var wx := w * (0.9 + r(80 + k) * 0.2)
			var wz := w * (0.9 + r(90 + k) * 0.2)
			vol.fill_blob(Vector3(cx + drift.x, y + seg * 0.5, cz + drift.y), Vector3(wx, seg * 1.1, wz), g["stone"], 0.22, sd + k + which * 50)
			y += seg * 0.6
			k += 1
		if which == 0:
			# The capstone: wide, flat, tilted a little, with a bite out of one edge.
			var top := Vector3(cx + drift.x, y + 1.5, cz + drift.y)
			vol.fill_blob(top, Vector3(rr * 1.5, 3.8, rr * 1.25), g["cap"], 0.3, sd + 90)
			vol.fill_blob(top + Vector3(rr * 0.6, 1.8, -rr * 0.3), Vector3(rr * 0.9, 2.6, rr * 0.8), g["cap"], 0.35, sd + 91)
			vol.fill_blob(top + Vector3(-rr * 1.3, 0.5, rr * 0.4), Vector3(rr * 0.6, 4.0, rr * 0.6), PackedInt32Array([0]), 0.3, sd + 92)    # a bite out of the edge
		else:
			vol.fill_blob(Vector3(cx + drift.x, y, cz + drift.y), Vector3(rr * 0.9, 2.5, rr * 0.8), g["cap"], 0.5, sd + 93)
	for t in 3:
		var a := r(95 + t) * TAU
		vol.fill_blob(Vector3(c + cos(a) * rad * 1.5, gy + 1.0, c + sin(a) * rad * 1.5), Vector3(rad * (0.5 + r(97 + t) * 0.6), 2.2, rad * 0.5), g["stone"], 0.5, sd + 99 + t)
	_bands(g["stone"], 7.0, 5.0)


## Basalt columns: a cluster of near-hexagonal prisms on a hex lattice, stepped heights, flat tops, sulphur crust.
func _columns() -> void:
	var n := int(num("columns", 10))
	var rad := num("r", 3.5)
	var h := num("height", 50)
	var cells: Array[Vector2] = [Vector2.ZERO]
	var ring := 1
	while cells.size() < n:
		for k in 6 * ring:
			var a := k * TAU / (6 * ring)
			cells.append(Vector2(cos(a), sin(a)) * ring * rad * 1.78)
			if cells.size() >= n:
				break
		ring += 1
	for i in cells.size():
		var cc: Vector2 = cells[i]
		var hh := h * (1.0 - cc.length() / (rad * 6.0)) * (0.55 + r(10 + i) * 0.5)
		hh = maxf(hh, 8.0)
		var id: PackedInt32Array = one("stone", i)
		vol.fill_cone(Vector3(c + cc.x, gy - 3, c + cc.y), hh + 3.0, rad, rad * 0.97, id, 0.0, sd + i)
	if has("cap"):
		_cap(g["cap"], 0.12)


# ------------------------------------------------------------------ laurel cloudwood and cactus scrub

## Bearded evergreen: a few leaning stems from one foot, a dense, uneven, dark dome of overlapping clusters, and
## pale beards of lichen hanging from the boughs under it (cloud forest).
func _bearded() -> void:
	var h := num("height", 70) * (0.9 + r(1) * 0.2)
	var base := _base()
	var stems := int(num("stems", 3))
	var tops: Array = []
	for i in stems:
		var a := i * TAU / stems + r(10 + i) * 0.9
		var lean := Vector3(cos(a), 0, sin(a)) * (5.0 + r(20 + i) * 7.0)
		var top := base + Vector3(0, h * (0.7 + r(30 + i) * 0.25), 0) + lean
		_chain([base, base.lerp(top, 0.5) + lean * 0.2, top], 3.4 - i * 0.4, 1.4, g["bark"], sd + i * 3)
		tops.append(top)
	var crown := num("crown", 16)
	var low := gy + 1 + CLEAR + 4.0
	for i in tops.size():
		var t0: Vector3 = tops[i]
		t0.y = maxf(t0.y, low + crown * 0.4)
		_lumps(t0 + Vector3(0, 2.0, 0), crown * (0.85 + r(40 + i) * 0.3), sd + 200 + i * 40)
	if has("beard"):
		var n := int(num("beards", 30))
		for k in n:
			var t1: Vector3 = tops[k % tops.size()]
			var a2 := r(300 + k) * TAU
			var rr := crown * (0.2 + r(320 + k) * 0.6)
			var at := Vector3(t1.x + cos(a2) * rr, maxf(t1.y - crown * 0.25, low + 6.0), t1.z + sin(a2) * rr)
			# Hang from the crown's underside: start inside it, so the strand is joined.
			_strand(at + Vector3(0, 2.0, 0), 6.0 + r(340 + k) * 10.0, g["beard"], low, sd + 400 + k * 2)
	if has("flower"):
		_freckle(g["leaf"], g["flower"], num("bloom", 0.03))


## Paddle cactus: flat oval pads, each standing on the edge of the one below and turned a little, a few fruit on
## the rims.
func _paddles() -> void:
	var n := int(num("pads", 9))
	var pads: Array = [Vector4(c, gy + 4.0, c, r(1) * PI)]      # x, y, z, facing angle
	for i in n:
		var parent: Vector4 = pads[int(r(10 + i) * pads.size()) % pads.size()]
		var a := parent.w + (r(20 + i) - 0.5) * 1.6
		var side := -1.0 if r(25 + i) < 0.5 else 1.0
		var along := Vector3(cos(parent.w), 0, sin(parent.w)) * side * 3.0
		var tilt := (r(30 + i) - 0.5) * 6.0
		var p := Vector3(parent.x, parent.y, parent.z) + along + Vector3(0, 6.5, 0) + Vector3(cos(a), 0, sin(a)) * tilt * 0.3
		if p.y > gy + 34.0:
			continue
		pads.append(Vector4(p.x, p.y, p.z, a))
	for k in pads.size():
		var pd: Vector4 = pads[k]
		var d := Vector3(cos(pd.w), 0, sin(pd.w))
		# A pad: an oval plate, thin across, built as a squashed blob turned by stepping along its facing.
		for q in 5:
			var u := (float(q) - 2.0) / 2.0
			var cc := Vector3(pd.x, pd.y, pd.z) + d * u * 2.6
			var w := 4.2 * sqrt(maxf(0.0, 1.0 - u * u * 0.7))
			vol.fill_blob(cc, Vector3(maxf(absf(d.x) * w, 1.3), 4.6 * (1.0 - absf(u) * 0.35), maxf(absf(d.z) * w, 1.3)), g["pad"], 0.08, sd + k * 7 + q)
	if has("fruit"):
		for k2 in range(1, pads.size(), 2):
			var pd2: Vector4 = pads[k2]
			var top := Vector3i(int(pd2.x), int(pd2.y + 4.6), int(pd2.z))
			vol.fill_box(top, top + Vector3i(1, 1, 1), (g["fruit"] as PackedInt32Array)[k2 % (g["fruit"] as PackedInt32Array).size()])


## Rosette (agave): thick pointed leaves from one heart, the inner ones upright, the outer ones arching out and down
## at the tips; an old one sends up a flower stalk.
func _rosette() -> void:
	var n := int(num("leaves", 16))
	var reach := num("reach", 16)
	var root := Vector3(c + 0.5, gy + 1.0, c + 0.5)
	for i in n:
		var ring := float(i) / n
		var a := i * 2.4 + r(10 + i) * 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var ln := reach * (0.55 + ring * 0.6)
		var up := lerpf(1.6, 0.55, ring)
		var mid := root + d * ln * 0.45 + Vector3(0, ln * 0.45 * up, 0)
		var tip := root + d * ln + Vector3(0, ln * (0.55 * up - 0.12 * ring), 0)
		vol.fill_taper(root, mid, 2.4, 1.9, g["leaf"], sd + i * 3)
		vol.fill_taper(mid, tip, 1.9, 0.7, g["leaf"], sd + i * 3 + 1)
	if num("stalk", 0) > 0.5:
		var top := root + Vector3(1.0, num("stalk_h", 60), 0.5)
		vol.fill_taper(root, top, 1.6, 1.0, g["stalk"] if has("stalk") else g["leaf"], sd + 90)
		for k in 4:
			var at := root.lerp(top, 0.65 + 0.1 * k)
			var a2 := k * 1.7
			vol.fill_blob(at + Vector3(cos(a2) * 3.0, 1.0, sin(a2) * 3.0), Vector3(2.2, 1.6, 2.2), g["flower"] if has("flower") else g["leaf"], 0.2, sd + 95 + k)


## Whip-stems (ocotillo): a crown of long thin straight canes from one root, leaning out in a vase, a scatter of
## small leaves along them and red flower tips.
func _whips() -> void:
	var n := int(num("canes", 14))
	var h := num("height", 56)
	var root := Vector3(c + 0.5, gy - 1.0, c + 0.5)
	for i in n:
		var a := i * 2.4 + r(10 + i) * 0.5
		var lean := 0.12 + r(20 + i) * 0.22
		var hh := h * (0.65 + r(30 + i) * 0.4)
		var tip := root + Vector3(cos(a) * hh * lean, hh, sin(a) * hh * lean)
		var bend := root.lerp(tip, 0.5) + Vector3(cos(a), 0, sin(a)) * (r(40 + i) - 0.3) * 2.0
		_chain([root, bend, tip], 1.25, 0.95, g["cane"], sd + i * 3)
		if has("leaf"):
			for k in 4:
				var at := root.lerp(tip, 0.3 + 0.15 * k)
				vol.fill_box(Vector3i(at) + Vector3i(1, 0, 0), Vector3i(at) + Vector3i(2, 1, 0), (g["leaf"] as PackedInt32Array)[(i + k) % (g["leaf"] as PackedInt32Array).size()])
		if has("flower"):
			var t := Vector3i(tip)
			vol.fill_box(t, t + Vector3i(1, 3, 1), (g["flower"] as PackedInt32Array)[i % (g["flower"] as PackedInt32Array).size()])


## Crystals or glass: a cluster of tapering blades leaning out of one root, the tallest in the middle; `accent` freckles
## a second colour, `rock` seats them in broken ground.
func _shards() -> void:
	var n := int(num("blades", 6))
	var h := num("height", 60)
	var thick := num("thick", 5.0)
	if has("rock"):
		vol.fill_blob(Vector3(c + 0.5, gy - 1, c + 0.5), Vector3(thick * 2.6, 4.0, thick * 2.4), g["rock"], 0.4, sd + 3, true)
	for k in n:
		var a := float(k) * 2.4 + r(10 + k) * 0.7
		var out := 0.0 if k == 0 else (0.25 + 0.5 * r(20 + k))
		var tall := h * (1.0 if k == 0 else 0.35 + 0.4 * r(30 + k))
		var foot := Vector3(c + 0.5 + cos(a) * thick * out * 1.8, gy - 2, c + 0.5 + sin(a) * thick * out * 1.8)
		var tip := foot + Vector3(cos(a) * out, 1.0, sin(a) * out).normalized() * tall
		var w := thick * (1.0 if k == 0 else 0.5 + 0.35 * r(40 + k))
		var mid := foot.lerp(tip, 0.72)
		vol.fill_taper(foot, mid, w * 0.8, w, one("blade", k), sd + 50 + k)
		vol.fill_taper(mid, tip, w, 0.8, one("blade", k + 1), sd + 70 + k)
	if has("accent"):
		_freckle(g["blade"], g["accent"], num("accents", 0.10), 3)


## A mushroom as tall as a tree: a stem that swells at the foot, a cap like a low hill with gills under its rim, spots.
## `caps` more small ones at its feet.
func _toadstool() -> void:
	var h := num("height", 80)
	var wide := num("cap", 30)
	var base := _base()
	var top := base + Vector3((r(1) - 0.5) * 8.0, h, (r(2) - 0.5) * 8.0)
	_one_cap(base, top, wide, num("stem", 6.0), sd)
	for k in int(num("caps", 0)):
		var a := float(k) * 2.4 + r(5 + k)
		var b2 := base + Vector3(cos(a), 0, sin(a)) * num("spread", 12.0) * (0.6 + 0.6 * r(15 + k))
		var hh := num("small", 14.0) * (0.5 + 0.9 * r(25 + k))
		_one_cap(b2, b2 + Vector3(r(35 + k) - 0.5, hh, r(45 + k) - 0.5), hh * 0.6, maxf(hh * 0.11, 1.0), sd + 200 + k * 31)


func _one_cap(from: Vector3, top: Vector3, wide: float, stem: float, s: int) -> void:
	vol.fill_taper(from, from.lerp(top, 0.25), stem * 1.5, stem, g["stem"], s)
	vol.fill_taper(from.lerp(top, 0.25), top, stem, stem * 0.75, g["stem"], s + 1)
	var rise := wide * 0.55
	for y in int(rise) + 1:
		var u := float(y) / rise
		var rr := wide * sqrt(maxf(1.0 - u * u, 0.0)) * (1.0 + (VoxelVolume.hash3(s, y, 7) - 0.5) * 0.05)
		if rr < 0.8:
			break
		vol.fill_taper(top + Vector3(0, y - 1, 0), top + Vector3(0, y, 0), rr, rr, g["cap"], s + 5 + y)
	vol.fill_taper(top + Vector3(0, -3, 0), top + Vector3(0, -2, 0), wide * 0.55, wide * 0.86, g["gill"], s + 40)      # gills, set in from the rim
	if has("spot"):
		_freckle(g["cap"], g["spot"], num("spots", 0.05), 4)


## Old graves: leaning slabs and a cross or two over low mounds.
func _graves() -> void:
	var stone: PackedInt32Array = g["stone"]
	var n := int(num("stones", 4))
	for k in n:
		var a := float(k) * TAU / float(n) + r(3 + k) * 0.8
		var d := num("spread", 14.0) * (0.4 + 0.6 * r(13 + k))
		var p2 := Vector3i(int(c + cos(a) * d), gy, int(c + sin(a) * d))
		var hh := 9 + int(r(23 + k) * 8.0)
		var hw := 2 + int(r(33 + k) * 2.0)
		var lean := int(round((r(43 + k) - 0.5) * 3.0))
		for y in hh + 3:
			var off := int(round(float(lean) * float(y) / float(hh)))
			var w := hw - (1 if y > hh else 0)
			vol.fill_box(p2 + Vector3i(-w + off, y - 2, -1), p2 + Vector3i(w + off, y - 2, 0), stone[posmod(k + int(float(y) / 5.0), stone.size())])
		if k % 3 == 1:
			vol.fill_box(p2 + Vector3i(-hw - 2 + lean, hh - 4, -1), p2 + Vector3i(hw + 2 + lean, hh - 2, 0), stone[posmod(k, stone.size())])
	if has("cap"):
		_cap(g["cap"], 0.45)
