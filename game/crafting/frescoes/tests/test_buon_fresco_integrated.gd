extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval *Buon Fresco* Palace Painters,
## Silk-Road Ultramarine Lapis Pigment Grinders, Wet-Plaster *Giornate* & 24K Gold-Leaf
## Polyptychs natively inside `game/crafting/frescoes/`.
##
## Run TWICE for 100% bit-identical SHA-256 FRESCO_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/frescoes/tests/test_buon_fresco_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8484848484848484  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL BUON FRESCO, ULTRAMARINE LAPIS PIGMENTS & GOLD-LEAF POLYPTYCHS 30-GATE SUITE ===")

	BuonFrescoSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_caravanserai_goldsmith_and_lime_aging()
	_gate_g3_mattersim_weather_carbonation_secco_and_frost()
	_gate_g4_ultramarine_assay_and_fraud_prosecution()
	_gate_g5_ecclesiastical_dynastic_unveiling_and_heirlooms()
	_gate_g6_save_roundtrip_2p_coop_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("FRESCO_DIGEST=%s" % digest)
	print("=== BUON FRESCO, ULTRAMARINE PIGMENTS & POLYPTYCHS SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 137) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim() -> TrialSim:
	var cdata := CcData.new()
	cdata.load_all()
	return TrialSim.new(cdata, 8401)


# ==============================================================================
# Gate G1 (10 Gates): 5 CommandOps + 4x4=16 Voxel Dioramas + Matte Cloth & RoT
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Fresco CommandOps & 4 Jewel Atelier/Chapel Dioramas x 4 Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in BuonFrescoSim.FRESCO_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"fresco_slake_lime_pit", {"workshop_id": 1})
	var bad_type_err := CommandOps.check_args(&"fresco_paint_giornata_plaster", {
		"workshop_id": 1, "lime_batch_id": 2, "pigment_batch_id": 3, "moisture_bp": "wet", "chapel_temp_dc": 180,
	})
	_check(cmds_ok and BuonFrescoSim.FRESCO_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Buon Fresco CommandOps registered & strict arg schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [BuonFrescoSim.FRESCO_COMMANDS.size(), missing_err, bad_type_err])

	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var rot_all_ok := true
	var expected_dirs: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]

	for i in FrescoVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = FrescoVoxelBuilder.ALL_ASSEMBLIES[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac_idx in range(4):
			total_builds += 1
			var plan := FrescoVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 37, "facing": fac_idx})
			var pad := _make_padded_volume(plan["lot_size"], FrescoVoxelBuilder.GROUND_PAD_DEPTH)
			var res := FrescoVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var rot_g := HeraldryGenerator.validate_arms(res["arms"] as Dictionary)
			var rot_p := HeraldryGenerator.validate_arms(res["patron_arms"] as Dictionary)
			if not bool(rot_g["rule_of_tincture_ok"]) or not bool(rot_p["rule_of_tincture_ok"]):
				rot_all_ok = false
			if Vector3i(res["door_facing"]) != expected_dirs[fac_idx]:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_f%d" % [aid, fac_idx], String(res["hash"])])

		# Repeatability determinism check
		var p_a := FrescoVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 37, "facing": 0})
		var pad_a := _make_padded_volume(p_a["lot_size"], FrescoVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := FrescoVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], FrescoVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := FrescoVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-44s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and rot_all_ok,
		"G1.6: All 16 fresco builds verified — shared palette < 255, matte cloth (§3.4) & 100% RoT Guild/Patron banners",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot=%s" % [total_builds, max_pal, str(cloth_all_ok), str(rot_all_ok)])

	# Negative Controls: injected floater, lot overflow, swaying velvet cushion & RoT violation repair!
	var nc_p := FrescoVoxelBuilder.plan_for({"assembly_id": &"patrons_chapel_unveiling_and_gold_leaf_altar", "seed": 8499, "facing": 0})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], FrescoVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := FrescoVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"chapel_limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 66, nc_o.y + 76, nc_o.z + 92, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 18, nc_o.z + 32, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var vel_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[vel_id] as Array)[1] = 0.65
	var cloth_neg := FrescoVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet_crimson kneeling cushion caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))

	var invalid_rot := {"division": "plain", "field_primary": "azure", "field_secondary": "gules", "charge": "star", "charge_tincture": "gules"}
	var bad_rot_v := HeraldryGenerator.validate_arms(invalid_rot)
	var repaired_plan := FrescoVoxelBuilder.plan_for({"assembly_id": &"lapis_and_vermilion_pigment_grinding_bench", "arms": invalid_rot, "patron_arms": invalid_rot})
	var fixed_g := HeraldryGenerator.validate_arms(repaired_plan["arms"] as Dictionary)
	var fixed_p := HeraldryGenerator.validate_arms(repaired_plan["patron_arms"] as Dictionary)
	_check((not bool(bad_rot_v["rule_of_tincture_ok"])) and bool(fixed_g["rule_of_tincture_ok"]) and bool(fixed_p["rule_of_tincture_ok"]),
		"G1.10 NegControl: colour-on-colour RoT heraldry violation caught & repaired to 100% RoT St. Luke & Patron arms",
		"bad_rot=%s fixed_guild=%s fixed_patron=%s" % [str(bad_rot_v["rule_of_tincture_ok"]), str(fixed_g["rule_of_tincture_ok"]), str(fixed_p["rule_of_tincture_ok"])])


