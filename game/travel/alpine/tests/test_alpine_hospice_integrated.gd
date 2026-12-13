extends SceneTree
## Integrated Headless 33-Gate Suite for Medieval Alpine Mountain Passes, St. Bernard Hospices,
## Avalanche Deflection Wedges, Rescue Mastiffs & Trans-Alpine Mule Trains (`game/travel/alpine/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 ALPINE_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://travel/alpine/tests/test_alpine_hospice_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8601860186018601  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX MEDIEVAL ALPINE HOSPICES, AVALANCHE WEDGES, RESCUE MASTIFFS & MULE TRAINS GATE SUITE ===")

	AlpineHospiceSim.ensure_commands_registered()

	_gate_g1_commands_and_16_alpine_dioramas()
	_gate_g2_chronicle_wagon_stall_vs_mule_train_arbitrage()
	_gate_g3_live_weather_and_mattersim_blizzard_vs_hospice_hearth()
	_gate_g4_rescue_mastiffs_fog_bell_and_monastic_abbey_renown()
	_gate_g5_live_mattersim_cornice_avalanche_vs_deflection_wedges()
	_gate_g6_hospice_patents_and_pass_extortion_alms_theft_law()
	_gate_g7_2p_coop_isolation_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("ALPINE_DIGEST=%s" % digest)
	print("=== ALPINE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Alpine Dioramas

func _gate_g1_commands_and_16_alpine_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (GameSession/CommandBus) & 4 Alpine Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in AlpineHospiceSim.ALPINE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"alpine_dispatch_mule_train", {"pass_id": 123})
	var bad_type := CommandOps.check_args(&"alpine_shelter_hospice_hearth", {"pass_id": "bad_int", "take_hospice_shelter": true, "ring_fog_bell": true})

	# Verify live GameSession + PlayerSlots + CommandBus dispatch directly into AlpineHospiceSim!
	var session := GameSession.new(WORLD_SEED, "alpine-bus-test", true)
	var s0_idx := session.slots.join(93001, 0, 0)
	var sim_bus := AlpineHospiceSim.new(WORLD_SEED, 1440 * 300, 114)
	sim_bus.join_slot(s0_idx, 93001, "Prior_Bus", 3800)
	var bus_ok_cnt := [0]
	session.bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_ok_cnt[0] = int(bus_ok_cnt[0]) + 1
	var pid := sim_bus.list_pass_ids()[0]
	var cmd := GameCommand.make(93001, &"alpine_audit_pass_toll", {
		"pass_id": pid, "action": "certify_lawful_pass_toll"
	}, s0_idx, 1)
	var sub_err := session.bus.submit(cmd)
	var flushed := session.bus.flush()

	_check(cmds_ok and AlpineHospiceSim.ALPINE_COMMANDS.size() == 5 and bad_args != "" and bad_type != "" \
			and sub_err == "" and flushed == 1 and int(bus_ok_cnt[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, schema/type enforced & routed live via GameSession/CommandBus",
		"ops=%d flushed=%d bad_arg='%s'" % [AlpineHospiceSim.ALPINE_COMMANDS.size(), flushed, bad_args])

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

	for i in AlpineVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = AlpineVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := AlpineVoxelBuilder.plan_for({"diorama_id": did, "seed": 8600 + i * 43, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], AlpineVoxelBuilder.GROUND_PAD_DEPTH)
			var res := AlpineVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := AlpineVoxelBuilder.plan_for({"diorama_id": did, "seed": 8600 + i * 43})
		var pad_a := _make_padded_volume(p_a["lot_size"], AlpineVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := AlpineVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], AlpineVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := AlpineVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-42s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 alpine builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# 3 Negative Controls: injected floating voxel, lot overflow & swaying banner MUST be caught!
	var nc_p := AlpineVoxelBuilder.plan_for({"diorama_id": &"high_alpine_hospice_and_bell_tower", "seed": 8699})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], AlpineVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := AlpineVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"granite"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 78, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating alpine voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var banner_id := int((bad_pal.groups[&"her_gules"] as Array)[0])
	(bad_entries[banner_id] as Array)[1] = 0.55
	var cloth_neg := AlpineVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying alpine hospice banner caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Wagon 18% Stall vs 2.2x Mule Train Arbitrage

func _gate_g2_chronicle_wagon_stall_vs_mule_train_arbitrage() -> void:
	print("\n[Gate G2] Live Chronicle Alpine Passes, Wheelwright 18% Cliff Stall vs Pack-Mule 2.2x Silk & Milanese Plate Arbitrage")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 2, "alpine", 1440 * 300)
	wth.set_weather_override("snow", "Winter", 9, 80, 220, -110, 5200, 120)

	var wheel := WheelwrightCarriageSim.new(WORLD_SEED + 2, 1440 * 300, 114)
	wheel.bind_chronicle(ch)

	var stables := StablesFalconrySim.new(WORLD_SEED + 2, 1440 * 300, 114)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Muleteer Giovanni", "Aosta Mule Guild", "imperial", 3800, 94001)
	stables.acquire_foundation_companion(0, "palfrey", "male", "Bernina Surefoot", {}, {})

	var tex := TextileSumptuarySim.new(WORLD_SEED + 2, 1440 * 300, 114)
	tex.bind_chronicle(ch)
	tex.join_slot(0, 94001, "Muleteer Giovanni", 3800, "imperial")
	(tex.slots[0] as Dictionary)["raw_silk_hanks"] = 12

	var arm := RoyalArmourySim.new(WORLD_SEED + 2, 1440 * 300, 114)
	arm.bind_chronicle(ch)
	arm.join_slot(0, 94001, "Muleteer Giovanni", 3800, "forgefolk")

	var ledger := ItemLedger.new(null, WORLD_SEED + 2, 114, 1440 * 300)
	ledger.join_player(0, 94001, "Muleteer Giovanni", "Aosta Foothill Gate", "imperial", 3800)

	var sim := AlpineHospiceSim.new(WORLD_SEED + 2, 1440 * 300, 114)
	sim.attach_weather_sim(wth)
	sim.attach_wheelwright_sim(wheel)
	sim.attach_stables_sim(stables)
	sim.attach_textile_sim(tex)
	sim.attach_armoury_sim(arm)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.join_slot(0, 94001, "Muleteer Giovanni", 3800)

	var rot_ok := true
	for rid: int in sim.list_realm_ids():
		var rdict := sim.get_realm(rid)
		if not bool(HeraldryGenerator.validate_arms(rdict["arms"] as Dictionary).get("rule_of_tincture_ok", false)):
			rot_ok = false

	var pid_bernard := sim.get_pass_id_by_slug("great_st_bernard_pass")
	var pid_simplon := sim.get_pass_id_by_slug("simplon_armourers_col")
	var p_bernard := sim.get_pass(pid_bernard)

	_check(bool(sync_r["ok"]) and sim.chronicle_bound and sim.list_pass_ids().size() == 3 \
			and int(p_bernard["altitude_m"]) >= 2400 and int(p_bernard["grade_pct"]) == 18 and rot_ok,
		"G2.1: Live C++ Chronicle anchors 3 snow-capped 2,400m alpine passes (18% switchbacks) with 100% RoT heraldry",
		"passes=%d alt=%dm grade=%d%% rot=%s" % [sim.list_pass_ids().size(), int(p_bernard["altitude_m"]), int(p_bernard["grade_pct"]), str(rot_ok)])

	# G2.2 NegControl: Heavy wheeled Wheelwright freight-wagon stalls on icy 18% cliff switchback!
	var wag_r := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_bernard, "cargo_kind": "italian_silk_bales", "packs_count": 6, "transport_mode": "wheeled_wagon"
	})
	_check((not bool(wag_r["ok"])) and String(wag_r["error"]) == "wagon_axle_cliff_blocked" \
			and bool(wag_r["wagon_axle_cliff_blocked"]) and bool(wag_r["wheelwright_coupled"]) \
			and int(wag_r["packs_delivered"]) == 0 and int(wag_r["arbitrage_profit_cp"]) == 0 \
			and not nf.get_toasts(0).is_empty(),
		"G2.2 NegControl: Live WheelwrightCarriageSim freight-wagon stalls on icy 18% switchback (`wagon_axle_cliff_blocked`, 0 packs!)",
		"grade=%d%% oxen_req=%d" % [int(wag_r["grade_pct"]), int(wag_r["wain_oxen_required"])])

	# G2.3: Sure-Footed Pack-Mule Train hauls Italian Silk Bales (`TextileSumptuarySim`) for exact 2.2x arbitrage + $i64 Charter!
	var pre_silk := int((tex.get_slot_state(0))["raw_silk_hanks"])
	var silk_r := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_bernard, "cargo_kind": "italian_silk_bales", "packs_count": 6, "transport_mode": "pack_mule_train"
	})
	var post_silk := int((tex.get_slot_state(0))["raw_silk_hanks"])
	var charter_item := ledger.get_item(0, int(silk_r["charter_item_id"]))
	_check(bool(silk_r["ok"]) and (not bool(silk_r["wagon_axle_cliff_blocked"])) \
			and int(silk_r["arbitrage_mult_bp"]) == 22000 and int(silk_r["lowland_value_cp"]) == 600 \
			and int(silk_r["high_pass_sale_cp"]) == 1320 and int(silk_r["arbitrage_profit_cp"]) == 600 \
			and bool(silk_r["stables_coupled"]) and bool(silk_r["textile_coupled"]) \
			and post_silk == pre_silk - 6 and charter_item != null and charter_item.promoted \
			and charter_item.display_name == "Trans-Alpine Mule Guild Charter" \
			and int(silk_r["charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G2.3: Sure-Footed Pack-Mule Train scales 18% icy cliff hauling TextileSumptuarySim silk for exact 2.2x arbitrage (+600 cp) & $i64 Charter!",
		"silk=%d->%d sale=%d cp mult=%d bp" % [pre_silk, post_silk, int(silk_r["high_pass_sale_cp"]), int(silk_r["arbitrage_mult_bp"])])

	# G2.4: Milanese Plate Armour (`RoyalArmourySim`) trans-alpine pack-mule train crossing!
	var arm_r := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid_simplon, "cargo_kind": "milanese_plate_armour", "packs_count": 4, "transport_mode": "pack_mule_train"
	})
	_check(bool(arm_r["ok"]) and bool(arm_r["armoury_coupled"]) and int(arm_r["arbitrage_mult_bp"]) == 22000 \
			and int(arm_r["high_pass_sale_cp"]) == 1320 and int(arm_r["arbitrage_profit_cp"]) == 632,
		"G2.4: Pack-Mule Train hauls RoyalArmourySim Milanese plate armour across Simplon Col at exact 2.2x luxury arbitrage!",
		"packs=%d sale=%d cp net=+%d cp" % [int(arm_r["packs_delivered"]), int(arm_r["high_pass_sale_cp"]), int(arm_r["arbitrage_profit_cp"])])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G2.5: Trans-Alpine mule arbitrage settlement conserves copper with exact 0 cp drift",
		"drift=%d cp profit=%d cp" % [int(bal["drift_cp"]), int(bal["total_arbitrage_profit_cp"])])

	_digest_parts.append(["g2_mules", sim.state_hash(), int(silk_r["high_pass_sale_cp"]), int(arm_r["arbitrage_profit_cp"])])


