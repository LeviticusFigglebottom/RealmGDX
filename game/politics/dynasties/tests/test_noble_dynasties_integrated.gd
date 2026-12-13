extends SceneTree
## Integrated Headless Gate Suite for Noble Dynasties, Marriage Alliances, Heraldic Quartering,
## Inheritance Laws & Succession Wars (`game/politics/dynasties/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://politics/dynasties/tests/test_noble_dynasties_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9393939393939393  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX NOBLE DYNASTIES, HERALDIC QUARTERING & SUCCESSION WARS GATE SUITE ===")

	NobleDynastySim.ensure_commands_registered()

	_gate_g1_commands_and_16_court_dioramas()
	_gate_g2_chronicle_marriages_quartered_heraldry_and_neg_controls()
	_gate_g3_all_four_medieval_inheritance_laws()
	_gate_g4_religion_intrigue_mercenary_couplings_and_succession_wars()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== NOBLE DYNASTIES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: CommandOps + 4x4=16 Regal Court Dioramas

func _gate_g1_commands_and_16_court_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Dynasty CommandOps & 4 Regal Court Voxel Dioramas x 4 Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in NobleDynastySim.DYNASTY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"dynasty_broker_marriage", {"sire_id": 1})
	_check(cmds_ok and NobleDynastySim.DYNASTY_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Noble Dynasty CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [NobleDynastySim.DYNASTY_COMMANDS.size(), bad_args])

	var sire_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 1001, "imperial", {
		"division": "plain", "field_primary": "gules", "charge": "lion", "charge_tincture": "or", "entity_name": "House Aldwin",
	})
	var dam_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 1002, "hearthfolk", {
		"division": "plain", "field_primary": "azure", "charge": "eagle", "charge_tincture": "argent", "entity_name": "House Valen",
	})
	var q_arms := NobleDynastySim.marshal_marital_arms(sire_arms, dam_arms, "quarterly")

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in DynastyCourtVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = DynastyCourtVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := DynastyCourtVoxelBuilder.plan_for({
				"assembly_id": aid,
				"seed": 7100 + i * 41,
				"facing": fac,
				"quartered_arms": q_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH)
			var res := DynastyCourtVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := DynastyCourtVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 41, "quartered_arms": q_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := DynastyCourtVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := DynastyCourtVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1 4-way %-34s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 regal court diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := DynastyCourtVoxelBuilder.plan_for({"assembly_id": &"royal_throne_and_homage_dais", "seed": 7199, "quartered_arms": q_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], DynastyCourtVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := DynastyCourtVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var marble_id: int = pal.groups[&"marble_white"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 70, nc_o.z + 55, marble_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, marble_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"royal_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.55  # Inject forbidden cloth sway!
	var cloth_neg := DynastyCourtVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Anchoring, Marriages, Quartered Heraldry & NegControls

func _gate_g2_chronicle_marriages_quartered_heraldry_and_neg_controls() -> void:
	print("\n[Gate G2] Live Chronicle Anchoring, Marriage Dowry (0 cp drift), $i64 Charter, Quartered Heraldry & Negative Controls")
	var ch := _make_live_chronicle(109)
	var sim := NobleDynastySim.new(WORLD_SEED, 4320, 312)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 312, 4320)
	ledger.join_player(0, 81001, "King Aldwin IV", "Highcrown", "imperial", 5000)
	sim.attach_subsystems(nf, ledger)
	sim.join_slot(0, 81001, "King Aldwin IV", 5000, "imperial")

	var sync_r := sim.sync_from_chronicle(ch)
	var rids := sim.list_realm_ids()
	_check(bool(sync_r["ok"]) and sim.chronicle_bound and int(sync_r["realms_loaded"]) >= 2 and int(sync_r["fiefs_loaded"]) >= 2,
		"G2.1: Live C++ Chronicle realms, royal houses & fiefs anchored deterministically",
		"realms=%d houses=%d fiefs=%d" % [int(sync_r["realms_loaded"]), int(sync_r["houses_loaded"]), int(sync_r["fiefs_loaded"])])

	# Register two distinct royal houses with vivid contrasting 100% Rule-of-Tincture arms for crystal-clear quartering proof!
	var r0 := rids[0]
	sim.assign_realm_slot(r0, 0)
	var h_sire_r := sim.register_house({
		"name": "House Aldwin",
		"culture_id": "imperial",
		"owner_slot": 0,
		"realm_id": r0,
		"treasury_cp": 2500,
		"arms": {"division": "plain", "field_primary": "gules", "field_secondary": "gules", "charge": "lion", "charge_tincture": "or", "rim_metal": "or"},
	})
	var h_dam_r := sim.register_house({
		"name": "House Valen",
		"culture_id": "hearthfolk",
		"realm_id": rids[1],
		"treasury_cp": 1800,
		"arms": {"division": "plain", "field_primary": "azure", "field_secondary": "azure", "charge": "eagle", "charge_tincture": "argent", "rim_metal": "argent"},
	})
	var h_sire := int(h_sire_r["house_id"])
	var h_dam := int(h_dam_r["house_id"])

	var sire_id := int(sim.register_noble({"name": "King Aldwin IV", "sex": "male", "birth_year": 282, "house_id": h_sire, "realm_id": r0})["noble_id"])
	var dam_id := int(sim.register_noble({"name": "Lady Isolde Valen", "sex": "female", "birth_year": 286, "house_id": h_dam, "realm_id": rids[1]})["noble_id"])
	var dowry_fief_id := int(sim.register_fief({"name": "Valenmarch Barony", "realm_id": rids[1], "holder_noble_id": dam_id, "annual_tax_cp": 340})["fief_id"])

	var coin_before := sim.total_system_coin_cp()
	var m_res := sim.submit_command(0, &"dynasty_broker_marriage", {
		"sire_id": sire_id,
		"dam_id": dam_id,
		"dowry_cp": 650,
		"dowry_fief_id": dowry_fief_id,
		"marshal_mode": "quarterly",
	})
	var coin_after := sim.total_system_coin_cp()
	var charter_id := int(m_res.get("charter_item_id", 0))
	var charter_item: ItemModel = ledger.get_item(0, charter_id)
	var cap_sid := int(sim.get_realm(r0)["capital_settlement_id"])
	var board_0 := nf.get_notice_board(0, cap_sid)
	var has_pact_notice := false
	for b_row: Dictionary in board_0:
		if String(b_row.get("text", "")).contains("Royal Marriage Pact"):
			has_pact_notice = true

	_check(bool(m_res["ok"]) and coin_before == coin_after and int(m_res["coin_drift_cp"]) == 0 \
			and bool(m_res["fief_transferred"]) and int(sim.get_fief(dowry_fief_id)["holder_noble_id"]) == sire_id \
			and charter_id > RealmRng.MAX_JSON_SAFE_INT and charter_item != null and charter_item.promoted \
			and has_pact_notice,
		"G2.2: Marriage treaty sealed with 0 cp dowry drift, fief transferred, promoted $i64 Charter minted & NoticeFeed surfaced",
		"dowry=650cp drift=%d charter=0x%s" % [coin_after - coin_before, RealmRng.to_hex64(charter_id).substr(0, 12)])

	# Quartered & Impaled 2D Heater Shield pixel proof!
	var q_arms: Dictionary = m_res["marshalled_arms"]
	var q_val := NobleDynastySim.validate_marshalled_arms(q_arms)
	var q_img := NobleDynastySim.render_marshalled_shield_image(q_arms, 128, 152)
	var px_audit := NobleDynastySim.verify_quartered_shield_pixels(q_img)
	var imp_arms := NobleDynastySim.marshal_marital_arms(
		sim.get_house(h_sire)["arms"] as Dictionary,
		sim.get_house(h_dam)["arms"] as Dictionary,
		"impaled"
	)
	var imp_img := NobleDynastySim.render_marshalled_shield_image(imp_arms, 128, 152)
	var imp_sha := HeraldryGenerator.image_sha256(imp_img)
	_check(bool(q_val["rule_of_tincture_ok"]) and bool(px_audit["ok"]) \
			and int(px_audit["diff_q1_q2"]) >= 45 and int(px_audit["diff_q4_q3"]) >= 45 \
			and String(px_audit["sha256"]) != imp_sha and String(q_arms["blazon"]).begins_with("Quarterly:"),
		"G2.3: Quartered Marital Arms (Q1/Q4 Sire vs Q2/Q3 Dam) 100% Rule-of-Tincture & pixel-verified + distinct Impaled shield",
		"dQ1Q2=%d dQ4Q3=%d dQ1Q4=%d sha=%s" % [
			int(px_audit["diff_q1_q2"]), int(px_audit["diff_q4_q3"]), int(px_audit["diff_q1_q4"]), String(px_audit["sha256"]).substr(0, 12)])

	# Multi-generation heir born bearing Quartered Arms + NegControl rejecting RoT-violating arms!
	var heir_r := sim.produce_heir(int(m_res["marriage_id"]), "Princess Elara Aldwin", "female", {"birth_year": 304})
	var heir_id := int(heir_r.get("heir_id", 0))
	var heir_d := sim.get_noble(heir_id)
	var bad_rot := NobleDynastySim.marshal_marital_arms(
		{"division": "plain", "field_primary": "gules", "charge": "lion", "charge_tincture": "azure"},
		sim.get_house(h_dam)["arms"] as Dictionary,
		"quarterly"
	)
	_check(bool(heir_r["ok"]) and int(heir_d["father_id"]) == sire_id and int(heir_d["mother_id"]) == dam_id \
			and String((heir_d["marshalled_arms"] as Dictionary).get("arms_hash", "")) == String(q_arms["arms_hash"]) \
			and (not bool(bad_rot["ok"])) and String(bad_rot["error"]) == "sire_arms_rule_of_tincture_invalid",
		"G2.4: Named heir born bearing parent Quartered Arms & RoT-violating marshalling rejected",
		"heir=%s rot_err=%s" % [String(heir_d["name"]), String(bad_rot["error"])])

	# NEGATIVE CONTROL #1: Cannot marry an already-married noble (`already_married`)!
	var third_noble := int(sim.register_noble({"name": "Lady Rowan", "sex": "female", "birth_year": 290, "house_id": h_dam, "realm_id": rids[1]})["noble_id"])
	var nc_married := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": sire_id, "dam_id": third_noble, "dowry_cp": 100})
	_check((not bool(nc_married["ok"])) and String(nc_married.get("error", "")) == "already_married" and sim.total_system_coin_cp() == coin_after,
		"G2.5 NegControl: Already-married noble cleanly rejected with already_married (0 coin mutation)",
		"err=%s" % String(nc_married.get("error", "")))

	# NEGATIVE CONTROL #2: Cannot marry immediate kin (`consanguinity_forbidden`: sibling, parent-child, grandparent)!
	var son_id := int(sim.produce_heir(int(m_res["marriage_id"]), "Prince Godwin Aldwin", "male", {"birth_year": 306})["heir_id"])
	var nc_sib := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": son_id, "dam_id": heir_id, "dowry_cp": 50})
	var nc_par := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": sire_id, "dam_id": heir_id, "dowry_cp": 50})
	var grand_id := int(sim.register_noble({"name": "Granddaughter Lyra", "sex": "female", "birth_year": 322, "house_id": h_sire, "realm_id": r0, "mother_id": heir_id})["noble_id"])
	var nc_gp := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": sire_id, "dam_id": grand_id, "dowry_cp": 50})
	_check(String(nc_sib.get("error", "")) == "consanguinity_forbidden" \
			and String(nc_par.get("error", "")) == "consanguinity_forbidden" \
			and String(nc_gp.get("error", "")) == "consanguinity_forbidden",
		"G2.6 NegControl: Sibling, parent-child & grandparent consanguinity strictly blocked (consanguinity_forbidden)",
		"sib=%s par=%s gp=%s" % [nc_sib.get("error", ""), nc_par.get("error", ""), nc_gp.get("error", "")])

	_digest_parts.append(["g2_marriage_quartered", String(px_audit["sha256"]).substr(0, 16), imp_sha.substr(0, 16), RealmRng.to_hex64(charter_id)])


# ===================================================================== Gate G3: All 4 Medieval Inheritance Laws

func _gate_g3_all_four_medieval_inheritance_laws() -> void:
	print("\n[Gate G3] All 4 Medieval Inheritance Laws Evaluated on Shared Multi-Heir Dynasty Tree")
	var sim := NobleDynastySim.new(WORLD_SEED + 23, 5760, 320)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.join_slot(0, 82001, "King Aldwin IV", 6000, "imperial")

	var h_royal := int(sim.register_house({"name": "House Aldwin", "owner_slot": 0, "treasury_cp": 2000})["house_id"])
	var h_cadet := int(sim.register_house({"name": "House Blackford", "treasury_cp": 1400})["house_id"])
	var h_el1 := int(sim.register_house({"name": "House Thornwall", "treasury_cp": 1100})["house_id"])
	var h_el2 := int(sim.register_house({"name": "House Ashmere", "treasury_cp": 1100})["house_id"])
	var h_el3 := int(sim.register_house({"name": "House Greykeep", "treasury_cp": 1100})["house_id"])

	var rid := int(sim.register_realm({"name": "Kingdom of Aldwin", "owner_slot": 0, "ruling_house_id": h_royal, "capital_settlement_id": 201})["realm_id"])
	var king_id := int(sim.register_noble({"name": "King Aldwin IV", "sex": "male", "birth_year": 270, "house_id": h_royal, "realm_id": rid})["noble_id"])
	(sim.realms[rid] as Dictionary)["sovereign_id"] = king_id

	# 4 Crown Demesne Fiefs held by King Aldwin IV!
	var f_cap := int(sim.register_fief({"name": "Highcrown Keep", "realm_id": rid, "holder_noble_id": king_id, "is_capital": true, "annual_tax_cp": 600})["fief_id"])
	var f_sil := int(sim.register_fief({"name": "Silverford", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 420})["fief_id"])
	var f_oak := int(sim.register_fief({"name": "Oakwatch", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 320})["fief_id"])
	var f_est := int(sim.register_fief({"name": "Eastmarch", "realm_id": rid, "holder_noble_id": king_id, "annual_tax_cp": 240})["fief_id"])

	# Shared 3-Child Dynasty Tree + High-Standing Witan Elector Candidate:
	#   1. Princess Elara (female, b.295 — ELDEST child!)
	#   2. Prince Godwin  (male,   b.298 — ELDEST MALE child!)
	#   3. Prince Rowan   (male,   b.302 — youngest child)
	#   4. Duke Oswin     (cadet cousin, high standing + backed by Witan electors & gold gifts!)
	var elara := int(sim.register_noble({"name": "Princess Elara", "sex": "female", "birth_year": 295, "house_id": h_royal, "realm_id": rid, "father_id": king_id, "standing_bp": 6600, "legitimacy_bp": 7800})["noble_id"])
	var godwin := int(sim.register_noble({"name": "Prince Godwin", "sex": "male", "birth_year": 298, "house_id": h_royal, "realm_id": rid, "father_id": king_id, "standing_bp": 6300, "legitimacy_bp": 7600})["noble_id"])
	var rowan := int(sim.register_noble({"name": "Prince Rowan", "sex": "male", "birth_year": 302, "house_id": h_royal, "realm_id": rid, "father_id": king_id, "standing_bp": 5800, "legitimacy_bp": 7400})["noble_id"])
	var oswin := int(sim.register_noble({"name": "Duke Oswin Blackford", "sex": "male", "birth_year": 288, "house_id": h_cadet, "realm_id": rid, "standing_bp": 8400, "legitimacy_bp": 7900})["noble_id"])

	sim.register_witan_elector(rid, h_el1, {oswin: 1800, elara: 400, godwin: 200})
	sim.register_witan_elector(rid, h_el2, {oswin: 1600, elara: 300, godwin: 200})
	sim.register_witan_elector(rid, h_el3, {elara: 700, oswin: 200, godwin: 100})

	var coin_pre_gift := sim.total_system_coin_cp()
	var lob := sim.lobby_witan_elector(0, rid, h_el3, oswin, 350)
	var coin_post_gift := sim.total_system_coin_cp()

	# Evaluate ALL 4 laws on this exact same tree!
	var ev_agn := sim.evaluate_succession(rid, "agnatic_primogeniture")
	var ev_abs := sim.evaluate_succession(rid, "absolute_primogeniture")
	var ev_wit := sim.evaluate_succession(rid, "elective_witan", [oswin])
	var ev_gav := sim.evaluate_succession(rid, "gavelkind_partition")

	_check(bool(ev_agn["ok"]) and int(ev_agn["primary_heir_id"]) == godwin \
			and int(ev_agn["recipient_count"]) == 1 and ((ev_agn["fief_allocation"] as Dictionary)[godwin] as Array).size() == 4,
		"G3.1 Law 1 (Agnatic Primogeniture): Eldest male Prince Godwin inherits entire 4-fief demesne",
		"heir=%s fiefs=%d" % [String(ev_agn["primary_heir_name"]), ((ev_agn["fief_allocation"] as Dictionary)[godwin] as Array).size()])

	_check(bool(ev_abs["ok"]) and int(ev_abs["primary_heir_id"]) == elara \
			and int(ev_abs["recipient_count"]) == 1 and ((ev_abs["fief_allocation"] as Dictionary)[elara] as Array).size() == 4,
		"G3.2 Law 2 (Absolute Primogeniture): Eldest child Princess Elara (female) inherits entire 4-fief demesne",
		"heir=%s fiefs=%d" % [String(ev_abs["primary_heir_name"]), ((ev_abs["fief_allocation"] as Dictionary)[elara] as Array).size()])

	var wit_votes := int(((ev_wit["witan_tally"] as Array)[0] as Dictionary)["votes"])
	_check(bool(lob["ok"]) and coin_pre_gift == coin_post_gift and bool(ev_wit["ok"]) \
			and int(ev_wit["primary_heir_id"]) == oswin and wit_votes == 3,
		"G3.3 Law 3 (Elective Witan): Electors weighted by standing + legitimacy + gold gifts (0 cp drift) unanimously elect Duke Oswin",
		"winner=%s votes=%d/3" % [String(ev_wit["primary_heir_name"]), wit_votes])

	var gav_alloc: Dictionary = ev_gav["fief_allocation"]
	var gav_elara: Array = gav_alloc.get(elara, [])
	var gav_godwin: Array = gav_alloc.get(godwin, [])
	var gav_rowan: Array = gav_alloc.get(rowan, [])
	_check(bool(ev_gav["ok"]) and int(ev_gav["recipient_count"]) == 3 \
			and gav_elara.size() == 2 and (f_cap in gav_elara) and (f_est in gav_elara) \
			and gav_godwin.size() == 1 and (f_sil in gav_godwin) \
			and gav_rowan.size() == 1 and (f_oak in gav_rowan),
		"G3.4 Law 4 (Gavelkind Partition): All 4 demesne fiefs partitioned cleanly across all 3 legitimate children",
		"Elara=%d Godwin=%d Rowan=%d" % [gav_elara.size(), gav_godwin.size(), gav_rowan.size()])

	# Confirm all 4 outcomes are structurally distinct & execute real succession under Gavelkind!
	var set_law := sim.submit_command(0, &"dynasty_set_succession_law", {"realm_id": rid, "law_id": "gavelkind_partition"})
	var exec_r := sim.execute_succession(rid)
	_check(bool(set_law["ok"]) and bool(exec_r["ok"]) \
			and int(ev_agn["primary_heir_id"]) != int(ev_abs["primary_heir_id"]) \
			and int(ev_abs["primary_heir_id"]) != int(ev_wit["primary_heir_id"]) \
			and int(ev_gav["recipient_count"]) != int(ev_abs["recipient_count"]) \
			and int(sim.get_realm(rid)["sovereign_id"]) == elara \
			and int(sim.get_fief(f_sil)["holder_noble_id"]) == godwin \
			and int(sim.get_fief(f_oak)["holder_noble_id"]) == rowan,
		"G3.5: All 4 inheritance laws produce distinct legal outcomes & execute_succession transfers fiefs/crown cleanly",
		"new_sov=%s sil_holder=%s oak_holder=%s" % [
			sim.get_noble(elara)["name"], sim.get_noble(godwin)["name"], sim.get_noble(rowan)["name"]])

	_digest_parts.append(["g3_laws", RealmRng.to_hex64(godwin), RealmRng.to_hex64(elara), RealmRng.to_hex64(oswin), sim.state_hash().substr(0, 16)])


# ===================================================================== Gate G4: Live Religion, Intrigue & Mercenary Couplings + Succession Wars

func _gate_g4_religion_intrigue_mercenary_couplings_and_succession_wars() -> void:
	print("\n[Gate G4] Live Couplings — ReligionMythsSim Consecration/Annulment, IntrigueNetworkSim Bastardy Dossier & MercenaryCompanySim Succession War")
	var ch := _make_live_chronicle(109)
	var sim := NobleDynastySim.new(WORLD_SEED + 37, 7200, 324)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 324, 7200)
	var rel := ReligionMythsSim.new(WORLD_SEED + 37, nf)
	var intr := IntrigueNetworkSim.new(WORLD_SEED + 37, 7200, 324)
	var merc := MercenaryCompanySim.new(WORLD_SEED + 37, 7200)

	ledger.join_player(0, 83001, "Queen Elara", "Highcrown", "imperial", 6000)
	ledger.join_player(1, 83002, "Duke Malcor", "Ironhold", "fjordfolk", 6000)
	rel.register_slot(0)
	rel.register_slot(1)
	intr.attach_notice_feed(nf)
	intr.sync_from_chronicle(ch)
	intr.join_slot(0, 83001, "Queen Elara", intr.list_settlement_ids()[0], 2000, "imperial")
	intr.join_slot(1, 83002, "Duke Malcor", intr.list_settlement_ids()[0], 2000, "fjordfolk")
	merc.attach_subsystems(nf)
	merc.sync_from_chronicle(ch)
	merc.join_slot(0, 83001, "Queen Elara", 4000)
	merc.join_slot(1, 83002, "Duke Malcor", 4000)

	sim.attach_subsystems(nf, ledger, intr, merc, rel)
	sim.join_slot(0, 83001, "Queen Elara", 6000, "imperial")
	sim.join_slot(1, 83002, "Duke Malcor", 6000, "fjordfolk")

	var faith_r := rel.found_faith("Solar Canon of Highcrown", "imperial", {"asceticism": 10, "charity": 25, "zeal": 65, "iconoclasm": -20, "afterlife": 45})
	var faith_id := int(faith_r["faith_id"])

	var h_el := int(sim.register_house({"name": "House Aldwin", "owner_slot": 0, "treasury_cp": 2200})["house_id"])
	var h_sp := int(sim.register_house({"name": "House Valen", "treasury_cp": 1600})["house_id"])
	var h_cl := int(sim.register_house({"name": "House Ironhart", "owner_slot": 1, "treasury_cp": 2200})["house_id"])
	var rid := int(sim.register_realm({"name": "Crown of Aldwin", "owner_slot": 0, "ruling_house_id": h_el, "capital_settlement_id": intr.list_settlement_ids()[0], "faith_id": faith_id, "crown_treasury_cp": 4000})["realm_id"])
	var elara := int(sim.register_noble({"name": "Queen Elara", "sex": "female", "birth_year": 295, "house_id": h_el, "realm_id": rid, "legitimacy_bp": 6800, "standing_bp": 7000})["noble_id"])
	var consort := int(sim.register_noble({"name": "Lord Cedric Valen", "sex": "male", "birth_year": 294, "house_id": h_sp, "realm_id": rid})["noble_id"])
	var malcor := int(sim.register_noble({"name": "Duke Malcor Ironhart", "sex": "male", "birth_year": 290, "house_id": h_cl, "realm_id": rid, "standing_bp": 8600, "legitimacy_bp": 7200})["noble_id"])
	(sim.realms[rid] as Dictionary)["sovereign_id"] = elara

	# 1. Ecclesiastical Coronation Consecration (+2000 bp legitimacy + promoted $i64 Royal Signet Crown!)
	var cor := sim.submit_command(0, &"dynasty_hold_coronation", {"realm_id": rid, "sovereign_id": elara, "faith_id": faith_id})
	var crown_id := int(cor.get("signet_crown_item_id", 0))
	var crown_item: ItemModel = ledger.get_item(0, crown_id)
	_check(bool(cor["ok"]) and bool(cor["consecrated"]) and int(cor["consecration_bonus_bp"]) == 2000 \
			and int(cor["legitimacy_after_bp"]) >= int(cor["legitimacy_before_bp"]) + 2000 \
			and crown_id > RealmRng.MAX_JSON_SAFE_INT and crown_item != null and crown_item.promoted,
		"G4.1: Live ReligionMythsSim coronation consecration (+2000 bp legitimacy) & promoted $i64 Royal Signet Crown minted",
		"leg=%d->%d crown=0x%s" % [int(cor["legitimacy_before_bp"]), int(cor["legitimacy_after_bp"]), RealmRng.to_hex64(crown_id).substr(0, 12)])

	# 2. Marriage + Church Annulment / Excommunication via live ReligionMythsSim!
	var wed := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": consort, "dam_id": elara, "dowry_cp": 400})
	var annul := sim.church_annul_marriage(0, int(wed["marriage_id"]), faith_id, "ecclesiastical_dispute", true)
	_check(bool(wed["ok"]) and bool(annul["ok"]) and String(annul["status"]) == "annulled" \
			and int(sim.get_noble(consort)["spouse_id"]) == 0 and int(sim.get_noble(elara)["spouse_id"]) == 0 \
			and bool(sim.get_noble(consort)["excommunicated"]) and rel.accusations.size() >= 1,
		"G4.2: Live ReligionMythsSim Church Annulment splits active marriage pact & records heresy tribunal verdict",
		"status=%s verdict=%s accusations=%d" % [String(annul["status"]), String(annul["religion_verdict"]), rel.accusations.size()])

	# 3. Live IntrigueNetworkSim Forged Illegitimacy Dossier -> Slashes Legitimacy & Unlocks Claimant Faction!
	var sid0 := intr.list_settlement_ids()[0]
	var corrupt_court := intr.register_court_notable({
		"settlement_id": sid0, "name": "Chancellor Vane", "role": "chancellor",
		"traits": {"honest": -60, "loyal": -50, "greedy": 80, "ambitious": 70},
	})
	var agent_r := intr.submit_command(1, &"intrigue_plant_agent", {"settlement_id": sid0, "target_notable_id": int(corrupt_court["notable_id"]), "bribe_cp": 80})
	var dos_r := intr.submit_command(1, &"intrigue_gather_intel", {
		"agent_id": int(agent_r["agent_id"]),
		"target_notable_id": int(corrupt_court["notable_id"]),
		"scandal_kind": "illicit_pact",
	})
	var dos_id := int(dos_r["dossier_id"])
	var illeg_r := sim.apply_illegitimacy_dossier(1, elara, dos_id, "Forged parish register claiming Queen Elara is uncanonically born")
	_check(bool(agent_r["ok"]) and bool(dos_r["ok"]) and bool(illeg_r["ok"]) and bool(illeg_r["intrigue_linked"]) \
			and int(illeg_r["legitimacy_after_bp"]) <= int(illeg_r["legitimacy_before_bp"]) - 3500 \
			and bool(illeg_r["claimant_faction_unlocked"]),
		"G4.3: Live IntrigueNetworkSim $i64 dossier slashes heir legitimacy & unlocks claimant faction",
		"leg=%d->%d drop=%d bp" % [int(illeg_r["legitimacy_before_bp"]), int(illeg_r["legitimacy_after_bp"]), int(illeg_r["drop_bp"])])

	# 4. Live MercenaryCompanySim Free Company Rally -> Succession War -> Decisive Battle + Marriage Peace Compromise!
	var comp_r := merc.submit_command(1, &"merc_charter_company", {
		"company_name": "Ironhart Free Company",
		"culture_id": "fjordfolk",
		"pikemen": 18, "crossbowmen": 12, "heavy_lancers": 8, "sappers": 4,
	})
	var comp_id := int(comp_r["company_id"])
	var crown_before := int(sim.get_realm(rid)["crown_treasury_cp"])
	var war_r := sim.submit_command(1, &"dynasty_press_claim", {
		"realm_id": rid,
		"claimant_id": malcor,
		"merc_company_id": comp_id,
		"allow_cross_realm_claim": true,
	})
	var war_id := int(war_r.get("war_id", 0))
	var res_battle := sim.submit_command(1, &"dynasty_resolve_war", {"war_id": war_id, "resolution_mode": "decisive_battle"})
	var crown_after := int(sim.get_realm(rid)["crown_treasury_cp"])
	var toasts_1 := nf.get_toasts(1)

	# Second war resolved by diplomatic marriage compromise!
	var war2_r := sim.submit_command(0, &"dynasty_press_claim", {
		"realm_id": rid, "claimant_id": elara, "force_usurpation": true, "allow_cross_realm_claim": true,
	})
	var res_peace := sim.submit_command(0, &"dynasty_resolve_war", {"war_id": int(war2_r["war_id"]), "resolution_mode": "diplomatic_marriage"})

	_check(bool(comp_r["ok"]) and bool(war_r["ok"]) and int(war_r["merc_headcount"]) == 42 \
			and crown_after < crown_before and bool(res_battle["ok"]) and bool(res_battle["claimant_won"]) \
			and int(sim.get_realm(rid)["sovereign_id"]) == malcor and toasts_1.size() >= 1 \
			and bool(res_peace["ok"]) and String(res_peace["status"]) == "marriage_peace" \
			and bool((res_peace["peace_arms"] as Dictionary).get("rule_of_tincture_ok", false)),
		"G4.4: Live MercenaryCompanySim Free Company sparks Succession War (crown drain + warscore + NoticeFeed), resolved by Battle & Marriage Compromise",
		"merc=%d drain=%d cp battle=%s peace=%s" % [
			int(war_r["merc_headcount"]), crown_before - crown_after, String(res_battle["status"]), String(res_peace["status"])])

	_digest_parts.append(["g4_couplings", RealmRng.to_hex64(crown_id), RealmRng.to_hex64(war_id), crown_before - crown_after, sim.state_hash().substr(0, 16)])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Consecrated Sovereign vs Slot 1 Rival Elective Claimant)")
	var sim := NobleDynastySim.new(WORLD_SEED + 53, 8640, 326)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 326, 8640)
	var rel := ReligionMythsSim.new(WORLD_SEED + 53, nf)
	ledger.join_player(0, 84001, "Queen Aldwin", "Highcrown", "imperial", 5000)
	ledger.join_player(1, 84002, "Duke Veylen", "Frostmarch", "fjordfolk", 5000)
	rel.register_slot(0)
	rel.register_slot(1)
	var fid := int(rel.found_faith("Imperial Canon", "imperial", {"zeal": 50, "charity": 40})["faith_id"])

	sim.attach_subsystems(nf, ledger, null, null, rel)
	sim.join_slot(0, 84001, "Queen Aldwin", 5000, "imperial")
	sim.join_slot(1, 84002, "Duke Veylen", 5000, "fjordfolk")

	# Slot 0: Royal Line — House Aldwin on Realm A (Absolute Primogeniture + Marriage + Quartered Arms + Consecrated Coronation + $i64 Signet Crown!)
	var h0 := int(sim.register_house({"name": "House Aldwin", "owner_slot": 0, "treasury_cp": 2400})["house_id"])
	var h0_ally := int(sim.register_house({"name": "House Crest", "treasury_cp": 1500})["house_id"])
	var realm_a := int(sim.register_realm({"name": "Kingdom of Aldwin", "owner_slot": 0, "ruling_house_id": h0, "capital_settlement_id": 301, "faith_id": fid})["realm_id"])
	var sov_0 := int(sim.register_noble({"name": "Queen Aurelia Aldwin", "sex": "female", "birth_year": 298, "house_id": h0, "realm_id": realm_a, "legitimacy_bp": 7400})["noble_id"])
	var consort_0 := int(sim.register_noble({"name": "Lord Gareth Crest", "sex": "male", "birth_year": 296, "house_id": h0_ally, "realm_id": realm_a})["noble_id"])
	(sim.realms[realm_a] as Dictionary)["sovereign_id"] = sov_0
	sim.register_fief({"name": "Aldwin Citadel", "realm_id": realm_a, "holder_noble_id": sov_0, "is_capital": true})

	sim.submit_command(0, &"dynasty_set_succession_law", {"realm_id": realm_a, "law_id": "absolute_primogeniture"})
	sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": consort_0, "dam_id": sov_0, "dowry_cp": 500})
	var cor0 := sim.submit_command(0, &"dynasty_hold_coronation", {"realm_id": realm_a, "sovereign_id": sov_0, "faith_id": fid})

	# Snapshot Slot 0 + Realm A + House Aldwin + Queen Aurelia BEFORE Slot 1 acts!
	var s0_hash_before := sim.slot_hash(0)
	var realm_a_before := RealmRng.hash_variant(sim.get_realm(realm_a))
	var sov_0_before := RealmRng.hash_variant(sim.get_noble(sov_0))
	var h0_before := RealmRng.hash_variant(sim.get_house(h0))

	# Slot 1: Rival Cadet Branch — Elective Claimant on SEPARATE Realm B!
	var h1 := int(sim.register_house({"name": "House Veylen Cadet", "owner_slot": 1, "treasury_cp": 2000})["house_id"])
	var h1_inc := int(sim.register_house({"name": "House Frostcrown", "treasury_cp": 1800})["house_id"])
	var h1_el := int(sim.register_house({"name": "House Northwatch", "treasury_cp": 1200})["house_id"])
	var realm_b := int(sim.register_realm({"name": "Margraviate of Frostmarch", "owner_slot": 1, "ruling_house_id": h1_inc, "capital_settlement_id": 302})["realm_id"])
	var inc_b := int(sim.register_noble({"name": "Margrave Ulric", "sex": "male", "birth_year": 280, "house_id": h1_inc, "realm_id": realm_b, "legitimacy_bp": 5400})["noble_id"])
	var claim_1 := int(sim.register_noble({"name": "Duke Veylen", "sex": "male", "birth_year": 292, "house_id": h1, "realm_id": realm_b, "standing_bp": 8400})["noble_id"])
	(sim.realms[realm_b] as Dictionary)["sovereign_id"] = inc_b
	sim.register_witan_elector(realm_b, h1_el, {claim_1: 1500})

	var law1 := sim.submit_command(1, &"dynasty_set_succession_law", {"realm_id": realm_b, "law_id": "elective_witan"})
	var lob1 := sim.lobby_witan_elector(1, realm_b, h1_el, claim_1, 300)
	var war1 := sim.submit_command(1, &"dynasty_press_claim", {"realm_id": realm_b, "claimant_id": claim_1})
	var win1 := sim.submit_command(1, &"dynasty_resolve_war", {"war_id": int(war1["war_id"]), "resolution_mode": "decisive_battle"})

	# Verify ZERO bleed into Slot 0 / Realm A / House Aldwin / Queen Aurelia!
	var zero_bleed := (sim.slot_hash(0) == s0_hash_before) \
		and (RealmRng.hash_variant(sim.get_realm(realm_a)) == realm_a_before) \
		and (RealmRng.hash_variant(sim.get_noble(sov_0)) == sov_0_before) \
		and (RealmRng.hash_variant(sim.get_house(h0)) == h0_before)
	_check(bool(cor0["ok"]) and bool(law1["ok"]) and bool(lob1["ok"]) and bool(war1["ok"]) and bool(win1["ok"]) and zero_bleed,
		"G5.1: Slot 1 Elective Witan bloc & Realm B claim campaign causes ZERO legitimacy/dowry/fief/treasury bleed into Slot 0",
		"s0_hash_unchanged=%s crown_0=0x%s" % [str(zero_bleed), RealmRng.to_hex64(int(cor0["signet_crown_item_id"])).substr(0, 12)])

	# Cross-slot sabotage negative controls!
	var nc_law := sim.submit_command(1, &"dynasty_set_succession_law", {"realm_id": realm_a, "law_id": "gavelkind_partition"})
	var nc_cor := sim.submit_command(1, &"dynasty_hold_coronation", {"realm_id": realm_a, "sovereign_id": sov_0})
	var nc_clm := sim.submit_command(1, &"dynasty_press_claim", {"realm_id": realm_a, "claimant_id": claim_1})
	_check(String(nc_law.get("error", "")) == "realm_not_controlled_by_slot" \
			and String(nc_cor.get("error", "")) == "realm_not_controlled_by_slot" \
			and String(nc_clm.get("error", "")) == "realm_owned_by_other_slot" \
			and sim.slot_hash(0) == s0_hash_before,
		"G5.2 NegControl: Slot 1 unauthorized cross-realm law/coronation/claim attempts strictly blocked",
		"law=%s cor=%s clm=%s" % [nc_law.get("error", ""), nc_cor.get("error", ""), nc_clm.get("error", "")])

	_digest_parts.append(["g5_2p", s0_hash_before.substr(0, 16), sim.slot_hash(1).substr(0, 16)])


