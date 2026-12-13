extends SceneTree
## Integrated Headless Gate Suite (27 Gates) for Frontier Wilderness Expeditions,
## Basecamps, Forward Supply Depots, Extreme-Biome Survival Logistics & Lost-City Discovery
## natively inside `game/travel/expeditions/` for REALM: Living World (`RealmGDX`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/expeditions/tests/test_wilderness_expeditions_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7171717171717171  # > 2^52, exercises lossless $i64!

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


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX FRONTIER WILDERNESS EXPEDITIONS, BASECAMPS & LOST CITIES GATE SUITE ===")

	WildernessExpeditionSim.ensure_commands_registered()

	_gate_g1_commands_and_16_expedition_dioramas()
	_gate_g2_chronicle_anchoring_weight_budget_and_depots()
	_gate_g3_extreme_biome_weather_needs_and_scurvy_physics()
	_gate_g4_cartography_codex_lost_city_and_i64_relics()
	_gate_g5_strict_2p_coop_frontier_race_and_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== WILDERNESS EXPEDITIONS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 131) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Expedition Dioramas

func _gate_g1_commands_and_16_expedition_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Expedition CommandOps & 4 Frontier Voxel Dioramas x 4 Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in WildernessExpeditionSim.EXPEDITION_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"exped_pack_provisions", {"expedition_id": 1})
	_check(cmds_ok and WildernessExpeditionSim.EXPEDITION_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Expedition CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [WildernessExpeditionSim.EXPEDITION_COMMANDS.size(), bad_args])

	var exp_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 8801, "imperial", {
		"division": "saltire",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "star",
		"charge_tincture": "or",
		"entity_name": "Royal Geographical Society",
	})

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in ExpeditionCampVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ExpeditionCampVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ExpeditionCampVoxelBuilder.plan_for({
				"assembly_id": aid,
				"seed": 9100 + i * 41,
				"facing": fac,
				"expedition_arms": exp_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ExpeditionCampVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or float(pa["cloth_metallic"]) != 0.0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := ExpeditionCampVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9100 + i * 41, "expedition_arms": exp_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ExpeditionCampVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ExpeditionCampVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-32s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 expedition diorama builds verified — shared palette < 255 & matte non-swaying canvas (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_canvas=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying expedition tent canvas MUST be caught!
	var nc_p := ExpeditionCampVoxelBuilder.plan_for({"assembly_id": &"alpine_ridge_basecamp", "seed": 9199, "expedition_arms": exp_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ExpeditionCampVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ExpeditionCampVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var oak_id: int = pal.groups[&"oak"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 65, nc_o.y + 80, nc_o.z + 90, oak_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 20, oak_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var tent_id := int((bad_pal.groups[&"tent_canvas"] as Array)[0])
	(bad_entries[tent_id] as Array)[1] = 0.55  # Inject forbidden canvas sway!
	var cloth_neg := ExpeditionCampVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying tent canvas caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Anchoring, Weight Budget & Forward Supply Depots

func _gate_g2_chronicle_anchoring_weight_budget_and_depots() -> void:
	print("\n[Gate G2] Live Chronicle Frontier Anchoring, Charter Conservation (0 cp drift), Weight Limits & Supply Depots")
	var ch := _make_live_chronicle(131)
	var sim := WildernessExpeditionSim.new(WORLD_SEED, 1440 * 20, 318)
	var nf := NoticeFeed.new(true)
	var carto := CartographySim.new(WORLD_SEED, 1440 * 20, 318)
	carto.sync_from_chronicle(ch)
	sim.attach_subsystems(nf, null, null, null, carto)
	sim.join_slot(0, 92001, "Captain Astrid Nordstrom", 1400, "fjordfolk")

	var sync_r := sim.sync_from_chronicle(ch)
	var towns := sim.list_launch_town_ids()
	var pats := sim.list_patron_ids()
	var all_theatres_ok := true
	for th_id: String in WildernessExpeditionSim.VALID_THEATRES:
		if sim.get_theatre_anchor(th_id).is_empty():
			all_theatres_ok = false
	_check(bool(sync_r["ok"]) and sim.chronicle_bound and towns.size() >= 3 and pats.size() >= 1 and all_theatres_ok,
		"G2.1: Live C++ Chronicle frontier launch towns & Royal Society patrons anchored across all 4 theatres",
		"towns=%d patrons=%d theatres=4/4" % [towns.size(), pats.size()])

	# Charter an expedition with 0 cp accounting drift & verify $i64 ID > 2^53-1!
	var coin_0 := sim.total_system_coin_cp()
	var anc := sim.get_theatre_anchor("alpine_summit_pass")
	var ch_r := sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass",
		"expedition_name": "Frostspire Survey Column",
		"launch_town_id": int(anc["launch_town_id"]),
		"transport_mode": "pack_mules",
	})
	var eid := int(ch_r.get("expedition_id", 0))
	var coin_1 := sim.total_system_coin_cp()
	_check(bool(ch_r["ok"]) and eid > RealmRng.MAX_JSON_SAFE_INT and coin_0 == coin_1 and int(ch_r["coin_drift_cp"]) == 0,
		"G2.2: Chartered Frontier Expedition with Royal Society grant & exact 0 cp accounting drift",
		"exped_id=0x%s grant=%d cp drift=%d" % [RealmRng.to_hex64(eid).substr(0, 12), int(ch_r["sponsor_grant_cp"]), coin_1 - coin_0])

	# Negative Control: Exceed pack-mule 120,000 g capacity -> MUST return `overloaded_rejected` with 0 mutation & 0 cp drift!
	var ov_r := sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": eid,
		"manifest": {"hardtack_days": 85},  # 85 * 1600 g = 136,000 g > 120,000 g!
	})
	var coin_2 := sim.total_system_coin_cp()
	_check((not bool(ov_r["ok"])) and String(ov_r.get("error", "")) == "overloaded_rejected" \
			and int(sim.get_expedition(eid)["current_load_g"]) == 0 and coin_2 == coin_0,
		"G2.3 NegControl: Overloaded pack-mule manifest strictly rejected (overloaded_rejected, 0 mutation, 0 drift)",
		"attempted=%dg max=%dg" % [int(ov_r.get("attempted_load_g", 0)), int(ov_r.get("max_capacity_g", 0))])

	# Pack balanced alpine provisions, establish forward Supply Depot, verify weight drop & safe winter retreat!
	var pk_r := sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": eid,
		"manifest": {
			"hardtack_days": 20,
			"antiscorbutic_days": 20,
			"fur_parkas": 4,
			"stove_fuel_days": 20,
			"climbing_gear": 1,
		},
	})
	var load_before := int(pk_r.get("current_load_g", 0))
	var dep_r := sim.submit_command(0, &"exped_establish_depot", {
		"expedition_id": eid,
		"depot_name": "Ice-Ridge Cache Alpha",
		"cached_manifest": {"hardtack_days": 8, "antiscorbutic_days": 8, "stove_fuel_days": 8},
	})
	var dep_id := int(dep_r.get("depot_id", 0))
	var load_after := int(dep_r.get("sled_load_after_g", 0))
	# Advance 1 leg then execute emergency safe winter retreat back to stocked depot!
	var leg1 := sim.submit_command(0, &"exped_advance_stage", {"expedition_id": eid, "days": 4, "march_mode": "daylight"})
	var ret_r := sim.submit_command(0, &"exped_advance_stage", {"expedition_id": eid, "days": 2, "march_mode": "retreat_to_depot"})
	var coin_3 := sim.total_system_coin_cp()
	_check(bool(pk_r["ok"]) and bool(dep_r["ok"]) and dep_id > RealmRng.MAX_JSON_SAFE_INT \
			and load_after < load_before and bool(leg1["ok"]) and bool(ret_r["ok"]) \
			and String(ret_r["status"]) == "safe_depot_retreat" and int(ret_r["crew_lost"]) == 0 \
			and int(ret_r["depot_retrieved_g"]) > 0 and coin_3 == coin_0,
		"G2.4: Forward Supply Depot caching reduced mule load, enabled safe blizzard retreat (0 fatalities, 0 cp drift)",
		"before=%dg after=%dg retrieved=%dg" % [load_before, load_after, int(ret_r["depot_retrieved_g"])])

	_digest_parts.append(["g2_depots", RealmRng.to_hex64(eid), RealmRng.to_hex64(dep_id), load_before, load_after, coin_3])


