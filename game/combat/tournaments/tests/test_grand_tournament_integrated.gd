extends SceneTree
## Integrated Headless 30-Gate Suite for the Royal Heraldic Grand Tournament Circuit,
## Pas d'Armes Bridge Challenges, Mounted Melee Bohurt & Ransom-of-Arms Economics
## (`game/combat/tournaments/`).
##
## Run TWICE for 100% bit-identical SHA-256 TOURNAMENT_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://combat/tournaments/tests/test_grand_tournament_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9494949494949494  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 161) -> Object:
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
	print("=== REALMGDX GRAND TOURNAMENT CIRCUIT, PAS D'ARMES, MELEE BOHURT & RANSOM GATE SUITE ===")

	GrandTournamentSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_circuit_and_herald_roll_of_arms()
	_gate_g3_joust_cheques_stables_armoury_m9_and_weather()
	_gate_g4_pas_darmes_bridge_and_champion_crowning()
	_gate_g5_grand_melee_bohurt_and_ransom_economics()
	_gate_g6_marshals_court_sharp_point_prosecution()
	_gate_g7_coop_isolation_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("TOURNAMENT_DIGEST=%s" % digest)
	print("=== GRAND TOURNAMENT GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Tournament Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in GrandTournamentSim.TOURNAMENT_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"tourney_run_joust_pass", {"venue_id": 1, "aim_zone": "helm_crest"})
	var bad_type := CommandOps.check_args(&"tourney_hold_pas_darmes", {"venue_id": "bad_int", "shield_choice": "peace_blunted", "challenger_count": 3})
	_check(cmds_ok and GrandTournamentSim.TOURNAMENT_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Tournament CommandOps registered & schema/types strictly enforced",
		"ops=%d missing_err=%s type_err=%s" % [GrandTournamentSim.TOURNAMENT_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_crown := HeraldryGenerator.generate_arms(WORLD_SEED, 911, "imperial", {
		"division": "quarterly", "field_primary": "gules", "field_secondary": "azure",
		"charge": "crown", "charge_tincture": "or", "entity_name": "Royal Lists of Valenmere",
	})
	var arms_blue := HeraldryGenerator.generate_arms(WORLD_SEED, 912, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "lion", "charge_tincture": "gules", "entity_name": "Azure & Gold Host",
	})
	var arms_red := HeraldryGenerator.generate_arms(WORLD_SEED, 913, "hearthfolk", {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "eagle", "charge_tincture": "sable", "entity_name": "Crimson & Argent Host",
	})
	var arms_war := HeraldryGenerator.generate_arms(WORLD_SEED, 914, "imperial", {
		"division": "saltire", "field_primary": "sable", "field_secondary": "argent",
		"charge": "tower", "charge_tincture": "gules", "entity_name": "Pas d'Armes War-Sharp Shield",
	})

	for i in TournamentVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = TournamentVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := TournamentVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 9401 + i * 41,
				"facing": fac,
				"arms": arms_crown,
				"arms_left": arms_blue,
				"arms_right": arms_red,
				"arms_war": arms_war,
			})
			var pad := _make_padded_volume(plan["lot_size"], TournamentVoxelBuilder.GROUND_PAD_DEPTH)
			var res := TournamentVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := TournamentVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 9401 + i * 41,
			"arms": arms_crown, "arms_left": arms_blue, "arms_right": arms_red, "arms_war": arms_war,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], TournamentVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := TournamentVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], TournamentVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := TournamentVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := TournamentVoxelBuilder.audit_palette(TournamentVoxelBuilder.make_tournament_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 tournament voxel builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying canopy cloth MUST be caught!
	var nc_p := TournamentVoxelBuilder.plan_for({"diorama_id": &"royal_tiltyard_joust_lists", "seed": 9499, "arms": arms_crown})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], TournamentVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := TournamentVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 16, nc_o.y + 80, nc_o.z + 16, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 18, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"velvet_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.28
	var bad_audit := TournamentVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying royal scarlet canopy cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Circuit & Herald Roll-of-Arms

