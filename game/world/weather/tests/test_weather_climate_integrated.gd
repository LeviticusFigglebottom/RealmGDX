extends SceneTree
## Comprehensive Headless Gate Suite for the Systemic Weather, Wind & 4-Season Climate Engine.
##
## Run TWICE and assert 100% bit-identical DETERMINISTIC_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/weather/tests/test_weather_climate_integrated.gd

var _passed := 0
var _failed := 0
var _digest_payload := {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		print("FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== REALMGDX WEATHER, WIND & 4-SEASON CLIMATE ENGINE INTEGRATED GATE ===")

	_test_all_37_biomes_4_seasons()
	_test_markov_walks_and_biome_invariants()
	_test_live_mattersim_rain_quench_and_wind()
	_test_needs_sim_two_player_divergence()
	_test_sailing_naval_wind_coupling()
	_test_farming_moisture_and_sandstorm_dunes()
	_test_persistence_format3_i64_and_crc()
	_test_notice_feed_and_calendar_hud()
	_test_atmosphere_rig_headless_lifecycle()
	_test_static_hygiene_lint()

	var digest := RealmRng.hash_variant(_digest_payload)
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("WEATHER CLIMATE GATE: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. ALL 37/37 BIOMES x 4 SEASONS = 148 PROFILES + MARKOV MATRIX CHECKS
# ==============================================================================

func _test_all_37_biomes_4_seasons() -> void:
	var sim := WeatherClimateSim.new(42001, "temperate_meadow", 720, true)
	var canonical := BiomeLoader.canonical_biome_ids()
	var loaded := sim.biome_ids()

	_check(canonical.size() == 37, "canonical_biome_count_37", "got=%d" % canonical.size())
	# Every land in the data, by name: the Chronicle's 37, and where the journey has the open country (DataRoot.country_on) its own
	# (data/world/region_biomes) as well.
	var country := DirAccess.get_files_at(DataRoot.path("world/region_biomes"))
	var own := Array(country).filter(func(x: String) -> bool: return x.ends_with(".json")).map(func(x: String) -> String: return x.get_basename())
	var want := Array(canonical)
	if DataRoot.country_on():
		want.append_array(own)
	var strange := loaded.filter(func(b: String) -> bool: return not b in want)
	var missing := want.filter(func(b: String) -> bool: return not b in loaded)
	_check(strange.is_empty() and missing.is_empty() and loaded.size() == want.size(), "weather_sim_loaded_every_land_by_name", "country=%s got=%d strange=%s missing=%s" % [DataRoot.country_on(), loaded.size(), strange, missing])
	_check(own.size() >= 3, "the_country_has_lands_of_its_own", "%s" % [own])
	for land: String in own:
		for s_own in 4:
			var pr := sim.get_biome_seasonal_profile(land, s_own)
			var sum := 0
			for st: String in WeatherClimateSim.WEATHER_STATES:
				sum += int((pr.get("state_weights_bps", {}) as Dictionary).get(st, -1000000))
			_check(sum == WeatherClimateSim.BPS_SCALE and String(pr.get("climate_band", "")) in WeatherClimateSim.CLIMATE_BANDS, "land_season_profile:%s:%d" % [land, s_own], "sum=%d" % sum)

	var profile_checks := 0
	var markov_rows_checked := 0
	var band_counts := {}
	var profile_digests := {}

	for bid: String in canonical:
		_check(sim.has_biome(bid), "has_biome:%s" % bid)
		for s_idx in 4:
			var prof := sim.get_biome_seasonal_profile(bid, s_idx)
			var band := String(prof.get("climate_band", ""))
			var weights: Dictionary = prof.get("state_weights_bps", {})
			var allowed: Array = prof.get("allowed_states", [])
			var sum_w := 0
			var all_nonneg := true
			for st: String in WeatherClimateSim.WEATHER_STATES:
				var w := int(weights.get(st, -1))
				if w < 0:
					all_nonneg = false
				sum_w += w
			var ok_prof := (
				band in WeatherClimateSim.CLIMATE_BANDS
				and sum_w == WeatherClimateSim.BPS_SCALE
				and all_nonneg
				and not allowed.is_empty()
				and Color.html_is_valid(String(prof.get("light_tint", "")))
				and Color.html_is_valid(String(prof.get("sky_tint", "")))
			)
			_check(ok_prof, "biome_season_profile:%s:%s" % [bid, WeatherClimateSim.SEASONS[s_idx]], "band=%s sum=%d" % [band, sum_w])
			profile_checks += 1
			band_counts[band] = int(band_counts.get(band, 0)) + 1

			# Verify Markov row invariants for every allowed state
			for from_st: String in allowed:
				var row := sim.get_markov_row(bid, s_idx, from_st)
				var rsum := 0
				var leak_disallowed := false
				for st: String in WeatherClimateSim.WEATHER_STATES:
					var rw := int(row.get(st, 0))
					rsum += rw
					if int(weights.get(st, 0)) == 0 and rw != 0:
						leak_disallowed = true
				_check(rsum == WeatherClimateSim.BPS_SCALE and not leak_disallowed,
					"markov_row:%s:%d:%s" % [bid, s_idx, from_st], "sum=%d leak=%s" % [rsum, str(leak_disallowed)])
				markov_rows_checked += 1

			profile_digests["%s|%d" % [bid, s_idx]] = [band, int(prof["mean_temp_dc"]), int(prof["base_wind_dkts"]), weights]

	_check(profile_checks == 148, "exact_148_biome_season_checks", "got=%d" % profile_checks)
	for bname: String in WeatherClimateSim.CLIMATE_BANDS:
		_check(int(band_counts.get(bname, 0)) > 0, "climate_band_populated:%s" % bname)

	_digest_payload["profiles_148"] = RealmRng.hash_variant(profile_digests)
	_digest_payload["markov_rows_checked"] = markov_rows_checked


# ==============================================================================
# 2. SUBTERRANEAN / DESERT / ALPINE-TUNDRA INVARIANTS & MULTI-DAY MARKOV WALKS
# ==============================================================================

func _test_markov_walks_and_biome_invariants() -> void:
	# A) Subterranean (`underdeep`): NEVER emits open-sky precipitation across all 4 seasons!
	var sub_sim := WeatherClimateSim.new(77001, "underdeep", 0, true)
	var sub_bad := 0
	var sub_seen := {}
	for _d in 120:
		var snap := sub_sim.step_day(3) # spans 360 full days = all 4 seasons!
		var wst := String(snap["weather_state"])
		sub_seen[wst] = int(sub_seen.get(wst, 0)) + 1
		if wst in ["rain", "storm", "snow", "blizzard", "sandstorm", "heatwave"]:
			sub_bad += 1
		if int(snap["precipitation_bps"]) != 0 or int(snap["sheltered_roof_factor"]) != WeatherClimateSim.BPS_SCALE:
			sub_bad += 1
	_check(sub_bad == 0, "underdeep_blocks_all_surface_precipitation", "violations=%d seen=%s" % [sub_bad, str(sub_seen)])
	var rej_rain := sub_sim.set_weather_override("rain")
	_check(not bool(rej_rain.get("ok", true)), "underdeep_rejects_rain_override")
	var rej_snow := sub_sim.set_weather_override("blizzard")
	_check(not bool(rej_snow.get("ok", true)), "underdeep_rejects_blizzard_override")

	# B) Desert (`desert_dunes`, `oasis`, `redrock_canyon`, `badlands`): emits sandstorm/heatwave, NEVER blizzard/snow!
	var desert_seen := {}
	var desert_blizz_violations := 0
	for dbid: String in ["desert_dunes", "oasis", "redrock_canyon", "badlands"]:
		var dsim := WeatherClimateSim.new(88001, dbid, 0, true)
		for _d in 90:
			var snap := dsim.step_day(4)
			var wst := String(snap["weather_state"])
			desert_seen[wst] = int(desert_seen.get(wst, 0)) + 1
			if wst == "blizzard" or wst == "snow":
				desert_blizz_violations += 1
	_check(desert_blizz_violations == 0, "desert_biomes_never_emit_blizzard_or_snow", "violations=%d" % desert_blizz_violations)
	_check(int(desert_seen.get("sandstorm", 0)) > 0, "desert_emits_sandstorm", "seen=%s" % str(desert_seen))
	_check(int(desert_seen.get("heatwave", 0)) > 0, "desert_emits_heatwave", "seen=%s" % str(desert_seen))

	# C) Alpine / Tundra / Glacier / Taiga: Winter emits snow & blizzard, NEVER sandstorm or heatwave!
	var cold_winter_seen := {}
	var cold_arid_violations := 0
	for cbid: String in ["alpine", "tundra", "glacier", "taiga"]:
		# Start at Winter day 270
		var csim := WeatherClimateSim.new(99001, cbid, 270 * WeatherClimateSim.TICKS_PER_DAY, true)
		for _d in 80:
			var snap := csim.step_day(1)
			var wst := String(snap["weather_state"])
			if String(snap["season"]) == "Winter":
				cold_winter_seen[wst] = int(cold_winter_seen.get(wst, 0)) + 1
			if wst == "sandstorm" or wst == "heatwave":
				cold_arid_violations += 1
		# Also check summer on cold biomes never emits sandstorm/heatwave
		csim.advance_to_tick(450 * WeatherClimateSim.TICKS_PER_DAY) # Year 2 Summer
		for _s in 30:
			var ssnap := csim.step_day(1)
			var swst := String(ssnap["weather_state"])
			if swst == "sandstorm" or swst == "heatwave":
				cold_arid_violations += 1
	_check(cold_arid_violations == 0, "alpine_tundra_never_emit_sandstorm_or_heatwave", "violations=%d" % cold_arid_violations)
	_check(int(cold_winter_seen.get("snow", 0)) > 0, "alpine_tundra_winter_emits_snow", "seen=%s" % str(cold_winter_seen))
	_check(int(cold_winter_seen.get("blizzard", 0)) > 0, "alpine_tundra_winter_emits_blizzard", "seen=%s" % str(cold_winter_seen))

	# D) Full 9-state coverage across representative world biomes
	var all_seen := {}
	for k: String in desert_seen:
		all_seen[k] = int(all_seen.get(k, 0)) + int(desert_seen[k])
	for k: String in cold_winter_seen:
		all_seen[k] = int(all_seen.get(k, 0)) + int(cold_winter_seen[k])
	var tsim := WeatherClimateSim.new(55001, "lakeland", 0, true)
	for _d in 120:
		var tsnap := tsim.step_day(3)
		var tw := String(tsnap["weather_state"])
		all_seen[tw] = int(all_seen.get(tw, 0)) + 1
	for st: String in WeatherClimateSim.WEATHER_STATES:
		_check(int(all_seen.get(st, 0)) > 0, "all_9_weather_states_observed:%s" % st, "all_seen=%s" % str(all_seen))

	_digest_payload["walks"] = {
		"sub": sub_seen,
		"desert": desert_seen,
		"cold_winter": cold_winter_seen,
		"all_seen": all_seen,
	}


# ==============================================================================
# 3. LIVE C++ MatterSim: STORM QUENCHES OPEN-SKY FIRE, SHELTERED FIRE BURNS + WIND
# ==============================================================================

func _build_matter_arena(size: Vector3i, ambient_c: float) -> Dictionary:
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0

	var sim: Object = ClassDB.instantiate(&"MatterSim")
	sim.call(&"set_ambient", ambient_c)
	sim.call(&"create", size, 1.0 / 16.0)
	sim.call(&"set_step_rate", 20.0)
	var mat_ids: Dictionary = reg.define_into(sim, pal, vol)
	sim.call(&"set_target", vol, 16)
	sim.call(&"set_focus", Vector3(float(size.x) * 0.5, float(size.y) * 0.4, float(size.z) * 0.5), 36.0)
	sim.call(&"set_op_blame", 0)
	return {"sim": sim, "vol": vol, "pal": pal, "reg": reg, "mat_ids": mat_ids, "size": size}


func _test_live_mattersim_rain_quench_and_wind() -> void:
	_check(ClassDB.class_exists(&"MatterSim"), "mattersim_gdextension_loaded")
	if not ClassDB.class_exists(&"MatterSim"):
		return

	var size := Vector3i(28, 14, 16)
	var arena := _build_matter_arena(size, 18.0)
	var msim: Object = arena["sim"]
	var mids: Dictionary = arena["mat_ids"]
	var id_stone := int(mids["stone"])
	var id_wood := int(mids["wood"])
	var id_thatch := int(mids["thatch"])
	var id_fire := int(mids["fire"])

	# Ground stone slab y = 0..1
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(27, 1, 15), id_stone, true)

	# Fire A (OPEN SKY) centered at (7, 2..4, 8): wood + thatch + active flames
	msim.call(&"paint_box", Vector3i(5, 2, 6), Vector3i(9, 2, 10), id_wood, true)
	msim.call(&"paint_box", Vector3i(6, 3, 7), Vector3i(8, 3, 9), id_thatch, true)
	for x in range(6, 9):
		for z in range(7, 10):
			msim.call(&"set_temperature", Vector3i(x, 2, z), 680.0)
			msim.call(&"set_temperature", Vector3i(x, 3, z), 720.0)
			msim.call(&"set_cell", Vector3i(x, 4, z), id_fire, false)

	# Fire B (ROOFED SHELTER — negative control!) centered at (20, 2..4, 8) under stone roof canopy y = 10..11
	msim.call(&"paint_box", Vector3i(18, 2, 6), Vector3i(22, 2, 10), id_wood, true)
	msim.call(&"paint_box", Vector3i(19, 3, 7), Vector3i(21, 3, 9), id_thatch, true)
	# Solid stone shelter roof overhead + 3 windbreak walls (open south doorway at z=12 for fresh air!)
	msim.call(&"paint_box", Vector3i(16, 10, 4), Vector3i(24, 11, 12), id_stone, true)
	msim.call(&"paint_box", Vector3i(16, 2, 4), Vector3i(24, 9, 4), id_stone, true)
	msim.call(&"paint_box", Vector3i(16, 2, 4), Vector3i(16, 9, 12), id_stone, true)
	msim.call(&"paint_box", Vector3i(24, 2, 4), Vector3i(24, 9, 12), id_stone, true)
	for x in range(19, 22):
		for z in range(7, 10):
			msim.call(&"set_temperature", Vector3i(x, 2, z), 680.0)
			msim.call(&"set_temperature", Vector3i(x, 3, z), 720.0)
			msim.call(&"set_cell", Vector3i(x, 4, z), id_fire, false)

	var wsim := WeatherClimateSim.new(31337, "temperate_meadow", 720, true)

	# Warmup under calm clear sky: verify BOTH fires burn brightly!
	wsim.set_weather_override("clear", "Spring", 12, 50, 180, 180, 0, 800, 0)
	var calm_res := wsim.apply_to_matter_sim(msim, mids, Vector3i(1, 2, 1), Vector3i(26, 12, 14), 6, 0.05)
	_check(int(calm_res["open_fire_cells"]) > 0, "calm_open_fire_burning", "res=%s" % str(calm_res))
	_check(int(calm_res["sheltered_fire_cells"]) > 0, "calm_sheltered_fire_burning", "res=%s" % str(calm_res))
	_check(float(calm_res["open_max_temp_c"]) >= 400.0, "calm_open_fire_hot", "T=%.1f" % float(calm_res["open_max_temp_c"]))
	_check(float(calm_res["sheltered_max_temp_c"]) >= 400.0, "calm_sheltered_fire_hot", "T=%.1f" % float(calm_res["sheltered_max_temp_c"]))

	# Heavy STORM rain: open-sky fire MUST quench (fire -> 0, T drops) while roofed shelter fire KEEPS BURNING!
	wsim.set_weather_override("storm", "Spring", 13, 300, 220, 95, 9600, 95, 0)
	var storm_res := wsim.apply_to_matter_sim(msim, mids, Vector3i(1, 2, 1), Vector3i(26, 12, 14), 18, 0.05)
	_check(int(storm_res["water_cells_dropped"]) > 0, "storm_dropped_water_cells", "dropped=%d" % int(storm_res["water_cells_dropped"]))
	_check(int(storm_res["open_fire_cells"]) == 0, "storm_quenched_open_sky_fire", "open_fire=%d" % int(storm_res["open_fire_cells"]))
	_check(float(storm_res["open_max_temp_c"]) < float(calm_res["open_max_temp_c"]) - 250.0,
		"storm_dropped_open_sky_temp", "before=%.1f after=%.1f" % [float(calm_res["open_max_temp_c"]), float(storm_res["open_max_temp_c"])])
	_check(int(storm_res["sheltered_fire_cells"]) > 0, "storm_sheltered_fire_survived_negative_control", "sheltered_fire=%d" % int(storm_res["sheltered_fire_cells"]))
	_check(float(storm_res["sheltered_max_temp_c"]) >= 400.0, "storm_sheltered_fire_stayed_hot", "T=%.1f" % float(storm_res["sheltered_max_temp_c"]))

	# Wind downwind heat & ember bias proof (dry gale blowing FROM West 270° -> TOWARD East +X!)
	var w_arena := _build_matter_arena(Vector3i(20, 10, 12), 24.0)
	var wmsim: Object = w_arena["sim"]
	var wmids: Dictionary = w_arena["mat_ids"]
	wmsim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(19, 1, 11), int(wmids["stone"]), true)
	wmsim.call(&"paint_box", Vector3i(9, 2, 5), Vector3i(10, 2, 6), int(wmids["wood"]), true)
	wmsim.call(&"set_temperature", Vector3i(9, 2, 5), 700.0)
	wmsim.call(&"set_temperature", Vector3i(10, 2, 5), 700.0)
	wmsim.call(&"set_cell", Vector3i(10, 3, 5), int(wmids["fire"]), false)
	wsim.set_weather_override("heatwave", "Summer", 15, 320, 270, 385, 0, 560, 0)
	var wind_res := wsim.apply_to_matter_sim(wmsim, wmids, Vector3i(1, 2, 1), Vector3i(18, 8, 10), 8, 0.05)
	var downwind_t := maxf(float(wmsim.call(&"get_temperature", Vector3i(12, 3, 5))), float(wmsim.call(&"get_temperature", Vector3i(11, 3, 5))))
	var upwind_t := minf(float(wmsim.call(&"get_temperature", Vector3i(7, 3, 5))), float(wmsim.call(&"get_temperature", Vector3i(6, 3, 5))))
	_check(int(wind_res["downwind_heat_transfers"]) > 0, "wind_advected_heat_downwind", "transfers=%d" % int(wind_res["downwind_heat_transfers"]))
	_check(wind_res["wind_downwind_dir"] == Vector2i(1, 0), "west_wind_blows_east_plus_x", "dir=%s" % str(wind_res["wind_downwind_dir"]))
	_check(downwind_t > upwind_t + 30.0, "downwind_hotter_than_upwind", "down=%.1f up=%.1f" % [downwind_t, upwind_t])

	_digest_payload["mattersim"] = {
		"calm_open_fire": int(calm_res["open_fire_cells"]),
		"calm_sheltered_fire": int(calm_res["sheltered_fire_cells"]),
		"storm_open_fire": int(storm_res["open_fire_cells"]),
		"storm_sheltered_fire": int(storm_res["sheltered_fire_cells"]),
		"storm_water_dropped": int(storm_res["water_cells_dropped"]),
		"storm_open_t": int(round(float(storm_res["open_max_temp_c"]))),
		"storm_sheltered_t": int(round(float(storm_res["sheltered_max_temp_c"]))),
		"wind_transfers": int(wind_res["downwind_heat_transfers"]),
	}


