class_name WildlifeEcologySim
extends RefCounted
## Deterministic `$i64` Fixed-Point Wildlife Ecology, Predator-Prey Food-Web,
## Weather/Lunar Ambush, Wind-Scent & Hunter's Tracking Spoor Simulator (`game/monsters/ecology/`).
##
## Guarantees:
##   - Pure `$i64` integer fixed-point milli-unit arithmetic (`MILLI = 1000`) & counter-based `RealmRng`
##     streams — ZERO `randf()` / `randi()` / `RandomNumberGenerator`, ZERO float drift, ZERO NaN.
##   - 6 Distinct Biome Food-Webs (`temperate_woodland`, `highland_moor`, `wetland_marsh`,
##     `frozen_taiga`, `arid_steppe`, `dark_mire` respecting `content.dark_places`).
##   - Lotka-Volterra trophic cascades: herbivore over-hunting starves predators -> spikes
##     `road_raid_pressure` -> emits `predator_road_raid` consequence events; predator culling
##     triggers herbivore rebound & forage depletion; deep winter triggers lowland `herd_migration`.
##   - Wind-scent physics in `$i64` milli-meters using a deterministic integer cosine table.
##   - Hunter's spoor trails with freshness decay, species ID confidence, G-33 colour-blind-safe
##     distinct geometric shape glyphs, and `gore_level="off"` filtering (`blood_trail` -> `crushed_fern`).
##   - 100% verified on-disk MP3 audio cue mapping against `res://audio/sounds.json`.
##   - Strictly MULTIPLAYER_READY via `PlayerSlots` (ZERO `player_id = 0` singleton assumptions).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + SHA-256 `state_digest()`.

const SCHEMA_FORMAT := "realm-wildlife-ecology-sim/1"
const SCHEMA_VERSION := 1
const MILLI := 1000

const MAX_FORAGE_MILLI := 100000
const MAX_PRESSURE_MILLI := 100000
const MAX_POP_MILLI := 500000
const RAID_PRESSURE_THRESHOLD_MILLI := 60000
const APEX_AWAKEN_THRESHOLD_MILLI := 3500
const REBOUND_HERB_RATIO_MILLI := 1180

const BIOME_ORDER: Array[String] = [
	"temperate_woodland",
	"highland_moor",
	"wetland_marsh",
	"frozen_taiga",
	"arid_steppe",
	"dark_mire",
]

const SEASON_ORDER: Array[String] = ["spring", "summer", "autumn", "winter"]
const WEATHER_ORDER: Array[String] = ["clear", "mist", "rain", "storm", "blizzard"]
const LUNAR_ORDER: Array[String] = ["new_moon", "crescent", "half_moon", "full_moon", "blood_moon"]

const SPOOR_KINDS: Array[String] = [
	"hoofprint",
	"claw_bark",
	"torn_fur",
	"scat_sign",
	"blood_trail",
	"arcane_scorch",
]

const HARVEST_DISPLAY_OPTIONS: Array[String] = [
	"auto",
	"inventory_only",
]

## G-33 colour-blind-safe shape glyph registry (every canonical spoor kind + non-gore remap has a unique shape).
const SPOOR_GLYPHS := {
	"hoofprint": {
		"shape_glyph": "chevron_hoof",
		"badge_token": "^V",
		"label": "Cloven Hoofprint",
		"accent_hex": "#74e8c8",
		"audio_cue": "step_grass",
		"is_gore": false,
	},
	"claw_bark": {
		"shape_glyph": "triple_slash",
		"badge_token": "///",
		"label": "Claw-Scored Bark",
		"accent_hex": "#f2b84b",
		"audio_cue": "step_wood_1",
		"is_gore": false,
	},
	"torn_fur": {
		"shape_glyph": "tuft_diamond",
		"badge_token": "<>",
		"label": "Snagged Fur Tuft",
		"accent_hex": "#e2cfa2",
		"audio_cue": "rat_sniff",
		"is_gore": false,
	},
	"scat_sign": {
		"shape_glyph": "ring_scat",
		"badge_token": "(o)",
		"label": "Territory Scat Sign",
		"accent_hex": "#9bd468",
		"audio_cue": "step_dirt_1",
		"is_gore": false,
	},
	"blood_trail": {
		"shape_glyph": "droplet_triangle",
		"badge_token": "/!\\",
		"label": "Wounded Blood Trail",
		"accent_hex": "#f06854",
		"audio_cue": "step_dirt_2",
		"is_gore": true,
	},
	"crushed_fern": {
		"shape_glyph": "fern_chevron",
		"badge_token": "/\\\\",
		"label": "Crushed Fern Trail",
		"accent_hex": "#8ae070",
		"audio_cue": "step_grass",
		"is_gore": false,
	},
	"arcane_scorch": {
		"shape_glyph": "star_scorch",
		"badge_token": "*",
		"label": "Arcane Scorch Mark",
		"accent_hex": "#88d4ff",
		"audio_cue": "spell_mind_cast",
		"is_gore": false,
	},
}

## Verified species registry: every audio cue maps to an on-disk MP3 in `res://audio/sounds.json`.
const SPECIES_DEFS := {
	# 1. temperate_woodland
	"red_deer": {
		"display_name": "Red Deer",
		"biome_id": "temperate_woodland",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "hoofprint",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_grass",
		"alert_cue": "step_dirt_1",
		"scent_sensitivity_milli": 1150,
	},
	"wild_boar": {
		"display_name": "Wild Boar",
		"biome_id": "temperate_woodland",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "scat_sign",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_2",
		"alert_cue": "step_dirt_1",
		"scent_sensitivity_milli": 1000,
	},
	"dire_wolf_pack": {
		"display_name": "Dire Wolf Pack",
		"biome_id": "temperate_woodland",
		"tier": "predator",
		"body_plan": "quadruped_canid",
		"default_spoor": "claw_bark",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_grass",
		"alert_cue": "rat_sniff",
		"scent_sensitivity_milli": 1450,
	},
	"old_wood_leshy": {
		"display_name": "Old-Wood Leshy",
		"biome_id": "temperate_woodland",
		"tier": "apex",
		"body_plan": "plant_mass",
		"default_spoor": "arcane_scorch",
		"nocturnal": true,
		"hurt_cue": "actor_construct_hurt",
		"death_cue": "actor_construct_death",
		"step_cue": "step_wood_1",
		"alert_cue": "spell_air_cast",
		"scent_sensitivity_milli": 1100,
	},
	"night_stalker": {
		"display_name": "Night Stalker",
		"biome_id": "temperate_woodland",
		"tier": "apex",
		"body_plan": "spirit",
		"default_spoor": "arcane_scorch",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_spirit_hurt",
		"death_cue": "actor_spirit_death",
		"step_cue": "moth_flutter",
		"alert_cue": "spell_mind_cast",
		"scent_sensitivity_milli": 1300,
	},

	# 2. highland_moor
	"mountain_ibex": {
		"display_name": "Mountain Ibex",
		"biome_id": "highland_moor",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "hoofprint",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_stone_1",
		"alert_cue": "step_stone_2",
		"scent_sensitivity_milli": 1100,
	},
	"moor_hare": {
		"display_name": "Moor Hare",
		"biome_id": "highland_moor",
		"tier": "herbivore",
		"body_plan": "quadruped_feline",
		"default_spoor": "torn_fur",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_grass",
		"alert_cue": "rat_skitter",
		"scent_sensitivity_milli": 1050,
	},
	"crag_lynx": {
		"display_name": "Crag Lynx",
		"biome_id": "highland_moor",
		"tier": "predator",
		"body_plan": "quadruped_feline",
		"default_spoor": "claw_bark",
		"nocturnal": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_stone_1",
		"alert_cue": "rat_sniff",
		"scent_sensitivity_milli": 1250,
	},
	"highland_wyvern": {
		"display_name": "Highland Wyvern",
		"biome_id": "highland_moor",
		"tier": "apex",
		"body_plan": "dragon_winged",
		"default_spoor": "claw_bark",
		"nocturnal": false,
		"hurt_cue": "actor_reptile_hurt",
		"death_cue": "actor_reptile_death",
		"step_cue": "bats_takeoff",
		"alert_cue": "spell_air_cast",
		"scent_sensitivity_milli": 1200,
	},

	# 3. wetland_marsh
	"fen_crane": {
		"display_name": "Fen Crane",
		"biome_id": "wetland_marsh",
		"tier": "herbivore",
		"body_plan": "avian_large",
		"default_spoor": "hoofprint",
		"nocturnal": false,
		"hurt_cue": "actor_avian_hurt",
		"death_cue": "actor_avian_death",
		"step_cue": "step_water_1",
		"alert_cue": "splash",
		"scent_sensitivity_milli": 850,
	},
	"bog_boar": {
		"display_name": "Bog Boar",
		"biome_id": "wetland_marsh",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "scat_sign",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_water_2",
		"alert_cue": "splash",
		"scent_sensitivity_milli": 1000,
	},
	"marsh_drake": {
		"display_name": "Marsh Drake",
		"biome_id": "wetland_marsh",
		"tier": "predator",
		"body_plan": "reptile_low",
		"default_spoor": "claw_bark",
		"nocturnal": true,
		"hurt_cue": "actor_reptile_hurt",
		"death_cue": "actor_reptile_death",
		"step_cue": "step_water_1",
		"alert_cue": "water_lap",
		"scent_sensitivity_milli": 1200,
	},
	"bog_wight": {
		"display_name": "Bog Wight",
		"biome_id": "wetland_marsh",
		"tier": "apex",
		"body_plan": "spirit",
		"default_spoor": "arcane_scorch",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_spirit_hurt",
		"death_cue": "actor_spirit_death",
		"step_cue": "bone_rattle",
		"alert_cue": "spell_rot_cast",
		"scent_sensitivity_milli": 1350,
	},

	# 4. frozen_taiga
	"snow_caribou": {
		"display_name": "Snow Caribou",
		"biome_id": "frozen_taiga",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "hoofprint",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_1",
		"alert_cue": "step_dirt_2",
		"scent_sensitivity_milli": 1200,
	},
	"arctic_fox": {
		"display_name": "Arctic Fox",
		"biome_id": "frozen_taiga",
		"tier": "herbivore",
		"body_plan": "quadruped_canid",
		"default_spoor": "torn_fur",
		"nocturnal": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_1",
		"alert_cue": "rat_sniff",
		"scent_sensitivity_milli": 1300,
	},
	"frost_bear": {
		"display_name": "Frost Bear",
		"biome_id": "frozen_taiga",
		"tier": "predator",
		"body_plan": "quadruped_heavy",
		"default_spoor": "claw_bark",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_2",
		"alert_cue": "spell_cold_cast",
		"scent_sensitivity_milli": 1400,
	},
	"winter_wendigo": {
		"display_name": "Winter Wendigo",
		"biome_id": "frozen_taiga",
		"tier": "apex",
		"body_plan": "spirit",
		"default_spoor": "arcane_scorch",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_spirit_hurt",
		"death_cue": "actor_spirit_death",
		"step_cue": "bone_snap",
		"alert_cue": "spell_cold_cast",
		"scent_sensitivity_milli": 1500,
	},

	# 5. arid_steppe
	"steppe_antelope": {
		"display_name": "Steppe Antelope",
		"biome_id": "arid_steppe",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "hoofprint",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_1",
		"alert_cue": "step_stone_1",
		"scent_sensitivity_milli": 1150,
	},
	"rock_hyrax": {
		"display_name": "Rock Hyrax",
		"biome_id": "arid_steppe",
		"tier": "herbivore",
		"body_plan": "quadruped_feline",
		"default_spoor": "scat_sign",
		"nocturnal": false,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_stone_2",
		"alert_cue": "rat_skitter",
		"scent_sensitivity_milli": 950,
	},
	"dune_jackal": {
		"display_name": "Dune Jackal",
		"biome_id": "arid_steppe",
		"tier": "predator",
		"body_plan": "quadruped_canid",
		"default_spoor": "torn_fur",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_2",
		"alert_cue": "rat_sniff",
		"scent_sensitivity_milli": 1350,
	},
	"sand_basilisk": {
		"display_name": "Sand Basilisk",
		"biome_id": "arid_steppe",
		"tier": "apex",
		"body_plan": "serpentine",
		"default_spoor": "claw_bark",
		"nocturnal": true,
		"hurt_cue": "actor_reptile_hurt",
		"death_cue": "actor_reptile_death",
		"step_cue": "step_stone_1",
		"alert_cue": "spider_scuttle",
		"scent_sensitivity_milli": 1250,
	},

	# 6. dark_mire
	"pale_moth_stag": {
		"display_name": "Pale Moth-Stag",
		"biome_id": "dark_mire",
		"tier": "herbivore",
		"body_plan": "quadruped_heavy",
		"default_spoor": "hoofprint",
		"nocturnal": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "moth_flutter",
		"alert_cue": "moth_tap",
		"scent_sensitivity_milli": 1200,
	},
	"carrion_hound": {
		"display_name": "Carrion Hound",
		"biome_id": "dark_mire",
		"tier": "predator",
		"body_plan": "quadruped_canid",
		"default_spoor": "torn_fur",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"hurt_cue": "actor_beast_hurt",
		"death_cue": "actor_beast_death",
		"step_cue": "step_dirt_2",
		"alert_cue": "bone_rattle",
		"scent_sensitivity_milli": 1400,
	},
	"shadow_stalker": {
		"display_name": "Shadow Stalker",
		"biome_id": "dark_mire",
		"tier": "apex",
		"body_plan": "spirit",
		"default_spoor": "arcane_scorch",
		"nocturnal": true,
		"is_wolf_or_wight": true,
		"dark_places_gated": true,
		"hurt_cue": "actor_spirit_hurt",
		"death_cue": "actor_spirit_death",
		"step_cue": "bat_flap",
		"alert_cue": "spell_mind_cast",
		"scent_sensitivity_milli": 1500,
	},
}

