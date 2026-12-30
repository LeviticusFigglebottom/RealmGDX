extends RefCounted
## Voxel flora variants for the overworld, each meshed once and instanced (docs/VOXEL_WORLD_OVERHAUL_SPEC.md 3).
## Trees are grown with the `Flora` kit (the hamlet's trees) and meshed at 1/8 m with the greedy mesher, which
## turns a 40k-triangle oak into a few thousand triangles that still read as the same tree. Undergrowth and
## ground cover keep the full 1/16 m grid. Cover is always clumps: a patch is several connected tufts of 12+
## voxels, never single columns (the ground_confetti gate).

const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const Fine := preload("res://world/nature/fine_flora.gd")
const S := 1.0 / 16.0
const RegionFloraT := preload("res://world/region/region_flora.gd")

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
	# Grass: five forms, from a low sward to a tall bunch, and two with a few flower heads. A patch is a clump of
	# connected tufts; VoxelOverworld tints each patch to the ground it stands on.
	"grass_a": {kind = "grass_a", down = 1, canon = false, seed = 51},
	"grass_b": {kind = "grass_b", down = 1, canon = false, seed = 61},
	"grass_c": {kind = "grass_c", down = 1, canon = false, seed = 67},
	"grass_d": {kind = "grass_d", down = 1, canon = false, seed = 71},
	"grass_e": {kind = "grass_e", down = 1, canon = false, seed = 73},
	"flowers_a": {kind = "flowers_a", down = 1, canon = false, seed = 53},
	"flowers_b": {kind = "flowers_b", down = 1, canon = false, seed = 79},
	"ferns": {kind = "ferns", down = 1, canon = false, seed = 54},
	"reeds": {kind = "reeds", down = 1, canon = false, seed = 55},
	"wheat": {kind = "wheat", down = 1, canon = false, seed = 56},
	"crop": {kind = "crop", down = 1, canon = false, seed = 57},
}
const TREES: Array[String] = ["oak_a", "oak_b", "birch_a", "pine_a", "pine_b"]
const GRASS: Array[String] = ["grass_a", "grass_b", "grass_c", "grass_d", "grass_e", "flowers_a", "flowers_b"]
const FAR_SUFFIX := "@far"      # trees also get a 1/4 m mesh for regions far from every camera
## Trees are instanced at the valley hero's stretch (the rig is 1.36 tall there), so the Flora kit's head
## clearance (30 voxels) is a real 2.55 m and the hero walks under every bough.
const TREE_SCALE := 1.36
const SOLID: Array[String] = ["oak_a", "oak_b", "birch_a", "pine_a", "pine_b", "thicket", "rocks", "deadfall"]
## Shrubs a bolt, an arrow or a thrown weapon flies through. Fine ones have no box at all (Fine.solids); a young oak's and the voxel
## ones' hang, as every crown does, on bodies of their own, which bear the meta SHOTS_PASS; whoever casts for a shot goes on past.
const SHOTS_FLY_THROUGH: Array[String] = ["hazel", "hawthorn", "holly", "briar", "oak_young", "thicket", "juniper_low", "gorse", "maquis", "bay_shrub", "creosote_bush", "thornbush", "witch_bramble", "willow_bare"]  # theme-lint: ok (a plant's name in biome_flora.json)
const SHOTS_PASS := &"shots_pass"

