extends SceneTree
## Headless verification of Wave 10A:
##   - RealmAgrarianHub (9 lazy standalone M12 rural estate, harvest & agricultural works sims)
##   - RealmAgrarianModel (30th headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy zero-startup cost (0/9 mounted after configure, register_slot,
##      summary_for_slot, advance_ticks, and dormant RealmAgrarianModel reads)
##   2. Real, verified mutating CommandOps action (ok == true) on EVERY SINGLE ONE of all 9 sims
##      with real domain state delta confirmed via summary_for_slot()
##   3. Strict 2-player multiplayer isolation (slot 0 vs slot 1) + cross-slot ownership negative controls
##   4. Deterministic advance_ticks() across mounted sims
##   5. Lossless `$i64` JSON to_dict() / from_dict() round-trip SHA-256 equality + transactional rollback
##      on corrupt and partial mid-restore snapshots
##   6. Full RealmAgrarianModel snapshot, 9 cards, category/agrarian selection, summary_stats, empty_state,
##      CVD-safe badges, zero raw missing keys, and live perform_action() dispatch (hub + session)
##   7. Clean teardown with 0 leaked orphan nodes

const HubT := preload("res://world/agrarian/realm_agrarian_hub.gd")
const ModelT := preload("res://ui/models/realm_agrarian_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var agrarian_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		agrarian_hub = p_hub

	func ensure_agrarian_hub(_slot_id: int = 0) -> Object:
		return agrarian_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"agrarian_action" and agrarian_hub != null:
			var aid := String(args.get("agrarian", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return agrarian_hub.call(&"execute_action", slot_id, aid, act_op, payload)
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


func _is_clean_text(text: String) -> bool:
	if text == "":
		return false
	if text.begins_with("panel.agrarian."):
		return false
	if text.find("[missing:") >= 0 or text.find("{") >= 0 or text.find("}") >= 0:
		return false
	return true


func _load_strings_with_fragment() -> UiStrings:
	var s := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var frag_path := OS.get_environment("WAVE10A_STRINGS_JSON").strip_edges()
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
	print("=== test_realm_agrarian_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy zero-startup cost proof
	var hub := HubT.new()
	hub.configure(100201, 1440 * 14, 124)
	_ok(HubT.AGRARIAN_IDS.size() == 9, "W10A-01 Canonical 9 agrarian sim IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W10A-02 Fresh configured hub starts 0/9 mounted", str(hub.mounted_ids()))

	var all_unmounted := true
	var all_verbs_three := true
	for aid: String in HubT.AGRARIAN_IDS:
		if hub.is_mounted(aid) or hub.get_agrarian(aid) != null:
			all_unmounted = false
		if HubT.verbs_for(aid).size() != 3:
			all_verbs_three = false
	_ok(all_unmounted and all_verbs_three, "W10A-03 All 9 agrarian sims unmounted & each exposes 3 registered CommandOps verbs")

	var reg0 := hub.register_slot(0, "Alden Briar", "hearthfolk", 6000, 40001)
	var reg1 := hub.register_slot(1, "Elinor Fen", "imperial", 6000, 40002)
	_ok(bool(reg0["ok"]) and bool(reg1["ok"])
		and hub.has_slot(0) and hub.has_slot(1)
		and hub.active_slots() == ([0, 1] as Array[int])
		and hub.slot_coin_cp(0) == 6000
		and hub.mounted_ids().is_empty(),
		"W10A-04 register_slot(0) & register_slot(1) preserve strict 0/9 lazy mount")

	var init_sum := hub.summary_for_slot(0)
	var init_adv := hub.advance_ticks(720)
	_ok((init_sum["items"] as Array).size() == 9
		and int(init_sum["mounted_count"]) == 0
		and (init_adv["stepped"] as Array).is_empty()
		and hub.mounted_ids().is_empty(),
		"W10A-05 summary_for_slot() & advance_ticks() never force mount of unmounted sims")

	# Dormant RealmAgrarianModel reads must also preserve 0/9 laziness!
	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_empty := dormant_model.empty_state()
	var dormant_detail := dormant_model.detail_card("forestry_glassworks")
	_ok(hub.mounted_ids().is_empty()
		and dormant_model.panel_id() == "agrarian"
		and dormant_model.format_id() == "realm-agrarian-model/1"
		and _has_cvd(dormant_snap["summary"])
		and (dormant_snap["cards"] as Array).size() == 9
		and bool(dormant_empty.get("visible", false))
		and String(dormant_empty.get("reason", "")) == "dormant"
		and _has_cvd(dormant_empty)
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W10A-06 Dormant RealmAgrarianModel snapshot, empty_state & detail_card preserve 0/9 laziness")

	# Null-session empty_state negative check
	var null_model := ModelT.new(null, 0, strings)
	var null_empty := null_model.empty_state()
	var null_act := null_model.perform_action("forestry_glassworks", &"forestry_charter_compartment", {})
	_ok(bool(null_empty.get("visible", false))
		and String(null_empty.get("reason", "")) == "unavailable"
		and _has_cvd(null_empty)
		and not bool(null_act.get("ok", true)),
		"W10A-07 Null-bound RealmAgrarianModel safely reports unavailable empty_state & rejects actions")

	# ------------------------------------------------------------------ 2. Execute 1 real mutating action on ALL 9 sims!
	# 1) forestry_glassworks
	var s_for := hub.ensure_agrarian("forestry_glassworks", 0)
	var for_cids: Array = s_for.call(&"list_compartment_ids")
	var for_cid := int(for_cids[0])
	var r_for := hub.execute_action(0, "forestry_glassworks", &"forestry_charter_compartment", {
		"compartment_id": for_cid,
	})
	var m_for: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["forestry_glassworks"]["metrics"]
	_ok(bool(r_for["ok"]) and int(m_for["permits_count"]) == 1,
		"W10A-08 [1/9] forestry_glassworks -> forestry_charter_compartment mutates live state", str(r_for))

	# 2) hydropower_mills
	var r_mil := hub.execute_action(0, "hydropower_mills", &"mills_construct_facility", {
		"settlement_index": 0,
		"facility_kind": "gristmill",
		"river_mile": 12,
	})
	var m_mil: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["hydropower_mills"]["metrics"]
	var mill_fid_0 := int((r_mil["result"] as Dictionary).get("facility_id", 0))
	_ok(bool(r_mil["ok"]) and int(m_mil["facilities_count"]) == 1 and mill_fid_0 != 0,
		"W10A-09 [2/9] hydropower_mills -> mills_construct_facility mutates live state", str(r_mil))

	# 3) polder_dyke
	var s_pol := hub.ensure_agrarian("polder_dyke", 0)
	var pol_ids: Array = s_pol.call(&"list_polder_ids")
	var pol_id := int(pol_ids[0])
	var r_pol := hub.execute_action(0, "polder_dyke", &"polder_build_sea_dyke", {
		"polder_id": pol_id,
		"dyke_grade": "armored_clay_fascine",
		"install_tidal_sluice": true,
	})
	var m_pol: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["polder_dyke"]["metrics"]
	_ok(bool(r_pol["ok"]) and int(m_pol["dykes_built"]) == 1,
		"W10A-10 [3/9] polder_dyke -> polder_build_sea_dyke mutates live state", str(r_pol))

	# 4) saltworks_fishery
	var s_sal := hub.ensure_agrarian("saltworks_fishery", 0)
	var sal_sids: Array = s_sal.call(&"list_site_ids")
	var sal_sid := int(sal_sids[0])
	var r_sal := hub.execute_action(0, "saltworks_fishery", &"saltworks_harvest_salt", {
		"site_id": sal_sid,
		"method": "solar_pan",
		"brine_vats": 6,
		"run_live_matter": false,
	})
	var m_sal: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["saltworks_fishery"]["metrics"]
	_ok(bool(r_sal["ok"]) and int(m_sal["salt_stock"]) > 0,
		"W10A-11 [4/9] saltworks_fishery -> saltworks_harvest_salt mutates live state", str(r_sal))

	# 5) viticulture
	var s_vit := hub.ensure_agrarian("viticulture", 0)
	var vit_aids: Array = s_vit.call(&"list_appellation_ids")
	var vit_aid := int(vit_aids[0])
	var r_vit := hub.execute_action(0, "viticulture", &"viticulture_harvest_vintage", {
		"appellation_id": vit_aid,
		"harvest_style": "standard_harvest",
		"vine_acres": 4,
	})
	var m_vit: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["viticulture"]["metrics"]
	_ok(bool(r_vit["ok"]) and int(m_vit["harvests_count"]) == 1,
		"W10A-12 [5/9] viticulture -> viticulture_harvest_vintage mutates live state", str(r_vit))

	# 6) distillery_aquavitae
	var s_dis := hub.ensure_agrarian("distillery_aquavitae", 0)
	var dis_dids: Array = s_dis.call(&"list_distillery_ids")
	var dis_did := int(dis_dids[0])
	var r_dis := hub.execute_action(0, "distillery_aquavitae", &"distill_kiln_peat_malt", {
		"distillery_id": dis_did,
		"barley_bushels": 40,
		"peat_cured_in_ricks": true,
		"peat_intensity_bp": 8200,
	})
	var m_dis: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["distillery_aquavitae"]["metrics"]
	var malt_id_0 := int((r_dis["result"] as Dictionary).get("malt_batch_id", 0))
	_ok(bool(r_dis["ok"]) and int(m_dis["malt_batches"]) == 1 and malt_id_0 != 0,
		"W10A-13 [6/9] distillery_aquavitae -> distill_kiln_peat_malt mutates live state", str(r_dis))

	# 7) royal_apiary
	var s_api := hub.ensure_agrarian("royal_apiary", 0)
	var api_ids: Array = s_api.call(&"list_apiary_ids")
	var api_id := int(api_ids[0])
	var r_api := hub.execute_action(0, "royal_apiary", &"apiary_tend_or_smoke_skep", {
		"apiary_id": api_id,
		"smoker_temp_dc": 1450,
		"smoker_mode": "gentle_herb",
		"comb_frames": 8,
	})
	var m_api: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["royal_apiary"]["metrics"]
	_ok(bool(r_api["ok"]) and int(m_api["harvests_count"]) == 1,
		"W10A-14 [7/9] royal_apiary -> apiary_tend_or_smoke_skep mutates live state", str(r_api))

	# 8) botanical_orangery
	var s_org := hub.ensure_agrarian("botanical_orangery", 0)
	var org_ids: Array = s_org.call(&"list_orangery_ids")
	var org_id := int(org_ids[0])
	var r_org := hub.execute_action(0, "botanical_orangery", &"orangery_graft_citrus_scion", {
		"orangery_id": org_id,
		"scion_cultivar": "seville_bitter_orange",
		"rootstock_kind": "hardy_trifoliate",
		"use_herbal_balm": true,
	})
	var m_org: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["botanical_orangery"]["metrics"]
	_ok(bool(r_org["ok"]) and int(m_org["grafts_taken"]) == 1,
		"W10A-15 [8/9] botanical_orangery -> orangery_graft_citrus_scion mutates live state", str(r_org))

	# 9) royal_icehouse
	var s_ice := hub.ensure_agrarian("royal_icehouse", 0)
	var ice_sids: Array = s_ice.call(&"list_site_ids")
	var ice_sid := int(ice_sids[0])
	var r_ice := hub.execute_action(0, "royal_icehouse", &"icehouse_saw_winter_ice", {
		"site_id": ice_sid,
		"water_source": "upstream_spring_lake",
		"sled_count": 4,
		"ice_depth_cm": 22,
	})
	var m_ice: Dictionary = (hub.summary_for_slot(0)["agrarian"] as Dictionary)["royal_icehouse"]["metrics"]
	_ok(bool(r_ice["ok"]) and int(m_ice["ice_lots"]) == 1 and int(m_ice["winter_blocks"]) > 0,
		"W10A-16 [9/9] royal_icehouse -> icehouse_saw_winter_ice mutates live state", str(r_ice))

	# Verify all 9 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.AGRARIAN_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 9 and m_ids == expected_sorted,
		"W10A-17 All 9 agrarian sims mounted and mounted_ids() sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot multiplayer isolation (slot 0 vs slot 1)
	var sum0_before := hub.summary_for_slot(0)["agrarian"] as Dictionary
	var s0_for_before: Dictionary = (sum0_before["forestry_glassworks"] as Dictionary)["metrics"]
	var s0_mil_before: Dictionary = (sum0_before["hydropower_mills"] as Dictionary)["metrics"]
	var s0_vit_before: Dictionary = (sum0_before["viticulture"] as Dictionary)["metrics"]
	var s0_dis_before: Dictionary = (sum0_before["distillery_aquavitae"] as Dictionary)["metrics"]

	var for_cid_1 := int(for_cids[1]) if for_cids.size() > 1 else for_cid
	var r1_for := hub.execute_action(1, "forestry_glassworks", &"forestry_charter_compartment", {
		"compartment_id": for_cid_1,
	})
	var r1_mil := hub.execute_action(1, "hydropower_mills", &"mills_construct_facility", {
		"settlement_index": 1,
		"facility_kind": "post_windmill",
		"river_mile": 20,
	})
	var r1_vit := hub.execute_action(1, "viticulture", &"viticulture_harvest_vintage", {
		"appellation_id": vit_aid,
		"harvest_style": "standard_harvest",
		"vine_acres": 3,
	})
	var r1_dis := hub.execute_action(1, "distillery_aquavitae", &"distill_kiln_peat_malt", {
		"distillery_id": dis_did,
		"barley_bushels": 30,
		"peat_cured_in_ricks": true,
		"peat_intensity_bp": 7800,
	})
	_ok(bool(r1_for["ok"]) and bool(r1_mil["ok"]) and bool(r1_vit["ok"]) and bool(r1_dis["ok"]),
		"W10A-18 Slot 1 independent agrarian actions succeed across 4 sims")

	var sum0_after := hub.summary_for_slot(0)["agrarian"] as Dictionary
	var sum1_after := hub.summary_for_slot(1)["agrarian"] as Dictionary
	var s0_for_after: Dictionary = (sum0_after["forestry_glassworks"] as Dictionary)["metrics"]
	var s0_mil_after: Dictionary = (sum0_after["hydropower_mills"] as Dictionary)["metrics"]
	var s0_vit_after: Dictionary = (sum0_after["viticulture"] as Dictionary)["metrics"]
	var s0_dis_after: Dictionary = (sum0_after["distillery_aquavitae"] as Dictionary)["metrics"]
	var s1_pol: Dictionary = (sum1_after["polder_dyke"] as Dictionary)["metrics"]
	var s1_sal: Dictionary = (sum1_after["saltworks_fishery"] as Dictionary)["metrics"]
	var s1_api: Dictionary = (sum1_after["royal_apiary"] as Dictionary)["metrics"]
	var s1_org: Dictionary = (sum1_after["botanical_orangery"] as Dictionary)["metrics"]
	var s1_ice: Dictionary = (sum1_after["royal_icehouse"] as Dictionary)["metrics"]

	_ok(int(s0_for_after["funds_cp"]) == int(s0_for_before["funds_cp"])
		and int(s0_for_after["permits_count"]) == int(s0_for_before["permits_count"])
		and int(s0_mil_after["funds_cp"]) == int(s0_mil_before["funds_cp"])
		and int(s0_mil_after["facilities_count"]) == int(s0_mil_before["facilities_count"])
		and int(s0_vit_after["harvests_count"]) == int(s0_vit_before["harvests_count"])
		and int(s0_dis_after["malt_batches"]) == int(s0_dis_before["malt_batches"])
		and int(s1_pol["dykes_built"]) == 0
		and int(s1_sal["salt_stock"]) == 0
		and int(s1_api["harvests_count"]) == 0
		and int(s1_org["grafts_taken"]) == 0
		and int(s1_ice["ice_lots"]) == 0,
		"W10A-19 Strict 2-slot multiplayer isolation verified (zero state bleed between slot 0 and slot 1)")

	# Negative control: slot 1 cannot operate slot 0's gristmill or distill slot 0's malt batch!
	var r1_hijack_mil := hub.execute_action(1, "hydropower_mills", &"mills_operate_shift", {
		"facility_id": mill_fid_0,
		"batch_kind": "fine_bolted_flour",
		"input_units": 4,
		"run_live_matter": false,
	})
	var r1_hijack_dis := hub.execute_action(1, "distillery_aquavitae", &"distill_run_copper_still", {
		"malt_batch_id": malt_id_0,
		"still_temp_dc": 790,
		"cut_mode": "hearts_cut",
		"worm_tub_cooled": true,
		"run_live_matter": false,
	})
	_ok(not bool(r1_hijack_mil["ok"]) and String(r1_hijack_mil["error"]) != ""
		and not bool(r1_hijack_dis["ok"]) and String(r1_hijack_dis["error"]) != "",
		"W10A-20 Slot 1 rejected when attempting to mutate Slot 0's owned mill or malt batch")

	# ------------------------------------------------------------------ 4. Time progression (advance_ticks)
	var tick_before := hub.current_tick
	var adv_res := hub.advance_ticks(1440)
	var stepped_list: Array = adv_res.get("stepped", [])
	var all_ticks_synced := true
	for aid: String in HubT.AGRARIAN_IDS:
		var sim_obj := hub.get_agrarian(aid)
		if sim_obj == null or int(sim_obj.get(&"current_tick")) != hub.current_tick:
			all_ticks_synced = false
	_ok(int(adv_res.get("delta_ticks", 0)) == 1440
		and hub.current_tick == tick_before + 1440
		and stepped_list.size() == 9
		and all_ticks_synced,
		"W10A-21 advance_ticks(1440) advances all 9 mounted sims deterministically", str(adv_res))

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.checksum_sha256()
	var per_sim_hashes := {}
	for aid: String in HubT.AGRARIAN_IDS:
		var sim_obj := hub.get_agrarian(aid)
		per_sim_hashes[aid] = String(sim_obj.call(&"state_hash"))

	_ok(String(snap.get("format", "")) == HubT.SCHEMA_FORMAT
		and int(snap.get("schema_version", 0)) == HubT.SCHEMA_VERSION
		and snap.has("world_seed") and snap.has("current_tick") and snap.has("current_year")
		and snap.has("slot_profiles") and snap.has("agrarian")
		and String(snap.get("checksum_sha256", "")) == hash_before,
		"W10A-22 to_dict() emits canonical schema fields ('agrarian') and matching SHA-256 digest")

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	_ok(bool(json_enc.get("ok", false)), "W10A-23 Hub to_dict() encodes cleanly with lossless canonical JSON ($i64)")
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W10A-24 Lossless canonical JSON parses back into Dictionary")

	# Corrupt payload rollback tests (must return {ok: false, reason: ...} AND preserve live state!)
	var bad_nondict := hub.from_dict("corrupt_payload")
	_ok(not bool(bad_nondict.get("ok", true)) and String(bad_nondict.get("reason", "")) != "",
		"W10A-25a from_dict(non-dict) fails safely with reason")

	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 999
	var bad_ver_res := hub.from_dict(bad_ver)
	_ok(not bool(bad_ver_res.get("ok", true)) and String(bad_ver_res.get("reason", "")) != "",
		"W10A-25b from_dict(bad schema_version) fails safely with reason")

	var bad_chk := snap.duplicate(true)
	bad_chk["current_tick"] = int(bad_chk["current_tick"]) + 1
	var bad_chk_res := hub.from_dict(bad_chk)
	_ok(not bool(bad_chk_res.get("ok", true)) and String(bad_chk_res.get("reason", "")) == "checksum_mismatch",
		"W10A-25c from_dict(tampered checksum) fails safely with checksum_mismatch")

	# Mid-restore partial corruption: strip outer checksum so staging runs through valid sims and fails mid-batch!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_agrs: Dictionary = (partial_bad["agrarian"] as Dictionary).duplicate(true)
	bad_agrs["viticulture"] = {"format": "corrupt-agrarian-format", "schema_version": 1}
	partial_bad["agrarian"] = bad_agrs
	var partial_res := hub.from_dict(partial_bad)
	_ok(not bool(partial_res.get("ok", true))
		and String(partial_res.get("reason", "")).begins_with("agrarian_import_failed:viticulture")
		and hub.checksum_sha256() == hash_before
		and hub.mounted_ids().size() == 9,
		"W10A-26 Partial mid-restore corruption triggers FULL transactional rollback preserving live hub state",
		str(partial_res))

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(777, 0, 1)
	var restore_res := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if bool(restore_res.get("ok", false)):
		for aid: String in HubT.AGRARIAN_IDS:
			if not hub2.is_mounted(aid):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % aid
				break
			var h2 := String(hub2.get_agrarian(aid).call(&"state_hash"))
			if h2 != String(per_sim_hashes[aid]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % aid
				break
	_ok(bool(restore_res.get("ok", false))
		and hub2.mounted_ids() == hub.mounted_ids()
		and hub2.checksum_sha256() == hash_before
		and all_hashes_match,
		"W10A-27 Clean from_dict() restores all 9 agrarian sims with bit-exact SHA-256 & per-sim state_hash equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. RealmAgrarianModel (30th Panel Model)
	strings.clear_diagnostics()
	var m0 := ModelT.new(hub2, 0, strings)
	var m1 := ModelT.new(hub2, 1, strings)

	var stats0 := m0.summary_stats()
	var stats1 := m1.summary_stats()
	var empty0 := m0.empty_state()
	var sum_card0 := m0.summary_card()
	var sum_card1 := m1.summary_card()
	var cards0 := m0.cards()
	var cards1 := m1.cards()
	var snap0 := m0.snapshot()

	_ok(_has_cvd(sum_card0) and _has_cvd(sum_card1)
		and not bool(empty0.get("visible", true))
		and int(stats0["total_agrarian"]) == 9
		and int(stats0["mounted_count"]) == 9
		and int(stats0["engaged_count"]) == 9
		and int(stats1["engaged_count"]) == 4,
		"W10A-28 RealmAgrarianModel summary_stats(), summary_card() & empty_state() match per-slot counts",
		"s0=%d s1=%d" % [int(stats0["engaged_count"]), int(stats1["engaged_count"])])

	# Category & agrarian selection filtering
	m0.select_category("land_works")
	var land_cards := m0.cards()
	m0.select_agrarian("forestry_glassworks")
	var filtered_snap := m0.snapshot()
	m0.select_category("all")
	var all_cards_again := m0.cards()
	_ok(land_cards.size() == 3
		and (filtered_snap["cards"] as Array).size() == 3
		and String((filtered_snap["detail"] as Dictionary).get("agrarian_id", "")) == "forestry_glassworks"
		and all_cards_again.size() == 9,
		"W10A-29 select_category() filters cards cleanly (3/9 land_works -> 9/9 all) & select_agrarian() drives detail")

	var all_cards_valid := cards0.size() == 9 and cards1.size() == 9
	var all_details_valid := true
	var detail_cards_check: Array[Dictionary] = []
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var aid := String(c0.get("agrarian_id", ""))
		if not _has_cvd(c0) or not _is_clean_text(String(c0.get("title", ""))) or (c0.get("actions", []) as Array).size() != 3:
			all_cards_valid = false
		var d0 := m0.detail_card(aid)
		detail_cards_check.append(d0)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).size() != 3:
			all_details_valid = false

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("panel_id", "")) == "agrarian"
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and int(snap0.get("slot", -1)) == 0,
		"W10A-30 All 9 cards(), detail_card(), and snapshot() carry CVD badges & clean localized copy")

	var unk_detail := m0.detail_card("nonexistent_agrarian")
	_ok(_has_cvd(unk_detail) and not bool(unk_detail["enabled"]),
		"W10A-31 detail_card() on unknown agrarian work returns disabled CVD-safe card")

	# Live perform_action() in standalone hub mode (slot 1 harvests solar salt in saltworks_fishery)
	var d_res := m1.perform_action("saltworks_fishery", &"saltworks_harvest_salt", {
		"site_id": sal_sid,
		"method": "solar_pan",
		"brine_vats": 4,
		"run_live_matter": false,
	})
	_ok(bool(d_res.get("ok", false)) and _is_clean_text(String(d_res.get("message", ""))),
		"W10A-32 RealmAgrarianModel.perform_action() mutates live state in standalone hub mode", str(d_res))

	# Live perform_action() via duck-typed ValleySession (routes through submit_sim_command &"agrarian_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 0, strings)
	var sess_res := m_sess.perform_action("viticulture", &"viticulture_toast_barrique", {
		"appellation_id": vit_aid,
		"cask_count": 2,
		"toast_mode": "medium_toast",
		"run_live_matter": false,
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "agrarian_action",
		"W10A-33 RealmAgrarianModel.perform_action() routes via submit_sim_command(&'agrarian_action') on session",
		str(mock_sess.calls))

	# Zero missing string keys, zero placeholder lint issues, zero raw panel.agrarian.* keys!
	var missing_keys := strings.get_missing_keys()
	var lint_issues := strings.get_lint_issues()
	var bad_text_found := ""
	var check_cards: Array = [sum_card0, sum_card1, unk_detail]
	check_cards.append_array(cards0)
	check_cards.append_array(cards1)
	check_cards.append_array(detail_cards_check)
	for c_v in check_cards:
		var c_check: Dictionary = c_v as Dictionary
		var ttl := String(c_check.get("title", ""))
		if not _is_clean_text(ttl):
			bad_text_found = "title:" + ttl
			break
		var badge_w := String((c_check.get("status", {}) as Dictionary).get("word", ""))
		if not _is_clean_text(badge_w):
			bad_text_found = "badge:" + badge_w
			break
		for ln in (c_check.get("lines", []) as Array):
			var lns := String(ln)
			if not _is_clean_text(lns):
				bad_text_found = "line:" + lns
				break
		if bad_text_found != "":
			break
	for cat_v in (snap0.get("categories", []) as Array):
		var cat_lbl := String((cat_v as Dictionary).get("label", ""))
		if not _is_clean_text(cat_lbl):
			bad_text_found = "cat:" + cat_lbl
			break
	_ok(missing_keys.is_empty() and lint_issues.is_empty() and bad_text_found == "",
		"W10A-34 Zero missing UiStrings keys, zero placeholder lint issues, zero raw/unrendered tokens",
		"missing=%s lint=%s bad=%s" % [str(missing_keys), str(lint_issues), bad_text_found])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.agrarian_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W10A-35 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
