extends SceneTree
## Windowed Vulkan Forward+ Showcase Capture (1600 x 900) for the In-Game Illustrated World Codex
## & Living Compendium (`game/ui/codex/`).
##
## Renders into:
##   game/ui/codex/tests/results/world_codex_showcase.png
##
## Composition:
##   - Main Interactive Folio (`hearthfolk` skin, 1010 x 818): Live `WorldCodexScreen` open to
##     Chapter IV: Sovereign Heraldry & Realms with crisp 2D `HeraldryGenerator` heater shield,
##     official medieval blazon, 6-chapter tabs, search bar, filter pills & discovery mastery bars.
##   - Top-Right Live Inset (`imperial` skin, 550 x 402): Live `WorldCodexScreen` on Chapter I:
##     132-Structure Architecture (`M3..M12`) with discovery progress bar, rollout telemetry & Citadel folio.
##   - Bottom-Right Live Inset (`dark` skin, 550 x 404): Live `WorldCodexScreen` on Chapter II:
##     37-Biome Climate & Soundscape (`Underdeep Caverns`) with climate/acoustic medallion & mastery bar.
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://ui/codex/tools/capture_world_codex.gd

const CAP_W := 1600
const CAP_H := 900
const WORLD_SEED := 424242


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://ui/codex/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	await process_frame
	print("=== REALMGDX ILLUSTRATED WORLD CODEX FORWARD+ SHOWCASE (1600x900) ===")

	# 1. Boot live C++ Chronicle (Shattered Provinces, 3 years of history) & aggregate all 6 chapters!
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), 77, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	})
	ch.call(&"advance_days", 10)
	ch.call(&"run_years", 3)

	var atlas := FactionTerritoryAtlas.new()
	atlas.sync_from_chronicle(ch)
	var model := WorldCodexModel.new(WORLD_SEED, ch, false)
	model.rebuild_index(ch, "", atlas)
	model.register_slot(0)
	model.register_slot(1)

	# 2. Seed rich realistic exploration discoveries for Slot 0 across all 6 chapters
	_seed_showcase_discoveries(model)

	var her_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_HERALDRY)
	var hero_realm_id := her_ids[0] if not her_ids.is_empty() else ""
	# Prefer a landed realm with an iconic division & charge for the centerpiece folio
	for hid: String in her_ids:
		var he := model.get_entry(hid)
		var hm: Dictionary = he.get("meta", {})
		if int(hm.get("town_count", 0)) >= 2 and String(hm.get("division", "plain")) != "plain":
			hero_realm_id = hid
			break
	if hero_realm_id != "":
		model.discover_entry(0, hero_realm_id, "royal_herald", 310)
		model.bookmark_entry(0, hero_realm_id, true, "", 311)

	# 3. Compose 1600x900 SubViewport showcase with all 3 live UiSkin WorldCodexScreen panels
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)

	var bg := ColorRect.new()
	bg.color = Color.html("#130e0a")
	bg.size = Vector2(CAP_W, CAP_H)
	svp.add_child(bg)

	var font_title: Font = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var stats := model.get_stats()
	var comp0 := model.get_completion_summary(0)

	# Top Museum Masthead Strip
	var top_bar := _flat_strip(Color.html("#1e1610"), Color.html("#cfa048"), 12, 6, 1)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(CAP_W, 42)
	svp.add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(thb)
	thb.add_child(_lbl("REALMGDX — ILLUSTRATED WORLD CODEX & LIVING COMPENDIUM", 16, Color.html("#fce8be"), font_title))
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(spc)
	thb.add_child(_lbl(
		"%d Live Entries · 132 Structures (M3–M12) · 37 Biomes · %d Fauna/Bestiary · %d Live Realms · 7 M9 Schools · 88 POIs" % [
			model.total_entry_count(),
			int(stats.get("wildlife_total", 0)),
			int(stats.get("heraldry_realms_count", 0)),
		],
		11, Color.html("#dac9a8"), font_label
	))

	# ---- MAIN LEFT PANEL: Live Interactive WorldCodexScreen (Hearthfolk Skin -> Sovereign Heraldry) ----
	var main_pos := Vector2(12, 50)
	var main_size := Vector2(968, 818)
	_add_gold_frame(svp, main_pos, main_size, Color.html("#c89a48"))

	var main_codex := WorldCodexScreen.new(model, 0, "hearthfolk", false)
	main_codex.set_anchors_preset(Control.PRESET_TOP_LEFT)
	main_codex.position = main_pos
	main_codex.size = main_size
	svp.add_child(main_codex)
	main_codex.apply_skin("hearthfolk", 0.84, 900)
	main_codex.select_chapter(WorldCodexModel.CHAPTER_HERALDRY)
	if hero_realm_id != "":
		main_codex.select_entry(hero_realm_id)

	# ---- TOP-RIGHT INSET: Live WorldCodexScreen (Imperial Skin -> 132-Structure Architecture M3..M12) ----
	var arch_pos := Vector2(992, 50)
	var arch_size := Vector2(596, 402)
	_add_gold_frame(svp, arch_pos, arch_size, Color.html("#c4a052"))

	var arch_inset := WorldCodexScreen.new(model, 0, "imperial", true)
	arch_inset.set_anchors_preset(Control.PRESET_TOP_LEFT)
	arch_inset.position = arch_pos
	arch_inset.size = arch_size
	svp.add_child(arch_inset)
	arch_inset.apply_skin("imperial", 0.80, 900)
	arch_inset.select_chapter(WorldCodexModel.CHAPTER_ARCHITECTURE)
	arch_inset.select_entry("arch:citadel")

	# ---- BOTTOM-RIGHT INSET: Live WorldCodexScreen (Dark Skin -> 37-Biome Climate & Soundscape) ----
	var bio_pos := Vector2(992, 464)
	var bio_size := Vector2(596, 404)
	_add_gold_frame(svp, bio_pos, bio_size, Color.html("#947c56"))

	var bio_inset := WorldCodexScreen.new(model, 0, "dark", true)
	bio_inset.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bio_inset.position = bio_pos
	bio_inset.size = bio_size
	svp.add_child(bio_inset)
	bio_inset.apply_skin("dark", 0.80, 900)
	bio_inset.select_chapter(WorldCodexModel.CHAPTER_BIOMES)
	bio_inset.select_entry("biome:underdeep")

	# Bottom Audit Footer Strip
	var ftr := _flat_strip(Color.html("#1a140f"), Color.html("#6b5535"), 12, 4, 1)
	ftr.position = Vector2(0, CAP_H - 26)
	ftr.size = Vector2(CAP_W, 26)
	svp.add_child(ftr)
	var fhb := HBoxContainer.new()
	fhb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(fhb)
	fhb.add_child(_lbl(
		"LIVE UISKIN FOLIOS: HEARTHFOLK (SOVEREIGN HERALDRY) · IMPERIAL (132 STRUCTURES · M3–M12) · DARK (37 BIOMES · WEATHER & SOUNDSCAPE) · SLOT 0 DISCOVERY: %d/%d (%.1f%%)" % [
			int(comp0["discovered_total"]), int(comp0["total_entries"]), float(comp0["completion_pct"]),
		],
		10, Color.html("#d0c2a8"), font_label
	))

	for _f in 12:
		await process_frame

	var out_img := svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("world_codex_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)

	main_codex.teardown()
	arch_inset.teardown()
	bio_inset.teardown()
	svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _seed_showcase_discoveries(model: WorldCodexModel) -> void:
	# Architecture: discover 58 / 132 (including Citadel, Cathedral, Grand Library, Observatory, Bastion)
	var arch_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_ARCHITECTURE)
	for i in arch_ids.size():
		if i % 2 == 0 or arch_ids[i] in ["arch:citadel", "arch:cathedral", "arch:temple_citadel", "arch:observatory"]:
			model.discover_entry(0, arch_ids[i], "survey_expedition", 100 + i)
	model.bookmark_entry(0, "arch:citadel", true, "", 250)
	model.bookmark_entry(0, "arch:cathedral", true, "", 251)

	# Biomes: discover 24 / 37 (including Underdeep, Alpine, Desert Dunes, Temperates)
	var bio_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_BIOMES)
	for i in bio_ids.size():
		if i < 23 or bio_ids[i] == "biome:underdeep":
			model.discover_entry(0, bio_ids[i], "cartographer_log", 150 + i)
	model.bookmark_entry(0, "biome:underdeep", true, "", 260)

	# Wildlife & Bestiary: discover 74 / 203
	var wild_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_WILDLIFE)
	for i in mini(74, wild_ids.size()):
		model.discover_entry(0, wild_ids[i], "ranger_notes", 180 + i)

	# Sovereign Heraldry: discover top 7 live Chronicle realms
	var her_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_HERALDRY)
	for i in mini(7, her_ids.size()):
		model.discover_entry(0, her_ids[i], "herald_roll", 200 + i)

	# Arcana & Alchemy: discover 22 / 38 (all 7 schools + 7 forms + 8 reagents/formulas)
	var arc_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_ARCANA)
	for i in mini(22, arc_ids.size()):
		model.discover_entry(0, arc_ids[i], "academy_treatise", 220 + i)

	# Landmarks & POIs: discover 40 / 88 (including all 5 backlog POIs)
	var poi_ids := model.get_chapter_entry_ids(WorldCodexModel.CHAPTER_LANDMARKS)
	for i in mini(36, poi_ids.size()):
		model.discover_entry(0, poi_ids[i], "wayfarer_map", 260 + i)
	for bpoi: StringName in BacklogPoisBuilder.ALL_POIS:
		model.discover_entry(0, "poi:" + String(bpoi), "backlog_survey", 300)


static func _add_gold_frame(parent: Node, pos: Vector2, sz: Vector2, col: Color) -> void:
	var cr := ColorRect.new()
	cr.color = col
	cr.position = pos - Vector2(1, 1)
	cr.size = sz + Vector2(2, 2)
	parent.add_child(cr)


static func _flat_strip(bg: Color, border: Color, pad_x: int, pad_y: int, bw: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_bottom = bw
	sb.border_width_top = bw
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override("panel", sb)
	return pc


static func _lbl(text_val: String, sz: int, col: Color, font_res: Font) -> Label:
	var l := Label.new()
	l.text = text_val
	if font_res != null:
		l.add_theme_font_override("font", font_res)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l
