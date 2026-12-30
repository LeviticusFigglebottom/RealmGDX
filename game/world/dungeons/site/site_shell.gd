extends RefCounted
## The shell of a generated level as worked stuff: courses of real stone, dressed jambs at the openings, plaster fallen off in patches,
## flags or boards underfoot, a quiet vault or beams above. One look for each family of place (LOOKS), not one for all; what stands in the
## rooms is SiteFine's. Only drawn: the voxels stay the body one walks on, sees past and strikes.
## A stone lies IN the wall, in place of its foremost layer of voxels, which is not drawn there (hide()), and never past the old face: so
## blood, a thing hung up and a hand's touch are where one sees the wall, and no way is narrower.
##
## A stone is laid only where every voxel behind it is bare wall with air before it, and the wall goes on behind. A niche, a carving, a lever, a door that opens, a
## patch of another stone (a secret's tell) is thus left as it is, and the stones beside it are cut to fit.
## Runs on a worker, says nothing to any node. Lengths are voxels, 1/16 m. No dice: the same level is the same to the stone.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const SiteCave := preload("res://world/dungeons/site/site_cave.gd")
const S := 1.0 / 16.0
const CHUNK := 128

## What a family of place is built of. rows: heights of the courses, taken in turn; long: how long a stone is, least and most, in heights of
## its course; back: how far its face lies behind the old one, least and most; plaster: how much of the wall still has it; floor: "flag", "board" or "" (left as it is);
## roof: "stone", "beam" or "".
const LOOKS := {
	"grave": {rows = [6, 4, 7, 5, 4], long = [1.6, 3.6], back = [0.0, 0.5], plaster = 0.0, floor = "flag", roof = "stone", gain = 0.92},
	"hall": {rows = [9, 7, 9, 8], long = [1.4, 2.4], back = [0.0, 0.15], plaster = 0.0, floor = "flag", roof = "stone", gain = 1.0},
	"keep": {rows = [5, 4, 6, 4, 5], long = [1.1, 2.2], back = [0.05, 0.5], plaster = 0.42, floor = "flag", roof = "beam", gain = 0.95},
	"sewer": {rows = [3], long = [2.0, 2.4], back = [0.05, 0.3], plaster = 0.0, floor = "flag", roof = "stone", gain = 0.9},
	"house": {rows = [5, 6], long = [1.4, 2.6], back = [0.12, 0.3], plaster = 0.85, floor = "board", roof = "beam", gain = 1.0},
}
## The kinds of place (built.kind) whose walls are built; caves, burrows, mines and ice are left to a kit of their own.
const FAMILY := {
	"barrow": "grave", "crypt": "grave", "catacomb": "grave",                          # theme-lint: ok (keys: the kinds of a level)
	"cult_shrine": "hall", "ziggurat": "hall", "sunken_temple": "hall", "delve_hold": "hall", "vault_library": "hall", "spire": "hall",
	"oubliette": "keep", "ruin_hideout": "keep", "sewer": "sewer", "flooded_depth": "sewer", "haunted_manor": "house",      # theme-lint: ok (keys: the kinds of a level)
}
const WALLS := ["dcobble", "sashlar", "sbasalt", "sbrick", "cstone", "dplaster", "drock", "dmortar"]
const FLOORS := ["dflag", "dmortar", "dplank", "drock", "dcobble", "sashlar"]
const HANGS := ["root", "hmoss"]
const LEAST := 2                       # no stone is planned narrower than this
const JOINT := 0.14
const EARTH := ["ddirt", "drock", "silt", "dmortar", "dcobble"]      # what lies in a floor of earth
const TILE := 4

var vol: VoxelVolume
var look: Dictionary
var fc: FineCraft                      # the piece the stone in hand belongs to
var _by_piece := {}                    # first column -> FineCraft
var _shades := {}
var _cells := {}                       # voxel -> true: replaced by a stone
var _kinds := {}
var kept: Array[AABB] = []             # boxes nothing is laid over (keep())
var _wall := {}                        # voxel id -> true for bare wall, floor
var _floor := {}
var _soil := {}
var _dark := Color.BLACK               # earth, where it is damp and where it is dry
var _light := Color.BLACK
var _of := {}                          # what hangs: voxel id -> its group
var _salt := 0


