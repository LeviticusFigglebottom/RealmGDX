extends MatterView
## MatterView for the inn region, plus its collision through a CollisionStream (actors/player/collision_stream.gd):
##   - at load the chunks round the spawn and every body are built first (in parallel), the rest nearest-first on
##     worker threads from a snapshot of the region volume (the fall-through fix: nothing drawn without collision,
##     a fence while chunks build, a hold for a body whose chunk has none);
##   - the AUTHORITY drives collision, not the picture: every physics frame the Bubble takes the sim's changed chunks
##     (physics_step) and marks their collision dirty (and queues their remesh for the view); dirty collision within
##     one chunk of any player is rebuilt at once (at most ~10 times a second per chunk), two more (nearest a player)
##     every COLLISION_EVERY_S. Before, collision followed the camera's remesh queue, and the burnt doorway's
##     collision could lag the voxels by seconds (the fall sweep found 59 of 124 doorway floor cells uncovered). A door that burns away stops blocking within a remesh (no phantom wall) and a floor or
##     tread that burns away stops holding a body up (no phantom floor); ash heaps and fallen debris can be walked on.
## Integrator glue (game/scenes/inn); MatterView itself is untouched.
##
## WS9b, tiles: the region's 56 chunk columns (2 m) drew as 58 meshes, each also drawn into every face of every
## shadowed light it reached (~580 draw calls). With `tiled` the voxels draw as TILE_CHUNKS x TILE_CHUNKS tiles
## (8 m) that do not cast; the solid voxels cast through each tile's greedy face soup and the sway voxels through
## a sway twin (world/shadow_proxy.gd; the pooled lights through their own soups, world/light_caster_sets.gd).
## A burning chunk marks its tile dirty; the dirty tiles are rebuilt on worker threads from a snapshot of the
## region (`_clone`: the same palette and sky as the live volume, voxels copied in at each batch, checked at bind
## to mesh byte-identically), then swapped in on the main thread, so burning still updates (one batch in flight;
## the main thread only copies the voxels). If the check fails, the old per-chunk path is used.

const S := 1.0 / 16.0
const CollisionStreamT := preload("res://actors/player/collision_stream.gd")
const COLLISION_EVERY_S := 0.25      # far dirty chunks: two rebuilt this often
const REMESH_HZ := 8.0

var col_root: Node3D
var stream: CollisionStreamT
var no_rebuild := false              # control (`norebuild`): burned voxels keep their old collision (phantom walls)
var collision_builds := 0
var _col_t := 0.0
var _acc := 0.0
var _mesh_pending := {}              # sim chunk index -> true: changed, not remeshed yet
var view_ms := 0.0                   # smoothed ms per update (diagnostics)
var col_ms := 0.0

const ShadowProxyT := preload("res://world/shadow_proxy.gd")
const LightCasterSetsT := preload("res://world/light_caster_sets.gd")
const TILE_CHUNKS := 4
var tiled := true                    # WS9b: false = the per-chunk path (also the fallback when the check fails)
var caster_sets: Node3D = null       # world/light_caster_sets.gd of the scene (set before bind), or null
var tile_batches := 0                # tile rebuild batches swapped in (tests)
var pal_for_clone: VoxelPalette = null
## P1 perf: the snapshot already made (InnEvening's staged build copies and sky-bakes it on a worker), or null.
var pre_clone: VoxelVolume = null
var pre_clone_ok := -1          # P1 perf: clone_matches(pre_clone) when the worker checked it (1 / 0), else -1
var _clone: VoxelVolume
var _tiles: Array[Rect2i] = []       # cell rects
var _tile_vis: Array = []            # MeshInstance3D or null
var _tile_twin: Array = []
var _tile_soup: Array = []
var _tile_caster_idx: Array = []     # index in caster_sets, or -1
var _tile_dirty := {}                # tile -> true
var _job := -1
var _job_tiles: Array = []
var _job_out: Array = []             # [mesh, faces] per job tile


## The stream over the bound region (call after bind()).
func make_stream(pal: VoxelPalette) -> CollisionStreamT:
	stream = CollisionStreamT.new().setup(region.volume, region.chunk, S, Vector3(region.origin) + region.voxel_offset, col_root,
			CollisionStreamT.copy_of(region.volume, pal))
	return stream


func key_of(c: int) -> Vector2i:
	var g: Vector2i = region.sim.get_chunk_grid()
	return Vector2i(c % g.x, c / g.x)


func _set_voxel(c: int, mesh: ArrayMesh) -> void:
	if tiled and not _tiles.is_empty():
		_tile_dirty[_tile_of(c)] = true
	else:
		super._set_voxel(c, mesh)
	if stream != null and not no_rebuild:
		stream.mark_dirty(key_of(c))


## WS9b: binds as MatterView does, then (tiled) checks the snapshot meshes like the live region and builds every
## tile on the workers before the first frame.
func bind(r: MatterRegion) -> void:
	if tiled:
		region = r
		tiled = _make_clone()
		if tiled:
			_make_tiles()
	super.bind(r)
	if tiled:
		_tile_dirty.clear()
		for t in _tiles.size():
			_tile_dirty[t] = true
		_start_batch()
		if bind_wait:
			_finish_batch(true)