func _gate_g2_chronicle_circuit_and_herald_roll_of_arms() -> void:
	print("\n[Gate G2] Live Chronicle Seasonal Circuit & King-of-Arms Roll-of-Arms Verification (Clean vs Barred)")
	var ch := _make_live_chronicle(161)
	var nf := NoticeFeed.new(true)
	var chiv := ChivalricOrderSim.new(WORLD_SEED)
	chiv.sync_from_chronicle(ch)
	chiv.register_slot(0, "Sir Lancelot of Valenmere", "imperial", 4000, 94100)
	chiv.register_slot(2, "Forsworn Mordred", "hearthfolk", 4000, 94102)

	# Degrade Slot 2 in live ChivalricOrderSim so he becomes an authentic excommunicated oathbreaker!
	var cid_g := chiv.commandery_id_for_order("gilded_spur")
	chiv.submit_command(2, &"chivalry_enroll_and_drill", {"commandery_id": cid_g, "action": "swear_squirehood"})
	chiv.submit_command(2, &"chivalry_enroll_and_drill", {"commandery_id": cid_g, "action": "quintain_drill"})
	chiv.submit_command(2, &"chivalry_enroll_and_drill", {"commandery_id": cid_g, "action": "pell_sword_drill"})
	chiv.submit_command(2, &"chivalry_enroll_and_drill", {"commandery_id": cid_g, "action": "quintain_drill"})
	chiv.submit_command(2, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_g, "action": "complete_vigil"})
	chiv.submit_command(2, &"chivalry_vigil_and_dubbing", {"commandery_id": cid_g, "action": "dub_knight_bachelor"})
	chiv.submit_command(2, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "swear_vow"})
	chiv.submit_command(2, &"chivalry_manage_vow", {"vow_id": "vow_of_mercy", "action": "break_vow", "violation_deed": "slay_yielded_prisoner"})

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, chiv)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Lancelot of Valenmere", "imperial", 4000, 94100)
	sim.register_slot(1, "Hedge-Pretender Varro", "hearthfolk", 3000, 94101)
	sim.register_slot(2, "Forsworn Mordred", "hearthfolk", 4000, 94102)

	var seen_seasons := {}
	var rot_ok := true
	for vid: int in sim.list_venue_ids():
		var v := sim.get_venue(vid)
		seen_seasons[String(v["season_kind"])] = true
		if not bool(HeraldryGenerator.validate_arms(v["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["venue_count"]) >= 3 \
		and seen_seasons.has("spring_pas_darmes") and seen_seasons.has("midsummer_royal_lists") \
		and seen_seasons.has("autumn_grand_melee") and rot_ok,
		"G2.1: Bound live Chronicle multi-kingdom seasonal tourney circuit (100% RoT banners)",
		"venues=%d realms=%d seasons=%d rot=%s" % [int(sync_r["venue_count"]), int(sync_r["realm_count"]), seen_seasons.size(), str(rot_ok)])

	var vid_lists := sim.venue_id_for_season("midsummer_royal_lists")

	# G2.2: Clean entrant passes King-of-Arms Helm & Shield inspection
	var ent0 := sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
	})
	var acct := sim.audit_copper_accounting()
	_check(bool(ent0["ok"]) and bool(ent0["rule_of_tincture_ok"]) and int(ent0["entry_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and String(ent0["shield_sha256"]).length() == 64 and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G2.2: King-of-Arms verified 100% RoT arms & inscribed Roll-of-Arms (0 cp drift)",
		"entry=0x%s blazon=%s" % [RealmRng.to_hex64(int(ent0["entry_id"])).left(10), String(ent0["blazon"])])

	# G2.3 NegControl: Counterfeit / RoT-violating arms (colour-on-colour gules on azure!) barred!
	var bad_arms := {
		"division": "plain", "field_primary": "azure", "field_secondary": "gules",
		"charge": "lion", "charge_tincture": "gules", "entity_name": "Counterfeit Arms",
	}
	var bar1 := sim.submit_command(1, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
		"arms_override": bad_arms,
	})
	_check((not bool(bar1["ok"])) and String(bar1["error"]) == "arms_barred_by_herald" \
		and String(bar1["event_code"]) == "arms_barred_by_herald" and not (bar1["rot_violations"] as Array).is_empty(),
		"G2.3 NegControl: Counterfeit colour-on-colour arms barred (arms_barred_by_herald)",
		"error=%s reason=%s" % [String(bar1["error"]), String(bar1["reason"])])

	# G2.4 NegControl: Live ChivalricOrderSim degraded oathbreaker barred from lists!
	var bar2 := sim.submit_command(2, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
	})
	_check((not bool(bar2["ok"])) and String(bar2["error"]) == "arms_barred_by_herald" \
		and bool(bar2["chivalry_oathbreaker"]) and sim.barred_arms_log.size() == 2,
		"G2.4 NegControl: Live ChivalricOrderSim oathbreaker barred (arms_barred_by_herald)",
		"reason=%s barred_log=%d" % [String(bar2["reason"]), sim.barred_arms_log.size()])

	_digest_parts.append(["g2_roll", String(ent0["shield_sha256"]), String(bar1["error"]), String(bar2["reason"])])


# ===================================================================== Gate G3: Joust Cheques + Stables + Armoury/M9 + Weather

