class_name RigVillage
extends Node3D
## The rig in the reference slice (M2): instances res://scenes/slice/slice.tscn (read-only) and adds
## collision for the whole region, a local player (PlayerController -> RigActor through commands), three
## rigged practice dummies on patrols and a rigged villager sitting by the campfire talking. Not a scene
## file (game/scenes/** belongs to the integrator): add `RigVillage.new()` to a tree, or use the test.
##
## Fall-through fix (docs/BACKLOG.md "Fall-through"), ported from spikes/rig:
##   - collision covers EVERY 64-voxel chunk of the region: the chunks round the spawn are built before
##     the player appears, the rest on the WorkerThreadPool (faces) and attached a few per frame;
##   - the player is held still (physics off) while any chunk under or beside it has no collision yet,
##     and appears only after a downward ray finds the floor at the spawn (safe spawn probe);
##   - invisible walls stand on the four region edges;
##   - a safety net respawns the player at the last safe floor spot if it ever drops below the terrain
##     or the kill plane, and logs it (print + push_warning + user://fall_log.txt);
##   - RigActor clamps the fall speed and ray-checks each falling step.
## The collision streaming (CollisionStream: near first, the rest nearest to EVERY player on worker threads, a fence
## and a hold) and the safety net (FallNet: one ring of safe spots per body) are shared with the inn (scenes/inn).
## No player singleton: `players` holds every body a PlayerSlot drives; `player`/`pc` are the window's own (slot 0).
## `add_player(body)` adds another slot's body (tests, a network peer): it gets the spawn probe, fence and net too.
##
## Walkable world (docs/SCALE.md; owner: "you can walk between trees in a forest"), ported from spikes/rig 0.2: the
## village builds the v2 region (trails, trunks a body apart: 60/60 forest routes against v1's 31/60; M2 verifier: 21
## of 26 straight walks into game/'s densest v1 cells stopped within 3 m) and a generated v2 house (open 2.0 m doors,
## a furnished hall, a stair to a loft). The yard, props and patrols follow the house's box. `v1` (user arg) or
## `RigVillage.new()` with `v1 = true` set before it enters the tree gives the reference world.
## The safety net also catches a body inside solid voxels (a trunk, a rock face: it only knew "1 m under the terrain
## top"), and it respawns only at spots with a floor and room for the body (`spot_ok`).

const S := 1.0 / 16.0
const OFF := Vector3(-SliceBuilder.NX / 2.0, 0.0, -SliceBuilder.NZ / 2.0)   # slice.gd's offset
const CHUNK := 64
const NEAR_CHUNKS := 1              # chunks (Chebyshev) round the spawn built before the player appears
const KILL_BELOW := 4.0             # m below the region's lowest ground = certainly fallen out
const UNDER_GROUND := 1.0           # m below the terrain top of the column = through the ground
const WALL_T := 1.0                 # edge wall thickness (m)
const SPAWN := Vector2(118, 214)
## The village house (docs/SCALE.md): a lowland 1.5-storey cottage, 5 x 3 bays, a gabled porch, an inglenook, a
## quarter-turn stair to a loft with beds. Its front stays on the reference cottage's line (z 167).
const HOUSE_SEED := 70
const HOUSE_FRONT := Vector2i(140, 167)
const CollisionStreamT := preload("res://actors/player/collision_stream.gd")
const FallNetT := preload("res://actors/player/fall_net.gd")
## Patrols (voxel x, z) of the reference world: before the cottage's front, west of the camp, along the east gable.
const PATROLS := [
	[Vector2(150, 190), Vector2(196, 190), Vector2(196, 214), Vector2(150, 214)],
	[Vector2(96, 196), Vector2(96, 236), Vector2(80, 236)],
	[Vector2(222, 128), Vector2(222, 176)],
]

signal collision_complete

var slice: Node3D
var pc: PlayerController            # the window's player: its input source and cameras
var player: RigActor                # the body it drives (players[0])
var players: Array[RigActor] = []   # every player slot's body
var dummies: Array[NpcDummy] = []
var sitter: NpcDummy
var legacy := false
var builder: RegionBuilder
var stream: CollisionStreamT
var net: FallNetT
var respawns: int:                  # safety-net rescues (each one is a fall that the fix failed to stop)
	get: return net.respawns if net else 0
var holds := 0                      # frames a player was held because its chunk had no collision yet
var fences := 0                     # frames the collision fence turned a player back
var spawn_pos := Vector3.ZERO
var spawned: bool:                  # the safe-spawn probe has placed every player
	get: return _unplaced.is_empty()
