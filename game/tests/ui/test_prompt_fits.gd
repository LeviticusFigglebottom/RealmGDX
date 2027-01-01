extends SceneTree
## However long the words by the use key are, they stand between the health bars and the quick bar, whole, on the picture.
## The longest are asked of the tables themselves (every text that begins with a key's marker), and with them the one DUNGEONS saw run off.
##   PF1  1600x900 (1280x720 drawn) and the smallest window, letters 1.0 and 1.75, the prompt at each side of its band: inside the picture,
##        over neither the bars nor the quick bar, no word lost
##   PF2  what is said above it (the feedback line, a caption) steps up and does not lie on it, and steps down again after
##   PF3  a short prompt is one row, where it was
##   PF5  the journal's card never stands across half a prompt: where they would meet, the prompt is not drawn while the card is up
##   PF6  the goal line gives way where a prompt or a notice would lie over it, and is there again after
##   PF7  the quick bar stands beside the health bars, never over them
##   PF4  planted: one row however long it is, and it runs over the bars or off the picture
##   godot --headless --path game --script res://tests/ui/test_prompt_fits.gd

const Host := preload("res://tests/ui/text_fit_host.gd")
const LayoutT := preload("res://ui/kit/hud_layout.gd")
const SEEN := "[@interact] Go down into The Drowned Choir\nFar beyond you, by the look of it. A warning post, its board scratched with a skull. A sunken temple; a deep delve, five levels down: hours, and bring a lamp"
const MOST := 14

var h: Host
var v: LivingValley


func _initialize() -> void:
	_go.call_deferred()


static func _gather(x: Variant, out: Dictionary) -> void:
	if x is Dictionary:
		for k: Variant in x:
			if not (String(k).begins_with("loading.") or String(k).begins_with("screen.") or String(k).begins_with("pause.")):       # (pages, not the key's words)
				_gather(x[k], out)
	elif x is Array:
		for y: Variant in x:
			_gather(y, out)
	elif x is String and (x as String).begins_with("[@interact]"):
		out[x] = true


static func longest() -> Array:
	var all := {}
	for root_dir: String in ["res://ui/strings", ProjectSettings.globalize_path("res://").path_join("../data").simplify_path()]:
		var dirs: Array[String] = [root_dir]
		while not dirs.is_empty():
			var at: String = dirs.pop_back()
			for d: String in DirAccess.get_directories_at(at):
				dirs.append(at.path_join(d))
			for f: String in DirAccess.get_files_at(at):
				if f.ends_with(".json"):
					var t := FileAccess.get_file_as_string(at.path_join(f))
					if t.contains("[@interact]"):
						_gather(JSON.parse_string(t), all)
	var out := all.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	return out


func _wrong(words: String) -> String:
	var r := v.hud.ambient_panel_rects()
	var p: Rect2 = r.get("context_prompt", Rect2())
	var lbl: Label = v.hud._prompt_lbl
	if not p.has_area():
		return "not there"
	if not Rect2(Vector2.ZERO, Vector2(h.CANVAS)).grow(0.5).encloses(p):
		return "off the picture %s" % p
	for other: String in ["vitals_cluster", "weapon_strip"]:
		if r.has(other) and (r[other] as Rect2).grow(-1.0).intersects(p):
			return "over the %s %s %s" % [other, r[other], p]
	if lbl.get_visible_line_count() < lbl.get_line_count() or lbl.get_line_count() * lbl.get_line_height() > lbl.size.y + 2.0:
		return "words lost: %d of %d rows" % [lbl.get_visible_line_count(), lbl.get_line_count()]
	return "" if lbl.text.ends_with(words.right(12)) else "other words"


