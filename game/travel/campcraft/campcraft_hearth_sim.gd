class_name CampcraftHearthSim
extends RefCounted
## Deterministic Wilderness Campcraft, Hearth-Cooking Alchemy, Whetstone Gear-Care &
## 3-Watch Night Rotation Engine for REALM: Living World (`RealmGDX`).
##
## Guarantees:
##   - Pure `$i64` fixed-point milli-unit integer math (`MILLI = 1000`, temperatures in
##     milli-degrees C `m°C`, radii in `mm`, hours/buffs/durability in milli-units).
##   - Driven exclusively by `RealmRng` (SplitMix64 counter-based RNG) — ZERO `randf()`,
##     ZERO `randi()`, ZERO `RandomNumberGenerator`.
##   - Strictly `slot_id: int`-keyed (`PlayerSlots` / `MULTIPLAYER_READY.md`) supporting
##     multiple simultaneous co-op camps with zero cross-talk and zero player-singleton state.
##   - Resolves 100% of emitted audio cues directly against `res://audio/sounds.json` (146 SFX)
##     and emits per-slot isolated `CaptionStrip`-ready watch banter & event lines.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` and
##     canonical SHA-256 `state_digest()` (ZERO `var_to_bytes`, ZERO `store_var`, ZERO disk writes).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SCHEMA_FORMAT := "realm_campcraft_hearth_sim/1"
const SCHEMA_VERSION := 1
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"

const MILLI := 1000
const MAX_SLOT_ID := 254
const MAX_AUDIO_LOG := 256
const MAX_CAPTION_LOG := 192
const NIGHT_TOTAL_HOURS := 8

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` hex serialization.
const CAMP_ID_TAG := 0x6100000000000000
const MEAL_ID_TAG := 0x6200000000000000
const NIGHT_ID_TAG := 0x6300000000000000

const SHELTER_TIERS: Array[String] = [
	"bivouac_lean_to",
	"canvas_ridge_tent",
	"knight_pavilion",
	"stone_ring_hearth",
]

const WEATHER_TYPES: Array[String] = [
	"clear",
	"rain",
	"blizzard",
	"high_wind",
]

const FUEL_WOOD_TYPES: Array[String] = [
	"green_wood",
	"pine_deadfall",
	"seasoned_oak",
	"birch_charcoal",
]

const IGNITION_TOOLS: Array[String] = [
	"bow_drill",
	"flint_and_steel",
	"pitch_pine_flint",
]

const MOON_PHASES: Array[String] = [
	"new_moon",
	"crescent",
	"half_moon",
	"full_moon",
]

const WATCH_SLOTS: Array[String] = [
	"first_watch",
	"middle_watch",
	"dawn_watch",
]

const WATCH_HOURS := {
	"first_watch": 3,
	"middle_watch": 3,
	"dawn_watch": 2,
}

const INGREDIENTS: Array[String] = [
	"venison",
	"boar_meat",
	"barley",
	"herbs",
	"salt",
	"honey",
	"wine",
	"citrus",
	"mushrooms",
]

const RECIPES: Array[String] = [
	"venison_pottage",
	"spit_roasted_boar",
	"barley_ale_broth",
	"thyme_fever_tisane",
	"honey_oat_journeycake",
	"garlic_citrus_tonic",
	"salted_hardtack_ration",
	"spiced_mulled_hippocras",
]

const MEAL_QUALITIES: Array[String] = [
	"charred",
	"hearty",
	"savoury",
	"masterwork",
]

const QUALITY_MULT_MILLI := {
	"charred": 550,
	"hearty": 1000,
	"savoury": 1250,
	"masterwork": 1550,
}

## Shelter tier fixed-point specifications.
const SHELTER_SPECS := {
	"none": {
		"label": "Open Ground (Unsheltered)",
		"insulation_milli_c": 0,
		"wind_block_milli": 0,
		"rain_block_milli": 0,
		"hearth_retention_milli": 0,
		"stealth_mult_milli": 1000,
		"sleep_comfort_milli": 320,
		"pitch_minutes": 0,
		"pitch_cue": "step_grass",
	},
	"bivouac_lean_to": {
		"label": "Pine-Bough Bivouac Lean-To",
		"insulation_milli_c": 3800,
		"wind_block_milli": 460,
		"rain_block_milli": 560,
		"hearth_retention_milli": 60,
		"stealth_mult_milli": 840,
		"sleep_comfort_milli": 640,
		"pitch_minutes": 20,
		"pitch_cue": "impact_wood",
	},
	"canvas_ridge_tent": {
		"label": "Waxed Canvas Ridge Tent",
		"insulation_milli_c": 6800,
		"wind_block_milli": 800,
		"rain_block_milli": 930,
		"hearth_retention_milli": 100,
		"stealth_mult_milli": 1020,
		"sleep_comfort_milli": 840,
		"pitch_minutes": 35,
		"pitch_cue": "thud_cloth",
	},
	"knight_pavilion": {
		"label": "Double-Walled Knight Pavilion",
		"insulation_milli_c": 9800,
		"wind_block_milli": 930,
		"rain_block_milli": 980,
		"hearth_retention_milli": 140,
		"stealth_mult_milli": 1420,
		"sleep_comfort_milli": 960,
		"pitch_minutes": 60,
		"pitch_cue": "thud_cloth",
	},
	"stone_ring_hearth": {
		"label": "Drystone Windbreak & Hearth Ring",
		"insulation_milli_c": 7800,
		"wind_block_milli": 870,
		"rain_block_milli": 740,
		"hearth_retention_milli": 320,
		"stealth_mult_milli": 940,
		"sleep_comfort_milli": 880,
		"pitch_minutes": 50,
		"pitch_cue": "step_stone_1",
	},
}

## Weather regime thermal & moisture physics (milli-degrees C & milli-rates).
const WEATHER_SPECS := {
	"clear": {
		"label": "Starlit Clear Night",
		"ambient_milli_c": 4500,
		"wind_chill_milli_c": 800,
		"wetness_chill_milli_c": 0,
		"tinder_damp_rate_milli": 0,
		"fire_burn_mult_milli": 1000,
		"visibility_milli": 950,
		"bow_rain_penalty_milli": 0,
	},
	"rain": {
		"label": "Cold Mountain Rain",
		"ambient_milli_c": 2500,
		"wind_chill_milli_c": 3200,
		"wetness_chill_milli_c": 4200,
		"tinder_damp_rate_milli": 520,
		"fire_burn_mult_milli": 1220,
		"visibility_milli": 560,
		"bow_rain_penalty_milli": 320,
	},
	"high_wind": {
		"label": "Howling Ridge Gale",
		"ambient_milli_c": 1000,
		"wind_chill_milli_c": 7800,
		"wetness_chill_milli_c": 600,
		"tinder_damp_rate_milli": 80,
		"fire_burn_mult_milli": 1380,
		"visibility_milli": 780,
		"bow_rain_penalty_milli": 60,
	},
	"blizzard": {
		"label": "Sub-Zero Alpine Blizzard",
		"ambient_milli_c": -12000,
		"wind_chill_milli_c": 9500,
		"wetness_chill_milli_c": 3200,
		"tinder_damp_rate_milli": 440,
		"fire_burn_mult_milli": 1450,
		"visibility_milli": 340,
		"bow_rain_penalty_milli": 260,
	},
}

## Firewood thermal heat, burn stability & stealth smoke plume trade-offs.
const FUEL_WOOD_SPECS := {
	"green_wood": {
		"label": "Green Sapwood Branches",
		"heat_milli_c": 7200,
		"smoke_plume_milli": 920,
		"hours_per_bundle_milli": 1700,
		"stability_milli": 520,
		"fire_cue": "matter_fire_spread",
	},
	"pine_deadfall": {
		"label": "Dry Pine Deadfall",
		"heat_milli_c": 9800,
		"smoke_plume_milli": 460,
		"hours_per_bundle_milli": 2100,
		"stability_milli": 760,
		"fire_cue": "fire_brazier",
	},
	"seasoned_oak": {
		"label": "Seasoned Split Oak",
		"heat_milli_c": 12600,
		"smoke_plume_milli": 130,
		"hours_per_bundle_milli": 2800,
		"stability_milli": 960,
		"fire_cue": "fire_hearth",
	},
	"birch_charcoal": {
		"label": "Kiln-Fired Birch Charcoal",
		"heat_milli_c": 13800,
		"smoke_plume_milli": 65,
		"hours_per_bundle_milli": 3200,
		"stability_milli": 990,
		"fire_cue": "fire_hearth",
	},
}

## Ignition tool moisture threshold & ember spark reliability.
const IGNITION_TOOL_SPECS := {
	"bow_drill": {
		"label": "Ash Bow-Drill",
		"max_tinder_moisture_milli": 350,
		"base_success_milli": 840,
		"can_ignite_soaked": false,
	},
	"flint_and_steel": {
		"label": "Flint & Forged Striker",
		"max_tinder_moisture_milli": 599,
		"base_success_milli": 960,
		"can_ignite_soaked": false,
	},
	"pitch_pine_flint": {
		"label": "Pitch-Pine Resin & Flint-and-Steel",
		"max_tinder_moisture_milli": 1000,
		"base_success_milli": 1000,
		"can_ignite_soaked": true,
	},
}

## Moon phase illumination & night perception modifiers.
const MOON_SPECS := {
	"new_moon":  {"label": "New Moon (Pitch Dark)", "illum_milli": 150, "watch_bonus_milli": -80, "stealth_cover_milli": 220},
	"crescent":  {"label": "Silver Crescent Moon",  "illum_milli": 480, "watch_bonus_milli": 40,  "stealth_cover_milli": 110},
	"half_moon": {"label": "Waxing Half Moon",      "illum_milli": 720, "watch_bonus_milli": 110, "stealth_cover_milli": 40},
	"full_moon": {"label": "Bright Harvest Moon",   "illum_milli": 980, "watch_bonus_milli": 190, "stealth_cover_milli": -90},
}

## Biome -> verified `amb_*` loop cue in `res://audio/sounds.json`.
const BIOME_AMBIENCE_MAP := {
	"highland": "amb_highland",
	"temperate": "amb_temperate",
	"wetland": "amb_wetland",
	"cold": "amb_cold",
	"arid": "amb_arid",
	"dark": "amb_dark",
	"coastal": "amb_coastal",
	"hot": "amb_hot",
	"tropical": "amb_tropical",
	"volcanic": "amb_volcanic",
	"arcane": "amb_arcane",
}

