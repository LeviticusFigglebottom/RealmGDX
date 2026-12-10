extends MatterView
## MatterView for the inn region, plus collision: every voxel chunk the view (re)meshes also gets its
## collision rebuilt (throttled), so a door that burns away stops blocking and ash heaps can be walked on.
## Integrator glue (game/scenes/inn); MatterView itself is untouched.

const S := 1.0 / 16.0
const COLLISION_EVERY_S := 0.25      # a burning chunk rebuilds its collision at most this often

var col_root: Node3D
var _bodies := {}                    # chunk -> StaticBody3D
var _col_dirty := {}                 # chunk -> true
var _col_t := 0.0
var collision_builds := 0
const REMESH_HZ := 8.0
var _acc := 0.0
var view_ms := 0.0                   # smoothed ms per update (diagnostics)
var col_ms := 0.0


func _set_voxel(c: int, mesh: ArrayMesh) -> void:
	super._set_voxel(c, mesh)
	_col_dirty[c] = true


func update(eye: Vector3, delta: float) -> void:
	# A region chunk is a full-height column (32 x 136 x 32 cells here): one remesh costs ~10-25 ms on the main
	# thread, and a burning chunk is dirty every tick. Remesh at REMESH_HZ instead of every frame.
	_acc += delta
	if _acc < 1.0 / REMESH_HZ:
		return
	var t0 := Time.get_ticks_usec()
	super.update(eye, _acc)
	_acc = 0.0
	var t1 := Time.get_ticks_usec()
	_col_t += 1.0 / REMESH_HZ
	if _col_t >= COLLISION_EVERY_S:
		_col_t = 0.0
		flush_collision(2)
	view_ms = view_ms * 0.9 + (t1 - t0) / 10000.0
	col_ms = col_ms * 0.9 + (Time.get_ticks_usec() - t1) / 10000.0


## Rebuilds the collision of up to `n` dirty chunks (all when n < 0).
func flush_collision(n := -1) -> void:
	if region == null or col_root == null:
		return
	var keys := _col_dirty.keys()
	keys.sort()
	var k := 0
	for c: int in keys:
		if n >= 0 and k >= n:
			break
		k += 1
		_col_dirty.erase(c)
		var rc := region.chunk_rect(c)
		var off := Vector3(region.origin) + region.voxel_offset
		var faces: PackedVector3Array = region.volume.build_collision(rc.position, rc.end, S, off)
		var old: StaticBody3D = _bodies.get(c)
		if old != null:
			old.queue_free()
			_bodies.erase(c)
		collision_builds += 1
		if faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true   # greedy faces wind CCW about the outward normal (docs/RIG.md finding 1)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		col_root.add_child(body)
		_bodies[c] = body
