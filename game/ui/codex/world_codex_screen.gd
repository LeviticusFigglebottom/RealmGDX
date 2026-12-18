class_name WorldCodexScreen
extends Control
## Museum-Grade Upright `UiSkin`-Themed Interactive World Codex & Living Compendium Screen
## natively inside `game/ui/codex/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live switchable `UiSkin` themes (`hearthfolk`, `imperial`, `dark` — and any JOB-036 skin)
##     strictly preserving §3 hard rules: upright text ONLY (0 rotated controls), content_margin >= 26 px,
##     WCAG 2.1 body & badge contrast >= 4.5:1, EB Garamond body & Cinzel uppercase labels.
##   - 6 Chapter Tabs with live completion progress bars, case-insensitive Search Bar, Filter Pills,
##     scrollable Entry Index, and Illuminated Right-Hand Detail Folio rendering:
##       * Live 2D `HeraldryGenerator` heater-shield `ImageTexture` & official medieval blazon
##       * Deterministic 2D Biome Climate & Acoustic Waveform Emblem medallions
##       * Architecture Rollout & Masonry Blueprint elevation seals, Bestiary/Arcana/POI crests
##       * Per-slot Fog-of-Lore vs Unlocked Field Notes + live Discover / Bookmark actions
##   - Strictly MULTIPLAYER_READY: bound via explicit `viewer_slot: int`, ZERO player singletons,
##     ZERO raw keys (`KEY_*`/`MOUSE_BUTTON_*`), ZERO raw RNG, ZERO `to_dict`/`from_dict`,
##     ZERO orphan nodes on teardown.

