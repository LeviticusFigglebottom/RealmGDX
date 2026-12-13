extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Master Luthiers, Cathedral
## Pipe-Organ Builders, Harpsichords & Acoustic Resonance Craft natively inside
## `game/crafting/luthiers/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/luthiers/tests/test_luthiers_pipe_organs_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9696969696969696  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MASTER LUTHIERS, CATHEDRAL PIPE-ORGANS, HARPSICHORDS & ACOUSTIC RESONANCE GATE SUITE ===")

	LuthierOrganSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_forestry_spruce_and_cracked_soundboard()
	_gate_g3_pipe_organ_harmonics_acoustics_and_storm_detuning()
	_gate_g4_cathedral_troupe_royal_salon_and_guild_hallmark()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== LUTHIERS & CATHEDRAL PIPE-ORGANS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 131) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Luthier/Organ Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Luthier CommandOps & 4 Luthier/Organ Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in LuthierOrganSim.LUTHIER_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"luthier_cast_and_voice_pipe_organ", {"atelier_id": 1})
	_check(cmds_ok and LuthierOrganSim.LUTHIER_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Luthier/Organ CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [LuthierOrganSim.LUTHIER_COMMANDS.size(), bad_args])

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

	for i in LuthierOrganVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = LuthierOrganVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := LuthierOrganVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH)
			var res := LuthierOrganVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := LuthierOrganVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := LuthierOrganVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := LuthierOrganVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 luthier/organ builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying crimson_velvet cloth violation MUST be caught!
	var nc_p := LuthierOrganVoxelBuilder.plan_for({"assembly_id": &"gilded_harpsichord_salon_atelier", "seed": 8499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], LuthierOrganVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := LuthierOrganVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var gilt_id: int = pal.groups[&"organ_gilt"][0]
	var velvet_id: int = pal.groups[&"crimson_velvet"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 68, nc_o.z + 92, gilt_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, gilt_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[velvet_id] as Array)[1] = 0.55
	var cloth_neg := LuthierOrganVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying crimson_velvet cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, Forestry 10-Yr Alpine Spruce & Green Soundboard Negative Control

func _gate_g2_chronicle_forestry_spruce_and_cracked_soundboard() -> void:
	print("\n[Gate G2] Live Chronicle Guild Towns, ForestryGlassworksSim 10-Year Alpine Spruce & Soundboard Crack NegControl")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 116, 2880)
	ledger.join_player(0, 84001, "Master Luthier Antonio", "Cremona", "imperial", 6000)
	ledger.join_player(1, 84002, "Hasty Maker Geoffrey", "Cremona", "hearthfolk", 4000)

	var fsim := ForestryGlassworksSim.new(WORLD_SEED, 2880, 116)
	fsim.bind_chronicle(ch)
	var comp_id: int = fsim.compartment_order[0]

	var sim := LuthierOrganSim.new(WORLD_SEED, 2880, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_forestry_sim(fsim)
	var b_res := sim.bind_chronicle(ch)
	var aids := sim.list_atelier_ids()

	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(b_res["ok"]) and aids.size() >= 3 and int(b_res["cathedral_commission_count"]) >= 1 \
			and int(b_res["salon_patron_count"]) >= 1 and all_rot,
		"G2.1: Live Chronicle bound across Cremona guild towns, cathedral commissions & salon patrons (100% RoT arms)",
		"ateliers=%d cath_comms=%d patrons=%d realms=%d" % [
			aids.size(), int(b_res["cathedral_commission_count"]), int(b_res["salon_patron_count"]), sim.chronicle_realms.size()])

	var aid := aids[0]
	sim.join_slot(0, 84001, "Master Luthier Antonio", 6000, "imperial")
	sim.join_slot(1, 84002, "Hasty Maker Geoffrey", 4000, "hearthfolk")

	# Harvest 10-year seasoned alpine spruce from live ForestryGlassworksSim vs 0-year green spruce!
	var w_10y := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": comp_id, "wood_kind": "alpine_spruce", "billets": 20, "season_years": 10,
	})
	var w_green := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": comp_id, "wood_kind": "alpine_spruce", "billets": 10, "season_years": 0,
	})
	_check(bool(w_10y["ok"]) and bool(w_10y["forestry_linked"]) and bool(w_10y["concert_grade"]) \
			and int(w_10y["moisture_bp"]) <= 850 and int(w_10y["acoustic_q_potential_bp"]) >= 9200 \
			and bool(w_green["ok"]) and bool(w_green["is_green_unseasoned"]) and int(w_green["moisture_bp"]) >= 3200,
		"G2.2: Live ForestryGlassworksSim 10y Alpine Spruce (MC <= 8.5%, Q >= 9200 bp) vs 0y Green Spruce (MC >= 32%)",
		"10y_mc=%d_bp 10y_q=%d_bp green_mc=%d_bp woodland=%s" % [
			int(w_10y["moisture_bp"]), int(w_10y["acoustic_q_potential_bp"]), int(w_green["moisture_bp"]), String(w_10y["woodland_name"])])

	# Craft all 3 string/keyboard concert classes from 10-year seasoned Alpine Spruce -> Q >= 9200 bp + promoted $i64!
	var i_lute := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w_10y["tonewood_lot_id"]), "instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var i_viol := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w_10y["tonewood_lot_id"]), "instrument_class": "bowed_viol_da_gamba", "varnish_coats": 5,
	})
	var i_harp := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w_10y["tonewood_lot_id"]), "instrument_class": "double_manual_harpsichord", "varnish_coats": 7,
	})
	var lute_iid := int(i_lute.get("ledger_item_id", 0))
	var harp_iid := int(i_harp.get("ledger_item_id", 0))
	var lute_m: ItemModel = ledger.get_item(0, lute_iid)
	var harp_m: ItemModel = ledger.get_item(0, harp_iid)
	var acct := sim.verify_accounting_balance()
	_check(bool(i_lute["ok"]) and bool(i_viol["ok"]) and bool(i_harp["ok"]) \
			and int(i_lute["acoustic_q_bp"]) >= 9200 and int(i_viol["acoustic_q_bp"]) >= 9200 and int(i_harp["acoustic_q_bp"]) >= 9200 \
			and lute_iid > RealmRng.MAX_JSON_SAFE_INT and lute_m != null and lute_m.promoted \
			and harp_iid > RealmRng.MAX_JSON_SAFE_INT and harp_m != null and harp_m.promoted \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.3: Concert Pearwood Lute, Viol da Gamba & Double-Manual Harpsichord crafted >= 9200 bp Q + promoted $i64 (0 cp drift)",
		"lute_Q=%d viol_Q=%d harp_Q=%d drift=%d cp" % [
			int(i_lute["acoustic_q_bp"]), int(i_viol["acoustic_q_bp"]), int(i_harp["acoustic_q_bp"]), int(acct["drift_cp"])])

	# Negative control: rushing green unseasoned spruce splits the soundboard -> `soundboard_cracked`!
	var cracked := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w_green["tonewood_lot_id"]), "instrument_class": "pearwood_lute", "varnish_coats": 4,
	})
	var s1_notices := nf.get_toasts(1).size()
	_check((not bool(cracked["ok"])) and String(cracked["error"]) == "soundboard_cracked" \
			and int(sim.get_slot_state(1)["cracked_soundboards"]) == 1 and s1_notices >= 1,
		"G2.4 NegControl: Unseasoned green spruce warps & splits -> soundboard_cracked rejected (+ NoticeFeed alert)",
		"err=%s mc=%d bp s1_notices=%d" % [String(cracked["error"]), int(cracked["moisture_bp"]), s1_notices])

	_digest_parts.append(["g2_spruce", int(i_lute["acoustic_q_bp"]), int(i_harp["acoustic_q_bp"]), sim.state_hash()])


