extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Dynamic Road Encounters Showcase Capture (1600 x 900)
## for the Dynamic Overworld Encounter, Road Ambush, Wandering Pedlar & Pilgrim Wayshrine Director
## (`game/travel/encounters/`).
##
## Renders into:
##   game/travel/encounters/tests/results/road_encounters_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/encounters/tools/capture_encounters_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 7474747474747474

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/encounters/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.25)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.06, 0.28, 0.5))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.25, 0.18))

	await process_frame
	print("=== REALMGDX DYNAMIC ROAD ENCOUNTERS DIRECTOR FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live RoadEncounterDirector + C++ Chronicle + Weather + Astronomy + Mercenaries + Fauna + ItemLedger + Cartography + NoticeFeed!
	var sim_data := _run_live_road_showcase()
	var royal_arms: Dictionary = sim_data["royal_arms"]
	var outlaw_arms: Dictionary = sim_data["outlaw_arms"]

	# 2. Render Panels 1, 2, 3 in Forward+ MSAA 4x (heroic low-3/4 angles with vibrant sky gradients & full silhouette headroom!)
	print("  [1/4] Rendering Roadside Ambush Barricade at Dusk...")
	var img_ambush := await _render_diorama_panel({
		"mode": &"single",
		"diorama_id": &"roadside_ambush_barricade",
		"seed": 7201,
		"arms": outlaw_arms,
		"lighting": &"dusk_ambush",
		"cam_dir": Vector3(-0.20, 0.21, 0.96),
		"cam_zoom": 2.16,
		"look_offset": Vector3(0.08, 0.08, 0.22),
	})

	print("  [2/4] Rendering Wandering Pedlar Cart in Bright Morning Sun...")
	var img_pedlar := await _render_diorama_panel({
		"mode": &"single",
		"diorama_id": &"wandering_pedlar_cart",
		"seed": 7238,
		"arms": royal_arms,
		"lighting": &"bright_morning",
		"cam_dir": Vector3(0.21, 0.16, 0.96),
		"cam_zoom": 2.14,
		"look_offset": Vector3(0.10, -0.14, 0.10),
	})

	print("  [3/4] Rendering Pilgrim Wayshrine Camp & Overturned Royal Tax Wagon...")
	var img_highway := await _render_diorama_panel({
		"mode": &"wayshrine_wagon",
		"seed": 7311,
		"arms": royal_arms,
		"lighting": &"golden_highway",
		"cam_dir": Vector3(0.03, 0.16, 0.99),
		"cam_zoom": 1.80,
		"look_offset": Vector3(0.05, -0.45, 0.18),
	})

	print("  [4/4] Composing rich parchment UiSkin Wayfarer's Road-Watch & Encounter Dispatch Ledger...")

	# 3. Compose 1600x900 4-panel presentation sheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0e0b08")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#19130d"), Color("#c99d44"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — DYNAMIC OVERWORLD ENCOUNTER, ROAD AMBUSH, WANDERING PEDLAR & PILGRIM WAYSHRINE DIRECTOR", 14, Color("#f7e8c6")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 37 Biomes x 8 Archetypes · Weather + Blood Moon + Mutiny · 2P Isolated · Format-3 $i64", 11, Color("#d4bc8c")))

	var panels_meta := [
		{
			"img": img_ambush,
			"pos": Vector2(10, 48),
			"border": Color("#c94a3c"),
			"label": "1. Roadside Ambush Barricade (Dusk) — Felled Oak Trunk, Cheval-de-Frise, Crates & Outlaw Pennant",
			"tag": "Rutted Highway · Mossy Felled Oak · Sharpened Stakes · Smoldering Lookout Fire · Mutinied Brigand Standard",
		},
		{
			"img": img_pedlar,
			"pos": Vector2(805, 48),
			"border": Color("#48a69e"),
			"label": "2. Wandering Pedlar Cart (Morning Sun) — Patchwork Canopy, Copper Kettles, Curio Box & Signpost",
			"tag": "Matte Patchwork Awning (§3.4) · Hanging Kettles & Lanterns · Cloth Bolts · Locked Brass Curio Box · Milestone",
		},
		{
			"img": img_highway,
			"pos": Vector2(10, 464),
			"border": Color("#d4a448"),
			"label": "3. Pilgrim Wayshrine Camp & Overturned Royal Tax Wagon — Votive Cross, Spilled Coffers & Crown Banner",
			"tag": "Carved Reliquary Cross & Beeswax Candles · Pilgrim Hearth · Canted Tax Cart · Snapped Wheel · Royal Standard",
		},
	]

	for pm: Dictionary in panels_meta:
		var p: Vector2 = pm["pos"]
		var bcol: Color = pm["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.15)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(pm["img"] as Image)
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.06, 0.05, 0.04, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pm["label"]), 12, Color("#f7eed8")))
		cvb.add_child(_lbl(String(pm["tag"]), 10, Color("#d4c5a8")))

	# Panel 4 (Bottom-Right): Rich Parchment UiSkin Wayfarer's Road-Watch & Encounter Dispatch Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#b88e42")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_parchment_dispatch_ledger(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#15100c"), Color("#6b5638"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Roadside Dioramas (4-Way, 0 Floaters, 160/255 Palette, Matte Cloth §3.4) · 37 Biomes x 8 Archetypes · 8 RPG Approaches · ItemLedger + Cartography + NoticeFeed · 2P Isolated", 10, Color("#cfc2a8")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("road_encounters_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Scenario for Panel 4

