extends Control
## The journal's pop-up: a task begins, moves on or ends, and what was just written into the journal comes up under the
## compass with a quiet chime: the task's name, the new paragraph, the new aim. One at a time, for SHOW_S seconds or until
## he sends it away (Esc, a click, the pad's B); he walks on meanwhile. It never comes up in a fight, over a talk or over a
## page (`held` says so): it waits, and one that a fight or a page cuts short comes back afterwards with the time it had left.
##
##   hud_orchestrator.tell_task("Wilkin's Wagon", "Marta's nephew ...", "Ask Ser Aldric about the crag.", &"begun")
##
## Kinds: begun | moved | done | lost. One per player slot, a child of that slot's WorldHudOrchestrator; it keeps nothing
## the journal does not have, so it is not saved. No class_name: preload it.

signal shown(card: Dictionary)
signal spent(event: InputEvent)      ## the press that sent it away: the host keeps it from the sword or the next roll

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const HudLayout := preload("res://ui/kit/hud_layout.gd")
const KeyCap := preload("res://ui/kit/ui_keycap.gd")
const SHOW_S := 12.0
const FADE_S := 0.35
const DEAF_S := 0.5                  # a press already on its way when the card comes up is not an answer to it
const GAP_S := 0.6                   # between one card and the next
const WIDTH := 640.0
const TOP := 162.0                   # under the compass and the place's name (HudLayout.DIGEST)
const KIND_WORDS := {&"begun": "task_card.begun", &"moved": "task_card.moved", &"done": "task_card.done", &"lost": "task_card.lost"}
const CLOSE_ACTIONS: Array[StringName] = [&"menu_back", &"ui_cancel", &"pause"]

var text_scale := 1.0
var _letters := 1.0                  # the size drawn: his own, or the largest at which the whole text stands on a low screen
var held := Callable()               # () -> bool: a fight, a talk or a page is on; unset: never
var chime := Callable()              # () -> void
var panel: PanelContainer = null
var _waiting: Array[Dictionary] = []
var _now: Dictionary = {}
var _left := 0.0
var _age := 0.0
var _gap := 0.0
var _glyphs := -1


func _init() -> void:
	name = "TaskCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_lay)


func _exit_tree() -> void:
	if get_viewport() != null and get_viewport().size_changed.is_connected(_lay):
		get_viewport().size_changed.disconnect(_lay)


## Puts a card in the line. The same words twice are said once.
func tell(title: String, paragraph: String, aim := "", kind: StringName = &"moved") -> bool:
	var c := {"title": title.strip_edges(), "paragraph": paragraph.strip_edges(), "aim": aim.strip_edges(), "kind": kind if KIND_WORDS.has(kind) else &"moved"}
	if String(c["title"]) == "" or c == _now or _waiting.has(c):
		return false
	# What he has read the half of and is past already does not come back behind the new word of the same task; nor does a
	# step of it that still waited (QA 14: "Look into the wagon.", when he had).
	if not visible and String(_now.get("title", "")) == String(c["title"]):
		_end()
	_waiting.assign(_waiting.filter(func(o: Dictionary) -> bool: return o["title"] != c["title"] or o["kind"] != &"moved"))
	_waiting.append(c)
	return true


func current() -> Dictionary:
	return _now if visible else {}


## Does a card say this aim now, or in the next moment? One that has to wait for a fight or a talk does not count.
func tells(aim: String) -> bool:
	if visible and not _now.is_empty():
		return String(_now["aim"]) == aim
	return not (held.is_valid() and bool(held.call())) and _waiting.any(func(c: Dictionary) -> bool: return c["aim"] == aim)


func waiting() -> int:
	return _waiting.size()


## Another journey is loaded: what waited belongs to the last one.
func forget() -> void:
	_waiting.clear()
	_end()


## The letters' size has changed under a card that is up.
func redraw_card() -> void:
	if visible:
		_build()


func close() -> void:
	if not _now.is_empty():
		_end()
		_gap = GAP_S


func _end() -> void:
	_now = {}
	visible = false