# ===================================================================== Gate G3: Extreme-Biome Weather + FullNeedsDiseaseSim + Scurvy Physics

func _gate_g3_extreme_biome_weather_needs_and_scurvy_physics() -> void:
	print("\n[Gate G3] Live WeatherClimateSim + FullNeedsDiseaseSim Exposure (Frostbite, Heatstroke & 21-Day Scurvy)")
	var sim := WildernessExpeditionSim.new(WORLD_SEED + 11, 1440 * 30, 318)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED + 11, "alpine", 1440 * 30)
	var needs := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 11, null, nf)
	var herb := HerbalismSim.new(WORLD_SEED + 11, 1440 * 30)
	var cul := CulinaryBrewingSim.new(WORLD_SEED + 11, 1440 * 30)

	sim.attach_subsystems(nf, null, weather, needs, null, null, null, cul, herb)
	sim.join_slot(0, 93001, "Dr. Helena Vane (Equipped)", 2500, "fjordfolk")
	sim.join_slot(1, 93002, "Percival Rash (Under-Equipped)", 2500, "imperial")
	var lt := sim.list_launch_town_ids()[0]

	# G3.1: Alpine Glacier -18.0°C Blizzard — Frostbite/Hypothermia WITHOUT furs/fuel vs SAFE PASS WITH furs & stove!
	weather.set_biome("alpine", false)
	weather.set_weather_override("blizzard", "Winter", 2, 240, 315, -180, 9600, 24, 0)
	var e_warm := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass", "expedition_name": "Warm Alpine Team", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e_warm,
		"manifest": {"hardtack_days": 12, "antiscorbutic_days": 12, "fur_parkas": 4, "stove_fuel_days": 12, "climbing_gear": 1},
	})
	var warm_leg := sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e_warm, "days": 5, "march_mode": "daylight"})

	var e_cold := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass", "expedition_name": "Uninsulated Alpine Dash", "launch_town_id": lt, "transport_mode": "pack_mules",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e_cold,
		"manifest": {"hardtack_days": 12, "fur_parkas": 0, "stove_fuel_days": 0},
	})
	var cold_leg := sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e_cold, "days": 5, "march_mode": "daylight"})
	var cold_needs := needs.state_of(1)
	var warm_needs := needs.state_of(0)
	_check((not bool(warm_leg["frostbite"])) and bool(cold_leg["frostbite"]) and bool(cold_leg["hypothermia"]) \
			and int(cold_leg["ambient_temp_dc"]) == -180 and float(cold_needs["cold"]) > float(warm_needs["cold"]),
		"G3.1: Alpine -18.0°C blizzard triggered frostbite/hypothermia without furs+stove vs safe pass with furs+stove",
		"temp=-18.0C cold_slot1=%.1f warm_slot0=%.1f" % [float(cold_needs["cold"]), float(warm_needs["cold"])])

	# G3.2: Scorching Desert +46.0°C Sandstorm — Heatstroke on daylight march without waterskins vs SAFE nocturnal march + waterskins!
	weather.set_biome("desert_dunes", false)
	weather.set_weather_override("sandstorm", "Summer", 14, 280, 120, 460, 0, 16, 0)
	var e_noct := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "salt_waste_erg", "expedition_name": "Nocturnal Oasis Survey", "launch_town_id": lt, "transport_mode": "desert_camels",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e_noct,
		"manifest": {"hardtack_days": 10, "antiscorbutic_days": 10, "waterskins_days": 16},
	})
	var noct_leg := sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e_noct, "days": 5, "march_mode": "nocturnal"})

	var e_sun := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "salt_waste_erg", "expedition_name": "Midday Dehydration Folly", "launch_town_id": lt, "transport_mode": "pack_mules",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e_sun,
		"manifest": {"hardtack_days": 10, "waterskins_days": 0},
	})
	var sun_leg := sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e_sun, "days": 5, "march_mode": "daylight"})
	_check((not bool(noct_leg["heatstroke"])) and bool(sun_leg["heatstroke"]) \
			and int(sun_leg["ambient_temp_dc"]) == 460 and int(noct_leg["effective_temp_dc"]) == 270,
		"G3.2: Desert +46.0°C sandstorm triggered heatstroke in daylight w/o water vs safe nocturnal march + waterskins",
		"daylight_eff=+46.0C nocturnal_eff=+27.0C")

	# G3.3: Extended 21-Day Jungle Trek (>14 days) — Hardtack-only `scurvy_outbreak` vs Antiscorbutic citrus/spruce (0 scurvy!)
	weather.set_biome("jungle", false)
	weather.set_weather_override("rain", "Summer", 10, 90, 180, 320, 6200, 200, 0)
	var cert_r := sim.certify_antiscorbutic_rations(0, 24, "Spruce-needle & preserved lime antiscorbutic kegs")
	var e_citrus := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "sunken_jungle_citadel", "expedition_name": "Veridia Botanical Survey", "launch_town_id": lt, "transport_mode": "porter_column",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e_citrus,
		"manifest": {"hardtack_days": 22, "antiscorbutic_days": 22, "medicine_kits": 2},
	})
	for _leg in 3:
		sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e_citrus, "days": 7, "march_mode": "daylight"})
	var cit_exp := sim.get_expedition(e_citrus)

	var e_hardtack := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "sunken_jungle_citadel", "expedition_name": "Salted-Hardtack March", "launch_town_id": lt, "transport_mode": "porter_column",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e_hardtack,
		"manifest": {"hardtack_days": 22, "antiscorbutic_days": 0, "medicine_kits": 2},
	})
	for _leg in 3:
		sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e_hardtack, "days": 7, "march_mode": "daylight"})
	var hard_exp := sim.get_expedition(e_hardtack)
	_check(bool(cert_r["ok"]) and (cert_r["sources"] as Array).size() >= 4 \
			and int(cit_exp["trek_days_elapsed"]) == 21 and not ("scurvy_outbreak" in (cit_exp["active_conditions"] as Array)) \
			and int(hard_exp["trek_days_elapsed"]) == 21 and ("scurvy_outbreak" in (hard_exp["active_conditions"] as Array)),
		"G3.3: 21-day hardtack-only trek triggered scurvy_outbreak vs Herbalism+Culinary antiscorbutic citrus (0 scurvy!)",
		"citrus_vitC=%d bp hardtack_vitC=%d bp" % [int(cit_exp["vitamin_c_bp"]), int(hard_exp["vitamin_c_bp"])])

	# G3.4: Combined `frostbite` + `scurvy_outbreak` forces `expedition_failed_retreat` with crew losses & blocks claim!
	weather.set_biome("glacier", false)
	weather.set_weather_override("blizzard", "Winter", 3, 290, 0, -240, 9600, 20, 0)
	var e_doom := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "polar_glacier_strait", "expedition_name": "Doomed Polar Rush", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e_doom,
		"manifest": {"hardtack_days": 20, "antiscorbutic_days": 0, "fur_parkas": 0, "stove_fuel_days": 0},
	})
	sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e_doom, "days": 8, "march_mode": "daylight"})
	var doom_leg2 := sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e_doom, "days": 8, "march_mode": "daylight"})
	var bad_claim := sim.submit_command(1, &"exped_claim_discovery", {"expedition_id": e_doom, "custom_name": "Stolen Glory"})
	_check(String(doom_leg2["status"]) == "expedition_failed_retreat" and int(doom_leg2["crew_lost"]) > 0 \
			and bool(doom_leg2["scurvy_outbreak"]) and bool(doom_leg2["frostbite"]) and not bool(bad_claim["ok"]),
		"G3.4: Combined scurvy_outbreak + frostbite forced expedition_failed_retreat w/ crew losses & blocked claim",
		"status=%s lost=%d claim_err=%s" % [String(doom_leg2["status"]), int(doom_leg2["crew_lost"]), String(bad_claim.get("error", ""))])

	_digest_parts.append(["g3_survival", int(cit_exp["vitamin_c_bp"]), int(hard_exp["vitamin_c_bp"]), int(doom_leg2["crew_lost"])])