func _run_live_road_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"advance_days", 25)

	var dir := RoadEncounterDirector.new(SHOWCASE_SEED, 4320, 310, true)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "taiga", 270 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	var astro := AstronomyOmensSim.new(SHOWCASE_SEED, 1440, "clear")
	var merc := MercenaryCompanySim.new(SHOWCASE_SEED, 4320)
	var car := CaravanRouteSim.new(SHOWCASE_SEED, 4320)
	var fauna := FaunaEcologySim.new(SHOWCASE_SEED, 480, true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 310, 4320)
	var carto := CartographySim.new(SHOWCASE_SEED, 4320, 310)

	carto.attach_notice_feed(nf)
	carto.sync_from_chronicle(ch)
	merc.attach_subsystems(nf, wsim)
	merc.sync_from_chronicle(ch)
	car.sync_from_chronicle(ch)
	dir.attach_subsystems(wsim, astro, merc, car, fauna, ledger, carto, nf)
	dir.sync_from_chronicle(ch)

	dir.join_slot(0, 88001, "Warden Rowena", 950, {"combat": 84, "stealth": 74, "parley": 82})
	dir.join_slot(1, 88002, "Vex the Highwayman", 950, {"combat": 76, "stealth": 86, "parley": 66})
	ledger.join_player(0, 88001, "Warden Rowena", "Harrow Ford", "imperial", 950)
	ledger.join_player(1, 88002, "Vex the Highwayman", "Harrow Ford", "clanfolk", 950)
	carto.join_slot(0, 88001, "Warden Rowena", 950, "imperial")
	carto.join_slot(1, 88002, "Vex the Highwayman", 950, "clanfolk")

	var cors := dir.list_corridors()
	var ck0 := String((cors[0] as Dictionary)["corridor_key"])
	var ck1 := String((cors[mini(1, cors.size() - 1)] as Dictionary)["corridor_key"])
	var ck2 := String((cors[mini(2, cors.size() - 1)] as Dictionary)["corridor_key"])
	var ck3 := String((cors[mini(3, cors.size() - 1)] as Dictionary)["corridor_key"])

	# Sample 3 contrasting 37-biome / weather / Blood Moon / mutiny encounter weight regimes!
	var normal_day := 5
	for d in range(1, 90):
		var ev := astro.evaluate_celestial_events_for_day(d)
		if not bool(ev["is_blood_moon"]) and not bool(ev["is_solar_eclipse"]):
			normal_day = d
			break
	var bm_scan := astro.scan_celestial_events(0, 720)
	var bm_day := int(((bm_scan["blood_moons"] as Array)[0] as Dictionary)["total_days"]) if not (bm_scan["blood_moons"] as Array).is_empty() else 14

	# Regime A: Prosperous Temperate Meadow in Clear Spring (normal sky)
	astro.set_time(normal_day * AstronomyOmensSim.TICKS_PER_DAY + 10 * 60, "clear")
	wsim.set_weather_override("clear", "Spring", 10, 55, 180, 175, 0, 800, 0)
	dir.configure_corridor(ck0, {"biome_id": "temperate_meadow", "danger_bp": 1600, "prosperity_bp": 8400, "patrol_bp": 7800, "war_pressure_bp": 0})
	var w_prosper := dir.compute_encounter_weights(ck0, "temperate_meadow")

	# Regime B: Alpine / Taiga Winter Blizzard (normal sky)
	wsim.set_weather_override("blizzard", "Winter", 20, 270, 315, -140, 9600, 22, 0)
	dir.configure_corridor(ck1, {"biome_id": "taiga", "danger_bp": 5400, "prosperity_bp": 4100, "patrol_bp": 3900})
	var w_blizz := dir.compute_encounter_weights(ck1, "taiga")

	# Regime C (Pure Live Blood Moon Omen BEFORE mutiny!): Necropolis Plain under Blood Moon
	astro.set_time(bm_day * AstronomyOmensSim.TICKS_PER_DAY + 22 * 60, "clear")
	wsim.set_weather_override("clear", "Autumn", 22, 65, 210, 75, 0, 620, 0)
	dir.configure_corridor(ck2, {"biome_id": "necropolis_plain", "danger_bp": 6400, "prosperity_bp": 2400, "patrol_bp": 2600, "war_pressure_bp": 2200})
	var w_blood := dir.compute_encounter_weights(ck2, "necropolis_plain")

	# Now trigger a live MercenaryCompanySim mutiny for Regime D (Mutinied War Corridor)!
	merc.join_slot(1, 88099, "Capt. Blackthorne", 4000)
	var ch_m := merc.submit_command(1, &"merc_charter_company", {
		"company_name": "The Red-Thorn Tollmen",
		"culture_id": "clanfolk",
		"pikemen": 10, "crossbowmen": 6, "heavy_lancers": 4, "sappers": 2,
		"initial_ration_days": 1,
		"arms_options": {
			"division": "per_bend",
			"field_primary": "gules",
			"field_secondary": "sable",
			"charge": "sword",
			"charge_tincture": "or",
			"banner_shape": "swallowtail",
		},
	})
	var mid := int(ch_m["company_id"])
	var open_cons := merc.list_contracts("open")
	if not open_cons.is_empty():
		merc.submit_command(1, &"merc_sign_contract", {"company_id": mid, "contract_id": int((open_cons[0] as Dictionary)["contract_id"])})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	merc.submit_command(1, &"merc_pay_and_collect", {"company_id": mid, "action": "skip_payroll"})
	var outlaw_arms: Dictionary = (merc.get_company(mid) as Dictionary)["arms"]

	# Regime D: Mutinied War Corridor in Badlands (normal sky so pure mutiny brigand spike is crystal clear!)
	astro.set_time(normal_day * AstronomyOmensSim.TICKS_PER_DAY + 15 * 60, "clear")
	dir.configure_corridor(ck3, {"biome_id": "badlands", "danger_bp": 8400, "prosperity_bp": 2100, "patrol_bp": 1800, "war_pressure_bp": 4200})
	var w_mutiny := dir.compute_encounter_weights(ck3, "badlands")

	# Execute diverging 2P Road Outcomes (Slot 0 Road-Warden vs Slot 1 Highwayman)
	var e0_wag := dir.roll_encounter(0, ck1, "chalk_downs", {"force_archetype": "overturned_tax_wagon"})
	dir.resolve_encounter(0, int(e0_wag["encounter_id"]), "RESCUE_ESCORTS")
	var e0_shr := dir.roll_encounter(0, ck0, "blossom_vale", {"force_archetype": "pilgrim_wayshrine"})
	dir.resolve_encounter(0, int(e0_shr["encounter_id"]), "BLESS_SHRINE", {"offer_cp": 15})
	var e0_amb := dir.roll_encounter(0, ck2, "mixed_forest", {"force_archetype": "brigand_toll_barricade"})
	dir.resolve_encounter(0, int(e0_amb["encounter_id"]), "COMBAT_CLEAR", {"combat_bonus": 16})

	var e1_ped := dir.roll_encounter(1, ck0, "temperate_meadow", {"force_archetype": "wandering_pedlar"})
	dir.submit_command(1, &"enc_trade_pedlar", {"encounter_id": int(e1_ped["encounter_id"]), "curio_sku": "curio_astrolabe_dial"})
	var e1_wag := dir.roll_encounter(1, ck3, "badlands", {"force_archetype": "overturned_tax_wagon"})
	dir.resolve_encounter(1, int(e1_wag["encounter_id"]), "LOOT_WRECKAGE")

	var royal_arms := HeraldryGenerator.generate_arms(SHOWCASE_SEED, 70101, "imperial", {
		"entity_kind": "royal_treasury",
		"entity_name": "Crown Exchequer Escort",
		"division": "per_pale",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "crown",
		"charge_tincture": "or",
		"banner_shape": "swallowtail",
	})

	var cor_rows: Array[Dictionary] = [
		dir.get_corridor(ck0),
		dir.get_corridor(ck1),
		dir.get_corridor(ck2),
		dir.get_corridor(ck3),
	]

	return {
		"royal_arms": royal_arms,
		"outlaw_arms": outlaw_arms,
		"slot0": dir.get_slot_state(0),
		"slot1": dir.get_slot_state(1),
		"items_s0": ledger.list_items(0).size(),
		"items_s1": ledger.list_items(1).size(),
		"pins_s0": carto.list_pins(0).size(),
		"pins_s1": carto.list_pins(1).size(),
		"notices_s0": nf.get_toasts(0).size(),
		"notices_s1": nf.get_toasts(1).size(),
		"w_prosper": w_prosper,
		"w_blizz": w_blizz,
		"w_blood": w_blood,
		"w_mutiny": w_mutiny,
		"bm_day": bm_day,
		"corridors": cor_rows,
		"total_corridors": dir.corridors.size(),
		"chronicle_date": "Year 1 · Day 25" if dir.chronicle_date.strip_edges().begins_with("y") else dir.chronicle_date,
	}


