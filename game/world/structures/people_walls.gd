class_name PeopleWalls
extends CultureForms
## Each people's town wall, known from the road by its outline alone (docs/CULTURES.md 7.4; rules town_cultures "wall_swap").
## Five pieces a people, drawn with CultureForms' strokes, their outer face to +z:
##   wall_<people>     eight metres (128 voxels) end to end, so that runs meet
##   gate_<people>     its way 3 m clear and 3.6 m high at least, a loaded cart's and a rider's with a lance
##   tower_<people>    for the corners
##   shut_<people>     what shuts that gate, in the gate's own frame and lot: leaves, a portcullis, a lift bridge, a hurdle
##   breach_<people>   the wall broken through in a siege, a way in over its own fallen stuff (_breach; drawn from the wall)
## The peoples' drawings stand in KITS, two to a file; each file's PIECES (here OWN: a kit extends this class) names its pieces and their lots.
##   hearthfolk   coursed field stone, over it a roofed timber gallery from end to end; round towers in tall shingle caps
##   fjordfolk    a turfed bank with split trunks set on it, their points against the sky; open log towers, gables crossed

const IRON := &"iron"                  # theme-lint: ok, the name of a group in the palette the theme brings
const OWN := {
	&"wall_hearthfolk": Vector3i(128, 122, 48), &"gate_hearthfolk": Vector3i(168, 238, 112), &"tower_hearthfolk": Vector3i(96, 226, 96), &"shut_hearthfolk": Vector3i(168, 238, 112), &"breach_hearthfolk": Vector3i(128, 122, 88),
	&"wall_fjordfolk": Vector3i(128, 116, 84), &"gate_fjordfolk": Vector3i(168, 196, 128), &"tower_fjordfolk": Vector3i(96, 218, 96), &"shut_fjordfolk": Vector3i(168, 196, 128), &"breach_fjordfolk": Vector3i(128, 116, 104),
}
const KITS: Array[String] = ["res://world/structures/people_walls.gd", "res://world/structures/people_walls_stone.gd", "res://world/structures/people_walls_green.gd",
	"res://world/structures/people_walls_dry.gd", "res://world/structures/people_walls_canopy.gd"]
const WAY := 28                        # half the way through a gate (1/16 m)
const WAY_H := 65

static var _of := {}                    # piece -> [its kit's script, its lot]
static var _mutex := Mutex.new()

var watch: Array = []                   # where a watchman stands: [x, y, z] voxels, y over the ground, his feet
var shuts := {}                          # how a shut_ piece moves out of the way: {"how": "swing" | "drop" | "lift" | "tilt", ...}


static func kit_pieces() -> Dictionary:
	_mutex.lock()
	if _of.is_empty():
		for path in KITS:
			if not ResourceLoader.exists(path):
				continue
			var kit := load(path) as GDScript
			if not is_instance_valid(kit):
				push_error("PeopleWalls: %s does not load" % path)
				continue
			var its: Dictionary = kit.get_script_constant_map()["OWN" if path == KITS[0] else "PIECES"]
			for t: StringName in its:
				_of[t] = [kit, its[t]]
	_mutex.unlock()
	return _of


static func has(t: StringName) -> bool:
	return kit_pieces().has(t)


static func raise(t: StringName, seed_v: int, ctx: Dictionary) -> Dictionary:
	var rec: Array = kit_pieces()[t]
	var f := (rec[0] as GDScript).new() as PeopleWalls
	var out := CultureForms.grow_form(f, t, rec[1], seed_v, ctx)
	if not f.watch.is_empty():
		out["meta"]["watch"] = f.watch
	if not f.shuts.is_empty():
		out["meta"]["shut"] = f.shuts
	return out


# ------------------------------------------------------------------ strokes

