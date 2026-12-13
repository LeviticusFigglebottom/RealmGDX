extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Plague Epidemics, Quarantine Lazarettos,
## Barber-Surgeons, Herbal Antidotes & City Sanitation natively inside `game/people/medicine/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://people/medicine/tests/test_plague_medicine_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 6464646464646464  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX PLAGUE EPIDEMICS, QUARANTINE LAZARETTOS, SURGEONS & SANITATION GATE SUITE ===")

	PlagueMedicineSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_sir_spread_and_weather()
	_gate_g3_sanitation_and_quarantine_cordon()
	_gate_g4_herbs_mattersim_triage_and_charlatan()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== PLAGUE & MEDICINE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 109) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_bound_sim(ch: Object, seed_offset: int = 0) -> Dictionary:
	var csim := CaravanRouteSim.new(WORLD_SEED + seed_offset, 2880)
	csim.sync_from_chronicle(ch)
	var msim := MaritimeShippingSim.new(WORLD_SEED + seed_offset + 1, 2880)
	msim.sync_from_chronicle(ch)
	var sim := PlagueMedicineSim.new(WORLD_SEED + seed_offset, 2880, 108)
	var bres := sim.bind_trade_network(ch, csim, msim)
	return {"sim": sim, "caravan": csim, "maritime": msim, "bind": bres}


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Medicine CommandOps & 4 Medical/Sanitation Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in PlagueMedicineSim.MEDICINE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"medicine_compound_theriac", {"town_id": 1})
	_check(cmds_ok and PlagueMedicineSim.MEDICINE_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Medicine CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [PlagueMedicineSim.MEDICINE_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in PlagueMedicineVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = PlagueMedicineVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := PlagueMedicineVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH)
			var res := PlagueMedicineVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := PlagueMedicineVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := PlagueMedicineVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := PlagueMedicineVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-32s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 medical/sanitation diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying quarantine pennant violation MUST be caught!
	var nc_p := PlagueMedicineVoxelBuilder.plan_for({"assembly_id": &"quarantine_lazaretto_gate", "seed": 6199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], PlagueMedicineVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := PlagueMedicineVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 20, nc_o.y + 68, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var flag_id := int((bad_pal.groups[&"quarantine_yellow"] as Array)[0])
	(bad_entries[flag_id] as Array)[1] = 0.60
	var cloth_neg := PlagueMedicineVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying quarantine_yellow pennant violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Trade Graph, Fixed-Point SIR & Weather Scaling

func _gate_g2_chronicle_sir_spread_and_weather() -> void:
	print("\n[Gate G2] Live Chronicle Caravan/Maritime Graph, Fixed-Point SIR Conservation & WeatherClimateSim Scaling")
	var ch := _make_live_chronicle(109)
	var env := _make_bound_sim(ch, 10)
	var sim: PlagueMedicineSim = env["sim"]
	var bres: Dictionary = env["bind"]

	var tids := sim.list_town_ids()
	_check(bool(bres["ok"]) and tids.size() >= 3 and int(bres["caravan_links"]) > 0 and int(bres["maritime_links"]) > 0 \
			and bool(sim.network_meta["chronicle_bound"]) and bool(sim.network_meta["caravan_bound"]) and bool(sim.network_meta["maritime_bound"]),
		"G2.1: Live Chronicle + CaravanRouteSim + MaritimeShippingSim trade network bound cleanly",
		"towns=%d caravan_links=%d maritime_links=%d" % [tids.size(), int(bres["caravan_links"]), int(bres["maritime_links"])])

	# Test ALL 4 canonical maladies across towns & verify exact S + I + R + D == initial_pop on EVERY day!
	var all_4_ok := true
	var total_snaps := 0
	for mi in PlagueMedicineSim.MALADY_ORDER.size():
		var mid := PlagueMedicineSim.MALADY_ORDER[mi]
		var m_env := _make_bound_sim(ch, 20 + mi * 3)
		var msim: PlagueMedicineSim = m_env["sim"]
		var mtids := msim.list_town_ids()
		msim.seed_outbreak(mtids[0], mid, 28)
		var sres := msim.step_epidemic_days(12)
		var cons := msim.audit_population_conservation()
		total_snaps += int(cons["snapshots_checked"])
		var t0 := msim.get_town(mtids[0])
		if not bool(sres["ok"]) or not bool(cons["ok"]) or int(t0["recovered"]) + int(t0["dead"]) <= 0:
			all_4_ok = false
		_digest_parts.append(["g2_malady_%s" % mid, int(t0["susceptible"]), int(t0["infected"]), int(t0["recovered"]), int(t0["dead"])])

	_check(all_4_ok and total_snaps >= 120,
		"G2.2: All 4 medieval maladies (red_flux, marsh_ague, sweating_sickness, crimson_plague) satisfy exact S+I+R+D==pop every day",
		"maladies=4/4 snapshots_verified=%d drift=0" % total_snaps)

	# Verify live trade-graph inter-town spillover along caravan & maritime corridors!
	var sp_sim: PlagueMedicineSim = _make_bound_sim(ch, 40)["sim"]
	var stids := sp_sim.list_town_ids()
	sp_sim.seed_outbreak(stids[0], "crimson_plague", 45)
	var sp_step := sp_sim.step_epidemic_days(14)
	var sp_cons := sp_sim.audit_population_conservation()
	var infected_towns := 0
	for tid: int in stids:
		var td := sp_sim.get_town(tid)
		if int(td["peak_infected"]) > 0:
			infected_towns += 1
	_check(bool(sp_step["ok"]) and bool(sp_cons["ok"]) and infected_towns >= 2 and sp_sim.spillover_log.size() >= 1,
		"G2.3: Crimson Plague propagates realistically across live Chronicle caravan & sea-port trade links",
		"infected_towns=%d/%d spillovers=%d conservation=%s" % [infected_towns, stids.size(), sp_sim.spillover_log.size(), str(sp_cons["ok"])])

	# Live WeatherClimateSim coupling: Warm damp Summer vs Winter frost for marsh_ague & sweating_sickness!
	var w_summer := WeatherClimateSim.new(WORLD_SEED + 51, "fen", 110 * 1440, true)
	w_summer.set_weather_override("rain", "Summer", 14, 70, 180, 275, 6200)
	var w_winter := WeatherClimateSim.new(WORLD_SEED + 52, "alpine", 300 * 1440, true)
	w_winter.set_weather_override("snow", "Winter", 8, 120, 0, -45, 5400)

	var sim_sum: PlagueMedicineSim = _make_bound_sim(ch, 55)["sim"]
	var sim_win: PlagueMedicineSim = _make_bound_sim(ch, 55)["sim"]
	var sum_sync := sim_sum.sync_weather(w_summer)
	var win_sync := sim_win.sync_weather(w_winter)

	var wt0 := sim_sum.list_town_ids()[0]
	sim_sum.seed_outbreak(wt0, "marsh_ague", 24)
	sim_win.seed_outbreak(wt0, "marsh_ague", 24)
	sim_sum.step_epidemic_days(10, w_summer)
	sim_win.step_epidemic_days(10, w_winter)
	var sum_cases := int(sim_sum.get_town(wt0)["initial_pop"]) - int(sim_sum.get_town(wt0)["susceptible"])
	var win_cases := int(sim_win.get_town(wt0)["initial_pop"]) - int(sim_win.get_town(wt0)["susceptible"])

	var weather_ok := int(sum_sync["marsh_ague_mult_bp"]) >= 15000 \
		and int(sum_sync["sweating_sickness_mult_bp"]) >= 14500 \
		and int(win_sync["marsh_ague_mult_bp"]) <= 3500 \
		and int(win_sync["sweating_sickness_mult_bp"]) <= 4000 \
		and sum_cases > win_cases * 2
	_check(weather_ok,
		"G2.4: Live WeatherClimateSim warm damp Summer accelerates marsh_ague & sweating_sickness vs Winter frost suppression",
		"sum_mult=%d/%d bp win_mult=%d/%d bp cases=%d vs %d" % [
			int(sum_sync["marsh_ague_mult_bp"]), int(sum_sync["sweating_sickness_mult_bp"]),
			int(win_sync["marsh_ague_mult_bp"]), int(win_sync["sweating_sickness_mult_bp"]),
			sum_cases, win_cases])
	_digest_parts.append(["g2_weather", sum_cases, win_cases, sp_sim.spillover_log.size()])


# ===================================================================== Gate G3: City Sanitation Conduits & Quarantine Cordon Sanitaire

func _gate_g3_sanitation_and_quarantine_cordon() -> void:
	print("\n[Gate G3] Civic Conduit Sanitation (-55%% R0) & Port/Gate Quarantine Cordon Sanitaire")
	var ch := _make_live_chronicle(109)

	# G3.1: Sanitation conduit upgrades slash base R0 by -55% and shrink outbreak vs unsanitized twin!
	var sim_clean: PlagueMedicineSim = _make_bound_sim(ch, 70)["sim"]
	var sim_filth: PlagueMedicineSim = _make_bound_sim(ch, 70)["sim"]
	var tids := sim_clean.list_town_ids()
	var t_a := tids[0]

	# Start both twins at sanitation_bp = 0 to verify exact -55% R0 cut at max tier!
	(sim_clean.towns[t_a] as Dictionary)["sanitation_bp"] = 0
	(sim_filth.towns[t_a] as Dictionary)["sanitation_bp"] = 0
	sim_clean.join_slot(0, 81001, "Civic Engineer Hal", 1500, "imperial")
	sim_clean.assign_town_slot(t_a, 0)
	var r0_base := int(sim_clean.compute_town_epidemic_rates(t_a, "red_flux")["r0_bp"])
	var upg := sim_clean.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": t_a, "tier_delta": 4})
	var r0_clean := int(sim_clean.compute_town_epidemic_rates(t_a, "red_flux")["r0_bp"])
	var r0_cut_bp := ((r0_base - r0_clean) * 10000) / maxi(1, r0_base)

	sim_clean.seed_outbreak(t_a, "red_flux", 24)
	sim_filth.seed_outbreak(t_a, "red_flux", 24)
	sim_clean.step_epidemic_days(12)
	sim_filth.step_epidemic_days(12)
	var clean_inf := int(sim_clean.get_town(t_a)["initial_pop"]) - int(sim_clean.get_town(t_a)["susceptible"])
	var filth_inf := int(sim_filth.get_town(t_a)["initial_pop"]) - int(sim_filth.get_town(t_a)["susceptible"])

	_check(bool(upg["ok"]) and int(upg["sanitation_bp"]) == 10000 and r0_cut_bp >= 5400 and clean_inf < filth_inf,
		"G3.1: Civic Conduit upgrades (10000 bp) slash base R0 by -55%% & sharply curb red_flux outbreak",
		"R0=%d->%d bp (-%d.%02d%%) infected=%d vs %d" % [r0_base, r0_clean, r0_cut_bp / 100, r0_cut_bp % 100, clean_inf, filth_inf])

	# G3.2 & G3.3: Port/Gate Quarantine Cordon blocks spillover (0 cases!) while unquarantined neighbor gets infected,
	#              incurs measurable daily trade tariff cost & posts Yellow Quarantine Flag + All-Clear bells on NoticeFeed!
	var q_sim: PlagueMedicineSim = _make_bound_sim(ch, 80)["sim"]
	var nf := NoticeFeed.new(true)
	q_sim.attach_notice_feed(nf)
	var qtids := q_sim.list_town_ids()
	var origin_t := qtids[0]
	var sealed_t := qtids[1]
	var open_t := qtids[2]

	q_sim.join_slot(0, 81002, "Harbor Master Rowan", 1200, "hearthfolk")
	q_sim.assign_town_slot(sealed_t, 0)
	var q_res := q_sim.submit_command(0, &"medicine_set_quarantine", {"town_id": sealed_t, "active": true})
	q_sim.seed_outbreak(origin_t, "crimson_plague", 50)
	var step_q := q_sim.step_epidemic_days(12)

	var td_sealed := q_sim.get_town(sealed_t)
	var td_open := q_sim.get_town(open_t)
	var expected_tariff := PlagueMedicineSim.QUARANTINE_ENACT_FEE_CP + 12 * PlagueMedicineSim.QUARANTINE_DAILY_TARIFF_CP
	var acct := q_sim.audit_accounting()

	# Verify Yellow Quarantine Flag proclamation reached NoticeFeed (toasts + notice board + arrival)!
	var q_toasts: Array = nf.get_toasts(0)
	var q_board: Array = nf.get_notice_board(0, sealed_t)
	var q_journal: Array = nf.get_journal(0)
	var has_yellow_flag := false
	for item_v in q_toasts + q_board + q_journal:
		if item_v is Dictionary and String((item_v as Dictionary).get("text", "")).contains("YELLOW QUARANTINE FLAG"):
			has_yellow_flag = true

	_check(bool(q_res["ok"]) and int(td_sealed["peak_infected"]) == 0 and int(td_sealed["imported_cases_total"]) == 0 \
			and int(td_sealed["blocked_spillover_count"]) > 0 and int(td_open["peak_infected"]) > 0,
		"G3.2: Quarantine Cordon blocks 100%% caravan/port spillover (0 cases) while unquarantined neighbor is infected",
		"sealed_cases=%d blocked=%d open_neighbor_peak=%d" % [
			int(td_sealed["peak_infected"]), int(td_sealed["blocked_spillover_count"]), int(td_open["peak_infected"])])

	# Trigger All-Clear bell verification by seeding a small outbreak in sealed_t with full treatment and stepping to 0!
	q_sim.stock_slot_herbs(0, {"silverleaf": 2, "feverfew": 2, "wormwood": 2, "marsh_mallow": 2})
	q_sim.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": sealed_t, "tier_delta": 4})
	q_sim.seed_outbreak(sealed_t, "sweating_sickness", 5)
	q_sim.submit_command(0, &"medicine_compound_theriac", {"town_id": sealed_t, "malady_id": "sweating_sickness", "use_genuine_herbs": true})
	q_sim.step_epidemic_days(25)
	var td_clr := q_sim.get_town(sealed_t)
	var clr_arrival: Array = nf.pop_arrival_digest(0, sealed_t)
	var clr_board: Array = nf.get_notice_board(0, sealed_t)
	var clr_toasts: Array = nf.get_toasts(0)
	var has_all_clear := false
	for item_v in clr_arrival + clr_board + clr_toasts:
		if item_v is Dictionary and String((item_v as Dictionary).get("text", "")).contains("ALL-CLEAR BELLS"):
			has_all_clear = true

	_check(int(td_sealed["quarantine_tariff_paid_cp"]) == expected_tariff and bool(acct["ok"]) and int(acct["drift_cp"]) == 0 \
			and has_yellow_flag and bool(td_clr["outbreak_all_clear"]) and int(td_clr["infected"]) == 0 and has_all_clear,
		"G3.3: Quarantine levies exact trade tariff (%d cp, 0 drift) & posts Yellow Flag + All-Clear bells via NoticeFeed" % expected_tariff,
		"tariff=%d cp yellow_flag=%s all_clear=%s" % [int(td_sealed["quarantine_tariff_paid_cp"]), str(has_yellow_flag), str(has_all_clear)])

	# G3.4 NegControl: Max sanitation & insufficient coin rejections leave state untouched!
	var nc_max := q_sim.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": sealed_t, "tier_delta": 1})
	q_sim.join_slot(2, 81009, "Pauper Clerk", 10, "hearthfolk")
	q_sim.assign_town_slot(open_t, 2)
	var nc_coin := q_sim.submit_command(2, &"medicine_upgrade_sanitation", {"town_id": open_t, "tier_delta": 1})
	_check((not bool(nc_max["ok"])) and String(nc_max["error"]) == "sanitation_already_max" \
			and (not bool(nc_coin["ok"])) and String(nc_coin["error"]) == "insufficient_coin",
		"G3.4 NegControl: Max-tier sanitation & insufficient-coin upgrades cleanly rejected",
		"err_max=%s err_coin=%s" % [String(nc_max["error"]), String(nc_coin["error"])])
	_digest_parts.append(["g3_san_quar", r0_clean, int(td_sealed["blocked_spillover_count"]), expected_tariff, int(step_q["total_spillovers"])])


# ===================================================================== Gate G4: HerbalismSim + FullNeedsDiseaseSim + MatterSim + TrialSim

func _gate_g4_herbs_mattersim_triage_and_charlatan() -> void:
	print("\n[Gate G4] Live HerbalismSim + FullNeedsDiseaseSim + MatterSim (>=450C) + $i64 ItemLedger vs Quack Charlatan TrialSim")
	var ch := _make_live_chronicle(109)
	var sim: PlagueMedicineSim = _make_bound_sim(ch, 90)["sim"]
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 91, 108, 2880)
	var hsim := HerbalismSim.new(WORLD_SEED + 92, 720, true)
	var dsim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 93, null, nf)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED + 94)
	tsim.notice_feed = nf
	sim.attach_notice_feed(nf)

	var tids := sim.list_town_ids()
	var town_good := tids[0]
	var town_bad := tids[1]

	# Slot 0: Licensed Guild Apothecary-Surgeon
	sim.join_slot(0, 82001, "Master Apothecary Isolde", 2000, "hearthfolk")
	ledger.join_player(0, 82001, "Master Apothecary Isolde", "Haven", "hearthfolk", 2000)
	hsim.join_slot(0, 82001, "Master Apothecary Isolde")
	dsim.register_slot(0)
	sim.assign_town_slot(town_good, 0)

	# Forage real regional herbs in live HerbalismSim across biomes -> dry -> import into Medicine pantry!
	var p_frost := int(hsim.spawn_patch("frostleaf", "alpine", 10, 10, town_good)["patch_id"])
	var p_fev := int(hsim.spawn_patch("feverfew", "temperate_meadow", 20, 10, town_good)["patch_id"])
	var p_marsh := int(hsim.spawn_patch("marsh_nightshade", "fen", 30, 10, town_good)["patch_id"])
	var p_sun := int(hsim.spawn_patch("sunbloom", "temperate_meadow", 40, 10, town_good)["patch_id"])
	hsim.forage_specimen(0, p_frost, "root_sparing", ledger)
	hsim.forage_specimen(0, p_fev, "root_sparing", ledger)
	hsim.forage_specimen(0, p_marsh, "root_sparing", ledger)
	hsim.forage_specimen(0, p_sun, "root_sparing", ledger)
	hsim.dry_herb(0, "frostleaf", 1, ledger)
	hsim.dry_herb(0, "feverfew", 1, ledger)

	# Infect Slot 0 with live contagious camp_pox in FullNeedsDiseaseSim, then compound genuine $i64 Theriac!
	dsim.expose_slot(0, "camp_pox", 1.0, 2880, town_good)
	var had_pox_before := (dsim.state_of(0)["diseases"] as Dictionary).has("camp_pox")
	var th_res := sim.submit_command(0, &"medicine_compound_theriac", {
		"town_id": town_good,
		"malady_id": "crimson_plague",
		"use_genuine_herbs": true,
	}, ledger, hsim, dsim, tsim)
	var pox_cleared := not (dsim.state_of(0)["diseases"] as Dictionary).has("camp_pox")
	var th_iid := int(th_res.get("ledger_item_id", 0))
	var th_item: ItemModel = ledger.get_item(0, th_iid)

	_check(bool(th_res["ok"]) and bool(th_res["genuine"]) and int(th_res["theriac_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and th_iid > RealmRng.MAX_JSON_SAFE_INT and th_item != null and th_item.promoted \
			and had_pox_before and pox_cleared and int(th_res["cfr_reduction_bp"]) == 6000,
		"G4.1: Live HerbalismSim -> Genuine $i64 Masterwork Theriac Antidote cures FullNeedsDiseaseSim camp_pox & cuts CFR -60%%",
		"theriac=0x%s item=0x%s cured=%s" % [
			RealmRng.to_hex64(int(th_res["theriac_id"])).substr(0, 12),
			RealmRng.to_hex64(th_iid).substr(0, 12), str(pox_cleared)])

	# G4.2: Live C++ MatterSim Juniper/Sulfur Fumigation Brazier (>= 450°C) vs Cold/Under-fuelled Rejection!
	(sim.towns[town_good] as Dictionary)["ward_contamination_bp"] = 8400
	var fum_cold := sim.submit_command(0, &"medicine_fumigate_lazaretto", {
		"town_id": town_good,
		"juniper_units": 1,
		"sulfur_units": 0,
		"brazier_lit": false,
	}, ledger)
	var fum_hot := sim.submit_command(0, &"medicine_fumigate_lazaretto", {
		"town_id": town_good,
		"juniper_units": 4,
		"sulfur_units": 2,
		"brazier_lit": true,
	}, ledger)
	_check((not bool(fum_cold["ok"])) and String(fum_cold["error"]) == "fumigation_temp_too_low" \
			and int(fum_cold["peak_temp_dc"]) < 4500 \
			and bool(fum_hot["ok"]) and int(fum_hot["peak_temp_dc"]) >= 4500 \
			and int(fum_hot["contam_after_bp"]) < int(fum_hot["contam_before_bp"]) - 6000,
		"G4.2: Live C++ MatterSim juniper/sulfur brazier (>=450C) purges lazaretto contamination (-7000 bp); cold brazier rejected",
		"hot=%d.%dC cold=%d.%dC contam=%d->%d bp" % [
			int(fum_hot["peak_temp_dc"]) / 10, absi(int(fum_hot["peak_temp_dc"]) % 10),
			int(fum_cold["peak_temp_dc"]) / 10, absi(int(fum_cold["peak_temp_dc"]) % 10),
			int(fum_hot["contam_before_bp"]), int(fum_hot["contam_after_bp"])])

	# G4.3: Unlicensed surgery rejected -> Issue promoted $i64 Guild Surgeon License -> Licensed triage succeeds & heals wound_rot!
	var nc_unlic := sim.submit_command(0, &"medicine_surgeon_triage", {"town_id": town_good, "patient_count": 12}, ledger, hsim, dsim)
	var lic_res := sim.issue_surgeon_license(0, town_good, ledger)
	var lic_iid := int(lic_res.get("ledger_item_id", 0))
	var lic_item: ItemModel = ledger.get_item(0, lic_iid)
	dsim.expose_slot(0, "wound_rot", 1.0, 2900, town_good)
	var tri_ok := sim.submit_command(0, &"medicine_surgeon_triage", {"town_id": town_good, "patient_count": 12}, ledger, hsim, dsim)
	var wound_cleared := not (dsim.state_of(0)["diseases"] as Dictionary).has("wound_rot")

	_check((not bool(nc_unlic["ok"])) and String(nc_unlic["error"]) == "unlicensed_surgeon_rejected" \
			and bool(lic_res["ok"]) and lic_iid > RealmRng.MAX_JSON_SAFE_INT and lic_item != null and lic_item.promoted \
			and bool(tri_ok["ok"]) and wound_cleared,
		"G4.3: Unlicensed surgery strictly rejected; promoted $i64 Guild Surgeon License enables triage & heals wound_rot",
		"unlic_err=%s lic=0x%s wound_cleared=%s" % [String(nc_unlic["error"]), RealmRng.to_hex64(lic_iid).substr(0, 12), str(wound_cleared)])

	# G4.4: Quack Charlatan Fake Nostrum -> 0 clinical benefit (FullNeedsDiseaseSim stays infected!) -> charlatan_exposed + TrialSim fine + NoticeFeed!
	sim.join_slot(1, 82002, "Quack Pedlar Vex", 800, "hearthfolk")
	ledger.join_player(1, 82002, "Quack Pedlar Vex", "Haven", "hearthfolk", 800)
	dsim.register_slot(1)
	sim.assign_town_slot(town_bad, 1)
	dsim.expose_slot(1, "camp_pox", 1.0, 2920, town_bad)

	var quack_res := sim.submit_command(1, &"medicine_compound_theriac", {
		"town_id": town_bad,
		"malady_id": "crimson_plague",
		"use_genuine_herbs": false,
	}, ledger, hsim, dsim, tsim)
	var still_infected := (dsim.state_of(1)["diseases"] as Dictionary).has("camp_pox")
	var t_status := tsim.get_slot_status(1)
	var q_toasts: Array = nf.get_toasts(1)
	var q_board: Array = nf.get_notice_board(1, town_bad)
	var q_arrival: Array = nf.pop_arrival_digest(1, town_bad)
	var has_charlatan_notice := false
	for item_v in q_toasts + q_board + q_arrival:
		if item_v is Dictionary and String((item_v as Dictionary).get("text", "")).contains("CHARLATAN EXPOSED"):
			has_charlatan_notice = true

	_check(bool(quack_res["ok"]) and (not bool(quack_res["genuine"])) and bool(quack_res["charlatan_exposed"]) \
			and int(quack_res["clinical_benefit_bp"]) == 0 and (not bool(quack_res["disease_cured"])) and still_infected \
			and int(quack_res["fine_paid_cp"]) == PlagueMedicineSim.CHARLATAN_FINE_CP \
			and int(t_status["completed_trials"]) >= 1 and has_charlatan_notice,
		"G4.4: Fake Quack Nostrum gives 0 cure (camp_pox uncured) & triggers charlatan_exposed TrialSim pillory fine + NoticeFeed",
		"verdict=%s fine=%d cp trials=%d uncured=%s" % [
			String(quack_res["trial_verdict"]), int(quack_res["fine_paid_cp"]), int(t_status["completed_trials"]), str(still_infected)])

	# G4.5: Clinical Mortality Contrast — Treated city (<8% mortality) vs Untreated/Quack twin (>20% mortality)!
	var cmp_treated: PlagueMedicineSim = _make_bound_sim(ch, 96)["sim"]
	var cmp_untreated: PlagueMedicineSim = _make_bound_sim(ch, 96)["sim"]
	var ct_id := cmp_treated.list_town_ids()[0]
	cmp_treated.join_slot(0, 82010, "Master Isolde", 2500, "imperial")
	cmp_treated.assign_town_slot(ct_id, 0)
	cmp_treated.issue_surgeon_license(0, ct_id)
	cmp_treated.stock_slot_herbs(0, {"silverleaf": 8, "feverfew": 8, "wormwood": 8, "marsh_mallow": 8})
	cmp_treated.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": ct_id, "tier_delta": 4})
	cmp_treated.submit_command(0, &"medicine_set_quarantine", {"town_id": ct_id, "active": true})
	cmp_treated.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": ct_id, "juniper_units": 4, "sulfur_units": 2})
	cmp_treated.seed_outbreak(ct_id, "crimson_plague", 24)
	cmp_untreated.seed_outbreak(ct_id, "crimson_plague", 24)

	for wk in range(4):
		cmp_treated.submit_command(0, &"medicine_compound_theriac", {"town_id": ct_id, "malady_id": "crimson_plague", "use_genuine_herbs": true})
		cmp_treated.submit_command(0, &"medicine_surgeon_triage", {"town_id": ct_id, "patient_count": 30})
		cmp_treated.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": ct_id, "juniper_units": 3, "sulfur_units": 1})
		cmp_treated.step_epidemic_days(6)
		cmp_untreated.step_epidemic_days(6)

	var t_tr := cmp_treated.get_town(ct_id)
	var t_un := cmp_untreated.get_town(ct_id)
	var mort_tr_bp := (int(t_tr["dead"]) * 10000) / int(t_tr["initial_pop"])
	var mort_un_bp := (int(t_un["dead"]) * 10000) / int(t_un["initial_pop"])
	_check(mort_tr_bp < 800 and mort_un_bp > 2000 and bool(cmp_treated.audit_population_conservation()["ok"]) \
			and bool(cmp_untreated.audit_population_conservation()["ok"]),
		"G4.5: Full medical response slashes crimson_plague mortality to <8%% vs >20%% untreated",
		"treated=%d.%02d%% (%d/%d dead) vs untreated=%d.%02d%% (%d/%d dead)" % [
			mort_tr_bp / 100, mort_tr_bp % 100, int(t_tr["dead"]), int(t_tr["initial_pop"]),
			mort_un_bp / 100, mort_un_bp % 100, int(t_un["dead"]), int(t_un["initial_pop"])])
	_digest_parts.append(["g4_clinical", int(fum_hot["peak_temp_dc"]), mort_tr_bp, mort_un_bp, int(quack_res["fine_paid_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Licensed Guild Physician vs Slot 1 Exposed Quack Pedlar)")
	var ch := _make_live_chronicle(109)
	var sim: PlagueMedicineSim = _make_bound_sim(ch, 110)["sim"]
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 111, 108, 2880)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED + 112)
	tsim.notice_feed = nf
	sim.attach_notice_feed(nf)

	var tids := sim.list_town_ids()
	var town_p0 := tids[0]
	var town_p1 := tids[1]

	# Slot 0: Licensed Guild Physician governing Town A
	sim.join_slot(0, 83001, "Guild Physician Clara", 2500, "imperial")
	ledger.join_player(0, 83001, "Guild Physician Clara", String(sim.get_town(town_p0)["name"]), "imperial", 2500)
	sim.assign_town_slot(town_p0, 0)
	sim.issue_surgeon_license(0, town_p0, ledger)
	sim.stock_slot_herbs(0, {"silverleaf": 8, "feverfew": 8, "wormwood": 8, "marsh_mallow": 8})

	# Slot 1: Unlicensed Quack Pedlar operating in separate Town B
	sim.join_slot(1, 83002, "Quack Pedlar Grime", 900, "hearthfolk")
	ledger.join_player(1, 83002, "Quack Pedlar Grime", String(sim.get_town(town_p1)["name"]), "hearthfolk", 900)
	sim.assign_town_slot(town_p1, 1)

	# Slot 0 upgrades conduits, declares Quarantine Cordon, fumigates with MatterSim & compounds promoted $i64 Theriac!
	sim.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": town_p0, "tier_delta": 4}, ledger)
	sim.submit_command(0, &"medicine_set_quarantine", {"town_id": town_p0, "active": true}, ledger)
	sim.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": town_p0, "juniper_units": 4, "sulfur_units": 2}, ledger)
	sim.seed_outbreak(town_p0, "crimson_plague", 20)
	sim.seed_outbreak(town_p1, "crimson_plague", 20)

	# Slot 1 hawks fake Quack Nostrums, breaks quarantine & triggers outbreak surge + TrialSim fines!
	var q1 := sim.submit_command(1, &"medicine_compound_theriac", {
		"town_id": town_p1,
		"malady_id": "crimson_plague",
		"use_genuine_herbs": false,
	}, ledger, null, null, tsim)
	var br1 := sim.breach_quarantine_cordon(1, town_p1, tsim, ledger)

	for _wk in range(4):
		sim.submit_command(0, &"medicine_compound_theriac", {"town_id": town_p0, "malady_id": "crimson_plague", "use_genuine_herbs": true}, ledger)
		sim.submit_command(0, &"medicine_surgeon_triage", {"town_id": town_p0, "patient_count": 25})
		sim.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": town_p0, "juniper_units": 3, "sulfur_units": 1}, ledger)
		sim.step_epidemic_days(6, null, ledger)

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var td0 := sim.get_town(town_p0)
	var td1 := sim.get_town(town_p1)
	var mort0_bp := (int(td0["dead"]) * 10000) / int(td0["initial_pop"])
	var mort1_bp := (int(td1["dead"]) * 10000) / int(td1["initial_pop"])
	var ts0 := tsim.get_slot_status(0)
	var ts1 := tsim.get_slot_status(1)
	var acct := sim.audit_accounting()

	var coop_ok := mort0_bp < 800 and mort1_bp > 2000 \
		and bool(st0["surgeon_licensed"]) and (not bool(st0["charlatan_exposed"])) and int(st0["fines_paid_cp"]) == 0 \
		and int(td0["imported_cases_total"]) == 0 and int(ts0["bounty_cp"]) == 0 and int(ts0["completed_trials"]) == 0 \
		and (not bool(st1["surgeon_licensed"])) and bool(st1["charlatan_exposed"]) and int(st1["fines_paid_cp"]) > 0 \
		and int(ts1["completed_trials"]) >= 1 and bool(q1["charlatan_exposed"]) and int(br1["surge_cases"]) > 0 \
		and bool(acct["ok"]) and int(acct["drift_cp"]) == 0
	_check(coop_ok,
		"G5.1: 2P Co-op strict isolation — Slot 0 saves Town A (<8%% mort, 0 fines) while Slot 1 Quack triggers surge/fines in Town B with 0 bleed",
		"P0 mort=%d.%02d%% fines=%d | P1 mort=%d.%02d%% fines=%d cp drift=%d" % [
			mort0_bp / 100, mort0_bp % 100, int(st0["fines_paid_cp"]),
			mort1_bp / 100, mort1_bp % 100, int(st1["fines_paid_cp"]), int(acct["drift_cp"])])

	# G5.2 NegControl: Cross-slot sabotage & charlatan licensing bar!
	var nc_sab := sim.submit_command(1, &"medicine_set_quarantine", {"town_id": town_p0, "active": false})
	var nc_bar := sim.issue_surgeon_license(1, town_p1, ledger)
	_check((not bool(nc_sab["ok"])) and String(nc_sab["error"]) == "town_not_owned" \
			and (not bool(nc_bar["ok"])) and String(nc_bar["error"]) == "charlatan_barred_from_license",
		"G5.2 NegControl: Cross-slot town tampering rejected & exposed charlatan barred from Guild Surgeon License",
		"sab_err=%s bar_err=%s" % [String(nc_sab["error"]), String(nc_bar["error"])])
	_digest_parts.append(["g5_coop", mort0_bp, mort1_bp, int(st0["coin_cp"]), int(st1["coin_cp"])])


# ===================================================================== Gate G6: Format-3 .rlmsav Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export/import, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(109)
	var sim: PlagueMedicineSim = _make_bound_sim(ch, 130)["sim"]
	var ledger := ItemLedger.new(null, WORLD_SEED + 131, 108, 2880)
	var tids := sim.list_town_ids()

	sim.join_slot(0, 84001, "Arch-Physician Astrid", 2200, "imperial")
	ledger.join_player(0, 84001, "Arch-Physician Astrid", "Highhaven", "imperial", 2200)
	sim.assign_town_slot(tids[0], 0)
	var lic := sim.issue_surgeon_license(0, tids[0], ledger)
	sim.stock_slot_herbs(0, {"silverleaf": 4, "feverfew": 4, "wormwood": 4, "marsh_mallow": 4})
	sim.submit_command(0, &"medicine_upgrade_sanitation", {"town_id": tids[0], "tier_delta": 2}, ledger)
	sim.submit_command(0, &"medicine_set_quarantine", {"town_id": tids[0], "active": true}, ledger)
	sim.submit_command(0, &"medicine_fumigate_lazaretto", {"town_id": tids[0], "juniper_units": 3, "sulfur_units": 2}, ledger)
	var th := sim.submit_command(0, &"medicine_compound_theriac", {
		"town_id": tids[0],
		"malady_id": "crimson_plague",
		"use_genuine_herbs": true,
	}, ledger)
	sim.seed_outbreak(tids[0], "crimson_plague", 18)
	sim.step_epidemic_days(5, null, ledger)

	var orig_hash := sim.state_hash()
	var th_id := int(th["theriac_id"])
	var th_iid := int(th["ledger_item_id"])
	var lic_iid := int(lic["ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed_res := RealmRng.parse_json_safe(json_str)
	var sim_json := PlagueMedicineSim.new()
	var imp_res := sim_json.import_state_dict(parsed_res.get("value", {}))
	var acct_rt := sim_json.audit_accounting()
	var cons_rt := sim_json.audit_population_conservation()

	_check(bool(imp_res["ok"]) and sim_json.state_hash() == orig_hash \
			and json_str.contains("\"$i64\"") and sim_json.theriac_registry.has(th_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0 and bool(cons_rt["ok"]),
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp & 0 pop drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "plague_medicine_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_plague_medicine_test.rlmsav")
	if tmp_path == "realmgdx_plague_medicine_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://plague_medicine_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 131, 108, 2880)
	var unp := PlagueMedicineSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: PlagueMedicineSim = unp.get("sim", null)
	var th_rt: ItemModel = restored_ledger.get_item(0, th_iid)
	var lic_rt: ItemModel = restored_ledger.get_item(0, lic_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := PlagueMedicineSim.unpack_format3_envelope(bad_magic)
	var r_bc := PlagueMedicineSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and th_rt != null and th_rt.item_id == th_iid and th_rt.promoted \
		and lic_rt != null and lic_rt.item_id == lic_iid and lic_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/people/medicine/**!
	#    (Patterns constructed safely so lint_player_singleton.gd & input_lint.py see 0 hits!)
	var files := _list_gd_files("res://people/medicine")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY" + "_[A-Z0-9_]+|MOUSE_" + "BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static " + "var (the_)?player |static " + "var player_\\w+|get_first_node_in_" + "group\\(&?\"player\"\\)|/root/" + "Player|get_player\\(")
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
		RealmRng.to_hex64(th_id),
		RealmRng.to_hex64(th_iid),
		RealmRng.to_hex64(lic_iid),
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
