extends Control
## The shared window shell (docs/UI_GODOT_AUDIT_SPEC.md 3.4, 3.7): a scrim over the world and one framed window
## that is centred or docked inside the safe frame and never larger than its maximum size, so the world stays
## visible around it. Header (title, subtitle, close), optional tab row, then the content slot.
##
##   var win := UiWindow.new()
##   win.configure({realm_material = "menu_gilt", max_size = Vector2(1040, 760), dock = UiWindow.DOCK_CENTER})
##   parent.add_child(win)
##   win.set_title("Settings", "Changes are kept as you make them")
##   win.set_tabs([{id = "display", text = "Display"}], "display")
##   win.content().add_child(my_page)
##
## Per-surface instance; no singletons. It never writes Input.mouse_mode.

const Art := preload("res://ui/kit/ui_art.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const WholeWords := preload("res://ui/kit/whole_words.gd")
const WordRow := preload("res://ui/kit/word_row.gd")
const LayoutGuard := preload("res://ui/kit/layout_guard.gd")

signal close_requested
signal tab_selected(id: String)

const DOCK_CENTER := 0
const DOCK_LEFT := 1
const DOCK_RIGHT := 2
## Centred in the space to the right of a left column of `dock_reserve` du (settings beside the pause arch).
const DOCK_RIGHT_OF := 3

var realm_material: String = "menu_gilt"
var max_size: Vector2 = Vector2(1040, 760)
var dock: int = DOCK_CENTER
var dock_reserve: float = 0.0
var scrim_alpha: float = 0.5
var text_scale: float = 1.0
var show_close: bool = true
var close_text: String = "Close"
## Optional Theme used instead of the realm material's (a culture skin from UiSkin.build_theme).
var theme_override: Theme = null
## Optional frame art name (e.g. "manuscript/cover"); defaults to the material's frame.
var frame_art: String = ""
## Lines the title may take. 1 clips with an ellipsis; 2 lets a long name ("Captain's Tilting Pell & Sparring
## Ring") wrap instead of losing its end.
var title_lines: int = 1
## On a canvas so low that the header and the tabs leave the page no room, the whole window scrolls. Set before it is
## built; not with `fit_height`, whose window is as tall as what it holds.
var scroll_when_low: bool = false
var column_scroll: ScrollContainer = null
## True: the window is as tall as its contents need, up to max_size.y (cards). False: always max_size.
var fit_height: bool = false
## True: the subtitle line keeps its height when a page has no subtitle, so a tabbed window's tab row and
## content sit at the same place on every tab.
var reserve_subtitle: bool = false
## True: the header's extra controls (links, key hints) stand on the subtitle's line instead of beside the title, so
## a row of links never cuts the title short.
var extra_below: bool = false

## The size of the window whose tabs' place this one keeps when it is laid out larger, so that a tab stays under the hand that chose it; ZERO:
## the tabs go with the window.
var tabs_as := Vector2.ZERO
## In a window under FOLD_UNDER high, at a text over FOLD_TEXT, the head folds to one line: the tabs, the links behind them in the same
## strip, and the way out. The title steps aside: the tab that is lit says it. The page is what one opens the window for.
var fold_low := false
const FOLD_UNDER := 600.0
const FOLD_TEXT := 1.5
static var planted_no_fold := false      # tests: title, links and tabs one above the other, however low the window
var folded := false
var _given := false
var _links_home: Container = null

var scrim: ColorRect
var panel: PanelContainer
var title_label: Label
var subtitle_label: Label
var close_button: Button
var header_row: HBoxContainer
var header_extra: Container
var tab_row: HBoxContainer
var footer_row: Container
var _tab_rod: Panel
var _tab_box: VBoxContainer
var _tab_gap: Control
var _tab_margin: MarginContainer
var _tab_line: HBoxContainer
var _strip: HBoxContainer
var _content: VBoxContainer
var _tabs: Array = []
var _active_tab: String = ""
var _built: bool = false
var _layout_queued: bool = false


func configure(opts: Dictionary) -> void:
	for k: String in opts.keys():
		if k in self:
			set(k, opts[k])
	if _built:
		_apply_theme()
		_layout()


func _ready() -> void:
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scrim = ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.015, 0.012, scrim_alpha)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP if scrim_alpha > 0.0 else Control.MOUSE_FILTER_IGNORE
	scrim.visible = scrim_alpha > 0.0
	scrim.set_meta(&"ui_full_bleed", true)
	add_child(scrim)

	panel = PanelContainer.new()
	panel.name = "Window"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var col := VBoxContainer.new()
	col.name = "Column"
	col.add_theme_constant_override(&"separation", 10)
	if scroll_when_low:
		column_scroll = (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
		column_scroll.name = "ColumnScroll"
		panel.add_child(column_scroll)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column_scroll.add_child(col)
	else:
		panel.add_child(col)

	header_row = HBoxContainer.new()
	header_row.name = "Header"
	header_row.add_theme_constant_override(&"separation", 14)
	col.add_child(header_row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override(&"separation", 0)
	header_row.add_child(titles)
	title_label = Label.new()
	title_label.name = "Title"
	title_label.theme_type_variation = &"TitleLabel"
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.clip_text = true
	titles.add_child(title_label)
	subtitle_label = Label.new()
	subtitle_label.name = "Subtitle"
	subtitle_label.theme_type_variation = &"SubtitleLabel"
	# Larger text: the subtitle wraps under the title, its words whole, never ending in "..." (CONTROLS_WORDS.md).
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.visible = false
	titles.add_child(subtitle_label)
	WholeWords.keep(subtitle_label)
	# Under the title the extra buttons and the subtitle share the window's width. At a large text size the buttons take
	# a line of their own: beside them a long subtitle stood in a narrow column so tall that the page had no room left.
	if extra_below:
		header_extra = WordRow.new()
		header_extra.set(&"separation", 10)
	else:
		header_extra = HBoxContainer.new()
		header_extra.add_theme_constant_override(&"separation", 10)
	header_extra.name = "HeaderExtra"
	header_extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if extra_below:
		var under := WordRow.new()
		under.name = "SubtitleRow"
		titles.remove_child(subtitle_label)
		titles.add_child(under)
		subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		under.add_child(subtitle_label)
		under.add_child(header_extra)
	else:
		header_row.add_child(header_extra)
	close_button = Button.new()
	close_button.name = "Close"
	close_button.text = close_text
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.pressed.connect(func() -> void: close_requested.emit())
	close_button.visible = show_close
	header_row.add_child(close_button)

	_tab_box = VBoxContainer.new()
	_tab_box.name = "Tabs"
	_tab_box.add_theme_constant_override(&"separation", -4)
	_tab_box.visible = false
	col.add_child(_tab_box)
	_tab_gap = Control.new()
	_tab_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tab_gap.visible = false
	_tab_box.add_child(_tab_gap)
	_tab_rod = Panel.new()
	_tab_rod.name = "TabRod"
	_tab_rod.custom_minimum_size = Vector2(0, 14)
	_tab_rod.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tab_box.add_child(_tab_rod)
	tab_row = HBoxContainer.new()
	tab_row.name = "TabRow"
	tab_row.add_theme_constant_override(&"separation", 6)
	var tab_margin := MarginContainer.new()
	_tab_margin = tab_margin
	tab_margin.add_theme_constant_override(&"margin_left", 18)
	tab_margin.add_theme_constant_override(&"margin_right", 18)
	# Larger text: a tab is never narrower than its longest word; when the row is then wider than the window it
	# scrolls sideways (focus follows the pad) instead of breaking a name in two (CONTROLS_WORDS.md).
	var tab_scroll := ScrollContainer.new()
	tab_scroll.name = "TabScroll"
	tab_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tab_scroll.follow_focus = true
	tab_margin.add_child(tab_scroll)
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip = HBoxContainer.new()
	_strip.name = "TabStrip"
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strip.add_theme_constant_override(&"separation", 10)
	_strip.add_child(tab_row)
	tab_scroll.add_child(_strip)
	tab_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_line = HBoxContainer.new()
	_tab_line.name = "TabLine"
	_tab_line.add_theme_constant_override(&"separation", 10)
	_tab_line.add_child(tab_margin)
	_tab_box.add_child(_tab_line)

	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override(&"separation", 10)
	col.add_child(_content)

	footer_row = WordRow.new()               # larger text or a small canvas: its buttons go on on a second line
	footer_row.name = "Footer"
	footer_row.set(&"separation", 12)
	footer_row.visible = false
	col.add_child(footer_row)

	_apply_theme()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_layout):
		vp.size_changed.disconnect(_layout)


func _enter_tree() -> void:
	if _built:
		var vp := get_viewport()
		if vp != null and not vp.size_changed.is_connected(_layout):
			vp.size_changed.connect(_layout)
		_layout.call_deferred()


func _apply_theme() -> void:
	if panel == null:
		return
	theme = theme_override if theme_override != null else Art.theme(realm_material, text_scale)
	if frame_art != "":
		panel.add_theme_stylebox_override(&"panel", Art.slice(frame_art))
	else:
		panel.remove_theme_stylebox_override(&"panel")
	if _tab_rod != null:
		var rod := "menu_gilt/rod" if realm_material == "menu_gilt" else ""
		if rod != "":
			_tab_rod.add_theme_stylebox_override(&"panel", Art.slice(rod))
			_tab_rod.visible = true
		else:
			_tab_rod.visible = false
	if scrim != null:
		scrim.color.a = scrim_alpha
		scrim.visible = scrim_alpha > 0.0
	if close_button != null:
		close_button.visible = show_close
		close_button.text = close_text


## The content slot (a VBoxContainer that fills the window under the header and tabs).
func content() -> VBoxContainer:
	_build()
	return _content


func set_title(title: String, subtitle: String = "") -> void:
	_build()
	title_label.text = title
	title_label.tooltip_text = title
	var wrap := title_lines > 1
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	title_label.max_lines_visible = title_lines if wrap else -1
	title_label.clip_text = not wrap
	subtitle_label.text = subtitle
	subtitle_label.visible = reserve_subtitle or subtitle.strip_edges() != ""


## tabs: [{id: String, text: String, tooltip?: String}]
func set_tabs(tabs: Array, active_id: String = "") -> void:
	_build()
	_tabs = tabs.duplicate(true)
	for ch in tab_row.get_children():
		tab_row.remove_child(ch)
		ch.queue_free()
	_tab_box.visible = not _tabs.is_empty()
	for t: Dictionary in _tabs:
		var b := Button.new()
		b.name = "Tab_%s" % String(t.get("id", ""))
		b.text = String(t.get("text", t.get("id", "")))
		b.tooltip_text = String(t.get("tooltip", ""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Larger text: a tab's words wrap onto a second line rather than being cut (CONTROLS_WORDS.md).
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_ALL
		b.set_meta(&"tab_id", String(t.get("id", "")))
		var id := String(t.get("id", ""))
		b.pressed.connect(func() -> void: select_tab(id, true))
		tab_row.add_child(b)
		b.theme_changed.connect(_keep_tab_words.bind(b))
		_keep_tab_words.call_deferred(b)
	select_tab(active_id if active_id != "" else (String(_tabs[0].get("id", "")) if not _tabs.is_empty() else ""), false)


## A tab never narrower than its longest word.
func _keep_tab_words(b: Button) -> void:
	if b == null or not is_instance_valid(b) or not b.is_inside_tree():
		return
	var f := b.get_theme_font(&"font")
	var fs := b.get_theme_font_size(&"font_size")
	if f == null or b.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return
	var w := 0.0
	for word: String in b.text.split(" ", false):
		w = maxf(w, f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var sb := b.get_theme_stylebox(&"normal")
	w = ceilf(w + (sb.get_minimum_size().x if sb != null else 0.0) + 2.0)
	if not is_equal_approx(b.custom_minimum_size.x, w):
		b.custom_minimum_size.x = w


func active_tab() -> String:
	return _active_tab


func tab_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Dictionary in _tabs:
		out.append(String(t.get("id", "")))
	return out


func select_tab(id: String, emit: bool = true) -> void:
	_active_tab = id
	for ch in tab_row.get_children():
		var b := ch as Button
		if b != null:
			b.theme_type_variation = &"TabButtonActive" if String(b.get_meta(&"tab_id", "")) == id else &"TabButton"
	if emit:
		tab_selected.emit(id)


## Step to the next (+1) or previous (-1) tab, wrapping.
func cycle_tab(dir: int) -> void:
	var ids := tab_ids()
	if ids.is_empty():
		return
	var i := ids.find(_active_tab)
	i = posmod((i if i >= 0 else 0) + dir, ids.size())
	select_tab(ids[i], true)


## Another largest size, without dressing the window anew.
func resize_to(p_max: Vector2) -> void:
	if p_max != max_size:
		max_size = p_max
		_layout()


## All of the window for its page: the title and the tabs step aside. The page then shows its own way out (map_screen.gd).
func give_page_all(on: bool) -> void:
	_build()
	if _given == on:
		return
	_given = on
	header_row.visible = not on and not folded
	_tab_box.visible = not on and not _tabs.is_empty()


func _fold(on: bool) -> void:
	if folded != on:
		folded = on
		if on:
			_links_home = header_extra.get_parent() as Container
			header_extra.reparent(_strip, false)
			close_button.reparent(_tab_line, false)
		else:
			header_extra.reparent(_links_home, false)
			close_button.reparent(header_row, false)
			header_extra.custom_minimum_size.x = 0.0
		header_row.visible = not on and not _given
		for c: Node in tab_row.get_children():
			if c is Button:                                  # the strip scrolls: a name of two words need not stand on two lines
				(c as Button).autowrap_mode = TextServer.AUTOWRAP_OFF if on else TextServer.AUTOWRAP_WORD_SMART
				(c as Button).custom_minimum_size.x = 0.0
				_keep_tab_words(c as Button)
	if on and header_extra.has_method(&"row_words_px"):       # in a strip that scrolls sideways the links stand on one line
		header_extra.custom_minimum_size.x = 0.0
		header_extra.custom_minimum_size.x = float(header_extra.call(&"row_words_px"))


func set_scrim_alpha(a: float) -> void:
	scrim_alpha = a
	_apply_theme()


func window_rect() -> Rect2:
	return Rect2(panel.position, panel.size) if panel != null else Rect2()


func _queue_layout() -> void:
	if _layout_queued or not is_inside_tree() or not LayoutGuard.may(self, &"layout"):
		return
	_layout_queued = true
	(func() -> void:
		_layout_queued = false
		_layout()).call_deferred()


func _layout() -> void:
	if panel == null or not is_inside_tree():
		return
	var canvas := Metrics.canvas_size(get_viewport())
	if fold_low:
		_fold(canvas.y < FOLD_UNDER and text_scale > FOLD_TEXT and not planted_no_fold)
	var safe := Metrics.safe_rect(canvas)
	var area := safe
	if dock == DOCK_RIGHT_OF:
		area = Rect2(safe.position.x + dock_reserve, safe.position.y, safe.size.x - dock_reserve, safe.size.y)
	var sz := Vector2(minf(max_size.x, area.size.x), minf(max_size.y, area.size.y))
	# A page's wrapped texts ask for a great height until they have their width, and a Control set smaller than it asks
	# keeps the larger size: laid out again when the wish changes, or the window stays taller than the screen.
	if not panel.minimum_size_changed.is_connected(_queue_layout):
		panel.minimum_size_changed.connect(_queue_layout)
	if fit_height:
		sz.y = minf(sz.y, ceilf(panel.get_combined_minimum_size().y))
	var more := ((sz - tabs_as.min(area.size)) * 0.5).max(Vector2.ZERO).round() if tabs_as != Vector2.ZERO else Vector2.ZERO
	_tab_gap.visible = more.y > 0.0
	_tab_gap.custom_minimum_size.y = more.y + 4.0          # (the box draws its parts 4 together)
	for side: StringName in [&"margin_left", &"margin_right"]:
		_tab_margin.add_theme_constant_override(side, 18 + int(more.x))
	var pos := area.position + (area.size - sz) * 0.5
	# On a screen wider than 16:9 a docked window stands at the edge of the middle frame, beside the HUD, not at the far
	# side of the glass where a player has to turn the head to read it.
	var mid := Metrics.hud_frame(canvas)
	if dock == DOCK_LEFT:
		pos.x = mid.position.x
	elif dock == DOCK_RIGHT:
		pos.x = mid.end.x - sz.x
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = pos.round()
	panel.size = sz.round()
	_laid = Rect2(pos.round(), sz.round())
	if not panel.minimum_size_changed.is_connected(_queue_shrink):
		panel.minimum_size_changed.connect(_queue_shrink)


## Where and how large _layout meant the window to be.
var _laid := Rect2()
var _shrink_queued := false


## A wrapping line first asks for the height of one word a line, before it knows its width, and a panel that grew for
## it does not shrink by itself: the valley map stood 1600 px past the screen. Once the need is less, it goes back.
func _queue_shrink() -> void:
	if _shrink_queued or not is_inside_tree() or not LayoutGuard.may(self, &"shrink"):
		return
	_shrink_queued = true
	(func() -> void:
		_shrink_queued = false
		if is_inside_tree() and panel.position.is_equal_approx(_laid.position) and (panel.size.x > _laid.size.x + 0.5 or panel.size.y > _laid.size.y + 0.5):
			panel.size = _laid.size).call_deferred()
