class_name FarmingFishingSim
extends RefCounted
## M11 Seasonal Farming & Fishing simulation (GAME_PLAN §6 M11, GAPS G-2 & G-4).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!
## All state is keyed by valid `player_slot: int` (0..254).
## Uses canonical `RealmRng` streams (`STREAM_PLR_FARM`, `STREAM_PLR_GATHER`) and
## `DataRoot` biome data (`data/biomes/*.json`).

const SCHEMA_VERSION := 1
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360

const SEASON_TEMP_DELTA := {
	"spring": 0.0,
	"summer": 8.0,
	"autumn": -2.5,
	"winter": -15.0,
}

## Seasonal crops (core goods_tag + growth + frost/moisture sensitivity).
const CROPS := {
	"wheat": {
		"name": "Golden Wheat",
		"goods_tag": "grain",
		"preferred_seasons": ["spring", "summer", "autumn"],
		"min_temp_c": 3.0,
		"frost_sensitive": true,
		"growth_days": 8,
		"base_yield": 6,
		"water_need": 0.45,
		"value_cp": 12,
	},
	"turnip": {
		"name": "Root Turnip",
		"goods_tag": "food",
		"preferred_seasons": ["spring", "autumn"],
		"min_temp_c": -1.0,
		"frost_sensitive": false,
		"growth_days": 5,
		"base_yield": 7,
		"water_need": 0.40,
		"value_cp": 8,
	},
	"barley": {
		"name": "Malt Barley",
		"goods_tag": "grain",
		"preferred_seasons": ["spring", "summer"],
		"min_temp_c": 4.0,
		"frost_sensitive": true,
		"growth_days": 7,
		"base_yield": 7,
		"water_need": 0.38,
		"value_cp": 10,
	},
	"flax": {
		"name": "Meadow Flax",
		"goods_tag": "cloth",
		"preferred_seasons": ["spring", "summer"],
		"min_temp_c": 6.0,
		"frost_sensitive": true,
		"growth_days": 9,
		"base_yield": 5,
		"water_need": 0.50,
		"value_cp": 18,
	},
	"winter_rye": {
		"name": "Winter Rye",
		"goods_tag": "grain",
		"preferred_seasons": ["autumn", "winter", "spring"],
		"min_temp_c": -10.0,
		"frost_sensitive": false,
		"growth_days": 10,
		"base_yield": 5,
		"water_need": 0.35,
		"value_cp": 14,
	},
	"moonherb": {
		"name": "Moonleaf Herb",
		"goods_tag": "reagent",
		"preferred_seasons": ["spring", "autumn"],
		"min_temp_c": 2.0,
		"frost_sensitive": true,
		"growth_days": 6,
		"base_yield": 3,
		"water_need": 0.60,
		"value_cp": 35,
	},
}

## Fishing gear profiles (rod/lure/net/trap).
const FISHING_GEAR := {
	"rod_worm": {"name": "Hazel Rod & Worm", "catch_mult": 1.00, "trophy_mult": 1.00, "min_qty": 1, "max_qty": 1, "stamina_cost": 6.0},
	"rod_fly": {"name": "Silk Fly Rod", "catch_mult": 1.15, "trophy_mult": 1.35, "min_qty": 1, "max_qty": 1, "stamina_cost": 8.0},
	"rod_lure": {"name": "Brass Spoon Lure", "catch_mult": 1.25, "trophy_mult": 1.60, "min_qty": 1, "max_qty": 2, "stamina_cost": 9.0},
	"cast_net": {"name": "Weighted Cast Net", "catch_mult": 1.35, "trophy_mult": 0.85, "min_qty": 2, "max_qty": 4, "stamina_cost": 14.0},
	"trap_basket": {"name": "Wicker Eel Creel", "catch_mult": 0.95, "trophy_mult": 0.90, "min_qty": 1, "max_qty": 3, "stamina_cost": 5.0},
}

