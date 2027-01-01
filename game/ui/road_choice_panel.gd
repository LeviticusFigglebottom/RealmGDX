class_name RoadChoicePanel
extends Control
## The first question of a new journey, asked properly (lane prod-first-look): a gilt panel at the left of the
## screen, so the player sees themselves arrive beside it, the question, and two large plaques one over the other. Each plaque names its key as the
## player has it bound (`dialogue_choice_1` / `dialogue_choice_2`); left / right and the confirm key, a pad, or the
## mouse work too; the back key leaves the question for later (it waits on the corner card and in the journal).
##
##   panel.configure(offer, text_scale); panel.open()     # offer: quests/data/orientation.json `offer`
##   panel.chosen.connect(func(id): ...)                   # "begin" | "skip" | "later"
##
## An offer with `told` instead of `begin` / `skip` is a card to read, not a question: one plaque, and every way of
## answering (its key, confirm, back) gives "told".
##
## The owner holds the modal state (cursor, player input, HUD). Per slot; no singleton; InputMap actions only.

signal chosen(id: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const KeyCap := preload("res://ui/kit/ui_keycap.gd")

const WIDTH := 540.0
const PICK_ACTIONS: Array[StringName] = [&"dialogue_choice_1", &"dialogue_choice_2"]
const CONFIRM_ACTIONS: Array[StringName] = [&"ui_accept", &"dialogue_confirm", &"interact"]
const LEFT_ACTIONS: Array[StringName] = [&"ui_left", &"dialogue_prev", &"ui_up"]
const RIGHT_ACTIONS: Array[StringName] = [&"ui_right", &"dialogue_next", &"ui_down"]
const LATER_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel", &"pause"]
const SCROLL_UP_ACTIONS: Array[StringName] = [&"menu_scroll_up"]
const SCROLL_DOWN_ACTIONS: Array[StringName] = [&"menu_scroll_down"]
const STORY_MIN_H := 90.0
## Keys still held from the walk in must not answer the question.
const DEAF_S := 0.35
const FADE_S := 0.35

var text_scale := 1.0
var selected := 0
var panel: PanelContainer
var buttons: Array[Button] = []
var _story: ScrollContainer
var _inners: Array[MarginContainer] = []
var _offer: Dictionary = {}
var _open_ms := 0
var _done := false
var _ids: Array[String] = ["begin", "skip"]
var _glyphs := -1
static var planted_torn := false       # tests only: built anew under the pressed button, as it was


func _init() -> void:
	name = "RoadChoicePanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## True for a card to read (one plaque), false for the question.
func is_told() -> bool:
	return _ids.size() == 1


func configure(offer: Dictionary, p_text_scale: float = 1.0) -> void:
	_offer = offer
	_ids.assign(["told"] if String(offer.get("told", "")) != "" else ["begin", "skip"])
	text_scale = p_text_scale


func open() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # overhaul-ok: empty root; hosts the panel, draws nothing
	if panel == null:
		_build()
	visible = true
	_done = false
	_open_ms = Time.get_ticks_msec()
	_layout()
	_layout.call_deferred()
	_focus(0)
	_story.set_deferred(&"scroll_vertical", 0)      # the story is read from its first line
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE_S)
	if not get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.connect(_layout)


func _exit_tree() -> void:
	if get_viewport() != null and get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.disconnect(_layout)


## Pad <-> keys: the plaques and the foot name the device in use; they are built again when it changes.
func _process(_dt: float) -> void:
	if not visible or panel == null or _glyphs == KeyCap.glyph_stamp():
		return
	# A mouse button going down is itself such a change. The plaque it holds must live until it is let go, or the click is lost.
	if not planted_torn and find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.is_pressed()):
		return
	var keep := selected
	buttons.clear()
	_inners.clear()
	remove_child(panel)
	panel.queue_free()
	panel = null
	_build()
	_layout()
	_focus(keep)


