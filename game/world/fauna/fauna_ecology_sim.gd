class_name FaunaEcologySim
extends RefCounted
## Pure fixed-point integer Wildlife, Fauna Herds, Predator-Prey Ecology & Biome Hunting/Fishing
## Spawner natively inside `game/world/fauna/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Canonical 37-Biome Species Table loaded directly from `data/biomes/_index.json` and
##     `data/biomes/*.json` via `DataRoot` (enforcing strict subterranean isolation: ZERO surface
##     livestock or surface ungulates in `underdeep`!).
##   - Diurnal activity schedules (`dawn` / `day` / `dusk` / `night`): grazing herds forage by
##     day and bed down at night; nocturnal predators (`timber_wolf`) stalk at dusk/night, hunting
##     nearby prey herds and triggering herd flight & population ebb/recovery.
##   - Severe `WeatherClimateSim` coupling (`blizzard`, `storm`, `heatwave`, `sandstorm`) drives
##     exposed meadow/upland herds into sheltered valleys & woodlands until fair weather returns.
##   - Over-abundant wolf packs near settlements emit `NoticeFeed` livestock-raid warnings
##     (`event.MonsterRaid` + `event.BountyPosted`) and post deterministic culling bounties.
##   - 4 slot-scoped `CommandOps` (`fauna_track_herd`, `fauna_hunt_harvest`, `fauna_cull_predators`,
##     `fauna_stock_stream`) with strict 2-player (`slot 0` vs `slot 1`) isolation, direct canonical
##     `ItemLedger` harvesting (venison, pelts, boar-hide, trout, wool), sustainable floor guard &
##     ranger over-hunting notices, and clean depleted-herd negative control.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) and `SaveGame` Format-3 `.rlmsav` envelopes.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys.

const SCHEMA_FORMAT := "realm-fauna-ecology/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const BPS_SCALE := 10000
const MAX_SLOT := 254

const WOLF_RAID_POP_THRESHOLD := 6
const WOLF_RAID_DIST_M := 450
const WOLF_BOUNTY_PER_PELT_CP := 35
const WOLF_PACK_CLEAR_BONUS_CP := 60
const STOCK_STREAM_COST_CP := 24

const FAUNA_COMMANDS := [
	[&"fauna_track_herd",     CommandOps.Route.SIM, ["herd_id"]],
	[&"fauna_hunt_harvest",   CommandOps.Route.SIM, ["herd_id"]],
	[&"fauna_cull_predators", CommandOps.Route.SIM, ["herd_id"]],
	[&"fauna_stock_stream",   CommandOps.Route.SIM, ["herd_id"]],
]

const SEVERE_WEATHERS: Array[String] = [
	"blizzard",
	"storm",
	"heatwave",
	"sandstorm",
]

const SURFACE_LIVESTOCK_AND_UNGULATES: Array[String] = [
	"red_stag",
	"woolly_sheep",
	"wild_boar",
	"desert_gazelle",
	"mountain_goat",
]

## Canonical species ecological & harvest profiles (100% pure integer parameters).
const SPECIES_CATALOG := {
	"red_stag": {
		"id": "red_stag",
		"display_name": "Red Stag",
		"voxel_model": "red_stag",
		"role": "prey",
		"activity": "diurnal",
		"base_capacity": 16,
		"floor_pct": 30,
		"regen_daily_bps": 1400,
		"flight_dist_m": 180,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "venison",
		"harvest_meat_qty": 3,
		"harvest_material_id": "hide.raw",
		"harvest_material_label": "stag_hide",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 2,
		"bounty_cp": 0,
		"sheltered_zone": "sheltered_woodland",
		"open_zone": "open_meadow",
	},
	"timber_wolf": {
		"id": "timber_wolf",
		"display_name": "Timber Wolf",
		"voxel_model": "timber_wolf",
		"role": "predator",
		"activity": "nocturnal",
		"base_capacity": 10,
		"floor_pct": 20,
		"regen_daily_bps": 900,
		"flight_dist_m": 120,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "lean_haunch",
		"harvest_meat_qty": 1,
		"harvest_material_id": "fur.pelt",
		"harvest_material_label": "wolf_pelt",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 2,
		"bounty_cp": WOLF_BOUNTY_PER_PELT_CP,
		"sheltered_zone": "rocky_den",
		"open_zone": "upland_ridge",
	},
	"woolly_sheep": {
		"id": "woolly_sheep",
		"display_name": "Woolly Sheep",
		"voxel_model": "woolly_sheep",
		"role": "livestock",
		"activity": "diurnal",
		"base_capacity": 20,
		"floor_pct": 35,
		"regen_daily_bps": 1600,
		"flight_dist_m": 110,
		"harvest_meat_id": "meat.domestic",
		"harvest_meat_label": "mutton",
		"harvest_meat_qty": 2,
		"harvest_material_id": "fibre.wool",
		"harvest_material_label": "fleece_wool",
		"harvest_material_qty": 2,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "sheltered_valley",
		"open_zone": "open_pasture",
	},
	"wild_boar": {
		"id": "wild_boar",
		"display_name": "Wild Boar",
		"voxel_model": "wild_boar",
		"role": "prey",
		"activity": "crepuscular",
		"base_capacity": 14,
		"floor_pct": 30,
		"regen_daily_bps": 1500,
		"flight_dist_m": 130,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "boar_haunch",
		"harvest_meat_qty": 4,
		"harvest_material_id": "hide.raw",
		"harvest_material_label": "boar_hide",
		"harvest_material_qty": 2,
		"harvest_fat_qty": 2,
		"harvest_bone_qty": 2,
		"bounty_cp": 0,
		"sheltered_zone": "sheltered_thicket",
		"open_zone": "forest_glade",
	},
	"river_trout_shoal": {
		"id": "river_trout_shoal",
		"display_name": "River Trout Shoal",
		"voxel_model": "river_trout_shoal",
		"role": "aquatic",
		"activity": "all_day",
		"base_capacity": 24,
		"floor_pct": 25,
		"regen_daily_bps": 1800,
		"flight_dist_m": 60,
		"harvest_meat_id": "fish.lean",
		"harvest_meat_label": "river_trout",
		"harvest_meat_qty": 3,
		"harvest_material_id": "",
		"harvest_material_label": "",
		"harvest_material_qty": 0,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "deep_eddy",
		"open_zone": "riffle_stream",
	},
	"marsh_heron": {
		"id": "marsh_heron",
		"display_name": "Marsh Heron",
		"voxel_model": "marsh_heron",
		"role": "avian",
		"activity": "diurnal",
		"base_capacity": 12,
		"floor_pct": 30,
		"regen_daily_bps": 1200,
		"flight_dist_m": 240,
		"harvest_meat_id": "meat.fowl",
		"harvest_meat_label": "marsh_fowl",
		"harvest_meat_qty": 2,
		"harvest_material_id": "mon.bone",
		"harvest_material_label": "heron_plumes",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 0,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "sheltered_reedbed",
		"open_zone": "marsh_shallows",
	},
	"desert_fox": {
		"id": "desert_fox",
		"display_name": "Desert Fennec Fox",
		"voxel_model": "timber_wolf",
		"role": "predator",
		"activity": "nocturnal",
		"base_capacity": 8,
		"floor_pct": 25,
		"regen_daily_bps": 950,
		"flight_dist_m": 160,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "desert_meat",
		"harvest_meat_qty": 1,
		"harvest_material_id": "fur.pelt",
		"harvest_material_label": "fox_pelt",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 0,
		"harvest_bone_qty": 1,
		"bounty_cp": 20,
		"sheltered_zone": "dune_burrow",
		"open_zone": "dune_ridge",
	},
	"desert_gazelle": {
		"id": "desert_gazelle",
		"display_name": "Sand Gazelle",
		"voxel_model": "red_stag",
		"role": "prey",
		"activity": "crepuscular",
		"base_capacity": 14,
		"floor_pct": 30,
		"regen_daily_bps": 1250,
		"flight_dist_m": 220,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "gazelle_venison",
		"harvest_meat_qty": 2,
		"harvest_material_id": "hide.raw",
		"harvest_material_label": "gazelle_hide",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "oasis_shade",
		"open_zone": "open_dunes",
	},
	"desert_vulture": {
		"id": "desert_vulture",
		"display_name": "Canyon Vulture",
		"voxel_model": "marsh_heron",
		"role": "avian",
		"activity": "diurnal",
		"base_capacity": 10,
		"floor_pct": 25,
		"regen_daily_bps": 1000,
		"flight_dist_m": 280,
		"harvest_meat_id": "meat.fowl",
		"harvest_meat_label": "carrion_fowl",
		"harvest_meat_qty": 1,
		"harvest_material_id": "mon.bone",
		"harvest_material_label": "vulture_quills",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 0,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "canyon_ledge",
		"open_zone": "thermal_spire",
	},
	"mountain_goat": {
		"id": "mountain_goat",
		"display_name": "Crag Ibex",
		"voxel_model": "woolly_sheep",
		"role": "prey",
		"activity": "diurnal",
		"base_capacity": 12,
		"floor_pct": 30,
		"regen_daily_bps": 1200,
		"flight_dist_m": 150,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "crag_venison",
		"harvest_meat_qty": 2,
		"harvest_material_id": "hide.raw",
		"harvest_material_label": "goat_hide",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 2,
		"bounty_cp": 0,
		"sheltered_zone": "sheltered_crag",
		"open_zone": "high_ridge",
	},
	"arctic_fox": {
		"id": "arctic_fox",
		"display_name": "Arctic Snow Fox",
		"voxel_model": "timber_wolf",
		"role": "predator",
		"activity": "crepuscular",
		"base_capacity": 8,
		"floor_pct": 25,
		"regen_daily_bps": 900,
		"flight_dist_m": 160,
		"harvest_meat_id": "meat.game",
		"harvest_meat_label": "arctic_haunch",
		"harvest_meat_qty": 1,
		"harvest_material_id": "fur.pelt",
		"harvest_material_label": "snow_pelt",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 1,
		"bounty_cp": 25,
		"sheltered_zone": "snow_burrow",
		"open_zone": "ice_shelf",
	},
	"carrion_crow": {
		"id": "carrion_crow",
		"display_name": "Blight Raven",
		"voxel_model": "marsh_heron",
		"role": "avian",
		"activity": "diurnal",
		"base_capacity": 14,
		"floor_pct": 25,
		"regen_daily_bps": 1150,
		"flight_dist_m": 250,
		"harvest_meat_id": "meat.fowl",
		"harvest_meat_label": "dark_fowl",
		"harvest_meat_qty": 1,
		"harvest_material_id": "mon.bone",
		"harvest_material_label": "raven_feathers",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 0,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "dead_roost",
		"open_zone": "ash_field",
	},
	"blind_cave_fish": {
		"id": "blind_cave_fish",
		"display_name": "Blind Cave Fish",
		"voxel_model": "river_trout_shoal",
		"role": "cave_fauna",
		"activity": "all_day",
		"base_capacity": 20,
		"floor_pct": 25,
		"regen_daily_bps": 1400,
		"flight_dist_m": 50,
		"harvest_meat_id": "fish.lean",
		"harvest_meat_label": "blind_fish",
		"harvest_meat_qty": 2,
		"harvest_material_id": "",
		"harvest_material_label": "",
		"harvest_material_qty": 0,
		"harvest_fat_qty": 1,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "deep_cistern",
		"open_zone": "underground_pool",
	},
	"cave_bat": {
		"id": "cave_bat",
		"display_name": "Cavern Fruit & Insect Bat",
		"voxel_model": "marsh_heron",
		"role": "cave_fauna",
		"activity": "nocturnal",
		"base_capacity": 22,
		"floor_pct": 20,
		"regen_daily_bps": 1600,
		"flight_dist_m": 100,
		"harvest_meat_id": "meat.fowl",
		"harvest_meat_label": "cave_wing",
		"harvest_meat_qty": 1,
		"harvest_material_id": "mon.bone",
		"harvest_material_label": "bat_wing",
		"harvest_material_qty": 1,
		"harvest_fat_qty": 0,
		"harvest_bone_qty": 1,
		"bounty_cp": 0,
		"sheltered_zone": "stalactite_vault",
		"open_zone": "cavern_gallery",
	},
}

