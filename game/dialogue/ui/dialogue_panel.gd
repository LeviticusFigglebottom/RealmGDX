class_name DialoguePanel
extends CanvasLayer
## A framed, culture-skinned conversation panel for one local player (per-player UI state; one panel per local slot).
## Screen-space, so it reads the same in the first-person and the top-down camera. Follows docs/UI_STYLE.md §2–§4:
##   - Skin follows the speaker's culture (`speaker_culture`), falling back to place culture / default_culture / neutral,
##     with dark-place override (`is_dark_place` / `place_kind`) via UiSkin.resolve_skin_id().
##   - Hard rules enforced: upright text only, >= 26 px frame clearance from live JSON skin, EB Garamond body,
##     Cinzel labels, culture display font for speaker header & choices, WCAG >= 4.5:1 contrast, scrollable body.
##
##   panel.player_id = <player Person id>
##   panel.show_response(resp)          # DialogueService.response(player_id, resp) for this player
##   panel.choice_selected(npc, choice) # -> send GameCommand dialogue_choice {npc, choice} on the bus
##   InputMap actions dialogue_choice_1..9 pick a choice, dialogue_close / menu_back / pause = farewell; mouse clicks work too.
## The panel never calls the sim; it only emits the choice.

signal choice_selected(npc: int, choice: String)

const SkinLib := preload("res://ui/ui_skin.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const MAX_LINES := 4
## Lower-third panel (docs/UI_GODOT_AUDIT_SPEC.md S24): never wider than this, never taller than this share of the canvas.
const MAX_PANEL_W := 900.0
const MAX_PANEL_H_FRAC := 0.42
const BODY_FONT_DU := 18.0
const BODY_FONT_FLOOR := 17
const CHOICE_ACTIONS: Array[StringName] = [
	&"dialogue_choice_1",
	&"dialogue_choice_2",
	&"dialogue_choice_3",
	&"dialogue_choice_4",
	&"dialogue_choice_5",
	&"dialogue_choice_6",
	&"dialogue_choice_7",
	&"dialogue_choice_8",
	&"dialogue_choice_9",
]
const CLOSE_ACTIONS: Array[StringName] = [
	&"dialogue_close",
	&"menu_back",
	&"pause",
]

var player_id := 0
var player_slot := 0
var input_binder: InputBinder = null
var bottom_px := 0.0                 # keep the panel's bottom above this many pixels (the HUD's bars)
var npc := 0
var default_culture := "hearthfolk"  # inn default when resp/place omit culture
var place_culture := ""
var is_dark_place := false
var is_rot_site := false
var text_scale := 1.0
var active_skin_id := "hearthfolk"
var active_rot_ground := false
var active_theme: Theme = null
var active_spec: Dictionary = {}

var _root: PanelContainer
var _eyebrow: Label
var _hint_label: Label
var _name: Label
var _text_scroll: ScrollContainer
var _text: RichTextLabel
var _choices_sep: HSeparator
var _choices_label: Label
var _choices: GridContainer
var _history: Array = []             # [{kind: "line"|"emote"|"player", text: String}]
var _menu: Array = []
var _emote_re: RegEx


func _ready() -> void:
	layer = Metrics.LAYER_DIALOGUE
	_emote_re = RegEx.new()
	_emote_re.compile("[*]([^*]+)[*]")
	_ensure_input_actions()
	_build()
	_refresh_key_hint()
	apply_skin(default_culture, is_dark_place, is_rot_site)
	visible = false
	get_viewport().size_changed.connect(_fit)
	_fit()


## Optional per-slot InputBinder hook so key hints and InputMap registration stay slot-aware.
func bind_input(p_binder: InputBinder, p_slot: int = 0) -> void:
	input_binder = p_binder
	player_slot = p_slot
	_ensure_input_actions()
	_refresh_key_hint()


## Ensures canonical dialogue & menu_back actions exist in Godot's InputMap without clobbering
## existing custom remaps registered by InputBinder, MainMenu, RealmLauncher, or tests.
func _ensure_input_actions() -> void:
	var missing_any := false
	for act: StringName in CHOICE_ACTIONS:
		if not InputMap.has_action(act):
			missing_any = true
			break
	if not missing_any:
		for act: StringName in CLOSE_ACTIONS:
			if not InputMap.has_action(act):
				missing_any = true
				break
	if not missing_any:
		return

	var ib: InputBinder = input_binder if input_binder != null else InputBinder.new(true)
	if ib.action_count() == 0:
		ib.load_actions()

	var dz := InputBinder.DEFAULT_DEADZONE
	for rec: Dictionary in ib.actions_ordered:
		var aid := String(rec["id"])
		var aname := StringName(aid)
		if InputMap.has_action(aname):
			continue
		InputMap.add_action(aname, dz)
		var eff: Dictionary = ib.get_effective_binding(player_slot, aid) if (input_binder != null and InputBinder.is_valid_slot(player_slot)) else {
			"keys": rec["default_keys"],
			"gamepad": rec["gamepad"],
		}
		for kt_v in (eff.get("keys", []) as Array):
			var ev := InputBinder.key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(aname, ev)
		var gp_ev := InputBinder.gamepad_token_to_event(eff.get("gamepad", null))
		if gp_ev != null:
			InputMap.action_add_event(aname, gp_ev)


func _refresh_key_hint() -> void:
	if _hint_label == null:
		return
	var close_lbl := "ESC"
	if input_binder != null and input_binder.has_action("dialogue_close"):
		var eff := input_binder.get_effective_binding(player_slot, "dialogue_close")
		var keys: Array = eff.get("keys", [])
		if not keys.is_empty():
			close_lbl = InputBinder.human_label(keys[0]).to_upper()
	_hint_label.text = "1–9 choose · %s leave" % close_lbl.capitalize()


func _build() -> void:
	_root = PanelContainer.new()
	_root.name = "DialogueRoot"
	_root.rotation = 0.0
	add_child(_root)

	var v := VBoxContainer.new()
	v.name = "DialogueColumn"
	v.add_theme_constant_override("separation", 3)
	_root.add_child(v)

	# Reserved header eyebrow row (culture register / voice label + quiet key hint)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	v.add_child(top_row)

	_eyebrow = Label.new()
	_eyebrow.name = "CultureEyebrow"
	_eyebrow.theme_type_variation = "SectionLabel"
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow.clip_text = true
	top_row.add_child(_eyebrow)

	_hint_label = Label.new()
	_hint_label.name = "KeyHint"
	_hint_label.theme_type_variation = "SectionLabel"
	_hint_label.text = "1–9 choose · Esc leave"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(_hint_label)

	# Speaker name in the speaker culture's display font (UI_STYLE.md §4)
	_name = Label.new()
	_name.name = "SpeakerName"
	_name.theme_type_variation = "TitleLabel"
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_name)

	var top_sep := HSeparator.new()
	top_sep.add_theme_constant_override("separation", 6)
	v.add_child(top_sep)

	# Scrollable speech column (EB Garamond body; grows cleanly and scrolls at large text_scale without clipping)
	_text_scroll = ScrollContainer.new()
	_text_scroll.name = "SpeechScroll"
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_text_scroll)

	_text = RichTextLabel.new()
	_text.name = "SpeechText"
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_scroll.add_child(_text)

	_choices_sep = HSeparator.new()
	_choices_sep.add_theme_constant_override("separation", 6)
	v.add_child(_choices_sep)

	_choices_label = Label.new()
	_choices_label.name = "ChoicesHeading"
	_choices_label.theme_type_variation = "SectionLabel"
	_choices_label.text = "Ask about"
	v.add_child(_choices_label)

	_choices = GridContainer.new()
	_choices.name = "ChoicesGrid"
	_choices.columns = 3
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices.add_theme_constant_override("h_separation", 18)
	_choices.add_theme_constant_override("v_separation", 0)
	v.add_child(_choices)


