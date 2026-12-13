extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Master Sculptors,
## Carrara Marble Quarries, Lost-Wax Equestrian Bronze Foundries & Triumphal Civic Monuments
## natively inside `game/crafting/sculptors/`.
##
## Run TWICE for 100% bit-identical SHA-256 SCULPTOR_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/sculptors/tests/test_sculptor_foundry_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9494949494949494  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL MASTER SCULPTORS, CARRARA MARBLE & LOST-WAX BRONZE FOUNDRY GATE SUITE ===")

	SculptorFoundrySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_carrara_quarry_frost_fissure_and_cathedral_portal()
	_gate_g3_mattersim_1085c_lost_wax_bronze_dry_vs_damp_blowout()
	_gate_g4_civic_equestrian_monument_and_plaster_core_fraud_prosecution()
	_gate_g5_2p_coop_session_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("SCULPTOR_DIGEST=%s" % digest)
	print("=== MASTER SCULPTORS & BRONZE FOUNDRY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 126) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim(seed_val: int) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	return TrialSim.new(ccd, seed_val)


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Sculptor CommandOps & 4 Monumental Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in SculptorFoundrySim.SCULPTOR_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"sculptor_unveil_civic_monument", {"site_id": 1})
	var bad_type := CommandOps.check_args(&"sculptor_pour_lost_wax_bronze", {
		"site_id": 1, "alloy_kind": "statuary_bronze_88_12", "mould_baked_dry": "not_bool", "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	})
	_check(cmds_ok and SculptorFoundrySim.SCULPTOR_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Sculptor CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [SculptorFoundrySim.SCULPTOR_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_ok := true

	for i in SculptorVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = SculptorVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := SculptorVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9400 + i * 59, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], SculptorVoxelBuilder.GROUND_PAD_DEPTH)
			var res := SculptorVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if String(res.get("heraldry_blazon", "")).strip_edges() == "" or not bool(res.get("heraldry_rot_ok", false)):
				heraldry_ok = false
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
		var p_a := SculptorVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9400 + i * 59})
		var pad_a := _make_padded_volume(p_a["lot_size"], SculptorVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := SculptorVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], SculptorVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := SculptorVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-42s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 sculptor & foundry builds verified — shared palette < 255, 100%% RoT Heraldry & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying crimson unveiling drape MUST be caught!
	var nc_p := SculptorVoxelBuilder.plan_for({"assembly_id": &"civic_triumphal_square_and_fountain", "seed": 9499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], SculptorVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := SculptorVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var marb_id: int = pal.groups[&"carrara_white"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 68, nc_o.z + 94, marb_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, marb_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var drape_id := int((bad_pal.groups[&"drape_crimson"] as Array)[0])
	(bad_entries[drape_id] as Array)[1] = 0.42
	var cloth_neg := SculptorVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying crimson unveiling drape caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Carrara Quarrying, Frost-Fissure Split, Pointing-Machine & Cathedral +1500 bp (6 Gates)

func _gate_g2_chronicle_carrara_quarry_frost_fissure_and_cathedral_portal() -> void:
	print("\n[Gate G2] Chronicle Carrara Quarries, Winter Frost-Fissure, Pointing-Machine (>=9600 bp) & Cathedral Portal (+1500 bp)")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 2, 126, 1440 * 42)
	ledger.join_player(0, 94001, "Master Sculptor Lorenzo", "Carrara", "imperial", 5600)

	var mining := MiningFoundrySim.new(WORLD_SEED + 3, 1440 * 42, 126)
	mining.bind_chronicle(ch)
	mining.join_slot(0, 94001, "Master Sculptor Lorenzo", 3600, "imperial")
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["hematite_iron"] = 12

	var cath := CathedralMegaprojectSim.new(WORLD_SEED + 4, 1440 * 42, 126)
	cath.sync_from_chronicle(ch)
	cath.register_slot(0, "Master Sculptor Lorenzo", "imperial", 4000, 94001)
	var cid := cath.list_cathedral_ids()[0]
	var cath_before_bp := int((cath.get_cathedral(cid))["wonder_prestige_bp"])

	var sim := SculptorFoundrySim.new(WORLD_SEED + 2, 1440 * 42, 126)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_mining_sim(mining)
	sim.attach_cathedral_sim(cath)
	var b_res := sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()
	var varieties_seen := {}
	var all_rot_ok := true
	for sid: int in sids:
		var sd := sim.get_site(sid)
		varieties_seen[String(sd["primary_marble_variety"])] = true
		if not bool(sd.get("guild_rot_ok", false)):
			all_rot_ok = false

	_check(bool(b_res["ok"]) and sids.size() >= 3 and all_rot_ok \
			and varieties_seen.has("carrara_statuary_white") \
			and varieties_seen.has("verde_antico_serpentine") \
			and varieties_seen.has("porphyry_imperial_purple"),
		"G2.1: Live Chronicle bound across Carrara White, Verde Antico & Imperial Porphyry quarry/plaza sites (100%% RoT)",
		"sites=%d varieties=%s rot=%s" % [sids.size(), str(varieties_seen.keys()), str(all_rot_ok)])

	sim.join_slot(0, 94001, "Master Sculptor Lorenzo", 5600, "imperial")
	var quarry_id := sids[0]
	var studio_id := sids[1]

	# 1. Fair-weather Carrara Marble Quarrying with MiningFoundrySim Iron Plug-and-Feather Wedges -> Carrara Monolith Deed!
	var w_spring := WeatherClimateSim.new(9411, "temperate_meadow", 1440 * 42, true)
	w_spring.set_weather_override("clear", "Spring", 15, 70, 180, 155, 0, 780, 0)
	var q_ok := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "carrara_statuary_white", "monolith_count": 3, "use_iron_wedges": true,
	}, ledger, w_spring)
	var deed_iid := int(q_ok["deed_item_id"])
	var deed_item: ItemModel = ledger.get_item(0, deed_iid)
	_check(bool(q_ok["ok"]) and int(q_ok["monoliths_extracted"]) == 3 and (not bool(q_ok["marble_frost_fissure_split"])) \
			and bool(q_ok["mining_wedges_coupled"]) and deed_iid > RealmRng.MAX_JSON_SAFE_INT \
			and deed_item != null and deed_item.promoted,
		"G2.2: Carrara marble quarried with MiningFoundrySim iron wedges & promoted $i64 Carrara Quarry Monolith Deed minted",
		"monoliths=%d grain=%d bp mining_wedges=%s deed=0x%s" % [
			int(q_ok["monoliths_extracted"]), int(q_ok["grain_bp"]), str(q_ok["mining_wedges_coupled"]), RealmRng.to_hex64(deed_iid).substr(0, 8)])

	# 2. Also quarry Verde Antico & Imperial Purple Porphyry cleanly
	var q_verde := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "verde_antico_serpentine", "monolith_count": 1, "use_iron_wedges": true,
	}, ledger, w_spring)
	var q_porph := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "porphyry_imperial_purple", "monolith_count": 1, "use_iron_wedges": true,
	}, ledger, w_spring)
	_check(bool(q_verde["ok"]) and bool(q_porph["ok"]) and int(q_verde["monoliths_extracted"]) == 1 and int(q_porph["monoliths_extracted"]) == 1,
		"G2.3: Verde Antico Serpentine & Imperial Purple Porphyry monoliths quarried cleanly",
		"verde_grain=%d bp porphyry_grain=%d bp" % [int(q_verde["grain_bp"]), int(q_porph["grain_bp"])])

	# 3. NEGATIVE CONTROL: Quarrying water-saturated marble during sub-zero winter freeze -> `marble_frost_fissure_split`!
	var w_frost := WeatherClimateSim.new(9412, "pine_upland", 1440 * 300, true)
	w_frost.set_weather_override("snow", "Winter", 15, 95, 290, -75, 5800, 140, 0)
	var q_frost := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "carrara_statuary_white", "monolith_count": 2,
		"use_iron_wedges": true, "water_saturated": true,
	}, ledger, w_frost)
	var has_frost_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("MARBLE FROST-FISSURE SPLIT"):
			has_frost_toast = true
	_check(bool(q_frost["ok"]) and bool(q_frost["marble_frost_fissure_split"]) \
			and String(q_frost["hazard"]) == "marble_frost_fissure_split" \
			and int(q_frost["monoliths_extracted"]) == 0 and int(q_frost["weather_temp_dc"]) < 0 and has_frost_toast,
		"G2.4 NegControl: Sub-zero winter freeze cracks water-saturated marble (marble_frost_fissure_split + NoticeFeed)",
		"temp=%d.%d°C hazard=%s loss=%d cp" % [
			int(q_frost["weather_temp_dc"]) / 10, absi(int(q_frost["weather_temp_dc"]) % 10),
			String(q_frost["hazard"]), int(q_frost["fissure_loss_cp"])])

	# 4. Calibrated Brass Pointing-Machine Carving (>= 9600 bp) vs Freehand (< 8400 bp)!
	var mono_id := int(q_ok["monolith_id"])
	var c_free := sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": studio_id, "monolith_id": mono_id, "statue_kind": "heroic_knight_marble_effigy",
		"use_pointing_frame": false, "cathedral_id": 0,
	}, ledger)
	var c_point := sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": studio_id, "monolith_id": mono_id, "statue_kind": "heroic_knight_marble_effigy",
		"use_pointing_frame": true, "cathedral_id": 0,
	}, ledger)
	_check(bool(c_point["ok"]) and bool(c_free["ok"]) \
			and int(c_point["statue_precision_bp"]) >= SculptorFoundrySim.POINTING_MIN_PRECISION_BP \
			and int(c_free["statue_precision_bp"]) < 8400 \
			and int(c_point["statue_precision_bp"]) > int(c_free["statue_precision_bp"]) + 1200,
		"G2.5: Calibrated brass Pointing-Machine Plumb Frame achieves >=9600 bp precision vs freehand rough-hewing",
		"pointing=%d bp vs freehand=%d bp" % [int(c_point["statue_precision_bp"]), int(c_free["statue_precision_bp"])])

	# 5. Deliver Carved Marble Portal Jamb-Statues to live CathedralMegaprojectSim -> +1500 bp Wonder Prestige!
	var c_cath := sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": studio_id, "monolith_id": mono_id, "statue_kind": "cathedral_portal_jamb_statues",
		"use_pointing_frame": true, "cathedral_id": cid,
	}, ledger)
	var cath_after_bp := int((cath.get_cathedral(cid))["wonder_prestige_bp"])
	_check(bool(c_cath["ok"]) and bool(c_cath["cathedral_coupled"]) \
			and int(c_cath["cathedral_prestige_delta_bp"]) == SculptorFoundrySim.CATHEDRAL_PORTAL_PRESTIGE_BP \
			and cath_after_bp == cath_before_bp + SculptorFoundrySim.CATHEDRAL_PORTAL_PRESTIGE_BP \
			and int(c_cath["statue_precision_bp"]) >= SculptorFoundrySim.POINTING_MIN_PRECISION_BP,
		"G2.6: Carved marble portal jamb-statues lift live CathedralMegaprojectSim Wonder prestige by exact +1500 bp",
		"cathedral_prestige=%d->%d (+%d bp) precision=%d bp" % [
			cath_before_bp, cath_after_bp, int(c_cath["cathedral_prestige_delta_bp"]), int(c_cath["statue_precision_bp"])])

	_digest_parts.append(["g2_quarry_cath", sim.state_hash(), cath_after_bp, int(c_point["statue_precision_bp"])])