## The family of a level's kind, "" when its shell is left alone.
static func family(built: Dictionary) -> String:
	return String(FAMILY.get(String(built.get("kind", "")), ""))


## The drawn shell of `built` (after the puzzles are laid, while SiteFine's cells are hidden): {Vector2i(first column of a drawn piece):
## {arrays, cells: [x, y, z, id, ...] that it stands for, in this piece and at its rim}}, in the level's own place, to go into those pieces. A door that opens later leaves it as it is: nothing lies on one.
## `fam` for trials, else the level's own.
static func draw(built: Dictionary, off: Vector3, fam := "") -> Dictionary:
	var f := fam if fam != "" else family(built)
	var out := {}
	var shell := new()
	shell._ready_for(built, LOOKS.get(f, {}))
	for h: Dictionary in built.get("hung", []):
		shell._strand(h["at"], int(h["long"]), String(h["g"]))
	for id: Variant in _sorted((built["rooms"] as Dictionary).keys() if LOOKS.has(f) else []):
		var r: Dictionary = built["rooms"][id]
		if String(r.get("shell", "")) != "own":
			shell._room(r)
	for at: Vector2i in shell._by_piece:
		var a: Array = shell._arrays((shell._by_piece[at] as FineCraft), off)
		if not a.is_empty():
			out[at] = {arrays = a, cells = PackedInt32Array()}
	var got := {}                                      # (a packed array in a dictionary is a copy: gathered here first)
	for c: Vector3i in shell._cells:
		var id := shell.vol.get_voxel(c.x, c.y, c.z)
		var seen := {}
		for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			var home := Vector2i(floori((c.x + d.x) / float(CHUNK)) * CHUNK, floori((c.z + d.y) / float(CHUNK)) * CHUNK)
			if seen.has(home):
				continue
			seen[home] = true
			if not got.has(home):
				got[home] = []
			(got[home] as Array).append_array([c.x, c.y, c.z, id])
	for h: Vector2i in got:
		if out.has(h):
			out[h].cells = PackedInt32Array(got[h] as Array)
		elif h.x >= 0 and h.y >= 0:                      # no stone of its own, only its neighbour's rim
			out[h] = {arrays = [], cells = PackedInt32Array(got[h] as Array)}
	if bool(built.get("natural", false)):              # the living rock of a cave: a skin of its own
		var skin := SiteCave.draw(built, off, shell.kept)
		for h2: Vector2i in skin:
			if not out.has(h2):
				out[h2] = {arrays = [], cells = PackedInt32Array()}
			out[h2].rock = skin[h2].arrays
			out[h2].gone = skin[h2].gone
			out[h2].cubes = skin[h2].cubes
	return out


## The volume without the rock that is drawn as a skin (in all pieces, or in `at` alone): the bytes as they were, for set_data() afterwards.
static func hollow(vol: VoxelVolume, shell: Dictionary, at := Vector2i(-1, -1)) -> PackedByteArray:
	var was := vol.get_data()
	var size := vol.get_size()
	var lay := size.x * size.z
	var any := false
	for h: Vector2i in shell:
		if at.x >= 0 and h != at:
			continue
		var p: Dictionary = shell[h]
		for i: int in p.get("cubes", PackedInt32Array()):
			var lo := Vector3i(posmod(i, size.x), floori(i / float(lay)), floori(posmod(i, lay) / float(size.x)))
			vol.fill_box(lo, lo + Vector3i.ONE * (SiteCave.CUBE - 1), 0)
			any = true
		for i2: int in p.get("gone", PackedInt32Array()):
			vol.set_voxel(posmod(i2, size.x), floori(i2 / float(lay)), floori(posmod(i2, lay) / float(size.x)), 0)
			any = true
	return was if any else PackedByteArray()


