extends SceneTree
## QA: the title as a player's program builds it, WITH its picture behind it (every other driver of QA leaves it out: test_flagon_door's
## make_launcher), n times one after another; then New Journey, 8 s, save, title, Continue, 8 s, title (the lead's sequence of 30 December, on
## which a preview crashed on Windows). A crash shows as an exit by signal: 134, 139. n=N  long=0|1
const FL := preload("res://tests/slice_ws2/test_flagon_door.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func fr(n: int) -> void:
	for _i in n:
		await process_frame


func secs(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await process_frame


func title(tmp: String) -> RealmLauncher:
	var la: RealmLauncher = (load(FL.LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	la.parse_cli_on_ready = false
	la.auto_quit_on_exit = false
	la.saves_root = tmp.path_join("s")
	la.prefs_dir = tmp.path_join("p")
	DirAccess.make_dir_recursive_absolute(la.saves_root)
	DirAccess.make_dir_recursive_absolute(la.prefs_dir)
	root.add_child(la)
	await fr(6)
	return la


func picture(la: RealmLauncher) -> int:
	var n := 0
	for x: Node in la.menu_node.find_children("*", "MeshInstance3D", true, false):
		n += int((x as MeshInstance3D).mesh != null)
	return n


func valley(la: RealmLauncher) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 300000:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done and not la.is_veiled():
			return true
	return false


func _run() -> void:
	var n := 12
	var long := true
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("n="):
			n = int(s.trim_prefix("n="))
		elif s == "long=0":
			long = false
	var tmp := OS.get_user_data_dir().path_join("qa_title")
	for k in n:
		var la := await title(tmp)
		await secs(4.0)
		print("[title] %d: backdrop %s, meshes of the picture %d" % [k + 1, la.enable_menu_backdrop, picture(la)])
		la.queue_free()
		await fr(5)
	if long:
		var la := await title(tmp)
		(la.menu_node.find_child("NewGameButton", true, false) as Button).pressed.emit()
		await fr(6)
		(la.menu_node.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
		print("[title] new journey %s" % await valley(la))
		await secs(8.0)
		var v := la.active_world as LivingValley
		print("[title] save %s" % str(v.action_quick_save() if v.has_method(&"action_quick_save") else "by key"))
		if not v.has_method(&"action_quick_save"):
			for on: bool in [true, false]:
				var k := InputEventKey.new()
				k.keycode = KEY_F5
				k.physical_keycode = KEY_F5
				k.pressed = on
				Input.parse_input_event(k)
				await fr(4)
		await secs(5.0)
		la.return_to_menu()
		await secs(6.0)
		print("[title] the title again, meshes %d" % picture(la))
		var c := la.menu_node.find_child("ContinueButton", true, false) as Button
		print("[title] Continue is there %s" % (c != null and not c.disabled))
		if c != null and not c.disabled:
			c.pressed.emit()
			print("[title] continued %s" % await valley(la))
			await secs(8.0)
			la.return_to_menu()
			await secs(6.0)
			print("[title] the title once more, meshes %d" % picture(la))
	print("[title] DONE")
	quit(0)
