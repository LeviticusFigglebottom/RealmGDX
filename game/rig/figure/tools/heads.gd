extends "res://ai/tools/capture_ai.gd"
## Every head from every side: eight headings round it by three heights of the eye (level, from over the shoulder as in third
## person, from below), at talk distance, where people are met: the valley's square by day or at dusk, or the inn's lamps.
## One picture a person, 8 by 3 tiles. Windowed.
##   godot --path game --script res://rig/figure/tools/heads.gd -- out=<dir> only=valley [hour=12] [who=a,b] [from=0 to=12]
##   ... only=inn
const TILE := Vector2i(240, 264)
const PITCH := [0.0, 0.5, -0.38]
const DIST := 1.9


func _run() -> void:
	var who: PackedStringArray = []
	var hour := 12.0
	var from := 0
	var to := 999
	for a: String in OS.get_cmdline_user_args():
		match a.get_slice("=", 0):
			"who": who = a.get_slice("=", 1).split(",")
			"hour": hour = float(a.get_slice("=", 1))
			"from": from = int(a.get_slice("=", 1))
			"to": to = int(a.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	_res = Vector2i(1600, 900)
	DisplayServer.window_set_size(_res)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	AudioServer.set_bus_mute(0, true)
	if _want("inn"):
		await _in_the_inn(who)
	else:
		await _in_the_square(who, hour, from, to)
	quit()


func _in_the_square(who: PackedStringArray, hour: float, from: int, to: int) -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _place(0.0, 14.0, Vector2(0.0, -6.0))
	await _set_hour(hour)
	await _seconds(1.0)
	var cast := people(_director().residents)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader")
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/voxel_glow.gdshader")
	var i := -1
	for k: String in cast:
		i += 1
		if i < from or i >= to or (not who.is_empty() and not k in who):
			continue
		var a: RigActor = RigWorld.spawn_actor(_lv, _g(-1.0, 4.0, 0.05), 0.3, mat, glow, cast[k], &"")
		await _turn(a.rig, "%02d_%s" % [i, k])
		a.queue_free()
		await _frames(2)


func _in_the_inn(who: PackedStringArray) -> void:
	var sc: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for k in 900:
		await _frames(1)
		if sc.get("bubble") != null and (sc.get("bubble").get("npcs") as Dictionary).size() >= 8:
			break
	await _seconds(8.0)
	var npcs: Dictionary = sc.get("bubble").get("npcs")
	for id: int in npcs:
		var n: RigActor = npcs[id]
		if n.visible and (who.is_empty() or String(n.name).trim_prefix("Npc_").to_lower() in who):
			await _turn(n.rig, String(n.name))


func _turn(rig: VoxelRig, file: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000 and not rig._full:
		await process_frame
	await _frames(12)
	var sheet := Image.create_empty(TILE.x * 8, TILE.y * 3, false, Image.FORMAT_RGB8)
	for p in 3:
		for y in 8:
			var head := (rig.bones[&"head"] as Node3D).global_transform
			var mid := head.origin + Vector3.UP * 0.19
			var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -float(PITCH[p])).rotated(Vector3.UP, rig.global_rotation.y + TAU * y / 8.0)
			if _cam == null:
				await _free_cam(mid + d * DIST, mid, 35.0)
			_cam.look_at_from_position(mid + d * DIST, mid)
			await _frames(4)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i((img.get_size() - TILE) / 2, TILE), Vector2i(TILE.x * y, TILE.y * p))
	sheet.save_png(_out.path_join(file + ".png"))
	print("HEADS ", file)


## Both heroes, twelve across the creator's range, and everybody in the valley who speaks, each in their own clothes.
static func people(res: ValleyResidents) -> Dictionary:
	var out := {}
	var ps := HeroLook.presets()
	out["hero_man"] = HeroLook.rig_desc(ps[0].appearance, HeroLook.DRESSES[0])
	out["hero_woman"] = HeroLook.rig_desc(ps[7].appearance, HeroLook.DRESSES[0])
	var pick := func(table: String, i: int) -> String:
		var ids := HeroLook.ids(table)
		return ids[i % ids.size()]
	for i in 12:
		var fem := i % 2 == 1
		out["creator%d" % i] = HeroLook.rig_desc({
			body = "fem" if fem else "masc", build = pick.call("build", i / 2), skin = pick.call("skin", i), marks = [pick.call("marks", i)] if i % 3 == 0 else [],
			face = {eyes = pick.call("eyes", i), eye_colour = pick.call("eye_colour", i), brows = pick.call("brows", i + 1), nose = pick.call("nose", i + 2), mouth = pick.call("mouth", i)},
			hair = {style = pick.call("hair_style", i), colour = pick.call("hair_colour", i)}, beard = {style = "none" if fem else pick.call("beard_style", i / 2 + 1), colour = pick.call("hair_colour", i)}},
			HeroLook.DRESSES[i % HeroLook.DRESSES.size()])
	for a: ValleyResidents.Agent in res.agents:
		out[a.key] = NpcAssembler.build_rig_desc(NpcAssembler.look_for(res._look_person(a), res._look_ctx(a)))
	return out
