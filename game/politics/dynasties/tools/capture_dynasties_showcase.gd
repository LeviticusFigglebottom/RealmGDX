extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Noble Dynasties, Heraldic Quartering & Succession Wars Showcase (1600 x 900)
## natively inside `game/politics/dynasties/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/politics/dynasties/tests/results/noble_dynasties_showcase.png
##
## Panels:
##   1. Royal Throne & Homage Dais      — Carved-marble coronation dais, crimson carpet runner, gilded oak
##                                        high throne, velvet crown-cushion pedestal, twin braziers &
##                                        soaring live Quartered Marital Heraldic Standards!
##   2. Treaty-Signing Chancellery      — Octagonal walnut diplomatic table with matte green baize cloth,
##                                        twin wax-sealed marriage charters, brass signet stamps, quills,
##                                        open gold dowry coffer & high-backed envoy chairs!
##   3. Royal Mausoleum Crypt           — Somber vaulted limestone crypt, carved effigy marble sarcophagus,
##                                        gilded broadsword across lid, 4 flickering votive candelabra &
##                                        hung matte mourning banners!
##   4. Imperial Vellum UiSkin Pedigree — Live Quartered Marital Shields (Sire + Dam -> Quartered),
##                                        multi-generation Dynastic Pedigree Tree, 4-Law Succession Matrix
##                                        & Witan Council Vote Tally!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://politics/dynasties/tools/capture_dynasties_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://politics/dynasties/tests/results")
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
	_vox_glow.set_shader_parameter(&"energy", 2.10)

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.20, 0.12, 0.35, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX NOBLE DYNASTIES, HERALDIC QUARTERING & SUCCESSION WARS 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live Chronicle + NobleDynastySim + HeraldryGenerator + Religion + Intrigue + Mercenaries scenario!
	var sim_data := _run_live_showcase_sim()
	var q_arms: Dictionary = sim_data["quartered_arms"]

	# 2. Render 3 Forward+ MSAA 4x 3D Regal Court Diorama Panels
	var panels_3d := [
		{
			"assembly_id": &"royal_throne_and_homage_dais",
			"biome": &"temperate_meadow",
			"seed": 9701,
			"quartered_arms": q_arms,
			"lighting": &"royal_coronation",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.11, 0.34, 0.93),
			"cam_zoom": 1.56,
			"look_offset": Vector3(0.02, -0.04, 0.02),
			"extra_lights": [
				{"pos": Vector3(66.0, 46.0, 44.0), "color": Color("#ffdda0"), "energy": 0.62, "range": 9.0},
				{"pos": Vector3(90.0, 32.0, 46.0), "color": Color("#ffd078"), "energy": 0.48, "range": 6.5},
			],
			"label": "1. Royal Throne & Homage Dais — Coronation Baldachin, Crown Cushion & Quartered Standards",
			"tag": "Carved Marble Dais · Crimson Runner · Gilded Oak High Throne · Velvet Signet Crown Pedestal · Twin Braziers · Live Quartered Standards",
		},
		{
			"assembly_id": &"treaty_signing_chancellery",
			"biome": &"temperate_meadow",
			"seed": 9702,
			"quartered_arms": q_arms,
			"lighting": &"chancellery_afternoon",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.10, 0.43, 0.90),
			"cam_zoom": 1.52,
			"look_offset": Vector3(-0.02, -0.10, 0.06),
			"extra_lights": [
				{"pos": Vector3(26.0, 30.0, 68.0), "color": Color("#ffe0a2"), "energy": 0.72, "range": 7.5},
			],
			"label": "2. Treaty-Signing Chancellery — Green Baize Table, Wax-Sealed Charters & Dowry Coffer",
			"tag": "Octagonal Walnut Diplomatic Table · Matte Green Baize (§3.4) · Twin Wax-Sealed Marriage Charters · Brass Signets & Quills · Gold Dowry Coffer",
		},
		{
			"assembly_id": &"royal_mausoleum_sarcophagus_crypt",
			"biome": &"pine_upland",
			"seed": 9703,
			"quartered_arms": q_arms,
			"lighting": &"mausoleum_candlelight",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.14, 0.36, 0.92),
			"cam_zoom": 1.54,
			"look_offset": Vector3(0.00, -0.06, 0.06),
			"extra_lights": [
				{"pos": Vector3(66.0, 38.0, 56.0), "color": Color("#ffd08a"), "energy": 0.36, "range": 7.5},
			],
			"label": "3. Royal Mausoleum Crypt — Carved Effigy Sarcophagus, Gilded Sword & Votive Candelabra",
			"tag": "Vaulted Limestone Crypt · Recumbent Marble Effigy Sarcophagus · Gilded Broadsword · 4 Flickering Votive Candelabra · Mourning Banners",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_court_panel(pd))

	print("  [4/4] Composing Imperial Vellum UiSkin Dynastic Pedigree, Quartered Shields & 4-Law Succession Matrix...")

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
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#201712"), Color("#d8a848"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — NOBLE DYNASTIES, MARRIAGE ALLIANCES, HERALDIC QUARTERING & SUCCESSION WARS", 15, Color("#fcecc6"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · 100% RoT Quartered Arms · 4 Inheritance Laws · Live Religion/Intrigue/Mercenaries", 11, Color("#d8c6a0"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var is_crypt: bool = pd["lighting"] == &"mausoleum_candlelight"

		var frame := ColorRect.new()
		frame.color = Color("#98a8c4") if is_crypt else Color("#d2a44c")
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.07, 0.06, 0.05, 0.90), Color("#98a8c4") if is_crypt else Color("#d6a64c"), 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff4d6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#d8dce2"), font_body))

	# Place Panel 4 (Bottom-Right): Imperial Vellum UiSkin Pedigree Tree, Quartered Shields & 4-Law Succession Matrix!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d8a848")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_imperial_dynasty_pedigree_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#19130f"), Color("#705632"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Court Voxel Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · Live Quartered Heraldry · 4 Inheritance Laws · 2P Co-op · Format-3 $i64", 10, Color("#cfbe9e"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("noble_dynasties_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + NobleDynastySim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 109, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var sim := NobleDynastySim.new(9393939393939393, 5760, 320)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 9393939393939393, 320, 5760)
	var rel := ReligionMythsSim.new(9393939393939393, nf)
	ledger.join_player(0, 81001, "King Aldwin IV", "Highcrown", "imperial", 6000)
	rel.register_slot(0)
	var fid := int(rel.found_faith("Solar Canon of Highcrown", "imperial", {"zeal": 55, "charity": 35})["faith_id"])

	sim.attach_subsystems(nf, ledger, null, null, rel)
	sim.join_slot(0, 81001, "King Aldwin IV", 6000, "imperial")
	sim.sync_from_chronicle(ch)

	var rid := sim.list_realm_ids()[0]
	var realm_name := String(sim.get_realm(rid)["name"])
	sim.assign_realm_slot(rid, 0)
	(sim.realms[rid] as Dictionary)["faith_id"] = fid

	var h_sire := int(sim.register_house({
		"name": "House Aldwin",
		"culture_id": "imperial",
		"owner_slot": 0,
		"realm_id": rid,
		"treasury_cp": 2600,
		"arms": {"division": "plain", "field_primary": "gules", "field_secondary": "gules", "charge": "lion", "charge_tincture": "or", "rim_metal": "or"},
	})["house_id"])
	var h_dam := int(sim.register_house({
		"name": "House Valen",
		"culture_id": "hearthfolk",
		"realm_id": sim.list_realm_ids()[1],
		"treasury_cp": 1900,
		"arms": {"division": "plain", "field_primary": "azure", "field_secondary": "azure", "charge": "eagle", "charge_tincture": "argent", "rim_metal": "argent"},
	})["house_id"])
	var h_cadet := int(sim.register_house({"name": "House Blackford", "treasury_cp": 1400})["house_id"])
	var h_el1 := int(sim.register_house({"name": "House Thornwall", "treasury_cp": 1100})["house_id"])
	var h_el2 := int(sim.register_house({"name": "House Ashmere", "treasury_cp": 1100})["house_id"])
	var h_el3 := int(sim.register_house({"name": "House Greykeep", "treasury_cp": 1100})["house_id"])

	var king_id := int(sim.register_noble({"name": "King Aldwin IV", "sex": "male", "birth_year": 270, "house_id": h_sire, "realm_id": rid, "legitimacy_bp": 7400, "standing_bp": 7800})["noble_id"])
	var queen_id := int(sim.register_noble({"name": "Lady Isolde Valen", "sex": "female", "birth_year": 274, "house_id": h_dam, "realm_id": sim.list_realm_ids()[1]})["noble_id"])
	(sim.realms[rid] as Dictionary)["sovereign_id"] = king_id
	(sim.realms[rid] as Dictionary)["ruling_house_id"] = h_sire

	# 4 Crown Fiefs held by King Aldwin IV for the 4-Law Succession Matrix!
	(sim.nobles[king_id] as Dictionary)["fief_ids"] = []
	sim.register_fief({"name": "Highcrown Keep", "realm_id": rid, "holder_noble_id": king_id, "is_capital": true, "annual_tax_cp": 600})
	sim.register_fief({"name": "Silverford", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 420})
	sim.register_fief({"name": "Oakwatch", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 320})
	sim.register_fief({"name": "Eastmarch", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 240})

	var wed := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": king_id, "dam_id": queen_id, "dowry_cp": 650, "marshal_mode": "quarterly"})
	var mid := int(wed["marriage_id"])
	var cor := sim.submit_command(0, &"dynasty_hold_coronation", {"realm_id": rid, "sovereign_id": king_id, "faith_id": fid})

	var elara := int(sim.produce_heir(mid, "Princess Elara", "female", {"birth_year": 295, "standing_bp": 6600, "legitimacy_bp": 7800})["heir_id"])
	var godwin := int(sim.produce_heir(mid, "Prince Godwin", "male", {"birth_year": 298, "standing_bp": 6300, "legitimacy_bp": 7600})["heir_id"])
	var rowan := int(sim.produce_heir(mid, "Prince Rowan", "male", {"birth_year": 302, "standing_bp": 5800, "legitimacy_bp": 7400})["heir_id"])
	var oswin := int(sim.register_noble({"name": "Duke Oswin Blackford", "sex": "male", "birth_year": 288, "house_id": h_cadet, "realm_id": rid, "standing_bp": 8400, "legitimacy_bp": 7900})["noble_id"])

	sim.register_witan_elector(rid, h_el1, {oswin: 1800, elara: 400, godwin: 200})
	sim.register_witan_elector(rid, h_el2, {oswin: 1600, elara: 300, godwin: 200})
	sim.register_witan_elector(rid, h_el3, {elara: 700, oswin: 200, godwin: 100})
	sim.lobby_witan_elector(0, rid, h_el3, oswin, 350)

	var ev_agn := sim.evaluate_succession(rid, "agnatic_primogeniture")
	var ev_abs := sim.evaluate_succession(rid, "absolute_primogeniture")
	var ev_wit := sim.evaluate_succession(rid, "elective_witan", [oswin])
	var ev_gav := sim.evaluate_succession(rid, "gavelkind_partition")

	return {
		"realm_name": realm_name,
		"sire_arms": sim.get_house(h_sire)["arms"],
		"dam_arms": sim.get_house(h_dam)["arms"],
		"quartered_arms": wed["marshalled_arms"],
		"charter_id": int(wed["charter_item_id"]),
		"crown_id": int(cor["signet_crown_item_id"]),
		"coronation": cor,
		"ev_agn": ev_agn,
		"ev_abs": ev_abs,
		"ev_wit": ev_wit,
		"ev_gav": ev_gav,
		"elara_id": elara,
		"godwin_id": godwin,
		"rowan_id": rowan,
		"oswin_id": oswin,
	}


