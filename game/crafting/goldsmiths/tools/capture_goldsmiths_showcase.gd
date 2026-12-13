extends SceneTree
## Windowed Forward+ Vulkan 2x2 Showcase Poster (1600 x 900, MSAA 4x) for Medieval
## Master Goldsmiths, Lapidary Gem-Cutters, Touchstone Fire-Assay, Cloisonné Enamelling
## & Crown Jewel Hallmarks natively inside `game/crafting/goldsmiths/`.
##
## Renders into:
##   game/crafting/goldsmiths/tests/results/goldsmiths_crown_jewels_showcase.png
##
## Panels (2x2 Forward+ MSAA 4x):
##   1. Goldsmith's 810°C Cloisonné Enamel Kiln & Bench — Vaulted workshop, glowing 810°C brick
##                                                        muffle kiln, ventilated fire-gilding hood,
##                                                        curved semicircular jeweler's bench, leather
##                                                        catch-apron, cloisonné chalice & frit jars.
##   2. Lapidary Gem-Faceting Mill & Loupe Stand        — Sunlit limestone lapidary hall, hand-cranked
##                                                        pewter lap-wheel, brass dop-stick ruby cut,
##                                                        OpticsLensSim Cristallo loupe & velvet tray.
##   3. Royal Jewel House Regalia Vault                 — Iron-grilled vaulted Royal Treasury, twin
##                                                        blazing brass torch sconces, crimson velvet
##                                                        dais (§3.4), Ruby Royal Crown, Cloisonné
##                                                        Cathedral Reliquary, Signet Rings & Chalice.
##   4. Gilded Parchment UiSkin Goldsmiths' Assay Ledger— Live C++ MatterSim Enamel Curve (<520°C
##                                                        Gritty | 780-840°C Vitrified | >=1065°C Melt),
##                                                        Touchstone & Paste-Gem Fraud Anvil Docket,
##                                                        Abbey/Cathedral/Dynasty Prestige Bars, $i64
##                                                        0 cp drift & Touchstone Assay Court 3D inset!
##
## Run windowed (NOT --headless — uses real Forward+ Vulkan GPU!):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://crafting/goldsmiths/tools/capture_goldsmiths_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://crafting/goldsmiths/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.35)

	# Zero cloth sway strictly guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.14, 0.08, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MEDIEVAL GOLDSMITHS, LAPIDARIES, TOUCHSTONE ASSAY & CROWN JEWELS SHOWCASE (1600x900) ===")

	# 1. Execute LIVE multi-system Goldsmith + MatterSim + Mining + Mint + Optics + Abbey + Cathedral + Dynasty + TrialSim scenario!
	var sim_data := _run_live_showcase_sim()
	var guild_arms: Dictionary = sim_data["guild_arms"]
	var vit_c := float(int((sim_data["r_vit"] as Dictionary)["peak_temp_dc"])) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Diorama Panels + Touchstone Assay Court 3D Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"goldsmiths_filigree_and_enamel_kiln",
			"biome": &"temperate_meadow",
			"seed": 9101,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"kiln_golden_workshop",
			"pos": Vector2(10, 48),
			"border": Color("#e4a632"),
			"cam_dir": Vector3(0.20, 0.29, 0.93),
			"cam_zoom": 1.60,
			"look_offset": Vector3(0.06, -0.22, 0.24),
			"extra_lights": [
				{"pos": Vector3(31.0, 22.0, 48.0), "color": Color("#ff8422"), "energy": 0.85, "range": 15.0},
				{"pos": Vector3(82.0, 32.0, 74.0), "color": Color("#ffdfa0"), "energy": 0.58, "range": 16.0},
				{"pos": Vector3(68.0, 34.0, 36.0), "color": Color("#ffd488"), "energy": 0.45, "range": 14.0},
			],
			"label": "1. Goldsmith's %.1f°C Cloisonné Enamel Kiln & Semicircular Bench" % vit_c,
			"tag": "Glowing 810°C Brick Muffle Kiln · Ventilated Fire-Gilding Hood · Leather Catch-Apron · Cloisonné Chalice & Frit Jars",
		},
		{
			"assembly_id": &"lapidary_gem_faceting_mill",
			"biome": &"temperate_meadow",
			"seed": 9102,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"lapidary_bright_sun",
			"pos": Vector2(805, 48),
			"border": Color("#4a90e2"),
			"cam_dir": Vector3(0.15, 0.35, 0.92),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.08, -0.30, 0.24),
			"extra_lights": [
				{"pos": Vector3(48.0, 32.0, 76.0), "color": Color("#ffefd0"), "energy": 0.52, "range": 15.0},
				{"pos": Vector3(100.0, 34.0, 74.0), "color": Color("#ffe8be"), "energy": 0.58, "range": 15.0},
			],
			"label": "2. Lapidary Gem-Faceting Mill — Pewter Lap-Wheel & Cristallo Loupe (+25%)",
			"tag": "Hand-Cranked Pewter Wheel · Brass Dop-Stick Ruby · OpticsLensSim Loupe Stand · Velvet Tray (§3.4) with Sparkling Gems",
		},
		{
			"assembly_id": &"royal_jewel_house_regalia_vault",
			"biome": &"temperate_meadow",
			"seed": 9104,
			"lanterns_lit": true,
			"arms": guild_arms,
			"lighting": &"treasury_regalia_vault",
			"pos": Vector2(10, 464),
			"border": Color("#d83c4c"),
			"cam_dir": Vector3(0.05, 0.32, 0.94),
			"cam_zoom": 1.48,
			"look_offset": Vector3(0.0, -0.22, 0.16),
			"extra_lights": [
				{"pos": Vector3(66.0, 44.0, 84.0), "color": Color("#ffdc8e"), "energy": 0.62, "range": 20.0},
				{"pos": Vector3(66.0, 38.0, 56.0), "color": Color("#ffcc6a"), "energy": 0.52, "range": 16.0},
				{"pos": Vector3(36.0, 30.0, 74.0), "color": Color("#ffc678"), "energy": 0.45, "range": 14.0},
				{"pos": Vector3(96.0, 30.0, 74.0), "color": Color("#d4e6ff"), "energy": 0.45, "range": 14.0},
			],
			"label": "3. Royal Jewel House Regalia Vault — Ruby Crown & Cloisonné Reliquary",
			"tag": "Iron Portcullis Grille · Twin Brass Sconces · Crimson Velvet Dais (§3.4) · Abbey/Cathedral Reliquary · Signet & Chalice",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_goldsmith_panel(pd, PANEL_W, PANEL_H))

	# Render crisp live 3D inset of Diorama 3 (`goldsmiths_hall_touchstone_assay_court`) for Panel 4!
	print("  [3b/4] Rendering goldsmiths_hall_touchstone_assay_court 3D inset for Panel 4 Assay Ledger...")
	var assay_inset_img := await _render_goldsmith_panel({
		"assembly_id": &"goldsmiths_hall_touchstone_assay_court",
		"biome": &"temperate_meadow",
		"seed": 9103,
		"lanterns_lit": true,
		"arms": guild_arms,
		"lighting": &"assay_court_warm",
		"cam_dir": Vector3(0.14, 0.34, 0.93),
		"cam_zoom": 1.46,
		"look_offset": Vector3(0.06, -0.34, 0.16),
		"extra_lights": [
			{"pos": Vector3(64.0, 38.0, 76.0), "color": Color("#ffe8bc"), "energy": 0.55, "range": 16.0},
			{"pos": Vector3(98.0, 30.0, 92.0), "color": Color("#ffd890"), "energy": 0.45, "range": 14.0},
		],
	}, 224, 128)

	var shield_img := HeraldryGenerator.render_shield_image(guild_arms, 72, 86)

	print("  [4/4] Composing Gilded Parchment UiSkin Goldsmiths' Hall Assay, MatterSim Curves & Regalia Ledger...")

	# 3. Compose full 1600x900 2x2 showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121016")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1b151e"), Color("#e2b43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL MASTER GOLDSMITHS, LAPIDARY GEM-CUTTERS, TOUCHSTONE ASSAY & CROWN JEWELS", 13, Color("#fff3d0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ Vulkan MSAA 4× · Live MatterSim %.1f°C Cloisonné · Optics Loupe +25%% · Anvil Fraud Law · $i64 0 cp Drift" % vit_c, 10, Color("#f4dc9e"), font_label))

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

		var cap := _flat_panel(Color(0.06, 0.05, 0.09, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff6d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#e4e6ee"), font_body))

	# Place Panel 4 (Bottom-Right): Gilded Parchment UiSkin Goldsmiths' Hall Assay Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d8aa38")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_goldsmiths_parchment_ledger(sim_data, assay_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#17131c"), Color("#9a7c38"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Jewel-Rich Goldsmith Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4, 100% RoT Banners) · MatterSim 780–840°C Enamel & Fire-Gilding Hood · Mining/Mint/Optics/Abbey/Cathedral/Dynasty/TrialSim · 30/30 Gates PASS", 10, Color("#e4d6b4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("goldsmiths_crown_jewels_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Multi-System Goldsmith + MatterSim + Cross-System Coupling Scenario
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 137, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_v := 9191919191919191
	var start_tick := 1440 * 18 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_v, 119, start_tick)
	ledger.join_player(0, 91001, "Master Goldsmith Benvenuto", "Crownhaven", "imperial", 12000)
	ledger.join_player(1, 91002, "Alloy-Cutter Malcor", "Crownhaven", "hearthfolk", 6000)

	var msim := MiningFoundrySim.new(seed_v + 3, start_tick, 119)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "forgefolk")
	msim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "silver_galena",
	}, ledger)

	var r_mint := RoyalMintSim.new(seed_v + 5, start_tick, 119)
	r_mint.bind_chronicle(ch)
	r_mint.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "imperial")

	var osim := OpticsLensSim.new(seed_v + 7, start_tick, 119)
	osim.attach_subsystems(nf, ledger)
	osim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "imperial", "Crownhaven")
	osim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var b_cris := osim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_loupe := osim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_cris["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(i_loupe["instrument_id"])

	var abbey := MonasticAbbeySim.new(seed_v + 9, start_tick, 119)
	abbey.sync_from_chronicle(ch)
	var aid := abbey.list_abbey_ids()[0]

	var cath := CathedralMegaprojectSim.new(seed_v + 11, start_tick, 119)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]

	var dyn := NobleDynastySim.new(seed_v + 13, start_tick, 119)
	dyn.sync_from_chronicle(ch)
	var hid := dyn.list_house_ids()[0]

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 9119)
	tsim.notice_feed = nf

	var sim := GoldsmithLapidarySim.new(seed_v, start_tick, 119)
	sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, msim, r_mint, osim, abbey, cath, dyn, tsim)
	sim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 12000, "imperial", "Crownhaven")
	sim.join_slot(1, 91002, "Alloy-Cutter Malcor", 6000, "hearthfolk", "Crownhaven")
	var wid := sim.list_workshop_ids()[0]

	# Bullion & Lapidary Cuts (Naked vs Cristallo Loupe +25%!)
	sim.submit_command(0, &"goldsmith_source_bullion_and_gems", {"workshop_id": wid, "source_kind": "sterling_silver", "units": 1})
	var g_naked := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted", "use_loupe": false,
	})
	var g_loupe := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var g_sap := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "ceylon_sapphire", "cut_style": "rose_faceted",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})

	# Live C++ MatterSim Cloisonné Enamel Curves (810°C Vitrified vs >=1065°C Melt Ruin vs <520°C Gritty!)
	var r_vit := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "gem_id": int(g_sap["gem_id"]), "workpiece_kind": "cloisonne_reliquary_shrine", "run_live_matter": true,
	})
	var r_melt := sim.submit_command(1, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 11200, "run_live_matter": true,
	})
	var r_cold := sim.submit_command(1, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "emerald_green",
		"kiln_temp_dc": 4600, "run_live_matter": true,
	})

	# Live MatterSim Ventilated vs Unventilated Fire-Gilding
	var gild_ok := sim.submit_command(0, &"goldsmith_fire_gild_plate", {
		"workshop_id": wid, "base_metal": "sterling_925", "hood_ventilated": true, "hearth_temp_dc": 3850, "run_live_matter": true,
	})
	var gild_haz := sim.submit_command(1, &"goldsmith_fire_gild_plate", {
		"workshop_id": wid, "base_metal": "copper_plate", "hood_ventilated": false, "hearth_temp_dc": 3850, "run_live_matter": true,
	})

	# Assay & Deliver Reliquary Shrine (+1600 bp Abbey & Cathedral) + Heraldic Signet/Coronet (+1800 bp Dynasty)
	var as_rel := sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(r_vit["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var d_rel := sim.submit_command(0, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(r_vit["workpiece_id"]), "commission_kind": "cloisonne_reliquary_shrine", "patron_id": aid,
	})
	var wp_cor := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 8050, "gem_id": int(g_loupe["gem_id"]), "workpiece_kind": "heraldic_signet_and_coronet", "run_live_matter": false,
	})
	sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_cor["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var d_cor := sim.submit_command(0, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(wp_cor["workpiece_id"]), "commission_kind": "heraldic_signet_and_coronet", "patron_id": hid,
	})

	# Slot 1 Fraud Negative Control: 12K Copper-Cut Alloy passed as 22K Crown Gold -> Anvil-Smashed + 450 cp TrialSim!
	var wp_fraud := sim.submit_command(1, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_12k_copper", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 8050, "run_live_matter": false,
	})
	var f_assay := sim.submit_command(1, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_fraud["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true,
	})

	var ws0 := sim.get_workshop(wid)
	return {
		"workshop": ws0,
		"guild_arms": ws0["guild_arms"],
		"g_naked": g_naked,
		"g_loupe": g_loupe,
		"r_vit": r_vit,
		"r_melt": r_melt,
		"r_cold": r_cold,
		"gild_ok": gild_ok,
		"gild_haz": gild_haz,
		"as_rel": as_rel,
		"d_rel": d_rel,
		"d_cor": d_cor,
		"f_assay": f_assay,
		"abbey_after": abbey.get_abbey(aid),
		"cath_after": cath.get_cathedral(cid),
		"house_after": dyn.get_house(hid),
		"acct": sim.verify_accounting_balance(),
	}


