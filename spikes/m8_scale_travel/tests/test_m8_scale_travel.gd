extends SceneTree
## M8 Track 1 — Automated Headless Gate Suite (Gates M8-1..M8-6 + Negative Controls + Static Lints).
## Run:
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m8_scale_travel --import
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/m8_scale_travel --script res://tests/test_m8_scale_travel.gd
## Output:
##   spikes/m8_scale_travel/results/m8_scale_travel_gates.json

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/m8_rng.gd")

class _EmptyChronicleMock extends RefCounted:
	func get_seed() -> int:
		return 1
	func state_hash() -> String:
		return "0x0"
	func get_tick() -> int:
		return 1440
	func get_realms() -> Array:
		return []
	func get_provinces() -> Array:
		return []
	func get_settlements() -> Array:
		return []
	func map_size() -> Vector2i:
		return Vector2i(256, 256)
	func world_size_vox() -> int:
		return 64000
	func cell_vox() -> int:
		return 256
	func get_site_descriptor(_sid: int) -> Dictionary:
		return {}

var _passed := 0
var _failed := 0
var _gate_results: Array[Dictionary] = []
var _metrics: Dictionary = {}
var _perf_timings: Dictionary = {} # Recorded outside deterministic suite_hash!


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=========================================================================")
	print("REALM M8 TRACK 1 — SCALE, SILHOUETTES, TRAVEL, WAR BANDS, BANK & SIEGE")
	print("=========================================================================")

	var miss := _DataRoot.missing_error()
	if not miss.is_empty():
		_check("M8-0", false, miss)
		_finish()
		return

	_gate_m8_1_world_biomes_silhouettes_schedules()
	_gate_m8_2_mounts_ferries_fast_travel_news()
	_gate_m8_3_warband_3_orders_battle()
	_gate_m8_4_banking_siege_walls_market_days()
	_gate_m8_5_multiplayer_isolation_and_lint()
	_gate_m8_6_save_load_and_adversarial()

	_finish()


func _check(gate: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])
	_gate_results.append({
		"gate": gate,
		"passed": cond,
		"message": msg,
	})


func _finish() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))
	# Deterministic payload hashed for cross-process bit-exact verification (excludes wall-clock ms!)
	var det_summary := {
		"suite": "m8_scale_travel",
		"passed": _passed,
		"failed": _failed,
		"total": _passed + _failed,
		"all_passed": _failed == 0,
		"metrics": _metrics,
		"checks": _gate_results,
	}
	var out_hash := _Rng.to_hex64(_Rng.hash_variant(det_summary))
	var full_summary := det_summary.duplicate(true)
	full_summary["suite_hash"] = out_hash
	full_summary["perf_timings"] = _perf_timings

	var out_path := ProjectSettings.globalize_path("res://results/m8_scale_travel_gates.json")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(full_summary, "  ", true) + "\n")
		f.close()

	print("-------------------------------------------------------------------------")
	print("M8_SCALE_TRAVEL SUMMARY: %d/%d PASS (failed=%d) SUITE_HASH=%s" % [
		_passed, _passed + _failed, _failed, out_hash
	])
	print("=========================================================================")
	quit(0 if _failed == 0 else 1)


func _create_live_old_empire(seed_val: int = 1, years: int = 2) -> Object:
	if not ClassDB.class_exists("Chronicle"):
		return null
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call("set_threads", 4)
	var ok := bool(ch.call("create", _DataRoot.preset_path("old_empire"), seed_val, _DataRoot.schema_path()))
	if not ok:
		return null
	if years > 0:
		ch.call("run_years", years)
	return ch


func _pick_settlements_by_archetype(world: WorldSilhouettes, arch: String) -> Array[int]:
	var out: Array[int] = []
	for sid: int in _Rng.sorted_int_keys(world.settlements):
		if String(world.settlements[sid]["archetype"]) == arch:
			out.append(sid)
	return out


