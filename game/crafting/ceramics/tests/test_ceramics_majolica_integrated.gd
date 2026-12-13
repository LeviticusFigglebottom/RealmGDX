extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Medieval Master Potters,
## Tin-Glazed Majolica Kilns, Encaustic Heraldic Floor-Tiles & Fragile Porcelain Trade
## natively inside `game/crafting/ceramics/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/ceramics/tests/test_ceramics_majolica_integrated.gd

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
	print("=== REALMGDX MEDIEVAL MASTER POTTERS, MAJOLICA KILNS, ENCAUSTIC TILES & PORCELAIN TRADE GATE SUITE ===")

	CeramicsMajolicaSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_clay_drying_guard_and_glazes()
	_gate_g3_mattersim_three_stage_bottle_kiln_and_defects()
	_gate_g4_heraldic_encaustic_tiles_hallmark_and_fragile_cargo()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CERAMICS, MAJOLICA & ENCAUSTIC TILES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Ceramic Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Ceramics CommandOps & 4 Pottery/Kiln Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CeramicsMajolicaSim.CERAMICS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"ceramics_fire_bottle_kiln", {"pottery_id": 1})
	_check(cmds_ok and CeramicsMajolicaSim.CERAMICS_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Ceramics CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [CeramicsMajolicaSim.CERAMICS_COMMANDS.size(), bad_args])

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

	for i in CeramicsKilnVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CeramicsKilnVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := CeramicsKilnVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7400 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CeramicsKilnVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := CeramicsKilnVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7400 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CeramicsKilnVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CeramicsKilnVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-35s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 ceramics/kiln builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := CeramicsKilnVoxelBuilder.plan_for({"assembly_id": &"majolica_glaze_painting_atelier", "seed": 7499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CeramicsKilnVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CeramicsKilnVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var cobalt_id: int = pal.groups[&"glaze_cobalt"][0]
	var straw_id: int = pal.groups[&"packing_straw"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 68, nc_o.z + 92, cobalt_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, cobalt_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[straw_id] as Array)[1] = 0.45
	var cloth_neg := CeramicsKilnVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying packing_straw cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Clay/Kaolin, Drying Guard & Mineral Glazes

func _gate_g2_chronicle_clay_drying_guard_and_glazes() -> void:
	print("\n[Gate G2] Live Chronicle Potteries/Kaolin Quarries, Greenware Drying Guard (Wet -> Steam Blowout) & 4 Mineral Glazes")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var sim := CeramicsMajolicaSim.new(WORLD_SEED, 2880, 115)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)

	var pids := sim.list_pottery_ids()
	var kaolin_pid := 0
	var non_kaolin_pid := 0
	for pid: int in pids:
		var p := sim.get_pottery(pid)
		if bool(p["has_kaolin_quarry"]) and kaolin_pid == 0:
			kaolin_pid = pid
		elif (not bool(p["has_kaolin_quarry"])) and non_kaolin_pid == 0:
			non_kaolin_pid = pid

	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(b_res["ok"]) and pids.size() >= 3 and kaolin_pid != 0 and non_kaolin_pid != 0 and all_rot,
		"G2.1: Live Chronicle bound across potteries, kaolin quarries & ceramic port fairs with 100% RoT realm arms",
		"potteries=%d kaolin=%d fairs=%d realms=%d" % [pids.size(), int(b_res["kaolin_quarry_count"]), int(b_res["merchant_fair_count"]), sim.chronicle_realms.size()])

	sim.join_slot(0, 82001, "Master Potter Lucia", 5000, "imperial")
	sim.join_slot(1, 82002, "Impatient Kiln-Rusher Barnaby", 3500, "hearthfolk")

	# Dig kaolin at quarry province (OK) vs non-kaolin river province (REJECTED!) + drying guard check
	var k_ok := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": kaolin_pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "porcelain_ewer", "batch_count": 20, "dry_hours": 26,
	})
	var k_bad := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": non_kaolin_pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "porcelain_ewer", "batch_count": 10, "dry_hours": 26,
	})
	var wet_b := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": non_kaolin_pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 20, "dry_hours": 0,
	})
	_check(bool(k_ok["ok"]) and int(k_ok["moisture_bp"]) <= 1000 and bool(k_ok["seasoned_safe"]) \
			and (not bool(k_bad["ok"])) and String(k_bad["error"]) == "kaolin_requires_quarry_province" \
			and bool(wet_b["ok"]) and int(wet_b["moisture_bp"]) > 3500 and bool(wet_b["blowout_risk"]),
		"G2.2: Kaolin quarry gating & greenware drying guard (26h bone-dry <= 1000 bp vs 0h wet > 3500 bp)",
		"dry_bp=%d wet_bp=%d non_kaolin_err=%s" % [int(k_ok["moisture_bp"]), int(wet_b["moisture_bp"]), String(k_bad["error"])])

	# Firing wet unseasoned greenware triggers live MatterSim `kiln_steam_blowout`!
	var sb_res := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": non_kaolin_pid, "greenware_batch_id": int(wet_b["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var s1_notices := nf.get_toasts(1).size()
	_check((not bool(sb_res["ok"])) and String(sb_res["error"]) == "kiln_steam_blowout" \
			and int(sb_res["steam_cells"]) > 0 and int(sb_res["destroyed_units"]) >= 16 and s1_notices >= 1,
		"G2.3: Wet unseasoned greenware triggers live C++ MatterSim kiln_steam_blowout (+ NoticeFeed hazard)",
		"steam_cells=%d destroyed=%d/20 notices=%d" % [int(sb_res["steam_cells"]), int(sb_res["destroyed_units"]), s1_notices])

	# Mix all 4 authentic mineral glazes (cobalt_smalt, tin_white, copper_emerald, ochre_gold) with 0 cp drift!
	var all_glazes_ok := true
	for gid: String in CeramicsMajolicaSim.GLAZE_ORDER:
		var gm := sim.submit_command(0, &"ceramics_mix_mineral_glaze", {
			"pottery_id": kaolin_pid, "glaze_id": gid, "doses": 4,
		})
		if not bool(gm["ok"]) or int(gm["total_doses"]) != 4:
			all_glazes_ok = false
	var acct := sim.verify_accounting_balance()
	_check(all_glazes_ok and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.4: All 4 mineral glazes (cobalt_smalt, tin_white, copper_emerald, ochre_gold) mixed cleanly (0 cp drift)",
		"vendor_sink=%d cp drift=%d cp" % [int(acct["vendor_sink_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g2_potteries", pids.size(), int(sb_res["steam_cells"]), sim.state_hash()])


# ===================================================================== Gate G3: Live MatterSim 3-Stage Bottle-Kiln & Defects

func _gate_g3_mattersim_three_stage_bottle_kiln_and_defects() -> void:
	print("\n[Gate G3] Live C++ MatterSim 3-Stage Bottle-Kiln (950°C Bisque / 1090°C Majolica / 1280°C Porcelain) & Negative Controls")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 115, 2880)
	ledger.join_player(0, 82001, "Master Potter Lucia", "Faenza", "imperial", 6000)
	ledger.join_player(1, 82002, "Kiln-Rusher Barnaby", "Faenza", "hearthfolk", 4000)

	var sim := CeramicsMajolicaSim.new(WORLD_SEED + 7, 2880, 115)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var pid := sim.list_pottery_ids()[0]
	sim.join_slot(0, 82001, "Master Potter Lucia", 6000, "imperial")
	sim.join_slot(1, 82002, "Kiln-Rusher Barnaby", 4000, "hearthfolk")

	for gid: String in CeramicsMajolicaSim.GLAZE_ORDER:
		sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": gid, "doses": 5})
		sim.submit_command(1, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": gid, "doses": 3})

	# 1. All 3 Bottle-Kiln Firing Stages with bone-dry greenware + slow_cool_damper -> >= 95% flawless!
	var b_bisq := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 40, "dry_hours": 28,
	})
	var f_bisq := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_bisq["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})

	var b_maj := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 40, "dry_hours": 28,
	})
	var f_maj := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_maj["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt", "copper_emerald", "ochre_gold"],
	})

	var b_porc := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "porcelain_ewer", "batch_count": 40, "dry_hours": 28,
	})
	var f_porc := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_porc["batch_id"]),
		"firing_stage": "vitrified_porcelain", "target_temp_dc": 12800, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["cobalt_smalt"],
	})

	var stages_ok := bool(f_bisq["ok"]) and int(f_bisq["peak_temp_dc"]) >= 9200 and int(f_bisq["intact_pct_bp"]) >= 9500 \
		and bool(f_maj["ok"]) and int(f_maj["peak_temp_dc"]) >= 10500 and int(f_maj["intact_pct_bp"]) >= 9500 \
		and bool(f_porc["ok"]) and int(f_porc["peak_temp_dc"]) >= 12600 and int(f_porc["intact_pct_bp"]) >= 9500
	_check(stages_ok,
		"G3.1: Live C++ MatterSim 3-Stage Bottle-Kiln (950°C Bisque / 1090°C Majolica / 1280°C Porcelain) >= 95% flawless",
		"bisque=%d.%dC(%d%%) majolica=%d.%dC(%d%%) porcelain=%d.%dC(%d%%)" % [
			int(f_bisq["peak_temp_dc"]) / 10, int(f_bisq["peak_temp_dc"]) % 10, int(f_bisq["intact_pct_bp"]) / 100,
			int(f_maj["peak_temp_dc"]) / 10, int(f_maj["peak_temp_dc"]) % 10, int(f_maj["intact_pct_bp"]) / 100,
			int(f_porc["peak_temp_dc"]) / 10, int(f_porc["peak_temp_dc"]) % 10, int(f_porc["intact_pct_bp"]) / 100])

	# 2. Negative Control: Under-firing < 880°C -> crumbly `underfired_soft_ware` rejected by Guild Inspectors!
	var b_cold := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 20, "dry_hours": 28,
	})
	var f_cold := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_cold["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 7800, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	_check((not bool(f_cold["ok"])) and String(f_cold["error"]) == "underfired_soft_ware" \
			and bool(f_cold.get("guild_rejected", false)) and int(f_cold["peak_temp_dc"]) < 8800,
		"G3.2 NegControl: Under-firing < 880°C produces crumbly underfired_soft_ware rejected by Guild Inspectors",
		"peak=%d.%dC err=%s" % [int(f_cold["peak_temp_dc"]) / 10, int(f_cold["peak_temp_dc"]) % 10, String(f_cold["error"])])

	# 3. Negative Control: Opening fiery hot kiln (`hot_unseal`) -> `kiln_dunting_shattered` destroying 80%!
	var b_dunt := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 50, "dry_hours": 28,
	})
	var f_dunt := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_dunt["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "hot_unseal",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	_check((not bool(f_dunt["ok"])) and String(f_dunt["error"]) == "kiln_dunting_shattered" \
			and int(f_dunt["destroyed_units"]) == 40 and int(f_dunt["intact_pct_bp"]) == 2000 \
			and int(f_dunt["thermal_shock_delta_dc"]) >= 4500,
		"G3.3 NegControl: Hot-unsealing fiery kiln triggers MatterSim thermal shock kiln_dunting_shattered (80% destroyed!)",
		"shock=%d.%dC destroyed=%d/50 intact=%d%%" % [
			int(f_dunt["thermal_shock_delta_dc"]) / 10, int(f_dunt["thermal_shock_delta_dc"]) % 10,
			int(f_dunt["destroyed_units"]), int(f_dunt["intact_pct_bp"]) / 100])

	# 4. Negative Control: Wrong clay for porcelain & missing tin_white for Majolica rejected cleanly!
	var b_wrong := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "majolica_urn", "batch_count": 10, "dry_hours": 28,
	})
	var r_nokao := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_wrong["batch_id"]),
		"firing_stage": "vitrified_porcelain", "target_temp_dc": 12800, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var r_notin := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_wrong["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper", "glaze_ids": ["cobalt_smalt"],
	})
	_check((not bool(r_nokao["ok"])) and String(r_nokao["error"]) == "porcelain_requires_kaolin_clay" \
			and (not bool(r_notin["ok"])) and String(r_notin["error"]) == "majolica_requires_tin_white_glaze",
		"G3.4 NegControl: Porcelain rejects non-kaolin clay & Majolica rejects missing tin_white glaze",
		"err1=%s err2=%s" % [String(r_nokao["error"]), String(r_notin["error"])])

	_digest_parts.append(["g3_kiln", int(f_bisq["peak_temp_dc"]), int(f_maj["peak_temp_dc"]), int(f_porc["peak_temp_dc"]), int(f_dunt["destroyed_units"])])


