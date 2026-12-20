class_name AstronomyOmensSim
extends RefCounted
## Pure Fixed-Point Integer Procedural Astronomy, Constellations, 28-Day Lunar Ephemeris,
## Coastal Spring/Neap Tides & Chronicle Prophecy Omens Engine (`game/world/astronomy/`).
##
## Features:
##   - 28-Day Symmetric Lunar Cycle (`new_moon` 0 bp -> `full_moon` 10000 bp -> `new_moon` 0 bp)
##     aligned with `CalendarHud.decompose_tick` (`1440` ticks/day, `360` days/year, 4 seasons).
##   - Deterministic Rare Celestial Events (O(1) pure integer nodal ephemeris):
##       * `omen_blood_moon`    — Lunar eclipse strictly on `full_moon` (`lunar_day == 14`)
##       * `omen_solar_eclipse` — Solar eclipse strictly on `new_moon` (`lunar_day == 0`)
##       * `omen_comet`         — Multi-night named Chronicle Comet passage
##   - 8 Cultural Constellations enriched live from `DataRoot` (`data/cultures/*.json` & `_myth.json`):
##       `the_anvil`, `the_stag`, `the_crown`, `the_longship`,
##       `the_lantern`, `the_serpent`, `the_hearth`, `the_scales`.
##   - Systemic World Couplings:
##       * Coastal Spring/Neap Tides (`tide_level_mm`, `sea_cave_accessible`, `shallow_bar_passable`)
##       * Nocturnal Stealth & Visibility (`nocturnal_light_bps` -> live `StealthSim` coupling)
##       * Blood Moon & Eclipse Threat Surge (live `BossEncounterSim` & `LairSim` danger multipliers)
##       * Religious Zeal & Prophecy Resonance (live `ReligionMythsSim` + `NoticeFeed` surfacing)
##   - 4 Slot-Scoped `CommandOps` (2-player `slot 0` vs `slot 1` strictly isolated):
##       `astro_chart_constellation`, `astro_predict_eclipse`,
##       `astro_read_tide_table`, `astro_proclaim_omen`.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`) round-tripped through canonical `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-astronomy-omens-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const LUNAR_CYCLE_DAYS := 28

## High-bit 64-bit ID tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3.
const OMEN_ID_TAG := 0x41 << 56
const CHART_ID_TAG := 0x42 << 56
const PREDICTION_ID_TAG := 0x43 << 56
const PROCLAMATION_ID_TAG := 0x44 << 56

const ASTRO_COMMANDS := [
	[&"astro_chart_constellation", CommandOps.Route.SIM, ["constellation_id"], {"constellation_id": TYPE_STRING}],
	[&"astro_predict_eclipse",     CommandOps.Route.SIM, ["horizon_days"],     {"horizon_days": TYPE_INT}],
	[&"astro_read_tide_table",     CommandOps.Route.SIM, ["days_ahead"],       {"days_ahead": TYPE_INT}],
	[&"astro_proclaim_omen",       CommandOps.Route.SIM, ["omen_kind", "settlement_id"], {"omen_kind": TYPE_STRING, "settlement_id": TYPE_INT}],
]

const PHASE_NAMES: Array[String] = [
	"new_moon",
	"waxing_crescent",
	"first_quarter",
	"waxing_gibbous",
	"full_moon",
	"waning_gibbous",
	"last_quarter",
	"waning_crescent",
]

## Exact symmetric 28-day lunar illumination lookup table in basis points (0..10000).
## Day 0 = 0 bp (New), Day 7 = 5000 bp (First Quarter), Day 14 = 10000 bp (Full), Day 21 = 5000 bp (Last Quarter).
## Strictly increasing on 0..14 and mirror-symmetric: LUNAR_ILLUM_BPS[d] == LUNAR_ILLUM_BPS[28 - d].
const LUNAR_ILLUM_BPS: Array[int] = [
	0,     # day 0  (new_moon)
	125,   # day 1  (waxing_crescent)
	495,   # day 2
	1091,  # day 3
	1883,  # day 4
	2831,  # day 5
	3887,  # day 6
	5000,  # day 7  (first_quarter)
	6113,  # day 8  (waxing_gibbous)
	7169,  # day 9
	8117,  # day 10
	8909,  # day 11
	9505,  # day 12
	9875,  # day 13
	10000, # day 14 (full_moon)
	9875,  # day 15 (waning_gibbous)
	9505,  # day 16
	8909,  # day 17
	8117,  # day 18
	7169,  # day 19
	6113,  # day 20
	5000,  # day 21 (last_quarter)
	3887,  # day 22 (waning_crescent)
	2831,  # day 23
	1883,  # day 24
	1091,  # day 25
	495,   # day 26
	125,   # day 27
]

## Pure integer quarter-wave cosine table: round(cos(deg) * 1000) for deg in 0..90 (zero float drift!).
const _COS_MILLI_Q1: Array[int] = [
	1000, 1000, 999, 999, 998, 996, 995, 993, 990, 988,
	985, 982, 978, 974, 970, 966, 961, 956, 951, 946,
	940, 934, 927, 921, 914, 906, 899, 891, 883, 875,
	866, 857, 848, 839, 829, 819, 809, 799, 788, 777,
	766, 755, 743, 731, 719, 707, 695, 682, 669, 656,
	643, 629, 616, 602, 588, 574, 559, 545, 530, 515,
	500, 485, 469, 454, 438, 423, 407, 391, 375, 358,
	342, 326, 309, 292, 276, 259, 242, 225, 208, 191,
	174, 156, 139, 122, 105, 87, 70, 52, 35, 17,
	0,
]

const CLEAR_SKY_WEATHERS: Array[String] = ["clear", "heatwave"]
const WEATHER_LIGHT_MULT_BPS := {
	"clear": 10000,
	"heatwave": 9600,
	"fog": 7400,
	"cloudy": 5200,
	"overcast": 5200,
	"rain": 4400,
	"snow": 4600,
	"storm": 2800,
	"blizzard": 2600,
	"sandstorm": 3200,
}

const COMET_NAMES: Array[String] = [
	"The Crimson Spindle",
	"Aurelia's Lance",
	"The Ash-Tailed Herald",
	"Vaelgor's Torch",
	"The Pale Crown-Breaker",
	"Sovereign's Embershard",
	"The Cold-Iron Arrow",
	"The Wanderer of Winter",
]

const CONSTELLATION_ORDER: Array[String] = [
	"the_anvil",
	"the_stag",
	"the_crown",
	"the_longship",
	"the_lantern",
	"the_serpent",
	"the_hearth",
	"the_scales",
]

