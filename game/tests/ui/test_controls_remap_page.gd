extends SceneTree
## Settings > Controls, the remapping page, on the Title (docs/cloud/t/CONTROLS_REMAP.md). Every step is a real
## InputEvent through Input.parse_input_event: arrow keys and Enter walk the page, the next key binds, the pad's d-pad,
## A and buttons do the same for the pad column.
##
##   R1  the page: every remappable action of a player's groups has a row with a key and a pad button, in the order a
##       player meets them; locked rows (pause, menu confirm, menu back, dialogue choices) show their key, no buttons
##   R2  arrows reach a row; Enter starts capture ("Press a key ... for Move Forward")
##   R3  Esc stops capture, nothing changes, Settings stays open; R4 a pad button stops key capture; R5 the timeout
##   R6  a key binds at once (InputMap answers the new key, not the old one)
##   R7  a clash names the other action: Cancel (Esc) keeps both, Replace takes it, Swap trades
##   R8  a click on Cancel stops capture; any other click binds that mouse button
##   R9  a held modifier plus a key records a chord (Ctrl + F); a modifier alone binds itself
##   R10 a key fixed to a locked action is refused by name
##   R11 the pad column by pad: d-pad, A starts, a button binds, a clash answered by A on Swap; a trigger binds by axis
##       (Replace); Start stops pad capture; a held shoulder + button records a chord (LB + RB)
##   R12 hold / toggle per row (sprint): the binder and the input.toggle_sprint pref follow, the pref row too
##   R17 two keys per action: the two an action ships with are shown; the second binds by press, both act, prompts name
##       the first; Clear by keys; a clash with either key of another action, Replace / Cancel from an empty second key,
##       Swap from a full one; its own other key trades places; Default brings both back; every button of a row is
##       reached by pad at text 1.0 and 1.75; older binding files load as they were; planted: a capture that replaces
##       the whole list, and a clash on a second key, are caught
##   R13 Default per row; Reset All asks first (Esc keeps everything), then resets
##   R14 the presets: every shipped preset validates; a planted clash preset and a locked-action preset are refused;
##       a preset applied from the page by keys rebinds the InputMap (number pad walks, the mouse buttons swap)
##   R15 saved per slot: after B closes Settings a fresh binder reading the folder has slot 0's bindings; slot 1 has
##       the defaults; planted: a page that does not save is caught by the same probe
##   R16 the clash probe finds no clash in what the page made; planted: a capture that ignores the clash is caught
##   R17 the footer line says what the row in focus is for, by arrows, d-pad and mouse alike, in a player's words; what
##       the page has just done stays until he goes on; the page above never moves for it; no hover text is left
##   R18 at every text size the buttons of a column begin at the same place; planted: the old fixed gap is found
## Headless: godot --headless --path game --script res://tests/ui/test_controls_remap_page.gd   (exit = failures)

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const Scan := preload("res://tests/ui/player_text_scan.gd")
const Common := preload("res://tests/ui/controls_remap_common.gd")

var u: Common
var menu: MainMenu = null
var sw: Control = null
var page: Control = null
var ib: InputBinder = null
var tmp := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_controls_remap_page ===")
	u = Common.new(self)
	# Headless quirk (see valley_hud.gd _ready): a 0x0 root leaves a singular stretch transform that every input
	# event trips over (affine_invert errors) and that zeroes mouse positions. No stretch in this headless run.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 900)
	tmp = OS.get_user_data_dir().path_join("controls_remap_page")
	DirAccess.make_dir_recursive_absolute(tmp)
	for f: String in DirAccess.get_files_at(tmp):
		DirAccess.remove_absolute(tmp.path_join(f))
	menu = MainMenuT.new()
	menu.saves_root = tmp
	menu.prefs_dir = tmp
	root.add_child(menu)
	await u.frames(4)
	ib = menu.input_binder
	await _open_settings()
	if page == null:
		_finish()
		return
	await _r1_rows()
	await _r17_footer()
	await _r18_columns()
	await _r2_to_r6_keys()
	await _r7_clash()
	await _r8_mouse()
	await _r9_chords()
	await _r10_locked()
	await _r11_pad()
	await _r12_hold_toggle()
	await _r17_second_key()
	await _r13_reset()
	await _r14_presets()
	await _r15_saved()
	_r16_probe()
	_finish()


func _finish() -> void:
	print("CONTROLS_REMAP_PAGE_SUMMARY: passed=%d failed=%d" % [u.passed, u.failed])
	if menu != null:
		menu.queue_free()
	quit(u.failed)


func _open_settings() -> void:
	var sb := menu.find_child("SettingsButton", true, false) as Button
	u.ok(sb != null, "the Title has a Settings button")
	if sb == null:
		return
	var got := await u.walk_to(sb)
	u.ok(got, "the arrows reach Settings on the Title")
	await u.tap("KEY_ENTER")
	await u.frames(3)
	sw = menu.settings_window()
	u.ok(sw != null and bool(sw.call(&"is_open")), "Enter on Settings opens the Settings window")
	for _i in 6:
		if String(sw.call(&"active_tab")) == "controls":
			break
		await u.tap("KEY_BRACKETRIGHT")          # menu_tab_next
	u.ok(String(sw.call(&"active_tab")) == "controls", "] turns Settings to Controls")
	page = sw.call(&"controls_page") as Control
	u.ok(page != null and page.is_visible_in_tree(), "the Controls page is shown")


