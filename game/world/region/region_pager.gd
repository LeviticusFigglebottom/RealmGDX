class_name RegionPager
extends Node3D
## Streams the country round Belorgard (B1 S0, docs/slice/b1/PAGING.md): page fields are built on workers when a
## player comes within reach, and 128 m blocks of ground, water, flora and collision come and go round every player.
##
## Who does what:
##   worker tasks   the page field, then one task per block: ground and water meshes, flora and cover MultiMeshes, the
##                  collision heights, all as an off-tree branch (no physics, no scene tree);
##   main thread    `_process` hands finished branches to the tree and builds collision in steps, COMMIT_US a frame.
## The fence: a block whose collision is not live is a solid box (`_fences`), so no body can ever reach ground that
## is not there. At a gallop the load radius keeps it some 400 m ahead of the rider.
## Per player slot: every local player's position is a focus point; nothing here knows "the" player.

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")

var load_m := 416.0                 # a block is wanted inside this distance (the player camera's far plane is 400 m)
var unload_m := 480.0               # ... and let go beyond this
const FIELD_M := 560.0              # a page's field is started inside this distance
const FIELD_DROP_M := 700.0
const COMMIT_US := 1500             # main-thread budget a frame (one step may overrun it)
const JOBS := 2                     # block tasks in flight
const SHAPES_PER_STEP := 48
const FLORA_BODY_M := 32.0           # one static body of tree boxes per cell: a body enters the physics space in one step
const RELIEF_M := 10.0              # a tile with more relief than this is its own mesh and casts a shadow
const FENCE_H := 90.0

enum { IDLE, WORKING, COMMITTING, LIVE, FREEING }


class Page:
	var id := Vector2i.ZERO
	var field: RegionPageField = null
	var task := -1
	var ready := false
	var t0 := 0
	var blocks: Array[Block] = []


class Block:
	var page: Page
	var at := Vector2i.ZERO
	var rect := Rect2()
	var state := 0
	var task := -1
	var out := {}
	var root: Node3D = null
	var bodies: Array[StaticBody3D] = []
	var steps: Array[Callable] = []
	var fence: StaticBody3D = null
	var proxy: MeshInstance3D = null # far-ring style stand-in, shown while the block is not live
	var ground_live := false
	var relief: Array = []
	var trees := {}                  # species -> Array of hash keys this block added
	var t0 := 0


var world: Node = null
var overworld: VoxelOverworld = null
var bel: ValleyLandscapeBuilder = null
var design: RegionDesign = null
var seed_val := 1
var use_native := true
var visuals := true
var open_pages: Array[Vector2i] = [Vector2i(1, 0)]
var pages := {}                       # Vector2i -> Page
var focus_fn := Callable()            # () -> Array[Vector3]
var priority_fn := Callable()         # () -> Array[Vector3]: places a held arrival waits at; the block under each goes first
var log_lines: Array[String] = []     # one line per page or block event (the spike's measurements)
var frame_us := 0                     # main-thread time of the last _process
var commit_frames := PackedFloat32Array()   # whole length (ms) of each frame that committed or freed something, and of the next
var _last_us := 0
var _did := 0
var stats := {"commit_us_max": 0, "step_max": "", "blocks_live": 0, "loaded": 0, "unloaded": 0, "block_job_ms": []}
var _all_blocks: Array[Block] = []
var _commit: Array[Block] = []
var _shapes := {}                     # "variant|k" -> BoxShape3D
var _tables := {}
var _water_mat: ShaderMaterial = null
var _ring_cols := PackedColorArray()


# ------------------------------------------------------------------ before the overworld is built

## Opens the region round a prepared Belorgard: its design, and the strips of neighbour ground along its open borders
## (its own cells are untouched; only its edge meshes and edge collision nodes read the strips).
func prepare(p_bel: ValleyLandscapeBuilder, p_seed: int) -> void:
	var t0 := Time.get_ticks_usec()
	bel = p_bel
	seed_val = p_seed
	design = RegionDesign.new()
	design.setup(bel, seed_val)
	for p in open_pages:
		if absi(p.x) + absi(p.y) == 1:
			var f := RegionPageField.new()
			f.setup_page(design, p, seed_val, use_native)
			f.high_priority = true
			bel.voxel_field.border[p] = f.border_strip(-p)
	stats["prepare_ms"] = (Time.get_ticks_usec() - t0) / 1000


