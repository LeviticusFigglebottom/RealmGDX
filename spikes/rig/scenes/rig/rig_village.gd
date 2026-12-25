extends Node3D
## M2 rig test scene: the reference slice (the village tile of the region) with collision, the player
## (1st person by default, V for 3rd) and three rigged practice dummies walking patrols, plus a rigged
## villager sitting by the campfire talking (the seated-action vocabulary on the new rig).
## Controls: see PlayerController. Run: godot --path spikes/rig res://scenes/rig/rig_village.tscn
##
## Fall-through fix (docs/BACKLOG.md "Fall-through"): proto-0.1 built collision for only a 288 x 256
## voxel rectangle of the 768 x 704 region that RegionBuilder draws, so 85% of the visible ground held
## nothing up. Now:
##   - collision covers EVERY 64-voxel chunk of the region: the chunks round the spawn are built before
##     the player appears, the rest on the WorkerThreadPool (faces) and attached a few per frame;
##   - the player is held still (physics off) while any chunk under or beside it has no collision yet,
##     and appears only after a downward ray finds the floor at the spawn (safe spawn probe);
##   - invisible walls stand on the four region edges;
##   - a safety net respawns the player at the last safe floor spot if it ever drops below the terrain
##     or the kill plane, and logs it (print + push_warning + user://fall_log.txt);
##   - RigActor clamps the fall speed and ray-checks each falling step (actors/rig_actor.gd).
##
## Scale fix (docs/SCALE.md, docs/WALKABILITY.md; owner report "are houses large enough ... fully
## furnished?"): proto-0.1 showed the reference cottage, a hollow shell with a 26-voxel door drawn shut,
## in a forest with 184 trunk pairs too close to pass. The village now builds a generated v2 house
## (BuildingPlan.generate(HOUSE_SEED): 2.0 m doors standing open, deep front steps, a furnished hall
## with a hearth, a staircase with a stairwell to a furnished loft) and the v2 region (trails through the
## forest, trunks a capsule apart). The yard, props and patrols follow the house's box.
## User args (after `--`): `legacy` = the proto-0.1 collision (for the before/after fall test), `v1` = the
## proto-0.1 world (reference cottage, v1 forest), `--test-sweep [minutes=N]` = run tests/fall_sweep.gd
## in this scene and quit with its result.

const S := 1.0 / 16.0
const OFF := Vector3(-SliceBuilder.NX / 2.0, 0.0, -SliceBuilder.NZ / 2.0)   # slice.gd's offset
const LEGACY_COLLIDE := Rect2i(32, 64, 288, 256)   # proto-0.1's only collision (kept for `legacy`)
const CHUNK := 64
const NEAR_CHUNKS := 1              # chunks (Chebyshev) round the spawn built before the player appears
const SHAPES_PER_FRAME := 6         # background chunks attached per physics frame
const KILL_BELOW := 4.0             # m below the region's lowest ground = certainly fallen out
const UNDER_GROUND := 1.0           # m below the terrain top of the column = through the ground
const UNDER_FRAMES := 6             # ... for this many frames in a row
const WALL_T := 1.0                 # edge wall thickness (m)
const SPAWN := Vector2(118, 214)
## The village house (docs/SCALE.md): a lowland 1.5-storey cottage, 5 x 3 bays (5.1 x 3.1 m inside), a
## gabled porch, an inglenook, a quarter-turn stair to a loft with beds. Its front stays on the reference
## cottage's line (z 167) facing the path, so the yard and the camp keep their places.
const HOUSE_SEED := 70
const HOUSE_FRONT := Vector2i(140, 167)

signal collision_complete

var slice: Node3D
var player: PlayerController
var dummies: Array[NpcDummy] = []
var sitter: NpcDummy
var legacy := false
var v1 := false                     # the proto-0.1 world: reference cottage, v1 forest
var builder: RegionBuilder
var respawns := 0                   # safety-net rescues (each one is a fall that the fix failed to stop)
var holds := 0                      # frames the player was held because its chunks were not ready
var holds_air := 0                  # of those, frames it was held off the floor (mid-jump or falling)
var _slow_build := "slowbuild" in OS.get_cmdline_user_args()
var fences := 0                     # frames the collision fence turned the player back
var spawn_pos := Vector3.ZERO
var spawned := false                # the safe-spawn probe has placed the player
var kill_y := -INF

