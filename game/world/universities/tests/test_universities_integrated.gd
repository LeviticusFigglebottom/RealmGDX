extends SceneTree
## Integrated Headless Gate Suite for Medieval Universities, Scholastic Disputations,
## Anatomical Theatres, Degree Charters, Benefit of Clergy & Town-and-Gown Riots
## (`game/world/universities/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/universities/tests/test_universities_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7373737373737373  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 131) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX MEDIEVAL UNIVERSITIES, SCHOLASTIC DISPUTATIONS, ANATOMICAL THEATRES & TOWN-AND-GOWN GATE SUITE ===")

	UniversityScholasticSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_faculties_press_textbooks_and_degrees()
	_gate_g3_disputations_heresy_censure_and_anatomical_theatre()
	_gate_g4_town_and_gown_riots_benefit_of_clergy_and_cessation()
	_gate_g5_strict_2p_coop_isolation_and_zero_drift()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MEDIEVAL UNIVERSITIES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Collegiate Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in UniversityScholasticSim.UNIVERSITY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"univ_hold_disputation", {"university_id": 1, "faculty_id": "trivium_arts"})
	var bad_type := CommandOps.check_args(&"univ_anatomical_demo", {"university_id": "bad_int", "town_id": 1, "subject_label": "Heart"})
	_check(cmds_ok and UniversityScholasticSim.UNIVERSITY_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped University CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [UniversityScholasticSim.UNIVERSITY_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_main := HeraldryGenerator.generate_arms(WORLD_SEED, 701, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "star", "charge_tincture": "gules", "entity_name": "Studium Generale of Valenmere",
	})
	var arms_med := HeraldryGenerator.generate_arms(WORLD_SEED, 702, "hearthfolk", {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "oak", "charge_tincture": "vert", "entity_name": "Faculty of Galenic Medicine",
	})
	var arms_law := HeraldryGenerator.generate_arms(WORLD_SEED, 703, "imperial", {
		"division": "quarterly", "field_primary": "purpure", "field_secondary": "or",
		"charge": "crown", "charge_tincture": "gules", "entity_name": "College of Canon & Civil Law",
	})

	for i in UniversityVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = UniversityVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := UniversityVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 7301 + i * 37,
				"facing": fac,
				"arms": arms_main,
				"arms_left": arms_med,
				"arms_right": arms_law,
			})
			var pad := _make_padded_volume(plan["lot_size"], UniversityVoxelBuilder.GROUND_PAD_DEPTH)
			var res := UniversityVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		var p_a := UniversityVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 7301 + i * 37,
			"arms": arms_main, "arms_left": arms_med, "arms_right": arms_law,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], UniversityVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := UniversityVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], UniversityVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := UniversityVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := UniversityVoxelBuilder.audit_palette(UniversityVoxelBuilder.make_university_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 collegiate builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying crimson academic velvet MUST be caught!
	var nc_p := UniversityVoxelBuilder.plan_for({"diorama_id": &"scholastic_disputation_hall", "seed": 7399, "arms": arms_main})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], UniversityVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := UniversityVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 88, nc_o.z + 12, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"academic_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var bad_audit := UniversityVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying academic velvet cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, LibraryPressSim Textbooks & Degree Ladder

