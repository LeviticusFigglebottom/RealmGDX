extends Control
## The shared right-side interaction card (docs/UI_GODOT_AUDIT_SPEC.md S23, S26-S28, pattern P6): one docked
## window for "something in the world is asking you a question": an activity station, a road encounter, a
## wilderness site, a waypost. The world stays visible to its left under a light scrim.
##
##   const InteractionCard := preload("res://ui/interaction_card.gd")
##   var card := InteractionCard.new()
##   parent.add_child(card)
##   card.configure_card({title = "The Smithy", subtitle = "Belorgard", body = "The forge is hot.",
##       facts = [{k = "Forge", v = "Hot"}], notice = {title = "Done", text = "You drew out a bar."},
##       choices = [{id = "work", text = "Work the bellows", enabled = true, hint = "Costs an hour"}],
##       # `harm = true` on a choice: a crime or an attack. It keeps its place, and never takes the first focus.
##       show_hints = true, footer = "Esc to step away", realm_material = "forge_iron"})
##   card.choice_selected.connect(_on_choice)
##   card.open()
##
## Per-surface instance; no singletons, no player state. It never writes Input.mouse_mode.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const WholeWords := preload("res://ui/kit/whole_words.gd")
const LayoutGuard := preload("res://ui/kit/layout_guard.gd")
const PlainWords := preload("res://ui/kit/plain_words.gd")
const FACT_KEY_W := 170.0
const FACT_VALUE_MIN_W := 150.0            # the value takes what the key leaves, at least this

signal choice_selected(id: String)
signal dismissed

const MAX_SIZE := Vector2(540.0, 780.0)
## Larger text: the card grows sideways with it up to this much, so a title's longest word stands on one line; the
## world stays in view beside it. A long title takes the lines it needs.
const WIDEN_MAX := 1.3
const TITLE_LINES := 6
const SCRIM_ALPHA := 0.25
const BODY_FONT_DU := 18.0
const HINT_FONT_DU := 14.0
const CLOSE_ACTIONS: Array[StringName] = [&"ui_cancel", &"menu_back"]
## Keys 1 to 9 take a row, as in a talk (dialogue_panel.gd), and the row shows its number.
const NUMBER_KEYS := 9
const NUMBER_ACTION := "dialogue_choice_%d"
## Tests only (test_card_numbers.gd): the numbers do nothing, as before.
static var planted_mute := false

var realm_material: String = "forge_iron"
var text_scale: float = 1.0
## Leave false when the owner routes the close action itself.
var handle_cancel_action: bool = true

var window: UiWindow = null
var body_label: Label = null
var choice_box: VBoxContainer = null
var _choice_scroll: ScrollContainer = null
## What the card's text keeps, at least, when its choices would take the whole height.
const BODY_KEEP_H := 170.0
var footer_label: Label = null
## Short "what is true here" rows under the body (a label in the material's accent, a value in its ink).
var facts_box: VBoxContainer = null
## What the last choice did: a recessed panel with a heading and a line or two.
var notice_panel: PanelContainer = null
var notice_title: Label = null
var notice_text: Label = null
var _scroll: ScrollContainer = null
var _body_col: VBoxContainer = null
var _spec: Dictionary = {}
var _choice_buttons: Array[Button] = []
var _choice_hints: Array[Label] = []
var _choice_sig: String = ""
var _built: bool = false
var _fit_queued: bool = false
var _fitting: bool = false