## A block of one shade, quick.
func mass(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName, i := 0) -> void:
	var ids: Array = pal.groups[g]
	vol.fill_box(Vector3i(maxi(x0, 0), y0 + Y0, maxi(z0, 0)), Vector3i(mini(x1, w - 1), y1 + Y0, mini(z1, d - 1)), int(ids[posmod(i, ids.size())]))


## An upright trunk of one shade, a paler line where it was split; `point` voxels of it hewn to a point.
func trunk(x: int, z: int, y0: int, y1: int, r: int, i: int, point := 0) -> void:
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := sqrt(float(dx * dx + dz * dz))
			if q > float(r) + 0.3 or x + dx < 0 or x + dx >= w or z + dz < 0 or z + dz >= d:
				continue
			var top := y1 - int(q / float(r) * float(point))
			mass(x + dx, y0, z + dz, x + dx, top - 4, z + dz, &"logwall", i + (1 if dx == r - 1 else 0))
			mass(x + dx, maxi(top - 3, y0), z + dz, x + dx, top, z + dz, &"freshoak" if point > 0 else &"logwall", i)


## Field stone in courses: every stone its own length and shade, a joint round it. x runs along, the face at z.
func fieldstone(x0: int, x1: int, z: int, y0: int, y1: int, deep: int) -> void:
	var y := y0
	var row := 0
	while y < y1:
		var hgt := 5 + int(VoxelVolume.hash3(row, 3, sd % 5) * 4.0)
		var x := x0 - int(VoxelVolume.hash3(row, 7, 1) * 12.0)
		while x <= x1:
			var long := 8 + int(VoxelVolume.hash3(row, x + 300, 2) * 11.0)
			var out := 1 if VoxelVolume.hash3(row, x + 300, 9) > 0.66 else 0
			mass(maxi(x, x0), y, z, mini(x + long - 2, x1), mini(y + hgt - 2, y1), z + deep * (out + 1), &"found", int(VoxelVolume.hash3(row, x + 300, 4) * 97.0))
			x += long
		y += hgt
		row += 1


## Rows of shingles down a slope along x: from (z0, y0) at the ridge to (z1, y1) at the eave.
func shingles(x0: int, x1: int, z0: int, y0: int, z1: int, y1: int, g := &"shingle", t := 3) -> void:
	var n := absi(z1 - z0)
	for k in n + 1:
		var z := z0 + signi(z1 - z0) * k
		var y := int(round(lerpf(float(y0), float(y1), float(k) / float(n))))
		var row := k / 5
		var x := x0 - posmod(row * 3, 6)
		while x <= x1:
			mass(maxi(x, x0), y - t, z, mini(x + 4, x1), y + (1 if posmod(k, 5) > 2 else 0), z, g, int(VoxelVolume.hash3(row, x + 60, sd % 9) * 97.0))
			x += 6


## A cone of shingles over a round tower.
func cap(x: int, z: int, r: float, y0: int, rise: float, g := &"shingle") -> void:
	round_roof(float(x), float(z), r, 4, g, func(q: float) -> float:
		var t := 1.0 - q / r
		return float(y0) + rise * (t * 0.82 + t * t * 0.18), 5)
	mass(x - 1, y0 + int(rise) - 6, z - 1, x + 1, y0 + int(rise) + 9, z + 1, IRON)