# ===================================================================== Gate G3: Live WeatherClimateSim + MatterSim Blizzard vs Hospice Hearth

func _gate_g3_live_weather_and_mattersim_blizzard_vs_hospice_hearth() -> void:
	print("\n[Gate G3] Live WeatherClimateSim (-18°C, 12m Whiteout) & Live C++ MatterSim Frostbite Collapse vs Granite Hospice Hearth (+21°C)")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 3, "alpine", 1440 * 305)
	wth.set_weather_override("blizzard", "Winter", 18, 95, 310, -180, 9600, 12)

	var sim := AlpineHospiceSim.new(WORLD_SEED + 3, 1440 * 305, 114)
	sim.attach_weather_sim(wth)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 95001, "Pilgrim Anselm", 3800)

	var pid := sim.get_pass_id_by_slug("great_st_bernard_pass")

	# G3.1 NegControl: Exposed to -18°C blizzard whiteout (12m vis) -> live MatterSim core < 12.0°C -> `alpine_frostbite_collapse`!
	var exp_r := sim.submit_command(0, &"alpine_shelter_hospice_hearth", {
		"pass_id": pid, "take_hospice_shelter": false, "ring_fog_bell": false
	})
	var exp_probe: Dictionary = exp_r.get("matter_probe", {})
	_check((not bool(exp_r["ok"])) and String(exp_r["error"]) == "alpine_frostbite_collapse" \
			and bool(exp_r["alpine_frostbite_collapse"]) and (not bool(exp_r["hospice_hearth_safe"])) \
			and int(exp_r["ambient_temp_dc"]) == -180 and int(exp_r["visibility_m"]) == 12 \
			and int(exp_r["pilgrim_core_temp_dc"]) < AlpineHospiceSim.FROSTBITE_COLLAPSE_THRESHOLD_DC \
			and not nf.get_toasts(0).is_empty(),
		"G3.1 NegControl: Exposed -18°C whiteout (12m vis) chills live MatterSim pilgrim < 12°C -> `alpine_frostbite_collapse`!",
		"ambient=%.1f°C core=%.1f°C raw_matter=%.1f°C" % [
			float(int(exp_r["ambient_temp_dc"])) / 10.0, float(int(exp_r["pilgrim_core_temp_dc"])) / 10.0,
			float(int(exp_probe["matter_exposed_raw_dc"])) / 10.0])

	# G3.2: Ringing Bronze Fog-Bell & taking shelter beside Granite Hospice Hearth sustains >= +21.0°C (0 frostbite)!
	var shl_r := sim.submit_command(0, &"alpine_shelter_hospice_hearth", {
		"pass_id": pid, "take_hospice_shelter": true, "ring_fog_bell": true
	})
	var shl_probe: Dictionary = shl_r.get("matter_probe", {})
	_check(bool(shl_r["ok"]) and bool(shl_r["hospice_hearth_safe"]) and (not bool(shl_r["alpine_frostbite_collapse"])) \
			and int(shl_r["pilgrim_core_temp_dc"]) >= AlpineHospiceSim.HOSPICE_HEARTH_SAFE_MIN_DC \
			and bool(shl_r["ring_fog_bell"]) and sim.verify_accounting_balance()["ok"],
		"G3.2: Bronze Fog-Bell & Granite St. Bernard Hospice Hearth sustain live MatterSim >= +21.0°C (0 frostbite, 0 cp drift)!",
		"hearth=%.1f°C raw_matter=%.1f°C alms=%d cp" % [
			float(int(shl_r["pilgrim_core_temp_dc"])) / 10.0, float(int(shl_probe["matter_hearth_raw_dc"])) / 10.0,
			int(shl_r["alms_paid_cp"])])

	# G3.3: Direct live C++ MatterSim blizzard-vs-hearth probe bit-determinism check!
	var mp1 := AlpineHospiceSim.run_blizzard_hearth_matter_probe(-180, true)
	var mp2 := AlpineHospiceSim.run_blizzard_hearth_matter_probe(-180, true)
	_check(bool(mp1["ok"]) and RealmRng.canonical_json(mp1) == RealmRng.canonical_json(mp2),
		"G3.3: Live C++ MatterSim -18°C blizzard vs granite hospice hearth probe is 100% bit-deterministic",
		"steps=%d exposed=%.1f°C hearth=%.1f°C" % [
			(mp1["temp_curve_dc"] as Array).size(), float(int(mp1["exposed_final_dc"])) / 10.0,
			float(int(mp1["hearth_final_dc"])) / 10.0])

	var delta_dc := int(shl_r["pilgrim_core_temp_dc"]) - int(exp_r["pilgrim_core_temp_dc"])
	_check(delta_dc >= 120,
		"G3.4: Granite Hospice Hearth delivers >= +12.0°C survival thermal margin over exposed alpine blizzard",
		"margin=+%.1f°C" % (float(delta_dc) / 10.0))

	_digest_parts.append(["g3_blizzard", sim.state_hash(), int(exp_r["pilgrim_core_temp_dc"]), int(shl_r["pilgrim_core_temp_dc"])])


