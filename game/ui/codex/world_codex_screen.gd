class_name WorldCodexScreen
extends Control
## The World Codex as a bound book (docs/UI_STYLE.md 6): a plum cover with iron corners, paper tabs for the chapters,
## the contents on the left page and one entry on the right, with a woodcut, an illuminated initial and what the
## reader has written down. The paper and ink follow the skin (hearthfolk, imperial, dark, any UiSkin).
## One reader per screen: everything is bound to `viewer_slot`; nothing here holds world state.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Words := preload("res://ui/codex/codex_words.gd")
const Plates := preload("res://ui/codex/codex_plates.gd")
const WholeWords := preload("res://ui/kit/whole_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
const GRAIN := "res://ui/textures/detail/vellum.png"
const SUPPORTED_QUICK_SKINS: Array[String] = ["hearthfolk", "imperial", "dark"]
const MAX_INDEX_ROWS := 260

signal entry_selected(entry_id: String)
signal chapter_changed(chapter_id: String)
signal skin_changed(skin_id: String)

var model: WorldCodexModel = null
var viewer_slot: int = 0
var active_skin_id: String = "hearthfolk"
var active_text_scale: float = 0.86
var active_viewport_h: int = 900
var active_chapter: String = WorldCodexModel.CHAPTER_ARCHITECTURE
var selected_entry_id: String = ""
var search_query: String = ""
var filter_mode: String = "all"       # "all" | "discovered" | "bookmarked" | "dark"
var rollout_filter: String = ""       # e.g. "M12" in architecture
var sub_filter: String = ""           # climate band / wildlife kind / arcana kind / landmark kind
var compact_inset_mode: bool = false  # compact folio mode for side-by-side inset views

var _active_theme: Theme = null
var _active_spec: Dictionary = {}
var _ui_built: bool = false
var _visible_entries: Array[Dictionary] = []
var _contrast_samples: Array[Dictionary] = []

# Core UI node references (all strictly parented under `self`)
var _outer_panel: PanelContainer = null
var _root_vbox: VBoxContainer = null
var _left_page: PanelContainer = null
var _chapter_initial: Control = null
var _title_lbl: Label = null
var _chapter_sub_lbl: Label = null
var _tab_row: Container = null
var _tab_buttons: Dictionary = {}     # chapter_id -> Button
var _toolbar_row: HBoxContainer = null
var _search_edit: LineEdit = null
var _filter_pills_box: HFlowContainer = null
var _sub_pills_box: HFlowContainer = null
var _index_count_lbl: Label = null
var _index_scroll: ScrollContainer = null
var _index_vbox: VBoxContainer = null
var _index_row_buttons: Dictionary = {} # entry_id -> Button
var _detail_panel: PanelContainer = null
var _detail_vbox: VBoxContainer = null
var _detail_scroll: ScrollContainer = null
var _emblem_frame: PanelContainer = null
var _emblem_tex: TextureRect = null
var _entry_initial: Control = null
var _detail_title_lbl: Label = null
var _detail_sub_lbl: Label = null
var _blazon_lbl: Label = null
var _facts_box: VBoxContainer = null
var _notes_lbl: Label = null
var _act_row: Container = null
var _state_lbl: Label = null
var _discover_btn: Button = null
var _bookmark_btn: Button = null


func _init(p_model: WorldCodexModel = null, p_slot: int = 0, p_skin: String = "hearthfolk", p_compact: bool = false) -> void:
	compact_inset_mode = p_compact
	active_skin_id = p_skin.strip_edges().to_lower()
	if active_skin_id == "":
		active_skin_id = "hearthfolk"
	viewer_slot = p_slot if WorldCodexModel.is_valid_slot(p_slot) else 0
	model = p_model
	clip_contents = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_ensure_ui()
	resized.connect(_fit_emblem)
	apply_skin(active_skin_id, active_text_scale, active_viewport_h)
	if model != null:
		refresh_all()


func teardown() -> void:
	_visible_entries.clear()
	_index_row_buttons.clear()
	_tab_buttons.clear()
	_contrast_samples.clear()
	_clear_children_immediate(self)
	_outer_panel = null
	_ui_built = false


# ==============================================================================
# Public Binding, Skin & Filter Control API
# ==============================================================================

func bind_model(p_model: WorldCodexModel, p_slot: int = 0) -> void:
	model = p_model
	if WorldCodexModel.is_valid_slot(p_slot):
		viewer_slot = p_slot
	_ensure_ui()
	apply_skin(active_skin_id, active_text_scale, active_viewport_h)
	refresh_all()


func set_viewer_slot(p_slot: int) -> void:
	if not WorldCodexModel.is_valid_slot(p_slot):
		return
	viewer_slot = p_slot
	if _ui_built and model != null:
		refresh_all()


## The woodcut plate gives way on a short canvas (UI scale 2.0, larger text), so the page's foot stays on the page
## (CONTROLS_WORDS.md): on a codex shorter than SHORT_CANVAS_H, never over 30% of its height.
const SHORT_CANVAS_H := 700.0
const VERY_SHORT_CANVAS_H := 520.0   # the page itself, not the screen: under this the plate gives a unit for each unit lost


func _fit_emblem() -> void:
	if _emblem_tex == null or compact_inset_mode or size.y < 1.0:
		return
	var h := 268.0 if size.y >= SHORT_CANVAS_H else clampf(size.y * 0.3 - maxf(0.0, VERY_SHORT_CANVAS_H - size.y), 84.0, 268.0)
	if not is_equal_approx(_emblem_tex.custom_minimum_size.y, h):
		_emblem_tex.custom_minimum_size = Vector2(0, h)


func apply_skin(p_skin_id: String, p_text_scale: float = 0.86, p_viewport_h: int = 900) -> Dictionary:
	var sid := p_skin_id.strip_edges().to_lower()
	if sid == "":
		sid = "hearthfolk"
	active_skin_id = sid
	active_text_scale = clampf(p_text_scale, 0.75, 1.50)
	active_viewport_h = clampi(p_viewport_h, 720, 2160)
	_ensure_ui()

	_active_spec = UiSkin.get_skin_spec(active_skin_id)
	_active_theme = UiSkin.build_theme(active_skin_id, active_text_scale, active_viewport_h)
	theme = _active_theme
	_apply_compact_control_styles()
	if model != null:
		refresh_all()
	skin_changed.emit(active_skin_id)
	return {
		"ok": _active_theme != null,
		"skin_id": active_skin_id,
		"body_contrast": float(_active_theme.get_meta("body_contrast", 0.0)),
		"content_margin": int(_active_theme.get_meta("content_margin", 0)),
		"source": String(_active_theme.get_meta("source", "")),
	}


func get_active_skin_id() -> String:
	return active_skin_id


func get_active_theme() -> Theme:
	return _active_theme


func select_chapter(chapter_id: String) -> void:
	var cid := chapter_id.strip_edges().to_lower()
	var valid_order: Array[String] = model.get_chapter_order() if model != null else WorldCodexModel.CHAPTER_ORDER_ALL
	if not (cid in valid_order):
		return
	active_chapter = cid
	rollout_filter = ""
	sub_filter = ""
	selected_entry_id = ""
	if _ui_built and model != null:
		refresh_all()
	chapter_changed.emit(active_chapter)


func select_entry(raw_entry_id: String) -> bool:
	if model == null:
		return false
	var eid := model.resolve_entry_id(raw_entry_id)
	if eid == "":
		return false
	var entry := model.get_entry(eid)
	if entry.is_empty():
		return false
	var chap := String(entry["chapter"])
	if chap != active_chapter:
		active_chapter = chap
		rollout_filter = ""
		sub_filter = ""
	selected_entry_id = eid
	if _ui_built:
		refresh_all()
	entry_selected.emit(eid)
	return true


func set_search_query(q: String) -> void:
	search_query = q
	if _search_edit != null and _search_edit.text != q:
		_search_edit.text = q
	if _ui_built and model != null:
		_refresh_entries_and_detail()


func set_filter_mode(mode: String) -> void:
	var m := mode.strip_edges().to_lower()
	if m in ["all", "discovered", "bookmarked", "dark"]:
		filter_mode = m
		if _ui_built and model != null:
			_refresh_filter_pills()
			_refresh_entries_and_detail()


func set_rollout_filter(rollout: String) -> void:
	rollout_filter = rollout.strip_edges().to_upper()
	if _ui_built and model != null:
		_refresh_sub_pills()
		_refresh_entries_and_detail()


func set_sub_filter(sub: String) -> void:
	sub_filter = sub.strip_edges().to_lower()
	if _ui_built and model != null:
		_refresh_sub_pills()
		_refresh_entries_and_detail()


func get_visible_entry_ids() -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in _visible_entries:
		out.append(String(e["id"]))
	return out


func get_selected_entry_id() -> String:
	return selected_entry_id


# ==============================================================================
# The book: a plum cover with iron corners, two vellum pages, chapter tabs along the top edge (docs/UI_STYLE.md 6)
# ==============================================================================

## Type sizes in design units (UiMetrics), times the player's text scale.
func _px(du: float, floor_du: int = 15) -> int:
	return maxi(floor_du, int(round((du if not compact_inset_mode else du * 0.84) * active_text_scale)))


func _label(du: float, font: String, role: String, wrap := false) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", UiSkin.load_font(font))
	l.set_meta(&"du", du)
	l.set_meta(&"role", role)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		WholeWords.keep(l)
	return l


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	var small := compact_inset_mode

	_outer_panel = PanelContainer.new()
	_outer_panel.name = "CodexOuterFolio"
	_outer_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_outer_panel)

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "CodexRootVBox"
	_root_vbox.add_theme_constant_override("separation", 0)
	_outer_panel.add_child(_root_vbox)

	_tab_row = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container     # the chapters stand on two lines before a name is cut
	_tab_row.name = "ChapterTabsRow"
	_tab_row.set(&"separation", 3)
	_tab_row.visible = not small
	_root_vbox.add_child(_tab_row)
	_sync_chapter_tabs()

	var spread := HBoxContainer.new()
	spread.name = "FolioSpread"
	spread.add_theme_constant_override("separation", 0)
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(spread)

	_left_page = _make_page("IndexColumnPanel", false, 0.42)
	spread.add_child(_left_page)
	_detail_panel = _make_page("DetailFolioPanel", true, 0.58)
	spread.add_child(_detail_panel)
	_build_left_page()
	_build_right_page()


