extends SceneTree
## Windowed Forward+ Vulkan MSAA 4x 4-Panel Royal Dockyards & Armada Showcase Capture (1600 x 900)
## natively inside `game/world/shipyards/`.
##
## Renders into:
##   game/world/shipyards/tests/results/shipyards_armada_showcase.png
##
## Panels:
##   1. Slipway Keel & Ribs Dock — Half-planked Seasoned-Oak Royal Carrack skeleton on sloped timber
##      launching ways over sunlit blue harbour water, timber scaffolding, jib crane & live Heraldry ensign
##   2. Ropewalk & Sail Loft — Cutaway timber-truss shed with stretched hemp hawsers, wooden pulley-blocks,
##      folded striped matte linen mainsails (STYLE_RULES §3.4), heraldic display mainsail & tarred canvas
##   3. Careening Beach & Pitch Cauldron — Shingled tidal beach with canted hull propped on oak shores
##      exposing barnacle-fouled & fresh-pitched planks beside smoking iron pitch cauldron & pine-tar barrels
##   4. Nautical Parchment UiSkin Admiralty Slipway Registry, Letter of Marque Prize Court & Blockade Chart
##      with live HeraldryGenerator naval ensigns!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/shipyards/tools/capture_shipyards_showcase.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const PANEL_W := 785
const PANEL_H := 406
const SHOWCASE_SEED := 9191919191919191

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/shipyards/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.30)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.0, 0.0, 0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)

	await process_frame
	print("=== REALMGDX ROYAL DOCKYARDS, WARSHIP BUILDING & LETTERS OF MARQUE SHOWCASE (1600x900) ===")

	# 1. Run full live cross-system ShipyardArmadaSim + Chronicle + Astronomy + Weather + Sailing + Maritime + M8EconomySiege + ItemLedger + TrialSim + NoticeFeed scenario!
	var sim_data := _run_live_shipyards_showcase_sim()

	# 2. Render Panels 1, 2, 3 in Forward+ Vulkan MSAA 4x!
	var panels_3d := [
		{
			"diorama_id": &"slipway_keel_and_ribs_dock",
			"biome": &"lakeland",
			"seed": 9101,
			"arms": sim_data["crown_arms"],
			"lighting": &"harbour_morning",
			"border": Color("#d4a848"),
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.46, 0.35, 0.82),
			"cam_zoom": 1.52,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.04, 0.10, 0.04),
			"label": "1. Royal Slipway Keel & Ribs Dock — Half-Planked Seasoned-Oak Carrack",
			"tag": "Sloped Timber Ways · Sunlit Blue Harbour · Curved Oak Ribs, Scaffolding & Jib Crane · Live Heraldic Ensign",
		},
		{
			"diorama_id": &"ropewalk_and_sail_loft",
			"biome": &"temperate_meadow",
			"seed": 9142,
			"arms": sim_data["carrack_arms"],
			"lighting": &"sail_loft_golden",
			"border": Color("#c87e3c"),
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.28, 0.28, 0.92),
			"cam_zoom": 1.50,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.06, -0.14, 0.06),
			"label": "2. Ropewalk & Sail Loft — Stretched Hemp Hawsers & Striped Matte Mainsails",
			"tag": "Hammer-Beam Timber Shed · Twisted Hawser Rigging & Pulley Blocks · Folded Striped Linen (§3.4 Matte) & Heraldic Sail",
		},
		{
			"diorama_id": &"careening_beach_and_pitch_cauldron",
			"biome": &"lakeland",
			"seed": 9224,
			"arms": sim_data["rival_arms"],
			"lighting": &"careening_sunset",
			"border": Color("#d88642"),
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.22, 0.36, 0.90),
			"cam_zoom": 1.56,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.10, 0.02, 0.02),
			"label": "3. Careening Beach & Smoking Pitch Cauldron — Canted Hull & Barnacle Refit",
			"tag": "Canted Hull Propped on 6 Oak Shores · Barnacles vs Glossy Fresh Pitch · Blazing Cauldron, Smoke Plume & Surf",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["diorama_id"], pd["lighting"]])
		imgs.append(await _render_shipyard_panel(pd))

	print("  [4/4] Composing Nautical Parchment UiSkin Admiralty Slipway Registry, Prize Court & Blockade Chart...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1622")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_bold: Font = load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Royal Admiralty Navy & Brass Header Strip
	var hdr := _flat_panel(Color("#122234"), Color("#d4a848"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL DOCKYARDS, VOXEL WARSHIP BUILDING, LETTERS OF MARQUE & NAVAL BLOCKADES", 13, Color("#f7edd4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · Spring-Tide Launch · Seasoned Oak vs Dry-Rot · $i64 Marque Prize Court · Maritime & M8 Blockades", 10, Color("#aed6ea"), font_label))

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

		var cap := _flat_panel(Color(0.05, 0.10, 0.16, 0.84), bcol, 5, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 44)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#faf0d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 10, Color("#d0dfe8"), font_body))

	# Place Panel 4 (Bottom-Right): Nautical Parchment UiSkin Admiralty Slipway Registry, Prize Court & Blockade Chart!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a848")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_admiralty_parchment_panel(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_bold, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#0e1a28"), Color("#4b6c88"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Shipyard Dioramas (16/16 4-Way, 0 Floaters, 182/255 Palette, Matte Cloth §3.4) · 4 Warship Classes · 80/20 Prize Court · 2P Isolated · Format-3 $i64", 10, Color("#b8cfe0"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("shipyards_armada_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Cross-System Admiralty Scenario

func _run_live_shipyards_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 97, DataRoot.schema_path(), {"world.size": "small"})):
		ch.call(&"run_years", 3)

	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	var astro := AstronomyOmensSim.new(SHOWCASE_SEED, 14 * 1440, "clear")
	var wth := WeatherClimateSim.new(SHOWCASE_SEED, "wetland_coastal", 14 * 1440)
	var sailing := SailingNavalSim.new(SHOWCASE_SEED, 240.0, 14.0)
	var msim := MaritimeShippingSim.new(SHOWCASE_SEED, 14 * 1440)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)
	var ws := WorldSilhouettes.new(SHOWCASE_SEED)
	ws.seed_from_chronicle(ch)
	var econ := M8EconomySiege.new(ws, SHOWCASE_SEED)
	econ.attach_notice_feed(nf)

	var ledger := ItemLedger.new(null, SHOWCASE_SEED, 104, 14 * 1440)
	ledger.join_player(0, 78001, "Admiral Vance", "Port Royalmere", "imperial", 5000)
	ledger.join_player(1, 78002, "Red Calico", "Port Royalmere", "fjordfolk", 5000)

	var sim := ShipyardArmadaSim.new(SHOWCASE_SEED, 14 * 1440, 104)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wth)
	sim.attach_sailing_sim(sailing)
	sim.attach_maritime_sim(msim)
	sim.attach_economy_sim(econ)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)

	var rids := sim.list_realm_ids()
	var crown_r := rids[0]
	var enemy_r := rids[1]
	var neutral_r := rids[2]
	sim.join_slot(0, 78001, "Admiral Vance", crown_r, 5500)
	sim.join_slot(1, 78002, "Red Calico", crown_r, 5500)
	var dy0 := sim.list_dockyard_ids()[0]

	# Slot 0: Seasoned-Oak Royal Carrack -> Spring Tide Clean Launch -> Marque -> 80/20 Prize Court -> Blockade!
	sim.set_tick(14 * 1440)
	var l0 := sim.submit_command(0, &"shipyard_lay_keel", {
		"dockyard_id": dy0, "vessel_class": "royal_carrack", "timber_grade": "seasoned_oak", "ship_name": "HMS Crown Sovereign"
	})
	var v0 := int(l0["vessel_id"])
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": v0, "action": "advance_stage"})
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": v0, "action": "advance_stage"})
	var ln0 := sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": v0, "action": "launch"})

	# Measure marine fouling & Careening Refit on a Fast Caravel too
	var lc := sim.submit_command(0, &"shipyard_lay_keel", {
		"dockyard_id": dy0, "vessel_class": "fast_caravel", "timber_grade": "seasoned_oak", "ship_name": "HMS Tidehawk"
	})
	var vc := int(lc["vessel_id"])
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vc, "action": "advance_stage"})
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vc, "action": "advance_stage"})
	sim.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": vc, "action": "launch"})
	wth.set_weather_override("storm", "Winter", 16, 275, 180, -20, 9400, 95)
	var wear_c := sim.apply_voyage_wear(0, vc, 20)
	var careen_c := sim.submit_command(0, &"shipyard_careen_refit", {"vessel_id": vc})

	# Reset to clean day for Prize Court & Blockade
	var mq0 := sim.submit_command(0, &"shipyard_admiralty_action", {"action": "issue_marque", "target_realm_id": enemy_r, "duration_days": 90})
	var enemy_port := sim._first_settlement_for_realm(enemy_r)
	var prize0 := sim.submit_command(0, &"shipyard_admiralty_action", {
		"action": "raid_merchant", "vessel_id": v0, "target_port_id": enemy_port,
		"target_realm_id": enemy_r, "cargo_value_cp": 1255,
	})

	var blk_port := enemy_port
	if not msim.ports.has(blk_port) or not econ.market_schedules.has(blk_port):
		for pid: int in ShipyardArmadaSim._sorted_int_keys(msim.ports):
			if econ.market_schedules.has(pid):
				blk_port = pid
				break
	var pre_grain := msim.get_port_price_bps(blk_port, "grain")
	var blk0 := sim.submit_command(0, &"shipyard_naval_blockade", {"vessel_id": v0, "target_port_id": blk_port, "action": "impose"})
	sim.submit_command(0, &"shipyard_naval_blockade", {"vessel_id": v0, "target_port_id": blk_port, "action": "tick_pressure"})
	var post_grain := msim.get_port_price_bps(blk_port, "grain")
	var m8_snap := econ.compute_market_snapshot(blk_port)

	# Slot 1: Rushed Green-Timber Caravel -> Neap-Tide Grounding + Neutral Raid -> Black-Flag Pirate!
	sim.set_tick(7 * 1440)
	var l1 := sim.submit_command(1, &"shipyard_lay_keel", {
		"dockyard_id": dy0, "vessel_class": "fast_caravel", "timber_grade": "green_timber", "ship_name": "Dread Barnacle"
	})
	var v1 := int(l1["vessel_id"])
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": v1, "action": "advance_stage"})
	sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": v1, "action": "advance_stage"})
	var ln1 := sim.submit_command(1, &"shipyard_advance_or_launch", {"vessel_id": v1, "action": "launch"})
	var neutral_port := sim._first_settlement_for_realm(neutral_r)
	var pir1 := sim.submit_command(1, &"shipyard_admiralty_action", {
		"action": "raid_merchant", "vessel_id": v1, "target_port_id": neutral_port,
		"target_realm_id": neutral_r, "cargo_value_cp": 1100,
	})

	var crown_d := sim.get_realm(crown_r)
	var rival_d := sim.get_realm(enemy_r)
	var carrack_d := sim.get_vessel(v0)
	var caravel1_d := sim.get_vessel(v1)
	return {
		"crown_name": String(crown_d["name"]),
		"rival_name": String(rival_d["name"]),
		"crown_arms": crown_d["arms"],
		"rival_arms": rival_d["arms"],
		"carrack_arms": carrack_d["ensign_arms"],
		"dockyard_name": String(sim.get_dockyard(dy0)["port_name"]),
		"blockade_port_name": String((msim.ports[blk_port] as Dictionary)["name"]),
		"neutral_port_name": String((sim.settlements.get(neutral_port, {}) as Dictionary).get("name", "Amberbay")),
		"carrack": carrack_d,
		"caravel_green": caravel1_d,
		"launch_spring": ln0,
		"launch_neap": ln1,
		"wear_careen": wear_c,
		"careen_refit": careen_c,
		"marque": mq0,
		"prize": prize0,
		"piracy": pir1,
		"blockade": blk0,
		"grain_pre_bps": pre_grain,
		"grain_post_bps": post_grain,
		"m8_snap": m8_snap,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"trial0": tsim.get_slot_status(0),
		"trial1": tsim.get_slot_status(1),
	}


