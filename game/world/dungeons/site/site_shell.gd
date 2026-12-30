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
const DAY := 110.0                     # leaves grow no further from the way in than this
const LIVED := ["lair", "beast_nest", "dragon_roost", "warren", "cave"]      # theme-lint: ok (keys: the kinds of a level)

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
var _scratch := {}                     # voxel -> true: chalk of a tell on a floor
var _chalk := {}
var _by_hand := false                  # the stone in hand lies askew: who lays it says which voxels it stands for
var _told: Array[AABB] = []            # where a tell is
var _cold := false
var _day: Array[Vector3] = []          # the way in from the open, holes to the sky: leaves grow near them alone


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
	var skin := {}
	var natural := bool(built.get("natural", false))
	var rough: Array[AABB] = []                       # a cave room in a built level
	for r9: Dictionary in ((built["rooms"] as Dictionary).values() if not natural else []):
		if String(r9.get("shape", "")) in ["blob", "chasm"] and String(r9.get("shell", "")) != "own":
			rough.append(AABB(Vector3(r9["lo"]), Vector3((r9["hi"] as Vector3i) - (r9["lo"] as Vector3i))).grow(10.0))
	if natural or not rough.is_empty():                # the living rock of a cave: a skin of its own
		var cave := SiteCave.new()
		cave.only = rough
		skin = SiteCave.draw(built, off, shell.kept, cave)
		shell._cave_things(cave, built)
	shell._marks(built)
	shell._cold = String(built.get("kind", "")) == "ice_cavern"
	if int(built.get("level", 0)) == 0:
		shell._day.append(Vector3(built.get("entrance_pos", Vector3i.ZERO)))
	for sky: Variant in (built.get("anchors", {}) as Dictionary).get("sky", []):
		shell._day.append(Vector3(sky))
	for h: Dictionary in built.get("hung", []):
		shell._strand(h["at"], int(h["long"]), String(h["g"]), bool(h.get("holds", false)))
	for id: Variant in _sorted((built["rooms"] as Dictionary).keys() if LOOKS.has(f) else []):
		var r: Dictionary = built["rooms"][id]
		if String(r.get("shell", "")) != "own":
			shell._room(r)
	if LOOKS.has(f):
		for c0: Array in built.get("columns", []):
			shell._drums(c0[0], c0[1])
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
	for h2: Vector2i in skin:
		if not out.has(h2):
			out[h2] = {arrays = [], cells = PackedInt32Array()}
		out[h2].rock = skin[h2].arrays
		out[h2].cubes = skin[h2].cubes
		out[h2].near = skin[h2].get("near", {})
		out[h2].gone = skin[h2].get("gone", PackedInt32Array())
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
			if name == "chalk":
				_chalk[int(id)] = true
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
	for b: Dictionary in built.get("blockers", []):
		if String(b["kind"]) != "secret":              # (a wall one can go through looks like the wall: open() cuts the way)
			kept.append(_box_of(b, built).grow(2.0))
	for q: Dictionary in built.get("keep_wall", []):      # niches, plates, riddles: in the level's own cells, hi not counted
		if String(q["what"]) != "tell":                # (a tell is drawn: _marks)
			kept.append(AABB(Vector3(q["lo"]), Vector3(q["hi"]) - Vector3(q["lo"])).grow(1.0))
	for q2: Dictionary in built.get("keep_wall", []):
		if String(q2["what"]) == "tell":
			_told.append(AABB(Vector3(q2["lo"]), Vector3(q2["hi"]) - Vector3(q2["lo"])))


static func _box_of(b: Dictionary, built: Dictionary) -> AABB:
	var lo := Vector3((b["lo"] as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i))
	return AABB(lo, Vector3((b["hi"] as Vector3i) - (b["lo"] as Vector3i)))