func _gate_g3_joust_cheques_stables_armoury_m9_and_weather() -> void:
	print("\n[Gate G3] Joust a Plaisance Cheques of Arms Coupled to Stables, RoyalArmoury/M9Armour & Weather")
	var ch := _make_live_chronicle(161)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 1440 * 32)
	ledger.join_player(0, 94200, "Sir Gareth the Proofed", "Valenmere", "imperial", 6000)
	ledger.join_player(1, 94201, "Sir Hugh Lame-Mount", "Ironmarch", "hearthfolk", 4000)

	# Live StablesFalconrySim: Slot 0 gets elite caparisoned destrier; Slot 1 gets lame destrier!
	var stables := StablesFalconrySim.new(WORLD_SEED)
	stables.attach_subsystems(null, ledger)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Sir Gareth", "Valenmere Stud", "imperial", 5000, 94200)
	stables.register_slot(1, "Sir Hugh", "Ironmarch Stud", "hearthfolk", 4000, 94201)
	var d0_r := stables.acquire_foundation_companion(0, "destrier", "male", "Thunderhoof", {
		"speed_bp": 9000, "stamina_bp": 9100, "courage_bp": 9300, "temperament_bp": 8400,
	})
	var dest0_id := int(d0_r["companion_id"])
	stables.train_and_bond(0, dest0_id, "farrier_shoe")
	stables.train_and_bond(0, dest0_id, "craft_caparison")
	var d1_r := stables.acquire_foundation_companion(1, "destrier", "male", "Limping Nag", {
		"speed_bp": 6200, "stamina_bp": 6100, "courage_bp": 6200, "temperament_bp": 6000,
	})
	var dest1_id := int(d1_r["companion_id"])
	(stables.companions[dest1_id] as Dictionary)["lame"] = true
	(stables.companions[dest1_id] as Dictionary)["ailment"] = "hoof_rot"

	# Live RoyalArmourySim + M9ArmourMaterials: Forge, oil-quench & 140 J proof-mark Fluted Gothic Steel!
	var armour_m9 := M9ArmourMaterials.new()
	var armoury := RoyalArmourySim.new(WORLD_SEED)
	armoury.bind_chronicle(ch)
	armoury.join_slot(0, 94200, "Sir Gareth", 5000, "imperial")
	var f0 := armoury.forge_billet_plate(0, 0, "fluted_gothic_steel", "crucible_steel", true, null, null, 0, null, ledger)
	var piece0_id := int(f0["piece_id"])
	armoury.heat_treat_quench(0, piece0_id, 8600, "warm_linseed_oil", 2400)
	armoury.ballistic_proof_test(0, piece0_id, "arbalest_140j", 14000, armour_m9, null, ledger)

	# Live WeatherClimateSim: Start on crisp firm summer turf!
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 120)
	weather.set_weather_override("clear", "Summer", 13, 55, 180, 225, 0, 800, 0)

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(null, ledger, null, stables, armoury, armour_m9, null, weather, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Gareth the Proofed", "imperial", 5000, 94200)
	sim.register_slot(1, "Sir Hugh Lame-Mount", "hearthfolk", 4000, 94201)

	var vid_lists := sim.venue_id_for_season("midsummer_royal_lists")
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
		"destrier_id": dest0_id, "armour_piece_id": piece0_id,
	})
	sim.submit_command(1, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted",
		"destrier_id": dest1_id,
	})

	# G3.1: Cheque-of-Arms scoring: +3 helm splinter, +2 breastplate shiver, +1 clean attaint, -3 foul strike!
	var j_helm := sim.submit_command(0, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted",
	})
	var j_chest := sim.submit_command(0, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "breastplate", "lance_mode": "peace_blunted",
	})
	var j_shield := sim.submit_command(0, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "shield_boss", "lance_mode": "peace_blunted",
	})
	var j_foul := sim.submit_command(1, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "low_saddle_foul", "lance_mode": "peace_blunted",
	})
	_check(bool(j_helm["ok"]) and int(j_helm["points_delta"]) == 3 and String(j_helm["cheque_outcome"]) == "helm_splinter" \
		and int(j_chest["points_delta"]) == 2 and String(j_chest["cheque_outcome"]) == "breastplate_shiver" \
		and int(j_shield["points_delta"]) == 1 and String(j_shield["cheque_outcome"]) == "clean_attaint" \
		and int(j_foul["points_delta"]) == -3 and String(j_foul["cheque_outcome"]) == "foul_horse_or_barrier" \
		and bool((j_helm["steed"] as Dictionary)["live_stables"]) and bool((j_helm["steed"] as Dictionary)["barded"]) \
		and bool((j_helm["armour"] as Dictionary)["live_armoury"]) and bool((j_helm["armour"] as Dictionary)["proof_mark_stamped"]),
		"G3.1: Exact Cheque-of-Arms (+3/+2/+1/-3) coupled live to Stables destrier & RoyalArmoury proofed plate",
		"helm=%+d chest=%+d shield=%+d foul=%+d charge=%d" % [
			int(j_helm["points_delta"]), int(j_chest["points_delta"]), int(j_shield["points_delta"]),
			int(j_foul["points_delta"]), int(j_helm["charge_score_bp"])])

	# G3.2: Live M9ArmourMaterials blunted coronel (`peace_blunted`) vs sharp war-lance (`war_sharp`)!
	var j_sharp := sim.submit_command(0, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "breastplate", "lance_mode": "war_sharp",
	})
	var dmg_blunt := int((j_chest["armour"] as Dictionary)["m9_final_damage_bp"])
	var dmg_sharp := int((j_sharp["armour"] as Dictionary)["m9_final_damage_bp"])
	_check(bool((j_chest["armour"] as Dictionary)["live_m9_armour"]) and dmg_sharp > dmg_blunt,
		"G3.2: Live M9ArmourMaterials sharp war-lance penetrates strictly deeper than blunted coronel",
		"coronel_dmg=%d bp vs war_sharp_dmg=%d bp" % [dmg_blunt, dmg_sharp])

	# G3.3: Live WeatherClimateSim heavy rain muddy lists degrades footing & charge score strictly!
	var clear_charge := int(j_helm["charge_score_bp"])
	weather.set_weather_override("storm", "Autumn", 15, 210, 270, 95, 9200, 120, 0)
	var j_mud := sim.submit_command(0, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted",
	})
	var mud_pen := int((j_mud["footing"] as Dictionary)["mud_slip_penalty_bp"])
	var mud_charge := int(j_mud["charge_score_bp"])
	_check(bool((j_mud["footing"] as Dictionary)["live_weather"]) and mud_pen >= 2400 \
		and mud_charge < clear_charge - 1500 and String((j_mud["footing"] as Dictionary)["turf_state"]) == "waterlogged_storm_mud",
		"G3.3: Live WeatherClimateSim storm turns turf into muddy lists & degrades tilt charge",
		"clear=%d vs mud=%d (mud_penalty=-%d bp)" % [clear_charge, mud_charge, mud_pen])

	# G3.4: Lame destrier (`hoof_rot`) in live StablesFalconrySim severely reduces charge power vs healthy caparisoned destrier!
	weather.set_weather_override("clear", "Summer", 13, 55, 180, 225, 0, 800, 0)
	var j_lame := sim.submit_command(1, &"tourney_run_joust_pass", {
		"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted",
	})
	_check(bool((j_lame["steed"] as Dictionary)["lame"]) and int(j_lame["charge_score_bp"]) < clear_charge - 3500,
		"G3.4: Live StablesFalconrySim lame destrier suffers severe tilt charge penalty",
		"barded_destrier=%d vs lame_hoof_rot=%d" % [clear_charge, int(j_lame["charge_score_bp"])])

	_digest_parts.append(["g3_joust", clear_charge, mud_charge, dmg_blunt, dmg_sharp, int(j_lame["charge_score_bp"])])


