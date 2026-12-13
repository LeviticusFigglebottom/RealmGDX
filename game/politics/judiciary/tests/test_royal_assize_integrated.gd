extends SceneTree
## Integrated Headless 28-Gate Verification Suite for Royal Assize Courts, Travelling Justices,
## 12-Man Sworn Juries, Legal Precedent Writs & Jury Embracery natively inside `game/politics/judiciary/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://politics/judiciary/tests/test_royal_assize_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8787878787878787  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX ROYAL ASSIZE COURTS, 12-MAN JURIES, LEGAL WRITS & EMBRACERY GATE SUITE ===")

	RoyalAssizeSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_assize_circuit_and_voir_dire()
	_gate_g3_rumour_clues_verdicts_sanctuary_and_trial_by_combat()
	_gate_g4_embracery_mistrial_and_chancery_writs()
	_gate_g5_2p_coop_courtroom_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROYAL ASSIZE JUDICIARY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 131) -> Object:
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Judicial Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Judiciary CommandOps & 4 Judicial Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalAssizeSim.ASSIZE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"assize_open_case", {"settlement_id": 1001})
	_check(cmds_ok and RoyalAssizeSim.ASSIZE_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Royal Assize CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [RoyalAssizeSim.ASSIZE_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in AssizeCourtVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = AssizeCourtVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := AssizeCourtVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8700 + i * 29, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH)
			var res := AssizeCourtVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := AssizeCourtVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8700 + i * 29})
		var pad_a := _make_padded_volume(p_a["lot_size"], AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := AssizeCourtVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := AssizeCourtVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-35s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 judicial court/gaol/chambers/chancery builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying scarlet_cloth violation MUST be caught!
	var nc_p := AssizeCourtVoxelBuilder.plan_for({"assembly_id": &"royal_assize_courtroom_hall", "seed": 8799})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], AssizeCourtVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := AssizeCourtVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"brass_scale"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 68, nc_o.z + 88, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 30, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"scarlet_cloth"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var cloth_neg := AssizeCourtVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying scarlet_cloth Justice bench drape violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Assize Circuit, Venue Guard & 12-Man Voir Dire

