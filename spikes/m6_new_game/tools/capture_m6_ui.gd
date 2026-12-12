extends SceneTree
## Windowed Forward+ UI Captures for M6 Track 1 (1600 x 900).
## Run windowed (NOT --headless):
##   godot --path spikes/m6_new_game --fixed-fps 30 --script res://tools/capture_m6_ui.gd
## Outputs:
##   spikes/m6_new_game/results/m6_new_game_and_watch.png (1600x900)
##   spikes/m6_new_game/results/m6_spawn_picker.png       (1600x900)

const _Fmt = preload("res://core/chronicle_format.gd")
const _SchemaConfig = preload("res://new_game/schema_config.gd")
const _WatchMode = preload("res://new_game/watch_mode.gd")
const _SpawnPicker = preload("res://new_game/spawn_picker.gd")

const CAP_W := 1600
const CAP_H := 900


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists("Chronicle"):
		push_error("Chronicle GDExtension not loaded; run --headless --import first.")
		quit(1)
		return

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	await _capture_new_game_and_watch()
	await _capture_spawn_picker()

	print("M6 NEW GAME & WATCH UI CAPTURES: DONE")
	quit(0)


# ------------------------------------------------------------------ Capture 1: Schema New Game + Forecast + Live Watch Mode
func _capture_new_game_and_watch() -> void:
	# 1. Prepare live SchemaConfig with real overrides including an [EXPERIMENTAL] knob & live Chronicle Forecast!
	var cfg := _SchemaConfig.new()
	cfg.load_all()
	cfg.apply_preset("shattered_provinces")
	cfg.active_seed = 1
	cfg.set_knob("world.size", "custom")
	cfg.set_knob("world.size_km", 12.0)           # outside supported_range [2.0, 8.0] -> triggers [EXPERIMENTAL] + R04_massive_world!
	cfg.set_knob("sim.fire_response", "none")     # paired with fire_spread_in_towns=true -> triggers R02_town_inferno!
	cfg.set_knob("sim.town_fire_rate", 1.2)
	var fc := cfg.run_forecast(1, 0)

	# 2. Prepare live Watch Mode world (shattered_provinces @ Year 12 for vibrant multi-realm political map & war/plot cards!)
	var wm := _WatchMode.new()
	wm.start_world("shattered_provinces", 1)
	wm.step_years(12)

	# 3. Run real M6 3-Preset Story Comparison (old_empire vs dark_age vs free_cities, same seed 1, 40 years!)
	var cmp := _WatchMode.compare_presets(["old_empire", "dark_age", "free_cities"], 1, 40)

	# Render into native 1600x900 SubViewport (immune to OS DPI / taskbar clamping)
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color("#12161e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 14)
	margin.add_theme_constant_override(&"margin_right", 14)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override(&"separation", 8)
	margin.add_child(outer)

	# Top Title Bar
	var top_bar := _panel(Color("#1d2430"), Color("#546c8a"), 7)
	outer.add_child(top_bar)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 12)
	top_bar.add_child(top_hb)
	top_hb.add_child(_lbl("REALM M6 — SCHEMA-GENERATED NEW GAME, LIVE FORECAST & WATCH MODE", 17, Color("#f7e5be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	top_hb.add_child(_lbl("%d Schema Knobs  |  %d Presets  |  Live Chronicle DLL  |  %d-Preset Story Proof" % [
		cfg.knobs_ordered.size(), cfg.preset_order.size(), (cmp.get("worlds", []) as Array).size(),
	], 12, Color("#b8cbe0")))

	# Main Split: Left = Schema New Game + Forecast | Right = Watch Mode (Map + Event Cards)
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override(&"separation", 12)
	outer.add_child(split)

	var left_holder := VBoxContainer.new()
	left_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_holder.size_flags_stretch_ratio = 0.88
	split.add_child(left_holder)

	var ui_handle := cfg.build_ui(left_holder, {
		"default_tier": "all",
		"compact": true,
		"run_initial_forecast": false,
		"highlight_keys": [
			"world.size",
			"world.size_km",
			"world.landmass",
			"settlement.density",
			"politics.realm_structure",
			"politics.realm_count",
			"politics.war_frequency",
			"sim.fire_response",
			"sim.town_fire_rate",
			"magic.fire_spread_in_towns",
			"politics.succession_laws",
		],
	})
	cfg.display_forecast_in_ui(ui_handle, fc)

	var right_holder := VBoxContainer.new()
	right_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_holder.size_flags_stretch_ratio = 1.24
	split.add_child(right_holder)

	wm.build_watch_ui(right_holder, {}, {
		"map_size_px": 376,
		"max_cards": 5,
	})

	# Full-Width Bottom Strip: M6 3-Preset Story Comparison Bar (old_empire vs dark_age vs free_cities, 40y)
	outer.add_child(_WatchMode._build_comparison_strip(cmp))

	var img := await _grab_frame(svp)
	var out_path := "res://results/m6_new_game_and_watch.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path), " (", img.get_width(), "x", img.get_height(), ")")

	svp.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ Capture 2: Jump-In Spawn Picker (Slot 0 + Slot 1)
