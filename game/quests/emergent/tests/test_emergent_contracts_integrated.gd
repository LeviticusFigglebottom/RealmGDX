extends SceneTree
## Integrated Headless Gate Suite for Emergent Rumour Mill, Bounty Notice-Board &
## Dynamic Investigation Contracts (`game/quests/emergent/`).
##
## Gates:
##   E1: Live C++ Chronicle synthesis across all 6 contract archetypes anchored to real `$i64`
##       Chronicle settlement/faction/person/event IDs + NoticeFeed surfacing + 0 token leaks.
##   E2: Full Multi-Clue Investigation & Deduction Graph proof -> true conviction, crisis cleared,
##       escrow payout + full-evidence bonus, faction standing, and promoted `ItemLedger` reward.
##   E3: Negative Control 1 (premature/false accusation on red herring -> innocent harmed, scandal,
##       reputation loss, bounty denied) + Negative Control 2 (bribe cover-up -> hush money,
##       culprit left active -> recidivist re-strike & escalated follow-up contract).
##   E4: 2-Player (`slot 0` vs `slot 1`) contract race, private clue note isolation, CommandBus
##       slot routing & anti-double-claim guard (`already_resolved` & `already_claimed`).
##   E5: Lossless `$i64` Format-3 `.rlmsav` (`QDIR` + `LDGR`) round-trip & binary/SHA-256 tamper rejection.
##   E6: `NoticeBoardView` live `UiSkin` construction + static hygiene lint (0 raw keys,
##       0 player singletons, 0 raw RNG, 0 `var_to_bytes`, 0 `to_dict`/`from_dict`).
##
## Run TWICE and assert 100% bit-identical `DETERMINISTIC_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://quests/emergent/tests/test_emergent_contracts_integrated.gd

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/rng.gd")
const _SaveGame = preload("res://core/save_game.gd")
const _NoticeFeed = preload("res://core/notice_feed.gd")
const _PlayerSlots = preload("res://core/commands/player_slots.gd")
const _CommandBus = preload("res://core/commands/command_bus.gd")
const _CommandOps = preload("res://core/commands/command_ops.gd")
const _GameCommand = preload("res://core/commands/game_command.gd")
const _CraftingData = preload("res://crafting/crafting_data.gd")
const _ItemLedger = preload("res://crafting/item_ledger.gd")
const _Skin = preload("res://ui/ui_skin.gd")

const _Engine = preload("res://quests/emergent/rumour_contract_engine.gd")
const _View = preload("res://quests/emergent/notice_board_view.gd")

const RAW_KEY_PATTERNS := [
	[r'\bKEY_[A-Z0-9_]+\b', "raw KEY_* constant"], # lint-ignore
	[r'\bMOUSE_BUTTON_[A-Z0-9_]+\b', "raw MOUSE_BUTTON_* constant"], # lint-ignore
]

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "static player variable"], # lint-ignore
	[r'static var (local_)?(player|controller)s?\s*[:=]', "static player/controller store"], # lint-ignore
	[r'static var player_\w+', "static per-player store"], # lint-ignore
	[r'/root/(Player|player)\b', "fixed /root/Player path"], # lint-ignore
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "node path to Player"], # lint-ignore
	[r'get_first_node_in_group\(&?"player"\)', "player group lookup"], # lint-ignore
	[r'add_to_group\(&?"player"\)', "player group membership"], # lint-ignore
	[r'PlayerController\.(instance|current|singleton)', "controller singleton"], # lint-ignore
	[r'Engine\.(register|get)_singleton\(&?"Player', "engine player singleton"], # lint-ignore
	[r'\b(is_local_player|local_player)\b', "local-player singleton flag"], # lint-ignore
	[r'\b(global_player|the_player|current_player|active_player|PlayerSingleton|PLAYER_INSTANCE)\b', "player singleton symbol"], # lint-ignore
	[r'\bget_player\s*\(', "get_player()"], # lint-ignore
]

const RNG_PATTERNS := [
	[r'(?<!\.)\brandi\s*\(', "unseeded randi()"], # lint-ignore
	[r'(?<!\.)\brandf\s*\(', "unseeded randf()"], # lint-ignore
	[r'(?<!\.)\brandi_range\s*\(', "unseeded randi_range()"], # lint-ignore
	[r'(?<!\.)\brandf_range\s*\(', "unseeded randf_range()"], # lint-ignore
	[r'(?<!\.)\brandomize\s*\(', "unseeded randomize()"], # lint-ignore
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"], # lint-ignore
]

const SERIALIZATION_PATTERNS := [
	[r'\bvar_to_bytes\b', "var_to_bytes"], # lint-ignore
	[r'\bbytes_to_var\b', "bytes_to_var"], # lint-ignore
	[r'\bstore_var\s*\(', "store_var()"], # lint-ignore
	[r'\bget_var\s*\(', "get_var()"], # lint-ignore
	[r'^\s*(?:static\s+)?func\s+(to_dict|from_dict)\s*\(', "forbidden to_dict/from_dict"], # lint-ignore
]

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}
var _slot_seq := {0: 0, 1: 0}


func _initialize() -> void:
	_run.call_deferred()


func _check(gate: String, ok: bool, msg: String) -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])