# ==============================================================================
# 4. 2-PLAYER (SLOT 0 SHELTERED vs SLOT 1 EXPOSED) NeedsSim DIVERGENCE PROOF
# ==============================================================================

func _test_needs_sim_two_player_divergence() -> void:
	var needs := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	needs.register_slot(0)
	needs.register_slot(1)

	var wsim := WeatherClimateSim.new(12007, "alpine", 0, true)
	# Phase 1: Cold Spring Storm (soaks exposed slot 1; slot 0 stays sheltered near hearth)
	wsim.set_weather_override("storm", "Spring", 14, 280, 210, 75, 9400, 100, 0)
	for _t in 6:
		wsim.apply_to_needs_sim(needs, 0, 1.0, {"sheltered": true, "near_hearth": true, "hearth_strength": 1.2})
		wsim.apply_to_needs_sim(needs, 1, 1.0, {"sheltered": false, "near_hearth": false})

	# Phase 2: Freezing Winter Blizzard (deep chill & shivering on slot 1; slot 0 stays dry & warm!)
	wsim.set_weather_override("blizzard", "Winter", 17, 360, 350, -110, 9600, 22, 0)
	for _t in 5:
		wsim.apply_to_needs_sim(needs, 0, 1.0, {"sheltered": true, "near_hearth": true, "hearth_strength": 1.3})
		wsim.apply_to_needs_sim(needs, 1, 1.0, {"sheltered": false, "near_hearth": false})

	var s0 := needs.state_of(0)
	var s1 := needs.state_of(1)

	_check(float(s0["wetness"]) <= 0.01, "slot0_sheltered_stays_dry", "wet=%.2f" % float(s0["wetness"]))
	_check(float(s0["cold"]) <= 0.01, "slot0_sheltered_stays_warm", "cold=%.2f" % float(s0["cold"]))
	_check(not bool(s0["shivering"]), "slot0_sheltered_not_shivering")
	_check(float(s0["stamina_regen_mult"]) >= 0.99, "slot0_sheltered_full_stamina_regen")

	_check(float(s1["wetness"]) >= 45.0, "slot1_exposed_gets_wet", "wet=%.2f" % float(s1["wetness"]))
	_check(float(s1["cold"]) >= 45.0, "slot1_exposed_gets_cold", "cold=%.2f" % float(s1["cold"]))
	_check(bool(s1["shivering"]), "slot1_exposed_shivering")
	_check(float(s1["stamina_regen_mult"]) < 0.78, "slot1_exposed_stamina_debuffed", "mult=%.2f" % float(s1["stamina_regen_mult"]))

	_digest_payload["needs_2p"] = {
		"slot0_digest": needs.slot_digest(0),
		"slot1_digest": needs.slot_digest(1),
	}


