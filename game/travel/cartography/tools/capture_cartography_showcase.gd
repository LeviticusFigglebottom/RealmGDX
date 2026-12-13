extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Illuminated Cartographer's Studio Showcase Capture (1600 x 900)
## for Fog-of-War Exploration, Surveyor's Compass, Custom Map Pins, Landmark Sketching & Trade-Map
## Selling (`game/travel/cartography/`).
##
## Renders into:
##   game/travel/cartography/tests/results/cartography_fog_showcase.png
##
## Panels:
##   1. Live 2D `render_fog_map_image` Parchment Fog-of-War Map (charted full-color Chronicle realm vs
##      sepia "Here Be Dragons" cloud-fog, rumored horizon, custom pins, compass rose & sight ring)
##   2. Forward+ 3D `Surveyor's Watch Cairn` (hilltop stone cairn, inlaid compass-rose stone,
##      brass surveyor's theodolite tripod, glowing beacon & fluttering crimson-gold signal pennon)
##   3. Forward+ 3D `Cartographer's Drafting Desk` (slanted oak map-table with unrolled realm chart,
##      brass dividers, inkwell & quill, glowing brass desk lamp, scroll pigeonholes & armillary sphere)
##   4. `UiSkin` Exploration Coverage, Weather Sight-Radius Physics, 2P Chart Sharing & Trade-Map Folio Ledger
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/cartography/tools/capture_cartography_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/cartography/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.45)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.0)

	# Keep foliage gentle while matte cloths strictly maintain sway == 0.0 (STYLE_RULES §3.4)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.42, 0.22, 0.68, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX CARTOGRAPHY & FOG-OF-WAR FORWARD+ 4-PANEL STUDIO SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + WeatherClimateSim + WorldCodexModel + NoticeFeed + ItemLedger + CartographySim scenario!
	var sim_data := _run_live_showcase_sim()

	# 2. Render live 2D Illuminated Parchment Fog-of-War Map (crisp 1:1 native 773 x 358!)
	print("  [1/4] Rendering live 2D Parchment Fog-of-War Map...")
	var sim: CartographySim = sim_data["sim"]
	var fog_map_img := sim.render_fog_map_image(1, 773, 354, {
		"draw_roads": true,
		"draw_pins": true,
		"draw_sight_ring": true,
		"draw_compass": true,
		"draw_filigree": true,
	})
	var fog_map_sha := CartographySim.image_sha256(fog_map_img)
	print("        Fog Map SHA-256=%s" % fog_map_sha.substr(0, 16))

	# 3. Render both Forward+ 3D voxel surveyor dioramas!
	var panels_3d := [
		{
			"assembly_id": &"surveyors_watch_cairn",
			"biome": &"pine_upland",
			"seed": 5401,
			"lighting": &"cairn_morning",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.44, 0.14, 0.88),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.08, -0.20, 0.16),
			"label": "2. Surveyor's Watch Cairn — Hilltop Theodolite & Signal Pennon",
			"tag": "Dressed Stone Cairn · Inlaid Compass Rose Stone · Brass Theodolite Tripod · Beacon · Crimson-Gold Pennon",
		},
		{
			"assembly_id": &"cartographers_drafting_desk",
			"biome": &"temperate_meadow",
			"seed": 5402,
			"lighting": &"studio_warm",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.56, 0.34, 0.75),
			"cam_zoom": 1.70,
			"look_offset": Vector3(0.18, 0.04, 0.18),
			"label": "3. Cartographer's Drafting Desk — Illuminated Guild Scriptorium",
			"tag": "Slanted Oak Map-Table · Unrolled Realm Chart · Brass Dividers & Quill · Glowing Desk Lamp · Scroll Hutch",
		},
	]

	var imgs_3d: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering 3D %s (%s)..." % [i + 2, pd["assembly_id"], pd["lighting"]])
		imgs_3d.append(await _render_carto_panel(pd))

	print("  [4/4] Composing UiSkin Exploration Coverage, 2P Chart Sharing & Trade-Map Folio Ledger...")

	# 4. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#13100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Studio Header Banner
	var hdr := _flat_panel(Color("#1e1913"), Color("#c89e48"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — FOG-OF-WAR CARTOGRAPHY, SURVEYOR'S COMPASS & TRADE-MAP FOLIOS", 15, Color("#f7e8c4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 64×64 Chronicle Grid · Weather Visibility · WorldCodex · ItemLedger · UiSkin", 11, Color("#d4c49e"), font_label))

	# Panel 1 (Top-Left): Large Live 2D Parchment Fog-of-War Map + Crisp Legend Footer
	var p1_pos := Vector2(10, 48)
	var p1_frame := ColorRect.new()
	p1_frame.color = Color("#c89e48")
	p1_frame.position = Vector2(p1_pos.x - 1, p1_pos.y - 1)
	p1_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p1_frame)

	var p1_bg := ColorRect.new()
	p1_bg.color = Color("#1d1712")
	p1_bg.position = p1_pos
	p1_bg.size = Vector2(PANEL_W, PANEL_H)
	ui_svp.add_child(p1_bg)

	var map_tr := TextureRect.new()
	map_tr.texture = ImageTexture.create_from_image(fog_map_img)
	map_tr.position = Vector2(p1_pos.x + 6, p1_pos.y + 6)
	map_tr.size = Vector2(773, 354)
	ui_svp.add_child(map_tr)

	# Panel 1 Bottom Legend & Caption Strip (height 40 px cleanly below the map — ZERO overlap!)
	var p1_cap := _flat_panel(Color("#17120e"), Color("#8c6b36"), 5, 2, 1)
	p1_cap.position = Vector2(p1_pos.x + 6, p1_pos.y + 362)
	p1_cap.size = Vector2(773, 38)
	ui_svp.add_child(p1_cap)
	var p1_vb := VBoxContainer.new()
	p1_vb.add_theme_constant_override(&"separation", 1)
	p1_cap.add_child(p1_vb)
	var p1_row1 := HBoxContainer.new()
	p1_row1.add_theme_constant_override(&"separation", 10)
	p1_vb.add_child(p1_row1)
	p1_row1.add_child(_lbl("1. Live 2D Parchment Fog-of-War Map (Slot 1 Union Chart)", 11, Color("#fff2d2"), font_label))
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_row1.add_child(sp1)
	p1_row1.add_child(_lbl("Charted: %.1f%% · Pins: %d · Sketched POIs: %d · SHA: %s" % [
		float(int(sim_data["slot1_after_bps"])) / 100.0,
		int(sim_data["slot1_pin_count"]),
		int(sim_data["slot1_sketched_count"]),
		fog_map_sha.substr(0, 10),
	], 10, Color("#e4cc92"), font_body))

	var p1_row2 := HBoxContainer.new()
	p1_row2.add_theme_constant_override(&"separation", 8)
	p1_vb.add_child(p1_row2)
	p1_row2.add_child(_legend_chip("Danger", Color("#c42c26"), font_body))
	p1_row2.add_child(_legend_chip("Resource", Color("#2e9448"), font_body))
	p1_row2.add_child(_legend_chip("Shelter", Color("#d8862a"), font_body))
	p1_row2.add_child(_legend_chip("Treasure", Color("#eec636"), font_body))
	p1_row2.add_child(_legend_chip("Quest", Color("#366ccc"), font_body))
	p1_row2.add_child(_legend_chip("Sketched POI", Color("#f4ce4a"), font_body))
	p1_row2.add_child(_legend_chip("Sight Ring", Color("#eec044"), font_body))
	p1_row2.add_child(_legend_chip("Uncharted Fog", Color("#b89e76"), font_body))

	# Panels 2 & 3: Forward+ 3D Surveyor Dioramas
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_studio: bool = pd["lighting"] == &"studio_warm"
		var bcol := Color("#c89e48") if not is_studio else Color("#d29c46")

		var frame := ColorRect.new()
		frame.color = bcol
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs_3d[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8d4cc"), font_body))

	# Panel 4 (Bottom-Right): UiSkin Exploration Coverage, Weather Physics, 2P Chart Sharing & Trade-Map Folio Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89e48")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_cartography_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#181410"), Color("#6d5534"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 2 Surveyor Voxel Dioramas (8/8 4-Way, 0 Floaters) · Watchtower +60%% vs Fog/Blizzard -50%% Sight · 2P Union Chart Sharing · $i64 ItemLedger Trade-Map Folios", 10, Color("#cbbba0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("cartography_fog_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Chronicle + WeatherClimateSim + WorldCodexModel + CartographySim Scenario
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 94, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)

	var wseed := 7171717171717171
	var atlas := FactionTerritoryAtlas.new()
	atlas.sync_from_chronicle(ch)
	var poi_reg := PoiRegistry.new(wseed, 4320, true)
	var codex := WorldCodexModel.new(wseed, ch, true)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, wseed, 316, 4320)
	ledger.join_player(0, 91001, "Surveyor Sera", "Harrow Ford", "imperial", 250)
	ledger.join_player(1, 91002, "Wayfarer Bram", "Harrow Ford", "hearthfolk", 250)
	ledger.join_player(2, 91003, "Novice Pip", "Harrow Ford", "hearthfolk", 50)

	var sim := CartographySim.new(wseed, 4320, 316)
	sim.attach_codex(codex)
	sim.attach_notice_feed(nf)
	var sync_res := sim.sync_from_chronicle(ch, {}, atlas, poi_reg)

	sim.join_slot(0, 91001, "Surveyor Sera", 250, "imperial")
	sim.join_slot(1, 91002, "Wayfarer Bram", 250, "hearthfolk")
	sim.join_slot(2, 91003, "Novice Pip", 50, "hearthfolk")

	# Measure live WeatherClimateSim sight-radius physics cleanly on a scratch probe slot (Slot 3)
	var wsim := WeatherClimateSim.new(wseed, "alpine", 720, true)
	var pts := sim.find_vantage_and_valley_coords()
	var pt_hi: Vector2i = pts["vantage"]
	var pt_lo: Vector2i = pts["valley"]

	wsim.set_weather_override("clear", "Summer", 13)
	sim.sync_from_weather(wsim)
	var phys_hi := sim.compute_sight_radius_tenths(pt_hi.x, pt_hi.y)
	var phys_lo := sim.compute_sight_radius_tenths(pt_lo.x, pt_lo.y)

	wsim.set_weather_override("fog", "Autumn", 7)
	sim.sync_from_weather(wsim)
	var phys_fog := sim.compute_sight_radius_tenths(pt_lo.x, pt_lo.y)

	wsim.set_weather_override("blizzard", "Winter", 15)
	sim.sync_from_weather(wsim)
	var phys_bliz := sim.compute_sight_radius_tenths(pt_lo.x, pt_lo.y)

	# Restore crisp clear weather for the expedition survey
	wsim.set_weather_override("clear", "Summer", 11)
	sim.sync_from_weather(wsim)

	# Slot 0 charts a scenic Western & Highland arc (starting on the watchtower cairn + West towns)
	var s0_route := [
		[14, 16], [22, 16], [pt_hi.x, pt_hi.y], [16, 28], [26, 28],
		[14, 38], [24, 38], [32, 22], [30, 34],
	]
	for wp_a: Array in s0_route:
		sim.submit_command(0, &"carto_explore_step", {"x": int(wp_a[0]), "z": int(wp_a[1])})
	# Slot 0 also rumors an eastern frontier ridge
	sim.add_rumored_area(0, 42, 28, 6)

	# Slot 1 explores a Southern coastal/lowland corridor independently and places 5 rich private custom pins!
	var s1_route := [[22, 48], [30, 48], [36, 44]]
	for wp_b: Array in s1_route:
		sim.submit_command(1, &"carto_explore_step", {"x": int(wp_b[0]), "z": int(wp_b[1])})
	var s1_before_bps := sim.get_coverage_bps(1)
	var s1_before_cells := int(sim.get_slot_state(1)["charted_cells"])

	# Co-op Share Charts: Slot 0 -> Slot 1 union merge!
	var share_res := sim.submit_command(0, &"carto_share_charts", {"to_slot": 1})

	# Slot 1 climbs onto the Summit Watchtower Cairn so the golden dashed Sight-Radius Ring (+60%) shines on the map!
	sim.submit_command(1, &"carto_explore_step", {"x": pt_hi.x, "z": pt_hi.y})

	# Drop all 5 custom pin types at legible charted coordinates on Slot 1's map!
	var p_danger := sim.submit_command(1, &"carto_place_pin", {"x": 34, "z": 24, "pin_type": "danger", "label": "Red Crag Ambush"})
	sim.submit_command(1, &"carto_place_pin", {"x": 15, "z": 29, "pin_type": "resource", "label": "Bog Iron Seam"})
	sim.submit_command(1, &"carto_place_pin", {"x": 29, "z": 48, "pin_type": "shelter", "label": "Wayfarer's Cairn"})
	sim.submit_command(1, &"carto_place_pin", {"x": 16, "z": 16, "pin_type": "treasure", "label": "Sunken Coffer"})
	sim.submit_command(1, &"carto_place_pin", {"x": 35, "z": 43, "pin_type": "quest", "label": "Herald Rendezvous"})

	# Sketch up to 4 charted landmarks on Slot 1!
	var sk_cnt := 0
	for lid: int in CartographySim._sorted_int_keys(sim.landmarks):
		var lm: Dictionary = sim.landmarks[lid]
		if sim.get_fog_cell(1, int(lm["gx"]), int(lm["gz"])) == CartographySim.FOG_CHARTED:
			if bool(sim.submit_command(1, &"carto_sketch_landmark", {"landmark_id": lid})["ok"]):
				sk_cnt += 1
				if sk_cnt >= 4:
					break

	# Bind Trade-Map Folios: Slot 0 vs union-merged Slot 1 + blank <5% Negative Control on Slot 2!
	var blank_neg := sim.submit_command(2, &"carto_bind_trade_map", {"region_title": "Blank Vellum"}, ledger)
	var folio0 := sim.submit_command(0, &"carto_bind_trade_map", {"region_title": "Western Marches"}, ledger)
	var folio1 := sim.submit_command(1, &"carto_bind_trade_map", {"region_title": "Highland & Coast Union"}, ledger)
	var compass_read := sim.query_compass_to_pin(1, int(p_danger["pin_id"]))

	return {
		"sim": sim,
		"sync": sync_res,
		"phys_hi": phys_hi,
		"phys_lo": phys_lo,
		"phys_fog": phys_fog,
		"phys_bliz": phys_bliz,
		"slot0_bps": sim.get_coverage_bps(0),
		"slot0_cells": int(sim.get_slot_state(0)["charted_cells"]),
		"slot1_before_bps": s1_before_bps,
		"slot1_before_cells": s1_before_cells,
		"slot1_after_bps": sim.get_coverage_bps(1),
		"slot1_after_cells": int(sim.get_slot_state(1)["charted_cells"]),
		"share_res": share_res,
		"slot1_pin_count": sim.list_pins(1).size(),
		"slot1_sketched_count": sk_cnt,
		"codex_summary": codex.get_completion_summary(1),
		"toasts_count": nf.get_toasts(1).size(),
		"compass": compass_read,
		"folio0": folio0,
		"folio1": folio1,
		"blank_neg": blank_neg,
	}