# ===================================================================== Panel 4: Rich Parchment UiSkin Dispatch Ledger

func _build_parchment_dispatch_ledger(data: Dictionary, w: int, h: int) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink := Color("#23180e")
	var muted := Color("#5b4630")
	var crimson := Color("#8b1e1c")
	var forest := Color("#1e5b32")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#efe2c3")
	sb.border_color = Color("#7c5828")
	sb.set_border_width_all(2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Parchment Illuminated Ledger Header
	var title_hb := HBoxContainer.new()
	title_hb.add_theme_constant_override(&"separation", 5)
	root_vb.add_child(title_hb)
	var tl := _lbl_crisp("4. WAYFARER'S ROAD-WATCH & ENCOUNTER DISPATCH LEDGER", 12, Color("#3a220e"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("37/37 Biomes", Color("#2e5838"), Color("#eef8ec")))
	title_hb.add_child(_pill("Blood Moon Day %d" % int(data["bm_day"]), Color("#7c1c1e"), Color("#fde8e2")))
	title_hb.add_child(_pill("Chronicle · %d Roads" % int(data["total_corridors"]), Color("#284060"), Color("#e8f2fc")))

	# Decorative sepia hairline rule
	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color("#a88652")
	root_vb.add_child(rule)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]

	# 2. Side-by-Side 2-Player Diverging Road Outcomes Cards (with live HeraldryGenerator shields!)
	var cards_hb := HBoxContainer.new()
	cards_hb.add_theme_constant_override(&"separation", 6)
	root_vb.add_child(cards_hb)

	cards_hb.add_child(_build_wayfarer_card(
		data["royal_arms"] as Dictionary,
		"SLOT 0 · HEROIC ROAD-WARDEN (%s)" % String(s0["name"]),
		Color("#e5ebd8"), Color("#3e6e48"), forest, ink,
		"Rescued Tax Wagon (+320cp) · Blessed Shrine · Cleared Barricade",
		"Coin %dcp · Rep %d%% · Notoriety 0%% · Writ $i64 (%d) · Chart Pins %d" % [
			int(s0["coin_cp"]), int(s0["reputation_bp"]) / 100, int(data["items_s0"]), int(data["pins_s0"])]
	))
	cards_hb.add_child(_build_wayfarer_card(
		data["outlaw_arms"] as Dictionary,
		"SLOT 1 · OPPORTUNISTIC HIGHWAYMAN (%s)" % String(s1["name"]),
		Color("#f0dcd4"), Color("#8e2c2a"), crimson, ink,
		"Bought Pedlar Astrolabe (-165cp) · Looted Royal Tax Wagon (+440cp)",
		"Coin %dcp · Notoriety %d%% · BOUNTY %dcp · Curios/Loot %d · Wanted!" % [
			int(s1["coin_cp"]), int(s1["notoriety_bp"]) / 100, int(s1["bounty_cp"]), int(data["items_s1"])]
	))

	# 3. 37-Biome Table Shift & Blood Moon Omen Spike Chart (Crisp Custom Parchment Canvas!)
	var chart_frame := _flat_panel(Color("#f7eed8"), Color("#9a7846"), 4, 3, 1)
	chart_frame.custom_minimum_size = Vector2(0, 148)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(chart_frame)
	var chart := _EncounterShiftChart.new(data["w_prosper"], data["w_blizz"], data["w_blood"], data["w_mutiny"], ink, muted)
	chart.custom_minimum_size = Vector2(0, 140)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(chart)

	# 4. Live Chronicle Road Corridor Hazard Ratings Ledger
	var cor_frame := _flat_panel(Color("#f6edd6"), Color("#8c6b3d"), 6, 3, 1)
	cor_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cor_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(cor_frame)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	cor_frame.add_child(cvb)

	var chdr := HBoxContainer.new()
	cvb.add_child(chdr)
	chdr.add_child(_lbl_crisp("LIVE C++ CHRONICLE ROAD CORRIDOR HAZARD RATINGS (%s)" % String(data["chronicle_date"]), 10, Color("#4a2d12")))
	var csp := Control.new()
	csp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chdr.add_child(csp)
	chdr.add_child(_lbl_crisp("NoticeFeed: S0=%d · S1=%d (Isolated)" % [int(data["notices_s0"]), int(data["notices_s1"])], 9, muted))

	for cor: Dictionary in (data["corridors"] as Array):
		var d_bp := int(cor["danger_bp"])
		var tag_txt := "SAFE"
		var tag_bg := Color("#245e36")
		var tag_fg := Color("#eef8ec")
		var bar_col := Color("#368a4c")
		if d_bp >= 7800:
			tag_txt = "MUTINY"
			tag_bg = Color("#821a1a")
			tag_fg = Color("#fff0ec")
			bar_col = Color("#b82c26")
		elif d_bp >= 5200:
			tag_txt = "DANGER"
			tag_bg = Color("#944816")
			tag_fg = Color("#fff4e4")
			bar_col = Color("#c86622")
		elif d_bp >= 3000:
			tag_txt = "CAUTION"
			tag_bg = Color("#8a6a18")
			tag_fg = Color("#fff8e0")
			bar_col = Color("#ba8c22")

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override(&"separation", 6)
		cvb.add_child(row_hb)
		row_hb.add_child(_pill(tag_txt, tag_bg, tag_fg))
		var rname := String(cor["road_name"]).left(30)
		var bname := String(cor["biome_id"]).replace("_", " ").capitalize()
		var status_note := "Prosperous Trade" if d_bp < 3000 else ("Patrol Escort" if d_bp < 5200 else ("Blood Moon Watch" if d_bp < 7800 else "Red-Thorn Mutiny"))
		var rl := _lbl_crisp("%s  [%s · %s]" % [rname, bname, status_note], 10, ink)
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.clip_text = true
		row_hb.add_child(rl)

		# Inline fixed-point danger bar + exact basis-point readout
		var bar_wrap := Control.new()
		bar_wrap.custom_minimum_size = Vector2(124, 12)
		row_hb.add_child(bar_wrap)
		var track := ColorRect.new()
		track.color = Color("#d8c8a4")
		track.position = Vector2(0, 3)
		track.size = Vector2(124, 7)
		bar_wrap.add_child(track)
		var fill := ColorRect.new()
		fill.color = bar_col
		fill.position = Vector2(0, 3)
		fill.size = Vector2(clampf(float(d_bp) / 10000.0, 0.04, 1.0) * 124.0, 7)
		bar_wrap.add_child(fill)

		var pct_lbl := _lbl_crisp("%2d.%d%% Haz" % [d_bp / 100, (d_bp % 100) / 10], 10, tag_bg)
		pct_lbl.custom_minimum_size = Vector2(72, 0)
		pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row_hb.add_child(pct_lbl)

	return outer


func _build_wayfarer_card(
	arms: Dictionary,
	header: String,
	bg_col: Color,
	border_col: Color,
	hdr_col: Color,
	ink_col: Color,
	line1: String,
	line2: String
) -> PanelContainer:
	var pc := _flat_panel(bg_col, border_col, 5, 3, 1)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.custom_minimum_size = Vector2(0, 68)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 6)
	pc.add_child(hb)

	var shield_tex := HeraldryGenerator.render_shield_texture(arms, 46, 54)
	var tr := TextureRect.new()
	tr.texture = shield_tex
	tr.custom_minimum_size = Vector2(44, 52)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 2)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var hl := _lbl_crisp(header, 9, hdr_col)
	hl.clip_text = true
	vb.add_child(hl)
	var l1 := _lbl_crisp(line1, 9, ink_col)
	l1.clip_text = true
	vb.add_child(l1)
	var l2 := _lbl_crisp(line2, 9, ink_col.lightened(0.14))
	l2.clip_text = true
	vb.add_child(l2)
	return pc