## Water-body fish tables with seasonal availability and base weights.
const FISH_TABLES := {
	"river": [
		{"id": "brook_trout", "name": "Brook Trout", "weight": 4.0, "base_kg": 1.1, "value_cp": 14, "seasons": ["spring", "summer", "autumn"]},
		{"id": "silver_dace", "name": "Silver Dace", "weight": 5.0, "base_kg": 0.5, "value_cp": 7, "seasons": ["spring", "summer", "autumn", "winter"]},
		{"id": "river_eel", "name": "River Eel", "weight": 2.4, "base_kg": 1.4, "value_cp": 18, "seasons": ["summer", "autumn"]},
		{"id": "golden_carp", "name": "Golden Carp", "weight": 1.4, "base_kg": 2.6, "value_cp": 28, "seasons": ["spring", "summer"]},
	],
	"lake": [
		{"id": "lake_perch", "name": "Lake Perch", "weight": 4.5, "base_kg": 0.9, "value_cp": 11, "seasons": ["spring", "summer", "autumn", "winter"]},
		{"id": "reed_pike", "name": "Reed Pike", "weight": 2.8, "base_kg": 2.9, "value_cp": 24, "seasons": ["spring", "summer", "autumn"]},
		{"id": "moonbeam_bream", "name": "Moonbeam Bream", "weight": 2.2, "base_kg": 1.3, "value_cp": 19, "seasons": ["spring", "autumn"]},
		{"id": "giant_sturgeon", "name": "Giant Sturgeon", "weight": 0.9, "base_kg": 6.5, "value_cp": 55, "seasons": ["summer", "autumn"]},
	],
	"coast": [
		{"id": "sea_herring", "name": "Sea Herring", "weight": 5.2, "base_kg": 0.6, "value_cp": 9, "seasons": ["spring", "summer", "autumn", "winter"]},
		{"id": "salt_cod", "name": "Salt Cod", "weight": 3.4, "base_kg": 3.2, "value_cp": 26, "seasons": ["autumn", "winter", "spring"]},
		{"id": "silver_mackerel", "name": "Silver Mackerel", "weight": 3.6, "base_kg": 1.0, "value_cp": 15, "seasons": ["summer", "autumn"]},
		{"id": "crimson_snapper", "name": "Crimson Snapper", "weight": 1.3, "base_kg": 2.4, "value_cp": 38, "seasons": ["summer", "spring"]},
	],
	"fen": [
		{"id": "mud_catfish", "name": "Mud Catfish", "weight": 4.2, "base_kg": 2.3, "value_cp": 16, "seasons": ["spring", "summer", "autumn"]},
		{"id": "bog_loach", "name": "Bog Loach", "weight": 4.8, "base_kg": 0.4, "value_cp": 6, "seasons": ["spring", "summer", "autumn", "winter"]},
		{"id": "lantern_eel", "name": "Lantern Eel", "weight": 1.6, "base_kg": 1.5, "value_cp": 32, "seasons": ["autumn", "winter"]},
	],
	"cold": [
		{"id": "frost_char", "name": "Frost Char", "weight": 4.0, "base_kg": 1.5, "value_cp": 22, "seasons": ["spring", "summer", "autumn", "winter"]},
		{"id": "ice_salmon", "name": "Ice Salmon", "weight": 2.6, "base_kg": 3.8, "value_cp": 36, "seasons": ["spring", "autumn"]},
		{"id": "whitefish", "name": "Silver Whitefish", "weight": 4.5, "base_kg": 1.0, "value_cp": 14, "seasons": ["spring", "summer", "autumn", "winter"]},
	],
}

var world_seed: int = 1
var farm_variance: float = 1.0
var rng_salt_plr: int = 0
var _slots: Dictionary = {}       # valid player_slot (0..254) -> slot state Dictionary
var _biome_cache: Dictionary = {} # biome_id -> Dictionary loaded from DataRoot


func _init(p_seed: int = 1) -> void:
	world_seed = p_seed


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("player.farm_variance"):
		farm_variance = clampf(_finite_float(overrides["player.farm_variance"], 1.0), 0.0, 2.0)
	if overrides.has("rng.salt.plr"):
		rng_salt_plr = RealmRng.sanitize_salt(overrides["rng.salt.plr"])


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


static func season_for_day(day: int) -> String:
	var idx := posmod(day, DAYS_PER_YEAR) / DAYS_PER_SEASON
	return SEASONS[clampi(idx, 0, SEASONS.size() - 1)]


static func _finite_float(v: Variant, fallback: float) -> float:
	if (v is bool) or not (v is float or v is int):
		return fallback
	var fv := float(v)
	return fv if is_finite(fv) else fallback


func _new_slot_state(player_slot: int) -> Dictionary:
	return {
		"player_slot": player_slot,
		"plots": {},              # plot_id (String) -> plot Dictionary
		"harvest_pantry": {},     # crop_id (String) -> int units
		"fish_creel": [],         # Array[Dictionary] of fish catch items
		"farming_xp": 0,
		"farming_skill": 1,
		"fishing_xp": 0,
		"fishing_skill": 1,
		"next_catch_id": 1,
		"total_harvested": 0,
		"total_frost_kills": 0,
		"total_blights": 0,
		"total_caught": 0,
		"total_spoiled": 0,
		"event_log": [],
	}