# ===================================================================== Gate G4: Rescue Mastiffs (`StablesFalconrySim`) + `MonasticAbbeySim` Renown

func _gate_g4_rescue_mastiffs_fog_bell_and_monastic_abbey_renown() -> void:
	print("\n[Gate G4] Trained Alpine Rescue Mastiffs (StablesFalconrySim), Bronze Fog-Bell & +1500 bp MonasticAbbeySim Renown")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 4, "alpine", 1440 * 308)
	wth.set_weather_override("blizzard", "Winter", 20, 95, 320, -180, 9600, 12)

	var stables := StablesFalconrySim.new(WORLD_SEED + 4, 1440 * 308, 114)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Prior Bernard", "St. Bernard Kennels", "imperial", 3800, 96001)
	var hound_r := stables.acquire_foundation_companion(0, "scent_hound", "male", "Barry of St. Bernard", {"courage_bp": 9400, "stamina_bp": 9200}, {})
	var hound_id := int((hound_r["companion"] as Dictionary)["companion_id"])
	var pre_bond := int(stables.get_companion(hound_id)["bond_bp"])

	var abbey := MonasticAbbeySim.new(WORLD_SEED + 4, 1440 * 308, 114)
	abbey.sync_from_chronicle(ch)
	abbey.register_slot(0, "Prior Bernard", "Alpine Hospice Prior", "imperial", 3800, 96001)
	var abbey_id := abbey.list_abbey_ids()[0]
	var pre_piety := int(abbey.get_abbey(abbey_id)["piety_bp"])

	var ledger := ItemLedger.new(null, WORLD_SEED + 4, 114, 1440 * 308)
	ledger.join_player(0, 96001, "Prior Bernard", "Aosta Foothill Gate", "imperial", 3800)

	var sim := AlpineHospiceSim.new(WORLD_SEED + 4, 1440 * 308, 114)
	sim.attach_weather_sim(wth)
	sim.attach_stables_sim(stables)
	sim.attach_abbey_sim(abbey)
	sim.attach_item_ledger(ledger)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 96001, "Prior Bernard", 3800)

	var pid := sim.get_pass_id_by_slug("great_st_bernard_pass")

	# G4.1 NegControl: Searching 12 m whiteout WITHOUT Rescue Mastiffs fails!
	var no_dog := sim.submit_command(0, &"alpine_ring_bell_and_rescue", {
		"pass_id": pid, "dispatch_rescue_mastiffs": false, "ring_fog_bell": true
	})
	_check((not bool(no_dog["ok"])) and String(no_dog["error"]) == "whiteout_search_failed_no_hounds" \
			and (not bool(no_dog["rescue_hound_pilgrim_saved"])) and int(no_dog["survival_bp"]) == 2500 \
			and int(no_dog["abbey_renown_delta_bp"]) == 0,
		"G4.1 NegControl: Searching 12m whiteout without Rescue Mastiffs fails (`whiteout_search_failed_no_hounds`, 25% survival!)",
		"survival=%d bp vis=%dm" % [int(no_dog["survival_bp"]), int(no_dog["visibility_m"])])

	# G4.2: Dispatching trained Alpine Rescue Mastiffs locates buried pilgrims -> 100% survival, +1500 bp Abbey Renown & $i64 Pedigree!
	var dog_ok := sim.submit_command(0, &"alpine_ring_bell_and_rescue", {
		"pass_id": pid, "dispatch_rescue_mastiffs": true, "ring_fog_bell": true
	})
	var ped_item := ledger.get_item(0, int(dog_ok["pedigree_item_id"]))
	_check(bool(dog_ok["ok"]) and bool(dog_ok["rescue_hound_pilgrim_saved"]) \
			and int(dog_ok["survival_bp"]) == 10000 and int(dog_ok["abbey_renown_delta_bp"]) == 1500 \
			and bool(dog_ok["stables_coupled"]) and bool(dog_ok["abbey_coupled"]) \
			and String(dog_ok["mastiff_name"]) == "Barry of St. Bernard" \
			and ped_item != null and ped_item.promoted \
			and ped_item.display_name == "Champion Alpine Rescue Mastiff Pedigree" \
			and int(dog_ok["pedigree_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G4.2: Alpine Rescue Mastiffs + Fog-Bell save buried pilgrims (100% survival, +1500 bp Abbey Renown & $i64 Pedigree!)",
		"hound='%s' saved=%d renown=+%d bp" % [String(dog_ok["mastiff_name"]), int(dog_ok["pilgrims_saved"]), int(dog_ok["abbey_renown_delta_bp"])])

	# G4.3: Verify live mutation inside attached StablesFalconrySim & MonasticAbbeySim + exact 0 cp drift!
	var post_bond := int(stables.get_companion(hound_id)["bond_bp"])
	var post_tracks := int(stables.get_slot_state(0)["hound_tracks_completed"])
	var post_piety := int(abbey.get_abbey(abbey_id)["piety_bp"])
	var bal := sim.verify_accounting_balance()
	_check(post_bond > pre_bond and post_tracks == 1 and post_piety == pre_piety + 1500 \
			and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G4.3: Live StablesFalconrySim bond/tracks & MonasticAbbeySim piety (+1500 bp) coupled cleanly with 0 cp drift!",
		"bond=%d->%d abbey_piety=%d->%d drift=%d cp" % [pre_bond, post_bond, pre_piety, post_piety, int(bal["drift_cp"])])

	_digest_parts.append(["g4_mastiffs", sim.state_hash(), post_piety, post_bond])


# ===================================================================== Gate G5: Live MatterSim Cornice Slab Avalanche vs Stone Deflection Wedges

func _gate_g5_live_mattersim_cornice_avalanche_vs_deflection_wedges() -> void:
	print("\n[Gate G5] Live C++ MatterSim Overhanging Snow Cornice Slab Avalanche vs Triangular Stone Deflection Wedges")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var sim := AlpineHospiceSim.new(WORLD_SEED + 5, 1440 * 310, 114)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 97001, "Pass Engineer Conrad", 3800)

	var pid := sim.get_pass_id_by_slug("gotthard_devils_bridge_pass")

	# G5.1 NegControl: Overloaded snow cornice (>= 8500 bp) + acoustic shock on UNPROTECTED road -> `slab_avalanche_burial`!
	var bury_r := sim.submit_command(0, &"alpine_trigger_or_deflect_avalanche", {
		"pass_id": pid, "cornice_load_bp": 9200, "build_deflection_wedges": false, "trigger_shock": true
	})
	var blocked_mule := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid, "cargo_kind": "italian_silk_bales", "packs_count": 4, "transport_mode": "pack_mule_train"
	})
	_check((not bool(bury_r["ok"])) and String(bury_r["error"]) == "slab_avalanche_burial" \
			and bool(bury_r["slab_avalanche_burial"]) and bool(bury_r["pass_blocked"]) \
			and (not bool(bury_r["avalanche_wedge_deflected"])) and int(bury_r["road_burial_cells"]) > 0 \
			and (not bool(blocked_mule["ok"])) and String(blocked_mule["error"]) == "pass_blocked_by_avalanche",
		"G5.1 NegControl: Overhanging cornice (9200 bp) shock buries unprotected MatterSim road (`slab_avalanche_burial`, blocks pass!)",
		"road_snow=%d cells cargo_loss=%d cp" % [int(bury_r["road_burial_cells"]), int(bury_r["cargo_loss_cp"])])

	# G5.2: Engineering Triangular Stone Avalanche Deflection Wedges splits snow slide into chutes -> 0 road burial, pass OPEN!
	var defl_r := sim.submit_command(0, &"alpine_trigger_or_deflect_avalanche", {
		"pass_id": pid, "cornice_load_bp": 9200, "build_deflection_wedges": true, "trigger_shock": true
	})
	var open_mule := sim.submit_command(0, &"alpine_dispatch_mule_train", {
		"pass_id": pid, "cargo_kind": "italian_silk_bales", "packs_count": 4, "transport_mode": "pack_mule_train"
	})
	_check(bool(defl_r["ok"]) and bool(defl_r["avalanche_wedge_deflected"]) and (not bool(defl_r["slab_avalanche_burial"])) \
			and (not bool(defl_r["pass_blocked"])) and int(defl_r["road_burial_cells"]) == 0 \
			and int(defl_r["deflected_chute_cells"]) > 0 and bool(open_mule["ok"]),
		"G5.2: Triangular stone Avalanche Deflection Wedges split MatterSim powder into side chutes (0 road burial, pass OPEN!)",
		"road_snow=%d deflected=%d cells wedge_cost=%d cp" % [
			int(defl_r["road_burial_cells"]), int(defl_r["deflected_chute_cells"]), int(defl_r["wedge_cost_cp"])])

	# G5.3: Direct live C++ MatterSim avalanche wedge probe bit-determinism check!
	var ap1 := AlpineHospiceSim.run_avalanche_wedge_matter_probe(9200, true, true)
	var ap2 := AlpineHospiceSim.run_avalanche_wedge_matter_probe(9200, true, true)
	_check(bool(ap1["ok"]) and RealmRng.canonical_json(ap1) == RealmRng.canonical_json(ap2),
		"G5.3: Live C++ MatterSim overhanging cornice & stone wedge powder probe is 100% bit-deterministic",
		"road=%d deflected=%d" % [int(ap1["road_burial_cells"]), int(ap1["deflected_chute_cells"])])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G5.4: Avalanche burial loss & stone deflection wedge engineering keep exact 0 cp drift",
		"drift=%d cp" % int(bal["drift_cp"]))

	_digest_parts.append(["g5_avalanche", sim.state_hash(), int(bury_r["road_burial_cells"]), int(defl_r["deflected_chute_cells"])])


