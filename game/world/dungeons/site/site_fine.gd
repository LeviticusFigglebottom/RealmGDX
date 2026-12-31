extends RefCounted
## What a room's one large thing looks like near by. SiteShapes and SiteGreat lay it in voxels, which stay the body one walks into, sees
## past and shoots at; this keeps what the hand did (a box, a ball, a rod, loose voxels) and draws the same thing over it as worked stuff:
## boards with their grain and joints, cut stone with its edges off, forged iron, hewn lumps, and for what was laid voxel by voxel a
## skin with its steps taken out. Only air that was filled is drawn over; a wall, a floor stays the voxels' own. In rooms that say `fine`
## (places made for new journeys). Runs on a worker: see FineMesh's note on operators. Lengths are voxels, 1/16 m.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const WOOD := ["dtimber", "dplank"]
const CUT := ["sashlar", "cstone", "sbasalt", "dcobble", "dplaster", "sbrick"]
const FORGED := ["iron", "brass", "gold", "rust", "copper"]      # theme-lint: ok (VoxelPalette group ids)
const SOFT := ["rug", "linen", "dcloth", "rope", "straw"]
const LOOSE := ["ddirt", "drock", "dmoss", "silt", "sash", "straw", "dwater", "dark", "sice"]      # never a box with edges
const FACES: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const MASONRY_FROM := 14.0                                      # a stone face as long as this is built of courses, a smaller one is one stone
const BOARD := 5.5
const BEAM := 9.0

var b: Variant                                                   # the builder
var o := Vector3.ZERO                                            # the thing's middle on the ground, in the level's voxels
var u := Vector3.RIGHT
var w := Vector3.BACK
var veil := {}                                                   # cell -> the id laid there: not drawn as a voxel (hide())
var quiet := false                                               # what is written belongs to a piece already noted
var pieces: Array = []                                           # [kind, group, ...]
var mover := {}                                                  # {id, kind, at (voxels), way}: drawn by itself, about `at` (SiteMovers)
var _loose := {}                                                 # cells laid one by one
var _held := {}                                                  # cells inside a piece
var _marks := {}                                                 # single cells laid on a piece: a carved line, a nail
var _id := {}


func _init(p_b: Variant, h: Object) -> void:
	b = p_b
	var out: Vector2i = h.get("out")
	o = Vector3(int(h.get("x")) + 0.5, int(h.get("fy")), int(h.get("z")) + 0.5)
	u = Vector3(out.y, 0.0, -out.x)
	w = Vector3(out.x, 0.0, out.y)


# ------------------------------------------------------------------ what the hand tells it

## Before a voxel is laid: true when it is this thing's to draw.
func takes(x: int, y: int, z: int) -> bool:
	return veil.has(Vector3i(x, y, z)) or bool(b.air(x, y, z))


func laid(x: int, y: int, z: int) -> void:
	var c := Vector3i(x, y, z)
	veil[c] = true
	if quiet:
		_held[c] = true
		_loose.erase(c)
		_marks.erase(c)
	elif _held.has(c):
		_marks[c] = true
	else:
		_loose[c] = true