# ===================================================================== Panel 4: Nautical Parchment UiSkin Admiralty Board

func _build_admiralty_parchment_panel(
	data: Dictionary,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_bold: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221b14"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#564330"))
	var accent: Color = Color("#8f221c")
	var navy: Color = Color("#18456e")
	var brass: Color = Color("#8f6722")
	var pine: Color = Color("#1e5e38")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 13
		custom_sb.content_margin_right = 13
		custom_sb.content_margin_top = 8
		custom_sb.content_margin_bottom = 8
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	# Title Row with Live HeraldryGenerator Naval Ensign Badges!
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. ADMIRALTY SLIPWAY REGISTRY, LETTER OF MARQUE PRIZE COURT & BLOCKADE CHART", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Parchment · 2P Isolated", 10, navy, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = brass
	root_vb.add_child(rule)

	# ---- UPPER HALF: Left = Portolan Naval Blockade Chart; Right = Slipway Registry & Heraldic Ensigns ----
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_hb.size_flags_stretch_ratio = 1.38
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	# Upper-Left: Custom Nautical Portolan Naval Blockade & Spring-Tide Chart Canvas
	var chart_box := _flat_panel(Color("#efe4c8"), brass, 6, 4, 1)
	chart_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_box.size_flags_stretch_ratio = 1.12
	top_hb.add_child(chart_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	chart_box.add_child(cvb)
	cvb.add_child(_lbl("ADMIRALTY BLOCKADE CHART & SPRING-TIDE LAUNCH WINDOW", 9, navy, font_label))
	var bcanvas := _AdmiraltyBlockadeCanvas.new()
	bcanvas.setup(data, font_label, font_body, ink, navy, accent, brass, pine)
	bcanvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bcanvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cvb.add_child(bcanvas)

	# Upper-Right: Live HeraldryGenerator Naval Ensigns + Timber Seasoning & Careening Registry!
	var reg_box := _flat_panel(Color("#f4ebd4"), brass, 6, 4, 1)
	reg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reg_box.size_flags_stretch_ratio = 0.88
	top_hb.add_child(reg_box)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 3)
	reg_box.add_child(rvb)
	rvb.add_child(_lbl("LIVE HERALDRY ENSIGNS & SLIPWAY REGISTRY", 9, accent, font_label))

	# Twin live HeraldryGenerator shields (Royal Crown Admiralty vs Warring Rival Flag!)
	var sh_hb := HBoxContainer.new()
	sh_hb.add_theme_constant_override(&"separation", 8)
	rvb.add_child(sh_hb)

	var sh_crown := HeraldryGenerator.render_shield_image(data["crown_arms"] as Dictionary, 64, 76)
	var sh_rival := HeraldryGenerator.render_shield_image(data["rival_arms"] as Dictionary, 64, 76)
	sh_hb.add_child(_shield_badge(sh_crown, "Crown Admiralty", String(data["crown_name"]), navy, font_label, font_body))
	sh_hb.add_child(_shield_badge(sh_rival, "Warring Target", String(data["rival_name"]), accent, font_label, font_body))

	var carrack: Dictionary = data["carrack"]
	var grn_v: Dictionary = data["caravel_green"]
	var ln0: Dictionary = data["launch_spring"]
	var ln1: Dictionary = data["launch_neap"]
	var wc: Dictionary = data["wear_careen"]
	var cr: Dictionary = data["careen_refit"]

	rvb.add_child(_lbl("Seasoned Oak Carrack: %d HP (+15%%) · %s (0 dmg)" % [
		int(carrack["max_hull_hp"]), String(ln0["tide_regime"]).replace("_", " ").capitalize()
	], 10, pine, font_bold))
	rvb.add_child(_lbl("Green-Timber Caravel: %d HP (-20%% Dry-Rot) · Neap Ground -%d HP" % [
		int(grn_v["max_hull_hp"]), int(ln1["grounding_damage_hp"])
	], 10, accent, font_body))
	rvb.add_child(_lbl("Careening Refit: Fouling %d%%->0%% · Speed %.1f->%.1f kts · 100%% HP" % [
		int(wc["hull_fouling_bp"]) / 100, float(int(wc["effective_speed_dkts"])) / 10.0,
		float(int(cr["effective_speed_dkts"])) / 10.0
	], 10, navy, font_body))
	rvb.add_child(_lbl("Slipway Pipeline: Keel Laid -> Ribbed -> Planked -> Rigged Launch", 9, muted, font_italic))
	rvb.add_child(_lbl("Premature Launch Guard: `hull_not_ready` · SailingNavalSim Live", 9, ink, font_body))

	# ---- LOWER HALF: 2P Co-op Isolated Admiralty Prize Court (Slot 0) vs Black-Flag Piracy Writ (Slot 1) ----
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.84
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Bottom-Left: Slot 0 — Legal Royal Privateer Admiral
	var s0_box := _flat_panel(Color("#e8efe2"), pine, 6, 4, 1)
	s0_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s0_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(s0_box)
	var s0_vb := VBoxContainer.new()
	s0_vb.add_theme_constant_override(&"separation", 2)
	s0_box.add_child(s0_vb)
	var pr0: Dictionary = data["prize"]
	var mq0: Dictionary = data["marque"]
	var sl0: Dictionary = data["slot0"]
	var blk0: Dictionary = data["blockade"]
	var m8s: Dictionary = data["m8_snap"]
	s0_vb.add_child(_lbl("SLOT 0 · ROYAL PRIVATEER ADMIRAL (LEGAL MARQUE)", 9, pine, font_label))
	s0_vb.add_child(_lbl("Letter of Marque $i64: 0x%s (Promoted)" % RealmRng.to_hex64(int(mq0["marque_item_id"])).left(12), 10, ink, font_bold))
	s0_vb.add_child(_lbl("Prize Court 80/20: +%d cp Captain · +%d cp Crown Fifth (0 cp drift!)" % [
		int(pr0["captain_share_cp"]), int(pr0["crown_fifth_cp"])
	], 10, pine, font_body))
	s0_vb.add_child(_lbl("Blockade %s: %d%% Choke · Grain %d->%d bp · M8 Embargo=%s" % [
		String(data["blockade_port_name"]).left(11), int(blk0["blockade_efficiency_bp"]) / 100,
		int(data["grain_pre_bps"]), int(data["grain_post_bps"]), str(m8s["embargoed"]).to_upper()
	], 10, navy, font_body))
	s0_vb.add_child(_lbl("Admiralty Glory: +%d · Legal Prizes: %d · Piracy Bounty: %d cp" % [
		int(sl0["admiralty_glory"]), int(sl0["legal_prizes_won"]), int(sl0["piracy_bounty_cp"])
	], 9, muted, font_italic))

	# Bottom-Right: Slot 1 — Wanted Black-Flag Buccaneer (ZERO bleed into Slot 0!)
	var s1_box := _flat_panel(Color("#f4e2de"), accent, 6, 4, 1)
	s1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s1_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(s1_box)
	var s1_vb := VBoxContainer.new()
	s1_vb.add_theme_constant_override(&"separation", 2)
	s1_box.add_child(s1_vb)
	var pir1: Dictionary = data["piracy"]
	var tr1: Dictionary = data["trial1"]
	s1_vb.add_child(_lbl("SLOT 1 · BLACK-FLAG BUCCANEER (PIRACY CONDEMNED)", 9, accent, font_label))
	s1_vb.add_child(_lbl("Neutral Raid off %s -> HANG-AT-THE-YARDARM WRIT!" % String(data["neutral_port_name"]).left(14), 10, accent, font_bold))
	s1_vb.add_child(_lbl("TrialSim Bounty: %d cp (Wanted=%s) · Royal Port Entry BANNED" % [
		int(tr1["bounty_cp"]), str(tr1["wanted"]).to_upper()
	], 10, ink, font_body))
	s1_vb.add_child(_lbl("Hull Status: Green-Timber Dry-Rot Flaw (%d active leak on launch)" % int(grn_v["active_leaks"]), 10, ink, font_body))
	s1_vb.add_child(_lbl("Hunter-Killer Dispatched: %s · Zero Bleed to Slot 0!" % String(pir1["hunter_frigate_name"]), 9, muted, font_italic))

	return outer