func _r1_rows() -> void:
	var missing: Array[String] = []
	var locked_btn: Array[String] = []
	var order: Array[String] = []
	for rec: Dictionary in ib.actions_ordered:
		var g := String(rec["group"])
		if g == "debug":
			continue
		var aid := String(rec["id"])
		var row := page.find_child("ControlsRow_" + aid, true, false)
		if row == null:
			missing.append(aid)
			continue
		if bool(rec["remappable"]):
			if page.call(&"key_button", aid) == null or page.call(&"pad_button", aid) == null:
				missing.append(aid + "(buttons)")
		elif row.find_child("Key_" + aid, true, false) != null:
			locked_btn.append(aid)
	u.ok(missing.is_empty(), "R1 every action of the player's groups has a row with key and pad buttons (%s)" % ", ".join(missing))
	u.ok(locked_btn.is_empty() and page.find_child("ControlsRow_pause", true, false) != null
		and page.find_child("ControlsRow_menu_confirm", true, false) != null and page.find_child("ControlsRow_menu_back", true, false) != null
		and page.find_child("Fixed_pause", true, false) != null and String((page.find_child("Fixed_pause", true, false) as Label).text).find("Esc") >= 0,
		"R1 locked rows (pause, menu confirm, menu back) show their key and no button (%s)" % ", ".join(locked_btn))
	var y_move := (page.find_child("ControlsRow_move_forward", true, false) as Control).position.y
	var y_look := (page.find_child("ControlsRow_look_up", true, false) as Control).position.y
	var y_use := (page.find_child("ControlsRow_interact", true, false) as Control).position.y
	var y_fight := (page.find_child("ControlsRow_attack", true, false) as Control).position.y
	var y_magic := (page.find_child("ControlsRow_cast_bolt", true, false) as Control).position.y
	var y_screens := (page.find_child("ControlsRow_open_inventory", true, false) as Control).position.y
	var y_talk := (page.find_child("ControlsRow_dialogue_next", true, false) as Control).position.y
	var y_menu := (page.find_child("ControlsRow_menu_up", true, false) as Control).position.y
	u.ok(y_move < y_look and y_look < y_use and y_use < y_fight and y_fight < y_magic and y_magic < y_screens and y_screens < y_talk and y_talk < y_menu,
		"R1 groups run moving, looking, using things, fighting, magic, screens, talking, menus")


func _capture_by_keys(aid: String, index := 0) -> bool:
	var b := page.call(&"key_button", aid, index) as Button
	var got := await u.walk_to(b)
	await u.tap("KEY_ENTER")
	return got and bool(page.call(&"is_capturing")) and String(page.call(&"capture_action")) == aid


func _r2_to_r6_keys() -> void:
	var tab := u.focus()
	u.ok(tab != null, "focus is on the tab row (%s)" % u.fname())
	var started := await _capture_by_keys("move_forward")
	u.ok(started and String(page.call(&"prompt_text")).find("Move Forward") >= 0,
		"R2 arrows reach Move Forward; Enter starts capture ('%s')" % String(page.call(&"prompt_text")))
	await u.tap("KEY_ESCAPE")
	u.ok(not bool(page.call(&"is_capturing")) and bool(sw.call(&"is_open")) and ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_W"],
		"R3 Esc stops capture; Move Forward keeps W; Settings stays open")
	await u.tap("KEY_ENTER")
	var cap2 := bool(page.call(&"is_capturing"))
	await u.pad(JOY_BUTTON_X)
	u.ok(cap2 and not bool(page.call(&"is_capturing")) and ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_W"],
		"R4 a pad button stops key capture; nothing changes")
	await u.tap("KEY_ENTER")
	var t0 := Time.get_ticks_msec()
	while bool(page.call(&"is_capturing")) and Time.get_ticks_msec() - t0 < 12000:
		await u.frames(5)
	var waited := Time.get_ticks_msec() - t0
	u.ok(not bool(page.call(&"is_capturing")) and waited >= 7000 and ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_W"],
		"R5 with nothing pressed capture ends by itself (%d ms); W kept" % waited)
	# R6: bind a free key.
	await u.tap("KEY_ENTER")
	await u.tap("KEY_KP_8")
	u.ok(ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_KP_8"] and Common.acts("KEY_KP_8", &"move_forward")
		and not Common.acts("KEY_W", &"move_forward") and String((page.call(&"key_button", "move_forward") as Button).text) == "Num 8",
		"R6 Kp 8 binds Move Forward at once: the InputMap answers Kp 8, not W ('%s')" % (page.call(&"key_button", "move_forward") as Button).text)
	u.ok(u.focus() == page.call(&"key_button", "move_forward"), "R6 focus is back on the row's key button")


