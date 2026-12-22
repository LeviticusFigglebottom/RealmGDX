extends Control
## The one Settings window (docs/UI_GODOT_AUDIT_SPEC.md S04), shared by the title screen and the pause menu.
## A gilt UiWindow (max 1040 x 760 du) with five tabs. Rows are built from the ClientPrefsStore schema, so every
## pref lands in exactly one tab; a change is applied at once and written to disk shortly after (and on close).
##
##   var win := SettingsWindow.new()
##   parent.add_child(win)
##   win.setup(prefs_store, player_slot, {dock = UiWindow.DOCK_RIGHT_OF, dock_reserve = 416.0, scrim_alpha = 0.0, scene = valley})
##   win.open("audio")
##
## Per player_slot; no singletons. It never writes Input.mouse_mode. Works with prefs == null (graphics quality,
## frame limit, camera view and text size still act on the scene; nothing is saved).

const UiWindow := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

signal closed
signal pref_changed(key: String, value: Variant)

const GRAPHICS_QUALITY_SCRIPT := "res://polish/graphics_quality.gd"
const MAX_SIZE := Vector2(1040, 760)
const SAVE_DELAY_S := 0.6

const TABS: Array[Dictionary] = [
	{"id": "display", "text": "Display & Graphics"},
	{"id": "audio", "text": "Audio"},
	{"id": "controls", "text": "Controls"},
	{"id": "accessibility", "text": "Accessibility"},
	{"id": "gameplay", "text": "Gameplay"},
]
## Schema group -> tab. A group that is not listed goes to Gameplay.
const GROUP_TABS := {
	"graphics": "display",
	"display": "display",
	"camera": "display",
	"audio": "audio",
	"input": "controls",
	"accessibility": "accessibility",
	"gameplay": "gameplay",
	"save": "gameplay",
}
const TAB_ALIASES := {"graphics": "display", "video": "display", "input": "controls", "save": "gameplay"}
const GROUP_HEADERS := {
	"graphics": "Graphics",
	"display": "Display",
	"camera": "Camera",
	"audio": "Volume",
	"input": "Mouse, Controller and Hold Toggles",
	"gameplay": "Combat and Presentation",
	"accessibility": "Readability",
	"save": "Autosave",
}
const PREF_LABELS := {
	"graphics.quality": "Graphics Quality",
	"graphics.render_scale": "Resolution of the World",
	"graphics.adaptive_scale": "Adaptive Resolution",
	"graphics.fps_cap": "Frame Rate Limit",
	"graphics.antialiasing": "Edge Smoothing",
	"graphics.shadows": "Sun and Moon Shadows",
	"graphics.lamp_shadows": "Lamp and Fire Shadows",
	"graphics.contact_shade": "Shade in Corners",
	"graphics.bounce_light": "Bounced Light",
	"graphics.glow": "Glow of Lights",
	"graphics.mist": "Mist and Light Shafts",
	"audio.master_volume": "Master Volume",
	"audio.music_volume": "Music Volume",
	"audio.sfx_volume": "Sound Effects Volume",
	"audio.voice_volume": "Voice Volume",
	"audio.ambience_volume": "World Ambience Volume",
	"input.mouse_sensitivity": "Mouse Sensitivity",
	"input.invert_y": "Invert Look Up and Down",
	"input.gamepad_deadzone": "Controller Stick Deadzone",
	"input.toggle_sprint": "Toggle Sprint",
	"input.toggle_crouch": "Toggle Crouch",
	"input.toggle_attack": "Toggle Heavy Attack",
	"input.toggle_block": "Toggle Guard",
	"input.toggle_yield": "Toggle Surrender",
	"input.toggle_spell_radial": "Toggle Spell Wheel",
	"camera.perspective": "Camera View",
	"camera.fov_deg": "First-Person Field of View",
	"camera.head_bob": "First-Person Walk Bob",
	"camera.fp_weapon_distance": "First-Person Weapon Distance",
	"camera.tp_fov_deg": "Third-Person Field of View",
	"camera.tp_shoulder_offset_m": "Shoulder Offset",
	"camera.tp_distance_m": "Camera Distance",
	"camera.lock_on_toggle": "Toggle Target Lock",
	"gameplay.aim_assist": "Aim Assist",
	"display.render_distance": "Draw Distance",
	"display.window_mode": "Window Mode",
	"display.vsync": "Vertical Sync",
	"display.ui_scale": "Interface Scale",
	"accessibility.text_size": "Text Size",
	"accessibility.motion_reduction": "Reduce Camera Motion",
	"accessibility.subtitles": "Dialogue Subtitles",
	"accessibility.bark_captions": "Ambient Voice Captions",
	"accessibility.caption_speaker_names": "Show Speaker Names",
	"accessibility.colour_blind_cues": "Colour-Vision Cues",
	"gameplay.combat_style": "Melee Combat Style",
	"gameplay.directional_assist": "Guard Turns By Itself",
	"gameplay.always_on_guard": "Always On Guard",
	"gameplay.guard_linger_s": "Stay On Guard After a Fight",
	"gameplay.gore": "Blood and Gore",
	"save.autosave_slots": "Autosaves Kept",
	"save.autosave_interval_min": "Timed Autosave",
	"save.autosave_min_gap_s": "Shortest Gap Between Autosaves",
	"save.autosave_on_travel": "Autosave After Travel",
	"save.autosave_on_sleep": "Autosave After Resting",
	"save.autosave_on_dungeon_entry": "Autosave Before Dungeons",
}
const PREF_DOCS := {
	"graphics.quality": "One choice for the whole picture. Detected: what this machine was found to manage.",
	"graphics.render_scale": "How finely the world is drawn. Menus and text are always sharp.",
	"graphics.adaptive_scale": "Lets the world's resolution dip for a moment when the graphics card is hard pressed.",
	"graphics.fps_cap": "Caps frames per second to keep the machine cool and quiet.",
	"graphics.antialiasing": "Softens the stair steps along edges.",
	"graphics.shadows": "How crisp the sun's shadows are and how far off they are drawn.",
	"graphics.lamp_shadows": "How many lamps and fires cast shadows at once.",
	"graphics.contact_shade": "Soft shade under eaves, in corners and between stones.",
	"graphics.bounce_light": "Sunlit ground lights the walls beside it. The heaviest option here.",
	"graphics.glow": "A soft halo round lit windows, lamps and spells.",
	"graphics.mist": "Drifting mist and shafts of light, in the places that have them.",
	"audio.master_volume": "Everything you hear, all at once.",
	"audio.music_volume": "Tavern lutes, travelling airs and battle themes.",
	"audio.sfx_volume": "Footsteps, steel, hearths and the sounds of these menus.",
	"audio.voice_volume": "Spoken dialogue and the voices of townsfolk.",
	"audio.ambience_volume": "Wind, rain, birdsong and room tone.",
	"input.mouse_sensitivity": "How quickly the view turns when the mouse moves.",
	"input.invert_y": "Push forward to look down, for mouse and controller.",
	"input.gamepad_deadzone": "Ignores slight thumbstick drift near the centre.",
	"input.toggle_sprint": "Press once to sprint instead of holding.",
	"input.toggle_crouch": "Press once to crouch instead of holding.",
	"input.toggle_attack": "Press once to charge a heavy strike instead of holding.",
	"input.toggle_block": "Press once to raise or lower your guard.",
	"input.toggle_yield": "Press once to offer surrender instead of holding.",
	"input.toggle_spell_radial": "Press once to open or close the spell wheel.",
	"camera.perspective": "Through your own eyes, or from over the shoulder.",
	"camera.fov_deg": "How wide the view is through your own eyes. 55 to 110 degrees.",
	"camera.head_bob": "A slight sway with each step in first person.",
	"camera.fp_weapon_distance": "Sets your hands and weapon further from the eye, so they take up less of the view.",
	"camera.tp_fov_deg": "How wide the view is from behind your hero. 40 to 70 degrees.",
	"camera.tp_shoulder_offset_m": "Sets the camera to the left or right of your hero. Zero is centred.",
	"camera.tp_distance_m": "How far behind your hero the camera sits. The mouse wheel changes it too.",
	"camera.lock_on_toggle": "Press once to lock onto a foe. Off: the lock holds only while the key is held.",
	"gameplay.aim_assist": "Nudges arrows and bolts toward a foe near the crosshair. The view never turns.",
	"display.render_distance": "How far terrain and landmarks are drawn.",
	"display.window_mode": "Windowed, borderless fullscreen or exclusive fullscreen.",
	"display.vsync": "Matches frames to the monitor so the picture does not tear.",
	"display.ui_scale": "Overall size of menus and banners.",
	"accessibility.text_size": "Text in books, dialogue and menus. 85% to 175%.",
	"accessibility.motion_reduction": "Softens camera shake, sprint zoom and walking sway.",
	"accessibility.subtitles": "Shows what is said in dialogue and narration.",
	"accessibility.bark_captions": "Short captions for nearby remarks and alarms.",
	"accessibility.caption_speaker_names": "Names who is speaking in each caption.",
	"accessibility.colour_blind_cues": "Adds shapes and symbols wherever colour carries meaning.",
	"gameplay.combat_style": "Simple: tap light, hold heavy. Directional: aim swings with the mouse.",
	"gameplay.directional_assist": "Directional melee: how often a guard on the wrong side still meets the blow.",
	"gameplay.always_on_guard": "Keep your weapon raised at all times. Off: it is carried relaxed until a fight is near.",
	"gameplay.guard_linger_s": "How long the weapon stays raised after the last sign of a fight.",
	"gameplay.gore": "How much blood and grim dressing a fight leaves behind.",
	"save.autosave_slots": "How many rotating autosaves each journey keeps.",
	"save.autosave_interval_min": "Minutes between timed autosaves. Zero turns them off.",
	"save.autosave_min_gap_s": "The least time between two automatic saves.",
	"save.autosave_on_travel": "Save on arriving in a new settlement.",
	"save.autosave_on_sleep": "Save after resting at an inn or hearth.",
	"save.autosave_on_dungeon_entry": "Save before going down into a crypt or barrow.",
}
const ENUM_LABELS := {
	"auto": "Detected",
	"preset": "As the Preset",
	"on": "On",
	"2x": "2x",
	"4x": "4x",
	"50": "50%",
	"60": "60%",
	"75": "75%",
	"85": "85%",
	"100": "100%",
	"first_person": "First Person",
	"third_person": "Third Person",
	"windowed": "Windowed",
	"borderless": "Borderless Fullscreen",
	"fullscreen": "Fullscreen",
	"off": "Off",
	"deuteranopia": "Deuteranopia",
	"protanopia": "Protanopia",
	"tritanopia": "Tritanopia",
	"high_contrast_symbols": "High-Contrast Symbols",
	"simple": "Simple",
	"directional": "Directional",
	"low": "Low",
	"full": "Full",
}
const QUALITY_PRESETS: Array[String] = ["Low", "Medium", "High", "Ultra"]
const QUALITY_RENDER_DISTANCE := {"Low": 128, "Medium": 192, "High": 256, "Ultra": 384}
const FPS_CAP_VALUES: Array[int] = [0, 30, 60, 90, 120, 144]
const FPS_CAP_LABELS: Array[String] = ["Uncapped", "30 FPS", "60 FPS", "90 FPS", "120 FPS", "144 FPS"]
## Used when there is no ClientPrefsStore: the rows that can still act on the scene.
const FALLBACK_DEFS: Array[Dictionary] = [
	{"key": "camera.perspective", "type": "enum", "default": "first_person", "values": ["first_person", "third_person"],
		"group": "camera", "needs_scene": true},
	{"key": "accessibility.text_size", "type": "float", "default": 1.0, "range": [0.85, 1.75], "step": 0.05, "unit": "x",
		"group": "accessibility"},
]
const BINDING_GROUPS: Array[String] = ["movement", "camera", "combat", "magic", "world", "ui", "dialogue", "menu"]
const BINDING_GROUP_HEADERS := {
	"movement": "Movement", "camera": "Camera", "combat": "Combat", "magic": "Magic", "world": "The World",
	"ui": "Screens", "dialogue": "Conversation", "menu": "Menus",
}