func _build() -> void:
	_glyphs = KeyCap.glyph_stamp()
	theme = Art.theme("menu_gilt", text_scale)
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override(&"separation", 18)
	col.add_child(head)
	head.add_child(_flourish(false))
	var title := Label.new()
	title.name = "Title"
	title.theme_type_variation = &"TitleLabel"
	title.text = String(_offer.get("title", ""))
	head.add_child(title)
	head.add_child(_flourish(true))

	var body := Label.new()
	body.name = "Body"
	body.text = String(_offer.get("body", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 380.0
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Larger text: when all of it is taller than the screen the story and the plaques scroll together (stick, wheel, or
	# moving to a plaque) between the title and the keys, which stay.
	_story = ScrollContainer.new()
	_story.name = "Story"
	_story.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_story)
	var told := VBoxContainer.new()
	told.name = "Told"
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	told.add_theme_constant_override(&"separation", 12)
	_story.add_child(told)
	told.add_child(body)
	body.minimum_size_changed.connect(_layout_soon)

	var row := VBoxContainer.new()
	row.name = "Plaques"
	row.add_theme_constant_override(&"separation", 10)
	told.add_child(row)
	for i in _ids.size():
		var id := _ids[i]
		row.add_child(_plaque(i, id, String(_offer.get(id, "")), String(_offer.get(id + "_hint", ""))))

	var foot := HFlowContainer.new()
	foot.name = "Foot"
	foot.alignment = FlowContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override(&"h_separation", 8)
	foot.add_theme_constant_override(&"v_separation", 6)
	col.add_child(foot)
	var pad: bool = KeyCap.pad_connected()
	var parts: Array = [[&"ui_accept", ScreenWords.w("road_choice.choose_the_lit_one")], [&"menu_back", ScreenWords.w("road_choice.decide_later_from_your_journal")]]
	if _ids.size() == 1:
		parts = []                       # one plaque says it itself; the confirm key answers it as ever
		foot.visible = false
	for part: Array in parts:
		var caps: PackedStringArray = KeyCap.action_caps(part[0], pad)
		if caps.is_empty():
			continue
		if foot.get_child_count() > 0:
			var gap := Control.new()
			gap.custom_minimum_size.x = 20.0
			foot.add_child(gap)
		foot.add_child(KeyCap.new(caps[0], Metrics.text_scale(text_scale), 13.0))
		if part[0] == &"menu_back":           # for the hand: the key was the only way to put it off
			var later := Button.new()
			later.name = "LaterButton"
			later.focus_mode = Control.FOCUS_NONE      # keys and pad have the back key
			later.text = String(part[1])
			later.pressed.connect(func() -> void: _choose("later"))
			foot.add_child(later)
			continue
		var l := Label.new()
		l.theme_type_variation = &"SubtitleLabel"
		l.text = String(part[1])
		foot.add_child(l)


func _flourish(flip: bool) -> TextureRect:
	var t: TextureRect = Art.image("hud_iron/flourish_gilt")
	t.flip_h = flip
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


func _plaque(i: int, id: String, words: String, hint: String) -> Button:
	var b := Button.new()
	b.name = "Plaque_%s" % id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	for st: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, Art.slice("menu_gilt/card"))
	for st: String in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, Art.slice("menu_gilt/card_selected"))
	b.pressed.connect(func() -> void: _choose(id))
	b.focus_entered.connect(func() -> void: selected = i)
	b.mouse_entered.connect(func() -> void: _focus(i))
	buttons.append(b)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(side, 20)
	for side: String in ["margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	_inners.append(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(row)
<<<<<<< HEAD
	# The number keys pick a plaque from the keyboard; a pad moves to it and confirms (the foot says so; one plaque alone has no foot
	# and bears the button itself).
	var pad: bool = KeyCap.pad_connected()
	var caps := PackedStringArray()
	if not pad or is_told():
		caps = KeyCap.action_caps(&"ui_accept" if pad else PICK_ACTIONS[i], pad)
=======
	# The number keys pick a plaque from the keyboard; a pad moves to it and confirms (the foot says so).
	var caps: PackedStringArray = KeyCap.action_caps(PICK_ACTIONS[i]) if not KeyCap.pad_connected() else \
			(KeyCap.action_caps(&"ui_accept", true) if _ids.size() == 1 else PackedStringArray())      # a card with one plaque has no line of keys under it: the plaque shows its own
>>>>>>> 77eb6704e0 (The pad's first hour buys through the stall's own window; a card with one plaque shows the button that closes it)
	if not caps.is_empty():
		row.add_child(KeyCap.new(caps[0], Metrics.text_scale(text_scale), 18.0))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 2)
	row.add_child(col)
	var t := Label.new()
	t.theme_type_variation = &"HeadingLabel"
	t.text = words
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	if hint == "":                       # one row, its words in the middle
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.minimum_size_changed.connect(_layout_soon)
		return b
	var h := Label.new()
	h.text = hint
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_theme_font_size_override(&"font_size", Metrics.font(19.0, text_scale, Metrics.FLOOR_BODY))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(h)
	m.minimum_size_changed.connect(_layout_soon)
	return b


func _layout_soon() -> void:
	if (load("res://ui/kit/layout_guard.gd") as GDScript).call(&"may", self, &"layout"):
		_layout.call_deferred()


