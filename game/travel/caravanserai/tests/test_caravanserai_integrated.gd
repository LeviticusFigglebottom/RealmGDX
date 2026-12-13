extends SceneTree
## Integrated Headless 31-Gate Verification Suite for Medieval Silk-Road Caravanserais,
## Qanat Oasis Cisterns, Spice Camel Trains, Planispheric Brass Astrolabe Navigation &
## Trustless Hawala Bills of Exchange natively inside `game/travel/caravanserai/`.
##
## Run TWICE for 100% bit-identical SHA-256 CARAVANSERAI_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://travel/caravanserai/tests/test_caravanserai_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8601860186018601  # > 2^52, genuinely exercises lossless $i64 JSON encoding!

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
	print("=== REALMGDX SILK-ROAD CARAVANSERAIS, QANAT OASIS, ASTROLABE & HAWALA GATE SUITE ===")

	CaravanseraiSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_textiles_ceramics_and_arbitrage()
	_gate_g3_mattersim_desert_heatstroke_vs_qanat_cooling()
	_gate_g4_astrolabe_star_navigation_and_sandstorm()
	_gate_g5_hawala_bills_vs_bullion_raid_and_forgery()
	_gate_g6_2p_coop_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("CARAVANSERAI_DIGEST=%s" % digest)
	print("=== CARAVANSERAI GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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
		ch.call(&"run_years", 2)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Caravanserai CommandOps & 4 Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CaravanseraiSim.CARAVANSERAI_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"caravanserai_issue_hawala_note", {"origin_station_id": 1})
	var bad_type_err := CommandOps.check_args(&"caravanserai_issue_hawala_note", {
		"origin_station_id": "bad", "dest_station_id": 2, "principal_cp": 500
	})
	_check(cmds_ok and CaravanseraiSim.CARAVANSERAI_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Caravanserai CommandOps registered & strict arg/type schema enforced",
		"ops=%d missing_err=%s type_err=%s" % [CaravanseraiSim.CARAVANSERAI_COMMANDS.size(), missing_err, bad_type_err])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var rot_all_ok := true

	for i in CaravanseraiVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = CaravanseraiVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := CaravanseraiVoxelBuilder.plan_for({"diorama_id": did, "seed": 8600 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CaravanseraiVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var hv := HeraldryGenerator.validate_arms(res["arms"])
			if not bool(hv.get("rule_of_tincture_ok", false)):
				rot_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Deterministic repeatability check -> bit-identical hash
		var p_a := CaravanseraiVoxelBuilder.plan_for({"diorama_id": did, "seed": 8600 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CaravanseraiVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CaravanseraiVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and rot_all_ok,
		"G1.6: All 16 Silk-Road dioramas verified — palette < 255, matte cloth §3.4 & 100%% RoT Heraldry",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot=%s" % [total_builds, max_pal, str(cloth_all_ok), str(rot_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying matte cloth MUST be caught!
	var nc_p := CaravanseraiVoxelBuilder.plan_for({"diorama_id": &"hawala_moneychangers_silk_bazaar", "seed": 8699})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CaravanseraiVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CaravanseraiVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"sandstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 72, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var silk_id := int((bad_pal.groups[&"silk_crimson"] as Array)[0])
	(bad_entries[silk_id] as Array)[1] = 0.40
	var cloth_neg := CaravanseraiVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying damask silk violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Textiles + Ceramics + 2.4x Arbitrage

func _gate_g2_chronicle_textiles_ceramics_and_arbitrage() -> void:
	print("\n[Gate G2] Live Chronicle Oasis Network, Textiles/Ceramics Coupling & 2.4x Trans-Continental Arbitrage")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, 1440 * 18)
	var txt := TextileSumptuarySim.new(WORLD_SEED + 11, 1440 * 18, 119)
	var cer := CeramicsMajolicaSim.new(WORLD_SEED + 23, 1440 * 18, 119)
	var mint := RoyalMintSim.new(WORLD_SEED + 37, 1440 * 18, 119)
	txt.bind_chronicle(ch)
	cer.bind_chronicle(ch)
	mint.bind_chronicle(ch)

	var sim := CaravanseraiSim.new(WORLD_SEED, 1440 * 18 + 1320, 119)
	sim.attach_subsystems(null, null, null, txt, cer, mint, null, null, ledger, null, nf)
	var bind_r := sim.bind_chronicle(ch)

	var rot_ok := sim.station_order.size() == 3
	for sid: int in sim.station_order:
		var st := sim.get_station(sid)
		var hv := HeraldryGenerator.validate_arms(st["heraldry_arms"])
		if not (bool(hv.get("valid", false)) and bool(hv.get("rule_of_tincture_ok", false))):
			rot_ok = false
	_check(bool(bind_r["ok"]) and sim.station_order.size() == 3 and String(bind_r["chronicle_state_hash"]) != "" and rot_ok,
		"G2.1: Live C++ Chronicle anchored 3 Silk-Road Caravanserais with 100%% RoT Heraldry & RoyalMintSim purity",
		"stations=%d hash=%s first=%s" % [sim.station_order.size(), String(bind_r["chronicle_state_hash"]), String(sim.get_station(sim.station_order[0])["name"])])

	ledger.join_player(0, 86001, "Khwaja Tariq al-Qasimi", "Qasr al-Rimal", "imperial", 9000)
	txt.join_slot(0, 86001, "Khwaja Tariq al-Qasimi", 3000)
	cer.join_slot(0, 86001, "Khwaja Tariq al-Qasimi", 3000)
	sim.join_slot(0, 86001, "Khwaja Tariq al-Qasimi", 9000)

	# Produce real mulberry raw silk in TextileSumptuarySim & mix cobalt glaze in CeramicsMajolicaSim!
	var hall_id := txt.list_cloth_hall_ids()[0]
	var seri_r := txt.rear_silkworms(0, hall_id, 2, true, 4, null, ledger, true)
	var pot_id := cer.list_pottery_ids()[0]
	var glz_r := cer.mix_mineral_glaze(0, pot_id, "cobalt_smalt", 3)

	var s_orig := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var s_mart := sim.get_station_by_archetype("high_pass_silk_mart")

	# Buy all 4 Silk-Road luxury goods at origin (`1.0x`)
	var buy_silk := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "raw_silk_bales", "quantity": 4
	})
	var buy_lapis := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "cobalt_lapis_lazuli", "quantity": 3
	})
	var buy_porc := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "glazed_porcelain_crates", "quantity": 2
	})
	var buy_saff := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "levant_saffron_chests", "quantity": 2
	})
	_check(bool(seri_r["ok"]) and bool(glz_r["ok"]) and bool(buy_silk["ok"]) and bool(buy_lapis["ok"]) \
			and String(buy_silk["live_coupling"]) == "textiles_sericulture_verified" \
			and String(buy_lapis["live_coupling"]) == "ceramics_kiln_verified",
		"G2.2: Live TextileSumptuarySim sericulture & CeramicsMajolicaSim cobalt glaze verified in Silk-Road bazaar cargo",
		"silk=%s lapis=%s" % [String(buy_silk["live_coupling"]), String(buy_lapis["live_coupling"])])

	# Sell intact across the continent at High-Pass Silk Mart -> exact 2.4x spread!
	var sell_silk := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_mart, "action": "sell", "good_id": "raw_silk_bales", "quantity": 4
	})
	var sell_lapis := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_mart, "action": "sell", "good_id": "cobalt_lapis_lazuli", "quantity": 3
	})
	var sell_porc := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_mart, "action": "sell", "good_id": "glazed_porcelain_crates", "quantity": 2
	})
	var sell_saff := sim.submit_command(0, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_mart, "action": "sell", "good_id": "levant_saffron_chests", "quantity": 2
	})
	var total_buy := int(buy_silk["gross_cp"]) + int(buy_lapis["gross_cp"]) + int(buy_porc["gross_cp"]) + int(buy_saff["gross_cp"])
	var total_sell := int(sell_silk["gross_cp"]) + int(sell_lapis["gross_cp"]) + int(sell_porc["gross_cp"]) + int(sell_saff["gross_cp"])
	var manifest_iid := int(sell_silk["manifest_item_id"])
	var manifest_obj := ledger.get_item(0, manifest_iid)
	_check(total_buy > 0 and total_sell * 10 == total_buy * 24 and int(sell_silk["spread_bp"]) == 24000 \
			and manifest_obj != null and manifest_obj.promoted and manifest_iid > RealmRng.MAX_JSON_SAFE_INT,
		"G2.3: Exact 2.4x trans-continental Silk-Road arbitrage realized across all 4 luxury goods + promoted $i64 seal",
		"buy=%d cp sell=%d cp profit=+%d cp seal=0x%s" % [total_buy, total_sell, total_sell - total_buy, RealmRng.to_hex64(manifest_iid)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.4: Closed-loop bazaar arbitrage accounting holds exact 0 cp drift",
		"drift=%d cp gross=%d cp" % [int(acct["drift_cp"]), int(acct["total_arbitrage_gross_cp"])])
	_digest_parts.append(["g2_arb", total_buy, total_sell, int(acct["drift_cp"])])


# ===================================================================== Gate G3: Live MatterSim 46.5°C Heatstroke vs <=22°C Qanat Cooling

func _gate_g3_mattersim_desert_heatstroke_vs_qanat_cooling() -> void:
	print("\n[Gate G3] Live C++ MatterSim Midday 46.5°C Desert Heatstroke vs Qanat Cistern & Badgir Windcatcher Cooling")
	var nf := NoticeFeed.new(true)
	var w_heat := WeatherClimateSim.new(8611, "desert_dunes", 1440 * 12 + 780, true)
	w_heat.set_weather_override("heatwave", "Summer", 13, 60, 180, 465, 0, 620, 0)

	var sim := CaravanseraiSim.new(WORLD_SEED + 101, 1440 * 12 + 780, 119)
	sim.attach_subsystems(null, null, null, null, null, null, null, w_heat, null, null, nf)
	sim.join_slot(0, 86101, "Caravan Leader Rashid", 4000)
	sim.join_slot(1, 86102, "Reckless Driver Jafar", 4000)

	var s_orig := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var s_qanat := sim.get_station_by_archetype("qanat_oasis_hub")
	var s_mart := sim.get_station_by_archetype("high_pass_silk_mart")

	# Load cargo on slot 1 & force midday dune march in live C++ MatterSim 46.5°C sun!
	sim.submit_command(1, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "levant_saffron_chests", "quantity": 6
	})
	sim.equip_brass_astrolabe(1)
	var m_heat := sim.submit_command(1, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat, "march_mode": "midday_forced", "use_astrolabe": true
	})
	_check(bool(m_heat["ok"]) and bool(m_heat["heatstroke_loss"]) and String(m_heat["outcome"]) == "caravan_heatstroke_loss" \
			and int(m_heat["march_temp_dc"]) >= 450 and int(m_heat["heat_casualties"]) >= 1 and int(m_heat["pack_lost_total"]) >= 1,
		"G3.1: Live C++ MatterSim 46.5°C midday dune march triggers caravan_heatstroke_loss (water, camel & pack attrition)",
		"temp=%d.%d°C water_draw=%d camels_lost=%d pack_lost=%d" % [
			int(m_heat["march_temp_dc"]) / 10, int(m_heat["march_temp_dc"]) % 10,
			int(m_heat["water_draw"]), int(m_heat["heat_casualties"]), int(m_heat["pack_lost_total"])])

	# Drain slot 0 waterskins first, then shelter inside Qanat Cistern & Badgir Windcatcher under same 46.5°C sun!
	sim.equip_brass_astrolabe(0)
	var m_night := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat, "march_mode": "night_starlight", "use_astrolabe": true
	})
	var rest_q := sim.submit_command(0, &"caravanserai_rest_at_qanat", {
		"station_id": s_qanat, "shelter_mode": "qanat_windcatcher", "ambient_sun_dc": 465
	})
	_check(bool(rest_q["ok"]) and String(rest_q["outcome"]) == "qanat_oasis_refreshed" \
			and int(rest_q["core_temp_dc"]) <= 220 and int(rest_q["cooling_delta_dc"]) >= 245 \
			and int(rest_q["heat_casualties"]) == 0 and int(rest_q["waterskins_refill_pct"]) == 100,
		"G3.2: Live C++ MatterSim Qanat Cistern & Badgir Windcatcher cools vault <= 22.0°C (0 heat loss, 100%% refill)",
		"sun=%d.%d°C vault=%d.%d°C delta=-%d.%d°C refill=%d%%" % [
			int(rest_q["ambient_sun_dc"]) / 10, int(rest_q["ambient_sun_dc"]) % 10,
			int(rest_q["core_temp_dc"]) / 10, int(rest_q["core_temp_dc"]) % 10,
			int(rest_q["cooling_delta_dc"]) / 10, int(rest_q["cooling_delta_dc"]) % 10,
			int(rest_q["waterskins_refill_pct"])])

	_check(bool(m_night["ok"]) and (not bool(m_night["heatstroke_loss"])) \
			and int(m_night["water_savings_bp"]) == 6000 \
			and int(m_night["water_draw"]) * 10 == int(m_night["base_water_draw"]) * 4 \
			and int(m_night["march_temp_dc"]) <= 180,
		"G3.3: Starlight night-march slashes water draw by exact -60%% (50 -> 20) at 16.0°C with 0 heat casualties",
		"temp=%d.%d°C water=%d/%d savings=-%d%%" % [
			int(m_night["march_temp_dc"]) / 10, int(m_night["march_temp_dc"]) % 10,
			int(m_night["water_draw"]), int(m_night["base_water_draw"]), int(m_night["water_savings_bp"]) / 100])

	# Negative Control: requesting Qanat cooling at a dry sandstone waystation without cistern rejected cleanly!
	var bad_q := sim.submit_command(0, &"caravanserai_rest_at_qanat", {
		"station_id": s_orig, "shelter_mode": "qanat_windcatcher"
	})
	_check((not bool(bad_q["ok"])) and String(bad_q["error"]) == "station_lacks_qanat_cistern",
		"G3.4 NegControl: Qanat cistern rest cleanly rejected at dry waystation lacking aquifer",
		"error=%s" % String(bad_q["error"]))
	_digest_parts.append(["g3_matter", int(m_heat["march_temp_dc"]), int(rest_q["core_temp_dc"]), int(m_night["water_draw"])])


