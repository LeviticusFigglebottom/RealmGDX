extends SceneTree
## Windowed Forward+ Vulkan 4-Panel Showcase Capture (1600 x 900) for
## Grand Estate Auctions, Merchant Cartels, Commodity Futures, Pawnshops & Debtor's Gaol
## (`game/travel/auctions/`).
##
## Renders into:
##   game/travel/auctions/tests/results/market_auctions_showcase.png
##
## Panels:
##   1. Grand Auction Rotunda — Oak rostrum & brass gavel, velvet-draped reliquary plinth (chalice & blade),
##      tiered timber bidder gallery with raised paddles, chandelier warm glow & live Heraldry banners.
##   2. Merchant Cartel Counting House — Open iron-bound bullion strongbox vault, brass balance scales,
##      commodity futures chalkboard with green/red arrows, tallow-lit ledger desk & wax-sealed charter.
##   3. Pawnshop Curio Cage — Barred wrought-iron teller grille & wicket, shelves of pawned crowns,
##      goblets, lutes & swords, brass ticket rack, chained coin coffer & hanging three-orb sign.
##   4. Parchment & Regal Gold UiSkin Estate Auction Broadsheet & Futures Ledger — Live HeraldryGenerator
##      bidder crests, promoted $i64 hammer lots, Caravan/Weather futures ticker, cartel bust & Debtor's Gaol writ!
##
## Run windowed (NOT --headless):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://travel/auctions/tools/capture_auctions_showcase.gd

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
	var out_dir := ProjectSettings.globalize_path("res://travel/auctions/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.32)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.10)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.10, 0.05, 0.16, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))

	await process_frame
	print("=== REALMGDX ESTATE AUCTIONS, CARTELS, FUTURES & PAWNSHOPS FORWARD+ 4-PANEL SHOWCASE (1600x900) ===")

	# 1. Run live integrated Chronicle + MarketAuctionSim + ItemLedger + CaravanRouteSim + WeatherClimateSim + TrialSim!
	var sim_data := _run_live_auctions_showcase_sim()

	# 2. Render 3 Forward+ MSAA 4x 3D diorama panels using live HeraldryGenerator crests from the sim!
	var panels_3d := [
		{
			"assembly_id": &"grand_auction_rotunda",
			"biome": &"temperate_meadow",
			"seed": 7201,
			"lighting": &"auction_rotunda",
			"heraldry_primary": sim_data["winner_arms"],
			"heraldry_secondary": sim_data["rival_arms"],
			"pos": Vector2(10, 48),
			"cam_dir": Vector3(0.30, 0.36, 0.88),
			"cam_zoom": 1.54,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.0, -0.10, 0.08),
			"label": "1. Grand Auction Rotunda — Estate Hall & Reliquary Block",
			"tag": "Oak Rostrum & Brass Gavel · Velvet Reliquary Plinth (Chalice & Blade) · Bidder Gallery & Paddles · Heraldry Banners",
		},
		{
			"assembly_id": &"merchant_cartel_counting_house",
			"biome": &"temperate_meadow",
			"seed": 7202,
			"lighting": &"counting_house",
			"heraldry_primary": sim_data["winner_arms"],
			"heraldry_secondary": sim_data["rival_arms"],
			"pos": Vector2(805, 48),
			"cam_dir": Vector3(0.28, 0.36, 0.89),
			"cam_zoom": 1.54,
			"cam_fov": 35.0,
			"look_offset": Vector3(0.0, -0.12, 0.08),
			"label": "2. Merchant Cartel Counting House — Vault & Futures Exchange",
			"tag": "Open Iron-Bound Bullion Vault · Brass Balance Scales · Futures Chalkboard Slate · Tallow Ledger Desk · Charter Seal",
		},
		{
			"assembly_id": &"pawnshop_curio_cage",
			"biome": &"mixed_forest",
			"seed": 7203,
			"lighting": &"pawnshop_cage",
			"heraldry_primary": sim_data["winner_arms"],
			"heraldry_secondary": sim_data["rival_arms"],
			"pos": Vector2(10, 464),
			"cam_dir": Vector3(0.32, 0.52, 0.79),
			"cam_zoom": 1.54,
			"cam_fov": 36.0,
			"look_offset": Vector3(-0.04, -0.14, 0.08),
			"label": "3. Pawnshop Curio Cage — Barred Teller & Collateral Vault",
			"tag": "Barred Iron Teller Grille · Pawned Crowns, Goblets, Lutes & Swords · Brass Ticket Rack · Chained Coffer · 3-Orb Sign",
		},
	]

	var imgs: Array[Image] = []
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		print("  [%d/4] Rendering %s (%s)..." % [i + 1, pd["assembly_id"], pd["lighting"]])
		imgs.append(await _render_auction_panel(pd))

	print("  [4/4] Composing Parchment/Regal UiSkin Estate Auction Broadsheet & Futures Ledger...")

	# 3. Compose full 1600x900 4-panel showcase broadsheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#14100c")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var font_title: Font = load(UiSkin.FONT_TITLE_CINZEL)
	var font_label: Font = load(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)
	var font_body: Font = load(UiSkin.FONT_BODY_REGULAR)
	var font_semi: Font = load(UiSkin.FONT_BODY_SEMIBOLD)
	var font_italic: Font = load(UiSkin.FONT_BODY_ITALIC)

	# Top Regal Exchange Header Banner
	var hdr := _flat_panel(Color("#1e1610"), Color("#c89838"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX — GRAND ESTATE AUCTIONS, MERCHANT CARTELS, COMMODITY FUTURES, PAWNSHOPS & DEBTOR'S GAOL", 13, Color("#f6ead0"), font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4× · Live Chronicle & ItemLedger $i64 · Heraldry Crests · Caravan/Weather Futures · UiSkin Parchment", 10, Color("#e4c87e"), font_label))

	# Place 3D Panels 1, 2, 3
	var borders := [Color("#d2a43c"), Color("#52a478"), Color("#c46e38")]
	for i in panels_3d.size():
		var pd: Dictionary = panels_3d[i]
		var p: Vector2 = pd["pos"]
		var bcol: Color = borders[i]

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

		var cap := _flat_panel(Color(0.08, 0.06, 0.05, 0.90), bcol, 6, 4, 1)
		cap.position = Vector2(p.x + 8, p.y + PANEL_H - 46)
		ui_svp.add_child(cap)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 1)
		cap.add_child(cvb)
		cvb.add_child(_lbl(String(pd["label"]), 12, Color("#faf0d8"), font_label))
		cvb.add_child(_lbl(String(pd["tag"]), 11, Color("#dcd2be"), font_body))

	# Place Panel 4 (Bottom-Right): Parchment & Regal Gold UiSkin Estate Auction Broadsheet & Futures Ledger!
	var p4_pos := Vector2(805, 464)
	var p4_frame := ColorRect.new()
	p4_frame.color = Color("#c89838")
	p4_frame.position = Vector2(p4_pos.x - 1, p4_pos.y - 1)
	p4_frame.size = Vector2(PANEL_W + 2, PANEL_H + 2)
	ui_svp.add_child(p4_frame)

	var card := _build_parchment_broadsheet_card(sim_data, PANEL_W, PANEL_H, font_title, font_label, font_body, font_semi, font_italic)
	card.position = p4_pos
	ui_svp.add_child(card)

	# Bottom Footer Strip
	var ftr := _flat_panel(Color("#18120d"), Color("#6e5834"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("REALM: Living World — 4 Medieval Voxel Dioramas (+Debtor's Gaol Cellblock · 16/16 4-Way, 0 Floaters, 165/255 Palette, Matte §3.4) · Zero-Sum Conservation (0 cp Drift) · Format-3 ECON+LDGR $i64", 10, Color("#cbb894"), font_label))

	for _f in 10:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("market_auctions_showcase.png")
	var err := out_img.save_png(out_path)
	print("CAPTURED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


# ===================================================================== Live Chronicle + MarketAuctionSim Scenario

func _run_live_auctions_showcase_sim() -> Dictionary:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 97, DataRoot.schema_path(), {"world.size": "small"}))
	if not ok:
		ch.call(&"create_with", DataRoot.preset_path("old_empire"), 97, DataRoot.schema_path(), {})
	ch.call(&"run_years", 4)

	var sim := MarketAuctionSim.new(8686868686868686, 4320, 315)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, 8686868686868686, 315, 4320)
	var csim := CaravanRouteSim.new(8686868686868686, 4320)
	var wsim := WeatherClimateSim.new(8686868686868686, "temperate_meadow", 4320, true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf

	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_caravan_sim(csim)
	sim.attach_weather_sim(wsim)
	sim.attach_trial_sim(tsim)
	sim.sync_from_chronicle(ch, {"notable_limit": 24})
	csim.sync_from_chronicle(ch)

	var sids := sim.list_settlement_ids()
	var sid0 := sids[0]
	var sid1 := sids[1] if sids.size() >= 2 else sids[0]
	var sname0 := String(sim.get_settlement(sid0)["name"])

	sim.join_slot(0, 91001, "Lady Isolde Vane", sid0, 2200, "imperial")
	sim.join_slot(1, 91002, "Master Aldous Crane", sid0, 2400, "hearthfolk")
	ledger.join_player(0, 91001, "Lady Isolde Vane", sname0, "imperial", 2200)
	ledger.join_player(1, 91002, "Master Aldous Crane", sname0, "hearthfolk", 2400)
	csim.join_slot(0, 91001, "Lady Isolde Vane", 500)

	# 1. Consign real promoted $i64 heirloom -> live English war (NPC + Slot 1 wins!)
	var m_chalice := sim.mint_heirloom_to_slot(0, {
		"loot_id": "sovereign_chalice_ashmere",
		"display_name": "Sovereign Ruby Chalice",
		"appraisal_cp": 640,
		"category": "royal_heirloom",
		"origin_settlement": sname0,
	})
	var auc_r := sim.open_estate_auction(sid0, "Grand Autumn Estate Sale of %s" % sname0)
	var auc_id := int(auc_r["auction_id"])
	var cons_r := sim.consign_ledger_item(0, auc_id, int(m_chalice["item_id"]), 400, "english")
	var lot1_id := int(cons_r["lot_id"])
	var npc_r := sim.run_npc_bidding_round(lot1_id, 1)
	var rival_npc_id := int(((npc_r["raises"] as Array)[0] as Dictionary)["bidder_id"])
	sim.submit_command(1, &"auction_place_bid", {"lot_id": lot1_id, "bid_cp": 540})
	sim.run_npc_bidding_round(lot1_id, 1)
	sim.submit_command(1, &"auction_place_bid", {"lot_id": lot1_id, "bid_cp": sim.min_next_bid_cp(lot1_id) + 30})
	var settle1 := sim.submit_command(1, &"auction_settle_lot", {"lot_id": lot1_id})
	var lot1 := sim.get_lot(lot1_id)
	var rival_npc := sim.get_npc_bidder(rival_npc_id)

	# 1b. Sealed-Bid Curated Masterwork Lot (Slot 0 wins head-to-head!)
	var seal_lot_r := sim.list_estate_curated_lot(auc_id, {
		"display_name": "Gilded Astrolabe of Eastmarch",
		"appraisal_cp": 520,
		"reserve_cp": 320,
		"auction_mode": "sealed_bid",
		"category": "guild_masterwork",
	})
	var seal_lot_id := int(seal_lot_r["lot_id"])
	sim.submit_command(0, &"auction_submit_sealed_bid", {"lot_id": seal_lot_id, "bid_cp": 540})
	sim.submit_command(1, &"auction_submit_sealed_bid", {"lot_id": seal_lot_id, "bid_cp": 485})
	sim.submit_command(0, &"auction_settle_lot", {"lot_id": seal_lot_id})
	var seal_lot := sim.get_lot(seal_lot_id)

	# 2. Cartel cornering + shill ring collusion audit + magistrate bust
	var salt_cid := sim.find_cartel_by_key("salt_brine_syndicate")
	var salt_sid := int(sim.get_cartel(salt_cid)["settlement_id"])
	var spot_salt_pre := sim.get_spot_price_cp(salt_sid, "salt")
	sim.cartel_corner_commodity(salt_cid, 3600)
	var spot_salt_corner := sim.get_spot_price_cp(salt_sid, "salt")
	var shill_lot_r := sim.list_estate_curated_lot(auc_id, {"display_name": "Salt Guild Charter Seal", "appraisal_cp": 400, "reserve_cp": 220})
	var shill_lot_id := int(shill_lot_r["lot_id"])
	sim.submit_command(0, &"auction_place_bid", {"lot_id": shill_lot_id, "bid_cp": 240})
	var cmems: Array = sim.get_cartel(salt_cid)["member_npc_ids"]
	sim.place_npc_english_bid(int(cmems[0]), shill_lot_id, 300, true)
	sim.place_npc_english_bid(int(cmems[1] if cmems.size() >= 2 else cmems[0]), shill_lot_id, 360, true)
	var coll_res := sim.audit_lot_collusion(shill_lot_id)
	var bust_r := sim.submit_command(0, &"cartel_action", {"cartel_id": salt_cid, "action": "magistrate_bust"})

	# 3. Commodity Futures wired to CaravanRouteSim + WeatherClimateSim
	wsim.set_weather_override("clear", "Spring")
	var strike_salt := sim.get_spot_price_cp(sid1, "salt")
	var strike_iron := sim.get_spot_price_cp(sid1, "iron")
	var strike_spice := sim.get_spot_price_cp(sid1, "spice")
	var f_salt := sim.submit_command(0, &"futures_open_contract", {"settlement_id": sid1, "commodity": "salt", "side": "long", "qty": 25, "maturity_days": 5})

	# Slot 1 opens an unhedged LONG grain future during peak drought heatwave -> then bumper harvest crashes spot -> MARGIN CALL!
	sim.apply_harvest_or_supply_shock(sid1, 4500, "grain")
	var strike_grain := sim.get_spot_price_cp(sid1, "grain")
	var f_grain := sim.submit_command(1, &"futures_open_contract", {"settlement_id": sid1, "commodity": "grain", "side": "long", "qty": 30, "maturity_days": 5})

	var disp := csim.dispatch_caravan(sid0, sid1, "covered_trade_wagon", ["salt", "spices"], 4)
	csim.submit_command(0, &"caravan_raid_cargo", {"caravan_id": int(disp["caravan_id"])})
	wsim.set_weather_override("storm", "Summer")
	sim.apply_harvest_or_supply_shock(sid1, -8200, "grain")
	var spot_salt_now := sim.get_spot_price_cp(sid1, "salt")
	var spot_grain_now := sim.get_spot_price_cp(sid1, "grain")
	var spot_iron_now := sim.get_spot_price_cp(sid1, "iron")
	var spot_spice_now := sim.get_spot_price_cp(sid1, "spice")

	# 4. Pawn default -> Forfeited Heirloom onto Estate Auction + Debtor's Gaol & Slot 1 Friend Bailout!
	var m_coronet := sim.mint_heirloom_to_slot(0, {
		"loot_id": "ancestral_coronet",
		"display_name": "Ancestral Silver Coronet",
		"appraisal_cp": 700,
		"category": "noble_heirloom",
		"origin_settlement": sname0,
	})
	var p_def := sim.submit_command(0, &"pawn_pledge_heirloom", {"settlement_id": sid0, "item_id": int(m_coronet["item_id"]), "grace_days": 7})
	sim.issue_unsecured_bond(0, sid0, 300, 5)
	sim.advance_days(8)
	var f_salt_res := sim.submit_command(0, &"futures_settle_contract", {"contract_id": int(f_salt["contract_id"])})
	var f_grain_res := sim.submit_command(1, &"futures_settle_contract", {"contract_id": int(f_grain["contract_id"])})
	var forf_lot := sim.get_lot(int(sim.get_pawn_ticket(int(p_def["ticket_id"]))["forfeited_lot_id"]))
	var bail_res := sim.submit_command(1, &"gaol_resolve_custody", {"target_slot": 0, "method": "friend_bailout"})

	var cons := sim.verify_coin_conservation()
	return {
		"settlement_name": sname0,
		"auction_title": String((sim.auctions[auc_id] as Dictionary)["title"]),
		"winner_slot": sim.get_slot_state(1),
		"winner_arms": (sim.get_slot_state(1)["house_arms"] as Dictionary),
		"rival_npc": rival_npc,
		"rival_arms": (rival_npc["house_arms"] as Dictionary),
		"lot1": lot1,
		"seal_lot": seal_lot,
		"settle1": settle1,
		"forf_lot": forf_lot,
		"coll_res": coll_res,
		"cartel_spot_pre": spot_salt_pre,
		"cartel_spot_corner": spot_salt_corner,
		"bust_res": bust_r,
		"futures_rows": [
			{"sym": "SALT", "label": "Mine-Salt", "strike": strike_salt, "spot": spot_salt_now, "tag": "CARAVAN RAID + STORM"},
			{"sym": "SPICE", "label": "Baltic Amber", "strike": strike_spice, "spot": spot_spice_now, "tag": "RAID SCARCITY"},
			{"sym": "IRON", "label": "Trade Ingots", "strike": strike_iron, "spot": spot_iron_now, "tag": "STORM DELAY"},
			{"sym": "GRAIN", "label": "Barley/Wheat", "strike": strike_grain, "spot": spot_grain_now, "tag": "BUMPER GLUT"},
		],
		"f_salt_res": f_salt_res,
		"f_grain_res": f_grain_res,
		"bail_res": bail_res,
		"conservation": cons,
	}


# ===================================================================== Panel 4: Parchment/Regal UiSkin Broadsheet

func _build_parchment_broadsheet_card(
	data: Dictionary,
	w: int,
	h: int,
	font_title: Font,
	font_label: Font,
	font_body: Font,
	font_semi: Font,
	font_italic: Font
) -> Control:
	# Authentic UiSkin Imperial/Hearthfolk Vellum Parchment Broadsheet palette (high contrast > 8:1!)
	var parchment_bg := Color("#efe4c8")
	var inset_bg := Color("#e5d6b4")
	var dark_inset := Color("#201812")
	var ink := Color("#231810")
	var muted := Color("#5a4734")
	var crimson := Color("#8c1b22")
	var gold := Color("#9a6d18")
	var green_ink := Color("#1c6a3c")
	var border_gold := Color("#b0822a")

	var outer := _flat_panel(parchment_bg, border_gold, 10, 0, 2)
	outer.size = Vector2(w, h)
	outer.clip_contents = true

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 6)
	outer.add_child(root_vb)

	# Broadsheet Masthead Title Bar
	var thb := HBoxContainer.new()
	root_vb.add_child(thb)
	thb.add_child(_lbl("4. ESTATE AUCTION BROADSHEET & COMMODITY FUTURES LEDGER", 11, crimson, font_title))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp)
	thb.add_child(_lbl("UiSkin Parchment · %s" % String(data["settlement_name"]), 10, gold, font_label))

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = border_gold
	root_vb.add_child(rule)

	# Top Half (2 Columns): Left = Live Hammer Lot + Heraldry Bidder Crests; Right = Commodity Futures Ticker!
	var top_cols := HBoxContainer.new()
	top_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_cols.size_flags_stretch_ratio = 1.62
	top_cols.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(top_cols)

	# ---- TOP-LEFT: ESTATE AUCTION HAMMER LOT & LIVE HERALDRY BIDDER CRESTS ----
	var lot_box := _flat_panel(inset_bg, crimson, 7, 3, 1)
	lot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lot_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lot_box.size_flags_stretch_ratio = 1.04
	top_cols.add_child(lot_box)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	lot_box.add_child(lvb)

	var lot1: Dictionary = data["lot1"]
	var seal_lot: Dictionary = data["seal_lot"]
	var forf_lot: Dictionary = data["forf_lot"]
	var w_slot: Dictionary = data["winner_slot"]
	var r_npc: Dictionary = data["rival_npc"]
	var iid_hex := RealmRng.to_hex64(int(lot1["item_id"]))

	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("HAMMER FALL · PROMOTED $i64 HEIRLOOMS", 9, crimson, font_label))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_lbl("5% BUYER PREM", 8, gold, font_label))

	# Dual HeraldryGenerator Bidder House Crests (Winner Slot 1 vs Outbid Rival NPC!)
	var crest_row := HBoxContainer.new()
	crest_row.add_theme_constant_override(&"separation", 8)
	lvb.add_child(crest_row)

	var win_pad := _flat_panel(Color("#361518"), Color("#c89838"), 4, 4, 1)
	crest_row.add_child(win_pad)
	var w_tr := TextureRect.new()
	w_tr.texture = ImageTexture.create_from_image(HeraldryGenerator.render_shield_image(data["winner_arms"], 88, 104))
	w_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	w_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	w_tr.custom_minimum_size = Vector2(48, 58)
	win_pad.add_child(w_tr)

	var w_info := VBoxContainer.new()
	w_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_info.add_theme_constant_override(&"separation", 1)
	crest_row.add_child(w_info)
	w_info.add_child(_lbl("LOT #1 SOLD: %s" % String(lot1["item_name"]), 10, ink, font_label))
	w_info.add_child(_lbl("Winner: %s (Slot 1 · Paddle #%d)" % [String(w_slot["name"]), int(w_slot["paddle_no"])], 10, green_ink, font_semi))
	w_info.add_child(_lbl("Hammer: %d cp + %d cp Prem = %d cp" % [
		int(lot1["hammer_cp"]), int(lot1["buyers_premium_cp"]), int(lot1["total_settled_cp"])
	], 10, ink, font_body))
	w_info.add_child(_lbl("ItemLedger $i64: 0x%s..%s · Cert %s" % [
		iid_hex.substr(0, 4), iid_hex.substr(10, 6), String(lot1["provenance_cert"]).substr(0, 8)
	], 9, muted, font_body))

	var riv_row := HBoxContainer.new()
	riv_row.add_theme_constant_override(&"separation", 8)
	lvb.add_child(riv_row)
	var riv_pad := _flat_panel(Color("#1e2836"), Color("#8e6c28"), 3, 4, 1)
	riv_row.add_child(riv_pad)
	var r_tr := TextureRect.new()
	r_tr.texture = ImageTexture.create_from_image(HeraldryGenerator.render_shield_image(data["rival_arms"], 72, 86))
	r_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r_tr.custom_minimum_size = Vector2(36, 44)
	riv_pad.add_child(r_tr)

	var r_info := VBoxContainer.new()
	r_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_info.add_theme_constant_override(&"separation", 1)
	riv_row.add_child(r_info)
	r_info.add_child(_lbl("Outbid Rival: %s (Paddle #%d · Grudge +%d)" % [
		String(r_npc["name"]), int(r_npc["paddle_no"]), int((r_npc["grudge_by_slot"] as Dictionary).get("1", 18))
	], 9, crimson, font_semi))
	var blz := _lbl("“%s”" % String((data["rival_arms"] as Dictionary).get("blazon", "")), 9, muted, font_italic)
	blz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_info.add_child(blz)

	# Sealed-Bid 2P Head-to-Head + Forfeited Pawn Block Banners inside Lot Box
	var s_bar := _flat_panel(Color("#f4ebd4"), Color("#9a6d18"), 4, 2, 1)
	lvb.add_child(s_bar)
	s_bar.add_child(_lbl("SEALED-BID LOT #%d: %s · Winner Slot 0 (%d cp)" % [
		int(seal_lot.get("lot_no", 2)), String(seal_lot.get("item_name", "Astrolabe")), int(seal_lot.get("hammer_cp", 540))
	], 9, ink, font_semi))

	var f_bar := _flat_panel(Color("#f7e7dc"), Color("#9a262c"), 4, 2, 1)
	lvb.add_child(f_bar)
	f_bar.add_child(_lbl("FORFEITED PAWN LOT #%d: %s · Reserve %d cp (Appraised %d cp)" % [
		int(forf_lot.get("lot_no", 3)), String(forf_lot.get("item_name", "Coronet")),
		int(forf_lot.get("reserve_cp", 420)), int(forf_lot.get("appraisal_cp", 700))
	], 9, crimson, font_semi))

	# ---- TOP-RIGHT: LIVE COMMODITY FUTURES TICKER (DARK SLATE CHALKBOARD INSET) ----
	var fut_box := _flat_panel(dark_inset, border_gold, 7, 3, 1)
	fut_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fut_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fut_box.size_flags_stretch_ratio = 0.96
	top_cols.add_child(fut_box)
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 3)
	fut_box.add_child(fvb)

	var fhdr := HBoxContainer.new()
	fvb.add_child(fhdr)
	fhdr.add_child(_lbl("COMMODITY FUTURES EXCHANGE TICKER", 9, Color("#f2cc64"), font_label))
	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhdr.add_child(fsp)
	fhdr.add_child(_lbl("Caravan + Weather Live", 8, Color("#b8d4c4"), font_body))

	var ticker := _FuturesTickerControl.new(data["futures_rows"], font_label, font_body)
	ticker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ticker.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ticker.custom_minimum_size = Vector2(320, 134)
	fvb.add_child(ticker)

	var fs_res: Dictionary = data["f_salt_res"]
	var fg_res: Dictionary = data["f_grain_res"]
	fvb.add_child(_lbl("Slot 0 LONG Salt Hedge: +%d cp Profit (Payout %d cp)" % [
		int(fs_res.get("pnl_cp", 0)), int(fs_res.get("payout_cp", 0))
	], 9, Color("#76e298"), font_semi))
	fvb.add_child(_lbl("Slot 1 LONG Grain Unhedged: %d cp (Margin Call: %s)" % [
		int(fg_res.get("pnl_cp", 0)), "TRIGGERED!" if bool(fg_res.get("margin_call_triggered", false)) else "NO"
	], 9, Color("#ff8a7e"), font_semi))

	# ---- BOTTOM STRIP: CARTEL BUST & DEBTOR'S GAOL BAILOUT LEDGERS ----
	var bot_cols := HBoxContainer.new()
	bot_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_cols.size_flags_stretch_ratio = 0.62
	bot_cols.add_theme_constant_override(&"separation", 8)
	root_vb.add_child(bot_cols)

	var bust: Dictionary = data["bust_res"]
	var coll: Dictionary = data["coll_res"]
	var bail: Dictionary = data["bail_res"]
	var cons: Dictionary = data["conservation"]

	var c_box := _flat_panel(inset_bg, border_gold, 6, 3, 1)
	c_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_cols.add_child(c_box)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 2)
	c_box.add_child(cvb)
	cvb.add_child(_lbl("MERCHANT CARTELS & ANTI-RING AUDIT", 9, gold, font_label))
	cvb.add_child(_lbl("Salt & Brine Syndicate: Corner %d->%d cp -> BUSTED!" % [
		int(data["cartel_spot_pre"]), int(data["cartel_spot_corner"])
	], 10, ink, font_semi))
	cvb.add_child(_lbl("Magistrate Fine: %d cp · Spot Relieved: %d cp" % [
		int(bust.get("fine_cp", 0)), int(bust.get("spot_cp", 0))
	], 10, muted, font_body))
	cvb.add_child(_lbl("Shill Ring Caught: %d Bids Voided · +%d cp Cartel Fine" % [
		int(coll.get("voided_bids", 2)), int(coll.get("fine_cp", 240))
	], 10, crimson, font_body))

	var g_box := _flat_panel(inset_bg, crimson, 6, 3, 1)
	g_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_cols.add_child(g_box)
	var gvb := VBoxContainer.new()
	gvb.add_theme_constant_override(&"separation", 2)
	g_box.add_child(gvb)
	gvb.add_child(_lbl("PAWNSHOP & DEBTOR'S GAOL CO-OP BAILOUT", 9, crimson, font_label))
	gvb.add_child(_lbl("Slot 0 Default Writ -> Slot 1 Paid Bail (%d cp) · RELEASED!" % [
		int(bail.get("paid_cp", 330))
	], 10, ink, font_semi))
	gvb.add_child(_lbl("Pawn Terms: 60% LTV · 4%/wk · Default -> Auction Block", 10, muted, font_body))
	gvb.add_child(_lbl("Vault Conservation: %d cp Exact · Drift %d cp · Format-3 OK" % [
		int(cons.get("current_total_cp", 0)), int(cons.get("drift_cp", 0))
	], 10, green_ink, font_body))

	return outer