func _init() -> void:
	name = "InteractionCard"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # overhaul-ok: empty root; draws nothing, only hosts the card window
	window = UiWindow.new()
	window.name = "CardWindow"
	window.configure({
		realm_material = realm_material, max_size = _max_size(), dock = UiWindow.DOCK_RIGHT,
		scrim_alpha = SCRIM_ALPHA, text_scale = text_scale, show_close = true, close_text = ScreenWords.w("card.leave"),
		title_lines = TITLE_LINES, fit_height = true,
	})
	add_child(window)
	window.close_requested.connect(_on_close_requested)

	var slot: VBoxContainer = window.content()
	_scroll = ScrollContainer.new()
	_scroll.name = "BodyScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The bar's room is always kept: text that wrapped to one line more beside the bar called it in, without it fitted and
	# sent it away, without end, and the message queue ran full (the writing table: E on it ended the game).
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.add_child(_scroll)
	_body_col = VBoxContainer.new()
	_body_col.name = "BodyColumn"
	_body_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_col.add_theme_constant_override(&"separation", 12)
	_scroll.add_child(_body_col)
	_body_col.minimum_size_changed.connect(_queue_fit_body)

	_low_subtitle = Label.new()
	_low_subtitle.name = "LowSubtitle"
	_low_subtitle.theme_type_variation = &"SubtitleLabel"
	_low_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_low_subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_low_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_subtitle.visible = false
	_body_col.add_child(_low_subtitle)
	body_label = Label.new()
	body_label.name = "Body"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_col.add_child(body_label)

	facts_box = VBoxContainer.new()
	facts_box.name = "Facts"
	facts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts_box.add_theme_constant_override(&"separation", 8)
	facts_box.visible = false
	_body_col.add_child(facts_box)

	notice_panel = PanelContainer.new()
	notice_panel.name = "Notice"
	notice_panel.theme_type_variation = &"InnerRecessPanel"
	notice_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice_panel.visible = false
	_body_col.add_child(notice_panel)
	var notice_col := VBoxContainer.new()
	notice_col.add_theme_constant_override(&"separation", 2)
	notice_panel.add_child(notice_col)
	notice_title = Label.new()
	notice_title.name = "NoticeTitle"
	notice_title.theme_type_variation = &"SectionLabel"
	notice_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_col.add_child(notice_title)
	notice_text = Label.new()
	notice_text.name = "NoticeText"
	notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_text.custom_minimum_size = Vector2(_inner_width() - 40.0, 0.0)
	notice_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_col.add_child(notice_text)

	choice_box = VBoxContainer.new()
	choice_box.name = "Choices"
	choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.add_theme_constant_override(&"separation", 8)
	# Many choices (a court's worth of notables at the war table) scroll inside the card; the frame never leaves the screen.
	_choice_scroll = ScrollContainer.new()
	_choice_scroll.name = "ChoiceScroll"
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_choice_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_scroll.follow_focus = true
	slot.add_child(_choice_scroll)
	_choice_scroll.add_child(choice_box)
	choice_box.minimum_size_changed.connect(_queue_fit_body)

	footer_label = Label.new()
	footer_label.name = "Footer"
	footer_label.theme_type_variation = &"SubtitleLabel"
	footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_label.visible = false
	slot.add_child(footer_label)
	_apply_fonts()
	if not _spec.is_empty():
		_apply_spec()


func _max_size() -> Vector2:
	return Vector2(MAX_SIZE.x * clampf(text_scale, 1.0, WIDEN_MAX), MAX_SIZE.y)


## Width the wrapped text may take: the card's width less the frame's own content margins.
func _inner_width() -> float:
	var pad := 72.0
	if window != null and window.panel != null:
		var sb: StyleBox = window.panel.get_theme_stylebox(&"panel")
		if sb != null:
			pad = sb.content_margin_left + sb.content_margin_right
	# A material change lands a frame later than this is read; the widest frame (the vellum page with its vine
	# border) sets the floor so the card never grows past MAX_SIZE. The label still fills the width it is given.
	pad = maxf(pad, 104.0)
	return maxf(240.0, _max_size().x - pad - 16.0)


func _apply_fonts() -> void:
	var body_px := Metrics.font(BODY_FONT_DU, text_scale, Metrics.FLOOR_BODY)
	if body_label != null:
		body_label.add_theme_font_size_override(&"font_size", body_px)
		body_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	if footer_label != null:
		footer_label.add_theme_font_size_override(&"font_size", Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_BODY))
		footer_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	if notice_text != null:
		notice_text.add_theme_font_size_override(&"font_size", Metrics.font(BODY_FONT_DU - 1.0, text_scale, Metrics.FLOOR_BODY))
		notice_title.add_theme_font_size_override(&"font_size", Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_BODY))


