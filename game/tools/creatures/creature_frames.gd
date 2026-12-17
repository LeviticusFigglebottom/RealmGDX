extends SceneTree
## Lane creatures: frames of the animals as the game shows them, from the real Living Valley (seed 1). Run it with
## --fixed-fps 30, so that a strip's frames are a thirtieth of a second apart however long each takes to draw.
##   godot --path game --fixed-fps 30 --script res://tools/creatures/creature_frames.gd -- out=<dir> only=turn,gaits,herd,wolf,yard,road

const KEYS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch"]
const SIZE := Vector2i(960, 540)

var _out := ""
var _only: PackedStringArray = []
var lv: LivingValley = null
var cam: Camera3D = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, lv.world.ground_y_at(x, z), z)


func _stand(p: Vector3, yaw := 0.0) -> void:
	lv.world.teleport_player(lv.player_actor, _ground(p.x, p.z) + Vector3(0, 0.05, 0))
	lv.player_actor.face_yaw = yaw


func _look(at: Vector3, yaw: float, dist: float, up: float, fov := 45.0) -> void:
	cam.make_current()
	cam.fov = fov
	var p := at + Vector3(sin(yaw), 0.0, cos(yaw)) * dist
	p.y = maxf(at.y + up, lv.world.ground_y_at(p.x, p.z) + 0.35)
	cam.global_position = p
	cam.look_at(at)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _keys(down: Array) -> void:
	for k in KEYS:
		if InputMap.has_action(k):
			if k in down:
				Input.action_press(k)
			else:
				Input.action_release(k)


func _wants(s: String) -> bool:
	return _only.is_empty() or s in _only


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE
	var tmp := OS.get_user_data_dir().path_join("creature_frames_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	DirAccess.make_dir_recursive_absolute(_out)
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(150)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	lv.ai_director.set_hour(10.5)
	lv.atmosphere_rig.set_hour(10.5, true)
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.far = 600.0
	lv.add_child(cam)
	cam.make_current()
	for part: String in ["turn", "gaits", "herd", "wolf", "yard", "road"]:
		if _wants(part):
			print("-- %s" % part)
			await call(StringName("_" + part))
			_keys([])
	print("CREATURE_FRAMES done")
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)


func _bramble() -> HorseBody:
	var vm := ValleyMounts.of(lv)
	if not vm.owns_horse(lv.local_slot):
		vm.grant_horse(lv.local_slot, "bramble", "earned")
		vm.saddle_horse(lv.local_slot, "bramble")
	return vm.body(lv.local_slot)


func _mount(hb: HorseBody) -> bool:
	_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(4)
	var r: Dictionary = ValleyMounts.of(lv).mount(lv.local_slot, "bramble")
	print("mount %s" % str(r))
	return bool(r.get("ok", false))


## Bramble with her rider in the square, from eight sides.
func _turn() -> void:
	var hb := _bramble()
	hb.place(_ground(0.0, 14.0), 0.6)
	await _mount(hb)
	await _frames(50)
	var at := hb.global_position + Vector3(0, 1.25, 0)
	for i in 8:
		_look(at, hb.heading + TAU * float(i) / 8.0, 5.0, 0.55, 45.0)
		await _frames(3)
		await _shot("turn_%d" % i)
	_look(at + Vector3(0, 0.35, 0) + hb.forward() * 0.5, hb.heading + 0.75, 2.9, 0.35, 45.0)
	await _frames(3)
	await _shot("turn_close")
	_look(at + Vector3(0, -0.1, 0), hb.heading + PI * 0.5, 2.0, 0.1, 45.0)
	await _frames(3)
	await _shot("turn_tack")