## The wall drawn so far broken through at its middle: a ragged gap 3 m wide at the foot, what fell from it heaped in the way and
## before it, no step in it higher than a man takes. `stuff` is what the heap is of: a group of the palette.
func breach(z_mid: int, stuff: StringName, high := 9) -> void:
	var ids: Array = pal.groups[stuff]
	var heap := func(x: int, z: int) -> int:                     # its top: highest in the gap, running out to both sides
		var far := maxf(absf(float(z - z_mid)) / float(maxi(d - 1 - z_mid if z > z_mid else z_mid, 24)), absf(float(x - cx)) / 62.0)
		return int(float(high) * clampf(1.15 - far, 0.0, 1.0) + VoxelVolume.hash3(x / 5, z / 5, 21) * 2.4)
	for ix in w:
		for iz in d:
			var top: int = heap.call(ix, iz)
			for y in range(0, h):
				var torn := 25.0 + float(y) * 0.16 + (VoxelVolume.hash3(y / 6, 1 if ix > cx else 2, sd % 7) - 0.5) * 11.0
				if absf(float(ix - cx)) < torn:
					clear(ix, y, iz, ix, y, iz)
			if absf(float(ix - cx)) < 60.0 and top > 0:
				for y2 in range(-6, top):
					if not filled(ix, y2, iz):
						mass(ix, y2, iz, ix, y2, iz, stuff, int(VoxelVolume.hash3(ix / 5, iz / 5, 22) * float(ids.size() * 7)))
	for k in 12:                                                  # and greater pieces beside the way
		var bx := cx + (1 if k % 2 == 0 else -1) * (30 + int(VoxelVolume.hash3(k, 5, sd % 11) * 26.0))
		var bz := z_mid + int((VoxelVolume.hash3(k, 6, sd % 11) - 0.35) * float(d - z_mid) * 1.3)
		var r := 4 + int(VoxelVolume.hash3(k, 7, 3) * 5.0)
		mass(bx - r, 0, bz - r / 2, bx + r / 2, r + 3, bz + r, stuff, k)


## The way through, cut last: an arch, its ring of long stones on both faces.
func way(z0: int, z1: int, ring: StringName, arch := true) -> void:
	for iz in range(z0, z1 + 1):
		for ix in range(cx - WAY, cx + WAY):
			var q := (float(ix - cx) + 0.5) / float(WAY)
			var crown := 50 + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * 22.0)) if arch else WAY_H
			clear(ix, -8, iz, ix, crown - 1, iz)
			if arch and (iz < z0 + 2 or iz > z1 - 3):
				for y in range(crown, crown + 6):
					if filled(ix, y, iz):
						shade(ix, y, iz, ring, posmod(int((atan2(float(y - 50), float(ix - cx)) + PI) * 8.0), 2))
	door = [cx, 1, z1, WAY * 2 - 12, 60]


# ------------------------------------------------------------------ hearthfolk

func _wall_hearthfolk() -> void:
	mass(0, -8, 12, w - 1, 68, 30, &"found", 1)
	fieldstone(0, w - 1, 31, -8, 67, 1)
	for ix in range(0, w, 3):                                    # the inner face, plain rubble
		for y in range(0, 68, 6):
			mass(ix, y, 11, ix + 2, y + 4, 11, &"found", int(VoxelVolume.hash3(ix, y, 3) * 97.0))
	mass(0, -8, 31, w - 1, 6, 34, &"found", 2)                   # battered foot
	mass(0, 7, 31, w - 1, 12, 32, &"found", 3)
	# the gallery: beams out over the face, a breast of boards with loops, posts, and the long roof
	for x in range(8, w, 16):
		mass(x - 1, 64, 6, x + 1, 67, 40, &"doak", x)
		for k in 8:                                               # braces under it
			mass(x - 1, 54 + k, 32 + k, x + 1, 57 + k, 33 + k, &"doak", 1)
		mass(x - 1, 70, 37, x + 1, 99, 39, &"doak", x)
		mass(x - 1, 70, 7, x + 1, 99, 9, &"doak", x + 1)
	mass(0, 68, 6, w - 1, 69, 40, &"plank", 2)
	for x2 in range(0, w, 6):
		var gap := posmod(x2, 48) == 18
		mass(x2, 70, 38, x2 + 4, 76 if gap else 86 - posmod(x2 * 7, 3), 39, &"plank", x2)
	mass(0, 84, 37, w - 1, 85, 37, &"doak", 0)
	mass(0, 98, 37, w - 1, 100, 39, &"doak", 0)
	mass(0, 98, 7, w - 1, 100, 9, &"doak", 0)
	mass(0, 80, 8, w - 1, 81, 8, &"doak", 1)                      # a rail inward
	shingles(0, w - 1, 22, 118, 46, 96)
	shingles(0, w - 1, 22, 118, 2, 98)
	mass(0, 118, 21, w - 1, 120, 23, &"doak", 1)
	for x3 in range(8, w, 32):
		mass(x3 - 1, 100, 9, x3 + 1, 102, 37, &"doak", 0)
	watch = [[cx, 70, 28]]
	door = [cx, 1, 31, 12, 30]


