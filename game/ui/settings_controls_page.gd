extends VBoxContainer
## Settings > Controls: the remapping page (docs/cloud/t/CONTROLS_REMAP.md). Mounted by settings_window.gd under the
## Controls tab, per player slot, for keyboard/mouse and pad.
##
##   var page := SettingsControlsPage.new()
##   box.add_child(page)
##   page.setup(input_binder, player_slot, {persist = true, prefs = prefs_store, write_pref = func(k, v): ...})
##
## One row per action, grouped in the order a player meets them (moving, looking, using things, fighting, magic,
## screens, talking, menus). Each row: the action's name, its first and its second key or mouse button, a
## Clear button while there is a second key, a pad button, a Hold/Toggle switch on actions that allow latching, and Default (back to the data default).
## Pressing a binding button starts capture ("Press a key for Jump..."); the next key or mouse button (or, on the pad
## column, pad button, stick/trigger direction, or a held shoulder plus a button) binds. A clash names the other
## action, whichever of its two keys it is, and offers Swap / Replace / Cancel (no Swap from an empty second key: there
## is nothing to give). A key the action has in its other slot trades places. Prompts in the world name the first key;
## both act. Locked rows (pause, menu confirm, menu back, dialogue choices) are shown
## with their fixed binding and no buttons.
##
## Leaving capture cannot be swallowed:
##   - keyboard capture: Esc cancels (Esc is the locked pause / back key, so it can never be a world binding);
##     any pad button cancels; a click on the Cancel button cancels (any other click binds that mouse button);
##   - pad capture: Start cancels (locked to pause, never a binding alone; with a layer held it is a chord's base, as
##     View + Start for quick save); Esc cancels; other keys are ignored;
##   - both: CAPTURE_TIMEOUT_S with nothing pressed cancels; closing Settings cancels.
## A clash or confirm prompt answers ui_cancel / menu_back (Esc, B) as Cancel.
## Every change goes into the InputMap at once (InputBinder applies the active slot) and is written to
## user://bindings_<slot>.cfg when `persist` is on. Hold/Toggle goes through the window's pref writer (input.toggle_*).

signal bindings_changed(action_id: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")

const CAPTURE_TIMEOUT_S := 8.0
## Axis travel that counts as a stick or trigger "press" during pad capture.
const AXIS_CAPTURE := 0.6
## Groups in the order a player meets them, with their headings.
const GROUP_ORDER: Array[String] = ["movement", "camera", "world", "combat", "magic", "ui", "dialogue", "menu"]
const GROUP_HEADERS := {
	"movement": "settings.moving", "camera": "settings.looking", "world": "settings.using_things", "combat": "settings.fighting", "magic": "settings.magic",
	"ui": "settings.screens", "dialogue": "settings.talking", "menu": "settings.menus",
}
const ESC_TOKEN := "KEY_ESCAPE"
const PAD_CANCEL_TOKEN := "JOY_BUTTON_START"
## Widths of the row's columns: name, two keys, Clear, pad, hold/toggle and Default stand on one line at normal text.
const COL_KEYS_W := 124.0
const CLEAR_W := 62.0
const MODE_W := 80.0
const MODIFIER_TOKENS := ["KEY_SHIFT", "KEY_CTRL", "KEY_ALT", "KEY_META"]

var binder: InputBinder = null
var slot: int = 0
var persist: bool = true
var prefs: ClientPrefsStore = null
## (key: String, value: Variant) -> void: writes a pref through the Settings window (live apply, save, sibling rows).
var write_pref: Callable = Callable()
## (text: String) -> void: the window's footer status line.
var set_status: Callable = Callable()

var _rows: Dictionary = {}            # action id -> {row, key, pad, mode?, reset}
var _capture_aid := ""
var _capture_kind := ""               # "" | "keys" | "pad"
var _capture_index := 0               # which key slot is being bound: 0 first, 1 second
var _capture_btn: Button = null
var _pending_mod := ""                # keyboard modifier pressed during capture, waiting for a chord key or release
var _pad_layer := ""                  # pad shoulder held during capture, waiting for a chord button or release
var _swallow_release := ""            # the token whose release is eaten after it bound
var _timer: Timer = null
var _prompt: PanelContainer = null
var _prompt_text: Label = null
var _prompt_buttons: Container = null
var _prompt_kind := ""               # "capture" | "clash" | "locked" | "reset_all" | "preset"
var _prompt_ctx: Dictionary = {}
var _prompt_return: Control = null
var _top: Container = null
var last_message := ""


func _init() -> void:
	name = "ControlsPage"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 6)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			cancel_capture("")
			_close_prompt())