## Explicit 37-biome habitat species mapping (augmented with canonical `data/biomes/*.json` metadata).
## Guarantees every single canonical biome has authentic ecological populations & zero surface livestock in `underdeep`!
const BIOME_SPECIES_MAP := {
	"temperate_meadow": [
		["red_stag", 3200], ["woolly_sheep", 3000], ["wild_boar", 1800], ["river_trout_shoal", 1200], ["timber_wolf", 800],
	],
	"mixed_forest": [
		["red_stag", 3400], ["wild_boar", 3000], ["timber_wolf", 2200], ["river_trout_shoal", 1400],
	],
	"pine_upland": [
		["timber_wolf", 3200], ["red_stag", 3600], ["wild_boar", 1600], ["river_trout_shoal", 1600],
	],
	"lakeland": [
		["river_trout_shoal", 3800], ["marsh_heron", 3600], ["red_stag", 2600],
	],
	"deepwood": [
		["red_stag", 3500], ["wild_boar", 3500], ["timber_wolf", 3000],
	],
	"birch_hills": [
		["red_stag", 3800], ["wild_boar", 2800], ["timber_wolf", 2000], ["woolly_sheep", 1400],
	],
	"blossom_vale": [
		["red_stag", 3600], ["woolly_sheep", 3400], ["river_trout_shoal", 3000],
	],
	"witchwood": [
		["wild_boar", 4200], ["timber_wolf", 3400], ["marsh_heron", 2400],
	],
	"fen": [
		["marsh_heron", 4200], ["river_trout_shoal", 3800], ["wild_boar", 2000],
	],
	"salt_marsh": [
		["marsh_heron", 5200], ["river_trout_shoal", 4800],
	],
	"chalk_downs": [
		["woolly_sheep", 4600], ["red_stag", 3400], ["timber_wolf", 2000],
	],
	"highland_moor": [
		["red_stag", 3800], ["woolly_sheep", 3400], ["timber_wolf", 2800],
	],
	"alpine": [
		["mountain_goat", 4400], ["red_stag", 2800], ["timber_wolf", 2800],
	],
	"glacier": [
		["arctic_fox", 5400], ["river_trout_shoal", 4600],
	],
	"taiga": [
		["timber_wolf", 3400], ["red_stag", 3800], ["wild_boar", 1400], ["river_trout_shoal", 1400],
	],
	"tundra": [
		["red_stag", 4400], ["timber_wolf", 3000], ["arctic_fox", 2600],
	],
	"redrock_canyon": [
		["desert_fox", 3400], ["desert_gazelle", 3400], ["desert_vulture", 3200],
	],
	"badlands": [
		["desert_gazelle", 3400], ["desert_fox", 3000], ["desert_vulture", 3600],
	],
	"steppe": [
		["desert_gazelle", 3800], ["timber_wolf", 3200], ["woolly_sheep", 3000],
	],
	"savanna": [
		["desert_gazelle", 4600], ["desert_fox", 2400], ["desert_vulture", 3000],
	],
	"desert_dunes": [
		["desert_fox", 3600], ["desert_gazelle", 3400], ["desert_vulture", 3000],
	],
	"oasis": [
		["desert_gazelle", 3400], ["desert_fox", 2000], ["marsh_heron", 2400], ["river_trout_shoal", 2200],
	],
	"ashlands": [
		["mountain_goat", 5200], ["desert_vulture", 4800],
	],
	"obsidian_fields": [
		["carrion_crow", 5800], ["cave_bat", 4200],
	],
	"fungal_forest": [
		["red_stag", 4800], ["cave_bat", 5200],
	],
	"crystal_barrens": [
		["carrion_crow", 5400], ["desert_vulture", 4600],
	],
	"blighted_land": [
		["carrion_crow", 5500], ["timber_wolf", 4500],
	],
	"necropolis_plain": [
		["carrion_crow", 6000], ["timber_wolf", 4000],
	],
	"warscar": [
		["timber_wolf", 4400], ["carrion_crow", 3200], ["desert_vulture", 2400],
	],
	"coastal_cliffs": [
		["mountain_goat", 3600], ["marsh_heron", 3400], ["river_trout_shoal", 3000],
	],
	"archipelago": [
		["mountain_goat", 2800], ["marsh_heron", 3600], ["river_trout_shoal", 3600],
	],
	"mangrove": [
		["marsh_heron", 4000], ["river_trout_shoal", 3800], ["wild_boar", 2200],
	],
	"jungle": [
		["wild_boar", 4200], ["marsh_heron", 3200], ["river_trout_shoal", 2600],
	],
	"river_delta": [
		["marsh_heron", 4200], ["river_trout_shoal", 4000], ["wild_boar", 1800],
	],
	"skyshard_reach": [
		["desert_vulture", 5500], ["carrion_crow", 4500],
	],
	"karst": [
		["mountain_goat", 4200], ["cave_bat", 3400], ["marsh_heron", 2400],
	],
	"underdeep": [
		["blind_cave_fish", 5200], ["cave_bat", 4800],
	],
}

# ---- Authoritative Pure Fixed-Point Integer Simulation State ----
var world_seed: int = 1
var ecology_epoch_id: int = 0
var current_tick: int = 480          # 08:00 dawn/morning
var day: int = 0
var hour: int = 8
var minute: int = 0
var day_phase: String = "day"        # dawn (5..7), day (8..17), dusk (18..20), night (21..4)

var weather_state: String = "clear"
var weather_severity_bps: int = 0
var weather_temp_dc: int = 150

var next_herd_seq: int = 1
var next_bounty_seq: int = 1
var next_event_seq: int = 1

var herds: Dictionary = {}           # int herd_id -> Dictionary
var active_bounties: Dictionary = {} # int herd_id -> Dictionary
var slots: Dictionary = {}           # int player_slot -> Dictionary
var ecology_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var _biome_catalog: Dictionary = {}  # biome_id -> parsed habitat profile
var _biome_order: Array[String] = []
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = 480, auto_load: bool = true) -> void:
	world_seed = p_world_seed
	ecology_epoch_id = _derive_epoch_id(p_world_seed)
	current_tick = maxi(0, p_tick)
	_sync_clock()
	ensure_commands_registered()
	if auto_load:
		load_all_biomes()


static func ensure_commands_registered() -> void:
	var _qt := ValleyLife.QB()
	ensure_commands_registered_q103()
	ValleyLife.QE("fauna_ecology_sim.ensure_commands_registered", _qt)


static func ensure_commands_registered_q103() -> void:
	for row: Array in FAUNA_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _derive_epoch_id_q103(p_seed)
	ValleyLife.QE("fauna_ecology_sim._derive_epoch_id", _qt)
	return _qr


static func _derive_epoch_id_q103(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_GEN_ANIMAL_TRAITS, 1, 0)
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


static func is_valid_slot(slot: Variant) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_valid_slot_q103(slot)
	ValleyLife.QE("fauna_ecology_sim.is_valid_slot", _qt)
	return _qr


