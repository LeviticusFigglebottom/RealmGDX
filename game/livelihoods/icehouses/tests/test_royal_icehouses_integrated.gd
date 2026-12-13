extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Royal Ice-Houses,
## Winter River-Ice Harvesting, Sawdust Cold-Chain Preservation & Summer Court Sorbetto
## natively inside `game/livelihoods/icehouses/`.
##
## Run TWICE for 100% bit-identical SHA-256 ICEHOUSE_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/icehouses/tests/test_royal_icehouses_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8989898989898989  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL ROYAL ICE-HOUSES, COLD-CHAIN & SUMMER COURT SORBETTO GATE SUITE ===")

	RoyalIcehouseSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_winter_harvest_and_mattersim_summer_melt()
	_gate_g3_mattersim_salt_ice_sorbetto_and_dynasty_prestige()
	_gate_g4_cold_chain_freshness_and_tainted_ice_seizure()
	_gate_g5_2p_coop_session_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("ICEHOUSE_DIGEST=%s" % digest)
	print("=== ROYAL ICE-HOUSES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 124) -> Object:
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
	print("\n[Gate G1] 5 Slot-Scoped Ice-House CommandOps & 4 Winter/Summer Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalIcehouseSim.ICEHOUSE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"icehouse_churn_royal_sorbetto", {"site_id": 1})
	var bad_type := CommandOps.check_args(&"icehouse_saw_winter_ice", {
		"site_id": 1, "water_source": "upstream_spring_lake", "sled_count": "not_an_int", "ice_depth_cm": 22,
	})
	_check(cmds_ok and RoyalIcehouseSim.ICEHOUSE_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Ice-House CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [RoyalIcehouseSim.ICEHOUSE_COMMANDS.size(), bad_missing, bad_type])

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

	for i in IcehouseVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = IcehouseVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := IcehouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], IcehouseVoxelBuilder.GROUND_PAD_DEPTH)
			var res := IcehouseVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := IcehouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], IcehouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := IcehouseVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], IcehouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := IcehouseVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-42s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 winter/summer ice-house builds verified — shared palette < 255, 100%% RoT Heraldry & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying canopy/heraldic cloth MUST be caught!
	var nc_p := IcehouseVoxelBuilder.plan_for({"assembly_id": &"summer_court_sorbetto_and_iced_wine_loggia", "seed": 8999})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], IcehouseVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := IcehouseVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var ice_id: int = pal.groups[&"ice_crystal"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 68, nc_o.z + 94, ice_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, ice_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var canopy_id := int((bad_pal.groups[&"canopy_crimson"] as Array)[0])
	(bad_entries[canopy_id] as Array)[1] = 0.35
	var cloth_neg := IcehouseVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying loggia crimson canopy cloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Winter Sawing + Live MatterSim +35°C Heatwave Melt Curve (5 Gates)

func _gate_g2_chronicle_winter_harvest_and_mattersim_summer_melt() -> void:
	print("\n[Gate G2] Live Chronicle Anchoring, Weather Winter Sawing (>=18cm vs <8cm Breakthrough) & Live MatterSim +35°C Melt Curve")
	var ch := _make_live_chronicle(124)
	var nf := NoticeFeed.new(true)
	var sim := RoyalIcehouseSim.new(WORLD_SEED, 1440 * 14, 124)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()
	var kinds_seen := {}
	var all_rot_ok := true
	for sid: int in sids:
		var sd := sim.get_site(sid)
		kinds_seen[String(sd["site_kind"])] = true
		if not bool(sd.get("warden_rot_ok", false)):
			all_rot_ok = false

	_check(bool(b_res["ok"]) and sids.size() >= 3 and all_rot_ok \
			and kinds_seen.has("spring_ice_lake") and kinds_seen.has("royal_brick_icehouse") and kinds_seen.has("market_cold_cellar"),
		"G2.1: Live Chronicle bound across winter lakes, royal brick ice-houses & cold-chain cellars (100%% RoT banners)",
		"sites=%d kinds=%s rot=%s" % [sids.size(), str(kinds_seen.keys()), str(all_rot_ok)])

	sim.join_slot(0, 91001, "Royal Ice-Warden Edmund", 4800, "hearthfolk")
	var lake_id := sids[0]
	var vault_site_id := sids[1]

	# 1. Deep Winter WeatherClimateSim freeze (>= 18 cm) -> Clean Safe Sled Harvest!
	var w_winter := WeatherClimateSim.new(9911, "pine_upland", 1440 * 280, true)
	w_winter.set_weather_override("snow", "Winter", 15, 95, 310, -85, 5200, 180, 0)
	var w_depth := RoyalIcehouseSim.compute_lake_ice_depth_cm(w_winter, 14)
	var harv_ok := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": lake_id,
		"water_source": "upstream_spring_lake",
		"sled_count": 5,
		"ice_depth_cm": 0,  # auto-computed directly from live WeatherClimateSim!
		"freeze_days": 14,
	}, null, w_winter)
	_check(bool(harv_ok["ok"]) and bool(harv_ok["safe_ice_harvest"]) and int(harv_ok["ice_depth_cm"]) >= RoyalIcehouseSim.SAFE_ICE_DEPTH_CM \
			and int(harv_ok["blocks_harvested"]) == 60 and not bool(harv_ok["tainted"]),
		"G2.2: Winter river-ice harvest at >=18 cm fills sleds cleanly from live WeatherClimateSim freeze",
		"depth=%dcm (weather=%dcm) blocks=%d" % [int(harv_ok["ice_depth_cm"]), int(w_depth["depth_cm"]), int(harv_ok["blocks_harvested"])])

	# 2. Negative Control: Thin Thaw-Ice (< 8 cm) -> `thin_ice_sled_breakthrough`!
	var w_thaw := WeatherClimateSim.new(9912, "temperate_meadow", 1440 * 15, true)
	w_thaw.set_weather_override("clear", "Spring", 15, 60, 180, 65, 0, 720, 0)
	var harv_thin := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": lake_id,
		"water_source": "upstream_spring_lake",
		"sled_count": 2,
		"ice_depth_cm": 0,  # auto-computed from warm thaw WeatherClimateSim (< 8 cm)!
		"freeze_days": 5,
	}, null, w_thaw)
	var has_break_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("THIN ICE SLED BREAKTHROUGH"):
			has_break_toast = true
	_check(bool(harv_thin["ok"]) and (not bool(harv_thin["safe_ice_harvest"])) \
			and String(harv_thin["hazard"]) == "thin_ice_sled_breakthrough" \
			and int(harv_thin["ice_depth_cm"]) < RoyalIcehouseSim.THIN_ICE_BREAKTHROUGH_CM \
			and int(harv_thin["blocks_harvested"]) == 0 and has_break_toast,
		"G2.3 NegControl: Thin thaw-ice (<8 cm) triggers thin_ice_sled_breakthrough cargo loss & NoticeFeed alert",
		"depth=%dcm hazard=%s loss=%d cp" % [int(harv_thin["ice_depth_cm"]), String(harv_thin["hazard"]), int(harv_thin["breakthrough_loss_cp"])])

	# 3. Live C++ MatterSim +35°C August Heatwave: Earth-Mounded Sawdust Brick Ice-House (<= 2.0°C, >= 80% retained, 2.8x arbitrage!)
	var w_aug := WeatherClimateSim.new(9913, "temperate_meadow", 1440 * 135, true)
	w_aug.set_weather_override("heatwave", "Summer", 15, 70, 210, 350, 0, 760, 0)
	var v_sawdust := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": vault_site_id,
		"ice_lot_id": int(harv_ok["lot_id"]),
		"storage_kind": "earth_mounded_sawdust_vault",
		"ambient_heat_dc": 350,
		"sell_summer_arbitrage": true,
		"sell_blocks": 15,
	}, null, w_aug)
	_check(bool(v_sawdust["ok"]) and (not bool(v_sawdust["ice_melted_spoilage"])) \
			and int(v_sawdust["vault_temp_dc"]) <= RoyalIcehouseSim.VAULT_MAX_SAFE_TEMP_DC \
			and int(v_sawdust["ice_retained_bp"]) >= RoyalIcehouseSim.VAULT_MIN_RETENTION_BP \
			and int(v_sawdust["summer_arbitrage_mult_bp"]) == 28000 \
			and int(v_sawdust["arbitrage_revenue_cp"]) == 15 * 28,
		"G2.4: Live C++ MatterSim +35°C Earth-Mounded Sawdust Brick Ice-House holds <=2.0°C, retains >=80%% & captures 2.8x July arbitrage",
		"vault_temp=+%d.%d°C retained=%d.%d%% arb_rev=%d cp (28 cp/blk)" % [
			int(v_sawdust["vault_temp_dc"]) / 10, absi(int(v_sawdust["vault_temp_dc"]) % 10),
			int(v_sawdust["ice_retained_bp"]) / 100, (int(v_sawdust["ice_retained_bp"]) % 100) / 10,
			int(v_sawdust["arbitrage_revenue_cp"])])

	# 4. Negative Control: Live C++ MatterSim +35°C Uninsulated Stone Barn -> 100% melts into water (`ice_melted_spoilage = true`)!
	var harv_barn := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": lake_id, "water_source": "upstream_spring_lake", "sled_count": 3, "ice_depth_cm": 22,
	}, null, w_winter)
	var v_barn := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": vault_site_id,
		"ice_lot_id": int(harv_barn["lot_id"]),
		"storage_kind": "uninsulated_stone_barn",
		"ambient_heat_dc": 350,
	}, null, w_aug)
	var b_probe: Dictionary = v_barn.get("matter_probe", {})
	_check(bool(v_barn["ok"]) and bool(v_barn["ice_melted_spoilage"]) \
			and int(v_barn["ice_retained_bp"]) == 0 and int(v_barn["blocks_remaining"]) == 0 \
			and int(b_probe.get("remaining_ice_cells", 99)) == 0 and int(b_probe.get("melted_water_cells", 0)) > 0 \
			and int(v_barn["vault_temp_dc"]) >= 180,
		"G2.5 NegControl: Live C++ MatterSim +35°C Uninsulated Stone Barn melts 100%% ice into water (ice_melted_spoilage)",
		"barn_temp=+%d.%d°C ice_cells=%d water_cells=%d retained=%d%%" % [
			int(v_barn["vault_temp_dc"]) / 10, absi(int(v_barn["vault_temp_dc"]) % 10),
			int(b_probe.get("remaining_ice_cells", -1)), int(b_probe.get("melted_water_cells", 0)),
			int(v_barn["ice_retained_bp"]) / 100])

	_digest_parts.append([
		"g2_thermal",
		int(harv_ok["ice_depth_cm"]),
		int(harv_thin["ice_depth_cm"]),
		int(v_sawdust["vault_temp_dc"]),
		int(v_sawdust["ice_retained_bp"]),
		int(v_barn["vault_temp_dc"]),
		int(b_probe.get("melted_water_cells", 0)),
	])