# ==============================================================================
# Gate G2 (5 Gates): Chronicle + CaravanseraiSim Lapis + Goldsmith 24K + Lime Pit
# ==============================================================================

func _gate_g2_chronicle_caravanserai_goldsmith_and_lime_aging() -> void:
	print("\n[Gate G2] Live Chronicle + CaravanseraiSim Ultramarine Lapis + Goldsmith 24K Leaf & 36-Month Lime Putty Aging")
	var ch := _make_live_chronicle(137)
	var start_tick := 1440 * 24 + 540
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 122, start_tick)
	ledger.join_player(0, 84001, "Maestro Giotto di Bondone", "Florentia", "imperial", 12000)

	# Live CaravanseraiSim: Buy Silk-Road Badakhshan `cobalt_lapis_lazuli` at origin waystation!
	var caravan := CaravanseraiSim.new(WORLD_SEED + 3, start_tick, 122)
	caravan.bind_chronicle(ch)
	caravan.join_slot(0, 84001, "Maestro Giotto di Bondone", 5000)
	var orig_st_id := int(caravan.list_stations()[0]["station_id"])
	var buy_lapis := caravan.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": orig_st_id, "action": "buy", "good_id": "cobalt_lapis_lazuli", "quantity": 4,
	})

	# Live GoldsmithLapidarySim: Active workshop with statutory 24K Fine Gold (`995‰` / `9950 bp`)!
	var goldsmith := GoldsmithLapidarySim.new(WORLD_SEED + 5, start_tick, 122)
	goldsmith.bind_chronicle(ch)
	goldsmith.join_slot(0, 84001, "Maestro Giotto di Bondone", 5000, "imperial", "Florentia")

	var sim := BuonFrescoSim.new(WORLD_SEED, start_tick, 122)
	var bind_r := sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, caravan, goldsmith)
	sim.join_slot(0, 84001, "Maestro Giotto di Bondone", 12000, "imperial", "Florentia")
	var wid := sim.list_workshop_ids()[0]
	var ws0 := sim.get_workshop(wid)

	# G2.1: Live C++ Chronicle anchoring + 100% RoT Guild & Patron arms
	var rot_g := HeraldryGenerator.validate_arms(ws0["guild_arms"] as Dictionary)
	var rot_p := HeraldryGenerator.validate_arms(ws0["patron_arms"] as Dictionary)
	_check(bool(bind_r["ok"]) and bool(bind_r["chronicle_bound"]) and sim.list_workshop_ids().size() >= 1 \
			and bool(rot_g["rule_of_tincture_ok"]) and bool(rot_p["rule_of_tincture_ok"]),
		"G2.1: Guild of St. Luke bottegas anchored directly to live C++ Chronicle cities with 100% RoT arms",
		"city=%s workshops=%d" % [String(ws0["settlement_name"]), sim.list_workshop_ids().size()])

	# G2.2: 36-Month Slaked Lime Putty Aging (`lime_age_grade_bp >= 9600`)!
	var lime_prime := sim.submit_command(0, &"fresco_slake_lime_pit", {
		"workshop_id": wid, "age_months": 36, "pit_units": 6,
	})
	_check(bool(lime_prime["ok"]) and int(lime_prime["lime_age_grade_bp"]) >= BuonFrescoSim.LIME_PRIME_GRADE_MIN_BP \
			and String(lime_prime["outcome"]) == "intonaco_putty_aged_prime",
		"G2.2: 36-month sunken-pit slaked lime putty reaches buttery prime intonaco grade (>= 9600 bp)",
		"age=%d mo grade=%d bp" % [int(lime_prime["age_months"]), int(lime_prime["lime_age_grade_bp"])])

	# G2.3 NegControl: Unaged quicklime (`age_months = 1`) triggers `lime_pop_blister_ruin`!
	var lime_raw := sim.submit_command(0, &"fresco_slake_lime_pit", {
		"workshop_id": wid, "age_months": 1, "pit_units": 4,
	})
	var pig_och := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "siena_red_ochre", "use_caravanserai_lapis": false, "use_goldsmith_leaf": false,
	})
	var paint_blister := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lime_raw["lime_batch_id"]), "pigment_batch_id": int(pig_och["pigment_batch_id"]),
		"moisture_bp": 7500, "chapel_temp_dc": 180, "run_live_matter": false,
	})
	_check((not bool(lime_raw["ok"])) and String(lime_raw["error"]) == "lime_pop_blister_ruin" \
			and (not bool(paint_blister["ok"])) and String(paint_blister["error"]) == "lime_pop_blister_ruin",
		"G2.3 NegControl: Unaged quicklime triggers lime_pop_blister_ruin surface pitting & ruins fresco wall",
		"lime_grade=%d bp paint_err=%s" % [int(lime_raw["lime_age_grade_bp"]), String(paint_blister["error"])])

	# G2.4: Silk-Road `CaravanseraiSim` Ultramarine Lapis + `GoldsmithLapidarySim` 24K Gold-Leaf coupling!
	var pig_lapis := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	})
	_check(bool(buy_lapis["ok"]) and bool(pig_lapis["ok"]) and bool(pig_lapis["caravanserai_coupled"]) \
			and bool(pig_lapis["goldsmith_coupled"]) and bool(pig_lapis["gold_leaf_24k_burnished"]) \
			and int(pig_lapis["gold_fineness_bp"]) >= GoldsmithLapidarySim.FINE_GOLD_24K_BP \
			and int(pig_lapis["chroma_bp"]) >= 9900,
		"G2.4: CaravanseraiSim Silk-Road cobalt_lapis_lazuli & GoldsmithLapidarySim 24K gold-leaf coupled live",
		"chroma=%d bp gold_24k=%d bp caravan=%s goldsmith=%s" % [
			int(pig_lapis["chroma_bp"]), int(pig_lapis["gold_fineness_bp"]),
			str(pig_lapis["caravanserai_coupled"]), str(pig_lapis["goldsmith_coupled"])])

	# G2.5: Grind Cinnabar Vermilion & Malachite Emerald on porphyry slabs -> all 4 pigments verified + 0 cp drift!
	var pig_verm := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "cinnabar_vermilion", "use_caravanserai_lapis": false, "use_goldsmith_leaf": false,
	})
	var pig_mal := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "malachite_emerald", "use_caravanserai_lapis": false, "use_goldsmith_leaf": false,
	})
	var acct := sim.verify_accounting_balance()
	_check(bool(pig_verm["ok"]) and bool(pig_mal["ok"]) and int(pig_verm["chroma_bp"]) >= 9500 \
			and int(pig_mal["chroma_bp"]) >= 9400 and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.5: All 4 authentic mineral pigments (Lapis/Vermilion/Malachite/Siena) ground on porphyry with 0 cp drift",
		"lapis=%d verm=%d mal=%d drift=%d cp" % [
			int(pig_lapis["chroma_bp"]), int(pig_verm["chroma_bp"]), int(pig_mal["chroma_bp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g2_pigments_lime",
		String(ws0["settlement_name"]),
		int(lime_prime["lime_age_grade_bp"]),
		int(lime_raw["lime_age_grade_bp"]),
		int(pig_lapis["chroma_bp"]),
		int(pig_verm["chroma_bp"]),
		int(pig_mal["chroma_bp"]),
	])


# ==============================================================================
# Gate G3 (4 Gates): Live C++ MatterSim + WeatherClimateSim Carbonation vs Secco & Frost
# ==============================================================================

func _gate_g3_mattersim_weather_carbonation_secco_and_frost() -> void:
	print("\n[Gate G3] Live C++ MatterSim + WeatherClimateSim Wet Intonaco Carbonation vs a Secco & Winter Frost Spalling")
	var start_tick := 1440 * 24 + 540
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 122, start_tick)
	ledger.join_player(0, 84010, "Master Frescante Fra Angelico", "Florentia", "imperial", 9000)

	var wsim := WeatherClimateSim.new(WORLD_SEED + 11, "temperate_meadow", start_tick, true)
	wsim.set_weather_override("clear", "Spring", 10, 45, 210, 180, 0, 800, 10000)

	var sim := BuonFrescoSim.new(WORLD_SEED + 11, start_tick, 122)
	sim.attach_subsystems(nf, ledger, null, null, null, null, null, wsim)
	sim.join_slot(0, 84010, "Master Frescante Fra Angelico", 9000, "imperial", "Florentia")
	var wid := sim.list_workshop_ids()[0]

	var lime_ok := sim.submit_command(0, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 8})
	var pig_ok := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	})
	var lid := int(lime_ok["lime_batch_id"])
	var pid := int(pig_ok["pigment_batch_id"])

	# G3.1 POSITIVE CONTROL: Damp *intonaco* (`7600 bp` in 65%..85%, `18.0°C`) -> `fresco_carbonated_eternal = true` (`500yr`!)
	var r_et := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": lid, "pigment_batch_id": pid,
		"moisture_bp": 7600, "chapel_temp_dc": 180, "giornata_hours": 4, "run_live_matter": true,
	})
	var mp_et: Dictionary = r_et["matter_probe"]
	_check(bool(r_et["ok"]) and bool(mp_et["live_matter"]) and bool(r_et["fresco_carbonated_eternal"]) \
			and int(r_et["permanence_years"]) == 500 and int(r_et["grade_bp"]) >= 9600 \
			and int(r_et["ice_cells_formed"]) == 0 and int(r_et["plaster_spalled_cells"]) == 0,
		"G3.1: Live C++ MatterSim wet intonaco (76% damp, 18.0°C) bonds eternally (500yr, grade >= 9600 bp, 0 ice)",
		"grade=%d bp perm=%dyr liquid_pores=%d ice=%d" % [
			int(r_et["grade_bp"]), int(r_et["permanence_years"]), int(mp_et["liquid_water_cells"]), int(r_et["ice_cells_formed"])])

	# G3.2 NEGATIVE CONTROL #1: Dry plaster past 12h *giornata* (`900 bp < 1500 bp`) -> `fresco_secco_flaked`!
	var r_sec := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": lid, "pigment_batch_id": pid,
		"moisture_bp": 900, "chapel_temp_dc": 185, "giornata_hours": 16, "run_live_matter": true,
	})
	var mp_sec: Dictionary = r_sec["matter_probe"]
	var bad_unv_sec := sim.submit_command(0, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(r_sec["cycle_id"]), "patron_kind": "cathedral", "patron_id": 0,
	})
	_check((not bool(r_sec["ok"])) and String(r_sec["error"]) == "fresco_secco_flaked" \
			and bool(mp_sec["live_matter"]) and (not bool(r_sec["fresco_carbonated_eternal"])) \
			and int(mp_sec["liquid_water_cells"]) == 0 and int(r_sec["permanence_years"]) <= 5 \
			and (not bool(bad_unv_sec["ok"])),
		"G3.2 NegControl #1: Dry plaster (<15% moisture past 12h giornata) triggers fresco_secco_flaked & Patron rejection",
		"err=%s pores=%d perm=%dyr unveil_rej=%s" % [
			String(r_sec["error"]), int(mp_sec["liquid_water_cells"]), int(r_sec["permanence_years"]), String(bad_unv_sec["error"])])

	# G3.3 NEGATIVE CONTROL #2: Unheated winter chapel during `< 0°C` frost (`WeatherClimateSim` + live C++ `MatterSim`) -> `fresco_frost_spalled` (`ice > 0`)!
	wsim.set_weather_override("blizzard", "Winter", 6, 220, 15, -65, 9200, 30, 8000)
	var r_fr := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": lid, "pigment_batch_id": pid,
		"moisture_bp": 7600, "chapel_temp_dc": -65, "chapel_heated": false, "run_live_matter": true,
	})
	var mp_fr: Dictionary = r_fr["matter_probe"]
	_check((not bool(r_fr["ok"])) and String(r_fr["error"]) == "fresco_frost_spalled" \
			and bool(mp_fr["live_matter"]) and bool(mp_fr["weather_coupled"]) \
			and int(r_fr["ice_cells_formed"]) > 0 and int(r_fr["plaster_spalled_cells"]) > 0,
		"G3.3 NegControl #2: Unheated winter <0°C frost freezes live MatterSim pore water into ice -> fresco_frost_spalled",
		"weather=%s temp=%.1f°C ice=%d spalled=%d" % [
			String(mp_fr["weather_state"]), float(int(mp_fr["effective_temp_dc"])) / 10.0,
			int(r_fr["ice_cells_formed"]), int(r_fr["plaster_spalled_cells"])])

	# G3.4 POSITIVE CONTROL: Heated charcoal braziers protect winter chapel painting (`chapel_heated = true` -> 0 ice, 500yr!)
	var r_heat := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": lid, "pigment_batch_id": pid,
		"moisture_bp": 7400, "chapel_temp_dc": -65, "chapel_heated": true, "run_live_matter": true,
	})
	var mp_ht: Dictionary = r_heat["matter_probe"]
	_check(bool(r_heat["ok"]) and bool(r_heat["fresco_carbonated_eternal"]) and int(r_heat["ice_cells_formed"]) == 0 \
			and int(mp_ht["effective_temp_dc"]) >= BuonFrescoSim.CARBONATION_TEMP_MIN_DC,
		"G3.4: Charcoal brazier heating protects winter chapel wet intonaco (0 ice -> eternal 500yr carbonation)",
		"heated_temp=%.1f°C ice=%d grade=%d bp" % [
			float(int(mp_ht["effective_temp_dc"])) / 10.0, int(r_heat["ice_cells_formed"]), int(r_heat["grade_bp"])])

	_digest_parts.append([
		"g3_mattersim_carbonation",
		int(r_et["grade_bp"]),
		int(mp_et["liquid_water_cells"]),
		String(r_sec["error"]),
		int(r_fr["ice_cells_formed"]),
		int(r_fr["plaster_spalled_cells"]),
		int(r_heat["grade_bp"]),
	])


