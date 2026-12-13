extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Peat-Malted Barley Kilns,
## Copper Pot-Still *Aqua Vitae* Distilleries, Charred-Oak *Usquebaugh* Casks & Crown Excise Gaugers
## natively inside `game/livelihoods/distilleries/`.
##
## Run TWICE for 100% bit-identical SHA-256 DISTILLERY_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/distilleries/tests/test_distilleries_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8787878787878787  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX HIGHLAND PEAT KILNS, COPPER POT-STILL AQUA VITAE & CROWN EXCISE GATE SUITE ===")

	DistilleryAquavitaeSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_mills_weather_and_peat_kiln_malting()
	_gate_g3_mattersim_copper_pot_still_and_negative_controls()
	_gate_g4_viticulture_sherry_oak_and_plague_medicine_antiseptic()
	_gate_g5_crown_excise_gaugers_gunpowder_proof_and_bothy_raids()
	_gate_g6_2p_coop_gamesession_isolation()
	_gate_g7_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DISTILLERY_DIGEST=%s" % digest)
	print("=== HIGHLAND DISTILLERIES & EXCISE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 127) -> Object:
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


# ===================================================================== Gate G1: 5 CommandOps + CommandBus + 4x4=16 Highland Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Distillery CommandOps (CommandBus) & 4 Highland Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in DistilleryAquavitaeSim.DISTILLERY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"distill_run_copper_still", {"malt_batch_id": 1})

	# Verify real GameSession + CommandBus routing for a registered Distillery CommandOp!
	var gs := GameSession.new(WORLD_SEED, "distillery-bus-check", false)
	var s0 := gs.join_slot(90101, 1, 0)
	var bus_dispatched := []
	gs.bus.sim_sink = func(c: GameCommand) -> void:
		bus_dispatched.append(String(c.op))
	var gcmd := GameCommand.make(90101, &"distill_kiln_peat_malt", {
		"distillery_id": 1, "barley_bushels": 20, "peat_cured_in_ricks": true, "peat_intensity_bp": 7500,
	}, s0, 1)
	var sub_err := gs.bus.submit(gcmd)
	var fl_cnt := gs.bus.flush()

	_check(cmds_ok and DistilleryAquavitaeSim.DISTILLERY_COMMANDS.size() == 5 and bad_args != "" \
			and sub_err == "" and fl_cnt == 1 and bus_dispatched == ["distill_kiln_peat_malt"],
		"G1.1: All 5 slot-scoped Distillery CommandOps registered, arg schema enforced & routed via live GameSession/CommandBus",
		"ops=%d missing_arg_err=%s bus_dispatched=%d" % [DistilleryAquavitaeSim.DISTILLERY_COMMANDS.size(), bad_args, fl_cnt])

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

	for i in DistilleryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = DistilleryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := DistilleryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8700 + i * 47, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], DistilleryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := DistilleryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if String(res.get("heraldry_blazon", "")).strip_edges() == "" or not bool(res.get("heraldry_rot_valid", false)):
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
		var p_a := DistilleryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8700 + i * 47})
		var pad_a := _make_padded_volume(p_a["lot_size"], DistilleryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := DistilleryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], DistilleryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := DistilleryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 highland distillery builds verified — shared palette < 255, 100%% RoT HeraldryGenerator banners & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying Excise cloth violation MUST be caught!
	var nc_p := DistilleryVoxelBuilder.plan_for({"assembly_id": &"pagoda_peat_malt_kiln_barn", "seed": 8799})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], DistilleryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := DistilleryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var copper_id: int = pal.groups[&"copper_bright"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 18, nc_o.y + 68, nc_o.z + 96, copper_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, copper_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"excise_cloth"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.40
	var cloth_neg := DistilleryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying Excise cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + HydropowerMillsSim + WeatherClimateSim Peat Kiln Malting

func _gate_g2_chronicle_mills_weather_and_peat_kiln_malting() -> void:
	print("\n[Gate G2] Live Chronicle Glens + HydropowerMillsSim Grist-Milling + WeatherClimateSim Dry Peat-Ricks vs Wet-Peat Stall")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)

	# Wire live HydropowerMillsSim with an active highland Overshot Stone Gristmill!
	var mills := HydropowerMillsSim.new(WORLD_SEED + 3, 1440 * 14, 124)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 91001, "Highland Maltster Lachlan", 3000, "clanfolk")
	var grist_res := mills.submit_command(0, &"mills_construct_facility", {
		"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 12,
	})
	var grist_id := int(grist_res["facility_id"])

	var sim := DistilleryAquavitaeSim.new(WORLD_SEED, 1440 * 14, 124)
	sim.attach_notice_feed(nf)
	sim.attach_mills_sim(mills)
	var b_res := sim.bind_chronicle(ch)

	var dids := sim.list_distillery_ids()
	var archs := {}
	var rot_all := true
	for did: int in dids:
		var dd := sim.get_distillery(did)
		archs[String(dd["archetype"])] = true
		if not bool((dd["clan_heraldry"] as Dictionary).get("rule_of_tincture_ok", false)) \
				or not bool((dd["excise_heraldry"] as Dictionary).get("rule_of_tincture_ok", false)):
			rot_all = false

	_check(bool(b_res["ok"]) and dids.size() >= 4 and rot_all \
			and archs.has("glen_peat_moss") and archs.has("heather_burn_valley") \
			and archs.has("coastal_sea_loch") and archs.has("abbey_apothecary_stillhouse"),
		"G2.1: Live Chronicle anchored across all 4 Highland Distillery & Abbey archetypes with 100%% RoT Clan & Excise banners",
		"distilleries=%d archetypes=%s" % [dids.size(), str(archs.keys())])

	sim.join_slot(0, 91001, "Highland Maltster Lachlan", 5000, "clanfolk")
	var glen_id := int(sim.get_distillery_by_archetype("glen_peat_moss")["distillery_id"])

	# 1. Dry autumn breeze + turf-ricked peat + live HydropowerMillsSim gristmill -> high phenol & high mash gravity!
	var w_crisp := WeatherClimateSim.new(9501, "pine_upland", 720, true)
	w_crisp.set_weather_override("clear", "Autumn", 14, 110, 260, 115, 0, 760, 0)
	var dry_malt := sim.submit_command(0, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 40, "peat_cured_in_ricks": true, "peat_intensity_bp": 8500,
		"mill_facility_id": grist_id,
	}, null, w_crisp, mills)

	_check(bool(dry_malt["ok"]) and (not bool(dry_malt["wet_peat_smoke_stall"])) \
			and bool(dry_malt["mill_bridged"]) and int(dry_malt["mill_facility_id"]) == grist_id \
			and int(dry_malt["peat_phenol_ppm"]) >= 45 and int(dry_malt["mash_gravity_bp"]) >= 11200 \
			and int(dry_malt["kiln_hours"]) == 24 and int(dry_malt["burn_flow_ls"]) > 500,
		"G2.2: Dry peat-ricked kiln malting coupled to live HydropowerMillsSim gristmill & cold spring burn water",
		"phenol=%d ppm gravity=%d bp wash=%d gal burn=%d L/s" % [
			int(dry_malt["peat_phenol_ppm"]), int(dry_malt["mash_gravity_bp"]),
			int(dry_malt["wash_gallons"]), int(dry_malt["burn_flow_ls"])])

	# 2. Negative Control: Rainstorm + unstacked wet turf (`peat_cured_in_ricks == false`) -> `wet_peat_smoke_stall`!
	var w_rain := WeatherClimateSim.new(9502, "pine_upland", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 16, 165, 240, 85, 7600, 140, 0)
	var wet_malt := sim.submit_command(0, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": false, "peat_intensity_bp": 8500,
	}, null, w_rain, mills)
	var has_wet_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("WET PEAT SMOKE STALL"):
			has_wet_toast = true

	_check(bool(wet_malt["ok"]) and bool(wet_malt["wet_peat_smoke_stall"]) \
			and String(wet_malt["hazard"]) == "wet_peat_smoke_stall" \
			and int(wet_malt["kiln_hours"]) == 44 and int(wet_malt["drying_rate_bp"]) == 5500 \
			and int(wet_malt["mash_gravity_bp"]) < int(dry_malt["mash_gravity_bp"]) and has_wet_toast,
		"G2.3 NegControl: Unstacked rain-soaked peat triggers wet_peat_smoke_stall (-45%% drying rate, NoticeFeed alert)",
		"kiln_hrs=%d rate=%d bp gravity=%d bp" % [int(wet_malt["kiln_hours"]), int(wet_malt["drying_rate_bp"]), int(wet_malt["mash_gravity_bp"])])

	# 3. Same rainstorm, BUT peat air-stacked in dry turf-ricks (`peat_cured_in_ricks == true`) -> clean kiln drying!
	var rick_malt := sim.submit_command(0, &"distill_kiln_peat_malt", {
		"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 8500,
	}, null, w_rain, mills)
	_check(bool(rick_malt["ok"]) and (not bool(rick_malt["wet_peat_smoke_stall"])) and int(rick_malt["kiln_hours"]) == 24,
		"G2.4: Air-stacked dry turf-ricks defeat Highland rainstorm (0 wet-peat stall, full 24h drying rate)",
		"kiln_hrs=%d phenol=%d ppm" % [int(rick_malt["kiln_hours"]), int(rick_malt["peat_phenol_ppm"])])

	_digest_parts.append(["g2_peat_kiln", int(dry_malt["peat_phenol_ppm"]), int(dry_malt["mash_gravity_bp"]), int(wet_malt["kiln_hours"]), int(rick_malt["peat_phenol_ppm"])])


