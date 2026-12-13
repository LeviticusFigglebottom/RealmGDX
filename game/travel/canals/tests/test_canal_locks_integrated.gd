extends SceneTree
## Integrated Headless 33-Gate Suite for Medieval Pound-Lock Canals, Stone Miter Sluice-Gates,
## Towpath Cargo Barges, Navigable Aqueducts & Inland Staple-Port Tolls (`game/travel/canals/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 CANAL_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://travel/canals/tests/test_canal_locks_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8401840184018401  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX MEDIEVAL POUND-LOCK CANALS, MITER GATES, AQUEDUCTS & STAPLE-PORT TOLLS GATE SUITE ===")

	CanalLocksSim.ensure_commands_registered()

	_gate_g1_commands_and_16_canal_dioramas()
	_gate_g2_chronicle_and_live_mattersim_pound_lock_physics()
	_gate_g3_live_weather_and_mattersim_winter_ice_pack_icebreaker()
	_gate_g4_bulk_freight_cathedral_mining_wheelwright_benchmark()
	_gate_g5_summit_feeder_drought_and_hydropower_mills_water_rights()
	_gate_g6_staple_port_patents_robber_chain_boom_and_smuggling_law()
	_gate_g7_2p_coop_isolation_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("CANAL_DIGEST=%s" % digest)
	print("=== CANAL GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 114) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if not ok:
		ok = bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {}))
	if ok:
		ch.call(&"run_years", 2)
	else:
		print("  [ERROR] Chronicle.create_with failed for seed=%d" % seed_val)
	return ch


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Canal Dioramas

