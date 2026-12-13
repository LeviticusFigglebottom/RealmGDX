extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Royal Botanical Orangeries,
## Heated Subfloor Brick Hypocaust Glass Conservatories, Citrus/Spice Grafting & Naval
## Anti-Scurvy Charters natively inside `game/livelihoods/orangeries/`.
##
## Run TWICE for 100% bit-identical SHA-256 ORANGERY_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/orangeries/tests/test_botanical_orangeries_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9898989898989898  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL ROYAL BOTANICAL ORANGERIES, HYPOCAUST GLASS CONSERVATORIES & NAVAL ANTI-SCURVY GATE SUITE ===")

	BotanicalOrangerySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_glassworks_herbalism_grafting_and_apiary()
	_gate_g3_mattersim_winter_frost_hypocaust_and_overfire()
	_gate_g4_naval_scurvy_court_prestige_and_smuggling_law()
	_gate_g5_promoted_i64_ledger_artifacts_and_zero_drift()
	_gate_g6_2p_coop_gamesession_playerslots_isolation()
	_gate_g7_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("ORANGERY_DIGEST=%s" % digest)
	print("=== BOTANICAL ORANGERIES & NAVAL ANTI-SCURVY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 149) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Orangery CommandOps & 4 Botanical Conservatory Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in BotanicalOrangerySim.ORANGERY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"orangery_stoke_hypocaust", {"orangery_id": 1})
	var bad_type_err := CommandOps.check_args(&"orangery_graft_citrus_scion", {
		"orangery_id": 1, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": "wrong_str_type",
	})
	_check(cmds_ok and BotanicalOrangerySim.ORANGERY_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Orangery CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [BotanicalOrangerySim.ORANGERY_COMMANDS.size(), missing_err, bad_type_err])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var arms_rot_ok := true

	for i in OrangeryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = OrangeryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := OrangeryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 47, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], OrangeryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := OrangeryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var arm_val := HeraldryGenerator.validate_arms(res.get("arms", {}))
			if not bool(arm_val.get("rule_of_tincture_ok", false)):
				arms_rot_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical hash
		var p_a := OrangeryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 47})
		var pad_a := _make_padded_volume(p_a["lot_size"], OrangeryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := OrangeryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], OrangeryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := OrangeryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 orangery dioramas verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying linen_tape cloth violation MUST be caught!
	var nc_p := OrangeryVoxelBuilder.plan_for({"assembly_id": &"royal_crown_glass_orangery_hall", "seed": 8699})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], OrangeryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := OrangeryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"gilded_brass"][0]
	var tape_id: int = pal.groups[&"linen_tape"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 70, nc_o.z + 92, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 32, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[tape_id] as Array)[1] = 0.25
	var cloth_neg := OrangeryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying linen_tape cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, ForestryGlassworksSim, HerbalismSim, Cleft-Grafting & RoyalApiarySim (+25%)

