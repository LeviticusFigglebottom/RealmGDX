class_name DialoguePanel
extends CanvasLayer
## A framed, culture-skinned conversation panel for one local player (per-player UI state; one panel per local slot).
## Screen-space, so it reads the same in the first-person and the top-down camera. Follows docs/UI_STYLE.md §2–§4 and
## the S09 target of docs/UI_GODOT_AUDIT_SPEC.md (plate `dialogue.html`):
##   - a bottom panel at most 1100 × 360 du, centred inside the safe frame, clear of the HUD bars below it;
##   - under a talk's camera (`sits_low`) the panel fits its words: as wide and as tall as the speech and the choices
##     need, so the speaker's face has the rest of the screen; no oval and no plaque there, the face stands above;
##   - else the portrait oval (140 × 170 du) in its own left cell, so it never covers text, and a name plaque;
##   - the speech grows the panel up to its limit and then scrolls, it never clips;
##   - the choices as ONE list read downwards, numbered 1-9 (the `dialogue_choice_N` bindings), in their own column
##     with its own scroll (under a face a list of more than five goes on in a second column beside the first); reachable by keys and pad through actions: `dialogue_prev` / `dialogue_next` (and the GUI's
##     `ui_up` / `ui_down` focus moves), `dialogue_confirm` / `ui_accept` say the highlighted one;
##   - skin follows the speaker's culture (`speaker_culture`), falling back to place culture / default_culture /
##     neutral, with dark-place override (`is_dark_place` / `place_kind`) via UiSkin.resolve_skin_id();
##   - hard rules: upright text only, >= 26 px frame clearance from live JSON skin, EB Garamond body, culture display
##     font for the speaker plaque and the choices, WCAG >= 4.5:1 contrast.
##
##   panel.player_id = <player Person id>
##   panel.show_response(resp)          # DialogueService.response(player_id, resp) for this player
##   panel.choice_selected(npc, choice) # -> send GameCommand dialogue_choice {npc, choice} on the bus
##   InputMap actions dialogue_choice_1..9 pick a choice, dialogue_close / menu_back / pause = farewell; mouse clicks work too.
## The panel never calls the sim; it only emits the choice.

