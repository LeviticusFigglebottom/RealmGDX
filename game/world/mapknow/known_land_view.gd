extends HBoxContainer
## Cloud U, the drawn map: the valley's sheet as a page. The chart with its toggles (which are its legend) on the left;
## on the right what is picked, the player's own pins and notes, and all that is marked as a list, so the pad and the
## keyboard reach every mark. While it is open it looks twice a second for something new and repaints only then;
## closed it does nothing at all.

const Plan := preload("res://world/mapknow/known_land_plan.gd")
const Chart := preload("res://world/mapknow/known_land_chart.gd")
const Words := preload("res://ui/kit/screen_words.gd")
const UiArt := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
const LOOK_S := 0.5
const OWN_MAX := 60
const CLOSER: Array[float] = [1.0, 1.7, 2.9, 5.0]
const TOGGLE_SHAPES := {"arterial": "line_arterial", "lane": "line_lane", "trail": "line_trail", "danger": "spikes", "own": "flag"}


## A button with one of the map's signs before its words; struck through while its toggle is off.
class SignButton:
	extends Button
	const ChartT := preload("res://world/mapknow/known_land_chart.gd")
	var shape := ""
	var colour := Color.BLACK
	var chosen := false: set = set_chosen
	static var _room: ImageTexture = null

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		if _room == null:
			_room = ImageTexture.create_from_image(Image.create(22, 22, false, Image.FORMAT_RGBA8))
		icon = _room                      # room for the sign, which is drawn
		_dress()

	func set_chosen(on: bool) -> void:
		if on != chosen:
			chosen = on
			_dress()

	## A line of the page, not a plaque: the sheet needs the room. The focused one is boxed, the chosen one tinted.
	func _dress() -> void:
		var ink: Color = UiArt.ink("manuscript")
		for st: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(ink, 0.0 if st == &"focus" else (0.16 if chosen else (0.09 if st in [&"hover", &"hover_pressed"] else 0.03)))
			sb.border_color = ink
			sb.set_border_width_all(2 if st == &"focus" else 0)
			sb.set_corner_radius_all(3)
			sb.content_margin_left = 5
			sb.content_margin_right = 7
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			add_theme_stylebox_override(st, sb)
		for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			add_theme_color_override(c, ink)

	func set_words_px(px: int) -> void:
		add_theme_font_override(&"font", UiSkin.load_font(UiArt.FONT_BODY))
		add_theme_font_size_override(&"font_size", px)

	func _draw() -> void:
		var ink: Color = UiArt.ink("manuscript")
		var sb := get_theme_stylebox(&"normal")
		var at := Vector2(sb.get_margin(SIDE_LEFT) + 11.0, size.y * 0.5)
		ChartT.draw_glyph(self, shape, at + (Vector2(0, 7) if shape == "flag" else Vector2.ZERO), 8.0, colour, ink)
		if toggle_mode and not button_pressed:
			draw_line(at + Vector2(-11, 9), at + Vector2(11, -9), ink, 2.0, true)


var page: RefCounted = null         # known_land_page: what feeds it
var plan: RefCounted = Plan.new()
var chart: Control = null
var selected := ""
var closer := 0                     # index in CLOSER
var looks := 0                      # how often it looked (tests: none while closed)
var _src: Dictionary = {}
var _entries: Array[Dictionary] = []
var _seen := 0                      # hash of what is drawn
var _list_seen := 0
var _land := Rect2()
var _land_n := -1
var _scale := 1.0
var _timer: Timer = null
var _toggles: Dictionary = {}       # id -> SignButton
var _what: Label = null
var _said: Label = null
var _whence: Label = null
var _own_words: LineEdit = null
var _where: Label = null
var _off_btn: Button = null
var _nearer: Button = null
var _farther: Button = null
var _list: VBoxContainer = null


func setup(p_page: RefCounted) -> void:
	page = p_page
	theme = UiArt.theme("manuscript", _scale)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 14)
	_build()
	_timer = Timer.new()
	_timer.name = "Look"
	_timer.wait_time = LOOK_S
	_timer.timeout.connect(refresh)
	add_child(_timer)
	set_process(false)
	visibility_changed.connect(_on_shown)


func set_text_scale(s: float) -> void:
	if not is_equal_approx(s, _scale):
		_scale = s
		theme = UiArt.theme("manuscript", s)
		chart.set(&"text_scale", s)
		for b: SignButton in _toggles.values():
			b.set_words_px(_px())
		_list_seen = 0


func _px() -> int:
	return Metrics.font(17.0, _scale, 16)


func _enter_tree() -> void:
	_on_shown.call_deferred()


func _on_shown() -> void:
	if _timer == null or not _timer.is_inside_tree():
		return
	if is_visible_in_tree():
		if _timer.is_stopped():
			_timer.start()
		refresh(true)
	else:
		_timer.stop()
		set_process(false)


# ------------------------------------------------------------------ building

