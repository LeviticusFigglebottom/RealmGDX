extends SceneTree
## Controls words (cloud T): larger text without cut words, the in-world pages (docs/cloud/t/CONTROLS_WORDS.md). The
## player's text size and the canvas are each row of AccessibilityLive.SMALLEST_CANVAS in turn, the smallest canvas the
## interface scale may leave at that text size (docs/cloud/t/UI_SCALE.md); TextFitHost holds the screen.
## In the real LivingValley, pad events only:
##
##   TC   the canvas is really the size meant, checked again with every page open; planted fault: the headless root window
##   TW1  the pause menu (Start): no cut words
##   TW2  the hub (Back), every tab stepped with RB, and every tab row and section of its own a page carries: none
##   TW3  the Chronicle Book (Back then X), every chapter (RB), and the Worldline (Back then Y): none
##   TW4  with the rows wrapped at that size, the d-pad still reaches every control of every hub page, the Chronicle
##        Book and the pause menu, and presses no page into a dead end
## The audit itself carries its planted faults in test_text_fit_largest (TF3).
##   godot --headless --path game --script res://tests/ui/test_text_fit_in_world.gd   (exit = failures)

const Host := preload("res://tests/ui/text_fit_host.gd")

var h: Host


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## A hub page's own tabs (Button node -> pressed): each is opened by its button, as a click or A does.
func _own_tabs(tag: String, scr: Control, win: Control) -> void:
	for prop: StringName in [&"_tab_buttons", &"_chapter_buttons", &"_filter_buttons", &"_cat_buttons"]:
		var held: Variant = scr.get(prop)
		var btns: Array = (held as Dictionary).values() if held is Dictionary else (held as Array if held is Array else [])
		for i in btns.size():
			# Read again: a page may build its buttons anew when one is pressed.
			held = scr.get(prop)
			var now: Array = (held as Dictionary).values() if held is Dictionary else held as Array
			var b := now[i] as Button if i < now.size() else null
			if b == null or b.disabled or not b.is_visible_in_tree():
				continue
			var nm := String(b.name)
			b.pressed.emit()
			await h.fit("%s / %s" % [tag, nm], win)


## Every control on the page is reached from where focus lands, by the d-pad (or the right stick, then the d-pad).
func _reach(tag: String, screen: Control, walk_root: Control = null) -> void:
	if OS.get_environment("TEXT_FIT_QUICK") != "":
		return                                # a measuring run wants the words only
	var r: Dictionary = await Host.Reach.reach(screen, h.vp, {"Close": "B closes the window"}, walk_root)
	var un: Array = r["unreachable"]
	h.ok(r["start"] != null and un.is_empty(), h.row_tag + "%s: %d controls at text %.2f, all reached by the pad%s" % [tag, (r["interactive"] as Array).size(), h.TEXT_MAX,
		(" UNREACHABLE: " + String(r["unreachable_names"])) if not un.is_empty() else ""])


func _run() -> void:
	print("=== test_text_fit_in_world ===")
	h = Host.new(self)
	await h.check_canvas()
	await h.open_valley("words_text_fit_world")
	# Every row of the interface scale's limit, in one journey, as a player turns the text size up.
	for row: Dictionary in Host.rows():
		await h.set_row(float(row["text"]), row["canvas"])
		h.row_tag = "%.2f %dx%d " % [h.TEXT_MAX, h.CANVAS.x, h.CANVAS.y]
		await _walk()
	quit(await h.finish("TEXT_FIT_IN_WORLD_SUMMARY"))


func _walk() -> void:
	var lv := h.valley
	await h.pad(JOY_BUTTON_START)
	await h.fit("TW1 pause menu", lv.pause_menu.get("_panel") as Control)
	await _reach("TW4 pause menu", lv.pause_menu.get("_panel") as Control)
	await h.pad(JOY_BUTTON_B)

	var host := lv.hud_orchestrator.screens_host
	await h.pad(JOY_BUTTON_BACK)
	if not h.ok(host.is_open(), "TW2 Back opens the hub"):
		return
	var order: Array[StringName] = host.get_tab_order()
	var seen := {}
	for _i in order.size() + 1:
		var sid := host.active_screen_id()
		if seen.has(sid):
			break
		seen[sid] = true
		var win := host.get("_win") as Control
		await h.fit("TW2 hub / %s" % sid, win)
		await _reach("TW4 hub / %s" % sid, host.get_screen(sid), win)
		await _own_tabs("TW2 hub / %s" % sid, host.get_screen(sid), win)
		await h.pad(JOY_BUTTON_RIGHT_SHOULDER)
	h.ok(seen.size() == order.size(), "TW2 every hub page was walked (%d of %d)" % [seen.size(), order.size()])
	await h.pad(JOY_BUTTON_B)

	await h.pad(JOY_BUTTON_BACK)
	await h.pad(JOY_BUTTON_X)
	var hud := lv.hud
	await _reach("TW4 Chronicle Book", hud._book_modal)
	for i in ChronicleBook.CHAPTER_KEYS.size():
		await h.fit("TW3 Chronicle Book / %d" % (i + 1), hud._book_modal)
		await h.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await h.pad(JOY_BUTTON_B)
	await h.pad(JOY_BUTTON_BACK)
	await h.pad(JOY_BUTTON_Y)
	await h.fit("TW3 Worldline", hud._ledger_modal)
	await h.pad(JOY_BUTTON_B)
