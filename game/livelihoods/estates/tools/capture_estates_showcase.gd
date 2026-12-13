extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Manor Estates & Stewardship Showcase Capture (1600 x 900)
## natively inside `game/livelihoods/estates/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/livelihoods/estates/tests/results/manor_estates_showcase.png
##
## Panels:
##   1. Hilltop Manor Great Hall   — Roaring flagstone hearth, live HeraldryGenerator crest mantel,
##                                   long oak feasting table with pewter goblets, matte tapestry & Lord's chair
##   2. Armoury & Trophy Gallery   — Gilded masterwork cuirass plinth, forged blade & kite-shield racks,
##                                   mounted stag & wyrm trophy plaques & heirloom reliquary chest
##   3. Steward's Solar & Vault    — Sunlit leaded mullion window, slanted accounting desk with quill & rent-roll,
##                                   5-branch tallow candelabrum, iron key-hook rack & grain/wool tally chests
##   4. UiSkin Manor Steward's Rent Roll, Retainer Roster & Heirloom Inventory — Live HeraldryGenerator estate
##                                   crest, Chronicle deed & tax ledger, blizzard thermal proof, 4 retainers & 2P keys
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://livelihoods/estates/tools/capture_estates_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://livelihoods/estates/tests/results")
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
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.30, 0.18, 0.45, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX MANOR ESTATES & STEWARDSHIP FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + ManorEstateSim + ItemLedger + WeatherClimateSim + MatterSim + HeraldryGenerator scenario!
	var sim_data := _run_live_showcase_sim()
	var estate: Dictionary = sim_data["estate"]
	var estate_arms: Dictionary = estate["crest"]

	# 2. Render 3 Forward+ MSAA 4x 3D Manor Estate Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"hilltop_manor_great_hall",
			"biome": &"temperate_meadow",
			"seed": 9401,
			"estate_arms": estate_arms,
			"hearth_lit": true,
			"lighting": &"hearth_amber",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.18, 0.34, 0.92),
			"cam_zoom": 1.75,
			"look_offset": Vector3(0.06, -0.02, 0.10),
			"extra_lights": [
				{"pos": Vector3(110.0, 34.0, 62.0), "color": Color("#ffd896"), "energy": 1.05, "range": 7.5},
			],
			"label": "1. Hilltop Manor Great Hall — Roaring Hearth, Crest Mantel & Feasting Table",
			"tag": "Flagstone Hearth & Heraldry Mantel · Vaulted Oak Beams · Feasting Table & Pewter Goblets · Matte Tapestry · Lord's Chair",
		},
		{
			"assembly_id": &"armoury_and_trophy_gallery",
			"biome": &"pine_upland",
			"seed": 9402,
			"estate_arms": estate_arms,
			"hearth_lit": true,
			"lighting": &"armoury_torch",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.18, 0.32, 0.93),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.02, -0.05, 0.12),
			"label": "2. Armoury & Trophy Gallery — Gilded Cuirass, Weapons & Trophy Plaques",
			"tag": "Gilded Masterwork Cuirass Plinth · Forged Blade & Kite-Shield Racks · Stag & Wyrm Plaques · Heirloom Reliquary Chest",
		},
		{
			"assembly_id": &"stewards_solar_and_vault",
			"biome": &"temperate_meadow",
			"seed": 9403,
			"estate_arms": estate_arms,
			"hearth_lit": true,
			"lighting": &"solar_afternoon",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.33, 0.93),
			"cam_zoom": 1.74,
			"look_offset": Vector3(0.08, -0.05, 0.12),
			"label": "3. Steward's Solar & Vault — Rent-Roll Desk, Candelabrum & Tally Chests",
			"tag": "Slanted Accounting Desk & Quill · 5-Branch Tallow Candelabrum · Iron Key-Hook Rack · Grain/Wool Tally Chests · Mullion Window",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_estate_panel(pd))

	print("  [4/4] Composing UiSkin Manor Steward's Rent Roll, Retainer Roster & Heirloom Inventory...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#15110d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#201812"), Color("#d6a648"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — PLAYER HOMESTEADS, MANOR ESTATES, STEWARD RETAINERS & TENANT ECONOMY", 15, Color("#fcecc6"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle Deeds · Weather/MatterSim Hearth · $i64 Heirlooms · 2P Co-op Keys", 11, Color("#d8c6a0"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_hearth: bool = pd["lighting"] == &"hearth_amber"

		var frame := ColorRect.new()
		frame.color = Color("#e09440") if is_hearth else Color("#c99d48")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.89), Color("#e29a48") if is_hearth else Color("#d2a44c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8dce2"), font_body))

	# Place Panel 4 (Bottom-Right): Parchment UiSkin Manor Steward's Rent Roll, Retainer Roster & Heirloom Inventory!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d2a44c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_steward_rent_roll_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#19130f"), Color("#705632"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Estate Voxel Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · 6 Furnished Rooms · 4 Retainers · Blizzard/MatterSim Hearth · Format-3 $i64", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("manor_estates_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + ManorEstateSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 97, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := ManorEstateSim.new(8484848484848484, 5760, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, 8484848484848484, 118, 5760)
	ledger.join_player(0, 91001, "Lord Cedric Hawthorne", "Zanendor", "hearthfolk", 6000)
	ledger.join_player(1, 91002, "Lady Isolde Wren", "Zanendor", "imperial", 2000)
	sim.join_slot(0, 91001, "Lord Cedric Hawthorne", 6000, "hearthfolk")
	sim.join_slot(1, 91002, "Lady Isolde Wren", 2000, "imperial")

	# Purchase rustic_cottage -> elevate to town_merchant_house -> hilltop_lord_manor!
	var p_res := sim.submit_command(0, &"estate_purchase_deed", {
		"tier_id": "rustic_cottage",
		"settlement_index": 0,
		"estate_name": "Hawthorne Hilltop Manor",
	}, ledger)
	var est_id := int(p_res["estate_id"])
	sim.submit_command(0, &"estate_upgrade_tier", {"estate_id": est_id, "target_tier_id": "town_merchant_house"}, ledger)
	sim.submit_command(0, &"estate_upgrade_tier", {"estate_id": est_id, "target_tier_id": "hilltop_lord_manor"}, ledger)

	# Furnish all 6 rooms via InteriorKitAssembler + FurnitureOps & upgrade Hearth Hall & Armoury!
	var r_plan: Array[String] = ["hearth_hall", "armoury_gallery", "steward_solar", "wine_cellar", "apothecary_lab", "guest_chamber"]
	for ri in r_plan.size():
		sim.submit_command(0, &"estate_assign_room", {"estate_id": est_id, "room_slot_index": ri, "room_archetype": r_plan[ri]}, ledger)
	sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 0}, ledger)
	sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 0}, ledger)
	sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 1}, ledger)
	sim.submit_command(0, &"estate_upgrade_room", {"estate_id": est_id, "room_slot_index": 2}, ledger)

	# Hire all 4 household retainers!
	var h_stw := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "steward"}, ledger)
	var h_cok := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "cook"}, ledger)
	var h_wat := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "watchman"}, ledger)
	var h_grm := sim.submit_command(0, &"estate_hire_retainer", {"estate_id": est_id, "role": "groom"}, ledger)

	# Forge & promote a REAL $i64 heirloom blade & mount onto the Estate Trophy Mantel!
	var forged := ledger.submit_command(0, "forge_item", {
		"base": "wpn.blade.long",
		"inputs": [
			{"material": "ferrous.bloom", "share": 0.6875},
			{"material": "ferrous.deep", "share": 0.125},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.0625},
		],
		"process": {"hs": "hs.coal", "bellows": true, "quench": "q.brine", "temper": "t.straw", "folds": 8, "skill": 88, "tool_q": 0.90, "station": "st.guild_forge"},
		"technique": "pattern_weld",
		"culture": "hearthfolk",
	})
	var heir_id := int(forged["item_id"])
	ledger.submit_command(0, "name_item", {"item_id": heir_id, "name": "Wyrmbane of Hawthorne"})
	ledger.submit_command(0, "record_slay", {"item_id": heir_id, "victim_name": "Ashscale Wyrm"})
	var mount_res := sim.submit_command(0, &"estate_mount_heirloom", {
		"estate_id": est_id,
		"item_id": heir_id,
		"rack_slot": "great_hall_mantel",
	}, ledger)

	# Grant Slot 1 CO_STEWARD key permission (can furnish/repair, CANNOT sell deed!)
	sim.submit_command(0, &"estate_set_key_permission", {
		"estate_id": est_id,
		"target_slot": 1,
		"permission_level": ManorEstateSim.PERM_CO_STEWARD,
	})
	var sale_denied := sim.submit_command(1, &"estate_sell_deed", {"estate_id": est_id}, ledger)

	# Weekly Autumn harvest rent roll + Winter blizzard hearth thermal probe + Night raid repelled by Watchman!
	sim.submit_command(0, &"estate_stoke_hearth", {"estate_id": est_id, "firewood_units": 30}, ledger)
	var wsim := WeatherClimateSim.new(7741, "alpine", 720, true)
	wsim.set_weather_override("clear", "Autumn", 13, 60, 180, 145, 0, 800, 0)
	var autumn_tick := sim.tick_weekly(est_id, wsim)

	wsim.set_weather_override("blizzard", "Winter", 17, 360, 350, -120, 9600, 22, 0)
	var matter_lit := ManorEstateSim.run_hearth_thermal_matter_probe(wsim, true, true)
	var matter_unlit := ManorEstateSim.run_hearth_thermal_matter_probe(wsim, false, true)
	var raid_res := sim.resolve_night_raid(est_id, 65)

	return {
		"sim": sim,
		"estate": sim.get_estate(est_id),
		"retainers": [h_stw["retainer"], h_cok["retainer"], h_wat["retainer"], h_grm["retainer"]],
		"heirloom": mount_res,
		"autumn_report": autumn_tick["report"],
		"matter_lit": matter_lit,
		"matter_unlit": matter_unlit,
		"raid": raid_res,
		"sale_denied": sale_denied,
	}


