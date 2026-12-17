extends SceneTree
## Lane scenes: cube against dual-paraboloid shadows on every shadowed omni light in a place, the same frames for each.
## Run in a window (never headless):
##   godot --path game --resolution 1920x1080 --script res://tools/visual_audit/lamp_shadow_ab.gd -- out=<dir> place=barrow|flagon|vault
## barrow: the living valley, the player taken into the Hollowbone Barrow (the game's own action_toggle_dungeon).
## flagon: the Sunken Flagon's evening (inn_evening.tscn). vault: the Sunken Vault (dungeon.tscn).
## For each shadowed omni (up to four, nearest first) the camera stands 3 m from it looking at what it lights, and the
## frame is saved twice: as the game made it, and with every omni switched to dual paraboloid. It prints every omni:
## its path, whether it casts shadows, and its mode, so a lamp that the light pool does not own shows up.

var _out := "user://lamp_ab"
var _place := "barrow"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("place="):
			_place = a.substr(6)
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(t * 1000.0):
		await process_frame


func _save(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(_out.path_join(nm + ".png"))
	print("lamp_ab: saved ", nm)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var scene_path: String = {"barrow": "res://scenes/valley/living_valley.tscn", "flagon": "res://scenes/inn/inn_evening.tscn",
		"vault": "res://scenes/dungeon/dungeon.tscn"}.get(_place, "")
	var w: Node = (load(scene_path) as PackedScene).instantiate()
	root.add_child(w)
	await _seconds(6.0)
	var pc: Variant = w.get("player_ctrl") if "player_ctrl" in w else null
	if pc != null:
		pc.set("input_enabled", false)
	if _place == "barrow":
		w.call("set_live_weather", "clear")
		w.call("action_toggle_dungeon")
		await _seconds(4.0)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", w, root)
	await _seconds(1.5)
	var omnis: Array = w.find_children("*", "OmniLight3D", true, false)
	var cam := root.get_viewport().get_camera_3d()
	var here := cam.global_position if cam != null else Vector3.ZERO
	var shadowed: Array = []
	for o: OmniLight3D in omnis:
		print("lamp_ab: OMNI %s shadow=%s mode=%d visible=%s range=%.1f d=%.1f" % [str(w.get_path_to(o)), str(o.shadow_enabled),
			o.omni_shadow_mode, str(o.is_visible_in_tree()), o.omni_range, o.global_position.distance_to(here)])
		if o.shadow_enabled and o.is_visible_in_tree():
			shadowed.append(o)
	shadowed.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.global_position.distance_to(here) < b.global_position.distance_to(here))
	print("lamp_ab: %s: %d omnis, %d casting shadows" % [_place, omnis.size(), shadowed.size()])
	await _save("%s_00_cube_player_view" % _place)
	_mode(omnis, OmniLight3D.SHADOW_DUAL_PARABOLOID)
	await _seconds(0.5)
	await _save("%s_00_dp_player_view" % _place)
	_mode(omnis, OmniLight3D.SHADOW_CUBE)
	if cam != null:
		var own := Camera3D.new()
		own.fov = cam.fov
		own.near = cam.near
		own.far = cam.far
		root.add_child(own)
		var i := 0
		for o: OmniLight3D in shadowed.slice(0, 4):
			i += 1
			# Stand 3 m off the lamp at its height, on the side toward the player, looking past it and down a little.
			var d := here - o.global_position
			d.y = 0.0
			d = d.normalized() if d.length() > 0.1 else Vector3(0, 0, 1)
			own.global_position = o.global_position + d * 3.0 + Vector3(0, 0.3, 0)
			own.look_at(o.global_position - d * 1.5 - Vector3(0, 1.0, 0), Vector3.UP)
			own.make_current()
			_mode(omnis, OmniLight3D.SHADOW_CUBE)
			await _seconds(0.5)
			await _save("%s_%02d_cube" % [_place, i])
			_mode(omnis, OmniLight3D.SHADOW_DUAL_PARABOLOID)
			await _seconds(0.5)
			await _save("%s_%02d_dp" % [_place, i])
		_mode(omnis, OmniLight3D.SHADOW_CUBE)
	if w.has_method(&"prepare_for_teardown"):
		w.call(&"prepare_for_teardown")
	quit()


func _mode(omnis: Array, m: OmniLight3D.ShadowMode) -> void:
	for o: OmniLight3D in omnis:
		if is_instance_valid(o):
			o.omni_shadow_mode = m