## Canonical 8 constellations with exact integer star charts (0..10000 bp sky projection),
## starline edges, zenith season windows & cultural lore mappings enriched from DataRoot.
const CONSTELLATION_CATALOG := {
	"the_anvil": {
		"id": "the_anvil",
		"name": "The Anvil",
		"primary_culture": "forgefolk",
		"myth_domain": "craft",
		"myth_maker_tag": "smith",
		"zenith_season": "Winter",
		"zenith_day_start": 275,
		"zenith_day_end": 355,
		"ra_mdeg": 315000,
		"dec_mdeg": 48000,
		"cultural_names": {
			"forgefolk": "Khaz-Durin's Hammer-Block",
			"clanfolk": "The Iron Cairn",
			"imperial": "Incus Primus",
			"hearthfolk": "The Smith's Rest",
		},
		"stars": [
			{"name": "Hornstar",    "x_bp": 1400, "y_bp": 2400, "mag_centi": 110},
			{"name": "Face-Core",   "x_bp": 2150, "y_bp": 2250, "mag_centi": 145},
			{"name": "Heel-Spark",  "x_bp": 2850, "y_bp": 2450, "mag_centi": 170},
			{"name": "Waist-Iron",  "x_bp": 2400, "y_bp": 3000, "mag_centi": 220},
			{"name": "Foot-North",  "x_bp": 1850, "y_bp": 3450, "mag_centi": 195},
			{"name": "Foot-South",  "x_bp": 2800, "y_bp": 3500, "mag_centi": 205},
			{"name": "Bellows-Eye", "x_bp": 1650, "y_bp": 2950, "mag_centi": 260},
		],
		"edges": [[0, 1], [1, 2], [2, 3], [3, 5], [5, 4], [4, 6], [6, 0], [6, 3]],
	},
	"the_stag": {
		"id": "the_stag",
		"name": "The Stag",
		"primary_culture": "hedgefolk",
		"myth_domain": "beasts",
		"myth_maker_tag": "great_beast",
		"zenith_season": "Spring",
		"zenith_day_start": 10,
		"zenith_day_end": 85,
		"ra_mdeg": 42000,
		"dec_mdeg": 34000,
		"cultural_names": {
			"hedgefolk": "The White Hart of Greenbough",
			"hearthfolk": "The Antlered King",
			"clanfolk": "Ridge-Runner",
			"imperial": "Cervus Aureus",
		},
		"stars": [
			{"name": "Crown-Tine",  "x_bp": 4150, "y_bp": 1500, "mag_centi": 130},
			{"name": "Brow-Tine",   "x_bp": 4650, "y_bp": 1750, "mag_centi": 185},
			{"name": "Stag-Eye",    "x_bp": 4300, "y_bp": 2250, "mag_centi": 95},
			{"name": "Withers",     "x_bp": 3850, "y_bp": 2750, "mag_centi": 160},
			{"name": "Haunch",      "x_bp": 3350, "y_bp": 3100, "mag_centi": 190},
			{"name": "Fore-Hoof",   "x_bp": 4250, "y_bp": 3550, "mag_centi": 235},
			{"name": "Hind-Hoof",   "x_bp": 3250, "y_bp": 3800, "mag_centi": 245},
			{"name": "Royal-Spur",  "x_bp": 3750, "y_bp": 1650, "mag_centi": 215},
		],
		"edges": [[7, 2], [0, 2], [1, 2], [2, 3], [3, 4], [3, 5], [4, 6]],
	},
	"the_crown": {
		"id": "the_crown",
		"name": "The Crown",
		"primary_culture": "imperial",
		"myth_domain": "sun",
		"myth_maker_tag": "twins",
		"zenith_season": "Summer",
		"zenith_day_start": 100,
		"zenith_day_end": 175,
		"ra_mdeg": 128000,
		"dec_mdeg": 62000,
		"cultural_names": {
			"imperial": "Corona Imperatoris",
			"steppe_riders": "The Golden Yurt-Ring",
			"hearthfolk": "The Sovereign's Diadem",
			"fjordfolk": "Jarl's Torc",
		},
		"stars": [
			{"name": "Diadem-West",  "x_bp": 5450, "y_bp": 2250, "mag_centi": 175},
			{"name": "Spire-Left",   "x_bp": 5750, "y_bp": 1550, "mag_centi": 150},
			{"name": "Apex-Gem",     "x_bp": 6250, "y_bp": 1300, "mag_centi": 80},
			{"name": "Spire-Right",  "x_bp": 6750, "y_bp": 1550, "mag_centi": 145},
			{"name": "Diadem-East",  "x_bp": 7050, "y_bp": 2250, "mag_centi": 170},
			{"name": "Band-Mid",     "x_bp": 6250, "y_bp": 2450, "mag_centi": 195},
			{"name": "Sceptre-Jewel","x_bp": 6250, "y_bp": 1900, "mag_centi": 210},
		],
		"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [2, 6], [6, 5]],
	},
	"the_longship": {
		"id": "the_longship",
		"name": "The Longship",
		"primary_culture": "fjordfolk",
		"myth_domain": "sea",
		"myth_maker_tag": "drowned_giant",
		"zenith_season": "Autumn",
		"zenith_day_start": 190,
		"zenith_day_end": 265,
		"ra_mdeg": 215000,
		"dec_mdeg": 44000,
		"cultural_names": {
			"fjordfolk": "Skidbladnir the Ice-Keel",
			"canopy_kin": "The Star-Canoe",
			"imperial": "Navis Borealis",
			"hearthfolk": "The Tide-Drifter",
		},
		"stars": [
			{"name": "Dragon-Prow",  "x_bp": 7750, "y_bp": 2500, "mag_centi": 105},
			{"name": "Bow-Strake",   "x_bp": 8050, "y_bp": 3250, "mag_centi": 165},
			{"name": "Keel-Heart",   "x_bp": 8650, "y_bp": 3450, "mag_centi": 140},
			{"name": "Stern-Post",   "x_bp": 9250, "y_bp": 3100, "mag_centi": 175},
			{"name": "Tail-Finial",  "x_bp": 9450, "y_bp": 2400, "mag_centi": 210},
			{"name": "Mast-Head",    "x_bp": 8600, "y_bp": 1800, "mag_centi": 90},
			{"name": "Yard-Fore",    "x_bp": 8150, "y_bp": 2250, "mag_centi": 220},
			{"name": "Yard-Aft",     "x_bp": 9050, "y_bp": 2250, "mag_centi": 225},
		],
		"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [5, 6], [5, 7], [6, 7]],
	},
	"the_lantern": {
		"id": "the_lantern",
		"name": "The Lantern",
		"primary_culture": "wellfolk",
		"myth_domain": "fate",
		"myth_maker_tag": "weaver",
		"zenith_season": "Winter",
		"zenith_day_start": 285,
		"zenith_day_end": 360,
		"ra_mdeg": 345000,
		"dec_mdeg": 22000,
		"cultural_names": {
			"wellfolk": "The Oasis Way-Lamp",
			"imperial": "Lucerna Vigilans",
			"hearthfolk": "The Watchman's Gleam",
			"forgefolk": "Deepshaft Censer",
		},
		"stars": [
			{"name": "Bail-Ring",    "x_bp": 1650, "y_bp": 5550, "mag_centi": 160},
			{"name": "Hood-Peak",    "x_bp": 1650, "y_bp": 6100, "mag_centi": 175},
			{"name": "Wick-Core",    "x_bp": 1650, "y_bp": 6900, "mag_centi": 75},
			{"name": "Glass-West",   "x_bp": 1150, "y_bp": 6900, "mag_centi": 200},
			{"name": "Glass-East",   "x_bp": 2150, "y_bp": 6900, "mag_centi": 205},
			{"name": "Oil-Base",     "x_bp": 1650, "y_bp": 7750, "mag_centi": 155},
		],
		"edges": [[0, 1], [1, 3], [1, 4], [3, 5], [4, 5], [1, 2], [2, 5], [3, 2], [2, 4]],
	},
	"the_serpent": {
		"id": "the_serpent",
		"name": "The Serpent",
		"primary_culture": "fenfolk",
		"myth_domain": "death",
		"myth_maker_tag": "fire_wyrm",
		"zenith_season": "Autumn",
		"zenith_day_start": 185,
		"zenith_day_end": 260,
		"ra_mdeg": 248000,
		"dec_mdeg": -18000,
		"cultural_names": {
			"fenfolk": "The Reed-Coil Wyrm",
			"goblin_warren": "Deep-Fang",
			"imperial": "Ophis Noctis",
			"fjordfolk": "World-Eel",
		},
		"stars": [
			{"name": "Fang-Star",    "x_bp": 3050, "y_bp": 6050, "mag_centi": 115},
			{"name": "Hood-Crest",   "x_bp": 3550, "y_bp": 5750, "mag_centi": 175},
			{"name": "Neck-Bend",    "x_bp": 3950, "y_bp": 6400, "mag_centi": 190},
			{"name": "First-Coil",   "x_bp": 3400, "y_bp": 7050, "mag_centi": 150},
			{"name": "Spine-Scale",  "x_bp": 4150, "y_bp": 7650, "mag_centi": 185},
			{"name": "Second-Coil",  "x_bp": 4950, "y_bp": 7250, "mag_centi": 160},
			{"name": "Tail-Loop",    "x_bp": 5250, "y_bp": 8050, "mag_centi": 220},
			{"name": "Rattle-Tip",   "x_bp": 4650, "y_bp": 8550, "mag_centi": 250},
		],
		"edges": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7]],
	},
	"the_hearth": {
		"id": "the_hearth",
		"name": "The Hearth",
		"primary_culture": "hearthfolk",
		"myth_domain": "growth",
		"myth_maker_tag": "mother_tree",
		"zenith_season": "Spring",
		"zenith_day_start": 5,
		"zenith_day_end": 88,
		"ra_mdeg": 68000,
		"dec_mdeg": 16000,
		"cultural_names": {
			"hearthfolk": "The Warm Ingle",
			"clanfolk": "The Hall-Fire",
			"imperial": "Focus Domesticus",
			"wellfolk": "The Ember-Well",
		},
		"stars": [
			{"name": "Chimney-Top",  "x_bp": 6350, "y_bp": 5250, "mag_centi": 165},
			{"name": "Mantel-West",  "x_bp": 5700, "y_bp": 6050, "mag_centi": 150},
			{"name": "Mantel-East",  "x_bp": 7000, "y_bp": 6050, "mag_centi": 155},
			{"name": "Ember-Heart",  "x_bp": 6350, "y_bp": 6700, "mag_centi": 85},
			{"name": "Jamb-West",    "x_bp": 5800, "y_bp": 7450, "mag_centi": 195},
			{"name": "Jamb-East",    "x_bp": 6900, "y_bp": 7450, "mag_centi": 200},
			{"name": "Hearthstone",  "x_bp": 6350, "y_bp": 7750, "mag_centi": 180},
		],
		"edges": [[0, 1], [0, 2], [1, 2], [1, 4], [2, 5], [4, 6], [5, 6], [3, 6], [3, 1], [3, 2]],
	},
	"the_scales": {
		"id": "the_scales",
		"name": "The Scales",
		"primary_culture": "clanfolk",
		"myth_domain": "poetry",
		"myth_maker_tag": "singer",
		"zenith_season": "Summer",
		"zenith_day_start": 95,
		"zenith_day_end": 180,
		"ra_mdeg": 162000,
		"dec_mdeg": -8000,
		"cultural_names": {
			"clanfolk": "The Oath-Balance",
			"imperial": "Libra Justitiae",
			"wellfolk": "The Coin-Beam",
			"hearthfolk": "The Harvest Measure",
		},
		"stars": [
			{"name": "Fulcrum-Star", "x_bp": 8450, "y_bp": 5450, "mag_centi": 100},
			{"name": "Beam-West",    "x_bp": 7700, "y_bp": 6100, "mag_centi": 155},
			{"name": "Beam-East",    "x_bp": 9200, "y_bp": 6100, "mag_centi": 150},
			{"name": "Pan-West-Rim", "x_bp": 7450, "y_bp": 7150, "mag_centi": 195},
			{"name": "Pan-West-Base","x_bp": 7950, "y_bp": 7300, "mag_centi": 210},
			{"name": "Pan-East-Rim", "x_bp": 8950, "y_bp": 7300, "mag_centi": 205},
			{"name": "Pan-East-Base","x_bp": 9450, "y_bp": 7150, "mag_centi": 190},
		],
		"edges": [[0, 1], [0, 2], [1, 2], [1, 3], [1, 4], [3, 4], [2, 5], [2, 6], [5, 6]],
	},
}

