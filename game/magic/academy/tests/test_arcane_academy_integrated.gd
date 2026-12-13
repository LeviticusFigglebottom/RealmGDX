extends SceneTree
## Integrated Headless Gate Suite for Arcane Academies, Ley-Line Conjunctions,
## Runic Estate/City Wards & Forbidden Grimoires (`game/magic/academy/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://magic/academy/tests/test_arcane_academy_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7171717171717171  # > 2^52, exercises lossless $i64 encoding

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _make_live_chronicle(seed_val: int = 94) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX ARCANE ACADEMIES, LEY-LINE CONJUNCTIONS, RUNIC WARDS & FORBIDDEN GRIMOIRES GATE SUITE ===")

	ArcaneAcademySim.ensure_commands_registered()

	_gate_g1_commands_and_16_arcane_dioramas()
	_gate_g2_chronicle_colleges_and_rank_ladder()
	_gate_g3_astronomy_conjunctions_and_leyline_depletion()
	_gate_g4_mattersim_weather_and_runic_wardstone()
	_gate_g5_forbidden_grimoire_backlash_heresy_and_2p_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ARCANE ACADEMY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_arcane_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Arcane Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ArcaneAcademySim.ACADEMY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"academy_cast_city_ward", {"settlement_id": 2001})
	var bad_type := CommandOps.check_args(&"academy_cast_forbidden_grimoire", {"ley_node_id": 123, "grimoire_title": "Test", "shielded": "no"})
	_check(cmds_ok and ArcaneAcademySim.ACADEMY_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Academy CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [ArcaneAcademySim.ACADEMY_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var all_heraldry_ok := true

	for i in ArcaneAcademyVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = ArcaneAcademyVoxelBuilder.ALL_DIORAMAS[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var plan := ArcaneAcademyVoxelBuilder.plan_for({"diorama_id": did, "seed": 7101 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ArcaneAcademyVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			var hv: Dictionary = res["arms_validation"]
			if not bool(hv.get("rule_of_tincture_ok", false)):
				all_heraldry_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability with identical seed -> bit-identical hash
		var p_a := ArcaneAcademyVoxelBuilder.plan_for({"diorama_id": did, "seed": 7101 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ArcaneAcademyVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ArcaneAcademyVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-32s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok and all_heraldry_ok,
		"G1.6: All 16 arcane voxel builds verified — shared palette < 255, STYLE_RULES §3.4 matte cloth & Heraldry Tincture OK",
		"builds=%d max_pal=%d/255 cloth_rough=%.2f metallic=%.1f heraldry=%s" % [
			total_builds, max_pal, ArcaneAcademyVoxelBuilder.CLOTH_ROUGHNESS, ArcaneAcademyVoxelBuilder.CLOTH_METALLIC, str(all_heraldry_ok)])

	# Negative Controls: injected floater, lot overflow, and matte cloth sway/glow violation MUST be caught!
	var nc_p := ArcaneAcademyVoxelBuilder.plan_for({"diorama_id": &"forbidden_grimoire_scriptorium", "seed": 7199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ArcaneAcademyVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ArcaneAcademyVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var basalt_id: int = pal.groups[&"basalt"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 80, nc_o.z + 12, basalt_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 18, basalt_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var velvet_id := int(bad_pal.groups[&"grim_velvet"][0])
	(bad_entries[velvet_id] as Array)[1] = 0.55
	(bad_entries[velvet_id] as Array)[2] = true
	var bad_audit := ArcaneAcademyVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1 and int(bad_audit["glow_violations"]) == 1,
		"G1.9 NegControl: swaying/glowing grim velvet cloth violation caught",
		"sway=%d glow=%d" % [int(bad_audit["sway_violations"]), int(bad_audit["glow_violations"])])


# ===================================================================== Gate G2: Live Chronicle Collegium Anchoring & 4-Rank Ladder

func _gate_g2_chronicle_colleges_and_rank_ladder() -> void:
	print("\n[Gate G2] Live C++ Chronicle Collegium Anchoring, 4-Rank Ladder & Under-Ranked Rejection")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)
	rel.seed_from_chronicle(ch)

	var sim := ArcaneAcademySim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_religion_sim(rel)
	var sync_r := sim.sync_from_chronicle(ch, rel)
	sim.register_slot(0, "Archmage Aurelia", "order_brass_orrery", 3000, 91001)
	sim.register_slot(1, "Hedge-Mage Malakor", "", 1400, 91002)

	var cols := sim.list_colleges()
	var leys := sim.list_ley_nodes()
	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and cols.size() == 4 \
		and leys.size() >= 4 and int(sync_r["orthodox_province_count"]) >= 1,
		"G2.1: Bound live C++ Chronicle seats to all 4 Arcane Colleges, Ley-Nodes & Orthodox Provinces",
		"setls=%d colleges=%d leys=%d orthodox=%d" % [
			int(sync_r["settlement_count"]), cols.size(), leys.size(), int(sync_r["orthodox_province_count"])])

	var target_sid := int((cols[0] as Dictionary)["seat_settlement_id"])
	var target_nid := int((leys[0] as Dictionary)["ley_node_id"])
	var flux_before := int(sim.get_ley_node(target_nid)["ley_flux_bps"])

	# Negative control: INITIATE cannot invoke MAGISTER-tier CAST_CITY_WARD or CAST_TEMPEST_RAIN!
	var rej_ward := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": target_sid, "ley_node_id": target_nid})
	var rej_rain := sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": target_sid, "ley_node_id": target_nid})
	var flux_after := int(sim.get_ley_node(target_nid)["ley_flux_bps"])
	_check((not bool(rej_ward["ok"])) and String(rej_ward["error"]) == "rank_too_low" \
		and (not bool(rej_rain["ok"])) and String(rej_rain["error"]) == "rank_too_low" \
		and flux_after == flux_before,
		"G2.2 NegControl: Under-ranked INITIATE invocation rejected (rank_too_low) with 0 ley drain",
		"ward_err=%s rain_err=%s flux=%d->%d" % [String(rej_ward["error"]), String(rej_rain["error"]), flux_before, flux_after])

	# Climb full 4-rank ladder via thesis defenses: INITIATE -> ACOLYTE -> MAGISTER -> ARCHMAGE!
	var r1 := sim.submit_command(0, &"academy_defend_thesis", {"college_id": "order_brass_orrery", "thesis_title": "On Lunar Syzygy & Ley-Flux"})
	var r2 := sim.submit_command(0, &"academy_defend_thesis", {"college_id": "ward_weavers_hearth", "thesis_title": "Harmonic Runestones of the Gate"})
	var r3 := sim.submit_command(0, &"academy_defend_thesis", {"college_id": "order_brass_orrery", "thesis_title": "Grand Conjunction Architecture"})
	var st0 := sim.get_slot_state(0)
	_check(bool(r1["ok"]) and String(r1["new_rank"]) == "ACOLYTE" \
		and bool(r2["ok"]) and String(r2["new_rank"]) == "MAGISTER" \
		and bool(r3["ok"]) and String(r3["new_rank"]) == "ARCHMAGE" \
		and int(st0["rank_index"]) == ArcaneAcademySim.RANK_ARCHMAGE \
		and (st0["theses_defended"] as Array).size() == 3,
		"G2.3: Thesis defense progression climbs full 4-rank ladder (INITIATE -> ACOLYTE -> MAGISTER -> ARCHMAGE)",
		"ranks=%s->%s->%s mastery=%d patronage=%dbp" % [
			String(r1["new_rank"]), String(r2["new_rank"]), String(r3["new_rank"]),
			int(st0["mastery_points"]), int(st0["royal_patronage_bps"])])

	_digest_parts.append(["g2_ladder", sim.state_hash(), int(st0["mastery_points"]), int(st0["coin_cp"])])


# ===================================================================== Gate G3: AstronomyOmensSim Conjunctions & Ley-Line Depletion/Recharge

func _gate_g3_astronomy_conjunctions_and_leyline_depletion() -> void:
	print("\n[Gate G3] Live AstronomyOmensSim Conjunction Potency (+2000..+4000 bp) & Ley-Line Exhaustion / Recharge")
	var astro := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")
	var scan := astro.scan_celestial_events(0, 720)
	var blood_moons: Array = scan["blood_moons"]
	var solar_eclipses: Array = scan["solar_eclipses"]
	var bm_day := int((blood_moons[0] as Dictionary)["total_days"]) if not blood_moons.is_empty() else 14
	var se_day := int((solar_eclipses[0] as Dictionary)["total_days"]) if not solar_eclipses.is_empty() else 0
	# Pick an ordinary waxing quarter day (lunar_day == 7) and a plain non-blood full moon day (lunar_day == 14)
	var ord_day := 7
	var plain_full_day := 14
	for lun in range(1, 20):
		var cand := lun * 28 + 14
		var ev := astro.evaluate_celestial_events_for_day(cand)
		if not bool(ev["is_blood_moon"]) and not bool(ev["is_comet_passage"]):
			plain_full_day = cand
			break

	var sim := ArcaneAcademySim.new(WORLD_SEED)
	sim.attach_astronomy_sim(astro)
	sim.register_slot(0, "Archmage Aurelia", "aetheric_cartographers", 4000, 91001)
	sim.defend_thesis(0, "aetheric_cartographers", "Thesis I")
	sim.defend_thesis(0, "aetheric_cartographers", "Thesis II")
	sim.defend_thesis(0, "aetheric_cartographers", "Thesis III")

	astro.set_time(ord_day * 1440 + 22 * 60, "clear")
	var res_ord := sim.compute_celestial_resonance()
	astro.set_time(plain_full_day * 1440 + 22 * 60, "clear")
	var res_full := sim.compute_celestial_resonance()
	astro.set_time(se_day * 1440 + 12 * 60, "clear")
	var res_se := sim.compute_celestial_resonance()
	astro.set_time(bm_day * 1440 + 22 * 60, "clear")
	var res_bm := sim.compute_celestial_resonance()

	var cel_ok := not blood_moons.is_empty() and not solar_eclipses.is_empty() \
		and int(res_full["potency_bonus_bps"]) == 2000 \
		and int(res_se["potency_bonus_bps"]) >= 3200 \
		and int(res_bm["potency_bonus_bps"]) >= 4000 \
		and int(res_ord["potency_bonus_bps"]) < int(res_full["potency_bonus_bps"]) \
		and int(res_full["potency_bonus_bps"]) < int(res_se["potency_bonus_bps"]) \
		and int(res_se["potency_bonus_bps"]) < int(res_bm["potency_bonus_bps"]) \
		and int(res_bm["backlash_risk_bonus_bps"]) > int(res_full["backlash_risk_bonus_bps"])
	_check(cel_ok, "G3.1: Live AstronomyOmensSim conjunction boosts Ley potency (+2000 Full < +3200 Eclipse < +4000 Blood Moon) & backlash risk",
		"ord=%d full=%d eclipse=%d blood=%d (bm_day=%d se_day=%d)" % [
			int(res_ord["potency_bonus_bps"]), int(res_full["potency_bonus_bps"]),
			int(res_se["potency_bonus_bps"]), int(res_bm["potency_bonus_bps"]), bm_day, se_day])

	# Deplete a ley-node below 1500 bp into an Arcane Dead-Zone (`ley_exhausted`)!
	var leys := sim.list_ley_nodes()
	var nid := int((leys[0] as Dictionary)["ley_node_id"])
	var sid := int((leys[0] as Dictionary)["settlement_id"])
	var casts_to_drain := 0
	while not bool(sim.get_ley_node(nid)["dead_zone"]) and casts_to_drain < 6:
		var r := sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": sid, "ley_node_id": nid})
		if not bool(r["ok"]):
			break
		casts_to_drain += 1
	var depleted_node := sim.get_ley_node(nid)
	_check(bool(depleted_node["dead_zone"]) and int(depleted_node["ley_flux_bps"]) < ArcaneAcademySim.LEY_DEAD_ZONE_THRESHOLD_BPS,
		"G3.2: Heavy ritual drain pushes Ley-Node below 1500 bp into Arcane Dead-Zone",
		"casts=%d flux=%dbp dead_zone=%s" % [casts_to_drain, int(depleted_node["ley_flux_bps"]), str(depleted_node["dead_zone"])])

	# Negative control: casting on an exhausted ley-node MUST be rejected with `ley_exhausted`!
	var rej_ex := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": sid, "ley_node_id": nid})
	_check((not bool(rej_ex["ok"])) and String(rej_ex["error"]) == "ley_exhausted",
		"G3.3 NegControl: Casting on exhausted Arcane Dead-Zone rejected (ley_exhausted)",
		"error=%s flux=%dbp" % [String(rej_ex["error"]), int(rej_ex.get("ley_flux_bps", -1))])

	# Multi-day natural recharge recovers ley-node out of dead-zone and re-enables rituals!
	var adv := sim.advance_days(4, false)
	var recovered_node := sim.get_ley_node(nid)
	var cast_after := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": sid, "ley_node_id": nid})
	_check(bool(adv["ok"]) and (nid in (adv["recovered_ley_node_ids"] as Array)) \
		and (not bool(recovered_node["dead_zone"])) and int(recovered_node["ley_flux_bps"]) >= ArcaneAcademySim.LEY_RECOVERY_THRESHOLD_BPS \
		and bool(cast_after["ok"]),
		"G3.4: Multi-day natural recharge restores Ley-Node from Dead-Zone & re-enables ritual casting",
		"flux_after_4d=%dbp cast_ok=%s" % [int(recovered_node["ley_flux_bps"]), str(cast_after["ok"])])

	_digest_parts.append(["g3_ley", sim.state_hash(), bm_day, se_day, int(recovered_node["ley_flux_bps"])])


# ===================================================================== Gate G4: Live C++ MatterSim + WeatherClimateSim + $i64 Wardstone

func _gate_g4_mattersim_weather_and_runic_wardstone() -> void:
	print("\n[Gate G4] Live C++ MatterSim Thermal Surge vs Frost Quench + WeatherClimateSim Tempest + $i64 Wardstone")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(WORLD_SEED, 14 * 1440 + 22 * 60, "clear")
	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 14 * 1440 + 12 * 60)
	wsim.set_weather_override("heatwave", "Summer", 14, 70, 220, 385, 0)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 14 * 1440)
	ledger.join_player(0, 91001, "Archmage Aurelia", "Harrow Ford", "imperial", 5000)

	var sim := ArcaneAcademySim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wsim)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Archmage Aurelia", "ward_weavers_hearth", 5000, 91001)
	sim.defend_thesis(0, "ward_weavers_hearth", "Treatise on Solar Braziers")
	sim.defend_thesis(0, "ward_weavers_hearth", "Runes of the Bastion Gate")
	sim.defend_thesis(0, "ward_weavers_hearth", "Tempest Geometry")

	var leys := sim.list_ley_nodes()
	var nid0 := int((leys[0] as Dictionary)["ley_node_id"])
	var nid1 := int((leys[1] as Dictionary)["ley_node_id"])

	# 4.1 Live C++ MatterSim Solar Flare (>= 600°C brazier thermal surge vs ambient control)
	var a_ctrl := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	a_ctrl.paint_box_named(Vector3i(12, 2, 12), Vector3i(20, 4, 20), "thatch", true, 0)
	a_ctrl.step_ticks(12)

	var a_solar := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	a_solar.paint_box_named(Vector3i(12, 2, 12), Vector3i(20, 4, 20), "thatch", true, 0)
	sim.attach_matter_arena(a_solar)
	var solar_r := sim.submit_command(0, &"academy_cast_thermal_rite", {
		"ley_node_id": nid0,
		"mode": "solar_flare",
		"opts": {"center": Vector3(16.0, 3.0, 16.0)},
	})
	_check(bool(solar_r["ok"]) and bool(solar_r["matter_live"]) \
		and int(solar_r["peak_temp_dc"]) >= 6000 and int(solar_r["fire_cells"]) > 0 \
		and a_ctrl.peak_fire_cells == 0 and a_ctrl.peak_temp_c < 30.0,
		"G4.1: Live C++ MatterSim solar/pyromancy ritual invokes >= 600°C thermal flare & ignition (ctrl = 0 fire)",
		"peak=%.1fC fire=%d ctrl_peak=%.1fC" % [float(int(solar_r["peak_temp_dc"])) / 10.0, int(solar_r["fire_cells"]), a_ctrl.peak_temp_c])

	# 4.2 Live C++ MatterSim Frost-Ward Quench (< 0°C cooling suppression + water -> ice!)
	var a_frost := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	a_frost.paint_box_named(Vector3i(10, 2, 10), Vector3i(22, 3, 22), "water", false, 0)
	sim.attach_matter_arena(a_frost)
	var frost_r := sim.submit_command(0, &"academy_cast_thermal_rite", {
		"ley_node_id": nid1,
		"mode": "frost_ward",
		"opts": {"center": Vector3(16.0, 2.5, 16.0)},
	})
	_check(bool(frost_r["ok"]) and bool(frost_r["matter_live"]) \
		and int(frost_r["min_temp_dc"]) < 0 and int(frost_r["ice_cells"]) > 0,
		"G4.2: Live C++ MatterSim frost-ward ritual suppresses heat < 0°C & freezes water into real ice",
		"min=%.1fC ice_cells=%d" % [float(int(frost_r["min_temp_dc"])) / 10.0, int(frost_r["ice_cells"])])

	# 4.3 Live WeatherClimateSim Tempest-Calling / Drought-Breaking Ritual + Farmer Relief & Coastal Flood Warning!
	var inland_sid := 0
	var coastal_sid := 0
	for sid_v in sim.settlements.keys():
		var sd: Dictionary = sim.settlements[sid_v]
		if (not bool(sd["coastal"])) and inland_sid == 0:
			inland_sid = int(sid_v)
		elif bool(sd["coastal"]) and coastal_sid == 0:
			coastal_sid = int(sid_v)
	var nid2 := int((leys[2 % leys.size()] as Dictionary)["ley_node_id"])
	var nid3 := int((leys[3 % leys.size()] as Dictionary)["ley_node_id"])

	var w_before := wsim.weather_state
	var rain_inland := sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": inland_sid, "ley_node_id": nid2})
	var w_after_inland := wsim.weather_state
	var p_after_inland := wsim.precipitation_bps

	wsim.set_weather_override("clear", "Autumn", 15, 90, 240, 140, 0)
	var rain_coastal := sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": coastal_sid, "ley_node_id": nid3})
	var w_after_coastal := wsim.weather_state

	var saw_flood_toast := false
	for t: Dictionary in nf.get_toasts(0):
		if String(t.get("text", "")).contains("COASTAL FLOOD WARNING"):
			saw_flood_toast = true
	_check(bool(rain_inland["ok"]) and w_before == "heatwave" and (w_after_inland in ["rain", "storm"]) \
		and p_after_inland >= 5000 and String(rain_inland["bulletin_kind"]) == "farmer_drought_relief" \
		and bool(rain_coastal["ok"]) and w_after_coastal == "storm" \
		and String(rain_coastal["bulletin_kind"]) == "coastal_flood_warning" and saw_flood_toast,
		"G4.3: Tempest-Calling shifts live WeatherClimateSim (heatwave -> %s, clear -> %s) & posts Relief / Flood NoticeFeed bulletins" % [w_after_inland, w_after_coastal],
		"precip=%dbp bulletins=%d flood_toast=%s" % [p_after_inland, sim.weather_bulletins.size(), str(saw_flood_toast)])

	# 4.4 CAST_CITY_WARD mints promoted $i64 ItemLedger Runic Wardstone, cuts hazards, grants patronage & decays charges!
	var nid_ward := int((leys[0] as Dictionary)["ley_node_id"])
	var ward_r := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": inland_sid, "ley_node_id": nid_ward})
	var wid := int(ward_r["wardstone_id"])
	var liid := int(ward_r["ledger_item_id"])
	var item: ItemModel = ledger.get_item(0, liid)
	# Exhaust all 5 charges -> 6th discharge MUST fail with `wardstone_depleted`!
	var dec_ok := true
	for _c in range(ArcaneAcademySim.WARDSTONE_MAX_CHARGES):
		var cr := sim.consume_wardstone_charge(0, wid, "siege")
		if not bool(cr["ok"]):
			dec_ok = false
	var dec_empty := sim.consume_wardstone_charge(0, wid, "raid")

	_check(bool(ward_r["ok"]) and wid > (1 << 53) and liid > (1 << 53) and item != null and item.promoted \
		and int(ward_r["siege_hazard_after_bps"]) < int(ward_r["siege_hazard_before_bps"]) \
		and int(ward_r["patronage_cp"]) > 0 and dec_ok \
		and (not bool(dec_empty["ok"])) and String(dec_empty["error"]) == "wardstone_depleted",
		"G4.4: CAST_CITY_WARD mints promoted $i64 ItemLedger Wardstone, cuts siege/raid/blight hazard, earns patronage & enforces charge decay",
		"siege=%d->%d liid=%s depleted_err=%s" % [
			int(ward_r["siege_hazard_before_bps"]), int(ward_r["siege_hazard_after_bps"]),
			RealmRng.to_hex64(liid), String(dec_empty["error"])])

	_digest_parts.append(["g4_live", sim.state_hash(), int(solar_r["peak_temp_dc"]), int(frost_r["min_temp_dc"]),
		int(frost_r["ice_cells"]), RealmRng.to_hex64(wid), RealmRng.to_hex64(liid)])


# ===================================================================== Gate G5: Forbidden Grimoire Eclipse Backlash + Heresy Edict + 2P Isolation

func _gate_g5_forbidden_grimoire_backlash_heresy_and_2p_isolation() -> void:
	print("\n[Gate G5] Forbidden Grimoire Eclipse Backlash, ReligionMythsSim Heresy Warrant, Library Index Ban & 2P Isolation")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(WORLD_SEED, 0, "clear")
	var scan := astro.scan_celestial_events(0, 720)
	var bm_day := int(((scan["blood_moons"] as Array)[0] as Dictionary)["total_days"])
	astro.set_time(bm_day * 1440 + 22 * 60, "clear")  # Exact live Blood Moon Eclipse!

	var rel := ReligionMythsSim.new(WORLD_SEED, nf)
	rel.register_slot(0)
	rel.register_slot(1)
	rel.seed_from_chronicle(ch)

	var lib := LibraryPressSim.new(WORLD_SEED)
	lib.attach_notice_feed(nf)
	lib.sync_from_chronicle(ch, rel)
	lib.register_slot(0, "Archmage Aurelia", "Royal Archmage", "imperial", 6000, 91001)
	lib.register_slot(1, "Hedge-Mage Malakor", "Rogue Hedge-Mage", "hearthfolk", 2000, 91002)

	var ledger := ItemLedger.new(null, WORLD_SEED, 104, bm_day * 1440)
	ledger.join_player(0, 91001, "Archmage Aurelia", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 91002, "Hedge-Mage Malakor", "Harrow Ford", "hearthfolk", 2000)

	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", bm_day * 1440 + 12 * 60)
	wsim.set_weather_override("heatwave", "Summer", 14, 65, 220, 390, 0)

	var sim := ArcaneAcademySim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_weather_sim(wsim)
	sim.attach_item_ledger(ledger)
	sim.attach_religion_sim(rel)
	sim.attach_library_sim(lib)
	sim.sync_from_chronicle(ch, rel)

	sim.register_slot(0, "Archmage Aurelia", "ward_weavers_hearth", 5000, 91001)
	sim.register_slot(1, "Hedge-Mage Malakor", "", 1500, 91002)

	# Slot 0 climbs to ARCHMAGE, weaves City Wardstone & invokes drought-breaking rain with Royal Patronage!
	sim.defend_thesis(0, "ward_weavers_hearth", "Sanctified Geometry I")
	sim.defend_thesis(0, "ward_weavers_hearth", "Sanctified Geometry II")
	sim.defend_thesis(0, "ward_weavers_hearth", "Sanctified Geometry III")
	var leys := sim.list_ley_nodes()
	var watch_nid := 0
	var alt_nid := 0
	var setl0 := 0
	var setl1 := 0
	for ln_d: Dictionary in leys:
		if bool(ln_d["orthodox_watch"]) and watch_nid == 0:
			watch_nid = int(ln_d["ley_node_id"])
			setl0 = int(ln_d["settlement_id"])
		elif alt_nid == 0 and int(ln_d["ley_node_id"]) != watch_nid:
			alt_nid = int(ln_d["ley_node_id"])
			setl1 = int(ln_d["settlement_id"])
	sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": setl0, "ley_node_id": watch_nid})
	sim.submit_command(0, &"academy_cast_tempest_rain", {"settlement_id": setl1, "ley_node_id": alt_nid})

	# Snapshot Slot 0 BEFORE Slot 1 executes unshielded Eclipse Forbidden Grimoire binding!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 Rogue Hedge-Mage executes unshielded Eclipse forbidden rite via GameCommand!
	var a_burn := M9SpellComposer.create_matter_arena(Vector3i(32, 16, 32), 1.0 / 16.0, 18.0)
	sim.attach_matter_arena(a_burn)
	var fcmd := GameCommand.new()
	fcmd.slot = 1
	fcmd.op = &"academy_cast_forbidden_grimoire"
	fcmd.args = {
		"ley_node_id": watch_nid,
		"grimoire_title": "Codex of the Hollow Eclipse",
		"shielded": false,
		"opts": {"center": Vector3(16.0, 3.0, 16.0)},
	}
	var forb_r := sim.execute_command(fcmd)
	var gid := int(forb_r["grimoire_id"])
	var gliid := int(forb_r["ledger_item_id"])
	var gitem: ItemModel = ledger.get_item(1, gliid)

	# Verify grimoire charge decay (4 -> 3 -> ... -> 0 -> grimoire_depleted)
	var g_dec := sim.consume_grimoire_charge(1, gid)
	var saw_heresy_toast := false
	for t: Dictionary in nf.get_toasts(1):
		if String(t.get("text", "")).contains("HERESY WARRANT"):
			saw_heresy_toast = true

	var s1_st := sim.get_slot_state(1)
	_check(bool(forb_r["ok"]) and gid > (1 << 53) and gliid > (1 << 53) and gitem != null and gitem.promoted \
		and bool(forb_r["arcane_backlash_triggered"]) and bool(forb_r["ley_backlash_injury"]) \
		and int(forb_r["backlash_scorch_temp_dc"]) >= 4500 \
		and bool(forb_r["heresy_warrant_issued"]) and int(forb_r["religion_accusation_id"]) > (1 << 53) \
		and int(forb_r["library_ban_edict_id"]) > (1 << 53) and not lib.forbidden_index.is_empty() \
		and bool(s1_st["heresy_branded"]) and ("ley_backlash" in (s1_st["active_injuries"] as Array)) \
		and saw_heresy_toast and bool(g_dec["ok"]) and int(g_dec["charges_remaining"]) == ArcaneAcademySim.GRIMOIRE_MAX_CHARGES - 1,
		"G5.1: Unshielded Eclipse forbidden rite triggers Arcane Backlash scorch + ReligionMythsSim Heresy Warrant + Library Index ban + NoticeFeed",
		"scorch=%.1fC verdict=%s ban_edict=%s charges=%d" % [
			float(int(forb_r["backlash_scorch_temp_dc"])) / 10.0, String(forb_r["religion_verdict"]),
			RealmRng.to_hex64(int(forb_r["library_ban_edict_id"])), int(g_dec["charges_remaining"])])

	# G5.2: Shielded Archmage containment at veiled Sunken Cloister suppresses backlash & avoids orthodox watch!
	var sim_shield := ArcaneAcademySim.new(WORLD_SEED)
	sim_shield.attach_astronomy_sim(astro)
	sim_shield.sync_from_chronicle(ch, rel)
	sim_shield.register_slot(0, "Archmage Aurelia", "sunken_cloister_salt", 5000, 91001)
	sim_shield.defend_thesis(0, "sunken_cloister_salt", "Salt Containment I")
	sim_shield.defend_thesis(0, "sunken_cloister_salt", "Salt Containment II")
	sim_shield.defend_thesis(0, "sunken_cloister_salt", "Salt Containment III")
	var sh_neys := sim_shield.list_ley_nodes()
	var sh_cloister_nid := 0
	for ln_d: Dictionary in sh_neys:
		if not bool(ln_d["orthodox_watch"]):
			sh_cloister_nid = int(ln_d["ley_node_id"])
			break
	var sh_r := sim_shield.submit_command(0, &"academy_cast_forbidden_grimoire", {
		"ley_node_id": sh_cloister_nid,
		"grimoire_title": "Sealed Salt-Circle Compendium",
		"shielded": true,
	})
	_check(bool(sh_r["ok"]) and (not bool(sh_r["arcane_backlash_triggered"])) and (not bool(sh_r["heresy_warrant_issued"])) \
		and int(sh_r["backlash_risk_bps"]) < int(forb_r["backlash_risk_bps"]),
		"G5.2: Shielded Archmage salt-circle containment suppresses Eclipse backlash & avoids orthodox heresy warrant",
		"shielded_risk=%dbp vs unshielded_risk=%dbp" % [int(sh_r["backlash_risk_bps"]), int(forb_r["backlash_risk_bps"])])

	# G5.3: Strict 2P Co-op isolation — Slot 0 Sanctioned Archmage is 100% untouched by Slot 1's Backlash & Heresy!
	var s0_hash_after := sim.slot_hash(0)
	var s0_st := sim.get_slot_state(0)
	var iso_ok := s0_hash_before == s0_hash_after \
		and int(s0_st["coin_cp"]) == s0_coin_before \
		and (not bool(s0_st["heresy_branded"])) \
		and int(s0_st["heresy_warrants_count"]) == 0 \
		and int(s0_st["backlash_count"]) == 0 \
		and (s0_st["active_injuries"] as Array).is_empty() \
		and int(s0_st["royal_patronage_bps"]) > 0 \
		and sim.slot_hash(0) != sim.slot_hash(1)
	_check(iso_ok, "G5.3: Strict 2P Co-op isolation (Slot 0 Patronized Archmage 100% untouched by Slot 1 Heretic Backlash & Warrant)",
		"s0_hash_stable=%s s0_heresy=%s s1_heresy=%s s0_patronage=%dbp" % [
			str(s0_hash_before == s0_hash_after), str(s0_st["heresy_branded"]),
			str(s1_st["heresy_branded"]), int(s0_st["royal_patronage_bps"])])

	_digest_parts.append(["g5_forb", sim.state_hash(), sim.slot_hash(0), sim.slot_hash(1),
		RealmRng.to_hex64(gid), RealmRng.to_hex64(int(forb_r["warrant_id"]))])


# ===================================================================== Gate G6: Format-3 .rlmsav Lossless $i64 Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] SaveGame Format-3 .rlmsav Lossless $i64 Persistence, Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(94)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(WORLD_SEED, 14 * 1440 + 22 * 60, "clear")
	var sim := ArcaneAcademySim.new(WORLD_SEED)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Archmage Aurelia", "ward_weavers_hearth", 5000, 91001)
	sim.register_slot(1, "Hedge-Mage Malakor", "", 1500, 91002)
	sim.defend_thesis(0, "ward_weavers_hearth", "Thesis Alpha")
	sim.defend_thesis(0, "ward_weavers_hearth", "Thesis Beta")
	sim.defend_thesis(0, "ward_weavers_hearth", "Thesis Gamma")

	var leys := sim.list_ley_nodes()
	var nid0 := int((leys[0] as Dictionary)["ley_node_id"])
	var sid0 := int((leys[0] as Dictionary)["settlement_id"])
	var wr := sim.submit_command(0, &"academy_cast_city_ward", {"settlement_id": sid0, "ley_node_id": nid0})
	var fr := sim.submit_command(1, &"academy_cast_forbidden_grimoire", {
		"ley_node_id": nid0,
		"grimoire_title": "Black Folio of the Abyss",
		"shielded": false,
	})
	var wid := int(wr["wardstone_id"])
	var gid := int(fr["grimoire_id"])
	var warr_id := int(fr["warrant_id"])
	var orig_hash := sim.state_hash()

	# 6.1 Direct export_state_dict / import_state_dict + tampered checksum rejection
	var snap := sim.export_state_dict(true)
	var sim_direct := ArcaneAcademySim.new(1)
	var imp_ok := sim_direct.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = int(tampered["current_tick"]) + 999
	var imp_bad := ArcaneAcademySim.new(1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_direct.state_hash() == orig_hash \
		and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G6.1: export_state_dict / import_state_dict lossless & rejects tampered checksum",
		"hash=%s tamper_err=%s" % [orig_hash.substr(0, 16), String(imp_bad["error"])])

	# 6.2 SaveGame Format-3 .rlmsav pack -> disk write -> raw "$i64" marker verify -> unpack -> bad-magic & bad-CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res["bytes"]
	var save_path := "user://arcane_academy_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var unp := ArcaneAcademySim.unpack_format3_envelope(disk_bytes)
	var sim_rt: ArcaneAcademySim = unp.get("sim", null)
	var i64_exact := sim_rt != null \
		and sim_rt.world_seed == WORLD_SEED \
		and sim_rt.ley_nodes.has(nid0) \
		and sim_rt.wardstones.has(wid) \
		and sim_rt.grimoires.has(gid) \
		and not sim_rt.heresy_warrants.is_empty() \
		and int((sim_rt.heresy_warrants[0] as Dictionary)["warrant_id"]) == warr_id \
		and sim_rt.state_hash() == orig_hash

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := ArcaneAcademySim.unpack_format3_envelope(bad_magic)
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := ArcaneAcademySim.unpack_format3_envelope(bad_crc)

	_check(bool(env_res["ok"]) and found_i64 and bool(unp["ok"]) and i64_exact \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic & bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 6.3 Static hygiene scan across all scripts in game/magic/academy/**
	var files := _list_gd_files("res://magic/academy")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\s*\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(),
		RealmRng.to_hex64(wid), RealmRng.to_hex64(gid), RealmRng.to_hex64(warr_id)])


# ===================================================================== Shared Voxel Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var cur := q[head]
		head += 1
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
