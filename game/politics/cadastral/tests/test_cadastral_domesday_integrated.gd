extends SceneTree
## Integrated Headless 28-Gate Verification Suite for Medieval Illuminated Cadastral Surveying,
## Groma & Iron Chain Measurement, Royal Domesday Tax-Roll Books & Boundary-Stone Law
## natively inside `game/politics/cadastral/`.
##
## Run TWICE for 100% bit-identical SHA-256 CADASTRAL_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://politics/cadastral/tests/test_cadastral_domesday_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8901890189018901   # > 2^52, genuinely exercises lossless `$i64` JSON encoding!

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
	print("=== REALMGDX CADASTRAL SURVEYING, GROMA & IRON CHAIN, DOMESDAY BOOK & BOUNDARY-STONE LAW (28-GATE SUITE) ===")

	CadastralDomesdaySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_instruments_optics_weather_cartography()
	_gate_g3_domesday_vellum_estates_dynasty_and_tax_audits()
	_gate_g4_rogationtide_bounds_and_tampering_felony()
	_gate_g5_2p_coop_gamesession_commandbus_isolation()
	_gate_g6_lossless_i64_and_format3_save_roundtrip()
	_gate_g7_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("CADASTRAL_DIGEST=%s" % digest)
	print("=== CADASTRAL DOMESDAY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 149) -> Object:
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


# ==============================================================================
# Gate G1 (9 gates): 5 CommandOps + 4x4=16 Cadastral Dioramas + 3 Negative Controls
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Cadastral CommandOps & 4 Cadastral Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in CadastralDomesdaySim.CADASTRAL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"cadastral_survey_parcel", {"parcel_id": 1001})
	var bad_type := CommandOps.check_args(&"cadastral_survey_parcel", {"parcel_id": "not_int", "instrument_kind": "groma_iron_chain"})
	_check(cmds_ok and CadastralDomesdaySim.CADASTRAL_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Cadastral CommandOps registered & strict arg/type schema enforced",
		"ops=%d missing_err=%s type_err=%s" % [CadastralDomesdaySim.CADASTRAL_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in CadastralVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = CadastralVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := CadastralVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 31, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], CadastralVoxelBuilder.GROUND_PAD_DEPTH)
			var res := CadastralVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := CadastralVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 31})
		var pad_a := _make_padded_volume(p_a["lot_size"], CadastralVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := CadastralVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], CadastralVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := CadastralVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 cadastral/Exchequer/Groma/Mere-Stone/Moot builds verified — palette < 255 & matte cloth (§3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# 3 Negative Controls: injected floater, lot overflow & swaying exchequer_green cloth MUST be caught!
	var nc_p := CadastralVoxelBuilder.plan_for({"assembly_id": &"royal_exchequer_domesday_scriptorium", "seed": 8999})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], CadastralVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := CadastralVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"brass"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 68, nc_o.z + 88, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 30, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"exchequer_green"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.42
	var cloth_neg := CadastralVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying exchequer_green Checkered Counting Cloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ==============================================================================
# Gate G2 (5 gates): Chronicle Anchoring, Integer Perch Geometry, OpticsLensSim, WeatherClimateSim & CartographySim
# ==============================================================================

