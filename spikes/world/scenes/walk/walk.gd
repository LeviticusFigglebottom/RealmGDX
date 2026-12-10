extends Node3D
## M1 Track V gate 3c: a streamed walk over a heightfield TerrainFn, windowed, real renderer.
## godot --path spikes/world res://scenes/walk/walk.tscn -- out=<json> km=2 speed=10 radius=12 threads=6 budget=3000
## The camera flies a straight line at `speed` m/s, ~2 m above the ground; VoxelWorld streams sections around it
## (generation, sky, mesh on worker threads; mesh/collision upload under a per-frame budget on the main thread).
## Frame times are recorded only while walking (after the initial ring is ready).

const S := 1.0 / 16.0

var world := VoxelWorld.new()
var atmosphere := Atmosphere.new()
var mat_voxel: ShaderMaterial
var mat_glow: ShaderMaterial
var cam: Camera3D
var nodes := {}          # Vector3i section -> MeshInstance3D
var bodies := {}         # Vector3i section -> StaticBody3D
var opt := {out = "user://walk.json", km = 2.0, speed = 10.0, radius = 12, threads = 6, budget = 3000, shot = "", walls = 0.0}
var walking := false
var dist := 0.0          # metres walked
var t_last := 0
var t_start := 0
var frame_ms: Array[float] = []
var main_ms: Array[float] = []
var poll_ms: Array[float] = []
var upd_ms: Array[float] = []
var uploads := 0
var max_backlog := 0
var dir := Vector3(1, 0, 0.3).normalized()
var hf := {}             # heightfield params mirrored for the camera height
var shot_taken := false
var shot_frame := -1     # the save_png frame is reported separately, not counted as a hitch
var _mem0 := 0
var _last_print := 0


func _arg(k: String, d: Variant) -> Variant:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			var v := a.substr(k.length() + 1)
			return float(v) if d is float else (int(v) if d is int else v)
	return d


func _ready() -> void:
	for k in opt:
		opt[k] = _arg(k, opt[k])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	add_child(atmosphere)
	atmosphere.tod = 12.0
	atmosphere.cloud_coverage = 0.45
	atmosphere.apply()
	mat_voxel = ShaderMaterial.new()
	mat_voxel.shader = load("res://shaders/voxel.gdshader")
	mat_voxel.set_shader_parameter(&"conditions", 0.0)
	mat_glow = ShaderMaterial.new()
	mat_glow.shader = load("res://shaders/voxel_glow.gdshader")
	# materials: the overworld palette (global ids = palette ids)
	var pal := VoxelPalette.new()
	var vol := VoxelVolume.new()
	vol.create(Vector3i(1, 1, 1))
	pal.apply_to(vol)
	world.register_volume_palette(vol, false)
	var g: Dictionary = pal.groups
	hf = {seed = 11, base = 110.0, amp = 70.0, period = 420.0}
	world.set_mesh_params(S, Vector3.ZERO)
	world.set_terrain_heightfield(hf.seed, hf.base, hf.amp, hf.period, PackedInt32Array([
		g[&"grass"][0], g[&"grass"].size(), g[&"dirt"][0], g[&"dirt"].size(), g[&"stone"][0], g[&"stone"].size(), g[&"tuft"][0], g[&"tuft"].size()]))
	if opt.walls > 0.0:   # builder-like stone walls with doorways that cross section borders (denser meshes)
		world.set_terrain_structures(opt.walls, g[&"stone"][0], g[&"stone"][0])
	world.configure_streaming(256, opt.radius, 1, opt.threads)
	cam = Camera3D.new()
	cam.far = 160.0
	cam.fov = 70.0
	add_child(cam)
	_place_camera()
	_mem0 = OS.get_static_memory_usage()
	t_start = Time.get_ticks_usec()
	t_last = t_start
	print("walk: ", opt)


func _ground_m(p: Vector3) -> float:
	# same column height as HeightfieldTerrain::column (fbm 5 octaves + bumps), in metres
	var gx := int(floor(p.x / S))
	var gz := int(floor(p.z / S))
	var n := VoxelVolume.fbm(float(gx) / hf.period, float(gz) / hf.period, hf.seed, 5)
	var d := VoxelVolume.value_noise(float(gx) / 23.0, float(gz) / 23.0, hf.seed + 101)
	return float(int(hf.base + (n - 0.5) * 2.0 * hf.amp + d * 3.0)) * S


