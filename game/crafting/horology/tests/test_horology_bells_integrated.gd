extends SceneTree
## Integrated Headless 26-Gate Verification Suite for Medieval Clockmakers,
## Cathedral Astronomical Clocks, Precision Brass Astrolabes & Carillon Bell Foundries
## natively inside `game/crafting/horology/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/horology/tests/test_horology_bells_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9191919191919191  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX CATHEDRAL ASTRONOMICAL CLOCKS, ASTROLABES & BELL FOUNDRIES GATE SUITE ===")

	HorologyBellSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_and_astronomy_clock_sync()
	_gate_g3_mattersim_bell_bronze_casting_and_guild_hallmark()
	_gate_g4_astrolabe_chronometer_maritime_cartography_cut()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== HOROLOGY & BELL FOUNDRIES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


func _enroll_journeyman_guild(gsim: CraftGuildSim, ledger: ItemLedger, slot: int, slug: String) -> int:
	var gid := gsim.get_guild_id_by_slug(slug)
	gsim.submit_command(slot, &"guild_enroll_apprentice", {"guild_id": gid}, ledger)
	var tasks: Array = gsim.get_guild(gid).get("tasks", [])
	for ti in range(mini(3, tasks.size())):
		gsim.submit_command(slot, &"guild_complete_task", {"guild_id": gid, "task_id": String(tasks[ti])}, ledger)
	return gid


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Horology CommandOps & 4 Horology/Foundry Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in HorologyBellSim.HOROLOGY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"horology_cast_bourdon_bell", {"cathedral_index": 0})
	_check(cmds_ok and HorologyBellSim.HOROLOGY_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Horology CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [HorologyBellSim.HOROLOGY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in HorologyBellVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = HorologyBellVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := HorologyBellVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], HorologyBellVoxelBuilder.GROUND_PAD_DEPTH)
			var res := HorologyBellVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical hash
		var p_a := HorologyBellVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], HorologyBellVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := HorologyBellVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], HorologyBellVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := HorologyBellVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 horology & bell-foundry builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying green baize cloth MUST be caught!
	var nc_p := HorologyBellVoxelBuilder.plan_for({"assembly_id": &"horologists_gear_cutting_bench", "seed": 7199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], HorologyBellVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := HorologyBellVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"cathedral_stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 110, nc_o.y + 68, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var baize_id := int((bad_pal.groups[&"baize_green"] as Array)[0])
	(bad_entries[baize_id] as Array)[1] = 0.55
	var cloth_neg := HorologyBellVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying baize_green cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Cathedrals + Live 28-Day AstronomyOmensSim Sync

func _gate_g2_chronicle_and_astronomy_clock_sync() -> void:
	print("\n[Gate G2] Live Chronicle Cathedrals + 28-Day AstronomyOmensSim Clock Sync & Eclipse Chime vs Sloppy Desync")
	var ch := _make_live_chronicle(127)
	var astro := AstronomyOmensSim.new(4207, 0, "clear")

	# Find the first guaranteed Solar Eclipse or Blood Moon day from live AstronomyOmensSim & start 20 days prior!
	var scan := astro.scan_celestial_events(25, 420)
	var target_eclipse_day := 42
	var target_kind := "omen_blood_moon"
	var sol_arr: Array = scan.get("solar_eclipses", [])
	var bld_arr: Array = scan.get("blood_moons", [])
	if not sol_arr.is_empty():
		target_eclipse_day = int((sol_arr[0] as Dictionary)["total_days"])
		target_kind = "omen_solar_eclipse"
	elif not bld_arr.is_empty():
		target_eclipse_day = int((bld_arr[0] as Dictionary)["total_days"])
		target_kind = "omen_blood_moon"
	var start_day := maxi(1, target_eclipse_day - 20)
	var start_tick := start_day * HorologyBellSim.TICKS_PER_DAY + 12 * HorologyBellSim.TICKS_PER_HOUR
	astro.set_time(start_tick, "clear")

	var sim := HorologyBellSim.new(WORLD_SEED, start_tick, 115)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var bind_r := sim.bind_chronicle(ch)
	_check(bool(bind_r["ok"]) and sim.cathedrals.size() >= 3 and String(bind_r["chronicle_state_hash"]) != "",
		"G2.1: Live C++ Chronicle bound into Cathedral Cities & Guild Bell-Tower Commissions",
		"cathedrals=%d first=%s" % [sim.cathedrals.size(), String((sim.cathedrals[0] as Dictionary)["cathedral_name"])])

	var ledger := ItemLedger.new(null, WORLD_SEED, 115, start_tick)
	ledger.join_player(0, 71001, "Master Horologer Conrad", "Bellspire", "hearthfolk", 4500)
	sim.join_slot(0, 71001, "Master Horologer Conrad", 4500, "hearthfolk")

	# Commission all 3 escapement tiers & verify exact monotonic gear-precision daily drift!
	var c_grand := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 0, "train_tier": "astronomical_epicycle_grand", "gear_precision_bp": 9600,
	}, ledger, astro)
	var c_anchor := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 1, "train_tier": "brass_anchor_train", "gear_precision_bp": 8800,
	}, ledger, astro)
	var c_verge := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 2, "train_tier": "iron_verge_foliot", "gear_precision_bp": 4000,
	}, ledger, astro)

	var grand_id := int(c_grand["clock_id"])
	var anchor_id := int(c_anchor["clock_id"])
	var verge_id := int(c_verge["clock_id"])
	var spd_grand := int(c_grand["daily_drift_spd_milli"])
	var spd_anchor := int(c_anchor["daily_drift_spd_milli"])
	var spd_verge := int(c_verge["daily_drift_spd_milli"])

	_check(bool(c_grand["ok"]) and bool(c_anchor["ok"]) and bool(c_verge["ok"]) \
			and grand_id > RealmRng.MAX_JSON_SAFE_INT and verge_id > RealmRng.MAX_JSON_SAFE_INT \
			and spd_grand < spd_anchor and spd_anchor < spd_verge and spd_grand <= 1000 and spd_verge >= 50000,
		"G2.2: All 3 escapement tiers commissioned ($i64 IDs) with strict gear-precision drift hierarchy",
		"grand=%d ms/d < anchor=%d ms/d < verge=%d ms/d" % [spd_grand, spd_anchor, spd_verge])

	# Sync Master Astronomical Epicycle Grand Clock across full 28-day lunar cycle spanning live Eclipse day!
	var sync_grand := sim.submit_command(0, &"horology_regulate_sync_clock", {
		"clock_id": grand_id, "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	var toasts_grand := nf.get_toasts(0)
	var acct_g2 := sim.verify_accounting_balance()
	_check(bool(sync_grand["ok"]) and int(sync_grand["cumulative_drift_s"]) <= HorologyBellSim.MAX_SYNCHRONIZED_DRIFT_S \
			and (not bool(sync_grand["clock_desynced"])) and String(sync_grand["sync_status"]) == "synchronized" \
			and int(sync_grand["lunar_phases_tracked_count"]) == 8 \
			and bool(sync_grand["eclipse_chimed"]) and int(sync_grand["wonder_bonus_cp"]) > 0 \
			and toasts_grand.size() >= 1 and bool(acct_g2["ok"]) and int(acct_g2["drift_cp"]) == 0,
		"G2.3: 28-day live AstronomyOmensSim sync — Astronomical Epicycle Grand Clock stays <= 30s drift, tracks all 8 lunar phases & chimes exact Eclipse (%s)" % target_kind,
		"drift=%ds phases=%d bonus=%d cp accounting_drift=%d cp" % [
			int(sync_grand["cumulative_drift_s"]), int(sync_grand["lunar_phases_tracked_count"]),
			int(sync_grand["wonder_bonus_cp"]), int(acct_g2["drift_cp"])])

	# Negative Control: Sloppy iron verge-foliot train over the same 28-day Eclipse window drifts > 900s -> clock_desynced & misses Eclipse!
	var sync_verge := sim.submit_command(0, &"horology_regulate_sync_clock", {
		"clock_id": verge_id, "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	# Recalibrate verge clock -> zeroes drift cleanly!
	var recal_verge := sim.submit_command(0, &"horology_regulate_sync_clock", {
		"clock_id": verge_id, "days_to_run": 0, "recalibrate": true,
	}, ledger, astro)
	var acct_g2b := sim.verify_accounting_balance()
	_check(bool(sync_verge["ok"]) and int(sync_verge["cumulative_drift_s"]) > HorologyBellSim.DESYNC_THRESHOLD_S \
			and bool(sync_verge["clock_desynced"]) and String(sync_verge["sync_status"]) == "clock_desynced" \
			and bool(sync_verge["eclipse_missed"]) and (not bool(sync_verge["eclipse_chimed"])) \
			and int(sync_verge["desync_penalty_cp"]) > 0 \
			and bool(recal_verge["ok"]) and int(recal_verge["cumulative_drift_s"]) == 0 and (not bool(recal_verge["clock_desynced"])) \
			and bool(acct_g2b["ok"]) and int(acct_g2b["drift_cp"]) == 0,
		"G2.4 NegControl: Sloppy iron_verge_foliot drifts > 900s -> clock_desynced, misses Eclipse & incurs Chapter censure; recalibration restores 0s",
		"verge_drift=%ds penalty=%d cp post_recal=%ds drift=%d cp" % [
			int(sync_verge["cumulative_drift_s"]), int(sync_verge["desync_penalty_cp"]),
			int(recal_verge["cumulative_drift_s"]), int(acct_g2b["drift_cp"])])

	_digest_parts.append([
		"g2_astronomy_sync",
		RealmRng.to_hex64(grand_id),
		int(sync_grand["cumulative_drift_s"]),
		int(sync_verge["cumulative_drift_s"]),
		target_eclipse_day,
	])


# ===================================================================== Gate G3: Live C++ MatterSim Bell-Bronze Casting + 3 Negative Controls + CraftGuildSim Hallmark

func _gate_g3_mattersim_bell_bronze_casting_and_guild_hallmark() -> void:
	print("\n[Gate G3] Live C++ MatterSim 78/22 Bell-Bronze Casting (>= 1050°C) vs 3 Crack Negative Controls + CraftGuildSim Hallmarking")
	var ch := _make_live_chronicle(127)
	var sim := HorologyBellSim.new(WORLD_SEED + 23, 2880, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var gsim := CraftGuildSim.new(WORLD_SEED + 23, 2880, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 116, 2880)
	ledger.join_player(0, 72001, "Master Founder Beatrix", "Bellspire", "forgefolk", 5000)
	sim.join_slot(0, 72001, "Master Founder Beatrix", 5000, "forgefolk")
	gsim.join_slot(0, 72001, "Master Founder Beatrix", 1000, "forgefolk")
	var gold_gid := _enroll_journeyman_guild(gsim, ledger, 0, "goldsmiths")

	# 1. POSITIVE CONTROL: True 78/22 Cu-Sn Bell-Bronze at 1120°C in live C++ MatterSim + slow loam anneal!
	var cast_ok := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11200, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	var bell_id := int(cast_ok.get("bell_id", 0))
	var bell_iid := int(cast_ok.get("ledger_item_id", 0))
	var bell_item: ItemModel = ledger.get_item(0, bell_iid)
	var mp_ok: Dictionary = cast_ok.get("matter_probe", {})

	var ring_civic := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": bell_id, "ring_reason": "civic_hours", "submit_guild_hallmark": false,
	}, ledger)
	var ring_pest := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": bell_id, "ring_reason": "pestilence_tocsin", "submit_guild_hallmark": false,
	}, ledger)
	var acct_ok := sim.verify_accounting_balance()

	_check(bool(cast_ok["ok"]) and String(cast_ok["status"]) == "true_pitch_accepted" \
			and int(cast_ok["pitch_cents"]) <= HorologyBellSim.MAX_TRUE_PITCH_CENTS \
			and bool(mp_ok.get("clean_cast", false)) and int(mp_ok.get("peak_temp_dc", 0)) >= 10500 \
			and int(mp_ok.get("molten_cells_in_mould", 0)) > 0 and int(mp_ok.get("steam_cells", 1)) == 0 \
			and bell_id > RealmRng.MAX_JSON_SAFE_INT and bell_iid > RealmRng.MAX_JSON_SAFE_INT \
			and bell_item != null and bell_item.promoted \
			and bool(ring_civic["ok"]) and bool(ring_pest["ok"]) and int(ring_pest["times_rung"]) == 2 \
			and bool(acct_ok["ok"]) and int(acct_ok["drift_cp"]) == 0,
		"G3.1: Live C++ MatterSim 1120°C 78/22 Cu-Sn slow-anneal casts true-pitch promoted $i64 Bourdon Bell (<= 5c) & rings civic/pestilence tocsins",
		"peak=%.1f°C molten=%d pitch=±%dc item=0x%s drift=%d cp" % [
			float(int(mp_ok["peak_temp_dc"])) / 10.0, int(mp_ok["molten_cells_in_mould"]),
			int(cast_ok["pitch_cents"]), RealmRng.to_hex64(bell_iid).substr(0, 10), int(acct_ok["drift_cp"])])

	# 2. NEGATIVE CONTROL #1: Cold Pour (< 980°C -> 940°C) freezes before filling pit -> bell_casting_cracked!
	var cast_cold := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 9400, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	var mp_cold: Dictionary = cast_cold.get("matter_probe", {})
	_check((not bool(cast_cold["ok"])) and String(cast_cold.get("error", "")) == "bell_casting_cracked" \
			and ("cold_pour_below_980c" in (cast_cold.get("crack_reasons", []) as Array)) \
			and int(mp_cold.get("molten_cells_in_mould", -1)) == 0 \
			and int(cast_cold.get("ledger_item_id", -1)) == 0 and int(cast_cold.get("scrap_recovered_cp", 0)) == HorologyBellSim.BELL_SCRAP_RECOVERY_CP,
		"G3.2 NegControl #1 (Cold Pour 940°C): Live C++ MatterSim cold-shut yields bell_casting_cracked, Chapter rejection & scrap only",
		"molten=%d pitch=+%dc reasons=%s" % [int(mp_cold["molten_cells_in_mould"]), int(cast_cold["pitch_cents"]), str(cast_cold["crack_reasons"])])

	# 3. NEGATIVE CONTROL #2: Brittle High-Tin Alloy (68% Cu / 32% Sn > 28% Sn!) -> bell_casting_cracked!
	var cast_brittle := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 6800, "tin_bp": 3200, "pour_temp_dc": 11200, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	_check((not bool(cast_brittle["ok"])) and String(cast_brittle.get("error", "")) == "bell_casting_cracked" \
			and ("brittle_high_tin_alloy" in (cast_brittle.get("crack_reasons", []) as Array)) \
			and int(cast_brittle["pitch_cents"]) >= 50 and int(cast_brittle.get("ledger_item_id", -1)) == 0,
		"G3.3 NegControl #2 (Brittle 32%% Sn Alloy): Excess tin fractures bell -> bell_casting_cracked (+%dc sour tone)" % int(cast_brittle["pitch_cents"]),
		"reasons=%s" % str(cast_brittle["crack_reasons"]))

	# 4. NEGATIVE CONTROL #3: Rapid Water-Quench Shock -> live C++ MatterSim steam burst -> bell_casting_cracked & blocked from ringing!
	var cast_quench := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11200, "cooling_mode": "water_quench",
	}, ledger)
	var mp_q: Dictionary = cast_quench.get("matter_probe", {})
	var cracked_id := int(cast_quench.get("bell_id", 0))
	var nc_ring := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": cracked_id, "ring_reason": "invasion_tocsin", "submit_guild_hallmark": false,
	}, ledger)
	_check((not bool(cast_quench["ok"])) and String(cast_quench.get("error", "")) == "bell_casting_cracked" \
			and ("thermal_shock_quench" in (cast_quench.get("crack_reasons", []) as Array)) \
			and int(mp_q.get("steam_cells", 0)) > 0 \
			and (not bool(nc_ring["ok"])) and String(nc_ring.get("error", "")) == "cannot_ring_cracked_bell",
		"G3.4 NegControl #3 (Water-Quench Thermal Shock): Live C++ MatterSim steam burst cracks bell & ringing cracked bell strictly rejected",
		"steam_cells=%d shock_dc=%d ring_err=%s" % [int(mp_q["steam_cells"]), int(mp_q["thermal_shock_delta_dc"]), String(nc_ring["error"])])

	# 5. Live CraftGuildSim Masterwork Hallmarking of the promoted $i64 Bourdon Bell!
	var hm_ring := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": bell_id, "ring_reason": "invasion_tocsin", "submit_guild_hallmark": true, "guild_id": gold_gid,
	}, ledger, null, gsim)
	var hm_res: Dictionary = hm_ring.get("hallmark_result", {})
	var acct_hm := sim.verify_accounting_balance()
	_check(bool(hm_ring["ok"]) and bool(hm_ring["hallmark_ok"]) \
			and int(hm_res.get("hallmark_id", 0)) > RealmRng.MAX_JSON_SAFE_INT \
			and ("guild_hallmarked" in bell_item.quirks) \
			and gsim.get_rank(0, gold_gid) == CraftGuildSim.RANK_MASTER \
			and bool(acct_hm["ok"]) and int(acct_hm["drift_cp"]) == 0,
		"G3.5: Live CraftGuildSim stamps $i64 Guild Hallmark onto Bourdon Bell, elevates Master Founder & conserves 0 cp drift",
		"stamp=%s score=%d bp drift=%d cp" % [
			String(hm_res.get("hallmark_stamp", "")), int(hm_res.get("trial_score_bp", 0)), int(acct_hm["drift_cp"])])

	_digest_parts.append([
		"g3_bell_foundry",
		RealmRng.to_hex64(bell_id),
		RealmRng.to_hex64(bell_iid),
		int(mp_ok["molten_cells_in_mould"]),
		int(mp_q["steam_cells"]),
		String(hm_res.get("hallmark_stamp", "")),
	])


