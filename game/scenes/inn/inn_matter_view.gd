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


## The stream over the bound region (call after bind()).
func make_stream(pal: VoxelPalette) -> CollisionStreamT:
	stream = CollisionStreamT.new().setup(region.volume, region.chunk, S, Vector3(region.origin) + region.voxel_offset, col_root,
			CollisionStreamT.copy_of(region.volume, pal))
	return stream


func key_of(c: int) -> Vector2i:
	var g: Vector2i = region.sim.get_chunk_grid()
	return Vector2i(c % g.x, c / g.x)


func _set_voxel(c: int, mesh: ArrayMesh) -> void:
	super._set_voxel(c, mesh)
	if stream != null and not no_rebuild:
		stream.mark_dirty(key_of(c))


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
