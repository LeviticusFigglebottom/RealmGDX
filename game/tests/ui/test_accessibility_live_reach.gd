extends SceneTree
## B9 accessibility options, player-reachable and live (docs/cloud/t/REACH_B9.md). In the real LivingValley, by pad
## events only (InputEventJoypadButton through the root viewport): Start opens the pause menu, the d-pad and A open
## Settings, RB turns to the tab, the d-pad finds the row, A (toggles) or d-pad right (sliders, choices) change it. Then, for each option, the
## system that should answer is read back:
##
##   A1  reduced motion           -> the player controller's motion_reduction is on and head bob is 0
##   A2  text size                -> the HUD orchestrator's text scale follows
##   A3  colour-blind cues        -> the combat feedback switches to its colour-blind palette (read each frame the
##                                   world runs, so on leaving the pause menu)
##   A4  caption speaker names    -> a bark caption is shown without the speaker's name, then with it
##   A5  bark captions, subtitles -> a bark, then a spoken dialogue line, is no longer captioned
##   A6  UI scale                 -> the window's 2D canvas scales (was dead before B9: no reader)
##   A7  hold / toggle (sprint)   -> the InputBinder holds sprint in toggle mode for this slot
##   A8  every changed value is on disk once Settings closes (B), in the player's prefs file
##   A9  the same rows are on the Title's Settings page (read by test_pad_reach_all_screens for pad reach)
##   A10 planted fault: a value written to the store behind the Settings page's back (no live apply) is caught as
##       "not live" by the same probe
## Headless: godot --headless --path game --script res://tests/ui/test_accessibility_live_reach.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

const ROWS := ["accessibility.motion_reduction", "accessibility.text_size", "accessibility.colour_blind_cues",
	"accessibility.caption_speaker_names", "accessibility.bark_captions", "accessibility.subtitles", "display.ui_scale",
	"input.toggle_sprint"]

