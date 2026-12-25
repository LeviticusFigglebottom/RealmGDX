extends SceneTree
## Integrated Headless Test Suite for Step 4a Notables v2 & PoliticalActions:
##   - NV1: Live Chronicle GDExtension seeding + policy tag cross-check with data/cultures/_shared.json
##   - NV2: 6 trait-driven Ambitions + blocked stall -> ambition_blocked Situation + fulfill & thwart
##   - NV3: 2 Succession Laws (Primogeniture vs Elective) + Envoy swing + Heirless Succession Crisis
##   - NV4: All 5 Conspiracy Plot Kinds + all intervention verbs (discover, join, warn, blackmail, expose)
##   - NV5: All 6 Policies with visible world surfaces + Town Crier proclamations + conflict/repeal rules
##   - NV6: 2-Slot bidirectional isolation + CommandOps/CommandBus execution + NoticeFeed surfacing isolation
##   - NV7: Real SaveGame Format-3 `NOTB` chunk round-trip (section 255 shared + sections 0..254 per-slot),
##          GameSession.register_subsystem("notables", ...) live Chronicle save/load, lossless int64 extremes,
##          and atomic adversarial corruption rejection.
##
## Run twice and compare DETERMINISM_DIGEST:
##   Godot --headless --path game --script res://people/notables/tests/test_notables_integrated.gd

var _passed := 0
var _failed := 0
var _digest_items: Dictionary = {}
var _tmp_dirs: Array[String] = []


