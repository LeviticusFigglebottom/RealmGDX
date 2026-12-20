extends SceneTree
## Wave 10C Headless Config-Reach Proof Suite: Culture, Biomes & World-Depth (+13 Knobs).
##
## Proves all 13 Wave 10C live runtime config knobs visibly and deterministically change
## simulation outputs across non-default values, while preserving 100% backward compatibility
## and byte-identical defaults when overrides are empty or omitted, with zero orphan nodes leaked.
##
## Run headless (never --quit):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/config_live/test_config_live_wave10_culture_biomes_world.gd

const U := preload("res://people/tests/t_util.gd")

const WAVE10C_KEYS: Array[String] = [
	"biomes.quirk_intensity",
	"biomes.dynamic_overlays",
	"settlement.firebreak_density",
	"settlement.walls_threshold",
	"economy.goods_set",
	"settlement.seat_grandeur",
	"content.ruin_frequency",
	"content.history_marks",
	"culture.lore_variety",
	"culture.border_blend",
	"culture.holiday_density",
	"culture.minor_observances",
	"combat.arms_level",
]


class _FakeFireSim extends RefCounted:
	func blame_histogram(_a: Vector3i, _b: Vector3i) -> PackedInt32Array:
		var h := PackedInt32Array()
		h.resize(BlameTable.LAST + 1)
		return h


class _FakeFireRegion extends MatterRegion:
	var spots: Array = []
	var paint_calls: Array[Dictionary] = []

	func hot_spots(_max_n := 64) -> Array:
		return spots

	func begin_act(_actor_id: int, _act: StringName, _event: int = 0) -> int:
		return 1

	func paint(_slot: int, center: Vector3, radius_cells: float, material: String, _replace_solids := false, _fixed := false) -> int:
		var cells := maxi(1, int(round((4.0 / 3.0) * PI * radius_cells * radius_cells * radius_cells)))
		paint_calls.append({"center": center, "radius": radius_cells, "material": material, "cells": cells})
		return cells


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _make_fire_rig(firebreak_density: float) -> Dictionary:
	var reg := _FakeFireRegion.new()
	reg.sim = _FakeFireSim.new()
	reg.blame = BlameTable.new()
	var deeds := MatterDeeds.new()
	var watch := MatterWatch.new(reg, deeds)
	var actors := MatterActors.new(reg)
	var fire := FireResponse.new(reg, watch, actors, deeds)
	fire.response_delay_s = 0.0
	fire.drive_bodies = true
	fire.add_water_source(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0))
	actors.register(101, Vector3(0.2, 0.0, 0.0))
	fire.add_responder(101, {"bold": 80, "role": &"fire_warden"})
	if not is_equal_approx(firebreak_density, -1.0):
		fire.apply_knobs({"settlement.firebreak_density": firebreak_density})
	reg.spots = [{pos = Vector3(1.8, 0.5, 0.0), cell = Vector3i(28, 8, 0), w = 6.0, color = Color(1.0, 0.55, 0.15)}]
	for _k in 30:
		watch.step()
	return {"region": reg, "watch": watch, "actors": actors, "deeds": deeds, "fire": fire}


func _make_economy_world(seed_val: int) -> WorldSilhouettes:
	var ws := WorldSilhouettes.new(seed_val)
	ws.settlements[101] = {
		"id": 101,
		"name": "Stonehaven",
		"tier": 3,
		"owner": 1,
		"has_walls": true,
		"has_counting_house": true,
		"besieged": false,
		"grain_price": 1.2,
		"luxury_price": 22.0,
	}
	ws.settlements[102] = {
		"id": 102,
		"name": "Millbrook",
		"tier": 1,
		"owner": 1,
		"has_walls": false,
		"has_counting_house": false,
		"besieged": false,
		"grain_price": 1.0,
		"luxury_price": 20.0,
	}
	return ws