func _go() -> void:
	h = Host.new(self)
	v = await h.open_valley("prompt_fits")
	ValleyTalk.of(v).close()
	v.hud_orchestrator.close_interaction_card()
	v.hud_orchestrator.close_screens()
	var all := longest()
	h.ok(all.size() > 60, "the tables have %d texts of the use key, the longest of %d letters" % [all.size(), (all[0] as String).length() if not all.is_empty() else 0])
	var rows: Array = [SEEN] + all.slice(0, MOST)
	v.set_process(false)                         # HARNESS: nobody else asks for the prompt meanwhile
	v.set_physics_process(false)
	for row: Array in [[1.0, Vector2i(1600, 900)], [1.75, Vector2i(1600, 900)], [1.0, Vector2i(AccessibilityLive.smallest_canvas(1.75))], [1.75, Vector2i(AccessibilityLive.smallest_canvas(1.75))]]:
		await h.set_row(row[0], row[1])
		v.hud.forget_toasts()
		v.sync_modal_input_state(true)
		await h.settle(3)
		var low_row: Dictionary = v.hud.ambient_panel_rects()
		h.ok(not (low_row["vitals_cluster"] as Rect2).grow(-1.0).intersects(low_row["weapon_strip"]) and Rect2(Vector2.ZERO, Vector2(h.CANVAS)).encloses(low_row["weapon_strip"]),
			"PF7 %.2f %s: the quick bar stands beside the health bars (%s %s)" % [row[0], row[1], low_row["vitals_cluster"], low_row["weapon_strip"]])
		for planted: bool in [false, true]:
			ValleyHUD.planted_one_row = planted
			var bad := []
			var most := 0.0
			for w: String in rows:
				for side: float in [0.0, 0.5, 1.0]:
					v.hud.prompt_side = side
					ValleyHUD._pin(v.hud._prompt_panel, side, 1.0, Vector2.ZERO)
					v.hud.show_prompt(w)
					await h.settle(2)
					var why := _wrong(w)
					most = maxf(most, v.hud._prompt_panel.size.y)
					if why != "":
						bad.append([side, why, w.substr(12, 30)])
			var tag := "%.2f %dx%d" % [row[0], row[1].x, row[1].y]
			h.ok(bad.is_empty() != planted, "%s %s: %d prompts at three sides, the tallest %d%s" % ["PF4 planted" if planted else "PF1", tag, rows.size(), roundi(most), " " + str(bad.slice(0, 4)) if not bad.is_empty() else ""])
		ValleyHUD.planted_one_row = false
		var tag2 := "%.2f %dx%d" % [row[0], row[1].x, row[1].y]
		v.hud.show_prompt("[@interact] Talk to Marta")
		v.hud.show_toast("You take the loaf.")
		await h.settle(4)
		var low: Rect2 = v.hud.ambient_panel_rects().get("action_feedback", Rect2())
		h.ok(v.hud._prompt_lbl.get_line_count() == 1 and (row[0] > 1.0 or row[1].x < 1600 or LayoutT.prompt_over == 0.0), "PF3 %s: a short one is one row (%s)" % [tag2, v.hud.ambient_panel_rects().get("context_prompt")])
		v.hud.show_prompt(SEEN)
		await h.settle(4)
		var r := v.hud.ambient_panel_rects()
		var up: Rect2 = r.get("action_feedback", Rect2())
		h.ok(up.has_area() and low.has_area() and not up.grow(-1.0).intersects(r["context_prompt"]) and not up.grow(-1.0).intersects(r["compass_ribbon"]), "PF2 %s: the line above it lies clear of it and of the compass (%d up; %s %s %s)" % [tag2, roundi(low.position.y - up.position.y), r["compass_ribbon"], up, r["context_prompt"]])
		v.hud.set_goal("Find work in town: the notice board by the market cross, or ask at the Flagon.")
		await h.settle(4)
		var goal: Control = v.hud._goal_panel
		var meets: bool = goal.get_global_rect().grow(-4.0).intersects(r["context_prompt"]) or goal.get_global_rect().grow(-4.0).intersects(up)
		h.ok(goal.visible and (goal.modulate.a == 0.0) == meets, "PF6 %s: the goal line %s" % [tag2, "would lie over the words and is not drawn" if meets else "stands clear"])
		var tc: Control = v.hud_orchestrator.task_card
		tc.held = func() -> bool: return false
		tc.tell("The Dry Mill", "Osric the miller has had no water since the steward shut the sluice. He asks you to speak for him.", "Speak to the lord's steward about the sluice.", &"begun")
		for _i in 90:
			await process_frame
			if not tc.current().is_empty():
				break
		await h.settle(4)
		var cuts: bool = tc.panel.get_global_rect().intersects(v.hud._prompt_panel.get_global_rect())
		h.ok(not tc.current().is_empty() and (v.hud._prompt_panel.modulate.a == 0.0) == cuts, "PF5 %s: the journal's card is up, %s" % [tag2, "it would cut the prompt, which is not drawn" if cuts else "the prompt stands clear of it"])
		tc.forget()
		await h.settle(3)
		h.ok(v.hud._prompt_panel.modulate.a == 1.0 and v.hud._prompt_panel.visible, "PF5 %s: the card is gone, the prompt is back" % tag2)
		v.hud.show_prompt("")
		await h.settle(3)
		h.ok(LayoutT.prompt_over == 0.0, "PF2 %s: and comes down again" % tag2)
		v.hud.forget_toasts()
		await h.settle(3)
		h.ok(goal.modulate.a == 1.0 and goal.visible, "PF6 %s: and the goal line is there" % tag2)
	quit(await h.finish("PROMPT_FITS_SUMMARY"))