# ===================================================================== Gate G3: Live MatterSim 1085°C Lost-Wax Bronze (Dry vs Damp Blowout!) (5 Gates)

func _gate_g3_mattersim_1085c_lost_wax_bronze_dry_vs_damp_blowout() -> void:
	print("\n[Gate G3] Live C++ MatterSim 1085°C Lost-Wax Bronze Casting: Dry Baked Mould vs Damp Steam Blowout")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 30, 126, 1440 * 42)
	ledger.join_player(0, 94010, "Master Founder Ghiberti", "Valcrest", "imperial", 5600)

	# Live MiningFoundrySim providing 88/12 Cu-Sn copper & tin bronze stock!
	var mining := MiningFoundrySim.new(WORLD_SEED + 31, 1440 * 42, 126)
	mining.bind_chronicle(ch)
	mining.join_slot(0, 94010, "Master Founder Ghiberti", 3800, "imperial")
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["malachite_copper"] = 10
	(mining.slots[0] as Dictionary)["raw_ore_stock"]["cassiterite_tin"] = 4

	# Live ChandlersPerfumerySim providing pure sun-bleached virgin beeswax!
	var chand := ChandlersPerfumerySim.new(WORLD_SEED + 32, 1440 * 42, 126)
	chand.bind_chronicle(ch)
	chand.join_slot(0, 94010, "Master Founder Ghiberti", 3800, "imperial")
	var w_sun := WeatherClimateSim.new(9431, "temperate_meadow", 1440 * 110, true)
	w_sun.set_weather_override("clear", "Summer", 15, 60, 180, 260, 0, 800, 0)
	chand.attach_subsystems(nf, ledger, w_sun)
	var wax_res := chand.submit_command(0, &"chandlers_bleach_beeswax", {
		"workshop_id": chand.list_workshop_ids()[0], "raw_wax_lbs": 12, "bleach_days": 5,
	})
	var wax_before := int((chand.wax_batches[int(wax_res["wax_batch_id"])] as Dictionary)["available_lbs"])

	var sim := SculptorFoundrySim.new(WORLD_SEED + 30, 1440 * 42, 126)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_mining_sim(mining)
	sim.attach_chandlers_sim(chand)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94010, "Master Founder Ghiberti", 5600, "imperial")
	var foundry_id := sim.list_site_ids()[2]

	# 1. Dry Kiln-Baked Terracotta Mould + 1085°C 88/12 Statuary Bronze + Live Mining & Chandlers Virgin Beeswax!
	var cast_dry := sim.submit_command(0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": true, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var wax_after := int((chand.wax_batches[int(wax_res["wax_batch_id"])] as Dictionary)["available_lbs"])
	_check(bool(cast_dry["ok"]) and bool(cast_dry["bronze_cast_flawless"]) \
			and (not bool(cast_dry["mould_steam_blowout_ruin"])) \
			and int(cast_dry["steam_cells"]) == 0 and int(cast_dry["blowout_cells"]) == 0 \
			and int(cast_dry["peak_temp_dc"]) >= 10850 \
			and int(cast_dry["casting_grade_bp"]) >= SculptorFoundrySim.BRONZE_FLAWLESS_MIN_GRADE_BP,
		"G3.1: Live MatterSim 1085°C pour into DRY kiln-baked terracotta mould produces flawless 88/12 bronze cast",
		"peak=%d.%d°C steam=%d blowout=%d grade=%d bp" % [
			int(cast_dry["peak_temp_dc"]) / 10, absi(int(cast_dry["peak_temp_dc"]) % 10),
			int(cast_dry["steam_cells"]), int(cast_dry["blowout_cells"]), int(cast_dry["casting_grade_bp"])])

	_check(bool(cast_dry["mining_bronze_coupled"]) and bool(cast_dry["chandlers_wax_coupled"]) and wax_after == wax_before - 4,
		"G3.2: Live MiningFoundrySim 88/12 Cu-Sn & ChandlersPerfumerySim virgin beeswax genuinely coupled & consumed",
		"mining_coupled=%s chandlers_coupled=%s wax_lbs=%d->%d" % [
			str(cast_dry["mining_bronze_coupled"]), str(cast_dry["chandlers_wax_coupled"]), wax_before, wax_after])

	# 2. NEGATIVE CONTROL: Pouring 1085°C bronze into DAMP UNBAKED terracotta mould -> live MatterSim `mould_steam_blowout_ruin`!
	var cast_damp := sim.submit_command(0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": false, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var has_blowout_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("MOULD STEAM BLOWOUT RUIN"):
			has_blowout_toast = true
	_check(bool(cast_damp["ok"]) and (not bool(cast_damp["bronze_cast_flawless"])) \
			and bool(cast_damp["mould_steam_blowout_ruin"]) \
			and String(cast_damp["hazard"]) == "mould_steam_blowout_ruin" \
			and int(cast_damp["steam_cells"]) > 0 and int(cast_damp["blowout_cells"]) > 0 \
			and int(cast_damp["casting_grade_bp"]) == 0 and has_blowout_toast,
		"G3.3 NegControl: Live MatterSim DAMP unbaked mould triggers violent steam blowout (mould_steam_blowout_ruin)",
		"steam=%d (cum=%d) blowout=%d grade=%d bp" % [
			int(cast_damp["steam_cells"]), int(cast_damp["cumulative_steam_cells"]),
			int(cast_damp["blowout_cells"]), int(cast_damp["casting_grade_bp"])])

	# 3. Verify live MatterSim thermal & steam curves recorded non-trivially across 20 steps
	var mp_dry: Dictionary = cast_dry["matter_probe"]
	var mp_damp: Dictionary = cast_damp["matter_probe"]
	var dry_curve: Array = mp_dry["thermal_curve_dc"]
	var damp_curve: Array = mp_damp["thermal_curve_dc"]
	var damp_steam: Array = mp_damp["steam_curve"]
	_check(dry_curve.size() == 20 and damp_curve.size() == 20 and damp_steam.size() == 20 \
			and int(dry_curve[19]) > int(damp_curve[19]),
		"G3.4: Live MatterSim dry vs damp mould thermal & steam curves diverge physically across 20 C++ steps",
		"dry_end=%d.%d°C vs damp_end=%d.%d°C" % [
			int(dry_curve[19]) / 10, absi(int(dry_curve[19]) % 10),
			int(damp_curve[19]) / 10, absi(int(damp_curve[19]) % 10)])

	# 4. Blown-out ruined casting MUST be rejected from civic plaza unveiling!
	var rej_unveil := sim.submit_command(0, &"sculptor_unveil_civic_monument", {
		"site_id": foundry_id, "casting_id": int(cast_damp["casting_id"]),
		"plaza_name": "Broken Mould Square", "dynasty_house_id": 0, "chivalric_slot": 0,
	}, ledger)
	_check(not bool(rej_unveil["ok"]) and String(rej_unveil.get("error", "")) == "casting_ruined_cannot_unveil",
		"G3.5 NegControl: Ruined steam-blowout bronze casting strictly rejected from civic monument unveiling",
		"error=%s" % String(rej_unveil.get("error", "")))

	_digest_parts.append(["g3_mattersim", sim.state_hash(), int(cast_dry["casting_grade_bp"]), int(cast_damp["steam_cells"]), int(cast_damp["blowout_cells"])])


# ===================================================================== Gate G4: Civic Monument Unveiling (+2200 bp Dynasty / +1200 bp Chivalry) & Plaster-Core Fraud TrialSim (4 Gates)

func _gate_g4_civic_equestrian_monument_and_plaster_core_fraud_prosecution() -> void:
	print("\n[Gate G4] Civic Gilded-Bronze Equestrian Monument (+2200/+1200 bp), Patent & Hollow Plaster-Core Fraud TrialSim (440 cp)")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 40)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 40, 126, 1440 * 42)
	ledger.join_player(0, 94020, "Master Donatello", "Aurelia", "imperial", 5600)
	ledger.join_player(1, 94021, "Plaster Forger Malatesta", "Aurelia", "clanfolk", 3000)

	var dyn := NobleDynastySim.new(WORLD_SEED + 41, 1440 * 42, 126)
	dyn.join_slot(0, 94020, "Master Donatello", 4000, "imperial")
	var h_reg := dyn.register_house({
		"name": "House Valerius", "culture_id": "imperial", "owner_slot": 0, "prestige_bp": 6200,
	})
	var house_id := int(h_reg["house_id"])
	var dyn_before := int((dyn.get_house(house_id))["prestige_bp"])

	var chiv := ChivalricOrderSim.new(WORLD_SEED + 42, 1440 * 42, 126)
	chiv.register_slot(0, "Sir Donatello of the Spur", "imperial", 3000, 94020)
	var chiv_before := int((chiv.get_slot_state(0))["honor_bp"])

	var sim := SculptorFoundrySim.new(WORLD_SEED + 40, 1440 * 42, 126)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_dynasty_sim(dyn)
	sim.attach_chivalry_sim(chiv)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94020, "Master Donatello", 5600, "imperial")
	sim.join_slot(1, 94021, "Plaster Forger Malatesta", 3000, "clanfolk")

	var sids := sim.list_site_ids()
	var quarry_id := sids[0]
	var foundry_id := sids[2]
	var plaza_id := sids[3]

	# 1. Slot 0 casts flawless 1085°C 88/12 bronze -> Unveils Gilded-Bronze Equestrian Monument in Royal Capital Plaza!
	var c0 := sim.submit_command(0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": true, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var u0 := sim.submit_command(0, &"sculptor_unveil_civic_monument", {
		"site_id": plaza_id, "casting_id": int(c0["casting_id"]),
		"plaza_name": "Piazza del Trionfo", "dynasty_house_id": house_id, "chivalric_slot": 0,
	}, ledger)
	var dyn_after := int((dyn.get_house(house_id))["prestige_bp"])
	var chiv_after := int((chiv.get_slot_state(0))["honor_bp"])
	var charter_iid := int(u0["charter_item_id"])
	var charter_item: ItemModel = ledger.get_item(0, charter_iid)
	_check(bool(u0["ok"]) and bool(u0["dynasty_coupled"]) and bool(u0["chivalry_coupled"]) \
			and dyn_after == dyn_before + SculptorFoundrySim.DYNASTY_MONUMENT_PRESTIGE_BP \
			and chiv_after == chiv_before + SculptorFoundrySim.CHIVALRY_MONUMENT_RENOWN_BP \
			and charter_iid > RealmRng.MAX_JSON_SAFE_INT and charter_item != null and charter_item.promoted,
		"G4.1: Unveiling Gilded-Bronze Equestrian Monument lifts Dynasty +2200 bp, Chivalry +1200 bp & mints $i64 Charter",
		"dynasty=%d->%d (+2200) chivalry=%d->%d (+1200) charter=0x%s" % [
			dyn_before, dyn_after, chiv_before, chiv_after, RealmRng.to_hex64(charter_iid).substr(0, 8)])

	# 2. Guild Acoustic Ring & Drill-Core Assay passes solid 88/12 bronze -> mints promoted $i64 Royal Master-Sculptor Patent!
	var a0 := sim.submit_command(0, &"sculptor_assay_bronze_core", {
		"site_id": plaza_id, "casting_id": int(c0["casting_id"]), "inspector_action": "crown_master_patent_seal",
	}, ledger)
	var pat_iid := int(a0["patent_item_id"])
	var pat_item: ItemModel = ledger.get_item(0, pat_iid)
	_check(bool(a0["ok"]) and bool(a0["assay_passed"]) and (not bool(a0["fraud_detected"])) \
			and int(a0["acoustic_resonance_hz"]) >= SculptorFoundrySim.ACOUSTIC_BRONZE_MIN_HZ \
			and int(a0["drill_cu_bp"]) == 8800 and int(a0["drill_sn_bp"]) == 1200 \
			and pat_iid > RealmRng.MAX_JSON_SAFE_INT and pat_item != null and pat_item.promoted,
		"G4.2: Guild Acoustic Ring & Drill-Core Assay certifies solid 88/12 bronze & mints $i64 Royal Master-Sculptor Patent",
		"ring=%dHz cu=%d/sn=%d patent=0x%s" % [
			int(a0["acoustic_resonance_hz"]), int(a0["drill_cu_bp"]), int(a0["drill_sn_bp"]), RealmRng.to_hex64(pat_iid).substr(0, 8)])

	# 3. NEGATIVE CONTROL: Slot 1 casts hollow painted plaster-and-lead fake -> Fails Guild Assay -> 440 cp TrialSim Fine + Broken Up + NoticeFeed Proclamation!
	var c1_fake := sim.submit_command(1, &"sculptor_pour_lost_wax_bronze", {
		"site_id": foundry_id, "alloy_kind": "hollow_plaster_lead",
		"mould_baked_dry": true, "pour_temp_dc": 260, "use_virgin_beeswax": false,
	}, ledger)
	var u1_rej := sim.submit_command(1, &"sculptor_unveil_civic_monument", {
		"site_id": plaza_id, "casting_id": int(c1_fake["casting_id"]),
		"plaza_name": "Counterfeit Square", "dynasty_house_id": house_id, "chivalric_slot": 0,
	}, ledger)
	var a1_fraud := sim.submit_command(1, &"sculptor_assay_bronze_core", {
		"site_id": plaza_id, "casting_id": int(c1_fake["casting_id"]), "inspector_action": "guild_acoustic_drill_assay",
	}, ledger)
	var has_guild_proc := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("CIVIC GUILD PROCLAMATION"):
			has_guild_proc = true
	_check((not bool(u1_rej["ok"])) and bool(a1_fraud["ok"]) and (not bool(a1_fraud["assay_passed"])) \
			and bool(a1_fraud["fraud_detected"]) and String(a1_fraud["hazard"]) == "plaster_core_statue_fraud" \
			and bool(a1_fraud["statue_broken_up"]) and int(a1_fraud["fine_cp"]) == SculptorFoundrySim.PLASTER_FRAUD_FINE_CP \
			and bool(a1_fraud["trial_coupled"]) and int(a1_fraud["trial_crime_id"]) > 0 and has_guild_proc,
		"G4.3 NegControl: Hollow plaster-core bronze fraud caught -> statue broken up, TrialSim 440 cp fine & NoticeFeed Proclamation",
		"hz=%d fine=%d cp verdict=%s broken_up=%s" % [
			int(a1_fraud["acoustic_resonance_hz"]), int(a1_fraud["fine_cp"]),
			String(a1_fraud["trial_verdict"]), str(a1_fraud["statue_broken_up"])])

	# 4. NEGATIVE CONTROL: Stolen Quarry-Monolith prosecution via live TrialSim + exact 0 cp copper conservation!
	var q1_stolen := sim.submit_command(1, &"sculptor_quarry_marble", {
		"site_id": quarry_id, "marble_variety": "carrara_statuary_white", "monolith_count": 1,
		"use_iron_wedges": true, "stolen_monolith": true,
	}, ledger)
	var a1_stolen := sim.submit_command(1, &"sculptor_assay_bronze_core", {
		"site_id": quarry_id, "casting_id": 0, "inspector_action": "quarry_monolith_theft_audit",
		"monolith_id": int(q1_stolen["monolith_id"]),
	}, ledger)
	var acct := sim.verify_accounting_balance()
	_check(bool(a1_stolen["ok"]) and bool(a1_stolen["fraud_detected"]) \
			and String(a1_stolen["hazard"]) == "stolen_quarry_monolith_fraud" \
			and bool(a1_stolen["monolith_confiscated"]) and bool(a1_stolen["trial_coupled"]) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4 NegControl: Stolen quarry-monolith confiscated via TrialSim & exact 0 cp copper conservation held",
		"fine=%d cp drift=%d cp guild_treasury=%d cp" % [
			int(a1_stolen["fine_cp"]), int(acct["drift_cp"]), int(acct["guild_fraud_treasury_cp"])])

	_digest_parts.append(["g4_monument_fraud", sim.state_hash(), dyn_after, chiv_after, int(a1_fraud["fine_cp"]), int(acct["drift_cp"])])