## 6 Canonical Biome Food-Web Definitions (all numeric parameters in `$i64` milli-units).
const BIOME_DEFS := {
	"temperate_woodland": {
		"display_name": "Temperate Woodland",
		"ambience_cue": "amb_temperate",
		"water_cue": "water_stream",
		"step_cue": "step_grass",
		"herbivores": ["red_deer", "wild_boar"],
		"predators": ["dire_wolf_pack"],
		"apex": ["old_wood_leshy", "night_stalker"],
		"init_forage_milli": 78000,
		"init_herbivore_milli": 64000,
		"init_predator_milli": 18000,
		"init_apex_milli": 2400,
		"carrying_capacity_milli": 95000,
		"forage_regrow_milli": 5400,
		"winter_refuge": true,
		"winter_migration_target": "",
		"base_ambush_milli": 220,
		"base_territory_mm": 420000,
		"dark_places_gated_apex": false,
	},
	"highland_moor": {
		"display_name": "Highland Moor",
		"ambience_cue": "amb_highland",
		"water_cue": "water_stream",
		"step_cue": "step_stone_1",
		"herbivores": ["mountain_ibex", "moor_hare"],
		"predators": ["crag_lynx"],
		"apex": ["highland_wyvern"],
		"init_forage_milli": 68000,
		"init_herbivore_milli": 52000,
		"init_predator_milli": 14500,
		"init_apex_milli": 2100,
		"carrying_capacity_milli": 82000,
		"forage_regrow_milli": 4600,
		"winter_refuge": false,
		"winter_migration_target": "temperate_woodland",
		"base_ambush_milli": 240,
		"base_territory_mm": 540000,
		"dark_places_gated_apex": false,
	},
	"wetland_marsh": {
		"display_name": "Wetland Marsh",
		"ambience_cue": "amb_wetland",
		"water_cue": "water_lap",
		"step_cue": "step_water_1",
		"herbivores": ["fen_crane", "bog_boar"],
		"predators": ["marsh_drake"],
		"apex": ["bog_wight"],
		"init_forage_milli": 80000,
		"init_herbivore_milli": 58000,
		"init_predator_milli": 15500,
		"init_apex_milli": 2600,
		"carrying_capacity_milli": 88000,
		"forage_regrow_milli": 5200,
		"winter_refuge": true,
		"winter_migration_target": "",
		"base_ambush_milli": 270,
		"base_territory_mm": 460000,
		"dark_places_gated_apex": false,
	},
	"frozen_taiga": {
		"display_name": "Frozen Taiga",
		"ambience_cue": "amb_cold",
		"water_cue": "water_stream",
		"step_cue": "step_dirt_1",
		"herbivores": ["snow_caribou", "arctic_fox"],
		"predators": ["frost_bear"],
		"apex": ["winter_wendigo"],
		"init_forage_milli": 56000,
		"init_herbivore_milli": 48000,
		"init_predator_milli": 13500,
		"init_apex_milli": 2300,
		"carrying_capacity_milli": 74000,
		"forage_regrow_milli": 3900,
		"winter_refuge": false,
		"winter_migration_target": "temperate_woodland",
		"base_ambush_milli": 260,
		"base_territory_mm": 610000,
		"dark_places_gated_apex": false,
	},
	"arid_steppe": {
		"display_name": "Arid Steppe",
		"ambience_cue": "amb_arid",
		"water_cue": "water_lap",
		"step_cue": "step_dirt_2",
		"herbivores": ["steppe_antelope", "rock_hyrax"],
		"predators": ["dune_jackal"],
		"apex": ["sand_basilisk"],
		"init_forage_milli": 54000,
		"init_herbivore_milli": 46000,
		"init_predator_milli": 13000,
		"init_apex_milli": 2000,
		"carrying_capacity_milli": 70000,
		"forage_regrow_milli": 3800,
		"winter_refuge": false,
		"winter_migration_target": "wetland_marsh",
		"base_ambush_milli": 230,
		"base_territory_mm": 580000,
		"dark_places_gated_apex": false,
	},
	"dark_mire": {
		"display_name": "Dark Mire",
		"ambience_cue": "amb_dark",
		"water_cue": "water_lap",
		"step_cue": "step_water_2",
		"herbivores": ["pale_moth_stag"],
		"predators": ["carrion_hound"],
		"apex": ["shadow_stalker"],
		"init_forage_milli": 60000,
		"init_herbivore_milli": 42000,
		"init_predator_milli": 14000,
		"init_apex_milli": 3100,
		"carrying_capacity_milli": 72000,
		"forage_regrow_milli": 4100,
		"winter_refuge": false,
		"winter_migration_target": "",
		"base_ambush_milli": 340,
		"base_territory_mm": 520000,
		"dark_places_gated_apex": true,
	},
}

## Deterministic integer cosine table in milli-units for 0..90 degrees (step 5 deg, linearly interpolated).
const _COS_Q1_STEP5: PackedInt32Array = [
	1000, 996, 985, 966, 940, 906, 866, 819, 766, 707,
	643, 574, 500, 423, 342, 259, 174, 87, 0,
]