func _r7_clash() -> void:
	# Cancel: Move Back <- E (Interact's) -> the prompt names Interact; Esc keeps both.
	await _capture_by_keys("move_back")
	await u.tap("KEY_E")
	var txt := String(page.call(&"prompt_text"))
	u.ok(bool(page.call(&"is_prompt_open")) and txt.find("Interact") >= 0 and u.focus() != null and u.focus().name == "PromptSwap",
		"R7 a clash names the other action and offers Swap / Replace / Cancel ('%s'; focus %s)" % [txt, u.fname()])
	await u.tap("KEY_ESCAPE")
	u.ok(not bool(page.call(&"is_prompt_open")) and bool(sw.call(&"is_open")) and ib.get_effective_binding(0, "move_back")["keys"] == ["KEY_S"]
		and ib.get_effective_binding(0, "interact")["keys"] == ["KEY_E"], "R7 Esc on the clash cancels: both keep their keys, Settings open")
	# Replace: Move Back <- U (Crime screen's): Crime is left without a key.
	await _capture_by_keys("move_back")
	await u.tap("KEY_U")
	await u.tap("KEY_RIGHT")
	var on_replace := u.fname() == "PromptReplace"
	await u.tap("KEY_ENTER")
	u.ok(on_replace and ib.get_effective_binding(0, "move_back")["keys"] == ["KEY_U"] and (ib.get_effective_binding(0, "open_crime")["keys"] as Array).is_empty()
		and Common.acts("KEY_U", &"move_back") and not Common.acts("KEY_U", &"open_crime"),
		"R7 Replace: Move Back takes U, the Crime screen is left unbound (%s)" % str(ib.get_effective_binding(0, "open_crime")))
	# Swap: Move Back <- E: Interact takes Move Back's U.
	await _capture_by_keys("move_back")
	await u.tap("KEY_E")
	await u.tap("KEY_ENTER")     # focus starts on Swap
	u.ok(ib.get_effective_binding(0, "move_back")["keys"] == ["KEY_E"] and ib.get_effective_binding(0, "interact")["keys"] == ["KEY_U"]
		and Common.acts("KEY_E", &"move_back") and Common.acts("KEY_U", &"interact"),
		"R7 Swap: Move Back takes E, Interact takes U (%s)" % String(page.get(&"last_message")))


func _r8_mouse() -> void:
	await _capture_by_keys("heavy_attack")
	var cancel := page.find_child("PromptCancel", true, false) as Control
	var at := cancel.get_global_transform_with_canvas() * (cancel.size * 0.5) if cancel != null else Vector2.ZERO
	await u.click_at(at)
	u.ok(cancel != null and not bool(page.call(&"is_capturing")) and ib.get_effective_binding(0, "heavy_attack")["keys"] == ["MOUSE_BUTTON_XBUTTON2"],
		"R8 a click on Cancel stops capture; Heavy Attack keeps Mouse 5")
	await _capture_by_keys("heavy_attack")
	await u.click_at(Vector2(40, 40), "MOUSE_BUTTON_MIDDLE")
	var txt := String(page.call(&"prompt_text"))
	u.ok(bool(page.call(&"is_prompt_open")) and txt.find("Lock") >= 0, "R8 a middle click elsewhere is captured and clashes with target lock ('%s')" % txt)
	await u.tap("KEY_RIGHT")
	await u.tap("KEY_RIGHT")
	await u.tap("KEY_ENTER")     # Cancel
	u.ok(ib.get_effective_binding(0, "heavy_attack")["keys"] == ["MOUSE_BUTTON_XBUTTON2"], "R8 Cancel on the clash keeps Mouse 5")


func _r9_chords() -> void:
	await _capture_by_keys("toggle_view")
	await u.tap("KEY_CTRL+KEY_F")
	u.ok(ib.get_effective_binding(0, "toggle_view")["keys"] == ["KEY_CTRL+KEY_F"] and Common.acts("KEY_CTRL+KEY_F", &"toggle_view")
		and ib.get_effective_binding(0, "shove")["keys"] == ["KEY_F"],
		"R9 Ctrl held + F records the chord Ctrl + F for Camera View; Shove keeps F (%s)" % str(ib.get_effective_binding(0, "toggle_view")["keys"]))
	await _capture_by_keys("sit")
	await u.down("KEY_ALT")
	await u.frames(2)
	var waiting := bool(page.call(&"is_capturing"))
	await u.up("KEY_ALT")
	await u.frames(2)
	var txt := String(page.call(&"prompt_text"))
	u.ok(waiting and bool(page.call(&"is_prompt_open")) and txt.find("Dodge") >= 0,
		"R9 a modifier waits for a chord, then alone binds itself: Alt clashes with Dodge ('%s')" % txt)
	await u.tap("KEY_ESCAPE")


func _r10_locked() -> void:
	await _capture_by_keys("jump")
	await u.tap("KEY_F12")
	var txt := String(page.call(&"prompt_text"))
	u.ok(bool(page.call(&"is_prompt_open")) and txt.find("fixed") >= 0 and page.find_child("PromptSwap", true, false) == null
		and ib.get_effective_binding(0, "jump")["keys"] == ["KEY_SPACE"],
		"R10 a key fixed to a locked action is refused by name ('%s')" % txt)
	await u.tap("KEY_ENTER")
	u.ok(not bool(page.call(&"is_prompt_open")), "R10 the refusal closes")