func _build() -> void:
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.1
	left.add_theme_constant_override(&"separation", 6)
	add_child(left)
	chart = Chart.new()
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart.custom_minimum_size = Vector2(420, 300)
	chart.set(&"words_of", tooltip_of)
	chart.connect(&"picked", pick)
	chart.connect(&"pointed", _on_pointed)
	chart.resized.connect(refresh.bind(true))
	left.add_child(chart)
	var flow := HFlowContainer.new()
	flow.name = "MapToggles"
	flow.add_theme_constant_override(&"h_separation", 4)      # nearer along the row than down it: the arrows and the
	flow.add_theme_constant_override(&"v_separation", 9)      # pad go to the nearest, and "right" must mean the next one
	left.add_child(flow)
	for id: String in Plan.TOGGLES:
		var b := SignButton.new()
		b.name = "Toggle_" + id
		b.text = Words.w("screen.known_land.show_" + id)
		b.toggle_mode = true
		b.shape = String(TOGGLE_SHAPES.get(id, Plan.MARK_SHAPES.get(id, "")))
		b.colour = Chart.ink_of("signs", id)
		b.toggled.connect(_on_toggle.bind(id))
		b.set_words_px(_px())
		flow.add_child(b)
		_toggles[id] = b
	_farther = _button(flow, "MapFarther", "screen.known_land.farther", func() -> void: _zoom(-1))
	_nearer = _button(flow, "MapNearer", "screen.known_land.nearer", func() -> void: _zoom(1))

	var scroll := ScrollContainer.new()
	scroll.name = "MapSide"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(250, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override(&"separation", 6)
	scroll.add_child(side)
	_what = _label(side, "PickedWhat", &"HeadingLabel")
	_said = _label(side, "PickedWords", &"")
	_whence = _label(side, "PickedWhence", &"SubtitleLabel")
	side.add_child(HSeparator.new())
	_where = _label(side, "OwnWhere", &"SubtitleLabel")
	_own_words = LineEdit.new()
	_own_words.name = "OwnWords"
	_own_words.placeholder_text = Words.w("screen.known_land.own_words")
	_own_words.max_length = OWN_MAX
	side.add_child(_own_words)
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 6)
	side.add_child(row)
	_button(row, "OwnPin", "screen.known_land.add_pin", _on_own.bind("pin"))
	_button(row, "OwnNote", "screen.known_land.add_note", _on_own.bind("note"))
	_off_btn = _button(row, "OwnOff", "screen.known_land.take_off", _on_off)
	side.add_child(HSeparator.new())
	_label(side, "ListHead", &"HeadingLabel").text = Words.w("screen.known_land.list")
	_list = VBoxContainer.new()
	_list.name = "MarkList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 3)
	side.add_child(_list)


func _label(box: Container, node_name: String, variation: StringName) -> Label:
	var l := Label.new()
	l.name = node_name
	l.theme_type_variation = variation
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	box.add_child(l)
	return l


