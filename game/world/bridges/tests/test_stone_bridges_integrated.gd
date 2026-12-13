extends SceneTree
## Integrated Headless 30-Gate Suite for Medieval Master Bridge-Builders, Timber Cofferdams,
## Stone-Arch Centering, Iron-Shod Ice-Starling Cutwaters & Gothic Bridge-Chapel Tolls
## (`game/world/bridges/`).
##
## Run TWICE for 100% bit-identical SHA-256 BRIDGE_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://world/bridges/tests/test_stone_bridges_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9401940194019401  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 163) -> Object:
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
	print("=== REALMGDX MEDIEVAL STONE BRIDGES, TIMBER COFFERDAMS, ARCH CENTERING & ICE-STARLING CUTWATERS 30-GATE SUITE ===")

	StoneBridgeSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_cathedral_and_mattersim_cofferdam_cure()
	_gate_g3_arch_centering_keystone_postroads_and_wheelwright()
	_gate_g4_mattersim_weather_spring_ice_jam_starling_breakwater()
	_gate_g5_bridge_chapel_monastic_abbey_and_pontage_endowments()
	_gate_g6_pontage_embezzlement_and_shoddy_pier_trialsim()
	_gate_g7_2p_gamesession_isolation_format3_i64_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("BRIDGE_DIGEST=%s" % digest)
	print("=== STONE BRIDGES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Medieval Bridge Engineering Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in StoneBridgeSim.BRIDGE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"bridge_sink_cofferdam_pier", {"bridge_id": 1, "cofferdam_pumped": true})
	var bad_type := CommandOps.check_args(&"bridge_lay_arch_keystone", {"bridge_id": "bad_int", "action": "erect_centering", "voussoir_blocks": 18, "keystone_wedged": false})
	_check(cmds_ok and StoneBridgeSim.BRIDGE_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped StoneBridge CommandOps registered & strict schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [StoneBridgeSim.BRIDGE_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_warden := HeraldryGenerator.generate_arms(WORLD_SEED, 941, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "argent",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Bridge-Warden of Valenford",
	})
	var arms_guild := HeraldryGenerator.generate_arms(WORLD_SEED, 942, "hearthfolk", {
		"division": "per_fess", "field_primary": "gules", "field_secondary": "or",
		"charge": "wave", "charge_tincture": "azure", "entity_name": "Pontiff Brethren Guild",
	})
	var arms_crown := HeraldryGenerator.generate_arms(WORLD_SEED, 943, "imperial", {
		"division": "cross", "field_primary": "azure", "field_secondary": "or",
		"charge": "crown", "charge_tincture": "gules", "entity_name": "Royal Pontage Crown Trust",
	})

	for i in BridgeVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = BridgeVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := BridgeVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 9401 + i * 37,
				"facing": fac,
				"arms": arms_warden,
				"arms_guild": arms_guild,
				"arms_crown": arms_crown,
			})
			var pad := _make_padded_volume(plan["lot_size"], BridgeVoxelBuilder.GROUND_PAD_DEPTH)
			var res := BridgeVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := BridgeVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 9401 + i * 37,
			"arms": arms_warden, "arms_guild": arms_guild, "arms_crown": arms_crown,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], BridgeVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := BridgeVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], BridgeVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := BridgeVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := BridgeVoxelBuilder.audit_palette(BridgeVoxelBuilder.make_bridge_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 bridge builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying Bridge-Warden banner cloth MUST be caught!
	var nc_p := BridgeVoxelBuilder.plan_for({"diorama_id": &"fortified_stone_bridge_and_chapel", "seed": 9499, "arms": arms_warden})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], BridgeVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := BridgeVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 92, nc_o.z + 14, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 20, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"her_azure"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var bad_audit := BridgeVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying Bridge-Warden banner cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Cathedral + Live MatterSim Cofferdam Cure vs Washout (4 Gates)

