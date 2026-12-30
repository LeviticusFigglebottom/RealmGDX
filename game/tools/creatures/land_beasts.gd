extends SceneTree
## Lane creatures: the beasts that one land has of its own (tools/creatures/monsters_lands.py), in the real Living Valley (seed 1) and its light:
## three of the harpy flock on a ledge against the sky, the dust devil on open ground, and each beside the body it must not be taken for.
##   godot --path game --script res://tools/creatures/land_beasts.gd -- out=<dir> [baked=0] [only=ledge,devil,beside,far]

var _a := {"out": "user://land", "baked": "0", "only": "ledge,devil,near,beside,far,garden,coyote,dead,grave,satyr,smoke"}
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
	for n: Node in root.find_children("*", "CanvasLayer", true, false):      # (a card laid over the world since)
		(n as CanvasLayer).visible = false
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(String(_a.out).path_join(name + ".png"))
	print("LAND %s: eye %s, at %s" % [name, eye, at])


## Whether nothing solid stands between `a` and `b`, nor beside that line.
func _clear_way(a: Vector3, b: Vector3) -> bool:
	var sp := lv.get_world_3d().direct_space_state
	var side := (b - a).cross(Vector3.UP).normalized()
	for o: float in [-1.6, -0.8, 0.0, 0.8, 1.6]:
		for up: float in [0.5, 1.6, 3.0]:
			if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(a + side * o + Vector3.UP * up, b + side * o + Vector3.UP * up)).is_empty():
				return false
	return true


func _y(x: float, z: float) -> float:
	return lv.world.ground_y_at(x, z)


## The floor there: the topmost solid thing under a beast's feet, not the ground's plan (a bank has a lip of stones on it).
func _floor(x: float, z: float) -> Vector3:
	var y := _y(x, z)
	var hit := lv.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 5.0, z), Vector3(x, y - 3.0, z)))
	return hit.position if not hit.is_empty() else Vector3(x, y, z)


## The best edges of the valley to stand on against the sky, best first, 14 m apart: [mark, the place, the way down from it]. Level behind,
## steep before, nothing higher near.
func _ledges() -> Array:
	var all := []
	for i in range(-160, 161, 4):
		for j in range(-160, 161, 4):
			var y := _y(i, j)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				var drop := y - _y(i + d.x * 6.0, j + d.y * 6.0)
				var back := absf(y - _y(i - d.x * 3.0, j - d.y * 3.0))
				var side := absf(y - _y(i + d.y * 2.5, j - d.x * 2.5)) + absf(y - _y(i - d.y * 2.5, j + d.x * 2.5))
				var over := maxf(0.0, _y(i - d.x * 24.0, j - d.y * 24.0) - y)
				all.append([minf(drop, 7.0) - back * 1.5 - side * 1.2 - over, Vector3(i, y, j), d])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := []
	for c: Array in all:
		if out.size() >= 8 or c[0] < 1.5:
			break
		if out.all(func(o: Array) -> bool: return (o[1] as Vector3).distance_to(c[1]) > 14.0):
			out.append(c)
	return out