## Belorgard's shared variants as fine shaped meshes (world/nature/fine_flora.gd): form, palette groups, numbers.
const FINE_SPECS := {
	"oak_a": {"form": "oak", "tree": true, "seed": 5, "groups": {"bark": "bark", "leaf": "oakleaf"}, "p": {"habit": "oak", "dens": 10.0, "leaf_m": 0.36, "height": 122, "stout": 0.044}},  # theme-lint: ok (a tree's crown)
	"oak_b": {"form": "oak", "tree": true, "seed": 23, "groups": {"bark": "bark", "leaf": "oakleaf"}, "p": {"habit": "oak", "dens": 10.0, "leaf_m": 0.36, "height": 134, "stout": 0.040, "spread": 0.88}},  # theme-lint: ok (a tree's crown)
	"birch_a": {"form": "birch", "tree": true, "seed": 9, "groups": {"bark": "birch", "mark": "bark", "leaf": "birchleaf"}, "p": {"height": 92, "marks": 24}},
	"pine_a": {"form": "pine", "tree": true, "seed": 3, "groups": {"bark": "pinebark", "needle": "pine"}, "p": {"height": 122, "width": 21, "tiers": 10, "droop": 1.4}},
	"pine_b": {"form": "pine", "tree": true, "seed": 17, "groups": {"bark": "pinebark", "needle": "pine"}, "p": {"height": 98, "width": 24, "tiers": 8, "droop": 1.0}},
	"thicket": {"form": "thicket", "seed": 31, "groups": {"leaf": "bush", "twig": "bark", "flower": "flower"}, "p": {"mounds": 4, "r": 9, "flat": 0.85, "bloom": 0.05}},
	"rocks": {"form": "rocks", "seed": 37, "groups": {"stone": "stone", "cap": "moss", "fern": "fern"}, "p": {"stones": 4, "r": 10, "cap": 0.6, "ferns": 2}},
	"deadfall": {"form": "deadfall", "seed": 41, "groups": {"bark": "bark", "wood": "plank", "fern": "fern", "cap": "capbrown"}, "p": {"length": 2.7, "girth": 0.24}},
	"reeds": {"form": "clump", "seed": 55, "groups": {"blade": "reed", "head": "bark"}, "p": {"tufts": 6, "tall": 20, "heads": 2, "spike": 1}},
	"ferns": {"form": "ferns", "seed": 54, "groups": {"blade": "fern"}, "p": {"tufts": 3, "reach": 9}},
}


static func fine_spec(v: String) -> Dictionary:
	return FINE_SPECS.get(v, {})


var arrays := {}        # name -> mesh arrays
var voxels := {}        # name -> PackedInt32Array [dx, dy, dz, id, ...] from the pivot, for 1/16 m variants (gate dumps)
var meshes := {}        # name -> ArrayMesh
var boxes := {}         # SOLID name -> Array of [centre: Vector3, size: Vector3] (mesh space): what it collides with
var spans := {}         # what is no tree -> boxes over all that is drawn of it, fronds and all: for whoever asks how much room it takes
var pal: VoxelPalette
var build_ms := 0


func build(mat: Material) -> void:
	start()
	finish(mat)


## b-load: dispatches the variants to the worker pool and returns; finish() waits and makes the meshes on the
## calling (main) thread. VoxelOverworld starts the bank before the terrain so the two share the cores.
var _grp := -1
var _out: Array = []
var _names: Array = []
var _t0 := 0
var _held_set: GDScript = null


func start() -> void:
	if _grp >= 0:
		return
	_t0 = Time.get_ticks_msec()
	_held_set = _set_script()         # compiled here and held: its first asker was a worker, while the main thread may wait for him
	pal = VoxelPalette.new()
	var names: Array = SPECS.keys()
	for tn in TREES:
		names.append(tn + FAR_SUFFIX)
	var out: Array = []
	out.resize(names.size())
	_names = names
	_out = out
	_grp = WorkerThreadPool.add_group_task(func(i: int) -> void:
		out[i] = _build_variant(String(names[i])),
		names.size(), -1, true, "voxel flora bank")


## BiomeFloraSet, which preloads this script and so cannot be preloaded by it.
static func _set_script() -> GDScript:
	return load("res://world/foliage/biome_flora_set.gd") as GDScript


func finish(mat: Material) -> void:
	if _grp < 0:
		return
	LoadTrace.wait_group(_grp)
	_grp = -1
	for i in _names.size():
		var res: Array = _out[i]
		arrays[_names[i]] = res[0]
		if String(_names[i]) in SOLID:
			var tree := String(_names[i]) in TREES
			boxes[_names[i]] = (Fine.boxes(res[0]) if tree else Fine.solids(res[2], String(FINE_SPECS[_names[i]]["form"]))) if res.size() > 2 else boxes_of(res[0], 5)
			if not tree:
				spans[_names[i]] = boxes_of(res[0], 5)
			boxes[_names[i]] = for_shots(_names[i], boxes[_names[i]], res[3] if res.size() > 3 else null)
		meshes[_names[i]] = Kit.to_mesh(res[0], mat)
		if res.size() > 1:
			voxels[_names[i]] = res[1]
		if res.size() > 2:
			arrays[String(_names[i]) + "@near"] = res[2]
			meshes[String(_names[i]) + "@near"] = Kit.to_mesh(res[2], mat)
	_out = []
	_names = []
	build_ms = Time.get_ticks_msec() - _t0