## Resolves the skin_id and dark/rot override for a dialogue response per UI_STYLE.md §2 & PR #25.
func resolve_skin_context(resp: Dictionary = {}) -> Dictionary:
	var dark_flag: bool = (
		bool(resp.get("is_dark_place", resp.get("dark_place", is_dark_place)))
		or String(resp.get("register_override", "")).to_lower() == "dark"
	)
	var p_kind: String = String(resp.get("place_kind", "")).strip_edges()
	var rot_flag: bool = bool(resp.get("is_rot_site", resp.get("rot_site", resp.get("rot_ground", is_rot_site))))

	var spk_culture := ""
	for k: String in ["speaker_culture", "speaker_culture_id", "culture_id", "culture"]:
		if resp.has(k) and (resp[k] is String or resp[k] is StringName):
			var val := String(resp[k]).strip_edges()
			if val != "":
				spk_culture = val
				break

	var fallback_place := ""
	for k: String in ["place_culture", "settlement_culture", "town_culture"]:
		if resp.has(k) and (resp[k] is String or resp[k] is StringName):
			var val := String(resp[k]).strip_edges()
			if val != "":
				fallback_place = val
				break
	if fallback_place == "":
		fallback_place = place_culture.strip_edges()

	var chosen_culture := spk_culture
	if chosen_culture == "":
		chosen_culture = fallback_place if fallback_place != "" else default_culture.strip_edges()

	var ctx := {
		"speaker_culture": chosen_culture,
		"settlement_culture": fallback_place,
		"is_dark_place": dark_flag,
		"dark_place": dark_flag,
		"place_kind": p_kind,
		"is_rot_site": rot_flag,
		"rot_site": rot_flag,
	}
	var skin_id: String = SkinLib.resolve_skin_id("dialogue", ctx)
	var use_rot: bool = skin_id == "dark" and SkinLib.is_rot_ground_context("dialogue", ctx)
	return {"skin_id": skin_id, "use_rot_ground": use_rot, "context": ctx}