## All 8 authentic medieval campfire & trail-stew alchemy recipes.
const RECIPE_SPECS := {
	"venison_pottage": {
		"label": "Venison & Wild-Mushroom Pottage",
		"ingredients": {"venison": 1, "barley": 1, "herbs": 1, "mushrooms": 1},
		"requires_fire": true,
		"difficulty_milli": 380,
		"warmth_milli_c": 2600,
		"stamina_buff_milli": 280,
		"poison_resist_milli": 90,
		"morale_buff_milli": 240,
		"shelf_life_hours_milli": 24000,
		"spoil_rate_mult_milli": 1000,
		"cook_cue": "matter_quench_steam",
		"eat_cue": "mug_set",
	},
	"spit_roasted_boar": {
		"label": "Herb-Crusted Spit-Roasted Boar",
		"ingredients": {"boar_meat": 2, "salt": 1, "herbs": 1},
		"requires_fire": true,
		"difficulty_milli": 420,
		"warmth_milli_c": 2200,
		"stamina_buff_milli": 380,
		"poison_resist_milli": 60,
		"morale_buff_milli": 310,
		"shelf_life_hours_milli": 36000,
		"spoil_rate_mult_milli": 850,
		"cook_cue": "fire_brazier",
		"eat_cue": "cheer",
	},
	"barley_ale_broth": {
		"label": "Hearty Barley & Mushroom Broth",
		"ingredients": {"barley": 2, "salt": 1, "mushrooms": 1},
		"requires_fire": true,
		"difficulty_milli": 260,
		"warmth_milli_c": 2400,
		"stamina_buff_milli": 250,
		"poison_resist_milli": 80,
		"morale_buff_milli": 180,
		"shelf_life_hours_milli": 20000,
		"spoil_rate_mult_milli": 1100,
		"cook_cue": "water_stream",
		"eat_cue": "sip",
	},
	"thyme_fever_tisane": {
		"label": "Wild Thyme & Honey Fever Tisane",
		"ingredients": {"herbs": 2, "honey": 1},
		"requires_fire": true,
		"difficulty_milli": 300,
		"warmth_milli_c": 2100,
		"stamina_buff_milli": 120,
		"poison_resist_milli": 460,
		"morale_buff_milli": 160,
		"shelf_life_hours_milli": 18000,
		"spoil_rate_mult_milli": 1000,
		"cook_cue": "water_lap",
		"eat_cue": "sip",
	},
	"honey_oat_journeycake": {
		"label": "Hearth-Baked Honey Oat Journeycake",
		"ingredients": {"barley": 1, "honey": 1, "salt": 1},
		"requires_fire": true,
		"difficulty_milli": 310,
		"warmth_milli_c": 900,
		"stamina_buff_milli": 270,
		"poison_resist_milli": 40,
		"morale_buff_milli": 210,
		"shelf_life_hours_milli": 72000,
		"spoil_rate_mult_milli": 550,
		"cook_cue": "fire_hearth",
		"eat_cue": "mug_set",
	},
	"garlic_citrus_tonic": {
		"label": "Alchemical Garlic & Citrus Tonic",
		"ingredients": {"citrus": 1, "herbs": 1, "honey": 1},
		"requires_fire": true,
		"difficulty_milli": 460,
		"warmth_milli_c": 1400,
		"stamina_buff_milli": 190,
		"poison_resist_milli": 560,
		"morale_buff_milli": 200,
		"shelf_life_hours_milli": 48000,
		"spoil_rate_mult_milli": 650,
		"cook_cue": "drip_1",
		"eat_cue": "sip",
	},
	"salted_hardtack_ration": {
		"label": "Salted Hearth-Dried Hardtack",
		"ingredients": {"barley": 2, "salt": 2},
		"requires_fire": true,
		"difficulty_milli": 180,
		"warmth_milli_c": 300,
		"stamina_buff_milli": 160,
		"poison_resist_milli": 20,
		"morale_buff_milli": 60,
		"shelf_life_hours_milli": 168000,
		"spoil_rate_mult_milli": 250,
		"cook_cue": "fire_hearth",
		"eat_cue": "mug_set",
	},
	"spiced_mulled_hippocras": {
		"label": "Spiced Mulled Hippocras Wine",
		"ingredients": {"wine": 1, "honey": 1, "citrus": 1, "herbs": 1},
		"requires_fire": true,
		"difficulty_milli": 440,
		"warmth_milli_c": 3600,
		"stamina_buff_milli": 150,
		"poison_resist_milli": 220,
		"morale_buff_milli": 440,
		"shelf_life_hours_milli": 24000,
		"spoil_rate_mult_milli": 750,
		"cook_cue": "matter_quench_steam",
		"eat_cue": "sip",
	},
}

var sim_seed: int = 8842884288428842
var buff_strength_scale: float = 1.0
var spoilage_scale: float = 1.0
var current_hour_milli: int = 0
var event_seq: int = 0
var _next_camp_seq: int = 1
var _next_meal_seq: int = 1
var _next_night_seq: int = 1

var _slots: Dictionary = {}            # slot_id (int) -> Dictionary camp state
var _catalog: Dictionary = {}          # cue_name (String) -> {kind, category}
var _catalog_count: int = 0
var _audio_log: Array[Dictionary] = []
var _caption_log: Array[Dictionary] = []

var _sound_bank: SoundBank = null
var _caption_strips: Dictionary = {}   # slot_id (int) -> CaptionStrip


func _init(p_seed: int = 8842884288428842) -> void:
	sim_seed = p_seed
	_read_sounds_catalog()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("crafting.buff_strength"):
		var bv: Variant = overrides["crafting.buff_strength"]
		if (bv is int or bv is float) and not (bv is bool) and is_finite(float(bv)):
			buff_strength_scale = clampf(float(bv), 0.0, 2.0)
	if overrides.has("crafting.spoilage"):
		var sv: Variant = overrides["crafting.spoilage"]
		if (sv is int or sv is float) and not (sv is bool) and is_finite(float(sv)):
			spoilage_scale = clampf(float(sv), 0.0, 3.0)


# ==============================================================================
# 146-SFX Audio Catalog Verification & Per-Slot CaptionStrip Binding
# ==============================================================================

func _read_sounds_catalog() -> void:
	_catalog.clear()
	_catalog_count = 0
	if not FileAccess.file_exists(SOUNDS_CATALOG_PATH):
		return
	var text := FileAccess.get_file_as_string(SOUNDS_CATALOG_PATH)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var sounds_arr: Variant = (parsed as Dictionary).get("sounds", [])
	if not (sounds_arr is Array):
		return
	for entry_v: Variant in (sounds_arr as Array):
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		var cname := String(entry.get("name", "")).strip_edges()
		if cname == "":
			continue
		_catalog[cname] = {
			"kind": String(entry.get("kind", "sfx")),
			"category": String(entry.get("category", "dungeon")),
		}
	_catalog_count = _catalog.size()


func catalog_count() -> int:
	return _catalog_count


func has_catalog_cue(cue_id: String) -> bool:
	return _catalog.has(cue_id)


func attach_sound_bank(bank: SoundBank) -> void:
	_sound_bank = bank


func attach_caption_strip(slot_id: int, strip: CaptionStrip) -> void:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if strip == null:
		_caption_strips.erase(sid)
		return
	_caption_strips[sid] = strip


func detach_audio() -> void:
	_sound_bank = null
	_caption_strips.clear()


# ==============================================================================
# Multi-Slot Registration (`PlayerSlots` Integration — ZERO Singletons)
# ==============================================================================

func sync_player_slots(player_slots: PlayerSlots, defaults: Dictionary = {}) -> Array[int]:
	var registered: Array[int] = []
	if player_slots == null:
		return registered
	for row_v: Variant in player_slots.players():
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var sid := int(row.get("slot", -1))
		if sid < 0 or sid > MAX_SLOT_ID:
			continue
		if not _slots.has(sid):
			var cfg := defaults.duplicate(true)
			cfg["person_id"] = int(row.get("person", 0))
			if not cfg.has("display_name"):
				cfg["display_name"] = "Wayfarer Slot %d" % sid
			register_slot(sid, cfg)
		registered.append(sid)
	return registered


