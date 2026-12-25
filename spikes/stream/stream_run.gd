extends Node3D
## M3 streaming spike (docs/STREAMING.md). One scene, three modes (user args after `--`):
##   mode=walk  (default) scripted 2 km run, 2 players (a walker on physics + a flyer), metrics JSON + shots
##   mode=seam  render seam test: magenta background, no far field, captures across the full-res/LOD border,
##              counts magenta pixels, plus the live numeric edge audit (TerrainStreamer.check_seams)
##   mode=fall  fall sweep (works headless): collision coverage rays, 15 m drops, teleports into unloaded ground,
##              a 25 m/s sprint and a seeded random walk; legacy=1 turns the fence, safety net and fall guard off
##   mode=adv   adversarial fall sweep (from the 2026-12-11 verification, headless): real 15 m drops incl. section
##              borders / corners, 2 walkers apart at 25 m/s, far teleports of one walker while the other sprints,
##              sprints along a section border line and a corner diagonal, a run past the +-2 km map edge;
##              spikes=1 injects seeded 120-250 ms stalls on 5% of frames (default on in this mode)
##   mode=seamat live numeric seam audit (check_seams) with the focus at columns (fx, fz..fz-3); the default (40, 9)
##              is the verification F1 repro (seed 7, flora 1x). PASS iff every audit has 0 uncovered rows
## Common args: seed=7 mesh=10 coll=2 near=4 lod=8 far=8 threads=6 lod_threads=2 budget=3000 flora=2 skirts=1
##              out=<json> shot=<png prefix>
## Round 2: look=1000 (collision lookahead ms, 0 = round 1), slow=1 (walkers cap their speed to the ready collision
##              reach instead of running into the fence; 0 = round 1 freeze only), upv=0 (fixed upload vertex budget
##              per frame; 0 = adaptive to the measured RS flush), flushms=1.6 (adaptive flush target),
##              covercoll=0 (1 = ground cover collides, as round 1). legacy=1 also sets look=0 unless look= is given

const S := 1.0 / 16.0
const BIOMES := ["temperate_meadow", "mixed_forest", "pine_upland"]

var opt := {mode = "walk", out = "", km = 2.0, speed = 10.0, fly_speed = 10.0, seed = 7, mesh = 10, coll = 2, near = 4,
		lod = 8, far = 8, threads = 6, lod_threads = 4, budget = 2400, shot = "", skirts = 1, lodon = 1, faron = 1,
		flora = 1.0, legacy = 0, minutes = 1.0, players = 2, shots = 3, lodshadows = 1, sunshadows = 1, fps = 60, collbudget = 1000, trace = 0, spikes = 0, fx = 40, fz = 9,
		look = 1000, slow = 1, upv = 0, flushms = 1.6, covercoll = 0, unbudgeted = 0, gate = 0, upv_cap = 260000, rid_budget = 450}
var world := VoxelWorld.new()
var ts := TerrainStreamer.new()
var loader: BiomeLoader
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var walkers: Array[StreamWalker] = []
var flyer := Vector3.ZERO
var focus_extra: Array[Vector3] = []   # metres; extra focus points (flyer)
var _t_last := 0
var frame_ms: Array[float] = []
var _prof_walk := false
var _walk_dist_m := 0.0
var _walk_biome := ""
var _walk_step_us := 0
var _seam_audit_us := 0
var _state_us := 0
var _prev_ts_us := 0
var _prev_focus_us := 0
var _prev_ts_prof: Dictionary = {}
var _frame_spikes: Array = []
var _has_ts_frame_prof := false
var _ready_done := false
var spike_on := false               # adv: injected 120-250 ms main-thread stalls on 5% of frames
var spikes_done := 0
var spike_rng := RandomNumberGenerator.new()


func _arg(k: String, d: Variant) -> Variant:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			var v := a.substr(k.length() + 1)
			return float(v) if d is float else (int(v) if d is int else v)
	return d


func _ready() -> void:
	for k in opt:
		opt[k] = _arg(k, opt[k])
	if opt.legacy:
		# legacy = every protection off, the round-2 collision lookahead too (unless look= is given): with the
		# lookahead on, unfenced walkers survived the fall sweep (round 2), so legacy would lose its teeth
		if int(_arg("look", -1)) < 0:
			opt.look = 0
		print("stream: LEGACY (fence, safety net, fall guard, collision lookahead off)")
	if opt.unbudgeted:
		if int(_arg("budget", -1)) < 0:
			opt.budget = 3000
		if int(_arg("collbudget", -1)) < 0:
			opt.collbudget = 1500
		print("stream: UNBUDGETED negative control (worker RS upload, sync check_seams, unbudgeted eviction/free, no prewarm)")
	if String(opt.mode) == "hitch_gate":
		opt.gate = 1
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(opt.fps)
	_setup_scene()
	_setup_streamer()
	print("stream: map hash ", ts.map_hash(), " opts ", opt)
	match String(opt.mode):
		"walk", "hitch_gate": _run_walk()
		"seam": _run_seam()
		"fall": _run_fall()
		"static": _run_static()
		"adv": _run_adv()
		"seamat": _run_seamat()
		"selftest": _run_selftest()
		_: push_error("unknown mode")


func _setup_scene() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.32, 0.5, 0.78)
	psm.sky_horizon_color = Color(0.7, 0.78, 0.86)
	psm.ground_horizon_color = Color(0.7, 0.78, 0.86)
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.7, 0.78, 0.86)
	env.fog_depth_begin = 160.0
	env.fog_depth_end = 1150.0
	env.fog_depth_curve = 1.2
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	cam = Camera3D.new()
	cam.far = 1600.0
	cam.near = 0.05
	cam.fov = 70.0
	add_child(cam)