## Every gait, ridden with the real keys along the south road, from a camera that keeps beside her.
func _gaits() -> void:
	var vm := ValleyMounts.of(lv)
	var hb := _bramble()
	for g: Array in [["walk", [&"move_forward", &"crouch"], 1.6], ["trot", [&"move_forward"], 4.2], ["canter", [&"move_forward", &"sprint"], 6.6], ["gallop", [&"move_forward", &"sprint"], 10.0], ["rein_back", [&"move_back"], -1.0], ["turn", [&"move_right"], 0.0]]:
		if vm.is_mounted(lv.local_slot):
			vm.dismount(lv.local_slot, true)
		hb.stamina = 100.0
		hb.place(_ground(4.0, 24.0), 0.0)
		await _mount(hb)
		_keys(g[1])
		var want := float(g[2])
		for i in 200:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			await process_frame
			if (want > 0.0 and String(hb.gait) == String(g[0]) and i > 20) or (want <= 0.0 and i > 24):
				break
		await _frames(6)
		print("%s: gait %s speed %.2f at %s" % [g[0], hb.gait, hb.speed, hb.global_position])
		for i in 8:
			lv.player_ctrl.cam_yaw = hb.heading + PI
			_look(hb.global_position + Vector3(0, 1.2, 0), hb.heading + PI * 0.5 - 0.25, 5.4, 0.3, 45.0)
			await process_frame
			await _shot("gait_%s_%d" % [g[0], i])
			for _k in (2 if String(g[0]) in ["walk", "rein_back", "turn"] else 1):
				lv.player_ctrl.cam_yaw = hb.heading + PI
				await process_frame
	_keys([])
	vm.dismount(lv.local_slot, true)
	await _frames(20)
	# At her ease, and called.
	hb.place(_ground(2.0, 16.0), 0.4)
	_stand(_ground(9.0, 20.0))
	for c: String in ["graze", "rest", "nuzzle", "shake", "neigh"]:
		hb._idle_clip = c
		hb._idle_left = 60.0
		hb.rig.play(c, 0.1, -1.0, true)
		await _frames(14 if c in ["shake", "neigh", "nuzzle"] else 45)
		_look(hb.global_position + Vector3(0, 1.1, 0), hb.heading + 0.9, 4.6, 0.5, 45.0)
		await _shot("ease_" + c)


func _herd() -> void:
	var w := lv.ai_director.wildlife
	var seen := {}
	for a in w.animals:
		if a.species != "deer" or seen.has(a.herd) or seen.size() >= 5:
			continue
		seen[a.herd] = true
		_stand(Vector3(a.home.x + 14.0, 0, a.home.y))
		await _frames(20)
		for k in 3:
			_look(_ground(a.pos.x, a.pos.y) + Vector3(0, 0.7, 0), 1.1 + 2.1 * k, 8.5, 1.3, 45.0)
			await _frames(2)
			await _shot("deer_%d_%d" % [seen.size(), k])
	for sp: String in ["deer", "boar", "fox", "rabbit", "crow", "birds"]:
		var a := w.nearest(sp, Vector3(120, 0, -60))
		if a == null:
			continue
		var r: float = w.flee_radius(sp, "sneak")
		var home := a.home
		_stand(Vector3(home.x + r * 1.7 + 4.0, 0, home.y))
		await _frames(40)
		var c := Vector2.ZERO
		var n := 0
		for o in w.animals:
			if o.herd == a.herd:
				c += o.pos
				n += 1
		c /= maxf(1.0, n)
		var big := sp in ["deer", "boar"]
		_look(_ground(c.x, c.y) + Vector3(0, 0.6 if big else 0.2, 0), 1.2, 10.0 if big else 4.2, 1.6 if big else 0.7, 42.0)
		await _frames(2)
		await _shot("herd_" + sp)
		if sp in ["deer", "rabbit", "crow"]:
			w.notify_arrow_impact(_ground(a.pos.x + 1.5, a.pos.y))
			await _frames(6)
			for i in 6:
				_look(_ground(a.pos.x, a.pos.y) + Vector3(0, a.lift + (0.7 if big else 0.15), 0), a.yaw + PI * 0.5, 5.5 if big else 2.6, 0.5, 42.0)
				await process_frame
				await _shot("bolt_%s_%d" % [sp, i])
				await process_frame