func ids(group: StringName) -> Array:
	return pal.groups[group]


# ---- the region's biome flora (docs/cloud/l/FLORA.md): built on demand for the pages, never for Belorgard alone.

var region: RefCounted = null        # BiomeFloraSet, made by the first page that asks
var _choosers := {}                  # RegionDesign instance id -> RegionFlora
var _rmutex := Mutex.new()


## Starts growing the biome flora `design`'s biomes name (pool helpers; any thread). RegionPager.start calls it.
func start_region(design: RegionDesign, mat: Material, glow_mat: Material = null) -> void:
	if OS.get_environment("REALM_BIOME_FLORA") == "0":
		return
	var ch: RegionFloraT = _chooser(design)
	(region as Object).call(&"start", ch.names, mat, 4, glow_mat)


## The page scatter's chooser for `design`, its variants built (waits for them; helps build them). Any thread.
func region_flora(design: RegionDesign) -> RegionFloraT:
	var ch: RegionFloraT = _chooser(design)
	(region as Object).call(&"start", ch.names, null, 0)
	(region as Object).call(&"ensure")
	return ch


## The same chooser without waiting for its meshes: Belorgard's scatter names kinds first and waits once (ensure_region).
func home_flora(design: RegionDesign) -> RegionFloraT:
	return _chooser(design)


## Belorgard's chooser where no country stands round it: its own kinds alone, started here.
func lone_home_flora(seed_v: int, flora_k: float, mat: Material, glow_mat: Material, home_land := "") -> RegionFloraT:
	_rmutex.lock()
	if not is_instance_valid(region):
		region = _set_script().new()
	_rmutex.unlock()
	var ch: RegionFloraT = RegionFloraT.new(null, region.get(&"data"), seed_v, home_land)
	ch.flora_k = flora_k
	(region as Object).call(&"start", ch.names, mat, 4, glow_mat)
	return ch


func ensure_region() -> void:
	(region as Object).call(&"ensure")


func _chooser(design: RegionDesign) -> RegionFloraT:
	_rmutex.lock()
	if not is_instance_valid(region):
		region = _set_script().new()
	var key := design.get_instance_id()
	if not _choosers.has(key):
		_choosers[key] = RegionFloraT.new(design, region.get(&"data"), 0, design.home_land)
	var ch: RegionFloraT = _choosers[key]
	_rmutex.unlock()
	return ch


func is_tree(v: String) -> bool:
	return v in TREES or (is_instance_valid(region) and bool(region.call(&"is_tree", v)))


## The species whose far mesh draws `v` beyond the near range on the pages: the data's `far_as` lets look-alikes
## share one far MultiMesh a quad (fewer draw calls), else `v` itself.
func far_key(v: String) -> String:
	if not is_instance_valid(region):
		return v
	var fa: Variant = ((region.get(&"data") as Dictionary).get("far_as", {}) as Dictionary).get(v, v)
	var k := String((fa as Array)[0]) if fa is Array else String(fa)
	return k if meshes.has(k + FAR_SUFFIX) or (region.get(&"meshes") as Dictionary).has(k + FAR_SUFFIX) else v


## How much larger or smaller than its own mesh the look-alike draws `v` (data `far_as`; the voxel meshes: as it is).
func far_scale(v: String) -> float:
	if not is_instance_valid(region) or not Fine.on() or far_key(v) == v:
		return 1.0
	var fa: Variant = ((region.get(&"data") as Dictionary).get("far_as", {}) as Dictionary).get(v, v)
	return float((fa as Array)[1]) if fa is Array else 1.0


## A kind's autumn (data `turns`): its colour, linear, and in .a when it comes; .a < 0 for one that keeps its leaves.
func autumn_of(v: String) -> Color:
	var e: Variant = ((_flora_data() as Dictionary).get("turns", {}) as Dictionary).get(v)
	if not (e is Array):
		return Color(0, 0, 0, -1)
	var c := Color(String((e as Array)[0])).srgb_to_linear()
	return Color(c.r, c.g, c.b, float((e as Array)[1]))


var _own_data := {}