var prefs: ClientPrefsStore = null
var player_slot: int = 0
var scene: Node = null
var input_binder: InputBinder = null
var is_host: bool = true
## False keeps every change in memory only (automated runs must not write the player's files).
var persist: bool = true

var _opts: Dictionary = {}
var _win: UiWindow = null
var _pages: Dictionary = {}          # tab id -> ScrollContainer
var _page_boxes: Dictionary = {}     # tab id -> VBoxContainer
var _rows: Dictionary = {}           # pref key -> {type, def, slider?, value_label?, toggle?, option?, values?}
var _local: Dictionary = {}          # values kept here when prefs == null
var _opt_quality: OptionButton = null
var _opt_fps: OptionButton = null
var _lbl_detected: Label = null
var _status: Label = null
var _btn_defaults: Button = null
var _preview: Label = null
var _save_timer: Timer = null
var _text_scale: float = 1.0
var _dirty_slot: bool = false
var _dirty_host: bool = false
var _syncing: bool = false
var _dragging_text: bool = false
var _defaults_armed_ms: int = -1
var _is_setup: bool = false


func _init() -> void:
	name = "SettingsWindow"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	_flush_save()


## opts: dock (UiWindow dock const), dock_reserve (du), scrim_alpha, scene (the live game scene), input_binder,
## text_scale, close_text, is_host (default true), persist (default true; forced off in an automated scene).
func setup(p_prefs: ClientPrefsStore, p_player_slot: int, opts: Dictionary = {}) -> void:
	prefs = p_prefs
	player_slot = p_player_slot
	_opts = opts.duplicate()
	scene = opts.get("scene", null) as Node
	var ib: Variant = opts.get("input_binder", null)
	if ib == null and scene != null:
		ib = scene.get("input_binder")
	input_binder = ib as InputBinder if ib is InputBinder else null
	is_host = bool(opts.get("is_host", true))
	persist = bool(opts.get("persist", true))
	if scene != null and scene.has_method(&"is_automated_mode") and bool(scene.call(&"is_automated_mode")):
		persist = false
	if opts.has("text_scale"):
		_text_scale = Metrics.text_scale(float(opts["text_scale"]))
	else:
		var ts: Variant = _read("accessibility.text_size")
		_text_scale = Metrics.text_scale(float(ts)) if (ts is float or ts is int) else 1.0
	_is_setup = true
	_build()