## opts: persist (bool, default true), prefs (ClientPrefsStore), write_pref (Callable), set_status (Callable).
func setup(p_binder: InputBinder, p_slot: int, opts: Dictionary = {}) -> void:
	binder = p_binder
	slot = p_slot
	persist = bool(opts.get("persist", true))
	prefs = opts.get("prefs", null) as ClientPrefsStore
	write_pref = opts.get("write_pref", Callable())
	set_status = opts.get("set_status", Callable())
	_build()


func is_capturing() -> bool:
	return _capture_kind != ""


func capture_action() -> String:
	return _capture_aid


func capture_kind() -> String:
	return _capture_kind


func is_prompt_open() -> bool:
	return _prompt != null and _prompt.visible


func prompt_text() -> String:
	return _prompt_text.text if _prompt_text != null else ""


func row_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for aid: String in _rows.keys():
		out.append(aid)
	return out


## The button of an action's first (index 0) or second (1) key.
func key_button(aid: String, index := 0) -> Button:
	return (_rows[aid] as Dictionary).get("key" if index == 0 else "key2") as Button if _rows.has(aid) else null


func clear_button(aid: String) -> Button:
	return (_rows[aid] as Dictionary).get("clear") as Button if _rows.has(aid) else null


func pad_button(aid: String) -> Button:
	return (_rows[aid] as Dictionary).get("pad") as Button if _rows.has(aid) else null


func mode_button(aid: String) -> Button:
	return (_rows[aid] as Dictionary).get("mode") as Button if _rows.has(aid) else null


# ------------------------------------------------------------------ build

func _build() -> void:
	for ch in get_children():
		if ch == _timer:
			continue
		remove_child(ch)
		ch.queue_free()
	_rows.clear()
	if _timer == null:
		_timer = Timer.new()
		_timer.name = "CaptureTimer"
		_timer.one_shot = true
		_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		_timer.timeout.connect(func() -> void: cancel_capture(ScreenWords.w("settings.nothing_was_pressed_the_binding")))
	if _timer.get_parent() == null:
		add_child(_timer)
	if binder == null:
		return
	_add_heading(ScreenWords.w("settings.key_bindings"), &"SectionLabel")
	_add_note(ScreenWords.w("settings.each_action_can_have_two_keys")
		+ ScreenWords.w("settings.press_a_binding_then_the_key")
		+ ScreenWords.w("settings.controller_stops_without"))
	_top = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container      # the presets wrap on a narrow page
	_top.name = "ControlsTopRow"
	_top.set(&"separation", 12)
	add_child(_top)
	for pid: String in InputBinder.preset_ids():
		var pre := InputBinder.load_preset(pid)
		if pre.is_empty():
			continue
		var pb := _button("ControlsPreset_" + pid, String(pre.get("label", pid.capitalize())), 0.0)
		pb.tooltip_text = String(pre.get("doc", ""))
		pb.pressed.connect(_ask_preset.bind(pid, pb))
		_top.add_child(pb)
	var ra := _button("ControlsResetAll", ScreenWords.w("settings.answer.reset_all"), 0.0)
	ra.pressed.connect(_ask_reset_all.bind(ra))
	_top.add_child(ra)
	_build_prompt()

	var by_group := {}
	for a: Dictionary in binder.actions_ordered:
		var g := String(a.get("group", ""))
		if not (g in GROUP_ORDER):
			continue
		if not by_group.has(g):
			by_group[g] = []
		(by_group[g] as Array).append(a)
	for g: String in GROUP_ORDER:
		if not by_group.has(g):
			continue
		_add_heading(ScreenWords.w(GROUP_HEADERS.get(g, g.capitalize())), &"HeadingLabel")
		for a: Dictionary in by_group[g]:
			_build_row(a)
	refresh()
	_link_focus()


func _add_heading(text: String, variation: StringName) -> void:
	var hdr := Label.new()
	hdr.text = text.to_upper() if variation == &"SectionLabel" else text
	hdr.theme_type_variation = variation
	add_child(hdr)


func _add_note(text: String) -> void:
	var note := Label.new()
	note.theme_type_variation = &"SubtitleLabel"
	note.text = text
	note.custom_minimum_size = Vector2(240, 0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)


func _button(n: String, text: String, w: float) -> Button:
	var b := Button.new()
	b.name = n
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	# Never clipped: at large text the button grows with its words, and the row (an HFlowContainer) moves the
	# buttons onto a second line instead of cutting a binding's name.
	b.custom_minimum_size = Vector2(w, 40)
	return b