signal choice_selected(npc: int, choice: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const PortraitT := preload("res://dialogue/ui/dialogue_portrait.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const MAX_LINES := 4
## S09 (docs/UI_GODOT_AUDIT_SPEC.md §1.3 and §4): bottom panel at most 1100 × 360 du. At a larger text size the
## height may grow with the text scale, never past MAX_PANEL_H_FRAC of the canvas; both columns scroll inside it.
const MAX_PANEL_W := 1100.0
const MAX_PANEL_H := 360.0
const MAX_PANEL_H_FRAC := 0.42
const CHOICE_COL_W := 330.0
const CHOICE_PAIR_W := 262.0         # each of the two columns a long list is set in
const ONE_COLUMN_MAX := 5            # more choices than this go on in a second column when they do not fit in one (a panel under a face only)
const CHOICE_GAP := 18.0
const SCROLLBAR_W := 12.0
const SPEECH_W := 480.0              # a line of speech is about this long, du
const SPEECH_MIN_W := 320.0
const SPEECH_LINES := 6.0
const CELL_GAP := 22.0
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
## Moving the highlight and saying it (pad d-pad / A, arrow keys / Enter). The GUI's own ui_up / ui_down / ui_accept
## also work while a choice has focus.
const PREV_ACTIONS: Array[StringName] = [&"dialogue_prev", &"ui_up"]
const NEXT_ACTIONS: Array[StringName] = [&"dialogue_next", &"ui_down"]
const CONFIRM_ACTIONS: Array[StringName] = [&"dialogue_confirm", &"ui_accept"]

var player_id := 0
var player_slot := 0
var input_binder: InputBinder = null
## True where the owner takes the bars off the screen for the talk: the panel then sits on the bottom edge and the
## speakers stand in view above it.
var sits_low := false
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
## Index of the highlighted choice (keys / pad); -1 when the menu is empty.
var selected := -1

var _root: PanelContainer
var _row: HBoxContainer
static var planted_old_head := false   # tests only: the head is measured as it stood before
var _column: VBoxContainer
var _head: Container
var _body: HBoxContainer
var _portrait: DialoguePortrait
var _text_col: VBoxContainer
var _choice_col: VBoxContainer
var _eyebrow: Label
var _hint_label: Label
var _leave: Button                   # the way out by mouse where no row says goodbye; no row itself
var _plaque: PanelContainer
var _name: Label
var _text_scroll: ScrollContainer
var _text: RichTextLabel
var _choice_scroll: ScrollContainer
var _choices: ChoiceList
var _more: Label                     # under the choices: how many rows are out of sight, and which way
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
	var need: Array[StringName] = []
	need.append_array(CHOICE_ACTIONS)
	need.append_array(CLOSE_ACTIONS)
	need.append_array([&"dialogue_prev", &"dialogue_next", &"dialogue_confirm"])
	var missing_any := false
	for act: StringName in need:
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
	# Actions, not keys: the slot's present keys or pad buttons (InputPrompt), redrawn on a remap or device switch.
	var slot := player_slot
	InputPrompt.live(_hint_label, func() -> String:
		var choose := ScreenWords.raw("dialogue.choose") if InputDeviceMode.is_pad(slot) else ScreenWords.raw("dialogue.choose_2")
		return choose + ScreenWords.raw("dialogue.leave"), slot)


func _build() -> void:
	_root = PanelContainer.new()
	_root.name = "DialogueRoot"
	_root.rotation = 0.0
	add_child(_root)

	# The portrait in its own cell; beside it the head (who speaks, the keys), a rule, and under that the words and the
	# choices side by side.
	_row = HBoxContainer.new()
	_row.name = "DialogueRow"
	_row.add_theme_constant_override("separation", int(CELL_GAP))
	_root.add_child(_row)

	_portrait = PortraitT.new()
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_row.add_child(_portrait)

	_column = VBoxContainer.new()
	_column.name = "DialogueColumn"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation", 4)
	_row.add_child(_column)

	_head = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container    # a long name puts the keys under it
	_head.name = "SpeakerRow"
	_head.set(&"separation", 16)
	_column.add_child(_head)

	# The name in the speaker culture's display font (UI_STYLE.md §4); a plaque of its own where no face stands above.
	_plaque = PanelContainer.new()
	_plaque.name = "NamePlaque"
	_plaque.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_head.add_child(_plaque)
	_name = Label.new()
	_name.name = "SpeakerName"
	_name.theme_type_variation = "TitleLabel"
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_plaque.add_child(_name)

	# A place of dread is named here; the quiet key hint sits on the right.
	_eyebrow = Label.new()
	_eyebrow.name = "CultureEyebrow"
	_eyebrow.theme_type_variation = "SectionLabel"
	_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eyebrow.clip_text = true
	_head.add_child(_eyebrow)

	_hint_label = Label.new()
	_hint_label.name = "KeyHint"
	_hint_label.theme_type_variation = "SectionLabel"
	_hint_label.text = InputPrompt.fill(ScreenWords.raw("dialogue.choose_leave"), player_slot)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_hint_label)

	_leave = Button.new()
	_leave.name = "LeaveButton"
	_leave.theme_type_variation = "FlatChoiceButton"
	_leave.text = ScreenWords.w("talk.scene.leave")
	_leave.focus_mode = Control.FOCUS_NONE
	_leave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_leave.pressed.connect(func() -> void: choice_selected.emit(npc, "farewell"))
	_head.add_child(_leave)

	var top_sep := HSeparator.new()
	top_sep.add_theme_constant_override("separation", 6)
	_column.add_child(top_sep)

	_body = HBoxContainer.new()
	_body.name = "DialogueBody"
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", int(CELL_GAP))
	_column.add_child(_body)

	_text_col = VBoxContainer.new()
	_text_col.name = "SpeechColumn"
	_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(_text_col)

	# Scrollable speech column (EB Garamond body; the panel grows with it, and it scrolls only past the panel's limit)
	_text_scroll = ScrollContainer.new()
	_text_scroll.name = "SpeechScroll"
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_text_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_col.add_child(_text_scroll)

	_text = RichTextLabel.new()
	_text.name = "SpeechText"
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(240.0, 0.0)
	_text_scroll.add_child(_text)

	# The choices: one numbered list read downwards, in its own column; a long one goes on in a second column beside it.
	_choice_col = VBoxContainer.new()
	_choice_col.name = "ChoiceColumn"
	_choice_col.add_theme_constant_override("separation", 4)
	_body.add_child(_choice_col)

	_choice_scroll = ScrollContainer.new()
	_choice_scroll.name = "ChoiceScroll"
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_choice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choice_scroll.follow_focus = true
	_choice_col.add_child(_choice_scroll)

	_choices = ChoiceList.new()
	_choices.name = "ChoicesList"
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_scroll.add_child(_choices)

	# When the list is longer than its column it stops on a whole row and says what is out of sight.
	_more = Label.new()
	_more.name = "ChoicesMore"
	_more.theme_type_variation = "SectionLabel"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.visible = false
	_choice_col.add_child(_more)
	_choice_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _sync_more())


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
			_eyebrow.text = ScreenWords.w("dialogue.a_blighted_place")
		elif sid == "dark":
			_eyebrow.text = ScreenWords.w("dialogue.a_dark_place")
		else:
			_eyebrow.text = ""
	_skin_portrait()
	_render_history()


