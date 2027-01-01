class_name GroundCarpet
extends Node3D
## The living ground near every player: grass, flowers, ferns, reeds, corn, mushrooms, fallen leaves, each a fine shaped
## mesh (plant_meshes.gd). It replaces the voxel tufts of VoxelOverworld and RegionPager wherever a player can see them.
##
## The ground round each focus point is cut into CELL metre cells in three rings (near, mid, far). A cell's plants are a
## pure function of the ground under it (VoxelTerrainField: height, material, road and river), its biome's list
## (lands/ground_plants.json) and the seed, worked out on pool threads and kept while the cell is in reach. All cells'
## plants of one kind are ONE MultiMesh: a draw call a kind, whatever the distance. A new set is written to the
## MultiMesh that is not on show and swapped in, so nothing is ever half there; cells join beyond the distance at
## which their plants are drawn, so nothing pops.
##
## Density follows the graphics preset (GraphicsQuality foliage_density_scale) and content.flora_density; the plants
## themselves are the same at every preset. No player singleton: focus_fn gives any number of lenses.

const PoiGreen := preload("res://world/pois/bodies/poi_green.gd")
const Sod := preload("res://world/pois/bodies/poi_sod.gd")
const Plants := preload("res://world/nature/plant_meshes.gd")
const BloomMap := preload("res://world/nature/bloom_map.gd")
const Burial := preload("res://world/nature/burial_ground.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")
const REL := "lands/ground_plants.json"
const CELL := 8.0
const RINGS := {"near": 40.0, "mid": 68.0, "far": 90.0}   # a cell is made when its middle is this near a lens
const HEAVY := ["fern", "bracken", "bluebell", "bramble", "heather"]
const SNOW_TUFTS := 0.10                      # of the tufts of a meadow under snow so many still stand out of it
const STRAW := Color(0.27, 0.215, 0.11)      # their colour (linear, as the ground's)  # theme-lint: ok (dry grass over snow)
const VILLAGE := ["daisy", "buttercup", "clover", "poppy", "dock", "nettle", "yarrow", "reed", "cattail", "sedge", "moss", "fern"]
const LITE_FROM := Vector2(19.0, 27.0)       # these kinds are drawn by their light mesh beyond this, the full one within
const KEEP_M := 14.0
const JOBS := 3
const CELLS_PER_JOB := 6
const STRIDE := 16                            # floats an instance: transform 12, custom 4
const REFRESH_S := 0.30
const SHOW_US := 350
const PUSH_RANGE := 34.0
const HALF_B := 256.0
## The small life of the air, in the shader's order of styles; data `air` says how many a cell holds, by biome.
const FLIERS := ["fly_butterfly", "fly_bee", "fly_dragonfly", "fly_moth", "fly_firefly", "fly_down", "fly_petal", "fly_leaf", "fly_wisp", "fly_spark", "fly_frog", "fly_fish", SMOKE]
const SMOKE := "fly_spindrift"                # loose snow the wind runs over bare ice (nature_spindrift.gdshader)
const NIGHT_FLIERS := [3, 4, 8]
const DAY_FLIERS := [0, 1, 2]
const ARRIVE_M := 36.0                       # what must stand about a body before it is let go after a long way (stands_at)
## How far the plants reach at Low, Medium, High and Ultra: a weaker machine draws a smaller carpet of the same plants.
const REACH := [0.62, 0.80, 1.0, 1.12]
const LIP := 2                               # cells a step falls before turf hangs over it (lower ones the ground slopes itself)
const SHAFT := "shaft"                        # light through the leaves (nature_shaft.gdshader)
const CALM := {"clear": 1.0, "overcast": 0.8, "heatwave": 0.9, "fog": 0.45, "rain": 0.08, "snow": 0.0, "storm": 0.0, "blizzard": 0.0, "sandstorm": 0.0}

var overworld: VoxelOverworld = null
var region: RegionPager = null
var focus_fn := Callable()
var heads_fn := Callable()                    # the players' heads (Array[Vector3]): the lenses alone do not say whom to clear the view to
var seed_val := 1
var flora_k := 1.0                            # content.flora_density
var weather_fn := Callable()                 # () -> {state: String}: the small fliers keep under leaves in rain (AiDirector)
var calm := 1.0
var _year := Vector2(-1.0, -1.0)
var _plant_year := Vector2(-1.0, -1.0)
var _dark := false
var stats := {"cells": 0, "plants": 0, "kinds": 0, "cell_us": 0, "tris": 0}

var _data := {}
var _kinds := {}
var _habitats := {}                           # biome id -> prepared lists
var _fey: Array = []                         # biomes where a fey patch may lie, and a stark one (data `moods`)
var _stark: Array = []
var _mat: ShaderMaterial = null
var _snow_look: RegionBiomeLook = null      # whose snow _mat has been told of
var _air_mat: ShaderMaterial = null
var _shaft_mat: ShaderMaterial = null
var _smoke_mat: ShaderMaterial = null
var _meshes := {}                             # kind -> ArrayMesh
var _tris := {}
var _nodes := {}                              # kind -> {mi, mm: [a, b], cap: [n, n], on}
var _cells := {}                              # "ring" -> {Vector2i: {kind: PackedFloat32Array}}
var _jobs: Array = []                         # [task, ring, [cells], out]
var _busy := {}                               # (cell x, ring, cell z) in a job
var _dirty := false
var _pack_task := -1
var _pack := {}
var _packing := {}                            # ring -> cells of the pack under way
var _shown := {}                              # ring -> cells on show
var _todo: Array = []                         # kinds of the last pack still to be written
var _sums := [0, 0, 0]
var _bodies: Array = []                       # nodes near a lens that part the plants (looked for every quarter second)
var _look := 0.0
var _t := 0.0
var _q := -1.0
var _rk := 1.0                                # REACH of the preset in force
var _nature: NatureDesign = null
var _winter_kinds := {}                      # what stands over snow (data `winter`), as a set
var _basin := "temperate_meadow"
var _winter := false      # the basin lies under deep snow
var _climate := false                 # Belorgard has another climate's ground: its colours come from the look's table too
var bloom: BloomMap = null                      # the flowers beyond the reach of the plants, in the tint of the ground
var _build_task := -1
var _built := {}
var _trail: Array = []                        # [Vector3, strength]: where a body has just trodden


## REALM_CARPET=0 draws the old voxel tufts instead (before-and-after pictures).
static func on() -> bool:
	return OS.get_environment("REALM_CARPET") != "0"


func setup(p_overworld: VoxelOverworld, p_region: RegionPager, p_seed: int, basin: String, k: float) -> void:
	overworld = p_overworld
	region = p_region
	seed_val = p_seed
	flora_k = k
	_basin = basin
	if &"home_land" in p_overworld and String(p_overworld.get(&"home_land")) != "":
		_basin = String(p_overworld.get(&"home_land"))          # another climate lies on Belorgard
		_climate = true
		_winter = bool(preload("res://world/region/home_land.gd").wear(_basin).get("winter", false))
	_nature = NatureDesign.new(p_seed)
	var raw: Variant = ThemeData.load_json(REL)
	_data = raw if raw is Dictionary else {}
	for wk: String in _data.get("winter", []):
		_winter_kinds[wk] = true
	_kinds = _data.get("kinds", {})
	wade = _data.get("wade", {})
	afloat = _data.get("afloat", {})
	for wk2: String in wade:
		_wades = maxf(_wades, float((wade[wk2] as Array)[0]))
	if is_instance_valid(p_overworld.landscape):
		_flow_home = WaterFlow.belorgard(p_overworld.landscape)
	var def: Dictionary = _data.get("default", {})
	var land: RegionDesign = region.design if is_instance_valid(region) else null
	var table: Dictionary = preload("res://world/region/land_rows.gd").whole(_data, land.biome_ids if is_instance_valid(land) else [], "what grows on its ground").get("biomes", {})
	_habitats[""] = _prepare(def, {})
	for id: String in table:
		_habitats[id] = _prepare(def, table[id])
	var moods: Dictionary = _data.get("moods", {})
	_habitats["~fey"] = _prepare(def, moods.get("fey", {}))
	_habitats["~stark"] = _prepare(def, moods.get("stark", {}))
	_fey = moods.get("fey_in", [])
	_stark = moods.get("stark_in", [])
	for ring: String in RINGS:
		_cells[ring] = {}
	# (A journey begun before number 3 keeps the floor it has.)
	_sheds = _data.get("sheds", []) if is_instance_valid(region) and region.design.country_rev >= RegionSwitch.GROUNDED else []
	if not _sheds.is_empty():
		region.trees_shown.connect(_trees_came)
	bloom = BloomMap.new()
	bloom.start(region.design if is_instance_valid(region) else null, _nature, seed_val, _basin, _habitats, _data)


static func _prepare(def: Dictionary, own: Dictionary) -> Dictionary:
	var out := {"hollows": bool(own.get("hollows", false)),      # its plants keep to the hollows, the crests are bare
		"leaves": float(own.get("leaves", 0.0)),                 # how much its trees shed: it lies in drifts in their lee
		"wash": own.get("wash", [])}                             # these kinds alone do: drifts along the dry beds, hardly one on the open ground
	for hab: String in def:
		var src: Dictionary = own.get(hab, def[hab])
		if not own.has(hab) and own.has("else") and hab in ["lush", "dry", "verge"]:
			src = own[String(own["else"])]           # no poppies in the verges of a land that has no meadows
		if hab == "grass" or hab == "air":
			out[hab] = src
			continue
		var list: Array = []
		var ks := src.keys()
		ks.sort()
		for k: String in ks:
			var e: Array = src[k]
			list.append([k, float(e[0]), 1.0 / maxf(float(e[1]), 1.0), float(e[2]), int(Plants.KINDS.get(k, 1))])
		out[hab] = list
	return out


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/nature_plant.gdshader")
	_mat.set_shader_parameter(&"albedo_gain", VoxelOverworld.ALBEDO_GAIN)
	PoiGreen.carpet_mat = _mat
	_air_mat = ShaderMaterial.new()
	_air_mat.shader = load("res://shaders/nature_flier.gdshader")
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = load("res://shaders/nature_shaft.gdshader")
	_smoke_mat = ShaderMaterial.new()
	_smoke_mat.shader = load("res://shaders/nature_spindrift.gdshader")
	var ks := _kinds.keys()
	_build_task = WorkerThreadPool.add_task(func() -> void:
		var o := {}
		for k: String in ks:
			o[k] = Plants.build(k)
			if HEAVY.has(k):
				o[k + Plants.LITE] = Plants.build(k + Plants.LITE)
		for f: String in FLIERS:
			o[f] = Plants.flier(FLIERS.find(f))
		o[SHAFT] = Plants.shaft()
		_built = o, true, "ground plants")                 # ahead of the pool's streaming: nothing grows until these stand


func _exit_tree() -> void:
	for j: Array in _jobs:
		WorkerThreadPool.wait_for_task_completion(j[0])
	_jobs.clear()
	_busy.clear()
	for t: int in [_pack_task, _build_task]:
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
	_pack_task = -1
	_build_task = -1
	_todo.clear()
	_dirty = true                                   # a world parked for a dungeon comes back to this and packs again


## True when the plants a body set down at `p` will see first are on show (ValleyWorld holds an arrival for them). Also
## true where no lens looks: nobody sees that ground.
func stands_at(p: Vector3) -> bool:
	if not is_visible_in_tree() or not focus_fn.is_valid():
		return true
	var seen := false
	for f: Vector3 in focus_fn.call():
		seen = seen or Vector2(f.x - p.x, f.z - p.z).length() < 40.0
	if not seen:
		return true
	if _shown.is_empty():
		return false
	for ring: String in ["near", "mid"]:
		var on: Dictionary = _shown[ring]
		var n := int(ARRIVE_M / CELL)
		var c0 := Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				if Vector2(i, j).length() * CELL < minf(ARRIVE_M, float(RINGS[ring]) * _rk - CELL) and not on.has(c0 + Vector2i(i, j)):
					return false
	return true


## The world's plants are down for every lens (tools and tests wait on this).
func settled() -> bool:
	return not _meshes.is_empty() and _jobs.is_empty() and _pack_task < 0 and _todo.is_empty() and not _dirty and _t < REFRESH_S and int(stats["cells"]) > 0