## Takes the voxels the stones of one piece stand for out of the volume while that piece is meshed: what it took, for show_again().
static func hide(vol: VoxelVolume, piece: Dictionary) -> PackedInt32Array:
	var cs: PackedInt32Array = piece.get("cells", PackedInt32Array())
	var took := PackedInt32Array()
	for i in range(0, cs.size(), 4):
		if cs[i + 3] != 0 and vol.get_voxel(cs[i], cs[i + 1], cs[i + 2]) == cs[i + 3]:
			vol.set_voxel(cs[i], cs[i + 1], cs[i + 2], 0)
			took.append_array([cs[i], cs[i + 1], cs[i + 2], cs[i + 3]])
	return took


static func show_again(vol: VoxelVolume, took: PackedInt32Array) -> void:
	for i in range(0, took.size(), 4):
		vol.set_voxel(took[i], took[i + 1], took[i + 2], took[i + 3])


static func _sorted(keys: Array) -> Array:
	var ks := keys.duplicate()
	ks.sort()
	return ks


func _ready_for(built: Dictionary, p_look: Dictionary) -> void:
	vol = built["volume"]
	look = p_look
	var pal: VoxelPalette = built["pal"]
	var entries: Array = pal.get("_entries")
	_kinds["mortar"] = FineCraft.STONE
	_shades["mortar"] = _one(Color(0.035, 0.032, 0.03))      # theme-lint: ok (the dark of a joint, no skin)
	for g: Variant in pal.groups:
		var name := String(g)
		var cs: Array[Color] = []
		for id: Variant in pal.groups[g]:
			cs.append((entries[int(id)] as Array)[0] as Color)
			if name in WALLS:
				_wall[int(id)] = name
			if name in FLOORS:
				_floor[int(id)] = name
			if name in EARTH:
				_soil[int(id)] = name
			if name in HANGS:
				_of[int(id)] = name
		if not cs.is_empty():
			_shades[name] = _quiet(cs)
			if name == "ddirt":
				var by: Array[Color] = []
				by.assign(_shades[name] as Array)
				by.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
				_dark = by[0] * 0.85
				_light = by[by.size() - 1] * 1.05
			_kinds[name] = FineCraft.WOOD if name in ["dtimber", "dplank", "root", "hmoss"] else FineCraft.STONE
	var o := Vector3(built.get("origin", Vector3i.ZERO))
	for b: Dictionary in built.get("blockers", []):
		kept.append(AABB(Vector3(b["lo"]) + o, Vector3(b["hi"]) - Vector3(b["lo"])).grow(2.0))
	for q: Dictionary in built.get("keep_wall", []):      # niches, tells, plates, riddles: in the level's own cells, hi not counted
		kept.append(AABB(Vector3(q["lo"]), Vector3(q["hi"]) - Vector3(q["lo"])).grow(1.0))


## Four quiet shades of a group: the static of the voxels came from shades far apart lying side by side.
static func _quiet(cs: Array[Color]) -> Array[Color]:
	var mean := Color(0.0, 0.0, 0.0)
	for c: Color in cs:
		mean += c * (1.0 / cs.size())
	mean.a = 1.0
	var out: Array[Color] = []
	for c2: Color in cs:
		out.append(mean.lerp(c2, 0.45))
	return out


static func _one(c: Color) -> Array[Color]:
	return [c]


func _bare(c: Vector3i, n: Vector3i, of: Dictionary, near: Array[AABB]) -> bool:
	if not of.has(vol.get_voxel(c.x, c.y, c.z)) or vol.get_voxel(c.x + n.x, c.y + n.y, c.z + n.z) != 0:
		return false
	for k in range(1, 4):                              # (a thin wall may be worked from its other side too)
		if vol.get_voxel(c.x - n.x * k, c.y - n.y * k, c.z - n.z * k) == 0:
			return false
	var p := Vector3(c) + Vector3.ONE * 0.5
	for b: AABB in near:
		if b.has_point(p):
			return false
	return true


# ------------------------------------------------------------------ a room

