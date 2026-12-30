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
const LEAST := 2                       # a stone narrower or lower than this is not laid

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
	return out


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
			if name in HANGS:
				_of[int(id)] = name
		if not cs.is_empty():
			_shades[name] = _quiet(cs)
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
		_face(Vector3i(lo.x, fy - 1, lo.z), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 0), hi.x - lo.x, hi.z - lo.z, _floor, &"floor")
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
	var top := j1
	var foot := j0
	# a course that meets something along its whole length keeps the rows that are free
	while top - foot >= LEAST and not _any(bare, wide, i0, i1, top - 1):
		top -= 1
	while top - foot >= LEAST and not _any(bare, wide, i0, i1, foot):
		foot += 1
	if top - foot < LEAST:
		return
	var i := i0
	while i < i1:
		while i < i1 and not _column(bare, wide, i, foot, top):
			i += 1
		var e := i
		while e < i1 and _column(bare, wide, e, foot, top):
			e += 1
		if e - i >= LEAST:
			var jamb := part == &"wall" and ((i > 0 and gone[foot * wide + i - 1] == 1) or (e < wide and gone[foot * wide + e] == 1))
			_lay(o, Vector3(u), Vector3(v), Vector3(n), float(i), float(foot), float(e), float(top), role, part, jamb, row, k)
		i = maxi(e, i + 1)


func _take_piece(at: Vector2i) -> void:
	if not _by_piece.has(at):
		var f := FineCraft.new()
		f.uneven = 0.05
		f._k = absi(at.x * 7 + at.y * 131)
		f.kinds = _kinds
		f.shades.merge(_shades, true)
		_by_piece[at] = f
	fc = _by_piece[at]


func _lay(o: Vector3, u: Vector3, v: Vector3, n: Vector3, u0: float, v0: float, u1: float, v1: float, role: String, part: StringName, jamb: bool, row: int, k: int) -> void:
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
	fc.block(role, o, u, v, n, u0 + 0.14, v0 + 0.14, u1 - 0.14, v1 - 0.14, deep, edge, t, gain)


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
	var steps := maxi(2, ceili(n / 2.0))
	var each := (float(n) + 0.15) / float(steps)
	var tone := _dice(3, 1)
	var thick := lerpf(0.20, 0.42, _dice(5, 2)) if g == "root" else 0.13
	var gain := lerpf(0.8, 1.1, _dice(7, 4))
	for i in steps:
		var q := Vector3(at.x + 0.5 + (_dice(i, 11) - 0.5) * 1.5, p.y - each, at.z + 0.5 + (_dice(i, 13) - 0.5) * 1.5)
		var r0 := thick * (1.0 - float(i) / float(steps) * 0.75)
		var r1 := thick * (1.0 - float(i + 1) / float(steps) * 0.75)
		fc.turned(g, p, q - p, [Vector2(r0, 0.0), Vector2(r1, p.distance_to(q))], 4, 0.12, tone, gain)
		var turn := _dice(i, 17) * TAU
		for s in (2 if g == "root" else 5):
			var a := turn + TAU * float(s) / (2.0 if g == "root" else 5.0)
			var out := Vector3(cos(a), 0.0, sin(a))
			var foot := p.lerp(q, _dice(i * 7 + s, 19))
			var far := lerpf(0.5, 1.0, _dice(i * 7 + s, 23))
			if g == "root":                              # a side root, as fine as a cord
				var tip := foot + out * far - Vector3.UP * lerpf(0.6, 1.6, _dice(i * 7 + s, 29))
				fc.turned(g, foot, tip - foot, [Vector2(0.10, 0.0), Vector2(0.03, foot.distance_to(tip))], 3, 0.1, tone, gain)
			else:
				_leaf(g, foot, out, far, gain * lerpf(0.75, 1.25, _dice(i * 7 + s, 31)), _dice(i * 7 + s, 37))
		p = q


## A leaf on its stem, folded along its rib, seen from both sides.
func _leaf(g: String, from: Vector3, out: Vector3, far: float, gain: float, t: float) -> void:
	var side := Vector3(-out.z, 0.0, out.x)
	var tip := from + out * far - Vector3.UP * far * 0.8
	var mid := from.lerp(tip, 0.45) + Vector3.UP * 0.12
	var q := fc.col(g, t, gain)
	for s: float in [-1.0, 1.0]:
		var nn := (Vector3.UP + out * 0.4 + side * s * 0.5).normalized()
		var edge := mid + side * (s * far * 0.42)
		fc.quad(from, edge, tip, mid, nn, q, q, q, q, FineCraft.CLOTH)
		fc.quad(from, edge, tip, mid, -nn, q, q, q, q, FineCraft.CLOTH)


func _plastered(p: Vector3) -> bool:
	var share := float(look["plaster"])
	return share > 0.0 and VoxelVolume.value_noise((p.x + p.z) / 23.0, p.y / 17.0, 61) < share


static func _any(bare: PackedByteArray, wide: int, i0: int, i1: int, j: int) -> bool:
	for i in range(i0, i1):
		if bare[j * wide + i] == 1:
			return true
	return false


static func _column(bare: PackedByteArray, wide: int, i: int, j0: int, j1: int) -> bool:
	for j in range(j0, j1):
		if bare[j * wide + i] == 0:
			return false
	return true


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