func _make_page(node_name: String, on_the_right: bool, share: float) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = node_name
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = share
	pc.draw.connect(_draw_page_shade.bind(pc, on_the_right))
	return pc


## The page rounds into the binding: a shade at the gutter that thins out over the page.
func _draw_page_shade(pc: PanelContainer, on_the_right: bool) -> void:
	var w := minf(54.0, pc.size.x * 0.12)
	var steps := 18
	for i in steps:
		var a := 0.34 * pow(1.0 - float(i) / float(steps), 2.2)
		var x := float(i) * w / float(steps)
		if not on_the_right:
			x = pc.size.x - x - w / float(steps)
		pc.draw_rect(Rect2(x, 0, w / float(steps) + 0.6, pc.size.y), Color(0.10, 0.05, 0.02, a))


## The initial a scribe would paint: gold leaf on lapis and vermilion.
func _make_initial(side: float) -> Control:
	var t := TextureRect.new()
	t.texture = Art.tex("manuscript/initial")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.name = "Glyph"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", UiSkin.load_font(Art.FONT_TITLE))
	l.add_theme_font_size_override(&"font_size", int(side * 0.74))
	l.add_theme_color_override(&"font_color", Color("#ffe9a6"))
	l.add_theme_color_override(&"font_outline_color", Color("#4a2408"))
	l.add_theme_constant_override(&"outline_size", 7)
	t.add_child(l)
	return t


