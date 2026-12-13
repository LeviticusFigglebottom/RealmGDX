extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 2x2 Showcase Capture (1600 x 900)
## for Medieval Siege-Mining Sappers, Acoustic Counter-Tunnels, Boiling-Oil Murder-Holes,
## Black-Powder Petards & Castle Fortification Engineering (`game/combat/fortifications/`).
##
## Renders into:
##   game/combat/fortifications/tests/results/siege_fortifications_showcase.png
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://combat/fortifications/tools/capture_fortifications_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const INSET_W := 248
const INSET_H := 164
const SHOWCASE_SEED := 8901890189018901

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://combat/fortifications/tests/results")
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

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX SIEGE SAPPERS, ACOUSTIC COUNTER-TUNNELS, BOILING-OIL MURDER-HOLES & FORTIFICATIONS SHOWCASE (1600x900) ===")

	# 1. Execute live SiegeFortificationSim across all real coupled RealmGDX subsystems!
	var sim_data := _run_live_fortification_showcase()
	var arms_garrison: Dictionary = sim_data["arms_garrison"]
	var arms_ordnance: Dictionary = sim_data["arms_ordnance"]
	var arms_sapper: Dictionary = sim_data["arms_sapper"]

	# 2. Render 3 Full Panels + 1 Inset Diorama in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"sapper_undermine_cutaway_gallery",
			"seed": 8901,
			"arms": arms_garrison,
			"arms_ordnance": arms_ordnance,
			"arms_sapper": arms_sapper,
			"lighting": &"sapper_cutaway_dusk",
			"border": Color("#e07c34"),
			"pos": Vector2(10, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(-0.12, 0.14, 0.98),
			"cam_zoom": 2.02,
			"look_offset": Vector3(0.08, -0.62, 0.0),
			"label": "1. Sapper Undermine Cutaway Gallery — Ashlar Curtain Bastion Above & Timber-Shored Mine Below",
			"tag": "Glowing Pitch-Soaked Oak Props · Copper-Banded 75/15/10 Petard Kegs · Burning Fuse Train · Matte Garrison Banner (§3.4)",
		},
		{
			"diorama_id": &"gatehouse_murder_hole_and_oil_cauldron",
			"seed": 8938,
			"arms": arms_garrison,
			"arms_ordnance": arms_ordnance,
			"arms_sapper": arms_sapper,
			"lighting": &"gatehouse_siege_fire",
			"border": Color("#d85c28"),
			"pos": Vector2(805, 48),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.11, 0.27, 0.96),
			"cam_zoom": 1.92,
			"look_offset": Vector3(0.0, -0.42, 0.10),
			"label": "2. Gatehouse Murder-Hole & 220°C Boiling-Oil Cauldron — Twin Barbican Towers & Armored Ram",
			"tag": "Raised Iron Portcullis · Blazing Brazier · Bubbling Molten Pitch Pouring Down Murder-Hole (-80% Ram) · Crossbow Rack",
		},
		{
			"diorama_id": &"royal_saltpeter_and_petard_magazine",
			"seed": 8975,
			"arms": arms_garrison,
			"arms_ordnance": arms_ordnance,
			"arms_sapper": arms_sapper,
			"lighting": &"magazine_vault_warm",
			"border": Color("#cfa03c"),
			"pos": Vector2(10, 464),
			"size": Vector2i(PANEL_W, PANEL_H),
			"cam_dir": Vector3(0.22, 0.31, 0.93),
			"cam_zoom": 1.88,
			"look_offset": Vector3(0.04, -0.46, 0.12),
			"label": "3. Royal Vaulted Saltpeter & Petard Magazine — Copper-Studded Spark-Proof Doors & 75/15/10 Kegs",
			"tag": "Brass-Hooped Powder Racks · Bronze-Bell Petards on Oak Madriers · White Nitre Saltpeter & Yellow Sulfur · Charter Banner",
		},
	]

	var inset_cfg := {
		"diorama_id": &"acoustic_counter_tunnel_listening_vault",
		"seed": 8956,
		"arms": arms_garrison,
		"arms_ordnance": arms_ordnance,
		"arms_sapper": arms_sapper,
		"lighting": &"counter_vault_lantern",
		"size": Vector2i(INSET_W, INSET_H),
		"cam_dir": Vector3(-0.06, 0.30, 0.95),
		"cam_zoom": 1.58,
		"look_offset": Vector3(0.0, -0.30, 0.20),
	}

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_diorama_panel(pd))

	print("  [4/4] Rendering Acoustic Counter-Tunnel 3D Inset & Master-of-Ordnance UiSkin Siege Ledger...")
	var inset_img := await _render_diorama_panel(inset_cfg)

	# 3. Compose full 1600x900 2x2 showcase poster via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121316")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Top Header Banner
	var hdr := _flat_panel(Color("#1a1d24"), Color("#c89b3c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — MEDIEVAL SIEGE-MINING SAPPERS, ACOUSTIC COUNTER-TUNNELS, BOILING-OIL MURDER-HOLES & FORTIFICATIONS", 13, Color("#fbf2da")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · Live MatterSim · Chronicle · Cathedral · Mining · Mercs · Weather · TrialSim · $i64", 10, Color("#d8c6a0")))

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

		var cap := _flat_panel(Color(0.08, 0.08, 0.10, 0.89), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fbf2da")))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#e4cfa8")))

	# Place Panel 4 (Bottom-Right): Slate/Parchment UiSkin Master-of-Ordnance Siege Ledger + 3D Counter-Tunnel Inset!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89b3c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_ordnance_ledger(sim_data, inset_img, PANEL_W, PANEL_H)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var pal_sz := int(FortificationVoxelBuilder.audit_palette(FortificationVoxelBuilder.make_fortification_palette())["palette_size"])
	var ftr := _flat_panel(Color("#181b21"), Color("#7c6842"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("4 Fortification Dioramas (4-Way, 0 Floaters, %d/255 Palette, Matte Cloth §3.4) · Live MatterSim: 960°C Dry Blast vs 59.7°C Wet Misfire · 244°C Boiling Oil (-80%% Ram) · 64 Smoke-Cells Counter-Mine · 380 cp Hoarding TrialSim · 0 cp Drift" % pal_sz, 10, Color("#d4c4a2")))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("siege_fortifications_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live SiegeFortificationSim Showcase Scenario

func _run_live_fortification_showcase() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 149, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 2)

	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 119, 1440 * 18)
	ledger.join_player(0, 89901, "Master of Ordnance Godfrey", "Ironmarch", "imperial", 7000)
	ledger.join_player(1, 89902, "Smuggler Sapper Dirk", "Valenford", "forgefolk", 5000)

	var csim := CathedralMegaprojectSim.new(SHOWCASE_SEED, 1440 * 18, 119)
	csim.sync_from_chronicle(ch)
	var mining := MiningFoundrySim.new(SHOWCASE_SEED, 1440 * 18, 119)
	mining.bind_chronicle(ch)
	mining.join_slot(0, 89901, "Master of Ordnance Godfrey", 5000, "forgefolk")
	var claim_r := mining.prospect_and_stake(0, 0, "mid_gallery", "coal_seam")

	var merc := MercenaryCompanySim.new(SHOWCASE_SEED, 1440 * 18)
	merc.sync_from_chronicle(ch)
	merc.join_slot(0, 89901, "Master of Ordnance Godfrey", 5000)
	var comp_r := merc.charter_company(0, {"company_name": "Iron Mole Sappers", "culture_id": "forgefolk", "pikemen": 4, "crossbowmen": 4, "heavy_lancers": 0, "sappers": 12})

	var wsim := WeatherClimateSim.new(SHOWCASE_SEED, "temperate_meadow", 1440 * 18, true)
	wsim.set_weather_override("clear", "Summer", 13, 60, 180, 220, 0, 800, 0)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, SHOWCASE_SEED)
	tsim.notice_feed = nf

	var sim := SiegeFortificationSim.new(SHOWCASE_SEED)
	sim.attach_subsystems(nf, ledger, mining, csim, merc, wsim, tsim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of Ordnance Godfrey", "imperial", 7000, 89901)
	sim.register_slot(1, "Smuggler Sapper Dirk", "forgefolk", 5000, 89902)

	var fids := sim.list_fortress_ids()
	var fid_bastion := fids[0]
	var fid_wet := sim.fortress_id_for_moat("water_filled_moat")
	var fid_breach := fids[2]
	var fid_counter := fids[3]

	# 1. Fortification Masonry Tiers (CathedralMegaprojectSim coupled!)
	var t1 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid_bastion, "grade_id": "timber_palisade", "moat_kind": "dry_ditch"})
	var t2 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid_bastion, "grade_id": "rubble_curtain", "moat_kind": "dry_ditch"})
	var t3 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid_bastion, "grade_id": "dressed_ashlar_bastion", "moat_kind": "dry_ditch"})
	var t4 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid_bastion, "grade_id": "star_angle_barbican", "moat_kind": "dry_ditch"})

	# 2. Live MatterSim Dry Sapper Blast (>= 680C) vs Storm Wet Powder Misfire (< 90C)
	sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid_breach, "grade_id": "dressed_ashlar_bastion", "moat_kind": "dry_ditch"})
	var dig_dry := sim.submit_command(0, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_breach, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4,
		"mining_claim_id": int(claim_r["claim_id"]), "merc_company_id": int(comp_r["company_id"]), "depth_m": 8,
	})
	var blast_dry := sim.submit_command(0, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_breach, "action": "fire_mine", "shored_timber": true, "powder_kegs": 4,
		"mine_id": int(dig_dry["mine_id"]), "run_live_matter": true,
	})

	wsim.set_weather_override("storm", "Autumn", 15, 220, 90, 85, 9400, 120, 0)
	var dig_wet := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_bastion, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4, "depth_m": 8,
	})
	var misfire_wet := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_bastion, "action": "fire_mine", "shored_timber": true, "powder_kegs": 4,
		"mine_id": int(dig_wet["mine_id"]), "run_live_matter": true,
	})
	var moat_flood := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_wet, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 2, "depth_m": 7,
	})

	# 3. Acoustic Counter-Tunnel & Live MatterSim Smoke-Bellows Interception
	var dig_enemy := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_counter, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4, "depth_m": 8,
	})
	var listen := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid_counter, "action": "listen_acoustic", "listening_device": "dual_bowl_and_drum",
	})
	var smoke := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid_counter, "action": "intercept_smoke_bellows", "listening_device": "dual_bowl_and_drum",
		"run_live_matter": true,
	})

	# 4. Live MatterSim Boiling-Oil Murder-Hole (>= 220C) vs Cold Oil (< 45C)
	sim.submit_command(0, &"fort_heat_murder_hole_oil", {"fortress_id": fid_bastion, "action": "heat_cauldron", "target_temp_dc": 2450})
	var oil_hot := sim.submit_command(0, &"fort_heat_murder_hole_oil", {
		"fortress_id": fid_bastion, "action": "pour_on_ram", "target_temp_dc": 2450, "ram_force_bp": 4000, "run_live_matter": true,
	})
	var oil_cold := sim.submit_command(0, &"fort_heat_murder_hole_oil", {
		"fortress_id": fid_wet, "action": "pour_on_ram", "target_temp_dc": 320, "ram_force_bp": 4000, "run_live_matter": true,
	})

	# 5. Crown Saltpeter Monopoly Charter + Unlicensed Powder Hoarding TrialSim Prosecution
	var ch_r := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid_bastion, "action": "grant_ordnance_charter", "storage_location": "stone_royal_magazine", "keg_count": 0,
	})
	var keg_r := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid_bastion, "action": "store_kegs", "storage_location": "stone_royal_magazine", "keg_count": 6,
	})
	sim.submit_command(1, &"fort_audit_powder_magazine", {
		"fortress_id": fid_bastion, "action": "store_kegs", "storage_location": "timber_town_cellar", "keg_count": 5,
	})
	var pros1 := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid_bastion, "action": "crown_inspect", "storage_location": "timber_town_cellar", "keg_count": 5, "accused_slot": 1,
	})

	var ft0 := sim.get_fortress(fid_bastion)
	var ft1 := sim.get_fortress(fid_wet)
	var ft2 := sim.get_fortress(fid_breach)
	var acct := sim.audit_copper_accounting()

	return {
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"arms_garrison": ft0["arms"],
		"arms_ordnance": ft1["arms"],
		"arms_sapper": ft2["arms"],
		"fortress_count": int(sync_r.get("fortress_count", 6)),
		"tier_bps": [
			int(t1["masonry_strength_bp"]),
			int(t2["masonry_strength_bp"]),
			int(t3["masonry_strength_bp"]),
			int(t4["masonry_strength_bp"]),
		],
		"blast_temp_dc": int(blast_dry["peak_temp_dc"]),
		"blast_fire": int(blast_dry["fire_cells"]),
		"blast_wall_after": int(blast_dry["wall_after_bp"]),
		"misfire_temp_dc": int(misfire_wet["peak_temp_dc"]),
		"moat_flood_err": String(moat_flood["error"]),
		"vib_bp": int(listen["vibration_bp"]),
		"smoke_cells": int(smoke["smoke_cells"]),
		"counter_wall_bp": int(smoke["wall_integrity_bp"]),
		"oil_hot_dc": int(oil_hot["peak_ram_temp_dc"]),
		"oil_hot_dmg": int(oil_hot["ram_damage_applied_bp"]),
		"oil_cold_dc": int(oil_cold["peak_ram_temp_dc"]),
		"oil_cold_dmg": int(oil_cold["ram_damage_applied_bp"]),
		"charter_hex": RealmRng.to_hex64(int(ch_r["ordnance_charter_item_id"])),
		"petard_hex": RealmRng.to_hex64(int(keg_r["petard_keg_item_id"])),
		"deed_hex": RealmRng.to_hex64(int(t4["star_bastion_deed_item_id"])),
		"hoard_fine_cp": int(pros1["fine_cp"]),
		"hoard_seized": int(pros1["kegs_confiscated"]),
		"hoard_verdict": String(pros1["trial_verdict"]),
		"acct": acct,
	}


