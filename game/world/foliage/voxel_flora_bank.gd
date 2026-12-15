extends RefCounted
## Voxel flora variants for the overworld, each meshed once and instanced (docs/VOXEL_WORLD_OVERHAUL_SPEC.md 3).
## Trees are grown with the `Flora` kit (the hamlet's trees) and meshed at 1/8 m with the greedy mesher, which
## turns a 40k-triangle oak into a few thousand triangles that still read as the same tree. Undergrowth and
## ground cover keep the full 1/16 m grid. Cover is always clumps: a patch is several connected tufts of 12+
## voxels, never single columns (the ground_confetti gate).

const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const S := 1.0 / 16.0

## name -> {kind, down, canonical, size, seed}
const SPECS := {
	"oak_a": {kind = "oak", down = 2, canon = true, seed = 5},
	"oak_b": {kind = "oak", down = 2, canon = true, seed = 23},
	"birch_a": {kind = "birch", down = 2, canon = true, seed = 9},
	"pine_a": {kind = "pine", down = 2, canon = true, seed = 3},
	"pine_b": {kind = "pine", down = 2, canon = true, seed = 17},
	"thicket": {kind = "thicket", down = 1, canon = false, seed = 31},
	"rocks": {kind = "rocks", down = 1, canon = false, seed = 37},
	"deadfall": {kind = "deadfall", down = 1, canon = false, seed = 41},
	"grass": {kind = "grass", down = 1, canon = false, seed = 51},
	"flowers": {kind = "flowers", down = 1, canon = false, seed = 53},
	"ferns": {kind = "ferns", down = 1, canon = false, seed = 54},
	"reeds": {kind = "reeds", down = 1, canon = false, seed = 55},
	"wheat": {kind = "wheat", down = 1, canon = false, seed = 56},
	"crop": {kind = "crop", down = 1, canon = false, seed = 57},
}
const TREES: Array[String] = ["oak_a", "oak_b", "birch_a", "pine_a", "pine_b"]
const FAR_SUFFIX := "@far"      # trees also get a 1/4 m mesh for regions far from every camera

var arrays := {}        # name -> mesh arrays
var voxels := {}        # name -> PackedInt32Array [dx, dy, dz, id, ...] from the pivot, for 1/16 m variants (gate dumps)
var meshes := {}        # name -> ArrayMesh
var pal: VoxelPalette
var build_ms := 0


func build(mat: Material) -> void:
	var t0 := Time.get_ticks_msec()
	pal = VoxelPalette.new()
	var names: Array = SPECS.keys()
	for tn in TREES:
		names.append(tn + FAR_SUFFIX)
	var out: Array = []
	out.resize(names.size())
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		out[i] = _build_variant(String(names[i])),
		names.size(), -1, true, "voxel flora bank")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for i in names.size():
		var res: Array = out[i]
		arrays[names[i]] = res[0]
		meshes[names[i]] = Kit.to_mesh(res[0], mat)
		if res.size() > 1:
			voxels[names[i]] = res[1]
	build_ms = Time.get_ticks_msec() - t0


func ids(group: StringName) -> Array:
	return pal.groups[group]