# ===================================================================== Gate G3: Live MatterSim Salt-Ice Sorbetto (-14°C Silky vs 0°C Slush) & +2100 bp Dynasty Prestige (5 Gates)

func _gate_g3_mattersim_salt_ice_sorbetto_and_dynasty_prestige() -> void:
	print("\n[Gate G3] Live MatterSim Salt-Ice Sorbetto (-14°C Silky vs 0°C Slush), Saltworks + Chandlers + Viticulture + NobleDynasty (+2100 bp)")
	var ch := _make_live_chronicle(124)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 14)
	ledger.join_player(0, 92001, "Master Ice-Warden Helena", "Valcrest", "imperial", 6000)

	# Spin up real live coupled subsystems: SaltworksFisherySim, ChandlersPerfumerySim, ViticultureSim, NobleDynastySim, PlagueMedicineSim!
	var salt_sim := SaltworksFisherySim.new(WORLD_SEED + 1, 1440 * 14, 124)
	salt_sim.bind_chronicle(ch)
	salt_sim.join_slot(0, 92001, "Master Ice-Warden Helena", 3000, "imperial")
	var w_sun := WeatherClimateSim.new(9921, "temperate_meadow", 1440 * 120, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 75, 210, 340, 0, 800, 0)
	salt_sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": salt_sim.list_site_ids()[0], "method": "solar_pan", "brine_vats": 4}, null, w_sun)

	var chand_sim := ChandlersPerfumerySim.new(WORLD_SEED + 2, 1440 * 14, 124)
	chand_sim.bind_chronicle(ch)
	chand_sim.join_slot(0, 92001, "Master Ice-Warden Helena", 3000, "imperial")
	(chand_sim.slots[0] as Dictionary)["botanical_stock"]["damask_rose"] = 4
	chand_sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": chand_sim.workshop_order[0], "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var vit_sim := ViticultureSim.new(WORLD_SEED + 3, 1440 * 14, 124)
	vit_sim.bind_chronicle(ch)
	vit_sim.join_slot(0, 92001, "Master Ice-Warden Helena", 3000, "imperial")

	var dyn_sim := NobleDynastySim.new(WORLD_SEED + 4, 1440 * 14, 124)
	dyn_sim.join_slot(0, 92001, "Master Ice-Warden Helena", 3000, "imperial")
	var h_reg := dyn_sim.register_house({
		"name": "House Aurelian of the Summer Pavilion",
		"culture_id": "imperial",
		"owner_slot": 0,
		"prestige_bp": 6000,
	})
	var house_id := int(h_reg["house_id"])

	var plague_sim := PlagueMedicineSim.new(WORLD_SEED + 5, 1440 * 14, 124)
	plague_sim.bind_trade_network(ch)
	var town_id := plague_sim.list_town_ids()[0]
	(plague_sim.towns[town_id] as Dictionary)["sanitation_bp"] = 5000

	var sim := RoyalIcehouseSim.new(WORLD_SEED, 1440 * 14, 124)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_saltworks_sim(salt_sim)
	sim.attach_chandlers_sim(chand_sim)
	sim.attach_viticulture_sim(vit_sim)
	sim.attach_dynasty_sim(dyn_sim)
	sim.attach_plague_sim(plague_sim)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 92001, "Master Ice-Warden Helena", 6000, "imperial")

	var sids := sim.list_site_ids()
	var harv := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 4, "ice_depth_cm": 24,
	}, ledger)
	var vault := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(harv["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, ledger)
	var vid := int(vault["vault_id"])

	_check(int((salt_sim.slots[0] as Dictionary)["sea_salt_stock"]) > 0 \
			and int((chand_sim.slots[0] as Dictionary)["perfumes_distilled"]) >= 1 \
			and int(dyn_sim.get_house(house_id)["prestige_bp"]) == 6000,
		"G3.1: Real Saltworks rock-salt, Chandlers Damask rose-water, Viticulture cellar & NobleDynasty house live-coupled",
		"salt=%d perfumes=%d house_prestige=%d bp" % [
			int((salt_sim.slots[0] as Dictionary)["sea_salt_stock"]),
			int((chand_sim.slots[0] as Dictionary)["perfumes_distilled"]),
			int(dyn_sim.get_house(house_id)["prestige_bp"])])

	# 1. Rock-Salt + Crushed Ice Endothermic Bath -> Live MatterSim <= -12.0°C -> Silky Solid Sorbetto!
	var sorb_ok := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1],
		"vault_id": vid,
		"flavor_kind": "damask_rose_saffron",
		"use_rock_salt": true,
		"dynasty_house_id": house_id,
		"serve_iced_grand_cru": true,
	}, ledger)
	_check(bool(sorb_ok["ok"]) and bool(sorb_ok["sorbetto_frozen_silky"]) and (not bool(sorb_ok["sorbetto_melted_slush"])) \
			and int(sorb_ok["tub_temp_dc"]) <= RoyalIcehouseSim.SALT_BATH_MAX_TEMP_DC \
			and int(sorb_ok["sorbetto_solid_cells"]) >= 8 \
			and bool(sorb_ok["saltworks_salt_used"]) and bool(sorb_ok["chandlers_essence_used"]) \
			and bool(sorb_ok["viticulture_wine_chilled"]),
		"G3.2: Live C++ MatterSim Salt-Ice bath drops pewter tub <= -12.0°C & freezes Damask Rose-Saffron Sorbetto silky solid",
		"tub=%d.%d°C solid_cells=%d/12 saltworks=%s chandlers=%s viticulture=%s" % [
			int(sorb_ok["tub_temp_dc"]) / 10, absi(int(sorb_ok["tub_temp_dc"]) % 10),
			int(sorb_ok["sorbetto_solid_cells"]),
			str(sorb_ok["saltworks_salt_used"]), str(sorb_ok["chandlers_essence_used"]), str(sorb_ok["viticulture_wine_chilled"])])

	# 2. Live NobleDynastySim +2100 bp Prestige Boost & Promoted $i64 Sorbetto Churn + Silver Grand-Cru Ice-Cooler!
	var new_prestige := int(dyn_sim.get_house(house_id)["prestige_bp"])
	var churn_iid := int(sorb_ok["churn_item_id"])
	var cooler_iid := int(sorb_ok["cooler_item_id"])
	var churn_item := ledger.get_item(0, churn_iid)
	var cooler_item := ledger.get_item(0, cooler_iid)
	_check(bool(sorb_ok["dynasty_coupled"]) and int(sorb_ok["prestige_delta_bp"]) == 2100 and new_prestige == 8100 \
			and churn_iid > RealmRng.MAX_JSON_SAFE_INT and churn_item != null and churn_item.promoted \
			and cooler_iid > RealmRng.MAX_JSON_SAFE_INT and cooler_item != null and cooler_item.promoted,
		"G3.3: July Royal Summer Sorbetto Pavilion boosts live NobleDynastySim prestige +2100 bp & mints $i64 Churn & Cooler",
		"prestige=6000->%d bp churn=$i64:%s cooler=$i64:%s" % [
			new_prestige, RealmRng.to_hex64(churn_iid), RealmRng.to_hex64(cooler_iid)])

	# 3. Negative Control: Pure Unsalted 0°C Ice -> `sorbetto_melted_slush` (0 frozen solid cells, 0 dynasty prestige)!
	var sorb_slush := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1],
		"vault_id": vid,
		"flavor_kind": "damask_rose_saffron",
		"use_rock_salt": false,
		"dynasty_house_id": house_id,
	}, ledger)
	_check(bool(sorb_slush["ok"]) and bool(sorb_slush["sorbetto_melted_slush"]) and (not bool(sorb_slush["sorbetto_frozen_silky"])) \
			and int(sorb_slush["tub_temp_dc"]) >= 0 and int(sorb_slush["sorbetto_solid_cells"]) == 0 \
			and int(sorb_slush["prestige_delta_bp"]) == 0 and int(dyn_sim.get_house(house_id)["prestige_bp"]) == 8100,
		"G3.4 NegControl: Unsalted 0°C ice bath yields sorbetto_melted_slush (0 solid cells, 0 prestige boost)",
		"tub=+%d.%d°C solid_cells=%d slush=%s" % [
			int(sorb_slush["tub_temp_dc"]) / 10, absi(int(sorb_slush["tub_temp_dc"]) % 10),
			int(sorb_slush["sorbetto_solid_cells"]), str(sorb_slush["sorbetto_melted_slush"])])

	# 4. Clean Spring-Ice Water Purity Audit -> Mints Promoted $i64 Royal Ice-House Warden Patent & boosts PlagueMedicineSim sanitation!
	var audit_clean := sim.submit_command(0, &"icehouse_audit_water_purity", {
		"site_id": sids[1],
		"vault_id": vid,
		"inspector_action": "crown_warden_patent_seal",
		"town_id": town_id,
	}, ledger)
	var patent_iid := int(audit_clean["patent_item_id"])
	var patent_item := ledger.get_item(0, patent_iid)
	_check(bool(audit_clean["ok"]) and bool(audit_clean["purity_passed"]) and (not bool(audit_clean["seized"])) \
			and int(audit_clean["fine_cp"]) == 0 and patent_iid > RealmRng.MAX_JSON_SAFE_INT \
			and patent_item != null and patent_item.promoted \
			and int(audit_clean["san_after_bp"]) == 5450,
		"G3.5: Clean spring-lake audit seals promoted $i64 Royal Ice-House Warden Patent & lifts PlagueMedicineSim sanitation",
		"patent=$i64:%s sanitation=%d->%d bp" % [RealmRng.to_hex64(patent_iid), int(audit_clean["san_before_bp"]), int(audit_clean["san_after_bp"])])

	_digest_parts.append([
		"g3_sorbetto",
		int(sorb_ok["tub_temp_dc"]),
		int(sorb_ok["sorbetto_solid_cells"]),
		int(sorb_slush["tub_temp_dc"]),
		new_prestige,
		RealmRng.to_hex64(churn_iid),
		RealmRng.to_hex64(cooler_iid),
		RealmRng.to_hex64(patent_iid),
	])