func _build_left_page() -> void:
	var small := compact_inset_mode
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	# Larger text on a low screen: the head, the search and the filter words took the whole page and the list under
	# them had no height at all. The list keeps some lines, and the page scrolls when it must.
	var page_scroll := (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	page_scroll.name = "IndexPageScroll"
	_left_page.add_child(page_scroll)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.add_child(v)

	var head := HBoxContainer.new()
	head.name = "ChapterHead"
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	_chapter_initial = _make_initial(40.0 if small else 66.0)
	head.add_child(_chapter_initial)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	_title_lbl = _label(31, Art.FONT_TITLE, "ink", true)
	hv.add_child(_title_lbl)
	_chapter_sub_lbl = _label(18, Art.FONT_BODY_ITALIC, "muted", true)
	hv.add_child(_chapter_sub_lbl)

	_toolbar_row = HBoxContainer.new()
	_toolbar_row.name = "ToolbarRow"
	_toolbar_row.add_theme_constant_override("separation", 8)
	_toolbar_row.visible = not small
	v.add_child(_toolbar_row)
	_search_edit = LineEdit.new()
	_search_edit.name = "CodexSearchBar"
	_search_edit.placeholder_text = ScreenWords.w("codex.look_for_a_page")
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.text_changed.connect(func(new_text: String) -> void:
		search_query = new_text
		if model != null:
			_refresh_entries_and_detail())
	_toolbar_row.add_child(_search_edit)

	_filter_pills_box = HFlowContainer.new()
	_filter_pills_box.name = "FilterWords"
	_sub_pills_box = HFlowContainer.new()
	_sub_pills_box.name = "SubFilterPillsRow"
	for box: HFlowContainer in [_filter_pills_box, _sub_pills_box]:
		box.add_theme_constant_override("h_separation", 12)
		box.add_theme_constant_override("v_separation", 0)
		box.visible = not small
		v.add_child(box)
	v.add_child(_hairline())

	_index_scroll = ScrollContainer.new()
	_index_scroll.name = "EntryIndexScroll"
	_index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_index_scroll.follow_focus = true
	_index_scroll.custom_minimum_size.y = 0.0 if small else 170.0
	v.add_child(_index_scroll)
	_index_vbox = VBoxContainer.new()
	_index_vbox.name = "EntryIndexList"
	_index_vbox.add_theme_constant_override("separation", 0)
	_index_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_index_scroll.add_child(_index_vbox)

	_index_count_lbl = _label(16, Art.FONT_BODY_ITALIC, "muted")
	_index_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_index_count_lbl)