func register_slot(slot_id: int, config: Dictionary = {}) -> Dictionary:
	if slot_id < 0 or slot_id > MAX_SLOT_ID:
		return {"ok": false, "error": "invalid_slot_id"}
	var camp_id := CAMP_ID_TAG | _next_camp_seq
	_next_camp_seq += 1

	var pantry: Dictionary = {}
	for ing: String in INGREDIENTS:
		pantry[ing] = maxi(0, int((config.get("pantry", {}) as Dictionary).get(ing, 4)))

	var fuel_stock: Dictionary = {}
	var cfg_fuel: Dictionary = config.get("fuel_stock", {}) as Dictionary
	for fw: String in FUEL_WOOD_TYPES:
		fuel_stock[fw] = maxi(0, int(cfg_fuel.get(fw, 4)))

	var biome := _norm_biome(String(config.get("biome", "highland")))
	var weather := _norm_weather(String(config.get("weather", "clear")))
	var moon := _norm_moon(String(config.get("moon_phase", "crescent")))

	var state := {
		"slot_id": slot_id,
		"person_id": int(config.get("person_id", 1000 + slot_id)),
		"camp_id": camp_id,
		"display_name": String(config.get("display_name", "Ranger %d" % slot_id)),
		"biome": biome,
		"weather": weather,
		"moon_phase": moon,
		"terrain_shelter_milli": clampi(int(config.get("terrain_shelter_milli", 650)), 0, MILLI),
		"terrain_drainage_milli": clampi(int(config.get("terrain_drainage_milli", 720)), 0, MILLI),
		"shelter_tier": "none",
		"shelter_pitched": false,
		"tinder_moisture_milli": clampi(int(config.get("tinder_moisture_milli", 150)), 0, MILLI),
		"fire_lit": false,
		"fire_fuel_wood": "seasoned_oak",
		"fire_intensity_milli": 0,
		"fire_hours_left_milli": 0,
		"smoke_plume_milli": 0,
		"detection_radius_mm": 65000,
		"cook_skill_milli": clampi(int(config.get("cook_skill_milli", 680)), 0, MILLI),
		"pantry": pantry,
		"fuel_stock": fuel_stock,
		"pack_meals": [],
		"buffs": {
			"warmth_milli_c": 0,
			"stamina_buff_milli": 0,
			"poison_resist_milli": 0,
			"morale_buff_milli": 0,
			"hours_left_milli": 0,
			"active_meal_recipe": "",
			"active_meal_quality": "",
		},
		"gear": {
			"blade_durability_milli": clampi(int(config.get("blade_durability_milli", 62000)), 0, 100000),
			"blade_sharpness_milli": clampi(int(config.get("blade_sharpness_milli", 920)), 500, 1400),
			"armour_durability_milli": clampi(int(config.get("armour_durability_milli", 58000)), 0, 100000),
			"armour_strap_integrity_milli": clampi(int(config.get("armour_strap_integrity_milli", 600)), 0, MILLI),
			"bowstring_waxed": false,
			"bowstring_wax_hours_milli": 0,
			"boots_waterproof_milli": clampi(int(config.get("boots_waterproof_milli", 220)), 0, MILLI),
			"boots_tallow_hours_milli": 0,
			"mud_cold_stamina_save_milli": 0,
		},
		"supplies": {
			"whetstone_uses": maxi(0, int(config.get("whetstone_uses", 6))),
			"rivet_kits": maxi(0, int(config.get("rivet_kits", 4))),
			"beeswax_cakes": maxi(0, int(config.get("beeswax_cakes", 4))),
			"tallow_jars": maxi(0, int(config.get("tallow_jars", 4))),
			"pitch_pine_sticks": maxi(0, int(config.get("pitch_pine_sticks", 4))),
		},
		"watch_roster": {
			"first_watch": {},
			"middle_watch": {},
			"dawn_watch": {},
		},
		"thermal": {},
		"last_night_report": {},
		"stats": {
			"camps_pitched": 0,
			"fires_lit": 0,
			"ignition_failures": 0,
			"meals_cooked": 0,
			"meals_eaten": 0,
			"meals_spoiled": 0,
			"gear_actions": 0,
			"nights_camped": 0,
			"ambushes_detected": 0,
			"ambushes_surprised": 0,
		},
		"cue_seq": 0,
	}

	_slots[slot_id] = state
	_recompute_camp_environment(slot_id)
	return {"ok": true, "slot_id": slot_id, "camp_id": camp_id}


func active_slots() -> Array[int]:
	var ids: Array[int] = []
	for k: Variant in _slots.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func get_slot_state(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {}
	return (_slots[slot_id] as Dictionary).duplicate(true)


# ==============================================================================
# 1. Site Pitching, Shelter Tiers, Weather & Fire-Tending Physics
# ==============================================================================

func configure_site(slot_id: int, site_cfg: Dictionary) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	if site_cfg.has("biome"):
		st["biome"] = _norm_biome(String(site_cfg["biome"]))
	if site_cfg.has("weather"):
		st["weather"] = _norm_weather(String(site_cfg["weather"]))
	if site_cfg.has("moon_phase"):
		st["moon_phase"] = _norm_moon(String(site_cfg["moon_phase"]))
	if site_cfg.has("terrain_shelter_milli"):
		st["terrain_shelter_milli"] = clampi(int(site_cfg["terrain_shelter_milli"]), 0, MILLI)
	if site_cfg.has("terrain_drainage_milli"):
		st["terrain_drainage_milli"] = clampi(int(site_cfg["terrain_drainage_milli"]), 0, MILLI)
	if site_cfg.has("tinder_moisture_milli"):
		st["tinder_moisture_milli"] = clampi(int(site_cfg["tinder_moisture_milli"]), 0, MILLI)
	else:
		# Weather + poor drainage naturally dampen exposed tinder when no shelter is pitched.
		var wspec: Dictionary = WEATHER_SPECS[String(st["weather"])]
		var damp := int(wspec["tinder_damp_rate_milli"])
		if damp > 0:
			var shelter_block := int((SHELTER_SPECS[String(st["shelter_tier"])] as Dictionary)["rain_block_milli"])
			var drainage_pen := (MILLI - int(st["terrain_drainage_milli"])) / 2
			var added := (damp * (MILLI - shelter_block)) / MILLI + (drainage_pen / 2)
			st["tinder_moisture_milli"] = clampi(int(st["tinder_moisture_milli"]) + added, 0, MILLI)

	var thermal := _recompute_camp_environment(slot_id)
	var amb_cue := resolve_biome_ambience_cue(String(st["biome"]))
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		amb_cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.camp_ground_surveyed", {"biome": String(st["biome"]).capitalize(), "label": String((WEATHER_SPECS[String(st["weather"])] as Dictionary)["label"]), "label2": String((MOON_SPECS[String(st["moon_phase"])] as Dictionary)["label"])}),
		"info",
		SoundBank.BUS_AMBIENCE
	)
	return {
		"ok": true,
		"slot_id": slot_id,
		"thermal": thermal,
		"tinder_moisture_milli": int(st["tinder_moisture_milli"]),
		"ambience_cue": amb_cue,
		"event": evt,
	}


func pitch_shelter(slot_id: int, shelter_tier: String) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var norm := shelter_tier.strip_edges().to_lower()
	if not (norm in SHELTER_TIERS):
		return {"ok": false, "error": "invalid_shelter_tier"}
	var st: Dictionary = _slots[slot_id]
	st["shelter_tier"] = norm
	st["shelter_pitched"] = true
	var stats: Dictionary = st["stats"]
	stats["camps_pitched"] = int(stats["camps_pitched"]) + 1

	var sspec: Dictionary = SHELTER_SPECS[norm]
	var thermal := _recompute_camp_environment(slot_id)
	var cue := String(sspec["pitch_cue"])
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.pitched_net_warmth_wind_block", {"label": String(sspec["label"]), "net_camp_temp_milli_": format_milli_c(int(thermal["net_camp_temp_milli_c"])), "effective_wind_block": int(int(thermal["effective_wind_block_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"slot_id": slot_id,
		"shelter_tier": norm,
		"thermal": thermal,
		"detection_radius_mm": int(st["detection_radius_mm"]),
		"event": evt,
	}


func dry_tinder(slot_id: int, reduction_milli: int = 450) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var before := int(st["tinder_moisture_milli"])
	var eff := maxi(0, reduction_milli)
	if bool(st["shelter_pitched"]):
		eff += 150
	st["tinder_moisture_milli"] = clampi(before - eff, 0, MILLI)
	return {"ok": true, "before_milli": before, "after_milli": int(st["tinder_moisture_milli"])}