var world_seed: int = 20261213
var day: int = 0
var hour_of_day: int = 21
var season: String = "autumn"
var weather: String = "mist"
var lunar_phase: String = "full_moon"
var is_night: bool = true
var wind_dir_deg: int = 225          # Direction wind travels TOWARD (0=N, 90=E, 180=S, 270=W)
var wind_speed_mmps: int = 4800      # 4.800 m/s in milli-m/s
var dark_places_level: int = 1000    # Mirrors `content.dark_places` (0 = suppressed, 1000 = standard)
var knob_migration_rate: float = 1.0 # Mirrors `monsters.migration_rate` [0.0, 3.0]
var knob_gore_decay_days: float = 3.0 # Mirrors `content.gore_decay_days` [0.5, 30.0]
var knob_monsters_harvest_display: String = "auto" # Mirrors `monsters.harvest_display` ("auto" | "inventory_only")

var next_event_id: int = 1
var next_trail_id: int = 1

var biomes: Dictionary = {}          # biome_id -> Dictionary ($i64 milli-unit state)
var consequence_events: Array[Dictionary] = []
var spoor_trails: Dictionary = {}    # str(trail_id) -> Dictionary

## Strictly multi-slot PlayerSlots state (ZERO player singletons!)
var player_slots: PlayerSlots = null
var slot_ledgers: Dictionary = {}    # str(slot) -> Dictionary (kills, tracking_xp_milli, trail_ids, prefs)


func _init(p_world_seed: int = 20261213, p_dark_places_level: int = 1000, p_slots: PlayerSlots = null) -> void:
	world_seed = p_world_seed
	dark_places_level = maxi(0, p_dark_places_level)
	player_slots = p_slots if p_slots != null else PlayerSlots.new()
	_reset_biomes()
	sync_player_slots()


func _reset_biomes() -> void:
	biomes.clear()
	consequence_events.clear()
	spoor_trails.clear()
	day = 0
	next_event_id = 1
	next_trail_id = 1
	for bid: String in BIOME_ORDER:
		var def: Dictionary = BIOME_DEFS[bid]
		var apex_init: int = int(def["init_apex_milli"])
		if bool(def["dark_places_gated_apex"]) and dark_places_level <= 0:
			apex_init = 0
		biomes[bid] = {
			"biome_id": bid,
			"forage_stock": int(def["init_forage_milli"]),
			"herbivore_pop": int(def["init_herbivore_milli"]),
			"predator_pop": int(def["init_predator_milli"]),
			"apex_pop": apex_init,
			"road_raid_pressure": 12000,
			"carrying_capacity": int(def["carrying_capacity_milli"]),
			"migration_in_milli": 0,
			"migration_out_milli": 0,
			"starvation_days": 0,
			"overgraze_days": 0,
			"last_raid_day": -100,
			"last_migration_day": -100,
			"last_apex_day": -100,
			"last_rebound_day": -100,
			"predators_culled_recent": 0,
			"herbivores_hunted_recent": 0,
			"peak_herbivore_pop": int(def["init_herbivore_milli"]),
			"min_herbivore_pop": int(def["init_herbivore_milli"]),
			"baseline_herbivore_pop": int(def["init_herbivore_milli"]),
			"baseline_forage_stock": int(def["init_forage_milli"]),
		}


# ------------------------------------------------------------------ PlayerSlots (Multi-Slot, Zero Singleton)

func bind_player_slots(p_slots: PlayerSlots) -> void:
	if p_slots != null:
		player_slots = p_slots
		sync_player_slots()


func sync_player_slots() -> void:
	if player_slots == null:
		return
	for row_v: Variant in player_slots.players():
		if row_v is Dictionary:
			var s := int((row_v as Dictionary).get("slot", -1))
			if s >= 0:
				_ensure_slot_ledger(s, int((row_v as Dictionary).get("person", 0)))


func register_hunter_slot(slot: int, person_id: int = 0, prefs: Dictionary = {}) -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid_slot"}
	if player_slots != null and not player_slots.is_active(slot):
		player_slots.join(person_id if person_id > 0 else (7000 + slot), day, slot)
	var rec := _ensure_slot_ledger(slot, person_id)
	if not prefs.is_empty():
		set_slot_prefs(slot, prefs)
	return {"ok": true, "slot": slot, "ledger": rec.duplicate(true)}


func _ensure_slot_ledger(slot: int, person_id: int = 0) -> Dictionary:
	var sk := str(slot)
	if not slot_ledgers.has(sk):
		slot_ledgers[sk] = {
			"slot": slot,
			"person_id": person_id if person_id > 0 else (player_slots.person_of(slot) if player_slots != null else 0),
			"tracking_skill_milli": 650,
			"hunts_by_biome": {},
			"kills_by_tier": {"herbivore": 0, "predator": 0, "apex": 0},
			"kills_by_species": {},
			"discovered_trail_ids": [],
			"prefs": {
				"gore_level": "low",
				"colour_blind_cues": "shapes",
			},
			"last_scent_check_mm": 0,
			"last_biome_id": "temperate_woodland",
		}
	return slot_ledgers[sk]


func set_slot_prefs(slot: int, prefs: Dictionary) -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid_slot"}
	var rec := _ensure_slot_ledger(slot)
	var p: Dictionary = rec["prefs"]
	if prefs.has("gore_level"):
		var g := String(prefs["gore_level"]).strip_edges().to_lower()
		if g in ["off", "low", "full"]:
			p["gore_level"] = g
	if prefs.has("colour_blind_cues"):
		var cb := String(prefs["colour_blind_cues"]).strip_edges().to_lower()
		if cb in ["off", "shapes", "deuteranopia", "protanopia", "tritanopia", "on"]:
			p["colour_blind_cues"] = cb
	return {"ok": true, "slot": slot, "prefs": p.duplicate(true)}


func get_slot_ledger(slot: int) -> Dictionary:
	var sk := str(slot)
	if not slot_ledgers.has(sk):
		return {}
	return (slot_ledgers[sk] as Dictionary).duplicate(true)


# ------------------------------------------------------------------ Environment & Config Toggles

func set_content_dark_places(level: int) -> void:
	dark_places_level = maxi(0, level)
	var dm: Dictionary = biomes["dark_mire"]
	if dark_places_level <= 0:
		dm["apex_pop"] = 0
	elif int(dm["apex_pop"]) <= 0:
		dm["apex_pop"] = mini(int(BIOME_DEFS["dark_mire"]["init_apex_milli"]), int(BIOME_DEFS["dark_mire"]["init_apex_milli"]) * dark_places_level / MILLI)


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("monsters.migration_rate"):
		var raw_mr: Variant = overrides["monsters.migration_rate"]
		if (raw_mr is float or raw_mr is int) and not (raw_mr is bool) and is_finite(float(raw_mr)):
			knob_migration_rate = clampf(float(raw_mr), 0.0, 3.0)
	if overrides.has("content.gore_decay_days"):
		var raw_gd: Variant = overrides["content.gore_decay_days"]
		if (raw_gd is float or raw_gd is int) and not (raw_gd is bool) and is_finite(float(raw_gd)):
			knob_gore_decay_days = clampf(float(raw_gd), 0.5, 30.0)
	if overrides.has("monsters.harvest_display"):
		var raw_hd := String(overrides["monsters.harvest_display"]).strip_edges().to_lower()
		if raw_hd in HARVEST_DISPLAY_OPTIONS:
			knob_monsters_harvest_display = raw_hd


func effective_gore_decay_days() -> float:
	return clampf(knob_gore_decay_days, 0.5, 30.0)


## Resolves carcass / harvest surfacing from `monsters.harvest_display` and the slot's `gore_level`.
## `"inventory_only"` suppresses world-space carcass work even when `gore_level == "full"`, routing yield strictly
## to inventory; `"auto"` honours `gore_level` (`"off"` -> inventory only, `"low"` -> clean dressing, `"full"` -> full).
func harvest_display_mode(gore_level: String = "low") -> Dictionary:
	var g := gore_level.strip_edges().to_lower()
	if not (g in ["off", "low", "full"]):
		g = "low"
	if knob_monsters_harvest_display == "inventory_only":
		return {
			"knob_mode": "inventory_only",
			"gore_level": g,
			"show_carcass_work": false,
			"routing": "inventory_only",
			"carcass_visual": "hidden",
		}
	var show_carcass := g != "off"
	var visual := "hidden"
	if g == "low":
		visual = "clean_dressing"
	elif g == "full":
		visual = "full_butchery"
	return {
		"knob_mode": "auto",
		"gore_level": g,
		"show_carcass_work": show_carcass,
		"routing": "world_carcass" if show_carcass else "inventory_only",
		"carcass_visual": visual,
	}


func evaluate_harvest_for_slot(slot: int, species_id: String, count: int = 1, override_gore: String = "") -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid_slot"}
	var ledger := _ensure_slot_ledger(slot)
	var prefs: Dictionary = ledger["prefs"]
	var gore_lvl := override_gore if override_gore != "" else String(prefs.get("gore_level", "low"))
	var mode := harvest_display_mode(gore_lvl)
	var qty := maxi(0, count)
	var show_carcass := bool(mode["show_carcass_work"]) and qty > 0
	return {
		"ok": true,
		"slot": slot,
		"species_id": species_id,
		"count": qty,
		"knob_mode": String(mode["knob_mode"]),
		"gore_level": String(mode["gore_level"]),
		"show_carcass_work": show_carcass,
		"carcass_spawned": show_carcass,
		"routing": String(mode["routing"]),
		"carcass_visual": String(mode["carcass_visual"]),
		"inventory_yield_units": qty * 2,
	}