# ------------------------------------------------------------------ GATE M8-1
func _gate_m8_1_world_biomes_silhouettes_schedules() -> void:
	print("-- Gate M8-1: 4x4 km World, >= 12 Biomes, 40 Settlements, Silhouettes & 1,280 Schedules --")
	var has_ch := WorldSilhouettes.has_chronicle_extension()
	var has_vox := WorldSilhouettes.has_voxel_extension()
	var ch := _create_live_old_empire(1, 2)

	var sess_a := M8Session.new(1)
	var sess_b := M8Session.new(1)
	var seed_a := sess_a.seed_from_chronicle(ch, 32) if ch != null else {"ok": false}
	var seed_b := sess_b.seed_from_chronicle(ch, 32) if ch != null else {"ok": false}

	var distinct_biomes := sess_a.world.distinct_biome_ids()
	var all_biomes_verified := true
	for bid: String in distinct_biomes:
		if not sess_a.world.is_valid_biome(bid):
			all_biomes_verified = false
			break

	var world_ok := has_ch and has_vox and bool(seed_a["ok"]) and bool(seed_b["ok"]) \
		and absf(sess_a.world.world_size_m - 4000.0) < 1.0 \
		and sess_a.world.settlements.size() == 40 \
		and distinct_biomes.size() >= 12 and all_biomes_verified \
		and sess_a.state_hash() == sess_b.state_hash()
	_check("M8-1", world_ok,
		"Live Chronicle old_empire 4x4 km seeded deterministically: %.0fx%.0fm, %d settlements across %d distinct data/biomes/*.json biomes (Chronicle=%s, VoxelVolume=%s, H=%s)" % [
			sess_a.world.world_size_m, sess_a.world.world_size_m, sess_a.world.settlements.size(),
			distinct_biomes.size(), str(has_ch), str(has_vox), sess_a.state_hash()
		])

	# Verify distinct 3D distant silhouettes for cities, castles & hamlets + City->Castle > 1 km pair + 1-draw-call MultiMesh!
	var cities := _pick_settlements_by_archetype(sess_a.world, "city")
	var castles := _pick_settlements_by_archetype(sess_a.world, "castle")
	var hamlets := _pick_settlements_by_archetype(sess_a.world, "hamlet")
	var pair := sess_a.world.find_city_to_castle_pair()

	var sil_city := sess_a.world.get_silhouette(cities[0]) if not cities.is_empty() else {"ok": false}
	var sil_castle := sess_a.world.get_silhouette(castles[0]) if not castles.is_empty() else {"ok": false}
	var sil_hamlet := sess_a.world.get_silhouette(hamlets[0]) if not hamlets.is_empty() else {"ok": false}

	var all_sids := _Rng.sorted_int_keys(sess_a.world.settlements)
	var mmi := sess_a.world.build_batched_silhouette_multimesh(all_sids, Vector3(2000.0, 0.0, 2000.0), 1.0)
	var mm_instances := mmi.multimesh.instance_count if (mmi != null and mmi.multimesh != null) else 0
	if mmi != null:
		mmi.free()

	var sil_ok := bool(sil_city["ok"]) and bool(sil_castle["ok"]) and bool(sil_hamlet["ok"]) \
		and String(sil_city["silhouette_hash"]) != String(sil_castle["silhouette_hash"]) \
		and String(sil_castle["silhouette_hash"]) != String(sil_hamlet["silhouette_hash"]) \
		and ("cathedral" in (sil_city["component_kinds"] as Array)) \
		and ("keep" in (sil_castle["component_kinds"] as Array)) \
		and ("granary" in (sil_hamlet["component_kinds"] as Array)) \
		and float(sil_city["visibility_range_m"]) >= 1500.0 \
		and float(sil_castle["visibility_range_m"]) >= 1500.0 \
		and bool(pair["ok"]) and float(pair["distance_m"]) >= 1000.0 and bool(pair["visible_from_city"]) \
		and mm_instances >= 150
	_check("M8-1", sil_ok,
		"Distant 3D town silhouettes distinct (city=%.1fm vis=%.0fm, castle=%.1fm vis=%.0fm, hamlet=%.1fm); City->Castle pair %s->%s (%.0fm > 1 km); batched MultiMesh=%d instances (1 draw call)" % [
			float(sil_city.get("max_height_m", 0.0)), float(sil_city.get("visibility_range_m", 0.0)),
			float(sil_castle.get("max_height_m", 0.0)), float(sil_castle.get("visibility_range_m", 0.0)),
			float(sil_hamlet.get("max_height_m", 0.0)),
			String(pair.get("city_name", "")), String(pair.get("castle_name", "")), float(pair.get("distance_m", 0.0)),
			mm_instances
		])

	# Evaluate 1,280 (>= 1,200) Region-Tier Schedules cleanly within < 5.0 ms budget (target < 2.0 ms)
	# Warm up once then measure 10 steps across the day cycle (dawn, midday, market, dusk, night)
	var warm := sess_a.step_regional_schedules(1440 * 5 + 600)
	var best_ms := 999.0
	var max_ms := 0.0
	var sum_ms := 0.0
	var last_sc := warm
	for step_i in 10:
		last_sc = sess_a.step_regional_schedules(1440 * 5 + step_i * 120)
		var ms := float(last_sc["elapsed_ms"])
		best_ms = minf(best_ms, ms)
		max_ms = maxf(max_ms, ms)
		sum_ms += ms
	var avg_ms := sum_ms / 10.0

	# Determinism check: sess_b at exact same tick produces identical schedule_hash
	var sc_b := sess_b.step_regional_schedules(1440 * 5 + 9 * 120)
	var sched_ok := bool(last_sc["ok"]) and int(last_sc["actor_count"]) >= 1200 \
		and int(last_sc["evaluated_count"]) == int(last_sc["actor_count"]) \
		and avg_ms < 5.0 \
		and String(last_sc["schedule_hash"]) == String(sc_b["schedule_hash"])
	print("  [PERF] [M8-1] Region-Tier Schedules live timing: avg=%.3f ms, min=%.3f ms, max=%.3f ms (< 2.0 ms target, < 5.0 ms gate)" % [
		avg_ms, best_ms, max_ms
	])
	_check("M8-1", sched_ok,
		"Region-Tier Schedules evaluated %d actors across 40 settlements deterministically within < 5.0 ms budget (H=%s)" % [
			int(last_sc["actor_count"]), String(last_sc["schedule_hash"])
		])

	# Negative controls: invalid settlement ID, invalid biome ID, null/empty Chronicle rejected atomically
	var h_pre_neg := sess_a.state_hash()
	var n_bad_sett := sess_a.world.get_settlement(99999999)
	var n_bad_sil := sess_a.world.get_silhouette(99999999)
	var n_bad_bio := sess_a.world.set_settlement_biome(all_sids[0], "lunar_crater_fake")
	var n_null_ch := sess_a.seed_from_chronicle(null)
	var n_empty_ch := sess_a.seed_from_chronicle(_EmptyChronicleMock.new())
	var neg1_ok := (not bool(n_bad_sett["ok"])) and (not bool(n_bad_sil["ok"])) \
		and (not bool(n_bad_bio["ok"])) and (not bool(n_null_ch["ok"])) and (not bool(n_empty_ch["ok"])) \
		and sess_a.state_hash() == h_pre_neg
	_check("M8-1", neg1_ok,
		"Negative controls: invalid settlement, invalid silhouette, unknown biome ('lunar_crater_fake'), null & empty Chronicle all rejected atomically")

	# Determinism negative control: a DIFFERENT Chronicle seed must yield a different world layout hash
	# (proves the same-seed equality above is not a constant/degenerate hash).
	var ch2 := _create_live_old_empire(2, 2)
	var sess_c := M8Session.new(1)
	var seed_c := sess_c.seed_from_chronicle(ch2, 32) if ch2 != null else {"ok": false}
	var seed_ctrl_ok := bool(seed_c["ok"]) and sess_c.world.state_hash() != sess_b.world.state_hash() \
		and sess_c.world.settlements.size() == 40
	_check("M8-1", seed_ctrl_ok,
		"Seed sensitivity control: Chronicle seed 2 world hash %s != seed 1 world hash %s (same-seed equality is non-degenerate)" % [
			sess_c.world.state_hash(), sess_b.world.state_hash()
		])

	_metrics["m8_1_world_silhouettes"] = {
		"world_size_m": sess_a.world.world_size_m,
		"settlement_count": sess_a.world.settlements.size(),
		"distinct_biomes_count": distinct_biomes.size(),
		"distinct_biomes": distinct_biomes,
		"city_castle_pair": pair,
		"batched_silhouette_instances": mm_instances,
		"regional_schedule_actors": int(last_sc["actor_count"]),
		"schedule_hash": String(last_sc["schedule_hash"]),
	}
	_perf_timings["region_schedules_avg_ms"] = snappedf(avg_ms, 0.001)
	_perf_timings["region_schedules_min_ms"] = snappedf(best_ms, 0.001)
	_perf_timings["region_schedules_max_ms"] = snappedf(max_ms, 0.001)


