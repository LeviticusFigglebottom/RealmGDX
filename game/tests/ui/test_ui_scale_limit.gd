extends SceneTree
## The Interface Scale is limited by the canvas, never silently (docs/cloud/t/UI_SCALE.md). The Title runs in a real
## Window node with a size of its own (a headless root has none), with the project's own stretch, and Settings is
## worked by key presses.
##
##   UL1  the limit table: smallest text first, larger text never needs less room, a text size between two rows takes
##        the larger one's
##   UL2  Interface Scale stepped to 200% by keys at the largest text: the window shows the largest scale that fits,
##        Settings says so in plain words beside the slider, the choice is saved as 200%
##   UL3  the window at five sizes up to 3840x2160 and back: the canvas is never under the table's, the choice stays
##   UL4  a window whose canvas does follow its size (no stretch): the choice returns when the window is large enough
##        and the notice goes; made small again both are back
##   UL5  the text size, by keys in Settings, moves the limit and the notice at once, both ways
##   UL6  the notice says only what is true: no smaller text offered at the smallest row, no larger window in full screen
##   UL7  a second player's choice is not touched
##   UL8  planted: a scale put on the window without the limit is caught by the canvas probe; so is a window that
##        does not follow its size
##   godot --headless --path game --script res://tests/ui/test_ui_scale_limit.gd   (exit = failures)

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const Live := preload("res://polish/accessibility_live.gd")
const PLANTED_TABLE: Array[Dictionary] = [{"text": 1.0, "canvas": Vector2(1066, 600)}, {"text": 1.75, "canvas": Vector2(1280, 720)}]
const SCALE := "display.ui_scale"
const TEXT := "accessibility.text_size"

var _passed := 0
var _failed := 0
var w: Window = null
var menu: MainMenu = null
var sw: Control = null
var prefs: ClientPrefsStore = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _frames(n := 3) -> void:
	for _i in n:
		await process_frame


## A key pressed and let go in the window, by the binding token.
func _key(tok: String) -> void:
	for down: bool in [true, false]:
		var e := InputBinder.key_token_to_event(tok) as InputEventKey
		e.pressed = down
		w.push_input(e)
	await _frames(1)


func _size(s: Vector2i) -> void:
	w.size = s
	await _frames(3)


func _canvas() -> Vector2:
	return w.get_visible_rect().size


## The probe: "" when the window's canvas has the room the pages need at the player's text size.
func _too_small() -> String:
	var need := Live.smallest_canvas(Live.text_size(prefs, 0))
	var have := _canvas()
	return "" if have.x >= need.x - 1.0 and have.y >= need.y - 1.0 else "canvas %s is under %s" % [str(have), str(need)]


func _slider(key: String) -> HSlider:
	return sw.find_child("PrefRow_" + key.replace(".", "_"), true, false).find_child("Slider", true, false) as HSlider


## Settings to the row's tab by its key, then the arrows until the slider stands at `to`.
func _set_by_keys(key: String, to: float) -> void:
	var tab := String(sw.call(&"tab_for_pref", key))
	for _i in 6:
		if String(sw.call(&"active_tab")) == tab:
			break
		await _key("KEY_BRACKETRIGHT")
	var sl := _slider(key)
	sl.grab_focus()
	for _i in 60:
		if absf(sl.value - to) < 0.01:
			break
		await _key("KEY_RIGHT" if to > sl.value else "KEY_LEFT")
	await _frames(3)


func _notice() -> String:
	return String(sw.call(&"scale_notice_text"))


func _saved(slot: int) -> float:
	var disk := ClientPrefsStore.new(true, "", menu.prefs_dir)
	disk.load_slot(slot)
	return float(disk.get_pref(slot, SCALE))


