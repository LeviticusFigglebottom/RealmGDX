extends SceneTree
## Unit, determinism & 2-slot isolation test for GAPS G-45 ElectionCampaignSim.
##   godot --headless --path game --script res://politics/tests/test_election_campaign_sim.gd

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _make_electors() -> Array:
	return [
		{"id": 101, "name": "Elector A", "traits": {"bold": 50, "loyal": 40, "greedy": -10, "honest": 30}, "opinions": {"npc_1": 120, "slot_0": 90, "slot_1": 90}},
		{"id": 102, "name": "Elector B", "traits": {"greedy": 60, "honest": -20, "kind": 10}, "opinions": {"npc_1": 100, "slot_0": 80, "slot_1": 80}},
		{"id": 103, "name": "Elector C", "traits": {"kind": 60, "pious": 50, "honest": 40}, "opinions": {"npc_1": 110, "slot_0": 100, "slot_1": 100}},
		{"id": 104, "name": "Elector D", "traits": {"bold": 40, "loyal": 30, "ambitious": 20}, "opinions": {"npc_1": 90, "slot_0": 95, "slot_1": 85}},
		{"id": 105, "name": "Elector E", "traits": {"ambitious": 50, "hot": 30, "greedy": 20}, "opinions": {"npc_1": 130, "slot_0": 70, "slot_1": 120}},
	]


func _run_scenario(seed_val: int) -> Dictionary:
	var feed := NoticeFeed.new(false)
	feed.register_slot(0)
	feed.register_slot(1)
	var sim := ElectionCampaignSim.new(seed_val, feed)
	sim.join_slot(0)
	sim.join_slot(1)
	var op := sim.open_campaign("belorgard_council", 4, _make_electors(), [
		{"id": "npc_1", "name": "Incumbent Orin", "platform_id": "custom_and_oath"}
	], 5)
	var cid := int(op["campaign_id"])
	var low_rank := sim.stand_candidate(0, cid, "strong_watch", 1)
	var s0_ok := sim.stand_candidate(0, cid, "strong_watch", 3, "Warden Mira")
	var s1_ok := sim.stand_candidate(1, cid, "realm_expansion", 3, "Factor Hal")
	var lob := sim.lobby_elector(0, cid, 101)
	var bribe_ok := sim.buy_vote(0, cid, 102, 60, 0)         # unwitnessed bribe on greedy elector
	var bribe_wit := sim.buy_vote(1, cid, 103, 60, 2)        # witnessed bribe -> scandal penalty!
	var smear := sim.smear_rival(0, cid, "npc_1", "tax_skimming", false)
	var speech := sim.deliver_speech(0, cid, "strong_watch")
	var pre_save := sim.export_state_dict()
	var pre_digest := sim.state_digest()
	var closed := sim.advance_day(5)
	return {
		"sim": sim,
		"low_rank": low_rank,
		"s0_ok": s0_ok,
		"s1_ok": s1_ok,
		"lob": lob,
		"bribe_ok": bribe_ok,
		"bribe_wit": bribe_wit,
		"smear": smear,
		"speech": speech,
		"pre_save": pre_save,
		"pre_digest": pre_digest,
		"closed": closed,
		"final_digest": sim.state_digest(),
		"feed": feed,
	}


func _run() -> void:
	var a := _run_scenario(777)
	var b := _run_scenario(777)

	_ok(not bool((a["low_rank"] as Dictionary)["ok"]) and String((a["low_rank"] as Dictionary)["reason"]) == "rank_too_low",
		"rank gate blocks standing below min_stand_rank")
	_ok(bool((a["s0_ok"] as Dictionary)["ok"]) and bool((a["s1_ok"] as Dictionary)["ok"]),
		"both player slots 0 and 1 stand independently in the same election")
	_ok(bool((a["lob"] as Dictionary)["ok"]) and int((a["lob"] as Dictionary)["lobby_bp"]) > 0,
		"lobbying boosts elector support")
	_ok(int((a["bribe_ok"] as Dictionary)["scandal_added_bp"]) == 0 and int((a["bribe_wit"] as Dictionary)["scandal_added_bp"]) > 0,
		"unwitnessed bribe avoids scandal; witnessed bribe adds scandal penalty (%d)" % int((a["bribe_wit"] as Dictionary)["scandal_added_bp"]))
	_ok(bool((a["smear"] as Dictionary)["ok"]) and int((a["smear"] as Dictionary)["target_scandal_added"]) > 0,
		"smear campaign adds scandal to rival candidate")
	_ok(bool((a["speech"] as Dictionary)["ok"]), "assembly speech attitude check succeeds (delta=%d)" % int((a["speech"] as Dictionary)["delta_bp"]))

	var closed: Array = a["closed"]
	_ok(closed.size() == 1 and bool((closed[0] as Dictionary)["ok"]), "ballot day automatically tallies open campaign")
	var tally: Dictionary = closed[0]
	_ok(String(tally["winner_id"]) == "slot_0",
		"slot 0 wins clean campaign (%s, votes=%s)" % [String(tally["winner_id"]), str(tally["votes"])])
	_ok(String(a["final_digest"]) == String(b["final_digest"]),
		"deterministic election & ballot digest across runs (%s)" % String(a["final_digest"]).substr(0, 16))

	# Save/load round-trip before ballot day -> identical ballot outcome!
	var sim_reload := ElectionCampaignSim.new(777)
	var imported := sim_reload.import_state_dict(JSON.parse_string(RealmRng.canonical_json(a["pre_save"])) as Dictionary)
	_ok(imported and sim_reload.state_digest() == String(a["pre_digest"]),
		"canonical JSON save/load preserves exact pre-ballot state digest")
	var reload_closed := sim_reload.advance_day(5)
	_ok(reload_closed.size() == 1 and String((reload_closed[0] as Dictionary)["winner_id"]) == String(tally["winner_id"])
		and sim_reload.state_digest() == String(a["final_digest"]),
		"reloaded campaign produces byte-identical ballot result and final digest")

	# Verify per-slot ledger isolation.
	var sim_a: ElectionCampaignSim = a["sim"]
	_ok(int((sim_a.slot_ledgers[0] as Dictionary)["elections_won"]) == 1
		and int((sim_a.slot_ledgers[1] as Dictionary)["elections_won"]) == 0
		and int((sim_a.slot_ledgers[0] as Dictionary)["smears_made"]) == 1
		and int((sim_a.slot_ledgers[1] as Dictionary)["smears_made"]) == 0,
		"per-slot campaign ledgers strictly isolated between slot 0 and slot 1")

	print("ELECTION CAMPAIGN SIM (G-45): %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
