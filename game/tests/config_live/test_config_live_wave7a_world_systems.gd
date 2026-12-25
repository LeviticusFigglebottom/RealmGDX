extends SceneTree
## Wave 7A Headless Config-Reach Proof Suite: World, Weather, Ecology & System Toggles.
##
## Proves all 19 Wave 7A live runtime config knobs visibly and deterministically change
## simulation outputs across non-default values, while preserving 100% backward compatibility
## when `overrides` is empty or omitted, with zero orphan nodes leaked.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave7a_world_systems.gd

const U := preload("res://people/tests/t_util.gd")
const M9Bridge := preload("res://magic/valley_m9_spell_bridge.gd")
const MagicRig := preload("res://scenes/valley/tests/valley_magic_rig.gd")

const WAVE7A_KEYS: Array[String] = [
	"monsters.pressure",
	"monsters.lair_growth",
	"monsters.raid_rate",
	"monsters.sim_coupling",
	"monsters.recolonize_years",
	"monsters.brood_pulse",
	"monsters.migration_rate",
	"monsters.night_bonus",
	"monsters.named_rate",
	"weather.variability",
	"weather.severity",
	"weather.biome_specials",
	"weather.seasons",
	"systems.monsters",
	"systems.weather",
	"systems.religion",
	"systems.plague",
	"systems.magic",
	"systems.naval",
]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _make_lair_sim(md: MonsterData, overrides: Dictionary, seed_val: int = 7101) -> LairSim:
	var sim := LairSim.new(md, seed_val)
	sim.apply_knobs(overrides)
	sim.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	sim.add_settlement(2, "Oakford", Vector2(4.0, 1.5), 2.0, 0.5, 35, 100, 0.20)
	sim.add_lair(10, "wolf", "wolf_den", Vector2(2.0, 1.0), 4, 1.20)
	return sim