# ---- Authoritative integer/string simulation state (100% lossless $i64 JSON serializable) ----
var world_seed: int = 1
var current_tick: int = 0
var weather_state: String = "clear"
var knob_night_bonus: float = 1.0

var _node_offset: int = 0
var _comet_offset: int = 0
var _comet_period: int = 247

var next_omen_seq: int = 1
var next_chart_seq: int = 1
var next_prediction_seq: int = 1
var next_proclamation_seq: int = 1
var next_notice_seq: int = 1

var constellations: Dictionary = {}       # String id -> enriched Dictionary from DataRoot
var culture_profiles: Dictionary = {}     # String culture_id -> compact DataRoot summary
var myth_omen_hooks: Array[String] = []   # Loaded from data/cultures/_myth.json

var slots: Dictionary = {}                # int player_slot -> isolated Star Atlas & telemetry
var omen_log: Array[Dictionary] = []      # Recorded celestial omen occurrences (with $i64 omen_id)
var prophecy_log: Array[Dictionary] = []  # Proclaimed omens & religious resonance records
var command_history: Array[Dictionary] = []

## Optional non-owning NoticeFeed reference for surfacing celestial prophecies.
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 4201, p_tick: int = 0, p_weather: String = "clear") -> void:
	world_seed = p_world_seed
	current_tick = p_tick
	weather_state = _sanitize_weather(p_weather)
	_init_orbital_epochs()
	_load_cultural_astronomy_data()
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ASTRO_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]), row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


@warning_ignore("integer_division")
static func _floor_div(a: int, b: int) -> int:
	var q: int = a / b
	var r: int = a % b
	if r != 0 and ((r < 0) != (b < 0)):
		q -= 1
	return q


static func _sanitize_weather(raw: String) -> String:
	var w := raw.strip_edges().to_lower()
	if WEATHER_LIGHT_MULT_BPS.has(w):
		return w
	return "clear"


## Pure integer cosine in milli-units (-1000..+1000) for integer degrees.
static func _cos_milli(deg: int) -> int:
	var a := posmod(deg, 360)
	if a <= 90:
		return _COS_MILLI_Q1[a]
	if a <= 180:
		return -_COS_MILLI_Q1[180 - a]
	if a <= 270:
		return -_COS_MILLI_Q1[a - 180]
	return _COS_MILLI_Q1[360 - a]


func _init_orbital_epochs() -> void:
	_node_offset = RealmRng.draw_int_range(world_seed, 101, RealmRng.STREAM_WG_CALENDAR, 1, 0, 0, 99)
	_comet_offset = RealmRng.draw_int_range(world_seed, 102, RealmRng.STREAM_WG_CALENDAR, 2, 0, 15, 190)
	_comet_period = RealmRng.draw_int_range(world_seed, 103, RealmRng.STREAM_WG_CALENDAR, 3, 0, 223, 269)


func _load_cultural_astronomy_data() -> void:
	culture_profiles.clear()
	myth_omen_hooks.clear()
	constellations.clear()

	# 1. Load canonical cultures index + individual culture JSON files via DataRoot
	var idx_doc: Variant = DataRoot.load_json("cultures/_index.json")
	if idx_doc is Dictionary and (idx_doc as Dictionary).get("cultures") is Array:
		for cv in ((idx_doc as Dictionary)["cultures"] as Array):
			if not (cv is Dictionary):
				continue
			var cd: Dictionary = cv
			var cid := String(cd.get("id", ""))
			if cid == "":
				continue
			var full_c: Variant = DataRoot.load_json("cultures/%s.json" % cid)
			var values_d: Dictionary = {}
			if full_c is Dictionary and (full_c as Dictionary).get("values") is Dictionary:
				values_d = ((full_c as Dictionary)["values"] as Dictionary).duplicate(true)
			var top_b: Array = []
			if cd.get("top_biomes") is Array:
				for bv in (cd["top_biomes"] as Array):
					top_b.append(String(bv))
			culture_profiles[cid] = {
				"id": cid,
				"style_family": String(cd.get("style_family", "anglo")),
				"language_family": String(cd.get("language_family", "lowland")),
				"top_biomes": top_b,
				"values": values_d,
			}

	# 2. Load canonical myth beats from data/cultures/_myth.json via DataRoot
	var mdoc: Variant = DataRoot.load_json("cultures/_myth.json")
	var maker_domains: Dictionary = {}
	if mdoc is Dictionary and (mdoc as Dictionary).get("beats") is Array:
		for bv in ((mdoc as Dictionary)["beats"] as Array):
			if not (bv is Dictionary):
				continue
			var bd: Dictionary = bv
			var bid := String(bd.get("id", ""))
			var opts: Array = bd.get("options", [])
			for ov in opts:
				if not (ov is Dictionary):
					continue
				var od: Dictionary = ov
				var tag := String(od.get("tag", ""))
				if bid == "maker" and od.get("domains") is Array:
					maker_domains[tag] = (od["domains"] as Array).duplicate(true)
				if bid == "promise" and (tag == "return_at_omen" or tag == "final_fire" or tag == "endless_cycle"):
					myth_omen_hooks.append("myth:%s.%s" % [bid, tag])
				elif bid == "wound" and tag == "sky_cracked":
					myth_omen_hooks.append("myth:%s.%s" % [bid, tag])
	myth_omen_hooks.sort()

	# 3. Build enriched 8-constellation table grounded in loaded cultures + myth data
	for cid_key: String in CONSTELLATION_ORDER:
		var spec: Dictionary = (CONSTELLATION_CATALOG[cid_key] as Dictionary).duplicate(true)
		var pc := String(spec["primary_culture"])
		var cprof: Dictionary = culture_profiles.get(pc, {})
		spec["culture_loaded"] = not cprof.is_empty()
		spec["culture_style_family"] = String(cprof.get("style_family", "anglo"))
		spec["culture_top_biomes"] = (cprof.get("top_biomes", []) as Array).duplicate()
		var mtag := String(spec["myth_maker_tag"])
		var mdoms: Array = maker_domains.get(mtag, [String(spec["myth_domain"])])
		spec["myth_domains_loaded"] = mdoms.duplicate()
		spec["primary_cultural_lore_name"] = String((spec["cultural_names"] as Dictionary).get(pc, String(spec["name"])))
		constellations[cid_key] = spec