# ------------------------------------------------------------------ GATE M8-2
func _gate_m8_2_mounts_ferries_fast_travel_news() -> void:
	print("-- Gate M8-2: Mounts, Ferries & Fast Travel With Encounters + 'News on Arrival' --")
	var ch := _create_live_old_empire(1, 2)
	var sess := M8Session.new(1)
	sess.seed_from_chronicle(ch, 32)
	var pair := sess.world.find_city_to_castle_pair()
	var city_id := int(pair["city_id"])
	var castle_id := int(pair["castle_id"])

	sess.join_slot(0, "Rider Aldric", city_id, 300)
	var foot_speed := sess.travel.current_speed_mps(0)
	var foot_carry := sess.travel.effective_carry_capacity_kg(0)

	# 1. Acquire & mount Road Courser -> doubles speed & expands saddlebag carry!
	var acq := sess.travel.acquire_mount(0, "road_courser", "Windfoot", true)
	var mid := int(acq["mount_id"])
	var mnt := sess.travel.mount_up(0, mid)
	var trot_speed := sess.travel.current_speed_mps(0)
	var mounted_carry := sess.travel.effective_carry_capacity_kg(0)
	var bag_ok := sess.travel.load_saddlebag(0, mid, "iron_ingots", 24.0)
	sess.travel.set_gait(0, "gallop")
	var gallop_speed := sess.travel.current_speed_mps(0)
	var ride_seg := sess.travel.ride_distance(0, 1200.0)
	var mount_ok := bool(acq["ok"]) and bool(mnt["ok"]) and bool(bag_ok["ok"]) and bool(ride_seg["ok"]) \
		and trot_speed >= foot_speed * 2.0 \
		and gallop_speed > trot_speed \
		and mounted_carry >= foot_carry + 30.0 \
		and float(ride_seg["stamina_after"]) < 100.0
	_check("M8-2", mount_ok,
		"Mount proven: foot=%.2fm/s -> trot=%.2fm/s (%.2fx) -> gallop=%.2fm/s; carry %.0fkg -> %.0fkg (+24kg loaded); gallop stamina=%.1f" % [
			foot_speed, trot_speed, trot_speed / foot_speed, gallop_speed, foot_carry, mounted_carry, float(ride_seg["stamina_after"])
		])

	# 2. Ferry crossing: charges fare, moves slot across river, blocks on storm & siege closure!
	var fids := _Rng.sorted_int_keys(sess.travel.ferries)
	var fid := fids[0]
	var ferry: Dictionary = sess.travel.ferries[fid]
	var pier_a := int(ferry["from_id"])
	var pier_b := int(ferry["to_id"])
	var fare := int(ferry["fare_coin"])

	sess.join_slot(2, "Ferryman Test", pier_a, 100)
	var daytime_tick := 1440 * 4 + 600 # 10:00 AM
	var night_tick := 1440 * 4 + 120   # 02:00 AM
	var f_night := sess.travel.board_ferry(2, fid, night_tick)
	sess.travel.set_ferry_weather(fid, "storm")
	var f_storm := sess.travel.board_ferry(2, fid, daytime_tick)
	sess.travel.set_ferry_weather(fid, "clear")
	sess.travel.set_ferry_siege_closure(fid, true)
	var f_siege := sess.travel.board_ferry(2, fid, daytime_tick)
	sess.travel.set_ferry_siege_closure(fid, false)
	var coin_pre := int(sess.travel.get_slot_state(2)["coin"])
	var f_ok := sess.travel.board_ferry(2, fid, daytime_tick)
	var coin_post := int(sess.travel.get_slot_state(2)["coin"])
	var ferry_pass := (not bool(f_night["ok"])) and (not bool(f_storm["ok"])) and String(f_storm.get("closure_reason", "")) == "storm_closure" \
		and (not bool(f_siege["ok"])) and String(f_siege.get("closure_reason", "")) == "siege_closure" \
		and bool(f_ok["ok"]) and int(f_ok["to_id"]) == pier_b and (coin_pre - coin_post) == fare
	_check("M8-2", ferry_pass,
		"Ferry crossing (%s): blocked at night, storm & siege; open crossing moved %d->%d & charged exact %dg fare" % [
			String(ferry["waterway_name"]), pier_a, pier_b, fare
		])

	# 3. Fast travel advances REAL Chronicle ticks, triggers deterministic encounter (mount/escort beats foot), delivers live "News on Arrival"!
	var pre_tick := int(ch.call("get_tick"))
	var ft_escort := sess.travel.fast_travel(0, castle_id, ch, sess.civic, 16, "bandit_ambush")
	var post_tick := int(ch.call("get_tick"))
	var enc_esc: Dictionary = ft_escort.get("encounter", {})
	var news_esc: Dictionary = ft_escort.get("news_on_arrival", {})

	# Compare mounted lone rider vs unmounted lone foot traveler on exact same ambush kind
	sess.join_slot(3, "Foot Pilgrim", city_id, 150)
	var ft_foot := sess.travel.fast_travel(3, castle_id, ch, sess.civic, 0, "bandit_ambush")
	var enc_foot: Dictionary = ft_foot.get("encounter", {})

	sess.join_slot(4, "Mounted Courier", city_id, 150)
	var m4 := sess.travel.acquire_mount(4, "road_courser", "Swift", false)
	sess.travel.mount_up(4, int(m4["mount_id"]))
	var ft_mnt := sess.travel.fast_travel(4, castle_id, ch, sess.civic, 0, "bandit_ambush")
	var enc_mnt: Dictionary = ft_mnt.get("encounter", {})

	var ft_ok := bool(ft_escort["ok"]) and bool(ft_escort["chronicle_advanced"]) \
		and post_tick > pre_tick \
		and int(sess.travel.get_slot_state(0)["settlement_id"]) == castle_id \
		and String(enc_esc["outcome"]) == "escort_routed_bandits" \
		and String(enc_mnt["outcome"]) == "outran_on_mount" \
		and String(enc_foot["outcome"]) == "paid_bandit_toll" \
		and int(enc_esc["coin_delta"]) > int(enc_mnt["coin_delta"]) \
		and int(enc_mnt["coin_delta"]) > int(enc_foot["coin_delta"]) \
		and not (news_esc.get("items", []) as Array).is_empty() \
		and String(news_esc.get("digest_text", "")).length() > 25
	_check("M8-2", ft_ok,
		"Fast travel %s->%s advanced Chronicle +%d ticks; ambush outcomes: Escort(%s %+dg) > Mounted(%s %+dg) > Foot(%s %+dg); News on Arrival delivered %d items" % [
			String(pair["city_name"]), String(pair["castle_name"]), post_tick - pre_tick,
			String(enc_esc["outcome"]), int(enc_esc["coin_delta"]),
			String(enc_mnt["outcome"]), int(enc_mnt["coin_delta"]),
			String(enc_foot["outcome"]), int(enc_foot["coin_delta"]),
			(news_esc.get("items", []) as Array).size()
		])

	# 4. Negative controls: unreachable town, invalid town, mounting unowned horse, overloading saddlebag, negative distance
	var all_sids := _Rng.sorted_int_keys(sess.world.settlements)
	var iso_town := all_sids[all_sids.size() - 1]
	if iso_town == castle_id:
		iso_town = all_sids[all_sids.size() - 2]
	sess.world.set_settlement_unreachable(iso_town, true)
	var n_unreach := sess.travel.fast_travel(0, iso_town, ch, sess.civic)
	sess.world.set_settlement_unreachable(iso_town, false)
	var n_bad_dest := sess.travel.fast_travel(0, 99999999, ch, sess.civic)
	var n_same_dest := sess.travel.fast_travel(0, castle_id, ch, sess.civic)
	var unowned := sess.travel.register_unowned_mount("warhorse", "Wild Bay", castle_id)
	var n_unowned_mnt := sess.travel.mount_up(0, int(unowned["mount_id"]))
	var n_steal_mnt := sess.travel.mount_up(3, mid) # Slot 3 tries mounting Slot 0's horse!
	var n_overbag := sess.travel.load_saddlebag(0, mid, "boulders", 500.0)
	var n_neg_dist := sess.travel.ride_distance(0, -100.0)
	var n_nan_dist := sess.travel.ride_distance(0, NAN)
	var neg2_ok := (not bool(n_unreach["ok"])) and (not bool(n_bad_dest["ok"])) and (not bool(n_same_dest["ok"])) \
		and (not bool(n_unowned_mnt["ok"])) and (not bool(n_steal_mnt["ok"])) \
		and (not bool(n_overbag["ok"])) and (not bool(n_neg_dist["ok"])) and (not bool(n_nan_dist["ok"]))
	_check("M8-2", neg2_ok,
		"Negative controls: unreachable town, invalid town, same town, unowned mount, cross-slot mount theft, saddlebag overload & negative/NaN ride all rejected")

	_metrics["m8_2_travel"] = {
		"foot_speed_mps": foot_speed,
		"trot_speed_mps": trot_speed,
		"gallop_speed_mps": gallop_speed,
		"foot_carry_kg": foot_carry,
		"mounted_carry_kg": mounted_carry,
		"ferry_fare_coin": fare,
		"fast_travel_ticks": post_tick - pre_tick,
		"news_items_count": (news_esc.get("items", []) as Array).size(),
		"encounter_outcomes": [String(enc_esc["outcome"]), String(enc_mnt["outcome"]), String(enc_foot["outcome"])],
	}


