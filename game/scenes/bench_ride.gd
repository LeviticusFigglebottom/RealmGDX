extends Node
## The benchmark ride: the same way through the real game every time, in the exported game as in the editor, for every
## merge to be held against the one before.
##   RealmGDX.exe -- --bench-ride=<report.json> [--bench-preset=high] [--bench-size=1920x1080] --saves-root=<dir> --prefs-dir=<dir>
## (tools/perf/bench_ride.sh runs it in the measuring slot). Inert unless the argument is there; attached by the launcher
## as the release flow probe is.
##
## Legs: `title` (the title screen: hardly any work, so its uneven frames are the machine's own, the baseline the others
## are read against), `stand` (Belorgard's square by day), `ride` (along a road into the nearest settlement at a gallop),
## `town` (through it), `night` (the same way back at night), `fight` (in the barrow among its occupants, awake).
## Vertical sync and the frame limit are off. A line a leg: average, 1 % low (the mean of the slowest hundredth), worst
## frame, frames over 33 and 100 ms, draw calls, GPU time, video memory. The report also traces every hitch: when, where,
## how long, and what the frame was made of (GPU, scripts, physics, pipelines compiled, the pager's longest step).

const ARG := "--bench-ride="
const TAG := "BENCH_RIDE"
const HITCH_MS := 25.0
const GALLOP := 10.0
const _Quality := preload("res://polish/graphics_quality.gd")

var launcher: Node = null
var out_path := ""
var preset := "high"
var size := Vector2i(1920, 1080)
var _legs: Array = []
var _hitches: Array = []
var _t0 := 0


static func value_of(args: PackedStringArray, prefix: String) -> String:
	for a: String in args:
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""


static func wanted(args: PackedStringArray) -> bool:
	return value_of(args, ARG) != ""


static func attach_if_requested(host: Node, args: PackedStringArray) -> Node:
	if host == null or not wanted(args):
		return null
	var b: Node = (load("res://scenes/bench_ride.gd") as Script).new()
	b.name = "BenchRide"
	b.set("launcher", host)
	b.set("out_path", value_of(args, ARG))
	if value_of(args, "--bench-preset=") != "":
		b.set("preset", value_of(args, "--bench-preset="))
	var s := value_of(args, "--bench-size=").split("x")
	if s.size() == 2:
		b.set("size", Vector2i(int(s[0]), int(s[1])))
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(b)
	b.call_deferred(&"run")
	return b