func _next_seq(slot: int) -> int:
	var n := int(_slot_seq.get(slot, 0)) + 1
	_slot_seq[slot] = n
	return n


func _submit_and_flush(bus: _CommandBus, pslots: _PlayerSlots, slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var actor_id := pslots.person_of(slot)
	var cmd := _GameCommand.make(actor_id, op, args, slot, _next_seq(slot))
	var rej := bus.submit(cmd)
	if rej != "":
		return {"ok": false, "bus_error": rej}
	var n := bus.flush()
	return {"ok": n == 1, "flushed": n}


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=========================================================================")
	print("REALMGDX — EMERGENT RUMOUR MILL & INVESTIGATION CONTRACTS INTEGRATED SUITE")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	_check("BOOT", miss == "", "DataRoot locates repo data cleanly (%s)" % _DataRoot.dir())
	if miss != "":
		quit(1)
		return

	var has_ch := ClassDB.class_exists("Chronicle") and ClassDB.class_exists("ChronicleView")
	_check("BOOT", has_ch, "Live C++ Chronicle + ChronicleView GDExtension registered")
	if not has_ch:
		quit(1)
		return

	# Boot real C++ Chronicle world (`old_empire`, seed 1, year 8)
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var created: bool = bool(ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path()))
	var h0 := String(ch.state_hash())
	ch.run_years(8)
	var h8 := String(ch.state_hash())
	# The year-0 golden of chronicle/tests/goldens/old_empire.golden. It moved from 0x5b9e0046949f886f on 2026-12-21, by two
	# blessed commits (61344e4ce politics.model, 64f531cf1 economy.model): a new knob is part of the hashed KNOB chunk. The
	# history did not move: event logs of every preset byte-identical before each bless (goldens/CHANGELOG.md).
	_check("BOOT", created and h0 == "0x70b775e428ccd866",
		"Live Chronicle old_empire seed 1 booted cleanly (y0=%s, y8=%s, events=%d)" % [h0, h8, int(ch.event_count())])

	# Set up NoticeFeed, ItemLedger, PlayerSlots, CommandBus & RumourContractEngine
	var nf := _NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)

	var cdata := _CraftingData.new()
	var ledger := _ItemLedger.new(cdata, 1, 8, int(ch.get_tick()))
	var p0_id: int = (1 << 56) | 90101
	var p1_id: int = (1 << 56) | 90102
	ledger.join_player(0, p0_id, "Alden Vance", "Belorgard", "hearthfolk", 250)
	ledger.join_player(1, p1_id, "Maren Thorne", "Draidor", "hearthfolk", 250)

	var pslots := _PlayerSlots.new()
	pslots.join(p0_id, int(ch.get_tick()), 0)
	pslots.join(p1_id, int(ch.get_tick()), 1)

	var bus := _CommandBus.new(pslots)
	var eng := _Engine.new(1, int(ch.get_tick()))
	eng.attach_notice_feed(nf)
	eng.join_slot(0, p0_id, "Alden Vance", 250)
	eng.join_slot(1, p1_id, "Maren Thorne", 250)
	eng.bind_command_bus(bus, ledger, ch)

	# Run all 6 verification gates
	var synth := _gate_e1_chronicle_synthesis(eng, ch, nf)
	var contract_ids: Array[int] = synth.get("contract_ids", [])
	_gate_e2_full_investigation_and_conviction(eng, bus, pslots, ledger, nf, contract_ids)
	_gate_e3_negative_controls(eng, bus, pslots, ledger, nf, contract_ids)
	_gate_e4_two_player_race_and_isolation(eng, bus, pslots, ledger, contract_ids)
	_gate_e5_format3_save_roundtrip_and_tamper(eng, ledger, cdata)
	_gate_e6_ui_view_and_static_lint(eng, ledger, nf)

	var digest := _Rng.hash_variant(_digest_payload)
	var elapsed := Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("EMERGENT CONTRACTS SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL",
		_passed,
		_passed + _failed,
		_failed,
		elapsed,
	])
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# GATE E1 — LIVE C++ CHRONICLE SYNTHESIS (ALL 6 ARCHETYPES + $i64 + NOTICEFEED)
# ==============================================================================