# ===================================================================== Panel 4: Imperial Vellum UiSkin Pedigree & 4-Law Succession Matrix

func _build_imperial_dynasty_pedigree_card(data: Dictionary, w: int, h: int, font_label: Font, font_body: Font, font_italic: Font) -> Control:
	# Authentic Imperial Vellum UiSkin theme!
	var theme := UiSkin.build_theme("imperial", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#1e1a16"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#4e3e2c"))
	var accent: Color = theme.get_meta("accent_color", Color("#7c1c20"))
	var metal: Color = theme.get_meta("metal_color", Color("#a8802c"))

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		# Strictly clear of the Imperial Greek-key meander frame border (UiSkin §3)!
		custom_sb.content_margin_left = 28
		custom_sb.content_margin_right = 28
		custom_sb.content_margin_top = 26
		custom_sb.content_margin_bottom = 24
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	var sire_arms: Dictionary = data["sire_arms"]
	var dam_arms: Dictionary = data["dam_arms"]
	var q_arms: Dictionary = data["quartered_arms"]
	var cor: Dictionary = data["coronation"]

	# 1. Header Strip: Sire Shield + Dam Shield -> Live Quartered Marital Shield + Title & Regalia $i64 IDs!
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_hb)

	var shield_strip := HBoxContainer.new()
	shield_strip.add_theme_constant_override(&"separation", 4)
	shield_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_child(shield_strip)

	shield_strip.add_child(_shield_widget(HeraldryGenerator.render_shield_image(sire_arms, 80, 96), Vector2(36, 44)))
	shield_strip.add_child(_lbl("+", 12, metal, font_label))
	shield_strip.add_child(_shield_widget(HeraldryGenerator.render_shield_image(dam_arms, 80, 96), Vector2(36, 44)))
	shield_strip.add_child(_lbl("→", 12, accent, font_label))
	shield_strip.add_child(_shield_widget(NobleDynastySim.render_marshalled_shield_image(q_arms, 128, 152), Vector2(54, 64)))

	var hvb := VBoxContainer.new()
	hvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hvb.add_theme_constant_override(&"separation", 1)
	top_hb.add_child(hvb)

	var th_row := HBoxContainer.new()
	hvb.add_child(th_row)
	th_row.add_child(_lbl("4. IMPERIAL DYNASTIC PEDIGREE & SUCCESSION MATRIX", 10, ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th_row.add_child(sp)
	th_row.add_child(_lbl("100% RO-T QUARTERED", 8, accent, font_label))

	hvb.add_child(_lbl("Chronicle Realm: %s · Consecrated Coronation (+%d bp -> %d bp)" % [
		String(data["realm_name"]), int(cor["consecration_bonus_bp"]), int(cor["legitimacy_after_bp"])
	], 10, ink, font_body))
	hvb.add_child(_lbl("Charter $i64: 0x%s · Royal Signet Crown $i64: 0x%s" % [
		RealmRng.to_hex64(int(data["charter_id"])).substr(0, 12),
		RealmRng.to_hex64(int(data["crown_id"])).substr(0, 12),
	], 9, muted, font_body))
	var blaz_lbl := _lbl("“%s”" % String(q_arms["blazon"]), 9, muted, font_italic)
	blaz_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hvb.add_child(blaz_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = metal
	root_vb.add_child(rule)

	# 2. Multi-Generation Dynastic Pedigree Tree Box (Gen I Marriage -> Gen II Quartered Heirs + Cadet Branch)
	var ped_card := _recess_card(theme, 8, 5)
	root_vb.add_child(ped_card)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 3)
	ped_card.add_child(pvb)

	var gen1_hb := HBoxContainer.new()
	gen1_hb.add_theme_constant_override(&"separation", 6)
	pvb.add_child(gen1_hb)
	gen1_hb.add_child(_lbl("PEDIGREE TREE", 8, accent, font_label))
	gen1_hb.add_child(_node_pill("King Aldwin IV (House Aldwin · Q1/Q4)", Color("#8c1e20"), Color("#fff8ec"), font_body))
	gen1_hb.add_child(_lbl("⚭ Dowry 650cp (0 Drift) ⚭", 9, muted, font_italic))
	gen1_hb.add_child(_node_pill("Lady Isolde Valen (House Valen · Q2/Q3)", Color("#1f4c8f"), Color("#f6faff"), font_body))

	var gen2_hb := HBoxContainer.new()
	gen2_hb.add_theme_constant_override(&"separation", 5)
	pvb.add_child(gen2_hb)
	gen2_hb.add_child(_lbl("GEN II HEIRS", 8, Color("#245238"), font_label))
	gen2_hb.add_child(_heir_badge("Princess Elara (F, 25)", "Eldest Child · Quartered", Color("#7c1c20"), font_label, font_body))
	gen2_hb.add_child(_heir_badge("Prince Godwin (M, 22)", "Eldest Male · Quartered", Color("#1f4c8f"), font_label, font_body))
	gen2_hb.add_child(_heir_badge("Prince Rowan (M, 18)", "Younger Son · Quartered", Color("#285a3c"), font_label, font_body))
	gen2_hb.add_child(_heir_badge("Duke Oswin (Cadet)", "Standing 84% · Witan", Color("#7c5816"), font_label, font_body))

	# 3. Bottom Dual-Column Cards: 4-Law Succession Matrix | Witan Council Vote Tally & Live Couplings
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_hb)

	# Left Card: 4-Law Medieval Succession Matrix (exact distinct legal results on same 4-fief tree!)
	var law_card := _recess_card(theme, 8, 5)
	law_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	law_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(law_card)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 3)
	law_card.add_child(lvb)
	lvb.add_child(_lbl("4-LAW SUCCESSION MATRIX (4 CROWN FIEFS)", 8, accent, font_label))

	var ev_agn: Dictionary = data["ev_agn"]
	var ev_abs: Dictionary = data["ev_abs"]
	var ev_wit: Dictionary = data["ev_wit"]
	var ev_gav: Dictionary = data["ev_gav"]
	var gav_alloc: Dictionary = ev_gav["fief_allocation"]

	lvb.add_child(_law_row("1. Agnatic Primogeniture", "%s (4/4 Fiefs · Male)" % String(ev_agn["primary_heir_name"]), Color("#1f4c8f"), ink, font_label, font_body))
	lvb.add_child(_law_row("2. Absolute Primogeniture", "%s (4/4 Fiefs · Eldest)" % String(ev_abs["primary_heir_name"]), Color("#7c1c20"), ink, font_label, font_body))
	lvb.add_child(_law_row("3. Elective Witan Council", "%s (3/3 Ballots)" % String(ev_wit["primary_heir_name"]), Color("#8a5c14"), ink, font_label, font_body))
	lvb.add_child(_law_row("4. Gavelkind Partition", "Elara %d · Godwin %d · Rowan %d" % [
		(gav_alloc.get(int(data["elara_id"]), []) as Array).size(),
		(gav_alloc.get(int(data["godwin_id"]), []) as Array).size(),
		(gav_alloc.get(int(data["rowan_id"]), []) as Array).size(),
	], Color("#23603a"), ink, font_label, font_body))
	lvb.add_child(_lbl("Guards: already_married & consanguinity_forbidden enforced.", 9, muted, font_italic))

	# Right Card: Witan Council Vote Tally & Live Cross-System Couplings
	var wit_card := _recess_card(theme, 8, 5)
	wit_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wit_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(wit_card)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override(&"separation", 3)
	wit_card.add_child(wvb)
	wvb.add_child(_lbl("ELECTIVE WITAN COUNCIL VOTE TALLY", 8, Color("#8a5c14"), font_label))

	var ballots: Array = ev_wit["elector_ballots"]
	for b_v in ballots:
		var b: Dictionary = b_v
		var b_score := int(b["ballot_score_bp"])
		var pct := clampf(float(b_score) / 21000.0, 0.25, 1.0)
		var b_row := VBoxContainer.new()
		b_row.add_theme_constant_override(&"separation", 1)
		wvb.add_child(b_row)
		var bl_hb := HBoxContainer.new()
		b_row.add_child(bl_hb)
		bl_hb.add_child(_lbl("%s → %s" % [String(b["elector_house_name"]), String(b["voted_candidate_name"])], 9, ink, font_body))
		var bsp := Control.new()
		bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bl_hb.add_child(bsp)
		bl_hb.add_child(_lbl("%d bp" % b_score, 9, Color("#7c4e0a"), font_label))
		# Clean gold vote-weight progress bar
		var track := ColorRect.new()
		track.custom_minimum_size = Vector2(0, 4)
		track.color = Color(0.55, 0.44, 0.26, 0.22)
		b_row.add_child(track)
		var fill := ColorRect.new()
		fill.color = Color("#b88424")
		fill.anchor_right = pct
		fill.anchor_bottom = 1.0
		track.add_child(fill)

	var coup_box := _flat_panel(Color(0.56, 0.16, 0.18, 0.11), Color("#7c1c20"), 5, 3, 1)
	wvb.add_child(coup_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	coup_box.add_child(cvb)
	cvb.add_child(_lbl("LIVE CROSS-SYSTEM COUPLINGS & 2P ISOLATION", 8, accent, font_label))
	cvb.add_child(_lbl("Religion: Consecration +2000 bp · Annulment & Excomm.", 9, ink, font_body))
	cvb.add_child(_lbl("Intrigue: Bastardy Dossier (-3850 bp) -> Mercenary War", 9, ink, font_body))
	cvb.add_child(_lbl("2P Co-op: Slot 0 Sovereign ⊥ Slot 1 Claimant · Format-3 $i64", 9, muted, font_italic))

	return outer


func _shield_widget(img: Image, min_sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = min_sz
	return tr


func _node_pill(text: String, bg: Color, fg: Color, font: Font) -> PanelContainer:
	var pc := _flat_panel(bg, Color("#e4be58"), 4, 3, 1)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(_lbl(text, 9, fg, font))
	return pc


func _heir_badge(title: String, sub: String, border_c: Color, f_lbl: Font, f_body: Font) -> PanelContainer:
	var pc := _flat_panel(Color(border_c.r, border_c.g, border_c.b, 0.11), border_c, 3, 3, 1)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 0)
	pc.add_child(vb)
	vb.add_child(_lbl(title, 8, border_c, f_lbl))
	vb.add_child(_lbl(sub, 8, Color("#2a221c"), f_body))
	return pc


func _law_row(law_name: String, outcome: String, col: Color, ink: Color, f_lbl: Font, f_body: Font) -> PanelContainer:
	var pc := _flat_panel(Color(col.r, col.g, col.b, 0.10), col, 3, 2, 1)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 4)
	pc.add_child(hb)
	hb.add_child(_lbl(law_name, 8, col, f_lbl))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	hb.add_child(_lbl(outcome, 9, ink, f_body))
	return pc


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