func set_environment(p_season: String, p_weather: String, p_lunar_phase: String, p_is_night: bool, p_wind_dir_deg: int, p_wind_speed_mmps: int) -> Dictionary:
	if p_season in SEASON_ORDER:
		season = p_season
	if p_weather in WEATHER_ORDER:
		weather = p_weather
	if p_lunar_phase in LUNAR_ORDER:
		lunar_phase = p_lunar_phase
	is_night = p_is_night
	wind_dir_deg = posmod(p_wind_dir_deg, 360)
	wind_speed_mmps = clampi(p_wind_speed_mmps, 0, 40000)
	hour_of_day = 22 if is_night else 13
	return get_environment_summary()


func get_environment_summary() -> Dictionary:
	return {
		"day": day,
		"hour_of_day": hour_of_day,
		"season": season,
		"weather": weather,
		"lunar_phase": lunar_phase,
		"is_night": is_night,
		"wind_dir_deg": wind_dir_deg,
		"wind_speed_mmps": wind_speed_mmps,
		"dark_places_level": dark_places_level,
	}


# ------------------------------------------------------------------ Pure Integer Trigonometry & Wind-Scent Physics

## Deterministic integer cosine in milli-units `[-1000, +1000]` with zero float drift.
static func cos_milli(deg_raw: int) -> int:
	var d := posmod(deg_raw, 360)
	if d > 180:
		d = 360 - d
	var sign_v := 1
	if d > 90:
		d = 180 - d
		sign_v = -1
	var idx := d / 5
	var rem := d % 5
	if idx >= 18:
		return 0
	var c0 := int(_COS_Q1_STEP5[idx])
	var c1 := int(_COS_Q1_STEP5[idx + 1])
	var val := c0 + ((c1 - c0) * rem) / 5
	return sign_v * val


static func sin_milli(deg_raw: int) -> int:
	return cos_milli(deg_raw - 90)


## Computes upwind/downwind scent-detection distance in `$i64` milli-meters.
## `hunter_approach_deg`: direction from hunter TOWARD prey (0=N, 90=E, 180=S, 270=W).
## `wind_dir_deg_in`: direction the wind blows TOWARD (carrying scent particles).
## When `wind_dir_deg == hunter_approach_deg`, wind carries hunter's scent straight into prey -> UPWIND (max range).
## When opposite (`+180 deg`), wind carries scent away from prey -> DOWNWIND (minimal stealth range).
func compute_scent_detection_mm(
	species_id: String,
	hunter_approach_deg: int,
	slot: int = -1,
	override_wind_deg: int = -1,
	override_wind_mmps: int = -1
) -> Dictionary:
	var sp: Dictionary = SPECIES_DEFS.get(species_id, SPECIES_DEFS["red_deer"])
	var w_deg := wind_dir_deg if override_wind_deg < 0 else posmod(override_wind_deg, 360)
	var w_spd := wind_speed_mmps if override_wind_mmps < 0 else clampi(override_wind_mmps, 0, 40000)
	var h_deg := posmod(hunter_approach_deg, 360)

	# Alignment in [-1000, +1000]: +1000 = dead upwind (worst for hunter), -1000 = dead downwind (best stealth)
	var align_milli := cos_milli(w_deg - h_deg)
	var sens_milli := int(sp.get("scent_sensitivity_milli", 1100))

	# Base calm-air scent radius: 24,000 mm (24.0 m) scaled by species olfactory sensitivity
	var base_mm := (24000 * sens_milli) / MILLI

	# Wind transport delta: stronger wind extends upwind plume and shrinks downwind back-diffusion
	# Speed factor in milli: 1000 at 4.0 m/s, clamped [250..2400]
	var spd_factor := clampi(250 + (w_spd * 750) / 4000, 250, 2400)

	var wind_mult_milli := MILLI
	if align_milli >= 0:
		# Upwind: multiplier grows from 1.0x up to ~3.2x with alignment & wind speed
		wind_mult_milli = MILLI + (align_milli * (950 + (spd_factor * 450) / MILLI)) / MILLI
	else:
		# Downwind: multiplier shrinks from 1.0x down to ~0.28x (scent blown behind hunter)
		var back_mag := -align_milli
		var suppress := (back_mag * (520 + (spd_factor * 180) / MILLI)) / MILLI
		wind_mult_milli = maxi(260, MILLI - suppress)

	# Weather scent washout (rain/storm/blizzard dampen airborne scent slightly; mist lingers)
	var weather_mult_milli := MILLI
	match weather:
		"mist":
			weather_mult_milli = 1080
		"rain":
			weather_mult_milli = 820
		"storm":
			weather_mult_milli = 760
		"blizzard":
			weather_mult_milli = 700
		_:
			weather_mult_milli = 1000

	var dist_mm := (base_mm * wind_mult_milli) / MILLI
	dist_mm = (dist_mm * weather_mult_milli) / MILLI
	dist_mm = clampi(dist_mm, 4500, 125000)

	var stance := "crosswind"
	if align_milli >= 350:
		stance = "upwind"
	elif align_milli <= -350:
		stance = "downwind"

	if slot >= 0:
		var rec := _ensure_slot_ledger(slot)
		rec["last_scent_check_mm"] = dist_mm

	return {
		"species_id": species_id,
		"detection_distance_mm": dist_mm,
		"base_range_mm": base_mm,
		"alignment_milli": align_milli,
		"stance": stance,
		"wind_dir_deg": w_deg,
		"hunter_approach_deg": h_deg,
		"wind_speed_mmps": w_spd,
		"weather": weather,
	}


# ------------------------------------------------------------------ Weather, Season & Lunar Ambush Ecology

func compute_ambush_profile(biome_id: String) -> Dictionary:
	if not biomes.has(biome_id):
		return {"ok": false, "error": "unknown_biome:" + biome_id}
	var b: Dictionary = biomes[biome_id]
	var def: Dictionary = BIOME_DEFS[biome_id]

	var odds := int(def["base_ambush_milli"])
	var radius_mm := int(def["base_territory_mm"])

	# Nocturnal boost
	if is_night:
		odds += 160
		radius_mm = (radius_mm * 1180) / MILLI
	else:
		odds = (odds * 620) / MILLI

	# Lunar phase escalation (Full Moon / Blood Moon spikes nocturnal ambush + wolf/wight territory radii!)
	var lunar_odds_bonus := 0
	var wolf_wight_radius_mult := MILLI
	if is_night:
		match lunar_phase:
			"full_moon":
				lunar_odds_bonus = 175
				wolf_wight_radius_mult = 1320
			"blood_moon":
				lunar_odds_bonus = 270
				wolf_wight_radius_mult = 1520
			"new_moon":
				lunar_odds_bonus = 95
				wolf_wight_radius_mult = 1140
			"half_moon":
				lunar_odds_bonus = 50
				wolf_wight_radius_mult = 1060
			_:
				lunar_odds_bonus = 30
				wolf_wight_radius_mult = 1030

	# Storm / mist / blizzard nocturnal cover bonus
	var weather_odds_bonus := 0
	var weather_radius_mult := MILLI
	match weather:
		"mist":
			weather_odds_bonus = 90
			weather_radius_mult = 1120
		"rain":
			weather_odds_bonus = 60
			weather_radius_mult = 1060
		"storm":
			weather_odds_bonus = 155
			weather_radius_mult = 1220
		"blizzard":
			weather_odds_bonus = 140
			weather_radius_mult = 1180
		_:
			weather_odds_bonus = 0

	# Starving predators raid & ambush far more aggressively!
	var raid_bonus := int(b["road_raid_pressure"]) / 450
	odds += lunar_odds_bonus + weather_odds_bonus + raid_bonus

	# Check whether wolf/wight species are active in this biome
	var active_species: Array[String] = []
	var has_wolf_wight := false
	for sp_id_v: Variant in (def["predators"] as Array):
		var sp_id := String(sp_id_v)
		if int(b["predator_pop"]) > 0:
			active_species.append(sp_id)
			if bool((SPECIES_DEFS[sp_id] as Dictionary).get("is_wolf_or_wight", false)):
				has_wolf_wight = true

	var apex_suppressed := bool(def["dark_places_gated_apex"]) and dark_places_level <= 0
	if not apex_suppressed and int(b["apex_pop"]) > 0:
		for sp_id_v: Variant in (def["apex"] as Array):
			var sp_id := String(sp_id_v)
			active_species.append(sp_id)
			if bool((SPECIES_DEFS[sp_id] as Dictionary).get("is_wolf_or_wight", false)):
				has_wolf_wight = true
		odds += mini(140, int(b["apex_pop"]) / 40)
	elif apex_suppressed:
		# Dark places disabled: suppress dark apex dread/ambush bonus
		odds = maxi(90, odds - 130)

	if has_wolf_wight:
		radius_mm = (radius_mm * wolf_wight_radius_mult) / MILLI
	radius_mm = (radius_mm * weather_radius_mult) / MILLI

	odds = clampi(odds, 40, 960)
	var lead_sp := active_species[0] if not active_species.is_empty() else String((def["herbivores"] as Array)[0])
	var cues := get_encounter_audio_cues(biome_id, lead_sp)

	return {
		"ok": true,
		"biome_id": biome_id,
		"ambush_odds_milli": odds,
		"territory_radius_mm": radius_mm,
		"has_wolf_or_wight_boost": has_wolf_wight and is_night and (lunar_phase == "full_moon" or lunar_phase == "blood_moon"),
		"apex_suppressed": apex_suppressed,
		"active_species": active_species,
		"season": season,
		"weather": weather,
		"lunar_phase": lunar_phase,
		"is_night": is_night,
		"audio_cues": cues,
	}


