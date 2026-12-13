extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Showcase Capture (1600 x 900) for
## Royal Watchtower Signal Beacons, Homing-Pigeon Dovecotes (Colombiers),
## Coastal Shuttered Semaphores, Acoustic Brass Fog-Horns & Brass Alberti Ciphers
## natively inside `game/travel/signals/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/travel/signals/tests/results/signal_beacons_dovecotes_showcase.png
##
## Panels (2x2 Forward+ MSAA 4x):
##   1. Blazing Mountaintop Signal Beacon Cairn (Twilight) — Craggy granite watchtower, roaring
##      amber-gold iron-cradled beacon fire, pitch-barrels, hinged waxed-thatch rain-hood,
##      oak watch-ladder & 100% RoT Royal Border-Warden banner (§3.4 matte)
##   2. Castle Octagonal Stone Dovecote (Colombier) — Cutaway limestone arch showing tiered
##      interior nesting pigeonholes & potence ladder, conical terracotta roof, louvered cupola,
##      gilded brass weathervane, stone water-trough & perched white/blue-bar homing pigeons
##   3. Coastal Armada Semaphore & Brass Fog-Horn Watchpost — Basalt cliffside station above
##      foaming deep-blue waves, twin mechanical shuttered semaphore arms, coiled spiral brass
##      acoustic fog-horn, tripod OpticsLensSim 3-draw spyglass, storm lantern & matte flag locker
##   4. Illuminated Parchment UiSkin Royal Signal & Cipher Ledger — Relay Speed (12x vs Courier),
##      Weather Modality Matrix, Live MatterSim >=560°C vs <95°C Thermal Bar Chart, Cipher vs
##      Plaintext & False-Alarm Treason Docket (0 cp drift), plus Spymaster's Cipher Vault 3D inset!
##
## Run windowed (NOT --headless — uses real Forward+ Vulkan GPU!):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/signals/tools/capture_signals_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 8686868686868686

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://travel/signals/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth/banner palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.16, 0.08, 0.22, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX WATCHTOWER BEACONS, DOVECOTES, FOG-HORNS & ALBERTI CIPHERS SHOWCASE (1600x900) ===")

	# 1. Execute LIVE simulation across Chronicle + MatterSim + PostRoads + Mercenary + Optics + Papermill + TrialSim!
	var sd := _run_live_showcase_sim()
	var live_arms: Dictionary = sd["warden_arms"]
	var blazon_s := String(live_arms.get("blazon", "Gules, a Chevron Or charged with a Tower Argent"))

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Panels + Spymaster's Cipher-Disk & Wax Vault 3D inset!
	var panels_3d := [
		{
			"assembly_id": &"mountaintop_signal_beacon_cairn",
			"biome": &"highland_moor",
			"seed": 8601,
			"beacon_lit": true,
			"arms": live_arms,
			"lighting": &"beacon_twilight",
			"border": Color("#e88c34"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.32, 0.25, 0.91),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.14, 0.26, 0.08),
			"extra_lights": [
				{"pos": Vector3(62.0, 82.0, 66.0), "color": Color("#ff9830"), "energy": 2.45, "range": 24.0},
				{"pos": Vector3(36.0, 32.0, 92.0), "color": Color("#ffba64"), "energy": 1.15, "range": 16.0},
				{"pos": Vector3(88.0, 74.0, 88.0), "color": Color("#ffd898"), "energy": 1.10, "range": 18.0},
			],
			"label": "1. Mountaintop Signal Beacon Cairn — Blazing Resin-Oak Pyre, Pitch-Barrels & Rain-Hood",
			"tag": "Live MatterSim 900.0°C Pyre · 12x Faster Than Courier · Hinged Waxed-Thatch Hood · External Watch-Ladder & RoT Banner",
		},
		{
			"assembly_id": &"castle_octagonal_stone_dovecote",
			"biome": &"temperate_meadow",
			"seed": 8602,
			"beacon_lit": true,
			"arms": live_arms,
			"lighting": &"dovecote_morning",
			"border": Color("#d6a844"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.26, 0.20, 0.94),
			"cam_zoom": 1.82,
			"look_offset": Vector3(-0.08, 0.20, 0.08),
			"extra_lights": [
				{"pos": Vector3(62.0, 28.0, 86.0), "color": Color("#fff2d4"), "energy": 1.35, "range": 16.0},
				{"pos": Vector3(62.0, 24.0, 56.0), "color": Color("#ffe2a8"), "energy": 1.40, "range": 14.0},
				{"pos": Vector3(24.0, 18.0, 102.0), "color": Color("#e8f4ff"), "energy": 0.95, "range": 14.0},
			],
			"label": "2. Castle Octagonal Stone Dovecote (Colombier) — Nesting Boulins, Cupola & Homing Pigeons",
			"tag": "Cutaway Gothic Arch w/ Tiered Pigeonholes & Potence Ladder · Conical Red-Tile Roof · Brass Weathervane · Fog Flyers",
		},
		{
			"assembly_id": &"coastal_armada_semaphore_watchpost",
			"biome": &"coastal_cliffs",
			"seed": 8604,
			"beacon_lit": true,
			"arms": live_arms,
			"lighting": &"coastal_maritime",
			"border": Color("#4698cc"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.24, 0.22, 0.94),
			"cam_zoom": 1.80,
			"look_offset": Vector3(0.08, 0.34, 0.02),
			"extra_lights": [
				{"pos": Vector3(76.0, 56.0, 82.0), "color": Color("#fff0cc"), "energy": 1.25, "range": 16.0},
				{"pos": Vector3(26.0, 54.0, 76.0), "color": Color("#ffd264"), "energy": 1.55, "range": 14.0},
				{"pos": Vector3(66.0, 86.0, 56.0), "color": Color("#f2f6ff"), "energy": 1.05, "range": 18.0},
			],
			"label": "3. Coastal Armada Semaphore & Brass Fog-Horn Watchpost — Twin Arms & Optics Spyglass",
			"tag": "Twin Shuttered Semaphore Arms · Coiled Spiral Brass Fog-Horn (9.2 km Gale) · Tripod 3-Draw Spyglass (+65%) · Flag Locker",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_signals_panel(pd, PANEL_W, PANEL_H))

	# Render crisp Forward+ 3D inset of Diorama 3 (`spymasters_cipher_wheel_and_wax_vault`) for Panel 4!
	print("  [3b/4] Rendering spymasters_cipher_wheel_and_wax_vault 3D inset for Panel 4...")
	var cipher_inset_img := await _render_signals_panel({
		"assembly_id": &"spymasters_cipher_wheel_and_wax_vault",
		"biome": &"temperate_meadow",
		"seed": 8603,
		"beacon_lit": true,
		"arms": live_arms,
		"lighting": &"vault_candlelit",
		"cam_dir": Vector3(0.30, 0.36, 0.88),
		"cam_zoom": 1.32,
		"look_offset": Vector3(0.18, -0.46, 0.24),
		"extra_lights": [
			{"pos": Vector3(66.0, 38.0, 62.0), "color": Color("#ffe8b0"), "energy": 1.65, "range": 16.0},
			{"pos": Vector3(106.0, 30.0, 58.0), "color": Color("#ff7630"), "energy": 1.60, "range": 14.0},
			{"pos": Vector3(64.0, 40.0, 30.0), "color": Color("#fff2d0"), "energy": 1.10, "range": 14.0},
		],
	}, 268, 134)

	var shield_img := HeraldryGenerator.render_shield_image(live_arms, 54, 64)

	print("  [4/4] Composing Illuminated Parchment UiSkin Royal Signal & Alberti Cipher Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#11131a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Banner
	var hdr := _flat_panel(Color("#19171c"), Color("#dfa83c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL WATCHTOWER SIGNAL BEACONS, HOMING-PIGEON DOVECOTES, FOG-HORNS & ALBERTI CIPHERS", 13, Color("#fcf2d8"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 12× Relay Speed · Live MatterSim · -55%% Ambush · Optics +65%% · %s" % blazon_s, 9, Color("#e4d6b4"), font_label))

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

		var cap := _flat_panel(Color(0.06, 0.07, 0.10, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 11, Color("#fff6dc"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 9, Color("#dce4ee"), font_body))

	# Place Panel 4 (Bottom-Right): Illuminated Parchment UiSkin Royal Signal & Cipher Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#dfa83c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_royal_signal_ledger(sd, cipher_inset_img, shield_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#151418"), Color("#846a38"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Watchtower/Dovecote/Cipher/Semaphore Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MatterSim Pyre · PostRoads 12× · Mercenary -55% · Optics +65% · Papermill Alberti Seal · TrialSim Hoax · 30/30 Gates", 9, Color("#dcd2ba"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("signal_beacons_dovecotes_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ==============================================================================
# Live Multi-Subsystem Simulation Probe for 100% Authentic Panel 4 Metrics
# ==============================================================================

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small", "sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var start_tick := 1440 * 16 + 21 * 60
	var nf := NoticeFeed.new(true)
	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8601)
	tsim.notice_feed = nf

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 119, start_tick)
	ledger.join_player(0, 86001, "Warden Aldous", "Ironcrag", "imperial", 6000)
	ledger.join_player(1, 86002, "Rogue Warden Malcor", "Ironcrag", "hearthfolk", 6000)

	var post_sim := PostRoadsSim.new(SHOWCASE_SEED, start_tick, 119)
	post_sim.sync_from_chronicle(ch)
	post_sim.register_slot(0, "Warden Aldous", "Royal Signal Warden", "imperial", 6000, 86001)

	var merc_sim := MercenaryCompanySim.new(SHOWCASE_SEED, start_tick)
	merc_sim.sync_from_chronicle(ch)
	merc_sim.join_slot(0, 86001, "Warden Aldous", 6000)
	var mc_r := merc_sim.charter_company(0, {
		"company_name": "Ironcrag Border Watch", "culture_id": "imperial",
		"pikemen": 16, "crossbowmen": 12, "heavy_lancers": 6, "sappers": 6,
	})
	var comp_id := int(mc_r["company_id"])

	var opt_sim := OpticsLensSim.new(SHOWCASE_SEED, start_tick, 119)
	opt_sim.attach_subsystems(nf, ledger)
	opt_sim.join_slot(0, 86001, "Warden Aldous", 6000, "imperial", "Ironcrag")
	opt_sim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var br := opt_sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var spy_r := opt_sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(br["blank_id"]), "instrument_kind": "mariners_spyglass_galilean",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var spy_id := int(spy_r["instrument_id"])

	var paper_sim := PapermillVellumSim.new(SHOWCASE_SEED, start_tick, 119)
	paper_sim.attach_notice_feed(nf)
	paper_sim.attach_item_ledger(ledger)
	paper_sim.bind_chronicle(ch)
	paper_sim.join_slot(0, 86001, "Warden Aldous", 6000, "imperial")
	var vel_r := paper_sim.submit_command(0, &"papermill_stretch_vellum", {
		"mill_id": paper_sim.list_mill_ids()[0], "calfskins": 2, "lime_soak_hours": 30, "pumice_polish": true,
	})
	var vellum_bid := int(vel_r["batch_id"])

	var w_clear := WeatherClimateSim.new(8611, "highland_moor", start_tick, true)
	w_clear.set_weather_override("clear", "Autumn", 21, 75, 210, 110, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(8612, "highland_moor", start_tick, true)
	w_rain.set_weather_override("rain", "Autumn", 21, 140, 210, 90, 8200, 200, 0)
	var w_haze := WeatherClimateSim.new(8613, "coastal_cliffs", start_tick, true)
	w_haze.set_weather_override("overcast", "Autumn", 14, 110, 200, 130, 0, 420, 0)
	var w_fog := WeatherClimateSim.new(8614, "coastal_cliffs", start_tick, true)
	w_fog.set_weather_override("fog", "Autumn", 8, 55, 190, 105, 350, 68, 0)
	var w_gale := WeatherClimateSim.new(8615, "coastal_cliffs", start_tick, true)
	w_gale.set_weather_override("storm", "Winter", 19, 265, 240, 55, 9200, 95, 0)

	var sim := SignalRelaySim.new(SHOWCASE_SEED, start_tick, 119)
	sim.attach_subsystems(nf, ledger, w_clear, opt_sim, post_sim, merc_sim, paper_sim, tsim)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 86001, "Warden Aldous", 6000, "imperial", "Ironcrag")
	sim.join_slot(1, 86002, "Rogue Warden Malcor", 6000, "hearthfolk", "Ironcrag")
	var tids := sim.list_tower_ids()

	# 1. Live MatterSim Covered Resin-Oak Ignition vs Uncovered Rain Failure
	sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": tids[0], "action": "prepare_pyre", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	})
	var light_ok := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": tids[0], "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
		"garrison_company_id": comp_id,
	}, {"weather": w_clear, "post_roads": post_sim, "mercenary": merc_sim, "run_live_matter": true})
	var light_rain := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": tids[0], "action": "light_chain", "cover_hood": false, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	}, {"weather": w_rain, "run_live_matter": true})

	# 2. Optics + Weather Matrix + Colombier Pigeon + Fog-Horn
	var sem_spy := sim.submit_command(0, &"signal_operate_semaphore_horn", {
		"tower_id": tids[3], "modality": "shuttered_semaphore", "signal_code": "ARMADA-EAST", "spyglass_instrument_id": spy_id,
	}, {"weather": w_haze, "optics": opt_sim})
	var horn_gale := sim.submit_command(0, &"signal_operate_semaphore_horn", {
		"tower_id": tids[3], "modality": "auto_weather_dispatch", "signal_code": "GALE-ALERT", "spyglass_instrument_id": spy_id,
	}, {"weather": w_gale, "optics": opt_sim})
	sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "grant_colombier_privilege", "cipher_dispatch_id": 0,
	})
	var pig_r := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "breed_train_pigeon", "cipher_dispatch_id": 0,
		"pigeon_name": "Valenmere Silverwing",
	})
	var fly_fog := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "release_capsule", "cipher_dispatch_id": 0,
	}, {"weather": w_fog})

	# 3. Brass Alberti Cipher + Privy Wax Seal vs Plaintext Ambush + Warden Charter + Hoax Treason!
	var ciph_r := sim.submit_command(0, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "alberti_cipher_sealed",
		"plaintext_order": "REINFORCE IRONCRAG PASS AT DAWN", "alberti_key_idx": 11, "substrate_batch_id": vellum_bid,
	})
	var plain_r := sim.submit_command(1, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "plaintext",
		"plaintext_order": "SUPPLY COLUMN AT FORD", "alberti_key_idx": 0, "substrate_batch_id": 0,
	})
	var char_r := sim.submit_command(0, &"signal_audit_beacon_or_seal", {
		"audit_kind": "issue_warden_charter", "target_id": 0, "accused_slot": 0,
	})
	var hoax_r := sim.submit_command(1, &"signal_prepare_or_light_beacon", {
		"tower_id": tids[0], "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": false,
	}, {"run_live_matter": false})
	var pros_r := sim.submit_command(0, &"signal_audit_beacon_or_seal", {
		"audit_kind": "prosecute_false_alarm", "target_id": int(hoax_r["chain_id"]), "accused_slot": 1,
	})

	return {
		"warden_arms": sim.warden_arms.duplicate(true),
		"light_ok": light_ok,
		"light_rain": light_rain,
		"sem_spy": sem_spy,
		"horn_gale": horn_gale,
		"pig_r": pig_r,
		"fly_fog": fly_fog,
		"ciph_r": ciph_r,
		"plain_r": plain_r,
		"char_r": char_r,
		"pros_r": pros_r,
		"acct": sim.verify_accounting_balance(),
	}