func _gate_g2_chronicle_instruments_optics_weather_cartography() -> void:
	print("\n[Gate G2] Live Chronicle Shires, Integer Perch Geometry, OpticsLensSim Cristallo Dioptra, Weather & CartographySim")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)

	var carto := CartographySim.new(WORLD_SEED + 1, 1440 * 14, 119)
	carto.sync_from_chronicle(ch)
	carto.join_slot(0, 96001, "Surveyor-Royal Hugh de Lacy", 2500, "imperial")

	# Prepare live OpticsLensSim with a genuine Murano Venetian Cristallo annealed & ground instrument for Slot 0!
	var optics := OpticsLensSim.new(WORLD_SEED + 2, 1440 * 14, 119)
	optics.join_slot(0, 96001, "Surveyor-Royal Hugh de Lacy", 4000, "imperial")
	optics.join_slot(1, 96002, "Apprentice Piers", 2000, "hearthfolk")
	optics.audit_guild_or_beacon(0, "grant_monopoly_charter", 0, 0)
	var blank_r := optics.commission_glass_blank(0, "venetian_cristallo", "slow_lehr_anneal", 0, null, null, false, false, false)
	var inst_r := optics.grind_optical_instrument(0, int(blank_r["blank_id"]), "mariners_spyglass_galilean", "venetian_rouge", "brass_mahogany")
	var cristallo_iid := int(inst_r.get("instrument_id", 0))

	var w_clear := WeatherClimateSim.new(8911, "temperate_meadow", 720, true)
	w_clear.set_weather_override("clear", "Spring", 12, 70, 180, 175, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(8912, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 14, 140, 210, 120, 6800, 220, 0)
	var w_fog := WeatherClimateSim.new(8913, "temperate_meadow", 420, true)
	w_fog.set_weather_override("fog", "Autumn", 7, 35, 160, 95, 350, 68, 0)

	var sim := CadastralDomesdaySim.new(WORLD_SEED, 1440 * 14 + 600, 119)
	sim.attach_subsystems({
		"cartography_sim": carto,
		"optics_sim": optics,
		"weather_sim": w_clear,
		"notice_feed": nf,
	})
	var bres := sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Surveyor-Royal Hugh de Lacy", 3000, "Royal Cadastral Surveyor", "imperial")
	sim.join_slot(1, 96002, "Apprentice Piers", 2000, "Hundred Bailiff", "hearthfolk")

	# Verify all 5 medieval parcel classes anchored with exact integer 1 acre = 160 sq_perches & 100% RoT arms!
	var seen_classes := {}
	var geom_exact := true
	for pid: int in sim.list_parcel_ids():
		var pr := sim.get_parcel(pid)
		seen_classes[String(pr["parcel_class"])] = true
		var expected_sq := int(pr["width_p"]) * int(pr["height_p"])
		var expected_ac := expected_sq / CadastralDomesdaySim.SQ_PERCHES_PER_ACRE
		if int(pr["sq_perches"]) != expected_sq or int(pr["acres"]) != expected_ac:
			geom_exact = false
	var shire0 := sim.get_shire(sim.list_shire_ids()[0])
	var rot_ok := bool(shire0["exchequer_rot_ok"]) and bool(shire0["shire_rot_ok"])

	_check(bool(bres["ok"]) and sim.list_shire_ids().size() >= 3 and seen_classes.size() == 5 and geom_exact and rot_ok,
		"G2.1: Live Chronicle shires & all 5 parcel classes anchored with exact integer perch/rood/acre math & 100% RoT Heraldry",
		"shires=%d parcels=%d classes=%d exchequer_arms='%s'" % [
			sim.list_shire_ids().size(), sim.list_parcel_ids().size(), seen_classes.size(), String(shire0["exchequer_blazon"])])

	var pid0 := sim.list_parcel_ids()[0]
	var pid1 := sim.list_parcel_ids()[1]
	sim.assign_parcel_owner(0, pid0)
	sim.assign_parcel_owner(1, pid1)

	# Negative Control: Hemp rope FAILS in live WeatherClimateSim rain!
	sim.attach_weather_sim(w_rain)
	var rain_fail := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "hemp_rope"})
	_check((not bool(rain_fail["ok"])) and String(rain_fail.get("error", "")) == "hemp_rope_rain_stretch_failed" and bool(rain_fail.get("weather_coupled", false)),
		"G2.2 NegControl: Knotted hemp rope survey rejected in live WeatherClimateSim rain (`hemp_rope_rain_stretch_failed`)",
		"err=%s precip_bps=%d" % [String(rain_fail.get("error", "")), int(rain_fail.get("precipitation_bps", 0))])

	# Negative Control: Heavy fog degrades optical triangulation line-of-sight!
	sim.attach_weather_sim(w_fog)
	var fog_groma := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"})
	var fog_dioptra := sim.submit_command(0, &"cadastral_survey_parcel", {
		"parcel_id": pid0, "instrument_kind": "optics_cristallo_dioptra", "optics_instrument_id": cristallo_iid,
	})
	_check((not bool(fog_groma["ok"])) and String(fog_groma.get("error", "")) == "fog_degrades_optical_sighting" \
			and (not bool(fog_dioptra["ok"])) and String(fog_dioptra.get("error", "")) == "fog_degrades_optical_sighting",
		"G2.3 NegControl: Live WeatherClimateSim heavy fog (68m vis) degrades Groma & Dioptra optical sighting until clear sky",
		"vis=%dm groma_err=%s dioptra_err=%s" % [int(fog_dioptra.get("visibility_m", 0)), String(fog_groma.get("error", "")), String(fog_dioptra.get("error", ""))])

	# Clear-sky 3-tier precision ladder: hemp_rope (±140cm) > groma_iron_chain (±28cm) > optics_cristallo_dioptra (±6cm)!
	sim.attach_weather_sim(w_clear)
	var s_hemp := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "hemp_rope"})
	var s_groma := sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"})
	var s_dioptra := sim.submit_command(0, &"cadastral_survey_parcel", {
		"parcel_id": pid0, "instrument_kind": "optics_cristallo_dioptra", "optics_instrument_id": cristallo_iid,
	})
	var ladder_ok := bool(s_hemp["ok"]) and bool(s_groma["ok"]) and bool(s_dioptra["ok"]) \
		and int(s_hemp["error_cm"]) == 140 and int(s_groma["error_cm"]) == 28 and int(s_dioptra["error_cm"]) == 6 \
		and (not bool(s_hemp["high_court_admissible"])) and bool(s_groma["high_court_admissible"]) \
		and (not bool(s_groma["high_court_definitive"])) and bool(s_dioptra["high_court_definitive"]) \
		and bool(s_dioptra["optics_coupled"]) and bool(s_dioptra["cartography_coupled"])
	_check(ladder_ok,
		"G2.4: Clear-sky 3-tier survey precision ladder verified (±140cm Hemp < ±28cm Groma < ±6cm live OpticsLensSim Cristallo Dioptra + CartographySim pin)",
		"hemp=±%dcm groma=±%dcm dioptra=±%dcm high_court=%s" % [
			int(s_hemp["error_cm"]), int(s_groma["error_cm"]), int(s_dioptra["error_cm"]), str(bool(s_dioptra["high_court_definitive"]))])

	# Negative Control: Slot 1 has NO Cristallo optical lens in live OpticsLensSim -> rejected cleanly!
	var no_lens := sim.submit_command(1, &"cadastral_survey_parcel", {"parcel_id": pid1, "instrument_kind": "optics_cristallo_dioptra"})
	_check((not bool(no_lens["ok"])) and String(no_lens.get("error", "")) == "optics_cristallo_lens_required",
		"G2.5 NegControl: Cristallo Dioptra survey without a live OpticsLensSim Cristallo lens rejected (`optics_cristallo_lens_required`)",
		"err=%s" % String(no_lens.get("error", "")))

	_digest_parts.append(["g2_surveys", int(s_hemp["error_cm"]), int(s_groma["error_cm"]), int(s_dioptra["error_cm"]), RealmRng.to_hex64(int(s_dioptra["survey_id"]))])