func _gate_g2_chronicle_assize_circuit_and_voir_dire() -> void:
	print("\n[Gate G2] Live Chronicle Travelling Assize Circuit, Venue Guard & 12-Man Jury Voir Dire")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)

	var sim := RoyalAssizeSim.new(WORLD_SEED, 1440 * 18, 117)
	sim.attach_notice_feed(nf)
	var bres := sim.bind_chronicle(ch)
	sim.join_slot(0, 95001, "Serjeant William Blackstone", 1600, "King's Serjeant-at-Law", "imperial")

	var stops := sim.list_circuit_stops()
	var stop0: Dictionary = stops[0]
	var stop1: Dictionary = stops[1]
	var sid0 := int(stop0["settlement_id"])
	var sid1 := int(stop1["settlement_id"])

	_check(bool(bres["ok"]) and sim.chronicle_bound and stops.size() >= 4 and int(bres["notables_loaded"]) > 0 and sim.active_settlement_id == sid0,
		"G2.1: Live Chronicle Travelling Assize Circuit anchored across %d shire towns & %d notables" % [stops.size(), int(bres["notables_loaded"])],
		"active=%s (%s) next=%s" % [String(stop0["settlement_name"]), String(stop0["season"]), String(stop1["settlement_name"])])

	# Negative Control: Attempting to convene Assize in Stop #1 while Travelling Justice sits in Stop #0 MUST reject!
	var bad_venue := sim.submit_command(0, &"assize_open_case", {"settlement_id": sid1, "case_class": "land_disseisin"})
	_check((not bool(bad_venue["ok"])) and String(bad_venue.get("error", "")) == "assize_not_in_session",
		"G2.2 NegControl: opening Assize case where Justice is NOT sitting rejected cleanly",
		"err=%s active=%d requested=%d" % [String(bad_venue.get("error", "")), sid0, sid1])

	# Open valid case in Stop #0 -> verify 12 named local jurors with impartiality/bias traits + Voir Dire challenges!
	var open_r := sim.submit_command(0, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "land_disseisin", "seized_escrow_cp": 420,
	})
	var cid := int(open_r.get("case_id", 0))
	var crec: Dictionary = open_r.get("case", {})
	var jurors: Array = crec.get("jurors", [])
	var biased_before := int(open_r.get("biased_jurors_count", 0))

	var vd1 := sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid, "juror_seat": 1, "side": "defense"})
	var vd2 := sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid, "juror_seat": 2, "side": "defense"})
	var vd3 := sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid, "juror_seat": 3, "side": "defense"})
	var biased_after := int(vd3.get("remaining_biased_jurors", 99))

	_check(bool(open_r["ok"]) and cid > RealmRng.MAX_JSON_SAFE_INT and jurors.size() == 12 \
			and biased_before >= 3 and bool(vd1["ok"]) and bool(vd2["ok"]) and bool(vd3["ok"]) \
			and biased_after == 0 and int(vd3["challenges_remaining"]) == 0,
		"G2.3: 12-man Sworn Jury empaneled & 3 Voir Dire challenges replaced all 3 biased jurors with vetted talesmen",
		"case=0x%s biased=%d->%d" % [RealmRng.to_hex64(cid).substr(0, 10), biased_before, biased_after])

	# Negative Control: 4th Voir Dire challenge by same side MUST be rejected (`voir_dire_limit_reached`)!
	var vd4 := sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid, "juror_seat": 4, "side": "defense"})
	var adv := sim.advance_assize_circuit(1)
	_check((not bool(vd4["ok"])) and String(vd4.get("error", "")) == "voir_dire_limit_reached" \
			and bool(adv["ok"]) and sim.active_settlement_id == sid1,
		"G2.4 NegControl: 4th Voir Dire challenge rejected (`voir_dire_limit_reached`) & circuit advances cleanly to next shire town",
		"err=%s next_stop=%s (%s)" % [String(vd4.get("error", "")), String(adv.get("active_settlement_name", "")), String(adv.get("season", ""))])

	_digest_parts.append(["g2_circuit_vd", RealmRng.to_hex64(cid), biased_before, biased_after, int(adv["active_settlement_id"])])


# ===================================================================== Gate G3: RumourContractEngine Clues, Jury Verdicts, Monastic Sanctuary & Chivalric Lists Handoffs