# ===================================================================== Gate G4: Sawdust Cold-Chain 5x Freshness vs Tainted Downstream Ice Seizure (340 cp + TrialSim + NoticeFeed) (5 Gates)

func _gate_g4_cold_chain_freshness_and_tainted_ice_seizure() -> void:
	print("\n[Gate G4] Sawdust Cold-Chain 5x Freshness (Saltworks+Culinary+PlagueMedicine) vs Downstream Sewage/Tannery Ice Seizure (340 cp + TrialSim)")
	var ch := _make_live_chronicle(124)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 10)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 124, null, nf)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 14)
	ledger.join_player(0, 93001, "Cold-Chain Factor Oswin", "Oakhaven", "hearthfolk", 5000)
	ledger.join_player(1, 93002, "Tainted Ice Peddler Gaspard", "Oakhaven", "clanfolk", 3000)

	var salt_sim := SaltworksFisherySim.new(WORLD_SEED + 11, 1440 * 14, 124)
	salt_sim.bind_chronicle(ch)
	salt_sim.join_slot(0, 93001, "Cold-Chain Factor Oswin", 3000, "hearthfolk")
	var cul_sim := CulinaryBrewingSim.new(WORLD_SEED + 12, 1440 * 14, true)
	cul_sim.join_slot(0, 93001, "Cold-Chain Factor Oswin", 3000, "hearthfolk")
	var plague_sim := PlagueMedicineSim.new(WORLD_SEED + 13, 1440 * 14, 124)
	plague_sim.bind_trade_network(ch)
	var town_id := plague_sim.list_town_ids()[0]
	(plague_sim.towns[town_id] as Dictionary)["ward_contamination_bp"] = 2400

	var tan_sim := TannerySaddlerySim.new(WORLD_SEED + 14, 1440 * 14, 124)
	tan_sim.effluent_log.append({"yard_index": 0, "river_siting": "upstream", "effluent_barrels": 8})

	var sim := RoyalIcehouseSim.new(WORLD_SEED, 1440 * 14, 124)
	sim.attach_notice_feed(nf)
	sim.attach_trial_sim(tsim)
	sim.attach_item_ledger(ledger)
	sim.attach_saltworks_sim(salt_sim)
	sim.attach_culinary_sim(cul_sim)
	sim.attach_plague_sim(plague_sim)
	sim.attach_tannery_sim(tan_sim)
	sim.attach_needs_sim(fns)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Cold-Chain Factor Oswin", 5000, "hearthfolk")
	sim.join_slot(1, 93002, "Tainted Ice Peddler Gaspard", 3000, "clanfolk")

	var sids := sim.list_site_ids()
	# Slot 0: Clean upstream spring-lake ice -> Sawdust vault -> 12-day fresh salmon & banquet venison (5x freshness!)
	var h0 := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 4, "ice_depth_cm": 22,
	}, ledger)
	var v0 := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h0["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, ledger)
	var cc_fish := sim.submit_command(0, &"icehouse_pack_cold_chain", {
		"site_id": sids[2], "vault_id": int(v0["vault_id"]), "cargo_kind": "fresh_salmon_herring",
		"crate_count": 4, "storage_days": 12, "use_ice_sawdust": true, "town_id": town_id,
	}, ledger)
	var cc_ven := sim.submit_command(0, &"icehouse_pack_cold_chain", {
		"site_id": sids[2], "vault_id": int(v0["vault_id"]), "cargo_kind": "banquet_venison",
		"crate_count": 3, "storage_days": 14, "use_ice_sawdust": true, "town_id": town_id,
	}, ledger)
	var cc_wine := sim.submit_command(0, &"icehouse_pack_cold_chain", {
		"site_id": sids[2], "vault_id": int(v0["vault_id"]), "cargo_kind": "chilled_grand_cru_wine",
		"crate_count": 2, "storage_days": 10, "use_ice_sawdust": true, "town_id": town_id,
	}, ledger)

	_check(bool(cc_fish["ok"]) and (not bool(cc_fish["spoiled"])) and (not bool(cc_fish["spoilage_illness"])) \
			and int(cc_fish["freshness_multiplier"]) == 5 and int(cc_fish["max_fresh_days"]) == 15 \
			and bool(cc_fish["saltworks_coupled"]) and bool(cc_ven["culinary_coupled"]) \
			and bool(cc_fish["plague_coupled"]) and int(cc_fish["contam_after_bp"]) < int(cc_fish["contam_before_bp"]),
		"G4.1: Sawdust + clean spring-ice crates extend summer fish/venison freshness 5x (3d->15d) & cut PlagueMedicine contamination",
		"mult=%dx max=%dd contam=%d->%d bp saltworks=%s culinary=%s" % [
			int(cc_fish["freshness_multiplier"]), int(cc_fish["max_fresh_days"]),
			int(cc_fish["contam_before_bp"]), int(cc_fish["contam_after_bp"]),
			str(cc_fish["saltworks_coupled"]), str(cc_ven["culinary_coupled"])])

	# Negative Control: Unchilled summer fish past day 3 -> spoils & triggers FullNeedsDiseaseSim food sickness!
	var cc_rot := sim.submit_command(1, &"icehouse_pack_cold_chain", {
		"site_id": sids[2], "vault_id": 0, "cargo_kind": "fresh_salmon_herring",
		"crate_count": 2, "storage_days": 7, "use_ice_sawdust": false, "town_id": town_id,
	}, ledger)
	_check(bool(cc_rot["ok"]) and bool(cc_rot["spoiled"]) and bool(cc_rot["spoilage_illness"]) \
			and int(cc_rot["freshness_multiplier"]) == 1 and int(cc_rot["max_fresh_days"]) == 3 \
			and bool(cc_rot["needs_food_sickness"]),
		"G4.2 NegControl: Unchilled summer fish past day 3 spoils with live FullNeedsDiseaseSim illness & FeastSickness notice",
		"days=7 max=%dd spoiled=%s needs_sick=%s" % [int(cc_rot["max_fresh_days"]), str(cc_rot["spoiled"]), str(cc_rot["needs_food_sickness"])])

	# Negative Control: Slot 1 harvests downstream sewage/tannery ice -> Alderman audit triggers `tainted_ice_health_seizure`!
	var h1 := sim.submit_command(1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "downstream_sewage", "sled_count": 3, "ice_depth_cm": 21,
	}, ledger)
	var v1 := sim.submit_command(1, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h1["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, ledger)
	var v1_blocks_before := int(v1["blocks_remaining"])
	var audit_seize := sim.submit_command(1, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": int(v1["vault_id"]), "inspector_action": "alderman_purity_audit", "town_id": town_id,
	}, ledger)
	var has_seize_notice := false
	var has_proclamation := false
	var all_notices: Array = []
	var site1_c_sid := int(sim.get_site(sids[1])["chronicle_settlement_id"])
	all_notices.append_array(nf.get_toasts(1))
	all_notices.append_array(nf.get_pending_toasts(1))
	all_notices.append_array(nf.get_journal(1))
	all_notices.append_array(nf.get_notice_board(1, site1_c_sid))
	for tv in all_notices:
		var txt := String((tv as Dictionary).get("text", ""))
		if txt.contains("TAINTED ICE SEIZED"):
			has_seize_notice = true
		if txt.contains("ALDERMAN HEALTH PROCLAMATION"):
			has_proclamation = true
	var t_status := tsim.get_slot_status(1)
	_check(bool(audit_seize["ok"]) and bool(audit_seize["seized"]) and (not bool(audit_seize["purity_passed"])) \
			and String(audit_seize["hazard"]) == "tainted_ice_health_seizure" \
			and bool(audit_seize["vault_condemned"]) and int(audit_seize["blocks_confiscated"]) == v1_blocks_before \
			and int(sim.get_vault(int(v1["vault_id"]))["blocks_remaining"]) == 0 \
			and int(audit_seize["fine_cp"]) == 340 and bool(audit_seize["trial_coupled"]) \
			and int(t_status["completed_trials"]) >= 1 and bool(audit_seize["tannery_effluent_detected"]) \
			and has_seize_notice and has_proclamation,
		"G4.3 NegControl: Downstream sewage/tannery ice triggers tainted_ice_health_seizure (340 cp TrialSim fine + vault condemned + NoticeFeed)",
		"confiscated=%d fine=%d cp verdict=%s trials=%d tannery=%s" % [
			int(audit_seize["blocks_confiscated"]), int(audit_seize["fine_cp"]),
			String(audit_seize["trial_verdict"]), int(t_status["completed_trials"]), str(audit_seize["tannery_effluent_detected"])])

	# Also mint Warden Patent & Sorbetto Churn for Slot 0 so ALL 3 promoted $i64 ItemLedger trophies are verified together!
	var a0 := sim.submit_command(0, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": int(v0["vault_id"]), "inspector_action": "crown_warden_patent_seal", "town_id": town_id,
	}, ledger)
	var s0 := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1], "vault_id": int(v0["vault_id"]), "flavor_kind": "damask_rose_saffron",
		"use_rock_salt": true, "dynasty_house_id": 0, "serve_iced_grand_cru": false,
	}, ledger)
	var st0 := sim.get_slot_state(0)
	var p_iid := int(st0["warden_patent_item_id"])
	var c_iid := int(st0["sorbetto_churn_item_id"])
	var w_iid := int(st0["wine_cooler_item_id"])
	_check(p_iid > RealmRng.MAX_JSON_SAFE_INT and c_iid > RealmRng.MAX_JSON_SAFE_INT and w_iid > RealmRng.MAX_JSON_SAFE_INT \
			and ledger.get_item(0, p_iid) != null and ledger.get_item(0, p_iid).promoted \
			and ledger.get_item(0, c_iid) != null and ledger.get_item(0, c_iid).promoted \
			and ledger.get_item(0, w_iid) != null and ledger.get_item(0, w_iid).promoted \
			and bool(a0["ok"]) and bool(s0["ok"]) and bool(cc_wine["ok"]),
		"G4.4: All 3 promoted $i64 ItemLedger trophies minted (Warden Patent, Pewter Sorbetto Churn, Silver Grand-Cru Ice-Cooler)",
		"patent=%s churn=%s cooler=%s" % [RealmRng.to_hex64(p_iid), RealmRng.to_hex64(c_iid), RealmRng.to_hex64(w_iid)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["municipal_health_treasury_cp"]) == 340,
		"G4.5: Exact $i64 copper accounting conservation verified across harvests, cold-chain, Sorbetto, patent & 340 cp health fine",
		"drift=%d cp health_fine=%d cp patent=%d cp vendor=%d cp rev=%d cp" % [
			int(acct["drift_cp"]), int(acct["municipal_health_treasury_cp"]),
			int(acct["crown_patent_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"])])

	_digest_parts.append([
		"g4_coldchain_seizure",
		int(cc_fish["max_fresh_days"]),
		int(audit_seize["blocks_confiscated"]),
		int(audit_seize["fine_cp"]),
		int(acct["drift_cp"]),
		int(acct["total_gross_revenue_cp"]),
	])