## spec: {title, subtitle, body, facts: [{k, v}], notice: {title, text}, choices: [{id, text, enabled, hint}],
## show_hints, footer, realm_material, theme_override, text_scale}
func configure_card(spec: Dictionary) -> void:
	_spec = spec.duplicate(true)
	if spec.has("theme_override"):
		_spec["theme_override"] = spec["theme_override"]   # a Theme is shared, never deep-copied
	realm_material = String(_spec.get("realm_material", realm_material))
	text_scale = float(_spec.get("text_scale", text_scale))
	if _built:
		_apply_spec()


func _apply_spec() -> void:
	_keep_joined = false
	_low_subtitle.visible = false                # set_title below shows the window's own line again
	var th: Variant = _spec.get("theme_override", null)
	window.configure({realm_material = realm_material, max_size = _max_size(), text_scale = text_scale, theme_override = th as Theme,
		show_close = bool(_spec.get("show_close", true))})      # (false: one of its choices says the same)
	window.set_title(PlainWords.line(String(_spec.get("title", ""))), String(_spec.get("subtitle", "")))
	body_label.text = PlainWords.line(String(_spec.get("body", "")))
	body_label.visible = body_label.text.strip_edges() != ""
	footer_label.text = String(_spec.get("footer", ""))
	footer_label.visible = footer_label.text.strip_edges() != ""
	_apply_fonts()
	_rebuild_facts(_spec.get("facts", []) as Array)
	var note: Dictionary = _spec.get("notice", {}) as Dictionary
	notice_title.text = PlainWords.line(String(note.get("title", "")))
	notice_title.visible = notice_title.text.strip_edges() != ""
	notice_text.text = PlainWords.line(String(note.get("text", "")))
	notice_text.visible = notice_text.text.strip_edges() != ""
	notice_panel.visible = notice_title.visible or notice_text.visible
	_rebuild_choices(_spec.get("choices", []) as Array)
	_queue_fit_body()
	if visible and is_inside_tree():
		_refocus_if_lost.call_deferred()


var _keep_joined := false
var _showing := false
var _low_subtitle: Label = null


func _queue_fit_body() -> void:
	if _fit_queued or _fitting or not is_inside_tree() or not LayoutGuard.may(self, &"fit_body"):
		return
	_fit_queued = true
	_fit_body.call_deferred()


## The card is as tall as what it says: the scrolling body takes the height its text needs, up to what is left
## of MAX_SIZE once the title, the choices and the frame have theirs. Past that the body scrolls.
func _fit_body() -> void:
	_fit_queued = false
	_measure_body()
	_show_focus.call_deferred()


## The scroll box brings the focused choice into view when it takes the focus; the card is fitted a frame later, and a
## choice far down a long list (the first that can be taken) then stood outside it. Once fitted it is looked for again,
## by its place in the list: the box's own way counts from where things stood before the last scroll, and overshoots.
func _show_focus() -> void:
	if _showing:
		return
	_showing = true
	for _i in 4:
		await get_tree().process_frame
		if not is_inside_tree() or not visible:
			break
		var fo := get_viewport().gui_get_focus_owner()
		if fo == null:
			fo = focus_first_choice()
		if fo == null or not choice_box.is_ancestor_of(fo):
			break
		var box := (_scroll if choice_box.get_parent() == _body_col else _choice_scroll) as ScrollContainer
		var r := fo.get_global_rect()
		var room := box.get_global_rect()
		if r.position.y >= room.position.y - 1.0 and (r.end.y <= room.end.y + 1.0 or r.size.y > room.size.y and r.position.y <= room.position.y + 1.0):
			break
		var at := r.position.y - (box.get_child(0) as Control).get_global_rect().position.y
		box.scroll_vertical = int(at if r.position.y < room.position.y or r.size.y > room.size.y else at + r.size.y - room.size.y)
	_showing = false


