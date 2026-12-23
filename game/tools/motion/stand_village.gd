extends SceneTree
## Lane prod-motion: how he stands where he arrives, in the village by day, from the game's own camera and from before him: his
## arms drawn and nobody near, then put away, then walking, with his guard up, and the same through his own eyes.
##   Godot --path game --fixed-fps 60 --script res://tools/motion/stand_village.gd -- out=<dir> [hour=13] --saves-root=<dir> --prefs-dir=<dir>

var _out := ""
var _hour := 13
var _lv: Variant
var _a: RigActor
var _pc: PlayerController
var _front: Camera3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("hour="):
			_hour = int(a.substr(5))
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1600, 900)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	root.add_child(_lv)
	for i in 60:
		await physics_frame
	var o := ValleyOrientation.of(_lv)
	if o != null:
		if ValleyOrientation.is_asking(_lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	for i in 1200:
		if not _lv.world.is_held(_a):
			break
		await process_frame
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem or hud is CanvasLayer:
		hud.visible = false
	if _lv.caption_strip != null:
		_lv.caption_strip.set_suppressed(true)
	_day()
	await _wait(4.0)
	_front = Camera3D.new()
	_front.fov = 36.0
	root.add_child(_front)
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	await _wait(1.5)
	await _wait(12.0)
	await _shots("away")
	Input.action_press(&"move_forward")
	await _wait(1.6)
	await _shots("walk")
	Input.action_release(&"move_forward")
	await _wait(1.0)
	Input.action_press(&"block")
	await _wait(0.6)
	await _shots("guard")
	Input.action_release(&"block")
	for i in 1200:                       # the fight is over, and he has not put them away yet
		if not _a.anim.ready:
			break
		await process_frame
	await _wait(0.9)
	await _shots("drawn")
	Input.action_press(&"block")
	await _wait(0.4)
	Input.action_release(&"block")
	_pc.set_view(&"fp")
	for i in 1200:
		if not _a.anim.ready:
			break
		await process_frame
	await _wait(0.9)
	await _shot("fp_drawn")
	await _wait(12.0)
	await _shot("fp_away")
	Input.action_press(&"block")
	await _wait(0.3)
	await _shot("fp_guard")
	Input.action_release(&"block")
	print("stowed at the end: ", _a.rig.stowed)
	quit()


func _day() -> void:
	var snap: Dictionary = (_lv.session.sync_weather_to_world(String(_lv.world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = _hour
	snap["minute"] = 0
	_lv.atmosphere_rig.apply_snapshot(snap, {"target_center": _a.global_position, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 0.0})


func _wait(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame


## The game's own camera, then from before him on either side.
func _shots(name: String) -> void:
	_day()
	await _shot(name + "_game")
	for side: float in [0.6, -0.9]:
		var p := _a.global_position
		var to := Vector3(sin(_a.face_yaw + side), 0.0, cos(_a.face_yaw + side))
		_front.look_at_from_position(p + to * 3.4 + Vector3.UP * 1.3, p + Vector3.UP * 0.9)
		_front.make_current()
		await process_frame
		await _shot("%s_%s" % [name, "left" if side > 0.0 else "right"])
	_pc.cam.make_current()
	await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.92)
	print("%s: stowed %s, ready %s, at %s" % [name, _a.rig.stowed, _a.anim.ready, _a.global_position.snappedf(0.1)])