## A secret way was opened: the stones and the skin over it go, in every piece they reach into.
static func open(built: Dictionary, id: String, off: Vector3) -> void:
	var shell: Dictionary = built.get("shell", {})
	var size := (built["volume"] as VoxelVolume).get_size()
	var lay := size.x * size.z
	for b: Dictionary in built.get("blockers", []):
		if String(b["id"]) != id or String(b["kind"]) != "secret":
			continue
		var way := _box_of(b, built).grow(1.0)
		var drawn := AABB((way.position + off) * S, way.size * S)
		for p: Dictionary in shell.values():
			for w: String in ["arrays", "rock"]:
				var a: Array = p.get(w, [])
				if not a.is_empty():
					p[w] = _without(a, drawn)
					if w == "rock":
						p["near"] = SiteCave.near_of(p[w] as Array) if not (p[w] as Array).is_empty() else {}
			var cubes := PackedInt32Array()
			for i: int in p.get("cubes", PackedInt32Array()):
				var lo := Vector3(posmod(i, size.x), floori(i / float(lay)), floori(posmod(i, lay) / float(size.x)))
				if not way.intersects(AABB(lo, Vector3.ONE * SiteCave.CUBE)):
					cubes.append(i)
			p["cubes"] = cubes


## Drawn arrays without the triangles that reach into `box`.
static func _without(a: Array, box: AABB) -> Array:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var left := PackedInt32Array()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(vs.size()))
	for t in range(0, ix.size() - 2, 3):
		var t0 := vs[ix[t]]
		if not box.intersects(AABB(t0, Vector3.ZERO).expand(vs[ix[t + 1]]).expand(vs[ix[t + 2]]).grow(0.001)):
			left.append_array([ix[t], ix[t + 1], ix[t + 2]])
	if left.size() == ix.size():
		return a
	if left.is_empty():
		return []
	var out := a.duplicate()
	out[Mesh.ARRAY_INDEX] = left
	return out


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
	if not (of.has(vol.get_voxel(c.x, c.y, c.z)) or _scratch.has(c)) or vol.get_voxel(c.x + n.x, c.y + n.y, c.z + n.z) != 0:
		return false
	for k in range(1, 4):                              # (a thin wall may be worked from its other side too)
		if vol.get_voxel(c.x - n.x * k, c.y - n.y * k, c.z - n.z * k) == 0:
			return false
	var p := Vector3(c) + Vector3.ONE * 0.5
	for b: AABB in near:
		if b.has_point(p):
			return false
	return true


# ------------------------------------------------------------------ a pillar

## A pillar of the builder's (a round shaft on a foot, under a head) as drums of cut stone, one on the other: each its own tone, its
## edges worked off, now and then one chipped. As thick as the voxels it stands for.
func _drums(lo: Vector3i, hi: Vector3i) -> void:
	var rad := (hi.x - lo.x - 3) / 2.0                  # (the box goes one voxel round the foot)
	var mid := Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.z + hi.z) * 0.5)
	var most := {}
	var there := 0
	for y in range(lo.y, hi.y):
		var g := String(_wall.get(vol.get_voxel(int(mid.x), y, int(mid.z)), ""))
		if g != "":
			there += 1
			if y > lo.y + 2 and y < hi.y - 3:
				most[g] = int(most.get(g, 0)) + 1
	for b: AABB in kept:
		if b.intersects(AABB(Vector3(lo), Vector3(hi - lo))):
			return
	if hi.y - lo.y < 16 or there < hi.y - lo.y or most.is_empty():      # something was built into it: it stays as it is
		return
	most.erase("dmortar")
	var role := ""
	for g2: Variant in _sorted(most.keys()):
		if role == "" or int(most[g2]) > int(most[role]):
			role = String(g2)
	if role == "":
		return
	for y in range(lo.y, hi.y):
		var end := y < lo.y + 3 or y >= hi.y - 3
		var wide := (rad + 1.0) * (rad + 1.0) if end else rad * rad + rad
		for z in range(lo.z, hi.z):
			for x in range(lo.x, hi.x):
				var d := Vector2(x + 0.5 - mid.x, z + 0.5 - mid.z)
				if d.length_squared() <= wide + 0.01 and _wall.has(vol.get_voxel(x, y, z)):
					_cells[Vector3i(x, y, z)] = true
	_at_piece(mid)
	_salt = absi(lo.x * 19 + lo.z * 37)
	var was := fc.uneven
	fc.uneven = 0.02
	var gain := float(look["gain"])
	var r0 := rad + 0.42
	var out := rad + 1.35
	var foot: Array[Vector2] = [Vector2(out, 0.0), Vector2(out, 1.5), Vector2(out - 0.25, 1.75), Vector2(r0 + 0.45, 2.2), Vector2(r0 + 0.45, 2.8), Vector2(r0, 3.0)]
	fc.turned(role, Vector3(mid.x, lo.y, mid.z), Vector3.UP, foot, 14, 0.05, _dice(1, 3), gain * 1.08)
	var head: Array[Vector2] = [Vector2(r0, 0.0), Vector2(r0 + 0.35, 0.3), Vector2(r0 + 0.35, 0.7), Vector2(out - 0.2, 1.7), Vector2(out, 1.9), Vector2(out, 3.0)]
	fc.turned(role, Vector3(mid.x, hi.y - 3, mid.z), Vector3.UP, head, 14, 0.05, _dice(1, 4), gain * 1.08)
	var tall := float(hi.y - lo.y - 6)
	var many := maxi(1, roundi(tall / (rad * 2.0 + 5.0)))
	var each := tall / float(many)
	for k in many:
		var h := each - 0.12
		fc.uneven = 0.05 if _dice(k, 11) < 0.3 else 0.015      # a chipped one
		var one: Array[Vector2] = [Vector2(r0 - 0.28, 0.0), Vector2(r0, 0.3), Vector2(r0, h - 0.3), Vector2(r0 - 0.28, h)]
		fc.turned(role, Vector3(mid.x, lo.y + 3.0 + each * k, mid.z), Vector3.UP, one, 14, 0.05, _dice(k, 7), gain * lerpf(0.86, 1.08, _dice(k, 9)))
	fc.turned("mortar", Vector3(mid.x, lo.y + 2.5, mid.z), Vector3.UP, [Vector2(r0 - 0.3, 0.0), Vector2(r0 - 0.3, tall + 1.0)] as Array[Vector2], 10, 0.0, 0.0)
	fc.uneven = was