# ==============================================================================
# Gate G4 (4 Gates): Acid/Heat Assay & Ultramarine Substitution Fraud (`TrialSim` + `NoticeFeed`)
# ==============================================================================

func _gate_g4_ultramarine_assay_and_fraud_prosecution() -> void:
	print("\n[Gate G4] Guild of St. Luke Acid/Heat Pigment Assay & Ultramarine Substitution Fraud Law (TrialSim + NoticeFeed)")
	var start_tick := 1440 * 24 + 540
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 122, start_tick)
	ledger.join_player(0, 84020, "Master Simone Martini", "Siena Nova", "imperial", 7000)
	ledger.join_player(1, 84021, "Adulterator Cecco", "Siena Nova", "hearthfolk", 5000)

	var tsim := _make_trial_sim()
	tsim.notice_feed = nf

	var sim := BuonFrescoSim.new(WORLD_SEED + 23, start_tick, 122)
	sim.attach_subsystems(nf, ledger, null, null, null, null, null, null, tsim)
	sim.join_slot(0, 84020, "Master Simone Martini", 7000, "imperial", "Siena Nova")
	sim.join_slot(1, 84021, "Adulterator Cecco", 5000, "hearthfolk", "Siena Nova")
	var wid := sim.list_workshop_ids()[0]

	# Slot 0: Genuine Silk-Road Ultramarine Lapis cycle
	var l0 := sim.submit_command(0, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 6})
	var p0 := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	})
	var c0 := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(l0["lime_batch_id"]), "pigment_batch_id": int(p0["pigment_batch_id"]),
		"moisture_bp": 7500, "chapel_temp_dc": 180, "run_live_matter": false,
	})
	var a0 := sim.submit_command(0, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": int(c0["cycle_id"]), "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	})
	_check(bool(a0["ok"]) and bool(a0["passed"]) and (not bool(a0["fraud_detected"])) \
			and String(a0["assay_seal_code"]).contains("-ULT-"),
		"G4.1: Genuine Badakhshan Ultramarine withstands red-hot iron & acid assay -> stamped Guild of St. Luke Seal",
		"seal=%s reaction=%s" % [String(a0["assay_seal_code"]), String(a0["hot_iron_reaction"])])

	# Slot 1 Negative Control: Cheap Azurite/Smalt secretly substituted for Ultramarine Lapis!
	var l1 := sim.submit_command(1, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 6})
	var p1 := sim.submit_command(1, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "azurite_smalt_substitute", "use_caravanserai_lapis": false, "use_goldsmith_leaf": false,
	})
	var c1 := sim.submit_command(1, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(l1["lime_batch_id"]), "pigment_batch_id": int(p1["pigment_batch_id"]),
		"moisture_bp": 7500, "chapel_temp_dc": 180, "run_live_matter": false,
	})
	var a1 := sim.submit_command(1, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": int(c1["cycle_id"]), "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	})
	var t_stat := tsim.get_slot_status(1)
	_check((not bool(a1["ok"])) and String(a1["error"]) == "pigment_substitution_fraud" \
			and bool(a1["fraud_detected"]) and int(a1["fine_paid_cp"]) == BuonFrescoSim.FRAUD_PROSECUTION_FINE_CP \
			and int(a1["restitution_paid_cp"]) == BuonFrescoSim.FRAUD_PATRON_RESTITUTION_CP \
			and bool(a1["guild_suspended"]) and int(t_stat["completed_trials"]) >= 1,
		"G4.2 NegControl: Azurite/smalt Ultramarine substitution caught -> TrialSim 380 cp fine + 260 cp Patron restitution!",
		"fine=%d cp restit=%d cp trials=%d verdict=%s" % [
			int(a1["fine_paid_cp"]), int(a1["restitution_paid_cp"]),
			int(t_stat["completed_trials"]), String((a1["trial_result"] as Dictionary).get("verdict", ""))])

	# G4.3: NoticeFeed St. Luke's Guild Proclamation posted + suspended bottega blocked from unveiling!
	var ws_sid := int(sim.get_workshop(wid)["settlement_id"])
	var toasts_1 := nf.get_toasts(1)
	var journal_1 := nf.get_journal(1)
	var board_1 := nf.get_notice_board(1, ws_sid)
	var blocked_unveil := sim.submit_command(1, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(c1["cycle_id"]), "patron_kind": "dynasty", "patron_id": 0,
	})
	_check((not toasts_1.is_empty() or not journal_1.is_empty() or not board_1.is_empty()) \
			and String(a1["proclamation"]).contains("GUILD OF ST. LUKE PROCLAMATION") \
			and (not bool(blocked_unveil["ok"])) and String(blocked_unveil["error"]) == "guild_of_st_luke_suspended",
		"G4.3: NoticeFeed posts St. Luke's Guild Fraud Proclamation & suspended bottega blocked from unveiling",
		"toasts=%d journal=%d board=%d err=%s" % [toasts_1.size(), journal_1.size(), board_1.size(), String(blocked_unveil["error"])])

	# G4.4: Exact 0 cp accounting conservation after fraud fine + restitution escrow!
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 \
			and int(acct["patron_restitution_escrow_cp"]) == BuonFrescoSim.FRAUD_PATRON_RESTITUTION_CP \
			and int(acct["guild_treasury_cp"]) >= BuonFrescoSim.FRAUD_PROSECUTION_FINE_CP,
		"G4.4: Exact 0 cp copper conservation across Guild St. Luke fine & Patron restitution escrow",
		"guild=%d cp restit_escrow=%d cp drift=%d cp" % [
			int(acct["guild_treasury_cp"]), int(acct["patron_restitution_escrow_cp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g4_assay_fraud",
		String(a0["assay_seal_code"]),
		String(a1["error"]),
		int(a1["fine_paid_cp"]),
		int(a1["restitution_paid_cp"]),
		int(acct["drift_cp"]),
	])


# ==============================================================================
# Gate G5 (3 Gates): Cathedral (+1800) + Abbey (+1400) + Dynasty (+2000) & 3x $i64 Heirlooms
# ==============================================================================

func _gate_g5_ecclesiastical_dynastic_unveiling_and_heirlooms() -> void:
	print("\n[Gate G5] Live Cathedral (+1800) / Abbey (+1400) / Dynasty (+2000) Unveiling & 3 Promoted $i64 Heirlooms")
	var ch := _make_live_chronicle(137)
	var start_tick := 1440 * 24 + 540
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 122, start_tick)
	ledger.join_player(0, 84030, "Maestro Masaccio", "Florentia", "imperial", 10000)

	var cath := CathedralMegaprojectSim.new(WORLD_SEED + 32, start_tick, 122)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]
	var cath_before := int(cath.get_cathedral(cid)["wonder_prestige_bp"])

	var abbey := MonasticAbbeySim.new(WORLD_SEED + 33, start_tick, 122)
	abbey.sync_from_chronicle(ch)
	var aid := abbey.list_abbey_ids()[0]
	var abbey_before := int(abbey.get_abbey(aid)["piety_bp"])

	var dyn := NobleDynastySim.new(WORLD_SEED + 34, start_tick, 122)
	dyn.sync_from_chronicle(ch)
	var hid := dyn.list_house_ids()[0]
	var dyn_before := int(dyn.get_house(hid)["prestige_bp"])

	var sim := BuonFrescoSim.new(WORLD_SEED + 31, start_tick, 122)
	sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, null, null, cath, abbey, dyn)
	sim.join_slot(0, 84030, "Maestro Masaccio", 10000, "imperial", "Florentia")
	var wid := sim.list_workshop_ids()[0]

	var lm := sim.submit_command(0, &"fresco_slake_lime_pit", {"workshop_id": wid, "age_months": 36, "pit_units": 6})
	var pg := sim.submit_command(0, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	})
	var cy := sim.submit_command(0, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": int(lm["lime_batch_id"]), "pigment_batch_id": int(pg["pigment_batch_id"]),
		"moisture_bp": 7600, "chapel_temp_dc": 180, "mural_title": "Cappella degli Scrovegni Celestial Vault", "run_live_matter": false,
	})
	# Negative control: cannot unveil before Guild Acid/Heat Assay!
	var unassayed_err := sim.submit_command(0, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(cy["cycle_id"]), "patron_kind": "tripartite_grand_cycle", "patron_id": 0,
	})
	sim.submit_command(0, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": int(cy["cycle_id"]), "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	})
	var unv := sim.submit_command(0, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(cy["cycle_id"]), "patron_kind": "tripartite_grand_cycle", "patron_id": 0,
	})

	var cath_after := int(cath.get_cathedral(cid)["wonder_prestige_bp"])
	var abbey_after := int(abbey.get_abbey(aid)["piety_bp"])
	var dyn_after := int(dyn.get_house(hid)["prestige_bp"])
	var dyn_bonus := int(dyn.get_house(hid).get("fresco_renown_bonus_bp", 0))
	var abbey_bonus := int(abbey.get_abbey(aid).get("fresco_piety_bonus_bp", 0))

	# G5.1: Live Cathedral (+1800 bp) + Abbey (+1400 bp) + Dynasty (+2000 bp) lifts verified!
	_check(bool(unv["ok"]) and bool(unv["cathedral_coupled"]) and bool(unv["abbey_coupled"]) and bool(unv["dynasty_coupled"]) \
			and (cath_after - cath_before) == BuonFrescoSim.CATHEDRAL_PRESTIGE_LIFT_BP \
			and abbey_bonus == BuonFrescoSim.ABBEY_PIETY_LIFT_BP and abbey_after > abbey_before \
			and dyn_bonus == BuonFrescoSim.DYNASTY_RENOWN_LIFT_BP and dyn_after > dyn_before,
		"G5.1: Chapel Cycle unveiling lifts live Cathedral (+1800 bp), Abbey (+1400 bp) & Dynasty (+2000 bp)!",
		"cath=%d->%d (+%d) abbey=%d->%d (+%d) dyn=%d->%d (+%d)" % [
			cath_before, cath_after, cath_after - cath_before,
			abbey_before, abbey_after, abbey_bonus,
			dyn_before, dyn_after, dyn_bonus])

	# G5.2: All 3 promoted `$i64` ItemLedger heirlooms minted & exact ItemModel hash round-trip!
	var id_ch := int(unv["charter_item_id"])
	var id_pt := int(unv["patent_item_id"])
	var id_pl := int(unv["polyptych_item_id"])
	var it_ch: ItemModel = ledger.get_item(0, id_ch)
	var it_pt: ItemModel = ledger.get_item(0, id_pt)
	var it_pl: ItemModel = ledger.get_item(0, id_pl)
	var rt_pl := ItemModel.from_dict(it_pl.to_save_dict()) if it_pl != null else {"ok": false}
	var rt_pl_obj: ItemModel = rt_pl.get("item", null)
	_check(it_ch != null and it_pt != null and it_pl != null \
			and it_ch.promoted and it_pt.promoted and it_pl.promoted \
			and id_ch > RealmRng.MAX_JSON_SAFE_INT and id_pt > RealmRng.MAX_JSON_SAFE_INT and id_pl > RealmRng.MAX_JSON_SAFE_INT \
			and it_ch.display_name.contains("Guild of St. Luke Master Charter") \
			and it_pt.display_name.contains("Ultramarine Fresco Cycle Patent") \
			and it_pl.display_name.contains("24K Gold-Leaf Polyptych Altarpiece") \
			and bool(rt_pl["ok"]) and rt_pl_obj != null and rt_pl_obj.item_hash() == it_pl.item_hash(),
		"G5.2: Minted all 3 promoted $i64 ItemLedger heirlooms (Master Charter, Cycle Patent, 24K Polyptych) with exact hash RT",
		"charter=0x%s patent=0x%s polyptych=0x%s" % [
			RealmRng.to_hex64(id_ch).substr(0, 8), RealmRng.to_hex64(id_pt).substr(0, 8), RealmRng.to_hex64(id_pl).substr(0, 8)])

	# G5.3: Negative controls (unassayed unveiling rejected & double unveiling rejected) + exact 0 cp conservation!
	var dup_unv := sim.submit_command(0, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": int(cy["cycle_id"]), "patron_kind": "cathedral", "patron_id": cid,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(unassayed_err["ok"])) and String(unassayed_err["error"]) == "cycle_not_assayed" \
			and (not bool(dup_unv["ok"])) and String(dup_unv["error"]) == "cycle_already_unveiled" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.3: Unassayed & duplicate unveilings strictly rejected with exact 0 cp copper conservation",
		"unassayed=%s dup=%s drift=%d cp net=%d cp" % [
			String(unassayed_err["error"]), String(dup_unv["error"]), int(acct["drift_cp"]), int(unv["net_payout_cp"])])

	_digest_parts.append([
		"g5_unveiling_heirlooms",
		cath_after - cath_before,
		abbey_bonus,
		dyn_bonus,
		RealmRng.to_hex64(id_ch),
		RealmRng.to_hex64(id_pt),
		RealmRng.to_hex64(id_pl),
		int(acct["drift_cp"]),
	])