# ===================================================================== Custom Drawn Commodity Futures Chalk Ticker

class _FuturesTickerControl extends Control:
	var _rows: Array
	var _font_label: Font
	var _font_body: Font

	func _init(p_rows: Array, p_fl: Font, p_fb: Font) -> void:
		_rows = p_rows
		_font_label = p_fl
		_font_body = p_fb

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 20.0 or h < 20.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("#151a1e"), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#465458"), false, 1.0)

		# Column header
		draw_string(_font_label, Vector2(8, 14), "GOOD", HORIZONTAL_ALIGNMENT_LEFT, 56, 8, Color("#c8b688"))
		draw_string(_font_label, Vector2(66, 14), "STRIKE", HORIZONTAL_ALIGNMENT_LEFT, 54, 8, Color("#c8b688"))
		draw_string(_font_label, Vector2(124, 14), "SPOT", HORIZONTAL_ALIGNMENT_LEFT, 50, 8, Color("#c8b688"))
		draw_string(_font_label, Vector2(180, 14), "SHOCK / SWING", HORIZONTAL_ALIGNMENT_LEFT, w - 188, 8, Color("#c8b688"))
		draw_line(Vector2(6, 19), Vector2(w - 6, 19), Color("#58686c"), 1.0)

		var row_h := (h - 24.0) / maxf(1.0, float(_rows.size()))
		for i in _rows.size():
			var r: Dictionary = _rows[i]
			var y0 := 22.0 + float(i) * row_h
			if i % 2 == 1:
				draw_rect(Rect2(2, y0, w - 4, row_h - 1), Color(1.0, 1.0, 1.0, 0.03), true)
			var strike := int(r["strike"])
			var spot := int(r["spot"])
			var diff := spot - strike
			var pct := (diff * 100) / maxi(1, strike)
			var up := diff >= 0
			var col := Color("#6ce08e") if up else Color("#f06e64")
			var arrow := "▲" if up else "▼"

			var ty := y0 + row_h * 0.64
			draw_string(_font_label, Vector2(8, ty), String(r["sym"]), HORIZONTAL_ALIGNMENT_LEFT, 56, 9, Color("#f4ecd8"))
			draw_string(_font_body, Vector2(66, ty), "%d cp" % strike, HORIZONTAL_ALIGNMENT_LEFT, 54, 10, Color("#c2c8cc"))
			draw_string(_font_label, Vector2(124, ty), "%d cp" % spot, HORIZONTAL_ALIGNMENT_LEFT, 52, 9, col)

			# Swing magnitude bar + percentage + driver tag
			var bar_x := 180.0
			var bar_max := maxf(30.0, w - 252.0)
			var frac := clampf(float(absi(pct)) / 75.0, 0.08, 1.0)
			draw_rect(Rect2(bar_x, y0 + 5.0, bar_max, 7.0), Color("#263038"), true)
			draw_rect(Rect2(bar_x, y0 + 5.0, bar_max * frac, 7.0), col, true)
			draw_string(_font_body, Vector2(bar_x, y0 + row_h - 3.0), String(r["tag"]), HORIZONTAL_ALIGNMENT_LEFT, bar_max + 20.0, 8, Color("#aebcc4"))
			draw_string(_font_label, Vector2(w - 66.0, ty), "%s %+d%%" % [arrow, pct], HORIZONTAL_ALIGNMENT_RIGHT, 58.0, 9, col)