func _skin_portrait() -> void:
	if _portrait == null or active_theme == null:
		return
	var f: Font = active_theme.get_font("font", "TitleLabel") if active_theme.has_font("font", "TitleLabel") else null
	_portrait.set_skin(active_spec, f)


## Scale with the window height so the text stays readable from 720p to 4K, in either camera.
func _fit() -> void:
	if _root == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	# Canvas du (a headless root reports 0 x 0: Metrics falls back to the 1600 x 900 design canvas).
	var vs := Metrics.canvas_size(vp)
	var vh := int(round(vs.y))
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)
	_root.theme = active_theme
	_root.rotation = 0.0
	_skin_portrait()

	var ts := Metrics.text_scale(text_scale)
	var body_fs: int = Metrics.font(BODY_FONT_DU, text_scale, BODY_FONT_FLOOR)
	var name_fs: int = Metrics.font(26.0 if not sits_low else 24.0, text_scale, 20)
	var choice_fs: int = Metrics.font(17.0, text_scale, Metrics.FLOOR_BODY)
	var label_fs: int = Metrics.font(13.0, text_scale, Metrics.FLOOR_LABEL)
	_name.add_theme_font_size_override("font_size", name_fs)
	for lbl: Label in [_eyebrow, _hint_label, _more]:
		lbl.add_theme_font_size_override("font_size", label_fs)
	for fs_name: String in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		_text.add_theme_font_size_override(fs_name, body_fs)
	# Over a low panel stands the speaker's own face: no initials in an oval beside it, no second frame round the name.
	_portrait.visible = not sits_low
	_portrait.set_scale_k(minf(ts, 1.25))
	if sits_low:
		_plaque.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	# The HUD layout's dialogue region (P4 ui, game/ui/kit/hud_layout.gd): at most 1100 du wide, centred in the HUD
	# frame, its bottom above the spell slot and the vitals row. The pieces it covers stand aside while it is open.
	var safe: Rect2 = Metrics.safe_rect(vs)
	var dreg: Rect2 = Layout.region(Layout.DIALOGUE, vs)
	var sb: StyleBox = _root.get_theme_stylebox("panel")
	var margin_px: float = float(active_theme.get_meta("content_margin", SkinLib.MIN_CONTENT_MARGIN_1080P))
	var pad := Vector2(margin_px * 2.0, margin_px * 2.0)
	if sb != null:
		pad = Vector2(sb.content_margin_left + sb.content_margin_right, sb.content_margin_top + sb.content_margin_bottom)
	var max_inner: float = maxf(480.0, minf(MAX_PANEL_W, dreg.size.x) - pad.x)
	var side: float = 0.0 if sits_low else _portrait.custom_minimum_size.x + CELL_GAP

	# The choices take the width of their words; the rest is the speech's, and no more than the speech needs.
	var btns := choice_buttons()
	_choices.columns = 1
	if sits_low and btns.size() > ONE_COLUMN_MAX:
		_fit_choices(btns, choice_fs, CHOICE_COL_W * minf(ts, 1.3), floorf(max_inner * 0.4))
		if planted_two_columns or _choices.get_minimum_size().y > _list_room(vs, pad.y, ts, float(body_fs) * 1.3):
			_choices.columns = 2
	var choice_w := 0.0
	if not btns.is_empty():
		var col_w := _fit_choices(btns, choice_fs, (CHOICE_COL_W if _choices.columns == 1 else CHOICE_PAIR_W) * minf(ts, 1.3), floorf(max_inner * (0.4 if _choices.columns == 1 else 0.29)))
		choice_w = col_w * _choices.columns + CHOICE_GAP * (_choices.columns - 1) + SCROLLBAR_W
	var room: float = max_inner - side - (choice_w + CELL_GAP if choice_w > 0.0 else 0.0)
	var text_w: float = maxf(200.0, room)
	if sits_low:
		text_w = minf(text_w, _speech_width(body_fs, ts))
	# The name is measured: a label that may end in an ellipsis reports no width of its own.
	var plaque_sb: StyleBox = _plaque.get_theme_stylebox("panel")
	var plaque_pad: float = maxf(0.0, plaque_sb.get_minimum_size().x) if plaque_sb != null else 0.0
	var name_w: float = ceilf(_name.get_theme_font("font").get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_fs).x) + 2.0
	var hint_w: float = _hint_label.get_combined_minimum_size().x + 32.0
	if _eyebrow.text != "":
		hint_w += 16.0 + _eyebrow.get_theme_font("font").get_string_size(_eyebrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_fs).x
	var inner_w: float = side + text_w + (choice_w + CELL_GAP if choice_w > 0.0 else 0.0)
	var short: float = minf(side + name_w + plaque_pad + hint_w, max_inner) - inner_w
	if short > 0.0:
		text_w += short
		inner_w += short
	_name.custom_minimum_size.x = minf(name_w, maxf(40.0, inner_w - side - plaque_pad))
	var w: float = inner_w + pad.x

	var bottom_gap: float = float(Metrics.SAFE) if sits_low else maxf(maxf(Metrics.SAFE, bottom_px), vs.y - dreg.end.y)
	var max_h: float = _most_h(vs, ts, bottom_gap)
	if not sits_low:
		max_h = maxf(max_h, _portrait.custom_minimum_size.y + pad.y)
	var one_line: float = float(body_fs) * 1.3
	_text.custom_minimum_size = Vector2(text_w - 8.0, 0.0)
	_text.size.x = text_w - 8.0
	_text_col.custom_minimum_size = Vector2(text_w, 0.0)
	_text_scroll.custom_minimum_size = Vector2(text_w, one_line)
	_choice_col.custom_minimum_size = Vector2(choice_w, 0.0)
	_choice_scroll.custom_minimum_size = Vector2(choice_w, one_line)
	_more.visible = false
	_root.custom_minimum_size = Vector2(w, 0.0)
	# The head is as high as its last layout; laid out at this width first, or the list pays for lines the head no longer has.
	if not planted_old_head:
		_head.size.x = inner_w - side
		_head.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var head_h: float = _column.get_combined_minimum_size().y - one_line
	var words_h: float = float(_text.get_content_height())
	if words_h <= 1.0:
		words_h = one_line * float(maxi(1, _history.size()))
	var list_h: float = _choices.get_minimum_size().y if _choice_col.visible else 0.0
	var body_h: float = maxf(one_line, maxf(words_h + 2.0, list_h))
	if not sits_low:
		body_h = maxf(body_h, _portrait.custom_minimum_size.y - head_h)
	body_h = minf(body_h, max_h - pad.y - head_h)
	_text_scroll.custom_minimum_size = Vector2(text_w, body_h)
	var list_room := body_h
	_choice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _choice_col.visible and list_h > body_h + 1.0:
		_more.visible = true
		list_room = _choices.whole_rows(body_h - _more.get_combined_minimum_size().y - float(_choice_col.get_theme_constant("separation")))
		_choice_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_choice_scroll.custom_minimum_size = Vector2(choice_w, list_room)

	_root.reset_size()
	_root.size.x = w
	var pos_y: float = maxf(safe.position.y, vs.y - _root.size.y - bottom_gap)
	_root.position = Vector2(roundf(dreg.position.x + (dreg.size.x - w) * 0.5), roundf(pos_y))
	Layout.tag(_root, Layout.DIALOGUE)
	_sync_more()