## A leg's numbers from its frames (ms). Pure (game/tests/prod_perf/test_bench_ride.gd).
static func summary(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty():
		return {}
	var s := ms.duplicate()
	s.sort()
	var sum := 0.0
	var o33 := 0
	var o100 := 0
	for v in s:
		sum += v
		o33 += 1 if v > 33.3 else 0
		o100 += 1 if v > 100.0 else 0
	var k := maxi(1, int(ceil(s.size() * 0.01)))
	var slow := 0.0
	for i in k:
		slow += s[s.size() - 1 - i]
	return {"frames": s.size(), "avg_fps": snappedf(1000.0 * s.size() / sum, 0.1), "low1_fps": snappedf(1000.0 * k / slow, 0.1), "p50_ms": snappedf(s[s.size() / 2], 0.01),
		"p99_ms": snappedf(s[mini(s.size() - 1, int(s.size() * 0.99))], 0.01), "worst_ms": snappedf(s[s.size() - 1], 0.1), "over_33": o33, "over_100": o100}


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _until(ok: Callable, s: float) -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(ok.call()):
			return true
		await get_tree().process_frame
	return false


func run() -> void:
	_t0 = Time.get_ticks_usec()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	await _until(func() -> bool: return _menu() != null, 60.0)
	_free_run()
	await _seconds(4.0)
	await _leg("title", 4.0, Callable(), null)
	_menu().call(&"launch_new_world")
	await _until(func() -> bool: return _valley() != null, 180.0)
	await _seconds(10.0)
	var lv := _valley()
	if lv == null:
		_end("the valley did not load")      # l10n: ok (a tool's report)
		return
	var world: ValleyWorld = lv.get("world")
	var rider := lv.get("player_actor") as RigActor
	var pc := lv.get("player_ctrl") as PlayerController
	pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		orient.choose("skip")
		orient.choose("hide")
	_Quality.overrides = {}
	_Quality.apply_preset(preset, lv, get_viewport())
	get_viewport().scaling_3d_scale = 1.0
	_free_run()
	lv.call("set_live_weather", "clear")
	_hour(lv, world, rider, 12)
	await _seconds(3.0)
	await _leg("stand", 8.0, Callable(), world)
	var way := _road_in(world)
	if way.size() >= 2:
		_put(world, rider, pc, way[0], (way[1] - way[0]).normalized())
		await _until(func() -> bool: return world.region.collision_live(way[0].x, way[0].y), 60.0)
		await _seconds(4.0)
		var rec := _nearest(world, way[way.size() - 1])
		var c: Vector2 = rec["pos"]
		var edge := _split(way, c, float(rec["radius"]) + 10.0)
		await _along("ride", world, rider, pc, edge[0], GALLOP)
		await _along("town", world, rider, pc, edge[1], 5.0)
		_hour(lv, world, rider, 23)
		await _seconds(2.0)
		way.reverse()
		await _along("night", world, rider, pc, way, GALLOP)
	_hour(lv, world, rider, 12)
	if world.dungeon_bestiary != null:
		lv.call("action_toggle_dungeon")
		var at := _thick(world.dungeon_bestiary)
		await _seconds(2.0)
		if at.is_finite():
			world.teleport_player(rider, at + Vector3(1.0, 0.3, 0.0))
			world.dungeon_bestiary.wake_dormant(0.1)
		await _seconds(1.0)
		await _leg("fight", 12.0, Callable(), world)
	_end("")


func _free_run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0


func _menu() -> Node:
	return launcher.find_child("MainMenu", true, false) if launcher != null else null


func _valley() -> Node:
	for n: Node in launcher.find_children("*", "", true, false):
		if n.has_method(&"action_toggle_dungeon") and n.get("world") != null and n.get("player_actor") != null:
			return n
	return null


func _hour(lv: Node, world: ValleyWorld, rider: RigActor, h: int) -> void:
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = h
	snap["minute"] = 0
	lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": rider.global_position, "volume_radius": 18.0, "volume_height": 13.0,
		"apply_shader_globals": true, "precip_density_scale": 1.0})


func _put(world: ValleyWorld, rider: RigActor, pc: PlayerController, p: Vector2, d: Vector2) -> void:
	world.teleport_player(rider, Vector3(p.x, world.ground_y_at(p.x, p.y) + 0.1, p.y))
	rider.set("face_yaw", atan2(d.x, d.y))
	pc.set("cam_yaw", atan2(-d.x, -d.y))


static func _nearest(world: ValleyWorld, p: Vector2) -> Dictionary:
	var best := {}
	for r: Dictionary in world.region.design.settlement_recs:
		if best.is_empty() or (r["pos"] as Vector2).distance_to(p) < (best["pos"] as Vector2).distance_to(p):
			best = r
	return best


## The first road of the plan that runs into an outlying settlement, from its far end to the centre and out past it.
static func _road_in(world: ValleyWorld) -> PackedVector2Array:
	if world.region == null or world.region.design == null or world.region.design.settlement_recs.is_empty():
		return PackedVector2Array()
	var recs: Array = world.region.design.settlement_recs.duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
	for rec: Dictionary in recs:
		for h: Dictionary in world.region.design.plan.get("hamlets", []):
			if String(h.get("id", "")) != String(rec["hamlet_id"]):
				continue
			for arm: Dictionary in SettlementPlanner.road_arms(world.region.design, h):
				var pts: PackedVector2Array = (arm["points"] as PackedVector2Array).duplicate()
				if SettlementPlanner.poly_len(pts) >= 200.0:
					pts.reverse()
					return pts
	return PackedVector2Array()