## The flora data: the country's set's, or read once where there is no country.
func _flora_data() -> Dictionary:
	if region != null:
		return region.get(&"data")
	if _own_data.is_empty():
		var raw: Variant = ThemeData.load_json("lands/biome_flora.json")
		_own_data = raw if raw is Dictionary else {"turns": {}}
	return _own_data


## Whose near mesh throws the shade of `v`, and at what size: its look-alike's (data `far_as`, `shade_as`), so twenty
## species near a player are a handful of draws in each of the sun's cascades. [] for soft growth nobody can bump into.
func shade_of(v: String) -> Array:
	if not is_tree(v) and spans_for(v).is_empty():
		return []
	if region != null:
		var d: Dictionary = region.get(&"data")
		var to := [v, 1.0]
		for table: String in ["far_as", "shade_as"]:           # a young ash is a small ash, an ash throws a maple's shade
			var e: Variant = (d.get(table, {}) as Dictionary).get(to[0])
			if e is Array and mesh_of(String((e as Array)[0])) != null:
				to = [String(e[0]), float(to[1]) * float(e[1])]
		return to
	return [v, 1.0]


## Whose far mesh draws the far trees of `v` (a far_key), at what size, and how its colour differs from that mesh's own:
## [kind, size, tint] (data `far_shape`; a far tree is an outline and a colour, so a dozen outlines serve the country).
func far_shape_of(v: String) -> Array:
	if region != null and Fine.on():
		var e: Variant = ((region.get(&"data") as Dictionary).get("far_shape", {}) as Dictionary).get(v)
		if e is Array and far_mesh_of(String((e as Array)[0])) != null:
			var a := leaf_mean(v)
			var b := leaf_mean(String(e[0]))
			return [String(e[0]), float(e[1]), Color(clampf(a.r / maxf(b.r, 0.004), 0.05, 12.0), clampf(a.g / maxf(b.g, 0.004), 0.05, 12.0), clampf(a.b / maxf(b.b, 0.004), 0.05, 12.0), 1.0)]
	return [v, 1.0, Color.WHITE]


## The mean colour of a kind's leaves (linear), from its far mesh.
func leaf_mean(v: String) -> Color:
	if _leaf_means.has(v):
		return _leaf_means[v]
	var arr := arrays_of(v + FAR_SUFFIX)
	var sum := Color(0, 0, 0, 0)
	var n := 0
	if not arr.is_empty():
		var cc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var uu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		for i in cc.size():
			if uu[i].y < 1.5 or v.begins_with("giant_cap"):
				sum += cc[i]
				n += 1
	var out := Color(sum.r / maxf(n, 1.0), sum.g / maxf(n, 1.0), sum.b / maxf(n, 1.0), 1.0)
	_leaf_means[v] = out
	return out


var _leaf_means := {}


## Whose middle mesh stands for `v` past the near range, and at what size (data `mid_as`).
func mid_of(v: String) -> Array:
	if region != null:
		var e: Variant = ((region.get(&"data") as Dictionary).get("mid_as", {}) as Dictionary).get(v)
		if e is Array and mesh_of(String((e as Array)[0])) != null:
			return e
	return [v, 1.0]


func mesh_of(v: String) -> Mesh:
	return meshes[v] if meshes.has(v) else ((region.get(&"meshes") as Dictionary).get(v) as Mesh if is_instance_valid(region) else null)


## The mesh a shadow set draws: the near mesh of a fine plant, else the variant without its glow surface.
func shadow_mesh_of(v: String) -> Mesh:
	if meshes.has(v + "@near"):
		return meshes[v + "@near"]
	if region != null and (region.get(&"meshes") as Dictionary).has(v + "@near"):
		return (region.get(&"meshes") as Dictionary)[v + "@near"]
	if region != null and (region.get(&"meshes") as Dictionary).has(v + "@shadow"):
		return (region.get(&"meshes") as Dictionary)[v + "@shadow"]
	return mesh_of(v)


## The glowing voxels' arrays of a biome flora variant ([] for none): merged undergrowth adds them to its glow bucket.
func glow_arrays_of(v: String) -> Array:
	if not is_instance_valid(region):
		return []
	return (region.get(&"arrays") as Dictionary).get(v + "@glow", []) as Array


func far_mesh_of(v: String) -> Mesh:
	return mesh_of(v + FAR_SUFFIX)