# ===================================================================== Gate G4: Pas d'Armes Bridge & Champion Crowning

func _gate_g4_pas_darmes_bridge_and_champion_crowning() -> void:
	print("\n[Gate G4] Pas d'Armes Bridge Challenge, Golden Coronet $i64 Trophy, Chivalry & Dynasty Prestige")
	var ch := _make_live_chronicle(161)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 1440 * 32)
	ledger.join_player(0, 94300, "Banneret Roland", "Highbridge Keep", "imperial", 5000)

	var chiv := ChivalricOrderSim.new(WORLD_SEED)
	chiv.sync_from_chronicle(ch)
	chiv.register_slot(0, "Banneret Roland", "imperial", 5000, 94300)
	var chiv_honor_start := int(chiv.get_slot_state(0)["honor_bp"])

	var dyn := NobleDynastySim.new(WORLD_SEED)
	dyn.attach_subsystems(nf, ledger)
	dyn.sync_from_chronicle(ch)
	dyn.join_slot(0, 94300, "Banneret Roland", 5000, "imperial")
	var h0_r := dyn.register_house({"name": "House Valenmere-Roland", "owner_slot": 0, "prestige_bp": 6200, "culture_id": "imperial"})
	var house0_id := int(h0_r["house_id"])
	var dyn_prestige_start := int(dyn.get_house(house0_id)["prestige_bp"])

	var stables := StablesFalconrySim.new(WORLD_SEED)
	stables.register_slot(0, "Banneret Roland", "Royal Stud", "imperial", 4000, 94300)
	var d0 := int(stables.acquire_foundation_companion(0, "destrier", "male", "Sovereign Grey", {
		"speed_bp": 9100, "stamina_bp": 9200, "courage_bp": 9400, "temperament_bp": 8600,
	})["companion_id"])
	stables.train_and_bond(0, d0, "craft_caparison")

	var armour_m9 := M9ArmourMaterials.new()
	var armoury := RoyalArmourySim.new(WORLD_SEED)
	armoury.bind_chronicle(ch)
	armoury.join_slot(0, 94300, "Banneret Roland", 5000, "imperial")
	var p0 := int(armoury.forge_billet_plate(0, 0, "royal_gilt_garniture", "crucible_steel", true)["piece_id"])
	armoury.heat_treat_quench(0, p0, 8600, "warm_linseed_oil", 2400)
	armoury.ballistic_proof_test(0, p0, "arbalest_140j", 14000, armour_m9)

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, chiv, stables, armoury, armour_m9, dyn, null, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Banneret Roland", "imperial", 5000, 94300)

	var vid_pas := sim.venue_id_for_season("spring_pas_darmes")
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_pas, "season_kind": "spring_pas_darmes", "lance_mode": "peace_blunted",
		"destrier_id": d0, "armour_piece_id": p0, "house_id": house0_id,
	})

	# G4.1: Hold Pas d'Armes fortified bridge across both peace_blunted (3 venants) & war_sharp (2 venants)!
	var pas_p := sim.submit_command(0, &"tourney_hold_pas_darmes", {
		"venue_id": vid_pas, "shield_choice": "peace_blunted", "challenger_count": 3,
	})
	var pas_w := sim.submit_command(0, &"tourney_hold_pas_darmes", {
		"venue_id": vid_pas, "shield_choice": "war_sharp", "challenger_count": 2,
	})
	_check(bool(pas_p["ok"]) and bool(pas_p["bridge_held"]) and int(pas_p["challengers_defeated"]) == 3 \
		and bool(pas_w["ok"]) and bool(pas_w["bridge_held"]) and int(pas_w["challengers_defeated"]) == 2 \
		and int(sim.get_slot_state(0)["pas_challengers_defeated"]) == 5,
		"G4.1: Tenant defended Pas d'Armes Tree of Shields across both peace_blunted & war_sharp venants",
		"peace=%d/3 war=%d/2 total_defeated=%d" % [int(pas_p["challengers_defeated"]), int(pas_w["challengers_defeated"]), int(sim.get_slot_state(0)["pas_challengers_defeated"])])

	# G4.2: Crown Champion -> promotes $i64 ItemLedger Golden Coronet & Tourney Banner + 0 cp drift purse!
	var crown0 := sim.submit_command(0, &"tourney_inspect_marshal_court", {
		"venue_id": vid_pas, "target_slot": 0, "inspection_action": "crown_champion", "house_id": house0_id,
	})
	var cor_id := int(crown0.get("coronet_item_id", 0))
	var cor_item := ledger.get_item(0, cor_id)
	var acct := sim.audit_copper_accounting()
	_check(bool(crown0["ok"]) and String(crown0["event_code"]) == "tournament_champion_crowned" \
		and cor_id > RealmRng.MAX_JSON_SAFE_INT and cor_item != null and cor_item.promoted \
		and int(crown0["purse_award_cp"]) == GrandTournamentSim.CHAMPION_PURSE_AWARD_CP \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G4.2: Champion crowned with promoted $i64 Golden Coronet & Tourney Banner Trophy (0 cp drift)",
		"coronet=0x%s purse=%d cp" % [RealmRng.to_hex64(cor_id), int(crown0["purse_award_cp"])])

	# G4.3: Live ChivalricOrderSim (+2200 bp) & NobleDynastySim (+1400 bp) prestige boost + NoticeFeed proclamation!
	var chiv_honor_after := int(chiv.get_slot_state(0)["honor_bp"])
	var dyn_prestige_after := int(dyn.get_house(house0_id)["prestige_bp"])
	var toasts0 := nf.get_toasts(0)
	_check(bool(crown0["chivalry_coupled"]) and (chiv_honor_after - chiv_honor_start) == 2200 \
		and bool(crown0["dynasty_coupled"]) and (dyn_prestige_after - dyn_prestige_start) == 1400 \
		and int(dyn.get_house(house0_id).get("tourney_courtly_favour_bp", 0)) >= 2500 \
		and toasts0.size() >= 2,
		"G4.3: Champion gains +2200 bp ChivalricOrderSim renown, +1400 bp NobleDynastySim prestige & NoticeFeed",
		"chiv=%d->%d (+%d) dyn=%d->%d (+%d) toasts=%d" % [
			chiv_honor_start, chiv_honor_after, chiv_honor_after - chiv_honor_start,
			dyn_prestige_start, dyn_prestige_after, dyn_prestige_after - dyn_prestige_start, toasts0.size()])

	_digest_parts.append(["g4_pas_crown", RealmRng.to_hex64(cor_id), chiv_honor_after, dyn_prestige_after])