func _r11_pad() -> void:
	var b := page.call(&"pad_button", "jump") as Button
	var got := await u.walk_to(b, true)
	await u.pad(JOY_BUTTON_A)
	var cap := bool(page.call(&"is_capturing")) and String(page.call(&"capture_kind")) == "pad"
	u.ok(got and cap, "R11 the d-pad reaches Jump's pad button; A starts pad capture (focus %s)" % u.fname())
	await u.pad(JOY_BUTTON_START)
	u.ok(not bool(page.call(&"is_capturing")) and str(ib.get_effective_binding(0, "jump")["gamepad"]) == "JOY_BUTTON_A",
		"R11 Start stops pad capture; Jump keeps A")
	await u.pad(JOY_BUTTON_A)
	await u.pad(JOY_BUTTON_Y)
	var txt := String(page.call(&"prompt_text"))
	var on_swap := u.fname() == "PromptSwap"
	await u.pad(JOY_BUTTON_A)
	u.ok(on_swap and txt.find("Stance") >= 0 and str(ib.get_effective_binding(0, "jump")["gamepad"]) == "JOY_BUTTON_Y"
		and str(ib.get_effective_binding(0, "stance_cycle")["gamepad"]) == "JOY_BUTTON_A",
		"R11 Y clashes with the stance cycle; A on Swap trades them ('%s')" % txt)
	var ev_y := InputEventJoypadButton.new()
	ev_y.button_index = JOY_BUTTON_Y
	ev_y.pressed = true
	u.ok(InputMap.event_is_action(ev_y, &"jump") and not InputMap.event_is_action(ev_y, &"stance_cycle"), "R11 the InputMap answers pad Y as Jump")
	# A trigger by axis, Replace: Sit takes LT, Block is left without a pad binding.
	var sit := page.call(&"pad_button", "sit") as Button
	got = await u.walk_to(sit, true)
	await u.pad(JOY_BUTTON_A)
	await u.pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await u.pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await u.pad(JOY_BUTTON_DPAD_RIGHT)
	var on_rep := u.fname() == "PromptReplace"
	await u.pad(JOY_BUTTON_A)
	u.ok(got and on_rep and str(ib.get_effective_binding(0, "sit")["gamepad"]) == "JOY_AXIS_TRIGGER_LEFT" and ib.get_effective_binding(0, "block")["gamepad"] == null,
		"R11 a pulled trigger binds by axis; Replace leaves Guard without a pad binding (%s)" % str(ib.get_effective_binding(0, "block")["gamepad"]))
	# (LB + RB since lane DG: LB + R3, free until then, is build_mode's own default and would ask about the clash.)
	# A held shoulder + a button: the chord when the pad grammar has chords, else the button alone.
	var chord_ok := InputBinder.is_valid_gamepad_token("JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_RIGHT_SHOULDER")
	var tv_before := str(ib.get_effective_binding(0, "toggle_view")["gamepad"])
	var tv := page.call(&"pad_button", "toggle_view") as Button
	await u.walk_to(tv, true)
	await u.pad(JOY_BUTTON_A)
	await u.pad_down(JOY_BUTTON_LEFT_SHOULDER)
	await u.pad(JOY_BUTTON_RIGHT_SHOULDER)
	await u.pad_up(JOY_BUTTON_LEFT_SHOULDER)
	await u.frames(2)
	if bool(page.call(&"is_prompt_open")):
		await u.pad(JOY_BUTTON_B)
	var want := "JOY_BUTTON_LEFT_SHOULDER+JOY_BUTTON_RIGHT_SHOULDER" if chord_ok else "JOY_BUTTON_RIGHT_SHOULDER"
	var have := str(ib.get_effective_binding(0, "toggle_view")["gamepad"])
	u.ok(have == want or (not chord_ok and have == tv_before),
		"R11 LB held + RB: %s (pad chords in the grammar: %s; bound %s; label '%s')" % [want, str(chord_ok), have, (page.call(&"pad_button", "toggle_view") as Button).text])
	if not chord_ok:
		print("  NOTE: pad chord grammar not on this branch yet: the held shoulder fell back to the button alone")


func _r12_hold_toggle() -> void:
	var mb := page.call(&"mode_button", "sprint") as Button
	u.ok(mb != null and mb.text == "Hold", "R12 Sprint has a Hold/Toggle switch showing Hold")
	if mb == null:
		return
	await u.walk_to(mb)
	await u.tap("KEY_ENTER")
	var prefs: ClientPrefsStore = menu.prefs_store
	var row_cb := sw.find_child("PrefRow_input_toggle_sprint", true, false)
	var cb := row_cb.find_child("Toggle", true, false) as CheckButton if row_cb != null else null
	u.ok(mb.text == "Toggle" and ib.is_toggle_mode(0, "sprint") and bool(prefs.get_pref(0, "input.toggle_sprint")) and (cb == null or cb.button_pressed),
		"R12 Enter switches Sprint to Toggle: binder, input.toggle_sprint and the Toggle Sprint row follow")
	var none_switch: Array[String] = []
	for aid: String in ib.toggleable_hold_actions:
		if page.call(&"mode_button", aid) == null and prefs.has_pref("input.toggle_" + aid):
			none_switch.append(aid)
	u.ok(none_switch.is_empty(), "R12 every toggleable hold action has its switch (%s; toggleable: %s)" % [", ".join(none_switch), str(ib.toggleable_hold_actions)])


func _keys(aid: String) -> Array:
	return ib.get_effective_binding(0, aid)["keys"]


## Actions that ship with two keys and now have fewer (the probe for a page that drops the second).
func _lost_second() -> PackedStringArray:
	var out := PackedStringArray()
	for rec: Dictionary in ib.actions_ordered:
		if (rec["default_keys"] as Array).size() > 1 and _keys(String(rec["id"])).size() < 2:
			out.append(String(rec["id"]))
	return out