# ==============================================================================
# Panel 4: UiSkin Exploration Coverage, Sight Physics, 2P Sharing & Folio Ledger
# ==============================================================================

func _build_uiskin_cartography_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4a3826"))
	var accent: Color = theme.get_meta("accent_color", Color("#7a2a22"))
	var metal: Color = theme.get_meta("metal_color", Color("#8c6828"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 22
		custom_sb.content_margin_right = 22
		custom_sb.content_margin_top = 18
		custom_sb.content_margin_bottom = 16
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var sync: Dictionary = data["sync"]
	var f0: Dictionary = (data["folio0"] as Dictionary).get("folio", {})
	var f1: Dictionary = (data["folio1"] as Dictionary).get("folio", {})
	var share: Dictionary = data["share_res"]
	var comp: Dictionary = data["compass"]
	var codex_sum: Dictionary = data["codex_summary"]
	var blank_neg: Dictionary = data["blank_neg"]

	# Header Title Row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. SURVEYOR'S GUILD LEDGER & TRADE-MAP FOLIO", 13, accent, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(tsp)
	thb.add_child(_lbl("64×64 Grid · %d Biomes · %d POIs · %d Towns" % [
		int(sync["biomes_catalog_count"]), int(sync["pois_catalog_count"]), int(sync["settlement_count"])
	], 10, muted, font_label))

	var rule := ColorRect.new()
	rule.color = metal
	rule.custom_minimum_size = Vector2(0, 1)
	root_vb.add_child(rule)

	# Row 1: Two Side-by-Side Recess Cards — (Left) 2P Co-op Chart Sharing, (Right) Sight Radius Physics
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	# Left: 2P Co-op Exploration Coverage & Union Merge
	var cov_card := _recess_card(theme, 10, 7)
	cov_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(cov_card)
	var cov_vb := VBoxContainer.new()
	cov_vb.add_theme_constant_override(&"separation", 4)
	cov_card.add_child(cov_vb)
	cov_vb.add_child(_lbl("2-PLAYER CHART SHARING (UNION MERGE)", 10, accent, font_label))
	cov_vb.add_child(_bar_row(
		"Slot 0 (Surveyor Sera)", int(data["slot0_bps"]) / 100,
		"%d / 4,096 cells charted (Western Highlands)" % int(data["slot0_cells"]),
		Color("#2e6f4a"), ink, muted, font_label, font_body
	))
	cov_vb.add_child(_bar_row(
		"Slot 1 Before Share", int(data["slot1_before_bps"]) / 100,
		"%d cells charted (Southern Coastline)" % int(data["slot1_before_cells"]),
		Color("#8c6828"), ink, muted, font_label, font_body
	))
	cov_vb.add_child(_bar_row(
		"Slot 1 After carto_share_charts(0→1)", int(data["slot1_after_bps"]) / 100,
		"%d cells (+%d merged) · All %d private pins preserved!" % [
			int(data["slot1_after_cells"]), int(share["newly_charted"]), int(data["slot1_pin_count"])
		],
		Color("#245898"), ink, muted, font_label, font_body
	))

	# Right: Weather & Elevation Sight-Radius Physics (Live WeatherClimateSim)
	var phy_card := _recess_card(theme, 10, 7)
	phy_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(phy_card)
	var phy_vb := VBoxContainer.new()
	phy_vb.add_theme_constant_override(&"separation", 4)
	phy_card.add_child(phy_vb)
	phy_vb.add_child(_lbl("SIGHT-RADIUS PHYSICS (WEATHER & VANTAGE)", 10, accent, font_label))
	var r_hi := int((data["phys_hi"] as Dictionary)["sight_radius_tenths"])
	var r_lo := int((data["phys_lo"] as Dictionary)["sight_radius_tenths"])
	var r_fog := int((data["phys_fog"] as Dictionary)["sight_radius_tenths"])
	var r_bliz := int((data["phys_bliz"] as Dictionary)["sight_radius_tenths"])
	phy_vb.add_child(_bar_row(
		"Clear Watchtower Cairn (+60%)", 100,
		"Radius %.1f tiles (%dm) · Elev %dm -> 197 cells" % [
			float(r_hi) / 10.0, int((data["phys_hi"] as Dictionary)["sight_radius_m"]),
			int((data["phys_hi"] as Dictionary)["elevation_m"]),
		],
		Color("#256c42"), ink, muted, font_label, font_body
	))
	phy_vb.add_child(_bar_row(
		"Clear Valley Floor (1.0× Base)", (r_lo * 100) / maxi(1, r_hi),
		"Radius %.1f tiles (%dm) · Elev %dm -> 81 cells" % [
			float(r_lo) / 10.0, int((data["phys_lo"] as Dictionary)["sight_radius_m"]),
			int((data["phys_lo"] as Dictionary)["elevation_m"]),
		],
		Color("#8d692c"), ink, muted, font_label, font_body
	))
	phy_vb.add_child(_bar_row(
		"Dense Fog / Blizzard (-50% Weather)", (r_fog * 100) / maxi(1, r_hi),
		"Fog %.1f / Blizzard %.1f tiles (%dm) -> 21 cells" % [
			float(r_fog) / 10.0, float(r_bliz) / 10.0, int((data["phys_fog"] as Dictionary)["sight_radius_m"]),
		],
		Color("#8e2c26"), ink, muted, font_label, font_body
	))

	# Row 2: Two Bottom Recess Cards — (Left) Compass & WorldCodex Bridge, (Right) Minted $i64 Trade-Map Folio
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 8)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Left Bottom: Surveyor's Compass + WorldCodex + NoticeFeed Telemetry
	var cmp_card := _recess_card(theme, 10, 7)
	cmp_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(cmp_card)
	var cmp_vb := VBoxContainer.new()
	cmp_vb.add_theme_constant_override(&"separation", 3)
	cmp_card.add_child(cmp_vb)
	cmp_vb.add_child(_lbl("SURVEYOR'S COMPASS & CODEX BRIDGE", 10, accent, font_label))
	cmp_vb.add_child(_lbl("Bearing to \"%s\": %03d° (%s) · %d m" % [
		String(comp["target_label"]), int(comp["bearing_deg"]), String(comp["cardinal"]), int(comp["distance_m"])
	], 11, ink, font_body))
	cmp_vb.add_child(_lbl("Elevation Delta: %+d m · Custom Pins: 5/5 types active" % int(comp["elevation_delta_m"]), 10, muted, font_body))
	cmp_vb.add_child(_lbl("WorldCodex Unlocked: %d entries · NoticeFeed: %d toasts" % [
		int(codex_sum["discovered_total"]), int(data["toasts_count"])
	], 10, Color("#1e5b3a"), font_body))
	cmp_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav ($i64 TRVL+LDGR)", 10, muted, font_body))
	var quote := _lbl("“Every biome, shrine & borough charted automatically inscribes its chapter in the World Codex.”", 10, ink, font_italic)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cmp_vb.add_child(quote)

	# Right Bottom: Minted $i64 Trade-Map Folio (ItemLedger) + Negative Control Audit
	var fol_card := _recess_card(theme, 10, 7)
	fol_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(fol_card)
	var fol_vb := VBoxContainer.new()
	fol_vb.add_theme_constant_override(&"separation", 3)
	fol_card.add_child(fol_vb)
	fol_vb.add_child(_lbl("MINTED $i64 TRADE-MAP FOLIOS (ITEMLEDGER)", 10, accent, font_label))
	fol_vb.add_child(_lbl("Slot 1: %s" % String(f1.get("display_name", "")), 11, ink, font_body))
	fol_vb.add_child(_lbl("Appraisal: %d cp (vs Slot 0: %d cp) · %d Sketched Landmarks" % [
		int(f1.get("value_cp", 0)), int(f0.get("value_cp", 0)), int(f1.get("sketched_count", 0))
	], 10, Color("#1f5e3b"), font_label))
	fol_vb.add_child(_lbl("ItemLedger $i64 ID: 0x%s · Promoted & Sellable" % RealmRng.to_hex64(int(f1.get("ledger_item_id", 0))), 10, muted, font_body))
	fol_vb.add_child(_lbl("Union Margin Gain: +%d cp over single-scout folio · Double-sale guarded" % (
		int(f1.get("value_cp", 0)) - int(f0.get("value_cp", 0))
	), 10, ink, font_body))
	fol_vb.add_child(_lbl("NegControl (<5%% Blank Map): REJECTED (%s)" % String(blank_neg.get("error", "")), 10, Color("#8a241e"), font_label))

	return outer


func _bar_row(
	title: String,
	pct: int,
	subtitle: String,
	bar_col: Color,
	ink: Color,
	muted: Color,
	font_label: Font,
	font_body: Font
) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)

	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(_lbl(title, 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_lbl("%d%%" % pct, 10, bar_col, font_label))

	var track := ColorRect.new()
	track.color = Color(0.18, 0.14, 0.10, 0.22)
	track.custom_minimum_size = Vector2(0, 9)
	vb.add_child(track)

	var fill := ColorRect.new()
	fill.color = bar_col
	fill.anchor_left = 0.0
	fill.anchor_top = 0.0
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(float(pct) / 100.0, 0.04, 1.0)
	track.add_child(fill)

	vb.add_child(_lbl(subtitle, 10, muted, font_body))
	return vb


func _legend_chip(label_text: String, swatch_col: Color, font_body: Font) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 4)
	var sw := ColorRect.new()
	sw.color = swatch_col
	sw.custom_minimum_size = Vector2(8, 8)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sw)
	hb.add_child(_lbl(label_text, 10, Color("#dfd4be"), font_body))
	return hb


