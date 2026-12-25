extends SceneTree
## Headless verification of Wave 8C:
##   - RealmEnterpriseHub (12 lazy Tier-2 M12 frontier, estate, craft, trade, cultural & mercenary sims)
##   - RealmEnterpriseModel (27th headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy mounting (0/12 at boot, 0/12 after summaries & slot joins & dormant UI reads)
##   2. Real valid CommandOps state mutation (ok == true) on EVERY SINGLE ONE of all 12 enterprises
##   3. Strict 2-player (slot 0 vs slot 1) isolation across mounted enterprises + ownership negative control
##   4. Deterministic multi-day progression (advance_days(7)) across day/week/hour-stepping enterprises
##   5. Lossless `$i64` JSON to_dict() / from_dict() round-trip equality across all 12 sims
##   6. Full transactional rollback on corrupt payloads (including partial mid-restore corruption)
##   7. RealmEnterpriseModel summary/cards/detail/dispatch/snapshot + zero missing strings + 0 orphans

const HubT := preload("res://world/enterprise/realm_enterprise_hub.gd")
const ModelT := preload("res://ui/models/realm_enterprise_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var enterprise_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		enterprise_hub = p_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"enterprise_action" and enterprise_hub != null:
			var ent_id := String(args.get("enterprise", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return enterprise_hub.call(&"execute_action", slot_id, ent_id, act_op, payload)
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
	var s := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var frag_path := OS.get_environment("WAVE8C_STRINGS_JSON").strip_edges()
	if frag_path != "" and FileAccess.file_exists(frag_path):
		var raw_txt := FileAccess.get_file_as_string(frag_path)
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Dictionary and not s._layers.is_empty():
			var layer_tbl: Dictionary = s._layers[0]["strings"]
			var key_set: Dictionary = {}
			for existing_k: String in s._merged_keys:
				key_set[existing_k] = true
			for k_v in (parsed as Dictionary).keys():
				var k := String(k_v)
				var v: Variant = (parsed as Dictionary)[k_v]
				if not layer_tbl.has(k):
					layer_tbl[k] = v
					s._active_table[k] = v
					s._en_table[k] = v
					key_set[k] = true
			var sorted_keys: Array[String] = []
			for k_v in key_set.keys():
				sorted_keys.append(String(k_v))
			sorted_keys.sort()
			s._merged_keys = PackedStringArray(sorted_keys)
	return s


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_realm_enterprise_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy mounting proof
	var hub := HubT.new(88801, 1440 * 10, 122)
	_ok(HubT.ENTERPRISE_IDS.size() == 12, "W8C-01 Canonical 12 enterprise IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W8C-02 Fresh hub starts 0/12 mounted", str(hub.mounted_ids()))

	var all_false := true
	for ent_id: String in HubT.ENTERPRISE_IDS:
		if hub.is_mounted(ent_id):
			all_false = false
	_ok(all_false, "W8C-03 Every enterprise reports is_mounted == false initially")

	var init_summaries := hub.all_summaries(0)
	_ok(init_summaries.size() == 12 and hub.mounted_ids().is_empty(),
		"W8C-04 all_summaries() returns 12 entries without forcing mount (0/12 mounted)")

	hub.join_slot(0, 20001, "Rowan Hale", 3000, "hearthfolk")
	hub.join_slot(1, 20002, "Isolde Ward", 3000, "imperial")
	_ok(hub.mounted_ids().is_empty(), "W8C-05 join_slot(0) and join_slot(1) preserve 0/12 lazy mount")

	# Dormant UI model read must also preserve 0/12 laziness!
	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_detail := dormant_model.detail_card("manor_estate")
	_ok(hub.mounted_ids().is_empty()
		and _has_cvd(dormant_snap["summary"])
		and (dormant_snap["enterprises"] as Array).size() == 12
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W8C-06 Dormant RealmEnterpriseModel snapshot & detail preserve 0/12 laziness")

	# ------------------------------------------------------------------ 2. Execute 1 real valid action on ALL 12 enterprises!
	# 1) manor_estate
	var r_est := hub.execute_action(0, "manor_estate", &"estate_purchase_deed", {
		"tier_id": "rustic_cottage",
		"settlement_index": 0,
		"estate_name": "Briar Croft",
	})
	var m_est := hub.enterprise_snapshot("manor_estate", 0)
	_ok(bool(r_est["ok"]) and int((m_est["metrics"] as Dictionary)["owned_estates_count"]) == 1,
		"W8C-07 [1/12] manor_estate -> estate_purchase_deed mutates live state", str(r_est))

	# 2) mining_foundry
	var r_min := hub.execute_action(0, "mining_foundry", &"mining_prospect_and_stake", {
		"settlement_index": 0,
		"stratum_id": "shallow_drift",
		"ore_type": "hematite_iron",
		"claim_name": "North Ridge Drift",
	})
	var m_min := hub.enterprise_snapshot("mining_foundry", 0)
	_ok(bool(r_min["ok"]) and int((m_min["metrics"] as Dictionary)["owned_claims_count"]) == 1,
		"W8C-08 [2/12] mining_foundry -> mining_prospect_and_stake mutates live state", str(r_min))

	# 3) culinary_brewing
	var r_cul := hub.execute_action(0, "culinary_brewing", &"culinary_brew_cask", {
		"culture_id": "hearthfolk",
	})
	var m_cul := hub.enterprise_snapshot("culinary_brewing", 0)
	_ok(bool(r_cul["ok"]) and int((m_cul["metrics"] as Dictionary)["casks_brewed"]) == 1,
		"W8C-09 [3/12] culinary_brewing -> culinary_brew_cask mutates live state", str(r_cul))

	# 4) herbalism
	var s_herb := hub.ensure_enterprise("herbalism", 0)
	var h_patches: Dictionary = s_herb.get(&"patches") as Dictionary
	var h_pids: Array[int] = []
	for pk in h_patches.keys():
		h_pids.append(int(pk))
	h_pids.sort()
	var r_herb := hub.execute_action(0, "herbalism", &"botany_forage_specimen", {
		"patch_id": h_pids[0],
		"method": "root_sparing",
	})
	var m_herb := hub.enterprise_snapshot("herbalism", 0)
	_ok(bool(r_herb["ok"]) and int((m_herb["metrics"] as Dictionary)["forages_completed"]) == 1,
		"W8C-10 [4/12] herbalism -> botany_forage_specimen mutates live state", str(r_herb))

	# 5) excavation
	var s_exc := hub.ensure_enterprise("excavation", 0)
	var exc_sids: Array = s_exc.call(&"list_site_ids")
	var r_exc := hub.execute_action(0, "excavation", &"arch_survey_site", {
		"site_id": int(exc_sids[0]),
	})
	var m_exc := hub.enterprise_snapshot("excavation", 0)
	_ok(bool(r_exc["ok"]) and int((m_exc["metrics"] as Dictionary)["surveyed_sites_count"]) == 1,
		"W8C-11 [5/12] excavation -> arch_survey_site mutates live state", str(r_exc))

	# 6) caravan_routes
	var s_car := hub.ensure_enterprise("caravan_routes", 0)
	var car_list: Array = s_car.call(&"list_caravans")
	var car_id_0: int = int((car_list[0] as Dictionary)["caravan_id"])
	var car_id_1: int = int((car_list[1] as Dictionary)["caravan_id"])
	var r_car := hub.execute_action(0, "caravan_routes", &"caravan_accept_escort", {
		"caravan_id": car_id_0,
		"added_strength": 16,
	})
	var m_car := hub.enterprise_snapshot("caravan_routes", 0)
	_ok(bool(r_car["ok"]) and int((m_car["metrics"] as Dictionary)["active_escorts_count"]) == 1,
		"W8C-12 [6/12] caravan_routes -> caravan_accept_escort mutates live state", str(r_car))

	# 7) cartography
	var r_cart_step := hub.execute_action(0, "cartography", &"carto_explore_step", {
		"x": 20,
		"z": 20,
	})
	var r_cart_pin := hub.execute_action(0, "cartography", &"carto_place_pin", {
		"x": 20,
		"z": 20,
		"pin_type": "shelter",
		"label": "North Watch Camp",
	})
	var m_cart := hub.enterprise_snapshot("cartography", 0)
	_ok(bool(r_cart_step["ok"]) and bool(r_cart_pin["ok"])
		and int((m_cart["metrics"] as Dictionary)["steps_taken"]) == 1
		and int((m_cart["metrics"] as Dictionary)["pins_count"]) == 1,
		"W8C-13 [7/12] cartography -> carto_explore_step & carto_place_pin mutate live state",
		"step=%s pin=%s" % [str(r_cart_step), str(r_cart_pin)])

	# 8) post_roads
	var s_post := hub.ensure_enterprise("post_roads", 0)
	var ckeys: Array = s_post.call(&"list_corridor_keys")
	var r_post := hub.execute_action(0, "post_roads", &"post_build_infrastructure", {
		"corridor_key": String(ckeys[0]),
		"structure_kind": "coaching_waystation",
	})
	var m_post := hub.enterprise_snapshot("post_roads", 0)
	_ok(bool(r_post["ok"]) and int((m_post["metrics"] as Dictionary)["waystations_built"]) == 1,
		"W8C-14 [8/12] post_roads -> post_build_infrastructure mutates live state", str(r_post))

	# 9) festival_tourney
	var s_fest := hub.ensure_enterprise("festival_tourney", 0)
	var t_dict: Dictionary = s_fest.get(&"tournaments") as Dictionary
	var t_ids: Array[int] = []
	for tk in t_dict.keys():
		t_ids.append(int(tk))
	t_ids.sort()
	var r_fest := hub.execute_action(0, "festival_tourney", &"festival_enter_tourney", {
		"tournament_id": t_ids[0],
	})
	var m_fest := hub.enterprise_snapshot("festival_tourney", 0)
	_ok(bool(r_fest["ok"]) and int((m_fest["metrics"] as Dictionary)["tourney_entries"]) == 1,
		"W8C-15 [9/12] festival_tourney -> festival_enter_tourney mutates live state", str(r_fest))

	# 10) monastic_abbey
	var s_abb := hub.ensure_enterprise("monastic_abbey", 0)
	var abb_ids: Array = s_abb.call(&"list_abbey_ids")
	var r_abb := hub.execute_action(0, "monastic_abbey", &"abbey_endow_and_cultivate", {
		"abbey_id": int(abb_ids[0]),
		"action": "endow_physic_garden",
	})
	var m_abb := hub.enterprise_snapshot("monastic_abbey", 0)
	_ok(bool(r_abb["ok"]) and int((m_abb["metrics"] as Dictionary)["patron_abbeys_count"]) == 1,
		"W8C-16 [10/12] monastic_abbey -> abbey_endow_and_cultivate mutates live state", str(r_abb))

	# 11) library_press
	var r_lib := hub.execute_action(0, "library_press", &"lib_compose_treatise", {
		"genre": "chronicle_history",
		"title": "Annals of the Border Road",
	})
	var m_lib := hub.enterprise_snapshot("library_press", 0)
	_ok(bool(r_lib["ok"]) and int((m_lib["metrics"] as Dictionary)["authored_count"]) == 1,
		"W8C-17 [11/12] library_press -> lib_compose_treatise mutates live state", str(r_lib))

	# 12) mercenary_company
	var r_merc := hub.execute_action(0, "mercenary_company", &"merc_charter_company", {
		"company_name": "The Ironwood Freeband",
		"culture_id": "hearthfolk",
	})
	var m_merc := hub.enterprise_snapshot("mercenary_company", 0)
	_ok(bool(r_merc["ok"]) and int((m_merc["metrics"] as Dictionary)["companies_count"]) == 1,
		"W8C-18 [12/12] mercenary_company -> merc_charter_company mutates live state", str(r_merc))

	# Verify all 12 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.ENTERPRISE_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 12 and m_ids == expected_sorted,
		"W8C-19 All 12 enterprises mounted and mounted_ids() strictly sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot isolation (slot 0 vs slot 1)
	var s0_est_before := hub.enterprise_snapshot("manor_estate", 0)["metrics"] as Dictionary
	var s0_cul_before := hub.enterprise_snapshot("culinary_brewing", 0)["metrics"] as Dictionary
	var s0_car_before := hub.enterprise_snapshot("caravan_routes", 0)["metrics"] as Dictionary
	var s0_post_before := hub.enterprise_snapshot("post_roads", 0)["metrics"] as Dictionary
	var s0_lib_before := hub.enterprise_snapshot("library_press", 0)["metrics"] as Dictionary

	var r1_est := hub.execute_action(1, "manor_estate", &"estate_purchase_deed", {
		"tier_id": "rustic_cottage",
		"settlement_index": 1,
		"estate_name": "Alder Croft",
	})
	var r1_cul := hub.execute_action(1, "culinary_brewing", &"culinary_cook_dish", {
		"culture_id": "imperial",
	})
	var r1_car := hub.execute_action(1, "caravan_routes", &"caravan_accept_escort", {
		"caravan_id": car_id_1,
		"added_strength": 14,
	})
	var r1_post := hub.execute_action(1, "post_roads", &"post_build_infrastructure", {
		"corridor_key": String(ckeys[1]),
		"structure_kind": "coaching_waystation",
	})
	var r1_lib := hub.execute_action(1, "library_press", &"lib_compose_treatise", {
		"genre": "alchemical_treatise",
		"title": "On Distilled Essences",
	})
	_ok(bool(r1_est["ok"]) and bool(r1_cul["ok"]) and bool(r1_car["ok"]) and bool(r1_post["ok"]) and bool(r1_lib["ok"]),
		"W8C-20 Slot 1 independent actions succeed across 5 enterprises")

	var s0_est_after := hub.enterprise_snapshot("manor_estate", 0)["metrics"] as Dictionary
	var s0_cul_after := hub.enterprise_snapshot("culinary_brewing", 0)["metrics"] as Dictionary
	var s0_car_after := hub.enterprise_snapshot("caravan_routes", 0)["metrics"] as Dictionary
	var s0_post_after := hub.enterprise_snapshot("post_roads", 0)["metrics"] as Dictionary
	var s0_lib_after := hub.enterprise_snapshot("library_press", 0)["metrics"] as Dictionary
	var s1_min := hub.enterprise_snapshot("mining_foundry", 1)["metrics"] as Dictionary
	var s1_herb := hub.enterprise_snapshot("herbalism", 1)["metrics"] as Dictionary
	var s1_merc := hub.enterprise_snapshot("mercenary_company", 1)["metrics"] as Dictionary
	var s1_cul := hub.enterprise_snapshot("culinary_brewing", 1)["metrics"] as Dictionary

	_ok(int(s0_est_after["funds_cp"]) == int(s0_est_before["funds_cp"])
		and int(s0_est_after["owned_estates_count"]) == int(s0_est_before["owned_estates_count"])
		and int(s0_cul_after["dishes_cooked"]) == int(s0_cul_before["dishes_cooked"])
		and int(s0_car_after["active_escorts_count"]) == int(s0_car_before["active_escorts_count"])
		and int(s0_post_after["waystations_built"]) == int(s0_post_before["waystations_built"])
		and int(s0_lib_after["authored_count"]) == int(s0_lib_before["authored_count"])
		and int(s1_cul["dishes_cooked"]) == 1
		and int(s1_cul["casks_brewed"]) == 0
		and int(s1_min["owned_claims_count"]) == 0
		and int(s1_herb["forages_completed"]) == 0
		and int(s1_merc["companies_count"]) == 0,
		"W8C-21 Strict 2-slot isolation verified (zero state bleed between slot 0 and slot 1)")

	# Negative control: slot 1 cannot hijack slot 0's escorted caravan or slot 0's post waystation!
	var r1_hijack_car := hub.execute_action(1, "caravan_routes", &"caravan_accept_escort", {
		"caravan_id": car_id_0,
	})
	var r1_hijack_post := hub.execute_action(1, "post_roads", &"post_build_infrastructure", {
		"corridor_key": String(ckeys[0]),
		"structure_kind": "coaching_waystation",
	})
	_ok(not bool(r1_hijack_car["ok"]) and String(r1_hijack_car["error"]) != ""
		and not bool(r1_hijack_post["ok"]) and String(r1_hijack_post["error"]) != "",
		"W8C-22 Slot 1 rejected when attempting to seize Slot 0's escorted caravan or waystation")

	# ------------------------------------------------------------------ 4. Time progression (advance_days)
	var tick_before := hub.current_tick
	var adv7 := hub.advance_days(7)
	var stepped7: Array = adv7.get("stepped", [])
	_ok(int(adv7.get("days", 0)) == 7
		and hub.current_tick == tick_before + 7 * HubT.TICKS_PER_DAY
		and ("manor_estate" in stepped7)
		and ("culinary_brewing" in stepped7)
		and ("herbalism" in stepped7)
		and ("caravan_routes" in stepped7)
		and ("post_roads" in stepped7)
		and ("festival_tourney" in stepped7)
		and ("monastic_abbey" in stepped7),
		"W8C-23 advance_days(7) steps all 7 day/week/hour-stepping mounted enterprises cleanly",
		str(adv7))

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.state_hash()
	var per_sim_hashes := {}
	for ent_id: String in HubT.ENTERPRISE_IDS:
		var sim_obj := hub.ensure_enterprise(ent_id)
		per_sim_hashes[ent_id] = String(sim_obj.call(&"state_hash"))

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	_ok(bool(json_enc.get("ok", false)), "W8C-24 Hub to_dict() encodes cleanly with lossless canonical JSON ($i64)")
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W8C-25 Lossless canonical JSON parses back into Dictionary")

	# Corrupt payload rollback tests (must return false AND preserve live hub state!)
	_ok(not hub.from_dict("corrupt_payload"), "W8C-26a from_dict(non-dict) fails safely")
	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 999
	_ok(not hub.from_dict(bad_ver), "W8C-26b from_dict(bad schema_version) fails safely")

	var bad_chk := snap.duplicate(true)
	bad_chk["tick"] = int(bad_chk["tick"]) + 1
	_ok(not hub.from_dict(bad_chk), "W8C-26c from_dict(tampered checksum) fails safely")

	# Mid-restore partial corruption: strip outer checksum so staging runs through 11 valid sims and fails on the 12th!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_ents: Dictionary = (partial_bad["enterprises"] as Dictionary).duplicate(true)
	bad_ents["post_roads"] = {"format": "corrupt-format", "schema_version": 1}
	partial_bad["enterprises"] = bad_ents
	var partial_res := hub.from_dict(partial_bad)
	_ok(not partial_res and hub.state_hash() == hash_before and hub.mounted_ids().size() == 12,
		"W8C-27 Partial mid-restore corruption triggers FULL transactional rollback preserving live state")

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(999, 0, 1)
	var restored := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if restored:
		for ent_id: String in HubT.ENTERPRISE_IDS:
			if not hub2.is_mounted(ent_id):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % ent_id
				break
			var h2 := String(hub2.ensure_enterprise(ent_id).call(&"state_hash"))
			if h2 != String(per_sim_hashes[ent_id]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % ent_id
				break
	_ok(restored and hub2.mounted_ids() == hub.mounted_ids() and hub2.state_hash() == hash_before and all_hashes_match,
		"W8C-28 Clean from_dict() restores all 12 enterprises with bit-exact state_hash equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. RealmEnterpriseModel (27th Panel Model)
	strings.clear_diagnostics()
	var m0 := ModelT.new(hub2, 0, strings)
	var m1 := ModelT.new(hub2, 1, strings)

	var sum0 := m0.summary_card()
	var sum1 := m1.summary_card()
	var cards0 := m0.enterprise_cards()
	var cards1 := m1.enterprise_cards()
	var snap0 := m0.snapshot()

	var all_cards_valid := cards0.size() == 12 and cards1.size() == 12
	var all_details_valid := true
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var eid := String(c0.get("enterprise_id", ""))
		if not _has_cvd(c0) or String(c0.get("title", "")) == "" or (c0.get("actions", []) as Array).is_empty():
			all_cards_valid = false
		var d0 := m0.detail_card(eid)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).is_empty():
			all_details_valid = false

	_ok(_has_cvd(sum0) and _has_cvd(sum1)
		and int(sum0["total_enterprises"]) == 12
		and int(sum0["mounted_count"]) == 12
		and int(sum0["active_engagements"]) == 12
		and int(sum1["active_engagements"]) == 5,
		"W8C-29 RealmEnterpriseModel summary_card() reflects exact per-slot engagement counts",
		"s0=%d s1=%d" % [int(sum0["active_engagements"]), int(sum1["active_engagements"])])

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and int(snap0.get("slot", -1)) == 0,
		"W8C-30 All 12 enterprise_cards(), detail_card(), and snapshot() carry CVD badges & localized copy")

	var unk_detail := m0.detail_card("nonexistent_enterprise")
	_ok(_has_cvd(unk_detail) and not bool(unk_detail["enabled"]),
		"W8C-31 detail_card() on unknown enterprise returns disabled CVD-safe card")

	# Standalone model dispatch_action
	var d_res := m1.dispatch_action("cartography", &"carto_place_pin", {
		"x": 24,
		"z": 24,
		"pin_type": "resource",
		"label": "Timber Ridge",
	})
	_ok(bool(d_res.get("ok", false)) and String(d_res.get("message", "")) != "",
		"W8C-32 RealmEnterpriseModel.dispatch_action() works in standalone hub mode", str(d_res))

	# ValleySession duck-typed dispatch_action (routes via submit_sim_command &"enterprise_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 0, strings)
	var sess_res := m_sess.dispatch_action("festival_tourney", &"festival_commission_ballad", {
		"subject_kind": "grand_chronicle",
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "enterprise_action",
		"W8C-33 RealmEnterpriseModel.dispatch_action() routes via submit_sim_command(&'enterprise_action') on session",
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
		"W8C-34 Zero missing UiStrings keys, zero placeholder lint issues, zero unrendered tokens",
		"missing=%s lint=%s unrendered=%s" % [str(missing_keys), str(lint_issues), str(unrendered_found)])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.enterprise_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W8C-35 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