func open(tab_id: String = "") -> void:
	if not _is_setup:
		setup(null, 0, {})
	_refresh_all()
	if tab_id != "":
		select_tab(tab_id)
	else:
		_show_page(active_tab())
	_set_status("Changes are kept as you make them.")
	_disarm_defaults()
	visible = true
	_fit_tabs.call_deferred()
	_focus_active_tab.call_deferred()


func close() -> void:
	if not visible:
		return
	_flush_save()
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func select_tab(tab_id: String) -> void:
	if _win == null:
		return
	var id := String(TAB_ALIASES.get(tab_id, tab_id))
	if not (id in tab_ids()):
		return
	_win.select_tab(id, true)


func active_tab() -> String:
	return String(_win.active_tab()) if _win != null else ""


func tab_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Dictionary in TABS:
		out.append(String(t["id"]))
	return out


func cycle_tab(dir: int) -> void:
	if _win != null:
		_win.cycle_tab(dir)
		_focus_active_tab()


func window_rect() -> Rect2:
	return _win.window_rect() if _win != null else Rect2()


func set_text_scale(s: float) -> void:
	_text_scale = Metrics.text_scale(s)
	if _win == null:
		return
	_win.configure({"text_scale": _text_scale})
	_apply_font_floors()
	_fit_tabs.call_deferred()


## The tab a pref key is shown in ("" when the key is unknown).
func tab_for_pref(key: String) -> String:
	if not _rows.has(key):
		return ""
	return String((_rows[key] as Dictionary).get("tab", ""))


func pref_keys() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in _rows.keys():
		out.append(k)
	return out


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if _pressed(event, &"menu_tab_prev"):
		cycle_tab(-1)
	elif _pressed(event, &"menu_tab_next"):
		cycle_tab(1)
	elif _pressed(event, &"menu_back") or _pressed(event, &"ui_cancel"):
		close()
	else:
		return
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


static func _pressed(event: InputEvent, action: StringName) -> bool:
	return InputMap.has_action(action) and event.is_action_pressed(action)


# ------------------------------------------------------------------ build

