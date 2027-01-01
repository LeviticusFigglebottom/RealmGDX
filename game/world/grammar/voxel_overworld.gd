class_name VoxelOverworld
extends Node3D
## The voxel overworld of the Living Valley : macro-voxel terrain tiles, the far ring,
## voxel flora, ground cover, field boundaries, roadside vignettes and the town, all as few large meshes.
## Built once by ValleyWorld; nothing streams, so there is no streaming hitch. Per frame it only switches level of
## detail and shadow casting by distance to the local players' cameras (no player singleton: `focus_fn`).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const FallsRock := preload("res://world/nature/falls_rock.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const PostRail := preload("res://world/grammar/post_rail.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const _Shipped := preload("res://core/shipped_cache.gd")
const CELL_M := 64.0
const ALBEDO_GAIN := 0.5

var field: F
var landscape: ValleyLandscapeBuilder
var world_seed := 1
var stats := {}
var shrub_at := PackedVector2Array() # where shrubs of leaves and canes stand (x, z): they have no body, and a beast with a choice goes round them
var focus_fn := Callable()          # () -> Array[Vector3]: camera positions of the local players

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _terrain_mat: ShaderMaterial
var _tree_mat: ShaderMaterial
var _terrain_root: Node3D
var _lod_timer := 0.0
var bank: Bank
var craft: Craft
var vignette_root: Node3D
var ground_layer: Array = []        # [variant name, Transform3D] of every undergrowth and cover instance (gate dumps)
var _relief_tiles: Array = []       # [{mi, centre, half}] terrain tiles with real relief; shadows by distance
var _craft_cells: Array = []        # [{mi, centre}] craft meshes per 64 m tile; shadows by distance
var home_shrubs := {}               # FloraField.spot -> [kind, Transform3D] of Belorgard's shrubs, stones and dead wood (tree_stock.gd)
var _tree_hash := {}                # species -> {Vector2i (32 m cell): [Transform3D]} of every tree, world space
var _tree_shadow := {}              # species -> MultiMeshInstance3D (shadows only): the trees near the cameras
var _shadow_focus: Array[Vector3] = []
var _shadow_used := {}             # species -> slots written at the last refresh
## Lane N: [Vector3(x, z, radius)] round each wild place: nothing of a plant, its crown among it, reaches in
## (ValleySight.clear_for_places). `keep_clear` measures from the foot, and a wide crown on a foot 13.5 m off hung over it.
var place_clear: Array = []
var keep_clear: Array = []          # [Vector3(x, z, radius)] circles flora and cover stay out of (vignettes, buildings)
var kept: Array[Vector3] = []       # KeptPlaces: where his things lie in an older journey; no plant, but the grass grows
var built_ground: RefCounted = null         # nature/built_ground.gd: no plant in a fence, a pen, a prop's place or a field, nor within a metre of it
var _plant_spots := {}              # Belorgard: lattice cell (SCATTER_M) -> Vector3(x, z, half its foot) of every tree, shrub and stone
var keep_lanes: Array = []          # [[Vector2 a, Vector2 b, half width]] lanes flora stays out of (a wild place's way from the road)
var keep_rects: Array = []          # [Rect2] lots and yards flora and cover stay out of
var mill_wheel: Node3D = null       # the watermill's wheel (ValleyWorld turns it)
var fires: Array = []                # open flames: [place, size]
const BuiltWaters := preload("res://world/water/built_waters.gd")
var built_waters: BuiltWaters = null   # the living water in built things
var chimneys: Array[Vector3] = []   # where smoke rises
var visuals := true
## Region paging (RegionPager): the far ring's design and the open pages it leaves out. Empty: Belorgard alone.
var ring_design: ValleyLandscapeBuilder = null
var home_land := ""                  # what Belorgard's ground wears (HomeLand): "" the temperate meadow, else a land's id; set before build
var ring_look: Object = null         # RegionBiomeLook (region on): tints the ring's tops to the biomes' hue; null keeps the bands
var ring_holes: Array = []
var far_trees_256 := false          # Belorgard's far trees also per species per 256 m (REALM_FAR_TREES_256=1); off:
                                    # it adds MultiMeshes, so Belorgard's MultiMesh digest changes with it
var _page := false                  # scatters a region page instead of Belorgard (setup_page)
var page_flora: RefCounted = null   # a page's biome flora chooser (docs/cloud/l/FLORA.md); null for Belorgard
var home_flora: RefCounted = null     # RegionFlora for Belorgard's own ground (fine flora, with the country round it)
var field_nodes: FloraField = null  # near and middle plants as whole-world MultiMeshes (fine flora; null: voxel plants)
var _tree_cells := {}               # Vector2i (4 m cells) with a tree: grass gathers under them
var _edge_cells := {}               # Vector2i (4 m cells) with a wall, hedge or fence
var _tuft_inv := Color(1, 1, 1, 1)
var census := {}                    # Vector2i (50 m cell) -> {kind: count}; see bare_cells()
## How the town's craft chunk was merged (CraftCellPatch.index): CraftCellPatch re-merges that chunk when one of its
## buildings changes (the burnt granary, a building handed to MatterSim).
var dress := {}


func material() -> ShaderMaterial:
	if not is_instance_valid(_mat):
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel.gdshader")
		_mat.set_shader_parameter(&"conditions", 0.0)
		_mat.set_shader_parameter(&"albedo_gain", ALBEDO_GAIN)
		_mat.set_shader_parameter(&"sky_occlusion", 1.0)
	return _mat


## The near trees' own copy of the voxel material: CanopyFade (world/canopy/canopy_fade.gd) cuts their crowns out of
## the way of a fight through it, and buildings, hedges and far trees, which keep `material()`, are never cut.
func tree_material() -> ShaderMaterial:
	if not is_instance_valid(_tree_mat) and Bank.Fine.on():
		_tree_mat = ShaderMaterial.new()             # every plant of the country, near and far (nature_tree.gdshader)
		_tree_mat.shader = load("res://shaders/nature_tree.gdshader")
		_tree_mat.set_shader_parameter(&"albedo_gain", ALBEDO_GAIN)
	if not is_instance_valid(_tree_mat):
		_tree_mat = material().duplicate() as ShaderMaterial
	return _tree_mat


## The look of Belorgard's own ground in another climate (`home_land`), null in the temperate one. Made once, before anything is built.
var climate_c := 9.0                 # the world's mean temperature; set with home_land
var _home_look: RegionBiomeLook = null
var _home_ground: ShaderMaterial = null


func home_look() -> RegionBiomeLook:
	if home_land != "" and not is_instance_valid(_home_look):
		_home_look = RegionBiomeLook.of_home(home_land, climate_c, world_seed)
	return _home_look


var _home_water: ShaderMaterial = null
var _snow_look: RegionBiomeLook = null

## The country's looks know the weather of every land: Belorgard's own ground and water take their snow from them too (the pager's start).
func snow_by(look: RegionBiomeLook) -> void:
	_snow_look = look
	if home_look() != null:
		look.home_twin = home_look()
		return
	look.dress_base(terrain_material())
	if _home_water != null:
		look.dress_base(_home_water)


## What Belorgard's own ground is drawn with: terrain_material(), in another climate with that land's colours.
func home_ground_material() -> ShaderMaterial:
	if home_look() == null:
		return terrain_material()
	if not is_instance_valid(_home_ground):
		_home_ground = home_look().page_material(terrain_material())
	return _home_ground


## The ground's own material: voxel_terrain.gdshader draws the 1/16 m setts, joints, pebbles and turf mottling.
func terrain_material() -> ShaderMaterial:
	if not is_instance_valid(_terrain_mat):
		_terrain_mat = ShaderMaterial.new()
		_terrain_mat.shader = load("res://world/grammar/voxel_terrain.gdshader")
		_terrain_mat.set_shader_parameter(&"albedo_gain", ALBEDO_GAIN)
		_lay_home_cover(_terrain_mat)
	return _terrain_mat


## The cover of every cell of the valley as one sheet of bytes (material * 4 + shade, 4 MB): the snow on a way is worn by what lies round a
## place, not cell by cell. None without a screen.
func _lay_home_cover(m: ShaderMaterial) -> void:
	if not is_instance_valid(field) or field.tiles_m.size() != F.TILES * F.TILES or DisplayServer.get_name() == "headless":
		return
	var img := Image.create_empty(F.N, F.N, false, Image.FORMAT_R8)
	for t in F.TILES * F.TILES:
		if (field.tiles_m[t] as PackedByteArray).size() != F.TILE * F.TILE:
			return
		var one := Image.create_from_data(F.TILE, F.TILE, false, Image.FORMAT_R8, field.tiles_m[t] as PackedByteArray)
		img.blit_rect(one, Rect2i(0, 0, F.TILE, F.TILE), Vector2i(t % F.TILES, t / F.TILES) * F.TILE)
	m.set_shader_parameter(&"home_cover", ImageTexture.create_from_image(img))
	m.set_shader_parameter(&"home_cover_on", true)


func glow_material() -> ShaderMaterial:
	if not is_instance_valid(_glow):
		_glow = ShaderMaterial.new()
		_glow.shader = load("res://shaders/voxel_glow.gdshader")
		_glow.set_shader_parameter(&"day", 1.0 - night_t)
	return _glow


## Builds every layer. `opts`: seed, visuals (false = only the craft's collision, for headless runs).
func build(p_landscape: ValleyLandscapeBuilder, p_field: F, opts: Dictionary = {}) -> Dictionary:
	landscape = p_landscape
	field = p_field
	_watering = SitePlan.watering(field.land_rev)
	world_seed = int(opts.get("seed", 1))
	visuals = bool(opts.get("visuals", true))
	var t0 := Time.get_ticks_msec()
	# b-load: the flora bank's variants grow on workers while the dressing (and, with visuals, the far ring and
	# water) is built on the main thread; started after the terrain's own worker batch so that one is not delayed.
	bank = Bank.new()
	var cliff: Array = [{}]
	var cliff_job := -1
	if FallsRock.stands_in(field):
		var nodes := field.collision_heights()
		cliff_job = WorkerThreadPool.add_task(func() -> void: cliff[0] = FallsRock.build(nodes), true, "falls rock")
	if not visuals:
		if _Shipped.baking():
			_bake_terrain()           # P1 perf: a headless bake still makes the terrain mesh cache it ships
		bank.start()
		_build_dressing()
		_build_flora()
		_build_ice()                  # one stands on it whether it is drawn or not
		_mount_cliff(cliff_job, cliff)
		stats["dressing_ms"] = Time.get_ticks_msec() - t0
		_finish_pf_writes()
		return stats
	# P1 perf: the far ring's rows start on workers now (they read only the landscape), and the craft prefabs' meshes
	# are read back while the main thread waits on the terrain's workers (LoadTrace.idle).
	_start_far_rows()
	_start_terrain_read()
	_reads_job = landscape.craft_job
	if _reads_job != null:
		LoadTrace.idle.append(_read_ready_prefab)
	_build_terrain()
	stats["terrain_ms"] = Time.get_ticks_msec() - t0
	bank.start()
	t0 = Time.get_ticks_msec()
	# The far ring and the water are built on the main thread while the dressing's chunks merge on workers.
	var between_ms := [0]
	_build_dressing(func() -> void:
		var tb := Time.get_ticks_msec()
		var lt := Time.get_ticks_usec()
		_start_far_quads()                    # P1 perf: the ring's quads on a worker while the water is built
		LoadTrace.add("overworld.far_ring", lt)
		var tw := Time.get_ticks_msec()
		_build_water()
		stats["water_ms"] = Time.get_ticks_msec() - tw
		lt = Time.get_ticks_usec()
		_finish_far_ring()
		LoadTrace.add("overworld.far_ring_finish", lt)
		between_ms[0] = Time.get_ticks_msec() - tb)
	stats["dressing_ms"] = Time.get_ticks_msec() - t0 - int(between_ms[0])
	t0 = Time.get_ticks_msec()
	_build_flora()
	_mill_plants()
	_mount_cliff(cliff_job, cliff)
	stats["flora_ms"] = Time.get_ticks_msec() - t0
	_finish_terrain_write()       # a cold build's cache write ran on a worker meanwhile
	_finish_pf_writes()
	return stats


func _build_terrain() -> void:
	M.ensure_tables()
	_terrain_root = Node3D.new()
	_terrain_root.name = "VoxelTerrain"
	add_child(_terrain_root)
	var n := F.TILES * F.TILES
	var tiles := terrain_tiles()
	var out: Array = tiles["out"]
	var relief: PackedFloat32Array = tiles["relief"]
	var lt := Time.get_ticks_usec()
	var verts := 0
	# Tiles with real relief (crag, quarry, falls) stay their own mesh and cast a shadow. The rest are terraces too
	# low to need one: they are merged four to a 128 m block, so the open valley is a handful of draw calls.
	var blocks := {}                    # Vector2i (128 m block) -> tile indices, in tile order
	var block_n := 0
	for t in n:
		var arrays: Array = out[t]
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if v.is_empty():
			continue
		verts += v.size()
		if relief[t] > 10.0:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(0, home_ground_material())
			var mi := MeshInstance3D.new()
			mi.name = "Tile_%d_%d" % [t % F.TILES, t / F.TILES]
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_terrain_root.add_child(mi)
			# A cliff's shadow matters where the player is near it; _process turns it on within RELIEF_SHADOW_M.
			_relief_tiles.append({"mi": mi, "centre": Vector3((float(t % F.TILES) + 0.5) * F.TILE_M + field.x0, 0.0, (float(t / F.TILES) + 0.5) * F.TILE_M + field.z0), "half": F.TILE_M * 0.5})
			block_n += 1
		else:
			var bk := Vector2i((t % F.TILES) / 2, (t / F.TILES) / 2)
			if not blocks.has(bk):
				blocks[bk] = []
			(blocks[bk] as Array).append(t)
	_join_small(blocks, out)
	# P1 perf: each block is merged and committed on a worker (was 0.4 s on the main thread).
	var bkeys: Array = blocks.keys()
	var bmesh: Array = []
	bmesh.resize(bkeys.size())
	var tmat := home_ground_material()
	var bgrp := WorkerThreadPool.add_group_task(func(b: int) -> void:
		var bt := Kit.Batch.new()
		for t2: int in blocks[bkeys[b]]:
			bt.add_arrays(out[t2], Transform3D.IDENTITY)
		bmesh[b] = bt.commit(tmat, tmat),
		bkeys.size(), -1, true, "voxel terrain blocks")
	LoadTrace.wait_group(bgrp)
	for b2 in bkeys.size():
		var bk2: Vector2i = bkeys[b2]
		var mi2 := MeshInstance3D.new()
		mi2.name = "Block_%d_%d" % [bk2.x, bk2.y]
		mi2.mesh = bmesh[b2]
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_terrain_root.add_child(mi2)
		block_n += 1
	LoadTrace.add("terrain.merge_nodes", lt)
	stats["terrain_meshes"] = block_n
	stats["terrain_verts"] = verts
	stats["terrain_tiles"] = n


## The mesh of every tile of this field and its height span, {out, relief}: from the shipped or the user cache if they are read
## (_start_terrain_read), what is missing meshed here.
func terrain_tiles() -> Dictionary:
	var lt := Time.get_ticks_usec()
	var hit := _take_terrain_read()     # P1 perf: the meshes from the shipped or user cache, read on a worker
	LoadTrace.add("overworld.terrain_cache_read", lt)
	var out: Array = []
	var relief := PackedFloat32Array()
	if not hit.is_empty():
		out = hit["out"]
		relief = hit["relief"]
		stats["terrain_cache"] = String(hit["from"])
		if hit.has("rim_owed"):
			_mesh_terrain(out, relief, rim_tiles())
		return {"out": out, "relief": relief}
	out.resize(F.TILES * F.TILES)
	relief.resize(F.TILES * F.TILES)
	_mesh_terrain(out, relief)
	stats["terrain_cache"] = "built"
	_start_terrain_write(out, relief)
	return {"out": out, "relief": relief}


## A block of flat ground with few triangles goes into its smallest neighbour's mesh: the same ground, no shadow either way, one
## draw call less. Near the relief tiles a block often holds a single tile.
const SMALL_BLOCK_TRIS := 24000


static func _join_small(blocks: Dictionary, out: Array) -> void:
	var tris := {}
	var cells := {}                     # block -> the 128 m cells it covers
	for bk: Vector2i in blocks:
		var n := 0
		for t: int in blocks[bk]:
			n += (out[t][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		tris[bk] = n
		cells[bk] = [bk]
	while true:
		var least := Vector2i(-1, -1)
		var to := Vector2i(-1, -1)
		var keys: Array = blocks.keys()
		keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return tris[a] < tris[b] if tris[a] != tris[b] else a < b)
		for bk2: Vector2i in keys:
			if int(tris[bk2]) >= SMALL_BLOCK_TRIS:
				break
			for other: Vector2i in keys:
				if other != bk2 and (cells[bk2] as Array).any(func(p: Vector2i) -> bool: return (cells[other] as Array).any(func(q: Vector2i) -> bool: return absi(p.x - q.x) + absi(p.y - q.y) == 1)):
					least = bk2
					to = other
					break
			if to.x >= 0:
				break
		if to.x < 0:
			return
		(blocks[to] as Array).append_array(blocks[least])
		(blocks[to] as Array).sort()
		(cells[to] as Array).append_array(cells[least])
		tris[to] = int(tris[to]) + int(tris[least])
		blocks.erase(least)
		tris.erase(least)
		cells.erase(least)


## The tiles along the valley's rim. Where a country lies round it they bend to meet its ground, which is another in every journey;
## no tile inside them reads a cell beyond the rim (a bend's node is the mean of cells within VoxelTerrainField.BW, two lattice cells off).
static func rim_tiles() -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in F.TILES * F.TILES:
		var ti := posmod(t, F.TILES)
		if ti == 0 or ti == F.TILES - 1 or t < F.TILES or t >= F.TILES * (F.TILES - 1):
			out.append(t)
	return out


## Meshes the tiles on the workers, all or `only` these (out[t]: mesh arrays, relief[t]: its height span).
func _mesh_terrain(out: Array, relief: PackedFloat32Array, only := PackedInt32Array()) -> void:
	var fld := field
	var all := only.is_empty()
	var grp := WorkerThreadPool.add_group_task(func(k0: int) -> void:
		var t := k0 if all else only[k0]
		var a: Array = M.build_tile(fld, t)
		# P1 perf: each tile's height span on its worker (was a loop over every 7th vertex on the main thread)
		var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var lo := INF
		var hi := -INF
		for k in range(0, vv.size(), 7):
			lo = minf(lo, vv[k].y)
			hi = maxf(hi, vv[k].y)
		relief[t] = hi - lo if not vv.is_empty() else 0.0
		out[t] = a,
		out.size() if all else only.size(), -1, true, "voxel terrain mesh")
	var lt := Time.get_ticks_usec()
	LoadTrace.wait_group(grp)
	LoadTrace.add("overworld.terrain_mesh_wait", lt)


# ------------------------------------------------------------------ terrain mesh cache
# P1 perf: the terrain's mesh arrays (64 tiles, about 1.8 s of worker time) are kept on disk beside the field they
# were made from. The key is the field's own cache file (its name already carries the field's inputs: scripts, or the
# shipped content version, identity and data hash), the mesher's source and TERRAIN_CACHE_VERSION. A field read from
# the shipped files uses the terrain shipped with it (kind "terrain", the field's identity); any other field only the
# user cache. A field built without a cache (REALM_NO_FIELD_CACHE) is meshed every time.
# The rim is the journey's own (rim_tiles): the shipped file is the valley with nothing round it, so in a country only its inner
# tiles are taken and the rim is meshed anew. The user cache names the ground beyond the rim in its key, and is not read at all
# where the shipped file serves.

var _watering: Array = []            # ValleySitePlan.watering of this ground
const TERRAIN_CACHE_VERSION := 1
const TERRAIN_MAGIC := 0x56544D31       # "VTM1"
const TERRAIN_CACHE_PREFIX := "voxel_terrain_"
const TERRAIN_SLOTS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV,
	Mesh.ARRAY_INDEX]
const MESHER_SCRIPT := "res://world/grammar/voxel_terrain_mesher.gd"

var _terrain_read := {}
var _terrain_write := -1


## The user cache file for this field's terrain, or "" (no field cache).
func terrain_cache_path() -> String:
	var src := String(field.get("source_key")) if field != null else ""
	if src == "" or OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return ""
	var mb := F.script_key_bytes(MESHER_SCRIPT)
	if mb.size() < 64:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	# "rim": files from before the rim was in the name have either form and are never read again.
	ctx.update(("terrain v%d|%s|%s|rim %s\n" % [TERRAIN_CACHE_VERSION, Engine.get_version_info().get("string", ""), src, _rim_key()]).to_utf8_buffer())
	ctx.update(mb)
	return "%s/%s%s.bin" % [F.CACHE_DIR, TERRAIN_CACHE_PREFIX, ctx.finish().hex_encode().substr(0, 24)]


## The ground beyond the rim (VoxelTerrainField.border), as the cells say it; "" with nothing there.
func _rim_key() -> String:
	var strips: Dictionary = field.border
	if strips.is_empty():
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for sz in range(-1, 2):
		for sx in range(-1, 2):
			if not strips.has(Vector2i(sx, sz)):
				continue
			var strip: Array = strips[Vector2i(sx, sz)]
			var hs: PackedInt32Array = strip[0]
			var rs: PackedByteArray = strip[1]
			ctx.update(PackedByteArray([sx + 1, sz + 1]))
			ctx.update(hs.to_byte_array())
			ctx.update(rs)
	return ctx.finish().hex_encode().substr(0, 24)


func _start_terrain_read() -> void:
	_terrain_read = {}
	var path := terrain_cache_path()
	if path == "" or _Shipped.baking():
		return
	var paths: Array[String] = [path]
	var from: Array[String] = ["user"]
	if String(field.get("source_key")).begins_with("ship:"):
		var sp := _Shipped.find("terrain", String(field.get("ship_identity")))
		if sp != "":
			paths.push_front(sp)
			from.push_front("shipped")
	var open_rim := not field.border.is_empty()
	var out: Array = [{}]
	var n := F.TILES * F.TILES
	var task := WorkerThreadPool.add_task(func() -> void:
		for k in paths.size():
			var got := _terrain_file_read(paths[k], n)
			if not got.is_empty():
				got["from"] = from[k]
				if open_rim and from[k] == "shipped":
					got["rim_owed"] = true
				out[0] = got
				return, true, "voxel terrain cache read")
	_terrain_read = {"task": task, "out": out}


func _take_terrain_read() -> Dictionary:
	if _terrain_read.is_empty():
		return {}
	LoadTrace.wait_task(int(_terrain_read["task"]))
	var got: Dictionary = (_terrain_read["out"] as Array)[0]
	_terrain_read = {}
	return got


