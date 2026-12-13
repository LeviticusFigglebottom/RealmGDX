extends SceneTree
## Integrated Headless 31-Gate Verification Suite for Medieval Baltic Amber-Dredgers,
## Mediterranean Red-Coral Fisheries, Turned-Amber Paternoster Guilds & *Bernsteinregal*
## Strand-Right Royal Monopoly natively inside `game/livelihoods/amber/`.
##
## Run TWICE for 100% bit-identical SHA-256 AMBER_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/amber/tests/test_amber_coral_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8901890189018901  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX BALTIC AMBER-DREDGERS, RED-CORAL FISHERIES, PATERNOSTER GUILDS & STRAND-RIGHT GATE SUITE ===")

	AmberCoralSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_storm_tide_and_coral_fallow()
	_gate_g3_mattersim_oil_clarification_and_crazing()
	_gate_g4_saltworks_brine_buoyancy_and_optics_loupe()
	_gate_g5_abbey_goldsmith_university_and_bernsteinregal_poaching()
	_gate_g6_2p_coop_gamesession_isolation()
	_gate_g7_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("AMBER_DIGEST=%s" % digest)
	print("=== BALTIC AMBER & SCARLET CORAL GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


func _make_trial_sim(seed_val: int) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	return TrialSim.new(ccd, seed_val)


# ==============================================================================
# Gate G1: 5 Slot-Scoped CommandOps (CommandBus) + 4x4 = 16 Amber & Coral Dioramas
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Amber/Coral CommandOps (CommandBus) & 4 Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in AmberCoralSim.AMBER_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"amber_clarify_oil_bath", {"lot_id": 1})
	var bad_type := CommandOps.check_args(&"amber_dredge_storm_strand", {"site_id": 1, "dredge_hours": "six", "has_strand_patent": true})

	var gs := GameSession.new(WORLD_SEED, "amber-bus-check", false)
	var s0 := gs.join_slot(95101, 1, 0)
	var bus_dispatched := []
	gs.bus.sim_sink = func(c: GameCommand) -> void:
		bus_dispatched.append(String(c.op))
	var gcmd := GameCommand.make(95101, &"amber_dredge_storm_strand", {
		"site_id": 1, "dredge_hours": 4, "has_strand_patent": true,
	}, s0, 1)
	var sub_err := gs.bus.submit(gcmd)
	var fl_cnt := gs.bus.flush()

	_check(cmds_ok and AmberCoralSim.AMBER_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "" \
			and sub_err == "" and fl_cnt == 1 and bus_dispatched == ["amber_dredge_storm_strand"],
		"G1.1: All 5 slot-scoped Amber/Coral CommandOps registered, arg+type schemas enforced & routed via live GameSession/CommandBus",
		"ops=%d missing_err=%s type_err=%s bus_dispatched=%d" % [AmberCoralSim.AMBER_COMMANDS.size(), bad_missing, bad_type, fl_cnt])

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

	for i in AmberVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = AmberVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := AmberVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], AmberVoxelBuilder.GROUND_PAD_DEPTH)
			var res := AmberVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if String(res.get("heraldry_blazon", "")).strip_edges() == "" or not bool(res.get("heraldry_rot_valid", false)):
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
		var p_a := AmberVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8900 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], AmberVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := AmberVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], AmberVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := AmberVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 Baltic Amber & Scarlet Coral builds verified — shared palette < 255, 100%% RoT HeraldryGenerator banners & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying velvet cloth violation MUST be caught!
	var nc_p := AmberVoxelBuilder.plan_for({"assembly_id": &"amber_paternoster_turning_atelier", "seed": 8999})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], AmberVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := AmberVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var amb_id: int = pal.groups[&"amber_glow"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 22, nc_o.y + 68, nc_o.z + 96, amb_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating amber voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, amb_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"velvet_cloth"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var cloth_neg := AmberVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ==============================================================================
# Gate G2: Chronicle Shorelines + WeatherClimateSim 3.5x Storm-Tide vs 0.2x Calm + Coral Reef Fallow
# ==============================================================================

func _gate_g2_chronicle_storm_tide_and_coral_fallow() -> void:
	print("\n[Gate G2] Live Chronicle Shorelines + WeatherClimateSim 3.5x Post-Gale Amber vs 0.2x Calm + Ingegno Coral Reef Fallow")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var sim := AmberCoralSim.new(WORLD_SEED, 1440 * 16, 125)
	sim.attach_subsystems(null, null, null, null, null, null, null, nf, null)
	var bres := sim.bind_chronicle(ch)

	var sids := sim.list_site_ids()
	var archs := {}
	var rot_all := true
	for sid: int in sids:
		var sd := sim.get_site(sid)
		archs[String(sd["archetype"])] = true
		if not bool((sd["warden_heraldry"] as Dictionary).get("rule_of_tincture_ok", false)) \
				or not bool((sd["guild_heraldry"] as Dictionary).get("rule_of_tincture_ok", false)):
			rot_all = false

	_check(bool(bres["ok"]) and sids.size() >= 4 and rot_all \
			and archs.has("baltic_amber_strand") and archs.has("scarlet_coral_reef"),
		"G2.1: Live Chronicle anchored northern Baltic amber coasts & scarlet coral coves with 100%% RoT banners",
		"sites=%d archetypes=%s" % [sids.size(), str(archs.keys())])

	sim.join_slot(0, 96001, "Master Dredger Mikkel", 5000, "fjordfolk")
	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var reef_id := int(sim.get_site_by_archetype("scarlet_coral_reef")["site_id"])

	# 1. Autumn Northern Gale -> 3.5x (35000 bp) Storm-Tide Cast-Up Bounty!
	var w_gale := WeatherClimateSim.new(9601, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 8, 285, 355, 65, 8400, 110, 0)
	var gale_res := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true,
	}, {"weather": w_gale})

	_check(bool(gale_res["ok"]) and bool(gale_res["storm_tide_bounty"]) \
			and int(gale_res["yield_mult_bp"]) == AmberCoralSim.STORM_TIDE_YIELD_MULT_BP \
			and int(gale_res["nodules_count"]) == 140,
		"G2.2: Autumn northern gale triggers 3.5x (35000 bp) post-gale amber storm-tide cast-up bounty",
		"tide=%s mult=%d bp nodules=%d" % [String(gale_res["tide_regime"]), int(gale_res["yield_mult_bp"]), int(gale_res["nodules_count"])])

	# 2. Calm Summer Surf -> 0.2x (2000 bp) Scarcity (17.5x lower than storm-tide!)
	var w_calm := WeatherClimateSim.new(9602, "lakeland", 720, true)
	w_calm.set_weather_override("clear", "Summer", 15, 45, 180, 245, 0, 780, 0)
	var calm_res := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true,
	}, {"weather": w_calm})

	_check(bool(calm_res["ok"]) and (not bool(calm_res["storm_tide_bounty"])) \
			and int(calm_res["yield_mult_bp"]) == AmberCoralSim.CALM_SUMMER_YIELD_MULT_BP \
			and int(calm_res["nodules_count"]) == 8 \
			and int(gale_res["nodules_count"]) > int(calm_res["nodules_count"]) * 10,
		"G2.3: Calm summer surf yields scarce 0.2x (2000 bp) nodules vs 3.5x autumn gale bounty",
		"calm=%d vs storm_tide=%d nodules" % [int(calm_res["nodules_count"]), int(gale_res["nodules_count"])])

	# 3. Mediterranean Wooden St. Andrew's Cross `ingegno` Coral Harvest (Healthy Reef + 3-Yr Fallow)
	var coral_ok := sim.submit_command(0, &"amber_harvest_coral_reef", {
		"site_id": reef_id, "trawl_passes": 5, "harvest_year": 125,
	}, {"weather": w_calm})
	var coral_fallow_ok := sim.submit_command(0, &"amber_harvest_coral_reef", {
		"site_id": reef_id, "trawl_passes": 5, "harvest_year": 128,
	}, {"weather": w_calm})

	_check(bool(coral_ok["ok"]) and (not bool(coral_ok["coral_reef_depleted"])) and int(coral_ok["coral_branches"]) == 40 \
			and bool(coral_fallow_ok["ok"]) and (not bool(coral_fallow_ok["coral_reef_depleted"])) \
			and int(coral_fallow_ok["years_fallow"]) == 3 and int(coral_fallow_ok["coral_branches"]) == 40,
		"G2.4: Mediterranean ingegno trawl preserves full scarlet coral yield across mandatory 3-year fallow period",
		"yr125=%d yr128(3y fallow)=%d branches" % [int(coral_ok["coral_branches"]), int(coral_fallow_ok["coral_branches"])])

	# 4. Negative Control: Over-dredging reef after only 1 year (< 3-yr fallow) -> `coral_reef_depleted` collapse!
	var coral_dep := sim.submit_command(0, &"amber_harvest_coral_reef", {
		"site_id": reef_id, "trawl_passes": 5, "harvest_year": 129,
	}, {"weather": w_calm})
	var has_dep_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("CORAL REEF DEPLETED"):
			has_dep_toast = true

	_check(bool(coral_dep["ok"]) and bool(coral_dep["coral_reef_depleted"]) \
			and String(coral_dep["hazard"]) == "coral_reef_depleted" \
			and int(coral_dep["reef_yield_bp"]) == AmberCoralSim.CORAL_DEPLETED_YIELD_BP \
			and int(coral_dep["coral_branches"]) == 6 and has_dep_toast,
		"G2.5 NegControl: Over-dredging coral reef without 3-year fallow triggers coral_reef_depleted yield collapse (NoticeFeed alert)",
		"fallow=%dy yield=%d bp branches=%d" % [int(coral_dep["years_fallow"]), int(coral_dep["reef_yield_bp"]), int(coral_dep["coral_branches"])])

	_digest_parts.append(["g2_coast_coral", int(gale_res["nodules_count"]), int(calm_res["nodules_count"]), int(coral_ok["coral_branches"]), int(coral_dep["coral_branches"])])