class _EncounterShiftChart extends Control:
	var _w_prosper: Dictionary
	var _w_blizz: Dictionary
	var _w_blood: Dictionary
	var _w_mutiny: Dictionary
	var _ink: Color
	var _muted: Color

	func _init(wp: Dictionary, wb: Dictionary, wbm: Dictionary, wmut: Dictionary, ink: Color, muted: Color) -> void:
		_w_prosper = wp
		_w_blizz = wb
		_w_blood = wbm
		_w_mutiny = wmut
		_ink = ink
		_muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf2de"), true)

		draw_string(font, Vector2(6.0, 12.0), "37-BIOME DECK SHIFTS: PROSPERITY vs WINTER BLIZZARD vs BLOOD MOON OMEN vs MERCENARY MUTINY", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#4a2d12"))

		var leg := [
			["Pedlar+Shrine", Color("#2a7e5c")],
			["Storm+Wolves", Color("#3b6ea5")],
			["Brigand/Wagon", Color("#c46a1e")],
			["Blood Revenant", Color("#9a1822")],
			["Patrol", Color("#766858")],
		]
		var lx := 8.0
		var ly := 26.0
		for item: Array in leg:
			draw_rect(Rect2(lx, ly - 8.0, 9.0, 9.0), item[1] as Color, true)
			draw_rect(Rect2(lx, ly - 8.0, 9.0, 9.0), Color("#3a2a1a"), false, 1.0)
			draw_string(font, Vector2(lx + 12.0, ly), String(item[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, _ink)
			lx += 118.0 if String(item[0]).length() > 8 else 82.0

		var wp_bp: Dictionary = _w_prosper["weights_bp"]
		var wb_bp: Dictionary = _w_blizz["weights_bp"]
		var wbm_bp: Dictionary = _w_blood["weights_bp"]
		var wmu_bp: Dictionary = _w_mutiny["weights_bp"]

		var p_storm_wolf := (int(wb_bp.get("stranded_merchant_storm", 0)) + int(wb_bp.get("wolf_pack_stalk", 0))) / 100
		var p_rev := int(wbm_bp.get("blood_moon_revenant", 0)) / 100
		var p_brig := (int(wmu_bp.get("brigand_toll_barricade", 0)) + int(wmu_bp.get("overturned_tax_wagon", 0))) / 100

		var rows := [
			["Clear Meadow (Safe)", wp_bp, "Revenant: 0% (Gated)", Color("#235e3c")],
			["Taiga Winter Blizzard", wb_bp, "Storm+Wolves: %d%%!" % p_storm_wolf, Color("#234d7a")],
			["Necropolis Blood Moon", wbm_bp, "OMEN SPIKE: %d%%!" % p_rev, Color("#8a141c")],
			["Badlands Mutiny Road", wmu_bp, "Brigand+Wagon: %d%%!" % p_brig, Color("#964212")],
		]

		var bar_x := 160.0
		var bar_w := w - 310.0
		var bar_h := 18.0
		var row_y0 := 37.0
		var row_step := 25.0

		for ri in rows.size():
			var r: Array = rows[ri]
			var wb: Dictionary = r[1]
			var y := row_y0 + float(ri) * row_step

			draw_string(font, Vector2(8.0, y + 13.0), String(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, _ink)

			var p_peace := int(wb.get("wandering_pedlar", 0)) + int(wb.get("pilgrim_wayshrine", 0))
			var p_wild := int(wb.get("stranded_merchant_storm", 0)) + int(wb.get("wolf_pack_stalk", 0))
			var p_brig_r := int(wb.get("brigand_toll_barricade", 0)) + int(wb.get("overturned_tax_wagon", 0))
			var p_rev_r := int(wb.get("blood_moon_revenant", 0))
			var p_pat := maxi(0, 10000 - p_peace - p_wild - p_brig_r - p_rev_r)

			var segs := [
				[p_peace, Color("#2a7e5c")],
				[p_wild, Color("#3b6ea5")],
				[p_brig_r, Color("#c46a1e")],
				[p_rev_r, Color("#9a1822")],
				[p_pat, Color("#766858")],
			]

			var cx := bar_x
			for seg: Array in segs:
				var bp := int(seg[0])
				if bp <= 0:
					continue
				var sw := bar_w * (float(bp) / 10000.0)
				draw_rect(Rect2(cx, y, sw, bar_h), seg[1] as Color, true)
				if sw >= 30.0:
					var pct_s := "%d%%" % (bp / 100)
					draw_string(font, Vector2(cx + 4.0, y + 13.0), pct_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#fbf6ea"))
				cx += sw
			draw_rect(Rect2(bar_x, y, bar_w, bar_h), Color("#4a3622"), false, 1.2)
			draw_string(font, Vector2(bar_x + bar_w + 8.0, y + 13.0), String(r[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, r[3] as Color)


# ===================================================================== Forward+ 3D Roadside Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var origin: Vector3i
	var lot: Vector3i
	var res: Dictionary

	if pd["mode"] == &"wayshrine_wagon":
		lot = Vector3i(234, 86, 110)
		origin = Vector3i(10, RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = RoadEncounterVoxelBuilder.build_wayshrine_and_wagon_vignette(vol, origin, pd["arms"] as Dictionary, int(pd["seed"]))
	else:
		var plan := RoadEncounterVoxelBuilder.plan_for({
			"diorama_id": pd["diorama_id"],
			"seed": int(pd["seed"]),
			"facing": Vector3i(0, 0, 1),
			"arms": pd["arms"],
		})
		lot = plan["lot_size"]
		origin = Vector3i(10, RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
		vol.create(Vector3i(lot.x + 20, lot.y + RoadEncounterVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
		res = RoadEncounterVoxelBuilder.build(plan, vol, origin)

	vol.bake_sky()

	# Compute tight above-ground bounding box for commanding hero framing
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
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"dusk_ambush":
		# Seamless indigo-amber twilight ambush sky (ground_horizon == sky_horizon -> zero horizon seam!)
		sky_mat.sky_top_color = Color("#121d3b")
		sky_mat.sky_horizon_color = Color("#8f523a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#241914")
		sky_mat.ground_horizon_color = Color("#8f523a")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#ffc88a")
		sun.light_energy = 1.12
		sun.rotation_degrees = Vector3(-24.0, 32.0, 0.0)
		fill.light_color = Color("#6f98cc")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
		env.ambient_light_energy = 0.60
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 1.30
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.42, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.15, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.60, 0.32, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.79, 0.56, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"bright_morning":
		# Seamless cobalt-azure morning sky (ground_horizon == sky_horizon -> zero horizon seam!)
		sky_mat.sky_top_color = Color("#1b4c88")
		sky_mat.sky_horizon_color = Color("#9cc6e0")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#344c44")
		sky_mat.ground_horizon_color = Color("#9cc6e0")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#fff3d8")
		sun.light_energy = 1.38
		sun.rotation_degrees = Vector3(-36.0, -28.0, 0.0)
		fill.light_color = Color("#92c2ec")
		fill.light_energy = 0.50
		fill.rotation_degrees = Vector3(-18.0, 148.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.03
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 1.00
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.59, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.38, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.80, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Seamless golden afternoon sky (ground_horizon == sky_horizon -> zero horizon seam!)
		sky_mat.sky_top_color = Color("#18325e")
		sky_mat.sky_horizon_color = Color("#bf8852")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#382b1e")
		sky_mat.ground_horizon_color = Color("#bf8852")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#ffdfa8")
		sun.light_energy = 1.30
		sun.rotation_degrees = Vector3(-31.0, 26.0, 0.0)
		fill.light_color = Color("#82acd8")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
		env.ambient_light_energy = 0.63
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 1.08
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.52, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.25, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.52, 0.32))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.87, 0.66, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.12)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)

	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)
	svp.add_child(sun)
	svp.add_child(fill)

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
			ol.light_color = Color("#ff8a36")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffd682")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 12.0))
		ol.shadow_enabled = true
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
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


func _pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = fg.darkened(0.32)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	pc.add_theme_stylebox_override(&"panel", sb)
	pc.add_child(_lbl_crisp(text, 9, fg))
	return pc


func _lbl_crisp(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", ThemeDB.fallback_font)
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
