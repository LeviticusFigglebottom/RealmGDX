extends SceneTree
## Controls words (cloud T): the Flagon's talk panel at every row of the interface scale's limit (docs/cloud/t/
## CONTROLS_WORDS.md section 3, UI_SCALE.md): the real inn on a real canvas (TextFitHost), pad X at a guest.
##
##   TI0  the canvas is the size meant (planted fault: the headless root window)
##   TI1  pad X in front of a guest opens the talk, set in the player's text size
##   TI2  its greeting and what is said back to each choice: no cut words
##   godot --headless --path game --script res://tests/ui/test_text_fit_inn_talk.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")
const INN := "res://scenes/inn/inn_evening.tscn"

var h: Host


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_text_fit_inn_talk ===")
	h = Host.new(self)
	await h.check_canvas()
	var inn: Node = (load(INN) as PackedScene).instantiate()
	inn.set(&"local_preset", "sellsword")
	h.vp.add_child(inn)
	await h.settle(16)
	var waited := 0
	while not inn.mview.stream.complete() and waited < 400:
		await h.settle(5)
		waited += 1
	for row: Dictionary in Host.rows():
		await h.set_row(float(row["text"]), row["canvas"])
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		# The player's saved text size, as Settings leaves it.
		inn.prefs.store.set_pref(0, "accessibility.text_size", h.TEXT_MAX)
		inn.world_hud.apply_client_prefs(inn.prefs.store)
		await _talk(inn)
	h.vp.remove_child(inn)
	inn.free()
	quit(await h.finish("TEXT_FIT_INN_TALK_SUMMARY"))


func _talk(inn: Node) -> void:
	var a: RigActor = inn.pc.actor
	var panel: DialoguePanel = inn.panel
	var opened := false
	for id: int in inn.bubble.npcs:
		var n: RigActor = inn.bubble.npcs[id]
		if not n.is_present() or n.is_down():
			continue
		var out := Vector3(sin(n.global_rotation.y), 0.0, cos(n.global_rotation.y))
		a.global_position = n.global_position + out * 1.2 + Vector3(0.0, 0.05, 0.0)
		a.velocity = Vector3.ZERO
		inn.bubble.teleported(a)
		var to := n.global_position + Vector3(0.0, 1.2, 0.0) - (a.global_position + Vector3(0.0, 1.55, 0.0))
		inn.pc.cam_yaw = atan2(-to.x, -to.z)
		inn.pc.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.6)
		await h.settle(3)
		if String(inn.interaction().get("kind", "")) != "npc":
			continue
		await h.pad(JOY_BUTTON_X)
		await h.settle(6)
		if panel.visible:
			opened = true
			break
	if not h.ok(opened, h.row_tag + "TI1 pad X in front of a guest opens the talk (%d guests)" % inn.bubble.npcs.size()):
		return
	h.ok(is_equal_approx(panel.text_scale, h.TEXT_MAX), h.row_tag + "TI1 the talk is set in the player's text size (%.2f)" % panel.text_scale)
	var page := panel.get(&"_root") as Control
	await h.fit("TI2 greeting", page)
	var said := 0
	for i in 6:
		var btns := panel.choice_buttons()
		if not panel.visible or btns.size() < 2:
			break
		btns[i % (btns.size() - 1)].pressed.emit()
		await h.settle(6)
		if not panel.visible:
			break
		said += 1
		await h.fit("TI2 answer %d" % said, page)
	h.ok(said >= 2, h.row_tag + "TI2 %d things said and answered" % said)
	for _i in 4:
		if panel.visible:
			await h.pad(JOY_BUTTON_B)
	panel.close()
	await h.settle(3)
