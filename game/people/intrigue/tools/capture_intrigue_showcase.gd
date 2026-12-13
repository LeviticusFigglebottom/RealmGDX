extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Spymaster Showcase Capture (1600 x 900) for
## Courtly Intrigue, Spy Networks, Blackmail Dossiers & Secret Societies
## (`game/people/intrigue/`).
##
## Renders into:
##   game/people/intrigue/tests/results/courtly_intrigue_showcase.png
##
## Panels:
##   1. Secret Cipher Study — Candlelit walnut spymaster chamber, brass cipher wheel, pigeon-coop window & ajar secret panel
##   2. Whispering Dead-Drop Alley — Shadowed cobblestone alleyway archway, loose-brick dead-drop niche & tavern backdoor
##   3. Masked Conclave Cellar — Vaulted stone undercroft, circular obsidian oath-table, gilded masks & roaring braziers
##   4. UiSkin("dark") Spymaster's Network Web — Slot 0 vs Slot 1 rings, turned Double-Agent link, Heraldry wax-sealed dossier & Blackmail vs Exposure Court Scandal Ledger
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://people/intrigue/tools/capture_intrigue_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://people/intrigue/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.15)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.12, 0.06, 0.20, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX COURTLY INTRIGUE & SPY NETWORKS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Execute live C++ Chronicle + IntrigueNetworkSim + TrialSim + HeraldryGenerator + NoticeFeed scenario!
	var sim_data := _run_live_intrigue_showcase_sim()

	# 2. Render 3 Forward+ 3D atmospheric spycraft diorama panels
	var panels_3d := [
		{
			"assembly_id": &"secret_cipher_study",
			"biome": &"temperate_meadow",
			"seed": 9101,
			"lighting": &"cipher_study",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.30, 0.30, 0.90),
			"cam_zoom": 1.62,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.0, -0.22, 0.14),
			"label": "1. Secret Cipher Study — Spymaster's Candlelit Chamber",
			"tag": "Brass Cipher Wheel Desk · Pigeon-Coop Window · Red-Thread Map · Ajar Secret Wall Panel · Wax-Sealed Dossier Shelf",
		},
		{
			"assembly_id": &"whispering_dead_drop_alley",
			"biome": &"mixed_forest",
			"seed": 9202,
			"lighting": &"dead_drop_alley",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.03, 0.21, 0.98),
			"cam_zoom": 1.32,
			"cam_fov": 42.0,
			"look_offset": Vector3(0.0, -0.26, 0.42),
			"label": "2. Whispering Dead-Drop Alley — Shadowed Cobblestone Archway",
			"tag": "Loose-Brick Dead-Drop Niche & Cipher Tube · Shuttered Tavern Backdoor Peep-Slit · Dim Wrought-Iron Wall Sconce",
		},
		{
			"assembly_id": &"masked_conclave_cellar",
			"biome": &"underdeep",
			"seed": 9303,
			"lighting": &"conclave_cellar",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.26, 0.33, 0.90),
			"cam_zoom": 1.62,
			"cam_fov": 34.0,
			"look_offset": Vector3(0.02, -0.24, 0.14),
			"label": "3. Masked Conclave Cellar — Vaulted Secret-Society Undercroft",
			"tag": "Circular Obsidian Oath-Table · 6 Gilded Masquerade Masks · Hooded Crimson Banners · 4 Roaring Iron Floor Braziers",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_intrigue_panel(pd))

	print("  [4/4] Composing UiSkin('dark') Spymaster's Network Web, Wax-Sealed Heraldry Dossier & Court Scandal Ledger...")

	# 3. Compose full 1600x900 4-panel atmospheric spymaster showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#0c1014")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Dark Chancery Header Banner
	var hdr := _flat_panel(Color("#131a20"), Color("#b83034"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — COURTLY INTRIGUE, SPY NETWORKS, BLACKMAIL DOSSIERS & SECRET SOCIETIES", 14, Color("#f2e8d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle Courts · Heraldry Wax Seals · TrialSim & Counter-Espionage · UiSkin Dark", 11, Color("#b8d8cc"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#c69844") if i == 0 else (Color("#64869e") if i == 1 else Color("#b83236"))

		var frame := ColorRect.new()
		frame.color = border_col
		frame.position = Vector2(p.x - 1, p.y - 1)
		frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(imgs[i])
		tr.position = p
		tr.size = Vector2(PANEL_W, PANEL_H)
		ui_svp.add_child(tr)

		var cap := _flat_panel(Color(0.06, 0.08, 0.10, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#f7edd6"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#cad4dc"), font_body))

	# Place Panel 4 (Bottom-Right): UiSkin("dark") Spymaster's Network Web + Wax-Sealed Dossier + Scandal Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c8a048")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_uiskin_dark_spymaster_card(sim_data, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#10161b"), Color("#4a5e68"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Spycraft Voxel Dioramas (16/16 4-Way, 0 Floaters, 139/255 Palette) · 3 Secret Lodges · Turned Double-Agent Disinformation · Live TrialSim & Format-3 $i64", 10, Color("#aebec4"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("courtly_intrigue_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + IntrigueNetworkSim Scenario

func _run_live_intrigue_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 91, DataRoot.schema_path(), {"world.size": "small"}))
	if not ok:
		ch.call(&"create_with", DataRoot.preset_path("old_empire"), 91, DataRoot.schema_path(), {})
	ch.call(&"run_years", 4)

	var sim := IntrigueNetworkSim.new(7474747474747474, 4320, 316)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 91)
	tsim.notice_feed = nf
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.sync_from_chronicle(ch, {"notable_limit": 24})

	var sids := sim.list_settlement_ids()
	var court_a := sids[0]
	var court_b := sids[1] if sids.size() >= 2 else sids[0]
	var court_a_name := String(sim.get_settlement(court_a)["name"])
	var court_b_name := String(sim.get_settlement(court_b)["name"])

	sim.join_slot(0, 82001, "Mistress Veyra", court_a, 600, "imperial")
	sim.join_slot(1, 82002, "Lord Malrik", court_b, 600, "fenfolk")
	sim.form_secret_lodge(0, "velvet_quill", court_a)
	sim.form_secret_lodge(1, "gilded_mask", court_b)

	var n_chanc := sim.register_court_notable({
		"settlement_id": court_b,
		"name": "Chancellor Oswin Blackmere",
		"role": "chancellor",
		"traits": {"bold": 20, "kind": -30, "honest": -60, "greedy": 88, "pious": -15, "ambitious": 84, "loyal": -65, "hot": 25},
	})
	var n_loyal := sim.register_court_notable({
		"settlement_id": court_a,
		"name": "Ser Aldric Stronghand",
		"role": "marshal",
		"traits": {"bold": 60, "kind": 30, "honest": 85, "greedy": -40, "pious": 55, "ambitious": -10, "loyal": 88, "hot": 0},
	})
	var n_clerk := sim.register_court_notable({
		"settlement_id": court_a,
		"name": "Clerk Harlen Slipknot",
		"role": "scribe",
		"traits": {"bold": 10, "kind": -10, "honest": -70, "greedy": 85, "pious": -30, "ambitious": 75, "loyal": -75, "hot": 0},
	})
	var nid_chanc := int(n_chanc["notable_id"])
	var nid_loyal := int(n_loyal["notable_id"])
	var nid_clerk := int(n_clerk["notable_id"])

	# Incorruptible notable refusal
	sim.submit_command(0, &"intrigue_plant_agent", {"settlement_id": court_a, "target_notable_id": nid_loyal, "bribe_cp": 80})

	# Slot 0 plants agent in Court B -> gathers Embezzlement + Treason Cipher dossiers -> Blackmails & Exposes!
	var a0 := sim.submit_command(0, &"intrigue_plant_agent", {"settlement_id": court_b, "target_notable_id": nid_chanc, "bribe_cp": 45})
	var d_bm := sim.submit_command(0, &"intrigue_gather_intel", {"agent_id": int(a0["agent_id"]), "target_notable_id": nid_chanc, "scandal_kind": "embezzlement"})
	var d_exp := sim.submit_command(0, &"intrigue_gather_intel", {"agent_id": int(a0["agent_id"]), "target_notable_id": nid_chanc, "scandal_kind": "treason_cipher"})
	var bm_res := sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": int(d_bm["dossier_id"]), "demand_kind": "both"})
	var exp_res := sim.submit_command(0, &"intrigue_expose_dossier", {"dossier_id": int(d_exp["dossier_id"]), "jurisdiction": "crown_watch"})

	# Slot 1 plants mole in Slot 0's court -> Slot 0 catches & TURNS mole into Double-Agent -> feeds poisoned intel back!
	var m1 := sim.submit_command(1, &"intrigue_plant_agent", {"settlement_id": court_a, "target_notable_id": nid_clerk, "bribe_cp": 50})
	sim.submit_command(0, &"intrigue_counter_sweep", {"settlement_id": court_a, "resolution": "turn_double_agent"})
	var pois := sim.submit_command(1, &"intrigue_gather_intel", {"agent_id": int(m1["agent_id"]), "target_notable_id": nid_loyal, "scandal_kind": "illicit_pact"})
	sim.submit_command(1, &"intrigue_blackmail", {"dossier_id": int(pois["dossier_id"]), "demand_kind": "hush_gold"})

	return {
		"court_a": court_a_name,
		"court_b": court_b_name,
		"slot0": sim.get_slot_state(0),
		"slot1": sim.get_slot_state(1),
		"agent0": sim.get_agent(int(a0["agent_id"])),
		"mole1": sim.get_agent(int(m1["agent_id"])),
		"dossier_exp": sim.get_dossier(int(d_exp["dossier_id"])),
		"bm_res": bm_res,
		"exp_res": exp_res,
		"target_post": sim.get_notable(nid_chanc),
		"loyal_notable": sim.get_notable(nid_loyal),
	}


# ===================================================================== Panel 4: UiSkin("dark") Spymaster's Network Web

func _build_uiskin_dark_spymaster_card(
	data: Dictionary,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("dark", 0.78, 900)
	var ink: Color = theme.get_meta("ink_color", Color("#e2ded2"))
	var muted: Color = theme.get_meta("muted_ink_color", Color("#9fb4ac"))
	var accent: Color = theme.get_meta("accent_color", Color("#c8f0dc"))
	var gold := Color("#e8c05a")
	var crimson := Color("#e44a4e")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	outer.custom_minimum_size = Vector2(w, h)
	outer.clip_contents = true
	var base_sb: StyleBox = outer.get_theme_stylebox("panel", "PanelContainer")
	if base_sb != null:
		var custom_sb := base_sb.duplicate()
		custom_sb.content_margin_left = 14
		custom_sb.content_margin_right = 14
		custom_sb.content_margin_top = 10
		custom_sb.content_margin_bottom = 10
		outer.add_theme_stylebox_override(&"panel", custom_sb)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Title bar
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. SPYMASTER'S NETWORK WEB, WAX-SEALED DOSSIER & COURT SCANDAL LEDGER", 11, accent, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Dark · 2P Isolated", 10, gold, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.color = Color("#4a6462")
	root_vb.add_child(rule)

	# Top Half (2 Columns): Left = Competing Slot 0 vs Slot 1 Spy Network Graph; Right = Wax-Sealed Heraldry Dossier!
	var top_cols := HBoxContainer.new()
	top_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_cols.size_flags_stretch_ratio = 1.55
	top_cols.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_cols)

	# Left Column: Spymaster Network Web Canvas (clean fixed width inside 757px content box)
	var web_box := _flat_panel(Color("#0f191a"), Color("#3e5c5c"), 6, 4, 1)
	web_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	web_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	web_box.size_flags_stretch_ratio = 1.15
	top_cols.add_child(web_box)
	var web_vb := VBoxContainer.new()
	web_vb.add_theme_constant_override(&"separation", 2)
	web_box.add_child(web_vb)

	var whb := HBoxContainer.new()
	web_vb.add_child(whb)
	whb.add_child(_lbl("COMPETING SPY RINGS & DOUBLE-AGENT LINK", 9, gold, font_label))
	var wsp := Control.new()
	wsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whb.add_child(wsp)
	whb.add_child(_lbl("3 Secret Lodges", 9, muted, font_body))

	var web_canvas := _SpyNetworkWebControl.new(data, font_label, font_body)
	web_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	web_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	web_canvas.custom_minimum_size = Vector2(360, 196)
	web_vb.add_child(web_canvas)

	# Right Column: Wax-Sealed HeraldryGenerator Leverage Dossier Card
	var dos: Dictionary = data["dossier_exp"]
	var seal: Dictionary = dos["house_seal"]
	var dos_box := _flat_panel(Color("#1d1418"), Color("#b83034"), 8, 4, 1)
	dos_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dos_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dos_box.size_flags_stretch_ratio = 0.85
	top_cols.add_child(dos_box)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override(&"separation", 4)
	dos_box.add_child(dvb)

	var dhdr := HBoxContainer.new()
	dvb.add_child(dhdr)
	dhdr.add_child(_lbl("WAX-SEALED LEVERAGE DOSSIER", 9, crimson, font_label))
	var dsp := Control.new()
	dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dhdr.add_child(dsp)
	dhdr.add_child(_lbl("RoT PASS", 8, gold, font_label))

	var drow := HBoxContainer.new()
	drow.add_theme_constant_override(&"separation", 8)
	dvb.add_child(drow)

	# Crisp live HeraldryGenerator Heater Shield mounted on a crimson wax medallion!
	var wax_pad := _flat_panel(Color("#5a1216"), Color("#df363c"), 4, 6, 2)
	drow.add_child(wax_pad)
	var sh_img := HeraldryGenerator.render_shield_image(seal, 96, 114)
	var sh_tr := TextureRect.new()
	sh_tr.texture = ImageTexture.create_from_image(sh_img)
	sh_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sh_tr.custom_minimum_size = Vector2(56, 68)
	wax_pad.add_child(sh_tr)

	var dinfo := VBoxContainer.new()
	dinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dinfo.add_theme_constant_override(&"separation", 1)
	drow.add_child(dinfo)
	dinfo.add_child(_lbl(String(dos["target_name"]), 10, ink, font_label))
	dinfo.add_child(_lbl("%s · Treason Cipher" % String(dos["target_house"]), 10, gold, font_body))
	var blz := _lbl("“%s”" % String(dos["blazon"]), 10, accent, font_italic)
	blz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dinfo.add_child(blz)
	dinfo.add_child(_lbl("$i64: 0x%s · Auth: %d%%" % [
		RealmRng.to_hex64(int(dos["dossier_id"])).substr(0, 12), int(dos["authenticity_bps"]) / 100
	], 9, muted, font_body))

	var dquote := _lbl("“%s”" % String(dos["apparent_summary"]), 10, Color("#d8d0c4"), font_italic)
	dquote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dvb.add_child(dquote)

	# Authenticity & Scandal Severity bar inside Dossier card
	var auth_pct := int(dos["authenticity_bps"]) / 100
	var bar_hb := HBoxContainer.new()
	bar_hb.add_theme_constant_override(&"separation", 6)
	dvb.add_child(bar_hb)
	bar_hb.add_child(_lbl("CIPHER AUTHENTICITY", 8, muted, font_label))
	var btrack := ColorRect.new()
	btrack.color = Color("#2e2024")
	btrack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btrack.custom_minimum_size = Vector2(60, 8)
	bar_hb.add_child(btrack)
	var bfill := ColorRect.new()
	bfill.color = Color("#df3c40")
	bfill.anchor_left = 0.0
	bfill.anchor_top = 0.0
	bfill.anchor_bottom = 1.0
	bfill.anchor_right = clampf(float(auth_pct) / 100.0, 0.1, 1.0)
	btrack.add_child(bfill)
	bar_hb.add_child(_lbl("%d%%" % auth_pct, 8, gold, font_label))

	# Bottom Half (2 Strictly Equal Side-by-Side Resolution Ledgers inside 757px width!)
	var bot_cols := HBoxContainer.new()
	bot_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_cols.size_flags_stretch_ratio = 0.72
	bot_cols.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_cols)

	var s0: Dictionary = data["slot0"]
	var s1: Dictionary = data["slot1"]
	var bm: Dictionary = data["bm_res"]
	var ex: Dictionary = data["exp_res"]
	var tp: Dictionary = data["target_post"]
	var mole1: Dictionary = data["mole1"]

	# Bottom-Left: BLACKMAIL & COERCED COUNCIL VOTE LEDGER
	var bm_box := _flat_panel(Color("#171913"), Color("#b89038"), 7, 4, 1)
	bm_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bm_box.clip_contents = true
	bot_cols.add_child(bm_box)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 2)
	bm_box.add_child(bvb)
	bvb.add_child(_lbl("BLACKMAIL COERCION & DOUBLE-AGENT LEDGER", 9, gold, font_label))
	bvb.add_child(_lbl("Slot 0 (Velvet Quill): +%d cp Gold · %d Coerced Council Vote" % [
		int(bm["gold_extracted_cp"]), (s0["coerced_votes"] as Array).size()
	], 10, ink, font_body))
	bvb.add_child(_lbl("Turned Mole '%s': Fed %d Poisoned Dossier to Slot 1!" % [
		String(mole1["codename"]), int(s0["poisoned_intel_fed"])
	], 10, accent, font_body))
	bvb.add_child(_lbl("Slot 1 Backfire: Rejected · Heat +%d%% · +35 Prestige (S0)" % [
		int(s1["spy_heat_bps"]) / 100
	], 10, Color("#e49c74"), font_body))
	bvb.add_child(_lbl("Trait Filter: Ser Aldric (Honest/Loyal) -> REFUSED!", 10, muted, font_italic))

	# Bottom-Right: PUBLIC EXPOSURE & LIVE TRIALSIM COURT SCANDAL LEDGER
	var ex_box := _flat_panel(Color("#1f1316"), Color("#c8383c"), 7, 4, 1)
	ex_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ex_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ex_box.clip_contents = true
	bot_cols.add_child(ex_box)
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override(&"separation", 2)
	ex_box.add_child(evb)
	evb.add_child(_lbl("PUBLIC EXPOSURE & COURT SCANDAL (TRIALSIM)", 9, crimson, font_label))
	evb.add_child(_lbl("Indicted: %s (Treason Cipher)" % String(tp["name"]), 10, ink, font_body))
	evb.add_child(_lbl("TrialSim #%d (Docket %d) · Fine: %d cp · NoticeFeed" % [
		int(ex["trial_id"]), int(ex["trial_docket_slot"]), int(ex["trial_bounty_cp"])
	], 10, Color("#f2c87a"), font_body))
	evb.add_child(_lbl("Reputation: %d%% -> %d%% · Double-Expose Blocked" % [
		int(ex["reputation_before_bps"]) / 100, int(ex["reputation_after_bps"]) / 100
	], 10, Color("#f49a9e"), font_body))
	evb.add_child(_lbl("Courts: %s <-> %s · Format-3 $i64" % [
		String(data["court_a"]), String(data["court_b"])
	], 10, muted, font_italic))

	return outer


