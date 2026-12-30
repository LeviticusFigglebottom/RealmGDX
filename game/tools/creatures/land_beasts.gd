extends SceneTree
## Lane creatures: the beasts that one land has of its own (tools/creatures/monsters_lands.py), in the real Living Valley (seed 1) and its light:
## three of the harpy flock on a ledge against the sky, the dust devil on open ground, and each beside the body it must not be taken for.
##   godot --path game --script res://tools/creatures/land_beasts.gd -- out=<dir> [baked=0] [only=ledge,devil,beside,far]

var _a := {"out": "user://land", "baked": "0", "only": "ledge,devil,beside,far,garden"}
var lv: LivingValley = null
var cam: Camera3D = null
var crowds: Array[CreatureCrowd] = []


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		_a[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## One body `id` in the coat `coat`, at `phase` of `clip`, its feet on `at`, looking `yaw`.
func _put(id: String, coat: int, clip: String, phase: float, at: Vector3, yaw: float) -> void:
	var c := CreatureCrowd.make(id, id, [], 1, true)
	lv.add_child(c)
	var p := CreatureCrowd.Play.new()
	c.advance(p, clip, 0.0, 0.0, 0.0)
	p.phase = phase
	c.begin()
	c.add(Transform3D(Basis(Vector3.UP, yaw), at), p, coat)
	c.finish()
	crowds.append(c)


func _clear() -> void:
	for c in crowds:
		c.queue_free()
	crowds.clear()


func _shoot(name: String, eye: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.global_position = eye
	cam.look_at(at)
	await _frames(14)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(String(_a.out).path_join(name + ".png"))
	print("LAND %s: eye %s, at %s" % [name, eye, at])


func _y(x: float, z: float) -> float:
	return lv.world.ground_y_at(x, z)


## The best edge of the valley to stand on against the sky: [the place, the way down from it]. Level behind, steep before, nothing higher near.
func _ledge() -> Array:
	var best := -INF
	var out := []
	for i in range(-100, 101, 4):
		for j in range(-100, 101, 4):
			var y := _y(i, j)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				var drop := y - _y(i + d.x * 6.0, j + d.y * 6.0)
				var back := absf(y - _y(i - d.x * 3.0, j - d.y * 3.0))
				var side := absf(y - _y(i + d.y * 2.5, j - d.x * 2.5)) + absf(y - _y(i - d.y * 2.5, j + d.x * 2.5))
				var over := maxf(0.0, _y(i - d.x * 24.0, j - d.y * 24.0) - y)
				var mark := minf(drop, 7.0) - back * 1.5 - side * 1.2 - over
				if mark > best:
					best = mark
					out = [Vector3(i, y, j), d]
	print("LAND the ledge: %s, marked %.1f" % [out, best])
	return out


func _run() -> void:
	CreatureLibrary.use_baked = _a.baked == "1"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.size = Vector2i(1600, 900)
	var tmp := OS.get_user_data_dir().path_join("land_beasts_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	DirAccess.make_dir_recursive_absolute(String(_a.out))
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	lv.ai_director.set_hour(16.5)
	lv.atmosphere_rig.set_hour(16.5, true)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.far = 900.0
	lv.add_child(cam)
	cam.make_current()
	var only := String(_a.only).split(",")
	var L := _ledge()
	var g: Vector3 = L[0]
	var d := Vector3(L[1].x, 0.0, L[1].y)
	var r := Vector3(d.z, 0.0, -d.x)
	if only.has("ledge"):
		lv.world.teleport_player(lv.player_actor, g - d * 16.0)
		await _frames(120)
		var yaw := atan2(d.x, d.z)
		var stand := func(o: Vector3) -> Vector3: return Vector3((g + o).x, _y((g + o).x, (g + o).z), (g + o).z)
		_put("harpy_flock", 0, "stand", 0.1, stand.call(r * 2.4), yaw + 0.7)
		_put("harpy_flock", 1, "walk", 0.1, stand.call(d * 0.2), yaw - 0.8)
		_put("harpy_flock", 2, "notice", 0.52, stand.call(-r * 2.7 - d * 0.4), yaw - 0.15)
		var low := g + d * 8.0 + r * 1.5
		low.y = _y(low.x, low.z) + 1.65
		await _shoot("ledge", low, g + Vector3.UP * 1.2, 50.0)
		await _shoot("ledge_near", g + d * 3.6 + r * 1.0 + Vector3.UP * 0.7, g + r * 1.2 + Vector3.UP * 1.1, 52.0)
		_clear()
	# open ground: the flattest place in the middle of the valley
	var flat := Vector3.ZERO
	var least := INF
	for i in range(-60, 61, 5):
		for j in range(-60, 61, 5):
			var y := _y(i, j)
			var w := 0.0
			for k in 8:
				var q := Vector2.from_angle(TAU * k / 8.0)
				w += absf(_y(i + q.x * 6.0, j + q.y * 6.0) - y) + absf(_y(i + q.x * 12.0, j + q.y * 12.0) - y)
			if w < least:
				least = w
				flat = Vector3(i, y, j)
	lv.world.teleport_player(lv.player_actor, flat + Vector3(0, 0, 18))
	await _frames(120)
	var on := func(o: Vector3) -> Vector3: return Vector3((flat + o).x, _y((flat + o).x, (flat + o).z), (flat + o).z)
	var eye: Vector3 = on.call(Vector3(1.5, 0, 8.0)) + Vector3.UP * 1.65
	if only.has("devil"):
		for m: Array in [["stand", 0.1], ["walk", 0.4], ["rear", 1.0], ["strike", 0.55], ["rear2", 1.0], ["strike2", 0.4]]:
			_put("dust_devil", 0, m[0], m[1], on.call(Vector3.ZERO), 0.2)
			await _shoot("devil_" + String(m[0]), eye, flat + Vector3.UP * 1.7, 46.0)
			_clear()
		_put("dust_devil", 0, "stand", 0.1, on.call(Vector3.ZERO), 0.2)
		await _shoot("devil_close", on.call(Vector3(0.4, 0, 3.4)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.9, 60.0)
		_clear()
	if only.has("beside") or only.has("far"):
		_put("harpy_flock", 0, "stand", 0.1, on.call(Vector3(-3.6, 0, 0)), 0.5)
		_put("harpy", 0, "stand", 0.1, on.call(Vector3(-1.4, 0, 0)), 0.3)
		_put("dust_devil", 0, "stand", 0.1, on.call(Vector3(1.6, 0, 0)), 0.0)
		_put("wind_elemental", 0, "stand", 0.1, on.call(Vector3(4.6, 0, 0)), 0.0)
		if only.has("beside"):
			await _shoot("beside", on.call(Vector3(0.4, 0, 9.0)) + Vector3.UP * 1.65, flat + Vector3(0.4, 1.5, 0), 56.0)
		if only.has("far"):
			await _shoot("far", on.call(Vector3(0.4, 0, 24.0)) + Vector3.UP * 1.65, flat + Vector3(0.4, 1.5, 0), 56.0)
		_clear()
	if only.has("garden"):
		_put("giant_scorpion", 0, "rest", 0.1, on.call(Vector3.ZERO), 0.6)
		await _shoot("garden_day", on.call(Vector3(1.0, 0, 6.5)) + Vector3.UP * 1.65, flat + Vector3.UP * 0.7, 50.0)
		_clear()
		lv.ai_director.set_hour(19.6)
		lv.atmosphere_rig.set_hour(19.6, true)
		for m: Array in [["notice", 0.34], ["threat", 0.1], ["rear", 1.0], ["strike", 0.55], ["rear2", 1.0]]:
			_put("giant_scorpion", 0, m[0], m[1], on.call(Vector3.ZERO), 0.45)
			await _shoot("garden_" + String(m[0]), on.call(Vector3(1.0, 0, 5.6)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.0, 56.0)
			_clear()
		lv.ai_director.set_hour(23.0)
		lv.atmosphere_rig.set_hour(23.0, true)
		_put("giant_scorpion", 1, "walk", 0.2, on.call(Vector3.ZERO), 2.4)
		await _shoot("garden_night", on.call(Vector3(1.0, 0, 5.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 0.8, 56.0)
		_clear()
	print("LAND done")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)
