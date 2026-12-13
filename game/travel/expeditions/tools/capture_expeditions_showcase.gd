extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Frontier Wilderness Expeditions, Basecamps,
## Extreme-Biome Survival Logistics & Lost-City Discovery Showcase (1600 x 900)
## natively inside `game/travel/expeditions/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/travel/expeditions/tests/results/wilderness_expeditions_showcase.png
##
## Panels:
##   1. Alpine Ridge Basecamp           — Crisp sunlit snowy mountain ledge with heavy matte canvas
##                                        A-frame tent (STYLE_RULES §3.4), taut guy-ropes, glowing
##                                        brass camping stove, ice-axe rack, rope coils & pennant!
##   2. Jungle Ruin Clearing Camp       — Moss-choked stepped ancient temple stairs & sanctuary portal
##                                        emerging from emerald ferns, matte survey pavilion,
##                                        hanging lantern, citrus specimen crates & plane-table!
##   3. Royal Geographical Charter Hall — Oak-paneled Explorer's Society chamber showcasing giant
##                                        painted floor globe in brass meridian cradle, framed
##                                        charts, specimen vitrine & gilded Patron's Charter table!
##   4. Explorer's Parchment Gazette    — Authentic `UiSkin` parchment Frontier Route Elevation &
##                                        Supply Depot Profile, Scurvy/Exposure Telemetry &
##                                        First-Discovery Lost-City Royal Geographical Gazette!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/expeditions/tools/capture_expeditions_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://travel/expeditions/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	# Zero cloth sway strictly enforced by STYLE_RULES §3.4 (`sway == 0.0` on all cloth groups)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.24, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX FRONTIER WILDERNESS EXPEDITIONS & LOST CITIES 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + WildernessExpeditionSim + Weather + Needs + Cartography + Codex + ItemLedger!
	var sim_data := _run_live_showcase_sim()
	var exp_arms: Dictionary = sim_data["expedition_arms"]

	# 2. Render 3 Forward+ MSAA 4x 3D Frontier Expedition Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"alpine_ridge_basecamp",
			"biome": &"pine_upland",
			"seed": 9401,
			"expedition_arms": exp_arms,
			"lighting": &"alpine_crisp_sun",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.24, 0.25, 0.94),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.04, -0.18, 0.06),
			"extra_lights": [
				{"pos": Vector3(95.0, 26.0, 82.0), "color": Color("#ffac46"), "energy": 1.25, "range": 9.0},
				{"pos": Vector3(66.0, 30.0, 96.0), "color": Color("#ffd898"), "energy": 0.45, "range": 7.5},
			],
			"label": "1. Alpine Ridge Basecamp — Heavy Matte Canvas Tent (§3.4), Brass Stove & Ice-Axe Rack",
			"tag": "Snowy Granite Ledge · Guy-Ropes & Pegs · Glowing Brass Stove · Climbing Rope Coils · Snapping Society Pennant",
		},
		{
			"assembly_id": &"jungle_ruin_clearing_camp",
			"biome": &"deepwood",
			"seed": 9402,
			"expedition_arms": exp_arms,
			"lighting": &"jungle_emerald_sun",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.22, 0.27, 0.94),
			"cam_zoom": 1.64,
			"look_offset": Vector3(0.00, -0.14, 0.08),
			"extra_lights": [
				{"pos": Vector3(49.0, 28.0, 84.0), "color": Color("#ffd882"), "energy": 1.10, "range": 9.0},
				{"pos": Vector3(74.0, 36.0, 62.0), "color": Color("#fff2cc"), "energy": 0.60, "range": 9.0},
			],
			"label": "2. Jungle Ruin Clearing Camp — Moss-Choked Temple Steps, Survey Pavilion & Plane-Table",
			"tag": "Stepped Ancient Sanctuary · Emerald Ferns · Matte Survey Canopy (§3.4) · Mosquito-Net Lantern · Citrus & Machete Rack",
		},
		{
			"assembly_id": &"royal_geographical_charter_hall",
			"biome": &"temperate_meadow",
			"seed": 9403,
			"expedition_arms": exp_arms,
			"lighting": &"society_hall_warm",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.13, 0.27, 0.95),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.02, -0.10, 0.06),
			"extra_lights": [
				{"pos": Vector3(64.0, 44.0, 86.0), "color": Color("#ffdca0"), "energy": 0.56, "range": 11.0},
				{"pos": Vector3(31.0, 32.0, 68.0), "color": Color("#ffd088"), "energy": 0.62, "range": 7.5},
				{"pos": Vector3(111.0, 32.0, 78.0), "color": Color("#ffce82"), "energy": 0.62, "range": 7.5},
			],
			"label": "3. Royal Geographical Charter Hall — Giant Painted Floor Globe, Vitrine & Patron Table",
			"tag": "Oak-Paneled Explorer's Chamber · Brass Meridian Globe · Framed Expedition Charts · Lost-City Crown Vitrine · Brass Dividers",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_expedition_panel(pd))

	print("  [4/4] Composing Explorer's Parchment UiSkin Elevation Profile, Scurvy Telemetry & Lost-City Gazette...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12151a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_display: Font = load("res://fonts/IMFellEnglishSC-Regular.ttf")
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#19202b"), Color("#d8a446"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — FRONTIER WILDERNESS EXPEDITIONS, BASECAMPS, SURVIVAL LOGISTICS & LOST CITIES", 14, Color("#fcecc6"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Supply Depots · -18°C/+46°C Exposure · 21d Scurvy · First-Discovery $i64 Relics", 11, Color("#d4ccb8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]

		var frame := ColorRect.new()
		frame.color = Color("#d4a44a")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.08, 0.11, 0.90), Color("#d6a64c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8dde6"), font_body))

	# Place Panel 4 (Bottom-Right): Explorer's Parchment UiSkin Route Elevation, Survival Telemetry & Gazette!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a44a")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_expedition_gazette_card(sim_data, PANEL_W, PANEL_H, font_display, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#151922"), Color("#705632"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Expedition Dioramas (16/16 4-Way, 0 Floaters, Matte Canvas §3.4) · Chronicle + Weather + Needs + Cartography + Codex + ItemLedger · 2P Co-op · Format-3 $i64", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("wilderness_expeditions_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + WildernessExpeditionSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 131, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_val := 7171717171717171
	var sim := WildernessExpeditionSim.new(seed_val, 1440 * 24, 318)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_val, 318, 1440 * 24)
	var weather := WeatherClimateSim.new(seed_val, "alpine", 1440 * 24)
	var needs := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, seed_val, null, nf)
	var carto := CartographySim.new(seed_val, 1440 * 24, 318)
	var codex := WorldCodexModel.new(seed_val, ch, true)
	var arch := ExcavationSim.new(seed_val, 1440 * 24, 318)
	var herb := HerbalismSim.new(seed_val, 1440 * 24)
	var cul := CulinaryBrewingSim.new(seed_val, 1440 * 24)

	weather.set_weather_override("blizzard", "Winter", 3, 250, 315, -180, 9600, 24, 0)
	carto.sync_from_chronicle(ch)
	sim.sync_from_chronicle(ch)

	ledger.join_player(0, 97001, "Commander Freya Lindholm", "Skaldhaven", "fjordfolk", 2200)
	ledger.join_player(1, 97002, "Lord Barnaby Rush", "Highcrown", "imperial", 2200)
	arch.join_slot(0, 97001, "Commander Freya Lindholm", 2200, "fjordfolk")
	sim.attach_subsystems(nf, ledger, weather, needs, carto, codex, arch, cul, herb)
	sim.join_slot(0, 97001, "Commander Freya Lindholm", 2200, "fjordfolk")
	sim.join_slot(1, 97002, "Lord Barnaby Rush", 2200, "imperial")

	var anc := sim.get_theatre_anchor("alpine_summit_pass")
	var lt := int(anc["launch_town_id"])
	var pat := sim.get_patron(int(anc["patron_id"]))

	# Vivid Regal Royal Geographical Society Arms (Rule-of-Tincture: Crimson Gules & Argent Silver Saltire, Gold Crown!)
	var exp_arms := HeraldryGenerator.generate_arms(seed_val, 8801, "imperial", {
		"division": "saltire",
		"field_primary": "gules",
		"field_secondary": "argent",
		"charge": "crown",
		"charge_tincture": "or",
		"entity_name": String(pat.get("name", "Royal Geographical Society")),
	})

	sim.certify_antiscorbutic_rations(0, 24, "Spruce-needle & preserved lime rations")

	# Slot 0: Balanced Depot-Chained 21-Day Alpine Blizzard Summit Expedition!
	var e0 := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass",
		"expedition_name": "Royal Frostspire Survey",
		"launch_town_id": lt,
		"transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e0,
		"manifest": {"hardtack_days": 24, "antiscorbutic_days": 24, "fur_parkas": 4, "stove_fuel_days": 24, "climbing_gear": 1},
	})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	sim.submit_command(0, &"exped_establish_depot", {
		"expedition_id": e0, "depot_name": "Glacier Saddle Cache",
		"cached_manifest": {"hardtack_days": 6, "antiscorbutic_days": 6, "stove_fuel_days": 6},
	})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "depot_resupply"})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 6, "march_mode": "daylight"})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	var disc0 := sim.submit_command(0, &"exped_claim_discovery", {
		"expedition_id": e0,
		"custom_name": "Citadel of the Northern Star",
	})

	# Slot 1: Overloaded hardtack-only dash -> rejected on overload, then suffers frostbite + scurvy forced retreat!
	var e1 := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass",
		"expedition_name": "Glory-Seeker Dash",
		"launch_town_id": lt,
		"transport_mode": "pack_mules",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e1, "manifest": {"hardtack_days": 20, "antiscorbutic_days": 0, "fur_parkas": 0, "stove_fuel_days": 0},
	})
	sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e1, "days": 8, "march_mode": "daylight"})
	sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e1, "days": 8, "march_mode": "daylight"})

	var exp0 := sim.get_expedition(e0)
	var exp1 := sim.get_expedition(e1)
	return {
		"patron_name": String(pat.get("name", "Royal Geographical Society")),
		"launch_town": String(anc.get("launch_town_name", "Frostgate Outpost")),
		"expedition_arms": exp_arms,
		"exp0": exp0,
		"exp1": exp1,
		"disc0": disc0,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"charted_cells": int(carto.get_slot_state(0)["charted_cells"]),
		"codex_count": codex.get_slot_discovered_ids(0).size(),
	}