func _build_row(a: Dictionary) -> void:
	var aid := String(a.get("id", ""))
	# A flow row: the name and its buttons on one line at normal text, the buttons wrapping below the name when the
	# text is large (no word is ever cut; test_text_fit_largest).
	var row := HFlowContainer.new()
	row.name = "ControlsRow_" + aid
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"h_separation", 10)
	row.add_theme_constant_override(&"v_separation", 4)
	add_child(row)
	var lbl := Label.new()
	lbl.name = "ActionName"
	lbl.text = String(a.get("label", aid.replace("_", " ").capitalize()))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.custom_minimum_size = Vector2(170, 0)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The action's `doc` is for those who build the game; the player reads the string table's sentence, or nothing.
	var tip := "controls.tip." + aid
	var words := UiPanelModel.shared_strings()
	lbl.tooltip_text = words.tr_key(tip) if words.has_key(tip) else ""
	lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(lbl)
	var rec := {"row": row}
	if not bool(a.get("remappable", true)):
		var fixed := Label.new()
		fixed.name = "Fixed_" + aid
		fixed.custom_minimum_size = Vector2(380, 0)
		fixed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fixed.add_theme_color_override(&"font_color", Art.accent("menu_gilt"))
		row.add_child(fixed)
		var lock := Label.new()
		lock.name = "Locked"
		lock.theme_type_variation = &"SubtitleLabel"
		lock.text = ScreenWords.w("settings.fixed")
		lock.custom_minimum_size = Vector2(200, 0)
		row.add_child(lock)
		rec["fixed"] = fixed
		_rows[aid] = rec
		return
	var kb := _button("Key_" + aid, "", COL_KEYS_W)
	kb.tooltip_text = ScreenWords.w("settings.first_key_or_mouse_button")
	kb.pressed.connect(_begin_capture.bind(aid, "keys", kb, 0))
	row.add_child(kb)
	var kb2 := _button("Key2_" + aid, "", COL_KEYS_W)
	kb2.tooltip_text = ScreenWords.w("settings.second_key_or_mouse_button")
	kb2.pressed.connect(_begin_capture.bind(aid, "keys", kb2, 1))
	row.add_child(kb2)
	# Clear and the gap that keeps its place: one of the two shows, so the columns stay in line.
	var cb := _button("Clear2_" + aid, ScreenWords.w("settings.clear"), CLEAR_W)
	cb.tooltip_text = ScreenWords.w("settings.take_the_second_key_off")
	cb.pressed.connect(_clear_second.bind(aid))
	row.add_child(cb)
	var cgap := Control.new()
	cgap.custom_minimum_size = Vector2(CLEAR_W, 0)
	cgap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cgap)
	var pb := _button("Pad_" + aid, "", 130.0)
	pb.pressed.connect(_begin_capture.bind(aid, "pad", pb))
	row.add_child(pb)
	rec["key"] = kb
	rec["key2"] = kb2
	rec["clear"] = cb
	rec["clear_gap"] = cgap
	rec["pad"] = pb
	if _can_toggle(aid):
		var mb := _button("HoldToggle_" + aid, "", MODE_W)
		mb.tooltip_text = ScreenWords.w("settings.hold_active_while_held_toggle")
		mb.pressed.connect(_flip_mode.bind(aid))
		row.add_child(mb)
		rec["mode"] = mb
	else:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(MODE_W, 0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
	var rb := _button("Reset_" + aid, ScreenWords.w("settings.default"), 84.0)
	rb.pressed.connect(_reset_row.bind(aid))
	row.add_child(rb)
	rec["reset"] = rb
	_rows[aid] = rec


## Up and down go to the same column of the next remappable row (locked rows and headings are passed over), and the
## first row's up to the preset / Reset All row, so the d-pad and the arrows never depend on what is scrolled into
## view (Godot's own search skips controls a ScrollContainer clips).
func _link_focus() -> void:
	var grid: Array = []          # [[key, key2, clear-or-key2, pad, mode-or-reset, reset], ...]
	for aid: String in _rows.keys():
		var rec: Dictionary = _rows[aid]
		if not rec.has("key"):
			continue
		var third: Button = rec.get("mode", rec["reset"])
		var clear: Button = rec["clear"] if (rec["clear"] as Button).visible else rec["key2"]
		grid.append([rec["key"], rec["key2"], clear, rec["pad"], third, rec["reset"]])
	var top: Array[Button] = []
	for ch in _top.get_children():
		if ch is Button:
			top.append(ch as Button)
	for i in grid.size():
		var cols: Array = grid[i]
		# Left and right stay in the row (a row without a Hold/Toggle switch has a gap the geometric search would
		# cross into the row above).
		var line: Array[Button] = []
		for c in cols.size():
			if not (cols[c] in line):
				line.append(cols[c])
		for k in line.size():
			if k > 0:
				line[k].focus_neighbor_left = line[k].get_path_to(line[k - 1])
			if k < line.size() - 1:
				line[k].focus_neighbor_right = line[k].get_path_to(line[k + 1])
		for c in cols.size():
			var b := cols[c] as Button
			if c == 2 and b == cols[1]:
				continue                  # no Clear in this row: the second key keeps to its own column
			if i > 0:
				b.focus_neighbor_top = b.get_path_to(grid[i - 1][c])
			elif not top.is_empty():
				b.focus_neighbor_top = b.get_path_to(top[mini(c, top.size() - 1)])
			if i < grid.size() - 1:
				b.focus_neighbor_bottom = b.get_path_to(grid[i + 1][c])
	if not grid.is_empty():
		for t in top.size():
			top[t].focus_neighbor_bottom = top[t].get_path_to(grid[0][[0, 1, 3, 5][mini(t, 3)]])


func _can_toggle(aid: String) -> bool:
	return aid in binder.toggleable_hold_actions and prefs != null and prefs.has_pref("input.toggle_" + aid)


func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.name = "ControlsPrompt"
	_prompt.theme_type_variation = &"InnerRecessPanel"
	_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override(&"separation", 6)
	_prompt.add_child(v)
	_prompt_text = Label.new()
	_prompt_text.name = "PromptText"
	_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_text.custom_minimum_size = Vector2(240, 0)
	v.add_child(_prompt_text)
	_prompt_buttons = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container
	_prompt_buttons.name = "PromptButtons"
	_prompt_buttons.set(&"separation", 12)
	v.add_child(_prompt_buttons)
	add_child(_prompt)


# ------------------------------------------------------------------ show

func refresh() -> void:
	if binder == null:
		return
	var relink := false
	for aid: String in _rows.keys():
		var rec: Dictionary = _rows[aid]
		var eff := binder.get_effective_binding(slot, aid)
		if rec.has("fixed"):
			(rec["fixed"] as Label).text = _keys_text(eff) + ("   [%s]" % _token_label(str(eff["gamepad"])) if eff["gamepad"] != null else "")
			continue
		if not (is_capturing() and aid == _capture_aid):
			var keys: Array = eff["keys"]
			(rec["key"] as Button).text = _token_label(String(keys[0])) if keys.size() > 0 else ScreenWords.w("settings.unbound")
			(rec["key2"] as Button).text = _token_label(String(keys[1])) if keys.size() > 1 else ScreenWords.w("settings.add")
			(rec["pad"] as Button).text = _token_label(str(eff["gamepad"])) if eff["gamepad"] != null else ScreenWords.w("settings.unbound")
		var two := (eff["keys"] as Array).size() > 1
		if (rec["clear"] as Button).visible != two or (rec["clear_gap"] as Control).visible == two:
			(rec["clear"] as Button).visible = two
			(rec["clear_gap"] as Control).visible = not two
			relink = true
		if rec.has("mode"):
			(rec["mode"] as Button).text = ScreenWords.w("settings.toggle") if binder.is_toggle_mode(slot, aid) else ScreenWords.w("settings.hold")
		(rec["reset"] as Button).tooltip_text = ScreenWords.w("settings.already_as_at_first") if binder.is_default_binding(slot, aid) else ScreenWords.w("settings.back_to_the_first_binding")
	if relink:
		_link_focus()


static func _keys_text(eff: Dictionary) -> String:
	var parts: Array[String] = []
	for k in (eff.get("keys", []) as Array):
		parts.append(_token_label(String(k)))
	return " / ".join(parts) if not parts.is_empty() else ScreenWords.w("settings.unbound")


## Key names a player reads, where the binder's own label is the bare token ("PAGEUP").
const READABLE_TOKENS := {
	"KEY_UP": "settings.up", "KEY_DOWN": "settings.down", "KEY_LEFT": "settings.left", "KEY_RIGHT": "settings.right", "KEY_PAGEUP": "settings.page_up",
	"KEY_PAGEDOWN": "settings.page_down", "KEY_BACKSPACE": "settings.backspace", "KEY_KP_ADD": "settings.num", "KEY_KP_SUBTRACT": "settings.num_2",
	"KEY_KP_MULTIPLY": "settings.num_3", "KEY_KP_DIVIDE": "settings.num_4", "KEY_KP_PERIOD": "settings.num_5", "KEY_KP_ENTER": "settings.num_enter",
	"KEY_COMMA": ",", "KEY_PERIOD": ".", "KEY_SLASH": "/", "KEY_BACKSLASH": "\\", "KEY_SEMICOLON": ";",
	"KEY_APOSTROPHE": "'", "KEY_MINUS": "-", "KEY_EQUAL": "=",
}


## "KEY_CTRL+KEY_F1" -> "Ctrl + F1"; "KEY_KP_8" -> "Num 8"; pad chords likewise.
static func _token_label(tok: String) -> String:
	if tok.contains("+"):
		var parts: Array[String] = []
		for p: String in tok.split("+"):
			parts.append(_token_label(p))
		return " + ".join(parts)
	if READABLE_TOKENS.has(tok):
		return ScreenWords.w(READABLE_TOKENS[tok])
	if tok.begins_with("KEY_KP_"):
		return ScreenWords.w("settings.num_6") + tok.substr(7)
	var h := InputBinder.human_label(tok)
	if tok.begins_with("KEY_") and h.length() > 3 and h == h.to_upper():
		return h.capitalize()          # "HOME" -> "Home", "INSERT" -> "Insert"
	return h


func _label_of(aid: String) -> String:
	return String((binder.actions_by_id.get(aid, {}) as Dictionary).get("label", aid))


func _status(text: String) -> void:
	last_message = text
	if set_status.is_valid():
		set_status.call(text)


func _save() -> void:
	if persist and binder != null:
		binder.save_slot(slot)


func _changed(aid: String) -> void:
	_save()
	refresh()
	bindings_changed.emit(aid)


# ------------------------------------------------------------------ capture

func _begin_capture(aid: String, kind: String, btn: Button, index := 0) -> void:
	if is_prompt_open():
		return
	cancel_capture("")
	_capture_aid = aid
	_capture_kind = kind
	_capture_index = index
	_capture_btn = btn
	_pending_mod = ""
	_pad_layer = ""
	btn.text = ScreenWords.w("settings.press_a_key") if kind == "keys" else ScreenWords.w("settings.press_a_button")
	if kind == "keys":
		_open_prompt(ScreenWords.w("settings.press_a_key_or_mouse_button_for", {"label_of": _label_of(aid), "index": ScreenWords.w("settings.second_key") if index == 1 else ""}), ["Cancel"], "capture", {}, btn, false)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)
	else:
		_open_prompt(ScreenWords.w("settings.press_a_controller_button_for", {"label_of": _label_of(aid)}),
			["Cancel"], "capture", {}, btn, false)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)
	_status(ScreenWords.w("settings.press_a_for", {"kind": "key" if kind == "keys" else "button", "label_of": _label_of(aid)}))
	_timer.start(CAPTURE_TIMEOUT_S)


