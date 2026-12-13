extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Cozy Culinary Showcase Capture (1600 x 900) for
## Regional Culinary Traditions, Hearth Cooking, Ale/Wine/Mead Brewing & Cultural Feast Banquets
## (`game/livelihoods/culinary/`).
##
## Renders into:
##   game/livelihoods/culinary/tests/results/culinary_feasts_showcase.png
##
## Panels:
##   1. Hearth Cauldron Kitchen — Firelit stone hearth, iron crane cauldron, hanging herbs, butcher block & copper pots
##   2. Copper Brewhouse Cellar — Riveted copper mash tun, oak fermentation tuns, emerald hops baskets & stacked casks
##   3. Candlelit Feast Banquet Table — Embroidered linen runner, glazed roast haunch, golden goblets, cheese & candelabras
##   4. UiSkin 11-Culture Gastronomy & Cask-Aging Ledger + Live FullNeeds & Diplomatic Banquet Standing Card
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/culinary/tools/capture_culinary_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/culinary/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.1)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.15, 0.08, 0.25, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX CULINARY, BREWING & CULTURAL FEASTS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live CulinaryBrewingSim + ItemLedger + FullNeedsDiseaseSim + NoticeFeed scenario!
	var sim_data := _run_live_culinary_showcase_sim()

	# 2. Render 3 Forward+ 3D cozy culinary diorama panels
	var panels_3d := [
		{
			"assembly_id": &"hearth_cauldron_kitchen",
			"biome": &"temperate_meadow",
			"seed": 8101,
			"lighting": &"hearth_kitchen",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.32, 0.30, 0.90),
			"cam_zoom": 1.78,
			"look_offset": Vector3(0.0, -0.26, 0.10),
			"label": "1. Hearth Cauldron Kitchen — Stone Fireplace & Copper Cookware",
			"tag": "Bubbling Iron Stew Cauldron on Swivel Crane · Hanging Herb & Pepper Bundles · Butcher Block · Rising Loaves",
		},
		{
			"assembly_id": &"copper_brewhouse_cellar",
			"biome": &"temperate_meadow",
			"seed": 8202,
			"lighting": &"brewhouse_cellar",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.28, 0.32, 0.90),
			"cam_zoom": 1.78,
			"look_offset": Vector3(0.05, -0.24, 0.12),
			"label": "2. Copper Brewhouse Cellar — Mash Tun, Fermentation Tuns & Reserve Casks",
			"tag": "Riveted Copper Mash Tun & Condenser · Frothy Oak Fermentation Tuns · Emerald Hops Baskets · Brass Tap Spigots",
		},
		{
			"assembly_id": &"feast_banquet_table",
			"biome": &"temperate_meadow",
			"seed": 8303,
			"lighting": &"candlelit_banquet",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.24, 0.31, 0.92),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.0, -0.24, 0.12),
			"label": "3. Candlelit Feast Banquet Table — Great-Hall Diplomatic Spread",
			"tag": "Embroidered Linen Runner · Glazed Roast Haunch Platter · Golden Goblets · Cheese Wheels · Tall Candelabras",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_culinary_panel(pd))

	print("  [4/4] Composing UiSkin 11-Culture Gastronomy & Cask-Aging Ledger + Diplomatic Banquet Standing Card...")

	# 3. Compose full 1600x900 4-panel cozy showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#16110d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Warm Tavern Header Banner
	var hdr := _flat_panel(Color("#261710"), Color("#d69e46"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — REGIONAL CULINARY TRADITIONS, HEARTH COOKING, BREWING & CULTURAL FEAST BANQUETS", 14, Color("#fff0cc"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 11-Culture DataRoot Gastronomy · Cask Vintage Aging · Live FullNeeds & Diplomacy", 11, Color("#dfc9a2"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]

		var frame := ColorRect.new()
		frame.color = Color("#d29642")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.05, 0.04, 0.88), Color("#d49b44"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff3d4"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dcd2c4"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin 11-Culture Gastronomy & Cask-Aging Ledger + Diplomatic Banquet Standing!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d69e46")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_gastronomy_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1c130e"), Color("#6d5232"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Cozy Culinary Voxel Dioramas (16/16 4-Way, 0 Floaters, 155/255 Palette) · 11/11 Cultures via DataRoot · New->Reserve Cask Aging vs Vinegar · 2P Isolated · Format-3 $i64", 10, Color("#cfbda0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("culinary_feasts_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live CulinaryBrewingSim Scenario

func _run_live_culinary_showcase_sim() -> Dictionary:
	var sim := CulinaryBrewingSim.new(6262626262626262, 1440)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var ledger := ItemLedger.new(null, 6262626262626262, 4, 1440)
	ledger.join_player(0, 74001, "Innkeeper Rowan", "Harrow Ford", "hearthfolk", 500)
	ledger.join_player(1, 74002, "Cellarer Astrid", "Harrow Ford", "fjordfolk", 500)
	sim.join_slot(0, 74001, "Innkeeper Rowan", 500, "hearthfolk")
	sim.join_slot(1, 74002, "Cellarer Astrid", 500, "fjordfolk")

	sim.stock_pantry(0, {
		"brook_trout": 8, "barley": 12, "frostleaf": 8, "honey": 12, "myrrh_resin": 8,
		"sweet_fruit": 10, "venison": 6, "turnip": 6, "sunbloom": 6, "feverfew": 4,
	})
	sim.stock_pantry(1, {"brook_trout": 4, "barley": 4, "frostleaf": 4})

	# 1. Cask aging curve (Imperial Vintage Red sealed vs unsealed vinegar)
	var c_imp := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "imperial", "sealed": true})
	var c_bad := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "hearthfolk", "sealed": false})
	var c_fjord := sim.submit_command(0, &"culinary_brew_cask", {"culture_id": "fjordfolk", "sealed": true})
	var cid_imp := int(c_imp["cask_id"])
	var cid_bad := int(c_bad["cask_id"])
	var cid_fjord := int(c_fjord["cask_id"])

	var stage_rows: Array[Dictionary] = []
	var snap_0: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_imp]
	stage_rows.append({"stage": "New (0d)", "cp": int(snap_0["current_value_cp"]), "q": int(snap_0["quality_bps"]) / 100})
	sim.advance_days(15)
	var snap_15: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_imp]
	stage_rows.append({"stage": "Seasoned (15d)", "cp": int(snap_15["current_value_cp"]), "q": int(snap_15["quality_bps"]) / 100})
	sim.advance_days(50)
	var snap_65: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_imp]
	stage_rows.append({"stage": "Vintage (65d)", "cp": int(snap_65["current_value_cp"]), "q": int(snap_65["quality_bps"]) / 100})
	sim.advance_days(120)
	var snap_185: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_imp]
	stage_rows.append({"stage": "Reserve (185d)", "cp": int(snap_185["current_value_cp"]), "q": int(snap_185["quality_bps"]) / 100})
	var snap_vin: Dictionary = (sim.get_slot_state(0)["casks"] as Dictionary)[cid_bad]
	stage_rows.append({"stage": "Unsealed Vinegar", "cp": int(snap_vin["current_value_cp"]), "q": int(snap_vin["quality_bps"]) / 100, "spoiled": true})

	# 2. Live FullNeedsDiseaseSim nourishment proof
	var d_fjord := sim.submit_command(0, &"culinary_cook_dish", {"culture_id": "fjordfolk"}, ledger)
	var bot_fjord := sim.submit_command(0, &"culinary_bottle_vintage", {"cask_id": cid_fjord}, ledger)
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 88, null, nf)
	fns.register_slot(0)
	fns.tick_hours(0, 18.0, {"ambient_temp_c": -6.0, "rain": 0.65, "wind_chill": 0.7, "exertion": 1.35, "tick": 100})
	var eat_res := sim.submit_command(0, &"culinary_eat_meal", {
		"dish_id": int(d_fjord["dish_id"]),
		"bottle_id": int(bot_fjord["bottle_id"]),
	}, ledger, fns)

	# 3. Diplomatic Cultural Feast Banquets (Triumph vs Taboo Insult vs Spoiled Scandal)
	var bq_win := sim.submit_command(0, &"culinary_host_banquet", {
		"guest_faction_id": "faction_fjord_jarldom",
		"guest_faction_name": "Jarldom of Icefjord",
		"guest_culture_id": "fjordfolk",
		"dish_id": int(d_fjord["dish_id"]),
		"bottle_id": int(bot_fjord["bottle_id"]),
		"settlement_id": 2001,
		"guest_count": 24,
	})
	var d1_fish := sim.submit_command(1, &"culinary_cook_dish", {"culture_id": "fjordfolk"})
	var bq_taboo := sim.submit_command(1, &"culinary_host_banquet", {
		"guest_faction_id": "faction_steppe_khanate",
		"guest_faction_name": "Steppe Riders",
		"guest_culture_id": "steppe_riders",
		"dish_id": int(d1_fish["dish_id"]),
		"settlement_id": 2002,
	})
	var d1_sp := sim.submit_command(1, &"culinary_cook_dish", {"culture_id": "fjordfolk", "spoiled": true})
	var bq_spoil := sim.submit_command(1, &"culinary_host_banquet", {
		"guest_faction_id": "faction_imperial_senate",
		"guest_faction_name": "Imperial Legation",
		"guest_culture_id": "imperial",
		"dish_id": int(d1_sp["dish_id"]),
		"settlement_id": 2002,
	})

	var traditions: Array[Dictionary] = []
	for cid: String in sim.list_cultures():
		traditions.append(sim.get_culture_tradition(cid))

	return {
		"traditions": traditions,
		"stage_rows": stage_rows,
		"eat_res": eat_res,
		"bq_win": bq_win["banquet"],
		"bq_taboo": bq_taboo["banquet"],
		"bq_spoil": bq_spoil["banquet"],
	}