func _gate_g2_chronicle_glassworks_herbalism_grafting_and_apiary() -> void:
	print("\n[Gate G2] Live Chronicle Conservatories, ForestryGlassworksSim Crown Glass (>=9200 bp), HerbalismSim Balms, Cleft-Grafting & RoyalApiarySim (+25%)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 122, 2880)
	ledger.join_player(0, 96001, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)

	var wsim := WeatherClimateSim.new(8611, "temperate_meadow", 720, true)
	wsim.set_weather_override("snow", "Winter", 10, 140, 20, -110, 7200, 120, 0)

	# 1. Wire live ForestryGlassworksSim & blow real Crown Glass (>= 1100°C)!
	var fsim := ForestryGlassworksSim.new(WORLD_SEED, 2880, 122)
	fsim.attach_notice_feed(nf)
	fsim.attach_item_ledger(ledger)
	fsim.bind_chronicle(ch)
	fsim.join_slot(0, 96001, "Royal Gardener Lorenzo", 6000, "imperial")
	var fcomp_id := fsim.list_compartment_ids()[0]
	var blown := fsim.blow_stained_glass(0, fcomp_id, "amber", 4, 2, 2, ledger, true)

	# 2. Wire live HerbalismSim & forage grafting resin/balm flora (`myrrh_resin`, `amber_aloe`, `evergreen_yarrow`)!
	var hsim := HerbalismSim.new(WORLD_SEED, 2880, 122)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 230)
	hsim.join_slot(0, 96001, "Royal Gardener Lorenzo")
	var p_myr := hsim.spawn_patch("myrrh_resin", "desert_dunes", 10, 12, 101)
	var p_alo := hsim.spawn_patch("amber_aloe", "desert_dunes", 14, 16, 101)
	var p_yar := hsim.spawn_patch("evergreen_yarrow", "temperate_meadow", 18, 20, 101)
	hsim.forage_specimen(0, int(p_myr["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_alo["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_yar["patch_id"]), "root_sparing", ledger)

	# 3. Wire live RoyalApiarySim for indoor winter conservatory pollinator hives (+25% fruit-set!)
	var asim := RoyalApiarySim.new(WORLD_SEED, 2880, 122)
	asim.attach_subsystems(nf, ledger, wsim)
	asim.bind_chronicle(ch)
	asim.join_slot(0, 96001, "Royal Gardener Lorenzo", 6000, "imperial")
	var apiary_id := asim.list_apiary_ids()[0]

	var sim := BotanicalOrangerySim.new(WORLD_SEED, 2880, 122)
	sim.attach_subsystems(nf, ledger, wsim, fsim, hsim, asim)
	var bres := sim.bind_chronicle(ch)
	var oids := sim.list_orangery_ids()

	var seen_cults := {}
	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false
	for oid: int in oids:
		var od := sim.get_orangery(oid)
		seen_cults[String(od["primary_cultivar"])] = true
		if not bool(od.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(bres["ok"]) and oids.size() >= 4 and seen_cults.size() == 4 and all_rot,
		"G2.1: Live Chronicle bound across all 4 conservatory cultivars (Seville orange, citron-lemon, pomegranate, myrrh/cinnamon) with 100% RoT arms",
		"orangeries=%d cultivars=%d/4 realms=%d" % [oids.size(), seen_cults.size(), sim.chronicle_realms.size()])

	sim.join_slot(0, 96001, "Royal Gardener Lorenzo", 8000, "imperial")
	var seville_oid := int(sim.get_orangery_by_cultivar("seville_bitter_orange")["orangery_id"])

	# Glaze with live ForestryGlassworksSim blown Crown Glass -> transmittance_bp >= 9200 & Royal Glasshouse Patent ($i64)!
	var glz := sim.glaze_conservatory_crown_glass(0, seville_oid, int(blown["glass_id"]), fsim)
	var blown_temp_dc := int(((blown.get("glass_panel", {}) as Dictionary)).get("furnace_temp_dc", 12100))
	_check(bool(blown["ok"]) and bool(glz["ok"]) and bool(glz["forestry_bridge_verified"]) \
			and int(glz["transmittance_bp"]) >= 9200 and bool(glz["patent_promoted"]),
		"G2.2: Live ForestryGlassworksSim blown Crown Glass glazes south wall (transmittance >= 9200 bp) & mints Royal Glasshouse Patent ($i64)",
		"transmittance=%d bp furnace=%d.%dC patent=%s" % [
			int(glz["transmittance_bp"]), blown_temp_dc / 10, blown_temp_dc % 10,
			RealmRng.to_hex64(int(glz["patent_ledger_item_id"])).substr(0, 12)])

	# Import live HerbalismSim balms
	var imp := sim.import_botanicals_from_herbalism(0, hsim)
	_check(bool(imp["ok"]) and int(imp["imported_total"]) >= 3 \
			and int((imp["balm_stock"] as Dictionary).get("myrrh_graft_wax", 0)) >= 1,
		"G2.3: Live HerbalismSim foraging supplies myrrh graft wax & aloe cambium gel directly into BotanicalOrangerySim",
		"imported=%d balms=%s" % [int(imp["imported_total"]), str(imp["imported"])])

	# Compatible cleft-grafting (`graft_take_success`, `grade_bp >= 9500`) vs mismatched bark-cambium (`graft_cambium_rejected`)!
	var gr_ok := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange",
		"rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true, "apiary_id": apiary_id,
	})
	var gr_bad := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange",
		"rootstock_kind": "incompatible_oak_bark", "use_herbal_balm": true,
	})
	_check(bool(gr_ok["ok"]) and bool(gr_ok["graft_take_success"]) and int(gr_ok["grade_bp"]) >= 9500 \
			and bool(gr_ok["from_herbalism_sim"]) and int(gr_ok["frost_tolerance_bonus_dc"]) >= 25 \
			and (not bool(gr_bad["ok"])) and String(gr_bad["error"]) == "graft_cambium_rejected" \
			and bool(gr_bad["graft_cambium_rejected"]),
		"G2.4: Compatible Seville cleft-graft succeeds (grade >= 9500 bp, +hardiness) & mismatched cambium fails (graft_cambium_rejected)",
		"ok_grade=%d bp hardy=+%d.%dC bad_err=%s" % [
			int(gr_ok["grade_bp"]), int(gr_ok["frost_tolerance_bonus_dc"]) / 10, int(gr_ok["frost_tolerance_bonus_dc"]) % 10, String(gr_bad["error"])])

	# Verify live RoyalApiarySim pollinator coupling (+25% exact = +2500 bp winter fruit-set!)
	var org_after := sim.get_orangery(seville_oid)
	var ap_after := asim.get_apiary(apiary_id)
	_check(bool(org_after["pollinator_active"]) and int(org_after["pollination_boost_bp"]) == 2500 \
			and int(ap_after.get("orangery_pollination_boost_bp", 0)) == 2500,
		"G2.5: Live RoyalApiarySim pollinator hives paired with glazed conservatory (+25% / +2500 bp winter fruit-set!)",
		"orangery_boost=%d bp apiary_link=%d bp" % [int(org_after["pollination_boost_bp"]), int(ap_after.get("orangery_pollination_boost_bp", 0))])

	_digest_parts.append(["g2_graft", sim.state_hash(), int(glz["transmittance_bp"]), int(gr_ok["grade_bp"])])