func arrays_of(v: String) -> Array:
	return arrays[v] if arrays.has(v) else (region.get(&"arrays") as Dictionary).get(v, []) as Array


func boxes_for(v: String) -> Array:
	if boxes.has(v):
		return boxes[v]
	return (region.get(&"boxes") as Dictionary).get(v, []) as Array if is_instance_valid(region) else []


## How much room a plant takes, as boxes: a tree's own, of all else the ones over everything drawn of it.
func spans_for(v: String) -> Array:
	if is_tree(v):
		return boxes_for(v)
	return spans[v] if spans.has(v) else ((region.get(&"spans") as Dictionary).get(v, []) as Array if is_instance_valid(region) else [])


## [arrays] of a shared variant as a fine mesh; a tree's near mesh rides along under its own name (finish()).
func _fine_variant(v: String, far: bool) -> Array:
	var fs: RefCounted = _set_script().new()
	var lv: Array = fs.call(&"fine_levels", v)
	if far:
		return [lv[2]["arrays"]]
	return [lv[1]["arrays"], PackedInt32Array(), lv[0]["arrays"], lv[1].get("stout", []) if is_tree(v) else null]


func _build_variant(vname: String) -> Array:
	var far := vname.ends_with(FAR_SUFFIX)
	if Fine.on() and FINE_SPECS.has(vname.trim_suffix(FAR_SUFFIX)):
		return _fine_variant(vname.trim_suffix(FAR_SUFFIX), far)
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
		"grass_a":      # a low sward: many small tufts close together
			_tufts(vol, sd, 11, 2, 3, &"tuft", &"", 26)
		"grass_b":      # a mixed clump with one taller bunch
			_tufts(vol, sd, 6, 2, 5, &"tuft", &"", 20)
			_tufts(vol, sd + 1, 1, 3, 8, &"tuft", &"", 8)
		"grass_c":      # tall bunches leaning together, a skirt of short blades
			_tufts(vol, sd, 3, 3, 9, &"tuft", &"", 12)
			_tufts(vol, sd + 1, 4, 2, 3, &"tuft", &"", 22)
		"grass_d":      # thin: three small tufts to one side
			_tufts(vol, sd, 3, 2, 4, &"tuft", &"", 14, -5, 4)
		"grass_e":      # one broad tussock and its seedlings
			_tufts(vol, sd, 1, 4, 6, &"tuft", &"", 4)
			_tufts(vol, sd + 1, 3, 1, 3, &"tuft", &"", 24)
		"flowers_a":    # grass with two or three flower heads
			_tufts(vol, sd, 6, 2, 5, &"tuft", &"flower", 20, 0, 0, 3)
		"flowers_b":    # a little drift of one flower
			_tufts(vol, sd, 4, 2, 4, &"tuft", &"", 22)
			_tufts(vol, sd + 2, 3, 1, 4, &"tuft", &"flower", 9, 3, -2, 1)
		"ferns": _tufts(vol, sd, 5, 4, 5, &"fern", &"")
		"reeds": _tufts(vol, sd, 5, 3, 12, &"reed", &"")
		"wheat": _tufts(vol, sd, 9, 3, 13, &"wheat", &"")
		"crop": _tufts(vol, sd, 6, 2, 5, &"crop", &"")
	if int(spec.down) == 1:
		_drop_specks(vol, size, gy + 1)
	else:
		# No leaf below the head clearance (drooping tiers and blob undersides reach under it).
		var leaves := {}
		for g: StringName in [&"pine", &"oakleaf", &"birchleaf"]:
			for id0: int in ids(g):
				leaves[id0] = true
		var d0 := vol.get_data()
		for y0 in range(0, gy + 1 + int(Flora.CLEAR)):
			for z0 in size.z:
				var row0 := size.x * (z0 + size.z * y0)
				for x0 in size.x:
					if leaves.has(d0[row0 + x0]):
						vol.set_voxel(x0, y0, z0, 0)
	var arr: Array = Kit.greedy(vol.get_data(), size, pal._entries, 4 if far else int(spec.down), Vector3(float(c) + 0.5, float(gy + 1), float(c) + 0.5), bool(spec.canon))
	if int(spec.down) != 1:
		return [arr]
	_strip_bottoms(arr)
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


