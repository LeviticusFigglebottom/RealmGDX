extends SceneTree
## Integrated Headless Gate Suite for Grand Estate Auctions, Merchant Cartels, Commodity Futures,
## Pawnshops & Debtor's Gaol (`game/travel/auctions/`).
##
## Run TWICE after `--import` for 100% PASS and bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/auctions/tests/test_market_auctions_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8686868686868686  # > 2^52, exercises lossless $i64

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX GRAND ESTATE AUCTIONS, CARTELS, FUTURES, PAWNSHOPS & DEBTOR'S GAOL GATE SUITE ===")

	MarketAuctionSim.ensure_commands_registered()

	_gate_g1_commands_and_16_auction_dioramas()
	_gate_g2_chronicle_item_ledger_2p_bidding_and_conservation()
	_gate_g3_merchant_cartels_collusion_audit_and_bust()
	_gate_g4_commodity_futures_caravan_weather_siege_hedging()
	_gate_g5_pawnshops_forfeiture_to_auction_and_debtors_gaol()
	_gate_g6_format3_save_econ_ldgr_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== AUCTIONS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 97) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if not ok:
		ok = bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {}))
	if ok:
		ch.call(&"run_years", 4)
	return ch


# ===================================================================== Gate G1: 9 CommandOps & 4x4=16 Dioramas