# ==============================================================================
# Gate G3: Live C++ MatterSim 145°C Linseed-Oil Clarification Bath vs >= 280°C Crazed Ruin
# ==============================================================================

func _gate_g3_mattersim_oil_clarification_and_crazing() -> void:
	print("\n[Gate G3] Live C++ MatterSim Linseed-Oil Clarification Bath (145°C Clear >=9500 bp vs >=280°C Crazed/Charred Ruin)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var sim := AmberCoralSim.new(WORLD_SEED + 17, 1440 * 18, 125)
	sim.attach_subsystems(null, null, null, null, null, null, null, nf, null)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96101, "Clarifier Henrik", 5000, "hearthfolk")
	sim.join_slot(1, 96102, "Careless Stoker Otto", 4000, "hearthfolk")

	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var w_gale := WeatherClimateSim.new(9605, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 8, 260, 350, 70, 7800, 120, 0)

	var lot_clear := sim.submit_command(0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true}, {"weather": w_gale})
	var lot_cold := sim.submit_command(0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 2, "has_strand_patent": true}, {"weather": w_gale})
	var lot_burn := sim.submit_command(1, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true}, {"weather": w_gale})

	# 1. Sweet-Spot 145.0°C (1450 dc) Linseed-Oil Clarification Bath -> jewel-translucent cognac gold (>= 9500 bp)!
	var clar_ok := sim.submit_command(0, &"amber_clarify_oil_bath", {
		"lot_id": int(lot_clear["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil",
	})
	var pk_ok := int(clar_ok["peak_bath_dc"])
	_check(bool(clar_ok["ok"]) and bool(clar_ok["amber_clarified_clear"]) and (not bool(clar_ok["amber_overheated_crazed"])) \
			and pk_ok >= AmberCoralSim.CLARIFY_MIN_DC and pk_ok <= AmberCoralSim.CLARIFY_MAX_DC + 10 \
			and int(clar_ok["grade_bp"]) >= AmberCoralSim.CLARIFIED_GRADE_FLOOR_BP \
			and int(clar_ok["fire_cells"]) == 0 and int(clar_ok["char_cells"]) == 0,
		"G3.1: Live C++ MatterSim 145°C linseed-oil bath clears cloudy amber into cognac gold (>= 9500 bp, 0 fire/char)",
		"peak=%d.%d°C grade=%d bp fire=%d char=%d" % [pk_ok / 10, absi(pk_ok % 10), int(clar_ok["grade_bp"]), int(clar_ok["fire_cells"]), int(clar_ok["char_cells"])])

	# 2. Negative Control: Overheating >= 280°C (2950 dc) -> live C++ MatterSim `amber_overheated_crazed` (fire/char > 0)!
	var burn_res := sim.submit_command(1, &"amber_clarify_oil_bath", {
		"lot_id": int(lot_burn["lot_id"]), "bath_temp_dc": 2950, "oil_medium": "linseed_oil",
	})
	var pk_burn := int(burn_res["peak_bath_dc"])
	var has_fire_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("AMBER OVERHEATED & CRAZED"):
			has_fire_toast = true

	_check((not bool(burn_res["ok"])) and String(burn_res.get("error", "")) == "amber_overheated_crazed" \
			and bool(burn_res["amber_overheated_crazed"]) and (not bool(burn_res["amber_clarified_clear"])) \
			and pk_burn >= AmberCoralSim.OVERHEAT_CRAZE_MIN_DC and int(burn_res["fire_or_char_cells"]) > 0 \
			and int(burn_res["grade_bp"]) < 2000 and has_fire_toast,
		"G3.2 NegControl: Overheating >=280°C triggers live C++ MatterSim amber_overheated_crazed (fire/char > 0, specimen ruined)",
		"peak=%d.%d°C fire=%d char=%d grade=%d bp" % [
			pk_burn / 10, absi(pk_burn % 10), int(burn_res["fire_cells"]), int(burn_res["char_cells"]), int(burn_res["grade_bp"])])

	# 3. Underheated 95°C (950 dc) leaves butter-amber cloudy unclarified
	var cold_res := sim.submit_command(0, &"amber_clarify_oil_bath", {
		"lot_id": int(lot_cold["lot_id"]), "bath_temp_dc": 950, "oil_medium": "linseed_oil",
	})
	_check(bool(cold_res["ok"]) and (not bool(cold_res["amber_clarified_clear"])) and (not bool(cold_res["amber_overheated_crazed"])) \
			and int(cold_res["grade_bp"]) < 7000 and int(cold_res["fire_cells"]) == 0,
		"G3.3: Underheated 95°C bath leaves butter-amber cloudy unclarified (0 fire/char, grade < 7000 bp)",
		"peak=%d.%d°C grade=%d bp" % [int(cold_res["peak_bath_dc"]) / 10, absi(int(cold_res["peak_bath_dc"]) % 10), int(cold_res["grade_bp"])])

	# 4. Direct live MatterSim probe determinism check
	var p1 := AmberCoralSim.run_amber_oil_clarification_matter_probe(1450, "linseed_oil")
	var p2 := AmberCoralSim.run_amber_oil_clarification_matter_probe(1450, "linseed_oil")
	_check(RealmRng.hash_variant(p1) == RealmRng.hash_variant(p2) and bool(p1["amber_clarified_clear"]),
		"G3.4: Live C++ MatterSim linseed-oil bath probe is 100%% deterministic across repeated runs",
		"peak=%d dc grade=%d bp" % [int(p1["peak_bath_dc"]), int(p1["grade_bp"])])

	_digest_parts.append(["g3_mattersim_oil", pk_ok, int(clar_ok["grade_bp"]), pk_burn, int(burn_res["fire_or_char_cells"])])


# ==============================================================================
# Gate G4: Live SaltworksFisherySim Brine Buoyancy & Electrostatic + OpticsLensSim Cristallo Loupe 4.0x
# ==============================================================================

func _gate_g4_saltworks_brine_buoyancy_and_optics_loupe() -> void:
	print("\n[Gate G4] Live SaltworksFisherySim Saturated Brine Buoyancy + OpticsLensSim Cristallo Loupe 4.0x vs Glass & Glued Fakes")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 31)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 125, 1440 * 20)
	ledger.join_player(0, 96201, "Assay Master Katarina", "Samland Strand", "fjordfolk", 6000)
	ledger.join_player(1, 96202, "Counterfeiter Pavel", "Samland Strand", "fjordfolk", 4000)

	# Wire live SaltworksFisherySim with real harvested salt!
	var salt := SaltworksFisherySim.new(WORLD_SEED + 31, 1440 * 20, 125)
	salt.bind_chronicle(ch)
	salt.join_slot(0, 96201, "Assay Master Katarina", 3000, "fjordfolk")
	salt.join_slot(1, 96202, "Counterfeiter Pavel", 2000, "fjordfolk")
	var w_sun := WeatherClimateSim.new(9610, "lakeland", 720, true)
	w_sun.set_weather_override("clear", "Summer", 15, 50, 180, 270, 0, 780, 0)
	salt.submit_command(0, &"saltworks_harvest_salt", {
		"site_id": int(salt.list_site_ids()[0]), "method": "solar_pan", "brine_vats": 4,
	}, ledger, w_sun)

	# Wire live OpticsLensSim with a real Venetian Cristallo optical lens!
	var optics := OpticsLensSim.new(WORLD_SEED + 31, 1440 * 20, 125)
	optics.join_slot(0, 96201, "Assay Master Katarina", 4000, "imperial")
	optics.join_slot(1, 96202, "Counterfeiter Pavel", 4000, "imperial")
	optics.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var blk := optics.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var loupe_r := optics.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(blk["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(loupe_r["instrument_id"])

	var sim := AmberCoralSim.new(WORLD_SEED + 31, 1440 * 20, 125)
	sim.attach_subsystems(null, salt, optics, null, null, null, tsim, nf, ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96201, "Assay Master Katarina", 6000, "fjordfolk")
	sim.join_slot(1, 96202, "Counterfeiter Pavel", 4000, "fjordfolk")

	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var w_gale := WeatherClimateSim.new(9611, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 9, 275, 355, 70, 8200, 110, 0)

	# 1. Genuine Baltic Amber floats cleanly in saturated brine (1080 < 1160) + static charge + pine-resin scent!
	var lot_real := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true, "has_insect_inclusion": false,
	}, {"weather": w_gale})
	var ass_real := sim.submit_command(0, &"amber_assay_brine_and_loupe", {
		"lot_id": int(lot_real["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": false, "specimen_claim": "baltic_amber",
	})
	_check(bool(ass_real["ok"]) and bool(ass_real["saltworks_coupled"]) and bool(ass_real["floats_in_brine"]) \
			and int(ass_real["sp_grav"]) == 1080 and int(ass_real["brine_density"]) == 1160 \
			and int(ass_real["electrostatic_charge_bp"]) >= 8500 and String(ass_real["warm_needle_scent"]) == "fragrant_pine_resin",
		"G4.1: Live SaltworksFisherySim saturated brine (1160) floats genuine Baltic amber (1080) with crisp static & pine-resin scent",
		"sp_grav=%d brine=%d static=%d bp scent=%s" % [int(ass_real["sp_grav"]), int(ass_real["brine_density"]), int(ass_real["electrostatic_charge_bp"]), String(ass_real["warm_needle_scent"])])

	# 2. Negative Control: Counterfeit amber-tinted lead glass (`sp_grav = 2650`) SINKS -> `counterfeit_glass_amber_sank` + TrialSim 390 cp fine!
	var lot_fake := sim.submit_command(1, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 2, "has_strand_patent": true, "counterfeit_glass_plant": true,
	}, {"weather": w_gale})
	var ass_fake := sim.submit_command(1, &"amber_assay_brine_and_loupe", {
		"lot_id": int(lot_fake["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": false, "specimen_claim": "baltic_amber",
	})
	_check((not bool(ass_fake["ok"])) and String(ass_fake.get("error", "")) == "counterfeit_glass_amber_sank" \
			and (not bool(ass_fake["floats_in_brine"])) and int(ass_fake["sp_grav"]) == 2650 \
			and int(ass_fake["electrostatic_charge_bp"]) == 0 and int(ass_fake["fine_cp"]) == 390 \
			and int(ass_fake["trial_crime_id"]) > 0,
		"G4.2 NegControl: Counterfeit lead glass (sp_grav=2650) sinks -> counterfeit_glass_amber_sank (390 cp TrialSim prosecution)",
		"sp_grav=%d fine=%d cp crime=%d" % [int(ass_fake["sp_grav"]), int(ass_fake["fine_cp"]), int(ass_fake["trial_crime_id"])])

	# 3. Live OpticsLensSim Cristallo Loupe authenticates rare Prehistoric Insect-Inclusion Amber -> exact 4.0x (40000 bp)!
	var lot_inc := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true, "has_insect_inclusion": true,
	}, {"weather": w_gale})
	var ass_inc := sim.submit_command(0, &"amber_assay_brine_and_loupe", {
		"lot_id": int(lot_inc["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": true,
		"specimen_claim": "insect_inclusion_amber", "loupe_instrument_id": loupe_id,
	})
	_check(bool(ass_inc["ok"]) and bool(ass_inc["optics_coupled"]) and bool(ass_inc["loupe_authenticated"]) \
			and int(ass_inc["inclusion_mult_bp"]) == AmberCoralSim.INCLUSION_LOUPE_MULT_BP \
			and int(ass_inc["appraised_value_cp"]) == int(ass_inc["base_value_cp"]) * 4,
		"G4.3: Live OpticsLensSim Cristallo Loupe lifts Prehistoric Insect-Inclusion Amber appraisal exact 4.0x (40000 bp)",
		"base=%d -> appraised=%d cp (4.0x) loupe=%s" % [int(ass_inc["base_value_cp"]), int(ass_inc["appraised_value_cp"]), String(ass_inc["loupe_label"])])

	# 4. Negative Control: Cristallo Loupe exposes glued two-piece fake inclusion -> `glued_inclusion_fraud`!
	var lot_glued := sim.submit_command(1, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 2, "has_strand_patent": true, "glued_inclusion_fake": true,
	}, {"weather": w_gale})
	var ass_glued := sim.submit_command(1, &"amber_assay_brine_and_loupe", {
		"lot_id": int(lot_glued["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": true,
		"specimen_claim": "insect_inclusion_amber", "loupe_instrument_id": loupe_id,
	})
	_check((not bool(ass_glued["ok"])) and String(ass_glued.get("error", "")) == "glued_inclusion_fraud" \
			and bool(ass_glued["glued_seam_detected"]) and bool(ass_glued["optics_coupled"]) \
			and int(ass_glued["fine_cp"]) == 390,
		"G4.4 NegControl: OpticsLensSim Cristallo Loupe exposes glued two-piece fake inclusion -> glued_inclusion_fraud (390 cp fine)",
		"fine=%d cp crime=%d" % [int(ass_glued["fine_cp"]), int(ass_glued["trial_crime_id"])])

	_digest_parts.append(["g4_brine_loupe", int(ass_real["sp_grav"]), int(ass_inc["appraised_value_cp"]), int(ass_fake["fine_cp"]), int(ass_glued["fine_cp"])])


# ==============================================================================
# Gate G5: MonasticAbbeySim (+1400 bp), GoldsmithLapidarySim, UniversityScholasticSim (+900 bp)
#          + Promoted $i64 ItemLedger + Bernsteinregal Poaching Felony (390 cp, 0 cp drift)
# ==============================================================================

func _gate_g5_abbey_goldsmith_university_and_bernsteinregal_poaching() -> void:
	print("\n[Gate G5] MonasticAbbey (+1400 bp), Goldsmith Coral Brooch, University (+900 bp), $i64 Ledger & Bernsteinregal Poaching (390 cp)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 47)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 47, 125, 1440 * 22)
	ledger.join_player(0, 96301, "Guildmaster Lukas", "Danzig Paternoster", "hearthfolk", 7000)
	ledger.join_player(1, 96302, "Strand Poacher Bruno", "Samland Strand", "fjordfolk", 3000)

	# Wire LIVE MonasticAbbeySim, GoldsmithLapidarySim, UniversityScholasticSim, SaltworksFisherySim & OpticsLensSim!
	var abbey := MonasticAbbeySim.new(WORLD_SEED + 47, 1440 * 22, 125)
	abbey.sync_from_chronicle(ch)
	abbey.register_slot(0, "Guildmaster Lukas", "Paternoster Patron", "hearthfolk", 3000, 96301)
	var aid0 := abbey.list_abbey_ids()[0]
	var abbey_piety_before := int(abbey.get_abbey(aid0)["piety_bp"])
	var abbey_pilgrims_before := int(abbey.get_abbey(aid0)["pilgrim_daily_base"])

	var gold := GoldsmithLapidarySim.new(WORLD_SEED + 47, 1440 * 22, 125)
	gold.bind_chronicle(ch)
	gold.join_slot(0, 96301, "Guildmaster Lukas", 3000, "imperial")
	var wid0 := gold.list_workshop_ids()[0]
	var gold_hm_before := int(gold.get_workshop(wid0)["hallmarks_stamped"])

	var univ := UniversityScholasticSim.new(WORLD_SEED + 47, 1440 * 22, 125)
	univ.sync_from_chronicle(ch)
	univ.register_slot(0, "Guildmaster Lukas", "imperial", 3000, 96301)
	var uid0 := univ.university_id_for_faculty("natural_philosophy")
	var univ_prestige_before := int(univ.get_slot_state(0)["prestige_bp"])

	var optics := OpticsLensSim.new(WORLD_SEED + 47, 1440 * 22, 125)
	optics.join_slot(0, 96301, "Guildmaster Lukas", 4000, "imperial")
	optics.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var blk := optics.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var loupe_r := optics.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(blk["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(loupe_r["instrument_id"])

	var salt := SaltworksFisherySim.new(WORLD_SEED + 47, 1440 * 22, 125)
	salt.bind_chronicle(ch)
	salt.join_slot(0, 96301, "Guildmaster Lukas", 2000, "fjordfolk")

	var sim := AmberCoralSim.new(WORLD_SEED + 47, 1440 * 22, 125)
	sim.attach_subsystems(null, salt, optics, abbey, gold, univ, tsim, nf, ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96301, "Guildmaster Lukas", 7000, "hearthfolk")
	sim.join_slot(1, 96302, "Strand Poacher Bruno", 3000, "fjordfolk")

	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var reef_id := int(sim.get_site_by_archetype("scarlet_coral_reef")["site_id"])
	var w_gale := WeatherClimateSim.new(9620, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 9, 280, 355, 70, 8100, 110, 0)
	var w_calm := WeatherClimateSim.new(9621, "temperate_meadow", 720, true)
	w_calm.set_weather_override("clear", "Summer", 16, 40, 180, 265, 0, 780, 0)

	# 1. Turned-Amber Paternoster Rosary -> live MonasticAbbeySim (+1400 bp pilgrim trade) + promoted $i64 ItemLedger!
	var l_ros := sim.submit_command(0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true}, {"weather": w_gale})
	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(l_ros["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	sim.submit_command(0, &"amber_assay_brine_and_loupe", {"lot_id": int(l_ros["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": false, "specimen_claim": "baltic_amber"})
	var ros_res := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {
		"lot_id": int(l_ros["lot_id"]), "craft_kind": "paternoster_rosary", "patron_id": aid0,
	})
	var ros_iid := int(ros_res["ledger_item_id"])
	var ros_item: ItemModel = ledger.get_item(0, ros_iid)
	var abbey_piety_after := int(abbey.get_abbey(aid0)["piety_bp"])
	var abbey_pilgrims_after := int(abbey.get_abbey(aid0)["pilgrim_daily_base"])

	_check(bool(ros_res["ok"]) and bool(ros_res["coupled_abbey"]) \
			and int(ros_res["abbey_pilgrim_boost_bp"]) == 1400 \
			and abbey_piety_after == mini(10000, abbey_piety_before + 1400) \
			and abbey_pilgrims_after > abbey_pilgrims_before \
			and ros_iid > RealmRng.MAX_JSON_SAFE_INT and ros_item != null and ros_item.promoted,
		"G5.1: Turned-Amber Paternoster Rosary lifts live MonasticAbbeySim pilgrim trade +1400 bp & mints promoted $i64 Rosary",
		"piety=%d->%d pilgrims=%d->%d id=0x%s" % [abbey_piety_before, abbey_piety_after, abbey_pilgrims_before, abbey_pilgrims_after, RealmRng.to_hex64(ros_iid).substr(0, 10)])

	# 2. Scarlet Coral-and-Gold Brooch -> live GoldsmithLapidarySim + promoted $i64 ItemLedger!
	var l_cor := sim.submit_command(0, &"amber_harvest_coral_reef", {"site_id": reef_id, "trawl_passes": 5, "harvest_year": 125}, {"weather": w_calm})
	var bro_res := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {
		"lot_id": int(l_cor["lot_id"]), "craft_kind": "coral_gold_brooch", "patron_id": wid0,
	})
	var bro_iid := int(bro_res["ledger_item_id"])
	var bro_item: ItemModel = ledger.get_item(0, bro_iid)
	var gold_hm_after := int(gold.get_workshop(wid0)["hallmarks_stamped"])

	_check(bool(bro_res["ok"]) and bool(bro_res["coupled_goldsmith"]) \
			and gold_hm_after == gold_hm_before + 1 and String(bro_res["goldsmith_hallmark"]).begins_with("HM-GLD-CORAL-") \
			and bro_iid > RealmRng.MAX_JSON_SAFE_INT and bro_item != null and bro_item.promoted,
		"G5.2: Scarlet Coral-and-Gold Brooch couples to live GoldsmithLapidarySim (hallmark stamped) & mints promoted $i64 Brooch",
		"hallmark=%s id=0x%s" % [String(bro_res["goldsmith_hallmark"]), RealmRng.to_hex64(bro_iid).substr(0, 10)])

	# 3. Electrostatic Insect-Inclusion Royal Amber Medallion -> live UniversityScholasticSim (+900 bp renown) + promoted $i64 ItemLedger!
	var l_med := sim.submit_command(0, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true, "has_insect_inclusion": true,
	}, {"weather": w_gale})
	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(l_med["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	sim.submit_command(0, &"amber_assay_brine_and_loupe", {
		"lot_id": int(l_med["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": true,
		"specimen_claim": "insect_inclusion_amber", "loupe_instrument_id": loupe_id,
	})
	var med_res := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {
		"lot_id": int(l_med["lot_id"]), "craft_kind": "insect_amber_medallion", "patron_id": uid0,
	})
	var med_iid := int(med_res["ledger_item_id"])
	var med_item: ItemModel = ledger.get_item(0, med_iid)
	var univ_prestige_after := int(univ.get_slot_state(0)["prestige_bp"])

	_check(bool(med_res["ok"]) and bool(med_res["coupled_university"]) \
			and int(med_res["university_renown_boost_bp"]) == 900 \
			and univ_prestige_after == univ_prestige_before + 900 \
			and int(med_res["payout_cp"]) == 960 \
			and med_iid > RealmRng.MAX_JSON_SAFE_INT and med_item != null and med_item.promoted,
		"G5.3: Electrostatic Insect-Inclusion Royal Amber Medallion lifts live UniversityScholasticSim renown +900 bp & mints promoted $i64 Medallion",
		"prestige=%d->%d payout=%d cp id=0x%s" % [univ_prestige_before, univ_prestige_after, int(med_res["payout_cp"]), RealmRng.to_hex64(med_iid).substr(0, 10)])

	# 4. Negative Control: *Bernsteinregal* Strand-Right Poaching (`has_strand_patent == false`) -> `amber_strand_poaching_felony` (390 cp TrialSim + confiscation + NoticeFeed + 0 cp drift!)
	var poach := sim.submit_command(1, &"amber_dredge_storm_strand", {
		"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": false,
	}, {"weather": w_gale})
	var has_proc := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("STRAND-WARDEN PROCLAMATION"):
			has_proc = true
	var tstat1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	_check((not bool(poach["ok"])) and String(poach.get("error", "")) == "amber_strand_poaching_felony" \
			and bool(poach["confiscated_by_warden"]) and int(poach["fine_cp"]) == 390 \
			and int(poach["trial_crime_id"]) > 0 and int(tstat1["completed_trials"]) >= 1 \
			and has_proc and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.4 NegControl: Bernsteinregal poaching triggers live TrialSim felony (390 cp fine, sack confiscated, NoticeFeed Proclamation, 0 cp drift)",
		"fine=%d cp trials=%d drift=%d cp" % [int(poach["fine_cp"]), int(tstat1["completed_trials"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g5_guilds_law",
		RealmRng.to_hex64(ros_iid),
		RealmRng.to_hex64(bro_iid),
		RealmRng.to_hex64(med_iid),
		abbey_piety_after,
		univ_prestige_after,
		int(poach["fine_cp"]),
		int(acct["drift_cp"]),
	])


# ==============================================================================
# Gate G6: Strict 2-Player Co-op GameSession / PlayerSlots Isolation (`0` Leakage)
# ==============================================================================

func _gate_g6_2p_coop_gamesession_isolation() -> void:
	print("\n[Gate G6] Strict 2-Player Co-op GameSession / PlayerSlots Isolation (0 Cross-Slot Bleed)")
	var gs := GameSession.new(WORLD_SEED + 61, "amber-coop-iso", true)
	var sim := AmberCoralSim.new(WORLD_SEED + 61, 1440 * 24, 125)
	gs.register_subsystem("amber_coral", sim)
	sim.attach_subsystems(null, null, null, null, null, null, _make_trial_sim(WORLD_SEED + 61), gs.notice_feed, null)

	var s0 := gs.join_slot(97001, 1, 0)
	var s1 := gs.join_slot(97002, 1, 1)
	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var w_gale := WeatherClimateSim.new(9630, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 10, 260, 350, 70, 7600, 120, 0)

	# Slot 0 establishes lawful Baltic amber stock & snapshots its exact hash + notice count
	var l0 := sim.submit_command(s0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true}, {"weather": w_gale})
	var s0_hash_before := sim.slot_hash(s0)
	var s0_toasts_before := gs.notice_feed.get_toasts(s0).size()

	# Slot 1 commits poaching felony, plants counterfeit glass & overheats an oil bath!
	sim.submit_command(s1, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": false}, {"weather": w_gale})
	var l1_hot := sim.submit_command(s1, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 2, "has_strand_patent": true}, {"weather": w_gale})
	sim.submit_command(s1, &"amber_clarify_oil_bath", {"lot_id": int(l1_hot["lot_id"]), "bath_temp_dc": 2950, "oil_medium": "linseed_oil"}, {"run_live_matter": false})

	var s0_hash_after := sim.slot_hash(s0)
	var s0_toasts_after := gs.notice_feed.get_toasts(s0).size()
	var s1_st := sim.get_slot_state(s1)
	var bal := sim.verify_accounting_balance()

	_check(s0 == 0 and s1 == 1 and s0_hash_before == s0_hash_after and s0_toasts_before == s0_toasts_after \
			and int(s1_st["poaching_convictions"]) == 1 and int(s1_st["baths_overheated_ruined"]) == 1 \
			and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G6.1: 2P Co-op GameSession/PlayerSlots strictly isolated (Slot 1 poaching & ruin cause 0 bleed into Slot 0)",
		"s0_hash_unchanged=%s s1_poach=%d drift=%d cp" % [str(s0_hash_before == s0_hash_after), int(s1_st["poaching_convictions"]), int(bal["drift_cp"])])

	# Cross-slot ownership guard: Slot 1 MUST NOT clarify, assay, or turn Slot 0's amber lot!
	var steal_bath := sim.submit_command(s1, &"amber_clarify_oil_bath", {"lot_id": int(l0["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	var steal_assay := sim.submit_command(s1, &"amber_assay_brine_and_loupe", {"lot_id": int(l0["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": false, "specimen_claim": "baltic_amber"})
	var steal_turn := sim.submit_command(s1, &"amber_turn_rosary_or_brooch", {"lot_id": int(l0["lot_id"]), "craft_kind": "paternoster_rosary", "patron_id": 0})

	_check((not bool(steal_bath["ok"])) and String(steal_bath["error"]) == "lot_not_owned" \
			and (not bool(steal_assay["ok"])) and String(steal_assay["error"]) == "lot_not_owned" \
			and (not bool(steal_turn["ok"])) and String(steal_turn["error"]) == "lot_not_owned" \
			and sim.slot_hash(s0) == s0_hash_before,
		"G6.2: Cross-slot ownership guards block Slot 1 from mutating Slot 0 lots (0 leakage)",
		"bath=%s assay=%s turn=%s" % [String(steal_bath["error"]), String(steal_assay["error"]), String(steal_turn["error"])])

	_digest_parts.append(["g6_coop", s0_hash_after, int(s1_st["poaching_convictions"])])


# ==============================================================================
# Gate G7: Lossless $i64 JSON + SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene
# ==============================================================================

func _gate_g7_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 export_state_dict()/import_state_dict() + SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(131)
	var sim := AmberCoralSim.new(WORLD_SEED + 83, 1440 * 26, 126)
	var ledger := ItemLedger.new(null, WORLD_SEED + 83, 126, 1440 * 26)
	ledger.join_player(0, 98001, "Guildmaster Astrid", "Samland Strand", "fjordfolk", 7200)
	ledger.join_player(1, 98002, "Poacher Egon", "Samland Strand", "fjordfolk", 3000)
	sim.attach_subsystems(null, null, null, null, null, null, null, null, ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 98001, "Guildmaster Astrid", 7200, "fjordfolk")
	sim.join_slot(1, 98002, "Poacher Egon", 3000, "fjordfolk")

	var strand_id := int(sim.get_site_by_archetype("baltic_amber_strand")["site_id"])
	var reef_id := int(sim.get_site_by_archetype("scarlet_coral_reef")["site_id"])
	var w_gale := WeatherClimateSim.new(9640, "lakeland", 720, true)
	w_gale.set_weather_override("storm", "Autumn", 11, 270, 355, 70, 8100, 110, 0)

	var l0 := sim.submit_command(0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 4, "has_strand_patent": true}, {"weather": w_gale})
	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(l0["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	var a_ros := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(l0["lot_id"]), "craft_kind": "paternoster_rosary", "patron_id": 0})

	var l1 := sim.submit_command(0, &"amber_harvest_coral_reef", {"site_id": reef_id, "trawl_passes": 4, "harvest_year": 126})
	var a_bro := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(l1["lot_id"]), "craft_kind": "coral_gold_brooch", "patron_id": 0})

	var l2 := sim.submit_command(0, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": true, "has_insect_inclusion": true}, {"weather": w_gale})
	sim.submit_command(0, &"amber_clarify_oil_bath", {"lot_id": int(l2["lot_id"]), "bath_temp_dc": 1450, "oil_medium": "linseed_oil"}, {"run_live_matter": false})
	sim.submit_command(0, &"amber_assay_brine_and_loupe", {"lot_id": int(l2["lot_id"]), "use_brine_tank": true, "use_cristallo_loupe": true, "specimen_claim": "insect_inclusion_amber"})
	var a_med := sim.submit_command(0, &"amber_turn_rosary_or_brooch", {"lot_id": int(l2["lot_id"]), "craft_kind": "insect_amber_medallion", "patron_id": 0})

	sim.submit_command(1, &"amber_dredge_storm_strand", {"site_id": strand_id, "dredge_hours": 3, "has_strand_patent": false}, {"weather": w_gale})

	var orig_hash := sim.state_hash()
	var ros_iid := int(a_ros["ledger_item_id"])
	var bro_iid := int(a_bro["ledger_item_id"])
	var med_iid := int(a_med["ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := AmberCoralSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var bal_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 83 \
			and bool(bal_rt["ok"]) and int(bal_rt["drift_cp"]) == 0,
		"G7.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "baltic_amber_coral_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_baltic_amber_coral_test.rlmsav")
	if tmp_path == "realmgdx_baltic_amber_coral_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://baltic_amber_coral_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 83, 126, 1440 * 26)
	var unp := AmberCoralSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: AmberCoralSim = unp.get("sim", null)
	var ros_rt: ItemModel = restored_ledger.get_item(0, ros_iid)
	var bro_rt: ItemModel = restored_ledger.get_item(0, bro_iid)
	var med_rt: ItemModel = restored_ledger.get_item(0, med_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := AmberCoralSim.unpack_format3_envelope(bad_magic)
	var r_bc := AmberCoralSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and ros_rt != null and ros_rt.item_id == ros_iid and ros_rt.promoted \
		and bro_rt != null and bro_rt.item_id == bro_iid and bro_rt.promoted \
		and med_rt != null and med_rt.item_id == med_iid and med_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/amber/**!
	var files := _list_gd_files("res://livelihoods/amber")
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
				hits.append("reserved_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict/save_state across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g7_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(ros_iid),
		RealmRng.to_hex64(bro_iid),
		RealmRng.to_hex64(med_iid),
	])


# ==============================================================================
# Shared Verification Helpers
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