## A box in the thing's frame, both ends in it. False when it is to be a skin instead.
func box(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> bool:
	var d := Vector3i(u1 - u0 + 1, y1 - y0 + 1, v1 - v0 + 1)
	if y0 < 0 or d.x < 1 or d.y < 1 or d.z < 1:
		return false
	var s := [d.x, d.y, d.z]
	s.sort()
	var name := String(g)
	if name == "ember":
		pieces.append(["burn", g, _at((u0 + u1) * 0.5, float(y0), (v0 + v1) * 0.5), d])
		return true
	if name == "wax" and d.y >= 2 and d.x <= 3 and d.z <= 3:
		pieces.append(["wax", g, _at((u0 + u1) * 0.5, float(y0), (v0 + v1) * 0.5), d])
		return true
	# (one row of a form laid row by row is no piece: a stone is two thick at the least, a stick of wood too)
	if name in LOOSE or int(s[2]) < 3 or (name in CUT and int(s[0]) < 2) or (int(s[1]) < 2 and (int(s[2]) < 4 or not name in FORGED)):
		return false
	pieces.append(["box", g, _at((u0 + u1) * 0.5, (y0 + y1 + 1) * 0.5, (v0 + v1) * 0.5), Vector3(d) * 0.5])
	return true


func ball(cu: float, cy: float, cv: float, ru: float, ry: float, rv: float, g: StringName) -> bool:
	if maxf(ru, maxf(ry, rv)) < 1.2 or minf(ru, minf(ry, rv)) < 0.4 or String(g) in ["dwater", "ember"]:
		return false
	pieces.append(["ball", g, _at(cu, cy + 0.5, cv), Vector3(ru + 0.3, ry + 0.3, rv + 0.3)])
	return true


## From `a` to `c` in the thing's frame, `r` half its thickness.
func rod(a: Vector3, c: Vector3, r: float, g: StringName) -> void:
	pieces.append(["rod", g, _at(a.x, a.y + 0.5, a.z), _at(c.x, c.y + 0.5, c.z), maxf(r, 0.42)])


## A slab or a post laid aslant: from `a` to `c` in the thing's frame along its middle, `hw` half its width across, `hh` half its thickness.
func slab(a: Vector3, c: Vector3, hw: float, hh: float, g: StringName) -> void:
	var p := _at(a.x, a.y + 0.5, a.z)
	var q := _at(c.x, c.y + 0.5, c.z)
	var long := (q - p).normalized()
	var over := long.cross(Vector3.UP).normalized() if absf(long.y) < 0.95 else u
	pieces.append(["slab", g, (p + q) * 0.5, Vector3(p.distance_to(q) * 0.5, hh, hw), long, over.cross(long).normalized(), over])


## A round shield: its boss out along `out` (the thing's frame), quarters of `g` and `g2`, bound with metal.
func shield(c: Vector3, out: Vector3, r: float, g: StringName, g2: StringName) -> void:
	pieces.append(["shield", g, _at(c.x, c.y + 0.5, c.z), (u * out.x + Vector3.UP * out.y + w * out.z).normalized(), r, String(g2)])


func _at(pu: float, y: float, pv: float) -> Vector3:
	return o + u * pu + w * pv + Vector3.UP * y


## After everything is laid: the ids that lie there now.
func settle() -> void:
	var vol: VoxelVolume = b.vol
	for c: Vector3i in veil:
		_id[c] = vol.get_voxel(c.x, c.y, c.z)


# ------------------------------------------------------------------ the volume that is drawn

## Takes what is drawn finer out of the level's volume, for as long as its chunks are being drawn: [[cell, id], ...] for show_again().
## With an `area` (columns) only what stands in it.
static func hide(built: Dictionary, area := Rect2i()) -> Array:
	var vol: VoxelVolume = built.volume
	var out: Array = []
	for f: RefCounted in built.get("fine", []):
		var ids: Dictionary = f.get("_id")
		for c: Vector3i in ids:
			if area.size.x > 0 and not area.has_point(Vector2i(c.x, c.z)):
				continue
			var id := int(ids[c])
			if id > 0 and vol.get_voxel(c.x, c.y, c.z) == id:    # (what came later and stands in the same place is drawn as it is)
				vol.set_voxel(c.x, c.y, c.z, 0)
				out.append([c, id])
	return out


static func show_again(built: Dictionary, hidden: Array) -> void:
	var vol: VoxelVolume = built.volume
	for q: Array in hidden:
		var c: Vector3i = q[0]
		vol.set_voxel(c.x, c.y, c.z, int(q[1]))


# ------------------------------------------------------------------ the drawing

## One mesh in the level's own place (`off` as the drawn chunks have it), its surfaces named "solid" and "glow"; null when nothing is left.
func mesh(off: Vector3) -> ArrayMesh:
	var fc := FineCraft.new()
	var pal: VoxelPalette = b.pal
	var entries: Array = pal.get("_entries")
	var kinds := {"mortar": FineCraft.STONE, "hollow": FineCraft.CLOTH}
	fc.shades["mortar"] = _shades([Color(0.035, 0.032, 0.03)])      # theme-lint: ok (the dark of a joint)
	fc.shades["hollow"] = _shades([Color(0.012, 0.012, 0.015)])      # theme-lint: ok (the dark inside)
	for g: Variant in pal.groups:
		var cs: Array[Color] = []
		for id: Variant in pal.groups[g]:
			cs.append((entries[int(id)] as Array)[0] as Color)
		if cs.is_empty():
			continue
		var name := String(g)
		fc.shades[name] = cs
		kinds[name] = FineCraft.WOOD if name in WOOD else (FineCraft.METAL if name in FORGED else (FineCraft.CLOTH if name in SOFT else FineCraft.STONE))
	fc.kinds = kinds
	fc.uneven = 0.05
	fc._k = absi(int(o.x) * 7 + int(o.z) * 131)                  # another seed for each
	for q: Array in pieces:
		var g := String(q[1])
		if not fc.shades.has(g):
			continue
		match String(q[0]):
			"box": _box(fc, g, q[2], q[3])
			"slab": _slab(fc, g, q[2], q[3], [q[4], q[5], q[6]])
			"shield": _shield(fc, g, q[2], q[3], q[4], q[5])
			"ball": _ball(fc, g, q[2], q[3])
			"rod": _rod(fc, g, q[2], q[3], q[4])
			"burn": _burn(fc, q[2], q[3])
			"wax": _wax(fc, q[2], q[3])
	_draw_marks(fc, entries)
	_skin(fc, entries)
	var m := ArrayMesh.new()
	for part: Array in [[fc.fm, "solid"], [fc.lit, "glow"]]:
		if (part[0].v as PackedVector3Array).is_empty():
			continue
		var a: Array = part[0].result()["arrays"]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] += off * FineCraft.S
		a[Mesh.ARRAY_VERTEX] = v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_name(m.get_surface_count() - 1, String(part[1]))
	return m if m.get_surface_count() > 0 else null