func cancel_capture(msg: String = ScreenWords.w("settings.binding_kept")) -> void:
	if not is_capturing():
		return
	var btn := _capture_btn
	_capture_aid = ""
	_capture_kind = ""
	_capture_btn = null
	_pending_mod = ""
	_pad_layer = ""
	if _timer != null:
		_timer.stop()
	_close_prompt()
	refresh()
	if btn != null and is_instance_valid(btn) and btn.is_visible_in_tree():
		btn.grab_focus()
	if msg != "":
		_status(msg)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if is_capturing():
		if _capture_event(event):
			get_viewport().set_input_as_handled()
		return
	if _swallow_release != "" and _is_release_of(event, _swallow_release):
		_swallow_release = ""
		get_viewport().set_input_as_handled()
		return
	if is_prompt_open() and event.is_pressed() and not event.is_echo():
		if _is_action(event, &"ui_cancel") or _is_action(event, &"menu_back"):
			_answer(ScreenWords.w("settings.cancel"))
			get_viewport().set_input_as_handled()


static func _is_action(event: InputEvent, action: StringName) -> bool:
	return InputMap.has_action(action) and event.is_action_pressed(action)


static func _is_release_of(event: InputEvent, tok: String) -> bool:
	if event.is_pressed():
		return false
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		var t := InputBinder.event_to_token(event)
		return t != "" and (t == tok or tok.ends_with("+" + t) or tok.begins_with(t + "+"))
	return false