func _gate_g2_chronicle_cathedral_and_mattersim_cofferdam_cure() -> void:
	print("\n[Gate G2] Live Chronicle Crossings, CathedralMegaprojectSim & Live C++ MatterSim Cofferdam Hydraulic Cure vs Flooded Air-Lime Washout")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var csim := CathedralMegaprojectSim.new(WORLD_SEED, 1440 * 24, 121)
	csim.sync_from_chronicle(ch)
	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 24, true)
	wsim.set_weather_override("clear", "Summer", 13, 60, 180, 160, 0, 800, 0)

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, csim, null, null, null, wsim, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Mason Aldric", "imperial", 6000, 94100)
	sim.register_slot(1, "Shoddy Contractor Wat", "hearthfolk", 5000, 94101)

	var rot_ok := true
	for bid: int in sim.list_bridge_ids():
		var br := sim.get_bridge(bid)
		if not bool(HeraldryGenerator.validate_arms(br["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["bridge_count"]) >= 4 and rot_ok,
		"G2.1: Anchored live Chronicle river crossings with 100% RoT Bridge-Warden heraldry",
		"bridges=%d rot=%s" % [int(sync_r["bridge_count"]), str(rot_ok)])

	var bid0 := sim.list_bridge_ids()[0]
	var bid1 := sim.list_bridge_ids()[1]

	# G2.2: Live C++ MatterSim + CathedralMegaprojectSim pumped clay-puddled oak cofferdam & Hydraulic Pozzolana cure (>= 9600 bp!)
	var cure_r := sim.submit_command(0, &"bridge_sink_cofferdam_pier", {
		"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana",
		"oak_piles": 16, "run_live_matter": true,
	})
	_check(bool(cure_r["ok"]) and String(cure_r["event_code"]) == "cofferdam_pier_cured" \
		and bool(cure_r["cofferdam_pier_cured"]) and (not bool(cure_r["mortar_washout_failed"])) \
		and int(cure_r["pit_water_cells"]) == 0 \
		and int(cure_r["pier_strength_bp"]) >= StoneBridgeSim.HYDRAULIC_CURE_MIN_BP \
		and bool(cure_r["used_live_cathedral_sim"]),
		"G2.2: Live C++ MatterSim + CathedralMegaprojectSim pumped cofferdam cures Hydraulic Pozzolana (>= 9600 bp, 0 pit water!)",
		"strength=%dbp pit_water=%d cured_cells=%d quarry=%s" % [
			int(cure_r["pier_strength_bp"]), int(cure_r["pit_water_cells"]),
			int(cure_r["cured_mortar_cells"]), String(cure_r["quarry_name"])])

	# G2.3 NegControl: Unpumped flooded pit + soft_air_lime triggers mortar_washout_pier_fail (< 2500 bp)!
	var wash_r := sim.submit_command(1, &"bridge_sink_cofferdam_pier", {
		"bridge_id": bid1, "cofferdam_pumped": false, "mortar_kind": "soft_air_lime",
		"oak_piles": 14, "run_live_matter": true,
	})
	var nf1_cnt := nf.get_toasts(1).size() + nf.get_notice_board(1, int(sim.get_bridge(bid1)["settlement_id"])).size()
	_check(bool(wash_r["ok"]) and String(wash_r["event_code"]) == "mortar_washout_pier_fail" \
		and (not bool(wash_r["cofferdam_pier_cured"])) and bool(wash_r["mortar_washout_failed"]) \
		and int(wash_r["pit_water_cells"]) > 0 \
		and int(wash_r["pier_strength_bp"]) < StoneBridgeSim.WASHOUT_FAIL_MAX_BP \
		and nf1_cnt >= 1,
		"G2.3 NegControl: Flooded unpumped soft air-lime pit triggers live MatterSim mortar_washout_pier_fail (< 2500 bp!)",
		"strength=%dbp pit_water=%d washed=%d notices=%d" % [
			int(wash_r["pier_strength_bp"]), int(wash_r["pit_water_cells"]),
			int(wash_r["washed_out_cells"]), nf1_cnt])

	# G2.4: Cannot erect arch centering on an uncured / washed-out pier!
	var block_r := sim.submit_command(1, &"bridge_lay_arch_keystone", {
		"bridge_id": bid1, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false,
	})
	_check((not bool(block_r["ok"])) and String(block_r["error"]) == "cofferdam_pier_not_cured",
		"G2.4: Arch centering cleanly blocked on washed-out uncured pier",
		"error=%s" % String(block_r["error"]))

	_digest_parts.append(["g2_cofferdam", sim.state_hash(), int(cure_r["pier_strength_bp"]), int(wash_r["pier_strength_bp"])])


# ===================================================================== Gate G3: Arch Centering, Premature Collapse, Keystone Lock, PostRoads & Wheelwright (4 Gates)

func _gate_g3_arch_centering_keystone_postroads_and_wheelwright() -> void:
	print("\n[Gate G3] Timber Arch Centering, Premature Decentering Collapse vs Keystone Lock + Live PostRoadsSim (+45%) & WheelwrightCarriageSim")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 121, 1440 * 24)
	ledger.join_player(0, 94200, "Master Mason Aldric", "Bridgeford", "imperial", 7000)

	var csim := CathedralMegaprojectSim.new(WORLD_SEED, 1440 * 24, 121)
	csim.sync_from_chronicle(ch)

	var post_sim := PostRoadsSim.new(WORLD_SEED, 1440 * 24, 121)
	post_sim.sync_from_chronicle(ch)
	post_sim.register_slot(0, "Master Mason Aldric", "Royal Bridge-Warden", "imperial", 5000, 94200)

	# Build a real WheelwrightCarriageSim 6-inch Broad-Wheeled Heavy Freight Wain!
	var ww_sim := WheelwrightCarriageSim.new(WORLD_SEED, 1440 * 24, 121)
	ww_sim.bind_chronicle(ch)
	ww_sim.join_slot(0, 94200, "Master Mason Aldric", 6000, "hearthfolk")
	var wids: Array = []
	for _wi in range(4):
		var wr := ww_sim.submit_command(0, &"wheelwright_assemble_wheel", {
			"workshop_index": 0, "wheel_class": "broad_wain_wheel",
			"elm_seasoning_months": 42, "rim_width_in_d": 60,
		})
		var wid := int(wr["wheel_id"])
		ww_sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
			"wheel_id": wid, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false,
		})
		wids.append(wid)
	var wain_r := ww_sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 0, "carriage_class": "broad_freight_wain", "wheel_ids": wids,
	})
	var wain_id := int(wain_r["carriage_id"])

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, csim, post_sim, ww_sim, null, null, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Mason Aldric", "imperial", 7000, 94200)

	var bid0 := sim.list_bridge_ids()[0]
	sim.submit_command(0, &"bridge_sink_cofferdam_pier", {
		"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana",
		"oak_piles": 16, "run_live_matter": false,
	})

	# G3.1: Erect oak arch-centering & lay dressed ashlar voussoirs up both haunches (keystone NOT wedged yet!)
	var ctr1 := sim.submit_command(0, &"bridge_lay_arch_keystone", {
		"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false,
	})
	var lay1 := sim.submit_command(0, &"bridge_lay_arch_keystone", {
		"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 18, "keystone_wedged": false,
	})
	_check(bool(ctr1["ok"]) and bool(lay1["ok"]) and int(lay1["voussoirs_laid"]) == 18 and (not bool(lay1["keystone_seated"])),
		"G3.1: Braced oak arch-centering erected & 18 ashlar limestone voussoirs laid up both haunches",
		"voussoirs=%d keystone_seated=%s" % [int(lay1["voussoirs_laid"]), str(lay1["keystone_seated"])])

	# G3.2 NegControl: Striking centering BEFORE wedging the keystone triggers premature_decentering_collapse!
	var col_r := sim.submit_command(0, &"bridge_lay_arch_keystone", {
		"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": false,
	})
	_check(bool(col_r["ok"]) and String(col_r["event_code"]) == "premature_decentering_collapse" \
		and (not bool(col_r["arch_locked_in_compression"])) and int(col_r["voussoirs_lost"]) == 18 \
		and int(sim.get_bridge(bid0)["decentering_collapses"]) == 1,
		"G3.2 NegControl: Striking centering before keystone wedged triggers premature_decentering_collapse!",
		"event=%s lost=%d collapses=%d" % [String(col_r["event_code"]), int(col_r["voussoirs_lost"]), int(sim.get_bridge(bid0)["decentering_collapses"])])

	# G3.3: Re-erect centering, wedge gilded Keystone & strike centering -> arch_locked_in_compression + $i64 Voussoir Compass!
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	var lock_r := sim.submit_command(0, &"bridge_lay_arch_keystone", {
		"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true,
		"wain_carriage_id": wain_id,
	})
	var comp_iid := int(lock_r.get("voussoir_compass_item_id", 0))
	var comp_it := ledger.get_item(0, comp_iid)
	_check(bool(lock_r["ok"]) and String(lock_r["event_code"]) == "arch_locked_in_compression" \
		and bool(lock_r["arch_locked_in_compression"]) \
		and int(lock_r["arch_safety_margin_bp"]) >= StoneBridgeSim.ARCH_LOCK_MIN_MARGIN_BP \
		and comp_iid > RealmRng.MAX_JSON_SAFE_INT and comp_it != null and comp_it.promoted,
		"G3.3: Keystone strike locks stone arch in compression & mints promoted $i64 Master Mason Voussoir Compass",
		"comp=%dbp margin=%dbp compass=0x%s" % [
			int(lock_r["arch_compression_bp"]), int(lock_r["arch_safety_margin_bp"]), RealmRng.to_hex64(comp_iid)])

	# G3.4: Live PostRoadsSim (+45% river corridor pace, 0 flood closures) + WheelwrightCarriageSim heavy freight wain boost!
	var hw: Dictionary = lock_r["highway_sync"]
	var post_ck := String(hw["post_corridor_key"])
	var post_c := post_sim.get_corridor(post_ck)
	_check(bool(hw["used_live_post_roads_sim"]) and bool(hw["used_live_wheelwright_sim"]) \
		and int(hw["river_pace_boost_bp"]) == 4500 and int(hw["post_flood_closures"]) == 0 \
		and String(post_c.get("bridge_kind", "")) == "stone_toll_bridge" \
		and String(post_c.get("bridge_state", "")) == "intact" \
		and int(lock_r["effective_transit_hours"]) < int(lock_r["legacy_ferry_hours"]) \
		and int(hw["wain_bridge_throughput_kg"]) > int(hw["wain_ferry_throughput_kg"]),
		"G3.4: Live PostRoadsSim (+45% pace, 0 flood closures) & WheelwrightCarriageSim heavy freight wain throughput lifted",
		"corridor=%s ferry=%dh->bridge=%dh wain=%d->%dkg" % [
			post_ck, int(lock_r["legacy_ferry_hours"]), int(lock_r["effective_transit_hours"]),
			int(hw["wain_ferry_throughput_kg"]), int(hw["wain_bridge_throughput_kg"])])

	_digest_parts.append(["g3_arch_highways", sim.state_hash(), RealmRng.to_hex64(comp_iid), int(hw["wain_bridge_throughput_kg"])])


