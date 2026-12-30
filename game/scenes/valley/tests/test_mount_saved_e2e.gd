extends "res://scenes/valley/n/tests/test_n_water_e2e.gd"
## Saved and continued half way up into the saddle, and half way down: he is in it or beside her, whole and free to go.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_mount_saved_e2e.gd


func _run() -> void:
	print("== getting on and off, saved half way and continued ==")
	_root_dir = ProjectSettings.globalize_path("user://mount_saved_e2e_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
	var base_orphans := _orphans()
	_launcher = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	_launcher.set("parse_cli_on_ready", false)
	_launcher.set("auto_quit_on_exit", false)
	_launcher.set("enable_menu_backdrop", false)
	_launcher.set("saves_root", _root_dir.path_join("saves"))
	_launcher.set("prefs_dir", _root_dir.path_join("prefs"))
	_launcher.set("slot", 0)
	root.add_child(_launcher)
	await _frames(6)
	var nj: Dictionary = (_launcher.get("menu_node") as Node).call(&"launch_new_world")
	var lv := await _wait_valley(300.0)
	_ok("START", "a journey begins", bool(nj.get("ok", false)) and lv != null)
	if lv == null:
		await _finish(base_orphans)
		return
	var vm := ValleyMounts.of(lv)
	vm.grant_horse(lv.local_slot, "bramble", "bought")
	vm.saddle_horse(lv.local_slot)
	for what: String in ["up", "down"]:
		var slot := lv.local_slot
		var a := lv.player_actor
		var hb := vm.body(slot, "bramble")
		if not vm.is_mounted(slot):
			var by := hb.global_position + hb.global_basis.x * 1.2
			by.y = vm._floor_at(by, hb.global_position.y) + 0.05
			lv.world.teleport_player(a, by)
			await _seconds(0.5)
			vm.mount(slot, "bramble")
		if what == "up":
			await _seconds(0.6)
		else:
			await _seconds(2.0)
			vm.dismount(slot)
			await _seconds(0.4)
		var at := a.anim.mount_u() if what == "up" else a.anim.down_u()
		_ok("SAVE", "%s: he is half way" % what, at > 0.1 and at < 0.95, "%.2f" % at)
		lv = await _save_and_continue()
		_ok("SAVE", "%s: the journey goes on" % what, lv != null)
		if lv == null:
			break
		vm = ValleyMounts.of(lv)
		slot = lv.local_slot
		a = lv.player_actor
		hb = vm.body(slot, "bramble")
		await _seconds(2.0)
		var rides := vm.is_mounted(slot)
		var whole := a.carrier == hb if rides else a.carrier == null and a.collision_mask != 0 and a.is_on_floor()
		_ok("SAVE", "%s: he is in the saddle or beside her, whole" % what, hb != null and whole and not a.anim.mount_active() and a.global_position.distance_to(hb.global_position) < 4.0 and (what == "up" or not rides),
			"rides %s, %.2f m from her" % [rides, a.global_position.distance_to(hb.global_position)])
		var was := a.global_position
		var ways: Array[float] = []               # (she stands by her stall: one way is a wall)
		for turn: float in [0.0, PI, PI * 0.5]:
			lv.player_ctrl.cam_yaw += turn
			was = a.global_position
			Input.action_press(&"move_forward")
			await _seconds(2.0)
			_release_keys()
			await _seconds(0.5)
			ways.append(snappedf(was.distance_to(a.global_position), 0.01))
		_ok("SAVE", "%s: and goes where he wants" % what, ways.max() > 0.5, "rides %s, %s m; held %s, input %s" % [vm.is_mounted(slot), ways, a.held_still, lv.player_ctrl.input_enabled])
	await _finish(base_orphans)