func _room(r: Dictionary) -> void:
	if String(r.get("shape", "")) in ["blob", "chasm", "round", "tower", "octagon", "cross"]:
		return
	var lo: Vector3i = r["lo"]
	var hi: Vector3i = r["hi"]
	var fy := int(r["floor_y"])
	var tall := hi.y - fy
	for side in 4:
		var along_x := side < 2
		var n: Vector3i = [Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(1, 0, 0), Vector3i(-1, 0, 0)][side]
		var w: int = [lo.z - 1, hi.z, lo.x - 1, hi.x][side]
		var u := Vector3i(1, 0, 0) if along_x else Vector3i(0, 0, 1)
		var from := Vector3i(lo.x, fy, w) if along_x else Vector3i(w, fy, lo.z)
		_salt = absi(from.x * 31 + from.z * 17 + side * 101)
		_face(from, u, Vector3i(0, 1, 0), n, hi.x - lo.x if along_x else hi.z - lo.z, tall, _wall, &"wall")
	_salt = absi(lo.x * 13 + lo.z * 29)
	if String(look["floor"]) != "":
		var at := Vector3i(lo.x, fy - 1, lo.z)
		var laid := 0
		var trod := 0
		for q in 48:                                   # which floor it is: laid, or trodden earth
			var id := vol.get_voxel(lo.x + int(_dice(q, 41) * (hi.x - lo.x)), fy - 1, lo.z + int(_dice(q, 43) * (hi.z - lo.z)))
			trod += 1 if String(_soil.get(id, "")) == "ddirt" else 0
			laid += 1 if _floor.has(id) else 0
		if trod > laid and _light != Color.BLACK:
			_face(at, Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), hi.x - lo.x, hi.z - lo.z, _soil, &"earth")
		else:
			_face(at, Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), hi.x - lo.x, hi.z - lo.z, _floor, &"floor")
	if String(look["roof"]) != "":
		_face(Vector3i(lo.x, hi.y, lo.z), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, -1, 0), hi.x - lo.x, hi.z - lo.z, _wall, &"roof")


## One plane of a room: `wide` by `high` voxels from `from` along `u` and `v`, seen from `n`.
func _face(from: Vector3i, u: Vector3i, v: Vector3i, n: Vector3i, wide: int, high: int, of: Dictionary, part: StringName) -> void:
	var bare := PackedByteArray()
	bare.resize(wide * high)
	var gone := PackedByteArray()                      # a way through: no wall at all behind
	gone.resize(wide * high)
	var most := {}
	var plane := AABB(Vector3(from), Vector3.ZERO).expand(Vector3(from + u * wide + v * high)).grow(1.0)
	var near: Array[AABB] = []
	for b: AABB in kept:
		if b.intersects(plane):
			near.append(b)
	for j in high:
		for i in wide:
			var c := from + u * i + v * j
			if _bare(c, n, of, near):
				bare[j * wide + i] = 1
				var g := String(of[vol.get_voxel(c.x, c.y, c.z)])
				most[g] = int(most.get(g, 0)) + 1
			elif vol.get_voxel(c.x, c.y, c.z) == 0:
				gone[j * wide + i] = 1
	if part == &"earth":
		_earth(from, wide, high, bare)
		return
	most.erase("dmortar")
	var role := ""
	for g2: Variant in _sorted(most.keys()):
		if role == "" or int(most[g2]) > int(most[role]):
			role = String(g2)
	if role == "":
		return
	var o := Vector3(from)                             # the plane: the air side of those voxels
	for k in 3:
		if n[k] > 0:
			o[k] += 1.0
	o -= Vector3(n)                                    # the foot of the stones: one voxel behind the face
	var rows: Array = look["rows"] if part == &"wall" else ([11, 9, 12] if part == &"floor" else [10, 13])
	var j0 := 0
	var row := 0
	while j0 < high:
		var h := mini(int(rows[posmod(row + _salt, rows.size())]), high - j0)
		var i0 := -int(_dice(row, 1) * float(h))
		while i0 < wide:
			var long: Array = look["long"] if part == &"wall" else [0.9, 1.6]
			var l := maxi(LEAST, roundi(h * lerpf(float(long[0]), float(long[1]), _dice(row, i0 + 7))))
			_stone(o, u, v, n, maxi(i0, 0), mini(i0 + l, wide), j0, j0 + h, wide, bare, gone, role, part, row, i0)
			i0 += l
		j0 += h
		row += 1