# ===================================================================== Gate G5: Grand Melee Bohurt & Ransom-of-Arms

func _gate_g5_grand_melee_bohurt_and_ransom_economics() -> void:
	print("\n[Gate G5] Grand Mounted Melee Bohurt & Ransom-of-Arms Economics (0 cp Drift & $i64 Harness Deed)")
	var ch := _make_live_chronicle(161)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 1440 * 32)
	ledger.join_player(0, 94400, "Lord William Marshal", "Ironmarch", "imperial", 4000)
	ledger.join_player(1, 94401, "Sir Guy of Redcliff", "Silvercrest", "hearthfolk", 4000)

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Lord William Marshal", "imperial", 4000, 94400)
	sim.register_slot(1, "Sir Guy of Redcliff", "hearthfolk", 4000, 94401)

	var vid_melee := sim.venue_id_for_season("autumn_grand_melee")
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {"venue_id": vid_melee, "season_kind": "autumn_grand_melee", "lance_mode": "peace_blunted"})
	sim.submit_command(1, &"tourney_enter_roll_of_arms", {"venue_id": vid_melee, "season_kind": "autumn_grand_melee", "lance_mode": "peace_blunted"})

	# G5.1: PvE Melee Capture settled by exact $i64 copper redemption (`redeem_coin`)
	var coin0_before := int(sim.get_slot_state(0)["coin_cp"])
	var r_coin := sim.submit_command(0, &"tourney_settle_melee_ransom", {
		"venue_id": vid_melee, "team_side": "azure_gold", "ransom_resolution": "redeem_coin", "ransom_cp": 520,
	})
	var acct1 := sim.audit_copper_accounting()
	_check(bool(r_coin["ok"]) and String(r_coin["event_code"]) == "ransom_redeemed_in_coin" \
		and int(r_coin["coin_transferred_cp"]) == 520 \
		and int(sim.get_slot_state(0)["coin_cp"]) == coin0_before + 520 \
		and bool(acct1["ok"]) and int(acct1["total_drift_cp"]) == 0,
		"G5.1: Bohurt Ransom-of-Arms redeemed in exact $i64 copper (0 cp conservation drift)",
		"ransom=+520 cp drift=%d cp" % int(acct1["total_drift_cp"]))

	# G5.2: Melee Capture settled by forfeiting warhorse & harness -> promoted $i64 Captured Tourney Harness Deed!
	var r_deed := sim.submit_command(0, &"tourney_settle_melee_ransom", {
		"venue_id": vid_melee, "team_side": "azure_gold", "ransom_resolution": "forfeit_harness_deed", "ransom_cp": 640,
	})
	var deed_id := int(r_deed.get("deed_item_id", 0))
	var deed_it := ledger.get_item(0, deed_id)
	var acct2 := sim.audit_copper_accounting()
	_check(bool(r_deed["ok"]) and String(r_deed["event_code"]) == "ransom_forfeited_harness_deed" \
		and deed_id > RealmRng.MAX_JSON_SAFE_INT and deed_it != null and deed_it.promoted \
		and bool(acct2["ok"]) and int(acct2["total_drift_cp"]) == 0,
		"G5.2: Forfeited warhorse & plate harness minted promoted $i64 Captured Tourney Harness Deed",
		"deed=0x%s drift=%d cp" % [RealmRng.to_hex64(deed_id), int(acct2["total_drift_cp"])])

	# G5.3: 2P Slot-to-Slot Ransom-of-Arms redemption between Slot 0 & Slot 1 (exact zero-sum transfer!)
	var s0_pre := int(sim.get_slot_state(0)["coin_cp"])
	var s1_pre := int(sim.get_slot_state(1)["coin_cp"])
	var r_pvp := sim.submit_command(0, &"tourney_settle_melee_ransom", {
		"venue_id": vid_melee, "team_side": "azure_gold", "ransom_resolution": "redeem_coin",
		"target_slot": 1, "ransom_cp": 480,
	})
	var acct3 := sim.audit_copper_accounting()
	_check(bool(r_pvp["ok"]) and int(sim.get_slot_state(0)["coin_cp"]) == s0_pre + 480 \
		and int(sim.get_slot_state(1)["coin_cp"]) == s1_pre - 480 \
		and int(sim.get_slot_state(1)["ransoms_paid_cp"]) == 480 \
		and bool(acct3["ok"]) and int(acct3["total_drift_cp"]) == 0,
		"G5.3: 2P Bohurt Ransom-of-Arms transfer exact between Slot 0 & Slot 1 (0 cp drift)",
		"S0 +%d cp, S1 -%d cp, drift=%d cp" % [480, 480, int(acct3["total_drift_cp"])])

	_digest_parts.append(["g5_ransom", RealmRng.to_hex64(deed_id), int(sim.get_slot_state(0)["coin_cp"]), int(sim.get_slot_state(1)["coin_cp"])])


