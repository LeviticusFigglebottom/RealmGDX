extends SceneTree
## Headless verification of Wave 10B:
##   - RealmCourtSpectacleHub (final 9 lazy standalone M12 court luxury, sanctuary, fauna & spectacle sims)
##   - RealmCourtSpectacleModel (31st headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy zero-startup cost (0/9 mounted after configure, register_slot,
##      summary_for_slot, advance_ticks, and dormant RealmCourtSpectacleModel reads)
##   2. Real, verified mutating CommandOps action (ok == true) on EVERY SINGLE ONE of all 9 sims
##      with real domain state delta confirmed via summary_for_slot()
##   3. Strict 2-player multiplayer isolation (slot 0 vs slot 1) + cross-slot ownership negative controls
##   4. Deterministic advance_ticks() across mounted sims
##   5. Lossless `$i64` JSON to_dict() / from_dict() round-trip SHA-256 equality + transactional rollback
##      on corrupt and partial mid-restore snapshots
##   6. Full RealmCourtSpectacleModel snapshot, 9 cards, category/spectacle selection, summary_stats,
##      empty_state, CVD-safe badges, zero raw missing keys, and live perform_action() dispatch (hub + session)
##   7. Clean teardown with 0 leaked orphan nodes

const HubT := preload("res://world/court_spectacle/realm_court_spectacle_hub.gd")
const ModelT := preload("res://ui/models/realm_court_spectacle_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var court_spectacle_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		court_spectacle_hub = p_hub

	func ensure_court_spectacle_hub(_slot_id: int = 0) -> Object:
		return court_spectacle_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"court_spectacle_action" and court_spectacle_hub != null:
			var sid := String(args.get("spectacle", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return court_spectacle_hub.call(&"execute_action", slot_id, sid, act_op, payload)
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
	if text.begins_with("panel.court_spectacle."):
		return false
	if text.find("[missing:") >= 0 or text.find("{") >= 0 or text.find("}") >= 0:
		return false
	return true


func _load_strings_with_fragment() -> UiStrings:
	var s := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var frag_path := OS.get_environment("WAVE10B_STRINGS_JSON").strip_edges()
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
	print("=== test_realm_court_spectacle_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy zero-startup cost proof
	var hub := HubT.new()
	hub.configure(108201, 1440 * 18, 126)
	_ok(HubT.SPECTACLE_IDS.size() == 9, "W10B-01 Canonical 9 court & spectacle IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W10B-02 Fresh configured hub starts 0/9 mounted", str(hub.mounted_ids()))

	var all_unmounted := true
	var all_verbs_three := true
	for sid: String in HubT.SPECTACLE_IDS:
		if hub.is_mounted(sid) or hub.get_spectacle(sid) != null:
			all_unmounted = false
		if HubT.verbs_for(sid).size() != 3:
			all_verbs_three = false
	_ok(all_unmounted and all_verbs_three, "W10B-03 All 9 spectacles unmounted & each exposes 3 registered CommandOps verbs")

	var reg0 := hub.register_slot(0, "Alaric Fenwick", "imperial", 8000, 40001)
	var reg1 := hub.register_slot(1, "Eleanor Vance", "hearthfolk", 8000, 40002)
	_ok(bool(reg0["ok"]) and bool(reg1["ok"])
		and hub.has_slot(0) and hub.has_slot(1)
		and hub.active_slots() == ([0, 1] as Array[int])
		and hub.slot_coin_cp(0) == 8000
		and hub.mounted_ids().is_empty(),
		"W10B-04 register_slot(0) & register_slot(1) preserve strict 0/9 lazy mount")

	var init_sum := hub.summary_for_slot(0)
	var init_adv := hub.advance_ticks(720)
	_ok((init_sum["items"] as Array).size() == 9
		and int(init_sum["mounted_count"]) == 0
		and (init_adv["stepped"] as Array).is_empty()
		and hub.mounted_ids().is_empty(),
		"W10B-05 summary_for_slot() & advance_ticks() never force mount of unmounted sims")

	# Dormant RealmCourtSpectacleModel reads must also preserve 0/9 laziness!
	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_empty := dormant_model.empty_state()
	var dormant_detail := dormant_model.detail_card("royal_banquet")
	_ok(hub.mounted_ids().is_empty()
		and dormant_model.panel_id() == "court_spectacle"
		and dormant_model.format_id() == "realm-court-spectacle-model/1"
		and _has_cvd(dormant_snap["summary"])
		and (dormant_snap["cards"] as Array).size() == 9
		and bool(dormant_empty.get("visible", false))
		and String(dormant_empty.get("reason", "")) == "dormant"
		and _has_cvd(dormant_empty)
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W10B-06 Dormant RealmCourtSpectacleModel snapshot, empty_state & detail_card preserve 0/9 laziness")

	# Null-session empty_state negative check
	var null_model := ModelT.new(null, 0, strings)
	var null_empty := null_model.empty_state()
	var null_act := null_model.perform_action("royal_banquet", &"banquet_source_spicery_and_wine", {})
	_ok(bool(null_empty.get("visible", false))
		and String(null_empty.get("reason", "")) == "unavailable"
		and _has_cvd(null_empty)
		and not bool(null_act.get("ok", true)),
		"W10B-07 Null-bound RealmCourtSpectacleModel safely reports unavailable empty_state & rejects actions")

	# ------------------------------------------------------------------ 2. Execute 1 real mutating action on ALL 9/9 sims!
	# 1) royal_banquet
	var s_banq := hub.ensure_spectacle("royal_banquet", 0)
	var banq_halls: Array = s_banq.call(&"list_hall_ids")
	var banq_hid := int(banq_halls[0])
	var r_banq := hub.execute_action(0, "royal_banquet", &"banquet_source_spicery_and_wine", {
		"hall_id": banq_hid,
		"spice_bundle": 4,
		"wine_casks": 2,
		"game_portions": 6,
		"herring_pies": 6,
	})
	var m_banq: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["royal_banquet"]["metrics"]
	_ok(bool(r_banq["ok"]) and int(m_banq["spicery_lots"]) == 1,
		"W10B-08 [1/9] royal_banquet -> banquet_source_spicery_and_wine mutates live state", str(r_banq))

	# 2) textile_sumptuary
	var s_tex := hub.ensure_spectacle("textile_sumptuary", 0)
	var tex_halls: Array = s_tex.call(&"list_cloth_hall_ids")
	var tex_hid := int(tex_halls[0])
	var r_tex := hub.execute_action(0, "textile_sumptuary", &"textile_harvest_dye_botanical", {
		"hall_id": tex_hid,
		"dye_id": "woad_azure",
		"botanical_units": 6,
	})
	var m_tex: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["textile_sumptuary"]["metrics"]
	_ok(bool(r_tex["ok"]) and int(m_tex["dye_units"]) == 6,
		"W10B-09 [2/9] textile_sumptuary -> textile_harvest_dye_botanical mutates live state", str(r_tex))

	# 3) stables_falconry
	var s_stab := hub.ensure_spectacle("stables_falconry", 0)
	var s0_comps: Array = s_stab.call(&"list_companions_for_slot", 0)
	var sire_id_0 := 0
	var dam_id_0 := 0
	for c_v in s0_comps:
		var cd: Dictionary = c_v as Dictionary
		if String(cd.get("sex", "")) == "male" and sire_id_0 == 0:
			sire_id_0 = int(cd["companion_id"])
		elif String(cd.get("sex", "")) == "female" and dam_id_0 == 0:
			dam_id_0 = int(cd["companion_id"])
	var r_stab := hub.execute_action(0, "stables_falconry", &"stables_breed_companion", {
		"sire_id": sire_id_0,
		"dam_id": dam_id_0,
		"name": "Valenmere Dawn",
	})
	var foal_id_0 := int((r_stab["result"] as Dictionary).get("companion_id", 0))
	var m_stab: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["stables_falconry"]["metrics"]
	_ok(bool(r_stab["ok"]) and int(m_stab["companions_bred"]) == 1 and int(m_stab["companions_count"]) == 3 and foal_id_0 != 0,
		"W10B-10 [3/9] stables_falconry -> stables_breed_companion mutates live state", str(r_stab))

	# 4) amber_coral
	var s_amb := hub.ensure_spectacle("amber_coral", 0)
	var amb_sites: Array = s_amb.call(&"list_site_ids")
	var amb_sid := int(amb_sites[0])
	var r_amb := hub.execute_action(0, "amber_coral", &"amber_dredge_storm_strand", {
		"site_id": amb_sid,
		"dredge_hours": 4,
		"has_strand_patent": true,
	})
	var amber_lot_0 := int((r_amb["result"] as Dictionary).get("lot_id", 0))
	var m_amb: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["amber_coral"]["metrics"]
	_ok(bool(r_amb["ok"]) and int(m_amb["raw_amber"]) > 0 and int(m_amb["lots_count"]) == 1 and amber_lot_0 != 0,
		"W10B-11 [4/9] amber_coral -> amber_dredge_storm_strand mutates live state", str(r_amb))

	# 5) alpine_hospice
	var s_alp := hub.ensure_spectacle("alpine_hospice", 0)
	var alp_passes: Array = s_alp.call(&"list_pass_ids")
	var alp_pid := int(alp_passes[0])
	var r_alp := hub.execute_action(0, "alpine_hospice", &"alpine_dispatch_mule_train", {
		"pass_id": alp_pid,
		"cargo_kind": "italian_silk_bales",
		"packs_count": 4,
		"transport_mode": "pack_mule_train",
	})
	var m_alp: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["alpine_hospice"]["metrics"]
	_ok(bool(r_alp["ok"]) and int(m_alp["trains_completed"]) == 1 and int(m_alp["packs_delivered"]) == 4,
		"W10B-12 [5/9] alpine_hospice -> alpine_dispatch_mule_train mutates live state", str(r_alp))

	# 6) thermal_bathhouse
	var s_bath := hub.ensure_spectacle("thermal_bathhouse", 0)
	var bath_sites: Array = s_bath.call(&"list_site_ids")
	var bath_sid := int(bath_sites[0])
	var r_bath := hub.execute_action(0, "thermal_bathhouse", &"bath_bottle_sulfur_salts", {
		"site_id": bath_sid,
		"bottle_count": 6,
		"mineral_grade": "royal_sulfur_crystal",
	})
	var m_bath: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["thermal_bathhouse"]["metrics"]
	_ok(bool(r_bath["ok"]) and int(m_bath["flasks_bottled"]) == 6,
		"W10B-13 [6/9] thermal_bathhouse -> bath_bottle_sulfur_salts mutates live state", str(r_bath))

	# 7) fauna_ecology
	var s_fau := hub.ensure_spectacle("fauna_ecology", 0)
	var fau_herds: Array = s_fau.call(&"herd_ids")
	var prey_hid := int(fau_herds[0])
	for hid_v in fau_herds:
		var hr: Dictionary = s_fau.call(&"get_herd", int(hid_v)) as Dictionary
		if String(hr.get("role", "")) == "prey":
			prey_hid = int(hid_v)
			break
	var r_fau_tr := hub.execute_action(0, "fauna_ecology", &"fauna_track_herd", {
		"herd_id": prey_hid,
	})
	var r_fau := hub.execute_action(0, "fauna_ecology", &"fauna_hunt_harvest", {
		"herd_id": prey_hid,
		"take_count": 1,
	})
	var m_fau: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["fauna_ecology"]["metrics"]
	_ok(bool(r_fau_tr["ok"]) and bool(r_fau["ok"])
		and int(m_fau["tracked_herds"]) == 1
		and int(m_fau["harvests_completed"]) == 1
		and int(m_fau["meat_harvested"]) > 0,
		"W10B-14 [7/9] fauna_ecology -> fauna_track_herd & fauna_hunt_harvest mutate live state", str(r_fau))

	# 8) royal_menagerie
	var s_men := hub.ensure_spectacle("royal_menagerie", 0)
	var men_parks: Array = s_men.call(&"list_park_ids")
	var men_pid0 := int(men_parks[0])
	var r_men1 := hub.execute_action(0, "royal_menagerie", &"menagerie_charter_park", {
		"park_id": men_pid0,
		"action": "claim_mastery",
	})
	var r_men2 := hub.execute_action(0, "royal_menagerie", &"menagerie_acquire_specimen", {
		"park_id": men_pid0,
		"species_id": "barbary_lion",
		"method": "royal_expedition",
	})
	var m_men: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["royal_menagerie"]["metrics"]
	_ok(bool(r_men1["ok"]) and bool(r_men2["ok"])
		and int(m_men["chartered_parks"]) == 1
		and int(m_men["beasts_count"]) == 1,
		"W10B-15 [8/9] royal_menagerie -> menagerie_charter_park & menagerie_acquire_specimen mutate live state",
		"ch=%s acq=%s" % [str(r_men1), str(r_men2)])

	# 9) pageant_fireworks
	var s_pag := hub.ensure_spectacle("pageant_fireworks", 0)
	var pag_cities: Array = s_pag.call(&"list_city_ids")
	var pag_cid := int(pag_cities[0])
	var r_pag := hub.execute_action(0, "pageant_fireworks", &"pageant_build_automaton_float", {
		"city_id": pag_cid,
		"carnival_kind": "midsummer_st_johns_eve",
		"float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths",
		"lubricated": true,
		"gear_mesh_bp": 9200,
	})
	var m_pag: Dictionary = (hub.summary_for_slot(0)["spectacles"] as Dictionary)["pageant_fireworks"]["metrics"]
	_ok(bool(r_pag["ok"]) and int(m_pag["floats_built"]) == 1,
		"W10B-16 [9/9] pageant_fireworks -> pageant_build_automaton_float mutates live state", str(r_pag))

	# Verify all 9 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.SPECTACLE_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 9 and m_ids == expected_sorted,
		"W10B-17 All 9 court & spectacle sims mounted and mounted_ids() sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot multiplayer isolation (slot 0 vs slot 1)
	var sum0_before := hub.summary_for_slot(0)["spectacles"] as Dictionary
	var s0_banq_before: Dictionary = (sum0_before["royal_banquet"] as Dictionary)["metrics"]
	var s0_tex_before: Dictionary = (sum0_before["textile_sumptuary"] as Dictionary)["metrics"]
	var s0_alp_before: Dictionary = (sum0_before["alpine_hospice"] as Dictionary)["metrics"]
	var s0_pag_before: Dictionary = (sum0_before["pageant_fireworks"] as Dictionary)["metrics"]

	var r1_banq := hub.execute_action(1, "royal_banquet", &"banquet_source_spicery_and_wine", {
		"hall_id": banq_hid,
		"spice_bundle": 2,
		"wine_casks": 1,
		"game_portions": 3,
		"herring_pies": 3,
	})
	var r1_tex := hub.execute_action(1, "textile_sumptuary", &"textile_harvest_dye_botanical", {
		"hall_id": tex_hid,
		"dye_id": "madder_scarlet",
		"botanical_units": 4,
	})
	var r1_alp := hub.execute_action(1, "alpine_hospice", &"alpine_dispatch_mule_train", {
		"pass_id": alp_pid,
		"cargo_kind": "alpine_saffron_spices",
		"packs_count": 2,
		"transport_mode": "pack_mule_train",
	})
	var r1_pag := hub.execute_action(1, "pageant_fireworks", &"pageant_build_automaton_float", {
		"city_id": pag_cid,
		"carnival_kind": "harvest_lord_of_misrule",
		"float_kind": "painted_neptune_ship",
		"guild_slug": "drapers",
		"lubricated": true,
		"gear_mesh_bp": 8800,
	})
	_ok(bool(r1_banq["ok"]) and bool(r1_tex["ok"]) and bool(r1_alp["ok"]) and bool(r1_pag["ok"]),
		"W10B-18 Slot 1 independent actions succeed across 4 court & spectacle sims")

	var sum0_after := hub.summary_for_slot(0)["spectacles"] as Dictionary
	var sum1_after := hub.summary_for_slot(1)["spectacles"] as Dictionary
	var s0_banq_after: Dictionary = (sum0_after["royal_banquet"] as Dictionary)["metrics"]
	var s0_tex_after: Dictionary = (sum0_after["textile_sumptuary"] as Dictionary)["metrics"]
	var s0_alp_after: Dictionary = (sum0_after["alpine_hospice"] as Dictionary)["metrics"]
	var s0_pag_after: Dictionary = (sum0_after["pageant_fireworks"] as Dictionary)["metrics"]
	var s1_stab: Dictionary = (sum1_after["stables_falconry"] as Dictionary)["metrics"]
	var s1_amb: Dictionary = (sum1_after["amber_coral"] as Dictionary)["metrics"]
	var s1_bath: Dictionary = (sum1_after["thermal_bathhouse"] as Dictionary)["metrics"]
	var s1_fau: Dictionary = (sum1_after["fauna_ecology"] as Dictionary)["metrics"]
	var s1_men: Dictionary = (sum1_after["royal_menagerie"] as Dictionary)["metrics"]

	_ok(int(s0_banq_after["funds_cp"]) == int(s0_banq_before["funds_cp"])
		and int(s0_banq_after["spicery_lots"]) == int(s0_banq_before["spicery_lots"])
		and int(s0_tex_after["funds_cp"]) == int(s0_tex_before["funds_cp"])
		and int(s0_tex_after["dye_units"]) == int(s0_tex_before["dye_units"])
		and int(s0_alp_after["packs_delivered"]) == int(s0_alp_before["packs_delivered"])
		and int(s0_pag_after["floats_built"]) == int(s0_pag_before["floats_built"])
		and int(s1_stab["companions_bred"]) == 0
		and int(s1_amb["raw_amber"]) == 0
		and int(s1_bath["flasks_bottled"]) == 0
		and int(s1_fau["harvests_completed"]) == 0
		and int(s1_men["chartered_parks"]) == 0,
		"W10B-19 Strict 2-slot multiplayer isolation verified (zero state bleed between slot 0 and slot 1)")

	# Negative controls: slot 1 cannot train slot 0's foal or clarify slot 0's amber lot!
	var r1_hijack_stab := hub.execute_action(1, "stables_falconry", &"stables_train_and_bond", {
		"companion_id": foal_id_0,
		"activity": "groom_bond",
	})
	var r1_hijack_amb := hub.execute_action(1, "amber_coral", &"amber_clarify_oil_bath", {
		"lot_id": amber_lot_0,
		"bath_temp_dc": 1450,
		"oil_medium": "linseed_oil",
		"run_live_matter": false,
	})
	_ok(not bool(r1_hijack_stab["ok"]) and String(r1_hijack_stab["error"]) != ""
		and not bool(r1_hijack_amb["ok"]) and String(r1_hijack_amb["error"]) != "",
		"W10B-20 Slot 1 rejected when attempting to mutate Slot 0's owned companion or amber lot")

	# ------------------------------------------------------------------ 4. Time progression (advance_ticks)
	var tick_before := hub.current_tick
	var adv_res := hub.advance_ticks(1440)
	var stepped_list: Array = adv_res.get("stepped", [])
	var all_ticks_synced := true
	var sync_detail := ""
	for sid: String in HubT.SPECTACLE_IDS:
		var sim_obj := hub.get_spectacle(sid)
		if sim_obj == null or int(sim_obj.get(&"current_tick")) != hub.current_tick:
			all_ticks_synced = false
			sync_detail = "%s:%s!=%d" % [sid, str(sim_obj.get(&"current_tick") if sim_obj != null else null), hub.current_tick]
			break
	_ok(int(adv_res.get("delta_ticks", 0)) == 1440
		and hub.current_tick == tick_before + 1440
		and stepped_list.size() == 9
		and all_ticks_synced,
		"W10B-21 advance_ticks(1440) advances all 9 mounted sims deterministically",
		sync_detail if sync_detail != "" else str(adv_res))

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.checksum_sha256()
	var per_sim_hashes := {}
	for sid: String in HubT.SPECTACLE_IDS:
		var sim_obj := hub.get_spectacle(sid)
		per_sim_hashes[sid] = String(sim_obj.call(&"state_hash"))

	_ok(String(snap.get("format", "")) == HubT.SCHEMA_FORMAT
		and int(snap.get("schema_version", 0)) == HubT.SCHEMA_VERSION
		and snap.has("world_seed") and snap.has("current_tick") and snap.has("current_year")
		and snap.has("slot_profiles") and snap.has("court_spectacle")
		and String(snap.get("checksum_sha256", "")) == hash_before,
		"W10B-22 to_dict() emits canonical schema fields ('court_spectacle' key) and matching SHA-256 digest")

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	_ok(bool(json_enc.get("ok", false)), "W10B-23 Hub to_dict() encodes cleanly with lossless canonical JSON ($i64)")
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W10B-24 Lossless canonical JSON parses back into Dictionary")

	# Corrupt payload rollback tests (must return {ok: false, reason: ...} AND preserve live state!)
	var bad_nondict := hub.from_dict("corrupt_payload")
	_ok(not bool(bad_nondict.get("ok", true)) and String(bad_nondict.get("reason", "")) != "",
		"W10B-25a from_dict(non-dict) fails safely with reason")

	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 999
	var bad_ver_res := hub.from_dict(bad_ver)
	_ok(not bool(bad_ver_res.get("ok", true)) and String(bad_ver_res.get("reason", "")) != "",
		"W10B-25b from_dict(bad schema_version) fails safely with reason")

	var bad_chk := snap.duplicate(true)
	bad_chk["current_tick"] = int(bad_chk["current_tick"]) + 1
	var bad_chk_res := hub.from_dict(bad_chk)
	_ok(not bool(bad_chk_res.get("ok", true)) and String(bad_chk_res.get("reason", "")) == "checksum_mismatch",
		"W10B-25c from_dict(tampered checksum) fails safely with checksum_mismatch")

	# Mid-restore partial corruption: strip outer checksum so staging runs through valid sims and fails mid-batch!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_specs: Dictionary = (partial_bad["court_spectacle"] as Dictionary).duplicate(true)
	bad_specs["thermal_bathhouse"] = {"format": "corrupt-spectacle-format", "schema_version": 1}
	partial_bad["court_spectacle"] = bad_specs
	var partial_res := hub.from_dict(partial_bad)
	_ok(not bool(partial_res.get("ok", true))
		and String(partial_res.get("reason", "")).begins_with("spectacle_import_failed:thermal_bathhouse")
		and hub.checksum_sha256() == hash_before
		and hub.mounted_ids().size() == 9,
		"W10B-26 Partial mid-restore corruption triggers FULL transactional rollback preserving live hub state",
		str(partial_res))

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(777, 0, 1)
	var restore_res := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if bool(restore_res.get("ok", false)):
		for sid: String in HubT.SPECTACLE_IDS:
			if not hub2.is_mounted(sid):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % sid
				break
			var h2 := String(hub2.get_spectacle(sid).call(&"state_hash"))
			if h2 != String(per_sim_hashes[sid]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % sid
				break
	_ok(bool(restore_res.get("ok", false))
		and hub2.mounted_ids() == hub.mounted_ids()
		and hub2.checksum_sha256() == hash_before
		and all_hashes_match,
		"W10B-27 Clean from_dict() restores all 9 sims with bit-exact SHA-256 & per-sim state_hash equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. RealmCourtSpectacleModel (31st Panel Model)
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
		and int(stats0["total_spectacles"]) == 9
		and int(stats0["mounted_count"]) == 9
		and int(stats0["engaged_count"]) == 9
		and int(stats1["engaged_count"]) == 4,
		"W10B-28 RealmCourtSpectacleModel summary_stats(), summary_card() & empty_state() match per-slot counts",
		"s0=%d s1=%d" % [int(stats0["engaged_count"]), int(stats1["engaged_count"])])

	# Category & spectacle selection filtering
	m0.select_category("court_luxury")
	var lux_cards := m0.cards()
	m0.select_category("sanctuary_retreat")
	var sanc_cards := m0.cards()
	m0.select_category("fauna_pageant")
	var fauna_cards := m0.cards()
	m0.select_spectacle("royal_banquet")
	var filtered_snap := m0.snapshot()
	m0.select_category("all")
	var all_cards_again := m0.cards()
	_ok(lux_cards.size() == 4
		and sanc_cards.size() == 2
		and fauna_cards.size() == 3
		and (filtered_snap["cards"] as Array).size() == 3
		and String((filtered_snap["detail"] as Dictionary).get("spectacle_id", "")) == "royal_banquet"
		and all_cards_again.size() == 9,
		"W10B-29 select_category() filters cards cleanly (4/2/3 -> 9/9 all) & select_spectacle() drives detail")

	var all_cards_valid := cards0.size() == 9 and cards1.size() == 9
	var all_details_valid := true
	var detail_cards_check: Array[Dictionary] = []
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var sid := String(c0.get("spectacle_id", ""))
		if not _has_cvd(c0) or not _is_clean_text(String(c0.get("title", ""))) or (c0.get("actions", []) as Array).size() != 3:
			all_cards_valid = false
		var d0 := m0.detail_card(sid)
		detail_cards_check.append(d0)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).size() != 3:
			all_details_valid = false

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("panel_id", "")) == "court_spectacle"
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and int(snap0.get("slot", -1)) == 0,
		"W10B-30 All 9 cards(), detail_card(), and snapshot() carry CVD badges & clean localized copy")

	var unk_detail := m0.detail_card("nonexistent_spectacle")
	_ok(_has_cvd(unk_detail) and not bool(unk_detail["enabled"]),
		"W10B-31 detail_card() on unknown spectacle returns disabled CVD-safe card")

	# Live perform_action() in standalone hub mode (slot 1 mixes pyrotechnics in pageant_fireworks)
	var d_res := m1.perform_action("pageant_fireworks", &"pageant_mix_pyrotechnics", {
		"city_id": pag_cid,
		"composition_id": "copper_emerald_star",
		"batch_shells": 4,
		"licensed_powder": true,
	})
	_ok(bool(d_res.get("ok", false)) and _is_clean_text(String(d_res.get("message", ""))),
		"W10B-32 RealmCourtSpectacleModel.perform_action() mutates live state in standalone hub mode", str(d_res))

	# Live perform_action() via duck-typed ValleySession (routes through submit_sim_command &"court_spectacle_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 0, strings)
	var sess_res := m_sess.perform_action("thermal_bathhouse", &"bath_infuse_soap_steam", {
		"site_id": bath_sid,
		"soap_loaves": 2,
		"rose_water_doses": 2,
		"town_id": 4001,
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "court_spectacle_action",
		"W10B-33 RealmCourtSpectacleModel.perform_action() routes via submit_sim_command(&'court_spectacle_action') on session",
		str(mock_sess.calls))

	# Additional cross-slot negative control: slot 1 rejected from chartering slot 0's royal_menagerie park
	var r1_hijack_men := hub2.execute_action(1, "royal_menagerie", &"menagerie_charter_park", {
		"park_id": men_pid0,
		"action": "claim_mastery",
	})
	_ok(not bool(r1_hijack_men["ok"]) and String(r1_hijack_men["error"]) == "park_already_chartered_by_other_slot",
		"W10B-34 Slot 1 rejected from chartering Slot 0's already-chartered royal_menagerie park",
		str(r1_hijack_men))

	# Zero missing string keys, zero placeholder lint issues, zero raw panel.court_spectacle.* keys!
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
		"W10B-35 Zero missing UiStrings keys, zero placeholder lint issues, zero raw/unrendered tokens",
		"missing=%s lint=%s bad=%s" % [str(missing_keys), str(lint_issues), bad_text_found])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.court_spectacle_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W10B-36 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
