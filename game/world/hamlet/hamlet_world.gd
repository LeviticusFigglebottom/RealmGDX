class_name HamletWorld
extends Node3D
## Physics + optional visual/lighting host for a stamped hamlet (multiplayer-ready: no player singleton).
## Wraps HamletStamper's VoxelVolume with CollisionStream (every 64-vox chunk), boundary edge walls,
## FallNet per player slot (including solid-voxel entrapment check), streaming physics holds for both
## players and physical NPCs, and optional chunked visual meshes + warm interior/exterior lighting.
##
## Modes:
##   legacy = false, streaming = false: builds all 64-vox collision chunks in parallel in _ready() + edge walls.
##   legacy = false, streaming = true:  builds only 3x3 near spawn in _ready(), streams remaining chunks in the
##                                      background via CollisionStream.start_background() + pump() + fence().
##   legacy = true:                     negative control for the fall-sweep gate (3x3 centre only, no edge walls,
##                                      fence disabled -> coverage & falls MUST fail).

const S := 1.0 / 16.0
const CHUNK := 64
## Visual mesh tiles (voxels). WS9: 64-vox (4 m) tiles made ~570 meshes, each drawn once per pass and once per
## shadow split (~3,650 of the hamlet's ~5,800 draw calls); 256-vox (16 m) tiles are 16x fewer. Collision keeps CHUNK.
## WS9b: 512-vox (32 m) tiles, which no longer cast (world/shadow_proxy.gd): each one's sway twin is drawn once per
## sun split, so fewer, larger tiles. The solid voxels cast through SHADOW_AREA soups made from the collision chunks.
const VIS_CHUNK := 512
## Solid-voxel shadow casters (voxels a side): the collision chunks' greedy face soup merged per area (~550k
## position-only triangles for the whole hamlet against 11.7M visual ones), each drawn once per sun split.
const SHADOW_AREA := 1024
## Tiles meshed at once (WS9b): a 32 m tile's mesh is ~1/12 of the hamlet's 33M vertices and is held three times
## while it commits, so at most two are in flight (peak memory; the census runs on shared 16 GB boxes).
const BUILD_TASKS := 2
const WALL_T := 1.0
const KILL_BELOW := 4.0
const UNDER_GROUND := 1.0
const CollisionStreamT := preload("res://actors/player/collision_stream.gd")
const FallNetT := preload("res://actors/player/fall_net.gd")
const ShadowProxyT := preload("res://world/shadow_proxy.gd")

var hamlet: Dictionary = {}
var volume: VoxelVolume
var pal: HamletPalette
var nx := 0
var ny := 0
var nz := 0
var off := Vector3.ZERO
var ground := PackedInt32Array()
var legacy := false
var streaming := false
var stream_delay_ms := 0
var stream: CollisionStreamT
var net: FallNetT
var players: Array[RigActor] = []     # Every player slot's body (no player singleton)
var npcs: Array[Node3D] = []          # Physical NPC bodies held while chunks stream
var holds := 0
var fences := 0
var kill_y := -INF
var light_count := 0
var interior_light_count := 0
var respawns: int:
	get: return net.respawns if net != null else 0

var _col_root: Node3D
var _vis_root: Node3D
var _light_root: Node3D
var _env_root: Node3D
var _solid_tab := PackedByteArray()


func setup(p_hamlet: Dictionary, p_legacy := false, p_streaming := false, p_stream_delay_ms := 0) -> HamletWorld:
	hamlet = p_hamlet
	legacy = p_legacy
	streaming = p_streaming
	stream_delay_ms = p_stream_delay_ms
	volume = hamlet.volume
	pal = hamlet.palette
	nx = int(hamlet.nx)
	ny = int(hamlet.ny)
	nz = int(hamlet.nz)
	ground = hamlet.ground
	off = Vector3(-nx * 0.5, 0.0, -nz * 0.5)
	return self


