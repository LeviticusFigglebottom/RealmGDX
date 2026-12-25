extends SceneTree
## Headless verification of Wave 7C:
##   - InstitutionalRealmHub (12 lazy Tier-2 M12 flagship institutions)
##   - InstitutionsRealmModel (26th headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy mounting (0/12 at boot, 0/12 after summaries & slot joins & dormant UI reads)
##   2. Real valid CommandOps state mutation (ok == true) on EVERY SINGLE ONE of all 12 institutions
##   3. Strict 2-player (slot 0 vs slot 1) isolation across mounted institutions
##   4. Deterministic multi-day progression (advance_days(7) + 14-day assize circuit step)
##   5. Lossless `$i64` JSON to_dict() / from_dict() round-trip equality across all 12 sims
##   6. Full transactional rollback on corrupt payloads (including partial mid-restore corruption)
##   7. InstitutionsRealmModel summary/cards/detail/dispatch/snapshot + zero missing strings + 0 orphans

const HubT := preload("res://world/institutions/institutional_realm_hub.gd")
const ModelT := preload("res://ui/models/institutions_realm_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var institutions_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		institutions_hub = p_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"institution_action" and institutions_hub != null:
			var inst_id := String(args.get("institution", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return institutions_hub.call(&"execute_action", slot_id, inst_id, act_op, payload)
		return {"ok": false, "error": "unexpected_op"}


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _has_cvd(card: Dictionary) -> bool:
	var st: Variant = card.get("status", {})
	if not (st is Dictionary):
		return false
	var sd: Dictionary = st
	return String(sd.get("tone", "")) != "" and String(sd.get("mark", "")) != "" and String(sd.get("word", "")) != ""


func _load_strings_with_fragment() -> UiStrings:
	return UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_institutional_realm_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy mounting proof
	var hub := HubT.new(77701, 1440 * 10, 118)
	_ok(HubT.INSTITUTION_IDS.size() == 12, "W7C-01 Canonical 12 institution IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W7C-02 Fresh hub starts 0/12 mounted", str(hub.mounted_ids()))

	var all_false := true
	for inst_id: String in HubT.INSTITUTION_IDS:
		if hub.is_mounted(inst_id):
			all_false = false
	_ok(all_false, "W7C-03 Every institution reports is_mounted == false initially")

	var init_summaries := hub.all_summaries(0)
	_ok(init_summaries.size() == 12 and hub.mounted_ids().is_empty(),
		"W7C-04 all_summaries() returns 12 entries without forcing mount (0/12 mounted)")

	hub.join_slot(0, 10001, "Aldric Vance", 3000, "hearthfolk")
	hub.join_slot(1, 10002, "Bryn Thorne", 3000, "imperial")
	_ok(hub.mounted_ids().is_empty(), "W7C-05 join_slot(0) and join_slot(1) preserve 0/12 lazy mount")

	# Dormant UI model read must also preserve 0/12 laziness!
	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_detail := dormant_model.detail_card("royal_mint")
	_ok(hub.mounted_ids().is_empty()
		and _has_cvd(dormant_snap["summary"])
		and (dormant_snap["institutions"] as Array).size() == 12
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W7C-06 Dormant InstitutionsRealmModel snapshot & detail preserve 0/12 laziness")

	# ------------------------------------------------------------------ 2. Execute 1 real valid action on ALL 12 institutions!
	# 1) royal_mint
	var s_mint := hub.ensure_institution("royal_mint", 0)
	var cid_mint: int = (s_mint.call(&"list_currency_ids") as Array)[0]
	var r_mint := hub.execute_action(0, "royal_mint", &"mint_strike_coinage", {
		"currency_id": cid_mint,
		"bullion_bars": 1,
		"target_fineness_bp": 9250,
		"mint_die_heirloom": false,
	})
	var m_mint := hub.institution_snapshot("royal_mint", 0)
	_ok(bool(r_mint["ok"]) and int((m_mint["metrics"] as Dictionary)["coins_struck_total"]) > 0,
		"W7C-07 [1/12] royal_mint -> mint_strike_coinage mutates live state", str(r_mint))

	# 2) craft_guild
	var s_guild := hub.ensure_institution("craft_guild", 0)
	var gid_smiths: int = int(s_guild.call(&"get_guild_id_by_slug", "smiths"))
	var r_guild := hub.execute_action(0, "craft_guild", &"guild_enroll_apprentice", {"guild_id": gid_smiths})
	var m_guild := hub.institution_snapshot("craft_guild", 0)
	_ok(bool(r_guild["ok"]) and int((m_guild["metrics"] as Dictionary)["memberships_count"]) == 1
		and int((m_guild["metrics"] as Dictionary)["highest_rank"]) == 1,
		"W7C-08 [2/12] craft_guild -> guild_enroll_apprentice mutates live state", str(r_guild))

	# 3) market_auction
	var s_mkt := hub.ensure_institution("market_auction", 0)
	var mkt_sid: int = (s_mkt.call(&"list_settlement_ids") as Array)[0]
	var cartel_id: int = (s_mkt.call(&"list_cartel_ids") as Array)[0]
	var r_mkt_fut := hub.execute_action(0, "market_auction", &"futures_open_contract", {
		"settlement_id": mkt_sid,
		"commodity": "grain",
		"side": "long",
		"qty": 5,
		"maturity_days": 7,
	})
	var r_mkt_car := hub.execute_action(0, "market_auction", &"cartel_action", {
		"cartel_id": cartel_id,
		"action": "join",
	})
	var m_mkt := hub.institution_snapshot("market_auction", 0)
	_ok(bool(r_mkt_fut["ok"]) and bool(r_mkt_car["ok"])
		and int((m_mkt["metrics"] as Dictionary)["cartel_memberships_count"]) == 1,
		"W7C-09 [3/12] market_auction -> futures_open_contract & cartel_action mutate live state",
		"fut=%s car=%s" % [str(r_mkt_fut), str(r_mkt_car)])

	# 4) plague_medicine
	var s_med := hub.ensure_institution("plague_medicine", 0)
	var med_tid: int = (s_med.call(&"list_town_ids") as Array)[0]
	var r_med := hub.execute_action(0, "plague_medicine", &"medicine_upgrade_sanitation", {
		"town_id": med_tid,
		"tier_delta": 1,
	})
	var m_med := hub.institution_snapshot("plague_medicine", 0)
	_ok(bool(r_med["ok"]) and int((m_med["metrics"] as Dictionary)["sanitation_spent_cp"]) > 0,
		"W7C-10 [4/12] plague_medicine -> medicine_upgrade_sanitation mutates live state", str(r_med))

	# 5) intrigue
	var s_int := hub.ensure_institution("intrigue", 0)
	var int_sid: int = (s_int.call(&"list_settlement_ids") as Array)[0]
	var recruitable_nid := 0
	for nid_v in (s_int.call(&"list_notable_ids") as Array):
		var nd: Dictionary = s_int.call(&"get_notable", int(nid_v))
		if not bool(nd.get("incorruptible", true)) and int(nd.get("susceptibility_bps", 0)) >= 4200:
			recruitable_nid = int(nid_v)
			int_sid = int(nd.get("settlement_id", int_sid))
			break
	var r_int := hub.execute_action(0, "intrigue", &"intrigue_plant_agent", {
		"settlement_id": int_sid,
		"target_notable_id": recruitable_nid,
	})
	var m_int := hub.institution_snapshot("intrigue", 0)
	_ok(bool(r_int["ok"]) and int((m_int["metrics"] as Dictionary)["agents_count"]) == 1,
		"W7C-11 [5/12] intrigue -> intrigue_plant_agent mutates live state", str(r_int))

	# 6) noble_dynasty
	var s_dyn := hub.ensure_institution("noble_dynasty", 0)
	var dyn_rid: int = (s_dyn.call(&"list_realm_ids") as Array)[0]
	var r_dyn := hub.execute_action(0, "noble_dynasty", &"dynasty_set_succession_law", {
		"realm_id": dyn_rid,
		"law_id": "absolute_primogeniture",
	})
	var dyn_realm: Dictionary = s_dyn.call(&"get_realm", dyn_rid)
	_ok(bool(r_dyn["ok"]) and String(dyn_realm.get("succession_law", "")) == "absolute_primogeniture",
		"W7C-12 [6/12] noble_dynasty -> dynasty_set_succession_law mutates live state", str(r_dyn))

	# 7) royal_assize
	var s_asz := hub.ensure_institution("royal_assize", 0)
	var asz_sid := int(s_asz.get(&"active_settlement_id"))
	var r_asz := hub.execute_action(0, "royal_assize", &"assize_open_case", {
		"settlement_id": asz_sid,
		"case_class": "land_disseisin",
	})
	var m_asz := hub.institution_snapshot("royal_assize", 0)
	_ok(bool(r_asz["ok"]) and int((m_asz["metrics"] as Dictionary)["cases_opened"]) == 1,
		"W7C-13 [7/12] royal_assize -> assize_open_case mutates live state", str(r_asz))

	# 8) arcane_academy
	var r_aca := hub.execute_action(0, "arcane_academy", &"academy_defend_thesis", {
		"college_id": "order_brass_orrery",
		"thesis_title": "On Celestial Harmonics",
	})
	var m_aca := hub.institution_snapshot("arcane_academy", 0)
	_ok(bool(r_aca["ok"]) and String((m_aca["metrics"] as Dictionary)["rank_token"]) == "acolyte"
		and int((m_aca["metrics"] as Dictionary)["theses_count"]) == 1,
		"W7C-14 [8/12] arcane_academy -> academy_defend_thesis mutates live state", str(r_aca))

	# 9) cathedral
	var s_cat := hub.ensure_institution("cathedral", 0)
	var cat_ids: Array = s_cat.call(&"list_cathedral_ids")
	var r_cat := hub.execute_action(0, "cathedral", &"cathedral_charter_project", {
		"cathedral_id": int(cat_ids[0]),
		"action": "charter_lodge",
	})
	var m_cat := hub.institution_snapshot("cathedral", 0)
	_ok(bool(r_cat["ok"]) and int((m_cat["metrics"] as Dictionary)["owned_cathedrals_count"]) == 1,
		"W7C-15 [9/12] cathedral -> cathedral_charter_project mutates live state", str(r_cat))

	# 10) troupe
	var s_trp := hub.ensure_institution("troupe", 0)
	var trp_sid: int = (s_trp.call(&"list_settlement_ids") as Array)[0]
	var r_trp := hub.execute_action(0, "troupe", &"troupe_charter_company", {
		"troupe_name": "The Lantern Players",
		"home_settlement_id": trp_sid,
	})
	var m_trp := hub.institution_snapshot("troupe", 0)
	_ok(bool(r_trp["ok"]) and int((m_trp["metrics"] as Dictionary)["troupes_count"]) == 1,
		"W7C-16 [10/12] troupe -> troupe_charter_company mutates live state", str(r_trp))

	# 11) rumour_contracts
	var s_rum := hub.ensure_institution("rumour_contracts", 0)
	var open_cons: Array = s_rum.call(&"list_contracts", "open")
	var first_con_id: int = int((open_cons[0] as Dictionary)["contract_id"])
	var r_rum := hub.execute_action(0, "rumour_contracts", &"emergent_accept_contract", {
		"contract_id": first_con_id,
	})
	var m_rum := hub.institution_snapshot("rumour_contracts", 0)
	_ok(bool(r_rum["ok"]) and int((m_rum["metrics"] as Dictionary)["accepted_count"]) == 1,
		"W7C-17 [11/12] rumour_contracts -> emergent_accept_contract mutates live state", str(r_rum))

	# 12) university
	var s_uni := hub.ensure_institution("university", 0)
	var uni_ids: Array = s_uni.call(&"list_university_ids")
	var r_uni := hub.execute_action(0, "university", &"univ_matriculate_and_study", {
		"university_id": int(uni_ids[0]),
		"faculty_id": "trivium_arts",
		"action": "matriculate",
	})
	var m_uni := hub.institution_snapshot("university", 0)
	_ok(bool(r_uni["ok"]) and String((m_uni["metrics"] as Dictionary)["degree_token"]) == "undergraduate",
		"W7C-18 [12/12] university -> univ_matriculate_and_study mutates live state", str(r_uni))

	# Verify all 12 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.INSTITUTION_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 12 and m_ids == expected_sorted,
		"W7C-19 All 12 institutions mounted and mounted_ids() strictly sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot isolation (slot 0 vs slot 1)
	var s0_guild_before := hub.institution_snapshot("craft_guild", 0)["metrics"] as Dictionary
	var s0_aca_before := hub.institution_snapshot("arcane_academy", 0)["metrics"] as Dictionary
	var s0_cat_before := hub.institution_snapshot("cathedral", 0)["metrics"] as Dictionary
	var s0_trp_before := hub.institution_snapshot("troupe", 0)["metrics"] as Dictionary
	var s0_uni_before := hub.institution_snapshot("university", 0)["metrics"] as Dictionary

	var gid_masons: int = int(s_guild.call(&"get_guild_id_by_slug", "masons"))
	var r1_guild := hub.execute_action(1, "craft_guild", &"guild_enroll_apprentice", {"guild_id": gid_masons})
	var r1_aca := hub.execute_action(1, "arcane_academy", &"academy_defend_thesis", {
		"college_id": "ward_weavers_hearth",
		"thesis_title": "On Runic Containment",
	})
	var r1_cat := hub.execute_action(1, "cathedral", &"cathedral_charter_project", {
		"cathedral_id": int(cat_ids[1]),
		"action": "charter_lodge",
	})
	var r1_trp := hub.execute_action(1, "troupe", &"troupe_charter_company", {
		"troupe_name": "The Copper Bell Players",
		"home_settlement_id": trp_sid,
	})
	var r1_uni := hub.execute_action(1, "university", &"univ_matriculate_and_study", {
		"university_id": int(uni_ids[1]),
		"faculty_id": "galenic_medicine",
		"action": "matriculate",
	})
	_ok(bool(r1_guild["ok"]) and bool(r1_aca["ok"]) and bool(r1_cat["ok"]) and bool(r1_trp["ok"]) and bool(r1_uni["ok"]),
		"W7C-20 Slot 1 independent actions succeed across 5 institutions")

	var s0_guild_after := hub.institution_snapshot("craft_guild", 0)["metrics"] as Dictionary
	var s0_aca_after := hub.institution_snapshot("arcane_academy", 0)["metrics"] as Dictionary
	var s0_cat_after := hub.institution_snapshot("cathedral", 0)["metrics"] as Dictionary
	var s0_trp_after := hub.institution_snapshot("troupe", 0)["metrics"] as Dictionary
	var s0_uni_after := hub.institution_snapshot("university", 0)["metrics"] as Dictionary
	var s1_mint := hub.institution_snapshot("royal_mint", 1)["metrics"] as Dictionary
	var s1_int := hub.institution_snapshot("intrigue", 1)["metrics"] as Dictionary
	var s1_rum := hub.institution_snapshot("rumour_contracts", 1)["metrics"] as Dictionary
	var s1_uni := hub.institution_snapshot("university", 1)["metrics"] as Dictionary

	_ok(int(s0_guild_after["funds_cp"]) == int(s0_guild_before["funds_cp"])
		and int(s0_aca_after["funds_cp"]) == int(s0_aca_before["funds_cp"])
		and int(s0_cat_after["owned_cathedrals_count"]) == int(s0_cat_before["owned_cathedrals_count"])
		and int(s0_trp_after["troupes_count"]) == int(s0_trp_before["troupes_count"])
		and String(s0_uni_after["faculty_id"]) == String(s0_uni_before["faculty_id"])
		and String(s1_uni["faculty_id"]) == "galenic_medicine"
		and int(s1_mint["coins_struck_total"]) == 0
		and int(s1_int["agents_count"]) == 0
		and int(s1_rum["accepted_count"]) == 0,
		"W7C-21 Strict 2-slot isolation verified (zero state bleed between slot 0 and slot 1)")

	# Negative control: slot 1 cannot hijack slot 0's chartered cathedral!
	var r1_hijack := hub.execute_action(1, "cathedral", &"cathedral_charter_project", {
		"cathedral_id": int(cat_ids[0]),
		"action": "charter_lodge",
	})
	_ok(not bool(r1_hijack["ok"]) and String(r1_hijack["error"]) != "",
		"W7C-22 Slot 1 rejected when attempting to seize Slot 0's chartered cathedral")

	# ------------------------------------------------------------------ 4. Time progression (advance_days)
	var tick_before := hub.current_tick
	var adv7 := hub.advance_days(7)
	var stepped7: Array = adv7.get("stepped", [])
	_ok(int(adv7.get("days", 0)) == 7
		and hub.current_tick == tick_before + 7 * HubT.TICKS_PER_DAY
		and ("arcane_academy" in stepped7)
		and ("craft_guild" in stepped7)
		and ("intrigue" in stepped7)
		and ("market_auction" in stepped7)
		and ("plague_medicine" in stepped7)
		and ("rumour_contracts" in stepped7),
		"W7C-23 advance_days(7) steps all 6 day/week-stepping mounted institutions cleanly",
		str(adv7))

	var asz_stop_before := int(s_asz.get(&"active_settlement_id"))
	var adv7_b := hub.advance_days(7)
	var stepped7_b: Array = adv7_b.get("stepped", [])
	var asz_stop_after := int(s_asz.get(&"active_settlement_id"))
	_ok(("royal_assize" in stepped7_b) and asz_stop_after != asz_stop_before,
		"W7C-24 Cumulative 14-day advance steps royal_assize seasonal circuit",
		"stepped=%s before=%d after=%d" % [str(stepped7_b), asz_stop_before, asz_stop_after])

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.state_hash()
	var per_sim_hashes := {}
	for inst_id: String in HubT.INSTITUTION_IDS:
		var sim_obj := hub.ensure_institution(inst_id)
		per_sim_hashes[inst_id] = String(sim_obj.call(&"state_hash"))

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	_ok(bool(json_enc.get("ok", false)), "W7C-25 Hub to_dict() encodes cleanly with lossless canonical JSON ($i64)")
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W7C-26 Lossless canonical JSON parses back into Dictionary")

	# Corrupt payload rollback tests (must return false AND preserve live hub state!)
	_ok(not hub.from_dict("corrupt_payload"), "W7C-27a from_dict(non-dict) fails safely")
	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 999
	_ok(not hub.from_dict(bad_ver), "W7C-27b from_dict(bad schema_version) fails safely")

	var bad_chk := snap.duplicate(true)
	bad_chk["tick"] = int(bad_chk["tick"]) + 1
	_ok(not hub.from_dict(bad_chk), "W7C-27c from_dict(tampered checksum) fails safely")

	# Mid-restore partial corruption: strip outer checksum so staging runs through 11 valid sims and fails on the 12th!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_insts: Dictionary = (partial_bad["institutions"] as Dictionary).duplicate(true)
	bad_insts["university"] = {"format": "corrupt-format", "schema_version": 1}
	partial_bad["institutions"] = bad_insts
	var partial_res := hub.from_dict(partial_bad)
	_ok(not partial_res and hub.state_hash() == hash_before and hub.mounted_ids().size() == 12,
		"W7C-28 Partial mid-restore corruption triggers FULL transactional rollback preserving live state")

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(999, 0, 1)
	var restored := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if restored:
		for inst_id: String in HubT.INSTITUTION_IDS:
			if not hub2.is_mounted(inst_id):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % inst_id
				break
			var h2 := String(hub2.ensure_institution(inst_id).call(&"state_hash"))
			if h2 != String(per_sim_hashes[inst_id]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % inst_id
				break
	_ok(restored and hub2.mounted_ids() == hub.mounted_ids() and hub2.state_hash() == hash_before and all_hashes_match,
		"W7C-29 Clean from_dict() restores all 12 institutions with bit-exact state_hash equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. InstitutionsRealmModel (26th Panel Model)
	strings.clear_diagnostics()
	var m0 := ModelT.new(hub2, 0, strings)
	var m1 := ModelT.new(hub2, 1, strings)

	var sum0 := m0.summary_card()
	var sum1 := m1.summary_card()
	var cards0 := m0.institution_cards()
	var cards1 := m1.institution_cards()
	var snap0 := m0.snapshot()

	var all_cards_valid := cards0.size() == 12 and cards1.size() == 12
	var all_details_valid := true
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var iid := String(c0.get("institution_id", ""))
		if not _has_cvd(c0) or String(c0.get("title", "")) == "" or (c0.get("actions", []) as Array).is_empty():
			all_cards_valid = false
		var d0 := m0.detail_card(iid)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).is_empty():
			all_details_valid = false

	_ok(_has_cvd(sum0) and _has_cvd(sum1)
		and int(sum0["total_institutions"]) == 12
		and int(sum0["mounted_count"]) == 12
		and int(sum0["active_engagements"]) == 12
		and int(sum1["active_engagements"]) == 5,
		"W7C-30 InstitutionsRealmModel summary_card() reflects exact per-slot engagement counts",
		"s0=%d s1=%d" % [int(sum0["active_engagements"]), int(sum1["active_engagements"])])

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and int(snap0.get("slot", -1)) == 0,
		"W7C-31 All 12 institution_cards(), detail_card(), and snapshot() carry CVD badges & localized copy")

	var unk_detail := m0.detail_card("nonexistent_hall")
	_ok(_has_cvd(unk_detail) and not bool(unk_detail["enabled"]),
		"W7C-32 detail_card() on unknown institution returns disabled CVD-safe card")

	# Standalone model dispatch_action
	var d_res := m1.dispatch_action("arcane_academy", &"academy_defend_thesis", {
		"college_id": "ward_weavers_hearth",
		"thesis_title": "On Barrier Resonance",
	})
	_ok(bool(d_res.get("ok", false)) and String(d_res.get("message", "")) != "",
		"W7C-33 InstitutionsRealmModel.dispatch_action() works in standalone hub mode", str(d_res))

	# ValleySession duck-typed dispatch_action (routes via submit_sim_command &"institution_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 0, strings)
	var sess_res := m_sess.dispatch_action("arcane_academy", &"academy_defend_thesis", {
		"college_id": "order_brass_orrery",
		"thesis_title": "On Solar Parallax",
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "institution_action",
		"W7C-34 InstitutionsRealmModel.dispatch_action() routes via submit_sim_command(&'institution_action') on session",
		str(mock_sess.calls))

	# Zero missing string keys, zero placeholder lint issues, zero uninterpolated braces!
	var missing_keys := strings.get_missing_keys()
	var lint_issues := strings.get_lint_issues()
	var unrendered_found := false
	for c_check: Dictionary in ([sum0, sum1, unk_detail] + cards0 + cards1):
		if String(c_check.get("title", "")).find("[missing:") >= 0 or String(c_check.get("title", "")).find("{") >= 0:
			unrendered_found = true
		for ln in (c_check.get("lines", []) as Array):
			var lns := String(ln)
			if lns.find("[missing:") >= 0 or lns.find("{") >= 0:
				unrendered_found = true
	_ok(missing_keys.is_empty() and lint_issues.is_empty() and not unrendered_found,
		"W7C-35 Zero missing UiStrings keys, zero placeholder lint issues, zero unrendered tokens",
		"missing=%s lint=%s unrendered=%s" % [str(missing_keys), str(lint_issues), str(unrendered_found)])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.institutions_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W7C-36 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
