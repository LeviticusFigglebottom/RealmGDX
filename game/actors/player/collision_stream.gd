extends RefCounted
## Collision for a voxel volume, chunk by chunk, streamed nearest-first (the fall-through fix of docs/BACKLOG.md
## "Fall-through", shared by every place game/ builds voxel collision for a walkable area: RigVillage's region and
## the inn's live MatterSim region).
##
##   - coverage: every chunk of the volume gets a body (nothing drawn is left without collision);
##   - near first: `build_near(points)` builds the chunks round the given points in parallel and attaches them
##     before anyone is let in; `start_background()` builds the rest on the WorkerThreadPool, each worker taking
##     the unbuilt chunk NEAREST to the current focus points (every player, not one), and `pump()` attaches a few
##     per physics frame (all the ones next to a focus point at once);
##   - a fence (`fence(actor)`): a body that outruns the build is pushed back FENCE voxels short of a chunk with no
##     collision yet; a body whose own chunk has no collision is held (`ready_at` false: the caller skips its tick);
##   - live rebuilds: `mark_dirty(k)` + `flush(n, focus)` rebuild changed chunks from the LIVE volume on the main
##     thread, nearest to the focus points first, and every dirty chunk next to a focus point at once, so a burned
##     floor never holds a body up (phantom floor) and a burned door never blocks (phantom wall) for long.
##     A background result for a chunk that was rebuilt live in the meantime is discarded (never older faces).
##
## Background builds read `snapshot` (a copy of the volume taken at start; the live one may be written by a
## simulation on the main thread while workers read). Chunk keys are Vector2i (x, z) chunk coordinates.
## No player singleton: focus points and fenced bodies are passed in, one per player slot.

const FENCE := 6.0                    # voxels kept between a body's centre and a chunk with no collision yet
const SHAPES_PER_FRAME := 6           # background chunks attached per pump (beyond the ones next to a focus)

var volume: VoxelVolume               # the live volume (main thread only)
var snapshot: VoxelVolume             # what the workers read (== volume when nothing writes it)
var chunk := 64                       # voxels per chunk side (x and z; chunks are full-height columns)
var voxel_m := 1.0 / 16.0
var offset := Vector3.ZERO            # world voxel position of the volume's cell (0, 0, 0) (origin + slice OFF)
var root: Node3D                      # parent of the bodies
var grid := Vector2i.ZERO             # chunks in x and z
var delay_ms := 0                     # test hook (`slowbuild`): each background chunk takes this much longer
var disabled_fence := false           # control (`nofence`): no fence and no hold (the fall test must then FAIL)
var builds_live := 0                  # main-thread rebuilds (diagnostics)
## Lockstep (a replayable session, e.g. the inn entered by its door): `pump` attaches, frame by frame, exactly
## the chunks it would attach if every worker had already finished (all those next to a focus point, then up to
## SHAPES_PER_FRAME more in job order). A chunk no worker has finished yet is built on the main thread then and
## there, and the worker's late result is dropped. Which chunks have collision on physics frame N is then the
## same on every machine and under any load; only the frame's wall time changes (docs/slice/tm09).
var lockstep := false
var lockstep_builds := 0              # chunks lockstep had to build on the main thread (diagnostics)
var late := 0                         # pump found a chunk due (the all-finished schedule) that no worker had done
## Test hooks (adversarial timing, tests only; 0 = off): every background build sleeps this long first, and
## builds are slowed unevenly, so workers finish late and out of their claim order.
static var test_delay_ms := 0
static var test_delay_uneven := false
var discarded := 0                    # background results dropped because the chunk was rebuilt live meanwhile