func _ready() -> void:
	process_physics_priority = 10
	_col_root = Node3D.new()
	_col_root.name = "Collision"
	add_child(_col_root)
	stream = CollisionStreamT.new().setup(volume, CHUNK, S, off, _col_root)
	var lo := 1 << 30
	for g: int in ground:
		lo = mini(lo, g)
	kill_y = (float(lo) + off.y) * S - KILL_BELOW
	net = FallNetT.new("HamletWorld")
	net.kill_y = kill_y
	net.bounds = AABB(off * S, Vector3(nx, 0.0, nz) * S)
	net.probe = out_of_world
	net.spot_ok = spot_ok
	if legacy:
		# Negative control: only 3x3 chunks around centre, no edge walls, no fence.
		stream.disabled_fence = true
		var c: Vector2i = hamlet.centre_local
		stream.build_near([world_pos(Vector3(c.x, float(gh(c.x, c.y) + 1), c.y))], 1)
	elif streaming:
		# Live streaming + fence path: build 3x3 around spawn now, stream remaining chunks on workers.
		stream.delay_ms = stream_delay_ms
		var sp: Vector3i = hamlet.anchors.spawn_road
		var sw := world_pos(Vector3(float(sp.x), float(sp.y), float(sp.z)))
		stream.build_near([sw], 1)
		stream.start_background([sw])
		_edge_walls()
	else:
		# Full coverage: build all chunks synchronously in parallel via WorkerThreadPool.
		_build_all_parallel()
		_edge_walls()


func _build_all_parallel() -> void:
	var keys: Array[Vector2i] = []
	for cz in stream.grid.y:
		for cx in stream.grid.x:
			keys.append(Vector2i(cx, cz))
	var faces_out: Array = []
	faces_out.resize(keys.size())
	var vol := volume
	var off_v := off
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var k := keys[i]
		var lo := k * CHUNK
		faces_out[i] = vol.build_collision(lo, lo + Vector2i(CHUNK, CHUNK), S, off_v),
		keys.size(), -1, true, "hamlet collision")
	WorkerThreadPool.wait_for_group_task_completion(g)
	for i in keys.size():
		stream._set_body(keys[i], faces_out[i])


func _edge_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := off.x * S
	var x1 := (float(nx) + off.x) * S
	var z0 := off.z * S
	var z1 := (float(nz) + off.z) * S
	var y0 := -20.0
	var y1 := float(ny) * S + 20.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	var boxes := [
		[Vector3(x0 - WALL_T * 0.5, cy, (z0 + z1) * 0.5), Vector3(WALL_T, hy, z1 - z0 + 2.0 * WALL_T)],
		[Vector3(x1 + WALL_T * 0.5, cy, (z0 + z1) * 0.5), Vector3(WALL_T, hy, z1 - z0 + 2.0 * WALL_T)],
		[Vector3((x0 + x1) * 0.5, cy, z0 - WALL_T * 0.5), Vector3(x1 - x0 + 2.0 * WALL_T, hy, WALL_T)],
		[Vector3((x0 + x1) * 0.5, cy, z1 + WALL_T * 0.5), Vector3(x1 - x0 + 2.0 * WALL_T, hy, WALL_T)],
	]
	for bx: Array in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)


func add_player_body(a: RigActor) -> void:
	if not players.has(a):
		players.append(a)
	net.track(a, a.global_position)
	# Immediately freeze physics if spawned into an unbuilt streaming chunk so gravity never ticks before _physics_process!
	if streaming and not legacy and stream != null and not stream.ready_at(a.global_position):
		a.set_physics_process(false)


func add_npc_body(n: Node3D) -> void:
	if not npcs.has(n):
		npcs.append(n)
	if streaming and not legacy and stream != null and not stream.ready_at(n.global_position):
		n.set_physics_process(false)


func teleported(w: Vector3, a: RigActor) -> void:
	net.teleported(a, w)
	if streaming and not legacy and stream != null:
		var ok := stream.ready_at(w)
		if a.is_physics_processing() != ok:
			a.set_physics_process(ok)


