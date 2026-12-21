extends SceneTree
## Headless verification of Wave 9A:
##   - RealmCivicMartialHub (12 lazy standalone M12 martial, civic & frontier sims)
##   - RealmCivicMartialModel (28th headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy zero-startup cost (0/12 after configure, register_slot, summary_for_slot,
##      get_system, advance_ticks, and dormant RealmCivicMartialModel reads)
##   2. Real, verified mutating CommandOps action (ok == true + domain metric delta) on ALL 12 sims
##   3. Strict 2-slot multiplayer isolation (slot 0 vs slot 1 zero state bleed)
##   4. Deterministic tick progression (advance_ticks across mounted sims only)
##   5. Lossless `$i64` JSON to_dict() / from_dict() exact SHA-256 digest equality across all 12 sims
##      + full transactional rollback on corrupt & partial mid-restore snapshots
##   6. RealmCivicMartialModel snapshot, 12 cards, category/system selection, CVD-safe badges,
##      zero missing UiStrings keys, live action dispatch (standalone & ValleySession), 0 orphans

const HubT := preload("res://world/civic_martial/realm_civic_martial_hub.gd")
const ModelT := preload("res://ui/models/realm_civic_martial_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var civic_martial_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		civic_martial_hub = p_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"civic_martial_action" and civic_martial_hub != null:
			var sys_id := String(args.get("system", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return civic_martial_hub.call(&"execute_action", slot_id, sys_id, act_op, payload)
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
	return String(sd.get("id", "")) != "" \
		and String(sd.get("tone", "")) != "" \
		and String(sd.get("mark", "")) != "" \
		and String(sd.get("word", "")) != ""


func _load_strings_with_fragment() -> UiStrings:
	var s := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var frag_path := OS.get_environment("WAVE9A_STRINGS_JSON").strip_edges()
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
	print("=== test_realm_civic_martial_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy zero-startup proof
	var hub := HubT.new()
	hub.configure(91901, 1440 * 14, 124)
	_ok(HubT.HUB_IDS.size() == 12, "W9A-01 Canonical 12 civic/martial/frontier IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W9A-02 Fresh hub starts 0/12 mounted", str(hub.mounted_ids()))

	var reg0 := hub.register_slot(0, "Alaric Ward", "imperial", 5000, 30001)
	var reg1 := hub.register_slot(1, "Brynja Holt", "hearthfolk", 5000, 30002)
	_ok(bool(reg0.get("ok", false)) and bool(reg1.get("ok", false))
		and hub.has_slot(0) and hub.has_slot(1) and hub.active_slots() == ([0, 1] as Array[int])
		and hub.mounted_ids().is_empty(),
		"W9A-03 register_slot(0) & register_slot(1) succeed and preserve 0/12 laziness")

	var sum_dormant := hub.summary_for_slot(0)
	var adv_dormant := hub.advance_ticks(720)
	var all_null := true
	for hid: String in HubT.HUB_IDS:
		if hub.is_mounted(hid) or hub.get_system(hid) != null:
			all_null = false
	_ok(all_null and hub.mounted_ids().is_empty()
		and int(sum_dormant["total_systems"]) == 12
		and int(sum_dormant["mounted_count"]) == 0
		and (adv_dormant["stepped"] as Array).is_empty(),
		"W9A-04 summary_for_slot(), get_system(), and advance_ticks() preserve 0/12 laziness")

	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_empty := dormant_model.empty_state()
	var dormant_detail := dormant_model.detail_card("archery_militia")
	_ok(hub.mounted_ids().is_empty()
		and dormant_model.panel_id() == "civic_martial"
		and dormant_model.format_id() == "realm-civic-martial-model/1"
		and (dormant_snap["cards"] as Array).size() == 12
		and bool(dormant_empty["is_empty"])
		and _has_cvd(dormant_empty)
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W9A-05 Dormant RealmCivicMartialModel snapshot/empty_state/detail preserve 0/12 laziness")

	# ------------------------------------------------------------------ 2. Verified mutating actions on ALL 12 sims!
	# 1) archery_militia
	var s_arch := hub.ensure_system("archery_militia", 0)
	var arch_shires: Array = s_arch.call(&"list_shire_ids")
	var r_arch := hub.execute_action(0, "archery_militia", &"archery_harvest_and_season_yew", {
		"shire_id": int(arch_shires[0]),
		"wood_grade": "alpine_yew",
		"seasoning_months": 24,
	})
	var m_arch: Dictionary = (hub.summary_for_slot(0)["systems"]["archery_militia"]["metrics"]) as Dictionary
	_ok(bool(r_arch["ok"]) and int(m_arch["staves_count"]) == 1,
		"W9A-06 [1/12] archery_militia -> archery_harvest_and_season_yew mutates live state", str(r_arch))

	# 2) chivalric_order
	var s_chiv := hub.ensure_system("chivalric_order", 0)
	var chiv_cids: Array = s_chiv.call(&"list_commandery_ids")
	var r_chiv1 := hub.execute_action(0, "chivalric_order", &"chivalry_enroll_and_drill", {
		"commandery_id": int(chiv_cids[0]),
		"action": "swear_squirehood",
	})
	var r_chiv2 := hub.execute_action(0, "chivalric_order", &"chivalry_enroll_and_drill", {
		"commandery_id": int(chiv_cids[0]),
		"action": "quintain_drill",
	})
	var m_chiv: Dictionary = (hub.summary_for_slot(0)["systems"]["chivalric_order"]["metrics"]) as Dictionary
	_ok(bool(r_chiv1["ok"]) and bool(r_chiv2["ok"])
		and String(m_chiv["rank_token"]) == "squire"
		and int(m_chiv["drills_completed"]) == 1,
		"W9A-07 [2/12] chivalric_order -> chivalry_enroll_and_drill mutates live state",
		"enr=%s drill=%s" % [str(r_chiv1), str(r_chiv2)])

	# 3) siege_fortification
	var s_fort := hub.ensure_system("siege_fortification", 0)
	var fort_ids: Array = s_fort.call(&"list_fortress_ids")
	var r_fort := hub.execute_action(0, "siege_fortification", &"fort_fortify_curtain", {
		"fortress_id": int(fort_ids[0]),
		"grade_id": "timber_palisade",
		"moat_kind": "dry_ditch",
	})
	var m_fort: Dictionary = (hub.summary_for_slot(0)["systems"]["siege_fortification"]["metrics"]) as Dictionary
	_ok(bool(r_fort["ok"]) and int(m_fort["fortifications_upgraded"]) == 1,
		"W9A-08 [3/12] siege_fortification -> fort_fortify_curtain mutates live state", str(r_fort))

	# 4) grand_tournament
	var s_tour := hub.ensure_system("grand_tournament", 0)
	var vid_lists: int = int(s_tour.call(&"venue_id_for_season", "midsummer_royal_lists"))
	var r_tour := hub.execute_action(0, "grand_tournament", &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists,
		"season_kind": "midsummer_royal_lists",
		"lance_mode": "peace_blunted",
	})
	var m_tour: Dictionary = (hub.summary_for_slot(0)["systems"]["grand_tournament"]["metrics"]) as Dictionary
	_ok(bool(r_tour["ok"]) and int(m_tour["enrolled_venues_count"]) == 1,
		"W9A-09 [4/12] grand_tournament -> tourney_enter_roll_of_arms mutates live state", str(r_tour))

	# 5) cadastral_domesday
	var s_cad := hub.ensure_system("cadastral_domesday", 0)
	var cad_pids: Array = s_cad.call(&"list_parcel_ids")
	var r_cad := hub.execute_action(0, "cadastral_domesday", &"cadastral_survey_parcel", {
		"parcel_id": int(cad_pids[0]),
		"instrument_kind": "groma_iron_chain",
	})
	var m_cad: Dictionary = (hub.summary_for_slot(0)["systems"]["cadastral_domesday"]["metrics"]) as Dictionary
	_ok(bool(r_cad["ok"]) and int(m_cad["surveys_completed"]) == 1,
		"W9A-10 [5/12] cadastral_domesday -> cadastral_survey_parcel mutates live state", str(r_cad))

	# 6) underworld_heist
	var s_und := hub.ensure_system("underworld_heist", 0)
	var und_vids: Array = s_und.call(&"list_vault_ids")
	var r_und := hub.execute_action(0, "underworld_heist", &"underworld_case_vault", {
		"vault_id": int(und_vids[0]),
	})
	var m_und: Dictionary = (hub.summary_for_slot(0)["systems"]["underworld_heist"]["metrics"]) as Dictionary
	_ok(bool(r_und["ok"]) and int(m_und["cased_vaults_count"]) == 1,
		"W9A-11 [6/12] underworld_heist -> underworld_case_vault mutates live state", str(r_und))

	# 7) canal_locks
	var s_can := hub.ensure_system("canal_locks", 0)
	var can_cids: Array = s_can.call(&"list_corridor_ids")
	var r_can := hub.execute_action(0, "canal_locks", &"canal_operate_pound_lock", {
		"corridor_id": int(can_cids[0]),
		"action": "transit_up_equalized",
		"paired_lock_transit": false,
	})
	var m_can: Dictionary = (hub.summary_for_slot(0)["systems"]["canal_locks"]["metrics"]) as Dictionary
	_ok(bool(r_can["ok"]) and int(m_can["lock_transits"]) == 1,
		"W9A-12 [7/12] canal_locks -> canal_operate_pound_lock mutates live state", str(r_can))

	# 8) caravanserai
	var s_car := hub.ensure_system("caravanserai", 0)
	var car_stations: Array = s_car.call(&"list_stations")
	var st_orig_id := int((car_stations[0] as Dictionary)["station_id"])
	var r_car := hub.execute_action(0, "caravanserai", &"caravanserai_trade_silk_bazaar", {
		"station_id": st_orig_id,
		"action": "buy",
		"good_id": "raw_silk_bales",
		"quantity": 2,
	})
	var m_car: Dictionary = (hub.summary_for_slot(0)["systems"]["caravanserai"]["metrics"]) as Dictionary
	_ok(bool(r_car["ok"]) and int(m_car["cargo_units"]) == 2 and int(m_car["command_seq"]) == 1,
		"W9A-13 [8/12] caravanserai -> caravanserai_trade_silk_bazaar mutates live state", str(r_car))

	# 9) wilderness_expedition
	var s_exp := hub.ensure_system("wilderness_expedition", 0)
	var exp_anc: Dictionary = s_exp.call(&"get_theatre_anchor", "alpine_summit_pass") as Dictionary
	var r_exp := hub.execute_action(0, "wilderness_expedition", &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass",
		"expedition_name": "North Ridge Survey",
		"launch_town_id": int(exp_anc["launch_town_id"]),
		"transport_mode": "pack_mules",
	})
	var m_exp: Dictionary = (hub.summary_for_slot(0)["systems"]["wilderness_expedition"]["metrics"]) as Dictionary
	_ok(bool(r_exp["ok"]) and int(m_exp["expeditions_count"]) == 1,
		"W9A-14 [9/12] wilderness_expedition -> exped_charter_expedition mutates live state", str(r_exp))

	# 10) signal_relay
	var s_sig := hub.ensure_system("signal_relay", 0)
	var sig_tids: Array = s_sig.call(&"list_tower_ids")
	var r_sig_prep := hub.execute_action(0, "signal_relay", &"signal_prepare_or_light_beacon", {
		"tower_id": int(sig_tids[0]),
		"action": "prepare_pyre",
		"cover_hood": true,
		"fuel_kind": "resin_tarred_oak",
		"verified_threat": true,
	})
	var r_sig_lit := hub.execute_action(0, "signal_relay", &"signal_prepare_or_light_beacon", {
		"tower_id": int(sig_tids[0]),
		"action": "light_chain",
		"cover_hood": true,
		"fuel_kind": "resin_tarred_oak",
		"verified_threat": true,
	})
	var m_sig: Dictionary = (hub.summary_for_slot(0)["systems"]["signal_relay"]["metrics"]) as Dictionary
	_ok(bool(r_sig_prep["ok"]) and bool(r_sig_lit["ok"]) and int(m_sig["beacons_lit"]) == 1,
		"W9A-15 [10/12] signal_relay -> signal_prepare_or_light_beacon mutates live state",
		"prep=%s lit=%s" % [str(r_sig_prep), str(r_sig_lit)])

	# 11) stone_bridge
	var s_brg := hub.ensure_system("stone_bridge", 0)
	var brg_ids: Array = s_brg.call(&"list_bridge_ids")
	var r_brg := hub.execute_action(0, "stone_bridge", &"bridge_sink_cofferdam_pier", {
		"bridge_id": int(brg_ids[0]),
		"cofferdam_pumped": true,
		"mortar_kind": "hydraulic_pozzolana",
		"oak_piles": 16,
	})
	var m_brg: Dictionary = (hub.summary_for_slot(0)["systems"]["stone_bridge"]["metrics"]) as Dictionary
	_ok(bool(r_brg["ok"]) and int(m_brg["cofferdams_cured"]) == 1,
		"W9A-16 [11/12] stone_bridge -> bridge_sink_cofferdam_pier mutates live state", str(r_brg))

	# 12) shipwreck_salvage
	var s_slv := hub.ensure_system("shipwreck_salvage", 0)
	var w_cog := int(s_slv.call(&"get_wreck_id_by_archetype", "hanseatic_spice_cog"))
	var cog_d: Dictionary = s_slv.call(&"get_wreck", w_cog) as Dictionary
	var r_slv := hub.execute_action(0, "shipwreck_salvage", &"salvage_chart_wreck", {
		"wreck_id": w_cog,
		"grid_x": int(cog_d["grid_x"]),
		"grid_z": int(cog_d["grid_z"]),
	})
	var m_slv: Dictionary = (hub.summary_for_slot(0)["systems"]["shipwreck_salvage"]["metrics"]) as Dictionary
	_ok(bool(r_slv["ok"]) and int(m_slv["charted_wrecks_count"]) == 1,
		"W9A-17 [12/12] shipwreck_salvage -> salvage_chart_wreck mutates live state", str(r_slv))

	# Verify all 12 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.HUB_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 12 and m_ids == expected_sorted,
		"W9A-18 All 12 systems mounted and mounted_ids() strictly sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot isolation (slot 0 vs slot 1)
	var s0_before := hub.summary_for_slot(0)["systems"] as Dictionary
	var s0_arch_staves := int((s0_before["archery_militia"]["metrics"] as Dictionary)["staves_count"])
	var s0_arch_funds := int((s0_before["archery_militia"]["metrics"] as Dictionary)["funds_cp"])
	var s0_und_cased := int((s0_before["underworld_heist"]["metrics"] as Dictionary)["cased_vaults_count"])
	var s0_car_cargo := int((s0_before["caravanserai"]["metrics"] as Dictionary)["cargo_units"])
	var s0_exp_cnt := int((s0_before["wilderness_expedition"]["metrics"] as Dictionary)["expeditions_count"])
	var s0_slv_chart := int((s0_before["shipwreck_salvage"]["metrics"] as Dictionary)["charted_wrecks_count"])

	var r1_arch := hub.execute_action(1, "archery_militia", &"archery_harvest_and_season_yew", {
		"shire_id": int(arch_shires[1]) if arch_shires.size() > 1 else int(arch_shires[0]),
		"wood_grade": "alpine_yew",
		"seasoning_months": 24,
	})
	var r1_chiv := hub.execute_action(1, "chivalric_order", &"chivalry_enroll_and_drill", {
		"commandery_id": int(chiv_cids[1]) if chiv_cids.size() > 1 else int(chiv_cids[0]),
		"action": "swear_squirehood",
	})
	var r1_und := hub.execute_action(1, "underworld_heist", &"underworld_case_vault", {
		"vault_id": int(und_vids[1]) if und_vids.size() > 1 else int(und_vids[0]),
	})
	var r1_car := hub.execute_action(1, "caravanserai", &"caravanserai_trade_silk_bazaar", {
		"station_id": st_orig_id,
		"action": "buy",
		"good_id": "cobalt_lapis_lazuli",
		"quantity": 1,
	})
	var r1_exp := hub.execute_action(1, "wilderness_expedition", &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass",
		"expedition_name": "South Pass Column",
		"launch_town_id": int(exp_anc["launch_town_id"]),
		"transport_mode": "pack_mules",
	})
	var w_ids_all: Array = s_slv.call(&"list_wreck_ids")
	var w_other_id := int(w_ids_all[1]) if int(w_ids_all[0]) == w_cog else int(w_ids_all[0])
	var w_other_d: Dictionary = s_slv.call(&"get_wreck", w_other_id) as Dictionary
	var r1_slv := hub.execute_action(1, "shipwreck_salvage", &"salvage_chart_wreck", {
		"wreck_id": w_other_id,
		"grid_x": int(w_other_d["grid_x"]),
		"grid_z": int(w_other_d["grid_z"]),
	})
	_ok(bool(r1_arch["ok"]) and bool(r1_chiv["ok"]) and bool(r1_und["ok"])
		and bool(r1_car["ok"]) and bool(r1_exp["ok"]) and bool(r1_slv["ok"]),
		"W9A-19 Slot 1 independent actions succeed across 6 systems")

	var s0_after := hub.summary_for_slot(0)["systems"] as Dictionary
	var s1_after := hub.summary_for_slot(1)["systems"] as Dictionary
	_ok(int((s0_after["archery_militia"]["metrics"] as Dictionary)["staves_count"]) == s0_arch_staves
		and int((s0_after["archery_militia"]["metrics"] as Dictionary)["funds_cp"]) == s0_arch_funds
		and int((s0_after["underworld_heist"]["metrics"] as Dictionary)["cased_vaults_count"]) == s0_und_cased
		and int((s0_after["caravanserai"]["metrics"] as Dictionary)["cargo_units"]) == s0_car_cargo
		and int((s0_after["wilderness_expedition"]["metrics"] as Dictionary)["expeditions_count"]) == s0_exp_cnt
		and int((s0_after["shipwreck_salvage"]["metrics"] as Dictionary)["charted_wrecks_count"]) == s0_slv_chart
		and int((s1_after["caravanserai"]["metrics"] as Dictionary)["cargo_units"]) == 1
		and int((s1_after["siege_fortification"]["metrics"] as Dictionary)["fortifications_upgraded"]) == 0
		and int((s1_after["cadastral_domesday"]["metrics"] as Dictionary)["surveys_completed"]) == 0
		and int((s1_after["stone_bridge"]["metrics"] as Dictionary)["cofferdams_cured"]) == 0
		and int((s1_after["signal_relay"]["metrics"] as Dictionary)["beacons_lit"]) == 0
		and int((s1_after["grand_tournament"]["metrics"] as Dictionary)["enrolled_venues_count"]) == 0,
		"W9A-20 Strict 2-slot isolation verified (zero state bleed between slot 0 and slot 1)")

	# ------------------------------------------------------------------ 4. Time progression (advance_ticks)
	var tick_before := hub.current_tick
	var decay_before := int((s_slv.call(&"get_wreck", w_cog) as Dictionary)["hull_decay_days_remaining"])
	var adv3 := hub.advance_ticks(HubT.TICKS_PER_DAY * 3)
	var decay_after := int((s_slv.call(&"get_wreck", w_cog) as Dictionary)["hull_decay_days_remaining"])
	_ok(int(adv3["delta_ticks"]) == HubT.TICKS_PER_DAY * 3
		and int(adv3["day_delta"]) == 3
		and hub.current_tick == tick_before + HubT.TICKS_PER_DAY * 3
		and (adv3["stepped"] as Array).size() == 12
		and decay_after == maxi(0, decay_before - 3),
		"W9A-21 advance_ticks(3 days) steps all 12 mounted sims & advances shipwreck hull decay",
		"decay %d->%d" % [decay_before, decay_after])

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.checksum_sha256()
	var per_sim_hashes := {}
	for hid: String in HubT.HUB_IDS:
		per_sim_hashes[hid] = String(hub.get_system(hid).call(&"state_hash"))

	_ok(String(snap["format"]) == HubT.SCHEMA_FORMAT
		and int(snap["schema_version"]) == HubT.SCHEMA_VERSION
		and snap.has("civic_martial")
		and (snap["civic_martial"] as Dictionary).size() == 12
		and hash_before.length() == 64,
		"W9A-22 to_dict() emits canonical schema with all 12 serialized systems and 64-hex SHA-256")

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_enc.get("ok", false)) and bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W9A-23 Lossless canonical JSON ($i64) round-trip encodes and parses cleanly")

	# Corrupt payload rollback checks
	var r_bad_type := hub.from_dict("corrupt_payload")
	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 99
	var r_bad_ver := hub.from_dict(bad_ver)
	var bad_chk := snap.duplicate(true)
	bad_chk["current_tick"] = int(bad_chk["current_tick"]) + 1
	var r_bad_chk := hub.from_dict(bad_chk)
	_ok(not bool(r_bad_type.get("ok", false)) and String(r_bad_type.get("reason", "")) != ""
		and not bool(r_bad_ver.get("ok", false)) and String(r_bad_ver.get("reason", "")) != ""
		and not bool(r_bad_chk.get("ok", false)) and String(r_bad_chk.get("reason", "")) != ""
		and hub.checksum_sha256() == hash_before,
		"W9A-24 Corrupt type/version/checksum rejected with reason & live state untouched")

	# Mid-restore partial corruption: strip outer checksum so staging imports valid sims and fails mid-batch!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_sims: Dictionary = (partial_bad["civic_martial"] as Dictionary).duplicate(true)
	bad_sims["stone_bridge"] = {"format": "corrupt-format", "schema_version": 1}
	partial_bad["civic_martial"] = bad_sims
	var r_partial := hub.from_dict(partial_bad)
	_ok(not bool(r_partial.get("ok", false))
		and String(r_partial.get("reason", "")).begins_with("sim_import_failed:stone_bridge")
		and hub.checksum_sha256() == hash_before
		and hub.mounted_ids().size() == 12,
		"W9A-25 Partial mid-restore corruption triggers FULL transactional rollback preserving live state",
		str(r_partial))

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(999, 0, 1)
	var r_restored := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if bool(r_restored.get("ok", false)):
		for hid: String in HubT.HUB_IDS:
			if not hub2.is_mounted(hid):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % hid
				break
			var h2 := String(hub2.get_system(hid).call(&"state_hash"))
			if h2 != String(per_sim_hashes[hid]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % hid
				break
	_ok(bool(r_restored.get("ok", false))
		and hub2.mounted_ids() == hub.mounted_ids()
		and hub2.checksum_sha256() == hash_before
		and all_hashes_match,
		"W9A-26 Clean from_dict() restores all 12 systems with bit-exact SHA-256 equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. RealmCivicMartialModel (28th UiPanelModel)
	strings.clear_diagnostics()
	var m0 := ModelT.new(hub2, 0, strings)
	var m1 := ModelT.new(hub2, 1, strings)

	var stats0 := m0.summary_stats()
	var stats1 := m1.summary_stats()
	var sum0 := m0.summary_card()
	var sum1 := m1.summary_card()
	var cards0 := m0.cards()
	var cards1 := m1.cards()
	var snap0 := m0.snapshot()
	var empty0 := m0.empty_state()

	_ok(_has_cvd(sum0) and _has_cvd(sum1)
		and int(stats0["total_systems"]) == 12
		and int(stats0["mounted_count"]) == 12
		and int(stats0["active_engagements"]) == 12
		and int(stats1["active_engagements"]) == 6
		and not bool(empty0["is_empty"]),
		"W9A-27 RealmCivicMartialModel summary_stats() reflects exact per-slot engagement counts",
		"s0=%d s1=%d" % [int(stats0["active_engagements"]), int(stats1["active_engagements"])])

	var all_cards_valid := cards0.size() == 12 and cards1.size() == 12
	var all_details_valid := true
	var detail_cards_check: Array[Dictionary] = []
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var sid := String(c0.get("system_id", ""))
		if not _has_cvd(c0) or String(c0.get("title", "")) == "" or (c0.get("actions", []) as Array).is_empty():
			all_cards_valid = false
		var d0 := m0.detail_card(sid)
		detail_cards_check.append(d0)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).is_empty():
			all_details_valid = false

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and String(snap0.get("panel_id", "")) == ModelT.PANEL_ID
		and int(snap0.get("slot", -1)) == 0,
		"W9A-28 All 12 cards(), detail_card(), and snapshot() carry CVD badges & localized copy")

	# Category filtering & system selection
	var cat_m := m0.select_category("martial")
	var cat_c := m0.select_category("civic")
	var cat_f := m0.select_category("frontier")
	var cat_bad := m0.select_category("bogus_division")
	var cat_all := m0.select_category("all")
	var sel_ok := m0.select_system("chivalric_order")
	var sel_bad := m0.select_system("nonexistent_system")
	_ok(bool(cat_m["ok"]) and (cat_m["cards"] as Array).size() == 4
		and bool(cat_c["ok"]) and (cat_c["cards"] as Array).size() == 4
		and bool(cat_f["ok"]) and (cat_f["cards"] as Array).size() == 4
		and not bool(cat_bad["ok"])
		and bool(cat_all["ok"]) and (cat_all["cards"] as Array).size() == 12
		and bool(sel_ok["ok"]) and String(sel_ok["system_id"]) == "chivalric_order"
		and not bool(sel_bad["ok"]),
		"W9A-29 select_category() (4/4/4/12) and select_system() validate & filter cleanly")

	# Standalone model perform_action()
	var s2_cad := hub2.get_system("cadastral_domesday")
	var cad_pids2: Array = s2_cad.call(&"list_parcel_ids")
	var act_res := m1.perform_action("cadastral_domesday", &"cadastral_survey_parcel", {
		"parcel_id": int(cad_pids2[1]) if cad_pids2.size() > 1 else int(cad_pids2[0]),
		"instrument_kind": "groma_iron_chain",
	})
	_ok(bool(act_res.get("ok", false))
		and String(act_res.get("message", "")) != ""
		and not String(act_res.get("message", "")).begins_with("panel.civic_martial."),
		"W9A-30 RealmCivicMartialModel.perform_action() mutates state in standalone hub mode", str(act_res))

	# ValleySession duck-typed perform_action() (routes via submit_sim_command &"civic_martial_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 1, strings)
	var sess_res := m_sess.perform_action("stone_bridge", &"bridge_sink_cofferdam_pier", {
		"bridge_id": int(brg_ids[1]) if brg_ids.size() > 1 else int(brg_ids[0]),
		"cofferdam_pumped": true,
		"mortar_kind": "hydraulic_pozzolana",
		"oak_piles": 16,
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "civic_martial_action",
		"W9A-31 RealmCivicMartialModel.perform_action() routes via submit_sim_command(&'civic_martial_action')",
		str(mock_sess.calls))

	# Null-session offline graceful model check
	var null_model := ModelT.new(null, 0, strings)
	var null_empty := null_model.empty_state()
	var null_act := null_model.perform_action("archery_militia", &"archery_harvest_and_season_yew", {})
	_ok(bool(null_empty["is_empty"]) and _has_cvd(null_empty) and not bool(null_act["ok"]),
		"W9A-32 Null-session model returns CVD-safe offline empty_state() and rejects actions safely")

	# Zero missing string keys, zero placeholder lint issues, zero unrendered tokens, zero raw panel.civic_martial.*!
	var missing_keys := strings.get_missing_keys()
	var lint_issues := strings.get_lint_issues()
	var bad_text_detail := ""
	var unk_detail := m0.detail_card("nonexistent_system")
	var check_cards: Array = [sum0, sum1, empty0, null_empty, unk_detail] + cards0 + cards1 + detail_cards_check
	for c_check_v in check_cards:
		var c_check: Dictionary = c_check_v as Dictionary
		var title_s := String(c_check.get("title", ""))
		if title_s.begins_with("panel.civic_martial.") or title_s.find("[missing:") >= 0 or title_s.find("{") >= 0:
			bad_text_detail = "title:%s" % title_s
			break
		var st_word := String((c_check.get("status", {}) as Dictionary).get("word", ""))
		if st_word.begins_with("panel.civic_martial.") or st_word.find("[missing:") >= 0 or st_word.find("{") >= 0:
			bad_text_detail = "badge:%s" % st_word
			break
		for ln in (c_check.get("lines", []) as Array):
			var lns := String(ln)
			if lns.begins_with("panel.civic_martial.") or lns.find("[missing:") >= 0 or lns.find("{") >= 0:
				bad_text_detail = "line:%s" % lns
				break
		if bad_text_detail != "":
			break
	_ok(missing_keys.is_empty() and lint_issues.is_empty() and bad_text_detail == "",
		"W9A-33 Zero missing UiStrings keys, zero lint issues, zero raw/unrendered tokens",
		"missing=%s lint=%s bad=%s" % [str(missing_keys), str(lint_issues), bad_text_detail])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.civic_martial_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W9A-34 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