var _bodies := {}                     # Vector2i -> StaticBody3D
var _ready := {}                      # Vector2i -> true once the chunk has collision
var _live := {}                       # Vector2i -> true once rebuilt from the live volume (newer than any snapshot)
var _dirty := {}                      # Vector2i -> true: the live volume changed, collision is stale
var _jobs: Array[Vector2i] = []       # background chunks
var _claimed := PackedByteArray()
var _faces: Array = []
var _done := PackedByteArray()        # 0 pending, 1 faces ready, 2 attached / dropped
var _attached := 0
var _group := -1
var _mutex := Mutex.new()
var _focus: Array[Vector2i] = []      # chunk of every focus point (workers build nearest to any of them)
var near_every := 6                   # flush calls between two live rebuilds of one chunk next to a focus point
var near_max := 2                     # live rebuilds next to focus points per flush call (a burning room is costly)
var _flushes := 0                     # flush() calls so far (the clock of near_every: deterministic, not wall time)
var _built_at := {}                   # Vector2i -> _flushes when it was last rebuilt live


func setup(p_volume: VoxelVolume, p_chunk: int, p_voxel_m: float, p_offset: Vector3, p_root: Node3D, p_snapshot: VoxelVolume = null):
	volume = p_volume
	snapshot = p_snapshot if p_snapshot != null else p_volume
	chunk = p_chunk
	voxel_m = p_voxel_m
	offset = p_offset
	root = p_root
	var s := volume.get_size()
	grid = Vector2i(ceili(float(s.x) / chunk), ceili(float(s.z) / chunk))
	return self


## A copy of a volume (palette included) for the workers to read.
static func copy_of(v: VoxelVolume, pal: VoxelPalette) -> VoxelVolume:
	var c := VoxelVolume.new()
	c.create(v.get_size())
	pal.apply_to(c)
	c.set_data(v.get_data())
	return c


# ------------------------------------------------------------------ coordinates

func in_grid(k: Vector2i) -> bool:
	return k.x >= 0 and k.y >= 0 and k.x < grid.x and k.y < grid.y


func chunk_of(w: Vector3) -> Vector2i:
	var v := w / voxel_m - offset
	return Vector2i(floori(v.x / chunk), floori(v.z / chunk))


## Chunks outside the grid are someone else's collision (or the edge walls): they count as ready.
func chunk_ready(k: Vector2i) -> bool:
	return not in_grid(k) or _ready.has(k)


## The chunk under a world position has collision (a body there may be simulated).
func ready_at(w: Vector3) -> bool:
	return disabled_fence or chunk_ready(chunk_of(w))


## Every chunk within 1 of the position's chunk has collision.
func ready_around(w: Vector3) -> bool:
	var c := chunk_of(w)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if not chunk_ready(c + Vector2i(dx, dz)):
				return false
	return true


func complete() -> bool:
	return _ready.size() >= grid.x * grid.y


func ready_count() -> int:
	return _ready.size()


func total() -> int:
	return grid.x * grid.y


# ------------------------------------------------------------------ building

func _faces_of(v: VoxelVolume, k: Vector2i) -> PackedVector3Array:
	var lo := k * chunk
	return v.build_collision(lo, lo + Vector2i(chunk, chunk), voxel_m, offset)


func _set_body(k: Vector2i, faces: PackedVector3Array) -> void:
	var old: StaticBody3D = _bodies.get(k)
	if old != null:
		old.queue_free()
		_bodies.erase(k)
	_ready[k] = true
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true       # greedy faces wind CCW about the outward normal (docs/RIG.md finding 1)
	var body := StaticBody3D.new()
	body.name = "Chunk_%d_%d" % [k.x, k.y]
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	_bodies[k] = body


## Builds (in parallel, waiting) and attaches every chunk within `radius` chunks of the given world points.
## Returns how many chunks it built.
func build_near(points: Array, radius := 1) -> int:
	var want := {}
	for p: Vector3 in points:
		var c := chunk_of(p)
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var k := c + Vector2i(dx, dz)
				if in_grid(k) and not _ready.has(k):
					want[k] = true
	var keys: Array = want.keys()
	if keys.is_empty():
		return 0
	var out := []
	out.resize(keys.size())
	var snap := snapshot
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void: out[i] = _faces_of(snap, keys[i]), keys.size(), -1, true, "near collision")
	WorkerThreadPool.wait_for_group_task_completion(g)
	for i in keys.size():
		_set_body(keys[i], out[i])
	return keys.size()