# ===================================================================== Gate G6: Marshal's Court Sharp-Point Prosecution

func _gate_g6_marshals_court_sharp_point_prosecution() -> void:
	print("\n[Gate G6] Negative Control — Illegal Sharpened Lance Point Caught by Marshal's Court (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(161)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var t_sim := TrialSim.new(cc, WORLD_SEED)
	t_sim.notice_feed = nf

	var chiv := ChivalricOrderSim.new(WORLD_SEED)
	chiv.register_slot(0, "Sir Fair-Lance", "imperial", 4000, 94500)
	chiv.register_slot(1, "Sir Black-Point", "hearthfolk", 4000, 94501)

	var dyn := NobleDynastySim.new(WORLD_SEED)
	dyn.join_slot(1, 94501, "Sir Black-Point", 4000, "hearthfolk")
	var h1_id := int(dyn.register_house({"name": "House Black-Point", "owner_slot": 1, "prestige_bp": 6500})["house_id"])

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, chiv, null, null, null, dyn, null, t_sim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Fair-Lance", "imperial", 4000, 94500)
	sim.register_slot(1, "Sir Black-Point", "hearthfolk", 4000, 94501)

	var vid_lists := sim.venue_id_for_season("midsummer_royal_lists")
	sim.submit_command(0, &"tourney_enter_roll_of_arms", {"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted"})
	# Slot 1 sneaks an illegal sharpened war-point into the a Plaisance lists!
	sim.submit_command(1, &"tourney_enter_roll_of_arms", {
		"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "illegal_sharp_point", "house_id": h1_id,
	})

	# G6.1: Brass weapon-bluntness gauge clears clean Slot 0, catches & prosecutes cheating Slot 1!
	var chk0 := sim.submit_command(0, &"tourney_inspect_marshal_court", {
		"venue_id": vid_lists, "target_slot": 0, "inspection_action": "inspect_weapons",
	})
	var pros1 := sim.submit_command(0, &"tourney_inspect_marshal_court", {
		"venue_id": vid_lists, "target_slot": 1, "inspection_action": "prosecute_cheater", "house_id": h1_id,
	})
	var acct := sim.audit_copper_accounting()
	_check(bool(chk0["ok"]) and String(chk0["event_code"]) == "weapons_passed_coronel_gauge" \
		and bool(pros1["ok"]) and String(pros1["event_code"]) == "sharp_point_felony_disqualified" \
		and bool(pros1["disqualified"]) and bool(pros1["harness_confiscated"]) \
		and int(pros1["fine_cp"]) == GrandTournamentSim.MARSHAL_CHEATING_FINE_CP \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G6.1 NegControl: Illegal sharp war-point caught -> sharp_point_felony_disqualified + confiscation + 320 cp fine",
		"code=%s fine=%d cp drift=%d cp" % [String(pros1["event_code"]), int(pros1["fine_cp"]), int(acct["total_drift_cp"])])

	# G6.2: Live TrialSim judicial docket resolved with real conviction verdict & NoticeFeed infamy proclamation!
	var ts1 := t_sim.get_slot_status(1)
	var toasts1 := nf.get_toasts(1)
	_check(bool(pros1["trial_coupled"]) and int(ts1["completed_trials"]) >= 1 \
		and String(pros1["trial_verdict"]) != "acquitted" and toasts1.size() >= 1,
		"G6.2: Live TrialSim convicted sharp-point felon & broadcast NoticeFeed Infamy Proclamation",
		"verdict=%s trials=%d toasts=%d" % [String(pros1["trial_verdict"]), int(ts1["completed_trials"]), toasts1.size()])

	# G6.3: Cheater's Chivalry & Dynasty prestige slashed, further jousting/crowning strictly blocked, clean Slot 0 untouched!
	var retry1 := sim.submit_command(1, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "helm_crest", "lance_mode": "peace_blunted"})
	var crown1 := sim.submit_command(0, &"tourney_inspect_marshal_court", {"venue_id": vid_lists, "target_slot": 1, "inspection_action": "crown_champion"})
	_check(int(pros1["chivalry_delta_bp"]) == -GrandTournamentSim.CHEATER_CHIVALRY_PENALTY_BP \
		and int(pros1["dynasty_delta_bp"]) == -GrandTournamentSim.CHEATER_DYNASTY_PENALTY_BP \
		and (not bool(retry1["ok"])) and (not bool(crown1["ok"])) \
		and int(chiv.get_slot_state(0)["honor_bp"]) == ChivalricOrderSim.INITIAL_HONOR_BP,
		"G6.3: Cheater barred from joust/crown & penalized in Chivalry/Dynasty while clean Slot 0 stays intact",
		"chiv_delta=%d dyn_delta=%d retry_err=%s" % [int(pros1["chivalry_delta_bp"]), int(pros1["dynasty_delta_bp"]), String(retry1["error"])])

	_digest_parts.append(["g6_marshal", String(pros1["event_code"]), String(pros1["trial_verdict"]), int(pros1["fine_cp"])])