func _place_camera() -> void:
	var p := dir * dist
	var ahead := p + dir * 6.0
	var y: float = max(_ground_m(p), _ground_m(ahead)) + 2.2
	cam.position = Vector3(p.x, y, p.z)
	cam.look_at(Vector3(ahead.x, y - 1.2, ahead.z))
	var vp := cam.position / S
	world.set_focus(vp)
	world.set_actor(1, vp)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame := (now - t_last) / 1000.0
	t_last = now
	if walking:
		frame_ms.append(frame)
		dist += opt.speed * frame / 1000.0
	_place_camera()
	var t0 := Time.get_ticks_usec()
	world.update()
	var t1 := Time.get_ticks_usec()
	var items := world.poll(opt.budget, 64)
	for it: Dictionary in items:
		_apply(it)
	var t2 := Time.get_ticks_usec()
	if walking:
		upd_ms.append((t1 - t0) / 1000.0)
		poll_ms.append((t2 - t1) / 1000.0)
		main_ms.append((t2 - t0) / 1000.0)
		uploads += items.size()
		max_backlog = max(max_backlog, world.outputs_pending())
	elif world.jobs_inflight() == 0 and world.outputs_pending() == 0 and (now - t_start) > 500000:
		print("walk: initial ring ready in %d ms, %d sections shown" % [(now - t_start) / 1000, nodes.size()])
		walking = true
	if now - _last_print > 2000000:
		_last_print = now
		print("walk: t=%.1fs dist=%.0f walking=%s inflight=%d pending=%d shown=%d stats=%s" % [(now - t_start) / 1e6, dist, walking, world.jobs_inflight(), world.outputs_pending(), nodes.size(), world.get_stats()])
	# mid-walk shot at the half-way point: far outside the ring that existed before walking (the streaming frontier
	# is the edge of the mesh radius, 48 m at radius 12, inside the 160 m camera far plane)
	if walking and not shot_taken and opt.shot != "" and dist > opt.km * 500.0:
		shot_taken = true
		shot_frame = frame_ms.size()
		get_viewport().get_texture().get_image().save_png(opt.shot)
	if walking and dist >= opt.km * 1000.0:
		_finish()


func _apply(it: Dictionary) -> void:
	var s: Vector3i = it.section
	match it.op:
		"mesh":
			var old: MeshInstance3D = nodes.get(s)
			var mesh: ArrayMesh = it.mesh
			if mesh == null or mesh.get_surface_count() == 0:
				if old:
					old.queue_free()
					nodes.erase(s)
				return
			if old == null:
				old = MeshInstance3D.new()
				add_child(old)
				nodes[s] = old
			old.mesh = mesh
			for i in mesh.get_surface_count():
				old.set_surface_override_material(i, mat_glow if mesh.surface_get_name(i) == "glow" else mat_voxel)
		"collision":
			var b: StaticBody3D = bodies.get(s)
			if b == null:
				b = StaticBody3D.new()
				b.add_child(CollisionShape3D.new())
				add_child(b)
				bodies[s] = b
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(it.faces)
			(b.get_child(0) as CollisionShape3D).shape = shape
		"collision_off":
			if bodies.has(s):
				bodies[s].queue_free()
				bodies.erase(s)
		"evict":
			if nodes.has(s):
				nodes[s].queue_free()
				nodes.erase(s)
			if bodies.has(s):
				bodies[s].queue_free()
				bodies.erase(s)


func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	return b[clampi(int(ceil(p / 100.0 * b.size())) - 1, 0, b.size() - 1)]


func _summ(a: Array) -> Dictionary:
	return {n = a.size(), p50 = _pct(a, 50), p95 = _pct(a, 95), p99 = _pct(a, 99), max = _pct(a, 100)}


func _finish() -> void:
	set_process(false)
	var shot_ms := 0.0
	if shot_frame >= 0 and shot_frame < frame_ms.size():   # the frame after save_png carries its cost
		shot_ms = frame_ms[shot_frame]
		frame_ms.remove_at(shot_frame)
	var hitch := 0
	for f in frame_ms:
		if f > 33.3:
			hitch += 1
	var mt := world.take_mesh_times()
	var r := {
		options = opt, walked_m = dist, frames = frame_ms.size(), seconds = (Time.get_ticks_usec() - t_start) / 1e6,
		frame_ms = _summ(frame_ms), frames_over_33ms = hitch, main_thread_ms = _summ(main_ms), update_ms = _summ(upd_ms),
		poll_upload_ms = _summ(poll_ms), uploads = uploads, max_output_backlog = max_backlog,
		mesh_job_ms = _summ(Array(mt)), stats = world.get_stats(), sections_shown = nodes.size(), bodies = bodies.size(),
		static_mem_mb = (OS.get_static_memory_usage() - _mem0) / 1048576.0,
		gpu = RenderingServer.get_video_adapter_name(), shot_frame_ms = shot_ms,
		rendering_driver = RenderingServer.get_current_rendering_driver_name(),
	}
	var f := FileAccess.open(opt.out, FileAccess.WRITE)
	f.store_string(JSON.stringify(r, "  "))
	f.close()
	print("walk done: ", JSON.stringify(r))
	get_tree().quit()