func _gate_g1_commands_and_16_auction_dioramas() -> void:
	print("\n[Gate G1] 9 Slot-Scoped CommandOps & 4 Auction/Banking/Pawn/Gaol Dioramas x 4 Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in MarketAuctionSim.AUCTION_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"auction_place_bid", {"lot_id": 12345})
	_check(cmds_ok and MarketAuctionSim.AUCTION_COMMANDS.size() == 9 and bad_args != "",
		"G1.1: All 9 slot-scoped Auction/Cartel/Futures/Pawn/Gaol CommandOps registered & schema enforced",
		"ops=%d missing_arg_err=%s" % [MarketAuctionSim.AUCTION_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var total_floaters := 0
	var total_overflow := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_all_ok := true

	for i in AuctionHouseVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = AuctionHouseVoxelBuilder.ALL_ASSEMBLIES[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := AuctionHouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH)
			var res := AuctionHouseVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			total_floaters += int(flt["floating"])
			total_overflow += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or absf(float(pa["cloth_metallic"])) > 0.0001:
				cloth_all_ok = false
			var hp: Dictionary = res.get("heraldry_primary", {})
			var hs: Dictionary = res.get("heraldry_secondary", {})
			if not bool(HeraldryGenerator.validate_arms(hp)["rule_of_tincture_ok"]) \
					or not bool(HeraldryGenerator.validate_arms(hs)["rule_of_tincture_ok"]):
				heraldry_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical hash
		var p_a := AuctionHouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := AuctionHouseVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := AuctionHouseVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1 4-way %-30s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and total_floaters == 0 and total_overflow == 0 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 builds pass 0 floaters, 0 overflow, palette < 255, matte cloth §3.4 & live Heraldry banners",
		"builds=%d flt=%d ovf=%d max_pal=%d/255 matte_cloth=%s heraldry_rot=%s" % [
			total_builds, total_floaters, total_overflow, max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying velvet cloth MUST be caught!
	var nc_p := AuctionHouseVoxelBuilder.plan_for({"assembly_id": &"grand_auction_rotunda", "seed": 7199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], AuctionHouseVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := AuctionHouseVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"dstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 60, nc_o.y + 70, nc_o.z + 82, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.65
	var cloth_neg := AuctionHouseVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet cloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, ItemLedger, 2P War & Conservation

func _gate_g2_chronicle_item_ledger_2p_bidding_and_conservation() -> void:
	print("\n[Gate G2] Live Chronicle, Real Promoted $i64 ItemLedger Lots, 2P + NPC Bidding War & Zero-Sum Conservation")
	var ch := _make_live_chronicle(97)
	var sim := MarketAuctionSim.new(WORLD_SEED, 2880, 315)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 315, 2880)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)

	var sync_r := sim.sync_from_chronicle(ch, {"notable_limit": 24})
	var sids := sim.list_settlement_ids()
	var nids := sim.list_npc_bidder_ids()
	var rot_ok := true
	for i in mini(4, nids.size()):
		var nb := sim.get_npc_bidder(nids[i])
		var arms: Dictionary = nb.get("house_arms", {})
		if not bool(HeraldryGenerator.validate_arms(arms)["rule_of_tincture_ok"]) or String(arms.get("blazon", "")) == "":
			rot_ok = false
	_check(bool(sync_r["ok"]) and sim.chronicle_bound and int(sync_r["settlements_loaded"]) >= 2 \
			and int(sync_r["npc_bidders_loaded"]) >= 4 and int(sync_r["cartels_seeded"]) == 4 and rot_ok,
		"G2.1: Live C++ Chronicle anchored with settlements, 4 cartels & Rule-of-Tincture Heraldry NPC bidders",
		"setls=%d npcs=%d cartels=%d rot=%s" % [
			int(sync_r["settlements_loaded"]), int(sync_r["npc_bidders_loaded"]), int(sync_r["cartels_seeded"]), str(rot_ok)])

	var sid0 := sids[0]
	var sname0 := String(sim.get_settlement(sid0)["name"])
	sim.join_slot(0, 91001, "Lady Isolde Vane", sid0, 2200, "imperial")
	sim.join_slot(1, 91002, "Master Aldous Crane", sid0, 2200, "hearthfolk")
	ledger.join_player(0, 91001, "Lady Isolde Vane", sname0, "imperial", 2200)
	ledger.join_player(1, 91002, "Master Aldous Crane", sname0, "hearthfolk", 2200)

	# Mint real promoted `$i64` heirloom into Slot 0's ItemLedger & consign it onto the Grand Estate Auction!
	var minted := sim.mint_heirloom_to_slot(0, {
		"loot_id": "sovereign_chalice_of_ashmere",
		"display_name": "Sovereign Ruby Chalice of Ashmere",
		"appraisal_cp": 640,
		"category": "royal_heirloom",
		"origin_settlement": sname0,
	})
	var iid := int(minted["item_id"])
	var auc_r := sim.open_estate_auction(sid0, "Autumn Grand Estate Sale")
	var auc_id := int(auc_r["auction_id"])
	var cons_r := sim.consign_ledger_item(0, auc_id, iid, 400, "english")
	var lot_id := int(cons_r["lot_id"])
	_check(bool(minted["ok"]) and iid > RealmRng.MAX_JSON_SAFE_INT and bool(minted["promoted"]) \
			and bool(cons_r["ok"]) and ledger.get_item(0, iid) == null and sim.auction_item_escrow.has(iid),
		"G2.2: Real promoted $i64 ItemLedger heirloom consigned cleanly to Estate Auction escrow with appraisal cert",
		"item_i64=0x%s cert=%s" % [RealmRng.to_hex64(iid), String((cons_r["lot"] as Dictionary)["provenance_cert"])])

	# Competitive English Bidding War: NPC opens -> Slot 1 outbids NPC (grudge!) -> Slot 0 consignor self-bid rejected!
	# -> NPC counterbids -> Slot 1 wins on hammer fall + 500 bp buyer's premium + real ItemLedger provenance transfer!
	var npc_r1 := sim.run_npc_bidding_round(lot_id, 1)
	var first_npc_id := int(((npc_r1["raises"] as Array)[0] as Dictionary)["bidder_id"])
	var npc_purse_locked := int(sim.get_npc_bidder(first_npc_id)["purse_cp"])
	var self_bid_rej := sim.submit_command(0, &"auction_place_bid", {"lot_id": lot_id, "bid_cp": 500})
	var low_bid_rej := sim.submit_command(1, &"auction_place_bid", {"lot_id": lot_id, "bid_cp": 405})

	var s1_bid1 := sim.submit_command(1, &"auction_place_bid", {"lot_id": lot_id, "bid_cp": 480})
	var npc_after_outbid := sim.get_npc_bidder(first_npc_id)
	var npc_refunded := int(npc_after_outbid["purse_cp"]) > npc_purse_locked and int(npc_after_outbid["escrow_locked_cp"]) == 0
	var npc_grudge := int((npc_after_outbid["grudge_by_slot"] as Dictionary).get("1", 0))

	var npc_r2 := sim.run_npc_bidding_round(lot_id, 1)
	var s1_win_bid := sim.submit_command(1, &"auction_place_bid", {"lot_id": lot_id, "bid_cp": sim.min_next_bid_cp(lot_id) + 40})
	var hammer_cp := int(s1_win_bid["bid_cp"])
	var expected_prem := (hammer_cp * MarketAuctionSim.BUYERS_PREMIUM_BPS + 5000) / 10000
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var treas_before := sim.auction_house_treasury_cp

	var settle_r := sim.submit_command(1, &"auction_settle_lot", {"lot_id": lot_id})
	var transferred_item: ItemModel = ledger.get_item(1, iid)
	var has_traded_hist := false
	if transferred_item != null:
		for ev: Dictionary in transferred_item.history:
			if String(ev.get("kind", "")) == "traded" and String(ev.get("details", "")).contains("Won at"):
				has_traded_hist = true

	_check((not bool(self_bid_rej["ok"])) and (not bool(low_bid_rej["ok"])) \
			and bool(s1_bid1["ok"]) and npc_refunded and npc_grudge > 0 and int(npc_r2["raises_count"]) >= 1 \
			and bool(settle_r["ok"]) and int(settle_r["buyers_premium_cp"]) == expected_prem \
			and int(sim.get_slot_state(0)["coin_cp"]) == s0_coin_before + hammer_cp \
			and sim.auction_house_treasury_cp == treas_before + expected_prem \
			and transferred_item != null and transferred_item.owner_of_record == 91002 and has_traded_hist,
		"G2.3: English 2P+NPC war: outbid refund, NPC grudge, 500 bp buyer's premium & real ItemLedger provenance transfer",
		"hammer=%dcp prem=%dcp grudge=%d owner=%d" % [hammer_cp, expected_prem, npc_grudge, transferred_item.owner_of_record if transferred_item != null else 0])

	# Head-to-head Slot 0 vs Slot 1 Sealed-Bid Estate Auction!
	var curated_r := sim.list_estate_curated_lot(auc_id, {
		"display_name": "Gilded Astrolabe of the East March",
		"appraisal_cp": 520,
		"reserve_cp": 320,
		"auction_mode": "sealed_bid",
		"category": "guild_masterwork",
	})
	var sealed_lot_id := int(curated_r["lot_id"])
	var sealed_iid := int((curated_r["lot"] as Dictionary)["item_id"])
	var s1_before_seal := int(sim.get_slot_state(1)["coin_cp"])
	var sb0 := sim.submit_command(0, &"auction_submit_sealed_bid", {"lot_id": sealed_lot_id, "bid_cp": 560})
	var sb1 := sim.submit_command(1, &"auction_submit_sealed_bid", {"lot_id": sealed_lot_id, "bid_cp": 490})
	var dup_rej := sim.submit_command(0, &"auction_submit_sealed_bid", {"lot_id": sealed_lot_id, "bid_cp": 600})
	var sb_settle := sim.submit_command(0, &"auction_settle_lot", {"lot_id": sealed_lot_id})
	var s1_refunded_seal := int(sim.get_slot_state(1)["coin_cp"]) == s1_before_seal and int(sim.get_slot_state(1)["escrow_locked_cp"]) == 0
	var s0_won_item: ItemModel = ledger.get_item(0, sealed_iid)

	_check(bool(sb0["ok"]) and bool(sb1["ok"]) and (not bool(dup_rej["ok"])) \
			and bool(sb_settle["ok"]) and int(sb_settle["winner_slot"]) == 0 and int(sb_settle["hammer_cp"]) == 560 \
			and s1_refunded_seal and s0_won_item != null and s0_won_item.promoted,
		"G2.4: Sealed-Bid 2P head-to-head auction: Slot 0 wins, Slot 1 refunded cleanly, promoted $i64 transferred",
		"winner=Slot0 hammer=560cp s1_refund=%s" % str(s1_refunded_seal))

	var cons_chk := sim.verify_coin_conservation()
	_check(bool(cons_chk["ok"]) and int(cons_chk["drift_cp"]) == 0 and int(cons_chk["escrow_vault_cp"]) == 0,
		"G2.5: Exact zero-sum copper-penny conservation verified across all vaults & purses",
		"minted=%d current=%d drift=%dcp" % [int(cons_chk["total_minted_cp"]), int(cons_chk["current_total_cp"]), int(cons_chk["drift_cp"])])

	_digest_parts.append(["g2_auctions", sim.state_hash(), int(cons_chk["current_total_cp"]), RealmRng.to_hex64(iid)])


# ===================================================================== Gate G3: Merchant Cartels & Collusion Audit

func _gate_g3_merchant_cartels_collusion_audit_and_bust() -> void:
	print("\n[Gate G3] Merchant Cartel Cornering, Bidding Ring Collusion Detection & Magistrate Bust")
	var ch := _make_live_chronicle(97)
	var sim := MarketAuctionSim.new(WORLD_SEED + 31, 4320, 315)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch, {"notable_limit": 24})

	var sids := sim.list_settlement_ids()
	sim.join_slot(0, 92001, "Factor Rowan", sids[0], 1500, "hearthfolk")
	sim.join_slot(1, 92002, "Syndic Bram", sids[0], 1500, "imperial")

	# 1. Salt & Brine Syndicate corners salt (+3500 bp) -> spot spikes + NoticeFeed event.PriceShock!
	var salt_cid := sim.find_cartel_by_key("salt_brine_syndicate")
	var salt_c := sim.get_cartel(salt_cid)
	var salt_sid := int(salt_c["settlement_id"])
	var spot_before := sim.get_spot_price_cp(salt_sid, "salt")
	var corner_r := sim.cartel_corner_commodity(salt_cid, 3600)
	var spot_cornered := sim.get_spot_price_cp(salt_sid, "salt")
	var s0_notices: Array = nf.get_toasts(0)
	s0_notices.append_array(nf.get_notice_board(0, salt_sid))
	s0_notices.append_array(nf.pop_arrival_digest(0, salt_sid))
	var shock_seen := false
	for nt_v in s0_notices:
		var nt: Dictionary = nt_v
		if String(nt.get("text", "")).contains("Salt & Brine Syndicate"):
			shock_seen = true
	_check(bool(corner_r["ok"]) and spot_cornered > spot_before and shock_seen,
		"G3.1: Salt & Brine Syndicate corners salt (+3600 bp) -> spot spikes & NoticeFeed scarcity alert emitted",
		"spot=%d->%dcp notice=%s" % [spot_before, spot_cornered, str(shock_seen)])

	# 2. Shill / Cartel Bidding Ring Collusion Audit on an English Auction Lot!
	var auc_r := sim.open_estate_auction(salt_sid, "Salt Exchange Estate Block")
	var lot_r := sim.list_estate_curated_lot(int(auc_r["auction_id"]), {
		"display_name": "Gilded Salt Cellar of Highmarch",
		"appraisal_cp": 500,
		"reserve_cp": 250,
		"auction_mode": "english",
	})
	var lot_id := int(lot_r["lot_id"])
	sim.submit_command(0, &"auction_place_bid", {"lot_id": lot_id, "bid_cp": 280})
	var members: Array = salt_c["member_npc_ids"]
	var m1 := int(members[0])
	var m2 := int(members[1]) if members.size() >= 2 else m1
	# Two cartel ring members ratchet bids artificially back-to-back!
	sim.place_npc_english_bid(m1, lot_id, 340, true)
	sim.place_npc_english_bid(m2, lot_id, 420, true)
	var mag_before := sim.magistrate_treasury_cp
	var audit_r := sim.audit_lot_collusion(lot_id)
	var lot_post := sim.get_lot(lot_id)
	_check(bool(audit_r["ok"]) and bool(audit_r["collusion_detected"]) and int(audit_r["voided_bids"]) == 2 \
			and int(audit_r["fine_cp"]) > 0 and sim.magistrate_treasury_cp == mag_before + int(audit_r["fine_cp"]) \
			and int(lot_post["high_bid_cp"]) == 280 and int(lot_post["high_bidder_slot"]) == 0,
		"G3.2: Anti-ring collusion audit detects cartel shill pumping, voids bids to honest Slot 0 & fines cartel",
		"voided=%d fine=%dcp restored_bid=%dcp" % [int(audit_r["voided_bids"]), int(audit_r["fine_cp"]), int(lot_post["high_bid_cp"])])

	# 3. Join cartel (Slot 1), Undercut via rival import (Slot 0) -> slashes markup, then Magistrate Bust (Slot 0) -> 0 markup + fine!
	var join_r := sim.submit_command(1, &"cartel_action", {"cartel_id": salt_cid, "action": "join"})
	var under_r := sim.submit_command(0, &"cartel_action", {"cartel_id": salt_cid, "action": "undercut"})
	var spot_after_undercut := sim.get_spot_price_cp(salt_sid, "salt")
	var bust_r := sim.submit_command(0, &"cartel_action", {"cartel_id": salt_cid, "action": "magistrate_bust"})
	var spot_after_bust := sim.get_spot_price_cp(salt_sid, "salt")
	var cons_chk := sim.verify_coin_conservation()

	_check(bool(join_r["ok"]) and bool(under_r["ok"]) and int(under_r["markup_after_bp"]) < 3600 \
			and spot_after_undercut < spot_cornered and bool(bust_r["ok"]) and int(bust_r["fine_cp"]) > 0 \
			and int(bust_r["markup_after_bp"]) == 0 and spot_after_bust == spot_before and bool(cons_chk["ok"]),
		"G3.3: Cartel join, rival undercut & Magistrate bust relieve spot price back to baseline with 0 cp drift",
		"spot=%d->%d->%d->%dcp fine=%dcp" % [spot_before, spot_cornered, spot_after_undercut, spot_after_bust, int(bust_r["fine_cp"])])

	_digest_parts.append(["g3_cartels", sim.state_hash(), int(audit_r["fine_cp"]), int(bust_r["fine_cp"])])


# ===================================================================== Gate G4: Commodity Futures + Caravan + Weather + Siege

func _gate_g4_commodity_futures_caravan_weather_siege_hedging() -> void:
	print("\n[Gate G4] Commodity Futures Hedging Wired to Live CaravanRouteSim, M8EconomySiege & WeatherClimateSim")
	var ch := _make_live_chronicle(97)
	var sim := MarketAuctionSim.new(WORLD_SEED + 47, 5760, 315)
	var nf := NoticeFeed.new(true)
	var csim := CaravanRouteSim.new(WORLD_SEED + 47, 5760)
	var wsim := WeatherClimateSim.new(WORLD_SEED + 47, "temperate_meadow", 5760, true)
	var wsil := WorldSilhouettes.new(97)
	var m8 := M8EconomySiege.new(wsil, 97)
	sim.attach_notice_feed(nf)
	sim.attach_caravan_sim(csim)
	sim.attach_weather_sim(wsim)
	sim.attach_m8_economy(m8)

	sim.sync_from_chronicle(ch, {"notable_limit": 16})
	csim.sync_from_chronicle(ch)
	var sids := sim.list_settlement_ids()
	var orig_sid := sids[0]
	var dest_sid := sids[1] if sids.size() >= 2 else sids[0]

	sim.join_slot(0, 93001, "Hedger Corin", dest_sid, 2000, "hearthfolk")
	sim.join_slot(1, 93002, "Speculator Orla", dest_sid, 2000, "imperial")
	csim.join_slot(0, 93001, "Hedger Corin", 500)

	# Baseline calm quote before supply shock
	wsim.set_weather_override("clear", "Spring")
	var base_salt_cp := sim.get_spot_price_cp(dest_sid, "salt")
	var base_grain_cp := sim.get_spot_price_cp(dest_sid, "grain")

	# Slot 0 buys a LONG salt futures contract (qty=25, maturity=5d) to hedge against caravan raid + storm!
	var open_long := sim.submit_command(0, &"futures_open_contract", {
		"settlement_id": dest_sid, "commodity": "salt", "side": "long", "qty": 25, "maturity_days": 5
	})
	var long_cid := int(open_long["contract_id"])
	var early_rej := sim.submit_command(0, &"futures_settle_contract", {"contract_id": long_cid})

	# Trigger REAL CaravanRouteSim bandit raid destroying an inbound salt caravan + WeatherClimateSim storm!
	var disp := csim.dispatch_caravan(orig_sid, dest_sid, "covered_trade_wagon", ["salt", "grain"], 4)
	var car_id := int(disp["caravan_id"])
	var car: Dictionary = csim.get_caravan(car_id)
	var route_nodes: Array = car["route_nodes"]
	if route_nodes.size() >= 2:
		csim.set_road_conditions(int(route_nodes[0]), int(route_nodes[1]), 5, "clear", false, 0, "bandit_ambush")
	# Force caravan raid loss via live CaravanRouteSim command (player/bandit raid spikes destination salt price!)
	var raid_r := csim.submit_command(0, &"caravan_raid_cargo", {"caravan_id": car_id})
	wsim.set_weather_override("storm", "Summer")
	# Also trigger siege state in M8EconomySiege on dest_sid to verify triple coupling!
	m8.fortifications[dest_sid] = {"settlement_id": dest_sid, "has_walls": true, "under_siege": true, "wall_breached": false}

	var shocked_quote := sim.get_spot_quote(dest_sid, "salt")
	var shocked_salt_cp := int(shocked_quote["spot_cp"])
	_check(bool(raid_r["ok"]) and int(shocked_quote["caravan_delta_bps"]) > 0 \
			and int(shocked_quote["weather_delta_bps"]) > 0 and int(shocked_quote["siege_delta_bps"]) > 0 \
			and shocked_salt_cp > base_salt_cp,
		"G4.1: Live CaravanRouteSim raid + WeatherClimateSim storm + M8EconomySiege siege spike spot price",
		"salt=%d->%dcp (car=%+dbp wx=%+dbp siege=%+dbp)" % [
			base_salt_cp, shocked_salt_cp, int(shocked_quote["caravan_delta_bps"]),
			int(shocked_quote["weather_delta_bps"]), int(shocked_quote["siege_delta_bps"])])

	# Advance 5 days to maturity -> Slot 0 settles LONG salt hedge for big clearinghouse profit!
	sim.advance_days(5)
	var s0_before_settle := int(sim.get_slot_state(0)["coin_cp"])
	var settle_long := sim.submit_command(0, &"futures_settle_contract", {"contract_id": long_cid})
	_check((not bool(early_rej["ok"])) and bool(settle_long["ok"]) and int(settle_long["pnl_cp"]) > 0 \
			and int(settle_long["payout_cp"]) > int((open_long["contract"] as Dictionary)["margin_posted_cp"]) \
			and int(sim.get_slot_state(0)["coin_cp"]) == s0_before_settle + int(settle_long["payout_cp"]),
		"G4.2: Long commodity futures hedge profits on caravan raid/storm/siege shock & pays out from clearinghouse",
		"strike=%dcp spot=%dcp pnl=+%dcp payout=%dcp" % [
			int(settle_long["strike_cp"]), int(settle_long["spot_cp"]), int(settle_long["pnl_cp"]), int(settle_long["payout_cp"])])

	# Now test bumper harvest crash: Slot 1 opens an unhedged LONG grain contract at elevated crisis price (qty=40),
	# while Slot 0 opens a SHORT grain contract (qty=20) — then siege lifts, skies clear & bumper harvest hits!
	var open_s1_long := sim.submit_command(1, &"futures_open_contract", {
		"settlement_id": dest_sid, "commodity": "grain", "side": "long", "qty": 40, "maturity_days": 4
	})
	var open_s0_short := sim.submit_command(0, &"futures_open_contract", {
		"settlement_id": dest_sid, "commodity": "grain", "side": "short", "qty": 20, "maturity_days": 4
	})
	m8.fortifications[dest_sid]["under_siege"] = false
	wsim.set_weather_override("clear", "Autumn")
	sim.apply_harvest_or_supply_shock(dest_sid, -4200, "grain")
	sim.advance_days(4)

	var settle_s1 := sim.submit_command(1, &"futures_settle_contract", {"contract_id": int(open_s1_long["contract_id"])})
	var settle_s0 := sim.submit_command(0, &"futures_settle_contract", {"contract_id": int(open_s0_short["contract_id"])})
	var cons_chk := sim.verify_coin_conservation()

	_check(bool(settle_s1["ok"]) and int(settle_s1["pnl_cp"]) < 0 and bool(settle_s1["margin_call_triggered"]) \
			and bool(settle_s0["ok"]) and int(settle_s0["pnl_cp"]) > 0 and bool(cons_chk["ok"]),
		"G4.3: Bumper harvest drop triggers Slot 1 Long MARGIN CALL while Slot 0 Short profits (0 cp drift)",
		"s1_pnl=%dcp mc=%s s0_short_pnl=+%dcp grain_base=%dcp" % [
			int(settle_s1["pnl_cp"]), str(settle_s1["margin_call_triggered"]), int(settle_s0["pnl_cp"]), base_grain_cp])

	_digest_parts.append(["g4_futures", sim.state_hash(), int(settle_long["pnl_cp"]), int(settle_s1["pnl_cp"])])


# ===================================================================== Gate G5: Pawnshops, Forfeiture-to-Auction & Debtor's Gaol

func _gate_g5_pawnshops_forfeiture_to_auction_and_debtors_gaol() -> void:
	print("\n[Gate G5] Pawnshop 60% LTV Loans, Clean Redemption, Default -> Estate Auction & Debtor's Gaol + 2P Bailout")
	var ch := _make_live_chronicle(97)
	var sim := MarketAuctionSim.new(WORLD_SEED + 61, 7200, 315)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 61, 315, 7200)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 97)
	tsim.notice_feed = nf
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.sync_from_chronicle(ch, {"notable_limit": 16})

	var sid0 := sim.list_settlement_ids()[0]
	var sname0 := String(sim.get_settlement(sid0)["name"])
	sim.join_slot(0, 94001, "Debtor Hal", sid0, 350, "hearthfolk")
	sim.join_slot(1, 94002, "Patroness Maren", sid0, 1800, "imperial")
	ledger.join_player(0, 94001, "Debtor Hal", sname0, "hearthfolk", 350)
	ledger.join_player(1, 94002, "Patroness Maren", sname0, "imperial", 1800)

	# 1. Slot 1 clean pawn -> 6000 bp LTV advance -> redeem before grace expiry -> exact $i64 heirloom returns!
	var m1 := sim.mint_heirloom_to_slot(1, {
		"loot_id": "gilded_lute_of_solis",
		"display_name": "Gilded Rose-Wood Lute of Solis",
		"appraisal_cp": 500,
		"category": "heirloom_instrument",
		"origin_settlement": sname0,
	})
	var iid1 := int(m1["item_id"])
	var s1_pre := int(sim.get_slot_state(1)["coin_cp"])
	var p1 := sim.submit_command(1, &"pawn_pledge_heirloom", {"settlement_id": sid0, "item_id": iid1, "grace_days": 14})
	var tid1 := int(p1["ticket_id"])
	var wrong_slot_rej := sim.submit_command(0, &"pawn_redeem_ticket", {"ticket_id": tid1})
	sim.advance_days(6)
	var red1 := sim.submit_command(1, &"pawn_redeem_ticket", {"ticket_id": tid1})
	var returned_lute: ItemModel = ledger.get_item(1, iid1)
	_check(bool(p1["ok"]) and int(p1["advance_cp"]) == 300 and (not bool(wrong_slot_rej["ok"])) \
			and bool(red1["ok"]) and int(red1["interest_cp"]) == 12 and bool(red1["returned_to_ledger"]) \
			and returned_lute != null and int(sim.get_slot_state(1)["coin_cp"]) == s1_pre - 12,
		"G5.1: Slot 1 pawns $i64 heirloom at 6000 bp LTV (300 cp), redeems before grace (400 bp/wk = 12 cp) & recovers item",
		"advance=300cp interest=12cp item_recovered=%s" % str(returned_lute != null))

	# 2. Slot 0 pawns $i64 heirloom -> defaults past grace -> AUTOMATICALLY FORFEITS ONTO ESTATE AUCTION BLOCK!
	var m0 := sim.mint_heirloom_to_slot(0, {
		"loot_id": "ancestral_coronet_of_thorne",
		"display_name": "Ancestral Silver Coronet of Thorne",
		"appraisal_cp": 700,
		"category": "noble_heirloom",
		"origin_settlement": sname0,
	})
	var iid0 := int(m0["item_id"])
	var p0 := sim.submit_command(0, &"pawn_pledge_heirloom", {"settlement_id": sid0, "item_id": iid0, "grace_days": 7})
	var tid0 := int(p0["ticket_id"])
	var adv_def := sim.advance_days(9)
	var t0_post := sim.get_pawn_ticket(tid0)
	var forf_lot_id := int(t0_post["forfeited_lot_id"])
	var forf_lot := sim.get_lot(forf_lot_id)

	# Verify Slot 1 can actually bid on and win Slot 0's forfeited pawn heirloom right on the Estate Auction block!
	var bid_forf := sim.submit_command(1, &"auction_place_bid", {"lot_id": forf_lot_id, "bid_cp": sim.min_next_bid_cp(forf_lot_id) + 50})
	var settle_forf := sim.submit_command(1, &"auction_settle_lot", {"lot_id": forf_lot_id})
	var coronet_won: ItemModel = ledger.get_item(1, iid0)

	_check(bool(p0["ok"]) and String(t0_post["status"]) == "forfeited" and forf_lot_id != 0 \
			and String(forf_lot["origin_kind"]) == "forfeited_pawn" and int(forf_lot["item_id"]) == iid0 \
			and bool(bid_forf["ok"]) and bool(settle_forf["ok"]) and coronet_won != null and coronet_won.owner_of_record == 94002,
		"G5.2: Defaulted pawn heirloom automatically forfeited onto Estate Auction block & won by Slot 1 in ItemLedger",
		"forfeited_lots=%d hammer=%dcp new_owner=%d" % [(adv_def["created_auction_lots"] as Array).size(), int(settle_forf["hammer_cp"]), coronet_won.owner_of_record if coronet_won != null else 0])

	# 3. Unsecured bond default -> Debtor's Gaol writ (TrialSim + NoticeFeed) -> imprisoned Slot 0 blocked from bidding
	#    -> Co-op Slot 1 pays Slot 0's bail (`friend_bailout`) -> Slot 0 freed & exact zero-sum coin conservation!
	var bond_r := sim.issue_unsecured_bond(0, sid0, 300, 5)
	var adv_gaol := sim.advance_days(7)
	var s0_jailed := sim.get_slot_state(0)
	# Negative control: jailed Slot 0 MUST be blocked from placing auction bids!
	var dummy_auc := sim.open_estate_auction(sid0, "Gaol Block Test Sale")
	var dummy_lot := sim.list_estate_curated_lot(int(dummy_auc["auction_id"]), {"display_name": "Gilded Signet Ring", "appraisal_cp": 200, "reserve_cp": 120})
	var jailed_bid_rej := sim.submit_command(0, &"auction_place_bid", {"lot_id": int(dummy_lot["lot_id"]), "bid_cp": 140})

	var s1_before_bail := int(sim.get_slot_state(1)["coin_cp"])
	var gaol_debt := int(s0_jailed["gaol_debt_cp"])
	var bailout_r := sim.submit_command(1, &"gaol_resolve_custody", {"target_slot": 0, "method": "friend_bailout"})
	var s0_freed := sim.get_slot_state(0)
	var s1_after_bail := sim.get_slot_state(1)
	var t_status := tsim.get_slot_status(0)
	var s0_gaol_board: Array = nf.get_notice_board(0, sid0)
	var has_gaol_notice := false
	var has_pardon_notice := false
	for bn_v in s0_gaol_board:
		var bn: Dictionary = bn_v
		var txt := String(bn.get("text", ""))
		if txt.contains("Debtor's Gaol"):
			has_gaol_notice = true
		if txt.contains("freed from Debtor's Gaol"):
			has_pardon_notice = true
	var cons_chk := sim.verify_coin_conservation()

	_check(bool(bond_r["ok"]) and not (adv_gaol["new_gaol_writs"] as Array).is_empty() \
			and bool(s0_jailed["in_debtors_gaol"]) and int(t_status["bounty_cp"]) >= gaol_debt \
			and (not bool(jailed_bid_rej["ok"])) and String(jailed_bid_rej["error"]) == "blocked_in_debtors_gaol" \
			and bool(bailout_r["ok"]) and bool(bailout_r["released"]) and (not bool(s0_freed["in_debtors_gaol"])) \
			and int(s1_after_bail["coin_cp"]) == s1_before_bail - gaol_debt and int(s1_after_bail["bailouts_funded"]) == 1 \
			and has_gaol_notice and has_pardon_notice and bool(cons_chk["ok"]),
		"G5.3: Unsecured debt default commits Slot 0 to Debtor's Gaol (TrialSim+NoticeFeed) & Slot 1 friend bailout frees Slot 0",
		"debt=%dcp trial_bounty=%dcp notices=%s/%s drift=%dcp" % [gaol_debt, int(t_status["bounty_cp"]), str(has_gaol_notice), str(has_pardon_notice), int(cons_chk["drift_cp"])])

	_digest_parts.append(["g5_pawn_gaol", sim.state_hash(), RealmRng.to_hex64(iid0), gaol_debt])