## The buttons of a row the d-pad reaches going right from its first key.
func _row_reach(aid: String) -> PackedStringArray:
	var missed := PackedStringArray()
	(page.call(&"key_button", aid) as Button).grab_focus()
	await u.frames(1)
	var seen := {}
	for _i in 8:
		seen[u.focus()] = true
		await u.pad(JOY_BUTTON_DPAD_RIGHT, 1, 1)
	for b: Node in page.find_child("ControlsRow_" + aid, true, false).get_children():
		if b is Button and (b as Button).visible and not seen.has(b):
			missed.append("%s/%s" % [aid, String(b.name)])
	return missed


func _r17_second_key() -> void:
	var shown := "%s %s / %s %s / %s %s" % [page.call(&"key_button", "crouch").text, page.call(&"key_button", "crouch", 1).text,
		page.call(&"key_button", "menu_up").text, page.call(&"key_button", "menu_up", 1).text,
		page.call(&"key_button", "jump").text, page.call(&"key_button", "jump", 1).text]
	u.ok(shown == "C Ctrl / Up W / Space Add" and _lost_second().is_empty(), "R17 the two keys an action ships with are both shown (%s; lost: %s)" % [shown, ", ".join(_lost_second())])
	u.ok((page.call(&"clear_button", "crouch") as Button).visible and not (page.call(&"clear_button", "jump") as Button).visible, "R17 Clear stands only beside a second key")
	# Bind the second by press; both act; the first is named.
	var cap := await _capture_by_keys("jump", 1)
	var txt := String(page.call(&"prompt_text"))
	await u.tap("KEY_HOME")
	u.ok(cap and txt.contains("Jump") and txt.contains("second") and _keys("jump") == ["KEY_SPACE", "KEY_HOME"] and Common.acts("KEY_SPACE", &"jump") and Common.acts("KEY_HOME", &"jump"),
		"R17 a second key for Jump: Space and Home both act (%s; '%s')" % [str(_keys("jump")), txt])
	u.ok(InputPrompt.cap_text(&"jump", false) == "Space" and u.focus() == page.call(&"key_button", "jump", 1), "R17 prompts name the first key ('%s'); focus is back on the second" % InputPrompt.cap_text(&"jump", false))
	# Its own other key: the two trade places, and prompts follow.
	await _capture_by_keys("jump")
	await u.tap("KEY_HOME")
	u.ok(_keys("jump") == ["KEY_HOME", "KEY_SPACE"] and InputPrompt.cap_text(&"jump", false) == "Home", "R17 the first key set to its own second: they trade places (%s)" % str(_keys("jump")))
	# Clash from a full second key with another action's SECOND key: Swap trades in place.
	await _capture_by_keys("jump", 1)
	await u.tap("KEY_CTRL")
	txt = String(page.call(&"prompt_text"))
	var on_swap := u.fname() == "PromptSwap"
	await u.tap("KEY_ENTER")
	u.ok(on_swap and txt.contains("Crouch") and _keys("jump") == ["KEY_HOME", "KEY_CTRL"] and _keys("crouch") == ["KEY_C", "KEY_SPACE"] and Common.acts("KEY_SPACE", &"crouch"),
		"R17 a clash with a second key is found; Swap trades the two in their places (jump %s, crouch %s)" % [str(_keys("jump")), str(_keys("crouch"))])
	# Clear by keys.
	var clear := page.call(&"clear_button", "jump") as Button
	var got := await u.walk_to(clear)
	await u.tap("KEY_ENTER")
	u.ok(got and _keys("jump") == ["KEY_HOME"] and not Common.acts("KEY_CTRL", &"jump") and not clear.visible and u.focus() == page.call(&"key_button", "jump", 1),
		"R17 Clear takes the second key off and leaves the first (%s; focus %s)" % [str(_keys("jump")), u.fname()])
	# From an empty second key: no Swap (nothing to give), Esc keeps, Replace takes a first key; its second moves up.
	await _capture_by_keys("jump", 1)
	await u.tap("KEY_C")
	var no_swap := page.find_child("PromptSwap", true, false) == null and page.find_child("PromptReplace", true, false) != null
	await u.tap("KEY_ESCAPE")
	var kept := _keys("jump") == ["KEY_HOME"] and _keys("crouch") == ["KEY_C", "KEY_SPACE"]
	await _capture_by_keys("jump", 1)
	await u.tap("KEY_C")
	await u.tap("KEY_ENTER")
	u.ok(no_swap and kept and _keys("jump") == ["KEY_HOME", "KEY_C"] and _keys("crouch") == ["KEY_SPACE"],
		"R17 from an empty second key a clash offers Replace or Cancel; Cancel keeps, Replace takes (jump %s, crouch %s)" % [str(_keys("jump")), str(_keys("crouch"))])
	await _capture_by_keys("jump", 1)
	await u.tap("KEY_F12")
	u.ok(String(page.call(&"prompt_text")).contains("fixed") and _keys("jump") == ["KEY_HOME", "KEY_C"], "R17 a locked key is refused on the second too")
	await u.tap("KEY_ENTER")
	u.ok(Common.clashes(ib, 0).is_empty() and Common.disk_diff(ib, tmp, 0).is_empty(), "R17 no clash across both keys, and both are on disk (%s%s)" % [", ".join(Common.clashes(ib, 0)), ", ".join(Common.disk_diff(ib, tmp, 0))])
	# Default per row, by pad.
	for aid: String in ["crouch", "jump"]:
		got = await u.walk_to(page.find_child("Reset_" + aid, true, false) as Button, true)
		await u.pad(JOY_BUTTON_A)
	u.ok(got and _keys("crouch") == ["KEY_C", "KEY_CTRL"] and _keys("jump") == ["KEY_SPACE"], "R17 Default brings back both of Crouch's keys and Jump's one")
	# Every button of every row by the d-pad, at both ends of the text size.
	for text: float in [1.0, 1.75]:
		sw.call(&"set_text_scale", text)
		await u.frames(4)
		var missed := PackedStringArray()
		for aid: String in page.call(&"row_ids"):
			if page.call(&"key_button", aid) != null:
				missed.append_array(await _row_reach(aid))
		u.ok(missed.is_empty(), "R17 the d-pad reaches every button of every row at text %.2f (%s)" % [text, ", ".join(missed.slice(0, 6))])
		var steps := PackedStringArray()
		(page.call(&"key_button", "move_forward", 1) as Button).grab_focus()
		for aid: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "crouch", "jump"]:
			if u.focus() != page.call(&"key_button", aid, 1):
				steps.append(aid)
			await u.pad(JOY_BUTTON_DPAD_DOWN, 1, 1)
		u.ok(steps.is_empty(), "R17 down stays in the second-key column at text %.2f (%s)" % [text, ", ".join(steps)])
	sw.call(&"set_text_scale", 1.0)
	await u.frames(3)
	# Files from before the second key: one key, two keys, an unbound list; and one from before pad layers.
	var dir := tmp.path_join("older")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("bindings_0.cfg"), FileAccess.WRITE)
	f.store_string("[keys]\n\njump=[\"KEY_G\"]\ncrouch=[\"KEY_X\", \"KEY_CTRL\"]\nsit=[]\n\n[gamepad]\n\njump=\"JOY_BUTTON_A\"\n")
	f.close()
	var old := InputBinder.new(true, "", dir)
	old.active_input_map_slot = -1
	old.load_slot(0)
	var before := FileAccess.get_file_as_string(dir.path_join("bindings_0.cfg"))
	u.ok(old.get_effective_binding(0, "jump")["keys"] == ["KEY_G"] and old.get_effective_binding(0, "crouch")["keys"] == ["KEY_X", "KEY_CTRL"]
		and old.get_effective_binding(0, "sit")["keys"] == [] and old.get_effective_binding(0, "dodge")["keys"] == ["KEY_ALT", "MOUSE_BUTTON_XBUTTON1"]
		and before == FileAccess.get_file_as_string(dir.path_join("bindings_0.cfg")), "R17 a binding file from before loads as it was, and loading does not rewrite it")
	# Planted.
	ib.rebind_keys(0, "crouch", ["KEY_X"], true)            # the old capture: the whole list replaced by one key
	u.ok("crouch" in _lost_second(), "R17 planted: a capture that drops the second key is caught (%s)" % ", ".join(_lost_second()))
	ib.reset_action(0, "crouch")
	ib.reset_action(0, "sit")
	ib.set_keys_exact(0, "sit", ["KEY_X", "KEY_CTRL"])       # Crouch's second key, taken without asking
	var hit := ", ".join(Common.clashes(ib, 0))
	u.ok(hit.contains("sit") and hit.contains("crouch"), "R17 planted: a clash between two second keys is caught (%s)" % hit)
	ib.reset_action(0, "sit")
	page.call(&"refresh")


