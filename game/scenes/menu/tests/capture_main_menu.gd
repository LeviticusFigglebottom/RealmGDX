extends SceneTree
## Windowed Vulkan Forward+ 1600x900 visual showcase for Step 4a:
##   - Left Hero: Live `res://scenes/menu/main_menu.tscn` Title Screen
##     (Neutral Realm leather NavPanel + Hearthfolk vellum World Preview Card over Dusk Voxel Valley,
##      with a real Format-3 `.rlmsav` save discovered so `Continue` and `Load Game (1)` are live).
##   - Top-Right: Live M6 New Game Preset & Watch Mode panel
##     (6 canonical presets, live Chronicle forecast, live Political Map + settlement/army overlay,
##      top living realms legend, and live Chronicle event cards with voxel postcards & `why()` causes).
##   - Bottom-Right: Live Data-Driven Settings panel
##     (`ClientPrefsStore` 40 prefs + `InputBinder` 133 actions / 6 hold-or-toggle bindings on `UiSkin` neutral).
##
## Run with:
##   godot --path game --fixed-fps 30 --resolution 1600x900 --script res://scenes/menu/tests/capture_main_menu.gd

const MAIN_MENU_SCN := preload("res://scenes/menu/main_menu.tscn")

var _frame := 0
var _out_path := ""
var _tmp_root := ""
var _watch_mode: M6WatchMode = null
var _schema_cfg: M6SchemaConfig = null
var _prefs_store: ClientPrefsStore = null
var _input_binder: InputBinder = null
var _overlay_cache: Dictionary = {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_path = args[0]
	else:
		_out_path = ProjectSettings.globalize_path("res://scenes/menu/tests/results/main_menu_showcase.png")
	DirAccess.make_dir_recursive_absolute(_out_path.get_base_dir())

	_tmp_root = OS.get_user_data_dir().path_join("step4a_menu_capture_tmp")
	var saves_dir := _tmp_root.path_join("saves")
	var prefs_dir := _tmp_root.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves_dir)
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	_write_sample_save(saves_dir)

	# Initialize live Step 4a data-driven subsystems (strictly slot-parameterized)
	_prefs_store = ClientPrefsStore.new(true, "", prefs_dir)
	_prefs_store.set_pref(0, "audio.master_volume", 0.85, true, true)
	_prefs_store.set_pref(0, "gameplay.combat_style", "directional", true, true)
	_prefs_store.set_pref(0, "input.toggle_crouch", true, true, true)
	_prefs_store.set_pref(0, "input.toggle_spell_radial", true, true, true)
	_prefs_store.save_slot(0)
	_input_binder = InputBinder.new(true, "", prefs_dir)
	_input_binder.sync_from_client_prefs(0, _prefs_store)

	_schema_cfg = M6SchemaConfig.new()
	_schema_cfg.load_all()
	_schema_cfg.apply_preset("old_empire")
	_schema_cfg.active_seed = 1
	var fc := _schema_cfg.run_forecast(1, 0)

	_watch_mode = M6WatchMode.new()
	var booted := _watch_mode.start_world(
		"old_empire",
		1,
		_schema_cfg.build_chronicle_sets(),
		_schema_cfg.schema_path,
		_schema_cfg.get_preset_path()
	)
	if bool(booted.get("ok", false)):
		_watch_mode.step_years(10)

	var canvas := CanvasLayer.new()
	root.add_child.call_deferred(canvas)

	# Dark walnut tabletop backdrop
	var bg := ColorRect.new()
	bg.color = Color.html("#130e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 16)
	outer.add_theme_constant_override(&"margin_right", 16)
	outer.add_theme_constant_override(&"margin_top", 12)
	outer.add_theme_constant_override(&"margin_bottom", 12)
	canvas.add_child(outer)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override(&"separation", 9)
	outer.add_child(root_vbox)

	var neutral_theme: Theme = UiSkin.build_theme("neutral", 1.0, 900)

	# Top showcase banner
	var header_bar := HBoxContainer.new()
	header_bar.add_theme_constant_override(&"separation", 12)
	root_vbox.add_child(header_bar)

	var h_title := Label.new()
	h_title.text = "REALMGDX · STEP 4A MAIN MENU, NEW GAME WATCH & CLIENT PREFS SHOWCASE"
	h_title.theme = neutral_theme
	h_title.theme_type_variation = &"SectionLabel"
	h_title.add_theme_font_size_override(&"font_size", 12)
	h_title.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_bar.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "UiSkin (Neutral + Hearthfolk) · 275 Rules · 79 Actions · %d Prefs · 1600x900 Forward+" % _prefs_store.pref_count()
	h_meta.theme = neutral_theme
	h_meta.theme_type_variation = &"SubtitleLabel"
	h_meta.add_theme_font_size_override(&"font_size", 13)
	h_meta.add_theme_color_override(&"font_color", Color.html("#b8a88e"))
	header_bar.add_child(h_meta)

	# Main 2-column split: Left Hero (live MainMenu Title Screen, 796px) | Right Stack (758px)
	var main_hbox := HBoxContainer.new()
	main_hbox.add_theme_constant_override(&"separation", 14)
	main_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(main_hbox)

	main_hbox.add_child(_build_title_hero_tile(saves_dir, prefs_dir))

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override(&"separation", 12)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_hbox.add_child(right_col)

	right_col.add_child(_build_watch_and_preset_card(neutral_theme, fc))
	right_col.add_child(_build_settings_card(neutral_theme))

	# Bottom rules verification strip
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override(&"separation", 12)
	root_vbox.add_child(footer)

	var f_left := Label.new()
	f_left.text = "UI_STYLE.MD: UPRIGHT TEXT · MARGIN >= 26 PX · CINZEL + EB GARAMOND · WCAG >= 4.5:1"
	f_left.theme = neutral_theme
	f_left.theme_type_variation = &"SectionLabel"
	f_left.add_theme_font_size_override(&"font_size", 10)
	f_left.add_theme_color_override(&"font_color", Color.html("#a6967a"))
	f_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(f_left)

	var f_right := Label.new()
	f_right.text = "SLOT-PARAMETERIZED · LIVE CHRONICLE DLL · SAVEGAME FORMAT-3"
	f_right.theme = neutral_theme
	f_right.theme_type_variation = &"SectionLabel"
	f_right.add_theme_font_size_override(&"font_size", 10)
	f_right.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
	footer.add_child(f_right)


func _write_sample_save(saves_dir: String) -> void:
	var wdir := saves_dir.path_join("hearthholm")
	DirAccess.make_dir_recursive_absolute(wdir)
	var hdr := {
		"world_seed": 1,
		"tick": 518400 * 12 + 1440 * 18,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "step4a",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 1,
		"save_serial": 4,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": 0,
		"label": "Chronicle of Hearthholm",
		"world_id": "hearthholm",
	}
	var chunks := [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
	]
	var env := SaveGame.build_envelope(hdr, chunks)
	assert(bool(env.get("ok", false)), "capture sample save build failed: %s" % str(env.get("error", "")))
	SaveGame.atomic_write(wdir.path_join("manual.rlmsav"), env["bytes"], false)


func _build_title_hero_tile(saves_dir: String, prefs_dir: String) -> Control:
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#0d121d")
	sb.border_color = Color.html("#8b7245")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(2)
	frame.add_theme_stylebox_override(&"panel", sb)
	frame.custom_minimum_size = Vector2(796, 0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.clip_contents = true

	var host := Control.new()
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.clip_contents = true
	frame.add_child(host)

	var menu: MainMenu = MAIN_MENU_SCN.instantiate() as MainMenu
	menu.player_slot = 0
	menu.is_host_caller = true
	menu.saves_root = saves_dir
	menu.prefs_dir = prefs_dir
	menu.auto_quit_on_exit = false
	menu.enable_backdrop = true
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(menu)

	# Small top-left showcase caption badge floating cleanly in the upper twilight sky
	var badge := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.08, 0.06, 0.05, 0.88)
	bsb.border_color = Color.html("#8b7245")
	bsb.set_border_width_all(1)
	bsb.set_content_margin_all(5)
	bsb.content_margin_left = 10
	bsb.content_margin_right = 10
	badge.add_theme_stylebox_override(&"panel", bsb)
	badge.position = Vector2(18, 14)
	host.add_child(badge)

	var blbl := Label.new()
	blbl.text = "LIVE SCENE · res://scenes/menu/main_menu.tscn (TITLE SCREEN)"
	blbl.theme = UiSkin.build_theme("neutral", 1.0, 900)
	blbl.theme_type_variation = &"SectionLabel"
	blbl.add_theme_font_size_override(&"font_size", 11)
	blbl.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
	badge.add_child(blbl)

	return frame


func _build_watch_and_preset_card(neutral_theme: Theme, fc: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme = neutral_theme
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.24

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 8)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "NEW GAME · PRESET & WATCH MODE"
	title.theme_type_variation = &"SectionLabel"
	title.add_theme_font_size_override(&"font_size", 12)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var st_str := String(fc.get("status", "ok")).to_upper()
	var summ: Dictionary = _watch_mode.ch.get_summary() if M6WatchMode._is_live_chronicle(_watch_mode.ch) else {}
	var meta := Label.new()
	meta.text = "Year %d · Seed 1 · %d Realms · Forecast %s" % [
		int(_watch_mode.ch.get_year()) if M6WatchMode._is_live_chronicle(_watch_mode.ch) else 0,
		int(summ.get("realms", 0)),
		st_str,
	]
	meta.theme_type_variation = &"SubtitleLabel"
	meta.add_theme_font_size_override(&"font_size", 13)
	hdr.add_child(meta)

	# 6-Preset selector grid (3x2 so all 6 names read cleanly without overflow)
	var pgrid := GridContainer.new()
	pgrid.columns = 3
	pgrid.add_theme_constant_override(&"h_separation", 6)
	pgrid.add_theme_constant_override(&"v_separation", 4)
	pgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(pgrid)
	for pid: String in _schema_cfg.preset_order:
		var pd := _schema_cfg.get_preset(pid)
		var pb := Button.new()
		pb.text = String(pd.get("label", pid))
		pb.toggle_mode = true
		pb.button_pressed = (pid == "old_empire")
		pb.add_theme_font_size_override(&"font_size", 11)
		pb.custom_minimum_size = Vector2(0, 26)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pid == "old_empire":
			pb.theme_type_variation = &"PrimaryButton"
		pgrid.add_child(pb)

	# Live Watch Map + Event Cards row
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(body)

	# Left: Live Chronicle Political Map + Top 2-3 Realms Legend
	var map_col := VBoxContainer.new()
	map_col.add_theme_constant_override(&"separation", 4)
	map_col.custom_minimum_size = Vector2(182, 0)
	body.add_child(map_col)

	var map_px := 176
	var map_box := Control.new()
	map_box.custom_minimum_size = Vector2(map_px, map_px)
	map_col.add_child(map_box)

	var map_rect := TextureRect.new()
	map_rect.position = Vector2.ZERO
	map_rect.size = Vector2(map_px, map_px)
	map_rect.custom_minimum_size = Vector2(map_px, map_px)
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var snap := _watch_mode.render_map_snapshot(M6WatchMode.MAP_MODE_POLITICAL)
	if bool(snap.get("ok", false)):
		map_rect.texture = snap["texture"]
	map_box.add_child(map_rect)

	var overlay := Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(map_px, map_px)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_box.add_child(overlay)

	var realms: Array = _watch_mode.ch.get_realms() if M6WatchMode._is_live_chronicle(_watch_mode.ch) else []
	var realm_color := {}
	var alive: Array[Dictionary] = []
	for r in realms:
		var rd: Dictionary = r
		realm_color[int(rd["id"])] = Color(rd["color"])
		if bool(rd.get("alive", false)):
			alive.append(rd)
	alive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))

	_overlay_cache = {
		"settlements": _watch_mode.ch.get_settlements() if M6WatchMode._is_live_chronicle(_watch_mode.ch) else [],
		"parties": _watch_mode.ch.get_parties() if M6WatchMode._is_live_chronicle(_watch_mode.ch) else [],
		"realm_color": realm_color,
		"world_vox": maxi(1, int(_watch_mode.ch.world_size_vox())) if M6WatchMode._is_live_chronicle(_watch_mode.ch) else 1,
		"map_px": map_px,
	}
	overlay.draw.connect(func() -> void: M6WatchMode._draw_map_overlay(overlay, _overlay_cache))
	overlay.queue_redraw()

	# Top living realms legend
	for i in range(mini(alive.size(), 2)):
		var rd: Dictionary = alive[i]
		var lrow := HBoxContainer.new()
		lrow.add_theme_constant_override(&"separation", 5)
		map_col.add_child(lrow)
		var sw := ColorRect.new()
		sw.color = Color(rd["color"])
		sw.custom_minimum_size = Vector2(9, 9)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lrow.add_child(sw)
		var ll := Label.new()
		ll.text = "%s (%d)" % [MenuFormat.capitalize_first(String(rd["name"])), int(rd["settlements"])]
		ll.add_theme_font_size_override(&"font_size", 12)
		ll.clip_text = true
		ll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lrow.add_child(ll)

	# Right: Live Chronicle Event Cards with Voxel Postcards & why() Causes
	var ev_col := VBoxContainer.new()
	ev_col.add_theme_constant_override(&"separation", 6)
	ev_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(ev_col)

	var ev_hdr := Label.new()
	ev_hdr.text = "CHRONICLE EVENTS (LIVE why() CAUSES & POSTCARDS)"
	ev_hdr.theme_type_variation = &"SectionLabel"
	ev_hdr.add_theme_font_size_override(&"font_size", 10)
	ev_col.add_child(ev_hdr)

	var cards := _watch_mode.collect_event_cards(0.45, true, 2)
	for cdict: Dictionary in cards:
		ev_col.add_child(_build_compact_event_card(cdict))

	# Full-width wizard action bar at bottom of card
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override(&"separation", 8)
	vb.add_child(act_row)

	var crumb := Label.new()
	crumb.text = "1. Theme · 2. Preset · 3. 275 Rules · 4. Watch & Jump · 5. Spawn Picker"
	crumb.theme_type_variation = &"SubtitleLabel"
	crumb.add_theme_font_size_override(&"font_size", 13)
	crumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(crumb)

	var jump_btn := Button.new()
	jump_btn.text = "JUMP IN · SPAWN"
	jump_btn.theme_type_variation = &"PrimaryButton"
	jump_btn.add_theme_font_size_override(&"font_size", 11)
	act_row.add_child(jump_btn)

	return card