# ==============================================================================
# Gate G3 (5 gates): Great Domesday Book (`PapermillVellumSim` + `ManorEstateSim` + `NobleDynastySim` + `$i64` `ItemLedger`) & Concealed-Hide 200% Audit
# ==============================================================================

func _gate_g3_domesday_vellum_estates_dynasty_and_tax_audits() -> void:
	print("\n[Gate G3] Great Domesday Book (PapermillVellumSim + ManorEstateSim + NobleDynastySim + $i64 ItemLedger) & Concealed-Hide 200% Surcharge")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 3, 119, 1440 * 14)
	ledger.join_player(0, 96101, "Baron Edmund of Harrowford", "Harrowford", "imperial", 5000)
	ledger.join_player(1, 96102, "Reeve Walter the Fox", "Harrowford", "hearthfolk", 5000)

	# 1. Live PapermillVellumSim: stretch museum Royal Calfskin Vellum + brew Archival Iron-Gall Ink + brew cheap Soot-Water Ink!
	var pm := PapermillVellumSim.new(WORLD_SEED + 4, 1440 * 14, 119)
	pm.attach_notice_feed(nf)
	pm.bind_chronicle(ch)
	pm.join_slot(0, 96101, "Baron Edmund of Harrowford", 4000, "imperial")
	var mid0 := pm.list_mill_ids()[0]
	var vel_r := pm.stretch_calfskin_vellum(0, mid0, 3, 30, true)
	var ink_good_r := pm.brew_ink(0, mid0, "archival_iron_gall", 3)
	var ink_soot_r := pm.brew_ink(0, mid0, "washable_soot_water", 2)
	var vellum_bid := int(vel_r["batch_id"])
	var ink_good_id := int(ink_good_r["ink_batch_id"])
	var ink_soot_id := int(ink_soot_r["ink_batch_id"])

	# 2. Live ManorEstateSim: purchase a real hilltop_lord_manor deed for Slot 0!
	var est_sim := ManorEstateSim.new(WORLD_SEED + 5, 1440 * 14, 119)
	est_sim.attach_notice_feed(nf)
	est_sim.bind_chronicle(ch)
	est_sim.join_slot(0, 96101, "Baron Edmund of Harrowford", 4000, "imperial")
	var deed_r := est_sim.purchase_deed(0, "hilltop_lord_manor", 0, "Harrowford High Manor")
	var estate_id := int(deed_r["estate_id"])
	var est_prestige_before := int(est_sim.get_estate(estate_id)["prestige_score"])

	# 3. Live NobleDynastySim: anchor Chronicle houses & register Slot 0's noble house!
	var dyn_sim := NobleDynastySim.new(WORLD_SEED + 6, 1440 * 14, 119)
	dyn_sim.attach_notice_feed(nf)
	dyn_sim.sync_from_chronicle(ch)
	dyn_sim.join_slot(0, 96101, "Baron Edmund of Harrowford", 4000, "imperial")
	var h_reg := dyn_sim.register_house({"name": "House Harrowford", "owner_slot": 0, "prestige_bp": 6400, "culture_id": "imperial"})
	var house_id := int(h_reg["house_id"])
	var house_prestige_before := int(dyn_sim.get_house(house_id)["prestige_bp"])

	var sim := CadastralDomesdaySim.new(WORLD_SEED + 7, 1440 * 14 + 600, 119)
	sim.attach_subsystems({
		"papermill_sim": pm,
		"estate_sim": est_sim,
		"dynasty_sim": dyn_sim,
		"item_ledger": ledger,
		"notice_feed": nf,
	})
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96101, "Baron Edmund of Harrowford", 5000, "Lord of Harrowford", "imperial")
	sim.join_slot(1, 96102, "Reeve Walter the Fox", 5000, "Manor Tax-Farmer", "hearthfolk")

	var pid0 := sim.list_parcel_ids()[0]
	var pid1 := sim.list_parcel_ids()[1]
	sim.assign_parcel_owner(0, pid0)
	sim.assign_parcel_owner(1, pid1)

	# Survey Slot 0's arable ploughland with Groma & Iron Chain first
	sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"})

	# Negative Control FIRST: Cheap washable soot-water ink REJECTED by Royal Exchequer (`exchequer_ink_rejected`)!
	var bad_ink := sim.submit_command(0, &"cadastral_enroll_domesday", {
		"parcel_id": pid0, "vellum_batch_id": vellum_bid, "ink_batch_id": ink_soot_id,
		"estate_id": estate_id, "house_id": house_id,
	})
	_check((not bool(bad_ink["ok"])) and String(bad_ink.get("error", "")) == "exchequer_ink_rejected" \
			and bool(bad_ink.get("papermill_coupled", false)) and sim.domesday_book.is_empty(),
		"G3.2 NegControl: Cheap washable soot-water ink rejected by Royal Exchequer (`exchequer_ink_rejected`), 0 charters minted",
		"err=%s ink_years=%d" % [String(bad_ink.get("error", "")), int(bad_ink.get("ink_archival_years", 0))])

	# Positive Path: Royal Calfskin Vellum + Archival Iron-Gall Ink -> 500yr Sealed Domesday Land Charter!
	var enr := sim.submit_command(0, &"cadastral_enroll_domesday", {
		"parcel_id": pid0, "vellum_batch_id": vellum_bid, "ink_batch_id": ink_good_id,
		"estate_id": estate_id, "house_id": house_id,
	})
	var charter_id := int(enr.get("charter_id", 0))
	var lid := int(enr.get("ledger_item_id", 0))
	var item_rec: ItemModel = ledger.get_item(0, lid)
	var est_prestige_after := int(est_sim.get_estate(estate_id)["prestige_score"])
	var house_prestige_after := int(dyn_sim.get_house(house_id)["prestige_bp"])

	var enr_ok := bool(enr["ok"]) and charter_id > RealmRng.MAX_JSON_SAFE_INT and lid > RealmRng.MAX_JSON_SAFE_INT \
		and item_rec != null and item_rec.promoted and int(enr["archival_years"]) >= 500 \
		and bool(enr["indefeasible_crown_title"]) and bool(enr["papermill_coupled"]) \
		and bool(enr["estate_coupled"]) and (est_prestige_after == est_prestige_before + CadastralDomesdaySim.ESTATE_PRESTIGE_BONUS) \
		and bool(enr["dynasty_coupled"]) and (house_prestige_after == house_prestige_before + CadastralDomesdaySim.DYNASTY_DOMESDAY_PRESTIGE_BP)
	_check(enr_ok,
		"G3.1: Great Domesday Book enrollment on Royal Vellum + Archival Iron-Gall mints promoted $i64 500yr Charter & boosts ManorEstateSim + NobleDynastySim",
		"charter=0x%s est_prestige=%d->%d house_bp=%d->%d collateral=%d cp" % [
			RealmRng.to_hex64(charter_id).substr(0, 10), est_prestige_before, est_prestige_after,
			house_prestige_before, house_prestige_after, int(enr["loan_collateral_cp"])])

	# Honest Danegeld collection for Slot 0
	var p0_data := sim.get_parcel(pid0)
	var honest := sim.submit_command(0, &"cadastral_collect_exchequer_geld", {
		"parcel_id": pid0,
		"declared_hides_hundredths": int(p0_data["true_hides_hundredths"]),
		"audit_resurvey": true,
	})
	_check(bool(honest["ok"]) and String(honest["status"]) == "danegeld_paid_in_full" \
			and int(honest["collected_cp"]) == int(p0_data["annual_danegeld_cp"]) and int(honest["surcharge_cp"]) == 0,
		"G3.3: Honest annual Exchequer Danegeld collected cleanly in exact integer copper",
		"collected=%d cp hides=%d/100" % [int(honest["collected_cp"]), int(p0_data["true_hides_hundredths"])])

	# Concealed-Hide Tax Evasion Resurvey for Slot 1: declares half his true hides to dodge geld!
	var p1_data := sim.get_parcel(pid1)
	var true_h1 := int(p1_data["true_hides_hundredths"])
	var fake_h1 := maxi(10, true_h1 / 2)
	var evasion := sim.submit_command(1, &"cadastral_collect_exchequer_geld", {
		"parcel_id": pid1,
		"declared_hides_hundredths": fake_h1,
		"audit_resurvey": true,
		"evasion_years": 2,
	})
	var back_cp := int(evasion.get("back_tax_cp", 0))
	var sur_cp := int(evasion.get("surcharge_cp", 0))
	_check(bool(evasion["ok"]) and String(evasion["status"]) == "concealed_hide_arrears_assessed" \
			and back_cp > 0 and sur_cp == back_cp * 2 and int(evasion["collected_cp"]) == back_cp + sur_cp,
		"G3.4: Concealed-hide tax evasion exposed by iron-chain resurvey (`concealed_hide_arrears_assessed`: back-tax + 200% statutory surcharge)",
		"true=%d/100 declared=%d/100 back=%d cp + 200%% surcharge=%d cp = %d cp" % [
			true_h1, fake_h1, back_cp, sur_cp, int(evasion["collected_cp"])])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G3.5: Exact $i64 copper conservation verified across surveys, Domesday seal fees, danegeld & 200% surcharges",
		"drift=%d cp exchequer=%d cp surcharge_vault=%d cp" % [
			int(bal["drift_cp"]), int(bal["exchequer_treasury_cp"]), int(bal["exchequer_surcharge_vault_cp"])])

	_digest_parts.append(["g3_domesday_tax", RealmRng.to_hex64(charter_id), RealmRng.to_hex64(lid), back_cp, sur_cp, int(bal["current_total_cp"])])


