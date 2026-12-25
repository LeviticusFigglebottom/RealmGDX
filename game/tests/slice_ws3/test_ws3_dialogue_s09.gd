extends SceneTree
## WS3 gate: the S09 dialogue panel measured headless (docs/UI_GODOT_AUDIT_SPEC.md S09, plate `dialogue.html`).
## A long valley conversation (Marta's tie line, a deed line, a request hook, twelve choices) at 1280x720, 1920x1080,
## 2560x1080 and 3840x2160, and at text size 1.0 and 1.5:
##   S1  the portrait cell is there: 140 x 170 du, in its own cell left of the speech column
##   S2  the choices are one vertical list (same x, each below the last), numbered 1-9
##   S3  the text fits: no clipped choice, every wrapped label inside its button, the panel inside the safe frame,
##       at most 1100 du wide and 360 du tall (grown only with the text size)
##   S4  upright text, contrast >= 4.5:1 (body, labels, choices, name, the portrait's initials) in five skins
##   S5  keys and pad reach every choice through actions: dialogue_next / ui_down move the highlight (wrapping),
##       dialogue_prev / ui_up back, dialogue_confirm / ui_accept / a pad's A say it; 1-9 still pick directly
##   S6  the ui_layout runtime rules on the panel's controls (the same walk as tests/overhaul_checks/
##       ui_layout_probe.gd), written as a probe file for tools/overhaul_checks/ui_layout.py
##   S7  0 orphan nodes after open / close / free
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_dialogue_s09.gd -- out=<probe.json>

const U := preload("res://people/tests/t_util.gd")
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(3840, 2160)]
const DRAWING := ["Label", "RichTextLabel", "Button", "LinkButton", "CheckBox", "CheckButton", "OptionButton",
	"MenuButton", "LineEdit", "TextEdit", "Panel", "PanelContainer", "ColorRect", "TextureRect", "NinePatchRect",
	"ProgressBar", "TextureProgressBar", "ItemList", "Tree", "TabBar", "HSlider", "VSlider", "SpinBox"]

var _out := ""
var _picked: Array = []
## The panel lives in a SubViewport sized to the canvas the project's stretch (canvas_items, keep_height, 900 du
## tall) gives each window: a headless root window cannot be resized, a SubViewport can.
var _sv: SubViewport = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


static func _resp(pid: int) -> Dictionary:
	var lines := [
		{"who": 7, "text": "Hold on — I know your face well enough. You still owe me twelve crowns from last we met, and I mean to collect.", "kind": "personal_tie"},
		{"who": 7, "text": "Good evening. Mind the step, the floor's been sanded.", "kind": "greet"},
		{"who": 7, "text": "Just last night Rowan came running to tell me you set the tithe granary alight and watched it burn. Rot and ruin, that's a shameful thing.", "kind": "deed"},
		{"who": 7, "text": "*Hums a little tune*", "kind": "tic"},
	]
	var labels := ["Rumours?", "People", "About you", "Small talk", "Prices", "What do folk say of me?", "I'll take it on.",
		"Charm", "Bribe (10 coppers)", "Threaten", "Why do you say the granary was mine to answer for, when half the town was abed?", "Farewell"]
	var menu: Array = []
	for i in labels.size():
		menu.append({"id": "c%d" % i, "label": labels[i]})
	menu[menu.size() - 1]["id"] = "farewell"
	return {"npc": 7, "player": pid, "speaker": "Marta Quillfeather", "lines": lines, "menu": menu, "closed": false,
		"speaker_culture": "hearthfolk"}


func _to_px(c: Control, res: Vector2i) -> Rect2:
	var r := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
	var k := float(res.y) / float(maxi(1, _sv.size.y))
	return Rect2(r.position * k, r.size * k)


func _canvas_for(res: Vector2i) -> void:
	_sv.size = Vector2i(int(round(900.0 * float(res.x) / float(res.y))), 900)


