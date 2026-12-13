extends SceneTree
## Integrated Headless Gate Suite for Royal Menageries, Exotic Beast Parks, Diplomatic Beast
## Gifts, Veterinary Care & Escape Crises (`game/world/menagerie/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/menagerie/tests/test_royal_menagerie_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8383838383838383  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 127) -> Object:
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
	print("=== REALMGDX ROYAL MENAGERIES, EXOTIC BEAST PARKS, DIPLOMATIC GIFTS & ESCAPE CRISES GATE SUITE ===")

	RoyalMenagerieSim.ensure_commands_registered()

	_gate_g1_commands_bus_and_16_voxel_dioramas()
	_gate_g2_chronicle_5_species_antipoach_and_tolls()
	_gate_g3_live_weather_mattersim_thermal_and_veterinary_care()
	_gate_g4_diplomatic_gifts_insult_escape_and_sedative_recapture()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROYAL MENAGERIE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + CommandBus + 4x4=16 Voxel Dioramas

func _gate_g1_commands_bus_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps, PlayerSlots/CommandBus & 4 Menagerie Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalMenagerieSim.MENAGERIE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"menagerie_gift_diplomatic_beast", {"park_id": 1})
	var bad_type := CommandOps.check_args(&"menagerie_acquire_specimen", {"park_id": "one", "species_id": "barbary_lion", "method": "royal_expedition"})

	# Verify canonical PlayerSlots + CommandBus dispatch (ZERO player singletons!)
	var pslots := PlayerSlots.new()
	var s0 := pslots.join(83010, 0, 0)
	var bus := CommandBus.new(pslots)
	var bus_sim := RoyalMenagerieSim.new(WORLD_SEED)
	bus_sim.register_slot(s0, "Royal Master of Beasts", "imperial", 3000, 83010)
	bus_sim.attach_subsystems(null, null, null, null, null, null, null, null, pslots)
	var actors := bus_sim.bind_command_bus(bus, pslots)
	var pid0 := bus_sim.list_park_ids()[0]
	var gc := GameCommand.make(83010, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"}, s0, 1)
	var sub_err := bus.submit(gc)
	var flushed := bus.flush()

	_check(cmds_ok and RoyalMenagerieSim.MENAGERIE_COMMANDS.size() == 5 and bad_args != "" and bad_type != "" \
		and sub_err == "" and flushed == 1 and not actors.is_empty() and int(bus_sim.get_park(pid0)["owner_slot"]) == s0,
		"G1.1: All 5 slot-scoped Menagerie CommandOps registered, schema enforced & CommandBus/PlayerSlots dispatch works",
		"ops=%d bus_flushed=%d owner_slot=%d" % [RoyalMenagerieSim.MENAGERIE_COMMANDS.size(), flushed, int(bus_sim.get_park(pid0)["owner_slot"])])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var arms_lion := HeraldryGenerator.generate_arms(WORLD_SEED, 8301, "imperial", {
		"division": "chevron", "field_primary": "gules", "field_secondary": "or",
		"charge": "lion", "charge_tincture": "or", "entity_name": "Royal Menagerie of the Crown",
	})
	var arms_aviary := HeraldryGenerator.generate_arms(WORLD_SEED, 8302, "imperial", {
		"division": "per_pale", "field_primary": "azure", "field_secondary": "argent",
		"charge": "eagle", "charge_tincture": "or", "entity_name": "Imperial Aviary of Aurelia",
	})
	var arms_envoy := HeraldryGenerator.generate_arms(WORLD_SEED, 8303, "imperial", {
		"division": "quarterly", "field_primary": "purpure", "field_secondary": "or",
		"charge": "crown", "charge_tincture": "argent", "entity_name": "Envoy of Solaria",
	})

	for i in MenagerieVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = MenagerieVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := MenagerieVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 8301 + i * 37,
				"facing": fac,
				"arms": arms_lion,
				"arms_aviary": arms_aviary,
				"arms_envoy": arms_envoy,
			})
			var pad := _make_padded_volume(plan["lot_size"], MenagerieVoxelBuilder.GROUND_PAD_DEPTH)
			var res := MenagerieVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := MenagerieVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 8301 + i * 37,
			"arms": arms_lion, "arms_aviary": arms_aviary, "arms_envoy": arms_envoy,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], MenagerieVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := MenagerieVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], MenagerieVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := MenagerieVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := MenagerieVoxelBuilder.audit_palette(MenagerieVoxelBuilder.make_menagerie_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 menagerie voxel builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow, and swaying scarlet wagon canopy MUST be caught!
	var nc_p := MenagerieVoxelBuilder.plan_for({"diorama_id": &"travelling_diplomatic_beast_wagon", "seed": 8399, "arms_envoy": arms_envoy})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], MenagerieVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := MenagerieVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"cream_ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 72, nc_o.z + 12, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 18, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var canopy_id := int(bad_pal.groups[&"velvet_crimson"][0])
	(bad_entries[canopy_id] as Array)[1] = 0.42
	var bad_audit := MenagerieVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying scarlet wagon canopy cloth violation caught (§3.4)",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Royal Parks, 5 Species, Anti-Poaching & Tolls