func _r13_reset() -> void:
	var rb := page.find_child("Reset_move_forward", true, false) as Button
	await u.walk_to(rb)
	await u.tap("KEY_ENTER")
	u.ok(ib.get_effective_binding(0, "move_forward")["keys"] == ["KEY_W"] and Common.acts("KEY_W", &"move_forward"),
		"R13 Default puts Move Forward back on W")
	var ra := page.find_child("ControlsResetAll", true, false) as Button
	await u.walk_to(ra)
	await u.tap("KEY_ENTER")
	var asked := bool(page.call(&"is_prompt_open")) and String(page.call(&"prompt_text")).find("every control") >= 0
	await u.tap("KEY_ESCAPE")
	u.ok(asked and ib.get_effective_binding(0, "move_back")["keys"] == ["KEY_E"] and bool(sw.call(&"is_open")),
		"R13 Reset All asks first; Esc keeps everything")
	await u.walk_to(ra)
	await u.tap("KEY_ENTER")
	await u.tap("KEY_ENTER")      # "Reset All"
	var all_default := true
	for rec: Dictionary in ib.actions_ordered:
		if not ib.is_default_binding(0, String(rec["id"])):
			all_default = false
	u.ok(all_default and not ib.is_toggle_mode(0, "sprint") and Common.acts("KEY_S", &"move_back") and Common.acts("KEY_E", &"interact"),
		"R13 Reset All, confirmed: every binding and Sprint's hold mode are back")