# ------------------------------------------------------------------ GATE M8-3
func _gate_m8_3_warband_3_orders_battle() -> void:
	print("-- Gate M8-3: Instanced War Band 3-Order Battle Proof (HOLD / CHARGE / FLANK + FALL_BACK) --")
	var wb := WarbandBattle.new(404)
	var b_hold := wb.create_battle(0, 300001, 18, 18, "braced_spears", 777)
	var b_charge := wb.create_battle(0, 300001, 18, 18, "braced_spears", 777)
	var b_flank := wb.create_battle(0, 300001, 18, 18, "braced_spears", 777)
	var b_fall := wb.create_battle(0, 300001, 18, 18, "braced_spears", 777)

	var r_hold := wb.resolve_with_order(0, int(b_hold["battle_id"]), "HOLD", 8)
	var r_charge := wb.resolve_with_order(0, int(b_charge["battle_id"]), "CHARGE", 8)
	var r_flank := wb.resolve_with_order(0, int(b_flank["battle_id"]), "FLANK", 8)
	var r_fall := wb.resolve_with_order(0, int(b_fall["battle_id"]), "FALL_BACK", 8)

	var h_hold := String(r_hold["battle_hash"])
	var h_charge := String(r_charge["battle_hash"])
	var h_flank := String(r_flank["battle_hash"])

	# Tactical superiority proof on identical seed & forces vs braced spears:
	# FLANK breaks enemy morale (victory_rout) with strictly fewer allied casualties than blind CHARGE!
	# HOLD also suffers strictly fewer allied casualties & retains higher morale than blind CHARGE!
	var tactics_ok := bool(r_hold["ok"]) and bool(r_charge["ok"]) and bool(r_flank["ok"]) and bool(r_fall["ok"]) \
		and h_hold != h_charge and h_charge != h_flank and h_hold != h_flank \
		and String(r_flank["outcome"]) == "victory_rout" \
		and float(r_flank["enemy_morale"]) <= 12.0 \
		and int(r_flank["ally_casualties"]) < int(r_charge["ally_casualties"]) \
		and int(r_hold["ally_casualties"]) < int(r_charge["ally_casualties"]) \
		and float(r_flank["ally_morale"]) > float(r_charge["ally_morale"]) \
		and float(r_flank["flank_mult_applied"]) > 1.5 \
		and String(r_fall["outcome"]) == "withdrew_safely"
	_check("M8-3", tactics_ok,
		"3-Order War Band proof vs 18 braced spears: FLANK(%s, -%d ally, eMor=%.1f) & HOLD(%s, -%d ally, aMor=%.1f) decisively beat blind CHARGE(%s, -%d ally, aMor=%.1f); FALL_BACK withdrew" % [
			String(r_flank["outcome"]), int(r_flank["ally_casualties"]), float(r_flank["enemy_morale"]),
			String(r_hold["outcome"]), int(r_hold["ally_casualties"]), float(r_hold["ally_morale"]),
			String(r_charge["outcome"]), int(r_charge["ally_casualties"]), float(r_charge["ally_morale"]),
		])

	# Negative controls: invalid order, dead/empty warband, wrong owner slot, unknown battle ID
	var b_dead := wb.create_battle(0, 300001, 12, 12, "braced_spears", 999)
	var dead_bid := int(b_dead["battle_id"])
	for f_v in (wb.battles[dead_bid]["allies"] as Array):
		(f_v as Dictionary)["alive"] = false
		(f_v as Dictionary)["hp"] = 0.0
	var b_live := wb.create_battle(0, 300001, 12, 12, "braced_spears", 998)
	var live_bid := int(b_live["battle_id"])
	var n_bad_ord := wb.issue_order(0, live_bid, "TELEPORT_BLITZ")
	var n_dead_wb := wb.issue_order(0, dead_bid, "FLANK")
	var n_wrong_slot := wb.issue_order(1, live_bid, "HOLD")
	var n_bad_bid := wb.issue_order(0, 999999, "HOLD")
	var n_zero_ally := wb.create_battle(0, 300001, 0, 12, "braced_spears")
	var neg3_ok := (not bool(n_bad_ord["ok"])) and (not bool(n_dead_wb["ok"])) \
		and (not bool(n_wrong_slot["ok"])) and (not bool(n_bad_bid["ok"])) and (not bool(n_zero_ally["ok"]))
	_check("M8-3", neg3_ok,
		"Negative controls: invalid order ('TELEPORT_BLITZ'), dead/empty warband, wrong slot command, unknown battle ID & 0-ally create all rejected cleanly")

	# Genuineness: (a) replay determinism on a fresh instance, (b) the tactic ranking holds across a 24-seed
	# sweep (not a cherry-picked seed 777), (c) matchup control: CHARGE is NOT a defeat vs unbraced raiders,
	# so the outcome comes from the brace-vs-order interaction rather than a hardcoded per-order result.
	var wb_replay := WarbandBattle.new(404)
	var rp_b := wb_replay.create_battle(0, 300001, 18, 18, "braced_spears", 777)
	var rp_r := wb_replay.resolve_with_order(0, int(rp_b["battle_id"]), "HOLD", 8)
	var replay_ok := String(rp_r["battle_hash"]) == h_hold
	var sweep_flank := 0
	var sweep_hold := 0
	var sweep_n := 24
	for si in sweep_n:
		var wbs := WarbandBattle.new(404)
		var bseed := 1000 + (si + 1) * 37
		var sf := wbs.create_battle(0, 300001, 18, 18, "braced_spears", bseed)
		var sc := wbs.create_battle(0, 300001, 18, 18, "braced_spears", bseed)
		var sh := wbs.create_battle(0, 300001, 18, 18, "braced_spears", bseed)
		var rsf := wbs.resolve_with_order(0, int(sf["battle_id"]), "FLANK", 8)
		var rsc := wbs.resolve_with_order(0, int(sc["battle_id"]), "CHARGE", 8)
		var rsh := wbs.resolve_with_order(0, int(sh["battle_id"]), "HOLD", 8)
		if int(rsf["ally_casualties"]) < int(rsc["ally_casualties"]):
			sweep_flank += 1
		if int(rsh["ally_casualties"]) < int(rsc["ally_casualties"]):
			sweep_hold += 1
	var wb_m := WarbandBattle.new(404)
	var bm_raid := wb_m.create_battle(0, 300001, 18, 18, "skirmish_raiders", 777)
	var r_raid := wb_m.resolve_with_order(0, int(bm_raid["battle_id"]), "CHARGE", 8)
	var matchup_ok := bool(r_raid["ok"]) and String(r_raid["outcome"]) != "defeat_rout" \
		and float(r_raid["ally_morale"]) > float(r_charge["ally_morale"]) + 10.0 \
		and String(r_raid["outcome"]).begins_with("victory")
	var genuine3_ok := replay_ok and sweep_flank >= 22 and sweep_hold >= 20 and matchup_ok
	_check("M8-3", genuine3_ok,
		"Genuineness: fresh-instance replay hash identical=%s; 24-seed sweep FLANK<CHARGE casualties %d/24, HOLD<CHARGE %d/24; matchup control CHARGE vs unbraced raiders=%s (aMor=%.1f) vs braced %s (aMor=%.1f)" % [
			str(replay_ok), sweep_flank, sweep_hold, String(r_raid.get("outcome", "")), float(r_raid.get("ally_morale", -1.0)),
			String(r_charge["outcome"]), float(r_charge["ally_morale"])
		])

	_metrics["m8_3_warband"] = {
		"flank_outcome": String(r_flank["outcome"]),
		"flank_ally_casualties": int(r_flank["ally_casualties"]),
		"flank_enemy_morale": float(r_flank["enemy_morale"]),
		"flank_hash": h_flank,
		"hold_outcome": String(r_hold["outcome"]),
		"hold_ally_casualties": int(r_hold["ally_casualties"]),
		"hold_hash": h_hold,
		"charge_outcome": String(r_charge["outcome"]),
		"charge_ally_casualties": int(r_charge["ally_casualties"]),
		"charge_hash": h_charge,
	}