# ==============================================================================
# 5. LIVE SailingNavalSim WIND COUPLING (STORM TAILWIND vs IN_IRONS HEADWIND)
# ==============================================================================

func _test_sailing_naval_wind_coupling() -> void:
	var sailing := SailingNavalSim.new(777, 0.0, 10.0)
	sailing.register_slot(0)
	sailing.register_slot(1)
	var l0 := sailing.launch_ship(0, "longship", "Stormrunner", Vector2(0.0, 0.0), 135.0) # Broad reach / tailwind from North (0 deg)
	var l1 := sailing.launch_ship(1, "longship", "Windbreaker", Vector2(30.0, 0.0), 0.0) # Dead headwind into North (0 deg)
	var sid0 := int(l0["ship_id"])
	var sid1 := int(l1["ship_id"])
	sailing.set_helm_controls(sid0, 0.0, 0.98, false)
	sailing.set_helm_controls(sid1, 0.0, 0.98, false)

	var wsim := WeatherClimateSim.new(19001, "coastal_cliffs", 720, true)

	# Calm breeze check first
	wsim.set_weather_override("clear", "Summer", 13, 70, 0, 210, 0, 800, 0)
	var w_calm := wsim.apply_to_sailing_sim(sailing)
	_check(bool(w_calm["ok"]) and is_equal_approx(sailing.wind_speed_kts, 7.0), "sailing_calm_wind_applied")
	for _i in 6:
		sailing.step_ship(sid0, 1.0)
	var calm_kts := float(sailing.get_ship(sid0)["speed_kts"])

	# Storm tailwind vs in_irons headwind
	wsim.set_weather_override("storm", "Autumn", 16, 280, 0, 110, 9400, 95, 0)
	var w_storm := wsim.apply_to_sailing_sim(sailing)
	_check(bool(w_storm["ok"]) and is_equal_approx(sailing.wind_from_deg, 0.0) and is_equal_approx(sailing.wind_speed_kts, 28.0),
		"sailing_storm_wind_applied", "got=(%.1f, %.1f)" % [sailing.wind_from_deg, sailing.wind_speed_kts])
	var res0 := {}
	var res1 := {}
	for _i in 8:
		res0 = sailing.step_ship(sid0, 1.0)
		res1 = sailing.step_ship(sid1, 1.0)
	var storm_tailwind_kts := float(res0["speed_kts"])
	var headwind_kts := float(res1["speed_kts"])

	_check(storm_tailwind_kts > calm_kts + 4.0 and storm_tailwind_kts >= 12.0,
		"storm_tailwind_accelerates_longship", "calm=%.2f storm=%.2f" % [calm_kts, storm_tailwind_kts])
	_check(String(res1["point_of_sail"]) == "in_irons", "headwind_ship_in_irons", "pos=%s" % String(res1["point_of_sail"]))
	_check(bool(res1["stalled_in_irons"]) and headwind_kts <= 0.05, "headwind_ship_stalled", "kts=%.2f" % headwind_kts)

	_digest_payload["sailing"] = {
		"calm_kts_c": int(round(calm_kts * 100.0)),
		"storm_tailwind_kts_c": int(round(storm_tailwind_kts * 100.0)),
		"headwind_kts_c": int(round(headwind_kts * 100.0)),
		"headwind_pos": String(res1["point_of_sail"]),
	}


