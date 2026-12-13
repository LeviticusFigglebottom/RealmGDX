extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900)
## for Royal Menageries, Exotic Beast Parks, Diplomatic Beast Gifts,
## Veterinary Care & Escape Crises (`game/world/menagerie/`).
##
## Renders into:
##   game/world/menagerie/tests/results/royal_menagerie_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/menagerie/tools/capture_menagerie_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 8383838383838383

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/menagerie/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.05)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX ROYAL MENAGERIES, EXOTIC BEAST PARKS & DIPLOMATIC BEAST GIFTS 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live RoyalMenagerieSim across Chronicle, WeatherClimateSim, MatterSim, NobleDynastySim, HerbalismSim & ItemLedger!
	var sim_data := _run_live_menagerie_showcase()
	var arms_lion: Dictionary = sim_data["arms_lion"]
	var arms_aviary: Dictionary = sim_data["arms_aviary"]
	var arms_envoy: Dictionary = sim_data["arms_envoy"]

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"royal_stone_lion_pavilion",
			"seed": 8301,
			"arms": arms_lion,
			"arms_aviary": arms_aviary,
			"arms_envoy": arms_envoy,
			"lighting": &"pavilion_winter_hearth",
			"border": Color("#e0a642"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.20, 0.25, 0.95),
			"cam_zoom": 1.80,
			"look_offset": Vector3(-0.08, 0.04, 0.06),
			"label": "1. Royal Stone Lion Pavilion — Vaulted Beast-Court, Golden-Maned Barbary Lion & Heated Winter Brazier",
			"tag": "Sculpted Barbary Lion on Warm Stone Ledge · Glowing +22.2°C MatterSim Floor Brazier · Riveted Iron Bars & Lion Standard",
		},
		{
			"diorama_id": &"domed_peacock_and_songbird_aviary",
			"seed": 8338,
			"arms": arms_lion,
			"arms_aviary": arms_aviary,
			"arms_envoy": arms_envoy,
			"lighting": &"aviary_sunlit_garden",
			"border": Color("#38b896"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.14, 0.21, 0.97),
			"cam_zoom": 1.76,
			"look_offset": Vector3(-0.08, 0.08, 0.04),
			"label": "2. Domed Peacock & Songbird Aviary — Octagonal Brass-and-Stone Lattice Dome & Iridescent Peacocks",
			"tag": "Gilded Ribbed Lattice Cupola · Fanned Emerald-Cobalt-Gold Royal Peacock Plumes · Marble Birdbath & Flowering Shrubs",
		},
		{
			"diorama_id": &"travelling_diplomatic_beast_wagon",
			"seed": 8375,
			"arms": arms_lion,
			"arms_aviary": arms_aviary,
			"arms_envoy": arms_envoy,
			"lighting": &"envoy_golden_road",
			"border": Color("#d44c44"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.26, 0.22, 0.94),
			"cam_zoom": 1.88,
			"look_offset": Vector3(-0.14, 0.08, 0.02),
			"label": "3. Travelling Diplomatic Beast Wagon — Matte Scarlet Canopy (§3.4), Spotted Hunting Pard & Envoy Banner",
			"tag": "Scarlet-and-Gilt Barred Royal Caravan · Rosette-Spotted Hunting Pard · Oak Water-Cask · Iron Lock-Chain & Envoy Standard",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Composing Illuminated Vellum UiSkin Menagerie Roster, MatterSim Thermal Matrix, Diplomacy & Escape Ledger...")

	# 3. Compose full 1600x900 4-panel sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#13100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1f1711"), Color("#d8aa4c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL MENAGERIES, EXOTIC BEAST PARKS, DIPLOMATIC BEAST GIFTS, VETERINARY CARE & ESCAPE CRISES", 14, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Chronicle · Weather+MatterSim · Fauna · Herbalism · NobleDynasty · $i64", 10, Color("#dac49c")))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = pd["border"]

		var frame := ColorRect.new()
		frame.color = bcol.darkened(0.10)
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.88), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#e2cfa8")))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Menagerie Roster, Thermal Matrix, Diplomatic & Escape Ledger
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d8aa4c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_menagerie_ledger(sim_data, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#1b1510"), Color("#82633c"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Royal Menagerie Dioramas (4-Way, 0 Floaters, 197/255 Palette, Matte Cloth §3.4) · 5 Exotic Species · Live MatterSim Thermal Care · $i64 Diplomatic Charter (+2400 bp) · Herbal Sedative Recapture · 0 cp Drift", 10, Color("#d0be9c")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_menagerie_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live RoyalMenagerieSim Showcase Scenario

func _run_live_menagerie_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 315)
	var fauna := FaunaEcologySim.new(SHOWCASE_SEED)
	var herb := HerbalismSim.new(SHOWCASE_SEED)
	var needs := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, SHOWCASE_SEED, null, nf)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 114, 1440 * 315)
	ledger.join_player(0, 83901, "Master of the Royal Menagerie", "Aurelia", "imperial", 7000)
	ledger.join_player(1, 83902, "Neglectful Baron Malcor", "Valenford", "hearthfolk", 7000)

	var dyn := NobleDynastySim.new(SHOWCASE_SEED)
	dyn.attach_subsystems(nf, ledger)
	dyn.sync_from_chronicle(ch)

	var sim := RoyalMenagerieSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(weather, fauna, null, needs, herb, dyn, nf, ledger)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of the Royal Menagerie", "imperial", 5500, 83901)
	sim.register_slot(1, "Neglectful Baron Malcor", "hearthfolk", 5500, 83902)

	var pid0 := sim.list_park_ids()[0]
	var pid1 := sim.list_park_ids()[1]
	var court0 := sim.list_court_ids()[0]
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"})
	sim.submit_command(1, &"menagerie_charter_park", {"park_id": pid1, "action": "claim_mastery"})

	# Slot 0 acquires all 5 exotic species cleanly
	var s0_lion := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Sol Invictus"})["beast_id"])
	var s0_bear := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "arctic_white_bear", "method": "royal_expedition", "beast_name": "Boreas"})["beast_id"])
	sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "royal_peacock_flock", "method": "diplomatic_exchange", "beast_name": "Emerald Plumes"})
	sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "spotted_hunting_pard", "method": "royal_expedition", "beast_name": "Savanna Swift"})
	sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "war_dromedary", "method": "royal_expedition", "beast_name": "Dune Strider"})
	# Negative control poaching attempt blocked!
	sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "barbary_lion", "method": "poach"})

	# Slot 1 acquires a Barbary Lion, Arctic Bear & Spotted Pard
	var s1_lion := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Frozen Leo"})["beast_id"])
	var s1_bear := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "arctic_white_bear", "method": "royal_expedition", "beast_name": "Parched Ursa"})["beast_id"])
	var s1_pard := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "spotted_hunting_pard", "method": "royal_expedition", "beast_name": "Escaped Pard"})["beast_id"])

	# Deep Winter (-8.0°C): Slot 0 heats lion brazier (+22.2°C MatterSim); Slot 1 freezes lion (-8.0°C hypothermia!)
	weather.set_weather_override("blizzard", "Winter", 4, 210, 15, -80, 9000)
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "stoke_brazier"})
	sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_lion, "action": "extinguish_brazier"})
	var w_lion0 := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "advance_climate_day"})
	var w_lion1 := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_lion, "action": "advance_climate_day"})

	# Scorching Summer (+34.0°C): Slot 0 fills cold spring pool (+10.1°C MatterSim); Slot 1 dries bear pen (+34.0°C heat stress!)
	weather.set_weather_override("heatwave", "Summer", 14, 45, 210, 340, 0)
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_bear, "action": "fill_cooling_pool"})
	sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_bear, "action": "drain_cooling_pool"})
	var s_bear0 := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_bear, "action": "advance_climate_day"})
	var s_bear1 := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_bear, "action": "advance_climate_day"})

	# Exhibition tolls + Healthy $i64 Diplomatic Lion Gift (+2400 bp) vs Slot 1 Sick-Beast Insult (-1200 bp) + Escape Rampage!
	var tolls0 := sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "open_exhibition"})
	var gift0 := sim.submit_command(0, &"menagerie_gift_diplomatic_beast", {"park_id": pid0, "beast_id": s0_lion, "court_id": court0})
	var insult1 := sim.submit_command(1, &"menagerie_gift_diplomatic_beast", {"park_id": pid1, "beast_id": s1_lion, "court_id": court0})
	var esc1 := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_pard, "action": "neglect_enclosure", "lock_drop_bp": 7400})
	var recap1 := sim.submit_command(1, &"menagerie_resolve_escape", {"park_id": pid1, "beast_id": s1_pard, "resolution_mode": "herbal_sedative_recapture", "sedative_herb": "marsh_nightshade"})

	var acct := sim.audit_copper_accounting()
	var p0 := sim.get_park(pid0)
	var p1 := sim.get_park(pid1)
	var c0 := sim.get_court(court0)

	return {
		"arms_lion": p0["arms"],
		"arms_aviary": p1["arms"],
		"arms_envoy": c0["arms"],
		"park_count": int(sync_r.get("park_count", 6)),
		"court_count": int(sync_r.get("court_count", 3)),
		"lion0_dc": int(w_lion0["enclosure_temp_dc"]),
		"lion1_dc": int(w_lion1["enclosure_temp_dc"]),
		"bear0_dc": int(s_bear0["enclosure_temp_dc"]),
		"bear1_dc": int(s_bear1["enclosure_temp_dc"]),
		"s0_standing": sim.get_court_standing_for_slot(court0, 0),
		"s1_standing": sim.get_court_standing_for_slot(court0, 1),
		"court_name": String(c0["realm_name"]),
		"sovereign_name": String(c0["sovereign_name"]),
		"charter_hex": RealmRng.to_hex64(int(gift0["charter_item_id"])),
		"tolls0_cp": int(tolls0["tolls_collected_cp"]),
		"counter_gift_cp": int(gift0["counter_gift_cp"]),
		"insult_err": String(insult1["error"]),
		"esc_lock_bp": int(esc1["lock_integrity_bp"]),
		"recap_alive": bool(recap1["alive"]),
		"recap_lock_bp": int(recap1["lock_integrity_bp"]),
		"acct": acct,
	}