## Every chunk not built yet, on worker threads, nearest to the focus points first.
func start_background(focus_points: Array) -> void:
	set_focus(focus_points)
	_jobs.clear()
	for z in grid.y:
		for x in grid.x:
			var k := Vector2i(x, z)
			if not _ready.has(k):
				_jobs.append(k)
	_faces.resize(_jobs.size())
	_faces.fill(null)
	_done.resize(_jobs.size())
	_done.fill(0)
	_claimed.resize(_jobs.size())
	_claimed.fill(0)
	_attached = 0
	if _jobs.is_empty():
		return
	_group = WorkerThreadPool.add_group_task(_build_one, _jobs.size(), -1, false, "region collision")


## Builds every chunk now, on this thread (tools; the `nocover` control skips this and everything else).
func build_all() -> void:
	for z in grid.y:
		for x in grid.x:
			var k := Vector2i(x, z)
			if not _ready.has(k):
				_set_body(k, _faces_of(volume, k))


func set_focus(points: Array) -> void:
	_mutex.lock()
	_focus.clear()
	for p: Vector3 in points:
		_focus.append(chunk_of(p))
	_mutex.unlock()


func _dist_to_focus(k: Vector2i) -> int:
	var best := 1 << 30
	for f: Vector2i in _focus:
		best = mini(best, (k - f).length_squared())
	return best


## One background chunk per call: the unclaimed one nearest to any focus point NOW (not in spawn order).
func _build_one(_i: int) -> void:
	_mutex.lock()
	var best := -1
	var bd := 1 << 30
	for j in _jobs.size():
		if _claimed[j] == 0:
			var d := _dist_to_focus(_jobs[j])
			if best < 0 or d < bd:          # with nobody there every chunk is equally far: still build them
				bd = d
				best = j
	if best >= 0:
		_claimed[best] = 1
	_mutex.unlock()
	if best < 0:
		return
	if delay_ms > 0:
		OS.delay_msec(delay_ms)
	if test_delay_ms > 0:
		var kk := _jobs[best]
		OS.delay_msec(test_delay_ms * ((1 + posmod(kk.x * 7 + kk.y * 13, 5)) if test_delay_uneven else 1))
	var f := _faces_of(snapshot, _jobs[best])
	_mutex.lock()
	if _done[best] == 0:              # lockstep may have built and attached it on the main thread meanwhile
		_faces[best] = f
		_done[best] = 1
	_mutex.unlock()


## Main thread, once per physics frame: attaches finished background chunks (those next to a focus point at
## once, the rest SHAPES_PER_FRAME at a time). Returns how many it attached. In `lockstep` the chunks of this
## frame are the same whether or not the workers have finished them (see `lockstep`).
func pump(focus_points: Array) -> int:
	set_focus(focus_points)
	if _group < 0:
		return 0
	var n := 0
	var take: Array = []                # [job, faces or null] attached this frame, in job order
	_mutex.lock()
	for i in _jobs.size():
		if _done[i] == 2:
			continue
		var k := _jobs[i]
		var near := false
		for f: Vector2i in _focus:
			near = near or maxi(absi(k.x - f.x), absi(k.y - f.y)) <= 1
		if n >= SHAPES_PER_FRAME and not near:
			continue
		if _done[i] == 0:
			late += 1                       # due on this frame, but no worker has finished it
			if not lockstep:
				continue
			_claimed[i] = 1                 # lockstep: build it here (a worker may still be on it: its result is dropped)
		take.append([i, _faces[i] if _done[i] == 1 else null])
		_faces[i] = null
		_done[i] = 2
		_attached += 1
		n += 1
	_mutex.unlock()
	for e: Array in take:
		var k := _jobs[int(e[0])]
		var faces = e[1]
		if _live.has(k):
			discarded += 1              # rebuilt from the live volume meanwhile: the snapshot's faces are older
			continue
		if faces == null:
			faces = _faces_of(snapshot, k)
			lockstep_builds += 1
		_set_body(k, faces)
	if _attached == _jobs.size():
		WorkerThreadPool.wait_for_group_task_completion(_group)
		_group = -1
	return n