func bounds() -> Rect2:
	var r := RegionGrid.page_rect(Vector2i.ZERO)
	for p in open_pages:
		r = r.merge(RegionGrid.page_rect(p))
	return r


# ------------------------------------------------------------------ in the world

func start(p_world: Node, p_overworld: VoxelOverworld, p_visuals: bool) -> void:
	world = p_world
	overworld = p_overworld
	visuals = p_visuals
	M.ensure_tables()
	_tables = {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
	_water_mat = VoxelOverworld.water_material(RegionDesign.MERE_LEVEL)
	for hx in VoxelOverworld.RING_COLS:
		_ring_cols.append(Color(hx).srgb_to_linear())
	for p in open_pages:
		var pg := Page.new()
		pg.id = p
		pages[p] = pg
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var b := Block.new()
				b.page = pg
				b.at = Vector2i(bx, bz)
				b.rect = RegionGrid.block_rect(p, b.at)
				_set_fence(b, true)
				if visuals:
					b.proxy = _proxy(b)
					add_child(b.proxy)
				pg.blocks.append(b)
				_all_blocks.append(b)
	_build_outer_walls()


func page_field(x: float, z: float) -> RegionPageField:
	var pg: Page = pages.get(RegionGrid.page_at(x, z))
	return pg.field if pg != null and pg.ready else null


## Ground height at a world point outside Belorgard; the design's height while the page is not built.
func ground_y(x: float, z: float) -> float:
	var f := page_field(x, z)
	return f.height_at(x, z) if f != null else design.sample_height(x, z)


func water_y(x: float, z: float) -> float:
	if design._query_river_info(x, z).x > 1.5:
		return -INF
	return RegionDesign.MERE_LEVEL if ground_y(x, z) < RegionDesign.MERE_LEVEL - 0.08 else -INF


func is_walkable(x: float, z: float) -> bool:
	var f := page_field(x, z)
	if f == null or f.height_at(x, z) < RegionDesign.MERE_LEVEL - 0.85:
		return false
	var hr := f.height_range(x, z, 0.5, 0.5)
	return hr.y - hr.x <= 1.0


func ground_live(x: float, z: float) -> bool:
	for b in _all_blocks:
		if b.rect.has_point(Vector2(x, z)):
			return b.ground_live
	return false


# ---- arrivals (docs/slice/b1/SAFETY.md): what ValleyWorld.arrive asks while it holds a body over ground to come

## True inside an open page (Belorgard's own page is not the pager's).
func is_open(x: float, z: float) -> bool:
	return pages.has(RegionGrid.page_at(x, z))


func block_at(x: float, z: float) -> Block:
	var pg: Page = pages.get(RegionGrid.page_at(x, z))
	if pg == null:
		return null
	var o := RegionGrid.page_rect(pg.id).position
	var bx := clampi(int((x - o.x) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	var bz := clampi(int((z - o.y) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	return pg.blocks[bz * RegionGrid.BLOCKS + bx]


## The block under (x, z) is wholly in: its floor and every tree's collision. A body may be set down on it.
func collision_live(x: float, z: float) -> bool:
	var b := block_at(x, z)
	return b != null and b.state == LIVE


## The nearest point to (x, z) inside an open page, `inset` metres in from its edge; Vector2.INF with no page open.
func nearest_open(x: float, z: float, inset := 2.0) -> Vector2:
	return _nearest_in(pages.keys().map(func(p: Vector2i) -> Rect2: return RegionGrid.page_rect(p)), x, z, inset)


## The nearest point to (x, z) on a block that is wholly in; Vector2.INF when none is.
func nearest_live(x: float, z: float, inset := 2.0) -> Vector2:
	var rects: Array = []
	for b in _all_blocks:
		if b.state == LIVE:
			rects.append(b.rect)
	return _nearest_in(rects, x, z, inset)


static func _nearest_in(rects: Array, x: float, z: float, inset: float) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for r: Rect2 in rects:
		var g := r.grow(-inset)
		var q := Vector2(clampf(x, g.position.x, g.end.x), clampf(z, g.position.y, g.end.y))
		var d := q.distance_squared_to(Vector2(x, z))
		if d < best_d:
			best_d = d
			best = q
	return best


func _exit_tree() -> void:
	for p: Vector2i in pages:
		var pg: Page = pages[p]
		if pg.task >= 0:
			WorkerThreadPool.wait_for_task_completion(pg.task)
			pg.task = -1
	for b in _all_blocks:
		if b.task >= 0:
			WorkerThreadPool.wait_for_task_completion(b.task)
			b.task = -1
		if b.out.has("root") and b.root == null:
			(b.out["root"] as Node).free()
		for body in b.bodies:
			if is_instance_valid(body) and body.get_parent() == null:
				body.free()


func _process(_dt: float) -> void:
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	if focus.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	if _did > 0:                          # the frame that just ended: it carried steps, or their uploads
		commit_frames.append((t0 - _last_us) / 1000.0)
		_did -= 1
	_last_us = t0
	if not _commit.is_empty():
		_did = 2
	_want_pages(focus)
	_want_blocks(focus)
	_run_steps(t0)
	frame_us = Time.get_ticks_usec() - t0


func _distance(r: Rect2, focus: Array[Vector3]) -> float:
	var d := INF
	for f in focus:
		d = minf(d, RegionGrid.rect_distance(r, f.x, f.z))
	return d


func _want_pages(focus: Array[Vector3]) -> void:
	for p: Vector2i in pages:
		var pg: Page = pages[p]
		if pg.task >= 0:
			if WorkerThreadPool.is_task_completed(pg.task):
				WorkerThreadPool.wait_for_task_completion(pg.task)
				pg.task = -1
				pg.ready = true
				_log("page %s field ready in %d ms %s" % [p, Time.get_ticks_msec() - pg.t0, JSON.stringify(pg.field.timings)])
			continue
		var d := _distance(RegionGrid.page_rect(p), focus)
		if pg.field == null and d < FIELD_M:
			pg.t0 = Time.get_ticks_msec()
			pg.field = RegionPageField.new()
			pg.field.setup_page(design, p, seed_val, use_native)
			for side: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var q := p + side
				if q == Vector2i.ZERO:
					pg.field.border[side] = _strip_of(bel.voxel_field, -side)
				elif q in open_pages:
					var nf := RegionPageField.new()
					nf.setup_page(design, q, seed_val, use_native)
					pg.field.border[side] = nf.border_strip(-side)
			# The page task only hands out work and waits. It runs at high priority so that it never holds a low-priority slot
			# its own groups need: a 4-thread machine has one such slot, and the page would wait on itself for ever.
			pg.task = WorkerThreadPool.add_task(pg.field.build_page, true, "region page")
		elif pg.ready and d > FIELD_DROP_M and pg.blocks.all(func(b: Block) -> bool: return b.state == IDLE):
			pg.field = null
			pg.ready = false
			_log("page %s field dropped" % p)


## A frozen page's own edge cells as the neighbour's border strip.
static func _strip_of(f: VoxelTerrainField, side: Vector2i) -> Array:
	var o := Vector2i(F.N - F.APRON if side.x > 0 else 0, F.N - F.APRON if side.y > 0 else 0)
	var size := Vector2i(F.N if side.x == 0 else F.APRON, F.N if side.y == 0 else F.APRON)
	var h := PackedInt32Array()
	var r := PackedByteArray()
	h.resize(size.x * size.y)
	r.resize(size.x * size.y)
	for j in size.y:
		for i in size.x:
			h[j * size.x + i] = f.cell_h(o.x + i, o.y + j)
			r[j * size.x + i] = f.cell_r(o.x + i, o.y + j)
	return [h, r]


func _want_blocks(focus: Array[Vector3]) -> void:
	var busy := 0
	var best: Block = null
	var best_d := load_m
	var first: Array[Vector3] = priority_fn.call() if priority_fn.is_valid() else ([] as Array[Vector3])
	for b in _all_blocks:
		if b.state == WORKING:
			if WorkerThreadPool.is_task_completed(b.task):
				WorkerThreadPool.wait_for_task_completion(b.task)
				b.task = -1
				b.state = COMMITTING
				(stats["block_job_ms"] as Array).append(b.out["ms"])
				_plan_commit(b)
				_commit.append(b)
			else:
				busy += 1
			continue
		var d := _distance(b.rect, focus)
		if b.state == IDLE and not first.is_empty() and _distance(b.rect, first) <= 0.0:
			d = -1.0                         # someone is held over this block: before every other
		if b.state == IDLE and b.page.ready and d < best_d:
			best = b
			best_d = d
		elif b.state == LIVE and d > unload_m:
			_plan_free(b)
			_commit.append(b)
	if best != null and (busy < JOBS or (best_d < 0.0 and busy == JOBS)):   # a held arrival does not queue behind scenery
		best.state = WORKING
		best.t0 = Time.get_ticks_msec()
		best.out = {}
		best.task = WorkerThreadPool.add_task(_block_task.bind(best), false, "region block")


func _run_steps(t0: int) -> void:
	while not _commit.is_empty():
		var b := _commit[0]
		if b.steps.is_empty():
			_commit.pop_front()
			if b.state == COMMITTING:
				b.state = LIVE
				stats["loaded"] += 1
				_log("block %s %s live: job %.0f ms, %d ms after it was asked for; %s, undergrowth %d verts" % [b.page.id, b.at, b.out["ms"], Time.get_ticks_msec() - b.t0, JSON.stringify(b.out["parts"]), int(b.out.get("under_verts", 0))])
				b.out = {}
			else:
				b.state = IDLE
				stats["unloaded"] += 1
				_log("block %s %s let go" % [b.page.id, b.at])
			stats["blocks_live"] = _all_blocks.filter(func(q: Block) -> bool: return q.state == LIVE).size()
			continue
		var s := Time.get_ticks_usec()
		var step: Callable = b.steps.pop_front()
		step.call()
		var us := Time.get_ticks_usec() - s
		if us > int(stats["commit_us_max"]):
			stats["commit_us_max"] = us
			stats["step_max"] = str(step.get_method())
		if Time.get_ticks_usec() - t0 > COMMIT_US:
			return


# ------------------------------------------------------------------ a block, on a worker

func _block_task(b: Block) -> void:
	var t0 := Time.get_ticks_usec()
	var pg := b.page
	var f := pg.field
	var root := Node3D.new()
	root.name = "Block_%d_%d_%d_%d" % [pg.id.x, pg.id.y, b.at.x, b.at.y]
	var tiles: Array[int] = []
	for j in 2:
		for i in 2:
			tiles.append((b.at.y * 2 + j) * F.TILES + b.at.x * 2 + i)
	b.relief = []
	# Belorgard's own scatter, cover and water code over this page's field; one per task, so tasks share nothing.
	var gen := VoxelOverworld.new()
	gen.setup_page(design, f, overworld, seed_val + pg.id.x * 7919 + pg.id.y * 104729)
	var mark := {}
	var t := Time.get_ticks_usec()
	if visuals:
		_ground_meshes(b, f, tiles, root)
		mark["ground"] = (Time.get_ticks_usec() - t) / 1000.0
		t = Time.get_ticks_usec()
		_water_mesh(gen, tiles, root)
		mark["water"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	b.out["col"] = _collision_heights(f, b.at)
	mark["heights"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	_flora(b, gen, root)
	mark["flora"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	if visuals:
		_cover(gen, tiles, root, b)
		mark["cover"] = (Time.get_ticks_usec() - t) / 1000.0
	gen.free()
	b.out["root"] = root
	b.out["parts"] = mark
	b.out["ms"] = (Time.get_ticks_usec() - t0) / 1000.0


func _field_dict(f: RegionPageField) -> Dictionary:
	return {"tiles_h": f.tiles_h, "tiles_r": f.tiles_r, "tiles_m": f.tiles_m, "border": f.border, "x0": f.x0, "z0": f.z0}


func _mesh_node(arrays: Array, mat: Material, node_name: String, origin: Vector3) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = origin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _ground_meshes(b: Block, f: RegionPageField, tiles: Array[int], root: Node3D) -> void:
	var mat := overworld.terrain_material()
	var flat := PackedInt32Array()
	var batch := Kit.Batch.new()
	for t in tiles:
		var arrays: Array
		var lo := INF
		var hi := -INF
		if f.native != null:
			var res: Array = f.native.call(&"mesh_tiles", _field_dict(f), _tables, PackedInt32Array([t]))
			arrays = res[0]
			lo = res[1]
			hi = res[2]
		else:
			arrays = M.build_tile(f, t)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in range(0, v.size(), 7):
				lo = minf(lo, v[k].y)
				hi = maxf(hi, v[k].y)
		if hi - lo > RELIEF_M:
			var mi := _mesh_node(arrays, mat, "Tile_%d" % t, Vector3.ZERO)
			root.add_child(mi)
			b.relief.append({"mi": mi, "half": F.TILE_M * 0.5, "centre": Vector3(f.x0 + (float(t % F.TILES) + 0.5) * F.TILE_M, 0.0, f.z0 + (float(t / F.TILES) + 0.5) * F.TILE_M)})
		elif f.native != null:
			flat.append(t)
		else:
			batch.add_arrays(arrays, Transform3D.IDENTITY)
	if not flat.is_empty():
		root.add_child(_mesh_node((f.native.call(&"mesh_tiles", _field_dict(f), _tables, flat) as Array)[0], mat, "Ground", Vector3.ZERO))
	elif not batch.is_empty():
		var gm := MeshInstance3D.new()
		gm.name = "Ground"
		gm.mesh = batch.commit(mat, mat)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gm)


func _water_mesh(gen: VoxelOverworld, tiles: Array[int], root: Node3D) -> void:
	var out: Array = []
	out.resize(F.TILES * F.TILES)
	var batch := Kit.Batch.new()
	for t in tiles:
		gen._water_task(t, out)
		if not (out[t] as Array).is_empty():
			batch.add_arrays(out[t], Transform3D.IDENTITY)
	if batch.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var wm := _water_mat
	mi.mesh = batch.commit(wm, wm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


const NODES := 257                    # collision nodes per block side (0.5 m)

func _collision_heights(f: RegionPageField, at: Vector2i) -> PackedFloat32Array:
	if f.native != null:
		return f.native.call(&"node_heights", _field_dict(f), at.x * 256, at.y * 256, NODES, NODES, 2.0)
	var out := PackedFloat32Array()
	out.resize(NODES * NODES)
	for j in NODES:
		for i in NODES:
			out[j * NODES + i] = f.node_height(at.x * 256 + i, at.y * 256 + j) * 2.0
	return out


## Trees, undergrowth and their collision boxes for the block, from Belorgard's own scatter over this page's field.
func _flora(b: Block, gen: VoxelOverworld, root: Node3D) -> void:
	var buckets := {}
	gen.scatter_flora(buckets, b.rect)
	var centre := Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)
	var under := Kit.Batch.new()
	var boxes := {}                      # 32 m cell index -> Array of [shape key, size, transform]
	var hash := {}
	for key: String in buckets:
		var vname := key.get_slice("|", 2)
		var list: Array = buckets[key]
		var is_tree := vname in Bank.TREES
		var sc := Bank.TREE_SCALE if is_tree else 1.0
		for xf: Transform3D in list:
			var tk := int((xf.origin.z - b.rect.position.y) / FLORA_BODY_M) * 4 + int((xf.origin.x - b.rect.position.x) / FLORA_BODY_M)
			if not boxes.has(tk):
				boxes[tk] = []
			var rot := xf.basis.orthonormalized()
			var bl: Array = overworld.bank.boxes.get(vname, [])
			for k in bl.size():
				(boxes[tk] as Array).append(["%s|%d" % [vname, k], (bl[k][1] as Vector3) * sc, Transform3D(rot, xf * (bl[k][0] as Vector3))])
		if not visuals:
			continue
		if not is_tree:
			for xf2: Transform3D in list:
				under.add_arrays(overworld.bank.arrays[vname] as Array, xf2)
			continue
		if not hash.has(vname):
			hash[vname] = {}
		var rel: Array = []
		for xf3: Transform3D in list:
			var hk := Vector2i(int(floor(xf3.origin.x / VoxelOverworld.SHADOW_CELL_M)), int(floor(xf3.origin.z / VoxelOverworld.SHADOW_CELL_M)))
			if not (hash[vname] as Dictionary).has(hk):
				hash[vname][hk] = []
			(hash[vname][hk] as Array).append(xf3)
			rel.append(Transform3D(xf3.basis, xf3.origin - centre))
		var near := _mmi(root, vname, overworld.bank.meshes[vname] as Mesh, rel)
		near.position = centre
		near.visibility_range_end = VoxelOverworld.TREE_NEAR_M
		var far := _mmi(root, vname + "_far", overworld.bank.meshes[vname + Bank.FAR_SUFFIX] as Mesh, rel)
		far.position = centre
		far.visibility_range_begin = VoxelOverworld.TREE_NEAR_M
	if not under.is_empty():
		under.shift(-centre)
		b.out["under_verts"] = under.v.size()
		var umi := MeshInstance3D.new()
		umi.name = "Under"
		umi.mesh = under.commit(overworld.material(), overworld.glow_material())
		umi.position = centre
		umi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		umi.visibility_range_end = VoxelOverworld.UNDER_RANGE_M + VoxelOverworld.REGION_M * 0.71
		umi.visibility_range_end_margin = 12.0
		umi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(umi)
	b.out["boxes"] = boxes
	b.out["hash"] = hash


func _cover(gen: VoxelOverworld, tiles: Array[int], root: Node3D, b: Block) -> void:
	var out: Array = []
	out.resize(F.TILES * F.TILES)
	var n := 0
	for t in tiles:
		gen._cover_task(t, out)
		var fam: Dictionary = (out[t] as Array)[0]
		var tints: Dictionary = (out[t] as Array)[1]
		for vname: String in fam:
			var list: Array = fam[vname]
			if list.is_empty():
				continue
			n += list.size()
			var mmi := _mmi(root, "%s_c%d" % [vname, t], overworld.bank.meshes[vname] as Mesh, list, tints.get(vname, []) as Array)
			mmi.visibility_range_end = VoxelOverworld.COVER_RANGE_M
			mmi.visibility_range_end_margin = 10.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	b.out["cover_n"] = n


## A MultiMesh node filled by one buffer write (a call per instance would queue thousands of commands for the main
## thread).
static func _mmi(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array, colours: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var w := 16 if mm.use_colors else 12
	var buf := PackedFloat32Array()
	buf.resize(xforms.size() * w)
	for i in xforms.size():
		var tx: Transform3D = xforms[i]
		var b := tx.basis
		var o := i * w
		buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = tx.origin.x
		buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = tx.origin.y
		buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = tx.origin.z
		if mm.use_colors:
			var c: Color = colours[i]
			buf[o + 12] = c.r; buf[o + 13] = c.g; buf[o + 14] = c.b; buf[o + 15] = c.a
	mm.buffer = buf
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


## The block as the far ring would draw it: 8 m cells, 4 m steps, a skirt down each step. Shown until the block is
## live (normally beyond the camera's reach); it holds the horizon if streaming ever falls behind.
func _proxy(b: Block) -> MeshInstance3D:
	const C := 8.0
	const K := 16
	var haze := Color("#b9cbd8").srgb_to_linear()
	var hs := PackedInt32Array()
	hs.resize((K + 2) * (K + 2))
	for j in K + 2:
		for i in K + 2:
			hs[j * (K + 2) + i] = int(floor(design.sample_height(b.rect.position.x + (float(i) - 0.5) * C, b.rect.position.y + (float(j) - 0.5) * C) / 4.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2(0, 2))
	var quad := func(p: Array, n: Vector3, c: Color) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(c)
			st.set_uv(Vector2(0, 2))
			st.add_vertex(p[k])
	for j in K:
		for i in K:
			var h := hs[(j + 1) * (K + 2) + i + 1]
			var x0 := b.rect.position.x + float(i) * C
			var z0 := b.rect.position.y + float(j) * C
			var x1 := x0 + C
			var z1 := z0 + C
			var y := float(h) * 4.0
			var c := VoxelOverworld._ring_colour(h, int((x0 + 1024.0) / C), int((z0 + 1024.0) / C), _ring_cols, haze)
			quad.call([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)], Vector3.UP, c)
			for d in 4:
				var off: Vector2i = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)][d]
				var nh := hs[(j + 1 + off.y) * (K + 2) + i + 1 + off.x]
				if nh >= h:
					continue
				var yb := float(nh) * 4.0
				var q: Array = [[Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x0, yb, z1), Vector3(x0, yb, z0)],
					[Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x1, yb, z0), Vector3(x1, yb, z1)],
					[Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3(x0, yb, z0), Vector3(x1, yb, z0)],
					[Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, yb, z1), Vector3(x0, yb, z1)]][d]
				quad.call(q, Vector3(off.x, 0, off.y), c * 0.9)
	var mi := MeshInstance3D.new()
	mi.name = "Proxy"
	mi.mesh = st.commit()
	mi.material_override = overworld.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ commit and release, in main-thread steps

func _plan_commit(b: Block) -> void:
	b.steps = [_step_ground_shape.bind(b)]
	var boxes: Dictionary = b.out["boxes"]
	for tk: int in boxes:
		var list: Array = boxes[tk]
		var body := StaticBody3D.new()
		body.name = "Flora_%d" % tk
		body.collision_mask = 0
		for k in range(0, list.size(), SHAPES_PER_STEP):
			b.steps.append(_step_flora_shapes.bind(body, list, k))
		b.steps.append(_step_add_body.bind(b, body))
	b.steps.append(_step_show.bind(b))


func _step_ground_shape(b: Block) -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width = NODES
	shape.map_depth = NODES
	shape.map_data = b.out["col"]
	var body := StaticBody3D.new()
	body.name = "Ground_%d_%d" % [b.at.x, b.at.y]
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(0.5, 0.5, 0.5)
	body.add_child(cs)
	body.position = Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)
	add_child(body)
	b.bodies.append(body)
	b.ground_live = true
	_set_fence(b, false)


func _step_flora_shapes(body: StaticBody3D, list: Array, from: int) -> void:
	for k in range(from, mini(from + SHAPES_PER_STEP, list.size())):
		var rec: Array = list[k]
		if not _shapes.has(rec[0]):
			var bs := BoxShape3D.new()
			bs.size = rec[1]
			_shapes[rec[0]] = bs
		var o := body.create_shape_owner(body)
		body.shape_owner_add_shape(o, _shapes[rec[0]] as BoxShape3D)
		body.shape_owner_set_transform(o, rec[2])


func _step_add_body(b: Block, body: StaticBody3D) -> void:
	add_child(body)
	b.bodies.append(body)


func _step_show(b: Block) -> void:
	b.root = b.out["root"]
	add_child(b.root)
	if b.proxy != null:
		b.proxy.visible = false
	var hash: Dictionary = b.out["hash"]
	for vname: String in hash:
		overworld.add_shadow_trees(vname, hash[vname])
	b.trees = hash
	overworld._relief_tiles.append_array(b.relief)


func _plan_free(b: Block) -> void:
	b.state = FREEING
	b.ground_live = false
	_set_fence(b, true)
	b.steps = [_step_hide.bind(b)]
	for body in b.bodies:
		b.steps.append(_step_free_body.bind(body))
	b.bodies = []


func _step_hide(b: Block) -> void:
	for vname: String in b.trees:
		overworld.remove_shadow_trees(vname, b.trees[vname])
	b.trees = {}
	for rec: Dictionary in b.relief:
		overworld._relief_tiles.erase(rec)
	b.relief = []
	if b.proxy != null:
		b.proxy.visible = true
	b.root.queue_free()
	b.root = null


func _step_free_body(body: StaticBody3D) -> void:
	if body.get_child_count() == 0:          # a flora body: thousands of shapes hung on it directly
		VoxelOverworld.release_shapes(body)
	body.free()


# ------------------------------------------------------------------ fences

func _set_fence(b: Block, on: bool) -> void:
	if on and b.fence == null:
		b.fence = _box(Vector3(b.rect.get_center().x, 10.0, b.rect.get_center().y), Vector3(b.rect.size.x, FENCE_H, b.rect.size.y), "Fence")
	elif not on and b.fence != null:
		b.fence.queue_free()
		b.fence = null


func _box(c: Vector3, size: Vector3, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = c
	add_child(body)
	return body


## Walls along every page side that has no open page beyond it.
func _build_outer_walls() -> void:
	for p in open_pages:
		var r := RegionGrid.page_rect(p)
		var c := r.get_center()
		for side: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			if p + side == Vector2i.ZERO or p + side in open_pages:
				continue
			var at := Vector3(c.x + float(side.x) * 257.0, 22.0, c.y + float(side.y) * 257.0)
			_box(at, Vector3(2.0 if side.x != 0 else 516.0, FENCE_H, 2.0 if side.y != 0 else 516.0), "Wall")


func _log(s: String) -> void:
	log_lines.append("%d %s" % [Time.get_ticks_msec(), s])