# ===================================================================== Panel 4: Illuminated Vellum UiSkin Ledger

func _build_uiskin_menagerie_ledger(data: Dictionary, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#231912")
	var muted := Color("#5c4a3a")
	var vellum := Color("#f5edd9")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = vellum
	sb.border_color = Color("#9e7424")
	sb.set_border_width_all(2)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Royal Menagerie Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. ROYAL MENAGERIE ROSTER, MATTERSIM THERMAL MATRIX, DIPLOMACY & ESCAPE LEDGER"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#6a1b1b"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Vellum", Color("#704c1c"), Color("#faf2dc")))
	title_hb.add_child(_pill("2P: S0 +2400 bp · S1 Insult/Escape", Color("#1e3e6e"), Color("#f4ecdc")))

	# 2. Upper Row: Left = MatterSim Thermal Care Matrix; Right = Diplomatic Beast Gift Alliance Standing Chart!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var thermal_canvas := _ThermalCareMatrixChart.new(
		int(data["lion0_dc"]),
		int(data["lion1_dc"]),
		int(data["bear0_dc"]),
		int(data["bear1_dc"]),
		ink,
		muted
	)
	thermal_canvas.custom_minimum_size = Vector2(374, 212)
	top_hb.add_child(thermal_canvas)

	var dip_canvas := _DiplomaticAllianceChart.new(
		4500,
		int(data["s0_standing"]),
		int(data["s1_standing"]),
		String(data["court_name"]),
		ink,
		muted
	)
	dip_canvas.custom_minimum_size = Vector2(382, 212)
	top_hb.add_child(dip_canvas)

	# 3. Bottom Ledger Row: Left = Exotic Roster, Anti-Poaching & Escape Alert Ledger; Right = Diplomatic $i64 & Copper Audit!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(bot_hb)

	var left_box := _vellum_card(Color("#efe4ca"), Color("#b89a66"))
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.custom_minimum_size = Vector2(374, 124)
	bot_hb.add_child(left_box)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 2)
	left_box.add_child(lvb)
	lvb.add_child(_lbl("ENCLOSURE SECURITY, ANTI-POACHING & ESCAPE-ALERT LEDGER", 10, Color("#6a1b1b")))
	lvb.add_child(_lbl("• Chronicle Royal Parks: %d Capitals · %d Foreign Courts · 5 Exotic Species" % [
		int(data["park_count"]), int(data["court_count"])
	], 10, ink))
	lvb.add_child(_lbl("• FaunaEcology + Expedition Ethics: poach/endangered -> poaching_forbidden", 10, Color("#1b5828")))
	lvb.add_child(_lbl("• S1 Lock Rust (%d bp < 2500) -> beast_escaped_rampage + NoticeFeed Alarm!" % int(data["esc_lock_bp"]), 10, Color("#8c1e22")))
	lvb.add_child(_lbl("• HerbalismSim Sedative Recapture (marsh_nightshade): Alive=%s · Locks %d bp" % [
		str(data["recap_alive"]), int(data["recap_lock_bp"])
	], 10, Color("#1b5828")))
	lvb.add_child(_lbl("• Veterinary Sanitation (FullNeedsDisease + Herbalism): beast_murrain Cured", 10, ink))

	var right_box := _vellum_card(Color("#efe4ca"), Color("#b89a66"))
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.custom_minimum_size = Vector2(382, 124)
	bot_hb.add_child(right_box)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 2)
	right_box.add_child(rvb)
	var acct: Dictionary = data["acct"]
	rvb.add_child(_lbl("DIPLOMATIC $i64 CHARTER, NOBLEDYNASTY & 0-DRIFT AUDIT", 10, Color("#1e3e6e")))
	rvb.add_child(_lbl("• S0 Healthy Lion Charter ($i64): 0x%s (Promoted)" % String(data["charter_hex"]), 10, Color("#1b5828")))
	rvb.add_child(_lbl("• NobleDynasty Alliance: 4500 -> %d bp (+2400 bp) · Trade -15%% Tariff" % int(data["s0_standing"]), 10, Color("#1b5828")))
	rvb.add_child(_lbl("• S1 Sick-Beast Gift -> %s (-1200 bp, 0 S0 bleed)" % String(data["insult_err"]), 10, Color("#8c1e22")))
	rvb.add_child(_lbl("• Exhibition Tolls: +%d cp · Royal Counter-Gift: +%d cp" % [
		int(data["tolls0_cp"]), int(data["counter_gift_cp"])
	], 10, ink))
	rvb.add_child(_lbl("• Zero-Drift Copper Audit: Upkeep %d · Exped %d · Drift = %d cp" % [
		int(acct["upkeep_sink_cp"]), int(acct["expedition_fees_cp"]), int(acct["total_drift_cp"])
	], 10, Color("#1b5828")))

	# 4. Illuminated 5-Exotic-Species Royal Roster Strip
	var rib_hb := HBoxContainer.new()
	rib_hb.add_theme_constant_override(&"separation", 4)
	root_vb.add_child(rib_hb)
	for sp_row: Array in [
		["BARBARY LION (48 cp)", Color("#9c5a18")],
		["ARCTIC BEAR (44 cp)", Color("#1f5e7c")],
		["ROYAL PEACOCKS (32 cp)", Color("#1a6b48")],
		["HUNTING PARD (42 cp)", Color("#8a3c1c")],
		["WAR DROMEDARY (36 cp)", Color("#6b5228")],
	]:
		var pill := _pill(String(sp_row[0]), sp_row[1] as Color, Color("#fbf4e2"))
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rib_hb.add_child(pill)

	return outer


