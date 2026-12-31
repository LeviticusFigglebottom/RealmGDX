extends SceneTree
## Cloud U: pictures of the everyday talk menu (TalkMenu) in the real panel, with rows as they were counted in Belorgard: before, the first
## page, behind its door, and behind the second. No world behind it.
##   xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game --script res://tools/talk/menu_picture.gd -- out=<dir>

const ROWS := [["matters:folk", "What is it between Orin, Marta and Lyra?"], ["errand:ask", "What is it?"], ["hook:accept", "I'll take it on."], ["topic:rumours", "Heard any rumours?"],
	["topic:people", "Tell me about someone."], ["topic:self", "Tell me about yourself."], ["topic:smalltalk", "Small talk."], ["weather:ask", "What will the weather do?"],
	["topic:ruler", "What do you make of the rulers here?"], ["topic:prices", "How's trade?"], ["topic:reasons", "What has gone wrong here, and why?"], ["topic:town", "How are things in Belorgard?"],
	["raised:ask", "What trade did you grow up in?"], ["rumours:map", "A map of the valley? (12 copper)"], ["attitude:charm", "Say something kind, to be liked better."],
	["attitude:bribe", "Slip them 10 coppers, to be liked better."], ["attitude:threaten", "Threaten them."], ["farewell", "Farewell."]]


func _initialize() -> void:
	_run.call_deferred()


func _shot(out: String, name: String) -> void:
	for _i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)


func _run() -> void:
	var out := "user://"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	var bg := ColorRect.new()
	bg.color = Color(0.32, 0.4, 0.36)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var panel := DialoguePanel.new()
	panel.sits_low = true
	root.add_child(panel)
	await process_frame
	var resp := {"npc": 7, "player": 0, "speaker": "Clerk Rowan Ash", "closed": false, "lines": [
		{"who": 7, "text": "Good day. You're new in Belorgard, I think.", "kind": "greet"},
		{"who": 7, "text": "Orin, Marta and Lyra, all after one chair. The guild seat on the council. You'll hear them.", "kind": "matters"}],
		"menu": ROWS.map(func(r: Array) -> Dictionary: return {"id": r[0], "label": r[1]})}
	TalkMenu.planted_off = true
	panel.show_response(resp)
	await _shot(out, "menu_1_before")
	TalkMenu.planted_off = false
	panel.close()                    # else what was said stands there twice
	panel.show_response(resp)
	await _shot(out, "menu_2_first_page")
	panel._pick(TalkMenu.MORE, "")
	await _shot(out, "menu_3_the_rest")
	panel._pick(TalkMenu.PRESS, "")
	await _shot(out, "menu_4_win_or_lean")
	quit()