static func is_valid_slot_q103(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = _sorted_int_keys_q103(d)
	ValleyLife.QE("fauna_ecology_sim._sorted_int_keys", _qt)
	return _qr


static func _sorted_int_keys_q103(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _sorted_str_keys_q103(d)
	ValleyLife.QE("fauna_ecology_sim._sorted_str_keys", _qt)
	return _qr


static func _sorted_str_keys_q103(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func _isqrt(n: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _isqrt_q103(n)
	ValleyLife.QE("fauna_ecology_sim._isqrt", _qt)
	return _qr


static func _isqrt_q103(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


static func _dist_m(ax: int, az: int, bx: int, bz: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _dist_m_q103(ax, az, bx, bz)
	ValleyLife.QE("fauna_ecology_sim._dist_m", _qt)
	return _qr


static func _dist_m_q103(ax: int, az: int, bx: int, bz: int) -> int:
	var dx := ax - bx
	var dz := az - bz
	return _isqrt(dx * dx + dz * dz)


static func phase_for_hour(h: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = phase_for_hour_q103(h)
	ValleyLife.QE("fauna_ecology_sim.phase_for_hour", _qt)
	return _qr


static func phase_for_hour_q103(h: int) -> String:
	var hr := posmod(h, 24)
	if hr >= 5 and hr <= 7:
		return "dawn"
	if hr >= 8 and hr <= 17:
		return "day"
	if hr >= 18 and hr <= 20:
		return "dusk"
	return "night"


@warning_ignore("integer_division")
func _sync_clock() -> void:
	var _qt := ValleyLife.QB()
	_sync_clock_q103()
	ValleyLife.QE("fauna_ecology_sim._sync_clock", _qt)


func _sync_clock_q103() -> void:
	day = current_tick / TICKS_PER_DAY
	var mod_d := posmod(current_tick, TICKS_PER_DAY)
	hour = mod_d / TICKS_PER_HOUR
	minute = posmod(mod_d, TICKS_PER_HOUR)
	day_phase = phase_for_hour(hour)


func attach_notice_feed(feed: NoticeFeed) -> void:
	var _qt := ValleyLife.QB()
	attach_notice_feed_q103(feed)
	ValleyLife.QE("fauna_ecology_sim.attach_notice_feed", _qt)


func attach_notice_feed_q103(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# CANONICAL 37-BIOME HABITAT SPECIES TABLE (DataRoot + data/biomes/*.json)
# ==============================================================================

func load_all_biomes() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_all_biomes_q103()
	ValleyLife.QE("fauna_ecology_sim.load_all_biomes", _qt)
	return _qr


func load_all_biomes_q103() -> Dictionary:
	_biome_catalog.clear()
	_biome_order.clear()
	var idx_raw: Variant = DataRoot.load_json("biomes/_index.json")
	if not (idx_raw is Dictionary):
		return {"ok": false, "error": "missing_biome_index", "count": 0}
	var entries: Variant = (idx_raw as Dictionary).get("biomes", [])
	if not (entries is Array):
		return {"ok": false, "error": "invalid_biome_index", "count": 0}

	for item_v: Variant in (entries as Array):
		if not (item_v is Dictionary):
			continue
		var entry: Dictionary = item_v
		var bid := String(entry.get("id", "")).strip_edges().to_lower()
		if bid == "":
			continue
		var raw_b: Variant = DataRoot.load_json("biomes/%s.json" % bid)
		var bdict: Dictionary = raw_b if (raw_b is Dictionary) else {}
		var prof := _parse_biome_habitat(bid, entry, bdict)
		_biome_catalog[bid] = prof
		_biome_order.append(bid)

	return {"ok": true, "count": _biome_order.size(), "biomes": _biome_order.duplicate()}


func biome_ids() -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = biome_ids_q103()
	ValleyLife.QE("fauna_ecology_sim.biome_ids", _qt)
	return _qr


func biome_ids_q103() -> Array[String]:
	return _biome_order.duplicate()


func has_biome(bid: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_biome_q103(bid)
	ValleyLife.QE("fauna_ecology_sim.has_biome", _qt)
	return _qr


func has_biome_q103(bid: String) -> bool:
	return _biome_catalog.has(bid.strip_edges().to_lower())


func get_biome_species_table(bid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_biome_species_table_q103(bid)
	ValleyLife.QE("fauna_ecology_sim.get_biome_species_table", _qt)
	return _qr


func get_biome_species_table_q103(bid: String) -> Dictionary:
	var key := bid.strip_edges().to_lower()
	if _biome_catalog.has(key):
		return (_biome_catalog[key] as Dictionary).duplicate(true)
	if _biome_catalog.has("temperate_meadow"):
		return (_biome_catalog["temperate_meadow"] as Dictionary).duplicate(true)
	return _parse_biome_habitat(key if key != "" else "temperate_meadow", {}, {})


func get_all_37_biome_tables() -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = get_all_37_biome_tables_q103()
	ValleyLife.QE("fauna_ecology_sim.get_all_37_biome_tables", _qt)
	return _qr


func get_all_37_biome_tables_q103() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bid: String in _biome_order:
		out.append(get_biome_species_table(bid))
	return out


static func _parse_biome_habitat(bid: String, idx_entry: Dictionary, raw: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _parse_biome_habitat_q103(bid, idx_entry, raw)
	ValleyLife.QE("fauna_ecology_sim._parse_biome_habitat", _qt)
	return _qr


static func _parse_biome_habitat_q103(bid: String, idx_entry: Dictionary, raw: Dictionary) -> Dictionary:
	var family := String(raw.get("family", idx_entry.get("family", "temperate"))).strip_edges().to_lower()
	var layer := String(idx_entry.get("layer", "underground" if family == "subterranean" else "surface")).strip_edges().to_lower()
	var display_name := String(raw.get("name", idx_entry.get("name", bid.capitalize())))
	var is_subterranean := (layer == "underground" or family == "subterranean" or bid == "underdeep")

	var raw_fauna: Dictionary = raw.get("fauna", {}) if raw.get("fauna") is Dictionary else {}
	var raw_game: Array[String] = []
	for g_v: Variant in (raw_fauna.get("game", []) as Array):
		raw_game.append(String(g_v))
	var raw_birds: Array[String] = []
	for b_v: Variant in (raw_fauna.get("birds", []) as Array):
		raw_birds.append(String(b_v))
	var raw_critters: Array[String] = []
	for c_v: Variant in (raw_fauna.get("critters", []) as Array):
		raw_critters.append(String(c_v))

	var rows: Array = BIOME_SPECIES_MAP.get(bid, [])
	if rows.is_empty():
		if is_subterranean:
			rows = [["blind_cave_fish", 5200], ["cave_bat", 4800]]
		elif family == "wetland" or family == "coastal":
			rows = [["marsh_heron", 5000], ["river_trout_shoal", 5000]]
		elif family in ["arid", "hot"]:
			rows = [["desert_fox", 3500], ["desert_gazelle", 3500], ["desert_vulture", 3000]]
		else:
			rows = [["red_stag", 4000], ["wild_boar", 3500], ["timber_wolf", 2500]]

	var species_entries: Array[Dictionary] = []
	var species_ids: Array[String] = []
	var has_predator := false
	var has_prey := false
	var has_aquatic := false
	var has_surface_livestock := false

	for r_v: Variant in rows:
		var r: Array = r_v
		var sid := String(r[0])
		var aff_bps := int(r[1])
		# Hard ecological safety invariant: subterranean biomes NEVER receive surface livestock/ungulates!
		if is_subterranean and (sid in SURFACE_LIVESTOCK_AND_UNGULATES):
			continue
		if not SPECIES_CATALOG.has(sid):
			continue
		var sp: Dictionary = SPECIES_CATALOG[sid]
		var role := String(sp["role"])
		if role == "predator":
			has_predator = true
		if role == "prey" or role == "livestock":
			has_prey = true
		if role == "aquatic" or sid == "blind_cave_fish":
			has_aquatic = true
		if sid in SURFACE_LIVESTOCK_AND_UNGULATES:
			has_surface_livestock = true

		species_ids.append(sid)
		species_entries.append({
			"species_id": sid,
			"display_name": String(sp["display_name"]),
			"voxel_model": String(sp["voxel_model"]),
			"role": role,
			"activity": String(sp["activity"]),
			"affinity_bps": aff_bps,
			"carrying_capacity": int(sp["base_capacity"]),
			"harvest_meat_id": String(sp["harvest_meat_id"]),
			"harvest_material_id": String(sp["harvest_material_id"]),
		})

	var water_raw: Dictionary = raw.get("water", {}) if raw.get("water") is Dictionary else {}
	var freezes_in_winter := bool(water_raw.get("freezes_in_winter", false))

	return {
		"biome_id": bid,
		"biome_name": display_name,
		"family": family,
		"layer": layer,
		"is_subterranean": is_subterranean,
		"freezes_in_winter": freezes_in_winter,
		"species_ids": species_ids,
		"species": species_entries,
		"species_count": species_entries.size(),
		"has_predator": has_predator,
		"has_prey": has_prey,
		"has_aquatic": has_aquatic,
		"has_surface_livestock": has_surface_livestock,
		"raw_game": raw_game,
		"raw_birds": raw_birds,
		"raw_critters": raw_critters,
	}


# ==============================================================================
# PLAYER SLOT LIFECYCLE (2+ PLAYERS STRICTLY ISOLATED)
# ==============================================================================

func join_slot(player_slot: int, person_id: int, display_name: String, start_coin_cp: int = 120) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = join_slot_q103(player_slot, person_id, display_name, start_coin_cp)
	ValleyLife.QE("fauna_ecology_sim.join_slot", _qt)
	return _qr


func join_slot_q103(player_slot: int, person_id: int, display_name: String, start_coin_cp: int = 120) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Ranger_%d" % player_slot
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"coin_cp": start_coin_cp,
		"tracked_herds": {},         # String(herd_id) -> {tick, species_id, accuracy_bonus_bps}
		"harvests_completed": 0,
		"total_meat_harvested": 0,
		"total_materials_harvested": 0,
		"predators_culled": 0,
		"bounty_earned_cp": 0,
		"streams_stocked": 0,
		"overhunt_warnings": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_slot_active_q103(player_slot)
	ValleyLife.QE("fauna_ecology_sim.is_slot_active", _qt)
	return _qr


func is_slot_active_q103(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_slot_state_q103(player_slot)
	ValleyLife.QE("fauna_ecology_sim.get_slot_state", _qt)
	return _qr


func get_slot_state_q103(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


# ==============================================================================
# HERD / PACK / SHOAL SPAWNER
# ==============================================================================

func _alloc_herd_id(biome_id: String, species_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _alloc_herd_id_q103(biome_id, species_id)
	ValleyLife.QE("fauna_ecology_sim._alloc_herd_id", _qt)
	return _qr


func _alloc_herd_id_q103(biome_id: String, species_id: String) -> int:
	var seq := next_herd_seq
	next_herd_seq += 1
	var h := RealmRng.hash_string("%s:%s" % [biome_id, species_id])
	var mix := RealmRng.draw_u64(world_seed, h, RealmRng.STREAM_GEN_ANIMAL_TRAITS, seq, current_tick)
	# Positive 64-bit integer with bit 59 set (> 2^53) to exercise lossless $i64!
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_bounty_id(herd_id: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _alloc_bounty_id_q103(herd_id)
	ValleyLife.QE("fauna_ecology_sim._alloc_bounty_id", _qt)
	return _qr


func _alloc_bounty_id_q103(herd_id: int) -> int:
	var seq := next_bounty_seq
	next_bounty_seq += 1
	var mix := RealmRng.draw_u64(world_seed, herd_id, RealmRng.STREAM_MON_RAID, seq, current_tick)
	return (1 << 57) | (mix & 0x01FFFFFFFFFFFFFF)


func _alloc_event_id(salt: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _alloc_event_id_q103(salt)
	ValleyLife.QE("fauna_ecology_sim._alloc_event_id", _qt)
	return _qr


func _alloc_event_id_q103(salt: int) -> int:
	var seq := next_event_seq
	next_event_seq += 1
	var mix := RealmRng.draw_u64(world_seed, salt, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return (1 << 56) | (mix & 0x00FFFFFFFFFFFFFF)


@warning_ignore("integer_division")
func spawn_herd(
	species_id: String,
	biome_id: String,
	population: int = -1,
	pos_x_m: int = 0,
	pos_z_m: int = 0,
	exposure: String = "exposed",
	settlement_id: int = 1,
	settlement_dist_m: int = 600
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = spawn_herd_q103(species_id, biome_id, population, pos_x_m, pos_z_m, exposure, settlement_id, settlement_dist_m)
	ValleyLife.QE("fauna_ecology_sim.spawn_herd", _qt)
	return _qr


func spawn_herd_q103(
	species_id: String,
	biome_id: String,
	population: int = -1,
	pos_x_m: int = 0,
	pos_z_m: int = 0,
	exposure: String = "exposed",
	settlement_id: int = 1,
	settlement_dist_m: int = 600
) -> Dictionary:
	var sid := species_id.strip_edges().to_lower()
	if not SPECIES_CATALOG.has(sid):
		return {"ok": false, "error": "unknown_species:%s" % species_id}
	var bprof := get_biome_species_table(biome_id)
	var bid := String(bprof["biome_id"])
	if bool(bprof["is_subterranean"]) and (sid in SURFACE_LIVESTOCK_AND_UNGULATES):
		return {"ok": false, "error": "subterranean_forbids_surface_livestock:%s" % sid}

	var sp: Dictionary = SPECIES_CATALOG[sid]
	var cap := int(sp["base_capacity"])
	var floor_pop := maxi(3, (cap * int(sp["floor_pct"]) + 99) / 100)
	var init_pop := clampi(population, 1, cap) if population > 0 else maxi(floor_pop + 2, (cap * 70) / 100)
	var hid := _alloc_herd_id(bid, sid)
	var clean_exp := "sheltered" if (exposure == "sheltered" or bool(bprof["is_subterranean"])) else "exposed"
	var init_zone := String(sp["sheltered_zone"]) if clean_exp == "sheltered" else String(sp["open_zone"])
	var init_beh := _default_behavior_for(String(sp["role"]), String(sp["activity"]), day_phase, clean_exp == "sheltered")

	var rec := {
		"herd_id": hid,
		"species_id": sid,
		"display_name": String(sp["display_name"]),
		"voxel_model": String(sp["voxel_model"]),
		"role": String(sp["role"]),
		"activity": String(sp["activity"]),
		"biome_id": bid,
		"population": init_pop,
		"carrying_capacity": cap,
		"sustainable_floor": floor_pop,
		"regen_accum_bps": 0,
		"stock_boost_bps": 0,
		"overhunted": init_pop <= floor_pop,
		"depleted": init_pop <= 1,
		"pos_x_m": pos_x_m,
		"pos_z_m": pos_z_m,
		"home_x_m": pos_x_m,
		"home_z_m": pos_z_m,
		"exposure": clean_exp,
		"sheltered": clean_exp == "sheltered",
		"habitat_zone": init_zone,
		"open_zone": String(sp["open_zone"]),
		"sheltered_zone": String(sp["sheltered_zone"]),
		"behavior_state": init_beh,
		"alert_bps": 0,
		"hunger_bps": 2000 if String(sp["role"]) == "predator" else 0,
		"flight_count": 0,
		"predation_losses": 0,
		"predation_kills": 0,
		"settlement_id": settlement_id,
		"settlement_dist_m": maxi(0, settlement_dist_m),
		"raid_alerted": false,
		"last_tick": current_tick,
	}
	herds[hid] = rec
	return {"ok": true, "herd_id": hid, "herd": rec.duplicate(true)}


func spawn_biome_ecosystem(biome_id: String, settlement_id: int = 1, center_x_m: int = 0, center_z_m: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = spawn_biome_ecosystem_q103(biome_id, settlement_id, center_x_m, center_z_m)
	ValleyLife.QE("fauna_ecology_sim.spawn_biome_ecosystem", _qt)
	return _qr


func spawn_biome_ecosystem_q103(biome_id: String, settlement_id: int = 1, center_x_m: int = 0, center_z_m: int = 0) -> Dictionary:
	var bprof := get_biome_species_table(biome_id)
	var bid := String(bprof["biome_id"])
	var spawned_ids: Array[int] = []
	var sp_list: Array = bprof["species"]
	for i in sp_list.size():
		var row: Dictionary = sp_list[i]
		var sid := String(row["species_id"])
		var dx := (i - 1) * 90
		var dz := (posmod(i, 2) * 2 - 1) * 75
		var exp := "sheltered" if bool(bprof["is_subterranean"]) else "exposed"
		var sres := spawn_herd(sid, bid, -1, center_x_m + dx, center_z_m + dz, exp, settlement_id, 520 + i * 80)
		if bool(sres["ok"]):
			spawned_ids.append(int(sres["herd_id"]))
	return {"ok": true, "biome_id": bid, "herd_ids": spawned_ids, "count": spawned_ids.size()}


func get_herd(herd_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_herd_q103(herd_id)
	ValleyLife.QE("fauna_ecology_sim.get_herd", _qt)
	return _qr


func get_herd_q103(herd_id: int) -> Dictionary:
	if not herds.has(herd_id):
		return {}
	return (herds[herd_id] as Dictionary).duplicate(true)


func herd_ids() -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = herd_ids_q103()
	ValleyLife.QE("fauna_ecology_sim.herd_ids", _qt)
	return _qr


func herd_ids_q103() -> Array[int]:
	return _sorted_int_keys(herds)


# ==============================================================================
# WEATHER CLIMATE BRIDGE (WeatherClimateSim)
# ==============================================================================

func sync_weather_from_sim(weather_sim: WeatherClimateSim) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sync_weather_from_sim_q103(weather_sim)
	ValleyLife.QE("fauna_ecology_sim.sync_weather_from_sim", _qt)
	return _qr


func sync_weather_from_sim_q103(weather_sim: WeatherClimateSim) -> Dictionary:
	if weather_sim == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := weather_sim.get_snapshot()
	var w_st := String(snap.get("weather_state", "clear"))
	var sev := 0
	match w_st:
		"blizzard": sev = 9600
		"storm": sev = 9000
		"sandstorm": sev = 9200
		"heatwave": sev = 8600
		"rain", "snow": sev = 4500
		"fog": sev = 2500
		"overcast": sev = 1500
		_: sev = 0
	weather_temp_dc = int(snap.get("ambient_temp_dc", 150))
	return set_weather_state(w_st, sev)


func set_weather_state(new_state: String, severity_bps: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = set_weather_state_q103(new_state, severity_bps)
	ValleyLife.QE("fauna_ecology_sim.set_weather_state", _qt)
	return _qr


func set_weather_state_q103(new_state: String, severity_bps: int = -1) -> Dictionary:
	var clean := new_state.strip_edges().to_lower()
	weather_state = clean
	if severity_bps >= 0:
		weather_severity_bps = clampi(severity_bps, 0, BPS_SCALE)
	else:
		weather_severity_bps = 9200 if (clean in SEVERE_WEATHERS) else (4000 if clean in ["rain", "snow"] else 0)
	var moved := _apply_weather_migration()
	return {
		"ok": true,
		"weather_state": weather_state,
		"weather_severity_bps": weather_severity_bps,
		"herds_migrated": moved,
	}


func _is_severe_weather() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_severe_weather_q103()
	ValleyLife.QE("fauna_ecology_sim._is_severe_weather", _qt)
	return _qr


func _is_severe_weather_q103() -> bool:
	return (weather_state in SEVERE_WEATHERS) or weather_severity_bps >= 8000


func _apply_weather_migration() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _apply_weather_migration_q103()
	ValleyLife.QE("fauna_ecology_sim._apply_weather_migration", _qt)
	return _qr


func _apply_weather_migration_q103() -> int:
	var severe := _is_severe_weather()
	var moved := 0
	for hid: int in _sorted_int_keys(herds):
		var h: Dictionary = herds[hid]
		var role := String(h["role"])
		if role == "cave_fauna":
			continue # subterranean fauna insulated from surface storms!
		if severe:
			if String(h["exposure"]) == "exposed" and not bool(h["sheltered"]):
				h["sheltered"] = true
				h["habitat_zone"] = String(h["sheltered_zone"])
				h["behavior_state"] = "sheltering"
				# Migrate herd coordinates deterministically toward sheltered valley/woodland
				var shift_x := -140 if (posmod(hid, 2) == 0) else 140
				var shift_z := -120
				h["pos_x_m"] = int(h["home_x_m"]) + shift_x
				h["pos_z_m"] = int(h["home_z_m"]) + shift_z
				moved += 1
				_log_event("weather_shelter", hid, {
					"species_id": String(h["species_id"]),
					"weather_state": weather_state,
					"habitat_zone": String(h["habitat_zone"]),
				})
		else:
			if String(h["exposure"]) == "exposed" and bool(h["sheltered"]):
				h["sheltered"] = false
				h["habitat_zone"] = String(h["open_zone"])
				h["pos_x_m"] = int(h["home_x_m"])
				h["pos_z_m"] = int(h["home_z_m"])
				h["behavior_state"] = _default_behavior_for(role, String(h["activity"]), day_phase, false)
				moved += 1
				_log_event("weather_return", hid, {
					"species_id": String(h["species_id"]),
					"weather_state": weather_state,
					"habitat_zone": String(h["habitat_zone"]),
				})
	return moved


# ==============================================================================
# DIURNAL SCHEDULES, PREDATOR-PREY DYNAMICS & SETTLEMENT WOLF RAIDS
# ==============================================================================

static func _default_behavior_for(role: String, activity: String, phase: String, sheltered: bool) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _default_behavior_for_q103(role, activity, phase, sheltered)
	ValleyLife.QE("fauna_ecology_sim._default_behavior_for", _qt)
	return _qr


static func _default_behavior_for_q103(role: String, activity: String, phase: String, sheltered: bool) -> String:
	if sheltered:
		return "sheltering"
	if role == "predator":
		if phase == "dusk" or phase == "night":
			return "stalking"
		return "denning"
	if role == "aquatic" or role == "cave_fauna":
		return "spawning" if (phase == "dawn" or phase == "dusk") else "swimming"
	if activity == "crepuscular":
		if phase == "dawn" or phase == "dusk":
			return "foraging"
		if phase == "day":
			return "rooting"
		return "bedded"
	# Diurnal grazers & wading birds
	if phase == "dawn" or phase == "day":
		return "foraging"
	if phase == "dusk":
		return "wary"
	return "bedded"


func step_hours(hours: int = 1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = step_hours_q103(hours)
	ValleyLife.QE("fauna_ecology_sim.step_hours", _qt)
	return _qr


func step_hours_q103(hours: int = 1) -> Dictionary:
	return advance_ticks(maxi(0, hours) * TICKS_PER_HOUR)


func step_days(days: int = 1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = step_days_q103(days)
	ValleyLife.QE("fauna_ecology_sim.step_days", _qt)
	return _qr


func step_days_q103(days: int = 1) -> Dictionary:
	return advance_ticks(maxi(0, days) * TICKS_PER_DAY)


@warning_ignore("integer_division")
func advance_ticks(ticks: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = advance_ticks_q103(ticks)
	ValleyLife.QE("fauna_ecology_sim.advance_ticks", _qt)
	return _qr


func advance_ticks_q103(ticks: int) -> Dictionary:
	if ticks <= 0:
		return get_summary()
	var start_hour_idx := current_tick / TICKS_PER_HOUR
	current_tick += ticks
	var end_hour_idx := current_tick / TICKS_PER_HOUR
	var predation_events := 0
	var raid_warnings := 0
	var births := 0

	for hi in range(start_hour_idx + 1, end_hour_idx + 1):
		var h_day := (hi * TICKS_PER_HOUR) / TICKS_PER_DAY
		var h_of_day := posmod(hi, 24)
		var ph := phase_for_hour(h_of_day)
		day = h_day
		hour = h_of_day
		day_phase = ph

		# 1. Update diurnal schedules & cool down fleeing alerts
		_apply_weather_migration()
		var severe := _is_severe_weather()
		for hid: int in _sorted_int_keys(herds):
			var h: Dictionary = herds[hid]
			h["last_tick"] = hi * TICKS_PER_HOUR
			if int(h["alert_bps"]) > 0:
				h["alert_bps"] = maxi(0, int(h["alert_bps"]) - 1800)
			if String(h["role"]) == "predator":
				var h_gain := 650 if (ph == "dusk" or ph == "night") else 250
				h["hunger_bps"] = mini(BPS_SCALE, int(h["hunger_bps"]) + h_gain)
			if severe and String(h["exposure"]) == "exposed" and String(h["role"]) != "cave_fauna":
				h["sheltered"] = true
				h["habitat_zone"] = String(h["sheltered_zone"])
				h["behavior_state"] = "sheltering"
			elif int(h["alert_bps"]) >= 4500 and (String(h["role"]) == "prey" or String(h["role"]) == "livestock"):
				h["behavior_state"] = "fleeing"
			else:
				h["behavior_state"] = _default_behavior_for(String(h["role"]), String(h["activity"]), ph, bool(h["sheltered"]))

		# 2. Dusk & Night Predator-Prey Stalking & Herd Flight!
		if ph == "dusk" or ph == "night":
			predation_events += _step_predator_prey_hour(hi)

		# 3. Settlement Livestock-Raid Check for over-abundant wolf packs!
		if h_of_day == 20 or h_of_day == 2:
			raid_warnings += _check_settlement_wolf_raids(hi)

		# 4. Dawn Daily Ecological Regeneration (at 06:00 each day!)
		if h_of_day == 6:
			births += _step_daily_regeneration(h_day)

	_sync_clock()
	return {
		"ok": true,
		"current_tick": current_tick,
		"day": day,
		"hour": hour,
		"day_phase": day_phase,
		"predation_events": predation_events,
		"raid_warnings": raid_warnings,
		"births": births,
	}


@warning_ignore("integer_division")
func _step_predator_prey_hour(hour_idx: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _step_predator_prey_hour_q103(hour_idx)
	ValleyLife.QE("fauna_ecology_sim._step_predator_prey_hour", _qt)
	return _qr


func _step_predator_prey_hour_q103(hour_idx: int) -> int:
	var events := 0
	var all_ids := _sorted_int_keys(herds)
	for pid: int in all_ids:
		var pred: Dictionary = herds[pid]
		if String(pred["role"]) != "predator":
			continue
		var p_pop := int(pred["population"])
		if p_pop <= 0 or int(pred["hunger_bps"]) < 3200:
			continue
		if String(pred["behavior_state"]) == "sheltering":
			continue

		# Find nearest viable prey/livestock herd within stalking range (600m) in compatible biome/area
		var best_prey_id := 0
		var best_dist := 999999
		for qid: int in all_ids:
			if qid == pid:
				continue
			var prey: Dictionary = herds[qid]
			var qrole := String(prey["role"])
			if qrole != "prey" and qrole != "livestock":
				continue
			if int(prey["population"]) <= 1:
				continue
			if String(prey["biome_id"]) != String(pred["biome_id"]):
				continue
			var d := _dist_m(int(pred["pos_x_m"]), int(pred["pos_z_m"]), int(prey["pos_x_m"]), int(prey["pos_z_m"]))
			if d <= 600 and d < best_dist:
				best_dist = d
				best_prey_id = qid

		if best_prey_id == 0:
			continue

		var target: Dictionary = herds[best_prey_id]
		# Deterministic fixed-point hunt chance (higher with larger wolf pack & higher hunger)
		var base_chance_bps := 2400 + p_pop * 650 + (int(pred["hunger_bps"]) / 5)
		if bool(target["sheltered"]):
			base_chance_bps = (base_chance_bps * 55) / 100
		if int(target["alert_bps"]) >= 4500:
			base_chance_bps = (base_chance_bps * 65) / 100
		base_chance_bps = clampi(base_chance_bps, 500, 9200)

		var roll_bps := RealmRng.draw_int_range(world_seed, pid ^ best_prey_id, RealmRng.STREAM_MON_HUNT, hour_idx, 0, 0, BPS_SCALE - 1)
		if roll_bps < base_chance_bps:
			var kills := 2 if (p_pop >= 7 and int(target["population"]) >= 5) else 1
			target["population"] = maxi(1, int(target["population"]) - kills)
			target["predation_losses"] = int(target["predation_losses"]) + kills
			target["alert_bps"] = 8500
			target["behavior_state"] = "fleeing"
			target["flight_count"] = int(target["flight_count"]) + 1
			target["overhunted"] = int(target["population"]) <= int(target["sustainable_floor"])
			target["depleted"] = int(target["population"]) <= 1

			# Trigger physical herd flight away from predator pack!
			var sp_t: Dictionary = SPECIES_CATALOG[String(target["species_id"])]
			var fdist := int(sp_t["flight_dist_m"])
			var dir_x := 1 if int(target["pos_x_m"]) >= int(pred["pos_x_m"]) else -1
			var dir_z := 1 if int(target["pos_z_m"]) >= int(pred["pos_z_m"]) else -1
			target["pos_x_m"] = int(target["pos_x_m"]) + dir_x * fdist
			target["pos_z_m"] = int(target["pos_z_m"]) + dir_z * (fdist / 2)

			pred["hunger_bps"] = maxi(0, int(pred["hunger_bps"]) - 4200)
			pred["predation_kills"] = int(pred["predation_kills"]) + kills
			events += 1
			_log_event("predator_hunt", pid, {
				"predator_species": String(pred["species_id"]),
				"prey_herd_id": best_prey_id,
				"prey_species": String(target["species_id"]),
				"kills": kills,
				"prey_pop_after": int(target["population"]),
			})
	return events


func _check_settlement_wolf_raids(hour_idx: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _check_settlement_wolf_raids_q103(hour_idx)
	ValleyLife.QE("fauna_ecology_sim._check_settlement_wolf_raids", _qt)
	return _qr


func _check_settlement_wolf_raids_q103(hour_idx: int) -> int:
	var warnings := 0
	for hid: int in _sorted_int_keys(herds):
		var h: Dictionary = herds[hid]
		if String(h["role"]) != "predator":
			continue
		var pop := int(h["population"])
		var dist_m := int(h["settlement_dist_m"])
		if pop >= WOLF_RAID_POP_THRESHOLD and dist_m <= WOLF_RAID_DIST_M:
			if not active_bounties.has(hid):
				var bid := _alloc_bounty_id(hid)
				var setl_id := int(h["settlement_id"])
				var per_wolf := WOLF_BOUNTY_PER_PELT_CP
				var total_pool := pop * per_wolf + WOLF_PACK_CLEAR_BONUS_CP
				active_bounties[hid] = {
					"bounty_id": bid,
					"herd_id": hid,
					"species_id": String(h["species_id"]),
					"biome_id": String(h["biome_id"]),
					"settlement_id": setl_id,
					"reward_per_cull_cp": per_wolf,
					"clear_bonus_cp": WOLF_PACK_CLEAR_BONUS_CP,
					"estimated_pool_cp": total_pool,
					"posted_tick": current_tick,
					"active": true,
				}
				h["raid_alerted"] = true
				warnings += 1
				var msg := "Wolf pack (%d strong, %d m away) raiding village livestock! %d cp/pelt culling bounty posted." % [
					pop, dist_m, per_wolf]
				_surface_notice_all_slots("event.MonsterRaid", setl_id, 0.90, msg, false)
				_surface_notice_all_slots("event.BountyPosted", setl_id, 0.85,
					"Predator Cull Bounty: %d cp per %s pelt (+%d cp pack-clear bonus)." % [
						per_wolf, String(h["display_name"]), WOLF_PACK_CLEAR_BONUS_CP], false)
				_log_event("wolf_raid_warning", hid, {
					"bounty_id": bid,
					"settlement_id": setl_id,
					"pack_size": pop,
					"hour_idx": hour_idx,
				})
	return warnings


@warning_ignore("integer_division")
func _step_daily_regeneration(day_idx: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _step_daily_regeneration_q103(day_idx)
	ValleyLife.QE("fauna_ecology_sim._step_daily_regeneration", _qt)
	return _qr


func _step_daily_regeneration_q103(day_idx: int) -> int:
	var total_births := 0
	var all_ids := _sorted_int_keys(herds)

	# Compute predator pressure per biome
	var pred_by_biome := {}
	for hid: int in all_ids:
		var h: Dictionary = herds[hid]
		if String(h["role"]) == "predator":
			var b := String(h["biome_id"])
			pred_by_biome[b] = int(pred_by_biome.get(b, 0)) + int(h["population"])

	for hid: int in all_ids:
		var h: Dictionary = herds[hid]
		var pop := int(h["population"])
		var cap := int(h["carrying_capacity"])
		var flr := int(h["sustainable_floor"])
		if pop >= cap:
			h["overhunted"] = false
			h["depleted"] = false
			continue

		var sp: Dictionary = SPECIES_CATALOG[String(h["species_id"])]
		var base_bps := int(sp["regen_daily_bps"]) + int(h["stock_boost_bps"])
		# Over-hunting below sustainable floor severely slows regeneration (25% rate)!
		if pop <= flr:
			base_bps = (base_bps * 25) / 100
		# Predator pressure suppresses prey recovery; culling predators boosts recovery!
		var role := String(h["role"])
		if role == "prey" or role == "livestock":
			var p_cnt := int(pred_by_biome.get(String(h["biome_id"]), 0))
			if p_cnt >= 6:
				base_bps = (base_bps * 45) / 100
			elif p_cnt <= 2:
				base_bps = (base_bps * 135) / 100
		# Severe weather stresses daily reproduction
		if _is_severe_weather() and role != "cave_fauna":
			base_bps = (base_bps * 60) / 100

		# Accumulate fixed-point regeneration progress (each 2500 bps = +1 new animal born!)
		var jitter := RealmRng.draw_int_range(world_seed, hid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, day_idx, 3, -150, 150)
		var gain := maxi(100, base_bps + jitter)
		var accum := int(h["regen_accum_bps"]) + gain
		var born := accum / 2500
		if born > 0:
			accum -= born * 2500
			var new_pop := mini(cap, pop + born)
			total_births += (new_pop - pop)
			h["population"] = new_pop
			h["overhunted"] = new_pop <= flr
			h["depleted"] = new_pop <= 1
			if int(h["stock_boost_bps"]) > 0:
				h["stock_boost_bps"] = maxi(0, int(h["stock_boost_bps"]) - 250)
		h["regen_accum_bps"] = accum

	return total_births


# ==============================================================================
# SLOT-SCOPED PLAYER COMMANDS (CommandOps, 2-PLAYER ISOLATED, ItemLedger)
# ==============================================================================

func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = submit_command_q103(player_slot, op, args, ledger)
	ValleyLife.QE("fauna_ecology_sim.submit_command", _qt)
	return _qr


func submit_command_q103(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	match op:
		&"fauna_track_herd":
			return track_herd(player_slot, int(args["herd_id"]))
		&"fauna_hunt_harvest":
			return hunt_harvest(player_slot, int(args["herd_id"]), int(args.get("take_count", 1)), ledger)
		&"fauna_cull_predators":
			return cull_predators(player_slot, int(args["herd_id"]), int(args.get("cull_count", 1)), ledger)
		&"fauna_stock_stream":
			return stock_stream(player_slot, int(args["herd_id"]), int(args.get("fry_count", 4)), ledger)
		_:
			return {"ok": false, "error": "unknown_fauna_command:%s" % String(op)}


## 1. `fauna_track_herd` — Records track intel & clean-stalk bonus strictly for `player_slot`.
func track_herd(player_slot: int, herd_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = track_herd_q103(player_slot, herd_id)
	ValleyLife.QE("fauna_ecology_sim.track_herd", _qt)
	return _qr


func track_herd_q103(player_slot: int, herd_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not herds.has(herd_id):
		return {"ok": false, "error": "unknown_herd_id"}

	var h: Dictionary = herds[herd_id]
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var tr_map: Dictionary = sl["tracked_herds"]
	var bonus_bps := 1500 if String(h["behavior_state"]) != "fleeing" else 750
	tr_map[str(herd_id)] = {
		"herd_id": herd_id,
		"species_id": String(h["species_id"]),
		"biome_id": String(h["biome_id"]),
		"habitat_zone": String(h["habitat_zone"]),
		"behavior_state": String(h["behavior_state"]),
		"accuracy_bonus_bps": bonus_bps,
		"tracked_tick": current_tick,
	}

	command_history.append({
		"op": "fauna_track_herd",
		"player_slot": player_slot,
		"herd_id": herd_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"herd_id": herd_id,
		"species_id": String(h["species_id"]),
		"population": int(h["population"]),
		"sustainable_floor": int(h["sustainable_floor"]),
		"behavior_state": String(h["behavior_state"]),
		"habitat_zone": String(h["habitat_zone"]),
		"accuracy_bonus_bps": bonus_bps,
	}


## 2. `fauna_hunt_harvest` — Hunts/fishes target herd & credits canonical `ItemLedger` drops.
## Enforces sustainable floor warning & strictly rejects depleted herds (`herd_depleted`).
func hunt_harvest(
	player_slot: int,
	herd_id: int,
	take_count: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = hunt_harvest_q103(player_slot, herd_id, take_count, ledger)
	ValleyLife.QE("fauna_ecology_sim.hunt_harvest", _qt)
	return _qr


func hunt_harvest_q103(
	player_slot: int,
	herd_id: int,
	take_count: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not herds.has(herd_id):
		return {"ok": false, "error": "unknown_herd_id"}
	if take_count <= 0:
		return {"ok": false, "error": "invalid_take_count"}

	var h: Dictionary = herds[herd_id]
	var pop := int(h["population"])
	if bool(h["depleted"]) or pop <= 1:
		return {"ok": false, "error": "herd_depleted", "herd_id": herd_id, "population": pop}

	# Cap harvest so wild stock never drops below 1 (depleted floor)
	var actual_take := mini(take_count, pop - 1)
	if actual_take <= 0:
		return {"ok": false, "error": "herd_depleted", "herd_id": herd_id, "population": pop}

	var sid := String(h["species_id"])
	var sp: Dictionary = SPECIES_CATALOG[sid]
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var tracked: bool = (sl["tracked_herds"] as Dictionary).has(str(herd_id))
	var track_bonus := 1 if tracked else 0

	var meat_id := String(sp["harvest_meat_id"])
	var meat_qty := int(sp["harvest_meat_qty"]) * actual_take + track_bonus
	var mat_id := String(sp["harvest_material_id"])
	var mat_qty := int(sp["harvest_material_qty"]) * actual_take
	var fat_qty := int(sp["harvest_fat_qty"]) * actual_take
	var bone_qty := int(sp["harvest_bone_qty"]) * actual_take

	var new_pop := pop - actual_take
	h["population"] = new_pop
	h["alert_bps"] = mini(BPS_SCALE, int(h["alert_bps"]) + 5500)
	h["behavior_state"] = "fleeing"
	h["flight_count"] = int(h["flight_count"]) + 1
	var flr := int(h["sustainable_floor"])
	var crossed_floor := new_pop <= flr
	h["overhunted"] = crossed_floor
	h["depleted"] = new_pop <= 1

	# Credit canonical items strictly into `player_slot`'s ItemLedger!
	var drops: Array[Dictionary] = []
	if meat_id != "" and meat_qty > 0:
		_credit_ledger_commodity(ledger, player_slot, meat_id, meat_qty, "fresh", "prime" if tracked else "common", 0.45)
		drops.append({"item_id": meat_id, "label": String(sp["harvest_meat_label"]), "qty": meat_qty})
	if mat_id != "" and mat_qty > 0:
		_credit_ledger_commodity(ledger, player_slot, mat_id, mat_qty, "dry", "prime" if tracked else "common", 0.60)
		drops.append({"item_id": mat_id, "label": String(sp["harvest_material_label"]), "qty": mat_qty})
	if fat_qty > 0:
		_credit_ledger_commodity(ledger, player_slot, "fat.animal", fat_qty, "fresh", "common", 0.25)
		drops.append({"item_id": "fat.animal", "label": "tallow_fat", "qty": fat_qty})
	if bone_qty > 0:
		_credit_ledger_commodity(ledger, player_slot, "mon.bone", bone_qty, "dry", "common", 0.20)
		drops.append({"item_id": "mon.bone", "label": "game_bone", "qty": bone_qty})

	sl["harvests_completed"] = int(sl["harvests_completed"]) + 1
	sl["total_meat_harvested"] = int(sl["total_meat_harvested"]) + meat_qty
	sl["total_materials_harvested"] = int(sl["total_materials_harvested"]) + mat_qty

	# Over-hunting below sustainable floor triggers ranger/village notice!
	var overhunt_noticed := false
	if crossed_floor:
		sl["overhunt_warnings"] = int(sl["overhunt_warnings"]) + 1
		overhunt_noticed = true
		var setl_id := int(h["settlement_id"])
		var warn_txt := "Ranger Warning: %s herd in %s depleted to %d/%d (below sustainable floor %d) — regrowth slowed!" % [
			String(h["display_name"]), String(h["biome_id"]), new_pop, int(h["carrying_capacity"]), flr]
		_surface_notice_slot(player_slot, "event.ThreatEscalated", setl_id, 0.88, warn_txt, true)
		if notice_feed != null and notice_feed.has_slot(player_slot):
			notice_feed.push_deed(player_slot, "Poach", _make_notice_ctx(player_slot, setl_id, 0.72, warn_txt, true))
		_log_event("overhunt_warning", herd_id, {
			"player_slot": player_slot,
			"species_id": sid,
			"population": new_pop,
			"sustainable_floor": flr,
		})

	command_history.append({
		"op": "fauna_hunt_harvest",
		"player_slot": player_slot,
		"herd_id": herd_id,
		"take_count": actual_take,
		"pop_after": new_pop,
		"overhunted": crossed_floor,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"herd_id": herd_id,
		"species_id": sid,
		"tracked_bonus": tracked,
		"taken": actual_take,
		"population_after": new_pop,
		"sustainable_floor": flr,
		"overhunted": crossed_floor,
		"depleted": bool(h["depleted"]),
		"overhunt_noticed": overhunt_noticed,
		"drops": drops,
	}


## 3. `fauna_cull_predators` — Culls predators from a wolf/predator pack; pays bounty coin & pelts!
func cull_predators(
	player_slot: int,
	herd_id: int,
	cull_count: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cull_predators_q103(player_slot, herd_id, cull_count, ledger)
	ValleyLife.QE("fauna_ecology_sim.cull_predators", _qt)
	return _qr


func cull_predators_q103(
	player_slot: int,
	herd_id: int,
	cull_count: int = 1,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not herds.has(herd_id):
		return {"ok": false, "error": "unknown_herd_id"}
	if cull_count <= 0:
		return {"ok": false, "error": "invalid_cull_count"}

	var h: Dictionary = herds[herd_id]
	if String(h["role"]) != "predator":
		return {"ok": false, "error": "target_not_predator"}
	var pop := int(h["population"])
	if pop <= 0:
		return {"ok": false, "error": "pack_already_cleared"}

	var actual_cull := mini(cull_count, pop)
	var sid := String(h["species_id"])
	var sp: Dictionary = SPECIES_CATALOG[sid]
	var sl: Dictionary = slots[player_slot]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var new_pop := pop - actual_cull
	h["population"] = new_pop
	h["depleted"] = new_pop <= 0
	h["overhunted"] = new_pop <= int(h["sustainable_floor"])

	# Award pelts directly into `player_slot`'s ItemLedger
	var pelt_id := String(sp["harvest_material_id"])
	var pelt_qty := maxi(1, int(sp["harvest_material_qty"])) * actual_cull
	_credit_ledger_commodity(ledger, player_slot, pelt_id, pelt_qty, "dry", "prime", 0.55)

	# Compute deterministic bounty payout (base per-cull + pack-clear bonus if active raid bounty cleared!)
	var per_bounty := int(sp["bounty_cp"])
	var clear_bonus := 0
	var raid_cleared := false
	if active_bounties.has(herd_id):
		var b: Dictionary = active_bounties[herd_id]
		per_bounty = int(b["reward_per_cull_cp"])
		if new_pop < WOLF_RAID_POP_THRESHOLD and bool(b["active"]):
			clear_bonus = int(b["clear_bonus_cp"])
			b["active"] = false
			active_bounties.erase(herd_id)
			h["raid_alerted"] = false
			raid_cleared = true
	var total_bounty := per_bounty * actual_cull + clear_bonus

	sl["coin_cp"] = int(sl["coin_cp"]) + total_bounty
	sl["bounty_earned_cp"] = int(sl["bounty_earned_cp"]) + total_bounty
	sl["predators_culled"] = int(sl["predators_culled"]) + actual_cull
	sl["total_materials_harvested"] = int(sl["total_materials_harvested"]) + pelt_qty
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ldst["coin"] = int(ldst["coin"]) + total_bounty

	if raid_cleared:
		var setl_id := int(h["settlement_id"])
		_surface_notice_all_slots("event.SiteCleared", setl_id, 0.80,
			"%s culled wolf threat (%d pelts) and claimed %d cp village bounty; nearby deer herds recovering." % [
				String(sl["name"]), actual_cull, total_bounty], true)

	_log_event("predator_culled", herd_id, {
		"player_slot": player_slot,
		"culled": actual_cull,
		"pop_after": new_pop,
		"bounty_cp": total_bounty,
		"raid_cleared": raid_cleared,
	})
	command_history.append({
		"op": "fauna_cull_predators",
		"player_slot": player_slot,
		"herd_id": herd_id,
		"culled": actual_cull,
		"bounty_cp": total_bounty,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"herd_id": herd_id,
		"species_id": sid,
		"culled": actual_cull,
		"population_after": new_pop,
		"pelt_id": pelt_id,
		"pelt_qty": pelt_qty,
		"bounty_cp": total_bounty,
		"raid_cleared": raid_cleared,
	}


## 4. `fauna_stock_stream` — Stocks a fish shoal, boosting population & daily regeneration rate!
func stock_stream(
	player_slot: int,
	herd_id: int,
	fry_count: int = 4,
	ledger: ItemLedger = null
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = stock_stream_q103(player_slot, herd_id, fry_count, ledger)
	ValleyLife.QE("fauna_ecology_sim.stock_stream", _qt)
	return _qr


func stock_stream_q103(
	player_slot: int,
	herd_id: int,
	fry_count: int = 4,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not herds.has(herd_id):
		return {"ok": false, "error": "unknown_herd_id"}
	if fry_count <= 0:
		return {"ok": false, "error": "invalid_fry_count"}

	var h: Dictionary = herds[herd_id]
	var sid := String(h["species_id"])
	if String(h["role"]) != "aquatic" and sid != "blind_cave_fish":
		return {"ok": false, "error": "target_not_aquatic_shoal"}

	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < STOCK_STREAM_COST_CP:
		return {"ok": false, "error": "insufficient_coin"}

	sl["coin_cp"] = int(sl["coin_cp"]) - STOCK_STREAM_COST_CP
	sl["streams_stocked"] = int(sl["streams_stocked"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ldst["coin"] = maxi(0, int(ldst["coin"]) - STOCK_STREAM_COST_CP)

	var cap := int(h["carrying_capacity"])
	var prev_pop := int(h["population"])
	var new_pop := mini(cap, prev_pop + fry_count)
	h["population"] = new_pop
	h["stock_boost_bps"] = mini(3000, int(h["stock_boost_bps"]) + 1000)
	h["overhunted"] = new_pop <= int(h["sustainable_floor"])
	h["depleted"] = new_pop <= 1

	_log_event("stream_stocked", herd_id, {
		"player_slot": player_slot,
		"species_id": sid,
		"prev_pop": prev_pop,
		"new_pop": new_pop,
		"cost_cp": STOCK_STREAM_COST_CP,
	})
	command_history.append({
		"op": "fauna_stock_stream",
		"player_slot": player_slot,
		"herd_id": herd_id,
		"fry_count": fry_count,
		"new_pop": new_pop,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"herd_id": herd_id,
		"species_id": sid,
		"cost_cp": STOCK_STREAM_COST_CP,
		"population_before": prev_pop,
		"population_after": new_pop,
		"stock_boost_bps": int(h["stock_boost_bps"]),
	}


func _credit_ledger_commodity(
	ledger: ItemLedger,
	player_slot: int,
	item_id: String,
	qty: int,
	freshness: String,
	quality: String,
	unit_kg: float
) -> void:
	var _qt := ValleyLife.QB()
	_credit_ledger_commodity_q103(ledger, player_slot, item_id, qty, freshness, quality, unit_kg)
	ValleyLife.QE("fauna_ecology_sim._credit_ledger_commodity", _qt)


func _credit_ledger_commodity_q103(
	ledger: ItemLedger,
	player_slot: int,
	item_id: String,
	qty: int,
	freshness: String,
	quality: String,
	unit_kg: float
) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot) or item_id == "" or qty <= 0:
		return
	var ldst: Dictionary = ledger.slot_state(player_slot)
	var comms: Dictionary = ldst["commodities"]
	var skey := "%s|%s|%s" % [item_id, freshness, quality]
	if comms.has(skey):
		(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + qty
	else:
		comms[skey] = {
			"id": item_id,
			"count": qty,
			"freshness_state": freshness,
			"quality_band": quality,
			"unit_kg": unit_kg,
		}
	ledger._recompute_encumbrance(ldst)


# ==============================================================================
# NOTICEFEED & LOGGING HELPERS
# ==============================================================================

func _make_notice_ctx(
	player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _make_notice_ctx_q103(player_slot, settlement_id, importance, text, player_caused)
	ValleyLife.QE("fauna_ecology_sim._make_notice_ctx", _qt)
	return _qr


func _make_notice_ctx_q103(
	player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> Dictionary:
	var eid := _alloc_event_id(player_slot * 131 + settlement_id)
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"toast_when_override": true,
		"is_actor": player_caused,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_event_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_notice_slot(
	player_slot: int,
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	var _qt := ValleyLife.QB()
	_surface_notice_slot_q103(player_slot, event_kind, settlement_id, importance, text, player_caused)
	ValleyLife.QE("fauna_ecology_sim._surface_notice_slot", _qt)


func _surface_notice_slot_q103(
	player_slot: int,
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null or not NoticeFeed.is_valid_slot(player_slot):
		return
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	notice_feed.push_event(player_slot, event_kind, _make_notice_ctx(player_slot, settlement_id, importance, text, player_caused))


func _surface_notice_all_slots(
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	var _qt := ValleyLife.QB()
	_surface_notice_all_slots_q103(event_kind, settlement_id, importance, text, player_caused)
	ValleyLife.QE("fauna_ecology_sim._surface_notice_all_slots", _qt)


func _surface_notice_all_slots_q103(
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null:
		return
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, event_kind, _make_notice_ctx(sl, settlement_id, importance, text, player_caused))


func _log_event(kind: String, herd_id: int, payload: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_log_event_q103(kind, herd_id, payload)
	ValleyLife.QE("fauna_ecology_sim._log_event", _qt)


func _log_event_q103(kind: String, herd_id: int, payload: Dictionary) -> void:
	var row := payload.duplicate(true)
	row["kind"] = kind
	row["herd_id"] = herd_id
	row["tick"] = current_tick
	row["day"] = day
	row["hour"] = hour
	ecology_log.append(row)
	if ecology_log.size() > 128:
		ecology_log.pop_front()


func get_summary() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_summary_q103()
	ValleyLife.QE("fauna_ecology_sim.get_summary", _qt)
	return _qr


func get_summary_q103() -> Dictionary:
	var total_pop := 0
	var prey_pop := 0
	var pred_pop := 0
	var aquatic_pop := 0
	var sheltered_herds := 0
	var overhunted_herds := 0
	for hid: int in _sorted_int_keys(herds):
		var h: Dictionary = herds[hid]
		var pop := int(h["population"])
		total_pop += pop
		var role := String(h["role"])
		if role == "prey" or role == "livestock":
			prey_pop += pop
		elif role == "predator":
			pred_pop += pop
		elif role == "aquatic" or String(h["species_id"]) == "blind_cave_fish":
			aquatic_pop += pop
		if bool(h["sheltered"]):
			sheltered_herds += 1
		if bool(h["overhunted"]):
			overhunted_herds += 1
	return {
		"ok": true,
		"current_tick": current_tick,
		"day": day,
		"hour": hour,
		"day_phase": day_phase,
		"weather_state": weather_state,
		"biome_count": _biome_order.size(),
		"herd_count": herds.size(),
		"total_population": total_pop,
		"prey_population": prey_pop,
		"predator_population": pred_pop,
		"aquatic_population": aquatic_pop,
		"sheltered_herds": sheltered_herds,
		"overhunted_herds": overhunted_herds,
		"active_bounties": active_bounties.size(),
	}


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 FORMAT-3 .RLMSAV PERSISTENCE
# ==============================================================================

func state_hash() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_hash_q103()
	ValleyLife.QE("fauna_ecology_sim.state_hash", _qt)
	return _qr


func state_hash_q103() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = export_state_dict_q103(include_checksum)
	ValleyLife.QE("fauna_ecology_sim.export_state_dict", _qt)
	return _qr


func export_state_dict_q103(include_checksum: bool = true) -> Dictionary:
	var herds_out := {}
	for hid: int in _sorted_int_keys(herds):
		herds_out[str(hid)] = (herds[hid] as Dictionary).duplicate(true)

	var bounties_out := {}
	for bid: int in _sorted_int_keys(active_bounties):
		bounties_out[str(bid)] = (active_bounties[bid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"ecology_epoch_id": ecology_epoch_id,
		"current_tick": current_tick,
		"day": day,
		"hour": hour,
		"minute": minute,
		"day_phase": day_phase,
		"weather_state": weather_state,
		"weather_severity_bps": weather_severity_bps,
		"weather_temp_dc": weather_temp_dc,
		"next_herd_seq": next_herd_seq,
		"next_bounty_seq": next_bounty_seq,
		"next_event_seq": next_event_seq,
		"herds": herds_out,
		"active_bounties": bounties_out,
		"slots": slots_out,
		"ecology_log": ecology_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, checksum, and integer types!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = import_state_dict_q103(snap, require_checksum)
	ValleyLife.QE("fauna_ecology_sim.import_state_dict", _qt)
	return _qr


func import_state_dict_q103(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "fauna_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_fauna_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_fauna_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "ecology_epoch_id", "current_tick", "day", "hour", "minute",
		"weather_severity_bps", "weather_temp_dc", "next_herd_seq", "next_bounty_seq", "next_event_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	world_seed = int(d["world_seed"])
	ecology_epoch_id = int(d["ecology_epoch_id"])
	current_tick = int(d["current_tick"])
	day = int(d["day"])
	hour = int(d["hour"])
	minute = int(d["minute"])
	day_phase = String(d.get("day_phase", phase_for_hour(hour)))
	weather_state = String(d.get("weather_state", "clear"))
	weather_severity_bps = int(d["weather_severity_bps"])
	weather_temp_dc = int(d["weather_temp_dc"])
	next_herd_seq = int(d["next_herd_seq"])
	next_bounty_seq = int(d["next_bounty_seq"])
	next_event_seq = int(d["next_event_seq"])

	herds.clear()
	var h_in: Variant = d.get("herds", {})
	if h_in is Dictionary:
		for hk: String in _sorted_str_keys(h_in as Dictionary):
			var hd: Dictionary = ((h_in as Dictionary)[hk] as Dictionary).duplicate(true)
			herds[int(hd["herd_id"])] = hd

	active_bounties.clear()
	var b_in: Variant = d.get("active_bounties", {})
	if b_in is Dictionary:
		for bk: String in _sorted_str_keys(b_in as Dictionary):
			var bd: Dictionary = ((b_in as Dictionary)[bk] as Dictionary).duplicate(true)
			active_bounties[int(bd["herd_id"])] = bd

	slots.clear()
	var sl_in: Variant = d.get("slots", {})
	if sl_in is Dictionary:
		for sk: String in _sorted_str_keys(sl_in as Dictionary):
			var sld: Dictionary = ((sl_in as Dictionary)[sk] as Dictionary).duplicate(true)
			slots[int(sld["player_slot"])] = sld

	ecology_log.clear()
	if d.get("ecology_log") is Array:
		for r: Variant in (d["ecology_log"] as Array):
			if r is Dictionary:
				ecology_log.append((r as Dictionary).duplicate(true))

	command_history.clear()
	if d.get("command_history") is Array:
		for r: Variant in (d["command_history"] as Array):
			if r is Dictionary:
				command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `FaunaEcologySim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `GATH` mixed chunk section 255 + per-slot slices, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pack_format3_envelope_q103(active_slots, ledger)
	ValleyLife.QE("fauna_ecology_sim.pack_format3_envelope", _qt)
	return _qr


func pack_format3_envelope_q103(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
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
		"game_build": "realmgdx-fauna",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "fauna_ecology_state",
	}

	var gath_sections: Array = []
	gath_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		gath_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("GATH", gath_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `FaunaEcologySim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = unpack_format3_envelope_q103(bytes, restore_ledger)
	ValleyLife.QE("fauna_ecology_sim.unpack_format3_envelope", _qt)
	return _qr


static func unpack_format3_envelope_q103(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("GATH"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_GATH_chunk"}
	var gath: Dictionary = by_tag["GATH"]
	var decoded: Dictionary = gath.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_GATH_shared_section_255"}

	var sim := FaunaEcologySim.new(1, 0, true)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "code": "ldgr_failed", "error": String(lres.get("error", "ldgr_restore_failed"))}

	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