# ===================================================================== Gate G3: Live C++ MatterSim Copper Onion Pot-Still & Negative Controls

func _gate_g3_mattersim_copper_pot_still_and_negative_controls() -> void:
	print("\n[Gate G3] Live C++ MatterSim Copper Pot-Still (80.5°C Heart Cut + Gunpowder Proof vs <70°C Foreshots & >=115°C Vapor Fire)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var sim := DistilleryAquavitaeSim.new(WORLD_SEED + 17, 1440 * 16, 124)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 92001, "Stillman Hamish", 5000, "clanfolk")
	sim.join_slot(1, 92002, "Reckless Apprentice Rory", 4000, "clanfolk")

	var glen_id := int(sim.get_distillery_by_archetype("heather_burn_valley")["distillery_id"])
	var m0 := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 45, "peat_cured_in_ricks": true, "peat_intensity_bp": 8200})
	var m1a := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 7500})
	var m1b := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 7500})
	var m1c := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 7500})

	# 1. Precision Heart Cut (80.5°C = 805 dc) + Cold Spring Burn Worm-Tub -> Passes Gunpowder Proof Blue Flame!
	var heart_res := sim.submit_command(0, &"distill_run_copper_still", {
		"malt_batch_id": int(m0["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true,
	})
	var p_h: Dictionary = heart_res.get("matter_probe", {})
	var pk_h := int(p_h.get("peak_still_dc", 0))

	_check(bool(heart_res["ok"]) and String(heart_res["status"]) == "heart_aqua_vitae_ready" \
			and pk_h >= DistilleryAquavitaeSim.HEART_CUT_MIN_DC and pk_h <= DistilleryAquavitaeSim.HEART_CUT_MAX_DC + 10 \
			and int(p_h.get("condensate_cells", 0)) > 0 and int(p_h.get("fire_cells", -1)) == 0 \
			and int(heart_res["spirit_proof_bp"]) >= DistilleryAquavitaeSim.GUNPOWDER_PROOF_MIN_BP \
			and bool(heart_res["gunpowder_proof_passed"]) and String(heart_res["flame_color"]) == "crisp_blue_flame",
		"G3.1: Live C++ MatterSim 80.5°C Heart Cut + cold worm-tub condenses high-proof Aqua Vitae passing Gunpowder Proof (crisp blue flame)",
		"peak=%d.%d°C cond=%d proof=%d bp flame=%s" % [
			pk_h / 10, absi(pk_h % 10), int(p_h.get("condensate_cells", 0)),
			int(heart_res["spirit_proof_bp"]), String(heart_res["flame_color"])])

	# 2. Negative Control 1: Early < 70°C Foreshots (`660 dc`, `keep_foreshots`) -> `foreshots_blindness_taint`!
	var fore_res := sim.submit_command(1, &"distill_run_copper_still", {
		"malt_batch_id": int(m1a["malt_batch_id"]), "still_temp_dc": 660, "cut_mode": "keep_foreshots", "worm_tub_cooled": true,
	})
	var p_f: Dictionary = fore_res.get("matter_probe", {})
	var pk_f := int(p_f.get("peak_still_dc", 0))
	var has_fore_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("FORESHOTS BLINDNESS TAINT"):
			has_fore_toast = true

	_check((not bool(fore_res["ok"])) and String(fore_res.get("error", "")) == "foreshots_blindness_taint" \
			and pk_f < DistilleryAquavitaeSim.FORESHOTS_MAX_DC and bool(fore_res["foreshots_tainted"]) \
			and int(fore_res["methanol_ppm"]) >= 3600 and (not bool(fore_res["gunpowder_proof_passed"])) and has_fore_toast,
		"G3.2 NegControl: Keeping <70°C methanol foreshots triggers foreshots_blindness_taint (NoticeFeed Poison alert)",
		"peak=%d.%d°C methanol=%d ppm" % [pk_f / 10, absi(pk_f % 10), int(fore_res["methanol_ppm"])])

	# 3. Negative Control 2a: Overfiring still furnace >= 115°C (`1280 dc`) -> live MatterSim `still_vapor_flash_fire` (`fire > 0`)!
	var fire_res := sim.submit_command(1, &"distill_run_copper_still", {
		"malt_batch_id": int(m1b["malt_batch_id"]), "still_temp_dc": 1280, "cut_mode": "hearts_cut", "worm_tub_cooled": true,
	})
	var p_fi: Dictionary = fire_res.get("matter_probe", {})
	var pk_fi := int(p_fi.get("peak_still_dc", 0))
	var has_fire_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("STILL VAPOR FLASH FIRE"):
			has_fire_toast = true

	_check((not bool(fire_res["ok"])) and String(fire_res.get("error", "")) == "still_vapor_flash_fire" \
			and pk_fi >= DistilleryAquavitaeSim.FLASH_FIRE_MIN_DC and int(fire_res["fire_cells"]) > 0 \
			and int(fire_res["spirit_gallons"]) == 0 and int(fire_res["stillhouse_integrity_bp"]) < 10000 and has_fire_toast,
		"G3.3 NegControl: Overfiring brick furnace >=115°C triggers live C++ MatterSim still_vapor_flash_fire (fire > 0, stillhouse damaged)",
		"peak=%d.%d°C fire_cells=%d integrity=%d bp" % [
			pk_fi / 10, absi(pk_fi % 10), int(fire_res["fire_cells"]), int(fire_res["stillhouse_integrity_bp"])])

	# 4. Negative Control 2b: Dry uncooled worm-tub (`worm_tub_cooled == false`) -> live MatterSim `still_vapor_flash_fire` (`fire > 0`)!
	var dry_fire := sim.submit_command(1, &"distill_run_copper_still", {
		"malt_batch_id": int(m1c["malt_batch_id"]), "still_temp_dc": 810, "cut_mode": "hearts_cut", "worm_tub_cooled": false,
	})
	_check((not bool(dry_fire["ok"])) and String(dry_fire.get("error", "")) == "still_vapor_flash_fire" \
			and int(dry_fire["fire_cells"]) > 0 and int(dry_fire["spirit_gallons"]) == 0,
		"G3.4 NegControl: Running dry uncooled worm-tub triggers live MatterSim still_vapor_flash_fire (fire > 0, batch lost)",
		"peak=%d.%d°C fire_cells=%d" % [int(dry_fire["peak_still_dc"]) / 10, absi(int(dry_fire["peak_still_dc"]) % 10), int(dry_fire["fire_cells"])])

	_digest_parts.append(["g3_matter_still", pk_h, pk_f, pk_fi, int(fire_res["fire_cells"]), int(heart_res["spirit_proof_bp"])])


# ===================================================================== Gate G4: Live ViticultureSim 10-Yr Sherry-Oak Aging + Live HerbalismSim & PlagueMedicineSim Antiseptic

func _gate_g4_viticulture_sherry_oak_and_plague_medicine_antiseptic() -> void:
	print("\n[Gate G4] Live ViticultureSim 10-Yr Sherry-Oak Usquebaugh (2%%/yr Angel's Share, 2.6x) & Live HerbalismSim + PlagueMedicineSim (-45%% Sepsis)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 124, 1440 * 18)
	ledger.join_player(0, 93001, "Master Distiller Callum", "Glenfiddich", "clanfolk", 6000)

	# Wire live ViticultureSim with real 240°C medium-toasted Sherry-Oak Barriques!
	var vit := ViticultureSim.new(WORLD_SEED + 31, 1440 * 18, 124)
	vit.bind_chronicle(ch)
	vit.join_slot(0, 93001, "Master Distiller Callum", 4000, "imperial")
	var vit_app_id := int(vit.list_appellation_ids()[0])
	var bq_res := vit.submit_command(0, &"viticulture_toast_barrique", {
		"appellation_id": vit_app_id, "cask_count": 6, "toast_mode": "medium_toast",
	})
	var vit_bq_id := int(bq_res["barrique_id"])

	# Wire live HerbalismSim and genuinely forage & dry highland botanicals!
	var herbal := HerbalismSim.new(WORLD_SEED + 31, 720, true)
	herbal.join_slot(0, 93001, "Master Distiller Callum")
	var p_jun := herbal.spawn_patch("frostleaf", "pine_upland", 10, 10, 1)
	herbal.submit_command(0, &"botany_forage_specimen", {"patch_id": int(p_jun["patch_id"])})
	herbal.submit_command(0, &"botany_dry_herb", {"species_id": "frostleaf"})

	# Wire live PlagueMedicineSim with an active outbreak in a Chronicle town!
	var plague := PlagueMedicineSim.new(WORLD_SEED + 31, 1440 * 18, 124)
	plague.bind_trade_network(ch)
	plague.join_slot(0, 93001, "Master Distiller Callum", 2000, "clanfolk")
	var plague_tid := plague.list_town_ids()[0]
	plague.seed_outbreak(plague_tid, "crimson_plague", 28)

	var sim := DistilleryAquavitaeSim.new(WORLD_SEED + 31, 1440 * 18, 124)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_viticulture_sim(vit)
	sim.attach_herbal_sim(herbal)
	sim.attach_plague_sim(plague)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Master Distiller Callum", 6000, "clanfolk")

	var glen_id := int(sim.get_distillery_by_archetype("coastal_sea_loch")["distillery_id"])
	var malt0 := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 60, "peat_cured_in_ricks": true, "peat_intensity_bp": 9000}, ledger)
	var sp0 := sim.submit_command(0, &"distill_run_copper_still", {"malt_batch_id": int(malt0["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true}, ledger)
	var sp0_id := int(sp0["spirit_batch_id"])

	# 1. 10-Year Sherry-Oak Barrique Aging (`ViticultureSim`, 2%/yr Angel's Share -> flavor >= 9600 bp, 2.6x collector value, promoted $i64 Cask!)
	var sherry_age := sim.submit_command(0, &"distill_age_oak_cask", {
		"spirit_batch_id": sp0_id, "aging_years": 10, "use_sherry_barrique": true, "viticulture_barrique_id": vit_bq_id,
	}, ledger, null, null, vit)
	var cask_iid := int(sherry_age.get("ledger_item_id", 0))
	var cask_item: ItemModel = ledger.get_item(0, cask_iid)

	_check(bool(sherry_age["ok"]) and bool(sherry_age["viticulture_bridged"]) and int(sherry_age["viticulture_barrique_id"]) == vit_bq_id \
			and int(sherry_age["angels_share_rate_bp_per_yr"]) == 200 and int(sherry_age["angels_share_lost_bp"]) == 1834 \
			and int(sherry_age["flavor_bp"]) >= 9600 and int(sherry_age["collector_mult_bp"]) == 26000 \
			and cask_iid > RealmRng.MAX_JSON_SAFE_INT and cask_item != null and cask_item.promoted,
		"G4.1: Live ViticultureSim 10-Yr Sherry-Oak Usquebaugh achieves >=9600 bp flavor, exact 2%%/yr Angel's Share, 2.6x value & promoted $i64 Cask",
		"flavor=%d bp angels_share=%d bp val=%d->%d cp (2.6x) id=0x%s" % [
			int(sherry_age["flavor_bp"]), int(sherry_age["angels_share_lost_bp"]),
			int(sherry_age["young_value_cp"]), int(sherry_age["collector_value_cp"]), RealmRng.to_hex64(cask_iid).substr(0, 10)])

	# 2. Plain Oak 10-Year Cask yields strictly lower collector multiplier (1.9x vs 2.6x) & lower flavor!
	var malt_p := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 40, "peat_cured_in_ricks": true, "peat_intensity_bp": 8000}, ledger)
	var sp_p := sim.submit_command(0, &"distill_run_copper_still", {"malt_batch_id": int(malt_p["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true}, ledger)
	var plain_age := sim.submit_command(0, &"distill_age_oak_cask", {
		"spirit_batch_id": int(sp_p["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": false,
	}, ledger)
	_check(bool(plain_age["ok"]) and int(plain_age["collector_mult_bp"]) == 19000 \
			and int(plain_age["collector_value_cp"]) < int(sherry_age["collector_value_cp"]) \
			and int(plain_age["flavor_bp"]) < int(sherry_age["flavor_bp"]),
		"G4.2: Plain Highland oak (1.9x) yields strictly lower flavor & collector value than ViticultureSim Sherry-Oak (2.6x)",
		"plain=%d bp/%d cp vs sherry=%d bp/%d cp" % [
			int(plain_age["flavor_bp"]), int(plain_age["collector_value_cp"]),
			int(sherry_age["flavor_bp"]), int(sherry_age["collector_value_cp"])])

	# 3. Live HerbalismSim + PlagueMedicineSim 70% Rectified Botanical Aqua Vitae -> -45% surgical wound sepsis & promoted $i64 Flagon!
	var anti_res := sim.submit_command(0, &"distill_supply_antiseptic", {
		"spirit_batch_id": sp0_id, "town_id": plague_tid, "botanical_id": "juniper_berry",
	}, ledger, null, null, null, plague, herbal)
	var anti_iid := int(anti_res.get("ledger_item_id", 0))
	var anti_item: ItemModel = ledger.get_item(0, anti_iid)

	_check(bool(anti_res["ok"]) and bool(anti_res["plague_bridged"]) and bool(anti_res["herbal_bridged"]) \
			and int(anti_res["rectified_proof_bp"]) == 7000 and int(anti_res["wound_sepsis_reduction_bp"]) == 4500 \
			and int(anti_res["sepsis_after_bp"]) == (int(anti_res["sepsis_before_bp"]) * 5500) / 10000 \
			and int(anti_res["contam_after_bp"]) < int(anti_res["contam_before_bp"]) \
			and int(anti_res["cfr_after_bp"]) < int(anti_res["cfr_before_bp"]) \
			and int(anti_res["r0_after_bp"]) < int(anti_res["r0_before_bp"]) \
			and anti_iid > RealmRng.MAX_JSON_SAFE_INT and anti_item != null and anti_item.promoted,
		"G4.3: Rectified 70%% HerbalismSim Aqua Vitae slashes live PlagueMedicineSim wound sepsis -45%% & mints promoted $i64 Flagon",
		"sepsis=%d->%d bp (-45%%) cfr=%d->%d bp r0=%d->%d bp id=0x%s" % [
			int(anti_res["sepsis_before_bp"]), int(anti_res["sepsis_after_bp"]),
			int(anti_res["cfr_before_bp"]), int(anti_res["cfr_after_bp"]),
			int(anti_res["r0_before_bp"]), int(anti_res["r0_after_bp"]), RealmRng.to_hex64(anti_iid).substr(0, 10)])

	# 4. Negative Control: Foreshots-tainted spirit strictly rejected by BOTH Apothecary Infirmary & Sherry-Oak Aging!
	var m_bad := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 25, "peat_cured_in_ricks": true, "peat_intensity_bp": 7000}, ledger)
	var sp_bad := sim.submit_command(0, &"distill_run_copper_still", {"malt_batch_id": int(m_bad["malt_batch_id"]), "still_temp_dc": 665, "cut_mode": "keep_foreshots", "worm_tub_cooled": true}, ledger)
	var bad_anti := sim.submit_command(0, &"distill_supply_antiseptic", {"spirit_batch_id": int(sp_bad["spirit_batch_id"]), "town_id": plague_tid, "botanical_id": "juniper_berry"}, ledger, null, null, null, plague, herbal)
	var bad_age := sim.submit_command(0, &"distill_age_oak_cask", {"spirit_batch_id": int(sp_bad["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": true}, ledger)
	_check((not bool(bad_anti["ok"])) and String(bad_anti.get("error", "")) == "foreshots_blindness_taint_rejected" \
			and (not bool(bad_age["ok"])) and String(bad_age.get("error", "")) == "foreshots_blindness_taint_rejected",
		"G4.4 NegControl: Foreshots-tainted spirit strictly blocked from PlagueMedicineSim infirmary & Sherry-Oak aging",
		"anti_err=%s age_err=%s" % [String(bad_anti.get("error", "")), String(bad_age.get("error", ""))])

	_digest_parts.append(["g4_sherry_antiseptic", int(sherry_age["flavor_bp"]), int(sherry_age["collector_value_cp"]), int(anti_res["sepsis_after_bp"]), RealmRng.to_hex64(cask_iid), RealmRng.to_hex64(anti_iid)])


# ===================================================================== Gate G5: Crown Excise Gaugers, Gunpowder Proof, Royal Charter & Illicit Bothy Raid

func _gate_g5_crown_excise_gaugers_gunpowder_proof_and_bothy_raids() -> void:
	print("\n[Gate G5] Crown Excise Gaugers, Royal Master-Distiller Charter, Illicit Bothy Raid & Watered-Spirit Fraud (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 43)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 124, 1440 * 20)
	ledger.join_player(0, 94001, "Royal Distiller Alistair", "Strathspey", "clanfolk", 5500)
	ledger.join_player(1, 94002, "Glen Smuggler Duncan", "Strathspey", "clanfolk", 3200)

	var sim := DistilleryAquavitaeSim.new(WORLD_SEED + 43, 1440 * 20, 124)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94001, "Royal Distiller Alistair", 5500, "clanfolk")
	sim.join_slot(1, 94002, "Glen Smuggler Duncan", 3200, "clanfolk")

	var abbey_id := int(sim.get_distillery_by_archetype("abbey_apothecary_stillhouse")["distillery_id"])
	var glen_id := int(sim.get_distillery_by_archetype("glen_peat_moss")["distillery_id"])

	# 1. Licensed Royal Distiller passes Gunpowder Proof -> pays exact per-gallon excise & earns promoted $i64 Royal Master-Distiller Charter!
	var m0 := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": abbey_id, "barley_bushels": 40, "peat_cured_in_ricks": true, "peat_intensity_bp": 8000}, ledger)
	var sp0 := sim.submit_command(0, &"distill_run_copper_still", {"malt_batch_id": int(m0["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": true}, ledger)
	var ex_ok := sim.submit_command(0, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "audit_mode": "excise_inspection"}, ledger, null, null, null, null, null, tsim)
	var ch_iid := int(ex_ok.get("charter_ledger_item_id", 0))
	var ch_item: ItemModel = ledger.get_item(0, ch_iid)
	var bal1 := sim.verify_accounting_balance()

	_check(bool(ex_ok["ok"]) and String(ex_ok["verdict"]) == "royal_excise_cleared" \
			and bool(ex_ok["gunpowder_proof_passed"]) and String(ex_ok["flame_color"]) == "crisp_blue_flame" \
			and int(ex_ok["statutory_excise_cp"]) == int(sp0["spirit_gallons"]) * DistilleryAquavitaeSim.EXCISE_PER_GALLON_CP \
			and ch_iid > RealmRng.MAX_JSON_SAFE_INT and ch_item != null and ch_item.promoted \
			and bool(bal1["ok"]) and int(bal1["drift_cp"]) == 0,
		"G5.1: Licensed Royal Distiller passes Gunpowder Proof, pays exact per-gallon Crown Excise & mints promoted $i64 Royal Charter",
		"excise=%d cp charter=0x%s drift=%d cp" % [int(ex_ok["statutory_excise_cp"]), RealmRng.to_hex64(ch_iid).substr(0, 10), int(bal1["drift_cp"])])

	# 2. Negative Control: Concealed Illicit Bothy Still (`licensed_still == false`) raided -> `illicit_still_excise_seizure` (360 cp TrialSim + still smashed!)
	var m1a := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 8800}, ledger)
	var sp1a := sim.submit_command(1, &"distill_run_copper_still", {"malt_batch_id": int(m1a["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": false}, ledger)
	var coin_s1_before := int(sim.get_slot_state(1)["coin_cp"])
	var raid_bothy := sim.submit_command(1, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp1a["spirit_batch_id"]), "audit_mode": "bothy_raid"}, ledger, null, null, null, null, null, tsim)
	var tstat_1 := tsim.get_slot_status(1)
	var has_proc_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("EXCISE GAUGER PROCLAMATION"):
			has_proc_toast = true
	var bal2 := sim.verify_accounting_balance()

	_check((not bool(raid_bothy["ok"])) and String(raid_bothy.get("error", "")) == "illicit_still_excise_seizure" \
			and String(raid_bothy["infraction_reason"]) == "illicit_bothy_unlicensed_still" \
			and bool(raid_bothy["still_smashed"]) and int(raid_bothy["fine_cp"]) == 360 \
			and int(sim.get_slot_state(1)["coin_cp"]) == coin_s1_before - 360 \
			and int(tstat_1["completed_trials"]) >= 1 and int(raid_bothy["trial_crime_id"]) > 0 \
			and has_proc_toast and bool(bal2["ok"]) and int(bal2["drift_cp"]) == 0,
		"G5.2 NegControl: Illicit Highland Bothy Still raided -> illicit_still_excise_seizure (360 cp TrialSim, still smashed, NoticeFeed proclamation)",
		"fine=%d cp smashed=%s verdict=%s drift=%d cp" % [int(raid_bothy["fine_cp"]), str(raid_bothy["still_smashed"]), String(raid_bothy["trial_verdict"]), int(bal2["drift_cp"])])

	# 3. Negative Control: Watered Spirit failing Gunpowder Proof (`watered_spirit_proof_failed`) -> `illicit_still_excise_seizure` (360 cp fine!)
	var m1b := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 25, "peat_cured_in_ricks": true, "peat_intensity_bp": 7000}, ledger)
	var sp1b := sim.submit_command(1, &"distill_run_copper_still", {
		"malt_batch_id": int(m1b["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "watered_spirit",
		"worm_tub_cooled": true, "licensed_still": true, "dilution_bp": 2800,
	}, ledger)
	var raid_water := sim.submit_command(1, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp1b["spirit_batch_id"]), "audit_mode": "gunpowder_proof_test"}, ledger, null, null, null, null, null, tsim)
	var bal3 := sim.verify_accounting_balance()

	_check((not bool(raid_water["ok"])) and String(raid_water.get("error", "")) == "illicit_still_excise_seizure" \
			and bool(raid_water["watered_spirit_proof_failed"]) and String(raid_water["flame_color"]) == "wet_fizzle_dud" \
			and int(raid_water["spirit_proof_bp"]) < DistilleryAquavitaeSim.GUNPOWDER_PROOF_MIN_BP \
			and int(raid_water["fine_cp"]) == 360 and bool(raid_water["still_smashed"]) \
			and bool(bal3["ok"]) and int(bal3["drift_cp"]) == 0,
		"G5.3 NegControl: Watered spirit fails Gunpowder Proof (wet_fizzle_dud) -> illicit_still_excise_seizure (360 cp TrialSim fine & 0 cp drift)",
		"proof=%d bp flame=%s fine=%d cp drift=%d cp" % [
			int(raid_water["spirit_proof_bp"]), String(raid_water["flame_color"]), int(raid_water["fine_cp"]), int(bal3["drift_cp"])])

	# 4. Also mint 10-Yr Usquebaugh & Antiseptic on Slot 0 to confirm ALL 3 promoted $i64 ItemLedger artifacts + 0 cp drift!
	var cask0 := sim.submit_command(0, &"distill_age_oak_cask", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": true}, ledger)
	var anti0 := sim.submit_command(0, &"distill_supply_antiseptic", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "town_id": 0, "botanical_id": "angelica_root"}, ledger)
	var bal4 := sim.verify_accounting_balance()
	var s0_items := ledger.list_items(0)
	var promoted_cnt := 0
	for it: ItemModel in s0_items:
		if it.promoted and it.item_id > RealmRng.MAX_JSON_SAFE_INT:
			promoted_cnt += 1

	_check(bool(cask0["ok"]) and bool(anti0["ok"]) and promoted_cnt == 3 and bool(bal4["ok"]) and int(bal4["drift_cp"]) == 0,
		"G5.4: All 3 promoted $i64 ItemLedger artifacts (10-Yr Usquebaugh Cask, Royal Charter, Medicinal Flagon) minted with exact 0 cp drift",
		"promoted=%d treasury=%d cp vendor=%d cp drift=%d cp" % [
			promoted_cnt, int(bal4["crown_excise_treasury_cp"]), int(bal4["vendor_sink_cp"]), int(bal4["drift_cp"])])

	_digest_parts.append(["g5_excise", RealmRng.to_hex64(ch_iid), int(bal4["crown_excise_treasury_cp"]), int(raid_bothy["fine_cp"]), int(raid_water["spirit_proof_bp"])])


# ===================================================================== Gate G6: Strict 2P Co-op GameSession / PlayerSlots Isolation

func _gate_g6_2p_coop_gamesession_isolation() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession/PlayerSlots Isolation — Slot 0 Royal Master-Distiller vs Slot 1 Illicit Bothy Smuggler (ZERO Bleed!)")
	var ch := _make_live_chronicle(127)
	var gs := GameSession.new(WORLD_SEED + 59, "distillery-2p-coop", true)
	var tsim := _make_trial_sim(WORLD_SEED + 59)
	tsim.notice_feed = gs.notice_feed
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 125, 1440 * 22)
	gs.register_subsystem("item_ledger", ledger)

	var sim := DistilleryAquavitaeSim.new(WORLD_SEED + 59, 1440 * 22, 125)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(gs.notice_feed)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	gs.register_subsystem("distilleries", sim)

	var sl0 := gs.join_slot(95001, 1, 0)
	var sl1 := gs.join_slot(95002, 1, 1)
	var glen_id := int(sim.get_distillery_by_archetype("glen_peat_moss")["distillery_id"])
	var abbey_id := int(sim.get_distillery_by_archetype("abbey_apothecary_stillhouse")["distillery_id"])

	# Slot 0 runs complete lawful Royal Master-Distiller workflow!
	var m0 := sim.submit_command(sl0, &"distill_kiln_peat_malt", {"distillery_id": abbey_id, "barley_bushels": 45, "peat_cured_in_ricks": true, "peat_intensity_bp": 8400}, ledger)
	var sp0 := sim.submit_command(sl0, &"distill_run_copper_still", {"malt_batch_id": int(m0["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": true}, ledger)
	var ck0 := sim.submit_command(sl0, &"distill_age_oak_cask", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": true}, ledger)
	var an0 := sim.submit_command(sl0, &"distill_supply_antiseptic", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "town_id": 0, "botanical_id": "heather_blossom"}, ledger)
	var ex0 := sim.submit_command(sl0, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "audit_mode": "excise_inspection"}, ledger, null, null, null, null, null, tsim)

	# Snapshot Slot 0 BEFORE Slot 1 causes flash-fires, foreshots taint, and Excise Bothy raids!
	var s0_before := sim.get_slot_state(sl0)
	var s0_toasts_before := gs.notice_feed.get_toasts(sl0).size()

	# Slot 1 commits illicit stilling, methanol foreshots, vapor flash fire & excise seizure!
	var m1a := sim.submit_command(sl1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 8000}, ledger)
	var m1b := sim.submit_command(sl1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 30, "peat_cured_in_ricks": true, "peat_intensity_bp": 8000}, ledger)
	var sp1_fire := sim.submit_command(sl1, &"distill_run_copper_still", {"malt_batch_id": int(m1a["malt_batch_id"]), "still_temp_dc": 1260, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": false}, ledger)
	var sp1_ill := sim.submit_command(sl1, &"distill_run_copper_still", {"malt_batch_id": int(m1b["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": false}, ledger)
	var r1 := sim.submit_command(sl1, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp1_ill["spirit_batch_id"]), "audit_mode": "bothy_raid"}, ledger, null, null, null, null, null, tsim)

	var s0_after := sim.get_slot_state(sl0)
	var s1_after := sim.get_slot_state(sl1)
	var t0 := tsim.get_slot_status(sl0)
	var t1 := tsim.get_slot_status(sl1)
	var bal := sim.verify_accounting_balance()

	var zero_bleed := (
		RealmRng.hash_variant(s0_before) == RealmRng.hash_variant(s0_after)
		and gs.notice_feed.get_toasts(sl0).size() == s0_toasts_before
		and int(s0_after["excise_seizures"]) == 0 and int(s0_after["still_flash_fires"]) == 0
		and int(s0_after["fines_paid_cp"]) == 0 and int(t0["completed_trials"]) == 0
		and (not bool(t0["wanted"]))
	)
	var s1_hit := (
		String(sp1_fire.get("error", "")) == "still_vapor_flash_fire"
		and String(r1.get("error", "")) == "illicit_still_excise_seizure"
		and int(s1_after["still_flash_fires"]) == 1 and int(s1_after["excise_seizures"]) == 1
		and int(s1_after["fines_paid_cp"]) == 360 and int(t1["completed_trials"]) >= 1
	)

	_check(sl0 == 0 and sl1 == 1 and bool(ck0["ok"]) and bool(an0["ok"]) and bool(ex0["ok"]) \
			and zero_bleed and s1_hit and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G6.1: Slot 1 vapor flash-fire & Excise Bothy Raid cause ZERO bleed into Slot 0 via GameSession/PlayerSlots (0 cp drift)",
		"s0_coin=%d s0_fines=%d s1_fines=%d s1_smashed=%d drift=%d cp" % [
			int(s0_after["coin_cp"]), int(s0_after["fines_paid_cp"]), int(s1_after["fines_paid_cp"]), int(s1_after["stills_smashed"]), int(bal["drift_cp"])])

	var ck_iid := int(ck0["ledger_item_id"])
	var an_iid := int(an0["ledger_item_id"])
	var ch_iid := int(ex0["charter_ledger_item_id"])
	_check(ledger.get_item(sl0, ck_iid) != null and ledger.get_item(sl0, an_iid) != null and ledger.get_item(sl0, ch_iid) != null \
			and ledger.get_item(sl1, ck_iid) == null and ledger.get_item(sl1, an_iid) == null and ledger.get_item(sl1, ch_iid) == null,
		"G6.2: Slot 0 promoted $i64 Cask, Flagon & Royal Charter strictly isolated from Slot 1 ItemLedger",
		"s0_items=%d s1_items=%d" % [ledger.list_items(sl0).size(), ledger.list_items(sl1).size()])

	_digest_parts.append(["g6_2p_iso", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["coin_cp"])])


# ===================================================================== Gate G7: Lossless $i64 Format-3 .rlmsav Save Round-Trip & Static Hygiene

func _gate_g7_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var sim := DistilleryAquavitaeSim.new(WORLD_SEED + 83, 1440 * 24, 126)
	var ledger := ItemLedger.new(null, WORLD_SEED + 83, 126, 1440 * 24)
	ledger.join_player(0, 96001, "Master Distiller Fiona", "Spey Glen", "clanfolk", 5800)
	ledger.join_player(1, 96002, "Bothy Runner Ian", "Spey Glen", "clanfolk", 2400)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Master Distiller Fiona", 5800, "clanfolk")
	sim.join_slot(1, 96002, "Bothy Runner Ian", 2400, "clanfolk")

	var glen_id := int(sim.get_distillery_by_archetype("glen_peat_moss")["distillery_id"])
	var m0 := sim.submit_command(0, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 44, "peat_cured_in_ricks": true, "peat_intensity_bp": 8800}, ledger)
	var sp0 := sim.submit_command(0, &"distill_run_copper_still", {"malt_batch_id": int(m0["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": true}, ledger)
	var ck0 := sim.submit_command(0, &"distill_age_oak_cask", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "aging_years": 10, "use_sherry_barrique": true}, ledger)
	var an0 := sim.submit_command(0, &"distill_supply_antiseptic", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "town_id": 0, "botanical_id": "bog_myrtle"}, ledger)
	var ex0 := sim.submit_command(0, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp0["spirit_batch_id"]), "audit_mode": "excise_inspection"}, ledger)

	var m1 := sim.submit_command(1, &"distill_kiln_peat_malt", {"distillery_id": glen_id, "barley_bushels": 25, "peat_cured_in_ricks": true, "peat_intensity_bp": 7500}, ledger)
	var sp1 := sim.submit_command(1, &"distill_run_copper_still", {"malt_batch_id": int(m1["malt_batch_id"]), "still_temp_dc": 805, "cut_mode": "hearts_cut", "worm_tub_cooled": true, "licensed_still": false}, ledger)
	sim.submit_command(1, &"distill_excise_gauger_raid", {"spirit_batch_id": int(sp1["spirit_batch_id"]), "audit_mode": "bothy_raid"}, ledger)

	var orig_hash := sim.state_hash()
	var ck_id := int(ck0["cask_lot_id"])
	var ck_iid := int(ck0["ledger_item_id"])
	var an_iid := int(an0["ledger_item_id"])
	var ch_iid := int(ex0["charter_ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := DistilleryAquavitaeSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var bal_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 83 \
			and sim_json.cask_lots.has(ck_id) \
			and bool(bal_rt["ok"]) and int(bal_rt["drift_cp"]) == 0,
		"G7.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "highland_distilleries_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_highland_distilleries_test.rlmsav")
	if tmp_path == "realmgdx_highland_distilleries_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://highland_distilleries_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 83, 126, 1440 * 24)
	var unp := DistilleryAquavitaeSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: DistilleryAquavitaeSim = unp.get("sim", null)
	var ck_rt: ItemModel = restored_ledger.get_item(0, ck_iid)
	var an_rt: ItemModel = restored_ledger.get_item(0, an_iid)
	var ch_rt: ItemModel = restored_ledger.get_item(0, ch_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := DistilleryAquavitaeSim.unpack_format3_envelope(bad_magic)
	var r_bc := DistilleryAquavitaeSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and ck_rt != null and ck_rt.item_id == ck_iid and ck_rt.promoted \
		and an_rt != null and an_rt.item_id == an_iid and an_rt.promoted \
		and ch_rt != null and ch_rt.item_id == ch_iid and ch_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/distilleries/**!
	var files := _list_gd_files("res://livelihoods/distilleries")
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
				hits.append("reserved_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict/save_state across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g7_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(ck_iid),
		RealmRng.to_hex64(an_iid),
		RealmRng.to_hex64(ch_iid),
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