## {out, relief} from one cache file, or {} (missing, short or not this format). Pure (a worker runs it).
static func _terrain_file_read(path: String, n: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if not is_instance_valid(f) or f.get_32() != TERRAIN_MAGIC or f.get_32() != TERRAIN_CACHE_VERSION or f.get_32() != n:
		return {}
	var out: Array = []
	out.resize(n)
	var relief := PackedFloat32Array()
	relief.resize(n)
	for t in n:
		relief[t] = f.get_float()
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		for slot: int in TERRAIN_SLOTS:
			var sz := f.get_32()
			var b := f.get_buffer(sz)
			if b.size() != sz:
				return {}
			if slot == Mesh.ARRAY_VERTEX or slot == Mesh.ARRAY_NORMAL: a[slot] = b.to_vector3_array()
			elif slot == Mesh.ARRAY_COLOR: a[slot] = b.to_color_array()
			elif slot == Mesh.ARRAY_TEX_UV: a[slot] = b.to_vector2_array()
			elif slot == Mesh.ARRAY_INDEX: a[slot] = b.to_int32_array()
		out[t] = a
	if f.get_32() != TERRAIN_MAGIC:
		return {}
	return {"out": out, "relief": relief}


## Written on a worker beside its final name and renamed (two processes cannot tear it); copied in while baking.
func _start_terrain_write(out: Array, relief: PackedFloat32Array) -> void:
	var path := terrain_cache_path()
	if path == "":
		return
	var ship_id := String(field.get("ship_identity"))
	var shut := field.border.is_empty()       # only the valley with nothing round it may be shipped
	var n := out.size()
	_terrain_write = WorkerThreadPool.add_task(func() -> void:
		DirAccess.make_dir_recursive_absolute(F.CACHE_DIR)
		var tmp := "%s.%d.tmp" % [path, OS.get_process_id()]
		var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if not is_instance_valid(f):
			return
		f.store_32(TERRAIN_MAGIC)
		f.store_32(TERRAIN_CACHE_VERSION)
		f.store_32(n)
		for t in n:
			f.store_float(relief[t])
			var a: Array = out[t]
			for slot: int in TERRAIN_SLOTS:
				var b: PackedByteArray = a[slot].to_byte_array() if typeof(a[slot]) != TYPE_NIL else PackedByteArray()
				f.store_32(b.size())
				f.store_buffer(b)
		f.store_32(TERRAIN_MAGIC)
		f.close()
		var dir := DirAccess.open(F.CACHE_DIR)
		if not is_instance_valid(dir):
			return
		if dir.rename(tmp.get_file(), path.get_file()) != OK:
			dir.remove(tmp.get_file())
			return
		if shut:
			_Shipped.bake_copy("terrain", ship_id, path)
		var olds: Array = []
		for fname in dir.get_files():
			if fname.begins_with(TERRAIN_CACHE_PREFIX) and fname.ends_with(".bin"):
				olds.append([FileAccess.get_modified_time(F.CACHE_DIR + "/" + fname), fname])
		olds.sort()
		for k in maxi(olds.size() - F.CACHE_KEEP, 0):
			dir.remove(String(olds[k][1])), true, "voxel terrain cache write")


func _finish_pf_writes() -> void:
	if _pf_job != null:
		_pf_job.wait_pf_writes()
		_pf_job = null


func _finish_terrain_write() -> void:
	if _terrain_write >= 0:
		WorkerThreadPool.wait_for_task_completion(_terrain_write)
		_terrain_write = -1


## A headless bake (no visuals) meshes the terrain only to write its cache.
func _bake_terrain() -> void:
	M.ensure_tables()
	var out: Array = []
	out.resize(F.TILES * F.TILES)
	var relief := PackedFloat32Array()
	relief.resize(out.size())
	_mesh_terrain(out, relief)
	_start_terrain_write(out, relief)
	_finish_terrain_write()


# ------------------------------------------------------------------ far ring (256 m .. 1024 m): 16 m facets that lean with the land

const RING_CELL := 8.0
const RING_N := 256
const RING_STEP := 4.0        # the bands of colour go by it
const RING_SKIRT_M := 24.0
const RING_FOLD := 0.2                # a ring corner's hollow, per metre it lies under its neighbours' mean
const RING_TREE_Y := 165.0           # the mountains round the country are wooded up to about here, and bare rock above
const RING_COLS: Array[String] = ["#4c6a28", "#456226", "#3c5624", "#344c28", "#3a4a30", "#56584c", "#6e6a62", "#86827a", "#a8a49c", "#d0d0cc"]


## P1 perf: the far ring's rows (heights and top colours) are computed on workers from the start of build().
var _far := {}
var _far_q := {}
var _pf_job: CraftJob = null
var insides := {}                    # named houses: site id -> {xf, front_door, looks} (prefab space; ValleyWorld.home_inside)
var flora_k := 1.0                   # content.flora_density: trees, undergrowth and grass (LookKnobs; 1 on a default journey)


func _start_far_rows() -> void:
	var rows: Array = []
	rows.resize(RING_N)
	var tops: Array = []                # b-load: each cell's top colour, made on the worker with its row
	tops.resize(RING_N)
	var L := ring_design if ring_design != null else landscape
	var holes := ring_holes
	var lk: Object = ring_look if ring_look != null else home_look()
	# Belorgard alone: out to 1024 m, hazed by distance from its own edge. With the region (a RegionDesign):
	# from the open pages' edge to 768 m past it, hazed by distance from that edge: the pages' own ground
	# (live blocks and RegionPager's far ground) carries no baked haze, since a player can stand on it and the engine's
	# fog hazes it from each camera, so the ring starts clear where it meets them and pales outward.
	# Every cell is one facet between its four corners, as the pages' far ground: in 4 m steps the mountains behind the
	# valley stood as a broken staircase against the sky.
	var cell := RING_CELL * 2.0
	var n := RING_N / 2
	var half0 := 1024.0
	var haze_from := 256.0
	if ring_design != null and ring_design.has_method(&"extent"):
		var ext: Rect2 = ring_design.call(&"extent")
		half0 = ext.end.x + 768.0
		n = int(half0 * 2.0 / cell)
		haze_from = ext.end.x
	rows.resize(n + 1)
	var gone: Array = []                # where the ring is open, a flag a cell
	gone.resize(n)
	tops.resize(n)
	var streams: Array = L.call(&"ways_past_edge") if is_instance_valid(lk) and L.has_method(&"ways_past_edge") else []
	var wet: Array = []                 # a row's cells that a river or a road crosses: {cell: _ring_stream}
	wet.resize(n)
	var cols := PackedColorArray()
	var haze := Color("#b9cbd8").srgb_to_linear()
	var hazy := float(((lk as RegionBiomeLook).wear as Dictionary).get("haze", 1.0)) if lk is RegionBiomeLook else 1.0
	if lk is RegionBiomeLook and (lk as RegionBiomeLook).wear.has("haze_of"):
		haze = Color(String((lk as RegionBiomeLook).wear["haze_of"])).srgb_to_linear()
	for hx in RING_COLS:
		cols.append(Color(hx).srgb_to_linear())
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var hc := PackedFloat32Array()        # the corners along this row's near edge
		hc.resize(n + 1)
		for i in n + 1:
			hc[i] = L.sample_vista_height(float(i) * cell - half0, float(j) * cell - half0)
		rows[j] = hc
		if j == n:
			return
		var no := PackedByteArray()
		no.resize(n)
		var tc := PackedColorArray()
		tc.resize(n)
		var z := (float(j) + 0.5) * cell - half0
		var wj := {}
		for i in n:
			var x := (float(i) + 0.5) * cell - half0
			var open := absf(x) < 256.0 and absf(z) < 256.0
			for hr: Rect2 in holes:
				open = open or hr.has_point(Vector2(x, z))
			if open:
				no[i] = 1
				continue
			var step := int(round(L.sample_vista_height(x, z) / RING_STEP))
			var pale := clampf((maxf(absf(x), absf(z)) - haze_from) / 1100.0, 0.0, 0.62) * hazy
			var c0 := _ring_colour(step, (x + 1024.0) / RING_CELL - 0.5, (z + 1024.0) / RING_CELL - 0.5, cols, haze, 0.0 if is_instance_valid(lk) else pale)
			if is_instance_valid(lk):
				c0 = _ring_told(L, x, z, float(step) * RING_STEP)
				var out_m := maxf(absf(x), absf(z)) - haze_from
				if out_m < 250.0 and L is RegionDesign:
					# At the pages' edge the cover is the design's own, as the pages have it: a wood runs on into the mountains.
					var nv := PackedFloat64Array()
					nv.resize(RegionDesign.O_N)
					(L as RegionDesign).node(x, z, nv)
					c0 = Color(clampf(nv[RegionDesign.O_FOREST], 0.0, 1.0), clampf(nv[RegionDesign.O_DRY], 0.0, 1.0), clampf(nv[RegionDesign.O_ROCK], 0.0, 1.0),
						clampf(nv[RegionDesign.O_MOSS], 0.0, 1.0)).lerp(c0, smoothstep(30.0, 250.0, out_m))
			tc[i] = c0
			if not streams.is_empty() and minf(_ring_way(streams, x, z, false).x, _ring_way(streams, x, z, true).x) < cell * 1.5:
				wj[i] = _ring_stream(L, streams, x - cell * 0.5, z - cell * 0.5, cell)
		wet[j] = wj
		gone[j] = no
		tops[j] = tc,
		n + 1, -1, true, "voxel far ring")
	_far = {"grp": grp, "rows": rows, "tops": tops, "gone": gone, "n": n, "cell": cell, "half0": half0, "told": is_instance_valid(lk), "wet": wet}


func _build_far_ring() -> void:
	_start_far_quads()
	_finish_far_ring()


## P1 perf: waits for the ring's rows, then makes its quads on a worker (_far_quads); _finish_far_ring adds the mesh.
func _start_far_quads() -> void:
	if _far.is_empty():
		_start_far_rows()
	var grp: int = _far["grp"]
	var rows: Array = _far["rows"]
	var tops: Array = _far["tops"]
	var gone: Array = _far["gone"]
	var n: int = _far["n"]
	var cell: float = _far["cell"]
	var half0: float = _far["half0"]
	var told: bool = _far["told"]
	var wet: Array = _far["wet"]
	_far = {}
	var lt := Time.get_ticks_usec()
	LoadTrace.wait_group(grp)
	LoadTrace.add("far_ring.rows_wait", lt)
	var out: Array = [null]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = _far_quads(rows, tops, gone, n, cell, half0, told, wet), true, "voxel far ring quads")
	_far_q = {"task": task, "out": out}


func _finish_far_ring() -> void:
	var lt := Time.get_ticks_usec()
	LoadTrace.wait_task(int(_far_q["task"]))
	var arrays: Array = (_far_q["out"] as Array)[0]
	_far_q = {}
	LoadTrace.add("far_ring.quads_wait", lt)
	lt = Time.get_ticks_usec()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, ring_material())
	var mi := MeshInstance3D.new()
	mi.name = "MountainHorizonVista2km"     # RegionPager.start gives it the lands' ground material; the 2 km horizon tier; the Phase 4 valley test finds it by this name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	stats["ring_verts"] = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	LoadTrace.add("far_ring.quads_mesh", lt)


## What the far mountains wear. Without the region no pager dresses them: in another climate they are told as that land's ground is
## (forest, dry, rock in the colour), and only that ground's material reads it.
func ring_material() -> ShaderMaterial:
	return material() if ring_look != null or home_look() == null else home_ground_material()


## The ring's facets as mesh arrays, from its corners, with a skirt down behind the edge of the ground that lies open. Pure (a
## worker runs it). `told`: the ground shader lays the cover (RegionPager.FAR_KIND), light and cover run on from cell to cell.
static func _far_quads(rows: Array, tops: Array, gone: Array, n: int, cell: float, half0: float, told := false, wet: Array = []) -> Array:
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var kind := Vector2(0, 2)
	for j in n:
		var near: PackedFloat32Array = rows[j]
		var far: PackedFloat32Array = rows[j + 1]
		var no: PackedByteArray = gone[j]
		var top: PackedColorArray = tops[j]
		var z0 := float(j) * cell - half0
		var z1 := z0 + cell
		for i in n:
			if no[i] == 1:
				continue
			var x0 := float(i) * cell - half0
			var x1 := x0 + cell
			var a := Vector3(x0, near[i], z0)
			var b := Vector3(x1, near[i + 1], z0)
			var c := Vector3(x1, far[i + 1], z1)
			var d := Vector3(x0, far[i], z1)
			var up := Vector3((a.y + d.y - b.y - c.y) * 0.5, cell, (a.y + b.y - c.y - d.y) * 0.5).normalized()
			var parts: Array[PackedVector3Array] = [PackedVector3Array([a, b, c, d])]
			var drop := Vector3(0.0, RING_SKIRT_M, 0.0)
			if told and not wet.is_empty() and (wet[j] as Dictionary).has(i):
				_ring_wet_cell(wet, gone, tops, rows, n, i, j, cell, half0, v, nr, cl, uv, uv2, ix)
				continue
			if i > 0 and no[i - 1] == 1:
				parts.append(PackedVector3Array([a, d, d - drop, a - drop]))
			if i < n - 1 and no[i + 1] == 1:
				parts.append(PackedVector3Array([c, b, b - drop, c - drop]))
			if j > 0 and (gone[j - 1] as PackedByteArray)[i] == 1:
				parts.append(PackedVector3Array([b, a, a - drop, b - drop]))
			if j < n - 1 and (gone[j + 1] as PackedByteArray)[i] == 1:
				parts.append(PackedVector3Array([d, c, c - drop, d - drop]))
			for q: PackedVector3Array in parts:
				var o := v.size()
				v.append_array(q)
				nr.append_array(PackedVector3Array([up, up, up, up]))
				cl.append_array(PackedColorArray([top[i], top[i], top[i], top[i]]))
				uv.append_array(PackedVector2Array([kind, kind, kind, kind]))
				ix.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3]))
				if told:
					for k in 4:
						var ci := int(round((q[k].x + half0) / cell))
						var cj := int(round((q[k].z + half0) / cell))
						nr[o + k] = _ring_normal(rows, n, ci, cj, cell)
						cl[o + k] = _ring_cover(tops, gone, n, ci, cj, top[i])
						uv[o + k] = Vector2(_ring_hollow(rows, n, ci, cj), RegionPager.FAR_KIND)
						uv2.append(Vector2(-4.0, 0.0))      # dry, and no road
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	if told:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


const RING_FINE := 4                  # a cell that a river crosses is laid in so many a side


## (metres from its edge, under 0 on it; the water's level) at the nearest of the ring's rivers, or of its roads (RegionDesign.ways_past_edge).
static func _ring_way(streams: Array, x: float, z: float, road: bool) -> Vector2:
	var out := Vector2(INF, 0.0)
	var p := Vector2(x, z)
	for st: Array in streams:
		if bool(st[2]) != road:
			continue
		var line: PackedVector3Array = st[0]
		for k in line.size() - 1:
			var a := Vector2(line[k].x, line[k].y)
			var ab := Vector2(line[k + 1].x, line[k + 1].y) - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var e := p.distance_to(a + ab * t) - float(st[1])
			if e < out.x:
				out = Vector2(e, lerpf(line[k].z, line[k + 1].z, t))
	return out