# ------------------------------------------------------------------ Daily Fixed-Point Lotka-Volterra Food-Web Step

func step_days(num_days: int, env_override: Dictionary = {}) -> Dictionary:
	var events_this_span: Array[Dictionary] = []
	var steps := maxi(0, num_days)
	for _i in steps:
		var res := step_day(env_override)
		for ev: Dictionary in (res["emitted_events"] as Array):
			events_this_span.append(ev)
	return {
		"ok": true,
		"days_stepped": steps,
		"day": day,
		"emitted_events": events_this_span,
		"digest": state_digest(),
	}


func step_day(env_override: Dictionary = {}) -> Dictionary:
	day += 1
	if not env_override.is_empty():
		set_environment(
			String(env_override.get("season", season)),
			String(env_override.get("weather", weather)),
			String(env_override.get("lunar_phase", lunar_phase)),
			bool(env_override.get("is_night", is_night)),
			int(env_override.get("wind_dir_deg", wind_dir_deg)),
			int(env_override.get("wind_speed_mmps", wind_speed_mmps))
		)

	var emitted: Array[Dictionary] = []

	# 1. Seasonal forage multiplier (milli)
	var season_forage_mult := MILLI
	match season:
		"spring": season_forage_mult = 1220
		"summer": season_forage_mult = 1120
		"autumn": season_forage_mult = 960
		"winter": season_forage_mult = 580

	# Weather forage bonus (rain helps, blizzard suppresses)
	var weather_forage_mult := MILLI
	match weather:
		"rain": weather_forage_mult = 1080
		"blizzard": weather_forage_mult = 720
		"storm": weather_forage_mult = 920
		_: weather_forage_mult = 1000

	# 2. First pass: deep winter herd migrations from harsh biomes -> lowland refuges
	for bid: String in BIOME_ORDER:
		var b: Dictionary = biomes[bid]
		b["migration_in_milli"] = 0
		b["migration_out_milli"] = 0

	var mig_scale_milli := clampi(int(round(knob_migration_rate * float(MILLI))), 0, 3000)
	if season == "winter" and mig_scale_milli > 0:
		for bid: String in BIOME_ORDER:
			var def: Dictionary = BIOME_DEFS[bid]
			var target_bid := String(def["winter_migration_target"])
			if target_bid == "" or not biomes.has(target_bid):
				continue
			var src: Dictionary = biomes[bid]
			var dst: Dictionary = biomes[target_bid]
			var h_pop := int(src["herbivore_pop"])
			if h_pop > 18000:
				var base_mig_rate := 55 if weather == "blizzard" else 38
				var mig_rate := (base_mig_rate * mig_scale_milli) / MILLI
				var moved_herb := clampi((h_pop * mig_rate) / MILLI, 0, h_pop - 12000)
				if moved_herb >= 600:
					src["herbivore_pop"] = h_pop - moved_herb
					dst["herbivore_pop"] = mini(MAX_POP_MILLI, int(dst["herbivore_pop"]) + moved_herb)
					src["migration_out_milli"] = moved_herb
					dst["migration_in_milli"] = int(dst["migration_in_milli"]) + moved_herb
					# A small share of mobile predators shadows migrating herds
					var p_pop := int(src["predator_pop"])
					if p_pop > 6000:
						var pred_mig_rate := (18 * mig_scale_milli) / MILLI
						var moved_pred := clampi((p_pop * pred_mig_rate) / MILLI, 0, p_pop - 4000)
						src["predator_pop"] = p_pop - moved_pred
						dst["predator_pop"] = mini(MAX_POP_MILLI, int(dst["predator_pop"]) + moved_pred)
					if day - int(src["last_migration_day"]) >= 7:
						src["last_migration_day"] = day
						var lead_herb := String((def["herbivores"] as Array)[0])
						emitted.append(_emit_consequence(
							"herd_migration",
							bid,
							lead_herb,
							clampi((moved_herb * MILLI) / 6000, 300, 1000),
							"%s herds migrate south from %s into %s refuge (%d heads)." % [
								String(SPECIES_DEFS[lead_herb]["display_name"]),
								String(def["display_name"]),
								String(BIOME_DEFS[target_bid]["display_name"]),
								moved_herb / MILLI,
							],
							"Hunters report dense %s tracks streaming down out of the %s toward the %s." % [
								String(SPECIES_DEFS[lead_herb]["display_name"]),
								String(def["display_name"]),
								String(BIOME_DEFS[target_bid]["display_name"]),
							],
							{"target_biome": target_bid, "migrated_herbivore_milli": moved_herb}
						))

	# 3. Second pass: integer Lotka-Volterra daily trophic integration per biome
	for bid: String in BIOME_ORDER:
		var def: Dictionary = BIOME_DEFS[bid]
		var b: Dictionary = biomes[bid]
		var bid_hash := RealmRng.hash_string(bid)

		var forage := int(b["forage_stock"])
		var herb := int(b["herbivore_pop"])
		var pred := int(b["predator_pop"])
		var apex := int(b["apex_pop"])
		var cap := int(b["carrying_capacity"])
		var raid_p := int(b["road_raid_pressure"])
		var init_herb := int(def["init_herbivore_milli"])
		var init_pred := int(def["init_predator_milli"])

		# Deterministic tiny stochastic ecological jitter in [-18, +18] milli using canonical RealmRng
		var jitter := RealmRng.draw_int_range(world_seed, bid_hash, RealmRng.STREAM_MON_LAIR_GROWTH, day, 0, -18, 18)

		# --- Forage dynamics ---
		# Logistic regrowth minus herbivore grazing pressure (calibrated so equilibrium holds near init_forage!)
		var regrow_base := (int(def["forage_regrow_milli"]) * season_forage_mult) / MILLI
		regrow_base = (regrow_base * weather_forage_mult) / MILLI
		var headroom := maxi(0, MAX_FORAGE_MILLI - forage)
		var regrow := (regrow_base * (250 + (headroom * 750) / MAX_FORAGE_MILLI)) / MILLI
		# Grazing scales sharply when herbivores exceed carrying-balance!
		var graze := (herb * 54) / MILLI
		if herb > init_herb:
			var excess := herb - init_herb
			graze += (excess * 95) / MILLI
		var next_forage := clampi(forage + regrow - graze + jitter * 12, 2000, MAX_FORAGE_MILLI)

		# --- Herbivore dynamics ---
		# Prey births from forage availability, minus natural crowding, predator kill rate, and apex take
		var forage_ratio := clampi((forage * MILLI) / 60000, 120, 1450)
		var crowd_room := clampi(((cap - herb) * MILLI) / maxi(1, cap), -400, 1000)
		var herb_birth_rate := ((28 * forage_ratio) / MILLI) + (crowd_room * 22) / MILLI
		var herb_births := (herb * herb_birth_rate) / MILLI

		# Predation loss proportional to predator density & available prey ratio
		var prey_avail := clampi((herb * MILLI) / maxi(1, init_herb), 100, 1600)
		var pred_take := (pred * ((115 * prey_avail) / MILLI)) / MILLI
		var apex_take := (apex * ((85 * prey_avail) / MILLI)) / MILLI
		var next_herb := clampi(herb + herb_births - pred_take - apex_take + jitter * 4, 0, MAX_POP_MILLI)

		# --- Predator dynamics & starvation-driven Road Raid Pressure ---
		# Required prey per predator head: baseline ~3.2 herbivores per predator
		var prey_per_pred := (herb * MILLI) / maxi(1000, pred)
		var satiation_milli := clampi((prey_per_pred * MILLI) / 3200, 0, 1500)

		var pred_delta := 0
		if satiation_milli >= 850:
			# Well-fed predators grow slowly up toward prey-supported carrying limit
			pred_delta = (pred * (12 + (satiation_milli - 850) / 35)) / MILLI
			b["starvation_days"] = maxi(0, int(b["starvation_days"]) - 1)
			raid_p = maxi(5000, raid_p - 2800)
		elif satiation_milli >= 550:
			# Mild pinch: flat population, gently creeping raid pressure
			pred_delta = -((pred * 6) / MILLI)
			raid_p = mini(MAX_PRESSURE_MILLI, raid_p + 1800)
		else:
			# Starving predators! Population loses weak cubs, while hungry packs turn on caravans & roads!
			var deficit := 550 - satiation_milli
			pred_delta = -((pred * (12 + deficit / 22)) / MILLI)
			b["starvation_days"] = int(b["starvation_days"]) + 1
			var raid_spike := 6500 + (deficit * 18)
			if pred > 4000:
				raid_p = mini(MAX_PRESSURE_MILLI, raid_p + raid_spike)
			else:
				raid_p = mini(MAX_PRESSURE_MILLI, raid_p + raid_spike / 3)

		var next_pred := clampi(pred + pred_delta + (jitter * 2), 0, MAX_POP_MILLI)

		# --- Apex dynamics (strictly honoring `content.dark_places` on `dark_mire`) ---
		var apex_gated := bool(def["dark_places_gated_apex"]) and dark_places_level <= 0
		var next_apex := 0
		if not apex_gated:
			var apex_food_ratio := clampi(((herb + pred * 2) * MILLI) / maxi(1, init_herb + init_pred * 2), 150, 1500)
			var apex_delta := ((apex * (apex_food_ratio - 960)) / (MILLI * 35))
			if is_night and (lunar_phase == "full_moon" or lunar_phase == "blood_moon"):
				apex_delta += 140 if lunar_phase == "blood_moon" else 65
			if weather == "storm" and is_night:
				apex_delta += 55
			next_apex = clampi(apex + apex_delta, 0, 24000)

		# Commit updated `$i64` values
		b["forage_stock"] = next_forage
		b["herbivore_pop"] = next_herb
		b["predator_pop"] = next_pred
		b["apex_pop"] = next_apex
		b["road_raid_pressure"] = raid_p
		b["peak_herbivore_pop"] = maxi(int(b["peak_herbivore_pop"]), next_herb)
		b["min_herbivore_pop"] = mini(int(b["min_herbivore_pop"]), next_herb)

		if next_forage < int(b["baseline_forage_stock"]) - 8000:
			b["overgraze_days"] = int(b["overgraze_days"]) + 1
		else:
			b["overgraze_days"] = maxi(0, int(b["overgraze_days"]) - 1)

		# --- Structured Consequence Event Emission ---
		# A. Predator Road Raid (triggered when herbivore scarcity starves predators -> road_raid_pressure >= threshold)
		if raid_p >= RAID_PRESSURE_THRESHOLD_MILLI and next_pred >= 3000 and day - int(b["last_raid_day"]) >= 5:
			b["last_raid_day"] = day
			var lead_pred := String((def["predators"] as Array)[0])
			emitted.append(_emit_consequence(
				"predator_road_raid",
				bid,
				lead_pred,
				clampi(raid_p / 100, 400, 1000),
				"Starving %s raid merchant roads across %s (raid pressure %d%%)." % [
					String(SPECIES_DEFS[lead_pred]["display_name"]),
					String(def["display_name"]),
					raid_p / 1000,
				],
				"Carters swear the %s of %s have taken to stalking the highway since game grew scarce." % [
					String(SPECIES_DEFS[lead_pred]["display_name"]),
					String(def["display_name"]),
				],
				{"road_raid_pressure": raid_p, "herbivore_pop": next_herb, "predator_pop": next_pred}
			))

		# B. Apex Awakened (when apex climbs above threshold under blood/full moon or storm; NEVER in dark_mire if dark_places==0)
		if not apex_gated and next_apex >= APEX_AWAKEN_THRESHOLD_MILLI and day - int(b["last_apex_day"]) >= 12:
			if is_night and (lunar_phase == "blood_moon" or (lunar_phase == "full_moon" and weather == "storm")):
				b["last_apex_day"] = day
				var lead_apex := String((def["apex"] as Array)[0])
				emitted.append(_emit_consequence(
					"apex_awakened",
					bid,
					lead_apex,
					clampi((next_apex * MILLI) / 6000, 500, 1000),
					"%s stirs beneath the %s %s across %s!" % [
						String(SPECIES_DEFS[lead_apex]["display_name"]),
						lunar_phase.replace("_", " "),
						weather,
						String(def["display_name"]),
					],
					"Woodsmen crossed themselves at dusk — the %s walks %s under the bright moon." % [
						String(SPECIES_DEFS[lead_apex]["display_name"]),
						String(def["display_name"]),
					],
					{"apex_pop": next_apex, "lunar_phase": lunar_phase, "weather": weather}
				))

		# C. Ecological Rebound (herbivores surge after predator cull, or balanced recovery)
		var herb_ratio_vs_base := (next_herb * MILLI) / maxi(1, int(b["baseline_herbivore_pop"]))
		if int(b["predators_culled_recent"]) > 0 and herb_ratio_vs_base >= REBOUND_HERB_RATIO_MILLI and day - int(b["last_rebound_day"]) >= 8:
			b["last_rebound_day"] = day
			var lead_h := String((def["herbivores"] as Array)[0])
			emitted.append(_emit_consequence(
				"ecological_rebound",
				bid,
				lead_h,
				clampi(herb_ratio_vs_base - 600, 300, 1000),
				"%s herds surge in %s (+%d%%) after predator cull; forage dips." % [
					String(SPECIES_DEFS[lead_h]["display_name"]),
					String(def["display_name"]),
					(herb_ratio_vs_base - MILLI) / 10,
				],
				"Shepherds say %s crowd every glade in %s now that the dens are quiet — stripping the shoots bare." % [
					String(SPECIES_DEFS[lead_h]["display_name"]),
					String(def["display_name"]),
				],
				{"herbivore_pop": next_herb, "forage_stock": next_forage, "predator_pop": next_pred}
			))

	# 4. Decay existing spoor trails by 24 hours
	decay_spoor_hours(24)

	return {
		"ok": true,
		"day": day,
		"emitted_events": emitted,
		"biome_count": biomes.size(),
	}


