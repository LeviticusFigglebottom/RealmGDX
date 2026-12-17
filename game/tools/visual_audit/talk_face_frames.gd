extends SceneTree
## talk-face frames owed to the PC (docs/slice/talk-face/README.md): a resident stops, turns to face the player,
## holds while the talk panel is open, and walks on afterwards. Windowed at 1920x1080, the player's own camera.
##   godot --path game --script res://tools/visual_audit/talk_face_frames.gd -- out=<dir> [scene=valley|hamlet|both]
## Valley (seed 42, sky held at 16:30): the first resident walking a long way; the player stands 1.8 m to their right,
## facing them, and presses the interact key.
##   tf_1_valley_before.png    the frame before the key: the resident walking past, side-on to the player
##   tf_2_valley_turning.png   0.25 s after the key: stopped, part-way through the turn (not a snap)
##   tf_3_valley_facing.png    1.5 s after: facing the player (their face toward the camera), panel open
##   tf_4_valley_holding.png   4 s after: the same spot, still facing the player
##   tf_5_valley_resumed.png   1.5 s after the panel shuts: walking on along their way from where they stood
## Hamlet (hamlet_demo, live clock): the same five beats with a walking hamlet resident, tf_6 .. tf_10.
## Also writes talk_face_measures.json: per shot the resident's facing error to the player (degrees), how far they
## are from where they stopped (m) and their speed. Headless it runs the same steps and saves no PNGs (a dry run).

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const HAMLET_SCENE := "res://scenes/hamlet/hamlet_demo.tscn"