func _round_tower(x: int, z: int, r: float, top: int, rise: float) -> void:
	drum(x, z, -8, top, 0.0, r - 2.0, &"found")
	var row := 0
	var y := -8
	while y < top:                                                # laid courses round it
		var hgt := 5 + int(VoxelVolume.hash3(row, 3, 77) * 4.0)
		for iz in range(z - int(r) - 1, z + int(r) + 2):
			for ix in range(x - int(r) - 1, x + int(r) + 2):
				var v := Vector2(ix - x, iz - z)
				var q := v.length() - (2.0 * maxf(1.0 - float(y) / 26.0, 0.0))
				if q > r or q < r - 4.6 or ix < 0 or iz < 0 or ix >= w or iz >= d:
					continue
				var along := int((atan2(v.y, v.x) + PI) * r + VoxelVolume.hash3(row, 5, 1) * 14.0)
				if posmod(along, 13) == 0:
					continue
				mass(ix, y, iz, ix, mini(y + hgt - 2, top), iz, &"found", int(VoxelVolume.hash3(row, along / 13, 4) * 97.0))
		y += hgt
		row += 1
	# a timbered ring over it, wider than the stone, and the cap
	for k in 24:
		var a := TAU * float(k) / 24.0
		var dv := Vector2(cos(a), sin(a))
		rod(Vector3(x + dv.x * (r - 2.0), top - 12, z + dv.y * (r - 2.0)), Vector3(x + dv.x * (r + 4.0), top, z + dv.y * (r + 4.0)), 1.0, &"doak")
	drum(x, z, top, top + 2, 0.0, r + 5.0, &"doak")
	drum(x, z, top + 3, top + 26, r + 2.4, r + 4.6, &"plast")
	for k2 in 16:
		var a2 := TAU * float(k2) / 16.0
		var p := Vector2(x + cos(a2) * (r + 4.4), z + sin(a2) * (r + 4.4))
		post(int(round(p.x)), top + 3, int(round(p.y)), top + 26, 1, &"doak")
		if k2 % 2 == 0:                                            # a shuttered light between
			var m := Vector2(x + cos(a2 + TAU / 32.0) * (r + 4.0), z + sin(a2 + TAU / 32.0) * (r + 4.0))
			box(int(m.x) - 2, top + 10, int(m.y) - 2, int(m.x) + 2, top + 19, int(m.y) + 2, &"char")
	drum(x, z, top + 25, top + 27, r + 1.0, r + 5.6, &"doak")
	cap(x, z, r + 9.0, top + 27, rise)


func _tower_hearthfolk() -> void:
	_round_tower(cx, cz, 32.0, 112, 74.0)
	for y: int in [44, 82]:
		for s: int in [-1, 1]:
			clear(cx - 1, y, cz + s * 30 - 3, cx + 1, y + 12, cz + s * 30 + 3)
	watch = [[cx, 115, cz]]
	door = [cx, 1, cz + 32, 12, 30]