## The corners of a ring cell's finer lattice, row by row: x its height, y the water over the ground there (under 0: dry), z how
## much of a road. The bed is the river's own, and the banks come down to it from the ground beside.
static func _ring_stream(L: ValleyLandscapeBuilder, streams: Array, x0: float, z0: float, cell: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for b in RING_FINE + 1:
		for a in RING_FINE + 1:
			var x := x0 + cell * float(a) / RING_FINE
			var z := z0 + cell * float(b) / RING_FINE
			var g := L.sample_vista_height(x, z)
			var r := _ring_way(streams, x, z, false)
			var way := clampf(0.6 - _ring_way(streams, x, z, true).x * 0.25, 0.0, 0.9)
			if r.x < 0.0:
				out.append(Vector3(r.y, clampf(-r.x * 0.4, 0.05, 2.5), 0.0))
			else:
				var bank := clampf(g, r.y + 0.3, r.y + 0.6 + r.x * 1.1)
				out.append(Vector3(lerpf(bank, g, smoothstep(6.0, 30.0, r.x)), -clampf(r.x * 0.4, 0.05, 4.0), way))
	return out


## The quads of a ring cell that a river or a road crosses. Along a neighbour that is one plain facet its edge runs as that facet's does.
static func _ring_wet_cell(wet: Array, gone: Array, tops: Array, rows: Array, n: int, i: int, j: int, cell: float, half0: float, v: PackedVector3Array,
		nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array) -> void:
	const F := RING_FINE
	var fine: PackedVector3Array = ((wet[j] as Dictionary)[i] as PackedVector3Array).duplicate()
	var y00: float = (rows[j] as PackedFloat32Array)[i]
	var y10: float = (rows[j] as PackedFloat32Array)[i + 1]
	var y01: float = (rows[j + 1] as PackedFloat32Array)[i]
	var y11: float = (rows[j + 1] as PackedFloat32Array)[i + 1]
	var side: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var open: Array[bool] = [false, false, false, false]
	for s in 4:
		var ni := i + side[s].x
		var nj := j + side[s].y
		if ni < 0 or nj < 0 or ni >= n or nj >= n:
			continue
		open[s] = (gone[nj] as PackedByteArray)[ni] == 1
		if open[s] or (wet[nj] as Dictionary).has(ni):
			continue
		for k in F + 1:
			var t := float(k) / F
			match s:
				0: fine[k] = Vector3(lerpf(y00, y10, t), -4.0, 0.0)
				1: fine[k * (F + 1) + F] = Vector3(lerpf(y10, y11, t), -4.0, 0.0)
				2: fine[F * (F + 1) + k] = Vector3(lerpf(y01, y11, t), -4.0, 0.0)
				3: fine[k * (F + 1)] = Vector3(lerpf(y00, y01, t), -4.0, 0.0)
	# A corner that a plain facet touches only slantwise is that facet's as well: told by the sides alone, two crossed cells took
	# it at two heights, and a white sliver of sky stood open between them.
	var tall: Array[float] = [y00, y10, y01, y11]
	for q4 in 4:
		for r4 in 4:
			var ci := i + (q4 & 1) - (r4 & 1)
			var cj := j + (q4 >> 1) - (r4 >> 1)
			if ci >= 0 and cj >= 0 and ci < n and cj < n and (gone[cj] as PackedByteArray)[ci] == 0 and not (wet[cj] as Dictionary).has(ci):
				fine[(q4 >> 1) * F * (F + 1) + (q4 & 1) * F] = Vector3(tall[q4], -4.0, 0.0)
	var own: Color = (tops[j] as PackedColorArray)[i]
	var c00 := _ring_cover(tops, gone, n, i, j, own)
	var c10 := _ring_cover(tops, gone, n, i + 1, j, own)
	var c01 := _ring_cover(tops, gone, n, i, j + 1, own)
	var c11 := _ring_cover(tops, gone, n, i + 1, j + 1, own)
	var step := cell / F
	var o := v.size()
	for b in F + 1:
		for a in F + 1:
			var q := b * (F + 1) + a
			var a0 := maxi(a - 1, 0)
			var a1 := mini(a + 1, F)
			var b0 := maxi(b - 1, 0)
			var b1 := mini(b + 1, F)
			v.append(Vector3(float(i) * cell - half0 + float(a) * step, fine[q].x, float(j) * cell - half0 + float(b) * step))
			nr.append(Vector3(-(fine[b * (F + 1) + a1].x - fine[b * (F + 1) + a0].x) / (float(a1 - a0) * step), 1.0,
				-(fine[b1 * (F + 1) + a].x - fine[b0 * (F + 1) + a].x) / (float(b1 - b0) * step)).normalized())
			cl.append(c00.lerp(c10, float(a) / F).lerp(c01.lerp(c11, float(a) / F), float(b) / F))
			uv.append(Vector2(0.0, RegionPager.FAR_KIND))
			uv2.append(Vector2(fine[q].y, fine[q].z))
	for b2 in F:
		for a2 in F:
			var p := o + b2 * (F + 1) + a2
			ix.append_array(PackedInt32Array([p, p + 1, p + F + 2, p, p + F + 2, p + F + 1]))
	for s2 in 4:
		if not open[s2]:
			continue
		for k2 in F:                    # the skirt behind the edge of the open pages, seen from there
			var m := k2 + 1
			var at: Array = [[m, k2], [m * (F + 1) + F, k2 * (F + 1) + F], [F * (F + 1) + k2, F * (F + 1) + m], [k2 * (F + 1), m * (F + 1)]][s2]
			var w := v.size()
			for d: Array in [[at[0], 0.0], [at[1], 0.0], [at[1], RING_SKIRT_M], [at[0], RING_SKIRT_M]]:
				var from: int = o + int(d[0])
				v.append(v[from] - Vector3(0.0, float(d[1]), 0.0))
				nr.append(nr[from])
				cl.append(cl[from])
				uv.append(uv[from])
				uv2.append(Vector2(-4.0, 0.0))
			ix.append_array(PackedInt32Array([w, w + 1, w + 2, w, w + 2, w + 3]))


## What a cell of the ring is told to the ground shader (voxel_terrain's far_cover: forest, dry, rock, moss): the land's own woods
## in great stands up to the tree line, bare rock above it. The snow on top is the look's, by each land's own line.
static func _ring_told(L: ValleyLandscapeBuilder, x: float, z: float, y: float) -> Color:
	var wood := clampf(float(L.sample_biome(x, z)["forest_weight"]), 0.0, 1.0)
	var stand := ValleyLandscapeBuilder._vnoise(x * 0.006 + 5.0, z * 0.006 - 3.0, 907)
	var line := RING_TREE_Y + (ValleyLandscapeBuilder._vnoise(x * 0.011 - 8.0, z * 0.011 + 2.0, 911) - 0.5) * 70.0
	var over := smoothstep(line - 25.0, line + 35.0, y)
	if over > 0.0:
		# Grass goes on over the rock's shoulders and along its broken ledges; only the steep faces are bare.
		var here := L.sample_vista_height(x, z)
		var slope := Vector2(L.sample_vista_height(x + 10.0, z) - here, L.sample_vista_height(x, z + 10.0) - here).length() / 10.0
		var ledge := smoothstep(0.62, 0.78, ValleyLandscapeBuilder._vnoise(y * 0.055, x * 0.006 + z * 0.006, 913))
		var green := maxf(1.0 - smoothstep(0.35, 0.75, slope), ledge * (1.0 - smoothstep(0.9, 1.5, slope)))
		over *= 1.0 - 0.8 * green * (1.0 - smoothstep(line + 70.0, line + 130.0, y))
	return Color(clampf(wood * 0.6 + (stand - 0.45) * 1.4 * smoothstep(0.05, 0.3, wood), 0.0, 0.9) * (1.0 - over), 0.25, 0.1 + 0.9 * over, 0.0)


## The light at a corner of the ring, from the corners round it.
static func _ring_normal(rows: Array, n: int, i: int, j: int, cell: float) -> Vector3:
	var own: PackedFloat32Array = rows[j]
	var i0 := maxi(i - 1, 0)
	var i1 := mini(i + 1, n)
	var j0 := maxi(j - 1, 0)
	var j1 := mini(j + 1, n)
	var dx := (own[i1] - own[i0]) / (float(i1 - i0) * cell)
	var dz := ((rows[j1] as PackedFloat32Array)[i] - (rows[j0] as PackedFloat32Array)[i]) / (float(j1 - j0) * cell)
	return Vector3(-dx, 1.0, -dz).normalized()


## How deep a corner of the ring lies in a fold (over 0) or stands on a crest (under it), -1..1.
static func _ring_hollow(rows: Array, n: int, i: int, j: int) -> float:
	var own: PackedFloat32Array = rows[j]
	var round4 := own[maxi(i - 1, 0)] + own[mini(i + 1, n)] + (rows[maxi(j - 1, 0)] as PackedFloat32Array)[i] + (rows[mini(j + 1, n)] as PackedFloat32Array)[i]
	return clampf((round4 * 0.25 - own[i]) * RING_FOLD, -1.0, 1.0)


## The cover at a corner of the ring: the mean of the cells that meet there.
static func _ring_cover(tops: Array, gone: Array, n: int, i: int, j: int, own: Color) -> Color:
	var sum := Color(0, 0, 0, 0)
	var k := 0.0
	for b in range(maxi(j - 1, 0), mini(j + 1, n)):
		for a in range(maxi(i - 1, 0), mini(i + 1, n)):
			if (gone[b] as PackedByteArray)[a] == 0:
				sum += (tops[b] as PackedColorArray)[a]
				k += 1.0
	return sum / k if k > 0.0 else own


## A far-ring cell's top colour . Pure; the ring's worker rows call it.
## `fi`, `fj`: the cell on the 8 m lattice that starts at world -1024 (fractions allowed); `haze_t`: how far toward
## the haze, 0..0.62, which the caller measures from the edge of the ground the viewer can stand on.
static func _ring_colour(h: int, fi: float, fj: float, cols: PackedColorArray, haze: Color, haze_t: float) -> Color:
	var y := float(h) * RING_STEP
	# Bands drift over hundreds of metres (a slow noise, never a per-cell hash: that speckled the slopes).
	var drift := ValleyLandscapeBuilder._vnoise(fi * 0.045 + 3.0, fj * 0.045 - 7.0, 905)
	var band := clampi(int((y + drift * 22.0) / 30.0), 0, RING_COLS.size() - 1)
	var c: Color = cols[band]
	c = c.lerp(haze, haze_t)
	return c * 1.0


# ------------------------------------------------------------------ flora and ground cover

const REGION_M := 128.0
const DOORWAY_M := 3.0               # so far before a house's door, and 2 m to each side, no bush stands
const TREE_SHADOW_M := 44.0          # trees this near a local camera cast a shadow
const SHADOW_CELL_M := 32.0
const SHADOW_CAP := 640              # trees per species in the shadow set
const SHADOW_REFRESH_M := 6.0        # the set is rebuilt when a camera has moved this far
const CRAFT_SHADOW_M := 60.0
const RELIEF_SHADOW_M := 48.0
const TREE_NEAR_M := 150.0
const COVER_RANGE_M := 66.0
const UNDER_RANGE_M := 150.0


static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


func _clear_of_keepouts(x: float, z: float, pad: float) -> bool:
	if pad >= 1.5 and KeptPlaces.bars(kept, x, z, pad > 2.0):
		return false
	for rc: Rect2 in keep_rects:
		if x > rc.position.x - pad and z > rc.position.y - pad and x < rc.end.x + pad and z < rc.end.y + pad:
			return false
	for k: Vector3 in keep_clear:
		var dx := x - k.x
		var dz := z - k.y
		var r := k.z + pad
		if dx * dx + dz * dz < r * r:
			return false
	for ln: Array in keep_lanes:                      # lane N review: the way from the road to a wild place
		var a: Vector2 = ln[0]
		var ab: Vector2 = (ln[1] as Vector2) - a
		var t := clampf((Vector2(x, z) - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var rl := float(ln[2]) + pad
		if (a + ab * t).distance_squared_to(Vector2(x, z)) < rl * rl:
			return false
	return true


const PLACE_HIGH_M := 12.0           # a crown higher than this over a wild place's ground hangs in nobody's way
const PLACE_LOOK_M := 30.0


## True when no box of plant `vname`, as it finally stands (`xf`, turned and sized), reaches into a wild place's clearing.
func _clear_of_places(vname: String, xf: Transform3D) -> bool:
	for k: Vector3 in place_clear:
		if Vector2(xf.origin.x - k.x, xf.origin.z - k.y).length_squared() > PLACE_LOOK_M * PLACE_LOOK_M:
			continue
		var sc := xf.basis.x.length()
		var here := xf.affine_inverse() * Vector3(k.x, xf.origin.y, k.y)
		var top := (field.height_at(k.x, k.y) + PLACE_HIGH_M - xf.origin.y) / sc
		for bx_v: Variant in bank.boxes_for(vname):
			var bx := bx_v as Array
			var c: Vector3 = bx[0]
			var h: Vector3 = (bx[1] as Vector3) * 0.5
			if c.y - h.y > top:
				continue
			if Vector2(maxf(0.0, absf(here.x - c.x) - h.x), maxf(0.0, absf(here.z - c.z) - h.z)).length() * sc < k.z:
				return false
	return true


## The plants whose crowns or boughs would reach into a wild place are not sown (after every one has its pose and its
## boxes). Returns how many were left out.
func _clear_places(buckets: Dictionary) -> int:
	var out := 0
	if place_clear.is_empty():
		return out
	for bk: String in buckets:
		var list: Array = buckets[bk]
		for i in range(list.size() - 1, -1, -1):
			if not _clear_of_places(bk.get_slice("|", 2), list[i]):
				list.remove_at(i)
				out += 1
	return out


func _xf(x: float, z: float, rot: int, sink := 0.0) -> Transform3D:
	var sx := snappedf(x, 1.0 / 16.0)
	var sz := snappedf(z, 1.0 / 16.0)
	return Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(sx, field.surface_at(sx, sz) - sink, sz))


const FOOT_M := 1.4                  # no shrub, stone or log stands nearer to a tree: its bole would come up through it
const SCATTER_M := 3.0               # one tree or shrub candidate per cell of this lattice (cell 0 starts at world -256)


## Trees and undergrowth for the lattice cells `cells`, kept to those standing `within`: adds to `buckets`
## ("rx|rz|variant" -> [Transform3D]) and returns (trees, undergrowth).
func _scatter_flora(buckets: Dictionary, cells: Rect2i, within: Rect2) -> Vector2i:
	const G := SCATTER_M
	var s := world_seed
	var tree_n := 0
	var under_n := 0
	var gi0 := cells.position.x
	var gi1 := cells.end.x
	var gj0 := cells.position.y
	var n := cells.size.y
	# P1 perf: Belorgard's grid is scanned row by row on worker threads (it reads only the field, the biome grid and
	# the keep-outs: about a second on the main thread); the rows are then taken in order, so every bucket, count and
	# cell is filled exactly as the one loop did. A page's block is scanned in line: it is already on a worker.
	var rows_out: Array = []
	rows_out.resize(n)
	var flora_of: RefCounted = page_flora if is_instance_valid(page_flora) else home_flora
	var climbers := is_instance_valid(flora_of)
	var scan_row := func(k: int) -> void:
		var gj := gj0 + k
		var row: Array = []
		for gi in range(gi0, gi1):
			var x := -256.0 + (float(gi) + 0.15 + 0.7 * _h2(gi, gj, s + 1)) * G
			var z := -256.0 + (float(gj) + 0.15 + 0.7 * _h2(gi, gj, s + 2)) * G
			if x < within.position.x or z < within.position.y or x > within.end.x or z > within.end.y:
				continue
			var b: Dictionary = landscape.sample_biome(x, z)
			if not bool(b["building_clear"]):
				continue
			var road := field.road_edge_at(x, z)
			var river := field.river_edge_at(x, z)
			var y := field.surface_at(x, z)
			if road < 2.2 or river < 1.2 or y < field.water_level + 0.3:
				continue
			var slope := field.slope_at(x, z)
			if slope > (0.95 if climbers else 0.8):
				continue
			var fw := float(b["forest_weight"])
			var clump := ValleyLandscapeBuilder._vnoise(x * 0.028 + 9.0, z * 0.028 - 4.0, s + 211)
			var copse := ValleyLandscapeBuilder._vnoise(x * 0.06 - 2.0, z * 0.06 + 6.0, s + 223)
			var p_tree := clampf(fw * 1.25 - 0.16, 0.0, 0.85) * (0.35 + clump * 1.1)
			if fw < 0.3:
				# Open country: trees gather in copses and along the road's far verge, not one by one.
				p_tree = 0.42 if copse > 0.74 else (0.10 if (road > 5.0 and road < 9.0 and copse > 0.5) else 0.004)
				if b.has("copse"):                       # region pages only: barer biomes keep fewer copses
					p_tree *= float(b["copse"])
			if flora_k != 1.0:
				p_tree = minf(p_tree * flora_k, 0.92)
			var roll := _h2(gi, gj, s + 3)
			var mat := field.mat_at(x, z)
			if mat == F.Mat.SOIL or mat == F.Mat.STUBBLE or mat == F.Mat.YARD or mat == F.Mat.COBBLE or mat == F.Mat.COBBLE_Z or mat == F.Mat.FLAG or mat == F.Mat.KERB or mat == F.Mat.WET:
				continue
			var vname := ""
			var stands_as := ""             # the kind whose hold on a slope counts
			var is_tree := false
			var for_tree := false           # it stands in a tree's place, a low plant of a dry land too
			# Region pages: each point's biome picks its own trees, shrubs and rocks (RegionFlora). Belorgard: none.
			var pf: Array = page_flora.call(&"choose", x, z, gi, gj, s, b, road, clump, copse) if is_instance_valid(page_flora) else (home_flora.call(&"choose_home", x, z, gi, gj, s, b, road, clump, copse) if is_instance_valid(home_flora) else [])
			if is_instance_valid(page_flora):
				pf = page_flora.call(&"in_snow", pf, x, z, y, gi, gj, s)
			if not pf.is_empty():
				if String(pf[0]) == "":
					continue
				vname = pf[0]
				is_tree = bool(pf[1])
				stands_as = String(pf[2]) if pf.size() > 2 else vname
				for_tree = bool(pf[3]) if pf.size() > 3 else is_tree
				if not _clear_of_keepouts(x, z, 3.5 if for_tree else 1.5):
					continue
			elif roll < p_tree:
				if not _clear_of_keepouts(x, z, 3.5):
					continue
				is_tree = true
				var pick := _h2(gi, gj, s + 4)
				match String(b["tree_species"]):
					"pine": vname = "pine_a" if pick < 0.4 else ("pine_b" if pick < 0.8 else "birch_a")
					"spruce": vname = "pine_b" if pick < 0.6 else "pine_a"
					"willow": vname = "birch_a" if pick < 0.5 else "oak_b"
					"birch": vname = "birch_a" if pick < 0.82 else "oak_b"    # region pages only (RegionDesign)
					_: vname = "oak_a" if pick < 0.45 else ("oak_b" if pick < 0.86 else "birch_a")
			else:
				var p_under := (fw * 0.30 + (0.10 if copse > 0.7 else 0.012) + float(b["rock_weight"]) * 0.05) * flora_k
				if roll < p_tree + p_under and _clear_of_keepouts(x, z, 1.5):
					var pk := _h2(gi, gj, s + 6)
					var rw := float(b["rock_weight"])
					vname = "rocks" if pk < 0.15 + rw * 0.5 else ("deadfall" if (pk > 0.86 and fw > 0.3) else "thicket")
			if vname == "":
				continue
			if is_instance_valid(built_ground) and bool(built_ground.call(&"bars", x, z, is_tree or for_tree)):
				continue
			var hr := field.height_range(x, z, 0.7, 0.7)
			# Trees may straddle a step (the trunk foot is buried); undergrowth stands on one plateau, or a terrace
			# would cut it into loose bits.
			var rise := hr.y - hr.x
			var steep := rise > 0.55 or slope > 0.8
			if is_tree or steep:
				# On a slope only what can hold there, never on bare rock nor on a road's cut bank.
				if steep and (not climbers or road < 8.0 or mat == F.Mat.ROCK or mat == F.Mat.SCREE or mat == F.Mat.GRAVEL):
					continue
				if steep and rise > float(flora_of.call(&"climb", stands_as)):
					continue
			elif not field.is_flat(x, z, 1.5, 1.5) and not (climbers and rise > 0.0 and float(flora_of.call(&"climb", stands_as)) > 0.0 and road >= 8.0):
				continue
			var xf := _xf(x, z, int(_h2(gi, gj, s + 7) * 4.0))
			var foot := field.surface_range(xf.origin.x, xf.origin.z, 0.35, 0.35)      # where it stands, not where it was drawn: a step may lie between
			xf.origin.y = foot.x - (0.0 if foot.x == foot.y else 0.06)
			if is_tree:
				xf.basis = xf.basis.scaled(Vector3.ONE * Bank.TREE_SCALE)
			var key := "%d|%d|%s" % [int((x + 256.0) / REGION_M), int((z + 256.0) / REGION_M), vname]
			row.append([key, xf, is_tree, x, z])
		rows_out[k] = row
	if _page:
		for k in n:
			scan_row.call(k)
	else:
		var scan_grp := WorkerThreadPool.add_group_task(scan_row, n, -1, true, "voxel flora scan")
		LoadTrace.wait_group(scan_grp)
	var feet := {}                      # lattice cell -> where its tree stands
	for k in n:
		for e: Array in rows_out[k]:
			if bool(e[2]):
				var foot := Vector2(float(e[3]), float(e[4]))
				feet[Vector2i(((foot + Vector2(256.0, 256.0)) / G).floor())] = foot
	for k in n:
		for e: Array in rows_out[k]:
			var key: String = e[0]
			if not bool(e[2]) and _at_a_foot(feet, Vector2(float(e[3]), float(e[4])), within):
				continue
			if not buckets.has(key):
				buckets[key] = []
			(buckets[key] as Array).append(e[1])
			var x := float(e[3])
			var z := float(e[4])
			if not _page:
				_plant_spots[Vector2i(int(floor((x + 256.0) / G)), int(floor((z + 256.0) / G)))] = Vector3(x, z, 0.75 if bool(e[2]) else 0.35)
			if bool(e[2]):
				tree_n += 1
				_tree_cells[Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0)))] = true
				_count(x, z, "tree")
			else:
				under_n += 1
				_count(x, z, "undergrowth")
	return Vector2i(tree_n, under_n)


## True if one of Belorgard's trees, shrubs or stones has its foot within `way` of (x, z): for what is put up after them.
func plant_within(x: float, z: float, way: float) -> bool:
	var at := Vector2i(int(floor((x + 256.0) / SCATTER_M)), int(floor((z + 256.0) / SCATTER_M)))
	for j in range(-1, 2):
		for i in range(-1, 2):
			var p: Variant = _plant_spots.get(at + Vector2i(i, j))
			if p is Vector3 and Vector2((p as Vector3).x - x, (p as Vector3).y - z).length() < way + (p as Vector3).z:
				return true
	return false


## True if a shrub at `p` would stand in a tree's foot. A page's block knows nothing of the trees beyond its edge, which belong to the
## next one, so there it keeps the same way from the edge itself.
func _at_a_foot(feet: Dictionary, p: Vector2, within: Rect2) -> bool:
	if _page and not within.grow(-FOOT_M).has_point(p):
		return true
	var at := Vector2i(((p + Vector2(256.0, 256.0)) / SCATTER_M).floor())
	for j in range(-1, 2):
		for i in range(-1, 2):
			var foot: Vector2 = feet.get(at + Vector2i(i, j), Vector2.INF)
			if foot.distance_squared_to(p) < FOOT_M * FOOT_M:
				return true
	return false


# ---- what RegionPager uses of this class: a page block's scatter, cover and water are Belorgard's own code over the
# page's field; the trees that cast shadows are one set for the whole region.

## Makes this (off-tree, never built) instance the scatter of one region page.
func setup_page(p_design: ValleyLandscapeBuilder, p_field: F, from: VoxelOverworld, p_seed: int) -> void:
	landscape = p_design
	field = p_field
	_watering = SitePlan.watering(field.land_rev)
	bank = from.bank
	_tuft_inv = from._tuft_inv
	world_seed = p_seed
	_page = true
	flora_k = from.flora_k
	kept = from.kept                        # an older journey's things lie in the country too
	if is_instance_valid(bank) and p_design is RegionDesign and OS.get_environment("REALM_BIOME_FLORA") != "0":    # 0: A/B reports
		page_flora = bank.region_flora(p_design as RegionDesign)


func scatter_flora(buckets: Dictionary, r: Rect2) -> Vector2i:
	var c0 := Vector2i(int(floor((r.position.x + 256.0) / SCATTER_M)), int(floor((r.position.y + 256.0) / SCATTER_M)))
	var c1 := Vector2i(int(ceil((r.end.x + 256.0) / SCATTER_M)), int(ceil((r.end.y + 256.0) / SCATTER_M)))
	# Half open, so a tree on a block edge belongs to one block.
	return _scatter_flora(buckets, Rect2i(c0, c1 - c0), Rect2(r.position, r.size - Vector2(0.001, 0.001)))


## A block's trees (32 m cell -> [Transform3D]; a cell lies in one block) join or leave the shadow set.
func add_shadow_trees(species: String, cells: Dictionary) -> void:
	if field_nodes != null:                 # the field draws and shades them; the hash is for whoever looks for a tree
		if not _tree_hash.has(species):
			_tree_hash[species] = {}
		(_tree_hash[species] as Dictionary).merge(cells, true)
		if has_meta(&"tree_stock"):         # felled trees stay felled when their page comes again (tree_stock.gd)
			(get_meta(&"tree_stock") as Object).call(&"laid", species, cells)
		return
	if not _tree_shadow.has(species) and not _add_shadow_set(species):
		return
	(_tree_hash[species] as Dictionary).merge(cells, true)
	_shadow_focus.clear()


## A biome flora tree species a page brings (docs/cloud/l/FLORA.md) gets its shadow-only MultiMesh the first time it
## comes, like Belorgard's five get theirs in _build_flora. Main thread.
func _add_shadow_set(species: String) -> bool:
	var root := get_node_or_null(^"VoxelFlora")
	if not visuals or root == null or bank == null or species in Bank.TREES or not bank.is_tree(species):
		return false
	_tree_hash[species] = {}
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.mesh = bank.shadow_mesh_of(species)
	smm.instance_count = SHADOW_CAP
	smm.visible_instance_count = 0
	var smi := MultiMeshInstance3D.new()
	smi.name = "%s_shadow" % species
	smi.multimesh = smm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	root.add_child(smi)
	_tree_shadow[species] = smi
	_shadow_focus.clear()
	return true


func remove_shadow_trees(species: String, cells: Dictionary) -> void:
	if not (_tree_shadow.has(species) or (field_nodes != null and _tree_hash.has(species))):
		return
	for k: Vector2i in cells:
		(_tree_hash[species] as Dictionary).erase(k)