## Applies a resolved UiSkin Theme to the panel without altering layout skeleton or keybinds.
func apply_skin(skin_id: String, dark_override: bool = false, rot_override: bool = false) -> void:
	var sid: String = "dark" if dark_override else skin_id
	var use_rot: bool = (sid == "dark" or sid == "dark_rot") and (rot_override or sid == "dark_rot")
	if sid == "dark_rot":
		sid = "dark"
	var vp := get_viewport()
	var vh: int = int(vp.get_visible_rect().size.y) if vp != null and vp.get_visible_rect().size.y > 0.0 else 900
	active_skin_id = sid
	active_rot_ground = use_rot
	active_spec = SkinLib.get_skin_spec(sid, "", use_rot)
	active_theme = SkinLib.build_theme(sid, text_scale, vh, "", use_rot)
	if _root != null:
		_root.theme = active_theme
		_root.rotation = 0.0
	if _eyebrow != null:
		# The frame's skin already says whose voice this is; the eyebrow only names a place of dread.
		if use_rot:
			_eyebrow.text = "A blighted place"
		elif sid == "dark":
			_eyebrow.text = "A dark place"
		else:
			_eyebrow.text = ""
	_render_history()


## Scale with the window height so the text stays readable from 720p to 4K, in either camera.
func _fit() -> void:
	if _root == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vs := vp.get_visible_rect().size
	if vs.x <= 0.0 or vs.y <= 0.0:
		return
	var vh := int(round(vs.y))
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)
	_root.theme = active_theme
	_root.rotation = 0.0

	var margin_px: int = int(active_theme.get_meta("content_margin", SkinLib.MIN_CONTENT_MARGIN_1080P))
	var body_fs: int = Metrics.font(BODY_FONT_DU, text_scale, BODY_FONT_FLOOR)
	var name_fs: int = Metrics.font(26.0, text_scale, 20)
	var choice_fs: int = Metrics.font(17.0, text_scale, Metrics.FLOOR_BODY)
	var label_fs: int = Metrics.font(13.0, text_scale, Metrics.FLOOR_LABEL)
	_name.add_theme_font_size_override("font_size", name_fs)
	for lbl: Label in [_eyebrow, _hint_label, _choices_label]:
		lbl.add_theme_font_size_override("font_size", label_fs)
	for fs_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_text.add_theme_font_size_override(fs_name, body_fs)

	# Lower third, inside the safe frame: at most 900 du wide, centred, clear of the HUD bars below it.
	var safe: Rect2 = Metrics.safe_rect(vs)
	var w: float = minf(MAX_PANEL_W, safe.size.x)
	var sb: StyleBox = _root.get_theme_stylebox("panel")
	var pad_x: float = (sb.content_margin_left + sb.content_margin_right) if sb != null else float(margin_px * 2)
	var inner_w: float = maxf(240.0, w - pad_x)
	var col_w: float = maxf(120.0, floorf((inner_w - 36.0) / 3.0))

	for b in _choices.get_children():
		if b is Button:
			var btn := b as Button
			btn.add_theme_font_size_override("font_size", choice_fs)
			btn.custom_minimum_size = Vector2(col_w, 0.0)

	_text.custom_minimum_size = Vector2(inner_w - 8.0, 0.0)
	_text.size.x = inner_w - 8.0
	var bottom_gap: float = maxf(Metrics.SAFE, bottom_px)
	var max_h: float = minf(vs.y * MAX_PANEL_H_FRAC, vs.y - bottom_gap - Metrics.SAFE)
	var min_scroll_h: float = float(body_fs) * 1.3
	var content_h: float = float(_text.get_content_height())
	if content_h <= 1.0:
		content_h = min_scroll_h * float(maxi(1, _history.size()))
	# What the panel needs with a one-line speech column; the speech column takes what is left under the cap.
	_text_scroll.custom_minimum_size = Vector2(inner_w, min_scroll_h)
	_root.custom_minimum_size = Vector2(w, 0.0)
	var chrome_h: float = _root.get_combined_minimum_size().y - min_scroll_h
	var max_scroll_h: float = maxf(min_scroll_h, max_h - chrome_h)
	_text_scroll.custom_minimum_size = Vector2(inner_w, clampf(content_h + 2.0, min_scroll_h, max_scroll_h))

	_root.reset_size()
	_root.size.x = w
	var pos_y: float = maxf(safe.position.y, vs.y - _root.size.y - bottom_gap)
	_root.position = Vector2(roundf(safe.position.x + (safe.size.x - w) * 0.5), roundf(pos_y))