func _gate_g1_commands_and_16_canal_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (GameSession/CommandBus) & 4 Canal Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CanalLocksSim.CANAL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"canal_operate_pound_lock", {"corridor_id": 123})
	var bad_type := CommandOps.check_args(&"canal_break_winter_ice", {"corridor_id": "not_int", "use_icebreaker_barge": true})

	# Verify live GameSession + PlayerSlots + CommandBus dispatch directly into CanalLocksSim!
	var session := GameSession.new(WORLD_SEED, "canal-bus-test", true)
	var s0_idx := session.slots.join(91001, 0, 0)
	var sim_bus := CanalLocksSim.new(WORLD_SEED, 1440 * 10, 114)
	sim_bus.join_slot(s0_idx, 91001, "Warden_Bus", 3500)
	var bus_ok_cnt := [0]
	session.bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_ok_cnt[0] = int(bus_ok_cnt[0]) + 1
	var cid := sim_bus.list_corridor_ids()[0]
	var cmd := GameCommand.make(91001, &"canal_audit_chain_boom", {
		"corridor_id": cid, "action": "inspect_free_navigation"
	}, s0_idx, 1)
	var sub_err := session.bus.submit(cmd)
	var flushed := session.bus.flush()

	_check(cmds_ok and CanalLocksSim.CANAL_COMMANDS.size() == 5 and bad_args != "" and bad_type != "" \
			and sub_err == "" and flushed == 1 and int(bus_ok_cnt[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, schema/type enforced & routed live via GameSession/CommandBus",
		"ops=%d flushed=%d bad_arg='%s'" % [CanalLocksSim.CANAL_COMMANDS.size(), flushed, bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_all_ok := true
	var north_hashes := {}

	for i in CanalVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = CanalVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := CanalVoxelBuilder.plan_for({"diorama_id": did, "seed": 8400 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CanalVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CanalVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness"]) < 0.85 \
					or absf(float(pa["cloth_metallic"])) > 0.0001:
				cloth_all_ok = false
			var h_val := HeraldryGenerator.validate_arms(res["arms"] as Dictionary)
			if not bool(h_val["rule_of_tincture_ok"]):
				heraldry_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			if fac == Vector3i(0, 0, 1):
				north_hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical SHA-256
		var p_a := CanalVoxelBuilder.plan_for({"diorama_id": did, "seed": 8400 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], CanalVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CanalVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CanalVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CanalVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 canal builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# 3 Negative Controls: injected floating voxel, lot overflow & swaying heraldry banner MUST be caught!
	var nc_p := CanalVoxelBuilder.plan_for({"diorama_id": &"inland_staple_port_crane_and_tollhouse", "seed": 8499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CanalVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CanalVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 72, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var banner_id := int((bad_pal.groups[&"her_azure"] as Array)[0])
	(bad_entries[banner_id] as Array)[1] = 0.55
	var cloth_neg := CanalVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying canal heraldry banner caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Live MatterSim Pound-Lock Equalization

func _gate_g2_chronicle_and_live_mattersim_pound_lock_physics() -> void:
	print("\n[Gate G2] Live Chronicle River-Valley Corridors & Live C++ MatterSim Stepped Pound-Lock Equalization vs Hydrostatic Jam")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 2, "temperate_meadow", 1440 * 10)
	wth.set_weather_override("clear", "Spring", 11, 60, 180, 155, 0, 800)

	var sim := CanalLocksSim.new(WORLD_SEED + 2, 1440 * 10, 114)
	sim.attach_weather_sim(wth)
	sim.attach_notice_feed(nf)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.join_slot(0, 92001, "Lockmaster Aldwin", 3500)

	var rids := sim.list_realm_ids()
	var rot_ok := true
	for rid: int in rids:
		var rdict := sim.get_realm(rid)
		if not bool(HeraldryGenerator.validate_arms(rdict["arms"] as Dictionary).get("rule_of_tincture_ok", false)):
			rot_ok = false

	_check(bool(sync_r["ok"]) and sim.chronicle_bound and sim.list_corridor_ids().size() == 3 and rot_ok,
		"G2.1: Live C++ Chronicle anchors 3 river-valley canal corridors with 100% RoT Canal Warden heraldry",
		"corridors=%d valleys=%d rot=%s" % [sim.list_corridor_ids().size(), int(sync_r["valley_count"]), str(rot_ok)])

	var cid := sim.get_corridor_id_by_slug("ashlar_cathedral_reach")

	# G2.2 NegControl: Forcing miter gates with 450 cm unbalanced head (> 30 cm) -> `lock_gate_hydrostatic_jam`!
	var jam_r := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid, "action": "force_miter_unbalanced", "paired_lock_transit": false
	})
	var jam_probe: Dictionary = jam_r.get("matter_probe", {})
	_check((not bool(jam_r["ok"])) and String(jam_r["error"]) == "lock_gate_hydrostatic_jam" \
			and bool(jam_r["lock_gate_hydrostatic_jam"]) and (not bool(jam_r["lock_transit_success"])) \
			and int(jam_r["head_diff_cm"]) == 450 and int(jam_r["head_diff_cm"]) > CanalLocksSim.MAX_SAFE_GATE_HEAD_DIFF_CM \
			and int(jam_r["chamber_water_cm"]) == 120 and not nf.get_toasts(0).is_empty(),
		"G2.2 NegControl: Unbalanced miter gate force (450 cm > 30 cm head) triggers live MatterSim `lock_gate_hydrostatic_jam`",
		"head_diff=%d cm load=%d.%02d kN chamber=%d cm" % [
			int(jam_r["head_diff_cm"]), int(jam_probe["hydrostatic_load_kn_bp"]) / 100,
			int(jam_probe["hydrostatic_load_kn_bp"]) % 100, int(jam_r["chamber_water_cm"])])

	# G2.3: Proper Sluice-Paddle Equalization (`120 -> 570 cm`, +450 cm = 4.5 m stepped lift) -> `lock_transit_success = true`!
	var up_r := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid, "action": "transit_up_equalized", "paired_lock_transit": false
	})
	var up_probe: Dictionary = up_r.get("matter_probe", {})
	_check(bool(up_r["ok"]) and bool(up_r["lock_transit_success"]) and (not bool(up_r["lock_gate_hydrostatic_jam"])) \
			and int(up_r["chamber_before_cm"]) == 120 and int(up_r["chamber_water_cm"]) == 570 \
			and int(up_r["lift_cm"]) == 450 and int(up_r["head_diff_cm"]) <= CanalLocksSim.MAX_SAFE_GATE_HEAD_DIFF_CM \
			and int(up_probe["final_chamber_water_cells"]) > int(up_probe["initial_chamber_water_cells"]),
		"G2.3: Upper sluice-paddle equalization fills live MatterSim lock chamber (120 -> 570 cm, +4.5m lift) cleanly!",
		"cells=%d->%d head_diff=%d cm" % [
			int(up_probe["initial_chamber_water_cells"]), int(up_probe["final_chamber_water_cells"]), int(up_r["head_diff_cm"])])

	# G2.4: Descending equalized lock transit (`570 -> 120 cm`)!
	var dn_r := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid, "action": "transit_down_equalized", "paired_lock_transit": true
	})
	_check(bool(dn_r["ok"]) and bool(dn_r["lock_transit_success"]) and int(dn_r["chamber_water_cm"]) == 120 \
			and sim.verify_accounting_balance()["ok"],
		"G2.4: Descending pound-lock equalization (570 -> 120 cm) succeeds with exact 0 cp drift",
		"chamber=%d cm drift=%d cp" % [int(dn_r["chamber_water_cm"]), int(sim.verify_accounting_balance()["drift_cp"])])

	# G2.5: Direct live C++ MatterSim pound-lock probe bit-determinism check!
	var p1 := CanalLocksSim.run_pound_lock_matter_probe("transit_up_equalized", 120, 570)
	var p2 := CanalLocksSim.run_pound_lock_matter_probe("transit_up_equalized", 120, 570)
	_check(bool(p1["ok"]) and RealmRng.canonical_json(p1) == RealmRng.canonical_json(p2),
		"G2.5: Live C++ MatterSim pound-lock equalization probe is 100% bit-deterministic across repeated runs",
		"curve_pts=%d final=%d cm" % [(p1["water_level_curve_cm"] as Array).size(), int(p1["final_chamber_cm"])])

	_digest_parts.append(["g2_pound_lock", sim.state_hash(), int(up_probe["final_chamber_water_cells"]), int(jam_r["head_diff_cm"])])


# ===================================================================== Gate G3: Live WeatherClimateSim + MatterSim Winter Ice-Pack & Icebreaker

func _gate_g3_live_weather_and_mattersim_winter_ice_pack_icebreaker() -> void:
	print("\n[Gate G3] Live WeatherClimateSim + C++ MatterSim Winter Ice-Pack Freeze-In (<-4°C) vs Iron-Shod Icebreaker Barge")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 3, "temperate_meadow", 1440 * 300)
	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 114, 1440 * 300)
	ledger.join_player(0, 93001, "Captain Frostprow", "Highminster Reach", "imperial", 3500)

	var sim := CanalLocksSim.new(WORLD_SEED + 3, 1440 * 300, 114)
	sim.attach_weather_sim(wth)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 93001, "Captain Frostprow", 3500)

	var cid := sim.get_corridor_id_by_slug("ironworks_aqueduct_reach")

	# Set live WeatherClimateSim to sub-zero deep winter (-7.5°C / -75 dc < -4.0°C)!
	wth.set_weather_override("snow", "Winter", 7, 95, 20, -75, 4200, 140)

	# G3.1 NegControl: Standard wooden barge freezes fast -> `canal_frozen_icebound = true`, `0` cargo transit!
	var ice_blk := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid, "cargo_kind": "iron_ore", "tons_requested": 40, "paired_lock_transit": false
	})
	var blk_probe: Dictionary = ice_blk.get("matter_probe", {})
	_check((not bool(ice_blk["ok"])) and String(ice_blk["error"]) == "canal_frozen_icebound" \
			and bool(ice_blk["canal_frozen_icebound"]) and (not bool(ice_blk["icebreaker_cleared"])) \
			and int(ice_blk["tons_delivered"]) == 0 and int(blk_probe.get("ice_cells_formed", 0)) > 0,
		"G3.1 NegControl: Sub-zero winter (-7.5°C < -4°C) freezes live MatterSim canal (`canal_frozen_icebound`, 0 tons moved!)",
		"temp=%.1f°C ice_cells=%d thickness=%d mm" % [
			float(int(ice_blk["ambient_temp_dc"])) / 10.0, int(blk_probe["ice_cells_formed"]), int(ice_blk["ice_thickness_mm"])])

	# G3.2 NegControl: Attempting winter break WITHOUT iron-shod icebreaker remains icebound!
	var no_ib := sim.submit_command(0, &"canal_break_winter_ice", {
		"corridor_id": cid, "use_icebreaker_barge": false
	})
	_check((not bool(no_ib["ok"])) and String(no_ib["error"]) == "canal_frozen_icebound" \
			and bool(no_ib["canal_frozen_icebound"]) and (not bool(no_ib["icebreaker_cleared"])),
		"G3.2 NegControl: Wooden hull without Iron-Shod Icebreaker fails to clear frozen canal (`canal_frozen_icebound`)",
		"ice_cells=%d" % int(no_ib["ice_cells_formed"]))

	# G3.3: Dispatching Iron-Shod Icebreaker Barge smashes MatterSim ice lane, mints $i64 Deed & unlocks 40t winter transit!
	var ib_ok := sim.submit_command(0, &"canal_break_winter_ice", {
		"corridor_id": cid, "use_icebreaker_barge": true
	})
	var winter_fr := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid, "cargo_kind": "iron_ore", "tons_requested": 40, "paired_lock_transit": true
	})
	var ib_item := ledger.get_item(0, int(ib_ok["deed_item_id"]))
	_check(bool(ib_ok["ok"]) and bool(ib_ok["icebreaker_cleared"]) and (not bool(ib_ok["canal_frozen_icebound"])) \
			and int(ib_ok["ice_cells_cleared"]) > 0 and int(ib_ok["open_channel_water_cells"]) >= 24 \
			and ib_item != null and ib_item.promoted and ib_item.display_name == "Iron-Shod Icebreaker Barge Deed" \
			and int(ib_ok["deed_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and bool(winter_fr["ok"]) and int(winter_fr["tons_delivered"]) == 40,
		"G3.3: Iron-Shod Icebreaker Barge clears live MatterSim ice lane, mints $i64 Deed & unlocks 40t winter transit!",
		"cleared=%d ice_cells open_water=%d winter_tons=%d" % [
			int(ib_ok["ice_cells_cleared"]), int(ib_ok["open_channel_water_cells"]), int(winter_fr["tons_delivered"])])

	# G3.4: Direct MatterSim winter ice probe repeatability check
	var ip1 := CanalLocksSim.run_winter_ice_matter_probe(-75, true)
	var ip2 := CanalLocksSim.run_winter_ice_matter_probe(-75, true)
	_check(bool(ip1["ok"]) and RealmRng.canonical_json(ip1) == RealmRng.canonical_json(ip2),
		"G3.4: Live C++ MatterSim winter ice-pack & icebreaker probe is 100% bit-deterministic",
		"formed=%d cleared=%d open=%d" % [int(ip1["ice_cells_formed"]), int(ip1["ice_cells_cleared"]), int(ip1["open_channel_water_cells"])])

	_digest_parts.append(["g3_winter_ice", sim.state_hash(), int(ib_ok["ice_cells_cleared"]), int(winter_fr["tons_delivered"])])


# ===================================================================== Gate G4: Bulk Freight Breakthrough (Cathedral + Mining + Wheelwright)

func _gate_g4_bulk_freight_cathedral_mining_wheelwright_benchmark() -> void:
	print("\n[Gate G4] Bulk Freight Breakthrough — CathedralMegaprojectSim + MiningFoundrySim + WheelwrightCarriageSim (-70% Cost, 8x Load/Horse)")
	var ch := _make_live_chronicle(114)
	var wth := WeatherClimateSim.new(WORLD_SEED + 4, "temperate_meadow", 1440 * 40)
	wth.set_weather_override("clear", "Spring", 12, 55, 210, 165, 0, 800)

	# Boot live CathedralMegaprojectSim, MiningFoundrySim & WheelwrightCarriageSim!
	var cath := CathedralMegaprojectSim.new(WORLD_SEED + 4, 1440 * 40, 114)
	cath.sync_from_chronicle(ch)
	cath.register_slot(0, "Master Mason Barge", "imperial", 4000, 94001)
	var cath_id := cath.list_cathedral_ids()[0]
	cath.submit_command(0, &"cathedral_charter_project", {"cathedral_id": cath_id, "action": "charter_lodge"})
	var pre_ashlar := int(cath.get_cathedral(cath_id)["ashlar_stock"])

	var mine := MiningFoundrySim.new(WORLD_SEED + 4, 1440 * 40, 114)
	mine.bind_chronicle(ch)
	mine.join_slot(0, 94001, "Master Miner Barge", 4000)
	var stake_r := mine.prospect_and_stake(0, 0, "shallow_drift", "hematite_iron")
	var claim_id := int(stake_r["claim_id"])
	mine.shore_and_equip(0, claim_id, 6, true, true, false)
	mine.excavate_shift(0, claim_id, 45, wth, false)
	var pre_ore := int((mine.get_slot_state(0)["raw_ore_stock"] as Dictionary).get("hematite_iron", 0))

	var wheel := WheelwrightCarriageSim.new(WORLD_SEED + 4, 1440 * 40, 114)
	wheel.bind_chronicle(ch)

	var sim := CanalLocksSim.new(WORLD_SEED + 4, 1440 * 40, 114)
	sim.attach_weather_sim(wth)
	sim.attach_cathedral_sim(cath)
	sim.attach_mining_sim(mine)
	sim.attach_wheelwright_sim(wheel)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 94001, "Master Bargeman", 4000)

	var cid_ash := sim.get_corridor_id_by_slug("ashlar_cathedral_reach")
	var cid_ore := sim.get_corridor_id_by_slug("ironworks_aqueduct_reach")

	# G4.1: 40-ton single-horse ashlar limestone barge -> delivers +80 dressed blocks directly into CathedralMegaprojectSim!
	var fr_ash := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid_ash, "cargo_kind": "ashlar_limestone", "tons_requested": 40, "paired_lock_transit": true
	})
	var post_ashlar := int(cath.get_cathedral(cath_id)["ashlar_stock"])
	_check(bool(fr_ash["ok"]) and bool(fr_ash["cathedral_coupled"]) and int(fr_ash["cathedral_blocks_delivered"]) == 80 \
			and post_ashlar == pre_ashlar + 80,
		"G4.1: 40-ton towpath ashlar barge couples live with CathedralMegaprojectSim (+80 dressed limestone blocks delivered!)",
		"cathedral_ashlar=%d->%d" % [pre_ashlar, post_ashlar])

	# G4.2: 40-ton single-horse iron ore barge -> hauls excavated hematite ore directly out of MiningFoundrySim!
	var fr_ore := sim.submit_command(0, &"canal_dispatch_barge_freight", {
		"corridor_id": cid_ore, "cargo_kind": "iron_ore", "tons_requested": 40, "paired_lock_transit": true
	})
	var post_ore := int((mine.get_slot_state(0)["raw_ore_stock"] as Dictionary).get("hematite_iron", 0))
	_check(bool(fr_ore["ok"]) and bool(fr_ore["mining_coupled"]) and int(fr_ore["ore_tons_hauled_from_mine"]) == 40 \
			and post_ore == pre_ore - 40,
		"G4.2: 40-ton towpath ore barge couples live with MiningFoundrySim (40t hematite ore hauled from mine!)",
		"mine_ore=%d->%d tons" % [pre_ore, post_ore])

	# G4.3: Live WheelwrightCarriageSim overland freight wagon benchmark -> exact 8x load/horse & -70% cost savings!
	_check(bool(fr_ash["wheelwright_coupled"]) and int(fr_ash["barge_horses"]) == 1 and int(fr_ash["wagon_horses"]) == 8 \
			and int(fr_ash["mass_ratio_x"]) == 8 and int(fr_ash["cost_savings_bp"]) == 7000 \
			and int(fr_ash["canal_cost_cp"]) == 120 and int(fr_ash["overland_cost_cp"]) == 400 \
			and int(fr_ash["savings_cp"]) == 280 and int(fr_ash["overland_wagons_needed"]) >= 12,
		"G4.3: Live WheelwrightCarriageSim benchmark proves 8x mass per horse (1 vs 8 horses) & -70% freight cost (120 vs 400 cp)!",
		"ratio=%dx savings=%d bp (%d cp saved; %d overland wains replaced)" % [
			int(fr_ash["mass_ratio_x"]), int(fr_ash["cost_savings_bp"]), int(fr_ash["savings_cp"]), int(fr_ash["overland_wagons_needed"])])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G4.4: Bulk freight economy maintains exact 0 cp conservation drift",
		"drift=%d cp total_saved=%d cp" % [int(bal["drift_cp"]), int(bal["total_freight_saved_cp"])])

	_digest_parts.append(["g4_bulk_freight", sim.state_hash(), post_ashlar, post_ore, int(fr_ash["cost_savings_bp"])])