## The stone from i0 to i1 in the course j0 to j1, cut to what is bare behind it.
func _stone(o: Vector3, u: Vector3i, v: Vector3i, n: Vector3i, i0: int, i1: int, j0: int, j1: int, wide: int, bare: PackedByteArray, gone: PackedByteArray, role: String, part: StringName, row: int, k: int) -> void:
	var middle := o + Vector3(u) * ((i0 + i1) * 0.5) + Vector3(v) * ((j0 + j1) * 0.5)
	_take_piece(Vector2i(floori(middle.x / float(CHUNK)) * CHUNK, floori(middle.z / float(CHUNK)) * CHUNK))
	for w: Rect2i in _rects(bare, wide, i0, i1, j0, j1):
		var mid := w.position.y * wide
		var jamb := part == &"wall" and ((w.position.x > 0 and gone[mid + w.position.x - 1] == 1) or (w.end.x < wide and gone[mid + w.end.x] == 1))
		# a joint only where the stone itself ends: against a pillar, a carpet, a shelf it goes on under it
		_lay(o, Vector3(u), Vector3(v), Vector3(n), Rect2(w),
			[JOINT if w.position.x == i0 else 0.0, JOINT if w.position.y == j0 else 0.0, JOINT if w.end.x == i1 else 0.0, JOINT if w.end.y == j1 else 0.0], role, part, jamb, row, k)


## What is bare between i0 and i1, j0 and j1, in as few straight cuts as it takes: runs of a row, the same from row to row.
static func _rects(bare: PackedByteArray, wide: int, i0: int, i1: int, j0: int, j1: int) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var open: Array[Vector3i] = []                     # (from, to, first row)
	for j in range(j0, j1 + 1):
		var now: Array[Vector3i] = []
		var i := i0
		while j < j1 and i < i1:
			if bare[j * wide + i] == 0:
				i += 1
				continue
			var e := i
			while e < i1 and bare[j * wide + e] == 1:
				e += 1
			now.append(Vector3i(i, e, j))
			i = e
		for q in now.size():
			for w: Vector3i in open:
				if w.x == now[q].x and w.y == now[q].y:
					now[q].z = w.z
		for w2: Vector3i in open:
			if not now.has(w2):
				out.append(Rect2i(w2.x, w2.z, w2.y - w2.x, j - w2.z))
		open = now
	return out


## A floor of trodden earth: one sheet, a little lower here and there, its tones running into one another, flat stones trodden into it.
## Nothing of it lies higher than the voxels' floor.
func _earth(from: Vector3i, wide: int, high: int, bare: PackedByteArray) -> void:
	var o := Vector3(from)                             # the foot of the foremost layer
	for j0 in range(0, high, TILE):
		for i0 in range(0, wide, TILE):
			var got := _rects(bare, wide, i0, mini(i0 + TILE, wide), j0, mini(j0 + TILE, high))
			if got.is_empty():
				continue
			_take_piece(Vector2i(floori((from.x + i0) / float(CHUNK)) * CHUNK, floori((from.z + j0) / float(CHUNK)) * CHUNK))
			for w: Rect2i in got:
				for j in range(w.position.y, w.end.y):
					for i in range(w.position.x, w.end.x):
						_cells[from + Vector3i(i, 0, j)] = true
				var p: Array[Vector3] = []
				var c: Array[Color] = []
				for q: Vector2i in [w.position, Vector2i(w.end.x, w.position.y), w.end, Vector2i(w.position.x, w.end.y)]:
					var x := float(from.x + q.x)
					var z := float(from.z + q.y)
					p.append(o + Vector3(q.x, 0.95 - 0.55 * _soft(x, z, 13.0, 5) - 0.2 * _soft(x, z, 5.0, 6), q.y))
					var t := clampf(0.7 * _soft(x, z, 31.0, 7) + 0.45 * _soft(x, z, 9.0, 8) - 0.07, 0.0, 1.0)
					var tone: Color = _dark.lerp(_light, t)
					c.append(Color(tone.r, tone.g, tone.b, fc.open_sky))
				var n := (p[3] - p[0]).cross(p[1] - p[0]).normalized()
				fc.quad(p[0], p[1], p[2], p[3], n, c[0], c[1], c[2], c[3], FineCraft.STONE)
			if got.size() == 1 and got[0].size == Vector2i(TILE, TILE) and _dice(i0 + 3, j0 + 5) < 0.09 and _shades.has("drock"):
				var rad := lerpf(0.8, 1.7, _dice(i0, j0 + 9))
				var at := o + Vector3(i0 + 2.0, 0.1, j0 + 2.0)
				fc.turned("drock", at, Vector3.UP, [Vector2(rad, 0.0), Vector2(rad * 0.86, 0.78), Vector2(0.0, 0.86)], 6 + int(_dice(i0, j0) * 2.9), 0.05, _dice(j0, i0), 0.95)