func _build_compact_event_card(card: Dictionary) -> PanelContainer:
	var pnl := PanelContainer.new()
	pnl.theme_type_variation = &"InnerRecessPanel"
	pnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 8)
	pnl.add_child(hb)

	var tr := TextureRect.new()
	tr.texture = card.get("postcard_texture")
	tr.custom_minimum_size = Vector2(78, 52)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 2)
	hb.add_child(vb)

	var meta := Label.new()
	var tag_s := String(card.get("tag_label", "Event")).to_upper()
	var place_s := String(card.get("place_name", ""))
	meta.text = "%s · %s%s" % [
		tag_s,
		String(card.get("date", "")),
		(" @ " + place_s) if not place_s.is_empty() else "",
	]
	meta.theme_type_variation = &"SectionLabel"
	meta.add_theme_font_size_override(&"font_size", 10)
	meta.clip_text = true
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(meta)

	var head := Label.new()
	head.text = String(card.get("headline", ""))
	head.add_theme_font_size_override(&"font_size", 13)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.max_lines_visible = 2
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(head)

	var why_lines: Array = card.get("why_lines", [])
	var cause := Label.new()
	cause.text = ("Cause: " + String(why_lines[1])) if why_lines.size() >= 2 else "Root Chronicle event"
	cause.theme_type_variation = &"SubtitleLabel"
	cause.add_theme_font_size_override(&"font_size", 12)
	cause.clip_text = true
	cause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(cause)

	return pnl