## P1 perf: bind() normally waits for the first tiles; InnEvening's staged build sets bind_wait = false and polls
## bind_done() once a frame instead. In tiled mode the region is drawn by the tiles, so bind() no longer meshes each
## chunk only for _set_voxel to drop the mesh (56 meshes, about a third of the view's build).
var bind_wait := true


func bind_done() -> bool:
	_finish_batch(false)
	return _job < 0


func _wants_chunk_meshes() -> bool:
	return not (tiled and not _tiles.is_empty())


func _make_clone() -> bool:
	if pal_for_clone == null:
		return false
	var checked := pre_clone != null and pre_clone_ok >= 0
	var ok := pre_clone_ok == 1
	if pre_clone != null:
		_clone = pre_clone
		pre_clone = null
	else:
		_clone = CollisionStreamT.copy_of(region.volume, pal_for_clone)
		_clone.bake_sky()
	pre_clone_ok = -1
	if not checked:
		ok = clone_matches(region, _clone)
	if not ok:
		push_warning("InnMatterView: the snapshot meshes differently from the region; per-chunk meshes kept")
	return ok


## Whether the snapshot meshes like the region at three chunks (first, middle, last). Pure: a worker may run it
## (P1 perf, round five: the staged build checks on the clone's worker; six meshes were about 90 ms of a frame).
static func clone_matches(r: MatterRegion, clone: VoxelVolume) -> bool:
	var off := Vector3(r.origin) + r.voxel_offset
	var g: Vector2i = r.sim.get_chunk_grid()
	for c: int in [0, (g.x * g.y) / 2, g.x * g.y - 1]:
		var rc := r.chunk_rect(c)
		var a := r.volume.build_mesh(rc.position, rc.end, r.voxel_m, off)
		var b := clone.build_mesh(rc.position, rc.end, r.voxel_m, off)
		if a.get_surface_count() != b.get_surface_count():
			return false
		if a.get_aabb() != b.get_aabb():
			return false
		for i in a.get_surface_count():
			# P1 perf: lengths and bounds are kept on the CPU; the arrays are a GPU read-back each (six of them were
			# 130-190 ms of the inn's build), so the full comparison runs only when REALM_VERIFY_CLONE is set.
			var same := a.surface_get_array_len(i) == b.surface_get_array_len(i) \
				and a.surface_get_array_index_len(i) == b.surface_get_array_index_len(i)
			if same and VERIFY_CLONE:
				same = a.surface_get_arrays(i) == b.surface_get_arrays(i)
			if not same:
				return false
	return true


static var VERIFY_CLONE := OS.get_environment("REALM_VERIFY_CLONE") != ""


func _make_tiles() -> void:
	var g: Vector2i = region.sim.get_chunk_grid()
	var n := region.chunk * TILE_CHUNKS
	var sz := region.volume.get_size()
	for tz in ceili(float(g.y) / TILE_CHUNKS):
		for tx in ceili(float(g.x) / TILE_CHUNKS):
			var lo := Vector2i(tx * n, tz * n)
			var hi := Vector2i(mini(lo.x + n, g.x * region.chunk), mini(lo.y + n, g.y * region.chunk))
			_tiles.append(Rect2i(lo, hi - lo))
			_tile_vis.append(null)
			_tile_twin.append(null)
			_tile_soup.append(null)
			var idx := -1
			if caster_sets != null:
				var off := (Vector3(region.origin) + region.voxel_offset) * region.voxel_m
				idx = caster_sets.add_box(AABB(off + Vector3(lo.x, 0, lo.y) * region.voxel_m,
						Vector3(hi.x - lo.x, sz.y, hi.y - lo.y) * region.voxel_m), PackedVector3Array())
			_tile_caster_idx.append(idx)


func _tile_of(c: int) -> int:
	var g: Vector2i = region.sim.get_chunk_grid()
	var k := key_of(c)
	return (k.x / TILE_CHUNKS) + (k.y / TILE_CHUNKS) * ceili(float(g.x) / TILE_CHUNKS)


## Snapshots the region and starts rebuilding the dirty tiles on the workers (one batch at a time).
func _start_batch() -> void:
	if _job >= 0 or _tile_dirty.is_empty():
		return
	_clone.set_data(region.volume.get_data())
	_job_tiles = _tile_dirty.keys()
	_tile_dirty.clear()
	_job_out = []
	_job_out.resize(_job_tiles.size())
	var vol := _clone
	var rects := _tiles
	var jt := _job_tiles
	var out := _job_out
	var sc := region.voxel_m
	var off := Vector3(region.origin) + region.voxel_offset
	_job = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var r: Rect2i = rects[int(jt[i])]
		out[i] = [vol.build_mesh(r.position, r.end, sc, off), vol.build_collision(r.position, r.end, sc, off)],
		_job_tiles.size(), -1, true, "inn region tiles")