# ===================================================================== Gate G3: 16-ft Pipe-Organ Harmonics, SpatialAcousticsDirector & WeatherClimateSim Storm Detuning

func _gate_g3_pipe_organ_harmonics_acoustics_and_storm_detuning() -> void:
	print("\n[Gate G3] 16-ft Spotted-Metal Organ Harmonics, SpatialAcousticsDirector Voicing & WeatherClimateSim Storm Drift")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 116, 4320)
	ledger.join_player(0, 84011, "Master Organ-Builder Silbermann", "Cremona", "imperial", 8000)
	ledger.join_player(1, 84012, "Sloppy Voicer Peter", "Cremona", "hearthfolk", 5000)

	# 1. Harmonic 1:2:3:4 overtone pipe-length physics check (pure fixed-point mm!)
	var harms := LuthierOrganSim.compute_harmonic_pipe_rank(LuthierOrganSim.PIPE_16FT_BASE_MM)
	var h1 := int(harms[0]["length_mm"])
	var h2 := int(harms[1]["length_mm"])
	var h3 := int(harms[2]["length_mm"])
	var h4 := int(harms[3]["length_mm"])
	var ratios_ok := (h1 == 4876 and h2 == 2438 and h3 == 1625 and h4 == 1219) \
		and int(harms[1]["freq_mhz"]) == int(harms[0]["freq_mhz"]) * 2 \
		and int(harms[2]["freq_mhz"]) == int(harms[0]["freq_mhz"]) * 3 \
		and int(harms[3]["freq_mhz"]) == int(harms[0]["freq_mhz"]) * 4
	_check(ratios_ok, "G3.1: 16-ft Pipe-Organ Principal harmonic speaking lengths match exact 1:2:3:4 overtone ratios",
		"16'=%dmm 8'=%dmm 5-1/3'=%dmm 4'=%dmm" % [h1, h2, h3, h4])

	# 2. Live SpatialAcousticsDirector Cathedral Vault Reverb Coupling (`stone_hall_chapel` -> RT60 = 1.85s)
	var acoustics := SpatialAcousticsDirector.new()
	acoustics.setup()
	acoustics.set_environment("temperate_meadow", "clear", SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL, 12, 4.0, 0.0, 0.92, false, 0.0, 0, false)

	var wsim := WeatherClimateSim.new(8411, "temperate_meadow", 4320, true)
	wsim.set_weather_override("clear", "Summer", 14, 60, 180, 195, 0, 800, 9000)

	var sim := LuthierOrganSim.new(WORLD_SEED + 11, 4320, 116)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_acoustics_director(acoustics)
	sim.attach_weather_sim(wsim)
	sim.bind_chronicle(ch)
	var aid := sim.list_atelier_ids()[0]
	sim.join_slot(0, 84011, "Master Organ-Builder Silbermann", 8000, "imperial")
	sim.join_slot(1, 84012, "Sloppy Voicer Peter", 5000, "hearthfolk")

	var w0 := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 24, "season_years": 12,
	})
	var w1 := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 24, "season_years": 10,
	})

	# Master 70/30 spotted-metal pipe-organ voiced <= 2.0c (strictly <= 3.0c) matching Cathedral RT60!
	var org0 := sim.submit_command(0, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"tin_pct": 70, "voicing_effort": "master_voicing", "cathedral_id": 1,
	})
	var org_iid := int(org0.get("ledger_item_id", 0))
	var org_m: ItemModel = ledger.get_item(0, org_iid)
	_check(bool(org0["ok"]) and String(org0["alloy_grade"]) == "spotted_metal_70_30" \
			and int(org0["pitch_error_cents_milli"]) <= 3000 and bool(org0["acoustics_linked"]) \
			and int(org0["hall_rt60_ms"]) == 1850 and int(org0["reverb_match_bp"]) >= 9400 \
			and org_iid > RealmRng.MAX_JSON_SAFE_INT and org_m != null and org_m.promoted,
		"G3.2: 16-ft 70/30 spotted-metal Cathedral Pipe-Organ voiced <= 3c matching live SpatialAcousticsDirector RT60 (1.85s)",
		"err=%d.%02dc rt60=%dms match=%d bp" % [
			int(org0["pitch_error_cents_milli"]) / 1000, (int(org0["pitch_error_cents_milli"]) % 1000) / 10,
			int(org0["hall_rt60_ms"]), int(org0["reverb_match_bp"])])

	# Negative Control: sloppy voicing (> 25c) -> `pipe_voicing_sour` REJECTED!
	var sour := sim.submit_command(1, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w1["tonewood_lot_id"]),
		"tin_pct": 30, "voicing_effort": "rushed_sloppy", "cathedral_id": 1,
	})
	_check((not bool(sour["ok"])) and String(sour["error"]) == "pipe_voicing_sour" \
			and int(sour["pitch_error_cents_milli"]) > 25000 and int(sim.get_slot_state(1)["sour_voicings"]) == 1,
		"G3.3 NegControl: Sloppy voicing (> 25c) rejected cleanly with pipe_voicing_sour",
		"err=%d.%02dc status=%s" % [
			int(sour["pitch_error_cents_milli"]) / 1000, (int(sour["pitch_error_cents_milli"]) % 1000) / 10, String(sour["error"])])

	# Live WeatherClimateSim wet storm humidity swells gut strings -> pitch_drift > 35c -> `instrument_detuned`!
	var lute0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]), "instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var lute_id := int(lute0["instrument_id"])
	wsim.set_weather_override("storm", "Autumn", 18, 280, 225, 110, 9400, 105, 2000)
	wsim.set_slot_shelter(0, 2000)
	var drift_res := sim.apply_weather_climate_drift(0, lute_id, wsim)
	var blocked_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": lute_id, "target_kind": "royal_salon", "target_id": 0,
	})
	_check(bool(drift_res["ok"]) and bool(drift_res["weather_linked"]) and bool(drift_res["detuned"]) \
			and String(drift_res["status"]) == "instrument_detuned" \
			and int(drift_res["pitch_drift_cents_milli"]) > 35000 \
			and (not bool(blocked_deliv["ok"])) and String(blocked_deliv["error"]) == "instrument_detuned_requires_retuning",
		"G3.4: Live WeatherClimateSim storm humidity spikes drift > 35c -> instrument_detuned & blocks delivery",
		"drift=%d.%02dc rh=%d%% block_err=%s" % [
			int(drift_res["pitch_drift_cents_milli"]) / 1000, (int(drift_res["pitch_drift_cents_milli"]) % 1000) / 10,
			int(drift_res["humidity_bps"]) / 100, String(blocked_deliv["error"])])

	# Tuning WITHOUT dehumidifier in storm air still fails; dehumidify + master_tune restores pitch <= 2.0c!
	var tune_damp := sim.submit_command(0, &"luthier_tune_and_dehumidify", {
		"atelier_id": aid, "instrument_id": lute_id, "dehumidify": false, "tuning_effort": "master_tune",
	})
	var tune_ok := sim.submit_command(0, &"luthier_tune_and_dehumidify", {
		"atelier_id": aid, "instrument_id": lute_id, "dehumidify": true, "tuning_effort": "master_tune",
	})
	_check((not bool(tune_damp["ok"])) and String(tune_damp["error"]) == "still_damp_without_dehumidifier" \
			and bool(tune_ok["ok"]) and (not bool(tune_ok["detuned"])) \
			and int(tune_ok["pitch_drift_cents_milli"]) <= 2000 and String(tune_ok["status"]) == "concert_ready",
		"G3.5: Dehumidify + master_tune restores storm-detuned lute <= 2.0c (without dehumidify fails cleanly)",
		"damp_err=%s fixed_drift=%d.%02dc" % [
			String(tune_damp["error"]), int(tune_ok["pitch_drift_cents_milli"]) / 1000, (int(tune_ok["pitch_drift_cents_milli"]) % 1000) / 10])

	acoustics.teardown(true)
	acoustics.free()
	_digest_parts.append(["g3_organ_weather", int(org0["pitch_error_cents_milli"]), int(drift_res["pitch_drift_cents_milli"]), sim.state_hash()])


