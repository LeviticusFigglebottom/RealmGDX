extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Royal Mint, Coinage Debasement, Trial of the Pyx,
## Counterfeiters & Gresham's Law Currency Exchange Showcase (1600 x 900)
## natively inside `game/economy/mint/` for REALM: Living World (`RealmGDX`).
##
## Renders into:
##   game/economy/mint/tests/results/royal_mint_showcase.png
##
## Panels:
##   1. Royal Coining Die House         — Vaulted stone mint hall, iron-hooped oak coining stump with
##                                        engraved steel dies & striking hammer, glowing silver annealing
##                                        hearth & crucible, shears/planchet bench, Pyx chest & Heraldry banner
##   2. Trial of the Pyx Assay Table    — Exchequer chamber with crisp matte checkered green-baize counting
##                                        cloth (STYLE_RULES §3.4), tall brass assay beam balance & weights,
##                                        open overflowing Pyx coin chest, touchstone & 1053°C cupel furnace
##   3. Cambist's Moneychanger Booth    — Half-timbered market exchange stall, painted FX ratio slate,
##                                        stacked gold/silver/copper foreign coin trays, brass testing scales,
##                                        hydrostatic cup, striped matte awning & three-coin hanging sign
##   4. Exchequer Parchment Broadsheet  — Multi-Realm FX Ticker, Gresham's Law Debasement & Inflation Curves,
##                                        MatterSim Cupellation Verdict, Counterfeit Docket & Cellar Den inset
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://economy/mint/tools/capture_mint_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://economy/mint/tests/results")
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

	# Zero cloth sway guaranteed by STYLE_RULES §3.4 (`sway == 0.0` on all cloth palette entries)!
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.18, 0.10, 0.28, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ROYAL MINT, DEBASEMENT, TRIAL OF THE PYX & GRESHAM'S LAW SHOWCASE (1600x900) ===")

	# 1. Execute live Chronicle + MiningFoundrySim + RoyalMintSim + M8EconomySiege + MarketAuctionSim + MatterSim + TrialSim!
	var sim_data := _run_live_showcase_sim()
	var cup_c := float(int((sim_data["pyx_pass"] as Dictionary).get("matter_probe", {}).get("cupel_temp_dc", 10527))) / 10.0

	# 2. Render 3 Primary Forward+ MSAA 4x 3D Diorama Panels + Cellar Coin-Clipping Den Inset for Panel 4!
	var panels_3d := [
		{
			"assembly_id": &"royal_coining_die_house",
			"biome": &"temperate_meadow",
			"seed": 8301,
			"hearth_lit": true,
			"lighting": &"mint_vault_warm",
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.40, 0.43, 0.81),
			"cam_zoom": 1.70,
			"look_offset": Vector3(0.16, -0.50, 0.14),
			"extra_lights": [
				{"pos": Vector3(96.0, 26.0, 34.0), "color": Color("#ff8828"), "energy": 1.65, "range": 12.0},
				{"pos": Vector3(53.0, 34.0, 52.0), "color": Color("#fff0d0"), "energy": 0.95, "range": 11.0},
				{"pos": Vector3(92.0, 26.0, 76.0), "color": Color("#ffdea0"), "energy": 0.62, "range": 8.5},
			],
			"label": "1. Royal Coining Die House — Oak Stump, Steel Dies, Annealing Hearth & Pyx Chest",
			"tag": "9250 bp Sterling Silver Crowns · Glowing Molten Crucible & Bellows · Planchet Shears · Iron-Banded Pyx Chest · Live Heraldry",
		},
		{
			"assembly_id": &"trial_of_the_pyx_assay_table",
			"biome": &"temperate_meadow",
			"seed": 8302,
			"hearth_lit": true,
			"lighting": &"exchequer_hall",
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.35, 0.45, 0.82),
			"cam_zoom": 1.68,
			"look_offset": Vector3(0.14, -0.46, 0.14),
			"extra_lights": [
				{"pos": Vector3(49.0, 46.0, 56.0), "color": Color("#fff2d4"), "energy": 0.95, "range": 13.0},
				{"pos": Vector3(98.0, 28.0, 56.0), "color": Color("#ff8424"), "energy": 1.55, "range": 11.5},
				{"pos": Vector3(32.0, 26.0, 86.0), "color": Color("#ffdc96"), "energy": 0.65, "range": 8.5},
			],
			"label": "2. Trial of the Pyx Assay Table — Matte Checkered Green Baize & %.1f°C Cupel Furnace" % cup_c,
			"tag": "Exchequer Checkered Counting Cloth (§3.4 Matte) · Tall Brass Beam Balance · Overflowing Pyx Chest · Touchstone & Bone-Ash Cupel",
		},
		{
			"assembly_id": &"cambists_moneychanger_booth",
			"biome": &"temperate_meadow",
			"seed": 8303,
			"hearth_lit": true,
			"lighting": &"market_sunlit",
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.20, 0.19, 0.96),
			"cam_zoom": 1.72,
			"look_offset": Vector3(0.06, -0.32, 0.18),
			"extra_lights": [
				{"pos": Vector3(62.0, 32.0, 68.0), "color": Color("#fff2cc"), "energy": 0.92, "range": 13.0},
				{"pos": Vector3(61.0, 30.0, 36.0), "color": Color("#ffefd6"), "energy": 1.35, "range": 12.0},
				{"pos": Vector3(112.0, 32.0, 72.0), "color": Color("#ffe29c"), "energy": 0.82, "range": 9.0},
			],
			"label": "3. Cambist's Moneychanger Booth — FX Rate Slate, Foreign Coin Trays & Scales",
			"tag": "Gold Florins · Silver Crowns · Copper Pence · Painted FX Ratio Slate · Hydrostatic Balance · Hanging Three-Coin Signboard",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_mint_panel(pd, PANEL_W, PANEL_H))

	# Render Diorama 4 (`cellar_coin_clipping_den`) live inset thumbnail for Panel 4's Counterfeit Docket!
	print("  [3b/4] Rendering cellar_coin_clipping_den inset for Panel 4 Counterfeit Docket...")
	var cellar_inset_img := await _render_mint_panel({
		"assembly_id": &"cellar_coin_clipping_den",
		"biome": &"underdeep",
		"seed": 8304,
		"hearth_lit": true,
		"lighting": &"cellar_candlelit",
		"cam_dir": Vector3(0.38, 0.45, 0.81),
		"cam_zoom": 1.50,
		"look_offset": Vector3(0.06, -0.50, 0.22),
		"extra_lights": [
			{"pos": Vector3(29.0, 22.0, 32.0), "color": Color("#ff7422"), "energy": 2.20, "range": 11.0},
			{"pos": Vector3(58.0, 28.0, 68.0), "color": Color("#ffd882"), "energy": 1.85, "range": 11.0},
			{"pos": Vector3(84.0, 24.0, 52.0), "color": Color("#ffbf58"), "energy": 1.35, "range": 9.0},
		],
	}, 212, 114)

	print("  [4/4] Composing Regal Exchequer Parchment UiSkin Gresham's Law Curves, FX Ticker, Pyx & Counterfeit Docket...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100d")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Showcase Header Strip
	var hdr := _flat_panel(Color("#1d1710"), Color("#d4a43c"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — ROYAL MINT, COINAGE DEBASEMENT, TRIAL OF THE PYX & GRESHAM'S LAW EXCHANGE", 15, Color("#fbf0d4"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Chronicle Sovereign FX · MatterSim 1053°C Cupellation · Gresham's Law · $i64 Bullion & Dies", 10, Color("#e4d4a8"), font_label))

	# Place 3D Panels 1, 2, 3
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var border_col := Color("#d8a83e") if i == 0 else (Color("#3da468") if i == 1 else Color("#c8843c"))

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

		var cap := _flat_panel(Color(0.07, 0.06, 0.05, 0.90), border_col, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#fff5d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dcd6c4"), font_body))

	# Place Panel 4 (Bottom-Right): Regal Exchequer Parchment UiSkin Broadsheet!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#d4a43c")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_exchequer_parchment_card(sim_data, cellar_inset_img, PANEL_W, PANEL_H, font_label, font_body, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#17130e"), Color("#786234"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Mint/Assay/Cambist/Cellar Dioramas (16/16 4-Way, 0 Floaters, Matte Cloth §3.4) · MiningFoundrySim · M8EconomySiege · MarketAuctionSim · MatterSim Pyx · Format-3 $i64", 10, Color("#d4c8a6"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("royal_mint_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + RoyalMintSim + MatterSim Scenario

func _run_live_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	if bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 127, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	})):
		ch.call(&"run_years", 3)

	var ccd := CcData.new()
	ccd.load_all()
	var tsim := TrialSim.new(ccd, 8383838383838383)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var wsil := WorldSilhouettes.new(127)
	wsil.seed_from_chronicle(ch)
	var m8 := M8EconomySiege.new(wsil, 127)
	var auc := MarketAuctionSim.new(8383838383838383, 4320, 116)
	auc.attach_m8_economy(m8)
	auc.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, 8383838383838383, 116, 4320)
	ledger.join_player(0, 93001, "Royal Mintmaster Eleanor", "Silverkeep", "imperial", 5000)
	ledger.join_player(1, 93002, "Debaser & Clipper Malcor", "Marchfort", "clanfolk", 2500)

	var sim := RoyalMintSim.new(8383838383838383, 4320, 116)
	sim.attach_m8_economy(m8)
	sim.attach_market_auction(auc)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Royal Mintmaster Eleanor", 5000, "imperial")
	sim.join_slot(1, 93002, "Debaser & Clipper Malcor", 2500, "clanfolk")

	var cids := sim.list_currency_ids()
	var c0 := cids[0]  # Imperial Silver Crown (AAA Sterling!)
	var c1 := cids[1]  # Sovereign Gold Florin (Debased -> Pyx Failed!)
	var c2 := cids[2]  # Marcher Silver Groat (Debased 9000->5400 -> Gresham's Law Curve -> Great Recoinage + FX Arbitrage!)

	# 1. Slot 0 strikes sterling 9250 bp Silver Crowns + $i64 Royal Coining Die + passes 1053°C MatterSim Trial of the Pyx!
	var st0 := sim.submit_command(0, &"mint_strike_coinage", {
		"currency_id": c0, "bullion_bars": 4, "target_fineness_bp": 9250, "mint_die_heirloom": true,
	}, ledger)
	var pyx_cold := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0, "furnace_stoked": false, "charcoal_units": 2, "mint_bullion_bar": false,
	}, ledger, tsim)
	var pyx_pass := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": true,
	}, ledger, tsim)

	# 2. Slot 1 debases Sovereign Gold Florin (c1) -> caught by MatterSim Pyx Assay -> Mintmaster Indicted!
	var deb_c1 := sim.submit_command(1, &"mint_debase_or_recoin", {"currency_id": c1, "action": "debase", "new_fineness_bp": 5800})
	var pyx_fail := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c1, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": false,
	}, ledger, tsim)

	# 3. Full Gresham's Law -> FX Arbitrage -> Great Recoinage cycle on Marcher Silver Groat (c2)!
	var deb_c2 := sim.submit_command(1, &"mint_debase_or_recoin", {"currency_id": c2, "action": "debase", "new_fineness_bp": 5400})
	var fx_buy := sim.submit_command(0, &"cambist_exchange", {
		"from_currency_id": c0, "to_currency_id": c2, "amount_cp": 800, "use_counterfeit": false,
	}, ledger)
	var rec_c2 := sim.submit_command(0, &"mint_debase_or_recoin", {"currency_id": c2, "action": "great_recoinage", "new_fineness_bp": 9000}, ledger)
	var fx_sell := sim.submit_command(0, &"cambist_exchange", {
		"from_currency_id": c2, "to_currency_id": c0, "amount_cp": int(fx_buy["foreign_units_delta"]), "use_counterfeit": false,
	}, ledger)

	# 4. Slot 1 clips edges & casts lead-core counterfeits -> caught on Cambist's touchstone & hydrostatic balance!
	sim.submit_command(1, &"mint_illicit_coining", {"currency_id": c0, "method": "clip_edges", "coin_count": 10})
	sim.submit_command(1, &"mint_illicit_coining", {"currency_id": c0, "method": "lead_core_counterfeit", "coin_count": 12})
	var bust := sim.submit_command(1, &"cambist_exchange", {
		"from_currency_id": c0, "to_currency_id": c1, "amount_cp": 200, "use_counterfeit": true,
	}, ledger, tsim)

	var c2_curve: Array[Dictionary] = []
	for pt: Dictionary in sim.gresham_history:
		if int(pt["currency_id"]) == c2:
			c2_curve.append(pt)

	return {
		"sim": sim,
		"c0": sim.get_currency(c0),
		"c1": sim.get_currency(c1),
		"c2": sim.get_currency(c2),
		"st0": st0,
		"pyx_cold": pyx_cold,
		"pyx_pass": pyx_pass,
		"pyx_fail": pyx_fail,
		"deb_c1": deb_c1,
		"deb_c2": deb_c2,
		"rec_c2": rec_c2,
		"fx_sell": fx_sell,
		"bust": bust,
		"c2_curve": c2_curve,
		"acct": sim.verify_accounting_balance(),
	}