func _build() -> void:
	if _win != null:
		remove_child(_win)
		_win.queue_free()
	_pages.clear()
	_page_boxes.clear()
	_rows.clear()
	_opt_quality = null
	_opt_fps = null
	_preview = null

	if _save_timer == null:
		_save_timer = Timer.new()
		_save_timer.name = "SaveTimer"
		_save_timer.one_shot = true
		_save_timer.wait_time = SAVE_DELAY_S
		_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		_save_timer.timeout.connect(_flush_save)
		add_child(_save_timer)

	_win = UiWindow.new()
	_win.name = "SettingsFrame"
	_win.configure({
		"realm_material": "menu_gilt",
		"max_size": MAX_SIZE,
		"dock": int(_opts.get("dock", UiWindow.DOCK_CENTER)),
		"dock_reserve": float(_opts.get("dock_reserve", 0.0)),
		"scrim_alpha": float(_opts.get("scrim_alpha", 0.5)),
		"text_scale": _text_scale,
		"close_text": String(_opts.get("close_text", "Close")),
	})
	add_child(_win)
	_win.set_title("Settings", "")
	_win.close_requested.connect(close)
	_win.tab_selected.connect(_show_page)
	_win.close_button.name = "SettingsCloseButton"

	var body: VBoxContainer = _win.content()
	for t: Dictionary in TABS:
		var id := String(t["id"])
		var scroll := ScrollContainer.new()
		scroll.name = "SettingsPage_" + id
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		scroll.visible = false
		body.add_child(scroll)
		var pad := MarginContainer.new()
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_theme_constant_override(&"margin_left", 6)
		pad.add_theme_constant_override(&"margin_right", 18)
		pad.add_theme_constant_override(&"margin_top", 4)
		pad.add_theme_constant_override(&"margin_bottom", 8)
		scroll.add_child(pad)
		var box := VBoxContainer.new()
		box.name = "Rows"
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override(&"separation", 6)
		pad.add_child(box)
		_pages[id] = scroll
		_page_boxes[id] = box

	_build_graphics_rows(_page_boxes["display"])
	_build_pref_rows()
	_build_bindings(_page_boxes["controls"])
	_build_preview(_page_boxes["accessibility"])
	for id: String in _page_boxes.keys():
		var b := _page_boxes[id] as VBoxContainer
		if b.get_child_count() == 0:
			_add_note(b, "These settings travel with a journey. Begin or continue one to change them.")

	_status = Label.new()
	_status.name = "SettingsStatus"
	_status.theme_type_variation = &"SubtitleLabel"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.custom_minimum_size = Vector2(200, 0)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_win.footer_row.add_child(_status)
	_btn_defaults = Button.new()
	_btn_defaults.name = "RestoreDefaultsButton"
	_btn_defaults.text = "Restore Defaults"
	_btn_defaults.focus_mode = Control.FOCUS_ALL
	_btn_defaults.visible = prefs != null
	_btn_defaults.pressed.connect(_on_defaults_pressed)
	_win.footer_row.add_child(_btn_defaults)
	_win.footer_row.visible = true

	_win.set_tabs(TABS, "display")
	_show_page("display")
	_apply_font_floors()
	_refresh_all()


func _section(box: VBoxContainer, text: String) -> void:
	if box.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
	var hdr := Label.new()
	hdr.text = text.to_upper()
	hdr.theme_type_variation = &"SectionLabel"
	box.add_child(hdr)
	var rule := HSeparator.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)


func _add_note(box: VBoxContainer, text: String) -> void:
	var note := Label.new()
	note.theme_type_variation = &"SubtitleLabel"
	note.text = text
	note.custom_minimum_size = Vector2(240, 0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)