func _gate_hearthfolk() -> void:
	mass(34, -8, 34, w - 35, 92, 78, &"found", 1)
	fieldstone(34, w - 35, 79, -8, 91, 1)
	for ix in range(34, w - 34, 4):
		for y in range(0, 92, 6):
			mass(ix, y, 33, ix + 2, y + 4, 33, &"found", int(VoxelVolume.hash3(ix, y, 5) * 97.0))
	_round_tower(26, 66, 21.0, 134, 62.0)                      # the elder tower, its watch over the road, and the lower one
	_round_tower(w - 25, 66, 18.0, 98, 44.0)
	# the gatehouse chamber: a timbered storey under a roof across the way, its gable to the road
	mass(46, 93, 30, w - 47, 95, 86, &"doak", 0)
	mass(48, 96, 32, w - 49, 124, 84, &"plast", 1)
	for x in range(48, w - 48, 12):
		for z: int in [31, 85]:
			mass(x, 96, z, x + 2, 124, z, &"doak", x)
	for z2: int in [31, 85]:
		mass(48, 96, z2, w - 49, 98, z2, &"doak", 0)
		mass(48, 109, z2, w - 49, 111, z2, &"doak", 1)
		mass(48, 122, z2, w - 49, 125, z2, &"doak", 0)
		for s: int in [-14, 0, 14]:
			mass(cx + s - 4, 112, z2, cx + s + 4, 120, z2, &"pane", s)
	for k in range(0, 41):                                         # gable walls and the steep roof
		var up := 126 + int(float(k) * 1.15)
		mass(46 + k - 6, up - 6, 26, 46 + k - 4, up, 90, &"shingle", int(float(k) / 5.0) * 7)
		mass(w - 47 - k + 4, up - 6, 26, w - 47 - k + 6, up, 90, &"shingle", int(float(k) / 5.0) * 7 + 1)
		for z3: int in [33, 83]:
			mass(46 + k, 125, z3, 46 + k, up - 4, z3, &"plast", 0)
			mass(w - 47 - k, 125, z3, w - 47 - k, up - 4, z3, &"plast", 0)
	mass(cx - 3, 170, 26, cx + 2, 173, 90, &"doak", 0)
	mass(cx - 1, 126, 84, cx, 168, 84, &"doak", 0)
	mass(cx - 26, 140, 84, cx + 25, 142, 84, &"doak", 0)
	for q: int in [-1, 1]:                                         # the town's cloth either side of the way
		var bx := cx + q * 34
		mass(bx - 5, 56, 82, bx + 5, 84, 82, &"rug", 1)
		mass(bx - 6, 85, 81, bx + 6, 86, 83, &"doak", 0)
	way(26, 90, &"stone")
	for s2: int in [-1, 1]:                                        # a lantern for who comes late, on an iron arm
		rod(Vector3(cx + s2 * 33, 78, 80), Vector3(cx + s2 * 33, 80, 92), 1.0, IRON)
		mass(cx + s2 * 33 - 2, 66, 89, cx + s2 * 33 + 2, 73, 93, &"pane", 1)
		mass(cx + s2 * 33 - 3, 74, 88, cx + s2 * 33 + 3, 77, 94, IRON)
	watch = [[26, 137, 66]]


## Two leaves of oak on long straps, a wicket in the one.
func _shut_hearthfolk() -> void:
	_leaves(56, &"doak")
	mass(cx + 7, 0, 55, cx + 20, 33, 55, &"plank", 3)
	mass(cx + 8, 1, 60, cx + 19, 32, 60, &"plank", 3)
	door = [cx, 1, 60, WAY * 2 - 6, 60]
	shuts = {"how": "swing", "hinges": [[cx - WAY, 58], [cx + WAY, 58]], "deg": 88}


## A gate's two leaves in their arch, their middle at z.
func _leaves(z: int, g: StringName) -> void:
	for ix in range(cx - WAY, cx + WAY):
		var q := (float(ix - cx) + 0.5) / float(WAY)
		var crown := 50 + int(round(sqrt(maxf(1.0 - q * q, 0.0)) * 22.0))
		if ix != cx:
			mass(ix, 0, z, ix, crown - 1, z + 4, g, posmod(ix, 28) / 5)
	for y: int in [10, 28, 46]:
		mass(cx - WAY, y, z + 5, cx - 3, y + 2, z + 5, IRON)
		mass(cx + 3, y, z + 5, cx + WAY - 1, y + 2, z + 5, IRON)