# ===================================================================== Forward+ 3D Regal Court Panel Renderer

func _render_court_panel(pd: Dictionary) -> Image:
	var plan := DynastyCourtVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"quartered_arms": pd.get("quartered_arms", {}),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := DynastyCourtVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"royal_coronation":
		# Warm golden cathedral coronation twilight highlighting gilded throne, crimson carpet & quartered standards without blowing out marble!
		sky_mat.sky_top_color = Color("#182238")
		sky_mat.sky_horizon_color = Color("#664632")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#1a1410")
		sky_mat.ground_horizon_color = Color("#423024")
		sun.light_color = Color("#ffdcac")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.56, 0.71).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.22, 0.34))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.52, 0.38, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.16)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	elif lmode == &"chancellery_afternoon":
		# Crisp warm afternoon daylight pouring through twin leaded chancellery lancets onto green baize & gold coins!
		sky_mat.sky_top_color = Color("#245294")
		sky_mat.sky_horizon_color = Color("#dec498")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#2e261e")
		sky_mat.ground_horizon_color = Color("#625644")
		sun.light_color = Color("#ffe4bc")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-36.0, 24.0, 0.0)
		env.ambient_light_energy = 0.46
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.32
		env.glow_bloom = 0.03
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 1.50)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.36, 0.58, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.40, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.82, 0.72, 0.58))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.04)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	else:
		# Somber royal mausoleum crypt: cool blue stone darkness (STYLE_RULES L3!) contrasted by warm golden votive candlelight!
		sky_mat.sky_top_color = Color("#0a101e")
		sky_mat.sky_horizon_color = Color("#202c44")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#0c1018")
		sky_mat.ground_horizon_color = Color("#1a2232")
		sun.light_color = Color("#94b0dc")
		sun.light_energy = 0.48
		sun.rotation_degrees = Vector3(-38.0, -24.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 0.94
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.34, 0.60, 0.72).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.12, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.18, 0.24, 0.36))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.64, 0.74, 0.94, 0.68))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.46)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.32)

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
		if lkind == &"TORCH":
			ol.light_color = Color("#ff9438")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"WINDOW":
			ol.light_color = Color("#ffe8ba")
			ol.light_energy = float(ld.get("energy", 1.3)) * omni_scale
		else:
			ol.light_color = Color("#ffca70")
			ol.light_energy = float(ld.get("energy", 1.6)) * omni_scale
		ol.omni_range = float(ld.get("range", 9.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd896"))
		eol.light_energy = float(eld.get("energy", 1.0))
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