func _build_flora() -> void:
	var lt := Time.get_ticks_usec()
	if bank == null:
		bank = Bank.new()
	bank.start()
	bank.finish(tree_material() if Bank.Fine.on() else material())
	LoadTrace.add("overworld.flora_bank", lt)
	lt = Time.get_ticks_usec()
	var root := Node3D.new()
	root.name = "VoxelFlora"
	add_child(root)
	var s := world_seed
	# ---- trees and undergrowth, bucketed per 128 m region and variant
	var buckets := {}
	var tree_n := 0
	var under_n := 0
	# With the country round it Belorgard's woods are grown by the same hand as the country's (RegionFlora.choose_home): the kinds are
	# built on workers while the scan runs, and waited for once, before anything needs their meshes.
	if Bank.Fine.on() and ring_design is RegionDesign and OS.get_environment("REALM_BIOME_FLORA") != "0":
		bank.start_region(ring_design as RegionDesign, tree_material() if visuals else null, glow_material() if visuals else null)
		home_flora = bank.home_flora(ring_design as RegionDesign)
	elif Bank.Fine.on() and not _page and OS.get_environment("REALM_BIOME_FLORA") != "0":
		home_flora = bank.lone_home_flora(world_seed, flora_k, tree_material() if visuals else null, glow_material() if visuals else null, home_land)
	if visuals and home_look() != null:     # snow on boughs and roofs as on the ground below (the pager does it again with its own table)
		home_look().dress_plants(tree_material())
		home_look().dress_plants(material())
	var counts := _scatter_flora(buckets, Rect2i(0, 0, int(512.0 / SCATTER_M), int(512.0 / SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	tree_n += counts.x
	under_n += counts.y
	field_nodes = null
	if Bank.Fine.on() and visuals:
		field_nodes = FloraField.new()
		field_nodes.name = "FloraField"
		field_nodes.bank = bank
		field_nodes.focus_fn = focus_fn
		add_child(field_nodes)
	# Trees planted by hand (the square's three, each in its kerbed bed).
	var plan_t: RefCounted = landscape.site_plan
	if plan_t != null:
		for tt: Dictionary in plan_t.get("town_trees"):
			var tp: Vector2 = tt["pos"]
			var txf := _xf(tp.x, tp.y, int(_h2(int(tp.x), int(tp.y), s + 7) * 4.0))
			txf.origin.y += 0.2          # the bed's earth
			txf.basis = txf.basis.scaled(Vector3.ONE * Bank.TREE_SCALE * float(tt.get("k", 1.0)))
			var kind := String(tt["variant"])
			if is_instance_valid(home_flora):
				kind = home_flora.call(&"town_tree", kind)
			var tkey := "%d|%d|%s" % [int((tp.x + 256.0) / REGION_M), int((tp.y + 256.0) / REGION_M), kind]
			if not buckets.has(tkey):
				buckets[tkey] = []
			(buckets[tkey] as Array).append(txf)
			tree_n += 1
			_tree_cells[Vector2i(int(floor(tp.x / 4.0)), int(floor(tp.y / 4.0)))] = true
			_count(tp.x, tp.y, "tree")
	if Bank.Fine.on():
		for bk: String in buckets:                       # each plant turned and sized its own way (its boxes too)
			var bt := bank.is_tree(bk.get_slice("|", 2))
			var bl: Array = buckets[bk]
			for i in bl.size():
				bl[i] = FloraField.pose(bl[i], bt)
				if not bt:
					var bo := (bl[i] as Transform3D).origin
					home_shrubs[FloraField.spot(bo.x, bo.z)] = [bk.get_slice("|", 2), bl[i]]
	LoadTrace.add("flora.scan", lt)
	if home_flora != null:
		lt = Time.get_ticks_usec()
		bank.ensure_region()
		if not (ring_design is RegionDesign):
			bank.region.call(&"let_go")          # no pager will: its helpers have built all there is and are given back here
		LoadTrace.add("flora.home_kinds", lt)
	stats["flora_left_out"] = _clear_places(buckets)
	lt = Time.get_ticks_usec()
	_build_flora_collision(buckets)
	LoadTrace.add("flora.collision", lt)
	lt = Time.get_ticks_usec()
	if not visuals:
		stats["trees"] = tree_n
		stats["undergrowth"] = under_n
		return
	if field_nodes != null:
		_field_flora(buckets)
		buckets = {}
	var under := {}                     # "rx|rz" -> Kit.Batch: a region's thickets, rocks and deadfall as one mesh
	var tri_near := 0
	far_trees_256 = far_trees_256 or OS.get_environment("REALM_FAR_TREES_256") == "1"
	var far_groups := {}                # "species|qx|qz" -> [[far MultiMeshInstance3D, region centre, transforms], ..]
	for key: String in buckets:
		var parts := key.split("|")
		var vname2 := parts[2]
		var is_tree2 := vname2 in Bank.TREES
		var list2: Array = buckets[key]
		if not is_tree2:
			var rk := "%s|%s" % [parts[0], parts[1]]
			if not under.has(rk):
				under[rk] = Kit.Batch.new()
			for tx0: Transform3D in list2:
				ground_layer.append([vname2, tx0])
				(under[rk] as Kit.Batch).add_arrays(bank.arrays[vname2] as Array, tx0)
			continue
		var centre := Vector3((float(int(parts[0])) + 0.5) * REGION_M - 256.0, 0.0, (float(int(parts[1])) + 0.5) * REGION_M - 256.0)
		# The shadow set (see _refresh_tree_shadows) reads world transforms from a 32 m hash.
		if not _tree_hash.has(vname2):
			_tree_hash[vname2] = {}
		var hash: Dictionary = _tree_hash[vname2]
		tri_near += list2.size() * ((bank.arrays[vname2] as Array)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		# Instances are stored relative to the region centre, so the visibility ranges measure from there.
		for i in list2.size():
			var tx: Transform3D = list2[i]
			var hk := Vector2i(int(floor(tx.origin.x / SHADOW_CELL_M)), int(floor(tx.origin.z / SHADOW_CELL_M)))
			if not hash.has(hk):
				hash[hk] = []
			(hash[hk] as Array).append(tx)
			tx.origin -= centre
			list2[i] = tx
		var mmi := _mmi(root, "%s_%s_%s" % [vname2, parts[0], parts[1]], bank.meshes[vname2] as Mesh, list2)
		mmi.position = centre
		mmi.visibility_range_end = TREE_NEAR_M
		mmi.material_override = tree_material()      # the same look; its own uniforms (canopy_cut)
		var far := _mmi(root, "%s_far_%s_%s" % [vname2, parts[0], parts[1]], bank.meshes[vname2 + Bank.FAR_SUFFIX] as Mesh, list2)
		far.position = centre
		far.visibility_range_begin = TREE_NEAR_M
		if far_trees_256:
			var gk := "%s|%d|%d" % [vname2, int(parts[0]) / 2, int(parts[1]) / 2]
			if not far_groups.has(gk):
				far_groups[gk] = []
			(far_groups[gk] as Array).append([far, centre, list2])
	if far_trees_256:
		_group_far_trees(root, far_groups)
	for rk2: String in under:
		var rp := rk2.split("|")
		var ucentre := Vector3((float(int(rp[0])) + 0.5) * REGION_M - 256.0, 0.0, (float(int(rp[1])) + 0.5) * REGION_M - 256.0)
		var ub: Kit.Batch = under[rk2]
		if ub.is_empty():
			continue
		# Vertices are in world space; the node sits at the region centre so its range measures from there.
		var umi := MeshInstance3D.new()
		umi.name = "under_%s_%s" % [rp[0], rp[1]]
		ub.shift(-ucentre)
		umi.mesh = ub.commit(material(), glow_material())
		umi.position = ucentre
		umi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		umi.visibility_range_end = UNDER_RANGE_M + REGION_M * 0.71
		umi.visibility_range_end_margin = 12.0
		umi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(umi)
	# Tree shadows: one shadow-only MultiMesh per species, holding the trees near the local players' cameras.
	for tn: String in (Bank.TREES if field_nodes == null else []):
		if not _tree_hash.has(tn):
			continue
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.mesh = bank.meshes[tn] as Mesh
		smm.instance_count = SHADOW_CAP
		smm.visible_instance_count = 0
		var smi := MultiMeshInstance3D.new()
		smi.name = "%s_shadow" % tn
		smi.multimesh = smm
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(smi)
		_tree_shadow[tn] = smi
	stats["tree_tris_if_all_near"] = tri_near
	stats["trees"] = tree_n
	stats["undergrowth"] = under_n
	# Walls, hedges and fences gather grass along their feet.
	var plan0: RefCounted = landscape.site_plan
	if plan0 != null:
		for run: Dictionary in plan0.get("runs"):
			for bp: Vector2 in (run["pts"] as PackedVector2Array):
				_edge_cells[Vector2i(int(floor(bp.x / 4.0)), int(floor(bp.y / 4.0)))] = true
	var tuft_mean := bank.group_mean(&"tuft")
	_tuft_inv = Color(1.0 / maxf(tuft_mean.r, 0.001), 1.0 / maxf(tuft_mean.g, 0.001), 1.0 / maxf(tuft_mean.b, 0.001), 1.0)
	# ---- ground cover: 2 m patches per 64 m cell and family, worker threads do the plateau checks
	var cells := F.TILES * F.TILES
	var out: Array = []
	out.resize(cells)
	LoadTrace.add("flora.meshes", lt)
	lt = Time.get_ticks_usec()
	var grp := WorkerThreadPool.add_group_task(_cover_task.bind(out), cells, -1, true, "voxel cover")
	LoadTrace.wait_group(grp)
	LoadTrace.add("flora.cover_wait", lt)
	lt = Time.get_ticks_usec()
	var cover_n := 0
	for t in cells:
		var fam: Dictionary = (out[t] as Array)[0]
		var tints: Dictionary = (out[t] as Array)[1]
		for vname3: String in fam:
			var list: Array = fam[vname3]
			if list.is_empty():
				continue
			cover_n += list.size()
			for tx1: Transform3D in list:
				ground_layer.append([vname3, tx1])
				_count(tx1.origin.x, tx1.origin.z, "cover")
			if GroundCarpet.on():
				continue                                  # drawn as shaped plants round each lens (world/nature/ground_carpet.gd)
			var mmi2 := _mmi(root, "%s_c%d" % [vname3, t], bank.meshes[vname3] as Mesh, list, tints.get(vname3, []) as Array)
			mmi2.visibility_range_end = COVER_RANGE_M
			mmi2.visibility_range_end_margin = 10.0
			mmi2.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	stats["cover_patches"] = cover_n
	LoadTrace.add("flora.cover_nodes", lt)
	set_process(true)


## Belorgard's flora as fine shaped plants, handed to the FloraField: near, middle, and its page's far trees.
func _field_flora(buckets: Dictionary) -> void:
	var by := {}
	for key: String in buckets:
		var v := key.get_slice("|", 2)
		if not by.has(v):
			by[v] = []
		(by[v] as Array).append_array(buckets[key])
	var far := {}
	for v: String in by:
		var list: Array = by[v]
		field_nodes.add(v, FloraField.packs(list))
		if not bank.is_tree(v):
			for tx0: Transform3D in list:
				ground_layer.append([v, tx0])
			continue
		_tree_hash[v] = {}
		var fb := PackedFloat32Array()
		for tx: Transform3D in list:
			var hk := Vector2i(int(floor(tx.origin.x / SHADOW_CELL_M)), int(floor(tx.origin.z / SHADOW_CELL_M)))
			if not (_tree_hash[v] as Dictionary).has(hk):
				_tree_hash[v][hk] = []
			(_tree_hash[v][hk] as Array).append(tx)
		var pk := FloraField.packs(list)
		for ck: Vector2i in pk:
			fb.append_array(pk[ck])
		var fk := bank.far_key(v)
		if not far.has(fk):
			far[fk] = PackedFloat32Array()
		far[fk].append_array(FloraField._sized(fb, bank.far_scale(v)))
	field_nodes.add_far(Vector2i.ZERO, far)


## Far trees per species per 256 m (far_trees_256): the four 128 m regions' far MultiMeshes of a species are joined
## by one for their 2 x 2 group, which draws beyond the middle distance in their place. A region's near trees stop
## TREE_NEAR_M from their box's centre; the group's MultiMesh must not start while any of them still draws (one tree
## as two meshes), and a region's own far trees must not stop before it has (no tree). With `reach` the furthest a
## region's box centre lies from the group's: the group begins at TREE_NEAR_M + reach + 2 and a region's far trees
## end at TREE_NEAR_M + 2 * reach + 4. Between the two both draw the same mesh in the same place.
func _group_far_trees(root: Node3D, groups: Dictionary) -> void:
	var keys := groups.keys()
	keys.sort()
	for gk: String in keys:
		var members: Array = groups[gk]
		if members.size() < 2:
			continue
		var gp := gk.split("|")
		var vname := gp[0]
		var mesh: Mesh = bank.meshes[vname + Bank.FAR_SUFFIX]
		var mb := mesh.get_aabb()
		var gcentre := Vector3((float(int(gp[1])) + 0.5) * REGION_M * 2.0 - 256.0, 0.0, (float(int(gp[2])) + 0.5) * REGION_M * 2.0 - 256.0)
		var all: Array = []
		var boxes: Array[AABB] = []
		var whole := AABB()
		for m: Array in members:
			var c: Vector3 = m[1]
			var box := AABB()
			var list: Array = m[2]
			for k in list.size():
				var tx: Transform3D = list[k]
				var w := Transform3D(tx.basis, tx.origin + c) * mb
				box = w if k == 0 else box.merge(w)
				all.append(Transform3D(tx.basis, tx.origin + c - gcentre))
			boxes.append(box)
			whole = box if boxes.size() == 1 else whole.merge(box)
		var reach := 0.0
		for box2 in boxes:
			reach = maxf(reach, box2.get_center().distance_to(whole.get_center()))
		for m2: Array in members:
			(m2[0] as MultiMeshInstance3D).visibility_range_end = TREE_NEAR_M + 2.0 * reach + 4.0
		# One buffer write (RegionPager._mmi), so a headless server keeps the instances and the box can be read back.
		var far := RegionPager._mmi(root, "%s_far256_%s_%s" % [vname, gp[1], gp[2]], mesh, all)
		far.position = gcentre
		far.visibility_range_begin = TREE_NEAR_M + reach + 2.0
	stats["far_tree_groups"] = keys.size()


## P1 perf: a flora body holds thousands of box shapes; the physics server frees a body by removing its shape 0
## until none is left (each removal shifts the rest), which took 2.4 s on the valley's teardown at every Flagon door.
## Removing them from the last one first is linear. Only the server's shapes go; the nodes are being freed anyway.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		CraftCellPatch.cancel_all(self)
		release_flora_collision()


func release_flora_collision() -> void:
	for path: NodePath in [^"FloraCollision", ^"FloraWood"]:
		var croot := get_node_or_null(path)
		if croot == null:
			continue
		for b: Node in croot.get_children():
			if b is CollisionObject3D:
				release_shapes(b as CollisionObject3D)


static func release_shapes(b: CollisionObject3D) -> void:
	var rid := b.get_rid()
	for i in range(PhysicsServer3D.body_get_shape_count(rid) - 1, -1, -1):
		PhysicsServer3D.body_remove_shape(rid, i)


## Trees, rocks, thickets and deadfall collide: one static body per 128 m region, its boxes (Bank.boxes) shared
## between every instance of a variant. No child nodes: the shapes hang on the body's shape owners.
func _build_flora_collision(buckets: Dictionary) -> void:
	var shapes := {}                    # "name|k" -> its shape
	var bodies := {}                    # "rx|rz" -> StaticBody3D; what a shot flies through on another, "rx|rz|open"
	var croot := Node3D.new()
	croot.name = "FloraCollision"
	add_child(croot)
	var woods := Node3D.new()           # boxes for shots alone, inside the others: apart, so that whoever reads the plants there finds each once
	woods.name = "FloraWood"
	add_child(woods)
	var n := 0
	for key: String in buckets:
		var parts := key.split("|")
		var vname := parts[2]
		var bl: Array = bank.boxes_for(vname)
		if bl.is_empty():
			if not bank.spans_for(vname).is_empty():
				for at: Transform3D in buckets[key]:
					shrub_at.append(Vector2(at.origin.x, at.origin.z))
			continue
		var sc := Bank.TREE_SCALE if vname in Bank.TREES else 1.0
		var fine := Bank.Fine.on()
		for xf: Transform3D in buckets[key]:
			var rot := xf.basis.orthonormalized()
			var qs := xf.basis.x.length() if fine else sc
			for k in bl.size():
				var open := Bank.lets_through(bl[k])
				var wood := Bank.only_shots(bl[k])
				var bkey := parts[0] + "|" + parts[1] + ("|open" if open else ("|wood" if wood else ""))
				if not bodies.has(bkey):
					var body := StaticBody3D.new()
					body.name = "Flora_%s_%s%s" % [parts[0], parts[1], "_open" if open else ("_wood" if wood else "")]
					body.collision_layer = 1
					body.collision_mask = 0
					if open:
						body.set_meta(Bank.SHOTS_PASS, true)
					(woods if wood else croot).add_child(body)
					bodies[bkey] = body
				var b: StaticBody3D = bodies[bkey]
				var skey := "%s|%d|%.2f" % [vname, k, qs]
				if not shapes.has(skey):
					shapes[skey] = Bank.shape_of((bl[k][1] as Vector3) * qs, Bank.is_round(bl[k]), Bank.corners_of(bl[k]))
				var o := b.create_shape_owner(b)
				b.shape_owner_add_shape(o, shapes[skey] as Shape3D)
				b.shape_owner_set_transform(o, Transform3D(rot * Bank.lie_of(bl[k]), xf * (bl[k][0] as Vector3)))
				n += 0 if wood else 1
	stats["flora_col_boxes"] = n


## Ground cover for one 64 m tile. Grass is not sown evenly: a slow noise field opens bare lawns and gathers
## clumps, and it thickens along road verges, banks, walls and under trees. Each patch is jittered off the lattice
## and tinted to the ground it stands on, so the sward reads as part of the turf.
func _cover_task(t: int, out: Array) -> void:
	var s := world_seed
	var ti := posmod(t, F.TILES)
	var tj := int(t / float(F.TILES))
	var fam := {"ferns": [], "reeds": [], "wheat": [], "crop": []}
	var tints := {}
	for g in Bank.GRASS:
		fam[g] = []
		tints[g] = []
	var winter := is_instance_valid(_home_look) and bool(_home_look.wear.get("winter", false))
	var no_ferns := is_instance_valid(_home_look) and bool(_home_look.wear.get("no_ferns", false))
	var tall_set: Array = [["grass_c", "grass_b", "grass_c"], ["grass_c", "grass_e", "grass_b"], ["grass_b", "grass_e", "grass_b"]][posmod(ti + tj * 2, 3)]
	var low_set: Array = [["grass_a", "grass_d", "grass_a"], ["grass_a", "grass_b", "grass_d"], ["grass_d", "grass_e", "grass_a"]][posmod(ti + tj, 3)]
	for pj in 32:
		for pi in 32:
			var gi := ti * 32 + pi
			var gj := tj * 32 + pj
			var x := snappedf(field.x0 + (float(gi) + 0.2 + 0.6 * _h2(gi, gj, s + 34)) * 2.0, 1.0 / 16.0)
			var z := snappedf(field.z0 + (float(gj) + 0.2 + 0.6 * _h2(gi, gj, s + 35)) * 2.0, 1.0 / 16.0)
			if not _page and (absf(x) > 254.5 or absf(z) > 254.5):
				continue
			var mat := field.mat_at(x, z)
			var p := 0.0
			var vname := ""
			var roll := _h2(gi, gj, s + 31)
			var pick := _h2(gi, gj, s + 32)
			var grassy := false
			if mat == F.Mat.MEADOW:
				p = 0.30
				grassy = true
			elif mat == F.Mat.LUSH:
				p = 0.46
				grassy = true
			elif mat == F.Mat.DRY:
				p = 0.15
				grassy = true
			elif mat == F.Mat.VERGE:
				p = 0.5
				grassy = true
			elif mat == F.Mat.FOREST or mat == F.Mat.MOSS:
				p = 0.42
				vname = "ferns" if pick < 0.7 else ""
				grassy = vname == ""
			elif mat == F.Mat.STUBBLE:
				p = 0.93
				vname = "wheat"
			elif mat == F.Mat.SOIL:
				p = 0.6
				vname = "crop"
			elif mat == F.Mat.SAND or mat == F.Mat.GRAVEL:
				p = 0.55 if field.river_edge_at(x, z) < 2.5 else 0.0
				vname = "reeds"
			if no_ferns and vname == "ferns":
				p = 0.0
			if winter and vname != "":          # the crops are in and the ferns are dead: stubble pokes through the snow
				p = 0.3 if vname == "wheat" else 0.0
			if p <= 0.0:
				continue
			var road := field.road_edge_at(x, z)
			var edge := 0.0
			if grassy:
				# Clumps and lawns, then the edges.
				var clump := ValleyLandscapeBuilder._vnoise(x * 0.055 + 4.0, z * 0.055 - 9.0, s + 611) * 0.65 + ValleyLandscapeBuilder._vnoise(x * 0.19 - 2.0, z * 0.19 + 5.0, s + 617) * 0.35
				p *= 0.25 + 1.5 * F._sstep(0.38, 0.62, clump)
				if road > 0.9 and road < 3.6:
					edge = maxf(edge, 0.45)
				var river := field.river_edge_at(x, z)
				if river > 0.3 and river < 4.5:
					edge = maxf(edge, 0.4)
				var cc := Vector2i(int(floor(x / 4.0)), int(floor(z / 4.0)))
				if _tree_cells.has(cc):
					edge = maxf(edge, 0.5)
				if _edge_cells.has(cc):
					edge = maxf(edge, 0.55)
				p = minf(p + edge, 0.92)
			if flora_k != 1.0 and vname != "wheat" and vname != "crop":
				p = minf(p * flora_k, 0.96)
			if roll >= p:
				continue
			if not field.is_flat(x, z, 1.0, 1.0):
				continue
			if road < 1.1 and mat != F.Mat.VERGE:
				continue
			if not _clear_of_keepouts(x, z, 0.5):
				continue
			var rot := int(_h2(gi, gj, s + 33) * 4.0)
			var xf := Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(x, field.surface_at(x, z), z))
			if grassy:
				# Tall forms at the edges and in lush ground, thin ones in dry and open ground, flowers sparse.
				var flower_p := 0.05 + (0.09 if mat == F.Mat.LUSH else 0.0) + (0.05 if edge > 0.0 else 0.0)
				# A tile draws three forms and one flower (each form is a draw call per tile in range); which three
				# changes from tile to tile, so all five show across any view.
				var pk := int(pick * 97.0)
				if pick < flower_p and not winter:
					vname = "flowers_a" if posmod(t, 2) == 0 else "flowers_b"
				elif edge > 0.0 or mat == F.Mat.LUSH:
					vname = String(tall_set[posmod(pk, 3)])
				elif mat == F.Mat.DRY:
					vname = String(low_set[posmod(pk, 3)])
				else:
					vname = String([low_set[0], tall_set[0], low_set[1], low_set[0], tall_set[1], low_set[1]][posmod(pk, 6)])
				var gms := field.cell_m(int(floor((x - field.x0) * F.INV_CELL)), int(floor((z - field.z0) * F.INV_CELL)))
				var gc := M.top_color(gms) if not is_instance_valid(_home_look) else _home_look.ground_colour(x, field.surface_at(x, z), z, gms, false)
				# Nine tenths of the way to the ground's own colour, a touch brighter so blades still catch light.
				var k := 1.10 + 0.10 * _h2(gi, gj, s + 36)
				(tints[vname] as Array).append(Color(lerpf(1.0, gc.r * _tuft_inv.r, 0.9) * k, lerpf(1.0, gc.g * _tuft_inv.g, 0.9) * k, lerpf(1.0, gc.b * _tuft_inv.b, 0.9) * k, 1.0))
			(fam[vname] as Array).append(xf)
	_kerb_grass(ti, tj, low_set, fam, tints)
	out[t] = [fam, tints]


## Grass that leans over the village's kerbs in clumps, so the lawn's border is broken turf and not a flight of cell
## steps. The tile's own low forms: no mesh and no draw call more.
func _kerb_grass(ti: int, tj: int, low_set: Array, fam: Dictionary, tints: Dictionary) -> void:
	const STEP := 0.625
	const PER_TILE := 103
	var s := world_seed
	for pj in PER_TILE:
		for pi in PER_TILE:
			var gi := ti * PER_TILE + pi
			var gj := tj * PER_TILE + pj
			var x := snappedf(-256.0 + float(ti) * 64.0 + (float(pi) + 0.25 + 0.5 * _h2(gi, gj, s + 141)) * STEP, 1.0 / 16.0)
			var z := snappedf(-256.0 + float(tj) * 64.0 + (float(pj) + 0.25 + 0.5 * _h2(gi, gj, s + 142)) * STEP, 1.0 / 16.0)
			if x * x + z * z > (F.TOWN_R + 4.0) * (F.TOWN_R + 4.0):
				continue
			var road := field.road_edge_at(x, z)
			if road < 0.06 or road > 0.62 or field.square_weight(x, z) > 0.0:
				continue
			var mat := field.mat_at(x, z)
			if mat != F.Mat.VERGE and mat != F.Mat.MEADOW and mat != F.Mat.LUSH:
				continue
			if _h2(gi, gj, s + 143) > 0.28 + 1.1 * F._sstep(0.36, 0.60, ValleyLandscapeBuilder._vnoise(x * 0.33 + 1.0, z * 0.33 - 3.0, s + 619)):
				continue
			if not field.is_flat(x, z, 0.5, 0.5) or not _clear_of_keepouts(x, z, 0.4):
				continue
			var vname := String(low_set[int(_h2(gi, gj, s + 144) * 2.99)])
			var big := 0.55 + 0.35 * _h2(gi, gj, s + 145)
			(fam[vname] as Array).append(Transform3D(Basis(Vector3.UP, float(int(_h2(gi, gj, s + 146) * 4.0)) * PI * 0.5).scaled(Vector3.ONE * big),
					Vector3(x, field.surface_at(x, z), z)))
			var gms := field.cell_m(int(floor((x + F.HALF) * F.INV_CELL)), int(floor((z + F.HALF) * F.INV_CELL)))
			var gc := M.top_color(gms) if not is_instance_valid(_home_look) else _home_look.ground_colour(x, field.surface_at(x, z), z, gms, false)
			var k := 1.04 + 0.12 * _h2(gi, gj, s + 147)
			(tints[vname] as Array).append(Color(lerpf(1.0, gc.r * _tuft_inv.r, 0.9) * k, lerpf(1.0, gc.g * _tuft_inv.g, 0.9) * k, lerpf(1.0, gc.b * _tuft_inv.b, 0.9) * k, 1.0))


func _mmi(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array, colours: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i] as Transform3D)
		if mm.use_colors:
			mm.set_instance_color(i, colours[i] as Color)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


func _count(x: float, z: float, kind: String) -> void:
	var k := Vector2i(int(floor((x + 256.0) / 50.0)), int(floor((z + 256.0) / 50.0)))
	if not census.has(k):
		census[k] = {}
	(census[k] as Dictionary)[kind] = int((census[k] as Dictionary).get(kind, 0)) + 1


## The "no bare 50 m cell" measurement. The basin is cut into 50 m cells; a cell counts when at least a quarter of
## it is dry land. It is bare when it holds no tree, no undergrowth, no building, prop, vignette or boundary and
## fewer than 12 patches of ground cover. Returns {cells, bare, bare_list, least} (least = the poorest cell's
## total count of things).
func bare_cells() -> Dictionary:
	var cells := 0
	var bare: Array = []
	var least := 1 << 30
	for cj in 11:
		for ci in 11:
			var dry := 0
			var all := 0
			for sj in 10:
				for si in 10:
					var x := -256.0 + float(ci) * 50.0 + (float(si) + 0.5) * 5.0
					var z := -256.0 + float(cj) * 50.0 + (float(sj) + 0.5) * 5.0
					if absf(x) > 254.0 or absf(z) > 254.0:
						continue
					all += 1
					if field.height_at(x, z) > field.water_level + 0.1:
						dry += 1
			if all < 25 or dry * 4 < all:
				continue
			cells += 1
			var c: Dictionary = census.get(Vector2i(ci, cj), {})
			var solid := int(c.get("tree", 0)) + int(c.get("undergrowth", 0)) + int(c.get("site", 0)) + int(c.get("boundary", 0))
			var total := solid + int(c.get("cover", 0))
			least = mini(least, total)
			if solid == 0 and int(c.get("cover", 0)) < 12:
				bare.append([ci, cj, total])
	return {"cells": cells, "bare": bare.size(), "bare_list": bare, "least": least}


func _process(dt: float) -> void:
	_lod_timer -= dt
	_within_step(dt, _lod_timer <= 0.0)
	if _lod_timer > 0.0:
		return
	_lod_timer = 0.25
	_follow_the_night()
	var focus: Array[Vector3] = []
	if focus_fn.is_valid():
		focus = focus_fn.call()
	if focus.is_empty():
		return
	_refresh_tree_shadows(focus)
	_shadows_by_distance(_craft_cells, focus, CRAFT_SHADOW_M)
	_shadows_by_distance(_relief_tiles, focus, RELIEF_SHADOW_M)
	_cull_from_outside(focus)


## First look, round ten (lead): lit windows carry further at night. As night falls (AtmosphereRig's night factor) the
## valley's one glow mesh (window panes, lamp panes, embers) burns up to NIGHT_GLOW_ENERGY, so a lit window reads from
## across the valley, and each building's own window light reaches NIGHT_LIGHT_REACH times as far, so its pool lies
## out on the road. Only the range: CraftCellPatch owns the lights' energy (a burnt house goes dark). The perf lane's
## culling rules stand: no shadows, the same distance_fade_begin (LIGHT_FADE_M) and fade length, and no new lights.
## By day the lamp glass and the panes are out (QA LOOK_1: at three in the afternoon every window burned): the glow shader's
## `day`; the coals of a forge are not touched, and neither is the light inside a house.
const NIGHT_GLOW_ENERGY := 1.8
const NIGHT_LIGHT_REACH := 1.6
var night_t := 0.0                  # what the window lights were last set to (0 by day, 1 in full night)
const WINDOW_LIGHTS := &"window_light"   # every building's prefab light: this file's, SettlementDress's, RegionSites'
const BY_THE_HOURS := &"valley_by_the_hours"         # what a trade has out while it is open: meta "hours" (_keep_hours)
const LightCasters := preload("res://world/light_caster_sets.gd")
const RoomDaylight := preload("res://world/grammar/room_daylight.gd")
const ROOM_LIGHTS := &"valley_room_lights"          # those of a finely worked room, which throw shadows (_room_shadows)
var _lights_seen := -1               # how many were in the group when last set (a page streamed in: set the new ones)
var _rig_host: Object = null        # the node holding `atmosphere_rig` (LivingValley), found once
var night_override := -1.0          # tools (first_look `nightab`): >= 0 holds the windows at that night factor


func _follow_the_night() -> void:
	if night_override >= 0.0:
		set_night(night_override)
		return
	if _rig_host == null or not is_instance_valid(_rig_host):
		_rig_host = null
		var n: Node = get_parent()
		while n != null:
			if &"atmosphere_rig" in n:
				_rig_host = n
				break
			n = n.get_parent()
		if _rig_host == null:
			return
	var rig: Variant = _rig_host.get(&"atmosphere_rig")
	if not (rig is AtmosphereRig) or not is_instance_valid(rig):
		return
	var count := get_tree().get_node_count_in_group(WINDOW_LIGHTS)
	set_night((rig as AtmosphereRig).get_night_factor(), count != _lights_seen)
	_keep_hours((rig as AtmosphereRig).get_hour())


## Shutters let down and the morning's goods are there from one hour to another, and one walks through the place where they were.
func _keep_hours(hour: float) -> void:
	for n: Node in get_tree().get_nodes_in_group(BY_THE_HOURS):
		var hours: Vector2 = n.get_meta(&"hours")
		var there := hour >= hours.x and hour < hours.y
		if (n as Node3D).visible == there:
			continue
		(n as Node3D).visible = there
		for s: Node in n.find_children("*", "CollisionShape3D", true, false):
			(s as CollisionShape3D).set_deferred(&"disabled", not there)


## A window is one pane with two sides. Seen from the street by day it holds the dim of the room; seen from the room it is where the
## light comes from. The glass cannot know which side the eye is on, so each local camera under a roof between walls is told to the
## glow shader (`within`: where it is, and how far it has come in, 0 to 1).
const WITHIN_MAX := 4
const WITHIN_FADE_S := 0.35
const WITHIN_UP_M := 7.0
const WITHIN_SIDE_M := 11.0
var _within: Array[Vector4] = []
var _within_goal: Array[float] = []


func _within_step(dt: float, look: bool) -> void:
	if look:
		var eyes: Array[Vector3] = []
		if focus_fn.is_valid():
			eyes = focus_fn.call()
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if eyes.is_empty() and cam != null:
			eyes.append(cam.global_position)
		var n := mini(eyes.size(), WITHIN_MAX)
		while _within.size() > n:
			_within.pop_back()
			_within_goal.pop_back()
		for i in n:
			if i >= _within.size():
				_within.append(Vector4.ZERO)
				_within_goal.append(0.0)
			_within[i] = Vector4(eyes[i].x, eyes[i].y, eyes[i].z, _within[i].w)
			_within_goal[i] = 1.0 if under_roof(eyes[i]) else 0.0
	var moved := look
	for i in _within.size():
		var w := move_toward(_within[i].w, _within_goal[i], dt / WITHIN_FADE_S)
		if w != _within[i].w:
			_within[i].w = w
			moved = true
	if moved and visuals:
		var row := PackedVector4Array()
		row.resize(WITHIN_MAX)
		for i in _within.size():
			row[i] = _within[i]
		glow_material().set_shader_parameter(&"within", row)
	if look and visuals:
		_room_shadows()


## The lamps and the hearth of a finely worked room throw shadows while somebody is in it, or stands at its door: elsewhere they are light alone.
const ROOM_SHADOW_M := 9.0
func _rig() -> Object:
	return _rig_host.get(&"atmosphere_rig") as Object if is_instance_valid(_rig_host) else null


func _room_shadows() -> void:
	var rooms: Array[Node3D] = []
	for n: Node in get_tree().get_nodes_in_group(ROOM_LIGHTS) if is_inside_tree() else []:
		var at := (n as Node3D).global_position
		var near := false
		for w: Vector4 in _within:
			near = near or Vector3(w.x, w.y, w.z).distance_to(at) < ROOM_SHADOW_M
		if n is RoomDaylight:
			(n as RoomDaylight).follow(night_t, _rig(), near)
			rooms.append(n as Node3D)
			continue
		if n is OmniLight3D and n.has_meta(&"full"):                 # by day the windows light the room, the lamps are only warm
			var full := float(n.get_meta(&"full"))
			(n as OmniLight3D).light_energy = full * (night_t if bool(n.get_meta(&"night_only", false)) else RoomDaylight.lamp_keeps(night_t, full > 3.0))
		if n is MeshInstance3D:
			(n as MeshInstance3D).visible = near
		elif (n as OmniLight3D).shadow_enabled != near:
			(n as OmniLight3D).shadow_enabled = near
	if rooms.is_empty() or _rig() == null:
		return
	material().set_shader_parameter(&"room_day", (rooms[0] as RoomDaylight).fill_rgb())
	var in_there := 1.0                                 # as far as the one of them who is least in such a room
	for w2: Vector4 in _within:
		var home := rooms.any(func(r: Node3D) -> bool: return (r as RoomDaylight).holds(Vector3(w2.x, w2.y, w2.z)))
		in_there = minf(in_there, w2.w if home else 0.0)
	in_there = in_there if not _within.is_empty() else 0.0
	_rig().call(&"shut_in", 0.88 * in_there, 0.45 * in_there * RoomDaylight.day_of(night_t))


func _by_the_hours(root: Node3D, ware: Dictionary, xf: Transform3D, id: String) -> void:
	var out := MeshInstance3D.new()
	out.name = "Wares_%s_%d" % [id, int(ware["to"])]
	out.transform = xf
	out.set_meta(&"hours", Vector2(float(ware["from"]), float(ware["to"])))
	out.add_to_group(BY_THE_HOURS)
	if visuals:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ware["arrays"])
		mesh.surface_set_material(0, material())
		out.mesh = mesh
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ware.has("body") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.visibility_range_end = 60.0
	if ware.has("body"):
		var b: AABB = ware["body"]
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b.size
		shape.shape = box
		shape.position = b.get_center()
		body.add_child(shape)
		out.add_child(body)
	root.add_child(out)


## Whether an eye at `p` is in a room: something over it, and walls on six sides of eight at least. (Of four sides three were
## not enough: under a tavern's eaves its wall, a cottage over the way and a post made a room of the yard.)
func under_roof(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	if space == null or space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0.0, WITHIN_UP_M, 0.0), 1)).is_empty():
		return false
	var walls := 0
	for k in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 8.0)
		walls += 0 if space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * WITHIN_SIDE_M, 1)).is_empty() else 1
	return walls >= 6