# ===================================================================== Gate G4: Astrolabe Star Navigation vs Blind / Simoom Sandstorm

func _gate_g4_astrolabe_star_navigation_and_sandstorm() -> void:
	print("\n[Gate G4] Planispheric Brass Astrolabe Navigation (Astronomy + Horology + Cartography) vs Simoom Sandstorm")
	var ch := _make_live_chronicle(139)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 201, 119, 1440 * 18 + 1320)
	var astro := AstronomyOmensSim.new(WORLD_SEED + 202, 1440 * 18 + 1320)
	var horo := HorologyBellSim.new(WORLD_SEED + 203, 1440 * 18 + 1320, 119)
	var carto := CartographySim.new(WORLD_SEED + 204, 1440 * 18 + 1320, 119)
	var w_clear := WeatherClimateSim.new(8621, "desert_dunes", 1440 * 18 + 1320, true)
	w_clear.set_weather_override("clear", "Summer", 22, 45, 120, 165, 0, 800, 0)

	carto.sync_from_chronicle(ch)
	ledger.join_player(0, 86201, "Navigator Ibn Majid", "Qasr al-Rimal", "imperial", 5000)
	horo.join_slot(0, 86201, "Navigator Ibn Majid", 2000)
	carto.join_slot(0, 86201, "Navigator Ibn Majid")

	# Craft real promoted $i64 Brass Astrolabe in live HorologyBellSim!
	var craft_a := horo.craft_nav_instrument(0, "mariners_astrolabe", 9500, 9600, ledger)
	var cov_before := carto.get_coverage_bps(0)

	var sim := CaravanseraiSim.new(WORLD_SEED + 205, 1440 * 18 + 1320, 119)
	sim.attach_subsystems(astro, horo, carto, null, null, null, null, w_clear, ledger, null, nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 86201, "Navigator Ibn Majid", 5000)
	sim.join_slot(1, 86202, "Blind Wanderer", 5000)
	var eq_r := sim.equip_brass_astrolabe(0)

	var s_orig := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var s_qanat := sim.get_station_by_archetype("qanat_oasis_hub")
	var s_mart := sim.get_station_by_archetype("high_pass_silk_mart")

	# 1. Calibrated Brass Astrolabe under clear desert starlight -> 98% waypoint lock + CartographySim oasis reveal!
	var m_lock := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat,
		"march_mode": "night_starlight", "use_astrolabe": true, "run_live_matter": false
	})
	var cov_after := carto.get_coverage_bps(0)
	_check(bool(craft_a["ok"]) and bool(eq_r["verified_horology_sim"]) and bool(m_lock["ok"]) \
			and int(m_lock["waypoint_lock_bp"]) == 9800 and (not bool(m_lock["lost_in_erg"])) \
			and int(m_lock["carto_cells_revealed"]) > 0 and int(m_lock["carto_pin_id"]) != 0 and int(m_lock["pack_lost_total"]) == 0,
		"G4.1: Live HorologyBellSim Brass Astrolabe + AstronomyOmensSim starlight hits 98%% lock & CartographySim oasis reveal",
		"lock=%d%% revealed=%d pin=0x%s constellation=%s" % [
			int(m_lock["waypoint_lock_bp"]) / 100, int(m_lock["carto_cells_revealed"]),
			RealmRng.to_hex64(int(m_lock["carto_pin_id"])).substr(0, 8), String(m_lock["zenith_constellation"])])

	# 2. Negative Control 1: Venturing blind without Brass Astrolabe triggers caravan_lost_in_erg!
	sim.submit_command(1, &"caravanserai_trade_silk_bazaar", {
		"station_id": s_orig, "action": "buy", "good_id": "raw_silk_bales", "quantity": 4
	})
	var m_blind := sim.submit_command(1, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat,
		"march_mode": "night_starlight", "use_astrolabe": false, "run_live_matter": false
	})
	_check(bool(m_blind["ok"]) and bool(m_blind["lost_in_erg"]) and String(m_blind["nav_outcome"]) == "caravan_lost_in_erg" \
			and int(m_blind["waypoint_lock_bp"]) < 4000 and int(m_blind["pack_lost_total"]) >= 1,
		"G4.2 NegControl: Venturing blind without Brass Astrolabe triggers caravan_lost_in_erg",
		"lock=%d%% water=%d pack_lost=%d" % [int(m_blind["waypoint_lock_bp"]) / 100, int(m_blind["water_draw"]), int(m_blind["pack_lost_total"])])

	# 3. Negative Control 2: Blinding Simoom Sandstorm triggers caravan_lost_in_erg even WITH calibrated astrolabe!
	w_clear.set_weather_override("sandstorm", "Summer", 23, 280, 90, 410, 0, 16, 0)
	var m_storm := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s_qanat, "to_station_id": s_mart,
		"march_mode": "night_starlight", "use_astrolabe": true, "run_live_matter": false
	})
	_check(bool(m_storm["ok"]) and bool(m_storm["lost_in_erg"]) and String(m_storm["nav_outcome"]) == "caravan_lost_in_erg" \
			and int(m_storm["waypoint_lock_bp"]) <= 2000 and String(m_storm["weather_state"]) == "sandstorm",
		"G4.3 NegControl: Live WeatherClimateSim Simoom Sandstorm blinds astrolabe sighting -> caravan_lost_in_erg",
		"weather=%s lock=%d%%" % [String(m_storm["weather_state"]), int(m_storm["waypoint_lock_bp"]) / 100])

	_check(cov_after > cov_before and not carto.list_pins(0, "shelter").is_empty(),
		"G4.4: Live CartographySim fog coverage & shelter pin strictly updated by astrolabe oasis lock",
		"cov=%d->%d bp pins=%d" % [cov_before, cov_after, carto.list_pins(0, "shelter").size()])
	_digest_parts.append(["g4_nav", int(m_lock["waypoint_lock_bp"]), int(m_blind["waypoint_lock_bp"]), int(m_storm["waypoint_lock_bp"]), cov_after])