## Whether a box of boxes_for() lets a shot through.
static func lets_through(bx: Array) -> bool:
	return bx.size() > 2 and bx[2] is bool and bool(bx[2])


## Whether a box stands for shots alone, inside the ones a body meets.
static func only_shots(bx: Array) -> bool:
	return bx.size() > 2 and bx[2] is bool and not bool(bx[2])


## Whether a box stands for something round (a bole, a thick bough): it is made with eight sides.
static func is_round(bx: Array) -> bool:
	return bx.size() > 4 and bool(bx[4])


## The corners a stem's shape is given by, as parts of its box; none for a box and for a bough, which is a prism of eight sides.
static func corners_of(bx: Array) -> PackedVector3Array:
	return bx[5] if bx.size() > 5 else PackedVector3Array()


## The collision shape of a box of boxes_for(), `size` as it stands in the world. A round one has the corners `corners`, or eight sides,
## that lie on the bole as it is drawn: a square one stopped shots and shoulders a hand's breadth beside the bark. One shape either way.
## More corners than MOST_CORNERS are no hull but the drawn sides, three to each (Fine.sides).
const MOST_CORNERS := 64

static func shape_of(size: Vector3, eight: bool, corners := PackedVector3Array()) -> Shape3D:
	if not eight:
		var bs := BoxShape3D.new()
		bs.size = size
		return bs
	var pts := PackedVector3Array()
	for q: Vector3 in corners:
		pts.append(q * size)
	if corners.size() > MOST_CORNERS:
		var sides := ConcavePolygonShape3D.new()
		sides.set_faces(pts)
		sides.set_meta(&"size", size)
		return sides
	for k in (8 if corners.is_empty() else 0):
		var a := TAU * (float(k) + 0.5) / 8.0
		for y: float in [-0.5, 0.5]:
			pts.append(Vector3(cos(a) * size.x * 0.5, y * size.y, sin(a) * size.z * 0.5))
	var cs := ConvexPolygonShape3D.new()
	cs.points = pts
	cs.set_meta(&"size", size)
	return cs


## How large a plant's collision shape is, box or prism; ZERO for any other.
static func size_of(shape: Shape3D) -> Vector3:
	if shape is BoxShape3D:
		return (shape as BoxShape3D).size
	return shape.get_meta(&"size", Vector3.ZERO)


## How a box of boxes_for() lies in its plant: upright, but for a bough's.
static func lie_of(bx: Array) -> Basis:
	return bx[3] if bx.size() > 3 else Basis.IDENTITY


## The boxes `bl` of a plant (`stout`: a tree's thick wood, FineMesh), each with a third entry where shots are told apart: true, a shot flies through; false, wood added for
## shots alone.
static func for_shots(v: String, bl: Array, stout: Variant = null) -> Array:
	var tree := not v in SHOTS_FLY_THROUGH and stout is Array
	if not v in SHOTS_FLY_THROUGH and not tree:
		return bl
	var out: Array = []
	for bx: Array in bl:
		# A tree's crown is leaves to a shot; its post stops one as it stops a walker.
		var crown := (bx[0] as Vector3).y - (bx[1] as Vector3).y * 0.5 > Fine.CLEAR_M
		var open := crown or not tree
		out.append([bx[0], bx[1], true] + bx.slice(3) if open else bx)
	if tree:
		out.append_array(Fine.stout_boxes(stout as Array))
	return out