func _build_right_page() -> void:
	var small := compact_inset_mode
	var v := VBoxContainer.new()
	v.name = "DetailFolioVBox"
	v.add_theme_constant_override("separation", 8)
	var page_scroll := (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	page_scroll.name = "DetailPageScroll"
	_detail_panel.add_child(page_scroll)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.add_child(v)
	_detail_vbox = v

	_emblem_frame = PanelContainer.new()
	_emblem_frame.name = "WoodcutPlate"
	v.add_child(_emblem_frame)
	_emblem_tex = TextureRect.new()
	_emblem_tex.name = "EmblemTextureRect"
	_emblem_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_emblem_tex.custom_minimum_size = Vector2(0, 118.0 if small else 268.0)
	_emblem_frame.add_child(_emblem_tex)

	var head := HBoxContainer.new()
	head.name = "EntryHead"
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	_entry_initial = _make_initial(38.0 if small else 58.0)
	head.add_child(_entry_initial)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	_detail_title_lbl = _label(30, Art.FONT_TITLE, "ink", true)
	hv.add_child(_detail_title_lbl)
	_detail_sub_lbl = _label(18, Art.FONT_BODY_ITALIC, "accent", true)
	hv.add_child(_detail_sub_lbl)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "EntryScroll"
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.custom_minimum_size.y = 0.0 if small else 130.0     # like the list on the left page
	v.add_child(_detail_scroll)
	var body := VBoxContainer.new()
	body.name = "EntryBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 9)
	_detail_scroll.add_child(body)
	_blazon_lbl = _label(20, Art.FONT_BODY, "ink", true)
	_blazon_lbl.name = "EntryLine"
	body.add_child(_blazon_lbl)
	_facts_box = VBoxContainer.new()
	_facts_box.name = "FactsList"
	_facts_box.add_theme_constant_override("separation", 3)
	body.add_child(_facts_box)
	_notes_lbl = _label(18, Art.FONT_BODY_ITALIC, "ink", true)
	_notes_lbl.name = "FieldNotesBody"
	body.add_child(_notes_lbl)

	_act_row = (load("res://ui/kit/word_row.gd") as GDScript).new() as Container
	_act_row.name = "PageFoot"
	_act_row.set(&"separation", 10)
	_act_row.visible = not small
	v.add_child(_act_row)
	_state_lbl = _label(17, Art.FONT_BODY_ITALIC, "muted")
	_state_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_act_row.add_child(_state_lbl)
	_discover_btn = Button.new()
	_discover_btn.name = "WriteDownBtn"
	_discover_btn.text = ScreenWords.w("codex.write_it_down")
	_discover_btn.pressed.connect(func() -> void:
		if model != null and selected_entry_id != "":
			model.discover_entry(viewer_slot, selected_entry_id, "codex_study")
			refresh_all())
	_act_row.add_child(_discover_btn)
	_bookmark_btn = Button.new()
	_bookmark_btn.name = "MarkPageBtn"
	_bookmark_btn.text = ScreenWords.w("codex.mark_this_page")
	_bookmark_btn.pressed.connect(func() -> void:
		if model != null and selected_entry_id != "":
			model.toggle_bookmark(viewer_slot, selected_entry_id)
			refresh_all())
	_act_row.add_child(_bookmark_btn)


func _hairline() -> Control:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_meta(&"hairline", true)
	r.color = Color(_accent(), 0.45)
	return r


# ==============================================================================
# Paper, ink and cover for the reader's skin
# ==============================================================================

func _ground() -> Color:
	return _active_spec.get("ground_color", Color.html("#f0e7d4"))


func _ink() -> Color:
	return _best_contrast_for_ground(_active_spec.get("ink_color", Color.html("#221912")), _ground())


func _muted() -> Color:
	return _ensure_readable_muted(_ink(), _ground())


## Rubric red on a light page; on a dark one the skin's metal.
func _accent() -> Color:
	var g := _ground()
	var tries: Array[Color] = [Color("#8c2414"), _active_spec.get("accent_color", Color("#7a2a22")), _active_spec.get("metal_color", Color("#c9a35a"))]
	for c: Color in tries:
		if UiSkin.contrast_ratio(c, g) >= UiSkin.MIN_WCAG_BODY_CONTRAST:
			return c
	return _ink()


## A leaf of the book: the kit's vellum leaf with the skin's own ground under its grain.
func _page_box(ground: Color, pad: Vector4) -> StyleBox:
	var sb := Art.slice("manuscript/leaf", {content = pad})
	sb.set(&"ground_color", ground)
	sb.set(&"ground", load(GRAIN))
	sb.set(&"ground_modulate", Color(1, 1, 1, 0.5))
	if UiSkin.relative_luminance(ground) < 0.25:
		sb.set(&"modulate", Color(0.42, 0.38, 0.34))
	return sb


func _apply_compact_control_styles() -> void:
	if not _ui_built:
		return
	var small := compact_inset_mode
	var g := _ground()
	_outer_panel.add_theme_stylebox_override("panel", Art.slice("manuscript/cover", {content = Vector4(10, 10, 10, 10) if small else Vector4(18, 14, 18, 18)}))
	_left_page.add_theme_stylebox_override("panel", _page_box(g, Vector4(12, 10, 20, 8) if small else Vector4(28, 18, 38, 12)))
	_detail_panel.add_theme_stylebox_override("panel", _page_box(g, Vector4(22, 10, 12, 8) if small else Vector4(42, 18, 30, 12)))
	# The plate is a print tipped into the book: pale paper under the ink in every skin.
	_emblem_frame.add_theme_stylebox_override("panel", _page_box(Color("#ebdfbe"), Vector4(6, 6, 6, 6)))
	if not _emblem_frame.draw.is_connected(_draw_plate_rule):
		_emblem_frame.draw.connect(_draw_plate_rule)
	_ink_labels(self)
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0)
	line.border_color = Color(_accent(), 0.7)
	line.border_width_bottom = 1
	line.content_margin_left = 2
	line.content_margin_bottom = 3
	_search_edit.add_theme_stylebox_override("normal", line)
	var lit := line.duplicate() as StyleBoxFlat
	lit.border_color = _accent()
	lit.border_width_bottom = 2
	_search_edit.add_theme_stylebox_override("focus", lit)
	_search_edit.add_theme_font_override("font", UiSkin.load_font(Art.FONT_BODY_ITALIC))
	_search_edit.add_theme_font_size_override("font_size", _px(18))
	_search_edit.add_theme_color_override("font_color", _ink())
	_search_edit.add_theme_color_override("font_placeholder_color", _muted())
	_search_edit.add_theme_color_override("caret_color", _accent())