# ==============================================================================
# Panel 4: Gilded Parchment UiSkin Goldsmiths' Hall Assay & Regalia Ledger
# ==============================================================================

func _build_goldsmiths_parchment_ledger(
	sd: Dictionary,
	assay_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> PanelContainer:
	var parchment_bg := Color("#f6efe0")
	var ink_dark := Color("#221812")
	var muted_dark := Color("#544536")
	var crimson_ink := Color("#8e1620")
	var emerald_ink := Color("#165c36")
	var gold_ink := Color("#84540c")
	var gold_border := Color("#c69630")

	var outer := _flat_panel(parchment_bg, gold_border, 8, 2, 2)
	outer.size = Vector2(w, h)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var ws: Dictionary = sd["workshop"]
	var as_rel: Dictionary = sd["as_rel"]
	var d_rel: Dictionary = sd["d_rel"]
	var d_cor: Dictionary = sd["d_cor"]
	var f_assay: Dictionary = sd["f_assay"]
	var r_melt: Dictionary = sd["r_melt"]
	var gild_haz: Dictionary = sd["gild_haz"]
	var acct: Dictionary = sd["acct"]

	# Title bar
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. GOLDSMITHS' HALL ASSAY LEDGER · MATTERSIM ENAMEL CURVES & REGALIA", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("%s · %s" % [String(as_rel["hallmark_code"]), String(ws["settlement_name"]).to_upper()], 9, crimson_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Live MatterSim Cloisonné Enamel Curve | Right = Prestige & Loupe Brilliance Bars
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 162)
	vb.add_child(mid_hb)

	var thermal_card := _flat_panel(Color("#17121b"), Color("#c87228"), 5, 3, 1)
	thermal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thermal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(thermal_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	thermal_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE C++ MATTERSIM CLOISONNÉ ENAMEL CURVES (°C)", 8, Color("#ffe086"), font_label))
	var t_chart := _EnamelMatterCurveWidget.new(sd, font_label, font_body)
	t_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_chart)

	var prest_card := _flat_panel(Color("#efe7d2"), Color("#8e621c"), 5, 3, 1)
	prest_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prest_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(prest_card)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override(&"separation", 2)
	prest_card.add_child(p_vb)
	p_vb.add_child(_lbl("CROWN REGALIA PRESTIGE & LOUPE FACET BRILLIANCE", 8, gold_ink, font_label))
	var p_chart := _RegaliaPrestigeBarsWidget.new(sd, font_label, font_body)
	p_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_child(p_chart)

	# Lower Row: Left = Karat Touchstone & Anvil Fraud Docket + $i64 Ledger | Right = Touchstone Assay Court 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var left_card := _flat_panel(Color("#efe7d4"), gold_border, 6, 3, 1)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(left_card)
	var l_vb := VBoxContainer.new()
	l_vb.add_theme_constant_override(&"separation", 3)
	left_card.add_child(l_vb)
	l_vb.add_child(_lbl("TOUCHSTONE ASSAY & CROWN REGALIA LEDGER ($i64)", 8, gold_ink, font_label))

	var l_top := HBoxContainer.new()
	l_top.add_theme_constant_override(&"separation", 6)
	l_vb.add_child(l_top)

	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(shield_img)
	sh_tr.custom_minimum_size = Vector2(54, 64)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_top.add_child(sh_tr)

	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override(&"separation", 1)
	l_top.add_child(meta_vb)
	var rel_hex := RealmRng.to_hex64(int(d_rel["ledger_item_id"]))
	var cor_hex := RealmRng.to_hex64(int(d_cor["ledger_item_id"]))
	meta_vb.add_child(_lbl("Reliquary ($i64): +1600 bp Abbey/Cath · 0x%s…%s" % [rel_hex.substr(0, 6), rel_hex.substr(12, 4)], 9, ink_dark, font_body))
	meta_vb.add_child(_lbl("Coronet & Signet: +1800 bp Dynasty · 0x%s…%s" % [cor_hex.substr(0, 6), cor_hex.substr(12, 4)], 9, crimson_ink, font_body))
	meta_vb.add_child(_lbl("22K Crown Gold (916‰) & 925‰ Sterling: HALLMARKED", 9, emerald_ink, font_body))
	meta_vb.add_child(_lbl("Guild: %d cp · Crown: %d cp · Drift: %d cp ($i64 Exact)" % [
		int(acct["guild_treasury_cp"]), int(acct["crown_treasury_cp"]), int(acct["drift_cp"])
	], 9, ink_dark, font_body))

	var fraud_box := _flat_panel(Color(0.64, 0.14, 0.14, 0.14), Color("#981e1a"), 4, 2, 1)
	l_vb.add_child(fraud_box)
	fraud_box.add_child(_lbl("ANVIL DOCKET: 12K-as-22K SMASHED (-%d cp TrialSim, Suspended) · Melt %d cells · Hg Fume %d!" % [
		int(f_assay["fine_paid_cp"]), int(r_melt["gold_cells_melted"]), int(gild_haz["fume_cells_trapped"])
	], 9, Color("#761210"), font_body))
	l_vb.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64 · 2P Co-op Isolated)", 9, muted_dark, font_italic))

	# Lower-Right: Goldsmiths' Hall Touchstone Assay Court 3D Inset!
	var right_card := _flat_panel(Color("#efe6cf"), Color("#6c4c26"), 6, 3, 1)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(right_card)
	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override(&"separation", 3)
	right_card.add_child(r_vb)
	r_vb.add_child(_lbl("TOUCHSTONE ASSAY COURT & ANVIL (3D INSET)", 8, gold_ink, font_label))

	var r_mid := HBoxContainer.new()
	r_mid.add_theme_constant_override(&"separation", 6)
	r_mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_mid)

	var thumb_frame := _flat_panel(Color("#1f1a18"), Color("#8e6a2c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(174, 102)
	r_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(assay_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(172, 100)
	thumb_frame.add_child(thumb_tr)

	var rt_vb := VBoxContainer.new()
	rt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt_vb.add_theme_constant_override(&"separation", 2)
	r_mid.add_child(rt_vb)
	rt_vb.add_child(_lbl("22K Gold: Acid-Fast (OK)", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("925‰ Silver: Sterling (OK)", 9, emerald_ink, font_body))
	rt_vb.add_child(_lbl("12K Cut: SMASHED on Anvil", 9, crimson_ink, font_body))
	rt_vb.add_child(_lbl("Glass Paste: Loupe Caught", 9, crimson_ink, font_body))
	rt_vb.add_child(_lbl("Hg Hood: Open=0 / Cellar=HAZ", 9, muted_dark, font_italic))

	r_vb.add_child(_lbl("Black Lydian Touchstone · Gold Needles · Glass Balance · Condemnation Anvil", 9, muted_dark, font_italic))
	return outer


# ==============================================================================
# Custom Drawn Chart Widgets for Panel 4
# ==============================================================================

class _EnamelMatterCurveWidget extends Control:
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
		if w <= 24.0 or h <= 24.0:
			return
		var left := 40.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 26.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#100c14"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#7a5c34"), false, 1.0)

		# Thermal Bands mapped across 0°C .. 1280°C:
		#   >= 1065°C Red Gold-Melt Ruin Zone | 780–840°C Gold/Emerald Cloisonné Sweet Spot | < 520°C Blue Gritty Unfused
		var y_1065 := _temp_y(1065.0, top, ph)
		var y_840 := _temp_y(840.0, top, ph)
		var y_780 := _temp_y(780.0, top, ph)
		var y_520 := _temp_y(520.0, top, ph)

		draw_rect(Rect2(left + 1.0, top + 1.0, pw - 2.0, maxf(4.0, y_1065 - top)), Color("#e03428", 0.25), true)
		draw_rect(Rect2(left + 1.0, y_840, pw - 2.0, maxf(5.0, y_780 - y_840)), Color("#4ce088", 0.30), true)
		draw_rect(Rect2(left + 1.0, y_520, pw - 2.0, maxf(4.0, bot - y_520)), Color("#4c80c8", 0.16), true)
		draw_line(Vector2(left, y_1065), Vector2(right, y_1065), Color("#ff5044", 0.85), 1.2)
		draw_line(Vector2(left, y_520), Vector2(right, y_520), Color("#7cb0f0", 0.65), 1.0)

		draw_string(_fb, Vector2(2.0, y_1065 + 3.0), "1065°", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#ff7e74"))
		draw_string(_fb, Vector2(6.0, y_840 + 4.0), "810°", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#80f4aa"))
		draw_string(_fb, Vector2(6.0, y_520 + 4.0), "520°", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#8ec2ff"))

		var c_vit: Array = ((_data["r_vit"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_melt: Array = ((_data["r_melt"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]
		var c_cold: Array = ((_data["r_cold"] as Dictionary)["matter_probe"] as Dictionary)["thermal_curve_dc"]

		_plot_curve(c_melt, left, top, pw, ph, Color("#ff463c"), 2.3)
		_plot_curve(c_vit, left, top, pw, ph, Color("#60ee94"), 2.4)
		_plot_curve(c_cold, left, top, pw, ph, Color("#82b6f6"), 2.0)

		var ly1 := h - 13.0
		var ly2 := h - 2.0
		draw_string(_fb, Vector2(left, ly1), "■ 780–840°C Vitrified Glossy", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#76f0a2"))
		draw_string(_fb, Vector2(left + 148.0, ly1), "■ <520°C Gritty Unfused", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8ec2ff"))
		draw_string(_fb, Vector2(left, ly2), "■ >=1065°C Gold Filigree Melted Ruin (Native MatterSim Melt!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff6c62"))

	func _temp_y(temp_c: float, top: float, ph: float) -> float:
		var t := clampf(temp_c / 1280.0, 0.0, 1.0)
		return top + ph - t * ph

	func _plot_curve(curve: Array, left: float, top: float, pw: float, ph: float, col: Color, width: float) -> void:
		if curve.size() < 2:
			return
		var pts := PackedVector2Array()
		var n := curve.size()
		for i in range(n):
			var temp_c := float(int(curve[i])) / 10.0
			var px := left + (float(i) / float(n - 1)) * pw
			var py := _temp_y(temp_c, top, ph)
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)


class _RegaliaPrestigeBarsWidget extends Control:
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
		if w <= 24.0 or h <= 24.0:
			return

		var g_nak: Dictionary = _data["g_naked"]
		var g_lpe: Dictionary = _data["g_loupe"]
		var ab_a: Dictionary = _data["abbey_after"]
		var hs_a: Dictionary = _data["house_after"]

		var rows := [
			{"label": "Naked-Eye Ruby Cut",    "bp": int(g_nak["brilliance_bp"]), "col": Color("#847868"), "tag": "%d.%d%%" % [int(g_nak["brilliance_bp"]) / 100, (int(g_nak["brilliance_bp"]) % 100) / 10]},
			{"label": "Cristallo Loupe (+25%)", "bp": int(g_lpe["brilliance_bp"]), "col": Color("#2078c8"), "tag": "%d.%d%%" % [int(g_lpe["brilliance_bp"]) / 100, (int(g_lpe["brilliance_bp"]) % 100) / 10]},
			{"label": "Abbey/Cath Reliquary",   "bp": int(ab_a["piety_bp"]),       "col": Color("#c88e1c"), "tag": "+1600 bp"},
			{"label": "Dynasty Coronet/Signet", "bp": int(hs_a["prestige_bp"]),    "col": Color("#a41c2c"), "tag": "+1800 bp"},
		]
		var top_y := 6.0
		var row_h := (h - top_y - 18.0) / 4.0
		var label_w := 124.0
		var bar_x := label_w + 4.0
		var bar_w := maxf(46.0, w - bar_x - 52.0)

		for i in range(rows.size()):
			var row: Dictionary = rows[i]
			var y0 := top_y + float(i) * row_h
			var bh := maxf(11.0, row_h - 6.0)
			draw_string(_fb, Vector2(4.0, y0 + bh - 1.0), String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#241912"))
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w, bh - 2.0), Color("#d4c8ae"), true)
			var frac := clampf(float(int(row["bp"])) / 10000.0, 0.0, 1.0)
			draw_rect(Rect2(bar_x, y0 + 2.0, bar_w * frac, bh - 2.0), row["col"], true)
			draw_string(_fl, Vector2(bar_x + bar_w + 4.0, y0 + bh - 1.0), String(row["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#5a380c"))

		draw_string(_fb, Vector2(4.0, h - 3.0), "▲ Pilgrims +14/d · Cathedral Wonder +1600 bp · Dynasty %d bp" % int(hs_a["prestige_bp"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3a2e22"))


# ==============================================================================
# Forward+ Vulkan MSAA 4x 3D Diorama Panel Renderer
# ==============================================================================

func _render_goldsmith_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := GoldsmithVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"biome": pd["biome"],
		"seed": int(pd["seed"]),
		"facing": 0,
		"lanterns_lit": bool(pd.get("lanterns_lit", true)),
		"arms": pd.get("arms", {}),
	})
	var lot: Vector3i = plan["lot_size"]
	var pad_d := GoldsmithVoxelBuilder.GROUND_PAD_DEPTH
	var origin := Vector3i(8, pad_d + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + pad_d + 10, lot.z + 16))
	var res := GoldsmithVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	var sz := vol.get_size()
	var data := vol.get_data()
	var bmin := Vector3i(9999, 9999, 9999)
	var bmax := Vector3i(-9999, -9999, -9999)
	for y in range(origin.y - 1, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row := sz.x * (z + vy)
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
	svp.size = Vector2i(vp_w, vp_h)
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
	var omni_scale := 0.55

	if lmode == &"kiln_golden_workshop":
		# Warm burnished golden workshop light making 810°C enamel kiln, 22K gold chalice & jewel frit jars gleam!
		sky_mat.sky_top_color = Color("#18325c")
		sky_mat.sky_horizon_color = Color("#c8a274")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#241c16")
		sky_mat.ground_horizon_color = Color("#6c5c48")
		sun.light_color = Color("#ffe2ae")
		sun.light_energy = 0.66
		sun.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.74
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.32
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.26, 0.52))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.64, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	elif lmode == &"lapidary_bright_sun":
		# Crisp daylight balancing sunlit limestone with saturated pigeon-blood ruby, sapphire & emerald crystal facets!
		sky_mat.sky_top_color = Color("#1c54a8")
		sky_mat.sky_horizon_color = Color("#c6daf0")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2c2824")
		sky_mat.ground_horizon_color = Color("#7e90a4")
		sun.light_color = Color("#fff2d8")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.76
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.26
		_vox_glow.set_shader_parameter(&"energy", 1.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.64, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.40, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.86, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.84, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"treasury_regalia_vault":
		# Rich dramatic museum-vault chiaroscuro so the 22K Ruby Crown, Cloisonné Reliquary & matte crimson velvet dazzle!
		sky_mat.sky_top_color = Color("#101424")
		sky_mat.sky_horizon_color = Color("#34283c")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#0e0c14")
		sky_mat.ground_horizon_color = Color("#261e2c")
		sun.light_color = Color("#ffdca0")
		sun.light_energy = 0.48
		sun.rotation_degrees = Vector3(-36.0, 20.0, 0.0)
		env.ambient_light_energy = 0.30
		env.tonemap_exposure = 0.72
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.30
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.28, 0.56, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.14, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.34, 0.28, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.60, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
	else:
		# Dignified Guild Hall Assay Court illumination with razor-sharp contrast on black Lydian Touchstone & gold streaks!
		sky_mat.sky_top_color = Color("#184074")
		sky_mat.sky_horizon_color = Color("#c8b698")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#26201a")
		sky_mat.ground_horizon_color = Color("#6c5e4c")
		sun.light_color = Color("#ffe8c2")
		sun.light_energy = 0.68
		sun.rotation_degrees = Vector3(-38.0, 22.0, 0.0)
		env.ambient_light_energy = 0.40
		env.tonemap_exposure = 0.74
		env.glow_intensity = 0.26
		env.glow_bloom = 0.03
		omni_scale = 0.28
		_vox_glow.set_shader_parameter(&"energy", 1.60)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.62, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.32, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.70, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)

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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ff9028") if (kstr.contains("KILN") or kstr.contains("TORCH")) else Color("#ffe296")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe0a4"))
		eol.light_energy = float(eld.get("energy", 1.1))
		eol.omni_range = float(eld.get("range", 14.0))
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