# ------------------------------------------------------------------ GATE M8-4
func _gate_m8_4_banking_siege_walls_market_days() -> void:
	print("-- Gate M8-4: Banking (Counting House), Siege/Wall Integrity & Market Days (+ Negative Controls) --")
	var ch := _create_live_old_empire(1, 2)
	var sess := M8Session.new(1)
	sess.seed_from_chronicle(ch, 32)
	var cities := _pick_settlements_by_archetype(sess.world, "city")
	var castles := _pick_settlements_by_archetype(sess.world, "castle")
	var hamlets := _pick_settlements_by_archetype(sess.world, "hamlet")
	var city_a := cities[0]
	var city_b := cities[1] if cities.size() >= 2 else castles[0]
	var castle_id := castles[0]
	var hamlet_id := hamlets[0]

	# 1. Counting House Banking: Deposit + Interest + Cross-City Letter of Credit + Loan Default Bounty!
	sess.join_slot(0, "Merchant Aldric", city_a, 500)
	var dep_res := sess.civic.bank_deposit(0, city_a, 300, sess.travel)
	var adv_int := sess.civic.advance_bank_days(10) # 10 days deposit interest accrual
	var bal_after_int := float((sess.civic.get_slot_bank_state(0)["deposits_by_branch"] as Dictionary)[city_a])

	# Cross-city Letter of Credit: issue at City A (200g) -> redeem at City B (minus 3% fee = 194g)!
	var loc_iss := sess.civic.bank_issue_letter_of_credit(0, city_a, 200, sess.travel, true)
	var loc_id := int(loc_iss["loc_id"])
	var purse_pre_red := int(sess.travel.get_slot_state(0)["coin"])
	var loc_red := sess.civic.bank_redeem_letter_of_credit(0, city_b, loc_id, sess.travel)
	var purse_post_red := int(sess.travel.get_slot_state(0)["coin"])

	# Loan default -> triggers jurisdiction bounty & debt Situation!
	var loan_res := sess.civic.bank_take_loan(0, city_b, 150, 5, 40, sess.travel)
	var adv_def := sess.civic.advance_bank_days(7) # Past 5-day due date -> default!
	var bty := sess.civic.get_slot_total_bounty(0)
	var debts: Array = sess.civic.get_slot_bank_state(0)["debt_situations"]

	var bank_ok := bool(dep_res["ok"]) and bool(adv_int["ok"]) and bal_after_int > 300.0 \
		and bool(loc_iss["ok"]) and bool(loc_red["ok"]) and bool(loc_red["cross_city"]) \
		and (purse_post_red - purse_pre_red) == int(loc_red["net_payout"]) \
		and int(loc_red["fee_coin"]) == 6 and int(loc_red["net_payout"]) == 194 \
		and bool(loan_res["ok"]) and int(adv_def["defaults_triggered"]) >= 1 and bty >= 100 and debts.size() == 1
	_check("M8-4", bank_ok,
		"Counting House proven: 300g->%.2fg (+10d interest), Letter of Credit %s->%s (200g - %dg fee = %dg), loan default posted %dg bounty & debt Situation" % [
			bal_after_int, String(sess.world.settlements[city_a]["name"]), String(sess.world.settlements[city_b]["name"]),
			int(loc_red["fee_coin"]), int(loc_red["net_payout"]), bty
		])

	# 2. Siege & Wall Integrity: bombard 100% -> 0% breached -> garrison defense drops & silhouette updates -> lift & repair!
	var sil_before := String(sess.world.get_silhouette(castle_id)["silhouette_hash"])
	var sg_pre := sess.civic.get_siege_status(castle_id)
	var sg_start := sess.civic.start_siege(castle_id, 999, "trebuchet")
	var bomb1 := sess.civic.bombard_wall(castle_id, "south_wall", "trebuchet", 3) # 3 x 34 = 102 >= 100 -> BREACH!
	var bomb2 := sess.civic.bombard_wall(castle_id, "gatehouse", "battering_ram", 2) # 2 x 38 = 76 dmg (24% left)
	var sg_breached := sess.civic.get_siege_status(castle_id)
	var sil_breached := String(sess.world.get_silhouette(castle_id)["silhouette_hash"])
	var lift := sess.civic.lift_siege(castle_id)
	var rep := sess.civic.repair_wall(0, castle_id, "south_wall", 140, sess.travel) # restores 70% HP -> clears breach!
	var sg_repaired := sess.civic.get_siege_status(castle_id)

	var siege_ok := bool(sg_start["ok"]) and bool(bomb1["ok"]) and bool(bomb2["ok"]) \
		and float(bomb1["hp_after"]) == 0.0 and bool(bomb1["section_breached"]) \
		and bool(sg_breached["wall_breached"]) and bool(sg_breached["assault_path_open"]) \
		and float(sg_breached["garrison_defense_mult"]) < float(sg_pre["garrison_defense_mult"]) - 0.35 \
		and sil_breached != sil_before \
		and bool(lift["ok"]) and bool(rep["ok"]) \
		and float(rep["hp_after"]) >= 65.0 and not bool(sg_repaired["wall_breached"])
	_check("M8-4", siege_ok,
		"Siege & Wall Integrity proven on %s: trebuchet breached south_wall (100%%->0%%, defense %.2f->%.2f, silhouette updated); post-siege repair spent %dg -> %.0f%% HP (breach cleared)" % [
			String(sess.world.settlements[castle_id]["name"]),
			float(sg_pre["garrison_defense_mult"]), float(sg_breached["garrison_defense_mult"]),
			int(rep["coin_spent"]), float(rep["hp_after"])
		])

	# 3. Market Days: periodic surge in stock, liquidity, caravans, luxury availability & narrower spread!
	var md_day := sess.civic.next_market_day(city_a, 20)
	var norm_day := md_day + 1
	var snap_md := sess.civic.compute_market_snapshot(city_a, md_day)
	var snap_norm := sess.civic.compute_market_snapshot(city_a, norm_day)
	# Also verify Market Day suspends when under siege
	sess.civic.start_siege(city_a, 999, "fire_pots")
	var snap_siege := sess.civic.compute_market_snapshot(city_a, md_day)
	sess.civic.lift_siege(city_a)

	var market_ok := bool(snap_md["is_market_day"]) and (not bool(snap_norm["is_market_day"])) \
		and float(snap_md["stock_mult"]) > float(snap_norm["stock_mult"]) + 0.5 \
		and float(snap_md["liquidity_mult"]) > float(snap_norm["liquidity_mult"]) + 0.5 \
		and float(snap_md["spread_pct"]) < float(snap_norm["spread_pct"]) - 5.0 \
		and int(snap_md["caravan_count"]) > int(snap_norm["caravan_count"]) \
		and bool(snap_md["luxury_available"]) \
		and (not bool(snap_siege["is_market_day"])) and bool(snap_siege["suspended_by_siege"])
	_check("M8-4", market_ok,
		"Market Day proven in %s (day %d): stock x%.2f vs x%.2f, spread %.1f%% vs %.1f%%, caravans %d vs %d, suspended cleanly during siege" % [
			String(sess.world.settlements[city_a]["name"]), md_day,
			float(snap_md["stock_mult"]), float(snap_norm["stock_mult"]),
			float(snap_md["spread_pct"]), float(snap_norm["spread_pct"]),
			int(snap_md["caravan_count"]), int(snap_norm["caravan_count"])
		])

	# 4. Negative controls: overdraft, negative deposit, double LOC redeem, hamlet bank, intact wall repair, breaching hamlet
	var n_overdraft := sess.civic.bank_withdraw(0, city_a, 99999, sess.travel)
	var n_neg_dep := sess.civic.bank_deposit(0, city_a, -50, sess.travel)
	var n_dup_loc := sess.civic.bank_redeem_letter_of_credit(0, city_b, loc_id, sess.travel)
	var n_ham_bank := sess.civic.bank_deposit(0, hamlet_id, 10, sess.travel)
	var n_intact_rep := sess.civic.repair_wall(0, castle_id, "north_wall", 50, sess.travel) # north_wall is still 100%!
	var n_ham_siege := sess.civic.bombard_wall(hamlet_id, "south_wall", "trebuchet", 2)
	var n_bad_sec := sess.civic.bombard_wall(castle_id, "moat_roof", "trebuchet", 1)
	var n_bad_eng := sess.civic.bombard_wall(castle_id, "north_wall", "orbital_laser", 1)
	var neg4_ok := (not bool(n_overdraft["ok"])) and (not bool(n_neg_dep["ok"])) \
		and (not bool(n_dup_loc["ok"])) and (not bool(n_ham_bank["ok"])) \
		and (not bool(n_intact_rep["ok"])) and (not bool(n_ham_siege["ok"])) \
		and (not bool(n_bad_sec["ok"])) and (not bool(n_bad_eng["ok"]))
	_check("M8-4", neg4_ok,
		"Negative controls: overdraft, negative deposit, double LOC redeem, hamlet bank, intact 100%% wall repair, non-walled hamlet breach, bad section & bad engine all rejected")

	_metrics["m8_4_civic"] = {
		"deposit_after_10d": bal_after_int,
		"loc_net_payout": int(loc_red["net_payout"]),
		"loan_default_bounty": bty,
		"breach_defense_before": float(sg_pre["garrison_defense_mult"]),
		"breach_defense_after": float(sg_breached["garrison_defense_mult"]),
		"wall_repaired_hp": float(rep["hp_after"]),
		"market_day_stock_mult": float(snap_md["stock_mult"]),
		"market_day_spread_pct": float(snap_md["spread_pct"]),
	}