func _run() -> void:
	await process_frame
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("config_live_wave10_culture_biomes_world")

	# ==================================================================
	# 0. Sanity: all 13 Wave 10C keys exist in data/config/schema.json
	# ==================================================================
	var schema: Dictionary = DataRoot.load_json("config/schema.json")
	var defs := {}
	for kd: Variant in schema.get("knobs", []):
		if kd is Dictionary:
			defs[String((kd as Dictionary).get("key", ""))] = kd
	var missing_keys: Array[String] = []
	for k: String in WAVE10C_KEYS:
		if not defs.has(k):
			missing_keys.append(k)
	u.check(missing_keys.is_empty() and WAVE10C_KEYS.size() == 13,
		"all 13 Wave 10C keys are declared in data/config/schema.json", missing_keys)

	# ==================================================================
	# 1. WeatherClimateSim (2 keys):
	#    biomes.quirk_intensity, biomes.dynamic_overlays
	# ==================================================================
	var wc_raw := WeatherClimateSim.new(10101, "desert_dunes", 1440 * 120 + 720, true)
	var wc_empty := WeatherClimateSim.new(10101, "desert_dunes", 1440 * 120 + 720, true)
	wc_empty.apply_knobs({})
	u.check(wc_empty.state_hash() == wc_raw.state_hash(),
		"WeatherClimateSim.apply_knobs({}) is 100% bit-identical to default state_hash")

	# 1a. biomes.quirk_intensity (0.0 vs 1.0 vs 2.0 on desert_dunes & glacier)
	var wc_q0 := WeatherClimateSim.new(10102, "desert_dunes", 1440 * 120 + 720, true)
	var wc_q1 := WeatherClimateSim.new(10102, "desert_dunes", 1440 * 120 + 720, true)
	var wc_q2 := WeatherClimateSim.new(10102, "desert_dunes", 1440 * 120 + 720, true)
	var wc_q2_rep := WeatherClimateSim.new(10102, "desert_dunes", 1440 * 120 + 720, true)
	wc_q0.set_weather_override("clear", "Summer", 14)
	wc_q1.set_weather_override("clear", "Summer", 14)
	wc_q2.set_weather_override("clear", "Summer", 14)
	wc_q2_rep.set_weather_override("clear", "Summer", 14)
	wc_q0.apply_knobs({"biomes.quirk_intensity": 0.0})
	wc_q1.apply_knobs({"biomes.quirk_intensity": 1.0})
	wc_q2.apply_knobs({"biomes.quirk_intensity": 2.0})
	wc_q2_rep.apply_knobs({"biomes.quirk_intensity": 2.0})

	var qd0 := wc_q0.effective_biome_quirk_delta("desert_dunes", "Summer")
	var qd1 := wc_q1.effective_biome_quirk_delta("desert_dunes", "Summer")
	var qd2 := wc_q2.effective_biome_quirk_delta("desert_dunes", "Summer")
	var t0 := wc_q0.ambient_temp_dc
	var t1 := wc_q1.ambient_temp_dc
	var t2 := wc_q2.ambient_temp_dc
	var w0 := wc_q0.wind_speed_dkts
	var w1 := wc_q1.wind_speed_dkts
	var w2 := wc_q2.wind_speed_dkts
	var d0 := wc_q0.dune_drift_rate_bps
	var d1 := wc_q1.dune_drift_rate_bps
	var d2 := wc_q2.dune_drift_rate_bps

	u.check(int(qd0["temp_dc"]) == 0 and int(qd0["wind_dkts"]) == 0 and int(qd0["hazard_bps"]) == 0
		and int(qd1["temp_dc"]) > 0 and int(qd2["temp_dc"]) == int(qd1["temp_dc"]) * 2
		and int(qd2["hazard_bps"]) == int(qd1["hazard_bps"]) * 2
		and is_equal_approx(wc_q0.scale_biome_quirk_param(0.5, 1.0), 1.0)
		and is_equal_approx(wc_q1.scale_biome_quirk_param(0.5, 1.0), 0.5)
		and is_equal_approx(wc_q2.scale_biome_quirk_param(0.5, 1.0), 0.0)
		and t0 < t1 and t1 < t2 and w0 < w1 and w1 < w2 and d0 < d1 and d1 < d2
		and wc_q2.state_hash() == wc_q2_rep.state_hash(),
		"biomes.quirk_intensity scales desert quirk deltas & microclimate (temp %d<%d<%d dc, wind %d<%d<%d, dune %d<%d<%d)" % [
			t0, t1, t2, w0, w1, w2, d0, d1, d2])

	# 1b. biomes.dynamic_overlays (false static vs true deterministic spread & heal + persistence)
	var wc_ov_off := WeatherClimateSim.new(10103, "temperate_meadow", 1440 * 10 + 720, true)
	var wc_ov_on := WeatherClimateSim.new(10103, "temperate_meadow", 1440 * 10 + 720, true)
	var wc_ov_on_rep := WeatherClimateSim.new(10103, "temperate_meadow", 1440 * 10 + 720, true)
	wc_ov_off.apply_knobs({"biomes.dynamic_overlays": false})
	wc_ov_on.apply_knobs({"biomes.dynamic_overlays": true})
	wc_ov_on_rep.apply_knobs({"biomes.dynamic_overlays": true})
	for wsim: WeatherClimateSim in [wc_ov_off, wc_ov_on, wc_ov_on_rep]:
		wsim.register_biome_overlay("ov_blight_1", "blight", "temperate_meadow", 300, 4000)
		wsim.register_biome_overlay("ov_warscar_1", "warscar", "temperate_meadow", 450, 5000)
		wsim.step_day(14)
	var ovs_off := wc_ov_off.get_biome_overlays()
	var ovs_on := wc_ov_on.get_biome_overlays()
	var ov_step_off := wc_ov_off.step_dynamic_overlays(5)
	var wc_rt := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
	var wc_imp := wc_rt.import_state_dict(wc_ov_on.export_state_dict(true), true)
	u.check(int(ovs_off["ov_blight_1"]["radius_m"]) == 300 and int(ovs_off["ov_warscar_1"]["radius_m"]) == 450
		and not bool(ov_step_off["changed"])
		and int(ovs_on["ov_blight_1"]["radius_m"]) > 300 and int(ovs_on["ov_blight_1"]["severity_bps"]) > 4000
		and int(ovs_on["ov_warscar_1"]["radius_m"]) < 450 and int(ovs_on["ov_warscar_1"]["severity_bps"]) < 5000
		and wc_ov_on.state_hash() == wc_ov_on_rep.state_hash()
		and bool(wc_imp["ok"]) and wc_rt.state_hash() == wc_ov_on.state_hash() and wc_rt.knob_dynamic_overlays == true,
		"biomes.dynamic_overlays freezes at false (blight=300, warscar=450) & spreads/heals at true (blight=%d, warscar=%d)" % [
			int(ovs_on["ov_blight_1"]["radius_m"]), int(ovs_on["ov_warscar_1"]["radius_m"])])

	# ==================================================================
	# 2. FireResponse (1 key): settlement.firebreak_density
	# ==================================================================
	var fr_raw := _make_fire_rig(-1.0)
	var fr_0 := _make_fire_rig(0.0)
	var fr_1 := _make_fire_rig(1.0)
	var fr_2 := _make_fire_rig(2.0)
	var f_raw: FireResponse = fr_raw["fire"]
	var f_0: FireResponse = fr_0["fire"]
	var f_1: FireResponse = fr_1["fire"]
	var f_2: FireResponse = fr_2["fire"]
	var f_emp_res := f_raw.apply_knobs({})

	var wet_0 := f_0.wet_area(101, Vector3(2.0, 0.0, 0.0), 1.0)
	var wet_1 := f_1.wet_area(101, Vector3(2.0, 0.0, 0.0), 1.0)
	var wet_2 := f_2.wet_area(101, Vector3(2.0, 0.0, 0.0), 1.0)
	for _step_i in 120:
		f_0.step(0.1)
		f_1.step(0.1)
		f_2.step(0.1)
	var cells_0 := 0
	for t_rec: Dictionary in f_0.throw_log:
		cells_0 += int(t_rec["cells"])
	var cells_2 := 0
	for t_rec: Dictionary in f_2.throw_log:
		cells_2 += int(t_rec["cells"])
	u.check(bool(f_emp_res["ok"])
		and is_equal_approx(f_raw.effective_fetch_s(), FireResponse.FETCH_S)
		and is_equal_approx(f_raw.effective_throw_s(), FireResponse.THROW_S)
		and f_0.effective_fetch_s() > f_1.effective_fetch_s() and f_1.effective_fetch_s() > f_2.effective_fetch_s()
		and f_0.effective_throw_s() > f_1.effective_throw_s() and f_1.effective_throw_s() > f_2.effective_throw_s()
		and f_0.effective_water_source_quota(4) == 0 and f_1.effective_water_source_quota(4) == 4 and f_2.effective_water_source_quota(4) == 8
		and wet_0 < wet_1 and wet_1 < wet_2
		and f_2.throws > f_0.throws and cells_2 > cells_0,
		"settlement.firebreak_density speeds brigade & strengthens containment (throws 0.0=%d < 2.0=%d, wet %d<%d<%d)" % [
			f_0.throws, f_2.throws, wet_0, wet_1, wet_2])

	# ==================================================================
	# 3. M8EconomySiege (2 keys):
	#    settlement.walls_threshold, economy.goods_set
	# ==================================================================
	var ws_raw := _make_economy_world(10301)
	var ws_emp := _make_economy_world(10301)
	var ec_raw := M8EconomySiege.new(ws_raw, 10301)
	var ec_emp := M8EconomySiege.new(ws_emp, 10301)
	ec_emp.apply_knobs({})
	u.check(ec_emp.state_hash() == ec_raw.state_hash(),
		"M8EconomySiege.apply_knobs({}) is 100% bit-identical to default state_hash")

	# 3a. settlement.walls_threshold (0.1 vs 0.5 vs 0.9)
	var ec_wlo := M8EconomySiege.new(_make_economy_world(10302), 10302)
	var ec_wdef := M8EconomySiege.new(_make_economy_world(10302), 10302)
	var ec_whi := M8EconomySiege.new(_make_economy_world(10302), 10302)
	ec_wlo.apply_knobs({"settlement.walls_threshold": 0.1})
	ec_wdef.apply_knobs({"settlement.walls_threshold": 0.5})
	ec_whi.apply_knobs({"settlement.walls_threshold": 0.9})
	var ch_lo := ec_wlo.evaluate_fortification_charter(102, 0.25, true)
	var ch_def := ec_wdef.evaluate_fortification_charter(102, 0.25, true)
	var ch_hi := ec_whi.evaluate_fortification_charter(102, 0.70, true)
	var ch_hi_sev := ec_whi.evaluate_fortification_charter(102, 0.95, false)
	u.check(ec_wlo.should_authorize_walls(0.25) and not ec_wdef.should_authorize_walls(0.25)
		and ec_wdef.should_authorize_walls(0.70) and not ec_whi.should_authorize_walls(0.70)
		and ec_whi.should_authorize_walls(0.95)
		and bool(ch_lo["authorized"]) and bool(ch_lo["committed"]) and bool(ch_lo["has_walls"])
		and not bool(ch_def["authorized"]) and not bool(ch_def["has_walls"])
		and not bool(ch_hi["authorized"]) and bool(ch_hi_sev["authorized"]),
		"settlement.walls_threshold gates fortification charter (0.1 authorizes @0.25; 0.9 requires >=0.90)")

	# 3b. economy.goods_set (basic8 vs extended + save/load round-trip)
	var ec_g8 := M8EconomySiege.new(_make_economy_world(10303), 10303)
	var ec_gext := M8EconomySiege.new(_make_economy_world(10303), 10303)
	ec_g8.apply_knobs({"economy.goods_set": "basic8"})
	ec_gext.apply_knobs({"economy.goods_set": "extended", "settlement.walls_threshold": 0.2})
	var cat8 := ec_g8.active_goods_catalog()
	var cat_ext := ec_gext.active_goods_catalog()
	var q_spice_8 := ec_g8.quote_good_price(101, "spices")
	var q_spice_ext := ec_gext.quote_good_price(101, "spices")
	var snap_8 := ec_g8.compute_market_snapshot(101)
	var snap_ext := ec_gext.compute_market_snapshot(101)
	var ec_rt := M8EconomySiege.new(_make_economy_world(10303), 1)
	var ec_imp := ec_rt.from_save_dict(ec_gext.to_save_dict())
	u.check(cat8.size() == 8 and cat_ext.size() == 14
		and not ec_g8.is_good_available("spices") and ec_gext.is_good_available("spices")
		and ec_gext.is_good_available("glassware") and ec_gext.is_good_available("parchment")
		and not bool(q_spice_8["ok"]) and bool(q_spice_ext["ok"]) and float(q_spice_ext["price"]) > 0.0
		and not snap_8.has("specialty_prices") and snap_ext.has("specialty_prices")
		and bool(ec_imp["ok"]) and ec_rt.state_hash() == ec_gext.state_hash()
		and ec_rt.knob_economy_goods_set == "extended" and is_equal_approx(ec_rt.knob_settlement_walls_threshold, 0.2),
		"economy.goods_set switches basic8 (8) vs extended (14 specialty commodities) & round-trips losslessly")

	# ==================================================================
	# 4. NobleDynastySim (1 key): settlement.seat_grandeur
	# ==================================================================
	var nd_raw := NobleDynastySim.new(10401)
	var nd_emp := NobleDynastySim.new(10401)
	nd_emp.apply_knobs({})
	u.check(nd_emp.state_hash() == nd_raw.state_hash(),
		"NobleDynastySim.apply_knobs({}) is 100% bit-identical to default state_hash")

	var nd_0 := NobleDynastySim.new(10402)
	var nd_1 := NobleDynastySim.new(10402)
	var nd_2 := NobleDynastySim.new(10402)
	nd_0.apply_knobs({"settlement.seat_grandeur": 0.0})
	nd_1.apply_knobs({"settlement.seat_grandeur": 1.0})
	nd_2.apply_knobs({"settlement.seat_grandeur": 2.0})
	var hid_0 := 0
	var hid_2 := 0
	for nd_s: NobleDynastySim in [nd_0, nd_1, nd_2]:
		nd_s.join_slot(0, 7001, "Duke Aldric", 12000, "imperial")
		var hres := nd_s.register_house({"name": "House Valen", "culture_id": "imperial", "owner_slot": 0, "treasury_cp": 1500, "prestige_bp": 4000})
		if nd_s == nd_0:
			hid_0 = int(hres["house_id"])
		elif nd_s == nd_2:
			hid_2 = int(hres["house_id"])
	var p0 := nd_0.seat_upgrade_plan(1, 5000)
	var p1 := nd_1.seat_upgrade_plan(1, 5000)
	var p2 := nd_2.seat_upgrade_plan(1, 5000)
	var u0_t1 := nd_0.upgrade_seat_of_power(0, hid_0)
	var u0_t2 := nd_0.upgrade_seat_of_power(0, hid_0)  # capped at tier 1 for seat_grandeur=0.0!
	var u2_t1 := nd_2.upgrade_seat_of_power(0, hid_2)
	var u2_t2 := nd_2.upgrade_seat_of_power(0, hid_2)
	var u2_t3 := nd_2.upgrade_seat_of_power(0, hid_2)
	var u2_t4 := nd_2.upgrade_seat_of_power(0, hid_2)
	var nd_rt := NobleDynastySim.new(1)
	var nd_imp := nd_rt.import_state_dict(nd_2.export_state_dict())
	u.check(nd_0.max_seat_grandeur_tier() == 1 and nd_1.max_seat_grandeur_tier() == 3 and nd_2.max_seat_grandeur_tier() == 4
		and int(p0["effective_cost_cp"]) > int(p1["effective_cost_cp"]) and int(p1["effective_cost_cp"]) > int(p2["effective_cost_cp"])
		and int(p0["effective_upgrade_days"]) > int(p1["effective_upgrade_days"]) and int(p1["effective_upgrade_days"]) > int(p2["effective_upgrade_days"])
		and nd_0.treasury_to_prestige_bp(1000) < nd_1.treasury_to_prestige_bp(1000) and nd_1.treasury_to_prestige_bp(1000) < nd_2.treasury_to_prestige_bp(1000)
		and bool(u0_t1["ok"]) and int(u0_t1["coin_drift_cp"]) == 0 and not bool(u0_t2["ok"])
		and bool(u2_t1["ok"]) and bool(u2_t2["ok"]) and bool(u2_t3["ok"]) and bool(u2_t4["ok"])
		and int(u2_t1["prestige_gain_bp"]) > int(u0_t1["prestige_gain_bp"])
		and bool(nd_imp["ok"]) and nd_rt.state_hash() == nd_2.state_hash() and is_equal_approx(nd_rt.knob_settlement_seat_grandeur, 2.0),
		"settlement.seat_grandeur caps hall tier & scales cost/speed/prestige (0.0 cap=%d cost=%d vs 2.0 cap=%d cost=%d)" % [
			nd_0.max_seat_grandeur_tier(), int(p0["effective_cost_cp"]), nd_2.max_seat_grandeur_tier(), int(p2["effective_cost_cp"])])

	# ==================================================================
	# 5. SiteDungeonRoster (1 key): content.ruin_frequency
	# ==================================================================
	var base_knobs := DungeonRoster.resolve_knobs({})
	var atlas := {
		"seed": 10501,
		"year": 240,
		"realms": [{"id": 1, "culture_id": "hearthfolk"}],
		"settlements": [{"id": 501, "name": "Oakhaven", "x": 0, "z": 0, "owner": 1, "culture_id": "hearthfolk", "founding_reason": "crossroads", "kind_id": "village"}],
		"sites": [
			{"id": "ruin_a", "kind": "dungeon", "origin": "ruined_tower", "ruin": true, "optional": true, "x": 60, "z": 40, "biome": "mixed_forest", "realm": 1, "near": 501, "depth_tier": 2, "plan_seed": 50101},
			{"id": "ruin_b", "kind": "dungeon", "origin": "abandoned_hold", "ruin": true, "optional": true, "x": -80, "z": 90, "biome": "pine_upland", "realm": 1, "near": 501, "depth_tier": 3, "plan_seed": 50102},
			{"id": "lair_core", "kind": "lair", "required": true, "x": 120, "z": -50, "biome": "mixed_forest", "realm": 1, "near": 501, "depth_tier": 2, "plan_seed": 50103},
		],
	}
	var ros_raw := SiteDungeonRoster.from_atlas(atlas, base_knobs)
	var k_ruin_0 := base_knobs.duplicate(true); k_ruin_0["content.ruin_frequency"] = 0.0
	var k_ruin_1 := base_knobs.duplicate(true); k_ruin_1["content.ruin_frequency"] = 1.0
	var k_ruin_25 := base_knobs.duplicate(true); k_ruin_25["content.ruin_frequency"] = 2.5
	var ros_0 := SiteDungeonRoster.from_atlas(atlas, k_ruin_0)
	var ros_1 := SiteDungeonRoster.from_atlas(atlas, k_ruin_1)
	var ros_25 := SiteDungeonRoster.from_atlas(atlas, k_ruin_25)
	var ros_25_rep := SiteDungeonRoster.from_atlas(atlas, k_ruin_25)
	var n_r0 := (ros_0["plans_by_site_id"] as Dictionary).size()
	var n_r1 := (ros_1["plans_by_site_id"] as Dictionary).size()
	var n_r25 := (ros_25["plans_by_site_id"] as Dictionary).size()
	u.check(String(ros_1["digest"]) == String(ros_raw["digest"])
		and n_r0 == 1 and n_r1 == 3 and n_r25 > n_r1
		and not (ros_0["plans_by_site_id"] as Dictionary).has("ruin_a")
		and (ros_0["plans_by_site_id"] as Dictionary).has("lair_core")
		and String(ros_25["digest"]) == String(ros_25_rep["digest"]),
		"content.ruin_frequency scales abandoned-ruin roster deterministically (0.0=%d < 1.0=%d < 2.5=%d)" % [n_r0, n_r1, n_r25])

	# ==================================================================
	# 6. SiteDungeonStory (1 key): content.history_marks
	# ==================================================================
	var plan_sample: Dictionary = (ros_1["plans_by_site_id"] as Dictionary)["ruin_a"].duplicate(true)
	plan_sample["era_layers"] = [
		{"era": "builder", "culture": "hearthfolk", "years_ago": 320, "style": "stone"},
		{"era": "breach", "culture": "", "cause": "collapse", "years_ago": 85, "event": "sacked", "year": 155},
	]
	var near_sample: Dictionary = (ros_1["near_by_site_id"] as Dictionary)["ruin_a"]
	var el_raw := SiteDungeonStory.era_lines(plan_sample, near_sample)
	var el_def := SiteDungeonStory.era_lines(plan_sample, near_sample, {"content.history_marks": 1.0})
	var el_0 := SiteDungeonStory.era_lines(plan_sample, near_sample, {"content.history_marks": 0.0})
	var el_2 := SiteDungeonStory.era_lines(plan_sample, near_sample, {"content.history_marks": 2.0})
	var hk_raw := SiteDungeonStory.hooks(plan_sample, near_sample)
	var hk_def := SiteDungeonStory.hooks(plan_sample, near_sample, {"content.history_marks": 1.0})
	var hk_0 := SiteDungeonStory.hooks(plan_sample, near_sample, {"content.history_marks": 0.0})
	var hk_2 := SiteDungeonStory.hooks(plan_sample, near_sample, {"content.history_marks": 2.0})

	var mark_in := {
		"marks": [
			{"kind": "siege", "intensity": 0.8, "tag": "scar:siege"},
			{"kind": "fire", "intensity": 0.6, "tag": "scar:fire"},
		],
		"scar_tags": ["scar:siege", "scar:fire"],
	}
	var m_0 := SiteDungeonStory.apply_history_marks(mark_in, {"content.history_marks": 0.0})
	var m_1 := SiteDungeonStory.apply_history_marks(mark_in, {"content.history_marks": 1.0})
	var m_2 := SiteDungeonStory.apply_history_marks(mark_in, {"content.history_marks": 2.0})
	u.check(el_def == el_raw and RealmRng.hash_variant(hk_def) == RealmRng.hash_variant(hk_raw)
		and bool(m_0["rebuilt_seamlessly"]) and is_zero_approx(float(m_0["scar_intensity"]))
		and (m_0["scar_tags"] as Array).is_empty() and (m_0["inscription_hooks"] as Array).is_empty()
		and is_equal_approx(float(m_2["scar_intensity"]), float(m_1["scar_intensity"]) * 2.0)
		and (m_2["inscription_hooks"] as Array).size() > (m_1["inscription_hooks"] as Array).size()
		and el_0.size() < el_def.size() and el_2.size() > el_def.size()
		and bool((hk_0["history_marks"] as Dictionary)["rebuilt_seamlessly"])
		and ((hk_2["history_marks"] as Dictionary)["inscription_hooks"] as Array).size() >= 2,
		"content.history_marks strips scars at 0.0 (lines=%d) & doubles scars/inscriptions at 2.0 (lines=%d vs 1.0=%d)" % [
			el_0.size(), el_2.size(), el_def.size()])

	# ==================================================================
	# 7. ReligionMythsSim (1 key): culture.lore_variety
	# ==================================================================
	var rm_raw := ReligionMythsSim.new(10701)
	var rm_emp := ReligionMythsSim.new(10701)
	rm_emp.apply_knobs({})
	rm_raw.found_faith("Order of Dawn", "hearthfolk", {"charity": 50, "zeal": 20})
	rm_emp.found_faith("Order of Dawn", "hearthfolk", {"charity": 50, "zeal": 20})
	u.check(rm_emp.state_hash() == rm_raw.state_hash(),
		"ReligionMythsSim.apply_knobs({}) is 100% bit-identical to default state_hash")

	var rm_0a := ReligionMythsSim.new(10702)
	var rm_0b := ReligionMythsSim.new(99999)
	var rm_1 := ReligionMythsSim.new(10702)
	var rm_2 := ReligionMythsSim.new(10702)
	var rm_2_rep := ReligionMythsSim.new(10702)
	rm_0a.apply_knobs({"culture.lore_variety": 0.0})
	rm_0b.apply_knobs({"culture.lore_variety": 0.0})
	rm_1.apply_knobs({"culture.lore_variety": 1.0})
	rm_2.apply_knobs({"culture.lore_variety": 2.0})
	rm_2_rep.apply_knobs({"culture.lore_variety": 2.0})

	var f0a := int(rm_0a.found_faith("Hearth Canon", "hearthfolk", {"charity": 60, "zeal": 10}, {"structure": "pantheon"})["faith_id"])
	var f0b := int(rm_0b.found_faith("Hearth Canon", "hearthfolk", {"charity": 60, "zeal": 10}, {"structure": "pantheon"})["faith_id"])
	var f1 := int(rm_1.found_faith("Hearth Canon", "hearthfolk", {"charity": 60, "zeal": 10}, {"structure": "pantheon"})["faith_id"])
	var f2 := int(rm_2.found_faith("Hearth Canon", "hearthfolk", {"charity": 60, "zeal": 10}, {"structure": "pantheon"})["faith_id"])
	var f2r := int(rm_2_rep.found_faith("Hearth Canon", "hearthfolk", {"charity": 60, "zeal": 10}, {"structure": "pantheon"})["faith_id"])
	var my_0a := rm_0a.generate_creation_myth(f0a)
	var my_0b := rm_0b.generate_creation_myth(f0b)
	var my_1 := rm_1.generate_creation_myth(f1)
	var my_2 := rm_2.generate_creation_myth(f2)
	var my_2r := rm_2_rep.generate_creation_myth(f2r)

	var div_sum_0 := 0
	var div_sum_1 := 0
	var div_sum_2 := 0
	var div_sum_2r := 0
	for sid_m in range(701, 717):
		div_sum_0 += int(rm_0a.retell_myth(int(my_0a["myth_id"]), sid_m, 2)["divergence_count"])
		div_sum_1 += int(rm_1.retell_myth(int(my_1["myth_id"]), sid_m, 2)["divergence_count"])
		div_sum_2 += int(rm_2.retell_myth(int(my_2["myth_id"]), sid_m, 2)["divergence_count"])
		div_sum_2r += int(rm_2_rep.retell_myth(int(my_2r["myth_id"]), sid_m, 2)["divergence_count"])

	var rm_rt := ReligionMythsSim.new(1)
	var rm_imp := rm_rt.import_state_dict(rm_2.export_state_dict(true), true)
	u.check((my_0a["myth"] as Dictionary)["beats"] == (my_0b["myth"] as Dictionary)["beats"]
		and div_sum_0 == 0 and div_sum_1 > 0 and div_sum_2 > div_sum_1 and div_sum_2 == div_sum_2r
		and bool(rm_imp["ok"]) and rm_rt.state_hash() == rm_2.state_hash() and is_equal_approx(rm_rt.knob_culture_lore_variety, 2.0),
		"culture.lore_variety anchors myths at 0.0 (div=%d) & drives heterodox retellings (1.0=%d < 2.0=%d)" % [
			div_sum_0, div_sum_1, div_sum_2])

	# ==================================================================
	# 8. NotablesV2Sim (1 key): culture.border_blend
	# ==================================================================
	var nb_raw := NotablesV2Sim.new(10801)
	var nb_emp := NotablesV2Sim.new(10801)
	nb_emp.apply_knobs({})
	nb_raw.seed_synthetic_fixture("imperial_succession")
	nb_emp.seed_synthetic_fixture("imperial_succession")
	u.check(nb_emp.state_hash() == nb_raw.state_hash(),
		"NotablesV2Sim.apply_knobs({}) preserves bit-identical default state_hash with border_blend")

	var nb_b0 := NotablesV2Sim.new(10802)
	var nb_bdef := NotablesV2Sim.new(10802)
	var nb_b1 := NotablesV2Sim.new(10802)
	var nb_b1_rep := NotablesV2Sim.new(10802)
	nb_b0.apply_knobs({"culture.border_blend": 0.0})
	nb_bdef.apply_knobs({"culture.border_blend": 0.25})
	nb_b1.apply_knobs({"culture.border_blend": 1.0})
	nb_b1_rep.apply_knobs({"culture.border_blend": 1.0})
	var blend_0 := 0
	var blend_def := 0
	var blend_1 := 0
	var blend_1_rep := 0
	var name_diff_ok := true
	for tag_i in range(8001, 8081):
		var r0 := nb_b0.resolve_border_culture("hearthfolk", "fjordfolk", tag_i)
		var rd := nb_bdef.resolve_border_culture("hearthfolk", "fjordfolk", tag_i)
		var r1 := nb_b1.resolve_border_culture("hearthfolk", "fjordfolk", tag_i)
		var r1r := nb_b1_rep.resolve_border_culture("hearthfolk", "fjordfolk", tag_i)
		if bool(r0["blended"]): blend_0 += 1
		if bool(rd["blended"]): blend_def += 1
		if bool(r1["blended"]): blend_1 += 1
		if bool(r1r["blended"]): blend_1_rep += 1
		if String(r0["household_name"]) == String(r1["household_name"]):
			name_diff_ok = false
	nb_b1.seed_synthetic_fixture("imperial_succession")
	var nb_rt := NotablesV2Sim.new(1)
	var nb_imp := nb_rt.from_save_dict(nb_b1.to_save_dict())
	u.check(blend_0 == 0 and blend_def > 0 and blend_def < 80 and blend_1 == 80 and blend_1 == blend_1_rep and name_diff_ok
		and bool(nb_imp["ok"]) and nb_rt.state_hash() == nb_b1.state_hash() and is_equal_approx(nb_rt.knob_border_blend, 1.0),
		"culture.border_blend governs border household culture/names (0.0=%d/80, 0.25=%d/80, 1.0=%d/80)" % [
			blend_0, blend_def, blend_1])

	# ==================================================================
	# 9. FestivalTourneySim (2 keys):
	#    culture.holiday_density, culture.minor_observances
	# ==================================================================
	var ft_raw := FestivalTourneySim.new(10901, 1440 * 45)
	var ft_emp := FestivalTourneySim.new(10901, 1440 * 45)
	ft_emp.apply_knobs({})
	ft_raw.sync_season_from_tick(1440 * 45, 1001, "Harrow Ford")
	ft_emp.sync_season_from_tick(1440 * 45, 1001, "Harrow Ford")
	u.check(ft_emp.state_hash() == ft_raw.state_hash(),
		"FestivalTourneySim.apply_knobs({}) is 100% bit-identical to default state_hash")

	# 9a. culture.holiday_density (0.0 vs 1.0 vs 2.0)
	var ft_h0 := FestivalTourneySim.new(10902, 1440 * 45)
	var ft_h1 := FestivalTourneySim.new(10902, 1440 * 45)
	var ft_h2 := FestivalTourneySim.new(10902, 1440 * 45)
	var ft_h2_rep := FestivalTourneySim.new(10902, 1440 * 45)
	ft_h0.apply_knobs({"culture.holiday_density": 0.0})
	ft_h1.apply_knobs({"culture.holiday_density": 1.0})
	ft_h2.apply_knobs({"culture.holiday_density": 2.0})
	ft_h2_rep.apply_knobs({"culture.holiday_density": 2.0})
	var hol_0 := ft_h0.scheduled_holidays_for_year(3, 1001)
	var hol_1 := ft_h1.scheduled_holidays_for_year(3, 1001)
	var hol_2 := ft_h2.scheduled_holidays_for_year(3, 1001)
	var hol_2r := ft_h2_rep.scheduled_holidays_for_year(3, 1001)
	var all_core_0 := true
	for h_d: Dictionary in hol_0:
		if not bool(h_d["core"]):
			all_core_0 = false
	var sf_0 := ft_h0.sync_season_from_tick(1440 * 120, 1001, "Harrow Ford")
	var sf_1 := ft_h1.sync_season_from_tick(1440 * 120, 1001, "Harrow Ford")
	var sf_2 := ft_h2.sync_season_from_tick(1440 * 120, 1001, "Harrow Ford")
	u.check(hol_0.size() == 4 and all_core_0 and hol_1.size() == 8 and hol_2.size() == 12
		and RealmRng.hash_variant(hol_2) == RealmRng.hash_variant(hol_2r)
		and int((sf_0["festival"] as Dictionary)["market_trade_bps"]) < int((sf_1["festival"] as Dictionary)["market_trade_bps"])
		and int((sf_1["festival"] as Dictionary)["market_trade_bps"]) < int((sf_2["festival"] as Dictionary)["market_trade_bps"]),
		"culture.holiday_density scales annual holidays (0.0=%d core-only, 1.0=%d, 2.0=%d) & festival surge" % [
			hol_0.size(), hol_1.size(), hol_2.size()])

	# 9b. culture.minor_observances (0.0 vs 1.0 vs 2.0 + save/load round-trip)
	var ft_m0 := FestivalTourneySim.new(10903, 1440 * 45)
	var ft_m1 := FestivalTourneySim.new(10903, 1440 * 45)
	var ft_m2 := FestivalTourneySim.new(10903, 1440 * 45)
	ft_m0.apply_knobs({"culture.minor_observances": 0.0})
	ft_m1.apply_knobs({"culture.minor_observances": 1.0})
	ft_m2.apply_knobs({"culture.minor_observances": 2.0, "culture.holiday_density": 1.75})
	var mo_0 := ft_m0.minor_observances_for_season(1001, "Spring", 120)
	var mo_1 := ft_m1.minor_observances_for_season(1001, "Spring", 120)
	var mo_2 := ft_m2.minor_observances_for_season(1001, "Spring", 120)
	var ft_rt := FestivalTourneySim.new(1, 1440)
	var ft_imp := ft_rt.import_state_dict(ft_m2.export_state_dict(true), true)
	u.check(int(mo_0["observance_count"]) == 0 and int(mo_0["total_crowd"]) == 0
		and int(mo_1["observance_count"]) == 3 and int(mo_1["total_crowd"]) > 0
		and int(mo_2["observance_count"]) == 6 and int(mo_2["events_per_season"]) > int(mo_1["events_per_season"])
		and int(mo_2["total_crowd"]) > int(mo_1["total_crowd"]) * 2
		and bool(ft_imp["ok"]) and ft_rt.state_hash() == ft_m2.state_hash()
		and is_equal_approx(ft_rt.knob_culture_minor_observances, 2.0) and is_equal_approx(ft_rt.knob_culture_holiday_density, 1.75),
		"culture.minor_observances scales local cadence & crowds (0.0=%d/0, 1.0=%d/%d, 2.0=%d/%d)" % [
			int(mo_0["observance_count"]), int(mo_1["observance_count"]), int(mo_1["total_crowd"]),
			int(mo_2["observance_count"]), int(mo_2["total_crowd"])])

	# ==================================================================
	# 10. M9ArmourMaterials (1 key): combat.arms_level
	# ==================================================================
	var am_raw := M9ArmourMaterials.new()
	var am_emp := M9ArmourMaterials.new()
	am_raw.register_slot(0)
	am_emp.register_slot(0)
	am_emp.apply_knobs({})
	u.check(am_emp.state_hash() == am_raw.state_hash(),
		"M9ArmourMaterials.apply_knobs({}) is 100% bit-identical to default state_hash")

	var am_0 := M9ArmourMaterials.new()
	var am_1 := M9ArmourMaterials.new()
	var am_15 := M9ArmourMaterials.new()
	var am_2 := M9ArmourMaterials.new()
	am_0.apply_knobs({"combat.arms_level": 0.0})
	am_1.apply_knobs({"combat.arms_level": 1.0})
	am_15.apply_knobs({"combat.arms_level": 1.5})
	am_2.apply_knobs({"combat.arms_level": 2.0})
	for a_s: M9ArmourMaterials in [am_0, am_1, am_15, am_2]:
		a_s.register_slot(0)
	var eq_0 := am_0.equip_commoner_levy(0, 55, 11001)
	var eq_1 := am_1.equip_commoner_levy(0, 55, 11001)
	var eq_15 := am_15.equip_commoner_levy(0, 55, 11001)
	var eq_2 := am_2.equip_commoner_levy(0, 55, 11001)
	var pr_0: Dictionary = eq_0["profile"]
	var pr_1: Dictionary = eq_1["profile"]
	var pr_15: Dictionary = eq_15["profile"]
	var pr_2: Dictionary = eq_2["profile"]
	var hit_0 := am_0.mitigate_physical(0, "torso", {"cut": 30.0, "pierce": 20.0}, 0.0, false)
	var hit_1 := am_1.mitigate_physical(0, "torso", {"cut": 30.0, "pierce": 20.0}, 0.0, false)
	var hit_15 := am_15.mitigate_physical(0, "torso", {"cut": 30.0, "pierce": 20.0}, 0.0, false)
	var hit_2 := am_2.mitigate_physical(0, "torso", {"cut": 30.0, "pierce": 20.0}, 0.0, false)
	var am_rt := M9ArmourMaterials.new()
	var am_imp := am_rt.from_dict(am_15.to_dict())
	u.check(String(pr_0["tier"]) == "unarmed" and not bool(pr_0["armed"]) and String(pr_0["primary_material"]) == "cloth"
		and String(pr_1["tier"]) == "town_levy" and bool(pr_1["armed"])
		and String(pr_15["tier"]) == "frontier_levy" and String(pr_15["primary_construction"]) == "con.mail" and String(pr_15["primary_material"]) == "iron"
		and String(pr_2["tier"]) == "heavy_retinue" and String(pr_2["primary_material"]) == "steel"
		and float(pr_0["armor_rating"]) < float(pr_1["armor_rating"])
		and float(pr_1["armor_rating"]) < float(pr_15["armor_rating"])
		and float(pr_15["armor_rating"]) < float(pr_2["armor_rating"])
		and float(hit_0["final_damage"]) > float(hit_1["final_damage"])
		and float(hit_1["final_damage"]) > float(hit_15["final_damage"])
		and float(hit_15["final_damage"]) > float(hit_2["final_damage"])
		and bool(am_imp["ok"]) and am_rt.state_hash() == am_15.state_hash() and is_equal_approx(am_rt.knob_combat_arms_level, 1.5),
		"combat.arms_level scales levy gear & mitigation (dmg 0.0=%.1f > 1.0=%.1f > 1.5=%.1f > 2.0=%.1f)" % [
			float(hit_0["final_damage"]), float(hit_1["final_damage"]), float(hit_15["final_damage"]), float(hit_2["final_damage"])])

	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(final_orphans - baseline_orphans == 0,
		"zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))
	quit(u.finish())