## One settings row: label and a one-line description on the left, the control and its value on the right.
## Returns the HBox the caller puts the control in.
func _row(box: VBoxContainer, row_name: String, label_text: String, doc: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, 54)
	row.add_theme_constant_override(&"separation", 24)
	box.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_theme_constant_override(&"separation", 0)
	row.add_child(left)
	var lbl := Label.new()
	lbl.name = "RowLabel"
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(200, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(lbl)
	if doc != "":
		var doc_lbl := Label.new()
		doc_lbl.name = "RowDoc"
		doc_lbl.text = doc
		doc_lbl.theme_type_variation = &"SubtitleLabel"
		doc_lbl.custom_minimum_size = Vector2(200, 0)
		doc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		doc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(doc_lbl)
	var right := HBoxContainer.new()
	right.name = "RowControl"
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.alignment = BoxContainer.ALIGNMENT_END
	right.custom_minimum_size = Vector2(336, 0)
	right.add_theme_constant_override(&"separation", 12)
	row.add_child(right)
	return right


func _option(names: Array) -> OptionButton:
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(260, 42)
	ob.focus_mode = Control.FOCUS_ALL
	ob.clip_text = true
	for n: Variant in names:
		ob.add_item(String(n))
	return ob


func _build_graphics_rows(box: VBoxContainer) -> void:
	_section(box, "Graphics")
	if prefs != null and prefs.has_pref("graphics.quality"):
		_build_detected_row(box)
		return                                    # the options themselves are rows of the preferences (group "graphics")
	var q := _row(box, "GraphicsRow_quality", "Graphics Quality", "One preset for shadows, foliage, lights and draw distance.")
	_opt_quality = _option(QUALITY_PRESETS)
	_opt_quality.name = "GraphicsOption_quality"
	_opt_quality.item_selected.connect(_on_quality_selected)
	q.add_child(_opt_quality)
	var f := _row(box, "GraphicsRow_fps_cap", "Frame Rate Limit", "Caps frames per second to keep the machine cool and quiet.")
	_opt_fps = _option(FPS_CAP_LABELS)
	_opt_fps.name = "GraphicsOption_fps_cap"
	_opt_fps.item_selected.connect(_on_fps_selected)
	f.add_child(_opt_fps)


## What was found on this machine, in plain words, and the button that finds it again.
func _build_detected_row(box: VBoxContainer) -> void:
	var r := _row(box, "GraphicsRow_detected", "This Machine", _detected_words())
	_lbl_detected = (r.get_parent() as Node).find_child("RowDoc", true, false) as Label
	var b := Button.new()
	b.name = "DetectAgain"
	b.text = "Detect Again"
	b.custom_minimum_size = Vector2(200, 42)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(_on_detect_again)
	r.add_child(b)


func _detected_words() -> String:
	return GraphicsAuto.result_words(GraphicsAuto.load_result(), GraphicsAuto.rules())


func _on_detect_again() -> void:
	if DisplayServer.get_name() == "headless":
		return
	GraphicsAuto.forget()
	GraphicsAuto.detect()
	_write("graphics.quality", "auto")
	_refresh_row("graphics.quality")
	_after_change("graphics.quality", "auto")
	var meter := scene.get_node_or_null(GraphicsMeter.NODE_NAME) as GraphicsMeter if scene != null and is_instance_valid(scene) else null
	if meter != null:
		if not meter.measured.is_connected(_on_measured):
			meter.measured.connect(_on_measured)
		meter.start()
		_set_status("Measuring. This takes a few seconds.")
	_lbl_detected.text = _detected_words()


func _on_measured(_res: Dictionary) -> void:
	if _lbl_detected != null and is_instance_valid(_lbl_detected):
		_lbl_detected.text = _detected_words()
	_set_status("Measured.")


func _defs_by_group() -> Array:
	# -> [[group_id, header, [pref def, ...]], ...] in schema order
	var out: Array = []
	if prefs != null:
		var seen := {}
		for g: Dictionary in prefs.groups_ordered:
			var gid := String(g.get("id", ""))
			seen[gid] = true
			out.append([gid, String(GROUP_HEADERS.get(gid, g.get("label", gid.capitalize()))), prefs.prefs_in_group(gid)])
		# Prefs whose group the schema's group list does not name still get a row (in Gameplay).
		var stray := {}
		for pd: Dictionary in prefs.prefs_ordered:
			var gid := String(pd.get("group", ""))
			if not seen.has(gid):
				if not stray.has(gid):
					stray[gid] = []
				(stray[gid] as Array).append(pd.duplicate(true))
		for gid: String in stray.keys():
			out.append([gid, String(GROUP_HEADERS.get(gid, gid.capitalize() if gid != "" else "Other")), stray[gid]])
	else:
		for pd: Dictionary in FALLBACK_DEFS:
			if bool(pd.get("needs_scene", false)) and (scene == null or not scene.has_method(&"toggle_camera_view")):
				continue
			var gid := String(pd["group"])
			out.append([gid, String(GROUP_HEADERS.get(gid, gid.capitalize())), [pd.duplicate(true)]])
	return out


func _build_pref_rows() -> void:
	for entry: Array in _defs_by_group():
		var gid := String(entry[0])
		var defs: Array = entry[2]
		if defs.is_empty():
			continue
		var tab := String(GROUP_TABS.get(gid, "gameplay"))
		var box := _page_boxes[tab] as VBoxContainer
		if gid != "graphics":                      # its header stands over the detected row already
			_section(box, String(entry[1]))
		for pd: Dictionary in defs:
			if String(pd["key"]) == "display.render_distance" and prefs != null and prefs.has_pref("graphics.quality"):
				continue                               # it only ever stood for the preset, which has its own row now
			_build_pref_row(box, tab, pd)


func _build_pref_row(box: VBoxContainer, tab: String, pd: Dictionary) -> void:
	var key := String(pd["key"])
	if _rows.has(key):
		return
	var ptype := String(pd.get("type", ""))
	var editable := String(pd.get("scope", "per_player")) != "host" or is_host
	var doc := String(PREF_DOCS.get(key, _clean_doc(String(pd.get("doc", "")))))
	if not editable:
		doc = "Set by the host of this journey."
	var right := _row(box, "PrefRow_" + key.replace(".", "_"), _label_for(key), doc)
	var rec := {"type": ptype, "def": pd, "tab": tab}
	match ptype:
		"bool":
			var cb := CheckButton.new()
			cb.name = "Toggle"
			cb.text = "Off"
			cb.focus_mode = Control.FOCUS_ALL
			cb.disabled = not editable
			cb.custom_minimum_size = Vector2(120, 42)
			cb.toggled.connect(func(on: bool) -> void:
				cb.text = "On" if on else "Off"
				if _syncing:
					return
				var res := _write(key, on)
				if bool(res.get("ok", false)):
					_after_change(key, res["value"]))
			right.add_child(cb)
			rec["toggle"] = cb
		"float", "int":
			var rng: Array = pd.get("range", [0.0, 1.0])
			var sl := HSlider.new()
			sl.name = "Slider"
			sl.min_value = float(rng[0])
			sl.max_value = float(rng[1])
			sl.step = float(pd.get("step", 1.0 if ptype == "int" else 0.05))
			sl.rounded = ptype == "int"
			sl.custom_minimum_size = Vector2(240, 32)
			sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sl.focus_mode = Control.FOCUS_ALL
			sl.scrollable = false  # the wheel scrolls the page, never a value under the cursor
			sl.editable = editable
			var val := Label.new()
			val.name = "Value"
			val.custom_minimum_size = Vector2(84, 0)
			val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			sl.value_changed.connect(func(v: float) -> void:
				if _syncing:
					return
				var raw: Variant = int(round(v)) if ptype == "int" else v
				var res := _write(key, raw)
				if bool(res.get("ok", false)):
					val.text = _format_value(pd, res["value"])
					_after_change(key, res["value"]))
			if key == "accessibility.text_size":
				# Rescaling this window under the cursor would move the slider being dragged.
				sl.drag_started.connect(func() -> void: _dragging_text = true)
				sl.drag_ended.connect(func(_changed: bool) -> void:
					_dragging_text = false
					var cur: Variant = _read(key)
					if cur is float or cur is int:
						set_text_scale(float(cur)))
			right.add_child(sl)
			right.add_child(val)
			rec["slider"] = sl
			rec["value_label"] = val
		"enum":
			var values: Array = pd.get("values", pd.get("options", []))
			var names: Array = []
			for v: Variant in values:
				names.append(String(ENUM_LABELS.get(String(v), String(v).replace("_", " ").capitalize())))
			var ob := _option(names)
			ob.name = "Option"
			ob.disabled = not editable
			ob.item_selected.connect(func(idx: int) -> void:
				if _syncing or idx < 0 or idx >= values.size():
					return
				var res := _write(key, String(values[idx]))
				if bool(res.get("ok", false)):
					_after_change(key, res["value"]))
			right.add_child(ob)
			rec["option"] = ob
			rec["values"] = values
		_:
			var unknown := Label.new()
			unknown.text = str(_read(key))
			right.add_child(unknown)
	_rows[key] = rec


func _build_bindings(box: VBoxContainer) -> void:
	if input_binder == null:
		return
	var by_group := {}
	for a: Dictionary in input_binder.actions_ordered:
		var g := String(a.get("group", ""))
		if not (g in BINDING_GROUPS):
			continue
		if not by_group.has(g):
			by_group[g] = []
		(by_group[g] as Array).append(a)
	if by_group.is_empty():
		return
	_section(box, "Key Bindings")
	_add_note(box, "Keyboard and mouse first, then the controller button in brackets.")
	for g: String in BINDING_GROUPS:
		if not by_group.has(g):
			continue
		var hdr := Label.new()
		hdr.text = String(BINDING_GROUP_HEADERS.get(g, g.capitalize()))
		hdr.theme_type_variation = &"HeadingLabel"
		box.add_child(hdr)
		var grid := GridContainer.new()
		grid.name = "Bindings_" + g
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override(&"h_separation", 24)
		grid.add_theme_constant_override(&"v_separation", 6)
		box.add_child(grid)
		for a: Dictionary in by_group[g]:
			var aid := String(a.get("id", ""))
			var a_lbl := Label.new()
			a_lbl.text = String(a.get("label", aid.replace("_", " ").capitalize()))
			a_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			a_lbl.custom_minimum_size = Vector2(220, 0)
			a_lbl.clip_text = true
			a_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			grid.add_child(a_lbl)
			var k_lbl := Label.new()
			k_lbl.name = "Binding_" + aid
			k_lbl.text = input_binder.get_binding_display(player_slot, aid)
			k_lbl.custom_minimum_size = Vector2(260, 0)
			k_lbl.clip_text = true
			k_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			k_lbl.add_theme_color_override(&"font_color", Art.accent("menu_gilt"))
			grid.add_child(k_lbl)
			var m_lbl := Label.new()
			m_lbl.name = "Mode_" + aid
			m_lbl.theme_type_variation = &"SubtitleLabel"
			m_lbl.custom_minimum_size = Vector2(72, 0)
			m_lbl.text = _binding_mode(aid)
			grid.add_child(m_lbl)


func _binding_mode(action_id: String) -> String:
	if input_binder == null:
		return ""
	if input_binder.is_toggle_mode(player_slot, action_id):
		return "Toggle"
	return "Hold" if (action_id in input_binder.toggleable_hold_actions) else "Press"


func _build_preview(box: VBoxContainer) -> void:
	if not _rows.has("accessibility.text_size"):
		return
	_section(box, "Sample")
	var panel := PanelContainer.new()
	panel.name = "TextSizePreview"
	panel.theme_type_variation = &"InnerRecessPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(panel)
	_preview = Label.new()
	_preview.name = "PreviewText"
	_preview.text = "The hearth burns steady while the chronicle keeps count."
	_preview.custom_minimum_size = Vector2(240, 0)
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_preview)