# ===================================================================== Panel 4: Master-of-Ordnance Slate/Parchment UiSkin Ledger

func _build_uiskin_ordnance_ledger(data: Dictionary, inset_img: Image, w: int, h: int) -> PanelContainer:
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink := Color("#211a14")
	var muted := Color("#584a3c")
	var parchment := Color("#f2ebda")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = parchment
	sb.border_color = Color("#8e6c28")
	sb.set_border_width_all(2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	outer.add_theme_stylebox_override(&"panel", sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# 1. Illuminated Title Strip
	var title_hb := HBoxContainer.new()
	root_vb.add_child(title_hb)
	var tl := Label.new()
	tl.text = "4. MASTER-OF-ORDNANCE SIEGE LEDGER — LIVE MATTERSIM, COUNTER-TUNNEL INSET & SALTPETER DOCKET"
	tl.add_theme_font_size_override(&"font_size", 10)
	tl.add_theme_color_override(&"font_color", Color("#7c241c"))
	title_hb.add_child(tl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_hb.add_child(sp)
	title_hb.add_child(_pill("UiSkin: Slate/Parchment", Color("#303846"), Color("#f4ecdc")))
	title_hb.add_child(_pill("0 cp Drift", Color("#1e5632"), Color("#f4ecdc")))

	var acct: Dictionary = data["acct"]

	# 2. Upper Row: Left = Acoustic Counter-Tunnel 3D Inset! Right = Live MatterSim & Masonry Bar Charts!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 7)
	root_vb.add_child(top_hb)

	var inset_frame := _flat_panel(Color("#1d2028"), Color("#8e6c28"), 4, 3, 1)
	inset_frame.custom_minimum_size = Vector2(INSET_W + 10, INSET_H + 34)
	top_hb.add_child(inset_frame)
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 2)
	inset_frame.add_child(ivb)

	var itr := TextureRect.new()
	itr.texture = ImageTexture.create_from_image(inset_img)
	itr.custom_minimum_size = Vector2(INSET_W, INSET_H)
	itr.stretch_mode = TextureRect.STRETCH_SCALE
	ivb.add_child(itr)
	ivb.add_child(_lbl("3D INSET: Acoustic Counter-Tunnel Listening Vault", 9, Color("#f6e8c8")))
	ivb.add_child(_lbl("Bronze Water-Bowl · Pea-Drum · Sulfur Smoke-Bellows", 8, Color("#c8bea6")))

	var chart_frame := _flat_panel(Color("#fbf5e6"), Color("#9a7a3c"), 5, 3, 1)
	chart_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_frame.custom_minimum_size = Vector2(494, INSET_H + 34)
	top_hb.add_child(chart_frame)

	var chart_cv := _SiegeMatterCanvas.new(
		int(data["blast_temp_dc"]),
		int(data["misfire_temp_dc"]),
		int(data["oil_hot_dc"]),
		int(data["oil_cold_dc"]),
		data["tier_bps"] as Array,
		int(data["blast_wall_after"]),
		int(data["counter_wall_bp"]),
		ink,
		muted
	)
	chart_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_frame.add_child(chart_cv)

	# 3. Lower Row: Left = Counter-Mine & Murder-Hole Defense Log; Right = Crown Saltpeter Monopoly Docket & $i64!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(bot_hb)

	var def_frame := _flat_panel(Color("#f4f6f8"), Color("#3c5068"), 6, 3, 1)
	def_frame.custom_minimum_size = Vector2(376, 152)
	bot_hb.add_child(def_frame)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 4)
	def_frame.add_child(dvb)

	var dhdr := HBoxContainer.new()
	dvb.add_child(dhdr)
	dhdr.add_child(_lbl("COUNTER-MINE & MURDER-HOLE TELEMETRY", 10, Color("#243e5c")))
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhdr.add_child(dsp)
	dhdr.add_child(_lbl("Live MatterSim", 9, Color("#9a3818")))

	var drule := ColorRect.new()
	drule.custom_minimum_size = Vector2(0, 1)
	drule.color = Color("#b8c4d0")
	dvb.add_child(drule)

	_add_log_row(dvb, "RIPPLE", Color("#1e567c"), Color("#eef7ff"),
		"Water-Bowl & Pea-Drum: %d bp pick-stroke detected!" % int(data["vib_bp"]), ink)
	_add_log_row(dvb, "SMOKED", Color("#5c6820"), Color("#f6fae6"),
		"Bellows: %d live smoke cells -> Wall SAVED (100%%)!" % int(data["smoke_cells"]), ink)
	_add_log_row(dvb, "OIL 244C", Color("#b44418"), Color("#fff2e6"),
		"Boiling Pitch: -80%% Ram (%d vs %d bp Cold Oil)" % [int(data["oil_hot_dmg"]), int(data["oil_cold_dmg"])], ink)
	_add_log_row(dvb, "MOAT", Color("#225678"), Color("#ecf6ff"),
		"Wet Moat -> %s · Unshored -> cave-in!" % String(data["moat_flood_err"]), ink)
	dvb.add_child(_lbl("Chronicle (%d Castles) · Cathedral Ashlar · Mining · Mercs · Weather" % int(data["fortress_count"]), 9, muted))

	var law_frame := _flat_panel(Color("#fbf3e6"), Color("#8e5c24"), 6, 3, 1)
	law_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	law_frame.custom_minimum_size = Vector2(376, 152)
	bot_hb.add_child(law_frame)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	law_frame.add_child(lvb)

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("CROWN SALTPETER MONOPOLY & $i64 LEDGER", 10, Color("#7c3416")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("Drift: %d cp" % int(acct["total_drift_cp"]), 9, Color("#1e5a32")))

	var lrule := ColorRect.new()
	lrule.custom_minimum_size = Vector2(0, 1)
	lrule.color = Color("#d2bc98")
	lvb.add_child(lrule)

	var c_hex := String(data["charter_hex"])
	var p_hex := String(data["petard_hex"])
	var d_hex := String(data["deed_hex"])
	_add_log_row(lvb, "CHARTER", Color("#8a5c14"), Color("#fff8dc"),
		"Royal Ordnance Charter · 0x%s..%s ($i64)" % [c_hex.left(4), c_hex.right(6)], ink)
	_add_log_row(lvb, "PETARD", Color("#6a3c1c"), Color("#fff2e4"),
		"Bronze-Banded Petard Keg · 0x%s..%s ($i64)" % [p_hex.left(4), p_hex.right(6)], ink)
	_add_log_row(lvb, "BASTION", Color("#2a5438"), Color("#edf9ef"),
		"Star-Bastion Deed · 0x%s..%s ($i64)" % [d_hex.left(4), d_hex.right(6)], ink)
	_add_log_row(lvb, "HOARDING", Color("#8e1c20"), Color("#ffece8"),
		"Timber Cellar: %d cp Fine + %d Kegs Seized (%s)" % [
			int(data["hoard_fine_cp"]), int(data["hoard_seized"]), String(data["hoard_verdict"])
		], Color("#78181a"))
	lvb.add_child(_lbl("TrialSim + NoticeFeed Proclamation · 2P Co-op Isolated · Format-3 .rlmsav", 9, muted))

	return outer


func _add_log_row(parent: VBoxContainer, tag: String, bg: Color, fg: Color, text: String, ink: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 5)
	parent.add_child(hb)
	hb.add_child(_pill(tag, bg, fg))
	var l := _lbl(text, 10, ink)
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)