# ===================================================================== Gate G5: Trustless Hawala vs Bullion Raid, Mercenary Escort & Forgery

func _gate_g5_hawala_bills_vs_bullion_raid_and_forgery() -> void:
	print("\n[Gate G5] Trustless Hawala Bills of Exchange vs Bullion Ambush, Mercenary Escort & Forgery TrialSim")
	var ch := _make_live_chronicle(141)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 301, 119, 1440 * 20)
	var mint := RoyalMintSim.new(WORLD_SEED + 302, 1440 * 20, 119)
	var merc := MercenaryCompanySim.new(WORLD_SEED + 303, 1440 * 20)
	var cc := CcData.new(true)
	var trial := TrialSim.new(cc, 86309)
	trial.notice_feed = nf
	mint.bind_chronicle(ch)
	merc.sync_from_chronicle(ch)

	var sim := CaravanseraiSim.new(WORLD_SEED + 304, 1440 * 20 + 1320, 119)
	sim.attach_subsystems(null, null, null, null, null, mint, merc, null, ledger, trial, nf)
	sim.bind_chronicle(ch)

	ledger.join_player(0, 86301, "Syndicate Banker Yusuf", "Qasr al-Rimal", "imperial", 8000)
	ledger.join_player(1, 86302, "Forger & Bullion Smuggler Karim", "Qasr al-Rimal", "hearthfolk", 8000)
	merc.join_slot(0, 86301, "Syndicate Banker Yusuf", 5000)
	sim.join_slot(0, 86301, "Syndicate Banker Yusuf", 8000)
	sim.join_slot(1, 86302, "Forger & Bullion Smuggler Karim", 8000)
	sim.equip_brass_astrolabe(0)
	sim.equip_brass_astrolabe(1)

	var s_orig := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var s_qanat := sim.get_station_by_archetype("qanat_oasis_hub")
	var s_mart := sim.get_station_by_archetype("high_pass_silk_mart")

	# 1. Unguarded Raw Bullion Chest across Bandit Corridor -> bullion_caravan_raided (65% lost!)
	var raid_r := sim.submit_command(1, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat,
		"march_mode": "night_starlight", "use_astrolabe": true,
		"bullion_cp": 2000, "run_live_matter": false
	})
	_check(bool(raid_r["ok"]) and bool(raid_r["bullion_raided"]) and String(raid_r["raid_outcome"]) == "bullion_caravan_raided" \
			and int(raid_r["bullion_lost_cp"]) == 1300,
		"G5.1: Unguarded raw gold bullion suffers bullion_caravan_raided (65%% = 1300 cp plundered!)",
		"lost=%d cp outcome=%s" % [int(raid_r["bullion_lost_cp"]), String(raid_r["raid_outcome"])])

	# 2. Live MercenaryCompanySim Armed Escort repels desert raiders -> 0 bullion coin lost!
	var ch_comp := merc.charter_company(0, {
		"company_name": "Golden Dune Lancers", "culture_id": "imperial",
		"pikemen": 8, "crossbowmen": 6, "heavy_lancers": 6, "sappers": 0
	})
	var comp_id := int(ch_comp["company_id"])
	var asg := sim.assign_escort_company(0, comp_id)
	var esc_r := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s_orig, "to_station_id": s_qanat,
		"march_mode": "night_starlight", "use_astrolabe": true,
		"bullion_cp": 2000, "run_live_matter": false
	})
	_check(bool(ch_comp["ok"]) and bool(asg["ok"]) and bool(esc_r["ok"]) and bool(esc_r["escort_active"]) \
			and (not bool(esc_r["bullion_raided"])) and int(esc_r["bullion_lost_cp"]) == 0 \
			and String(esc_r["raid_outcome"]) == "escort_repelled_raiders",
		"G5.2: Live MercenaryCompanySim armed escort repels erg raiders with 0 cp bullion loss",
		"company=0x%s outcome=%s lost=%d cp" % [RealmRng.to_hex64(comp_id).substr(0, 8), String(esc_r["raid_outcome"]), int(esc_r["bullion_lost_cp"])])

	# 3. Genuine Signed Hawala Bill of Exchange (promoted $i64 ItemLedger deed, 2% fee, 0 bandit loss, exact 0 cp drift!)
	sim.assign_escort_company(0, 0) # Travel WITHOUT mercenary escort carrying ONLY the Hawala bill!
	var iss := sim.submit_command(0, &"caravanserai_issue_hawala_note", {
		"origin_station_id": s_qanat, "dest_station_id": s_mart, "principal_cp": 3000
	})
	var note_id := int(iss["note_id"])
	var deed_iid := int(iss["ledger_item_id"])
	var deed_obj := ledger.get_item(0, deed_iid)
	var h_march := sim.submit_command(0, &"caravanserai_march_camel_train", {
		"from_station_id": s_qanat, "to_station_id": s_mart,
		"march_mode": "night_starlight", "use_astrolabe": true,
		"hawala_note_id": note_id, "run_live_matter": false
	})
	var red := sim.submit_command(0, &"caravanserai_redeem_or_audit_hawala", {
		"note_id": note_id, "station_id": s_mart, "present_forged_counterseal": false
	})
	_check(bool(iss["ok"]) and int(iss["commission_cp"]) == 60 and deed_obj != null and deed_obj.promoted \
			and note_id > RealmRng.MAX_JSON_SAFE_INT and String(h_march["raid_outcome"]) == "hawala_immune_to_bandits" \
			and bool(red["ok"]) and String(red["verdict"]) == "hawala_settled_exact" \
			and int(red["principal_settled_cp"]) == 3000 and int(red["bandit_loss_cp"]) == 0 and int(red["drift_cp"]) == 0,
		"G5.3: Genuine wax-sealed Hawala Bill ($i64 promoted deed) settles exact 3000 cp (2%% fee 60 cp, 0 bandit loss, 0 cp drift)",
		"note=0x%s deed=0x%s fee=%d cp settled=%d cp" % [
			RealmRng.to_hex64(note_id).substr(0, 8), RealmRng.to_hex64(deed_iid).substr(0, 8),
			int(iss["commission_cp"]), int(red["principal_settled_cp"])])

	# 4. Negative Control — Forged Hawala Counter-Seal -> hawala_forgery_prosecuted via live TrialSim + NoticeFeed!
	var iss_bad := sim.submit_command(1, &"caravanserai_issue_hawala_note", {
		"origin_station_id": s_qanat, "dest_station_id": s_mart, "principal_cp": 500
	})
	var bad_nid := int(iss_bad["note_id"])
	var forg := sim.submit_command(1, &"caravanserai_redeem_or_audit_hawala", {
		"note_id": bad_nid, "station_id": s_mart,
		"present_forged_counterseal": true, "claimed_principal_cp": 5000
	})
	var t_stat := trial.get_slot_status(1)
	var mart_sid := int(sim.get_station(s_mart)["settlement_id"])
	var slot1_board := nf.get_notice_board(1, mart_sid)
	var slot1_toasts := nf.get_toasts(1)
	var has_proclamation := false
	for tv in slot1_board:
		if String((tv as Dictionary).get("text", "")).contains("MERCHANT SYNDICATE PROCLAMATION"):
			has_proclamation = true
	for tv in slot1_toasts:
		if String((tv as Dictionary).get("text", "")).contains("MERCHANT SYNDICATE PROCLAMATION"):
			has_proclamation = true
	_check(bool(forg["ok"]) and String(forg["verdict"]) == "hawala_forgery_prosecuted" \
			and int(forg["fine_assessed_cp"]) == 420 and int(forg["fine_paid_cp"]) == 420 \
			and bool(forg["blacklisted_syndicate"]) and bool(forg["trial_resolved"]) \
			and int(t_stat["completed_trials"]) >= 1 and has_proclamation,
		"G5.4 NegControl: Forged Hawala counter-seal triggers hawala_forgery_prosecuted (420 cp fine, TrialSim verdict & NoticeFeed)",
		"verdict=%s fine=%d cp trial=%s trials=%d board=%d proc=%s" % [
			String(forg["verdict"]), int(forg["fine_paid_cp"]), String(forg["trial_verdict"]),
			int(t_stat["completed_trials"]), slot1_board.size(), str(has_proclamation)])

	# 5. Blacklisted slot barred from further Hawala notes + exact 0 cp global conservation!
	var blocked := sim.submit_command(1, &"caravanserai_issue_hawala_note", {
		"origin_station_id": s_orig, "dest_station_id": s_mart, "principal_cp": 400
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(blocked["ok"])) and String(blocked["error"]) == "slot_blacklisted_by_syndicate" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.5: Blacklisted forger barred from Hawala syndicate & global $i64 copper balance holds exact 0 cp drift",
		"blocked=%s drift=%d cp escrow=%d cp fines=%d cp" % [
			String(blocked["error"]), int(acct["drift_cp"]), int(acct["hawala_clearing_escrow_cp"]), int(acct["syndicate_fine_treasury_cp"])])
	_digest_parts.append(["g5_hawala", int(raid_r["bullion_lost_cp"]), int(red["principal_settled_cp"]), int(forg["fine_paid_cp"]), int(acct["drift_cp"])])