# ==============================================================================
# 6. FARMING SOIL MOISTURE (RAIN vs HEATWAVE) & SANDSTORM DUNE DRIFT
# ==============================================================================

func _test_farming_moisture_and_sandstorm_dunes() -> void:
	# A) Farming crop plot moisture: rain hydrates vs heatwave dries
	var farm := FarmingFishingSim.new(2026)
	farm.register_slot(0)
	farm.register_slot(1)
	farm.create_plot(0, "meadow_west", "temperate_meadow")
	farm.create_plot(1, "meadow_east", "temperate_meadow")
	farm.till_plot(0, "meadow_west", 10)
	farm.till_plot(1, "meadow_east", 10)
	farm.plant_crop(0, "meadow_west", "wheat", 10, "summer")
	farm.plant_crop(1, "meadow_east", "wheat", 10, "summer")
	# Set identical starting soil moisture = 0.50 on both plots
	var st0: Dictionary = farm._slots[0]
	var st1: Dictionary = farm._slots[1]
	(st0["plots"]["meadow_west"] as Dictionary)["soil_moisture"] = 0.50
	(st1["plots"]["meadow_east"] as Dictionary)["soil_moisture"] = 0.50

	var wsim := WeatherClimateSim.new(2026, "temperate_meadow", 120 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	wsim.set_weather_override("rain", "Summer", 12, 130, 240, 170, 8600, 210, 0)
	var rain_farm := wsim.apply_to_crops_and_dunes(farm, [0], null, 0, 2)
	var rain_moist := float(rain_farm["farming"]["0"]["plot_moistures"]["meadow_west"])

	wsim.set_weather_override("heatwave", "Summer", 15, 70, 180, 405, 0, 580, 0)
	var heat_farm := wsim.apply_to_crops_and_dunes(farm, [1], null, 0, 2)
	var heat_moist := float(heat_farm["farming"]["1"]["plot_moistures"]["meadow_east"])

	_check(rain_moist > 0.78, "rain_hydrates_crop_soil", "moist=%.3f" % rain_moist)
	_check(heat_moist < 0.25, "heatwave_dries_crop_soil", "moist=%.3f" % heat_moist)
	_check(rain_moist > heat_moist + 0.55, "rain_vs_heatwave_moisture_gap", "rain=%.3f heat=%.3f" % [rain_moist, heat_moist])

	# B) Sandstorm accelerating migrating_dunes bury depth vs clear desert calm
	var poi_reg := PoiRegistry.new(4444, 0, true)
	var inst_storm := (1 << 58) | 101
	var inst_calm := (1 << 58) | 102
	poi_reg.instances[str(inst_storm)] = {"poi_instance_id": inst_storm, "poi_id": "sand_swallowed_caravan", "dune_bury_depth": 0.25}
	poi_reg.instances[str(inst_calm)] = {"poi_instance_id": inst_calm, "poi_id": "sand_swallowed_caravan", "dune_bury_depth": 0.25}

	var dsim := WeatherClimateSim.new(4444, "desert_dunes", 120 * WeatherClimateSim.TICKS_PER_DAY + 720, true)
	dsim.set_weather_override("sandstorm", "Summer", 15, 310, 110, 410, 0, 16, 0)
	var sand_res := dsim.apply_to_crops_and_dunes(null, [], poi_reg, inst_storm, 2)
	var storm_dune: Dictionary = sand_res["dunes"]

	dsim.set_weather_override("clear", "Summer", 15, 65, 110, 350, 0, 800, 0)
	var calm_res := dsim.apply_to_crops_and_dunes(null, [], poi_reg, inst_calm, 2)
	var calm_dune: Dictionary = calm_res["dunes"]

	_check(int(storm_dune["delta_bury_bps"]) > int(calm_dune["delta_bury_bps"]) * 6,
		"sandstorm_accelerates_dune_drift_over_clear",
		"sandstorm_d=%d clear_d=%d" % [int(storm_dune["delta_bury_bps"]), int(calm_dune["delta_bury_bps"])])
	_check(float(storm_dune["dune_bury_depth"]) > 0.60, "sandstorm_buries_caravan_deeper", "depth=%.3f" % float(storm_dune["dune_bury_depth"]))
	_check((storm_dune["reachable_chests"] as Array).size() < (calm_dune["reachable_chests"] as Array).size(),
		"sandstorm_reduces_reachable_caravan_chests",
		"storm=%s calm=%s" % [str(storm_dune["reachable_chests"]), str(calm_dune["reachable_chests"])])

	_digest_payload["crops_dunes"] = {
		"rain_moist_m": int(round(rain_moist * 1000.0)),
		"heat_moist_m": int(round(heat_moist * 1000.0)),
		"storm_dune_bps": int(storm_dune["end_bury_bps"]),
		"calm_dune_bps": int(calm_dune["end_bury_bps"]),
		"storm_chests": storm_dune["reachable_chests"],
		"calm_chests": calm_dune["reachable_chests"],
	}


# ==============================================================================
# 7. FORMAT-3 .RLMSAV LOSSLESS $i64 ROUND-TRIP & CORRUPT CRC REJECTION
# ==============================================================================

func _test_persistence_format3_i64_and_crc() -> void:
	var big_seed := (1 << 57) | 0x13579BDF2468ACE
	var sim := WeatherClimateSim.new(big_seed, "alpine", 285 * WeatherClimateSim.TICKS_PER_DAY + 960, true)
	sim.step_day(4)
	sim.set_slot_shelter(0, 10000)
	sim.set_slot_shelter(1, 1500)
	sim.dune_bury_bps[str((1 << 58) | 777)] = 6420

	var hash_before := sim.state_hash()
	_check(sim.climate_epoch_id > RealmRng.MAX_JSON_SAFE_INT, "climate_epoch_id_exceeds_53bit_i64", "val=%d" % sim.climate_epoch_id)
	_check(sim.world_seed > RealmRng.MAX_JSON_SAFE_INT, "world_seed_exceeds_53bit_i64", "val=%d" % sim.world_seed)

	var packed := sim.pack_format3_envelope([0, 1])
	_check(bool(packed.get("ok", false)), "format3_pack_ok", String(packed.get("error", "")))
	var bytes: PackedByteArray = packed["bytes"]
	_check(bytes.size() > 128, "format3_bytes_nonempty", "size=%d" % bytes.size())

	var unpacked := WeatherClimateSim.unpack_format3_envelope(bytes)
	_check(bool(unpacked.get("ok", false)), "format3_unpack_ok", String(unpacked.get("error", "")))
	var restored: WeatherClimateSim = unpacked["sim"]
	_check(restored.state_hash() == hash_before, "format3_state_hash_exact_match")
	_check(restored.world_seed == big_seed, "format3_i64_world_seed_exact")
	_check(restored.climate_epoch_id == sim.climate_epoch_id, "format3_i64_epoch_id_exact")
	_check(restored.last_event_id == sim.last_event_id, "format3_i64_last_event_id_exact")
	_check(restored.get_slot_shelter(0) == 10000 and restored.get_slot_shelter(1) == 1500, "format3_slot_shelter_preserved")

	# Corrupt CRC test: flip byte inside TRVL chunk payload and verify rejection WITHOUT mutating target!
	var corrupt := bytes.duplicate()
	var flip_idx := corrupt.size() - 42
	corrupt[flip_idx] = corrupt[flip_idx] ^ 0x5A
	var bad_res := WeatherClimateSim.unpack_format3_envelope(corrupt, restored)
	_check(not bool(bad_res.get("ok", true)), "format3_corrupt_crc_rejected", "code=%s" % String(bad_res.get("code", "")))
	_check(restored.state_hash() == hash_before, "format3_corrupt_reject_leaves_live_state_unmutated")

	_digest_payload["persistence"] = {
		"state_hash": hash_before,
		"bytes_len": bytes.size(),
		"corrupt_code": String(bad_res.get("code", "")),
	}


# ==============================================================================
# 8. NoticeFeed SEVERE WEATHER DISPATCH & CalendarHud INTEGRATION
# ==============================================================================

func _test_notice_feed_and_calendar_hud() -> void:
	var feed := NoticeFeed.new(true)
	feed.register_slot(0)
	feed.register_slot(1)

	var wsim := WeatherClimateSim.new(30003, "temperate_meadow", 720, true)

	# Non-severe weather must NOT emit severe weather alerts
	wsim.set_weather_override("clear", "Summer", 12, 60, 180, 230, 0, 800, 0)
	var no_alert := wsim.emit_severe_weather_notices(feed, [0, 1], {"now_ms": 10000})
	_check(bool(no_alert["ok"]) and not bool(no_alert["emitted"]), "clear_emits_no_severe_notice")

	# All 4 severe states emit per-slot toasts cleanly
	var severe_cases := [
		["storm", "Spring", 11, 290, 220, 100, 9400, 100, 20000],
		["blizzard", "Winter", 17, 360, 350, -110, 9600, 22, 30000],
		["sandstorm", "Summer", 15, 320, 120, 410, 0, 16, 40000],
		["heatwave", "Summer", 15, 70, 180, 420, 0, 560, 50000],
	]
	for sc: Array in severe_cases:
		if String(sc[0]) == "sandstorm":
			wsim.set_biome("desert_dunes", false)
		elif String(sc[0]) == "blizzard":
			wsim.set_biome("alpine", false)
		else:
			wsim.set_biome("temperate_meadow", false)
		wsim.set_weather_override(String(sc[0]), String(sc[1]), int(sc[2]), int(sc[3]), int(sc[4]), int(sc[5]), int(sc[6]), int(sc[7]), 0)
		var res := wsim.emit_severe_weather_notices(feed, [0, 1], {"settlement_id": 7, "now_ms": int(sc[8])})
		_check(bool(res["ok"]) and bool(res["emitted"]), "notice_emitted:%s" % String(sc[0]))
		var d0: Dictionary = res["dispatched"]["0"]
		var d1: Dictionary = res["dispatched"]["1"]
		_check(String(d0["routed"]) == "now" and String(d1["routed"]) == "now",
			"notice_routed_now_both_slots:%s" % String(sc[0]), "d0=%s d1=%s" % [d0["routed"], d1["routed"]])

	_check(feed.get_toasts(0).size() == 4, "slot0_received_all_4_severe_toasts", "got=%d" % feed.get_toasts(0).size())
	_check(feed.get_toasts(1).size() == 4, "slot1_received_all_4_severe_toasts", "got=%d" % feed.get_toasts(1).size())

	# CalendarHud adapter check
	var cal := CalendarHud.new()
	root.add_child(cal)
	wsim.set_biome("temperate_meadow", false)
	wsim.set_weather_override("fog", "Autumn", 17, 50, 220, 115, 300, 68, 0)
	var csnap := cal.update_from_tick(wsim.current_tick, "Oakhollow Valley", wsim.to_calendar_extra())
	_check(String(csnap["season"]) == "Autumn", "calendar_hud_autumn_season")
	_check(String(csnap["weather"]).find("Fog") >= 0, "calendar_hud_weather_tag", String(csnap["weather"]))
	root.remove_child(cal)
	cal.free()

	_digest_payload["notices"] = {
		"slot0_count": feed.get_toasts(0).size(),
		"slot1_count": feed.get_toasts(1).size(),
		"cal_weather": String(csnap["weather"]),
	}


# ==============================================================================
# 9. AtmosphereRig HEADLESS APPLY (ALL 9 STATES + SUBTERRANEAN) & ZERO-LEAK TEARDOWN
# ==============================================================================

func _test_atmosphere_rig_headless_lifecycle() -> void:
	var rig := AtmosphereRig.new()
	root.add_child(rig)
	var wsim := WeatherClimateSim.new(60006, "temperate_meadow", 720, true)

	var rig_digests := {}
	for st: String in WeatherClimateSim.WEATHER_STATES:
		wsim.set_biome("desert_dunes" if st == "sandstorm" else "temperate_meadow", false)
		wsim.set_weather_override(st, "Autumn" if st == "fog" else ("Winter" if st in ["snow", "blizzard"] else "Summer"), 13)
		var tel := rig.apply_snapshot(wsim.get_snapshot(), {
			"target_center": Vector3(0.0, 2.0, 0.0),
			"volume_radius": 12.0,
			"shelter_aabb": AABB(Vector3(-2.0, 0.0, -2.0), Vector3(4.0, 4.0, 4.0)),
			"apply_shader_globals": false,
		})
		_check(String(tel["weather_state"]) == st, "atmosphere_rig_applied:%s" % st)
		rig_digests[st] = [String(tel["sky_top_hex"]), String(tel["sky_horizon_hex"]), tel["precip_counts"]]

	# Verify subterranean BG_COLOR mode
	wsim.set_biome("underdeep", true)
	var sub_tel := rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	_check(bool(sub_tel["subterranean"]), "atmosphere_rig_subterranean_mode")
	_check(int(sub_tel["precip_counts"]["rain"]) == 0 and int(sub_tel["precip_counts"]["snow"]) == 0, "atmosphere_rig_subterranean_zero_precip")

	# Clean zero-leak teardown
	rig.teardown()
	_check(rig.world_env == null and rig.sun_light == null and rig.precip_root == null and rig.get_child_count() == 0,
		"atmosphere_rig_zero_leak_teardown")
	root.remove_child(rig)
	rig.free()

	_digest_payload["atmosphere_rig"] = rig_digests


# ==============================================================================
# 10. INLINE STATIC HYGIENE LINT (game/world/weather/**)
# ==============================================================================

func _test_static_hygiene_lint() -> void:
	var files: Array[String] = []
	_collect_gd("res://world/weather", files)
	files.sort()

	var raw_key_re := RegEx.new()
	raw_key_re.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var raw_rng_re := RegEx.new()
	raw_rng_re.compile("\\b(randf|randi|randfn|randf_range|randi_range|randomize|RandomNumberGenerator)\\b")
	var vtb_re := RegEx.new()
	vtb_re.compile("\\bvar_to_bytes\\b")
	var dict_meth_re := RegEx.new()
	dict_meth_re.compile("^\\s*(static\\s+)?func\\s+(to_dict|from_dict)\\s*\\(")
	var sing_res: Array[RegEx] = []
	for pat: String in [
		"static var (the_)?player\\s",
		"static var (local_)?(player|controller)s?\\s*[:=]",
		"static var player_\\w+",
		"/root/(Player|player)",
		"get_first_node_in_group\\(&?\"player\"\\)",
		"add_to_group\\(&?\"player\"\\)",
		"Engine\\.(register|get)_singleton\\(&?\"Player",
	]:
		var r := RegEx.new()
		r.compile(pat)
		sing_res.append(r)

	var raw_keys := 0
	var raw_rng := 0
	var var_to_bytes_hits := 0
	var singleton_hits := 0
	var to_from_dict_hits := 0

	for f: String in files:
		if f.ends_with("test_weather_climate_integrated.gd"):
			continue
		var lines := FileAccess.get_file_as_string(f).split("\n")
		for line: String in lines:
			var s := line.strip_edges()
			if s.begins_with("#") or s == "":
				continue
			if raw_key_re.search(s) != null:
				raw_keys += 1
			if raw_rng_re.search(s) != null:
				raw_rng += 1
			if vtb_re.search(s) != null:
				var_to_bytes_hits += 1
			if dict_meth_re.search(s) != null:
				to_from_dict_hits += 1
			for sr: RegEx in sing_res:
				if sr.search(s) != null:
					singleton_hits += 1

	_check(raw_keys == 0, "hygiene_zero_raw_keys", "hits=%d" % raw_keys)
	_check(raw_rng == 0, "hygiene_zero_raw_rng", "hits=%d" % raw_rng)
	_check(var_to_bytes_hits == 0, "hygiene_zero_var_to_bytes", "hits=%d" % var_to_bytes_hits)
	_check(singleton_hits == 0, "hygiene_zero_player_singletons", "hits=%d" % singleton_hits)
	_check(to_from_dict_hits == 0, "hygiene_zero_to_dict_from_dict", "hits=%d" % to_from_dict_hits)


func _collect_gd(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for fn: String in d.get_files():
		if fn.ends_with(".gd"):
			out.append(dir_path.path_join(fn))
	for sub: String in d.get_directories():
		_collect_gd(dir_path.path_join(sub), out)
