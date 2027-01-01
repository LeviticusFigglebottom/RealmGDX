class_name ItemSocket
extends Button
## Items lane: one recess with one thing in it, the same on the inventory page, the quick bar, a dead man's pack and a
## smith's rack. A thing is drawn in line (GearIcon); a count, a key cap, a price and a mark for what is worn sit in their
## own corners. The chosen socket wears the kit's lit card, never colour alone. Takes and gives by drag and drop, by focus
## and accept, and by the pad's secondary and tertiary buttons (signals; the page decides what they mean).

signal asked(what: StringName, socket: ItemSocket)     ## &"use" (double click, right click, secondary) | &"drop" (tertiary) | &"cell_1".. (a quick key)
signal given(data: Dictionary, socket: ItemSocket)     ## something was dropped on it

const Art := preload("res://ui/kit/ui_art.gd")
const MATERIAL := "forge_iron"  # theme-lint: ok (ui art material id)
const Metrics := preload("res://ui/kit/ui_metrics.gd")

var item_id := 0                      # ledger id, 0 = none (a shop's or a body's thing has its ItemModel in `item`)
var item: ItemModel
var spell := ""                       # a spell's name instead of a thing
var place := ""                       # "slot:head", "cell:3", "pack", "take", "sell"...
var icon_key := ""
var ghost_key := ""                   # drawn faint while the socket is empty: what belongs here
var count := 0
var cap := ""                         # a key cap ("1") at the foot
var tag := ""                         # a word or price at the foot
var worn := false                     # a small stud: this one is on you
var bad := false                      # worn out or broken: a notch drawn across the corner
var chosen := false
var accepts := Callable()             # func(data) -> bool
var px := 56.0
var said := ""                        # its name, beside the picture in up to two lines ("" = the picture alone)
var said_w := 0.0                     # the least room that name has
var _para := TextParagraph.new()
var ink: Color = Art.ink(MATERIAL)
var _font: Font