func _physics_process(_dt: float) -> void:
	if streaming and not legacy and stream != null and stream.busy():
		var pts: Array = []
		for a: RigActor in players:
			if is_instance_valid(a):
				pts.append(a.global_position)
		if pts.is_empty():
			var sp: Vector3i = hamlet.anchors.spawn_road
			pts.append(world_pos(Vector3(float(sp.x), float(sp.y), float(sp.z))))
		stream.pump(pts)
	if not legacy and stream != null:
		for n: Node3D in npcs:
			if not is_instance_valid(n):
				continue
			var n_ok := stream.ready_at(n.global_position)
			if n.is_physics_processing() != n_ok:
				n.set_physics_process(n_ok)
	for a: RigActor in players:
		if not is_instance_valid(a):
			continue
		if not legacy:
			if stream.fence(a):
				fences += 1
			var ok := stream.ready_at(a.global_position)
			if a.is_physics_processing() != ok:
				a.set_physics_process(ok)
			if not ok:
				holds += 1
				continue
			net.check(a)


func _exit_tree() -> void:
	if stream != null:
		stream.finish()


# ------------------------------------------------------------------ coordinates & probes

func gh(x: int, z: int) -> int:
	return ground[clampi(z, 0, nz - 1) * nx + clampi(x, 0, nx - 1)]


func world_pos(v: Vector3) -> Vector3:
	return (v + off) * S


func vox(w: Vector3) -> Vector3:
	return w / S - off


func ground_y(w: Vector3) -> float:
	var v := vox(w)
	var x := floori(v.x)
	var z := floori(v.z)
	if x < 0 or z < 0 or x >= nx or z >= nz:
		return -INF
	return (float(gh(x, z) + 1) + off.y) * S


func solid_v(x: int, y: int, z: int) -> bool:
	if x < 0 or z < 0 or y < 0 or x >= nx or z >= nz or y >= ny:
		return false
	var id := volume.get_voxel(x, y, z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var e: Array = pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


## Why a body's feet are out of the world ("" = valid): outside bounds, >= 1 m under terrain,
## or embedded in solid voxels (matches RigVillage's solid-entrapment probe).
func out_of_world(w: Vector3) -> String:
	var g := ground_y(w)
	if g == -INF:
		return "left the hamlet"
	if w.y < g - UNDER_GROUND:
		return "%.2f m under the terrain" % (g - w.y)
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


# ------------------------------------------------------------------ visuals, lighting & atmosphere

## Optional visual chunk meshes (built in parallel via WorkerThreadPool for fast scene startup).
func build_visuals(mat: Material, glow: Material, rect := Rect2i()) -> void:
	if _vis_root != null:
		_vis_root.queue_free()
	_vis_root = Node3D.new()
	_vis_root.name = "Visuals"
	add_child(_vis_root)
	var r := rect if rect.size != Vector2i.ZERO else Rect2i(0, 0, nx, nz)
	var chunks: Array[Rect2i] = []
	for z in range(r.position.y, r.end.y, VIS_CHUNK):
		for x in range(r.position.x, r.end.x, VIS_CHUNK):
			chunks.append(Rect2i(x, z, mini(VIS_CHUNK, r.end.x - x), mini(VIS_CHUNK, r.end.y - z)))
	var meshes: Array = []
	meshes.resize(chunks.size())
	var vol := volume
	var off_v := off
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var cr := chunks[i]
		meshes[i] = vol.build_mesh(cr.position, cr.end, S, off_v),
		chunks.size(), BUILD_TASKS, true, "hamlet visuals")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for i in meshes.size():
		var m: ArrayMesh = meshes[i]
		if m == null or m.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		for si in m.get_surface_count():
			mi.set_surface_override_material(si, glow if m.surface_get_name(si) == "glow" else mat)
		ShadowProxyT.visual_only(mi)
		_vis_root.add_child(mi)
		var twin := ShadowProxyT.sway_twin(m, mat)
		if twin != null:
			_vis_root.add_child(twin)
	_build_shadow_soups(r)