func _gate_g2_chronicle_faculties_press_textbooks_and_degrees() -> void:
	print("\n[Gate G2] Live Chronicle Studium Generale, LibraryPressSim 200-Copy Textbooks, Degree Ladder & $i64 Regalia")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 14)
	ledger.join_player(0, 74100, "Doctor Anselm of Valenmere", "Harrow Ford", "imperial", 6000)

	var lib := LibraryPressSim.new(WORLD_SEED)
	lib.attach_notice_feed(nf)
	lib.attach_item_ledger(ledger)
	lib.sync_from_chronicle(ch)

	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.seed_from_chronicle(ch)

	var sim := UniversityScholasticSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, lib, null, rel, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Doctor Anselm of Valenmere", "imperial", 6000, 74100)

	var seen_facs := {}
	var rot_ok := true
	for uid: int in sim.list_university_ids():
		var u := sim.get_university(uid)
		seen_facs[String(u["lead_faculty"])] = true
		if not bool(HeraldryGenerator.validate_arms(u["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
		var fa: Dictionary = u["faculty_arms"]
		for fid: String in UniversityScholasticSim.FACULTY_ORDER:
			if not fa.has(fid) or not bool(HeraldryGenerator.validate_arms(fa[fid] as Dictionary)["rule_of_tincture_ok"]):
				rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["university_count"]) >= 4 \
		and seen_facs.size() == 4 and rot_ok,
		"G2.1: Bound live Chronicle Studium Generale towns across all 4 faculties & 100% RoT heraldry",
		"univs=%d lead_facs=%d rot=%s" % [int(sync_r["university_count"]), seen_facs.size(), str(rot_ok)])

	var uid_med := sim.university_id_for_faculty("galenic_medicine")
	var mat := sim.submit_command(0, &"univ_matriculate_and_study", {
		"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "matriculate",
	})
	var pr := sim.submit_command(0, &"univ_matriculate_and_study", {
		"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "print_faculty_textbooks", "copies": 200,
	})
	_check(bool(mat["ok"]) and bool(pr["ok"]) and bool(pr["used_live_library_press"]) \
		and int(pr["cost_after_cp"]) * 2 == int(pr["cost_before_cp"]) \
		and int(pr["enrollment_after"]) == int(pr["enrollment_before"]) * 2 \
		and int(pr["edition_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G2.2: Live LibraryPressSim 200-copy faculty textbooks halve copying cost (-50%) & double enrollment (2x)",
		"cost=%d->%d cp enroll=%d->%d ed=0x%s" % [
			int(pr["cost_before_cp"]), int(pr["cost_after_cp"]),
			int(pr["enrollment_before"]), int(pr["enrollment_after"]), RealmRng.to_hex64(int(pr["edition_id"]))])

	# G2.3 NegControl: Trying to skip degrees (UNDERGRADUATE -> MASTER_OF_ARTS or straight to Doctoral Disputation) MUST fail!
	var skip_m := sim.submit_command(0, &"univ_matriculate_and_study", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"action": "advance_degree", "target_degree": UniversityScholasticSim.DEGREE_MASTER,
	})
	var skip_doc := sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"thesis_title": "Premature Doctoral Thesis", "orthodoxy_mode": "orthodox",
	})
	_check((not bool(skip_m["ok"])) and String(skip_m["error"]) == "prereq_degree_missing" \
		and (not bool(skip_doc["ok"])) and String(skip_doc["error"]) == "prereq_degree_missing",
		"G2.3 NegControl: Skipping degree tiers cleanly rejected with prereq_degree_missing",
		"skip_master=%s skip_doc=%s" % [String(skip_m["error"]), String(skip_doc["error"])])

	# G2.4: Full 4-stage academic progression UNDERGRADUATE -> BACHELOR_OF_ARTS -> MASTER_OF_ARTS -> DOCTOR!
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	var ba := sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	var ma := sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	var disp := sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"thesis_title": "On Vascular Circulation and Antiseptic Surgical Triage", "orthodoxy_mode": "natural_philosophy",
	})
	_check(bool(ba["ok"]) and String(ba["degree"]) == UniversityScholasticSim.DEGREE_BACHELOR \
		and bool(ma["ok"]) and String(ma["degree"]) == UniversityScholasticSim.DEGREE_MASTER \
		and bool(disp["ok"]) and String(disp["degree"]) == UniversityScholasticSim.DEGREE_DOCTOR \
		and String(disp["event_code"]) == "disputation_passed",
		"G2.4: Complete 4-Stage Degree Ladder (UNDERGRADUATE -> BACHELOR -> MASTER -> DOCTOR)",
		"ba_fee=%d cp ma_fee=%d cp seal_fee=%d cp" % [int(ba["fee_cp"]), int(ma["fee_cp"]), int(disp["seal_fee_cp"])])

	# G2.5: Promoted `$i64` Wax-Sealed Doctoral Diploma AND Chancellor's Silver Mace in live ItemLedger!
	var mace_r := sim.submit_command(0, &"univ_matriculate_and_study", {
		"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "invest_chancellor_mace",
	})
	var dip_iid := int(disp["diploma_item_id"])
	var mace_iid := int(mace_r.get("chancellor_mace_item_id", 0))
	var dip_it := ledger.get_item(0, dip_iid)
	var mace_it := ledger.get_item(0, mace_iid)
	var acct := sim.audit_copper_accounting()
	_check(dip_iid > RealmRng.MAX_JSON_SAFE_INT and mace_iid > RealmRng.MAX_JSON_SAFE_INT \
		and dip_it != null and dip_it.promoted and mace_it != null and mace_it.promoted \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G2.5: Promoted $i64 Wax-Sealed Doctoral Diploma & Chancellor's Silver Mace minted (0 cp drift)",
		"diploma=0x%s mace=0x%s drift=%d" % [RealmRng.to_hex64(dip_iid), RealmRng.to_hex64(mace_iid), int(acct["total_drift_cp"])])

	_digest_parts.append(["g2_degrees_press", sim.state_hash(), RealmRng.to_hex64(dip_iid), RealmRng.to_hex64(mace_iid)])


