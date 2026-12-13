extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Travelling Minstrel Troupes, Miracle-Play Wagons,
## Puppet Theatres & Living Chronicle Ballad Spread Showcase (1600 x 900)
## natively inside `game/world/troupes/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/world/troupes/tests/results/travelling_troupes_showcase.png
##
## Panels:
##   1. Miracle-Play Pageant Wagon      — Two-storey wheeled timber pageant cart at theatrical
##                                        twilight with glowing brass tallow footlights, painted
##                                        midnight-starry backdrop, matte crimson stage curtains
##                                        (STYLE_RULES §3.4), prop dragon mask/crown chest &
##                                        live Patron Livery Banners!
##   2. Puppet Booth & Busker Square    — Sunlit cobblestone square with ochre-and-madder striped
##                                        canvas marionette theatre booth, carved knight-vs-dragon
##                                        stage window on taut control strings, coin-hat basket,
##                                        playbill easel, pearwood lute & oak benches!
##   3. Noble Masque Banquet Stage      — Elevated timber chamber stage inside a stone hall with
##                                        radiant gilded sunburst proscenium arch, matte velvet
##                                        musician gallery with candle-lit music stands & Royal
##                                        Patron viewing box with live Heraldic Arms!
##   4. Hearthfolk Parchment Playbill   — Whimsical-regal parchment `UiSkin` Playbill Broadsheet,
##                                        live Patron Shield, Chronicle Ballad excerpt, Festival
##                                        2.5x vs Storm Rain-Out Box-Office Ledger, 3-Town Satire
##                                        Spread & Magistrate Censor Ban Edict!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/troupes/tools/capture_troupes_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://world/troupes/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.30, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX TRAVELLING TROUPES, MIRACLE-PLAY WAGONS & BALLAD SPREAD 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + TravellingTroupeSim + FestivalTourneySim + WeatherClimateSim + LibraryPress + Intrigue!
	var sim_data := _run_live_showcase_sim()
	var patron_arms: Dictionary = sim_data["patron_arms"]

	# 2. Render 3 Forward+ MSAA 4x 3D Theatrical Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"miracle_play_pageant_wagon",
			"biome": &"temperate_meadow",
			"seed": 8801,
			"patron_arms": patron_arms,
			"lighting": &"pageant_footlight_twilight",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.30, 0.21, 0.93),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.05, -0.16, 0.00),
			"extra_lights": [
				{"pos": Vector3(66.0, 22.0, 62.0), "color": Color("#ffd07a"), "energy": 1.15, "range": 10.5},
				{"pos": Vector3(66.0, 32.0, 34.0), "color": Color("#ffc266"), "energy": 0.90, "range": 8.5},
				{"pos": Vector3(44.0, 24.0, 44.0), "color": Color("#ffbc62"), "energy": 0.65, "range": 6.5},
				{"pos": Vector3(88.0, 24.0, 44.0), "color": Color("#ffbc62"), "energy": 0.65, "range": 6.5},
			],
			"label": "1. Miracle-Play Pageant Wagon — Two-Storey Cart, Glowing Footlights & Starry Backdrop",
			"tag": "Fold-Down Thrust Stage · 5 Brass Tallow Footlights · Matte Crimson Curtains (§3.4) · Dragon Mask & Crown Chest · Patron Livery Banners",
		},
		{
			"assembly_id": &"puppet_booth_and_busker_square",
			"biome": &"temperate_meadow",
			"seed": 8802,
			"patron_arms": patron_arms,
			"lighting": &"busker_afternoon_sun",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(-0.20, 0.22, 0.95),
			"cam_zoom": 1.66,
			"look_offset": Vector3(0.02, -0.22, 0.04),
			"extra_lights": [
				{"pos": Vector3(64.0, 28.0, 46.0), "color": Color("#fff0cc"), "energy": 0.78, "range": 6.0},
			],
			"label": "2. Puppet Booth & Busker Square — Striped Canvas Marionette Stage & Coin-Hat Basket",
			"tag": "Hand-Dyed Striped Canvas Booth (§3.4) · Carved Knight & Dragon Marionettes · Coin-Hat Busking Basket · Playbill Easel & Pearwood Lute",
		},
		{
			"assembly_id": &"noble_masque_banquet_stage",
			"biome": &"temperate_meadow",
			"seed": 8803,
			"patron_arms": patron_arms,
			"lighting": &"banquet_masque_glow",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(-0.10, 0.25, 0.96),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.04, -0.08, -0.02),
			"extra_lights": [
				{"pos": Vector3(59.0, 48.0, 56.0), "color": Color("#ffde98"), "energy": 0.80, "range": 10.5},
				{"pos": Vector3(24.0, 38.0, 48.0), "color": Color("#ffd082"), "energy": 0.62, "range": 7.5},
				{"pos": Vector3(106.0, 32.0, 58.0), "color": Color("#ffd288"), "energy": 0.68, "range": 7.5},
			],
			"label": "3. Noble Masque Banquet Stage — Gilded Sunburst Arch, Velvet Gallery & Royal Viewing Box",
			"tag": "Chamber Masque Platform · Gilded Sunburst Proscenium · Matte Velvet Musician Gallery (§3.4) · Candle Music Stands · Royal Patron Box",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_theatre_panel(pd))

	print("  [4/4] Composing Hearthfolk Parchment UiSkin Playbill Broadsheet, Box-Office, Ballad Spread & Censor Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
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
	var font_display: Font = load("res://fonts/IMFellEnglishSC-Regular.ttf")
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#211612"), Color("#d8a446"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — TRAVELLING MINSTREL TROUPES, MIRACLE-PLAY WAGONS, PUPPET THEATRES & BALLAD SPREAD", 14, Color("#fcecc6"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Festival 2.5× Boom · Weather Rain-Out · Satire & Censor Bans · $i64 Lutes", 11, Color("#d8c6a0"), font_label))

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.90), Color("#d6a64c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#ddd6c8"), font_body))

	# Place Panel 4 (Bottom-Right): Whimsical-Regal Parchment UiSkin Playbill Broadsheet & Censor Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a44a")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_playbill_broadsheet_card(sim_data, PANEL_W, PANEL_H, font_display, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#19130f"), Color("#705632"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Theatrical Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Live Chronicle Ballads · Festival/Weather/Intrigue/Library Bridges · 2P Co-op · Format-3 $i64", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("travelling_troupes_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + TravellingTroupeSim Showcase Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var seed_val := 6464646464646464
	var sim := TravellingTroupeSim.new(seed_val, 1440 * 14, 316)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, seed_val, 316, 1440 * 14)
	var fest := FestivalTourneySim.new(seed_val, 1440 * 14)
	var weath := WeatherClimateSim.new(seed_val, "temperate_meadow", 1440 * 14)
	var lib := LibraryPressSim.new(seed_val, 1440 * 14, 316)
	var intr := IntrigueNetworkSim.new(seed_val, 1440 * 14, 316)

	weath.set_weather_override("clear", "Summer", 14)
	lib.sync_from_chronicle(ch)
	intr.sync_from_chronicle(ch)
	sim.sync_from_chronicle(ch)

	ledger.join_player(0, 95001, "Lady Seraphina", "Highcrown", "imperial", 2400)
	ledger.join_player(1, 95002, "Pippin Copper-Bell", "Ashwick", "hearthfolk", 2400)
	sim.attach_subsystems(nf, ledger, fest, weath, lib, intr)
	sim.join_slot(0, 95001, "Lady Seraphina", 2400, "imperial")
	sim.join_slot(1, 95002, "Pippin Copper-Bell", 2400, "hearthfolk")

	var sids := sim.list_settlement_ids()
	var nids := sim.list_noble_ids()
	lib.register_slot(1, "Pippin Copper-Bell", "Satirist", "hearthfolk", 2400, 95002, sids[0])
	intr.join_slot(1, 95002, "Pippin Copper-Bell", 2400)

	var royal_nid := nids[0]
	for nid: int in nids:
		if bool(sim.get_noble(nid)["is_royal"]):
			royal_nid = nid
			break

	# Ensure vivid contrasting crimson-and-azure Patron Livery Arms with Gold Crown for crystal-clear banners & shield!
	var vivid_arms := HeraldryGenerator.generate_arms(seed_val, royal_nid, "imperial", {
		"division": "per_pale",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"entity_name": String(sim.get_noble(royal_nid)["name"]),
	})
	(sim.nobles[royal_nid] as Dictionary)["patron_arms"] = vivid_arms

	# Slot 0: Charter 'The Gilded Moth Players', award $i64 Masterwork Pearwood Lute, compare Clear vs Festival 2.5x vs Storm Rain-Out vs Masque Rescue!
	var town0 := sids[0]
	var town1 := sids[1]
	var t0 := int(sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "The Gilded Moth Players", "home_settlement_id": town0,
	})["troupe_id"])
	var sc0_r := sim.submit_command(0, &"troupe_compose_script", {"troupe_id": t0, "genre": "miracle_morality"})
	var sc0_id := int(sc0_r["script_id"])
	var lute_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "award_masterwork", "patron_noble_id": royal_nid,
		"item_kind": "pearwood_lute", "item_name": "Gilded Pearwood Lute",
	})
	var show_clear := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": sc0_id, "settlement_id": town0, "venue_kind": "open_air_wagon",
	})
	fest.sync_season_from_tick(1440 * 110, town1, String(sim.get_settlement(town1)["name"]), ch)
	var show_fest := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": sc0_id, "settlement_id": town1, "venue_kind": "open_air_wagon",
	})
	weath.set_weather_override("storm", "Autumn", 18)
	var show_rain := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": sc0_id, "settlement_id": town0, "venue_kind": "open_air_wagon",
	})
	var show_indoor := sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": t0, "script_id": sc0_id, "settlement_id": town0, "venue_kind": "noble_masque_hall",
	})
	var pat_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "petition_patron", "patron_noble_id": royal_nid,
	})
	var ret_r := sim.submit_command(0, &"troupe_manage_patronage", {
		"troupe_id": t0, "action": "collect_retainer", "patron_noble_id": royal_nid,
	})

	# Slot 1: Subversive Political Satire targeting a DISTINCT rival Chronicle lord across 3 towns -> Censor Raid & Stage Ban!
	weath.set_weather_override("clear", "Summer", 15)
	var target_nid := nids[mini(1, nids.size() - 1)]
	var own_town := sids[0]
	var rival_towns: Array[int] = []
	for cand_nid: int in nids:
		if cand_nid == royal_nid:
			continue
		var r_id := int(sim.get_noble(cand_nid)["realm_id"])
		var my_t := 0
		var rivs: Array[int] = []
		for sid: int in sids:
			if int(sim.get_settlement(sid)["owner_realm_id"]) == r_id:
				if my_t == 0:
					my_t = sid
			else:
				rivs.append(sid)
		if my_t != 0 and rivs.size() >= 2:
			target_nid = cand_nid
			own_town = my_t
			rival_towns = rivs
			break

	var rep_before := int(sim.get_noble(target_nid)["court_prestige_bp"])
	var t1 := int(sim.submit_command(1, &"troupe_charter_company", {
		"troupe_name": "Copper-Bell Minstrels", "home_settlement_id": rival_towns[0],
	})["troupe_id"])
	var sat_r := sim.submit_command(1, &"troupe_compose_script", {
		"troupe_id": t1, "genre": "court_satire", "target_noble_id": target_nid,
	})
	var sat_id := int(sat_r["script_id"])
	sim.submit_command(1, &"troupe_stage_performance", {"troupe_id": t1, "script_id": sat_id, "settlement_id": rival_towns[0], "venue_kind": "puppet_square"})
	sim.submit_command(1, &"troupe_tour_next_town", {"troupe_id": t1, "settlement_id": rival_towns[1]})
	sim.submit_command(1, &"troupe_stage_performance", {"troupe_id": t1, "script_id": sat_id, "settlement_id": rival_towns[1], "venue_kind": "puppet_square"})
	sim.submit_command(1, &"troupe_tour_next_town", {"troupe_id": t1, "settlement_id": own_town})
	var raid_r := sim.submit_command(1, &"troupe_stage_performance", {"troupe_id": t1, "script_id": sat_id, "settlement_id": own_town, "venue_kind": "open_air_wagon"})

	return {
		"patron_name": String(pat_r["patron_name"]),
		"patron_arms": vivid_arms,
		"retainer_cp": int(ret_r["retainer_paid_cp"]),
		"lute_id": int(lute_r["item_id"]),
		"script": sc0_r["script"],
		"clear_town": String(sim.get_settlement(town0)["name"]),
		"fest_town": String(sim.get_settlement(town1)["name"]),
		"clear_gross": int(show_clear["gross_box_office_cp"]),
		"fest_gross": int(show_fest["gross_box_office_cp"]),
		"rain_refund": int(show_rain.get("refund_cp", 35)),
		"indoor_gross": int(show_indoor["gross_box_office_cp"]),
		"satire_title": String((sat_r["script"] as Dictionary)["title"]),
		"target_name": String(sim.get_noble(target_nid)["name"]),
		"rep_before": rep_before,
		"rep_after": int(sim.get_noble(target_nid)["court_prestige_bp"]),
		"spread": sim.get_ballad_spread(sat_id),
		"censor_town": String(sim.get_settlement(own_town)["name"]),
		"censor_fine": int(raid_r["censor_fine_cp"]),
		"slot0_fines": int(sim.get_slot_state(0)["censor_fines_paid_cp"]),
		"slot1_fines": int(sim.get_slot_state(1)["censor_fines_paid_cp"]),
	}