# ===================================================================== Gate G4: Live MatterSim + WeatherClimateSim Spring Ice-Jam Breakwater Physics (3 Gates)

func _gate_g4_mattersim_weather_spring_ice_jam_starling_breakwater() -> void:
	print("\n[Gate G4] Live C++ MatterSim + WeatherClimateSim Spring River Ice-Jam Breakwater: Iron-Shod Starling Cutwaters vs Flat Unarmored Pier")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var wsim := WeatherClimateSim.new(WORLD_SEED, "taiga", 1440 * 24, true)
	wsim.set_weather_override("storm", "Spring", 11, 180, 270, 20, 8800, 140, 0)
	var post_sim := PostRoadsSim.new(WORLD_SEED, 1440 * 24, 121)
	post_sim.sync_from_chronicle(ch)

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, null, post_sim, null, null, wsim, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Ice-Warden Bjorn", "fjordfolk", 6000, 94300)
	sim.register_slot(1, "Frugal Builder Rolf", "hearthfolk", 6000, 94301)

	var bid_starling := sim.list_bridge_ids()[0]
	var bid_flat := sim.list_bridge_ids()[1]

	# G4.1: Install iron-shod triangular Starling Cutwater Piers & timber ice-breaker dolphins!
	var inst_r := sim.submit_command(0, &"bridge_fortify_ice_starling", {
		"bridge_id": bid_starling, "action": "install_cutwater",
		"cutwater_profile": "triangular_starling", "iron_shod": true,
	})
	_check(bool(inst_r["ok"]) and String(inst_r["cutwater_profile"]) == "triangular_starling" \
		and bool(inst_r["iron_shod"]) and bool(inst_r["ice_breaker_dolphins"]) \
		and int(inst_r["flood_survival_bonus_bp"]) == StoneBridgeSim.STARLING_FLOOD_SURVIVAL_BP,
		"G4.1: Iron-shod triangular Starling Cutwaters & ice-breaker dolphins installed (+100% flood survival)",
		"profile=%s bonus=+%dbp" % [String(inst_r["cutwater_profile"]), int(inst_r["flood_survival_bonus_bp"])])

	# G4.2: Live C++ MatterSim + WeatherClimateSim Spring Ice-Jam -> cutwater_ice_deflected = true, 0 pier damage!
	var defl_r := sim.submit_command(0, &"bridge_fortify_ice_starling", {
		"bridge_id": bid_starling, "action": "test_spring_ice_jam",
		"cutwater_profile": "triangular_starling", "iron_shod": true, "run_live_matter": true,
	})
	_check(bool(defl_r["ok"]) and String(defl_r["event_code"]) == "cutwater_ice_deflected" \
		and bool(defl_r["cutwater_ice_deflected"]) and (not bool(defl_r["pier_ice_scour_breached"])) \
		and (not bool(defl_r["span_condemned"])) \
		and int(defl_r["ice_floes_split"]) >= 8 \
		and int(defl_r["pier_damage_bp"]) == 0 \
		and int(defl_r["flood_survival_bonus_bp"]) == 10000 \
		and bool(defl_r["used_live_weather_sim"]),
		"G4.2: Live C++ MatterSim + WeatherClimateSim spring ice-jam split cleanly by iron-shod Starling Cutwaters (0 damage, +100% survival!)",
		"split=%d dmg=%dbp integrity=%dbp" % [
			int(defl_r["ice_floes_split"]), int(defl_r["pier_damage_bp"]), int(defl_r["pier_integrity_bp"])])

	# G4.3 NegControl: Flat unarmored square pier smashed by Spring thaw ice-jam -> pier_ice_scour_breached, span condemned!
	var breach_r := sim.submit_command(1, &"bridge_fortify_ice_starling", {
		"bridge_id": bid_flat, "action": "test_spring_ice_jam",
		"cutwater_profile": "flat_square_pier", "iron_shod": false, "run_live_matter": true,
	})
	_check(bool(breach_r["ok"]) and String(breach_r["event_code"]) == "pier_ice_scour_breached" \
		and bool(breach_r["pier_ice_scour_breached"]) and (not bool(breach_r["cutwater_ice_deflected"])) \
		and bool(breach_r["span_condemned"]) \
		and int(breach_r["pier_damage_bp"]) >= StoneBridgeSim.FLAT_PIER_ICE_SCOUR_MIN_BP \
		and int(breach_r["pier_scour_cells"]) >= 4,
		"G4.3 NegControl: Flat unarmored pier suffers live MatterSim pier_ice_scour_breached & span condemned!",
		"scour_cells=%d dmg=%dbp condemned=%s" % [
			int(breach_r["pier_scour_cells"]), int(breach_r["pier_damage_bp"]), str(breach_r["span_condemned"])])

	_digest_parts.append(["g4_ice_starling", sim.state_hash(), int(defl_r["ice_floes_split"]), int(breach_r["pier_damage_bp"])])