## Sets the lit windows for night factor `t` (0 day .. 1 night); a step under 0.02 is let be.
func set_night(t: float, force := false) -> void:
	t = clampf(t, 0.0, 1.0)
	if not force and absf(t - night_t) < 0.02 and not (t == 0.0 and night_t != 0.0) and not (t == 1.0 and night_t != 1.0):
		return
	night_t = t
	glow_material().set_shader_parameter(&"energy", lerpf(1.0, NIGHT_GLOW_ENERGY, t))
	glow_material().set_shader_parameter(&"day", 1.0 - smoothstep(0.0, 0.35, t))     # lit early in the dusk, out with the dawn
	var reach := lerpf(1.0, NIGHT_LIGHT_REACH, t)
	if not is_inside_tree():
		return
	var lights := get_tree().get_nodes_in_group(WINDOW_LIGHTS)
	_lights_seen = lights.size()
	for l: Node in lights:
		var ol := l as OmniLight3D
		if ol == null:
			continue
		if not ol.has_meta(&"day_range"):
			ol.set_meta(&"day_range", ol.omni_range)
		ol.omni_range = float(ol.get_meta(&"day_range")) * reach


## P1 perf (round eight): with the region on (ring_design), Belorgard seen from another page is drawn as the region
## pager draws its own pages: a mesh only while a local camera is within OUTSIDE_REACH_M (RegionPager.load_m) of its
## box. From Draunbrook's inn door the whole valley behind the forest was drawn (terrain, far trees, crafts: some
## 150 calls). While any local camera is on Belorgard's own page nothing changes, and without the region this never
## runs. Hiding is visibility_range_end set just past the node's begin (each node's own range is restored after).
const OUTSIDE_REACH_M := 416.0
var _out_cull: Array = []           # [GeometryInstance3D, box centre (xz), box half size (xz), its own range end]
var _out_culled := false


## True while every local camera is on another page and the far tiles are not drawn (RegionPager.home_far stands in).
func outside_culled() -> bool:
	return _out_culled


func _cull_from_outside(focus: Array[Vector3]) -> void:
	if ring_design == null or _page:
		return
	var home := RegionGrid.page_at(0.0, 0.0)
	var outside := true
	for f in focus:
		if RegionGrid.page_at(f.x, f.z) == home:
			outside = false
			break
	if not outside and not _out_culled:
		return
	if outside and not _out_culled:
		_out_cull.clear()                # gathered as the player leaves: the valley's meshes as they are now
		for n: Node in find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if field_nodes != null and field_nodes.is_ancestor_of(gi):
				continue                     # the whole world's trees, not the valley's: they go where the lenses go
			var end0 := gi.visibility_range_end
			if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or (end0 > 0.0 and end0 <= OUTSIDE_REACH_M) \
					or gi.name == &"MountainHorizonVista2km" or gi.name == TOWN_NODE:   # the horizon tier stays; and the town, a landmark from every hill
				continue
			var box := gi.global_transform * gi.get_aabb()
			if not box.has_volume() and box.size == Vector3.ZERO:
				continue
			var c := box.get_center()
			_out_cull.append([gi, Vector2(c.x, c.z), Vector2(box.size.x, box.size.z) * 0.5, end0])
	_out_culled = outside
	var r2 := OUTSIDE_REACH_M * OUTSIDE_REACH_M
	for rec: Array in _out_cull:
		if not is_instance_valid(rec[0]):
			continue
		var gi: GeometryInstance3D = rec[0]
		var near := not outside
		if outside:
			var c: Vector2 = rec[1]
			var h: Vector2 = rec[2]
			for f in focus:
				var dx := maxf(absf(f.x - c.x) - h.x, 0.0)
				var dz := maxf(absf(f.z - c.y) - h.y, 0.0)
				if dx * dx + dz * dz < r2:
					near = true
					break
		var want: float = float(rec[3]) if near else maxf(gi.visibility_range_begin, 0.0) + 0.001
		if gi.visibility_range_end != want:
			gi.visibility_range_end = want


## Turns a mesh's shadow on while a local camera is within `reach` metres of its box (centre, half), off beyond.
func _shadows_by_distance(list: Array, focus: Array[Vector3], reach: float) -> void:
	for rec2: Dictionary in list:
		var c2: Vector3 = rec2["centre"]
		var near2 := false
		for f2 in focus:
			var half2 := float(rec2["half"])
			var dx2 := maxf(absf(f2.x - c2.x) - half2, 0.0)
			var dz2 := maxf(absf(f2.z - c2.z) - half2, 0.0)
			if dx2 * dx2 + dz2 * dz2 < reach * reach:
				near2 = true
				break
		var mi3: GeometryInstance3D = rec2["mi"]      # a mesh, or a town's building variants
		var want2 := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi3.cast_shadow != want2:
			mi3.cast_shadow = want2


## Fills the shadow-only tree MultiMeshes with the trees within TREE_SHADOW_M of a local camera. The region
## MultiMeshes never cast: a region is 128 m and would put every tree of five species into every cascade. This set
## is at most five draw calls per cascade wherever the players stand.
func _refresh_tree_shadows(focus: Array[Vector3]) -> void:
	if _tree_shadow.is_empty():
		return
	var moved := focus.size() != _shadow_focus.size()
	if not moved:
		for i in focus.size():
			var d := focus[i] - _shadow_focus[i]
			if d.x * d.x + d.z * d.z > SHADOW_REFRESH_M * SHADOW_REFRESH_M:
				moved = true
				break
	if not moved:
		return
	_shadow_focus = focus.duplicate()
	var reach := TREE_SHADOW_M + SHADOW_REFRESH_M
	var r2 := reach * reach
	for tn: String in _tree_shadow:
		var smi: MultiMeshInstance3D = _tree_shadow[tn]
		var mm := smi.multimesh
		var hash: Dictionary = _tree_hash[tn]
		# One buffer write per species (12 floats a tree, rows of the 3 x 4 transform) instead of a server call per
		# tree: a refill on the highroad at 8 m/s comes about every 0.75 s.
		var buf := PackedFloat32Array()
		buf.resize(SHADOW_CAP * 12)
		var n := 0
		var seen := {}
		for f in focus:
			var c0 := Vector2i(int(floor((f.x - reach) / SHADOW_CELL_M)), int(floor((f.z - reach) / SHADOW_CELL_M)))
			var c1 := Vector2i(int(floor((f.x + reach) / SHADOW_CELL_M)), int(floor((f.z + reach) / SHADOW_CELL_M)))
			for cj in range(c0.y, c1.y + 1):
				for ci in range(c0.x, c1.x + 1):
					var ck := Vector2i(ci, cj)
					if not hash.has(ck):
						continue
					var list: Array = hash[ck]
					for k in list.size():
						if n >= SHADOW_CAP:
							break
						var tx: Transform3D = list[k]
						var dx := tx.origin.x - f.x
						var dz := tx.origin.z - f.z
						if dx * dx + dz * dz > r2:
							continue
						if focus.size() > 1:
							var sk := Vector3i(ci, cj, k)
							if seen.has(sk):
								continue
							seen[sk] = true
						var o := n * 12
						var b := tx.basis
						buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = tx.origin.x
						buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = tx.origin.y
						buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = tx.origin.z
						n += 1
		# Slots past the count are not drawn but still widen the MultiMesh's box: park them on a camera.
		var park := focus[0]
		for k2 in range(n, SHADOW_CAP):
			var o2 := k2 * 12
			buf[o2] = 1.0; buf[o2 + 5] = 1.0; buf[o2 + 10] = 1.0
			buf[o2 + 3] = park.x; buf[o2 + 7] = park.y; buf[o2 + 11] = park.z
		mm.buffer = buf
		_shadow_used[tn] = n
		mm.visible_instance_count = n


# ------------------------------------------------------------------ buildings, vignettes, boundaries

const LIGHT_FADE_M := 46.0
const BOUNDARY_RANGE_M := 230.0       # from the centre of a 128 m block


const TOWN_KEY := 64
const TOWN_NODE := &"Craft_64"
const TOWN_R := 58.0


## Craft is merged per 64 m cell; Belorgard is one chunk of its own (four cells meet at the crossroads).
## Cloud WE: what of Belorgard answers the weather (HamletSky): the washing in one mesh of its own, and each house's windows.
func _answer_sky(root: Node3D, sites: Array, prefab_of: Dictionary, xf_of: Array) -> void:
	var hung := Kit.Batch.new()
	for i in sites.size():
		var st: Dictionary = sites[i]
		var key := CraftJob.key_of(st)
		var pf: Dictionary = prefab_of[key]
		if pf.has("hung_out") and not (pf["hung_out"] as Array).is_empty():
			hung.add_arrays(pf["hung_out"] as Array, xf_of[i] as Transform3D)
		if String(st["kind"]) != "structure" or pf.is_empty():
			continue
		var wins: Array = []
		HamletSky.set_at(HamletSky.learn(key, pf["surfaces"]), xf_of[i] as Transform3D, wins)
		if wins.is_empty():
			continue
		var house := Node3D.new()
		house.name = "Windows_" + String(st["id"])
		house.set_meta(HamletSky.SITE, i)
		HamletSky.mark(house, wins)
		root.add_child(house)
	if hung.is_empty():
		return
	var yards := Node3D.new()
	yards.name = "Yards"
	var mi := MeshInstance3D.new()
	mi.name = HamletSky.WASHING
	mi.mesh = hung.commit(material(), glow_material())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yards.add_child(mi)
	HamletSky.mark(yards, [])
	root.add_child(yards)


func _cell_key(x: float, z: float) -> int:
	if x * x + z * z < TOWN_R * TOWN_R:
		return TOWN_KEY
	return clampi(int((z + 256.0) / CELL_M), 0, 7) * 8 + clampi(int((x + 256.0) / CELL_M), 0, 7)


func _cell_centre(key: int) -> Vector3:
	if key == TOWN_KEY:
		return Vector3.ZERO
	return Vector3((float(key % 8) + 0.5) * CELL_M - 256.0, 0.0, (float(key / 8) + 0.5) * CELL_M - 256.0)


## P1 perf: the craft job whose finished prefabs are read back during the terrain's worker waits, and the read queue.
var _reads_job: RefCounted = null
var _reads_queue: Array[int] = []
var _reads_n := 0


## LoadTrace.idle: reads back one finished prefab's mesh surfaces (a GPU read each; this keeps them off the
## dressing's critical path). false when none is waiting.
func _read_ready_prefab() -> bool:
	if _reads_job == null or not visuals:
		return false
	if _reads_queue.is_empty():
		_reads_queue = _reads_job.call(&"take_ready")
		if _reads_queue.is_empty():
			return false
	var i: int = _reads_queue.pop_front()
	var pm: Dictionary = (_reads_job.get(&"built") as Array)[i]
	if pm.is_empty() or pm.has("surfaces"):
		return true
	var msh: ArrayMesh = pm["mesh"]
	var surfs: Array = []
	for si in msh.get_surface_count():
		surfs.append([msh.surface_get_arrays(si), msh.surface_get_name(si) == "glow"])
	pm["surfaces"] = surfs
	_reads_n += 1
	return true


func _stop_prefab_reads() -> void:
	LoadTrace.idle.erase(_read_ready_prefab)
	_reads_job = null
	_reads_queue = []


## Tells ground and water what lies under the jetty's boards (shaders/include/deck_shade.gdshaderinc); without decks, nothing.
static func deck_shade(decks: Array) -> void:
	for k in 2:
		var at := Vector4.ZERO
		if k < decks.size():
			var r: Rect2 = (decks[k] as Dictionary)["rect"]
			at = Vector4(r.position.x, r.position.y, r.end.x, r.end.y)
		RenderingServer.global_shader_parameter_set([&"deck_a", &"deck_b"][k], at)