func attach_notice_feed(p_feed: NoticeFeed) -> void:
	notice_feed = p_feed
	if notice_feed != null:
		for s: int in active_slots():
			notice_feed.register_slot(s)


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("monsters.night_bonus"):
		var raw_nb: Variant = overrides["monsters.night_bonus"]
		if (raw_nb is float or raw_nb is int) and not (raw_nb is bool) and is_finite(float(raw_nb)):
			knob_night_bonus = clampf(float(raw_nb), 0.0, 3.0)


@warning_ignore("integer_division")
func _scale_nocturnal_surge_bps(base_mult_bps: int) -> int:
	if is_equal_approx(knob_night_bonus, 1.0) or base_mult_bps <= BPS_SCALE:
		return base_mult_bps
	var night_bps := clampi(int(round(knob_night_bonus * float(BPS_SCALE))), 0, 30000)
	return BPS_SCALE + ((base_mult_bps - BPS_SCALE) * night_bps) / BPS_SCALE


@warning_ignore("integer_division")
func nocturnal_threat_mult_bps(tick_override: int = -1) -> int:
	var t := tick_override if tick_override >= 0 else current_tick
	var hour := posmod(t, TICKS_PER_DAY) / TICKS_PER_HOUR
	var is_night := (hour <= 4 or hour >= 21)
	if not is_night or is_equal_approx(knob_night_bonus, 1.0):
		return BPS_SCALE
	var night_bps := clampi(int(round(knob_night_bonus * float(BPS_SCALE))), 0, 30000)
	return clampi(5000 + (night_bps / 2), 5000, 20000)


# ===================================================================== Slot Lifecycle (2P Isolated)

func register_slot(slot: int, scholar_name: String = "", culture_id: String = "hearthfolk") -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	var clean_name := scholar_name.strip_edges()
	if clean_name == "":
		clean_name = "Astronomer_%d" % slot
	var clean_culture := culture_id.strip_edges().to_lower()
	if clean_culture == "":
		clean_culture = "hearthfolk"
	slots[slot] = {
		"slot": slot,
		"scholar_name": clean_name,
		"culture_id": clean_culture,
		"charted_constellations": [],      # Array[String] (sorted unique IDs)
		"star_atlas": {},                  # String constellation_id -> chart record Dictionary
		"eclipse_predictions": [],         # Array[Dictionary]
		"tide_tables_read": 0,
		"last_tide_table": [],
		"proclaimed_omens": [],            # Array[int proclamation_id]
		"astronomy_xp": 0,
		"astronomer_rank": "Apprentice",
	}
	if notice_feed != null:
		notice_feed.register_slot(slot)
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	slots.erase(slot)