const Words := preload("res://ui/codex/codex_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const SUPPORTED_QUICK_SKINS: Array[String] = ["hearthfolk", "imperial", "dark"]
const MAX_INDEX_ROWS := 64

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
var _medallion_cache: Dictionary = {} # key -> ImageTexture
var _contrast_samples: Array[Dictionary] = []

# Core UI node references (all strictly parented under `self`)
var _outer_panel: PanelContainer = null
var _root_vbox: VBoxContainer = null
var _slot_tag_lbl: Label = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _overall_tag_lbl: Label = null
var _overall_pct_lbl: Label = null
var _overall_bar: ProgressBar = null
var _skin_buttons: Dictionary = {}    # skin_id -> Button
var _tab_row: HBoxContainer = null
var _tab_buttons: Dictionary = {}     # chapter_id -> Button
var _chapter_prog_row: HBoxContainer = null
var _chapter_sub_lbl: Label = null
var _chapter_pct_lbl: Label = null
var _chapter_bar: ProgressBar = null
var _inset_summary_lbl: Label = null
var _toolbar_row: HBoxContainer = null
var _search_edit: LineEdit = null
var _clear_search_btn: Button = null
var _filter_pills_box: HBoxContainer = null
var _sub_pills_box: HFlowContainer = null
var _index_count_lbl: Label = null
var _index_scroll: ScrollContainer = null
var _index_vbox: VBoxContainer = null
var _index_row_buttons: Dictionary = {} # entry_id -> Button
var _detail_panel: PanelContainer = null
var _detail_vbox: VBoxContainer = null
var _emblem_frame: PanelContainer = null
var _emblem_tex: TextureRect = null
var _detail_badges_row: HFlowContainer = null
var _detail_title_lbl: Label = null
var _detail_sub_lbl: Label = null
var _discover_btn: Button = null
var _bookmark_btn: Button = null
var _blazon_banner: PanelContainer = null
var _blazon_lbl: Label = null
var _facts_grid: GridContainer = null
var _notes_header_lbl: Label = null
var _notes_rtl: RichTextLabel = null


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
	apply_skin(active_skin_id, active_text_scale, active_viewport_h)
	if model != null:
		refresh_all()


func _exit_tree() -> void:
	_medallion_cache.clear()


func teardown() -> void:
	_medallion_cache.clear()
	_visible_entries.clear()
	_index_row_buttons.clear()
	_skin_buttons.clear()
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
	if _outer_panel != null:
		_outer_panel.theme = _active_theme

	_apply_compact_control_styles()
	_refresh_skin_buttons()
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
# UI Tree Construction (Strictly Upright, Zero Horizontal Overflow)
# ==============================================================================

func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true

	_outer_panel = PanelContainer.new()
	_outer_panel.name = "CodexOuterFolio"
	_outer_panel.clip_contents = true
	_outer_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_outer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_outer_panel)

	_root_vbox = VBoxContainer.new()
	_root_vbox.name = "CodexRootVBox"
	_root_vbox.add_theme_constant_override("separation", 5 if compact_inset_mode else 7)
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_outer_panel.add_child(_root_vbox)

	# 1. Masthead Header Band
	var hdr_row := HBoxContainer.new()
	hdr_row.name = "MastheadRow"
	hdr_row.add_theme_constant_override("separation", 10)
	hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(hdr_row)

	var hdr_left := VBoxContainer.new()
	hdr_left.add_theme_constant_override("separation", 1)
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.custom_minimum_size = Vector2(120, 0)
	hdr_row.add_child(hdr_left)

	_slot_tag_lbl = Label.new()
	_slot_tag_lbl.theme_type_variation = "SectionLabel"
	_slot_tag_lbl.clip_text = true
	_slot_tag_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	_slot_tag_lbl.text = "The Codex"
	hdr_left.add_child(_slot_tag_lbl)

	_title_lbl = Label.new()
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.clip_text = true
	_title_lbl.text = "What is known of the realm"
	_title_lbl.add_theme_font_size_override("font_size", 18 if compact_inset_mode else 24)
	hdr_left.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.theme_type_variation = "SubtitleLabel"
	_subtitle_lbl.clip_text = true
	_subtitle_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 13)
	_subtitle_lbl.text = ""
	hdr_left.add_child(_subtitle_lbl)

	var hdr_right := VBoxContainer.new()
	hdr_right.add_theme_constant_override("separation", 3)
	hdr_right.custom_minimum_size = Vector2(168 if compact_inset_mode else 296, 0)
	hdr_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_row.add_child(hdr_right)

	if not compact_inset_mode:
		var skin_row := HBoxContainer.new()
		skin_row.alignment = BoxContainer.ALIGNMENT_END
		skin_row.add_theme_constant_override("separation", 4)
		hdr_right.add_child(skin_row)

		var skin_lbl := Label.new()
		skin_lbl.theme_type_variation = "SectionLabel"
		skin_lbl.add_theme_font_size_override("font_size", 12)
		skin_lbl.text = "Page"
		skin_row.add_child(skin_lbl)

		for sid: String in SUPPORTED_QUICK_SKINS:
			var sb := Button.new()
			sb.text = sid.to_upper()
			sb.pressed.connect(func() -> void: apply_skin(sid, active_text_scale, active_viewport_h))
			skin_row.add_child(sb)
			_skin_buttons[sid] = sb

	var prog_top := HBoxContainer.new()
	prog_top.add_theme_constant_override("separation", 6)
	hdr_right.add_child(prog_top)

	_overall_tag_lbl = Label.new()
	_overall_tag_lbl.theme_type_variation = "SectionLabel"
	_overall_tag_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	_overall_tag_lbl.text = "WRITTEN DOWN"
	_overall_tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_top.add_child(_overall_tag_lbl)

	_overall_pct_lbl = Label.new()
	_overall_pct_lbl.theme_type_variation = "SectionLabel"
	_overall_pct_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	_overall_pct_lbl.text = ""
	prog_top.add_child(_overall_pct_lbl)

	_overall_bar = ProgressBar.new()
	_overall_bar.min_value = 0.0
	_overall_bar.max_value = 100.0
	_overall_bar.value = 0.0
	_overall_bar.show_percentage = false
	_overall_bar.custom_minimum_size = Vector2(0, 8 if compact_inset_mode else 9)
	hdr_right.add_child(_overall_bar)

	var top_sep := HSeparator.new()
	top_sep.add_theme_constant_override("separation", 4)
	_root_vbox.add_child(top_sep)

	# 2. Chapter Tab Ribbon (full mode)
	_tab_row = HBoxContainer.new()
	_tab_row.name = "ChapterTabsRow"
	_tab_row.add_theme_constant_override("separation", 4)
	_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_row.visible = not compact_inset_mode
	_root_vbox.add_child(_tab_row)
	_sync_chapter_tabs()

	# Chapter Progress Banner (full mode) OR compact Chapter Rollout/Band Strip (inset mode)
	_chapter_prog_row = HBoxContainer.new()
	_chapter_prog_row.add_theme_constant_override("separation", 10)
	_chapter_prog_row.visible = not compact_inset_mode
	_root_vbox.add_child(_chapter_prog_row)

	_chapter_sub_lbl = Label.new()
	_chapter_sub_lbl.theme_type_variation = "SubtitleLabel"
	_chapter_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chapter_sub_lbl.clip_text = true
	_chapter_sub_lbl.add_theme_font_size_override("font_size", 13)
	_chapter_prog_row.add_child(_chapter_sub_lbl)

	_chapter_pct_lbl = Label.new()
	_chapter_pct_lbl.theme_type_variation = "SectionLabel"
	_chapter_pct_lbl.add_theme_font_size_override("font_size", 12)
	_chapter_pct_lbl.text = ""
	_chapter_prog_row.add_child(_chapter_pct_lbl)

	_chapter_bar = ProgressBar.new()
	_chapter_bar.min_value = 0.0
	_chapter_bar.max_value = 100.0
	_chapter_bar.value = 0.0
	_chapter_bar.show_percentage = false
	_chapter_bar.custom_minimum_size = Vector2(150, 8)
	_chapter_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chapter_prog_row.add_child(_chapter_bar)

	_inset_summary_lbl = Label.new()
	_inset_summary_lbl.theme_type_variation = "SectionLabel"
	_inset_summary_lbl.clip_text = true
	_inset_summary_lbl.add_theme_font_size_override("font_size", 12)
	_inset_summary_lbl.visible = compact_inset_mode
	_root_vbox.add_child(_inset_summary_lbl)

	# 3. Search & Filter Pill Toolbar (full mode)
	_toolbar_row = HBoxContainer.new()
	_toolbar_row.name = "ToolbarRow"
	_toolbar_row.add_theme_constant_override("separation", 6)
	_toolbar_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toolbar_row.visible = not compact_inset_mode
	_root_vbox.add_child(_toolbar_row)

	_search_edit = LineEdit.new()
	_search_edit.name = "CodexSearchBar"
	_search_edit.placeholder_text = "Search the codex"
	_search_edit.custom_minimum_size = Vector2(180, 28)
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.add_theme_font_size_override("font_size", 13)
	_search_edit.text_changed.connect(func(new_text: String) -> void:
		search_query = new_text
		if model != null:
			_refresh_entries_and_detail()
	)
	_toolbar_row.add_child(_search_edit)

	_clear_search_btn = Button.new()
	_clear_search_btn.text = "Clear"
	_clear_search_btn.pressed.connect(func() -> void: set_search_query(""))
	_toolbar_row.add_child(_clear_search_btn)

	_filter_pills_box = HBoxContainer.new()
	_filter_pills_box.add_theme_constant_override("separation", 4)
	_toolbar_row.add_child(_filter_pills_box)

	_sub_pills_box = HFlowContainer.new()
	_sub_pills_box.name = "SubFilterPillsRow"
	_sub_pills_box.add_theme_constant_override("h_separation", 4)
	_sub_pills_box.add_theme_constant_override("v_separation", 3)
	_sub_pills_box.visible = not compact_inset_mode
	_root_vbox.add_child(_sub_pills_box)

	# 4. Main Illuminated Two-Column Spread
	var body_split := HBoxContainer.new()
	body_split.name = "FolioSpread"
	body_split.add_theme_constant_override("separation", 8 if compact_inset_mode else 12)
	body_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(body_split)

	# Left Column: Scrollable Entry Index
	var index_panel := PanelContainer.new()
	index_panel.name = "IndexColumnPanel"
	index_panel.theme_type_variation = "InnerRecessPanel"
	index_panel.clip_contents = true
	index_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_panel.size_flags_stretch_ratio = 0.36 if compact_inset_mode else 0.35
	body_split.add_child(index_panel)

	var idx_outer_v := VBoxContainer.new()
	idx_outer_v.add_theme_constant_override("separation", 4)
	idx_outer_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	idx_outer_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_panel.add_child(idx_outer_v)

	_index_count_lbl = Label.new()
	_index_count_lbl.theme_type_variation = "SectionLabel"
	_index_count_lbl.clip_text = true
	_index_count_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	_index_count_lbl.text = ""
	idx_outer_v.add_child(_index_count_lbl)

	_index_scroll = ScrollContainer.new()
	_index_scroll.name = "EntryIndexScroll"
	_index_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	idx_outer_v.add_child(_index_scroll)

	_index_vbox = VBoxContainer.new()
	_index_vbox.name = "EntryIndexList"
	_index_vbox.add_theme_constant_override("separation", 2 if compact_inset_mode else 3)
	_index_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_index_scroll.add_child(_index_vbox)

	# Right Column: Illuminated Detail Folio
	_detail_panel = PanelContainer.new()
	_detail_panel.name = "DetailFolioPanel"
	_detail_panel.theme_type_variation = "InnerRecessPanel"
	_detail_panel.clip_contents = true
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.size_flags_stretch_ratio = 0.64 if compact_inset_mode else 0.65
	body_split.add_child(_detail_panel)

	_detail_vbox = VBoxContainer.new()
	_detail_vbox.name = "DetailFolioVBox"
	_detail_vbox.add_theme_constant_override("separation", 5 if compact_inset_mode else 7)
	_detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_panel.add_child(_detail_vbox)

	# Detail Top Hero Row (Emblem / Live 2D Heraldry Shield + Title & Actions)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 10 if compact_inset_mode else 14)
	hero_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.add_child(hero_row)

	_emblem_frame = PanelContainer.new()
	_emblem_frame.name = "IlluminatedEmblemPlate"
	_emblem_frame.custom_minimum_size = Vector2(74, 88) if compact_inset_mode else Vector2(138, 162)
	_emblem_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(_emblem_frame)

	_emblem_tex = TextureRect.new()
	_emblem_tex.name = "EmblemTextureRect"
	_emblem_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem_tex.custom_minimum_size = Vector2(64, 76) if compact_inset_mode else Vector2(128, 152)
	_emblem_frame.add_child(_emblem_tex)

	var hero_meta := VBoxContainer.new()
	hero_meta.add_theme_constant_override("separation", 3 if compact_inset_mode else 5)
	hero_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_meta.custom_minimum_size = Vector2(80, 0)
	hero_row.add_child(hero_meta)

	_detail_badges_row = HFlowContainer.new()
	_detail_badges_row.add_theme_constant_override("h_separation", 4)
	_detail_badges_row.add_theme_constant_override("v_separation", 3)
	_detail_badges_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_meta.add_child(_detail_badges_row)

	_detail_title_lbl = Label.new()
	_detail_title_lbl.theme_type_variation = "TitleLabel"
	_detail_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_title_lbl.add_theme_font_size_override("font_size", 17 if compact_inset_mode else 23)
	hero_meta.add_child(_detail_title_lbl)

	_detail_sub_lbl = Label.new()
	_detail_sub_lbl.theme_type_variation = "SubtitleLabel"
	_detail_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_sub_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 13)
	hero_meta.add_child(_detail_sub_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	act_row.visible = not compact_inset_mode
	hero_meta.add_child(act_row)

	_discover_btn = Button.new()
	_discover_btn.text = "Write it down"
	_discover_btn.theme_type_variation = "PrimaryButton"
	_discover_btn.pressed.connect(func() -> void:
		if model != null and selected_entry_id != "":
			model.discover_entry(viewer_slot, selected_entry_id, "codex_study")
			refresh_all()
	)
	act_row.add_child(_discover_btn)

	_bookmark_btn = Button.new()
	_bookmark_btn.text = "Mark this page"
	_bookmark_btn.pressed.connect(func() -> void:
		if model != null and selected_entry_id != "":
			model.toggle_bookmark(viewer_slot, selected_entry_id)
			refresh_all()
	)
	act_row.add_child(_bookmark_btn)

	# Official Blazon / Tagline Banner
	_blazon_banner = PanelContainer.new()
	_blazon_banner.name = "BlazonBanner"
	_blazon_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.add_child(_blazon_banner)

	_blazon_lbl = Label.new()
	_blazon_lbl.theme_type_variation = "SubtitleLabel"
	_blazon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blazon_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blazon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_blazon_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 13)
	_blazon_banner.add_child(_blazon_lbl)

	var det_sep := HSeparator.new()
	det_sep.add_theme_constant_override("separation", 4)
	_detail_vbox.add_child(det_sep)

	# Structured Facts Grid (2 columns)
	_facts_grid = GridContainer.new()
	_facts_grid.name = "FactsGrid"
	_facts_grid.columns = 2
	_facts_grid.add_theme_constant_override("h_separation", 6 if compact_inset_mode else 10)
	_facts_grid.add_theme_constant_override("v_separation", 4 if compact_inset_mode else 6)
	_facts_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_vbox.add_child(_facts_grid)

	# Field Notes Section
	_notes_header_lbl = Label.new()
	_notes_header_lbl.theme_type_variation = "SectionLabel"
	_notes_header_lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	_notes_header_lbl.text = "Notes"
	_detail_vbox.add_child(_notes_header_lbl)

	_notes_rtl = RichTextLabel.new()
	_notes_rtl.name = "FieldNotesBody"
	_notes_rtl.bbcode_enabled = false
	_notes_rtl.fit_content = false
	_notes_rtl.scroll_active = true
	_notes_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notes_rtl.add_theme_font_size_override("normal_font_size", 12 if compact_inset_mode else 14)
	_detail_vbox.add_child(_notes_rtl)