# ===================================================================== Gate G4: Heraldry Encaustic Tiles, Manor Prestige, Guild Hallmark & Fragile Cargo

func _gate_g4_heraldic_encaustic_tiles_hallmark_and_fragile_cargo() -> void:
	print("\n[Gate G4] Promoted $i64 Majolica Urn & Encaustic Tiles (+70 Manor Prestige, Guild Hallmark) + Straw-Barrel vs Loose Cargo Transit")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 116, 4320)
	ledger.join_player(0, 82001, "Master Potter Lucia", "Osafell", "imperial", 6000)
	ledger.join_player(1, 82002, "Shipper Barnaby", "Osafell", "hearthfolk", 6000)

	var manor := ManorEstateSim.new(WORLD_SEED + 19, 4320, 116)
	manor.bind_chronicle(ch)
	manor.join_slot(0, 82001, "Master Potter Lucia", 5000, "imperial")
	var deed := manor.purchase_deed(0, "hilltop_lord_manor", 0)
	var estate_id := int(deed["estate_id"])

	var gsim := CraftGuildSim.new(WORLD_SEED + 19, 4320, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 82001, "Master Potter Lucia", 2000, "imperial")
	var masons_gid := gsim.get_guild_id_by_slug("masons")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": masons_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": masons_gid, "task_id": String((gsim.get_guild(masons_gid)["tasks"] as Array)[ti])
		}, ledger)

	# Live CaravanRouteSim (stormy rough road) & MaritimeShippingSim (stormy ocean waves!)
	var car := CaravanRouteSim.new(WORLD_SEED + 19, 4320)
	car.sync_from_chronicle(ch)
	var car_sids := car.settlements.keys()
	car_sids.sort()
	var car_dest := int(car_sids[1])
	var car_eks := car.road_edges.keys()
	car_eks.sort()
	for ek_v in car_eks:
		var ed: Dictionary = car.road_edges[ek_v]
		car.set_road_conditions(int(ed["from_id"]), int(ed["to_id"]), 35, "storm")

	var wstorm := WeatherClimateSim.new(7422, "coastal_cliffs", 720, true)
	wstorm.set_weather_override("storm", "Autumn", 28, 340, 220, 95, 7800, 110, 0)
	var mar := MaritimeShippingSim.new(WORLD_SEED + 19, 4320)
	mar.sync_from_chronicle(ch)
	mar.sync_weather_from_climate(wstorm)
	var mar_pids := mar.ports.keys()
	mar_pids.sort()
	var mar_dest := int(mar_pids[1])

	var sim := CeramicsMajolicaSim.new(WORLD_SEED + 19, 4320, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_manor_sim(manor)
	sim.attach_guild_sim(gsim)
	sim.attach_caravan_sim(car)
	sim.attach_maritime_sim(mar)
	sim.bind_chronicle(ch)
	var pid := sim.list_pottery_ids()[0]
	sim.join_slot(0, 82001, "Master Potter Lucia", 6000, "imperial")
	sim.join_slot(1, 82002, "Shipper Barnaby", 6000, "hearthfolk")

	for sl in [0, 1]:
		sim.submit_command(sl, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "tin_white", "doses": 4})
		sim.submit_command(sl, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "cobalt_smalt", "doses": 4})

	# 1. Mint promoted $i64 Cobalt-Glazed Heraldic Majolica Urn & Vitrified Kaolin Porcelain Ewer!
	var b_urn := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 60, "dry_hours": 28,
	})
	var f_urn := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_urn["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var b_ewr := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "porcelain_ewer", "batch_count": 60, "dry_hours": 28,
	})
	var f_ewr := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b_ewr["batch_id"]),
		"firing_stage": "vitrified_porcelain", "target_temp_dc": 12800, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["cobalt_smalt"],
	})
	var urn_iid := int(f_urn["ledger_item_id"])
	var ewr_iid := int(f_ewr["ledger_item_id"])
	var urn_obj: ItemModel = ledger.get_item(0, urn_iid)
	var ewr_obj: ItemModel = ledger.get_item(0, ewr_iid)
	_check(urn_obj != null and urn_obj.promoted and urn_iid > (1 << 53) \
			and ewr_obj != null and ewr_obj.promoted and ewr_iid > (1 << 53),
		"G4.1: Promoted $i64 Cobalt Heraldic Majolica Urn & Vitrified Porcelain Ewer minted in ItemLedger",
		"urn=0x%s ewer=0x%s" % [RealmRng.to_hex64(urn_iid).substr(0, 12), RealmRng.to_hex64(ewr_iid).substr(0, 12)])

	# 2. Press & Fire Inlaid Encaustic Heraldic Cathedral Floor-Tiles + Install in ManorEstateSim (>= +70 Prestige!)
	var ts_res := sim.submit_command(0, &"ceramics_press_encaustic_tiles", {
		"pottery_id": pid, "realm_index": 0, "tile_count": 64, "target_temp_dc": 9600, "cooling_mode": "slow_cool_damper",
		"manor_estate_id": estate_id, "rack_slot": "great_hall_encaustic_pavement",
	})
	var m_inst: Dictionary = ts_res["manor_install"]
	_check(bool(ts_res["ok"]) and bool(ts_res["rule_of_tincture_ok"]) and bool(ts_res["promoted"]) \
			and bool(m_inst.get("ok", false)) and int(m_inst.get("prestige_bonus", 0)) >= 70,
		"G4.2: Inlaid Encaustic Heraldic Floor-Tiles (100% RoT) installed in ManorEstateSim (>= +70 prestige!)",
		"blazon=%s prestige=+%d" % [String(ts_res["blazon"]), int(m_inst.get("prestige_bonus", 0))])

	# 3. Live CraftGuildSim Masterwork Hallmarking of Cobalt Majolica Urn!
	var hm_res := sim.submit_ceramics_guild_hallmark(0, pid, urn_iid, gsim, ledger, masons_gid)
	_check(bool(hm_res["ok"]) and int(hm_res["hallmark_id"]) != 0 and String(hm_res["hallmark_stamp"]) != "",
		"G4.3: Live CraftGuildSim Masterwork Hallmark stamped on Cobalt Majolica Urn",
		"stamp=%s score=%d bp" % [String(hm_res["hallmark_stamp"]), int(hm_res["trial_score_bp"])])

	# 4. Fragile Cargo Packing: Straw-Packed Oak Barrels across BOTH stormy CaravanRouteSim & stormy MaritimeShippingSim (>= 96% intact!)
	var sh_car := sim.submit_command(0, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "caravan", "packing_mode": "straw_packed_barrels",
		"lot_id": int(f_urn["lot_id"]), "units": 40, "dest_id": car_dest,
	})
	var sh_mar := sim.submit_command(0, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "maritime", "packing_mode": "straw_packed_barrels",
		"lot_id": int(f_ewr["lot_id"]), "units": 40, "dest_id": mar_dest,
	})
	_check(bool(sh_car["ok"]) and bool(sh_car["bridge_verified"]) and int(sh_car["intact_pct_bp"]) >= 9600 and (not bool(sh_car["fragile_cargo_shattered"])) \
			and bool(sh_mar["ok"]) and bool(sh_mar["bridge_verified"]) and int(sh_mar["intact_pct_bp"]) >= 9600 and (not bool(sh_mar["fragile_cargo_shattered"])),
		"G4.4: Straw-Packed Oak Barrels survive rough Caravan & stormy Maritime voyages >= 96% intact!",
		"caravan=%d.%02d%%(%d cp) maritime=%d.%02d%%(%d cp)" % [
			int(sh_car["intact_pct_bp"]) / 100, int(sh_car["intact_pct_bp"]) % 100, int(sh_car["net_payout_cp"]),
			int(sh_mar["intact_pct_bp"]) / 100, int(sh_mar["intact_pct_bp"]) % 100, int(sh_mar["net_payout_cp"])])

	# 5. Negative Control: Loose Uncrated Pottery suffers >= 65% breakage (`fragile_cargo_shattered`) + 0 cp accounting drift!
	var b1_urn := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "stoneware_clay", "vessel_kind": "majolica_urn", "batch_count": 50, "dry_hours": 28,
	})
	var f1_urn := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b1_urn["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var sh_loose := sim.submit_command(1, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "maritime", "packing_mode": "uncrated_loose",
		"lot_id": int(f1_urn["lot_id"]), "units": 40, "dest_id": mar_dest,
	})
	var acct := sim.verify_accounting_balance()
	_check(bool(sh_loose["ok"]) and bool(sh_loose["fragile_cargo_shattered"]) \
			and int(sh_loose["breakage_pct_bp"]) >= 6500 and int(sh_loose["intact_pct_bp"]) <= 3500 \
			and int(sh_mar["net_payout_cp"]) > int(sh_loose["net_payout_cp"]) * 2 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.5 NegControl: Loose uncrated pottery suffers >= 65% breakage (fragile_cargo_shattered) + 0 cp drift!",
		"broken=%d/40(%d%%) straw_net=%d cp vs loose_net=%d cp drift=%d cp" % [
			int(sh_loose["units_broken"]), int(sh_loose["breakage_pct_bp"]) / 100,
			int(sh_mar["net_payout_cp"]), int(sh_loose["net_payout_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g4_trade", int(m_inst["prestige_bonus"]), int(sh_car["intact_pct_bp"]), int(sh_mar["intact_pct_bp"]), int(sh_loose["breakage_pct_bp"]), sim.state_hash()])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Majolica Potter vs Slot 1 Shattered Kiln-Rusher — Zero Bleed)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 117, 5760)
	ledger.join_player(0, 82101, "Slot0 Master Potter", "Faenza", "imperial", 6000)
	ledger.join_player(1, 82102, "Slot1 Kiln-Rusher", "Faenza", "hearthfolk", 6000)

	var sim := CeramicsMajolicaSim.new(WORLD_SEED + 31, 5760, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var pid := sim.list_pottery_ids()[0]
	sim.join_slot(0, 82101, "Slot0 Master Potter", 6000, "imperial")
	sim.join_slot(1, 82102, "Slot1 Kiln-Rusher", 6000, "hearthfolk")

	# Slot 0: Master potter executes full clean workflow
	sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "tin_white", "doses": 4})
	sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "cobalt_smalt", "doses": 4})
	var s0_b := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "majolica_urn", "batch_count": 40, "dry_hours": 28,
	})
	var s0_f := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(s0_b["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var s0_ts := sim.submit_command(0, &"ceramics_press_encaustic_tiles", {
		"pottery_id": pid, "realm_index": 0, "tile_count": 48, "target_temp_dc": 9600, "cooling_mode": "slow_cool_damper",
	})
	var s0_sh := sim.submit_command(0, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "maritime", "packing_mode": "straw_packed_barrels",
		"lot_id": int(s0_f["lot_id"]), "units": 30, "dest_id": 2,
	})
	var s0_pre := sim.get_slot_state(0)

	# Slot 1: Suffers steam blowout, hot-unseal dunting & loose cargo shatter!
	var s1_wet := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 20, "dry_hours": 0,
	})
	sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(s1_wet["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var s1_dry := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 30, "dry_hours": 28,
	})
	sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(s1_dry["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "hot_unseal", "glaze_ids": [],
	})
	var s1_okb := sim.submit_command(1, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 30, "dry_hours": 28,
	})
	var s1_okf := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(s1_okb["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	sim.submit_command(1, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "caravan", "packing_mode": "uncrated_loose",
		"lot_id": int(s1_okf["lot_id"]), "units": 20, "dest_id": 2,
	})

	var s0_post := sim.get_slot_state(0)
	var s1_post := sim.get_slot_state(1)
	var zero_bleed := int(s0_post["coin_cp"]) == int(s0_pre["coin_cp"]) \
		and int(s0_post["steam_blowouts"]) == 0 and int(s0_post["dunting_shatters"]) == 0 \
		and int(s0_post["cargo_shatter_incidents"]) == 0 and int(s0_post["flawless_firings"]) == 1 \
		and int(s1_post["steam_blowouts"]) == 1 and int(s1_post["dunting_shatters"]) == 1 \
		and int(s1_post["cargo_shatter_incidents"]) == 1 and bool(s0_sh["ok"])
	_check(zero_bleed,
		"G5.1: Slot 1 blowouts, dunting shatters & loose cargo breakage cause ZERO bleed into Slot 0!",
		"s0_coin=%d(unchanged) s0_defects=0 s1_blowout=%d s1_dunt=%d s1_shatter=%d" % [
			int(s0_post["coin_cp"]), int(s1_post["steam_blowouts"]), int(s1_post["dunting_shatters"]), int(s1_post["cargo_shatter_incidents"])])

	# Cross-slot ownership hijack attempts MUST fail cleanly!
	var s0_b2 := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "river_terracotta", "vessel_kind": "earthenware_jug", "batch_count": 10, "dry_hours": 28,
	})
	var steal_batch := sim.submit_command(1, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(s0_b2["batch_id"]),
		"firing_stage": "earthenware_bisque", "target_temp_dc": 9500, "cooling_mode": "slow_cool_damper", "glaze_ids": [],
	})
	var steal_lot := sim.submit_command(1, &"ceramics_ship_fragile_cargo", {
		"pottery_id": pid, "transport_mode": "caravan", "packing_mode": "straw_packed_barrels",
		"lot_id": int(s0_f["lot_id"]), "units": 5, "dest_id": 2,
	})
	var steal_tile := sim.install_encaustic_tiles_in_manor(1, int(s0_ts["tileset_id"]), 999999)
	var acct := sim.verify_accounting_balance()
	_check((not bool(steal_batch["ok"])) and String(steal_batch["error"]) == "batch_not_owned_by_slot" \
			and (not bool(steal_lot["ok"])) and String(steal_lot["error"]) == "lot_not_owned_by_slot" \
			and (not bool(steal_tile["ok"])) and String(steal_tile["error"]) == "tileset_not_owned_by_slot" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Cross-slot hijack attempts rejected cleanly & 2P accounting exact (0 cp drift)",
		"batch=%s lot=%s tile=%s drift=%d cp" % [
			String(steal_batch["error"]), String(steal_lot["error"]), String(steal_tile["error"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_2p", int(s0_post["coin_cp"]), int(s1_post["coin_cp"]), sim.state_hash()])


# ===================================================================== Gate G6: Format-3 .rlmsav Lossless $i64 & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var ledger := ItemLedger.new(null, WORLD_SEED + 63, 118, 8640)
	ledger.join_player(0, 82201, "Master Potter Lucia", "Faenza", "imperial", 6000)

	var sim := CeramicsMajolicaSim.new(WORLD_SEED + 63, 8640, 118)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var pid := sim.list_pottery_ids()[0]
	sim.join_slot(0, 82201, "Master Potter Lucia", 6000, "imperial")

	sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "tin_white", "doses": 3})
	sim.submit_command(0, &"ceramics_mix_mineral_glaze", {"pottery_id": pid, "glaze_id": "cobalt_smalt", "doses": 3})
	var b0 := sim.submit_command(0, &"ceramics_dig_and_throw_greenware", {
		"pottery_id": pid, "clay_kind": "kaolin_china_clay", "vessel_kind": "majolica_urn", "batch_count": 30, "dry_hours": 28,
	})
	var f0 := sim.submit_command(0, &"ceramics_fire_bottle_kiln", {
		"pottery_id": pid, "greenware_batch_id": int(b0["batch_id"]),
		"firing_stage": "tin_glazed_majolica", "target_temp_dc": 10900, "cooling_mode": "slow_cool_damper",
		"glaze_ids": ["tin_white", "cobalt_smalt"],
	})
	var ts0 := sim.submit_command(0, &"ceramics_press_encaustic_tiles", {
		"pottery_id": pid, "realm_index": 0, "tile_count": 48, "target_temp_dc": 9600, "cooling_mode": "slow_cool_damper",
	})
	var urn_iid := int(f0["ledger_item_id"])
	var tile_iid := int(ts0["ledger_item_id"])
	var ts_id := int(ts0["tileset_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := CeramicsMajolicaSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 63 \
			and sim_json.encaustic_sets.has(ts_id) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "ceramics_majolica_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_ceramics_majolica_test.rlmsav")
	if tmp_path == "realmgdx_ceramics_majolica_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://ceramics_majolica_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 63, 118, 8640)
	var unp := CeramicsMajolicaSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CeramicsMajolicaSim = unp.get("sim", null)
	var urn_rt: ItemModel = restored_ledger.get_item(0, urn_iid)
	var tile_rt: ItemModel = restored_ledger.get_item(0, tile_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CeramicsMajolicaSim.unpack_format3_envelope(bad_magic)
	var r_bc := CeramicsMajolicaSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and urn_rt != null and urn_rt.item_id == urn_iid and urn_rt.promoted \
		and tile_rt != null and tile_rt.item_id == tile_iid and tile_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/ceramics/**!
	var files := _list_gd_files("res://crafting/ceramics")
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

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(urn_iid),
		RealmRng.to_hex64(tile_iid),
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