var _col_root: Node3D
var _chunks: Array[Vector2i] = []   # chunk origins (voxels) still to build in the background
var _ready_chunks := {}             # Vector2i chunk index -> true
var _faces: Array = []              # per background chunk: PackedVector3Array once built (null before)
var _done_flags := PackedByteArray()
var _attached := 0
var _group := -1
var _mutex := Mutex.new()
var _claimed := PackedByteArray()   # background chunk taken by a worker
var _focus := Vector2i.ZERO         # chunk index the player is in (workers build nearest to it first)
var _held_v := Vector3.ZERO         # the player's velocity when a hold began, given back when it ends
var _held := false
var _safe_ring: Array[Vector3] = [] # last safe floor positions (oldest first)
var _under := 0
var _fall_log: FileAccess


func _ready() -> void:
	process_physics_priority = 10      # after the player's move: the collision fence corrects that move
	legacy = "legacy" in OS.get_cmdline_user_args()
	v1 = legacy or "v1" in OS.get_cmdline_user_args()
	slice = load("res://scenes/slice/slice.tscn").instantiate()
	slice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if not v1:
		var rb: RegionBuilder = slice.get("builder")
		rb.v2 = true
		rb.house_plan = BuildingPlan.generate(HOUSE_SEED, {}, rb.pal)
		rb.house_lot = Vector2i(HOUSE_FRONT.x, HOUSE_FRONT.y - rb.house_plan.length_z())
	add_child(slice)
	builder = slice.get("builder")
	var b := builder
	_col_root = Node3D.new()
	_col_root.name = "Collision"
	add_child(_col_root)
	var t0 := Time.get_ticks_msec()
	if legacy:
		for cz in range(LEGACY_COLLIDE.position.y, LEGACY_COLLIDE.end.y, CHUNK):
			for cx in range(LEGACY_COLLIDE.position.x, LEGACY_COLLIDE.end.x, CHUNK):
				RigWorld.add_collision(_col_root, b.volume.build_collision(Vector2i(cx, cz), Vector2i(cx + CHUNK, cz + CHUNK), S, OFF))
		print("RigVillage: LEGACY collision for %d x %d voxels in %d ms" % [LEGACY_COLLIDE.size.x, LEGACY_COLLIDE.size.y, Time.get_ticks_msec() - t0])
	else:
		_collision_near_then_background(SPAWN)
		_edge_walls()
		var lo := 1 << 30
		for g in b.ground:
			lo = mini(lo, g)
		kill_y = (lo + OFF.y) * S - KILL_BELOW
		print("RigVillage: collision near the spawn (%d chunks) in %d ms; %d more in the background" % [_ready_chunks.size(), Time.get_ticks_msec() - t0, _chunks.size()])
		_open_fall_log()
	var mat: Material = slice.get("_mat_voxel")
	var glow: Material = slice.get("_mat_glow")
	var fire: Vector3i = b.anchors[&"fire"]
	spawn_pos = at(SPAWN)
	var look_at := Vector2(196, 214) if v1 else Vector2(b.door_front())   # v2: facing the house's open door
	player = RigWorld.spawn_player(self, spawn_pos, _yaw(SPAWN, look_at), mat, glow)
	player.cam.make_current()
	if legacy:
		spawned = true
	else:
		player.set_physics_process(false)          # held until the spawn probe finds the floor
	var patrols := patrols_for(b.house_box())
	for i in patrols.size():
		var pts: Array = patrols[i]
		var fam: StringName = [&"", &"blade", &"heavy"][i]
		var d := RigWorld.spawn_dummy(self, at(pts[0]), _yaw(pts[0], pts[1]), mat, glow, RigWorld.LOOKS[i + 1], 100 + i, fam,
				&"brute" if i == 2 else &"default")
		for p: Vector2 in pts:
			d.patrol.append(at(p))
		d.block_mode = &"react" if i == 1 else &"never"
		d.retaliate = i == 1
		dummies.append(d)
	# A villager on the ground by the fire, talking (the old seated-action vocabulary on the new rig).
	var seat := Vector2(fire.x - 14, fire.z + 4)
	sitter = RigWorld.spawn_dummy(self, at(seat), _yaw(seat, Vector2(fire.x, fire.z)), mat, glow, RigWorld.LOOKS[4], 200, &"")
	sitter.sitting = &"sit_ground"
	sitter.anim.action = &"talk"
	var args := OS.get_cmdline_user_args()
	if "--test-sweep" in args or "test-sweep" in args:
		var sweep: Node = load("res://tests/fall_sweep.gd").new()
		sweep.name = "FallSweep"
		sweep.set("village", self)
		sweep.set("quit_when_done", true)
		add_child(sweep)