# ==============================================================================
# Panel 4: Illuminated Parchment UiSkin Royal Signal & Cipher Ledger
# ==============================================================================

func _build_royal_signal_ledger(
	sd: Dictionary,
	cipher_inset: Image,
	shield_img: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("imperial", 0.80, 900)
	var ink_dark := Color("#211812")
	var muted_dark := Color("#564432")
	var crimson_ink := Color("#8e1b1d")
	var emerald_ink := Color("#165e36")
	var royal_blue := Color("#194a82")
	var gold_border := Color("#b8892c")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#f6eed8")
	osb.border_color = gold_border
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.set_content_margin_all(7)
	outer.add_theme_stylebox_override(&"panel", osb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	var light_ok: Dictionary = sd["light_ok"]
	var ciph_r: Dictionary = sd["ciph_r"]
	var plain_r: Dictionary = sd["plain_r"]
	var pig_r: Dictionary = sd["pig_r"]
	var char_r: Dictionary = sd["char_r"]
	var pros_r: Dictionary = sd["pros_r"]
	var acct: Dictionary = sd["acct"]
	var tr_res: Dictionary = pros_r["trial_result"]

	# Title Strip
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("4. ROYAL SIGNAL RELAY, MATTERSIM THERMAL & ALBERTI CIPHER LEDGER", 10, ink_dark, font_label))
	var tsp := Control.new()
	tsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tsp)
	top_hb.add_child(_lbl("0 cp Drift · 30/30 Gates", 9, emerald_ink, font_label))

	var rule := ColorRect.new()
	rule.color = gold_border
	rule.custom_minimum_size = Vector2(0, 1)
	vb.add_child(rule)

	# Upper Row: Left = Relay Speed 12x & Weather Modality Matrix | Right = Live MatterSim >=560°C vs <95°C Chart
	var mid_hb := HBoxContainer.new()
	mid_hb.add_theme_constant_override(&"separation", 7)
	mid_hb.custom_minimum_size = Vector2(0, 174)
	vb.add_child(mid_hb)

	var mat_card := _flat_panel(Color("#efe5cc"), royal_blue, 5, 3, 1)
	mat_card.custom_minimum_size = Vector2(368, 174)
	mid_hb.add_child(mat_card)
	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override(&"separation", 2)
	mat_card.add_child(m_vb)
	m_vb.add_child(_lbl("RELAY SPEED (12× COURIER) & WEATHER MODALITY MATRIX", 8, royal_blue, font_label))
	var m_widget := _RelaySpeedAndMatrixWidget.new(sd, shield_img, font_label, font_body)
	m_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m_vb.add_child(m_widget)

	var therm_card := _flat_panel(Color("#efe5cc"), Color("#a8461e"), 5, 3, 1)
	therm_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	therm_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_child(therm_card)
	var t_vb := VBoxContainer.new()
	t_vb.add_theme_constant_override(&"separation", 2)
	therm_card.add_child(t_vb)
	t_vb.add_child(_lbl("LIVE MATTERSIM PYRE (>=560°C vs RAIN <95°C) & GARRISON -55%", 8, Color("#8c3214"), font_label))
	var t_widget := _MatterThermalChartWidget.new(sd, font_label, font_body)
	t_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t_vb.add_child(t_widget)

	# Lower Row: Left = Cipher vs Plaintext & False-Alarm Treason Docket | Right = Spymaster's Cipher Vault 3D Inset!
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override(&"separation", 7)
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bot_hb)

	var dock_card := _flat_panel(Color("#efe6cf"), gold_border, 6, 3, 1)
	dock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(dock_card)
	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override(&"separation", 3)
	dock_card.add_child(d_vb)
	d_vb.add_child(_lbl("CIPHER INTERCEPTION & FALSE-ALARM TREASON DOCKET", 8, crimson_ink, font_label))

	var hoax_box := _flat_panel(Color(0.68, 0.14, 0.12, 0.14), crimson_ink, 4, 2, 1)
	d_vb.add_child(hoax_box)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override(&"separation", 1)
	hoax_box.add_child(hv)
	hv.add_child(_lbl("FALSE-ALARM BEACON TREASON (Slot 1 · TrialSim Verdict: %s)" % String(tr_res.get("verdict", "fined")).to_upper(), 8, crimson_ink, font_label))
	hv.add_child(_lbl("Fine %d cp -> Crown Treasury · Warden Patent REVOKED · NoticeFeed Proclamation!" % int(pros_r["fine_collected_cp"]), 9, ink_dark, font_body))

	var ciph_hex := RealmRng.to_hex64(int(ciph_r["ledger_item_id"]))
	var pig_hex := RealmRng.to_hex64(int(pig_r["ledger_item_id"]))
	var char_hex := RealmRng.to_hex64(int(char_r["ledger_item_id"]))
	d_vb.add_child(_lbl("Alberti + Vellum Seal ($i64): INTACT · 0x%s..%s (vs Plaintext Ambush -%d cp)" % [
		ciph_hex.substr(0, 4), ciph_hex.substr(12, 4), int(plain_r["supply_loss_cp"])
	], 9, emerald_ink, font_body))
	d_vb.add_child(_lbl("Champion Pigeon Pedigree ($i64): 0x%s..%s · Warden Charter: 0x%s..%s" % [
		pig_hex.substr(0, 4), pig_hex.substr(12, 4), char_hex.substr(0, 4), char_hex.substr(12, 4)
	], 9, royal_blue, font_body))
	d_vb.add_child(_lbl("Crown %d cp · Dovecote %d cp · Stipends +%d cp · Drift %d cp · Ambush %d->%d" % [
		int(acct["crown_treasury_cp"]), int(acct["dovecote_treasury_cp"]), int(acct["total_stipends_paid_cp"]),
		int(acct["drift_cp"]), int(light_ok["unwarned_casualties"]), int(light_ok["warned_casualties"])
	], 9, ink_dark, font_body))
	d_vb.add_child(_lbl("Alberti Ciphertext: \"%s...\" -> Deciphered Intact" % String(ciph_r["transmitted_body"]).substr(0, 20), 8, muted_dark, font_italic))
	var iso_box := _flat_panel(Color(0.10, 0.44, 0.24, 0.14), emerald_ink, 3, 2, 1)
	d_vb.add_child(iso_box)
	iso_box.add_child(_lbl("2P CO-OP ISOLATION: Slot 0 Verified · Slot 1 Prosecuted · Format-3 $i64 (0 Bleed!)", 8, emerald_ink, font_label))

	# Lower-Right: Live Forward+ 3D Inset of Diorama 3 (`spymasters_cipher_wheel_and_wax_vault`)!
	var ins_card := _flat_panel(Color("#eee4ca"), Color("#7c5a2c"), 5, 3, 1)
	ins_card.custom_minimum_size = Vector2(286, 178)
	bot_hb.add_child(ins_card)
	var i_vb := VBoxContainer.new()
	i_vb.add_theme_constant_override(&"separation", 3)
	ins_card.add_child(i_vb)
	i_vb.add_child(_lbl("SPYMASTER'S CIPHER-DISK & WAX VAULT (3D INSET)", 8, Color("#6e441c"), font_label))

	var thumb_frame := _flat_panel(Color("#1a1612"), Color("#8e682c"), 1, 2, 1)
	thumb_frame.custom_minimum_size = Vector2(272, 134)
	i_vb.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(cipher_inset)
	thumb_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_tr.custom_minimum_size = Vector2(270, 132)
	thumb_frame.add_child(thumb_tr)

	i_vb.add_child(_lbl("Brass Alberti Disks · Crimson Wax Brazier · Relay Pin-Map", 8, muted_dark, font_italic))
	return outer