# ==============================================================================
# Gate G6 (4 Gates): Format-3 .rlmsav Round-Trip, Strict 2P Co-op Isolation & Static Hygiene
# ==============================================================================

func _gate_g6_save_roundtrip_2p_coop_and_hygiene() -> void:
	print("\n[Gate G6] SaveGame Format-3 .rlmsav Round-Trip, Strict 2P Co-op Isolation, 0 cp Drift & Static Hygiene")
	var start_tick := 1440 * 26 + 540
	var session := GameSession.new(WORLD_SEED + 43, "world-fresco-coop", true)
	var s0 := session.join_slot(85001, 7201, 0)
	var s1 := session.join_slot(85002, 7202, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 122, start_tick)
	ledger.join_player(0, 85001, "Maestra Artemisia", "Florentia", "imperial", 7000)
	ledger.join_player(1, 85002, "Maestro Pietro", "Siena Nova", "hearthfolk", 7000)

	var sim := BuonFrescoSim.new(WORLD_SEED + 43, start_tick, 122)
	sim.attach_subsystems(session.notice_feed, ledger)
	sim.join_slot(0, 85001, "Maestra Artemisia", 7000, "imperial", "Florentia")
	sim.join_slot(1, 85002, "Maestro Pietro", 7000, "hearthfolk", "Siena Nova")
	var wid := sim.list_workshop_ids()[0]

	var dispatched: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched.append(sim.execute_command(cmd, {"run_live_matter": false}))

	# Slot 0 executes full 5-command Buon Fresco pipeline via GameSession.bus (CommandBus + PlayerSlots)!
	var rej0 := session.bus.submit(GameCommand.make(85001, &"fresco_slake_lime_pit", {
		"workshop_id": wid, "age_months": 36, "pit_units": 6,
	}, s0, 1))
	session.bus.submit(GameCommand.make(85001, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "ultramarine_lapis", "use_caravanserai_lapis": true, "use_goldsmith_leaf": true,
	}, s0, 2))
	var fl0 := session.bus.flush()
	var s0_lid := int(dispatched[0]["lime_batch_id"])
	var s0_pid := int(dispatched[1]["pigment_batch_id"])

	session.bus.submit(GameCommand.make(85001, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": s0_lid, "pigment_batch_id": s0_pid,
		"moisture_bp": 7600, "chapel_temp_dc": 180,
	}, s0, 3))
	session.bus.flush()
	var s0_cid := int(dispatched[2]["cycle_id"])

	session.bus.submit(GameCommand.make(85001, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": s0_cid, "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	}, s0, 4))
	session.bus.submit(GameCommand.make(85001, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": s0_cid, "patron_kind": "cathedral", "patron_id": 0,
	}, s0, 5))
	session.bus.flush()
	var s0_poly_iid := int(dispatched[4]["polyptych_item_id"])

	# Snapshot Slot 0 BEFORE Slot 1 runs actor spoofing + cross-slot cycle tampering + its own independent fresco!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	var spoof_err := session.bus.submit(GameCommand.make(85001, &"fresco_slake_lime_pit", {
		"workshop_id": wid, "age_months": 36, "pit_units": 4,
	}, s1, 1))

	session.bus.submit(GameCommand.make(85002, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": s0_cid, "claimed_pigment": "ultramarine_lapis", "run_acid_heat_test": true,
	}, s1, 1))
	session.bus.submit(GameCommand.make(85002, &"fresco_slake_lime_pit", {
		"workshop_id": wid, "age_months": 40, "pit_units": 5,
	}, s1, 2))
	session.bus.submit(GameCommand.make(85002, &"fresco_grind_mineral_pigment", {
		"workshop_id": wid, "pigment_id": "cinnabar_vermilion", "use_caravanserai_lapis": false, "use_goldsmith_leaf": true,
	}, s1, 3))
	session.bus.flush()
	var tamper_res: Dictionary = dispatched[5]
	var s1_lid := int(dispatched[6]["lime_batch_id"])
	var s1_pid := int(dispatched[7]["pigment_batch_id"])

	session.bus.submit(GameCommand.make(85002, &"fresco_paint_giornata_plaster", {
		"workshop_id": wid, "lime_batch_id": s1_lid, "pigment_batch_id": s1_pid,
		"moisture_bp": 7400, "chapel_temp_dc": 175,
	}, s1, 4))
	session.bus.flush()
	var s1_cid := int(dispatched[8]["cycle_id"])
	session.bus.submit(GameCommand.make(85002, &"fresco_assay_ultramarine", {
		"workshop_id": wid, "cycle_id": s1_cid, "claimed_pigment": "cinnabar_vermilion", "run_acid_heat_test": true,
	}, s1, 5))
	session.bus.submit(GameCommand.make(85002, &"fresco_unveil_chapel_cycle", {
		"workshop_id": wid, "cycle_id": s1_cid, "patron_kind": "abbey", "patron_id": 0,
	}, s1, 6))
	session.bus.flush()
	var s1_poly_iid := int(dispatched[10]["polyptych_item_id"])

	var s0_hash_after := sim.slot_hash(0)
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])

	# G6.1: Lossless export/import_state_dict + SaveGame Format-3 .rlmsav round-trip + corrupt magic/CRC rejection!
	var orig_hash := sim.state_hash()
	var sim_dict_rt := BuonFrescoSim.new()
	var imp_r := sim_dict_rt.import_state_dict(sim.export_state_dict())

	var env_res := sim.pack_format3_envelope(ledger, "buon_fresco_test_save")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, maxi(0, env_bytes.size() - i64_needle.size())):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 43, 122, start_tick)
	var unp := BuonFrescoSim.unpack_format3_envelope(env_bytes, restored_ledger)
	var sim_f3: BuonFrescoSim = unp.get("sim", null)
	var it0_f3: ItemModel = restored_ledger.get_item(0, s0_poly_iid)
	var it1_f3: ItemModel = restored_ledger.get_item(1, s1_poly_iid)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := BuonFrescoSim.unpack_format3_envelope(bad_magic)
	var r_bc := BuonFrescoSim.unpack_format3_envelope(bad_crc)

	_check(bool(imp_r["ok"]) and sim_dict_rt.state_hash() == orig_hash \
			and bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
			and sim_f3.state_hash() == orig_hash and found_i64 \
			and it0_f3 != null and it0_f3.item_id == s0_poly_iid \
			and it1_f3 != null and it1_f3.item_id == s1_poly_iid \
			and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.1: export/import_state_dict & SaveGame Format-3 .rlmsav round-trip bit-identical ($i64 + corrupt magic/CRC rejected)",
		"hash=%s bytes=%d $i64=%s" % [orig_hash.substr(0, 12), env_bytes.size(), str(found_i64)])

	# G6.2: Strict 2P Co-op GameSession + CommandBus + PlayerSlots isolation (0 cross-slot leakage!)
	_check(s0 == 0 and s1 == 1 and rej0 == "" and fl0 == 2 \
			and spoof_err != "" and (not bool(tamper_res["ok"])) and String(tamper_res["error"]) == "cycle_not_owned" \
			and s0_hash_before == s0_hash_after and s0_coin_before == s0_coin_after \
			and ledger.get_item(0, s1_poly_iid) == null and ledger.get_item(1, s0_poly_iid) == null,
		"G6.2: Strict 2P Co-op GameSession/CommandBus/PlayerSlots isolation (0 leakage, spoof & tamper rejected)",
		"spoof_err=%s tamper_err=%s s0_invariant=%s" % [spoof_err, String(tamper_res["error"]), str(s0_hash_before == s0_hash_after)])

	# G6.3: Exact 0 cp accounting conservation across full 2P Co-op session!
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["patron_payouts_cp"]) > 0,
		"G6.3: Exact $i64 copper conservation across 2P Co-op fresco workshops (0 cp drift)",
		"payouts=%d cp guild=%d cp drift=%d cp" % [int(acct["patron_payouts_cp"]), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])])

	# G6.4: Static Hygiene Scan across ALL scripts under game/crafting/frescoes/**!
	var files := _list_gd_files("res://crafting/frescoes")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save|load)\\s*\\(")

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
				hits.append("forbidden_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.4 Static Hygiene: 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 singletons, 0 forbidden save names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_save_coop",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(s0_poly_iid),
		RealmRng.to_hex64(s1_poly_iid),
	])


# ==============================================================================
# Shared Voxel Verification Helpers
# ==============================================================================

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
		var rem := cur % stride_y
		var cy := cur / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			surf += m.get_surface_count()
	return {"ok": surf > 0, "surfaces": surf}