## Patrols (voxel x, z): before the house's front, west of the camp, along the east end. For the reference
## box (140..205 x 118..167) these are proto-0.1's patrols exactly.
static func patrols_for(hb: Dictionary) -> Array:
	var ex := mini(hb.x1 - 9, 196)                 # the yard fence starts at x 206 (SliceBuilder._fence)
	return [
		[Vector2(hb.x0 + 10, hb.z1 + 23), Vector2(ex, hb.z1 + 23), Vector2(ex, hb.z1 + 47), Vector2(hb.x0 + 10, hb.z1 + 47)],
		[Vector2(96, 196), Vector2(96, 236), Vector2(80, 236)],
		[Vector2(hb.x1 + 17, hb.z0 + 10), Vector2(hb.x1 + 17, hb.z1 + 9)],
	]


## World position standing on the ground at a voxel column.
func at(c: Vector2) -> Vector3:
	return (Vector3(c.x, builder.gh(int(c.x), int(c.y)) + 1.3, c.y) + OFF) * S


static func _yaw(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


func vox(w: Vector3) -> Vector3:
	return w / S - OFF


## Terrain top (m) of the column under a world position; -INF outside the region.
func ground_y(w: Vector3) -> float:
	var v := vox(w)
	var x := floori(v.x)
	var z := floori(v.z)
	if x < 0 or z < 0 or x >= builder.nx or z >= builder.nz:
		return -INF
	return (builder.gh(x, z) + 1 + OFF.y) * S


func collision_done() -> bool:
	return legacy or (_chunks.is_empty() or _attached == _chunks.size())


# ---------- collision ----------

func _chunk_of(w: Vector3) -> Vector2i:
	var v := vox(w)
	return Vector2i(floori(v.x / CHUNK), floori(v.z / CHUNK))


## Every chunk within 1 of the actor's chunk (that lies in the region) has its collision.
func collision_ready_at(w: Vector3) -> bool:
	if legacy:
		return true
	var c := _chunk_of(w)
	var ncx := ceili(float(builder.nx) / CHUNK)
	var ncz := ceili(float(builder.nz) / CHUNK)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := c + Vector2i(dx, dz)
			if k.x < 0 or k.y < 0 or k.x >= ncx or k.y >= ncz:
				continue
			if not _ready_chunks.has(k):
				return false
	return true


func _collision_near_then_background(spawn: Vector2) -> void:
	var b := builder
	var sc := Vector2i(floori(spawn.x / CHUNK), floori(spawn.y / CHUNK))
	var near: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for cz in range(0, b.nz, CHUNK):
		for cx in range(0, b.nx, CHUNK):
			var k := Vector2i(cx / CHUNK, cz / CHUNK)
			if maxi(absi(k.x - sc.x), absi(k.y - sc.y)) <= NEAR_CHUNKS:
				near.append(Vector2i(cx, cz))
			else:
				far.append(Vector2i(cx, cz))
	# Nearest first, so the area the player can reach soonest is solid soonest.
	far.sort_custom(func(a: Vector2i, c: Vector2i) -> bool:
		return (a / CHUNK - sc).length_squared() < (c / CHUNK - sc).length_squared())
	# Near ring: built in parallel and attached before the player exists.
	var nf := []
	nf.resize(near.size())
	var vol := b.volume
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void:
		nf[i] = vol.build_collision(near[i], near[i] + Vector2i(CHUNK, CHUNK), S, OFF), near.size(), -1, true, "near collision")
	WorkerThreadPool.wait_for_group_task_completion(g)
	for i in near.size():
		RigWorld.add_collision(_col_root, nf[i])
		_ready_chunks[near[i] / CHUNK] = true
	# The rest: faces on worker threads, shapes attached on the main thread a few per frame.
	_chunks = far
	_faces.resize(far.size())
	_done_flags.resize(far.size())
	_done_flags.fill(0)
	_claimed.resize(far.size())
	_claimed.fill(0)
	_focus = sc
	if far.is_empty():
		return
	_group = WorkerThreadPool.add_group_task(_build_far, far.size(), -1, false, "region collision")


## One background chunk per call: the worker takes the unbuilt chunk nearest the player's chunk NOW
## (not in spawn order), so a player sprinting away from the spawn has the ground ahead built first.
func _build_far(_i: int) -> void:
	_mutex.lock()
	var best := -1
	var bd := 1 << 30
	for j in _chunks.size():
		if _claimed[j] == 0:
			var d := (_chunks[j] / CHUNK - _focus).length_squared()
			if d < bd:
				bd = d
				best = j
	if best >= 0:
		_claimed[best] = 1
	_mutex.unlock()
	if best < 0:
		return
	var c := _chunks[best]
	if _slow_build:
		OS.delay_msec(400)           # test hook: a slow machine, so the sweep's hold phase meets the fence
	var f := builder.volume.build_collision(c, c + Vector2i(CHUNK, CHUNK), S, OFF)
	_mutex.lock()
	_faces[best] = f
	_done_flags[best] = 1
	_mutex.unlock()