# ===================================================================== Gate G5: Gothic Bridge-Chapel, MonasticAbbeySim & Pontage Endowments (3 Gates)

func _gate_g5_bridge_chapel_monastic_abbey_and_pontage_endowments() -> void:
	print("\n[Gate G5] Gothic Bridge-Chapel, Timber Merchant Stalls, Live MonasticAbbeySim Piety Lift & Promoted $i64 Pontage Artifacts")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 121, 1440 * 24)
	ledger.join_player(0, 94400, "Pontiff-Warden Anselm", "St. Aurelian Crossing", "imperial", 7000)

	var abbey := MonasticAbbeySim.new(WORLD_SEED, 1440 * 24, 121)
	abbey.sync_from_chronicle(ch)
	var aid0 := abbey.list_abbey_ids()[0]
	var piety_before := int(abbey.get_abbey(aid0)["piety_bp"])

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, null, null, abbey, null, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Pontiff-Warden Anselm", "imperial", 7000, 94400)

	var bid0 := sim.list_bridge_ids()[0]
	sim.submit_command(0, &"bridge_sink_cofferdam_pier", {"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})

	# G5.1: Erect Gothic Bridge-Chapel & Timber-Framed Merchant Shops -> live MonasticAbbeySim piety lift + $i64 Charter & Reliquary!
	var ch_r := sim.submit_command(0, &"bridge_collect_pontage_alms", {
		"bridge_id": bid0, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0,
		"abbey_id": aid0,
	})
	var charter_iid := int(ch_r.get("pontage_charter_item_id", 0))
	var reliq_iid := int(ch_r.get("sanctuary_reliquary_item_id", 0))
	var charter_it := ledger.get_item(0, charter_iid)
	var reliq_it := ledger.get_item(0, reliq_iid)
	var piety_mid := int(abbey.get_abbey(aid0)["piety_bp"])
	_check(bool(ch_r["ok"]) and bool(ch_r["used_live_abbey_sim"]) \
		and piety_mid > piety_before \
		and charter_iid > RealmRng.MAX_JSON_SAFE_INT and charter_it != null and charter_it.promoted \
		and reliq_iid > RealmRng.MAX_JSON_SAFE_INT and reliq_it != null and reliq_it.promoted,
		"G5.1: Gothic Bridge-Chapel & Shops lift live MonasticAbbeySim piety & mint $i64 Pontage Charter + Sanctuary Reliquary",
		"piety=%d->%d charter=0x%s reliq=0x%s" % [piety_before, piety_mid, RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(reliq_iid)])

	# G5.2: Collect honest Pontage Tolls & Pilgrim Alms -> builds Bridge Trust + lifts Abbey piety + exact 0 cp drift!
	var col_r := sim.submit_command(0, &"bridge_collect_pontage_alms", {
		"bridge_id": bid0, "action": "collect_pontage_and_alms", "chapel_endowed": true, "skim_to_private_cp": 0,
		"crossings": 30,
	})
	var piety_after := int(abbey.get_abbey(aid0)["piety_bp"])
	var acct1 := sim.audit_copper_accounting()
	_check(bool(col_r["ok"]) and String(col_r["event_code"]) == "pontage_and_alms_collected" \
		and int(col_r["bridge_trust_cp"]) >= 120 and int(col_r["chapel_alms_cp"]) == 150 \
		and piety_after > piety_mid \
		and bool(acct1["ok"]) and int(acct1["total_drift_cp"]) == 0,
		"G5.2: Honest Pontage Tolls & Pilgrim Alms grow Bridge Trust, lift Abbey piety & keep 0 cp drift",
		"gross=%dcp trust=%dcp alms=%dcp piety=%d drift=%dcp" % [
			int(col_r["gross_in_cp"]), int(col_r["bridge_trust_cp"]), int(col_r["chapel_alms_cp"]),
			piety_after, int(acct1["total_drift_cp"])])

	# G5.3: Maintain starling ironwork directly from Bridge Maintenance Trust reserve (0 cp drift)!
	var rep_r := sim.submit_command(0, &"bridge_collect_pontage_alms", {
		"bridge_id": bid0, "action": "repair_starling_from_trust", "chapel_endowed": true, "skim_to_private_cp": 0,
	})
	var acct2 := sim.audit_copper_accounting()
	_check(bool(rep_r["ok"]) and String(rep_r["event_code"]) == "starling_repaired_from_trust" \
		and int(rep_r["pier_integrity_bp"]) == StoneBridgeSim.BPS_SCALE \
		and bool(acct2["ok"]) and int(acct2["total_drift_cp"]) == 0,
		"G5.3: Bridge Maintenance Trust funds starling pier repairs with exact 0 cp drift",
		"repair=%dcp trust_left=%dcp drift=%dcp" % [
			int(rep_r["repair_cost_cp"]), int(rep_r["bridge_trust_cp"]), int(acct2["total_drift_cp"])])

	_digest_parts.append(["g5_chapel_pontage", sim.state_hash(), RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(reliq_iid)])


# ===================================================================== Gate G6: Pontage Toll Embezzlement & Shoddy Pier Negligence Law (3 Gates)

func _gate_g6_pontage_embezzlement_and_shoddy_pier_trialsim() -> void:
	print("\n[Gate G6] Pontage Toll Embezzlement Fraud & Shoddy Pier Negligence Prosecution via Live TrialSim + NoticeFeed")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = nf

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, null, null, null, null, null, tsim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Honest Warden Anselm", "imperial", 6000, 94500)
	sim.register_slot(1, "Corrupt Warden Giles", "hearthfolk", 6000, 94501)

	var bid0 := sim.list_bridge_ids()[0]
	var bid1 := sim.list_bridge_ids()[1]
	var bid2 := sim.list_bridge_ids()[2]

	# Honest Slot 0 builds & collects Pontage cleanly
	sim.submit_command(0, &"bridge_sink_cofferdam_pier", {"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})
	sim.submit_command(0, &"bridge_collect_pontage_alms", {"bridge_id": bid0, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0})
	sim.submit_command(0, &"bridge_collect_pontage_alms", {"bridge_id": bid0, "action": "collect_pontage_and_alms", "chapel_endowed": true, "skim_to_private_cp": 0})

	# G6.1: Honest Bridge-Warden passes royal_pontage_audit with 0 fine & Charter intact!
	var aud0 := sim.submit_command(0, &"bridge_audit_trust_ledger", {
		"bridge_id": bid0, "accused_slot": 0, "audit_mode": "royal_pontage_audit",
	})
	_check(bool(aud0["ok"]) and bool(aud0["compliant"]) and String(aud0["event_code"]) == "pontage_audit_clean" \
		and int(aud0["fine_cp"]) == 0 and (not bool(aud0["charter_stripped"])),
		"G6.1: Honest Bridge-Warden passes Royal Pontage Trust Audit cleanly (0 fine, Charter intact)",
		"event=%s fine=%dcp" % [String(aud0["event_code"]), int(aud0["fine_cp"])])

	# G6.2 NegControl: Corrupt Slot 1 skims Pontage Maintenance Trust into private purse -> live TrialSim pontage_embezzlement_fraud!
	sim.submit_command(1, &"bridge_sink_cofferdam_pier", {"bridge_id": bid1, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})
	sim.submit_command(1, &"bridge_collect_pontage_alms", {"bridge_id": bid1, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0})
	var skim_r := sim.submit_command(1, &"bridge_collect_pontage_alms", {
		"bridge_id": bid1, "action": "collect_pontage_and_alms", "chapel_endowed": true,
		"skim_to_private_cp": 140, "crossings": 36,
	})
	var trust_before := int(sim.get_bridge(bid1)["bridge_trust_cp"])
	var pros1 := sim.submit_command(0, &"bridge_audit_trust_ledger", {
		"bridge_id": bid1, "accused_slot": 1, "audit_mode": "royal_pontage_audit",
	})
	var trust_after := int(sim.get_bridge(bid1)["bridge_trust_cp"])
	var t_stat1 := tsim.get_slot_status(1)
	var nf1_cnt := nf.get_toasts(1).size() + nf.get_notice_board(1, int(sim.get_bridge(bid1)["settlement_id"])).size()
	var acct := sim.audit_copper_accounting()
	_check(bool(pros1["ok"]) and (not bool(pros1["compliant"])) \
		and String(pros1["event_code"]) == "pontage_embezzlement_fraud" \
		and int(pros1["fine_cp"]) == StoneBridgeSim.PONTAGE_EMBEZZLEMENT_FINE_CP \
		and int(pros1["restitution_cp"]) == int(skim_r["skimmed_cp"]) and int(pros1["restitution_cp"]) > 0 \
		and trust_after == trust_before + int(pros1["restitution_cp"]) \
		and bool(pros1["charter_stripped"]) and (not bool(sim.get_slot_state(1)["has_pontage_charter"])) \
		and bool(pros1["used_live_trial_sim"]) and int(pros1["trial_crime_id"]) > 0 \
		and int(t_stat1["completed_trials"]) >= 1 and nf1_cnt >= 1 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G6.2 NegControl: Pontage skimming triggers live TrialSim pontage_embezzlement_fraud (380 cp fine + restitution + Charter stripped + NoticeFeed!)",
		"fine=%dcp rest=%dcp verdict=%s notices=%d drift=%dcp" % [
			int(pros1["fine_cp"]), int(pros1["restitution_cp"]), String(pros1["trial_verdict"]),
			nf1_cnt, int(acct["total_drift_cp"])])

	# G6.3 NegControl: Shoddy flooded air-lime pier collapse prosecuted via shoddy_pier_inquest!
	sim.submit_command(1, &"bridge_sink_cofferdam_pier", {"bridge_id": bid2, "cofferdam_pumped": false, "mortar_kind": "soft_air_lime", "oak_piles": 12, "run_live_matter": false})
	var inq := sim.submit_command(0, &"bridge_audit_trust_ledger", {
		"bridge_id": bid2, "accused_slot": 1, "audit_mode": "shoddy_pier_inquest",
	})
	_check(bool(inq["ok"]) and (not bool(inq["compliant"])) \
		and String(inq["event_code"]) == "shoddy_rubble_pier_negligence" \
		and int(inq["fine_cp"]) == StoneBridgeSim.SHODDY_PIER_NEGLIGENCE_FINE_CP \
		and bool(inq["used_live_trial_sim"]),
		"G6.3 NegControl: Shoddy flooded air-lime pier collapse prosecuted via live TrialSim shoddy_pier_inquest",
		"event=%s fine=%dcp verdict=%s" % [String(inq["event_code"]), int(inq["fine_cp"]), String(inq["trial_verdict"])])

	_digest_parts.append(["g6_pontage_law", sim.state_hash(), int(pros1["fine_cp"]), int(pros1["restitution_cp"])])


# ===================================================================== Gate G7: Strict 2P Co-op GameSession Isolation, Format-3 .rlmsav & Static Hygiene (4 Gates)

func _gate_g7_2p_gamesession_isolation_format3_i64_and_hygiene() -> void:
	print("\n[Gate G7] Strict 2P Co-op GameSession/PlayerSlots Isolation, 0 cp Conservation, Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(163)
	var session := GameSession.new(WORLD_SEED, "bridge-2p-test", true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 121, 1440 * 24)
	ledger.join_player(0, 94600, "Master Mason Aldric", "Bridgeford", "imperial", 7000)
	ledger.join_player(1, 94601, "Corrupt Warden Giles", "Millbrook", "hearthfolk", 6000)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = session.notice_feed

	var sim := StoneBridgeSim.new(WORLD_SEED)
	sim.attach_subsystems(session.notice_feed, ledger, null, null, null, null, null, tsim)
	sim.sync_from_chronicle(ch)
	session.register_subsystem("stone_bridges", sim)
	var sl0 := session.join_slot(94600, 7201, 0)
	var sl1 := session.join_slot(94601, 7202, 1)

	var bid0 := sim.list_bridge_ids()[0]
	var bid1 := sim.list_bridge_ids()[1]
	var bid2 := sim.list_bridge_ids()[2]

	# Slot 0: Clean Master Bridge-Builder completes full fortified Stone Arch Bridge + Gothic Chapel + honest Pontage!
	sim.submit_command(sl0, &"bridge_sink_cofferdam_pier", {"bridge_id": bid0, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(sl0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(sl0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(sl0, &"bridge_lay_arch_keystone", {"bridge_id": bid0, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})
	sim.submit_command(sl0, &"bridge_fortify_ice_starling", {"bridge_id": bid0, "action": "install_cutwater", "cutwater_profile": "triangular_starling", "iron_shod": true})
	sim.submit_command(sl0, &"bridge_collect_pontage_alms", {"bridge_id": bid0, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0})

	var s0_hash_before := sim.slot_hash(sl0)
	var s0_before := sim.get_slot_state(sl0)

	# Slot 1: Suffers mortar washout, premature decentering collapse, flat pier ice scour & pontage embezzlement conviction!
	sim.submit_command(sl1, &"bridge_sink_cofferdam_pier", {"bridge_id": bid2, "cofferdam_pumped": false, "mortar_kind": "soft_air_lime", "oak_piles": 12, "run_live_matter": false})
	sim.submit_command(sl1, &"bridge_sink_cofferdam_pier", {"bridge_id": bid1, "cofferdam_pumped": true, "mortar_kind": "hydraulic_pozzolana", "oak_piles": 16, "run_live_matter": false})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "lay_voussoirs", "voussoir_blocks": 18, "keystone_wedged": false})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "erect_centering", "voussoir_blocks": 0, "keystone_wedged": false})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "lay_voussoirs", "voussoir_blocks": 20, "keystone_wedged": true})
	sim.submit_command(sl1, &"bridge_lay_arch_keystone", {"bridge_id": bid1, "action": "strike_centering", "voussoir_blocks": 0, "keystone_wedged": true})
	sim.submit_command(sl1, &"bridge_collect_pontage_alms", {"bridge_id": bid1, "action": "erect_bridge_chapel_shops", "chapel_endowed": true, "skim_to_private_cp": 0})
	sim.submit_command(sl1, &"bridge_collect_pontage_alms", {"bridge_id": bid1, "action": "collect_pontage_and_alms", "chapel_endowed": true, "skim_to_private_cp": 120, "crossings": 32})
	sim.submit_command(sl1, &"bridge_audit_trust_ledger", {"bridge_id": bid1, "accused_slot": sl1, "audit_mode": "royal_pontage_audit"})
	sim.submit_command(sl1, &"bridge_fortify_ice_starling", {"bridge_id": bid2, "action": "test_spring_ice_jam", "cutwater_profile": "flat_square_pier", "iron_shod": false, "run_live_matter": false})

	var s0_hash_after := sim.slot_hash(sl0)
	var s0_after := sim.get_slot_state(sl0)
	var s1_after := sim.get_slot_state(sl1)
	var acct := sim.audit_copper_accounting()

	_check(sl0 == 0 and sl1 == 1 and s0_hash_before == s0_hash_after \
		and int(s0_before["coin_cp"]) == int(s0_after["coin_cp"]) \
		and int(s0_after["fines_paid_cp"]) == 0 and int(s0_after["embezzlement_convictions"]) == 0 \
		and int(s1_after["fines_paid_cp"]) == StoneBridgeSim.PONTAGE_EMBEZZLEMENT_FINE_CP \
		and int(s1_after["washout_failures_suffered"]) == 1 \
		and int(s1_after["decentering_collapses_suffered"]) == 1 \
		and int(s1_after["ice_scour_breaches_suffered"]) == 1 \
		and int(tsim.get_slot_status(sl0)["completed_trials"]) == 0 and int(tsim.get_slot_status(sl1)["completed_trials"]) >= 1 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G7.1: Strict 2P Co-op GameSession/PlayerSlots isolation (0 bleed) & exact 0 cp copper conservation",
		"s0_isolated=%s drift=%dcp exp=%dcp cur=%dcp" % [
			str(s0_hash_before == s0_hash_after), int(acct["total_drift_cp"]),
			int(acct["expected_total_cp"]), int(acct["current_total_cp"])])

	# G7.2: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var orig_hash := sim.state_hash()
	var charter_iid := int(s0_after["pontage_charter_item_id"])
	var compass_iid := int(s0_after["voussoir_compass_item_id"])
	var reliq_iid := int(s0_after["sanctuary_reliquary_item_id"])
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var sim2 := StoneBridgeSim.new(1)
	var imp_r := sim2.import_state_dict(parsed_r.get("value", {}), true)

	var bad_snap := snap.duplicate(true)
	bad_snap["crown_treasury_cp"] = int(bad_snap["crown_treasury_cp"]) + 777
	var bad_imp := StoneBridgeSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and bid0 > RealmRng.MAX_JSON_SAFE_INT and charter_iid > RealmRng.MAX_JSON_SAFE_INT \
		and compass_iid > RealmRng.MAX_JSON_SAFE_INT and reliq_iid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.bridges.has(bid0) \
		and int(sim2.get_slot_state(0)["pontage_charter_item_id"]) == charter_iid \
		and int(sim2.get_slot_state(0)["voussoir_compass_item_id"]) == compass_iid \
		and int(sim2.get_slot_state(0)["sanctuary_reliquary_item_id"]) == reliq_iid \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G7.2: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s bridge=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(bid0), String(bad_imp["error"])])

	# G7.3: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := StoneBridgeSim.unpack_format3_envelope(env_bytes)
	var restored: StoneBridgeSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := StoneBridgeSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := StoneBridgeSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G7.3: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.4: Static Hygiene Scan across ALL scripts under game/world/bridges/**
	var files := _list_gd_files("res://world/bridges")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save_" + "state|load_" + "state)\\s*\\(")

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
		"G7.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g7_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(compass_iid), RealmRng.to_hex64(reliq_iid)])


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
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
