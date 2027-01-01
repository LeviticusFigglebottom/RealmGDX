extends SceneTree
## A look in a real window (not a gate; the gate is test_mouse_every_card.gd): is the system's pointer free while a card, a
## shop, a talk and a hub page stand in the walked valley? Needs a display:
##   xvfb-run -s "-screen 0 1600x900x24" godot --path game --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 60 --script res://tests/ui/mouse_window_probe.gd

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _mode() -> String:
	return "CAPTURED, no pointer" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else ("free" if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE else str(Input.mouse_mode))


func _run() -> void:
	RenderingServer.render_loop_enabled = false      # nothing is looked at here, only the pointer: run with --fixed-fps 60
	var tmp := OS.get_user_data_dir().path_join("mouse_probe")
	DirAccess.make_dir_recursive_absolute(tmp)
	var v := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.valley_seed = 42
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	for _i in 90:
		await process_frame
	var o := MouseCaptureOwner.of(v, 0)
	o.simulate_focus(true)
	o.set_gameplay_capture(true)
	await process_frame
	print("PROBE display %s, walking: %s" % [DisplayServer.get_name(), _mode()])
	var opens := {
		"the rest card": [func() -> void: ValleyRest.of(v).open_wait(), func() -> void: v.hud_orchestrator.close_interaction_card()],
		"a waystone's card": [func() -> void: v.overhaul_probe_open("waystone"), func() -> void: v.overhaul_probe_close("waystone")],
		"a business's card": [func() -> void:
			var tl := ValleyLife.of(v).provider("townlife") as TownLife
			tl.open_card(v, tl.businesses(v)[0]), func() -> void: v.hud_orchestrator.close_interaction_card()],
		"a station's card": [func() -> void: v.overhaul_probe_open("station"), func() -> void: v.overhaul_probe_close("station")],
		"a shop's boards": [func() -> void: v.valley_gear.open_shop("smith"), func() -> void: (v.valley_gear._exchange as ExchangeWindow).close()],
		"a talk": [func() -> void: v.overhaul_probe_open("talk"), func() -> void: v.overhaul_probe_close("talk")],
		"the hub": [func() -> void: v.action_open_realm_hub(&"inventory"), func() -> void: v.hud_orchestrator.close_screens()],
	}
	for what: String in opens:
		(opens[what][0] as Callable).call()
		for _i in 10:
			await process_frame
		print("PROBE %s open: %s; reasons %s" % [what, _mode(), str(o.reasons())])
		(opens[what][1] as Callable).call()
		v.sync_modal_input_state(true)
		for _i in 6:
			await process_frame
		print("PROBE   shut again: %s" % _mode())
	v.prepare_for_teardown()
	quit(0)
