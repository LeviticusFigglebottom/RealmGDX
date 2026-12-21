extends SceneTree
## Headless verification of Wave 9B:
##   - RealmArtisansHub (12 lazy standalone M12 guild & master artisan craft sims)
##   - RealmArtisansModel (29th headless UiPanelModel, G-34 CVD + G-35 UiStrings)
##
## Proves:
##   1. Strict lazy zero-startup cost (0/12 mounted after configure, register_slot,
##      summary_for_slot, advance_ticks, and dormant RealmArtisansModel reads)
##   2. Real, verified mutating CommandOps action (ok == true) on EVERY SINGLE ONE of all 12 sims
##      with real domain state delta confirmed via summary_for_slot()
##   3. Strict 2-player multiplayer isolation (slot 0 vs slot 1) + cross-slot ownership negative controls
##   4. Deterministic advance_ticks() across mounted sims
##   5. Lossless `$i64` JSON to_dict() / from_dict() round-trip SHA-256 equality + transactional rollback
##      on corrupt and partial mid-restore snapshots
##   6. Full RealmArtisansModel snapshot, 12 cards, category/artisan selection, summary_stats, empty_state,
##      CVD-safe badges, zero raw missing keys, and live perform_action() dispatch (hub + session)
##   7. Clean teardown with 0 leaked orphan nodes