## True when the event belongs to capture (it is then eaten: nothing else in the game sees it).
func _capture_event(event: InputEvent) -> bool:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		return false
	if _capture_kind == "keys":
		return _capture_keys(event)
	return _capture_pad(event)


func _capture_keys(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		if event.is_pressed():
			cancel_capture(ScreenWords.w("settings.binding_kept"))
		return true
	if event is InputEventJoypadMotion:
		return true
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return true
		if _over_cancel(mb.position):
			cancel_capture(ScreenWords.w("settings.binding_kept"))
			return true
		var mt := InputBinder.event_to_token(mb)
		if mt != "":
			_swallow_release = mt
			_offer_keys(mt)
		return true
	if not (event is InputEventKey):
		return true
	var ke := event as InputEventKey
	if ke.echo:
		return true
	var plain := ke.duplicate() as InputEventKey
	plain.ctrl_pressed = false
	plain.shift_pressed = false
	plain.alt_pressed = false
	plain.meta_pressed = false
	var base := InputBinder.event_to_token(plain)
	if base == "":
		return true
	if ke.pressed:
		if base == ESC_TOKEN:
			cancel_capture(ScreenWords.w("settings.binding_kept"))
			return true
		if base in MODIFIER_TOKENS:
			if _pending_mod == "":
				_pending_mod = base
			return true
		var tok := InputBinder.event_to_token(ke)
		if _pending_mod != "" and not tok.contains("+"):
			tok = "%s+%s" % [_pending_mod, base]
		if not InputBinder.is_valid_key_token(tok):
			tok = base
		_swallow_release = base
		_offer_keys(tok)
		return true
	# A modifier let go with nothing else pressed binds the modifier alone (Shift for sprint).
	if base == _pending_mod:
		_swallow_release = ""
		_offer_keys(base)
	return true


func _capture_pad(event: InputEvent) -> bool:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and InputBinder.event_to_token(ke) == ESC_TOKEN:
			cancel_capture(ScreenWords.w("settings.binding_kept"))
		return true
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and _over_cancel(mb.position):
			cancel_capture(ScreenWords.w("settings.binding_kept"))
		return true
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		var tok := InputBinder.event_to_token(jb)
		if tok == "":
			return true
		if jb.pressed:
			if tok == PAD_CANCEL_TOKEN and _pad_layer == "":
				cancel_capture(ScreenWords.w("settings.binding_kept"))
				return true
			if tok in InputBinder.PAD_CHORD_LAYERS and _pad_layer == "":
				_pad_layer = tok
				return true
			_swallow_release = tok
			_offer_pad(InputBinder.pad_capture_token(_pad_layer, tok))
			return true
		if tok == _pad_layer:
			_swallow_release = ""
			_offer_pad(tok)
		return true
	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) >= AXIS_CAPTURE:
			var at := InputBinder.event_to_token(jm)
			if at != "":
				_offer_pad(InputBinder.pad_capture_token(_pad_layer, at))
		return true
	return true


