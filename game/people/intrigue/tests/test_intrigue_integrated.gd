extends SceneTree
## Integrated Headless Gate Suite for Courtly Intrigue, Spy Networks, Blackmail Dossiers
## & Secret Societies (`game/people/intrigue/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://people/intrigue/tests/test_intrigue_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7474747474747474  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX COURTLY INTRIGUE, SPY NETWORKS & SECRET SOCIETIES GATE SUITE ===")

	IntrigueNetworkSim.ensure_commands_registered()

	_gate_i1_commands_and_16_spycraft_dioramas()
	_gate_i2_chronicle_anchoring_lodges_and_trait_recruitment_filter()
	_gate_i3_2p_blackmail_exposure_trialsim_and_guards()
	_gate_i4_counter_espionage_double_agent_disinformation_and_arrest()
	_gate_i5_format3_save_roundtrip_i64_and_tamper()
	_gate_i6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== INTRIGUE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 91) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if not ok:
		ok = bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {}))
	if ok:
		ch.call(&"run_years", 4)
	else:
		print("  [ERROR] Chronicle.create_with failed for seed=%d" % seed_val)
	return ch


# ===================================================================== Gate I1: CommandOps & 4x4=16 Spycraft Voxel Dioramas

func _gate_i1_commands_and_16_spycraft_dioramas() -> void:
	print("\n[Gate I1] 5 Slot-Scoped CommandOps & 4 Spycraft Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in IntrigueNetworkSim.INTRIGUE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"intrigue_blackmail", {"dossier_id": 12345})
	_check(cmds_ok and IntrigueNetworkSim.INTRIGUE_COMMANDS.size() == 5 and bad_args != "",
		"I1.1: All 5 slot-scoped Intrigue CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [IntrigueNetworkSim.INTRIGUE_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in IntrigueVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = IntrigueVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := IntrigueVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], IntrigueVoxelBuilder.GROUND_PAD_DEPTH)
			var res := IntrigueVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 or int(pa["surface_violations"]) != 0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["i1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := IntrigueVoxelBuilder.plan_for({"assembly_id": aid, "seed": 5100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], IntrigueVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := IntrigueVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], IntrigueVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := IntrigueVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "I1 4-way %-27s" % aid,
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"I1.6: All 16 spycraft builds verified — 0 floaters, 0 overflow, palette < 255 & matte cloth",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying velvet cloth MUST be caught!
	var nc_p := IntrigueVoxelBuilder.plan_for({"assembly_id": &"secret_cipher_study", "seed": 5199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], IntrigueVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := IntrigueVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"dstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 56, nc_o.y + 66, nc_o.z + 80, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "I1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 8, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "I1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.55
	var cloth_neg := IntrigueVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"I1.9 NegControl: injected swaying crimson velvet caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate I2: Live Chronicle Anchoring, 3 Secret Lodges & Trait Filter

func _gate_i2_chronicle_anchoring_lodges_and_trait_recruitment_filter() -> void:
	print("\n[Gate I2] Live C++ Chronicle Court Anchoring, 3 Secret Lodges, Heraldry Seals & Trait Recruitment Filter")
	var ch := _make_live_chronicle(91)
	var sim := IntrigueNetworkSim.new(WORLD_SEED, 2880, 315)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)

	var sync_r := sim.sync_from_chronicle(ch, {"notable_limit": 36})
	var sids := sim.list_settlement_ids()
	var nids := sim.list_notable_ids()
	var court_a := sids[0]
	var court_b := sids[1] if sids.size() >= 2 else sids[0]

	# Verify HeraldryGenerator noble house seals bound to live Chronicle notables pass Rule-of-Tincture!
	var rot_ok := true
	var shield_hashes: Array[String] = []
	for i in mini(4, nids.size()):
		var nd := sim.get_notable(nids[i])
		var seal: Dictionary = nd.get("house_seal", {})
		var val := HeraldryGenerator.validate_arms(seal)
		if not bool(val["rule_of_tincture_ok"]) or String(seal.get("blazon", "")).strip_edges() == "":
			rot_ok = false
		shield_hashes.append(HeraldryGenerator.image_sha256(HeraldryGenerator.render_shield_image(seal, 64, 76)))

	_check(bool(sync_r["ok"]) and sim.chronicle_bound and int(sync_r["settlements_loaded"]) >= 2 \
			and int(sync_r["notables_loaded"]) >= 6 and rot_ok and shield_hashes.size() >= 3,
		"I2.1: Live C++ Chronicle anchored with real settlements, notables & Rule-of-Tincture HeraldryGenerator seals",
		"realms=%d setls=%d notables=%d rot_ok=%s" % [
			int(sync_r["realms_loaded"]), int(sync_r["settlements_loaded"]), int(sync_r["notables_loaded"]), str(rot_ok)])

	# Join 2 competing Spymasters & form all 3 canonical Secret Society Lodges!
	sim.join_slot(0, 81001, "Mistress Veyra", court_a, 600, "imperial")
	sim.join_slot(1, 81002, "Lord Malrik", court_b, 600, "fenfolk")
	var l1 := sim.form_secret_lodge(0, "velvet_quill", court_a)
	var l2 := sim.form_secret_lodge(1, "iron_key", court_b)
	var l3 := sim.form_secret_lodge(0, "gilded_mask", court_a)
	var l_bad := sim.form_secret_lodge(0, "nonexistent_cabal", court_a)
	_check(bool(l1["ok"]) and bool(l2["ok"]) and bool(l3["ok"]) and sim.lodges.size() == 3 and not bool(l_bad["ok"]),
		"I2.2: All 3 Secret Society Lodges formed (The Velvet Quill, The Iron Key, The Gilded Mask) & invalid lodge rejected",
		"lodges=%d" % sim.lodges.size())

	# Register two court notables anchored to live Chronicle settlement `court_a`:
	#   (A) Staunchly Honest (+85) & Loyal (+88) Knight-Marshal -> MUST reject bribery with `incorruptible_target`!
	#   (B) Greedy (+86) & Ambitious (+78) with low Honest (-55) & low Loyal (-60) Treasurer -> MUST be recruited!
	var loyal_reg := sim.register_court_notable({
		"settlement_id": court_a,
		"name": "Ser Aldric Stronghand",
		"role": "court_marshal",
		"traits": {"bold": 60, "kind": 30, "honest": 85, "greedy": -40, "pious": 55, "ambitious": -10, "loyal": 88, "hot": 0},
	})
	var greedy_reg := sim.register_court_notable({
		"settlement_id": court_a,
		"name": "Magister Corvin Greypurse",
		"role": "treasurer",
		"traits": {"bold": 15, "kind": -25, "honest": -55, "greedy": 86, "pious": -20, "ambitious": 78, "loyal": -60, "hot": 10},
	})
	var loyal_id := int(loyal_reg["notable_id"])
	var greedy_id := int(greedy_reg["notable_id"])

	# Attach optional DisguiseSim & MindMagicSim synergies
	var disg := DisguiseSim.new(91)
	disg.equip_disguise(0, {"garb_faction": "crown_watch", "garb_role": "clerk", "integrity": 0.92, "hood_mask_cover": 0.65})
	sim.attach_disguise_sim(disg)
	var mm := MindMagicSim.new(91, null, nf)
	mm.register_slot(0, {"mind_skill": 82, "caster_rank": 6})
	sim.attach_mind_magic_sim(mm)

	# Negative Control: Attempting to bribe Honest+Loyal notable MUST fail with `incorruptible_target` & file report!
	var coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var rej := sim.submit_command(0, &"intrigue_plant_agent", {
		"settlement_id": court_a,
		"target_notable_id": loyal_id,
		"bribe_cp": 90,
		"use_disguise": true,
	})
	var loyal_after := sim.get_notable(loyal_id)
	var s0_after_rej := sim.get_slot_state(0)
	_check((not bool(rej["ok"])) and String(rej["error"]) == "incorruptible_target" \
			and bool(rej.get("reported", false)) and int(loyal_after["reports_filed"]) == 1 \
			and int(s0_after_rej["coin_cp"]) == coin_before and int(s0_after_rej["spy_heat_bps"]) > 0,
		"I2.3 NegControl: High Honest/Loyal notable staunchly refuses bribery (`incorruptible_target`) & reports approach",
		"susc=%d bps reports=%d heat=%d bps" % [int(rej["susceptibility_bps"]), int(loyal_after["reports_filed"]), int(s0_after_rej["spy_heat_bps"])])

	# Positive: Greedy+Ambitious notable recruited smoothly + MindMagic memory_veil extraction bonus verified!
	var rec := sim.submit_command(0, &"intrigue_plant_agent", {
		"settlement_id": court_a,
		"target_notable_id": greedy_id,
		"bribe_cp": 50,
		"use_disguise": true,
	})
	var ag_id := int(rec.get("agent_id", 0))
	var mind_g := sim.submit_command(0, &"intrigue_gather_intel", {
		"agent_id": ag_id,
		"target_notable_id": greedy_id,
		"scandal_kind": "heresy_patronage",
		"use_mind_magic": true,
	})
	_check(bool(rec["ok"]) and ag_id > RealmRng.MAX_JSON_SAFE_INT and int(rec["susceptibility_bps"]) >= 8500 \
			and bool(mind_g["ok"]) and bool(mind_g.get("mind_magic_extracted", false)),
		"I2.4: Greedy/Ambitious notable recruited with $i64 agent ID + DisguiseSim & MindMagicSim synergy active",
		"agent_i64=0x%s susc=%d bps mind_veil=%s" % [RealmRng.to_hex64(ag_id), int(rec["susceptibility_bps"]), str(mind_g["mind_magic_extracted"])])

	_digest_parts.append(["i2_chronicle_traits", shield_hashes, int(rej["susceptibility_bps"]), int(rec["susceptibility_bps"]), sim.state_hash()])


# ===================================================================== Gate I3: 2P Blackmail -> Exposure -> TrialSim + Anti-Double Guards

func _gate_i3_2p_blackmail_exposure_trialsim_and_guards() -> void:
	print("\n[Gate I3] Competing 2P Spymasters: Dossier -> Blackmail (Gold + Coerced Vote) -> Exposure -> Live TrialSim & Anti-Double Guard")
	var ch := _make_live_chronicle(91)
	var sim := IntrigueNetworkSim.new(WORLD_SEED + 17, 4320, 316)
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
	sim.join_slot(0, 82001, "Spymaster Veyra", court_a, 500, "imperial")
	sim.join_slot(1, 82002, "Spymaster Malrik", court_b, 500, "fenfolk")
	sim.form_secret_lodge(0, "velvet_quill", court_a)
	sim.form_secret_lodge(1, "gilded_mask", court_b)

	var target_reg := sim.register_court_notable({
		"settlement_id": court_b,
		"name": "Chancellor Oswin Blackmere",
		"role": "chancellor",
		"traits": {"bold": 20, "kind": -30, "honest": -60, "greedy": 88, "pious": -15, "ambitious": 84, "loyal": -65, "hot": 25},
	})
	var target_id := int(target_reg["notable_id"])

	# Slot 0 plants agent in Court B & gathers Dossier #1 (embezzlement) + Dossier #2 (treason_cipher)
	var p0 := sim.submit_command(0, &"intrigue_plant_agent", {
		"settlement_id": court_b,
		"target_notable_id": target_id,
		"bribe_cp": 45,
	})
	var ag0 := int(p0["agent_id"])
	var g1 := sim.submit_command(0, &"intrigue_gather_intel", {
		"agent_id": ag0,
		"target_notable_id": target_id,
		"scandal_kind": "embezzlement",
	})
	var g2 := sim.submit_command(0, &"intrigue_gather_intel", {
		"agent_id": ag0,
		"target_notable_id": target_id,
		"scandal_kind": "treason_cipher",
	})
	var dos1_id := int(g1["dossier_id"])
	var dos2_id := int(g2["dossier_id"])
	var d1: Dictionary = g1["dossier"]

	# Strict 2P Cross-Slot Isolation Negative Controls: Slot 1 CANNOT use Slot 0's agent or dossiers!
	var steal_gather := sim.submit_command(1, &"intrigue_gather_intel", {
		"agent_id": ag0,
		"target_notable_id": target_id,
		"scandal_kind": "illicit_pact",
	})
	var steal_bm := sim.submit_command(1, &"intrigue_blackmail", {"dossier_id": dos1_id, "demand_kind": "hush_gold"})
	var steal_exp := sim.submit_command(1, &"intrigue_expose_dossier", {"dossier_id": dos2_id})
	_check(bool(g1["ok"]) and bool(g2["ok"]) and dos1_id > RealmRng.MAX_JSON_SAFE_INT \
			and String(d1["arms_hash"]) != "" and String(d1["blazon"]) != "" \
			and String(steal_gather.get("error", "")) == "agent_not_owned_by_slot" \
			and String(steal_bm.get("error", "")) == "dossier_not_owned_by_slot" \
			and String(steal_exp.get("error", "")) == "dossier_not_owned_by_slot",
		"I3.1: Wax-sealed $i64 Dossiers bound to Chronicle notable + Heraldry seal; Slot 1 cross-slot hijack rejected",
		"dos1=0x%s blazon='%s'" % [RealmRng.to_hex64(dos1_id), String(d1["blazon"])])

	# Slot 0 Blackmails Chancellor Oswin using Dossier #1:
	#   Squeeze 1: coerced_vote + hush_gold ("both")
	#   Squeeze 2 & 3: push over-squeeze resentment -> triggers deterministic blowback!
	var coin_pre := int(sim.get_slot_state(0)["coin_cp"])
	var bm1 := sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": dos1_id, "demand_kind": "both"})
	var bm2 := sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": dos1_id, "demand_kind": "hush_gold"})
	var bm3 := sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": dos1_id, "demand_kind": "hush_gold"})
	var s0_bm := sim.get_slot_state(0)
	var s1_bm := sim.get_slot_state(1)
	var votes0: Array = s0_bm["coerced_votes"]

	_check(bool(bm1["ok"]) and bool(bm1["vote_pledged"]) and int(bm1["gold_extracted_cp"]) > 0 \
			and int(s0_bm["coin_cp"]) > coin_pre and votes0.size() == 1 \
			and bool(bm3["blowback_triggered"]) and int(bm3["target_resentment_bps"]) >= IntrigueNetworkSim.OVER_SQUEEZE_RESENTMENT_BPS \
			and (s1_bm["coerced_votes"] as Array).is_empty() and int(s1_bm["blackmail_gold_earned_cp"]) == 0,
		"I3.2: Blackmail extracts hush-gold & coerced Council Vote, over-squeeze triggers blowback (Slot 1 isolated)",
		"gold_total=%d cp votes=%d resentment=%d%% blowback=%s" % [
			int(s0_bm["blackmail_gold_earned_cp"]), votes0.size(), int(bm3["target_resentment_bps"]) / 100, str(bm3["blowback_triggered"])])

	# Slot 0 Publicly Exposes Dossier #2 (treason_cipher) -> Live TrialSim indictment + active trial + NoticeFeed scandal!
	var rep_pre := int(sim.get_notable(target_id)["reputation_bps"])
	var exp := sim.submit_command(0, &"intrigue_expose_dossier", {"dossier_id": dos2_id, "jurisdiction": "crown_watch"})
	var docket_sl := int(exp.get("trial_docket_slot", -1))
	var t_status := tsim.get_slot_status(docket_sl)
	var target_post := sim.get_notable(target_id)

	# Verify NoticeFeed received court scandal broadcast!
	var arr_s1 := nf.pop_arrival_digest(1, court_b, 8)
	var found_trial_notice := false
	for ev_d: Dictionary in arr_s1:
		if String(ev_d.get("entry_key", "")) == "event.Trial":
			found_trial_notice = true

	# Anti-double-use Negative Control: exposing Dossier #2 a second time MUST fail with `already_exposed` & zero mutation!
	var h_pre_dup := sim.state_hash()
	var exp_dup := sim.submit_command(0, &"intrigue_expose_dossier", {"dossier_id": dos2_id})
	var bm_after_exp := sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": dos2_id, "demand_kind": "hush_gold"})

	_check(bool(exp["ok"]) and int(exp["trial_crime_id"]) > 0 and int(exp["trial_id"]) > 0 \
			and bool(t_status["has_active_trial"]) and int(t_status["bounty_cp"]) >= 420 \
			and int(target_post["reputation_bps"]) < rep_pre - 5000 and bool(target_post["indicted"]) \
			and found_trial_notice \
			and (not bool(exp_dup["ok"])) and String(exp_dup["error"]) == "already_exposed" \
			and (not bool(bm_after_exp["ok"])) and String(bm_after_exp["error"]) == "dossier_already_exposed" \
			and sim.state_hash() == h_pre_dup,
		"I3.3: Public Exposure opens live TrialSim indictment & trial, strips rep, broadcasts NoticeFeed & rejects double-expose",
		"trial_id=%d bounty=%d cp rep=%d%%->%d%% dup_err=%s" % [
			int(exp["trial_id"]), int(t_status["bounty_cp"]), rep_pre / 100, int(target_post["reputation_bps"]) / 100, String(exp_dup["error"])])

	_digest_parts.append(["i3_blackmail_expose", int(s0_bm["blackmail_gold_earned_cp"]), int(exp["trial_id"]), int(target_post["reputation_bps"]), sim.state_hash()])


# ===================================================================== Gate I4: Counter-Espionage — Turned Double-Agent Poisoned Intel & Arrest

func _gate_i4_counter_espionage_double_agent_disinformation_and_arrest() -> void:
	print("\n[Gate I4] Counter-Espionage Sweep: Turning Rival Slot 1 Mole Into Double-Agent (Poisoned Intel) & Arrest")
	var ch := _make_live_chronicle(91)
	var sim := IntrigueNetworkSim.new(WORLD_SEED + 29, 5760, 316)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch, {"notable_limit": 24})

	var sids := sim.list_settlement_ids()
	var s0_town := sids[0]
	var s1_town := sids[1] if sids.size() >= 2 else sids[0]
	sim.join_slot(0, 83001, "Mistress Veyra", s0_town, 600, "imperial")
	sim.join_slot(1, 83002, "Lord Malrik", s1_town, 600, "fenfolk")
	sim.form_secret_lodge(0, "iron_key", s0_town)
	sim.form_secret_lodge(1, "velvet_quill", s1_town)

	# Register two recruitable clerks inside Slot 0's town
	var c1 := sim.register_court_notable({
		"settlement_id": s0_town,
		"name": "Clerk Harlen Slipknot",
		"role": "scribe",
		"traits": {"bold": 10, "kind": -10, "honest": -70, "greedy": 85, "pious": -30, "ambitious": 75, "loyal": -75, "hot": 0},
	})
	var c2 := sim.register_court_notable({
		"settlement_id": s0_town,
		"name": "Steward Bram Inkfinger",
		"role": "steward",
		"traits": {"bold": 5, "kind": -20, "honest": -65, "greedy": 80, "pious": -25, "ambitious": 70, "loyal": -70, "hot": 5},
	})
	var c1_id := int(c1["notable_id"])
	var c2_id := int(c2["notable_id"])

	# Slot 1 plants Mole #1 inside Slot 0's town!
	var m1_res := sim.submit_command(1, &"intrigue_plant_agent", {
		"settlement_id": s0_town,
		"target_notable_id": c1_id,
		"bribe_cp": 50,
	})
	var mole1_id := int(m1_res["agent_id"])

	# Slot 0 sweeps its own town with `turn_double_agent` -> catches & TURNS Slot 1's mole!
	var sweep_turn := sim.submit_command(0, &"intrigue_counter_sweep", {
		"settlement_id": s0_town,
		"resolution": "turn_double_agent",
	})
	var mole_truth := sim.get_agent(mole1_id)
	var mole_s1_view := sim.get_agent_view_for_slot(1, mole1_id)
	_check(bool(sweep_turn["ok"]) and int(sweep_turn["moles_found"]) == 1 \
			and bool(mole_truth["double_agent"]) and int(mole_truth["turned_by_slot"]) == 0 \
			and String(mole_truth["status"]) == "double_agent" \
			and String(mole_s1_view["status"]) == "active" and not bool(mole_s1_view["double_agent"]),
		"I4.1: Slot 0 counter-sweep catches & turns Slot 1's mole into a Double-Agent (hidden from Slot 1 view!)",
		"mole=%s truth=%s s1_sees=%s" % [String(mole_truth["codename"]), String(mole_truth["status"]), String(mole_s1_view["status"])])

	# Slot 1 unwittingly commands its turned mole to gather intel -> receives POISONED DISINFORMATION!
	var poisoned_g := sim.submit_command(1, &"intrigue_gather_intel", {
		"agent_id": mole1_id,
		"target_notable_id": c2_id,
		"scandal_kind": "illicit_pact",
	})
	var pois_dos_id := int(poisoned_g["dossier_id"])
	var pois_dos := sim.get_dossier(pois_dos_id)
	# When Slot 1 tries to blackmail with the poisoned dossier -> BACKFIRES onto Slot 1!
	var s0_prestige_before := int(sim.get_slot_state(0)["counter_intel_prestige"])
	var s1_heat_before := int(sim.get_slot_state(1)["spy_heat_bps"])
	var backfire := sim.submit_command(1, &"intrigue_blackmail", {"dossier_id": pois_dos_id, "demand_kind": "hush_gold"})
	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)

	_check(bool(poisoned_g["ok"]) and bool(poisoned_g["is_poisoned"]) and int(poisoned_g["poisoned_by_slot"]) == 0 \
			and bool(pois_dos["is_poisoned"]) and int(s0_after["poisoned_intel_fed"]) == 1 \
			and (not bool(backfire["ok"])) and String(backfire["error"]) == "poisoned_intel_backfire" \
			and int(s1_after["spy_heat_bps"]) > s1_heat_before \
			and int(s0_after["counter_intel_prestige"]) > s0_prestige_before,
		"I4.2: Turned Double-Agent feeds poisoned disinformation back to Slot 1 -> blackmail backfires cleanly!",
		"pois_fed=%d err=%s s1_heat=%d->%d" % [
			int(s0_after["poisoned_intel_fed"]), String(backfire["error"]), s1_heat_before, int(s1_after["spy_heat_bps"])])

	# Second mole planted by Slot 1 -> Slot 0 sweeps with `arrest` -> mole neutralized & locked out!
	var m2_res := sim.submit_command(1, &"intrigue_plant_agent", {
		"settlement_id": s0_town,
		"target_notable_id": c2_id,
		"bribe_cp": 50,
	})
	var mole2_id := int(m2_res["agent_id"])
	var sweep_arr := sim.submit_command(0, &"intrigue_counter_sweep", {
		"settlement_id": s0_town,
		"resolution": "arrest",
	})
	var dead_gather := sim.submit_command(1, &"intrigue_gather_intel", {
		"agent_id": mole2_id,
		"target_notable_id": c1_id,
		"scandal_kind": "embezzlement",
	})
	var bad_res := sim.submit_command(0, &"intrigue_counter_sweep", {"settlement_id": s0_town, "resolution": "banish_to_moon"})
	_check(bool(sweep_arr["ok"]) and int(sweep_arr["moles_found"]) == 1 \
			and String(sim.get_agent(mole2_id)["status"]) == "arrested" \
			and (not bool(dead_gather["ok"])) and String(dead_gather["error"]) == "agent_not_active" \
			and (not bool(bad_res["ok"])),
		"I4.3: Counter-sweep `arrest` neutralizes rival mole & rejects further espionage ops + invalid resolution rejected",
		"arrested=%s dead_err=%s" % [String(sim.get_agent(mole2_id)["status"]), String(dead_gather["error"])])

	_digest_parts.append(["i4_counter_intel", RealmRng.to_hex64(mole1_id), RealmRng.to_hex64(pois_dos_id), sim.state_hash()])


# ===================================================================== Gate I5: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_i5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate I5] Lossless $i64 Persistence (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle(91)
	var sim := IntrigueNetworkSim.new(WORLD_SEED + 55, 7200, 317)
	sim.sync_from_chronicle(ch, {"notable_limit": 16})

	var sids := sim.list_settlement_ids()
	var town0 := sids[0]
	var town1 := sids[1] if sids.size() >= 2 else sids[0]
	sim.join_slot(0, 84001, "Veyra_S0", town0, 500, "imperial")
	sim.join_slot(1, 84002, "Malrik_S1", town1, 500, "fenfolk")
	sim.form_secret_lodge(0, "velvet_quill", town0)
	sim.form_secret_lodge(1, "iron_key", town1)

	var n_reg := sim.register_court_notable({
		"settlement_id": town0,
		"name": "Baroness Selene Dusk",
		"role": "chancellor",
		"traits": {"bold": 20, "kind": -20, "honest": -60, "greedy": 82, "pious": -10, "ambitious": 80, "loyal": -65, "hot": 10},
	})
	var nid := int(n_reg["notable_id"])
	var a0 := sim.submit_command(0, &"intrigue_plant_agent", {"settlement_id": town0, "target_notable_id": nid, "bribe_cp": 45})
	var a1 := sim.submit_command(1, &"intrigue_plant_agent", {"settlement_id": town0, "target_notable_id": nid, "bribe_cp": 45})
	var d0 := sim.submit_command(0, &"intrigue_gather_intel", {"agent_id": int(a0["agent_id"]), "target_notable_id": nid, "scandal_kind": "treason_cipher"})
	sim.submit_command(0, &"intrigue_blackmail", {"dossier_id": int(d0["dossier_id"]), "demand_kind": "both"})
	sim.submit_command(0, &"intrigue_counter_sweep", {"settlement_id": town0, "resolution": "turn_double_agent"})
	sim.submit_command(1, &"intrigue_gather_intel", {"agent_id": int(a1["agent_id"]), "target_notable_id": nid, "scandal_kind": "embezzlement"})

	# 1. Direct export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := IntrigueNetworkSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_day"] = 999999
	var imp_bad := IntrigueNetworkSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 55 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"I5.1: export_state_dict / import_state_dict lossless round-trip & checksum tamper rejection",
		"hash=%s tamper=%s" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip with literal "$i64" tags!
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://intrigue_format3_test.rlmsav"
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

	var unp := IntrigueNetworkSim.unpack_format3_envelope(disk_bytes)
	var sim_rt: IntrigueNetworkSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := IntrigueNetworkSim.unpack_format3_envelope(bad_magic)
	var r_bc := IntrigueNetworkSim.unpack_format3_envelope(bad_crc)

	var aid0 := int(a0["agent_id"])
	var did0 := int(d0["dossier_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 55 \
		and sim_rt.agents.has(aid0) and sim_rt.dossiers.has(did0) \
		and bool(sim_rt.get_agent(int(a1["agent_id"]))["double_agent"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))

	_check(f3_ok, "I5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["i5_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(aid0), RealmRng.to_hex64(did0)])


# ===================================================================== Gate I6: Static Hygiene Scan

func _gate_i6_static_hygiene_scan() -> void:
	print("\n[Gate I6] Static Hygiene Scan Across game/people/intrigue/**")
	var files := _list_gd_files("res://people/intrigue")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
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
		"I6.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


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