func _attach_ready_chunks() -> void:
	if _group < 0 or _attached == _chunks.size():
		return
	var n := 0
	_mutex.lock()
	if player != null:
		_focus = _chunk_of(player.global_position)
	for i in _chunks.size():
		# Chunks next to the player are attached at once; the rest a few per frame.
		if _done_flags[i] == 1 and (n < SHAPES_PER_FRAME or maxi(absi(_chunks[i].x / CHUNK - _focus.x), absi(_chunks[i].y / CHUNK - _focus.y)) <= 1):
			_done_flags[i] = 2
			RigWorld.add_collision(_col_root, _faces[i])
			_faces[i] = null
			_ready_chunks[_chunks[i] / CHUNK] = true
			_attached += 1
			n += 1
	_mutex.unlock()
	if _attached == _chunks.size():
		WorkerThreadPool.wait_for_group_task_completion(_group)
		_group = -1
		print("RigVillage: collision complete for the whole %d x %d voxel region (%d chunks)" % [builder.nx, builder.nz, _ready_chunks.size()])
		collision_complete.emit()


func _exit_tree() -> void:
	if _group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_group)
		_group = -1


## Invisible walls just outside the four region edges, from below the kill plane to well above the sky.
func _edge_walls() -> void:
	var b := builder
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := OFF.x * S
	var x1 := (b.nx + OFF.x) * S
	var z0 := OFF.z * S
	var z1 := (b.nz + OFF.z) * S
	var y0 := -20.0
	var y1 := b.ny * S + 20.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	var boxes := [
		[Vector3(x0 - WALL_T * 0.5, cy, (z0 + z1) * 0.5), Vector3(WALL_T, hy, z1 - z0 + 2 * WALL_T)],
		[Vector3(x1 + WALL_T * 0.5, cy, (z0 + z1) * 0.5), Vector3(WALL_T, hy, z1 - z0 + 2 * WALL_T)],
		[Vector3((x0 + x1) * 0.5, cy, z0 - WALL_T * 0.5), Vector3(x1 - x0 + 2 * WALL_T, hy, WALL_T)],
		[Vector3((x0 + x1) * 0.5, cy, z1 + WALL_T * 0.5), Vector3(x1 - x0 + 2 * WALL_T, hy, WALL_T)],
	]
	for bx in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)


# ---------- spawn probe and safety net ----------

func _physics_process(_dt: float) -> void:
	if legacy:
		return
	_attach_ready_chunks()
	# Villagers are held (physics off) while the chunk under them has no collision yet, or they fall
	# through (dummy 2's patrol by the house is outside the 3 x 3 built before the first frame).
	for d: Node in dummies:
		var on := _ready_chunks.has(_chunk_of((d as Node3D).global_position))
		if d.is_physics_processing() != on:
			d.set_physics_process(on)
	if player == null:
		return
	if not spawned:
		_spawn_probe()
		return
	var pos := player.global_position
	# Fence: a player that outruns the background build meets an invisible wall FENCE voxels short of a
	# chunk with no collision yet (it keeps falling, jumping and turning; proto2 froze it in mid-air).
	if not collision_ready_at(pos) and _ready_chunks.has(_chunk_of(pos)):
		pos = _fence(pos)
	# Hold the player still while the ground under it has no collision yet (a teleport into the unbuilt
	# region; the fence keeps a running player out of that case).
	var ok := legacy or _ready_chunks.has(_chunk_of(pos))
	if player.is_physics_processing() != ok:
		player.set_physics_process(ok)
	if not ok:
		# Held: physics off until the chunks round it are in. Its velocity is kept and given back, so a
		# held jump carries on where it stopped instead of dropping dead from the air (proto2 zeroed it).
		if not _held:
			_held = true
			_held_v = player.velocity
		holds += 1
		if not player.is_on_floor():
			holds_air += 1
		player.velocity = Vector3.ZERO
		return
	if _held:
		_held = false
		player.velocity = _held_v
	_safety_net(pos)


const FENCE := 6.0                  # voxels: the capsule (4.5) and a margin, kept out of an unbuilt chunk


