extends SceneTree
## Integrated Headless Gate Suite for Knightly Chivalric Orders, Squirehood, All-Night Vigils,
## Heraldic Oaths, Sworn Vows, Oathbreaker Degradation & Judicial Trial by Combat
## (`game/combat/chivalry/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://combat/chivalry/tests/test_chivalric_orders_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9191919191919191  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 127) -> Object:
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
	print("=== REALMGDX CHIVALRIC ORDERS, SQUIREHOOD VIGILS, VOWS & JUDICIAL TRIAL BY COMBAT GATE SUITE ===")

	ChivalricOrderSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_orders_squire_vigil_and_dubbing()
	_gate_g3_sworn_vows_and_oathbreaker_degradation()
	_gate_g4_judicial_trial_by_combat_and_champion_controls()
	_gate_g5_strict_2p_coop_isolation_and_zero_drift()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CHIVALRIC ORDERS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Chivalric Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ChivalricOrderSim.CHIVALRY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"chivalry_manage_vow", {"vow_id": "vow_of_mercy"})
	var bad_type := CommandOps.check_args(&"chivalry_resolve_lists_bout", {"duel_id": "not_an_int"})
	_check(cmds_ok and ChivalricOrderSim.CHIVALRY_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Chivalric CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [ChivalricOrderSim.CHIVALRY_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var arms_spur := HeraldryGenerator.generate_arms(WORLD_SEED, 901, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "lion", "charge_tincture": "gules", "entity_name": "Order of the Gilded Spur",
	})
	var arms_vigil := HeraldryGenerator.generate_arms(WORLD_SEED, 902, "imperial", {
		"division": "cross", "field_primary": "sable", "field_secondary": "argent",
		"charge": "crown", "charge_tincture": "gules", "entity_name": "Knights of the Ashen Vigil",
	})
	var arms_gaunt := HeraldryGenerator.generate_arms(WORLD_SEED, 903, "hearthfolk", {
		"division": "per_pale", "field_primary": "gules", "field_secondary": "vert",
		"charge": "tower", "charge_tincture": "argent", "entity_name": "Company of the Silver Gauntlet",
	})

	for i in ChivalryOrderVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = ChivalryOrderVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := ChivalryOrderVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 9101 + i * 41,
				"facing": fac,
				"arms": arms_spur,
				"arms_left": arms_vigil,
				"arms_right": arms_gaunt,
			})
			var pad := _make_padded_volume(plan["lot_size"], ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ChivalryOrderVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := ChivalryOrderVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 9101 + i * 41,
			"arms": arms_spur, "arms_left": arms_vigil, "arms_right": arms_gaunt,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ChivalryOrderVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ChivalryOrderVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-30s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := ChivalryOrderVoxelBuilder.audit_palette(ChivalryOrderVoxelBuilder.make_chivalry_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 chivalric builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow, and swaying velvet cloth MUST be caught!
	var nc_p := ChivalryOrderVoxelBuilder.plan_for({"diorama_id": &"commandery_chapter_hall", "seed": 9199, "arms": arms_spur})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ChivalryOrderVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ChivalryOrderVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 85, nc_o.z + 14, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"velvet_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.42
	var bad_audit := ChivalryOrderVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying crimson velvet cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Orders, Squire Drills, Vigil & Dubbing

func _gate_g2_chronicle_orders_squire_vigil_and_dubbing() -> void:
	print("\n[Gate G2] Live Chronicle 3-Order Commandery Anchoring, Squire Drills, All-Night Vigil & $i64 Dubbing")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92100, "Aldric of Valenmere", "Highkeep", "imperial", 5000)
	var abbey := MonasticAbbeySim.new(WORLD_SEED)
	abbey.sync_from_chronicle(ch)
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)
	var m_sim := MountedCombatSim.new(WORLD_SEED & 0x7FFFFFFF)
	var c_sim := M9DirectionalCombat.new(WORLD_SEED & 0x7FFFFFFF)
	var cc_data := CcData.new(true)
	var t_sim := TrialSim.new(cc_data, WORLD_SEED)
	t_sim.notice_feed = nf

	var sim := ChivalricOrderSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, t_sim, c_sim, m_sim, abbey, rel_sim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Aldric of Valenmere", "imperial", 5000, 92100)

	var seen_orders := {}
	var rot_ok := true
	var has_patrons := true
	for cid: int in sim.list_commandery_ids():
		var cmd := sim.get_commandery(cid)
		seen_orders[String(cmd["order_id"])] = true
		if String(cmd["sovereign_patron"]).strip_edges() == "":
			has_patrons = false
		if not bool(HeraldryGenerator.validate_arms(cmd["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["commandery_count"]) >= 3 \
		and seen_orders.size() == 3 and has_patrons and rot_ok,
		"G2.1: Bound live Chronicle commanderies across all 3 Orders, sovereign patrons & 100% RoT heraldry",
		"commanderies=%d orders=%d borders=%d rot=%s" % [
			int(sync_r["commandery_count"]), seen_orders.size(), int(sync_r["border_count"]), str(rot_ok)])

	var cid_spur := sim.commandery_id_for_order("gilded_spur")
	var enr := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "swear_squirehood"})
	var early_vigil := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "complete_vigil"})
	var d1 := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "quintain_drill"})
	var d2 := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "pell_sword_drill"})
	var d3 := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid_spur, "action": "quintain_drill"})
	_check(bool(enr["ok"]) and (not bool(early_vigil["ok"])) and String(early_vigil["error"]) == "insufficient_squire_drills" \
		and bool(d1["ok"]) and bool(d2["ok"]) and bool(d3["ok"]) and bool(d3["ready_for_vigil"]),
		"G2.2: Squire enrolled & completed 3 quintain/pell drills (early vigil rejected before 3 drills)",
		"early_err=%s drills=%d avg_score=%d bp" % [
			String(early_vigil["error"]), int(d3["drills_completed"]), int(d3["drill_score_bp"])])

	# Negative control: CANNOT dub Knight-Bachelor before completing the All-Night Vigil of Arms!
	var skip_vigil := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "dub_knight_bachelor"})
	_check((not bool(skip_vigil["ok"])) and String(skip_vigil["error"]) == "vigil_required",
		"G2.3 NegControl: Attempting to skip All-Night Vigil before dubbing rejected cleanly",
		"err=%s" % String(skip_vigil["error"]))

	# Complete All-Night Vigil of Arms (bridged to live MonasticAbbeySim & ReligionMythsSim!) -> Dubbing with promoted $i64 items!
	var vig := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "complete_vigil"})
	var dub := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "dub_knight_bachelor"})
	var spurs_iid := int(dub.get("spurs_item_id", 0))
	var tabard_iid := int(dub.get("tabard_item_id", 0))
	var spurs_item := ledger.get_item(0, spurs_iid)
	var tabard_item := ledger.get_item(0, tabard_iid)
	_check(bool(vig["ok"]) and bool(vig["used_live_abbey"]) and bool(vig["used_live_religion"]) \
		and bool(dub["ok"]) and String(dub["rank"]) == ChivalricOrderSim.RANK_KNIGHT_BACHELOR \
		and spurs_iid > RealmRng.MAX_JSON_SAFE_INT and tabard_iid > RealmRng.MAX_JSON_SAFE_INT \
		and spurs_item != null and spurs_item.promoted and tabard_item != null and tabard_item.promoted,
		"G2.4: All-Night Vigil (Abbey+Religion) -> Knightly Dubbing mints promoted $i64 Gilded Spurs & Order Tabard",
		"spurs=0x%s tabard=0x%s abbey=%s" % [
			RealmRng.to_hex64(spurs_iid), RealmRng.to_hex64(tabard_iid), String(vig["abbey_name"])])

	# Full 4-Rank Ladder progression: swear/uphold vow -> Banneret ($i64 Named Oath-Blade) -> win Lists duel -> Grand Commander!
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "uphold_vow", "deed_note": "spared_march_raider"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_true_blade", "action": "swear_vow"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_true_blade", "action": "uphold_vow", "deed_note": "answered_challenge"})
	var bann := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {
		"commandery_id": cid_spur, "action": "promote_banneret", "blade_name": "Dawnbreaker of Valenmere",
	})
	var blade_iid := int(bann.get("oath_blade_item_id", 0))
	var blade_item := ledger.get_item(0, blade_iid)

	# Win a Judicial Trial by Combat to qualify for Grand Commander
	t_sim.record_crime(0, {"deed_kind": "Assault", "subtype": "false_accusation", "faction_id": "crown_watch", "bounty_delta": 120, "witness_ids": [9101], "tick": sim.current_tick, "traced": true})
	var dm := sim.submit_command(0, &"chivalry_demand_trial_by_combat", {"commandery_id": cid_spur, "fight_mode": "self"})
	sim.submit_command(0, &"chivalry_resolve_lists_bout", {"duel_id": int(dm["duel_id"])})
	var gcmd := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_spur, "action": "elevate_grand_commander"})
	_check(bool(bann["ok"]) and blade_iid > RealmRng.MAX_JSON_SAFE_INT and blade_item != null and blade_item.promoted \
		and bool(gcmd["ok"]) and String(gcmd["rank"]) == ChivalricOrderSim.RANK_GRAND_COMMANDER \
		and int(sim.get_commandery(cid_spur)["grand_commander_slot"]) == 0,
		"G2.5: Complete 4-Rank Ladder (SQUIRE -> BACHELOR -> BANNERET [$i64 Oath-Blade] -> GRAND_COMMANDER)",
		"blade=0x%s rank=%s honor=%d bp" % [
			RealmRng.to_hex64(blade_iid), String(gcmd["rank"]), int(gcmd["honor_bp"])])

	_digest_parts.append(["g2_dubbing_ladder", sim.state_hash(), RealmRng.to_hex64(spurs_iid), RealmRng.to_hex64(blade_iid)])