func _check(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, "" if detail.is_empty() else (": " + detail)])


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_notables_integ_" + tag)
	_remove_dir_recursive(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp_dirs.append(base)
	return base


static func _remove_dir_recursive(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_remove_dir_recursive(d)
	_tmp_dirs.clear()


func _initialize() -> void:
	print("=== STEP 4A NOTABLES V2 INTEGRATED SUITE ===")
	_test_nv1_live_chronicle_seeding()
	_test_nv2_ambitions()
	_test_nv3_succession_laws()
	_test_nv4_plots_and_interventions()
	_test_nv5_policies_and_surfaces()
	_test_nv6_command_bus_and_notice_feed_isolation()
	_test_nv7_savegame_notb_and_gamesession_roundtrip()
	_cleanup_temps()

	var digest := RealmRng.hash_variant(_digest_items)
	print("PASSED=%d FAILED=%d" % [_passed, _failed])
	print("DETERMINISM_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------
# NV1: Live Chronicle Seeding & Data Policy Tag Parity
# ------------------------------------------------------------------------------

func _test_nv1_live_chronicle_seeding() -> void:
	_check(NotablesV2Sim.has_chronicle_extension(), "nv1_chronicle_dll_present")
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var created := bool(ch.create_with(DataRoot.preset_path("old_empire"), 1, DataRoot.schema_path(), {}))
	_check(created, "nv1_chronicle_create_old_empire")
	ch.run_years(15)

	var sim := NotablesV2Sim.new(1)
	var tag_chk := sim.validate_policy_tags()
	_check(bool(tag_chk["ok"]) and int(tag_chk["checked"]) == 6, "nv1_policy_tags_match_shared_json", str(tag_chk))

	var seed_res := sim.seed_from_chronicle(ch, 48)
	_check(bool(seed_res["ok"]), "nv1_seed_from_chronicle_ok", String(seed_res.get("error", "")))
	_check(int(seed_res["realms_loaded"]) >= 1, "nv1_realms_loaded")
	_check(int(seed_res["settlements_loaded"]) >= 2, "nv1_settlements_loaded")
	_check(int(seed_res["notables_loaded"]) >= 6, "nv1_notables_loaded", "got %d" % int(seed_res["notables_loaded"]))
	_check(int(seed_res["ambitions_assigned"]) >= 4, "nv1_ambitions_assigned")

	# Reject null / bad Chronicle atomically
	var h_before := sim.state_hash()
	_check(not bool(sim.seed_from_chronicle(null)["ok"]), "nv1_reject_null_chronicle")
	_check(sim.state_hash() == h_before, "nv1_null_seed_no_mutation")

	_digest_items["nv1_live"] = {
		"chronicle_hash": String(seed_res["live_chronicle_hash"]),
		"sim_hash": sim.state_hash(),
		"counts": [int(seed_res["realms_loaded"]), int(seed_res["settlements_loaded"]), int(seed_res["notables_loaded"])],
	}


# ------------------------------------------------------------------------------
# NV2: 6 Trait-Driven Ambitions + ambition_blocked Situation + Fulfillment & Frustration
# ------------------------------------------------------------------------------

func _test_nv2_ambitions() -> void:
	var sim := NotablesV2Sim.new(101)
	sim.seed_synthetic_fixture("imperial_succession")
	_check(NotablesV2Sim.AMBITION_CATALOG.size() == 6, "nv2_6_ambitions_catalog")

	# Verify trait alignment: Abbess Maren (pious=88) prefers build_sanctuary over monopolize_trade
	var sc_sanc := float(sim.score_ambition_for_notable(100007, "build_sanctuary")["score"])
	var sc_trade := float(sim.score_ambition_for_notable(100007, "monopolize_trade")["score"])
	_check(sc_sanc > sc_trade, "nv2_pious_prefers_sanctuary")

	# Assign all 6 ambitions across 6 notables
	_check(bool(sim.assign_ambition(100005, "claim_seat", 500001)["ok"]), "nv2_assign_claim_seat")
	_check(bool(sim.assign_ambition(100008, "monopolize_trade", 300002)["ok"]), "nv2_assign_monopolize_trade")
	_check(bool(sim.assign_ambition(100006, "crush_rival", 100005, 100005)["ok"]), "nv2_assign_crush_rival_blocked")
	_check(bool(sim.assign_ambition(100007, "build_sanctuary", 300001)["ok"]), "nv2_assign_build_sanctuary")
	_check(bool(sim.assign_ambition(100010, "reform_law", 500001)["ok"]), "nv2_assign_reform_law")
	_check(bool(sim.assign_ambition(100009, "raise_warband", 300001)["ok"]), "nv2_assign_raise_warband")

	# Step 10 days: blocked crush_rival stalls -> opens ambition_blocked Situation!
	sim.step_days(10)
	var malrik_amb: Dictionary = (sim.notables[100006]["ambitions"] as Array)[0]
	_check(String(malrik_amb["state"]) == "blocked" and int(malrik_amb["situation_id"]) != 0, "nv2_ambition_blocked_situation_opened")
	var sit_blk: Dictionary = sim.situations[int(malrik_amb["situation_id"])]
	_check(String(sit_blk["kind_token"]) == "ambition_blocked" and String(sit_blk["state"]) == "open", "nv2_ambition_blocked_sit_valid")

	# Continue 15 more days: unblocked ambitions fulfill, blocked ambition frustrates -> thwarted
	sim.step_days(15)
	var fulfilled_n := 0
	var thwarted_n := 0
	for nid: int in [100005, 100006, 100007, 100008, 100009, 100010]:
		var a0: Dictionary = (sim.notables[nid]["ambitions"] as Array)[0]
		if String(a0["state"]) == "fulfilled":
			fulfilled_n += 1
		elif String(a0["state"]) == "thwarted":
			thwarted_n += 1
	_check(fulfilled_n >= 4, "nv2_unblocked_ambitions_fulfilled", "got %d" % fulfilled_n)
	_check(thwarted_n >= 1, "nv2_blocked_ambition_thwarted", "got %d" % thwarted_n)

	_digest_items["nv2_ambitions"] = {"hash": sim.state_hash(), "fulfilled": fulfilled_n, "thwarted": thwarted_n}


# ------------------------------------------------------------------------------
# NV3: 2 Succession Laws (Primogeniture vs Elective) + Envoy Swing + Heirless Crisis
# ------------------------------------------------------------------------------

func _test_nv3_succession_laws() -> void:
	# A. Primogeniture seats Prince Rowan (weak underage heir) -> legitimacy drop + contested situation
	var sim_p := NotablesV2Sim.new(202)
	sim_p.seed_synthetic_fixture("imperial_succession")
	var rp := sim_p.trigger_ruler_death(500001, "illness")
	_check(bool(rp["ok"]) and String(rp["law"]) == "primogeniture", "nv3_primo_ok")
	_check(int(rp["successor_id"]) == 100002, "nv3_primo_seats_eldest_child", "got %d" % int(rp["successor_id"]))
	_check(bool(rp["weak_heir"]) and bool(rp["contested"]) and float(rp["legitimacy_delta"]) < -0.15, "nv3_primo_weak_heir_penalty")
	_check(int(rp["situation_id"]) != 0, "nv3_primo_contested_situation")

	# B. Elective without envoy backing seats Duke Corvin Thorne (100005)
	var sim_e1 := NotablesV2Sim.new(202)
	sim_e1.seed_synthetic_fixture("imperial_succession")
	sim_e1.set_succession_law(500001, "elective")
	var re1 := sim_e1.trigger_ruler_death(500001, "illness")
	_check(bool(re1["ok"]) and String(re1["law"]) == "elective", "nv3_elective_ok")
	_check(int(re1["successor_id"]) == 100005, "nv3_elective_seats_duke_corvin", "got %d" % int(re1["successor_id"]))
	_check(int(re1["successor_id"]) != int(rp["successor_id"]), "nv3_primo_vs_elective_different_rulers")
	_check((re1["elector_ballots"] as Array).size() >= 5, "nv3_elective_ballots_logged")

	# C. Elective WITH envoy endorsement & bribe swings election to Baron Malrik Vane (100006)
	var sim_e2 := NotablesV2Sim.new(202)
	sim_e2.seed_synthetic_fixture("imperial_succession")
	sim_e2.set_succession_law(500001, "elective")
	var pa := PoliticalActions.new(sim_e2)
	pa.join_slot(0, "Envoy Mara", 500001, 300001, 300, 35.0)
	var end_res := pa.endorse_candidate(0, 500001, 100006, 120)
	_check(bool(end_res["ok"]), "nv3_endorse_ok")
	var re2 := sim_e2.trigger_ruler_death(500001, "illness")
	_check(bool(re2["ok"]) and int(re2["successor_id"]) == 100006, "nv3_envoy_swings_election", "got %d" % int(re2["successor_id"]))
	_check(int(re2["swayed_electors"]) >= 1, "nv3_swayed_electors_logged")

	# D. Heirless Primogeniture -> SuccessionCrisis + Interregnum
	var sim_h := NotablesV2Sim.new(202)
	sim_h.seed_synthetic_fixture("heirless_realm")
	var rh := sim_h.trigger_ruler_death(500099, "natural")
	_check(bool(rh["ok"]) and bool(rh["heirless_crisis"]) and int(rh["successor_id"]) == 0, "nv3_heirless_crisis")
	_check(bool(sim_h.realms[500099]["interregnum"]), "nv3_interregnum_flagged")

	_digest_items["nv3_succession"] = {
		"primo_hash": sim_p.state_hash(),
		"elective_base_hash": sim_e1.state_hash(),
		"elective_swayed_hash": sim_e2.state_hash(),
		"heirless_hash": sim_h.state_hash(),
	}


# ------------------------------------------------------------------------------
# NV4: All 5 Conspiracy Plot Kinds + All Intervention Verbs
# ------------------------------------------------------------------------------

func _test_nv4_plots_and_interventions() -> void:
	var plot_hashes: Dictionary = {}

	# Test execution of all 5 plot kinds in clean fixtures
	for kind: String in ["assassinate_ruler", "usurp_seat", "embezzle_tithe", "frame_rival", "sabotage_granary"]:
		var sim := NotablesV2Sim.new(303)
		sim.seed_synthetic_fixture("imperial_succession")
		sim.configure({"plot_rate_scale": 2.0})
		var target := 100001 if kind in ["assassinate_ruler", "usurp_seat"] else (100005 if kind == "frame_rival" else 300001)
		var cr := sim.create_plot(kind, 100006, target, 500001, 300001, [100011])
		_check(bool(cr["ok"]), "nv4_create_" + kind, String(cr.get("error", "")))
		var pid := int(cr["plot"]["id"])
		sim.step_days(8)
		_check(String(sim.plots[pid]["state"]) == "executed", "nv4_execute_" + kind, String(sim.plots[pid]["state"]))
		plot_hashes[kind] = sim.state_hash()

	# Test all intervention verbs: discover, join, warn, blackmail, expose
	var sim_i := NotablesV2Sim.new(304)
	sim_i.seed_synthetic_fixture("imperial_succession")
	var pa := PoliticalActions.new(sim_i)
	pa.join_slot(0, "Spymaster A", 500001, 300001, 200, 25.0)
	pa.join_slot(1, "Spymaster B", 500001, 300001, 200, 25.0)

	var p_a := int(sim_i.create_plot("embezzle_tithe", 100006, 500001, 500001, 300001, [100011])["plot"]["id"])
	_check(bool(pa.discover_plot_secret(0, p_a)["ok"]), "nv4_discover_secret")
	_check(bool(pa.join_plot(0, p_a)["ok"]), "nv4_join_plot")
	_check(bool(pa.warn_plot_target(1, p_a)["ok"]), "nv4_warn_plot_target")
	var bm := pa.blackmail_plotter(1, p_a)
	_check(bool(bm["ok"]) and int(bm["payout"]) >= 15, "nv4_blackmail_plotter")
	var exp := pa.expose_plot(1, p_a)
	_check(bool(exp["ok"]) and bool(exp["target_saved"]), "nv4_expose_plot")
	_check(String(sim_i.plots[p_a]["state"]) == "exposed", "nv4_plot_state_exposed")
	_check(String(sim_i.notables[100006]["status"]) == "jailed", "nv4_leader_jailed")

	_digest_items["nv4_plots"] = {"kinds": plot_hashes, "interventions": pa.state_hash()}


# ------------------------------------------------------------------------------
# NV5: 6 Policies With Visible World Surfaces + Proclamations
# ------------------------------------------------------------------------------

func _test_nv5_policies_and_surfaces() -> void:
	var sim := NotablesV2Sim.new(404)
	sim.seed_synthetic_fixture("imperial_succession")
	var base_surf := sim.compute_world_surfaces(300001)

	# Enact grain_tariff -> higher grain price, tax rate, unrest, proclamation
	var e_gt := sim.enact_policy(500001, "grain_tariff", 100001)
	_check(bool(e_gt["ok"]), "nv5_enact_grain_tariff")
	var surf_gt := sim.compute_world_surfaces(300001)
	_check(float(surf_gt["effective_prices"]["grain"]) > float(base_surf["effective_prices"]["grain"]), "nv5_grain_price_rises")
	_check(float(surf_gt["tax_rate"]) > float(base_surf["tax_rate"]), "nv5_tax_rises")
	_check(not (surf_gt["proclamations"] as Array).is_empty(), "nv5_proclamation_emitted")

	# Conflicting policy free_charter rejected while grain_tariff active
	_check(not bool(sim.enact_policy(500001, "free_charter", 100001)["ok"]), "nv5_conflict_rejected")

	# Enact curfew_watch, sanctuary_tithe, conscription_levy, hearth_fire_code
	for pid: String in ["curfew_watch", "sanctuary_tithe", "conscription_levy", "hearth_fire_code"]:
		_check(bool(sim.enact_policy(500001, pid, 100001)["ok"]), "nv5_enact_" + pid)
	var surf_all := sim.compute_world_surfaces(300001)
	_check(bool(surf_all["curfew_active"]), "nv5_curfew_active")
	_check(float(surf_all["guard_patrol_mult"]) > 1.8, "nv5_guard_patrol_elevated")
	_check(float(surf_all["fine_mult"]) > 1.5, "nv5_fine_mult_elevated")

	# Repeal grain_tariff -> free_charter now succeeds and lowers prices!
	_check(bool(sim.repeal_policy(500001, "grain_tariff", 100001)["ok"]), "nv5_repeal_grain_tariff")
	_check(bool(sim.enact_policy(500001, "free_charter", 100001)["ok"]), "nv5_enact_free_charter")
	var surf_fc := sim.compute_world_surfaces(300001)
	_check("open_market" in (surf_fc["policy_tags"] as Array), "nv5_free_charter_tag_active")

	_digest_items["nv5_policies"] = {"hash": sim.state_hash(), "procl_count": sim.proclamations.size()}


# ------------------------------------------------------------------------------
# NV6: 2-Slot Isolation + CommandOps / CommandBus + NoticeFeed Surfacing
# ------------------------------------------------------------------------------

func _test_nv6_command_bus_and_notice_feed_isolation() -> void:
	_check(PoliticalActions.register_command_ops(), "nv6_register_command_ops")
	for op_name: StringName in PoliticalActions.POLITICAL_OPS.keys():
		_check(CommandOps.has(op_name) and CommandOps.route(op_name) == CommandOps.Route.SIM, "nv6_op_registered_" + String(op_name))

	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)

	var sim := NotablesV2Sim.new(505, nf)
	sim.seed_synthetic_fixture("imperial_succession")
	sim.assign_ambition(100007, "build_sanctuary", 300001)
	var plot_id := int(sim.create_plot("sabotage_granary", 100006, 300001, 500001, 300001, [100011])["plot"]["id"])

	var pa := PoliticalActions.new(sim, nf)
	pa.join_slot(0, "Envoy A", 500001, 300001, 250, 30.0)
	pa.join_slot(1, "Envoy B", 500001, 300002, 250, 30.0)

	# Wire canonical CommandBus + PlayerSlots
	var pslots := PlayerSlots.new()
	var actor0 := int(pa.get_slot_state(0)["actor_id"])
	var actor1 := int(pa.get_slot_state(1)["actor_id"])
	pslots.join(actor0, 0, 0)
	pslots.join(actor1, 0, 1)
	var bus := CommandBus.new(pslots)
	bus.sim_sink = func(cmd: GameCommand) -> void: pa.execute_command(cmd)

	# Slot 0 acts via CommandBus -> slot 1 ledger MUST remain bit-identical!
	var s1_hash_before := pa.slot_hash(1)
	var s1_journal_before: int = nf.get_journal(1).size()
	var c0_secret := GameCommand.make(actor0, &"discover_plot_secret", {"plot_id": plot_id}, 0, 1)
	var c0_bm := GameCommand.make(actor0, &"blackmail_plotter", {"plot_id": plot_id}, 0, 2)
	_check(bus.submit(c0_secret) == "", "nv6_bus_submit_slot0_secret")
	_check(bus.submit(c0_bm) == "", "nv6_bus_submit_slot0_blackmail")
	_check(bus.flush() == 2, "nv6_bus_flush_2")
	_check(bool(pa.last_command_result["ok"]), "nv6_bus_exec_ok")
	_check(pa.slot_hash(1) == s1_hash_before, "nv6_slot0_does_not_mutate_slot1")
	_check(nf.get_journal(1).size() == s1_journal_before, "nv6_slot0_private_deed_does_not_leak_to_slot1_feed")
	_check(nf.get_journal(0).size() > s1_journal_before, "nv6_slot0_private_deed_surfaced_to_slot0")

	# Slot 1 acts via CommandBus -> slot 0 ledger MUST remain bit-identical!
	var s0_hash_before := pa.slot_hash(0)
	var c1_lobby := GameCommand.make(actor1, &"lobby_policy", {"realm_id": 500001, "policy_id": "hearth_fire_code", "support": true, "coin_spent": 40}, 1, 1)
	var c1_amb := GameCommand.make(actor1, &"back_ambition", {"notable_id": 100007, "ambition_id": "build_sanctuary", "coin_gift": 20}, 1, 2)
	_check(bus.submit(c1_lobby) == "", "nv6_bus_submit_slot1_lobby")
	_check(bus.submit(c1_amb) == "", "nv6_bus_submit_slot1_ambition")
	_check(bus.flush() == 2, "nv6_bus_flush_slot1_2")
	_check(pa.slot_hash(0) == s0_hash_before, "nv6_slot1_does_not_mutate_slot0")
	_check("hearth_fire_code" in (sim.realms[500001]["active_policies"] as Array), "nv6_slot1_lobby_enacted_policy")
	# World-wide PolicyEnacted arrived in BOTH slots' arrival queues / notice boards!
	_check(nf.get_notice_board(0, 300001).size() >= 1 and nf.get_notice_board(1, 300001).size() >= 1, "nv6_policy_surfaced_to_both_slots")

	_digest_items["nv6_isolation"] = {
		"slot0_hash": pa.slot_hash(0),
		"slot1_hash": pa.slot_hash(1),
		"bundle_hash": pa.state_hash(),
		"nf0_journal": nf.get_journal(0).size(),
		"nf1_journal": nf.get_journal(1).size(),
	}


# ------------------------------------------------------------------------------
# NV7: SaveGame Format-3 NOTB Round-Trip + GameSession Integration + Int64 + Hardening
# ------------------------------------------------------------------------------

func _test_nv7_savegame_notb_and_gamesession_roundtrip() -> void:
	var tmp := _make_temp_dir("notb_save")

	# 1. Build rich NotablesV2Sim + PoliticalActions with extreme 64-bit int64 IDs!
	var sim := NotablesV2Sim.new(RealmRng.INT64_MAX - 17)
	sim.seed_synthetic_fixture("imperial_succession")
	var big_realm_id: int = (1 << 58) | 0x123456789abc
	var big_setl_id: int = (1 << 57) | 0x0fedcba98765
	var big_not_id: int = RealmRng.INT64_MAX - 99
	sim.realms[big_realm_id] = (sim.realms[500001] as Dictionary).duplicate(true)
	sim.realms[big_realm_id]["id"] = big_realm_id
	sim.realms[big_realm_id]["name"] = "High Frontier March"
	sim.realms[big_realm_id]["leader"] = big_not_id
	sim.realms[big_realm_id]["capital"] = big_setl_id
	sim.realms[big_realm_id]["settlement_ids"] = [big_setl_id]
	sim.settlements[big_setl_id] = (sim.settlements[300001] as Dictionary).duplicate(true)
	sim.settlements[big_setl_id]["id"] = big_setl_id
	sim.settlements[big_setl_id]["owner"] = big_realm_id
	sim.notables[big_not_id] = (sim.notables[100001] as Dictionary).duplicate(true)
	sim.notables[big_not_id]["id"] = big_not_id
	sim.notables[big_not_id]["liege"] = big_realm_id
	sim.notables[big_not_id]["residence"] = big_setl_id
	sim.notables[big_not_id]["birth_tick"] = RealmRng.INT64_MIN + 4096

	sim.enact_policy(500001, "curfew_watch", 100001)
	var pid := int(sim.create_plot("embezzle_tithe", 100006, 500001, 500001, 300001, [100011])["plot"]["id"])
	var pa := PoliticalActions.new(sim)
	pa.join_slot(0, "Host Envoy", 500001, 300001, 200, 28.0)
	pa.join_slot(1, "Co-op Envoy", big_realm_id, big_setl_id, 180, 22.0)
	pa.discover_plot_secret(0, pid)
	pa.blackmail_plotter(0, pid)
	pa.lobby_policy(1, 500001, "sanctuary_tithe", true, 30)

	var hash_before := pa.state_hash()

	# 2. Direct SaveGame Format-3 `.rlmsav` round-trip with `NOTB` chunk (section 255 + slot sections 0 & 1)
	var notb_chunk := pa.build_notb_chunk([0, 1])
	var pslt_bytes := SaveGame.pslt_payload([0, 1])
	var hdr := {
		"world_seed": sim.world_seed,
		"tick": sim.sim_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "test-notb",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": 0,
		"player_slot_count": 2,
		"label": "NOTB Roundtrip Proof",
		"world_id": "world-notb",
	}
	var env_res := SaveGame.build_envelope(hdr, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", pslt_bytes),
		notb_chunk,
	])
	_check(bool(env_res["ok"]), "nv7_build_notb_envelope", String(env_res.get("error", "")))
	var sav_path := tmp.path_join("direct_notb.rlmsav")
	_check(bool(SaveGame.atomic_write(sav_path, env_res["bytes"], false)["ok"]), "nv7_savegame_write_notb")

	var read_res := SaveGame.load_file_with_recovery(sav_path)
	_check(bool(read_res["ok"]), "nv7_savegame_read_notb", String(read_res.get("error", "")))
	var chunks_by_tag: Dictionary = read_res["envelope"]["chunks_by_tag"]
	_check(chunks_by_tag.has("NOTB"), "nv7_notb_chunk_present")
	var dsecs: Dictionary = chunks_by_tag["NOTB"]["decoded_sections"]
	_check(dsecs.has("255") and dsecs.has("0") and dsecs.has("1"), "nv7_notb_sections_255_0_1")

	var sim_restored := NotablesV2Sim.new(1)
	var pa_restored := PoliticalActions.new(sim_restored)
	var lres := pa_restored.load_notb_chunk(chunks_by_tag["NOTB"])
	_check(bool(lres["ok"]), "nv7_load_notb_chunk_ok", String(lres.get("error", "")))
	_check(pa_restored.state_hash() == hash_before, "nv7_notb_roundtrip_bit_identical_hash")
	_check(sim_restored.realms.has(big_realm_id) and sim_restored.notables.has(big_not_id), "nv7_int64_entity_ids_preserved")
	_check(int(sim_restored.notables[big_not_id]["birth_tick"]) == RealmRng.INT64_MIN + 4096, "nv7_int64_min_preserved")
	_check(int(pa_restored.get_slot_state(1)["realm_id"]) == big_realm_id, "nv7_slot1_int64_preserved")

	# 15-day forward determinism match after SaveGame NOTB round-trip!
	sim.step_days(15)
	sim_restored.step_days(15)
	_check(pa.state_hash() == pa_restored.state_hash(), "nv7_15d_continuation_bit_identical")

	# 3. Full GameSession live Chronicle + register_subsystem("notables", ...) Format-3 save/load!
	var sess1 := GameSession.new(13, "world-gs-notb")
	sess1.set_threads(4)
	_check(bool(sess1.create_world(13, "old_empire")["ok"]), "nv7_gamesession_create_world")
	sess1.chronicle.run_years(5)
	var gsim1 := NotablesV2Sim.new(13, sess1.notice_feed)
	_check(bool(gsim1.seed_from_chronicle(sess1.chronicle, 24)["ok"]), "nv7_gsim_seed_from_chronicle")
	var gpa1 := PoliticalActions.new(gsim1, sess1.notice_feed)
	var first_rid: int = NotablesV2Sim._sorted_int_keys(gsim1.realms)[0]
	var first_sid: int = int(gsim1.realms[first_rid]["capital"])
	_check(bool(gpa1.join_slot(0, "GS Host", first_rid, first_sid, 200, 25.0)["ok"]), "nv7_gpa1_slot0")
	_check(bool(gpa1.join_slot(1, "GS Guest", first_rid, first_sid, 180, 20.0)["ok"]), "nv7_gpa1_slot1")
	sess1.join_slot(int(gpa1.get_slot_state(0)["actor_id"]), first_sid, 0)
	sess1.join_slot(int(gpa1.get_slot_state(1)["actor_id"]), first_sid, 1)
	gpa1.lobby_policy(0, first_rid, "hearth_fire_code", true, 30)
	sess1.register_subsystem("notables", gpa1)
	_check(sess1.get_subsystem("notables") == gpa1, "nv7_register_subsystem_notables")

	var gs_sav_path := tmp.path_join("gamesession_notb.rlmsav")
	var gs_sv := sess1.save_to_file(gs_sav_path, {"label": "Live Chronicle + NOTB"})
	_check(bool(gs_sv["ok"]), "nv7_gamesession_save_ok", String(gs_sv.get("error", "")))

	var sess2 := GameSession.new(1, "")
	sess2.set_threads(4)
	var gsim2 := NotablesV2Sim.new(1, sess2.notice_feed)
	var gpa2 := PoliticalActions.new(gsim2, sess2.notice_feed)
	sess2.register_subsystem("notables", gpa2)
	var gs_ld := sess2.load_from_file(gs_sav_path)
	_check(bool(gs_ld["ok"]), "nv7_gamesession_load_ok", String(gs_ld.get("error", "")))
	_check(gpa2.state_hash() == gpa1.state_hash(), "nv7_gamesession_notb_bit_identical")
	_check(String(sess2.chronicle.state_hash()) == String(sess1.chronicle.state_hash()), "nv7_gamesession_chronicle_bit_identical")

	# 4. Adversarial corruption hardening (zero mutation on reject!)
	var good_json := pa_restored.save_json()
	var h_guard := pa_restored.state_hash()
	_check(not bool(pa_restored.load_json("{malformed")["ok"]), "nv7_reject_malformed_json")
	_check(not bool(pa_restored.load_json(good_json.replace("curfew_watch", "grain_tariff"))["ok"]), "nv7_reject_tampered_checksum")
	var bad_dict := pa_restored.to_save_dict()
	bad_dict["state_hash_hex"] = "0000000000000000"
	_check(not bool(pa_restored.from_save_dict(bad_dict)["ok"]), "nv7_reject_wrong_checksum_dict")
	_check(pa_restored.state_hash() == h_guard, "nv7_adversarial_zero_mutation")

	_digest_items["nv7_notb_save"] = {
		"direct_notb_hash_15d": pa_restored.state_hash(),
		"gamesession_notb_hash": gpa2.state_hash(),
		"gamesession_chronicle_hash": String(sess2.chronicle.state_hash()),
	}