func register_slot(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return true


func unregister_slot(player_slot: int) -> void:
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func ensure_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return _slots[player_slot]


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _slots.has(player_slot):
		return (_slots[player_slot] as Dictionary).duplicate(true)
	return _new_slot_state(player_slot)


## Reads canonical biome properties from DataRoot (`data/biomes/<biome_id>.json`), cached safely.
func get_biome_profile(biome_id: String) -> Dictionary:
	var bid := biome_id.strip_edges().to_lower()
	if bid == "":
		bid = "temperate_meadow"
	if _biome_cache.has(bid):
		return _biome_cache[bid]
	var raw: Variant = DataRoot.load_json("biomes/%s.json" % bid)
	var prof := {
		"id": bid,
		"loaded_from_data": false,
		"ambient_day_c": 16.0,
		"ambient_night_c": 8.0,
		"humidity": 0.55,
		"grain_mult": 1.0,
		"freezes_in_winter": true,
		"water_clarity": 0.75,
		"default_water_body": "river",
	}
	if raw is Dictionary:
		var d: Dictionary = raw
		prof["loaded_from_data"] = true
		var matter: Dictionary = d.get("matter", {}) if d.get("matter") is Dictionary else {}
		var amb: Dictionary = matter.get("ambient_c", {}) if matter.get("ambient_c") is Dictionary else {}
		prof["ambient_day_c"] = _finite_float(amb.get("day", 16.0), 16.0)
		prof["ambient_night_c"] = _finite_float(amb.get("night", 8.0), 8.0)
		prof["humidity"] = clampf(_finite_float(matter.get("humidity", 0.55), 0.55), 0.05, 1.0)
		var sett: Dictionary = d.get("settlement", {}) if d.get("settlement") is Dictionary else {}
		var econ: Dictionary = sett.get("economy", {}) if sett.get("economy") is Dictionary else {}
		prof["grain_mult"] = clampf(_finite_float(econ.get("grain", 1.0), 1.0), 0.25, 2.2)
		var water: Dictionary = d.get("water", {}) if d.get("water") is Dictionary else {}
		prof["freezes_in_winter"] = bool(water.get("freezes_in_winter", true))
		prof["water_clarity"] = clampf(_finite_float(water.get("clarity", 0.75), 0.75), 0.1, 1.5)
	if bid.find("lake") >= 0:
		prof["default_water_body"] = "lake"
	elif bid.find("coast") >= 0 or bid.find("archipelago") >= 0:
		prof["default_water_body"] = "coast"
	elif bid.find("fen") >= 0 or bid.find("marsh") >= 0 or bid.find("mangrove") >= 0 or bid.find("delta") >= 0:
		prof["default_water_body"] = "fen"
	elif bid.find("taiga") >= 0 or bid.find("glacier") >= 0 or bid.find("tundra") >= 0 or bid.find("alpine") >= 0:
		prof["default_water_body"] = "cold"
	_biome_cache[bid] = prof
	return prof


# ==============================================================================
# Seasonal Farming
# ==============================================================================

func create_plot(player_slot: int, plot_id: String, biome_id: String = "temperate_meadow", fertility: float = -1.0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var pid := plot_id.strip_edges()
	if pid == "":
		return {"ok": false, "error": "empty_plot_id"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if plots.has(pid):
		return {"ok": false, "error": "plot_exists"}
	var bprof := get_biome_profile(biome_id)
	var base_fert := clampf(0.45 + float(bprof["grain_mult"]) * 0.25, 0.20, 0.95)
	var use_fert := clampf(fertility, 0.10, 1.0) if (is_finite(fertility) and fertility >= 0.0) else base_fert
	var plot := {
		"plot_id": pid,
		"biome_id": String(bprof["id"]),
		"tilled": false,
		"soil_fertility": use_fert,
		"soil_moisture": clampf(float(bprof["humidity"]) * 0.75, 0.15, 0.85),
		"crop_id": "",
		"planted_day": -1,
		"stage": -1,            # -1=empty/dead, 0=seed, 1=sprout, 2=growing, 3=mature
		"growth_progress": 0.0,
		"health": 1.0,
		"alive": false,
		"frost_killed": false,
		"blighted": false,
		"days_tended": 0,
	}
	plots[pid] = plot
	return {"ok": true, "plot": plot.duplicate(true)}


func till_plot(player_slot: int, plot_id: String, day: int = 0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown_plot"}
	var plot: Dictionary = plots[plot_id]
	if bool(plot["alive"]) and String(plot["crop_id"]) != "":
		return {"ok": false, "error": "plot_has_living_crop"}
	plot["tilled"] = true
	plot["crop_id"] = ""
	plot["stage"] = -1
	plot["growth_progress"] = 0.0
	plot["health"] = 1.0
	plot["alive"] = false
	plot["frost_killed"] = false
	plot["blighted"] = false
	plot["soil_fertility"] = clampf(float(plot["soil_fertility"]) + 0.05, 0.15, 1.0)
	_append_log(st, {"kind": "farm_till", "day": day, "plot_id": plot_id})
	return {"ok": true, "plot": plot.duplicate(true)}


func plant_crop(player_slot: int, plot_id: String, crop_id: String, day: int = 0, season: String = "") -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not CROPS.has(crop_id):
		return {"ok": false, "error": "unknown_crop"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown_plot"}
	var plot: Dictionary = plots[plot_id]
	if not bool(plot["tilled"]):
		return {"ok": false, "error": "plot_not_tilled"}
	if bool(plot["alive"]) and String(plot["crop_id"]) != "":
		return {"ok": false, "error": "plot_occupied"}
	var use_season := season if season != "" else season_for_day(day)
	plot["crop_id"] = crop_id
	plot["planted_day"] = day
	plot["stage"] = 0
	plot["growth_progress"] = 0.0
	plot["health"] = 1.0
	plot["alive"] = true
	plot["frost_killed"] = false
	plot["blighted"] = false
	plot["days_tended"] = 0
	_append_log(st, {"kind": "farm_plant", "day": day, "plot_id": plot_id, "crop_id": crop_id, "season": use_season})
	return {"ok": true, "plot": plot.duplicate(true)}


func water_plot(player_slot: int, plot_id: String, amount: float = 0.45) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown_plot"}
	var add_m := clampf(_finite_float(amount, 0.45), 0.0, 1.0)
	var plot: Dictionary = plots[plot_id]
	plot["soil_moisture"] = clampf(float(plot["soil_moisture"]) + add_m, 0.0, 1.0)
	return {"ok": true, "soil_moisture": float(plot["soil_moisture"])}


func fertilize_plot(player_slot: int, plot_id: String, amount: float = 0.25) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown_plot"}
	var add_f := clampf(_finite_float(amount, 0.25), 0.0, 0.5)
	var plot: Dictionary = plots[plot_id]
	plot["soil_fertility"] = clampf(float(plot["soil_fertility"]) + add_f, 0.10, 1.0)
	return {"ok": true, "soil_fertility": float(plot["soil_fertility"])}


## Advances all farm plots for `player_slot` by one game day.
## `weather`: optional {rain: float, temp_c: float, frost: bool, blight_pressure: float}
func tick_farm_day(player_slot: int, day: int, season: String = "", weather: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var use_season := season if (season in SEASONS) else season_for_day(day)
	var rain := clampf(_finite_float(weather.get("rain", 0.0), 0.0), 0.0, 1.0)
	var forced_frost := bool(weather.get("frost", false))
	var blight_pressure := clampf(_finite_float(weather.get("blight_pressure", 0.0), 0.0), 0.0, 1.0)
	var has_temp_override := weather.has("temp_c") and not (weather["temp_c"] is bool)
	var temp_override := _finite_float(weather.get("temp_c", 14.0), 14.0)

	var plots: Dictionary = st["plots"]
	var keys := plots.keys()
	keys.sort()
	var events: Array[Dictionary] = []

	for pid_v in keys:
		var pid := String(pid_v)
		var plot: Dictionary = plots[pid]
		var bprof := get_biome_profile(String(plot["biome_id"]))
		var base_temp := (float(bprof["ambient_day_c"]) + float(bprof["ambient_night_c"])) * 0.5
		var eff_temp := temp_override if has_temp_override else (base_temp + float(SEASON_TEMP_DELTA.get(use_season, 0.0)))

		# Soil moisture evolution (rain wets, dry warmth evaporates)
		var moist := float(plot["soil_moisture"])
		var evap := 0.09 + maxf(0.0, eff_temp - 15.0) * 0.006
		moist = clampf(moist + rain * 0.42 - evap, 0.0, 1.0)
		plot["soil_moisture"] = moist

		var cid := String(plot["crop_id"])
		if cid == "" or not bool(plot["alive"]) or not CROPS.has(cid):
			continue
		var cdef: Dictionary = CROPS[cid]
		var pref_seasons: Array = cdef["preferred_seasons"]
		var min_temp := float(cdef["min_temp_c"])
		var frost_sens := bool(cdef["frost_sensitive"])

		# 1. Frost / Out-of-season kill check
		var is_freezing := forced_frost or eff_temp < (min_temp - 2.0) or (use_season == "winter" and frost_sens)
		if is_freezing and frost_sens:
			plot["alive"] = false
			plot["frost_killed"] = true
			plot["health"] = 0.0
			plot["stage"] = -1
			st["total_frost_kills"] = int(st["total_frost_kills"]) + 1
			var ev_f := {"kind": "frost_kill", "day": day, "plot_id": pid, "crop_id": cid, "season": use_season, "temp_c": eff_temp}
			events.append(ev_f)
			_append_log(st, ev_f)
			continue

		# 2. Deterministic blight weather check via canonical STREAM_PLR_FARM
		var damp_risk := maxf(0.0, moist - 0.85) * 0.35
		var p_blight := clampf(blight_pressure * 0.45 + damp_risk, 0.0, 0.85)
		if p_blight > 0.001 and not bool(plot["blighted"]):
			var eid := RealmRng.hash_string("%d:%s" % [player_slot, pid])
			var plr_seed := RealmRng.salt_seed(world_seed, rng_salt_plr)
			if RealmRng.draw_chance(plr_seed, eid, RealmRng.STREAM_PLR_FARM, day, 1, p_blight):
				plot["blighted"] = true
				plot["health"] = maxf(0.20, float(plot["health"]) - 0.35)
				st["total_blights"] = int(st["total_blights"]) + 1
				var ev_b := {"kind": "crop_blight", "day": day, "plot_id": pid, "crop_id": cid}
				events.append(ev_b)
				_append_log(st, ev_b)

		# 3. Daily growth progression (fertility x moisture x season suitability x health)
		var fert := float(plot["soil_fertility"])
		var water_need := float(cdef["water_need"])
		var water_fit := clampf(moist / maxf(0.1, water_need), 0.25, 1.15)
		if moist > 0.92:
			water_fit *= 0.85
		var season_mult := 1.0 if (use_season in pref_seasons) else 0.45
		var health := float(plot["health"])
		if moist < 0.12:
			health = maxf(0.15, health - 0.08)
		elif not bool(plot["blighted"]):
			health = minf(1.0, health + 0.03)
		plot["health"] = health

		var daily_step := (1.0 / float(cdef["growth_days"])) * (0.65 + 0.65 * fert) * water_fit * season_mult * (0.55 + 0.45 * health)
		var prog := clampf(float(plot["growth_progress"]) + maxf(0.02, daily_step), 0.0, 1.0)
		plot["growth_progress"] = prog
		plot["days_tended"] = int(plot["days_tended"]) + 1

		var new_stage := 3 if prog >= 1.0 else (2 if prog >= 0.60 else (1 if prog >= 0.25 else 0))
		var prev_stage := int(plot["stage"])
		plot["stage"] = new_stage
		if new_stage == 3 and prev_stage < 3:
			var ev_m := {"kind": "crop_mature", "day": day, "plot_id": pid, "crop_id": cid}
			events.append(ev_m)
			_append_log(st, ev_m)

	return {"ok": true, "day": day, "season": use_season, "events": events}


func harvest_plot(player_slot: int, plot_id: String, day: int = 0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var plots: Dictionary = st["plots"]
	if not plots.has(plot_id):
		return {"ok": false, "error": "unknown_plot"}
	var plot: Dictionary = plots[plot_id]
	var cid := String(plot["crop_id"])
	if cid == "" or not CROPS.has(cid):
		return {"ok": false, "error": "plot_empty"}
	if bool(plot["frost_killed"]) or not bool(plot["alive"]):
		return {"ok": false, "error": "crop_dead"}
	if int(plot["stage"]) < 3 or float(plot["growth_progress"]) < 1.0:
		return {"ok": false, "error": "crop_immature"}

	var cdef: Dictionary = CROPS[cid]
	var bprof := get_biome_profile(String(plot["biome_id"]))
	var skill := int(st["farming_skill"])
	var eid := RealmRng.hash_string("%d:%s:%s" % [player_slot, plot_id, cid])
	var spread := 0.14 * farm_variance
	var plr_seed := RealmRng.salt_seed(world_seed, rng_salt_plr)
	var variance := 1.0 + (RealmRng.draw_bell(plr_seed, eid, RealmRng.STREAM_PLR_FARM, day, spread, 2) if spread > 0.0 else 0.0)
	var fert := float(plot["soil_fertility"])
	var health := float(plot["health"])
	var biome_mult := clampf(float(bprof["grain_mult"]), 0.65, 1.50)
	var skill_mult := 1.0 + float(skill - 1) * 0.08
	var raw_yield := float(cdef["base_yield"]) * (0.65 + 0.60 * fert) * health * biome_mult * skill_mult * variance
	var qty := maxi(1, int(round(raw_yield)))
	var quality := 3 if (health >= 0.92 and fert >= 0.78 and not bool(plot["blighted"])) else (2 if health >= 0.70 else 1)
	var unit_val := int(round(float(cdef["value_cp"]) * (0.85 + 0.25 * float(quality))))
	var total_val := qty * unit_val

	# Store harvest in slot pantry and reset plot to fallow
	var pantry: Dictionary = st["harvest_pantry"]
	pantry[cid] = int(pantry.get(cid, 0)) + qty
	st["total_harvested"] = int(st["total_harvested"]) + qty
	st["farming_xp"] = int(st["farming_xp"]) + 15 + qty * 2
	st["farming_skill"] = 1 + int(st["farming_xp"]) / 60

	plot["tilled"] = false
	plot["crop_id"] = ""
	plot["stage"] = -1
	plot["growth_progress"] = 0.0
	plot["alive"] = false
	plot["blighted"] = false
	plot["soil_fertility"] = clampf(fert - 0.12, 0.15, 1.0)

	var receipt := {
		"ok": true,
		"plot_id": plot_id,
		"crop_id": cid,
		"crop_name": String(cdef["name"]),
		"goods_tag": String(cdef["goods_tag"]),
		"yield": qty,
		"quality_tier": quality,
		"value_cp": total_val,
		"farming_skill": int(st["farming_skill"]),
	}
	_append_log(st, {"kind": "farm_harvest", "day": day, "plot_id": plot_id, "crop_id": cid, "yield": qty, "quality": quality})
	return receipt


# ==============================================================================
# Fishing & Freshness
# ==============================================================================

func cast_fishing(
	player_slot: int,
	biome_id: String,
	water_body: String,
	gear_id: String,
	season: String,
	day: int = 0,
	weather: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if not FISHING_GEAR.has(gear_id):
		return {"ok": false, "error": "unknown_gear"}
	var st := ensure_slot(player_slot)
	var bprof := get_biome_profile(biome_id)
	var wb := water_body.strip_edges().to_lower()
	if not FISH_TABLES.has(wb):
		wb = String(bprof["default_water_body"])
	var use_season := season if (season in SEASONS) else season_for_day(day)

	# Winter frozen-water negative control (unless ice_hole=true or unfrozen coast)
	var ice_hole := bool(weather.get("ice_hole", false))
	if use_season == "winter" and bool(bprof["freezes_in_winter"]) and wb != "coast" and not ice_hole:
		return {"ok": false, "error": "water_frozen", "biome_id": String(bprof["id"]), "water_body": wb}

	var gdef: Dictionary = FISHING_GEAR[gear_id]
	var skill := int(st["fishing_skill"])
	var rain := clampf(_finite_float(weather.get("rain", 0.0), 0.0), 0.0, 1.0)
	var catch_seq := int(st["next_catch_id"])
	var eid := RealmRng.hash_string("fish:%d:%s:%s" % [player_slot, String(bprof["id"]), wb])

	var base_prob := 0.58 * float(gdef["catch_mult"]) * (1.0 + float(skill - 1) * 0.06) * (1.0 + rain * 0.10)
	var p_catch := clampf(base_prob, 0.15, 0.96)
	var plr_seed := RealmRng.salt_seed(world_seed, rng_salt_plr)
	var caught := RealmRng.draw_chance(plr_seed, eid, RealmRng.STREAM_PLR_GATHER, day * 64 + catch_seq, 0, p_catch)
	caught = caught or bool(weather.get("struck", false))      # lane N: the hand on the rod struck in time (ValleyAngling)
	if not caught:
		st["next_catch_id"] = catch_seq + 1
		st["fishing_xp"] = int(st["fishing_xp"]) + 4
		st["fishing_skill"] = 1 + int(st["fishing_xp"]) / 50
		return {"ok": true, "caught": false, "items": [], "water_body": wb, "gear_id": gear_id}

	var table: Array = FISH_TABLES[wb]
	var weights: Array = []
	for f_v in table:
		var f: Dictionary = f_v
		var w := float(f["weight"])
		if not (use_season in (f["seasons"] as Array)):
			w *= 0.25
		weights.append(w)

	var qty := RealmRng.draw_int_range(
		plr_seed, eid, RealmRng.STREAM_PLR_GATHER, day * 64 + catch_seq, 1,
		int(gdef["min_qty"]), int(gdef["max_qty"])
	)
	var creel: Array = st["fish_creel"]
	var caught_items: Array[Dictionary] = []
	for i in qty:
		var fidx := RealmRng.pick_weighted(weights, plr_seed, eid, RealmRng.STREAM_PLR_GATHER, day * 64 + catch_seq, 10 + i)
		var fdef: Dictionary = table[clampi(fidx, 0, table.size() - 1)]
		var size_var := 1.0 + RealmRng.draw_bell(plr_seed, eid, RealmRng.STREAM_PLR_GATHER, day * 64 + catch_seq, 0.25, 30 + i)
		var trophy_scale := float(gdef["trophy_mult"]) * (1.0 + float(skill - 1) * 0.04)
		var weight_kg := maxf(0.15, float(fdef["base_kg"]) * size_var * (0.85 + 0.15 * trophy_scale))
		var cid_num := int(st["next_catch_id"])
		st["next_catch_id"] = cid_num + 1
		var val_cp := maxi(1, int(round(float(fdef["value_cp"]) * (weight_kg / maxf(0.2, float(fdef["base_kg"]))))))
		var item := {
			"catch_id": cid_num,
			"fish_id": String(fdef["id"]),
			"name": String(fdef["name"]),
			"biome_id": String(bprof["id"]),
			"water_body": wb,
			"weight_kg": snappedf(weight_kg, 0.01),
			"value_cp": val_cp,
			"freshness": 1.0,
			"salted": false,
			"spoiled": false,
			"caught_day": day,
		}
		creel.append(item)
		caught_items.append(item.duplicate(true))

	st["total_caught"] = int(st["total_caught"]) + caught_items.size()
	st["fishing_xp"] = int(st["fishing_xp"]) + 12 * caught_items.size()
	st["fishing_skill"] = 1 + int(st["fishing_xp"]) / 50
	_append_log(st, {"kind": "fish_catch", "day": day, "water_body": wb, "gear_id": gear_id, "count": caught_items.size()})
	return {
		"ok": true,
		"caught": true,
		"water_body": wb,
		"gear_id": gear_id,
		"items": caught_items,
		"fishing_skill": int(st["fishing_skill"]),
	}


func salt_fish(player_slot: int, catch_id: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	for item_v in (st["fish_creel"] as Array):
		var item: Dictionary = item_v
		if int(item["catch_id"]) == catch_id:
			if bool(item["spoiled"]):
				return {"ok": false, "error": "already_spoiled"}
			item["salted"] = true
			return {"ok": true, "catch_id": catch_id, "salted": true}
	return {"ok": false, "error": "unknown_catch"}


## Decays freshness of all fish in `player_slot`'s creel over `hours_elapsed`.
func tick_freshness(player_slot: int, hours_elapsed: float, ambient_temp_c: float = 16.0, vermin_reduction: float = 0.0) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var hrs := maxf(0.0, _finite_float(hours_elapsed, 0.0))
	var temp := _finite_float(ambient_temp_c, 16.0)
	var v_red := clampf(_finite_float(vermin_reduction, 0.0), 0.0, 0.6)
	var st := ensure_slot(player_slot)
	var temp_mult := clampf(0.55 + maxf(0.0, temp) * 0.045, 0.35, 2.2)
	var newly_spoiled: Array[int] = []

	for item_v in (st["fish_creel"] as Array):
		var item: Dictionary = item_v
		if bool(item["spoiled"]):
			continue
		var salt_mult := 0.20 if bool(item["salted"]) else 1.0
		var decay := (hrs / 24.0) * 0.55 * temp_mult * salt_mult * (1.0 - v_red)
		var fr := clampf(float(item["freshness"]) - decay, 0.0, 1.0)
		item["freshness"] = fr
		if fr <= 0.0:
			item["spoiled"] = true
			item["value_cp"] = 0
			st["total_spoiled"] = int(st["total_spoiled"]) + 1
			newly_spoiled.append(int(item["catch_id"]))
	return {"ok": true, "newly_spoiled": newly_spoiled, "creel_count": (st["fish_creel"] as Array).size()}


func _append_log(st: Dictionary, entry: Dictionary) -> void:
	var log_arr: Array = st["event_log"]
	log_arr.append(entry)
	if log_arr.size() > 64:
		log_arr.pop_front()


# ==============================================================================
# Lossless Per-Slot Serialization & Deterministic Digest
# ==============================================================================

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"plots": (st["plots"] as Dictionary).duplicate(true),
		"harvest_pantry": (st["harvest_pantry"] as Dictionary).duplicate(true),
		"fish_creel": (st["fish_creel"] as Array).duplicate(true),
		"farming_xp": int(st["farming_xp"]),
		"farming_skill": int(st["farming_skill"]),
		"fishing_xp": int(st["fishing_xp"]),
		"fishing_skill": int(st["fishing_skill"]),
		"next_catch_id": int(st["next_catch_id"]),
		"total_harvested": int(st["total_harvested"]),
		"total_frost_kills": int(st["total_frost_kills"]),
		"total_blights": int(st["total_blights"]),
		"total_caught": int(st["total_caught"]),
		"total_spoiled": int(st["total_spoiled"]),
		"event_log": (st["event_log"] as Array).duplicate(true),
	}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "farming_fishing snapshot must be a Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported farming_fishing schema_version %s" % str(ver_v)}
	if not (snap.get("plots") is Dictionary) or not (snap.get("harvest_pantry") is Dictionary) or not (snap.get("fish_creel") is Array):
		return {"ok": false, "error": "farming_fishing snapshot missing required collections"}

	var plots_in: Dictionary = snap["plots"]
	var clean_plots: Dictionary = {}
	for pk in plots_in.keys():
		if not (plots_in[pk] is Dictionary):
			return {"ok": false, "error": "plot entry must be a Dictionary"}
		var p: Dictionary = (plots_in[pk] as Dictionary).duplicate(true)
		for fk: String in ["soil_fertility", "soil_moisture", "growth_progress", "health"]:
			var fv: Variant = p.get(fk, null)
			if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)):
				return {"ok": false, "error": "plot.%s must be finite float" % fk}
		clean_plots[String(pk)] = p

	var creel_in: Array = snap["fish_creel"]
	var clean_creel: Array = []
	for item_v in creel_in:
		if not (item_v is Dictionary):
			return {"ok": false, "error": "fish_creel entry must be a Dictionary"}
		var item: Dictionary = (item_v as Dictionary).duplicate(true)
		for fk: String in ["weight_kg", "freshness"]:
			var fv: Variant = item.get(fk, null)
			if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)):
				return {"ok": false, "error": "fish.%s must be finite float" % fk}
		clean_creel.append(item)

	var st := _new_slot_state(player_slot)
	st["plots"] = clean_plots
	st["harvest_pantry"] = (snap["harvest_pantry"] as Dictionary).duplicate(true)
	st["fish_creel"] = clean_creel
	for ik: String in ["farming_xp", "farming_skill", "fishing_xp", "fishing_skill", "next_catch_id",
			"total_harvested", "total_frost_kills", "total_blights", "total_caught", "total_spoiled"]:
		var iv: Variant = snap.get(ik, st[ik])
		if (iv is bool) or not (iv is int) or int(iv) < 0:
			return {"ok": false, "error": "farming_fishing.%s must be non-negative int" % ik}
		st[ik] = int(iv)
	if snap.get("event_log") is Array:
		st["event_log"] = (snap["event_log"] as Array).duplicate(true)

	_slots[player_slot] = st
	return {"ok": true, "error": ""}


func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var plot_summary := {}
	var pkeys := (st["plots"] as Dictionary).keys()
	pkeys.sort()
	for k in pkeys:
		var p: Dictionary = (st["plots"] as Dictionary)[k]
		plot_summary[String(k)] = {
			"crop": String(p["crop_id"]),
			"stage": int(p["stage"]),
			"alive": bool(p["alive"]),
			"frost_killed": bool(p["frost_killed"]),
			"blighted": bool(p["blighted"]),
			"fert_m": int(round(float(p["soil_fertility"]) * 1000.0)),
			"moist_m": int(round(float(p["soil_moisture"]) * 1000.0)),
			"prog_m": int(round(float(p["growth_progress"]) * 1000.0)),
			"health_m": int(round(float(p["health"]) * 1000.0)),
		}
	var creel_summary: Array = []
	for item_v in (st["fish_creel"] as Array):
		var it: Dictionary = item_v
		creel_summary.append({
			"id": int(it["catch_id"]),
			"fish": String(it["fish_id"]),
			"fresh_m": int(round(float(it["freshness"]) * 1000.0)),
			"salted": bool(it["salted"]),
			"spoiled": bool(it["spoiled"]),
			"val": int(it["value_cp"]),
		})
	return RealmRng.hash_variant({
		"slot": player_slot,
		"plots": plot_summary,
		"pantry": st["harvest_pantry"],
		"creel": creel_summary,
		"skills": [int(st["farming_skill"]), int(st["fishing_skill"])],
		"totals": [int(st["total_harvested"]), int(st["total_frost_kills"]), int(st["total_caught"]), int(st["total_spoiled"])],
	})


func state_digest() -> String:
	var slots_d := {}
	for s: int in slot_ids():
		slots_d[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"world_seed": world_seed, "slots": slots_d})