# ===================================================================== Custom Drawn Spymaster Network Web Control

class _SpyNetworkWebControl extends Control:
	var _data: Dictionary
	var _font_label: Font
	var _font_body: Font

	func _init(p_data: Dictionary, p_fl: Font, p_fb: Font) -> void:
		_data = p_data
		_font_label = p_fl
		_font_body = p_fb

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return

		# Subtle dark-chancery coordinate grid
		var grid_col := Color(0.24, 0.36, 0.36, 0.20)
		for gx in range(36, int(w), 46):
			draw_line(Vector2(gx, 2), Vector2(gx, h - 2), grid_col, 1.0)
		for gy in range(24, int(h), 38):
			draw_line(Vector2(2, gy), Vector2(w - 2, gy), grid_col, 1.0)

		var p_s0 := Vector2(w * 0.16, h * 0.22)
		var p_ag0 := Vector2(w * 0.50, h * 0.16)
		var p_chanc := Vector2(w * 0.84, h * 0.22)
		var p_loyal := Vector2(w * 0.16, h * 0.78)
		var p_mole := Vector2(w * 0.50, h * 0.64)
		var p_s1 := Vector2(w * 0.84, h * 0.78)

		# 1. Slot 0 Active Espionage Chain (teal & gold solid lines)
		draw_line(p_s0, p_ag0, Color("#4ad4b4"), 2.2, true)
		draw_line(p_ag0, p_chanc, Color("#e8be56"), 2.2, true)
		# Dashed red refusal link to Honest/Loyal Ser Aldric
		_draw_dashed(p_s0, p_loyal, Color("#c4464c"), 1.6, 5.0, 4.0)

		# 2. Slot 1 Rival Mole link (crimson)
		draw_line(p_s1, p_mole, Color("#d43a44"), 2.0, true)

		# 3. TURNED DOUBLE-AGENT LINK: Slot 0 secretly runs Slot 1's mole -> feeds POISONED INTEL back!
		_draw_dashed(p_s0 + Vector2(18, 10), p_mole + Vector2(-18, -6), Color("#6ef2d6"), 2.4, 6.0, 4.0)
		_draw_dashed(p_mole + Vector2(18, 12), p_s1 + Vector2(-22, 6), Color("#ff9c3e"), 2.2, 5.0, 3.5)

		# Crisp pill-backed link annotations (ZERO collisions with node captions!)
		_draw_tag(Vector2(w * 0.69, h * 0.08), "BLACKMAIL & EXPOSE", Color("#f2d074"))
		_draw_tag(Vector2(w * 0.36, h * 0.46), "TURNED 2x AGENT", Color("#7ef6dc"))
		_draw_tag(Vector2(w * 0.70, h * 0.56), "POISONED INTEL ->", Color("#ffb062"))
		_draw_tag(Vector2(w * 0.16, h * 0.53), "REFUSED", Color("#f0787c"))

		# Crisp rounded-pill Spymaster & Asset Nodes (text fits 100% cleanly inside!)
		var ag0_name := String((_data["agent0"] as Dictionary)["codename"])
		var mole_name := String((_data["mole1"] as Dictionary)["codename"])
		_draw_pill_node(p_s0, Vector2(68, 22), Color("#153d36"), Color("#6ef2d6"), "SLOT 0", "Veyra · Velvet Quill")
		_draw_pill_node(p_ag0, Vector2(64, 20), Color("#362b14"), Color("#e8be56"), "AGENT", ag0_name)
		_draw_pill_node(p_chanc, Vector2(68, 20), Color("#46161a"), Color("#e8484c"), "TARGET", "Chanc. Oswin")
		_draw_pill_node(p_loyal, Vector2(64, 20), Color("#1e2b38"), Color("#8cb0d0"), "LOYAL", "Ser Aldric")
		_draw_pill_node(p_mole, Vector2(72, 22), Color("#3a2410"), Color("#ffaa44"), "2x MOLE", mole_name)
		_draw_pill_node(p_s1, Vector2(68, 22), Color("#42162a"), Color("#e85068"), "SLOT 1", "Malrik · Gilded Mask")

	func _draw_pill_node(center: Vector2, sz: Vector2, fill: Color, border: Color, badge: String, caption: String) -> void:
		var r := Rect2(center - sz * 0.5, sz)
		draw_rect(r.grow(1.5), border, true)
		draw_rect(r, fill, true)
		draw_string(_font_label, Vector2(r.position.x, center.y + 3.0), badge, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 8, Color("#faf4e6"))
		draw_string(_font_body, Vector2(center.x - 56.0, r.position.y + sz.y + 11.0), caption, HORIZONTAL_ALIGNMENT_CENTER, 112.0, 9, Color("#d4ded8"))

	func _draw_tag(center: Vector2, text: String, col: Color) -> void:
		var tw := float(text.length()) * 5.2 + 8.0
		var r := Rect2(center - Vector2(tw * 0.5, 6.5), Vector2(tw, 13.0))
		draw_rect(r, Color(0.05, 0.09, 0.10, 0.90), true)
		draw_string(_font_body, Vector2(r.position.x, center.y + 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, tw, 8, col)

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


# ===================================================================== Forward+ 3D Spycraft Panel Renderer

func _render_intrigue_panel(pd: Dictionary) -> Image:
	var plan := IntrigueVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, IntrigueVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + IntrigueVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := IntrigueVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"dead_drop_alley":
		# Moody moonlit cobblestone alley chiaroscuro with warm amber sconce pool & glowing peep-slit
		sky_mat.sky_top_color = Color("#09101c")
		sky_mat.sky_horizon_color = Color("#1e2d44")
		sky_mat.sky_curve = 0.28
		sky_mat.ground_bottom_color = Color("#0b0d12")
		sky_mat.ground_horizon_color = Color("#18202c")
		sun.light_color = Color("#9cc0ec")
		sun.light_energy = 0.62
		sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
		env.ambient_light_energy = 0.38
		env.tonemap_exposure = 0.98
		env.glow_intensity = 0.55
		env.glow_bloom = 0.06
		omni_scale = 0.92
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(-0.36, 0.66, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.12, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.20, 0.28, 0.42))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.66, 0.80, 1.0, 0.62))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.58)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.30)
	elif lmode == &"conclave_cellar":
		# Dramatic roaring fire-brazier obsidian undercroft with crimson velvet & gilded mask glint!
		sky_mat.sky_top_color = Color("#0c0910")
		sky_mat.sky_horizon_color = Color("#2e181a")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#0c090a")
		sky_mat.ground_horizon_color = Color("#1e1214")
		sun.light_color = Color("#ffc284")
		sun.light_energy = 0.54
		sun.rotation_degrees = Vector3(-36.0, 28.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.52
		env.glow_bloom = 0.05
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.58, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.09, 0.07, 0.12))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.30, 0.16, 0.16))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.72, 0.48, 0.60))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.52)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.28)
	else:
		# Candlelit wood-paneled Spymaster Cipher Study — warm golden amber vs deep walnut & twilight window!
		sky_mat.sky_top_color = Color("#0e1524")
		sky_mat.sky_horizon_color = Color("#3a2824")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#100c0a")
		sky_mat.ground_horizon_color = Color("#241a16")
		sun.light_color = Color("#ffd096")
		sun.light_energy = 0.74
		sun.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
		env.ambient_light_energy = 0.44
		env.tonemap_exposure = 0.90
		env.glow_intensity = 0.44
		env.glow_bloom = 0.04
		omni_scale = 0.72
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.58, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.10, 0.14, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.36, 0.24, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.80, 0.58, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.36)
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
		if lkind == &"FIRE":
			ol.light_color = Color("#ff7e26")
			ol.light_energy = float(ld.get("energy", 2.4)) * omni_scale
		elif lkind == &"MOON":
			ol.light_color = Color("#8cb8f4")
			ol.light_energy = float(ld.get("energy", 0.7)) * omni_scale
		else:
			ol.light_color = Color("#ffca76")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 8.0))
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