func _build_variant(vname: String) -> Array:
	var far := vname.ends_with(FAR_SUFFIX)
	var spec: Dictionary = SPECS[vname.trim_suffix(FAR_SUFFIX)]
	var kind := String(spec.kind)
	var sd := int(spec.seed)
	var vol := VoxelVolume.new()
	var size := Vector3i(128, 176, 128)
	var c := 64
	if int(spec.down) == 1:
		size = Vector3i(48, 40, 48)
		c = 24
	vol.create(size)
	pal.apply_to(vol)
	var fl := Flora.new(vol, pal)
	fl.v2 = true
	var gy := 2
	match kind:
		"oak": fl.oak(c, gy, c, sd)
		"birch": fl.birch(c, gy, c, sd)
		"pine": fl.pine(c, gy, c, sd)
		"dead": fl.dead(c, gy, c, sd)
		"thicket":
			fl.bush(c - 4, gy, c - 2, sd, 1.15)
			fl.bush(c + 7, gy, c + 5, sd + 1, 0.8)
			fl.fern(c - 9, gy, c + 8, sd + 2)
			fl.fern(c + 4, gy, c - 10, sd + 3)
		"rocks":
			fl.boulder(c - 3, gy, c, sd, 1.3, true)
			fl.boulder(c + 8, gy, c + 4, sd + 1, 0.7, true)
			fl.boulder(c + 3, gy, c - 8, sd + 2, 0.5, false)
		"deadfall":
			fl.fallen_log(c - 6, gy, c, sd)
			fl.stump(c + 9, gy, c + 7, sd + 1)
			fl.mushrooms(c + 6, gy, c + 10, sd + 2)
			fl.fern(c - 8, gy, c + 9, sd + 3)
		"grass": _tufts(vol, sd, 8, 2, 6, &"tuft", &"")
		"grass_tall": _tufts(vol, sd, 6, 3, 8, &"tuft", &"")
		"flowers": _tufts(vol, sd, 6, 2, 6, &"tuft", &"flower")
		"ferns": _tufts(vol, sd, 5, 4, 5, &"fern", &"")
		"reeds": _tufts(vol, sd, 5, 3, 12, &"reed", &"")
		"wheat": _tufts(vol, sd, 9, 3, 13, &"wheat", &"")
		"crop": _tufts(vol, sd, 6, 2, 5, &"crop", &"")
	if int(spec.down) == 1:
		_drop_specks(vol, size, gy + 1)
	var arr: Array = Kit.greedy(vol.get_data(), size, pal._entries, 4 if far else int(spec.down), Vector3(float(c) + 0.5, float(gy + 1), float(c) + 0.5), bool(spec.canon))
	if int(spec.down) != 1:
		return [arr]
	var list := PackedInt32Array()
	var data := vol.get_data()
	for y in range(gy + 1, size.y):
		for z in size.z:
			var row := size.x * (z + size.z * y)
			for x in size.x:
				var id := data[row + x]
				if id != 0:
					list.append(x - c)
					list.append(y - (gy + 1))
					list.append(z - c)
					list.append(id)
	return [arr, list]


## A 2 m patch (32 x 32 voxels centred in the 48 volume) of `count` tufts. Each tuft is a solid mound of columns
## (radius r, up to `tall` voxels), so it is one connected component well over 12 voxels. Flower heads are 2 x 2
## caps on the tallest columns, attached to the tuft.
func _tufts(vol: VoxelVolume, sd: int, count: int, r: int, tall: int, group: StringName, cap: StringName) -> void:
	var blade: Array = ids(group)
	var caps: Array = ids(cap) if cap != &"" else []
	for t in count:
		var cx := 10 + int(Flora.rnd(sd, t * 3 + 1) * 28.0)
		var cz := 10 + int(Flora.rnd(sd, t * 3 + 2) * 28.0)
		var rr := r - (t % 2)
		var shade: int = blade[t % blade.size()]
		for dz in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				if d > float(rr) + 0.3:
					continue
				# Blades: uneven heights (not a mound), a low skirt at the rim.
				var fall := 1.0 - 0.55 * d / (float(rr) + 1.0)
				var jit := VoxelVolume.hash3(cx + dx, sd + t, cz + dz)
				var h := 1 + int(float(tall - 1) * fall * jit * jit)
				if d < 0.5:
					h = maxi(h, tall - 1)
				vol.fill_column(cx + dx, cz + dz, 3, 2 + h, shade)
		if not caps.is_empty() and (t % 2) == 0:
			var top := vol.get_column_top(cx, cz)
			var cid: int = caps[(sd + t) % caps.size()]
			vol.fill_box(Vector3i(cx, top + 1, cz), Vector3i(cx, top + 2, cz), cid)


## Removes every 26-connected piece of 4 voxels or fewer (loose frond tips, lone berries): the ground layer carries
## no specks (the ground_confetti gate counts pieces of 1 to 4 voxels).
func _drop_specks(vol: VoxelVolume, size: Vector3i, y_from: int) -> void:
	var data := vol.get_data()
	var cells := {}
	for y in range(y_from, size.y):
		for z in size.z:
			var row := size.x * (z + size.z * y)
			for x in size.x:
				if data[row + x] != 0:
					cells[Vector3i(x, y, z)] = false
	for start: Vector3i in cells:
		if cells[start]:
			continue
		var comp: Array[Vector3i] = [start]
		cells[start] = true
		var head := 0
		while head < comp.size():
			var c := comp[head]
			head += 1
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var nb := c + Vector3i(dx, dy, dz)
						if cells.has(nb) and not cells[nb]:
							cells[nb] = true
							comp.append(nb)
		if comp.size() <= 4:
			for c2 in comp:
				vol.set_voxel(c2.x, c2.y, c2.z, 0)