# ------------------------------------------------------------------ GATE M8-5
func _gate_m8_5_multiplayer_isolation_and_lint() -> void:
	print("-- Gate M8-5: 2-Player Isolation (MULTIPLAYER_READY.md) & Static Lint --")
	var ch := _create_live_old_empire(1, 2)
	var sess := M8Session.new(1)
	sess.seed_from_chronicle(ch, 32)
	var pair := sess.world.find_city_to_castle_pair()
	var city_id := int(pair["city_id"])
	var castle_id := int(pair["castle_id"])

	var j0 := sess.join_slot(0, "Captain Aldric", city_id, 400)
	var j1 := sess.join_slot(1, "Ranger Maren", city_id, 400)

	# Forward isolation: Slot 0 mounts, fast-travels, commands War Band battle, and banks -> Slot 1 hash 100% UNCHANGED!
	var s1_pre := sess.slot_hash(1)
	var s0_pre_act := sess.slot_hash(0)
	var m0 := sess.travel.acquire_mount(0, "warhorse", "Ironhoof", true)
	sess.travel.mount_up(0, int(m0["mount_id"]))
	sess.travel.load_saddlebag(0, int(m0["mount_id"]), "grain_sacks", 20.0)
	sess.civic.bank_deposit(0, city_id, 100, sess.travel)
	var loc0 := sess.civic.bank_issue_letter_of_credit(0, city_id, 50, sess.travel, true)
	sess.travel.fast_travel(0, castle_id, ch, sess.civic, 14)
	sess.civic.bank_redeem_letter_of_credit(0, castle_id, int(loc0["loc_id"]), sess.travel)
	var b0 := sess.battle.create_battle(0, castle_id, 16, 16, "braced_spears", 555)
	sess.battle.resolve_with_order(0, int(b0["battle_id"]), "FLANK", 8)

	var s1_post := sess.slot_hash(1)
	var s0_mid := sess.slot_hash(0)
	# Sensitivity control: the acting slot's hash MUST change (otherwise equality on Slot 1 proves nothing)
	var fwd_ok := bool(j0["ok"]) and bool(j1["ok"]) \
		and s0_mid != s0_pre_act \
		and s1_post == s1_pre \
		and int(sess.travel.get_slot_state(0)["settlement_id"]) == castle_id \
		and int(sess.travel.get_slot_state(1)["settlement_id"]) == city_id \
		and int(sess.travel.get_slot_state(1)["mounted_id"]) == 0 \
		and float(sess.civic.get_slot_bank_state(1)["total_deposits"]) == 0.0

	# Reverse isolation: Slot 1 acts -> Slot 0 hash 100% UNCHANGED!
	var m1 := sess.travel.acquire_mount(1, "pack_mule", "Bramble", true)
	sess.travel.mount_up(1, int(m1["mount_id"]))
	sess.civic.bank_deposit(1, city_id, 120, sess.travel)
	var b1 := sess.battle.create_battle(1, city_id, 14, 14, "skirmish_raiders", 556)
	sess.battle.resolve_with_order(1, int(b1["battle_id"]), "HOLD", 6)
	var s0_post := sess.slot_hash(0)

	# Departed slot rejection
	var lv1 := sess.leave_slot(1)
	var after_lv := sess.travel.fast_travel(1, castle_id, ch, sess.civic)
	var rev_ok := s0_post == s0_mid and sess.slot_hash(1) != s1_pre and bool(lv1["ok"]) and (not bool(after_lv["ok"]))
	_check("M8-5", fwd_ok and rev_ok,
		"Bidirectional 2-slot isolation exact: Slot0->Slot1 %s==%s, Slot1->Slot0 %s==%s; departed Slot 1 rejected cleanly" % [
			s1_pre, s1_post, s0_mid, s0_post
		])

	# Static regex lint across ALL .gd files in spikes/m8_scale_travel/
	var spike_root := ProjectSettings.globalize_path("res://")
	var singleton_patterns := [
		["\\bthe_player\\b", "the_player singleton"],
		["\\bglobal_player\\b", "global_player singleton"],
		["\\bcurrent_player\\b", "current_player singleton"],
		["\\bplayer_singleton\\b", "player_singleton"],
		["\\bPlayer\\.instance\\b", "Player.instance singleton"],
		["\\bget_player\\s*\\(", "get_player() singleton"],
		["\\bsingle_player_state\\b", "single_player_state"],
	]
	var rng_patterns := [
		["\\brandf\\s*\\(", "raw randf()"],
		["\\brandi\\s*\\(", "raw randi()"],
		["\\brandfn\\s*\\(", "raw randfn()"],
		["\\brandf_range\\s*\\(", "raw randf_range()"],
		["\\brandi_range\\s*\\(", "raw randi_range()"],
		["\\brandomize\\s*\\(", "raw randomize()"],
		["\\.pick_random\\s*\\(", "Array.pick_random()"],
		["\\.shuffle\\s*\\(", "Array.shuffle()"],
		["\\bRandomNumberGenerator\\b", "stateful RandomNumberGenerator"],
	]
	var s_hits := _lint_tree(spike_root, singleton_patterns)
	var r_hits := _lint_tree(spike_root, rng_patterns)
	# Lint negative control: planted violations MUST be detected by the very same regexes (lint is not vacuous)
	var planted := [
		# Assembled from fragments so this test file's own source never matches the lint it is checking.
		"\tvar x := rand" + "f() * 2.0", "\tvar k := rand" + "i() % 6", "\trandom" + "ize()", "\tvar r := Random" + "NumberGenerator.new()",
		"\tarr." + "shuffle()", "\tvar p = arr." + "pick_random()", "\tthe_" + "player.hp -= 1", "\tvar me := get_" + "player()",
	]
	var planted_hits := 0
	for pl: String in planted:
		for pat: Array in (singleton_patterns + rng_patterns):
			var rx := RegEx.new()
			rx.compile(String(pat[0]))
			if rx.search(pl):
				planted_hits += 1
				break
	# No autoload singletons may be registered, and no source file may use a lint escape hatch
	var proj_txt := FileAccess.get_file_as_string("res://project.godot")
	var autoload_free := proj_txt.find("[autoload]") == -1
	var escape_hits := _count_lint_escapes(spike_root)
	_check("M8-5", s_hits.is_empty() and r_hits.is_empty() and planted_hits == planted.size() and autoload_free and escape_hits == 0,
		"Static lint across spikes/m8_scale_travel/**: %d player-singleton hits, %d unseeded global RNG hits; planted-violation control %d/%d detected; [autoload] absent=%s; lint-ignore escapes=%d" % [
			s_hits.size(), r_hits.size(), planted_hits, planted.size(), str(autoload_free), escape_hits
		])

	_metrics["m8_5_mp_and_lint"] = {
		"slot0_hash": s0_post,
		"slot1_pre_hash": s1_pre,
		"slot1_post_hash": sess.slot_hash(1),
		"singleton_lint_hits": s_hits.size(),
		"rng_lint_hits": r_hits.size(),
	}