func _over_cancel(pos: Vector2) -> bool:
	if _prompt == null or not _prompt.visible:
		return false
	var c := _prompt_buttons.get_node_or_null("PromptCancel") as Control
	if c == null or not c.is_visible_in_tree():
		return false
	# The event is in viewport space; the button's own rect through its canvas transform (UI scale, layers).
	var xf := c.get_global_transform_with_canvas()
	if is_zero_approx(xf.determinant()):
		return false
	return Rect2(Vector2.ZERO, c.size).has_point(xf.affine_inverse() * pos)


## The captured key/mouse token for the capturing key slot: bound at once, or a clash prompt.
func _offer_keys(tok: String) -> void:
	var aid := _capture_aid
	var btn := _capture_btn
	var index := _capture_index
	cancel_capture("")
	if binder.key_in_slot(slot, aid, index) == tok:
		_status(ScreenWords.w("settings.is_already", {"label_of": _label_of(aid), "token_label": _token_label(tok)}))
		return
	var res := binder.set_key_slot(slot, aid, index, tok)
	if bool(res.get("ok", false)):
		_say_bound(aid)
		_changed(aid)
		return
	_clash(aid, tok, res, "keys", btn, index)


func _say_bound(aid: String, more := "") -> void:
	var keys: Array = binder.get_effective_binding(slot, aid)["keys"]
	var parts: Array[String] = []
	for k: Variant in keys:
		parts.append(_token_label(String(k)))
	_status(ScreenWords.w("settings.is_now", {"label_of": _label_of(aid), "join": " or ".join(parts), "more": more}))


func _clear_second(aid: String) -> void:
	binder.clear_second_key(slot, aid)
	_say_bound(aid)
	_changed(aid)
	key_button(aid, 1).grab_focus()        # Clear is gone; its neighbour takes the focus


func _offer_pad(tok: String) -> void:
	var aid := _capture_aid
	var btn := _capture_btn
	cancel_capture("")
	if str(binder.get_effective_binding(slot, aid)["gamepad"]) == tok:
		_status(ScreenWords.w("settings.is_already", {"label_of": _label_of(aid), "token_label": _token_label(tok)}))
		return
	var res := binder.rebind_gamepad(slot, aid, tok, false)
	if bool(res.get("ok", false)):
		_status(ScreenWords.w("settings.is_now_on_the_controller", {"label_of": _label_of(aid), "token_label": _token_label(tok)}))
		_changed(aid)
		return
	_clash(aid, tok, res, "pad", btn)