func _shield_badge(img: Image, role: String, title: String, col: Color, font_label: Font, font_body: Font) -> Control:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override(&"separation", 5)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.custom_minimum_size = Vector2(36, 43)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 1)
	vb.add_child(_lbl(role.to_upper(), 8, col, font_label))
	vb.add_child(_lbl(title, 9, Color("#2a221a"), font_body))
	hb.add_child(vb)
	return hb


# ===================================================================== Custom Portolan Blockade Chart Canvas

class _AdmiraltyBlockadeCanvas extends Control:
	var _data: Dictionary
	var _fl: Font
	var _fb: Font
	var _ink: Color
	var _navy: Color
	var _red: Color
	var _brass: Color
	var _pine: Color

	func setup(d: Dictionary, fl: Font, fb: Font, ink: Color, navy: Color, red: Color, brass: Color, pine: Color) -> void:
		_data = d
		_fl = fl
		_fb = fb
		_ink = ink
		_navy = navy
		_red = red
		_brass = brass
		_pine = pine

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40 or h < 40:
			return
		# Sea-parchment tint & rhumb grid
		draw_rect(Rect2(0, 0, w, h), Color("#dfeff4"), true)
		draw_rect(Rect2(1, 1, w - 2, h - 2), _brass, false, 1.4)

		# Subtle portolan rhumb lines radiating from compass rose
		var rose := Vector2(w * 0.84, h * 0.28)
		for ang_i in range(0, 360, 30):
			var r := deg_to_rad(float(ang_i))
			draw_line(rose, rose + Vector2(cos(r), sin(r)) * w, Color(0.45, 0.36, 0.24, 0.16), 1.0, true)

		# Stylized land coasts on West (Royal Dockyard) and East (Enemy Blockaded Port)
		var west_land := PackedVector2Array([
			Vector2(2, 2), Vector2(w * 0.26, 2), Vector2(w * 0.30, h * 0.36),
			Vector2(w * 0.22, h * 0.72), Vector2(w * 0.28, h - 2), Vector2(2, h - 2)
		])
		draw_colored_polygon(west_land, Color("#d8c89c"))
		draw_polyline(west_land, _brass, 1.5, true)

		var east_land := PackedVector2Array([
			Vector2(w - 2, h * 0.42), Vector2(w * 0.72, h * 0.56), Vector2(w * 0.68, h * 0.86),
			Vector2(w * 0.74, h - 2), Vector2(w - 2, h - 2)
		])
		draw_colored_polygon(east_land, Color("#d6c294"))
		draw_polyline(east_land, _brass, 1.5, true)

		# Key Coastal Ports
		var p_home := Vector2(w * 0.24, h * 0.42)
		var p_enemy := Vector2(w * 0.72, h * 0.58)
		var p_neut := Vector2(w * 0.48, h * 0.20)

		# Maritime shipping lanes (dashed blue = open neutral; crossed red = BLOCKADED enemy lane!)
		_draw_dashed(p_home, p_neut, _navy, 1.6, 5.0, 4.0)
		_draw_dashed(p_home, p_enemy, _red, 2.0, 6.0, 3.0)
		_draw_dashed(p_neut, p_enemy, Color(0.65, 0.20, 0.18, 0.65), 1.4, 4.0, 4.0)

		# Red Naval Blockade Cordon Ring around Enemy Port!
		draw_arc(p_enemy, 25.0, 0.0, TAU, 36, _red, 2.4, true)
		draw_arc(p_enemy, 19.0, 0.0, TAU, 32, Color(0.68, 0.14, 0.12, 0.45), 1.2, true)
		# Stationed Royal Carrack silhouette icon (hull + mast + heraldic sail) on blockade ring!
		var ship_p := p_enemy + Vector2(-24.0, -7.0)
		draw_colored_polygon(PackedVector2Array([
			ship_p + Vector2(-7, 2), ship_p + Vector2(7, 2), ship_p + Vector2(5, 6), ship_p + Vector2(-5, 6)
		]), _navy)
		draw_line(ship_p + Vector2(0, 2), ship_p + Vector2(0, -8), _ink, 1.4)
		draw_rect(Rect2(ship_p + Vector2(-5, -6), Vector2(10, 6)), Color("#f8ecd0"), true)
		draw_rect(Rect2(ship_p + Vector2(-5, -6), Vector2(10, 6)), _red, false, 1.0)

		# Port markers & crisp non-overlapping labels
		draw_circle(p_home, 5.5, _pine)
		draw_circle(p_home, 7.5, _ink, false, 1.2)
		draw_string(_fl, Vector2(8, p_home.y - 12), "ROYAL DOCKYARD", HORIZONTAL_ALIGNMENT_LEFT, 120, 8, _pine)
		draw_string(_fb, Vector2(8, p_home.y + 18), String(_data["dockyard_name"]).left(16), HORIZONTAL_ALIGNMENT_LEFT, 120, 9, _ink)

		draw_circle(p_enemy, 5.5, _red)
		draw_string(_fl, Vector2(p_enemy.x - 56, p_enemy.y + 37), "BLOCKADED (%d%%)" % (int((_data["blockade"] as Dictionary)["blockade_efficiency_bp"]) / 100), HORIZONTAL_ALIGNMENT_CENTER, 112, 8, _red)
		draw_string(_fb, Vector2(p_enemy.x - 42, p_enemy.y - 29), String(_data["blockade_port_name"]).left(14), HORIZONTAL_ALIGNMENT_CENTER, 92, 9, _ink)

		draw_circle(p_neut, 4.5, _brass)
		draw_string(_fl, Vector2(p_neut.x - 42, p_neut.y - 9), "NEUTRAL PORT", HORIZONTAL_ALIGNMENT_CENTER, 88, 8, _ink)

		# Ornate 8-Point Compass Wind Rose (upper right)
		draw_circle(rose, 15.0, Color("#f6eed8"))
		draw_circle(rose, 15.0, _brass, false, 1.4)
		for k in 4:
			var a := float(k) * PI * 0.5
			draw_line(rose - Vector2(cos(a), sin(a)) * 13.0, rose + Vector2(cos(a), sin(a)) * 13.0, _navy, 1.4)
		draw_string(_fl, Vector2(rose.x - 5, rose.y - 17), "N", HORIZONTAL_ALIGNMENT_CENTER, 10, 8, _red)

		# Spring-Tide Launch Window Bar (bottom-left)
		var tb := Rect2(8, h - 25, 166, 19)
		draw_rect(tb, Color(0.96, 0.93, 0.84, 0.92), true)
		draw_rect(tb, _navy, false, 1.0)
		var ln0: Dictionary = _data["launch_spring"]
		draw_string(_fb, Vector2(12, h - 12), "Spring Tide: %d mm (Clean Launch)" % int(ln0["daily_high_mm"]), HORIZONTAL_ALIGNMENT_LEFT, 160, 9, _navy)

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