# ==============================================================================
# Compact Chrome Styling (Preserves UiSkin Palette & Strict WCAG Contrast)
# ==============================================================================

func _make_compact_btn_sb(is_primary: bool, pad_x: int = 8, pad_y: int = 4) -> StyleBoxFlat:
	var ground: Color = _active_spec.get("ground_color", Color.html("#f0e7d4"))
	var accent: Color = _active_spec.get("accent_color", Color.html("#7a2a22"))
	var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
	var is_dark := UiSkin.relative_luminance(ground) < 0.25
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(2)
	sb.set_border_width_all(1)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if is_primary:
		sb.bg_color = accent.darkened(0.14) if not is_dark else accent.lightened(0.05)
		sb.border_color = metal
	else:
		sb.bg_color = ground.lightened(0.06) if is_dark else ground.darkened(0.04)
		sb.border_color = Color(metal.r, metal.g, metal.b, 0.65)
	return sb


func _style_chrome_button(btn: Button, is_primary: bool, font_px: int = 12, pad_x: int = 8, pad_y: int = 4) -> void:
	var sb := _make_compact_btn_sb(is_primary, pad_x, pad_y)
	var ink: Color = _active_spec.get("ink_color", Color.html("#221912"))
	var fg := _best_contrast_ink(sb.bg_color) if is_primary else _best_contrast_for_ground(ink, sb.bg_color)
	btn.add_theme_font_size_override("font_size", maxi(font_px, 12))
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_disabled_color", _ensure_readable_muted(fg, sb.bg_color))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	_record_contrast("chrome_btn", fg, sb.bg_color)