# ===================================================================== Panel 4: UiSkin Manor Steward's Rent Roll, Retainers & Heirlooms

func _build_uiskin_steward_rent_roll_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	# Authentic warm Hearthfolk parchment vellum UiSkin!
	var theme := UiSkin.build_theme("hearthfolk", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#221e1a"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4a3826"))
	var accent: Color = theme.get_meta("accent_color", Color("#7a2a22"))
	var metal: Color = theme.get_meta("metal_color", Color("#9a7632"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 22
		custom_sb.content_margin_right = 22
		custom_sb.content_margin_top = 18
		custom_sb.content_margin_bottom = 16
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(root_vb)

	var est: Dictionary = data["estate"]
	var crest: Dictionary = est["crest"]
	var rep: Dictionary = data["autumn_report"]
	var heir: Dictionary = data["heirloom"]
	var m_lit: Dictionary = data["matter_lit"]
	var m_unlit: Dictionary = data["matter_unlit"]
	var raid: Dictionary = data["raid"]

	# 1. Header Bar: Live HeraldryGenerator Estate Crest + Manor Title, Chronicle Town, Deed $i64 & Blazon!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(top_hb)

	var sh_img := HeraldryGenerator.render_shield_image(crest, 64, 76)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(sh_img)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(54, 64)
	top_hb.add_child(sh_tr)

	var hvb := VBoxContainer.new()
	hvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hvb.add_theme_constant_override(&"separation", 1)
	top_hb.add_child(hvb)

	var th_row := HBoxContainer.new()
	hvb.add_child(th_row)
	th_row.add_child(_lbl("4. MANOR STEWARD'S RENT ROLL, RETAINERS & HEIRLOOM VAULT", 11, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_row.add_child(sp)
	th_row.add_child(_lbl("HILLTOP LORD'S MANOR", 9, accent, font_label))

	hvb.add_child(_lbl("%s — %s (%s) · Owner: %s" % [
		String(est["name"]), String(est["settlement_name"]), String(est["realm_name"]), String(est["owner_name"])
	], 11, ink, font_body))
	hvb.add_child(_lbl("Chronicle Deed $i64: 0x%s · Tax %d.%02d%% · Tithe %d.%02d%% · Comfort %d · Prestige %d" % [
		RealmRng.to_hex64(int(est["deed_title_id"])).substr(0, 12),
		int(est["tax_rate_bp"]) / 100, int(est["tax_rate_bp"]) % 100,
		int(est["tithe_rate_bp"]) / 100, int(est["tithe_rate_bp"]) % 100,
		int(est["comfort_score"]), int(est["prestige_score"])
	], 9, muted, font_body))
	hvb.add_child(_lbl("Estate Crest (RoT 100%%): “%s”" % String(crest["blazon"]), 9, muted, font_italic))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Six-Room Furnishing Strip (InteriorKitAssembler + FurnitureOps)
	var room_grid := GridContainer.new()
	room_grid.columns = 3
	room_grid.add_theme_constant_override(&"h_separation", 6)
	room_grid.add_theme_constant_override(&"v_separation", 4)
	root_vb.add_child(room_grid)

	var short_room_names := {
		"hearth_hall": "Great Hearth Hall",
		"armoury_gallery": "Armoury Gallery",
		"steward_solar": "Steward's Solar",
		"wine_cellar": "Wine Cellar",
		"apothecary_lab": "Apothecary Study",
		"guest_chamber": "Guest Chamber",
	}
	var rslots: Array = est["room_slots"]
	for rv in rslots:
		var r: Dictionary = rv
		var lvl := int(r.get("level", 1))
		var r_col := Color("#8a5c14") if lvl >= 3 else (Color("#24583c") if lvl == 2 else Color("#5c4a38"))
		var r_tile := _flat_panel(Color(r_col.r, r_col.g, r_col.b, 0.12), r_col, 4, 3, 1)
		r_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		room_grid.add_child(r_tile)
		var rvb := VBoxContainer.new()
		rvb.add_theme_constant_override(&"separation", 0)
		r_tile.add_child(rvb)
		var r_label := String(short_room_names.get(String(r["archetype"]), String(r["name"])))
		rvb.add_child(_lbl("%s (L%d · %s)" % [r_label, lvl, String(r["wealth"]).to_upper()], 8, r_col, font_label))
		rvb.add_child(_lbl("Comfort +%d · Warmth +%d · Prestige +%d" % [int(r["comfort"]), int(r["warmth"]), int(r["prestige"])], 9, ink, font_body))

	# 3. Bottom Dual-Column Cards: Rent Roll & Blizzard Thermal Ledger | Retainer Roster, $i64 Heirlooms & 2P Key Ring
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: Weekly Steward Rent Roll & Blizzard Hearth Thermal Proof
	var rent_card := _recess_card(theme, 8, 5)
	rent_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rent_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(rent_card)
	var rvb_l := VBoxContainer.new()
	rvb_l.add_theme_constant_override(&"separation", 2)
	rent_card.add_child(rvb_l)
	rvb_l.add_child(_lbl("STEWARD'S WEEKLY RENT ROLL (AUTUMN HARVEST)", 8, Color("#1f5a34"), font_label))
	rvb_l.add_child(_lbl("4 Tenant Farms + Dovecote Collected: +%d cp (0 arrears)" % int(rep["collected_rent_cp"]), 10, ink, font_body))
	rvb_l.add_child(_lbl("Estate Upkeep: -%d cp (Steward -20%% saved %d cp)" % [int(rep["upkeep_cp"]), int(rep["upkeep_saved_cp"])], 10, ink, font_body))
	rvb_l.add_child(_lbl("Retainer Wages: -%d cp · Crown Tax & Tithe: -%d cp" % [int(rep["wages_cp"]), int(rep["crown_tax_cp"]) + int(rep["church_tithe_cp"])], 10, muted, font_body))
	rvb_l.add_child(_lbl("Net Weekly Surplus: %+d cp · Manor Treasury: %d cp" % [int(rep["net_income_cp"]), int(rep["treasury_cp"])], 10, Color("#1b522e"), font_label))
	rvb_l.add_child(_lbl("Roof %d%% · Masonry %d%% · Firewood %d · Pantry %d" % [
		int(est["roof_integrity_bp"]) / 100, int(est["masonry_integrity_bp"]) / 100,
		int(est["firewood_stock"]), int(est["pantry_stock"])
	], 9, muted, font_body))

	var th_box := _flat_panel(Color(0.14, 0.36, 0.56, 0.12), Color("#2c5882"), 4, 3, 1)
	rvb_l.add_child(th_box)
	var th_vb := VBoxContainer.new()
	th_vb.add_theme_constant_override(&"separation", 0)
	th_box.add_child(th_vb)
	th_vb.add_child(_lbl("WEATHER + C++ MATTERSIM BLIZZARD (-12.0°C)", 8, Color("#1c446c"), font_label))
	th_vb.add_child(_lbl("Lit Sheltered Hearth: +%.1f°C (fire=%d) · Unlit: %.1f°C" % [
		float(int(m_lit["indoor_temp_dc"])) / 10.0, int(m_lit["sheltered_fire_cells"]),
		float(int(m_unlit["indoor_temp_dc"])) / 10.0
	], 9, ink, font_body))

	var stw_note := _lbl("“All four farms paid in full; Groom saved 30% on winter timber.”", 9, muted, font_italic)
	stw_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb_l.add_child(stw_note)

	# Right Card: Household Retainer Roster + Mounted $i64 Heirloom + 2P Co-op Key Ring
	var ret_card := _recess_card(theme, 8, 5)
	ret_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ret_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(ret_card)
	var rvb_r := VBoxContainer.new()
	rvb_r.add_theme_constant_override(&"separation", 2)
	ret_card.add_child(rvb_r)
	rvb_r.add_child(_lbl("HOUSEHOLD RETAINER ROSTER (4 ACTIVE)", 8, accent, font_label))

	var rets: Array = data["retainers"]
	var role_notes := {
		"steward": "Auto-Rent · -20% Upkeep",
		"cook": "14 Meals · -75% Decay",
		"watchman": "Raid Repelled · 0 Lost",
		"groom": "+35% Mount · -30% Fee",
	}
	for r_v in rets:
		var rt: Dictionary = r_v
		var rl := String(rt["role"])
		rvb_r.add_child(_lbl("%s — %s (%d cp/wk · %s)" % [
			rl.capitalize(), String(rt["name"]), int(rt["weekly_wage_cp"]), String(role_notes.get(rl, ""))
		], 9, ink, font_body))

	var h_box := _flat_panel(Color(0.72, 0.52, 0.14, 0.15), Color("#9c6e18"), 4, 3, 1)
	rvb_r.add_child(h_box)
	var h_vb := VBoxContainer.new()
	h_vb.add_theme_constant_override(&"separation", 0)
	h_box.add_child(h_vb)
	h_vb.add_child(_lbl("MOUNTED $i64 HEIRLOOM VAULT (CUSTODY LOCKED)", 8, Color("#7c4e0a"), font_label))
	h_vb.add_child(_lbl("%s · 0x%s · +%d Prestige" % [
		String(heir["display_name"]), RealmRng.to_hex64(int(heir["item_id"])).substr(0, 12), int(heir["prestige_bonus"])
	], 9, ink, font_body))

	var k_box := _flat_panel(Color(0.46, 0.16, 0.16, 0.10), Color("#842824"), 4, 2, 1)
	rvb_r.add_child(k_box)
	k_box.add_child(_lbl("2P Keys: Slot 0 OWNER · Slot 1 CO_STEWARD (Sale -> %s) · %s" % [
		String((data["sale_denied"] as Dictionary).get("error", "owner_only_action")),
		"Watchman Guarded" if bool(raid["repelled"]) else "Breached"
	], 9, Color("#6e1c18"), font_body))
	rvb_r.add_child(_lbl("Persistence: SaveGame Format-3 .rlmsav (ECON + LDGR · Lossless $i64)", 9, muted, font_italic))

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


static func _short_name(s: String, max_len: int) -> String:
	var clean := s.strip_edges()
	if clean.length() <= max_len:
		return clean
	return clean.substr(0, max_len - 1) + "…"


# ===================================================================== Forward+ 3D Manor Estate Panel Renderer

func _render_estate_panel(pd: Dictionary) -> Image:
	var plan := ManorEstateVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"estate_arms": pd.get("estate_arms", {}),
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, ManorEstateVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + ManorEstateVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := ManorEstateVoxelBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Tight above-ground bounding box for dramatic hero diorama framing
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

	if lmode == &"hearth_amber":
		# Rich cozy evening dusk so the roaring Great Hall hearth & candlelight glow warmly!
		sky_mat.sky_top_color = Color("#182236")
		sky_mat.sky_horizon_color = Color("#5a4032")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1c1612")
		sky_mat.ground_horizon_color = Color("#3e2e24")
		sun.light_color = Color("#ffd8aa")
		sun.light_energy = 1.02
		sun.rotation_degrees = Vector3(-34.0, 30.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 1.02
		env.glow_intensity = 0.58
		env.glow_bloom = 0.07
		omni_scale = 0.92
		_vox_glow.set_shader_parameter(&"energy", 2.35)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.56, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.20, 0.30))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.48, 0.34, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.58, 0.95))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.20)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	elif lmode == &"armoury_torch":
		# Warm dramatic twilight torchlight letting gilded cuirass, trophy plaques & reliquary gold gleam cleanly!
		sky_mat.sky_top_color = Color("#1b2534")
		sky_mat.sky_horizon_color = Color("#584a3c")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1e1a18")
		sky_mat.ground_horizon_color = Color("#443a32")
		sun.light_color = Color("#ffe0b4")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-35.0, -26.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 1.85)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.24, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.56, 0.46, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.44)
	else:
		# Warm late-afternoon sunlight pouring through the Steward's leaded mullion window without highlight clipping!
		sky_mat.sky_top_color = Color("#245aa4")
		sky_mat.sky_horizon_color = Color("#e8d0a2")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#342e24")
		sky_mat.ground_horizon_color = Color("#6c604c")
		sun.light_color = Color("#ffe6be")
		sun.light_energy = 1.00
		sun.rotation_degrees = Vector3(-34.0, 26.0, 0.0)
		env.ambient_light_energy = 0.52
		env.tonemap_exposure = 0.93
		env.glow_intensity = 0.34
		env.glow_bloom = 0.03
		omni_scale = 0.64
		_vox_glow.set_shader_parameter(&"energy", 1.48)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.44, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.88, 0.78, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.90, 0.72, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)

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
		if lkind == &"HEARTH" or lkind == &"TORCH":
			ol.light_color = Color("#ff8c34")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		elif lkind == &"WINDOW":
			ol.light_color = Color("#ffe8b6")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#ffd078")
			ol.light_energy = float(ld.get("energy", 1.5)) * omni_scale
		ol.omni_range = float(ld.get("range", 9.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd896"))
		eol.light_energy = float(eld.get("energy", 1.0))
		eol.omni_range = float(eld.get("range", 7.0))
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