# ===================================================================== Gate G7: 2P Co-op Isolation, Format-3 .rlmsav & Hygiene

func _gate_g7_coop_isolation_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G7] Strict 2P Co-op GameSession/CommandBus Isolation, Lossless $i64 Format-3 .rlmsav & Hygiene")
	var ch := _make_live_chronicle(161)
	var session := GameSession.new(WORLD_SEED, "tourney-coop-world", true)
	var s0 := session.join_slot(94600, 5101, 0)
	var s1 := session.join_slot(94601, 5102, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 1440 * 32)
	ledger.join_player(s0, 94600, "P1 Sir Tristan", "Valenmere", "imperial", 4500)
	ledger.join_player(s1, 94601, "P2 Sir Gawain", "Ironmarch", "hearthfolk", 4500)

	var sim := GrandTournamentSim.new(WORLD_SEED)
	sim.attach_subsystems(session.notice_feed, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(s0, "P1 Sir Tristan", "imperial", 4500, 94600)
	sim.register_slot(s1, "P2 Sir Gawain", "hearthfolk", 4500, 94601)

	# Wire live GameSession.bus (CommandBus) sim_sink -> GrandTournamentSim.execute_command!
	var bus_results: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		bus_results.append(sim.execute_command(cmd))

	var vid_lists := sim.venue_id_for_season("midsummer_royal_lists")
	var vid_pas := sim.venue_id_for_season("spring_pas_darmes")

	# Snapshot Slot 1 BEFORE Slot 0 runs full CommandBus sequence (enroll -> joust -> pas d'armes -> crown)!
	var s1_hash_before := sim.slot_hash(s1)
	var cmd_e0 := GameCommand.make(94600, &"tourney_enter_roll_of_arms", {"venue_id": vid_lists, "season_kind": "midsummer_royal_lists", "lance_mode": "peace_blunted"}, s0, 1)
	var cmd_j0 := GameCommand.make(94600, &"tourney_run_joust_pass", {"venue_id": vid_lists, "aim_zone": "breastplate", "lance_mode": "peace_blunted"}, s0, 2)
	var cmd_e0b := GameCommand.make(94600, &"tourney_enter_roll_of_arms", {"venue_id": vid_pas, "season_kind": "spring_pas_darmes", "lance_mode": "peace_blunted"}, s0, 3)
	var cmd_p0 := GameCommand.make(94600, &"tourney_hold_pas_darmes", {"venue_id": vid_pas, "shield_choice": "peace_blunted", "challenger_count": 2}, s0, 4)
	var cmd_c0 := GameCommand.make(94600, &"tourney_inspect_marshal_court", {"venue_id": vid_lists, "target_slot": s0, "inspection_action": "crown_champion"}, s0, 5)
	var sub_errs := [
		session.bus.submit(cmd_e0),
		session.bus.submit(cmd_j0),
		session.bus.submit(cmd_e0b),
		session.bus.submit(cmd_p0),
		session.bus.submit(cmd_c0),
	]
	var flushed := session.bus.flush()
	var s1_hash_after := sim.slot_hash(s1)
	var all_bus_ok := (flushed == 5)
	for er: String in sub_errs:
		if er != "":
			all_bus_ok = false
	for br: Dictionary in bus_results:
		if not bool(br.get("ok", false)):
			all_bus_ok = false
	_check(all_bus_ok and s1_hash_before == s1_hash_after \
		and int(sim.get_slot_state(s0)["champion_crowns"]) == 1 \
		and int(sim.get_slot_state(s1)["champion_crowns"]) == 0 \
		and int(sim.get_slot_state(s1)["coin_cp"]) == 4500,
		"G7.1: Strict 2P Co-op GameSession/PlayerSlots/CommandBus routing with 0 cross-slot leakage",
		"flushed=%d s1_hash_unchanged=%s" % [flushed, str(s1_hash_before == s1_hash_after)])

	# G7.2: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var orig_hash := sim.state_hash()
	var cor0_id := int(sim.get_slot_state(s0)["coronet_item_id"])
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var dec_snap: Variant = RealmRng.parse_json_safe(enc_json).get("value", {})
	var sim2 := GrandTournamentSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["marshal_treasury_cp"] = int(bad_snap["marshal_treasury_cp"]) + 999
	var bad_imp := GrandTournamentSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and vid_lists > RealmRng.MAX_JSON_SAFE_INT and cor0_id > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.venues.has(vid_lists) and int(sim2.get_slot_state(s0)["coronet_item_id"]) == cor0_id \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G7.2: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s venue=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(vid_lists).left(10), String(bad_imp["error"])])

	# G7.3: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([s0, s1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := GrandTournamentSim.unpack_format3_envelope(env_bytes)
	var restored: GrandTournamentSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := GrandTournamentSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := GrandTournamentSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G7.3: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.4: Static Hygiene Scan across ALL scripts under game/combat/tournaments/**
	var files := _list_gd_files("res://combat/tournaments")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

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
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G7.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g7_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(cor0_id)])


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