## Where a man stands dry below `feet` and sees each of them from the foot up: his eye, or INF.
func _eye_below(feet: Array, g: Vector3, d: Vector3, r: Vector3) -> Vector3:
	var sp := lv.get_world_3d().direct_space_state
	for far: float in [7.0, 8.5, 10.0, 12.0, 14.0, 17.0]:
		for o: float in [1.0, -1.0, 3.0, -3.0, 5.0, -5.0]:
			var e := _floor(g.x + d.x * far + r.x * o, g.z + d.z * far + r.z * o)
			if lv.world.query_water_y(e) > e.y or e.y > g.y - 0.8:
				continue
			e.y += 1.65
			if feet.all(func(f: Vector3) -> bool: return [0.35, 1.0, 1.7].all(func(h: float) -> bool: return sp.intersect_ray(PhysicsRayQueryParameters3D.create(e, f + Vector3.UP * h)).is_empty())):
				return e
	return Vector3.INF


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
	if only.has("ledge"):
		for L: Array in _ledges():
			var g: Vector3 = L[1]
			var d := Vector3(L[2].x, 0.0, L[2].y)
			var r := Vector3(d.z, 0.0, -d.x)
			lv.world.teleport_player(lv.player_actor, g - d * 16.0)
			await _frames(420)
			var feet := []
			for o: Vector3 in [r * 2.4, d * 0.2, -r * 2.7 - d * 0.4]:
				feet.append(_floor(g.x + o.x, g.z + o.z))
			var eye_low := _eye_below(feet, g, d, r)
			print("LAND ledge %s marked %.1f: eye %s" % [g, L[0], eye_low])
			if not eye_low.is_finite():
				continue
			await _frames(300)
			var yaw := atan2(d.x, d.z)
			_put("harpy_flock", 0, "stand", 0.1, feet[0], yaw + 0.7)
			_put("harpy_flock", 1, "walk", 0.1, feet[1], yaw - 0.8)
			_put("harpy_flock", 2, "notice", 0.52, feet[2], yaw - 0.15)
			var mid: Vector3 = (feet[0] + feet[1] + feet[2]) / 3.0 + Vector3.UP
			await _shoot("ledge", eye_low, mid, 50.0)
			await _shoot("ledge_near", mid + (eye_low - mid).normalized() * 5.0, mid, 54.0)
			_clear()
			break
	# open ground: the flattest place in the middle of the valley
	var flat := Vector3.ZERO
	var least := INF
	for i in range(-110, 111, 5):
		for j in range(-110, 111, 5):
			var y := _y(i, j)
			if Vector2(i, j).length() < 45.0 or not _clear_way(Vector3(i, y, j + 13.0), Vector3(i, y, j)) or not _clear_way(Vector3(i + 5.0, y, j), Vector3(i - 5.0, y, j)):
				continue                      # clear of the town, its wells and posts
			var w := 0.0
			for k in 8:
				var q := Vector2.from_angle(TAU * k / 8.0)
				w += absf(_y(i + q.x * 6.0, j + q.y * 6.0) - y) + absf(_y(i + q.x * 12.0, j + q.y * 12.0) - y)
			if w < least:
				least = w
				flat = Vector3(i, y, j)
	lv.world.teleport_player(lv.player_actor, flat + Vector3(0, 0, 18))
	await _frames(600)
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
	if only.has("coyote"):
		lv.ai_director.set_hour(22.0)
		lv.atmosphere_rig.set_hour(22.0, true)
		_put("bone_coyote", 0, "threat", 0.5, on.call(Vector3.ZERO), 0.1)
		await _shoot("coyote_far", on.call(Vector3(0.6, 0, 13.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.2, 50.0)
		await _shoot("coyote_near", on.call(Vector3(0.6, 0, 4.2)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 50.0)
		_clear()
	if only.has("dead"):
		for m: Array in [["walk", 0.2, 5.0], ["knock", 0.3, 4.2], ["threat", 0.4, 4.2]]:
			_put("vrykolakas", 0, m[0], m[1], on.call(Vector3.ZERO), 0.5)
			await _shoot("dead_" + String(m[0]), on.call(Vector3(0.8, 0, m[2])) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 50.0)
			_clear()
	if only.has("grave"):
		var gr := GraveDress.make(lv.world, flat, 0.5, 7)
		lv.add_child(gr)
		for h: Array in [[23.0, "night"], [9.5, "day"]]:
			lv.ai_director.set_hour(h[0])
			lv.atmosphere_rig.set_hour(h[0], true)
			if h[1] == "day":
				_put("vrykolakas", 0, "rest", 0.3, on.call(Vector3.ZERO), 0.5)
			await _shoot("grave_" + String(h[1]), on.call(Vector3(1.2, 0, 4.4)) + Vector3.UP * 1.65, flat + Vector3.UP * 0.3, 50.0)
			await _shoot("grave_%s_far" % h[1], on.call(Vector3(-5.0, 0, 10.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 0.6, 50.0)
		_clear()
		gr.queue_free()
	if only.has("satyr") or only.has("smoke"):
		lv.ai_director.set_hour(17.5)
		lv.atmosphere_rig.set_hour(17.5, true)
	if only.has("satyr"):
		for i in 3:
			_put("satyr_band", i, ["stand", "walk", "notice"][i], 0.3, on.call(Vector3(-2.2 + 2.2 * i, 0, -0.4 * (i % 2))), 0.2 - 0.2 * i)
		await _shoot("satyrs", on.call(Vector3(0.3, 0, 6.5)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 50.0)
		_clear()
	if only.has("smoke"):
		for i in 3:
			_put("charcoal_outlaws", i, "stand", 0.3, on.call(Vector3(-2.4 + 2.4 * i, 0, -2.0 - 0.6 * (i % 2))), 0.2 - 0.2 * i)
		await _shoot("outlaws", on.call(Vector3(0.3, 0, 7.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 54.0)
		var sm := WildSmoke.make(4.2, 20.0)
		lv.add_child(sm)
		sm.global_position = flat
		await _frames(12)
		await _shoot("smoke_first", on.call(Vector3(0.3, 0, 7.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 54.0)
		await _frames(240)
		await _shoot("smoke", on.call(Vector3(0.3, 0, 7.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.1, 54.0)
		await _shoot("smoke_far", on.call(Vector3(0.3, 0, 15.0)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.6, 54.0)
		await _shoot("smoke_side", on.call(Vector3(15.0, 0, 0.3)) + Vector3.UP * 1.65, flat + Vector3.UP * 1.6, 54.0)
		sm.queue_free()
		_clear()
	print("LAND done")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)
