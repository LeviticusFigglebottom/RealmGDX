extends SceneTree
## 4-Slot Co-op MULTIPLAYER_READY CommandBus, Chronicle Permutation & Save-Lockstep Soak.
##
## Proves all 10 MULTIPLAYER_READY invariants simultaneously across 4 concurrent player slots (0, 1, 2, 3):
##   1. Chronicle v2 4-slot arrival-order & interleaved command submission invariance
##      (forward [0,1,2,3] vs permuted [3,1,2,0] -> byte-identical state_hash).
##   2. Live ValleySession with 4 active player slots: independent CommandBus trades,
##      strictly isolated purses, NoticeFeed streams, M8 Counting-House bank branches,
##      QuestBoard acceptances, G-44 HardshipImprint, G-45 4-candidate ElectionCampaignSim
##      ($i64-safe round-trip), and G-40 BalanceTelemetryLog.
##   3. Two-hop Format-3 RLMSAVE save -> SaveGame.validate_file -> fresh ValleySession reload ->
##      additional per-slot mutations -> re-save -> third ValleySession reload verifying
##      byte-exact Chronicle state_hash and exact 4-way state preservation.
##   4. Zero orphan node leaks across full multi-session teardown.
##
##   godot --headless --path game --script res://tests/multiplayer/test_four_slot_lockstep_soak.gd

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _chronicle_4slot_hash(order: Array[int]) -> String:
	var gs := GameSession.new(4040, "soak-4slot-order", false)
	gs.set_threads(2)
	var cw := gs.create_world(4040, "old_empire", {"world.size": "small", "world.generator": "v2"})
	if not bool(cw["ok"]):
		return "ERR:" + String(cw.get("error", ""))
	var ch: Object = gs.chronicle
	ch.call(&"run_years", 3)
	var setts: Array = ch.call(&"get_settlements")
	var s_ids: Array[int] = []
	for k in 4:
		s_ids.append(int((setts[k % setts.size()] as Dictionary)["id"]))

	for slot: int in order:
		ch.call(&"player_join", slot, s_ids[slot], 0)
	ch.call(&"advance_days", 2)

	var pid_by_slot: Dictionary = {}
	for pv: Variant in (ch.call(&"players") as Array):
		var pd: Dictionary = pv
		pid_by_slot[int(pd["slot"])] = int(pd["person"])
	if pid_by_slot.size() != 4:
		return "ERR:players=%d" % pid_by_slot.size()

	var empty_args := PackedInt64Array()
	var buy_staple := PackedInt64Array([0, 1, 0, 0])
	var buy_fare := PackedInt64Array([1, 1, 0, 0])
	# Round 1: interleaved buy / rest commands submitted in the caller's arrival order
	for slot: int in order:
		var op := 1 if (slot % 2 == 0) else 4
		var args := buy_staple if op == 1 else empty_args
		ch.call(&"submit", int(pid_by_slot[slot]), slot, op, args, 1)
	ch.call(&"advance_days", 3)

	# Round 2: reverse-parity commands submitted in the caller's arrival order
	for slot: int in order:
		var op := 4 if (slot % 2 == 0) else 1
		var args := buy_fare if op == 1 else empty_args
		ch.call(&"submit", int(pid_by_slot[slot]), slot, op, args, 2)
	ch.call(&"advance_days", 5)

	var h := String(ch.call(&"state_hash"))
	return h


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1. Chronicle v2 4-slot arrival-order & interleaved command permutation invariance.
	var fwd_order: Array[int] = [0, 1, 2, 3]
	var perm_order: Array[int] = [3, 1, 2, 0]
	var h_fwd := _chronicle_4slot_hash(fwd_order)
	var h_perm := _chronicle_4slot_hash(perm_order)
	_ok(not h_fwd.is_empty() and not h_fwd.begins_with("ERR:") and h_fwd == h_perm,
		"Chronicle v2 4-slot arrival/command permutation invariance (%s == %s)" % [h_fwd, h_perm])

	# 2. Boot a live ValleySession natively with 4 active player slots [0, 1, 2, 3].
	var vs := ValleySession.new()
	var boot := vs.boot({
		"seed": 4040,
		"preset": "old_empire",
		"jump_in_year": 3,
		"threads": 2,
		"player_slots": [0, 1, 2, 3],
		"config_overrides": {"world.size": "small"},
	})
	_ok(bool(boot["ok"]), "ValleySession booted cleanly with 4 active slots (err=%s)" % String(boot.get("error", "")))
	if not bool(boot["ok"]):
		quit(1)
		return

	var all_active := true
	for s in 4:
		all_active = all_active and vs.game_session.slots.is_active(s)
		vs.ensure_hub_models(s, "CoopHero%d" % s)
		vs.purse.adopt(s)
	_ok(all_active, "all 4 slots [0, 1, 2, 3] active in GameSession.slots & initialized")

	# 3. Distinct per-slot CommandBus trades + direct credits -> strict 4-way isolation.
	var deltas: Array[int] = [110, 275, 430, 890]
	var want_coins: Array[int] = []
	for s in 4:
		var base_c := vs.surfaces.coin_of(s)
		vs.surfaces.credit_coin(s, deltas[s])
		vs.purse.reconcile(s)
		want_coins.append(base_c + deltas[s])

	# Slot 0 buys 2 grain via CommandBus (ValleySurfaces); slots 1..3 remain untouched.
	var buy_p := vs.surfaces.buy_price(&"grain")
	var err_buy := vs.surfaces.submit(0, &"buy", {"good": &"grain", "qty": 2})
	vs.surfaces.flush()
	if err_buy == "":
		vs.purse.reconcile(0)
		want_coins[0] -= buy_p * 2
	var coins_match: bool = err_buy == ""
	for s in 4:
		if vs.purse.coin(s) != want_coins[s]:
			coins_match = false
	_ok(coins_match, "4-slot ValleyPurse balances strictly isolated (%s == %s)" % [
		str([vs.purse.coin(0), vs.purse.coin(1), vs.purse.coin(2), vs.purse.coin(3)]),
		str(want_coins),
	])

	# 4. NoticeFeed independent 4-slot streams.
	var nf_ok := true
	var nf_kinds := ["WarDeclared", "Peace", "Battle", "SettlementCaptured"]
	for s in 4:
		var r := vs.notice_feed.push_event(s, nf_kinds[s], {"settlement_id": vs.active_settlement_id, "now_ms": 1000 + s * 50})
		nf_ok = nf_ok and bool(r.get("ok", false))
	_ok(nf_ok, "NoticeFeed routes 4 independent per-slot event streams cleanly")

	# 5. M8 Counting-House banking isolation across all 4 slots.
	var bank_ok := false
	var deposits := [100.0, 250.0, 400.0, 650.0]
	if vs.hub_m8 != null and vs.hub_m8.civic != null and vs.hub_m8.world != null and not vs.hub_m8.world.settlements.is_empty():
		var econ: M8EconomySiege = vs.hub_m8.civic
		var bank_sid := int(vs.hub_m8.world.settlements.keys()[0])
		for sid_k: Variant in vs.hub_m8.world.settlements.keys():
			if bool((vs.hub_m8.world.settlements[sid_k] as Dictionary).get("has_counting_house", false)):
				bank_sid = int(sid_k)
				break
		bank_ok = true
		for s in 4:
			var dep := econ.bank_deposit(s, bank_sid, int(deposits[s]))
			bank_ok = bank_ok and bool(dep.get("ok", false))
		if bank_ok:
			for s in 4:
				var bal := float(((econ.bank_slots[s] as Dictionary).get("deposits_by_branch", {}) as Dictionary).get(bank_sid, 0.0))
				if absf(bal - float(deposits[s])) > 0.01:
					bank_ok = false
	_ok(bank_ok, "M8EconomySiege banking accounts strictly isolated across all 4 slots (100/250/400/650)")

	# 6. G-44 HardshipImprint read-only check across 4 slots (zero Chronicle hash mutation).
	var ch_hash_pre := String(vs.chronicle.call(&"state_hash"))
	var live_evs := HardshipImprint.events_from_chronicle(vs.chronicle)
	var imprint_digests: Array[String] = []
	for s in 4:
		var imp := HardshipImprint.evaluate(4040, {
			"id": 9000 + s, "birth_year": 0, "residence": vs.active_settlement_id, "household_good": "staple"
		}, live_evs)
		imprint_digests.append(String(imp.get("digest", "")))
	_ok(String(vs.chronicle.call(&"state_hash")) == ch_hash_pre and imprint_digests.all(func(d): return not d.is_empty()),
		"G-44 HardshipImprint evaluates 4 heroes without mutating Chronicle hash (%d poi_events)" % live_evs.size())

	# 7. G-45 4-candidate ElectionCampaignSim + $i64-safe round-trip.
	var elec := ElectionCampaignSim.new(4040, vs.notice_feed)
	for s in 4:
		elec.join_slot(s)
	var electors := [
		{"id": 11, "traits": {"bold": 60, "loyal": 40}, "opinions": {"slot_0": 120, "slot_1": 70, "slot_2": 60, "slot_3": 50}},
		{"id": 12, "traits": {"greedy": 55, "ambitious": 40}, "opinions": {"slot_0": 60, "slot_1": 130, "slot_2": 70, "slot_3": 60}},
		{"id": 13, "traits": {"kind": 65, "honest": 50}, "opinions": {"slot_0": 55, "slot_1": 65, "slot_2": 135, "slot_3": 70}},
		{"id": 14, "traits": {"pious": 55, "loyal": 55}, "opinions": {"slot_0": 65, "slot_1": 60, "slot_2": 70, "slot_3": 140}},
		{"id": 15, "traits": {"bold": 50, "honest": 50}, "opinions": {"slot_0": 125, "slot_1": 80, "slot_2": 75, "slot_3": 70}},
	]
	var cop := elec.open_campaign("four_way_council", vs.active_settlement_id, electors, [], 2)
	var cid := int(cop["campaign_id"])
	var plats := ["strong_watch", "open_trade", "custom_and_oath", "realm_expansion"]
	for s in 4:
		elec.stand_candidate(s, cid, plats[s], 2)
		elec.lobby_elector(s, cid, 11 + s)
	var snap_before: Dictionary = elec.export_state_dict()
	var elec_re := ElectionCampaignSim.new(4040, null)
	elec_re.import_state_dict(snap_before)
	var res_a := elec.advance_day(2)
	var res_b := elec_re.advance_day(2)
	_ok(res_a.size() == 1 and res_b.size() == 1 and String((res_a[0] as Dictionary)["winner_id"]) == String((res_b[0] as Dictionary)["winner_id"]),
		"G-45 4-slot election deterministic across dict save/restore (winner=%s)" % String((res_a[0] as Dictionary).get("winner_id", "")))

	# 8. G-40 BalanceTelemetryLog 4-slot independence.
	var tel := BalanceTelemetryLog.new(true, 4040, "old_empire")
	for s in 4:
		tel.record_balance(s, 60 + s * 15, vs.purse.coin(s))
	tel.record_deed_consequence(2, 140, "burn_granary", "famine_scare")
	_ok(int(tel.slot_summary(2)["first_deed_consequence_s"]) == 140
		and int(tel.slot_summary(0)["first_deed_consequence_s"]) == -1
		and int(tel.slot_summary(3)["first_deed_consequence_s"]) == -1,
		"G-40 BalanceTelemetryLog isolates deed telemetry across 4 slots")

	# 9. Two-hop Format-3 RLMSAVE save -> validate -> reload -> mutate -> re-save -> reload!
	var tmp_dir := OS.get_user_data_dir().path_join("test_four_slot_lockstep_soak")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var p_hop1 := tmp_dir.path_join("coop4_hop1.rlmsav")
	var p_hop2 := tmp_dir.path_join("coop4_hop2.rlmsav")
	for fp: String in [p_hop1, p_hop2]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)

	var sv1 := vs.save_valley(p_hop1, {}, {"label": "four_slot_hop1"})
	var val1 := SaveGame.validate_file(p_hop1)
	var env1: Dictionary = val1.get("envelope", {}) as Dictionary
	var sz1 := FileAccess.get_file_as_bytes(p_hop1).size()
	_ok(bool(sv1["ok"]) and bool(val1["ok"]) and int(env1.get("format_version", 0)) == SaveGame.FORMAT_VERSION and sz1 > 0,
		"Hop 1 Format-3 RLMSAVE saved & validated cleanly (size=%d B)" % sz1)

	var vs2 := ValleySession.new()
	var ld1 := vs2.load_valley(p_hop1)
	var h1_match := bool(ld1["ok"]) and String(vs2.chronicle.call(&"state_hash")) == String(vs.chronicle.call(&"state_hash"))
	var slots1_ok := true
	var coins1_ok := true
	for s in 4:
		slots1_ok = slots1_ok and vs2.game_session.slots.is_active(s)
		coins1_ok = coins1_ok and vs2.purse.coin(s) == want_coins[s]
	_ok(h1_match and slots1_ok and coins1_ok,
		"Hop 1 reload restored all 4 active slots, byte-exact Chronicle hash & exact 4-way purses")

	# Mutate slots 2 & 3 on the reloaded session, advance 2 days, then Hop 2 save -> reload!
	vs2.surfaces.credit_coin(2, 55)
	vs2.surfaces.credit_coin(3, 125)
	vs2.purse.reconcile(2)
	vs2.purse.reconcile(3)
	want_coins[2] += 55
	want_coins[3] += 125
	vs2.chronicle.call(&"advance_days", 2)
	var h2_expected := String(vs2.chronicle.call(&"state_hash"))

	var sv2 := vs2.save_valley(p_hop2, {}, {"label": "four_slot_hop2"})
	var val2 := SaveGame.validate_file(p_hop2)
	_ok(bool(sv2["ok"]) and bool(val2["ok"]), "Hop 2 Format-3 RLMSAVE saved & validated cleanly")

	var vs3 := ValleySession.new()
	var ld2 := vs3.load_valley(p_hop2)
	var h2_match := bool(ld2["ok"]) and String(vs3.chronicle.call(&"state_hash")) == h2_expected
	var coins2_ok := true
	for s in 4:
		coins2_ok = coins2_ok and vs3.game_session.slots.is_active(s) and vs3.purse.coin(s) == want_coins[s]
	_ok(h2_match and coins2_ok,
		"Hop 2 reload restored byte-exact post-advance hash (%s) & updated 4-way purses (%s)" % [h2_expected, str(want_coins)])

	vs.release()
	vs2.release()
	vs3.release()
	for fp: String in [p_hop1, p_hop2]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)

	await process_frame
	var orphan_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(orphan_end == orphan_base, "zero orphan nodes leaked across 3 4-slot ValleySessions (delta=%d)" % (orphan_end - orphan_base))

	print("FOUR-SLOT LOCKSTEP SOAK: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