# ------------------------------------------------------------------ a room

func _room(r: Dictionary) -> void:
	var lo: Vector3i = r["lo"]
	var hi: Vector3i = r["hi"]
	var fy := int(r["floor_y"])
	var tall := hi.y - fy
	var shape := String(r.get("shape", ""))
	if shape in ["round", "tower", "octagon"]:
		_ring(lo, hi, fy, shape == "octagon")
	for side in (0 if shape in ["blob", "chasm", "round", "tower", "octagon", "cross"] else 4):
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


## The wall of a round or eight-sided room in courses: each stone lies along its own piece of the ring. A stone is laid whole or not at
## all: where a doorway, a niche, a sign or a thing of the wall is, the voxels stay.
func _ring(lo: Vector3i, hi: Vector3i, fy: int, eight: bool) -> void:
	var mid := Vector2((lo.x + hi.x) * 0.5, (lo.z + hi.z) * 0.5)
	var half := Vector2((hi.x - lo.x) * 0.5, (hi.z - lo.z) * 0.5)
	var pts := PackedVector2Array()                    # the ring, a point every half voxel or so
	var many := ceili(TAU * maxf(half.x, half.y) * 2.0)
	for i in many:
		var d := Vector2.from_angle(TAU * float(i) / float(many))
		var q := d.abs() / half
		pts.append(mid + d / (maxf(maxf(q.x, q.y), (q.x + q.y) / 1.42) if eight else q.length()))
	var plane := AABB(Vector3(lo.x, fy, lo.z), Vector3(hi.x - lo.x, hi.y - fy, hi.z - lo.z)).grow(3.0)
	var near: Array[AABB] = []
	for b: AABB in kept:
		if b.intersects(plane):
			near.append(b)
	var longest := sqrt(8.0 * minf(half.x, half.y) * 0.35) if not eight else 99.0      # a longer one would stand off the curve
	_salt = absi(lo.x * 31 + lo.z * 17)
	var rows: Array = look["rows"]
	var long: Array = look["long"]
	var j0 := fy
	var row := 0
	while j0 < hi.y:
		var h := mini(int(rows[posmod(row + _salt, rows.size())]), hi.y - j0)
		var i0 := int(_dice(row, 1) * 12.0)
		var end := i0 + many
		var k := 0
		while i0 < end:
			var l := minf(longest, h * lerpf(float(long[0]), float(long[1]), _dice(row, k + 7)))
			var i1 := i0 + 1
			while i1 < end and pts[posmod(i1, many)].distance_to(pts[posmod(i0, many)]) < l:
				i1 += 1
			if end - i1 < 4:
				i1 = end
			_ring_stone(pts[posmod(i0, many)], pts[posmod(i1, many)], mid, j0, h, near, row, k)
			i0 = i1
			k += 1
		j0 += h
		row += 1