# ===================================================================== Gate G6: Lossless $i64 Format-3 .rlmsav + Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (NOTB + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(109)
	var sim := NobleDynastySim.new(WORLD_SEED + 79, 10080, 328)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 79, 328, 10080)
	var rel := ReligionMythsSim.new(WORLD_SEED + 79, nf)
	ledger.join_player(0, 85001, "King Aldwin V", "Highcrown", "imperial", 5000)
	rel.register_slot(0)
	var fid := int(rel.found_faith("Crown Synod", "imperial", {"zeal": 45})["faith_id"])
	sim.attach_subsystems(nf, ledger, null, null, rel)
	sim.join_slot(0, 85001, "King Aldwin V", 5000, "imperial")
	sim.sync_from_chronicle(ch)

	var rid := sim.list_realm_ids()[0]
	sim.assign_realm_slot(rid, 0)
	var h1 := int(sim.register_house({"name": "House Aldwin", "owner_slot": 0, "realm_id": rid})["house_id"])
	var h2 := int(sim.register_house({"name": "House Solenne", "realm_id": sim.list_realm_ids()[1]})["house_id"])
	var n1 := int(sim.register_noble({"name": "King Aldwin V", "sex": "male", "birth_year": 298, "house_id": h1, "realm_id": rid})["noble_id"])
	var n2 := int(sim.register_noble({"name": "Lady Beatrix Solenne", "sex": "female", "birth_year": 300, "house_id": h2, "realm_id": rid})["noble_id"])
	(sim.realms[rid] as Dictionary)["sovereign_id"] = n1

	var wed := sim.submit_command(0, &"dynasty_broker_marriage", {"sire_id": n1, "dam_id": n2, "dowry_cp": 600})
	var cor := sim.submit_command(0, &"dynasty_hold_coronation", {"realm_id": rid, "sovereign_id": n1, "faith_id": fid})
	var charter_id := int(wed["charter_item_id"])
	var crown_id := int(cor["signet_crown_item_id"])

	# 1. Direct export_state_dict() / import_state_dict() canonical JSON lossless $i64 round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := NobleDynastySim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.nobles.has(n1) and sim_json.marriages.has(int(wed["marriage_id"])),
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 canonical JSON round-trip bit-identical",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (NOTB + LDGR) disk round-trip + bad-magic/CRC tamper rejection!
	var env_res := sim.pack_format3_envelope(ledger, "noble_dynasties_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_noble_dynasties_test.rlmsav")
	if tmp_path == "realmgdx_noble_dynasties_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://noble_dynasties_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 79, 328, 10080)
	var unp := NobleDynastySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: NobleDynastySim = unp.get("sim", null)
	var charter_rt: ItemModel = restored_ledger.get_item(0, charter_id)
	var crown_rt: ItemModel = restored_ledger.get_item(0, crown_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := NobleDynastySim.unpack_format3_envelope(bad_magic)
	var r_bc := NobleDynastySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and charter_rt != null and charter_rt.promoted and charter_rt.item_id == charter_id \
		and crown_rt != null and crown_rt.promoted and crown_rt.item_id == crown_id \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 NOTB + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/politics/dynasties/**!
	var files := _list_gd_files("res://politics/dynasties")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(charter_id), RealmRng.to_hex64(crown_id)])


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