func _breach_hearthfolk() -> void:
	_wall_hearthfolk()
	breach(21, &"found")


# ------------------------------------------------------------------ fjordfolk

## The bank both pieces of it stand on: turf, steep to the field, its foot in stones.
func _bank(top: int, z_in: int, z_out: int) -> void:
	for z in range(z_in - 14, d):
		var up := top
		if z < z_in:
			up = top - int(float(z_in - z) * float(top) / 14.0)
		elif z > z_out:
			up = top - int(float(z - z_out) * float(top) / float(d - 1 - z_out))
		if up < 0:
			continue
		mass(0, -8, z, w - 1, up - 2, z, &"dirt", 1)
		for x in range(0, w, 8):                                  # sods, two hands long, laid in rows
			var o := posmod(z / 4 * 3, 8)
			var u := up + (1 if VoxelVolume.hash3(x, z / 4, 3) > 0.7 else 0)
			for x0: int in ([x + o] if x > 0 or o == 0 else [o - 8, o]):
				mass(x0, up - 1, z, x0 + 7, u, z, &"turf", int(VoxelVolume.hash3(x0, z / 4, 8) * 97.0))
	for x2 in range(2, w - 6, 11):
		var r := 3 + int(VoxelVolume.hash3(x2, 4, 4) * 3.0)
		mass(x2, -4, d - 9, x2 + r + 3, r, d - 4, &"stone", x2)


func _wall_fjordfolk() -> void:
	_bank(30, 26, 44)
	for i in 16:
		var hgt := 92 + int(VoxelVolume.hash3(i, sd % 13, 5) * 15.0)
		trunk(4 + i * 8, 40 + (i % 2), 6, hgt, 4, int(VoxelVolume.hash3(i, 2, 7) * 97.0), 11)
	mass(0, 74, 35, w - 1, 77, 36, &"doak", 0)                      # the rail that binds them, the walk behind
	mass(0, 48, 35, w - 1, 51, 36, &"doak", 1)
	for x in range(8, w, 24):
		trunk(x, 20, -4, 56, 2, x)
		mass(x - 1, 52, 18, x + 1, 55, 38, &"doak", x)
		for k in 10:
			mass(x - 1, 56 + k, 26 + k, x + 1, 59 + k, 27 + k, &"doak", 0)
	for x2 in range(0, w, 7):
		mass(x2, 56, 17, x2 + 5, 57, 38, &"plank", x2)
	watch = [[cx, 58, 26]]
	door = [cx, 1, 40, 12, 30]