## `way` cut where it first comes within `m` of `c`: [the road there, the rest].
static func _split(way: PackedVector2Array, c: Vector2, m: float) -> Array:
	for i in range(1, way.size()):
		if way[i].distance_to(c) <= m:
			return [way.slice(0, i + 1), way.slice(i)] if way.size() - i >= 2 else [way.slice(0, i), way.slice(i - 1)]
	return [way, way.slice(way.size() - 2)]


## Where the barrow's occupants stand thickest.
static func _thick(b: DungeonBestiary) -> Vector3:
	var best := Vector3.INF
	var most := -1
	for r: Dictionary in b.occupants:
		var here := b.cell_to_world(r["cell"])
		var n := 0
		for o: Dictionary in b.occupants:
			if b.cell_to_world(o["cell"]).distance_to(here) < 8.0:
				n += 1
		if n > most:
			most = n
			best = here
	return best


func _along(leg: String, world: ValleyWorld, rider: RigActor, pc: PlayerController, way: PackedVector2Array, speed: float) -> void:
	var L := SettlementPlanner.poly_len(way)
	if L < 5.0:
		return
	await _leg(leg, L / speed, func(t: float) -> void:
		var s := SettlementPlanner.poly_at(way, minf(t * speed, L - 0.1))
		_put(world, rider, pc, s[0], s[1]), world)


func _leg(leg: String, seconds: float, move: Callable, world: ValleyWorld) -> void:
	var vr := get_viewport().get_viewport_rid()
	var ms := PackedFloat32Array()
	var gpu := PackedFloat32Array()
	var calls := PackedInt32Array()
	var t := 0.0
	var vmem := 0
	var prev := Time.get_ticks_usec()
	var comp := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	while t < seconds:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - prev) / 1000.0
		prev = now
		t += minf(dt, 200.0) / 1000.0
		ms.append(dt)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
		calls.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		vmem = maxi(vmem, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576))
		var c2 := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
		if dt > HITCH_MS and ms.size() > 2:
			var cam := get_viewport().get_camera_3d()
			_hitches.append({"leg": leg, "t": snappedf(t, 0.01), "ms": snappedf(dt, 0.1), "gpu_ms": snappedf(gpu[gpu.size() - 1], 0.1),
				"scripts_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), "physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
				"draw_cpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), 0.1), "pipelines": c2 - comp,
				"pager": str(world.region.get("_frame_top")) if world != null and world.region != null else "", "at": str(cam.global_position.round()) if cam != null else ""})
		comp = c2
		if move.is_valid():
			move.call(t)
	var row := summary(ms)
	gpu.sort()
	calls.sort()
	row.merge({"leg": leg, "gpu_p50_ms": snappedf(gpu[gpu.size() / 2], 0.01), "gpu_p99_ms": snappedf(gpu[int(gpu.size() * 0.99)], 0.01), "calls_p50": calls[calls.size() / 2], "calls_max": calls[calls.size() - 1], "video_mb": vmem})
	_legs.append(row)
	print("%s %-6s avg %.1f fps, 1%% low %.1f, worst %.1f ms, over 33 ms %d, over 100 ms %d, draw calls %d (most %d), GPU %.1f ms (99th %.1f), video memory %d MB" % [TAG, leg,
		row["avg_fps"], row["low1_fps"], row["worst_ms"], row["over_33"], row["over_100"], row["calls_p50"], row["calls_max"], row["gpu_p50_ms"], row["gpu_p99_ms"], vmem])


func _end(problem: String) -> void:
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"game": String(ProjectSettings.get_setting("application/config/version", "")), "exported": OS.has_feature("template"), "debug": OS.is_debug_build(),
			"gpu": RenderingServer.get_video_adapter_name(), "threads": OS.get_processor_count(), "preset": preset, "size": [size.x, size.y], "problem": problem, "legs": _legs, "hitches": _hitches}, "\t"))
	print("%s done: %d legs, %d hitches over %.0f ms%s" % [TAG, _legs.size(), _hitches.size(), HITCH_MS, "" if problem == "" else "; " + problem])
	get_tree().quit(0 if problem == "" else 1)