# ===================================================================== Gate G5: Strict 2-Player Co-op GameSession / PlayerSlots / CommandBus Isolation (3 Gates)

func _gate_g5_2p_coop_session_isolation() -> void:
	print("\n[Gate G5] Strict 2-Player Co-op GameSession / PlayerSlots / CommandBus Isolation (0 Leakage)")
	var ch := _make_live_chronicle(124)
	var session := GameSession.new(WORLD_SEED, "world-icehouses-2p", true)
	var sim := RoyalIcehouseSim.new(WORLD_SEED, 1440 * 14, 124)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 14)
	var tsim := _make_trial_sim(WORLD_SEED + 33)
	tsim.notice_feed = session.notice_feed

	sim.attach_notice_feed(session.notice_feed)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.bind_chronicle(ch)
	session.register_subsystem("item_ledger", ledger)
	session.register_subsystem("royal_icehouses", sim)

	var s0 := session.join_slot(95001, 1001, 0)
	var s1 := session.join_slot(95002, 1001, 1)
	var sids := sim.list_site_ids()

	var dispatched_results: Array = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched_results.append(sim.execute_command(cmd, ledger))

	# Slot 0 performs clean winter harvest & insulated sawdust vault via canonical CommandBus!
	var c0 := GameCommand.make(95001, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 4, "ice_depth_cm": 22,
	}, s0, 1)
	var err0 := session.bus.submit(c0)
	# Cross-slot spoofing attempt (Slot 1 trying to issue command as Slot 0's actor 95001) MUST be rejected by CommandBus!
	var spoof_cmd := GameCommand.make(95001, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 2, "ice_depth_cm": 22,
	}, s1, 1)
	var spoof_err := session.bus.submit(spoof_cmd)
	session.bus.flush()

	var lot0_id := int((dispatched_results[0] as Dictionary)["lot_id"])
	var c0_store := GameCommand.make(95001, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": lot0_id, "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, s0, 2)
	session.bus.submit(c0_store)
	session.bus.flush()
	var vault0_id := int((dispatched_results[1] as Dictionary)["vault_id"])

	# Cross-slot vault ownership violation attempt (Slot 1 trying to audit Slot 0's vault directly!)
	var cross_err := sim.submit_command(s1, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": vault0_id, "inspector_action": "alderman_purity_audit",
	}, ledger)

	_check(s0 == 0 and s1 == 1 and err0 == "" and spoof_err != "" and (not bool(cross_err["ok"])) \
			and String(cross_err.get("error", "")) == "vault_owner_mismatch",
		"G5.1: GameSession/PlayerSlots/CommandBus routes slot-scoped ops & blocks cross-slot spoofing/vault hijacking",
		"spoof_err=%s cross_vault_err=%s" % [spoof_err, String(cross_err.get("error", ""))])

	# Freeze Slot 0 hash BEFORE Slot 1 suffers every negative control!
	var slot0_hash_before := sim.slot_hash(s0)
	var slot0_vault_before := RealmRng.hash_variant(sim.get_vault(vault0_id))

	# Slot 1 executes thin-ice breakthrough, uninsulated barn melt, slush sorbetto & tainted-ice seizure!
	sim.submit_command(s1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 2, "ice_depth_cm": 5,
	}, ledger)
	var h1_taint := sim.submit_command(s1, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "downstream_sewage", "sled_count": 3, "ice_depth_cm": 22,
	}, ledger)
	var v1_taint := sim.submit_command(s1, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h1_taint["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
	}, ledger)
	sim.submit_command(s1, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": int(v1_taint["vault_id"]), "inspector_action": "alderman_purity_audit",
	}, ledger)

	var slot0_hash_after := sim.slot_hash(s0)
	var slot0_vault_after := RealmRng.hash_variant(sim.get_vault(vault0_id))
	_check(slot0_hash_before == slot0_hash_after and slot0_vault_before == slot0_vault_after \
			and int(sim.get_slot_state(s0)["tainted_seizures"]) == 0 \
			and int(sim.get_slot_state(s1)["tainted_seizures"]) == 1 \
			and int(sim.get_slot_state(s1)["breakthrough_incidents"]) == 1,
		"G5.2: Strict 2P Co-op isolation — Slot 1 breakthrough & tainted-ice seizure cause ZERO leakage to Slot 0",
		"slot0_unchanged=%s slot1_seizures=%d" % [str(slot0_hash_before == slot0_hash_after), int(sim.get_slot_state(s1)["tainted_seizures"])])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.3: 2-Player Co-op accounting conservation strictly 0 cp drift across both slots",
		"drift=%d cp slot0_coin=%d slot1_coin=%d" % [
			int(acct["drift_cp"]), int(sim.get_slot_state(s0)["coin_cp"]), int(sim.get_slot_state(s1)["coin_cp"])])

	_digest_parts.append(["g5_2p", slot0_hash_after, sim.slot_hash(s1), int(acct["drift_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import + Format-3 .rlmsav + Static Hygiene (3 Gates)

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict/import_state_dict, SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(124)
	var ledger := ItemLedger.new(null, WORLD_SEED + 77, 124, 1440 * 14)
	ledger.join_player(0, 96001, "Arch-Warden Beatrice", "Frostkeep", "imperial", 5500)
	var sim := RoyalIcehouseSim.new(WORLD_SEED + 77, 1440 * 14, 124)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Arch-Warden Beatrice", 5500, "imperial")

	var sids := sim.list_site_ids()
	var h0 := sim.submit_command(0, &"icehouse_saw_winter_ice", {
		"site_id": sids[0], "water_source": "upstream_spring_lake", "sled_count": 4, "ice_depth_cm": 23,
	}, ledger)
	var v0 := sim.submit_command(0, &"icehouse_store_summer_vault", {
		"site_id": sids[1], "ice_lot_id": int(h0["lot_id"]), "storage_kind": "earth_mounded_sawdust_vault", "ambient_heat_dc": 350,
		"sell_summer_arbitrage": true, "sell_blocks": 10,
	}, ledger)
	var a0 := sim.submit_command(0, &"icehouse_audit_water_purity", {
		"site_id": sids[1], "vault_id": int(v0["vault_id"]), "inspector_action": "crown_warden_patent_seal",
	}, ledger)
	var s0 := sim.submit_command(0, &"icehouse_churn_royal_sorbetto", {
		"site_id": sids[1], "vault_id": int(v0["vault_id"]), "flavor_kind": "damask_rose_saffron",
		"use_rock_salt": true, "dynasty_house_id": 0, "serve_iced_grand_cru": true,
	}, ledger)

	var patent_iid := int(a0["patent_item_id"])
	var churn_iid := int(s0["churn_item_id"])
	var cooler_iid := int(s0["cooler_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Direct export_state_dict() / import_state_dict() round-trip + corrupt schema rejection
	var exp_d := sim.export_state_dict()
	var sim_copy := RoyalIcehouseSim.new()
	var imp_ok := sim_copy.import_state_dict(exp_d)
	var imp_bad := sim_copy.import_state_dict({"format": "wrong-format/99", "schema_version": 99})
	_check(bool(imp_ok["ok"]) and sim_copy.state_hash() == orig_hash and (not bool(imp_bad["ok"])),
		"G6.1: Lossless $i64 export_state_dict()/import_state_dict() bit-identical SHA-256 + corrupt schema rejected",
		"hash=%s... bad_err=%s" % [orig_hash.substr(0, 16), String(imp_bad.get("error", ""))])

	# 2. SaveGame Format-3 .rlmsav disk write/read round-trip + bad-magic & bad-CRC32 rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_icehouses_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_icehouses_test.rlmsav")
	if tmp_path == "realmgdx_royal_icehouses_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_icehouses_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 77, 124, 1440 * 14)
	var unp := RoyalIcehouseSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalIcehouseSim = unp.get("sim", null)
	var pat_rt: ItemModel = restored_ledger.get_item(0, patent_iid)
	var chr_rt: ItemModel = restored_ledger.get_item(0, churn_iid)
	var clr_rt: ItemModel = restored_ledger.get_item(0, cooler_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalIcehouseSim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalIcehouseSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and pat_rt != null and pat_rt.item_id == patent_iid and pat_rt.promoted \
		and chr_rt != null and chr_rt.item_id == churn_iid and chr_rt.promoted \
		and clr_rt != null and clr_rt.item_id == cooler_iid and clr_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/icehouses/**!
	var files := _list_gd_files("res://livelihoods/icehouses")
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
		RealmRng.to_hex64(patent_iid),
		RealmRng.to_hex64(churn_iid),
		RealmRng.to_hex64(cooler_iid),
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