func _measure_body() -> void:
	if _scroll == null or window == null or window.panel == null or not is_inside_tree():
		return
	_fitting = true
	_scroll.custom_minimum_size.y = 0.0
	var joined := choice_box.get_parent() == _body_col
	_choice_scroll.visible = choice_box.visible and not joined
	_choice_scroll.custom_minimum_size.y = 0.0
	var base := window.panel.get_combined_minimum_size().y
	var need := _body_col.get_combined_minimum_size().y
	var canvas := Metrics.canvas_size(get_viewport())
	var cap := minf(_max_size().y, Metrics.safe_rect(canvas).size.y)
	var left := maxf(0.0, cap - base)
	var picks := choice_box.get_combined_minimum_size().y if choice_box.visible else 0.0
	if joined:
		var sep := float(_body_col.get_theme_constant(&"separation"))
		if _low_subtitle.visible:
			need -= _low_subtitle.get_combined_minimum_size().y + sep
		need = maxf(0.0, need - picks - sep - (footer_label.get_combined_minimum_size().y + sep if footer_label.visible else 0.0))
	# On a low canvas both keep something: the words at least two lines, the choices at least one whole.
	var one := float(Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_BODY)) * 1.4 * 2.0
	# No room for two boxes under a long title: the words and the choices scroll as one.
	# Once joined for these words they stay so: the joined card has a little more room, and would part again for it.
	var together := picks > 0.0 and ((joined and _keep_joined) or (left < need + picks and left < one * 2.6))
	_keep_joined = together
	_join_choices(together)
	if together:
		# The foot scrolls with them, so measured again: its room is theirs now.
		var room := cap - window.panel.get_combined_minimum_size().y
		if room < one * 1.5 and window.subtitle_label.visible:
			# Still not two lines under a title that long: the line under the title scrolls with the rest as well.
			_low_subtitle.text = window.subtitle_label.text
			_low_subtitle.visible = true
			window.subtitle_label.visible = false
			room = cap - window.panel.get_combined_minimum_size().y
		_scroll.custom_minimum_size.y = maxf(0.0, room)
		_fitting = false
		return
	_choice_scroll.custom_minimum_size.y = minf(picks, maxf(minf(left - minf(need, one), one * 1.6), left - minf(need, BODY_KEEP_H)))
	_scroll.custom_minimum_size.y = clampf(need, 0.0, maxf(0.0, left - _choice_scroll.custom_minimum_size.y))
	_fitting = false


## The choices stand in their own scroll under the words, or (a very low canvas) after the words in theirs.
func _join_choices(together: bool) -> void:
	var home: Node = _body_col if together else _choice_scroll
	_choice_scroll.visible = choice_box.visible and not together
	_scroll.follow_focus = together
	if choice_box.get_parent() == home:
		return
	var fo := get_viewport().gui_get_focus_owner()
	var held := fo if fo != null and choice_box.is_ancestor_of(fo) else null
	choice_box.get_parent().remove_child(choice_box)
	home.add_child(choice_box)
	footer_label.get_parent().remove_child(footer_label)
	(_body_col if together else window.content()).add_child(footer_label)
	if held != null:
		held.grab_focus()


