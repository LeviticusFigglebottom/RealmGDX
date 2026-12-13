extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Royal Mint, Coinage Debasement,
## Trial of the Pyx, Counterfeiters & Gresham's Law Currency Exchange natively inside `game/economy/mint/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://economy/mint/tests/test_royal_mint_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8383838383838383  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX ROYAL MINT, DEBASEMENT, TRIAL OF THE PYX & GRESHAM'S LAW GATE SUITE ===")

	RoyalMintSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_currencies_mining_bullion_and_fx_arbitrage()
	_gate_g3_debasement_gresham_inflation_and_great_recoinage()
	_gate_g4_mattersim_pyx_cupellation_and_counterfeit_catch()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROYAL MINT & GRESHAM'S LAW GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim(seed_val: int) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	return TrialSim.new(ccd, seed_val)


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Royal Mint Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Royal Mint CommandOps & 4 Mint/Assay/Cambist/Cellar Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalMintSim.MINT_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"mint_strike_coinage", {"currency_id": 1})
	_check(cmds_ok and RoyalMintSim.MINT_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Royal Mint CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [RoyalMintSim.MINT_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in RoyalMintVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = RoyalMintVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := RoyalMintVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], RoyalMintVoxelBuilder.GROUND_PAD_DEPTH)
			var res := RoyalMintVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or float(pa["cloth_metallic"]) != 0.0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := RoyalMintVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], RoyalMintVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := RoyalMintVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], RoyalMintVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := RoyalMintVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-30s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 mint/assay/cambist/cellar builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying baize cloth violation MUST be caught!
	var nc_p := RoyalMintVoxelBuilder.plan_for({"assembly_id": &"trial_of_the_pyx_assay_table", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], RoyalMintVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := RoyalMintVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"brass_assay"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 68, nc_o.z + 88, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 30, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"baize_green"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.40
	var cloth_neg := RoyalMintVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying baize_green Exchequer cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Currencies, MiningFoundrySim Bullion & Cambist FX Arbitrage

func _gate_g2_chronicle_currencies_mining_bullion_and_fx_arbitrage() -> void:
	print("\n[Gate G2] Live Chronicle Multi-Realm Currencies, MiningFoundrySim Crown Silver Bullion, Sterling Minting & FX Arbitrage")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 5, 116, 2880)
	ledger.join_player(0, 93001, "Royal Mintmaster Edmund", "Silverkeep", "imperial", 5000)

	# 1. Smelt real Crown Silver Ingot in live MiningFoundrySim -> feed straight into RoyalMintSim!
	var msim := MiningFoundrySim.new(WORLD_SEED + 3, 2880, 116)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 93001, "Royal Mintmaster Edmund", 4000, "imperial")
	var stk := msim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "deep_seam", "ore_type": "silver_galena",
	}, ledger)
	var claim_id := int(stk["claim_id"])
	msim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": claim_id, "oak_props": 14, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true,
	}, ledger)
	msim.submit_command(0, &"mining_excavate_shift", {"claim_id": claim_id, "tons_requested": 10})
	msim.submit_command(0, &"mining_stamp_ore", {"claim_id": claim_id, "ore_type": "silver_galena", "raw_tons": 8})
	var sm_ag := msim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": claim_id, "product_kind": "crown_silver_ingot", "ore_units": 4, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)
	var mining_bul_id := int(sm_ag.get("bullion_id", 0))

	var sim := RoyalMintSim.new(WORLD_SEED, 2880, 116)
	sim.attach_mining_sim(msim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)
	var cids := sim.list_currency_ids()
	sim.join_slot(0, 93001, "Royal Mintmaster Edmund", 4000, "imperial")

	_check(bool(b_res["ok"]) and cids.size() >= 3 and bool(sm_ag.get("ok", false)) and mining_bul_id > RealmRng.MAX_JSON_SAFE_INT,
		"G2.1: Live Chronicle anchored %d sovereign currencies & MiningFoundrySim smelted Crown Silver bullion" % cids.size(),
		"currencies=%d mining_bullion=0x%s" % [cids.size(), RealmRng.to_hex64(mining_bul_id).substr(0, 10)])

	# 2. Import live MiningFoundrySim Crown Silver into Royal Mint & reject duplicate double-import!
	var imp_ok := sim.import_mining_bullion(0, msim, mining_bul_id)
	var imp_dup := sim.import_mining_bullion(0, msim, mining_bul_id)
	_check(bool(imp_ok["ok"]) and int(imp_ok["bars_added"]) == 3 and (not bool(imp_dup["ok"])) \
			and String(imp_dup.get("error", "")) == "bullion_already_imported_to_mint",
		"G2.2: Crown Silver bullion transferred from live MiningFoundrySim into Mint vault (duplicate import cleanly rejected)",
		"bars=%d purity=%d bp" % [int(imp_ok["bullion_bars_stock"]), int(imp_ok["assay_purity_bp"])])

	# 3. Strike pure 9250 bp Imperial Silver Crowns + mint promoted $i64 Royal Coining Die -> 0 cp conservation drift!
	var c0_id := cids[0]
	var c2_id := cids[2]
	var st_res := sim.submit_command(0, &"mint_strike_coinage", {
		"currency_id": c0_id,
		"bullion_bars": 4,
		"target_fineness_bp": RoyalMintSim.STERLING_FINENESS_BP,
		"mint_die_heirloom": true,
	}, ledger)
	var die_iid := int(st_res.get("die_ledger_item_id", 0))
	var die_item: ItemModel = ledger.get_item(0, die_iid)
	var acct1 := sim.verify_accounting_balance()

	_check(bool(st_res["ok"]) and int(st_res["coins_struck"]) == 400 and int(st_res["seigniorage_cp"]) > 0 \
			and int(st_res["pyx_samples_sealed"]) >= 4 and die_iid > RealmRng.MAX_JSON_SAFE_INT \
			and die_item != null and die_item.promoted and bool(acct1["ok"]) and int(acct1["drift_cp"]) == 0,
		"G2.3: Sterling 9250 bp Silver Crowns struck, Pyx samples sealed, $i64 Royal Coining Die minted & 0 cp seigniorage drift",
		"coins=%d seign=%d cp die=0x%s drift=%d" % [
			int(st_res["coins_struck"]), int(st_res["seigniorage_cp"]),
			RealmRng.to_hex64(die_iid).substr(0, 10), int(acct1["drift_cp"])])

	# 4. Cambist FX Exchange & Profitable Cross-Realm Arbitrage across Debasement -> Great Recoinage (0 cp drift!)
	sim.submit_command(0, &"mint_debase_or_recoin", {"currency_id": c2_id, "action": "debase", "new_fineness_bp": 5400})
	var fx_buy := sim.submit_command(0, &"cambist_exchange", {
		"from_currency_id": c0_id, "to_currency_id": c2_id, "amount_cp": 800, "use_counterfeit": false,
	}, ledger)
	var bought_units := int(fx_buy.get("foreign_units_delta", 0))
	# Great Recoinage restores c2_id to sterling par -> Slot 0 repatriates held foreign currency at real FX profit!
	sim.submit_command(0, &"mint_debase_or_recoin", {"currency_id": c2_id, "action": "great_recoinage", "new_fineness_bp": 9000}, ledger)
	var fx_sell := sim.submit_command(0, &"cambist_exchange", {
		"from_currency_id": c2_id, "to_currency_id": c0_id, "amount_cp": bought_units, "use_counterfeit": false,
	}, ledger)
	var acct2 := sim.verify_accounting_balance()

	_check(bool(fx_buy["ok"]) and bool(fx_sell["ok"]) and bought_units > 1000 \
			and int(fx_sell["realized_profit_cp"]) > 300 and bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G2.4: Cambist FX exchange executes profitable cross-realm arbitrage (+%d cp) with 0 cp conservation drift" % int(fx_sell["realized_profit_cp"]),
		"bought=%d units cp_out=%d pnl=+%d cp drift=%d" % [
			bought_units, int(fx_sell["cp_out"]), int(fx_sell["realized_profit_cp"]), int(acct2["drift_cp"])])

	_digest_parts.append(["g2_mint_fx", RealmRng.to_hex64(die_iid), int(st_res["seigniorage_cp"]), int(fx_sell["realized_profit_cp"])])