func _make_maritime_sim(overrides: Dictionary, seed_val: int = 7201) -> MaritimeShippingSim:
	var sim := MaritimeShippingSim.new(seed_val, 1440)
	sim.ports[1] = {
		"id": 1, "name": "Port North", "x_m": 0, "z_m": 0, "tier": 2, "population": 500,
		"owner_faction": 1, "port_role": "deep_harbor", "has_wharf": true, "has_lighthouse": true,
		"lighthouse_lit": true, "has_sea_wall": true, "has_smuggler_cove": true,
		"m8_structures": ["wharf", "lighthouse"], "customs_tariff_bps": 1200, "harbor_treasury_cp": 2500,
		"stock": {"spices": 40, "salt": 40, "wine": 40, "timber": 40, "grain": 40, "cloth": 40, "iron": 40, "amber": 40},
		"price_bps": {"spices": 10000, "salt": 10000, "wine": 10000, "timber": 10000, "grain": 10000, "cloth": 10000, "iron": 10000, "amber": 10000},
		"deliveries_received": 0, "shipwrecks_nearby": 0, "smuggle_seizures": 0,
	}
	sim.ports[2] = {
		"id": 2, "name": "Port South", "x_m": 1200, "z_m": 400, "tier": 2, "population": 480,
		"owner_faction": 2, "port_role": "deep_harbor", "has_wharf": true, "has_lighthouse": true,
		"lighthouse_lit": true, "has_sea_wall": false, "has_smuggler_cove": true,
		"m8_structures": ["wharf", "lighthouse"], "customs_tariff_bps": 1200, "harbor_treasury_cp": 2200,
		"stock": {"spices": 35, "salt": 35, "wine": 35, "timber": 35, "grain": 35, "cloth": 35, "iron": 35, "amber": 35},
		"price_bps": {"spices": 11500, "salt": 10500, "wine": 10000, "timber": 10000, "grain": 10000, "cloth": 10000, "iron": 10000, "amber": 10000},
		"deliveries_received": 0, "shipwrecks_nearby": 0, "smuggle_seizures": 0,
	}
	sim.adjacency[1] = []
	sim.adjacency[2] = []
	sim._add_sea_lane(1, 2, "coastal_lane")
	sim._register_ferry_crossing(1, 2)
	sim.join_slot(0, 5001, "Captain_Zero", 1200)
	sim.apply_knobs(overrides)
	return sim


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave7a_world_systems")

	# 0. Sanity: all 19 keys exist in data/config/schema.json
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var missing_keys: Array[String] = []
	for k: String in WAVE7A_KEYS:
		if not defs.has(k):
			missing_keys.append(k)
	u.check(missing_keys.is_empty() and WAVE7A_KEYS.size() == 19,
		"all 19 Wave 7A keys are declared in data/config/schema.json", missing_keys)

	var md := MonsterData.new()
	var md_res := md.load_all()
	u.check(bool(md_res.get("ok", false)), "MonsterData loaded cleanly")

	# ==================================================================
	# 1. LairSim knobs (7 keys):
	#    monsters.pressure, monsters.lair_growth, monsters.raid_rate,
	#    monsters.sim_coupling, monsters.recolonize_years,
	#    monsters.brood_pulse, systems.monsters
	# ==================================================================

	# 1a. Backward compatibility with empty overrides + deterministic replay
	var ls_def_a := _make_lair_sim(md, {}, 7101)
	var ls_def_b := LairSim.new(md, 7101)
	ls_def_b.add_settlement(1, "Millbrook", Vector2(0.0, 0.0), 3.0, 0.5, 45, 130, 0.75)
	ls_def_b.add_settlement(2, "Oakford", Vector2(4.0, 1.5), 2.0, 0.5, 35, 100, 0.20)
	ls_def_b.add_lair(10, "wolf", "wolf_den", Vector2(2.0, 1.0), 4, 1.20)
	ls_def_a.step_days(20)
	ls_def_b.step_days(20)
	u.check(ls_def_a.state_hash() == ls_def_b.state_hash(),
		"LairSim.apply_knobs({}) is 100% bit-identical to default behavior")

	# 1b. monsters.pressure (enum "none" vs "low" vs "very_high")
	var ls_p_none := _make_lair_sim(md, {"monsters.pressure": "none", "monsters.raid_rate": 0.0})
	var ls_p_low := _make_lair_sim(md, {"monsters.pressure": "low", "monsters.raid_rate": 0.0})
	var ls_p_vhigh := _make_lair_sim(md, {"monsters.pressure": "very_high", "monsters.raid_rate": 0.0})
	ls_p_none.step_days(18)
	ls_p_low.step_days(18)
	ls_p_vhigh.step_days(18)
	var pop_p_none := int((ls_p_none.lairs_by_id[10] as Dictionary).population)
	var pop_p_low := int((ls_p_low.lairs_by_id[10] as Dictionary).population)
	var pop_p_vhigh := int((ls_p_vhigh.lairs_by_id[10] as Dictionary).population)
	u.check(is_equal_approx(ls_p_none.knob_pressure, 0.0)
		and is_equal_approx(ls_p_low.knob_pressure, 0.5)
		and is_equal_approx(ls_p_vhigh.knob_pressure, 2.5)
		and pop_p_none == 4 and pop_p_vhigh > pop_p_low and pop_p_low > pop_p_none,
		"monsters.pressure shifts lair population growth (none=%d < low=%d < very_high=%d)" % [pop_p_none, pop_p_low, pop_p_vhigh])

	# 1c. monsters.lair_growth (0.0 vs 1.0 vs 3.0)
	var ls_g_zero := _make_lair_sim(md, {"monsters.pressure": "medium", "monsters.lair_growth": 0.0, "monsters.raid_rate": 0.0})
	var ls_g_mid := _make_lair_sim(md, {"monsters.pressure": "medium", "monsters.lair_growth": 1.0, "monsters.raid_rate": 0.0})
	var ls_g_high := _make_lair_sim(md, {"monsters.pressure": "medium", "monsters.lair_growth": 3.0, "monsters.raid_rate": 0.0})
	ls_g_zero.step_days(14)
	ls_g_mid.step_days(14)
	ls_g_high.step_days(14)
	var pop_g_zero := int((ls_g_zero.lairs_by_id[10] as Dictionary).population)
	var pop_g_mid := int((ls_g_mid.lairs_by_id[10] as Dictionary).population)
	var pop_g_high := int((ls_g_high.lairs_by_id[10] as Dictionary).population)
	u.check(pop_g_zero == 4 and pop_g_high > pop_g_mid and pop_g_mid > pop_g_zero,
		"monsters.lair_growth scales lair breeding speed (0.0=%d < 1.0=%d < 3.0=%d)" % [pop_g_zero, pop_g_mid, pop_g_high])

	# 1d. monsters.raid_rate (0.0 vs 0.5 vs 3.0)
	var ls_r_zero := _make_lair_sim(md, {"monsters.raid_rate": 0.0})
	var ls_r_low := _make_lair_sim(md, {"monsters.raid_rate": 0.5})
	var ls_r_high := _make_lair_sim(md, {"monsters.raid_rate": 3.0})
	ls_r_zero.step_days(50)
	ls_r_low.step_days(50)
	ls_r_high.step_days(50)
	var raids_zero := int((ls_r_zero.lairs_by_id[10] as Dictionary).total_raids_dispatched)
	var raids_low := int((ls_r_low.lairs_by_id[10] as Dictionary).total_raids_dispatched)
	var raids_high := int((ls_r_high.lairs_by_id[10] as Dictionary).total_raids_dispatched)
	u.check(raids_zero == 0 and raids_high > raids_low and raids_low >= 1,
		"monsters.raid_rate governs raid cadence (0.0=%d, 0.5=%d, 3.0=%d raids/50d)" % [raids_zero, raids_low, raids_high])

	# 1e. monsters.sim_coupling (0.0 vs 2.0 on famine raid response & non-breeder lair growth)
	var ls_sc_zero := _make_lair_sim(md, {"monsters.sim_coupling": 0.0, "monsters.raid_rate": 0.0})
	var ls_sc_high := _make_lair_sim(md, {"monsters.sim_coupling": 2.0, "monsters.raid_rate": 0.0})
	ls_sc_zero.add_lair(20, "skeleton", "crypt", Vector2(3.0, 2.0), 3, 1.0)
	ls_sc_high.add_lair(20, "skeleton", "crypt", Vector2(3.0, 2.0), 3, 1.0)
	var fam_mult_zero := ls_sc_zero._famine_raid_mult(2, "wolf")
	var fam_mult_high := ls_sc_high._famine_raid_mult(2, "wolf")
	ls_sc_zero.step_days(30)
	ls_sc_high.step_days(30)
	var sk_pop_zero := int((ls_sc_zero.lairs_by_id[20] as Dictionary).population)
	var sk_pop_high := int((ls_sc_high.lairs_by_id[20] as Dictionary).population)
	u.check(is_equal_approx(fam_mult_zero, 1.0) and fam_mult_high > 1.8
		and sk_pop_zero == 3 and sk_pop_high > sk_pop_zero,
		"monsters.sim_coupling scales famine raid mult (%.2f vs %.2f) and response-driven growth (%d vs %d)" % [
			fam_mult_zero, fam_mult_high, sk_pop_zero, sk_pop_high])

	# 1f. monsters.recolonize_years (0.05y = 18d vs 10.0y = 3600d)
	var ls_rc_fast := _make_lair_sim(md, {"monsters.recolonize_years": 0.05})
	var ls_rc_slow := _make_lair_sim(md, {"monsters.recolonize_years": 10.0})
	ls_rc_fast.clear_lair(10, 0)
	ls_rc_slow.clear_lair(10, 0)
	ls_rc_fast.step_days(25)
	ls_rc_slow.step_days(25)
	var l_rc_fast: Dictionary = ls_rc_fast.lairs_by_id[10]
	var l_rc_slow: Dictionary = ls_rc_slow.lairs_by_id[10]
	u.check(ls_rc_fast.knob_recolonize_days == 18 and ls_rc_slow.knob_recolonize_days == 3600
		and not bool(l_rc_fast.cleared) and int(l_rc_fast.population) > 0
		and bool(l_rc_slow.cleared) and int(l_rc_slow.population) == 0,
		"monsters.recolonize_years controls cleared-lair recolonization (0.05y cleared=%s pop=%d vs 10y cleared=%s pop=%d)" % [
			str(l_rc_fast.cleared), int(l_rc_fast.population), str(l_rc_slow.cleared), int(l_rc_slow.population)])

	# 1g. monsters.brood_pulse (false vs true during spring days 1..20)
	var ls_bp_off := _make_lair_sim(md, {"monsters.pressure": "low", "monsters.lair_growth": 1.0, "monsters.raid_rate": 0.0, "monsters.brood_pulse": false})
	var ls_bp_on := _make_lair_sim(md, {"monsters.pressure": "low", "monsters.lair_growth": 1.0, "monsters.raid_rate": 0.0, "monsters.brood_pulse": true})
	ls_bp_off.step_days(20)
	ls_bp_on.step_days(20)
	var eff_bp_off := float(int((ls_bp_off.lairs_by_id[10] as Dictionary).population)) + float((ls_bp_off.lairs_by_id[10] as Dictionary).growth_accum)
	var eff_bp_on := float(int((ls_bp_on.lairs_by_id[10] as Dictionary).population)) + float((ls_bp_on.lairs_by_id[10] as Dictionary).growth_accum)
	u.check(ls_bp_off.knob_brood_pulse == false and ls_bp_on.knob_brood_pulse == true
		and eff_bp_on > eff_bp_off,
		"monsters.brood_pulse gates spring brood pulse growth (off=%.2f < on=%.2f)" % [eff_bp_off, eff_bp_on])

	# 1h. systems.monsters = false on LairSim
	var ls_sys_off := _make_lair_sim(md, {"systems.monsters": false})
	var ls_sys_on := _make_lair_sim(md, {"systems.monsters": true})
	var sum_off := ls_sys_off.step_days(30)
	ls_sys_on.step_days(30)
	var last_off: Dictionary = sum_off[sum_off.size() - 1]
	u.check(bool(last_off.get("monsters_disabled", false))
		and is_zero_approx(float(last_off.get("total_pressure", 1.0)))
		and int((ls_sys_off.lairs_by_id[10] as Dictionary).population) == 4
		and int((ls_sys_off.lairs_by_id[10] as Dictionary).total_raids_dispatched) == 0
		and int((ls_sys_on.lairs_by_id[10] as Dictionary).total_raids_dispatched) > 0,
		"systems.monsters=false makes LairSim.step_day inert (0 growth, 0 raids, 0 pressure)")

	# ==================================================================
	# 2. WildlifeEcologySim knob (1 key): monsters.migration_rate
	# ==================================================================
	var eco_zero := WildlifeEcologySim.new(7301, 1000)
	var eco_def := WildlifeEcologySim.new(7301, 1000)
	var eco_high := WildlifeEcologySim.new(7301, 1000)
	eco_zero.apply_knobs({"monsters.migration_rate": 0.0})
	eco_def.apply_knobs({})
	eco_high.apply_knobs({"monsters.migration_rate": 2.5})
	eco_zero.set_environment("winter", "blizzard", "half_moon", true, 0, 12000)
	eco_def.set_environment("winter", "blizzard", "half_moon", true, 0, 12000)
	eco_high.set_environment("winter", "blizzard", "half_moon", true, 0, 12000)
	eco_zero.step_day()
	eco_def.step_day()
	eco_high.step_day()
	var mig_out_zero := int(eco_zero.get_biome_state("frozen_taiga")["migration_out_milli"])
	var mig_out_def := int(eco_def.get_biome_state("frozen_taiga")["migration_out_milli"])
	var mig_out_high := int(eco_high.get_biome_state("frozen_taiga")["migration_out_milli"])
	var mig_evs_zero := eco_zero.get_consequence_events("herd_migration")
	var mig_evs_high := eco_high.get_consequence_events("herd_migration")
	u.check(mig_out_zero == 0 and mig_evs_zero.is_empty()
		and mig_out_high > mig_out_def and mig_out_def > 0 and not mig_evs_high.is_empty(),
		"monsters.migration_rate scales winter herd dispersal (0.0=%d, 1.0=%d, 2.5=%d milli)" % [
			mig_out_zero, mig_out_def, mig_out_high])

	# ==================================================================
	# 3. AstronomyOmensSim & BossEncounterSim knobs (3 keys):
	#    monsters.night_bonus, monsters.named_rate, systems.monsters
	# ==================================================================
	var astro_low := AstronomyOmensSim.new(7401, 0, "clear")
	var astro_def := AstronomyOmensSim.new(7401, 0, "clear")
	var astro_high := AstronomyOmensSim.new(7401, 0, "clear")
	astro_low.apply_knobs({"monsters.night_bonus": 0.0})
	astro_def.apply_knobs({})
	astro_high.apply_knobs({"monsters.night_bonus": 2.5})
	var astro_scan := astro_def.scan_celestial_events(0, 720)
	var bm_day := int((astro_scan["blood_moons"][0] as Dictionary)["total_days"])
	var bm_night_tick := bm_day * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR
	var ord_night_tick := 3 * AstronomyOmensSim.TICKS_PER_DAY + 23 * AstronomyOmensSim.TICKS_PER_HOUR

	var dummy_lair := LairSim.new(null, 7401)
	var al_bm_lo := astro_low.apply_to_lair_sim(dummy_lair, 1.2, 1.25, bm_night_tick)
	var al_bm_def := astro_def.apply_to_lair_sim(dummy_lair, 1.2, 1.25, bm_night_tick)
	var al_bm_hi := astro_high.apply_to_lair_sim(dummy_lair, 1.2, 1.25, bm_night_tick)
	var al_ord_lo := astro_low.apply_to_lair_sim(dummy_lair, 1.2, 1.25, ord_night_tick)
	var al_ord_hi := astro_high.apply_to_lair_sim(dummy_lair, 1.2, 1.25, ord_night_tick)
	u.check(int(al_bm_def["undead_threat_mult_bps"]) == 16500
		and float(al_bm_hi["knob_pressure"]) > float(al_bm_def["knob_pressure"])
		and float(al_bm_def["knob_pressure"]) > float(al_bm_lo["knob_pressure"])
		and float(al_ord_hi["knob_raid_rate"]) > float(al_ord_lo["knob_raid_rate"]),
		"monsters.night_bonus scales AstronomyOmensSim nocturnal lair pressure/raid multipliers",
		[al_bm_lo["knob_pressure"], al_bm_def["knob_pressure"], al_bm_hi["knob_pressure"]])

	# BossEncounterSim: night_bonus, named_rate, systems.monsters
	var night_tick_boss := 2 * 1440 + 23 * 60
	var b_nb_lo := BossEncounterSim.new(7501, night_tick_boss, 100)
	var b_nb_def := BossEncounterSim.new(7501, night_tick_boss, 100)
	var b_nb_hi := BossEncounterSim.new(7501, night_tick_boss, 100)
	b_nb_lo.apply_knobs({"monsters.night_bonus": 0.0})
	b_nb_def.apply_knobs({})
	b_nb_hi.apply_knobs({"monsters.night_bonus": 2.5})
	var sp_lo := b_nb_lo.spawn_named_boss("barrow_wight", 0)
	var sp_def := b_nb_def.spawn_named_boss("barrow_wight", 0)
	var sp_hi := b_nb_hi.spawn_named_boss("barrow_wight", 0)
	b_nb_lo.join_slot(0, 1001, "Scout_A", 260, "tank", "silver")
	b_nb_def.join_slot(0, 1001, "Scout_A", 260, "tank", "silver")
	b_nb_hi.join_slot(0, 1001, "Scout_A", 260, "tank", "silver")
	b_nb_lo.challenge_boss(0, int(sp_lo["boss_id"]))
	b_nb_def.challenge_boss(0, int(sp_def["boss_id"]))
	b_nb_hi.challenge_boss(0, int(sp_hi["boss_id"]))
	b_nb_lo.step_ticks(1)
	b_nb_def.step_ticks(1)
	b_nb_hi.step_ticks(1)
	var tdmg_lo := int(b_nb_lo.get_boss(int(sp_lo["boss_id"]))["telegraph_damage"])
	var tdmg_def := int(b_nb_def.get_boss(int(sp_def["boss_id"]))["telegraph_damage"])
	var tdmg_hi := int(b_nb_hi.get_boss(int(sp_hi["boss_id"]))["telegraph_damage"])
	u.check(b_nb_lo.effective_nocturnal_combat_mult_bps() == 5000
		and b_nb_def.effective_nocturnal_combat_mult_bps() == 10000
		and b_nb_hi.effective_nocturnal_combat_mult_bps() == 17500
		and tdmg_hi > tdmg_def and tdmg_def > tdmg_lo,
		"monsters.night_bonus scales BossEncounterSim nocturnal telegraph damage (%d < %d < %d)" % [tdmg_lo, tdmg_def, tdmg_hi])

	var b_nr_zero := BossEncounterSim.new(7502, 1440, 100)
	var b_nr_def := BossEncounterSim.new(7502, 1440, 100)
	var b_nr_high := BossEncounterSim.new(7502, 1440, 100)
	b_nr_zero.apply_knobs({"monsters.named_rate": 0.0})
	b_nr_def.apply_knobs({})
	b_nr_high.apply_knobs({"monsters.named_rate": 2.0})
	var gen_zero := b_nr_zero.generate_chronicle_bosses(null)
	var gen_def := b_nr_def.generate_chronicle_bosses(null)
	var gen_high := b_nr_high.generate_chronicle_bosses(null)
	u.check(bool(gen_zero["ok"]) and (gen_zero["boss_ids"] as Array).size() == 0
		and bool(gen_def["ok"]) and (gen_def["boss_ids"] as Array).size() == 3
		and bool(gen_high["ok"]) and (gen_high["boss_ids"] as Array).size() == 6
		and b_nr_zero.effective_named_promotion_bps() == 0
		and b_nr_high.effective_named_promotion_bps() == 20000,
		"monsters.named_rate scales named regional encounter quota & promotion weighting (0 vs 3 vs 6)")

	var b_sys_off := BossEncounterSim.new(7503, 1440, 100)
	b_sys_off.apply_knobs({"systems.monsters": false})
	var gen_off := b_sys_off.generate_chronicle_bosses(null)
	var sp_off := b_sys_off.spawn_named_boss("barrow_wight", 0)
	var sp_forced := b_sys_off.spawn_named_boss("barrow_wight", 0, true)
	u.check(not bool(gen_off.get("ok", true)) and String(gen_off.get("error", "")) == "monsters_disabled"
		and not bool(sp_off.get("ok", true)) and String(sp_off.get("error", "")) == "monsters_disabled"
		and bool(sp_forced.get("ok", false)),
		"systems.monsters=false gates BossEncounterSim generation unless explicitly forced")

	# ==================================================================
	# 4. WeatherClimateSim knobs (5 keys):
	#    weather.variability, weather.severity, weather.biome_specials,
	#    weather.seasons, systems.weather
	# ==================================================================

	# 4a. Backward compatibility check
	var w_def_a := WeatherClimateSim.new(7601, "lakeland", 720, true)
	var w_def_b := WeatherClimateSim.new(7601, "lakeland", 720, true)
	w_def_a.apply_knobs({})
	w_def_a.step_day(45)
	w_def_b.step_day(45)
	u.check(w_def_a.state_hash() == w_def_b.state_hash(),
		"WeatherClimateSim.apply_knobs({}) is 100% bit-identical to default behavior")

	# 4b. weather.variability (0.0 vs 1.0 vs 2.0)
	var w_var_0 := WeatherClimateSim.new(7602, "lakeland", 720, true)
	var w_var_1 := WeatherClimateSim.new(7602, "lakeland", 720, true)
	var w_var_2 := WeatherClimateSim.new(7602, "lakeland", 720, true)
	w_var_0.apply_knobs({"weather.variability": 0.0})
	w_var_1.apply_knobs({"weather.variability": 1.0})
	w_var_2.apply_knobs({"weather.variability": 2.0})
	var changes_0 := 0
	var changes_1 := 0
	var changes_2 := 0
	var prev_0 := w_var_0.weather_state
	var prev_1 := w_var_1.weather_state
	var prev_2 := w_var_2.weather_state
	for _s in 160:
		w_var_0.step_hours(6)
		w_var_1.step_hours(6)
		w_var_2.step_hours(6)
		if w_var_0.weather_state != prev_0:
			changes_0 += 1
			prev_0 = w_var_0.weather_state
		if w_var_1.weather_state != prev_1:
			changes_1 += 1
			prev_1 = w_var_1.weather_state
		if w_var_2.weather_state != prev_2:
			changes_2 += 1
			prev_2 = w_var_2.weather_state
	u.check(changes_0 == 0 and changes_2 > changes_1 and changes_1 > 0,
		"weather.variability controls front change cadence (0.0=%d, 1.0=%d, 2.0=%d changes)" % [changes_0, changes_1, changes_2])

	# 4c. weather.severity (0.0 vs 1.0 vs 2.0)
	var w_sev_0 := WeatherClimateSim.new(7603, "coastal_cliffs", 720, true)
	var w_sev_1 := WeatherClimateSim.new(7603, "coastal_cliffs", 720, true)
	var w_sev_2 := WeatherClimateSim.new(7603, "coastal_cliffs", 720, true)
	w_sev_0.apply_knobs({"weather.severity": 0.0})
	w_sev_1.apply_knobs({"weather.severity": 1.0})
	w_sev_2.apply_knobs({"weather.severity": 2.0})
	var prof_sev_0: Dictionary = w_sev_0.get_biome_seasonal_profile("coastal_cliffs", 1)["state_weights_bps"]
	var prof_sev_1: Dictionary = w_sev_1.get_biome_seasonal_profile("coastal_cliffs", 1)["state_weights_bps"]
	var prof_sev_2: Dictionary = w_sev_2.get_biome_seasonal_profile("coastal_cliffs", 1)["state_weights_bps"]
	var sev_obs_0 := 0
	var sev_obs_1 := 0
	var sev_obs_2 := 0
	for _k in 240:
		w_sev_0.step_hours(6)
		w_sev_1.step_hours(6)
		w_sev_2.step_hours(6)
		if w_sev_0.is_severe_weather():
			sev_obs_0 += 1
		if w_sev_1.is_severe_weather():
			sev_obs_1 += 1
		if w_sev_2.is_severe_weather():
			sev_obs_2 += 1
	u.check(int(prof_sev_0["storm"]) == 0 and int(prof_sev_2["storm"]) > int(prof_sev_1["storm"])
		and sev_obs_0 == 0 and sev_obs_2 > sev_obs_1,
		"weather.severity scales severe front weights & occurrence (0.0=%d, 1.0=%d, 2.0=%d severe blocks)" % [sev_obs_0, sev_obs_1, sev_obs_2])

	# 4d. weather.biome_specials (false vs true on desert_dunes & alpine winter)
	var w_bs_off := WeatherClimateSim.new(7604, "desert_dunes", 720, true)
	var w_bs_on := WeatherClimateSim.new(7604, "desert_dunes", 720, true)
	w_bs_off.apply_knobs({"weather.biome_specials": false})
	w_bs_on.apply_knobs({"weather.biome_specials": true})
	var sp_hits_off := 0
	var sp_hits_on := 0
	for _k in 180:
		w_bs_off.step_hours(6)
		w_bs_on.step_hours(6)
		if w_bs_off.weather_state in WeatherClimateSim.BIOME_SPECIAL_STATES:
			sp_hits_off += 1
		if w_bs_on.weather_state in WeatherClimateSim.BIOME_SPECIAL_STATES:
			sp_hits_on += 1
	var alp_off: Dictionary = w_bs_off.get_biome_seasonal_profile("alpine", 3)["state_weights_bps"]
	var alp_on: Dictionary = w_bs_on.get_biome_seasonal_profile("alpine", 3)["state_weights_bps"]
	u.check(sp_hits_off == 0 and sp_hits_on > 0
		and int(alp_off["blizzard"]) == 0 and int(alp_on["blizzard"]) > 0,
		"weather.biome_specials=false filters out special biome weather states (off=%d vs on=%d)" % [sp_hits_off, sp_hits_on])

	# 4e. weather.seasons (false vs true across 360 days)
	var w_sea_off := WeatherClimateSim.new(7605, "temperate_meadow", 720, true)
	var w_sea_on := WeatherClimateSim.new(7605, "temperate_meadow", 720, true)
	w_sea_off.apply_knobs({"weather.seasons": false})
	w_sea_on.apply_knobs({"weather.seasons": true})
	var seasons_seen_off := {}
	var seasons_seen_on := {}
	for _q in 4:
		seasons_seen_off[w_sea_off.season] = true
		seasons_seen_on[w_sea_on.season] = true
		w_sea_off.step_day(90)
		w_sea_on.step_day(90)
	u.check(seasons_seen_off.size() == 1 and seasons_seen_off.has("Spring") and seasons_seen_on.size() == 4,
		"weather.seasons=false locks seasonal rotation to initial season (%s vs %s)" % [str(seasons_seen_off.keys()), str(seasons_seen_on.keys())])

	# 4f. systems.weather (false vs true)
	var w_sys_off := WeatherClimateSim.new(7606, "coastal_cliffs", 720, true)
	var w_sys_on := WeatherClimateSim.new(7606, "coastal_cliffs", 720, true)
	w_sys_off.apply_knobs({"systems.weather": false})
	w_sys_on.apply_knobs({"systems.weather": true})
	var non_clear_off := 0
	var non_clear_on := 0
	for _k in 120:
		w_sys_off.step_hours(6)
		w_sys_on.step_hours(6)
		if w_sys_off.weather_state != "clear" or w_sys_off.precipitation_bps != 0:
			non_clear_off += 1
		if w_sys_on.weather_state != "clear":
			non_clear_on += 1
	u.check(non_clear_off == 0 and w_sys_off.weather_history.is_empty() and non_clear_on > 0,
		"systems.weather=false holds calm clear weather without front transitions (off_nonclear=%d vs on_nonclear=%d)" % [non_clear_off, non_clear_on])

	# ==================================================================
	# 5. ReligionMythsSim knob (1 key): systems.religion
	# ==================================================================
	var rel_off := ReligionMythsSim.new(7701)
	var rel_on := ReligionMythsSim.new(7701)
	rel_off.register_slot(0)
	rel_on.register_slot(0)
	rel_off.apply_knobs({"systems.religion": false})
	rel_on.apply_knobs({"systems.religion": true})
	var f_off := rel_off.found_faith("Hearth Vigil", "hearthfolk", {"zeal": 40})
	var f_on := rel_on.found_faith("Hearth Vigil", "hearthfolk", {"zeal": 40})
	var fid_on := int(f_on.get("faith_id", 0))
	var m_on := rel_on.generate_creation_myth(fid_on)
	var e_off := rel_off.enshrine_relic(1, 10, "Lantern", 0, 0, 2, 0)
	var a_off := rel_off.accuse_heresy(0, 1, 9001, 10, "Charge")
	var s_off := rel_off.evaluate_and_trigger_schism(1, 10, {"zeal": 90})
	var astro_rel_off := astro_def.apply_to_religion_sim(rel_off, bm_night_tick)
	u.check(not bool(f_off.get("ok", true)) and String(f_off.get("error", "")) == "religion_disabled"
		and not bool(e_off.get("ok", true)) and String(e_off.get("error", "")) == "religion_disabled"
		and not bool(a_off.get("ok", true)) and String(a_off.get("error", "")) == "religion_disabled"
		and not bool(s_off.get("ok", true)) and String(s_off.get("error", "")) == "religion_disabled"
		and not bool(astro_rel_off.get("ok", true)) and String(astro_rel_off.get("error", "")) == "religion_disabled"
		and bool(f_on.get("ok", false)) and bool(m_on.get("ok", false)),
		"systems.religion=false cleanly gates faith founding, myths, relics, schisms & accusations")

	# ==================================================================
	# 6. FullNeedsDiseaseSim knob (1 key): systems.plague
	# ==================================================================
	var dis_off := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 7801)
	var dis_on := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 7801)
	dis_off.register_slot(0)
	dis_off.register_slot(1)
	dis_on.register_slot(0)
	dis_on.register_slot(1)
	# Pre-seed symptomatic carrier on slot 0 in both sims before toggling systems.plague=false
	dis_off.expose_slot(0, "camp_pox", 1.0, 1, 1)
	dis_on.expose_slot(0, "camp_pox", 1.0, 1, 1)
	dis_off.tick_hours(0, 24.0, {"tick": 2})
	dis_on.tick_hours(0, 24.0, {"tick": 2})
	dis_off.apply_knobs({"systems.plague": false})
	dis_on.apply_knobs({"systems.plague": true})
	var exp_off := dis_off.expose_slot(1, "swamp_ague", 1.0, 10, 1)
	var exp_on := dis_on.expose_slot(1, "swamp_ague", 1.0, 10, 1)
	var cont_off := dis_off.check_contagion(0, 1, 1.0, 12, 1)
	var cont_on := {"ok": true, "transmitted": []}
	for t_try in range(12, 40):
		cont_on = dis_on.check_contagion(0, 1, 0.5, t_try, 1)
		if not (cont_on["transmitted"] as Array).is_empty():
			break
	u.check(not bool(exp_off.get("infected", true)) and not bool(exp_off.get("contracted", true))
		and String(exp_off.get("reason", "")) == "plague_disabled"
		and not bool(cont_off.get("infected", true)) and (cont_off["transmitted"] as Array).is_empty()
		and String(cont_off.get("reason", "")) == "plague_disabled"
		and bool(exp_on.get("contracted", false)) and not (cont_on["transmitted"] as Array).is_empty(),
		"systems.plague=false refuses new infections & halts contagion spread cleanly")

	# ==================================================================
	# 7. ValleyM9SpellBridge knob (1 key): systems.magic
	# ==================================================================
	var reg := MatterRegistry.new().load_all()
	var mdata := MagicData.new().load_all()
	var rig: RefCounted = MagicRig.new()
	rig.setup({"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, reg, mdata)
	rig.player(0, 1001, rig.yard(0.0, 3.0))
	var site: ValleyMatterSite = rig.site
	var brg := M9Bridge.new(7901)
	brg.ensure_slot(0)
	# Pre-populate book entry while enabled so cast_from_book can be tested when disabled
	var pre_comp := brg.compose_for_slot(0, "heat", "touch")
	u.check(bool(pre_comp.get("ok", false)), "ValleyM9SpellBridge composes cleanly when enabled")

	brg.apply_knobs({"systems.magic": false})
	var logs_before := brg.cast_log.size()
	var cc_off := brg.compose_and_cast(0, 1001, "heat", "bolt", site, site.yard(0.0, 2.5, 0.5), site.yard(0.0, 3.0, 1.2))
	var cb_off := brg.cast_from_book(0, 1001, 0, site, site.yard(0.0, 2.5, 0.5), site.yard(0.0, 3.0, 1.2))
	var cf_off := brg.compose_for_slot(0, "cold", "bolt")
	var val_off := brg.validate_recipe(pre_comp, {})
	var logs_after_off := brg.cast_log.size()

	brg.apply_knobs({"systems.magic": true})
	var cc_on := brg.compose_and_cast(0, 1001, "heat", "touch", site, site.yard(0.0, 2.5, 0.5), site.yard(0.0, 3.0, 1.2), [], {}, {"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, {"cur": 100.0, "max": 100.0})
	var cb_on := brg.cast_from_book(0, 1001, 0, site, site.yard(0.2, 2.5, 0.5), site.yard(0.0, 3.0, 1.2), {"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, {"cur": 100.0, "max": 100.0})
	u.check(not bool(cc_off.get("ok", true)) and String(cc_off.get("error", "")) == "magic_disabled"
		and not bool(cb_off.get("ok", true)) and String(cb_off.get("error", "")) == "magic_disabled"
		and not bool(cf_off.get("ok", true)) and String(cf_off.get("error", "")) == "magic_disabled"
		and val_off == "magic_disabled"
		and logs_after_off == logs_before
		and bool(cc_on.get("ok", false)) and bool(cb_on.get("ok", false))
		and brg.cast_log.size() == logs_before + 2,
		"systems.magic=false gates compose_and_cast / cast_from_book / execute_on_site with zero state mutation")
	rig.free_all()

	# ==================================================================
	# 8. MaritimeShippingSim & ShipyardArmadaSim knob (1 key): systems.naval
	# ==================================================================
	var mar_off := _make_maritime_sim({"systems.naval": false})
	var mar_on := _make_maritime_sim({"systems.naval": true})
	var ch_off := mar_off.charter_cargo(0, 1, 2, "spices", 4)
	var npc_off := mar_off.dispatch_npc_convoy(1, 2, "salt", 6)
	var st_off := mar_off.step_ticks(10)
	var ch_on := mar_on.charter_cargo(0, 1, 2, "spices", 4)
	var npc_on := mar_on.dispatch_npc_convoy(1, 2, "salt", 6)
	u.check(not bool(ch_off.get("ok", true)) and String(ch_off.get("error", "")) == "naval_disabled"
		and not bool(npc_off.get("ok", true)) and String(npc_off.get("error", "")) == "naval_disabled"
		and not bool(st_off.get("ok", true)) and String(st_off.get("error", "")) == "naval_disabled"
		and mar_off.voyages.is_empty()
		and bool(ch_on.get("ok", false)) and bool(npc_on.get("ok", false)),
		"systems.naval=false gates MaritimeShippingSim voyage dispatch & stepping cleanly")

	var sy_off := ShipyardArmadaSim.new(8001, 1440, 104)
	var sy_on := ShipyardArmadaSim.new(8001, 1440, 104)
	sy_off.join_slot(0, 6001, "Admiral_Zero", 1, 2400)
	sy_on.join_slot(0, 6001, "Admiral_Zero", 1, 2400)
	var dy_id := int(sy_on.port_to_dockyard[1001])
	# Build & launch one vessel while enabled, then verify naval_blockade is gated when disabled
	var k_on := sy_on.lay_keel(0, dy_id, "knarr_longship", "seasoned_oak", "HMS Steadfast")
	var vid_on := int(k_on.get("vessel_id", 0))
	sy_on.advance_or_launch(0, vid_on, "advance_stage")
	sy_on.advance_or_launch(0, vid_on, "advance_stage")
	sy_on.advance_or_launch(0, vid_on, "launch")
	var blk_on := sy_on.naval_blockade(0, vid_on, 1002, "impose")

	sy_off.apply_knobs({"systems.naval": false})
	var k_off := sy_off.lay_keel(0, dy_id, "knarr_longship", "seasoned_oak", "HMS Blocked")
	sy_on.apply_knobs({"systems.naval": false})
	var blk_off := sy_on.naval_blockade(0, vid_on, 1002, "tick_pressure")
	u.check(not bool(k_off.get("ok", true)) and String(k_off.get("error", "")) == "naval_disabled"
		and not bool(blk_off.get("ok", true)) and String(blk_off.get("error", "")) == "naval_disabled"
		and sy_off.vessels.is_empty()
		and bool(k_on.get("ok", false)) and bool(blk_on.get("ok", false)),
		"systems.naval=false gates ShipyardArmadaSim lay_keel & naval_blockade cleanly")

	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(final_orphans - baseline_orphans == 0,
		"zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))
	quit(u.finish())