# ===================================================================== Gate G3: Live C++ MatterSim `-11°C` Winter Frost vs Subfloor Hypocaust (`+13..+18°C`) vs Overfire (`>=360°C`)

func _gate_g3_mattersim_winter_frost_hypocaust_and_overfire() -> void:
	print("\n[Gate G3] Live C++ MatterSim -11°C Winter Freeze (Unheated Frost-Kill vs +14.5°C Subfloor Brick Hypocaust vs >=360°C Rafter Fire)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 122, 4320)
	ledger.join_player(0, 96101, "Master Hypocaust Stoker Marco", "Solisvale", "imperial", 8000)
	ledger.join_player(1, 96102, "Negligent Caretaker Tom", "Solisvale", "hearthfolk", 8000)

	# Set live WeatherClimateSim strictly to -11.0°C Winter Freeze!
	var wsim := WeatherClimateSim.new(8619, "temperate_meadow", 720, true)
	wsim.set_weather_override("blizzard", "Winter", 3, 220, 15, -110, 9100, 40, 0)

	var asim := RoyalApiarySim.new(WORLD_SEED + 19, 4320, 122)
	asim.bind_chronicle(ch)
	var apiary_id := asim.list_apiary_ids()[0]

	var sim := BotanicalOrangerySim.new(WORLD_SEED + 19, 4320, 122)
	sim.attach_subsystems(nf, ledger, wsim, null, null, asim)
	sim.bind_chronicle(ch)
	var oid := sim.list_orangery_ids()[0]
	sim.join_slot(0, 96101, "Master Hypocaust Stoker Marco", 8000, "imperial")
	sim.join_slot(1, 96102, "Negligent Caretaker Tom", 8000, "hearthfolk")
	sim.glaze_conservatory_crown_glass(0, oid)
	sim.pair_apiary_pollinators(0, oid, apiary_id, asim)

	var gr0 := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	})

	# 1. Negative Control: Unheated Glasshouse in `-11.0°C` winter frost plunges to `<= -4.0°C` (`ice > 0`) -> `citrus_frost_killed`!
	var frz := sim.submit_command(1, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "unheated_glasshouse", "flue_temp_dc": 0, "shutters_closed": false,
	})
	_check((not bool(frz["ok"])) and String(frz["error"]) == "citrus_frost_killed" \
			and bool(frz["citrus_frost_killed"]) and int(frz["ice_cells"]) > 0 \
			and int(frz["min_canopy_dc"]) <= -40 and int(frz["winter_fruit_yield"]) == 0,
		"G3.1: Live WeatherClimateSim (-11°C) + MatterSim freezes unheated glasshouse (<= -4°C, ice>0 -> citrus_frost_killed, 0 fruit!)",
		"amb=%d.%dC canopy=%d.%dC ice_cells=%d" % [
			int(frz["ambient_temp_dc"]) / 10, absi(int(frz["ambient_temp_dc"]) % 10),
			int(frz["min_canopy_dc"]) / 10, absi(int(frz["min_canopy_dc"]) % 10), int(frz["ice_cells"])])

	# 2. Positive Path: Subfloor Brick Hypocaust (`160°C` flue + closed shutters) sustains `+13.0..+18.0°C` (0 ice, 0 fire -> `citrus_winter_fruiting`)!
	var hyp := sim.submit_command(0, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	})
	_check(bool(hyp["ok"]) and bool(hyp["citrus_winter_fruiting"]) and (not bool(hyp["citrus_frost_killed"])) \
			and (not bool(hyp["orangery_timber_fire"])) and int(hyp["ice_cells"]) == 0 and int(hyp["fire_cells"]) == 0 \
			and int(hyp["final_canopy_dc"]) >= 130 and int(hyp["final_canopy_dc"]) <= 180,
		"G3.2: Subfloor Brick Hypocaust (160°C flue + shutters) sustains +13..+18°C canopy through -11°C freeze (0 ice, 0 fire, fruiting!)",
		"flue=%d.%dC canopy=+%d.%dC ice=%d fire=%d" % [
			int(hyp["peak_flue_dc"]) / 10, int(hyp["peak_flue_dc"]) % 10,
			int(hyp["final_canopy_dc"]) / 10, int(hyp["final_canopy_dc"]) % 10, int(hyp["ice_cells"]), int(hyp["fire_cells"])])

	# 3. Negative Control: Overfiring dry hypocaust flue (`410°C >= 360°C`) ignites timber rafters -> `orangery_timber_fire` (`fire > 0`)!
	var fire := sim.submit_command(1, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "overfired_flue", "flue_temp_dc": 4100, "shutters_closed": true,
	})
	var open_sh := sim.submit_command(1, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1500, "shutters_closed": false,
	})
	_check((not bool(fire["ok"])) and String(fire["error"]) == "orangery_timber_fire" \
			and bool(fire["orangery_timber_fire"]) and int(fire["fire_cells"]) > 0 and int(fire["peak_flue_dc"]) >= 3600 \
			and (not bool(open_sh["ok"])) and String(open_sh["error"]) == "hypocaust_underheated_close_shutters",
		"G3.3 NegControl: Overfired hypocaust flue (>=360°C) ignites timber rafters in live MatterSim (orangery_timber_fire, fire>0) & unshuttered flue rejected",
		"flue=%d.%dC fire_cells=%d open_sh_err=%s" % [
			int(fire["peak_flue_dc"]) / 10, int(fire["peak_flue_dc"]) % 10, int(fire["fire_cells"]), String(open_sh["error"])])

	# 4. Midwinter Citrus Harvest earns exact 3.2x (`32000 bp`) price arbitrage + `+25%` pollinator yield!
	var harv := sim.submit_command(0, &"orangery_harvest_winter_fruit", {
		"orangery_id": oid, "graft_id": int(gr0["graft_id"]), "hypocaust_run_id": int(hyp["hypocaust_run_id"]), "present_at_court": false,
	})
	var expected_winter_unit := (int(harv["summer_unit_cp"]) * 32000) / 10000
	_check(bool(harv["ok"]) and int(harv["arbitrage_mult_bp"]) == 32000 \
			and int(harv["winter_unit_cp"]) == expected_winter_unit \
			and int(harv["pollination_boost_bp"]) == 2500 and int(harv["baskets_harvested"]) >= 17,
		"G3.4: Heated midwinter citrus harvest captures exact 3.2x price arbitrage & +25% RoyalApiarySim winter fruit-set",
		"summer=%d cp -> winter=%d cp (3.2x) baskets=%d net=+%d cp" % [
			int(harv["summer_unit_cp"]), int(harv["winter_unit_cp"]), int(harv["baskets_harvested"]), int(harv["net_revenue_cp"])])

	_digest_parts.append([
		"g3_matter",
		int(frz["ice_cells"]),
		int(frz["min_canopy_dc"]),
		int(hyp["final_canopy_dc"]),
		int(fire["fire_cells"]),
		int(harv["winter_unit_cp"]),
		sim.state_hash(),
	])


