class_name WallGrain
extends RefCounted
## What a building's wood and lime look like from two metres off. The builders take a shade a voxel by chance (VoxelPalette.pick):
## the plank walls and the washed panels of a town were speckled noise. Here the grown building is gone over once: every board, post
## and beam has one tone over a length of it, along its own grain, and lime and clay lie in broad soft clouds.
## Only shades change, each for another of its own group: no voxel comes or goes, so rooms, doors and collision stay as they were.
## Asked for by a part's style (`grain`, places from RegionSwitch.QUARTERED on). Pure.

const LIME: Array[StringName] = [&"whitewash", &"rosewash", &"bluewash", &"ochre", &"daub", &"plaster", &"dplaster", &"limewash", &"clay"]      # theme-lint: ok (palette groups' names)
const LYING: Array[StringName] = [&"logwall"]      # walls of logs: theirs lie   # theme-lint: ok (a palette group's name)
const NOT_BOARDS: Array[StringName] = [&"shingle", &"leather", &"bark", &"trunk"]      # roofs have their own courses   # theme-lint: ok (palette groups' names)
const BOARD := 4                   # voxels, the breadth of a board
const LONG := 34                   # voxels, about the length of one
const NEAR := 3                    # voxels: a run of wood is long when it goes on so far to both sides, or twice so far to one
const SOFT := 11.0                 # voxels, the breadth of a cloud on a washed wall


## Goes over `vol`, whose groups `pal` names. Returns how many voxels have another shade.
static func work(vol: VoxelVolume, pal: VoxelPalette) -> int:
	var what := PackedInt32Array()          # palette id -> 0 left alone, else 1 + its group's number
	what.resize(256)
	var shades: Array[PackedInt32Array] = []
	var lime: Array[bool] = []
	var lying: Array[bool] = []
	for g: StringName in pal.groups:
		var ids: Array = pal.groups[g]
		var is_lime := LIME.has(g)
		if ids.size() < 2 or NOT_BOARDS.has(g) or not (is_lime or pal.surface_of(int(ids[0])) == VoxelPalette.Surface.WOOD):
			continue
		var by_light: Array = ids.duplicate()
		by_light.sort_custom(func(a: int, b: int) -> bool: return pal.color_of(a).get_luminance() < pal.color_of(b).get_luminance())
		shades.append(PackedInt32Array(by_light))
		lime.append(is_lime)
		lying.append(LYING.has(g))
		for id: int in ids:
			if id > 0 and id < 256:
				what[id] = shades.size()
	if shades.is_empty():
		return 0
	var s := vol.get_size()
	var dx := 1
	var dz := s.x
	var dy := s.x * s.z
	var out := vol.get_data()
	var pad := dy * NEAR * 2                # air over and under it: a look up or down never leaves the bytes
	var data := PackedByteArray()
	data.resize(pad)
	data.append_array(out)
	data.resize(data.size() + pad)
	var x1 := dx * NEAR
	var y1 := dy * NEAR
	var z1 := dz * NEAR
	var changed := 0
	var said := {}                          # tones worked out already: a cloud's by two voxels, a board's by its length
	for y in range(1, s.y - 1):
		for z in range(1, s.z - 1):
			var i := pad + y * dy + z * dz
			if data.slice(i, i + s.x).count(0) == s.x:      # nothing but air in this row, as in most
				continue
			for x in range(1, s.x - 1):
				i += dx
				var k := what[data[i]]
				if k == 0:
					continue
				var ex := data[i - dx] == 0 or data[i + dx] == 0
				var ez := data[i - dz] == 0 or data[i + dz] == 0
				if not ex and not ez and data[i - dy] != 0 and data[i + dy] != 0:
					continue                                # nobody sees it
				var of := shades[k - 1]
				var n := of.size()
				var tone := 0.0
				if lime[k - 1]:
					var ul := (x if ez else z) / 2
					var key := ((k << 10 | y / 2) << 12 | ul) << 1
					var had: Variant = said.get(key)
					if typeof(had) != TYPE_NIL:
						tone = had
					else:
						tone = _cloud(k, float(ul * 2) + 0.5, float(y / 2 * 2) + 0.5)
						said[key] = tone
				else:
					var up := what[data[i + y1]] == k
					var down := what[data[i - y1]] == k
					var tall := up and down or up and what[data[i + y1 * 2]] == k or down and what[data[i - y1 * 2]] == k
					up = what[data[i + x1]] == k
					down = what[data[i - x1]] == k
					var wide := up and down or up and what[data[i + x1 * 2]] == k or down and what[data[i - x1 * 2]] == k
					up = what[data[i + z1]] == k
					down = what[data[i - z1]] == k
					var deep := up and down or up and what[data[i + z1 * 2]] == k or down and what[data[i - z1 * 2]] == k
					var along := 0
					var board := 0
					if tall and (wide or deep):                          # a wall of boards: they stand, logs lie
						var u2 := x if ez and wide or not deep else z
						along = u2 if lying[k - 1] else y
						board = y / BOARD if lying[k - 1] else u2 / BOARD
					elif wide and deep:                                  # a floor, a table
						along = x
						board = 500 + z / BOARD
					elif tall:
						along = y
						board = 1000 + (x / 5) * 37 + z / 5
					elif wide:
						along = x
						board = 2000 + (y / 5) * 37 + z / 5
					elif deep:
						along = z
						board = 3000 + (y / 5) * 37 + x / 5
					else:                                                # a peg, a bracket: all of one tone
						board = 4000 + (y / 6) * 37 + (x / 6) * 11 + z / 6
					var key2 := ((k << 10 | along / 4) << 20 | board) << 1 | 1      # a board begins at a whole fourth voxel
					var had2: Variant = said.get(key2)
					if typeof(had2) != TYPE_NIL:
						tone = had2
					else:
						var off := int(VoxelVolume.hash3(board, k, 5) * LONG)
						tone = minf(VoxelVolume.hash3(board, (along / 4 * 4 + off) / LONG, k + 11), 0.999)
						said[key2] = tone
				var id2 := of[int(tone * float(n))]
				if id2 != data[i]:
					out[i - pad] = id2
					changed += 1
	if changed > 0:
		vol.set_data(out)
	return changed


## The soft light and dark of a washed wall, 0 to 1.
static func _cloud(k: int, u: float, v: float) -> float:
	var tone := VoxelVolume.value_noise(u / SOFT + 31.0 * float(k), v / SOFT, 71) * 0.72 + VoxelVolume.value_noise(u / (SOFT * 0.36), v / (SOFT * 0.36) + 9.0, 73) * 0.28
	return clampf((tone - 0.24) / 0.52, 0.0, 0.999)      # noise keeps to its middle: over all its shades