# ===================================================================== Gate G5: Summit Feeder Reservoir & HydropowerMillsSim Drought Water-Rights

func _gate_g5_summit_feeder_drought_and_hydropower_mills_water_rights() -> void:
	print("\n[Gate G5] Summit Feeder Reservoir Conservation & Downstream HydropowerMillsSim Water-Rights During Summer Drought")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 5, "temperate_meadow", 1440 * 140)
	wth.set_weather_override("heatwave", "Summer", 15, 45, 190, 365, 0, 580)

	# Boot live HydropowerMillsSim with a downstream Overshot Stone Gristmill sharing the valley river!
	var mills := HydropowerMillsSim.new(WORLD_SEED + 5, 1440 * 140, 114)
	mills.attach_notice_feed(nf)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 95001, "Valley Millwright", 3500)
	var mill_r := mills.construct_facility(0, 0, "gristmill", 12, "Millbrook Overshot Gristmill")
	var mill_fid := int(mill_r["facility_id"])

	var sim := CanalLocksSim.new(WORLD_SEED + 5, 1440 * 140, 114)
	sim.attach_weather_sim(wth)
	sim.attach_mills_sim(mills)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 95001, "Lock Conservationist", 3500)

	var cid := sim.get_corridor_id_by_slug("ashlar_cathedral_reach")

	# G5.1 NegControl: Summer drought wasteful single-barge lockage (`paired_lock_transit = false`) drains 600 m3 -> starves HydropowerMillsSim!
	sim.prepare_drought_reservoir(cid, CanalLocksSim.SUMMIT_DROUGHT_START_M3)
	var waste_r := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid, "action": "transit_up_equalized", "paired_lock_transit": false
	})
	var mfac_starved := mills.get_facility(mill_fid)
	_check(bool(waste_r["ok"]) and bool(waste_r["mill_water_starved_penalty"]) \
			and int(waste_r["water_draw_m3"]) == 600 and int(waste_r["summit_reservoir_m3"]) == 450 \
			and int(waste_r["mill_efficiency_bp"]) == 4500 and bool(waste_r["mills_coupled"]) \
			and bool(mfac_starved["downstream_flow_starved"]),
		"G5.1 NegControl: Summer drought single-barge lockage (600 m3) triggers `mill_water_starved_penalty` on live HydropowerMillsSim!",
		"res=1050->%d m3 mill_eff=%d%% mill_starved=%s" % [
			int(waste_r["summit_reservoir_m3"]), int(waste_r["mill_efficiency_bp"]) / 100, str(mfac_starved["downstream_flow_starved"])])

	# G5.2: Paired Lock-Transit Conservation (`paired_lock_transit = true`) cuts water draw -50% (300 m3) -> keeps mills turning at 100%!
	sim.prepare_drought_reservoir(cid, CanalLocksSim.SUMMIT_DROUGHT_START_M3)
	var paired_r := sim.submit_command(0, &"canal_operate_pound_lock", {
		"corridor_id": cid, "action": "transit_up_equalized", "paired_lock_transit": true
	})
	var mfac_full := mills.get_facility(mill_fid)
	_check(bool(paired_r["ok"]) and (not bool(paired_r["mill_water_starved_penalty"])) \
			and int(paired_r["water_draw_m3"]) == 300 and int(paired_r["water_draw_saved_bp"]) == 5000 \
			and int(paired_r["summit_reservoir_m3"]) == 750 and int(paired_r["mill_efficiency_bp"]) == 10000 \
			and (not bool(mfac_full["downstream_flow_starved"])),
		"G5.2: Paired Lock-Transit Conservation cuts water draw -50% (300 vs 600 m3) & keeps downstream HydropowerMillsSim at 100%!",
		"res=1050->%d m3 saved=%d bp mill_eff=%d%%" % [
			int(paired_r["summit_reservoir_m3"]), int(paired_r["water_draw_saved_bp"]), int(paired_r["mill_efficiency_bp"]) / 100])

	_check(int(mfac_full["last_flow_ls"]) > int(mfac_starved["last_flow_ls"]) and sim.verify_accounting_balance()["ok"],
		"G5.3: Downstream HydropowerMillsSim river flow recovers cleanly under paired lock conservation",
		"mill_flow=%d->%d L/s" % [int(mfac_starved["last_flow_ls"]), int(mfac_full["last_flow_ls"])])

	_digest_parts.append(["g5_drought_mills", sim.state_hash(), int(waste_r["summit_reservoir_m3"]), int(paired_r["summit_reservoir_m3"])])