# ==============================================================================
# Gate G4 (4 gates): Rogationtide Beating-the-Bounds vs Overnight Mere-Stone Tampering Felony (`TrialSim` + `RoyalAssizeSim` + `NoticeFeed`)
# ==============================================================================

func _gate_g4_rogationtide_bounds_and_tampering_felony() -> void:
	print("\n[Gate G4] Rogationtide Beating-the-Bounds Harmony vs Boundary-Stone Tampering Felony (TrialSim + RoyalAssizeSim + NoticeFeed)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 21)
	tsim.notice_feed = nf

	var assize := RoyalAssizeSim.new(WORLD_SEED + 22, 1440 * 14, 119)
	assize.attach_trial_sim(tsim)
	assize.attach_notice_feed(nf)
	assize.bind_chronicle(ch)
	assize.join_slot(0, 96201, "Lady Beatrice of Meadowbrook", 3000, "Complainant", "imperial")
	assize.join_slot(1, 96202, "Squire Godwin Stone-Mover", 3000, "Encroacher", "clanfolk")

	var sim := CadastralDomesdaySim.new(WORLD_SEED + 23, 1440 * 14 + 600, 119)
	sim.attach_subsystems({
		"trial_sim": tsim,
		"assize_sim": assize,
		"notice_feed": nf,
	})
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96201, "Lady Beatrice of Meadowbrook", 3000, "Freeholder", "imperial")
	sim.join_slot(1, 96202, "Squire Godwin Stone-Mover", 3000, "Neighbouring Squire", "clanfolk")

	# Pick the fertile watermeadow_hay parcel for Slot 0!
	var meadow_pid := 0
	for pid: int in sim.list_parcel_ids():
		if String(sim.get_parcel(pid)["parcel_class"]) == "watermeadow_hay":
			meadow_pid = pid
			break
	sim.assign_parcel_owner(0, meadow_pid)
	var orig_acres := int(sim.get_parcel(meadow_pid)["acres"])

	# 1. Clean Rogationtide Beating-the-Bounds walk -> 4/4 Mere-Stones match -> +600 bp parish harmony & boundary immunity!
	var harm_before := int(sim.get_slot_state(0)["parish_harmony_bp"])
	var rog := sim.submit_command(0, &"cadastral_beat_the_bounds", {"parcel_id": meadow_pid})
	var harm_after := int(sim.get_slot_state(0)["parish_harmony_bp"])
	_check(bool(rog["ok"]) and String(rog["status"]) == "bounds_verified_intact" and int(rog["verified_stones"]) == 4 \
			and harm_after == harm_before + CadastralDomesdaySim.ROGATION_HARMONY_BONUS_BP \
			and bool(rog["boundary_immunity_active"]) and bool(rog["proclamation_sent"]),
		"G4.1: Annual Rogationtide Beating-the-Bounds verifies 4/4 Mere-Stone hashes (+600 bp parish harmony, boundary immunity & NoticeFeed proclamation)",
		"harmony=%d->%d bp immunity=%s" % [harm_before, harm_after, str(bool(rog["boundary_immunity_active"]))])

	# 2. Negative Control Setup: Slot 1 uproots & moves Slot 0's NE Mere-Stone overnight to encroach 12 acres of fertile watermeadow!
	var tamp := sim.submit_command(1, &"cadastral_tamper_or_audit_stone", {
		"parcel_id": meadow_pid, "corner": "NE", "action": "tamper_move_stone", "encroach_acres": 12,
	})
	var rog_after_tamper := sim.submit_command(0, &"cadastral_beat_the_bounds", {"parcel_id": meadow_pid})
	_check(bool(tamp["ok"]) and int(tamp["encroached_acres"]) == 12 and bool(tamp["stone_hash_broken"]) \
			and int(sim.get_parcel(meadow_pid)["acres"]) == orig_acres - 12 \
			and String(rog_after_tamper["status"]) == "boundary_discrepancy_detected" and int(rog_after_tamper["displaced_stones"]) == 1,
		"G4.2 NegControl: Overnight Mere-Stone uprooting encroaches 12 watermeadow acres, breaks seal hash & trips Beating-the-Bounds alert",
		"acres=%d->%d displaced=%d" % [orig_acres, int(sim.get_parcel(meadow_pid)["acres"]), int(rog_after_tamper["displaced_stones"])])

	# 3. Shire Triangulation Resurvey catches felony -> TrialSim (`landmark_tampering_felony`) + RoyalAssizeSim + 12-acre restoration + double restitution + 360 cp Crown fine + Sheriff Proclamation!
	var vic_coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var off_coin_before := int(sim.get_slot_state(1)["coin_cp"])
	var audit := sim.submit_command(0, &"cadastral_tamper_or_audit_stone", {
		"parcel_id": meadow_pid, "corner": "NE", "action": "triangulate_audit_stone",
	})
	var vic_coin_after := int(sim.get_slot_state(0)["coin_cp"])
	var off_coin_after := int(sim.get_slot_state(1)["coin_cp"])
	var ts_off := tsim.get_slot_status(1)
	var ts_vic := tsim.get_slot_status(0)
	var exp_restitution := 12 * int(sim.get_parcel(meadow_pid)["damage_cp_per_acre"]) * 2

	var felony_ok := bool(audit["ok"]) and String(audit["verdict"]) == "landmark_tampering_felony" \
		and int(audit["restored_acres"]) == 12 and int(sim.get_parcel(meadow_pid)["acres"]) == orig_acres \
		and int(audit["double_restitution_cp"]) == exp_restitution \
		and int(audit["crown_fine_cp"]) == CadastralDomesdaySim.LANDMARK_TAMPERING_CROWN_FINE_CP \
		and vic_coin_after == vic_coin_before + exp_restitution \
		and off_coin_after == off_coin_before - (exp_restitution + CadastralDomesdaySim.LANDMARK_TAMPERING_CROWN_FINE_CP) \
		and bool(audit["trial_coupled"]) and int(audit["trial_crime_id"]) > 0 and bool(ts_off["wanted"]) \
		and (not bool(ts_vic["wanted"])) and bool(audit["assize_coupled"]) and bool(audit["sheriff_proclamation_sent"])
	_check(felony_ok,
		"G4.3: Triangulation resurvey prosecutes `landmark_tampering_felony` via live TrialSim + RoyalAssizeSim, restores 12 acres, enforces double restitution + 360 cp Crown fine & Sheriff Proclamation",
		"restored=%dac restit=%d cp fine=%d cp trial_crime=%d assize=0x%s" % [
			int(audit["restored_acres"]), int(audit["double_restitution_cp"]), int(audit["crown_fine_cp"]),
			int(audit["trial_crime_id"]), RealmRng.to_hex64(int(audit["assize_case_id"])).substr(0, 10)])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G4.4: Zero copper conservation drift after felony double-restitution & 360 cp Crown fine",
		"drift=%d cp crown_fines_vault=%d cp" % [int(bal["drift_cp"]), int(bal["crown_fines_vault_cp"])])

	_digest_parts.append(["g4_felony", RealmRng.to_hex64(int(audit["felony_id"])), int(audit["restored_acres"]), exp_restitution, int(audit["crown_fine_cp"])])