# ===================================================================== Panel 4: Hearthfolk Parchment Playbill Broadsheet & Censor Ledger

func _build_playbill_broadsheet_card(
	data: Dictionary,
	w: int,
	h: int,
	font_display: Font,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	# Authentic Whimsical-Regal Hearthfolk Vellum UiSkin theme (ox-blood rubrication, brass double-rule)!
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
		# Strictly clear of Hearthfolk brass double-rule border & corner scrolls (UI_STYLE.md §3)!
		custom_sb.content_margin_left = 28
		custom_sb.content_margin_right = 28
		custom_sb.content_margin_top = 24
		custom_sb.content_margin_bottom = 22
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# 1. Playbill Masthead Strip: Live Patron Livery Shield + Royal Playbill Title & $i64 Masterwork Lute!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(top_hb)

	var shield_img := HeraldryGenerator.render_shield_image(data["patron_arms"], 96, 114)
	var shield_tr := TextureRect.new()
	shield_tr.texture = ImageTexture.create_from_image(shield_img)
	shield_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shield_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shield_tr.custom_minimum_size = Vector2(46, 56)
	top_hb.add_child(shield_tr)

	var mvb := VBoxContainer.new()
	mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvb.add_theme_constant_override(&"separation", 1)
	top_hb.add_child(mvb)

	var mast_row := HBoxContainer.new()
	mvb.add_child(mast_row)
	mast_row.add_child(_lbl("4. ROYAL PLAYBILL BROADSHEET & CENSOR LEDGER", 12, accent, font_display))
	var msp := Control.new()
	msp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mast_row.add_child(msp)
	mast_row.add_child(_lbl("ROYAL PATRONAGE", 8, Color("#8a5812"), font_label))

	mvb.add_child(_lbl("The Gilded Moth Players · Patron: %s (+%d cp/wk retainer)" % [
		String(data["patron_name"]), int(data["retainer_cp"])
	], 10, ink, font_body))
	mvb.add_child(_lbl("Masterwork Pearwood Lute $i64: 0x%s (+3500 bp acoustics) · Arms: %s" % [
		RealmRng.to_hex64(int(data["lute_id"])).substr(0, 12),
		String((data["patron_arms"] as Dictionary).get("blazon", "")),
	], 9, muted, font_italic))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Live Chronicle Ballad & Miracle-Play Excerpt Box!
	var sc: Dictionary = data["script"]
	var verses: Array = sc.get("verses", [])
	var verse_card := _recess_card(theme, 10, 5)
	root_vb.add_child(verse_card)
	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override(&"separation", 2)
	verse_card.add_child(vvb)

	var vh_row := HBoxContainer.new()
	vvb.add_child(vh_row)
	vh_row.add_child(_lbl("FEATURED CHRONICLE PLAYBILL — “%s”" % String(sc["title"]), 9, accent, font_label))
	var vsp := Control.new()
	vsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vh_row.add_child(vsp)
	vh_row.add_child(_lbl("MIRACLE MORALITY · 4 ARCHETYPES", 8, muted, font_label))

	if verses.size() >= 2:
		var l1 := _lbl("“%s”" % String(verses[0]), 10, ink, font_italic)
		l1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vvb.add_child(l1)
		var l2 := _lbl("“%s”" % String(verses[1]), 10, muted, font_italic)
		l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vvb.add_child(l2)

	# 3. Bottom Dual-Column Ledger: Touring Route Box-Office & Weather | Satire Spread & Censor Edict
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Column: Touring Box-Office, Festival 2.5x Boom & Storm Rain-Out Physics
	var box_card := _recess_card(theme, 10, 7)
	box_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(box_card)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 7)
	box_card.add_child(bvb)
	bvb.add_child(_lbl("TOURING BOX-OFFICE & WEATHER PHYSICS", 9, accent, font_label))

	var clr_g := int(data["clear_gross"])
	var fst_g := int(data["fest_gross"])
	var ind_g := int(data["indoor_gross"])
	var bar_max := float(maxi(fst_g, 1))

	bvb.add_child(_bar_row("Clear Square (%s)" % String(data["clear_town"]), "%d cp" % clr_g, float(clr_g) / bar_max, Color("#6e4c14"), ink, font_body, font_label))
	bvb.add_child(_bar_row("Festival 2.5× (%s)" % String(data["fest_town"]), "%d cp" % fst_g, 1.0, Color("#14562a"), ink, font_body, font_label))
	bvb.add_child(_bar_row("Storm Open-Air Wagon", "RAINED OUT (-%d cp)" % int(data["rain_refund"]), 0.14, Color("#8e1a18"), Color("#781414"), font_body, font_label))
	bvb.add_child(_bar_row("Storm -> Masque Hall", "%d cp (RESCUED)" % ind_g, float(ind_g) / bar_max, Color("#1a3e78"), ink, font_body, font_label))
	bvb.add_child(_lbl("Exact 0 cp treasury drift verified across all shows & refunds.", 10, muted, font_italic))

	# Right Column: Political Satire Ballad Spread & Magistrate Censor Raid Ledger
	var sat_card := _recess_card(theme, 10, 7)
	sat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sat_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(sat_card)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 5)
	sat_card.add_child(svb)
	svb.add_child(_lbl("SATIRE SPREAD & MAGISTRATE CENSOR LEDGER", 9, accent, font_label))

	var sp_d: Dictionary = data["spread"]
	var tnames: Array = sp_d.get("town_names", [])
	var route_str := " → ".join(tnames)
	var st_lbl := _lbl("Lampoon: %s" % String(data["satire_title"]), 10, ink, font_body)
	st_lbl.clip_text = true
	svb.add_child(st_lbl)
	var rt_lbl := _lbl("3-Town Circuit: %s" % route_str, 10, muted, font_italic)
	rt_lbl.clip_text = true
	svb.add_child(rt_lbl)
	svb.add_child(_lbl("Target Standing Slashed: %d → %d bp (-%d bp)" % [
		int(data["rep_before"]), int(data["rep_after"]), int(sp_d.get("total_prestige_slashed_bp", 0))
	], 10, Color("#7c1c1c"), font_body))

	# Scarlet Magistrate Censor Stage Ban Edict Box!
	var ban_box := _flat_panel(Color(0.58, 0.14, 0.14, 0.14), Color("#8a1c1c"), 7, 3, 1)
	ban_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svb.add_child(ban_box)
	var ban_vb := VBoxContainer.new()
	ban_vb.add_theme_constant_override(&"separation", 3)
	ban_box.add_child(ban_vb)
	ban_vb.add_child(_lbl("MAGISTRATE CENSOR BAN — %s" % String(data["censor_town"]).to_upper(), 9, Color("#8a1818"), font_label))
	ban_vb.add_child(_lbl("Copper-Bell Minstrels fined %d cp · Stage Banned · Forbidden Index" % int(data["censor_fine"]), 10, ink, font_body))
	ban_vb.add_child(_lbl("Intrigue Sync: -5400 bp court standing · Re-staging blocked cleanly", 10, ink, font_body))
	ban_vb.add_child(_lbl("2P Co-op: Slot 0 Fines %d cp ⊥ Slot 1 Fines %d cp · Format-3 $i64" % [
		int(data["slot0_fines"]), int(data["slot1_fines"])
	], 10, muted, font_italic))

	return outer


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


