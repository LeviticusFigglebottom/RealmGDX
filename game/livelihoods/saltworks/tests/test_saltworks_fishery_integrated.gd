extends SceneTree
## Integrated Headless 28-Gate Verification Suite for Medieval Saltworks, Brine Panning,
## Smoke-Curing Fishhouses, Hanseatic Herring Guilds & Royal Salt Gabelle natively inside
## `game/livelihoods/saltworks/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/saltworks/tests/test_saltworks_fishery_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7474747474747474  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL SALTWORKS, BRINE PANNING, SMOKEHOUSES & ROYAL GABELLE GATE SUITE ===")

	SaltworksFisherySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_solar_panning_and_mattersim_brine_boiling()
	_gate_g3_mattersim_alder_smokehouse_spoilage_and_food_poisoning()
	_gate_g4_i64_herring_casks_hanseatic_contracts_and_royal_gabelle()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== SALTWORKS & FISHERIES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 113) -> Object:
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Saltern/Fishery Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Saltworks CommandOps & 4 Coastal/Saltern Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in SaltworksFisherySim.SALTWORKS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"saltworks_package_and_pay_gabelle", {"site_id": 1})
	_check(cmds_ok and SaltworksFisherySim.SALTWORKS_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Saltworks/Fishery CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [SaltworksFisherySim.SALTWORKS_COMMANDS.size(), bad_args])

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

	for i in SaltworksFisheryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = SaltworksFisheryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := SaltworksFisheryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7200 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := SaltworksFisheryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := SaltworksFisheryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7200 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := SaltworksFisheryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := SaltworksFisheryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 coastal/saltern builds verified — shared palette < 255, live HeraldryGenerator banners & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := SaltworksFisheryVoxelBuilder.plan_for({"assembly_id": &"hanseatic_herring_coopering_wharf", "seed": 7299})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], SaltworksFisheryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := SaltworksFisheryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var salt_id: int = pal.groups[&"salt_pure"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 18, nc_o.y + 68, nc_o.z + 90, salt_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, salt_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"her_gules"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.42
	var cloth_neg := SaltworksFisheryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying Hanseatic banner cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Anchoring, Solar Evaporation vs Rain Dilution & Live MatterSim Brine Boiling

func _gate_g2_chronicle_solar_panning_and_mattersim_brine_boiling() -> void:
	print("\n[Gate G2] Live Chronicle Saltern/Wich/Hanseatic Anchoring, Sunny Solar vs Rainstorm Dilution (-85%) & Live MatterSim >= 105°C Brine Boiling")
	var ch := _make_live_chronicle(113)
	var nf := NoticeFeed.new(true)
	var sim := SaltworksFisherySim.new(WORLD_SEED, 2880, 114)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)

	var sids := sim.list_site_ids()
	var kinds_seen := {}
	for sid: int in sids:
		var sd := sim.get_site(sid)
		kinds_seen[String(sd["site_kind"])] = true

	_check(bool(b_res["ok"]) and sids.size() >= 3 \
			and kinds_seen.has("coastal_saltern") and kinds_seen.has("wich_brine_town") and kinds_seen.has("hanseatic_fair_port"),
		"G2.1: Live Chronicle bound across coastal salterns, inland brine-spring wich towns & Hanseatic herring fair ports",
		"sites=%d kinds=%s" % [sids.size(), str(kinds_seen.keys())])

	sim.join_slot(0, 81001, "Salter Master Hinrich", 3200, "fjordfolk")
	var saltern_id := sids[0]
	var wich_id := sids[1]

	# 1. Hot dry summer sun -> Solar Salt Pans evaporate cleanly at 0 cp firewood fuel!
	var w_sun := WeatherClimateSim.new(8811, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 85, 220, 330, 0, 800, 0)
	var sun_res := sim.submit_command(0, &"saltworks_harvest_salt", {
		"site_id": saltern_id, "method": "solar_pan", "brine_vats": 6,
	}, null, w_sun)
	_check(bool(sun_res["ok"]) and int(sun_res["fuel_cost_cp"]) == 0 and (not bool(sun_res["rain_diluted"])) \
			and int(sun_res["salt_yield"]) >= 60,
		"G2.2: Hot dry summer solar salt pans evaporate cleanly at 0 firewood cost",
		"salt=+%d fuel=%d cp yield_bp=%d" % [int(sun_res["salt_yield"]), int(sun_res["fuel_cost_cp"]), int(sun_res["yield_bp"])])

	# 2. Coastal Rainstorm -> Solar Salt Pans suffer `brine_rain_diluted` (-85% yield -> 1500 bp)!
	var w_storm := WeatherClimateSim.new(8812, "lakeland", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 15, 210, 240, 110, 9200, 120, 0)
	var rain_res := sim.submit_command(0, &"saltworks_harvest_salt", {
		"site_id": saltern_id, "method": "solar_pan", "brine_vats": 6,
	}, null, w_storm)
	var has_rain_toast := false
	for tv in nf.get_toasts(0):
		if String((tv as Dictionary).get("text", "")).contains("BRINE RAIN DILUTED"):
			has_rain_toast = true

	_check(bool(rain_res["ok"]) and bool(rain_res["rain_diluted"]) and String(rain_res["hazard"]) == "brine_rain_diluted" \
			and int(rain_res["yield_bp"]) == 1500 and int(rain_res["salt_yield"]) == 9 and has_rain_toast,
		"G2.3: Coastal rainstorm dilutes open solar pans with brine_rain_diluted (-85% yield, NoticeFeed alert)",
		"salt=+%d vs base=%d yield_bp=%d" % [int(rain_res["salt_yield"]), int(rain_res["base_yield"]), int(rain_res["yield_bp"])])

	# 3. Negative Control: Cold / unstoked iron brine-boiling cauldron (< 105°C live MatterSim) cleanly rejected!
	var cold_boil := sim.submit_command(0, &"saltworks_harvest_salt", {
		"site_id": wich_id, "method": "iron_boil_pan", "brine_vats": 4, "fire_stoked": false,
	}, null, w_storm)
	_check((not bool(cold_boil["ok"])) and String(cold_boil.get("error", "")) == "brine_pan_below_boil_temp" \
			and int(cold_boil.get("peak_brine_dc", 9999)) < SaltworksFisherySim.BRINE_BOIL_MIN_DC,
		"G2.4 NegControl: Cold unstoked iron brine cauldron (< 105°C live MatterSim) rejected with brine_pan_below_boil_temp",
		"brine=%d.%d°C err=%s" % [int(cold_boil.get("peak_brine_dc", 0)) / 10, absi(int(cold_boil.get("peak_brine_dc", 0)) % 10), String(cold_boil.get("error", ""))])

	# 4. Rainproof indoor wood-fired Iron Brine-Boiling Cauldron (>= 105°C live C++ MatterSim) boils brine -> steam even in storm!
	var boil_res := sim.submit_command(0, &"saltworks_harvest_salt", {
		"site_id": wich_id, "method": "iron_boil_pan", "brine_vats": 5, "fire_stoked": true,
	}, null, w_storm)
	var b_probe: Dictionary = boil_res.get("matter_probe", {})
	_check(bool(boil_res["ok"]) and bool(boil_res["rainproof_sheltered"]) and (not bool(boil_res["rain_diluted"])) \
			and int(boil_res["peak_brine_dc"]) >= SaltworksFisherySim.BRINE_BOIL_MIN_DC \
			and int(boil_res["steam_cells"]) > 0 and int(boil_res["salt_yield"]) >= 50 \
			and bool(b_probe.get("rainstorm_outside", false)),
		"G2.5: Rainproof indoor iron brine-boiling cauldron (>= 105°C live C++ MatterSim) produces steam & full pure salt yield in storm",
		"brine=%d.%d°C steam=%d salt=+%d fuel=%d cp" % [
			int(boil_res["peak_brine_dc"]) / 10, absi(int(boil_res["peak_brine_dc"]) % 10),
			int(boil_res["steam_cells"]), int(boil_res["salt_yield"]), int(boil_res["fuel_cost_cp"])])

	_digest_parts.append(["g2_salt", int(sun_res["salt_yield"]), int(rain_res["salt_yield"]), int(boil_res["peak_brine_dc"]), int(boil_res["steam_cells"])])


