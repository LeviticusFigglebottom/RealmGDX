extends "res://tests/w_travel/test_court_day.gd"
## Pictures of a court day in the valley itself, with its light, its people and the player's own screen (people lane):
## the call, the gathering, the sitting, the verdict, the way to the stocks, who kneels there and their card.
##   godot --path game --script res://tests/w_travel/court_day_sheet.gd -- out=<dir>

const SIZE := Vector2i(1280, 720)
var _out := "user://sheets"
var _shots: Array[Image] = []
var _eye: Camera3D


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DisplayServer.window_set_size(SIZE)
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	_tmp_root = OS.get_user_data_dir().path_join("court_sheet_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var b := await _boot("sheet", {}, true)
	var v: LivingValley = b["valley"]
	if v != null:
		await _day(v)
		await _free(b)
	_rm_tree(_tmp_root)
	if not _shots.is_empty():
		var sheet := Image.create(SIZE.x * 2, SIZE.y * ((_shots.size() + 1) / 2), false, Image.FORMAT_RGB8)
		for i in _shots.size():
			sheet.blit_rect(_shots[i], Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * (i % 2), SIZE.y * (i / 2)))
		DirAccess.make_dir_recursive_absolute(_out)
		sheet.save_png(_out.path_join("court_day.png"))
	print("court day sheet: %d pictures" % _shots.size())
	quit(0)


## In a window the opening's question comes when the town has been shown, long after the first frames: waited for, or its card
## lies over the bench's.
func _dismiss_start_question(v: LivingValley) -> void:
	var until := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < until:
		await _frames(5)
		var panel := v.find_child("RoadChoicePanel", true, false)
		if panel != null and panel.is_visible_in_tree():
			(panel as RoadChoicePanel).chosen.emit("skip")
			await _frames(30)
			return
	print("  no opening question came")


## One picture: from `from` to `at`, or, without them, what the player sees.
func _shot(v: LivingValley, words: String, from := Vector3.INF, at := Vector3.ZERO) -> void:
	var own := root.get_viewport().get_camera_3d()
	if from != Vector3.INF:
		if _eye == null:
			_eye = Camera3D.new()
			_eye.fov = 50.0
			v.add_child(_eye)
		_eye.global_position = from
		_eye.look_at(at)
		_eye.make_current()
	await _frames(50)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(SIZE.x, SIZE.y)
	_shots.append(im)
	print("  %d %s, step %s" % [_shots.size(), words, ValleyCourt.find(v).day.step()])
	if own != null and is_instance_valid(own):
		own.make_current()


func _day(v: LivingValley) -> void:
	ValleyLordWorks.find(v).refresh()
	var ct := ValleyCourt.find(v)
	var day := ct.day
	await _until_court_hours(v, ct)
	ct.docket()
	ct.town(ct._sid())["docket"].clear()
	_up(day, ["wendel_marsh", "dain_copper", "harl_tenpenny", "torwald_reed", "garren_pike"])
	var c1 := _new_case(ct, "wendel_marsh", "dain_copper")
	await _open_bench(v)
	await _shot(v, "the bench's card")
	_click(v, "case_%d" % c1)
	var bench: Dictionary = day._bench()
	var at: Vector3 = bench["pos"]
	var out: Vector3 = ((bench["use"] as Vector3) - at) * Vector3(1.0, 0.0, 1.0)
	out = out.normalized() if out.length() > 0.1 else Vector3.FORWARD
	out = -out                    # the lord's side is `use`; from here on `out` goes to those before the bench
	var side := out.cross(Vector3.UP)
	var high := at + out * 4.6 + side * 6.0 + Vector3(0, 3.4, 0)
	var look := at + out * 1.0 + Vector3(0, 0.9, 0)
	await _pump(day, 160.0, func() -> bool: return day.step() == "gathering")
	await _pump(day, 9.0)
	await _shot(v, "they gather", high, look)
	# The lord behind his table, beside the stool, his face to the town: a player can walk there; nothing sits him down.
	await _stand(v, Transform3D(Basis(Vector3.UP, float(bench["yaw"])), at) * Vector3(-0.55, 0.0, -0.88), at + out * 6.0)
	await _pump(day, 480.0, func() -> bool: return day.step() == "sitting")
	await _shot(v, "the lord, the two parties, the crowd round", high, look)
	await _pump(day, 3.0)
	for id: String in day._as.seats:
		var rel: Vector3 = (day._as.stand(id).pos as Vector3) - at
		print("    %s %s: %.1f m before the bench, %.1f m aside" % [day._agent(int(id)).key, day._as.seats[id].place, rel.dot(out), rel.dot(side)])
	await _shot(v, "the first speaks, over the hearers' shoulders", at + out * 6.5 - side * 1.6 + Vector3(0, 2.3, 0), at + Vector3(0, 0.9, 0))
	await _shot(v, "the same from the other side", at + out * 4.6 - side * 6.0 + Vector3(0, 3.0, 0), look)
	await _shot(v, "over the lord's shoulder", at - out * 3.4 + side * 1.4 + Vector3(0, 2.5, 0), at + out * 2.0 + Vector3(0, 0.9, 0))
	v.player_ctrl.cam_yaw = atan2(out.x, out.z) + PI          # (the view stays where it was when a body is only set down)
	await _shot(v, "as the player sees it")
	v.toggle_camera_view()
	await _shot(v, "in the player's own eye")
	v.toggle_camera_view()
	await _open_bench(v)
	await _pump(day, 40.0, func() -> bool: return ct.is_card_open())
	await _shot(v, "the case's card")
	_click(v, "v_stocks")
	await _frames(4)
	_click(v, "ok")
	await _pump(day, 2.5)
	await _shot(v, "the verdict", high, look)
	await _pump(day, 60.0, func() -> bool: return day.step() == "home")
	await _pump(day, 5.0)
	var led := day._agent(int(ct.town(ct._sid())["stocks"].get("accused", 0)))
	if led != null:
		var p := led.pos + Vector3(0, 1.0, 0)
		await _shot(v, "led off", p + Vector3(3.2, 1.2, 3.2), p)
	await _pump(day, 400.0, func() -> bool: return day.step() == "")
	var lp := ValleyLordPlaces.find_lord(v)
	var sp: Vector3 = lp.placed["stocks"]["pos"]
	var to: Vector3 = ((lp.placed["stocks"]["use"] as Vector3) - sp) * Vector3(1.0, 0.0, 1.0)
	await _shot(v, "in the stocks, from the front", sp + to.normalized() * 2.8 + Vector3(0, 1.45, 0), sp + Vector3(0, 0.75, 0))
	await _shot(v, "in the stocks, aslant", sp + to.normalized() * 2.6 + to.normalized().cross(Vector3.UP) * 1.6 + Vector3(0, 1.5, 0), sp + Vector3(0, 0.7, 0))
	await _shot(v, "from behind", sp - to.normalized() * 2.4 + to.normalized().cross(Vector3.UP) * 1.4 + Vector3(0, 1.4, 0), sp + Vector3(0, 0.6, 0))
	await _stand(v, lp.placed["stocks"]["use"], sp)
	await _press_action(&"interact")
	await _shot(v, "the stocks' card")
	if _click(v, "talk"):
		await _shot(v, "talking with who kneels")