func _setup_streamer() -> void:
	world.set_mesh_params(S, Vector3.ZERO)
	var data_dir := ProjectSettings.globalize_path("res://").path_join("../../data/biomes").simplify_path()
	loader = BiomeLoader.new(world, data_dir)
	var bl := []
	for id in BIOMES:
		bl.append(loader.load_biome(id))
	if not loader.skipped.is_empty():
		print("stream: data not realised yet: ", loader.skipped)
	var mv := ShaderMaterial.new()
	mv.shader = load("res://shaders/stream_voxel.gdshader")
	var ml := ShaderMaterial.new()
	ml.shader = mv.shader
	ml.set_shader_parameter(&"sway_scale", 0.0)
	var mg := ShaderMaterial.new()
	mg.shader = load("res://shaders/stream_glow.gdshader")
	# keep the materials alive (the servers only hold RIDs)
	set_meta(&"mats", [mv, ml, mg])
	ts.setup(world, get_world_3d().scenario, get_world_3d().space,
			{voxel = mv.get_rid(), sway = mv.get_rid(), glow = mg.get_rid(), lod = ml.get_rid(), far = ml.get_rid()})
	ts.set_map(opt.seed, bl, {height = 512, flora_mult = opt.flora})
	ts.set_option("cover_collides", opt.covercoll != 0)  # before configure (fixed from then on)
	ts.configure(512, {mesh = opt.mesh, collision = opt.coll, near_extra = opt.near, lod_chunks = opt.lod, far_tiles = opt.far},
			opt.threads, opt.lod_threads)
	ts.set_option("skirts", opt.skirts != 0)
	ts.set_option("lod", opt.lodon != 0)
	ts.set_option("far", opt.faron != 0)
	ts.set_option("shadows_lod", opt.lodshadows != 0)
	ts.set_option("collision_budget_usec", opt.collbudget)
	ts.set_option("collision_lookahead_ms", opt.look)
	ts.set_option("upload_flush_ms", opt.flushms)
	if opt.upv > 0:
		ts.set_option("upload_vertices", opt.upv)
	sun.shadow_enabled = opt.sunshadows != 0
	_has_ts_frame_prof = ts.has_method("get_last_frame_profile")
	if _has_ts_frame_prof:
		ts.set_option("upload_max_verts", opt.upv_cap)
		ts.set_option("rid_free_budget_usec", opt.rid_budget)
		if opt.unbudgeted != 0:
			ts.set_option("unbudgeted", true)


func _exit_tree() -> void:
	ts.clear()


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var fms := 0.0
	if _t_last > 0:
		fms = (now - _t_last) / 1000.0
		frame_ms.append(fms)
	_t_last = now
	var w_phys_us := 0
	for w in walkers:
		w_phys_us += w.accum_phys_us
		w.accum_phys_us = 0
	var walk_step_us := _walk_step_us
	var seam_audit_us := _seam_audit_us
	var state_us := _state_us
	_walk_step_us = 0
	_seam_audit_us = 0
	_state_us = 0
	var tf0 := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	for w in walkers:
		pts.append(w.global_position / S)
	for f in focus_extra:
		pts.append(f / S)
	if pts.is_empty():
		pts.append(cam.global_position / S)
	ts.set_focus_points(pts)
	var tf1 := Time.get_ticks_usec()
	ts.update(opt.budget)
	var tf2 := Time.get_ticks_usec()
	if _prof_walk and fms > 0.0 and (fms > 30.0 or seam_audit_us > 0):
		# Notice: fms is the elapsed time from the PREVIOUS _process start to THIS _process start,
		# so it encompasses the previous frame's focus + ts.update + render/present + THIS frame's physics/walk/audit!
		var accounted_ms := (_prev_focus_us + _prev_ts_us + w_phys_us + walk_step_us + seam_audit_us + state_us) / 1000.0
		var rec := {
			frame = frame_ms.size() - 1,
			frame_ms = snappedf(fms, 0.01),
			prev_focus_ms = snappedf(_prev_focus_us / 1000.0, 0.01),
			prev_ts_update_ms = snappedf(_prev_ts_us / 1000.0, 0.01),
			walker_phys_ms = snappedf(w_phys_us / 1000.0, 0.01),
			walk_step_ms = snappedf(walk_step_us / 1000.0, 0.01),
			seam_audit_ms = snappedf(seam_audit_us / 1000.0, 0.01),
			state_ms = snappedf(state_us / 1000.0, 0.01),
			render_other_ms = snappedf(fms - accounted_ms, 0.01),
			dist_m = snappedf(_walk_dist_m, 0.1),
			biome = _walk_biome,
		}
		if _has_ts_frame_prof:
			rec["prev_ts_prof"] = _prev_ts_prof
		_frame_spikes.append(rec)
	_prev_focus_us = tf1 - tf0
	_prev_ts_us = tf2 - tf1
	if _has_ts_frame_prof:
		_prev_ts_prof = ts.call("get_last_frame_profile")
	if spike_on and spike_rng.randf() < 0.05:
		spikes_done += 1
		OS.delay_msec(120 + spike_rng.randi() % 130)


func ground_m(x: float, z: float) -> float:
	return float(ts.ground_height(int(floor(x / S)), int(floor(z / S))) + 1) * S


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _settle(max_s := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	await _frames(3)
	while not ts.is_settled():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > max_s * 1000.0:
			print("stream: settle timed out: ", ts.get_state())
			return false
	print("stream: settled in %d ms: %s" % [Time.get_ticks_msec() - t0, ts.get_state()])
	return true


func _new_walker(id: int, pos: Vector3) -> StreamWalker:
	var w := StreamWalker.new()
	add_child(w)
	w.setup(ts, id, pos, opt.legacy == 0, opt.legacy == 0, opt.legacy == 0, opt.slow != 0)
	walkers.append(w)
	return w


func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var b := a.duplicate()
	b.sort()
	return b[clampi(int(ceil(p / 100.0 * b.size())) - 1, 0, b.size() - 1)]


func _summ(a: Array) -> Dictionary:
	return {n = a.size(), p50 = _pct(a, 50), p95 = _pct(a, 95), p99 = _pct(a, 99), max = _pct(a, 100)}


func _write(r: Dictionary, name: String) -> void:
	var path: String = opt.out if opt.out != "" else ProjectSettings.globalize_path("res://results/%s.json" % name)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(r, "  "))
	f.close()
	print("stream: wrote ", path)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("stream: shot ", path)


# ================================================================ route: a heading that crosses all three biomes

func _route(start: Vector3, km: float) -> Dictionary:
	var best := {score = -1.0}
	for a in range(0, 360, 10):
		var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var seen := {}
		var changes := 0
		var last := ""
		for i in int(km * 1000.0 / 16.0):
			var p := start + d * (i * 16.0)
			var b := ts.biome_at(int(p.x / S), int(p.z / S))
			seen[b] = seen.get(b, 0) + 1
			if b != last:
				changes += 1
				last = b
		var mn := 1e9
		for k in seen:
			mn = minf(mn, seen[k])
		var score: float = seen.size() * 1000.0 + (mn if seen.size() >= 3 else 0.0) - changes * 2.0
		if score > best.score:
			best = {score = score, angle = a, dir = d, biomes = seen, changes = changes}
	return best