func _capture_spawn_picker() -> void:
	var wm := _WatchMode.new()
	wm.start_world("old_empire", 1)
	wm.step_years(40)
	var ch: Object = wm.ch

	var picker := _SpawnPicker.new()
	var roster := picker.inspect_settlements(ch)
	var st0: Dictionary = roster[0]
	var st1: Dictionary = roster[1]
	# Prefer a second settlement with contrasting food/unrest or biome so Slot 0 & Slot 1 show rich distinct origins!
	for d: Dictionary in roster:
		if int(d["id"]) != int(st0["id"]) and (float(d["food_security"]) < 0.65 or float(d["unrest"]) >= 0.30):
			st1 = d
			break
	if int(st1["id"]) == int(roster[1]["id"]):
		for d: Dictionary in roster:
			if int(d["id"]) != int(st0["id"]) and String(d["biome"]) != String(st0["biome"]):
				st1 = d
				break

	var g0 := picker.generate_backgrounds(ch, int(st0["id"]), 0)
	var g1 := picker.generate_backgrounds(ch, int(st1["id"]), 1)
	var bgs0: Array = g0["backgrounds"]
	var bgs1: Array = g1["backgrounds"]
	picker.join_world(ch, 0, int(st0["id"]), String((bgs0[0] as Dictionary)["id"]), true)
	picker.join_world(ch, 1, int(st1["id"]), String((bgs1[1] as Dictionary)["id"]), true)

	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color("#12161e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 14)
	margin.add_theme_constant_override(&"margin_right", 14)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override(&"separation", 8)
	margin.add_child(outer)

	# Top Bar
	var top_bar := _panel(Color("#1d2430"), Color("#546c8a"), 7)
	outer.add_child(top_bar)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 12)
	top_bar.add_child(top_hb)
	top_hb.add_child(_lbl("REALM M6 — JUMP-IN SPAWN PICKER & GENERATED CHARACTER BACKGROUNDS", 17, Color("#f7e5be")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	var summ: Dictionary = ch.get_summary()
	var active_slots := 0
	for pl in ch.players():
		if bool((pl as Dictionary).get("active", false)):
			active_slots += 1
	var pres_label := String(wm.active_preset_id).replace("_", " ").capitalize()
	top_hb.add_child(_lbl("%s (Seed %d)  |  Year %d  |  %d Settlements  |  %d Active Slots (MULTIPLAYER_READY)  |  %s" % [
		pres_label, int(ch.get_seed()), int(ch.get_year()), int(summ.get("settlements", 0)), active_slots, String(ch.state_hash()),
	], 11, Color("#b8cbe0")))

	# Main Spawn Picker UI (Roster + Slot 0 + Slot 1)
	picker.build_picker_ui(outer, ch, [0, 1], {
		"max_roster": 7,
		"max_bgs_per_slot": 4,
	})

	# Bottom 8-Good Live Market Comparison Strip for Slot 0 & Slot 1 Settlements
	var mkt_bar := _panel(Color("#1a202a"), Color("#4d6280"), 7)
	outer.add_child(mkt_bar)
	var mkt_hb := HBoxContainer.new()
	mkt_hb.add_theme_constant_override(&"separation", 14)
	mkt_bar.add_child(mkt_hb)
	mkt_hb.add_child(_build_price_strip(st0, "SLOT 0 MARKET — %s" % String(st0["name"]), Color("#82e0a5")))
	mkt_hb.add_child(_build_price_strip(st1, "SLOT 1 MARKET — %s" % String(st1["name"]), Color("#8ec4ff")))

	var img := await _grab_frame(svp)
	var out_path := "res://results/m6_spawn_picker.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path), " (", img.get_width(), "x", img.get_height(), ")")

	svp.queue_free()
	await process_frame
	await process_frame


static func _build_price_strip(dossier: Dictionary, title: String, title_col: Color) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 4)
	vb.add_child(_lbl(title + " (LIVE CHRONICLE 8-GOOD PRICES)", 11, title_col))
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 5)
	vb.add_child(row)
	for g in dossier.get("prices", []):
		var gd: Dictionary = g
		var cell := _panel(Color("#222a36"), Color("#3c4c63"), 4)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override(&"separation", 1)
		cell.add_child(cv)
		var band := String(gd.get("band", "fair"))
		cv.add_child(_lbl(String(gd.get("label", "")), 9, Color("#c2d0e2")))
		cv.add_child(_lbl("%.2f [%s]" % [float(gd.get("price", 0.0)), band.to_upper()], 10, _band_color(band)))
		row.add_child(cell)
	return vb


static func _band_color(band: String) -> Color:
	match band:
		"scarce": return Color("#ff7e75")
		"dear": return Color("#f7b254")
		"fair": return Color("#e6dcc6")
		"cheap": return Color("#7ae3a0")
		"glut": return Color("#7cc8ff")
		_: return Color("#e6dcc6")


func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


static func _panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _lbl(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