# ===================================================================== Gate G4: Cartography Fog Reveal, Codex Unlock, Lost City & $i64 Relics

func _gate_g4_cartography_codex_lost_city_and_i64_relics() -> void:
	print("\n[Gate G4] Live CartographySim Fog Reveal, WorldCodexModel Unlocks, First-Discovery Rights & $i64 Relics")
	var ch := _make_live_chronicle(131)
	var sim := WildernessExpeditionSim.new(WORLD_SEED + 22, 1440 * 40, 318)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 22, 318, 1440 * 40)
	var carto := CartographySim.new(WORLD_SEED + 22, 1440 * 40, 318)
	var codex := WorldCodexModel.new(WORLD_SEED + 22, ch, true)
	var arch := ExcavationSim.new(WORLD_SEED + 22, 1440 * 40, 318)
	var weather := WeatherClimateSim.new(WORLD_SEED + 22, "alpine", 1440 * 40)
	weather.set_weather_override("blizzard", "Winter", 4, 220, 300, -180, 9400, 24, 0)

	carto.sync_from_chronicle(ch)
	sim.sync_from_chronicle(ch)
	ledger.join_player(0, 94001, "Lady Beatrice Sterling", "Highcrown", "imperial", 1500)
	ledger.join_player(1, 94002, "Captain Hugo Brass", "Ashwick", "hearthfolk", 1500)
	arch.join_slot(0, 94001, "Lady Beatrice Sterling", 1500, "imperial")
	sim.attach_subsystems(nf, ledger, weather, null, carto, codex, arch)
	sim.join_slot(0, 94001, "Lady Beatrice Sterling", 1500, "imperial")
	sim.join_slot(1, 94002, "Captain Hugo Brass", 1500, "hearthfolk")

	var lt := int(sim.get_theatre_anchor("alpine_summit_pass")["launch_town_id"])
	var coin_0 := sim.total_system_coin_cp()

	var e0 := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass", "expedition_name": "Sterling Royal Alpine", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e0,
		"manifest": {"hardtack_days": 22, "antiscorbutic_days": 22, "fur_parkas": 4, "stove_fuel_days": 22, "climbing_gear": 1},
	})
	var fog_before := int(carto.get_slot_state(0)["charted_cells"])
	for _s in 4:
		sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	var fog_after := int(carto.get_slot_state(0)["charted_cells"])
	var codex_disc := codex.get_slot_discovered_ids(0)
	_check(fog_after > fog_before and fog_after >= 60 and codex_disc.size() >= 2 \
			and String(sim.get_expedition(e0)["status"]) == "lost_city_reached",
		"G4.1: Advancing expedition stages revealed deep CartographySim Fog-of-War & unlocked WorldCodexModel entries",
		"charted_cells=%d->%d codex_unlocked=%d" % [fog_before, fog_after, codex_disc.size()])

	# Claim Lost-City First-Discovery Naming Rights!
	var cl0 := sim.submit_command(0, &"exped_claim_discovery", {
		"expedition_id": e0,
		"custom_name": "Citadel of the Sterling Star",
	})
	var coin_1 := sim.total_system_coin_cp()
	var nf_toasts := nf.get_toasts(0)
	var nf_journal := nf.get_journal(0)
	var gazette_hit := false
	for tv in nf_toasts:
		if String((tv as Dictionary).get("text", "")).find("Citadel of the Sterling Star") != -1:
			gazette_hit = true
	for jv in nf_journal:
		if String((jv as Dictionary).get("text", "")).find("Citadel of the Sterling Star") != -1:
			gazette_hit = true
	_check(bool(cl0["ok"]) and bool(cl0["is_first_discovery"]) and bool(cl0["gold_medal_awarded"]) \
			and String(cl0["inscribed_name"]) == "Citadel of the Sterling Star" \
			and coin_1 == coin_0 and int(cl0["coin_drift_cp"]) == 0 and gazette_hit,
		"G4.2: Claimed First-Discovery Naming Rights, Royal Society Gold Medal, Gazette NoticeFeed & 0 cp drift",
		"inscribed='%s' bounty=%d cp drift=%d" % [String(cl0["inscribed_name"]), int(cl0["bounty_paid_cp"]), coin_1 - coin_0])

	# Verify BOTH promoted `$i64` ItemLedger items (Royal Geographical Charter & Lost-City Crown Relic)!
	var ch_iid := int(cl0["charter_item_id"])
	var rl_iid := int(cl0["relic_item_id"])
	var ch_item := ledger.get_item(0, ch_iid)
	var rl_item := ledger.get_item(0, rl_iid)
	var disc_rec := sim.get_discovery(int(cl0["discovery_id"]))
	_check(ch_iid > RealmRng.MAX_JSON_SAFE_INT and rl_iid > RealmRng.MAX_JSON_SAFE_INT \
			and ch_item != null and ch_item.promoted and rl_item != null and rl_item.promoted \
			and bool(disc_rec["archaeology_linked"]),
		"G4.3: Minted promoted $i64 Royal Geographical Charter & Lost-City Crown Relic into ItemLedger + Arch link",
		"charter=0x%s relic=0x%s" % [RealmRng.to_hex64(ch_iid).substr(0, 12), RealmRng.to_hex64(rl_iid).substr(0, 12)])

	# Negative Control: Double-claim rejected & second explorer CANNOT overwrite First-Discovery Naming Rights!
	var dup_cl := sim.submit_command(0, &"exped_claim_discovery", {"expedition_id": e0, "custom_name": "Duplicate"})
	var e1 := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "alpine_summit_pass", "expedition_name": "Latecomer Alpine", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e1,
		"manifest": {"hardtack_days": 22, "antiscorbutic_days": 22, "fur_parkas": 4, "stove_fuel_days": 22, "climbing_gear": 1},
	})
	for _s in 4:
		sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e1, "days": 5, "march_mode": "daylight"})
	var cl1 := sim.submit_command(1, &"exped_claim_discovery", {"expedition_id": e1, "custom_name": "Hugo's Fake Peak"})
	_check((not bool(dup_cl["ok"])) and bool(cl1["ok"]) and (not bool(cl1["is_first_discovery"])) \
			and (not bool(cl1["gold_medal_awarded"])) and String(cl1["inscribed_name"]) == "Citadel of the Sterling Star",
		"G4.4 NegControl: Double-claim blocked & rival cannot steal First-Discovery Naming Rights or Gold Medal",
		"inscribed_preserved='%s' rival_first=%s" % [String(cl1["inscribed_name"]), str(cl1["is_first_discovery"])])

	_digest_parts.append(["g4_discovery", RealmRng.to_hex64(ch_iid), RealmRng.to_hex64(rl_iid), fog_after, codex_disc.size()])