var kill_y := -INF

var _col_root: Node3D
var _unplaced := {}                 # body -> true until the spawn probe stands it on the floor
var _complete_sent := false
var v1 := false                     # the reference world (v1 forest, reference cottage); set before _ready, or `v1`
var _solid_tab := PackedByteArray() # palette id -> 1 if collision-solid (does not sway)


func _ready() -> void:
	process_physics_priority = 10      # after the players' moves: the fence corrects that move
	slice = load("res://scenes/slice/slice.tscn").instantiate()
	slice.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v1 = v1 or "v1" in OS.get_cmdline_user_args()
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
	stream = CollisionStreamT.new().setup(b.volume, CHUNK, S, OFF, _col_root)
	spawn_pos = at(SPAWN)
	var n: int = stream.build_near([spawn_pos], NEAR_CHUNKS)
	stream.start_background([spawn_pos])
	_edge_walls()
	var lo := 1 << 30
	for g in b.ground:
		lo = mini(lo, g)
	kill_y = (lo + OFF.y) * S - KILL_BELOW
	net = FallNetT.new("RigVillage")
	net.kill_y = kill_y
	net.bounds = AABB(OFF * S, Vector3(b.nx, 0, b.nz) * S)
	net.probe = out_of_world
	net.spot_ok = spot_ok
	print("RigVillage: collision near the spawn (%d chunks) in %d ms; %d more in the background" % [n, Time.get_ticks_msec() - t0, stream.total() - n])
	var mat: Material = slice.get("_mat_voxel")
	var glow: Material = slice.get("_mat_glow")
	var fire: Vector3i = b.anchors[&"fire"]
	var look_at := Vector2(196, 214) if v1 else Vector2(b.door_front())   # v2: facing the house's open door
	pc = RigWorld.spawn_player(self, spawn_pos, _yaw(SPAWN, look_at), mat, glow)
	add_player(pc.actor)
	if pc.cam:
		pc.cam.make_current()
	var patrols: Array = PATROLS if v1 else patrols_for(b.house_box())
	for i in patrols.size():
		var pts: Array = patrols[i]
		var fam: StringName = [&"", &"blade", &"heavy"][i]
		var d := RigWorld.spawn_dummy(self, at(pts[0]), _yaw(pts[0], pts[1]), mat, glow, RigWorld.look(i + 1), 100 + i, fam,
				&"brute" if i == 2 else &"default")
		for p: Vector2 in pts:
			d.patrol.append(at(p))
		d.block_mode = &"react" if i == 1 else &"never"
		d.retaliate = i == 1
		dummies.append(d)
	# A villager on the ground by the fire, talking (the old seated-action vocabulary on the new rig).
	var seat := Vector2(fire.x - 14, fire.z + 4)
	sitter = RigWorld.spawn_dummy(self, at(seat), _yaw(seat, Vector2(fire.x, fire.z)), mat, glow, RigWorld.look(4), 200, &"")
	sitter.sitting = &"sit_ground"
	sitter.anim.action = &"talk"


## Another player slot's body (held until the spawn probe stands it on the floor; fenced and netted like slot 0).
func add_player(a: RigActor) -> void:
	if players.is_empty():
		player = a
	players.append(a)
	a.set_physics_process(false)
	_unplaced[a] = true
	net.track(a, a.global_position)


## Patrols round the house's box: before its front, west of the camp, along its east end. For the reference box
## (140..205 x 118..167) these are PATROLS exactly.
static func patrols_for(hb: Dictionary) -> Array:
	var ex := mini(hb.x1 - 9, 196)                 # the yard fence starts at x 206 (SliceBuilder._fence)
	return [
		[Vector2(hb.x0 + 10, hb.z1 + 23), Vector2(ex, hb.z1 + 23), Vector2(ex, hb.z1 + 47), Vector2(hb.x0 + 10, hb.z1 + 47)],
		[Vector2(96, 196), Vector2(96, 236), Vector2(80, 236)],
		[Vector2(hb.x1 + 17, hb.z0 + 10), Vector2(hb.x1 + 17, hb.z1 + 9)],
	]