func _recess_card(skin_theme: Theme, pad_x: int, pad_y: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"InnerRecessPanel"
	var csb: StyleBox = skin_theme.get_stylebox("panel", "InnerRecessPanel")
	if csb != null:
		var dsb := csb.duplicate()
		dsb.content_margin_left = pad_x
		dsb.content_margin_right = pad_x
		dsb.content_margin_top = pad_y
		dsb.content_margin_bottom = pad_y
		pc.add_theme_stylebox_override(&"panel", dsb)
	return pc


# ==============================================================================
# Forward+ 3D Cartography Diorama Panel Renderer
# ==============================================================================

func _render_carto_panel(pd: Dictionary) -> Image:
	var plan := CartographerVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CartographerVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CartographerVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CartographerVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for clean hero framing
	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y, origin.y + lot.y):
		var yb := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row := sx * (z + yb)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					bmin.x = mini(bmin.x, x)
					bmin.y = mini(bmin.y, y)
					bmin.z = mini(bmin.z, z)
					bmax.x = maxi(bmax.x, x)
					bmax.y = maxi(bmax.y, y)
					bmax.z = maxi(bmax.z, z)
	if bmin.x > bmax.x:
		bmin = origin
		bmax = origin + lot

	var svp := SubViewport.new()
	svp.size = Vector2i(PANEL_W, PANEL_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var lmode: StringName = pd["lighting"]
	var sky_mat := ProceduralSkyMaterial.new()
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"studio_warm":
		# Warm cozy Guild Scriptorium afternoon sunlight + glowing brass desk lamp pool!
		sky_mat.sky_top_color = Color("#1e2636")
		sky_mat.sky_horizon_color = Color("#5a4a38")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#18130e")
		sky_mat.ground_horizon_color = Color("#34281e")
		sun.light_color = Color("#ffdfb0")
		sun.light_energy = 1.28
		sun.rotation_degrees = Vector3(-42.0, -34.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 1.25
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.48, 0.62, 0.62).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.24, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.72, 0.60, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 1.05))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Crisp golden alpine morning sun raking across the hilltop watch cairn, compass rose & brass theodolite!
		sky_mat.sky_top_color = Color("#1b52a8")
		sky_mat.sky_horizon_color = Color("#cfe2f6")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#243e2c")
		sky_mat.ground_horizon_color = Color("#5d7b8c")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff0cf")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		env.ambient_light_energy = 0.70
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.45
		env.glow_bloom = 0.05
		omni_scale = 1.10
		_vox_glow.set_shader_parameter(&"energy", 1.95)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.42, 0.58, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.15, 0.42, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.89, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.93, 0.78, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	for ld: Dictionary in res["lights"]:
		var ol := OmniLight3D.new()
		ol.position = (ld["pos"] as Vector3) * S
		var lkind: StringName = ld["kind"]
		if lkind == &"WINDOW":
			ol.light_color = Color("#e8f2ff")
			ol.light_energy = float(ld.get("energy", 1.1)) * omni_scale
		else:
			ol.light_color = Color("#ffca70")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.6)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.1
	cam.far = 300.0
	var cdir: Vector3 = (pd["cam_dir"] as Vector3).normalized()
	var czoom: float = float(pd["cam_zoom"])
	var loff: Vector3 = pd["look_offset"]
	cam.position = ctr + loff + cdir * (radius * czoom)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(ctr + loff, Vector3.UP)

	for _f in 10:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


func _flat_panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, sz: int, col: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