# ===================================================================== Gate G3: Live MatterSim Alder Smokehouse (45..70°C vs >= 450°C Grease Fire) & FullNeedsDiseaseSim Spoilage

func _gate_g3_mattersim_alder_smokehouse_spoilage_and_food_poisoning() -> void:
	print("\n[Gate G3] Live C++ MatterSim Alder Cold-Smoking (45..70°C) vs Grease Fire (>= 450°C) & 180d Cured vs 4d Spoiled Fish Poisoning")
	var ch := _make_live_chronicle(113)
	var nf := NoticeFeed.new(true)
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 93, null, nf)
	var sim := SaltworksFisherySim.new(WORLD_SEED + 17, 4320, 115)
	sim.attach_notice_feed(nf)
	sim.attach_needs_sim(fns)
	sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()

	sim.join_slot(0, 82001, "Smokemaster Ingrid", 3000, "fjordfolk")
	sim.join_slot(1, 82002, "Reckless Smoker Knut", 2500, "clanfolk")

	# Give both slots curing salt from sunny solar pans
	var w_sun := WeatherClimateSim.new(8821, "temperate_meadow", 720, true)
	w_sun.set_weather_override("clear", "Summer", 15, 75, 200, 270, 0, 800, 0)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 8}, null, w_sun)
	sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 8}, null, w_sun)

	# 1. Controlled Alder Cold-Smoking (45..70°C live MatterSim) -> 180-day shelf life, 0 fire cells!
	var sm_ok := sim.submit_command(0, &"saltworks_smoke_cure_fish", {
		"site_id": sids[0], "fish_species": "herring", "fresh_fish_units": 18, "alder_stoking_mode": "cold_alder",
	})
	var sm_cod := sim.submit_command(0, &"saltworks_smoke_cure_fish", {
		"site_id": sids[0], "fish_species": "cod", "fresh_fish_units": 12, "alder_stoking_mode": "cold_alder",
	})
	var p_ok: Dictionary = sm_ok.get("matter_probe", {})
	var peak_cold := int(p_ok.get("peak_temp_dc", 0))
	_check(bool(sm_ok["ok"]) and bool(sm_cod["ok"]) and (not bool(sm_ok.get("grease_fire", true))) \
			and peak_cold >= SaltworksFisherySim.COLD_SMOKE_MIN_DC and peak_cold <= SaltworksFisherySim.COLD_SMOKE_MAX_DC \
			and int(p_ok.get("fire_cells", -1)) == 0 and int(p_ok.get("smoke_cells", 0)) > 0 \
			and int(sm_ok.get("shelf_life_days", 0)) == 180 and int(sm_ok.get("spoilage_at_90d_bp", -1)) == 0,
		"G3.1: Live C++ MatterSim alder cold-smoking holds 45..70°C (0 fire, active smoke) -> 180-day cured herring & stockfish",
		"peak=%d.%d°C smoke=%d herring=+%d cod=+%d shelf=180d" % [
			peak_cold / 10, absi(peak_cold % 10), int(p_ok.get("smoke_cells", 0)),
			int(sm_ok.get("cured_produced", 0)), int(sm_cod.get("cured_produced", 0))])

	# 2. Negative Control: Over-stoking smokehouse >= 450°C ignites rendered fish oil -> `smokehouse_grease_fire`!
	var sm_fire := sim.submit_command(1, &"saltworks_smoke_cure_fish", {
		"site_id": sids[0], "fish_species": "herring", "fresh_fish_units": 12, "alder_stoking_mode": "overstoked",
	})
	var p_fire: Dictionary = sm_fire.get("matter_probe", {})
	var peak_fire := int(p_fire.get("peak_temp_dc", 0))
	var has_fire_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("SMOKEHOUSE GREASE FIRE"):
			has_fire_toast = true

	_check((not bool(sm_fire["ok"])) and String(sm_fire.get("error", "")) == "smokehouse_grease_fire" \
			and bool(sm_fire["grease_fire"]) and peak_fire >= SaltworksFisherySim.GREASE_FIRE_MIN_DC \
			and int(p_fire.get("fire_cells", 0)) > 0 and int(sm_fire["cured_produced"]) == 0 \
			and int(sim.get_slot_state(1)["cured_herring_stock"]) == 0 and has_fire_toast,
		"G3.2 NegControl: Over-stoking >= 450°C live MatterSim ignites fish oil -> smokehouse_grease_fire destroying rack + NoticeFeed alarm",
		"peak=%d.%d°C fire_cells=%d cured=%d" % [peak_fire / 10, absi(peak_fire % 10), int(p_fire.get("fire_cells", 0)), int(sm_fire["cured_produced"])])

	# 3. Negative Control: Unlit cold smokehouse (< 45°C) cleanly rejected!
	var sm_cold := sim.submit_command(0, &"saltworks_smoke_cure_fish", {
		"site_id": sids[0], "fish_species": "herring", "fresh_fish_units": 4, "alder_stoking_mode": "unlit",
	})
	_check((not bool(sm_cold["ok"])) and String(sm_cold.get("error", "")) == "smokehouse_too_cold" \
			and int(sm_cold.get("peak_temp_dc", 9999)) < SaltworksFisherySim.COLD_SMOKE_MIN_DC,
		"G3.3 NegControl: Unlit smokehouse (< 45°C) rejected with smokehouse_too_cold",
		"temp=%d.%d°C" % [int(sm_cold.get("peak_temp_dc", 0)) / 10, absi(int(sm_cold.get("peak_temp_dc", 0)) % 10)])

	# 4. 90-Day Winter Siege / Expedition Endurance: eating cured herring/stockfish at Day 90 -> 0% spoilage & FullNeedsDiseaseSim buff!
	fns.register_slot(0)
	fns.register_slot(1)
	fns.tick_hours(0, 24.0, {"tick": 4500, "settlement_id": 1})
	fns.tick_hours(1, 24.0, {"tick": 4500, "settlement_id": 1})
	var eat_safe := sim.submit_command(0, &"saltworks_consume_or_provision_rations", {
		"ration_kind": "cured_herring_cask", "storage_days": 90, "servings": 2,
	}, null, null, fns)
	var nd_safe: Dictionary = eat_safe.get("needs", {})
	_check(bool(eat_safe["ok"]) and int(eat_safe["spoilage_bp"]) == 0 and (not bool(eat_safe["spoiled"])) \
			and (not bool(eat_safe["food_poisoning"])) and (not bool(nd_safe.get("food_sickness", true))) \
			and float(nd_safe.get("hunger_after", 99.0)) < float(nd_safe.get("hunger_before", 0.0)) \
			and int(nd_safe.get("cooked_buffs_count", 0)) >= 1 and (nd_safe.get("active_diseases", []) as Array).is_empty(),
		"G3.4: 90-day winter siege/expedition salted herring cask holds 0% spoilage & nourishes live FullNeedsDiseaseSim cleanly",
		"spoilage=%d bp hunger=%.1f->%.1f buffs=%d" % [
			int(eat_safe["spoilage_bp"]), float(nd_safe["hunger_before"]), float(nd_safe["hunger_after"]), int(nd_safe["cooked_buffs_count"])])

	# 5. Negative Control: Eating unpreserved fresh fish stored > 4 days (Day 10!) -> 100% spoiled & FullNeedsDiseaseSim `food_poisoning`!
	var eat_rot := sim.submit_command(1, &"saltworks_consume_or_provision_rations", {
		"ration_kind": "fresh_unsalted_fish", "storage_days": 10, "servings": 1,
	}, null, null, fns)
	var nd_rot: Dictionary = eat_rot.get("needs", {})
	var dis_1: Array = nd_rot.get("active_diseases", [])
	_check(bool(eat_rot["ok"]) and int(eat_rot["spoilage_bp"]) == 10000 and bool(eat_rot["spoiled"]) \
			and bool(eat_rot["food_poisoning"]) and bool(nd_rot.get("food_sickness", false)) \
			and dis_1.size() >= 1 and int(sim.get_slot_state(1)["food_poisoning_incidents"]) == 1,
		"G3.5 NegControl: Eating spoiled unsalted fish (> 4 days) triggers live FullNeedsDiseaseSim food_poisoning",
		"spoilage=%d bp diseases=%s" % [int(eat_rot["spoilage_bp"]), str(dis_1)])

	_digest_parts.append(["g3_smoke_spoil", peak_cold, peak_fire, int(eat_safe["spoilage_bp"]), int(eat_rot["spoilage_bp"])])