## Drawn: what only the drawing needed is let go. (The ids stay, for a chunk drawn anew.)
func done() -> void:
	b = null
	pieces = []
	veil = {}
	_loose = {}
	_held = {}
	_marks = {}


static func _shades(cs: Array) -> Array[Color]:
	var out: Array[Color] = []
	for c: Color in cs:
		out.append(c)
	return out


func _box(fc: FineCraft, g: String, c: Vector3, h: Vector3) -> void:
	var ax: Array[Vector3] = [u, Vector3.UP, w]
	var hs: Array[float] = [h.x, h.y, h.z]
	var by: Array[int] = [0, 1, 2]
	by.sort_custom(func(p: int, q: int) -> bool: return hs[p] > hs[q])
	var la := ax[by[0]]
	var aa := ax[by[1]]
	var ba := ax[by[2]]
	var hl := hs[by[0]]
	var ha := hs[by[1]]
	var hb := hs[by[2]]
	if g in WOOD:
		var each := BOARD if g == "dplank" else BEAM
		if hb <= 2.1 or (g == "dtimber" and ha <= 5.0):
			_boards(fc, g, c, la, aa, ba, hl, ha, hb, each)
		else:                                                       # a chest, a coffin: boards on every side of it
			for s: float in [-1.0, 1.0]:
				_boards(fc, g, c + ba * s * (hb - 0.6), la, aa, ba, hl, ha, 0.6, each)
				_boards(fc, g, c + aa * s * (ha - 0.6), la, ba, aa, hl, hb - 1.2, 0.6, each)
				_boards(fc, g, c + la * s * (hl - 0.6), aa, ba, la, ha - 1.2, hb - 1.2, 0.6, each)
	elif g in CUT:
		for i in 3:
			for s2: float in [-1.0, 1.0]:
				var n := ax[i] * s2
				var p := ax[posmod(i + 1, 3)]
				var q := ax[posmod(i + 2, 3)]
				var hp := hs[posmod(i + 1, 3)]
				var hq := hs[posmod(i + 2, 3)]
				if i != 1 and absf(p.y) > 0.5:                      # courses lie level
					var t := p
					p = q
					q = t
					var t2 := hp
					hp = hq
					hq = t2
				if i != 1 and maxf(hp, hq) * 2.0 >= MASONRY_FROM and hq >= 3.0 and hp >= 3.0:
					fc.masonry(g, c + n * (hs[i] - 0.45), p, q, n, -hp + 0.3, -hq, hp - 0.3, hq, 7.0)
				else:
					var deep := minf(0.55, hs[i] * 0.5)
					fc.block(g, c + n * (hs[i] - deep), p, q, n, -hp + deep * 0.4, -hq + deep * 0.4, hp - deep * 0.4, hq - deep * 0.4, deep, minf(0.6, minf(hp, hq) * 0.4), fc.rnd())
	else:
		var soft := g in SOFT or g == "bone"
		fc.bar(g, c - la * hl, c + la * hl, ba, ha, hb, {"edge": 0.55 if soft else 0.25, "strips": 2 if ha < 4.0 else 5, "segs": maxi(1, int(hl / 5.0)) if soft else 1, "wob": 0.18 if soft else 0.0})