func _ring_stone(a: Vector2, b: Vector2, mid: Vector2, j0: int, h: int, near: Array[AABB], row: int, k: int) -> void:
	var u := (b - a).normalized()
	var n := Vector2(-u.y, u.x)
	if n.dot(mid - a) < 0.0:
		n = -n
	var long := a.distance_to(b)
	var gone := {}
	var most := {}
	for q in ceili(long * 1.5) + 1:
		var on := a + u * minf(long, q / 1.5)
		for y in range(j0, j0 + h):
			for t in 7:                                # from a voxel and a half before the ring to one and a half behind it
				var deep := -1.5 + 0.5 * t
				var p := on - n * deep
				var c := Vector3i(floori(p.x), y, floori(p.y))
				var id := vol.get_voxel(c.x, c.y, c.z)
				if (t == 0 and id != 0) or (t == 6 and not _wall.has(id)) or (id != 0 and not _wall.has(id)):
					return
				if id != 0 and deep < 0.75:
					gone[c] = true
					var g := String(_wall[id])
					most[g] = int(most.get(g, 0)) + 1
	for c2: Vector3i in gone:
		for box: AABB in near:
			if box.has_point(Vector3(c2) + Vector3.ONE * 0.5):
				return
	most.erase("dmortar")
	var role := ""
	for g2: Variant in _sorted(most.keys()):
		if role == "" or int(most[g2]) > int(most[role]):
			role = String(g2)
	if role == "":
		return
	var way := Vector3(n.x, 0.0, n.y)
	var o := Vector3(a.x, j0, a.y) - way * 1.25          # its face a quarter voxel behind the ring
	_at_piece(Vector3((a.x + b.x) * 0.5, j0, (a.y + b.y) * 0.5))
	_by_hand = true
	_lay(o, Vector3(u.x, 0.0, u.y), Vector3.UP, way, Rect2(0.0, 0.0, long, h), [JOINT, JOINT, JOINT, JOINT], role, &"wall", false, row, k)
	_by_hand = false
	for c3: Vector3i in gone:
		_cells[c3] = true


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
				var g := String(of.get(vol.get_voxel(c.x, c.y, c.z), "dmortar"))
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
	if part != &"roof" and _dice(row, 77) < 0.14:      # a course from another bed of the quarry
		gain *= lerpf(0.72, 1.22, _dice(row, 78))
	if part == &"floor" and _dice(row, k * 3 + 79) < 0.08:      # a slab that has sunk and darkened
		gain *= 0.78
	for cj in range(int(v0), int(v1) if not _by_hand else int(v0)):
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
	# (its edge is worked off where the stone itself ends; where a pillar, a carpet, a shelf stands on it, it goes on under that)
	var kind := float(fc.kinds.get(role, FineCraft.STONE))
	var face := fc.col(role, t, gain)
	var worn := fc.col(role, t, gain * 0.45)
	var foot: Array[Vector3] = []
	var top: Array[Vector3] = []
	for c4: Array in [[u0, v0, 0, 1, 1.0, 1.0], [u1, v0, 2, 1, -1.0, 1.0], [u1, v1, 2, 3, -1.0, -1.0], [u0, v1, 0, 3, 1.0, -1.0]]:
		var gu := float(gap[int(c4[2])])
		var gv := float(gap[int(c4[3])])
		foot.append(o + u * (float(c4[0]) + gu * float(c4[4])) + v * (float(c4[1]) + gv * float(c4[5])))
		top.append(o + u * (float(c4[0]) + (gu + (edge if gu > 0.0 else 0.0)) * float(c4[4])) + v * (float(c4[1]) + (gv + (edge if gv > 0.0 else 0.0)) * float(c4[5])) + n * deep)
	fc.quad(top[0], top[1], top[2], top[3], n, face, face, face, face, kind)
	for s: Array in [[0, 1, 1, -v], [1, 2, 2, u], [2, 3, 3, v], [3, 0, 0, -u]]:
		if float(gap[int(s[2])]) > 0.0:
			var i := int(s[0])
			var e := int(s[1])
			fc.quad(foot[i], foot[e], top[e], top[i], (n * edge + (s[3] as Vector3) * deep).normalized(), worn, worn, face, face, kind)


