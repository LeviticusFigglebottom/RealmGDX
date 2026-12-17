class_name LoadingVeil
extends CanvasLayer
## P1 perf: the loading card the launcher shows over every world swap (owner playtest 12-16: "it lagged really long
## on world load / entering tavern"). The player never sees a frozen game frame: the card is drawn before the load
## blocks, and it fades off once the new place has drawn its first frames.
##
## Regal register (UI_STYLE.md section 1.1, menu_gilt colours): a dark ground with a soft vignette, the place's name
## in IM Fell English SC between two fine gilt rules, a line in EB Garamond italic (what the door or the road is
## like, or a tip), and a progress line (gilt) under it. While the card is up it swallows input, so keys pressed
## during a long load never reach the new scene (nothing opens twice or stacks).
##
## Per launcher (no singleton). No RNG: the tip is picked by a counter.

const UiArtT := preload("res://ui/kit/ui_art.gd")
const LAYER := 120
const FADE_IN_S := 0.18
const FADE_OUT_S := 0.45
## A swap that blocks shorter than this (a parked valley coming back) gets a short fade instead of the full card.
const SHORT_LOAD_MS := 1000

const TIPS: Array[String] = [
	"The Flagon's door is always open: walk in, or stand at it and press E.",
	"F7 opens the waypost's carriage routes; the signpost itself stands where the highroad leaves the square.",
	"The valley keeps its own hours. What you leave at dusk may be different by morning.",
	"People remember who helped them, and who did not.",
	"A rest at the tavern passes the night; the valley's clock moves on with you.",
	"Roads are safer than woods, and woods are richer than roads.",
	"The notice board in the square carries the realm's small troubles. Some of them pay.",
	"Esc opens the menu and its settings; F1 shows the keys for the place you are in.",
]

var _root: Control
var _ground: ColorRect
var _vignette: TextureRect
var _title: Label
var _line: Label
var _place: Label
var _bar_back: ColorRect
var _bar_fill: ColorRect
var _rule_top: ColorRect
var _rule_bottom: ColorRect
var _tween: Tween
var _tip_i := 0
var _up := false
var _shown_at_ms := 0
## How many times the card was raised, and the input events it swallowed (tests and door_perf read them).
var raised := 0
var swallowed := 0


func _init() -> void:
	name = "LoadingVeil"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_build()
	visible = false


func _build() -> void:
	var pal: Dictionary = UiArtT.palette("menu_gilt")
	_root = Control.new()
	_root.name = "VeilRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_ground = ColorRect.new()
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)  # overhaul-ok: the loading veil hides the whole screen while a place loads
	_ground.color = (pal["ground"] as Color).darkened(0.35)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ground)
	# A warm glow in the middle falling to near black at the edges (lamplight on a dark wall).
	var g := Gradient.new()
	g.set_color(0, Color(0.42, 0.20, 0.10, 0.55))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	_vignette = TextureRect.new()
	_vignette.texture = gt
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_vignette)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(col)
	_place = _label(UiArtT.FONT_BODY_ITALIC, 22, pal["muted"] as Color)
	col.add_child(_place)
	_rule_top = _rule(pal["accent"] as Color)
	col.add_child(_rule_top)
	_title = _label(UiArtT.FONT_TITLE, 54, pal["ink"] as Color)
	col.add_child(_title)
	_rule_bottom = _rule(pal["accent"] as Color)
	col.add_child(_rule_bottom)
	_line = _label(UiArtT.FONT_BODY_ITALIC, 26, pal["ink"] as Color)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(760, 0)
	col.add_child(_line)
	var bar_box := CenterContainer.new()
	bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.custom_minimum_size = Vector2(0, 26)
	col.add_child(bar_box)
	_bar_back = ColorRect.new()
	_bar_back.custom_minimum_size = Vector2(420, 2)
	_bar_back.color = Color(pal["accent"] as Color, 0.22)
	_bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.add_child(_bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = pal["accent"] as Color
	_bar_fill.size = Vector2(0, 2)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_back.add_child(_bar_fill)


func _label(font_path: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", load(font_path) as Font)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rule(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(360, 1)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.color = Color(c, 0.75)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The next tip (a fixed rotation, no RNG).
func next_tip() -> String:
	var t := TIPS[_tip_i % TIPS.size()]
	_tip_i += 1
	return t


## Raises the card: `title` the place, `line` a sentence under it ("" = the next tip), `place` a small line above it
## (the settlement and the hour). The caller waits `await veil.drawn()` before it starts a load that blocks.
func raise(title: String, line: String = "", place: String = "", progress: float = 0.0) -> void:
	_title.text = title
	_line.text = line if line != "" else next_tip()
	_place.text = place
	_place.visible = place != ""
	set_progress(progress)
	raised += 1
	_up = true
	_shown_at_ms = Time.get_ticks_msec()
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_root.modulate.a = 1.0 if DisplayServer.get_name() == "headless" else maxf(_root.modulate.a, 0.0)
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 1.0, FADE_IN_S)


## Waits until the card is fully opaque and has been drawn (headless: two frames).
func drawn() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if DisplayServer.get_name() != "headless":
		var end := Time.get_ticks_msec() + int(FADE_IN_S * 1000.0) + 400
		while _root.modulate.a < 0.999 and Time.get_ticks_msec() < end:
			await tree.process_frame
		_root.modulate.a = 1.0
	await tree.process_frame
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func set_progress(p: float) -> void:
	if _bar_fill != null and _bar_back != null:
		_bar_fill.size = Vector2(_bar_back.custom_minimum_size.x * clampf(p, 0.0, 1.0), 2.0)


func is_up() -> bool:
	return _up


## Lowers the card after `hold_frames` drawn frames of the new place (its first frames carry the pipeline and shadow
## warm-up), then fades it off. Input pressed while it was up is dropped.
func lower(hold_frames: int = 3) -> void:
	if not _up:
		return
	set_progress(1.0)
	if is_inside_tree():
		for i in hold_frames:
			await get_tree().process_frame
	Input.flush_buffered_events()
	_release_held_actions()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_root.modulate.a = 0.0
		_finish_lower()
		return
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 0.0, FADE_OUT_S)
	_tween.tween_callback(_finish_lower)
	_up = false


func _finish_lower() -> void:
	_up = false
	if _root.modulate.a <= 0.001:
		visible = false


## Actions held only because their press arrived during the load are let go (no walking off, no menu toggle).
func _release_held_actions() -> void:
	for a: StringName in InputMap.get_actions():
		if String(a).begins_with("ui_"):
			continue
		if Input.is_action_pressed(a):
			Input.action_release(a)


func _input(event: InputEvent) -> void:
	if _up and not (event is InputEventMouseMotion):
		swallowed += 1
		get_viewport().set_input_as_handled()


## The milliseconds the card has been up (0 when down).
func up_ms() -> int:
	return Time.get_ticks_msec() - _shown_at_ms if _up else 0