func _boards(fc: FineCraft, g: String, c: Vector3, la: Vector3, aa: Vector3, ba: Vector3, hl: float, ha: float, hb: float, each: float) -> void:
	if ha < 0.2 or hl < 0.2:
		return
	var n := maxi(1, roundi(ha * 2.0 / each))
	var wide := ha * 2.0 / float(n)
	for i in n:
		var at := c + aa * (-ha + wide * (float(i) + 0.5)) + ba * fc.between(-0.14, 0.14)
		var short := fc.between(0.0, 0.45) if n > 1 else 0.0
		fc.bar(g, at - la * (hl - short), at + la * (hl - fc.between(0.0, 0.45) if n > 1 else hl), ba, wide * 0.5 - (0.1 if n > 1 else 0.0), maxf(hb, 0.4),
			{"edge": 0.3, "strips": 3 if wide > 3.0 else 1, "segs": maxi(1, int(hl / 11.0)), "wob": 0.16})


## A slab of cut stone in its own three directions (long, up out of it, across); of wood, a beam.
func _slab(fc: FineCraft, g: String, c: Vector3, h: Vector3, ax: Array) -> void:
	var long: Vector3 = ax[0]
	var up: Vector3 = ax[1]
	var over: Vector3 = ax[2]
	if not g in CUT:
		fc.bar(g, c - long * h.x, c + long * h.x, up, h.z, h.y, {"edge": 0.25, "strips": 3, "segs": maxi(1, int(h.x / 9.0)), "wob": 0.12})
		return
	for s: float in [-1.0, 1.0]:
		for q: Array in [[up, long, over, h.y, h.x, h.z], [over, long, up, h.z, h.x, h.y], [long, over, up, h.x, h.z, h.y]]:
			var n: Vector3 = (q[0] as Vector3) * s
			var hn: float = q[3]
			var hp: float = q[4]
			var hq: float = q[5]
			var deep := minf(0.55, hn * 0.5)
			fc.block(g, c + n * (hn - deep), q[1], q[2], n, -hp + deep * 0.4, -hq + deep * 0.4, hp - deep * 0.4, hq - deep * 0.4, deep, minf(0.6, minf(hp, hq) * 0.4), fc.rnd())


func _shield(fc: FineCraft, g: String, c: Vector3, out: Vector3, r: float, g2: String) -> void:
	var p := out.cross(Vector3.UP).normalized()
	var q := p.cross(out).normalized()
	for i in 16:
		var a0 := TAU * float(i) / 16.0
		var a1 := TAU * float(i + 1) / 16.0
		var way0 := p * cos(a0) + q * sin(a0)
		var way1 := p * cos(a1) + q * sin(a1)
		var role := g if int(i / 4.0) % 2 == 0 else g2
		if not fc.shades.has(role):
			role = g
		var top := c + out * 1.1
		for part: Array in [[1.6, 0.6, 0.3], [r * 0.62, 0.3, 0.9]]:     # two rings of boards, a little domed
			var r0: float = part[0]
			var r1 := r * 0.62 if r0 < 2.0 else r
			var z0 := 0.6 if r0 < 2.0 else 0.3
			var z1 := 0.3 if r0 < 2.0 else -0.5
			fc.plain(role, top + way0 * r0 + out * z0, top + way1 * r0 + out * z0, top + way1 * r1 + out * z1, top + way0 * r1 + out * z1, out, fc.between(0.3, 0.7), fc.between(0.9, 1.08))
			fc.plain("dplank" if fc.shades.has("dplank") else role, top + way0 * r0 - out * 0.6, top + way1 * r0 - out * 0.6, top + way1 * r1 - out * 1.0, top + way0 * r1 - out * 1.0, -out, 0.2, 0.8)
	fc.hoop("iron" if fc.shades.has("iron") else g, c + out * 0.6, out, r, 0.42, 16)      # theme-lint: ok (VoxelPalette group id)
	var boss: Array[Vector2] = [Vector2(2.0, 0.0), Vector2(1.9, 0.6), Vector2(1.2, 1.5), Vector2(0.0, 1.9)]
	fc.turned("brass" if fc.shades.has("brass") else g, c + out * 1.4, out, boss, 9, 0.05)      # theme-lint: ok (VoxelPalette group id)