func _apply_compact_control_styles() -> void:
	if _search_edit != null:
		var ground: Color = _active_spec.get("ground_color", Color.html("#f0e7d4"))
		var ink: Color = _active_spec.get("ink_color", Color.html("#221912"))
		var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
		var is_dark := UiSkin.relative_luminance(ground) < 0.25
		var edit_bg := ground.lightened(0.05) if is_dark else ground.darkened(0.05)
		var esb := StyleBoxFlat.new()
		esb.bg_color = edit_bg
		esb.border_color = metal
		esb.set_border_width_all(1)
		esb.set_corner_radius_all(2)
		esb.content_margin_left = 8
		esb.content_margin_right = 8
		esb.content_margin_top = 3
		esb.content_margin_bottom = 3
		_search_edit.add_theme_stylebox_override("normal", esb)
		_search_edit.add_theme_stylebox_override("focus", esb)
		var text_fg := _best_contrast_for_ground(ink, edit_bg)
		var ph_fg := _ensure_readable_muted(ink, edit_bg)
		_search_edit.add_theme_color_override("font_color", text_fg)
		_search_edit.add_theme_color_override("font_placeholder_color", ph_fg)
	if _clear_search_btn != null:
		_style_chrome_button(_clear_search_btn, false, 10, 8, 4)