func _draw_plate_rule() -> void:
	var r := Rect2(Vector2.ZERO, _emblem_frame.size)
	_emblem_frame.draw_rect(r.grow(-1.0), Color("#3a2614"), false, 1.6)
	_emblem_frame.draw_rect(r.grow(-4.5), Color("#3a2614", 0.55), false, 1.0)


func _ink_labels(n: Node) -> void:
	for ch: Node in n.get_children():
		if ch is Label and ch.has_meta(&"du"):
			_ink_label(ch as Label)
		elif ch.has_meta(&"hairline"):
			(ch as ColorRect).color = Color(_accent(), 0.45)
		_ink_labels(ch)


func _ink_label(l: Label) -> void:
	var c: Color = {"ink": _ink(), "muted": _muted(), "accent": _accent()}[String(l.get_meta(&"role"))]
	l.add_theme_font_size_override(&"font_size", _px(float(l.get_meta(&"du"))))
	l.add_theme_color_override(&"font_color", c)
	_record_contrast("page:" + String(l.get_meta(&"role")), c, _ground())


## A word to press, as words are in a book: no box, a rule under it when it is the one in force.
func _style_word(b: Button, on: bool, du := 17.0) -> void:
	b.add_theme_font_override("font", UiSkin.load_font(Art.FONT_BODY_SEMI if on else Art.FONT_BODY))
	b.add_theme_font_size_override("font_size", _px(du))
	var c := _accent() if on else _muted()
	for k: String in ["font_color", "font_disabled_color"]:
		b.add_theme_color_override(k, c)
	for k: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, _accent())
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = Color(_accent(), 0.9 if on or st == "focus" else 0.45)
		sb.border_width_bottom = 1 if on or st in ["hover", "focus", "pressed"] else 0
		sb.content_margin_left = 1
		sb.content_margin_right = 1
		sb.content_margin_top = 1
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, sb)
	_record_contrast("word", c, _ground())


func _style_button(b: Button, primary: bool) -> void:
	var dark := UiSkin.relative_luminance(_ground()) < 0.25
	var art := "forge_iron/button" if dark else "manuscript/button"  # theme-lint: ok (UI realm material id, ui_art.gd)
	var pre := art + "_primary" if primary else art
	b.add_theme_font_override("font", UiSkin.load_font(Art.FONT_LABEL))
	b.add_theme_font_size_override("font_size", _px(15))
	for k: String in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(k, Color("#fff8e6") if primary or dark else Color("#2a1c10"))
	b.add_theme_color_override("font_pressed_color", Color("#fff8e6") if dark else Color("#2a1c10"))
	b.add_theme_stylebox_override("normal", Art.slice(pre))
	for st: String in ["hover", "focus"]:
		b.add_theme_stylebox_override(st, Art.slice(pre + "_hover"))
	b.add_theme_stylebox_override("pressed", Art.slice(art + "_pressed"))


# ==============================================================================
# Live Data Refresh
# ==============================================================================

func refresh_all() -> void:
	if not _ui_built or model == null:
		return
	_contrast_samples.clear()
	_apply_compact_control_styles()
	_refresh_header_and_tabs()
	_refresh_filter_pills()
	_refresh_sub_pills()
	_refresh_entries_and_detail()


func _refresh_header_and_tabs() -> void:
	_sync_chapter_tabs()
	var active_order: Array[String] = model.get_chapter_order()
	if not (active_chapter in active_order) and not active_order.is_empty():
		active_chapter = active_order[0]
	var cw := Words.chapter(active_chapter)
	_title_lbl.text = String(cw["title"])
	_chapter_sub_lbl.text = String(cw["under"])
	(_chapter_initial.get_node(^"Glyph") as Label).text = String(cw["title"]).trim_prefix("The ").left(1)
	for cid: String in active_order:
		if not _tab_buttons.has(cid):
			continue
		var tb: Button = _tab_buttons[cid]
		tb.text = String(Words.chapter(cid)["tab"])
		tb.tooltip_text = String(Words.chapter(cid)["title"])
		var on := cid == active_chapter
		for st: String in ["normal", "disabled", "hover", "focus", "pressed"]:
			var art := "manuscript/tab_active" if on or st in ["hover", "focus", "pressed"] else "manuscript/tab"
			tb.add_theme_stylebox_override(st, Art.slice(art, {content = Vector4(6, 8, 6, 5)}))
		tb.add_theme_font_override("font", UiSkin.load_font(Art.FONT_TITLE))
		tb.add_theme_font_size_override("font_size", _px(19.0 if active_order.size() < 8 else 17.0))
		for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			tb.add_theme_color_override(k, Color("#8c2414") if on else Color("#2a1c10"))


## "13 of 914 pages written down", for the window that holds this page.
func pages_line() -> String:
	if model == null:
		return ""
	var p := _page_counts()
	return ScreenWords.w("codex.of_pages_written_down", {"known": int(p["known"]), "total": int(p["total"])})