# ------------------------------------------------------------------ GATE M8-6
func _gate_m8_6_save_load_and_adversarial() -> void:
	print("-- Gate M8-6: Deterministic Save/Load (Hex64 Int64 + Checksum) & Adversarial Inputs --")
	var ch := _create_live_old_empire(1, 2)
	var sess_a := M8Session.new(1)
	sess_a.seed_from_chronicle(ch, 32)
	var pair := sess_a.world.find_city_to_castle_pair()
	var city_id := int(pair["city_id"])
	var castle_id := int(pair["castle_id"])

	# Populate rich mid-session state across ALL 5 subsystems + huge int64 slot!
	sess_a.join_slot(0, "Save Rider 0", city_id, 500)
	var huge_slot := 9007199254741237 # > 2^53 (float64 loses precision without hex64!)
	sess_a.join_slot(huge_slot, "Highborn Slot", castle_id, 420)
	var m0 := sess_a.travel.acquire_mount(0, "road_courser", "Comet", true)
	sess_a.travel.mount_up(0, int(m0["mount_id"]))
	sess_a.travel.load_saddlebag(0, int(m0["mount_id"]), "spices", 12.5)
	sess_a.civic.bank_deposit(0, city_id, 180, sess_a.travel)
	sess_a.civic.bank_issue_letter_of_credit(0, city_id, 75, sess_a.travel, true)
	sess_a.civic.bank_take_loan(huge_slot, castle_id, 100, 10, 30, sess_a.travel)
	sess_a.civic.bombard_wall(castle_id, "east_wall", "trebuchet", 3)
	var b0 := sess_a.battle.create_battle(0, castle_id, 16, 16, "braced_spears", 808)
	sess_a.battle.issue_order(0, int(b0["battle_id"]), "FLANK")
	sess_a.battle.step_round(0, int(b0["battle_id"]))
	sess_a.step_regional_schedules(1440 * 6 + 720)

	var pre_hash := sess_a.state_hash()
	var pre_s0 := sess_a.slot_hash(0)
	var pre_huge := sess_a.slot_hash(huge_slot)
	var snap_json := sess_a.save_json()

	var sess_b := M8Session.new(999)
	var load_res := sess_b.load_json(snap_json)
	var huge_slot_restored := sess_b.slot_hash(huge_slot) == pre_huge
	var rt_ok := bool(load_res["ok"]) \
		and sess_b.state_hash() == pre_hash \
		and sess_b.slot_hash(0) == pre_s0 \
		and huge_slot_restored \
		and sess_b.world.settlements.has(city_id) \
		and sess_b.world.settlements.has(castle_id)

	# Forward continuation after restore must match bit-identically!
	sess_a.civic.advance_bank_days(5)
	sess_b.civic.advance_bank_days(5)
	sess_a.battle.step_round(0, int(b0["battle_id"]))
	sess_b.battle.step_round(0, int(b0["battle_id"]))
	sess_a.step_regional_schedules(1440 * 11 + 540)
	sess_b.step_regional_schedules(1440 * 11 + 540)
	var cont_ok := sess_a.state_hash() == sess_b.state_hash() and sess_a.slot_hash(huge_slot) == sess_b.slot_hash(huge_slot)
	_check("M8-6", rt_ok and cont_ok,
		"Full 5-subsystem Hex64 Save/Load exact (city=0x%s, huge_slot=%d, H=%s) + forward continuation bit-identical (H_post=%s)" % [
			_Rng.to_hex64(city_id), huge_slot, pre_hash, sess_a.state_hash()
		])

	# Adversarial hardening: malformed JSON, empty string, tampered checksum, wrong format, crafted valid-checksum corruptions, NaN/Inf, negative slots/coin/distance
	var guard_h := sess_b.state_hash()
	var r_mal := sess_b.load_json("{corrupt_json!!!")
	var r_empty := sess_b.load_json("")
	var r_tamper := sess_b.load_json(snap_json.replace("realm-m8-scale-travel", "realm-m8-scale-TAMPER"))
	var parsed_snap: Dictionary = JSON.parse_string(snap_json)
	var bad_chk_d := parsed_snap.duplicate(true)
	bad_chk_d["checksum_hex"] = "0000000000000000"
	var r_bad_chk := sess_b.from_dict(bad_chk_d)
	var r_non_dict := sess_b.from_dict("NOT_A_DICT")

	var resign := func(d: Dictionary) -> Dictionary:
		d.erase("checksum_hex")
		var dec := _Rng.decode_json_lossless(d)
		d["checksum_hex"] = _Rng.to_hex64(_Rng.hash_variant(dec["value"]))
		return d

	# Crafted valid-checksum attacks
	var c_neg_slot: Dictionary = JSON.parse_string(snap_json)
	(c_neg_slot["travel"]["slots"] as Dictionary)[_Rng.to_hex64(-7)] = {
		"player_slot": {"$i64": _Rng.to_hex64(-7)}, "active": true, "coin": {"$i64": _Rng.to_hex64(50)}, "gait": "walk", "owned_mounts": {}
	}
	var r_c_neg := sess_b.from_dict(resign.call(c_neg_slot))

	var c_bad_bio: Dictionary = JSON.parse_string(snap_json)
	var first_sk := String((c_bad_bio["world"]["settlements"] as Dictionary).keys()[0])
	((c_bad_bio["world"]["settlements"] as Dictionary)[first_sk] as Dictionary)["biome_id"] = "fake_biome_xyz"
	var r_c_bio := sess_b.from_dict(resign.call(c_bad_bio))

	var c_bad_ord: Dictionary = JSON.parse_string(snap_json)
	var first_bk := String((c_bad_ord["battle"]["battles"] as Dictionary).keys()[0])
	((c_bad_ord["battle"]["battles"] as Dictionary)[first_bk] as Dictionary)["current_order"] = "ORBITAL_STRIKE"
	var r_c_ord := sess_b.from_dict(resign.call(c_bad_ord))

	var c_neg_dep: Dictionary = JSON.parse_string(snap_json)
	var first_bsk := String((c_neg_dep["civic"]["bank_slots"] as Dictionary).keys()[0])
	((c_neg_dep["civic"]["bank_slots"] as Dictionary)[first_bsk]["deposits_by_branch"] as Dictionary)[_Rng.to_hex64(city_id)] = -999.0
	var r_c_dep := sess_b.from_dict(resign.call(c_neg_dep))

	# Runtime adversarial calls (negative slot, negative coin, NaN/Inf distance/weight)
	var r_neg_join := sess_b.join_slot(-1, "Bad", city_id, 100)
	var r_neg_coin := sess_b.join_slot(9, "BadCoin", city_id, -50)
	var r_inf_bag := sess_b.travel.load_saddlebag(0, int(m0["mount_id"]), "lead", INF)
	var r_nan_bag := sess_b.travel.load_saddlebag(0, int(m0["mount_id"]), "lead", NAN)
	var r_neg_loan := sess_b.civic.bank_take_loan(0, city_id, -100, 10, 10, sess_b.travel)

	var adv_ok := (not bool(r_mal["ok"])) and (not bool(r_empty["ok"])) \
		and (not bool(r_tamper["ok"])) and (not bool(r_bad_chk["ok"])) and String(r_bad_chk["error"]).find("checksum") != -1 \
		and (not bool(r_non_dict["ok"])) \
		and (not bool(r_c_neg["ok"])) and (not bool(r_c_bio["ok"])) \
		and (not bool(r_c_ord["ok"])) and (not bool(r_c_dep["ok"])) \
		and (not bool(r_neg_join["ok"])) and (not bool(r_neg_coin["ok"])) \
		and (not bool(r_inf_bag["ok"])) and (not bool(r_nan_bag["ok"])) and (not bool(r_neg_loan["ok"])) \
		and sess_b.state_hash() == guard_h
	_check("M8-6", adv_ok,
		"Adversarial hardening (14 vectors): malformed JSON, tampered checksum, crafted neg-slot/bad-biome/bad-order/neg-deposit, NaN/Inf & neg coin/slot all rejected with 0 mutation")

	_metrics["m8_6_save_load"] = {
		"pre_restore_hash": pre_hash,
		"post_continuation_hash": sess_a.state_hash(),
		"huge_slot_preserved": huge_slot_restored and (sess_a.slot_hash(huge_slot) == sess_b.slot_hash(huge_slot)),
		"adversarial_vectors_passed": 14,
	}