static func _soft(x: float, z: float, wide: float, seed_v: int) -> float:
	return VoxelVolume.value_noise(x / wide, z / wide, 700 + seed_v)


func _take_piece(at: Vector2i) -> void:
	if not _by_piece.has(at):
		var f := FineCraft.new()
		f.uneven = 0.05
		f._k = absi(at.x * 7 + at.y * 131)
		f.kinds = _kinds
		f.shades.merge(_shades, true)
		_by_piece[at] = f
	fc = _by_piece[at]


func _lay(o: Vector3, u: Vector3, v: Vector3, n: Vector3, at: Rect2, gap: Array, role: String, part: StringName, jamb: bool, row: int, k: int) -> void:
	var u0 := at.position.x
	var v0 := at.position.y
	var u1 := at.end.x
	var v1 := at.end.y
	var t := _dice(row * 3 + 1, k)
	var gain := float(look["gain"]) * lerpf(0.90, 1.08, _dice(row, k * 5 + 3))
	for cj in range(int(v0), int(v1)):
		for ci in range(int(u0), int(u1)):
			var c := (o + u * (ci + 0.5) + v * (cj + 0.5) + n * 0.5).floor()
			_cells[Vector3i(c)] = true
	if part == &"wall" and not jamb and _plastered(o + u * u0 + v * v0):
		fc.block("dplaster" if fc.shades.has("dplaster") else role, o, u, v, n, u0, v0, u1, v1, 1.0, 0.0, 0.4, float(look["gain"]))
		return
	var a := o + n * 0.4                               # the joint
	var m := fc.col("mortar", 0.0)
	fc.quad(a + u * u0 + v * v0, a + u * u1 + v * v0, a + u * u1 + v * v1, a + u * u0 + v * v1, n, m, m, m, m, FineCraft.STONE)
	var back: Array = look["back"]
	var deep := 1.0 - lerpf(float(back[0]), float(back[1]), t)
	var edge := 0.4
	if part == &"floor":
		deep = 1.0 - 0.12 * t
		edge = 0.25
	elif jamb:                                         # dressed: the foremost of all, its edges sharp
		deep = 1.0
		edge = 0.25
		gain *= 1.12
	edge = minf(edge, minf(u1 - u0, v1 - v0) * 0.25)
	fc.block(role, o, u, v, n, u0 + float(gap[0]), v0 + float(gap[1]), u1 - float(gap[2]), v1 - float(gap[3]), deep, edge, t, gain)