func _table() -> void:
	var bad: PackedStringArray = []
	var rows: Array[Dictionary] = Live.SMALLEST_CANVAS
	for i in range(1, rows.size()):
		var a: Vector2 = rows[i - 1]["canvas"]
		var b: Vector2 = rows[i]["canvas"]
		if float(rows[i]["text"]) <= float(rows[i - 1]["text"]) or b.x < a.x or b.y < a.y:
			bad.append("row %d" % i)
		var between := (float(rows[i]["text"]) + float(rows[i - 1]["text"])) * 0.5
		if Live.smallest_canvas(between) != b:
			bad.append("text %.2f takes %s" % [between, str(Live.smallest_canvas(between))])
	_ok(rows.size() >= 2 and bad.is_empty() and is_equal_approx(float(rows[-1]["text"]), 1.75),
		"UL1 the table runs from small text to the largest offered, and rounds a text size up (%s)" % ", ".join(bad))


func _run() -> void:
	print("=== test_ui_scale_limit ===")
	_table()
	root.gui_embed_subwindows = true
	w = Window.new()
	w.size = Vector2i(1600, 900)
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT
	w.content_scale_size = Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width")), int(ProjectSettings.get_setting("display/window/size/viewport_height")))
	root.add_child(w)
	_ok(String(ProjectSettings.get_setting("display/window/stretch/mode")) == "canvas_items"
		and String(ProjectSettings.get_setting("display/window/stretch/aspect")) == "keep_height", "the window has the project's own stretch")
	var tmp := OS.get_user_data_dir().path_join("ui_scale_limit")
	DirAccess.make_dir_recursive_absolute(tmp)
	for f: String in DirAccess.get_files_at(tmp):
		DirAccess.remove_absolute(tmp.path_join(f))
	menu = MainMenuT.new()
	menu.saves_root = tmp
	menu.prefs_dir = tmp
	w.add_child(menu)
	await _frames(4)
	prefs = menu.prefs_store
	menu.show_screen("settings")
	await _frames(4)
	sw = menu.settings_window()
	_ok(is_equal_approx(w.content_scale_factor, 1.0) and _notice() == "", "at first the scale is 100% and there is no notice")

	# The limit follows the text size: shown with a table that has two different rows (today's shipped rows are equal).
	Live.table = PLANTED_TABLE
	# UL2
	await _set_by_keys(TEXT, 1.75)
	await _set_by_keys(SCALE, 2.0)
	var top := Live.largest_scale(Vector2(1600, 900), 1.75)
	_ok(is_equal_approx(float(prefs.get_pref(0, SCALE)), 2.0) and is_equal_approx(w.content_scale_factor, top) and top < 2.0 and _too_small() == "",
		"UL2 200%% chosen at the largest text: shown at %.2f, canvas %s %s" % [w.content_scale_factor, str(_canvas()), _too_small()])
	var row := sw.find_child("PrefRow_display_ui_scale", true, false) as Control
	var note := sw.find_child("ScaleNotice", true, false) as Control
	_ok(note != null and note.is_visible_in_tree() and row.is_ancestor_of(note) and _notice().begins_with("Shown at %d%%: at 200%%" % roundi(top * 100.0)),
		"UL2 the reason is beside the slider: '%s'" % _notice())
	var val := row.find_child("Value", true, false) as Label
	_ok(val.text == "200%", "UL2 the slider still shows the player's own choice (%s)" % val.text)
	await create_timer(0.9).timeout
	_ok(is_equal_approx(_saved(0), 2.0), "UL2 the choice is saved as 200%% (%.2f)" % _saved(0))

	# UL3
	var bad: PackedStringArray = []
	for s: Vector2i in [Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(3440, 1440), Vector2i(1600, 900)]:
		await _size(s)
		print("    window %s: shown %.2f, canvas %s" % [str(s), w.content_scale_factor, str(_canvas())])
		if _too_small() != "" or _notice() == "" or not is_equal_approx(float(prefs.get_pref(0, SCALE)), 2.0):
			bad.append("%s %s" % [str(s), _too_small()])
	_ok(bad.is_empty(), "UL3 at every window size the canvas has the room, the choice stays 200%% and the notice stands (%s)" % ", ".join(bad))

	# UL4: without the stretch the canvas is the window itself, so its size decides.
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _size(Vector2i(1602, 902))
	var small := w.content_scale_factor
	var small_note := _notice()
	await _size(Vector2i(2560, 1440))
	var big := w.content_scale_factor
	var big_note := _notice()
	await _size(Vector2i(1600, 900))
	_ok(is_equal_approx(small, top) and small_note != "" and is_equal_approx(big, 2.0) and big_note == ""
		and is_equal_approx(w.content_scale_factor, top) and _notice() != "",
		"UL4 room for the choice brings it back, less room takes it away (%.2f, %.2f, %.2f; notice at the large size '%s')" % [small, big, w.content_scale_factor, big_note])
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await _size(Vector2i(1602, 902))
	await _size(Vector2i(1600, 900))

	# UL5
	var offered := _notice().contains("With Text Size at 100%")
	await _set_by_keys(TEXT, 1.0)
	var top_small := Live.largest_scale(Vector2(1600, 900), 1.0)
	_ok(offered and top_small > top and is_equal_approx(w.content_scale_factor, top_small) and _too_small() == "",
		"UL5 smaller text, as the notice offered, allows more at once: %.2f, canvas %s" % [w.content_scale_factor, str(_canvas())])
	_ok(_notice().begins_with("Shown at %d%%" % roundi(top_small * 100.0)) and not _notice().contains("With Text Size")
		and _notice().contains("turn up Text Size") and _notice().contains("175%"),
		"UL6 at the smallest row no smaller text is offered, and larger text is named as the way to larger words: '%s'" % _notice())
	w.mode = Window.MODE_FULLSCREEN
	var full := Live.scale_notice(sw, prefs, 0)
	w.mode = Window.MODE_WINDOWED
	await _size(Vector2i(1602, 902))
	await _size(Vector2i(1600, 900))
	_ok(full != "" and not full.contains("larger window") and _notice().contains("larger window"), "UL6 full screen is not told of a larger window ('%s')" % full)
	await _set_by_keys(TEXT, 1.75)
	_ok(is_equal_approx(w.content_scale_factor, top) and _notice().contains("%d%%" % roundi(top * 100.0)), "UL5 larger text again: back at %.2f" % w.content_scale_factor)
	await _set_by_keys(SCALE, top)
	_ok(_notice() == "" and is_equal_approx(w.content_scale_factor, top), "UL5 a choice that fits has no notice")
	await _set_by_keys(SCALE, 2.0)

	# UL6: with the shipped table the notice offers smaller text only if that table has more room for it.
	Live.table = Live.SMALLEST_CANVAS
	await _set_by_keys(TEXT, 1.7)
	await _set_by_keys(TEXT, 1.75)
	var more := Live.largest_scale(Vector2(1600, 900), 1.0) > Live.largest_scale(Vector2(1600, 900), 1.75)
	_ok(_too_small() == "" and _notice().contains("With Text Size") == more, "UL6 the shipped table: smaller text is offered only when it helps (%s): '%s'" % [str(more), _notice()])

	# UL7
	_ok(is_equal_approx(float(prefs.get_pref(1, SCALE)), 1.0) and not FileAccess.file_exists(prefs.slot_prefs_path(1)), "UL7 slot 1's scale is its own")

	# UL8
	Live.set_window_scale(menu, 2.0)
	await _frames(2)
	_ok(_too_small() != "", "UL8 planted: the scale put on without the limit is caught (%s)" % _too_small())
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await _size(Vector2i(2560, 1440))
	var fits := _too_small()
	await _size(Vector2i(1600, 900))          # nothing works the limit out again: set_window_scale forgot the player
	_ok(fits == "" and _too_small() != "", "UL8 planted: a window that does not follow its size is caught (%s)" % _too_small())

	menu.queue_free()
	await _frames(3)
	w.queue_free()
	await _frames(2)
	print("UI_SCALE_LIMIT_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)