func _gate_g2_chronicle_5_species_antipoach_and_tolls() -> void:
	print("\n[Gate G2] Live Chronicle Anchoring, FaunaEcology + WildernessExpedition Ethical Acquisition, Anti-Poaching & Tolls")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var fauna := FaunaEcologySim.new(WORLD_SEED)
	var eco_r := fauna.spawn_biome_ecosystem("desert_dunes", 6101, 0, 0)
	var herd_ids := fauna.herd_ids()

	var exped := WildernessExpeditionSim.new(WORLD_SEED)
	exped.sync_from_chronicle(ch)
	exped.join_slot(0, 83100, "Lady Celeste of the Royal Park", 4000, "imperial")
	var launch_tid := exped.list_launch_town_ids()[0]
	var exp_r := exped.submit_command(0, &"exped_charter_expedition", {
		"theatre_id": "salt_waste_erg",
		"expedition_name": "Atlas Barbary Capture Charter",
		"launch_town_id": launch_tid,
		"transport_mode": "desert_camels",
	})
	var exp_id := int(exp_r.get("expedition_id", 0))

	var sim := RoyalMenagerieSim.new(WORLD_SEED)
	sim.attach_subsystems(null, fauna, exped, null, null, null, nf, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Lady Celeste of the Royal Park", "imperial", 4500, 83100)

	var pids := sim.list_park_ids()
	var cids := sim.list_court_ids()
	var rot_ok := true
	for pid: int in pids:
		var p := sim.get_park(pid)
		if not bool(HeraldryGenerator.validate_arms(p["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
	for cid: int in cids:
		var c := sim.get_court(cid)
		if not bool(HeraldryGenerator.validate_arms(c["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and pids.size() >= 4 and cids.size() >= 3 and rot_ok,
		"G2.1: Bound live Chronicle sovereign capitals as Royal Beast Parks & Foreign Courts (100% RoT heraldry)",
		"parks=%d courts=%d realms=%d rot=%s" % [pids.size(), cids.size(), int(sync_r["realm_count"]), str(rot_ok)])

	var pid0 := pids[0]
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"})
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "endow_park", "amount_cp": 1200})

	# Acquire all 5 exotic species ethically (lion linked to live WildernessExpeditionSim!)
	var acq_ok := true
	var lion_r := sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition",
		"expedition_id": exp_id, "beast_name": "Sultan Atlas",
	})
	if not bool(lion_r["ok"]) or not bool(lion_r["expedition_verified"]) or not bool(lion_r["fauna_biome_verified"]):
		acq_ok = false
	for sp_id: String in ["arctic_white_bear", "royal_peacock_flock", "spotted_hunting_pard", "war_dromedary"]:
		var meth := "diplomatic_exchange" if sp_id == "royal_peacock_flock" else "royal_expedition"
		var rr := sim.submit_command(0, &"menagerie_acquire_specimen", {
			"park_id": pid0, "species_id": sp_id, "method": meth,
		})
		if not bool(rr["ok"]):
			acq_ok = false

	_check(acq_ok and sim.list_beasts_in_park(pid0).size() == 5 and bool(eco_r["ok"]),
		"G2.2: All 5 exotic species acquired via sanctioned Royal Expeditions / Diplomatic Exchange (live Fauna + Expedition)",
		"beasts=%d lion_exped_verified=%s fauna_verified=%s" % [
			sim.list_beasts_in_park(pid0).size(), str(lion_r.get("expedition_verified", false)), str(lion_r.get("fauna_biome_verified", false))])

	# G2.3 NegControl: Poaching / endangered-species reserve / depleted FaunaEcologySim floor rejected (`poaching_forbidden`)!
	var poach_direct := sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "spotted_hunting_pard", "method": "poach",
	})
	var poach_endangered := sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition", "endangered_reserve": true,
	})
	var poach_depleted := {"ok": false, "error": "poaching_forbidden"}
	if not herd_ids.is_empty():
		var hid := herd_ids[0]
		(fauna.herds[hid] as Dictionary)["population"] = int((fauna.herds[hid] as Dictionary)["sustainable_floor"])
		poach_depleted = sim.submit_command(0, &"menagerie_acquire_specimen", {
			"park_id": pid0, "species_id": "war_dromedary", "method": "royal_expedition", "fauna_herd_id": hid,
		})
	_check((not bool(poach_direct["ok"])) and String(poach_direct["error"]) == "poaching_forbidden" \
		and (not bool(poach_endangered["ok"])) and String(poach_endangered["error"]) == "poaching_forbidden" \
		and (not bool(poach_depleted["ok"])) and String(poach_depleted["error"]) == "poaching_forbidden" \
		and int(sim.get_slot_state(0)["poaching_attempts_blocked"]) >= 3,
		"G2.3 NegControl: Endangered-species poaching & depleted FaunaEcology floor strictly rejected (poaching_forbidden)",
		"direct=%s endang=%s depleted=%s blocked=%d" % [
			String(poach_direct["error"]), String(poach_endangered["error"]),
			String(poach_depleted["error"]), int(sim.get_slot_state(0)["poaching_attempts_blocked"])])

	# G2.4: Open Royal Public Exhibition & audit exact 0 cp drift!
	var open_r := sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "open_exhibition"})
	var acct := sim.audit_copper_accounting()
	_check(bool(open_r["ok"]) and int(open_r["healthy_exhibits"]) == 5 and int(open_r["tolls_collected_cp"]) == 202 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G2.4: Public exhibition tolls collected across all 5 healthy exotic species with exact 0 cp drift",
		"exhibits=%d tolls=%d cp drift=%d cp" % [int(open_r["healthy_exhibits"]), int(open_r["tolls_collected_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g2_species_tolls", sim.state_hash(), int(open_r["tolls_collected_cp"])])


# ===================================================================== Gate G3: Live WeatherClimateSim + Live C++ MatterSim Thermal Care & Vet Care

func _gate_g3_live_weather_mattersim_thermal_and_veterinary_care() -> void:
	print("\n[Gate G3] Live WeatherClimateSim + Live C++ MatterSim Enclosure Thermal Physics & FullNeedsDisease/Herbalism Veterinary Care")
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 315)
	var nf := NoticeFeed.new(true)
	var needs := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED, null, nf)
	var herb := HerbalismSim.new(WORLD_SEED)
	herb.join_slot(0, 83200, "Master Keeper Aurelius")

	var sim := RoyalMenagerieSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, null, needs, herb, null, nf, null)
	sim.register_slot(0, "Master Keeper Aurelius", "imperial", 5000, 83200)
	sim.register_slot(1, "Neglectful Baron Malcor", "hearthfolk", 5000, 83201)

	var pid0 := sim.list_park_ids()[0]
	var pid1 := sim.list_park_ids()[1]
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"})
	sim.submit_command(1, &"menagerie_charter_park", {"park_id": pid1, "action": "claim_mastery"})

	var lion0 := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Sol Invictus"})["beast_id"])
	var bear0 := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "arctic_white_bear", "method": "royal_expedition", "beast_name": "Boreas"})["beast_id"])
	var lion1 := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Frostbitten Leo"})["beast_id"])
	var bear1 := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "arctic_white_bear", "method": "royal_expedition", "beast_name": "Sunstruck Ursa"})["beast_id"])

	# Deep Winter Blizzard (-8.0°C / -80 dc): Slot 0 stokes floor brazier; Slot 1 lets brazier go cold!
	weather.set_weather_override("blizzard", "Winter", 4, 210, 20, -80, 9000)
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": lion0, "action": "stoke_brazier"})
	sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": lion1, "action": "extinguish_brazier"})

	var w_lion0 := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": lion0, "action": "advance_climate_day"})
	var w_lion1 := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": lion1, "action": "advance_climate_day"})
	var w_bear0 := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": bear0, "action": "advance_climate_day"})

	_check(bool(w_lion0["ok"]) and int(w_lion0["enclosure_temp_dc"]) >= RoyalMenagerieSim.LION_WINTER_SAFE_MIN_DC \
		and (not bool(w_lion0["exotic_hypothermia"])) and String(w_lion0["condition"]) == "healthy" \
		and bool(w_bear0["ok"]) and (not bool(w_bear0["arctic_heat_stress"])) and String(w_bear0["condition"]) == "healthy",
		"G3.1: Live MatterSim winter brazier (>= 18.0C vs -8.0C blizzard) keeps Barbary Lion vigorous & Arctic Bear thrives in snow",
		"lion0=%d.%dC (amb -8.0C) bear0=%d.%dC" % [
			int(w_lion0["enclosure_temp_dc"]) / 10, absi(int(w_lion0["enclosure_temp_dc"])) % 10,
			int(w_bear0["enclosure_temp_dc"]) / 10, absi(int(w_bear0["enclosure_temp_dc"])) % 10])

	_check(bool(w_lion1["ok"]) and bool(w_lion1["exotic_hypothermia"]) \
		and String(w_lion1["event_code"]) == "exotic_hypothermia" and String(w_lion1["condition"]) == "exotic_hypothermia" \
		and int(w_lion1["enclosure_temp_dc"]) < 0 and int(w_lion1["health_bp"]) < 7000 and not nf.get_toasts(1).is_empty(),
		"G3.2: Unheated -8.0C winter lion enclosure triggers live MatterSim exotic_hypothermia + illness & prestige loss",
		"lion1=%d.%dC health=%d bp cond=%s" % [
			int(w_lion1["enclosure_temp_dc"]) / 10, absi(int(w_lion1["enclosure_temp_dc"])) % 10,
			int(w_lion1["health_bp"]), String(w_lion1["condition"])])

	# Scorching Summer Heatwave (+34.0°C / +340 dc): Slot 0 fills cold spring-water pool; Slot 1 drains pool dry!
	weather.set_weather_override("heatwave", "Summer", 14, 45, 210, 340, 0)
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": bear0, "action": "fill_cooling_pool"})
	sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": bear1, "action": "drain_cooling_pool"})

	var s_bear0 := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": bear0, "action": "advance_climate_day"})
	var s_bear1 := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": bear1, "action": "advance_climate_day"})

	_check(bool(s_bear0["ok"]) and (not bool(s_bear0["arctic_heat_stress"])) \
		and int(s_bear0["enclosure_temp_dc"]) <= RoyalMenagerieSim.ARCTIC_POOL_COOL_MAX_DC and String(s_bear0["condition"]) == "healthy",
		"G3.3: Live MatterSim cold spring-water bathing pool keeps Arctic White Bear cool (<= 16.0C) in +34.0C summer heatwave",
		"bear0=%d.%dC (amb +34.0C) health=%d bp" % [
			int(s_bear0["enclosure_temp_dc"]) / 10, absi(int(s_bear0["enclosure_temp_dc"])) % 10, int(s_bear0["health_bp"])])

	_check(bool(s_bear1["ok"]) and bool(s_bear1["arctic_heat_stress"]) \
		and String(s_bear1["event_code"]) == "arctic_heat_stress" and int(s_bear1["enclosure_temp_dc"]) > RoyalMenagerieSim.ARCTIC_HEAT_STRESS_DC,
		"G3.4: Dry uncooled Arctic Bear pen in +34.0C summer heatwave triggers live MatterSim arctic_heat_stress",
		"bear1=%d.%dC health=%d bp cond=%s" % [
			int(s_bear1["enclosure_temp_dc"]) / 10, absi(int(s_bear1["enclosure_temp_dc"])) % 10,
			int(s_bear1["health_bp"]), String(s_bear1["condition"])])

	# G3.5: Veterinary Sanitation & HerbalismSim + FullNeedsDiseaseSim Poultice Cure!
	var neg_san := sim.submit_command(0, &"menagerie_tend_enclosure", {
		"park_id": pid0, "beast_id": lion0, "action": "neglect_enclosure", "lock_drop_bp": 0, "sanitation_drop_bp": 7000,
	})
	var sick_cond := String(sim.get_beast(lion0)["condition"])
	var feed_r := sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": lion0, "action": "feed_and_sanitize"})
	var cure_r := sim.submit_command(0, &"menagerie_tend_enclosure", {
		"park_id": pid0, "beast_id": lion0, "action": "veterinary_poultice", "herb_id": "feverfew",
	})
	_check(bool(neg_san["murrain_triggered"]) and sick_cond == "beast_murrain" \
		and bool(feed_r["ok"]) and bool(cure_r["ok"]) and bool(cure_r["herbalism_linked"]) \
		and String(sim.get_beast(lion0)["condition"]) == "healthy" and int(sim.get_beast(lion0)["health_bp"]) >= 9200,
		"G3.5: Unsanitary enclosure triggers beast_murrain -> Veterinary diet + HerbalismSim poultice + FullNeedsDiseaseSim cures cleanly",
		"cond=%s->%s health=%d bp herb=%s" % [sick_cond, String(sim.get_beast(lion0)["condition"]), int(sim.get_beast(lion0)["health_bp"]), String(cure_r["herb_used"])])

	_digest_parts.append(["g3_thermal_vet", sim.state_hash(), int(w_lion0["enclosure_temp_dc"]), int(w_lion1["enclosure_temp_dc"]), int(s_bear0["enclosure_temp_dc"]), int(s_bear1["enclosure_temp_dc"])])