## A root or a strand of moss from the roof, `long` voxels down from `at`: a stem that winds and thins, with side roots or small leaves. It
## stays within a voxel and a half of the strand it stands for.
func _strand(at: Vector3i, long: int, g: String) -> void:
	var n := 0
	while n < long and String(_of.get(vol.get_voxel(at.x, at.y - n, at.z), "")) == g:       # (what was built through it later is left)
		n += 1
	if n < 1 or not _shades.has(g):
		return
	_take_piece(Vector2i(floori(at.x / float(CHUNK)) * CHUNK, floori(at.z / float(CHUNK)) * CHUNK))
	for k in n:
		_cells[at - Vector3i(0, k, 0)] = true
	_salt = absi(at.x * 131 + at.z * 57)
	var p := Vector3(at) + Vector3(0.5, 1.15, 0.5)
	var root := g == "root"
	var steps := maxi(2, ceili(n / 2.5))
	var each := (float(n) + 0.15) / float(steps)
	var thick := lerpf(0.22, 0.44, _dice(5, 2)) if root else 0.12
	var tone := fc.col(g, _dice(3, 1), lerpf(0.8, 1.1, _dice(7, 4)))
	for i in steps:
		var q := Vector3(at.x + 0.5 + (_dice(i, 11) - 0.5) * 1.5, p.y - each, at.z + 0.5 + (_dice(i, 13) - 0.5) * 1.5)
		var r0 := thick * (1.0 - float(i) / float(steps) * 0.75)
		var r1 := thick * (1.0 - float(i + 1) / float(steps) * 0.75)
		_stem(p, q, r0, r1, tone, FineCraft.WOOD)
		var turn := _dice(i, 17) * TAU
		for s in (1 if root else 4):
			var a := turn + TAU * float(s) / 4.0
			var out := Vector3(cos(a), 0.0, sin(a))
			var foot := p.lerp(q, _dice(i * 7 + s, 19))
			var far := lerpf(0.5, 1.0, _dice(i * 7 + s, 23))
			if root:                                     # a side root, as fine as a cord
				_stem(foot, foot + out * far - Vector3.UP * lerpf(0.6, 1.6, _dice(i * 7 + s, 29)), 0.10, 0.03, tone, FineCraft.WOOD)
			else:                                        # a leaf, seen from both sides
				var side := Vector3(-out.z, 0.0, out.x) * (far * 0.42)
				var tip := foot + out * far - Vector3.UP * far * 0.8
				var mid := foot.lerp(tip, 0.5)
				var k := lerpf(0.7, 1.3, _dice(i * 7 + s, 31))
				var c := Color(tone.r * k, tone.g * k, tone.b * k, tone.a)
				var nn := (Vector3.UP + out * 0.6).normalized()
				_tri(foot, mid + side, tip, nn, c)
				_tri(foot, mid - side, tip, -nn, c)
				_tri(foot, mid + side, tip, -nn, c)
				_tri(foot, mid - side, tip, nn, c)
		p = q


## Three sides of a thin stem.
func _stem(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, kind: float) -> void:
	for s in 3:
		var u0 := Vector3(cos(TAU * s / 3.0), 0.0, sin(TAU * s / 3.0))
		var u1 := Vector3(cos(TAU * (s + 1) / 3.0), 0.0, sin(TAU * (s + 1) / 3.0))
		var k := 0.8 + 0.2 * float(s)
		var q := Color(c.r * k, c.g * k, c.b * k, c.a)
		FineCraft._four(fc.fm, a + u0 * r0, a + u1 * r0, b + u1 * r1, b + u0 * r1, (u0 + u1).normalized(), q, q, q, q, kind)


func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, q: Color) -> void:
	fc.fm.tri(a * S, b * S, c * S, n, q, q, q, Vector3(FineCraft.GRAINED, FineCraft.GRAINED, FineCraft.GRAINED), FineCraft.CLOTH, Vector2.ZERO)


func _plastered(p: Vector3) -> bool:
	var share := float(look["plaster"])
	return share > 0.0 and VoxelVolume.value_noise((p.x + p.z) / 23.0, p.y / 17.0, 61) < share


func _dice(a: int, b: int) -> float:
	return VoxelVolume.hash3(a, b, _salt)


func _arrays(f: FineCraft, off: Vector3) -> Array:
	if (f.fm.v as PackedVector3Array).is_empty():
		return []
	var a: Array = f.fm.result()["arrays"]
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		vs[i] += off * S
	a[Mesh.ARRAY_VERTEX] = vs
	return a