# ------------------------------------------------------------------ values

static func _label_for(key: String) -> String:
	if PREF_LABELS.has(key):
		return String(PREF_LABELS[key])
	var leaf := key.get_slice(".", 1) if key.find(".") >= 0 else key
	return leaf.replace("_", " ").capitalize()


static func _clean_doc(raw: String) -> String:
	var clean := raw.strip_edges()
	var cut := clean.find("(")
	if cut > 0:
		clean = clean.substr(0, cut).strip_edges()
	return clean


static func _format_value(pd: Dictionary, v: Variant) -> String:
	var key := String(pd.get("key", ""))
	var unit := String(pd.get("unit", ""))
	var f := float(v)
	if key == "save.autosave_interval_min" and int(round(f)) == 0:
		return "Off"
	match unit:
		"gain", "scale":
			return "%d%%" % int(round(f * 100.0))
		"deg":
			return "%d°" % int(round(f))
		"x":
			return ("%.2fx" % f) if key == "input.mouse_sensitivity" else ("%d%%" % int(round(f * 100.0)))
		"m":
			# Whole metres for distances stepped in metres; camera offsets step in centimetres.
			var step := float(pd.get("step", 1.0))
			if step >= 1.0:
				return "%d m" % int(round(f))
			return ("%.2f m" % f) if step < 0.1 else ("%.1f m" % f)
		"min":
			return "%d min" % int(round(f))
		"s":
			return "%d s" % int(round(f))
		"slots":
			return "%d" % int(round(f))
	if String(pd.get("type", "")) == "int":
		return "%d" % int(round(f))
	return "%.2f" % f