## How many pages are written down, and how many there are, without those about the program itself (Words.hidden).
func _page_counts() -> Dictionary:
	var by := {}
	var known := 0
	var total := 0
	for cid: String in model.get_chapter_order():
		var n := 0
		var k := 0
		for e: Dictionary in model.filter_chapter(cid, "", false, viewer_slot):
			if Words.hidden(e):
				continue
			n += 1
			k += 1 if bool(e.get("discovered", false)) else 0
		by[cid] = [k, n]
		known += k
		total += n
	return {"by": by, "known": known, "total": total}


func _sync_chapter_tabs() -> void:
	if _tab_row == null:
		return
	var desired: Array[String] = model.get_chapter_order() if model != null else WorldCodexModel.CHAPTER_ORDER
	var matches := _tab_buttons.size() == desired.size()
	if matches:
		for cid: String in desired:
			if not _tab_buttons.has(cid):
				matches = false
				break
	if matches:
		return
	_tab_buttons.clear()
	_clear_children_immediate(_tab_row)
	for cid: String in desired:
		var tb := Button.new()
		tb.name = "Tab_%s" % cid
		tb.text = String(Words.chapter(cid)["tab"])
		tb.clip_text = true
		tb.size_flags_vertical = Control.SIZE_SHRINK_END
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cid_cap := cid
		tb.pressed.connect(func() -> void: select_chapter(cid_cap), CONNECT_DEFERRED)   # these build their own row again: after the press, not in it
		_tab_row.add_child(tb)
		_tab_buttons[cid] = tb


func _refresh_filter_pills() -> void:
	var at := _focused_word(_filter_pills_box)
	_clear_children_immediate(_filter_pills_box)
	for pair: Array in [["all", ScreenWords.w("codex.every_page")], ["discovered", ScreenWords.w("codex.written_down")], ["bookmarked", ScreenWords.w("codex.marked")], ["dark", ScreenWords.w("codex.dark_places")]]:
		var mode_id := String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		_style_word(b, filter_mode == mode_id)
		# Deferred: the row is written again, and a button cannot be freed inside its own `pressed`.
		b.pressed.connect(func() -> void: set_filter_mode(mode_id), CONNECT_DEFERRED)
		_filter_pills_box.add_child(b)
	_join_words(_filter_pills_box, at)


func _refresh_sub_pills() -> void:
	var at := _focused_word(_sub_pills_box)
	_clear_children_immediate(_sub_pills_box)
	if compact_inset_mode:
		return
	var row: Array = Words.pills(active_chapter)
	_sub_pills_box.visible = not row.is_empty()
	if row.is_empty():
		return
	for pair: Array in row[1]:
		var key := String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		_style_word(b, sub_filter == key and (key != "" or rollout_filter == ""), 16.0)
		b.pressed.connect(func() -> void:
			rollout_filter = ""
			set_sub_filter(key), CONNECT_DEFERRED)
		_sub_pills_box.add_child(b)
	_join_words(_sub_pills_box, at)


## Which child of `box` (a filter row's word, a line of the contents) holds the pad's focus (-1: none), read before
## the box is written again.
func _focused_word(box: Control) -> int:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return f.get_index() if f != null and f.get_parent() == box else -1


## The d-pad walks a filter row word by word, and a word just pressed keeps the focus when its row is written again.
func _join_words(box: Control, at: int) -> void:
	PadNav.chain_row(box)
	if at >= 0 and at < box.get_child_count():
		(box.get_child(at) as Control).grab_focus()


func _refresh_entries_and_detail() -> void:
	var extra: Dictionary = {
		"query": search_query,
		"dark_only": filter_mode == "dark",
		"bookmarked_only": filter_mode == "bookmarked",
	}
	if active_chapter == WorldCodexModel.CHAPTER_BIOMES and sub_filter != "":
		extra["group"] = sub_filter
	elif (active_chapter in [
		WorldCodexModel.CHAPTER_WILDLIFE,
		WorldCodexModel.CHAPTER_ARCANA,
		WorldCodexModel.CHAPTER_LANDMARKS,
		WorldCodexModel.CHAPTER_INSTITUTIONS,
		WorldCodexModel.CHAPTER_CRAFTWORKS,
		WorldCodexModel.CHAPTER_LIVELIHOODS,
		WorldCodexModel.CHAPTER_ALMANAC,
	]) and sub_filter != "":
		extra["kind"] = sub_filter

	_visible_entries = model.filter_chapter(
		active_chapter,
		rollout_filter if active_chapter == WorldCodexModel.CHAPTER_ARCHITECTURE else "",
		filter_mode == "discovered",
		viewer_slot,
		extra
	)

	var of_group := sub_filter if active_chapter == WorldCodexModel.CHAPTER_ARCHITECTURE else ""
	_visible_entries = _visible_entries.filter(func(e: Dictionary) -> bool:
		return not Words.hidden(e) and (of_group == "" or String((e.get("meta", {}) as Dictionary).get("group", "")) == of_group))
	var written := _visible_entries.filter(func(e: Dictionary) -> bool: return bool(e.get("discovered", false))).size()
	_index_count_lbl.text = ScreenWords.w("codex.of_written_down", {"written": int(written), "visible_entries": _visible_entries.size()})

	var sel_visible := false
	for e: Dictionary in _visible_entries:
		if String(e["id"]) == selected_entry_id:
			sel_visible = true
			break
	if not sel_visible:
		selected_entry_id = String(_visible_entries[0]["id"]) if not _visible_entries.is_empty() else ""

	_rebuild_index_list()
	_refresh_detail_folio()