# ==============================================================================
# Live Data Refresh & Visual Styling
# ==============================================================================

func refresh_all() -> void:
	if not _ui_built or model == null:
		return
	_contrast_samples.clear()
	_apply_compact_control_styles()
	_refresh_skin_buttons()
	_refresh_header_and_tabs()
	_refresh_filter_pills()
	_refresh_sub_pills()
	_refresh_entries_and_detail()


func _refresh_skin_buttons() -> void:
	for sid_v in _skin_buttons.keys():
		var sid := String(sid_v)
		var btn: Button = _skin_buttons[sid_v]
		_style_chrome_button(btn, sid == active_skin_id, 9, 7, 3)


func _refresh_header_and_tabs() -> void:
	_sync_chapter_tabs()
	var active_order: Array[String] = model.get_chapter_order()
	if not (active_chapter in active_order) and not active_order.is_empty():
		active_chapter = active_order[0]
	var cmeta := model.get_chronicle_meta()
	var cdate := PlayerWords.date_words(String(cmeta.get("date", "")))
	var cw := Words.chapter(active_chapter)
	var pages := _page_counts()
	var here: Array = pages["by"].get(active_chapter, [0, 0])
	_slot_tag_lbl.text = "The Codex"
	if compact_inset_mode:
		_title_lbl.text = String(cw["title"])
		_subtitle_lbl.text = String(cw["under"])
		_overall_tag_lbl.text = "WRITTEN DOWN"
		_overall_pct_lbl.text = "%d of %d" % here
		_overall_bar.value = 100.0 * float(here[0]) / float(maxi(1, int(here[1])))
		_refresh_inset_summary_strip()
	else:
		_title_lbl.text = "What is known of the realm"
		_subtitle_lbl.text = "%s%d pages in %d chapters" % ["%s  ·  " % cdate if cdate != "" else "", int(pages["total"]), active_order.size()]
		_overall_tag_lbl.text = "WRITTEN DOWN"
		_overall_pct_lbl.text = "%d of %d" % [int(pages["known"]), int(pages["total"])]
		_overall_bar.value = 100.0 * float(pages["known"]) / float(maxi(1, int(pages["total"])))

	var use_compact_tabs := active_order.size() >= 8
	for cid: String in active_order:
		if not _tab_buttons.has(cid):
			continue
		var tb: Button = _tab_buttons[cid]
		var cc: Array = pages["by"].get(cid, [0, 0])
		var tab := String(Words.chapter(cid)["tab"])
		# Ten tabs share one row: the count would be cut off ("III. Beasts (20"), so it moves to the tooltip
		# and the open chapter's count stays in the progress line under the tabs.
		tb.text = tab if use_compact_tabs else "%s (%d)" % [tab, int(cc[1])]
		tb.tooltip_text = "%s: %d pages" % [String(Words.chapter(cid)["title"]), int(cc[1])]
		tb.clip_text = use_compact_tabs
		_style_chrome_button(tb, cid == active_chapter, 9, 3 if use_compact_tabs else 4, 4)

	_chapter_sub_lbl.text = String(cw["under"])
	_chapter_pct_lbl.text = "%d of %d" % here
	_chapter_bar.value = 100.0 * float(here[0]) / float(maxi(1, int(here[1])))


## "13 of 914 pages written down", for the window that holds this page.
func pages_line() -> String:
	if model == null:
		return ""
	var p := _page_counts()
	return "%d of %d pages written down" % [int(p["known"]), int(p["total"])]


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
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cid_cap := cid
		tb.pressed.connect(func() -> void: select_chapter(cid_cap))
		_tab_row.add_child(tb)
		_tab_buttons[cid] = tb


func _refresh_inset_summary_strip() -> void:
	if _inset_summary_lbl == null or not compact_inset_mode:
		return
	_inset_summary_lbl.text = String(Words.chapter(active_chapter)["under"])


func _refresh_filter_pills() -> void:
	_clear_children_immediate(_filter_pills_box)
	var pills := [
		["all", "All"],
		["discovered", "Written down"],
		["bookmarked", "Marked"],
		["dark", "Dark"],
	]
	for pair: Array in pills:
		var mode_id := String(pair[0])
		var lbl := String(pair[1])
		var b := Button.new()
		b.text = lbl
		_style_chrome_button(b, filter_mode == mode_id, 10, 7, 4)
		b.pressed.connect(func() -> void: set_filter_mode(mode_id))
		_filter_pills_box.add_child(b)