## The pack from the howl to the lunge, the player standing still with his back to nothing.
func _wolf() -> void:
	var c: Variant = lv.ai_director.combat
	var wolves: Array = c._wolves
	var w0: Dictionary = wolves[0]
	var den: Vector3 = w0["home_pos"]
	_stand(den + Vector3(12, 0, 0), -PI * 0.5)
	await _frames(10)
	var seen := {}
	var shots := 0
	for i in 900:
		await process_frame
		var pp := lv.player_actor.global_position
		for w: Dictionary in wolves:
			var st := String(w["state"])
			if st == "howl" and not seen.has("howl") and float(w["state_t"]) > 0.6 and String(w["role"]) == "alpha":
				seen["howl"] = true
				_look((w["pos"] as Vector3) + Vector3(0, 0.6, 0), float(w["yaw"]) + 1.0, 5.0, 0.6, 45.0)
				await process_frame
				await _shot("wolf_howl")
			elif st == "circle" and i > 60 and int(seen.get("circle", 0)) < 3 and (i % 20) == 0:
				seen["circle"] = int(seen.get("circle", 0)) + 1
				_look(pp + Vector3(0, 0.7, 0), 0.8 * float(seen["circle"]), 8.5, 2.6, 50.0)
				await process_frame
				await _shot("wolf_circle_%d" % int(seen["circle"]))
			elif st == "windup" and shots < 2:
				for k in 18:
					var wp: Vector3 = w["pos"]
					var mid := wp.lerp(pp, 0.45)
					_look(mid + Vector3(0, 0.7, 0), float(w["yaw"]) + PI * 0.5, 6.0, 0.5, 45.0)
					await process_frame
					await _shot("wolf_attack%d_%02d_%s" % [shots, k, String(w["state"])])
					await process_frame
				shots += 1
		if shots >= 2:
			break
	print("wolf: seen %s attacks %d" % [str(seen), shots])


func _yard() -> void:
	var y := lv.ai_director.yard
	for want: Array in [["cow", 9.0, 2.0], ["sheep", 6.5, 1.5], ["goat", 4.5, 1.0], ["pig", 5.0, 1.2], ["hen", 3.2, 0.8], ["cockerel", 2.6, 0.5], ["dog", 3.4, 0.7], ["cat", 2.4, 0.5]]:
		for b: YardAnimals.Beast in y.beasts:
			if b.species != String(want[0]):
				continue
			var away := (b.home - Vector2.ZERO).normalized() if b.home.length() > 1.0 else Vector2.RIGHT
			_stand(Vector3(b.home.x - away.x * 6.0, 0, b.home.y - away.y * 6.0))
			await _frames(45)
			_look(_ground(b.pos.x, b.pos.y) + Vector3(0, 0.6 if b.species == "cow" else 0.25, 0), b.yaw + 0.9, float(want[1]), float(want[2]), 45.0)
			await _frames(2)
			await _shot("yard_" + b.species)
			if b.species == "dog":
				_stand(Vector3(b.pos.x + 4.0, 0, b.pos.y + 1.0))
				await _frames(130)
				print("dog: mode %d greetings %d" % [b.mode, y.greetings])
				_look(_ground(b.pos.x, b.pos.y) + Vector3(0, 0.7, 0), b.yaw + 1.4, 4.2, 0.6, 45.0)
				await _shot("yard_dog_greets")
			break
	print("yard %s" % str(y.counts))


func _road() -> void:
	var t := lv.ai_director.traffic
	for g: RoadTraffic.Group in t.groups:
		if g.mules <= 0 or not g.moving:
			continue
		var kind := "wagon" if g.wagon else ("cart" if g.is_cart else "pack")
		if FileAccess.file_exists(_out.path_join("road_%s.png" % kind)):
			continue
		var side := Vector3(cos(g.yaw), 0.0, -sin(g.yaw)) * 12.0
		_stand(g.pos + side)
		await _frames(70)
		_stand(g.pos + side)
		await _frames(20)
		_look(g.pos + Vector3(0, 1.0, 0) - Vector3(sin(g.yaw), 0, cos(g.yaw)) * 1.2, g.yaw + 1.1, 7.0, 1.2, 45.0)
		await _frames(2)
		await _shot("road_" + kind)
