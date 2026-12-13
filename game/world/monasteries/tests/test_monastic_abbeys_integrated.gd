extends SceneTree
## Integrated Headless Gate Suite for Monastic Abbeys, Pilgrimage Roads, Illuminated Reliquaries,
## Hospitalier Infirmaries, Abbey Brewhouses & 40-Day Sanctuary Asylum (`game/world/monasteries/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/monasteries/tests/test_monastic_abbeys_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8181818181818181  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 113) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX MONASTIC ABBEYS, PILGRIMAGE RELIQUARIES, INFIRMARIES & SANCTUARY GATE SUITE ===")

	MonasticAbbeySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_orders_authentic_vs_forged_reliquary_and_interdict()
	_gate_g3_physic_garden_infirmary_triage_and_monastic_brewhouse()
	_gate_g4_trial_sim_40_day_sanctuary_asylum_and_violation()
	_gate_g5_strict_2p_coop_isolation_and_zero_drift_accounting()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MONASTIC ABBEYS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Monastic Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in MonasticAbbeySim.ABBEY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"abbey_enshrine_relic", {"abbey_id": 123})
	var bad_type := CommandOps.check_args(&"abbey_audit_reliquary", {"abbey_id": "not_an_int"})
	_check(cmds_ok and MonasticAbbeySim.ABBEY_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Monastic Abbey CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [MonasticAbbeySim.ABBEY_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var abbey_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 801, "imperial", {
		"division": "cross",
		"field_primary": "azure",
		"field_secondary": "argent",
		"charge": "crown",
		"charge_tincture": "or",
		"entity_name": "Abbey of the Silver Cloister",
	})
	var brew_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 802, "hearthfolk", {
		"division": "chevron",
		"field_primary": "vert",
		"field_secondary": "or",
		"charge": "star",
		"charge_tincture": "argent",
		"entity_name": "Brethren of the Golden Skep",
	})

	for i in MonasticAbbeyVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = MonasticAbbeyVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := MonasticAbbeyVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 8101 + i * 37,
				"facing": fac,
				"arms": abbey_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH)
			var res := MonasticAbbeyVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		var p_a := MonasticAbbeyVoxelBuilder.plan_for({"diorama_id": did, "seed": 8101 + i * 37, "arms": abbey_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := MonasticAbbeyVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := MonasticAbbeyVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-30s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var vpad := _make_padded_volume(Vector3i(236, 84, 112), MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH)
	var vres := MonasticAbbeyVoxelBuilder.build_infirmary_and_brewhouse_vignette(vpad["vol"], vpad["origin"], abbey_arms, brew_arms, 8301)
	var vflt := _check_floating(vres)
	var vovf := _check_lot_overflow(vres)
	var vpa: Dictionary = vres["palette_audit"]
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and int(vflt["floating"]) == 0 and int(vovf["outside"]) == 0 \
		and float(vpa["cloth_roughness"]) >= 0.85 and float(vpa["cloth_metallic"]) == 0.0,
		"G1.6: All 16 builds + Infirmary/Brewhouse courtyard verified — palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 vig_flt=%d vig_ovf=%d rough=%.2f metal=%.1f" % [
			total_builds, max_pal, int(vflt["floating"]), int(vovf["outside"]),
			float(vpa["cloth_roughness"]), float(vpa["cloth_metallic"])])

	# Negative Controls: injected floater, lot overflow, and swaying crimson altar cloth MUST be caught!
	var nc_p := MonasticAbbeyVoxelBuilder.plan_for({"diorama_id": &"abbey_reliquary_high_altar", "seed": 8199, "arms": abbey_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], MonasticAbbeyVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := MonasticAbbeyVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 88, nc_o.z + 14, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"altar_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var bad_audit := MonasticAbbeyVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying crimson altar cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Abbeys, Authentic vs Forged Reliquary & Interdict

func _gate_g2_chronicle_orders_authentic_vs_forged_reliquary_and_interdict() -> void:
	print("\n[Gate G2] Live C++ Chronicle 3-Order Abbeys, Authentic $i64 Reliquary 3x Boom vs Forged Relic Scandal & Interdict")
	var ch := _make_live_chronicle(113)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 88100, "Brother Anselm", "St. Aurelian's Ford", "imperial", 5000)
	ledger.join_player(1, 88101, "Pedlar Malcor", "Ashenvale Crossing", "hearthfolk", 5000)
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)
	var arch_sim := ExcavationSim.new(WORLD_SEED, 1440 * 14, 104)
	arch_sim.attach_notice_feed(nf)
	arch_sim.join_slot(0, 88100, "Brother Anselm", 5000, "imperial")
	arch_sim.generate_sites_from_chronicle(ch)

	# Excavate & restore a genuine promoted $i64 relic via live ExcavationSim -> ItemLedger!
	var site_ids := arch_sim.list_site_ids()
	var excavated_item_id := 0
	if not site_ids.is_empty():
		var sid0 := site_ids[0]
		arch_sim.survey_site(0, sid0)
		var find_id := 0
		for _p in range(4):
			var exr := arch_sim.excavate_layer(0, sid0, 1, "brush")
			if int(exr.get("find_id", 0)) != 0:
				find_id = int(exr["find_id"])
		if find_id != 0:
			var rest_r := arch_sim.restore_artifact(0, find_id, ledger)
			if bool(rest_r.get("ok", false)):
				excavated_item_id = int(rest_r.get("ledger_item_id", 0))

	var sim := MonasticAbbeySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, rel_sim, null, null, null, null, null, arch_sim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Brother Anselm", "Patron Hospitaller", "imperial", 5000, 88100)
	sim.register_slot(1, "Pedlar Malcor", "Forged-Relic Pedlar", "hearthfolk", 5000, 88101)

	var seen_orders := {}
	var rot_ok := true
	for aid: int in sim.list_abbey_ids():
		var ab := sim.get_abbey(aid)
		seen_orders[String(ab["order_id"])] = true
		if not bool(HeraldryGenerator.validate_arms(ab["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["abbey_count"]) >= 3 \
		and seen_orders.size() == 3 and int(sync_r["road_count"]) >= 2 and rot_ok,
		"G2.1: Bound live Chronicle abbeys across all 3 monastic orders, pilgrim roads & Rule-of-Tincture crests",
		"abbeys=%d orders=%d roads=%d rot=%s" % [
			int(sync_r["abbey_count"]), seen_orders.size(), int(sync_r["road_count"]), str(rot_ok)])

	# Measure baseline pilgrimage traffic BEFORE enshrinement
	var abbey_true := sim.abbey_id_for_order("true_reliquary")
	var abbey_rival := sim.abbey_id_for_order("golden_skep")
	sim.feast_season_active = false
	sim.advance_days(1)
	var base_pilgrims := int(sim.get_abbey(abbey_true)["pilgrim_last_day"])
	var base_alms_before := int(sim.get_abbey(abbey_true)["alms_lifetime_cp"])

	# Enshrine authentic promoted $i64 ItemLedger Saint's Relic (linked from live ExcavationSim when present!)
	var ensh_auth := sim.submit_command(0, &"abbey_enshrine_relic", {
		"abbey_id": abbey_true,
		"relic_mode": "authentic",
		"ledger_item_id": excavated_item_id,
		"relic_name": "Gilded Reliquary of St. Aurelian",
	})
	sim.advance_days(5)
	var boom_pilgrims := int(sim.get_abbey(abbey_true)["pilgrim_last_day"])
	var alms_after := int(sim.get_abbey(abbey_true)["alms_lifetime_cp"])
	var tavern_boost := int(sim.get_abbey(abbey_true)["tavern_spillover_cp"])
	var acct := sim.audit_copper_accounting()
	var relic_iid := int(ensh_auth.get("ledger_item_id", 0))
	_check(bool(ensh_auth["ok"]) and relic_iid > RealmRng.MAX_JSON_SAFE_INT \
		and int(ensh_auth["religion_relic_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and boom_pilgrims >= base_pilgrims * 3 - 2 and alms_after > base_alms_before \
		and tavern_boost > 0 and bool(acct["ok"]),
		"G2.2: Authentic promoted $i64 Saint's Relic triggers 3x pilgrimage boom, ReligionMyths veneration & 0 cp drift",
		"base=%d/d -> boom=%d/d alms=%d cp tavern=%d cp drift=%d item=0x%s" % [
			base_pilgrims, boom_pilgrims, alms_after, tavern_boost, int(acct["total_drift_cp"]), RealmRng.to_hex64(relic_iid)])

	# Inquisitorial Audit verifies authentic relic cleanly
	var aud_ok := sim.submit_command(0, &"abbey_audit_reliquary", {"abbey_id": abbey_true})
	_check(bool(aud_ok["ok"]) and String(aud_ok["verdict"]) == "canonized_authentic" and not bool(aud_ok["interdict_declared"]),
		"G2.3: Inquisitorial Audit canonizes authentic $i64 Saint's Relic with zero Interdict",
		"verdict=%s" % String(aud_ok["verdict"]))

	# Slot 1 enshrines a FORGED relic at rival abbey -> temporary boost, then Audit exposes `relic_fraud_exposed` + Interdict + pilgrim collapse!
	var ensh_fake := sim.submit_command(1, &"abbey_enshrine_relic", {
		"abbey_id": abbey_rival,
		"relic_mode": "forged",
		"relic_name": "Gilded Lead Finger of St. Baldric",
	})
	sim.advance_days(1)
	var pre_audit_pilgrims := int(sim.get_abbey(abbey_rival)["pilgrim_last_day"])
	var aud_fraud := sim.submit_command(0, &"abbey_audit_reliquary", {"abbey_id": abbey_rival})
	sim.advance_days(1)
	var post_audit_pilgrims := int(sim.get_abbey(abbey_rival)["pilgrim_last_day"])
	var rival_ab := sim.get_abbey(abbey_rival)
	_check(bool(ensh_fake["ok"]) and bool(aud_fraud["ok"]) \
		and String(aud_fraud["event_code"]) == "relic_fraud_exposed" \
		and bool(aud_fraud["interdict_declared"]) and bool(rival_ab["interdict_active"]) \
		and post_audit_pilgrims * 5 <= pre_audit_pilgrims and rel_sim.accusations.size() >= 1,
		"G2.4: Forged Relic fails Inquisitorial Audit -> relic_fraud_exposed + ReligionMyths Interdict + pilgrim collapse",
		"pre=%d/d -> post=%d/d interdict=%s heresy=%s" % [
			pre_audit_pilgrims, post_audit_pilgrims, str(rival_ab["interdict_active"]), String(aud_fraud["heresy_verdict"])])

	# Negative Controls: interdicted abbey & occupied reliquary rejections
	var bad_interdict := sim.submit_command(1, &"abbey_enshrine_relic", {"abbey_id": abbey_rival, "relic_mode": "authentic"})
	var bad_occupied := sim.submit_command(0, &"abbey_enshrine_relic", {"abbey_id": abbey_true, "relic_mode": "authentic"})
	_check((not bool(bad_interdict["ok"])) and String(bad_interdict["error"]) == "abbey_under_interdict" \
		and (not bool(bad_occupied["ok"])) and String(bad_occupied["error"]) == "reliquary_already_occupied",
		"G2.5 NegControl: Interdicted abbey & occupied reliquary enshrinements rejected cleanly",
		"interdict_err=%s occupied_err=%s" % [String(bad_interdict["error"]), String(bad_occupied["error"])])

	_digest_parts.append(["g2_reliquary", sim.state_hash(), boom_pilgrims, post_audit_pilgrims, alms_after])


# ===================================================================== Gate G3: Physic Garden, Infirmary Triage & Abbey Brewhouse

func _gate_g3_physic_garden_infirmary_triage_and_monastic_brewhouse() -> void:
	print("\n[Gate G3] Live BotanyHerbalSim + WeatherClimateSim Physic Garden, FullNeedsDiseaseSim Infirmary & CulinaryBrewingSim Brewhouse")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 88200, "Brother Anselm", "St. Aurelian's Ford", "imperial", 5000)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 14, true)
	var herb_sim := HerbalismSim.new(WORLD_SEED, 1440 * 14, true)
	var dis_sim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED, null, nf)
	var cul_sim := CulinaryBrewingSim.new(WORLD_SEED, 1440 * 14, true)

	var sim := MonasticAbbeySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, herb_sim, dis_sim, cul_sim, weather, null, null)
	sim.register_slot(0, "Brother Anselm", "Patron Hospitaller", "imperial", 5000, 88200)

	var abbey_hosp := sim.abbey_id_for_order("silver_cloister")
	var abbey_brew := sim.abbey_id_for_order("golden_skep")

	# Negative control BEFORE harvesting herbs: Infirmary triage fails cleanly with insufficient_medicinal_herbs!
	var no_herbs := sim.submit_command(0, &"abbey_infirmary_triage", {"abbey_id": abbey_hosp, "target_kind": "plague_ward"})

	# Endow Physic Garden + Harvest in Spring, then verify Winter dormancy negative control!
	var endow_r := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": abbey_hosp, "action": "endow_physic_garden"})
	weather.set_weather_override("clear", "Spring", 12, 180, 5, 165, 0, 800, 0)
	var harv_spring := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_hosp, "action": "harvest_physic_garden", "species_id": "feverfew",
	})
	weather.set_weather_override("snow", "Winter", 14, 340, 12, -80, 5400, 160, 0)
	var harv_win_dormant := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_hosp, "action": "harvest_physic_garden", "species_id": "feverfew",
	})
	var harv_win_evergreen := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_hosp, "action": "harvest_physic_garden", "species_id": "frostleaf",
	})
	_check(bool(endow_r["ok"]) and bool(harv_spring["ok"]) and bool(harv_spring["used_live_botany"]) \
		and (not bool(harv_win_dormant["ok"])) and String(harv_win_dormant["error"]) == "dormant_in_winter" \
		and bool(harv_win_evergreen["ok"]) and int(sim.get_abbey(abbey_hosp)["herb_stock"]) >= 4,
		"G3.1: Cloister Physic Garden endowed & harvested via live HerbalismSim + Weather (Winter dormancy enforced!)",
		"spring_qty=%d win_dormant=%s frostleaf_qty=%d stock=%d" % [
			int(harv_spring.get("harvested_qty", 0)), String(harv_win_dormant.get("error", "")),
			int(harv_win_evergreen.get("harvested_qty", 0)), int(sim.get_abbey(abbey_hosp)["herb_stock"])])

	# Infect Slot 0 with live camp_pox & chill_fever on FullNeedsDiseaseSim, then cure via Hospitalier Infirmary + clear Plague Ward!
	dis_sim.expose_slot(0, "camp_pox", 1.0, sim.current_tick, 3101)
	dis_sim.expose_slot(0, "chill_fever", 1.0, sim.current_tick + 1, 3101)
	var dis_before := (dis_sim.state_of(0)["diseases"] as Dictionary).size()
	var triage_slot := sim.submit_command(0, &"abbey_infirmary_triage", {
		"abbey_id": abbey_hosp, "target_kind": "slot_patient", "target_slot": 0,
	})
	var dis_after := (dis_sim.state_of(0)["diseases"] as Dictionary).size()
	var gw_before := int(sim.get_abbey(abbey_hosp)["settlement_goodwill_bp"])
	var triage_ward := sim.submit_command(0, &"abbey_infirmary_triage", {
		"abbey_id": abbey_hosp, "target_kind": "plague_ward",
	})
	var gw_after := int(sim.get_abbey(abbey_hosp)["settlement_goodwill_bp"])
	_check(dis_before == 2 and bool(triage_slot["ok"]) and bool(triage_slot["used_live_disease"]) and dis_after == 0 \
		and bool(triage_ward["ok"]) and int(triage_ward["remaining_cases"]) == 0 and gw_after > gw_before,
		"G3.2: Hospitalier Infirmary cured live FullNeedsDiseaseSim camp_pox/chill_fever & cleared Chronicle plague ward",
		"slot_dis=%d->%d ward_cured=%d goodwill=%d->%d" % [
			dis_before, dis_after, int(triage_ward.get("cured_peasants", 0)), gw_before, gw_after])

	_check((not bool(no_herbs["ok"])) and String(no_herbs["error"]) == "insufficient_medicinal_herbs",
		"G3.3 NegControl: Infirmary triage rejected cleanly when apothecary herb stock is empty",
		"err=%s" % String(no_herbs.get("error", "")))

	# Abbey Brewhouse & Apiary: brew Trappist Ale & Honeycomb Mead via live CulinaryBrewingSim, age 65 days -> vintage, bottle into ItemLedger!
	var brew_ale := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_brew, "action": "brew_monastic_cask", "brew_style": "trappist_ale",
	})
	var brew_mead := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_brew, "action": "brew_monastic_cask", "brew_style": "honeycomb_mead",
	})
	sim.advance_days(65)
	var bot_ale := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_brew, "action": "bottle_abbey_vintage", "cask_record_id": int(brew_ale["cask_record_id"]),
	})
	var bot_mead := sim.submit_command(0, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_brew, "action": "bottle_abbey_vintage", "cask_record_id": int(brew_mead["cask_record_id"]),
	})
	var acct := sim.audit_copper_accounting()
	_check(bool(brew_ale["ok"]) and bool(brew_ale["used_live_culinary"]) and bool(brew_mead["ok"]) \
		and bool(bot_ale["ok"]) and String(bot_ale["stage"]) == "vintage" and int(bot_ale["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and bool(bot_mead["ok"]) and String(bot_mead["stage"]) == "vintage" and bool(acct["ok"]),
		"G3.4: Abbey Brewhouse & Apiary fermented/aged Trappist Ale & Honeycomb Mead via live CulinaryBrewingSim -> $i64 vintage",
		"ale=%s(%d cp) mead=%s(%d cp) drift=%d" % [
			String(bot_ale["stage"]), int(bot_ale["sale_cp"]), String(bot_mead["stage"]), int(bot_mead["sale_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g3_infirmary_brewhouse", sim.state_hash(), int(bot_ale["sale_cp"]), int(bot_mead["sale_cp"])])


# ===================================================================== Gate G4: Live TrialSim 40-Day Right of Sanctuary Asylum Law

func _gate_g4_trial_sim_40_day_sanctuary_asylum_and_violation() -> void:
	print("\n[Gate G4] Live TrialSim 40-Day Right of Sanctuary Asylum, Watch Arrest Block, Penance Redemption & Violation")
	var nf := NoticeFeed.new(true)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED)
	trial_sim.notice_feed = nf

	var sim := MonasticAbbeySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, null, null, null, null, null, trial_sim, null)
	sim.register_slot(0, "Clean Pilgrim", "Pilgrim", "imperial", 2000, 88300)
	sim.register_slot(1, "Fugitive Corwin", "Wanted Fugitive", "hearthfolk", 2000, 88301)
	var abbey_sanct := sim.abbey_id_for_order("silver_cloister")

	# Clean citizen cannot abuse Sanctuary!
	var clean_deny := sim.submit_command(0, &"abbey_sanctuary_action", {"abbey_id": abbey_sanct, "action": "claim_sanctuary"})

	# Slot 1 commits crime in live TrialSim -> wanted with 180 cp bounty -> claims 40-Day Sanctuary -> Watch arrest BLOCKED!
	trial_sim.record_crime(1, {
		"deed_kind": "Theft",
		"subtype": "crown_tax_chest",
		"faction_id": "crown_watch",
		"bounty_delta": 180,
		"witness_ids": [9011],
		"tick": sim.current_tick,
		"traced": true,
	})
	var claim_r := sim.submit_command(1, &"abbey_sanctuary_action", {
		"abbey_id": abbey_sanct, "action": "claim_sanctuary", "jurisdiction": "crown_watch",
	})
	var arrest_blocked := sim.attempt_watch_arrest(1, "crown_watch")
	_check((not bool(clean_deny["ok"])) and String(clean_deny["error"]) == "not_wanted_for_sanctuary" \
		and bool(claim_r["ok"]) and String(claim_r["event_code"]) == "sanctuary_granted" and int(claim_r["days_remaining"]) == 40 \
		and (not bool(arrest_blocked["arrested"])) and String(arrest_blocked["error"]) == "blocked_by_sanctuary_asylum",
		"G4.1: Wanted Fugitive granted 40-Day Sanctuary Asylum blocking Watch arrest (clean citizen denied)",
		"clean_err=%s days=%d arrest_err=%s" % [
			String(clean_deny["error"]), int(claim_r["days_remaining"]), String(arrest_blocked["error"])])

	# Clean Penance Redemption settles live TrialSim bounty -> 0 cp, wanted -> false!
	var pen_r := sim.submit_command(1, &"abbey_sanctuary_action", {
		"abbey_id": abbey_sanct, "action": "pay_penance_redemption",
	})
	var ts_after_pen := trial_sim.get_slot_status(1)
	var acct := sim.audit_copper_accounting()
	_check(bool(pen_r["ok"]) and String(pen_r["event_code"]) == "redeemed_by_penance" \
		and int(ts_after_pen["bounty_cp"]) == 0 and (not bool(ts_after_pen["wanted"])) and bool(acct["ok"]),
		"G4.2: Penance Redemption clears live TrialSim bounty -> 0 & wanted -> false with 0 cp drift",
		"paid=%d cp rem_bounty=%d wanted=%s drift=%d" % [
			int(pen_r["total_paid_cp"]), int(ts_after_pen["bounty_cp"]), str(ts_after_pen["wanted"]), int(acct["total_drift_cp"])])

	# Negative Control 1: Violence inside Sanctuary -> `sanctuary_violated`, asylum revoked, Excommunication, Watch arrest SUCCEEDS!
	trial_sim.record_crime(1, {
		"deed_kind": "Theft",
		"subtype": "abbey_road_poach",
		"faction_id": "crown_watch",
		"bounty_delta": 140,
		"witness_ids": [9012],
		"tick": sim.current_tick,
		"traced": true,
	})
	sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": abbey_sanct, "action": "claim_sanctuary", "jurisdiction": "crown_watch"})
	var viol_r := sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": abbey_sanct, "action": "commit_sanctuary_violence"})
	var arrest_unblocked := sim.attempt_watch_arrest(1, "crown_watch")
	_check(bool(viol_r["ok"]) and String(viol_r["event_code"]) == "sanctuary_violated" \
		and bool(viol_r["asylum_revoked"]) and bool(viol_r["excommunicated"]) \
		and bool(sim.get_slot_state(1)["excommunicated"]) \
		and bool(arrest_unblocked["arrested"]) and bool(arrest_unblocked["trial_opened"]),
		"G4.3 NegControl: Violence inside Sanctuary triggers sanctuary_violated, Excommunication & unblocks Watch arrest!",
		"excomm=%s arrested=%s trial_opened=%s" % [
			str(viol_r["excommunicated"]), str(arrest_unblocked["arrested"]), str(arrest_unblocked["trial_opened"])])

	# Negative Control 2: 40-day clock expiry unblocks Watch arrest on Slot 2!
	sim.register_slot(2, "Fugitive Edric", "Fugitive", "hearthfolk", 1500, 88302)
	trial_sim.record_crime(2, {
		"deed_kind": "Theft",
		"subtype": "smuggling",
		"faction_id": "crown_watch",
		"bounty_delta": 110,
		"witness_ids": [9019],
		"tick": sim.current_tick,
		"traced": true,
	})
	sim.submit_command(2, &"abbey_sanctuary_action", {"abbey_id": abbey_sanct, "action": "claim_sanctuary", "jurisdiction": "crown_watch"})
	var blk_day20 := sim.advance_days(20)
	var still_safe := sim.attempt_watch_arrest(2, "crown_watch")
	var exp_day41 := sim.advance_days(21)
	var after_40 := sim.attempt_watch_arrest(2, "crown_watch")
	_check(bool(blk_day20["ok"]) and (not bool(still_safe["arrested"])) \
		and (2 in (exp_day41["expired_sanctuaries"] as Array)) \
		and String(sim.get_sanctuary(2)["status"]) == "sanctuary_expired" and bool(after_40["arrested"]),
		"G4.4 NegControl: 40-day Sanctuary clock shields through day 20, expires on day 41 & unblocks Watch arrest",
		"day20_blocked=%s day41_expired=%s day41_arrested=%s" % [
			str(not bool(still_safe["arrested"])), String(sim.get_sanctuary(2)["status"]), str(after_40["arrested"])])

	_digest_parts.append(["g4_sanctuary", sim.state_hash(), int(viol_r["bounty_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_isolation_and_zero_drift_accounting() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Patron Hospitaller vs Slot 1 Fugitive & Forged-Relic Interdict)")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 88400, "Lady Hildegard", "St. Aurelian's Ford", "imperial", 6000)
	ledger.join_player(1, 88401, "Rogue Corwin", "Honeybrook Priory", "hearthfolk", 6000)
	var rel_sim := ReligionMythsSim.new(WORLD_SEED, nf)
	var herb_sim := HerbalismSim.new(WORLD_SEED, 1440 * 14, true)
	var dis_sim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED, null, nf)
	var cul_sim := CulinaryBrewingSim.new(WORLD_SEED, 1440 * 14, true)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED)
	trial_sim.notice_feed = nf

	var sim := MonasticAbbeySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, rel_sim, herb_sim, dis_sim, cul_sim, null, trial_sim, null)
	sim.register_slot(0, "Lady Hildegard", "Patron Hospitaller", "imperial", 6000, 88400)
	sim.register_slot(1, "Rogue Corwin", "Fugitive & Pedlar", "hearthfolk", 6000, 88401)

	var abbey_a := sim.abbey_id_for_order("silver_cloister")
	var abbey_b := sim.abbey_id_for_order("golden_skep")

	# Slot 0: Endows Physic Garden, harvests herbs, enshrines authentic $i64 Saint's Relic, cures plague ward, brews Trappist ale!
	sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": abbey_a, "action": "endow_physic_garden"})
	sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": abbey_a, "action": "harvest_physic_garden", "species_id": "feverfew"})
	sim.submit_command(0, &"abbey_enshrine_relic", {"abbey_id": abbey_a, "relic_mode": "authentic", "relic_name": "Chasse of St. Hildegard"})
	sim.submit_command(0, &"abbey_infirmary_triage", {"abbey_id": abbey_a, "target_kind": "plague_ward"})
	var s0_cask := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": abbey_a, "action": "brew_monastic_cask", "brew_style": "trappist_ale"})

	# Slot 1: Wanted in TrialSim, claims Sanctuary at Abbey B, enshrines FORGED relic at Abbey B, gets hit with Interdict & violates Sanctuary!
	trial_sim.record_crime(1, {"deed_kind": "Theft", "subtype": "relic_theft", "faction_id": "crown_watch", "bounty_delta": 220, "witness_ids": [9055], "tick": sim.current_tick, "traced": true})
	sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": abbey_b, "action": "claim_sanctuary", "jurisdiction": "crown_watch"})
	sim.submit_command(1, &"abbey_enshrine_relic", {"abbey_id": abbey_b, "relic_mode": "forged", "relic_name": "Counterfeit Brass Skull"})
	sim.submit_command(1, &"abbey_audit_reliquary", {"abbey_id": abbey_b})
	sim.submit_command(1, &"abbey_sanctuary_action", {"abbey_id": abbey_b, "action": "commit_sanctuary_violence"})

	sim.advance_days(15)
	var s0 := sim.get_slot_state(0)
	var s1 := sim.get_slot_state(1)
	var ab_a := sim.get_abbey(abbey_a)
	var ab_b := sim.get_abbey(abbey_b)
	var ts0 := trial_sim.get_slot_status(0)
	var ts1 := trial_sim.get_slot_status(1)

	_check((not bool(s0["excommunicated"])) and (s0["interdicted_abbeys"] as Array).is_empty() \
		and (not bool(ab_a["interdict_active"])) and (not bool(ts0["wanted"])) and int(s0["alms_received_cp"]) > 0 \
		and bool(s1["excommunicated"]) and bool(ab_b["interdict_active"]) and bool(ts1["wanted"]) \
		and int(ab_a["pilgrim_last_day"]) > int(ab_b["pilgrim_last_day"]) * 8,
		"G5.1: Strict 2P isolation — Slot 1 Interdict/Excommunication/Bounty causes ZERO bleed into Slot 0 or Abbey A",
		"A_pilgrims=%d/d (interdict=%s) vs B_pilgrims=%d/d (interdict=%s) S0_excomm=%s S1_excomm=%s" % [
			int(ab_a["pilgrim_last_day"]), str(ab_a["interdict_active"]),
			int(ab_b["pilgrim_last_day"]), str(ab_b["interdict_active"]),
			str(s0["excommunicated"]), str(s1["excommunicated"])])

	# Cross-slot mutation guard + 0 cp drift check!
	var steal_cask := sim.submit_command(1, &"abbey_endow_and_cultivate", {
		"abbey_id": abbey_a, "action": "bottle_abbey_vintage", "cask_record_id": int(s0_cask["cask_record_id"]),
	})
	var acct := sim.audit_copper_accounting()
	_check((not bool(steal_cask["ok"])) and String(steal_cask["error"]) == "cask_owned_by_other_slot" and bool(acct["ok"]),
		"G5.2: Cross-slot cask tampering rejected & 0 cp accounting drift across 2P co-op session",
		"err=%s drift=%d cp total_alms=%d cp" % [String(steal_cask["error"]), int(acct["total_drift_cp"]), int(acct["total_alms_cp"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash(), int(s0["alms_received_cp"]), int(ab_a["pilgrim_last_day"]), int(ab_b["pilgrim_last_day"])])


# ===================================================================== Gate G6: Lossless $i64, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 State Persistence, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(113)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 88500, "Brother Anselm", "St. Aurelian's Ford", "imperial", 5000)
	var sim := MonasticAbbeySim.new(WORLD_SEED)
	sim.attach_subsystems(null, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Brother Anselm", "Patron Hospitaller", "imperial", 5000, 88500)
	sim.register_slot(1, "Fugitive Corwin", "Wanted Fugitive", "hearthfolk", 3000, 88501)

	var aid := sim.abbey_id_for_order("true_reliquary")
	var ensh := sim.submit_command(0, &"abbey_enshrine_relic", {"abbey_id": aid, "relic_mode": "authentic"})
	var cask := sim.submit_command(0, &"abbey_endow_and_cultivate", {"abbey_id": aid, "action": "brew_monastic_cask"})
	sim.advance_days(16)
	var orig_hash := sim.state_hash()
	var rid := int(ensh["relic_record_id"])
	var cid := int(cask["cask_record_id"])

	# G6.1: export_state_dict / import_state_dict lossless $i64 + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := MonasticAbbeySim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["total_alms_collected_cp"] = int(bad_snap["total_alms_collected_cp"]) + 999
	var bad_imp := MonasticAbbeySim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and aid > RealmRng.MAX_JSON_SAFE_INT and rid > RealmRng.MAX_JSON_SAFE_INT and cid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.abbeys.has(aid) and sim2.relics.has(rid) and sim2.monastic_casks.has(cid) \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict round-trip bit-identical & tampered checksum rejected",
		"hash=%s aid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(aid), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := MonasticAbbeySim.unpack_format3_envelope(env_bytes)
	var restored: MonasticAbbeySim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := MonasticAbbeySim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := MonasticAbbeySim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/world/monasteries/**
	var files := _list_gd_files("res://world/monasteries")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var code_part := lines[li].split("#")[0].strip_edges()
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(aid), RealmRng.to_hex64(rid)])


# ===================================================================== Shared Verification Helpers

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
