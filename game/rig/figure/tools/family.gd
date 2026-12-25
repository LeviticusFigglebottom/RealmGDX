extends "res://ai/tools/capture_ai.gd"
## The family picture: the hero, Marta and Bramble side by side on the green, in the valley's own light. Windowed.
## Bramble is drawn when the creatures lane's files are there (class CreatureRig).
##   godot --path game --script res://rig/figure/tools/family.gd -- out=<dir> [who=hero_man,marta]
const TurnT := preload("res://rig/figure/tools/turnaround.gd")


func _run() -> void:
	var who: PackedStringArray = ["hero_man", "marta"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("who="):
			who = a.substr(4).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	_res = Vector2i(1600, 900)
	DisplayServer.window_set_size(_res)
	AudioServer.set_bus_mute(0, true)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _place(0.0, 14.0, Vector2(0.0, -6.0))
	await _set_hour(10.0)
	var at := Vector2(-1.0, 4.0)
	var cast := TurnT.cast()
	var made: Array[Node3D] = []
	var lib := "res://creatures/creature_rig.gd"
	if ResourceLoader.exists(lib):
		var b: Node3D = load(lib).new()
		(_lv as Node).add_child(b)
		b.call("setup", "horse", ["riding_tack"])
		b.global_position = _g(at.x, at.y)
		b.rotation.y = 0.9
		for k in 30:
			b.call("advance", 0.033)
		made.append(b)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader")
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/voxel_glow.gdshader")
	var i := 0
	for w: String in who:
		var rig: Node3D = RigWorld.spawn_actor(_lv, _g(at.x - 1.15 - 0.95 * i, at.y + 1.1 + 0.15 * i, 0.05), 0.25 + 0.12 * i, mat, glow, cast[w][0], cast[w][1])
		made.append(rig)
		i += 1
	for shot: Array in [["family", Vector3(-0.9, 1.5, 5.2), Vector3(-0.75, 1.0, 0.3), 45.0], ["family_near", Vector3(-1.5, 1.55, 3.5), Vector3(-1.5, 1.25, 1.1), 38.0], ["family_back", Vector3(-4.6, 1.6, -2.2), Vector3(-1.2, 1.0, 0.8), 42.0]]:
		var o := _g(at.x, at.y)
		await _free_cam(o + shot[1], o + shot[2], shot[3])
		await _seconds(3.0)
		await _save(shot[0])
	quit()