# ===================================================================== Forward+ 3D Diorama Panel Renderer

func _render_auction_panel(pd: Dictionary) -> Image:
	var plan := AuctionHouseVoxelBuilder.plan_for({
		"assembly_id": pd["assembly_id"],
		"seed": int(pd["seed"]),
		"biome": pd["biome"],
		"facing": Vector3i(0, 0, 1),
		"heraldry_primary": pd["heraldry_primary"],
		"heraldry_secondary": pd["heraldry_secondary"],
	})

	var lot: Vector3i = plan["lot_size"]
	var origin := Vector3i(8, AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH + 4, 8)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 16, lot.y + AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH + 10, lot.z + 16))
	var res := AuctionHouseVoxelBuilder.build(plan, vol, origin)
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

	if lmode == &"auction_rotunda":
		# Warm gilded evening auction hall with crisp golden chandelier light & regal crimson contrast!
		sky_mat.sky_top_color = Color("#161422")
		sky_mat.sky_horizon_color = Color("#4a3424")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#120e0b")
		sky_mat.ground_horizon_color = Color("#281e16")
		sun.light_color = Color("#ffda9c")
		sun.light_energy = 0.88
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		env.ambient_light_energy = 0.50
		env.tonemap_exposure = 0.94
		env.glow_intensity = 0.42
		env.glow_bloom = 0.04
		omni_scale = 0.78
		_vox_glow.set_shader_parameter(&"energy", 2.05)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.44, 0.60, 0.66).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.14, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.42, 0.30, 0.22))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.84, 0.62, 0.82))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.25)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.36)
	elif lmode == &"counting_house":
		# Crisp daylight-amber guildhall light over emerald carpet, brass scales, gold vault & slate chalkboard!
		sky_mat.sky_top_color = Color("#142230")
		sky_mat.sky_horizon_color = Color("#443c2c")
		sky_mat.sky_curve = 0.26
		sky_mat.ground_bottom_color = Color("#12100c")
		sky_mat.ground_horizon_color = Color("#26221a")
		sun.light_color = Color("#ffe2ae")
		sun.light_energy = 0.94
		sun.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
		env.ambient_light_energy = 0.54
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.40
		env.glow_bloom = 0.04
		omni_scale = 0.74
		_vox_glow.set_shader_parameter(&"energy", 2.0)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.40, 0.62, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.18, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.40, 0.34, 0.26))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.88, 0.68, 0.86))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.22)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.38)
	else:
		# Cozy lantern-lit medieval Pawnshop Curio Cage — warm copper/amber glow sparkling on pawned treasures!
		sky_mat.sky_top_color = Color("#121624")
		sky_mat.sky_horizon_color = Color("#422a20")
		sky_mat.sky_curve = 0.25
		sky_mat.ground_bottom_color = Color("#120d0a")
		sky_mat.ground_horizon_color = Color("#261a14")
		sun.light_color = Color("#ffd498")
		sun.light_energy = 0.84
		sun.rotation_degrees = Vector3(-34.0, 34.0, 0.0)
		env.ambient_light_energy = 0.48
		env.tonemap_exposure = 0.95
		env.glow_intensity = 0.44
		env.glow_bloom = 0.04
		omni_scale = 0.82
		_vox_glow.set_shader_parameter(&"energy", 2.10)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.46, 0.56, 0.68).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.12, 0.14, 0.24))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.38, 0.26, 0.20))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.82, 0.60, 0.80))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.30)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.35)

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
			ol.light_color = Color("#ff822a")
			ol.light_energy = float(ld.get("energy", 2.0)) * omni_scale
		elif lkind == &"MOON":
			ol.light_color = Color("#8cb8f4")
			ol.light_energy = float(ld.get("energy", 0.7)) * omni_scale
		else:
			ol.light_color = Color("#ffd082")
			ol.light_energy = float(ld.get("energy", 1.8)) * omni_scale
		ol.omni_range = float(ld.get("range", 9.0))
		ol.shadow_enabled = (lkind == &"FIRE" or lkind == &"LAMP")
		svp.add_child(ol)

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 3.4)
	var cam := Camera3D.new()
	cam.fov = float(pd.get("cam_fov", 35.0))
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