func _gate_e1_chronicle_synthesis(eng: _Engine, ch: Object, nf: _NoticeFeed) -> Dictionary:
	print("-- Gate E1: Live C++ Chronicle Synthesis (6 Archetypes, $i64 Anchors, NoticeFeed) --")
	var res := eng.synthesize_from_chronicle(ch, {"ensure_all_archetypes": true})
	var archs := eng.list_archetypes_present()
	var all_six := archs.size() == 6
	for expected: String in _Engine.ARCHETYPE_ORDER:
		if not (expected in archs):
			all_six = false
	_check("E1", bool(res["ok"]) and all_six and int(res["contracts_generated"]) == 6,
		"Synthesized all 6/6 emergent archetypes from live Chronicle (%s; settlements=%d, notables=%d, events=%d)" % [
			", ".join(archs), int(res["settlement_count"]), int(res["notable_count"]), int(res["events_scanned"])
		])

	var all_i64_real := true
	var all_cases_valid := true
	var zero_leaks := true
	var clue_kinds_seen := {}
	var contract_ids: Array[int] = []
	var anchor_summary: Array[Dictionary] = []

	for c: Dictionary in eng.list_contracts():
		var cid := int(c["contract_id"])
		contract_ids.append(cid)
		var sid := int(c["settlement_id"])
		var fid := int(c["faction_id"])
		var iid := int(c["issuer_id"])
		var src_ev := int(c["source_event_id"])
		# Verify real 64-bit Chronicle IDs (> 2^53) AND valid membership in Chronicle tables!
		if cid <= _Rng.MAX_JSON_SAFE_INT or sid <= _Rng.MAX_JSON_SAFE_INT or fid <= _Rng.MAX_JSON_SAFE_INT or iid <= _Rng.MAX_JSON_SAFE_INT or src_ev <= _Rng.MAX_JSON_SAFE_INT:
			all_i64_real = false
		if not eng.settlements.has(sid) or not eng.factions.has(fid) or not eng.notables.has(iid):
			all_i64_real = false

		var ic := eng.get_case(cid)
		if ic == null or ic.suspects.size() < 3 or ic.suspects.size() > 4 or ic.clues.size() < 3 or ic.clues.size() > 5:
			all_cases_valid = false
		else:
			if not ic.has_red_herring():
				all_cases_valid = false
			if ic.true_culprit_id <= _Rng.MAX_JSON_SAFE_INT or not eng.notables.has(ic.true_culprit_id):
				all_i64_real = false
			for s: Dictionary in ic.suspects:
				var spid := int(s["suspect_id"])
				if spid <= _Rng.MAX_JSON_SAFE_INT or not eng.notables.has(spid):
					all_i64_real = false
				if _has_token_leak(String(s["motive"])) or _has_token_leak(String(s["alibi_claim"])):
					zero_leaks = false
			for cl: Dictionary in ic.clues:
				clue_kinds_seen[String(cl["kind"])] = true
				if _has_token_leak(String(cl["title"])) or _has_token_leak(String(cl["summary"])):
					zero_leaks = false
			# Verify mathematically that gathering ALL clues uniquely solves EVERY generated case!
			var full_solve := ic.solve_for_clues(ic.all_clue_ids())
			if not bool(full_solve["is_unique_solution"]) or int(full_solve["deduced_culprit_id"]) != ic.true_culprit_id:
				all_cases_valid = false
		if _has_token_leak(String(c["title"])) or _has_token_leak(String(c["brief"])) or _has_token_leak(String(c["rumour_line"])):
			zero_leaks = false
		anchor_summary.append({
			"cid": cid, "arch": String(c["archetype"]), "sid": sid, "fid": fid,
			"culprit": ic.true_culprit_id if ic != null else 0, "clues": ic.clues.size() if ic != null else 0,
		})

	_check("E1", all_i64_real,
		"Every contract, settlement, faction, issuer, suspect & source event anchored to real `$i64` (>2^53) Chronicle IDs")
	_check("E1", all_cases_valid and clue_kinds_seen.size() == 4 and zero_leaks,
		"All 6 InvestigationCases valid (3..4 suspects, 3..5 clues, all 4 clue kinds, red herring present, unique full-clue solution, 0 token leaks)")

	# Verify NoticeFeed surfaced notices for both Slot 0 & Slot 1
	var nb0_total := 0
	var nb1_total := 0
	for sid: int in eng.settlements.keys():
		nb0_total += nf.get_notice_board(0, sid).size()
		nb1_total += nf.get_notice_board(1, sid).size()
	_check("E1", nb0_total >= 6 and nb1_total >= 6,
		"NoticeFeed surfaced emergent contracts onto settlement notice boards (slot0=%d, slot1=%d)" % [nb0_total, nb1_total])

	_digest_payload["e1"] = {"anchors": anchor_summary, "nb0": nb0_total, "nb1": nb1_total}
	return {"contract_ids": contract_ids}


# ==============================================================================
# GATE E2 — FULL INVESTIGATION PROOF -> TRUE CONVICTION + ITEMLEDGER PROVENANCE
# ==============================================================================