func _rebuild_index_list() -> void:
	_index_row_buttons.clear()
	_clear_children_immediate(_index_vbox)

	if _visible_entries.is_empty():
		var empty_lbl := _label(18, Art.FONT_BODY_ITALIC, "muted", true)
		empty_lbl.text = ScreenWords.w("codex.no_page_speaks_of_that")
		_ink_label(empty_lbl)
		_index_vbox.add_child(empty_lbl)
		return

	var limit := mini(_visible_entries.size(), 9 if compact_inset_mode else MAX_INDEX_ROWS)
	for entry: Dictionary in _visible_entries.slice(0, limit):
		_add_index_row(entry)
	if not _index_row_buttons.has(selected_entry_id):
		for entry: Dictionary in _visible_entries:
			if String(entry["id"]) == selected_entry_id:
				_add_index_row(entry)
				break
	if _visible_entries.size() > limit and not compact_inset_mode:
		var more_lbl := _label(17, Art.FONT_BODY_ITALIC, "muted", true)
		more_lbl.text = ScreenWords.w("codex.and_more_look_for_one_by_name", {"visible_entries": int((_visible_entries.size() - limit))})
		_ink_label(more_lbl)
		_index_vbox.add_child(more_lbl)
	_show_selected_row.call_deferred()


## One line of the contents: the name, and what the reader knows of it (written, only heard of in a lighter hand,
## a star for a marked page).
func _add_index_row(entry: Dictionary) -> void:
	var eid := String(entry["id"])
	var disc := bool(entry.get("discovered", false))
	var on := eid == selected_entry_id
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text = ("★ " if bool(entry.get("bookmarked", false)) else "") + String(Words.page(entry, disc)["title"])
	b.tooltip_text = ScreenWords.w("codex.written_down") if disc else ScreenWords.w("codex.only_heard_of")
	b.add_theme_font_override("font", UiSkin.load_font(Art.FONT_BODY_SEMI if on else (Art.FONT_BODY if disc else Art.FONT_BODY_ITALIC)))
	b.add_theme_font_size_override("font_size", _px(19))
	var fg := _accent() if on else (_ink() if disc else _muted())
	b.add_theme_color_override("font_color", fg)
	for k: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, _accent())
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(_accent(), 0.10 if on else (0.05 if st != "normal" else 0.0))
		sb.border_color = Color(_accent(), 0.85 if on or st == "focus" else 0.18)
		sb.border_width_left = 3 if on else 0
		sb.border_width_bottom = 1
		sb.content_margin_left = 12 if on else 6
		sb.content_margin_right = 6
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		b.add_theme_stylebox_override(st, sb)
	_record_contrast("index_row", fg, _ground())
	b.pressed.connect(func() -> void:
		selected_entry_id = eid
		_update_index_selection_deferred())
	_index_vbox.add_child(b)
	_index_row_buttons[eid] = b


func _show_selected_row() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame             # the new rows have no places until the list is laid out
	if not is_inside_tree() or not _ui_built or not _index_row_buttons.has(selected_entry_id):
		return
	_index_scroll.ensure_control_visible(_index_row_buttons[selected_entry_id])


func _update_index_selection_deferred() -> void:
	call_deferred("_apply_selection_refresh")


func _apply_selection_refresh() -> void:
	if _ui_built and model != null:
		var reading_on := _focused_word(_index_vbox) >= 0
		_rebuild_index_list()
		if reading_on and _index_row_buttons.has(selected_entry_id):
			(_index_row_buttons[selected_entry_id] as Control).grab_focus()   # the pad reads on from the page it took
		_refresh_detail_folio()
		entry_selected.emit(selected_entry_id)


func _refresh_detail_folio() -> void:
	_clear_children_immediate(_facts_box)
	_detail_scroll.scroll_vertical = 0
	var none := selected_entry_id == "" or not model.has_entry(selected_entry_id)
	for c: Control in [_entry_initial, _blazon_lbl, _discover_btn, _bookmark_btn]:
		c.visible = not none
	if none:
		_emblem_frame.visible = false
		_emblem_tex.texture = null
		_detail_title_lbl.text = ScreenWords.w("codex.no_page_chosen")
		_detail_sub_lbl.text = ScreenWords.w("codex.choose_one_from_the_list")
		_notes_lbl.text = ""
		_state_lbl.text = ""
		return

	var entry := model.get_entry_for_slot(viewer_slot, selected_entry_id)
	var disc := bool(entry.get("discovered", false))
	var bmark := bool(entry.get("bookmarked", false))
	var page := Words.page(entry, disc)

	_emblem_tex.texture = _plate_for(entry)
	_emblem_frame.visible = _emblem_tex.texture != null
	# What the reader has only heard of is a faint sketch; writing it down inks it in.
	_emblem_tex.self_modulate = Color(1, 1, 1, 1.0 if disc else 0.42)

	_detail_title_lbl.text = String(page["title"])
	(_entry_initial.get_node(^"Glyph") as Label).text = String(page["title"]).trim_prefix("The ").left(1).to_upper()
	var kind := String(page["kind"])
	var under := String(page["under"])
	_detail_sub_lbl.text = kind if under == "" else (under if kind == "" else "%s. %s" % [kind, under])
	_blazon_lbl.text = String(page["line"]) if disc else String(page["hint"])

	var pairs: Array = page["facts"]
	for i in mini(pairs.size(), 4 if compact_inset_mode else 6):
		_add_fact(String(pairs[i][0]), String(pairs[i][1]))
	_notes_lbl.text = String(page["notes"])
	_notes_lbl.visible = not compact_inset_mode and _notes_lbl.text != ""

	_state_lbl.text = ScreenWords.w("codex.written_in_your_own_hand") if disc else ScreenWords.w("codex.you_have_only_heard_of_it")
	_discover_btn.visible = not disc
	_style_button(_discover_btn, true)
	_bookmark_btn.text = ScreenWords.w("codex.take_out_the_ribbon") if bmark else ScreenWords.w("codex.mark_this_page")
	_style_button(_bookmark_btn, false)