## Whether daylight comes there: near the way in, or under a hole in the roof.
func _lit(at: Vector3i) -> bool:
	for d: Vector3 in _day:
		if Vector2(at.x - d.x, at.z - d.z).length() < DAY:
			return true
	return false


## A root or a strand of moss from the roof, `long` voxels down from `at`: a stem that winds and thins, with side roots or small leaves. It
## stays within a voxel and a half of the strand it stands for.
func _strand(at: Vector3i, long: int, g: String, holds := false) -> void:
	var n := 0
	while long > 0 and String(_of.get(vol.get_voxel(at.x, at.y, at.z), "")) != g:      # (its head was built over)
		at.y -= 1
		long -= 1
	for k0 in long:                                        # (what was built through it later is left)
		if String(_of.get(vol.get_voxel(at.x, at.y - k0, at.z), "")) == g:
			n = k0 + 1
	if n < 1 or not _shades.has(g):
		return
	_take_piece(Vector2i(floori(at.x / float(CHUNK)) * CHUNK, floori(at.z / float(CHUNK)) * CHUNK))
	for k in n:
		if String(_of.get(vol.get_voxel(at.x, at.y - k, at.z), "")) == g:
			_cells[at - Vector3i(0, k, 0)] = true
	_salt = absi(at.x * 131 + at.z * 57)
	var p := Vector3(at) + Vector3(0.5, 1.15, 0.5)
	var leaves := g == "hmoss" and not _cold and _lit(at)
	if g == "hmoss" and _cold and not holds:
		_cone(p + Vector3.UP * 1.5, float(n) * lerpf(0.7, 1.15, _dice(9, 1)) + 1.5, lerpf(0.25, 0.6, _dice(9, 2)), Color(0.46, 0.62, 0.76), 5)      # theme-lint: ok (an icicle, no skin)
		return
	if g == "hmoss" and not leaves:                    # no light, no leaf: a bare root here and there
		if _dice(9, 3) > 0.4 and not holds:
			return
		g = "root" if _shades.has("root") else g
	var root := not leaves
	var steps := maxi(2, ceili(n / 2.5))
	var each := (float(n) + 0.15) / float(steps)
	var thick := lerpf(0.22, 0.44, _dice(5, 2)) if root else 0.12
	var tone := fc.col(g, _dice(3, 1), lerpf(0.8, 1.1, _dice(7, 4)) * (0.55 if root else 1.0))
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


## A cone from the roof, flowing: dripstone, or an icicle.
func _cone(top: Vector3, long: float, r0: float, c: Color, sides: int, root := Color.BLACK) -> void:
	var rings := maxi(3, ceili(absf(long) / 3.0))
	var was: Array[Vector3] = []
	var lean := Vector3(_dice(41, 1) - 0.5, 0.0, _dice(41, 2) - 0.5) * r0 * 0.6
	for j in rings + 1:
		var t := float(j) / float(rings)
		var wide := r0 * (pow(1.0 - t, 1.15) * 0.8 + 1.1 * pow(maxf(0.0, 0.3 - t) / 0.3, 2.0)) * lerpf(0.86, 1.14, _dice(j, 43))
		var now: Array[Vector3] = []
		for s in sides:
			var a := TAU * float(s) / float(sides) + _dice(s, 47) * 0.4
			now.append(top + lean * t - Vector3.UP * long * t + Vector3(cos(a), 0.0, sin(a)) * wide * lerpf(0.8, 1.2, _dice(s, 45)))
		if j > 0:
			for s2 in sides:
				var e := posmod(s2 + 1, sides)
				var m := (now[s2] + now[e] + was[s2] + was[e]) * 0.25
				var n := (was[e] - was[s2]).cross(was[s2] - now[s2])
				var out := Vector3(m.x - top.x - lean.x * t, 0.0, m.z - top.z - lean.z * t)
				if n.length_squared() < 1e-8:
					n = out
				n = n.normalized() * (1.0 if n.dot(out) >= 0.0 else -1.0)
				var k := lerpf(0.82, 1.1, _dice(s2 + j * 9, 49))
				var of := c if root == Color.BLACK else root.lerp(c, clampf(t * 3.0 - 0.6, 0.0, 1.0))      # it grows out of the roof's own rock
				var q := Color(of.r * k, of.g * k, of.b * k, c.a)
				_tri(was[s2], was[e], now[e], n, q, _loose)
				_tri(was[s2], now[e], now[s2], n, q, _loose)
		was = now