func _render_history() -> void:
	if _text == null:
		return
	var muted_hex: String = String(active_spec.get("muted_ink_hex", "#342014"))
	var label_hex: String = String(active_spec.get("label_ink_hex", "#7a2a22"))
	var rendered: Array[String] = []
	for entry: Dictionary in _history:
		var kind := String(entry.get("kind", "line"))
		var txt := String(entry.get("text", ""))
		match kind:
			"emote":
				rendered.append("[i][color=%s]%s[/color][/i]" % [muted_hex, txt])
			"player":
				rendered.append("[b][color=%s]› %s[/color][/b]" % [label_hex, txt])
			_:
				if _emote_re != null:
					var formatted := _emote_re.sub(txt, "[i][color=%s]$1[/color][/i]" % muted_hex, true).replace("*", "")
					rendered.append(formatted)
				else:
					rendered.append(txt)
	_text.text = "\n".join(rendered)


func show_response(resp: Dictionary) -> void:
	if int(resp.get("player", player_id)) != player_id:
		return
	if int(resp.npc) != npc:
		_history.clear()
	npc = int(resp.npc)

	var skin_res: Dictionary = resolve_skin_context(resp)
	apply_skin(String(skin_res["skin_id"]), false, bool(skin_res["use_rot_ground"]))

	# A person's name, never a role id ("merchant" reads "Merchant"); same rule as the caption strip.
	_name.text = CaptionStrip.display_speaker(String(resp.speaker))
	for l in resp.lines:
		var t := String(l.text)
		var safe := t.replace("[", "(")
		if safe.begins_with("*") and safe.ends_with("*") and safe.count("*") == 2:
			_history.append({"kind": "emote", "text": safe.trim_prefix("*").trim_suffix("*")})
		else:
			_history.append({"kind": "line", "text": safe})
	_history = _history.slice(maxi(0, _history.size() - MAX_LINES))
	_render_history()

	_menu = resp.get("menu", [])
	for c in _choices.get_children():
		c.queue_free()
		_choices.remove_child(c)
	var i := 0
	for m in _menu:
		i += 1
		var b := Button.new()
		b.text = "%d. %s" % [i, String(m.label)]
		b.tooltip_text = b.text
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = "FlatChoiceButton"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var id := String(m.id)
		var lbl := String(m.label)
		b.pressed.connect(func() -> void: _pick(id, lbl))
		_choices.add_child(b)

	var has_menu: bool = not _menu.is_empty()
	_choices_sep.visible = has_menu
	_choices_label.visible = has_menu
	_choices.visible = has_menu

	visible = true
	_fit()
	if bool(resp.get("closed", false)):
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if _menu.is_empty():
				close())
	_fit.call_deferred()


func close() -> void:
	visible = false
	_history.clear()
	npc = 0


func _pick(id: String, label: String) -> void:
	_history.append({"kind": "player", "text": label.replace("[", "(")})
	_history = _history.slice(maxi(0, _history.size() - MAX_LINES))
	_render_history()
	choice_selected.emit(npc, id)


static func _event_matches_action_pressed(e: InputEvent, action: StringName) -> bool:
	if not InputMap.has_action(action):
		return false
	if e.is_action_pressed(action, false):
		return true
	# Handle synthetic InputEventKey instances that populate only keycode OR only physical_keycode.
	if e is InputEventKey:
		var ke := e as InputEventKey
		if not ke.pressed or ke.echo:
			return false
		var ke_code: Key = ke.keycode if ke.keycode != 0 else ke.physical_keycode
		if ke_code == 0:
			return false
		for bound_ev: InputEvent in InputMap.action_get_events(action):
			if bound_ev is InputEventKey:
				var be := bound_ev as InputEventKey
				var be_code: Key = be.keycode if be.keycode != 0 else be.physical_keycode
				if be_code == ke_code \
						and be.shift_pressed == ke.shift_pressed \
						and be.ctrl_pressed == ke.ctrl_pressed \
						and be.alt_pressed == ke.alt_pressed \
						and be.meta_pressed == ke.meta_pressed:
					return true
	return false


func _unhandled_input(e: InputEvent) -> void:
	if not visible or e == null:
		return
	_ensure_input_actions()
	for i in CHOICE_ACTIONS.size():
		if _event_matches_action_pressed(e, CHOICE_ACTIONS[i]):
			if i < _menu.size():
				_pick(String(_menu[i].id), String(_menu[i].label))
				get_viewport().set_input_as_handled()
			return
	for close_act: StringName in CLOSE_ACTIONS:
		if _event_matches_action_pressed(e, close_act):
			if _menu.is_empty():
				close()
			else:
				_pick("farewell", "Farewell.")
			get_viewport().set_input_as_handled()
			return