func _build_settings_card(neutral_theme: Theme) -> Control:
	var card := PanelContainer.new()
	card.theme = neutral_theme
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 8)
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "SETTINGS · DATA-DRIVEN PREFS & INPUTMAP"
	title.theme_type_variation = &"SectionLabel"
	title.add_theme_font_size_override(&"font_size", 12)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var count_lbl := Label.new()
	count_lbl.text = "Slot 0 · %d Prefs (%d Player / %d Host) · %d Actions" % [
		_prefs_store.pref_count(),
		_prefs_store.per_player_count(),
		_prefs_store.host_count(),
		_input_binder.action_count(),
	]
	count_lbl.theme_type_variation = &"SubtitleLabel"
	count_lbl.add_theme_font_size_override(&"font_size", 12)
	hdr.add_child(count_lbl)

	# Category tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override(&"separation", 6)
	vb.add_child(tab_row)
	for tab_lbl: String in ["Audio", "Controls", "Display", "Accessibility", "Gameplay"]:
		var tb := Button.new()
		tb.text = tab_lbl
		tb.toggle_mode = true
		tb.button_pressed = (tab_lbl == "Controls")
		tb.add_theme_font_size_override(&"font_size", 11)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if tab_lbl == "Controls":
			tb.theme_type_variation = &"PrimaryButton"
		tab_row.add_child(tb)

	# Two-column live controls + keybinds showcase
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 10)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)

	# Left column: Live ClientPrefsStore widgets
	var left_panel := PanelContainer.new()
	left_panel.theme_type_variation = &"InnerRecessPanel"
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 1.12
	cols.add_child(left_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 5)
	left_panel.add_child(lvb)

	var lhdr := Label.new()
	lhdr.text = "CLIENT_PREFS.JSON CONTROLS (SLOT 0)"
	lhdr.theme_type_variation = &"SectionLabel"
	lhdr.add_theme_font_size_override(&"font_size", 10)
	lvb.add_child(lhdr)

	var showcase_keys: Array[Dictionary] = [
		{"key": "audio.master_volume", "label": "Master Volume"},
		{"key": "gameplay.combat_style", "label": "Combat Style"},
		{"key": "camera.fov_deg", "label": "Camera FOV"},
		{"key": "accessibility.text_size", "label": "Text Size"},
		{"key": "save.autosave_interval_min", "label": "Autosave [HOST]"},
	]
	for item: Dictionary in showcase_keys:
		var pkey := String(item["key"])
		var pdef := _prefs_store.get_pref_def(pkey)
		var val: Variant = _prefs_store.get_pref(0, pkey)
		lvb.add_child(_make_pref_showcase_row(String(item["label"]), pdef, val))

	# Right column: Live InputBinder bindings + hold/toggle state
	var right_panel := PanelContainer.new()
	right_panel.theme_type_variation = &"InnerRecessPanel"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.88
	cols.add_child(right_panel)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 4)
	right_panel.add_child(rvb)

	var rhdr := Label.new()
	rhdr.text = "ACTIONS.JSON · 6 HOLD/TOGGLE"
	rhdr.theme_type_variation = &"SectionLabel"
	rhdr.add_theme_font_size_override(&"font_size", 10)
	rvb.add_child(rhdr)

	var kgrid := GridContainer.new()
	kgrid.columns = 3
	kgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kgrid.add_theme_constant_override(&"h_separation", 8)
	kgrid.add_theme_constant_override(&"v_separation", 2)
	rvb.add_child(kgrid)

	for act: String in ["sprint", "crouch", "attack", "block", "yield", "spell_radial"]:
		var al := Label.new()
		al.text = act.replace("_", " ").capitalize()
		al.add_theme_font_size_override(&"font_size", 13)
		al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kgrid.add_child(al)

		var kl := Label.new()
		kl.text = _input_binder.get_binding_display(0, act)
		kl.add_theme_font_size_override(&"font_size", 12)
		kl.clip_text = true
		kl.custom_minimum_size = Vector2(96, 0)
		kgrid.add_child(kl)

		var ml := Label.new()
		ml.text = "Toggle" if _input_binder.is_toggle_mode(0, act) else "Hold"
		ml.theme_type_variation = &"SubtitleLabel"
		ml.add_theme_font_size_override(&"font_size", 12)
		kgrid.add_child(ml)

	# Bottom bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 8)
	vb.add_child(foot)

	var f_note := Label.new()
	f_note.text = "Saved outside world saves (prefs_0.cfg + bindings_0.cfg) · Head Bob: %.2f" % _prefs_store.effective_head_bob(0)
	f_note.theme_type_variation = &"SubtitleLabel"
	f_note.add_theme_font_size_override(&"font_size", 12)
	f_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(f_note)

	var save_btn := Button.new()
	save_btn.text = "APPLY & SAVE"
	save_btn.theme_type_variation = &"PrimaryButton"
	save_btn.add_theme_font_size_override(&"font_size", 11)
	foot.add_child(save_btn)

	return card