func _rebuild_facts(facts: Array) -> void:
	for ch in facts_box.get_children():
		facts_box.remove_child(ch)
		ch.queue_free()
	var key_px := Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_BODY)
	var val_px := Metrics.font(BODY_FONT_DU - 1.0, text_scale, Metrics.FLOOR_BODY)
	for f_v: Variant in facts:
		if not (f_v is Dictionary):
			continue
		var f := f_v as Dictionary
		var said := PlainWords.fact(String(f.get("v", "")))
		if said == "":
			continue                                 # nothing to tell yet
		var row := HBoxContainer.new()               # what it is on the left, how it stands on the right
		row.add_theme_constant_override(&"separation", 14)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k := Label.new()
		k.text = PlainWords.line(String(f.get("k", "")))
		k.theme_type_variation = &"SectionLabel"
		k.add_theme_font_size_override(&"font_size", key_px)
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		k.custom_minimum_size = Vector2(FACT_KEY_W, 0.0)
		WholeWords.keep(k)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(k)
		var v := Label.new()
		v.text = said
		v.add_theme_font_size_override(&"font_size", val_px)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size = Vector2(FACT_VALUE_MIN_W, 0.0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(v)
		facts_box.add_child(row)
	facts_box.visible = facts_box.get_child_count() > 0


func _rebuild_choices(choices: Array) -> void:
	var show_hints := bool(_spec.get("show_hints", false))
	var sig := "h" if show_hints else "t"
	var rows: Array[Dictionary] = []
	for c_v: Variant in choices:
		if c_v is Dictionary:
			rows.append(c_v as Dictionary)
			sig += "|" + String((c_v as Dictionary).get("id", "")) + ("" if show_hints or not _tells_why(c_v as Dictionary) else "!")
	# The same choices again (a refresh after an action): update them in place so focus and hover stay put.
	if sig == _choice_sig and rows.size() == _choice_buttons.size():
		for i in rows.size():
			_fill_choice(_choice_buttons[i], _choice_hints[i] if i < _choice_hints.size() else null, rows[i], i + 1)
		_mark_lead()
		return
	_choice_sig = sig
	window.close_button.focus_neighbor_bottom = NodePath()      # it may name a row that goes now
	for ch in choice_box.get_children():
		choice_box.remove_child(ch)
		ch.queue_free()
	_choice_buttons.clear()
	_choice_hints.clear()
	var btn_px := Metrics.font(16.0, text_scale, Metrics.FLOOR_BODY)
	for c: Dictionary in rows:
		var id := String(c.get("id", ""))
		var b := Button.new()
		b.name = "Choice_%s" % (id if id != "" else str(_choice_buttons.size()))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 44.0)
		# A choice says all of itself, its price most of all: long ones take a second line instead of an ellipsis.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override(&"font_size", btn_px)
		b.set_meta(&"choice_id", id)
		b.pressed.connect(_on_choice_pressed.bind(id))
		var hint: Label = null
		if show_hints or _tells_why(c):
			var cell := VBoxContainer.new()
			cell.name = "ChoiceRow_%d" % _choice_buttons.size()
			cell.add_theme_constant_override(&"separation", 2)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice_box.add_child(cell)
			cell.add_child(b)
			hint = Label.new()
			hint.name = "Hint"
			hint.theme_type_variation = &"SubtitleLabel"
			hint.add_theme_font_size_override(&"font_size", Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_BODY))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.custom_minimum_size = Vector2(_inner_width(), 0.0)
			hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(hint)
		else:
			choice_box.add_child(b)
		_choice_buttons.append(b)
		_choice_hints.append(hint)
		_fill_choice(b, hint, c, _choice_buttons.size())
	_mark_lead()
	choice_box.visible = not _choice_buttons.is_empty()


## A shut choice says why under itself on every card, one that shows no hints for the others too (S12: the exchequer's
## deeds were greyed without a word).
static func _tells_why(c: Dictionary) -> bool:
	return not bool(c.get("enabled", true)) and String(c.get("hint", "")).strip_edges() != ""


## The strong button face goes to the choice that takes the first focus (open, not marked `harm`), so the card never
## recommends a crime by its look either. No such choice: no strong face.
func _mark_lead() -> void:
	var lead := false
	for b: Button in _choice_buttons:
		var takes := not lead and not b.disabled and not bool(b.get_meta(&"harm", false))
		lead = lead or takes
		var face: StringName = &"PrimaryButton" if takes else &""
		if b.theme_type_variation != face:
			b.theme_type_variation = face


## The mark a choice that cannot be taken now carries besides its greyed face (UiPanelModel's "blocked" mark).
const SHUT_MARK := "✕ "