# ===================================================================== Forward+ 3D Shipyard Diorama Renderer

func _render_shipyard_panel(pd: Dictionary) -> Image:
	var plan := ShipyardVoxelBuilder.plan_for({
		"diorama_id": pd["diorama_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"arms": pd["arms"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ShipyardVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ShipyardVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ShipyardVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 0.85

	if lmode == &"harbour_morning":
		# Crisp sunlit coastal morning — radiant blue sky & sunlit cerulean coastal horizon!
		sky_mat.sky_top_color = Color("#2e7ec8")
		sky_mat.sky_horizon_color = Color("#b8e2f4")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1c5884")
		sky_mat.ground_horizon_color = Color("#86c2de")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#fff4dc")
		sun.light_energy = 1.54
		sun.rotation_degrees = Vector3(-40.0, 34.0, 0.0)
		env.ambient_light_energy = 0.60
		env.tonemap_exposure = 1.04
		env.glow_intensity = 0.36
		env.glow_bloom = 0.04
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 2.00)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.68, 0.58).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.48, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.86, 0.94))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.12))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"sail_loft_golden":
		# Warm golden afternoon coastal sky streaming cleanly into cutaway timber-truss Ropewalk & Sail Loft!
		sky_mat.sky_top_color = Color("#3a78b4")
		sky_mat.sky_horizon_color = Color("#dce6e8")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#244c6c")
		sky_mat.ground_horizon_color = Color("#92b4c8")
		sky_mat.ground_curve = 0.18
		sun.light_color = Color("#ffebbf")
		sun.light_energy = 1.44
		sun.rotation_degrees = Vector3(-34.0, 20.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.10)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.24, 0.48, 0.72))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.80, 0.88, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.74, 1.08))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.05)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.40)
	else:
		# Careening Beach Sunset — luminous golden-amber dusk horizon contrasting blazing pitch cauldron & turquoise surf!
		sky_mat.sky_top_color = Color("#265282")
		sky_mat.sky_horizon_color = Color("#eea86a")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#20405a")
		sky_mat.ground_horizon_color = Color("#b88664")
		sky_mat.ground_curve = 0.20
		sun.light_color = Color("#ffd498")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-30.0, -26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.56
		env.glow_bloom = 0.07
		omni_scale = 0.96
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.42, 0.52, 0.74).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.34, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.92, 0.66, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.58, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)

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
			ol.light_color = Color("#ffcf7a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 10.5))
		ol.shadow_enabled = (lkind == &"FIRE" or lkind == &"LAMP")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 34.0))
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