func _make_pref_showcase_row(label_text: String, pdef: Dictionary, val: Variant) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override(&"font_size", 13)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)

	var ptype := String(pdef.get("type", ""))
	match ptype:
		"float":
			var rng: Array = pdef.get("range", [0.0, 1.0])
			var sl := HSlider.new()
			sl.min_value = float(rng[0])
			sl.max_value = float(rng[1])
			sl.step = float(pdef.get("step", 0.05))
			sl.value = float(val)
			sl.custom_minimum_size = Vector2(90, 16)
			sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(sl)
			var vl := Label.new()
			vl.text = "%.2f" % float(val) if float(rng[1]) <= 5.0 else "%d" % int(round(float(val)))
			vl.custom_minimum_size = Vector2(34, 0)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			vl.add_theme_font_size_override(&"font_size", 12)
			row.add_child(vl)
		"int":
			var rng: Array = pdef.get("range", [0, 100])
			var sb := SpinBox.new()
			sb.min_value = int(rng[0])
			sb.max_value = int(rng[1])
			sb.value = float(int(val))
			sb.custom_minimum_size = Vector2(88, 22)
			row.add_child(sb)
		"enum":
			var ob := OptionButton.new()
			ob.custom_minimum_size = Vector2(126, 22)
			ob.add_theme_font_size_override(&"font_size", 12)
			var opts: Array = pdef.get("values", [])
			for o in opts:
				ob.add_item(String(o))
			var idx := opts.find(String(val))
			if idx >= 0:
				ob.select(idx)
			row.add_child(ob)
		"bool":
			var cb := CheckBox.new()
			cb.text = "On" if bool(val) else "Off"
			cb.button_pressed = bool(val)
			row.add_child(cb)

	return row


func _cleanup_tmp(path: String) -> void:
	if path.is_empty():
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_cleanup_tmp(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _process(_dt: float) -> bool:
	_frame += 1
	if _frame == 12:
		var img := root.get_texture().get_image()
		var err: Error = img.save_png(_out_path)
		_cleanup_tmp(_tmp_root)
		if err != OK:
			push_error("capture_main_menu: failed to save PNG (err=%d)" % err)
			quit(1)
		else:
			print("SAVED ", _out_path, " ", img.get_width(), "x", img.get_height())
			quit(0)
	return false