## Sizes every choice for a column no wider than `cap` (and `most`): as wide as the longest label needs, a longer label
## on two lines. Returns the column's width.
func _fit_choices(btns: Array[Button], fs: int, cap: float, most: float) -> float:
	var font: Font = btns[0].get_theme_font("font")
	var margins := Vector2.ZERO
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		var row_sb := active_theme.get_stylebox(st, "FlatChoiceButton").duplicate() as StyleBox
		if sits_low:
			row_sb.content_margin_top = 1.0
			row_sb.content_margin_bottom = 1.0
		margins = Vector2(row_sb.content_margin_left + row_sb.content_margin_right, row_sb.content_margin_top + row_sb.content_margin_bottom)
		for b: Button in btns:
			b.add_theme_stylebox_override(st, row_sb)
	var widest := 0.0
	for b2: Button in btns:
		b2.add_theme_font_size_override("font_size", fs)
		widest = maxf(widest, font.get_string_size(b2.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var w := minf(minf(cap, most), ceilf(widest + margins.x) + 6.0) if sits_low else minf(cap, most) - SCROLLBAR_W
	for b4: Button in btns:             # never narrower than a choice's longest word
		for word: String in b4.text.split(" ", false):
			w = maxf(w, ceilf(font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + margins.x) + 2.0)
	for b3: Button in btns:
		if not planted_unlaid_rows:       # a row never laid out yet counts its lines at no width, one letter each: the box stood four screens high
			b3.size.x = w
		b3.custom_minimum_size = Vector2(w, ceilf(font.get_multiline_string_size(b3.text, HORIZONTAL_ALIGNMENT_LEFT, w - margins.x - 2.0, fs).y + margins.y))
	return w


static var planted_two_columns := false      # tests only: six short questions side by side again


static func _most_h(vs: Vector2, ts: float, bottom_gap: float) -> float:
	return minf(MAX_PANEL_H * maxf(1.0, ts), minf(vs.y * MAX_PANEL_H_FRAC, vs.y - bottom_gap - Metrics.SAFE))


## How high the list may stand in a low panel: its whole height without the frame, the name and the line under it.
func _list_room(vs: Vector2, pad_y: float, ts: float, one_line: float) -> float:
	_text_scroll.custom_minimum_size.y = one_line
	_choice_scroll.custom_minimum_size.y = one_line
	_more.visible = false
	return _most_h(vs, ts, float(Metrics.SAFE)) - pad_y - (_column.get_combined_minimum_size().y - one_line)


static var planted_unlaid_rows := false      # tests only: as it was, in the talk after a farewell


## How wide the words want to be: a short answer on its own line, a long one in lines of a comfortable length, wider again
## only when it would run past SPEECH_LINES of those.
func _speech_width(fs: int, ts: float) -> float:
	var font: Font = _text.get_theme_font("normal_font")
	var k := minf(ts, 1.3)
	var widest := 0.0
	var lines := 0.0
	for l: String in speech_text().split("\n"):
		var lw := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		widest = maxf(widest, lw)
		lines += maxf(1.0, ceilf(lw / (SPEECH_W * k * 0.94)))
	var most := SPEECH_W * k * clampf(lines / SPEECH_LINES, 1.0, 1.35)
	return clampf(ceilf(widest) + 20.0, SPEECH_MIN_W, most)


## The panel's rectangle on the screen (the talk camera frames the speaker above it).
func panel_rect() -> Rect2:
	return _root.get_global_rect() if _root != null and visible else Rect2()


## The line under a list that is longer than its column: "3 more below", "2 more above", or both.
func _sync_more() -> void:
	if _more == null or not _more.visible:
		return
	var top := float(_choice_scroll.scroll_vertical)
	var end := top + _choice_scroll.size.y
	var above := 0
	var below := 0
	for b: Button in choice_buttons():
		if b.position.y + b.size.y * 0.5 < top:
			above += 1
		elif b.position.y + b.size.y * 0.5 > end:
			below += 1
	var parts := PackedStringArray()
	if above > 0:
		parts.append(ScreenWords.w("dialogue.more_above", {"above": int(above)}))
	if below > 0:
		parts.append(ScreenWords.w("dialogue.more_below", {"below": int(below)}))
	_more.text = " · ".join(parts)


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
	_text.text = VoiceWords.say("\n".join(rendered))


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
	_portrait.set_speaker(_name.text)
	if not (resp.lines as Array).is_empty():           # only what is said now stands there: what was said before has been read
		_history.clear()
	elif not _history.is_empty() and String(_history[-1].kind) == "player":
		_history.pop_back()
	for l in resp.lines:
		var t := String(l.text)
		if String(l.get("kind", "")) == "note":           # what came of it, not said by anybody
			_history.append({"kind": "emote", "text": t.replace("[", "(")})
			continue
		var safe := t.replace("[", "(")
		if safe.begins_with("*") and safe.ends_with("*") and safe.count("*") == 2:
			# "Marta hums tunelessly.", not a bare "Hums tunelessly"; a one-word habit is left to the figure to act.
			var told := BarkLabel.told(BarkLabel.known_as(_name.text), safe)
			if told != "":
				_history.append({"kind": "emote", "text": told})
		else:
			var line := BarkLabel.staged(BarkLabel.known_as(_name.text), safe) if safe.contains("*") else safe
			if line != "":
				_history.append({"kind": "line", "text": line})
	_history = _history.slice(maxi(0, _history.size() - MAX_LINES))
	_render_history()

	_menu = resp.get("menu", [])
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	var i := 0
	for m in _menu:
		i += 1
		var b := Button.new()
		b.name = "Choice%d" % i
		b.text = ("%d. " % i if i <= CHOICE_ACTIONS.size() else "") + VoiceWords.say(String(m.label))
		# (No hint: a row breaks into as many lines as it needs and is always readable whole.)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.theme_type_variation = "FlatChoiceButton"
		b.add_theme_font_override("font", SkinLib.load_font("res://fonts/EBGaramond-Regular.ttf"))      # whole sentences: ordinary letters, not the title's small capitals
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_ALL
		b.set_meta(&"choice_id", String(m.id))
		var id := String(m.id)
		var lbl := String(m.label)
		var idx := i - 1
		b.pressed.connect(func() -> void: _pick(id, lbl))
		b.focus_entered.connect(func() -> void: selected = idx)
		_choices.add_child(b)
	_link_focus()

	var has_menu: bool = not _menu.is_empty()
	_leave.visible = has_menu and not _menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")) in ["farewell", TalkMenu.BACK] or String(r.get("id", "")).begins_with("arrest:"))
	_choice_scroll.visible = has_menu
	_choice_col.visible = has_menu
	selected = 0 if has_menu else -1

	visible = true
	_fit()
	_focus_selected()
	if bool(resp.get("closed", false)):
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if _menu.is_empty():
				close())
	_fit.call_deferred()


## Up and down wrap round the list (pad and keys); left and right stay on the choice.
func _link_focus() -> void:
	var btns := choice_buttons()
	var n := btns.size()
	for k in n:
		var b: Button = btns[k]
		b.focus_neighbor_top = b.get_path_to(btns[(k - 1 + n) % n])
		b.focus_neighbor_bottom = b.get_path_to(btns[(k + 1) % n])
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")


func _focus_selected() -> void:
	var btns := choice_buttons()
	if selected < 0 or selected >= btns.size():
		return
	var b: Button = btns[selected]
	if b.is_inside_tree() and b.is_visible_in_tree():
		b.grab_focus()


func close() -> void:
	if _root != null and _root.is_inside_tree():
		var f: Control = _root.get_viewport().gui_get_focus_owner()
		if f != null and _root.is_ancestor_of(f):
			f.release_focus()
	visible = false
	_history.clear()
	npc = 0
	selected = -1


func _pick(id: String, label: String) -> void:
	_history.append({"kind": "player", "text": label.replace("[", "(")})
	_history = _history.slice(maxi(0, _history.size() - MAX_LINES))
	_render_history()
	choice_selected.emit(npc, id)


# ------------------------------------------------------------------ queries (tests, the S09 measure, captures)

## The choice buttons in list order.
func choice_buttons() -> Array[Button]:
	var out: Array[Button] = []
	if _choices == null:
		return out
	for c in _choices.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c as Button)
	return out


