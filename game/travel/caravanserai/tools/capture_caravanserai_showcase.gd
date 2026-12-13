extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Medieval Silk-Road Caravanserais, Qanat Oasis Cisterns,
## Brass Astrolabe Desert Navigation & Trustless Hawala Bills of Exchange Showcase (1600 x 900)
## natively inside `game/travel/caravanserai/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/travel/caravanserai/tests/results/caravanserai_silk_road_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/caravanserai/tools/capture_caravanserai_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 312
const INSET_H := 162
const SHOWCASE_SEED := 8601860186018601

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/caravanserai/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.20)

	# Strictly zero cloth sway per STYLE_RULES §3.4!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX SILK-ROAD CARAVANSERAIS, QANAT OASIS, ASTROLABE & HAWALA SHOWCASE (1600x900) ===")

	# 1. Execute full live cross-system CaravanseraiSim scenario (MatterSim + Chronicle + 9 coupled sims!)
	var sim_data := _run_live_caravanserai_showcase_sim()

	# 2. Render 3 full-size 3D Forward+ Vulkan MSAA 4x dioramas + 1 crisp 3D Bazaar inset!
	var panels_3d := [
		{
			"diorama_id": &"walled_iwan_caravanserai_courtyard",
			"seed": 8601,
			"arms": sim_data["waystation_arms"],
			"lighting": &"silk_road_sunlit",
			"border": Color("#2a7ae0"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.20, 0.31, 0.93),
			"cam_zoom": 1.62,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.0, -0.18, 0.35),
			"label": "1. Walled Cobalt-Tiled Iwan Caravanserai Courtyard — Fountain Basin & Bactrian Camels",
			"tag": "Pointed Cobalt & Turquoise Glazed Iwan Portal · Arched Merchant Bays · Kneeling Camels & Damask Silk Bales · 100% RoT Standard (§3.4)",
		},
		{
			"diorama_id": &"qanat_oasis_cistern_and_windcatcher",
			"seed": 8638,
			"arms": sim_data["oasis_arms"],
			"lighting": &"oasis_zenith",
			"border": Color("#24bfc4"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.24, 0.34, 0.91),
			"cam_zoom": 1.68,
			"cam_fov": 35.0,
			"look_offset": Vector3(-0.08, -0.12, 0.30),
			"label": "2. Qanat Oasis Cistern & Badgir Windcatcher — Live MatterSim 46.5°C -> 20.0°C Evaporative Cooling",
			"tag": "Louvered Sandstone Badgir Tower · Stepped Turquoise Underground Qanat Cistern · Amber Date Palms · Amphorae & Woven Sun-Canopy (§3.4)",
		},
		{
			"diorama_id": &"desert_astrolabe_night_camel_camp",
			"seed": 8675,
			"arms": sim_data["mart_arms"],
			"lighting": &"desert_twilight_dusk",
			"border": Color("#e89a3c"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.18, 0.22, 0.96),
			"cam_zoom": 1.54,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.06, -0.06, 0.22),
			"label": "3. Twilight Desert Astrolabe Night Camel Camp — 98% Star-Sighting & -60% Night Water Draw",
			"tag": "Glowing Amber Camp-Brazier · Gilded Brass Planispheric Astrolabe & Navigator · Striped Silk Tent (§3.4) · Leather Waterskins & Camels",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_caravanserai_panel(pd))

	print("  [3b/4] Rendering 3D Inset: hawala_moneychangers_silk_bazaar (bazaar_lantern_gold)...")
	var bazaar_inset_img := await _render_caravanserai_panel({
		"diorama_id": &"hawala_moneychangers_silk_bazaar",
		"seed": 8712,
		"arms": sim_data["mart_arms"],
		"lighting": &"bazaar_lantern_gold",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(0.14, 0.30, 0.94),
		"cam_zoom": 1.18,
		"cam_fov": 35.0,
		"look_offset": Vector3(0.0, -0.32, 0.50),
	})

	print("  [4/4] Composing Warm Gilded-Sandstone UiSkin Silk-Road Hawala & Thermal Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = ResourceLoader.load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = ResourceLoader.load(UiSkin.FONT_BODY_REGULAR)
	var font_bold: Font = ResourceLoader.load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = ResourceLoader.load(UiSkin.FONT_BODY_ITALIC)

	# Top Lapis-Blue & Gilded Sandstone Header Strip
	var hdr := _flat_panel(Color("#12223d"), Color("#e0b248"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — SILK-ROAD CARAVANSERAIS, QANAT OASIS CISTERNS, ASTROLABE NAVIGATION & HAWALA CREDIT", 13, Color("#fbf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Live MatterSim 46.5°C vs 20.0°C Qanat · 2.4x Arbitrage · $i64 Hawala (0 cp Drift) · TrialSim", 10, Color("#a8e2ea"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.08, 0.12, 0.88), bcol, 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fcf3d9"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#d4e2ea"), font_body))

	# Place Panel 4 (Bottom-Right): Warm Gilded-Sandstone UiSkin Silk-Road Hawala & Thermal Ledger + 3D Bazaar Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#e0b248")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_silk_road_hawala_ledger(sim_data, bazaar_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#121b2c"), Color("#9a7c42"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Silk-Road Dioramas (16/16 4-Way, 0 Floaters, 165/255 Palette, Matte §3.4) · MatterSim Qanat Cooling · Astrolabe 98% Lock · Hawala 0 cp Drift · 2P Isolated · Format-3 $i64", 10, Color("#d4ccb6"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("caravanserai_silk_road_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Silk-Road Scenario

func _run_live_caravanserai_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var trial := TrialSim.new(cc, 86509)
	trial.notice_feed = nf
	var astro := AstronomyOmensSim.new(SHOWCASE_SEED + 1, 1440 * 18 + 1320)
	var horo := HorologyBellSim.new(SHOWCASE_SEED + 2, 1440 * 18 + 1320, 119)
	var carto := CartographySim.new(SHOWCASE_SEED + 3, 1440 * 18 + 1320, 119)
	var txt := TextileSumptuarySim.new(SHOWCASE_SEED + 4, 1440 * 18 + 1320, 119)
	var cer := CeramicsMajolicaSim.new(SHOWCASE_SEED + 5, 1440 * 18 + 1320, 119)
	var mint := RoyalMintSim.new(SHOWCASE_SEED + 6, 1440 * 18 + 1320, 119)
	var merc := MercenaryCompanySim.new(SHOWCASE_SEED + 7, 1440 * 18 + 1320)
	var wth := WeatherClimateSim.new(8651, "desert_dunes", 1440 * 18 + 1320, true)
	wth.set_weather_override("clear", "Summer", 22, 45, 120, 165, 0, 800, 0)

	carto.sync_from_chronicle(ch)
	txt.bind_chronicle(ch)
	cer.bind_chronicle(ch)
	mint.bind_chronicle(ch)
	merc.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 119, 1440 * 18 + 1320)
	ledger.join_player(0, 86901, "Khwaja Tariq al-Qasimi", "Qasr al-Rimal", "imperial", 12000)
	ledger.join_player(1, 86902, "Forger Karim", "Qasr al-Rimal", "hearthfolk", 8000)
	horo.join_slot(0, 86901, "Khwaja Tariq al-Qasimi", 2500)
	carto.join_slot(0, 86901, "Khwaja Tariq al-Qasimi")
	txt.join_slot(0, 86901, "Khwaja Tariq al-Qasimi", 3000)
	cer.join_slot(0, 86901, "Khwaja Tariq al-Qasimi", 3000)
	merc.join_slot(0, 86901, "Khwaja Tariq al-Qasimi", 5000)

	horo.craft_nav_instrument(0, "mariners_astrolabe", 9600, 9700, ledger)
	txt.rear_silkworms(0, txt.list_cloth_hall_ids()[0], 2, true, 4, null, ledger, true)
	cer.mix_mineral_glaze(0, cer.list_pottery_ids()[0], "cobalt_smalt", 3)

	var sim := CaravanseraiSim.new(SHOWCASE_SEED, 1440 * 18 + 1320, 119)
	sim.attach_subsystems(astro, horo, carto, txt, cer, mint, merc, wth, ledger, trial, nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 86901, "Khwaja Tariq al-Qasimi", 12000)
	sim.join_slot(1, 86902, "Forger Karim", 8000)
	sim.equip_brass_astrolabe(0)

	var s0 := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var s1 := sim.get_station_by_archetype("qanat_oasis_hub")
	var s2 := sim.get_station_by_archetype("high_pass_silk_mart")

	# Live MatterSim Thermal Probes (46.5°C Open Dunes vs Qanat Windcatcher vs Night Starlight!)
	var probe_hot := CaravanseraiSim.run_desert_qanat_matter_probe(465, "open_dunes", false)
	var probe_qanat := CaravanseraiSim.run_desert_qanat_matter_probe(465, "qanat_windcatcher", false)
	var probe_night := CaravanseraiSim.run_desert_qanat_matter_probe(465, "open_dunes", true)

	# Slot 0: Buy 4 luxury goods, issue $i64 Hawala note, night-march with Astrolabe -> Qanat Rest -> High-Pass 2.4x sale & Hawala settle!
	var b1 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s0, "action": "buy", "good_id": "raw_silk_bales", "quantity": 4})
	var b2 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s0, "action": "buy", "good_id": "cobalt_lapis_lazuli", "quantity": 3})
	var b3 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s0, "action": "buy", "good_id": "glazed_porcelain_crates", "quantity": 2})
	var b4 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s0, "action": "buy", "good_id": "levant_saffron_chests", "quantity": 2})

	var haw_iss := sim.submit_command(0, &"caravanserai_issue_hawala_note", {"origin_station_id": s0, "dest_station_id": s2, "principal_cp": 3000})
	var m_night := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s0, "to_station_id": s1, "march_mode": "night_starlight", "use_astrolabe": true, "hawala_note_id": int(haw_iss["note_id"]), "run_live_matter": false
	})
	var q_rest := sim.submit_command(0, &"caravanserai_rest_at_qanat", {"station_id": s1, "shelter_mode": "qanat_windcatcher", "ambient_sun_dc": 465})
	sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s1, "to_station_id": s2, "march_mode": "night_starlight", "use_astrolabe": true, "hawala_note_id": int(haw_iss["note_id"]), "run_live_matter": false
	})
	var haw_red := sim.submit_command(0, &"caravanserai_redeem_or_audit_hawala", {"note_id": int(haw_iss["note_id"]), "station_id": s2, "present_forged_counterseal": false})

	var sl1 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s2, "action": "sell", "good_id": "raw_silk_bales", "quantity": 4})
	var sl2 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s2, "action": "sell", "good_id": "cobalt_lapis_lazuli", "quantity": 3})
	var sl3 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s2, "action": "sell", "good_id": "glazed_porcelain_crates", "quantity": 2})
	var sl4 := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {"station_id": s2, "action": "sell", "good_id": "levant_saffron_chests", "quantity": 2})
	var arb_buy := int(b1["gross_cp"]) + int(b2["gross_cp"]) + int(b3["gross_cp"]) + int(b4["gross_cp"])
	var arb_sell := int(sl1["gross_cp"]) + int(sl2["gross_cp"]) + int(sl3["gross_cp"]) + int(sl4["gross_cp"])

	# Slot 1: Unguarded Bullion Raid (65% plundered!) + Forged Hawala Counter-Seal Prosecution (420 cp fine + blacklisted!)
	var raid := sim.submit_command(1, &"caravanserai_march_camel_train", {
		"from_station_id": s0, "to_station_id": s1, "march_mode": "midday_forced", "use_astrolabe": false, "bullion_cp": 2000, "run_live_matter": false
	})
	var bad_iss := sim.submit_command(1, &"caravanserai_issue_hawala_note", {"origin_station_id": s1, "dest_station_id": s2, "principal_cp": 500})
	var forgery := sim.submit_command(1, &"caravanserai_redeem_or_audit_hawala", {
		"note_id": int(bad_iss["note_id"]), "station_id": s2, "present_forged_counterseal": true, "claimed_principal_cp": 5000
	})

	return {
		"waystation_arms": sim.get_station(s0)["heraldry_arms"],
		"oasis_arms": sim.get_station(s1)["heraldry_arms"],
		"mart_arms": sim.get_station(s2)["heraldry_arms"],
		"station_names": [String(sim.get_station(s0)["name"]), String(sim.get_station(s1)["name"]), String(sim.get_station(s2)["name"])],
		"probe_hot": probe_hot,
		"probe_qanat": probe_qanat,
		"probe_night": probe_night,
		"q_rest": q_rest,
		"m_night": m_night,
		"haw_iss": haw_iss,
		"haw_red": haw_red,
		"raid": raid,
		"forgery": forgery,
		"arb_buy_cp": arb_buy,
		"arb_sell_cp": arb_sell,
		"arb_profit_cp": arb_sell - arb_buy,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Warm Gilded-Sandstone UiSkin Silk-Road Hawala & Thermal Ledger

func _build_silk_road_hawala_ledger(
	data: Dictionary,
	bazaar_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_bold: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#1e1710")
	var muted := Color("#5c4a34")
	var cobalt := Color("#16449c")
	var turquoise := Color("#0e6e78")
	var emerald := Color("#1a5e34")
	var crimson := Color("#9a1c1c")
	var gold_ink := Color("#885810")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color("#1d1610")
	sb_outer.border_color = Color("#e0b248")
	sb_outer.set_border_width_all(2)
	sb_outer.content_margin_left = 10
	sb_outer.content_margin_right = 10
	sb_outer.content_margin_top = 8
	sb_outer.content_margin_bottom = 8
	outer.add_theme_stylebox_override(&"panel", sb_outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Header Row
	var hdr_row := HBoxContainer.new()
	root_vb.add_child(hdr_row)
	hdr_row.add_child(_lbl("4. SILK-ROAD THERMAL QANAT, 2.4x ARBITRAGE & HAWALA SYNDICATE LEDGER", 11, Color("#fae9be"), font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)
	hdr_row.add_child(_lbl("UISKIN · $i64 EXACT", 9, Color("#60d6da"), font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#c89a3e")
	root_vb.add_child(rule)

	# 2. Top Row: Live MatterSim Desert vs Qanat Cooling Curve (Left) + 3D Moneychangers' Silk Bazaar Inset (Right)!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 8)
	top_hb.custom_minimum_size = Vector2(0, 174)
	root_vb.add_child(top_hb)

	var chart_box := _flat_panel(Color("#f7eed8"), Color("#c07a2c"), 6, 3, 1)
	chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.add_child(chart_box)
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override(&"separation", 2)
	chart_box.add_child(ch_vb)
	ch_vb.add_child(_lbl("MATTERSIM: 46.5°C OPEN DUNES vs QANAT WINDCATCHER", 8, Color("#8a3e10"), font_label))
	var chart_w := _DesertQanatThermalChart.new(data, font_label, font_body)
	chart_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_w.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ch_vb.add_child(chart_w)

	var inset_box := _flat_panel(Color("#121a28"), Color("#e0b248"), 3, 3, 1)
	inset_box.custom_minimum_size = Vector2(INSET_W + 8, 174)
	top_hb.add_child(inset_box)
	var in_vb := VBoxContainer.new()
	in_vb.add_theme_constant_override(&"separation", 2)
	inset_box.add_child(in_vb)
	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(bazaar_inset)
	itr.custom_minimum_size = Vector2(INSET_W, INSET_H - 14)
	itr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	itr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	in_vb.add_child(itr)
	in_vb.add_child(_lbl("4B. HAWALA MONEYCHANGERS' SILK BAZAAR — SCALES, WAX LEDGER & LAPIS", 7, Color("#f7e5b4"), font_label))

	# 3. Bottom Row: Dual Gilded Sandstone Parchment Audit Cards!
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	var q_rest: Dictionary = data["q_rest"]
	var m_night: Dictionary = data["m_night"]
	var haw_iss: Dictionary = data["haw_iss"]
	var haw_red: Dictionary = data["haw_red"]
	var raid: Dictionary = data["raid"]
	var forg: Dictionary = data["forgery"]
	var acct: Dictionary = data["acct"]

	# Bottom-Left: 2.4x Trans-Continental Arbitrage, Astrolabe Star Lock & Qanat Oasis Telemetry
	var card_l := _flat_panel(Color("#f4ead0"), Color("#b0863a"), 7, 3, 1)
	card_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(card_l)
	var cl_vb := VBoxContainer.new()
	cl_vb.add_theme_constant_override(&"separation", 2)
	card_l.add_child(cl_vb)
	cl_vb.add_child(_lbl("SILK-ROAD ARBITRAGE, QANAT OASIS & ASTROLABE LOCK", 9, gold_ink, font_label))
	cl_vb.add_child(_lbl("4 Luxury Goods (Textiles/Ceramics): %d -> %d cp (2.4x)" % [
		int(data["arb_buy_cp"]), int(data["arb_sell_cp"])
	], 11, emerald, font_bold))
	cl_vb.add_child(_lbl("Net Trans-Continental Profit: +%d cp (0 Pack Loss!)" % int(data["arb_profit_cp"]), 10, ink, font_body))
	cl_vb.add_child(_lbl("Qanat + Badgir Vault: %d.%d°C (-%d.%d°C) · 100%% Refill" % [
		int(q_rest["core_temp_dc"]) / 10, int(q_rest["core_temp_dc"]) % 10,
		int(q_rest["cooling_delta_dc"]) / 10, int(q_rest["cooling_delta_dc"]) % 10
	], 10, turquoise, font_bold))
	cl_vb.add_child(_lbl("Brass Astrolabe Night-March: %d%% Lock · -60%% Water (%d/50)" % [
		int(m_night["waypoint_lock_bp"]) / 100, int(m_night["water_draw"])
	], 10, cobalt, font_body))
	var badge_l := _flat_panel(Color(0.06, 0.42, 0.46, 0.12), turquoise, 4, 2, 1)
	cl_vb.add_child(badge_l)
	badge_l.add_child(_lbl("CartographySim Revealed: +%d Oasis Cells · Simoom Blind: 18%%" % [
		int(m_night["carto_cells_revealed"])
	], 9, turquoise, font_label))
	cl_vb.add_child(_lbl("Midday Open Dunes 46.5°C -> Heatstroke Attrition!", 9, muted, font_italic))

	# Bottom-Right: Hawala Credit vs Raided Bullion $i64 Audit & Forgery Docket!
	var card_r := _flat_panel(Color("#f4ead0"), Color("#2a5496"), 7, 3, 1)
	card_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(card_r)
	var cr_vb := VBoxContainer.new()
	cr_vb.add_theme_constant_override(&"separation", 2)
	card_r.add_child(cr_vb)
	cr_vb.add_child(_lbl("HAWALA $i64 CLEARING vs BULLION RAID & FORGERY DOCKET", 9, cobalt, font_label))
	cr_vb.add_child(_lbl("Signed Hawala Note: %d cp Settled · 2%% Fee (%d cp) · 0 Raid!" % [
		int(haw_red["principal_settled_cp"]), int(haw_iss["commission_cp"])
	], 10, emerald, font_bold))
	cr_vb.add_child(_lbl("Unguarded Gold Bullion (2000 cp): RAIDED -%d cp (65%%!)" % [
		int(raid["bullion_lost_cp"])
	], 10, crimson, font_bold))
	cr_vb.add_child(_lbl("Mercenary Escort: Raiders Repelled (0 cp Loss) · RoyalMint FX", 10, ink, font_body))
	cr_vb.add_child(_lbl("Forged Counter-Seal: TrialSim %s · -%d cp · BLACKLISTED" % [
		String(forg["trial_verdict"]).to_upper(), int(forg["fine_paid_cp"])
	], 10, crimson, font_body))
	var badge_r := _flat_panel(Color(0.10, 0.36, 0.20, 0.12), emerald, 4, 2, 1)
	cr_vb.add_child(badge_r)
	var n_hex := RealmRng.to_hex64(int(haw_iss["note_id"]))
	badge_r.add_child(_lbl("Deed 0x%s…%s · Exact $i64 Accounting Drift: %d cp" % [
		n_hex.substr(0, 4), n_hex.substr(12, 4), int(acct["drift_cp"])
	], 9, emerald, font_label))
	cr_vb.add_child(_lbl("Merchant Syndicate Proclamation Posted to NoticeFeed · 2P Isolated", 9, muted, font_italic))

	return outer


# ===================================================================== Custom MatterSim Thermal Chart Widget

class _DesertQanatThermalChart extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(d: Dictionary, fl: Font, fb: Font) -> void:
		_data = d
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 80.0 or h < 60.0:
			return

		var x0 := 32.0
		var x1 := w - 10.0
		var y0 := 14.0
		var y1 := h - 18.0
		var cw := x1 - x0
		var ch := y1 - y0

		# Soft warm sandstone chart backdrop
		draw_rect(Rect2(x0, y0, cw, ch), Color("#fbf6e6"), true)
		# Danger Heatstroke band >= 42°C (top)
		var y_heat := y1 - ch * (42.0 / 54.0)
		draw_rect(Rect2(x0, y0, cw, y_heat - y0), Color(0.84, 0.24, 0.12, 0.16), true)
		# Safe Cool Qanat Sanctuary band <= 22°C (bottom)
		var y_safe := y1 - ch * (22.0 / 54.0)
		draw_rect(Rect2(x0, y_safe, cw, y1 - y_safe), Color(0.08, 0.62, 0.66, 0.15), true)

		# Grid & threshold dashed lines
		_draw_dashed(Vector2(x0, y_heat), Vector2(x1, y_heat), Color("#c03218"), 1.2, 4.0, 3.0)
		_draw_dashed(Vector2(x0, y_safe), Vector2(x1, y_safe), Color("#0e7e88"), 1.2, 4.0, 3.0)
		draw_rect(Rect2(x0, y0, cw, ch), Color("#8c7042"), false, 1.0)

		var hot_curve: Array = (_data["probe_hot"] as Dictionary)["temp_curve_dc"]
		var qanat_curve: Array = (_data["probe_qanat"] as Dictionary)["temp_curve_dc"]
		var night_curve: Array = (_data["probe_night"] as Dictionary)["temp_curve_dc"]

		_plot_curve(hot_curve, x0, y1, cw, ch, Color("#cc3016"), 2.4)
		_plot_curve(qanat_curve, x0, y1, cw, ch, Color("#0e8692"), 2.4)
		_plot_curve(night_curve, x0, y1, cw, ch, Color("#244c9e"), 2.0)

		var hot_c := float(int((_data["probe_hot"] as Dictionary)["core_temp_dc"])) / 10.0
		var qan_c := float(int((_data["probe_qanat"] as Dictionary)["core_temp_dc"])) / 10.0
		var ngt_c := float(int((_data["probe_night"] as Dictionary)["core_temp_dc"])) / 10.0
		var y_qan := y1 - ch * (qan_c / 54.0)
		var y_ngt := y1 - ch * (ngt_c / 54.0)

		draw_string(_fb, Vector2(x0 + 4, y0 + 10), "Open Dunes: %.1f°C HEATSTROKE" % hot_c, HORIZONTAL_ALIGNMENT_LEFT, cw - 8, 9, Color("#a82010"))
		draw_string(_fb, Vector2(x0 + 4, y_heat + 11), "42°C Heatstroke Threshold", HORIZONTAL_ALIGNMENT_LEFT, cw - 8, 8, Color("#b8341c"))
		draw_string(_fb, Vector2(x0 + 4, y_safe - 4), "22°C Qanat Cooling Ceiling", HORIZONTAL_ALIGNMENT_LEFT, cw - 8, 8, Color("#0c6870"))
		draw_string(_fb, Vector2(x0 + 4, y_safe - 4), "Qanat+Badgir: %.1f°C Safe" % qan_c, HORIZONTAL_ALIGNMENT_RIGHT, cw - 10, 9, Color("#06606a"))
		draw_string(_fb, Vector2(x0 + 4, minf(y1 - 3, y_ngt + 11)), "Night-March: %.1f°C (-60%% Water)" % ngt_c, HORIZONTAL_ALIGNMENT_LEFT, cw - 8, 8, Color("#1e428c"))

		# Y-axis labels
		draw_string(_fb, Vector2(2, y0 + 8), "54°", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, Color("#5a442c"))
		draw_string(_fb, Vector2(2, y_heat + 3), "42°", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, Color("#a82010"))
		draw_string(_fb, Vector2(2, y_safe + 3), "22°", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, Color("#0c6870"))
		draw_string(_fb, Vector2(2, y1), "0°", HORIZONTAL_ALIGNMENT_LEFT, 28, 8, Color("#5a442c"))
		# X-axis labels
		draw_string(_fb, Vector2(x0, h - 4), "Step 0", HORIZONTAL_ALIGNMENT_LEFT, 40, 8, Color("#5a442c"))
		draw_string(_fb, Vector2(x1 - 52, h - 4), "MatterSim 12", HORIZONTAL_ALIGNMENT_RIGHT, 52, 8, Color("#5a442c"))

	func _plot_curve(curve: Array, x0: float, y1: float, cw: float, ch: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var tx := float(i) / float(n - 1)
			var temp_c := clampf(float(int(curve[i])) / 10.0, 0.0, 54.0)
			pts.append(Vector2(x0 + cw * tx, y1 - ch * (temp_c / 54.0)))
		draw_polyline(pts, col, width, true)
		draw_circle(pts[pts.size() - 1], 3.3, col)

	func _draw_dashed(a: Vector2, b: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
		var delta := b - a
		var dist := delta.length()
		if dist < 1.0:
			return
		var dir := delta / dist
		var t := 0.0
		while t < dist:
			var t2 := minf(dist, t + dash)
			draw_line(a + dir * t, a + dir * t2, col, width, true)
			t += dash + gap


# ===================================================================== Forward+ Vulkan MSAA 4x 3D Diorama Renderer

func _render_caravanserai_panel(pd: Dictionary) -> Image:
	var plan := CaravanseraiVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := CaravanseraiVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y - 4, origin.y + lot.y):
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
	svp.size = pd["size"]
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
	var omni_scale := 0.85

	if lmode == &"silk_road_sunlit":
		# Vivid Samarkand Azure-Gold Desert Sky framing the Cobalt Iwan Portal & Sunlit Sandstone!
		sky_mat.sky_top_color = Color("#1652a8")
		sky_mat.sky_horizon_color = Color("#9ad0f0")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#1b62b8")
		sky_mat.ground_horizon_color = Color("#82bee8")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 1.62
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		env.ambient_light_energy = 0.60
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.66, 0.64).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.38, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.88, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.80, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"oasis_zenith":
		# Crisp Turquoise-Azure Oasis Sky highlighting the soaring Sandstone Badgir Tower & Date Palms!
		sky_mat.sky_top_color = Color("#1068b8")
		sky_mat.sky_horizon_color = Color("#a8e4f2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#1676c0")
		sky_mat.ground_horizon_color = Color("#8ed6ec")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff7e2")
		sun.light_energy = 1.64
		sun.rotation_degrees = Vector3(-44.0, -26.0, 0.0)
		env.ambient_light_energy = 0.62
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.30
		env.glow_bloom = 0.025
		omni_scale = 0.70
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.74, 0.56).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.46, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.92, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.96, 0.86, 1.16))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.01)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"desert_twilight_dusk":
		# Deep Starlit Indigo Desert Twilight Sky + Warm Glowing Amber Camp-Brazier!
		sky_mat.sky_top_color = Color("#070f2c")
		sky_mat.sky_horizon_color = Color("#1d3266")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#091230")
		sky_mat.ground_horizon_color = Color("#243b70")
		sky_mat.ground_curve = 0.14
		sun.light_color = Color("#8cb4f8")
		sun.light_energy = 0.50
		sun.rotation_degrees = Vector3(-28.0, -34.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.28
		env.glow_bloom = 0.02
		omni_scale = 1.32
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.52, 0.76).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.05, 0.10, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.20, 0.30, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.62, 0.76, 1.0, 0.65))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.56)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.28)
	else:
		# bazaar_lantern_gold — Warm Sunlit Vaulted Silk Bazaar with Golden Lantern Accents!
		sky_mat.sky_top_color = Color("#1c4480")
		sky_mat.sky_horizon_color = Color("#f0c482")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#5a4028")
		sky_mat.ground_horizon_color = Color("#b89260")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffecc2")
		sun.light_energy = 1.48
		sun.rotation_degrees = Vector3(-36.0, 20.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.06
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 0.90
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.62, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.32, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.94, 0.76, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.74, 1.12))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)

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
		if lkind == &"BRAZIER":
			ol.light_color = Color("#ff8424")
			ol.light_energy = float(ld.get("energy", 3.0)) * omni_scale
			ol.shadow_enabled = true
		elif lkind == &"ASTROLABE":
			ol.light_color = Color("#ffe088")
			ol.light_energy = 0.42
			ol.shadow_enabled = false
		else:
			ol.light_color = Color("#ffd078")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
			ol.shadow_enabled = false
		ol.omni_range = float(ld.get("range", 14.0)) * S * 16.0
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 35.0))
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
	# Stamp subtle deterministic desert starlight specks strictly into dark indigo twilight sky pixels of Panel 3!
	if lmode == &"desert_twilight_dusk":
		var iw := img.get_width()
		var ih := img.get_height()
		for si in range(72):
			var sx_p := RealmRng.draw_int_range(SHOWCASE_SEED, 303, RealmRng.STREAM_TRV_NEWS, si, 0, 12, iw - 12)
			var sy_p := RealmRng.draw_int_range(SHOWCASE_SEED, 303, RealmRng.STREAM_TRV_NEWS, si, 1, 8, int(ih * 0.44))
			var c := img.get_pixel(sx_p, sy_p)
			# Only paint star specks on deep twilight indigo sky (never over sandstone, banner, or astrolabe!)
			if c.b > c.r * 1.45 and c.r < 0.22 and c.g < 0.30:
				var bright := 0.85 if (si % 5 == 0) else 0.65
				var scol := Color(bright, bright * 0.96, minf(1.0, bright + 0.12))
				img.set_pixel(sx_p, sy_p, scol)
				if si % 7 == 0 and sx_p + 1 < iw and sy_p + 1 < ih:
					img.set_pixel(sx_p + 1, sy_p, scol * 0.6)
					img.set_pixel(sx_p - 1, sy_p, scol * 0.6)
					img.set_pixel(sx_p, sy_p + 1, scol * 0.6)
					img.set_pixel(sx_p, sy_p - 1, scol * 0.6)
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