## `number` is the row's place in the list. A shut row has no number to press, and the rows below keep theirs.
func _fill_choice(b: Button, hint: Label, c: Dictionary, number: int) -> void:
	if b == null or not is_instance_valid(b):
		return
	b.text = PlainWords.line(String(c.get("text", String(c.get("id", "")))))
	b.tooltip_text = String(c.get("hint", ""))
	b.disabled = not bool(c.get("enabled", true))
	b.set_meta(&"harm", bool(c.get("harm", false)))
	# Colour is never the only sign (CONTROLS_WORDS.md): a choice that cannot be taken now also carries the shut mark.
	if b.disabled and not b.text.begins_with(SHUT_MARK):
		b.text = SHUT_MARK + b.text
	elif not b.disabled and number <= NUMBER_KEYS:
		b.text = "%d. %s" % [number, b.text]
	if hint != null and is_instance_valid(hint):
		hint.text = PlainWords.line(String(c.get("hint", "")))
		hint.visible = hint.text.strip_edges() != ""


## The n-th choice button in the order given (null past the end).
func choice_button_at(index: int) -> Button:
	if index < 0 or index >= _choice_buttons.size():
		return null
	return _choice_buttons[index]


func choice_button(id: String) -> Button:
	for b: Button in _choice_buttons:
		if is_instance_valid(b) and String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func choice_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for b: Button in _choice_buttons:
		if is_instance_valid(b):
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


func open() -> void:
	_ensure_built()
	visible = true
	if is_inside_tree():
		focus_first_choice.call_deferred()


## Keyboard / gamepad focus on the first choice that can be taken, else the close button (lane b-pad: a card whose
## choices are all closed off still answers ui_accept with "Close"). A choice marked `harm` never takes it: the key that
## opened the card, pressed once more, must not commit a crime. With nothing else to take, focus waits on the close
## button, and one step down is the first choice. Returns the control that took focus.
func focus_first_choice() -> Control:
	if not visible or not is_inside_tree() or not is_visible_in_tree():
		return null
	var held_back: Button = null
	for b: Button in _choice_buttons:
		if is_instance_valid(b) and not b.disabled and b.is_visible_in_tree():
			if not bool(b.get_meta(&"harm", false)):
				b.grab_focus()
				return b
			if held_back == null:
				held_back = b
	if window != null and window.close_button != null and window.close_button.is_visible_in_tree():
		if held_back != null:
			window.close_button.focus_neighbor_bottom = window.close_button.get_path_to(held_back)
		window.close_button.grab_focus()
		return window.close_button
	return null


func has_focus_inside() -> bool:
	if not visible or not is_inside_tree():
		return false
	var fo := get_viewport().gui_get_focus_owner()
	return fo != null and is_ancestor_of(fo)


## The choices were rebuilt under the focus (a new step of the same card): put focus back on the card.
func _refocus_if_lost() -> void:
	if visible and not has_focus_inside():
		focus_first_choice()


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func card_rect() -> Rect2:
	return window.window_rect() if window != null else Rect2()


func _on_choice_pressed(id: String) -> void:
	choice_selected.emit(id)


func _on_close_requested() -> void:
	close()
	dismissed.emit()


func _input(event: InputEvent) -> void:
	if visible and is_visible_in_tree() and PadLayers.chord_over_a_card(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for i in NUMBER_KEYS:
		var n := StringName(NUMBER_ACTION % (i + 1))
		if not planted_mute and InputMap.has_action(n) and event.is_action_pressed(n):
			get_viewport().set_input_as_handled()      # of a shut row too: no weapon is drawn behind the card
			var b := choice_button_at(i)
			if b != null and not b.disabled:
				b.grab_focus()
				_on_choice_pressed(String(b.get_meta(&"choice_id", "")))
			return
	# A direction or accept with nothing on the card focused puts focus back on it (also when the orchestrator owns
	# the back keys).
	if not has_focus_inside():
		for act: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
			if InputMap.has_action(act) and event.is_action_pressed(act) and focus_first_choice() != null:
				get_viewport().set_input_as_handled()
				return
	if not handle_cancel_action:
		return
	for act: StringName in CLOSE_ACTIONS:
		if InputMap.has_action(act) and event.is_action_pressed(act):
			_on_close_requested()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			return