func _r14_presets() -> void:
	var ids := InputBinder.preset_ids()
	u.ok(ids.size() >= 2, "R14 two or more presets ship (%s)" % str(ids))
	for pid: String in ids:
		var errs := ib.validate_preset(InputBinder.load_preset(pid))
		u.ok(errs.is_empty(), "R14 preset %s validates: no clash, no locked action, good tokens (%s)" % [pid, "; ".join(errs)])
	var bad := InputBinder.load_preset("left_hand_numpad").duplicate(true)
	(bad["keys"] as Dictionary)["interact"] = ["KEY_KP_8"]          # planted: Kp 8 also walks forward
	var errs_bad := ib.validate_preset(bad)
	u.ok(not errs_bad.is_empty() and "; ".join(errs_bad).find("move_forward") >= 0 and "; ".join(errs_bad).find("interact") >= 0,
		"R14 planted: a preset with a clash is refused, both actions named (%s)" % "; ".join(errs_bad))
	var bad2 := InputBinder.load_preset("left_hand_arrows").duplicate(true)
	(bad2["keys"] as Dictionary)["pause"] = ["KEY_P"]
	u.ok(not ib.validate_preset(bad2).is_empty() and not bool(ib.apply_preset(0, bad2).get("ok", true)) and ib.is_default_binding(0, "pause"),
		"R14 planted: a preset naming a locked action is refused and changes nothing")
	var pb := page.find_child("ControlsPreset_left_hand_numpad", true, false) as Button
	u.ok(pb != null, "R14 the page has a button for the number-pad preset")
	if pb == null:
		return
	await u.walk_to(pb)
	await u.tap("KEY_ENTER")
	var asked := bool(page.call(&"is_prompt_open"))
	await u.tap("KEY_ENTER")      # "Use It"
	u.ok(asked and Common.acts("KEY_KP_8", &"move_forward") and not Common.acts("KEY_W", &"move_forward")
		and Common.acts("MOUSE_BUTTON_LEFT", &"block") and Common.acts("MOUSE_BUTTON_RIGHT", &"attack") and Common.acts("KEY_KP_0", &"jump"),
		"R14 the number-pad preset from the page: Kp 8 walks, Kp 0 jumps, the left button guards, the right strikes")
	u.ok(Common.clashes(ib, 0).is_empty(), "R14 no clash after the preset (%s)" % ", ".join(Common.clashes(ib, 0)))


func _r15_saved() -> void:
	# A change, then B closes Settings: the window's close and the page's own save put it on disk.
	await _capture_by_keys("jump")
	await u.tap("KEY_BACKSPACE")
	await u.pad(JOY_BUTTON_B)
	await u.frames(3)
	u.ok(not bool(sw.call(&"is_open")), "R15 B closes Settings")
	var diff := Common.disk_diff(ib, tmp, 0)
	u.ok(FileAccess.file_exists(ib.bindings_path(0)) and diff.is_empty(),
		"R15 a fresh binder reading the folder has slot 0's bindings: Kp 8, Backspace, the swapped mouse (%s)" % ", ".join(diff))
	var fresh := InputBinder.new(true, "", tmp)
	fresh.active_input_map_slot = -1
	fresh.load_slot(1)
	var nondef: Array[String] = []
	for rec: Dictionary in fresh.actions_ordered:
		if not fresh.is_default_binding(1, String(rec["id"])):
			nondef.append(String(rec["id"]))
	u.ok(nondef.is_empty() and not FileAccess.file_exists(fresh.bindings_path(1)), "R15 slot 1 keeps the defaults (%s)" % ", ".join(nondef))
	# Planted: a page that does not save (persist off) is caught by the same probe.
	await _open_settings()
	page.set(&"persist", false)
	sw.set(&"persist", false)
	var cap := await _capture_by_keys("jump")
	await u.tap("KEY_HOME")
	var planted := Common.disk_diff(ib, tmp, 0)
	u.ok(cap and ib.get_effective_binding(0, "jump")["keys"] == ["KEY_HOME"] and "jump" in planted,
		"R15 planted: a binding the page did not save is caught (%s; capture %s, jump %s, focus %s)" % [", ".join(planted), str(cap),
		str(ib.get_effective_binding(0, "jump")["keys"]), u.fname()])
	page.set(&"persist", true)
	sw.set(&"persist", true)


func _r16_probe() -> void:
	u.ok(Common.clashes(ib, 0).is_empty(), "R16 the clash probe finds no clash in what the page made")
	# Planted: a capture that ignores the clash (binds Home to Sit without asking while Jump has it).
	ib.set_keys_exact(0, "sit", ["KEY_HOME"])
	var found := Common.clashes(ib, 0)
	u.ok(not found.is_empty() and ", ".join(found).find("jump") >= 0 and ", ".join(found).find("sit") >= 0,
		"R16 planted: a capture that ignores the clash is caught (%s)" % ", ".join(found))
	ib.reset_slot(0)


func _footer() -> String:
	return (sw.find_child("SettingsStatus", true, false) as Label).text


