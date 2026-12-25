extends SceneTree
## A notice is read whole or not at all: no line of it is cut, however long it is and however many come at once.
##   WN1  a long notice shows every word, at both text sizes, and stands as long as it takes to read
##   WN2  three long ones at once: the newest whole, the oldest gone whole, never more than TOAST_LINES written lines
##   WN3  three short ones at once all stand
##   godot --headless --path game --script res://ui/tests/test_whole_notices.gd

const U := preload("res://people/tests/t_util.gd")
const LONG := "The reeve has written your name beside the sluice: whoever opens it before the barley is in pays for the field that drowns, and he means to stand by the wheel himself until the last cart has gone up to the granary under its cloth, whatever the miller has to say about his wheel and whoever is sent to ask for it."
const OTHER := "Marta Quillfeather says the hayloft over the stable is dry, the ladder is sound, and nobody has asked for it since the drovers went home."

var u: Object


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	u = U.new("whole_notices")
	root.size = Vector2i(1280, 720)
	for size: float in [1.0, 1.5]:
		var hud := ValleyHUD.new()
		root.add_child(hud)
		await process_frame
		hud.call(&"set_text_scale", size)
		await process_frame
		var lbl := hud.get(&"_status_toast_lbl") as Label
		var whole := func() -> bool: return lbl.get_visible_line_count() == lbl.get_line_count() and lbl.max_lines_visible < 0 and lbl.size.y + 1.0 >= lbl.get_minimum_size().y
		hud.show_toast(LONG)
		await process_frame
		await process_frame
		u.check(lbl.text == LONG and whole.call() and lbl.get_line_count() > 3, "WN1 %.1f: every word of a long notice" % size, [lbl.get_line_count(), lbl.get_visible_line_count()])
		u.check(float(hud.get(&"_status_toast_timer")) > 9.0, "WN1 %.1f: and time to read it" % size, hud.get(&"_status_toast_timer"))
		hud.show_toast(OTHER)
		hud.show_toast(LONG + " He said so twice.")
		await process_frame
		await process_frame
		var up := lbl.text.split("\n")
		u.check(up[0].ends_with("twice.") and Array(up).all(func(t: String) -> bool: return t in [LONG, OTHER, up[0]]) and up.size() < 3 and whole.call(),
			"WN2 %.1f: of three long ones the newest is whole and the oldest gone whole" % size, [up.size(), lbl.get_line_count()])
		u.check(up.size() == 1 or lbl.get_line_count() <= ValleyHUD.TOAST_LINES, "WN2 %.1f: and no more lines than there is room for" % size, lbl.get_line_count())
		hud.queue_free()
		await process_frame
		var h2 := ValleyHUD.new()
		root.add_child(h2)
		await process_frame
		h2.call(&"set_text_scale", size)
		for t: String in ["The bell rings.", "A cart comes in.", "Rain by evening."]:
			h2.show_toast(t)
		u.check((h2.get(&"_status_toast_lbl") as Label).text.split("\n").size() == 3, "WN3 %.1f: three short ones all stand" % size, (h2.get(&"_status_toast_lbl") as Label).text)
		h2.queue_free()
		await process_frame
	quit(u.finish())