# ===================================================================== Gate G4: Naval Anti-Scurvy (-85%), Winter Court Prestige (+2100 bp) & Scion Smuggling / Fraud Prosecution

func _gate_g4_naval_scurvy_court_prestige_and_smuggling_law() -> void:
	print("\n[Gate G4] Live MaritimeShippingSim + PlagueMedicineSim (-85% Scurvy), NobleDynastySim (+2100 bp) + RoyalBanquetSim & TrialSim Scion Smuggling/Fraud (320 cp)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 122, 5760)
	ledger.join_player(0, 96201, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)
	ledger.join_player(1, 96202, "Scion Smuggler Gaspard", "Solisvale", "hearthfolk", 8000)
	ledger.join_player(2, 96203, "Crabapple Peddler Barnaby", "Solisvale", "hearthfolk", 8000)

	var wsim := WeatherClimateSim.new(8631, "temperate_meadow", 720, true)
	wsim.set_weather_override("snow", "Winter", 10, 140, 20, -110, 7200, 120, 0)

	# Wire live MaritimeShippingSim + ocean voyage!
	var msim := MaritimeShippingSim.new(WORLD_SEED + 31, 5760)
	msim.sync_from_chronicle(ch)
	var pids := msim._sorted_int_keys(msim.ports)
	var voy_res := msim.dispatch_npc_convoy(pids[0], pids[mini(1, pids.size() - 1)], "spices", 12, "cog")
	var voyage_id := int(voy_res["voyage_id"])

	# Wire live PlagueMedicineSim trade network!
	var med := PlagueMedicineSim.new(WORLD_SEED + 31, 5760, 122)
	med.bind_trade_network(ch, null, msim)
	var port_tid := med.list_town_ids()[0]

	# Wire live NobleDynastySim + RoyalBanquetSim!
	var dsim := NobleDynastySim.new(WORLD_SEED + 31, 5760, 122)
	dsim.sync_from_chronicle(ch)
	var target_rid := dsim._sorted_int_keys(dsim.realms)[0]
	var target_hid := int((dsim.realms[target_rid] as Dictionary)["ruling_house_id"])
	var prestige_before := int((dsim.houses[target_hid] as Dictionary)["prestige_bp"])

	var bsim := RoyalBanquetSim.new(WORLD_SEED + 31, 5760, 122)
	bsim.bind_chronicle(ch)
	bsim.join_slot(0, 96201, "Royal Gardener Lorenzo", 8000, "imperial")
	var hall_id := bsim.list_hall_ids()[0]

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8631)
	tsim.notice_feed = nf

	var sim := BotanicalOrangerySim.new(WORLD_SEED + 31, 5760, 122)
	sim.attach_subsystems(nf, ledger, wsim, null, null, null, msim, med, dsim, bsim, tsim, null)
	sim.bind_chronicle(ch)
	var lemon_oid := int(sim.get_orangery_by_cultivar("citron_lemon")["orangery_id"])
	var seville_oid := int(sim.get_orangery_by_cultivar("seville_bitter_orange")["orangery_id"])
	sim.join_slot(0, 96201, "Royal Gardener Lorenzo", 8000, "imperial")
	sim.join_slot(1, 96202, "Scion Smuggler Gaspard", 8000, "hearthfolk")
	sim.join_slot(2, 96203, "Crabapple Peddler Barnaby", 8000, "hearthfolk")

	# Slot 0: Graft, heat with hypocaust, harvest & present winter oranges at Royal Court (+2100 bp NobleDynastySim + RoyalBanquetSim!)
	var gr0 := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	})
	var hyp0 := sim.submit_command(0, &"orangery_stoke_hypocaust", {
		"orangery_id": seville_oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	})
	var hv0 := sim.submit_command(0, &"orangery_harvest_winter_fruit", {
		"orangery_id": seville_oid, "graft_id": int(gr0["graft_id"]), "hypocaust_run_id": int(hyp0["hypocaust_run_id"]),
		"present_at_court": true, "guest_realm_id": target_rid, "guest_house_id": target_hid, "banquet_hall_id": hall_id,
	})

	# 1. Supply Naval Anti-Scurvy Lemons & Bitter Oranges onto live MaritimeShippingSim ocean voyage (-85% scurvy verified live with PlagueMedicineSim!)
	var nav0 := sim.submit_command(0, &"orangery_supply_naval_scurvy", {
		"orangery_id": lemon_oid, "harvest_id": int(hv0["harvest_id"]), "voyage_id": voyage_id, "crates_count": 6,
		"port_town_id": port_tid, "baseline_crew_size": 200,
	})
	var voy_after: Dictionary = msim.voyages[voyage_id]
	_check(bool(nav0["ok"]) and bool(nav0["maritime_bridged"]) and bool(nav0["medicine_bridged"]) \
			and int(nav0["scurvy_mortality_reduction_bp"]) == 8500 \
			and int(nav0["unprovisioned_scurvy_deaths"]) == 40 and int(nav0["provisioned_scurvy_deaths"]) == 6 \
			and int(nav0["port_cfr_after_bp"]) < int(nav0["port_cfr_before_bp"]) \
			and int(voy_after.get("scurvy_mortality_reduction_bp", 0)) == 8500 \
			and bool(nav0["charter_promoted"]),
		"G4.1: Naval citrus crating on live MaritimeShippingSim voyage slashes scurvy mortality -85% (40->6 deaths) & lowers PlagueMedicineSim port CFR",
		"scurvy_cut=-%d%% (%d->%d deaths) port_cfr=%d->%d bp" % [
			int(nav0["scurvy_mortality_reduction_bp"]) / 100,
			int(nav0["unprovisioned_scurvy_deaths"]), int(nav0["provisioned_scurvy_deaths"]),
			int(nav0["port_cfr_before_bp"]), int(nav0["port_cfr_after_bp"])])

	# 2. Verify exact +2100 bp Royal Court Prestige in live NobleDynastySim + RoyalBanquetSim centerpiece!
	var prestige_after := int((dsim.houses[target_hid] as Dictionary)["prestige_bp"])
	var hall_after := bsim.get_hall(hall_id)
	_check(bool(hv0["ok"]) and bool(hv0["dynasty_bridged"]) and bool(hv0["banquet_bridged"]) \
			and (prestige_after - prestige_before) == 2100 \
			and bool(hall_after.get("winter_citrus_centerpiece", false)) \
			and (int(hv0["banquet_spectacle_after_bp"]) - int(hv0["banquet_spectacle_before_bp"])) == 650,
		"G4.2: Presenting midwinter golden oranges lifts live NobleDynastySim Royal Court prestige +2100 bp & RoyalBanquetSim spectacle +650 bp",
		"prestige=%d->%d bp (+%d) banquet_spectacle=+%d bp" % [
			prestige_before, prestige_after, prestige_after - prestige_before,
			int(hv0["banquet_spectacle_after_bp"]) - int(hv0["banquet_spectacle_before_bp"])])

	# 3. Negative Control: Rare Scion Smuggling abroad -> `botanical_smuggling_or_fraud`, 320 cp fine + confiscation + TrialSim + NoticeFeed!
	var gr1 := sim.submit_command(1, &"orangery_graft_citrus_scion", {
		"orangery_id": seville_oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": false,
	})
	var smug := sim.submit_command(1, &"orangery_audit_scion_patent", {
		"orangery_id": seville_oid, "graft_id": int(gr1["graft_id"]), "smuggled_abroad": true, "counterfeit_crabapple": false,
	})
	var ts1 := tsim.get_slot_status(1)
	var nf1 := nf.get_toasts(1).size()
	_check((not bool(smug["ok"])) and String(smug["error"]) == "botanical_smuggling_or_fraud" \
			and int(smug["fine_paid_cp"]) == 320 and bool(smug["scions_confiscated"]) \
			and int(ts1["completed_trials"]) == 1 and nf1 >= 1,
		"G4.3 NegControl: Rare citrus scion smuggling triggers TrialSim conviction, 320 cp fine, confiscation & Royal Gardener Proclamation",
		"fine=%d cp confiscated=%s trial=%s toasts=%d" % [
			int(smug["fine_paid_cp"]), str(smug["scions_confiscated"]), String(smug["trial_verdict"]), nf1])

	# 4. Negative Control: Selling painted wild crabapple saplings as grafted citron -> `botanical_smuggling_or_fraud`, 320 cp fine + TrialSim!
	var gr2 := sim.submit_command(2, &"orangery_graft_citrus_scion", {
		"orangery_id": lemon_oid, "scion_cultivar": "citron_lemon", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": false,
	})
	var fake := sim.submit_command(2, &"orangery_audit_scion_patent", {
		"orangery_id": lemon_oid, "graft_id": int(gr2["graft_id"]), "smuggled_abroad": false, "counterfeit_crabapple": true,
	})
	var ts2 := tsim.get_slot_status(2)
	var nf2 := nf.get_toasts(2).size()
	_check((not bool(fake["ok"])) and String(fake["error"]) == "botanical_smuggling_or_fraud" \
			and bool(fake["counterfeit_crabapple"]) and int(fake["fine_paid_cp"]) == 320 \
			and bool(fake["scions_confiscated"]) and int(ts2["completed_trials"]) == 1 and nf2 >= 1,
		"G4.4 NegControl: Painted wild crabapple seedling fraud triggers TrialSim conviction, 320 cp fine, confiscation & NoticeFeed alert",
		"fine=%d cp trial=%s toasts=%d" % [int(fake["fine_paid_cp"]), String(fake["trial_verdict"]), nf2])

	_digest_parts.append(["g4_couplings", prestige_after - prestige_before, int(nav0["sailors_saved"]), String(smug["trial_verdict"]), String(fake["trial_verdict"]), sim.state_hash()])