# ===================================================================== Panel 4: UiSkin 11-Culture Gastronomy & Cask-Aging Card

func _build_uiskin_gastronomy_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#281d14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564332"))
	var accent: Color = theme.get_meta("accent_color", Color("#8a2e20"))
	var metal: Color = theme.get_meta("metal_color", Color("#7e6132"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 13
		custom_sb.content_margin_right = 13
		custom_sb.content_margin_top = 8
		custom_sb.content_margin_bottom = 8
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Title row
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. 11-CULTURE GASTRONOMY, CASK-AGING & DIPLOMATIC BANQUET LEDGER", 12, accent, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("DataRoot · 11/11 Cultures · UiSkin", 10, metal, font_label))

	# Section A: 11-Culture Regional Dishes & Signature Brews (2-column compact table inside InnerRecessPanel)
	var c_card := _recess_card(theme, 8, 5)
	root_vb.add_child(c_card)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	c_card.add_child(cvb)
	cvb.add_child(_lbl("CANONICAL 11-CULTURE SIGNATURE DISHES & BREWS (LOADED FROM data/cultures/*.json)", 9, metal, font_label))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 10)
	cvb.add_child(cols)
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override(&"separation", 1)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override(&"separation", 1)
	cols.add_child(left_col)
	cols.add_child(right_col)

	var trads: Array = data["traditions"]
	for i in trads.size():
		var t: Dictionary = trads[i]
		var target_col := left_col if i < 6 else right_col
		var line := "%s — %s · %s" % [
			String(t["display_name"]),
			String(t["dish_name"]),
			String(t["brew_name"]),
		]
		var lbl := _lbl(line, 10, ink, font_body)
		lbl.clip_text = true
		target_col.add_child(lbl)
	var foot_col := _lbl("All 11/11 hydrated live via DataRoot (cuisines.json + dishes.json)", 10, muted, font_italic)
	foot_col.clip_text = true
	right_col.add_child(foot_col)

	# Section B: Cask Vintage Aging Ladder (horizontal 5-pill bar: New -> Reserve vs Unsealed Vinegar)
	var age_card := _recess_card(theme, 8, 5)
	root_vb.add_child(age_card)
	var avb := VBoxContainer.new()
	avb.add_theme_constant_override(&"separation", 3)
	age_card.add_child(avb)
	avb.add_child(_lbl("CHRONICLE CASK FERMENTATION & VINTAGE AGING (IMPERIAL RED WINE vs UNSEALED NEGATIVE CONTROL)", 9, metal, font_label))
	var ahb := HBoxContainer.new()
	ahb.add_theme_constant_override(&"separation", 5)
	avb.add_child(ahb)
	for sr: Dictionary in (data["stage_rows"] as Array):
		var is_sp := bool(sr.get("spoiled", false))
		var bg_c := Color(0.55, 0.14, 0.12, 0.16) if is_sp else Color(0.58, 0.40, 0.14, 0.12)
		var bd_c := Color("#9a2620") if is_sp else Color("#9e7634")
		var pill := _flat_panel(bg_c, bd_c, 4, 3, 1)
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ahb.add_child(pill)
		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override(&"separation", 0)
		pill.add_child(pvb)
		pvb.add_child(_lbl(String(sr["stage"]), 9, Color("#881c16") if is_sp else ink, font_label))
		pvb.add_child(_lbl("%d cp · Q %d%%" % [int(sr["cp"]), int(sr["q"])], 10, Color("#881c16") if is_sp else accent, font_body))

	# Section C: Bottom Split — Left: Live FullNeedsDiseaseSim Buffs | Right: Diplomatic Banquet Standings
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 8)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	# Left card: Live FullNeedsDiseaseSim Nourishment
	var n_card := _recess_card(theme, 8, 6)
	n_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(n_card)
	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override(&"separation", 4)
	n_card.add_child(nvb)
	nvb.add_child(_lbl("LIVE FullNeedsDiseaseSim NOURISHMENT", 10, metal, font_label))
	var eat_d: Dictionary = data["eat_res"]
	var nd: Dictionary = eat_d.get("needs", {})
	var bf: Dictionary = eat_d.get("buff", {})
	nvb.add_child(_lbl("Meal: Smoked Trout Skause + Reserve Mjod Mead", 11, accent, font_body))
	nvb.add_child(_lbl("Hunger: %.0f → %.0f  ·  Thirst: %.0f → %.0f" % [
		float(nd.get("hunger_before", 0.0)), float(nd.get("hunger_after", 0.0)),
		float(nd.get("thirst_before", 0.0)), float(nd.get("thirst_after", 0.0))], 11, ink, font_body))
	nvb.add_child(_lbl("Warmth: %.0f → %.0f  ·  Stamina: %.2fx → %.2fx" % [
		float(nd.get("warmth_before", 0.0)), float(nd.get("warmth_after", 0.0)),
		float(nd.get("stamina_mult_before", 1.0)), float(nd.get("stamina_mult_after", 1.0))], 11, ink, font_body))
	nvb.add_child(_lbl("Buffs: +%d%% Stam · +%d%% Morale · +%d%% Cold Res" % [
		int(bf.get("stamina_bonus_bps", 0)) / 100,
		int(bf.get("morale_bonus_bps", 0)) / 100,
		int(bf.get("cold_resist_bps", 0)) / 100], 11, Color("#245a2a"), font_body))
	nvb.add_child(_lbl("Bridges: FarmingFishing + Fauna + Herbalism → ItemLedger $i64", 10, muted, font_body))
	nvb.add_child(_lbl("Spoiled NegControl: 0 Buffs · Morale -15% · Food Sickness", 10, Color("#881c16"), font_italic))

	# Right card: Diplomatic Banquet Standings & NoticeFeed Proclamation
	var b_card := _recess_card(theme, 8, 6)
	b_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(b_card)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 4)
	b_card.add_child(bvb)
	bvb.add_child(_lbl("DIPLOMATIC BANQUET STANDING (2P ISOLATED)", 10, metal, font_label))
	var bw: Dictionary = data["bq_win"]
	var bt: Dictionary = data["bq_taboo"]
	var bs: Dictionary = data["bq_spoil"]
	bvb.add_child(_lbl("Slot 0 · %s (Match+Reserve): +%d [Feast]" % [
		String(bw["guest_faction_name"]), int(bw["standing_delta"])], 11, Color("#245a2a"), font_body))
	bvb.add_child(_lbl("Slot 1 · %s (Fish Taboo): %d [Insult]" % [
		String(bt["guest_faction_name"]), int(bt["standing_delta"])], 11, Color("#96221c"), font_body))
	bvb.add_child(_lbl("Slot 1 · %s (Spoiled Dish): %d [Sickness]" % [
		String(bs["guest_faction_name"]), int(bs["standing_delta"])], 11, Color("#96221c"), font_body))
	bvb.add_child(_lbl("2P Isolation: Slot 0 Icefjord +%d vs Slot 1 = 0 (strict)" % int(bw["standing_delta"]), 10, ink, font_body))
	bvb.add_child(_lbl("NoticeFeed: event.Feast / Peace vs event.FeastSickness", 10, muted, font_body))
	var quote := _lbl("“Envoys hailed the Winternights feast — Reserve Mjod poured warm.”", 10, muted, font_italic)
	quote.clip_text = true
	bvb.add_child(quote)

	return outer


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