func _process(dt: float) -> void:
	var stop := held.is_valid() and bool(held.call())
	if _now.is_empty():
		_gap = maxf(0.0, _gap - dt)
		if stop or _gap > 0.0 or _waiting.is_empty():
			return
		_now = _waiting.pop_front()
		_left = SHOW_S
		_raise()
		if chime.is_valid():
			chime.call()
		shown.emit(_now)
		return
	if stop:
		visible = false
		return
	if not visible:
		_raise()                       # he is free again: it comes back for the time it had left
	_age += dt
	_left -= dt
	modulate.a = clampf(minf(_age, _left) / FADE_S, 0.0, 1.0)
	if _glyphs != KeyCap.glyph_stamp():
		_build()
	if _left <= 0.0:
		close()


func _raise() -> void:
	_age = 0.0
	_build()
	modulate.a = 0.0
	visible = true


func _build() -> void:
	_letters = text_scale
	_write()
	while _letters > 1.0 and _tall() > _room():
		_letters = maxf(1.0, _letters - 0.125)
		_write()
	_lay.call_deferred()


func _tall() -> float:
	return panel.get_combined_minimum_size().y


func _room() -> float:
	return Metrics.safe_rect(Metrics.canvas_size(get_viewport())).size.y if is_inside_tree() else INF


func _write() -> void:
	_glyphs = KeyCap.glyph_stamp()
	if panel != null:
		remove_child(panel)
		panel.queue_free()
	theme = Art.theme("manuscript", _letters)
	panel = PanelContainer.new()
	panel.name = "Card"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	panel.add_child(col)
	var kind := _line(ScreenWords.w(String(KIND_WORDS[_now["kind"]])), &"SectionLabel", &"Kind")
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kind)
	var title := _line(String(_now["title"]), &"TitleLabel", &"Title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	if String(_now["paragraph"]) != "":
		col.add_child(_line(String(_now["paragraph"]), &"", &"Paragraph"))
	if String(_now["aim"]) != "":
		col.add_child(HSeparator.new())
		col.add_child(_line(String(_now["aim"]), &"HeadingLabel", &"Aim"))
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override(&"separation", 8)
	col.add_child(foot)
	var pad := KeyCap.pad_connected()
	for part: Array in [[&"menu_back" if pad else &"pause", "task_card.close"], [&"open_journal", "task_card.journal"]]:
		var caps: PackedStringArray = KeyCap.action_caps(part[0], pad)
		if caps.is_empty():
			continue
		foot.add_child(KeyCap.new(caps[0], Metrics.text_scale(_letters), 13.0))
		foot.add_child(_line(ScreenWords.w(part[1]), &"SubtitleLabel", &"Word", false))
	_lay()


func _line(words: String, kind: StringName, p_name: StringName, wraps := true) -> Label:
	var l := Label.new()
	l.name = p_name
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind != &"":
		l.theme_type_variation = kind
	else:
		l.add_theme_font_size_override(&"font_size", Metrics.font(20.0, _letters, Metrics.FLOOR_BODY))
	if wraps:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Under the compass, in the middle; a low window gives it more width instead of more height than there is.
func _lay() -> void:
	if panel == null or not is_inside_tree():
		return
	var canvas := Metrics.canvas_size(get_viewport())
	var safe := Metrics.safe_rect(canvas)
	var frame := HudLayout.frame(canvas)
	var top := frame.position.y + TOP * frame.size.y / 836.0
	var w := minf(WIDTH * Metrics.text_scale(_letters), safe.size.x)
	for _i in 6:
		panel.custom_minimum_size.x = w
		panel.size = Vector2(w, 0.0)
		if panel.get_combined_minimum_size().y <= safe.end.y - top or w >= safe.size.x:
			break
		w = minf(safe.size.x, w + 80.0)
	var h := panel.get_combined_minimum_size().y
	panel.size = Vector2(w, h)
	panel.position = Vector2((canvas.x - w) * 0.5, maxf(safe.position.y, minf(top, safe.end.y - h))).round()


func _input(event: InputEvent) -> void:
	if not visible or _age < DEAF_S or not event.is_pressed() or event.is_echo():
		return
	var gone := InputBinder.pointer_press(event) == &"left"
	for a: StringName in CLOSE_ACTIONS:
		gone = gone or (InputMap.has_action(a) and event.is_action_pressed(a))
	if gone:
		close()
		spent.emit(event)
		get_viewport().set_input_as_handled()
	elif InputMap.has_action(&"open_journal") and event.is_action_pressed(&"open_journal"):
		close()                        # the journal opens with these same words