func _refresh_sub_pills() -> void:
	_clear_children_immediate(_sub_pills_box)
	if compact_inset_mode:
		return

	var lbl := Label.new()
	lbl.theme_type_variation = "SectionLabel"
	lbl.add_theme_font_size_override("font_size", 12)
	_sub_pills_box.add_child(lbl)

	var row: Array = Words.pills(active_chapter)
	if row.is_empty():
		lbl.text = String(Words.chapter(active_chapter)["under"])
		return
	lbl.text = String(row[0])
	for pair: Array in row[1]:
		var key := String(pair[0])
		var b := Button.new()
		b.text = String(pair[1])
		_style_chrome_button(b, sub_filter == key and (key != "" or rollout_filter == ""), 9, 5, 3)
		b.pressed.connect(func() -> void:
			rollout_filter = ""
			set_sub_filter(key))
		_sub_pills_box.add_child(b)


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
	_index_count_lbl.text = "1 page" if _visible_entries.size() == 1 else "%d pages" % _visible_entries.size()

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
		var empty_lbl := Label.new()
		empty_lbl.theme_type_variation = "SubtitleLabel"
		empty_lbl.text = "No page speaks of that."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_index_vbox.add_child(empty_lbl)
		return

	var limit := mini(_visible_entries.size(), 9 if compact_inset_mode else MAX_INDEX_ROWS)
	var shown: Array[Dictionary] = _visible_entries.slice(0, limit)
	var has_sel := false
	for e: Dictionary in shown:
		if String(e["id"]) == selected_entry_id:
			has_sel = true
			break
	if not has_sel and selected_entry_id != "":
		for e: Dictionary in _visible_entries:
			if String(e["id"]) == selected_entry_id:
				if shown.size() >= limit and not shown.is_empty():
					shown[0] = e
				else:
					shown.append(e)
				break

	var ground: Color = _active_spec.get("ground_color", Color.html("#f0e7d4"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#221912"))
	var accent: Color = _active_spec.get("accent_color", Color.html("#7a2a22"))
	var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
	var is_dark := UiSkin.relative_luminance(ground) < 0.25

	for entry: Dictionary in shown:
		var eid := String(entry["id"])
		var disc := bool(entry.get("discovered", false))
		var bmark := bool(entry.get("bookmarked", false))
		var is_sel := (eid == selected_entry_id)

		var prefix := "★ " if bmark else ("● " if disc else "○ ")
		var title := String(Words.page(entry, disc)["title"])
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = prefix + title
		btn.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)

		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 6 if compact_inset_mode else 8
		sb.content_margin_right = 6 if compact_inset_mode else 8
		sb.content_margin_top = 3 if compact_inset_mode else 5
		sb.content_margin_bottom = 3 if compact_inset_mode else 5
		if is_sel:
			var sel_bg := accent.darkened(0.18) if not is_dark else accent.lightened(0.05)
			sb.bg_color = sel_bg
			sb.border_color = metal
			sb.set_border_width_all(1)
			var sel_fg := _best_contrast_ink(sel_bg)
			btn.add_theme_color_override("font_color", sel_fg)
			btn.add_theme_color_override("font_hover_color", sel_fg)
			btn.add_theme_color_override("font_focus_color", sel_fg)
			_record_contrast("index_selected", sel_fg, sel_bg)
		else:
			var row_bg := ground.lightened(0.06) if is_dark else ground.darkened(0.035)
			sb.bg_color = row_bg
			sb.border_color = Color(metal.r, metal.g, metal.b, 0.35)
			sb.border_width_bottom = 1
			var row_fg := ink if disc else _ensure_readable_muted(ink, row_bg)
			btn.add_theme_color_override("font_color", row_fg)
			btn.add_theme_color_override("font_hover_color", ink)
			_record_contrast("index_row", row_fg, row_bg)

		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.pressed.connect(func() -> void:
			selected_entry_id = eid
			_update_index_selection_deferred()
		)
		_index_vbox.add_child(btn)
		_index_row_buttons[eid] = btn

	if _visible_entries.size() > shown.size() and not compact_inset_mode:
		var more_lbl := Label.new()
		more_lbl.theme_type_variation = "SubtitleLabel"
		more_lbl.text = "And %d more. Search, or choose a kind above." % (_visible_entries.size() - shown.size())
		more_lbl.add_theme_font_size_override("font_size", 12)
		_index_vbox.add_child(more_lbl)


func _update_index_selection_deferred() -> void:
	call_deferred("_apply_selection_refresh")


func _apply_selection_refresh() -> void:
	if _ui_built and model != null:
		_rebuild_index_list()
		_refresh_detail_folio()
		entry_selected.emit(selected_entry_id)


func _refresh_detail_folio() -> void:
	_clear_children_immediate(_detail_badges_row)
	_clear_children_immediate(_facts_grid)

	if selected_entry_id == "" or not model.has_entry(selected_entry_id):
		_emblem_tex.texture = null
		_detail_title_lbl.text = "No page chosen"
		_detail_sub_lbl.text = "Choose one from the list."
		_blazon_banner.visible = false
		_notes_rtl.text = ""
		_discover_btn.disabled = true
		_bookmark_btn.disabled = true
		return

	var entry := model.get_entry_for_slot(viewer_slot, selected_entry_id)
	var chap := String(entry["chapter"])
	var disc := bool(entry.get("discovered", false))
	var bmark := bool(entry.get("bookmarked", false))
	var page := Words.page(entry, disc)

	var ground: Color = _active_spec.get("ground_color", Color.html("#f0e7d4"))
	var ink: Color = _active_spec.get("ink_color", Color.html("#221912"))
	var metal: Color = _active_spec.get("metal_color", Color.html("#9e7a47"))
	var accent: Color = _active_spec.get("accent_color", Color.html("#7a2a22"))
	var is_dark := UiSkin.relative_luminance(ground) < 0.25

	# Style emblem plate & load crisp live 2D emblem (HeraldryGenerator shield or chapter medallion)
	var emb_sb := StyleBoxFlat.new()
	emb_sb.bg_color = ground.darkened(0.12) if not is_dark else ground.lightened(0.08)
	emb_sb.border_color = metal
	emb_sb.set_border_width_all(2)
	emb_sb.set_corner_radius_all(3)
	emb_sb.set_content_margin_all(4 if compact_inset_mode else 5)
	_emblem_frame.add_theme_stylebox_override("panel", emb_sb)

	if chap == WorldCodexModel.CHAPTER_HERALDRY:
		_emblem_tex.texture = model.get_heraldry_shield_texture(selected_entry_id)
	else:
		_emblem_tex.texture = _get_or_build_entry_medallion(entry, metal)

	# Status & Tag Badges (wrapping HFlowContainer guarantees zero horizontal overflow!)
	_add_badge(
		"Written down" if disc else "Only heard of",
		Color.html("#275d38") if disc else Color.html("#5c5044")
	)
	if bmark:
		_add_badge("★ Marked", Color.html("#8a641b"))
	if String(page["kind"]) != "":
		_add_badge(String(page["kind"]), accent)

	_detail_title_lbl.text = String(page["title"])
	_detail_sub_lbl.text = String(page["under"])

	_discover_btn.disabled = disc
	_discover_btn.text = "Written down ✓" if disc else "Write it down"
	_style_chrome_button(_discover_btn, not disc, 10, 10, 4)
	_bookmark_btn.disabled = false
	_bookmark_btn.text = "Marked ★" if bmark else "Mark this page"
	_style_chrome_button(_bookmark_btn, false, 10, 10, 4)

	# Blazon / Tagline Highlight Banner
	var banner_sb := StyleBoxFlat.new()
	banner_sb.bg_color = ground.darkened(0.07) if not is_dark else ground.lightened(0.08)
	banner_sb.border_color = metal
	banner_sb.set_border_width_all(1)
	banner_sb.set_corner_radius_all(2)
	banner_sb.content_margin_left = 8
	banner_sb.content_margin_right = 8
	banner_sb.content_margin_top = 3 if compact_inset_mode else 5
	banner_sb.content_margin_bottom = 3 if compact_inset_mode else 5
	_blazon_banner.add_theme_stylebox_override("panel", banner_sb)
	_blazon_banner.visible = true
	var banner_fg := _best_contrast_for_ground(ink, banner_sb.bg_color)
	_blazon_lbl.add_theme_color_override("font_color", banner_fg)
	_record_contrast("blazon_banner", banner_fg, banner_sb.bg_color)

	_blazon_lbl.text = String(page["line"]) if disc else String(page["hint"])

	# Structured Chapter-Specific Facts Grid
	var fact_pairs: Array = page["facts"]
	var max_facts := 4 if compact_inset_mode else 6
	for i in mini(fact_pairs.size(), max_facts):
		var fp: Array = fact_pairs[i]
		_add_fact_cell(String(fp[0]), String(fp[1]), ground, ink, metal, is_dark)

	# Field Notes Body
	var notes := String(page["notes"])
	_notes_header_lbl.visible = not compact_inset_mode and notes != ""
	_notes_rtl.visible = not compact_inset_mode
	_notes_header_lbl.text = "Notes"
	_notes_rtl.text = notes


func _add_badge(text_val: String, bg_col: Color) -> void:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 5 if compact_inset_mode else 7
	sb.content_margin_right = 5 if compact_inset_mode else 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)

	var fg := _best_contrast_ink(bg_col)
	var lbl := Label.new()
	lbl.theme_type_variation = "SectionLabel"
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	lbl.add_theme_color_override("font_color", fg)
	pc.add_child(lbl)
	_detail_badges_row.add_child(pc)
	_record_contrast("badge:" + text_val, fg, bg_col)