# ===================================================================== Gate G5: Strict 2P Co-op Frontier Race & Zero Bleed Isolation

func _gate_g5_strict_2p_coop_frontier_race_and_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Frontier Race (Slot 0 Depot-Chained Polar Victor vs Slot 1 Scurvy/Frostbite Retreat)")
	var ch := _make_live_chronicle(131)
	var sim := WildernessExpeditionSim.new(WORLD_SEED + 33, 1440 * 50, 318)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 33, 318, 1440 * 50)
	var weather := WeatherClimateSim.new(WORLD_SEED + 33, "glacier", 1440 * 50)
	var needs := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED + 33, null, nf)
	var carto := CartographySim.new(WORLD_SEED + 33, 1440 * 50, 318)
	var codex := WorldCodexModel.new(WORLD_SEED + 33, ch, true)
	weather.set_weather_override("blizzard", "Winter", 2, 275, 15, -240, 9600, 20, 0)

	carto.sync_from_chronicle(ch)
	sim.sync_from_chronicle(ch)
	ledger.join_player(0, 95001, "Commander Freya Lindholm (Slot 0)", "Skaldhaven", "fjordfolk", 1800)
	ledger.join_player(1, 95002, "Lord Barnaby Rush (Slot 1)", "Highcrown", "imperial", 1800)
	sim.attach_subsystems(nf, ledger, weather, needs, carto, codex)
	sim.join_slot(0, 95001, "Commander Freya Lindholm", 1800, "fjordfolk")
	sim.join_slot(1, 95002, "Lord Barnaby Rush", 1800, "imperial")

	var lt := int(sim.get_theatre_anchor("polar_glacier_strait")["launch_town_id"])
	var coin_0 := sim.total_system_coin_cp()

	# Slot 0: Balanced Depot-Chained Polar Glacier Expedition with Antiscorbutic Rations & Winter Furs!
	var e0 := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "polar_glacier_strait", "expedition_name": "Royal Aurora Sled Column", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e0,
		"manifest": {"hardtack_days": 24, "antiscorbutic_days": 24, "fur_parkas": 4, "stove_fuel_days": 24, "climbing_gear": 1},
	})
	sim.submit_command(0, &"exped_establish_depot", {
		"expedition_id": e0, "depot_name": "Aurora Cache I",
		"cached_manifest": {"hardtack_days": 6, "antiscorbutic_days": 6, "stove_fuel_days": 6},
	})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 6, "march_mode": "daylight"})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "depot_resupply"})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	var win0 := sim.submit_command(0, &"exped_claim_discovery", {"expedition_id": e0, "custom_name": "Aurora Vault of Freya"})

	var s0_mid := sim.get_slot_state(0)
	var e0_mid := sim.get_expedition(e0)
	var fog0_mid := int(carto.get_slot_state(0)["charted_cells"])
	_check(bool(win0["ok"]) and bool(win0["is_first_discovery"]) and int(e0_mid["trek_days_elapsed"]) == 21 \
			and int(s0_mid["scurvy_incidents"]) == 0 and int(s0_mid["frostbite_incidents"]) == 0 \
			and int(s0_mid["crew_losses_total"]) == 0 and int(s0_mid["gold_medals"]) == 1,
		"G5.1: Slot 0 victorious 21-day Depot-Chained Polar Expedition (First-Discovery, Gold Medal, $i64 Relic, 0 casualties)",
		"inscribed='%s' days=%d medals=%d" % [String(win0["inscribed_name"]), int(e0_mid["trek_days_elapsed"]), int(s0_mid["gold_medals"])])

	# Slot 1: Overloaded hardtack-only dash -> rejected on overload, then suffers scurvy + frostbite -> forced retreat!
	var e1 := int(sim.submit_command(1, &"exped_charter_expedition", {
		"theatre_id": "polar_glacier_strait", "expedition_name": "Glory-Seeker Dash", "launch_town_id": lt, "transport_mode": "pack_mules",
	})["expedition_id"])
	var ov1 := sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e1, "manifest": {"hardtack_days": 80},
	})
	sim.submit_command(1, &"exped_pack_provisions", {
		"expedition_id": e1, "manifest": {"hardtack_days": 20, "antiscorbutic_days": 0, "fur_parkas": 0, "stove_fuel_days": 0},
	})
	sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e1, "days": 8, "march_mode": "daylight"})
	var fail1 := sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e1, "days": 8, "march_mode": "daylight"})

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var fog0_after := int(carto.get_slot_state(0)["charted_cells"])
	var coin_1 := sim.total_system_coin_cp()
	_check((not bool(ov1["ok"])) and String(ov1["error"]) == "overloaded_rejected" \
			and String(fail1["status"]) == "expedition_failed_retreat" \
			and int(s1_after["scurvy_incidents"]) == 1 and int(s1_after["frostbite_incidents"]) == 1 \
			and int(s1_after["crew_losses_total"]) > 0 and int(s1_after["gold_medals"]) == 0 \
			and int(s0_after["scurvy_incidents"]) == 0 and int(s0_after["frostbite_incidents"]) == 0 \
			and int(s0_after["crew_losses_total"]) == 0 and int(s0_after["coin_cp"]) == int(s0_mid["coin_cp"]) \
			and fog0_after == fog0_mid and coin_1 == coin_0,
		"G5.2: Slot 1 overload rejected + scurvy/frostbite forced retreat with ZERO bleed into Slot 0 (0 cp drift)",
		"s1_lost=%d s0_lost=%d s1_scurvy=%d s0_scurvy=%d" % [
			int(s1_after["crew_losses_total"]), int(s0_after["crew_losses_total"]),
			int(s1_after["scurvy_incidents"]), int(s0_after["scurvy_incidents"])])

	# G5.3 NegControl: Slot 1 attempting to hijack Slot 0's expedition strictly rejected!
	var hj_pack := sim.submit_command(1, &"exped_pack_provisions", {"expedition_id": e0, "manifest": {"hardtack_days": 1}})
	var hj_adv := sim.submit_command(1, &"exped_advance_stage", {"expedition_id": e0, "days": 1, "march_mode": "daylight"})
	var hj_dep := sim.submit_command(1, &"exped_establish_depot", {"expedition_id": e0, "depot_name": "Pirate Cache", "cached_manifest": {"hardtack_days": 1}})
	_check((not bool(hj_pack["ok"])) and (not bool(hj_adv["ok"])) and (not bool(hj_dep["ok"])) \
			and String(hj_pack["error"]) == "not_expedition_owner",
		"G5.3 NegControl: Cross-slot expedition hijack attempts strictly rejected (not_expedition_owner)",
		"errors=%s/%s/%s" % [String(hj_pack["error"]), String(hj_adv["error"]), String(hj_dep["error"])])

	_digest_parts.append(["g5_race", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["crew_losses_total"])])