func _read(key: String) -> Variant:
	if prefs != null:
		return prefs.get_pref(player_slot, key) if prefs.has_pref(key) else null
	if _local.has(key):
		return _local[key]
	for pd: Dictionary in FALLBACK_DEFS:
		if String(pd["key"]) == key:
			return pd["default"]
	return null


func _write(key: String, value: Variant) -> Dictionary:
	if prefs != null:
		return prefs.set_pref(player_slot, key, value, true, is_host)
	_local[key] = value
	return {"ok": true, "value": value}


func _refresh_all() -> void:
	_syncing = true
	for key: String in _rows.keys():
		_refresh_row(key)
	if _opt_quality != null:
		var qi := QUALITY_PRESETS.find(_current_quality())
		_opt_quality.select(qi if qi >= 0 else 2)
	if _opt_fps != null:
		_opt_fps.select(FPS_CAP_VALUES.find(Engine.max_fps))
	_syncing = false


func _refresh_row(key: String) -> void:
	var rec: Dictionary = _rows[key]
	var v: Variant = _read(key)
	if key == "camera.perspective" and scene != null and is_instance_valid(scene) and scene.has_method(&"current_camera_label"):
		v = "third_person" if String(scene.call(&"current_camera_label")).find("3rd") >= 0 else "first_person"
	if v == null:
		return
	var was := _syncing
	_syncing = true
	match String(rec["type"]):
		"bool":
			var cb := rec["toggle"] as CheckButton
			cb.set_pressed_no_signal(bool(v))
			cb.text = "On" if bool(v) else "Off"
		"float", "int":
			(rec["slider"] as HSlider).set_value_no_signal(float(v))
			(rec["value_label"] as Label).text = _format_value(rec["def"], v)
		"enum":
			var idx := (rec["values"] as Array).find(String(v))
			if idx >= 0:
				(rec["option"] as OptionButton).select(idx)
	_syncing = was


func _after_change(key: String, value: Variant) -> void:
	var pd: Dictionary = (_rows[key] as Dictionary).get("def", {}) if _rows.has(key) else {}
	if String(pd.get("scope", "per_player")) == "host":
		_dirty_host = true
	else:
		_dirty_slot = true
	_apply_live(key, value)
	pref_changed.emit(key, value)
	if key == "accessibility.text_size" and not _dragging_text:
		set_text_scale(float(value))
	_disarm_defaults()
	_set_status("Changes are kept as you make them.")
	if persist and prefs != null and _save_timer != null and _save_timer.is_inside_tree():
		_save_timer.start(SAVE_DELAY_S)


func _apply_live(key: String, value: Variant) -> void:
	var headless := DisplayServer.get_name() == "headless"
	if prefs != null and (key.begins_with("graphics.") or key == "display.vsync") and prefs.has_pref("graphics.quality"):
		GraphicsQuality.apply_prefs(prefs, player_slot, scene if scene != null and is_instance_valid(scene) else null, get_viewport())
	if key == "display.vsync" and not headless:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(value) else DisplayServer.VSYNC_DISABLED)
	elif key == "display.window_mode" and not headless:
		match String(value):
			"windowed":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			"borderless":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if key.begins_with("input.") and input_binder != null and prefs != null:
		input_binder.sync_from_client_prefs(player_slot, prefs)
		_refresh_binding_modes()
	if scene == null or not is_instance_valid(scene):
		return
	if key == "camera.perspective":
		_sync_live_camera(String(value))
	var pc: Variant = scene.get("player_ctrl")
	if pc is Object and is_instance_valid(pc) and (pc as Object).has_method(&"apply_client_prefs"):
		(pc as Object).call(&"apply_client_prefs")
	if key.begins_with("accessibility.") and prefs != null:
		var orch: Variant = scene.get("hud_orchestrator")
		if orch is Object and is_instance_valid(orch) and (orch as Object).has_method(&"apply_client_prefs"):
			(orch as Object).call(&"apply_client_prefs", prefs)


func _sync_live_camera(want: String) -> void:
	if not scene.has_method(&"toggle_camera_view") or not scene.has_method(&"current_camera_label"):
		return
	var live_third := String(scene.call(&"current_camera_label")).find("3rd") >= 0
	if (want == "third_person") != live_third:
		scene.call(&"toggle_camera_view")


func _refresh_binding_modes() -> void:
	if input_binder == null or not _page_boxes.has("controls"):
		return
	for a: Dictionary in input_binder.actions_ordered:
		var aid := String(a.get("id", ""))
		var m := (_page_boxes["controls"] as Node).find_child("Mode_" + aid, true, false) as Label
		if m != null:
			m.text = _binding_mode(aid)


# ------------------------------------------------------------------ graphics

func _gq_script() -> Script:
	if not ResourceLoader.exists(GRAPHICS_QUALITY_SCRIPT):
		return null
	return ResourceLoader.load(GRAPHICS_QUALITY_SCRIPT) as Script


func _current_quality() -> String:
	var gq := _gq_script()
	if gq != null and gq.has_method(&"get_current_preset_name"):
		return String(gq.call(&"get_current_preset_name"))
	return "High"