## `between`: main-thread work done while the chunks merge on the workers (build() passes the far ring and water).
func _build_dressing(between := Callable()) -> void:
	var plan: RefCounted = landscape.site_plan
	deck_shade(plan.get("decks") if plan != null else [])
	if plan == null:
		_stop_prefab_reads()
		if between.is_valid():
			between.call()
		return
	var _t_dress := Time.get_ticks_msec()
	var root := Node3D.new()
	root.name = "VoxelDressing"
	add_child(root)
	vignette_root = Node3D.new()
	vignette_root.name = "RoadsideVignettes"
	root.add_child(vignette_root)
	var light_n := 0
	var furnished: Array = []                  # its houses' furniture (FineRooms)
	var sites: Array = []
	var skipped := 0
	for s0: Dictionary in plan.get("sites"):
		# Town dressing never stands on a carriageway (a planned spot can land on one when a road is re-routed).
		var p0: Vector2 = s0["pos"]
		if String(s0["kind"]) == "prop" and not bool(s0["vignette"]) and not bool(s0.get("over_road", false)) and field.road_edge_at(p0.x, p0.y) < 0.6:
			skipped += 1
			continue
		sites.append(s0)
	stats["sites_skipped_on_road"] = skipped
	# 1. Unique prefabs are grown on worker threads (each owns its volume). ValleyLandscapeBuilder.prepare() may
	#    have started the job already, so it ran alongside the terrain build.
	var job: CraftJob = landscape.craft_job
	if job == null:
		job = CraftJob.new()
		job.start(plan.get("sites"))
	job.wait()
	_stop_prefab_reads()
	stats["t_read_early"] = _reads_n
	landscape.craft_job = null
	craft = job.craft
	var ukeys: Array = job.keys
	var built: Array = job.built
	var prefab_of := {}
	var tt := Time.get_ticks_msec()
	stats["t_grow"] = tt - _t_dress
	var slow := {}
	var t_first_read := -1
	var pf_new: Array = []          # P1 perf: prefabs read back this run, for the finished prefab cache
	var read_all := visuals
	for i in ukeys.size():
		if int((built[i] as Dictionary).get("grow_ms", 0)) > 1500:
			slow[ukeys[i]] = int((built[i] as Dictionary)["grow_ms"])
		prefab_of[ukeys[i]] = built[i]
		# Reading a mesh back goes through the rendering server: do it here, not on the merge threads.
		var pm: Dictionary = built[i]
		if pm.is_empty():
			continue
		var surfs: Array = pm.get("surfaces", [])
		if read_all and not pm.has("surfaces"):
			var msh: ArrayMesh = pm["mesh"]
			for si in msh.get_surface_count():
				surfs.append([msh.surface_get_arrays(si), msh.surface_get_name(si) == "glow"])
				if t_first_read < 0:
					t_first_read = Time.get_ticks_msec() - tt   # P1 perf: the first read also runs the queued uploads
		if read_all and not bool(pm.get("pf_cached", false)) and not surfs.is_empty():
			pf_new.append([i, surfs])
		if visuals and String(ukeys[i]).contains("|" + HamletSky.LINE + "|") and not surfs.is_empty():      # cloud WE: what hangs on a line comes in from the rain
			var line := HamletSky.split_washing((surfs[0] as Array)[0] as Array)
			pm["hung_out"] = line[1]
			surfs = [[line[0], false]] + surfs.slice(1)
		pm["surfaces"] = surfs if visuals else []
	stats["t_read"] = Time.get_ticks_msec() - tt
	stats["t_read_first"] = t_first_read
	stats["craft_pf_hits"] = job.pf_hits
	job.write_pf_caches(pf_new)
	_pf_job = job
	stats["slow_prefabs"] = slow
	tt = Time.get_ticks_msec()
	# 2. Sites are grouped per chunk; each chunk's meshes are merged on a worker thread.
	var by_cell := {}
	var xf_of: Array = []
	for i in sites.size():
		var st: Dictionary = sites[i]
		var pos: Vector2 = st["pos"]
		var y := float(st["y"]) if st.has("y") else field.height_at(pos.x, pos.y)
		var xf := Transform3D(Basis(Vector3.UP, float(int(st["rot"])) * PI * 0.5), Vector3(pos.x, y, pos.y))
		xf_of.append(xf)
		if st.has("home"):
			var hp: Dictionary = prefab_of[CraftJob.key_of(st)]
			insides[String(st["id"])] = {"xf": xf, "front_door": hp.get("front_door", {}), "looks": hp.get("looks", [])}
		var key := _cell_key(pos.x, pos.y)
		if not by_cell.has(key):
			by_cell[key] = []
		(by_cell[key] as Array).append(i)
	var cell_keys: Array = by_cell.keys()
	var cell_batches: Array = []
	var cell_cols: Array = []
	var cell_glow: Array = []
	var cell_mesh: Array = []
	cell_batches.resize(cell_keys.size())
	cell_cols.resize(cell_keys.size())
	cell_glow.resize(cell_keys.size())
	cell_mesh.resize(cell_keys.size())
	var mat_v := material() if visuals else null
	var mat_g := glow_material() if visuals else null
	var grp2 := WorkerThreadPool.add_group_task(func(ci: int) -> void:
		var bt := Kit.Batch.new()
		var faces := PackedVector3Array()
		for si: int in by_cell[cell_keys[ci]]:
			var st2: Dictionary = sites[si]
			var pf2: Dictionary = prefab_of[CraftJob.key_of(st2)]
			if pf2.is_empty():
				continue
			for sf: Array in pf2["surfaces"]:
				bt.add_arrays(sf[0] as Array, xf_of[si] as Transform3D, bool(sf[1]))
			if visuals and String(st2["kind"]) == "structure":
				HamletSky.learn(CraftJob.key_of(st2), pf2["surfaces"])      # cloud WE: its windows, for the shutters
			var cf: PackedVector3Array = pf2["col"]
			if not cf.is_empty():
				faces.append_array((xf_of[si] as Transform3D) * cf)
		# P1 perf: the cell's mesh is committed here, on the worker (it was 1-1.5 s on the main thread). Its glow
		# faces are held apart, to join the valley's one glow mesh in cell order on the main thread, as before.
		if visuals and not bt.is_empty():
			var gb := Kit.Batch.new()
			bt.move_glow_to(gb)
			cell_glow[ci] = gb
			if not bt.is_empty():
				cell_mesh[ci] = bt.commit(mat_v, mat_g)
		cell_batches[ci] = bt
		cell_cols[ci] = faces,
		cell_keys.size(), -1, true, "voxel craft merge")
	if between.is_valid():
		var tb := Time.get_ticks_msec()
		between.call()
		tt += Time.get_ticks_msec() - tb      # t_merge counts only the wait left after it
	# P1 perf round nine: the field boundaries' pieces are chosen while the chunks merge (they read only the plan,
	# the craft and the field; the main thread only waited here). Their census counts are made below, where they were.
	var tbd := Time.get_ticks_msec()
	var bnd := _boundary_pieces(plan)
	stats["t_bound"] = Time.get_ticks_msec() - tbd
	tt += Time.get_ticks_msec() - tbd
	LoadTrace.wait_group(grp2)
	stats["t_merge"] = Time.get_ticks_msec() - tt
	tt = Time.get_ticks_msec()
	var batches := {}
	var cols := {}
	var glows := {}
	var meshes := {}
	for ci in cell_keys.size():
		batches[cell_keys[ci]] = cell_batches[ci]
		cols[cell_keys[ci]] = cell_cols[ci]
		glows[cell_keys[ci]] = cell_glow[ci]
		meshes[cell_keys[ci]] = cell_mesh[ci]
	var smokers: Array = plan.get("smoke")
	if visuals:
		_answer_sky(root, sites, prefab_of, xf_of)
	built_waters = BuiltWaters.new()
	built_waters.name = "BuiltWaters"
	built_waters.overworld = self
	add_child(built_waters)
	for i in sites.size():
		var st: Dictionary = sites[i]
		var pos: Vector2 = st["pos"]
		var pf: Dictionary = prefab_of[CraftJob.key_of(st)]
		if pf.is_empty():
			continue
		var xf: Transform3D = xf_of[i]
		_count(pos.x, pos.y, "site")
		if (pf.get("front_door", {}) as Dictionary).has("at"):         # the grass grows up to a door, no bush does
			var sill: Vector3 = xf * (pf["front_door"]["at"] as Vector3)
			var way := (xf.basis * Vector3.BACK).normalized() * DOORWAY_M
			keep_lanes.append([Vector2(sill.x, sill.z), Vector2(sill.x + way.x, sill.z + way.z), 2.0])
		var half: Vector2 = st.get("half", Vector2.ZERO)
		if half != Vector2.ZERO:
			keep_rects.append(Rect2(pos - half, half * 2.0))
		elif not bool(st.get("over_road", false)):
			var fp: Vector3 = pf["size"]
			keep_clear.append(Vector3(pos.x, pos.y, maxf(float(st["radius"]), minf(maxf(fp.x, fp.z) * 0.4, 6.0))))
			if is_instance_valid(built_ground):
				built_ground.call(&"add_thing", xf, Vector2(fp.x, fp.z))
		if is_instance_valid(built_ground) and not (pf["col"] as PackedVector3Array).is_empty():
			# What one bumps into, a house's porch and steps too, and it need not lie round the site's middle.
			if not pf.has("col_box"):
				var solid: PackedVector3Array = pf["col"]
				var box := AABB(solid[0], Vector3.ZERO)
				for v: Vector3 in solid:
					box = box.expand(v)
				pf["col_box"] = box
			var cb: AABB = pf["col_box"]
			built_ground.call(&"add_thing", xf * Transform3D(Basis.IDENTITY, cb.get_center()), Vector2(cb.size.x, cb.size.z))
		if pf.has("top") and (pf["top"] as Vector3).is_finite() and String(st["id"]) in smokers:
			chimneys.append(xf * (pf["top"] as Vector3))
		if visuals and pf.has("wheel") and mill_wheel == null:
			var wh: Dictionary = pf["wheel"]
			var wmi := MeshInstance3D.new()
			wmi.name = "MillWheel"
			# Undershot: it reaches a hand and a half into the race under it.
			var axle: Vector3 = xf * (wh["axle"] as Vector3)
			var spec := wh.duplicate()
			spec["radius"] = clampf(axle.y - field.water_level + 0.42, float(wh.get("radius", 1.4)), 3.0)
			wmi.mesh = craft.mill_wheel(spec)
			for si2 in wmi.mesh.get_surface_count():
				wmi.mesh.surface_set_material(si2, material())
			wmi.position = xf * (wh["axle"] as Vector3)
			wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wmi.visibility_range_end = 160.0
			root.add_child(wmi)
			mill_wheel = wmi
			_mill_works(axle, float(spec["radius"]))
		for fl: Dictionary in pf.get("flames", []):
			fires.append([xf * (fl["pos"] as Vector3), float(fl["size"]), bool(fl.get("fine", false))])
		for wa: Dictionary in pf.get("waters", []):
			built_waters.add(BuiltWaters.at_world(wa, xf), visuals)
		if visuals:
			for l: Dictionary in pf["lights"]:
				var ol := OmniLight3D.new()
				ol.light_color = l["color"]
				ol.light_energy = float(l["energy"])
				ol.omni_range = float(l["range"])
				ol.shadow_enabled = false
				ol.distance_fade_enabled = true
				ol.distance_fade_begin = LIGHT_FADE_M
				ol.distance_fade_length = 10.0
				ol.position = xf * (l["pos"] as Vector3)
				ol.set_meta(&"craft_site", i)          # CraftCellPatch: a changed building's lights change with it
				ol.add_to_group(WINDOW_LIGHTS)
				if bool(l.get("casts", false)):
					ol.add_to_group(ROOM_LIGHTS)
					ol.shadow_caster_mask = LightCasters.AREA_LAYER      # the room's own things only: the town's chunks are a hundred million corners to six faces
					ol.shadow_blur = 2.6
					ol.shadow_opacity = float(l.get("shade", 0.85))
					ol.set_meta(&"full", ol.light_energy)
					ol.set_meta(&"night_only", bool(l.get("night", false)))
				root.add_child(ol)
				light_n += 1
		if visuals and pf.has("fine"):
			furnished.append([xf, pf["fine"], FineRooms.style_of(st)])
		for ware: Dictionary in pf.get("wares", []):
			_by_the_hours(root, ware, xf, String(st["id"]))
		if visuals and pf.has("cast"):
			var soup: Array = []
			soup.resize(Mesh.ARRAY_MAX)
			soup[Mesh.ARRAY_VERTEX] = pf["cast"][0]
			soup[Mesh.ARRAY_INDEX] = pf["cast"][1]
			var shade := ArrayMesh.new()
			shade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, soup)
			var caster := MeshInstance3D.new()
			caster.name = "RoomShade_" + String(st["id"])
			caster.mesh = shade
			caster.transform = xf
			caster.layers = LightCasters.AREA_LAYER
			caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			caster.visible = false
			caster.add_to_group(ROOM_LIGHTS)
			root.add_child(caster)
		for storey: Array in [["panes", "RoomDay_", 0.0], ["panes_up", "RoomDayUp_", 3.75]]:
			if not visuals or (pf.get(storey[0], []) as Array).is_empty():
				continue
			var daylight := RoomDaylight.new()
			daylight.name = String(storey[1]) + String(st["id"])
			daylight.transform = xf
			daylight.set_up(pf[storey[0]], LightCasters.AREA_LAYER, float(storey[2]))
			daylight.add_to_group(ROOM_LIGHTS)
			root.add_child(daylight)
		var node := Node3D.new()
		node.name = String(st["id"])
		node.position = xf.origin
		node.rotation.y = float(int(st["rot"])) * PI * 0.5
		node.set_meta(&"site_type", String(st["type"]))
		vignette_root.add_child(node)
		if bool(st["vignette"]):
			node.add_to_group(&"roadside_vignette")
			node.set_meta(&"vignette_type", String(st["type"]))
		for h: Dictionary in pf["hooks"]:
			var mk := Marker3D.new()
			mk.name = String(h["kind"]).replace(":", "_")
			mk.position = h["pos"]
			mk.set_meta(&"hook_kind", String(h["kind"]))
			node.add_child(mk, true)
	for ep: Array in plan.get("extra_pads"):
		var ec: Vector2 = ep[0]
		var eh: Vector2 = ep[4]
		if (int(ep[2]) < 0 or int(ep[2]) == F.Mat.LUSH or int(ep[2]) == F.Mat.DIRT) and float(ep[3]) > field.water_level + 1.0:
			continue                                           # it only levels dry ground: the grass grows on (the mill road's verge stood bald)
		if eh != Vector2.ZERO:
			keep_rects.append(Rect2(ec - eh, eh * 2.0))
		else:
			keep_clear.append(Vector3(ec.x, ec.y, float(ep[1])))
	# The walk up to each landmark (14 m towards the crossroads, where the traveller and the x40 shots stand) is
	# kept clear of trees and thickets, so the landmark is seen and the approach is ground, not a trunk.
	for lk: String in landscape.landmarks:
		var lv: Vector3 = landscape.landmarks[lk]
		var l2 := Vector2(lv.x, lv.z)
		if l2.length() < 20.0:
			continue
		var toward := -l2.normalized()
		for k in range(1, 8):
			var cp := l2 + toward * (2.0 * float(k))
			keep_clear.append(Vector3(cp.x, cp.y, 2.0))
	stats["sites"] = sites.size()
	stats["craft_lights"] = light_n
	var rooms := FineRooms.make(furnished, material(), glow_material())
	if is_instance_valid(rooms):
		root.add_child(rooms)
	dress = CraftCellPatch.index(root, sites, xf_of, by_cell, prefab_of, [TOWN_KEY])
	# Collision for every craft chunk (also in headless runs: the bridge deck, the jetty, walls to walk round).
	var col_tris := 0
	for key0: int in cols:
		var faces0: PackedVector3Array = cols[key0]
		if faces0.is_empty():
			continue
		col_tris += faces0.size() / 3
		if CraftCellPatch.add_site_bodies(dress, key0):
			continue                  # the town: one body per building, so one can change alone (CraftCellPatch)
		var body := StaticBody3D.new()
		body.name = "CraftCollision_%02d" % key0
		body.collision_layer = 1
		body.collision_mask = 0
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces0)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
		root.add_child(body)
	stats["craft_col_tris"] = col_tris
	var b_batches: Dictionary = bnd["batches"]
	var b_cols: Dictionary = bnd["cols"]
	for cp2: Vector2 in (bnd["counts"] as PackedVector2Array):
		_count(cp2.x, cp2.y, "boundary")
	stats["boundary_pieces"] = int(bnd["n"])
	tt = Time.get_ticks_msec()
	var all_glow := Kit.Batch.new()
	for key: int in batches:
		var gb0: Variant = glows[key]
		if gb0 == null or not visuals:
			continue
		(gb0 as Kit.Batch).move_glow_to(all_glow)
		var centre := _cell_centre(key)
		if meshes[key] != null:
			var mi := MeshInstance3D.new()
			mi.name = "Craft_%02d" % key
			mi.mesh = meshes[key] as ArrayMesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			root.add_child(mi)
			_craft_cells.append({"mi": mi, "centre": centre, "half": TOWN_R if key == TOWN_KEY else CELL_M * 0.5})
	# Lamp panes, embers and lit windows of the whole valley: one mesh, out of every shadow pass.
	var glow_mesh := all_glow.take_glow(glow_material())
	if glow_mesh != null and visuals:
		var gmi := MeshInstance3D.new()
		gmi.name = "CraftGlow_all"
		gmi.mesh = glow_mesh
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gmi)
	for key3: int in b_batches:
		var bb: Kit.Batch = b_batches[key3]
		if not bb.is_empty():
			var mi2 := MeshInstance3D.new()
			mi2.name = "Boundary_%02d" % key3
			mi2.mesh = bb.commit(material(), glow_material())
			mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi2.visibility_range_end = BOUNDARY_RANGE_M
			mi2.visibility_range_end_margin = 10.0
			root.add_child(mi2)
		var bfaces: PackedVector3Array = b_cols[key3]
		if not bfaces.is_empty():
			var bbody := StaticBody3D.new()
			bbody.name = "BoundaryCollision_%02d" % key3
			bbody.collision_layer = 1
			bbody.collision_mask = 0
			var bsh := ConcavePolygonShape3D.new()
			bsh.backface_collision = true
			bsh.set_faces(bfaces)
			var bcs := CollisionShape3D.new()
			bcs.shape = bsh
			bbody.add_child(bcs)
			root.add_child(bbody)
	if visuals:
		_build_smoke(root)
		_build_fires(root)
	stats["t_commit"] = Time.get_ticks_msec() - tt


## The field boundaries' pieces on the 0.5 m lattice, one batch per 128 m block (given a visibility range when
## committed): {batches, cols, counts (each piece's census point, in order), n}. Reads only the plan, the craft and the
## field, so it runs while the craft chunks merge on workers.
func _boundary_pieces(plan: RefCounted) -> Dictionary:
	var b_batches := {}
	var b_cols := {}
	var counts := PackedVector2Array()
	var seen := {}
	var piece_n := 0
	var hedge := String(home_look().wear.get("hedge", "hedge")) if home_look() != null else "hedge"
	var dry := home_look() != null and bool(home_look().wear.get("no_ferns", false))      # no moss where nothing keeps damp, nor under snow
	for run: Dictionary in plan.get("runs"):
		var type := String(run["type"])
		type = hedge if type == "hedge" else ("dry_wall" if type == "wall" and dry else type)
		var pts: PackedVector2Array = run["pts"]
		if type == "rail":
			for laid: Dictionary in fences_of(pts, field, seen):
				for sp: Vector3 in PostRail.spots(laid):
					counts.append(Vector2(sp.x, sp.z))
					piece_n += 1
				var mid := (laid["posts"] as PackedVector3Array)[0]
				var key1 := clampi(int((mid.z + 256.0) / REGION_M), 0, 3) * 4 + clampi(int((mid.x + 256.0) / REGION_M), 0, 3)
				if not b_batches.has(key1):
					b_batches[key1] = Kit.Batch.new()
					b_cols[key1] = PackedVector3Array()
				PostRail.draw(laid, craft, b_batches[key1] if visuals else null)
				var ff: PackedVector3Array = b_cols[key1]
				PostRail.solid(laid, ff)
				b_cols[key1] = ff
			continue
		var chain := cells_of(pts)
		for k in chain.size():
			var c2 := chain[k]
			if seen.has(c2):
				continue
			seen[c2] = true
			var wx := (float(c2.x) + 0.5) * 0.5
			var wz := (float(c2.y) + 0.5) * 0.5
			if field.road_edge_at(wx, wz) < 1.2 or field.river_edge_at(wx, wz) < 1.5:
				continue
			var hr := field.height_range(wx, wz, 0.25, 0.25)
			if hr.x < field.water_level + 0.2:
				continue
			if hr.y - hr.x >= 0.75 or Vector2(wx + 14.0, wz - 136.0).length() < preload("res://world/grammar/valley_site_plan.gd").BARROW_OPEN_M:
				continue                  # a fence hung on a cliff's face, or across the barrow's mouth
			var pick := boundary_pick(craft, type, chain, k, int(_h2(c2.x, c2.y, world_seed + 77) * 1000.0))
			if pick.is_empty():
				continue
			var arr: Array = pick[0]
			var rot: int = pick[1]
			var solid_h: float = pick[2]
			var key2 := clampi(int((wz + 256.0) / REGION_M), 0, 3) * 4 + clampi(int((wx + 256.0) / REGION_M), 0, 3)
			if not b_batches.has(key2):
				b_batches[key2] = Kit.Batch.new()
				b_cols[key2] = PackedVector3Array()
			if visuals:
				(b_batches[key2] as Kit.Batch).add_arrays(arr, Transform3D(Basis(Vector3.UP, float(rot) * PI * 0.5), Vector3(wx, hr.x, wz)))
			counts.append(Vector2(wx, wz))
			# A 0.5 m box per piece: walls, hedges and fences stop the hero and the camera.
			var bf: PackedVector3Array = b_cols[key2]
			_box_faces(bf, Vector3(wx - 0.25, hr.x - 0.25, wz - 0.25), Vector3(wx + 0.25, hr.x + solid_h, wz + 0.25))
			b_cols[key2] = bf
			piece_n += 1
	return {"batches": b_batches, "cols": b_cols, "counts": counts, "n": piece_n}


## The cells of the 0.5 m lattice a run goes through, in order, side by side.
static func cells_of(pts: PackedVector2Array) -> Array[Vector2i]:
	var prev := Vector2i(1 << 20, 0)
	var chain: Array[Vector2i] = []
	for p: Vector2 in pts:
		var c := Vector2i(int(floor(p.x * 2.0)), int(floor(p.y * 2.0)))
		if prev.x == (1 << 20):
			chain.append(c)
			prev = c
			continue
		while prev != c:
			if prev.x != c.x:
				prev.x += signi(c.x - prev.x)
			else:
				prev.y += signi(c.y - prev.y)
			chain.append(prev)
	return chain


## Every half metre where a rail of `runs` really stands: the same stretches _boundary_pieces lays (BuiltGround: plants keep off those, not
## off the whole trail).
static func rail_spots(runs: Array, f: VoxelTerrainField) -> PackedVector2Array:
	var out := PackedVector2Array()
	var seen := {}
	for run: Dictionary in runs:
		if String(run["type"]) != "rail":
			for c in cells_of(run["pts"]):
				seen[c] = true
			continue
		for laid: Dictionary in fences_of(run["pts"], f, seen):
			for sp: Vector3 in PostRail.spots(laid):
				out.append(Vector2(sp.x, sp.z))
	return out


## The stretches of post and rail along a run's line (PostRail.lay): it breaks at a road, at the water, on a step of the ground, at the
## barrow's mouth and where a boundary stands already (`seen`: 0.5 m cells taken, filled as it goes). It stands only where the way needs
## it, before a drop (guards_drop): a rail along an even wood keeps nothing in and nobody back.
static func fences_of(pts: PackedVector2Array, f: VoxelTerrainField, seen: Dictionary, everywhere := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var needed := PackedByteArray()
	needed.resize(pts.size())
	for i in pts.size():
		needed[i] = 1 if everywhere or guards_drop(pts[i], pts[maxi(i - 1, 0)], pts[mini(i + 1, pts.size() - 1)], f) else 0
	needed = _in_stretches(needed)
	var cur := PackedVector2Array()
	var mine := {}
	var ground := func(x: float, z: float) -> float: return f.height_range(x, z, 0.25, 0.25).x
	var stepped := 0
	for i in pts.size() * 2 - 1:
		var p := pts[i / 2] if i % 2 == 0 else (pts[i / 2] + pts[i / 2 + 1]) * 0.5
		var c := Vector2i(int(floor(p.x * 2.0)), int(floor(p.y * 2.0)))
		var free := needed[i / 2] == 1 and needed[(i + 1) / 2] == 1 and (not seen.has(c) or mine.has(c)) and f.road_edge_at(p.x, p.y) >= 1.2 and f.river_edge_at(p.x, p.y) >= 1.5 \
			and Vector2(p.x + 14.0, p.y - 136.0).length() >= SitePlan.BARROW_OPEN_M
		if free:
			var hr := f.height_range(p.x, p.y, 0.25, 0.25)
			free = hr.x >= f.water_level + 0.2 and hr.y - hr.x < 0.75
			if not free and hr.x >= f.water_level + 0.2 and not cur.is_empty() and stepped < RAIL_STEP and i < pts.size() * 2 - 2:
				stepped += 1                      # one step of the ground is no end: no post on it, the rail goes over
				continue
		if free:
			stepped = 0
			seen[c] = true
			mine[c] = true
			cur.append(p)
		if (not free or i == pts.size() * 2 - 2) and not cur.is_empty():
			var laid := PostRail.lay(PostRail.line_of(cur), ground)
			if not (laid["bays"] as Array).is_empty():
				out.append(laid)
			cur = PackedVector2Array()
			stepped = 0
	return out


const DROP_M := 1.5                    # so far down within DROP_REACH_M of the rail, on the side away from the way: a man falls, a cart goes over
const DROP_REACH_M := 3.0
const RAIL_LEAST := 5                  # a rail's stretch in metres: less is a post by itself
const RAIL_STEP := 3                   # half metres of a step in the ground a rail goes over
const RAIL_BRIDGE := 6                 # ... and a break in the drop so short is railed too


## Whether the ground falls away beyond `p`, on a rail's line from `a` to `b` beside a way.
static func guards_drop(p: Vector2, a: Vector2, b: Vector2, f: VoxelTerrainField) -> bool:
	var out := (b - a).normalized().orthogonal()
	if f.road_edge_at(p.x + out.x, p.y + out.y) < f.road_edge_at(p.x - out.x, p.y - out.y):
		out = -out
	var here := f.height_at(p.x, p.y)
	for m: float in [1.0, 2.0, DROP_REACH_M]:
		if here - f.height_at(p.x + out.x * m, p.y + out.y * m) >= DROP_M:
			return true
	return false


## `need` (a mark a metre) in whole stretches: short breaks filled, a metre more at either end, what is still short left out.
static func _in_stretches(need: PackedByteArray) -> PackedByteArray:
	var n := need.size()
	var out := PackedByteArray()
	out.resize(n)
	var i := 0
	while i < n:
		if need[i] == 0:
			i += 1
			continue
		var last := i
		var k := i
		while k < n and k - last <= RAIL_BRIDGE:
			if need[k] == 1:
				last = k
			k += 1
		var from := maxi(i - 1, 0)
		var to := mini(last + 1, n - 1)
		if to - from >= RAIL_LEAST:
			for q in range(from, to + 1):
				out[q] = 1
		i = last + 1
	return out


## The boundary piece at `chain[k]` (cells of the 0.5 m lattice, in order along a run): [mesh arrays, quarter turn,
## solid height (m)], or [] where a hedge leaves a gap. Belorgard's runs and a region site's hedge (RegionSites.build,
## on a worker with a craft of its own) both choose their pieces here. `hsh`: the cell's hash, 0..999.
static func boundary_pick(p_craft: Craft, type: String, chain: Array[Vector2i], k: int, hsh: int) -> Array:
	match type:
		"wall", "dry_wall":
			return [p_craft.boundary_piece(type + "_cap" if hsh % 5 == 0 else type, hsh % 6), 0, 0.9]
		"hedge", "thorn_hedge":
			if hsh % 23 == 0:
				return []
			return [p_craft.boundary_piece(type, hsh % 4), 0, 0.8]
	# The fence of a journey from before the rails (RegionSwitch.rails); the others' goes by its line (PostRail).
	var c2 := chain[k]
	var along_x := true
	if k + 1 < chain.size():
		along_x = chain[k + 1].x != c2.x
	elif k > 0:
		along_x = chain[k - 1].x != c2.x
	var turn := k > 0 and k + 1 < chain.size() and (chain[k - 1].x != c2.x) != (chain[k + 1].x != c2.x)
	if k % 4 == 0 or turn:
		return [p_craft.boundary_piece("fence_post", 0), 0, 0.9]
	return [p_craft.boundary_piece("fence_rail_x", hsh % 2), 0 if along_x else 1, 0.9]


## Four walls and a lid (no floor), as collision triangles.
static func _box_faces(out: PackedVector3Array, lo: Vector3, hi: Vector3) -> void:
	var c := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	for q: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		out.append(c[q[0]]); out.append(c[q[1]]); out.append(c[q[2]])
		out.append(c[q[0]]); out.append(c[q[2]]); out.append(c[q[3]])


## Chimney smoke: every chimney's puffs are one MultiMesh of soft cards that voxel_smoke.gdshader lifts, drifts
## with the wind and thins away (1 draw call, no shadows).
func _build_smoke(root: Node3D) -> void:
	if chimneys.is_empty():
		return
	const PUFFS := 26
	var box := QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/grammar/voxel_smoke.gdshader")
	box.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = box
	mm.instance_count = chimneys.size() * PUFFS
	var centre := Vector3.ZERO
	for c: Vector3 in chimneys:
		centre += c
	centre /= float(chimneys.size())
	for ci in chimneys.size():
		for k in PUFFS:
			var i := ci * PUFFS + k
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, chimneys[ci] - centre))
			mm.set_instance_custom_data(i, Color(float(k) / float(PUFFS) + _h2(ci, k, 5) * 0.03, 0.8 + 0.4 * _h2(ci, k, 9), _h2(ci, k, 13), _h2(k, ci, 17)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ChimneySmoke"
	mmi.visibility_range_end = 260.0
	mmi.multimesh = mm
	mmi.position = centre
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-320, -20, -320), Vector3(640, 80, 640))
	root.add_child(mmi)
	stats["chimneys"] = chimneys.size()