func ignite_fire(
	slot_id: int,
	fuel_wood: String = "seasoned_oak",
	ignition_tool: String = "flint_and_steel",
	bundles: int = 2
) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var fw := fuel_wood.strip_edges().to_lower()
	if not (fw in FUEL_WOOD_TYPES):
		return {"ok": false, "error": "invalid_fuel_wood"}
	var tool := ignition_tool.strip_edges().to_lower()
	if not (tool in IGNITION_TOOLS):
		return {"ok": false, "error": "invalid_ignition_tool"}
	var use_bundles := clampi(bundles, 1, 10)

	var st: Dictionary = _slots[slot_id]
	var stock: Dictionary = st["fuel_stock"]
	if int(stock.get(fw, 0)) < use_bundles:
		return {"ok": false, "error": "insufficient_fuel_wood"}

	var moisture := int(st["tinder_moisture_milli"])
	var tspec: Dictionary = IGNITION_TOOL_SPECS[tool]
	var stats: Dictionary = st["stats"]

	# Soaked tinder (>= 600 milli) refuses standard bow-drill / plain flint-and-steel without pitch-pine resin!
	if moisture > int(tspec["max_tinder_moisture_milli"]):
		stats["ignition_failures"] = int(stats["ignition_failures"]) + 1
		var fail_evt := _emit_audio_and_caption(
			slot_id,
			String(st["display_name"]),
			"drip_1",
			ScreenWords.w("campcraft.campcraft_hearth_sim.soaked_tinder_wet_refuses_to", {"moisture": int(moisture / 10), "label": String(tspec["label"])}),
			"warning",
			SoundBank.BUS_SFX
		)
		return {
			"ok": false,
			"lit": false,
			"reason": "soaked_tinder_requires_pitch_pine",
			"tinder_moisture_milli": moisture,
			"ignition_tool": tool,
			"event": fail_evt,
		}

	var supplies: Dictionary = st["supplies"]
	if tool == "pitch_pine_flint":
		if int(supplies.get("pitch_pine_sticks", 0)) <= 0:
			return {"ok": false, "lit": false, "reason": "no_pitch_pine_sticks"}
		supplies["pitch_pine_sticks"] = int(supplies["pitch_pine_sticks"]) - 1

	# Deterministic spark-catch check via RealmRng (100% for pitch_pine_flint or dry flint_and_steel).
	var roll := RealmRng.draw_int_range(
		sim_seed,
		slot_id,
		RealmRng.STREAM_FIRE_IGNITE,
		RealmRng.hash_string(tool + ":" + fw),
		int(stats["fires_lit"]) + int(stats["ignition_failures"]) + 1,
		0,
		MILLI - 1
	)
	var chance_milli := int(tspec["base_success_milli"]) - (moisture / 6)
	if bool(tspec["can_ignite_soaked"]):
		chance_milli = MILLI
	elif tool == "flint_and_steel" and moisture < 350:
		chance_milli = MILLI

	if roll >= clampi(chance_milli, 100, MILLI):
		stats["ignition_failures"] = int(stats["ignition_failures"]) + 1
		var miss_evt := _emit_audio_and_caption(
			slot_id,
			String(st["display_name"]),
			"groan",
			ScreenWords.w("campcraft.campcraft_hearth_sim.sparks_sputter_out_in_damp"),
			"warning",
			SoundBank.BUS_SFX
		)
		return {"ok": false, "lit": false, "reason": "spark_failed", "event": miss_evt}

	# Consume firewood bundles & ignite!
	stock[fw] = int(stock[fw]) - use_bundles
	var fspec: Dictionary = FUEL_WOOD_SPECS[fw]
	st["fire_lit"] = true
	st["fire_fuel_wood"] = fw
	st["fire_intensity_milli"] = MILLI
	st["fire_hours_left_milli"] = int(fspec["hours_per_bundle_milli"]) * use_bundles
	st["tinder_moisture_milli"] = maxi(0, moisture - 450)
	stats["fires_lit"] = int(stats["fires_lit"]) + 1

	var thermal := _recompute_camp_environment(slot_id)
	var ignite_evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"matter_ignite",
		ScreenWords.w("campcraft.campcraft_hearth_sim.campfire_kindled_with_smoke", {"label": String(fspec["label"]), "label2": String(tspec["label"]), "smoke_plume_milli": int(int(st["smoke_plume_milli"]) / 10), "detection_radius_mm": int(int(st["detection_radius_mm"]) / MILLI)}),
		"info",
		SoundBank.BUS_SFX
	)
	var loop_cue := String(fspec["fire_cue"])
	var loop_evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		loop_cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.hearth_burns_steady_at", {"net_camp_temp_milli_": format_milli_c(int(thermal["net_camp_temp_milli_c"])), "exposure_status": String(thermal["exposure_status"]).to_upper()}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"lit": true,
		"slot_id": slot_id,
		"fuel_wood": fw,
		"fire_hours_left_milli": int(st["fire_hours_left_milli"]),
		"smoke_plume_milli": int(st["smoke_plume_milli"]),
		"detection_radius_mm": int(st["detection_radius_mm"]),
		"thermal": thermal,
		"events": [ignite_evt, loop_evt],
	}