# ================================================================ walk

func _run_walk() -> void:
	var start := Vector3(8.0, 0, 8.0)
	var r1 := _route(start, opt.km)
	var dir: Vector3 = r1.dir
	var dir2 := dir.rotated(Vector3.UP, deg_to_rad(140.0))
	print("stream: route heading %d deg, biome samples %s; flyer heading %d deg" % [r1.angle, r1.biomes, int(r1.angle + 140) % 360])
	start.y = ground_m(start.x, start.z) + 0.1
	var w := _new_walker(0, start)
	if opt.players >= 2:
		flyer = start + Vector3(0, 12, 0)
		focus_extra = [flyer]
		ts.set_actor(1, flyer / S, dir2 * opt.fly_speed / S)
	_place_cam(w, dir)
	var t0 := Time.get_ticks_msec()
	await _settle(120.0)
	var ring_ms := Time.get_ticks_msec() - t0
	while not w.live:
		await get_tree().physics_frame
	ts.get_metrics(true)
	frame_ms.clear()
	_frame_spikes.clear()
	_walk_step_us = 0
	_seam_audit_us = 0
	_state_us = 0
	_prof_walk = true
	var dist := 0.0
	var fdist := 0.0
	var biomes_hit: Array = []
	var last_b := ""
	var seams: Array = []
	var shots_done := 0
	var stuck_t := 0.0
	var last_prog := 0.0
	var unstuck := 0
	var blocked := 0
	var side := 0.0
	var side_t := 0.0
	var t_walk := Time.get_ticks_msec()
	var path_err := 0.0
	var states: Array = []
	var shot_at: Array = []
	var audit_inflight := false
	var audit_at_m := 0.0
	var use_async_audit: bool = ts.has_method("start_seam_audit") and int(opt.unbudgeted) == 0
	while dist < opt.km * 1000.0:
		await get_tree().physics_frame
		var _ws0 := Time.get_ticks_usec()
		var dt := 1.0 / 60.0
		var p := w.global_position
		dist = maxf(dist, (p - start).dot(dir))
		_walk_dist_m = dist
		# steer to the path point 6 m ahead (with a sidestep when blocked)
		var lateral := (p - start) - dir * (p - start).dot(dir)
		path_err = maxf(path_err, lateral.length())
		var target := start + dir * (dist + 6.0) + dir.cross(Vector3.UP) * side
		var to := target - p
		to.y = 0
		w.wish = to.normalized() * opt.speed
		stuck_t += dt
		if stuck_t >= 1.0:
			var prog := dist - last_prog
			if prog < 2.0:
				w.jump = true
			if prog < 1.0:
				side = (4.0 if randi() % 2 == 0 else -4.0)
				side_t = 2.0
			last_prog = dist
			stuck_t = 0.0
			blocked = blocked + 1 if (prog < 0.3 and w.live) else 0
			if blocked >= 2:
				blocked = 0
				# a hard block (tree / steep wall): hop ahead, counted
				var q := p + dir * 4.0
				w.teleported(Vector3(q.x, ground_m(q.x, q.z) + 0.2, q.z))
				unstuck += 1
		side_t -= dt
		if side_t <= 0.0:
			side = 0.0
		# flyer
		if opt.players >= 2 and fdist < opt.km * 1000.0:
			fdist += opt.fly_speed * dt
			var fp := start + dir2 * fdist
			var gy := maxf(ground_m(fp.x, fp.z), ground_m(fp.x + dir2.x * 10.0, fp.z + dir2.z * 10.0))
			flyer = Vector3(fp.x, gy + 12.0, fp.z)
			focus_extra = [flyer]
			ts.set_actor(1, flyer / S, dir2 * opt.fly_speed / S)
		_place_cam(w, dir)
		var b := ts.biome_at(int(p.x / S), int(p.z / S))
		_walk_biome = b
		if b != last_b:
			biomes_hit.append({biome = b, at_m = snappedf(dist, 1.0)})
			last_b = b
		_walk_step_us += Time.get_ticks_usec() - _ws0
		if audit_inflight:
			var sa_p: Dictionary = ts.call("poll_seam_audit")
			if bool(sa_p.get("done", false)):
				sa_p.at_m = audit_at_m
				seams.append(sa_p)
				audit_inflight = false
		# live seam audits and shots at fixed fractions of the walk
		if shots_done < opt.shots and not audit_inflight and dist >= opt.km * 1000.0 * (shots_done + 0.5) / opt.shots:
			if use_async_audit:
				var _sa0 := Time.get_ticks_usec()
				if bool(ts.call("start_seam_audit")):
					audit_inflight = true
					audit_at_m = dist
				_seam_audit_us += Time.get_ticks_usec() - _sa0
			else:
				var _sa0 := Time.get_ticks_usec()
				var sa := ts.check_seams()
				var _sa1 := Time.get_ticks_usec()
				_seam_audit_us += _sa1 - _sa0
				sa.at_m = dist
				sa.audit_ms = snappedf((_sa1 - _sa0) / 1000.0, 0.01)
				seams.append(sa)
			var _st0 := Time.get_ticks_usec()
			states.append(ts.get_state())
			_state_us += Time.get_ticks_usec() - _st0
			if opt.shot != "":
				var sf0 := frame_ms.size()
				await _shot("%s_%d.png" % [opt.shot, shots_done])
				shot_at.append([sf0, frame_ms.size() + 2])
			shots_done += 1
	_prof_walk = false
	var secs := (Time.get_ticks_msec() - t_walk) / 1000.0
	var m := ts.get_metrics(false)
	while audit_inflight:
		var sa_p: Dictionary = ts.call("poll_seam_audit")
		if bool(sa_p.get("done", false)):
			sa_p.at_m = audit_at_m
			seams.append(sa_p)
			audit_inflight = false
		else:
			await get_tree().process_frame
	# frames that carry a save_png are reported separately (as in M1 Track V), not counted as hitches
	var fm: Array = []
	var shot_ms: Array = []
	for i in frame_ms.size():
		var near_shot := false
		for a in shot_at:
			if i >= int(a[0]) and i <= int(a[1]):
				near_shot = true
		if near_shot:
			shot_ms.append(frame_ms[i])
		else:
			fm.append(frame_ms[i])
	var hitches := 0
	var stalls_50 := 0
	var stalls_100 := 0
	for f in fm:
		if f > 33.3:
			hitches += 1
		if f > 50.0:
			stalls_50 += 1
		if f > 100.0:
			stalls_100 += 1
	var worst_spikes := _frame_spikes.duplicate()
	worst_spikes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.frame_ms) > float(b.frame_ms))
	var r := {
		mode = String(opt.mode), options = opt, map_hash = ts.map_hash(), route_heading_deg = r1.angle, route_biome_samples = r1.biomes,
		initial_ring_ms = ring_ms, walked_m = dist, flown_m = fdist, seconds = secs, frames = fm.size(),
		frame_ms = _summ(fm), frames_over_33ms = hitches, frames_over_50ms = stalls_50, frames_over_100ms = stalls_100,
		pct_over_33ms = (100.0 * hitches / fm.size()) if fm.size() > 0 else 0.0,
		shot_frames_ms = shot_ms, worst_frames = worst_spikes.slice(0, 40),
		metrics = m, walker = w.counters(), unstuck_hops = unstuck,
		walker_max_path_error_m = path_err, biomes_crossed = biomes_hit, seam_audits = seams, states = states,
		gpu = RenderingServer.get_video_adapter_name(), rendering_driver = RenderingServer.get_current_rendering_driver_name(),
	}
	var hg := hitch_gate(r)
	r.hitch_gate = hg
	r.pass = bool(hg.pass)
	_write(r, "hitch_gate" if String(opt.mode) == "hitch_gate" else "walk")
	print("stream walk done: frame p95 %.2f p99 %.2f max %.2f, over33 %d (%.2f%%), over50 %d, over100 %d, upload p95 %.2f p99 %.2f max %.2f, evict max %.2f, ts_upd p99 %.2f, gen p95 %.2f, falls %d, hitch_gate %s" % [
			r.frame_ms.p95, r.frame_ms.p99, r.frame_ms.max, hitches, r.pct_over_33ms, stalls_50, stalls_100,
			m.upload_ms.get("p95", 0.0), m.upload_ms.get("p99", 0.0), m.upload_ms.get("max", 0.0),
			m.evict_ms.get("max", 0.0), m.update_ms.get("p99", 0.0), m.section_gen_ms.get("p95", 0.0), w.falls,
			"PASS" if bool(hg.pass) else "FAIL"])
	get_tree().quit(0 if (opt.gate == 0 or bool(hg.pass)) else 1)


