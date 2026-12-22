extends "res://ai/tools/capture_ai.gd"
## Every head from every side: eight headings round it by three heights of the eye (level, from over the shoulder as in third
## person, from below), at talk distance, where people are met: the valley's square by day or at dusk, or the inn's lamps.
## One picture a person, 8 by 3 tiles. Windowed.
## only=leather: boot, belt, glove and haft from eight headings under a low sun that grazes them (no test sees a highlight).
##   godot --path game --script res://rig/figure/tools/heads.gd -- out=<dir> only=valley|inn [hour=12] [who=a,b] [from=0 to=12]
##   ... only=leather [spec=0.25]   (another sheen than the shader's, to compare)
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
	if _only.has("leather"):
		await _leather()
	elif _want("inn"):
		await _in_the_inn(who, from, to)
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
	await _cast(_lv, Transform3D(Basis(Vector3.UP, 0.3), _g(-1.0, 4.0, 0.05)), people(_director().residents), who, from, to)


## The same people in the middle of the inn, among the tables where its guests talk, by lamps and hearth, with the room to themselves.
func _in_the_inn(who: PackedStringArray, from: int, to: int) -> void:
	# who they are is the valley's to say: ask it, then close it again
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	_lv = lv
	await _seconds(4.0)
	var cast := people(_director().residents)
	_lv = null
	lv.queue_free()
	await _frames(10)
	var sc: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for k in 900:
		await _frames(1)
		if sc.get("bubble") != null and (sc.get("bubble").get("npcs") as Dictionary).size() >= 8:
			break
	await _seconds(8.0)
	var at := Transform3D()
	var room: Node = null
	for n: RigActor in (sc.get("bubble").get("npcs") as Dictionary).values():
		if String(n.name).to_lower().contains("marta"):
			at = n.global_transform
			room = n.get_parent()
	var mid := Vector3.ZERO
	var all: Array = (sc.get("bubble").get("npcs") as Dictionary).values()
	for n: RigActor in all:
		mid += n.global_position / all.size()
	at.origin = Vector3(mid.x, at.origin.y, mid.z) - at.basis.z.normalized() * 0.3
	at.basis = at.basis.rotated(Vector3.UP, PI)               # the post of the stair stands behind them, not before their face
	print("HEADS inn spot ", at.origin)
	if room == null:
		push_error("heads: nobody called Marta in the inn")
		return
	await _cast(room, at, cast, who, from, to)


func _cast(room: Node, at: Transform3D, cast: Dictionary, who: PackedStringArray, from: int, to: int) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader")
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/voxel_glow.gdshader")
	# nobody walks by, man or beast; the ground itself has to stay awake, or they all fall through it
	if _lv != null:
		_director().process_mode = Node.PROCESS_MODE_DISABLED
	for n: Node in root.find_children("*", "", true, false):
		var at_path: String = (n.get_script() as Script).resource_path if n.get_script() is Script else ""
		if n is RigActor:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		elif n is Node3D and (at_path.begins_with("res://creatures/") or at_path.begins_with("res://mounts/")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
			(n as Node3D).visible = false
	var i := -1
	for k: String in cast:
		i += 1
		if i < from or i >= to or (not who.is_empty() and not k in who):
			continue
		var a: RigActor = RigWorld.spawn_actor(room, Vector3.ZERO, 0.0, mat, glow, cast[k], &"")
		a.global_transform = at
		await _turn(a.rig, "%02d_%s" % [i, k])
		a.queue_free()
		await _frames(2)


## One man at rest on a plain stage, his halberd in hand. The sun goes round with the camera, low and to one side, so at
## some heading every flat side throws the light straight at the eye.
func _leather() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.42, 0.46, 0.5)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	we.environment.ambient_light_energy = 0.6
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var mat := RigBake.material()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("spec="):
			(mat as ShaderMaterial).set_shader_parameter(&"leather_spec", float(a.substr(5)))
	var actor := RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, null, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var pole := WeaponKit.make_archetype("halberd", "steel")
	actor.family = &"heavy"
	actor.fsm.family = &"heavy"
	actor.anim.family = &"heavy"
	actor.anim.ready = true
	actor.set_weapon_stance(StringName(String(WeaponLoadoutController.get_moveset_profile("halberd", "", false, "steel").get("stance_id", "blade_1h"))))
	actor.rig.hold(&"weapon_r", pole)
	actor.weapon = pole
	for i in 90:
		actor.fsm.tick(1.0 / 60.0)
		actor._pose(actor.anim.evaluate(1.0 / 60.0))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000 and not actor.rig._full:
		await process_frame
	await _frames(12)
	var hand := actor.rig.bones[&"hand_r"] as Node3D
	var foot := actor.rig.bones[&"foot_r"] as Node3D
	var hips := actor.rig.bones[&"hips"] as Node3D
	var parts: Array[Vector3] = [foot.global_position + Vector3.UP * 0.1, hips.global_position + Vector3.UP * 0.08, hand.global_position,
		hand.global_position.lerp((pole.get_node("Tip") as Node3D).global_position, 0.4)]
	var sheet := Image.create_empty(TILE.x * 8, TILE.y * parts.size(), false, Image.FORMAT_RGB8)
	for p in parts.size():
		for y in 8:
			var d := Vector3(0, 0.12, 1).normalized().rotated(Vector3.UP, TAU * y / 8.0)
			if _cam == null:
				await _free_cam(parts[p] + d * DIST, parts[p], 35.0)
			_cam.look_at_from_position(parts[p] + d * DIST, parts[p])
			sun.look_at_from_position(Vector3(0, 0.45, 1).normalized().rotated(Vector3.UP, TAU * y / 8.0 + 0.9) * 10.0, Vector3.ZERO)
			await _frames(4)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i((img.get_size() - TILE) / 2, TILE), Vector2i(TILE.x * y, TILE.y * p))
	sheet.save_png(_out.path_join("leather.png"))
	print("HEADS leather")


## Nobody else in the picture.
func _alone(rig: VoxelRig) -> void:
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for n: Node in root.find_children("*", "VoxelRig", true, false):
		(n as Node3D).visible = n == rig


func _turn(rig: VoxelRig, file: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000 and not rig._full:
		await process_frame
	await _frames(12)
	var sheet := Image.create_empty(TILE.x * 8, TILE.y * 3, false, Image.FORMAT_RGB8)
	_alone(rig)
	for p in 3:
		for y in 8:
			var head := (rig.bones[&"head"] as Node3D).global_transform
			var mid := head.origin + Vector3.UP * 0.19
			var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -float(PITCH[p])).rotated(Vector3.UP, rig.global_rotation.y + TAU * y / 8.0)
			if _cam == null:
				await _free_cam(mid + d * DIST, mid, 35.0)
			_cam.near = DIST - 0.6        # what stands between the eye and the head (a candle, a table, a stall) is not in the picture
			_cam.look_at_from_position(mid + d * DIST, mid)
			_alone(rig)               # every time: the village puts its people back as they come nearer
			await _frames(4)
			for k in 60:              # not in the middle of a blink (the outrider's "shut eyes", 2026-12-19)
				if rig._shown.get(&"eyes", &"eyes_open") == &"eyes_open":
					break
				await _frames(1)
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
	# the creator's own presets, as its first screen shows them
	for p: Dictionary in ps:
		out["preset_%s" % p.id] = HeroLook.rig_desc(p.appearance, HeroLook.DRESSES[0])
	for a: ValleyResidents.Agent in res.agents:
		out[a.key] = NpcAssembler.build_rig_desc(NpcAssembler.look_for(res._look_person(a), res._look_ctx(a)))
	return out