# ===================================================================== Gate G3: Sworn Vows & Ceremonial Oathbreaker Degradation

func _gate_g3_sworn_vows_and_oathbreaker_degradation() -> void:
	print("\n[Gate G3] Sworn Chivalric Vows, Stipend Tithe vs Ceremonial oath_broken_degradation & Inverted Escutcheon")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92200, "Sir Gareth the Steadfast", "Highkeep", "imperial", 4000)
	ledger.join_player(1, 92201, "Sir Malcor the Perjured", "Ironmarch", "hearthfolk", 4000)
	var m_sim := MountedCombatSim.new(WORLD_SEED & 0x7FFFFFFF)
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)

	var sim := ChivalricOrderSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, null, m_sim, null, rel_sim)
	sim.register_slot(0, "Sir Gareth the Steadfast", "imperial", 4000, 92200)
	sim.register_slot(1, "Sir Malcor the Perjured", "hearthfolk", 4000, 92201)

	var cid0 := sim.commandery_id_for_order("gilded_spur")
	var cid1 := sim.commandery_id_for_order("silver_gauntlet")
	# Mount up Slot 1 so we verify gilded spurs equipped at dubbing & physically stripped upon degradation!
	var m1 := m_sim.register_mount(1, "warhorse", "Ashwind")
	m_sim.mount_up(1, int(m1["mount_id"]))

	for pair: Array in [[0, cid0], [1, cid1]]:
		var sl := int(pair[0])
		var cid := int(pair[1])
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "swear_squirehood"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "pell_sword_drill"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
		sim.submit_command(sl, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "complete_vigil"})
		sim.submit_command(sl, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "dub_knight_bachelor"})

	# Slot 0 swears & upholds vow_of_mercy & vow_of_poverty_tithe -> honor & combat bonus rise, stipend tithes cleanly!
	var cb_before := sim.effective_combat_bonus_bp(0)
	var sw0 := sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	var sw0b := sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "swear_vow"})
	var up0 := sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "uphold_vow"})
	var stip0 := sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "collect_stipend"})
	var cb_after := sim.effective_combat_bonus_bp(0)
	var acct := sim.audit_copper_accounting()
	_check(bool(sw0["ok"]) and bool(sw0b["ok"]) and bool(up0["ok"]) and bool(stip0["ok"]) \
		and cb_after > cb_before and int(stip0["tithe_cp"]) > 0 and bool(acct["ok"]),
		"G3.1: Sworn Chivalric Vows raise combat/honor bonus & tithe stipend with 0 cp drift",
		"combat=%d->%d bp tithe=%d cp drift=%d" % [cb_before, cb_after, int(stip0["tithe_cp"]), int(acct["total_drift_cp"])])

	# Slot 1 swears vow_of_mercy -> BREAKS IT by slaying a yielded prisoner -> ceremonial oath_broken_degradation!
	var spurs_before := String((m_sim.get_slot_state(1)["mounts"][int(m1["mount_id"])] as Dictionary)["spurs"])
	var upright_sha := String(sim.get_slot_state(1)["escutcheon_sha256"])
	sim.submit_command(1, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	var honor_pre := int(sim.get_slot_state(1)["honor_bp"])
	var deg := sim.submit_command(1, &"chivalry_manage_vow", {
		"vow_id": "vow_of_mercy", "action": "break_vow", "violation_deed": "slay_yielded_prisoner",
	})
	var s1_post := sim.get_slot_state(1)
	var s1_toasts := nf.get_toasts(1)
	_check(bool(deg["ok"]) and String(deg["event_code"]) == "oath_broken_degradation" \
		and (honor_pre - int(s1_post["honor_bp"])) == ChivalricOrderSim.OATHBREAKER_HONOR_PENALTY_BP \
		and bool(s1_post["oathbreaker"]) and String(s1_post["rank"]) == ChivalricOrderSim.RANK_DEGRADED \
		and (s1_post["active_vows"] as Array).is_empty() and s1_toasts.size() >= 1,
		"G3.2: Breaking sworn vow triggers oath_broken_degradation (-4000 bp honor, degraded rank, NoticeFeed infamy)",
		"honor=%d->%d rank=%s toasts=%d" % [honor_pre, int(s1_post["honor_bp"]), String(s1_post["rank"]), s1_toasts.size()])

	# Verify promoted $i64 ItemLedger Gilded Spurs & Order Tabard physically degraded & broken + MountedCombat spurs stripped!
	var sp1 := ledger.get_item(1, int(s1_post["spurs_item_id"]))
	var tb1 := ledger.get_item(1, int(s1_post["tabard_item_id"]))
	var spurs_after := String((m_sim.get_slot_state(1)["mounts"][int(m1["mount_id"])] as Dictionary)["spurs"])
	_check(sp1 != null and String(sp1.condition["state"]) == "broken" and bool(sp1.condition.get("degraded_broken", false)) \
		and int(sp1.condition["durability_hits"]) == 0 and tb1 != null and bool(tb1.condition.get("degraded_broken", false)) \
		and spurs_before == "gilded_masterwork" and spurs_after == "none",
		"G3.3: Promoted $i64 Gilded Spurs & Tabard physically broken (degraded_broken) & mount spurs stripped",
		"spurs_state=%s hits=%d mount_spurs=%s->%s" % [
			String(sp1.condition["state"]), int(sp1.condition["durability_hits"]), spurs_before, spurs_after])

	# Verify Inverted / Defaced Oathbreaker Escutcheon rendering!
	var inv_img_a := ChivalricOrderSim.render_oathbreaker_escutcheon_image(s1_post["arms"] as Dictionary, 64, 76)
	var inv_img_b := ChivalricOrderSim.render_oathbreaker_escutcheon_image(s1_post["arms"] as Dictionary, 64, 76)
	var sha_a := HeraldryGenerator.image_sha256(inv_img_a)
	var sha_b := HeraldryGenerator.image_sha256(inv_img_b)
	_check(bool(s1_post["escutcheon_inverted"]) and bool(s1_post["escutcheon_defaced"]) \
		and sha_a == sha_b and sha_a != upright_sha and String(s1_post["escutcheon_sha256"]) == sha_a,
		"G3.4: Oathbreaker escutcheon hung inverted & defaced with deterministic SHA-256 distinct from upright shield",
		"upright=%s.. inverted=%s.." % [upright_sha.substr(0, 10), sha_a.substr(0, 10)])

	_digest_parts.append(["g3_vows_degradation", sim.state_hash(), sha_a, int(s1_post["honor_bp"])])


# ===================================================================== Gate G4: Judicial Trial by Combat (`TrialSim` + `M9DirectionalCombat`)

func _gate_g4_judicial_trial_by_combat_and_champion_controls() -> void:
	print("\n[Gate G4] Live TrialSim + M9DirectionalCombat + MountedCombatSim Judicial Trial by Combat")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92300, "Sir Percival", "Highkeep", "imperial", 4500)
	ledger.join_player(1, 92301, "Lady Isolde", "Ashenford", "imperial", 4500)
	ledger.join_player(2, 92302, "Forsworn Mordred", "Ironmarch", "hearthfolk", 4500)

	var cc_data := CcData.new(true)
	var t_sim := TrialSim.new(cc_data, WORLD_SEED)
	t_sim.notice_feed = nf
	var c_sim := M9DirectionalCombat.new(WORLD_SEED & 0x7FFFFFFF)
	var m_sim := MountedCombatSim.new(WORLD_SEED & 0x7FFFFFFF)

	var sim := ChivalricOrderSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, t_sim, c_sim, m_sim, null, null)
	sim.register_slot(0, "Sir Percival", "imperial", 4500, 92300)
	sim.register_slot(1, "Lady Isolde", "imperial", 4500, 92301)
	sim.register_slot(2, "Forsworn Mordred", "hearthfolk", 4500, 92302)

	var cid := sim.commandery_id_for_order("gilded_spur")
	# Train & dub Slots 0 and 2 (Slot 2 then breaks vow -> becomes Degraded Oathbreaker!)
	for sl: int in [0, 2]:
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "swear_squirehood"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "pell_sword_drill"})
		sim.submit_command(sl, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
		sim.submit_command(sl, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "complete_vigil"})
		sim.submit_command(sl, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "dub_knight_bachelor"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_true_blade", "action": "swear_vow"})
	sim.submit_command(2, &"chivalry_manage_vow", {"vow_id": "vow_of_true_blade", "action": "swear_vow"})
	sim.submit_command(2, &"chivalry_manage_vow", {"vow_id": "vow_of_true_blade", "action": "break_vow", "violation_deed": "flee_challenged_list"})

	# 1. Slot 0 accused of felony in live TrialSim -> demands Trial by Combat -> wins mounted+directional bout -> acquitted!
	t_sim.record_crime(0, {"deed_kind": "Assault", "subtype": "treason_calumny", "faction_id": "crown_watch", "bounty_delta": 260, "witness_ids": [9301], "tick": sim.current_tick, "traced": true})
	var dem0 := sim.submit_command(0, &"chivalry_demand_trial_by_combat", {"commandery_id": cid, "fight_mode": "self", "bout_mode": "mounted_joust"})
	var res0 := sim.submit_command(0, &"chivalry_resolve_lists_bout", {"duel_id": int(dem0["duel_id"])})
	var ts0 := t_sim.get_slot_status(0)
	_check(bool(dem0["ok"]) and bool(res0["ok"]) and String(res0["event_code"]) == "trial_by_combat_acquitted" \
		and bool(res0["used_live_m9_combat"]) and bool(res0["used_live_mounted_combat"]) \
		and String(res0["trial_verdict"]) == "acquitted" and int(ts0["bounty_cp"]) == 0 and (not bool(ts0["wanted"])),
		"G4.1: Paragon Knight wins Mounted+M9Directional Trial by Combat -> live TrialSim acquitted (bounty -> 0)",
		"code=%s exchanges=%d mounted=%s bounty=%d" % [
			String(res0["event_code"]), int(res0["exchange_count"]), str(res0["used_live_mounted_combat"]), int(ts0["bounty_cp"])])

	# 2. Slot 1 (honorable accused noble) nominates Sworn Champion (Slot 0!) to fight in their stead -> acquitted!
	t_sim.record_crime(1, {"deed_kind": "Theft", "subtype": "court_dispute", "faction_id": "crown_watch", "bounty_delta": 190, "witness_ids": [9302], "tick": sim.current_tick, "traced": true})
	var dem1 := sim.submit_command(1, &"chivalry_demand_trial_by_combat", {
		"commandery_id": cid, "fight_mode": "champion", "champion_slot": 0, "bout_mode": "foot_lists",
	})
	var res1 := sim.submit_command(1, &"chivalry_resolve_lists_bout", {"duel_id": int(dem1["duel_id"])})
	var ts1 := t_sim.get_slot_status(1)
	_check(bool(dem1["ok"]) and String(dem1["champion_name"]) == "Sir Percival" \
		and bool(res1["ok"]) and String(res1["event_code"]) == "trial_by_combat_acquitted" \
		and int(ts1["bounty_cp"]) == 0 and (not bool(ts1["wanted"])),
		"G4.2: Honorable noble nominates Sworn Champion -> wins Judicial Trial by Combat & clears TrialSim bounty",
		"champion=%s verdict=%s bounty=%d" % [String(dem1["champion_name"]), String(res1["trial_verdict"]), int(ts1["bounty_cp"])])

	# 3. Negative Control: Dishonored Oathbreaker (Slot 2) DENIED Sworn Champion substitution (`oathbreaker_must_fight_alone`)!
	t_sim.record_crime(2, {"deed_kind": "Kill", "subtype": "prisoner_slaying", "faction_id": "crown_watch", "bounty_delta": 350, "witness_ids": [9303], "tick": sim.current_tick, "traced": true})
	var bad_champ := sim.submit_command(2, &"chivalry_demand_trial_by_combat", {
		"commandery_id": cid, "fight_mode": "champion", "champion_slot": 0,
	})
	_check((not bool(bad_champ["ok"])) and String(bad_champ["error"]) == "oathbreaker_must_fight_alone",
		"G4.3 NegControl: Dishonored Oathbreaker denied Champion substitution cleanly",
		"err=%s" % String(bad_champ["error"]))

	# 4. Degraded Oathbreaker (Slot 2) fights alone -> loses in Lists -> trial_by_combat_defeated + TrialSim conviction!
	var dem2 := sim.submit_command(2, &"chivalry_demand_trial_by_combat", {"commandery_id": cid, "fight_mode": "self", "bout_mode": "foot_lists"})
	var res2 := sim.submit_command(2, &"chivalry_resolve_lists_bout", {"duel_id": int(dem2["duel_id"])})
	_check(bool(dem2["ok"]) and bool(res2["ok"]) and String(res2["event_code"]) == "trial_by_combat_defeated" \
		and (not bool(res2["hero_won"])) and String(res2["trial_verdict"]) != "acquitted" and bool(res2["used_live_m9_combat"]),
		"G4.4: Degraded Oathbreaker defeated in Lists -> trial_by_combat_defeated & live TrialSim conviction",
		"code=%s verdict=%s hp=%.1f vs %.1f" % [
			String(res2["event_code"]), String(res2["trial_verdict"]),
			float(res2["hero_final_hp"]), float(res2["opponent_final_hp"])])

	_digest_parts.append(["g4_lists_trials", sim.state_hash(), String(res0["event_code"]), String(res2["event_code"]), String(res2["trial_verdict"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_isolation_and_zero_drift() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Paragon Knight-Banneret vs Slot 1 Degraded Oathbreaker)")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92400, "Banneret Roland", "Highkeep", "imperial", 5000)
	ledger.join_player(1, 92401, "Forsworn Corvus", "Ironmarch", "hearthfolk", 5000)
	var cc_data := CcData.new(true)
	var t_sim := TrialSim.new(cc_data, WORLD_SEED)
	t_sim.notice_feed = nf
	var c_sim := M9DirectionalCombat.new(WORLD_SEED & 0x7FFFFFFF)
	var m_sim := MountedCombatSim.new(WORLD_SEED & 0x7FFFFFFF)
	var abbey := MonasticAbbeySim.new(WORLD_SEED)
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)

	var sim := ChivalricOrderSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, t_sim, c_sim, m_sim, abbey, rel_sim)
	sim.register_slot(0, "Banneret Roland", "imperial", 5000, 92400)
	sim.register_slot(1, "Forsworn Corvus", "hearthfolk", 5000, 92401)

	var cid0 := sim.commandery_id_for_order("gilded_spur")
	var cid1 := sim.commandery_id_for_order("silver_gauntlet")

	# Slot 0: Paragon Knight-Banneret completes Squire training + Vigil + Dubbing, upholds vow_of_mercy, wins Trial by Combat!
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "swear_squirehood"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "quintain_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "pell_sword_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "quintain_drill"})
	sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid0, "action": "complete_vigil"})
	sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid0, "action": "dub_knight_bachelor"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	sim.submit_command(0, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "uphold_vow", "deed_note": "spared_captive_lord"})
	sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid0, "action": "promote_banneret"})
	t_sim.record_crime(0, {"deed_kind": "Assault", "subtype": "border_duel_charge", "faction_id": "crown_watch", "bounty_delta": 160, "witness_ids": [9401], "tick": sim.current_tick, "traced": true})
	var d0 := sim.submit_command(0, &"chivalry_demand_trial_by_combat", {"commandery_id": cid0, "fight_mode": "self"})
	var s0_honor_before_s1 := int(sim.get_slot_state(0)["honor_bp"])

	# Slot 1: Breaks vow -> ceremonial spur degradation, inverted heraldry & NoticeFeed infamy!
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid1, "action": "swear_squirehood"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid1, "action": "quintain_drill"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid1, "action": "pell_sword_drill"})
	sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid1, "action": "quintain_drill"})
	sim.submit_command(1, &"chivalry_vigil_and_dubbing", {"commandery_id": cid1, "action": "complete_vigil"})
	sim.submit_command(1, &"chivalry_vigil_and_dubbing", {"commandery_id": cid1, "action": "dub_knight_bachelor"})
	sim.submit_command(1, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "swear_vow"})
	sim.submit_command(1, &"chivalry_manage_vow", {"vow_id": "vow_of_poverty_tithe", "action": "break_vow", "violation_deed": "loot_sanctuary"})

	# Cross-slot tampering attempt BEFORE Slot 0 resolves their own duel!
	var hijack_duel := sim.submit_command(1, &"chivalry_resolve_lists_bout", {"duel_id": int(d0["duel_id"])})
	var steal_stipend := sim.submit_command(1, &"chivalry_enroll_and_drill", {"commandery_id": cid0, "action": "collect_stipend"})

	var s0_honor_after_s1 := int(sim.get_slot_state(0)["honor_bp"])
	sim.submit_command(0, &"chivalry_resolve_lists_bout", {"duel_id": int(d0["duel_id"])})

	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var sp0 := ledger.get_item(0, int(s0["spurs_item_id"]))
	var sp1 := ledger.get_item(1, int(s1["spurs_item_id"]))

	_check(s0_honor_before_s1 == s0_honor_after_s1 \
		and String(s0["rank"]) == ChivalricOrderSim.RANK_KNIGHT_BANNERET and (not bool(s0["oathbreaker"])) \
		and (not bool(s0["escutcheon_inverted"])) and sp0 != null and String(sp0.condition["state"]) == "sound" \
		and bool(s1["oathbreaker"]) and bool(s1["escutcheon_inverted"]) and sp1 != null and bool(sp1.condition.get("degraded_broken", false)),
		"G5.1: Strict 2P Co-op isolation — Slot 1 degradation causes ZERO honor/rank/item/heraldry bleed into Slot 0",
		"S0(rank=%s honor=%d inv=%s spurs=%s) vs S1(rank=%s honor=%d inv=%s spurs=%s)" % [
			String(s0["rank"]), int(s0["honor_bp"]), str(s0["escutcheon_inverted"]), String(sp0.condition["state"]),
			String(s1["rank"]), int(s1["honor_bp"]), str(s1["escutcheon_inverted"]), String(sp1.condition["state"])])

	var acct := sim.audit_copper_accounting()
	_check((not bool(hijack_duel["ok"])) and String(hijack_duel["error"]) == "duel_owned_by_other_slot" \
		and (not bool(steal_stipend["ok"])) and bool(acct["ok"]),
		"G5.2: Cross-slot duel/stipend tampering rejected & 0 cp accounting drift across 2P session",
		"hijack_err=%s stipend_err=%s drift=%d cp" % [
			String(hijack_duel["error"]), String(steal_stipend["error"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash(), int(s0["honor_bp"]), int(s1["honor_bp"])])


# ===================================================================== Gate G6: Lossless $i64, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 State Persistence, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(127)
	var ledger := ItemLedger.new(null, WORLD_SEED, 105, 1440 * 21)
	ledger.join_player(0, 92500, "Sir Roland", "Highkeep", "imperial", 4500)
	var sim := ChivalricOrderSim.new(WORLD_SEED)
	sim.attach_subsystems(null, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Roland", "imperial", 4500, 92500)
	sim.register_slot(1, "Forsworn Corvus", "hearthfolk", 4000, 92501)

	var cid := sim.commandery_id_for_order("gilded_spur")
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "swear_squirehood"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "pell_sword_drill"})
	sim.submit_command(0, &"chivalry_enroll_and_drill", {"commandery_id": cid, "action": "quintain_drill"})
	var vig := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "complete_vigil"})
	var dub := sim.submit_command(0, &"chivalry_vigil_and_dubbing", {"commandery_id": cid, "action": "dub_knight_bachelor"})
	var orig_hash := sim.state_hash()
	var vid := int(vig["vigil_id"])
	var sp_id := int(dub["spurs_item_id"])

	# G6.1: export_state_dict / import_state_dict lossless $i64 + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := ChivalricOrderSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["total_fees_collected_cp"] = int(bad_snap["total_fees_collected_cp"]) + 777
	var bad_imp := ChivalricOrderSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and cid > RealmRng.MAX_JSON_SAFE_INT and vid > RealmRng.MAX_JSON_SAFE_INT and sp_id > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.commanderies.has(cid) and int(sim2.get_slot_state(0)["spurs_item_id"]) == sp_id \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict round-trip bit-identical & tampered checksum rejected",
		"hash=%s cid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(cid), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := ChivalricOrderSim.unpack_format3_envelope(env_bytes)
	var restored: ChivalricOrderSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := ChivalricOrderSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := ChivalricOrderSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/combat/chivalry/**
	var files := _list_gd_files("res://combat/chivalry")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(cid), RealmRng.to_hex64(sp_id)])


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