## The ui_layout probe's walk, on the panel's subtree.
func _walk(panel: Node, res: Vector2i) -> Array:
	var out: Array = []
	var stack: Array[Node] = [panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if not (n is Control):
			continue
		var c := n as Control
		if not c.is_visible_in_tree() or not (c.get_class() in DRAWING) or c.size.x < 1.0 or c.size.y < 1.0:
			continue
		var r := _to_px(c, res)
		var clipped_away := false
		var up: Node = c.get_parent()
		while up != null and not clipped_away:
			if up is Control and ((up as Control).clip_contents or up is ScrollContainer):
				r = r.intersection(_to_px(up as Control, res))
				clipped_away = r.size.x < 0.5 or r.size.y < 0.5
			up = up.get_parent()
		if clipped_away:
			continue
		var txt: Variant = c.get("text")
		out.append({"path": "/root/" + String(_sv.get_path_to(c)), "class": c.get_class(),
			"rect": [snappedf(r.position.x, 0.1), snappedf(r.position.y, 0.1), snappedf(r.size.x, 0.1), snappedf(r.size.y, 0.1)],
			"rotation": c.get_global_transform_with_canvas().get_rotation(), "text": String(txt).left(80) if txt is String else ""})
	return out


func _act(action: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e


func _run() -> void:
	var u = U.new("ws3_dialogue_s09")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_sv = SubViewport.new()
	_sv.name = "Canvas"
	_sv.size = Vector2i(1600, 900)
	_sv.gui_disable_input = false
	root.add_child(_sv)
	var panel := DialoguePanel.new()
	panel.player_id = 42
	_sv.add_child(panel)
	panel.choice_selected.connect(func(_npc: int, id: String) -> void: _picked.append(id))
	await _frames(2)
	var probe := {"runs": []}
	var all_ok := {"s1": true, "s2": true, "s3": true, "s4": true}
	var notes: Array = []
	for ts: float in [1.0, 1.5]:
		for res: Vector2i in RESOLUTIONS:
			_canvas_for(res)
			panel.text_scale = ts
			panel.close()
			panel.show_response(_resp(42))
			await _frames(3)
			var m := panel.measure(res)
			var pd: Vector2 = m.portrait_du
			var s1: bool = absf(pd.x - 140.0 * minf(ts, 1.25)) < 1.0 and absf(pd.y - 170.0 * minf(ts, 1.25)) < 1.0 and bool(m.portrait_left_of_text)
			var s2: bool = bool(m.choices_vertical) and (m.choices as Array).size() == 12 and panel.choice_buttons()[0].text.begins_with("1. ") \
				and panel.choice_buttons()[8].text.begins_with("9. ")
			var s3: bool = bool(m.text_fits) and bool(m.fits_safe) and bool(m.panel_max_ok)
			all_ok.s1 = all_ok.s1 and s1
			all_ok.s2 = all_ok.s2 and s2
			all_ok.s3 = all_ok.s3 and s3
			notes.append("%dx%d ts%.1f canvas %s panel %s du portrait %s du %s%s%s" % [res.x, res.y, ts, str(m.canvas), str((m.panel_du as Vector2).round()),
				str(pd.round()), "" if s1 else "S1x ", "" if s2 else "S2x ", "" if s3 else "S3x"])
			if is_equal_approx(ts, 1.0):
				probe.runs.append({"resolution": [res.x, res.y], "screen": "talk", "controls": _walk(panel, res)})
	for n: String in notes:
		print("  ", n)
	u.check(all_ok.s1, "S1 the portrait cell: 140 x 170 du (x text size up to 1.25) in its own cell left of the speech column")
	u.check(all_ok.s2, "S2 the choices are one vertical list, numbered 1-9")
	u.check(all_ok.s3, "S3 the text fits (no clipped choice, labels inside buttons, panel in the safe frame, <= 1100 x 360 du)")
	# S4: contrast and upright in several skins.
	_canvas_for(Vector2i(1920, 1080))
	panel.text_scale = 1.0
	var worst := 99.0
	var upright := true
	var skins: Array = []
	for cul: String in ["hearthfolk", "fjordfolk", "imperial", "fenfolk", "goblin_warren"]:
		var r := _resp(42)
		r["speaker_culture"] = cul
		panel.show_response(r)
		await _frames(1)
		var m := panel.measure()
		upright = upright and bool(m.upright)
		for k: String in m.contrast:
			worst = minf(worst, float(m.contrast[k]))
		skins.append("%s:%s %.1f" % [cul, panel.active_skin_id, (m.contrast as Dictionary).values().min()])
	var rd := _resp(42)
	rd["is_dark_place"] = true
	panel.show_response(rd)
	await _frames(1)
	var md := panel.measure()
	for k: String in md.contrast:
		worst = minf(worst, float(md.contrast[k]))
	skins.append("dark %.1f" % (md.contrast as Dictionary).values().min())
	u.check(upright and worst >= 4.5, "S4 upright text, contrast >= 4.5:1 (body, labels, choices, name, portrait initials)", "worst %.2f %s" % [worst, str(skins)])
	# S5: keys and pad.
	panel.close()
	panel.show_response(_resp(42))
	await _frames(2)
	var nav_ok := panel.selected == 0 and _sv.gui_get_focus_owner() == panel.choice_buttons()[0]
	_sv.push_input(_act(&"dialogue_next"))
	await _frames(1)
	nav_ok = nav_ok and panel.selected == 1
	_sv.push_input(_act(&"ui_down"))
	await _frames(1)
	nav_ok = nav_ok and panel.selected == 2 and _sv.gui_get_focus_owner() == panel.choice_buttons()[2]
	_sv.push_input(_act(&"ui_up"))
	await _frames(1)
	_sv.push_input(_act(&"dialogue_prev"))
	await _frames(1)
	_sv.push_input(_act(&"dialogue_prev"))
	await _frames(1)
	nav_ok = nav_ok and panel.selected == 11   # wraps to the last
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	pad.pressed = true
	_sv.push_input(pad)
	await _frames(1)
	nav_ok = nav_ok and panel.selected == 0
	_picked.clear()
	_sv.push_input(_act(&"ui_down"))
	await _frames(1)
	_sv.push_input(_act(&"ui_accept"))
	await _frames(1)
	var picked_accept := _picked.duplicate()
	_sv.push_input(_act(&"dialogue_confirm"))
	await _frames(1)
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	_sv.push_input(pad_a)
	await _frames(1)
	_sv.push_input(_act(&"dialogue_choice_5"))
	await _frames(1)
	print("  nav selected=%d picked=%s" % [panel.selected, str(_picked)])
	u.check(nav_ok, "S5 dialogue_next / ui_down / dialogue_prev / ui_up / pad d-pad move the highlight, wrapping round the list")
	u.check(picked_accept == ["c1"] and _picked.size() >= 4 and _picked[0] == "c1" and _picked[1] == "c1" and _picked[2] == "c1" and _picked[3] == "c4",
		"S5 ui_accept, dialogue_confirm and the pad's A say the highlighted choice; 5 picks the fifth", _picked)
	# S6: the probe file and the ui_layout rules on it.
	var findings := _evaluate(probe)
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(probe, " "))
			f.close()
	u.check(findings.is_empty(), "S6 ui_layout runtime rules on the talk panel at 4 resolutions: 0 findings", findings.slice(0, 6))
	# S7: orphans.
	panel.close()
	_sv.remove_child(panel)
	panel.free()
	root.remove_child(_sv)
	_sv.free()
	await _frames(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	u.check(orphans <= 0, "S7 0 orphan nodes after open / close / free", orphans)
	quit(u.finish())


## tools/overhaul_checks/ui_layout.py evaluate_probe: edge margin 20 px, no sibling overlap, no rotated text.
func _evaluate(probe: Dictionary) -> Array:
	var out: Array = []
	for run: Dictionary in probe.runs:
		var w := int(run.resolution[0])
		var h := int(run.resolution[1])
		var ctrls: Array = run.controls
		for c: Dictionary in ctrls:
			var r: Array = c.rect
			if float(r[2]) <= 0.0 or float(r[3]) <= 0.0:
				continue
			if float(r[0]) < 20.0 or float(r[1]) < 20.0 or float(r[0]) + float(r[2]) > w - 20.0 or float(r[1]) + float(r[3]) > h - 20.0:
				out.append("%dx%d %s near the edge %s" % [w, h, c.path, str(r)])
			if absf(float(c.rotation)) > 1e-4:
				out.append("%dx%d %s rotated" % [w, h, c.path])
		var by_parent := {}
		for c: Dictionary in ctrls:
			var p := String(c.path).get_base_dir()
			if not by_parent.has(p):
				by_parent[p] = []
			(by_parent[p] as Array).append(c)
		for p: String in by_parent:
			var kids: Array = by_parent[p]
			for i in kids.size():
				for j in range(i + 1, kids.size()):
					var a: Array = kids[i].rect
					var b: Array = kids[j].rect
					var ra := Rect2(a[0], a[1], a[2], a[3])
					var rb := Rect2(b[0], b[1], b[2], b[3])
					var ov := ra.intersection(rb).get_area()
					if ov > 4.0 and ov < 0.98 * minf(ra.get_area(), rb.get_area()):
						out.append("%dx%d siblings %s / %s overlap %.0f px2" % [w, h, kids[i].path, kids[j].path, ov])
	return out