# ===================================================================== Gate G6: Format-3 .rlmsav (ECON+LDGR) & Static Hygiene

func _gate_g6_format3_save_econ_ldgr_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, Format-3 .rlmsav (ECON+LDGR), Corrupt Rejection & Static Hygiene")
	var ch := _make_live_chronicle(97)
	var sim := MarketAuctionSim.new(WORLD_SEED + 73, 8640, 316)
	var ledger := ItemLedger.new(null, WORLD_SEED + 73, 316, 8640)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch, {"notable_limit": 16})
	var sid0 := sim.list_settlement_ids()[0]
	var sname0 := String(sim.get_settlement(sid0)["name"])
	sim.join_slot(0, 95001, "Baroness Evelyn", sid0, 1500, "imperial")
	sim.join_slot(1, 95002, "Factor Tomas", sid0, 1500, "hearthfolk")
	ledger.join_player(0, 95001, "Baroness Evelyn", sname0, "imperial", 1500)
	ledger.join_player(1, 95002, "Factor Tomas", sname0, "hearthfolk", 1500)

	var m := sim.mint_heirloom_to_slot(0, {
		"loot_id": "imperial_scepter_relic",
		"display_name": "Imperial Amber Scepter",
		"appraisal_cp": 800,
		"origin_settlement": sname0,
	})
	var iid := int(m["item_id"])
	var p_res := sim.submit_command(0, &"pawn_pledge_heirloom", {"settlement_id": sid0, "item_id": iid})
	var f_res := sim.submit_command(1, &"futures_open_contract", {
		"settlement_id": sid0, "commodity": "iron", "side": "long", "qty": 15, "maturity_days": 6
	})

	# 1. export_state_dict() / import_state_dict() lossless round-trip + tampered checksum rejection!
	var snap := sim.export_state_dict(true)
	var sim_imp := MarketAuctionSim.new(1, 0, 1)
	var imp_ok := sim_imp.import_state_dict(snap, true)
	var bad_snap := snap.duplicate(true)
	bad_snap["pawn_vault_cp"] = int(bad_snap["pawn_vault_cp"]) + 999
	var imp_bad := MarketAuctionSim.new(1, 0, 1).import_state_dict(bad_snap, true)
	_check(bool(imp_ok["ok"]) and sim_imp.state_hash() == sim.state_hash() \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G6.1: Lossless export_state_dict() / import_state_dict() + tampered checksum rejected",
		"hash=%s tamper=%s" % [sim_imp.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. SaveGame Format-3 .rlmsav binary envelope (KNOB + PSLT + LDGR + ECON + END_) round-trip on disk!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://test_market_auctions_f3.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 73, 316, 8640)
	var unp := MarketAuctionSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: MarketAuctionSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := MarketAuctionSim.unpack_format3_envelope(bad_magic)
	var r_bc := MarketAuctionSim.unpack_format3_envelope(bad_crc)

	var by_tag: Dictionary = unp.get("chunks_by_tag", {})
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and by_tag.has("ECON") and by_tag.has("LDGR") and bool(unp["ledger_restored"]) \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.pawn_tickets.has(int(p_res["ticket_id"])) \
		and sim_rt.futures_contracts.has(int(f_res["contract_id"])) \
		and sim_rt.pawn_item_escrow.has(iid) \
		and bool(sim_rt.verify_coin_conservation()["ok"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))

	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav (ECON+LDGR) lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s ECON+LDGR=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), str(by_tag.has("ECON") and by_tag.has("LDGR")),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL files in game/travel/auctions/**
	var files := _list_gd_files("res://travel/auctions")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_" + "player\\s*\\(|Engine\\.get_singleton\\(&?\"Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var code_part := lines[li].split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_save", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(iid)])


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 8))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var cur := q[head]
		head += 1
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
