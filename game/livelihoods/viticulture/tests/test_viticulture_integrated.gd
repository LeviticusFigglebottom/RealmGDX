extends SceneTree
## Integrated Headless 29-Gate Verification Suite for Medieval Vineyards, Grand Cru Terroir Vintages,
## Oak Beam Winepresses, Barrique Cellar Aging, En Primeur Futures & Lead-Sugar Adulteration Audits
## natively inside `game/livelihoods/viticulture/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/viticulture/tests/test_viticulture_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8383838383838383  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL VITICULTURE, GRAND CRU VINTAGES, COOPERAGE & CELLARS GATE SUITE ===")

	ViticultureSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_terroir_weather_and_great_comet_vintages()
	_gate_g3_mattersim_cooperage_toasting_and_cellar_aging()
	_gate_g4_i64_grand_cru_auctions_abbey_bridges_and_lead_sugar_fraud()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== VITICULTURE & GRAND CRU CELLARS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Viticulture/Cooperage Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Viticulture CommandOps & 4 Vineyard/Cellar/Cooperage Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ViticultureSim.VITICULTURE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"viticulture_adulterate_or_assay", {"cellar_lot_id": 1})
	_check(cmds_ok and ViticultureSim.VITICULTURE_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Viticulture CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [ViticultureSim.VITICULTURE_COMMANDS.size(), bad_args])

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

	for i in ViticultureVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ViticultureVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ViticultureVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 43, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ViticultureVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ViticultureVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if String(res.get("heraldry_blazon", "")).strip_edges() == "":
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
		var p_a := ViticultureVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 43})
		var pad_a := _make_padded_volume(p_a["lot_size"], ViticultureVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ViticultureVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ViticultureVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ViticultureVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-35s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 vineyard/cellar/cooperage builds verified — shared palette < 255, live HeraldryGenerator banners & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := ViticultureVoxelBuilder.plan_for({"assembly_id": &"terraced_hillside_vineyard_arbor", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ViticultureVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ViticultureVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var grape_id: int = pal.groups[&"grape_purple"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 24, nc_o.y + 68, nc_o.z + 90, grape_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, grape_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"table_runner"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var cloth_neg := ViticultureVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying burgundy cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Appellations, WeatherClimateSim + AstronomyOmensSim Vintage Scoring

func _gate_g2_chronicle_terroir_weather_and_great_comet_vintages() -> void:
	print("\n[Gate G2] Live Chronicle Terroir Appellations + WeatherClimateSim & AstronomyOmensSim Great Comet, Noble Rot, Hail & Grey Rot")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")

	var sim := ViticultureSim.new(WORLD_SEED, comet_tick, 122)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	var b_res := sim.bind_chronicle(ch)

	var aids := sim.list_appellation_ids()
	var terroirs_seen := {}
	for aid: int in aids:
		var ad := sim.get_appellation(aid)
		terroirs_seen[String(ad["terroir_kind"])] = true

	_check(bool(b_res["ok"]) and aids.size() >= 4 \
			and terroirs_seen.has("limestone_chalk") and terroirs_seen.has("volcanic_basalt") \
			and terroirs_seen.has("river_gravel") and terroirs_seen.has("abbey_clos"),
		"G2.1: Live Chronicle bound across all 4 Grand Cru terroir appellations (limestone_chalk, volcanic_basalt, river_gravel, abbey_clos)",
		"appellations=%d terroirs=%s" % [aids.size(), str(terroirs_seen.keys())])

	sim.join_slot(0, 91001, "Vintner Master Henri de Beaune", 4500, "imperial")
	var chalk_id := int(sim.get_appellation_by_terroir("limestone_chalk")["appellation_id"])
	var gravel_id := int(sim.get_appellation_by_terroir("river_gravel")["appellation_id"])
	var basalt_id := int(sim.get_appellation_by_terroir("volcanic_basalt")["appellation_id"])

	# 1. Dry sun-drenched summer/autumn + live AstronomyOmensSim Great Comet -> `comet_vintage_grand_cru` (doubled bouquet!)
	var w_sun := WeatherClimateSim.new(9201, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 65, 200, 315, 0, 800, 0)
	var comet_res := sim.submit_command(0, &"viticulture_harvest_vintage", {
		"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 4,
	}, null, w_sun, astro)
	var has_comet_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("GREAT COMET VINTAGE GRAND CRU"):
			has_comet_toast = true

	_check(bool(comet_res["ok"]) and String(comet_res["vintage_grade"]) == "comet_vintage_grand_cru" \
			and bool(comet_res["is_comet_vintage"]) and String(comet_res["comet_name"]) != "" \
			and int(comet_res["bouquet_mult_bp"]) == 20000 and int(comet_res["casks_pressed"]) >= 12 and has_comet_toast,
		"G2.2: Dry sun + live AstronomyOmensSim Great Comet produces comet_vintage_grand_cru (doubled 2.0x bouquet & NoticeFeed alert)",
		"comet=%s casks=%d bouquet=%d bp" % [String(comet_res["comet_name"]), int(comet_res["casks_pressed"]), int(comet_res["bouquet_bp"])])

	# 2. Warm autumn morning mist (`fog`) on river gravel late harvest -> prized `noble_rot_botrytis` golden sweet nectar!
	var w_mist := WeatherClimateSim.new(9202, "temperate_meadow", 720, true)
	w_mist.set_weather_override("fog", "Autumn", 12, 35, 180, 175, 250, 90, 0)
	var astro_quiet := AstronomyOmensSim.new(9101, comet_tick + 30 * 1440, "fog")
	var rot_noble := sim.submit_command(0, &"viticulture_harvest_vintage", {
		"appellation_id": gravel_id, "harvest_style": "late_harvest", "vine_acres": 4,
	}, null, w_mist, astro_quiet)
	_check(bool(rot_noble["ok"]) and String(rot_noble["vintage_grade"]) == "noble_rot_botrytis" \
			and bool(rot_noble["is_noble_rot"]) and int(rot_noble["bouquet_mult_bp"]) == 18500 \
			and int(rot_noble["yield_bp"]) == 7500,
		"G2.3: Warm autumn morning mist + late harvest on river_gravel yields prized noble_rot_botrytis sweet nectar",
		"casks=%d yield=%d bp bouquet=%d bp" % [int(rot_noble["casks_pressed"]), int(rot_noble["yield_bp"]), int(rot_noble["bouquet_bp"])])

	# 3. Negative Control: Late spring hailstorm -> `hail_shattered_crop` (-65% yield -> exact 3500 bp!)
	var w_hail := WeatherClimateSim.new(9203, "temperate_meadow", 720, true)
	w_hail.set_weather_override("storm", "Spring", 18, 220, 260, 75, 9400, 110, 0)
	var hail_res := sim.submit_command(0, &"viticulture_harvest_vintage", {
		"appellation_id": basalt_id, "harvest_style": "standard_harvest", "vine_acres": 4,
	}, null, w_hail, astro_quiet)
	_check(bool(hail_res["ok"]) and String(hail_res["vintage_grade"]) == "hail_shattered_crop" \
			and String(hail_res["hazard"]) == "hail_shattered_crop" \
			and int(hail_res["yield_bp"]) == 3500 and int(hail_res["casks_pressed"]) == 4,
		"G2.4 NegControl: Late spring hailstorm causes hail_shattered_crop (-65% yield -> 3500 bp)",
		"casks=%d vs base=%d yield=%d bp" % [int(hail_res["casks_pressed"]), int(hail_res["base_casks"]), int(hail_res["yield_bp"])])

	# 4. Negative Control: Wet cold autumn rain -> sour `grey_rot_spoilage`!
	var w_rain := WeatherClimateSim.new(9204, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 15, 140, 220, 105, 6800, 190, 0)
	var grey_res := sim.submit_command(0, &"viticulture_harvest_vintage", {
		"appellation_id": basalt_id, "harvest_style": "standard_harvest", "vine_acres": 4,
	}, null, w_rain, astro_quiet)
	_check(bool(grey_res["ok"]) and String(grey_res["vintage_grade"]) == "grey_rot_spoilage" \
			and bool(grey_res["is_sour_rot"]) and int(grey_res["bouquet_mult_bp"]) == 3500,
		"G2.5 NegControl: Wet cold rain produces sour grey_rot_spoilage (-45% yield, ruined bouquet)",
		"casks=%d bouquet=%d bp" % [int(grey_res["casks_pressed"]), int(grey_res["bouquet_bp"])])

	_digest_parts.append(["g2_vintages", int(comet_res["bouquet_bp"]), int(rot_noble["bouquet_bp"]), int(hail_res["casks_pressed"]), int(grey_res["bouquet_bp"])])


# ===================================================================== Gate G3: Live C++ MatterSim Cooperage Toasting & 10-Year Cellar Thermal Aging

func _gate_g3_mattersim_cooperage_toasting_and_cellar_aging() -> void:
	print("\n[Gate G3] Live C++ MatterSim Oak Barrique Stave-Toasting (220..260°C vs >= 600°C) & Cellar Aging (11..14°C 3.0x vs >= 32°C Vinegar)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")
	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 123, comet_tick)
	ledger.join_player(0, 92001, "Master Cooper Bernard", "Beaune", "imperial", 5000)
	ledger.join_player(1, 92002, "Careless Cellarer Odo", "Beaune", "clanfolk", 3000)

	var sim := ViticultureSim.new(WORLD_SEED + 17, comet_tick, 123)
	sim.attach_notice_feed(nf)
	sim.attach_astronomy_sim(astro)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var chalk_id := int(sim.get_appellation_by_terroir("limestone_chalk")["appellation_id"])

	sim.join_slot(0, 92001, "Master Cooper Bernard", 5000, "imperial")
	sim.join_slot(1, 92002, "Careless Cellarer Odo", 3000, "clanfolk")

	var w_sun := WeatherClimateSim.new(9211, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 70, 200, 315, 0, 800, 0)
	var hv0 := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger, w_sun, astro)
	var hv1 := sim.submit_command(1, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 3}, ledger, w_sun, astro)

	# 1. Cooperage Stave-Toasting at 220..260°C live C++ MatterSim -> +1200 bp oak vanilla/caramel complexity!
	var bq_ok := sim.submit_command(0, &"viticulture_toast_barrique", {
		"appellation_id": chalk_id, "cask_count": 6, "toast_mode": "medium_toast",
	}, ledger)
	var p_ok: Dictionary = bq_ok.get("matter_probe", {})
	var peak_toast := int(p_ok.get("peak_stave_dc", 0))
	_check(bool(bq_ok["ok"]) and String(bq_ok["status"]) == "ready_medium_toast" \
			and int(bq_ok["oak_complexity_bp"]) == 1200 \
			and peak_toast >= ViticultureSim.TOAST_MIN_DC and peak_toast <= ViticultureSim.TOAST_MAX_DC \
			and int(p_ok.get("fire_cells", -1)) == 0 and int(p_ok.get("smoke_cells", 0)) > 0,
		"G3.1: Live C++ MatterSim cooperage stave-toasting holds 220..260°C (0 wall fire, aromatic smoke) -> +1200 bp oak complexity",
		"peak=%d.%d°C smoke=%d casks=%d" % [peak_toast / 10, absi(peak_toast % 10), int(p_ok.get("smoke_cells", 0)), int(bq_ok["casks_available"])])

	# 2. Negative Control: Overcharred >= 600°C runaway blaze -> `cask_charred_ruined`!
	var bq_char := sim.submit_command(1, &"viticulture_toast_barrique", {
		"appellation_id": chalk_id, "cask_count": 4, "toast_mode": "overcharred",
	}, ledger)
	var p_char: Dictionary = bq_char.get("matter_probe", {})
	var peak_char := int(p_char.get("peak_stave_dc", 0))
	var has_char_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("CASK CHARRED RUINED"):
			has_char_toast = true

	_check((not bool(bq_char["ok"])) and String(bq_char.get("error", "")) == "cask_charred_ruined" \
			and peak_char >= ViticultureSim.CHAR_RUIN_MIN_DC and int(p_char.get("fire_cells", 0)) > 0 \
			and int(bq_char["casks_available"]) == 0 and has_char_toast,
		"G3.2 NegControl: Runaway >= 600°C live MatterSim blaze ruins casks (cask_charred_ruined + NoticeFeed FireStarted)",
		"peak=%d.%d°C fire_cells=%d usable=%d" % [peak_char / 10, absi(peak_char % 10), int(p_char.get("fire_cells", 0)), int(bq_char["casks_available"])])

	# 3. Negative Control: Unlit cold brazier (< 220°C) rejected with `brazier_below_toast_temp`!
	var bq_cold := sim.submit_command(0, &"viticulture_toast_barrique", {
		"appellation_id": chalk_id, "cask_count": 2, "toast_mode": "cold_unlit",
	}, ledger)
	_check((not bool(bq_cold["ok"])) and String(bq_cold.get("error", "")) == "brazier_below_toast_temp" \
			and int(bq_cold.get("peak_stave_dc", 9999)) < ViticultureSim.TOAST_MIN_DC,
		"G3.3 NegControl: Unlit cold brazier (< 220°C) rejected with brazier_below_toast_temp",
		"temp=%d.%d°C" % [int(bq_cold.get("peak_stave_dc", 0)) / 10, absi(int(bq_cold.get("peak_stave_dc", 0)) % 10)])

	# 4. Cool Vaulted Limestone Cellar (11..14°C live MatterSim) ages Comet Grand Cru 10 years -> exact 3.0x valuation & $i64 ItemLedger promotion!
	var age_prime := sim.submit_command(0, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(hv0["harvest_id"]), "barrique_id": int(bq_ok["barrique_id"]),
		"aging_years": 10, "storage_mode": "vaulted_cellar",
	}, ledger)
	var p_cellar: Dictionary = age_prime.get("matter_probe", {})
	var gc_iid := int(age_prime.get("ledger_item_id", 0))
	var gc_item: ItemModel = ledger.get_item(0, gc_iid)
	_check(bool(age_prime["ok"]) and String(age_prime["status"]) == "aged_grand_cru" \
			and (not bool(age_prime["heat_spoiled"])) and int(age_prime["age_mult_bp"]) == 30000 \
			and int(age_prime["unit_value_cp"]) == int(age_prime["young_unit_value_cp"]) * 3 \
			and bool(p_cellar.get("steady_cellar_ok", false)) \
			and int(p_cellar.get("min_wine_dc", 0)) >= ViticultureSim.CELLAR_MIN_DC \
			and int(p_cellar.get("peak_wine_dc", 999)) <= ViticultureSim.CELLAR_MAX_DC \
			and gc_iid > RealmRng.MAX_JSON_SAFE_INT and gc_item != null and gc_item.promoted,
		"G3.4: Cool 11..14°C live MatterSim vaulted cellar ages 10-Year Comet Grand Cru to exact 3.0x value & promoted $i64 ItemLedger Barrique",
		"cellar=%d.%d°C val=%d->%d cp (3.0x) id=0x%s" % [
			int(age_prime["cellar_temp_dc"]) / 10, absi(int(age_prime["cellar_temp_dc"]) % 10),
			int(age_prime["young_unit_value_cp"]), int(age_prime["unit_value_cp"]), RealmRng.to_hex64(gc_iid).substr(0, 10)])

	# 5. Negative Control: Hot Attic Storage (>= 32°C live MatterSim) heat-cooks wine into `madeirized_vinegar_spoiled`!
	var bq1_ok := sim.submit_command(1, &"viticulture_toast_barrique", {
		"appellation_id": chalk_id, "cask_count": 4, "toast_mode": "medium_toast",
	}, ledger)
	var age_hot := sim.submit_command(1, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(hv1["harvest_id"]), "barrique_id": int(bq1_ok["barrique_id"]),
		"aging_years": 4, "storage_mode": "hot_attic",
	}, ledger)
	var p_hot: Dictionary = age_hot.get("matter_probe", {})
	var has_spoil_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("MADEIRIZED VINEGAR SPOILED"):
			has_spoil_toast = true

	_check(bool(age_hot["ok"]) and bool(age_hot["heat_spoiled"]) \
			and String(age_hot["status"]) == "madeirized_vinegar_spoiled" \
			and String(age_hot["hazard"]) == "madeirized_vinegar_spoiled" \
			and int(p_hot.get("peak_wine_dc", 0)) >= ViticultureSim.CELLAR_HEAT_SPOIL_DC \
			and int(age_hot["ledger_item_id"]) == 0 and has_spoil_toast,
		"G3.5 NegControl: Hot >= 32°C attic storage cooks barriques into madeirized_vinegar_spoiled (0 Grand Cru promotion, NoticeFeed alert)",
		"attic=%d.%d°C val=%d cp status=%s" % [
			int(age_hot["cellar_temp_dc"]) / 10, absi(int(age_hot["cellar_temp_dc"]) % 10),
			int(age_hot["unit_value_cp"]), String(age_hot["status"])])

	_digest_parts.append(["g3_matter", peak_toast, peak_char, int(age_prime["cellar_temp_dc"]), int(age_hot["cellar_temp_dc"]), int(age_prime["unit_value_cp"])])