func _init(p_place := "", p_px := 56.0) -> void:
	place = p_place
	px = p_px
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = false
	var none := StyleBoxEmpty.new()
	for st: StringName in [&"normal", &"pressed", &"hover", &"hover_pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(st, none)
	_font = load("res://ui/ui_skin.gd").load_font(Art.FONT_LABEL)
	if _font == null:
		_font = ThemeDB.fallback_font
	_fit()


func _fit() -> void:
	custom_minimum_size = Vector2(px + said_w, px + (17.0 if cap != "" or tag != "" else 0.0))
	if said_w > 0.0:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_inside_tree():                 # two lines of it stand in the row, however large the letters
			custom_minimum_size.y = maxf(px, 2.0 * get_theme_font(&"font", &"Label").get_height(get_theme_font_size(&"font_size", &"Label")) + 4.0)


## The name beside the picture: what the thing is without pointing at it.
func name_beside(text: String, room: float) -> ItemSocket:
	said = text
	said_w = room
	_fit()
	queue_redraw()
	return self


func show_item(it: ItemModel, p_count := 1) -> ItemSocket:
	item = it
	item_id = it.item_id if it != null else 0
	icon_key = GearIcon.key_of(it)
	count = p_count
	bad = it != null and String(it.condition.get("state", "sound")) in ["damaged", "broken"]
	tooltip_text = GearCatalog.title(it) if it != null else tooltip_text
	_fit()
	queue_redraw()
	return self


func _notification(what: int) -> void:
	if what in [NOTIFICATION_ENTER_TREE, NOTIFICATION_THEME_CHANGED] and said_w > 0.0:
		_fit()
	if what in [NOTIFICATION_MOUSE_ENTER, NOTIFICATION_MOUSE_EXIT, NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT]:
		queue_redraw()


func _draw() -> void:
	var box := Rect2((size.x - px) * 0.5, 0.0, px, px)
	var whole := box
	if said_w > 0.0:
		whole = Rect2(Vector2.ZERO, size)
		box = Rect2(0.0, (size.y - px) * 0.5, px, px)
	var lit := chosen or has_focus() or is_hovered()
	draw_style_box(Art.slice(MATERIAL + ("/card_selected" if chosen else "/recess"), {scale = 0.8}), whole)
	if lit and not chosen:
		draw_rect(whole.grow(-2.0), Color(ink.r, ink.g, ink.b, 0.75 if has_focus() else 0.35), false, 1.5)
	var t := GearIcon.tex(icon_key if icon_key != "" else ghost_key)
	if t != null:
		var s := px * 0.76
		var a := 1.0 if icon_key != "" else 0.17
		if disabled:
			a *= 0.45
		draw_texture_rect(t, Rect2(box.position + Vector2.ONE * (px - s) * 0.5, Vector2.ONE * s), false, Color(Color.WHITE, a))
	if said_w > 0.0:
		_para.clear()
		_para.width = size.x - px - 8.0
		_para.max_lines_visible = 2
		_para.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_para.add_string(said, get_theme_font(&"font", &"Label"), get_theme_font_size(&"font_size", &"Label"))
		_para.draw(get_canvas_item(), Vector2(px + 2.0, (size.y - _para.get_size().y) * 0.5), Color(ink, 1.0 if lit else 0.88))
	if worn:
		var c := box.position + Vector2(9.0, 9.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), Art.accent(MATERIAL))
	if bad:
		var c := box.position + Vector2(px - 11.0, 11.0)
		draw_line(c + Vector2(-5, -5), c + Vector2(1, 0), ink, 1.6, true)
		draw_line(c + Vector2(1, 0), c + Vector2(-2, 2), ink, 1.6, true)
		draw_line(c + Vector2(-2, 2), c + Vector2(4, 6), ink, 1.6, true)
	var fs := Metrics.font(13.0, 1.0, Metrics.FLOOR_HUD_NUMBER)
	if count > 1:
		var n := str(count)
		var w := _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := box.end - Vector2(w + 6.0, 6.0)
		draw_string_outline(_font, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(Color.BLACK, 0.9))
		draw_string(_font, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	var foot := cap if cap != "" else tag
	if foot != "":
		var w := minf(_font.get_string_size(foot, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, size.x)
		draw_string(_font, Vector2((size.x - w) * 0.5, px + 13.0), foot, HORIZONTAL_ALIGNMENT_LEFT, size.x, fs, Color(ink.r, ink.g, ink.b, 0.95 if lit else 0.75))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).double_click and (event as InputEventMouseButton).button_mask != 0:
		asked.emit(&"use", self)
		accept_event()
	elif InputMap.has_action(&"block") and event is InputEventMouse and event.is_action_pressed(&"block"):
		asked.emit(&"use", self)              # the hand's other button, as everywhere
		accept_event()
	elif event.is_action_pressed(&"menu_secondary"):
		asked.emit(&"use", self)
		accept_event()
	elif event.is_action_pressed(&"menu_tertiary"):
		asked.emit(&"drop", self)
		accept_event()
	elif not event is InputEventMouse:
		var c := QuickBar.cell_of_event(event)
		if c != 0:
			asked.emit(StringName("cell_%d" % c), self)
			accept_event()


func _get_drag_data(_at: Vector2) -> Variant:
	if item == null and spell == "":
		return null
	var ghost := TextureRect.new()
	ghost.texture = GearIcon.tex(icon_key)
	ghost.custom_minimum_size = Vector2(48, 48)
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.size = Vector2(48, 48)
	set_drag_preview(ghost)
	return {"kind": "thing", "item_id": item_id, "spell": spell, "from": place, "socket": self}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and String((data as Dictionary).get("kind", "")) == "thing" and (not accepts.is_valid() or bool(accepts.call(data)))


func _drop_data(_at: Vector2, data: Variant) -> void:
	given.emit(data, self)