func _clash(aid: String, tok: String, res: Dictionary, kind: String, btn: Button, index := 0) -> void:
	var code := String(res.get("code", ""))
	var other := String(res.get("conflict_action", ""))
	if code == "conflict" and other != "" and not bool((binder.actions_by_id.get(other, {}) as Dictionary).get("remappable", true)):
		code = "conflict_locked"
	if code == "conflict":
		_status(ScreenWords.w("settings.is_already_used_by", {"token_label": _token_label(tok), "label_of": _label_of(other)}))
		if kind == "keys" and binder.key_in_slot(slot, aid, index) == "":
			_open_prompt(ScreenWords.w("settings.is_already_used_by_replace", {"token_label": _token_label(tok), "label_of": _label_of(other), "label_of2": _label_of(other)}),
				["Replace", "Cancel"], "clash", {"aid": aid, "tok": tok, "kind": kind, "index": index}, btn)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)
			return
		_open_prompt(ScreenWords.w("settings.is_already_used_by_swap_gives", {"token_label": _token_label(tok), "label_of": _label_of(other), "label_of2": _label_of(other), "label_of3": _label_of(aid), "label_of4": _label_of(other)}),
			["Swap", "Replace", "Cancel"], "clash", {"aid": aid, "tok": tok, "kind": kind, "index": index}, btn)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)
	elif code == "conflict_locked":
		_status(ScreenWords.w("settings.is_fixed_to_and_cannot_be_used", {"token_label": _token_label(tok), "label_of": _label_of(other)}))
		_open_prompt(ScreenWords.w("settings.is_fixed_to_and_cannot_be_used_2", {"token_label": _token_label(tok), "label_of": _label_of(other)}),
			["Cancel"], "locked", {}, btn)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)
	else:
		_status(ScreenWords.w("settings.that_cannot_be_bound", {"error": String(res.get("error", code))}))


func _resolve(answer: String, aid: String, tok: String, kind: String, index: int) -> void:
	var res := {}
	match answer:
		"Swap":
			res = binder.set_key_slot(slot, aid, index, tok, "swap") if kind == "keys" else binder.rebind_gamepad(slot, aid, tok, true)
		"Replace":
			res = binder.set_key_slot(slot, aid, index, tok, "replace") if kind == "keys" else binder.rebind_gamepad_replace(slot, aid, tok)
		_:
			_status(ScreenWords.w("settings.binding_kept"))
			return
	if bool(res.get("ok", false)):
		var other := String(res.get("swapped_with", ""))
		var taken: Array = res.get("replaced", [])
		if answer == "Swap" and other != "":
			_status(ScreenWords.w("settings.is_now_took_its_old_binding", {"label_of": _label_of(aid), "token_label": _token_label(tok), "label_of2": _label_of(other)}))
		elif not taken.is_empty():
			_status(ScreenWords.w("settings.is_now_lost_it", {"label_of": _label_of(aid), "token_label": _token_label(tok), "label_of2": _label_of(String(taken[0]))}))
		else:
			_status(ScreenWords.w("settings.is_now_2", {"label_of": _label_of(aid), "token_label": _token_label(tok)}))
		_changed(aid)
	else:
		_status(ScreenWords.w("settings.not_changed", {"error": String(res.get("error", ""))}))


# ------------------------------------------------------------------ prompt (clash, confirm, capture)

## Shows the prompt under `near`'s row with `answers` as buttons; focus goes to the first one (or stays, while
## capturing: the capture owns the keys). The answer goes to _dispatch(kind, ctx, answer).
func _open_prompt(text: String, answers: Array, kind: String, ctx: Dictionary, near: Control, take_focus := true) -> void:
	_prompt_text.text = text
	for ch in _prompt_buttons.get_children():
		_prompt_buttons.remove_child(ch)
		ch.queue_free()
	var btns: Array[Button] = []
	for a: Variant in answers:
		var b := _button("Prompt" + String(a).replace(" ", ""), ScreenWords.choices("settings.answer", [a])[0], 120.0)  # l10n: ok (the name of a node)
		b.pressed.connect(_answer.bind(String(a)))
		_prompt_buttons.add_child(b)
		btns.append(b)
	for i in btns.size():
		var b := btns[i]
		b.focus_neighbor_top = b.get_path()
		b.focus_neighbor_bottom = b.get_path()
		b.focus_neighbor_left = btns[maxi(i - 1, 0)].get_path()
		b.focus_neighbor_right = btns[mini(i + 1, btns.size() - 1)].get_path()
		b.focus_previous = b.focus_neighbor_left
		b.focus_next = b.focus_neighbor_right
	_prompt_kind = kind
	_prompt_ctx = ctx
	_prompt_return = near
	var anchor: Node = near
	while anchor != null and anchor.get_parent() != self:
		anchor = anchor.get_parent()
	var at := anchor.get_index() + 1 if anchor != null else 0
	if _prompt.get_index() < at:
		at -= 1
	move_child(_prompt, at)
	_prompt.visible = true
	if take_focus and not btns.is_empty():
		btns[0].grab_focus()