## WS9b: the solid voxels' shadow casters, one per SHADOW_AREA, from the collision chunks' face soups (the same
## greedy faces the bodies collide with; a chunk without collision yet is built here on the workers).
func _build_shadow_soups(r: Rect2i) -> void:
	var areas: Array[Rect2i] = []
	for z in range(r.position.y, r.end.y, SHADOW_AREA):
		for x in range(r.position.x, r.end.x, SHADOW_AREA):
			areas.append(Rect2i(x, z, mini(SHADOW_AREA, r.end.x - x), mini(SHADOW_AREA, r.end.y - z)))
	var faces: Array = []
	faces.resize(areas.size())
	var missing: Array = []        # [area index, Rect2i] built on the workers
	for i in areas.size():
		var a := areas[i]
		var soups: Array = []
		if a.position.x % CHUNK != 0 or a.position.y % CHUNK != 0 or a.size.x % CHUNK != 0 and a.end.x != nx \
				or a.size.y % CHUNK != 0 and a.end.y != nz:
			missing.append([i, a])
			faces[i] = soups
			continue
		for cz in range(a.position.y / CHUNK, ceili(float(a.end.y) / CHUNK)):
			for cx in range(a.position.x / CHUNK, ceili(float(a.end.x) / CHUNK)):
				var k := Vector2i(cx, cz)
				if stream != null and stream.chunk_ready(k):
					soups.append(_chunk_faces(k))
				else:
					var lo := k * CHUNK
					missing.append([i, Rect2i(lo, Vector2i(CHUNK, CHUNK))])
		faces[i] = soups
	if not missing.is_empty():
		var built: Array = []
		built.resize(missing.size())
		var vol := volume
		var off_v := off
		var g := WorkerThreadPool.add_group_task(func(j: int) -> void:
			var rr: Rect2i = missing[j][1]
			built[j] = vol.build_collision(rr.position, rr.end, S, off_v),
			missing.size(), -1, true, "hamlet shadow soups")
		WorkerThreadPool.wait_for_group_task_completion(g)
		for j in missing.size():
			(faces[int(missing[j][0])] as Array).append(built[j])
	for i in areas.size():
		var m := ShadowProxyT.soup_mesh(ShadowProxyT.merge_faces(faces[i]))
		if m != null:
			_vis_root.add_child(ShadowProxyT.soup_instance(m, "ShadowSoup_%d" % i))