func stoke_fire(slot_id: int, fuel_wood: String = "", bundles: int = 1) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	if not bool(st["fire_lit"]):
		return {"ok": false, "error": "fire_not_lit"}
	var fw := String(st["fire_fuel_wood"]) if fuel_wood.strip_edges() == "" else fuel_wood.strip_edges().to_lower()
	if not (fw in FUEL_WOOD_TYPES):
		return {"ok": false, "error": "invalid_fuel_wood"}
	var add_b := clampi(bundles, 1, 6)
	var stock: Dictionary = st["fuel_stock"]
	if int(stock.get(fw, 0)) < add_b:
		return {"ok": false, "error": "insufficient_fuel_wood"}
	stock[fw] = int(stock[fw]) - add_b
	var fspec: Dictionary = FUEL_WOOD_SPECS[fw]
	st["fire_fuel_wood"] = fw
	st["fire_intensity_milli"] = MILLI
	st["fire_hours_left_milli"] = int(st["fire_hours_left_milli"]) + int(fspec["hours_per_bundle_milli"]) * add_b
	var thermal := _recompute_camp_environment(slot_id)
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		String(fspec["fire_cue"]),
		ScreenWords.w("campcraft.campcraft_hearth_sim.stoked_hearth_with_bundle_s_of", {"add_b": add_b, "label": String(fspec["label"]), "fire_hours_left_mill": int(int(st["fire_hours_left_milli"]) / MILLI), "fire_hours_left_mill2": int((int(st["fire_hours_left_milli"]) % MILLI) / 100)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"fuel_wood": fw,
		"fire_hours_left_milli": int(st["fire_hours_left_milli"]),
		"smoke_plume_milli": int(st["smoke_plume_milli"]),
		"detection_radius_mm": int(st["detection_radius_mm"]),
		"thermal": thermal,
		"event": evt,
	}


func douse_fire(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	st["fire_lit"] = false
	st["fire_intensity_milli"] = 0
	st["fire_hours_left_milli"] = 0
	var thermal := _recompute_camp_environment(slot_id)
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"matter_quench_steam",
		ScreenWords.w("campcraft.campcraft_hearth_sim.coals_doused_with_earth_and"),
		"info",
		SoundBank.BUS_SFX
	)
	return {"ok": true, "thermal": thermal, "event": evt}


func compute_thermal_balance(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {}
	return _recompute_camp_environment(slot_id)


func _recompute_camp_environment(slot_id: int) -> Dictionary:
	var st: Dictionary = _slots[slot_id]
	var weather := String(st["weather"])
	var shelter := String(st["shelter_tier"])
	var wspec: Dictionary = WEATHER_SPECS[weather]
	var sspec: Dictionary = SHELTER_SPECS[shelter]

	var terrain_shelter := int(st["terrain_shelter_milli"])
	var terrain_drain := int(st["terrain_drainage_milli"])

	var eff_wind_block := mini(960, int(sspec["wind_block_milli"]) + (terrain_shelter * 220) / MILLI)
	var eff_rain_block := mini(980, int(sspec["rain_block_milli"]) + (terrain_shelter * 60) / MILLI)

	var ambient_milli_c := int(wspec["ambient_milli_c"])
	var wind_chill_milli_c := (int(wspec["wind_chill_milli_c"]) * (MILLI - eff_wind_block)) / MILLI
	var base_wet := int(wspec["wetness_chill_milli_c"])
	var drainage_extra := 0
	if weather == "rain" or weather == "blizzard":
		drainage_extra = ((MILLI - terrain_drain) * 2200) / MILLI
	var wetness_penalty_milli_c := ((base_wet + drainage_extra) * (MILLI - eff_rain_block)) / MILLI

	var shelter_insulation_milli_c := int(sspec["insulation_milli_c"])
	var hearth_radiant_milli_c := 0
	var smoke_milli := 0
	if bool(st["fire_lit"]) and int(st["fire_intensity_milli"]) > 0:
		var fw := String(st["fire_fuel_wood"])
		var fspec: Dictionary = FUEL_WOOD_SPECS[fw]
		var retention_mult := MILLI + int(sspec["hearth_retention_milli"])
		hearth_radiant_milli_c = (int(fspec["heat_milli_c"]) * retention_mult) / MILLI
		hearth_radiant_milli_c = (hearth_radiant_milli_c * int(st["fire_intensity_milli"])) / MILLI
		smoke_milli = (int(fspec["smoke_plume_milli"]) * int(st["fire_intensity_milli"])) / MILLI
		if weather == "high_wind":
			smoke_milli = mini(MILLI, (smoke_milli * 1150) / MILLI)

	var buffs: Dictionary = st["buffs"]
	var meal_warmth_milli_c := int(buffs["warmth_milli_c"]) if int(buffs["hours_left_milli"]) > 0 else 0

	var net_milli_c := ambient_milli_c - wind_chill_milli_c - wetness_penalty_milli_c \
		+ shelter_insulation_milli_c + hearth_radiant_milli_c + meal_warmth_milli_c

	var status := "cozy"
	var debuff := "none"
	if net_milli_c < 0:
		status = "hypothermia"
		debuff = "hypothermia"
	elif net_milli_c < 4000:
		status = "exposure_risk"
		debuff = "exposure"
	elif net_milli_c < 10000:
		status = "chilly"
		debuff = "mild_chill"
	elif net_milli_c < 17000:
		status = "comfortable"
		debuff = "none"

	# Compute bandit / predator detection radius in mm (trade-off between smoke plume, firelight, shelter silhouette & terrain cover)
	var base_radius_mm := 55000  # 55 m unlit camp footprint
	if bool(st["fire_lit"]):
		base_radius_mm += 42000  # firelight glow visible in night woods
		base_radius_mm += smoke_milli * 390  # green_wood (920) -> +358.8 m vs seasoned_oak (130) -> +50.7 m!
	var stealth_mult := int(sspec["stealth_mult_milli"])
	var radius_mm := (base_radius_mm * stealth_mult) / MILLI
	# Terrain shelter (pine hollow / boulder windbreak) trims detection radius up to 24%
	radius_mm = (radius_mm * (MILLI - (terrain_shelter * 240) / MILLI)) / MILLI
	# Rain/blizzard muffles visual range slightly
	var vis_mult := clampi(int(wspec["visibility_milli"]) + 150, 500, 1050)
	radius_mm = (radius_mm * vis_mult) / MILLI

	st["smoke_plume_milli"] = smoke_milli
	st["detection_radius_mm"] = maxi(25000, radius_mm)

	var thermal := {
		"ambient_milli_c": ambient_milli_c,
		"wind_chill_milli_c": wind_chill_milli_c,
		"wetness_penalty_milli_c": wetness_penalty_milli_c,
		"shelter_insulation_milli_c": shelter_insulation_milli_c,
		"hearth_radiant_milli_c": hearth_radiant_milli_c,
		"meal_warmth_milli_c": meal_warmth_milli_c,
		"net_camp_temp_milli_c": net_milli_c,
		"effective_wind_block_milli": eff_wind_block,
		"effective_rain_block_milli": eff_rain_block,
		"exposure_status": status,
		"exposure_debuff": debuff,
		"smoke_plume_milli": smoke_milli,
		"detection_radius_mm": int(st["detection_radius_mm"]),
	}
	st["thermal"] = thermal
	return thermal.duplicate(true)


# ==============================================================================
# 2. Hearth-Cooking & Trail-Stew Alchemy (8 Recipes, Quality, Buffs, Spoilage)
# ==============================================================================

func cook_recipe(slot_id: int, recipe_id: String) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var rid := recipe_id.strip_edges().to_lower()
	if not (rid in RECIPES):
		return {"ok": false, "error": "unknown_recipe"}

	var st: Dictionary = _slots[slot_id]
	var rspec: Dictionary = RECIPE_SPECS[rid]
	if bool(rspec["requires_fire"]) and not bool(st["fire_lit"]):
		return {"ok": false, "error": "fire_required_to_cook"}

	var pantry: Dictionary = st["pantry"]
	var req_ings: Dictionary = rspec["ingredients"]
	for ing_k: Variant in req_ings.keys():
		var ik := String(ing_k)
		var need := int(req_ings[ik])
		if int(pantry.get(ik, 0)) < need:
			return {"ok": false, "error": "missing_ingredient:" + ik}

	# Consume ingredients strictly deterministically
	for ing_k: Variant in req_ings.keys():
		var ik := String(ing_k)
		pantry[ik] = int(pantry[ik]) - int(req_ings[ik])

	var stats: Dictionary = st["stats"]
	var cook_seq := int(stats["meals_cooked"]) + 1
	stats["meals_cooked"] = cook_seq

	# Deterministic quality score from cook skill + hearth coal stability + shelter wind protection + RealmRng variance
	var fw := String(st["fire_fuel_wood"])
	var stability := int((FUEL_WOOD_SPECS[fw] as Dictionary)["stability_milli"])
	var wind_block := int((st["thermal"] as Dictionary).get("effective_wind_block_milli", 0))
	var variance := RealmRng.draw_int_range(
		sim_seed,
		slot_id,
		RealmRng.STREAM_CRF_FEAST,
		RealmRng.hash_string(rid),
		cook_seq,
		-160,
		180
	)
	var score_milli := int(st["cook_skill_milli"]) + (stability - 700) / 2 + (wind_block / 8) - (int(rspec["difficulty_milli"]) / 2) + variance
	var quality := "hearty"
	if score_milli < 340:
		quality = "charred"
	elif score_milli < 640:
		quality = "hearty"
	elif score_milli < 880:
		quality = "savoury"
	else:
		quality = "masterwork"

	var qmult := int(QUALITY_MULT_MILLI[quality])
	var buff_milli := int(round(buff_strength_scale * float(MILLI)))
	var warmth_val := (int(rspec["warmth_milli_c"]) * qmult) / MILLI
	var stam_val := (int(rspec["stamina_buff_milli"]) * qmult) / MILLI
	var pois_val := (int(rspec["poison_resist_milli"]) * qmult) / MILLI
	var morale_val := (int(rspec["morale_buff_milli"]) * qmult) / MILLI
	if buff_milli != MILLI:
		warmth_val = (warmth_val * buff_milli) / MILLI
		stam_val = (stam_val * buff_milli) / MILLI
		pois_val = (pois_val * buff_milli) / MILLI
		morale_val = (morale_val * buff_milli) / MILLI
	var meal_id := MEAL_ID_TAG | _next_meal_seq
	_next_meal_seq += 1

	var meal := {
		"meal_id": meal_id,
		"recipe_id": rid,
		"label": String(rspec["label"]),
		"quality": quality,
		"quality_score_milli": score_milli,
		"warmth_milli_c": warmth_val,
		"stamina_buff_milli": stam_val,
		"poison_resist_milli": pois_val,
		"morale_buff_milli": morale_val,
		"spoilage_hours_left_milli": (int(rspec["shelf_life_hours_milli"]) * (MILLI + (qmult - MILLI) / 4)) / MILLI,
		"spoil_rate_mult_milli": int(rspec["spoil_rate_mult_milli"]),
		"spoiled": false,
		"cooked_at_hour_milli": current_hour_milli,
	}
	var pack: Array = st["pack_meals"]
	pack.append(meal)

	var cue := String(rspec["cook_cue"])
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.simmered_over_shelf_life_h", {"label": String(meal["label"]), "quality": quality.to_upper(), "label2": String((FUEL_WOOD_SPECS[fw] as Dictionary)["label"]), "spoilage_hours_left_": int(int(meal["spoilage_hours_left_milli"]) / MILLI)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"slot_id": slot_id,
		"meal": meal.duplicate(true),
		"event": evt,
	}


func eat_meal(slot_id: int, meal_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var pack: Array = st["pack_meals"]
	var found_idx := -1
	for i in pack.size():
		if int((pack[i] as Dictionary)["meal_id"]) == meal_id:
			found_idx = i
			break
	if found_idx < 0:
		return {"ok": false, "error": "meal_not_found"}

	var meal: Dictionary = pack[found_idx]
	if bool(meal["spoiled"]) or int(meal["spoilage_hours_left_milli"]) <= 0:
		var spoil_evt := _emit_audio_and_caption(
			slot_id,
			String(st["display_name"]),
			"groan",
			ScreenWords.w("campcraft.campcraft_hearth_sim.discarded_spoiled_sour_to_the", {"label": String(meal["label"])}),
			"warning",
			SoundBank.BUS_SFX
		)
		return {"ok": false, "error": "meal_spoiled", "event": spoil_evt}

	pack.remove_at(found_idx)
	var buffs: Dictionary = st["buffs"]
	# Combine warmth/stamina/poison-resist/morale cleanly (keep highest per category or warm stack cap)
	buffs["warmth_milli_c"] = maxi(int(buffs["warmth_milli_c"]), int(meal["warmth_milli_c"]))
	buffs["stamina_buff_milli"] = maxi(int(buffs["stamina_buff_milli"]), int(meal["stamina_buff_milli"]))
	buffs["poison_resist_milli"] = maxi(int(buffs["poison_resist_milli"]), int(meal["poison_resist_milli"]))
	buffs["morale_buff_milli"] = maxi(int(buffs["morale_buff_milli"]), int(meal["morale_buff_milli"]))
	buffs["hours_left_milli"] = maxi(int(buffs["hours_left_milli"]), 8000)  # 8 hours active hearth nourishment
	buffs["active_meal_recipe"] = String(meal["recipe_id"])
	buffs["active_meal_quality"] = String(meal["quality"])

	var stats: Dictionary = st["stats"]
	stats["meals_eaten"] = int(stats["meals_eaten"]) + 1

	var thermal := _recompute_camp_environment(slot_id)
	var rspec: Dictionary = RECIPE_SPECS[String(meal["recipe_id"])]
	var cue := "groan" if String(meal["quality"]) == "charred" else String(rspec["eat_cue"])
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.supped_on_warmth_stamina_poison", {"label": String(meal["label"]), "quality": String(meal["quality"]).to_upper(), "warmth_milli_c": format_milli_c(int(meal["warmth_milli_c"])), "stamina_buff_milli": int(int(meal["stamina_buff_milli"]) / 10), "poison_resist_milli": int(int(meal["poison_resist_milli"]) / 10), "morale_buff_milli": int(int(meal["morale_buff_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"meal": meal.duplicate(true),
		"buffs": buffs.duplicate(true),
		"thermal": thermal,
		"event": evt,
	}


func advance_hours(slot_id: int, hours: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var hrs := maxi(1, hours)
	var delta_milli := hrs * MILLI
	current_hour_milli += delta_milli

	var st: Dictionary = _slots[slot_id]
	var weather := String(st["weather"])
	var temp_factor_milli := 750 if weather == "blizzard" else (1150 if weather == "rain" else 1000)

	var spoil_scale_milli := int(round(spoilage_scale * float(MILLI)))
	var spoiled_now := 0
	var pack: Array = st["pack_meals"]
	var stats: Dictionary = st["stats"]
	if spoil_scale_milli > 0:
		for i in pack.size():
			var m: Dictionary = pack[i]
			if bool(m["spoiled"]):
				continue
			var rate := (int(m["spoil_rate_mult_milli"]) * temp_factor_milli) / MILLI
			var decay := (delta_milli * rate) / MILLI
			if spoil_scale_milli != MILLI:
				decay = (decay * spoil_scale_milli) / MILLI
			var left := maxi(0, int(m["spoilage_hours_left_milli"]) - decay)
			m["spoilage_hours_left_milli"] = left
			if left <= 0:
				m["spoiled"] = true
				spoiled_now += 1
				stats["meals_spoiled"] = int(stats["meals_spoiled"]) + 1

	var buffs: Dictionary = st["buffs"]
	if int(buffs["hours_left_milli"]) > 0:
		var bleft := maxi(0, int(buffs["hours_left_milli"]) - delta_milli)
		buffs["hours_left_milli"] = bleft
		if bleft == 0:
			buffs["warmth_milli_c"] = 0
			buffs["stamina_buff_milli"] = 0
			buffs["poison_resist_milli"] = 0
			buffs["morale_buff_milli"] = 0
			buffs["active_meal_recipe"] = ""
			buffs["active_meal_quality"] = ""

	var gear: Dictionary = st["gear"]
	if bool(gear["bowstring_waxed"]):
		var wleft := maxi(0, int(gear["bowstring_wax_hours_milli"]) - delta_milli)
		gear["bowstring_wax_hours_milli"] = wleft
		if wleft == 0:
			gear["bowstring_waxed"] = false
	if int(gear["boots_tallow_hours_milli"]) > 0:
		var tleft := maxi(0, int(gear["boots_tallow_hours_milli"]) - delta_milli)
		gear["boots_tallow_hours_milli"] = tleft
		if tleft == 0:
			gear["mud_cold_stamina_save_milli"] = 0
			gear["boots_waterproof_milli"] = 220

	var thermal := _recompute_camp_environment(slot_id)
	return {
		"ok": true,
		"hours_advanced": hrs,
		"spoiled_now": spoiled_now,
		"thermal": thermal,
	}


# ==============================================================================
# 3. Camp Gear Maintenance Bench (Whetstone, Rivets, Bowstring Wax, Boot Tallow)
# ==============================================================================

func hone_blade(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var supplies: Dictionary = st["supplies"]
	if int(supplies.get("whetstone_uses", 0)) <= 0:
		return {"ok": false, "error": "no_whetstone_uses"}
	supplies["whetstone_uses"] = int(supplies["whetstone_uses"]) - 1

	var gear: Dictionary = st["gear"]
	var stats: Dictionary = st["stats"]
	stats["gear_actions"] = int(stats["gear_actions"]) + 1

	var dur_before := int(gear["blade_durability_milli"])
	var sharp_before := int(gear["blade_sharpness_milli"])
	var roll := RealmRng.draw_int_range(
		sim_seed, slot_id, RealmRng.STREAM_CRF_VARIANCE, RealmRng.hash_string("hone_blade"), int(stats["gear_actions"]), 0, 6000
	)
	gear["blade_durability_milli"] = clampi(dur_before + 22000 + roll, 0, 100000)
	gear["blade_sharpness_milli"] = clampi(sharp_before + 220 + (roll / 120), 500, 1380)

	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"combat_parry",
		ScreenWords.w("campcraft.campcraft_hearth_sim.honed_broadsword_on_oiled", {"blade_durability_mil": int(int(gear["blade_durability_milli"]) / MILLI), "blade_sharpness_mill": int(int(gear["blade_sharpness_milli"]) / MILLI), "blade_sharpness_mill2": "%02d" % [(int(gear["blade_sharpness_milli"]) % MILLI) / 10]}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"durability_before_milli": dur_before,
		"durability_after_milli": int(gear["blade_durability_milli"]),
		"sharpness_before_milli": sharp_before,
		"sharpness_after_milli": int(gear["blade_sharpness_milli"]),
		"event": evt,
	}


func patch_armour(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var supplies: Dictionary = st["supplies"]
	if int(supplies.get("rivet_kits", 0)) <= 0:
		return {"ok": false, "error": "no_rivet_kits"}
	supplies["rivet_kits"] = int(supplies["rivet_kits"]) - 1

	var gear: Dictionary = st["gear"]
	var stats: Dictionary = st["stats"]
	stats["gear_actions"] = int(stats["gear_actions"]) + 1

	var dur_before := int(gear["armour_durability_milli"])
	var strap_before := int(gear["armour_strap_integrity_milli"])
	var bonus := RealmRng.draw_int_range(
		sim_seed, slot_id, RealmRng.STREAM_CRF_VARIANCE, RealmRng.hash_string("patch_armour"), int(stats["gear_actions"]), 0, 5000
	)
	gear["armour_durability_milli"] = clampi(dur_before + 25000 + bonus, 0, 100000)
	gear["armour_strap_integrity_milli"] = clampi(strap_before + 340, 0, MILLI)

	var evt_rivet := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"hit_plate",
		ScreenWords.w("campcraft.campcraft_hearth_sim.peened_loose_brigandine_rivets", {"armour_durability_mi": int(int(gear["armour_durability_milli"]) / MILLI)}),
		"info",
		SoundBank.BUS_SFX
	)
	var evt_strap := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"hit_leather",
		ScreenWords.w("campcraft.campcraft_hearth_sim.buckled_fresh_oiled_leather", {"armour_strap_integri": int(int(gear["armour_strap_integrity_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"durability_before_milli": dur_before,
		"durability_after_milli": int(gear["armour_durability_milli"]),
		"strap_after_milli": int(gear["armour_strap_integrity_milli"]),
		"events": [evt_rivet, evt_strap],
	}


func wax_bowstring(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var supplies: Dictionary = st["supplies"]
	if int(supplies.get("beeswax_cakes", 0)) <= 0:
		return {"ok": false, "error": "no_beeswax_cakes"}
	supplies["beeswax_cakes"] = int(supplies["beeswax_cakes"]) - 1

	var gear: Dictionary = st["gear"]
	var stats: Dictionary = st["stats"]
	stats["gear_actions"] = int(stats["gear_actions"]) + 1

	gear["bowstring_waxed"] = true
	gear["bowstring_wax_hours_milli"] = 24000

	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"wpn_ranged_release",
		ScreenWords.w("campcraft.campcraft_hearth_sim.rubbed_warm_beeswax_into_hemp"),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"bowstring_waxed": true,
		"wax_hours_milli": int(gear["bowstring_wax_hours_milli"]),
		"rain_tension_loss_milli": compute_bow_rain_tension_loss_milli(slot_id, "rain"),
		"event": evt,
	}


func compute_bow_rain_tension_loss_milli(slot_id: int, weather_override: String = "") -> int:
	if not _slots.has(slot_id):
		return 0
	var st: Dictionary = _slots[slot_id]
	var gear: Dictionary = st["gear"]
	if bool(gear["bowstring_waxed"]) and int(gear["bowstring_wax_hours_milli"]) > 0:
		return 0
	var w := String(st["weather"]) if weather_override == "" else _norm_weather(weather_override)
	return int((WEATHER_SPECS[w] as Dictionary)["bow_rain_penalty_milli"])


func tallow_boots(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var supplies: Dictionary = st["supplies"]
	if int(supplies.get("tallow_jars", 0)) <= 0:
		return {"ok": false, "error": "no_tallow_jars"}
	supplies["tallow_jars"] = int(supplies["tallow_jars"]) - 1

	var gear: Dictionary = st["gear"]
	var stats: Dictionary = st["stats"]
	stats["gear_actions"] = int(stats["gear_actions"]) + 1

	var before_wp := int(gear["boots_waterproof_milli"])
	gear["boots_waterproof_milli"] = 960
	gear["boots_tallow_hours_milli"] = 24000
	gear["mud_cold_stamina_save_milli"] = 280  # 28% stamina saved marching in mud/rain/snow!

	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"innkeeper_polish",
		ScreenWords.w("campcraft.campcraft_hearth_sim.worked_melted_mutton_tallow"),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"waterproof_before_milli": before_wp,
		"waterproof_after_milli": int(gear["boots_waterproof_milli"]),
		"mud_cold_stamina_save_milli": int(gear["mud_cold_stamina_save_milli"]),
		"event": evt,
	}


# ==============================================================================
# 4. 3-Watch Night Rotation, Fuel Burn, Sleep Quality & Ambush Guarding
# ==============================================================================

func assign_watch_roster(slot_id: int, roster: Dictionary) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var clean_roster: Dictionary = {}
	var guarded_count := 0

	for ws: String in WATCH_SLOTS:
		var raw: Variant = roster.get(ws, null)
		if raw is Dictionary and not (raw as Dictionary).is_empty():
			var d: Dictionary = raw
			var assignee_id := String(d.get("assignee_id", "")).strip_edges()
			if assignee_id != "":
				clean_roster[ws] = {
					"assignee_id": assignee_id,
					"name": String(d.get("name", assignee_id)),
					"watcher_slot_id": int(d.get("watcher_slot_id", -1)),
					"perception_milli": clampi(int(d.get("perception_milli", 720)), 100, MILLI),
					"auto_stoke": bool(d.get("auto_stoke", true)),
				}
				guarded_count += 1
			else:
				clean_roster[ws] = {}
		else:
			clean_roster[ws] = {}

	st["watch_roster"] = clean_roster
	var evt := _emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		"ui_panel_open",
		ScreenWords.w("campcraft.campcraft_hearth_sim.night_watch_roster_posted_3", {"guarded_count": int(guarded_count)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {"ok": true, "guarded_watches": guarded_count, "roster": clean_roster.duplicate(true), "event": evt}


func simulate_night(slot_id: int, options: Dictionary = {}) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var st: Dictionary = _slots[slot_id]
	var stats: Dictionary = st["stats"]
	var night_id := NIGHT_ID_TAG | _next_night_seq
	_next_night_seq += 1
	stats["nights_camped"] = int(stats["nights_camped"]) + 1

	var weather := String(st["weather"])
	var wspec: Dictionary = WEATHER_SPECS[weather]
	var mspec: Dictionary = MOON_SPECS[String(st["moon_phase"])]
	var sspec: Dictionary = SHELTER_SPECS[String(st["shelter_tier"])]
	var roster: Dictionary = st["watch_roster"]
	var threat_level_milli := clampi(int(options.get("threat_level_milli", 320)), 0, MILLI)
	var force_ambush_watch := String(options.get("force_ambush_watch", "")).strip_edges().to_lower()

	var initial_fuel_hours_milli := int(st["fire_hours_left_milli"])
	var total_fuel_burned_milli := 0
	var stokes_performed := 0
	var fire_died_during_night := false
	var watch_reports: Array[Dictionary] = []
	var ambush_outcome := "peaceful"
	var ambush_watch := ""
	var surprise_penalty_milli := 0
	var watch_banter: Array[String] = []
	var night_events: Array[Dictionary] = []

	# Biome night ambience bed for this camp slot
	var amb_cue := resolve_biome_ambience_cue(String(st["biome"]))
	night_events.append(_emit_audio_and_caption(
		slot_id,
		String(st["display_name"]),
		amb_cue,
		ScreenWords.w("campcraft.campcraft_hearth_sim.dusk_settles_over_under_a", {"biome": String(st["biome"]).capitalize(), "label": String(mspec["label"])}),
		"info",
		SoundBank.BUS_AMBIENCE
	))

	var burn_mult := int(wspec["fire_burn_mult_milli"])

	for wi in WATCH_SLOTS.size():
		var ws: String = WATCH_SLOTS[wi]
		var hrs := int(WATCH_HOURS[ws])
		var watcher: Dictionary = roster.get(ws, {}) as Dictionary
		var guarded := not watcher.is_empty() and String(watcher.get("assignee_id", "")) != ""
		var watcher_name := String(watcher.get("name", "Unguarded")) if guarded else "Unguarded"

		# Step each hour of this watch for fuel burn & sentry auto-stoking
		var watch_burn_milli := 0
		for _h in hrs:
			if bool(st["fire_lit"]):
				var step_burn := (MILLI * burn_mult) / MILLI
				var left := int(st["fire_hours_left_milli"]) - step_burn
				watch_burn_milli += step_burn
				total_fuel_burned_milli += step_burn
				if left <= 900 and guarded and bool(watcher.get("auto_stoke", true)):
					var fw := String(st["fire_fuel_wood"])
					var stock: Dictionary = st["fuel_stock"]
					if int(stock.get(fw, 0)) > 0:
						stock[fw] = int(stock[fw]) - 1
						left += int((FUEL_WOOD_SPECS[fw] as Dictionary)["hours_per_bundle_milli"])
						stokes_performed += 1
				if left <= 0:
					st["fire_hours_left_milli"] = 0
					st["fire_lit"] = false
					st["fire_intensity_milli"] = 0
					fire_died_during_night = true
				else:
					st["fire_hours_left_milli"] = left
					st["fire_intensity_milli"] = 650 if left < 1000 else MILLI

		var watch_thermal := _recompute_camp_environment(slot_id)

		# Deterministic ambush check under smoke radius + moon/weather + threat level
		var radius_m := int(st["detection_radius_mm"]) / MILLI
		var ambush_chance_milli := clampi(
			(threat_level_milli * 450) / MILLI + (radius_m * 9) / 10 - int(mspec["stealth_cover_milli"]) / 2,
			40,
			880
		)
		var ambush_roll := RealmRng.draw_int_range(
			sim_seed,
			slot_id,
			RealmRng.STREAM_TRV_ENCOUNTER,
			RealmRng.hash_string(ws + ":" + String(st["biome"])),
			int(stats["nights_camped"]) * 10 + wi,
			0,
			MILLI - 1
		)
		var ambush_triggered := (force_ambush_watch == ws) or (force_ambush_watch == "" and ambush_outcome == "peaceful" and ambush_roll < ambush_chance_milli)

		var watch_status := "calm"
		var banter_line := ""
		if ambush_triggered:
			ambush_watch = ws
			var stealth_dc := 540 + (MILLI - int(wspec["visibility_milli"])) / 3 - int(mspec["watch_bonus_milli"])
			if guarded:
				var perc := int(watcher["perception_milli"])
				if bool(st["fire_lit"]):
					perc += 60
				var detect_roll := RealmRng.draw_int_range(
					sim_seed,
					slot_id,
					RealmRng.STREAM_TRV_ENCOUNTER,
					RealmRng.hash_string("detect:" + ws),
					int(stats["nights_camped"]) * 10 + wi,
					-80,
					160
				)
				var detected := (perc + detect_roll) >= stealth_dc
				if detected:
					watch_status = "ambush_detected"
					ambush_outcome = "ambush_detected"
					stats["ambushes_detected"] = int(stats["ambushes_detected"]) + 1
					banter_line = "%s spots prowlers in the pines! Perimeter alert — steel drawn, no surprise!" % watcher_name
					night_events.append(_emit_audio_and_caption(
						slot_id,
						watcher_name,
						"step_grass",
						banter_line,
						"warning",
						SoundBank.BUS_SFX
					))
					night_events.append(_emit_audio_and_caption(
						slot_id,
						watcher_name,
						"ui_notice_chime",
						ScreenWords.w("campcraft.campcraft_hearth_sim.watch_horn_tapped_on_camp", {"ws": ws.replace("_", " ")}),
						"warning",
						SoundBank.BUS_SFX
					))
				else:
					watch_status = "ambush_surprise"
					ambush_outcome = "ambush_surprise"
					surprise_penalty_milli = 360
					stats["ambushes_surprised"] = int(stats["ambushes_surprised"]) + 1
					banter_line = "Fog masks footsteps — raiders slip past %s and rush the camp!" % watcher_name
					night_events.append(_emit_audio_and_caption(
						slot_id,
						watcher_name,
						"actor_beast_hurt",
						banter_line,
						"critical",
						SoundBank.BUS_SFX
					))
			else:
				watch_status = "ambush_surprise"
				ambush_outcome = "ambush_surprise"
				surprise_penalty_milli = 520
				stats["ambushes_surprised"] = int(stats["ambushes_surprised"]) + 1
				banter_line = "No sentry on %s! Camp wakes in chaos to an unspotted ambush!" % ws.replace("_", " ")
				night_events.append(_emit_audio_and_caption(
					slot_id,
					String(st["display_name"]),
					"actor_beast_hurt",
					banter_line,
					"critical",
					SoundBank.BUS_SFX
				))
		else:
			if guarded:
				banter_line = _watch_banter_line(ws, watcher_name, weather, bool(st["fire_lit"]))
				night_events.append(_emit_audio_and_caption(
					slot_id,
					watcher_name,
					"fire_hearth" if bool(st["fire_lit"]) else "talk_murmur",
					banter_line,
					"info",
					SoundBank.BUS_VOICE
				))
			else:
				banter_line = "Camp slumbers unwatched through %s; embers whisper low." % ws.replace("_", " ")
				night_events.append(_emit_audio_and_caption(
					slot_id,
					String(st["display_name"]),
					"snore",
					banter_line,
					"info",
					SoundBank.BUS_SFX
				))

		watch_banter.append(banter_line)
		watch_reports.append({
			"watch": ws,
			"hours": hrs,
			"guarded": guarded,
			"watcher_name": watcher_name,
			"watcher_slot_id": int(watcher.get("watcher_slot_id", -1)) if guarded else -1,
			"fuel_burned_milli": watch_burn_milli,
			"fuel_left_milli": int(st["fire_hours_left_milli"]),
			"net_temp_milli_c": int(watch_thermal["net_camp_temp_milli_c"]),
			"exposure_status": String(watch_thermal["exposure_status"]),
			"status": watch_status,
			"banter": banter_line,
		})

	# Advance camp time & spoilage timers by 8 hours cleanly
	advance_hours(slot_id, NIGHT_TOTAL_HOURS)

	# Compute deterministic sleep-recovery quality (0..1000 milli)
	var final_thermal := _recompute_camp_environment(slot_id)
	var sleep_milli := int(sspec["sleep_comfort_milli"])
	var final_temp := int(final_thermal["net_camp_temp_milli_c"])
	if final_temp >= 15000:
		sleep_milli += 140
	elif final_temp >= 8000:
		sleep_milli += 60
	elif final_temp < 0:
		sleep_milli -= 420
	elif final_temp < 4000:
		sleep_milli -= 220

	if fire_died_during_night:
		sleep_milli -= 140
	var buffs: Dictionary = st["buffs"]
	sleep_milli += int(buffs["morale_buff_milli"]) / 4
	if ambush_outcome == "ambush_detected":
		sleep_milli -= 110
	elif ambush_outcome == "ambush_surprise":
		sleep_milli -= 380

	# Co-op / companion watch fatigue sharing: more unique watchers = better uninterrupted sleep!
	var unique_watchers: Dictionary = {}
	for ws: String in WATCH_SLOTS:
		var w: Dictionary = roster.get(ws, {}) as Dictionary
		var aid := String(w.get("assignee_id", ""))
		if aid != "":
			unique_watchers[aid] = true
	if unique_watchers.size() >= 3:
		sleep_milli += 90
	elif unique_watchers.size() == 2:
		sleep_milli += 45
	sleep_milli = clampi(sleep_milli, 100, MILLI)

	var report := {
		"ok": true,
		"night_id": night_id,
		"slot_id": slot_id,
		"hours_elapsed": NIGHT_TOTAL_HOURS,
		"initial_fuel_hours_milli": initial_fuel_hours_milli,
		"fuel_burned_milli": total_fuel_burned_milli,
		"fuel_remaining_milli": int(st["fire_hours_left_milli"]),
		"stokes_performed": stokes_performed,
		"fire_died_during_night": fire_died_during_night,
		"sleep_recovery_milli": sleep_milli,
		"ambush_outcome": ambush_outcome,
		"ambush_watch": ambush_watch,
		"surprise_penalty_milli": surprise_penalty_milli,
		"unique_watchers": unique_watchers.size(),
		"watches": watch_reports,
		"banter": watch_banter,
		"final_thermal": final_thermal,
	}
	st["last_night_report"] = report.duplicate(true)
	return report


static func _watch_banter_line(ws: String, watcher_name: String, weather: String, fire_lit: bool) -> String:
	match ws:
		"first_watch":
			return "%s tends the evening embers; pine needles crackle under %s skies." % [watcher_name, weather] if fire_lit else "%s keeps silent first watch in cold darkness." % watcher_name
		"middle_watch":
			return "%s turns a seasoned oak log at midnight; owls call across the ridge." % watcher_name if fire_lit else "%s scans the midnight tree-line with cloak pulled tight." % watcher_name
		_:
			return "%s banks the dawn coals and sets the kettle as silver mist lifts." % watcher_name if fire_lit else "%s greets the pale grey dawn — all perimeter tracks clear." % watcher_name


# ==============================================================================
# Audio & Caption Emission (Strictly Verified Against `res://audio/sounds.json`)
# ==============================================================================

func resolve_biome_ambience_cue(biome: String) -> String:
	var nb := _norm_biome(biome)
	return String(BIOME_AMBIENCE_MAP.get(nb, "amb_highland"))


func _emit_audio_and_caption(
	slot_id: int,
	speaker: String,
	cue_id: String,
	caption_text: String,
	severity: String,
	bus: StringName
) -> Dictionary:
	event_seq += 1
	var safe_slot := clampi(slot_id, 0, MAX_SLOT_ID)
	var slot_seq := event_seq
	if _slots.has(safe_slot):
		var st: Dictionary = _slots[safe_slot]
		slot_seq = int(st["cue_seq"]) + 1
		st["cue_seq"] = slot_seq

	var verified := _catalog.has(cue_id)
	var kind := String((_catalog.get(cue_id, {}) as Dictionary).get("kind", "sfx"))
	var pitch_delta := RealmRng.draw_int_range(
		sim_seed,
		safe_slot,
		RealmRng.STREAM_CNT_TEXT,
		RealmRng.hash_string(cue_id),
		slot_seq,
		-35,
		35
	)
	var pitch_milli := MILLI + pitch_delta

	var audio_rec := {
		"seq": event_seq,
		"slot_seq": slot_seq,
		"hour_milli": current_hour_milli,
		"slot_id": safe_slot,
		"speaker": speaker,
		"cue_id": cue_id,
		"kind": kind,
		"bus": String(bus),
		"verified_in_catalog": verified,
		"pitch_milli": pitch_milli,
		"severity": severity,
		"played_live": false,
	}

	var cap_rec := {
		"seq": event_seq,
		"hour_milli": current_hour_milli,
		"slot_id": safe_slot,
		"speaker": speaker,
		"cue_id": cue_id,
		"caption_text": caption_text,
		"bus": String(bus),
		"severity": severity,
	}

	if is_instance_valid(_sound_bank):
		var pitch_f := clampf(float(pitch_milli) / 1000.0, 0.5, 2.0)
		var receipt := _sound_bank.play_3d(
			StringName(cue_id),
			Vector3.ZERO,
			bus,
			sim_seed,
			safe_slot,
			pitch_f,
			0.0,
			24.0,
			caption_text
		)
		audio_rec["played_live"] = bool(receipt.get("ok", false))

	# Strictly per-slot isolated CaptionStrip push (Slot 0 never leaks to Slot 1!)
	if _caption_strips.has(safe_slot):
		var strip: CaptionStrip = _caption_strips[safe_slot]
		if is_instance_valid(strip):
			strip.push_caption(
				StringName(cue_id),
				caption_text,
				bus,
				speaker,
				bus == SoundBank.BUS_VOICE
			)

	_audio_log.append(audio_rec)
	if _audio_log.size() > MAX_AUDIO_LOG:
		_audio_log.pop_front()
	_caption_log.append(cap_rec)
	if _caption_log.size() > MAX_CAPTION_LOG:
		_caption_log.pop_front()

	return {"audio": audio_rec, "caption": cap_rec}


func get_audio_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _audio_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


func get_caption_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _caption_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


# ==============================================================================
# Lossless `$i64` Plain-Dict Persistence & Canonical SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slots[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"sim_seed": sim_seed,
		"current_hour_milli": current_hour_milli,
		"event_seq": event_seq,
		"next_camp_seq": _next_camp_seq,
		"next_meal_seq": _next_meal_seq,
		"next_night_seq": _next_night_seq,
		"catalog_count": _catalog_count,
		"slots": slots_out,
		"audio_log": _audio_log.duplicate(true),
		"caption_log": _caption_log.duplicate(true),
	}
	return RealmRng.encode_json_safe(raw, true) as Dictionary


func import_state_dict(d: Dictionary) -> void:
	import_state_dict_checked(d)


func import_state_dict_checked(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	var dec := RealmRng.decode_json_safe_checked(d)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}
	var root_d: Dictionary = dec["value"]
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	sim_seed = int(root_d.get("sim_seed", 8842884288428842))
	current_hour_milli = int(root_d.get("current_hour_milli", 0))
	event_seq = int(root_d.get("event_seq", 0))
	_next_camp_seq = int(root_d.get("next_camp_seq", 1))
	_next_meal_seq = int(root_d.get("next_meal_seq", 1))
	_next_night_seq = int(root_d.get("next_night_seq", 1))

	var new_slots: Dictionary = {}
	var slots_d: Variant = root_d.get("slots", {})
	if slots_d is Dictionary:
		for ks: Variant in (slots_d as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				return {"ok": false, "error": "invalid_slot_key"}
			var sid := kstr.to_int()
			var sv: Variant = (slots_d as Dictionary)[ks]
			if not (sv is Dictionary):
				return {"ok": false, "error": "slot_not_dict"}
			var sd := (sv as Dictionary).duplicate(true)
			var hex_check := RealmRng.from_hex64(sd.get("slot_id_i64", ""))
			if not bool(hex_check["ok"]) or int(hex_check["value"]) != sid:
				return {"ok": false, "error": "slot_id_hex_mismatch"}
			sd.erase("slot_id_i64")
			_restore_slot_types(sd, sid)
			new_slots[sid] = sd

	_slots = new_slots
	_audio_log.clear()
	for a_v: Variant in (root_d.get("audio_log", []) as Array):
		if a_v is Dictionary:
			_audio_log.append((a_v as Dictionary).duplicate(true))
	_caption_log.clear()
	for c_v: Variant in (root_d.get("caption_log", []) as Array):
		if c_v is Dictionary:
			_caption_log.append((c_v as Dictionary).duplicate(true))

	return {"ok": true, "slots": _slots.size(), "current_hour_milli": current_hour_milli}


func _restore_slot_types(sd: Dictionary, sid: int) -> void:
	sd["slot_id"] = sid
	for ik: String in [
		"person_id", "camp_id", "terrain_shelter_milli", "terrain_drainage_milli",
		"tinder_moisture_milli", "fire_intensity_milli", "fire_hours_left_milli",
		"smoke_plume_milli", "detection_radius_mm", "cook_skill_milli", "cue_seq",
	]:
		sd[ik] = int(sd.get(ik, 0))
	if sd.get("buffs", null) is Dictionary:
		var b: Dictionary = sd["buffs"]
		for bk: String in ["warmth_milli_c", "stamina_buff_milli", "poison_resist_milli", "morale_buff_milli", "hours_left_milli"]:
			b[bk] = int(b.get(bk, 0))
	if sd.get("gear", null) is Dictionary:
		var g: Dictionary = sd["gear"]
		for gk: String in [
			"blade_durability_milli", "blade_sharpness_milli", "armour_durability_milli",
			"armour_strap_integrity_milli", "bowstring_wax_hours_milli",
			"boots_waterproof_milli", "boots_tallow_hours_milli", "mud_cold_stamina_save_milli",
		]:
			g[gk] = int(g.get(gk, 0))
	if sd.get("supplies", null) is Dictionary:
		var sp: Dictionary = sd["supplies"]
		for sk: String in sp.keys():
			sp[sk] = int(sp[sk])
	if sd.get("stats", null) is Dictionary:
		var st: Dictionary = sd["stats"]
		for stk: String in st.keys():
			st[stk] = int(st[stk])


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())


# ==============================================================================
# Formatting & Normalization Helpers
# ==============================================================================

static func format_milli_c(milli_c: int) -> String:
	var sign_s := "-" if milli_c < 0 else "+"
	var abs_v := absi(milli_c)
	var whole := abs_v / MILLI
	var tenth := (abs_v % MILLI) / 100
	return "%s%d.%d°C" % [sign_s, whole, tenth]


static func _norm_biome(b: String) -> String:
	var s := b.strip_edges().to_lower()
	return s if BIOME_AMBIENCE_MAP.has(s) else "highland"


static func _norm_weather(w: String) -> String:
	var s := w.strip_edges().to_lower()
	return s if (s in WEATHER_TYPES) else "clear"


static func _norm_moon(m: String) -> String:
	var s := m.strip_edges().to_lower()
	return s if (s in MOON_PHASES) else "crescent"