func _answer(answer: String) -> void:
	if not is_prompt_open():
		return
	var kind := _prompt_kind
	var ctx := _prompt_ctx
	var back := _prompt_return
	_close_prompt()
	if is_capturing():
		cancel_capture(ScreenWords.w("settings.binding_kept"))
		return
	_dispatch(kind, ctx, answer)
	if back != null and is_instance_valid(back) and back.is_visible_in_tree():
		back.grab_focus()


func _close_prompt() -> void:
	if _prompt == null:
		return
	_prompt.visible = false
	_prompt_kind = ""
	_prompt_ctx = {}


func _dispatch(kind: String, ctx: Dictionary, answer: String) -> void:
	match kind:
		"clash":
			_resolve(answer, String(ctx["aid"]), String(ctx["tok"]), String(ctx["kind"]), int(ctx["index"]))
		"reset_all":
			if answer == "Reset All":
				reset_all()
			else:
				_status(ScreenWords.w("settings.nothing_changed"))
		"preset":
			if answer == "Use It":
				apply_preset(String(ctx["id"]))
			else:
				_status(ScreenWords.w("settings.nothing_changed"))


# ------------------------------------------------------------------ rows, presets, reset

func _flip_mode(aid: String) -> void:
	var want := not binder.is_toggle_mode(slot, aid)
	_set_mode(aid, want)
	_status("%s: %s." % [_label_of(aid), ScreenWords.w("settings.press_once_to_start_again_to") if want else ScreenWords.w("settings.active_while_held")])
	refresh()


func _set_mode(aid: String, use_toggle: bool) -> void:
	var key := "input.toggle_" + aid
	if write_pref.is_valid():
		write_pref.call(key, use_toggle)
	elif prefs != null:
		prefs.set_pref(slot, key, use_toggle)
	if binder.is_toggle_mode(slot, aid) != use_toggle:
		binder.set_hold_toggle_mode(slot, aid, use_toggle)


func _default_mode(aid: String) -> bool:
	if prefs == null:
		return false
	for pd: Dictionary in prefs.prefs_ordered:
		if String(pd.get("key", "")) == "input.toggle_" + aid:
			return bool(pd.get("default", false))
	return false


func _reset_row(aid: String) -> void:
	var was_default := binder.is_default_binding(slot, aid)
	binder.reset_action(slot, aid)
	if _can_toggle(aid) and binder.is_toggle_mode(slot, aid) != _default_mode(aid):
		_set_mode(aid, _default_mode(aid))
		was_default = false
	_status("%s is %s." % [_label_of(aid), ScreenWords.w("settings.already_as_at_first_2") if was_default else ScreenWords.w("settings.back_as_at_first")])
	_changed(aid)


func _ask_reset_all(btn: Button) -> void:
	_open_prompt(ScreenWords.w("settings.put_every_control_back_as_it"), ["Reset All", "Cancel"], "reset_all", {}, btn)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)


func reset_all() -> void:
	binder.reset_slot(slot)
	for aid: String in binder.toggleable_hold_actions:
		if _can_toggle(aid) and binder.is_toggle_mode(slot, aid) != _default_mode(aid):
			_set_mode(aid, _default_mode(aid))
	_status(ScreenWords.w("settings.every_control_is_back_as_it_was"))
	_changed("")


func _ask_preset(pid: String, btn: Button) -> void:
	var pre := InputBinder.load_preset(pid)
	_open_prompt(ScreenWords.w("settings.use_the_layout_it_replaces", {"label": String(pre.get("label", pid)), "doc": String(pre.get("doc", ""))}),
		["Use It", "Cancel"], "preset", {"id": pid}, btn)  # l10n: ok (ids of answers; the buttons ask settings.answer.*)


func apply_preset(pid: String) -> bool:
	var res := binder.apply_preset(slot, InputBinder.load_preset(pid))
	if not bool(res.get("ok", false)):
		_status(ScreenWords.w("settings.that_layout_cannot_be_used", {"error": String(res.get("error", ""))}))
		return false
	_status(ScreenWords.w("settings.layout_in_use", {"label": String(InputBinder.load_preset(pid).get("label", pid))}))
	_changed("")
	return true