# ===================================================================== Gate G4: $i64 Crown Herring Casks, Hanseatic/Siege Contracts & Royal Salt Gabelle vs Faux-Saunier

func _gate_g4_i64_herring_casks_hanseatic_contracts_and_royal_gabelle() -> void:
	print("\n[Gate G4] Promoted $i64 Hanseatic Herring Casks & Saltern Loaves (1500 bp Gabelle, 0 cp Drift) vs Faux-Saunier Smuggling Bust")
	var ch := _make_live_chronicle(113)
	var tsim := _make_trial_sim(WORLD_SEED + 31)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 116, 5760)
	ledger.join_player(0, 83001, "Hanseatic Alderman Claus", "Lubeckhaven", "fjordfolk", 4200)
	ledger.join_player(1, 83002, "Faux-Saunier Bastien", "Lubeckhaven", "clanfolk", 2200)

	var sim := SaltworksFisherySim.new(WORLD_SEED + 31, 5760, 116)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()
	var port_id := sids[2]
	var wich_id := sids[1]

	# Wire live M8EconomySiege to prove Winter Siege garrison contract synergy!
	var ws := WorldSilhouettes.new(WORLD_SEED + 31)
	ws.seed_from_chronicle(ch)
	var econ := M8EconomySiege.new(ws, WORLD_SEED + 31)
	var port_sid := int(sim.get_site(port_id)["chronicle_settlement_id"])
	econ.start_siege(port_sid, 99, "trebuchet")
	sim.attach_m8_economy(econ)

	sim.join_slot(0, 83001, "Hanseatic Alderman Claus", 4200, "fjordfolk")
	sim.join_slot(1, 83002, "Faux-Saunier Bastien", 2200, "clanfolk")

	var w_sun := WeatherClimateSim.new(8831, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 80, 210, 330, 0, 800, 0)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 10}, ledger, w_sun)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": wich_id, "method": "iron_boil_pan", "brine_vats": 6}, ledger, w_sun)
	sim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": port_id, "fish_species": "herring", "fresh_fish_units": 30, "alder_stoking_mode": "cold_alder"}, ledger)

	# 1. Lawful Royal Gabelle (1500 bp) -> Promoted $i64 Hanseatic Crown Herring Casks & Pure White Saltern Loaves!
	var pk_cask := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {
		"site_id": port_id, "product_kind": "herring_cask", "units": 4, "declare_gabelle": true,
	}, ledger)
	var pk_loaf := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {
		"site_id": wich_id, "product_kind": "saltern_loaf", "units": 3, "declare_gabelle": true,
	}, ledger)
	var cask_iid := int(pk_cask.get("ledger_item_id", 0))
	var loaf_iid := int(pk_loaf.get("ledger_item_id", 0))
	var cask_item: ItemModel = ledger.get_item(0, cask_iid)
	var loaf_item: ItemModel = ledger.get_item(0, loaf_iid)
	var acct1 := sim.verify_accounting_balance()

	_check(bool(pk_cask["ok"]) and bool(pk_loaf["ok"]) \
			and int(pk_cask["gabelle_rate_bp"]) == 1500 \
			and cask_iid > RealmRng.MAX_JSON_SAFE_INT and loaf_iid > RealmRng.MAX_JSON_SAFE_INT \
			and cask_item != null and cask_item.promoted and loaf_item != null and loaf_item.promoted \
			and bool(acct1["ok"]) and int(acct1["drift_cp"]) == 0,
		"G4.1: Lawful 1500 bp Crown Gabelle mints promoted $i64 ItemLedger Hanseatic Herring Casks & Pure White Saltern Loaves (0 cp drift)",
		"gabelle=%d+%d cp cask_id=0x%s loaf_id=0x%s drift=%d cp" % [
			int(pk_cask["gabelle_tax_cp"]), int(pk_loaf["gabelle_tax_cp"]),
			RealmRng.to_hex64(cask_iid).substr(0, 10), RealmRng.to_hex64(loaf_iid).substr(0, 10), int(acct1["drift_cp"])])

	# 2. Fulfill Hanseatic Herring Fair & Active M8EconomySiege Winter Siege Garrison contracts -> exact 15% Gabelle, 0 cp drift!
	var ct_fair := sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {
		"site_id": port_id, "contract_kind": "hanseatic_herring_fair", "cask_units": 2,
	}, ledger)
	var ct_siege := sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {
		"site_id": port_id, "contract_kind": "winter_siege_garrison", "cask_units": 2,
	}, ledger)
	var acct2 := sim.verify_accounting_balance()

	_check(bool(ct_fair["ok"]) and bool(ct_siege["ok"]) and bool(ct_siege["siege_active"]) \
			and int(ct_siege["spoilage_bp"]) == 0 and int(ct_siege["endurance_days"]) == 90 \
			and int(ct_siege["gross_revenue_cp"]) > int(ct_fair["gross_revenue_cp"]) \
			and bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G4.2: Hanseatic Herring Fair & live M8EconomySiege Winter Siege contracts settled with 15% Gabelle & 0 cp drift",
		"fair=%d cp siege=%d cp treasury=%d cp drift=%d cp" % [
			int(ct_fair["gross_revenue_cp"]), int(ct_siege["gross_revenue_cp"]), int(acct2["crown_treasury_cp"]), int(acct2["drift_cp"])])

	# 3. Negative Control: Slot 1 Faux-Saunier smuggles untaxed sea-salt (`declare_gabelle: false`) -> `gabelle_smuggling_seized`!
	sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 6}, ledger, w_sun)
	var coin_s1_before := int(sim.get_slot_state(1)["coin_cp"])
	var smug_res := sim.submit_command(1, &"saltworks_package_and_pay_gabelle", {
		"site_id": port_id, "product_kind": "saltern_loaf", "units": 4, "declare_gabelle": false,
	}, ledger, null, null, tsim)
	var s1_after := sim.get_slot_state(1)
	var trial_1 := tsim.get_slot_status(1)
	var has_riot_toast := false
	for tv in nf.get_toasts(1):
		if String((tv as Dictionary).get("text", "")).contains("SALT-TAX RIOT"):
			has_riot_toast = true
	var acct3 := sim.verify_accounting_balance()

	_check((not bool(smug_res["ok"])) and String(smug_res.get("error", "")) == "gabelle_smuggling_seized" \
			and bool(smug_res["faux_saunier"]) and int(smug_res["confiscated_units"]) == 4 \
			and int(s1_after["coin_cp"]) == coin_s1_before - SaltworksFisherySim.GABELLE_SMUGGLE_FINE_CP \
			and int(s1_after["saltern_loaves_count"]) == 0 and int(s1_after["smuggling_seizures"]) == 1 \
			and int(trial_1["active_crime_count"]) >= 1 and bool(trial_1["wanted"]) \
			and has_riot_toast and bool(acct3["ok"]) and int(acct3["drift_cp"]) == 0,
		"G4.3 NegControl: Faux-saunier smuggling triggers gabelle_smuggling_seized (TrialSim Smuggling crime, fine, seizure & NoticeFeed salt-tax riot)",
		"fine=%d cp seized=%d trial_crimes=%d wanted=%s drift=%d cp" % [
			int(smug_res["fine_cp"]), int(smug_res["confiscated_units"]), int(trial_1["active_crime_count"]), str(trial_1["wanted"]), int(acct3["drift_cp"])])

	# 4. Negative Control: Smuggler with 0 Crown-branded casks cannot fulfill Hanseatic Fair contract!
	var bad_ct := sim.submit_command(1, &"saltworks_fulfill_hanseatic_or_siege_contract", {
		"site_id": port_id, "contract_kind": "hanseatic_herring_fair", "cask_units": 1,
	})
	_check((not bool(bad_ct["ok"])) and String(bad_ct.get("error", "")) == "insufficient_crown_herring_casks",
		"G4.4 NegControl: Unbranded smuggler cleanly blocked from Hanseatic Fair contracts (insufficient_crown_herring_casks)",
		"err=%s" % String(bad_ct.get("error", "")))

	_digest_parts.append(["g4_gabelle", RealmRng.to_hex64(cask_iid), RealmRng.to_hex64(loaf_iid), int(acct3["crown_treasury_cp"]), int(smug_res["fine_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation — Slot 0 Chartered Hanseatic Salter vs Slot 1 Faux-Saunier Smuggler (ZERO Bleed!)")
	var ch := _make_live_chronicle(113)
	var tsim := _make_trial_sim(WORLD_SEED + 53)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 109, null, nf)
	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 117, 7200)
	ledger.join_player(0, 84001, "Chartered Salter Freya", "Lubeckhaven", "fjordfolk", 4800)
	ledger.join_player(1, 84002, "Faux-Saunier Gaspard", "Lubeckhaven", "clanfolk", 2400)

	var sim := SaltworksFisherySim.new(WORLD_SEED + 53, 7200, 117)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_needs_sim(fns)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()

	sim.join_slot(0, 84001, "Chartered Salter Freya", 4800, "fjordfolk")
	sim.join_slot(1, 84002, "Faux-Saunier Gaspard", 2400, "clanfolk")
	fns.register_slot(0)
	fns.register_slot(1)
	fns.tick_hours(0, 20.0, {"tick": 7200, "settlement_id": 1})
	fns.tick_hours(1, 20.0, {"tick": 7200, "settlement_id": 1})

	var w_sun := WeatherClimateSim.new(8851, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 80, 210, 335, 0, 800, 0)
	var w_storm := WeatherClimateSim.new(8852, "lakeland", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 15, 220, 240, 105, 9400, 120, 0)

	# Slot 0: Chartered Hanseatic Salter full honest pipeline!
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 8}, ledger, w_sun)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[1], "method": "iron_boil_pan", "brine_vats": 5}, ledger, w_storm)
	sim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": sids[2], "fish_species": "herring", "fresh_fish_units": 24, "alder_stoking_mode": "cold_alder"}, ledger)
	var s0_cask := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "herring_cask", "units": 3, "declare_gabelle": true}, ledger)
	var s0_loaf := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[1], "product_kind": "saltern_loaf", "units": 2, "declare_gabelle": true}, ledger)
	sim.submit_command(0, &"saltworks_consume_or_provision_rations", {"ration_kind": "cured_herring_cask", "storage_days": 90, "servings": 1}, ledger, null, fns)
	var s0_ct := sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {"site_id": sids[2], "contract_kind": "wilderness_expedition", "cask_units": 2}, ledger)

	# Snapshot Slot 0 BEFORE Slot 1 commits rain-diluted pans, 540°C grease fire, spoiled fish & Gabelle smuggling!
	var s0_before := sim.get_slot_state(0)
	var fns0_before := fns.slot_digest(0)
	var toasts_0_before := nf.get_toasts(0).size()

	# Slot 1: Faux-Saunier Smuggler chaos!
	var s1_rain := sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 10}, ledger, w_storm)
	sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 6}, ledger, w_sun)
	var s1_fire := sim.submit_command(1, &"saltworks_smoke_cure_fish", {"site_id": sids[2], "fish_species": "herring", "fresh_fish_units": 12, "alder_stoking_mode": "overstoked"}, ledger)
	var s1_rot := sim.submit_command(1, &"saltworks_consume_or_provision_rations", {"ration_kind": "fresh_unsalted_fish", "storage_days": 12, "servings": 1}, ledger, null, fns)
	var s1_smug := sim.submit_command(1, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "saltern_loaf", "units": 3, "declare_gabelle": false}, ledger, null, null, tsim)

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
		and int(s0_after["rain_diluted_incidents"]) == 0
		and int(s0_after["grease_fire_incidents"]) == 0
		and int(s0_after["smuggling_seizures"]) == 0
		and int(s0_after["smuggling_fines_paid_cp"]) == 0
		and int(s0_after["food_poisoning_incidents"]) == 0
		and toasts_0_after == toasts_0_before
		and int(trial_0["active_crime_count"]) == 0 and (not bool(trial_0["wanted"]))
	)
	var s1_penalized := (
		bool(s1_rain["rain_diluted"])
		and String(s1_fire.get("error", "")) == "smokehouse_grease_fire"
		and bool(s1_rot["food_poisoning"])
		and String(s1_smug.get("error", "")) == "gabelle_smuggling_seized"
		and int(s1_after["rain_diluted_incidents"]) == 1
		and int(s1_after["grease_fire_incidents"]) == 1
		and int(s1_after["food_poisoning_incidents"]) == 1
		and int(s1_after["smuggling_seizures"]) == 1
		and int(trial_1["active_crime_count"]) >= 1 and bool(trial_1["wanted"])
	)
	_check(bool(s0_cask["ok"]) and bool(s0_loaf["ok"]) and bool(s0_ct["ok"]) and zero_bleed and s1_penalized and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.1: Slot 1 rain dilution, 540°C grease fire, food poisoning & Gabelle smuggling bust cause ZERO bleed into Slot 0 (0 cp drift)",
		"s0_coin=%d s0_fines=%d s1_fines=%d s1_fires=%d drift=%d cp" % [
			int(s0_after["coin_cp"]), int(s0_after["smuggling_fines_paid_cp"]),
			int(s1_after["smuggling_fines_paid_cp"]), int(s1_after["grease_fire_incidents"]), int(acct["drift_cp"])])

	var s0_cask_iid := int(s0_cask["ledger_item_id"])
	var s0_loaf_iid := int(s0_loaf["ledger_item_id"])
	_check(ledger.get_item(0, s0_cask_iid) != null and ledger.get_item(0, s0_loaf_iid) != null \
			and ledger.get_item(1, s0_cask_iid) == null and ledger.get_item(1, s0_loaf_iid) == null,
		"G5.2: Slot 0 promoted $i64 Hanseatic Crown Herring Cask & Saltern Loaves strictly isolated from Slot 1 ItemLedger",
		"s0_items=%d s1_items=%d" % [ledger.list_items(0).size(), ledger.list_items(1).size()])

	_digest_parts.append(["g5_2p_iso", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["coin_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Format-3 Save Round-Trip & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(113)
	var sim := SaltworksFisherySim.new(WORLD_SEED + 79, 8640, 118)
	var ledger := ItemLedger.new(null, WORLD_SEED + 79, 118, 8640)
	ledger.join_player(0, 85001, "Guildmaster Sigrid", "Lubeckhaven", "fjordfolk", 5000)
	ledger.join_player(1, 85002, "Smuggler Remi", "Lubeckhaven", "clanfolk", 1800)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()

	sim.join_slot(0, 85001, "Guildmaster Sigrid", 5000, "fjordfolk")
	sim.join_slot(1, 85002, "Smuggler Remi", 1800, "clanfolk")

	var w_sun := WeatherClimateSim.new(8871, "temperate_meadow", 720, true)
	w_sun.set_weather_override("heatwave", "Summer", 15, 80, 210, 330, 0, 800, 0)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 8}, ledger, w_sun)
	sim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sids[1], "method": "iron_boil_pan", "brine_vats": 5}, ledger, w_sun)
	sim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": sids[2], "fish_species": "herring", "fresh_fish_units": 18, "alder_stoking_mode": "cold_alder"}, ledger)
	var ck_res := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "herring_cask", "units": 3, "declare_gabelle": true}, ledger)
	var lf_res := sim.submit_command(0, &"saltworks_package_and_pay_gabelle", {"site_id": sids[1], "product_kind": "saltern_loaf", "units": 2, "declare_gabelle": true}, ledger)
	sim.submit_command(0, &"saltworks_fulfill_hanseatic_or_siege_contract", {"site_id": sids[2], "contract_kind": "hanseatic_herring_fair", "cask_units": 2}, ledger)
	sim.submit_command(1, &"saltworks_harvest_salt", {"site_id": sids[0], "method": "solar_pan", "brine_vats": 5}, ledger, w_sun)
	sim.submit_command(1, &"saltworks_package_and_pay_gabelle", {"site_id": sids[2], "product_kind": "saltern_loaf", "units": 2, "declare_gabelle": false}, ledger)

	var orig_hash := sim.state_hash()
	var cask_id := int(ck_res["record_id"])
	var cask_iid := int(ck_res["ledger_item_id"])
	var loaf_iid := int(lf_res["ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := SaltworksFisherySim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.crown_casks.has(cask_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "saltworks_fishery_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_saltworks_fishery_test.rlmsav")
	if tmp_path == "realmgdx_saltworks_fishery_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://saltworks_fishery_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 79, 118, 8640)
	var unp := SaltworksFisherySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: SaltworksFisherySim = unp.get("sim", null)
	var cask_rt: ItemModel = restored_ledger.get_item(0, cask_iid)
	var loaf_rt: ItemModel = restored_ledger.get_item(0, loaf_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := SaltworksFisherySim.unpack_format3_envelope(bad_magic)
	var r_bc := SaltworksFisherySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and cask_rt != null and cask_rt.item_id == cask_iid and cask_rt.promoted \
		and loaf_rt != null and loaf_rt.item_id == loaf_iid and loaf_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/saltworks/**!
	var files := _list_gd_files("res://livelihoods/saltworks")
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
		RealmRng.to_hex64(cask_iid),
		RealmRng.to_hex64(loaf_iid),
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