## A hewn lump, or a turned thing when it is metal: few flat sides, no two alike.
func _ball(fc: FineCraft, g: String, c: Vector3, r: Vector3) -> void:
	var rough := 0.02 if g in FORGED else (0.05 if g in WOOD or g in SOFT or g == "bone" else 0.13)
	var big := maxf(r.x, maxf(r.y, r.z))
	var sides := clampi(int(big * 1.6) + 5, 7, 16)
	var rows := clampi(int(big) + 3, 4, 9)
	var sd := int(c.x * 3.0) + int(c.z * 17.0)
	var grid: Array[Vector3] = []
	for j in rows + 1:
		var f := PI * float(j) / float(rows)
		for i in sides:
			var a := TAU * (float(i) + (0.5 if posmod(j, 2) == 1 else 0.0)) / float(sides)
			var k := 1.0 + (VoxelVolume.hash3(i, j, sd) - 0.5) * 2.0 * rough
			if j == 0 or j == rows:
				k = 1.0
			grid.append(c + (u * cos(a) * sin(f) * r.x + w * sin(a) * sin(f) * r.z + Vector3.UP * cos(f) * r.y) * k)
	var t := fc.rnd()
	for j2 in rows:
		for i2 in sides:
			var i3 := posmod(i2 + 1, sides)
			var p0 := grid[j2 * sides + i2]
			var p1 := grid[j2 * sides + i3]
			var p2 := grid[(j2 + 1) * sides + i3]
			var p3 := grid[(j2 + 1) * sides + i2]
			var mid := (p0 + p1 + p2 + p3) * 0.25
			var n := (p2 - p0).cross(p3 - p1).normalized()
			if n.dot(mid - c) < 0.0:
				n = -n
			fc.plain(g, p0, p1, p2, p3, n, clampf(t + fc.between(-0.2, 0.2), 0.0, 0.99), fc.between(0.86, 1.1))


func _rod(fc: FineCraft, g: String, a: Vector3, c: Vector3, r: float) -> void:
	var way := (c - a).normalized()
	if a.distance_to(c) < 0.5:
		return
	if g in WOOD:
		var up := Vector3.UP if absf(way.y) < 0.8 else u
		var long := a.distance_to(c)
		fc.bar(g, a, c, up, r + 0.35, r + 0.35, {"edge": r * 0.45, "strips": 2, "segs": maxi(1, int(long / 9.0)), "wob": minf(0.3, r * 0.2)})
	else:
		var pts: Array[Vector3] = [a, c]
		fc.rod(g, pts, r, 6)


## Flames on what glows: one for each two voxels of its width, no two as tall.
func _burn(fc: FineCraft, foot: Vector3, d: Vector3i) -> void:
	if not fc.shades.has("flame"):
		fc.shades["flame"] = _shades([Color(1.0, 0.62, 0.22)])      # theme-lint: ok (fire)
	if d.x >= 3 and d.z >= 3:                                       # a bed of coals: the flame over it moves (ValleySiteDungeonFx)
		fc.shades["coals"] = _shades([Color(0.9, 0.24, 0.05), Color(1.0, 0.42, 0.12), Color(0.55, 0.1, 0.03)])      # theme-lint: ok (fire)
		var r := maxf(d.x, d.z) * 0.62
		var bed: Array[Vector2] = [Vector2(r, 0.0), Vector2(r * 0.82, d.y * 0.22), Vector2(r * 0.45, d.y * 0.4), Vector2(0.0, d.y * 0.46)]
		fc.turned("coals", foot, Vector3.UP, bed, 9, 0.9, -1.0, 1.0, true)
		return
	var nu := maxi(1, d.x / 2)
	var nw := maxi(1, d.z / 2)
	for i in nu:
		for j in nw:
			var p := foot + u * ((float(i) + 0.5) / float(nu) - 0.5) * d.x + w * ((float(j) + 0.5) / float(nw) - 0.5) * d.z
			fc.burn(p, float(d.y) / 1.7 * (fc.between(0.75, 1.35) if nu * nw > 1 else 1.15) + 0.4)