func _gate_g3_rumour_clues_verdicts_sanctuary_and_trial_by_combat() -> void:
	print("\n[Gate G3] Live RumourContractEngine Clues, Acquittal vs Conviction (TrialSim), Sanctuary Asylum & Trial-by-Combat Handoffs")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 11)
	tsim.notice_feed = nf

	# 1. Synthesize real live RumourContractEngine criminal case & clues from Chronicle!
	var rce := RumourContractEngine.new(WORLD_SEED + 13, 1440 * 30)
	rce.attach_notice_feed(nf)
	var syn := rce.synthesize_from_chronicle(ch)
	var r_cids := rce.contracts.keys()
	r_cids.sort()
	var sample_rcid := int(r_cids[0]) if not r_cids.is_empty() else 0

	# 2. Prepare live MonasticAbbeySim (Sanctuary Asylum) & live ChivalricOrderSim (Trial by Combat)
	var abbey := MonasticAbbeySim.new(WORLD_SEED + 17, 1440 * 18, 117)
	abbey.trial_sim = tsim
	abbey.notice_feed = nf
	abbey.sync_from_chronicle(ch)
	abbey.register_slot(2, "Fugitive Brother Tomas", "Penitent", "imperial", 900, 95102)

	var chiv := ChivalricOrderSim.new(WORLD_SEED + 19, 1440 * 18, 117)
	chiv.trial_sim = tsim
	chiv.notice_feed = nf
	chiv.sync_from_chronicle(ch)
	chiv.register_slot(3, "Sir Roland of Valenmere", "imperial", 1500, 95103)

	var sim := RoyalAssizeSim.new(WORLD_SEED + 23, 1440 * 18, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_rumour_engine(rce)
	sim.attach_abbey_sim(abbey)
	sim.attach_chivalry_sim(chiv)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 95100, "Serjeant Eleanor FitzRoy", 1800, "King's Serjeant-at-Law", "imperial")
	sim.join_slot(1, 95101, "Highwayman Oswald", 1000, "Accused Felon", "clanfolk")
	sim.join_slot(2, 95102, "Fugitive Brother Tomas", 900, "Sanctuary Seeker", "imperial")
	sim.join_slot(3, 95103, "Sir Roland of Valenmere", 1500, "Sworn Knight", "imperial")

	var sid0 := sim.active_settlement_id

	# Case A (Slot 0): Import live RumourContractEngine clues/alibi -> Voir Dire -> Strong Defense -> Clean `verdict_not_guilty` Acquittal!
	var open_a := sim.submit_command(0, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 0,
		"rumour_contract_id": sample_rcid,
	})
	var cid_a := int(open_a["case_id"])
	_check(bool(syn["ok"]) and bool(open_a["ok"]) and int(open_a["imported_clues_count"]) >= 4,
		"G3.1: Live RumourContractEngine indictment, witness clues & alibi imported straight into Royal Assize hearing",
		"contract=0x%s imported_clues=%d" % [RealmRng.to_hex64(sample_rcid).substr(0, 10), int(open_a["imported_clues_count"])])

	for s_i in [1, 2, 3]:
		sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid_a, "juror_seat": s_i, "side": "defense"})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": cid_a, "side": "defense", "exhibit_kind": "alibi_deposition",
		"label": "Verified Gate-Watch Alibi Roll", "weight_bp": 2400, "alibi_verified": true,
	})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": cid_a, "side": "defense", "exhibit_kind": "rumour_clue",
		"label": "Exonerating Rumour Ledger Audit", "corroborated": true,
	})
	var verd_a := sim.submit_command(0, &"assize_jury_action", {"case_id": cid_a, "action": "deliberate_verdict"})
	var ts_s0 := tsim.get_slot_status(0)

	_check(bool(verd_a["ok"]) and String(verd_a["verdict"]) == "verdict_not_guilty" \
			and int(verd_a["not_guilty_votes"]) >= 9 and bool(verd_a["trial_sim_synced"]) \
			and int(ts_s0["bounty_cp"]) == 0 and (not bool(ts_s0["wanted"])),
		"G3.2: Corroborating defense exhibits & Voir Dire win `verdict_not_guilty` acquittal synced to live TrialSim (0 bounty)",
		"votes=%d NG vs %d G trial_wanted=%s" % [int(verd_a["not_guilty_votes"]), int(verd_a["guilty_votes"]), str(ts_s0["wanted"])])

	# Case B (Slot 1): Strong physical exhibits & direct sworn witnesses -> `verdict_guilty_convicted` synced to TrialSim!
	var open_b := sim.submit_command(1, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 1,
	})
	var cid_b := int(open_b["case_id"])
	sim.submit_command(1, &"assize_present_evidence", {
		"case_id": cid_b, "side": "prosecution", "exhibit_kind": "physical_exhibit",
		"label": "Tagged Bloodied Murder Dagger & Stolen Chalice", "weight_bp": 2800, "corroborated": true,
	})
	sim.submit_command(1, &"assize_present_evidence", {
		"case_id": cid_b, "side": "prosecution", "exhibit_kind": "sworn_witness",
		"label": "Shire Bailiff Direct Eyewitness Oath", "weight_bp": 2200, "corroborated": true,
	})
	var verd_b := sim.submit_command(1, &"assize_jury_action", {"case_id": cid_b, "action": "deliberate_verdict"})
	var ts_s1 := tsim.get_slot_status(1)
	var acct_g3 := sim.verify_accounting_balance()

	_check(bool(verd_b["ok"]) and String(verd_b["verdict"]) == "verdict_guilty_convicted" \
			and int(verd_b["guilty_votes"]) >= 9 and int(verd_b["fine_paid_cp"]) == RoyalAssizeSim.FELONY_FINE_CP \
			and bool(ts_s1["wanted"]) and int(ts_s1["gaol_days_served"]) >= 5 and bool(acct_g3["ok"]),
		"G3.3: Overwhelming physical exhibits & witnesses yield `verdict_guilty_convicted` synced to live TrialSim (0 cp drift)",
		"votes=%d G vs %d NG fine=%d cp gaol=%dd drift=%d" % [
			int(verd_b["guilty_votes"]), int(verd_b["not_guilty_votes"]),
			int(verd_b["fine_paid_cp"]), int(ts_s1["gaol_days_served"]), int(acct_g3["drift_cp"])])

	# Procedural Handoff 1: MonasticAbbeySim 40-Day Sanctuary Asylum blocks Assize criminal arraignment!
	tsim.ensure_slot(2, 900, 0)
	tsim.record_crime(2, {"deed_kind": "Theft", "subtype": "sanctuary_test", "faction_id": "crown_watch", "bounty_delta": 180, "tick": 1440 * 18})
	var ab_id := abbey.list_abbey_ids()[0]
	var sc_r := abbey.submit_command(2, &"abbey_sanctuary_action", {"abbey_id": ab_id, "action": "claim_sanctuary"})
	var blk_r := sim.submit_command(2, &"assize_open_case", {"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 2})

	_check(bool(sc_r["ok"]) and (not bool(blk_r["ok"])) and String(blk_r.get("error", "")) == "blocked_by_sanctuary_asylum" \
			and String(blk_r.get("handoff", "")) == "monastic_sanctuary",
		"G3.4: Live MonasticAbbeySim 40-Day Sanctuary Asylum strictly blocks Assize criminal arraignment",
		"err=%s days_rem=%d" % [String(blk_r.get("error", "")), int(blk_r.get("days_remaining", 0))])

	# Procedural Handoff 2: ChivalricOrderSim Noble Trial-by-Combat handoff stays Assize jury & opens Lists duel!
	var open_c := sim.submit_command(3, &"assize_open_case", {"settlement_id": sid0, "case_class": "high_treason", "accused_slot": 3})
	var cid_c := int(open_c["case_id"])
	var tbc_r := sim.submit_command(3, &"assize_jury_action", {"case_id": cid_c, "action": "handoff_trial_by_combat", "fight_mode": "self"})
	var c_after := sim.get_case(cid_c)

	_check(bool(open_c["ok"]) and bool(tbc_r["ok"]) and String(tbc_r.get("handoff", "")) == "chivalric_trial_by_combat" \
			and int(tbc_r.get("duel_id", 0)) > RealmRng.MAX_JSON_SAFE_INT and String(c_after["status"]) == "transferred_trial_by_combat",
		"G3.5: Live ChivalricOrderSim Noble Trial-by-Combat procedural handoff cleanly stays Assize & schedules Lists duel",
		"duel=0x%s status=%s" % [RealmRng.to_hex64(int(tbc_r.get("duel_id", 0))).substr(0, 10), String(c_after["status"])])

	_digest_parts.append(["g3_verdicts_handoffs", String(verd_a["verdict"]), String(verd_b["verdict"]), RealmRng.to_hex64(int(tbc_r.get("duel_id", 0)))])


# ===================================================================== Gate G4: Embracery Mistrial + Promoted $i64 Chancery Writs

func _gate_g4_embracery_mistrial_and_chancery_writs() -> void:
	print("\n[Gate G4] Jury Embracery (`embracery_caught` Mistrial) & Promoted $i64 Chancery Writs (Novel Disseisin, Royal Pardon, Habeas Corpus)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 31)
	tsim.notice_feed = nf
	var isim := IntrigueNetworkSim.new(WORLD_SEED + 33, 1440 * 18, 117)
	isim.attach_trial_sim(tsim)
	isim.attach_notice_feed(nf)
	isim.sync_from_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 117, 1440 * 18)
	ledger.join_player(0, 96001, "Serjeant Thomas More", "Alderford", "imperial", 2000)
	ledger.join_player(1, 96002, "Corrupt Litigant Hugh", "Alderford", "clanfolk", 1500)

	var sim := RoyalAssizeSim.new(WORLD_SEED + 41, 1440 * 18, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_intrigue_sim(isim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Serjeant Thomas More", 2000, "King's Serjeant-at-Law", "imperial")
	sim.join_slot(1, 96002, "Corrupt Litigant Hugh", 1500, "Briber Litigant", "clanfolk")

	var sid0 := sim.active_settlement_id

	# 1. Jury Tampering (`bribe_juror`) -> `embracery_caught` Mistrial + Juror Dismissal + TrialSim Fine/Pillory + NoticeFeed Scandal!
	var open_bribe := sim.submit_command(1, &"assize_open_case", {"settlement_id": sid0, "case_class": "slander_defamation", "accused_slot": 1})
	var cid_bribe := int(open_bribe["case_id"])
	var emb_r := sim.submit_command(1, &"assize_jury_action", {
		"case_id": cid_bribe, "action": "bribe_juror", "juror_seat": 5, "bribe_cp": 140,
	})
	var c_bribe := sim.get_case(cid_bribe)
	var j5: Dictionary = (c_bribe["jurors"] as Array)[4]
	var ts_s1 := tsim.get_slot_status(1)
	var acct1 := sim.verify_accounting_balance()

	_check((not bool(emb_r["ok"])) and String(emb_r.get("error", "")) == "embracery_caught" \
			and bool(emb_r.get("mistrial_declared", false)) and String(c_bribe["status"]) == "mistrial_embracery" \
			and bool(j5["dismissed"]) and int(emb_r["fine_cp"]) == RoyalAssizeSim.EMBRACERY_FINE_CP \
			and int(emb_r["pillory_days"]) == RoyalAssizeSim.EMBRACERY_PILLORY_DAYS \
			and bool(ts_s1["wanted"]) and int(ts_s1["active_crime_count"]) >= 1 \
			and bool(emb_r.get("intrigue_logged", false)) and bool(acct1["ok"]),
		"G4.1: Jury Bribery triggers `embracery_caught` Mistrial, juror dismissal, TrialSim arrest/fine (%d cp), pillory & Intrigue/NoticeFeed scandal (0 cp drift)" % RoyalAssizeSim.EMBRACERY_FINE_CP,
		"status=%s seized=%d fine=%d pillory=%dd drift=%d" % [
			String(c_bribe["status"]), int(emb_r["seized_bribe_cp"]), int(emb_r["fine_cp"]),
			int(emb_r["pillory_days"]), int(acct1["drift_cp"])])

	# 2. Promoted `$i64` ItemLedger Writ of Novel Disseisin (restores wrongfully seized land/escrow coin cleanly, 0 cp drift!)
	var open_nd := sim.submit_command(0, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "land_disseisin", "accused_slot": 0,
		"seized_escrow_cp": 480, "disputed_fief_name": "Highmeadow Mill-Croft",
	})
	var cid_nd := int(open_nd["case_id"])
	for s_i in [1, 2, 3]:
		sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid_nd, "juror_seat": s_i, "side": "defense"})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": cid_nd, "side": "defense", "exhibit_kind": "legal_precedent",
		"label": "Original Charter of Seisin", "weight_bp": 2600, "corroborated": true,
	})
	sim.submit_command(0, &"assize_jury_action", {"case_id": cid_nd, "action": "deliberate_verdict"})
	var s0_coin_before_nd := int(sim.get_slot_state(0)["coin_cp"])
	var wr_nd := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid_nd, "writ_kind": "novel_disseisin"})
	var nd_iid := int(wr_nd.get("ledger_item_id", 0))
	var nd_item: ItemModel = ledger.get_item(0, nd_iid)
	var s0_coin_after_nd := int(sim.get_slot_state(0)["coin_cp"])
	var acct2 := sim.verify_accounting_balance()

	_check(bool(wr_nd["ok"]) and int(wr_nd["restitution_cp"]) == 480 \
			and (s0_coin_after_nd - s0_coin_before_nd) == (480 - RoyalAssizeSim.WRIT_SEAL_FEE_CP) \
			and nd_iid > RealmRng.MAX_JSON_SAFE_INT and nd_item != null and nd_item.promoted \
			and int(wr_nd["precedent_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(acct2["ok"]),
		"G4.2: Promoted `$i64` Writ of Novel Disseisin restores +480 cp seized escrow cleanly (-25 cp seal fee, 0 cp drift)",
		"item=0x%s net_delta=+%d cp drift=%d" % [
			RealmRng.to_hex64(nd_iid).substr(0, 10), s0_coin_after_nd - s0_coin_before_nd, int(acct2["drift_cp"])])

	# 3. Wrongful Conviction -> Promoted `$i64` Great-Seal Royal Pardon (quashes conviction + restores fine + NoticeFeed exoneration!)
	var open_wc := sim.submit_command(0, &"assize_open_case", {"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 0})
	var cid_wc := int(open_wc["case_id"])
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": cid_wc, "side": "prosecution", "exhibit_kind": "physical_exhibit",
		"label": "Planted Forged Signet", "weight_bp": 3200, "corroborated": true,
	})
	var v_wc := sim.submit_command(0, &"assize_jury_action", {"case_id": cid_wc, "action": "deliberate_verdict"})
	var s0_before_pardon := int(sim.get_slot_state(0)["coin_cp"])

	# Issue Writ of Habeas Corpus first to compel County Gaol release!
	var wr_hc := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid_wc, "writ_kind": "habeas_corpus"})
	var hc_iid := int(wr_hc.get("ledger_item_id", 0))
	var hc_item: ItemModel = ledger.get_item(0, hc_iid)

	# Now issue Great-Seal Royal Pardon to quash wrongful conviction & refund confiscated fine!
	var wr_rp := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid_wc, "writ_kind": "royal_pardon"})
	var rp_iid := int(wr_rp.get("ledger_item_id", 0))
	var rp_item: ItemModel = ledger.get_item(0, rp_iid)
	var s0_after_pardon := int(sim.get_slot_state(0)["coin_cp"])
	var ts_s0_after := tsim.get_slot_status(0)
	var acct3 := sim.verify_accounting_balance()

	_check(String(v_wc["verdict"]) == "verdict_guilty_convicted" and bool(wr_rp["ok"]) \
			and String(wr_rp["case_status"]) == "quashed_by_royal_pardon" \
			and int(wr_rp["restitution_cp"]) == RoyalAssizeSim.FELONY_FINE_CP \
			and (s0_after_pardon - s0_before_pardon) == (RoyalAssizeSim.FELONY_FINE_CP - RoyalAssizeSim.WRIT_SEAL_FEE_CP * 2) \
			and rp_iid > RealmRng.MAX_JSON_SAFE_INT and rp_item != null and rp_item.promoted \
			and (not bool(ts_s0_after["wanted"])) and int(ts_s0_after["bounty_cp"]) == 0 and bool(acct3["ok"]),
		"G4.3: Great-Seal Royal Pardon ($i64) quashes wrongful conviction, restores %d cp fine & clears TrialSim status (0 cp drift)" % RoyalAssizeSim.FELONY_FINE_CP,
		"pardon=0x%s wanted=%s drift=%d" % [RealmRng.to_hex64(rp_iid).substr(0, 10), str(ts_s0_after["wanted"]), int(acct3["drift_cp"])])

	_check(bool(wr_hc["ok"]) and hc_iid > RealmRng.MAX_JSON_SAFE_INT and hc_item != null and hc_item.promoted \
			and int(sim.get_slot_state(0)["gaol_days_sentenced"]) == 0 and int(ts_s0_after["gaol_days_served"]) == 0,
		"G4.4: Promoted `$i64` Writ of Habeas Corpus compels County Gaol release & halts detention cleanly",
		"habeas=0x%s gaol_days=%d" % [RealmRng.to_hex64(hc_iid).substr(0, 10), int(ts_s0_after["gaol_days_served"])])

	# Negative Controls: duplicate writ reissue & pardon on acquitted/unconvicted case cleanly rejected!
	var nc_dup := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid_nd, "writ_kind": "novel_disseisin"})
	var nc_unconv := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid_nd, "writ_kind": "royal_pardon"})
	_check((not bool(nc_dup["ok"])) and String(nc_dup.get("error", "")) == "writ_already_issued" \
			and (not bool(nc_unconv["ok"])) and String(nc_unconv.get("error", "")) == "case_not_convicted_for_pardon",
		"G4.5 NegControl: duplicate writ reissue & Royal Pardon on unconvicted case cleanly rejected",
		"dup=%s unconv=%s" % [String(nc_dup.get("error", "")), String(nc_unconv.get("error", ""))])

	_digest_parts.append(["g4_writs_emb", RealmRng.to_hex64(nd_iid), RealmRng.to_hex64(rp_iid), RealmRng.to_hex64(hc_iid)])