var _passed := 0
var _failed := 0
var lv: LivingValley = null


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


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _pad(btn: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = btn
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		root.push_input(e)
	await _settle(2)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _row_name(key: String) -> String:
	return "PrefRow_" + key.replace(".", "_")


## d-pad down (then up) until focus sits inside the row of `key`. True when it got there.
func _pad_to_row(sw: Control, key: String) -> bool:
	var row := sw.find_child(_row_name(key), true, false) as Control
	if row == null:
		return false
	for dir: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for _i in 40:
			var f := _focus()
			if f != null and row.is_ancestor_of(f):
				return true
			await _pad(dir)
	return false


## Changes the focused row by pad: a toggle with A, a slider with d-pad right, an option with A, down, A.
func _pad_change(steps := 2) -> void:
	var f := _focus()
	if f is CheckButton or f is CheckBox:
		await _pad(JOY_BUTTON_A)
	elif f is Slider:
		for _i in steps:
			await _pad(JOY_BUTTON_DPAD_RIGHT)
	elif f is OptionButton:
		await _pad(JOY_BUTTON_DPAD_RIGHT)       # PadControls: the d-pad steps the choice without the popup
		await _settle(2)


func _caption_text(strip: CaptionStrip) -> String:
	var recs: Array = strip.get("_active_captions")
	return String((recs[0] as Dictionary).get("display_text", "")) if not recs.is_empty() else ""


func _bark(strip: CaptionStrip) -> String:
	strip.clear_captions()
	var shown := strip.push_caption(&"bark_greeting", "Fine weather for the road.", SoundBank.BUS_VOICE, "Wendel Marsh", false)
	return _caption_text(strip) if shown else "<none>"


func _run() -> void:
	print("=== test_accessibility_live_reach ===")
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var tmp := OS.get_user_data_dir().path_join("b9_access_live")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var prefs: ClientPrefsStore = lv.prefs_store
	var slot := lv.local_slot

	# A10 first: the probe catches a value that never reached the live systems.
	var mr0 := bool(lv.player_ctrl.motion_reduction)
	prefs.set_pref(slot, "accessibility.motion_reduction", not mr0)
	await _settle(2)
	_ok(bool(lv.player_ctrl.motion_reduction) == mr0, "A10 planted: a value set behind the Settings page's back is caught as not live (controller still %s)" % str(mr0))
	prefs.set_pref(slot, "accessibility.motion_reduction", mr0)

	# Before
	var strip: CaptionStrip = lv.caption_strip
	var ts0 := float(lv.hud_orchestrator.text_scale)
	var cb0 := bool(lv.combat_feedback_vfx.colour_blind) if lv.combat_feedback_vfx != null else false
	var cap0 := _bark(strip)
	var ui0 := AccessibilityLive.window_scale(lv)
	var tog0 := lv.input_binder.is_toggle_mode(slot, "sprint")

	# Pause -> Settings -> Accessibility, by pad.
	await _pad(JOY_BUTTON_START)
	_ok(lv.pause_menu.visible, "Start opens the pause menu")
	var reached_settings := false
	for _i in 12:
		var f := _focus()
		if f != null and f.name == "SettingsMenuButton":
			reached_settings = true
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(reached_settings, "the d-pad reaches Settings in the pause menu (%s)" % (_focus().name if _focus() else "<none>"))
	await _pad(JOY_BUTTON_A)
	await _settle(3)
	var sw: Control = lv.pause_menu.settings_window()
	_ok(sw != null and bool(sw.call(&"is_open")), "A opens Settings from the pause menu")
	if sw == null or not bool(sw.call(&"is_open")):
		await _teardown()
		return
	for _i in 6:
		if String(sw.call(&"active_tab")) == "accessibility":
			break
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	_ok(String(sw.call(&"active_tab")) == "accessibility", "RB turns Settings to Accessibility")
	for key: String in ROWS:
		_ok(sw.find_child(_row_name(key), true, false) != null, "the %s row is on the pause menu's Settings" % key)

	# A1 reduced motion
	var got := await _pad_to_row(sw, "accessibility.motion_reduction")
	await _pad_change()
	_ok(got and bool(lv.player_ctrl.motion_reduction) != mr0 and (not lv.player_ctrl.motion_reduction or is_zero_approx(lv.player_ctrl.effective_head_bob())),
		"A1 reduced motion by pad changes the controller live (motion_reduction %s -> %s, head bob %.2f)" % [str(mr0), str(lv.player_ctrl.motion_reduction), lv.player_ctrl.effective_head_bob()])
	# A2 text size
	got = await _pad_to_row(sw, "accessibility.text_size")
	await _pad_change(3)
	_ok(got and not is_equal_approx(float(lv.hud_orchestrator.text_scale), ts0),
		"A2 text size by pad changes the HUD text scale live (%.2f -> %.2f)" % [ts0, float(lv.hud_orchestrator.text_scale)])
	# A3 colour-blind cues
	got = await _pad_to_row(sw, "accessibility.colour_blind_cues")
	await _pad_change()
	await _settle(3)
	var cb_val := String(prefs.get_pref(slot, "accessibility.colour_blind_cues"))
	var cb_got := got
	# A4 caption speaker names
	got = await _pad_to_row(sw, "accessibility.caption_speaker_names")
	await _pad_change()
	var cap1 := _bark(strip)
	_ok(got and cap1 != cap0 and (cap0.find("Wendel") >= 0) != (cap1.find("Wendel") >= 0),
		"A4 speaker names by pad change the caption live ('%s' -> '%s')" % [cap0, cap1])
	# A5 bark captions off
	got = await _pad_to_row(sw, "accessibility.bark_captions")
	await _pad_change()
	var cap2 := _bark(strip)
	_ok(got and cap2 == "<none>", "A5 bark captions off by pad: the bark is not captioned ('%s')" % cap2)
	# A5b subtitles (spoken dialogue lines)
	strip.clear_captions()
	var sub0 := strip.push_caption(&"dialogue_line", "Welcome to Belorgard.", SoundBank.BUS_VOICE, "Wendel Marsh", true)
	got = await _pad_to_row(sw, "accessibility.subtitles")
	await _pad_change()
	strip.clear_captions()
	var sub1 := strip.push_caption(&"dialogue_line", "Welcome to Belorgard.", SoundBank.BUS_VOICE, "Wendel Marsh", true)
	_ok(got and sub0 and not sub1, "A5b subtitles off by pad: a spoken line is no longer captioned (before %s, after %s)" % [str(sub0), str(sub1)])
	# A6 UI scale (Display tab)
	for _i in 6:
		if String(sw.call(&"active_tab")) == String(sw.call(&"tab_for_pref", "display.ui_scale")):
			break
		await _pad(JOY_BUTTON_LEFT_SHOULDER)
	got = await _pad_to_row(sw, "display.ui_scale")
	await _pad_change(4)
	var ui1 := AccessibilityLive.window_scale(lv)
	_ok(got and not is_equal_approx(ui1, ui0) and is_equal_approx(ui1, float(prefs.get_pref(slot, "display.ui_scale"))),
		"A6 UI scale by pad scales the window's 2D canvas live (%.2f -> %.2f)" % [ui0, ui1])
	# A6b the choice past what the canvas has room for (docs/cloud/t/UI_SCALE.md): shown as far as it fits, said so.
	await _pad_change(30)
	var top := AccessibilityLive.largest_scale(AccessibilityLive.room_at_one(lv.get_window()), AccessibilityLive.text_size(prefs, slot))
	var note := String(sw.call(&"scale_notice_text"))
	_ok(got and is_equal_approx(float(prefs.get_pref(slot, "display.ui_scale")), 2.0) and top < 2.0 and is_equal_approx(AccessibilityLive.window_scale(lv), top)
		and note.begins_with("Shown at %d%%: at 200%%" % roundi(top * 100.0)),
		"A6b 200%% by pad in the world is shown at %.2f and the pause menu's Settings says why ('%s')" % [AccessibilityLive.window_scale(lv), note])
	# A7 hold / toggle sprint (Controls tab)
	for _i in 6:
		if String(sw.call(&"active_tab")) == String(sw.call(&"tab_for_pref", "input.toggle_sprint")):
			break
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	got = await _pad_to_row(sw, "input.toggle_sprint")
	await _pad_change()
	_ok(got and lv.input_binder.is_toggle_mode(slot, "sprint") != tog0,
		"A7 hold/toggle sprint by pad switches the binder live (toggle %s -> %s)" % [str(tog0), str(lv.input_binder.is_toggle_mode(slot, "sprint"))])

	# A8 persistence: B closes Settings (its save flushes), the file holds the values.
	var want := {}
	for key: String in ROWS:
		want[key] = prefs.get_pref(slot, key)
	await _pad(JOY_BUTTON_B)
	await _settle(3)
	_ok(not bool(sw.call(&"is_open")), "B closes Settings")
	await _pad(JOY_BUTTON_B)
	_ok(not lv.pause_menu.visible, "B closes the pause menu: the world runs again")
	await _settle(4)
	# The combat feedback reads the option every frame the world runs (the pause menu stops the world).
	_ok(cb_got and cb_val != "off" and lv.combat_feedback_vfx != null and bool(lv.combat_feedback_vfx.colour_blind) != cb0,
		"A3 colour-blind cues by pad (%s) switch the combat feedback palette as the world resumes (%s -> %s)" % [cb_val, str(cb0), str(lv.combat_feedback_vfx.colour_blind if lv.combat_feedback_vfx else null)])
	var disk := ClientPrefsStore.new(true, "", tmp)
	var lr := disk.load_slot(slot)
	var bad: Array[String] = []
	for key: String in ROWS:
		var a: Variant = disk.get_pref(slot, key)
		var b: Variant = want[key]
		var same := is_equal_approx(float(a), float(b)) if ((a is float or a is int) and not (a is bool)) else str(a) == str(b)
		if not same:
			bad.append("%s disk=%s live=%s" % [key, str(a), str(b)])
	_ok(bool(lr.get("loaded", false)) and bad.is_empty(), "A8 every changed option is in the player's prefs file after B (%s; %s)" % [String(lr.get("path", "")).get_file(), ", ".join(bad)])

	await _teardown()
	await _title_rows()
	print("ACCESSIBILITY_LIVE_REACH_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


func _title_rows() -> void:
	var tmp := OS.get_user_data_dir().path_join("b9_access_title")
	DirAccess.make_dir_recursive_absolute(tmp)
	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = tmp
	menu.prefs_dir = tmp
	root.add_child(menu)
	await _settle(2)
	menu.show_screen("settings")
	await _settle(2)
	var sw := menu.settings_window()
	var missing: Array[String] = []
	for key: String in ROWS:
		if sw == null or sw.find_child(_row_name(key), true, false) == null:
			missing.append(key)
	_ok(missing.is_empty(), "A9 the Title's Settings page has every row (%s)" % ", ".join(missing))
	AccessibilityLive.set_window_scale(menu, 1.0)
	menu.queue_free()
	await _settle(2)


func _teardown() -> void:
	AccessibilityLive.set_window_scale(lv, 1.0)
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(2)