# ===================================================================== Gate G4: Diplomatic Beast Gifts (+2400 bp), Insult Control & Escape Crisis Recapture

func _gate_g4_diplomatic_gifts_insult_escape_and_sedative_recapture() -> void:
	print("\n[Gate G4] Live NobleDynastySim + $i64 ItemLedger Diplomatic Gifts (+2400 bp), Sick-Beast Insult & Escape Crisis Recapture")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 320)
	var herb := HerbalismSim.new(WORLD_SEED)
	herb.join_slot(0, 83300, "Royal Envoy Keeper")

	var ledger := ItemLedger.new(null, WORLD_SEED, 114, 1440 * 320)
	ledger.join_player(0, 83300, "Royal Envoy Keeper", "Aurelia", "imperial", 6000)

	var dyn := NobleDynastySim.new(WORLD_SEED)
	dyn.attach_subsystems(nf, ledger)
	dyn.sync_from_chronicle(ch)

	var sim := RoyalMenagerieSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, null, null, herb, dyn, nf, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Royal Envoy Keeper", "imperial", 5000, 83300)

	var pid0 := sim.list_park_ids()[0]
	var court0 := sim.list_court_ids()[0]
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"})

	var lion_healthy := int(sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Golden Aurelius",
	})["beast_id"])
	var pard_sick := int(sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "spotted_hunting_pard", "method": "royal_expedition", "beast_name": "Chilled Pard",
	})["beast_id"])
	var bear_esc := int(sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "arctic_white_bear", "method": "royal_expedition", "beast_name": "Glacier Titan",
	})["beast_id"])
	var lion_cull := int(sim.submit_command(0, &"menagerie_acquire_specimen", {
		"park_id": pid0, "species_id": "barbary_lion", "method": "diplomatic_exchange", "beast_name": "Feral Rogue",
	})["beast_id"])

	# G4.1: Gift healthy Barbary Lion -> promoted $i64 Charter + +2400 bp Alliance + Trade Privileges + Counter-Gift + live NobleDynastySim uplift!
	var st_pre := sim.get_court_standing_for_slot(court0, 0)
	var gift_r := sim.submit_command(0, &"menagerie_gift_diplomatic_beast", {
		"park_id": pid0, "beast_id": lion_healthy, "court_id": court0,
	})
	var charter_iid := int(gift_r.get("charter_item_id", 0))
	var charter_item := ledger.get_item(0, charter_iid)
	var st_post := sim.get_court_standing_for_slot(court0, 0)

	_check(bool(gift_r["ok"]) and (st_post - st_pre) == RoyalMenagerieSim.DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP \
		and sim.has_trade_privilege_for_slot(court0, 0) \
		and charter_iid > RealmRng.MAX_JSON_SAFE_INT and charter_item != null and charter_item.promoted \
		and bool(gift_r["dynasty_linked"]) and int(gift_r["counter_gift_cp"]) == RoyalMenagerieSim.DIPLOMATIC_COUNTER_GIFT_CP,
		"G4.1: Healthy $i64 Royal Diplomatic Beast Charter gift -> +2400 bp Alliance, Trade Privileges, Counter-Gift & NobleDynastySim uplift",
		"standing=%d->%d bp charter=0x%s dynasty=%s" % [st_pre, st_post, RealmRng.to_hex64(charter_iid), str(gift_r["dynasty_linked"])])

	# G4.2 NegControl: Make Spotted Pard hypothermic in -8C unheated winter -> gift rejected with diplomatic_insult_sick_beast (-1200 bp)!
	weather.set_weather_override("blizzard", "Winter", 3, 210, 15, -80, 9000)
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": pard_sick, "action": "extinguish_brazier"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": pard_sick, "action": "advance_climate_day"})
	var ins_pre := sim.get_court_standing_for_slot(court0, 0)
	var insult_r := sim.submit_command(0, &"menagerie_gift_diplomatic_beast", {
		"park_id": pid0, "beast_id": pard_sick, "court_id": court0,
	})
	var ins_post := sim.get_court_standing_for_slot(court0, 0)
	_check((not bool(insult_r["ok"])) and String(insult_r["error"]) == "diplomatic_insult_sick_beast" \
		and (ins_pre - ins_post) == RoyalMenagerieSim.DIPLOMATIC_INSULT_PENALTY_BP,
		"G4.2 NegControl: Gifting hypothermic/sick beast rejected with diplomatic_insult_sick_beast (-1200 bp standing)",
		"standing=%d->%d bp err=%s" % [ins_pre, ins_post, String(insult_r["error"])])

	# G4.3: Neglect iron cage lock (< 2500 bp) -> beast_escaped_rampage + NoticeFeed citywide alarm + market disruption!
	var toasts_before := nf.get_toasts(0).size()
	var rust_r := sim.submit_command(0, &"menagerie_tend_enclosure", {
		"park_id": pid0, "beast_id": bear_esc, "action": "neglect_enclosure", "lock_drop_bp": 7400,
	})
	var esc_crisis: Dictionary = rust_r.get("escape_crisis", {})
	_check(bool(rust_r["escaped"]) and String(esc_crisis.get("event_code", "")) == "beast_escaped_rampage" \
		and String(sim.get_beast(bear_esc)["status"]) == "escaped_rampage" \
		and int(sim.get_park(pid0)["market_disruption_bp"]) == RoyalMenagerieSim.ESCAPE_MARKET_DISRUPTION_BP \
		and nf.get_toasts(0).size() > toasts_before,
		"G4.3: Neglected iron cage lock (< 2500 bp) triggers beast_escaped_rampage + NoticeFeed citywide alarm & market panic",
		"lock=%d bp disrupt=%d bp toasts=%d->%d" % [
			int(rust_r["lock_integrity_bp"]), int(sim.get_park(pid0)["market_disruption_bp"]),
			toasts_before, nf.get_toasts(0).size()])

	# G4.4: Resolve cleanly via HerbalismSim Sedative Live Recapture (0 loss!) vs Lethal Guard Cull (1 loss)!
	var recap_r := sim.submit_command(0, &"menagerie_resolve_escape", {
		"park_id": pid0, "beast_id": bear_esc, "resolution_mode": "herbal_sedative_recapture", "sedative_herb": "marsh_nightshade",
	})
	sim.submit_command(0, &"menagerie_tend_enclosure", {
		"park_id": pid0, "beast_id": lion_cull, "action": "neglect_enclosure", "lock_drop_bp": 7400,
	})
	var cull_r := sim.submit_command(0, &"menagerie_resolve_escape", {
		"park_id": pid0, "beast_id": lion_cull, "resolution_mode": "lethal_guard_cull",
	})
	_check(bool(recap_r["ok"]) and bool(recap_r["alive"]) and int(recap_r["beast_loss"]) == 0 \
		and bool(recap_r["herbalism_linked"]) and int(sim.get_beast(bear_esc)["lock_integrity_bp"]) >= 9000 \
		and bool(cull_r["ok"]) and (not bool(cull_r["alive"])) and int(cull_r["beast_loss"]) == 1 \
		and int(sim.get_park(pid0)["market_disruption_bp"]) == 0,
		"G4.4: HerbalismSim Sedative Live Recapture returns bear unharmed (0 loss) vs Lethal Guard Cull (beast lost)",
		"recap_alive=%s lock=%d | cull_alive=%s panic=%d" % [
			str(recap_r["alive"]), int(sim.get_beast(bear_esc)["lock_integrity_bp"]),
			str(cull_r["alive"]), int(sim.get_park(pid0)["market_disruption_bp"])])

	_digest_parts.append(["g4_diplomacy_escape", sim.state_hash(), RealmRng.to_hex64(charter_iid), st_post, ins_post])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master of Menagerie vs Slot 1 Neglectful Collector, ZERO Bleed)")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 325)
	weather.set_weather_override("blizzard", "Winter", 4, 210, 15, -80, 9000)

	var ledger := ItemLedger.new(null, WORLD_SEED, 114, 1440 * 325)
	ledger.join_player(0, 83500, "Master of the Royal Menagerie", "Aurelia", "imperial", 6000)
	ledger.join_player(1, 83501, "Neglectful Collector", "Valenford", "hearthfolk", 6000)

	var sim := RoyalMenagerieSim.new(WORLD_SEED)
	sim.attach_subsystems(weather, null, null, null, HerbalismSim.new(WORLD_SEED), null, nf, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of the Royal Menagerie", "imperial", 5000, 83500)
	sim.register_slot(1, "Neglectful Collector", "hearthfolk", 5000, 83501)

	var pid0 := sim.list_park_ids()[0]
	var pid1 := sim.list_park_ids()[1]
	var court0 := sim.list_court_ids()[0]

	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "claim_mastery"})
	sim.submit_command(1, &"menagerie_charter_park", {"park_id": pid1, "action": "claim_mastery"})

	# Slot 0 acquires 2 healthy beasts, stokes winter brazier, maintains locks, feeds & collects exhibition tolls, gifts healthy lion!
	var s0_lion := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Rex Aurelia"})["beast_id"])
	var s0_peacock := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid0, "species_id": "royal_peacock_flock", "method": "diplomatic_exchange", "beast_name": "Emerald Plumes"})["beast_id"])
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "stoke_brazier"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "repair_iron_locks"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "feed_and_sanitize"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_lion, "action": "advance_climate_day"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_peacock, "action": "stoke_brazier"})
	sim.submit_command(0, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_peacock, "action": "advance_climate_day"})
	var s0_tolls := sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid0, "action": "open_exhibition"})
	var s0_gift := sim.submit_command(0, &"menagerie_gift_diplomatic_beast", {"park_id": pid0, "beast_id": s0_lion, "court_id": court0})

	# Slot 1 lets lion freeze in -8C winter, insults same Foreign Court, and lets rusted lock fail -> beast_escaped_rampage!
	var s1_lion := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "barbary_lion", "method": "royal_expedition", "beast_name": "Shivering Leo"})["beast_id"])
	var s1_pard := int(sim.submit_command(1, &"menagerie_acquire_specimen", {"park_id": pid1, "species_id": "spotted_hunting_pard", "method": "royal_expedition", "beast_name": "Loose Pard"})["beast_id"])
	sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_lion, "action": "extinguish_brazier"})
	var s1_freeze := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_lion, "action": "advance_climate_day"})
	var s1_insult := sim.submit_command(1, &"menagerie_gift_diplomatic_beast", {"park_id": pid1, "beast_id": s1_lion, "court_id": court0})
	var s1_esc := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid1, "beast_id": s1_pard, "action": "neglect_enclosure", "lock_drop_bp": 7400})

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var p0 := sim.get_park(pid0)
	var p1 := sim.get_park(pid1)
	var s0_court_standing := sim.get_court_standing_for_slot(court0, 0)
	var s1_court_standing := sim.get_court_standing_for_slot(court0, 1)

	_check(bool(s0_gift["ok"]) and int(s0_tolls["tolls_collected_cp"]) > 0 and s0_court_standing == 6900 \
		and sim.has_trade_privilege_for_slot(court0, 0) and int(st0["hypothermia_incidents"]) == 0 \
		and int(st0["escapes_triggered"]) == 0 and int(p0["active_escapes"]) == 0,
		"G5.1: Slot 0 Master of the Royal Menagerie thrives (+2400 bp alliance, exhibition tolls, 0 escapes/hypothermia)",
		"s0_standing=%d bp tolls=%d cp escapes=%d" % [s0_court_standing, int(s0_tolls["tolls_collected_cp"]), int(p0["active_escapes"])])

	_check(bool(s1_freeze["exotic_hypothermia"]) and String(s1_insult["error"]) == "diplomatic_insult_sick_beast" \
		and bool(s1_esc["escaped"]) and s1_court_standing == 3300 and (not sim.has_trade_privilege_for_slot(court0, 1)) \
		and int(p1["active_escapes"]) == 1 and int(p0["market_disruption_bp"]) == 0 and s0_court_standing == 6900,
		"G5.2: Slot 1 suffers hypothermia, diplomatic insult & escaped rampage with ZERO bleed into Slot 0!",
		"s0_stand=%d/panic=%d | s1_stand=%d/panic=%d/escapes=%d" % [
			s0_court_standing, int(p0["market_disruption_bp"]), s1_court_standing, int(p1["market_disruption_bp"]), int(p1["active_escapes"])])

	# G5.3: Cross-slot sabotage rejected & global 2P copper accounting strictly 0 cp drift!
	var meddle := sim.submit_command(1, &"menagerie_tend_enclosure", {"park_id": pid0, "beast_id": s0_peacock, "action": "extinguish_brazier"})
	var acct := sim.audit_copper_accounting()
	_check((not bool(meddle["ok"])) and String(meddle["error"]) == "not_park_master" \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G5.3: Cross-slot sabotage rejected & global 2P copper accounting strictly 0 cp drift",
		"meddle=%s drift=%d cp tolls=%d cp gifts=%d cp" % [
			String(meddle["error"]), int(acct["total_drift_cp"]), int(acct["exhibition_tolls_cp"]), int(acct["counter_gifts_cp"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash(), s0_court_standing, s1_court_standing, int(acct["total_drift_cp"])])


# ===================================================================== Gate G6: Lossless $i64, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 State Persistence, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(127)
	var ledger := ItemLedger.new(null, WORLD_SEED, 114, 1440 * 40)
	ledger.join_player(0, 83600, "Royal Archivist", "Aurelia", "imperial", 6000)

	var sim := RoyalMenagerieSim.new(WORLD_SEED)
	sim.attach_subsystems(null, null, null, null, null, null, null, ledger)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Royal Archivist", "imperial", 4500, 83600)
	sim.register_slot(1, "Rival Keeper", "hearthfolk", 4500, 83601)

	var pid := sim.list_park_ids()[0]
	var cid := sim.list_court_ids()[0]
	sim.submit_command(0, &"menagerie_charter_park", {"park_id": pid, "action": "claim_mastery"})
	var bid := int(sim.submit_command(0, &"menagerie_acquire_specimen", {"park_id": pid, "species_id": "barbary_lion", "method": "royal_expedition"})["beast_id"])
	var gift := sim.submit_command(0, &"menagerie_gift_diplomatic_beast", {"park_id": pid, "beast_id": bid, "court_id": cid})
	var charter_iid := int(gift["charter_item_id"])
	var orig_hash := sim.state_hash()

	# G6.1: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var dec_snap: Variant = parsed_r.get("value", {})
	var sim2 := RoyalMenagerieSim.new(1)
	var imp_r := sim2.import_state_dict(dec_snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["total_counter_gifts_cp"] = int(bad_snap["total_counter_gifts_cp"]) + 500
	var bad_imp := RoyalMenagerieSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and pid > RealmRng.MAX_JSON_SAFE_INT and bid > RealmRng.MAX_JSON_SAFE_INT and charter_iid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.parks.has(pid) and sim2.beasts.has(bid) and int(sim2.get_beast(bid)["charter_item_id"]) == charter_iid \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s pid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(pid), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := RoyalMenagerieSim.unpack_format3_envelope(env_bytes)
	var restored: RoyalMenagerieSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := RoyalMenagerieSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := RoyalMenagerieSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/world/menagerie/**
	var files := _list_gd_files("res://world/menagerie")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player|(?<![A-Za-z0-9_])get_player\\s*\\(")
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
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(pid), RealmRng.to_hex64(charter_iid)])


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