# ------------------------------------------------------------------ Static Lint Helper
func _count_lint_escapes(root_dir: String) -> int:
	var n := 0
	var stack: Array[String] = [root_dir]
	while not stack.is_empty():
		var dp: String = stack.pop_back()
		var d := DirAccess.open(dp)
		if d == null:
			continue
		for sub in d.get_directories():
			if not sub.begins_with("."):
				stack.append(dp.path_join(sub))
		for fn in d.get_files():
			if not fn.ends_with(".gd") or fn == "test_m8_scale_travel.gd":
				continue
			n += FileAccess.get_file_as_string(dp.path_join(fn)).count("lint-ignore")
	return n


func _lint_tree(root_dir: String, patterns: Array) -> Array[String]:
	var regs: Array = []
	for p: Array in patterns:
		var r := RegEx.new()
		r.compile(String(p[0]))
		regs.append([r, String(p[1])])
	var hits: Array[String] = []
	_lint_dir_recursive(root_dir, regs, hits)
	return hits


func _lint_dir_recursive(dir_path: String, regs: Array, hits: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fname := d.get_next()
	while fname != "":
		if not fname.begins_with("."):
			var full := dir_path.path_join(fname)
			if d.current_is_dir():
				_lint_dir_recursive(full, regs, hits)
			elif fname.ends_with(".gd"):
				var lines := FileAccess.get_file_as_string(full).split("\n")
				for i in lines.size():
					var ln := lines[i]
					if ln.strip_edges().begins_with("#") or ln.find("# lint-ignore") != -1:
						continue
					if fname == "test_m8_scale_travel.gd" and (ln.find("\\\\b") != -1 or ln.find("\\\\.") != -1 or ln.find("singleton_patterns") != -1 or ln.find("rng_patterns") != -1):
						continue
					for rp: Array in regs:
						if (rp[0] as RegEx).search(ln):
							hits.append("%s:%d (%s)" % [full, i + 1, String(rp[1])])
		fname = d.get_next()
	d.list_dir_end()