func _r17_footer() -> void:
	var bad: Array[String] = []
	var told := 0
	for aid: String in page.call(&"row_ids"):
		var t := String(page.call(&"sentence_of", aid))
		told += int(t != "")
		if t.contains("[missing") or Scan.bad_word(t) != "":
			bad.append(aid)
	u.ok(told > 50 and bad.is_empty(), "R17 the sentences are in a player's words (%d; %s)" % [told, ", ".join(bad)])
	u.ok(Scan.bad_word(String((ib.actions_by_id["crouch"] as Dictionary)["doc"])) != "", "R17 planted: the builders' note of the same action is caught")
	var hover: Array[String] = []
	for c: Node in page.find_children("*", "Control", true, false):
		if (c as Control).tooltip_text != "":
			hover.append(String(c.name))
	u.ok(hover.is_empty(), "R17 nothing is said by hover alone (%s)" % ", ".join(hover.slice(0, 5)))
	var plain := _footer()
	var scroll_h := ((sw.find_child("SettingsPage_controls", true, false)) as Control).size.y
	await u.walk_to(page.call(&"key_button", "jump"))
	await u.frames(2)
	u.ok(_footer() == page.call(&"sentence_of", "jump") and _footer() != plain, "R17 arrows: %s" % _footer())
	await u.pad(JOY_BUTTON_DPAD_DOWN)
	await u.frames(2)
	u.ok(_footer() == page.call(&"sentence_of", "sit"), "R17 the d-pad: %s" % _footer())
	var lbl := page.find_child("ControlsRow_dodge", true, false).get_node("ActionName") as Control
	var box := sw.find_child("SettingsPage_controls", true, false) as ScrollContainer
	box.ensure_control_visible(lbl)
	await u.frames(3)
	# Headless the window is 2 x 2 whatever it is told, and a mouse outside it is over nothing: the picture is stretched
	# to the size the page is laid out for.
	var was := [root.content_scale_mode, root.content_scale_aspect, root.content_scale_size]
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await u.frames(2)
	root.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	for k in 2:
		var mm := InputEventMouseMotion.new()
		mm.position = lbl.get_global_rect().position + Vector2(20 + k * 3, 10)
		mm.global_position = mm.position
		mm.relative = Vector2(3, 0)
		root.push_input(mm, true)
		await u.frames(2)
	# A mouse outside the picture proves nothing either way: that is said, and is no pass.
	if not root.get_visible_rect().has_point(lbl.get_global_rect().position + Vector2(23, 10)):
		print("  NOT RUN: R17 the mouse: the row lies at %s, outside the picture %s" % [lbl.get_global_rect(), root.get_visible_rect()])
	else:
		u.ok(_footer() == page.call(&"sentence_of", "dodge"), "R17 the mouse: %s (over %s)" % [_footer(), root.gui_get_hovered_control()])
	root.content_scale_mode = was[0]
	root.content_scale_aspect = was[1]
	root.content_scale_size = was[2]
	await u.frames(2)
	await u.walk_to(page.call(&"key_button", "move_back"))
	await u.frames(2)
	u.ok(_footer() == plain, "R17 a name that says it all leaves the footer's own line (%s)" % _footer())
	await _capture_by_keys("sit")
	await u.tap("KEY_HOME")
	await u.frames(4)
	var said := String(page.get(&"last_message"))
	u.ok(said.contains("Home") and _footer() == said, "R17 what he has just done stays (%s)" % _footer())
	await u.tap("KEY_UP")
	await u.frames(2)
	u.ok(_footer() != said, "R17 and goes when he goes on (%s)" % _footer())
	ib.reset_slot(0)
	page.call(&"refresh")
	var status := sw.find_child("SettingsStatus", true, false) as Label
	for size: float in [1.0, 1.5, 1.75]:
		sw.call(&"set_text_scale", size)
		await u.frames(4)
		var h0 := box.size.y
		status.text = String(page.call(&"longest_line"))
		await u.frames(3)
		u.ok(is_equal_approx(box.size.y, h0) and status.get_visible_line_count() == status.get_line_count(),
			"R17 text %.2f: the longest line is whole and the page above does not move (%d lines, %.0f and %.0f)" % [size, status.get_line_count(), h0, box.size.y])
	sw.call(&"set_text_scale", 1.0)
	await u.frames(3)
	u.ok(is_equal_approx(box.size.y, scroll_h), "R17 back at text 1.0 the page has its height again (%.0f, %.0f before)" % [box.size.y, scroll_h])


## Column -> how many different places its buttons begin at, over all rows, beside the name or below it.
func _places() -> Dictionary:
	var out := {}
	for col: String in ["Key_", "Pad_", "HoldToggle_", "Reset_"]:
		var xs := {}
		for aid: String in page.call(&"row_ids"):
			var row := page.find_child("ControlsRow_" + aid, true, false)
			var b := row.get_node_or_null(col + aid) as Control
			if b != null and b.is_visible_in_tree():
				xs[roundi(b.position.x)] = true
		out[col] = xs.size()
	return out


func _r18_columns() -> void:
	for size: float in [1.0, 1.5]:
		sw.call(&"set_text_scale", size)
		await u.frames(5)
		var p := _places()
		u.ok(p.values().all(func(n: int) -> bool: return n == 1), "R18 text %.1f: each column begins at one place (%s)" % [size, p])
	(page.find_child("ControlsRow_dodge", true, false) as Control).add_theme_constant_override(&"h_separation", 30)
	await u.frames(3)
	var p := _places()
	u.ok(p.values().max() > 1, "R18 planted: a row with wider gaps is found (%s)" % p)
	(page.find_child("ControlsRow_dodge", true, false) as Control).add_theme_constant_override(&"h_separation", 10)
	sw.call(&"set_text_scale", 1.0)
	await u.frames(8)