## Four trunks leaning in, a boarded floor with a breast of shields, a steep roof whose gable boards cross like horns.
func _log_tower(x: int, z: int, half: int, floor_y: int, rise: int, front: int) -> void:
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			rod(Vector3(x + sx * (half + 6), -6, z + sz * (half + 6)), Vector3(x + sx * half, floor_y + 38, z + sz * half), 3.0, &"logwall")
	for y: int in [20, floor_y - 26]:
		for s: int in [-1, 1]:
			rod(Vector3(x - half - 4, y, z + s * (half + 4)), Vector3(x + half + 4, y + 22, z + s * (half + 2)), 1.6, &"doak")
			rod(Vector3(x + half + 4, y, z + s * (half + 4)), Vector3(x - half - 4, y + 22, z + s * (half + 2)), 1.6, &"doak")
			rod(Vector3(x + s * (half + 4), y, z - half - 4), Vector3(x + s * (half + 2), y + 22, z + half + 4), 1.6, &"doak")
	mass(x - half - 6, floor_y - 3, z - half - 6, x + half + 6, floor_y - 1, z + half + 6, &"doak", 0)
	for x2 in range(x - half - 7, x + half + 7, 6):
		mass(x2, floor_y, z - half - 7, x2 + 4, floor_y + 1, z + half + 7, &"plank", x2)
	for x3 in range(x - half - 6, x + half + 5, 5):
		for z3: int in [z - half - 6, z + half + 5]:
			mass(x3, floor_y + 2, z3, x3 + 3, floor_y + 16 - posmod(x3, 3), z3 + 1, &"plank", x3 * 3)
	for z4 in range(z - half - 6, z + half + 5, 5):
		for x4: int in [x - half - 6, x + half + 5]:
			mass(x4, floor_y + 2, z4, x4 + 1, floor_y + 16 - posmod(z4, 3), z4 + 3, &"plank", z4 * 3)
	for k3: int in [-1, 0, 1]:                                      # shields hung out
		var c := Vector2i(x + k3 * (half * 2 / 3), floor_y + 9)
		var zf := z + front * (half + 8)
		for dy in range(-6, 7):
			var hx := int(sqrt(maxf(38.0 - float(dy * dy), 0.0)))
			mass(c.x - hx, c.y + dy, mini(zf, zf - front), c.x + hx, c.y + dy, maxi(zf, zf - front), &"rpaint" if k3 == 0 else &"ochre", 0)
		mass(c.x - 1, c.y - 1, mini(zf, zf + front), c.x + 1, c.y + 1, maxi(zf, zf + front), IRON)
	# the roof: ridge along z, its boards run on past the ridge
	var ey := floor_y + 38
	mass(x - half - 3, ey - 2, z - half - 3, x + half + 3, ey, z + half + 3, &"doak", 1)
	var span := half + 11
	for k in span + 1:
		var y2 := ey + int(float(k) * float(rise) / float(span)) - 4
		for sx2: int in [-1, 1]:
			var ex := x + sx2 * (span - k)
			mass(ex, y2 - 4, z - half - 10, ex, y2 + 1, z + half + 10, &"shingle", (k / 5) * 5 + (1 if sx2 > 0 else 0))
			for zg: int in [z - half - 4, z + half + 3]:             # boarded gables
				mass(ex, ey, zg, ex, y2 - 3, zg + 1, &"plank", ex / 4)
	for sx3: int in [-1, 1]:
		for ze: int in [z - half - 11, z + half + 11]:
			rod(Vector3(x - sx3 * span, ey - 2, ze), Vector3(x + sx3 * 10, ey + rise + int(10.0 * float(rise) / float(span)), ze), 1.5, &"freshoak")
			rod(Vector3(x + sx3 * 10, ey + rise + int(10.0 * float(rise) / float(span)), ze), Vector3(x + sx3 * 17, ey + rise + int(10.0 * float(rise) / float(span)) + 1, ze), 1.4, &"freshoak")


func _tower_fjordfolk() -> void:
	mass(cx - 36, -8, cz - 36, cx + 36, 2, cz + 36, &"stone", 1)
	for y in range(3, 66, 7):                                       # a log crib below
		var n := 27
		for s: int in [-1, 1]:
			mass(cx - n - 4, y, cz + s * n - 3, cx + n + 4, y + 5, cz + s * n + 3, &"logwall", y)
			mass(cx + s * n - 3, y + 3, cz - n - 4, cx + s * n + 3, y + 8, cz + n + 4, &"logwall", y + 1)
	_log_tower(cx, cz, 24, 100, 64, 1)
	watch = [[cx, 102, cz]]
	door = [cx, 1, cz + 30, 12, 30]