# ==============================================================================
# Gate G5 (2 gates): Strict 2-Player Co-op `GameSession`/`PlayerSlots`/`CommandBus` Isolation
# ==============================================================================

func _gate_g5_2p_coop_gamesession_commandbus_isolation() -> void:
	print("\n[Gate G5] Strict 2-Player Co-op GameSession / PlayerSlots / CommandBus Isolation (0 Bleed)")
	var gs := GameSession.new(WORLD_SEED + 30, "cadastral-coop-2p", true)
	gs.slots.join(77001, 100, 0)
	gs.slots.join(77002, 100, 1)

	var sim := CadastralDomesdaySim.new(WORLD_SEED + 31, 1440 * 14 + 600, 119)
	sim.attach_notice_feed(gs.notice_feed)
	sim.join_slot(0, 77001, "Surveyor Alice (P1)", 3000, "Royal Surveyor", "imperial")
	sim.join_slot(1, 77002, "Surveyor Bernard (P2)", 3000, "Shire Surveyor", "hearthfolk")

	var pid0 := sim.list_parcel_ids()[0]
	var pid1 := sim.list_parcel_ids()[1]
	sim.assign_parcel_owner(0, pid0)
	sim.assign_parcel_owner(1, pid1)

	var dispatch_results: Array[Dictionary] = []
	gs.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatch_results.append(sim.execute_command(cmd))

	# Snapshot Slot 1 before Slot 0 executes 3 commands via CommandBus!
	var s1_hash_before := sim.slot_hash(1)

	var c1 := GameCommand.new()
	c1.slot = 0; c1.actor_id = 77001; c1.client_seq = 1; c1.op = &"cadastral_survey_parcel"
	c1.args = {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"}
	var c2 := GameCommand.new()
	c2.slot = 0; c2.actor_id = 77001; c2.client_seq = 2; c2.op = &"cadastral_enroll_domesday"
	c2.args = {"parcel_id": pid0, "vellum_batch_id": 1, "ink_batch_id": 1}
	var c3 := GameCommand.new()
	c3.slot = 0; c3.actor_id = 77001; c3.client_seq = 3; c3.op = &"cadastral_beat_the_bounds"
	c3.args = {"parcel_id": pid0}

	var e1 := gs.bus.submit(c1)
	var e2 := gs.bus.submit(c2)
	var e3 := gs.bus.submit(c3)
	var flushed := gs.bus.flush()

	var s1_hash_after := sim.slot_hash(1)
	var cross_own := sim.submit_command(1, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "groma_iron_chain"})

	var iso_ok := e1 == "" and e2 == "" and e3 == "" and flushed == 3 and dispatch_results.size() == 3 \
		and bool(dispatch_results[0]["ok"]) and bool(dispatch_results[1]["ok"]) and bool(dispatch_results[2]["ok"]) \
		and s1_hash_before == s1_hash_after \
		and (not bool(cross_own["ok"])) and String(cross_own.get("error", "")) == "parcel_owned_by_other_slot" \
		and bool(sim.verify_accounting_balance()["ok"])
	_check(iso_ok,
		"G5.1: 2P Co-op GameSession/CommandBus isolation verified — Slot 0 ops leave Slot 1 bit-identical & cross-slot parcel takeover blocked",
		"flushed=%d s1_unchanged=%s cross_err=%s" % [flushed, str(s1_hash_before == s1_hash_after), String(cross_own.get("error", ""))])

	# Spoofed CommandBus check: Slot 1 cannot submit a command targeting Slot 0's actor_id!
	var spoof := GameCommand.new()
	spoof.slot = 1; spoof.actor_id = 77001; spoof.client_seq = 1; spoof.op = &"cadastral_beat_the_bounds"
	spoof.args = {"parcel_id": pid0}
	var spoof_err := gs.bus.submit(spoof)
	_check(spoof_err != "" and spoof_err.find("does not own actor") >= 0,
		"G5.2 NegControl: CommandBus rejects Slot 1 spoofing Slot 0's actor_id",
		"err=%s" % spoof_err)

	_digest_parts.append(["g5_coop", s1_hash_after, sim.slot_hash(0)])