## The valley's open fires, every cube of every flame in one MultiMesh (rendering/voxel_fire.gdshader): fire rings, the
## trailhead's baskets, the barrow's bowls and candles, the forge, the braziers, the hall's hearth.
func _build_fires(root: Node3D) -> void:
	_fires_of(root, fires.filter(func(f: Array) -> bool: return not bool(f[2])), "ValleyFires", null)
	_fires_of(root, fires.filter(func(f: Array) -> bool: return bool(f[2])), "HearthFires", _tongue())
	stats["fires"] = fires.size()


## One tongue of a hearth's fire, a voxel high and round zero: what a finely worked room burns in place of cubes.
func _tongue() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof: Array[Vector2] = [Vector2(0.0, -0.5), Vector2(0.36, -0.28), Vector2(0.42, -0.08), Vector2(0.24, 0.2), Vector2(0.0, 0.5)]
	for s in 6:
		var a := Vector2.from_angle(TAU * float(s) / 6.0)
		var b := Vector2.from_angle(TAU * float(s + 1) / 6.0)
		for i in range(1, prof.size()):
			var p := prof[i - 1]
			var q := prof[i]
			for v: Vector3 in [Vector3(a.x * p.x, p.y, a.y * p.x), Vector3(b.x * q.x, q.y, b.y * q.x), Vector3(a.x * q.x, q.y, a.y * q.x),
					Vector3(a.x * p.x, p.y, a.y * p.x), Vector3(b.x * p.x, p.y, b.y * p.x), Vector3(b.x * q.x, q.y, b.y * q.x)]:
				st.add_vertex(v / 16.0)
	return st.commit()


func _fires_of(root: Node3D, fires: Array, called: String, piece: ArrayMesh) -> void:
	if fires.is_empty():
		return
	var many := 1 if piece == null else 2
	var counts: Array = fires.map(func(f: Array) -> int: return (8 if float(f[1]) < 0.5 else 42) * many)
	var cube: Mesh = piece
	if cube == null:
		var box := BoxMesh.new()
		box.size = Vector3.ONE / 16.0
		cube = box
	var sm := ShaderMaterial.new()
	sm.shader = load("res://rendering/voxel_fire.gdshader")
	if piece == null:
		(cube as BoxMesh).material = sm
	else:
		sm.set_shader_parameter(&"grain", Vector2(0.72, 1.9))
		cube.surface_set_material(0, sm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = cube
	mm.instance_count = int(counts.reduce(func(a: int, b: int) -> int: return a + b, 0))
	var i := 0
	for fi in fires.size():
		var n: int = counts[fi]
		for k in n:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, fires[fi][0]))
			mm.set_instance_custom_data(i, Color(fposmod(float(k) / float(n) + _h2(fi, k, 23) * 0.05, 1.0),
					0.0 if n < 10 or k % 2 == 0 else (0.5 if k % 4 == 1 else 1.0), _h2(fi, 3, 29), float(fires[fi][1]) / 4.0))
			i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.name = called
	mmi.visibility_range_end = 800.0        # one set, one draw, for every fire of the valley: in range all over it, not from outside
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-320, -20, -320), Vector3(640, 80, 640))
	root.add_child(mmi)


# ------------------------------------------------------------------ water

const FALLS_TOP_Z := ValleyLandscapeBuilder.FALLS_LIP_Z
const FALLS_FOOT_Z := ValleyLandscapeBuilder.FALLS_POOL_Z
const UPPER_WATER_Y := 10.95
const RUN_OUT_M := 4.5               # so far below the next line the rapid's foam goes on
const UPPER_FOOT_Z := -184.0          # (ground 4) here the open country's river hands over to Belorgard's own water above the falls
var _hands_over := DataRoot.country_on()
const LEDGE_WATER := 0.3            # depth of the sheet running over each ledge (m)


## River, millpond and the northern falls as one stepped mesh on the 0.5 m lattice (1 draw call, no shadows).
## Still water is flat at the water level. The falls themselves are their own curved sheet (`_falls_task`).
var _ice_rects: Array = []              # one tile's ice that bears, each: Array of Rect2i in cells of half a metre
var _water_flow: WaterFlow = null       # the river's and the millrace's current


func _build_water() -> void:
	var falls: Array = [null]
	var ft := WorkerThreadPool.add_task(_falls_task.bind(falls), true, "falls sheet")
	_water_flow = WaterFlow.belorgard(landscape)
	var tiles := F.TILES * F.TILES
	var out: Array = []
	out.resize(tiles)
	home_look()                            # made here, the workers only read it
	var grp := WorkerThreadPool.add_group_task(_water_task.bind(out), tiles, -1, true, "voxel water")
	LoadTrace.wait_group(grp)
	WorkerThreadPool.wait_for_task_completion(ft)
	_mount_falls(falls[0] as Array)
	var batch := Kit.Batch.new()
	for t in tiles:
		var a: Array = out[t]
		if not a.is_empty():
			batch.add_arrays(a, Transform3D.IDENTITY)
			_note_shore(a, t)
	if batch.is_empty():
		return
	var wm := water_material(field.water_level)
	if home_look() != null:
		wm = home_look().water_material(wm)
	_home_water = wm
	if is_instance_valid(_snow_look):
		snow_by(_snow_look)
	wm.set_shader_parameter(&"home_woods", true)
	wm.set_shader_parameter(&"stony", Vector3(ValleyLandscapeBuilder.WATERFALL_CENTER.x + 2.0, -160.0, 26.0))      # the plunge pool
	var mi := MeshInstance3D.new()
	mi.name = "VoxelWater"
	mi.mesh = batch.commit(wm, wm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	stats["water_verts"] = batch.v.size()
	_build_ice()


## In a land of deep winter: 1 where the water is frozen hard enough to walk on, that is where no current reaches (the mill's bay, the
## slack of the bends); 0.5 the thin shelf along both banks of the stream, which looks it and bears nobody; 0 the open channel down
## the middle, with floes. (Any thread.)
func _ice_at(x: float, z: float) -> float:
	if z < FALLS_FOOT_Z + 16.0:
		return 0.0
	var u := _water_flow.aside(x, z) + 0.22 * (ValleyLandscapeBuilder._vnoise(x * 0.16 + 3.0, z * 0.16 - 5.0, 947) - 0.5)
	return 0.5 * smoothstep(0.50, 0.56, u) + 0.5 * smoothstep(1.02, 1.08, u)


var _has_ice := false

## Does the ice under a foot at `at` bear it? (Its slab's top, a hand over or under.)
func on_ice(at: Vector3) -> bool:
	return _has_ice and absf(at.y - field.water_level) < 0.25 and _ice_at(at.x, at.z) > 0.7 \
			and field.height_at(at.x, at.z) < field.water_level


## Is what is drawn at (x, z) the thin shelf, that bears nobody for long? (ValleyWeIce lets it crack under him before it goes.)
func thin_ice(x: float, z: float) -> bool:
	if not _has_ice or field.height_at(x, z) >= field.water_level:
		return false
	var u := _ice_at(x, z)
	return u > 0.3 and u <= 0.75


## What one stands on out there: a slab in the surface, whole cells of half a metre laid together into long boxes.
func _build_ice() -> void:
	const THICK := 0.25
	if home_look() == null or not bool(home_look().wear.get("winter", false)):
		return
	if not is_instance_valid(_water_flow):
		_water_flow = WaterFlow.belorgard(landscape)
	_ice_rects.resize(F.TILES * F.TILES)
	LoadTrace.wait_group(WorkerThreadPool.add_group_task(_ice_task, F.TILES * F.TILES, -1, true, "ice"))
	var body := StaticBody3D.new()
	body.name = "Ice"
	body.collision_layer = 1
	body.collision_mask = 0
	var n := 0
	for rects: Variant in _ice_rects:
		if not (rects is Array):
			continue
		for r: Rect2i in rects as Array:
			var box := BoxShape3D.new()
			box.size = Vector3(float(r.size.x) * 0.5, THICK, float(r.size.y) * 0.5)
			var cs := CollisionShape3D.new()
			cs.shape = box
			cs.position = Vector3((float(r.position.x) + float(r.size.x) * 0.5) * 0.5 + field.x0, field.water_level + 0.02 - THICK * 0.5,
					(float(r.position.y) + float(r.size.y) * 0.5) * 0.5 + field.z0)
			body.add_child(cs)
			n += 1
	_ice_rects = []
	stats["ice_boxes"] = n
	_has_ice = n > 0
	add_child(body)


## One tile's frozen cells as rectangles (any thread).
func _ice_task(t: int) -> void:
	const L := 128
	var li0 := posmod(t, F.TILES) * L
	var lj0 := int(t / float(F.TILES)) * L
	_ice_rects[t] = []
	var th: PackedInt32Array = field.tiles_h[t]
	var mn := 1 << 30
	for k in range(0, th.size(), 5):
		mn = mini(mn, th[k])
	if float(mn) * 0.25 > field.water_level + 0.75:
		return
	var out: Array = []
	var open := {}                         # Vector2i(first, last) of the row above -> the row its rectangle began in
	for j in L + 1:
		var runs := {}
		var i := 0
		while i < L and j < L:
			var a := i
			while i < L and _ice_at((float(li0 + i) + 0.5) * 0.5 + field.x0, (float(lj0 + j) + 0.5) * 0.5 + field.z0) > 0.75 and absf(_water_top(li0 + i, lj0 + j) - field.water_level) < 0.01:
				i += 1
			if i > a:
				runs[Vector2i(a, i)] = true
			else:
				i += 1
		for r: Vector2i in open.keys():
			if not runs.has(r):
				var from: int = open[r]
				out.append(Rect2i(li0 + r.x, lj0 + from, r.y - r.x, j - from))
				open.erase(r)
		for r2: Vector2i in runs:
			if not open.has(r2):
				open[r2] = j
	_ice_rects[t] = out


## The river's whole width at the lip (world x): the sheet pours between these, its edges inside the rock on both sides.
const FALLS_X0 := -92.0
const FALLS_X1 := -77.5
const FALLS_COL_M := 0.5
const SHEET_IN_M := 1.0              # so far the falls of ground 4 run on into the rock at their right side
const FALLS_ROW_M := 0.25
const FALLS_BEND_M := 1.5            # so far before the lip the river begins to bend down
## The drops, upstream to downstream: [lip z, lip y, landing y, how far out it lands (m)]. The water then runs on over the
## ledge to the next lip. The ledges themselves are ValleyLandscapeBuilder.falls_bed's.
const FALLS_DROPS: Array = [
	[ValleyLandscapeBuilder.FALLS_LIP_Z + 0.1, UPPER_WATER_Y + 0.01, 6.6, 1.7],
	[ValleyLandscapeBuilder.FALLS_LEDGE2_Z + 0.1, 6.4, 2.6, 1.5],
	[ValleyLandscapeBuilder.FALLS_POOL_Z + 0.1, 2.4, -1.62, 1.4],
]


## The falls as one curved sheet (and a thin veil just before it): water bends over the lip, drops in an arc, boils over a
## ledge and drops again, three times, into the pool. Where a rock stands in the stream the sheet rides up over it. Only
## drawn: the rock under it, and everything that asks for heights, is the terrain's.
func _falls_task(out: Array) -> void:
	var cols := int((FALLS_X1 - FALLS_X0) / FALLS_COL_M) + 1
	var bends := field.land_rev >= F.SPRAY_REV      # the river bends down over the lip in its last metres, its line uneven in depth and height
	var z0: float = float(FALLS_DROPS[0][0]) - (FALLS_BEND_M + 1.9 if bends else 0.35)
	var z1: float = float(FALLS_DROPS[2][0]) + float(FALLS_DROPS[2][3]) + (1.2 if bends else 0.2)
	var rows := int(ceil((z1 - z0) / FALLS_ROW_M)) + 1
	var y := PackedFloat32Array()
	var steep := PackedFloat32Array()
	var land := PackedFloat32Array()
	y.resize(cols * rows)
	steep.resize(cols * rows)
	land.resize(cols * rows)
	var fell := PackedFloat32Array()      # how far down a drop the water is, 0 at its lip and 1 where it lands
	fell.resize(cols * rows)
	for i in cols:
		var x := FALLS_X0 + float(i) * FALLS_COL_M
		var wob := sin(x * 1.1) * 0.16 + sin(x * 2.7 + 1.0) * 0.09
		var lip_z := (ValleyLandscapeBuilder._vnoise(x * 0.55 + 3.0, 8.0, 6301) - 0.5) * 1.3
		var dip := 0.16 + 0.26 * ValleyLandscapeBuilder._vnoise(x * 0.8 - 5.0, 2.0, 6303) if bends else 0.0
		var drops := FALLS_DROPS
		if bends:                                    # no ledge is a ruled line: each drop starts nearer or farther, higher or lower, along its width
			drops = FALLS_DROPS.duplicate(true)
			for k in [1, 2]:
				var far_n := ValleyLandscapeBuilder._vnoise(x * 0.42 + 9.0 * float(k), 31.0, 6305)
				var high_n := ValleyLandscapeBuilder._vnoise(x * 0.60 - 7.0 * float(k), 17.0, 6307)
				drops[k][0] = float(drops[k][0]) + (far_n - 0.35) * 1.5
				drops[k][1] = float(drops[k][1]) + (high_n - 0.45) * 0.9
		for j in rows:
			var z := z0 + float(j) * FALLS_ROW_M - wob
			var h: float = FALLS_DROPS[0][1]
			var st := 0.0
			if bends:
				z -= lip_z * (1.0 - smoothstep(float(FALLS_DROPS[0][0]), float(FALLS_DROPS[0][0]) + 1.6, z))
				var near_lip := clampf((z - float(FALLS_DROPS[0][0])) / FALLS_BEND_M + 1.0, 0.0, 1.0)
				h -= dip * near_lip * near_lip
				st = 0.3 * near_lip * near_lip
			var la := 0.0
			var dn := 0.0
			for k in 3:
				var d: Array = drops[k]
				if z <= float(d[0]):
					break
				var t := (z - float(d[0])) / float(d[3])
				if t < 1.0:
					dn = t
					if bends and k == 0:
						h = lerpf(float(d[1]) - dip, float(d[2]), t * (0.22 + 0.78 * t))      # it goes on falling as it came over the lip
						st = clampf(0.3 + t * 1.8, 0.0, 1.0)
					else:
						h = lerpf(float(d[1]), float(d[2]), t * t)
						st = clampf(t * 2.2, 0.0, 1.0)
					la = smoothstep(0.72, 1.0, t)
				else:
					var run := (float(drops[k + 1][0]) - float(d[0]) - float(d[3])) if k < 2 else 1.0
					var u := clampf((z - float(d[0]) - float(d[3])) / maxf(0.1, run), 0.0, 1.0)
					h = lerpf(float(d[2]), float(drops[k + 1][1]) if k < 2 else float(d[2]), u)
					st = 0.0
					dn = 0.0
					la = 1.0 - 0.55 * u
			# Over a rock standing in the stream: the water hides the rib and the ledges' broken edges.
			var ground := -1000.0
			for di: int in [-2, -1, 0, 1, 2]:
				for dk: int in [-1, 0, 1]:
					ground = maxf(ground, float(field.cell_h(int(floor((x + 0.25 * di + 256.0) * 4.0)), int(floor((z0 + float(j + dk) * FALLS_ROW_M + 256.0) * 4.0)))) * 0.25)
			if ground + 0.3 > h and ground - h < 5.0 and not (bends and ground > UPPER_WATER_Y) and x > FALLS_X0 + 2.0 and x < FALLS_X1 - 3.0:
				h = minf(ground + 0.3, float(FALLS_DROPS[0][1]))
			y[j * cols + i] = h
			steep[j * cols + i] = st
			land[j * cols + i] = la
			fell[j * cols + i] = dn
	# Water never runs uphill, and a hump spreads into the sheet beside it.
	for j in range(rows - 2, -1, -1):
		for i in cols:
			y[j * cols + i] = maxf(y[j * cols + i], y[(j + 1) * cols + i])
	for _p in 2:
		for j in rows:
			for i in range(1, cols - 1):
				y[j * cols + i] = maxf(y[j * cols + i], (y[j * cols + i - 1] + y[j * cols + i + 1]) * 0.5)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for layer in 2:
		var base := v.size()
		for i in cols:
			var along := 0.0
			for j in rows:
				var k := j * cols + i
				var h: float = y[k]
				var dz: float = y[mini(j + 1, rows - 1) * cols + i] - y[maxi(j - 1, 0) * cols + i]
				var dx: float = y[j * cols + mini(i + 1, cols - 1)] - y[j * cols + maxi(i - 1, 0)]
				var nr := Vector3(-dx / (2.0 * FALLS_COL_M), 1.0, -dz / (2.0 * FALLS_ROW_M)).normalized()
				if j > 0:
					along += Vector2(FALLS_ROW_M, h - y[k - cols]).length()
				var p := Vector3(FALLS_X0 + float(i) * FALLS_COL_M, h, z0 + float(j) * FALLS_ROW_M)
				if bends and i == cols - 1:
					p.x += SHEET_IN_M            # into the grown rock: the shaded side of the old channel stood beside it as a black line
				var side := float(mini(i, cols - 1 - i)) * FALLS_COL_M
				if bends and i < cols - 1 and i * 2 > cols:
					side += SHEET_IN_M           # (it thins out only in there, not before the line)
				v.append(p + nr * (0.16 * float(layer)))
				n.append(nr)
				var comes := smoothstep(0.0, 1.9, float(j) * FALLS_ROW_M) if bends else 1.0      # it comes out of the river's own surface
				c.append(Color(steep[k], land[k], clampf(side / 1.5, 0.0, 1.0) * comes, float(layer)))
				uv.append(Vector2(p.x + 256.0 + 37.0 * float(layer), along))
				uv2.append(Vector2(fell[k], 0.0))
		for i in cols - 1:
			for j in rows - 1:
				var a := base + i * rows + j
				ix.append_array(PackedInt32Array([a, a + rows, a + rows + 1, a, a + rows + 1, a + 1]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	out[0] = arr


func _mount_falls(arr: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/grammar/falls_sheet.gdshader")
	m.set_shader_parameter(&"threads", 1.0 if FallsRock.stands_in(field) else 0.0)
	m.render_priority = 1
	mesh.surface_set_material(0, m)
	var mi := MeshInstance3D.new()
	mi.name = "FallsSheet"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_build_falls_spray()


var falls_growth: Array = []          # what grows on that rock: GroundCarpet lays it


## The rock of the falls' cliff (FallsRock): drawn in the ground's own material, walked on as it is drawn.
func _mount_cliff(job: int, made: Array) -> void:
	falls_growth = []
	if job < 0:
		return
	WorkerThreadPool.wait_for_task_completion(job)
	var got: Dictionary = made[0]
	if got.is_empty():
		return
	add_child(FallsRock.body_of(got))
	if not visuals:
		return
	falls_growth = got["growth"]
	for k in (got["trees"] as Array).size():
		var kind := "birch_a" if k != 1 else "pine_b"
		if bank != null and bank.meshes.has(kind):      # a seedling that found a crack: small, crooked, out over the water
			var mt := MeshInstance3D.new()
			mt.name = "FallsSeedling%d" % k
			mt.mesh = bank.meshes[kind]
			var small := [0.36, 0.24, 0.30][k] as float
			mt.transform = Transform3D(Basis.from_euler(Vector3(0.20, 1.3 + 2.1 * float(k), 0.10)).scaled(Vector3(small, small * 0.9, small)), got["trees"][k])
			mt.visibility_range_end = 120.0
			add_child(mt)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got["arrays"])
	mesh.surface_set_material(0, home_ground_material())
	home_ground_material().set_shader_parameter(&"falls_at", Vector4((FALLS_X0 + FALLS_X1) * 0.5, -170.5, (FALLS_X1 - FALLS_X0) * 0.5, 1.0))
	home_ground_material().set_shader_parameter(&"falls_rock", M.top_color(int(F.Mat.ROCK) * 4 + 2))
	var mi := MeshInstance3D.new()
	mi.name = "FallsRock"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_relief_tiles.append({"mi": mi, "centre": Vector3(-84.0, 0.0, -172.0), "half": 32.0})      # its shadow comes on where the player is near, as the crags' own


## The water material for a body of water at `level`.
static func water_material(level: float) -> ShaderMaterial:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://world/grammar/voxel_water.gdshader")
	wm.set_shader_parameter(&"pool_y", level)
	wm.set_shader_parameter(&"fall_top_y", UPPER_WATER_Y)
	M.ensure_tables()
	for sh: Array in [[&"shore_sand", F.Mat.SAND], [&"shore_stone", F.Mat.GRAVEL], [&"shore_mud", F.Mat.SILT], [&"shore_turf", F.Mat.MEADOW], [&"shore_wood", F.Mat.FOREST]]:
		wm.set_shader_parameter(sh[0], M._top[int(sh[1]) * 4 + 1].linear_to_srgb())
	return wm


## The mill's works: the sluice at the head of the wheel's pit, and the water the wheel throws: drops flung up where its
## floats strike, and a drip off the ones that come up behind.
func _mill_works(axle: Vector3, rad: float) -> void:
	var sl := MeshInstance3D.new()
	sl.name = "MillSluice"
	sl.mesh = craft.mill_sluice()
	for si in sl.mesh.get_surface_count():
		sl.mesh.surface_set_material(si, material())
	sl.position = Vector3(SitePlan.SLUICE.x, field.water_level, SitePlan.SLUICE.y)
	sl.visibility_range_end = 160.0
	add_child(sl)
	# The road's edge between the sluice and the mill has no room for a bank: a wall of dressed stone, ivy over it.
	for v in 3:
		var qm: ArrayMesh = craft.mill_quay(v)
		for si3 in qm.get_surface_count():
			qm.surface_set_material(si3, material())
		var qw := MultiMesh.new()
		qw.transform_format = MultiMesh.TRANSFORM_3D
		qw.mesh = qm
		var at_k: Array[Transform3D] = []
		var n := 0
		for k in SitePlan.MILL_QUAY.size() - 1:
			var qa: Vector2 = SitePlan.MILL_QUAY[k]
			var qb: Vector2 = SitePlan.MILL_QUAY[k + 1]
			if k == SitePlan.MILL_QUAY.size() - 2:
				qb += (qb - qa).normalized() * 2.0            # two metres into the bank: the turf's edge ended in a zigzag beside the wall
			var steps := int(ceil(qa.distance_to(qb) / 1.0))
			var ang := atan2(-(qb - qa).y, (qb - qa).x)
			for q in steps:
				if n % 3 == v:
					var c := qa.lerp(qb, (float(q) + 0.5) / float(steps))
					at_k.append(Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(qa.distance_to(qb) / float(steps) * 1.02, 1.0, 1.0)), Vector3(c.x, field.water_level - 0.5, c.y)))
				n += 1
		qw.instance_count = at_k.size()
		for k in at_k.size():
			qw.set_instance_transform(k, at_k[k])
		var qi := MultiMeshInstance3D.new()
		qi.name = "MillQuay_%d" % v
		qi.multimesh = qw
		qi.custom_aabb = _mm_box(qw)
		qi.visibility_range_end = 220.0
		add_child(qi)
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.045
	box.material = _spray_material()
	var up := ParticleProcessMaterial.new()
	up.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	up.emission_box_extents = Vector3(0.45, 0.05, 0.45)
	up.direction = Vector3(0.0, 1.0, 0.9)
	up.spread = 26.0
	up.initial_velocity_min = 0.8
	up.initial_velocity_max = 2.4
	up.gravity = Vector3(0.0, -7.5, 0.0)
	up.scale_min = 0.5
	up.scale_max = 1.3
	up.color_ramp = _fade_ramp(Color(0.95, 0.98, 1.0), 0.0, 0.9)      # theme-lint: ok (water is water)
	_falls_particles("MillSpray", up, box, 90, 0.6, Vector3(axle.x, field.water_level + 0.05, axle.z + rad * 0.35), 55.0)
	var drip := ParticleProcessMaterial.new()
	drip.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drip.emission_box_extents = Vector3(0.45, rad * 0.45, 0.18)
	drip.direction = Vector3(0.0, -1.0, 0.0)
	drip.spread = 8.0
	drip.initial_velocity_max = 0.4
	drip.gravity = Vector3(0.0, -8.0, 0.0)
	drip.scale_min = 0.35
	drip.scale_max = 0.8
	drip.color_ramp = _fade_ramp(Color(0.90, 0.96, 1.0), 0.0, 0.8)      # theme-lint: ok (water is water)
	_falls_particles("MillDrip", drip, box, 50, 0.65, Vector3(axle.x, axle.y - rad * 0.35, axle.z + rad * 0.80), 45.0)


## The box round all a MultiMesh's instances, given by hand: the renderer (and the draw count, test_draw_call_count) would read them back.
static func _mm_box(mm: MultiMesh) -> AABB:
	var out := AABB()
	var one := mm.mesh.get_aabb()
	for k in mm.instance_count:
		var b := mm.get_instance_transform(k) * one
		out = b if k == 0 else out.merge(b)
	return out.grow(0.1)


## The soft shore (WaterSurface's skin, its corners half a metre apart) lies over the ground at the water: up to a metre over the mill's bank.
## Kept from the building of the water until the bank is planted: what stands there stands on it. Corner -> height.
const BANK_BOX := Rect2(-94.0, -5.0, 22.0, 24.0)
var _shore_y := {}


func _note_shore(a: Array, t: int) -> void:
	if not BANK_BOX.intersects(Rect2(field.x0 + float(posmod(t, F.TILES)) * F.TILE_M, field.z0 + floorf(float(t) / float(F.TILES)) * F.TILE_M, F.TILE_M, F.TILE_M)):
		return
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in v.size():
		if c[i].a < 0.5 and BANK_BOX.has_point(Vector2(v[i].x, v[i].z)):
			_shore_y[Vector2i(roundi(v[i].x * 2.0), roundi(v[i].z * 2.0))] = v[i].y


## The top of what is drawn at (x, z) of that bank: the ground, or the shore over it.
func _bank_top(x: float, z: float) -> float:
	var g := field.surface_at(x, z)
	var c := Vector2i(floori(x * 2.0), floori(z * 2.0))
	var h := PackedFloat32Array()
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		if not _shore_y.has(c + o):
			return g
		h.append(float(_shore_y[c + o]))
	var fx := x * 2.0 - float(c.x)
	var fz := z * 2.0 - float(c.y)
	return maxf(g, lerpf(lerpf(h[0], h[1], fx), lerpf(h[2], h[3], fx), fz))


## The bank beside the mill, planted once the flora's meshes are there.
func _mill_plants() -> void:
	# The bank beside it is dressed by hand: stones in the turf and the shallows, ferns on the slope, reeds at the water. A draw
	# call a kind, no collision.
	var kinds := {"rocks": [], "ferns": [], "reeds": []}
	for k in SitePlan.ROAD_BANK.size() - 1:
		var pa: Vector2 = SitePlan.ROAD_BANK[k]
		var pb: Vector2 = SitePlan.ROAD_BANK[k + 1]
		var side := Vector2(-(pb - pa).y, (pb - pa).x).normalized()
		if side.y < 0.0:
			side = -side                                 # toward the pond
		for q in 13:
			var u := _h2(k, q, 911)
			var down := 0.6 + 4.6 * _h2(k, q, 913)
			var at := pa.lerp(pb, u) + side * down
			if _by_mill_wall(at, 1.2) or _by_watering(at, 1.4):
				continue
			var over := field.height_at(at.x, at.y) - field.water_level
			var kind := "rocks" if _h2(k, q, 915) < 0.42 else "ferns"
			if over < 0.35:
				kind = "reeds" if _h2(k, q, 915) < 0.7 else "rocks"
			(kinds[kind] as Array).append(Vector4(at.x, at.y, (0.32 + 0.45 * _h2(k, q, 917)) if kind == "rocks" else 0.8 + 0.5 * _h2(k, q, 917), TAU * _h2(k, q, 919)))
	for wd: Array in SitePlan.WATERING_DRESS:
		var wat: Vector2 = wd[1]
		(kinds[wd[0]] as Array).append(Vector4(wat.x, wat.y, wd[2], TAU * _h2(roundi(wat.x * 10.0), roundi(wat.y * 10.0), 919)))
	if home_look() != null and bool(home_look().wear.get("no_ferns", false)):
		kinds.erase("ferns")
		if bool(home_look().wear.get("winter", false)):
			kinds.erase("reeds")                         # frozen into the ice
	for kd: String in kinds:
		var list: Array = kinds[kd]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bank.shadow_mesh_of(kd)                # the near form: he stands among them
		if mm.mesh == null or list.is_empty():
			continue
		mm.instance_count = list.size()
		for k in list.size():
			var sp: Vector4 = list[k]
			var top := field.surface_at(sp.x, sp.y) + 0.02 if kd == "rocks" else _bank_top(sp.x, sp.y)      # a stone has no body: it lies in the shore, not in his way
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, sp.w).scaled(Vector3.ONE * sp.z), Vector3(sp.x, maxf(top, field.water_level - 0.35) + 0.02, sp.y)))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "MillBank_" + kd
		mmi.multimesh = mm
		mmi.custom_aabb = _mm_box(mm)
		mmi.visibility_range_end = 120.0
		add_child(mmi)
	_shore_y = {}