func _on_quality_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= QUALITY_PRESETS.size():
		return
	var preset := QUALITY_PRESETS[idx]
	if prefs != null and prefs.has_pref("display.render_distance"):
		var res := prefs.set_pref(player_slot, "display.render_distance", int(QUALITY_RENDER_DISTANCE[preset]), true, is_host)
		if bool(res.get("ok", false)):
			if _rows.has("display.render_distance"):
				_refresh_row("display.render_distance")
			_after_change("display.render_distance", res["value"])
	var gq := _gq_script()
	if gq != null and gq.has_method(&"apply_preset"):
		if scene != null and is_instance_valid(scene):
			gq.call(&"apply_preset", preset.to_lower(), get_viewport())
		else:
			gq.call(&"apply_preset", preset.to_lower())
	pref_changed.emit("graphics.quality", preset)


func _on_fps_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= FPS_CAP_VALUES.size():
		return
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = FPS_CAP_VALUES[idx]
	pref_changed.emit("graphics.fps_cap", FPS_CAP_VALUES[idx])


# ------------------------------------------------------------------ defaults, saving, status

func _on_defaults_pressed() -> void:
	if prefs == null:
		return
	var now := Time.get_ticks_msec()
	if _defaults_armed_ms < 0 or now - _defaults_armed_ms > 6000:
		_defaults_armed_ms = now
		_btn_defaults.text = "Press Again to Restore"
		_set_status("This puts every setting on these tabs back as it was at first.")
		return
	_disarm_defaults()
	prefs.reset_slot(player_slot)
	if input_binder != null:
		input_binder.reset_slot(player_slot)
		input_binder.sync_from_client_prefs(player_slot, prefs)
	_dirty_slot = true
	_refresh_all()
	for key: String in _rows.keys():
		var pd: Dictionary = (_rows[key] as Dictionary)["def"]
		if String(pd.get("scope", "per_player")) == "host":
			continue
		var v: Variant = _read(key)
		_apply_live(key, v)
		pref_changed.emit(key, v)
	var ts: Variant = _read("accessibility.text_size")
	if ts is float or ts is int:
		set_text_scale(float(ts))
	_flush_save()
	_set_status("Defaults restored.")


func _disarm_defaults() -> void:
	_defaults_armed_ms = -1
	if _btn_defaults != null:
		_btn_defaults.text = "Restore Defaults"


func _flush_save() -> void:
	if _save_timer != null and is_instance_valid(_save_timer) and not _save_timer.is_stopped():
		_save_timer.stop()
	if not persist or prefs == null:
		_dirty_slot = false
		_dirty_host = false
		return
	var ok := true
	if _dirty_slot:
		ok = bool(prefs.save_slot(player_slot).get("ok", false)) and ok
		if input_binder != null:
			input_binder.save_slot(player_slot)
		_dirty_slot = false
	if _dirty_host and is_host:
		ok = bool(prefs.save_host().get("ok", false)) and ok
	_dirty_host = false
	if not ok:
		_set_status("These settings could not be written to disk.")


func _set_status(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


# ------------------------------------------------------------------ presentation

func _show_page(id: String) -> void:
	for pid: String in _pages.keys():
		(_pages[pid] as Control).visible = pid == id
	# Keep keyboard focus on the open tab's pennant when focus was on the tab row.
	var vp := get_viewport()
	var owner_ctl := vp.gui_get_focus_owner() if vp != null else null
	if owner_ctl != null and _win != null and owner_ctl.get_parent() == _win.tab_row:
		_focus_active_tab()


func _focus_active_tab() -> void:
	if _win == null or not visible or not is_inside_tree():
		return
	for ch in _win.tab_row.get_children():
		var b := ch as Button
		if b != null and String(b.get_meta(&"tab_id", "")) == active_tab():
			b.grab_focus()
			return


## Buttons carry body-size text (16 du floor); the kit's button face is 15 du at text size 1.0.
func _apply_font_floors() -> void:
	if _win == null:
		return
	var btn_px := Metrics.font(16, _text_scale, Metrics.FLOOR_BODY)
	for b: Button in [_win.close_button, _btn_defaults]:
		if b != null:
			b.add_theme_font_size_override(&"font_size", btn_px)
	for rec: Dictionary in _rows.values():
		for k: String in ["option", "toggle"]:
			if rec.has(k):
				(rec[k] as Control).add_theme_font_size_override(&"font_size", Metrics.font(17, _text_scale, Metrics.FLOOR_BODY))
	for ob: OptionButton in [_opt_quality, _opt_fps]:
		if ob != null:
			ob.add_theme_font_size_override(&"font_size", Metrics.font(17, _text_scale, Metrics.FLOOR_BODY))


## Pennant tabs share the row by the length of their names; the face shrinks (never under 13 du) if the row is
## too narrow for all five at the wanted size.
func _fit_tabs() -> void:
	if _win == null or not is_inside_tree():
		return
	var tabs: Array[Button] = []
	for ch in _win.tab_row.get_children():
		if ch is Button:
			tabs.append(ch as Button)
	if tabs.is_empty():
		return
	var row_w: float = _win.tab_row.size.x
	if row_w <= 1.0:
		row_w = _win.window_rect().size.x - 140.0
	var sep := float(_win.tab_row.get_theme_constant(&"separation"))
	var px := Metrics.font(16, _text_scale, Metrics.FLOOR_BODY)
	var widths: Array[float] = []
	while true:
		widths.clear()
		var total := sep * float(tabs.size() - 1)
		for b: Button in tabs:
			var font := b.get_theme_font(&"font")
			var sb := b.get_theme_stylebox(&"normal")
			var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + sb.get_minimum_size().x + 4.0
			widths.append(w)
			total += w
		if total <= row_w or px <= 13:
			break
		px -= 1
	for i in tabs.size():
		tabs[i].add_theme_font_size_override(&"font_size", px)
		tabs[i].size_flags_stretch_ratio = widths[i]
		tabs[i].tooltip_text = tabs[i].text