# ==============================================================================
# Gate G6 (2 gates): Lossless `$i64` `export_state_dict()`/`import_state_dict()` & `SaveGame` Format-3 `.rlmsav`
# ==============================================================================

func _gate_g6_lossless_i64_and_format3_save_roundtrip() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict() & SaveGame Format-3 .rlmsav Round-Trip")
	var ledger := ItemLedger.new(null, WORLD_SEED + 40, 119, 1440 * 14)
	ledger.join_player(0, 96301, "Chancellor Hugh", "Harrowford", "imperial", 5000)
	ledger.join_player(1, 96302, "Bailiff Richard", "Harrowford", "hearthfolk", 5000)

	var sim := CadastralDomesdaySim.new(WORLD_SEED + 41, 1440 * 14 + 600, 119)
	sim.attach_item_ledger(ledger)
	sim.join_slot(0, 96301, "Chancellor Hugh", 5000, "Royal Chancellor", "imperial")
	sim.join_slot(1, 96302, "Bailiff Richard", 5000, "Shire Bailiff", "hearthfolk")
	var pid0 := sim.list_parcel_ids()[0]
	var pid1 := sim.list_parcel_ids()[1]
	sim.assign_parcel_owner(0, pid0)
	sim.assign_parcel_owner(1, pid1)

	sim.submit_command(0, &"cadastral_survey_parcel", {"parcel_id": pid0, "instrument_kind": "optics_cristallo_dioptra"})
	var enr := sim.submit_command(0, &"cadastral_enroll_domesday", {"parcel_id": pid0, "vellum_batch_id": 1, "ink_batch_id": 1})
	sim.submit_command(0, &"cadastral_beat_the_bounds", {"parcel_id": pid0})
	sim.submit_command(1, &"cadastral_collect_exchequer_geld", {"parcel_id": pid1, "declared_hides_hundredths": 20, "audit_resurvey": true})

	var charter_id := int(enr["charter_id"])
	var charter_iid := int(enr["ledger_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Pure lossless $i64 export_state_dict() / import_state_dict() round-trip
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed_res := RealmRng.parse_json_safe(json_str)
	var sim_dict_rt := CadastralDomesdaySim.new()
	var imp_r := sim_dict_rt.import_state_dict(parsed_res.get("value", {}))
	_check(bool(parsed_res["ok"]) and bool(imp_r["ok"]) and sim_dict_rt.state_hash() == orig_hash \
			and json_str.find("\"$i64\"") >= 0 \
			and sim_dict_rt.domesday_book.has(charter_id) \
			and charter_id > RealmRng.MAX_JSON_SAFE_INT,
		"G6.1: Lossless $i64 export_state_dict()/import_state_dict() round-trip bit-identical",
		"hash=%s charter=0x%s" % [orig_hash.substr(0, 12), RealmRng.to_hex64(charter_id).substr(0, 10)])

	# 2. SaveGame Format-3 `.rlmsav` (`ECON` + `LDGR`) write/read round-trip + bad-magic & bad-CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "cadastral_test_save")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_user_data_dir().path_join("test_cadastral_domesday_rt.rlmsav")
	var wf := FileAccess.open(tmp_path, FileAccess.WRITE)
	if wf != null:
		wf.store_buffer(env_bytes)
		wf.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break
	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 40, 119, 1440 * 14)
	var unp := CadastralDomesdaySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: CadastralDomesdaySim = unp.get("sim", null)
	var item_rt: ItemModel = restored_ledger.get_item(0, charter_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := CadastralDomesdaySim.unpack_format3_envelope(bad_magic)
	var r_bc := CadastralDomesdaySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and item_rt != null and item_rt.item_id == charter_iid and item_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok,
		"G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(charter_iid)])


# ==============================================================================
# Gate G7 (1 gate): Static Hygiene Scan across ALL scripts in `game/politics/cadastral/**`
# ==============================================================================

func _gate_g7_static_hygiene() -> void:
	print("\n[Gate G7] Static Hygiene Audit across game/politics/cadastral/**")
	var files := _list_gd_files("res://politics/cadastral")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_" + "[A-Z0-9_]+|MOUSE_BUTTON_" + "[A-Z0-9_]+)")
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
		"G7.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ==============================================================================
# Shared Voxel Verification Helpers
# ==============================================================================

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


@warning_ignore("integer_division")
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