# ===================================================================== Gate G3: Debasement, Gresham's Law, Live Market Inflation & Great Recoinage

func _gate_g3_debasement_gresham_inflation_and_great_recoinage() -> void:
	print("\n[Gate G3] Coinage Debasement (9250->5500 bp), Gresham's Law Hoarding, Live M8EconomySiege + MarketAuctionSim Inflation & Great Recoinage")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)

	# Wire LIVE M8EconomySiege (seeded from Chronicle!) & LIVE MarketAuctionSim (bound to Chronicle!)
	var wsil := WorldSilhouettes.new(127)
	wsil.seed_from_chronicle(ch)
	var m8 := M8EconomySiege.new(wsil, 127)
	m8.attach_notice_feed(nf)

	var auc := MarketAuctionSim.new(WORLD_SEED + 17, 2880, 116)
	auc.attach_m8_economy(m8)
	auc.attach_notice_feed(nf)
	auc.sync_from_chronicle(ch)

	var sim := RoyalMintSim.new(WORLD_SEED + 19, 2880, 116)
	sim.attach_m8_economy(m8)
	sim.attach_market_auction(auc)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94001, "Chancellor Godfrey", 5000, "imperial")

	var c0_id := sim.list_currency_ids()[0]
	var c0_before := sim.get_currency(c0_id)
	var cap_sid := int(c0_before["capital_settlement_id"])
	var crown_before := sim.crown_treasury_cp
	var auc_spot_before := auc.get_spot_price_cp(cap_sid, "grain")
	var m8_snap_before := m8.compute_market_snapshot(cap_sid)
	var m8_grain_before := float(m8_snap_before.get("effective_grain_price", 1.0))

	# 1. Debase Imperial Silver Crown 9250 -> 5500 bp!
	var deb := sim.submit_command(0, &"mint_debase_or_recoin", {
		"currency_id": c0_id, "action": "debase", "new_fineness_bp": 5500,
	})
	var c0_deb := sim.get_currency(c0_id)
	var auc_spot_deb := auc.get_spot_price_cp(cap_sid, "grain")
	var m8_snap_deb := m8.compute_market_snapshot(cap_sid)
	var m8_grain_deb := float(m8_snap_deb.get("effective_grain_price", 1.0))
	var crown_gain := sim.crown_treasury_cp - crown_before

	_check(bool(deb["ok"]) and crown_gain > 0 and crown_gain == int(deb["crown_windfall_cp"]) \
			and int(c0_deb["fineness_bp"]) == 5500 and int(c0_deb["good_coin_hoarded_bp"]) >= 7500 \
			and int(c0_deb["bad_coin_circulation_bp"]) >= 7500 and int(c0_deb["bad_coin_supply"]) > 0 \
			and int(c0_deb["good_coin_supply"]) < int(c0_before["good_coin_supply"]),
		"G3.1: Debasement (9250->5500 bp) yields +%d cp Crown windfall & triggers Gresham's Law (good coin hoarded, bad coin floods!)" % crown_gain,
		"hoarded=%d bp bad_circ=%d bp good=%d->%d" % [
			int(c0_deb["good_coin_hoarded_bp"]), int(c0_deb["bad_coin_circulation_bp"]),
			int(c0_before["good_coin_supply"]), int(c0_deb["good_coin_supply"])])

	_check(int(c0_deb["price_index_bp"]) >= 15500 and int(c0_deb["fx_rate_bp"]) <= 6200 \
			and auc_spot_deb > auc_spot_before and m8_grain_deb > m8_grain_before * 1.45,
		"G3.2: Debasement surges domestic price_index >= +55%%, crashes FX <= -38%% & inflates live MarketAuctionSim + M8EconomySiege",
		"price_idx=%d bp fx=%d bp auc_grain=%d->%d cp m8_grain=%.2f->%.2f" % [
			int(c0_deb["price_index_bp"]), int(c0_deb["fx_rate_bp"]),
			auc_spot_before, auc_spot_deb, m8_grain_before, m8_grain_deb])

	# 2. Costly Great Recoinage Reform restores statutory 9250 bp fineness, unhoards sterling, calms inflation & rebounds FX!
	var rec := sim.submit_command(0, &"mint_debase_or_recoin", {
		"currency_id": c0_id, "action": "great_recoinage", "new_fineness_bp": 9250,
	})
	var c0_rec := sim.get_currency(c0_id)
	var auc_spot_rec := auc.get_spot_price_cp(cap_sid, "grain")
	var m8_snap_rec := m8.compute_market_snapshot(cap_sid)
	var m8_grain_rec := float(m8_snap_rec.get("effective_grain_price", 1.0))
	var acct_g3 := sim.verify_accounting_balance()

	_check(bool(rec["ok"]) and int(rec["recoinage_cost_cp"]) >= 500 and int(c0_rec["fineness_bp"]) == 9250 \
			and (not bool(c0_rec["debased"])) and int(c0_rec["bad_coin_circulation_bp"]) == 0 \
			and int(c0_rec["good_coin_hoarded_bp"]) <= 1000 and int(c0_rec["price_index_bp"]) == 10000 \
			and int(c0_rec["fx_rate_bp"]) == 10000 and auc_spot_rec == auc_spot_before \
			and absf(m8_grain_rec - m8_grain_before) < 0.08 and bool(acct_g3["ok"]),
		"G3.3: Costly Great Recoinage restores 9250 bp parity, melts bad coin, rebounds FX to 10000 bp & relieves live market inflation",
		"cost=%d cp melted=%d auc_grain=%d cp m8_grain=%.2f drift=%d" % [
			int(rec["recoinage_cost_cp"]), int(rec["bad_coins_melted"]),
			auc_spot_rec, m8_grain_rec, int(acct_g3["drift_cp"])])

	# 3. Negative Controls: cannot Great-Recoin an already-par currency or debase upward!
	var nc_par := sim.submit_command(0, &"mint_debase_or_recoin", {"currency_id": c0_id, "action": "great_recoinage", "new_fineness_bp": 9250})
	var nc_up := sim.submit_command(0, &"mint_debase_or_recoin", {"currency_id": c0_id, "action": "debase", "new_fineness_bp": 9500})
	_check((not bool(nc_par["ok"])) and String(nc_par.get("error", "")) == "currency_already_at_statutory_standard" \
			and (not bool(nc_up["ok"])) and String(nc_up.get("error", "")) == "debase_fineness_must_drop_below_current",
		"G3.4 NegControl: redundant Great Recoinage at parity & upward debasement cleanly rejected",
		"par_err=%s up_err=%s" % [String(nc_par.get("error", "")), String(nc_up.get("error", ""))])

	_digest_parts.append([
		"g3_gresham", crown_gain, int(c0_deb["price_index_bp"]), int(c0_deb["fx_rate_bp"]),
		auc_spot_deb, auc_spot_rec, sim.gresham_history.size(),
	])