# ===================================================================== Gate G3: Disputation Heresy Guard & Anatomical Theatre

func _gate_g3_disputations_heresy_censure_and_anatomical_theatre() -> void:
	print("\n[Gate G3] Scholastic Disputation Heresy Censure (ReligionMythsSim) & Anatomical Theatre (PlagueMedicineSim)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 14)
	ledger.join_player(0, 74200, "Dean Hildegard", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 74201, "Goliard Malcor", "Ashcombe", "hearthfolk", 4000)

	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.seed_from_chronicle(ch)

	var plague := PlagueMedicineSim.new(WORLD_SEED, 1440 * 14, 105)
	plague.attach_notice_feed(nf)
	plague.bind_trade_network(ch)

	var sim := UniversityScholasticSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, plague, rel, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Dean Hildegard", "imperial", 6000, 74200)
	sim.register_slot(1, "Goliard Malcor", "hearthfolk", 4000, 74201)

	var uid_med := sim.university_id_for_faculty("galenic_medicine")
	var uid_phil := sim.university_id_for_faculty("natural_philosophy")
	var med_town_id := int(sim.get_university(uid_med)["settlement_id"])
	if not plague.towns.has(med_town_id):
		med_town_id = plague.list_town_ids()[0]
	plague.seed_outbreak(med_town_id, "crimson_plague", 28)

	# Slot 0 progresses to MASTER_OF_ARTS in Galenic Medicine -> defends orthodox natural-philosophy thesis!
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "matriculate"})
	for _l in range(2):
		sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	for _l in range(2):
		sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	var orth := sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"thesis_title": "Harmony of Galenic Anatomy with Natural Creation", "orthodoxy_mode": "orthodox",
	})
	_check(bool(orth["ok"]) and String(orth["event_code"]) == "disputation_passed" \
		and bool(orth["used_live_religion_sim"]) and int(orth["schism_pressure"]) < 200 \
		and int(orth["diploma_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G3.1: Orthodox Scholastic Disputation triumphs cleanly against live ReligionMythsSim",
		"pressure=%d diploma=0x%s" % [int(orth["schism_pressure"]), RealmRng.to_hex64(int(orth["diploma_item_id"]))])

	# Slot 1 defends heterodox proposition -> live ReligionMythsSim Theological Censure (`thesis_censured_retract`)!
	sim.submit_command(1, &"univ_matriculate_and_study", {"university_id": uid_phil, "faculty_id": "natural_philosophy", "action": "matriculate"})
	var het := sim.submit_command(1, &"univ_hold_disputation", {
		"university_id": uid_phil, "faculty_id": "natural_philosophy",
		"thesis_title": "Eternal Uncreated Matter Denying the Afterlife", "orthodoxy_mode": "heterodox",
	})
	_check(bool(het["ok"]) and String(het["event_code"]) == "thesis_censured_retract" \
		and bool(het["censured"]) and bool(het["retraction_required"]) and bool(het["used_live_religion_sim"]) \
		and int(het["accusation_id"]) > RealmRng.MAX_JSON_SAFE_INT and int(het["diploma_item_id"]) == 0 \
		and int(het["fine_paid_cp"]) == UniversityScholasticSim.CENSURE_PENANCE_FINE_CP,
		"G3.2: Heterodox thesis triggers live ReligionMythsSim Theological Censure (thesis_censured_retract, no diploma)",
		"pressure=%d verdict=%s acc=0x%s fine=%d cp" % [
			int(het["schism_pressure"]), String(het["heresy_verdict"]),
			RealmRng.to_hex64(int(het["accusation_id"])), int(het["fine_paid_cp"])])

	# G3.3: Slot 0 leads live Anatomical Theatre demonstration -> +1800 bp surgical efficacy + PlagueMedicineSim uplift + $i64 Guild Surgeon License!
	var demo := sim.submit_command(0, &"univ_anatomical_demo", {
		"university_id": uid_med, "town_id": med_town_id, "subject_label": "Cardiovascular & Suture Anatomy",
	})
	var lic_iid := int(demo.get("surgeon_license_item_id", 0))
	var lic_item := ledger.get_item(0, lic_iid)
	_check(bool(demo["ok"]) and bool(demo["used_live_plague_sim"]) \
		and int(demo["surgical_efficacy_uplift_bp"]) == 1800 \
		and int(demo["surgical_efficacy_after_bp"]) == int(demo["surgical_efficacy_before_bp"]) + 1800 \
		and int(demo["plague_cfr_after_bp"]) < int(demo["plague_cfr_before_bp"]) \
		and int(demo["plague_gamma_after_bp"]) > int(demo["plague_gamma_before_bp"]) \
		and lic_iid > RealmRng.MAX_JSON_SAFE_INT and lic_item != null and lic_item.promoted,
		"G3.3: Anatomical Theatre raises surgical cure efficacy +1800 bp on live PlagueMedicineSim & qualifies $i64 Guild Surgeon License",
		"eff=%d->%d bp CFR=%d->%d bp gamma=%d->%d bp lic=0x%s" % [
			int(demo["surgical_efficacy_before_bp"]), int(demo["surgical_efficacy_after_bp"]),
			int(demo["plague_cfr_before_bp"]), int(demo["plague_cfr_after_bp"]),
			int(demo["plague_gamma_before_bp"]), int(demo["plague_gamma_after_bp"]),
			RealmRng.to_hex64(lic_iid)])

	# G3.4 NegControl: Unqualified non-Galenic undergraduate rejected from Anatomical Theatre certification!
	var bad_demo := sim.submit_command(1, &"univ_anatomical_demo", {
		"university_id": uid_med, "town_id": med_town_id, "subject_label": "Unqualified Dissection",
	})
	_check((not bool(bad_demo["ok"])) and String(bad_demo["error"]) == "medical_qualification_required",
		"G3.4 NegControl: Unqualified scholar rejected from Anatomical Theatre licensing",
		"err=%s" % String(bad_demo["error"]))

	_digest_parts.append(["g3_heresy_anatomy", sim.state_hash(), RealmRng.to_hex64(lic_iid)])


# ===================================================================== Gate G4: Town-and-Gown Riots, Benefit of Clergy & Cessation Strike

func _gate_g4_town_and_gown_riots_benefit_of_clergy_and_cessation() -> void:
	print("\n[Gate G4] Town-and-Gown Riots, Benefit of Clergy (TrialSim), Cessation Strike (-60% Rev) & Reparations Charter")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var t_sim := TrialSim.new(cc, WORLD_SEED)
	t_sim.notice_feed = nf

	var sim := UniversityScholasticSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, null, null, null, t_sim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Rowdy Goliard Wat", "hearthfolk", 4000, 74300)
	sim.register_slot(1, "Unenrolled Townsman", "hearthfolk", 2000, 74301)

	var uid := sim.university_id_for_faculty("trivium_arts")
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "trivium_arts", "action": "matriculate"})

	# G4.1: Tavern brawl sparks Town-and-Gown Riot + live TrialSim Bailiff arrest (`crown_watch`) + NoticeFeed!
	var riot := sim.submit_command(0, &"univ_riot_and_clergy_plea", {"university_id": uid, "action": "spark_tavern_brawl"})
	var toasts_riot := nf.get_toasts(0).size()
	_check(bool(riot["ok"]) and String(riot["event_code"]) == "town_and_gown_riot" \
		and bool(riot["used_live_trial_sim"]) and t_sim.active_trials_by_slot.has(0) \
		and String((t_sim.active_trials_by_slot[0] as Dictionary)["jurisdiction"]) == "crown_watch" \
		and toasts_riot >= 1,
		"G4.1: Tavern brawl sparks Town-and-Gown Riot, live TrialSim crown_watch arrest & NoticeFeed alerts",
		"trial_id=%d tension=%d bp toasts=%d" % [int(riot["trial_id"]), int(riot["town_gown_tension_bp"]), toasts_riot])

	# G4.2: Benefit of Clergy overrules Town Bailiff -> transfers live TrialSim docket to university_proctor!
	# Plus negative control: unenrolled townsman (Slot 1) CANNOT invoke Benefit of Clergy!
	var non_scholar := sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid, "action": "invoke_benefit_of_clergy"})
	var clergy := sim.submit_command(0, &"univ_riot_and_clergy_plea", {"university_id": uid, "action": "invoke_benefit_of_clergy"})
	var docket: Dictionary = clergy.get("trial_docket", {})
	_check((not bool(non_scholar["ok"])) and String(non_scholar["error"]) == "not_matriculated_scholar" \
		and bool(clergy["ok"]) and String(clergy["event_code"]) == "chancellor_court_jurisdiction" \
		and bool(clergy["bailiff_overruled"]) and bool(clergy["used_live_trial_sim"]) \
		and String(clergy["transferred_jurisdiction"]) == "university_proctor" \
		and String(docket.get("jurisdiction", "")) == "university_proctor" \
		and bool(clergy["townsfolk_infuriated"]),
		"G4.2: Benefit of Clergy overrules Town Bailiff (TrialSim -> university_proctor) & non-scholar rejected",
		"non_sch=%s verdict=%s tension=%d bp" % [
			String(non_scholar["error"]), String(clergy["proctor_verdict"]), int(clergy["town_gown_tension_bp"])])

	# G4.3: Mayor violates scholar privileges -> University Cessation Strike slashes town revenue -60%!
	var viol := sim.submit_command(0, &"univ_riot_and_clergy_plea", {"university_id": uid, "action": "mayor_violate_privileges"})
	var cess := sim.submit_command(0, &"univ_cessation_charter", {"university_id": uid, "action": "declare_cessation_strike"})
	var wk1 := sim.submit_command(0, &"univ_cessation_charter", {"university_id": uid, "action": "step_cessation_week"})
	var wk2 := sim.submit_command(0, &"univ_cessation_charter", {"university_id": uid, "action": "step_cessation_week"})
	_check(bool(viol["ok"]) and bool(cess["ok"]) and String(cess["event_code"]) == "university_cessation_strike" \
		and int(cess["revenue_drop_bp"]) == 6000 and int(cess["town_revenue_mult_bp"]) == 4000 \
		and int(cess["weekly_revenue_before_cp"]) == 1000 and int(cess["weekly_revenue_after_cp"]) == 400 \
		and int(cess["hostel_occupancy_bp"]) == 0 and int(wk1["weekly_loss_cp"]) == 600 \
		and int(wk2["cumulative_lost_revenue_cp"]) == 1200,
		"G4.3: University Cessation Strike empties hostels & slashes town tavern/bookshop revenue exact -60%",
		"rev=%d->%d cp/wk 2wk_loss=%d cp" % [
			int(cess["weekly_revenue_before_cp"]), int(cess["weekly_revenue_after_cp"]), int(wk2["cumulative_lost_revenue_cp"])])

	# G4.4: Apology & Reparations Charter restores 100% revenue, pays 600 cp reparations with 0 cp drift!
	var chest_before := int(sim.get_university(uid)["chest_cp"])
	var town_before := int(sim.get_university(uid)["town_treasury_cp"])
	var rep := sim.submit_command(0, &"univ_cessation_charter", {"university_id": uid, "action": "sign_reparations_charter"})
	var acct := sim.audit_copper_accounting()
	_check(bool(rep["ok"]) and String(rep["event_code"]) == "reparations_charter_signed" \
		and (not bool(rep["cessation_active"])) and int(rep["town_revenue_mult_bp"]) == 10000 \
		and int(rep["restored_weekly_revenue_cp"]) == 1000 \
		and int(rep["reparations_paid_cp"]) == UniversityScholasticSim.MAYOR_REPARATIONS_CP \
		and int(rep["university_chest_cp"]) == chest_before + UniversityScholasticSim.MAYOR_REPARATIONS_CP \
		and int(rep["town_treasury_cp"]) == town_before - UniversityScholasticSim.MAYOR_REPARATIONS_CP \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G4.4: Reparations Charter settles Cessation Strike (600 cp transferred, 100% revenue restored, 0 cp drift)",
		"charter=0x%s drift=%d cp" % [RealmRng.to_hex64(int(rep["charter_id"])), int(acct["total_drift_cp"])])

	_digest_parts.append(["g4_riot_cessation", sim.state_hash(), RealmRng.to_hex64(int(rep["charter_id"]))])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation & Zero Copper Drift