func _process(dt: float) -> void:
	if _build_task >= 0:
		if not WorkerThreadPool.is_task_completed(_build_task):
			return
		WorkerThreadPool.wait_for_task_completion(_build_task)
		_build_task = -1
	if not _built.is_empty():
		for k: String in _built:
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _built[k])
			am.surface_set_material(0, _shaft_mat if k == SHAFT else _smoke_mat if k == SMOKE else (_air_mat if k.begins_with("fly_") else _mat))
			_meshes[k] = am
			_tris[k] = (_built[k][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		_built = {}
	if not is_visible_in_tree():
		return
	if overworld != null:
		var of_land: RegionBiomeLook = region.look if is_instance_valid(region) and is_instance_valid(region.look) else (overworld.call(&"home_look") if overworld.has_method(&"home_look") else null)
		if of_land != _snow_look:                # the country opens after the valley, with a table of its own
			_snow_look = of_land
			if of_land != null:
				of_land.dress_plants(_mat)
				var ground: ShaderMaterial = region.get(&"_page_mat") if is_instance_valid(region) else null
				if ground != null:               # the pools it paints in a fen's hollows end by a way, so the plants must know the ways too
					for map: StringName in [&"shown_map", &"cover_map", &"shown_rect"]:
						_mat.set_shader_parameter(map, ground.get_shader_parameter(map))
	if bloom != null and overworld != null:
		bloom.tick(dt, [(overworld.call(&"home_ground_material") if overworld.has_method(&"home_ground_material") else overworld.terrain_material()), region.get(&"_page_mat") if is_instance_valid(region) else null])
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	if focus.is_empty():
		return
	_push(focus, dt)
	_go_round(dt)
	if weather_fn.is_valid():
		var wx: Dictionary = weather_fn.call()
		var want := float(CALM.get(String(wx.get("state", "clear")), 1.0))
		var yr := year_of(int(wx.get("season", 1)), float(wx.get("season_t", 0.5)))
		if not yr.is_equal_approx(_plant_year):      # no flower stands in winter, near or far
			_plant_year = yr
			_mat.set_shader_parameter(&"year", yr)
			if bloom != null:
				bloom.flowering = 1.0 - smoothstep(0.64, 0.98, yr.x)
		if not yr.is_equal_approx(_year) and overworld != null and VoxelOverworld.Bank.Fine.on():
			_year = yr
			overworld.tree_material().set_shader_parameter(&"year", yr)
		if absf(want - calm) > 0.001:
			calm = move_toward(calm, want, dt * 0.12)
			_air_mat.set_shader_parameter(&"calm", calm)
			_shaft_mat.set_shader_parameter(&"calm", calm)
	_gather()
	_t += dt
	var dark := overworld != null and overworld.night_t > 0.12
	if dark != _dark:
		_dark = dark
		_dirty = true
	if _t < REFRESH_S and not (_jobs.is_empty() and _dirty):
		return
	_t = 0.0
	var q := float(GraphicsQuality.PRESETS[GraphicsQuality.current_preset]["foliage_density_scale"]) * flora_k
	var rk: float = REACH[clampi(GraphicsQuality.current_preset, 0, 3)]
	if rk != _rk:
		_rk = rk
		for kind: String in _nodes:
			(_nodes[kind]["mi"] as GeometryInstance3D).set_instance_shader_parameter(&"reach", _reach_of(kind))
	if not is_equal_approx(q, _q):
		_q = q
		if _jobs.is_empty():
			for ring: String in RINGS:
				(_cells[ring] as Dictionary).clear()
		else:
			_q = -1.0                                   # the running cells are the old density's: wait for them
			return
	_want(focus)
	if _dirty and _pack_task < 0 and _todo.is_empty():
		_dirty = false
		var sets: Array = []
		for ring: String in RINGS:
			sets.append((_cells[ring] as Dictionary).duplicate())
			_packing[ring] = sets.back()
		_pack = {}
		_pack_task = WorkerThreadPool.add_task(_pack_job.bind(sets, _pack, focus.duplicate()), true, "ground plants pack")


## What the trees know of the calendar (nature_tree.gdshader `year`): how far autumn has come and how fresh the spring is.
## `season` 0 spring .. 3 winter, `t` how far through it.
static func year_of(season: int, t: float) -> Vector2:
	match season:
		0: return Vector2(0.0, 1.0 - smoothstep(0.35, 1.0, t))
		2: return Vector2(t, 0.0)
		3: return Vector2(1.0 + 0.6 * smoothstep(0.0, 0.4, t), 0.0)
	return Vector2(0.0, 0.0)


func _want(focus: Array[Vector3]) -> void:
	_new_ground()
	var todo: Array = []                            # [distance, ring, cell]
	var ri := -1
	for ring: String in RINGS:
		ri += 1
		var reach: float = float(RINGS[ring]) * _rk
		var have: Dictionary = _cells[ring]
		var drop: Array = []
		for c: Vector2i in have:
			var near := false
			for f in focus:
				if Vector2(f.x - (float(c.x) + 0.5) * CELL, f.z - (float(c.y) + 0.5) * CELL).length() < reach + KEEP_M:
					near = true
					break
			if not near:
				drop.append(c)
		for c2: Vector2i in drop:
			have.erase(c2)
			_dirty = true
		var seen := {}
		var n := int(ceil(reach / CELL))
		for f2 in focus:
			var c0 := Vector2i(int(floor(f2.x / CELL)), int(floor(f2.z / CELL)))
			for j in range(-n, n + 1):
				for i in range(-n, n + 1):
					if i * i + j * j > (n + 1) * (n + 1):
						continue
					var c3 := c0 + Vector2i(i, j)
					if (have.has(c3) and not _again.has(Vector3i(c3.x, ri, c3.y))) or seen.has(c3) or _busy.has(Vector3i(c3.x, ri, c3.y)):
						continue
					var d := Vector2(f2.x - (float(c3.x) + 0.5) * CELL, f2.z - (float(c3.y) + 0.5) * CELL).length()
					if d < reach:
						seen[c3] = true
						# What stands_at waits for comes before everything: the small plants at a body's feet, then the rest by distance.
						todo.append([(d / reach if d > ARRIVE_M + CELL or ring == "far" else d / reach - 10.0), ring, c3])
	if todo.is_empty():
		return
	todo.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var at := 0
	# An arrival (nothing down about the lens yet) goes ahead of the streaming's own work, which would hold it up for
	# seconds; keeping up with a rider does not.
	var arriving := todo.size() > 150
	while _jobs.size() < (JOBS + 2 if arriving else JOBS) and at < todo.size():
		var list: Array = []
		var stop := mini(at + (CELLS_PER_JOB if todo.size() < 80 else CELLS_PER_JOB * 3), todo.size())
		while at < stop:
			var e: Array = todo[at]
			at += 1
			var c4: Vector2i = e[2]
			var mid := Vector2((float(c4.x) + 0.5) * CELL, (float(c4.y) + 0.5) * CELL)
			var fld: F = null
			var home := maxf(absf(mid.x), absf(mid.y)) < HALF_B
			if home:
				fld = overworld.field
			elif region != null:
				fld = region.page_field(mid.x, mid.y)
				if fld == null:
					continue                          # its page is still at work: asked for again
			else:
				(_cells[e[1]] as Dictionary)[c4] = {}
				continue
			# The mountain's loose stones there (RegionPager.rock_spots), asked for here: a page's blocks are the main thread's.
			var stones: Array = region.rock_spots(Rect2(Vector2(c4) * CELL, Vector2(CELL, CELL))) if region != null and not home else []
			var trees := PackedVector3Array()
			if e[1] == "near" and not home and not _sheds.is_empty() and float((_habitats.get(String(region.design.biome_ids[maxi(region.design.biome_pick(mid.x, mid.y, 5), 0)]), {}) as Dictionary).get("leaves", 0.0)) > 0.0:
				trees = region.tree_spots(Rect2(Vector2(c4) * CELL, Vector2(CELL, CELL)).grow(LEAF_M), _sheds)
			list.append([e[1], c4, fld, home, stones, trees])
			_busy[Vector3i(c4.x, RINGS.keys().find(e[1]), c4.y)] = true
			_again.erase(Vector3i(c4.x, RINGS.keys().find(e[1]), c4.y))
		if list.is_empty():
			continue
		var out: Array = []
		_grass_to = overworld.get_meta(&"grass_to", {})          # here: a node's meta is not to be had on a worker (its grass came up nowhere)
		_jobs.append([WorkerThreadPool.add_task(_cells_job.bind(list, out, _q), arriving, "ground plants"), list, out])


var _again := {}                              # (cell x, ring, cell z): on show, and to be grown anew, for the ground there is another now

## Where a place's own ground (OwnGround) came or went the plants are grown anew; the old ones stand till then.
func _new_ground() -> void:
	if OwnGround.moved.is_empty():
		return
	for r: Rect2 in OwnGround.take_moved():
		var ri := -1
		for ring: String in RINGS:
			ri += 1
			for j in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
				for i in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
					if (_cells[ring] as Dictionary).has(Vector2i(i, j)) or _busy.has(Vector3i(i, ri, j)):
						_again[Vector3i(i, ri, j)] = true


var _bare := {}                               # lane DG: Vector2i (0.25 m column) -> true where the ground was dug: nothing stands there

## Lane DG: these columns' ground is no longer nature's; what stood on them goes. `cols`: Vector2i -> true, all of them.
func clear_ground(cols: Dictionary, fresh := cols) -> void:      # `fresh`: those of them that are new
	_bare = cols
	for ring: String in _cells:
		var have: Dictionary = _cells[ring]
		for c: Vector2i in cells_of(fresh, CELL):
			if have.has(c):
				have[c] = _without_bare(have[c])
				_dirty = true


var _burnt := {}                              # cloud SK magic: columns a spell has burnt bare (SpellTraces); they grow again

## `cols`: all that is burnt now; `fresh`: what is new of it; `back`: what has greened, whose cells are made again.
func burn_ground(cols: Dictionary, fresh: Dictionary, back: Dictionary) -> void:
	_burnt = cols
	for ring: String in _cells:
		var have: Dictionary = _cells[ring]
		for c: Vector2i in cells_of(back, CELL):
			if have.erase(c):
				_dirty = true
		for c: Vector2i in cells_of(fresh, CELL):
			if have.has(c):
				have[c] = _without_bare(have[c])
				_dirty = true


## The cells of `size` metres that hold these columns.
static func cells_of(cols: Dictionary, size: float) -> Array:
	var out := {}
	for c: Vector2i in cols:
		out[Vector2i(floori((float(c.x) + 0.5) * 0.25 / size), floori((float(c.y) + 0.5) * 0.25 / size))] = true
	return out.keys()


## Ground where fire has stood and nobody will see it green again (GraveDress): Vector2i column -> 0 its middle .. 1 its edge. There the
## grass stands thin, short and black, and fades outward into the meadow; flowers only come back at the edge.
static var singed := {}
const CHAR := Color(0.010, 0.008, 0.006)       # linear, as the turf's own colour  # theme-lint: ok (charred grass)

func singe(cols: Dictionary, on := true) -> void:
	for c: Vector2i in cols:
		if on:
			singed[c] = cols[c]
		else:
			singed.erase(c)
	for ring: String in _cells:
		for c: Vector2i in cells_of(cols, CELL):
			if (_cells[ring] as Dictionary).erase(c):      # (it grows anew, as the ground now is)
				_dirty = true


static func charred(buf: PackedFloat32Array, stride: int, by: Dictionary, grass: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for o in range(0, buf.size(), stride):
		var d := float(by.get(Vector2i(floori(buf[o + 3] * 4.0), floori(buf[o + 11] * 4.0)), 2.0))
		if d > 1.0:
			out.append_array(buf.slice(o, o + stride))
			continue
		if buf[o + 15] > (0.25 + 0.75 * d if grass else d * d * 0.8):      # (the plant's own number, 0..1)
			continue
		var one := buf.slice(o, o + stride)
		if grass:
			var high := lerpf(0.28, 0.9, d * d)
			for i: int in [1, 5, 9]:                  # the plant's own up
				one[i] *= high
			var k := smoothstep(0.35, 1.0, d)
			for i in 3:
				one[12 + i] = lerpf(CHAR[i], one[12 + i], k)
		out.append_array(one)
	return out


func _without_bare(plants: Dictionary, grown := false) -> Dictionary:
	var out := {}
	for kind: String in plants:
		var buf: PackedFloat32Array = plants[kind]
		if grown and not singed.is_empty():
			buf = charred(buf, STRIDE, singed, kind.begins_with("grass") or kind.begins_with("tuft"))
		if not _bare.is_empty():
			buf = thin(buf, STRIDE, _bare)
		out[kind] = thin(buf, STRIDE, _burnt) if not _burnt.is_empty() else buf
	return out


# What people set down (benches, tents, a stall, a rampart) comes after the plants, and some of it on another day: the cells near a lens
# are gone over again and again, one a frame, and what grows inside a body goes.

## The earth that places raise over the country's own (PoiSod): body id -> {at: its place in the world, inverse, grid}. PoiBodyStand puts it
## here while the body stands, and the plants of the cells there are set on it.
static var sods := {}
static var sods_n := 0                         # counts up with every change

var _lifted := {}                            # [ring, cell] -> sods_n when its plants were set
var _round: Array = []                       # cells still to be gone over: [ring, cell]
const FEEL_M := 0.12                         # so high over its foot a plant is asked for
const FEEL_US := 150                         # and so long a frame at the most
const REST_S := 1.5                          # from one round to the next
var _rest := 0.0

func _go_round(dt: float) -> void:
	_rest -= dt
	if _rest > 0.0 or not is_inside_tree() or get_world_3d() == null:
		return
	if _round.is_empty():
		for ring: String in ["near", "mid"]:
			for c: Vector2i in _cells.get(ring, {}):
				_round.append([ring, c])
	var t0 := Time.get_ticks_usec()
	while not _round.is_empty() and Time.get_ticks_usec() - t0 < FEEL_US:
		var e: Array = _round.pop_back()
		var have: Dictionary = _cells[e[0]]
		if not have.has(e[1]) or (have[e[1]] as Dictionary).is_empty():
			continue
		if not sods.is_empty() and int(_lifted.get(e, -1)) != sods_n:
			_lifted[e] = sods_n
			var up := onto_sods(have[e[1]], e[1])
			if not up.is_empty():
				have[e[1]] = up
				_dirty = true
				break                                      # one a frame: what lies under a mound may be a thousand plants
		var less := out_of_bodies(have[e[1]], e[1], get_world_3d().direct_space_state)
		if not less.is_empty():
			have[e[1]] = less
			_dirty = true
	if _round.is_empty():
		_rest = REST_S


## A cell's plants, those under a place's own earth set on top of it, and none on what is trodden bare there; {} when no such earth is near.
static func onto_sods(plants: Dictionary, c: Vector2i) -> Dictionary:
	var here := Rect2(Vector2(c) * CELL, Vector2(CELL, CELL))
	var near: Array = []
	for id: String in sods:
		if (sods[id]["rect"] as Rect2).intersects(here):
			near.append(sods[id])
	if near.is_empty():
		return {}
	var out := {}
	var moved := 0
	for kind: String in plants:
		var buf: PackedFloat32Array = plants[kind]
		if kind.begins_with("fly_") or kind == SHAFT:
			out[kind] = buf
			continue
		var kept := PackedFloat32Array()
		for o in range(0, buf.size(), STRIDE):
			var drop := false
			for s: Dictionary in near:
				var p: Vector3 = (s["inverse"] as Transform3D) * Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
				var on := Sod.height_at(s["grid"], p.x, p.z)
				if is_nan(on.x) or p.y > on.x:
					continue
				drop = on.y > 1.5 and buf[o + 15] < 0.85       # (its own chance: a few stalks stand in the bare earth)
				buf[o + 7] += on.x - p.y - 0.012
				moved += 1
			if not drop:
				kept.append_array(buf.slice(o, o + STRIDE))
		out[kind] = kept
	return out if moved > 0 else {}


## A cell's plants without those that stand inside something solid; {} when none does. Trees and stones do not count: grass at their feet is right.
static func out_of_bodies(plants: Dictionary, c: Vector2i, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var low := INF
	var high := -INF
	for kind: String in plants:
		var b0: PackedFloat32Array = plants[kind]
		for o in range(0, b0.size(), STRIDE):
			low = minf(low, b0[o + 7])
			high = maxf(high, b0[o + 7])
	if low == INF:
		return {}
	var box := BoxShape3D.new()
	box.size = Vector3(CELL, high - low + 0.5, CELL)
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = box
	ask.collision_mask = 1
	ask.transform.origin = Vector3((float(c.x) + 0.5) * CELL, (low + high) * 0.5 + FEEL_M, (float(c.y) + 0.5) * CELL)
	var over: Array[Rect2] = []
	for hit: Dictionary in space.intersect_shape(ask, 128):
		var body := hit["collider"] as StaticBody3D
		if not is_instance_valid(body) or _of_nature(body):
			continue
		var owner_id := body.shape_find_owner(int(hit["shape"]))
		var sh: Shape3D = null
		for k in body.shape_owner_get_shape_count(owner_id):
			if body.shape_owner_get_shape_index(owner_id, k) == int(hit["shape"]):
				sh = body.shape_owner_get_shape(owner_id, k)
		if sh == null or sh is ConcavePolygonShape3D or sh is HeightMapShape3D:
			continue                                   # a skin has no inside
		var xf := body.global_transform * body.shape_owner_get_transform(owner_id)
		var pts: PackedVector3Array = (sh as ConvexPolygonShape3D).points if sh is ConvexPolygonShape3D else PackedVector3Array()
		if pts.is_empty():
			var half := Vector3.ONE * 2.0
			if sh is BoxShape3D:
				half = (sh as BoxShape3D).size * 0.5
			elif sh is CylinderShape3D:
				half = Vector3((sh as CylinderShape3D).radius, (sh as CylinderShape3D).height * 0.5, (sh as CylinderShape3D).radius)
			for k in 8:
				pts.append(Vector3(half.x if k & 1 else -half.x, half.y if k & 2 else -half.y, half.z if k & 4 else -half.z))
		var r := Rect2(Vector2((xf * pts[0]).x, (xf * pts[0]).z), Vector2.ZERO)
		for q: Vector3 in pts:
			var w := xf * q
			r = r.expand(Vector2(w.x, w.z))
		over.append(r)
	if over.is_empty():
		return {}
	var out := {}
	var gone := 0
	var at := PhysicsPointQueryParameters3D.new()
	at.collision_mask = 1
	for kind: String in plants:
		var buf: PackedFloat32Array = plants[kind]
		if kind.begins_with("fly_") or kind == SHAFT:
			out[kind] = buf
			continue
		var kept := PackedFloat32Array()
		for o in range(0, buf.size(), STRIDE):
			var p := Vector3(buf[o + 3], buf[o + 7] + FEEL_M, buf[o + 11])
			var inside := false
			for r: Rect2 in over:
				if r.has_point(Vector2(p.x, p.z)):
					at.position = p
					for hit2: Dictionary in space.intersect_point(at, 8):
						inside = inside or (hit2["collider"] is StaticBody3D and not _of_nature(hit2["collider"]))
					break
			if inside:
				gone += 1
			else:
				kept.append_array(buf.slice(o, o + STRIDE))
		out[kind] = kept
	return out if gone > 0 else {}


static func _of_nature(body: Node) -> bool:
	var up := body.get_parent()
	return is_instance_valid(up) and (up.name == &"FloraCollision" or up.name == &"FloraWood" or String(body.name).begins_with("Flora_") or body.has_meta(SoundFacts.NO_ROOM))


## A buffer of instances (origin at floats 3 and 11) without those over the bare columns.
static func thin(buf: PackedFloat32Array, stride: int, bare: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for o in range(0, buf.size(), stride):
		if not bare.has(Vector2i(floori(buf[o + 3] * 4.0), floori(buf[o + 11] * 4.0))):
			out.append_array(buf.slice(o, o + stride))
	return out


func _gather() -> void:
	for k in range(_jobs.size() - 1, -1, -1):
		var j: Array = _jobs[k]
		if not WorkerThreadPool.is_task_completed(j[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(j[0])
		_jobs.remove_at(k)
		var out: Array = j[2]
		for i in (j[1] as Array).size():
			var e: Array = j[1][i]
			_busy.erase(Vector3i((e[1] as Vector2i).x, RINGS.keys().find(e[0]), (e[1] as Vector2i).y))
			(_cells[e[0]] as Dictionary)[e[1]] = out[i]
			if not _bare.is_empty() or not _burnt.is_empty() or not singed.is_empty():
				_cells[e[0]][e[1]] = _without_bare(out[i], true)
		_dirty = true
	if _pack_task >= 0 and WorkerThreadPool.is_task_completed(_pack_task):
		WorkerThreadPool.wait_for_task_completion(_pack_task)
		_pack_task = -1
		_todo = _meshes.keys()
		_sums = [0, 0, 0]
	# Written kind by kind, a fraction of a millisecond a frame: each kind is whole by itself.
	var t0 := Time.get_ticks_usec()
	while not _todo.is_empty():
		_show(_todo.pop_back())
		if _todo.is_empty():
			_pack = {}
			_shown = _packing.duplicate()
			stats["plants"] = _sums[0]
			stats["tris"] = _sums[1]
			stats["kinds"] = _sums[2]
			stats["cells"] = (_cells["near"] as Dictionary).size() + (_cells["mid"] as Dictionary).size() + (_cells["far"] as Dictionary).size()
		if Time.get_ticks_usec() - t0 > SHOW_US:
			break


# ------------------------------------------------------------------ what is drawn

## All cells' plants by kind, and written into the MultiMesh that is not on show. On a pool thread.
func _pack_job(sets: Array, out: Dictionary, at: Array[Vector3]) -> void:
	for cells: Dictionary in sets:
		for ck: Vector2i in cells:
			var c: Dictionary = cells[ck]
			var mid := Vector2((float(ck.x) + 0.5) * CELL, (float(ck.y) + 0.5) * CELL)
			var d := INF
			for f in at:
				d = minf(d, mid.distance_to(Vector2(f.x, f.z)))
			for kind: String in c:
				if HEAVY.has(kind):
					# A heavy plant goes to its full mesh, its light one, or by the changeover to both.
					if d > LITE_FROM.x - 14.0:
						_append(out, kind + Plants.LITE, c[kind])
					if d < LITE_FROM.y + 14.0:
						_append(out, kind, c[kind])
				else:
					_append(out, kind, c[kind])


static func _append(out: Dictionary, kind: String, buf: PackedFloat32Array) -> void:
	if not out.has(kind):
		out[kind] = PackedFloat32Array()
	out[kind].append_array(buf)


func _show(kind: String) -> void:
	var buf: PackedFloat32Array = _pack.get(kind, PackedFloat32Array())
	var n := buf.size() / STRIDE
	var fly := FLIERS.find(kind)
	if fly >= 0 and overworld != null and (fly in NIGHT_FLIERS) != (overworld.night_t > 0.12) and fly in (NIGHT_FLIERS + DAY_FLIERS):
		n = 0                                       # abroad at the other end of the day: nothing to draw
	if kind == SHAFT and _dark:
		n = 0
	if n == 0:
		if _nodes.has(kind):
			(_nodes[kind]["mi"] as Node3D).visible = false
		return
	if not _nodes.has(kind):
		_nodes[kind] = _node(kind)
	var nd: Dictionary = _nodes[kind]
	var side := 1 - int(nd["on"])
	var mm: MultiMesh = nd["mm"][side]
	if int(nd["cap"][side]) < n:
		var cap := (n + n / 4 + 255) / 256 * 256
		mm.instance_count = cap
		nd["cap"][side] = cap
	buf.resize(mm.instance_count * STRIDE)
	mm.visible_instance_count = n
	mm.buffer = buf
	var mi: MultiMeshInstance3D = nd["mi"]
	mi.multimesh = mm
	mi.visible = true
	nd["on"] = side
	_sums[0] += n
	_sums[1] += n * int(_tris[kind])
	_sums[2] += 1


func _node(kind: String) -> Dictionary:
	var mms: Array = []
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _meshes[kind]
		mm.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 1200, 8000))
		mms.append(mm)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Plants_" + kind
	mi.multimesh = mms[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.ignore_occlusion_culling = true
	add_child(mi)
	if kind == SHAFT:
		return {"mi": mi, "mm": mms, "cap": [0, 0], "on": 0}
	if kind.begins_with("fly_"):
		mi.set_instance_shader_parameter(&"style", FLIERS.find(kind))
		return {"mi": mi, "mm": mms, "cap": [0, 0], "on": 0}
	mi.set_instance_shader_parameter(&"reach", _reach_of(kind))
	mi.set_instance_shader_parameter(&"wades", 1.0 if wet_feet(kind) else 0.0)
	return {"mi": mi, "mm": mms, "cap": [0, 0], "on": 0}


## Whether a kind may stand in the pools a wet land's ground paints in its hollows (shaders/include/ground_pool.gdshaderinc).
func wet_feet(kind: String) -> bool:
	return wade.has(kind) or afloat.has(kind)


func _reach_of(kind: String) -> Vector4:
	if kind == SHAFT or kind.begins_with("fly_"):
		return Vector4.ZERO
	var e: Array = _kinds[kind.trim_suffix(Plants.LITE)]
	var rc := Vector4(float(e[0]), float(e[1]), float(e[2]), float(e[3]))
	if kind.ends_with(Plants.LITE):
		rc = Vector4(LITE_FROM.x - 1.0, LITE_FROM.x + 3.0, rc.z, rc.w)
	elif HEAVY.has(kind):
		return Vector4(0.0, 0.0, LITE_FROM.x, LITE_FROM.y)      # the light mesh takes over here at every preset
	rc.z *= _rk
	rc.w *= _rk
	if kind == "grass_far" or kind == "tall_far":
		rc.x *= _rk
		rc.y *= _rk
	return rc


## The bodies the plants part round: every rig and horse near a lens, and where the nearest have just trodden.
func _push(focus: Array[Vector3], dt: float) -> void:
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_bodies.clear()
		for grp: StringName in [VoxelRig.GROUP, &"horses"]:  # theme-lint: ok (the group of the animals themselves)
			for nd: Node in get_tree().get_nodes_in_group(grp):
				var n3 := nd as Node3D
				if n3 == null or not n3.is_visible_in_tree():
					continue
				for f in focus:
					if f.distance_squared_to(n3.global_position) < PUSH_RANGE * PUSH_RANGE:
						_bodies.append([n3, 1.15 if grp == &"horses" else 0.72])  # theme-lint: ok (the group of the animals themselves)
						break
	var list: Array = []
	for b: Array in _bodies:
		if not is_instance_valid(b[0]):
			continue
		var p := (b[0] as Node3D).global_position
		var d := INF
		for f in focus:
			d = minf(d, f.distance_squared_to(p))
		list.append([d, p, b[1]])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var rows: Array[Vector4] = []
	for k in mini(list.size(), 10):
		var p2: Vector3 = list[k][1]
		rows.append(Vector4(p2.x, p2.y, p2.z, list[k][2]))
		# Trodden grass stands up again over a second or two.
		if k < 2 and (_trail.is_empty() or not _trail.any(func(t: Array) -> bool: return (t[0] as Vector3).distance_squared_to(p2) < 0.36)):
			_trail.push_front([p2, float(list[k][2])])
	while _trail.size() > 6:
		_trail.pop_back()
	for k in range(_trail.size() - 1, -1, -1):
		_trail[k][1] = float(_trail[k][1]) - dt * 0.38
		if float(_trail[k][1]) < 0.1:
			_trail.remove_at(k)
	for t: Array in _trail:
		var q: Vector3 = t[0]
		rows.append(Vector4(q.x, q.y, q.z, float(t[1])))
	var seen: Array[Vector4] = []                        # the players, before whom the leaves give way
	var heads: Array[Vector3] = heads_fn.call() if heads_fn.is_valid() else ([] as Array[Vector3])
	for k in 4:
		seen.append(Vector4(heads[k].x, heads[k].y, heads[k].z, 1.0) if k < heads.size() else Vector4.ZERO)
	if _mat != null:
		_mat.set_shader_parameter(&"players", seen)
	if VoxelOverworld.Bank.Fine.on() and overworld != null:
		overworld.tree_material().set_shader_parameter(&"players", seen)
	var n := rows.size()
	while rows.size() < 16:
		rows.append(Vector4.ZERO)
	for m: ShaderMaterial in [_mat, overworld.tree_material() if VoxelOverworld.Bank.Fine.on() else null]:
		if m != null:
			m.set_shader_parameter(&"pushers", rows)
			m.set_shader_parameter(&"pusher_count", n)


# ------------------------------------------------------------------ a cell's plants (pool threads; pure)

var wade := {}               # kind -> [deepest water it stands in (m), how high the lowest of its leaves or heads reaches at size 1 (none: it lies on the bed)]
var _grass_to := {}          # as it was when the job went out; ValleySight puts a new one there, it never changes this one

func _cells_job(list: Array, out: Array, k: float) -> void:
	var t0 := Time.get_ticks_usec()
	for e: Array in list:
		out.append(off_stones(cell_plants(e[0], e[1], e[2], e[3], k, e[5]), e[4]))
	stats["cell_us"] = int(float(Time.get_ticks_usec() - t0) / float(maxi(list.size(), 1)))


## A cell's plants without those that would grow through a loose stone. `stones`: (x, z, radius) each; a stone's rim is round, so grass
## stands close about its foot.
static func off_stones(plants: Dictionary, stones: Array) -> Dictionary:
	if stones.is_empty():
		return plants
	var out := {}
	for kind: String in plants:
		var buf: PackedFloat32Array = plants[kind]
		if kind.begins_with("fly_") or kind == SHAFT:
			out[kind] = buf
			continue
		var kept := PackedFloat32Array()
		for o in range(0, buf.size(), STRIDE):
			var free := true
			for s: Vector3 in stones:
				if Vector2(buf[o + 3] - s.x, buf[o + 11] - s.y).length_squared() < s.z * s.z * 0.72:
					free = false
					break
			if free:
				kept.append_array(buf.slice(o, o + STRIDE))
		out[kind] = kept
	return out


static func _put(out: Dictionary, kind: String, x: float, y: float, z: float, yaw: float, s: float, sy: float, tint: Color, rnd: float) -> void:
	if not out.has(kind):
		out[kind] = PackedFloat32Array()
	var c := cos(yaw) * s
	var q := sin(yaw) * s
	out[kind].append_array(PackedFloat32Array([c, 0.0, q, x, 0.0, sy, 0.0, y, -q, 0.0, c, z, tint.r, tint.g, tint.b, rnd]))


## The habitat of a ground material: "" for nothing grows here.
static func habitat(mat: int, river: float) -> String:
	# (if and elif: a `match` on named constants is open to the first-run race of worker threads.)
	if mat == F.Mat.MEADOW:
		return "open"
	elif mat == F.Mat.LUSH:
		return "lush"
	elif mat == F.Mat.DRY:
		return "dry"
	elif mat == F.Mat.VERGE:
		return "verge"
	elif mat == F.Mat.FOREST or mat == F.Mat.MOSS:
		return "forest"
	elif mat == F.Mat.SAND or mat == F.Mat.GRAVEL or mat == F.Mat.SILT or mat == F.Mat.MUD:
		return "shore" if river < 3.6 else "bare"
	elif mat == F.Mat.ROCK or mat == F.Mat.SCREE:
		return "rock"
	elif mat == F.Mat.STUBBLE:
		return "wheat"
	elif mat == F.Mat.SOIL:
		return "crop"
	return ""


## The small life of a cell: homes on the ground, by the biome's `air` numbers (how many a cell, in the open and under
## trees), thick in glades and round the set pieces that draw it.
func _air(out: Dictionary, c: Vector2i, fld: F, subs: Array, pieces: Array) -> void:
	var sub: Array = subs[5]
	var air: Dictionary = (sub[0] as Dictionary).get("air", {})
	var ox := float(c.x) * CELL
	var oz := float(c.y) * CELL
	var glade := float(sub[6])
	var under := habitat(fld.mat_at(ox + 4.0, oz + 4.0), 99.0) == "forest"
	for it2: Dictionary in pieces:
		# Fish turn in a pool; they belong to the cell its middle lies in.
		var pp: Vector2 = it2["pos"]
		if String(it2["kind"]) == "pool" and int(floor(pp.x / CELL)) == c.x and int(floor(pp.y / CELL)) == c.y:
			for f in 4:
				var fu := NatureDesign.h2(int(it2["key"]), f, seed_val + 9700)
				_put(out, "fly_fish", pp.x, fld.surface_at(pp.x, pp.y) + 0.062, pp.y, 0.0, lerpf(0.7, 1.3, fu), 1.0, Color(NatureDesign.h2(int(it2["key"]), f, 5), 0.0, lerpf(0.8, 1.9, NatureDesign.h2(int(it2["key"]), f, 9))), fu)
	var mx := ox + 4.0
	var mz := oz + 4.0
	if under and _nature.stand(mx, mz) > 0.3:
		var gap := _nature.glade_edge(mx, mz) < 5.0 or _nature.path_dist(mx, mz) < 5.0
		for h in (3 if gap else 1):
			var hu := NatureDesign.h2(c.x * 3 + h, c.y, seed_val + 9750)
			if hu < (0.75 if gap else 0.30):
				var hx := ox + NatureDesign.h2(c.x * 3 + h, c.y, seed_val + 9751) * CELL
				var hz := oz + NatureDesign.h2(c.x * 3 + h, c.y, seed_val + 9752) * CELL
				_put(out, SHAFT, hx, fld.surface_at(hx, hz), hz, 0.0, 1.0, 1.0, Color(lerpf(0.5, 1.9, NatureDesign.h2(c.x * 3 + h, c.y, seed_val + 9753)), lerpf(8.0, 13.0, hu), lerpf(0.45, 1.0, NatureDesign.h2(c.x * 3 + h, c.y, seed_val + 9754))), hu)
	for k in FLIERS.size():
		var e: Array = air.get(FLIERS[k].substr(4), [])
		var want := (float(e[1] if under else e[0]) * (1.0 + 1.6 * glade)) if e.size() > 1 else 0.0
		for it: Dictionary in pieces:
			want += float((PIECE_AIR.get(it["kind"], {}) as Dictionary).get(k, 0.0))
		if want <= 0.0:
			continue
		var count := int(want) + (1 if NatureDesign.h2(c.x, c.y, seed_val + 9500 + k) < fposmod(want, 1.0) else 0)
		for i in mini(count, 14):
			var s := seed_val + 9520 + k * 31 + i * 5
			var x := ox + NatureDesign.h2(c.x, c.y, s) * CELL
			var z := oz + NatureDesign.h2(c.x, c.y, s + 1) * CELL
			var u := NatureDesign.h2(c.x, c.y, s + 2)
			var form: Array = AIR_FORM[k]
			_put(out, FLIERS[k], x, fld.surface_at(x, z), z, 0.0, lerpf(0.8, 1.25, u), lerpf(0.8, 1.25, u),
				Color(NatureDesign.h2(c.x, c.y, s + 3), lerpf(float(form[0]), float(form[1]), NatureDesign.h2(c.x, c.y, s + 4)), float(form[2])), u)


## Whether a cell is drawn as a slope, and the height (cells) of one that stands: its own, or a crag's rim's (VoxelTerrainField.hang_at).
static func _slopes(fld: F, ci: int, cj: int) -> bool:
	return fld.cell_bends(ci, cj) and fld.hang_at(ci, cj) == F.NO_HANG


static func _stands(fld: F, ci: int, cj: int) -> int:
	return fld.hang_at(ci, cj) if fld.cell_bends(ci, cj) else fld.cell_h(ci, cj)


## (ground 4) Whether this cell lies on the falls' cliff of grown rock (FallsRock).
static func _by_grown_rock(fld: F, ci: int, cj: int) -> bool:
	return fld.land_rev >= F.SPRAY_REV and F.grown_cliff and not (fld is RegionPageField) \
			and absf(fld.x0 + (float(ci) + 0.5) * 0.25 - F.CLIFF_C.x) < F.CLIFF_HALF.x and absf(fld.z0 + (float(cj) + 0.5) * 0.25 - F.CLIFF_C.y) < F.CLIFF_HALF.y


## Whether the turf of that cliff ends at this side of the cell, against bare rock in the same slope: without a step there is no lip, and the
## grass stopped at the stone in a clean line.
static func turf_ends(fld: F, ci: int, cj: int, d: Vector2i) -> bool:
	return _slopes(fld, ci, cj) and _slopes(fld, ci + d.x, cj + d.y) and habitat(fld.cell_m(ci, cj) >> 2, 99.0) in ["open", "lush", "dry", "verge", "forest"] \
			and (fld.cell_m(ci + d.x, cj + d.y) >> 2) in [F.Mat.ROCK, F.Mat.WET]


## Turf, moss and roots over every step the ground makes in earth: the lip of a terrace is grown over, not cut. One hanging at
## a lip, turned to the drop and as long as it is high; a fern now and then at its foot.
func _lips(out: Dictionary, c: Vector2i, fld: F, rects: Array, circles: Array, bare: Array, look: RegionBiomeLook, home: bool) -> void:
	const Q := 0.25
	var m := int(CELL / Q)
	var ci0 := int(round((float(c.x) * CELL - fld.x0) * F.INV_CELL))
	var cj0 := int(round((float(c.y) * CELL - fld.z0) * F.INV_CELL))
	for j in m:
		for i in m:
			var ci := ci0 + i
			var cj := cj0 + j
			var h := fld.cell_h(ci, cj)
			var slopes := _slopes(fld, ci, cj)
			var by_rock := slopes and _by_grown_rock(fld, ci, cj)
			if not by_rock and slopes and _slopes(fld, ci + 1, cj) and _slopes(fld, ci - 1, cj) and _slopes(fld, ci, cj + 1) and _slopes(fld, ci, cj - 1):
				continue                                   # out on the open slope nothing hangs
			if not slopes:
				h = _stands(fld, ci, cj)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var to_rock := by_rock and turf_ends(fld, ci, cj, d)
				if not to_rock and _slopes(fld, ci + d.x, cj + d.y):
					continue                               # the slope begins there, or goes on
				var edge := float(h)
				if slopes:                                 # the slope ends in a cut over ground that stands lower: it hangs from the slope's own rim
					edge = fld.bend_at(float(ci) + 0.5 + 0.5 * float(d.x), float(cj) + 0.5 + 0.5 * float(d.y))
				var drop := int(round(edge - float(_stands(fld, ci + d.x, cj + d.y))))
				# By the falls the bank runs out level with the wet rock, or at the foot of it: no drop, no lip, and the turf ended there in a
				# ruled line. Stones and fern lie over that line (ground 4 and newer: the rock of older journeys has another edge).
				var flush := to_rock or drop < 1 and drop > -24 and slopes and fld.land_rev >= F.SPRAY_REV and not (fld is RegionPageField) and fld.cell_m(ci + d.x, cj + d.y) >> 2 == F.Mat.WET
				if not flush and (drop < (1 if slopes else LIP) or drop > 24):
					continue
				if NatureDesign.h2(ci + c.x * 32 + d.x * 7, cj + c.y * 32 + d.y * 5, seed_val + 9601) > 0.62:
					continue
				var mb := fld.cell_m(ci, cj)
				var x := fld.x0 + (float(ci) + 0.5 + 0.40 * float(d.x)) * Q          # a hand inside the edge: its foot is on its own cell
				var z := fld.z0 + (float(cj) + 0.5 + 0.40 * float(d.y)) * Q
				var hab := habitat(mb >> 2, 99.0)
				if not hab in ["open", "lush", "dry", "verge", "forest"] or fld.road_edge_at(x, z) < 0.25:
					continue
				var ok := bare.is_empty() or not NaturePlaces.in_bare(bare, x, z)
				for rc: Rect2 in rects:
					ok = ok and not rc.grow(0.3).has_point(Vector2(x, z))
				for kc: Vector3 in circles:
					ok = ok and Vector2(x - kc.x, z - kc.y).length() > kc.z + 0.2
				if not ok:
					continue
				var y := edge * Q
				if not wade.is_empty() and _water_over(fld, home, x, z, y) > WET_M:
					continue                               # a step of the bed: nothing hangs under water
				if is_instance_valid(look) and y > look.snow_from and look.snow_at(x, y, z, (mb >> 2) * 4 + 1) > 0.3:
					continue                               # no green fringe hangs out of the snow
				var u := NatureDesign.h2(ci + c.x * 32, cj + c.y * 32, seed_val + 9602)
				var tint := look.ground_colour(x, y, z, mb, false) if is_instance_valid(look) else M.top_color(mb)
				var yaw := atan2(-float(d.y), float(d.x)) + (u - 0.5) * 0.5
				if flush:
					if u < (0.07 if to_rock else 0.45):       # (beside grown rock few: one at every hand's breadth, they lay there like a string of dice)
						var size := lerpf(0.8, 2.1, fposmod(u * 57.0, 1.0))
						if to_rock and not wade.is_empty() and _water_over(fld, home, x, z, y - 0.12 * size) > WET_M:
							continue                           # sunk so far it would lie in the pool
						var tone := M.top_color(int(F.Mat.ROCK if to_rock else F.Mat.WET) * 4 + int(u * 7.0))
						_put(out, "rim_stones", x, y - (0.12 * size if to_rock else 0.0), z, yaw, size, size, tone.darkened(0.42) if to_rock else tone, u)      # (sunk in the turf and as dark as the wall: they lay there like boxes)
					elif u < (0.42 if to_rock else 0.62):
						_put(out, "fern", x, y, z, u * 60.0, lerpf(0.6, 1.1, u), lerpf(0.6, 1.1, u), tint, u)
					else:
						_put(out, "hang_wood" if hab == "forest" else "hang", x, y, z, yaw, lerpf(0.9, 1.3, u), 0.6, tint, u)
					continue
				_put(out, "hang_wood" if hab == "forest" or (drop > 3 and u > 0.5) else "hang", x, y, z, yaw, lerpf(0.85, 1.25, u), clampf(float(drop) * Q / 0.5, 0.55, 2.2), tint, u)
				if slopes and u > 0.86 or drop >= 3 and u > 0.95:      # a stone or three in the rim, or the cut lies on the bank like a ruler
					var stone := look.ground_colour(x, y, z, int(F.Mat.ROCK) * 4 + 2, false) if is_instance_valid(look) else M.top_color(int(F.Mat.ROCK) * 4 + 2)
					var big := lerpf(0.8, 1.6, fposmod(u * 57.0, 1.0))
					_put(out, "rim_stones", x, y, z, yaw, big, big, stone, u)
				if drop >= 3 and u < 0.10:
					var fx := x + float(d.x) * 0.3
					var fz := z + float(d.y) * 0.3
					var fy := fld.surface_at(fx, fz)
					if wade.is_empty() or _water_over(fld, home, fx, fz, fy) <= WET_M:
						_put(out, "fern", fx, fy, fz, u * 60.0, lerpf(0.7, 1.1, u * 10.0), lerpf(0.7, 1.1, u * 10.0), tint, u)


## Per style: least and most height over the ground, how far it strays (m).
const AIR_FORM := [[0.5, 1.5, 2.6], [0.4, 0.9, 1.6], [0.6, 1.2, 2.2], [0.8, 2.4, 2.0], [0.5, 2.2, 2.4], [1.0, 3.5, 14.0], [2.5, 6.0, 8.0], [3.0, 7.5, 7.0], [1.0, 2.6, 3.5], [0.8, 3.0, 5.0], [0.0, 0.0, 0.7], [0.0, 0.0, 1.5], [1.6, 4.2, 9.0]]
## What a set piece draws, by style, for each cell within some 9 m of it.
const PIECE_AIR := {"hives": {1: 7.0, 0: 1.0}, "orchard": {1: 2.0, 0: 1.5, 6: 0.6}, "pool": {2: 1.6, 4: 2.5, 10: 0.9}, "brook": {2: 1.2, 4: 1.8, 0: 0.6, 10: 0.5}, "blossom_ring": {6: 7.0, 1: 1.5, 0: 1.5, 4: 2.0},
	"glow_ring": {8: 1.8, 4: 3.0, 3: 1.0}, "standing_stones": {8: 0.7, 4: 1.2}, "burnt": {9: 1.4}, "shrine": {4: 1.0, 0: 1.0}, "old_tree": {4: 1.6, 7: 1.2, 0: 0.8}, "mushroom_ring": {4: 1.6, 5: 0.8}, "dolmen": {8: 0.6}}


## How much grows at (x, z) in a land of dunes: all of it where the ground lies lower than round about, nothing on a crest.
static func _hollow(design: RegionDesign, x: float, z: float) -> float:
	const R := 16.0
	var hs := design.design_heights(PackedFloat64Array([x, x + R, x - R, x, x]), PackedFloat64Array([z, z, z, z + R, z - R]))
	return clampf(((hs[1] + hs[2] + hs[3] + hs[4]) * 0.25 - hs[0]) / 0.5 + 0.25, 0.02, 1.0)


const WET_M := 0.05                   # water no deeper than this over a foot is a wet foot
const SHOW_M := 0.3                   # so much of a plant that stands in water is seen over it, at the least
const STRETCH := 1.55                 # ... and no plant grows taller than this for it

## Metres of drawn water over the ground at (x, z), `y` high: the rule the water's own mesh is made by (RegionWater).
func _water_over(fld: F, home: bool, x: float, z: float, y: float) -> float:
	if fld is RegionPageField:
		var pf := fld as RegionPageField
		var w := pf.water_at(x, z)
		if w < -999.0 or RegionPager.Water.top(pf, floori((x - pf.x0) * 2.0), floori((z - pf.z0) * 2.0)) < -999.0:
			return 0.0
		w = RegionPager.Water.drawn(pf.landscape as RegionDesign, x, z, w)      # (over a riffle the sheet slopes from level to level)
		return w - y if w - y >= WET_M else 0.0
	var top := fld.water_level
	if home and is_instance_valid(region) and not region.design.bel_reach.is_empty():
		top = maxf(top, RegionPager.Water.reach_top(region.design, fld, floori((x - fld.x0) * 2.0), floori((z - fld.z0) * 2.0)))
	# (Ground 4: above the falls the sheet lies wider than its channel, over whatever is lower.)
	if home and fld.land_rev >= F.SPRAY_REV and z >= VoxelOverworld.UPPER_FOOT_Z and z < VoxelOverworld.FALLS_TOP_Z + 1.0 and absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < LIP_M:
		top = maxf(top, VoxelOverworld.UPPER_WATER_Y)
	return maxf(top - y, 0.0)


var _walls: Array = []
var _walls_id := 0
var _walls_lock := Mutex.new()
const WEED_M := 0.42                  # a weed so often along a wall, where they stand at all
const LIP_M := 17.0                   # so far to either side of the falls' middle
var afloat := {}              # kind -> [least and most water under it (m), chance inside its patch, how rare patches are 0..1, true: in running water, false: in still]
var _flow_home: WaterFlow = null
var _wades := 0.0             # the deepest any of them stands (m)
const STILL := 0.12                   # water no faster than this (m/s) lets a lily's leaves lie
const SWIFT := 1.1                    # ... and faster than this it tears out what roots in it

## What floats on the water at (x, z), `deep` over its bed: {kind, yaw}, or {} for open water. Only where the land's shores bear cattails:
## no lilies on a glacier's melt. In running water a plant trails down the current.
func _floats(shore: Array, home: bool, x: float, z: float, deep: float, u: float) -> Dictionary:
	var bears := false
	for e: Array in shore:
		var nm: String = e[0]
		bears = bears or nm == "cattail"
	if not bears or (home and _winter):
		return {}
	var fl: WaterFlow = _flow_home if home else (region.water_flow if is_instance_valid(region) else null)
	var way := fl.at(x, z) if is_instance_valid(fl) else Vector2.ZERO
	var fast := way.length()
	var salt := 0
	for kind: String in afloat:
		salt += 17
		var can: Array = afloat[kind]
		if deep < float(can[0]) or deep > float(can[1]) or (fast < STILL or fast > SWIFT if bool(can[4]) else fast >= STILL):
			continue
		var patch := VLB._vnoise(x * 0.10 + float(salt), z * 0.10 - float(salt), seed_val + 9700 + salt)
		if u < float(can[2]) * smoothstep(float(can[3]), float(can[3]) + 0.14, patch):
			return {"kind": kind, "yaw": atan2(way.x, way.y) if bool(can[4]) else u * 700.0}
	return {}


## The houses of the country as they stand (RegionSites.own_ground), each with its door: worked out once a country, for whichever cell asks first.
func _houses_of(design: RegionDesign) -> Array:
	_walls_lock.lock()
	if _walls_id != design.get_instance_id():
		var all: Array = []
		var doors: Array = []
		for rec: Dictionary in design.settlement_recs:
			doors.append_array(rec["buildings"])
		for st: Dictionary in design.sites:
			for r: Rect2 in RegionSites.own_ground(st):
				var mid := r.get_center()
				var door := Vector2.INF
				var least := 6.0
				for h: Dictionary in doors:
					var far := (h["pos"] as Vector2).distance_to(mid)
					if far < least:
						least = far
						door = h["door"]
				all.append({"pos": mid, "half": r.size * 0.5, "door": door})
		_walls = all
		_walls_id = design.get_instance_id()
	var out := _walls
	_walls_lock.unlock()
	return out


## Nettles, docks and foxgloves along the houses' walls, where no scythe comes: two kinds a house, in patches, none before a door or on a way.
func _weeds(out: Dictionary, rect: Rect2, design: RegionDesign, fld: F, circles: Array, look: RegionBiomeLook) -> void:
	var by: Dictionary = _data.get("walls", {})
	var middle := rect.get_center()
	var houses := _houses_of(design)
	var near := houses.filter(func(h: Dictionary) -> bool: return (h["pos"] as Vector2).distance_to(middle) < (h["half"] as Vector2).length() + 8.0)
	if not near.is_empty():
		for h: Dictionary in near:
			var mid: Vector2 = h["pos"]
			var half: Vector2 = h["half"]
			var b := design.biome_pick(mid.x, mid.y, 5)
			var kinds: Array = by.get(String(design.biome_ids[b]) if b >= 0 else "", [])
			if kinds.is_empty():
				continue
			var s := seed_val + 9900
			var hx := int(mid.x * 2.0)
			var hz := int(mid.y * 2.0)
			var one := int(NatureDesign.h2(hx, hz, s) * 0.999 * float(kinds.size()))
			var two := (one + 1 + int(NatureDesign.h2(hx, hz, s + 1) * 0.999 * float(kinds.size() - 1))) % kinds.size()
			for q in int(4.0 * (half.x + half.y) / WEED_M):
				var t := (float(q) + NatureDesign.h2(q, hx + hz * 7, s + 2)) * WEED_M
				var out_m := 0.2 + 0.4 * NatureDesign.h2(q, hx + hz * 7, s + 3)
				var l := Vector2(-half.x + t, -half.y - out_m)
				if t > half.x * 4.0 + half.y * 2.0:
					l = Vector2(-half.x - out_m, -half.y + t - half.x * 4.0 - half.y * 2.0)
				elif t > half.x * 2.0 + half.y * 2.0:
					l = Vector2(-half.x + t - half.x * 2.0 - half.y * 2.0, half.y + out_m)
				elif t > half.x * 2.0:
					l = Vector2(half.x + out_m, -half.y + t - half.x * 2.0)
				var p := mid + l
				if not rect.has_point(p) or VLB._vnoise(p.x * 0.45, p.y * 0.45, s) < 0.5 or p.distance_to(h["door"]) < 1.5:
					continue
				var mb := fld.cell_m(int(floor((p.x - fld.x0) * F.INV_CELL)), int(floor((p.y - fld.z0) * F.INV_CELL)))
				var mat := mb >> 2
				if not (mat == F.Mat.MEADOW or mat == F.Mat.LUSH or mat == F.Mat.DRY or mat == F.Mat.FOREST or mat == F.Mat.SOIL) or fld.road_edge_at(p.x, p.y) < 0.4:
					continue
				var y := fld.surface_at(p.x, p.y)
				if is_instance_valid(look) and y > look.snow_from and look.snow_at(p.x, y, p.y, mb | 1) > 0.3:
					continue
				if _water_over(fld, false, p.x, p.y, y) > 0.0 or circles.any(func(k: Vector3) -> bool: return Vector2(k.x, k.y).distance_to(p) < k.z):
					continue
				if near.any(func(o: Dictionary) -> bool: return not is_same(o, h) and Rect2((o["pos"] as Vector2) - (o["half"] as Vector2), (o["half"] as Vector2) * 2.0).grow(0.05).has_point(p)):
					continue                                         # a neighbour's wall
				var u := NatureDesign.h2(q, hx + hz * 7, s + 4)
				var big := lerpf(0.75, 1.25, u)
				_put(out, String(kinds[one if VLB._vnoise(p.x * 0.3 + 9.0, p.y * 0.3, s + 5) < 0.5 else two]), p.x, y, p.y, u * 700.0, big, big, Color.WHITE, u)


## The plants of one cell for one ring: {kind: buffer}. `home`: the ground is Belorgard's own.
func cell_plants(ring: String, c: Vector2i, fld: F, home: bool, k: float, trees := PackedVector3Array()) -> Dictionary:
	var out := {}
	var ox := float(c.x) * CELL
	var oz := float(c.y) * CELL
	var rect := Rect2(ox, oz, CELL, CELL)
	var rects: Array = []
	var circles: Array = []
	var src: Array = []
	var held: Array = []                               # ... the sites' own of them, and no scarecrow's
	if home:
		src = [overworld.keep_rects, overworld.keep_clear]
	elif is_instance_valid(region):
		var ko: Array = RegionSites.keep_outs(region.design.grounds(), rect)
		held = ko[1]
		var clear: Array = (ko[1] as Array).duplicate()
		if is_instance_valid(region.roadside):
			clear.append_array(region.roadside.keep_clear(rect))
		for jt: Dictionary in region.design.jetties:            # a boat goes in and out there: no reeds about a jetty's head
			if (jt["pos"] as Vector2).distance_to(rect.get_center()) < CELL + 12.0:
				var jl := float(jt["half_len"])
				var jk := -jl
				while jk <= jl + 2.0:
					var jp: Vector2 = (jt["pos"] as Vector2) + (jt["dir"] as Vector2) * jk
					clear.append(Vector3(jp.x, jp.y, 2.7))
					jk += 1.5
		src = [ko[0], clear]
	var near := rect.grow(2.0)
	for rc: Rect2 in src[0]:
		if near.intersects(rc):
			rects.append(rc)
	var let_near: Array = []
	var let: Dictionary = _grass_to if home else {}      # a wild place keeps the trees off; the grass comes up to it (ValleySight)
	var shelf := home and not (fld is RegionPageField)
	for kc: Vector3 in src[1]:
		if shelf and fld.shelf_grows(kc.x, kc.y):
			continue                                     # the shelf before the falls: no trees in the view of them, but grass
		var kg := Vector3(kc.x, kc.y, float(let.get(kc, kc.z)))
		if near.grow(kg.z).has_point(Vector2(kg.x, kg.y)):
			circles.append(kg)
		if let.has(kc) and near.grow(kg.z + RISE_M).has_point(Vector2(kg.x, kg.y)):
			let_near.append(kg)
	var bare: Array = region.places.bare(rect) if not home and is_instance_valid(region) and is_instance_valid(region.places) else []
	var own := OwnGround.near(rect.grow(6.0))          # the smooth ground of a place: the grass comes up on it as beside it
	var others := rects if own.is_empty() else rects.filter(func(q: Rect2) -> bool:      # the ground held for what is no place with a map of its own
		return not own.any(func(g: OwnGround) -> bool: return not g.gap.is_empty() and q.has_point(g.mid)))
	# Before a place one stops and looks: trees keep off that round too, but it is meadow like the rest, only shorter where he stands.
	var yards: Array = [] if home or own.is_empty() else circles.filter(func(q: Vector3) -> bool:
		return held.has(q) and own.any(func(g: OwnGround) -> bool: return not g.gap.is_empty() and g.rect().grow(OwnGround.KEPT_M + 3.0).has_point(Vector2(q.x, q.y))))
	var stops: Array = circles if yards.is_empty() else circles.filter(func(q: Vector3) -> bool: return not yards.has(q))
	var s := seed_val
	var step := {"near": 0.36, "mid": 0.72, "far": 0.80}[ring] as float / sqrt(clampf(k, 0.12, 2.4))
	var n := int(ceil(CELL / step))
	step = CELL / float(n)
	var design: RegionDesign = region.design if is_instance_valid(region) else null
	var look: RegionBiomeLook = region.look if is_instance_valid(region) and (not home or _climate) else null
	if home and _climate and not is_instance_valid(look) and overworld.has_method(&"home_look"):
		look = overworld.call(&"home_look")              # the country is closed: Belorgard's climate has a table of its own
	var snowy := is_instance_valid(look) and look.snow_from < INF
	var ringed := 1 if ring == "near" else (2 if ring == "mid" else 3)
	var graves: Array = Burial.fields(design, rect.grow(4.0)) if not home else []
	var subs: Array = []                               # per 2 m square: [habitats of its biome, height wave, path, tints by material]
	subs.resize(16)
	for sj in 4:
		for si in 4:
			var sx := ox + (float(si) + 0.5) * 2.0
			var sz := oz + (float(sj) + 0.5) * 2.0
			var id := _basin
			if not home and is_instance_valid(design):
				var b := design.biome_pick(sx, sz, 5)
				id = String(design.biome_ids[b]) if b >= 0 else ""
			var hb: Dictionary = _habitats.get(id, _habitats[""])
			if not home:
				var md := _nature.mood(sx, sz)
				var mu := NatureDesign.h2(int(sx), int(sz), s + 9005)      # patches interfinger with the biome's own
				if mu < md.x * 0.85 and _fey.has(id):
					hb = _habitats["~fey"]
				elif mu < md.y * 0.85 and _stark.has(id):
					hb = _habitats["~stark"]
			var wave := VLB._vnoise(sx * 0.085 + 4.0, sz * 0.085 - 2.0, s + 9001)
			# Belorgard's woods have the country's own paths, glades and stands where they lie clear of the town.
			var wild := not home or (is_instance_valid(overworld.home_flora) and Vector2(sx, sz).length() > F.TOWN_R + 24.0)
			var path := _nature.path_dist(sx, sz) if wild else 99.0
			var glade := clampf(1.0 - _nature.glade_edge(sx, sz) / 3.0, 0.0, 1.0) if wild else 0.0
			subs[sj * 4 + si] = [hb, wave, path, {}, {}, VLB._vnoise(sx * 0.03 - 7.0, sz * 0.03 + 9.0, s + 9003), glade, _nature.stand(sx, sz) if wild else 0.0,
				_hollow(design, sx, sz) if bool(hb.get("hollows", false)) and is_instance_valid(design) else 1.0,
				Burial.at(graves, Vector2(sx, sz)) if not graves.is_empty() else Vector2(INF, 0.0),
				0.04 + 0.96 * smoothstep(0.30, 0.62, _hollow(design, sx, sz)) if not (hb["wash"] as Array).is_empty() and is_instance_valid(design) else 1.0]
	# Round houses the geese and the goats keep the grass down, and only what thrives there flowers: a village is where a
	# view has the most to draw already, and each kind of plant is a draw.
	var grazed := false
	var village := false
	if not home and is_instance_valid(design):
		for rec: Dictionary in design.settlement_recs:
			var ds := (rec["pos"] as Vector2).distance_to(rect.get_center()) - float(rec.get("radius", 40.0))
			grazed = grazed or ds < 6.0
			village = village or ds < 36.0
	elif home:
		grazed = rect.get_center().length() < F.TOWN_R + 6.0
		village = rect.get_center().length() < F.TOWN_R + 36.0
	if ring == "mid" and village and not home and design.country_rev >= RegionSwitch.GROUNDED:
		_weeds(out, rect, design, fld, circles, look if snowy else null)
	if ring == "mid" and not village:
		_air(out, c, fld, subs, region.places.items_in(rect.grow(9.0)) if not home and is_instance_valid(region) and is_instance_valid(region.places) else [])
	# Beasts and people keep the grass short about a set piece, so it stands clear of the sward.
	var trodden: Array = []
	if not home and is_instance_valid(region) and is_instance_valid(region.places) and ring != "mid":
		for it: Dictionary in region.places.items_in(rect.grow(9.0)):
			trodden.append(Vector3((it["pos"] as Vector2).x, (it["pos"] as Vector2).y, float(it["radius"]) + 1.0))
	if ring == "mid":
		_lips(out, c, fld, rects, circles, bare, look, home)
		if home and is_instance_valid(overworld):
			for g: Array in overworld.falls_growth:          # what holds on to the rock beside the falls (FallsRock._growth)
				if rect.has_point(Vector2(g[1], g[3])) and not (snowy and look.snow_at(g[1], g[2], g[3], F.Mat.ROCK * 4 + 2) > 0.3):
					var of: int = (F.Mat.LUSH if float(g[7]) < 0.5 else F.Mat.FOREST) * 4 + int(float(g[7]) * 3.9)
					_put(out, g[0], g[1], g[2], g[3], g[4], g[5], g[6], look.ground_colour(g[1], g[2], g[3], of, false) if is_instance_valid(look) else M.top_color(of), g[7])
	var quartered := not home and is_instance_valid(region) and (Quarter.tool_on or region.design.country_rev >= RegionSwitch.QUARTERED)
	var gx0 := c.x * n
	var gz0 := c.y * n
	var wet := false
	for q in 25:
		var wx := ox + float(q % 5) * 0.25 * CELL
		var wz := oz + floorf(float(q) / 5.0) * 0.25 * CELL
		if not wet and _water_over(fld, home, wx, wz, fld.surface_at(wx, wz)) > 0.0:
			wet = true
	for j in n:
		for i in n:
			var gi := gx0 + i
			var gj := gz0 + j
			var sal := s + 9100 + ringed * 41
			var x := ox + (float(i) + 0.08 + 0.84 * NatureDesign.h2(gi, gj, sal)) * step
			var z := oz + (float(j) + 0.08 + 0.84 * NatureDesign.h2(gi, gj, sal + 1)) * step
			var mb := fld.cell_m(int(floor((x - fld.x0) * F.INV_CELL)), int(floor((z - fld.z0) * F.INV_CELL)))
			var mat := mb >> 2
			var skin := OwnGround.GONE
			var gap := -1.0                                     # how far from what stands in a place, and from its ways
			for og: OwnGround in own:
				gap = maxf(gap, og.world_gap(x, z))
				if og.world_held(x, z):
					mb = -1
					break
				var oy := og.world_y(x, z)
				if oy > skin:
					skin = oy
					mat = og.world_mat(x, z)
					mb = mat * 4 + 1
			if mb < 0:                                          # the body itself stands there
				continue
			# Under deep water nothing of the carpet grows: there leaves lie on it, or nothing.
			if wet and not wade.is_empty() and skin <= OwnGround.GONE:
				var under := _water_over(fld, home, x, z, fld.surface_at(x, z))
				if under > 0.12 and ring == "mid" and not village:
					var fits := _floats((subs[mini(int((z - oz) * 0.5), 3) * 4 + mini(int((x - ox) * 0.5), 3)][0] as Dictionary)["shore"], home, x, z, under, NatureDesign.h2(gi, gj, sal + 13))
					if not fits.is_empty():
						if not circles.any(func(q: Vector3) -> bool: return Vector2(x - q.x, z - q.y).length() < q.z + 0.6) and not rects.any(func(q: Rect2) -> bool: return q.grow(0.6).has_point(Vector2(x, z))):
							var big := lerpf(0.75, 1.3, NatureDesign.h2(gi, gj, sal + 4))
							_put(out, fits["kind"], x, fld.surface_at(x, z) + under + 0.038, z, fits["yaw"], big, big, Color.WHITE, NatureDesign.h2(gi, gj, sal + 2))
						continue
				if under > _wades:
					continue
			var road := fld.road_edge_at(x, z)
			# (Turf laid over a road's bed, as beside the stone bridge, bears grass like any other.)
			if road < 0.25 and (mat != F.Mat.VERGE or ring == "mid") and not (road < -0.3 and (mat == F.Mat.LUSH or mat == F.Mat.MEADOW or mat == F.Mat.DRY)):
				continue
			var river := fld.river_edge_at(x, z)
			var hab := habitat(mat, river)
			var sown := false                          # ridge and furrow in a country of quarters: corn stands close, its field's own discs do not keep it off
			if quartered and (mat == F.Mat.SILT or mat == F.Mat.SOIL) and fld.cell_r(int(floor((x - fld.x0) * F.INV_CELL)), int(floor((z - fld.z0) * F.INV_CELL))) == F.LIES_WAY:
				sown = true
				hab = "wheat" if mat == F.Mat.SILT else "crop"
			if hab == "":
				# The wet rim of a stream bears nothing green, but its stones and roots lie there.
				if ring == "mid" and mat == F.Mat.WET and by_banks and river < WATERLINE_M and river > -1.2:
					_on_bank(out, "edge", fld, home, x, z, 0.0, float((subs[mini(int((z - oz) * 0.5), 3) * 4 + mini(int((x - ox) * 0.5), 3)] as Array)[7]) > 0.25, look, mb, gi, gj, sal, rects, circles, bare, snowy)
				continue
			if home and (maxf(fld.height_at(x, z), skin) < fld.water_level + 0.04 or (river < 0.0 and z < ValleyLandscapeBuilder.FALLS_LIP_Z)):      # (above the falls the open country's river runs in its bed)
				continue
			var sub: Array = subs[mini(int((z - oz) * 0.5), 3) * 4 + mini(int((x - ox) * 0.5), 3)]
			if float(sub[8]) < 1.0 and hab != "shore" and NatureDesign.h2(gi, gj, sal + 9) > float(sub[8]):
				continue
			var hb2: Dictionary = sub[0]
			var g: Dictionary = hb2["grass"]
			# A stream cuts the wood open: its banks have the light, whatever stands above them.
			var bank := bank_at(river, mat)
			var shut := float(sub[7]) * (1.0 - bank)
			var rnd := NatureDesign.h2(gi, gj, sal + 2)
			var roll := NatureDesign.h2(gi, gj, sal + 3)
			var kind := ""
			var sc := 1.0
			var sy := 1.0
			var wave2 := float(sub[1])
			var path2 := float(sub[2])
			if hab == "wheat" or hab == "crop":
				if ring != "mid" or roll > 0.93:
					continue
				kind = String(((_data.get("fields", {}) as Dictionary).get(_basin, {}) as Dictionary).get(hab, hab)) if home else hab
			elif ring == "mid":
				if by_banks and river < WATERLINE_M and (bank > 0.0 or hab == "shore"):
					var wood := hab == "forest" or float(sub[7]) > 0.25
					if _on_bank(out, "edge", fld, home, x, z, bank, wood, look, mb, gi, gj, sal, rects, circles, bare, snowy):
						continue
				if bank > 0.0 and river < WATERLINE_M:
					hab = "shore"
				var list: Array = hb2[hab]
				# Each plant grows in drifts of its own; where drifts meet they mingle.
				var acc := 0.0
				var ps: Dictionary = sub[4]
				if not ps.has(hab):
					var lp := PackedFloat32Array()
					for e: Array in list:
						var w := VLB._vnoise(x * float(e[2]) * 1.9 + float(e[4]) * 7.3, z * float(e[2]) * 1.9 - float(e[4]) * 3.1, s + 9200 + int(e[4]))
						lp.append(float(e[1]) * smoothstep(float(e[3]), float(e[3]) + 0.16, w) * (float(sub[10]) if (hb2["wash"] as Array).has(e[0]) else 1.0))
					ps[hab] = lp
				var lp2: PackedFloat32Array = ps[hab]
				for q in list.size():
					if String((_kinds[list[q][0]] as Array)[4]) != "mid" or (village and not VILLAGE.has(list[q][0])):
						continue
					acc += lp2[q] * (0.62 + 0.45 * float(sub[6]))      # glades are where the flowers are
					if roll < acc:
						kind = list[q][0]
						break
				var tomb: Vector2 = sub[9]
				if tomb.x < 0.6:                                      # the way of the dead is walked and ridden
					continue
				if tomb.y > 0.0 and hab != "shore" and NatureDesign.h2(gi, gj, sal + 11) < 0.55 * tomb.y:
					kind = "asphodel"
				# Where no flower stands on a steep bank, long grass hangs down over it.
				if kind == "" and bank > 0.0 and not (home and _winter):
					_on_bank(out, "slope", fld, home, x, z, bank, false, look, mb, gi, gj, sal, rects, circles, bare, snowy)
				if kind == "" or (home and _winter and not _winter_kinds.has(kind)):
					continue
				if path2 < 0.9 and hab == "forest":
					continue
				sc = lerpf(0.80, 1.30, NatureDesign.h2(gi, gj, sal + 4))
				sy = sc * lerpf(0.9, 1.15, wave2)
			else:
				var fill := float(g["fill"])
				var high := float(g["h"])
				match hab:
					"forest": fill *= lerpf((0.34 + 0.50 * float(sub[6])) * lerpf(1.0, 0.45, shut), 1.1, bank)
					"dry": fill *= 0.72; high *= 0.85
					"lush": high *= 1.18
					"rock": fill *= 0.12; high *= 0.7
					"bare": fill *= 0.05; high *= 0.7
					"shore": fill *= 0.30
					"verge": high *= 0.92
				# Lawns the deer keep short and deep swards between them; the trodden way of a path.
				var wide := float(sub[5])
				high *= lerpf(0.62, 1.38, smoothstep(0.25, 0.78, wave2 * 0.6 + wide * 0.4))
				fill *= lerpf(0.72, 1.06, smoothstep(0.18, 0.5, wave2))
				if path2 < 1.3:
					high *= 0.55
					fill *= 0.45 if path2 > 0.5 else 0.18
				var tomb2: Vector2 = sub[9]
				if tomb2.x < 1.0:
					fill *= 0.22 if tomb2.x < 0.0 else 0.6
					high *= 0.45
				elif tomb2.y > 0.0:                                  # it comes up between the stones, and is kept low
					fill = maxf(fill, 0.75)
					high *= 0.7
				if road < 1.4:
					high *= 0.80 if road > 0.25 else 0.45
				if hab == "verge":
					fill = maxf(fill, 0.97)
				if ring == "near" and hab != "rock" and road > 0.25:
					# The litter of the floor lies between the blades.
					var small: Array = hb2[hab]
					var acc2 := 0.0
					var r2 := NatureDesign.h2(gi, gj, sal + 7)
					for e2: Array in small:
						if String((_kinds[e2[0]] as Array)[4]) != "near":
							continue
						acc2 += float(e2[1]) * 0.45 * smoothstep(float(e2[3]) - 0.1, float(e2[3]) + 0.2, 0.5 * wave2 + 0.5 * wide + 0.12)
						if r2 < acc2:
							kind = e2[0]
							break
				if kind == "":
					if roll > fill:
						continue
					var tall := float(g["tall"]) * smoothstep(0.42, 0.72, wide) * 2.0
					var low := grazed
					for tr: Vector3 in trodden:
						low = low or Vector2(x - tr.x, z - tr.y).length() < tr.z
					if low:
						high *= 0.55
						tall = 0.0
					if road < 1.8 or hab == "forest":
						tall *= 0.25 if road < 1.8 else lerpf(0.25, 1.3, bank)
					var is_tall := NatureDesign.h2(gi, gj, sal + 5) < tall
					kind = ("tall" if is_tall else "grass") if ring == "near" else ("tall_far" if is_tall else "grass_far")
					# Fewer tufts stand broader, so a thin preset is still a sward.
					sc = lerpf(0.85, 1.25, NatureDesign.h2(gi, gj, sal + 4)) * clampf(pow(k, -0.38), 0.9, 1.45)
					# Never over a walker's belt: what waits in a meadow can still be seen, and fought.
					sy = minf(sc / clampf(pow(k, -0.38), 0.9, 1.45) * high * lerpf(0.8, 1.2, NatureDesign.h2(gi, gj, sal + 6)), 1.12 if is_tall else 1.45)
				else:
					sc = lerpf(0.75, 1.2, rnd)
					sy = sc
			var ok := true
			for rc2: Rect2 in rects:
				if rc2.grow(0.2).has_point(Vector2(x, z)):
					ok = false
					break
			for kc2: Vector3 in circles:
				if ok and not sown and Vector2(x - kc2.x, z - kc2.y).length() < kc2.z + 0.15:
					ok = false
			var yard := false
			for yc: Vector3 in yards:
				var yd := Vector2(x - yc.x, z - yc.y).length()
				if yd < yc.z + 0.15:
					yard = true
					gap = minf(gap if gap >= 0.0 else 32.0, maxf(yd, 0.8))
			if skin > OwnGround.GONE or gap > 0.3:             # (no trunk stands there, but grass does, lower by the things and the ways)
				ok = not others.any(func(q: Rect2) -> bool: return q.grow(0.2).has_point(Vector2(x, z)))
				if ok and (gap >= 32.0 or yard):               # past the place's own map: whatever else stands there keeps its room
					ok = not stops.any(func(q: Vector3) -> bool: return Vector2(x - q.x, z - q.y).length() < q.z + 0.15)
			# Where the corn is kept off (round a rick, along a gate or a garden) it has been cut: its stubble stands there, and no bare yellow floor.
			if not ok and hab == "wheat" and mat == F.Mat.STUBBLE and not _winter:
				if not rects.any(func(q: Rect2) -> bool: return q.grow(-1.0).has_point(Vector2(x, z))):
					for more2 in 4:
						var bx := x + (NatureDesign.h2(gi, gj, sal + 40 + more2) - 0.5) * step
						var bz := z + (NatureDesign.h2(gi, gj, sal + 44 + more2) - 0.5) * step
						if fld.cell_m(int(floor((bx - fld.x0) * F.INV_CELL)), int(floor((bz - fld.z0) * F.INV_CELL))) >> 2 == F.Mat.STUBBLE:
							_put(out, "stubble", bx, fld.surface_at(bx, bz) - 0.012, bz, NatureDesign.h2(gi, gj, sal + 48 + more2) * TAU, 1.0, lerpf(0.6, 0.95, rnd), STUBBLE_TINT, rnd)
				continue
			if not ok or (skin <= OwnGround.GONE and gap <= 0.3 and not bare.is_empty() and NaturePlaces.in_bare(bare, x, z)):
				continue
			# The foot stands on the lowest ground under it; over a real step the plant keeps back and small.
			var hr := fld.surface_range(x, z, 0.14, 0.14)
			if (gap >= 0.0 or skin > OwnGround.GONE) and gap < 2.0 and ring == "mid" and roll > 0.4 and kind not in ["grass", "tall", "grass_far", "tall_far"]:
				continue                                        # trodden ground bears fewer flowers
			if skin > OwnGround.GONE:
				if skin > hr.x:
					hr = Vector2(skin, skin)
			if hr.y - hr.x > 0.3:
				hr.x = fld.surface_at(x, z)                 # on a terrace's lip it leans out over the edge
				if ring == "mid" and hr.y - hr.x > (0.5 if bank > 0.0 and river < WATERLINE_M else 0.2):      # (what grows at a stream's edge grows on its bank)
					continue
			# In water stands only what grows in water, no deeper than its kind wades (data `wade`) and tall enough to be seen over it.
			var deep := _water_over(fld, home, x, z, hr.x) if not wade.is_empty() else 0.0
			var wades := false                              # it stands in water and is as tall as that asks
			if deep > WET_M:
				var can: Array = wade.get(kind, [])
				if can.is_empty() or deep > float(can[0]):
					continue
				if can.size() > 1:
					wades = true
					sy = maxf(sy, (deep + SHOW_M) / float(can[1]))
					if sy > STRETCH:
						continue
			# Where the ground is white only what stands over snow is seen, and here and there a tuft of straw.
			var straw := false
			if snowy and hr.x > look.snow_from and look.snow_at(x, hr.x, z, mat * 4 + 1) > lerpf(0.25, 0.5, rnd):
				straw = kind.begins_with("grass") or kind.begins_with("tall")
				if not (_winter_kinds.has(kind) or (straw and NatureDesign.h2(gi, gj, sal + 12) < SNOW_TUFTS)):
					continue
			var tints: Dictionary = sub[3]
			# Where a land's lush hollows are a shade in the straw and no lawn (data `mingle`), dry tufts stand all through them.
			var tmat := F.Mat.MEADOW as int if mat == F.Mat.LUSH and NatureDesign.h2(gi, gj, sal + 14) < float(g.get("mingle", 0.0)) else mat
			if not tints.has(tmat):
				var base: Color = M.top_color(tmat * 4 + 1)
				var tc := look.ground_colour(x, hr.x, z, tmat * 4 + 1, false) if is_instance_valid(look) else base
				var tg: Array = g["tint"]
				tints[tmat] = [Color(tc.r * float(tg[0]), tc.g * float(tg[1]), tc.b * float(tg[2])), base]
			var tt: Array = tints[tmat]
			var here := M.top_color(tmat * 4 + (mb & 3))
			var b0: Color = tt[1]
			var t2: Color = tt[0]
			var tint := Color(t2.r * here.r / maxf(b0.r, 0.001), t2.g * here.g / maxf(b0.g, 0.001), t2.b * here.b / maxf(b0.b, 0.001))
			if kind.begins_with("grass") or kind.begins_with("tall"):
				if hab == "forest" or hab == "bare" or hab == "shore" or hab == "rock":
					tint = tint.lerp(Plants.pc("mould", 0), 0.55 * (1.0 - 0.8 * bank))       # green over brown leaf mould, not brown grass
				# No sward is of one green: whole reaches run to straw or to sap, and tuft beside tuft (data `spread`).
				var dryer := float(g.get("spread", 0.16)) * ((float(sub[5]) - 0.5) * 1.6 + (float(sub[1]) - 0.5) * 0.7 + (NatureDesign.h2(gi, gj, sal + 10) - 0.5) * 0.9)
				tint = Color(tint.r * (1.0 + dryer * 1.1), tint.g * (1.0 + dryer * 0.2), tint.b * (1.0 - dryer * 0.7))
				if straw:                                           # (its colour is the ground's, and that is white)
					tint = STRAW * lerpf(0.8, 1.15, rnd)
					sy *= 0.8
			if hab == "forest":                                      # the floor of a shut stand lies in deep shade
				var dim := lerpf(1.0, 0.62, shut)
				tint = Color(tint.r * dim, tint.g * dim, tint.b * dim)
			if not wades and (not bare.is_empty() or not let_near.is_empty()):
				var low := _shorter(bare, let_near, x, z)
				if gap >= 0.0:
					low = lerpf(0.3, 1.0, smoothstep(0.3, 5.0, gap))
				sy *= low
				sc *= lerpf(1.0, low, 0.4)
			var yaw := NatureDesign.h2(gi, gj, sal + 8) * TAU if kind != "wind_ridge" else 0.6 + 0.35 * (NatureDesign.h2(gi, gj, sal + 8) - 0.5) + 0.5 * (float(sub[5]) - 0.5)
			_put(out, kind, x, hr.x - 0.012, z, yaw, sc, sy, tint, rnd)
			if sown and kind == "wheat":                       # no bare floor under it: three more round the first
				for more in 3:
					var mx := x + (NatureDesign.h2(gi, gj, sal + 20 + more) - 0.5) * step
					var mz := z + (NatureDesign.h2(gi, gj, sal + 24 + more) - 0.5) * step
					if fld.cell_m(int(floor((mx - fld.x0) * F.INV_CELL)), int(floor((mz - fld.z0) * F.INV_CELL))) >> 2 == F.Mat.SILT:
						_put(out, kind, mx, fld.surface_at(mx, mz) - 0.012, mz, NatureDesign.h2(gi, gj, sal + 28 + more) * TAU, sc, sy * lerpf(0.85, 1.1, NatureDesign.h2(gi, gj, sal + 32 + more)), tint, rnd)
	if ring == "near" and not home and not _sheds.is_empty():
		_fallen(out, rect, fld, subs, trees, look, rects, circles, bare, snowy)
	return out


const STUBBLE_TINT := Color(1.7, 1.45, 0.95)      # theme-lint: ok (a multiplier on the plant's own colour, as STRAW); in summer's sun it is as yellow as the floor it stands on, not winter's grey
const LEAF_M := 5.5                   # so far from its trunk a tree's leaves are laid

var _sheds: Array = []                # kinds of tree whose leaves lie on the ground (data `sheds`); none in an old journey


## A block's trees have come in: the floor under them is laid anew, where it was laid without them.
func _trees_came(r: Rect2) -> void:
	var g := r.grow(LEAF_M)
	var have: Dictionary = _cells["near"]
	var ri := RINGS.keys().find("near")
	for j in range(floori(g.position.y / CELL), floori(g.end.y / CELL) + 1):
		for i in range(floori(g.position.x / CELL), floori(g.end.x / CELL) + 1):
			if have.has(Vector2i(i, j)) or _busy.has(Vector3i(i, ri, j)):
				_again[Vector3i(i, ri, j)] = true


## Where the leaves lie: in drifts in the lee of each trunk, and strewn thinner the further from it; and along what the design names
## (a settlement's `drifts`: [{a, b, deep, side}], a wall or a way's edge with the side they lie on).
func _fallen(out: Dictionary, rect: Rect2, fld: F, subs: Array, trees: PackedVector3Array, look: RegionBiomeLook, rects: Array, circles: Array, bare: Array, snowy: bool) -> void:
	var lee := 0.6 + 0.9 * (VLB._vnoise(rect.position.x * 0.012, rect.position.y * 0.012, seed_val + 9400) - 0.5)
	for t: Vector3 in trees:
		var kx := int(floor(t.x * 16.0 + 0.5))
		var kz := int(floor(t.y * 16.0 + 0.5))
		var sub: Array = subs[clampi(int((t.y - rect.position.y) * 0.5), 0, 3) * 4 + clampi(int((t.x - rect.position.x) * 0.5), 0, 3)]
		var much := float((sub[0] as Dictionary).get("leaves", 0.0))
		for i in 34:
			var u := NatureDesign.h2(kx + i * 31, kz, 4201)
			if u > much:
				continue
			var v := NatureDesign.h2(kx, kz + i * 31, 4202)
			var w := NatureDesign.h2(kx + i * 17, kz - i * 13, 4203)
			var heap := i < 11
			var a := lee + (v - 0.5) * (2.6 if heap else TAU)
			var d := (0.55 + 2.0 * w * w) * t.z if heap else 0.4 + (LEAF_M - 0.5) * sqrt(w)
			var p := Vector2(t.x, t.y) + Vector2(cos(a), sin(a)) * d
			if rect.has_point(p):
				_leaf_at(out, "leaf_drift" if heap else "litter", p, a + (u / maxf(much, 0.01) - 0.5) * 0.9, lerpf(1.35, 0.7, w) if heap else lerpf(0.9, 1.4, v), fld, look, rects, circles, bare, snowy, v)
	if not is_instance_valid(region):
		return
	for rec: Dictionary in region.design.settlement_recs:
		for dr: Dictionary in rec.get("drifts", []):
			var a2: Vector2 = dr["a"]
			var b2: Vector2 = dr["b"]
			if not Rect2(a2, Vector2.ZERO).expand(b2).grow(2.0).intersects(rect):
				continue
			var along := (b2 - a2).normalized()
			var off := Vector2(-along.y, along.x) * float(dr.get("side", 1.0))
			for i in int(a2.distance_to(b2) / 0.6) + 1:
				var u2 := NatureDesign.h2(int(a2.x * 4.0) + i * 7, int(a2.y * 4.0), 4204)
				var p2 := a2 + along * (float(i) * 0.6 + (u2 - 0.5) * 0.4) + off * float(dr.get("deep", 0.5)) * (0.35 + 0.5 * u2)
				if u2 < 0.82 and rect.has_point(p2):
					_leaf_at(out, "leaf_drift", p2, atan2(off.y, off.x), lerpf(0.7, 1.2, u2), fld, look, rects, circles, bare, snowy, u2)


func _leaf_at(out: Dictionary, kind: String, p: Vector2, to: float, big: float, fld: F, look: RegionBiomeLook, rects: Array, circles: Array, bare: Array, snowy: bool, rnd: float) -> void:
	var mb := fld.cell_m(int(floor((p.x - fld.x0) * F.INV_CELL)), int(floor((p.y - fld.z0) * F.INV_CELL)))
	var hab := habitat(mb >> 2, fld.river_edge_at(p.x, p.y))
	if mb < 0 or hab not in ["forest", "open", "lush", "dry"] or fld.road_edge_at(p.x, p.y) < 0.3:
		return
	for rc: Rect2 in rects:
		if rc.grow(0.5).has_point(p):
			return
	for kc: Vector3 in circles:
		if p.distance_to(Vector2(kc.x, kc.y)) < kc.z + 0.5:
			return
	if not bare.is_empty() and NaturePlaces.in_bare(bare, p.x, p.y):
		return
	var y := fld.surface_at(p.x, p.y)
	var hr := fld.surface_range(p.x, p.y, 0.4, 0.4)
	if hr.y - hr.x > 0.55 or _water_over(fld, false, p.x, p.y, y) > 0.0:
		return
	if snowy and y > look.snow_from and look.snow_at(p.x, y, p.y, mb | 1) > 0.25:
		return
	# It lies on the slope, not level through it: the heap is sheared to the ground's fall.
	var gx := (fld.surface_at(p.x + 0.4, p.y) - fld.surface_at(p.x - 0.4, p.y)) / 0.8
	var gz := (fld.surface_at(p.x, p.y + 0.4) - fld.surface_at(p.x, p.y - 0.4)) / 0.8
	if not out.has(kind):
		out[kind] = PackedFloat32Array()
	var c := cos(-to) * big
	var q := sin(-to) * big
	var row := PackedFloat32Array([c, 0.0, q, p.x, gx * c - gz * q, big, gx * q + gz * c, y - 0.01, -q, 0.0, c, p.y, 1.0, 1.0, 1.0, rnd])
	out[kind].append_array(row)


const BANK_M := Vector2(4.5, 10.0)     # metres from a stream's edge: all its light, none of it
const STEEP := 0.45                   # a bank that falls more than this (m a metre) bears long grass that lies down over it

const WATERLINE_M := 0.9              # so near the water lie its stones and roots, and stands what a shore bears

static var by_banks := true           # a test alone turns it off, to see its row go red

static func bank_at(river: float, mat: int) -> float:
	if not by_banks or river >= BANK_M.y or not (mat == F.Mat.FOREST or mat == F.Mat.MOSS or mat == F.Mat.MEADOW or mat == F.Mat.LUSH or mat == F.Mat.DRY):
		return 0.0
	return 1.0 - smoothstep(BANK_M.x, BANK_M.y, river)


## What a stream's green bank bears of its own. `where` "edge": stones and washed roots along the waterline; "slope": long grass that
## hangs down where it is steep. True: this spot is taken.
func _on_bank(out: Dictionary, where: String, fld: F, home: bool, x: float, z: float, bank: float, wood: bool, look: RegionBiomeLook, mb: int, gi: int, gj: int, sal: int,
		rects: Array, circles: Array, bare: Array, snowy: bool) -> bool:
	var u := NatureDesign.h2(gi, gj, sal + 21)
	if u > (0.34 if where == "edge" else 0.7 * bank):
		return false
	var fall := Vector2(fld.surface_at(x - 0.4, z) - fld.surface_at(x + 0.4, z), fld.surface_at(x, z - 0.4) - fld.surface_at(x, z + 0.4)) / 0.8      # the way down
	var steep := fall.length()
	var kind := ""
	if where == "slope":
		kind = "bank_grass" if steep > STEEP and steep < 2.4 else ""
	elif u < 0.20:
		kind = "bank_stones"
	elif wood and steep > 0.2:
		kind = "bank_roots"
	if kind == "":
		return false
	for rc: Rect2 in rects:
		if rc.grow(0.3).has_point(Vector2(x, z)):
			return false
	for kc: Vector3 in circles:
		if Vector2(x - kc.x, z - kc.y).length() < kc.z + 0.2:
			return false
	if not bare.is_empty() and NaturePlaces.in_bare(bare, x, z):
		return false
	var y := fld.surface_at(x, z)
	var deep := _water_over(fld, home, x, z, y)
	if deep > WET_M and (kind == "bank_grass" or deep > float((wade.get(kind, [0.0]) as Array)[0])):
		return false
	if snowy and y > look.snow_from and look.snow_at(x, y, z, mb | 1) > 0.3:
		return false
	var tint := look.ground_colour(x, y, z, mb, false) if is_instance_valid(look) else M.top_color(mb)
	var v := NatureDesign.h2(gi, gj, sal + 22)
	tint = Color(tint.r * lerpf(0.9, 1.16, v), tint.g * lerpf(0.95, 1.08, v), tint.b * lerpf(1.0, 0.85, v))
	var down := atan2(-fall.y, fall.x) + (v - 0.5) * 0.7
	if kind == "bank_grass":
		_put(out, kind, x, y, z, down, lerpf(0.85, 1.3, v), clampf(steep, 0.6, 1.7) * lerpf(0.9, 1.1, u), tint, v)
	else:
		_put(out, kind, x, y - 0.02, z, down if kind == "bank_roots" else v * TAU, lerpf(0.75, 1.25, v), lerpf(0.75, 1.15, v), tint, v)
	return true


## Round a place nothing stands high: short by its edge, longer by and by, the land's own height RISE_M off (QA AUDIT_8, the lead's
## one rule for home and country: no shaven disc, no edge, and nothing small drowns).
const RISE_M := 5.0
const SHORT := 0.32

static func _shorter(bare: Array, circles: Array, x: float, z: float) -> float:
	var d := RISE_M
	for b: Array in bare:
		var q := Vector3(x - (b[0] as Vector2).x, 0.0, z - (b[0] as Vector2).y).rotated(Vector3.UP, -float(b[1]))
		var h: Vector2 = b[2]
		if h.x > 2.9 or h.y > 2.9:                           # a place; not a little pool or a hill of ants
			d = minf(d, Vector2(maxf(absf(q.x) - h.x, 0.0), maxf(absf(q.z) - h.y, 0.0)).length())
	for c: Vector3 in circles:
		d = minf(d, maxf(Vector2(x - c.x, z - c.y).length() - c.z, 0.0))
	return lerpf(SHORT, 1.0, smoothstep(0.0, RISE_M, d))