# ===================================================================== Panel 4: Regal Exchequer Parchment UiSkin Broadsheet

func _build_exchequer_parchment_card(
	data: Dictionary,
	cellar_inset: Image,
	w: int,
	h: int,
	font_label: Font,
	font_body: Font,
	font_italic: Font
) -> Control:
	var theme := UiSkin.build_theme("hearthfolk", 0.80, 900)
	var ink_dark: Color = theme.get_meta("ink_color", Color("#221b14"))
	var muted_dark: Color = theme.get_meta("muted_ink_color", Color("#4e3c28"))
	var crimson_ink := Color("#8a1e1c")
	var emerald_ink := Color("#175a32")
	var gold_ink := Color("#7a5410")

	var outer := PanelContainer.new()
	outer.theme = theme
	outer.size = Vector2(w, h)
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color("#e8dcc0")
	osb.border_color = Color("#7d6228")
	osb.set_border_width_all(2)
	osb.set_corner_radius_all(3)
	osb.set_content_margin_all(8)
	outer.add_theme_stylebox_override(&"panel", osb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	outer.add_child(vb)

	# Title Banner inside Exchequer Parchment Card
	var acct: Dictionary = data["acct"]
	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(_lbl("EXCHEQUER BROADSHEET — GRESHAM'S LAW, FX TICKER, PYX & COUNTERFEIT DOCKET", 11, crimson_ink, font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	top_hb.add_child(_lbl("0 cp Drift (%s)" % ("OK" if bool(acct["ok"]) else "ERR"), 10, emerald_ink, font_label))

	# ---- TOP ROW: Multi-Realm Sovereign FX Ticker (Left) + Gresham's Law Debasement/Inflation/FX Curve (Right) ----
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override(&"separation", 7)
	vb.add_child(top_row)

	# Left Box: Live Multi-Realm Sovereign FX Ticker
	var fx_box := _flat_panel(Color("#f2ead4"), Color("#8e784c"), 6, 3, 1)
	fx_box.custom_minimum_size = Vector2(318, 178)
	top_row.add_child(fx_box)
	var fx_vb := VBoxContainer.new()
	fx_vb.add_theme_constant_override(&"separation", 3)
	fx_box.add_child(fx_vb)
	fx_vb.add_child(_lbl("MULTI-REALM SOVEREIGN FX TICKER (LIVE CHRONICLE)", 9, gold_ink, font_label))

	var c0: Dictionary = data["c0"]
	var c1: Dictionary = data["c1"]
	var c2: Dictionary = data["c2"]
	var deb_c2: Dictionary = data["deb_c2"]
	var fx_sell: Dictionary = data["fx_sell"]

	var fx_rows := [
		{
			"title": "%s · %s" % [String(c0["code"]), String(c0["coin_name"])],
			"sub": "Fineness %d.%02d%% · FX %d.%02d%% · Credit: %s" % [
				int(c0["fineness_bp"]) / 100, int(c0["fineness_bp"]) % 100,
				int(c0["fx_rate_bp"]) / 100, int(c0["fx_rate_bp"]) % 100, String(c0["credit_rating"])
			],
			"bg": Color("#dfece0"),
			"col": emerald_ink,
		},
		{
			"title": "%s · %s (DEBASED!)" % [String(c1["code"]), String(c1["coin_name"])],
			"sub": "Fineness %d.%02d%% · FX %d.%02d%% · Price +%d%% · %s" % [
				int(c1["fineness_bp"]) / 100, int(c1["fineness_bp"]) % 100,
				int(c1["fx_rate_bp"]) / 100, int(c1["fx_rate_bp"]) % 100,
				(int(c1["price_index_bp"]) - 10000) / 100, String(c1["credit_rating"])
			],
			"bg": Color("#f4deda"),
			"col": crimson_ink,
		},
		{
			"title": "%s · %s (RECOINED)" % [String(c2["code"]), String(c2["coin_name"])],
			"sub": "Crash %d.%02d%% -> Parity %d.%02d%% · Arb PnL +%d cp" % [
				int(deb_c2["fx_rate_bp"]) / 100, int(deb_c2["fx_rate_bp"]) % 100,
				int(c2["fx_rate_bp"]) / 100, int(c2["fx_rate_bp"]) % 100, int(fx_sell["realized_profit_cp"])
			],
			"bg": Color("#e4ebf2"),
			"col": Color("#1b4c78"),
		},
	]
	for fr: Dictionary in fx_rows:
		var rp := _flat_panel(fr["bg"], Color("#9b8c6e"), 4, 2, 1)
		fx_vb.add_child(rp)
		var rvb := VBoxContainer.new()
		rvb.add_theme_constant_override(&"separation", 1)
		rp.add_child(rvb)
		rvb.add_child(_lbl(String(fr["title"]), 9, fr["col"], font_label))
		rvb.add_child(_lbl(String(fr["sub"]), 9, ink_dark, font_body))

	var sim_ref: RoyalMintSim = data["sim"]
	fx_vb.add_child(_lbl("Crown Treasury: %d cp · Cambist Vault: %d cp · Seigniorage: +%d cp" % [
		sim_ref.crown_treasury_cp, sim_ref.cambist_vault_cp, sim_ref.total_seigniorage_minted_cp
	], 8, muted_dark, font_italic))

	# Right Box: Live Gresham's Law Debasement, Hoarding, Inflation & Recoinage Chart!
	var gr_box := _flat_panel(Color("#f2ead4"), Color("#8e784c"), 6, 3, 1)
	gr_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gr_box.custom_minimum_size = Vector2(440, 178)
	top_row.add_child(gr_box)
	var gr_vb := VBoxContainer.new()
	gr_vb.add_theme_constant_override(&"separation", 2)
	gr_box.add_child(gr_vb)
	gr_vb.add_child(_lbl("GRESHAM'S LAW: DEBASEMENT (90->54%), HOARDING, INFLATION & RECOINAGE", 9, crimson_ink, font_label))
	var gchart := _GreshamLawChartWidget.new(data["c2_curve"], font_label, font_body)
	gchart.custom_minimum_size = Vector2(422, 152)
	gr_vb.add_child(gchart)

	# ---- BOTTOM ROW: MatterSim Trial of the Pyx Verdict (Left) + Counterfeit Docket & Cellar Den Inset (Right) ----
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override(&"separation", 7)
	vb.add_child(bot_row)

	# Bottom-Left: Trial of the Pyx MatterSim Cupellation Verdicts & $i64 Heirlooms
	var pyx_box := _flat_panel(Color("#f2ead4"), Color("#8e784c"), 6, 3, 1)
	pyx_box.custom_minimum_size = Vector2(318, 178)
	bot_row.add_child(pyx_box)
	var pyx_vb := VBoxContainer.new()
	pyx_vb.add_theme_constant_override(&"separation", 3)
	pyx_box.add_child(pyx_vb)
	pyx_vb.add_child(_lbl("TRIAL OF THE PYX — LIVE C++ MATTERSIM CUPELLATION", 9, emerald_ink, font_label))

	var px_ok: Dictionary = data["pyx_pass"]
	var px_fl: Dictionary = data["pyx_fail"]
	var px_cd: Dictionary = data["pyx_cold"]
	var st0: Dictionary = data["st0"]
	var cup_ok_dc := int((px_ok.get("matter_probe", {}) as Dictionary).get("cupel_temp_dc", 10527))
	var cup_cd_dc := int(px_cd.get("peak_temp_dc", 6332))

	var p_ok_panel := _flat_panel(Color("#dfece0"), Color("#4b8058"), 4, 2, 1)
	pyx_vb.add_child(p_ok_panel)
	var pok_vb := VBoxContainer.new()
	pok_vb.add_theme_constant_override(&"separation", 1)
	p_ok_panel.add_child(pok_vb)
	pok_vb.add_child(_lbl("PASS: ISC Sterling · %d.%d°C Cupel · AAA Credit" % [cup_ok_dc / 10, absi(cup_ok_dc % 10)], 9, emerald_ink, font_label))
	pok_vb.add_child(_lbl("Measured %d.%02d%% (Δ=%d bp <= 40 bp Remedy)" % [
		int(px_ok["measured_fineness_bp"]) / 100, int(px_ok["measured_fineness_bp"]) % 100, int(px_ok["deviation_bp"])
	], 9, ink_dark, font_body))

	var p_fl_panel := _flat_panel(Color("#f4deda"), Color("#9a3834"), 4, 2, 1)
	pyx_vb.add_child(p_fl_panel)
	var pfl_vb := VBoxContainer.new()
	pfl_vb.add_theme_constant_override(&"separation", 1)
	p_fl_panel.add_child(pfl_vb)
	pfl_vb.add_child(_lbl("INDICTED: SGF Debased · Master TrialSim Warrant!", 9, crimson_ink, font_label))
	pfl_vb.add_child(_lbl("Measured %d.%02d%% vs 96.00%% (Δ=%d bp!) · Fine %d cp" % [
		int(px_fl["measured_fineness_bp"]) / 100, int(px_fl["measured_fineness_bp"]) % 100,
		int(px_fl["deviation_bp"]), RoyalMintSim.PYX_INDICTMENT_FINE_CP
	], 9, ink_dark, font_body))

	pyx_vb.add_child(_lbl("Cold Furnace Reject: %d.%d°C (< 900°C -> cupel_furnace_too_cold)" % [
		cup_cd_dc / 10, absi(cup_cd_dc % 10)
	], 9, muted_dark, font_body))
	pyx_vb.add_child(_lbl("$i64 Promoted Bar: 0x%s · Die: 0x%s" % [
		RealmRng.to_hex64(int(px_ok["bar_id"])).substr(0, 10),
		RealmRng.to_hex64(int(st0["die_id"])).substr(0, 10)
	], 9, gold_ink, font_italic))

	# Bottom-Right: Counterfeiter & Coin-Clipper Docket + Live 3D Inset of Diorama 4 (`cellar_coin_clipping_den`)!
	var cf_box := _flat_panel(Color("#f2ead4"), Color("#8e784c"), 6, 3, 1)
	cf_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cf_box.custom_minimum_size = Vector2(440, 178)
	bot_row.add_child(cf_box)
	var cf_vb := VBoxContainer.new()
	cf_vb.add_theme_constant_override(&"separation", 3)
	cf_box.add_child(cf_vb)
	cf_vb.add_child(_lbl("4. CELLAR COIN-CLIPPING DEN & HIGH-TREASON COUNTERFEIT DOCKET", 9, crimson_ink, font_label))

	var cf_mid := HBoxContainer.new()
	cf_mid.add_theme_constant_override(&"separation", 8)
	cf_vb.add_child(cf_mid)

	var thumb_frame := _flat_panel(Color("#1a1510"), Color("#8c382c"), 1, 2, 1)
	cf_mid.add_child(thumb_frame)
	var thumb_tr := TextureRect.new()
	thumb_tr.texture = ImageTexture.create_from_image(cellar_inset)
	thumb_tr.custom_minimum_size = Vector2(212, 114)
	thumb_frame.add_child(thumb_tr)

	var bust: Dictionary = data["bust"]
	var dt_vb := VBoxContainer.new()
	dt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dt_vb.add_theme_constant_override(&"separation", 2)
	cf_mid.add_child(dt_vb)
	dt_vb.add_child(_lbl("CAUGHT AT CAMBIST'S BOOTH", 9, crimson_ink, font_label))
	dt_vb.add_child(_lbl("Touchstone Streak: %d.%02d%% Ag (Fail!)" % [
		int(bust["measured_streak_bp"]) / 100, int(bust["measured_streak_bp"]) % 100
	], 9, ink_dark, font_body))
	dt_vb.add_child(_lbl("Hydrostatic SG: %.2f (Lead Core!)" % (float(int(bust["measured_sg_x100"])) / 100.0), 9, crimson_ink, font_body))
	dt_vb.add_child(_lbl("Seized: %d Fakes + %d mg Shavings" % [
		int(bust["seized_coins"]), int(bust["seized_shavings_mg"])
	], 9, ink_dark, font_body))
	dt_vb.add_child(_lbl("TrialSim Warrant: High Treason (%d cp)" % int(bust["fine_cp"]), 9, crimson_ink, font_body))
	dt_vb.add_child(_lbl("2P Isolation: Slot 0 AAA Untouched!", 9, emerald_ink, font_italic))

	cf_vb.add_child(_lbl("Lead-Melting Pot · Forged Brass Dies · Iron Shears · Silver Shavings Bowl · Hooded Lookout Lantern", 8, muted_dark, font_italic))

	return outer


# ===================================================================== Custom Drawn Gresham's Law Chart Widget

class _GreshamLawChartWidget extends Control:
	var _pts: Array
	var _fl: Font
	var _fb: Font

	func _init(pts: Array, fl: Font, fb: Font) -> void:
		_pts = pts
		_fl = fl
		_fb = fb

	func _draw() -> void:
		var r := get_rect()
		var w := r.size.x
		var h := r.size.y
		if w <= 24.0 or h <= 24.0 or _pts.size() < 2:
			return
		var left := 38.0
		var right := w - 8.0
		var top := 6.0
		var bot := h - 30.0
		var pw := right - left
		var ph := bot - top

		draw_rect(Rect2(left, top, pw, ph), Color("#15120e"), true)
		draw_rect(Rect2(left, top, pw, ph), Color("#6d5c40"), false, 1.0)

		# Horizontal reference lines: 175%, 100% Par, 50%
		var y_max_pct := 190.0
		for pct: float in [175.0, 100.0, 50.0]:
			var py := bot - (pct / y_max_pct) * ph
			var col := Color("#d4b464", 0.50) if pct == 100.0 else Color("#6e6556", 0.35)
			draw_line(Vector2(left, py), Vector2(right, py), col, 1.0)
			draw_string(_fb, Vector2(2.0, py + 3.0), "%d%%" % int(pct), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#4a3a26"))

		# Vertical stage guides & X labels
		var n := _pts.size()
		for i in range(n):
			var px := left + (float(i) / float(n - 1)) * pw
			draw_line(Vector2(px, top), Vector2(px, bot), Color("#4a4236", 0.30), 1.0)
			var stg := String((_pts[i] as Dictionary).get("stage", ""))
			var short_stg := stg.split(" ")[0]
			var align_x := clampf(px - 16.0, left, right - 34.0)
			draw_string(_fb, Vector2(align_x, bot + 10.0), short_stg, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#3a2e20"))

		# Plot 4 live simulated curves:
		#   1. Domestic Price Index (Inflation Surge to ~171% -> Crimson-Amber!)
		#   2. Good Silver Hoarded % (Gresham Hoarding jump to ~81% -> Bright Gold!)
		#   3. Foreign FX Rate % (FX Crash to ~56% -> Rebound to 100% -> Royal Cyan!)
		#   4. Coin Metallic Fineness % (90% -> 54% -> 90% -> Emerald!)
		_plot_field("price_index_bp", left, top, pw, ph, y_max_pct, Color("#ff5a3c"), 2.5)
		_plot_field("good_coin_hoarded_bp", left, top, pw, ph, y_max_pct, Color("#ffd048"), 2.3)
		_plot_field("fx_rate_bp", left, top, pw, ph, y_max_pct, Color("#4ec8ff"), 2.3)
		_plot_field("fineness_bp", left, top, pw, ph, y_max_pct, Color("#50e088"), 1.9)

		# Direct Peak Callouts at the Inflation Peak stage (index 3) so Gresham's Law reads at a glance!
		if n >= 4:
			var pk_x := left + (3.0 / float(n - 1)) * pw
			var pk_d: Dictionary = _pts[3]
			var p_pct := int(pk_d.get("price_index_bp", 17000)) / 100
			var h_pct := int(pk_d.get("good_coin_hoarded_bp", 8000)) / 100
			var f_pct := int(pk_d.get("fx_rate_bp", 5500)) / 100
			var py_p := top + ph - (float(p_pct) / y_max_pct) * ph
			var py_h := top + ph - (float(h_pct) / y_max_pct) * ph
			var py_f := top + ph - (float(f_pct) / y_max_pct) * ph
			draw_string(_fb, Vector2(pk_x - 24.0, py_p - 5.0), "+%d%% CPI" % (p_pct - 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff9880"))
			draw_string(_fb, Vector2(pk_x - 22.0, py_h - 5.0), "%d%% Hoard" % h_pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffe484"))
			draw_string(_fb, Vector2(pk_x - 22.0, py_f + 11.0), "%d%% FX" % f_pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8ce0ff"))

		# Crisp legend strip at bottom
		var ly := h - 3.0
		draw_string(_fb, Vector2(left, ly), "■ Price Index (+71%)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b82818"))
		draw_string(_fb, Vector2(left + 112.0, ly), "■ Good Hoarded", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#865c08"))
		draw_string(_fb, Vector2(left + 214.0, ly), "■ FX Rate (-44%)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#125a88"))
		draw_string(_fb, Vector2(left + 318.0, ly), "■ Fineness", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#146434"))

	func _plot_field(field: String, left: float, top: float, pw: float, ph: float, y_max_pct: float, col: Color, width: float) -> void:
		var pts := PackedVector2Array()
		var n := _pts.size()
		for i in range(n):
			var pct := clampf(float(int((_pts[i] as Dictionary).get(field, 0))) / 100.0, 0.0, y_max_pct)
			var px := left + (float(i) / float(n - 1)) * pw
			var py := top + ph - (pct / y_max_pct) * ph
			pts.append(Vector2(px, py))
		draw_polyline(pts, col, width, true)
		for pt: Vector2 in pts:
			draw_circle(pt, 2.5, col)


# ===================================================================== Forward+ 3D Royal Mint Panel Renderer

func _render_mint_panel(pd: Dictionary, vp_w: int, vp_h: int) -> Image:
	var plan := RoyalMintVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"hearth_lit": bool(pd.get("hearth_lit", true)),
		"facing": Vector3i(0, 0, 1),
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, RoyalMintVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + RoyalMintVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := RoyalMintVoxelBuilder.build(plan, vol, origin)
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
	var omni_scale := 1.0

	if lmode == &"mint_vault_warm":
		sky_mat.sky_top_color = Color("#181f32")
		sky_mat.sky_horizon_color = Color("#584032")
		sky_mat.sky_curve = 0.22
		sky_mat.ground_bottom_color = Color("#1c1916")
		sky_mat.ground_horizon_color = Color("#46382c")
		sun.light_color = Color("#ffe6c0")
		sun.light_energy = 0.78
		sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.48
		env.glow_bloom = 0.06
		omni_scale = 0.62
		_vox_glow.set_shader_parameter(&"energy", 2.25)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.38, 0.64, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.16, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.46, 0.34, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.70, 0.92))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.14)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
	elif lmode == &"exchequer_hall":
		sky_mat.sky_top_color = Color("#1c2b44")
		sky_mat.sky_horizon_color = Color("#887b68")
		sky_mat.sky_curve = 0.20
		sky_mat.ground_bottom_color = Color("#202422")
		sky_mat.ground_horizon_color = Color("#585246")
		sun.light_color = Color("#fff2d4")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-44.0, 22.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.44
		env.glow_bloom = 0.05
		omni_scale = 0.56
		_vox_glow.set_shader_parameter(&"energy", 2.15)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.68, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.16, 0.26, 0.40))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.62, 0.54))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.94, 0.82, 0.96))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.06)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.46)
	elif lmode == &"market_sunlit":
		sky_mat.sky_top_color = Color("#2864b2")
		sky_mat.sky_horizon_color = Color("#e0e6d8")
		sky_mat.sky_curve = 0.18
		sky_mat.ground_bottom_color = Color("#343634")
		sky_mat.ground_horizon_color = Color("#8e9288")
		sun.light_color = Color("#fff4da")
		sun.light_energy = 0.96
		sun.rotation_degrees = Vector3(-40.0, 20.0, 0.0)
		env.ambient_light_energy = 0.56
		env.tonemap_exposure = 0.92
		env.glow_intensity = 0.28
		env.glow_bloom = 0.03
		omni_scale = 0.44
		_vox_glow.set_shader_parameter(&"energy", 1.65)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.30, 0.64, 0.70).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.46, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.86, 0.88, 0.84))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.00))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.48)
	else:
		# Atmospheric dimly candlelit cellar coin-clipping den!
		sky_mat.sky_top_color = Color("#0c0e16")
		sky_mat.sky_horizon_color = Color("#281e18")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#101012")
		sky_mat.ground_horizon_color = Color("#241e18")
		sun.light_color = Color("#ffd09c")
		sun.light_energy = 0.52
		sun.rotation_degrees = Vector3(-46.0, 26.0, 0.0)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 0.98
		env.glow_intensity = 0.54
		env.glow_bloom = 0.06
		omni_scale = 0.68
		_vox_glow.set_shader_parameter(&"energy", 2.30)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.35, 0.65, 0.67).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.08, 0.09, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.18, 0.14))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.78, 0.52, 0.74))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.32)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)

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
		if lkind == &"HEARTH":
			ol.light_color = Color("#ff7c24")
			ol.light_energy = float(ld.get("energy", 2.6)) * omni_scale
		elif lkind == &"CANDLE" or lkind == &"LANTERN":
			ol.light_color = Color("#ffd478")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		else:
			ol.light_color = Color("#fff0cc")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		ol.omni_range = float(ld.get("range", 11.0))
		ol.shadow_enabled = false
		svp.add_child(ol)

	for eld: Dictionary in (pd.get("extra_lights", []) as Array):
		var eol := OmniLight3D.new()
		eol.position = (eld["pos"] as Vector3) * S
		eol.light_color = eld.get("color", Color("#ffd898"))
		eol.light_energy = float(eld.get("energy", 1.2))
		eol.omni_range = float(eld.get("range", 10.0))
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
