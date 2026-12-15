extends Control
## The shared right-side interaction card (docs/UI_GODOT_AUDIT_SPEC.md S23, S26-S28, pattern P6): one docked
## window for "something in the world is asking you a question": an activity station, a road encounter, a
## wilderness site, a waypost. The world stays visible to its left under a light scrim.
##
##   const InteractionCard := preload("res://ui/interaction_card.gd")
##   var card := InteractionCard.new()
##   parent.add_child(card)
##   card.configure_card({title = "The Smithy", subtitle = "Belorgard", body = "The forge is hot.",
##       choices = [{id = "work", text = "Work the bellows", enabled = true, hint = "Costs an hour"}],
##       footer = "Esc to step away", realm_material = "forge_iron"})
##   card.choice_selected.connect(_on_choice)
##   card.open()
##
## Per-surface instance; no singletons, no player state. It never writes Input.mouse_mode.

const UiWindow := preload("res://ui/kit/ui_window.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

signal choice_selected(id: String)
signal dismissed

const MAX_SIZE := Vector2(520.0, 700.0)
const SCRIM_ALPHA := 0.25
const BODY_FONT_DU := 17.0
const HINT_FONT_DU := 14.0
const CLOSE_ACTIONS: Array[StringName] = [&"ui_cancel", &"menu_back"]

var realm_material: String = "forge_iron"
var text_scale: float = 1.0
## Leave false when the owner routes the close action itself.
var handle_cancel_action: bool = true

var window: UiWindow = null
var body_label: Label = null
var choice_box: VBoxContainer = null
var footer_label: Label = null
var _scroll: ScrollContainer = null
var _body_col: VBoxContainer = null
var _spec: Dictionary = {}
var _choice_buttons: Array[Button] = []
var _built: bool = false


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
		realm_material = realm_material, max_size = MAX_SIZE, dock = UiWindow.DOCK_RIGHT,
		scrim_alpha = SCRIM_ALPHA, text_scale = text_scale, show_close = true, close_text = "Leave",
	})
	add_child(window)
	window.close_requested.connect(_on_close_requested)

	var slot: VBoxContainer = window.content()
	_scroll = ScrollContainer.new()
	_scroll.name = "BodyScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.add_child(_scroll)
	_body_col = VBoxContainer.new()
	_body_col.name = "BodyColumn"
	_body_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_col.add_theme_constant_override(&"separation", 12)
	_scroll.add_child(_body_col)

	body_label = Label.new()
	body_label.name = "Body"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_col.add_child(body_label)

	choice_box = VBoxContainer.new()
	choice_box.name = "Choices"
	choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.add_theme_constant_override(&"separation", 8)
	slot.add_child(choice_box)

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
	return maxf(240.0, MAX_SIZE.x - pad - 16.0)


func _apply_fonts() -> void:
	var body_px := Metrics.font(BODY_FONT_DU, text_scale, Metrics.FLOOR_BODY)
	if body_label != null:
		body_label.add_theme_font_size_override(&"font_size", body_px)
		body_label.custom_minimum_size = Vector2(_inner_width(), 0.0)
	if footer_label != null:
		footer_label.add_theme_font_size_override(&"font_size", Metrics.font(HINT_FONT_DU, text_scale, Metrics.FLOOR_LABEL))
		footer_label.custom_minimum_size = Vector2(_inner_width(), 0.0)


## spec: {title, subtitle, body, choices: [{id, text, enabled, hint}], footer, realm_material, theme_override, text_scale}
func configure_card(spec: Dictionary) -> void:
	_spec = spec.duplicate(true)
	if spec.has("theme_override"):
		_spec["theme_override"] = spec["theme_override"]   # a Theme is shared, never deep-copied
	realm_material = String(_spec.get("realm_material", realm_material))
	text_scale = float(_spec.get("text_scale", text_scale))
	if _built:
		_apply_spec()


func _apply_spec() -> void:
	var th: Variant = _spec.get("theme_override", null)
	window.configure({realm_material = realm_material, text_scale = text_scale, theme_override = th as Theme})
	window.set_title(String(_spec.get("title", "")), String(_spec.get("subtitle", "")))
	body_label.text = String(_spec.get("body", ""))
	body_label.visible = body_label.text.strip_edges() != ""
	footer_label.text = String(_spec.get("footer", ""))
	footer_label.visible = footer_label.text.strip_edges() != ""
	_apply_fonts()
	_rebuild_choices(_spec.get("choices", []) as Array)


func _rebuild_choices(choices: Array) -> void:
	for b: Button in _choice_buttons:
		if is_instance_valid(b):
			choice_box.remove_child(b)
			b.queue_free()
	_choice_buttons.clear()
	var btn_px := Metrics.font(16.0, text_scale, Metrics.FLOOR_BODY)
	var first := true
	for c_v: Variant in choices:
		if not (c_v is Dictionary):
			continue
		var c := c_v as Dictionary
		var id := String(c.get("id", ""))
		var b := Button.new()
		b.name = "Choice_%s" % (id if id != "" else str(_choice_buttons.size()))
		b.text = String(c.get("text", id))
		b.tooltip_text = String(c.get("hint", ""))
		b.disabled = not bool(c.get("enabled", true))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 44.0)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override(&"font_size", btn_px)
		if first:
			b.theme_type_variation = &"PrimaryButton"
		first = false
		b.set_meta(&"choice_id", id)
		b.pressed.connect(_on_choice_pressed.bind(id))
		choice_box.add_child(b)
		_choice_buttons.append(b)
	choice_box.visible = not _choice_buttons.is_empty()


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
	for b: Button in _choice_buttons:
		if is_instance_valid(b) and not b.disabled and is_inside_tree():
			b.grab_focus.call_deferred()
			break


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


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not handle_cancel_action:
		return
	for act: StringName in CLOSE_ACTIONS:
		if InputMap.has_action(act) and event.is_action_pressed(act):
			_on_close_requested()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			return