## Swaps a finished batch in (wait = block until it is done).
func _finish_batch(wait := false) -> void:
	if _job < 0:
		return
	if not wait and not WorkerThreadPool.is_group_task_completed(_job):
		return
	LoadTrace.wait_group(_job)
	_job = -1
	for i in _job_tiles.size():
		_apply_tile(int(_job_tiles[i]), _job_out[i][0], _job_out[i][1])
	_job_out = []
	tile_batches += 1


func _apply_tile(t: int, mesh: ArrayMesh, faces: PackedVector3Array) -> void:
	var mi: MeshInstance3D = _tile_vis[t]
	if mesh.get_surface_count() == 0:
		if mi != null:
			mi.queue_free()
			_tile_vis[t] = null
	else:
		if mi == null:
			mi = MeshInstance3D.new()
			mi.name = "RegionTile_%d" % t
			ShadowProxyT.visual_only(mi)
			add_child(mi)
			_tile_vis[t] = mi
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, mat_glow if mesh.surface_get_name(i) == "glow" else mat_voxel)
	var tw: MeshInstance3D = _tile_twin[t]
	if ShadowProxyT.has_sway(mesh):
		if tw == null:
			tw = ShadowProxyT.sway_twin(mesh, mat_voxel, "RegionSway_%d" % t)
			add_child(tw)
			_tile_twin[t] = tw
		else:
			ShadowProxyT.set_sway_twin_mesh(tw, mesh, mat_voxel)
	elif tw != null:
		tw.queue_free()
		_tile_twin[t] = null
	var sm: MeshInstance3D = _tile_soup[t]
	var soup := ShadowProxyT.soup_mesh(faces)
	if sm == null:
		sm = ShadowProxyT.soup_instance(soup, "RegionSoup_%d" % t)
		if caster_sets != null:
			sm.layers = LightCasterSetsT.AREA_LAYER   # the pooled lights cast it through their own soups
		add_child(sm)
		_tile_soup[t] = sm
	else:
		sm.mesh = soup
	if int(_tile_caster_idx[t]) >= 0:
		caster_sets.set_faces(int(_tile_caster_idx[t]), faces)


func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_job)
		_job = -1


func update(eye: Vector3, delta: float) -> void:
	# A region chunk is a full-height column (32 x 136 x 32 cells here): one remesh costs ~10-25 ms on the main
	# thread, and a burning chunk is dirty every tick. Remesh at REMESH_HZ instead of every frame.
	_acc += delta
	if _acc < 1.0 / REMESH_HZ:
		return
	var t0 := Time.get_ticks_usec()
	_remesh_pending(eye)
	super.update(eye, _acc)              # fluids, fire lights, arcs (the sim's voxel queue is already taken)
	_acc = 0.0
	view_ms = view_ms * 0.9 + (Time.get_ticks_usec() - t0) / 10000.0


## Remeshes queued chunks, nearest the eye first, within the region's remesh budget (at least one).
func _remesh_pending(eye: Vector3) -> void:
	if tiled and not _tiles.is_empty():
		for c: int in _mesh_pending:
			_tile_dirty[_tile_of(c)] = true
		_mesh_pending.clear()
		_finish_batch()
		_start_batch()
		return
	if _mesh_pending.is_empty():
		return
	var near := region.world_to_cell(eye)
	var order := []
	for c: int in _mesh_pending:
		var rc := region.chunk_rect(c)
		order.append([Vector2(rc.get_center()).distance_squared_to(Vector2(near.x, near.z)), c])
	order.sort()
	var t0 := Time.get_ticks_usec()
	var off := Vector3(region.origin) + region.voxel_offset
	for e in order:
		if (Time.get_ticks_usec() - t0) / 1000.0 > region.remesh_ms and e != order[0]:
			break
		var c: int = e[1]
		_mesh_pending.erase(c)
		var rc := region.chunk_rect(c)
		super._set_voxel(c, region.volume.build_mesh(rc.position, rc.end, region.voxel_m, off))


## Physics side (the Bubble, every physics frame): the sim's changed chunks marked, background chunks attached,
## dirty collision rebuilt.
func physics_step(delta: float, focus: Array) -> void:
	if region != null:
		for c: int in region.sim.take_dirty_chunks():
			_mesh_pending[c] = true
			if stream != null and not no_rebuild:
				stream.mark_dirty(key_of(c))
	if stream == null:
		return
	var t0 := Time.get_ticks_usec()
	stream.pump(focus)
	_col_t += delta
	var far := 0
	if _col_t >= COLLISION_EVERY_S:
		_col_t = 0.0
		far = 2
	collision_builds += stream.flush(far, focus)
	col_ms = col_ms * 0.9 + (Time.get_ticks_usec() - t0) / 10000.0


## Rebuilds the collision of every dirty chunk now (tools and tests).
func flush_collision(_n := -1) -> void:
	if stream != null:
		collision_builds += stream.flush(-1, [])