func _gate_fjordfolk() -> void:
	for x: int in [27, w - 28]:                                      # two log cribs, filled, either side of the way
		mass(x - 21, -8, 32, x + 21, 80, 84, &"dirt", 0)
		for y in range(-4, 82, 7):
			for z: int in [30, 85]:
				mass(x - 25, y, z - 3, x + 25, y + 5, z + 3, &"logwall", y + z)
			for x2: int in [x - 22, x + 22]:
				mass(x2 - 3, y + 3, 26, x2 + 3, y + 8, 89, &"logwall", y + x2)
		_log_tower(x, 58, 16, 88, 48, 1)
	# a bridge of boards over the way, and the carved beam
	mass(44, 74, 34, w - 45, 78, 82, &"doak", 0)
	for x3 in range(44, w - 45, 6):
		mass(x3, 79, 32, x3 + 4, 80, 84, &"plank", x3)
		mass(x3, 81, 83, x3 + 4, 97 - posmod(x3, 4), 84, &"plank", x3 * 3)
		mass(x3, 81, 32, x3 + 4, 92, 33, &"plank", x3 * 5)
	mass(40, 66, 84, w - 41, 73, 90, &"freshoak", 0)
	for q in range(44, w - 44, 10):
		mass(q, 68, 91, q + 5, 71, 91, &"rpaint", 0)
	for s: int in [-1, 1]:                                           # the beasts that look down on who comes
		_ship_beast(Vector3(cx + s * 38, 72, 88), s)
	for q2 in 3:                                                      # and a ship's bell under the beam, struck for a guest
		mass(cx - 6 + q2, 58 + q2 * 3, 86 + q2, cx + 6 - q2, 60 + q2 * 3, 98 - q2, &"ochre", 0)
	way(24, 82, &"stone", false)
	watch = [[27, 90, 58], [w - 28, 90, 58]]


## A beast's head on its neck, four metres from beam to brow: the point of that gate.
func _ship_beast(e: Vector3, s: int) -> void:
	var nape := e + Vector3(s * 9, 34, 6)
	rod(e, e + Vector3(s * 11, 16, 9), 7.0, &"freshoak")
	rod(e + Vector3(s * 11, 16, 9), nape, 6.4, &"freshoak")
	rod(nape, nape + Vector3(-s * 1, 1, 24), 5.6, &"freshoak")                         # the skull, its snout turned up
	rod(nape + Vector3(-s * 1, 1, 24), nape + Vector3(-s * 1, 8, 29), 3.4, &"freshoak")
	rod(nape + Vector3(0, -9, 4), nape + Vector3(-s * 1, -13, 23), 2.6, &"freshoak")    # the jaw let down, its tongue
	rod(nape + Vector3(0, -6, 6), nape + Vector3(-s * 1, -8, 25), 1.4, &"rpaint")
	for o: int in [-4, 4]:
		rod(nape + Vector3(o, 4, 2), nape + Vector3(o * 2, 17, -8), 1.8, &"freshoak")      # ears laid back
		box(int(nape.x) + o * 5 / 4 - 1, int(nape.y) + 2, int(nape.z) + 11, int(nape.x) + o * 5 / 4 + 1, int(nape.y) + 4, int(nape.z) + 14, &"rpaint")
	for k in 6:                                                         # a mane in steps down the neck
		var p := e.lerp(nape, float(k) / 5.0)
		mass(int(p.x) + s * 7 - 1, int(p.y) - 1, int(p.z) - 9, int(p.x) + s * 7 + 1, int(p.y) + 3, int(p.z) + 1, &"rpaint", 0)


## A hurdle of whole trunks, let down between the cribs from the bridge.
func _shut_fjordfolk() -> void:
	for x in range(cx - WAY + 4, cx + WAY, 8):
		trunk(x, 60, 0, WAY_H - 2, 3, x, 5)
	for y: int in [14, 34, 52]:
		mass(cx - WAY, y, 64, cx + WAY - 1, y + 4, 66, &"doak", y)
	door = [cx, 1, 66, WAY * 2 - 6, 60]
	shuts = {"how": "lift", "by": WAY_H}


func _breach_fjordfolk() -> void:
	_wall_fjordfolk()
	breach(36, &"dirt", 12)
	for k in 5:                                                       # trunks thrown down beside the way
		rod(Vector3(cx + 34 + k * 5, 6 + k, 30), Vector3(cx + 20 + k * 8, 3 + k * 2, 88 + k * 2), 3.4, &"logwall")