func _emit_consequence(
	event_kind: String,
	biome_id: String,
	species_id: String,
	severity_milli: int,
	summary: String,
	rumour_text: String,
	payload: Dictionary = {}
) -> Dictionary:
	var eid := next_event_id
	next_event_id += 1
	var cues := get_encounter_audio_cues(biome_id, species_id)
	var ev := {
		"event_id": eid,
		"day": day,
		"event_kind": event_kind,
		"biome_id": biome_id,
		"species_id": species_id,
		"severity_milli": clampi(severity_milli, 0, 1000),
		"summary": summary,
		"rumour_text": rumour_text,
		"chronicle_channel": "ecology_consequence",
		"audio_cue": String(cues["alert_cue"]),
		"ambience_cue": String(cues["ambience_cue"]),
		"payload": payload.duplicate(true),
	}
	consequence_events.append(ev)
	return ev


# ------------------------------------------------------------------ Slot-Scoped Hunting Actions

func hunt_trophic_tier(slot: int, biome_id: String, tier: String, kill_count: int, opts: Dictionary = {}) -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid_slot"}
	if not biomes.has(biome_id):
		return {"ok": false, "error": "unknown_biome:" + biome_id}
	if not (tier in ["herbivore", "predator", "apex"]):
		return {"ok": false, "error": "unknown_tier:" + tier}
	var kills := maxi(1, kill_count)
	var b: Dictionary = biomes[biome_id]
	var def: Dictionary = BIOME_DEFS[biome_id]
	var ledger := _ensure_slot_ledger(slot)

	var pop_key := "herbivore_pop"
	var sp_list: Array = def["herbivores"]
	if tier == "predator":
		pop_key = "predator_pop"
		sp_list = def["predators"]
	elif tier == "apex":
		pop_key = "apex_pop"
		sp_list = def["apex"]

	var species_id := String(opts.get("species_id", sp_list[0]))
	if not SPECIES_DEFS.has(species_id):
		species_id = String(sp_list[0])

	var current_pop := int(b[pop_key])
	var delta_milli := mini(current_pop, kills * MILLI)
	b[pop_key] = maxi(0, current_pop - delta_milli)
	var actual_kills := delta_milli / MILLI

	if tier == "herbivore":
		b["herbivores_hunted_recent"] = int(b["herbivores_hunted_recent"]) + actual_kills
	elif tier == "predator":
		b["predators_culled_recent"] = int(b["predators_culled_recent"]) + actual_kills
		# Culling predators immediately reduces short-term raid pressure
		b["road_raid_pressure"] = maxi(4000, int(b["road_raid_pressure"]) - actual_kills * 1800)

	# Update strictly slot-isolated hunting tallies
	var k_tier: Dictionary = ledger["kills_by_tier"]
	k_tier[tier] = int(k_tier.get(tier, 0)) + actual_kills
	var k_sp: Dictionary = ledger["kills_by_species"]
	k_sp[species_id] = int(k_sp.get(species_id, 0)) + actual_kills
	var h_biomes: Dictionary = ledger["hunts_by_biome"]
	h_biomes[biome_id] = int(h_biomes.get(biome_id, 0)) + actual_kills
	ledger["tracking_skill_milli"] = mini(1000, int(ledger["tracking_skill_milli"]) + actual_kills * 8)
	ledger["last_biome_id"] = biome_id

	# Evaluate carcass / harvest display mode (`monsters.harvest_display` x slot `gore_level`).
	var slot_gore := String(opts.get("gore_level", (ledger["prefs"] as Dictionary).get("gore_level", "low")))
	var harvest_mode := harvest_display_mode(slot_gore)
	var carcass_spawned := bool(harvest_mode["show_carcass_work"]) and actual_kills > 0

	# Spawn a deterministic wounded/hunt spoor trail for this slot (honoring gore_level & harvest_display!)
	var trail_res := {}
	if bool(opts.get("spawn_spoor", true)):
		if knob_monsters_harvest_display == "inventory_only":
			trail_res = {
				"ok": true,
				"suppressed": true,
				"reason": "harvest_display_inventory_only",
				"routing": "inventory_only",
				"carcass_spawned": false,
				"gore_level": String(harvest_mode["gore_level"]),
			}
		else:
			trail_res = spawn_spoor_trail(slot, biome_id, species_id, "blood_trail", opts)

	var cues := get_encounter_audio_cues(biome_id, species_id)
	return {
		"ok": true,
		"slot": slot,
		"biome_id": biome_id,
		"tier": tier,
		"species_id": species_id,
		"requested_kills": kills,
		"actual_kills": actual_kills,
		"remaining_pop_milli": int(b[pop_key]),
		"spoor_trail": trail_res,
		"harvest_display": harvest_mode,
		"carcass_spawned": carcass_spawned,
		"inventory_yield_units": actual_kills * 2,
		"audio_cues": cues,
	}


func hunt_herbivores(slot: int, biome_id: String, kill_count: int, opts: Dictionary = {}) -> Dictionary:
	return hunt_trophic_tier(slot, biome_id, "herbivore", kill_count, opts)