func _wax(fc: FineCraft, foot: Vector3, d: Vector3i) -> void:
	var r := maxf(0.55, minf(d.x, d.z) * 0.5)
	var prof: Array[Vector2] = [Vector2(r * 1.7, 0.0), Vector2(r * 1.15, 0.5), Vector2(r, d.y * 0.5), Vector2(r * 0.9, d.y), Vector2(r * 0.3, d.y - 0.15), Vector2(0.0, d.y - 0.2)]
	fc.turned("wax", foot, Vector3.UP, prof, 8, 0.05)


# ------------------------------------------------------------------ what was laid voxel by voxel

func _color(entries: Array, c: Vector3i, gain: float) -> Color:
	var q: Color = (entries[int(_id.get(c, 1))] as Array)[0]
	return Color(q.r * gain, q.g * gain, q.b * gain, 0.16)


func _kind(entries: Array, c: Vector3i) -> bool:                 # what glows goes into the lit part
	var g: Variant = (entries[int(_id.get(c, 1))] as Array)[2]
	return bool(g)


## A carved line, a nail head: the voxel itself, a hair proud of the piece it lies in.
func _draw_marks(fc: FineCraft, entries: Array) -> void:
	for c: Vector3i in _marks:
		var m := Vector3(c) + Vector3.ONE * 0.5
		var q := _color(entries, c, fc.between(0.9, 1.1))
		for f: Vector3i in FACES:
			if _held.has(c + f) or _marks.has(c + f) or _loose.has(c + f):
				continue
			var n := Vector3(f)
			var p := Vector3(n.y, n.z, n.x) * 0.5
			var r := n.cross(p)
			var at := m + n * 0.62
			fc.quad(at - p - r, at + p - r, at + p + r, at - p + r, n, q, q, q, q, FineCraft.STONE)


## The faces between a laid voxel and the open, their corners drawn in to the middle of what surrounds them (surface nets): a slope is a
## slope, a round thing round, and the small facets keep the hand in it.
func _skin(fc: FineCraft, entries: Array) -> void:
	var at := {}
	var sol := {}
	for c: Vector3i in _loose:
		if int(_id.get(c, 0)) <= 0:
			continue
		var glows := _kind(entries, c)
		var q := Color(0.0, 0.0, 0.0, -1.0)
		for f: Vector3i in FACES:
			var nb := c + f
			if _loose.has(nb):
				continue
			if not _held.has(nb):
				if not sol.has(nb):
					sol[nb] = not veil.has(nb) and bool(b.solid(nb.x, nb.y, nb.z))
				if sol[nb]:
					continue                                       # it lies on the floor, or against the wall
			var p := Vector3i(absi(f.y), absi(f.z), absi(f.x))
			var r := Vector3i(absi(f.z), absi(f.x), absi(f.y))
			var foot := c + Vector3i(maxi(f.x, 0), maxi(f.y, 0), maxi(f.z, 0))
			var v0 := _corner(at, foot)
			var v1 := _corner(at, foot + p)
			var v2 := _corner(at, foot + p + r)
			var v3 := _corner(at, foot + r)
			var n := (v2 - v0).cross(v3 - v1)
			if n.length_squared() < 0.0001:
				continue
			n = n.normalized()
			if n.dot(Vector3(f)) < 0.0:
				n = -n
			if q.a < 0.0:
				q = _color(entries, c, 0.92 + 0.16 * VoxelVolume.hash3(c.x, c.y, c.z))
			if glows:
				FineCraft._four(fc.lit, v0, v1, v2, v3, n, q, q, q, q, FineCraft.GLASS)
			else:
				fc.quad(v0, v1, v2, v3, n, q, q, q, q, FineCraft.STONE)


func _corner(at: Dictionary, c: Vector3i) -> Vector3:
	if at.has(c):
		return at[c]
	var on := 0
	for i in 8:
		if _loose.has(c + Vector3i((i & 1) - 1, ((i >> 1) & 1) - 1, ((i >> 2) & 1) - 1)):
			on |= 1 << i
	var sum := Vector3.ZERO
	var n := 0
	for i2 in 8:
		for k in 3:
			var j := i2 | (1 << k)
			if j != i2 and ((on >> i2) & 1) != ((on >> j) & 1):
				sum += Vector3((i2 & 1) + (j & 1), ((i2 >> 1) & 1) + ((j >> 1) & 1), ((i2 >> 2) & 1) + ((j >> 2) & 1)) * 0.5 - Vector3.ONE * 0.5
				n += 1
	var p := Vector3(c)
	if n > 0:
		p += sum / float(n) * 1.15
	at[c] = p
	return p
