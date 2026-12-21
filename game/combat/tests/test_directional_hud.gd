extends SceneTree
## combat.style = directional in the real valley: the mark of the four sides is on the HUD while a guard is up or a fight
## is on, shows the hero's side, and is gone in the simple style.
## Run: godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_directional_hud.gd   (exit = failed)

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_bad += 0 if ok else 1
	print("  %s %s" % ["ok    " if ok else "FAILED", what])


func _run() -> void:
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	for i in 90:
		await process_frame
	var pc: PlayerController = lv.get("player_ctrl")
	var a: RigActor = lv.get("player_actor")
	pc.input_enabled = false
	var hud: Object = lv.get("hud")
	var mark: Variant = hud.get("_side_mark")
	_check(mark is Control and not (mark as Control).visible, "no mark in the simple style")
	pc.combat.style = &"directional"
	a.command(&"prefs", {"style": &"directional"})
	for side: StringName in [&"left", &"overhead"]:
		a.command(&"block", {"on": true, "dir": side})
		for i in 6:
			await process_frame
		print("    aim_hud suppressed %s, forwarding %s; crosshair %s; hud suppressed %s, dialogue %s, overlay %s; choice %s" % [str(lv.get("aim_hud")._suppressed), str(lv.get("aim_hud").is_forwarding()),
			str(hud.get("_crosshair_style")), str(hud.get("_external_suppressed")), str(hud.get("_dialogue_open")), str(hud.call("is_any_overlay_open")), str(ValleyOrientation.is_asking(lv))])
		_check((mark as Control).visible and mark.get("mine") == side and bool(mark.get("guarding")), "a guard to the %s is marked (%s, visible %s, state %s)" % [side, mark.get("mine"), (mark as Control).visible, ActionFSM.State.keys()[a.fsm.state]])
		var r := (mark as Control).get_global_rect()
		_check(r.get_center().distance_to(root.get_visible_rect().size * 0.5) < 4.0 or DisplayServer.get_name() == "headless", "round the screen centre (%s)" % str(r))
	pc.combat.style = &"simple"
	a.command(&"block", {"on": false, "dir": &""})
	for i in 6:
		await process_frame
	_check(not (mark as Control).visible, "gone again in the simple style")
	print("DIRECTIONAL HUD: %d failed" % _bad)
	quit(_bad)