## The collision face soup of a built 64-vox chunk (empty if it has no faces).
func _chunk_faces(k: Vector2i) -> PackedVector3Array:
	var body: StaticBody3D = stream._bodies.get(k)
	if body == null or body.get_child_count() == 0:
		return PackedVector3Array()
	var shape := (body.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D
	return shape.get_faces() if shape != null else PackedVector3Array()


## Warm interior hearth / loft lantern lighting + outdoor porch & green lantern pools.
## Illuminates occupied interiors warmly and keeps abandoned/barn shells readable without washing out outdoor sun.
func build_lighting(max_ext_lamps := 20) -> Node3D:
	if _light_root != null:
		_light_root.queue_free()
	_light_root = Node3D.new()
	_light_root.name = "Lighting"
	add_child(_light_root)
	light_count = 0
	interior_light_count = 0

	var add_omni := func(vox_p: Vector3, col: Color, energy: float, rng_m: float, is_int: bool) -> void:
		var l := OmniLight3D.new()
		l.position = world_pos(vox_p)
		l.light_color = col
		l.light_energy = energy
		l.omni_range = rng_m
		l.omni_attenuation = 1.45
		l.shadow_enabled = false
		_light_root.add_child(l)
		light_count += 1
		if is_int:
			interior_light_count += 1

	# 1. Interior lighting for dwellings (warm hearth firelight + upstairs loft warmth; soft daylight inside abandoned/barns).
	for rec: Dictionary in hamlet.get("placed", []):
		var info: Dictionary = rec.get("info", {})
		if info.is_empty():
			continue
		var btype := String(rec.get("type", ""))
		if btype in ["well", "wayside_shrine"]:
			continue
		var st: Dictionary = rec.get("state", {})
		var kind: StringName = st.get("kind", &"standing")
		if kind in [&"cleared", &"ruin"]:
			continue
		var is_abn := bool(st.get("abandoned", false))
		var floors: Array = info.get("floors", [])
		var anchors: Dictionary = info.get("anchors", {})
		if floors.is_empty():
			continue

		var f0: Dictionary = floors[0]
		var b0: Rect2i = f0.get("walkable_cells_bbox", info.get("footprint", Rect2i()))
		var c0 := b0.get_center()
		var y0 := float(int(f0.get("y", int(rec.pad_h) + 7)))

		if not is_abn and btype != "barn":
			# Warm glowing hearth/table pool on ground floor.
			var hp := Vector3(float(c0.x) + 0.5, y0 + 22.0, float(c0.y) + 0.5)
			var hearth_v: Variant = anchors.get(&"hearth", null)
			if hearth_v is Array and not (hearth_v as Array).is_empty():
				hearth_v = (hearth_v as Array)[0]
			if hearth_v is Vector3i or hearth_v is Vector3:
				var hv := Vector3(hearth_v)
				# Blend slightly toward room center so firelight washes hearth, table, and stair foot evenly.
				hp = Vector3(lerpf(hv.x, float(c0.x), 0.45), y0 + 20.0, lerpf(hv.z, float(c0.y), 0.45))
			add_omni.call(hp, Color(1.0, 0.78, 0.48), 2.1, 7.5, true)
			# Secondary warm window/candle bounce on ground floor if room is wide.
			if maxi(b0.size.x, b0.size.y) >= 64:
				var opp := Vector3(float(c0.x) * 2.0 - hp.x, y0 + 24.0, float(c0.y) * 2.0 - hp.z)
				opp.x = clampf(opp.x, float(b0.position.x + 8), float(b0.end.x - 8))
				opp.z = clampf(opp.z, float(b0.position.y + 8), float(b0.end.y - 8))
				add_omni.call(opp, Color(1.0, 0.89, 0.70), 1.05, 5.8, true)
			# Upper-storey loft light (illuminates stairwell top, timber deck, bed & washstand!).
			if floors.size() >= 2:
				var f1: Dictionary = floors[1]
				var b1: Rect2i = f1.get("walkable_cells_bbox", b0)
				var c1 := b1.get_center()
				var y1 := float(int(f1.get("y", int(y0) + 40)))
				add_omni.call(Vector3(float(c1.x) + 0.5, y1 + 19.0, float(c1.y) + 0.5),
						Color(1.0, 0.87, 0.66), 1.75, 6.8, true)
		else:
			# Subtle cool window daylight pool in abandoned dwellings & barns so interiors stay legible without warm firelight.
			add_omni.call(Vector3(float(c0.x) + 0.5, y0 + 24.0, float(c0.y) + 0.5),
					Color(0.76, 0.84, 0.96), 0.75, 6.2, true)

	# 2. Outdoor porch & village-green lantern posts.
	var ext_n := 0
	for lp: Variant in hamlet.get("anchors", {}).get("lamps", []):
		if ext_n >= max_ext_lamps:
			break
		if lp is Vector3i:
			add_omni.call(Vector3(lp), Color(1.0, 0.82, 0.54), 1.0, 5.0, false)
			ext_n += 1

	return _light_root


## Sky, directional sun, and soft horizon fog (gently blends the distant hamlet perimeter).
func build_environment(fog_density := 0.0018) -> Dictionary:
	if _env_root != null:
		_env_root.queue_free()
	_env_root = Node3D.new()
	_env_root.name = "Atmosphere"
	add_child(_env_root)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.50, 0.80)
	sky_mat.sky_horizon_color = Color(0.74, 0.82, 0.90)
	sky_mat.ground_bottom_color = Color(0.28, 0.33, 0.24)
	sky_mat.ground_horizon_color = Color(0.64, 0.71, 0.64)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.fog_enabled = fog_density > 0.0
	env.fog_light_color = Color(0.74, 0.81, 0.88)
	env.fog_density = fog_density
	env.fog_sky_affect = 0.42
	env.fog_aerial_perspective = 0.35
	env_node.environment = env
	_env_root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.shadow_bias = 0.04
	_env_root.add_child(sun)

	return {env = env, sun = sun, root = _env_root}