## Where the falls land: drops thrown up (particles), a slow soft mist that drifts off the pool, and the rocks at the
## sheet's two sides. Three draw calls; the first two are drawn only near enough to see them.
func _build_falls_spray() -> void:
	var at := Vector3((FALLS_X0 + FALLS_X1) * 0.5, field.water_level + 0.1, float(FALLS_DROPS[2][0]) + float(FALLS_DROPS[2][3]))
	var half := (FALLS_X1 - FALLS_X0) * 0.5 - 2.0
	var drops := ParticleProcessMaterial.new()
	drops.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(half, 0.1, 0.4)
	drops.direction = Vector3(0.0, 1.0, 0.5)
	drops.spread = 24.0
	drops.initial_velocity_min = 1.4
	drops.initial_velocity_max = 3.4
	drops.gravity = Vector3(0.0, -6.5, 0.0)
	drops.scale_min = 0.5
	drops.scale_max = 1.2
	drops.color_ramp = _fade_ramp(Color(0.95, 0.98, 1.0), 0.0, 0.9)
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.07
	box.material = _spray_material()
	_falls_particles("FallsSpray", drops, box, 260, 0.95, at, 90.0)
	_build_falls_mist(at, half)
	_build_falls_rocks()


## Soft drifting mist: one MultiMesh of wide cards (falls_mist.gdshader), most along the pool, some on the two ledges.
func _build_falls_mist(at: Vector3, half: float) -> void:
	const CARDS := 46
	var quad := QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/grammar/falls_mist.gdshader")
	sm.render_priority = 2                            # after the sheet
	quad.material = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = CARDS
	for k in CARDS:
		var from := Vector3(lerpf(-half - 0.6, half - 1.2, (float(k) + _h2(k, 1, 31)) / float(CARDS)), 0.0, 0.0)
		var big := 1.0
		if k % 4 == 3:
			var d: Array = FALLS_DROPS[(k / 4) % 2]
			from.y = float(d[2]) - at.y
			from.z = float(d[0]) + float(d[3]) - at.z
			big = 0.6
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, from))
		mm.set_instance_custom_data(k, Color(_h2(k, 2, 37), big * (0.8 + 0.4 * _h2(k, 3, 41)), _h2(k, 4, 43), _h2(k, 5, 47)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FallsMist"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-14.0, -2.0, -11.0), Vector3(28.0, 18.0, 22.0))
	mmi.visibility_range_end = 170.0
	mmi.position = at
	add_child(mmi)


## Wet boulders where the sheet meets the cliff, at the foot and on each ledge, so water ends among rock and not along a
## cut edge. [x, z, scale, quarter turns]; each sits in the ground or the water under it. One draw call, no collision
## (they stand in the falls, behind the pool).
const FALLS_ROCKS: Array = [[-77.6, -164.7, 1.0, 0], [-79.3, -164.2, 0.62, 1], [-78.2, -168.9, 0.8, 2], [-77.9, -172.9, 0.75, 3],
	[-91.6, -164.8, 0.95, 2], [-90.2, -164.1, 0.55, 3], [-91.4, -168.8, 0.75, 1], [-91.5, -172.8, 0.7, 0], [-85.2, -164.0, 0.5, 1],
	[-79.9, -158.9, 0.42, 1], [-78.3, -161.9, 0.5, 2], [-72.6, -162.2, 0.36, 0], [-70.6, -160.4, 0.3, 3], [-73.4, -153.0, 0.28, 2]]      # and about the spit


func _build_falls_rocks() -> void:
	if field.land_rev >= F.SPRAY_REV:         # the cliff's own blocks stand there: between them the round ones were cones with a lid of turf
		return
	var rock: Mesh = Craft.new().build_prop("falls_rock", 1)["mesh"]
	for si in rock.get_surface_count():
		rock.surface_set_material(si, material())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rock
	mm.instance_count = FALLS_ROCKS.size()
	for i in FALLS_ROCKS.size():
		var r: Array = FALLS_ROCKS[i]
		var bed := float(field.cell_h(int(floor((float(r[0]) + 256.0) * 4.0)), int(floor((float(r[1]) + 256.0) * 4.0)))) * 0.25
		var y := maxf(minf(bed, 8.0), field.water_level - 0.9)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(r[3]) * PI * 0.5).scaled(Vector3.ONE * float(r[2])), Vector3(r[0], y - 0.15, r[1])))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FallsRocks"
	mmi.multimesh = mm
	mmi.custom_aabb = _mm_box(mm)
	mmi.visibility_range_end = 400.0
	add_child(mmi)


static func _fade_ramp(col: Color, peak_at: float, alpha: float) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0 if peak_at > 0.0 else alpha))
	g.set_color(1, Color(col, 0.0))
	if peak_at > 0.0:
		g.add_point(peak_at, Color(col, alpha))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _spray_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _falls_particles(nm: String, pm: ParticleProcessMaterial, mesh: Mesh, amount: int, life: float, at: Vector3, far: float) -> void:
	var gp := GPUParticles3D.new()
	gp.name = nm
	gp.amount = amount
	gp.lifetime = life
	gp.preprocess = life
	gp.process_material = pm
	gp.draw_pass_1 = mesh
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-10.0, -2.0, -4.0), Vector3(20.0, 9.0, 14.0))
	gp.visibility_range_end = far
	gp.position = at
	add_child(gp)


## Water surface height (m) at a world point, or -1000 where the water mesh has no cell.
func water_top_at(x: float, z: float) -> float:
	return _water_top(int(floor((x - field.x0) * 2.0)), int(floor((z - field.z0) * 2.0)))


## The lip beside the falls is rock, for this water and for the open country's river above it (RegionWater.reach_top): the river's last
## strip hung down the cliff there in blue rags.
static func lip_rock(x: float, z: float) -> bool:
	return z > FALLS_TOP_Z - 2.2 and z < FALLS_FOOT_Z and (x < FALLS_X0 - 0.5 or x > FALLS_X1 + 0.5) and absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0


## So far (m) from the river's edge the water above the falls may reach: to where its ground rises out of it. Before ground 4 it was cut at three.
static func upper_reach(f: VoxelTerrainField) -> float:
	return 5.0 if f.land_rev >= F.SPRAY_REV else 3.0


## Whether the ground of this lattice cell, as it is drawn, dips under water at level `w` though none of its steps lies a hand under it. Where
## the shore's skin covers the water's edge nobody sees that; beside bare rock the sheet ended there in the air, in steps of half a metre.
static func runs_out(f: VoxelTerrainField, li: int, lj: int, w: float) -> bool:
	if f.land_rev < F.SPRAY_REV or not cliff_bare(f, f.x0 + (float(li) + 0.5) * 0.5, f.z0 + (float(lj) + 0.5) * 0.5):
		return false
	return drawn_low(f, li, lj) < w - 0.01


## The lowest ground (m) of a lattice cell as it is drawn.
static func drawn_low(f: VoxelTerrainField, li: int, lj: int) -> float:
	var low := 1.0e6
	for k in 9:
		var h := f.bend_at(float(li * 2 + k % 3), float(lj * 2 + int(float(k) / 3.0))) * 0.25
		if not is_nan(h):                  # (a node with no ground to speak of)
			low = minf(low, h)
	return low


## Water top (m) of a lattice cell, or -1000 when dry. Lattice cell (li, lj) covers terrain cells 2li..2li+1.
## With the open country its river has the channel down to UPPER_FOOT_Z (RegionWater.reach): dry here, unless `beyond` asks for the level there.
func _water_top(li: int, lj: int, beyond := false) -> float:
	var lo := 1 << 30
	var hi := -(1 << 30)
	for dj in 2:
		for di in 2:
			var h := field.cell_h(li * 2 + di, lj * 2 + dj)
			lo = mini(lo, h)
			hi = maxi(hi, h)
	var x := (float(li) + 0.5) * 0.5 + field.x0
	var z := (float(lj) + 0.5) * 0.5 + field.z0
	var ground_lo := float(lo) * 0.25
	if z < FALLS_FOOT_Z and absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0:
		var re := field.river_edge_at(x, z)
		if z < FALLS_TOP_Z:
			if lip_rock(x, z) or (z < UPPER_FOOT_Z and _hands_over and not beyond and field.land_rev >= F.SPRAY_REV):
				return -1000.0
			return UPPER_WATER_Y if (re < upper_reach(field) and (ground_lo < UPPER_WATER_Y - 0.1 or runs_out(field, li, lj, UPPER_WATER_Y))) else -1000.0
		var tier := ValleyLandscapeBuilder.falls_bed(z, x) + LEDGE_WATER
		if re < 0.6 and float(hi) * 0.25 < tier - 0.05:
			return tier
		return -1000.0
	return field.water_level if ground_lo < field.water_level - 0.1 else -1000.0


## The bank under the road beside the mill (ValleySitePlan.ROAD_BANK): turf from the road's edge to the water.
static func _mill_bank(x: float, z: float) -> bool:
	if x < -92.5 or x > -74.0 or z < 9.0 or z > 20.5:
		return false
	for bp: Vector2 in SitePlan.ROAD_BANK:
		if bp.distance_squared_to(Vector2(x, z)) < 5.2 * 5.2:
			return true
	return false


## Within `r` of the watering place or the path to it: no bush of the bank grows into it.
func _by_watering(p: Vector2, r: float) -> bool:
	for wp: Array in _watering:
		if (wp[0] as Vector2).distance_to(p) < float(wp[1]) + r:
			return true
	return false


## How trodden the bank is at (x, z), 0..1: bare damp earth on the watering place and the path to it, no turf (WaterSurface.mesh `worn`).
func _trodden(x: float, z: float) -> float:
	var spit := SitePlan.FALLS_SPIT.distance_to(Vector2(x, z))
	if spit < 8.0:                       # the turf thins out toward the bare stone before the falls: it ended there in a row of teeth
		return 1.0 - smoothstep(5.2, 7.6, spit + (ValleyLandscapeBuilder._vnoise(x * 0.9, z * 0.9, 6197) - 0.5) * 1.6)
	if x < -86.0 or x > -72.0 or z < 0.0 or z > 15.0:
		return 0.0
	var out := 0.0
	for wp: Array in _watering:
		out = maxf(out, 1.0 - smoothstep(float(wp[1]) + 0.1, float(wp[1]) + 0.9, (wp[0] as Vector2).distance_to(Vector2(x, z))))
	return out


## The rock of the falls' cliff keeps its hard edge (ground 4): the shore's soft skin hung over it like a cloth, and past the lip into the air.
static func cliff_bare(f: VoxelTerrainField, x: float, z: float) -> bool:
	if f.land_rev < F.SPRAY_REV or z < F.CLIFF_C.y - F.CLIFF_HALF.y - 2.0 or z > FALLS_FOOT_Z or absf(x - F.CLIFF_C.x) > F.CLIFF_HALF.x + 2.0:
		return false
	if z > FALLS_TOP_Z - (0.75 if F.grown_cliff else 3.0):      # (to the lip itself where the bank has no steps: the soft shore ended there three metres short)
		return true
	for dj: float in [-0.25, 0.25]:
		for di: float in [-0.25, 0.25]:
			var m := f.cell_m(int(floor((x + di - f.x0) * 4.0)), int(floor((z + dj - f.z0) * 4.0))) >> 2
			if m == F.Mat.ROCK or m == F.Mat.MOSS or (m == F.Mat.WET and z > UPPER_FOOT_Z - 0.5):      # (damp earth above that is a bank like any other)
				return true
	return false


## Where the shore's skin does not lie: along what is built, and round the plunge pool, whose own bank is stone (F._pool_bank): in soft green
## patches it hung over the steps there, torn at its edge.
func _shore_bare(x: float, z: float) -> bool:
	return _mill_channel(x, z) or cliff_bare(field, x, z) or (field.land_rev >= F.SPRAY_REV and F.stone_at(x, z, 0.3) > -1000) or (field.land_rev >= F.SPRAY_REV and F._pool_shore(x, z + 5.0 * (ValleyLandscapeBuilder._vnoise(x * 0.35, z * 0.35, 6203) - 0.5)))


## The millrace is cut and walled, the spit before the falls is stone: no beach grows there (WaterSurface.mesh `bare`). On the spit the
## shore's turf lay over the flags in soft green patches, round the hero's boots and before the lens.
static func _mill_channel(x: float, z: float) -> bool:
	if SitePlan.FALLS_SPIT.distance_squared_to(Vector2(x, z)) < 5.0 * 5.0:
		return true
	if x < -101.5 or x > -83.0 or z < 11.0 or z > 36.0:
		return false
	var p := Vector2(x, z)
	for k in range(4, SitePlan.RACE.size() - 2):
		if Geometry2D.get_closest_point_to_segment(p, SitePlan.RACE[k], SitePlan.RACE[k + 1]).distance_to(p) < maxf(SitePlan.RACE_HALF[k], SitePlan.RACE_HALF[k + 1]) + 1.3:
			return true
	return _by_mill_wall(p, 1.0)


static func _by_mill_wall(p: Vector2, r: float) -> bool:
	for k in SitePlan.MILL_WALL.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, SitePlan.MILL_WALL[k][0], SitePlan.MILL_WALL[k + 1][0]).distance_to(p) < r:
			return true
	return false


func _water_task(t: int, out: Array) -> void:
	var ti := posmod(t, F.TILES)
	var tj := int(t / float(F.TILES))
	const L := 128
	const W := WaterSurface.G
	# Dry tiles (nothing near the water level, not on the falls) are skipped without looking at every cell.
	var th: PackedInt32Array = field.tiles_h[t]
	var mn := 1 << 30
	for k in range(0, th.size(), 5):
		mn = mini(mn, th[k])
	var tx0 := float(ti) * 64.0 + field.x0
	var tz0 := float(tj) * 64.0 + field.z0
	var near_falls := tz0 < FALLS_FOOT_Z + 1.0 and tx0 < ValleyLandscapeBuilder.WATERFALL_CENTER.x + 41.0 and tx0 + 64.0 > ValleyLandscapeBuilder.WATERFALL_CENTER.x - 41.0
	if float(mn) * 0.25 > field.water_level + 0.75 and not near_falls:
		out[t] = []
		return
	var tops := PackedFloat32Array()
	tops.resize((L + W * 2) * (L + W * 2))
	var any := false
	for j in L + W * 2:
		for i in L + W * 2:
			# Past the valley's border the river runs on: its last cells stand for it, or the border would be a bank, dark and foaming.
			var w := _water_top(clampi(ti * L + i - W, 0, 1023), clampi(tj * L + j - W, 0, 1023), true)
			tops[j * (L + W * 2) + i] = w
			if w > -999.0:
				any = true
	if not any:
		out[t] = []
		return
	var wl := field.water_level
	var falls_x := (FALLS_X0 + FALLS_X1) * 0.5
	var falls_hw := (FALLS_X1 - FALLS_X0) * 0.5
	var churn_at := func(x: float, z: float, _w: float) -> float:
		if z < FALLS_FOOT_Z + 14.0 and z >= FALLS_FOOT_Z - 2.0 and absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 40.0:
			# White where the sheet lands, thinning downstream and to the sides.
			var aside := maxf(0.0, absf(x - falls_x) - falls_hw)
			return (1.0 - smoothstep(FALLS_FOOT_Z + 1.0, FALLS_FOOT_Z + 14.0, z)) * 0.88 * (1.0 - smoothstep(0.0, 7.0, aside))
		if _hands_over and z < UPPER_FOOT_Z + RUN_OUT_M and near_falls and field.land_rev >= F.SPRAY_REV:
			# The rapid's white runs out where the stream lies level: it ended in a line straight across, where the two waters meet.
			return lerpf(0.62, 0.25, smoothstep(0.0, RUN_OUT_M, z - UPPER_FOOT_Z + (ValleyLandscapeBuilder._vnoise(x * 0.45, 3.0, 6211) - 0.5) * 2.0))
		return 0.25 if z < FALLS_TOP_Z and near_falls else 0.0
	var lip := FALLS_TOP_Z - (FALLS_BEND_M if field.land_rev >= F.SPRAY_REV else 0.0)
	var skip := func(zc: float, w: float) -> bool:      # the falls' ledges and the last of the river: the curved sheet is drawn over them (_falls_task)
		if _hands_over and zc < UPPER_FOOT_Z and w > wl + 0.01 and field.land_rev >= F.SPRAY_REV:
			return true                       # the country's river, drawn by RegionWater.reach
		return (w > wl + 0.01 and w < UPPER_WATER_Y - 0.01) or (zc < FALLS_FOOT_Z and zc >= lip and w > wl + 0.01)
	var winter := is_instance_valid(_home_look) and bool(_home_look.wear.get("winter", false))
	out[t] = WaterSurface.mesh(field, tops, ti * L, tj * L, L, L, _water_flow, churn_at, skip, _shore_bare, _mill_bank, _trodden, _ice_at if winter else Callable())