# ===================================================================== Gate G4: $i64 Grand Cru Auctions, En Primeur, Abbey/Culinary Bridges & Sugar-of-Lead Fraud Bust

func _gate_g4_i64_grand_cru_auctions_abbey_bridges_and_lead_sugar_fraud() -> void:
	print("\n[Gate G4] Live MarketAuctionSim, En Primeur, Spiced Hippocras, Abbey/Culinary Bridges & Sugar-of-Lead Adulteration Seizure")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 31)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 107, null, nf)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")

	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 124, comet_tick)
	ledger.join_player(0, 93001, "Grand Cru Vintner Elise", "Clos Beaune", "imperial", 5500)
	ledger.join_player(1, 93002, "Wine-Doctor Thibaut", "Clos Beaune", "clanfolk", 2600)

	# Wire live MarketAuctionSim, MonasticAbbeySim & CulinaryBrewingSim!
	var mkt := MarketAuctionSim.new(WORLD_SEED + 31, comet_tick, 124)
	mkt.attach_item_ledger(ledger)
	mkt.attach_notice_feed(nf)
	mkt.sync_from_chronicle(ch)
	mkt.join_slot(0, 93001, "Grand Cru Vintner Elise", 0, 5500, "imperial")

	var abbey := MonasticAbbeySim.new(WORLD_SEED + 31, comet_tick, 124)
	abbey.sync_from_chronicle(ch)
	var cul := CulinaryBrewingSim.new(WORLD_SEED + 31, comet_tick, 124)
	cul.join_slot(0, 93001, "Grand Cru Vintner Elise", 500, "imperial")

	var sim := ViticultureSim.new(WORLD_SEED + 31, comet_tick, 124)
	sim.attach_trial_sim(tsim)
	sim.attach_needs_sim(fns)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_astronomy_sim(astro)
	sim.attach_market_auction_sim(mkt)
	sim.attach_abbey_sim(abbey)
	sim.attach_culinary_sim(cul)
	sim.bind_chronicle(ch)

	var abbey_clos_id := int(sim.get_appellation_by_terroir("abbey_clos")["appellation_id"])
	var basalt_id := int(sim.get_appellation_by_terroir("volcanic_basalt")["appellation_id"])
	sim.join_slot(0, 93001, "Grand Cru Vintner Elise", 5500, "imperial")
	sim.join_slot(1, 93002, "Wine-Doctor Thibaut", 2600, "clanfolk")
	fns.register_slot(0)
	fns.register_slot(1)
	fns.tick_hours(0, 18.0, {"tick": comet_tick, "settlement_id": 1})
	fns.tick_hours(1, 18.0, {"tick": comet_tick, "settlement_id": 1})

	var w_sun := WeatherClimateSim.new(9231, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 70, 200, 315, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(9232, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 15, 150, 210, 100, 6800, 180, 0)

	# Slot 0 harvests Comet Grand Cru, medium-toasts 8 barriques, ages 10 years in 12°C vaulted cellar!
	var hv0 := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": abbey_clos_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger, w_sun, astro)
	var bq0 := sim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": abbey_clos_id, "cask_count": 8, "toast_mode": "medium_toast"}, ledger)
	var cl0 := sim.submit_command(0, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(hv0["harvest_id"]), "barrique_id": int(bq0["barrique_id"]),
		"aging_years": 10, "storage_mode": "vaulted_cellar",
	}, ledger)
	var lot0_id := int(cl0["cellar_lot_id"])

	# 1. Sell En Primeur Cask Future + Consign promoted $i64 10-Year Grand Cru Barrique on live MarketAuctionSim!
	var fut_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {
		"cellar_lot_id": lot0_id, "trade_action": "sell_en_primeur_future", "cask_units": 2,
	}, ledger)
	var auc_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {
		"cellar_lot_id": lot0_id, "trade_action": "consign_estate_auction", "cask_units": 2,
	}, ledger)
	var mkt_bal := mkt.verify_coin_conservation()
	var vit_bal1 := sim.verify_accounting_balance()

	_check(bool(fut_res["ok"]) and bool(auc_res["ok"]) and bool(auc_res["market_bridged"]) \
			and int(auc_res["market_lot_id"]) > 0 and int(auc_res["gross_revenue_cp"]) > 0 \
			and bool(mkt_bal["ok"]) and int(mkt_bal["drift_cp"]) == 0 \
			and bool(vit_bal1["ok"]) and int(vit_bal1["drift_cp"]) == 0,
		"G4.1: En Primeur Cask Futures & live MarketAuctionSim Grand Cru Estate Auction settled with 0 cp drift across both ledgers",
		"future=%d cp auction=%d cp mkt_hammer=%d cp drift=%d/%d cp" % [
			int(fut_res["gross_revenue_cp"]), int(auc_res["gross_revenue_cp"]),
			int(auc_res["market_hammer_cp"]), int(vit_bal1["drift_cp"]), int(mkt_bal["drift_cp"])])

	# 2. Bottle promoted $i64 Spiced Hippocras Amphora + supply live MonasticAbbeySim & CulinaryBrewingSim cellars!
	var hip_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {
		"cellar_lot_id": lot0_id, "trade_action": "bottle_hippocras", "cask_units": 1,
	}, ledger)
	var sup_res := sim.submit_command(0, &"viticulture_trade_or_bottle", {
		"cellar_lot_id": lot0_id, "trade_action": "supply_abbey_or_banquet", "cask_units": 1,
	}, ledger)
	var hip_iid := int(hip_res.get("ledger_item_id", 0))
	var hip_item: ItemModel = ledger.get_item(0, hip_iid)
	var vit_bal2 := sim.verify_accounting_balance()

	_check(bool(hip_res["ok"]) and bool(sup_res["ok"]) \
			and hip_iid > RealmRng.MAX_JSON_SAFE_INT and hip_item != null and hip_item.promoted \
			and bool(sup_res["abbey_bridged"]) and bool(sup_res["culinary_bridged"]) \
			and bool(vit_bal2["ok"]) and int(vit_bal2["drift_cp"]) == 0,
		"G4.2: Promoted $i64 Spiced Hippocras Amphora bottled & live MonasticAbbeySim + CulinaryBrewingSim bridges settled (0 cp drift)",
		"amphorae=%d hip_id=0x%s abbey=%s cul=%s drift=%d cp" % [
			int(hip_res["amphorae_count"]), RealmRng.to_hex64(hip_iid).substr(0, 10),
			str(sup_res["abbey_bridged"]), str(sup_res["culinary_bridged"]), int(vit_bal2["drift_cp"])])

	# 3. Pure Honey & Spice Assay -> passes Vintners' Guild Sulfur-Reagent Assay (0 ppm lead) & clean FullNeedsDiseaseSim buff!
	var pure_res := sim.submit_command(0, &"viticulture_adulterate_or_assay", {
		"cellar_lot_id": lot0_id, "additive_kind": "pure_honey_spice", "run_guild_assay": true,
	}, ledger, null, null, tsim, fns)
	var nd0: Dictionary = pure_res.get("needs", {})
	_check(bool(pure_res["ok"]) and String(pure_res["verdict"]) == "assay_passed_pure" \
			and (not bool(pure_res["sulfide_precipitate"])) and int(pure_res["lead_ppm"]) == 0 \
			and int(nd0.get("cooked_buffs_count", 0)) >= 1 and (nd0.get("active_diseases", []) as Array).is_empty(),
		"G4.3: Pure Grand Cru passes Vintners' Guild sulfur-reagent assay (0 ppm lead) & grants clean FullNeedsDiseaseSim buff",
		"verdict=%s buffs=%d diseases=%d" % [String(pure_res["verdict"]), int(nd0.get("cooked_buffs_count", 0)), (nd0.get("active_diseases", []) as Array).size()])

	# 4. Negative Control: Slot 1 Wine-Doctor doctors sour grey-rot wine with toxic `sugar_of_lead` -> `adulterated_wine_seized`!
	var hv1 := sim.submit_command(1, &"viticulture_harvest_vintage", {"appellation_id": basalt_id, "harvest_style": "standard_harvest", "vine_acres": 3}, ledger, w_rain, astro)
	var bq1 := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": basalt_id, "cask_count": 4, "toast_mode": "medium_toast"}, ledger)
	var cl1 := sim.submit_command(1, &"viticulture_age_cellar_vintage", {
		"harvest_id": int(hv1["harvest_id"]), "barrique_id": int(bq1["barrique_id"]),
		"aging_years": 2, "storage_mode": "vaulted_cellar",
	}, ledger)
	var lot1_id := int(cl1["cellar_lot_id"])
	var coin_s1_before := int(sim.get_slot_state(1)["coin_cp"])

	var fraud_res := sim.submit_command(1, &"viticulture_adulterate_or_assay", {
		"cellar_lot_id": lot1_id, "additive_kind": "sugar_of_lead", "run_guild_assay": true,
	}, ledger, null, null, tsim, fns)
	var s1_after := sim.get_slot_state(1)
	var trial_1 := tsim.get_slot_status(1)
	var nd1: Dictionary = fraud_res.get("needs", {})
	var has_stave_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("ADULTERATED WINE SEIZED"):
			has_stave_toast = true
	var vit_bal3 := sim.verify_accounting_balance()

	_check((not bool(fraud_res["ok"])) and String(fraud_res.get("error", "")) == "adulterated_wine_seized" \
			and bool(fraud_res["sulfide_precipitate"]) and int(fraud_res["lead_ppm"]) == 480 \
			and bool(fraud_res["public_barrel_staving"]) and int(fraud_res["casks_staved"]) > 0 \
			and int((sim.cellar_lots[lot1_id] as Dictionary)["casks_remaining"]) == 0 \
			and int(s1_after["coin_cp"]) == coin_s1_before - ViticultureSim.LEAD_ADULTERATION_FINE_CP \
			and int(trial_1["active_crime_count"]) >= 1 and bool(trial_1["wanted"]) \
			and bool(nd1.get("lead_poisoning", false)) and (nd1.get("active_diseases", []) as Array).size() >= 1 \
			and has_stave_toast and bool(vit_bal3["ok"]) and int(vit_bal3["drift_cp"]) == 0,
		"G4.4 NegControl: Sugar-of-Lead adulteration fails sulfur-reagent assay -> adulterated_wine_seized (public barrel-staving, TrialSim Poisoning, FullNeedsDiseaseSim toxin & NoticeFeed scandal)",
		"lead=%d ppm staved=%d fine=%d cp crimes=%d drift=%d cp" % [
			int(fraud_res["lead_ppm"]), int(fraud_res["casks_staved"]), int(fraud_res["fine_cp"]),
			int(trial_1["active_crime_count"]), int(vit_bal3["drift_cp"])])

	# 5. Negative Control: Selling seized/adulterated casks cleanly rejected!
	var bad_sale := sim.submit_command(1, &"viticulture_trade_or_bottle", {
		"cellar_lot_id": lot1_id, "trade_action": "sell_en_primeur_future", "cask_units": 1,
	}, ledger)
	_check((not bool(bad_sale["ok"])) and String(bad_sale.get("error", "")) == "spoiled_or_seized_vintage_rejected",
		"G4.5 NegControl: Seized lead-adulterated lot strictly blocked from En Primeur / Estate trade",
		"err=%s" % String(bad_sale.get("error", "")))

	_digest_parts.append(["g4_trade_fraud", RealmRng.to_hex64(hip_iid), int(auc_res["gross_revenue_cp"]), int(fraud_res["fine_cp"]), int(vit_bal3["guild_treasury_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation — Slot 0 Grand Cru Vintner & Master Cooper vs Slot 1 Fraudulent Wine-Doctor (ZERO Bleed!)")
	var ch := _make_live_chronicle(127)
	var tsim := _make_trial_sim(WORLD_SEED + 53)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 119, null, nf)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")

	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 125, comet_tick)
	ledger.join_player(0, 94001, "Grand Cru Master Marguerite", "Clos Craie", "imperial", 5800)
	ledger.join_player(1, 94002, "Wine-Doctor Godefroy", "Clos Craie", "clanfolk", 2800)

	var sim := ViticultureSim.new(WORLD_SEED + 53, comet_tick, 125)
	sim.attach_trial_sim(tsim)
	sim.attach_needs_sim(fns)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.attach_astronomy_sim(astro)
	sim.bind_chronicle(ch)
	var chalk_id := int(sim.get_appellation_by_terroir("limestone_chalk")["appellation_id"])
	var gravel_id := int(sim.get_appellation_by_terroir("river_gravel")["appellation_id"])

	sim.join_slot(0, 94001, "Grand Cru Master Marguerite", 5800, "imperial")
	sim.join_slot(1, 94002, "Wine-Doctor Godefroy", 2800, "clanfolk")
	fns.register_slot(0)
	fns.register_slot(1)
	fns.tick_hours(0, 16.0, {"tick": comet_tick, "settlement_id": 1})
	fns.tick_hours(1, 16.0, {"tick": comet_tick, "settlement_id": 1})

	var w_sun := WeatherClimateSim.new(9251, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 70, 200, 315, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(9252, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 15, 160, 210, 95, 7200, 180, 0)

	# Slot 0: Grand Cru Vintner & Master Cooper complete honest pipeline!
	var hv0 := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger, w_sun, astro)
	var bq0 := sim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": chalk_id, "cask_count": 6, "toast_mode": "medium_toast"}, ledger)
	var cl0 := sim.submit_command(0, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv0["harvest_id"]), "barrique_id": int(bq0["barrique_id"]), "aging_years": 10, "storage_mode": "vaulted_cellar"}, ledger)
	var hip0 := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl0["cellar_lot_id"]), "trade_action": "bottle_hippocras", "cask_units": 1}, ledger)
	var fut0 := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl0["cellar_lot_id"]), "trade_action": "sell_en_primeur_future", "cask_units": 2}, ledger)
	sim.submit_command(0, &"viticulture_adulterate_or_assay", {"cellar_lot_id": int(cl0["cellar_lot_id"]), "additive_kind": "pure_honey_spice", "run_guild_assay": true}, ledger, null, null, tsim, fns)

	# Snapshot Slot 0 BEFORE Slot 1 commits 650°C charred casks, 35°C madeirized vinegar & sugar_of_lead fraud!
	var s0_before := sim.get_slot_state(0)
	var fns0_before := fns.slot_digest(0)
	var toasts_0_before := nf.get_toasts(0).size()

	# Slot 1: Fraudulent Wine-Doctor chaos!
	var hv1 := sim.submit_command(1, &"viticulture_harvest_vintage", {"appellation_id": gravel_id, "harvest_style": "standard_harvest", "vine_acres": 3}, ledger, w_rain, astro)
	var bq1_char := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": gravel_id, "cask_count": 3, "toast_mode": "overcharred"}, ledger)
	var bq1_ok := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": gravel_id, "cask_count": 3, "toast_mode": "medium_toast"}, ledger)
	var cl1_hot := sim.submit_command(1, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv1["harvest_id"]), "barrique_id": int(bq1_ok["barrique_id"]), "aging_years": 3, "storage_mode": "hot_attic"}, ledger)
	var s1_fraud := sim.submit_command(1, &"viticulture_adulterate_or_assay", {"cellar_lot_id": int(cl1_hot["cellar_lot_id"]), "additive_kind": "sugar_of_lead", "run_guild_assay": true}, ledger, null, null, tsim, fns)

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var fns0_after := fns.slot_digest(0)
	var toasts_0_after := nf.get_toasts(0).size()
	var trial_0 := tsim.get_slot_status(0)
	var trial_1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	var zero_bleed := (
		RealmRng.hash_variant(s0_before) == RealmRng.hash_variant(s0_after)
		and fns0_before == fns0_after
		and int(s0_after["charred_cask_ruins"]) == 0
		and int(s0_after["heat_spoiled_lots"]) == 0
		and int(s0_after["adulteration_seizures"]) == 0
		and int(s0_after["adulteration_fines_paid_cp"]) == 0
		and int(s0_after["lead_poisoning_incidents"]) == 0
		and toasts_0_after == toasts_0_before
		and int(trial_0["active_crime_count"]) == 0 and (not bool(trial_0["wanted"]))
	)
	var s1_penalized := (
		String(bq1_char.get("error", "")) == "cask_charred_ruined"
		and bool(cl1_hot["heat_spoiled"])
		and String(s1_fraud.get("error", "")) == "adulterated_wine_seized"
		and int(s1_after["charred_cask_ruins"]) == 1
		and int(s1_after["heat_spoiled_lots"]) == 1
		and int(s1_after["adulteration_seizures"]) == 1
		and int(s1_after["adulteration_fines_paid_cp"]) == ViticultureSim.LEAD_ADULTERATION_FINE_CP
		and int(trial_1["active_crime_count"]) >= 1 and bool(trial_1["wanted"])
	)
	_check(bool(cl0["ok"]) and bool(hip0["ok"]) and bool(fut0["ok"]) and zero_bleed and s1_penalized and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.1: Slot 1 charred barriques, madeirized vinegar & sugar_of_lead bust cause ZERO bleed into Slot 0 (0 cp drift)",
		"s0_coin=%d s0_fines=%d s1_fines=%d s1_staved=%d drift=%d cp" % [
			int(s0_after["coin_cp"]), int(s0_after["adulteration_fines_paid_cp"]),
			int(s1_after["adulteration_fines_paid_cp"]), int(s1_after["casks_staved_total"]), int(acct["drift_cp"])])

	var gc_iid := int(cl0["ledger_item_id"])
	var hip_iid := int(hip0["ledger_item_id"])
	_check(ledger.get_item(0, gc_iid) != null and ledger.get_item(0, hip_iid) != null \
			and ledger.get_item(1, gc_iid) == null and ledger.get_item(1, hip_iid) == null,
		"G5.2: Slot 0 promoted $i64 10-Year Grand Cru Barrique & Spiced Hippocras Amphora strictly isolated from Slot 1 ItemLedger",
		"s0_items=%d s1_items=%d" % [ledger.list_items(0).size(), ledger.list_items(1).size()])

	_digest_parts.append(["g5_2p_iso", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["coin_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Format-3 Save Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var astro := AstronomyOmensSim.new(9101, 0, "clear")
	var comet_tick := ViticultureSim.find_next_comet_tick(astro, 10)
	astro.set_time(comet_tick, "clear")

	var sim := ViticultureSim.new(WORLD_SEED + 79, comet_tick, 126)
	var ledger := ItemLedger.new(null, WORLD_SEED + 79, 126, comet_tick)
	ledger.join_player(0, 95001, "Cellar Master Jean", "Clos Beaune", "imperial", 5600)
	ledger.join_player(1, 95002, "Doctor Blaise", "Clos Beaune", "clanfolk", 2100)
	sim.attach_item_ledger(ledger)
	sim.attach_astronomy_sim(astro)
	sim.bind_chronicle(ch)
	var chalk_id := int(sim.get_appellation_by_terroir("limestone_chalk")["appellation_id"])

	sim.join_slot(0, 95001, "Cellar Master Jean", 5600, "imperial")
	sim.join_slot(1, 95002, "Doctor Blaise", 2100, "clanfolk")

	var w_sun := WeatherClimateSim.new(9271, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 70, 200, 315, 0, 800, 0)
	var hv0 := sim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger, w_sun, astro)
	var bq0 := sim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": chalk_id, "cask_count": 6, "toast_mode": "medium_toast"}, ledger)
	var cl0 := sim.submit_command(0, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv0["harvest_id"]), "barrique_id": int(bq0["barrique_id"]), "aging_years": 10, "storage_mode": "vaulted_cellar"}, ledger)
	var hip0 := sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl0["cellar_lot_id"]), "trade_action": "bottle_hippocras", "cask_units": 1}, ledger)
	sim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl0["cellar_lot_id"]), "trade_action": "sell_en_primeur_future", "cask_units": 2}, ledger)

	var hv1 := sim.submit_command(1, &"viticulture_harvest_vintage", {"appellation_id": chalk_id, "harvest_style": "standard_harvest", "vine_acres": 2}, ledger, w_sun, astro)
	var bq1 := sim.submit_command(1, &"viticulture_toast_barrique", {"appellation_id": chalk_id, "cask_count": 2, "toast_mode": "medium_toast"}, ledger)
	var cl1 := sim.submit_command(1, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv1["harvest_id"]), "barrique_id": int(bq1["barrique_id"]), "aging_years": 2, "storage_mode": "hot_attic"}, ledger)
	sim.submit_command(1, &"viticulture_adulterate_or_assay", {"cellar_lot_id": int(cl1["cellar_lot_id"]), "additive_kind": "sugar_of_lead", "run_guild_assay": true}, ledger)

	var orig_hash := sim.state_hash()
	var lot0_id := int(cl0["cellar_lot_id"])
	var gc_iid := int(cl0["ledger_item_id"])
	var hip_iid := int(hip0["ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := ViticultureSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.cellar_lots.has(lot0_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "viticulture_vineyards_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_viticulture_vineyards_test.rlmsav")
	if tmp_path == "realmgdx_viticulture_vineyards_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://viticulture_vineyards_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 79, 126, comet_tick)
	var unp := ViticultureSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ViticultureSim = unp.get("sim", null)
	var gc_rt: ItemModel = restored_ledger.get_item(0, gc_iid)
	var hip_rt: ItemModel = restored_ledger.get_item(0, hip_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ViticultureSim.unpack_format3_envelope(bad_magic)
	var r_bc := ViticultureSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and gc_rt != null and gc_rt.item_id == gc_iid and gc_rt.promoted \
		and hip_rt != null and hip_rt.item_id == hip_iid and hip_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/viticulture/**!
	var files := _list_gd_files("res://livelihoods/viticulture")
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
		RealmRng.to_hex64(gc_iid),
		RealmRng.to_hex64(hip_iid),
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