# ===================================================================== Gate G6: Format-3 .rlmsav $i64 Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(131)
	var sim := WildernessExpeditionSim.new(WORLD_SEED + 44, 1440 * 60, 318)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 44, 318, 1440 * 60)
	var weather := WeatherClimateSim.new(WORLD_SEED + 44, "glacier", 1440 * 60)
	weather.set_weather_override("blizzard", "Winter", 2, 260, 15, -240, 9600, 20, 0)
	sim.sync_from_chronicle(ch)
	ledger.join_player(0, 96001, "Explorer Magnus", "Skaldhaven", "fjordfolk", 2000)
	ledger.join_player(1, 96002, "Explorer Clara", "Highcrown", "imperial", 2000)
	sim.attach_subsystems(nf, ledger, weather)
	sim.join_slot(0, 96001, "Explorer Magnus", 2000, "fjordfolk")
	sim.join_slot(1, 96002, "Explorer Clara", 2000, "imperial")

	var lt := int(sim.get_theatre_anchor("polar_glacier_strait")["launch_town_id"])
	var e0 := int(sim.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "polar_glacier_strait", "expedition_name": "SaveCheck Polar", "launch_town_id": lt, "transport_mode": "glacier_sleds",
	})["expedition_id"])
	sim.submit_command(0, &"exped_pack_provisions", {
		"expedition_id": e0,
		"manifest": {"hardtack_days": 22, "antiscorbutic_days": 22, "fur_parkas": 4, "stove_fuel_days": 22, "climbing_gear": 1},
	})
	sim.submit_command(0, &"exped_establish_depot", {
		"expedition_id": e0, "depot_name": "Save Depot", "cached_manifest": {"hardtack_days": 4, "stove_fuel_days": 4},
	})
	for _s in 4:
		sim.submit_command(0, &"exped_advance_stage", {"expedition_id": e0, "days": 5, "march_mode": "daylight"})
	var cl := sim.submit_command(0, &"exped_claim_discovery", {"expedition_id": e0, "custom_name": "Ice Crown of Magnus"})
	var ch_iid := int(cl["charter_item_id"])
	var rl_iid := int(cl["relic_item_id"])

	# 1. Lossless JSON `$i64` export_state_dict / import_state_dict + tamper rejection
	var orig_hash := sim.state_hash()
	var snap := sim.export_state_dict(true)
	var json_txt := RealmRng.canonical_json(snap)
	var parsed_res := RealmRng.parse_json_safe(json_txt)
	var parsed: Variant = parsed_res.get("value", {})
	var sim_rt := WildernessExpeditionSim.new(1, 0, 1)
	var imp_r := sim_rt.import_state_dict(parsed, true)
	var tampered: Dictionary = (parsed as Dictionary).duplicate(true)
	tampered["society_endowment_cp"] = int(tampered["society_endowment_cp"]) + 999
	var bad_imp := WildernessExpeditionSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_r["ok"]) and sim_rt.state_hash() == orig_hash \
			and json_txt.find('"$i64"') != -1 and not bool(bad_imp["ok"]) \
			and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict round-trip exact + tampered checksum rejected",
		"hash=%s $i64=true tamper=%s" % [orig_hash.substr(0, 16), String(bad_imp["error"])])

	# 2. SaveGame Format-3 `.rlmsav` (`TRVL` + `LDGR`) disk & binary round-trip + bad-magic & bad-CRC negative controls!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res["bytes"]
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_wilderness_expeditions_test.rlmsav")
	if tmp_path == "realmgdx_wilderness_expeditions_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://wilderness_expeditions_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break
	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 44, 318, 1440 * 60)
	var unp := WildernessExpeditionSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_f3: WildernessExpeditionSim = unp.get("sim", null)
	var ch_rt := ledger_rt.get_item(0, ch_iid)
	var rl_rt := ledger_rt.get_item(0, rl_iid)

	# Corrupt Magic & Flipped-Byte CRC-32 checks!
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := WildernessExpeditionSim.unpack_format3_envelope(bad_magic)
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = (bad_crc[bad_crc.size() - 6] ^ 0xFF) & 0xFF
	var r_bc := WildernessExpeditionSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
		and sim_f3.state_hash() == orig_hash and found_i64_in_bin \
		and bool(unp["ledger_restored"]) and ch_rt != null and ch_rt.promoted and ch_rt.item_id == ch_iid \
		and rl_rt != null and rl_rt.promoted and rl_rt.item_id == rl_iid \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 TRVL + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/travel/expeditions/**!
	var files := _list_gd_files("res://travel/expeditions")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(ch_iid), RealmRng.to_hex64(rl_iid)])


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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