# ===================================================================== Gate G6: 2P Co-op Isolation, Format-3 .rlmsav & Static Hygiene

func _gate_g6_2p_coop_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G6] 2-Player Co-op Isolation (GameSession/CommandBus), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var session := GameSession.new(WORLD_SEED + 401, "caravanserai-2p-test", true)
	var s0 := session.join_slot(86401, 1, 0)
	var s1 := session.join_slot(86402, 1, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 401, 119, 1440 * 24)
	ledger.join_player(0, 86401, "Merchant Amina", "Qasr al-Rimal", "imperial", 7000)
	ledger.join_player(1, 86402, "Merchant Farhad", "Qasr al-Rimal", "hearthfolk", 7000)

	var sim := CaravanseraiSim.new(WORLD_SEED + 401, 1440 * 24 + 1320, 119)
	sim.attach_subsystems(null, null, null, null, null, null, null, null, ledger, null, session.notice_feed)
	sim.join_slot(0, 86401, "Merchant Amina", 7000)
	sim.join_slot(1, 86402, "Merchant Farhad", 7000)
	sim.equip_brass_astrolabe(0)

	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		sim.execute_command(cmd)

	var st0 := sim.get_station_by_archetype("sandstone_iwan_waystation")
	var st1 := sim.get_station_by_archetype("qanat_oasis_hub")
	var st2 := sim.get_station_by_archetype("high_pass_silk_mart")

	# Route slot 0 actions through live GameSession CommandBus; slot 1 MUST remain 100% untouched!
	var s1_before := RealmRng.hash_variant(sim.get_slot_state(1))
	var nf1_before := session.notice_feed.get_toasts(1).size()

	var c1 := GameCommand.make(86401, &"caravanserai_trade_silk_bazaar", {
		"station_id": st0, "action": "buy", "good_id": "raw_silk_bales", "quantity": 5
	}, s0, 1)
	var c2 := GameCommand.make(86401, &"caravanserai_issue_hawala_note", {
		"origin_station_id": st0, "dest_station_id": st2, "principal_cp": 1500
	}, s0, 2)
	var c3 := GameCommand.make(86401, &"caravanserai_march_camel_train", {
		"from_station_id": st0, "to_station_id": st1, "march_mode": "night_starlight", "use_astrolabe": true, "run_live_matter": false
	}, s0, 3)
	var err1 := session.bus.submit(c1)
	var err2 := session.bus.submit(c2)
	var err3 := session.bus.submit(c3)
	var disp := session.bus.flush()

	var s1_after := RealmRng.hash_variant(sim.get_slot_state(1))
	var nf1_after := session.notice_feed.get_toasts(1).size()
	var s0_st := sim.get_slot_state(0)
	_check(s0 == 0 and s1 == 1 and err1 == "" and err2 == "" and err3 == "" and disp == 3 \
			and int(s0_st["coin_cp"]) < 7000 and int((s0_st["cargo"] as Dictionary)["raw_silk_bales"]) == 5 \
			and s1_before == s1_after and nf1_before == nf1_after,
		"G6.1: 2P Co-op GameSession/CommandBus routes slot 0 mutations with 0 leakage into slot 1",
		"dispatched=%d slot0_coin=%d slot1_unchanged=%s" % [disp, int(s0_st["coin_cp"]), str(s1_before == s1_after)])

	# Lossless export_state_dict / import_state_dict round-trip + tampered checksum rejection!
	var sha_before := sim.state_hash()
	var exported := sim.export_state_dict(true)
	var sim_copy := CaravanseraiSim.new()
	var imp_ok := sim_copy.import_state_dict(exported, true)
	var bad_exp := exported.duplicate(true)
	bad_exp["syndicate_vault_cp"] = int(bad_exp["syndicate_vault_cp"]) + 999
	var imp_tamper := CaravanseraiSim.new().import_state_dict(bad_exp, true)
	_check(bool(imp_ok["ok"]) and sim_copy.state_hash() == sha_before and (not bool(imp_tamper["ok"])),
		"G6.2: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"sha=%s tamper_err=%s" % [sha_before.substr(0, 16), String(imp_tamper["error"])])

	# SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic/CRC rejection!
	var packed := sim.pack_format3_envelope(ledger, "caravanserai_gate_v3")
	var raw_bytes: PackedByteArray = packed.get("bytes", PackedByteArray())
	var ledger2 := ItemLedger.new(null, WORLD_SEED + 401, 119, 1440 * 24)
	var unpacked := CaravanseraiSim.unpack_format3_envelope(raw_bytes, ledger2)
	var restored_sim: CaravanseraiSim = unpacked.get("sim", null)

	var bad_magic := raw_bytes.duplicate()
	bad_magic[0] = 0x58  # Corrupt 'R' -> 'X'
	var rej_magic := CaravanseraiSim.unpack_format3_envelope(bad_magic)

	var bad_crc := raw_bytes.duplicate()
	bad_crc[bad_crc.size() - 24] = bad_crc[bad_crc.size() - 24] ^ 0xFF
	var rej_crc := CaravanseraiSim.unpack_format3_envelope(bad_crc)

	var restored_ok := bool(packed["ok"]) and bool(unpacked["ok"]) and restored_sim != null \
		and restored_sim.state_hash() == sha_before \
		and bool(restored_sim.verify_accounting_balance()["ok"]) \
		and (not bool(rej_magic["ok"])) and (not bool(rej_crc["ok"])) \
		and ledger2.list_items(0).size() == ledger.list_items(0).size()
	_check(restored_ok,
		"G6.3: SaveGame Format-3 .rlmsav (TRVL+LDGR) bit-identical SHA-256 & corrupt magic/CRC rejected",
		"bytes=%d sha_eq=%s magic_rej=%s crc_rej=%s" % [
			raw_bytes.size(), str(restored_sim != null and restored_sim.state_hash() == sha_before),
			str(not bool(rej_magic["ok"])), str(not bool(rej_crc["ok"]))])

	# Static Hygiene Audit across game/travel/caravanserai/*.gd (non-test files)
	var hygiene_hits: Array[String] = []
	var bad_tokens: Array[String] = [
		"randf(", "randi(", "RandomNumberGenerator", "var_to_bytes", "store_var",
		"KEY_", "MOUSE_BUTTON_", "static var the_player", "static var local_player",
		"func to_dict(", "func from_dict(", "func save_state(", "func load_state(",
	]
	for p: String in [
		"res://travel/caravanserai/caravanserai_sim.gd",
		"res://travel/caravanserai/caravanserai_voxel_builder.gd",
	]:
		var src := FileAccess.get_file_as_string(p)
		var lines := src.split("\n")
		for li in lines.size():
			var ln := lines[li]
			if ln.strip_edges().begins_with("#"):
				continue
			for tok: String in bad_tokens:
				if ln.contains(tok):
					hygiene_hits.append("%s:%d:%s" % [p.get_file(), li + 1, tok])
	_check(hygiene_hits.is_empty(),
		"G6.4: Static hygiene audit clean (0 raw RNG, 0 var_to_bytes, 0 raw keys, 0 singletons, 0 save_audit violations)",
		"hits=%d" % hygiene_hits.size())
	_digest_parts.append(["g6_save", sha_before, raw_bytes.size(), hygiene_hits.size()])


# ===================================================================== Voxel Verification Helpers

func _make_padded_volume(lot: Vector3i, pad_depth: int) -> Dictionary:
	var vsz := Vector3i(lot.x + LOT_MARGIN * 2, lot.y + pad_depth + LOT_MARGIN, lot.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsz)
	return {"vol": vol, "origin": Vector3i(LOT_MARGIN, pad_depth, LOT_MARGIN)}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var cnt := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var ybase := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sx * (z + ybase)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					cnt += 1
	return cnt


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
	var z0 := origin.z
	var y0 := origin.y - pad_depth
	var lx := lot.x
	var lz := lot.z
	var ly := lot.y + pad_depth
	var n := lx * ly * lz
	var visited := PackedByteArray()
	visited.resize(n)
	var queue := PackedInt32Array()
	queue.resize(n)
	var qh := 0
	var qt := 0

	var sx := sz.x
	var szz := sz.z
	var total_solid := 0
	var gy_rel := ground_y - y0

	for ry in range(ly):
		var wy := y0 + ry
		var wy_base := wy * szz
		var ry_base := ry * lz
		for rz in range(lz):
			var wz := z0 + rz
			var row_w := sx * (wz + wy_base)
			var row_r := lx * (rz + ry_base)
			for rx in range(lx):
				if data[x0 + rx + row_w] != 0:
					total_solid += 1
					if ry <= gy_rel:
						var idx := rx + row_r
						visited[idx] = 1
						queue[qt] = idx
						qt += 1

	var stride_z := lx
	var stride_y := lx * lz
	while qh < qt:
		var cur := queue[qh]
		qh += 1
		var ry := cur / stride_y
		var rem := cur - ry * stride_y
		var rz := rem / stride_z
		var rx := rem - rz * stride_z
		var wy := y0 + ry
		var wz := z0 + rz
		var wx := x0 + rx

		if rx > 0:
			var ni := cur - 1
			if visited[ni] == 0 and data[(wx - 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rx + 1 < lx:
			var ni := cur + 1
			if visited[ni] == 0 and data[(wx + 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz > 0:
			var ni := cur - stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz - 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz + 1 < lz:
			var ni := cur + stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz + 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry > 0:
			var ni := cur - stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy - 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry + 1 < ly:
			var ni := cur + stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy + 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1

	return {"floating": total_solid - qt, "total_solid": total_solid, "grounded": qt}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var chunks: Array = vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var non_empty := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null and m.get_surface_count() > 0:
			non_empty += 1
	return {"ok": non_empty > 0, "chunks": chunks.size(), "non_empty": non_empty}