# ===================================================================== Gate G6: Hospice Patents & Pass Extortion / Alms Theft Law

func _gate_g6_hospice_patents_and_pass_extortion_alms_theft_law() -> void:
	print("\n[Gate G6] 3 Promoted $i64 Alpine Deeds vs Pass Toll-Extortion & Hospice Alms-Box Theft Law (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var abbey := MonasticAbbeySim.new(WORLD_SEED + 6, 1440 * 312, 114)
	abbey.sync_from_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED + 6, 114, 1440 * 312)
	ledger.join_player(0, 98001, "Prior Anselm", "Aosta Foothill Gate", "imperial", 4200)
	ledger.join_player(1, 98002, "Bailiff Malpas", "Aosta Foothill Gate", "hearthfolk", 4200)

	var sim := AlpineHospiceSim.new(WORLD_SEED + 6, 1440 * 312, 114)
	sim.attach_abbey_sim(abbey)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 98001, "Prior Anselm", 4200)
	sim.join_slot(1, 98002, "Bailiff Malpas", 4200)

	var pid := sim.get_pass_id_by_slug("great_st_bernard_pass")

	# G6.1: Compliant Slot 0 earns ALL 3 promoted $i64 ItemLedger deeds!
	var end_r := sim.submit_command(0, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "endow_hospice_alms"})
	var dog_r := sim.submit_command(0, &"alpine_ring_bell_and_rescue", {"pass_id": pid, "dispatch_rescue_mastiffs": true, "ring_fog_bell": true})
	var mul_r := sim.submit_command(0, &"alpine_dispatch_mule_train", {"pass_id": pid, "cargo_kind": "italian_silk_bales", "packs_count": 4, "transport_mode": "pack_mule_train"})

	var it_pat := ledger.get_item(0, int(end_r["prior_patent_item_id"]))
	var it_ped := ledger.get_item(0, int(dog_r["pedigree_item_id"]))
	var it_chr := ledger.get_item(0, int(mul_r["charter_item_id"]))
	_check(bool(end_r["ok"]) and bool(dog_r["ok"]) and bool(mul_r["ok"]) \
			and it_pat != null and it_pat.promoted and it_pat.display_name == "St. Bernard Hospice Prior Patent" \
			and it_ped != null and it_ped.promoted and it_ped.display_name == "Champion Alpine Rescue Mastiff Pedigree" \
			and it_chr != null and it_chr.promoted and it_chr.display_name == "Trans-Alpine Mule Guild Charter" \
			and int(end_r["prior_patent_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(dog_r["pedigree_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(mul_r["charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G6.1: Compliant patron earns ALL 3 promoted $i64 ItemLedger deeds (Prior Patent, Mastiff Pedigree, Mule Guild Charter)",
		"items=%d pat=0x%s" % [ledger.list_items(0).size(), RealmRng.to_hex64(int(end_r["prior_patent_item_id"])).left(10)])

	# G6.2 Legal NegControl 1: Corrupt pass-warden levies double-pass toll -> TrialSim `alpine_pass_extortion_fined` (380 cp fine + Hospice restitution + Mountain Prior Proclamation!)
	var pre_vault := sim.hospice_alms_vault_cp
	var ext_r := sim.submit_command(1, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "extort_double_pass_toll"})
	var ts1_a := tsim.get_slot_status(1)
	var s1_toasts := nf.get_toasts(1)
	_check(bool(ext_r["ok"]) and String(ext_r["charge"]) == "alpine_pass_extortion_fined" \
			and int(ext_r["fine_assessed_cp"]) == 380 and int(ext_r["fine_paid_cp"]) == 380 \
			and int(ext_r["restitution_to_hospice_cp"]) == 220 \
			and sim.hospice_alms_vault_cp == pre_vault + 220 \
			and bool(ts1_a["wanted"]) and int(ts1_a["bounty_cp"]) == 380 \
			and String(ext_r["proclamation"]).contains("MOUNTAIN PRIOR PROCLAMATION") \
			and not s1_toasts.is_empty(),
		"G6.2 NegControl 1: Double-pass toll extortion triggers TrialSim `alpine_pass_extortion_fined` (380 cp fine, 220 cp Hospice restitution, Proclamation!)",
		"fine=%d cp restitution=%d cp trial_bounty=%d cp" % [int(ext_r["fine_paid_cp"]), int(ext_r["restitution_to_hospice_cp"]), int(ts1_a["bounty_cp"])])

	# G6.3 Legal NegControl 2: Pilfering Hospice Pilgrim Alms-Box -> second TrialSim conviction + restitution!
	var thf_r := sim.submit_command(1, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "pilfer_hospice_alms_box"})
	var ts1_b := tsim.get_slot_status(1)
	_check(bool(thf_r["ok"]) and String(thf_r["charge"]) == "alpine_pass_extortion_fined" \
			and int(thf_r["fine_paid_cp"]) == 380 and int(ts1_b["bounty_cp"]) == 760,
		"G6.3 NegControl 2: Hospice Pilgrim Alms-Box theft prosecuted via TrialSim (`alpine_pass_extortion_fined`, cumulative 760 cp bounty!)",
		"cumulative_bounty=%d cp" % int(ts1_b["bounty_cp"]))

	# G6.4: Lawful pass-warden audit awards Crown stipend & global copper accounting stays exact 0 cp drift!
	var cert_r := sim.submit_command(0, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "certify_lawful_pass_toll"})
	var bal := sim.verify_accounting_balance()
	_check(bool(cert_r["ok"]) and int(cert_r["stipend_cp"]) == AlpineHospiceSim.CROWN_WARDEN_STIPEND_CP \
			and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G6.4: Lawful pass-warden toll certification awards stipend & global copper accounting maintains exact 0 cp drift",
		"hospice_vault=%d cp fines=%d cp restitution=%d cp drift=%d cp" % [
			int(bal["hospice_alms_vault_cp"]), int(bal["total_fines_collected_cp"]),
			int(bal["total_restitution_cp"]), int(bal["drift_cp"])])

	_digest_parts.append(["g6_pass_law", sim.state_hash(), int(ts1_b["bounty_cp"]), int(bal["hospice_alms_vault_cp"])])


# ===================================================================== Gate G7: 2P Co-op Isolation, Format-3 .rlmsav & Static Hygiene

func _gate_g7_2p_coop_isolation_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G7] Strict 2P Co-op GameSession/PlayerSlots Isolation, Lossless $i64 Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(114)
	var session := GameSession.new(WORLD_SEED + 7, "alpine-2p-coop", true)
	var sl0 := session.slots.join(99001, 0, 0)
	var sl1 := session.slots.join(99002, 0, 1)
	session.notice_feed.register_slot(sl0)
	session.notice_feed.register_slot(sl1)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = session.notice_feed
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 114, 1440 * 300)
	ledger.join_player(sl0, 99001, "Prior Clara", "Aosta Foothill Gate", "imperial", 4200)
	ledger.join_player(sl1, 99002, "Warden Malpas", "Aosta Foothill Gate", "hearthfolk", 4200)

	var sim := AlpineHospiceSim.new(WORLD_SEED + 7, 1440 * 300, 114)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(session.notice_feed)
	sim.sync_from_chronicle(ch)
	sim.join_slot(sl0, 99001, "Prior Clara", 4200)
	sim.join_slot(sl1, 99002, "Warden Malpas", 4200)

	var pid := sim.get_pass_id_by_slug("great_st_bernard_pass")

	# Slot 0: Lawful hospice patronage, mastiff rescue & mule train!
	var end0 := sim.submit_command(sl0, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "endow_hospice_alms"})
	var dog0 := sim.submit_command(sl0, &"alpine_ring_bell_and_rescue", {"pass_id": pid, "dispatch_rescue_mastiffs": true, "ring_fog_bell": true})
	var mul0 := sim.submit_command(sl0, &"alpine_dispatch_mule_train", {"pass_id": pid, "cargo_kind": "italian_silk_bales", "packs_count": 4, "transport_mode": "pack_mule_train"})

	# Slot 1: Corrupt double-pass toll extortion & alms-box theft!
	sim.submit_command(sl1, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "extort_double_pass_toll"})
	sim.submit_command(sl1, &"alpine_audit_pass_toll", {"pass_id": pid, "action": "pilfer_hospice_alms_box"})

	var st0 := sim.get_slot_state(sl0)
	var st1 := sim.get_slot_state(sl1)
	var tr0 := tsim.get_slot_status(sl0)
	var tr1 := tsim.get_slot_status(sl1)

	_check(int(st0["extortion_convictions"]) == 0 and int(st0["prior_patent_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(st0["mastiff_pedigree_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(st0["mule_charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and (not bool(tr0["wanted"])) and int(tr0["bounty_cp"]) == 0 and ledger.list_items(sl0).size() == 3 \
			and int(st1["extortion_convictions"]) == 2 and int(st1["prior_patent_item_id"]) == 0 \
			and bool(tr1["wanted"]) and int(tr1["bounty_cp"]) == 760 \
			and ledger.list_items(sl1).is_empty() and sim.verify_accounting_balance()["ok"],
		"G7.1: Strict 2P Co-op isolation — Slot 0 Lawful Prior (0 bounty, 3 $i64 deeds) vs Slot 1 Extortionist (760 cp bounty, 0 deeds, 0 bleed!)",
		"s0_bounty=%d s0_items=%d | s1_bounty=%d s1_items=%d" % [
			int(tr0["bounty_cp"]), ledger.list_items(sl0).size(), int(tr1["bounty_cp"]), ledger.list_items(sl1).size()])

	# G7.2: Lossless $i64 export_state_dict / import_state_dict round-trip & tamper checksum rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := AlpineHospiceSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["hospice_alms_vault_cp"] = 9999999
	var imp_bad := AlpineHospiceSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 7 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G7.2: export_state_dict / import_state_dict lossless $i64 round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# G7.3: SaveGame Format-3 `.rlmsav` binary envelope round-trip (`TRVL` + `LDGR`) with literal "$i64" & corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://alpine_format3_test.rlmsav"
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

	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 7, 114, 1440 * 300)
	var unp := AlpineHospiceSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_rt: AlpineHospiceSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := AlpineHospiceSim.unpack_format3_envelope(bad_magic)
	var r_bc := AlpineHospiceSim.unpack_format3_envelope(bad_crc)

	var pat_id := int(end0["prior_patent_item_id"])
	var ped_id := int(dog0["pedigree_item_id"])
	var chr_id := int(mul0["charter_item_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and bool(unp["ledger_restored"]) and ledger_rt.get_item(0, pat_id) != null \
		and ledger_rt.get_item(0, ped_id) != null and ledger_rt.get_item(0, chr_id) != null \
		and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 7 \
		and sim_rt.passes.has(pid) and bool(sim_rt.verify_accounting_balance()["ok"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.3: SaveGame Format-3 .rlmsav lossless $i64 round-trip (TRVL+LDGR) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.4: Static Hygiene Scan across ALL scripts in game/travel/alpine/**
	var files := _list_gd_files("res://travel/alpine")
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

	_digest_parts.append(["g7_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(pid), RealmRng.to_hex64(pat_id)])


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