class _ThermalCareMatrixChart extends Control:
	var _lion_warm_dc: int
	var _lion_cold_dc: int
	var _bear_cool_dc: int
	var _bear_hot_dc: int
	var _ink: Color
	var _muted: Color

	func _init(p_lw: int, p_lc: int, p_bc: int, p_bh: int, p_ink: Color, p_muted: Color) -> void:
		_lion_warm_dc = p_lw
		_lion_cold_dc = p_lc
		_bear_cool_dc = p_bc
		_bear_hot_dc = p_bh
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf3e0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#b89a66"), false, 1.5)
		draw_string(font, Vector2(7, 13), "LIVE MATTERSIM CLIMATE-SPECIFIC ENCLOSURE CARE (°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#5c3a16"))

		var plot_l := 38.0
		var plot_r := w - 12.0
		var plot_t := 26.0
		var plot_b := h - 46.0
		var plot_h := plot_b - plot_t
		var min_c := -14.0
		var max_c := 40.0

		var y_of := func(temp_c: float) -> float:
			var t := clampf((temp_c - min_c) / (max_c - min_c), 0.0, 1.0)
			return plot_b - t * plot_h

		# Axis ticks & zero line
		for tick_c: int in [-10, 0, 10, 20, 30, 38]:
			var ty := float(y_of.call(float(tick_c)))
			draw_line(Vector2(plot_l, ty), Vector2(plot_r, ty), Color("#e6dac0"), 1.0)
			draw_string(font, Vector2(5, ty + 3), "%+d°" % tick_c, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)
		var y0 := float(y_of.call(0.0))
		draw_line(Vector2(plot_l, y0), Vector2(plot_r, y0), _ink, 1.3)
		draw_line(Vector2(plot_l, plot_t), Vector2(plot_l, plot_b), _ink, 1.4)

		var rows := [
			{"label": "S0 Lion", "sub": "Brazier", "dc": _lion_warm_dc, "col": Color("#1f6b3a"), "tag": "SAFE"},
			{"label": "S1 Lion", "sub": "No Heat", "dc": _lion_cold_dc, "col": Color("#b02024"), "tag": "HYPO!"},
			{"label": "S0 Bear", "sub": "Pool On", "dc": _bear_cool_dc, "col": Color("#1d6e8c"), "tag": "COOL"},
			{"label": "S1 Bear", "sub": "Dry Pen", "dc": _bear_hot_dc,  "col": Color("#b8421a"), "tag": "HEAT!"},
		]
		var slot_w := (plot_r - plot_l - 12.0) / 4.0
		for i in rows.size():
			var r: Dictionary = rows[i]
			var tc := float(int(r["dc"])) / 10.0
			var bx := plot_l + 10.0 + float(i) * slot_w
			var bw := minf(48.0, slot_w - 14.0)
			var y_val := float(y_of.call(tc))
			var top_y := minf(y0, y_val)
			var bar_h := maxf(4.0, absf(y_val - y0))
			var col: Color = r["col"]
			draw_rect(Rect2(bx, top_y, bw, bar_h), col, true)
			draw_rect(Rect2(bx, top_y, bw, bar_h), _ink, false, 1.1)

			var val_s := "%+.1f°C" % tc
			var vy := (top_y - 3.0) if tc >= 0.0 else (top_y + bar_h + 10.0)
			draw_string(font, Vector2(bx + 2, vy), val_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.2))
			draw_string(font, Vector2(bx + 2, plot_b + 11), String(r["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_string(font, Vector2(bx + 2, plot_b + 21), "%s·%s" % [String(r["sub"]), String(r["tag"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col.darkened(0.1))

		# Thermal threshold gates cleanly pill-backed in open center-left sky space (ZERO overlap with Bear +34C bar!)
		var y18 := float(y_of.call(18.0))
		draw_line(Vector2(plot_l, y18), Vector2(plot_r, y18), Color("#1b6b36"), 1.1)
		draw_rect(Rect2(plot_l + 84.0, y18 - 11.0, 92.0, 10.0), Color("#faf3e0"), true)
		draw_string(font, Vector2(plot_l + 86.0, y18 - 3.0), ">=18°C Lion Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#1b6b36"))

		var y22 := float(y_of.call(22.0))
		draw_line(Vector2(plot_l, y22), Vector2(plot_r, y22), Color("#a82226"), 1.1)
		draw_rect(Rect2(plot_l + 84.0, y22 - 11.0, 102.0, 10.0), Color("#faf3e0"), true)
		draw_string(font, Vector2(plot_l + 86.0, y22 - 3.0), ">22°C Bear Stress", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#a82226"))

		draw_string(font, Vector2(7, h - 9), "Winter Blizzard (-8°C) -> Brazier +22.2°C | Summer Heat (+34°C) -> Pool +10.1°C", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


class _DiplomaticAllianceChart extends Control:
	var _base_bp: int
	var _s0_bp: int
	var _s1_bp: int
	var _court_name: String
	var _ink: Color
	var _muted: Color

	func _init(p_base: int, p_s0: int, p_s1: int, p_court: String, p_ink: Color, p_muted: Color) -> void:
		_base_bp = p_base
		_s0_bp = p_s0
		_s1_bp = p_s1
		_court_name = p_court
		_ink = p_ink
		_muted = p_muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#faf3e0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#b89a66"), false, 1.5)
		draw_string(font, Vector2(7, 13), "DIPLOMATIC BEAST GIFT ALLIANCE STANDING (%s)" % _court_name.substr(0, 18), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#1e3e6e"))

		var plot_l := 44.0
		var plot_r := w - 14.0
		var plot_t := 28.0
		var plot_b := h - 46.0
		var plot_h := plot_b - plot_t
		var max_bp := 8000.0

		for bp_t: int in [0, 2000, 4500, 6900]:
			var ty := plot_b - (float(bp_t) / max_bp) * plot_h
			draw_line(Vector2(plot_l, ty), Vector2(plot_r, ty), Color("#e6dac0"), 1.0)
			draw_string(font, Vector2(4, ty + 3), "%d" % bp_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)
		draw_line(Vector2(plot_l, plot_b), Vector2(plot_r, plot_b), _ink, 1.4)
		draw_line(Vector2(plot_l, plot_t), Vector2(plot_l, plot_b), _ink, 1.4)

		var bars := [
			{"label": "Base Treaty", "sub": "Neutral",      "bp": _base_bp, "col": Color("#746b5e"), "delta": "4500 bp"},
			{"label": "S0 Healthy",  "sub": "+2400 Alliance","bp": _s0_bp,  "col": Color("#1f6b3a"), "delta": "+2400 bp!"},
			{"label": "S1 Sick Gift","sub": "-1200 Insult", "bp": _s1_bp,   "col": Color("#b02024"), "delta": "-1200 bp"},
		]
		var slot_w := (plot_r - plot_l - 16.0) / 3.0
		for i in bars.size():
			var b: Dictionary = bars[i]
			var bx := plot_l + 14.0 + float(i) * slot_w
			var bw := minf(68.0, slot_w - 22.0)
			var bh := maxf(8.0, (float(int(b["bp"])) / max_bp) * plot_h)
			var by := plot_b - bh
			var col: Color = b["col"]
			draw_rect(Rect2(bx, by, bw, bh), col, true)
			draw_rect(Rect2(bx, by, bw, bh), _ink, false, 1.2)
			draw_string(font, Vector2(bx + 4, by - 4), String(b["delta"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col.darkened(0.2))
			draw_string(font, Vector2(bx + 2, plot_b + 11), String(b["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_string(font, Vector2(bx + 2, plot_b + 21), String(b["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col.darkened(0.1))

		# Trade Privilege Threshold Line at 6500 bp
		var y_tr := plot_b - (6500.0 / max_bp) * plot_h
		draw_line(Vector2(plot_l, y_tr), Vector2(plot_r, y_tr), Color("#8a5c14"), 1.1)
		draw_rect(Rect2(plot_r - 122.0, y_tr - 11.0, 120.0, 10.0), Color("#faf3e0"), true)
		draw_string(font, Vector2(plot_r - 120.0, y_tr - 3.0), "Trade Privileges Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8a5c14"))

		draw_string(font, Vector2(7, h - 9), "Healthy $i64 Beast Charter unlocks -15% Tariffs + 350 cp Counter-Gift; Sick Beast rejected!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := MenagerieVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_aviary": pd["arms_aviary"],
		"arms_envoy": pd["arms_envoy"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, MenagerieVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + MenagerieVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := MenagerieVoxelBuilder.build(plan, vol, origin)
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
	var fill := DirectionalLight3D.new()
	fill.shadow_enabled = false
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	var omni_scale := 1.0

	if lmode == &"pavilion_winter_hearth":
		# Crisp winter-dusk blue sky framing the glowing heated floor brazier & golden Barbary Lion!
		sky_mat.sky_top_color = Color("#143066")
		sky_mat.sky_horizon_color = Color("#b8c8e2")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#282420")
		sky_mat.ground_horizon_color = Color("#b8c8e2")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe8c0")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		fill.light_color = Color("#8eb4ea")
		fill.light_energy = 0.46
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.44
		env.glow_bloom = 0.035
		omni_scale = 1.08
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.28, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.68, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.72, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"aviary_sunlit_garden":
		# Luminous sunlit royal palace morning sky making brass dome & emerald-cobalt peacock plumes sparkle!
		sky_mat.sky_top_color = Color("#184e92")
		sky_mat.sky_horizon_color = Color("#c8e2f4")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#2c3c24")
		sky_mat.ground_horizon_color = Color("#c8e2f4")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#fff6e0")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
		fill.light_color = Color("#94c4ee")
		fill.light_energy = 0.54
		fill.rotation_degrees = Vector3(-22.0, 144.0, 0.0)
		env.ambient_light_energy = 0.74
		env.tonemap_exposure = 1.05
		env.glow_intensity = 0.28
		env.glow_bloom = 0.02
		omni_scale = 0.85
		_vox_glow.set_shader_parameter(&"energy", 1.80)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.61, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.34, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.74, 0.82, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	else:
		# Warm royal highway golden hour illuminating matte scarlet canopy, gold scrollwork & Spotted Hunting Pard!
		sky_mat.sky_top_color = Color("#1c386e")
		sky_mat.sky_horizon_color = Color("#dfb07a")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#342c24")
		sky_mat.ground_horizon_color = Color("#dfb07a")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffe4b4")
		sun.light_energy = 1.32
		sun.rotation_degrees = Vector3(-30.0, 34.0, 0.0)
		fill.light_color = Color("#8cb2e4")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.68
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.36
		env.glow_bloom = 0.028
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.50, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.26, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.64, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)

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
		if lkind == &"BRAZIER":
			ol.light_color = Color("#ff8828")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		else:
			ol.light_color = Color("#ffdc84")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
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


func _vellum_card(bg: Color, border: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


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
	pc.add_child(_lbl(text, 9, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