func cull_predator_den(slot: int, biome_id: String, kill_count: int, opts: Dictionary = {}) -> Dictionary:
	return hunt_trophic_tier(slot, biome_id, "predator", kill_count, opts)


func hunt_apex(slot: int, biome_id: String, kill_count: int, opts: Dictionary = {}) -> Dictionary:
	return hunt_trophic_tier(slot, biome_id, "apex", kill_count, opts)


# ------------------------------------------------------------------ Hunter's Tracking Spoor & G-33 Shape Glyph System

func spawn_spoor_trail(slot: int, biome_id: String, species_id: String, raw_kind: String, opts: Dictionary = {}) -> Dictionary:
	if slot < 0:
		return {"ok": false, "error": "invalid_slot"}
	if not biomes.has(biome_id):
		return {"ok": false, "error": "unknown_biome:" + biome_id}
	var sp_id := species_id if SPECIES_DEFS.has(species_id) else String((BIOME_DEFS[biome_id]["herbivores"] as Array)[0])
	var canonical_kind := raw_kind if SPOOR_GLYPHS.has(raw_kind) else String(SPECIES_DEFS[sp_id]["default_spoor"])

	var ledger := _ensure_slot_ledger(slot)
	var tid := next_trail_id
	next_trail_id += 1

	var heading_deg := int(opts.get("heading_deg", RealmRng.draw_int_range(world_seed, tid, RealmRng.STREAM_MON_HUNT, day, 0, 0, 359)))
	heading_deg = posmod(heading_deg, 360)
	var origin_x_mm := int(opts.get("origin_x_mm", RealmRng.draw_int_range(world_seed, tid, RealmRng.STREAM_MON_HUNT, day, 1, -18000, 18000)))
	var origin_z_mm := int(opts.get("origin_z_mm", RealmRng.draw_int_range(world_seed, tid, RealmRng.STREAM_MON_HUNT, day, 2, -18000, 18000)))
	var freshness := clampi(int(opts.get("freshness_milli", 1000)), 50, 1000)

	# Generate 4 deterministic waypoints in `$i64` milli-meters along heading
	var dx_step := (sin_milli(heading_deg) * 2400) / MILLI
	var dz_step := (cos_milli(heading_deg) * 2400) / MILLI
	var waypoints: Array[Dictionary] = []
	for i in 4:
		var wobble := RealmRng.draw_int_range(world_seed, tid, RealmRng.STREAM_MON_HUNT, day, 10 + i, -450, 450)
		waypoints.append({
			"x_mm": origin_x_mm + dx_step * i + wobble,
			"z_mm": origin_z_mm + dz_step * i - wobble,
		})

	var skill := int(ledger["tracking_skill_milli"])
	var id_conf := clampi((freshness * 600) / MILLI + (skill * 400) / MILLI, 120, 1000)

	var decay_days_milli := clampi(int(round(knob_gore_decay_days * float(MILLI))), 500, 30000)
	var raw_rec := {
		"trail_id": tid,
		"owner_slot": slot,
		"biome_id": biome_id,
		"species_id": sp_id,
		"raw_kind": canonical_kind,
		"created_day": day,
		"age_hours": 0,
		"freshness_milli": freshness,
		"heading_deg": heading_deg,
		"id_confidence_milli": id_conf,
		"origin_x_mm": origin_x_mm,
		"origin_z_mm": origin_z_mm,
		"waypoints_mm": waypoints,
	}
	if decay_days_milli != 3000:
		raw_rec["decay_days_milli"] = decay_days_milli
	spoor_trails[str(tid)] = raw_rec
	var slot_trails: Array = ledger["discovered_trail_ids"]
	if tid not in slot_trails:
		slot_trails.append(tid)

	var explicit_gore := String(opts.get("gore_level", ""))
	return _project_spoor_for_slot(raw_rec, slot, explicit_gore)


func _project_spoor_for_slot(raw_rec: Dictionary, slot: int, override_gore: String = "") -> Dictionary:
	var ledger := _ensure_slot_ledger(slot)
	var prefs: Dictionary = ledger["prefs"]
	var gore_lvl := override_gore if override_gore != "" else String(prefs.get("gore_level", "low"))
	var cb_mode := String(prefs.get("colour_blind_cues", "shapes"))

	var raw_kind := String(raw_rec["raw_kind"])
	var effective_kind := raw_kind
	var gore_remapped := false
	if (gore_lvl == "off" or knob_monsters_harvest_display == "inventory_only") and raw_kind == "blood_trail":
		effective_kind = "crushed_fern"
		gore_remapped = true

	var ginfo: Dictionary = SPOOR_GLYPHS.get(effective_kind, SPOOR_GLYPHS["hoofprint"])
	var sp_id := String(raw_rec["species_id"])
	var sp: Dictionary = SPECIES_DEFS.get(sp_id, SPECIES_DEFS["red_deer"])
	var freshness := int(raw_rec["freshness_milli"])
	var skill := int(ledger["tracking_skill_milli"])
	var id_conf := clampi((freshness * 600) / MILLI + (skill * 400) / MILLI, 80, 1000)

	var cues := get_encounter_audio_cues(String(raw_rec["biome_id"]), sp_id)
	return {
		"ok": true,
		"trail_id": int(raw_rec["trail_id"]),
		"owner_slot": int(raw_rec["owner_slot"]),
		"biome_id": String(raw_rec["biome_id"]),
		"species_id": sp_id,
		"species_name": String(sp["display_name"]),
		"kind": effective_kind,
		"label": String(ginfo["label"]),
		"shape_glyph": String(ginfo["shape_glyph"]),
		"badge_token": String(ginfo["badge_token"]),
		"accent_hex": String(ginfo["accent_hex"]),
		"colour_blind_mode": cb_mode,
		"colour_blind_active": cb_mode != "off",
		"gore_level": gore_lvl,
		"gore_remapped": gore_remapped,
		"freshness_milli": freshness,
		"age_hours": int(raw_rec["age_hours"]),
		"heading_deg": int(raw_rec["heading_deg"]),
		"id_confidence_milli": id_conf,
		"origin_x_mm": int(raw_rec["origin_x_mm"]),
		"origin_z_mm": int(raw_rec["origin_z_mm"]),
		"waypoints_mm": (raw_rec["waypoints_mm"] as Array).duplicate(true),
		"spoor_audio_cue": String(ginfo["audio_cue"]),
		"ambience_cue": String(cues["ambience_cue"]),
		"actor_hurt_cue": String(cues["hurt_cue"]),
		"actor_death_cue": String(cues["death_cue"]),
	}


func decay_spoor_hours(hours: int) -> Dictionary:
	var h := maxi(0, hours)
	if h == 0:
		return {"decayed": 0, "expired": 0}
	var weather_decay_per_hr := 18
	match weather:
		"clear": weather_decay_per_hr = 14
		"mist": weather_decay_per_hr = 16
		"rain": weather_decay_per_hr = 34
		"storm": weather_decay_per_hr = 52
		"blizzard": weather_decay_per_hr = 64

	var live_decay_milli := clampi(int(round(knob_gore_decay_days * float(MILLI))), 500, 30000)
	var decayed := 0
	var expired := 0
	var keys := spoor_trails.keys()
	keys.sort()
	for k: Variant in keys:
		var ks := String(k)
		var rec: Dictionary = spoor_trails[ks]
		var prev_f := int(rec["freshness_milli"])
		var eff_decay_milli := live_decay_milli if live_decay_milli != 3000 else int(rec.get("decay_days_milli", 3000))
		var base_loss := h * weather_decay_per_hr
		var loss := base_loss
		if eff_decay_milli != 3000:
			loss = maxi(1, (base_loss * 3000 + (eff_decay_milli / 2)) / eff_decay_milli)
		var next_f := maxi(0, prev_f - loss)
		rec["freshness_milli"] = next_f
		rec["age_hours"] = int(rec["age_hours"]) + h
		rec["id_confidence_milli"] = maxi(80, int(rec["id_confidence_milli"]) - (loss / 2))
		decayed += 1
		if next_f == 0:
			expired += 1
	return {"decayed": decayed, "expired": expired, "weather_decay_per_hr": weather_decay_per_hr}