func _gate_e2_full_investigation_and_conviction(
	eng: _Engine,
	bus: _CommandBus,
	pslots: _PlayerSlots,
	ledger: _ItemLedger,
	nf: _NoticeFeed,
	contract_ids: Array[int]
) -> void:
	print("-- Gate E2: Full Investigation Deduction -> True Conviction, Escrow & ItemLedger Reward --")
	var cid := contract_ids[0]
	var c0 := eng.get_contract(cid)
	var ic := eng.get_case(cid)
	var sid := int(c0["settlement_id"])
	var fid := int(c0["faction_id"])

	var ops_ok := true
	for row: Array in _Engine.EMERGENT_COMMANDS:
		if not _CommandOps.has(row[0] as StringName):
			ops_ok = false
	_check("E2", ops_ok, "All 5 emergent CommandOps registered on CommandOps (Route.SIM)")

	var coin_before := int(eng.get_slot_state(0)["coin_cp"])
	var standing_before := eng.get_slot_standing(0, fid)
	var rep_before := int(eng.get_slot_state(0)["reputation"])
	var order_before := int(eng.get_settlement_pressure(sid)["order_bps"])
	var s1_ledger_before := ledger.slot_hash(1)

	# 1. Accept via CommandBus
	var acc_f := _submit_and_flush(bus, pslots, 0, &"emergent_accept_contract", {"contract_id": cid})
	var acc_r := eng.get_last_command_result(0)
	_check("E2", bool(acc_f["ok"]) and bool(acc_r.get("ok", false)),
		"Slot 0 accepted contract 0x%s via CommandBus" % _Rng.to_hex64(cid).substr(0, 10))

	# 2. Gather ONLY Clue 1 (red herring) -> verify red herring misdirects before alibi is verified!
	var rh_clue_id := String(ic.clues[0]["clue_id"])
	_submit_and_flush(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": cid, "clue_id": rh_clue_id})
	var partial_ded := eng.evaluate_deduction_for_slot(0, cid)
	var rh_misdirects := (not bool(partial_ded["is_unique_solution"])) \
		and int(partial_ded["deduced_culprit_id"]) == ic.red_herring_suspect_id \
		and (rh_clue_id in (partial_ded["active_red_herrings"] as Array))
	_check("E2", rh_misdirects,
		"Red herring clue alone points to innocent decoy (0x%s) and does NOT produce unique solution" % _Rng.to_hex64(ic.red_herring_suspect_id).substr(0, 10))

	# 3. Gather all remaining clues -> verify red herring refuted & unique culprit identified!
	for i in range(1, ic.clues.size()):
		var clid := String(ic.clues[i]["clue_id"])
		_submit_and_flush(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": cid, "clue_id": clid})
	var full_ded := eng.evaluate_deduction_for_slot(0, cid)
	var unique_ok := bool(full_ded["is_unique_solution"]) \
		and int(full_ded["deduced_culprit_id"]) == ic.true_culprit_id \
		and int(full_ded["confidence_bps"]) == 10000 \
		and (rh_clue_id in (full_ded["refuted_red_herrings"] as Array)) \
		and (full_ded["eliminated_suspect_ids"] as Array).size() == (ic.suspects.size() - 1)
	_check("E2", unique_ok,
		"Gathering all %d clues refutes red herring, clears %d innocent alibis & uniquely identifies culprit 0x%s (100%%)" % [
			ic.clues.size(), ic.suspects.size() - 1, _Rng.to_hex64(ic.true_culprit_id).substr(0, 10)
		])

	# 4. Run deduction accusation (`emergent_deduce_culprit`)
	_submit_and_flush(bus, pslots, 0, &"emergent_deduce_culprit", {
		"contract_id": cid,
		"accused_suspect_id": int(full_ded["deduced_culprit_id"]),
	})
	var ded_res := eng.get_last_command_result(0)
	var order_after := int(eng.get_settlement_pressure(sid)["order_bps"])
	var standing_after := eng.get_slot_standing(0, fid)
	var rep_after := int(eng.get_slot_state(0)["reputation"])
	var conv_ok := bool(ded_res.get("ok", false)) \
		and String(ded_res.get("outcome", "")) == "true_conviction" \
		and bool(ded_res.get("crisis_cleared", false)) \
		and (not eng.active_threats.has(cid)) \
		and order_after > order_before \
		and standing_after > standing_before \
		and rep_after > rep_before \
		and String((eng.notable_reputations[ic.true_culprit_id] as Dictionary)["status"]) == "convicted"
	_check("E2", conv_ok,
		"True conviction cleared crisis (order %d->%d, standing %d->%d, rep %d->%d)" % [
			order_before, order_after, standing_before, standing_after, rep_before, rep_after
		])

	# 5. Claim Bounty (`emergent_claim_bounty`) -> pays escrow + bonus + mints promoted ItemLedger relic!
	_submit_and_flush(bus, pslots, 0, &"emergent_claim_bounty", {"contract_id": cid})
	var claim_res := eng.get_last_command_result(0)
	var minted_id := int(claim_res.get("provenance_item_id", 0))
	var minted_it := ledger.get_item(0, minted_id)
	var coin_after := int(eng.get_slot_state(0)["coin_cp"])
	var expected_payout := int(c0["escrow_coin_cp"]) + int(c0["full_evidence_bonus_cp"])
	var claim_ok := bool(claim_res.get("ok", false)) \
		and int(claim_res.get("payout_cp", 0)) == expected_payout \
		and coin_after == coin_before + expected_payout \
		and minted_id > _Rng.MAX_JSON_SAFE_INT \
		and minted_it != null and minted_it.promoted and minted_it.history.size() >= 2 \
		and ledger.slot_hash(1) == s1_ledger_before
	_check("E2", claim_ok,
		"Bounty claimed (+%dcp escrow+proof bonus) & promoted provenance relic minted in ItemLedger ('%s', 0x%s); Slot 1 ledger untouched" % [
			expected_payout, minted_it.display_name if minted_it != null else "", _Rng.to_hex64(minted_id).substr(0, 10)
		])

	# 6. Anti-double-claim by same slot
	_submit_and_flush(bus, pslots, 0, &"emergent_claim_bounty", {"contract_id": cid})
	var dbl_res := eng.get_last_command_result(0)
	_check("E2", (not bool(dbl_res.get("ok", true))) and String(dbl_res.get("error", "")) == "already_claimed",
		"Same-slot double-claim blocked cleanly (error=%s)" % String(dbl_res.get("error", "")))

	# Verify NoticeFeed recorded conviction verdict
	var j0 := nf.get_journal(0)
	var has_verdict_toast := false
	for rec: Dictionary in j0:
		if String(rec.get("entry_key", "")) == "deed.Accuse":
			has_verdict_toast = true
			break
	_check("E2", has_verdict_toast, "NoticeFeed journal logged conviction deed.Accuse for Slot 0")

	_digest_payload["e2"] = {
		"cid": cid, "payout": expected_payout, "minted_id": minted_id,
		"standing_after": standing_after, "order_after": order_after,
	}


# ==============================================================================
# GATE E3 — NEGATIVE CONTROL 1 (FALSE ACCUSATION) & NEGATIVE CONTROL 2 (COVER-UP)
# ==============================================================================

func _gate_e3_negative_controls(
	eng: _Engine,
	bus: _CommandBus,
	pslots: _PlayerSlots,
	ledger: _ItemLedger,
	nf: _NoticeFeed,
	contract_ids: Array[int]
) -> void:
	print("-- Gate E3: Negative Control 1 (False Accusation) & Negative Control 2 (Bribe Cover-Up + Re-Strike) --")

	# --- NEGATIVE CONTROL 1: Premature False Accusation against innocent notable ---
	var cid_false := contract_ids[1]
	var c_false := eng.get_contract(cid_false)
	var ic_false := eng.get_case(cid_false)
	var sid_f := int(c_false["settlement_id"])
	var fid_f := int(c_false["faction_id"])
	var innocent_id := ic_false.red_herring_suspect_id

	var rep_f0 := int(eng.get_slot_state(0)["reputation"])
	var inf_f0 := int(eng.get_slot_state(0)["infamy"])
	var stand_f0 := eng.get_slot_standing(0, fid_f)
	var unrest_f0 := int(eng.get_settlement_pressure(sid_f)["unrest_bps"])
	var nb_f0 := nf.get_notice_board(0, sid_f).size()
	var items_f0 := ledger.list_items(0).size()

	_submit_and_flush(bus, pslots, 0, &"emergent_accept_contract", {"contract_id": cid_false})
	# Gather ONLY red herring clue and rashly accuse the innocent notable!
	_submit_and_flush(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": cid_false, "clue_id": String(ic_false.clues[0]["clue_id"])})
	_submit_and_flush(bus, pslots, 0, &"emergent_deduce_culprit", {
		"contract_id": cid_false,
		"accused_suspect_id": innocent_id,
	})
	var f_res := eng.get_last_command_result(0)

	# Verify claiming bounty after false accusation is rejected
	_submit_and_flush(bus, pslots, 0, &"emergent_claim_bounty", {"contract_id": cid_false})
	var f_claim := eng.get_last_command_result(0)

	var nb_f1 := nf.get_notice_board(0, sid_f).size()
	var false_ok := bool(f_res.get("ok", false)) \
		and String(f_res.get("outcome", "")) == "false_accusation" \
		and bool(f_res.get("innocent_harmed", false)) \
		and (not bool(f_res.get("crisis_cleared", true))) \
		and bool(f_res.get("culprit_still_active", false)) \
		and eng.active_threats.has(cid_false) \
		and eng.innocent_harm_log.size() >= 1 \
		and String((eng.notable_reputations[innocent_id] as Dictionary)["status"]) == "wrongfully_accused" \
		and int(eng.get_slot_state(0)["reputation"]) < rep_f0 \
		and int(eng.get_slot_state(0)["infamy"]) > inf_f0 \
		and eng.get_slot_standing(0, fid_f) < stand_f0 \
		and int(eng.get_settlement_pressure(sid_f)["unrest_bps"]) > unrest_f0 \
		and nb_f1 > nb_f0 \
		and ledger.list_items(0).size() == items_f0 \
		and (not bool(f_claim.get("ok", true))) and String(f_claim.get("error", "")) == "not_eligible_for_bounty"

	_check("E3-NC1", false_ok,
		"Negative Control 1: False accusation harmed innocent 0x%s, dropped rep %d->%d & standing %d->%d, broadcast NoticeFeed scandal (%d->%d), denied bounty & left culprit active" % [
			_Rng.to_hex64(innocent_id).substr(0, 10), rep_f0, int(eng.get_slot_state(0)["reputation"]),
			stand_f0, eng.get_slot_standing(0, fid_f), nb_f0, nb_f1
		])

	# --- NEGATIVE CONTROL 2: Bribe Cover-Up -> hush money + culprit strikes again! ---
	var cid_cov := contract_ids[2]
	var c_cov := eng.get_contract(cid_cov)
	var ic_cov := eng.get_case(cid_cov)
	var sid_c := int(c_cov["settlement_id"])
	var coin_s1_before := int(eng.get_slot_state(1)["coin_cp"])
	var inf_s1_before := int(eng.get_slot_state(1)["infamy"])
	var count_before_restrike := eng.list_contracts().size()

	_submit_and_flush(bus, pslots, 1, &"emergent_accept_contract", {"contract_id": cid_cov})
	_submit_and_flush(bus, pslots, 1, &"emergent_cover_up", {"contract_id": cid_cov})
	var cov_res := eng.get_last_command_result(1)

	# Verify claiming bounty after cover-up is rejected
	_submit_and_flush(bus, pslots, 1, &"emergent_claim_bounty", {"contract_id": cid_cov})
	var cov_claim := eng.get_last_command_result(1)

	var hush_cp := int(cov_res.get("hush_money_cp", 0))
	var cover_ok := bool(cov_res.get("ok", false)) \
		and String(cov_res.get("outcome", "")) == "bribe_cover_up" \
		and hush_cp > int(c_cov["escrow_coin_cp"]) \
		and int(eng.get_slot_state(1)["coin_cp"]) == coin_s1_before + hush_cp \
		and int(eng.get_slot_state(1)["infamy"]) > inf_s1_before \
		and bool(cov_res.get("culprit_still_active", false)) \
		and eng.active_threats.has(cid_cov) \
		and String((eng.active_threats[cid_cov] as Dictionary)["state"]) == "shielded_active" \
		and (not bool(cov_claim.get("ok", true))) and String(cov_claim.get("error", "")) == "not_eligible_for_bounty"
	_check("E3-NC2", cover_ok,
		"Negative Control 2: Bribe cover-up paid +%dcp hush money (>%dcp escrow), added infamy, denied bounty & left culprit 0x%s active" % [
			hush_cp, int(c_cov["escrow_coin_cp"]), _Rng.to_hex64(ic_cov.true_culprit_id).substr(0, 10)
		])

	# Advance world 3 days -> shielded culprit MUST strike again and spawn escalated contract!
	var adv := eng.advance_world_days(3)
	var restrike_found := false
	var esc_cid := 0
	for rs: Dictionary in adv.get("restrikes", []):
		if int(rs.get("prior_contract_id", 0)) == cid_cov and int(rs.get("culprit_id", 0)) == ic_cov.true_culprit_id:
			restrike_found = true
	for new_id_v in adv.get("escalated_contract_ids", []):
		var nc := eng.get_contract(int(new_id_v))
		if int(nc.get("prior_contract_id", 0)) == cid_cov and bool(nc.get("escalated", false)) and int(nc["escrow_coin_cp"]) > int(c_cov["escrow_coin_cp"]):
			esc_cid = int(new_id_v)
	var restrike_ok := bool(adv["ok"]) and restrike_found and esc_cid != 0 \
		and eng.list_contracts().size() > count_before_restrike \
		and int(eng.get_settlement_pressure(sid_c)["restrike_count"]) >= 1
	_check("E3-NC2", restrike_ok,
		"Shielded culprit struck again after cover-up -> spawned escalated follow-up contract 0x%s (escrow %dcp > %dcp)" % [
			_Rng.to_hex64(esc_cid).substr(0, 10),
			int(eng.get_contract(esc_cid).get("escrow_coin_cp", 0)),
			int(c_cov["escrow_coin_cp"]),
		])

	_digest_payload["e3"] = {
		"cid_false": cid_false, "innocent_id": innocent_id,
		"cid_cov": cid_cov, "hush_cp": hush_cp, "esc_cid": esc_cid,
	}


# ==============================================================================
# GATE E4 — 2-PLAYER (SLOT 0 VS SLOT 1) CONTRACT RACE & CLAIM ISOLATION
# ==============================================================================

func _gate_e4_two_player_race_and_isolation(
	eng: _Engine,
	bus: _CommandBus,
	pslots: _PlayerSlots,
	ledger: _ItemLedger,
	contract_ids: Array[int]
) -> void:
	print("-- Gate E4: 2-Player (Slot 0 vs Slot 1) Contract Race, Clue Isolation & Anti-Double-Claim --")
	var cid := contract_ids[3]
	var ic := eng.get_case(cid)

	# Both Slot 0 and Slot 1 accept the same exclusive open bounty
	_submit_and_flush(bus, pslots, 0, &"emergent_accept_contract", {"contract_id": cid})
	_submit_and_flush(bus, pslots, 1, &"emergent_accept_contract", {"contract_id": cid})
	var s1_hash_after_accept := eng.slot_hash(1)

	# Slot 0 gathers ALL clues privately -> Slot 1 hash & notes must stay 100% unchanged!
	for cl: Dictionary in ic.clues:
		_submit_and_flush(bus, pslots, 0, &"emergent_investigate_clue", {"contract_id": cid, "clue_id": String(cl["clue_id"])})
	var s1_notes_while_s0_investigated := eng.get_slot_notes(1, cid)
	var iso_clues_ok := (eng.slot_hash(1) == s1_hash_after_accept) \
		and (s1_notes_while_s0_investigated["gathered_clue_ids"] as Array).is_empty() \
		and (eng.get_slot_notes(0, cid)["gathered_clue_ids"] as Array).size() == ic.clues.size()
	_check("E4", iso_clues_ok,
		"Private investigation notes isolated: Slot 0 gathered %d clues while Slot 1 remained at 0 (slot1_hash unchanged)" % ic.clues.size())

	# Slot 1 gathers only Clue 1 -> Slot 0's notes stay untouched
	var s0_hash_before_s1 := eng.slot_hash(0)
	_submit_and_flush(bus, pslots, 1, &"emergent_investigate_clue", {"contract_id": cid, "clue_id": String(ic.clues[0]["clue_id"])})
	var bi_iso_ok := (eng.slot_hash(0) == s0_hash_before_s1) \
		and (eng.get_slot_notes(1, cid)["gathered_clue_ids"] as Array).size() == 1
	_check("E4", bi_iso_ok, "Bidirectional isolation: Slot 1 clue gathering leaves Slot 0 state bit-identical")

	# Slot 0 wins the race: convicts true culprit & claims bounty!
	var s1_coin_before := int(eng.get_slot_state(1)["coin_cp"])
	var s1_ledger_before := ledger.slot_hash(1)
	_submit_and_flush(bus, pslots, 0, &"emergent_deduce_culprit", {
		"contract_id": cid,
		"accused_suspect_id": ic.true_culprit_id,
	})
	var s0_ded := eng.get_last_command_result(0)
	_submit_and_flush(bus, pslots, 0, &"emergent_claim_bounty", {"contract_id": cid})
	var s0_claim := eng.get_last_command_result(0)

	# Slot 1 tries to investigate, deduce, cover up, and double-claim the resolved exclusive bounty -> ALL rejected with `already_resolved`!
	_submit_and_flush(bus, pslots, 1, &"emergent_investigate_clue", {"contract_id": cid, "clue_id": String(ic.clues[1]["clue_id"])})
	var s1_inv := eng.get_last_command_result(1)
	_submit_and_flush(bus, pslots, 1, &"emergent_deduce_culprit", {"contract_id": cid, "accused_suspect_id": ic.true_culprit_id})
	var s1_ded := eng.get_last_command_result(1)
	_submit_and_flush(bus, pslots, 1, &"emergent_cover_up", {"contract_id": cid})
	var s1_cov := eng.get_last_command_result(1)
	_submit_and_flush(bus, pslots, 1, &"emergent_claim_bounty", {"contract_id": cid})
	var s1_claim := eng.get_last_command_result(1)

	var race_ok := bool(s0_ded.get("ok", false)) and bool(s0_claim.get("ok", false)) \
		and (not bool(s1_inv.get("ok", true))) and String(s1_inv.get("error", "")) == "already_resolved" \
		and (not bool(s1_ded.get("ok", true))) and String(s1_ded.get("error", "")) == "already_resolved" \
		and (not bool(s1_cov.get("ok", true))) and String(s1_cov.get("error", "")) == "already_resolved" \
		and (not bool(s1_claim.get("ok", true))) and String(s1_claim.get("error", "")) == "already_resolved" \
		and int(eng.get_slot_state(1)["coin_cp"]) == s1_coin_before \
		and ledger.slot_hash(1) == s1_ledger_before
	_check("E4", race_ok,
		"Anti-double-claim race guard: once Slot 0 resolved exclusive bounty 0x%s, ALL Slot 1 actions & claim rejected (`already_resolved`)" % _Rng.to_hex64(cid).substr(0, 10))

	_digest_payload["e4"] = {
		"cid": cid, "s0_hash": eng.slot_hash(0), "s1_hash": eng.slot_hash(1),
		"s1_claim_err": String(s1_claim.get("error", "")),
	}


# ==============================================================================
# GATE E5 — FORMAT-3 .RLMSAV LOSSLESS $i64 ROUND-TRIP & TAMPER REJECTION
# ==============================================================================

func _gate_e5_format3_save_roundtrip_and_tamper(eng: _Engine, ledger: _ItemLedger, cdata: _CraftingData) -> void:
	print("-- Gate E5: SaveGame Format-3 .rlmsav Lossless $i64 Round-Trip & Tamper Rejection --")
	var orig_hash := eng.state_hash()
	var orig_ledger_hash := ledger.state_hash()
	var packed := eng.pack_format3_envelope([0, 1], ledger)
	var bytes: PackedByteArray = packed.get("bytes", PackedByteArray())
	var magic_ok := bool(packed.get("ok", false)) and bytes.size() > 64 and bytes.slice(0, 8) == _SaveGame.MAGIC
	_check("E5", magic_ok,
		"Packed canonical SaveGame Format-3 .rlmsav envelope (RLMSAVE\\0, %d bytes, QDIR + LDGR + END_)" % bytes.size())

	var restored_ledger := _ItemLedger.new(cdata, 1, 8, ledger.current_tick)
	var unpacked := _Engine.unpack_format3_envelope(bytes, restored_ledger)
	var restored: _Engine = unpacked.get("engine", null)

	var i64_exact := restored != null \
		and restored.state_hash() == orig_hash \
		and bool(unpacked.get("ledger_restored", false)) \
		and restored_ledger.state_hash() == orig_ledger_hash \
		and restored_ledger.slot_hash(0) == ledger.slot_hash(0) \
		and restored_ledger.slot_hash(1) == ledger.slot_hash(1) \
		and restored.contracts.size() == eng.contracts.size()
	if restored != null:
		for cid: int in eng.contracts.keys():
			if not restored.contracts.has(cid):
				i64_exact = false
				break
			var oc: Dictionary = eng.contracts[cid]
			var rc: Dictionary = restored.contracts[cid]
			if int(oc["settlement_id"]) != int(rc["settlement_id"]) \
				or int(oc["faction_id"]) != int(rc["faction_id"]) \
				or int(oc["source_event_id"]) != int(rc["source_event_id"]) \
				or int(oc["provenance_item_id"]) != int(rc["provenance_item_id"]):
				i64_exact = false
				break
	_check("E5", i64_exact,
		"Format-3 .rlmsav lossless $i64 round-trip 100%% bit-identical (state_hash=%s, ledger_hash=0x%s)" % [
			orig_hash.substr(0, 16), _Rng.to_hex64(orig_ledger_hash)
		])

	# Tamper rejection 1: flip a byte in the .rlmsav binary envelope -> CRC-32 must reject!
	var bad_bytes := bytes.duplicate()
	var flip_idx := bad_bytes.size() / 2
	bad_bytes[flip_idx] = bad_bytes[flip_idx] ^ 0x5A
	var bad_bin := _Engine.unpack_format3_envelope(bad_bytes)

	# Tamper rejection 2: mutate coin in exported JSON state dict -> SHA-256 checksum must reject atomically!
	var tampered_dict := eng.export_state_dict(true)
	((tampered_dict["slots"] as Dictionary)["0"] as Dictionary)["coin_cp"] = 999999
	var probe := _Engine.new(99, 100)
	var before_probe_hash := probe.state_hash()
	var bad_imp := probe.import_state_dict(tampered_dict, true)
	var tamper_ok := (not bool(bad_bin.get("ok", true))) \
		and (not bool(bad_imp.get("ok", true))) \
		and String(bad_imp.get("error", "")) == "checksum_mismatch" \
		and probe.state_hash() == before_probe_hash
	_check("E5", tamper_ok,
		"Tamper rejection: corrupted .rlmsav CRC rejected (%s) & tampered state SHA-256 rejected atomically (%s)" % [
			String(bad_bin.get("code", "")), String(bad_imp.get("error", ""))
		])

	_digest_payload["e5"] = {
		"state_hash": orig_hash, "ledger_hash": orig_ledger_hash, "envelope_bytes": bytes.size(),
	}


# ==============================================================================
# GATE E6 — NOTICEBOARDVIEW UISKIN CONSTRUCTION & STATIC HYGIENE LINT
# ==============================================================================

func _gate_e6_ui_view_and_static_lint(eng: _Engine, ledger: _ItemLedger, nf: _NoticeFeed) -> void:
	print("-- Gate E6: NoticeBoardView UiSkin Verification & Static Hygiene Lint --")
	var v := _View.new()
	v.bind_engine(eng, 0, "hearthfolk", ledger, nf, 900)
	var th := _Skin.build_theme("hearthfolk", 0.90, 900)
	var skin_ok := String(th.get_meta("source", "")) == "data_json" \
		and bool(th.get_meta("upright_text", false)) \
		and float(th.get_meta("body_contrast", 0.0)) >= _Skin.MIN_WCAG_BODY_CONTRAST \
		and v.selected_contract_id != 0
	v.free()
	_check("E6", skin_ok,
		"NoticeBoardView instantiated cleanly with live Hearthfolk UiSkin (upright_text=true, contrast=%.2f:1)" % float(th.get_meta("body_contrast", 0.0)))

	# Static hygiene scan over all non-test scripts in res://quests/emergent
	var files := _collect_gd_files("res://quests/emergent")
	var hits: Array[String] = []
	var all_patterns: Array = []
	all_patterns.append_array(RAW_KEY_PATTERNS)
	all_patterns.append_array(SINGLETON_PATTERNS)
	all_patterns.append_array(RNG_PATTERNS)
	all_patterns.append_array(SERIALIZATION_PATTERNS)

	var compiled: Array = []
	for p: Array in all_patterns:
		var rx := RegEx.new()
		rx.compile(String(p[0]))
		compiled.append([rx, String(p[1])])

	for fpath: String in files:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var stripped := ln.strip_edges()
			if stripped.begins_with("#") or stripped.is_empty():
				continue
			for rp: Array in compiled:
				if (rp[0] as RegEx).search(ln):
					hits.append("%s:%d [%s] %s" % [fpath, li + 1, String(rp[1]), stripped])

	_check("E6", files.size() >= 2 and hits.is_empty(),
		"Static hygiene lint across %d non-test emergent script(s): 0 raw keys, 0 player singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict (hits=%d)" % [ # lint-ignore
			files.size(), hits.size()
		])
	for h: String in hits:
		print("    LINT HIT: ", h)

	_digest_payload["e6"] = {"files_checked": files.size(), "lint_hits": hits.size()}


static func _has_token_leak(s: String) -> bool:
	if s.find("{") != -1 or s.find("}") != -1:
		return true
	var re := RegEx.new()
	re.compile(r'#[a-zA-Z0-9_]+#')
	return re.search(s) != null


static func _collect_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub in d.get_directories():
		if sub == "tests" or sub == ".godot":
			continue
		out.append_array(_collect_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out