# ===================================================================== Gate G6: Staple-Port Patents, Robber-Baron Chain-Boom & Wool Smuggling Law

func _gate_g6_staple_port_patents_robber_chain_boom_and_smuggling_law() -> void:
	print("\n[Gate G6] King's Inland Staple-Port Tolls, 3 Promoted $i64 Deeds & Two Legal Negative Controls (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(WORLD_SEED + 6, "temperate_meadow", 1440 * 300)
	var ledger := ItemLedger.new(null, WORLD_SEED + 6, 114, 1440 * 300)
	ledger.join_player(0, 96001, "Merchant Chartered", "Stapleford Haven", "imperial", 4000)
	ledger.join_player(1, 96002, "Baron Ironchain", "Stapleford Haven", "hearthfolk", 4000)

	var sim := CanalLocksSim.new(WORLD_SEED + 6, 1440 * 300, 114)
	sim.attach_weather_sim(wth)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 96001, "Merchant Chartered", 4000)
	sim.join_slot(1, 96002, "Baron Ironchain", 4000)

	var cid := sim.get_corridor_id_by_slug("kings_wool_staple_reach")

	# G6.1: Compliant Slot 0 earns ALL 3 promoted $i64 ItemLedger deeds!
	var clr_r := sim.submit_command(0, &"canal_clear_staple_customs", {
		"corridor_id": cid, "cargo_kind": "wool_staple_bales", "tons": 25, "declare_at_staple": true
	})
	var crn_r := sim.submit_command(0, &"canal_audit_chain_boom", {
		"corridor_id": cid, "action": "charter_treadwheel_crane"
	})
	wth.set_weather_override("snow", "Winter", 6, 90, 20, -65, 3800, 160)
	var ib_r := sim.submit_command(0, &"canal_break_winter_ice", {
		"corridor_id": cid, "use_icebreaker_barge": true
	})

	var it_pat := ledger.get_item(0, int(clr_r["patent_item_id"]))
	var it_crn := ledger.get_item(0, int(crn_r["crane_charter_item_id"]))
	var it_ib := ledger.get_item(0, int(ib_r["deed_item_id"]))
	_check(bool(clr_r["ok"]) and bool(crn_r["ok"]) and bool(ib_r["ok"]) \
			and it_pat != null and it_pat.promoted and it_pat.display_name == "Royal Canal Navigation Patent" \
			and it_crn != null and it_crn.promoted and it_crn.display_name == "Staple-Port Treadwheel Crane Charter" \
			and it_ib != null and it_ib.promoted and it_ib.display_name == "Iron-Shod Icebreaker Barge Deed" \
			and int(clr_r["patent_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(crn_r["crane_charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(ib_r["deed_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G6.1: Compliant canal merchant earns ALL 3 promoted $i64 ItemLedger deeds (Navigation Patent, Crane Charter, Icebreaker Deed)",
		"items=%d pat=0x%s" % [ledger.list_items(0).size(), RealmRng.to_hex64(int(clr_r["patent_item_id"])).left(10)])

	# G6.2 Legal NegControl 1: Robber-Baron stretches unauthorized iron chain-boom -> TrialSim `illegal_river_chain_extortion`, 420 cp fine, demolished + Proclamation!
	var boom_r := sim.submit_command(1, &"canal_audit_chain_boom", {
		"corridor_id": cid, "action": "stretch_robber_chain_boom"
	})
	var ts1_a := tsim.get_slot_status(1)
	var s1_toasts := nf.get_toasts(1)
	_check(bool(boom_r["ok"]) and String(boom_r["charge"]) == "illegal_river_chain_extortion" \
			and int(boom_r["fine_assessed_cp"]) == 420 and int(boom_r["fine_paid_cp"]) == 420 \
			and bool(boom_r["chain_boom_demolished"]) and (not bool(boom_r["chain_boom_active"])) \
			and bool(ts1_a["wanted"]) and int(ts1_a["bounty_cp"]) == 420 \
			and String(boom_r["proclamation"]).contains("ROYAL RIVER-BAILIFF PROCLAMATION") \
			and not s1_toasts.is_empty(),
		"G6.2 NegControl 1: Unauthorized Robber-Baron chain-boom triggers TrialSim `illegal_river_chain_extortion` (420 cp fine, boom demolished, Proclamation!)",
		"fine=%d cp trial_bounty=%d cp toasts=%d" % [int(boom_r["fine_paid_cp"]), int(ts1_a["bounty_cp"]), s1_toasts.size()])

	# G6.3 Legal NegControl 2: Nighttime wool staple-right smuggling bypass -> `staple_toll_smuggling_seized`!
	var smug_r := sim.submit_command(1, &"canal_clear_staple_customs", {
		"corridor_id": cid, "cargo_kind": "wool_staple_bales", "tons": 20, "declare_at_staple": false
	})
	var ts1_b := tsim.get_slot_status(1)
	_check((not bool(smug_r["ok"])) and String(smug_r["error"]) == "staple_toll_smuggling_seized" \
			and int(smug_r["cargo_confiscated_cp"]) == 560 and int(smug_r["excise_fine_paid_cp"]) == 260 \
			and int(smug_r["minted_item_id"]) == 0 and int(ts1_b["bounty_cp"]) == 680,
		"G6.3 NegControl 2: Night wool customs bypass triggers `staple_toll_smuggling_seized` (cargo seized + 260 cp excise fine!)",
		"seized=%d cp excise=%d cp total_bounty=%d cp" % [
			int(smug_r["cargo_confiscated_cp"]), int(smug_r["excise_fine_paid_cp"]), int(ts1_b["bounty_cp"])])

	# G6.4: Lawful River-Bailiff free-navigation inspection + exact 0 cp conservation audit!
	var insp_r := sim.submit_command(0, &"canal_audit_chain_boom", {
		"corridor_id": cid, "action": "inspect_free_navigation"
	})
	var bal := sim.verify_accounting_balance()
	_check(bool(insp_r["ok"]) and int(insp_r["stipend_cp"]) == CanalLocksSim.FREE_NAV_STIPEND_CP \
			and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G6.4: Lawful free-navigation audit awards stipend & global copper accounting stays exact 0 cp drift",
		"vault=%d cp tolls=%d cp fines=%d cp drift=%d cp" % [
			int(bal["crown_staple_vault_cp"]), int(bal["total_tolls_collected_cp"]),
			int(bal["total_fines_collected_cp"]), int(bal["drift_cp"])])

	_digest_parts.append(["g6_staple_law", sim.state_hash(), int(ts1_b["bounty_cp"]), int(bal["crown_staple_vault_cp"])])


# ===================================================================== Gate G7: 2P Co-op Isolation, Format-3 .rlmsav & Static Hygiene

func _gate_g7_2p_coop_isolation_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G7] Strict 2P Co-op GameSession/PlayerSlots Isolation, Lossless $i64 Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(114)
	var session := GameSession.new(WORLD_SEED + 7, "canals-2p-coop", true)
	var sl0 := session.slots.join(97001, 0, 0)
	var sl1 := session.slots.join(97002, 0, 1)
	session.notice_feed.register_slot(sl0)
	session.notice_feed.register_slot(sl1)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = session.notice_feed
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 114, 1440 * 10)
	ledger.join_player(sl0, 97001, "Warden Eleanor", "Stapleford Haven", "imperial", 4000)
	ledger.join_player(sl1, 97002, "Baron Chainboom", "Stapleford Haven", "hearthfolk", 4000)

	var sim := CanalLocksSim.new(WORLD_SEED + 7, 1440 * 10, 114)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(session.notice_feed)
	sim.sync_from_chronicle(ch)
	sim.join_slot(sl0, 97001, "Warden Eleanor", 4000)
	sim.join_slot(sl1, 97002, "Baron Chainboom", 4000)

	var cid := sim.get_corridor_id_by_slug("kings_wool_staple_reach")

	# Slot 0: Compliant canal lock transit, bulk freight, customs clearance & crane charter!
	sim.submit_command(sl0, &"canal_operate_pound_lock", {"corridor_id": cid, "action": "transit_up_equalized", "paired_lock_transit": true})
	sim.submit_command(sl0, &"canal_dispatch_barge_freight", {"corridor_id": cid, "cargo_kind": "wool_staple_bales", "tons_requested": 40, "paired_lock_transit": true})
	var clr0 := sim.submit_command(sl0, &"canal_clear_staple_customs", {"corridor_id": cid, "cargo_kind": "wool_staple_bales", "tons": 40, "declare_at_staple": true})
	var crn0 := sim.submit_command(sl0, &"canal_audit_chain_boom", {"corridor_id": cid, "action": "charter_treadwheel_crane"})

	# Slot 1: Robber-baron chain-boom extortion + wool smuggling!
	sim.submit_command(sl1, &"canal_audit_chain_boom", {"corridor_id": cid, "action": "stretch_robber_chain_boom"})
	sim.submit_command(sl1, &"canal_clear_staple_customs", {"corridor_id": cid, "cargo_kind": "wool_staple_bales", "tons": 15, "declare_at_staple": false})

	var st0 := sim.get_slot_state(sl0)
	var st1 := sim.get_slot_state(sl1)
	var tr0 := tsim.get_slot_status(sl0)
	var tr1 := tsim.get_slot_status(sl1)

	_check(int(st0["chain_boom_convictions"]) == 0 and int(st0["smuggling_seizures"]) == 0 \
			and int(st0["navigation_patent_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(st0["crane_charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and (not bool(tr0["wanted"])) and int(tr0["bounty_cp"]) == 0 and ledger.list_items(sl0).size() == 2 \
			and int(st1["chain_boom_convictions"]) == 1 and int(st1["smuggling_seizures"]) == 1 \
			and int(st1["navigation_patent_item_id"]) == 0 and bool(tr1["wanted"]) and int(tr1["bounty_cp"]) == 680 \
			and ledger.list_items(sl1).is_empty() and sim.verify_accounting_balance()["ok"],
		"G7.1: Strict 2P Co-op isolation — Slot 0 Chartered Warden (0 bounty, 2 $i64 deeds) vs Slot 1 Robber-Baron (680 cp bounty, 0 deeds, 0 leakage!)",
		"s0_bounty=%d s0_items=%d | s1_bounty=%d s1_items=%d" % [
			int(tr0["bounty_cp"]), ledger.list_items(sl0).size(), int(tr1["bounty_cp"]), ledger.list_items(sl1).size()])

	# G7.2: Lossless $i64 export_state_dict / import_state_dict round-trip & tamper checksum rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := CanalLocksSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["crown_staple_vault_cp"] = 9999999
	var imp_bad := CanalLocksSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 7 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G7.2: export_state_dict / import_state_dict lossless $i64 round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# G7.3: SaveGame Format-3 `.rlmsav` binary envelope round-trip (`TRVL` + `LDGR`) with literal "$i64" & corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://canals_format3_test.rlmsav"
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

	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 7, 114, 1440 * 10)
	var unp := CanalLocksSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_rt: CanalLocksSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CanalLocksSim.unpack_format3_envelope(bad_magic)
	var r_bc := CanalLocksSim.unpack_format3_envelope(bad_crc)

	var pat_id := int(clr0["patent_item_id"])
	var crn_id := int(crn0["crane_charter_item_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and bool(unp["ledger_restored"]) and ledger_rt.get_item(0, pat_id) != null and ledger_rt.get_item(0, crn_id) != null \
		and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 7 \
		and sim_rt.corridors.has(cid) and bool(sim_rt.verify_accounting_balance()["ok"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.3: SaveGame Format-3 .rlmsav lossless $i64 round-trip (TRVL+LDGR) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.4: Static Hygiene Scan across ALL scripts in game/travel/canals/**
	var files := _list_gd_files("res://travel/canals")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY" + "_[A-Z0-9_]+|MOUSE_BUTTON" + "_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_" + "player\\s*\\(")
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
		"G7.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 forbidden save names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g7_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(cid), RealmRng.to_hex64(pat_id)])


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