func get_slot_spoor_trails(slot: int, include_expired: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sk := str(slot)
	if not slot_ledgers.has(sk):
		return out
	var ledger: Dictionary = slot_ledgers[sk]
	var ids: Array = ledger["discovered_trail_ids"]
	for tid_v: Variant in ids:
		var tk := str(int(tid_v))
		if not spoor_trails.has(tk):
			continue
		var rec: Dictionary = spoor_trails[tk]
		if not include_expired and int(rec["freshness_milli"]) <= 0:
			continue
		out.append(_project_spoor_for_slot(rec, slot))
	return out


func inspect_spoor_for_slot(slot: int, trail_id: int) -> Dictionary:
	var tk := str(trail_id)
	if not spoor_trails.has(tk):
		return {"ok": false, "error": "unknown_trail_id"}
	var rec: Dictionary = spoor_trails[tk]
	# Strictly enforce multi-slot trail ownership isolation
	if int(rec["owner_slot"]) != slot:
		return {"ok": false, "error": "trail_not_owned_by_slot"}
	return _project_spoor_for_slot(rec, slot)


# ------------------------------------------------------------------ Verified Audio Cue Mapping (`res://audio/sounds.json`)

func get_encounter_audio_cues(biome_id: String, species_id: String) -> Dictionary:
	var bdef: Dictionary = BIOME_DEFS.get(biome_id, BIOME_DEFS["temperate_woodland"])
	var sdef: Dictionary = SPECIES_DEFS.get(species_id, SPECIES_DEFS["red_deer"])
	return {
		"biome_id": biome_id,
		"species_id": species_id,
		"ambience_cue": String(bdef["ambience_cue"]),
		"water_cue": String(bdef["water_cue"]),
		"biome_step_cue": String(bdef["step_cue"]),
		"hurt_cue": String(sdef["hurt_cue"]),
		"death_cue": String(sdef["death_cue"]),
		"step_cue": String(sdef["step_cue"]),
		"alert_cue": String(sdef["alert_cue"]),
		"notice_cue": "ui_notice_chime",
	}


func collect_all_emitted_audio_cues() -> Array[String]:
	var seen: Dictionary = {}
	for bid: String in BIOME_ORDER:
		var bdef: Dictionary = BIOME_DEFS[bid]
		seen[String(bdef["ambience_cue"])] = true
		seen[String(bdef["water_cue"])] = true
		seen[String(bdef["step_cue"])] = true
	for sid_v: Variant in SPECIES_DEFS.keys():
		var sdef: Dictionary = SPECIES_DEFS[String(sid_v)]
		seen[String(sdef["hurt_cue"])] = true
		seen[String(sdef["death_cue"])] = true
		seen[String(sdef["step_cue"])] = true
		seen[String(sdef["alert_cue"])] = true
	for gk_v: Variant in SPOOR_GLYPHS.keys():
		var gdef: Dictionary = SPOOR_GLYPHS[String(gk_v)]
		seen[String(gdef["audio_cue"])] = true
	seen["ui_notice_chime"] = true
	var out: Array[String] = []
	for k: Variant in seen.keys():
		out.append(String(k))
	out.sort()
	return out


## Read-only verifier checking 100% of our audio cues against `res://audio/sounds.json` & MP3 files on disk.
func verify_audio_catalog(sounds_json_path: String = "res://audio/sounds.json") -> Dictionary:
	var f := FileAccess.open(sounds_json_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "cannot_read_sounds_json", "missing_in_json": [], "missing_on_disk": []}
	var parsed := JSON.new()
	var err := parsed.parse(f.get_as_text())
	f.close()
	if err != OK or not (parsed.data is Dictionary):
		return {"ok": false, "error": "malformed_sounds_json", "missing_in_json": [], "missing_on_disk": []}
	var catalog_by_name: Dictionary = {}
	var sounds_arr: Array = (parsed.data as Dictionary).get("sounds", [])
	for item_v: Variant in sounds_arr:
		if item_v is Dictionary:
			var item: Dictionary = item_v
			catalog_by_name[String(item.get("name", ""))] = String(item.get("kind", "sfx"))

	var all_cues := collect_all_emitted_audio_cues()
	var missing_json: Array[String] = []
	var missing_disk: Array[String] = []
	for cue: String in all_cues:
		if not catalog_by_name.has(cue):
			missing_json.append(cue)
			continue
		var kind := String(catalog_by_name[cue])
		var sub := "amb" if kind == "amb" else ("music" if kind == "music" else "sfx")
		var mp3_path := "res://audio/%s/%s.mp3" % [sub, cue]
		if not FileAccess.file_exists(mp3_path):
			# Fallback check in sfx/ for loop items stored under sfx
			if not FileAccess.file_exists("res://audio/sfx/%s.mp3" % cue):
				missing_disk.append(cue)

	return {
		"ok": missing_json.is_empty() and missing_disk.is_empty(),
		"catalog_total_assets": catalog_by_name.size(),
		"ecology_cues_checked": all_cues.size(),
		"verified_cues": all_cues,
		"missing_in_json": missing_json,
		"missing_on_disk": missing_disk,
	}


# ------------------------------------------------------------------ Queries & Summaries

func get_biome_state(biome_id: String) -> Dictionary:
	if not biomes.has(biome_id):
		return {}
	return (biomes[biome_id] as Dictionary).duplicate(true)


func get_consequence_events(kind_filter: String = "", biome_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev: Dictionary in consequence_events:
		if kind_filter != "" and String(ev["event_kind"]) != kind_filter:
			continue
		if biome_filter != "" and String(ev["biome_id"]) != biome_filter:
			continue
		out.append(ev.duplicate(true))
	return out


# ------------------------------------------------------------------ Lossless `$i64` Persistence & Canonical Digest

func _raw_state_dict() -> Dictionary:
	var b_out: Dictionary = {}
	for bid: String in BIOME_ORDER:
		b_out[bid] = (biomes[bid] as Dictionary).duplicate(true)

	var s_keys := slot_ledgers.keys()
	s_keys.sort()
	var s_out: Dictionary = {}
	for sk: Variant in s_keys:
		s_out[String(sk)] = (slot_ledgers[sk] as Dictionary).duplicate(true)

	var t_keys := spoor_trails.keys()
	t_keys.sort()
	var t_out: Dictionary = {}
	for tk: Variant in t_keys:
		t_out[String(tk)] = (spoor_trails[tk] as Dictionary).duplicate(true)

	var ev_out: Array = []
	for ev: Dictionary in consequence_events:
		ev_out.append(ev.duplicate(true))

	var raw_out := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"day": day,
		"hour_of_day": hour_of_day,
		"season": season,
		"weather": weather,
		"lunar_phase": lunar_phase,
		"is_night": is_night,
		"wind_dir_deg": wind_dir_deg,
		"wind_speed_mmps": wind_speed_mmps,
		"dark_places_level": dark_places_level,
		"knob_migration_rate_milli": clampi(int(round(knob_migration_rate * float(MILLI))), 0, 3000),
		"next_event_id": next_event_id,
		"next_trail_id": next_trail_id,
		"biomes": b_out,
		"slot_ledgers": s_out,
		"spoor_trails": t_out,
		"consequence_events": ev_out,
	}
	var gd_milli := clampi(int(round(knob_gore_decay_days * float(MILLI))), 500, 30000)
	if gd_milli != 3000:
		raw_out["knob_gore_decay_days_milli"] = gd_milli
	if knob_monsters_harvest_display != "auto":
		raw_out["knob_monsters_harvest_display"] = knob_monsters_harvest_display
	return raw_out


## Exports lossless `$i64` envelope-safe Dictionary (ZERO `var_to_bytes`, ZERO `store_var`).
func export_state_dict() -> Dictionary:
	var encoded: Variant = RealmRng.encode_json_safe(_raw_state_dict(), true)
	if encoded is Dictionary:
		return encoded as Dictionary
	return {}


## Imports state exported by `export_state_dict()`, restoring exact `$i64` values losslessly.
func import_state_dict(d: Dictionary) -> void:
	var decoded: Variant = RealmRng.decode_json_safe(d)
	if not (decoded is Dictionary):
		return
	var root: Dictionary = decoded as Dictionary
	world_seed = int(root.get("world_seed", world_seed))
	day = int(root.get("day", 0))
	hour_of_day = int(root.get("hour_of_day", 21))
	season = String(root.get("season", "autumn"))
	weather = String(root.get("weather", "mist"))
	lunar_phase = String(root.get("lunar_phase", "full_moon"))
	is_night = bool(root.get("is_night", true))
	wind_dir_deg = posmod(int(root.get("wind_dir_deg", 225)), 360)
	wind_speed_mmps = clampi(int(root.get("wind_speed_mmps", 4800)), 0, 40000)
	dark_places_level = maxi(0, int(root.get("dark_places_level", 1000)))
	knob_migration_rate = clampf(float(int(root.get("knob_migration_rate_milli", MILLI))) / float(MILLI), 0.0, 3.0)
	knob_gore_decay_days = clampf(float(int(root.get("knob_gore_decay_days_milli", 3000))) / float(MILLI), 0.5, 30.0)
	var raw_hd := String(root.get("knob_monsters_harvest_display", "auto")).strip_edges().to_lower()
	knob_monsters_harvest_display = raw_hd if (raw_hd in HARVEST_DISPLAY_OPTIONS) else "auto"
	next_event_id = maxi(1, int(root.get("next_event_id", 1)))
	next_trail_id = maxi(1, int(root.get("next_trail_id", 1)))

	biomes.clear()
	var raw_biomes: Dictionary = root.get("biomes", {})
	for bid: String in BIOME_ORDER:
		if raw_biomes.has(bid) and raw_biomes[bid] is Dictionary:
			biomes[bid] = (raw_biomes[bid] as Dictionary).duplicate(true)
	if biomes.size() != BIOME_ORDER.size():
		_reset_biomes()

	slot_ledgers.clear()
	var raw_slots: Dictionary = root.get("slot_ledgers", {})
	for sk: Variant in raw_slots.keys():
		if raw_slots[sk] is Dictionary:
			slot_ledgers[String(sk)] = (raw_slots[sk] as Dictionary).duplicate(true)

	spoor_trails.clear()
	var raw_trails: Dictionary = root.get("spoor_trails", {})
	for tk: Variant in raw_trails.keys():
		if raw_trails[tk] is Dictionary:
			spoor_trails[String(tk)] = (raw_trails[tk] as Dictionary).duplicate(true)

	consequence_events.clear()
	var raw_evs: Array = root.get("consequence_events", [])
	for ev_v: Variant in raw_evs:
		if ev_v is Dictionary:
			consequence_events.append((ev_v as Dictionary).duplicate(true))


## Deterministic SHA-256 hex digest over canonical `$i64` simulation state.
func state_digest() -> String:
	return RealmRng.hash_variant(_raw_state_dict())