# ===================================================================== Gate G5: All 3 Promoted $i64 ItemLedger Artifacts & Exact 0 cp Drift

func _gate_g5_promoted_i64_ledger_artifacts_and_zero_drift() -> void:
	print("\n[Gate G5] Promoted $i64 ItemLedger Royal Glasshouse Patent, Grafted Golden Seville Orange Tree & Admiralty Anti-Scurvy Charter (0 cp drift)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 122, 7200)
	ledger.join_player(0, 96301, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)

	var wsim := WeatherClimateSim.new(8643, "temperate_meadow", 720, true)
	wsim.set_weather_override("snow", "Winter", 10, 140, 20, -110, 7200, 120, 0)

	var sim := BotanicalOrangerySim.new(WORLD_SEED + 43, 7200, 122)
	sim.attach_subsystems(nf, ledger, wsim)
	sim.bind_chronicle(ch)
	var oid := int(sim.get_orangery_by_cultivar("seville_bitter_orange")["orangery_id"])
	sim.join_slot(0, 96301, "Royal Gardener Lorenzo", 8000, "imperial")

	var glz := sim.glaze_conservatory_crown_glass(0, oid)
	var gr := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	})
	var hyp := sim.submit_command(0, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	})
	var hv := sim.submit_command(0, &"orangery_harvest_winter_fruit", {
		"orangery_id": oid, "graft_id": int(gr["graft_id"]), "hypocaust_run_id": int(hyp["hypocaust_run_id"]), "present_at_court": true,
	})
	var nv := sim.submit_command(0, &"orangery_supply_naval_scurvy", {
		"orangery_id": oid, "harvest_id": int(hv["harvest_id"]), "voyage_id": 0, "crates_count": 6,
	})

	var pat_iid := int(glz["patent_ledger_item_id"])
	var tree_iid := int(hv["tree_ledger_item_id"])
	var chrt_iid := int(nv["charter_ledger_item_id"])

	var m_pat: ItemModel = ledger.get_item(0, pat_iid)
	var m_tree: ItemModel = ledger.get_item(0, tree_iid)
	var m_chrt: ItemModel = ledger.get_item(0, chrt_iid)

	var all_ok := m_pat != null and m_pat.promoted and m_tree != null and m_tree.promoted \
		and m_chrt != null and m_chrt.promoted \
		and pat_iid > 9007199254740992 and tree_iid > 9007199254740992 and chrt_iid > 9007199254740992
	_check(all_ok,
		"G5.1: All 3 promoted $i64 ItemLedger orangery artifacts minted (Royal Glasshouse Patent, Grafted Seville Orange Tree, Admiralty Anti-Scurvy Charter)",
		"patent=%s tree=%s charter=%s" % [
			RealmRng.to_hex64(pat_iid).substr(0, 12),
			RealmRng.to_hex64(tree_iid).substr(0, 12),
			RealmRng.to_hex64(chrt_iid).substr(0, 12)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["royal_treasury_cp"]) > 0,
		"G5.2: Exact fixed-point copper-pence conservation across glazing, grafting, hypocaust, harvest & naval provisioning (0 cp drift)",
		"treasury=%d cp vendor=%d cp gross=%d cp drift=%d cp" % [
			int(acct["royal_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_artifacts", RealmRng.to_hex64(pat_iid), RealmRng.to_hex64(tree_iid), RealmRng.to_hex64(chrt_iid), sim.state_hash()])


# ===================================================================== Gate G6: Strict 2P Co-op GameSession / PlayerSlots / CommandBus Isolation

func _gate_g6_2p_coop_gamesession_playerslots_isolation() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession / PlayerSlots / CommandBus Isolation (Slot 0 Royal Gardener vs Slot 1 Scion Smuggler — 0 Leakage)")
	var session := GameSession.new(WORLD_SEED + 59, "world-botanical-orangeries-2p", true)
	var cw := session.create_world(149, "old_empire", {"world.size": "small", "sim.dynamism": "high"})
	if bool(cw["ok"]):
		session.chronicle.call(&"run_years", 3)

	var p0_id := 96401
	var p1_id := 96402
	session.slots.join(p0_id, 0, 0)
	session.slots.join(p1_id, 0, 1)
	session.notice_feed.register_slot(0)
	session.notice_feed.register_slot(1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 123, 8640)
	ledger.join_player(0, p0_id, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)
	ledger.join_player(1, p1_id, "Smuggler & Overfirer Gaspard", "Solisvale", "hearthfolk", 8000)

	var wsim := WeatherClimateSim.new(8659, "temperate_meadow", 720, true)
	wsim.set_weather_override("blizzard", "Winter", 3, 220, 15, -110, 9100, 40, 0)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8659)
	tsim.notice_feed = session.notice_feed
	tsim.ensure_slot(0, 8000, 10)
	tsim.ensure_slot(1, 8000, 10)

	var sim := BotanicalOrangerySim.new(WORLD_SEED + 59, 8640, 123)
	sim.attach_subsystems(session.notice_feed, ledger, wsim, null, null, null, null, null, null, null, tsim, session.slots)
	sim.bind_chronicle(session.chronicle)
	var oid := sim.list_orangery_ids()[0]
	sim.join_slot(0, p0_id, "Royal Gardener Lorenzo", 8000, "imperial")
	sim.join_slot(1, p1_id, "Smuggler & Overfirer Gaspard", 8000, "hearthfolk")
	sim.glaze_conservatory_crown_glass(0, oid)
	session.bus.sim_sink = Callable(sim, "execute_command")

	var s0_seq := 0
	var s1_seq := 0
	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"orangery_graft_citrus_scion", {
		"orangery_id": oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"orangery_graft_citrus_scion", {
		"orangery_id": oid, "scion_cultivar": "citron_lemon", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": false,
	}, 1, s1_seq))
	var fl_a := session.bus.flush()
	var g0_id := int((sim.last_command_results_by_slot[0] as Dictionary).get("graft_id", 0))
	var g1_id := int((sim.last_command_results_by_slot[1] as Dictionary).get("graft_id", 0))

	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "overfired_flue", "flue_temp_dc": 4100, "shutters_closed": true,
	}, 1, s1_seq))
	var fl_b := session.bus.flush()
	var h0_run := int((sim.last_command_results_by_slot[0] as Dictionary).get("hypocaust_run_id", 0))

	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"orangery_harvest_winter_fruit", {
		"orangery_id": oid, "graft_id": g0_id, "hypocaust_run_id": h0_run, "present_at_court": true,
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"orangery_audit_scion_patent", {
		"orangery_id": oid, "graft_id": g1_id, "smuggled_abroad": true, "counterfeit_crabapple": false,
	}, 1, s1_seq))
	var fl_c := session.bus.flush()
	var hv0_id := int((sim.last_command_results_by_slot[0] as Dictionary).get("harvest_id", 0))

	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"orangery_supply_naval_scurvy", {
		"orangery_id": oid, "harvest_id": hv0_id, "voyage_id": 0, "crates_count": 6,
	}, 0, s0_seq))
	var fl_d := session.bus.flush()

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var iso_ok := (fl_a + fl_b + fl_c + fl_d) == 7 \
		and int(st0["grafts_taken"]) == 1 and int(st0["timber_fires_caused"]) == 0 \
		and int(st0["winter_fruiting_runs"]) == 1 and int(st0["smuggling_fraud_convictions"]) == 0 \
		and int(st0["fines_paid_cp"]) == 0 and (st0["promoted_ledger_ids"] as Array).size() == 3 \
		and int(st1["timber_fires_caused"]) == 1 and int(st1["smuggling_fraud_convictions"]) == 1 \
		and int(st1["fines_paid_cp"]) == 320 and int(st1["winter_baskets_harvested"]) == 0
	_check(iso_ok,
		"G6.1: Live GameSession/PlayerSlots/CommandBus 2P isolation verified (0 cross-slot leakage!)",
		"flushed=%d S0(items=%d fires=%d fines=%d) vs S1(fires=%d conv=%d fines=%d cp)" % [
			fl_a + fl_b + fl_c + fl_d,
			(st0["promoted_ledger_ids"] as Array).size(), int(st0["timber_fires_caused"]), int(st0["fines_paid_cp"]),
			int(st1["timber_fires_caused"]), int(st1["smuggling_fraud_convictions"]), int(st1["fines_paid_cp"])])

	# Cross-slot harvest & graft theft blocked; TrialSim convictions isolated strictly to Slot 1!
	var steal_g := sim.submit_command(1, &"orangery_audit_scion_patent", {
		"orangery_id": oid, "graft_id": g0_id, "smuggled_abroad": false, "counterfeit_crabapple": false,
	})
	var steal_h := sim.submit_command(1, &"orangery_supply_naval_scurvy", {
		"orangery_id": oid, "harvest_id": hv0_id, "voyage_id": 0, "crates_count": 2,
	})
	var ts0 := tsim.get_slot_status(0)
	var ts1 := tsim.get_slot_status(1)
	_check((not bool(steal_g["ok"])) and String(steal_g["error"]) == "graft_not_owned_by_slot" \
			and (not bool(steal_h["ok"])) and String(steal_h["error"]) == "harvest_not_owned_by_slot" \
			and int(ts0["completed_trials"]) == 0 and int(ts0["reputation"]) == 10 \
			and int(ts1["completed_trials"]) == 1 and int(ts1["reputation"]) < 10,
		"G6.2: Cross-slot graft & harvest theft blocked & TrialSim convictions strictly isolated to Slot 1",
		"steal_g=%s steal_h=%s S0_trials=%d S1_trials=%d" % [
			String(steal_g["error"]), String(steal_h["error"]), int(ts0["completed_trials"]), int(ts1["completed_trials"])])

	var acct2 := sim.verify_accounting_balance()
	_check(bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G6.3: 2P copper-pence conservation holds across both slots, Royal Treasury & 320 cp fine (0 cp drift)",
		"treasury=%d cp drift=%d cp" % [int(acct2["royal_treasury_cp"]), int(acct2["drift_cp"])])

	_digest_parts.append(["g6_2p", sim.state_hash(), int(st0["coin_cp"]), int(st1["coin_cp"])])