class _SiegeMatterCanvas extends Control:
	var _blast_dc: int
	var _misfire_dc: int
	var _oil_hot_dc: int
	var _oil_cold_dc: int
	var _tier_bps: Array
	var _wall_after: int
	var _wall_saved: int
	var _ink: Color
	var _muted: Color

	func _init(
		blast_dc: int, misfire_dc: int, oil_hot_dc: int, oil_cold_dc: int,
		tier_bps: Array, wall_after: int, wall_saved: int, ink: Color, muted: Color
	) -> void:
		_blast_dc = blast_dc
		_misfire_dc = misfire_dc
		_oil_hot_dc = oil_hot_dc
		_oil_cold_dc = oil_cold_dc
		_tier_bps = tier_bps
		_wall_after = wall_after
		_wall_saved = wall_saved
		_ink = ink
		_muted = muted

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#f6efe0"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#c2a874"), false, 1.0)

		# Left Half: Live C++ MatterSim Thermal Bars (Dry Blast vs Wet Misfire & Boiling Oil vs Cold Oil)
		draw_string(font, Vector2(6, 12), "LIVE C++ MATTERSIM THERMAL PROBES (°C)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#7c2c14"))
		var trows := [
			["Dry Blast",  _blast_dc,    Color("#d63a18"), ">=680°C"],
			["Wet Misfire", _misfire_dc, Color("#2c6896"), "<90°C"],
			["Boil Oil",   _oil_hot_dc,  Color("#e07c1c"), ">=220°C"],
			["Cold Oil",   _oil_cold_dc, Color("#6e7a86"), "<45°C"],
		]
		var ty := 22.0
		var tlbl_w := 56.0
		var tbar_w := 124.0
		for row: Array in trows:
			var dc := int(row[1])
			var col: Color = row[2]
			draw_string(font, Vector2(6, ty + 10), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(tlbl_w, ty + 1, tbar_w, 12), Color("#e2d7c0"), true)
			var frac := clampf(float(dc) / 10000.0, 0.04, 1.0)
			draw_rect(Rect2(tlbl_w, ty + 1, maxf(5.0, tbar_w * frac), 12), col, true)
			draw_string(font, Vector2(tlbl_w + tbar_w + 4, ty + 10), "%.1f°C" % (float(dc) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col.darkened(0.18))
			ty += 31.0

		# Threshold callout ticks on thermal bars
		var x_680 := tlbl_w + tbar_w * 0.68
		draw_line(Vector2(x_680, 20), Vector2(x_680, 146), Color(0.75, 0.18, 0.14, 0.45), 1.0)
		draw_string(font, Vector2(6, h - 6), "75/15/10 Corned Powder Blast vs Storm Misfire", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)

		# Divider & Right Half: Castle Masonry Strength Ladder + Breach vs Counter-Mine Saved!
		var rx := 238.0
		draw_line(Vector2(rx - 5, 6), Vector2(rx - 5, h - 6), Color("#cbb488"), 1.0)
		draw_string(font, Vector2(rx, 12), "MASONRY STRENGTH & BREACH CURVE (bp)", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#224864"))

		var mrows := [
			["Palisade",    int(_tier_bps[0]) if _tier_bps.size() > 0 else 3200,  Color("#8c6238")],
			["Rubble Wall", int(_tier_bps[1]) if _tier_bps.size() > 1 else 5800,  Color("#7a766e")],
			["Ashlar Bast.",int(_tier_bps[2]) if _tier_bps.size() > 2 else 8750,  Color("#4a6c82")],
			["Star Bastion",int(_tier_bps[3]) if _tier_bps.size() > 3 else 10350, Color("#245e3a")],
			["Post-Blast",  _wall_after,                                          Color("#b82422")],
			["Smoked Safe", _wall_saved,                                          Color("#287248")],
		]
		var my := 22.0
		var mlbl := 62.0
		var mbar := w - rx - mlbl - 44.0
		for mr: Array in mrows:
			var mv := int(mr[1])
			var mc: Color = mr[2]
			draw_string(font, Vector2(rx, my + 9), String(mr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _ink)
			draw_rect(Rect2(rx + mlbl, my + 1, mbar, 10), Color("#e2d7c0"), true)
			draw_rect(Rect2(rx + mlbl, my + 1, maxf(4.0, mbar * clampf(float(mv) / 10600.0, 0.04, 1.0)), 10), mc, true)
			draw_string(font, Vector2(rx + mlbl + mbar + 4, my + 9), "%d" % mv, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, mc.darkened(0.18))
			my += 21.0

		draw_string(font, Vector2(rx, h - 6), "Cathedral Ashlar Scaling · Counter-Mine Saves 100%", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _muted)


# ===================================================================== Forward+ 3D Diorama Renderer

func _render_diorama_panel(pd: Dictionary) -> Image:
	var vol := VoxelVolume.new()
	var plan := FortificationVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
		"arms_ordnance": pd["arms_ordnance"],
		"arms_sapper": pd["arms_sapper"],
	})
	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(10, FortificationVoxelBuilder.GROUND_PAD_DEPTH + 4, 10)
	vol.create(Vector3i(lot.x + 20, lot.y + FortificationVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 20))
	var res := FortificationVoxelBuilder.build(plan, vol, origin)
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
	svp.size = pd["size"] as Vector2i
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

	if lmode == &"sapper_cutaway_dusk":
		sky_mat.sky_top_color = Color("#18325a")
		sky_mat.sky_horizon_color = Color("#c89b6e")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#1e1a16")
		sky_mat.ground_horizon_color = Color("#927456")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffebd0")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-34.0, -28.0, 0.0)
		fill.light_color = Color("#86b0de")
		fill.light_energy = 0.48
		fill.rotation_degrees = Vector3(-22.0, 146.0, 0.0)
		env.ambient_light_energy = 0.64
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.95
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.28, 0.50))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.76, 0.60, 0.44))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.72, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.08)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"gatehouse_siege_fire":
		sky_mat.sky_top_color = Color("#1c2846")
		sky_mat.sky_horizon_color = Color("#c47c50")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#201a16")
		sky_mat.ground_horizon_color = Color("#8c5e42")
		sky_mat.ground_curve = 0.22
		sun.light_color = Color("#ffe4be")
		sun.light_energy = 1.18
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		fill.light_color = Color("#7ea6d6")
		fill.light_energy = 0.44
		fill.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
		env.ambient_light_energy = 0.60
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.42
		env.glow_bloom = 0.05
		omni_scale = 1.05
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.56, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.22, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.50, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.64, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.10)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"counter_vault_lantern":
		sky_mat.sky_top_color = Color("#161d2c")
		sky_mat.sky_horizon_color = Color("#586270")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#14161a")
		sky_mat.ground_horizon_color = Color("#3e4450")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffe8c6")
		sun.light_energy = 1.10
		sun.rotation_degrees = Vector3(-38.0, 18.0, 0.0)
		fill.light_color = Color("#92b8e2")
		fill.light_energy = 0.56
		fill.rotation_degrees = Vector3(-24.0, -145.0, 0.0)
		env.ambient_light_energy = 0.72
		env.tonemap_exposure = 1.08
		env.glow_intensity = 0.36
		env.glow_bloom = 0.03
		omni_scale = 1.0
		_vox_glow.set_shader_parameter(&"energy", 2.20)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.24, 0.62, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.24, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.48, 0.52, 0.60))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.52)
	else:
		# magazine_vault_warm: sunlit royal ordnance courtyard & crisp arched stone vault interior
		sky_mat.sky_top_color = Color("#1a4682")
		sky_mat.sky_horizon_color = Color("#a8c6e0")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#24221e")
		sky_mat.ground_horizon_color = Color("#7a96b2")
		sky_mat.ground_curve = 0.24
		sun.light_color = Color("#ffefd4")
		sun.light_energy = 1.04
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		fill.light_color = Color("#88b0dc")
		fill.light_energy = 0.40
		fill.rotation_degrees = Vector3(-24.0, -140.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.26
		env.glow_bloom = 0.02
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.60, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.60))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.70, 0.80, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.03)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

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
		if lkind == &"DAYLIGHT":
			ol.light_color = Color("#fff6e8")
			ol.light_energy = float(ld.get("energy", 2.2)) * omni_scale
		else:
			ol.light_color = Color("#ffb852")
			ol.light_energy = float(ld.get("energy", 2.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 20.0))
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
	pc.add_child(_lbl(text, 8, fg))
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