static func hitch_gate(r: Dictionary) -> Dictionary:
	var m: Dictionary = r.get("metrics", {})
	var up: Dictionary = m.get("upload_ms", {})
	var ev: Dictionary = m.get("evict_ms", {})
	var es: Dictionary = m.get("evict_scan_ms", {})
	var tu: Dictionary = m.get("update_ms", {})
	var wk: Dictionary = r.get("walker", {})
	var seams_bad := 0
	for s: Dictionary in r.get("seam_audits", []):
		seams_bad += int(s.get("uncovered_rows", 0))
	var checks := {
		upload_p99_lt_4ms = float(up.get("p99", 999.0)) < 4.0,
		upload_p95_lt_2_5ms = float(up.get("p95", 999.0)) < 2.5,
		over33_lt_0_5pct = float(r.get("pct_over_33ms", 100.0)) < 0.5,
		stalls_over_100ms_eq_0 = int(r.get("frames_over_100ms", r.get("frames_over_50ms", 999))) == 0,
		ts_update_p99_lt_8ms = float(tu.get("p99", 999.0)) < 8.0,
		evict_p99_lt_2_5ms = float(ev.get("p99", 999.0)) < 2.5,
		evict_scan_p99_lt_1ms = float(es.get("p99", 0.0)) < 1.0,
		zero_falls = int(wk.get("falls", 1)) == 0 and int(wk.get("respawns", 1)) == 0,
		zero_fence_holds = int(wk.get("fence_holds", 1)) == 0,
		zero_holes = int(m.get("hole_frames", 1)) == 0 and int(m.get("overlap_column_frames", 1)) == 0,
		zero_seam_cracks = seams_bad == 0,
	}
	var ok := true
	for k in checks:
		if not bool(checks[k]):
			ok = false
	checks["pass"] = ok
	return checks


func _place_cam(w: StreamWalker, dir: Vector3) -> void:
	var p := w.global_position
	var back := p - dir * 5.0
	cam.global_position = Vector3(back.x, maxf(p.y, ground_m(back.x, back.z)) + 2.6, back.z)
	cam.look_at(p + dir * 6.0 + Vector3(0, 1.0, 0))


# ================================================================ static: frame cost of a settled view

func _run_static() -> void:
	var p := Vector3(8, 0, 8)
	p.y = ground_m(p.x, p.z)
	focus_extra = [p]
	cam.global_position = p + Vector3(0, 2.6, -5)
	cam.look_at(p + Vector3(0, 1, 6))
	await _settle(120.0)
	await _frames(30)
	frame_ms.clear()
	await _frames(300)
	var r := {mode = "static", options = opt, frame_ms = _summ(frame_ms.duplicate()), state = ts.get_state(),
			fps = Performance.get_monitor(Performance.TIME_FPS),
			draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			primitives = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			objects = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			video_mem_mb = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0}
	print("stream static: ", JSON.stringify(r))
	_write(r, "static")
	get_tree().quit()


# ================================================================ seam (render + numeric)