# ===================================================================== Gate G7: Lossless $i64 Persistence, Format-3 .rlmsav & Static Hygiene

func _gate_g7_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(149)
	var ledger := ItemLedger.new(null, WORLD_SEED + 73, 124, 10080)
	ledger.join_player(0, 96501, "Royal Gardener Lorenzo", "Solisvale", "imperial", 8000)

	var wsim := WeatherClimateSim.new(8673, "temperate_meadow", 720, true)
	wsim.set_weather_override("snow", "Winter", 10, 140, 20, -110, 7200, 120, 0)

	var sim := BotanicalOrangerySim.new(WORLD_SEED + 73, 10080, 124)
	sim.attach_subsystems(null, ledger, wsim)
	sim.bind_chronicle(ch)
	var oid := sim.list_orangery_ids()[0]
	sim.join_slot(0, 96501, "Royal Gardener Lorenzo", 8000, "imperial")

	var glz := sim.glaze_conservatory_crown_glass(0, oid)
	var gr := sim.submit_command(0, &"orangery_graft_citrus_scion", {
		"orangery_id": oid, "scion_cultivar": "seville_bitter_orange", "rootstock_kind": "hardy_trifoliate", "use_herbal_balm": true,
	})
	var hyp := sim.submit_command(0, &"orangery_stoke_hypocaust", {
		"orangery_id": oid, "heating_mode": "subfloor_hypocaust", "flue_temp_dc": 1600, "shutters_closed": true,
	})
	var hv := sim.submit_command(0, &"orangery_harvest_winter_fruit", {
		"orangery_id": oid, "graft_id": int(gr["graft_id"]), "hypocaust_run_id": int(hyp["hypocaust_run_id"]), "present_at_court": true,
	})
	var nv := sim.submit_command(0, &"orangery_supply_naval_scurvy", {
		"orangery_id": oid, "harvest_id": int(hv["harvest_id"]), "voyage_id": 0, "crates_count": 6,
	})
	sim.submit_command(0, &"orangery_audit_scion_patent", {
		"orangery_id": oid, "graft_id": int(gr["graft_id"]), "smuggled_abroad": false, "counterfeit_crabapple": false,
	})

	var pat_iid := int(glz["patent_ledger_item_id"])
	var tree_iid := int(hv["tree_ledger_item_id"])
	var chrt_iid := int(nv["charter_ledger_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := BotanicalOrangerySim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 73 \
			and sim_json.naval_supplies.has(int(nv["naval_supply_id"])) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G7.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "botanical_orangeries_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_botanical_orangeries_test.rlmsav")
	if tmp_path == "realmgdx_botanical_orangeries_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://botanical_orangeries_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 73, 124, 10080)
	var unp := BotanicalOrangerySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: BotanicalOrangerySim = unp.get("sim", null)
	var p_rt: ItemModel = restored_ledger.get_item(0, pat_iid)
	var t_rt: ItemModel = restored_ledger.get_item(0, tree_iid)
	var c_rt: ItemModel = restored_ledger.get_item(0, chrt_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := BotanicalOrangerySim.unpack_format3_envelope(bad_magic)
	var r_bc := BotanicalOrangerySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and p_rt != null and p_rt.item_id == pat_iid and p_rt.promoted \
		and t_rt != null and t_rt.item_id == tree_iid and t_rt.promoted \
		and c_rt != null and c_rt.item_id == chrt_iid and c_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/orangeries/**!
	var files := _list_gd_files("res://livelihoods/orangeries")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save_" + "state|load_" + "state)\\s*\\(")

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
				hits.append("forbidden_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g7_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(pat_iid),
		RealmRng.to_hex64(tree_iid),
		RealmRng.to_hex64(chrt_iid),
	])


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