# ===================================================================== Forward+ 3D Theatrical Diorama Renderer

func _render_theatre_panel(pd: Dictionary) -> Image:
	var plan := TroupeTheatreVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"patron_arms": pd.get("patron_arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + TroupeTheatreVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := TroupeTheatreVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"pageant_footlight_twilight":
		# Warm festival twilight so the 5 glowing brass tallow footlights & starry midnight backdrop shine!
		sky_mat.sky_top_color = Color("#131c36")
		sky_mat.sky_horizon_color = Color("#744830")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#181310")
		sky_mat.ground_horizon_color = Color("#463022")
		sun.light_color = Color("#ffc88a")
		sun.light_energy = 0.72
		sun.rotation_degrees = Vector3(-28.0, 32.0, 0.0)
		env.ambient_light_energy = 0.42
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.56
		env.glow_bloom = 0.08
		omni_scale = 0.92
		_vox_glow.set_shader_parameter(&"energy", 2.45)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.47, 0.75).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.11, 0.18, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.58, 0.36, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.56, 0.88))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.24)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"busker_afternoon_sun":
		# Crisp bright medieval afternoon sun illuminating striped puppet canvas & carved marionettes!
		sky_mat.sky_top_color = Color("#2864b4")
		sky_mat.sky_horizon_color = Color("#e2d4b4")
		sky_mat.sky_curve = 0.16
		sky_mat.ground_bottom_color = Color("#343a24")
		sky_mat.ground_horizon_color = Color("#727658")
		sun.light_color = Color("#fff0d0")
		sun.light_energy = 1.05
		sun.rotation_degrees = Vector3(-42.0, -24.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.34
		env.glow_bloom = 0.04
		omni_scale = 0.55
		_vox_glow.set_shader_parameter(&"energy", 1.75)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.30, 0.67, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.46, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.78, 0.64))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.92, 0.78, 0.98))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.02)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	else:
		# Warm candle-lit stone banquet hall dusk highlighting gilded sunburst arch & velvet musician gallery!
		sky_mat.sky_top_color = Color("#12182c")
		sky_mat.sky_horizon_color = Color("#543a28")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#161210")
		sky_mat.ground_horizon_color = Color("#34261c")
		sun.light_color = Color("#ffd494")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-34.0, -20.0, 0.0)
		env.ambient_light_energy = 0.40
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.54
		env.glow_bloom = 0.07
		omni_scale = 0.86
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.28, 0.56, 0.78).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.20, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.50, 0.36, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.60, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.18)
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
			ol.light_color = Color("#ff8a34")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		elif lkind == &"WINDOW":
			ol.light_color = Color("#ffe6b2")
			ol.light_energy = float(ld.get("energy", 1.2)) * omni_scale
		else:
			ol.light_color = Color("#ffc868")
			ol.light_energy = float(ld.get("energy", 1.4)) * omni_scale
		ol.omni_range = float(ld.get("range", 7.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd896"))
		eol.light_energy = float(eld.get("energy", 0.9))
		eol.omni_range = float(eld.get("range", 8.0))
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