const HubT := preload("res://world/artisans/realm_artisans_hub.gd")
const ModelT := preload("res://ui/models/realm_artisans_model.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

var _passed := 0
var _failed := 0


class _MockValleySession extends RefCounted:
	var artisans_hub: Object = null
	var calls: Array[Dictionary] = []

	func _init(p_hub: Object) -> void:
		artisans_hub = p_hub

	func ensure_artisans_hub(_slot_id: int = 0) -> Object:
		return artisans_hub

	func submit_sim_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
		calls.append({"slot": slot_id, "op": String(op), "args": args.duplicate(true)})
		if op == &"artisan_action" and artisans_hub != null:
			var aid := String(args.get("artisan", ""))
			var act_op := StringName(String(args.get("action", "")))
			var payload: Dictionary = args.get("payload", {}) as Dictionary if args.get("payload") is Dictionary else {}
			return artisans_hub.call(&"execute_action", slot_id, aid, act_op, payload)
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
	if text.begins_with("panel.artisans."):
		return false
	if text.find("[missing:") >= 0 or text.find("{") >= 0 or text.find("}") >= 0:
		return false
	return true


func _load_strings_with_fragment() -> UiStrings:
	var s := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var frag_path := OS.get_environment("WAVE9B_STRINGS_JSON").strip_edges()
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
	print("=== test_realm_artisans_hub ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. Lazy zero-startup cost proof
	var hub := HubT.new()
	hub.configure(99201, 1440 * 14, 124)
	_ok(HubT.ARTISAN_IDS.size() == 12, "W9B-01 Canonical 12 artisan craft IDs registered")
	_ok(hub.mounted_ids().is_empty(), "W9B-02 Fresh configured hub starts 0/12 mounted", str(hub.mounted_ids()))

	var all_unmounted := true
	var all_verbs_three := true
	for aid: String in HubT.ARTISAN_IDS:
		if hub.is_mounted(aid) or hub.get_artisan(aid) != null:
			all_unmounted = false
		if HubT.verbs_for(aid).size() != 3:
			all_verbs_three = false
	_ok(all_unmounted and all_verbs_three, "W9B-03 All 12 artisans unmounted & each exposes 3 registered CommandOps verbs")

	var reg0 := hub.register_slot(0, "Rowan Mercer", "hearthfolk", 6000, 30001)
	var reg1 := hub.register_slot(1, "Beatrice Hale", "imperial", 6000, 30002)
	_ok(bool(reg0["ok"]) and bool(reg1["ok"])
		and hub.has_slot(0) and hub.has_slot(1)
		and hub.active_slots() == ([0, 1] as Array[int])
		and hub.slot_coin_cp(0) == 6000
		and hub.mounted_ids().is_empty(),
		"W9B-04 register_slot(0) & register_slot(1) preserve strict 0/12 lazy mount")

	var init_sum := hub.summary_for_slot(0)
	var init_adv := hub.advance_ticks(720)
	_ok((init_sum["items"] as Array).size() == 12
		and int(init_sum["mounted_count"]) == 0
		and (init_adv["stepped"] as Array).is_empty()
		and hub.mounted_ids().is_empty(),
		"W9B-05 summary_for_slot() & advance_ticks() never force mount of unmounted sims")

	# Dormant RealmArtisansModel reads must also preserve 0/12 laziness!
	var strings := _load_strings_with_fragment()
	var dormant_model := ModelT.new(hub, 0, strings)
	var dormant_snap := dormant_model.snapshot()
	var dormant_empty := dormant_model.empty_state()
	var dormant_detail := dormant_model.detail_card("royal_armoury")
	_ok(hub.mounted_ids().is_empty()
		and dormant_model.panel_id() == "artisans"
		and dormant_model.format_id() == "realm-artisans-model/1"
		and _has_cvd(dormant_snap["summary"])
		and (dormant_snap["cards"] as Array).size() == 12
		and bool(dormant_empty.get("visible", false))
		and String(dormant_empty.get("reason", "")) == "dormant"
		and _has_cvd(dormant_empty)
		and _has_cvd(dormant_detail)
		and not bool(dormant_detail["mounted"]),
		"W9B-06 Dormant RealmArtisansModel snapshot, empty_state & detail_card preserve 0/12 laziness")

	# Null-session empty_state negative check
	var null_model := ModelT.new(null, 0, strings)
	var null_empty := null_model.empty_state()
	var null_act := null_model.perform_action("royal_armoury", &"armoury_forge_billet_plate", {})
	_ok(bool(null_empty.get("visible", false))
		and String(null_empty.get("reason", "")) == "unavailable"
		and _has_cvd(null_empty)
		and not bool(null_act.get("ok", true)),
		"W9B-07 Null-bound RealmArtisansModel safely reports unavailable empty_state & rejects actions")

	# ------------------------------------------------------------------ 2. Execute 1 real mutating action on ALL 12 sims!
	# 1) royal_armoury
	var r_arm := hub.execute_action(0, "royal_armoury", &"armoury_forge_billet_plate", {
		"arsenal_index": 0,
		"armour_tier": "fluted_gothic_steel",
		"billet_grade": "crucible_steel",
		"use_trip_hammer": false,
	})
	var m_arm: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["royal_armoury"]["metrics"]
	var piece_id_0 := int((r_arm["result"] as Dictionary).get("piece_id", 0))
	_ok(bool(r_arm["ok"]) and int(m_arm["pieces_count"]) == 1 and piece_id_0 != 0,
		"W9B-08 [1/12] royal_armoury -> armoury_forge_billet_plate mutates live state", str(r_arm))

	# 2) goldsmith_lapidary
	var s_gold := hub.ensure_artisan("goldsmith_lapidary", 0)
	var g_wids: Array = s_gold.call(&"list_workshop_ids")
	var g_wid := int(g_wids[0])
	var r_gold := hub.execute_action(0, "goldsmith_lapidary", &"goldsmith_cut_gemstone", {
		"workshop_id": g_wid,
		"gem_species": "oriental_ruby",
		"cut_style": "rose_faceted",
		"use_loupe": false,
	})
	var m_gold: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["goldsmith_lapidary"]["metrics"]
	_ok(bool(r_gold["ok"]) and int(m_gold["gems_cut"]) == 1,
		"W9B-09 [2/12] goldsmith_lapidary -> goldsmith_cut_gemstone mutates live state", str(r_gold))

	# 3) ceramics_majolica
	var s_cer := hub.ensure_artisan("ceramics_majolica", 0)
	var cer_pids: Array = s_cer.call(&"list_pottery_ids")
	var cer_pid := int(cer_pids[0])
	var r_cer := hub.execute_action(0, "ceramics_majolica", &"ceramics_dig_and_throw_greenware", {
		"pottery_id": cer_pid,
		"clay_kind": "river_terracotta",
		"vessel_kind": "majolica_urn",
		"batch_count": 12,
		"dry_hours": 24,
	})
	var m_cer: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["ceramics_majolica"]["metrics"]
	_ok(bool(r_cer["ok"]) and int(m_cer["batches_count"]) == 1,
		"W9B-10 [3/12] ceramics_majolica -> ceramics_dig_and_throw_greenware mutates live state", str(r_cer))

	# 4) chandlers_perfumery
	var s_ch := hub.ensure_artisan("chandlers_perfumery", 0)
	var ch_wids: Array = s_ch.call(&"list_workshop_ids")
	var ch_wid := int(ch_wids[0])
	var r_ch := hub.execute_action(0, "chandlers_perfumery", &"chandlers_bleach_beeswax", {
		"workshop_id": ch_wid,
		"raw_wax_lbs": 20,
		"bleach_days": 3,
	})
	var m_ch: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["chandlers_perfumery"]["metrics"]
	_ok(bool(r_ch["ok"]) and int(m_ch["wax_batches_count"]) == 1,
		"W9B-11 [4/12] chandlers_perfumery -> chandlers_bleach_beeswax mutates live state", str(r_ch))

	# 5) buon_fresco
	var s_fr := hub.ensure_artisan("buon_fresco", 0)
	var fr_wids: Array = s_fr.call(&"list_workshop_ids")
	var fr_wid := int(fr_wids[0])
	var r_fr := hub.execute_action(0, "buon_fresco", &"fresco_slake_lime_pit", {
		"workshop_id": fr_wid,
		"age_months": 36,
		"pit_units": 6,
	})
	var m_fr: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["buon_fresco"]["metrics"]
	_ok(bool(r_fr["ok"]) and int(m_fr["lime_batches_aged"]) == 1,
		"W9B-12 [5/12] buon_fresco -> fresco_slake_lime_pit mutates live state", str(r_fr))

	# 6) horology_bell
	var r_hor := hub.execute_action(0, "horology_bell", &"horology_commission_clock", {
		"cathedral_index": 0,
		"train_tier": "brass_anchor_train",
		"gear_precision_bp": 8800,
	})
	var m_hor: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["horology_bell"]["metrics"]
	_ok(bool(r_hor["ok"]) and int(m_hor["clocks_count"]) == 1,
		"W9B-13 [6/12] horology_bell -> horology_commission_clock mutates live state", str(r_hor))

	# 7) luthier_organ
	var s_lut := hub.ensure_artisan("luthier_organ", 0)
	var lut_aids: Array = s_lut.call(&"list_atelier_ids")
	var lut_aid := int(lut_aids[0])
	var r_lut := hub.execute_action(0, "luthier_organ", &"luthier_harvest_and_season_tonewood", {
		"atelier_id": lut_aid,
		"compartment_id": 0,
		"wood_kind": "alpine_spruce",
		"billets": 12,
		"season_years": 10,
	})
	var m_lut: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["luthier_organ"]["metrics"]
	_ok(bool(r_lut["ok"]) and int(m_lut["tonewood_lots_count"]) == 1,
		"W9B-14 [7/12] luthier_organ -> luthier_harvest_and_season_tonewood mutates live state", str(r_lut))

	# 8) optics_lens
	var r_opt := hub.execute_action(0, "optics_lens", &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas",
		"annealing_mode": "slow_lehr_anneal",
		"supplier_compartment_id": 0,
	})
	var m_opt: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["optics_lens"]["metrics"]
	_ok(bool(r_opt["ok"]) and int(m_opt["blanks_commissioned"]) == 1,
		"W9B-15 [8/12] optics_lens -> optics_commission_blank mutates live state", str(r_opt))

	# 9) papermill_vellum
	var s_pap := hub.ensure_artisan("papermill_vellum", 0)
	var pap_mids: Array = s_pap.call(&"list_mill_ids")
	var pap_mid := int(pap_mids[0])
	var r_pap := hub.execute_action(0, "papermill_vellum", &"papermill_stamp_rag_paper", {
		"mill_id": pap_mid,
		"rag_bundles": 10,
		"water_mode": "clear_stream",
		"ventilate_loft": true,
		"watermark_mode": "crown_licensed",
	})
	var m_pap: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["papermill_vellum"]["metrics"]
	_ok(bool(r_pap["ok"]) and int(m_pap["reams_stamped"]) >= 10,
		"W9B-16 [9/12] papermill_vellum -> papermill_stamp_rag_paper mutates live state", str(r_pap))

	# 10) sculptor_foundry
	var s_scu := hub.ensure_artisan("sculptor_foundry", 0)
	var scu_sids: Array = s_scu.call(&"list_site_ids")
	var scu_sid := int(scu_sids[0])
	var r_scu := hub.execute_action(0, "sculptor_foundry", &"sculptor_quarry_marble", {
		"site_id": scu_sid,
		"marble_variety": "carrara_statuary_white",
		"monolith_count": 2,
		"use_iron_wedges": true,
	})
	var m_scu: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["sculptor_foundry"]["metrics"]
	_ok(bool(r_scu["ok"]) and int(m_scu["monoliths_extracted"]) == 2,
		"W9B-17 [10/12] sculptor_foundry -> sculptor_quarry_marble mutates live state", str(r_scu))

	# 11) tannery_saddlery
	var r_tan := hub.execute_action(0, "tannery_saddlery", &"tannery_lay_bark_pit", {
		"yard_index": 0,
		"hide_kind": "ox_butt",
		"tanning_months": 12,
		"pit_hurdles_covered": true,
		"use_oak_tanbark": true,
	})
	var m_tan: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["tannery_saddlery"]["metrics"]
	_ok(bool(r_tan["ok"]) and int(m_tan["batches_count"]) == 1,
		"W9B-18 [11/12] tannery_saddlery -> tannery_lay_bark_pit mutates live state", str(r_tan))

	# 12) wheelwright_carriage
	var r_wh := hub.execute_action(0, "wheelwright_carriage", &"wheelwright_assemble_wheel", {
		"workshop_index": 0,
		"wheel_class": "broad_wain_wheel",
		"elm_seasoning_months": 42,
		"rim_width_in_d": 60,
	})
	var m_wh: Dictionary = (hub.summary_for_slot(0)["artisans"] as Dictionary)["wheelwright_carriage"]["metrics"]
	var wheel_id_0 := int((r_wh["result"] as Dictionary).get("wheel_id", 0))
	_ok(bool(r_wh["ok"]) and int(m_wh["wheels_count"]) == 1 and wheel_id_0 != 0,
		"W9B-19 [12/12] wheelwright_carriage -> wheelwright_assemble_wheel mutates live state", str(r_wh))

	# Verify all 12 mounted & alphabetically sorted
	var m_ids := hub.mounted_ids()
	var expected_sorted := HubT.ARTISAN_IDS.duplicate()
	expected_sorted.sort()
	_ok(m_ids.size() == 12 and m_ids == expected_sorted,
		"W9B-20 All 12 artisan craft sims mounted and mounted_ids() sorted alphabetically",
		str(m_ids))

	# ------------------------------------------------------------------ 3. Strict 2-slot multiplayer isolation (slot 0 vs slot 1)
	var sum0_before := hub.summary_for_slot(0)["artisans"] as Dictionary
	var s0_arm_before: Dictionary = (sum0_before["royal_armoury"] as Dictionary)["metrics"]
	var s0_gold_before: Dictionary = (sum0_before["goldsmith_lapidary"] as Dictionary)["metrics"]
	var s0_fr_before: Dictionary = (sum0_before["buon_fresco"] as Dictionary)["metrics"]
	var s0_opt_before: Dictionary = (sum0_before["optics_lens"] as Dictionary)["metrics"]
	var s0_wh_before: Dictionary = (sum0_before["wheelwright_carriage"] as Dictionary)["metrics"]

	var r1_arm := hub.execute_action(1, "royal_armoury", &"armoury_forge_billet_plate", {
		"arsenal_index": 0,
		"armour_tier": "munitions_iron",
		"billet_grade": "bloom_iron",
		"use_trip_hammer": false,
	})
	var r1_gold := hub.execute_action(1, "goldsmith_lapidary", &"goldsmith_cut_gemstone", {
		"workshop_id": g_wid,
		"gem_species": "ceylon_sapphire",
		"cut_style": "table_cut",
		"use_loupe": false,
	})
	var r1_fr := hub.execute_action(1, "buon_fresco", &"fresco_slake_lime_pit", {
		"workshop_id": fr_wid,
		"age_months": 36,
		"pit_units": 4,
	})
	var r1_opt := hub.execute_action(1, "optics_lens", &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas",
		"annealing_mode": "slow_lehr_anneal",
		"supplier_compartment_id": 0,
	})
	var r1_wh := hub.execute_action(1, "wheelwright_carriage", &"wheelwright_assemble_wheel", {
		"workshop_index": 0,
		"wheel_class": "tumbrel_cart_wheel",
		"elm_seasoning_months": 42,
		"rim_width_in_d": 35,
	})
	_ok(bool(r1_arm["ok"]) and bool(r1_gold["ok"]) and bool(r1_fr["ok"]) and bool(r1_opt["ok"]) and bool(r1_wh["ok"]),
		"W9B-21 Slot 1 independent craft actions succeed across 5 artisans")

	var sum0_after := hub.summary_for_slot(0)["artisans"] as Dictionary
	var sum1_after := hub.summary_for_slot(1)["artisans"] as Dictionary
	var s0_arm_after: Dictionary = (sum0_after["royal_armoury"] as Dictionary)["metrics"]
	var s0_gold_after: Dictionary = (sum0_after["goldsmith_lapidary"] as Dictionary)["metrics"]
	var s0_fr_after: Dictionary = (sum0_after["buon_fresco"] as Dictionary)["metrics"]
	var s0_opt_after: Dictionary = (sum0_after["optics_lens"] as Dictionary)["metrics"]
	var s0_wh_after: Dictionary = (sum0_after["wheelwright_carriage"] as Dictionary)["metrics"]
	var s1_cer: Dictionary = (sum1_after["ceramics_majolica"] as Dictionary)["metrics"]
	var s1_hor: Dictionary = (sum1_after["horology_bell"] as Dictionary)["metrics"]
	var s1_pap: Dictionary = (sum1_after["papermill_vellum"] as Dictionary)["metrics"]
	var s1_scu: Dictionary = (sum1_after["sculptor_foundry"] as Dictionary)["metrics"]
	var s1_tan: Dictionary = (sum1_after["tannery_saddlery"] as Dictionary)["metrics"]

	_ok(int(s0_arm_after["funds_cp"]) == int(s0_arm_before["funds_cp"])
		and int(s0_arm_after["pieces_count"]) == int(s0_arm_before["pieces_count"])
		and int(s0_gold_after["funds_cp"]) == int(s0_gold_before["funds_cp"])
		and int(s0_gold_after["gems_cut"]) == int(s0_gold_before["gems_cut"])
		and int(s0_fr_after["lime_batches_aged"]) == int(s0_fr_before["lime_batches_aged"])
		and int(s0_opt_after["blanks_commissioned"]) == int(s0_opt_before["blanks_commissioned"])
		and int(s0_wh_after["wheels_count"]) == int(s0_wh_before["wheels_count"])
		and int(s1_cer["batches_count"]) == 0
		and int(s1_hor["clocks_count"]) == 0
		and int(s1_pap["reams_stamped"]) == 0
		and int(s1_scu["monoliths_extracted"]) == 0
		and int(s1_tan["batches_count"]) == 0,
		"W9B-22 Strict 2-slot multiplayer isolation verified (zero state bleed between slot 0 and slot 1)")

	# Negative control: slot 1 cannot quench slot 0's armour piece or shrink-fit slot 0's wheel!
	var r1_hijack_arm := hub.execute_action(1, "royal_armoury", &"armoury_heat_treat_quench", {
		"piece_id": piece_id_0,
		"austenitize_temp_dc": 8500,
		"quench_medium": "warm_linseed_oil",
		"temper_temp_dc": 2400,
		"run_live_matter": false,
	})
	var r1_hijack_wh := hub.execute_action(1, "wheelwright_carriage", &"wheelwright_shrink_fit_tire", {
		"wheel_id": wheel_id_0,
		"hoop_temp_dc": 7600,
		"quench_delay_sec": 3,
		"run_live_matter": false,
	})
	_ok(not bool(r1_hijack_arm["ok"]) and String(r1_hijack_arm["error"]) != ""
		and not bool(r1_hijack_wh["ok"]) and String(r1_hijack_wh["error"]) != "",
		"W9B-23 Slot 1 rejected when attempting to mutate Slot 0's owned armour piece or wheel")

	# ------------------------------------------------------------------ 4. Time progression (advance_ticks)
	var tick_before := hub.current_tick
	var adv_res := hub.advance_ticks(1440)
	var stepped_list: Array = adv_res.get("stepped", [])
	var all_ticks_synced := true
	for aid: String in HubT.ARTISAN_IDS:
		var sim_obj := hub.get_artisan(aid)
		if sim_obj == null or int(sim_obj.get(&"current_tick")) != hub.current_tick:
			all_ticks_synced = false
	_ok(int(adv_res.get("delta_ticks", 0)) == 1440
		and hub.current_tick == tick_before + 1440
		and stepped_list.size() == 12
		and all_ticks_synced,
		"W9B-24 advance_ticks(1440) advances all 12 mounted sims deterministically", str(adv_res))

	# ------------------------------------------------------------------ 5. Persistence, lossless $i64 JSON & Transactional Rollback
	var snap := hub.to_dict()
	var hash_before := hub.checksum_sha256()
	var per_sim_hashes := {}
	for aid: String in HubT.ARTISAN_IDS:
		var sim_obj := hub.get_artisan(aid)
		per_sim_hashes[aid] = String(sim_obj.call(&"state_hash"))

	_ok(String(snap.get("format", "")) == HubT.SCHEMA_FORMAT
		and int(snap.get("schema_version", 0)) == HubT.SCHEMA_VERSION
		and snap.has("world_seed") and snap.has("current_tick") and snap.has("current_year")
		and snap.has("slot_profiles") and snap.has("artisans")
		and String(snap.get("checksum_sha256", "")) == hash_before,
		"W9B-25 to_dict() emits canonical schema fields and matching SHA-256 digest")

	var json_enc := RealmRng.canonical_json_checked(snap, false)
	_ok(bool(json_enc.get("ok", false)), "W9B-26 Hub to_dict() encodes cleanly with lossless canonical JSON ($i64)")
	var json_dec := RealmRng.parse_json_safe(String(json_enc.get("text", "")))
	_ok(bool(json_dec.get("ok", false)) and json_dec.get("value") is Dictionary,
		"W9B-27 Lossless canonical JSON parses back into Dictionary")

	# Corrupt payload rollback tests (must return {ok: false, reason: ...} AND preserve live state!)
	var bad_nondict := hub.from_dict("corrupt_payload")
	_ok(not bool(bad_nondict.get("ok", true)) and String(bad_nondict.get("reason", "")) != "",
		"W9B-28a from_dict(non-dict) fails safely with reason")

	var bad_ver := snap.duplicate(true)
	bad_ver["schema_version"] = 999
	var bad_ver_res := hub.from_dict(bad_ver)
	_ok(not bool(bad_ver_res.get("ok", true)) and String(bad_ver_res.get("reason", "")) != "",
		"W9B-28b from_dict(bad schema_version) fails safely with reason")

	var bad_chk := snap.duplicate(true)
	bad_chk["current_tick"] = int(bad_chk["current_tick"]) + 1
	var bad_chk_res := hub.from_dict(bad_chk)
	_ok(not bool(bad_chk_res.get("ok", true)) and String(bad_chk_res.get("reason", "")) == "checksum_mismatch",
		"W9B-28c from_dict(tampered checksum) fails safely with checksum_mismatch")

	# Mid-restore partial corruption: strip outer checksum so staging runs through valid sims and fails mid-batch!
	var partial_bad := snap.duplicate(true)
	partial_bad.erase("checksum_sha256")
	var bad_arts: Dictionary = (partial_bad["artisans"] as Dictionary).duplicate(true)
	bad_arts["papermill_vellum"] = {"format": "corrupt-artisan-format", "schema_version": 1}
	partial_bad["artisans"] = bad_arts
	var partial_res := hub.from_dict(partial_bad)
	_ok(not bool(partial_res.get("ok", true))
		and String(partial_res.get("reason", "")).begins_with("artisan_import_failed:papermill_vellum")
		and hub.checksum_sha256() == hash_before
		and hub.mounted_ids().size() == 12,
		"W9B-29 Partial mid-restore corruption triggers FULL transactional rollback preserving live hub state",
		str(partial_res))

	# Clean restore into brand-new hub from JSON-decoded lossless snapshot!
	var hub2 := HubT.new(777, 0, 1)
	var restore_res := hub2.from_dict(json_dec["value"])
	var all_hashes_match := true
	var mismatch_detail := ""
	if bool(restore_res.get("ok", false)):
		for aid: String in HubT.ARTISAN_IDS:
			if not hub2.is_mounted(aid):
				all_hashes_match = false
				mismatch_detail = "unmounted:%s" % aid
				break
			var h2 := String(hub2.get_artisan(aid).call(&"state_hash"))
			if h2 != String(per_sim_hashes[aid]):
				all_hashes_match = false
				mismatch_detail = "hash_mismatch:%s" % aid
				break
	_ok(bool(restore_res.get("ok", false))
		and hub2.mounted_ids() == hub.mounted_ids()
		and hub2.checksum_sha256() == hash_before
		and all_hashes_match,
		"W9B-30 Clean from_dict() restores all 12 artisans with bit-exact SHA-256 & per-sim state_hash equality",
		mismatch_detail)

	# ------------------------------------------------------------------ 6. RealmArtisansModel (29th Panel Model)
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
		and int(stats0["total_artisans"]) == 12
		and int(stats0["mounted_count"]) == 12
		and int(stats0["engaged_count"]) == 12
		and int(stats1["engaged_count"]) == 5,
		"W9B-31 RealmArtisansModel summary_stats(), summary_card() & empty_state() match per-slot counts",
		"s0=%d s1=%d" % [int(stats0["engaged_count"]), int(stats1["engaged_count"])])

	# Category & artisan selection filtering
	m0.select_category("metalwork")
	var metal_cards := m0.cards()
	m0.select_artisan("royal_armoury")
	var filtered_snap := m0.snapshot()
	m0.select_category("all")
	var all_cards_again := m0.cards()
	_ok(metal_cards.size() == 3
		and (filtered_snap["cards"] as Array).size() == 3
		and String((filtered_snap["detail"] as Dictionary).get("artisan_id", "")) == "royal_armoury"
		and all_cards_again.size() == 12,
		"W9B-32 select_category() filters cards cleanly (3/12 metalwork -> 12/12 all) & select_artisan() drives detail")

	var all_cards_valid := cards0.size() == 12 and cards1.size() == 12
	var all_details_valid := true
	var detail_cards_check: Array[Dictionary] = []
	for ci in range(cards0.size()):
		var c0: Dictionary = cards0[ci]
		var aid := String(c0.get("artisan_id", ""))
		if not _has_cvd(c0) or not _is_clean_text(String(c0.get("title", ""))) or (c0.get("actions", []) as Array).size() != 3:
			all_cards_valid = false
		var d0 := m0.detail_card(aid)
		detail_cards_check.append(d0)
		if not _has_cvd(d0) or not bool(d0.get("mounted", false)) or (d0.get("action_details", []) as Array).size() != 3:
			all_details_valid = false

	_ok(all_cards_valid and all_details_valid
		and String(snap0.get("panel_id", "")) == "artisans"
		and String(snap0.get("format", "")) == ModelT.FORMAT
		and int(snap0.get("slot", -1)) == 0,
		"W9B-33 All 12 cards(), detail_card(), and snapshot() carry CVD badges & clean localized copy")

	var unk_detail := m0.detail_card("nonexistent_artisan")
	_ok(_has_cvd(unk_detail) and not bool(unk_detail["enabled"]),
		"W9B-34 detail_card() on unknown artisan returns disabled CVD-safe card")

	# Live perform_action() in standalone hub mode (slot 1 brews ink in papermill_vellum)
	var d_res := m1.perform_action("papermill_vellum", &"papermill_brew_ink", {
		"mill_id": pap_mid,
		"ink_kind": "archival_iron_gall",
		"batches": 2,
	})
	_ok(bool(d_res.get("ok", false)) and _is_clean_text(String(d_res.get("message", ""))),
		"W9B-35 RealmArtisansModel.perform_action() mutates live state in standalone hub mode", str(d_res))

	# Live perform_action() via duck-typed ValleySession (routes through submit_sim_command &"artisan_action")
	var mock_sess := _MockValleySession.new(hub2)
	var m_sess := ModelT.new(mock_sess, 0, strings)
	var sess_res := m_sess.perform_action("ceramics_majolica", &"ceramics_mix_mineral_glaze", {
		"pottery_id": cer_pid,
		"glaze_id": "cobalt_smalt",
		"doses": 2,
	})
	_ok(bool(sess_res.get("ok", false))
		and mock_sess.calls.size() == 1
		and String((mock_sess.calls[0] as Dictionary)["op"]) == "artisan_action",
		"W9B-36 RealmArtisansModel.perform_action() routes via submit_sim_command(&'artisan_action') on session",
		str(mock_sess.calls))

	# Zero missing string keys, zero placeholder lint issues, zero raw panel.artisans.* keys!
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
		"W9B-37 Zero missing UiStrings keys, zero placeholder lint issues, zero raw/unrendered tokens",
		"missing=%s lint=%s bad=%s" % [str(missing_keys), str(lint_issues), bad_text_found])

	# ------------------------------------------------------------------ 7. Clean teardown & 0 orphan check
	hub.release()
	hub2.release()
	mock_sess.artisans_hub = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok(orphan_delta == 0, "W9B-38 Zero leaked orphan nodes (delta=%d)" % orphan_delta)

	print("=== SUMMARY: %d passed, %d failed (orphans=%d) ===" % [_passed, _failed, orphan_delta])
	quit(0 if _failed == 0 else 1)