func portrait_cell() -> DialoguePortrait:
	return _portrait


func speech_text() -> String:
	return _text.get_parsed_text() if _text != null else ""


## Moves the highlight by `step` (wrapping) and focuses it.
func move_selection(step: int) -> void:
	var n := choice_buttons().size()
	if n == 0:
		return
	selected = posmod((selected if selected >= 0 else 0) + step, n)
	_focus_selected()


## Says the highlighted choice.
func confirm_selection() -> bool:
	var btns := choice_buttons()
	if selected < 0 or selected >= btns.size():
		return false
	btns[selected].pressed.emit()
	return true


func _rect_of(c: Control, k: float) -> Rect2:
	return Rect2(c.global_position * k, c.size * k)


## The S09 measures for the current canvas; rects in screen pixels of a window `res` pixels tall (canvas du when
## `res` is zero): {canvas, panel, portrait, text_col, choice_col, choices, choices_vertical, portrait_left_of_text,
## portrait_du, panel_du, fits_safe, panel_max_ok, text_fits, upright, contrast: {body, label, choice, name, portrait}}.
func measure(res: Vector2i = Vector2i.ZERO) -> Dictionary:
	var vs := Metrics.canvas_size(get_viewport())
	var k := float(res.y) / vs.y if res.y > 0 else 1.0
	var btn_rects: Array = []
	var vertical := true
	var text_fits := true
	for b: Button in choice_buttons():
		var br := _rect_of(b, k)
		if not btn_rects.is_empty():
			var prev: Rect2 = btn_rects[btn_rects.size() - 1]
			var under := absf(br.position.x - prev.position.x) < 1.0 and br.position.y >= prev.end.y - 0.5
			var next_col := br.position.x >= prev.end.x - 0.5 and absf(br.position.y - (btn_rects[0] as Rect2).position.y) < 1.0
			vertical = vertical and (under or next_col)
		btn_rects.append(br)
		# The label fits its button: no clipping, the wrapped text's height is inside the button.
		var font: Font = b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var sb: StyleBox = b.get_theme_stylebox("normal")
		var inner_w := b.size.x - ((sb.content_margin_left + sb.content_margin_right) if sb != null else 0.0)
		var hgt := font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, inner_w, fs).y
		text_fits = text_fits and not b.clip_text and hgt <= b.size.y + 1.0 and b.size.x <= _choice_col.size.x + 0.5
	var safe := Metrics.safe_rect(vs)
	var panel_r := Rect2(_root.global_position, _root.size)
	var ground: Color = active_spec.get("ground_color", Color.WHITE)
	var ink: Color = active_spec.get("ink_color", Color.BLACK)
	var choice_ink: Color = active_theme.get_color("font_color", "FlatChoiceButton") if active_theme != null else ink
	var label_ink: Color = active_theme.get_color("font_color", "SectionLabel") if active_theme != null else ink
	var name_ink: Color = active_theme.get_color("font_color", "TitleLabel") if active_theme != null else ink
	var upright := true
	var stack: Array[Node] = [_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Control and absf((n as Control).get_global_transform().get_rotation()) > 1e-4:
			upright = false
	var h_cap := maxf(MAX_PANEL_H * maxf(1.0, Metrics.text_scale(text_scale)), _portrait.custom_minimum_size.y + 120.0)
	return {
		"canvas": vs, "panel": _rect_of(_root, k), "portrait": _rect_of(_portrait, k), "text_col": _rect_of(_text_col, k), "choices_scroll": _more.visible,
		"words_scroll": _text.get_content_height() > _text_scroll.size.y + 2.0,
		"choice_col": _rect_of(_choice_col, k), "choices": btn_rects, "choices_vertical": vertical and btn_rects.size() >= 2,
		"portrait_left_of_text": not _portrait.visible or _portrait.global_position.x + _portrait.size.x <= _text_col.global_position.x + 0.5,
		"portrait_du": _portrait.size, "panel_du": _root.size,
		"fits_safe": _root.size.x > 1.0 and safe.encloses(panel_r.grow(-0.5)),
		"panel_max_ok": _root.size.x <= MAX_PANEL_W + 0.5 and _root.size.y <= h_cap + 0.5,
		"text_fits": text_fits and _text.size.x <= _text_scroll.size.x + 0.5 and _name.size.x <= _head.size.x + 0.5,
		"upright": upright,
		"contrast": {"body": SkinLib.contrast_ratio(ink, ground), "label": SkinLib.contrast_ratio(label_ink, ground),
			"choice": SkinLib.contrast_ratio(choice_ink, ground), "name": SkinLib.contrast_ratio(name_ink, ground),
			"portrait": _portrait.text_contrast()},
	}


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
				selected = i
				_pick(String(_menu[i].id), String(_menu[i].label))
				get_viewport().set_input_as_handled()
			return
	for close_act: StringName in CLOSE_ACTIONS:
		if _event_matches_action_pressed(e, close_act):
			if _menu.is_empty():
				close()
			else:
				_pick("farewell", ThemeData.word("talk.farewell", "Farewell."))
			get_viewport().set_input_as_handled()
			return
	if _menu.is_empty():
		return
	for act: StringName in PREV_ACTIONS:
		if _event_matches_action_pressed(e, act):
			move_selection(-1)
			get_viewport().set_input_as_handled()
			return
	for act: StringName in NEXT_ACTIONS:
		if _event_matches_action_pressed(e, act):
			move_selection(1)
			get_viewport().set_input_as_handled()
			return
	for act: StringName in CONFIRM_ACTIONS:
		if _event_matches_action_pressed(e, act):
			confirm_selection()
			get_viewport().set_input_as_handled()
			return


## The numbered choices, read downwards; with two columns the second half stands beside the first.
class ChoiceList extends Container:
	const GAP := 2.0
	var columns := 1:
		set(v):
			columns = v
			update_minimum_size()
			queue_sort()

	func _rows() -> PackedFloat32Array:
		var b := _items()
		var per := ceili(float(b.size()) / columns)
		var out := PackedFloat32Array()
		out.resize(per)
		for i in b.size():
			out[i % per] = maxf(out[i % per], b[i].get_combined_minimum_size().y)
		return out

	func _items() -> Array[Control]:
		var out: Array[Control] = []
		for c in get_children():
			if c is Control and not c.is_queued_for_deletion():
				out.append(c as Control)
		return out

	func _get_minimum_size() -> Vector2:
		var w := 0.0
		for c: Control in _items():
			w = maxf(w, c.get_combined_minimum_size().x)
		var h := 0.0
		for r: float in _rows():
			h += r + GAP
		return Vector2(w * columns + CHOICE_GAP * (columns - 1), maxf(0.0, h - GAP))

	## The tallest window inside `room` that ends on a whole row (at least one row).
	func whole_rows(room: float) -> float:
		var h := 0.0
		for r: float in _rows():
			var next := h + (GAP if h > 0.0 else 0.0) + r
			if next > room and h > 0.0:
				break
			h = next
		for r: float in _rows():            # a longer row further down must fit whole as well, or no key ever brings it all into sight
			if r <= room:
				h = maxf(h, r)
		return h

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var b := _items()
		if b.is_empty():
			return
		var rows := _rows()
		var w := b[0].get_combined_minimum_size().x
		var y := 0.0
		for i in b.size():
			var r := i % rows.size()
			y = 0.0 if r == 0 else y
			fit_child_in_rect(b[i], Rect2(floorf(float(i) / rows.size()) * (w + CHOICE_GAP), y, w, rows[r]))
			y += rows[r] + GAP