func _run_seam() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 0, 1)
	env.fog_enabled = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var spots := [Vector3(8, 0, 8), Vector3(-700, 0, 420), Vector3(900, 0, -600)]
	var res := []
	var total := 0
	var idx := 0
	for s: Vector3 in spots:
		s.y = ground_m(s.x, s.z)
		cam.global_position = s + Vector3(0, 3, 0)
		focus_extra = [s]
		await _settle(120.0)
		var audit := ts.check_seams()
		var rm: float = opt.mesh * 4.0   # full-res ring edge (m)
		for a in range(0, 360, 45):
			var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
			for side in [-1, 1]:
				# stand just inside (or just outside) the full-res edge and look across it, down at 35 degrees
				var c: Vector3 = s + d * (rm + 2.0 + side * 6.0)
				c.y = ground_m(c.x, c.z) + 4.0
				cam.global_position = c
				var look := c + d * float(side * -1 if side > 0 else 1) * 10.0
				look.y = c.y - 7.0
				cam.look_at(look)
				await _frames(3)
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				# background shows as magenta. Open background (sky past the terrain) is connected to the image
				# border; a crack is background enclosed by geometry. Flood fill from the border on a half-res mask.
				var cr := _cracks(img)
				var n: int = cr.x
				var sky: int = cr.y
				total += n
				res.append({spot = s, angle = a, side = side, crack_px = n * 4, open_background_px = sky * 4})
				if opt.shot != "" and (n > 0 or (a == 0 and side == -1)):
					img.save_png("%s_%d_%d_%d.png" % [opt.shot, idx, a, side + 1])
		res.append({spot = s, audit = audit})
		idx += 1
	var r := {mode = "seam", options = opt, skirts = opt.skirts, views = res, crack_px_total = total * 4}
	_write(r, "seam_skirts%d" % opt.skirts)
	print("stream seam done: skirts=%d enclosed background (crack) px total %d" % [opt.skirts, total * 4])
	get_tree().quit()


func _cracks(src: Image) -> Vector2i:
	var img: Image = src.duplicate()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_NEAREST)
	img.convert(Image.FORMAT_RGB8)
	var W := img.get_width()
	var H := img.get_height()
	var d := img.get_data()
	var m := PackedByteArray()
	m.resize(W * H)   # 0 geometry, 1 magenta, 2 open background
	var total := 0
	for i in W * H:
		if d[i * 3] > 242 and d[i * 3 + 1] < 13 and d[i * 3 + 2] > 242:
			m[i] = 1
			total += 1
	var st := PackedInt32Array()
	for x in W:
		for y in [0, H - 1]:
			if m[y * W + x] == 1:
				m[y * W + x] = 2
				st.append(y * W + x)
	for y in H:
		for x in [0, W - 1]:
			if m[y * W + x] == 1:
				m[y * W + x] = 2
				st.append(y * W + x)
	var open := st.size()
	while not st.is_empty():
		var i: int = st[st.size() - 1]
		st.resize(st.size() - 1)
		var x := i % W
		for j in [i - W, i + W, i - 1 if x > 0 else -1, i + 1 if x < W - 1 else -1]:
			if j >= 0 and j < W * H and m[j] == 1:
				m[j] = 2
				open += 1
				st.append(j)
	return Vector2i(total - open, open)


# ================================================================ fall sweep

func _run_fall() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var spots := [Vector3(8, 0, 8), Vector3(-700, 0, 420), Vector3(900, 0, -600)]
	var report := {mode = "fall", legacy = opt.legacy, options = opt}
	var w := _new_walker(0, Vector3(8, ground_m(8, 8) + 0.1, 8))
	# 1. collision coverage at settled spots: a ray every 4 voxels over the 3x3 columns round the actor
	var miss := 0
	var rays := 0
	var on_objects := 0
	var space := get_world_3d().direct_space_state
	for s: Vector3 in spots:
		s.y = ground_m(s.x, s.z)
		w.teleported(s + Vector3(0, 0.1, 0))
		await _settle(120.0)
		# the fenced area: the walker's section column and its 8 neighbours (12 m x 12 m), a ray every 4 voxels
		var c := Vector3(floor(w.global_position.x / 4.0) * 4.0 - 4.0, 0, floor(w.global_position.z / 4.0) * 4.0 - 4.0)
		for iz in range(0, 48):
			for ix in range(0, 48):
				var x := c.x + ix * 0.25 + 0.125
				var z := c.z + iz * 0.25 + 0.125
				var top := ground_m(x, z)
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, top + 12.0, z), Vector3(x, top - 2.0, z))
				var hit := space.intersect_ray(q)
				rays += 1
				if hit.is_empty() or hit.position.y < top - 0.07:
					miss += 1
				elif hit.position.y > top + 0.07:
					on_objects += 1
	report.coverage = {rays = rays, missing = miss, hit_objects_above_ground = on_objects}
	print("fall: coverage ", report.coverage)
	# 2. real 15 m drops on an 8 x 8 grid round each spot: the body is placed (and spawned) on the ground, then lifted
	# 15 m while live and left to fall. A third of the points sit on a section border line, an eighth on a corner.
	# A drop counts only if the body was really airborne (>= 14 m over the ground after the lift and >= 30 frames
	# off the floor); the gate requires every drop to be airborne (F2: the old drops re-spawned onto the ground).
	var drop_falls := 0
	var drops := 0
	var airborne := 0
	for s: Vector3 in spots:
		for k in 64:
			var p := s + Vector3((k % 8 - 3.5) * 3.0, 0, (k / 8 - 3.5) * 3.0)
			if k % 3 == 0:
				p.x = round(p.x / 4.0) * 4.0          # on a section border (x plane)
			if k % 8 == 0:
				p.z = round(p.z / 4.0) * 4.0          # and a section corner
			var f0 := w.falls + w.respawns
			w.wish = Vector3.ZERO
			w.teleported(Vector3(p.x, ground_m(p.x, p.z) + 0.1, p.z))
			for i in 600:
				await get_tree().physics_frame
				if w.live and w.is_on_floor():
					break
			w.lift(15.0)
			var h0 := w.global_position.y - ground_m(w.global_position.x, w.global_position.z)
			var air := 0
			for i in 300:
				await get_tree().physics_frame
				if not w.is_on_floor():
					air += 1
				elif air > 0:
					break
			await _frames(10)
			drops += 1
			if h0 >= 14.0 and air >= 30:
				airborne += 1
			if w.falls + w.respawns > f0:
				drop_falls += 1
	report.drops = {drops = drops, airborne = airborne, falls = drop_falls}
	print("fall: drops ", report.drops)
	# 3. teleports into unloaded ground (fast travel / load): the fence must hold until collision exists
	var tp_falls := 0
	var tp_hold_frames: Array = []
	for k in 8:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(400.0, 900.0)
		p.y = ground_m(p.x, p.z) + 0.1
		var f0 := w.falls + w.respawns
		var h0 := w.spawn_holds
		w.teleported(p)
		for i in 240:
			await get_tree().physics_frame
		tp_hold_frames.append(w.spawn_holds - h0)
		if w.falls + w.respawns > f0:
			tp_falls += 1
	report.teleports = {teleports = 8, falls = tp_falls, spawn_hold_frames = tp_hold_frames}
	print("fall: teleports ", report.teleports)
	# 4. a 25 m/s sprint over 400 m (outruns a 2-section collision ring without the fence)
	var f0s := w.falls + w.respawns
	var h0s := w.holds
	var sl0s := w.slowed
	var st0s := w.stopped
	var sp := Vector3(30, 0, -20)
	sp.y = ground_m(sp.x, sp.z) + 0.1
	w.teleported(sp)
	while not w.live:
		await get_tree().physics_frame
	var d := Vector3(1, 0, 0.35).normalized()
	var t_run := 0.0
	while (w.global_position - sp).dot(d) < 400.0 and t_run < 60.0:
		w.wish = d * 25.0
		if w.is_on_wall():
			w.jump = true
		await get_tree().physics_frame
		t_run += 1.0 / 60.0
		if opt.get("trace", 0) and fmod(t_run, 2.0) < 1.0 / 60.0:
			var st := ts.get_state()
			print("sprint t %.1f wall %d m %.1f ready %s jobs %s backlog %s coll_pending %s up_inflight %s lod %s" % [t_run,
					Time.get_ticks_msec(), (w.global_position - sp).dot(d), ts.collision_ready(w.global_position / S, 1),
					st.world_jobs, st.world_backlog, st.get("collision_pending"), st.section_uploads_inflight, st.lod_jobs])
	w.wish = Vector3.ZERO
	report.sprint = {metres = (w.global_position - sp).dot(d), seconds = t_run, falls = w.falls + w.respawns - f0s, fence_hold_frames = w.holds - h0s,
			slowed_frames = w.slowed - sl0s, stopped_frames = w.stopped - st0s, frames = int(round(t_run * 60.0))}
	print("fall: sprint ", report.sprint)
	# 5. seeded random walk / sprint / jump, re-seeded at a random spot every 20 s
	var f0r := w.falls + w.respawns
	var t := 0.0
	var dur: float = opt.minutes * 60.0
	var heading := 0.0
	while t < dur:
		if fmod(t, 20.0) < 1.0 / 60.0:
			var a := rng.randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 300.0)
			p.y = ground_m(p.x, p.z) + 0.1
			w.teleported(p)
		if rng.randf() < 0.02:
			heading = rng.randf() * TAU
		var spd := 4.0 if rng.randf() < 0.5 else 9.0
		w.wish = Vector3(cos(heading), 0, sin(heading)) * spd
		if rng.randf() < 0.03 or w.is_on_wall():
			w.jump = true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	report.random_walk = {seconds = dur, falls = w.falls + w.respawns - f0r}
	report.walker = w.counters()
	report.events = w.events.slice(0, 40)
	var total: int = report.drops.falls + report.teleports.falls + report.sprint.falls + report.random_walk.falls
	report.pass = total == 0 and miss == 0 and report.drops.airborne == report.drops.drops
	_write(report, "fall_legacy" if opt.legacy else "fall")
	print("stream fall done: %s  coverage missing %d/%d, drop falls %d, teleport falls %d, sprint falls %d, random falls %d" % [
			"PASS" if report.pass else "FAIL", miss, rays, report.drops.falls, report.teleports.falls, report.sprint.falls, report.random_walk.falls])
	get_tree().quit(0 if report.pass else 1)