func _add_fact(k_text: String, v_text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var k := _label(17, Art.FONT_BODY_SEMI, "accent")
	k.text = k_text
	k.custom_minimum_size.x = 96.0 if compact_inset_mode else 172.0 * maxf(active_text_scale, 0.9)
	k.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var val := _label(18, Art.FONT_BODY, "ink", true)
	val.text = v_text
	_ink_label(k)
	_ink_label(val)
	row.add_child(k)
	row.add_child(val)
	_facts_box.add_child(row)
	_facts_box.add_child(_hairline())


# ==============================================================================
# Woodcuts (tools/ui_plates/engrave.py draws them from the game's own models)
# ==============================================================================

## The picture for a page: a shield for arms, else its woodcut (codex_plates.gd), else null: a page without a picture
## is all words, as in any book.
func _plate_for(entry: Dictionary) -> Texture2D:
	var eid := String(entry["id"])
	if String(entry["chapter"]) == WorldCodexModel.CHAPTER_HERALDRY:
		return model.get_heraldry_shield_texture(eid)
	return Plates.texture(eid, String(entry.get("kind", "")))


# ==============================================================================
# Verification Audits (Upright Controls & WCAG 2.1 Contrast)
# ==============================================================================

func audit_upright_controls() -> Dictionary:
	var counts := {"total": 0, "rotated": 0, "offenders": []}
	_walk_upright(self, counts)
	return {
		"ok": int(counts["rotated"]) == 0 and int(counts["total"]) > 0,
		"total_controls": int(counts["total"]),
		"rotated_controls": int(counts["rotated"]),
		"offenders": counts["offenders"],
	}


func _walk_upright(node: Node, acc: Dictionary) -> void:
	if node is Control:
		acc["total"] = int(acc["total"]) + 1
		if not is_zero_approx((node as Control).rotation):
			acc["rotated"] = int(acc["rotated"]) + 1
			(acc["offenders"] as Array).append(node.name)
	for ch in node.get_children():
		_walk_upright(ch, acc)


func audit_wcag_contrast() -> Dictionary:
	var spec_val := UiSkin.validate_skin_spec(_active_spec, active_viewport_h, active_text_scale)
	var min_ratio := float(spec_val.get("contrast", 0.0))
	var failing: Array[String] = []
	for row: Dictionary in _contrast_samples:
		var r := float(row["ratio"])
		if r < min_ratio:
			min_ratio = r
		if r < UiSkin.MIN_WCAG_BODY_CONTRAST:
			failing.append("%s=%.2f" % [String(row["tag"]), r])
	return {
		"ok": bool(spec_val.get("ok", false)) and failing.is_empty() and min_ratio >= UiSkin.MIN_WCAG_BODY_CONTRAST,
		"skin_id": active_skin_id,
		"body_contrast": float(spec_val.get("contrast", 0.0)),
		"muted_contrast": float(spec_val.get("muted_contrast", 0.0)),
		"min_measured_contrast": min_ratio,
		"sample_count": _contrast_samples.size(),
		"failing": failing,
	}


func _record_contrast(tag: String, fg: Color, bg: Color) -> void:
	_contrast_samples.append({
		"tag": tag,
		"ratio": UiSkin.contrast_ratio(fg, bg),
	})


static func _best_contrast_ink(bg: Color) -> Color:
	var light_ink := Color.html("#f8f1e2")
	var dark_ink := Color.html("#15110d")
	return light_ink if UiSkin.contrast_ratio(light_ink, bg) >= UiSkin.contrast_ratio(dark_ink, bg) else dark_ink


static func _best_contrast_for_ground(preferred_ink: Color, bg: Color) -> Color:
	if UiSkin.contrast_ratio(preferred_ink, bg) >= UiSkin.MIN_WCAG_BODY_CONTRAST:
		return preferred_ink
	return _best_contrast_ink(bg)


static func _ensure_readable_muted(ink: Color, bg: Color) -> Color:
	var candidate := ink.lerp(bg, 0.20)
	if UiSkin.contrast_ratio(candidate, bg) >= UiSkin.MIN_WCAG_BODY_CONTRAST:
		return candidate
	return _best_contrast_for_ground(ink, bg)


static func _clear_children_immediate(parent: Node) -> void:
	if parent == null:
		return
	while parent.get_child_count() > 0:
		var ch := parent.get_child(parent.get_child_count() - 1)
		parent.remove_child(ch)
		ch.free()