## A collision-solid voxel (it does not sway: leaves, grass and flowers are walk-through).
func solid_v(x: int, y: int, z: int) -> bool:
	if x < 0 or z < 0 or y < 0 or x >= builder.nx or z >= builder.nz or y >= builder.ny:
		return false
	var id := builder.volume.get_voxel(x, y, z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var e: Array = builder.pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


## Why a body's feet are out of the world ("" = they are not): 1 m or more under the terrain top, or sunk into
## solid voxels (the four voxels over the feet of its centre column, and the column a third of the way up its
## body: a body pushed into a trunk or a rock face; M2 verifier: one stood 18 voxels into a trunk for 900 frames).
func out_of_world(w: Vector3) -> String:
	var g := ground_y(w)
	if w.y < g - UNDER_GROUND:
		return "%.2f m under the terrain top" % (g - w.y)
	var v := vox(w)
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	var feet := 0
	for y in range(fy + 1, fy + 5):
		feet += 1 if solid_v(x, y, z) else 0
	if feet >= 4:
		return "sunk 0.25 m into solid voxels"
	var core := 0
	for y in range(fy + 6, fy + 20):
		core += 1 if solid_v(x, y, z) else 0
	if core >= 8:
		return "inside solid voxels (%d of 14 over the knees)" % core
	return ""


## A respawn spot is good if it is in the world, a floor is under it, and the body's centre column has room.
func spot_ok(w: Vector3) -> bool:
	if out_of_world(w) != "":
		return false
	var v := vox(w)
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	var floor_under := false
	for y in range(fy, fy - 4, -1):
		if solid_v(x, y, z):
			floor_under = true
			break
	if not floor_under:
		return false
	for y in range(fy + 1, fy + 26):
		if solid_v(x, y, z):
			return false
	return true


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
	return stream.complete()


## Every chunk within 1 of the position's chunk has its collision.
func collision_ready_at(w: Vector3) -> bool:
	return stream.ready_around(w)


func _exit_tree() -> void:
	if stream:
		stream.finish()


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


# ---------- streaming, spawn probe, fence and safety net (every player) ----------

func _physics_process(_dt: float) -> void:
	var focus := []
	for a: RigActor in players:
		focus.append(a.global_position)
	stream.pump(focus)
	if stream.complete() and not _complete_sent:
		_complete_sent = true
		print("RigVillage: collision complete for the whole %d x %d voxel region (%d chunks)" % [builder.nx, builder.nz, stream.total()])
		collision_complete.emit()
	# Villagers are held (physics off) while the chunk under them has no collision yet.
	for d: Node in dummies:
		var on := stream.ready_at((d as Node3D).global_position)
		if d.is_physics_processing() != on:
			d.set_physics_process(on)
	for a: RigActor in players:
		if _unplaced.has(a):
			if _spawn_probe(a):
				_unplaced.erase(a)
			continue
		if stream.fence(a):
			fences += 1
		var ok := stream.ready_at(a.global_position)
		if a.is_physics_processing() != ok:
			a.set_physics_process(ok)    # held: its velocity is kept and carries on when the chunk is in
		if not ok:
			holds += 1
			continue
		net.check(a)


## A downward ray at the body's column (and a spiral round it) finds the floor; the body is lifted 0..8 voxels
## until the standing capsule is clear, placed, and its physics switched on. False if no floor yet.
func _spawn_probe(a: RigActor) -> bool:
	var space := get_world_3d().direct_space_state
	var c0 := Vector2(vox(a.global_position).x, vox(a.global_position).z)
	for r in [0, 4, 8, 12, 16, 24, 32]:
		for k in (1 if r == 0 else 8):
			var c := c0 + Vector2(r, 0).rotated(k * TAU / 8.0)
			var top := (Vector3(c.x, builder.ny + 4, c.y) + OFF) * S
			var bot := (Vector3(c.x, -8, c.y) + OFF) * S
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, bot, 1))
			if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
				continue
			var sq := PhysicsShapeQueryParameters3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = RigActor.RADIUS
			cap.height = RigActor.HEIGHT
			sq.shape = cap
			sq.collision_mask = 1
			for h in 9:
				var feet: Vector3 = hit.position + Vector3(0, 0.02 + h * S, 0)
				sq.transform = Transform3D(Basis(), feet + Vector3(0, RigActor.HEIGHT * 0.5 + 0.01, 0))
				if not space.intersect_shape(sq, 1).is_empty():
					continue
				a.global_position = feet
				a.velocity = Vector3.ZERO
				a.reset_physics_interpolation()
				if a == player:
					spawn_pos = feet
				net.track(a, feet)
				a.set_physics_process(true)
				print("RigVillage: spawn probe placed %s on the floor at voxel %s" % [a.name, vox(feet).round()])
				return true
	push_warning("RigVillage: spawn probe found no floor near %s; retrying next frame" % c0)
	return false


## A script or test moved a player: forget its old safe spots.
func teleported(w: Vector3, a: RigActor = null) -> void:
	net.teleported(a if a != null else player, w)