func _chunk_ok(k: Vector2i) -> bool:
	var ncx := ceili(float(builder.nx) / CHUNK)
	var ncz := ceili(float(builder.nz) / CHUNK)
	return k.x < 0 or k.y < 0 or k.x >= ncx or k.y >= ncz or _ready_chunks.has(k)


func _fence(pos: Vector3) -> Vector3:
	var c := _chunk_of(pos)
	var v := vox(pos)
	var lo := Vector2(c.x * CHUNK, c.y * CHUNK)
	var hi := lo + Vector2(CHUNK, CHUNK)
	var vel := player.velocity
	var moved := false
	# Sides first, then corners (a corner pushes out along its shallower axis).
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if _chunk_ok(c + d):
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
		return pos
	fences += 1
	var w := (v + OFF) * S
	player.global_position = w
	player.velocity = vel
	return w


## A downward ray at the spawn column (and a small spiral round it) finds the floor; the player is placed
## on it and its physics switched on. Run on the first physics frame, when the near collision is in the space.
func _spawn_probe() -> void:
	var space := get_world_3d().direct_space_state
	for r in [0, 4, 8, 12, 16, 24, 32]:
		for k in (1 if r == 0 else 8):
			var c := SPAWN + Vector2(r, 0).rotated(k * TAU / 8.0)
			var top := (Vector3(c.x, builder.ny + 4, c.y) + OFF) * S
			var bot := (Vector3(c.x, -8, c.y) + OFF) * S
			var q := PhysicsRayQueryParameters3D.create(top, bot, 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
				continue
			var feet: Vector3 = hit.position + Vector3(0, 0.02, 0)
			# Headroom for the standing capsule.
			var sq := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = RigActor.RADIUS
			cap.height = RigActor.HEIGHT
			sq.shape = cap
			sq.collision_mask = 1
			var clear := false
			for h in 9:                            # uneven voxel ground: lift until the capsule is clear
				sq.transform = Transform3D(Basis(), feet + Vector3(0, h * S + RigActor.HEIGHT * 0.5 + 0.01, 0))
				if space.intersect_shape(sq, 1).is_empty():
					feet += Vector3(0, h * S, 0)
					clear = true
					break
			if not clear:
				continue
			player.global_position = feet
			player.velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			spawn_pos = feet
			_safe_ring = [feet]
			spawned = true
			player.set_physics_process(true)
			print("RigVillage: spawn probe placed the player on the floor at voxel %s" % vox(feet).round())
			return
	push_warning("RigVillage: spawn probe found no floor near %s; retrying next frame" % SPAWN)


func _safety_net(pos: Vector3) -> void:
	var g := ground_y(pos)
	if player.is_on_floor() and pos.y >= g - 0.25:
		if _safe_ring.is_empty() or _safe_ring[-1].distance_to(pos) > 0.5:
			_safe_ring.append(pos)
			if _safe_ring.size() > 8:
				_safe_ring.pop_front()
	var reason := ""
	if pos.y < kill_y:
		reason = "below the kill plane (y %.2f < %.2f)" % [pos.y, kill_y]
	elif g == -INF:
		reason = "outside the region"
	elif pos.y < g - UNDER_GROUND:
		_under += 1
		if _under >= UNDER_FRAMES:
			reason = "%.2f m under the terrain top" % (g - pos.y)
	else:
		_under = 0
	if reason != "":
		_respawn(reason)


func _respawn(reason: String) -> void:
	respawns += 1
	_under = 0
	# The oldest remembered safe spot (a step or two back from wherever things went wrong).
	var to: Vector3 = _safe_ring[0] if not _safe_ring.is_empty() else spawn_pos
	var msg := "FALL-THROUGH caught #%d: player at voxel %s %s; respawned at voxel %s" % [respawns, vox(player.global_position).round(), reason, vox(to).round()]
	push_warning(msg)
	print("RigVillage: " + msg)
	if _fall_log:
		_fall_log.store_line("%s %s" % [Time.get_datetime_string_from_system(), msg])
		_fall_log.flush()
	player.global_position = to + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.knock = Vector3.ZERO
	player.reset_physics_interpolation()
	_safe_ring = [to]


## A script or test moved the player: forget the old safe spots.
func teleported(w: Vector3) -> void:
	_safe_ring = [w]
	_under = 0


func _open_fall_log() -> void:
	_fall_log = FileAccess.open("user://fall_log.txt", FileAccess.READ_WRITE)
	if _fall_log == null:
		_fall_log = FileAccess.open("user://fall_log.txt", FileAccess.WRITE)
	if _fall_log:
		_fall_log.seek_end()