# ================================================================ adversarial fall sweep (verification 2026-12-11)
# Adopted from the independent verifier's scratch spike. Every part must give 0 falls with the fence on; legacy=1
# must fail (teeth). Also reports what the fence costs in movement (F3: frames frozen, metres planned vs covered).

func _fl(w: StreamWalker) -> int:
	return w.falls + w.respawns


func _wait_live(w: StreamWalker, max_frames := 1200) -> void:
	for i in max_frames:
		if w.live:
			return
		await get_tree().physics_frame


# Movement gate (round 2, fixed in fix pass 2): under 5% of frames frozen (fence holds + speed capped to ~0) AND both
# walkers cover at least 60% of the planned distance. Verification finding 10: frozen_pct alone passed walkers that
# never moved (legacy=1: 0.14 m and 0.0 m of 504). 60%, not the suggested 80%: on a busy machine a fenced walker
# that is only slowed (terrain, wall hops, speed cap) covered 415 of 504 m (82%); the round-1 base covered 46%.
const MOVE_MIN_FRAC := 0.6


static func movement_gate(apart: Dictionary) -> bool:
	return float(apart.frozen_pct) < 5.0 and minf(float(apart.a_m), float(apart.b_m)) >= MOVE_MIN_FRAC * float(apart.planned_m)