# ===================================================================== Gate G4: Live C++ MatterSim Trial of the Pyx (>= 980°C) & Counterfeit Catch

func _gate_g4_mattersim_pyx_cupellation_and_counterfeit_catch() -> void:
	print("\n[Gate G4] Live C++ MatterSim Trial of the Pyx (>= 980°C Cupellation vs Cold Reject) & Cambist Touchstone Counterfeit Catch")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 29)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 116, 4320)
	ledger.join_player(0, 95001, "Master Assayor Thomas", "Silverkeep", "imperial", 4500)
	ledger.join_player(1, 95002, "Clipper & Forger Hugo", "Marchfort", "clanfolk", 2500)

	var sim := RoyalMintSim.new(WORLD_SEED + 33, 4320, 116)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 95001, "Master Assayor Thomas", 4500, "imperial")
	sim.join_slot(1, 95002, "Clipper & Forger Hugo", 2500, "clanfolk")

	var cids := sim.list_currency_ids()
	var c0_id := cids[0]
	var c1_id := cids[1]

	# Slot 0 strikes honest 9250 bp crowns sealing Pyx chest
	sim.submit_command(0, &"mint_strike_coinage", {
		"currency_id": c0_id, "bullion_bars": 3, "target_fineness_bp": 9250, "mint_die_heirloom": false,
	}, ledger)

	# 1. Negative Control: Cold/unstoked cupellation furnace (< 900°C) MUST be cleanly rejected!
	var pyx_cold := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0_id, "furnace_stoked": false, "charcoal_units": 2, "mint_bullion_bar": true,
	}, ledger, tsim)
	_check((not bool(pyx_cold["ok"])) and String(pyx_cold.get("error", "")) == "cupel_furnace_too_cold" \
			and int(pyx_cold.get("peak_temp_dc", 99999)) < RoyalMintSim.CUPEL_COLD_CEILING_DC,
		"G4.1 NegControl: Cold cupellation furnace (< 900°C) rejected cleanly by live C++ MatterSim",
		"error=%s peak=%d.%d°C" % [
			String(pyx_cold.get("error", "")), int(pyx_cold.get("peak_temp_dc", 0)) / 10, absi(int(pyx_cold.get("peak_temp_dc", 0)) % 10)])

	# 2. Stoked >= 980°C live C++ MatterSim bone-ash cupellation on Sterling Pyx -> pyx_passed + AAA credit + $i64 Assayed Bullion Bar!
	var pyx_ok := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0_id, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": true,
	}, ledger, tsim)
	var bar_iid := int(pyx_ok.get("bar_ledger_item_id", 0))
	var bar_item: ItemModel = ledger.get_item(0, bar_iid)
	var probe_ok: Dictionary = pyx_ok.get("matter_probe", {})
	var cup_dc := int(probe_ok.get("cupel_temp_dc", 0))

	_check(bool(pyx_ok["ok"]) and String(pyx_ok["verdict"]) == "pyx_passed" \
			and cup_dc >= RoyalMintSim.CUPEL_MIN_TEMP_DC and int(pyx_ok["deviation_bp"]) <= RoyalMintSim.PYX_REMEDY_TOLERANCE_BP \
			and String(pyx_ok["credit_rating"]) == "AAA" and bar_iid > RealmRng.MAX_JSON_SAFE_INT \
			and bar_item != null and bar_item.promoted,
		"G4.2: Live C++ MatterSim >= 980°C cupellation passes sterling Pyx -> AAA Credit & promoted $i64 Assayed Bullion Bar",
		"cupel=%d.%d°C measured=%d bp bar=0x%s" % [
			cup_dc / 10, absi(cup_dc % 10), int(pyx_ok["measured_fineness_bp"]), RealmRng.to_hex64(bar_iid).substr(0, 10)])

	# 3. Debased Pyx Assay -> catches short fineness -> pyx_failed_master_indicted + TrialSim indictment + NoticeFeed scandal!
	sim.submit_command(1, &"mint_debase_or_recoin", {"currency_id": c1_id, "action": "debase", "new_fineness_bp": 5800})
	var pyx_fail := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c1_id, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": true,
	}, ledger, tsim)
	var t_st1_after_pyx := tsim.get_slot_status(1)
	var t_st0_after_pyx := tsim.get_slot_status(0)
	var has_pyx_scandal := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("EXCHEQUER PYX SCANDAL"):
			has_pyx_scandal = true

	_check(bool(pyx_fail["ok"]) and String(pyx_fail["verdict"]) == "pyx_failed_debased" \
			and bool(pyx_fail["pyx_failed_master_indicted"]) and int(pyx_fail["indicted_slot"]) == 1 \
			and int(pyx_fail["deviation_bp"]) > 3000 and String(pyx_fail["credit_rating"]) == "C_DEBASED" \
			and int(t_st1_after_pyx["active_crime_count"]) >= 1 and bool(t_st1_after_pyx["wanted"]) \
			and int(t_st0_after_pyx["active_crime_count"]) == 0 and has_pyx_scandal,
		"G4.3: Live MatterSim cupellation catches debased Pyx -> pyx_failed_master_indicted on Slot 1 (TrialSim + NoticeFeed; Slot 0 clean!)",
		"measured=%d bp dev=%d bp indicted_slot=%d" % [
			int(pyx_fail["measured_fineness_bp"]), int(pyx_fail["deviation_bp"]), int(pyx_fail["indicted_slot"])])

	# 4. Slot 1 clips silver edges & casts lead-core counterfeits -> caught at Cambist's Booth on Touchstone & Hydrostatic Balance!
	var clip_res := sim.submit_command(1, &"mint_illicit_coining", {
		"currency_id": c0_id, "method": "clip_edges", "coin_count": 10,
	})
	var fake_res := sim.submit_command(1, &"mint_illicit_coining", {
		"currency_id": c0_id, "method": "lead_core_counterfeit", "coin_count": 12,
	})
	var bust_res := sim.submit_command(1, &"cambist_exchange", {
		"from_currency_id": c0_id, "to_currency_id": c1_id, "amount_cp": 200, "use_counterfeit": true,
	}, ledger, tsim)
	var s1_after_bust := sim.get_slot_state(1)
	var t_st1_final := tsim.get_slot_status(1)
	var has_treason_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("HIGH-TREASON COINING WARRANT"):
			has_treason_toast = true

	_check(bool(clip_res["ok"]) and int(clip_res["shaved_silver_mg"]) > 0 and bool(fake_res["ok"]) \
			and (not bool(bust_res["ok"])) and String(bust_res.get("error", "")) == "counterfeit_detected" \
			and int(bust_res["measured_streak_bp"]) == 1400 and int(bust_res["measured_sg_x100"]) == RoyalMintSim.LEAD_CORE_SG_X100 \
			and int(bust_res["seized_coins"]) == 22 and int(s1_after_bust["counterfeit_coin_stock"]) == 0 \
			and int(s1_after_bust["clipped_coin_stock"]) == 0 and int(s1_after_bust["clipped_silver_mg"]) == 0 \
			and int(t_st1_final["active_crime_count"]) >= 2 and bool(t_st1_final["wanted"]) and has_treason_toast,
		"G4.4: Cambist touchstone & hydrostatic balance catches clipped/lead-core counterfeits -> counterfeit_detected + High-Treason Warrant",
		"streak=%d bp sg=%.2f seized=%d fine=%d cp crimes=%d" % [
			int(bust_res["measured_streak_bp"]), float(int(bust_res["measured_sg_x100"])) / 100.0,
			int(bust_res["seized_coins"]), int(bust_res["fine_cp"]), int(t_st1_final["active_crime_count"])])

	# 5. Negative Controls: empty Pyx chest & passing counterfeits with zero illicit coin stock cleanly rejected!
	var nc_empty_pyx := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0_id, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": false,
	}, ledger, tsim)
	var nc_no_fake := sim.submit_command(0, &"cambist_exchange", {
		"from_currency_id": c0_id, "to_currency_id": c1_id, "amount_cp": 100, "use_counterfeit": true,
	}, ledger, tsim)
	_check((not bool(nc_empty_pyx["ok"])) and String(nc_empty_pyx.get("error", "")) == "pyx_chest_empty" \
			and (not bool(nc_no_fake["ok"])) and String(nc_no_fake.get("error", "")) == "no_counterfeit_or_clipped_coins_to_pass",
		"G4.5 NegControl: empty Pyx chest assay & counterfeit tender with 0 illicit coins cleanly rejected",
		"pyx_err=%s fake_err=%s" % [String(nc_empty_pyx.get("error", "")), String(nc_no_fake.get("error", ""))])

	_digest_parts.append([
		"g4_pyx_counterfeit", cup_dc, int(pyx_ok["measured_fineness_bp"]), RealmRng.to_hex64(bar_iid),
		int(pyx_fail["measured_fineness_bp"]), int(bust_res["seized_coins"]),
	])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Honest Royal Mintmaster vs Slot 1 Debaser & Counterfeiter — ZERO Bleed)")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 41)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 117, 5760)
	ledger.join_player(0, 96001, "Royal Master of the Mint Eleanor", "Silverkeep", "imperial", 5000)
	ledger.join_player(1, 96002, "Counterfeiter & Debaser Malcor", "Marchfort", "clanfolk", 2400)

	var sim := RoyalMintSim.new(WORLD_SEED + 47, 5760, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Royal Master of the Mint Eleanor", 5000, "imperial")
	sim.join_slot(1, 96002, "Counterfeiter & Debaser Malcor", 2400, "clanfolk")

	var cids := sim.list_currency_ids()
	var c0_id := cids[0]  # Slot 0's Imperial Silver Crown
	var c1_id := cids[1]  # Slot 1's rival Sovereign Gold Florin

	# Slot 0 strikes 9250 bp Imperial Silver Crowns, passes 1060°C Trial of the Pyx, mints $i64 Bullion Bar & Royal Coining Die!
	var s0_st := sim.submit_command(0, &"mint_strike_coinage", {
		"currency_id": c0_id, "bullion_bars": 4, "target_fineness_bp": 9250, "mint_die_heirloom": true,
	}, ledger)
	var s0_pyx := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": c0_id, "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": true,
	}, ledger, tsim)

	var s0_snap_before := sim.get_slot_state(0)
	var c0_snap_before := sim.get_currency(c0_id)
	var nf0_before := nf.get_toasts(0).size()

	# Slot 1 debases Rival Realm Currency c1_id (triggering Gresham's Law + inflation on c1_id ONLY!)
	# AND strikes lead-core counterfeits -> caught at Cambist's Booth -> High-Treason Warrant!
	sim.submit_command(1, &"mint_debase_or_recoin", {"currency_id": c1_id, "action": "debase", "new_fineness_bp": 5400})
	sim.submit_command(1, &"mint_illicit_coining", {"currency_id": c1_id, "method": "lead_core_counterfeit", "coin_count": 15})
	var s1_bust := sim.submit_command(1, &"cambist_exchange", {
		"from_currency_id": c1_id, "to_currency_id": c0_id, "amount_cp": 250, "use_counterfeit": true,
	}, ledger, tsim)

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var c0_after := sim.get_currency(c0_id)
	var c1_after := sim.get_currency(c1_id)
	var t0 := tsim.get_slot_status(0)
	var t1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	_check(bool(s0_st["ok"]) and bool(s0_pyx["pyx_passed"]) \
			and int(s0_after["coin_cp"]) == int(s0_snap_before["coin_cp"]) \
			and int(s0_after["pyx_indictments"]) == 0 and (not bool(s0_after["wanted_for_coining"])) \
			and int(s0_after["treason_fines_paid_cp"]) == 0 and int(t0["active_crime_count"]) == 0 \
			and (not bool(t0["wanted"])) and nf.get_toasts(0).size() == nf0_before \
			and int(c0_after["price_index_bp"]) == int(c0_snap_before["price_index_bp"]) \
			and String(c0_after["credit_rating"]) == "AAA",
		"G5.1: Slot 0 Honest Royal Mintmaster stays AAA, untouched & unblamed (0 inflation/bounty/notice bleed from Slot 1!)",
		"s0_coin=%d s0_crimes=%d c0_price=%d bp c0_credit=%s" % [
			int(s0_after["coin_cp"]), int(t0["active_crime_count"]), int(c0_after["price_index_bp"]), String(c0_after["credit_rating"])])

	_check((not bool(s1_bust["ok"])) and String(s1_bust.get("error", "")) == "counterfeit_detected" \
			and bool(s1_after["wanted_for_coining"]) and int(s1_after["counterfeit_busted_count"]) == 1 \
			and bool(t1["wanted"]) and int(t1["active_crime_count"]) >= 1 \
			and int(c1_after["price_index_bp"]) >= 16500 and int(c1_after["fx_rate_bp"]) <= 6000 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Slot 1 Counterfeiter/Debaser isolated with High-Treason Warrant & Rival Realm Gresham crash (0 cp drift)",
		"s1_wanted=%s s1_crimes=%d c1_price=%d bp c1_fx=%d bp drift=%d" % [
			str(t1["wanted"]), int(t1["active_crime_count"]), int(c1_after["price_index_bp"]),
			int(c1_after["fx_rate_bp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_2p_isolation", int(s0_after["coin_cp"]), int(s1_after["coin_cp"]), int(c0_after["price_index_bp"]), int(c1_after["price_index_bp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import + Format-3 .rlmsav + Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 71)
	var ledger := ItemLedger.new(null, WORLD_SEED + 73, 118, 7200)
	ledger.join_player(0, 97001, "Mintmaster Astrid", "Silverkeep", "imperial", 5500)
	ledger.join_player(1, 97002, "Forger Ulric", "Marchfort", "clanfolk", 2200)

	var sim := RoyalMintSim.new(WORLD_SEED + 79, 7200, 118)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 97001, "Mintmaster Astrid", 5500, "imperial")
	sim.join_slot(1, 97002, "Forger Ulric", 2200, "clanfolk")

	var cids := sim.list_currency_ids()
	var st_r := sim.submit_command(0, &"mint_strike_coinage", {
		"currency_id": cids[0], "bullion_bars": 4, "target_fineness_bp": 9250, "mint_die_heirloom": true,
	}, ledger)
	var px_r := sim.submit_command(0, &"mint_trial_of_the_pyx", {
		"currency_id": cids[0], "furnace_stoked": true, "charcoal_units": 6, "mint_bullion_bar": true,
	}, ledger, tsim)
	sim.submit_command(1, &"mint_debase_or_recoin", {"currency_id": cids[1], "action": "debase", "new_fineness_bp": 5500})
	sim.submit_command(1, &"mint_illicit_coining", {"currency_id": cids[1], "method": "lead_core_counterfeit", "coin_count": 8})
	sim.submit_command(1, &"cambist_exchange", {
		"from_currency_id": cids[1], "to_currency_id": cids[0], "amount_cp": 150, "use_counterfeit": true,
	}, ledger, tsim)

	var orig_hash := sim.state_hash()
	var die_id := int(st_r["die_id"])
	var die_iid := int(st_r["die_ledger_item_id"])
	var bar_id := int(px_r["bar_id"])
	var bar_iid := int(px_r["bar_ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := RoyalMintSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.coining_dies.has(die_id) and sim_json.assayed_bullion_bars.has(bar_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_mint_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_mint_test.rlmsav")
	if tmp_path == "realmgdx_royal_mint_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_mint_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 73, 118, 7200)
	var unp := RoyalMintSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalMintSim = unp.get("sim", null)
	var die_rt: ItemModel = restored_ledger.get_item(0, die_iid)
	var bar_rt: ItemModel = restored_ledger.get_item(0, bar_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalMintSim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalMintSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and die_rt != null and die_rt.item_id == die_iid and die_rt.promoted \
		and bar_rt != null and bar_rt.item_id == bar_iid and bar_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/economy/mint/**!
	var files := _list_gd_files("res://economy/mint")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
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

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(die_iid),
		RealmRng.to_hex64(bar_iid),
	])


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
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