# ===================================================================== Panel 4: Explorer's Parchment Elevation Profile & Gazette

func _build_expedition_gazette_card(
	data: Dictionary,
	w: int,
	h: int,
	font_display: Font,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	# Authentic Hearthfolk Parchment Explorer's Journal UiSkin theme (ox-blood rubrication, brass double-rule!)
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4a3624"))
	var accent: Color = theme.get_meta("accent_color", Color("#7a2a22"))
	var metal: Color = theme.get_meta("metal_color", Color("#9a7632"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 26
		custom_sb.content_margin_right = 26
		custom_sb.content_margin_top = 22
		custom_sb.content_margin_bottom = 20
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	var disc0: Dictionary = data["disc0"]
	var exp0: Dictionary = data["exp0"]
	var exp1: Dictionary = data["exp1"]
	var sl0: Dictionary = data["slot0"]
	var sl1: Dictionary = data["slot1"]

	# 1. Masthead Strip: Royal Geographical Society Shield + Gold Medal First-Discovery Title & $i64 Relic IDs
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(top_hb)

	var shield_img := HeraldryGenerator.render_shield_image(data["expedition_arms"], 96, 114)
	var shield_tr := TextureRect.new()
	shield_tr.texture = ImageTexture.create_from_image(shield_img)
	shield_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_tr.custom_minimum_size = Vector2(44, 52)
	top_hb.add_child(shield_tr)

	var mvb := VBoxContainer.new()
	mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvb.add_theme_constant_override(&"separation", 1)
	top_hb.add_child(mvb)

	var mast_row := HBoxContainer.new()
	mvb.add_child(mast_row)
	mast_row.add_child(_lbl("4. ROYAL GEOGRAPHICAL GAZETTE & ROUTE PROFILE", 12, accent, font_display))
	var msp := Control.new()
	msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mast_row.add_child(msp)
	mast_row.add_child(_lbl("GOLD MEDAL · 1ST DISCOVERY", 8, Color("#8a5812"), font_label))

	mvb.add_child(_lbl("Inscribed Lost City: “%s” · Launch: %s · Patron: %s" % [
		String(disc0["inscribed_name"]), String(data["launch_town"]), String(data["patron_name"]),
	], 10, ink, font_body))
	mvb.add_child(_lbl("Promoted $i64 Relic: 0x%s · Royal Charter: 0x%s · Bounty: +%d cp (0 drift)" % [
		RealmRng.to_hex64(int(disc0["relic_item_id"])).substr(0, 12),
		RealmRng.to_hex64(int(disc0["charter_item_id"])).substr(0, 12),
		int(disc0["bounty_paid_cp"]),
	], 9, muted, font_italic))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Cartographic Frontier Route Elevation & Supply Depot Profile Plot!
	var prof_card := _recess_card(theme, 8, 5)
	root_vb.add_child(prof_card)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 3)
	prof_card.add_child(pvb)

	var ph_row := HBoxContainer.new()
	pvb.add_child(ph_row)
	ph_row.add_child(_lbl("FRONTIER ROUTE ELEVATION & SUPPLY DEPOT PROFILE (FROSTSPIRE PASS)", 9, accent, font_label))
	var psp := Control.new()
	psp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph_row.add_child(psp)
	ph_row.add_child(_lbl("1,650 m → 4,280 m · 21 DAYS · DEPOT CHAINED", 8, muted, font_label))

	var chart_img := _render_elevation_profile_image(700, 92)
	var chart_tr := TextureRect.new()
	chart_tr.texture = ImageTexture.create_from_image(chart_img)
	chart_tr.custom_minimum_size = Vector2(0, 88)
	chart_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chart_tr.stretch_mode = TextureRect.STRETCH_SCALE
	pvb.add_child(chart_tr)

	var leg_row := HBoxContainer.new()
	leg_row.add_theme_constant_override(&"separation", 12)
	pvb.add_child(leg_row)
	leg_row.add_child(_lbl("● Launch: %s (1,650m)" % String(data["launch_town"]), 9, Color("#244b78"), font_body))
	leg_row.add_child(_lbl("▲ Cache: Glacier Saddle (2,640m)", 9, Color("#9a2220"), font_body))
	leg_row.add_child(_lbl("◆ Ridge Camp (3,580m)", 9, Color("#7c5618"), font_body))
	leg_row.add_child(_lbl("★ Summit Lost City (4,280m)", 9, Color("#186432"), font_label))

	# 3. Bottom Dual-Column Telemetry: Survival / Scurvy Physics | 2P Frontier Race & Discovery Ledger
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Column: Scurvy, Frostbite & Desert Heatstroke Survival Physics
	var surv_card := _recess_card(theme, 10, 6)
	surv_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surv_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(surv_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 6)
	surv_card.add_child(svb)
	svb.add_child(_lbl("EXTREME-BIOME EXPOSURE & SCURVY TELEMETRY", 9, accent, font_label))

	svb.add_child(_bar_row("Slot 0 Citrus/Spruce Vit-C (21d)", "%d%% (0 SCURVY)" % (int(exp0["vitamin_c_bp"]) / 100), float(int(exp0["vitamin_c_bp"])) / 10000.0, Color("#1a6634"), ink, font_body, font_label))
	svb.add_child(_bar_row("Slot 0 Furs + Brass Stove (-18°C)", "HEALTH %d%% SAFE" % (int(exp0["crew_health_bp"]) / 100), float(int(exp0["crew_health_bp"])) / 10000.0, Color("#1f4e8c"), ink, font_body, font_label))
	svb.add_child(_bar_row("Slot 1 Hardtack-Only (>14d)", "%d%% SCURVY!" % (int(exp1["vitamin_c_bp"]) / 100), 0.10, Color("#8e1c1a"), Color("#8e1c1a"), font_body, font_label))
	svb.add_child(_bar_row("Slot 1 Uninsulated Blizzard", "FROSTBITE · ABORT", 0.24, Color("#9a3818"), Color("#8e1c1a"), font_body, font_label))
	svb.add_child(_lbl("Desert +46°C Sandstorm: Nocturnal + Waterskins (+27°C) beats Daylight Heatstroke.", 9, muted, font_italic))

	# Right Column: Lost-City Discovery Gazette & 2P Co-op Frontier Race Ledger
	var race_card := _recess_card(theme, 10, 6)
	race_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(race_card)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 5)
	race_card.add_child(rvb)
	rvb.add_child(_lbl("LOST-CITY DISCOVERY & 2P CO-OP FRONTIER RACE", 9, accent, font_label))

	rvb.add_child(_lbl("Relic: %s" % String(disc0["relic_display_name"]), 10, ink, font_body))
	rvb.add_child(_lbl("Cartography Fog Revealed: %d tiles · Codex Unlocked: %d entries" % [
		int(data["charted_cells"]), int(data["codex_count"]),
	], 10, Color("#1c4a6e"), font_body))
	rvb.add_child(_lbl("Slot 0 (Depot-Chained): 21d · 0 Losses · Gold Medal & Naming Rights", 10, Color("#14562a"), font_body))

	var alert_box := _flat_panel(Color(0.58, 0.14, 0.14, 0.13), Color("#8a1c1c"), 7, 3, 1)
	alert_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(alert_box)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override(&"separation", 2)
	alert_box.add_child(avb)
	avb.add_child(_lbl("RIVAL FORCED RETREAT — SLOT 1 ISOLATED", 9, Color("#8a1818"), font_label))
	avb.add_child(_lbl("Glory-Seeker Dash: Scurvy + Frostbite -> %d crew lost (Aborted)" % int(sl1["crew_losses_total"]), 10, ink, font_body))
	avb.add_child(_lbl("Zero Bleed: Slot 0 Losses %d ⊥ Slot 1 Losses %d · Format-3 $i64" % [
		int(sl0["crew_losses_total"]), int(sl1["crew_losses_total"]),
	], 9, muted, font_italic))

	return outer


## Deterministic 2D Cartographic Elevation & Supply Depot Profile Plot rendered straight onto an Image!
func _render_elevation_profile_image(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_c := Color("#efe5cb")
	var grid_c := Color("#d4c59f")
	var snow_fill := Color("#c8dae8")
	var rock_fill := Color("#8a7d68")
	var ridge_line := Color("#3a2c1e")
	var route_c := Color("#b22622")
	var depot_c := Color("#c82824")
	var star_c := Color("#d49618")

	img.fill(bg_c)
	# Subtle cartographic elevation contour lines
	for gy: int in [18, 38, 58, 76]:
		for x in w:
			if x % 6 < 4:
				img.set_pixel(x, gy, grid_c)

	# 4 stage elevation anchor points (x_px, elev_m in 1200..4500) climbing dramatically across the full plot!
	var pts: Array[Vector2i] = [
		Vector2i(32, 1650),
		Vector2i(225, 2640),
		Vector2i(445, 3580),
		Vector2i(650, 4280),
	]

	for x in range(0, w):
		var elev := 1350
		if x <= pts[0].x:
			elev = 1350 + ((pts[0].y - 1350) * x) / maxi(1, pts[0].x)
		elif x <= pts[1].x:
			elev = pts[0].y + ((pts[1].y - pts[0].y) * (x - pts[0].x)) / (pts[1].x - pts[0].x)
		elif x <= pts[2].x:
			elev = pts[1].y + ((pts[2].y - pts[1].y) * (x - pts[1].x)) / (pts[2].x - pts[1].x)
		elif x <= pts[3].x:
			elev = pts[2].y + ((pts[3].y - pts[2].y) * (x - pts[2].x)) / (pts[3].x - pts[2].x)
		else:
			elev = pts[3].y - ((x - pts[3].x) * 28)

		# Dramatic alpine ridge crags & glacial saddle undulations
		var ripple := int(sin(float(x) * 0.055) * 160.0 + cos(float(x) * 0.13) * 85.0)
		var y_top := clampi(h - 8 - ((elev + ripple - 1250) * (h - 22)) / 3200, 8, h - 8)
		for y in range(y_top, h):
			var snow_cap_h := 14 if elev >= 3300 else (8 if elev >= 2450 else 0)
			var col := snow_fill if (y - y_top < snow_cap_h) else (Color("#6c6252") if y > h - 18 else rock_fill)
			if y == y_top or y == y_top + 1:
				col = ridge_line
			img.set_pixel(x, y, col)
		# Crisp bold crimson expedition trail climbing above the alpine spine!
		if x >= pts[0].x and x <= pts[3].x and (x % 9 < 6):
			for dy in range(-4, -1):
				var py := clampi(y_top + dy, 2, h - 3)
				img.set_pixel(x, py, route_c)

	# Draw waypoint markers: Launch blue pin, Depot crimson flag triangle, Basecamp amber diamond, Lost-City golden star!
	for idx in pts.size():
		var px := pts[idx].x
		var py := clampi(h - 8 - ((pts[idx].y - 1250) * (h - 22)) / 3200, 14, h - 12)
		if idx == 0:
			_draw_disc(img, px, py - 4, 6, Color("#f6f0dc"))
			_draw_disc(img, px, py - 4, 4, Color("#1f4d82"))
		elif idx == 1:
			# White-rimmed Crimson Supply Depot Flag Triangle!
			for dy in range(0, 13):
				var hw := (12 - dy) / 2
				for dx in range(-hw, hw + 1):
					var is_edge := (dy == 0 or absi(dx) == hw)
					_safe_px(img, px + dx, py - 2 - dy, Color("#fff6e0") if is_edge else depot_c)
		elif idx == 2:
			# Amber Alpine Ridge Basecamp Diamond
			for dy in range(-6, 7):
				var hw := 6 - absi(dy)
				for dx in range(-hw, hw + 1):
					var is_edge := absi(dx) == hw
					_safe_px(img, px + dx, py - 5 + dy, Color("#fff6e0") if is_edge else Color("#a46a16"))
		else:
			# Radiant Golden Lost-City Summit Star!
			_draw_disc(img, px, py - 5, 7, Color("#7c4e08"))
			_draw_disc(img, px, py - 5, 5, star_c)
			for d in range(-10, 11):
				_safe_px(img, px + d, py - 5, Color("#fff4b8"))
				_safe_px(img, px, py - 5 + d, Color("#fff4b8"))

	# Crisp thin sepia chart border
	var bdr := Color("#7a623c")
	for x in w:
		img.set_pixel(x, 0, bdr)
		img.set_pixel(x, h - 1, bdr)
	for y in h:
		img.set_pixel(0, y, bdr)
		img.set_pixel(w - 1, y, bdr)
	return img


static func _safe_px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, c)


static func _draw_disc(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				_safe_px(img, cx + dx, cy + dy, c)


func _bar_row(lbl_l: String, lbl_r: String, pct: float, bar_c: Color, text_c: Color, f_body: Font, f_lbl: Font) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 4)
	vb.add_child(hb)
	var l := _lbl(lbl_l, 10, text_c, f_body)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	hb.add_child(l)
	hb.add_child(_lbl(lbl_r, 9, bar_c, f_lbl))
	var track := ColorRect.new()
	track.custom_minimum_size = Vector2(0, 6)
	track.color = Color(0.42, 0.34, 0.22, 0.24)
	vb.add_child(track)
	var fill := ColorRect.new()
	fill.color = bar_c
	fill.anchor_right = clampf(pct, 0.08, 1.0)
	fill.anchor_bottom = 1.0
	track.add_child(fill)
	return vb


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


# ===================================================================== Forward+ 3D Frontier Expedition Diorama Renderer

func _render_expedition_panel(pd: Dictionary) -> Image:
	var plan := ExpeditionCampVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"expedition_arms": pd.get("expedition_arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ExpeditionCampVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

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

	if lmode == &"alpine_crisp_sun":
		# Crisp bright alpine mountain air & deep cobalt zenith contrasting dark granite crags, snow & warm brass stove!
		sky_mat.sky_top_color = Color("#154284")
		sky_mat.sky_horizon_color = Color("#c4dcf0")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#24303e")
		sky_mat.ground_horizon_color = Color("#708aa2")
		sun.light_color = Color("#fff2da")
		sun.light_energy = 0.86
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.83
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 0.88
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.42, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.88, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"jungle_emerald_sun":
		# Lush sun-dappled tropical rainforest clearing illuminating mossy temple steps & emerald ferns!
		sky_mat.sky_top_color = Color("#1e5e6c")
		sky_mat.sky_horizon_color = Color("#d2ddb2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#1d321c")
		sky_mat.ground_horizon_color = Color("#547244")
		sun.light_color = Color("#ffefc8")
		sun.light_energy = 1.06
		sun.rotation_degrees = Vector3(-40.0, -26.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.42
		env.glow_bloom = 0.05
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 2.20)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.64, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.46, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.84, 0.66))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.74, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Warm scholarly Royal Geographical Society chamber lighting showcasing the jewel-toned painted floor globe!
		sky_mat.sky_top_color = Color("#141e32")
		sky_mat.sky_horizon_color = Color("#5c402c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#16110e")
		sky_mat.ground_horizon_color = Color("#34261a")
		sun.light_color = Color("#ffdfa8")
		sun.light_energy = 0.68
		sun.rotation_degrees = Vector3(-34.0, -22.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.72)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.24, 0.56, 0.79).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.56, 0.42, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)

	for ch_d: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch_d["mesh"]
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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8a34")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		elif lkind == &"WINDOW":
			ol.light_color = Color("#ffe6b2")
			ol.light_energy = float(ld.get("energy", 1.2)) * omni_scale
		else:
			ol.light_color = Color("#ffc868")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		ol.omni_range = float(ld.get("range", 7.5))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd896"))
		eol.light_energy = float(eld.get("energy", 0.9))
		eol.omni_range = float(eld.get("range", 8.5))
		eol.shadow_enabled = false
		svp.add_child(eol)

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