# ===================================================================== Gate G4: Live CathedralMegaprojectSim (+1800 bp), TravellingTroupeSim (+3500 bp), Royal Salon & CraftGuildSim Hallmark

func _gate_g4_cathedral_troupe_royal_salon_and_guild_hallmark() -> void:
	print("\n[Gate G4] Live CathedralMegaprojectSim (+1800 bp + Inaugural Recital), TravellingTroupeSim (+3500 bp) & CraftGuildSim Hallmark")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 117, 5760)
	ledger.join_player(0, 84021, "Master Organ-Builder Antonio", "Cremona", "imperial", 9000)

	var cath_sim := CathedralMegaprojectSim.new(WORLD_SEED + 23, 5760, 117)
	cath_sim.sync_from_chronicle(ch)
	cath_sim.register_slot(0, "Master Mason-Patron", "imperial", 4000, 84021)
	var cid: int = cath_sim.list_cathedral_ids()[0]
	var prest_before := int(cath_sim.get_cathedral(cid)["wonder_prestige_bp"])

	var trp_sim := TravellingTroupeSim.new(WORLD_SEED + 23, 5760, 117)
	trp_sim.sync_from_chronicle(ch)
	trp_sim.join_slot(0, 84021, "Impresario Antonio", 3000, "imperial")
	var home_sid: int = trp_sim.list_settlement_ids()[0]
	var ch_trp := trp_sim.submit_command(0, &"troupe_charter_company", {
		"troupe_name": "The Cremona Goldstring Players", "home_settlement_id": home_sid,
	})
	var tid := int(ch_trp["troupe_id"])
	var sc_res := trp_sim.submit_command(0, &"troupe_compose_script", {
		"troupe_id": tid, "genre": "chanson_heroic",
	})
	var sc_id := int(sc_res["script_id"])
	var perf_before := trp_sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": home_sid, "venue_kind": "covered_hall",
	})
	var box_before := int(perf_before["gross_box_office_cp"])
	var acclaim_before := int(trp_sim.get_troupe(tid)["acclaim_bp"])

	var gsim := CraftGuildSim.new(WORLD_SEED + 23, 5760, 117)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 84021, "Master Organ-Builder Antonio", 3000, "imperial")
	var gold_gid := gsim.get_guild_id_by_slug("goldsmiths")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": gold_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": gold_gid, "task_id": String((gsim.get_guild(gold_gid)["tasks"] as Array)[ti])
		}, ledger)

	var acoustics := SpatialAcousticsDirector.new()
	acoustics.setup()
	acoustics.set_environment("temperate_meadow", "clear", SpatialAcousticsDirector.PRESET_STONE_HALL_CHAPEL, 12, 4.0, 0.0, 0.92, false, 0.0, 0, false)

	var sim := LuthierOrganSim.new(WORLD_SEED + 23, 5760, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_cathedral_sim(cath_sim)
	sim.attach_troupe_sim(trp_sim)
	sim.attach_guild_sim(gsim)
	sim.attach_acoustics_director(acoustics)
	sim.bind_chronicle(ch)
	var aid := sim.list_atelier_ids()[0]
	sim.join_slot(0, 84021, "Master Organ-Builder Antonio", 9000, "imperial")

	var w0 := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 30, "season_years": 12,
	})
	var org := sim.submit_command(0, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"tin_pct": 70, "voicing_effort": "master_voicing", "cathedral_id": cid,
	})
	var lute := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var harp := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "double_manual_harpsichord", "varnish_coats": 7,
	})

	# 1. Install 16-ft Pipe-Organ into live CathedralMegaprojectSim -> +1800 bp Wonder Prestige + Inaugural Organ Recital!
	var c_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(org["instrument_id"]), "target_kind": "cathedral", "target_id": cid,
	})
	var cath_after := cath_sim.get_cathedral(cid)
	var prest_delta := int(cath_after["wonder_prestige_bp"]) - prest_before
	var toasts_0 := nf.get_toasts(0)
	var has_recital_notice := false
	for tv in toasts_0:
		var ttxt := String(tv.get("text", "")) if (tv is Dictionary) else String(tv)
		if ttxt.contains("INAUGURAL ORGAN RECITAL"):
			has_recital_notice = true
	_check(bool(c_deliv["ok"]) and bool(c_deliv["bridge_verified"]) and prest_delta == 1800 \
			and bool(cath_after.get("pipe_organ_installed", false)) and int(c_deliv["recital_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and has_recital_notice,
		"G4.1: 16-ft Pipe-Organ installed into live CathedralMegaprojectSim (+1800 bp Wonder Prestige + NoticeFeed Inaugural Recital!)",
		"cath=%s prest_delta=+%d bp recital_notice=%s" % [String(c_deliv["target_label"]), prest_delta, str(has_recital_notice)])

	# 2. Equip promoted $i64 Concert Pearwood Lute onto live TravellingTroupeSim -> +3500 bp box-office acclaim!
	var t_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(lute["instrument_id"]), "target_kind": "troupe", "target_id": tid,
	})
	var trp_after := trp_sim.get_troupe(tid)
	var perf_after := trp_sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": home_sid, "venue_kind": "covered_hall",
	})
	var box_after := int(perf_after["gross_box_office_cp"])
	_check(bool(t_deliv["ok"]) and bool(t_deliv["bridge_verified"]) \
			and int(t_deliv["acclaim_added_bp"]) == 3500 \
			and int(trp_after["masterwork_box_bonus_bp"]) >= 3500 \
			and int(trp_after["acclaim_bp"]) >= acclaim_before + 3500 \
			and box_after > box_before,
		"G4.2: Promoted $i64 Concert Pearwood Lute boosts live TravellingTroupeSim box-office & acclaim (+3500 bp)!",
		"troupe=%s box_office=%d->%d cp box_bonus=+%d bp" % [
			String(t_deliv["target_label"]), box_before, box_after, int(trp_after["masterwork_box_bonus_bp"])])

	# 3. Deliver Gilded Double-Manual Harpsichord to live Chronicle Royal Salon Patron!
	var patron_id := int((sim.salon_patrons[0] as Dictionary)["patron_id"])
	var s_deliv := sim.submit_command(0, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(harp["instrument_id"]), "target_kind": "royal_salon", "target_id": patron_id,
	})
	_check(bool(s_deliv["ok"]) and bool(s_deliv["bridge_verified"]) and int(s_deliv["net_cp"]) > 0,
		"G4.3: Gilded Double-Manual Harpsichord commissioned to live Chronicle Royal Salon Patron",
		"patron=%s net=+%d cp" % [String(s_deliv["target_label"]), int(s_deliv["net_cp"])])

	# 4. Live CraftGuildSim Masterwork Hallmark on promoted $i64 Cathedral Pipe-Organ Charter (`0 cp` drift!)
	var hm := sim.submit_luthier_guild_hallmark(0, aid, int(org["ledger_item_id"]), gsim, ledger, gold_gid)
	var acct := sim.verify_accounting_balance()
	_check(bool(hm["ok"]) and int(hm["hallmark_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and String(hm["hallmark_stamp"]).begins_with("HM-") and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4: Live CraftGuildSim Hallmark stamped onto $i64 Cathedral Pipe-Organ Charter (0 cp drift)",
		"stamp=%s score=%d bp drift=%d cp" % [String(hm["hallmark_stamp"]), int(hm["trial_score_bp"]), int(acct["drift_cp"])])

	acoustics.teardown(true)
	acoustics.free()
	_digest_parts.append(["g4_commissions", prest_delta, box_after, String(hm["hallmark_stamp"]), sim.state_hash()])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation (Slot 0 Master vs Slot 1 Hasty Maker)

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Organ-Builder vs Slot 1 Hasty Maker — ZERO Bleed)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 41, 117, 7200)
	ledger.join_player(0, 84101, "Master Organ-Builder Slot0", "Cremona", "imperial", 7000)
	ledger.join_player(1, 84102, "Hasty Maker Slot1", "Cremona", "hearthfolk", 7000)

	var wsim := WeatherClimateSim.new(8441, "temperate_meadow", 7200, true)
	wsim.set_weather_override("storm", "Autumn", 19, 300, 210, 95, 9400, 100, 1500)
	wsim.set_slot_shelter(0, 9500)
	wsim.set_slot_shelter(1, 1000)

	var sim := LuthierOrganSim.new(WORLD_SEED + 41, 7200, 117)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_weather_sim(wsim)
	sim.bind_chronicle(ch)
	var aid := sim.list_atelier_ids()[0]
	sim.join_slot(0, 84101, "Master Organ-Builder Slot0", 7000, "imperial")
	sim.join_slot(1, 84102, "Hasty Maker Slot1", 7000, "hearthfolk")

	# Slot 0: Master Organ-Builder seasons 12y spruce, voices 70/30 Cathedral Organ (<= 2c) + Concert Lute ($i64)!
	var w0 := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 24, "season_years": 12,
	})
	var org0 := sim.submit_command(0, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"tin_pct": 70, "voicing_effort": "master_voicing", "cathedral_id": 1,
	})
	var lute0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var s0_pre := sim.get_slot_state(0)
	var s0_toasts_before := nf.get_toasts(0).size()

	# Slot 1: Hasty Maker triggers green spruce crack, sour organ voicing & storm-detuned harpsichord!
	var w1_green := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 10, "season_years": 0,
	})
	var s1_crack := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_green["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 2,
	})
	var w1_dry := sim.submit_command(1, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 18, "season_years": 10,
	})
	var s1_sour := sim.submit_command(1, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_dry["tonewood_lot_id"]),
		"tin_pct": 28, "voicing_effort": "rushed_sloppy", "cathedral_id": 1,
	})
	var s1_harp := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w1_dry["tonewood_lot_id"]),
		"instrument_class": "double_manual_harpsichord", "varnish_coats": 4,
	})
	var s1_detune := sim.apply_weather_climate_drift(1, int(s1_harp["instrument_id"]), wsim)

	var s0_post := sim.get_slot_state(0)
	var s1_post := sim.get_slot_state(1)
	var no_bleed := int(s0_post["coin_cp"]) == int(s0_pre["coin_cp"]) \
		and int(s0_post["cracked_soundboards"]) == 0 and int(s0_post["sour_voicings"]) == 0 \
		and int(s0_post["storm_detunes"]) == 0 and nf.get_toasts(0).size() == s0_toasts_before \
		and (not bool(s1_crack["ok"])) and (not bool(s1_sour["ok"])) and bool(s1_detune["detuned"]) \
		and int(s1_post["cracked_soundboards"]) == 1 and int(s1_post["sour_voicings"]) == 1 \
		and int(s1_post["storm_detunes"]) == 1
	_check(no_bleed, "G5.1: Slot 1 cracked soundboards, sour pipe voicings & storm detuning cause ZERO bleed into Slot 0!",
		"s0_coin=%d(unchanged) s0_defects=0 s1_crack=%d s1_sour=%d s1_detune=%d" % [
			int(s0_post["coin_cp"]), int(s1_post["cracked_soundboards"]), int(s1_post["sour_voicings"]), int(s1_post["storm_detunes"])])

	# Cross-slot ownership hijack attempts MUST fail cleanly!
	var steal_wood := sim.submit_command(1, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 4,
	})
	var steal_tune := sim.submit_command(1, &"luthier_tune_and_dehumidify", {
		"atelier_id": aid, "instrument_id": int(lute0["instrument_id"]),
		"dehumidify": true, "tuning_effort": "master_tune",
	})
	var steal_deliv := sim.submit_command(1, &"luthier_deliver_patron_commission", {
		"atelier_id": aid, "instrument_id": int(org0["instrument_id"]),
		"target_kind": "cathedral", "target_id": 1,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(steal_wood["ok"])) and String(steal_wood["error"]) == "tonewood_not_owned_by_slot" \
			and (not bool(steal_tune["ok"])) and String(steal_tune["error"]) == "instrument_not_owned_by_slot" \
			and (not bool(steal_deliv["ok"])) and String(steal_deliv["error"]) == "instrument_not_owned_by_slot" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Cross-slot hijack attempts cleanly rejected & 2P accounting exact (0 cp drift)",
		"wood=%s tune=%s deliv=%s drift=%d cp" % [
			String(steal_wood["error"]), String(steal_tune["error"]), String(steal_deliv["error"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_2p", int(s0_post["coin_cp"]), int(s1_post["coin_cp"]), sim.state_hash()])


# ===================================================================== Gate G6: Lossless $i64 Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(131)
	var ledger := ItemLedger.new(null, WORLD_SEED + 61, 118, 8640)
	ledger.join_player(0, 84201, "Master Luthier Antonio", "Cremona", "imperial", 8000)

	var sim := LuthierOrganSim.new(WORLD_SEED + 61, 8640, 118)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var aid := sim.list_atelier_ids()[0]
	sim.join_slot(0, 84201, "Master Luthier Antonio", 8000, "imperial")

	var w0 := sim.submit_command(0, &"luthier_harvest_and_season_tonewood", {
		"atelier_id": aid, "compartment_id": 0, "wood_kind": "alpine_spruce", "billets": 24, "season_years": 12,
	})
	var org0 := sim.submit_command(0, &"luthier_cast_and_voice_pipe_organ", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"tin_pct": 70, "voicing_effort": "master_voicing", "cathedral_id": 1,
	})
	var harp0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "double_manual_harpsichord", "varnish_coats": 6,
	})
	var lute0 := sim.submit_command(0, &"luthier_build_string_instrument", {
		"atelier_id": aid, "tonewood_lot_id": int(w0["tonewood_lot_id"]),
		"instrument_class": "pearwood_lute", "varnish_coats": 6,
	})
	var org_iid := int(org0["ledger_item_id"])
	var harp_iid := int(harp0["ledger_item_id"])
	var lute_iid := int(lute0["ledger_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := LuthierOrganSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 61 \
			and sim_json.instruments.has(int(org0["instrument_id"])) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "luthiers_pipe_organs_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_luthiers_pipe_organs_test.rlmsav")
	if tmp_path == "realmgdx_luthiers_pipe_organs_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://luthiers_pipe_organs_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 61, 118, 8640)
	var unp := LuthierOrganSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: LuthierOrganSim = unp.get("sim", null)
	var org_rt: ItemModel = restored_ledger.get_item(0, org_iid)
	var harp_rt: ItemModel = restored_ledger.get_item(0, harp_iid)
	var lute_rt: ItemModel = restored_ledger.get_item(0, lute_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := LuthierOrganSim.unpack_format3_envelope(bad_magic)
	var r_bc := LuthierOrganSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and org_rt != null and org_rt.item_id == org_iid and org_rt.promoted \
		and harp_rt != null and harp_rt.item_id == harp_iid and harp_rt.promoted \
		and lute_rt != null and lute_rt.item_id == lute_iid and lute_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/luthiers/**!
	var files := _list_gd_files("res://crafting/luthiers")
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
		RealmRng.to_hex64(org_iid),
		RealmRng.to_hex64(harp_iid),
		RealmRng.to_hex64(lute_iid),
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