var _out := "user://talk_face_frames"
var _scene := "both"
var _shots: Array = []
var _measures: Dictionary = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("scene="):
			_scene = a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _seconds(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame


func _shot(file_name: String, info: Dictionary) -> void:
	_measures[file_name] = info
	print("  %s: %s" % [file_name, JSON.stringify(info)])
	if DisplayServer.get_name() == "headless":
		print("  (headless) would save %s" % file_name)
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := _out.path_join(file_name)
	if img != null and img.save_png(path) == OK:
		_shots.append(path)
		print("  saved %s" % path)


func _run() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	if _scene == "valley" or _scene == "both":
		await _run_valley()
	if _scene == "hamlet" or _scene == "both":
		await _run_hamlet()
	var f := FileAccess.open(_out.path_join("talk_face_measures.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_measures, "  "))
		f.close()
	print("TALK_FACE_FRAMES saved=%d measures=%s" % [_shots.size(), _out.path_join("talk_face_measures.json")])
	quit(0)


static func _v_info(a: ValleyResidents.Agent, p: Vector3, stopped_at: Vector3) -> Dictionary:
	return {"resident": a.key, "facing_err_deg": snappedf(rad_to_deg(absf(angle_difference(a.yaw, ResidentTalk.yaw_toward(a.pos, p)))), 0.1),
		"from_stop_m": snappedf(a.pos.distance_to(stopped_at), 0.001) if stopped_at != Vector3.INF else -1.0,
		"speed": snappedf(a.speed_now, 0.01), "phase": String(a.phase)}


func _run_valley() -> void:
	var tmp := OS.get_user_data_dir().path_join("talk_face_frames_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(16.5, true)
	await _frames(30)
	var talk := ValleyTalk.of(lv)
	var res := talk._residents()
	var a: ValleyResidents.Agent = null
	for _i in 600:
		var best_left := 8.0
		for c: ValleyResidents.Agent in res.agents:
			if c.phase != ValleyResidents.PH_WALK:
				continue
			var left := 0.0
			var here := Vector2(c.pos.x, c.pos.z)
			for i in range(c.path_i, c.path.size()):
				left += here.distance_to(c.path[i])
				here = c.path[i]
			if left > best_left:
				best_left = left
				a = c
		if a != null:
			break
		await _frames(1)
	if a == null:
		print("  no resident walking in the valley: valley shots skipped")
		root.remove_child(lv)
		lv.free()
		return
	var f := Vector3(sin(a.yaw), 0.0, cos(a.yaw))
	var at := a.pos + Vector3(f.z, 0.0, -f.x) * 1.8
	var y := float(lv.world.landscape.ground_y_at(at.x, at.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(at.x, y, at.z))
	lv.player_actor.face_yaw = atan2(a.pos.x - at.x, a.pos.z - at.z)
	await _frames(2)
	var p := lv.player_actor.global_position
	await _shot("tf_1_valley_before.png", _v_info(a, p, Vector3.INF))
	if not talk.interact_from_player():
		talk.talk_to(talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age}))
	var stopped_at := a.pos
	await _seconds(0.25)
	await _shot("tf_2_valley_turning.png", _v_info(a, lv.player_actor.global_position, stopped_at))
	await _seconds(1.25)
	await _shot("tf_3_valley_facing.png", _v_info(a, lv.player_actor.global_position, stopped_at))
	await _seconds(2.5)
	await _shot("tf_4_valley_holding.png", _v_info(a, lv.player_actor.global_position, stopped_at))
	talk.close()
	await _seconds(1.5)
	await _shot("tf_5_valley_resumed.png", _v_info(a, lv.player_actor.global_position, stopped_at))
	root.remove_child(lv)
	lv.free()
	await _frames(4)


static func _h_info(n: HamletNpcActor, p: Vector3, stopped_at: Vector3) -> Dictionary:
	return {"resident": String(n.name), "facing_err_deg": snappedf(rad_to_deg(absf(angle_difference(n.rotation.y, ResidentTalk.yaw_toward(n.global_position, p)))), 0.1),
		"from_stop_m": snappedf(n.global_position.distance_to(stopped_at), 0.001) if stopped_at != Vector3.INF else -1.0,
		"speed": snappedf(Vector2(n.velocity.x, n.velocity.z).length(), 0.01), "held": not n.external_hold.is_empty(),
		"hold_lag_day": snappedf(n.hold_lag, 0.00001)}


func _run_hamlet() -> void:
	var hd: Node = (load(HAMLET_SCENE) as PackedScene).instantiate()
	root.add_child(hd)
	await _frames(240)
	var talk := HamletTalk.of(hd)
	var pa: RigActor = hd.get(&"player_actor")
	var n: HamletNpcActor = null
	for _i in 600:
		for v: Variant in hd.get(&"npc_actors"):
			var c := v as HamletNpcActor
			if c == null or not c.is_visible_in_tree() or c.sitting != &"" or Vector2(c.velocity.x, c.velocity.z).length() < 0.5:
				continue
			var f := Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
			var at := c.global_position + Vector3(f.z, 0.0, -f.x) * 1.8
			if String(talk.nearest(at, c.global_position - at).get("key", "")) == String(c.name):
				n = c
				break
		if n != null:
			break
		await _frames(1)
	if n == null:
		print("  no resident walking in the hamlet: hamlet shots skipped")
		root.remove_child(hd)
		hd.free()
		return
	var f2 := Vector3(sin(n.rotation.y), 0.0, cos(n.rotation.y))
	var at2 := n.global_position + Vector3(f2.z, 0.0, -f2.x) * 1.8
	pa.global_position = at2 + Vector3(0.0, 0.05, 0.0)
	pa.velocity = Vector3.ZERO
	pa.face_yaw = atan2(n.global_position.x - at2.x, n.global_position.z - at2.z)
	await _shot("tf_6_hamlet_before.png", _h_info(n, pa.global_position, Vector3.INF))
	talk.interact_from_player()
	var stopped_at := n.global_position
	await _seconds(0.25)
	await _shot("tf_7_hamlet_turning.png", _h_info(n, pa.global_position, stopped_at))
	await _seconds(1.25)
	await _shot("tf_8_hamlet_facing.png", _h_info(n, pa.global_position, stopped_at))
	await _seconds(2.5)
	await _shot("tf_9_hamlet_holding.png", _h_info(n, pa.global_position, stopped_at))
	talk.close()
	await _seconds(1.5)
	await _shot("tf_10_hamlet_resumed.png", _h_info(n, pa.global_position, stopped_at))
	root.remove_child(hd)
	hd.free()
	await _frames(4)