func busy() -> bool:
	return _group >= 0


## Waits for the workers (call from _exit_tree).
func finish() -> void:
	if _group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_group)
		_group = -1


# ------------------------------------------------------------------ live rebuilds

func mark_dirty(k: Vector2i) -> void:
	if in_grid(k):
		_dirty[k] = true


func dirty_count() -> int:
	return _dirty.size()


func is_dirty_at(w: Vector3) -> bool:
	return _dirty.has(chunk_of(w))


## Rebuilds dirty chunks from the live volume: every one within 1 chunk of a focus point, then up to `n` more
## (all when n < 0), nearest first. Returns how many it rebuilt.
func flush(n: int, focus_points: Array) -> int:
	_flushes += 1
	if _dirty.is_empty():
		return 0
	var fc: Array[Vector2i] = []
	for p: Vector3 in focus_points:
		fc.append(chunk_of(p))
	var order := []
	for k: Vector2i in _dirty:
		var d := 1 << 30
		for f: Vector2i in fc:
			d = mini(d, maxi(absi(k.x - f.x), absi(k.y - f.y)))
		# nearest first; among equals the one rebuilt longest ago (a chunk dirty every tick must not starve the rest)
		order.append([mini(d, 2), int(_built_at.get(k, -1000)), d, k.y, k.x, k])
	order.sort()
	var done := 0
	var extra := 0
	var near_n := 0
	for e in order:
		var near: bool = int(e[2]) <= 1
		var k: Vector2i = e[5]
		if near and n >= 0 and (_flushes - int(_built_at.get(k, -1000)) < near_every or near_n >= near_max):
			continue                      # a burning chunk is dirty every tick: next to a player, ~10 rebuilds a second
		if near:
			near_n += 1
		if not near:
			if n >= 0 and extra >= n:
				break
			extra += 1
		_dirty.erase(k)
		_live[k] = true
		_built_at[k] = _flushes
		_set_body(k, _faces_of(volume, k))
		builds_live += 1
		done += 1
	return done


# ------------------------------------------------------------------ fence

## Pushes a body back FENCE voxels short of any neighbouring chunk with no collision yet (it keeps falling,
## jumping and turning; only the move into the unbuilt chunk is taken back). Returns true if it moved the body.
func fence(body: CharacterBody3D) -> bool:
	if disabled_fence or complete():
		return false
	var pos := body.global_position
	var c := chunk_of(pos)
	if not chunk_ready(c):
		return false                      # the caller holds it instead
	var v := pos / voxel_m - offset
	var lo := Vector2(c.x * chunk, c.y * chunk)
	var hi := lo + Vector2(chunk, chunk)
	var vel := body.velocity
	var moved := false
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if chunk_ready(c + d):
			continue
		var px := (v.x - (hi.x - FENCE)) if d.x > 0 else ((lo.x + FENCE) - v.x if d.x < 0 else INF)
		var pz := (v.z - (hi.y - FENCE)) if d.y > 0 else ((lo.y + FENCE) - v.z if d.y < 0 else INF)
		if d.x != 0 and d.y != 0:
			if px <= 0.0 or pz <= 0.0:
				continue
			if px < pz:
				pz = INF
			else:
				px = INF
		if d.x != 0 and px > 0.0 and px != INF:
			v.x -= px * d.x
			vel.x = minf(vel.x, 0.0) if d.x > 0 else maxf(vel.x, 0.0)
			moved = true
		if d.y != 0 and pz > 0.0 and pz != INF:
			v.z -= pz * d.y
			vel.z = minf(vel.z, 0.0) if d.y > 0 else maxf(vel.z, 0.0)
			moved = true
	if not moved:
		return false
	body.global_position = (v + offset) * voxel_m
	body.velocity = vel
	return true