func _layout() -> void:
	if panel == null or not is_inside_tree():
		return
	var canvas := Metrics.canvas_size(get_viewport())
	var safe := Metrics.safe_rect(canvas)
	var ts := Metrics.text_scale(text_scale)
	# Large text may take more of the width beside the figure than the usual two fifths.
	var share := 0.40 + 0.20 * clampf((ts - 1.3) / 0.45, 0.0, 1.0)
	var w := minf(minf(WIDTH * minf(ts, 1.3), maxf(WIDTH, canvas.x * share)), safe.size.x)
	panel.custom_minimum_size.x = w
	for i in buttons.size():
		buttons[i].custom_minimum_size.y = _inners[i].get_combined_minimum_size().y
	var story_h := (_story.get_child(0) as Control).get_combined_minimum_size().y
	_story.custom_minimum_size.y = 0.0
	_story.custom_minimum_size.y = minf(story_h, maxf(STORY_MIN_H, safe.size.y - panel.get_combined_minimum_size().y))
	panel.reset_size()
	panel.size.x = w
	# Left of the figure, which stands at the middle of the screen; on a narrow screen it gives way downward instead.
	# On a screen wider than 16:9 it keeps to the middle frame, beside the figure and not at the far edge.
	var left := Metrics.hud_frame(canvas).position.x
	panel.position = Vector2(left + minf(48.0, safe.size.x * 0.03), maxf(safe.position.y, (safe.end.y + safe.position.y - panel.size.y) * 0.62)).round()


func _focus(i: int) -> void:
	selected = clampi(i, 0, buttons.size() - 1)
	if buttons[selected].is_inside_tree():
		buttons[selected].grab_focus()


## Up / down: to the other plaque. When the lit one is scrolled out of view it is shown first, so none is skipped.
func _step(by: int) -> void:
	# A plaque taller than the room is read down first, a step at a time.
	var room := _story.get_global_rect()
	var lit := buttons[selected].get_global_rect()
	var step := room.size.y * 0.8
	if by > 0 and lit.end.y > room.end.y + 2.0:
		_story.scroll_vertical += ceili(minf(lit.end.y - room.end.y, maxf(step, lit.position.y - room.position.y - 1.0)))
		return
	if by < 0 and (lit.position.y < room.position.y - 2.0 or (selected == 0 and _story.scroll_vertical > 0)):
		_story.scroll_vertical -= ceili(step)
		return
	_focus(0 if by < 0 else 1)
	lit = buttons[selected].get_global_rect()
	if lit.end.y > room.end.y:
		_story.scroll_vertical += ceili(minf(lit.end.y - room.end.y, lit.position.y - room.position.y))
	elif lit.position.y < room.position.y:
		_story.scroll_vertical -= ceili(room.position.y - lit.position.y)


func _choose(id: String) -> void:
	if _done or Time.get_ticks_msec() - _open_ms < int(DEAF_S * 1000.0):
		return
	_done = true
	chosen.emit(id)


func _input(event: InputEvent) -> void:
	if not visible or _done or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouse:
		return
	for i in _ids.size():
		if _is(event, [PICK_ACTIONS[i]]):
			_take()
			_focus(i)
			_choose(_ids[i])
			return
	if _is(event, LEFT_ACTIONS):
		_take()
		_step(-1)
	elif _is(event, RIGHT_ACTIONS):
		_take()
		_step(1)
	elif _is(event, CONFIRM_ACTIONS):
		_take()
		_choose(_ids[selected])
	elif _is(event, SCROLL_UP_ACTIONS) or _is(event, SCROLL_DOWN_ACTIONS):
		_take()
		_story.scroll_vertical += 96 if _is(event, SCROLL_DOWN_ACTIONS) else -96
	elif _is(event, LATER_ACTIONS):
		_take()
		_choose("later" if _ids.size() > 1 else _ids[0])
	elif _is(event, SAVE_ACTIONS) and not planted_holds_save:
		pass         # the scene saves with the card open, and says so over it (LivingValley._quick_key_over_a_page): it was lost here without a word
	elif event is InputEventKey or event is InputEventJoypadButton:
		_take()      # nothing else answers while the question stands


const SAVE_ACTIONS: Array[StringName] = [&"quick_save", &"quick_load"]
static var planted_holds_save := false       # tests only: as it was


func _take() -> void:
	get_viewport().set_input_as_handled()


static func _is(event: InputEvent, actions: Array) -> bool:
	for a: StringName in actions:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			return true
	return false