func _button(box: Container, node_name: String, key: String, cb: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = Words.w(key)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	box.add_child(b)
	return b


# ------------------------------------------------------------------ looking and drawing

## Looks at what the slot knows; repaints when something of it, or of the view, is new (or `force`).
func refresh(force := false) -> void:
	if page == null or not is_visible_in_tree():
		return
	looks += 1
	_src = page.call(&"gather")
	if _src.is_empty():
		return
	var snap: Dictionary = _src["snap"]
	if int(snap["fog"]["revealed"]) != _land_n or force:
		_land_n = int(snap["fog"]["revealed"])
		_land = Plan.lit_bounds(snap["fog"])
		page.call(&"want_land", snap["fog"])
		set_process(int((page.get(&"sheet") as RefCounted).call(&"pending")) > 0)
	_entries = Plan.entries(snap)
	if selected != "" and picked().is_empty():
		selected = ""
	var me: Variant = _src["me"]
	var key := hash([snap["fog"]["revealed"], snap["roads"], snap["marks"], snap["pins"], snap["notes"], snap["dangers"].map(func(d: Dictionary) -> Array:
			return [d["x"], d["z"], roundi(float(d["level"]) * 20.0), d["words"], d["age_days"]]),
		((me as Vector2) / 2.0).round() if me is Vector2 else Vector2.INF, roundi(float(_src["yaw"]) * 8.0), chart.size, selected, closer, chart.get(&"spot")])
	if key == _seen and not force:
		return
	_seen = key
	_draw_chart()
	_fill_side(snap)


func _draw_chart() -> void:
	if chart.size.x < 16.0 or chart.size.y < 16.0:
		return
	var p := picked()
	var focus: Variant = p.get("m", _src["me"])
	var v := Plan.fit(Plan.bounds_of(_src["snap"], _land, _src["me"]), chart.size, CLOSER[closer], focus)
	chart.set(&"sheet", page.get(&"sheet"))
	chart.call(&"show_orders", plan.call(&"build", _src, v, chart.size), v, selected)


func _process(_dt: float) -> void:
	if not is_visible_in_tree() or not bool(page.call(&"paint_land")):
		set_process(false)
	else:
		chart.queue_redraw()


func _fill_side(snap: Dictionary) -> void:
	var on: Dictionary = page.get(&"on")
	for id: String in _toggles:
		(_toggles[id] as SignButton).set_pressed_no_signal(bool(on[id]))
		(_toggles[id] as SignButton).queue_redraw()
	_farther.disabled = closer == 0
	_nearer.disabled = closer == CLOSER.size() - 1
	var p := picked()
	_what.text = title_of(p) if not p.is_empty() else Words.w("screen.known_land.none_picked" if not _entries.is_empty() else "screen.known_land.nothing")
	_said.text = String(p.get("words", ""))
	_said.visible = _said.text != ""
	_whence.text = whence_of(p)
	_whence.visible = _whence.text != ""
	_where.text = Words.w("screen.known_land.own_there" if chart.get(&"spot") is Vector2 else "screen.known_land.own_here")
	_off_btn.disabled = not String(p.get("op", "")) in ["pin", "note"]
	var key := hash([_entries.map(func(e: Dictionary) -> Array: return [e["key"], Plan.rank_of(e), e["words"]]), snap["slot"]])
	if key != _list_seen:
		_list_seen = key
		_fill_list()
	for b: Node in _list.get_children():
		(b as SignButton).chosen = String(b.get_meta(&"mark_key")) == selected


func _fill_list() -> void:
	var held := ""
	for b: Node in _list.get_children():
		if (b as Control).has_focus():
			held = String(b.get_meta(&"mark_key"))
		_list.remove_child(b)
		b.queue_free()
	for e: Dictionary in _entries:
		var b := SignButton.new()
		b.text = String(e["words"])
		b.shape = String(e["shape"])
		b.colour = Chart.ink_of("signs", "own" if e["op"] in ["pin", "note"] else Plan.rank_of(e))
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta(&"mark_key", String(e["key"]))
		b.pressed.connect(pick.bind(String(e["key"])))
		b.focus_entered.connect(pick.bind(String(e["key"])))
		b.set_words_px(_px())
		_list.add_child(b)
		if held == String(e["key"]):
			b.grab_focus.call_deferred()


# ------------------------------------------------------------------ words

func picked() -> Dictionary:
	for e: Dictionary in _entries:
		if String(e["key"]) == selected:
			return e
	return {}


## What kind of thing it is, said: "Hearsay", "Proved true", "Danger" ...
func title_of(e: Dictionary) -> String:
	return Words.w("screen.known_land.is_" + Plan.rank_of(e)) if not e.is_empty() else ""


## Who said it, or how fresh the word is.
func whence_of(e: Dictionary) -> String:
	if e.is_empty():
		return ""
	if e["op"] == "danger":
		var lv := float(e["level"])
		return Words.w("screen.known_land.danger_%s" % ("great" if lv > 0.6 else ("some" if lv > 0.25 else "little"))) + " " \
			+ (Words.wp("screen.known_land.heard_days", int(e["days"])) if int(e["days"]) > 0 else Words.w("screen.known_land.heard_today"))
	if e["op"] == "mark":
		var src := String(e["source"])
		match String(e["kind"]):
			"sign", "map", "tales":
				return Words.w("screen.known_land.from_" + String(e["kind"]))
			"rumour":
				return Words.w("screen.known_land.from_teller", {"who": src}) if src != "" else ""
	return ""


func tooltip_of(e: Dictionary) -> String:
	return "%s\n%s" % [title_of(e), String(e.get("words", ""))]


# ------------------------------------------------------------------ what the player does

func pick(key: String) -> void:
	if key == selected:
		return
	selected = key
	refresh()


func _on_pointed(m: Vector2) -> void:
	chart.set(&"spot", m)
	refresh()


func _on_toggle(is_on: bool, id: String) -> void:
	(page.get(&"on") as Dictionary)[id] = is_on
	refresh(true)


func _zoom(dir: int) -> void:
	closer = clampi(closer + dir, 0, CLOSER.size() - 1)
	refresh(true)
	if (_nearer if dir > 0 else _farther).disabled:         # the pad stays on a live button
		(_farther if dir > 0 else _nearer).grab_focus()


func _on_own(kind: String) -> void:
	var m: Variant = chart.get(&"spot")
	if not (m is Vector2):
		m = _src.get("me")
	if not (m is Vector2):
		m = Vector2.ZERO
	(page.get(&"on") as Dictionary)["own"] = true
	selected = String(page.call(&"add_own", kind, _own_words.text, m))
	_own_words.text = ""
	chart.set(&"spot", null)
	refresh(true)


func _on_off() -> void:
	var p := picked()
	if p.is_empty() or not String(p["op"]) in ["pin", "note"]:
		return
	page.call(&"remove_own", int(p["id"]))
	selected = ""
	refresh(true)
	(find_child("OwnPin", true, false) as Button).grab_focus()


## The pad has no pointer: its pick button steps through the marks.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventJoypadButton) or _entries.is_empty():
		return
	if InputMap.has_action(Chart.PICK) and event.is_action_pressed(Chart.PICK):
		var at := -1
		for i in _entries.size():
			if String(_entries[i]["key"]) == selected:
				at = i
		pick(String(_entries[(at + 1) % _entries.size()]["key"]))
		get_viewport().set_input_as_handled()