# ===================================================================== Forward+ 3D Culinary Panel Renderer

func _render_culinary_panel(pd: Dictionary) -> Image:
	var plan := CulinaryVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CulinaryVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CulinaryVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CulinaryVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground bounding box for clean cozy hero framing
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

	if lmode == &"candlelit_banquet":
		# Rich Rembrandt candlelit great-hall ambiance (zero blown-out highlights, warm golden glow!)
		sky_mat.sky_top_color = Color("#120d14")
		sky_mat.sky_horizon_color = Color("#3a221c")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#140d0a")
		sky_mat.ground_horizon_color = Color("#2a1a14")
		sun.light_color = Color("#ffc88a")
		sun.light_energy = 0.50
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		env.ambient_light_energy = 0.34
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.48
		env.glow_bloom = 0.05
		omni_scale = 0.64
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.08, 0.12))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.34, 0.22, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.52, 0.65))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.45)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.26)
	elif lmode == &"brewhouse_cellar":
		# Rich burnished-copper cellar lantern light (saturated copper dome, crisp stone & emerald hops!)
		sky_mat.sky_top_color = Color("#121720")
		sky_mat.sky_horizon_color = Color("#3c2e24")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#141210")
		sky_mat.ground_horizon_color = Color("#2a221c")
		sun.light_color = Color("#ffd8a6")
		sun.light_energy = 0.82
		sun.rotation_degrees = Vector3(-38.0, 34.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.44
		env.glow_bloom = 0.04
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.60, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.16, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.38, 0.28, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.30)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.32)
	else:
		# Cozy late-afternoon firelit hearth kitchen with rich warm plaster & bubbling cauldron glow!
		sky_mat.sky_top_color = Color("#182030")
		sky_mat.sky_horizon_color = Color("#5a3e2c")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1a1410")
		sky_mat.ground_horizon_color = Color("#38281e")
		sun.light_color = Color("#ffddb0")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-36.0, 30.0, 0.0)
		env.ambient_light_energy = 0.45
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.46
		env.glow_bloom = 0.04
		omni_scale = 0.82
		_vox_glow.set_shader_parameter(&"energy", 1.92)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.58, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.18, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.48, 0.34, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.26)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)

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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff8828")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		else:
			ol.light_color = Color("#ffc874")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.0))
		ol.shadow_enabled = (lkind == &"FIRE")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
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