func _add_fact_cell(k_text: String, v_text: String, ground: Color, ink: Color, metal: Color, is_dark: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(60, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = ground.lightened(0.06) if is_dark else ground.darkened(0.045)
	sb.border_color = Color(metal.r, metal.g, metal.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 6 if compact_inset_mode else 8
	sb.content_margin_right = 6 if compact_inset_mode else 8
	sb.content_margin_top = 3 if compact_inset_mode else 4
	sb.content_margin_bottom = 3 if compact_inset_mode else 4
	card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(v)

	var kl := Label.new()
	kl.theme_type_variation = "SectionLabel"
	kl.text = k_text
	kl.clip_text = true
	kl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 12)
	var k_fg := _ensure_readable_muted(ink, sb.bg_color)
	kl.add_theme_color_override("font_color", k_fg)
	v.add_child(kl)

	var vl := Label.new()
	vl.text = v_text
	vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.add_theme_font_size_override("font_size", 12 if compact_inset_mode else 13)
	var v_fg := _best_contrast_for_ground(ink, sb.bg_color)
	vl.add_theme_color_override("font_color", v_fg)
	v.add_child(vl)

	_record_contrast("fact_key", k_fg, sb.bg_color)
	_record_contrast("fact_val", v_fg, sb.bg_color)
	_facts_grid.add_child(card)


# ==============================================================================
# Deterministic 2D Illuminated Medallions (Non-Heraldry Chapters)
# ==============================================================================

func _get_or_build_entry_medallion(entry: Dictionary, metal: Color) -> ImageTexture:
	var chap := String(entry["chapter"])
	var eid := String(entry["id"])
	var key := "%s|%s|%s" % [chap, eid, metal.to_html(false)]
	if _medallion_cache.has(key):
		return _medallion_cache[key] as ImageTexture

	var w := 128
	var h := 152
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var accent_hex := String(entry.get("accent_hex", "#7a522a"))
	var base_c := Color.html(accent_hex) if Color.html_is_valid(accent_hex) else Color.html("#7a522a")
	var bg_top := base_c.darkened(0.45)
	var bg_bot := base_c.darkened(0.68)
	var meta: Dictionary = entry.get("meta", {})

	if chap == WorldCodexModel.CHAPTER_BIOMES:
		var sky_hex := String(meta.get("sky_tint", "#7aaed6"))
		var lit_hex := String(meta.get("light_tint", "#f0dec0"))
		bg_top = Color.html(sky_hex) if Color.html_is_valid(sky_hex) else base_c
		bg_bot = Color.html(lit_hex).darkened(0.28) if Color.html_is_valid(lit_hex) else base_c.darkened(0.4)
		if bool(meta.get("surface_precipitation_blocked", false)):
			bg_top = Color.html("#1a2630")
			bg_bot = Color.html("#2d4e48")

	var seed_h := RealmRng.hash_string(eid)
	for y in h:
		var ty := float(y) / float(h - 1)
		var col := bg_top.lerp(bg_bot, ty)
		for x in w:
			var border := x < 4 or x >= w - 4 or y < 4 or y >= h - 4
			var inner_rule := (x == 7 or x == w - 8 or y == 7 or y == h - 8) and x >= 7 and x <= w - 8 and y >= 7 and y <= h - 8
			if border:
				img.set_pixel(x, y, metal.darkened(0.15))
			elif inner_rule:
				img.set_pixel(x, y, metal.lightened(0.25))
			else:
				img.set_pixel(x, y, col)

	var glyph_c := _best_contrast_ink(bg_top.lerp(bg_bot, 0.5))
	var gold_c := Color.html("#e8c468")
	if chap == WorldCodexModel.CHAPTER_BIOMES:
		var hill_col := bg_bot.darkened(0.38)
		var is_sub := bool(meta.get("surface_precipitation_blocked", false))
		if is_sub:
			# Stalactite vault ceiling + subterranean crystal glow motes!
			var ceil_col := Color.html("#11171c")
			for x in range(9, w - 9):
				var drop := 18 + int(abs(sin(float(x) * 0.16 + 1.0)) * 26.0)
				for y in range(9, mini(drop, 56)):
					img.set_pixel(x, y, ceil_col)
			for gx in [28, 52, 76, 98]:
				for dy in range(-3, 4):
					for dx in range(-3, 4):
						if dx * dx + dy * dy <= 9:
							img.set_pixel(gx + dx, 68 + (gx % 15) + dy, Color.html("#7ae0e8"))
		for x in range(9, w - 9):
			var hill_y := 88 + int(round(sin(float(x) * 0.07 + float(seed_h & 63)) * 10.0))
			for y in range(clampi(hill_y, 20, 108), 112):
				img.set_pixel(x, y, hill_col)
		# Acoustic waveform bars (8 frequency bands reflecting BiomeSoundscapeSynth!)
		for bi in 8:
			var bx0 := 14 + bi * 13
			var amp := 8 + ((seed_h >> (bi * 4)) & 15) + 4
			for dx in 8:
				for dy in range(0, mini(amp, 26)):
					img.set_pixel(bx0 + dx, 138 - dy, gold_c)
	elif chap == WorldCodexModel.CHAPTER_ARCHITECTURE:
		var stone_c := Color.html("#e7dcc4")
		var shade_c := Color.html("#9c8d74")
		var roof_c := Color.html("#8e392a") if not bool(entry.get("dark", false)) else Color.html("#3c3642")
		# Twin keep battlements + central citadel spire
		for y in range(22, 64):
			var span := (y - 22) * 32 / 42
			for x in range(64 - span, 64 + span + 1):
				img.set_pixel(x, y, roof_c)
		for y in range(64, 128):
			for x in range(26, 102):
				var is_door := (x >= 53 and x <= 75 and y >= 94)
				var is_win := ((x >= 35 and x <= 44) or (x >= 84 and x <= 93)) and (y >= 72 and y <= 90)
				if is_door or is_win:
					img.set_pixel(x, y, Color.html("#221b16"))
				else:
					img.set_pixel(x, y, stone_c if (x + y) % 7 != 0 else shade_c)
		for x in range(22, 106):
			for y in range(128, 136):
				img.set_pixel(x, y, gold_c)
	else:
		var cx := 64
		var cy := 76
		for y in range(20, 132):
			for x in range(16, 112):
				var dx := x - cx
				var dy := y - cy
				var r2 := dx * dx + dy * dy
				if r2 >= 1350 and r2 <= 1650:
					img.set_pixel(x, y, gold_c)
				elif (absi(dx) <= 4 and absi(dy) <= 36) or (absi(dy) <= 4 and absi(dx) <= 36):
					img.set_pixel(x, y, glyph_c)
				elif absi(absi(dx) - absi(dy)) <= 3 and r2 <= 780:
					img.set_pixel(x, y, gold_c)

	var tex := ImageTexture.create_from_image(img)
	_medallion_cache[key] = tex
	return tex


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