# ===================================================================== Gate G5: Strict 2-Player Co-op GameSession / PlayerSlots Isolation (3 Gates)

func _gate_g5_2p_coop_session_isolation() -> void:
	print("\n[Gate G5] Strict 2-Player Co-op GameSession / PlayerSlots Isolation (0 Bleed)")
	var session := GameSession.new(WORLD_SEED + 55, "world-sculptors-2p", true)
	var sim := SculptorFoundrySim.new(WORLD_SEED + 55, 1440 * 42, 126)
	sim.attach_notice_feed(session.notice_feed)
	var tsim := _make_trial_sim(WORLD_SEED + 55)
	sim.attach_trial_sim(tsim)
	var ch := _make_live_chronicle(126)
	sim.bind_chronicle(ch)
	session.register_subsystem("sculptors_foundry", sim)

	var s0 := session.join_slot(95001, 0, 0)
	var s1 := session.join_slot(95002, 0, 1)
	_check(s0 == 0 and s1 == 1 and sim.is_slot_active(s0) and sim.is_slot_active(s1),
		"G5.1: GameSession PlayerSlots joins Slot 0 & Slot 1 cleanly via subsystem fan-out",
		"s0=%d s1=%d" % [s0, s1])

	var sids := sim.list_site_ids()
	var c0 := sim.submit_command(s0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": sids[2], "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": true, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	})
	var cast0_id := int(c0["casting_id"])
	var slot0_hash_before := sim.slot_hash(s0)
	var cast0_hash_before := RealmRng.hash_variant(sim.get_casting(cast0_id))

	# Slot 1 attempts cross-slot hijacking of Slot 0's casting (MUST fail!), then suffers damp blowout & plaster fraud!
	var hijack_res := sim.submit_command(s1, &"sculptor_unveil_civic_monument", {
		"site_id": sids[3], "casting_id": cast0_id,
		"plaza_name": "Stolen Plaza", "dynasty_house_id": 0, "chivalric_slot": 1,
	})
	sim.submit_command(s1, &"sculptor_pour_lost_wax_bronze", {
		"site_id": sids[2], "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": false, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	})
	var c1_fake := sim.submit_command(s1, &"sculptor_pour_lost_wax_bronze", {
		"site_id": sids[2], "alloy_kind": "hollow_plaster_lead",
		"mould_baked_dry": true, "pour_temp_dc": 260, "use_virgin_beeswax": false,
	})
	sim.submit_command(s1, &"sculptor_assay_bronze_core", {
		"site_id": sids[3], "casting_id": int(c1_fake["casting_id"]), "inspector_action": "guild_acoustic_drill_assay",
	})

	var slot0_hash_after := sim.slot_hash(s0)
	var cast0_hash_after := RealmRng.hash_variant(sim.get_casting(cast0_id))
	_check((not bool(hijack_res["ok"])) and slot0_hash_before == slot0_hash_after and cast0_hash_before == cast0_hash_after \
			and int(sim.get_slot_state(s0)["fraud_convictions"]) == 0 \
			and int(sim.get_slot_state(s1)["fraud_convictions"]) == 1 \
			and int(sim.get_slot_state(s1)["steam_blowout_ruins"]) == 1,
		"G5.2: Strict 2P Co-op isolation — Slot 1 hijack rejected, blowout & fraud cause ZERO leakage to Slot 0",
		"slot0_unchanged=%s slot1_frauds=%d slot1_blowouts=%d" % [
			str(slot0_hash_before == slot0_hash_after),
			int(sim.get_slot_state(s1)["fraud_convictions"]),
			int(sim.get_slot_state(s1)["steam_blowout_ruins"])])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.3: 2-Player Co-op copper conservation strictly 0 cp drift across both slots",
		"drift=%d cp slot0_coin=%d slot1_coin=%d" % [
			int(acct["drift_cp"]), int(sim.get_slot_state(s0)["coin_cp"]), int(sim.get_slot_state(s1)["coin_cp"])])

	_digest_parts.append(["g5_2p", slot0_hash_after, sim.slot_hash(s1), int(acct["drift_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import + Format-3 .rlmsav + Static Hygiene (3 Gates)

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict/import_state_dict, SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(126)
	var ledger := ItemLedger.new(null, WORLD_SEED + 77, 126, 1440 * 42)
	ledger.join_player(0, 96001, "Arch-Sculptor Verrocchio", "Carrara", "imperial", 5800)
	var sim := SculptorFoundrySim.new(WORLD_SEED + 77, 1440 * 42, 126)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Arch-Sculptor Verrocchio", 5800, "imperial")

	var sids := sim.list_site_ids()
	var q0 := sim.submit_command(0, &"sculptor_quarry_marble", {
		"site_id": sids[0], "marble_variety": "carrara_statuary_white", "monolith_count": 2, "use_iron_wedges": true,
	}, ledger)
	sim.submit_command(0, &"sculptor_carve_pointing_statue", {
		"site_id": sids[1], "monolith_id": int(q0["monolith_id"]), "statue_kind": "cathedral_portal_jamb_statues",
		"use_pointing_frame": true, "cathedral_id": 0,
	}, ledger)
	var c0 := sim.submit_command(0, &"sculptor_pour_lost_wax_bronze", {
		"site_id": sids[2], "alloy_kind": "statuary_bronze_88_12",
		"mould_baked_dry": true, "pour_temp_dc": 10850, "use_virgin_beeswax": true,
	}, ledger)
	var u0 := sim.submit_command(0, &"sculptor_unveil_civic_monument", {
		"site_id": sids[3], "casting_id": int(c0["casting_id"]),
		"plaza_name": "Imperial Triumph Square", "dynasty_house_id": 0, "chivalric_slot": 0,
	}, ledger)
	var a0 := sim.submit_command(0, &"sculptor_assay_bronze_core", {
		"site_id": sids[3], "casting_id": int(c0["casting_id"]), "inspector_action": "crown_master_patent_seal",
	}, ledger)

	var deed_iid := int(q0["deed_item_id"])
	var charter_iid := int(u0["charter_item_id"])
	var patent_iid := int(a0["patent_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Direct export_state_dict() / import_state_dict() round-trip + corrupt schema rejection
	var exp_d := sim.export_state_dict()
	var sim_copy := SculptorFoundrySim.new()
	var imp_ok := sim_copy.import_state_dict(exp_d)
	var imp_bad := sim_copy.import_state_dict({"format": "wrong-format/99", "schema_version": 99})
	_check(bool(imp_ok["ok"]) and sim_copy.state_hash() == orig_hash and (not bool(imp_bad["ok"])),
		"G6.1: Lossless $i64 export_state_dict()/import_state_dict() bit-identical SHA-256 + corrupt schema rejected",
		"hash=%s... bad_err=%s" % [orig_hash.substr(0, 16), String(imp_bad.get("error", ""))])

	# 2. SaveGame Format-3 .rlmsav disk write/read round-trip + bad-magic & bad-CRC32 rejection!
	var env_res := sim.pack_format3_envelope(ledger, "sculptors_foundry_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_sculptors_foundry_test.rlmsav")
	if tmp_path == "realmgdx_sculptors_foundry_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://sculptors_foundry_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 77, 126, 1440 * 42)
	var unp := SculptorFoundrySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: SculptorFoundrySim = unp.get("sim", null)
	var deed_rt: ItemModel = restored_ledger.get_item(0, deed_iid)
	var chart_rt: ItemModel = restored_ledger.get_item(0, charter_iid)
	var pat_rt: ItemModel = restored_ledger.get_item(0, patent_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := SculptorFoundrySim.unpack_format3_envelope(bad_magic)
	var r_bc := SculptorFoundrySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and deed_rt != null and deed_rt.item_id == deed_iid and deed_rt.promoted \
		and chart_rt != null and chart_rt.item_id == charter_iid and chart_rt.promoted \
		and pat_rt != null and pat_rt.item_id == patent_iid and pat_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/sculptors/**!
	var files := _list_gd_files("res://crafting/sculptors")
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
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(deed_iid),
		RealmRng.to_hex64(charter_iid),
		RealmRng.to_hex64(patent_iid),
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
		@warning_ignore("integer_division")
		var cy := rem / stride_y
		rem -= cy * stride_y
		@warning_ignore("integer_division")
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