func _gate_g5_strict_2p_coop_isolation_and_zero_drift() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Regent Doctor vs Slot 1 Censured Rioter)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 14)
	ledger.join_player(0, 74400, "Dean Anselm (Regent Doctor)", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 74401, "Goliard Piers (Rioter)", "Ashcombe", "hearthfolk", 4500)

	var lib := LibraryPressSim.new(WORLD_SEED)
	lib.attach_notice_feed(nf)
	lib.attach_item_ledger(ledger)
	lib.sync_from_chronicle(ch)
	var plague := PlagueMedicineSim.new(WORLD_SEED, 1440 * 14, 105)
	plague.attach_notice_feed(nf)
	plague.bind_trade_network(ch)
	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.seed_from_chronicle(ch)
	var cc := CcData.new(true)
	var t_sim := TrialSim.new(cc, WORLD_SEED)
	t_sim.notice_feed = nf

	var sim := UniversityScholasticSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, lib, plague, rel, t_sim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Dean Anselm (Regent Doctor)", "imperial", 6000, 74400)
	sim.register_slot(1, "Goliard Piers (Rioter)", "hearthfolk", 4500, 74401)

	var uid_med := sim.university_id_for_faculty("galenic_medicine")
	var uid_arts := sim.university_id_for_faculty("trivium_arts")
	var med_town_id := int(sim.get_university(uid_med)["settlement_id"])
	if not plague.towns.has(med_town_id):
		med_town_id = plague.list_town_ids()[0]
	plague.seed_outbreak(med_town_id, "crimson_plague", 24)

	# Slot 0: Prints 200-copy textbooks, progresses to DOCTOR, leads Anatomical Theatre (+1800 bp + Surgeon License), invested with Silver Mace!
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "matriculate"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "print_faculty_textbooks", "copies": 200})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	sim.submit_command(0, &"univ_anatomical_demo", {"university_id": uid_med, "town_id": med_town_id, "subject_label": "Pulmonary Anatomy"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid_med, "faculty_id": "galenic_medicine",
		"thesis_title": "De Motu Cordis et Chirurgia", "orthodoxy_mode": "natural_philosophy",
	})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid_med, "faculty_id": "galenic_medicine", "action": "invest_chancellor_mace"})

	# Snapshot Slot 0 BEFORE Slot 1 commits heresy, starts a Town-and-Gown Riot, invokes Benefit of Clergy & triggers Cessation Strike!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1: Matriculates -> heterodox thesis censured -> tavern riot -> Benefit of Clergy -> Mayor violation -> Cessation Strike!
	sim.submit_command(1, &"univ_matriculate_and_study", {"university_id": uid_arts, "faculty_id": "trivium_arts", "action": "matriculate"})
	sim.submit_command(1, &"univ_hold_disputation", {
		"university_id": uid_arts, "faculty_id": "trivium_arts",
		"thesis_title": "Abolition of Tithes & Ecclesiastical Canons", "orthodoxy_mode": "heterodox",
	})
	sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "spark_tavern_brawl"})
	sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "invoke_benefit_of_clergy"})
	sim.submit_command(1, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "mayor_violate_privileges"})
	sim.submit_command(1, &"univ_cessation_charter", {"university_id": uid_arts, "action": "declare_cessation_strike"})

	var s0_hash_after_s1 := sim.slot_hash(0)
	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)

	# Slot 0 Regent Doctor now brokers Town-and-Gown peace cleanly!
	var peace := sim.submit_command(0, &"univ_riot_and_clergy_plea", {"university_id": uid_arts, "action": "broker_peace"})

	_check(s0_hash_before == s0_hash_after_s1 and int(s0_after["coin_cp"]) == s0_coin_before \
		and (not bool(s0_after["censured"])) and int(s0_after["fines_paid_cp"]) == 0 \
		and int(s0_after["riot_instigated_count"]) == 0 and String(s0_after["degree"]) == UniversityScholasticSim.DEGREE_DOCTOR \
		and bool(s1_after["censured"]) and int(s1_after["censured_theses_count"]) == 1 \
		and int(s1_after["fines_paid_cp"]) == UniversityScholasticSim.CENSURE_PENANCE_FINE_CP + UniversityScholasticSim.PROCTOR_CURFEW_FINE_CP \
		and int(s1_after["benefit_of_clergy_invoked"]) == 1 and int(s1_after["doctoral_diploma_item_id"]) == 0 \
		and bool(peace["ok"]) and int(sim.get_slot_state(0)["peaces_brokered"]) == 1,
		"G5.1: Strict 2P Co-op Isolation — Slot 1 censure, fines & riot have ZERO bleed into Slot 0 (bit-identical hash)",
		"s0_hash_preserved=%s s1_fines=%d cp s0_fines=%d cp peace_broker=%d" % [
			str(s0_hash_before == s0_hash_after_s1), int(s1_after["fines_paid_cp"]),
			int(s0_after["fines_paid_cp"]), int(sim.get_slot_state(0)["peaces_brokered"])])

	var acct := sim.audit_copper_accounting()
	_check(bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G5.2: Exact zero-drift copper accounting across both players, universities, town treasuries & sinks",
		"init=%d cp cur=%d cp drift=%d cp" % [int(acct["initial_total_cp"]), int(acct["current_total_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash(), s0_hash_before, sim.slot_hash(1)])


# ===================================================================== Gate G6: Format-3 .rlmsav Lossless $i64 & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export/import, SaveGame Format-3 .rlmsav Binary Envelope & Static Hygiene")
	var ch := _make_live_chronicle(131)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 14)
	ledger.join_player(0, 74500, "Dean Anselm", "Harrow Ford", "imperial", 6000)

	var sim := UniversityScholasticSim.new(WORLD_SEED)
	sim.attach_subsystems(null, ledger, null, null, null, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Dean Anselm", "imperial", 6000, 74500)
	sim.register_slot(1, "Goliard Piers", "hearthfolk", 4000, 74501)

	var uid := sim.university_id_for_faculty("galenic_medicine")
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "matriculate"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "print_faculty_textbooks", "copies": 200})
	for _l in range(2):
		sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	for _l in range(2):
		sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "attend_lecture"})
	sim.submit_command(0, &"univ_matriculate_and_study", {"university_id": uid, "faculty_id": "galenic_medicine", "action": "advance_degree"})
	var disp := sim.submit_command(0, &"univ_hold_disputation", {
		"university_id": uid, "faculty_id": "galenic_medicine",
		"thesis_title": "On Fever and Surgical Asepsis", "orthodoxy_mode": "orthodox",
	})
	var orig_hash := sim.state_hash()
	var dip_id := int(disp["diploma_item_id"])

	# G6.1: export_state_dict / import_state_dict lossless $i64 + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := UniversityScholasticSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["press_paper_sink_cp"] = int(bad_snap["press_paper_sink_cp"]) + 999
	var bad_imp := UniversityScholasticSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and uid > RealmRng.MAX_JSON_SAFE_INT and dip_id > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.universities.has(uid) and int(sim2.get_slot_state(0)["doctoral_diploma_item_id"]) == dip_id \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s uid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(uid), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := UniversityScholasticSim.unpack_format3_envelope(env_bytes)
	var restored: UniversityScholasticSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := UniversityScholasticSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := UniversityScholasticSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/world/universities/**
	var files := _list_gd_files("res://world/universities")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(uid), RealmRng.to_hex64(dip_id)])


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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