# ===================================================================== Gate G4: Promoted $i64 Mariner's Astrolabe & Chronometer -> -55% Live Maritime/Cartography Drift!

func _gate_g4_astrolabe_chronometer_maritime_cartography_cut() -> void:
	print("\n[Gate G4] Promoted $i64 Brass Mariner's Astrolabe & Chronometer -> -55% Live MaritimeShippingSim & CartographySim Fog Drift")
	var ch := _make_live_chronicle(127)
	var sim := HorologyBellSim.new(WORLD_SEED + 41, 4320, 117)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var gsim := CraftGuildSim.new(WORLD_SEED + 41, 4320, 117)
	gsim.anchor_guilds_to_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 41, 117, 4320)
	ledger.join_player(0, 73001, "Navigator-Horologer Elin", "Bellspire", "fjordfolk", 4000)
	sim.join_slot(0, 73001, "Navigator-Horologer Elin", 4000, "fjordfolk")
	gsim.join_slot(0, 73001, "Navigator-Horologer Elin", 1000, "fjordfolk")
	var gold_gid := _enroll_journeyman_guild(gsim, ledger, 0, "goldsmiths")

	# Live MaritimeShippingSim + WeatherClimateSim (dense fog!) + CartographySim (fog 5000 bp!)
	var wfog := WeatherClimateSim.new(7311, "coastal_cliffs", 720, true)
	wfog.set_weather_override("fog", "Autumn", 10, 160, 210, 110, 2500, 65, 0)

	var msim := MaritimeShippingSim.new(WORLD_SEED + 41, 4320)
	msim.sync_from_chronicle(ch)
	msim.sync_weather_from_climate(wfog)
	var lane_keys := msim.sea_lanes.keys()
	lane_keys.sort()
	var lane0: Dictionary = msim.sea_lanes[lane_keys[0]]
	var p_orig := int(lane0["from_id"])
	var p_dest := int(lane0["to_id"])
	# Disable destination lighthouse so raw open-ocean fog hazard is fully visible!
	msim.set_port_lighthouse(p_dest, false, false)

	var csim := CartographySim.new(WORLD_SEED + 41, 4320, 117)
	csim.sync_from_chronicle(ch)
	csim.sync_from_weather(wfog)

	# Baseline navigation in dense fog WITHOUT instruments!
	var nav_base := sim.evaluate_navigation_with_instruments(0, msim, p_orig, p_dest, csim, ledger)

	# Negative Control: Low-purity brass rejected!
	var nc_low := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "mariners_astrolabe", "brass_purity_bp": 5200, "graduation_precision_bp": 5800,
	}, ledger)

	# Craft promoted $i64 Brass Mariner's Astrolabe -> -35% cut!
	var r_astro := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "mariners_astrolabe", "brass_purity_bp": 9400, "graduation_precision_bp": 9600,
	}, ledger)
	var nav_astro := sim.evaluate_navigation_with_instruments(0, msim, p_orig, p_dest, csim, ledger)

	# Craft promoted $i64 Pocket Spring Chronometer -> combined EXACT -55% cut!
	var r_chrono := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "pocket_chronometer", "brass_purity_bp": 9500, "graduation_precision_bp": 9800,
	}, ledger)
	var nav_both := sim.evaluate_navigation_with_instruments(0, msim, p_orig, p_dest, csim, ledger)

	var astro_lid := int(r_astro["ledger_item_id"])
	var chrono_lid := int(r_chrono["ledger_item_id"])
	var astro_item: ItemModel = ledger.get_item(0, astro_lid)
	var chrono_item: ItemModel = ledger.get_item(0, chrono_lid)

	_check((not bool(nc_low["ok"])) and String(nc_low.get("error", "")) == "instrument_below_navigational_grade" \
			and bool(r_astro["ok"]) and bool(r_chrono["ok"]) \
			and astro_lid > RealmRng.MAX_JSON_SAFE_INT and chrono_lid > RealmRng.MAX_JSON_SAFE_INT \
			and astro_item != null and astro_item.promoted and chrono_item != null and chrono_item.promoted,
		"G4.1: Promoted $i64 Brass Mariner's Astrolabe & Pocket Chronometer minted in ItemLedger (low-grade brass rejected)",
		"astrolabe=0x%s chronometer=0x%s" % [RealmRng.to_hex64(astro_lid).substr(0, 10), RealmRng.to_hex64(chrono_lid).substr(0, 10)])

	var base_haz := int(nav_base["maritime_base_hazard_bps"])
	var mit_haz := int(nav_both["maritime_mitigated_hazard_bps"])
	var base_m_drift := int(nav_base["maritime_base_drift_m"])
	var mit_m_drift := int(nav_both["maritime_mitigated_drift_m"])
	var base_c_err := int(nav_base["cartography_base_error_m"])
	var mit_c_err := int(nav_both["cartography_mitigated_error_m"])

	_check(int(nav_base["drift_cut_bp"]) == 0 and int(nav_astro["drift_cut_bp"]) == 3500 \
			and int(nav_both["drift_cut_bp"]) == 5500 \
			and int(nav_both["cartography_weather_vis_bps"]) == 5000 \
			and mit_haz == (base_haz * 4500) / 10000 \
			and mit_m_drift == (base_m_drift * 4500) / 10000 \
			and mit_c_err == (base_c_err * 4500) / 10000,
		"G4.2: Promoted $i64 Astrolabe + Chronometer cut live MaritimeShippingSim & CartographySim fog/open-ocean navigation drift & hazard by EXACTLY -55%",
		"maritime_haz=%d->%d bp (-55%%) | ocean_drift=%d->%dm | carto_fog_err=%d->%dm" % [
			base_haz, mit_haz, base_m_drift, mit_m_drift, base_c_err, mit_c_err])

	# Hallmark the Mariner's Astrolabe via live CraftGuildSim!
	var cast_b := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11100, "cooling_mode": "slow_loam_anneal",
	}, ledger, null)
	var hm_a := sim.submit_command(0, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": int(cast_b["bell_id"]),
		"ring_reason": "civic_hours",
		"submit_guild_hallmark": true,
		"guild_id": gold_gid,
		"override_item_id": astro_lid,
	}, ledger, null, gsim)
	var acct_g4 := sim.verify_accounting_balance()
	_check(bool(hm_a["ok"]) and bool(hm_a["hallmark_ok"]) and ("guild_hallmarked" in astro_item.quirks) \
			and bool(acct_g4["ok"]) and int(acct_g4["drift_cp"]) == 0,
		"G4.3: Live CraftGuildSim hallmarks promoted $i64 Mariner's Astrolabe with 0 cp accounting drift",
		"stamp=%s drift=%d cp" % [String((hm_a["hallmark_result"] as Dictionary).get("hallmark_stamp", "")), int(acct_g4["drift_cp"])])

	_digest_parts.append([
		"g4_nav_55pct",
		RealmRng.to_hex64(astro_lid),
		RealmRng.to_hex64(chrono_lid),
		base_haz, mit_haz, base_c_err, mit_c_err,
	])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation (Master Horologer vs Corner-Cutting Apprentice)

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Horologer vs Slot 1 Corner-Cutting Apprentice — ZERO Bleed)")
	var ch := _make_live_chronicle(127)
	var astro := AstronomyOmensSim.new(4219, 1440 * 10, "clear")
	var sim := HorologyBellSim.new(WORLD_SEED + 59, 1440 * 10, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 118, 1440 * 10)
	ledger.join_player(0, 74001, "Master Horologer Alda", "Bellspire", "hearthfolk", 5000)
	ledger.join_player(1, 74002, "Corner-Cutting Apprentice Mal", "Bellspire", "forgefolk", 5000)
	sim.join_slot(0, 74001, "Master Horologer Alda", 5000, "hearthfolk")
	sim.join_slot(1, 74002, "Corner-Cutting Apprentice Mal", 5000, "forgefolk")

	# Slot 0: Master Astronomical Epicycle Clock + True-Pitch 1120°C 78/22 Bourdon Bell + Mariner's Astrolabe!
	var s0_clk := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 0, "train_tier": "astronomical_epicycle_grand", "gear_precision_bp": 9600,
	}, ledger, astro)
	var s0_sync := sim.submit_command(0, &"horology_regulate_sync_clock", {
		"clock_id": int(s0_clk["clock_id"]), "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	var s0_bell := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11200, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	var s0_astro := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "mariners_astrolabe", "brass_purity_bp": 9400, "graduation_precision_bp": 9600,
	}, ledger)
	var s0_snap_before := sim.get_slot_state(0)

	# Slot 1: Corner-Cutting Apprentice installs sloppy iron verge clock (-> clock_desynced) & pours brittle 32% Sn + water_quench (-> bell_casting_cracked)!
	var s1_clk := sim.submit_command(1, &"horology_commission_clock", {
		"cathedral_index": 1, "train_tier": "iron_verge_foliot", "gear_precision_bp": 3800,
	}, ledger, astro)
	var s1_sync := sim.submit_command(1, &"horology_regulate_sync_clock", {
		"clock_id": int(s1_clk["clock_id"]), "days_to_run": 28, "recalibrate": false,
	}, ledger, astro)
	var s1_bell := sim.submit_command(1, &"horology_cast_bourdon_bell", {
		"cathedral_index": 1, "copper_bp": 6800, "tin_bp": 3200, "pour_temp_dc": 11200, "cooling_mode": "water_quench",
	}, ledger)

	var s0_snap_after := sim.get_slot_state(0)
	var s1_snap := sim.get_slot_state(1)
	var acct := sim.verify_accounting_balance()

	_check(bool(s0_clk["ok"]) and bool(s0_sync["ok"]) and (not bool(s0_sync["clock_desynced"])) \
			and bool(s0_bell["ok"]) and bool(s0_astro["ok"]) \
			and bool(s1_sync["clock_desynced"]) and (not bool(s1_bell["ok"])) and String(s1_bell["error"]) == "bell_casting_cracked" \
			and int(s1_snap["cracked_bells_count"]) == 1 and int(s1_snap["desync_incidents"]) == 1 and int(s1_snap["fines_paid_cp"]) > 0 \
			and int(s0_snap_after["cracked_bells_count"]) == 0 and int(s0_snap_after["desync_incidents"]) == 0 \
			and int(s0_snap_after["fines_paid_cp"]) == 0 and int(s0_snap_after["coin_cp"]) == int(s0_snap_before["coin_cp"]) \
			and int(s0_snap_after["civic_prestige"]) == int(s0_snap_before["civic_prestige"]) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.1: Strict 2P Co-op Isolation — Slot 1 brittle/quenched cracked bell + clock_desynced cause ZERO coin/defect/prestige bleed into Slot 0 (0 cp drift)",
		"s0_cracks=%d s0_desync=%d s0_fines=%d | s1_cracks=%d s1_desync=%d s1_fines=%d drift=%d cp" % [
			int(s0_snap_after["cracked_bells_count"]), int(s0_snap_after["desync_incidents"]), int(s0_snap_after["fines_paid_cp"]),
			int(s1_snap["cracked_bells_count"]), int(s1_snap["desync_incidents"]), int(s1_snap["fines_paid_cp"]), int(acct["drift_cp"])])

	# Negative Control: Cross-slot tampering strictly rejected!
	var nc_c := sim.submit_command(1, &"horology_regulate_sync_clock", {
		"clock_id": int(s0_clk["clock_id"]), "days_to_run": 5, "recalibrate": true,
	}, ledger, astro)
	var nc_b := sim.submit_command(1, &"horology_ring_tocsin_and_hallmark", {
		"bell_id": int(s0_bell["bell_id"]), "ring_reason": "civic_hours", "submit_guild_hallmark": false,
	}, ledger)
	_check(String(nc_c.get("error", "")) == "clock_not_owned" and String(nc_b.get("error", "")) == "bell_not_owned",
		"G5.2 NegControl: Cross-slot clock & bell tampering strictly rejected (clock_not_owned, bell_not_owned)",
		"clk_err=%s bell_err=%s" % [String(nc_c["error"]), String(nc_b["error"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash().substr(0, 16), int(acct["guild_treasury_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var astro := AstronomyOmensSim.new(4231, 5760, "clear")
	var sim := HorologyBellSim.new(WORLD_SEED + 83, 5760, 119)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 83, 119, 5760)
	ledger.join_player(0, 75001, "Grand Clockmaster Ivo", "Bellspire", "hearthfolk", 5000)
	ledger.join_player(1, 75002, "Bell-Founder Otto", "Bellspire", "forgefolk", 3500)
	sim.join_slot(0, 75001, "Grand Clockmaster Ivo", 5000, "hearthfolk")
	sim.join_slot(1, 75002, "Bell-Founder Otto", 3500, "forgefolk")

	var clk_r := sim.submit_command(0, &"horology_commission_clock", {
		"cathedral_index": 0, "train_tier": "astronomical_epicycle_grand", "gear_precision_bp": 9500,
	}, ledger, astro)
	var bell_r := sim.submit_command(0, &"horology_cast_bourdon_bell", {
		"cathedral_index": 0, "copper_bp": 7800, "tin_bp": 2200, "pour_temp_dc": 11200, "cooling_mode": "slow_loam_anneal",
	}, ledger)
	var inst_r := sim.submit_command(0, &"horology_craft_nav_instrument", {
		"instrument_kind": "mariners_astrolabe", "brass_purity_bp": 9500, "graduation_precision_bp": 9600,
	}, ledger)

	var clk_id := int(clk_r["clock_id"])
	var bell_id := int(bell_r["bell_id"])
	var bell_iid := int(bell_r["ledger_item_id"])
	var astro_iid := int(inst_r["ledger_item_id"])

	# 1. Direct export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := HorologyBellSim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 83 \
			and sim_json.clocks.has(clk_id) and sim_json.bells.has(bell_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "horology_bells_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_horology_bells_test.rlmsav")
	if tmp_path == "realmgdx_horology_bells_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://horology_bells_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 83, 119, 5760)
	var unp := HorologyBellSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: HorologyBellSim = unp.get("sim", null)
	var bell_rt: ItemModel = restored_ledger.get_item(0, bell_iid)
	var astro_rt: ItemModel = restored_ledger.get_item(0, astro_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := HorologyBellSim.unpack_format3_envelope(bad_magic)
	var r_bc := HorologyBellSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and bell_rt != null and bell_rt.item_id == bell_iid and bell_rt.promoted \
		and astro_rt != null and astro_rt.item_id == astro_iid and astro_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/horology/**!
	var files := _list_gd_files("res://crafting/horology")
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
		RealmRng.to_hex64(bell_iid),
		RealmRng.to_hex64(astro_iid),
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