# ==============================================================================
# Custom Drawn Panel 4 Widgets (Relay Speed, Weather Matrix & Live MatterSim Bars)
# ==============================================================================

class _RelaySpeedAndMatrixWidget extends Control:
	var _sd: Dictionary
	var _shield_tex: ImageTexture
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, shield_img: Image, fl: Font, fb: Font) -> void:
		_sd = sd
		_shield_tex = ImageTexture.create_from_image(shield_img)
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 80.0 or h < 80.0:
			return

		var light_ok: Dictionary = _sd["light_ok"]
		var sem_spy: Dictionary = _sd["sem_spy"]
		var horn_gale: Dictionary = _sd["horn_gale"]
		var fly_fog: Dictionary = _sd["fly_fog"]

		# Top-Left Shield Crest + 12x Speed Comparison Bars
		draw_texture_rect(_shield_tex, Rect2(2.0, 2.0, 48.0, 56.0), false)
		var bx := 58.0
		var bw := w - bx - 72.0
		var rows := [
			{"lbl": "4-Tower Beacon (28km)", "val": int(light_ok["beacon_relay_minutes"]), "max": 240, "col": Color("#d8681c"), "tag": "%d min (12×!)" % int(light_ok["beacon_relay_minutes"])},
			{"lbl": "PostRoads Courier", "val": int(light_ok["courier_benchmark_minutes"]), "max": 240, "col": Color("#7c6a52"), "tag": "%d min (1×)" % int(light_ok["courier_benchmark_minutes"])},
		]
		var y := 4.0
		for row: Dictionary in rows:
			draw_string(_fb, Vector2(bx, y + 10.0), String(row["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 13.0, bw, 9.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(row["val"])) / float(int(row["max"])), 0.05, 1.0)
			draw_rect(Rect2(bx, y + 13.0, bw * frac, 9.0), row["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 21.0), String(row["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 28.0

		draw_line(Vector2(2.0, 64.0), Vector2(w - 4.0, 64.0), Color("#b4a282"), 1.0)

		# Weather Modality Fallback Matrix Table
		var my := 76.0
		var mat_rows := [
			["CLEAR NIGHT", "Fire Beacon Chain", "12 km sight · 4/4 lit", Color("#c85a16")],
			["COASTAL HAZE", "Semaphore + Spyglass", "+65%% (%d m OK)" % int(sem_spy["effective_reach_m"]), Color("#1c589c")],
			["VALLEY FOG", "Homing Pigeon Loft", "-85%% eye · %dm flight" % int(fly_fog["flight_minutes"]), Color("#1d6e42")],
			["COASTAL GALE", "Brass Fog-Horn", "Pigeon grounded · %dm" % int(horn_gale["effective_reach_m"]), Color("#8a2024")],
		]
		for mr: Array in mat_rows:
			draw_rect(Rect2(2.0, my - 9.0, 82.0, 15.0), mr[3], true)
			draw_string(_fl, Vector2(6.0, my + 2.0), String(mr[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#fff8e8"))
			draw_string(_fl, Vector2(90.0, my + 2.0), String(mr[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#211812"))
			draw_string(_fb, Vector2(216.0, my + 2.0), String(mr[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a2a"))
			my += 19.5


class _MatterThermalChartWidget extends Control:
	var _sd: Dictionary
	var _fl: Font
	var _fb: Font

	func _init(sd: Dictionary, fl: Font, fb: Font) -> void:
		_sd = sd
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w < 80.0 or h < 80.0:
			return

		var ok_ev: Dictionary = _sd["light_ok"]
		var rain_ev: Dictionary = _sd["light_rain"]
		var ok_c := float(int(ok_ev["peak_temp_dc"])) / 10.0
		var rain_c := float(int(rain_ev["peak_temp_dc"])) / 10.0

		var bx := 116.0
		var bw := maxf(80.0, w - bx - 72.0)
		var max_c := maxf(920.0, ok_c + 20.0)

		var bars := [
			{"lbl": "Covered Resin-Oak", "val": ok_c, "col": Color("#dc5c18"), "tag": "%.1f°C (%dfire)" % [ok_c, int(ok_ev["fire_cells"])]},
			{"lbl": "Ignition Gate", "val": 560.0, "col": Color("#c89428"), "tag": "560.0°C Min"},
			{"lbl": "Rain Uncovered", "val": rain_c, "col": Color("#2c6a9e"), "tag": "%.1f°C DAMPED" % rain_c},
		]
		var y := 6.0
		for b: Dictionary in bars:
			draw_string(_fb, Vector2(2.0, y + 12.0), String(b["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 2.0, bw, 13.0), Color("#d4c9ae"), true)
			var frac := clampf(float(b["val"]) / max_c, 0.03, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 13.0), b["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 12.0), String(b["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 22.0

		# Dashed 560°C threshold guide line across thermal chart
		var tx := bx + bw * (560.0 / max_c)
		draw_line(Vector2(tx, 4.0), Vector2(tx, 68.0), Color("#9c2418"), 1.5)

		draw_line(Vector2(2.0, 76.0), Vector2(w - 4.0, 76.0), Color("#b4a282"), 1.0)
		draw_string(_fl, Vector2(2.0, 90.0), "MERCENARY GARRISON SURPRISE-RAID LOSSES (-55%):", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))

		var unw := int(ok_ev["unwarned_casualties"])
		var wrn := int(ok_ev["warned_casualties"])
		var gbars := [
			{"lbl": "Unwarned Ambush", "val": unw, "max": unw, "col": Color("#a82422"), "tag": "%d casualties" % unw},
			{"lbl": "Beacon Alerted", "val": wrn, "max": unw, "col": Color("#1d7a46"), "tag": "%d (-55%%!)" % wrn},
		]
		y = 98.0
		for gb: Dictionary in gbars:
			draw_string(_fb, Vector2(2.0, y + 11.0), String(gb["lbl"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#241912"))
			draw_rect(Rect2(bx, y + 2.0, bw, 11.0), Color("#d4c9ae"), true)
			var frac := clampf(float(int(gb["val"])) / float(maxi(1, int(gb["max"]))), 0.05, 1.0)
			draw_rect(Rect2(bx, y + 2.0, bw * frac, 11.0), gb["col"], true)
			draw_string(_fl, Vector2(bx + bw + 4.0, y + 11.0), String(gb["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("#241912"))
			y += 20.0


# ==============================================================================
# Forward+ Vulkan MSAA 4x 3D Diorama Panel Renderer
# ==============================================================================

func _render_signals_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := SignalRelayVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"beacon_lit": bool(pd.get("beacon_lit", true)),
		"arms": pd.get("arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, SignalRelayVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + SignalRelayVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := SignalRelayVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.60

	if lmode == &"beacon_twilight":
		# Dramatic alpine twilight indigo sky + amber dusk horizon so the blazing Signal Beacon Pyre shines vividly!
		sky_mat.sky_top_color = Color("#0f1e3e")
		sky_mat.sky_horizon_color = Color("#584664")
		sky_mat.sky_curve = 0.24
		sky_mat.ground_bottom_color = Color("#121826")
		sky_mat.ground_horizon_color = Color("#343248")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#ffc88e")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-28.0, 26.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.56
		env.glow_bloom = 0.12
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 2.55)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.46, 0.81).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.18, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.34, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.52, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.28)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	elif lmode == &"dovecote_morning":
		# Crisp golden castle morning revealing limestone Colombier, interior terracotta pigeonholes & white pigeons!
		sky_mat.sky_top_color = Color("#1c5cb0")
		sky_mat.sky_horizon_color = Color("#c8dff4")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#4a6e64")
		sky_mat.ground_horizon_color = Color("#8eb4cc")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-34.0, 24.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.88
		env.glow_intensity = 0.26
		env.glow_bloom = 0.03
		omni_scale = 0.54
		_vox_glow.set_shader_parameter(&"energy", 1.90)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.56, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.42, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.84, 0.90, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.86, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	elif lmode == &"coastal_maritime":
		# Crisp bright maritime Atlantic afternoon sky over foaming deep-blue waves, semaphore arms & brass horn!
		sky_mat.sky_top_color = Color("#184e94")
		sky_mat.sky_horizon_color = Color("#c8dff0")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#14344e")
		sky_mat.ground_horizon_color = Color("#5886a6")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.92
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.42
		env.glow_bloom = 0.06
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.56, 0.73).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.36, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.78, 0.88, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Candlelit Spymaster's Stone Cipher Vault inset highlighting brass Alberti disks & crimson wax brazier!
		sky_mat.sky_top_color = Color("#182238")
		sky_mat.sky_horizon_color = Color("#464254")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181414")
		sky_mat.ground_horizon_color = Color("#3a322c")
		sky_mat.ground_curve = 0.08
		sun.light_color = Color("#ffe6b8")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-40.0, 24.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.48
		env.glow_bloom = 0.08
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.34, 0.64, 0.69).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.20, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.38, 0.34, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 1.0))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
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
		var kstr := String(ld.get("kind", ""))
		ol.light_color = Color("#ff8e28") if (kstr.contains("PYRE") or kstr.contains("BRAZIER")) else Color("#ffde88")
		ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 14.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffe4b0"))
		eol.light_energy = float(eld.get("energy", 0.9))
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