## A stone broken from the wall, half sunk.
func _rubble(p: Vector3, big: float, c: Color) -> void:
	var turn := _dice(61, 1) * TAU
	var x := Vector3(cos(turn), 0.0, sin(turn)) * big
	var z := Vector3(-sin(turn), 0.0, cos(turn)) * big * lerpf(0.55, 0.95, _dice(61, 2))
	var tall := big * lerpf(0.45, 0.9, _dice(61, 3))
	var ps: Array[Vector3] = []
	for k in 8:
		var way := x * (1.0 if k & 1 == 1 else -1.0) + z * (1.0 if k & 2 == 2 else -1.0)
		ps.append(p + way * lerpf(0.55, 1.0, _dice(k, 63)) * (0.62 if k > 3 else 1.0) + Vector3.UP * (tall * lerpf(0.6, 1.2, _dice(k, 65)) if k > 3 else -0.5))
	for f: Array in [[4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var a: Vector3 = ps[f[0]]
		var b: Vector3 = ps[f[1]]
		var d: Vector3 = ps[f[2]]
		var e: Vector3 = ps[f[3]]
		var n := (d - a).cross(e - b).normalized()
		if n.dot((a + b + d + e) * 0.25 - (p + Vector3.UP * tall * 0.3)) < 0.0:
			n = -n
		var k2 := lerpf(0.8, 1.15, _dice(int(f[0]) + int(f[2]) * 3, 67))
		var q := Color(c.r * k2, c.g * k2, c.b * k2, c.a)
		_tri(a, b, d, n, q, _loose)
		_tri(a, d, e, n, q, _loose)


const LOOSE := 8.0                     # the shader's mark for a stone broken from living rock; 9: a frozen one
var _loose := LOOSE


## What lies and hangs in a cave: broken stone along the wall's foot, grit, dripstone, bones where something feeds.
func _cave_things(cave: RefCounted, built: Dictionary) -> void:
	var tint: PackedColorArray = cave.get("_tint")
	var lived := String(built.get("kind", "")) in LIVED
	_loose = LOOSE + (1.0 if bool(cave.get("cold")) else 0.0)
	var bone: Array = _shades.get("bone", [])
	for f: Array in cave.get("foot"):
		var p: Vector3 = f[0]
		_salt = absi(int(p.x) * 131 + int(p.z) * 57 + int(p.y) * 7)
		if _dice(1, 1) > 0.5:
			continue
		_at_piece(p)
		var many := 1 + int(_dice(1, 2) * 3.5)
		for k in many:
			_salt += 1013
			var big := lerpf(0.4, 1.3, _dice(2, 3)) if k > 0 else lerpf(0.9, 4.2, pow(_dice(2, 3), 2.0))
			_rubble(p + Vector3(_dice(3, 1) - 0.5, 0.0, _dice(3, 2) - 0.5) * (4.0 if k == 0 else 9.0), big, tint[int(f[1])])
	for g: Array in cave.get("floor_"):
		var p2: Vector3 = g[0]
		_salt = absi(int(p2.x) * 113 + int(p2.z) * 71 + int(p2.y) * 5)
		_at_piece(p2)
		_rubble(p2, lerpf(0.25, 0.8, _dice(5, 7)), tint[int(g[1])])
	for l: Array in cave.get("ledge"):                 # broken from the brow, a hand long and less
		var p4: Vector3 = l[0]
		_salt = absi(int(p4.x) * 89 + int(p4.z) * 43 + int(p4.y) * 11)
		_at_piece(p4)
		_rubble(p4, lerpf(0.5, 1.4, _dice(4, 1)), tint[int(l[1])] * lerpf(0.85, 1.1, _dice(4, 2)))
	if lived and not bone.is_empty():
		_heaps(cave.get("foot"), built["rooms"], bone)
	for h: Array in cave.get("roof"):
		var p3: Vector3 = h[0]
		_salt = absi(int(p3.x) * 97 + int(p3.z) * 61)
		_at_piece(p3)
		var most := float(h[1])
		var c: Color = tint[int(h[2])] * 1.1
		var rock_c: Color = tint[int(h[2])]
		if bool(cave.get("cold")):
			if _dice(7, 9) < 0.5:
				continue
			c = Color(0.42, 0.58, 0.72)                # theme-lint: ok (ice, no skin)
		_cone(p3 + Vector3.UP * 2.5, minf(most, lerpf(9.0, 26.0, _dice(7, 1))) + 1.0, lerpf(1.6, 3.6, _dice(7, 2)), c, 9, rock_c)
		if _dice(7, 6) < 0.4:                              # what has dripped down for as long
			var y := int(p3.y) - 3
			while y > 1 and vol.get_voxel(int(p3.x), y, int(p3.z)) == 0:
				y -= 1
			_cone(Vector3(p3.x, y + 0.6, p3.z), -lerpf(2.0, 4.5, _dice(7, 7)), lerpf(1.3, 2.4, _dice(7, 8)), c, 9, rock_c)
		for k3 in 3 + int(_dice(7, 3) * 5.0):
			_salt += 1019
			var by := p3 + Vector3(_dice(8, 1) - 0.5, 0.0, _dice(8, 2) - 0.5) * 11.0
			if _solid_over(by):
				_cone(by + Vector3.UP * 2.5, minf(most, lerpf(4.0, 10.0, _dice(8, 3))) + 1.0, lerpf(0.5, 1.3, _dice(8, 4)), c, 6, rock_c)


## Where it feeds: one heap in every other room, against the wall.
func _heaps(foot: Array, rooms: Dictionary, bone: Array) -> void:
	for id: Variant in _sorted(rooms.keys()):
		var lo: Vector3i = rooms[id]["lo"]
		var hi: Vector3i = rooms[id]["hi"]
		_salt = absi(lo.x * 7 + lo.z * 3)
		var here: Array = []
		if _dice(1, 9) < 0.5:
			for f: Array in foot:
				var q: Vector3 = f[0]
				if q.x > lo.x and q.x < hi.x and q.z > lo.z and q.z < hi.z and absf(q.y - lo.y) < 12.0:
					here.append(q)
		if here.is_empty():
			continue
		var at: Vector3 = here[int(_dice(1, 8) * (here.size() - 0.01))]
		_at_piece(at)
		for k in 26:
			_salt += 1009
			var out := pow(_dice(6, 3), 0.7) * 9.0
			var round_ := _dice(6, 4) * TAU
			var a := _dice(6, 1) * TAU
			var way := Vector3(cos(a), (_dice(6, 6) - 0.5) * 0.5, sin(a)) * lerpf(0.9, 2.9, _dice(6, 2))
			var mid := at + Vector3(cos(round_), 0.0, sin(round_)) * out + Vector3.UP * (0.2 + 2.2 * maxf(0.0, 1.0 - out / 6.0) * _dice(6, 7))
			var white: Color = (bone[int(_dice(6, 5) * (bone.size() - 0.01))] as Color) * lerpf(0.55, 0.95, _dice(6, 8))
			_stem(mid - way, mid + way, 0.24, 0.20, white, FineCraft.STONE)
			_stem(mid - way * 1.12, mid - way * 0.88, 0.42, 0.30, white, FineCraft.STONE)
			_stem(mid + way * 0.88, mid + way * 1.12, 0.28, 0.40, white, FineCraft.STONE)


func _solid_over(p: Vector3) -> bool:
	return vol.get_voxel(int(p.x), int(p.y) + 1, int(p.z)) != 0 and vol.get_voxel(int(p.x), int(p.y) - 3, int(p.z)) == 0


func _at_piece(p: Vector3) -> void:
	_take_piece(Vector2i(floori(p.x / float(CHUNK)) * CHUNK, floori(p.z / float(CHUNK)) * CHUNK))


## What tells of a secret, drawn as what it is: scratches where a floor was rubbed, one stone that sits proud in the wall. Nothing
## else about the place differs from the wall beside it.
func _marks(built: Dictionary) -> void:
	for t: AABB in _told:
		var lo := Vector3i(t.position)
		var hi := Vector3i(t.end)
		for y in range(lo.y, hi.y):
			for z in range(lo.z, hi.z):
				for x in range(lo.x, hi.x):
					if not _chalk.has(vol.get_voxel(x, y, z)):
						continue
					_scratch[Vector3i(x, y, z)] = true
					_salt = absi(x * 17 + z * 31)
					var p := Vector3(x + 0.5, y + 1.04, z + 0.5)
					_at_piece(p)
					var a := 0.5 + (_dice(3, 3) - 0.5) * 0.5 + float(posmod(lo.x, 6))      # all one way: something was dragged
					var way := Vector3(cos(a), 0.0, sin(a)) * lerpf(1.2, 2.6, _dice(3, 4))
					var side := Vector3(-sin(a), 0.0, cos(a)) * 0.13
					var pale := Color(0.62, 0.60, 0.55)      # theme-lint: ok (scratched stone, no skin)
					_tri(p - way, p + side, p + way, Vector3.UP, pale)
					_tri(p - way, p - side, p + way, Vector3.UP, pale)
		if hi.y - lo.y < 4:
			continue
		var mid := t.get_center()
		for b: Dictionary in built.get("blockers", []):
			var box := _box_of(b, built)
			if not box.has_point(mid):
				continue
			var along := box.size.x > box.size.z       # the wall runs along x
			var u := Vector3(1, 0, 0) if along else Vector3(0, 0, 1)
			for s: float in [-1.0, 1.0]:
				var n := (Vector3(0, 0, 1) if along else Vector3(1, 0, 0)) * s
				var q := mid
				for k in 12:                           # to the face one sees
					if vol.get_voxel(int(floorf(q.x)), int(floorf(q.y)), int(floorf(q.z))) == 0:
						break
					q += n
				q -= n * 0.5
				_at_piece(q)
				_salt = absi(lo.x * 5 + lo.z * 3)
				var c := Color(0.36, 0.29, 0.24)       # theme-lint: ok (another stone than its fellows, no skin)
				var ps: Array[Vector3] = []
				for e: Vector2 in [Vector2(-2.6, -1.5), Vector2(2.6, -1.4), Vector2(2.4, 1.5), Vector2(-2.5, 1.4)]:
					ps.append(q + u * e.x + Vector3.UP * e.y)
				var front := n * 0.55
				_tri(ps[0] + front, ps[1] + front, ps[2] + front, n, c, FineCraft.STONE)
				_tri(ps[0] + front, ps[2] + front, ps[3] + front, n, c, FineCraft.STONE)
				for k2 in 4:
					var g0 := ps[k2]
					var g1 := ps[posmod(k2 + 1, 4)]
					var out := ((g0 + g1) * 0.5 - q).normalized()
					_tri(g0 - n * 2.0, g1 - n * 2.0, g1 + front, out, c * 0.6, FineCraft.STONE)
					_tri(g0 - n * 2.0, g1 + front, g0 + front, out, c * 0.6, FineCraft.STONE)


## Three sides of a thin stem.
func _stem(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, kind: float) -> void:
	for s in 3:
		var u0 := Vector3(cos(TAU * s / 3.0), 0.0, sin(TAU * s / 3.0))
		var u1 := Vector3(cos(TAU * (s + 1) / 3.0), 0.0, sin(TAU * (s + 1) / 3.0))
		var k := 0.8 + 0.2 * float(s)
		var q := Color(c.r * k, c.g * k, c.b * k, c.a)
		FineCraft._four(fc.fm, a + u0 * r0, a + u1 * r0, b + u1 * r1, b + u0 * r1, (u0 + u1).normalized(), q, q, q, q, kind)


func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, q: Color, kind := FineCraft.CLOTH) -> void:
	fc.fm.tri(a * S, b * S, c * S, n, q, q, q, Vector3(FineCraft.GRAINED, FineCraft.GRAINED, FineCraft.GRAINED), kind, Vector2.ZERO)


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