# ===================================================================== Gate G5: Strict 2P Co-op Courtroom Isolation

func _gate_g5_2p_coop_courtroom_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Courtroom Isolation (Slot 0 Serjeant-at-Law vs Slot 1 Indicted Jury-Briber)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 51)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 117, 1440 * 18)
	ledger.join_player(0, 97001, "Serjeant-at-Law Aldric", "Alderford", "imperial", 2200)
	ledger.join_player(1, 97002, "Corrupt Litigant Malcor", "Alderford", "clanfolk", 1600)

	var sim := RoyalAssizeSim.new(WORLD_SEED + 59, 1440 * 18, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 97001, "Serjeant-at-Law Aldric", 2200, "King's Serjeant-at-Law", "imperial")
	sim.join_slot(1, 97002, "Corrupt Litigant Malcor", 1600, "Corrupt Litigant", "clanfolk")

	var sid0 := sim.active_settlement_id

	# Slot 0: Voir Dire bias challenges -> Corroborating Exhibits -> Clean `verdict_not_guilty` -> `$i64` Writ of Novel Disseisin!
	var s0_open := sim.submit_command(0, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "land_disseisin", "accused_slot": 0, "seized_escrow_cp": 500,
	})
	var s0_cid := int(s0_open["case_id"])
	for s_i in [1, 2, 3]:
		sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": s0_cid, "juror_seat": s_i, "side": "defense"})
	sim.submit_command(0, &"assize_present_evidence", {
		"case_id": s0_cid, "side": "defense", "exhibit_kind": "alibi_deposition",
		"label": "Sworn Freehold Deed & Alibi", "weight_bp": 2600, "alibi_verified": true,
	})
	var s0_verd := sim.submit_command(0, &"assize_jury_action", {"case_id": s0_cid, "action": "deliberate_verdict"})
	var s0_writ := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": s0_cid, "writ_kind": "novel_disseisin"})

	# Snapshot Slot 0 state & NoticeFeed count BEFORE Slot 1 commits Jury Embracery!
	var s0_snap := sim.get_slot_state(0)
	var nf0_before := nf.get_toasts(0).size()

	# Slot 1: Opens separate case -> attempts jury bribery -> `embracery_caught` Mistrial + TrialSim fine + pillory!
	var s1_open := sim.submit_command(1, &"assize_open_case", {
		"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 1,
	})
	var s1_cid := int(s1_open["case_id"])
	var s1_bribe := sim.submit_command(1, &"assize_jury_action", {
		"case_id": s1_cid, "action": "bribe_juror", "juror_seat": 5, "bribe_cp": 150,
	})

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var t0 := tsim.get_slot_status(0)
	var t1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	_check(String(s0_verd["verdict"]) == "verdict_not_guilty" and bool(s0_writ["ok"]) \
			and int(s0_after["coin_cp"]) == int(s0_snap["coin_cp"]) \
			and int(s0_after["embracery_offenses"]) == 0 and (not bool(s0_after["wanted_for_embracery"])) \
			and int(s0_after["pillory_days_sentenced"]) == 0 and int(t0["active_crime_count"]) == 0 \
			and (not bool(t0["wanted"])) and nf.get_toasts(0).size() == nf0_before,
		"G5.1: Slot 0 Serjeant-at-Law wins acquittal + Novel Disseisin (+500 cp) with ZERO fine/crime/notice bleed from Slot 1!",
		"s0_coin=%d s0_crimes=%d s0_toasts=%d" % [int(s0_after["coin_cp"]), int(t0["active_crime_count"]), nf.get_toasts(0).size()])

	_check((not bool(s1_bribe["ok"])) and String(s1_bribe.get("error", "")) == "embracery_caught" \
			and bool(s1_after["wanted_for_embracery"]) and int(s1_after["embracery_offenses"]) == 1 \
			and int(s1_after["pillory_days_sentenced"]) == RoyalAssizeSim.EMBRACERY_PILLORY_DAYS \
			and bool(t1["wanted"]) and int(t1["active_crime_count"]) >= 1 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Slot 1 Corrupt Litigant isolated with `embracery_caught` Mistrial, TrialSim fine & pillory (0 cp drift)",
		"s1_coin=%d s1_wanted=%s s1_pillory=%dd drift=%d" % [
			int(s1_after["coin_cp"]), str(t1["wanted"]), int(s1_after["pillory_days_sentenced"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_2p_isolation", int(s0_after["coin_cp"]), int(s1_after["coin_cp"]), int(t0["active_crime_count"]), int(t1["active_crime_count"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import + Format-3 .rlmsav + Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(131)
	var tsim := _make_trial_sim(WORLD_SEED + 71)
	var ledger := ItemLedger.new(null, WORLD_SEED + 73, 118, 1440 * 24)
	ledger.join_player(0, 98001, "Serjeant Eleanor", "Alderford", "imperial", 2400)
	ledger.join_player(1, 98002, "Briber Oswin", "Alderford", "clanfolk", 1600)

	var sim := RoyalAssizeSim.new(WORLD_SEED + 79, 1440 * 24, 118)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 98001, "Serjeant Eleanor", 2400, "King's Serjeant-at-Law", "imperial")
	sim.join_slot(1, 98002, "Briber Oswin", 1600, "Corrupt Litigant", "clanfolk")

	var sid0 := sim.active_settlement_id
	var o0 := sim.submit_command(0, &"assize_open_case", {"settlement_id": sid0, "case_class": "land_disseisin", "accused_slot": 0, "seized_escrow_cp": 400})
	var cid0 := int(o0["case_id"])
	sim.submit_command(0, &"assize_voir_dire_challenge", {"case_id": cid0, "juror_seat": 1, "side": "defense"})
	sim.submit_command(0, &"assize_present_evidence", {"case_id": cid0, "side": "defense", "exhibit_kind": "legal_precedent", "weight_bp": 2400})
	sim.submit_command(0, &"assize_jury_action", {"case_id": cid0, "action": "deliberate_verdict"})
	var w0 := sim.submit_command(0, &"assize_issue_chancery_writ", {"case_id": cid0, "writ_kind": "novel_disseisin"})
	var wid0 := int(w0["writ_id"])
	var w0_iid := int(w0["ledger_item_id"])

	var o1 := sim.submit_command(1, &"assize_open_case", {"settlement_id": sid0, "case_class": "felony_larceny", "accused_slot": 1})
	var cid1 := int(o1["case_id"])
	sim.submit_command(1, &"assize_jury_action", {"case_id": cid1, "action": "bribe_juror", "juror_seat": 5, "bribe_cp": 120})

	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := RoyalAssizeSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.cases.has(cid0) and sim_json.writs.has(wid0) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (CRIM + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_assize_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_assize_test.rlmsav")
	if tmp_path == "realmgdx_royal_assize_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_assize_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 73, 118, 1440 * 24)
	var unp := RoyalAssizeSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalAssizeSim = unp.get("sim", null)
	var w_rt: ItemModel = restored_ledger.get_item(0, w0_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalAssizeSim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalAssizeSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and w_rt != null and w_rt.item_id == w0_iid and w_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 CRIM + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/politics/judiciary/**!
	var files := _list_gd_files("res://politics/judiciary")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(w0_iid)])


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


@warning_ignore("integer_division")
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