func _run_adv() -> void:
	var rep := {mode = "adv", legacy = opt.legacy, options = opt}
	spike_rng.seed = int(opt.seed) * 1009 + 17
	var w := _new_walker(0, Vector3(8, ground_m(8, 8) + 0.1, 8))
	await _settle(120.0)
	await _wait_live(w)
	# T1: real 15 m drops (body stays live), a third of them on section borders, an eighth on corners
	var spots := [Vector3(8, 0, 8), Vector3(-700, 0, 420), Vector3(900, 0, -600)]
	var drops := 0
	var dfalls := 0
	var airborne := 0
	for s: Vector3 in spots:
		w.teleported(Vector3(s.x, ground_m(s.x, s.z) + 0.1, s.z))
		await _wait_live(w)
		await _frames(30)
		for k in 64:
			var p := s + Vector3((k % 8 - 3.5) * 3.0, 0, (k / 8 - 3.5) * 3.0)
			if k % 3 == 0:
				p.x = round(p.x / 4.0) * 4.0 + 0.001
			if k % 8 == 0:
				p.z = round(p.z / 4.0) * 4.0 + 0.001
			var f0 := _fl(w)
			w.global_position = Vector3(p.x, ground_m(p.x, p.z) + 15.0, p.z)
			w.velocity = Vector3.ZERO
			w.wish = Vector3.ZERO
			var air := 0
			for i in 300:
				await get_tree().physics_frame
				if not w.is_on_floor():
					air += 1
				elif air > 0:
					break
			await _frames(5)
			drops += 1
			airborne += 1 if air >= 30 else 0
			if _fl(w) > f0:
				dfalls += 1
	rep.real_drops = {drops = drops, airborne = airborne, falls = dfalls}
	print("adv: real drops ", rep.real_drops)
	# T2: two walkers moving apart at 25 m/s each with frame spikes, then B teleports far every 3 s while A sprints
	var w2 := _new_walker(1, Vector3(10, ground_m(10, 8) + 0.1, 8))
	w.teleported(Vector3(8, ground_m(8, 8) + 0.1, 8))
	await _settle(120.0)
	await _wait_live(w)
	await _wait_live(w2)
	spike_on = int(_arg("spikes", 1)) != 0
	var f0a := _fl(w)
	var f0b := _fl(w2)
	var h0a := w.holds
	var h0b := w2.holds
	var s0a := w.slowed
	var s0b := w2.slowed
	var z0a := w.stopped
	var z0b := w2.stopped
	var pa := w.global_position
	var pb := w2.global_position
	var t := 0.0
	var frames := 0
	while t < 20.0:
		w.wish = Vector3(25, 0, 3)
		w2.wish = Vector3(-25, 0, -5)
		if w.is_on_wall():
			w.jump = true
		if w2.is_on_wall():
			w2.jump = true
		await get_tree().physics_frame
		t += 1.0 / 60.0
		frames += 1
	rep.apart = {seconds = t, planned_m = 25.2 * t, a_m = (w.global_position - pa).length(), b_m = (w2.global_position - pb).length(),
			a_falls = _fl(w) - f0a, b_falls = _fl(w2) - f0b, frames = frames, a_holds = w.holds - h0a, b_holds = w2.holds - h0b,
			a_slowed = w.slowed - s0a, b_slowed = w2.slowed - s0b, a_stopped = w.stopped - z0a, b_stopped = w2.stopped - z0b,
			spikes = spikes_done}
	# round 2 movement gate: frames frozen (fence holds + speed capped to ~0) under 5% for both walkers
	rep.apart.frozen_pct = 100.0 * maxf(rep.apart.a_holds + rep.apart.a_stopped, rep.apart.b_holds + rep.apart.b_stopped) / frames
	print("adv: apart ", rep.apart)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opt.seed) * 77 + 5
	f0a = _fl(w)
	f0b = _fl(w2)
	var tp := 0
	var tp_rid_max := 0
	var tp_ps_max := 0
	t = 0.0
	while t < 20.0:
		if fmod(t, 3.0) < 1.0 / 60.0:
			var a := rng.randf() * TAU
			var q := w.global_position + Vector3(cos(a), 0, sin(a)) * rng.randf_range(300.0, 900.0)
			w2.teleported(Vector3(q.x, ground_m(q.x, q.z) + 0.1, q.z))
			tp += 1
		w.wish = Vector3(-6, 0, 24)
		w2.wish = Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))
		if w.is_on_wall():
			w.jump = true
		if w2.is_on_wall():
			w2.jump = true
		await get_tree().physics_frame
		var st_tp := ts.get_state()
		tp_rid_max = maxi(tp_rid_max, int(st_tp.get("rid_free_queue", 0)))
		tp_ps_max = maxi(tp_ps_max, int(st_tp.get("ps_free_queue", 0)))
		t += 1.0 / 60.0
	rep.teleport_other = {teleports = tp, a_falls = _fl(w) - f0a, b_falls = _fl(w2) - f0b, spikes = spikes_done,
			rid_free_queue_max = tp_rid_max, ps_free_queue_max = tp_ps_max}
	print("adv: teleport_other ", rep.teleport_other)
	# T3: sprint along a section border line (x held on the plane) and along a section-corner diagonal
	for line in 2:
		var sp := Vector3(-200.0 + 0.0005, 0, 100.0) if line == 0 else Vector3(-300.0, 0, -300.0)
		var d := Vector3(0, 0, 1) if line == 0 else Vector3(1, 0, 1).normalized()
		sp.y = ground_m(sp.x, sp.z) + 0.1
		w.teleported(sp)
		w2.teleported(sp + Vector3(1, 0, 0))
		await _wait_live(w)
		var f0 := _fl(w)
		var tr := 0.0
		while (w.global_position - sp).dot(d) < 300.0 and tr < 40.0:
			w.wish = d * 25.0
			w2.wish = d * 25.0
			if line == 0:
				w.wish.x = (sp.x - w.global_position.x) * 20.0
			if w.is_on_wall():
				w.jump = true
			await get_tree().physics_frame
			tr += 1.0 / 60.0
		rep["border_sprint_%d" % line] = {metres = (w.global_position - sp).dot(d), seconds = tr, falls = _fl(w) - f0,
				max_off_line = absf(w.global_position.x - sp.x) if line == 0 else 0.0}
		print("adv: border sprint ", line, " ", rep["border_sprint_%d" % line])
	# T4: run past the +-2 km map edge
	var ep := Vector3(1940, 0, 37)
	ep.y = ground_m(ep.x, ep.z) + 0.1
	w.teleported(ep)
	w2.teleported(ep + Vector3(0, 0, 3))
	await _wait_live(w)
	var fe := _fl(w)
	var te := 0.0
	while w.global_position.x < 2150.0 and te < 30.0:
		w.wish = Vector3(20, 0, 0)
		w2.wish = Vector3(20, 0, 0)
		if w.is_on_wall():
			w.jump = true
		await get_tree().physics_frame
		te += 1.0 / 60.0
	rep.edge = {reached_x = w.global_position.x, seconds = te, falls = _fl(w) - fe}
	print("adv: edge ", rep.edge)
	spike_on = false
	# Drain any remaining rid_free_q/ps_free_q briefly so we verify bounded drain after repeated far teleports
	await _frames(30)
	var adv_m := ts.get_metrics(false)
	var adv_st := ts.get_state()
	rep.metrics = adv_m
	rep.state_end = adv_st
	rep.walker_a = w.counters()
	rep.walker_b = w2.counters()
	rep.events_a = w.events.slice(0, 30)
	rep.events_b = w2.events.slice(0, 30)
	var tot: int = rep.real_drops.falls + rep.apart.a_falls + rep.apart.b_falls + rep.teleport_other.a_falls + \
			rep.teleport_other.b_falls + rep.border_sprint_0.falls + rep.border_sprint_1.falls + rep.edge.falls
	rep.total_falls = tot
	rep.pass = tot == 0 and rep.real_drops.airborne == rep.real_drops.drops
	rep.movement_pass = movement_gate(rep.apart)
	_write(rep, "adv_legacy" if opt.legacy else "adv")
	print("stream adv done: %s total falls %d, drops airborne %d/%d; movement %s (apart frozen %.1f%% of frames, covered A %.0f B %.0f of %.0f m, slowed A %d B %d); rid_backlog_max %d (end %d), ps_backlog_max %d" % [
			"PASS" if rep.pass else "FAIL", tot, rep.real_drops.airborne, rep.real_drops.drops,
			"PASS" if rep.movement_pass else "FAIL", rep.apart.frozen_pct, rep.apart.a_m, rep.apart.b_m, rep.apart.planned_m,
			rep.apart.a_slowed, rep.apart.b_slowed,
			int(adv_m.get("rid_free_backlog_max", 0)), int(adv_st.get("rid_free_queue", 0)), int(adv_m.get("ps_free_backlog_max", 0))])
	get_tree().quit(0 if rep.pass and rep.movement_pass else 1)


