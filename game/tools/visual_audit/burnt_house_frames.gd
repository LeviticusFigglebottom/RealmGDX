extends SceneTree
## Burnt houses in the living valley, windowed: a house whole, fresh burnt with its smoke, from near, by night among lit
## ones, the scaffold at noon with its two carpenters, scorched. The record is set directly; the picture is the game's.
##   godot --path game --script res://tools/visual_audit/burnt_house_frames.gd -- out=<dir> [house=cottage_nw]

var _out := "."
var _house := "cottage_nw"
var lv: LivingValley
var cam: Camera3D


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.trim_prefix("out=")
		elif a.begins_with("house="):
			_house = a.trim_prefix("house=")
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "0")
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1920, 1080)
	create_timer(240.0).timeout.connect(func() -> void: quit(2))
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		cam.make_current()
		await process_frame


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, nm], 0.9)
	print("burnt_frames: ", nm)


func _hour(h: float) -> void:
	lv.atmosphere_rig.set_hour(h, true)
	lv.ai_director.residents.settle()


func _go() -> void:
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = _out + "/saves"
	lv.prefs_dir = _out + "/prefs"
	lv.enable_autosave = false
	root.add_child(lv)
	cam = Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	await _frames(60)
	for cl: Node in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var tm: ValleyTownMarks = lv.world.town_marks
	var at := tm.house_pos(_house)
	var door: Dictionary = lv.ai_director.residents.places.home(_house)
	var out2: Vector2 = door["out"]
	var side: Vector2 = door["side"]
	var front := Vector3(out2.x, 0, out2.y)
	var across := Vector3(side.x, 0, side.y)
	var far := at + front * 13.0 + across * 6.0 + Vector3.UP * 4.0
	var near := at + front * 7.0 - across * 1.5 + Vector3.UP * 2.0
	lv.world.teleport_player(lv.player_actor, at + front * 18.0 + across * 9.0 + Vector3.UP * 0.5)
	lv.set_live_weather("clear")                 # rain and fog hid half of it
	_hour(11.0)
	cam.look_at_from_position(far, at + Vector3.UP * 2.0)
	await _frames(60)
	await _shot("0_whole")
	tm.marks.set_burning(tm.town, _house, 90, "player", tm.tick())
	tm.marks.burnt_out(tm.town, _house, tm.tick(), lv.local_slot)
	await _settle(tm, &"burnt")
	await _frames(90)
	await _shot("1_burnt_smoking")
	cam.look_at_from_position(near, at + Vector3.UP * 1.6)
	await _frames(20)
	await _shot("2_burnt_near")
	_hour(21.5)
	cam.look_at_from_position(far + front * 6.0 + Vector3.UP * 3.0, at + Vector3.UP * 1.5)
	await _frames(60)
	await _shot("3_burnt_night")
	_hour(12.0)
	(tm.marks.house(tm.town, _house) as Dictionary)["state"] = "scaffold"
	tm.marks.changed.emit(tm.town, _house, &"scaffold")
	await _settle(tm, &"scaffold")
	lv.ai_director.residents.settle()
	cam.look_at_from_position(far, at + Vector3.UP * 2.0)
	await _frames(60)
	await _shot("4_scaffold")
	cam.look_at_from_position(near, at + Vector3.UP * 1.6)
	await _frames(20)
	await _shot("5_scaffold_near")
	(tm.marks.house(tm.town, _house) as Dictionary)["state"] = "scorched"
	await _settle(tm, &"scorched")
	cam.look_at_from_position(far, at + Vector3.UP * 2.0)
	await _frames(20)
	await _shot("6_scorched")
	quit()


func _settle(tm: ValleyTownMarks, state: StringName) -> void:
	for i in 1500:
		await _frames(1)
		if StringName(tm.drawn.get(_house, &"")) == state and tm._patch == null:
			return