func has_slot(slot: int) -> bool:
	return slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		return {}
	return (slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not slots.has(slot):
		return ""
	return RealmRng.hash_variant(slots[slot])


static func _rank_for_xp(xp: int) -> String:
	if xp >= 600:
		return "Grand Astrolabist"
	if xp >= 320:
		return "Master Star-Chartist"
	if xp >= 140:
		return "Royal Watcher"
	if xp >= 50:
		return "Journeyman Stargazer"
	return "Apprentice"


# ===================================================================== Pure Integer Lunar & Omen Ephemeris

func set_time(tick: int, p_weather: String = "") -> Dictionary:
	current_tick = tick
	if p_weather != "":
		weather_state = _sanitize_weather(p_weather)
	return get_ephemeris_at_tick(current_tick, weather_state)


func set_weather(p_weather: String) -> String:
	weather_state = _sanitize_weather(p_weather)
	return weather_state


func advance_ticks(delta_ticks: int, p_weather: String = "") -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	current_tick += delta_ticks
	if p_weather != "":
		weather_state = _sanitize_weather(p_weather)
	var eph := get_ephemeris_at_tick(current_tick, weather_state)
	var out := {"ok": true, "tick": current_tick, "ephemeris": eph}
	return out


## Exact phase name for any total day count in the 28-day lunar cycle.
static func phase_name_for_lunar_day(lunar_day: int) -> String:
	var d := posmod(lunar_day, LUNAR_CYCLE_DAYS)
	if d == 0:
		return "new_moon"
	if d <= 6:
		return "waxing_crescent"
	if d == 7:
		return "first_quarter"
	if d <= 13:
		return "waxing_gibbous"
	if d == 14:
		return "full_moon"
	if d <= 20:
		return "waning_gibbous"
	if d == 21:
		return "last_quarter"
	return "waning_crescent"


## Exact symmetric illumination in basis points (0..10000) for any day index.
static func illumination_bps_for_day(total_days: int) -> int:
	return LUNAR_ILLUM_BPS[posmod(total_days, LUNAR_CYCLE_DAYS)]


## Pure deterministic O(1) rare celestial event evaluator for a given `total_days`.
func evaluate_celestial_events_for_day(total_days: int) -> Dictionary:
	var lunar_day := posmod(total_days, LUNAR_CYCLE_DAYS)
	var lunation_idx := _floor_div(total_days, LUNAR_CYCLE_DAYS)
	var node_blood := posmod(lunation_idx * 17 + _node_offset, 100)
	var node_solar := posmod(lunation_idx * 17 + _node_offset + 50, 100)

	var is_blood_moon := (lunar_day == 14) and (node_blood < 18)
	var is_solar_eclipse := (lunar_day == 0) and (node_solar < 14)

	var comet_phase := posmod(total_days - _comet_offset, _comet_period)
	var is_comet := comet_phase < 5
	var comet_apparition_idx := _floor_div(total_days - _comet_offset, _comet_period)
	var comet_name := ""
	var comet_brightness_bps := 0
	if is_comet:
		var name_idx := posmod(int(RealmRng.draw_u64(world_seed, comet_apparition_idx, RealmRng.STREAM_INJ_OMEN, 7, 0) & 0x7FFF), COMET_NAMES.size())
		comet_name = COMET_NAMES[name_idx]
		# Symmetric 5-night brightness curve: 4500, 7800, 10000, 7800, 4500
		const COMET_CURVE := [4500, 7800, 10000, 7800, 4500]
		comet_brightness_bps = COMET_CURVE[comet_phase]

	var active_omens: Array[String] = []
	if is_blood_moon:
		active_omens.append("omen_blood_moon")
	if is_solar_eclipse:
		active_omens.append("omen_solar_eclipse")
	if is_comet:
		active_omens.append("omen_comet")

	var primary_omen := active_omens[0] if not active_omens.is_empty() else ""

	# Threat, boss, lair, and religious zeal resonance multipliers (pure fixed-point integers)
	var undead_threat_mult_bps := BPS_SCALE
	var predator_aggression_bps := BPS_SCALE
	var faith_zeal_delta := 0
	var prophecy_resonance_bps := 0

	if is_blood_moon:
		undead_threat_mult_bps = 16500
		predator_aggression_bps = 14500
		faith_zeal_delta += 22
		prophecy_resonance_bps = maxi(prophecy_resonance_bps, 9200)
	elif lunar_day == 14:
		predator_aggression_bps = 11500
		undead_threat_mult_bps = 10800

	if is_solar_eclipse:
		undead_threat_mult_bps = maxi(undead_threat_mult_bps, 13500)
		predator_aggression_bps = maxi(predator_aggression_bps, 12500)
		faith_zeal_delta += 18
		prophecy_resonance_bps = maxi(prophecy_resonance_bps, 8600)

	if is_comet:
		undead_threat_mult_bps = maxi(undead_threat_mult_bps, 11800)
		predator_aggression_bps = maxi(predator_aggression_bps, 11500)
		faith_zeal_delta += 12
		prophecy_resonance_bps = maxi(prophecy_resonance_bps, 6800)

	undead_threat_mult_bps = _scale_nocturnal_surge_bps(undead_threat_mult_bps)
	predator_aggression_bps = _scale_nocturnal_surge_bps(predator_aggression_bps)

	return {
		"total_days": total_days,
		"lunar_day": lunar_day,
		"lunation_index": lunation_idx,
		"is_blood_moon": is_blood_moon,
		"is_solar_eclipse": is_solar_eclipse,
		"is_comet_passage": is_comet,
		"comet_name": comet_name,
		"comet_day": comet_phase + 1 if is_comet else 0,
		"comet_brightness_bps": comet_brightness_bps,
		"active_omens": active_omens,
		"primary_omen": primary_omen,
		"undead_threat_mult_bps": undead_threat_mult_bps,
		"predator_aggression_bps": predator_aggression_bps,
		"faith_zeal_delta": faith_zeal_delta,
		"prophecy_resonance_bps": prophecy_resonance_bps,
	}


## Computes full pure-integer coastal Spring/Neap tide state for any tick.
@warning_ignore("integer_division")
func compute_tide_at_tick(tick: int) -> Dictionary:
	var total_days := _floor_div(tick, TICKS_PER_DAY)
	var min_of_day := posmod(tick, TICKS_PER_DAY)
	var lunar_day := posmod(total_days, LUNAR_CYCLE_DAYS)
	var illum_bp := LUNAR_ILLUM_BPS[lunar_day]

	# Syzygy alignment: 10000 bp at New (0) & Full (14) Moon -> Spring Tide; 0 bp at Quarter Moons -> Neap Tide!
	var syzygy_bp := absi(illum_bp - 5000) * 2
	var amplitude_mm := 550 + (syzygy_bp * 1050) / BPS_SCALE   # 550 mm (Neap) .. 1600 mm (Spring)
	var mean_sea_mm := 1500

	# Semidiurnal tide: 2 full cycles per 1440-minute day, delayed ~51 min/day (~26 deg) with moon transit
	var phase_deg := posmod(((min_of_day * 360) / 720) - lunar_day * 26, 360)
	var cos_m := _cos_milli(phase_deg)
	var tide_level_mm := mean_sea_mm + (amplitude_mm * cos_m) / 1000

	var high_mm := mean_sea_mm + amplitude_mm
	var low_mm := mean_sea_mm - amplitude_mm
	var regime := "moderate_tide"
	if syzygy_bp >= 7000:
		regime = "spring_tide"
	elif syzygy_bp <= 3000:
		regime = "neap_tide"

	return {
		"total_days": total_days,
		"lunar_day": lunar_day,
		"syzygy_bp": syzygy_bp,
		"tide_regime": regime,
		"tide_amplitude_mm": amplitude_mm,
		"tide_level_mm": tide_level_mm,
		"daily_high_mm": high_mm,
		"daily_low_mm": low_mm,
		"sea_cave_accessible": tide_level_mm <= 400,
		"shallow_bar_passable": tide_level_mm >= 2500,
		"daily_sea_cave_window": low_mm <= 400,
		"daily_shallow_bar_window": high_mm >= 2500,
	}


## Computes exact fixed-point nocturnal light & stealth exposure coupling for any tick + weather.
@warning_ignore("integer_division")
func compute_nocturnal_light(tick: int, p_weather: String = "") -> Dictionary:
	var w := _sanitize_weather(p_weather if p_weather != "" else weather_state)
	var cal := CalendarHud.decompose_tick(tick)
	var total_days := int(cal["total_days"])
	var hour := int(cal["hour"])
	var lunar_day := posmod(total_days, LUNAR_CYCLE_DAYS)
	var illum_bp := LUNAR_ILLUM_BPS[lunar_day]
	var ev := evaluate_celestial_events_for_day(total_days)
	var is_night := (hour <= 4 or hour >= 21)
	var is_twilight := (hour >= 5 and hour <= 7) or (hour >= 18 and hour <= 20)

	var sky_base_bp := 9200
	if is_night:
		if bool(ev["is_blood_moon"]):
			# Eclipsed crimson moon casts eerie dim light compared to bright silver full moon
			sky_base_bp = 1800
		else:
			# Starlight floor (700 bp) + moonlight up to +3500 bp on clear Full Moon (4200 bp total!)
			sky_base_bp = 700 + (illum_bp * 3500) / BPS_SCALE
		if bool(ev["is_comet_passage"]):
			sky_base_bp += (int(ev["comet_brightness_bps"]) * 350) / BPS_SCALE
	elif is_twilight:
		sky_base_bp = 4800 + (illum_bp * 600) / BPS_SCALE
	else:
		# Midday Solar Eclipse plunges daylight into eerie totality!
		if bool(ev["is_solar_eclipse"]) and hour >= 11 and hour <= 14:
			sky_base_bp = 1400
		else:
			sky_base_bp = 9200

	var w_mult_bp := int(WEATHER_LIGHT_MULT_BPS.get(w, BPS_SCALE))
	var nocturnal_light_bps := clampi((sky_base_bp * w_mult_bp) / BPS_SCALE, 400, 10000)

	# Stealth shadow bonus on dark nights (peaks at New Moon +2500 bp; 0 bp under bright Full Moon!)
	var stealth_shadow_bonus_bps := maxi(0, 3200 - nocturnal_light_bps) if is_night else 0
	var stealth_visibility_mult_bps := clampi(6200 + (nocturnal_light_bps * 9000) / BPS_SCALE, 6500, 15200)

	return {
		"tick": tick,
		"hour": hour,
		"is_night": is_night,
		"is_twilight": is_twilight,
		"weather": w,
		"lunar_phase": phase_name_for_lunar_day(lunar_day),
		"lunar_illumination_bps": illum_bp,
		"nocturnal_light_bps": nocturnal_light_bps,
		"ambient_light_01": float(nocturnal_light_bps) / float(BPS_SCALE),
		"stealth_shadow_bonus_bps": stealth_shadow_bonus_bps,
		"stealth_visibility_mult_bps": stealth_visibility_mult_bps,
		"sky_clear_for_stargazing": is_night and (w in CLEAR_SKY_WEATHERS),
	}


## Complete deterministic ephemeris snapshot at any tick and weather.
func get_ephemeris_at_tick(tick: int, p_weather: String = "") -> Dictionary:
	var w := _sanitize_weather(p_weather if p_weather != "" else weather_state)
	var cal := CalendarHud.decompose_tick(tick)
	var total_days := int(cal["total_days"])
	var lunar_day := posmod(total_days, LUNAR_CYCLE_DAYS)
	var phase := phase_name_for_lunar_day(lunar_day)
	var illum_bp := LUNAR_ILLUM_BPS[lunar_day]
	var ev := evaluate_celestial_events_for_day(total_days)
	var tide := compute_tide_at_tick(tick)
	var light := compute_nocturnal_light(tick, w)
	var zenith_list := get_zenith_constellations(int(cal["day_of_year"]), String(cal["season"]))

	return {
		"tick": tick,
		"total_days": total_days,
		"year": int(cal["year"]),
		"season": String(cal["season"]),
		"month": int(cal["month"]),
		"month_name": String(cal["month_name"]),
		"day": int(cal["day"]),
		"day_of_year": int(cal["day_of_year"]),
		"hour": int(cal["hour"]),
		"minute": int(cal["minute"]),
		"clock_phase": String(cal["phase"]),
		"weather": w,
		"lunar_day": lunar_day,
		"lunar_phase": phase,
		"lunar_illumination_bps": illum_bp,
		"events": ev,
		"tide": tide,
		"tide_level_mm": int(tide["tide_level_mm"]),
		"tide_regime": String(tide["tide_regime"]),
		"nocturnal_light_bps": int(light["nocturnal_light_bps"]),
		"stealth_shadow_bonus_bps": int(light["stealth_shadow_bonus_bps"]),
		"stealth_visibility_mult_bps": int(light["stealth_visibility_mult_bps"]),
		"sky_clear_for_stargazing": bool(light["sky_clear_for_stargazing"]),
		"zenith_constellations": zenith_list,
	}


func get_current_ephemeris() -> Dictionary:
	return get_ephemeris_at_tick(current_tick, weather_state)


## Scans a multi-year window (pure O(N) over days) returning all Blood Moons, Solar Eclipses & Comet Passages!
func scan_celestial_events(start_day: int, num_days: int) -> Dictionary:
	var blood_moons: Array[Dictionary] = []
	var solar_eclipses: Array[Dictionary] = []
	var comets: Array[Dictionary] = []
	var last_comet_start := -999999

	var span := clampi(num_days, 1, 7200)
	for offset in range(span):
		var d := start_day + offset
		var ev := evaluate_celestial_events_for_day(d)
		var cal := CalendarHud.decompose_tick(d * TICKS_PER_DAY + 22 * TICKS_PER_HOUR)
		if bool(ev["is_blood_moon"]):
			blood_moons.append({
				"omen_kind": "omen_blood_moon",
				"total_days": d,
				"year": int(cal["year"]),
				"season": String(cal["season"]),
				"date_display": String(cal["date_display"]),
				"lunar_day": int(ev["lunar_day"]),
			})
		if bool(ev["is_solar_eclipse"]):
			solar_eclipses.append({
				"omen_kind": "omen_solar_eclipse",
				"total_days": d,
				"year": int(cal["year"]),
				"season": String(cal["season"]),
				"date_display": String(cal["date_display"]),
				"lunar_day": int(ev["lunar_day"]),
			})
		if bool(ev["is_comet_passage"]) and int(ev["comet_day"]) == 1 and d != last_comet_start:
			last_comet_start = d
			comets.append({
				"omen_kind": "omen_comet",
				"comet_name": String(ev["comet_name"]),
				"total_days": d,
				"duration_days": 5,
				"year": int(cal["year"]),
				"season": String(cal["season"]),
				"date_display": String(cal["date_display"]),
			})

	return {
		"start_day": start_day,
		"num_days": span,
		"blood_moons": blood_moons,
		"solar_eclipses": solar_eclipses,
		"comets": comets,
		"total_omens": blood_moons.size() + solar_eclipses.size() + comets.size(),
	}


# ===================================================================== Constellations & Seasonal Zenith

func get_constellation(constellation_id: String) -> Dictionary:
	var cid := constellation_id.strip_edges().to_lower()
	if not constellations.has(cid):
		return {}
	return (constellations[cid] as Dictionary).duplicate(true)


func list_constellations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: String in CONSTELLATION_ORDER:
		if constellations.has(cid):
			out.append((constellations[cid] as Dictionary).duplicate(true))
	return out


func get_zenith_constellations(day_of_year: int, season_name: String) -> Array[String]:
	var out: Array[String] = []
	for cid: String in CONSTELLATION_ORDER:
		var c: Dictionary = constellations[cid]
		var z_start := int(c["zenith_day_start"])
		var z_end := int(c["zenith_day_end"])
		if String(c["zenith_season"]) == season_name or (day_of_year >= z_start and day_of_year <= z_end):
			out.append(cid)
	return out


func get_constellation_cultural_name(constellation_id: String, culture_id: String) -> String:
	var c := get_constellation(constellation_id)
	if c.is_empty():
		return ""
	var cnames: Dictionary = c.get("cultural_names", {})
	var ck := culture_id.strip_edges().to_lower()
	if cnames.has(ck):
		return String(cnames[ck])
	return String(c.get("primary_cultural_lore_name", c.get("name", "")))


# ===================================================================== Live Systemic World Couplings

## Couples nocturnal lunar/eclipse light directly into a live `StealthSim` instance!
func apply_to_stealth_sim(stealth_sim: StealthSim, tick_override: int = -1, weather_override: String = "") -> Dictionary:
	var t := tick_override if tick_override >= 0 else current_tick
	var light := compute_nocturnal_light(t, weather_override)
	var applied := false
	if stealth_sim != null:
		applied = stealth_sim.set_ambient_light(float(light["ambient_light_01"]))
	return {
		"ok": applied,
		"tick": t,
		"lunar_phase": String(light["lunar_phase"]),
		"lunar_illumination_bps": int(light["lunar_illumination_bps"]),
		"nocturnal_light_bps": int(light["nocturnal_light_bps"]),
		"ambient_light_applied": float(light["ambient_light_01"]),
		"stealth_shadow_bonus_bps": int(light["stealth_shadow_bonus_bps"]),
		"stealth_visibility_mult_bps": int(light["stealth_visibility_mult_bps"]),
	}


## Couples Blood Moon / Solar Eclipse / Comet threat surges directly into a live `LairSim`!
@warning_ignore("integer_division")
func apply_to_lair_sim(lair_sim: LairSim, base_pressure: float = 1.2, base_raid_rate: float = 1.25, tick_override: int = -1) -> Dictionary:
	var t := tick_override if tick_override >= 0 else current_tick
	var total_days := _floor_div(t, TICKS_PER_DAY)
	var ev := evaluate_celestial_events_for_day(total_days)
	var night_bps := nocturnal_threat_mult_bps(t)
	var mult := float((int(ev["undead_threat_mult_bps"]) * night_bps) / BPS_SCALE) / float(BPS_SCALE)
	var pred_mult := float((int(ev["predator_aggression_bps"]) * night_bps) / BPS_SCALE) / float(BPS_SCALE)
	var new_pressure := snappedf(base_pressure * mult, 0.001)
	var new_raid_rate := snappedf(base_raid_rate * pred_mult, 0.001)
	if lair_sim != null:
		lair_sim.knob_pressure = new_pressure
		lair_sim.knob_raid_rate = new_raid_rate
	return {
		"ok": lair_sim != null,
		"primary_omen": String(ev["primary_omen"]),
		"is_blood_moon": bool(ev["is_blood_moon"]),
		"undead_threat_mult_bps": (int(ev["undead_threat_mult_bps"]) * night_bps) / BPS_SCALE,
		"predator_aggression_bps": (int(ev["predator_aggression_bps"]) * night_bps) / BPS_SCALE,
		"nocturnal_mult_bps": night_bps,
		"knob_night_bonus": knob_night_bonus,
		"knob_pressure": new_pressure,
		"knob_raid_rate": new_raid_rate,
	}


## Computes & reports Blood Moon / Eclipse apex surge modifiers for a live `BossEncounterSim`!
@warning_ignore("integer_division")
func apply_to_boss_sim(boss_sim: BossEncounterSim, tick_override: int = -1) -> Dictionary:
	var t := tick_override if tick_override >= 0 else current_tick
	var total_days := _floor_div(t, TICKS_PER_DAY)
	var ev := evaluate_celestial_events_for_day(total_days)
	var night_bps := nocturnal_threat_mult_bps(t)
	var base_mult_bps := (int(ev["undead_threat_mult_bps"]) * night_bps) / BPS_SCALE
	var per_boss: Array[Dictionary] = []

	if boss_sim != null:
		var bids := _sorted_int_keys(boss_sim.bosses)
		for bid: int in bids:
			var b: Dictionary = boss_sim.bosses[bid]
			var arch := String(b.get("archetype", ""))
			# Undead Barrow Wight surges hardest under a Blood Moon!
			var boss_mult_bps := base_mult_bps
			if bool(ev["is_blood_moon"]) and arch == "barrow_wight":
				boss_mult_bps = (_scale_nocturnal_surge_bps(18500) * night_bps) / BPS_SCALE
			var base_atk := int(b.get("base_attack_dmg", 34))
			var surged_atk := int((base_atk * boss_mult_bps) / BPS_SCALE)
			per_boss.append({
				"boss_id": bid,
				"name": String(b.get("name", "")),
				"archetype": arch,
				"threat_mult_bps": boss_mult_bps,
				"base_attack_dmg": base_atk,
				"surged_attack_dmg": surged_atk,
			})

	return {
		"ok": boss_sim != null,
		"primary_omen": String(ev["primary_omen"]),
		"is_blood_moon": bool(ev["is_blood_moon"]),
		"undead_threat_mult_bps": base_mult_bps,
		"nocturnal_mult_bps": night_bps,
		"boss_surges": per_boss,
	}


## Couples Blood Moon / Solar Eclipse / Comet prophecy omens into a live `ReligionMythsSim`!
## Elevates active faiths' `doctrines["zeal"]` and `schism_pressure` deterministically.
func apply_to_religion_sim(religion_sim: ReligionMythsSim, tick_override: int = -1) -> Dictionary:
	if religion_sim != null and not religion_sim.systems_religion_enabled:
		return {
			"ok": false,
			"error": "religion_disabled",
			"primary_omen": "",
			"zeal_delta": 0,
			"prophecy_resonance_bps": 0,
			"affected_faiths": [] as Array[Dictionary],
		}
	var t := tick_override if tick_override >= 0 else current_tick
	var total_days := _floor_div(t, TICKS_PER_DAY)
	var ev := evaluate_celestial_events_for_day(total_days)
	var zeal_delta := int(ev["faith_zeal_delta"])
	var prop_res := int(ev["prophecy_resonance_bps"])
	var affected: Array[Dictionary] = []

	if religion_sim != null and zeal_delta > 0:
		var fids := _sorted_int_keys(religion_sim.faiths)
		for fid: int in fids:
			var f: Dictionary = religion_sim.faiths[fid]
			if not bool(f.get("active", true)):
				continue
			var docs: Dictionary = f["doctrines"]
			var before_zeal := int(docs.get("zeal", 0))
			var after_zeal := clampi(before_zeal + zeal_delta, ReligionMythsSim.DOCTRINE_MIN, ReligionMythsSim.DOCTRINE_MAX)
			docs["zeal"] = after_zeal
			var before_sp := int(f.get("schism_pressure", 0))
			var sp_gain := int(prop_res / 100)
			var after_sp := clampi(before_sp + sp_gain, 0, ReligionMythsSim.MAX_SCHISM_PRESSURE)
			f["schism_pressure"] = after_sp
			affected.append({
				"faith_id": fid,
				"faith_name": String(f.get("name", "")),
				"zeal_before": before_zeal,
				"zeal_after": after_zeal,
				"schism_pressure_before": before_sp,
				"schism_pressure_after": after_sp,
			})

	return {
		"ok": religion_sim != null,
		"primary_omen": String(ev["primary_omen"]),
		"zeal_delta": zeal_delta,
		"prophecy_resonance_bps": prop_res,
		"affected_faiths": affected,
	}


## Surfaces active celestial omens (`omen_blood_moon`, `omen_solar_eclipse`, `omen_comet`)
## into `omen_log` (with `$i64` omen_id) and pushes canonical `NoticeFeed` alerts to slots!
func emit_omen_notices(settlement_id: int = 1, target_slots: Array = [], tick_override: int = -1) -> Dictionary:
	var t := tick_override if tick_override >= 0 else current_tick
	var total_days := _floor_div(t, TICKS_PER_DAY)
	var cal := CalendarHud.decompose_tick(t)
	var ev := evaluate_celestial_events_for_day(total_days)
	var active_omens: Array = ev["active_omens"]
	if active_omens.is_empty():
		return {"ok": true, "emitted": [], "count": 0}

	var recv_slots: Array[int] = []
	if not target_slots.is_empty():
		for sv in target_slots:
			var si := int(sv)
			if is_valid_slot(si) and not (si in recv_slots):
				recv_slots.append(si)
	elif notice_feed != null:
		recv_slots = notice_feed.slot_ids()
	else:
		recv_slots = active_slots()
	recv_slots.sort()

	var emitted: Array[Dictionary] = []
	for okind_v in active_omens:
		var okind := String(okind_v)
		var oid := OMEN_ID_TAG | next_omen_seq
		next_omen_seq += 1
		var headline := _format_omen_prophecy(okind, ev, cal)
		var rec := {
			"omen_id": oid,
			"omen_kind": okind,
			"tick": t,
			"total_days": total_days,
			"year": int(cal["year"]),
			"season": String(cal["season"]),
			"date_display": String(cal["date_display"]),
			"settlement_id": settlement_id,
			"undead_threat_mult_bps": int(ev["undead_threat_mult_bps"]),
			"faith_zeal_delta": int(ev["faith_zeal_delta"]),
			"prophecy_resonance_bps": int(ev["prophecy_resonance_bps"]),
			"text": headline,
			"notified_slots": recv_slots.duplicate(),
		}
		omen_log.append(rec)
		emitted.append(rec)

		if notice_feed != null:
			for sl: int in recv_slots:
				if not notice_feed.has_slot(sl):
					notice_feed.register_slot(sl)
				next_notice_seq += 1
				var ctx := {
					"event_id": oid,
					"settlement_id": settlement_id,
					"player_settlement_id": settlement_id,
					"in_settlement": true,
					"toast_when_override": true,
					"tick": t,
					"now_ms": (t + next_notice_seq * 10) * 1000,
					"importance": 0.96 if okind == "omen_blood_moon" else 0.90,
					"player_caused": false,
					"text": headline,
				}
				# Immediate dramatic on-screen prophecy toast + notice board + chronicle arrival news!
				notice_feed.push_event(sl, "ThreatEscalated", ctx)
				notice_feed.push_event(sl, "InjectorStarted", ctx)

	return {"ok": true, "emitted": emitted, "count": emitted.size()}


func _format_omen_prophecy(omen_kind: String, ev: Dictionary, cal: Dictionary) -> String:
	var date_s := "Year %d, %s" % [int(cal["year"]), String(cal["date_display"])]
	match omen_kind:
		"omen_blood_moon":
			return "[omen_blood_moon] Blood Moon rises on %s! Barrows stir (+%d%% undead threat) and temple bells toll in fevered zeal." % [
				date_s, (int(ev["undead_threat_mult_bps"]) - BPS_SCALE) / 100
			]
		"omen_solar_eclipse":
			return "[omen_solar_eclipse] The Sun is devoured at midday on %s! Twilight shrouds the realm as prophets cry out." % date_s
		"omen_comet":
			return "[omen_comet] %s blazes across the firmament on %s (Night %d/5) — chroniclers foretell upheaval." % [
				String(ev.get("comet_name", "The Omen Comet")), date_s, int(ev.get("comet_day", 1))
			]
		_:
			return "[%s] Celestial sign witnessed on %s." % [omen_kind, date_s]


# ===================================================================== Slot-Scoped CommandOps Execution

## Canonical GameCommand dispatcher for all 4 slot-scoped astronomy ops.
func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if not slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var arg_err := CommandOps.check_args(op, args)
	if arg_err != "":
		return {"ok": false, "error": arg_err}

	var res := {}
	match op:
		&"astro_chart_constellation":
			res = chart_constellation(slot, String(args["constellation_id"]), args)
		&"astro_predict_eclipse":
			res = predict_eclipse(slot, int(args["horizon_days"]))
		&"astro_read_tide_table":
			res = read_tide_table(slot, int(args["days_ahead"]))
		&"astro_proclaim_omen":
			res = proclaim_omen(slot, String(args["omen_kind"]), int(args["settlement_id"]), String(args.get("prophecy_text", "")))
		_:
			res = {"ok": false, "error": "unsupported_astro_op:%s" % String(op)}

	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"slot": slot,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


## Charts a constellation into `slot`'s isolated Star Atlas.
## Clean negative controls: blocks daytime (`hour 6..18` unless total solar eclipse) & overcast/storm skies!
func chart_constellation(slot: int, constellation_id: String, opts: Dictionary = {}) -> Dictionary:
	if not slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var cid := constellation_id.strip_edges().to_lower()
	if not constellations.has(cid):
		return {"ok": false, "error": "unknown_constellation"}

	var w := _sanitize_weather(String(opts.get("weather", weather_state)))
	var t := int(opts.get("tick", current_tick))
	var eph := get_ephemeris_at_tick(t, w)
	var hour := int(eph["hour"])
	var ev: Dictionary = eph["events"]
	var is_night := (hour <= 4 or hour >= 21)
	var eclipse_totality := bool(ev["is_solar_eclipse"]) and hour >= 11 and hour <= 14

	if not is_night and not eclipse_totality:
		return {
			"ok": false,
			"error": "daytime_blocks_stargazing",
			"hour": hour,
			"weather": w,
		}
	if not (w in CLEAR_SKY_WEATHERS):
		return {
			"ok": false,
			"error": "weather_blocks_stargazing",
			"hour": hour,
			"weather": w,
		}

	var sl: Dictionary = slots[slot]
	var charted: Array = sl["charted_constellations"]
	if cid in charted:
		return {"ok": false, "error": "already_charted", "constellation_id": cid}

	var cdef: Dictionary = constellations[cid]
	var in_zenith := cid in (eph["zenith_constellations"] as Array)
	var lunar_glare := int(eph["lunar_illumination_bps"])
	# Dark skies (New Moon) + zenith season yield crispest astrolabe sightings!
	var clarity_bps := clampi(9800 - int(lunar_glare / 5) + (600 if in_zenith else -800), 4500, 10000)
	var xp_gain := 85 if in_zenith else 55
	var chart_id := CHART_ID_TAG | next_chart_seq
	next_chart_seq += 1

	var cult := String(sl["culture_id"])
	var lore_name := get_constellation_cultural_name(cid, cult)
	var rec := {
		"chart_id": chart_id,
		"slot": slot,
		"constellation_id": cid,
		"name": String(cdef["name"]),
		"cultural_lore_name": lore_name,
		"tick": t,
		"year": int(eph["year"]),
		"season": String(eph["season"]),
		"in_zenith": in_zenith,
		"clarity_bps": clarity_bps,
		"star_count": (cdef["stars"] as Array).size(),
		"xp_gained": xp_gain,
	}

	charted.append(cid)
	charted.sort()
	(sl["star_atlas"] as Dictionary)[cid] = rec
	sl["astronomy_xp"] = int(sl["astronomy_xp"]) + xp_gain
	sl["astronomer_rank"] = _rank_for_xp(int(sl["astronomy_xp"]))

	return {
		"ok": true,
		"chart_id": chart_id,
		"slot": slot,
		"constellation_id": cid,
		"cultural_lore_name": lore_name,
		"in_zenith": in_zenith,
		"clarity_bps": clarity_bps,
		"charted_count": charted.size(),
		"astronomer_rank": String(sl["astronomer_rank"]),
	}


## Predicts upcoming Blood Moons, Solar Eclipses & Comets over `horizon_days` for `slot`.
func predict_eclipse(slot: int, horizon_days: int) -> Dictionary:
	if not slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if horizon_days < 1 or horizon_days > 3600:
		return {"ok": false, "error": "invalid_horizon_days"}

	var start_day := _floor_div(current_tick, TICKS_PER_DAY)
	var scan := scan_celestial_events(start_day, horizon_days)
	var pid := PREDICTION_ID_TAG | next_prediction_seq
	next_prediction_seq += 1

	var rec := {
		"prediction_id": pid,
		"slot": slot,
		"tick": current_tick,
		"start_day": start_day,
		"horizon_days": horizon_days,
		"blood_moon_count": (scan["blood_moons"] as Array).size(),
		"solar_eclipse_count": (scan["solar_eclipses"] as Array).size(),
		"comet_count": (scan["comets"] as Array).size(),
		"next_blood_moon_day": int((scan["blood_moons"][0] as Dictionary)["total_days"]) if not (scan["blood_moons"] as Array).is_empty() else -1,
		"next_solar_eclipse_day": int((scan["solar_eclipses"][0] as Dictionary)["total_days"]) if not (scan["solar_eclipses"] as Array).is_empty() else -1,
		"next_comet_day": int((scan["comets"][0] as Dictionary)["total_days"]) if not (scan["comets"] as Array).is_empty() else -1,
	}

	var sl: Dictionary = slots[slot]
	(sl["eclipse_predictions"] as Array).append(rec)
	sl["astronomy_xp"] = int(sl["astronomy_xp"]) + 30
	sl["astronomer_rank"] = _rank_for_xp(int(sl["astronomy_xp"]))

	return {"ok": true, "prediction_id": pid, "prediction": rec, "scan": scan}


## Reads a multi-day coastal Spring/Neap tide table for `slot` highlighting Sea-Cave & Shallow-Bar windows.
func read_tide_table(slot: int, days_ahead: int) -> Dictionary:
	if not slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if days_ahead < 1 or days_ahead > 60:
		return {"ok": false, "error": "invalid_days_ahead"}

	var start_day := _floor_div(current_tick, TICKS_PER_DAY)
	var rows: Array[Dictionary] = []
	var spring_days := 0
	var neap_days := 0
	for d_off in range(days_ahead):
		var d := start_day + d_off
		var t_noon := d * TICKS_PER_DAY + 12 * TICKS_PER_HOUR
		var td := compute_tide_at_tick(t_noon)
		var regime := String(td["tide_regime"])
		if regime == "spring_tide":
			spring_days += 1
		elif regime == "neap_tide":
			neap_days += 1
		rows.append({
			"day": d,
			"lunar_day": int(td["lunar_day"]),
			"lunar_phase": phase_name_for_lunar_day(int(td["lunar_day"])),
			"tide_regime": regime,
			"daily_high_mm": int(td["daily_high_mm"]),
			"daily_low_mm": int(td["daily_low_mm"]),
			"sea_cave_window": bool(td["daily_sea_cave_window"]),
			"shallow_bar_window": bool(td["daily_shallow_bar_window"]),
		})

	var sl: Dictionary = slots[slot]
	sl["tide_tables_read"] = int(sl["tide_tables_read"]) + 1
	sl["last_tide_table"] = rows.duplicate(true)
	sl["astronomy_xp"] = int(sl["astronomy_xp"]) + 20
	sl["astronomer_rank"] = _rank_for_xp(int(sl["astronomy_xp"]))

	return {
		"ok": true,
		"slot": slot,
		"days_ahead": days_ahead,
		"spring_days": spring_days,
		"neap_days": neap_days,
		"table": rows,
	}


## Proclaims a celestial prophecy omen at a settlement for `slot` and surfaces it through `NoticeFeed`!
func proclaim_omen(slot: int, omen_kind: String, settlement_id: int, custom_text: String = "") -> Dictionary:
	if not slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var okind := omen_kind.strip_edges().to_lower()
	if not (okind in ["omen_blood_moon", "omen_solar_eclipse", "omen_comet"]):
		return {"ok": false, "error": "invalid_omen_kind"}
	if settlement_id <= 0:
		return {"ok": false, "error": "invalid_settlement_id"}

	var sl: Dictionary = slots[slot]
	var proc_id := PROCLAMATION_ID_TAG | next_proclamation_seq
	next_proclamation_seq += 1
	var cal := CalendarHud.decompose_tick(current_tick)
	var eph := get_current_ephemeris()
	var ev: Dictionary = eph["events"]
	var is_active_now := okind in (ev["active_omens"] as Array)

	var body := custom_text.strip_edges()
	if body == "":
		body = "[%s] %s proclaims the celestial sign on Year %d, %s!" % [
			okind, String(sl["scholar_name"]), int(cal["year"]), String(cal["date_display"])
		]
	elif not body.contains(okind):
		body = "[%s] %s" % [okind, body]

	var rec := {
		"proclamation_id": proc_id,
		"slot": slot,
		"scholar_name": String(sl["scholar_name"]),
		"omen_kind": okind,
		"settlement_id": settlement_id,
		"tick": current_tick,
		"active_in_sky": is_active_now,
		"text": body,
	}
	prophecy_log.append(rec)
	(sl["proclaimed_omens"] as Array).append(proc_id)
	sl["astronomy_xp"] = int(sl["astronomy_xp"]) + (60 if is_active_now else 25)
	sl["astronomer_rank"] = _rank_for_xp(int(sl["astronomy_xp"]))

	if notice_feed != null:
		if not notice_feed.has_slot(slot):
			notice_feed.register_slot(slot)
		next_notice_seq += 1
		var ctx := {
			"event_id": proc_id,
			"settlement_id": settlement_id,
			"player_settlement_id": settlement_id,
			"in_settlement": true,
			"is_actor": true,
			"toast_when_override": true,
			"tick": current_tick,
			"now_ms": (current_tick + next_notice_seq * 10) * 1000,
			"importance": 0.88,
			"player_caused": true,
			"text": body,
		}
		notice_feed.push_deed(slot, "Inform", ctx)
		notice_feed.push_event(slot, "InjectorStarted", ctx)

	return {
		"ok": true,
		"proclamation_id": proc_id,
		"omen_kind": okind,
		"active_in_sky": is_active_now,
		"text": body,
	}


# ===================================================================== Deterministic Hash & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var slot_out := {}
	for sl: int in _sorted_int_keys(slots):
		slot_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"weather_state": weather_state,
		"knob_night_bonus_bps": clampi(int(round(knob_night_bonus * float(BPS_SCALE))), 0, 30000),
		"node_offset": _node_offset,
		"comet_offset": _comet_offset,
		"comet_period": _comet_period,
		"next_omen_seq": next_omen_seq,
		"next_chart_seq": next_chart_seq,
		"next_prediction_seq": next_prediction_seq,
		"next_proclamation_seq": next_proclamation_seq,
		"next_notice_seq": next_notice_seq,
		"slots": slot_out,
		"omen_log": omen_log.duplicate(true),
		"prophecy_log": prophecy_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `AstronomyOmensSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_astronomy_sim_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 4201))
	current_tick = int(d.get("current_tick", 0))
	weather_state = _sanitize_weather(String(d.get("weather_state", "clear")))
	knob_night_bonus = clampf(float(int(d.get("knob_night_bonus_bps", BPS_SCALE))) / float(BPS_SCALE), 0.0, 3.0)
	_node_offset = int(d.get("node_offset", 0))
	_comet_offset = int(d.get("comet_offset", 0))
	_comet_period = clampi(int(d.get("comet_period", 247)), 180, 360)
	next_omen_seq = int(d.get("next_omen_seq", 1))
	next_chart_seq = int(d.get("next_chart_seq", 1))
	next_prediction_seq = int(d.get("next_prediction_seq", 1))
	next_proclamation_seq = int(d.get("next_proclamation_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["slot"])] = sld

	omen_log.clear()
	for r in (d.get("omen_log", []) as Array):
		if r is Dictionary:
			omen_log.append((r as Dictionary).duplicate(true))

	prophecy_log.clear()
	for r in (d.get("prophecy_log", []) as Array):
		if r is Dictionary:
			prophecy_log.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `AstronomyOmensSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `PROG` mixed-scope section 255 shared + per-slot slices, `END_`, `$i64`, CRC-32).
func pack_format3_envelope(slot_list: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in slot_list:
		var si := int(sv)
		if is_valid_slot(si) and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-astronomy-omens",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "astronomy_omens_state",
	}

	var prog_sections: Array = []
	prog_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		prog_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `AstronomyOmensSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(read_res.get("error", "read_envelope_failed")),
			"code": String(read_res.get("code", "")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("PROG"):
		return {"ok": false, "error": "missing_PROG_chunk"}
	var prog_ch: Dictionary = by_tag["PROG"]
	var decoded: Dictionary = prog_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_PROG_shared_section_255"}

	var sim := AstronomyOmensSim.new(1, 0, "clear")
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