## Collision boxes of a mesh: its triangles are binned into quarter-metre slices, each slice's footprint is one
## rectangle, and runs of like slices (trunk or crown) become one box, at most `run` slices tall. The boxes cover
## the whole drawn mesh, so a camera kept out of them is never inside it.
static func boxes_of(arr: Array, run: int) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	const H := 0.25
	var lo := {}
	var hi := {}
	for t in range(0, ix.size(), 3):
		var a := v[ix[t]]
		var b := v[ix[t + 1]]
		var c := v[ix[t + 2]]
		var mn := Vector3(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), minf(a.z, minf(b.z, c.z)))
		var mx := Vector3(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), maxf(a.z, maxf(b.z, c.z)))
		var k0 := int(floor(mn.y / H + 0.001))
		var k1 := maxi(int(ceil(mx.y / H - 0.001)) - 1, k0)
		for k in range(k0, k1 + 1):
			if not lo.has(k):
				lo[k] = Vector2(mn.x, mn.z)
				hi[k] = Vector2(mx.x, mx.z)
			else:
				lo[k] = Vector2(minf((lo[k] as Vector2).x, mn.x), minf((lo[k] as Vector2).y, mn.z))
				hi[k] = Vector2(maxf((hi[k] as Vector2).x, mx.x), maxf((hi[k] as Vector2).y, mx.z))
	var keys: Array = lo.keys()
	keys.sort()
	var out: Array = []
	var i := 0
	while i < keys.size():
		var k: int = keys[i]
		var l: Vector2 = lo[k]
		var h: Vector2 = hi[k]
		var wide := maxf(h.x - l.x, h.y - l.y) > 1.5
		var j := i + 1
		while j < keys.size() and int(keys[j]) == int(keys[j - 1]) + 1 and j - i < (run if wide else 64):
			var l2: Vector2 = lo[keys[j]]
			var h2: Vector2 = hi[keys[j]]
			if (maxf(h2.x - l2.x, h2.y - l2.y) > 1.5) != wide:
				break
			l = Vector2(minf(l.x, l2.x), minf(l.y, l2.y))
			h = Vector2(maxf(h.x, h2.x), maxf(h.y, h2.y))
			j += 1
		var y0 := float(k) * H
		var y1 := float(int(keys[j - 1]) + 1) * H
		out.append([Vector3((l.x + h.x) * 0.5, (y0 + y1) * 0.5, (l.y + h.y) * 0.5), Vector3(h.x - l.x, y1 - y0, h.y - l.y)])
		i = j
	return out


## Ground cover sits on the ground: faces that look down are never seen, so they are dropped (fewer triangles,
## and an open mesh the camera sweep does not count as a solid).
## `above`: how high up they go; the underside of a stone a man looks up at stays, or he sees the sky through it.
static func _strip_bottoms(arr: Array, above := INF) -> void:
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if nr[ix[t]].y > -0.5 or vv[ix[t]].y > above:
			keep.append(ix[t])
			keep.append(ix[t + 1])
			keep.append(ix[t + 2])
	arr[Mesh.ARRAY_INDEX] = keep


## Mean colour (linear) of a palette group.
func group_mean(group: StringName) -> Color:
	var acc := Color(0, 0, 0, 1)
	var list: Array = ids(group)
	for id: int in list:
		var c: Color = pal._entries[id][0]
		acc.r += c.r
		acc.g += c.g
		acc.b += c.b
	var n := float(maxi(list.size(), 1))
	return Color(acc.r / n, acc.g / n, acc.b / n, 1.0)


## `count` tufts scattered over `spread` voxels about the patch centre (+ ox, oz) in the 48-voxel volume. Each tuft
## is a solid mound of columns (radius r, up to `tall` voxels), so it is one connected piece well over 12 voxels.
## Flower heads are 1 x 2 caps on the tallest column of every `cap_every`-th tuft, attached to it.
func _tufts(vol: VoxelVolume, sd: int, count: int, r: int, tall: int, group: StringName, cap: StringName, spread := 28, ox := 0, oz := 0, cap_every := 2) -> void:
	var blade: Array = ids(group)
	var caps: Array = ids(cap) if cap != &"" else []
	for t in count:
		var cx := clampi(24 + ox + int((Flora.rnd(sd, t * 3 + 1) - 0.5) * float(spread)), 9, 38)
		var cz := clampi(24 + oz + int((Flora.rnd(sd, t * 3 + 2) - 0.5) * float(spread)), 9, 38)
		var rr := maxi(r - posmod(t, 2), 1)
		var shade: int = blade[posmod(t, blade.size())]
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
				if vol.get_column_top(cx + dx, cz + dz) < 2 + h:
					vol.fill_column(cx + dx, cz + dz, 3, 2 + h, shade)
		if not caps.is_empty() and posmod(t, cap_every) == 0:
			var top := vol.get_column_top(cx, cz)
			var cid: int = caps[posmod(sd + int(t / float(cap_every)), caps.size())]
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
						if cells.has(nb) and not bool(cells[nb]):
							cells[nb] = true
							comp.append(nb)
		if comp.size() <= 4:
			for c2 in comp:
				vol.set_voxel(c2.x, c2.y, c2.z, 0)
