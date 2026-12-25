extends SceneTree
## What the copy for a save costs the main thread, part by part (GameSession.take_for_save), in a new journey as the title starts it.
## A part's second number is the same call again at once: what a part costs that has not changed.
##   REALM_REGION=0 godot --headless --path game --script res://tools/perf/save_copy_probe.gd -- --saves-root=<dir> --prefs-dir=<dir> [wait=15] [rounds=3]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"wait": 15, "rounds": 3}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_int()
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(2.0).timeout
	var menu: Node = launcher.get("menu_node")
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("launch_new_world")
	var until := Time.get_ticks_msec() + 240000
	while launcher.get("active_world") == null and Time.get_ticks_msec() < until:
		await process_frame
	var lv := launcher.get("active_world") as LivingValley
	lv.autosave_behind_play = true
	await create_timer(float(opt["wait"])).timeout
	var gs := lv.session.game_session
	var tmp := OS.get_user_data_dir().path_join("save_copy_probe.tmp")
	for r: int in opt["rounds"]:
		var rows: Array = []
		RealmRng.hold_encoding = true
		for n: String in gs._subsystem_order:
			var sub: Object = gs._subsystems[n]
			if sub == null or not sub.has_method(&"save_chunk_tag"):
				continue
			var scope := String(SaveGame.spec_of(String(sub.call(&"save_chunk_tag"))).get("scope", ""))
			for m: Array in [[&"save_shared_dict", []], [&"to_dict", [0] if scope != "world" else []]]:
				if sub.has_method(m[0]):
					var ms: Array[float] = []
					var out: Variant = null
					for k in 2:
						var t := Time.get_ticks_usec()
						out = sub.callv(m[0], m[1])
						ms.append((Time.get_ticks_usec() - t) / 1000.0)
					rows.append([ms[0], "%s.%s %.1f / %.1f ms, %d KB" % [n, m[0], ms[0], ms[1], var_to_bytes(out).size() / 1024]])
		RealmRng.hold_encoding = false
		rows.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
		print("COPY round %d: %d parts, %.1f ms in all" % [r, rows.size(), rows.reduce(func(s: float, x: Array) -> float: return s + float(x[0]), 0.0)])
		for x: Array in rows.slice(0, 14):
			print("COPY   ", x[1])
		var t0 := Time.get_ticks_usec()
		SaveGame.take_chronicle(tmp, gs.chronicle)
		print("COPY   the Chronicle %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		t0 = Time.get_ticks_usec()
		gs.take_for_save(tmp, {}, true)
		print("COPY   the whole of take_for_save %.1f ms; quests %d" % [(Time.get_ticks_usec() - t0) / 1000.0, (gs._subsystems["quest_director"]._quests as Dictionary).size() if gs._subsystems.has("quest_director") else -1])
		await create_timer(10.0).timeout
	print("COPY done")
	quit()