# ================================================================ live seam audit at a spot
func _run_seamat() -> void:
	var res := []
	var bad := 0
	for dz in [0, -1, -2, -3]:
		var p := Vector3((opt.fx + 0.5) * 4.0, 0, (opt.fz + dz + 0.5) * 4.0)
		p.y = ground_m(p.x, p.z)
		focus_extra = [p]
		cam.global_position = p + Vector3(0, 3, 0)
		await _settle(120.0)
		await _frames(10)
		var sa: Dictionary = ts.check_seams()
		print("seamat focus col (%d,%d): " % [opt.fx, opt.fz + dz], JSON.stringify(sa))
		bad += int(sa.uncovered_rows)
		res.append(sa)
	var ok := bad == 0
	var rep := {mode = "seamat", fx = opt.fx, fz = opt.fz, seed = opt.seed, flora = opt.flora, audits = res, uncovered_rows = bad}
	rep.pass = ok
	_write(rep, "seamat")
	print("stream seamat done: %s uncovered rows %d" % ["PASS" if ok else "FAIL", bad])
	get_tree().quit(0 if ok else 1)


# ================================================================ quick self-test (fix pass 2): no streaming wait
# 1. movement_gate on recorded apart runs: legacy=1 (walkers never moved, 0 frozen frames) must FAIL; round-2 final
#    runs must PASS; a 54.5%-held base run must FAIL.
# 2. cover_collides is fixed once configure() ran: a later set_option must be ignored (it used to rewrite solid_tab
#    while workers read it).
func _run_selftest() -> void:
	var rep := {mode = "selftest"}
	var cases := [
		{name = "legacy=1 (verifier adv_leg_f)", want = false, apart = {frozen_pct = 0.0, a_m = 0.14, b_m = 0.0, planned_m = 504.0}},
		{name = "round-2 final f1", want = true, apart = {frozen_pct = 0.0, a_m = 449.0, b_m = 467.0, planned_m = 504.0}},
		{name = "round-2 final seed 3", want = true, apart = {frozen_pct = 2.2, a_m = 461.0, b_m = 452.0, planned_m = 504.0}},
		{name = "round-1 base", want = false, apart = {frozen_pct = 52.6, a_m = 234.0, b_m = 243.0, planned_m = 504.0}},
		{name = "one walker stuck", want = false, apart = {frozen_pct = 0.0, a_m = 470.0, b_m = 120.0, planned_m = 504.0}},
	]
	var bad := 0
	rep.movement = []
	for c: Dictionary in cases:
		var got := movement_gate(c.apart)
		rep.movement.append({name = c.name, want = c.want, got = got})
		print("selftest: movement_gate %s -> %s (want %s)" % [c.name, got, c.want])
		if got != c.want:
			bad += 1
	var st0: Dictionary = ts.get_state()
	var before: Variant = st0.get("cover_collides", null)
	ts.set_option("cover_collides", not bool(opt.covercoll != 0))
	var after: Variant = ts.get_state().get("cover_collides", null)
	rep.cover_collides = {configured = opt.covercoll != 0, before = before, after_set = after}
	var cc_ok: bool = before != null and after != null and bool(after) == bool(opt.covercoll != 0)
	print("selftest: cover_collides after configure: %s -> set %s -> %s (%s)" % [before, not bool(opt.covercoll != 0), after, "PASS" if cc_ok else "FAIL"])
	if not cc_ok:
		bad += 1
	# 3. hitch_gate self-test on recorded baseline vs clean walk cases
	var hg_cases := [
		{name = "fix-pass-2 baseline (439 ms stall + upload p99 5.2)", want = false,
			rep = {pct_over_33ms = 0.80, frames_over_50ms = 3, frames_over_100ms = 3, walker = {falls = 0, respawns = 0, fence_holds = 0},
				seam_audits = [{uncovered_rows = 0}],
				metrics = {upload_ms = {p95 = 2.11, p99 = 5.20}, update_ms = {p99 = 11.4}, evict_ms = {p99 = 3.11, max = 23.3}, hole_frames = 0, overlap_column_frames = 0}}},
		{name = "upload p99 breach only (4.1 ms)", want = false,
			rep = {pct_over_33ms = 0.10, frames_over_50ms = 0, frames_over_100ms = 0, walker = {falls = 0, respawns = 0, fence_holds = 0},
				seam_audits = [{uncovered_rows = 0}],
				metrics = {upload_ms = {p95 = 2.0, p99 = 4.10}, update_ms = {p99 = 4.8}, evict_ms = {p99 = 0.8, max = 1.2}, hole_frames = 0, overlap_column_frames = 0}}},
		{name = "clean hitch-free walk", want = true,
			rep = {pct_over_33ms = 0.15, frames_over_50ms = 0, frames_over_100ms = 0, walker = {falls = 0, respawns = 0, fence_holds = 0},
				seam_audits = [{uncovered_rows = 0}],
				metrics = {upload_ms = {p95 = 1.8, p99 = 2.9}, update_ms = {p99 = 4.6}, evict_ms = {p99 = 0.9, max = 1.5}, hole_frames = 0, overlap_column_frames = 0}}},
	]
	rep.hitch_gate_cases = []
	for hc: Dictionary in hg_cases:
		var got := bool(hitch_gate(hc.rep).pass)
		rep.hitch_gate_cases.append({name = hc.name, want = hc.want, got = got})
		print("selftest: hitch_gate %s -> %s (want %s)" % [hc.name, got, hc.want])
		if got != hc.want:
			bad += 1
	rep.failures = bad
	rep.pass = bad == 0
	_write(rep, "selftest")
	print("stream selftest done: %s (%d failures)" % ["PASS" if rep.pass else "FAIL", bad])
	get_tree().quit(0 if rep.pass else 1)
