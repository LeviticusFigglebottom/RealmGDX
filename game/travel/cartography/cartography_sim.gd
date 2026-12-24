class_name CartographySim
extends RefCounted
## Pure Fixed-Point Integer Fog-of-War Exploration, Surveyor's Compass, Custom Map Pins,
## Landmark Sketching & Trade-Map Folio Engine natively inside `game/travel/cartography/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - 64x64 (4,096-cell) fixed-point Chronicle world tile grid integrated read-only with:
##       * Live C++ `Chronicle` GDExtension (settlements, realms, roads, biome raster)
##       * `BiomeLoader` & `data/biomes/_index.json` (all 37 canonical biomes)
##       * `PoiRegistry` (all 88 canonical POIs)
##       * `FactionTerritoryAtlas` (live Voronoi faction terrain washes & borders)
##       * `WeatherClimateSim` (live visibility coupling: `fog`/`blizzard` halves sight radius!)
##       * `WorldCodexModel` (automatic per-slot biome, POI & realm discovery unlocking)
##       * `NoticeFeed` (per-slot discovery, sketch, folio & chart-sharing toasts)
##       * `ItemLedger` (promoted `$i64` sellable Charted Region Map Folio minting!)
##   - Strict Per-Slot Isolation (`slot: int` in 0..254; ZERO player singletons!):
##       * Independent 4,096-cell fog-of-war bitmaps (`UNEXPLORED=0`, `RUMORED=1`, `CHARTED=2`)
##       * Independent custom typed pins (`danger`, `resource`, `shelter`, `treasure`, `quest`)
##       * Independent landmark sketches, discoveries, trade-map folios & coin ledgers
##       * `carto_share_charts(from_slot, to_slot)` performs an exact union merge of charted cells
##         while 100% preserving the recipient's private pins and prior discoveries!
##   - Dynamic Sight Radius Physics (Pure Fixed-Point Integer):
##       * Elevation / Watchtower vantage grants `+60%` sight radius (`16000 bps`)
##       * `WeatherClimateSim` `fog` / `blizzard` strictly halves sight radius (`5000 bps`)
##   - Deterministic 2D Illuminated Parchment Fog-of-War Map Renderer (`render_fog_map_image`)
##     contrasting sepia unexplored cloud-fog ("Here Be Dragons" filigree), faint rumored outlines,
##     and rich full-color charted terrain/towns/roads/custom pins/compass rose/sight ring!
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`!) round-tripped cleanly through `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-cartography-sim/1"
const SCHEMA_VERSION := 1
const LandOf := preload("res://world/region/land_of.gd")

const GRID_W := 64
const GRID_H := 64
const TOTAL_CELLS := 4096
const TILE_METERS := 64            # 64 x 64 m per tile -> 4,096 x 4,096 m Chronicle world
const BPS_MAX := 10000
const MAX_SLOT := 254

## Fog-of-War cell visibility states (strictly monotonic under exploration & chart union merge!)
const FOG_UNEXPLORED := 0
const FOG_RUMORED := 1
const FOG_CHARTED := 2

## Sight-radius fixed-point constants (tenths of grid tiles: 50 = 5.0 tiles)
const BASE_SIGHT_RADIUS_TENTHS := 50
const RUMOR_HALO_EXTRA_TENTHS := 22
const WATCHTOWER_VANTAGE_BPS := 16000    # +60% sight radius from watchtower or hilltop vantage!
const NORMAL_VANTAGE_BPS := 10000        # 1.0x baseline in valleys / lowlands
const HILLTOP_ELEVATION_M := 420
const VALLEY_ELEVATION_M := 150
const MIN_TRADE_MAP_COVERAGE_BPS := 500  # Minimum 5.00% coverage required to bind a trade folio!

## Registered slot-scoped Cartography CommandOps (5 core + pin removal helper)
const CORE_CARTOGRAPHY_COMMANDS := [
	[&"carto_explore_step",    CommandOps.Route.SIM, ["x", "z"]],
	[&"carto_place_pin",       CommandOps.Route.SIM, ["x", "z", "pin_type", "label"]],
	[&"carto_sketch_landmark", CommandOps.Route.SIM, ["landmark_id"]],
	[&"carto_bind_trade_map",  CommandOps.Route.SIM, ["region_title"]],
	[&"carto_share_charts",    CommandOps.Route.SIM, ["to_slot"]],
]

const CARTOGRAPHY_COMMANDS := [
	[&"carto_explore_step",    CommandOps.Route.SIM, ["x", "z"]],
	[&"carto_place_pin",       CommandOps.Route.SIM, ["x", "z", "pin_type", "label"]],
	[&"carto_remove_pin",      CommandOps.Route.SIM, ["pin_id"]],
	[&"carto_sketch_landmark", CommandOps.Route.SIM, ["landmark_id"]],
	[&"carto_bind_trade_map",  CommandOps.Route.SIM, ["region_title"]],
	[&"carto_share_charts",    CommandOps.Route.SIM, ["to_slot"]],
]

const PIN_TYPES: Array[String] = [
	"danger",
	"resource",
	"shelter",
	"treasure",
	"quest",
]

const PIN_TYPE_SPECS := {
	"danger":   {"label": "Danger / Hazard",  "rgb": [196, 44, 38],  "rim": [68, 16, 14]},
	"resource": {"label": "Resource Vein",    "rgb": [46, 148, 72],  "rim": [18, 56, 28]},
	"shelter":  {"label": "Camp / Shelter",   "rgb": [216, 134, 42], "rim": [76, 44, 14]},
	"treasure": {"label": "Treasure / Cache", "rgb": [238, 198, 54], "rim": [86, 66, 16]},
	"quest":    {"label": "Quest / Lead",     "rgb": [54, 108, 204], "rim": [20, 42, 84]},
}

## Fixed-point weather visibility multipliers in basis points (10000 = 100%, 5000 = 50% halved!).
const WEATHER_VISIBILITY_BPS := {
	"clear":     10000,
	"heatwave":  9500,
	"overcast":  9000,
	"rain":      7500,
	"snow":      6500,
	"storm":     6000,
	"fog":       5000,
	"blizzard":  5000,
	"sandstorm": 4500,
}

## Pure integer tan(deg) * 1000 lookup table for deg = 0..45 (exact float-free compass bearings!)
const _TAN_MILLI_0_45: Array[int] = [
	0, 17, 35, 52, 70, 87, 105, 123, 141, 158,
	176, 194, 213, 231, 249, 268, 287, 306, 325, 344,
	364, 384, 404, 424, 445, 466, 488, 510, 532, 554,
	577, 601, 625, 649, 675, 700, 727, 754, 781, 810,
	839, 869, 900, 933, 966, 1000,
]

const COMPASS_16: Array[String] = [
	"N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
	"S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW",
]

## Rich cartographic watercolor RGB palette per biome family / canonical biome ID (used for charted map tiles).
const BIOME_MAP_RGB := {
	"temperate_meadow": [136, 172, 92],
	"mixed_forest":     [84, 134, 72],
	"pine_upland":      [66, 110, 68],
	"lakeland":         [104, 156, 136],
	"deepwood":         [54, 96, 56],
	"birch_hills":      [124, 158, 86],
	"blossom_vale":     [152, 174, 108],
	"witchwood":        [76, 92, 74],
	"fen":              [96, 122, 84],
	"salt_marsh":       [122, 138, 102],
	"chalk_downs":      [172, 184, 128],
	"highland_moor":    [128, 114, 98],
	"alpine":           [184, 188, 192],
	"glacier":          [214, 224, 230],
	"taiga":            [74, 104, 82],
	"tundra":           [166, 168, 146],
	"steppe":           [176, 166, 106],
	"desert_dunes":     [218, 188, 126],
	"oasis":            [132, 176, 112],
	"redrock_canyon":   [184, 118, 84],
	"badlands":         [166, 128, 96],
	"coastal_cliffs":   [146, 152, 124],
	"mangrove":         [78, 114, 78],
	"jungle":           [52, 118, 62],
	"ashlands":         [112, 104, 98],
	"obsidian_fields":  [86, 82, 92],
	"necropolis_plain": [126, 122, 110],
}

## Minimal crisp 5x7 uppercase pixel font for parchment inscriptions ("HERE BE DRAGONS", compass letters)
const _FONT_5X7 := {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	" ": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
}

# ---- Authoritative Fixed-Point Simulation State (losslessly persisted via export_state_dict) ----
var world_seed: int = 1
var carto_epoch_id: int = 0
var current_tick: int = 1440
var current_year: int = 310
var chronicle_bound: bool = false
var chronicle_date: String = ""
var chronicle_state_hash: String = ""
var world_size_vox: int = 65536

# Live synchronized weather telemetry (from WeatherClimateSim)
var weather_state: String = "clear"
var weather_visibility_m: int = 800
var weather_season: String = "Spring"

# 64x64 World Geography Grids (index = gz * GRID_W + gx)
var land_grid: PackedByteArray = PackedByteArray()          # 0 = water, 1 = land
var biome_idx_grid: PackedByteArray = PackedByteArray()     # index into `biome_palette_ids`
var elevation_grid: PackedInt32Array = PackedInt32Array()   # elevation in meters (0..900)
var vantage_grid: PackedByteArray = PackedByteArray()       # 0 = normal, 1 = hilltop/watchtower vantage (+60%)
var faction_owner_grid: PackedInt64Array = PackedInt64Array() # sovereign faction_id (0 = unclaimed/water)

var biome_palette_ids: Array[String] = []                   # index -> canonical biome_id from data/biomes/_index.json
var biome_catalog_count: int = 0                            # live verified count from BiomeLoader (37)
var poi_catalog_count: int = 0                              # live verified count from PoiRegistry (88)

var factions: Dictionary = {}                               # int faction_id -> {id, name, rgb, border_rgb, blazon}
var settlements: Dictionary = {}                            # int settlement_id -> Dictionary
var road_links: Array[Array] = []                           # Array of [sid_a, sid_b]
var landmarks: Dictionary = {}                              # int landmark_id -> Dictionary (POI / watchtower cairn)

# Strictly Per-Slot Player Cartography State (keyed by player_slot: int, ZERO singletons!)
var slots: Dictionary = {}                                  # int player_slot -> Dictionary
var bound_folios: Dictionary = {}                           # int folio_id ($i64) -> Dictionary
var next_pin_seq: int = 1
var next_sketch_seq: int = 1
var next_folio_seq: int = 1
var next_notice_seq: int = 1
var command_history: Array[Dictionary] = []

# Optional live bridges (never persisted inside state dict)
var notice_feed: NoticeFeed = null
var codex_model: WorldCodexModel = null


func _init(p_world_seed: int = 1, p_tick: int = 1440, p_year: int = 310) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	carto_epoch_id = _derive_epoch_id(p_world_seed)
	ensure_commands_registered()
	_reset_world_grids()


static func ensure_commands_registered() -> void:
	for row: Array in CARTOGRAPHY_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_TRV_NEWS, 1, 0)
	# Positive 64-bit integer with bit 58 set (> 2^53) so every save round-trip genuinely exercises $i64!
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


func _alloc_id64(slot: int, stream: int, tag: int, seq: int) -> int:
	var raw := RealmRng.draw_u64(world_seed, (slot + 1) * 4099 + tag, stream, seq, current_tick)
	return (1 << 58) | ((slot & 0xFF) << 48) | ((seq & 0xFFFF) << 32) | (raw & 0xFFFFFFFF)


static func is_valid_slot(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func in_bounds(gx: int, gz: int) -> bool:
	return gx >= 0 and gx < GRID_W and gz >= 0 and gz < GRID_H


static func cell_index(gx: int, gz: int) -> int:
	return gz * GRID_W + gx


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


## Pure fixed-point integer compass bearing (0..359 deg; 0=N/-Z, 90=E/+X, 180=S/+Z, 270=W/-X).
@warning_ignore("integer_division")
static func compute_bearing_deg(dx: int, dz: int) -> int:
	if dx == 0 and dz == 0:
		return 0
	var ax := absi(dx)
	var az := absi(dz)
	var small := mini(ax, az)
	var large := maxi(ax, az)
	# Exact integer lookup for arctan(small / large) in [0..45] degrees
	var lo := 0
	var hi := 45
	while lo < hi:
		var mid := (lo + hi + 1) / 2
		if large * _TAN_MILLI_0_45[mid] <= small * 1000:
			lo = mid
		else:
			hi = mid - 1
	var ang := lo
	# Map octant to North-clockwise 0..359 deg (North = dz < 0, East = dx > 0)
	if dx >= 0 and dz <= 0:
		return ang if ax <= az else (90 - ang)
	if dx >= 0 and dz > 0:
		return (90 + ang) if az <= ax else (180 - ang)
	if dx < 0 and dz > 0:
		return (180 + ang) if ax <= az else (270 - ang)
	return (270 + ang) if az <= ax else posmod(360 - ang, 360)


@warning_ignore("integer_division")
static func cardinal_from_deg(deg: int) -> String:
	var idx := ((posmod(deg, 360) * 16 + 180) / 360) % 16
	return COMPASS_16[idx]


func _reset_world_grids() -> void:
	land_grid = PackedByteArray()
	land_grid.resize(TOTAL_CELLS)
	land_grid.fill(1)
	biome_idx_grid = PackedByteArray()
	biome_idx_grid.resize(TOTAL_CELLS)
	biome_idx_grid.fill(0)
	elevation_grid = PackedInt32Array()
	elevation_grid.resize(TOTAL_CELLS)
	elevation_grid.fill(120)
	vantage_grid = PackedByteArray()
	vantage_grid.resize(TOTAL_CELLS)
	vantage_grid.fill(0)
	faction_owner_grid = PackedInt64Array()
	faction_owner_grid.resize(TOTAL_CELLS)
	faction_owner_grid.fill(0)


# ==============================================================================
# Live Cross-Subsystem Bridges (NoticeFeed, WorldCodexModel, WeatherClimateSim)
# ==============================================================================

func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_codex(codex: WorldCodexModel) -> void:
	codex_model = codex
	if codex_model != null:
		for sl: int in _sorted_int_keys(slots):
			if WorldCodexModel.is_valid_slot(sl) and not codex_model.has_slot(sl):
				codex_model.register_slot(sl)


## Synchronizes live visibility & weather state directly from canonical `WeatherClimateSim`.
func sync_from_weather(weather_sim: WeatherClimateSim) -> Dictionary:
	if weather_sim == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := weather_sim.get_snapshot()
	weather_state = String(snap.get("weather_state", "clear")).strip_edges().to_lower()
	weather_visibility_m = int(snap.get("visibility_m", 800))
	weather_season = String(snap.get("season", "Spring"))
	return {
		"ok": true,
		"weather_state": weather_state,
		"visibility_m": weather_visibility_m,
		"weather_mult_bps": get_weather_visibility_mult_bps(),
	}


func set_weather_condition(p_state: String, p_visibility_m: int = -1) -> Dictionary:
	var st := p_state.strip_edges().to_lower()
	if not WEATHER_VISIBILITY_BPS.has(st):
		return {"ok": false, "error": "unknown_weather_state:%s" % p_state}
	weather_state = st
	if p_visibility_m > 0:
		weather_visibility_m = clampi(p_visibility_m, 12, 800)
	else:
		match st:
			"clear": weather_visibility_m = 800
			"heatwave": weather_visibility_m = 580
			"overcast": weather_visibility_m = 520
			"rain": weather_visibility_m = 220
			"snow": weather_visibility_m = 160
			"storm": weather_visibility_m = 105
			"fog": weather_visibility_m = 72
			"blizzard": weather_visibility_m = 24
			"sandstorm": weather_visibility_m = 16
			_: weather_visibility_m = 500
	return {
		"ok": true,
		"weather_state": weather_state,
		"visibility_m": weather_visibility_m,
		"weather_mult_bps": get_weather_visibility_mult_bps(),
	}


func get_weather_visibility_mult_bps() -> int:
	var mult := int(WEATHER_VISIBILITY_BPS.get(weather_state, BPS_MAX))
	# If live WeatherClimateSim reports dense fog/whiteout visibility (<= 80m), enforce <= 50% cap!
	if weather_visibility_m <= 80 and mult > 5000:
		mult = 5000
	return mult


# ==============================================================================
# Live Chronicle + BiomeLoader (37) + PoiRegistry (88) + Territory Atlas Binding
# ==============================================================================

@warning_ignore("integer_division")
func sync_from_chronicle(
	chronicle: Object,
	opts: Dictionary = {},
	atlas: FactionTerritoryAtlas = null,
	poi_reg: PoiRegistry = null
) -> Dictionary:
	# 1. Load all 37 canonical biomes via BiomeLoader & WeatherClimateSim (strictly read-only)
	var all_biomes := BiomeLoader.canonical_biome_ids("", true, true)
	biome_catalog_count = all_biomes.size()
	var surface_biomes := BiomeLoader.canonical_biome_ids("", false, false)
	biome_palette_ids.clear()
	for b_id: String in surface_biomes:
		biome_palette_ids.append(b_id)
	if biome_palette_ids.is_empty():
		biome_palette_ids = ["temperate_meadow", "mixed_forest", "pine_upland", "deepwood", "alpine", "lakeland"]

	# The lands of this journey's climate (LandOf.told): the map says what the ground says.
	var climate := String(opts.get("climate", ""))
	var land_of: Callable = opts.get("land_of", Callable())

	# 2. Load all 88 canonical POIs via PoiRegistry (strictly read-only)
	var reg := poi_reg if poi_reg != null else PoiRegistry.new(world_seed, current_tick, true)
	if reg.catalogue.is_empty():
		reg.load_catalogue()
	poi_catalog_count = reg.catalogue.size()

	_reset_world_grids()
	factions.clear()
	settlements.clear()
	road_links.clear()
	landmarks.clear()

	# 3. Sync live Chronicle metadata, realms, settlements, roads & biome raster
	var live_atlas: FactionTerritoryAtlas = atlas
	var map_w := 0
	var map_h := 0
	var biomes_raw := PackedByteArray()

	if chronicle != null and chronicle.has_method(&"get_settlements") and not (chronicle.call(&"get_settlements") as Array).is_empty():
		chronicle_bound = true
		if chronicle.has_method(&"get_seed"):
			var cseed := int(chronicle.call(&"get_seed"))
			if bool(opts.get("adopt_chronicle_seed", false)):
				world_seed = cseed
		if chronicle.has_method(&"get_year"):
			current_year = maxi(1, int(chronicle.call(&"get_year")))
		if chronicle.has_method(&"get_tick"):
			current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		if chronicle.has_method(&"get_date"):
			chronicle_date = String(chronicle.call(&"get_date")).strip_edges()
		if chronicle.has_method(&"state_hash"):
			chronicle_state_hash = String(chronicle.call(&"state_hash"))
		if chronicle.has_method(&"world_size_vox"):
			world_size_vox = maxi(1, int(chronicle.call(&"world_size_vox")))
		if chronicle.has_method(&"map_size"):
			var msz: Vector2i = chronicle.call(&"map_size")
			map_w = msz.x
			map_h = msz.y
		if chronicle.has_method(&"biome_raster"):
			biomes_raw = chronicle.call(&"biome_raster")

		if live_atlas == null:
			live_atlas = FactionTerritoryAtlas.new()
			live_atlas.sync_from_chronicle(chronicle, String(opts.get("data_dir", "")))

		# Copy live faction metadata & heraldic watercolor tints from FactionTerritoryAtlas
		for fid: int in _sorted_int_keys(live_atlas.factions):
			var fd: Dictionary = live_atlas.factions[fid]
			var fa: Dictionary = live_atlas.faction_arms.get(fid, {})
			var f1 := String(fa.get("field_primary", "azure"))
			var f2 := String(fa.get("field_secondary", "or"))
			var s1: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"])
			var s2: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f2, s1)
			var r1: Array = s1["rgb"]
			var r2: Array = s2["rgb"]
			var ser := int(fd.get("serial", fid & 0xFF))
			var mix2 := (ser % 3) * 14
			var tr := (int(r1[0]) * (100 - mix2) + int(r2[0]) * mix2) / 100
			var tg := (int(r1[1]) * (100 - mix2) + int(r2[1]) * mix2) / 100
			var tb := (int(r1[2]) * (100 - mix2) + int(r2[2]) * mix2) / 100
			factions[fid] = {
				"id": fid,
				"name": String(fd.get("name", "Realm #%d" % (fid & 0xFFFF))),
				"rgb": [tr, tg, tb],
				"border_rgb": [(tr * 42) / 100, (tg * 42) / 100, (tb * 42) / 100],
				"blazon": String(fa.get("blazon", "")),
				"culture_id": String(fd.get("culture_id", "")),
			}

		# Sample Chronicle biome raster + FactionTerritoryAtlas Voronoi owner grid onto 64x64 grid
		for gz in GRID_H:
			for gx in GRID_W:
				var idx := cell_index(gx, gz)
				var agx := clampi((gx * FactionTerritoryAtlas.GRID_W) / GRID_W, 0, FactionTerritoryAtlas.GRID_W - 1)
				var agz := clampi((gz * FactionTerritoryAtlas.GRID_H) / GRID_H, 0, FactionTerritoryAtlas.GRID_H - 1)
				var aidx := agz * FactionTerritoryAtlas.GRID_W + agx
				var is_land := 1
				var coarse_b := 1
				if map_w > 0 and map_h > 0 and biomes_raw.size() == map_w * map_h:
					var mx := clampi((gx * map_w) / GRID_W, 0, map_w - 1)
					var mz := clampi((gz * map_h) / GRID_H, 0, map_h - 1)
					coarse_b = int(biomes_raw[mz * map_w + mx])
					is_land = 0 if coarse_b == 0 else 1
				elif aidx < live_atlas.land_grid.size():
					is_land = int(live_atlas.land_grid[aidx])
				land_grid[idx] = is_land
				if aidx < live_atlas.owner_grid.size():
					faction_owner_grid[idx] = live_atlas.owner_grid[aidx] if is_land == 1 else 0

				var b_pair := _assign_cell_biome_and_elevation(gx, gz, is_land, coarse_b) if climate == "" else _land_cell(gx, gz, is_land, coarse_b, climate)
				biome_idx_grid[idx] = int(b_pair[0])
				elevation_grid[idx] = int(b_pair[1])
				vantage_grid[idx] = 1 if (is_land == 1 and int(b_pair[1]) >= HILLTOP_ELEVATION_M) else 0

		# Ingest live Chronicle settlements onto 64x64 grid
		for sid: int in _sorted_int_keys(live_atlas.settlements):
			var sd: Dictionary = live_atlas.settlements[sid]
			var sx := clampi((int(sd["x_vox"]) * GRID_W) / world_size_vox, 1, GRID_W - 2)
			var sz := clampi((int(sd["z_vox"]) * GRID_H) / world_size_vox, 1, GRID_H - 2)
			var cidx := cell_index(sx, sz)
			# Ensure settlement sits cleanly on land
			land_grid[cidx] = 1
			var told := String(land_of.call(sid)) if land_of.is_valid() else ""
			if told != "":
				biome_idx_grid[cidx] = _palette_of(told)
			var bid := biome_id_at(sx, sz)
			settlements[sid] = {
				"id": sid,
				"name": String(sd.get("name", "Town #%d" % (sid & 0xFFFF))),
				"gx": sx,
				"gz": sz,
				"x_vox": int(sd.get("x_vox", 0)),
				"z_vox": int(sd.get("z_vox", 0)),
				"tier": int(sd.get("tier", 0)),
				"population": int(sd.get("population", 0)),
				"owner": int(sd.get("owner", 0)),
				"is_capital": bool(sd.get("is_capital", false)),
				"biome_id": bid,
				"elevation_m": int(elevation_grid[cidx]),
			}

		for pair: Array in live_atlas.road_links:
			if pair.size() >= 2:
				road_links.append([int(pair[0]), int(pair[1])])
	else:
		# Deterministic synthetic archipelago fallback when Chronicle is not supplied
		chronicle_bound = false
		_generate_fallback_world()

	# 4. Place canonical POIs from PoiRegistry + Hilltop Watchtower Cairns across the 64x64 world!
	_place_canonical_landmarks(reg)

	return {
		"ok": true,
		"chronicle_bound": chronicle_bound,
		"grid_w": GRID_W,
		"grid_h": GRID_H,
		"total_cells": TOTAL_CELLS,
		"biomes_catalog_count": biome_catalog_count,
		"pois_catalog_count": poi_catalog_count,
		"settlement_count": settlements.size(),
		"landmark_count": landmarks.size(),
		"faction_count": factions.size(),
		"road_count": road_links.size(),
		"state_hash": state_hash(),
	}


## A land's number in the palette; one the registry does not list (a land of the country) gets the next.
func _palette_of(land: String) -> int:
	var i := biome_palette_ids.find(land)
	if i < 0:
		biome_palette_ids.append(land)
		i = biome_palette_ids.size() - 1
	return i


## A cell as the Chronicle's own map has it, seen in the world's climate: its class says the land and how high it may lie.
@warning_ignore("integer_division")
func _land_cell(gx: int, gz: int, is_land: int, n: int, climate: String) -> Array:
	var land := LandOf.of_class(n, climate)
	if is_land == 0 or land == "":
		return [0, 0]
	var ridge := (_smooth_int_noise(gx, gz, 12, 11) * 65 + _smooth_int_noise(gx + 19, gz + 7, 6, 23) * 35) / 100   # 0..1000
	var h: Array = LandOf.heights(n)
	return [_palette_of(land), int(h[0]) + ridge * (int(h[1]) - int(h[0])) / 1000]


## Deterministic pure-integer terrain relief & canonical biome index mapping.
@warning_ignore("integer_division")
func _assign_cell_biome_and_elevation(gx: int, gz: int, is_land: int, coarse_b: int) -> Array:
	if is_land == 0:
		return [0, 0]
	# Smooth multi-frequency integer value noise (no floats!) for organic elevation bands & mountain spines
	var r1 := _smooth_int_noise(gx, gz, 12, 11)
	var r2 := _smooth_int_noise(gx + 19, gz + 7, 6, 23)
	var ridge := (r1 * 65 + r2 * 35) / 100   # 0..1000
	# Latitude band (0 = far north cold, 63 = far south warm/arid)
	var lat := (gz * 100) / (GRID_H - 1)
	var elev_m := 40 + (ridge * 620) / 1000
	# Guarantee distinct scenic highland ridge spine and lowland valley basin across the map!
	var d_peak := absi(gx - 22) + absi(gz - 20)
	if d_peak <= 7:
		elev_m = maxi(elev_m, 540 - d_peak * 22)
	var d_valley := absi(gx - 42) + absi(gz - 38)
	if d_valley <= 6:
		elev_m = mini(elev_m, 85 + d_valley * 8)

	var chosen_bid := "temperate_meadow"
	if elev_m >= 500:
		chosen_bid = "alpine" if lat < 55 else "highland_moor"
	elif elev_m >= 380:
		chosen_bid = "pine_upland" if (coarse_b % 2 == 0) else "highland_moor"
	elif lat <= 18:
		chosen_bid = "taiga" if elev_m >= 200 else "tundra"
	elif lat >= 80:
		chosen_bid = "desert_dunes" if ridge > 480 else "redrock_canyon"
	else:
		var sel := (coarse_b * 7 + (r2 / 140)) % 9
		match sel:
			0: chosen_bid = "temperate_meadow"
			1: chosen_bid = "mixed_forest"
			2: chosen_bid = "deepwood"
			3: chosen_bid = "birch_hills"
			4: chosen_bid = "lakeland"
			5: chosen_bid = "fen"
			6: chosen_bid = "chalk_downs"
			7: chosen_bid = "blossom_vale"
			_: chosen_bid = "steppe"

	var bidx := biome_palette_ids.find(chosen_bid)
	if bidx < 0:
		bidx = posmod(coarse_b + (ridge / 100), maxi(1, biome_palette_ids.size()))
	return [bidx, clampi(elev_m, 15, 880)]


@warning_ignore("integer_division")
func _smooth_int_noise(gx: int, gz: int, cell_span: int, salt: int) -> int:
	var x0 := gx / cell_span
	var z0 := gz / cell_span
	var fx := ((gx % cell_span) * 100) / cell_span
	var fz := ((gz % cell_span) * 100) / cell_span
	var v00 := RealmRng.draw_int_range(world_seed, salt, RealmRng.STREAM_WG_HEIGHT, x0 * 131 + z0, 1, 0, 1000)
	var v10 := RealmRng.draw_int_range(world_seed, salt, RealmRng.STREAM_WG_HEIGHT, (x0 + 1) * 131 + z0, 1, 0, 1000)
	var v01 := RealmRng.draw_int_range(world_seed, salt, RealmRng.STREAM_WG_HEIGHT, x0 * 131 + (z0 + 1), 1, 0, 1000)
	var v11 := RealmRng.draw_int_range(world_seed, salt, RealmRng.STREAM_WG_HEIGHT, (x0 + 1) * 131 + (z0 + 1), 1, 0, 1000)
	var top := (v00 * (100 - fx) + v10 * fx) / 100
	var bot := (v01 * (100 - fx) + v11 * fx) / 100
	return (top * (100 - fz) + bot * fz) / 100


func _generate_fallback_world() -> void:
	for gz in GRID_H:
		for gx in GRID_W:
			var idx := cell_index(gx, gz)
			var dx := gx - 32
			var dz := gz - 32
			var is_land := 1 if (dx * dx + dz * dz <= 720) else 0
			land_grid[idx] = is_land
			var b_pair := _assign_cell_biome_and_elevation(gx, gz, is_land, (gx / 8 + gz / 8) % 6 + 1)
			biome_idx_grid[idx] = int(b_pair[0])
			elevation_grid[idx] = int(b_pair[1])
			vantage_grid[idx] = 1 if (is_land == 1 and int(b_pair[1]) >= HILLTOP_ELEVATION_M) else 0
	var s1 := _alloc_id64(0, RealmRng.STREAM_WG_SITE_FOUNDING, 1, 1)
	var s2 := _alloc_id64(0, RealmRng.STREAM_WG_SITE_FOUNDING, 1, 2)
	settlements[s1] = {"id": s1, "name": "Harrow Ford", "gx": 26, "gz": 26, "tier": 3, "population": 920, "owner": 0, "is_capital": true, "biome_id": biome_id_at(26, 26), "elevation_m": int(elevation_grid[cell_index(26, 26)])}
	settlements[s2] = {"id": s2, "name": "Alderkeep", "gx": 40, "gz": 36, "tier": 2, "population": 480, "owner": 0, "is_capital": false, "biome_id": biome_id_at(40, 36), "elevation_m": int(elevation_grid[cell_index(40, 36)])}
	road_links.append([s1, s2])


## Places canonical POIs from `PoiRegistry` + Watchtower Vantage Cairns across land tiles.
func _place_canonical_landmarks(reg: PoiRegistry) -> void:
	var priority_pois: Array[String] = [
		"mirage_shrine",
		"woodcutters_camp",
		"charcoal_burners_clearing",
		"sand_swallowed_caravan",
		"roadside_shrine",
		"standing_stones",
		"old_watchtower",
		"ancient_bridge",
		"hermits_hut",
		"abandoned_mill",
		"sunken_barrow",
		"pilgrims_well",
		"abandoned_quarry",
		"ruined_keep",
		"beacon_hill",
		"monolith_ring",
	]
	var selected_pois: Array[String] = []
	for pid: String in priority_pois:
		if reg.has_poi(StringName(pid)) and not (pid in selected_pois):
			selected_pois.append(pid)
	var all_keys := _sorted_str_keys(reg.catalogue)
	for pk: String in all_keys:
		if selected_pois.size() >= 20:
			break
		if not (pk in selected_pois):
			selected_pois.append(pk)

	# Collect land cells ordered deterministically; place first landmark on highest vantage peak!
	var land_cells: Array[Vector2i] = []
	var best_peak := Vector2i(22, 20)
	var best_elev := -1
	for gz in range(4, GRID_H - 4):
		for gx in range(4, GRID_W - 4):
			var idx := cell_index(gx, gz)
			if land_grid[idx] == 1:
				land_cells.append(Vector2i(gx, gz))
				if elevation_grid[idx] > best_elev:
					best_elev = elevation_grid[idx]
					best_peak = Vector2i(gx, gz)

	if land_cells.is_empty():
		return

	var placed_pts: Array[Vector2i] = []
	for i in selected_pois.size():
		var pid := selected_pois[i]
		var contract: Dictionary = reg.get_poi_contract(StringName(pid))
		var disp_name := String(contract.get("name", pid.replace("_", " ").capitalize()))
		var placement := String(contract.get("placement", "wild"))
		var pt := best_peak
		var is_watchtower := (i == 0 or pid.find("watchtower") >= 0 or pid.find("beacon") >= 0)

		if i == 0:
			pt = best_peak
			# Elevate summit watchtower cairn cleanly so it is ALWAYS a guaranteed +60% vantage!
			var pidx := cell_index(pt.x, pt.y)
			elevation_grid[pidx] = maxi(int(elevation_grid[pidx]), 560)
			vantage_grid[pidx] = 1
		else:
			# Pick a well-spaced land tile deterministically via RealmRng
			var found := false
			for attempt in 48:
				var pick_i := RealmRng.draw_int_range(world_seed, 900 + i, RealmRng.STREAM_WG_POI, attempt, i, 0, land_cells.size() - 1)
				var cand: Vector2i = land_cells[pick_i]
				var ok_space := true
				for prev: Vector2i in placed_pts:
					if absi(cand.x - prev.x) + absi(cand.y - prev.y) < 8:
						ok_space = false
						break
				if ok_space:
					pt = cand
					found = true
					break
			if not found:
				pt = land_cells[(i * 137) % land_cells.size()]
			if is_watchtower:
				var widx := cell_index(pt.x, pt.y)
				elevation_grid[widx] = maxi(int(elevation_grid[widx]), 480)
				vantage_grid[widx] = 1

		placed_pts.append(pt)
		var lid := _alloc_id64(0, RealmRng.STREAM_WG_POI, 77, i + 1)
		var cidx := cell_index(pt.x, pt.y)
		landmarks[lid] = {
			"landmark_id": lid,
			"poi_id": pid,
			"codex_entry_id": "poi:%s" % pid,
			"name": disp_name,
			"placement": placement,
			"gx": pt.x,
			"gz": pt.y,
			"biome_id": biome_id_at(pt.x, pt.y),
			"elevation_m": int(elevation_grid[cidx]),
			"is_watchtower": is_watchtower,
			"sketch_value_cp": 55 if is_watchtower else 45,
		}


func biome_id_at(gx: int, gz: int) -> String:
	if not in_bounds(gx, gz):
		return "temperate_meadow"
	var idx := cell_index(gx, gz)
	if land_grid[idx] == 0:
		return "lakeland"
	var bi := int(biome_idx_grid[idx])
	if bi >= 0 and bi < biome_palette_ids.size():
		return biome_palette_ids[bi]
	return "temperate_meadow"


func elevation_at(gx: int, gz: int) -> int:
	if not in_bounds(gx, gz):
		return 0
	return int(elevation_grid[cell_index(gx, gz)])


func is_watchtower_or_hilltop(gx: int, gz: int) -> bool:
	if not in_bounds(gx, gz):
		return false
	var idx := cell_index(gx, gz)
	return vantage_grid[idx] == 1 or int(elevation_grid[idx]) >= HILLTOP_ELEVATION_M


## Returns a guaranteed hilltop/watchtower vantage coordinate and a guaranteed low valley coordinate
## on land so tests, scenarios, and gameplay can query exact topographic anchors.
func find_vantage_and_valley_coords() -> Dictionary:
	var best_hi := Vector2i(22, 20)
	var best_hi_e := -1
	var best_lo := Vector2i(42, 38)
	var best_lo_e := 999999
	for gz in range(6, GRID_H - 6):
		for gx in range(6, GRID_W - 6):
			var idx := cell_index(gx, gz)
			if land_grid[idx] == 0:
				continue
			var e := int(elevation_grid[idx])
			if vantage_grid[idx] == 1 and e > best_hi_e:
				best_hi_e = e
				best_hi = Vector2i(gx, gz)
			if vantage_grid[idx] == 0 and e < best_lo_e and e <= VALLEY_ELEVATION_M:
				best_lo_e = e
				best_lo = Vector2i(gx, gz)
	if best_lo_e == 999999:
		# Fallback: lowest land cell
		for gz in range(6, GRID_H - 6):
			for gx in range(6, GRID_W - 6):
				var idx := cell_index(gx, gz)
				if land_grid[idx] == 1 and int(elevation_grid[idx]) < best_lo_e:
					best_lo_e = int(elevation_grid[idx])
					best_lo = Vector2i(gx, gz)
	return {
		"vantage": best_hi,
		"vantage_elev_m": best_hi_e,
		"valley": best_lo,
		"valley_elev_m": best_lo_e,
	}


# ==============================================================================
# Per-Slot Lifecycle & Authoritative Slot-Scoped Command Entry Point
# ==============================================================================

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 150,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false)):
		return {"ok": false, "error": "slot_already_active"}

	var fog := PackedByteArray()
	fog.resize(TOTAL_CELLS)
	fog.fill(FOG_UNEXPLORED)

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": display_name.strip_edges(),
		"culture_id": culture_id.strip_edges().to_lower(),
		"coin_cp": maxi(0, start_coin_cp),
		"pos_x": GRID_W / 2,
		"pos_z": GRID_H / 2,
		"last_sight_radius_tenths": BASE_SIGHT_RADIUS_TENTHS,
		"last_elevation_m": elevation_at(GRID_W / 2, GRID_H / 2),
		"last_vantage_bps": NORMAL_VANTAGE_BPS,
		"last_weather_bps": get_weather_visibility_mult_bps(),
		"fog_grid": fog,
		"charted_cells": 0,
		"rumored_cells": 0,
		"steps_taken": 0,
		"pins": {},                     # int pin_id ($i64) -> pin Dictionary
		"sketches": {},                 # int landmark_id ($i64) -> sketch Dictionary
		"discovered_biomes": {},        # String biome_id -> int tick
		"discovered_pois": {},          # String poi_id -> int tick
		"discovered_settlements": {},   # String str(sid) -> int tick
		"discovered_landmarks": {},     # String str(lid) -> int tick
		"bound_folio_ids": [],          # Array[int] ($i64)
		"shared_events": [],            # Array[Dictionary]
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	if codex_model != null and WorldCodexModel.is_valid_slot(player_slot) and not codex_model.has_slot(player_slot):
		codex_model.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl: int in _sorted_int_keys(slots):
		if is_slot_active(sl):
			out.append(sl)
	return out


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	var raw: Dictionary = slots[player_slot]
	var out := {}
	for k in raw.keys():
		if String(k) == "fog_grid":
			out["fog_grid"] = (raw["fog_grid"] as PackedByteArray).duplicate()
		elif raw[k] is Dictionary:
			out[k] = (raw[k] as Dictionary).duplicate(true)
		elif raw[k] is Array:
			out[k] = (raw[k] as Array).duplicate(true)
		else:
			out[k] = raw[k]
	out["coverage_bps"] = get_coverage_bps(player_slot)
	out["coverage_pct"] = float(int(out["coverage_bps"])) / 100.0
	return out


@warning_ignore("integer_division")
func get_coverage_bps(player_slot: int) -> int:
	if not slots.has(player_slot):
		return 0
	var c := int((slots[player_slot] as Dictionary).get("charted_cells", 0))
	return (c * BPS_MAX) / TOTAL_CELLS


func get_fog_cell(player_slot: int, gx: int, gz: int) -> int:
	if not slots.has(player_slot) or not in_bounds(gx, gz):
		return FOG_UNEXPLORED
	var fog: PackedByteArray = (slots[player_slot] as Dictionary)["fog_grid"]
	return int(fog[cell_index(gx, gz)])


## Authoritative slot-scoped CommandOps entry point.
func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	match op:
		&"carto_explore_step":
			return explore_step(player_slot, int(args["x"]), int(args["z"]), args)
		&"carto_place_pin":
			return place_pin(
				player_slot,
				int(args["x"]),
				int(args["z"]),
				String(args["pin_type"]),
				String(args["label"]),
				String(args.get("note", ""))
			)
		&"carto_remove_pin":
			return remove_pin(player_slot, int(args["pin_id"]))
		&"carto_sketch_landmark":
			return sketch_landmark(player_slot, int(args["landmark_id"]))
		&"carto_bind_trade_map":
			return bind_trade_map(player_slot, String(args["region_title"]), ledger)
		&"carto_share_charts":
			return share_charts(player_slot, int(args["to_slot"]))
		_:
			return {"ok": false, "error": "unknown_cartography_op:%s" % String(op)}


# ==============================================================================
# 1. Dynamic Sight Radius & Fog-of-War Exploration Step (`carto_explore_step`)
# ==============================================================================

## Pure fixed-point integer sight radius computation (tenths of grid tiles).
## Watchtower/hilltop vantage = +60% (16000 bps); `fog`/`blizzard` = -50% (5000 bps).
@warning_ignore("integer_division")
func compute_sight_radius_tenths(gx: int, gz: int, opts: Dictionary = {}) -> Dictionary:
	var elev_m := int(opts.get("elevation_override_m", elevation_at(gx, gz)))
	var vantage_mode := String(opts.get("vantage", "")).strip_edges().to_lower()
	var on_watchtower := is_watchtower_or_hilltop(gx, gz)

	var vantage_bps := NORMAL_VANTAGE_BPS
	var vantage_label := "Valley / Lowland"
	if vantage_mode == "watchtower" or vantage_mode == "hilltop" or (vantage_mode == "" and (on_watchtower or elev_m >= HILLTOP_ELEVATION_M)):
		vantage_bps = WATCHTOWER_VANTAGE_BPS
		vantage_label = "Watchtower / Hilltop (+60%)"
	elif vantage_mode == "valley" or elev_m <= VALLEY_ELEVATION_M:
		vantage_bps = NORMAL_VANTAGE_BPS
		vantage_label = "Valley Floor (1.0x)"
	else:
		# Smooth integer elevation climb bonus between valley and hilltop (10000..14500 bps)
		var span := maxi(1, HILLTOP_ELEVATION_M - VALLEY_ELEVATION_M)
		var prog := clampi(elev_m - VALLEY_ELEVATION_M, 0, span)
		vantage_bps = NORMAL_VANTAGE_BPS + (prog * 4500) / span
		vantage_label = "Upland Ridge"

	var w_state := String(opts.get("weather_override", weather_state)).strip_edges().to_lower()
	var weather_bps := int(WEATHER_VISIBILITY_BPS.get(w_state, get_weather_visibility_mult_bps()))
	if not opts.has("weather_override") and weather_visibility_m <= 80 and weather_bps > 5000:
		weather_bps = 5000

	var eff_r := (BASE_SIGHT_RADIUS_TENTHS * vantage_bps * weather_bps) / (BPS_MAX * BPS_MAX)
	eff_r = clampi(eff_r, 15, 140)
	var rumor_r := eff_r + RUMOR_HALO_EXTRA_TENTHS

	return {
		"base_radius_tenths": BASE_SIGHT_RADIUS_TENTHS,
		"elevation_m": elev_m,
		"vantage_bps": vantage_bps,
		"vantage_label": vantage_label,
		"weather_state": w_state,
		"weather_bps": weather_bps,
		"sight_radius_tenths": eff_r,
		"sight_radius_m": (eff_r * TILE_METERS) / 10,
		"rumor_radius_tenths": rumor_r,
	}


## Moves `player_slot` to `(gx, gz)`, reveals circular fog-of-war modulated by elevation/watchtower
## vantage & WeatherClimateSim visibility, and automatically unveils newly reached biomes, POIs,
## and settlements into `NoticeFeed` + `WorldCodexModel`!
@warning_ignore("integer_division")
func explore_step(player_slot: int, gx: int, gz: int, opts: Dictionary = {}) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not in_bounds(gx, gz):
		return {"ok": false, "error": "coordinates_out_of_bounds", "x": gx, "z": gz}

	var sl: Dictionary = slots[player_slot]
	var fog: PackedByteArray = sl["fog_grid"]
	current_tick += 1

	var sight := compute_sight_radius_tenths(gx, gz, opts)
	var r_t := int(sight["sight_radius_tenths"])
	var rum_t := int(sight["rumor_radius_tenths"])
	var r_sq := r_t * r_t
	var rum_sq := rum_t * rum_t
	var box_r := (rum_t + 9) / 10

	var newly_charted := 0
	var newly_rumored := 0
	var charted_now := 0
	var touched_biomes := {}

	var min_z := maxi(0, gz - box_r)
	var max_z := mini(GRID_H - 1, gz + box_r)
	var min_x := maxi(0, gx - box_r)
	var max_x := mini(GRID_W - 1, gx + box_r)

	for cz in range(min_z, max_z + 1):
		var dz10 := (cz - gz) * 10
		var dz2 := dz10 * dz10
		var row_off := cz * GRID_W
		for cx in range(min_x, max_x + 1):
			var dx10 := (cx - gx) * 10
			var d2 := dx10 * dx10 + dz2
			var idx := row_off + cx
			var cur := int(fog[idx])
			if d2 <= r_sq:
				charted_now += 1
				if cur != FOG_CHARTED:
					fog[idx] = FOG_CHARTED
					newly_charted += 1
					if cur == FOG_RUMORED:
						sl["rumored_cells"] = maxi(0, int(sl["rumored_cells"]) - 1)
					sl["charted_cells"] = int(sl["charted_cells"]) + 1
				if land_grid[idx] == 1:
					touched_biomes[biome_id_at(cx, cz)] = true
			elif d2 <= rum_sq:
				if cur == FOG_UNEXPLORED:
					fog[idx] = FOG_RUMORED
					newly_rumored += 1
					sl["rumored_cells"] = int(sl["rumored_cells"]) + 1

	sl["pos_x"] = gx
	sl["pos_z"] = gz
	sl["last_sight_radius_tenths"] = r_t
	sl["last_elevation_m"] = int(sight["elevation_m"])
	sl["last_vantage_bps"] = int(sight["vantage_bps"])
	sl["last_weather_bps"] = int(sight["weather_bps"])
	sl["steps_taken"] = int(sl["steps_taken"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Discover newly entered biomes, landmarks/POIs & settlements -> NoticeFeed + WorldCodexModel!
	var new_biomes: Array[String] = []
	var new_pois: Array[Dictionary] = []
	var new_settlements: Array[Dictionary] = []
	var codex_unlocked: Array[String] = []

	var quiet := bool(opts.get("quiet", false))      # the survey a slot starts with is not news he walked to
	var disc_biomes: Dictionary = sl["discovered_biomes"]
	for bid: String in _sorted_str_keys(touched_biomes):
		if not disc_biomes.has(bid):
			disc_biomes[bid] = current_tick
			new_biomes.append(bid)
			if codex_model != null:
				var cres := codex_model.discover_entry(
					player_slot, "biome:" + bid, "cartography_exploration", current_tick, WorldCodexModel.CHAPTER_BIOMES
				)
				if bool(cres.get("ok", false)) and not bool(cres.get("already_discovered", false)):
					codex_unlocked.append(String(cres["entry_id"]))
			if not quiet:
				_emit_discovery_toast(player_slot, 0, "New country on your map: %s." % bid.replace("_", " "))

	var disc_lms: Dictionary = sl["discovered_landmarks"]
	var disc_pois: Dictionary = sl["discovered_pois"]
	for lid: int in _sorted_int_keys(landmarks):
		var lm: Dictionary = landmarks[lid]
		var lx := int(lm["gx"])
		var lz := int(lm["gz"])
		if int(fog[cell_index(lx, lz)]) == FOG_CHARTED and not disc_lms.has(str(lid)):
			disc_lms[str(lid)] = current_tick
			var poi_slug := String(lm["poi_id"])
			disc_pois[poi_slug] = current_tick
			new_pois.append(lm.duplicate(true))
			if codex_model != null:
				var pres := codex_model.discover_entry(
					player_slot, "poi:" + poi_slug, "cartography_exploration", current_tick, WorldCodexModel.CHAPTER_LANDMARKS
				)
				if bool(pres.get("ok", false)) and not bool(pres.get("already_discovered", false)):
					codex_unlocked.append(String(pres["entry_id"]))
			if not quiet:
				_emit_discovery_toast(player_slot, 0, "You have found %s. It is marked on your map." % String(lm["name"]))

	var disc_setls: Dictionary = sl["discovered_settlements"]
	for sid: int in _sorted_int_keys(settlements):
		var st_d: Dictionary = settlements[sid]
		var sx := int(st_d["gx"])
		var sz := int(st_d["gz"])
		if int(fog[cell_index(sx, sz)]) == FOG_CHARTED and not disc_setls.has(str(sid)):
			disc_setls[str(sid)] = current_tick
			new_settlements.append(st_d.duplicate(true))
			var owner_id := int(st_d.get("owner", 0))
			if codex_model != null and owner_id != 0:
				var hres := codex_model.discover_entry(
					player_slot, "heraldry:realm_%d" % owner_id, "cartography_exploration", current_tick, WorldCodexModel.CHAPTER_HERALDRY
				)
				if bool(hres.get("ok", false)) and not bool(hres.get("already_discovered", false)):
					codex_unlocked.append(String(hres["entry_id"]))
			if not quiet:
				_emit_discovery_toast(player_slot, sid, "%s is on your map now. Some %d souls live there." % [
					String(st_d["name"]), int(st_d.get("population", 0))
				])

	command_history.append({
		"op": "carto_explore_step",
		"player_slot": player_slot,
		"x": gx,
		"z": gz,
		"sight_radius_tenths": r_t,
		"newly_charted": newly_charted,
		"tick": current_tick,
	})

	return {
		"ok": true,
		"player_slot": player_slot,
		"x": gx,
		"z": gz,
		"sight": sight,
		"cells_in_sight": charted_now,
		"newly_charted": newly_charted,
		"newly_rumored": newly_rumored,
		"total_charted": int(sl["charted_cells"]),
		"coverage_bps": get_coverage_bps(player_slot),
		"new_biomes": new_biomes,
		"new_landmarks": new_pois,
		"new_settlements": new_settlements,
		"codex_unlocked": codex_unlocked,
	}


## Marks a distant region as `RUMORED` (1) without revealing full detail or downgrading `CHARTED` (2).
func add_rumored_area(player_slot: int, cx: int, cz: int, radius_tiles: int = 5) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not in_bounds(cx, cz):
		return {"ok": false, "error": "coordinates_out_of_bounds"}
	var sl: Dictionary = slots[player_slot]
	var fog: PackedByteArray = sl["fog_grid"]
	var r := clampi(radius_tiles, 1, 16)
	var r2 := r * r
	var added := 0
	for gz in range(maxi(0, cz - r), mini(GRID_H - 1, cz + r) + 1):
		var dz := gz - cz
		for gx in range(maxi(0, cx - r), mini(GRID_W - 1, cx + r) + 1):
			var dx := gx - cx
			if dx * dx + dz * dz <= r2:
				var idx := cell_index(gx, gz)
				if fog[idx] == FOG_UNEXPLORED:
					fog[idx] = FOG_RUMORED
					sl["rumored_cells"] = int(sl["rumored_cells"]) + 1
					added += 1
	return {"ok": true, "newly_rumored": added}


# ==============================================================================
# 2. Custom Map Pins & Surveyor's Compass Telemetry
# ==============================================================================

func place_pin(
	player_slot: int,
	gx: int,
	gz: int,
	pin_type: String,
	label: String,
	note: String = ""
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not in_bounds(gx, gz):
		return {"ok": false, "error": "coordinates_out_of_bounds"}
	var pt := pin_type.strip_edges().to_lower()
	if not (pt in PIN_TYPES):
		return {"ok": false, "error": "invalid_pin_type:%s" % pin_type}
	var clean_lbl := label.strip_edges()
	if clean_lbl == "":
		return {"ok": false, "error": "empty_pin_label"}
	if clean_lbl.length() > 48:
		clean_lbl = clean_lbl.substr(0, 48)

	var sl: Dictionary = slots[player_slot]
	current_tick += 1
	var pid := _alloc_id64(player_slot, RealmRng.STREAM_TRV_NEWS, 31, next_pin_seq)
	next_pin_seq += 1

	var rec := {
		"pin_id": pid,
		"owner_slot": player_slot,
		"x": gx,
		"z": gz,
		"pin_type": pt,
		"label": clean_lbl,
		"note": note.strip_edges().substr(0, 120),
		"biome_id": biome_id_at(gx, gz),
		"elevation_m": elevation_at(gx, gz),
		"created_tick": current_tick,
	}
	(sl["pins"] as Dictionary)[pid] = rec
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "carto_place_pin",
		"player_slot": player_slot,
		"pin_id": pid,
		"pin_type": pt,
		"x": gx,
		"z": gz,
		"tick": current_tick,
	})
	return {"ok": true, "pin_id": pid, "pin": rec.duplicate(true)}


func remove_pin(player_slot: int, pin_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	var pins: Dictionary = sl["pins"]
	if not pins.has(pin_id):
		return {"ok": false, "error": "pin_not_found"}
	pins.erase(pin_id)
	current_tick += 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	command_history.append({
		"op": "carto_remove_pin",
		"player_slot": player_slot,
		"pin_id": pin_id,
		"tick": current_tick,
	})
	return {"ok": true, "pin_id": pin_id}


func list_pins(player_slot: int, pin_type_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not slots.has(player_slot):
		return out
	var pins: Dictionary = (slots[player_slot] as Dictionary)["pins"]
	var filt := pin_type_filter.strip_edges().to_lower()
	for pid: int in _sorted_int_keys(pins):
		var rec: Dictionary = pins[pid]
		if filt != "" and String(rec["pin_type"]) != filt:
			continue
		out.append(rec.duplicate(true))
	return out


## Pure fixed-point integer Surveyor's Compass bearing & distance telemetry from player's position.
@warning_ignore("integer_division")
func query_compass(player_slot: int, target_x: int, target_z: int, target_label: String = "") -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not in_bounds(target_x, target_z):
		return {"ok": false, "error": "coordinates_out_of_bounds"}
	var sl: Dictionary = slots[player_slot]
	var px := int(sl["pos_x"])
	var pz := int(sl["pos_z"])
	var dx := target_x - px
	var dz := target_z - pz
	var dist_tenths := _isqrt((dx * 10) * (dx * 10) + (dz * 10) * (dz * 10))
	var dist_m := (dist_tenths * TILE_METERS) / 10
	var bearing := compute_bearing_deg(dx, dz)
	var card := cardinal_from_deg(bearing)
	var cur_elev := elevation_at(px, pz)
	var tgt_elev := elevation_at(target_x, target_z)
	return {
		"ok": true,
		"player_slot": player_slot,
		"from_x": px,
		"from_z": pz,
		"target_x": target_x,
		"target_z": target_z,
		"target_label": target_label,
		"bearing_deg": bearing,
		"cardinal": card,
		"distance_tiles_tenths": dist_tenths,
		"distance_m": dist_m,
		"manhattan_tiles": absi(dx) + absi(dz),
		"elevation_delta_m": tgt_elev - cur_elev,
		"target_fog_state": get_fog_cell(player_slot, target_x, target_z),
		"weather_state": weather_state,
		"sight_radius_tenths": int(sl["last_sight_radius_tenths"]),
	}


func query_compass_to_pin(player_slot: int, pin_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var pins: Dictionary = (slots[player_slot] as Dictionary)["pins"]
	if not pins.has(pin_id):
		return {"ok": false, "error": "pin_not_found"}
	var p: Dictionary = pins[pin_id]
	var res := query_compass(player_slot, int(p["x"]), int(p["z"]), String(p["label"]))
	res["pin_id"] = pin_id
	res["pin_type"] = String(p["pin_type"])
	return res


# ==============================================================================
# 3. Landmark Sketching (`carto_sketch_landmark`)
# ==============================================================================

func sketch_landmark(player_slot: int, landmark_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not landmarks.has(landmark_id):
		return {"ok": false, "error": "unknown_landmark_id"}

	var sl: Dictionary = slots[player_slot]
	var lm: Dictionary = landmarks[landmark_id]
	var lx := int(lm["gx"])
	var lz := int(lm["gz"])
	var fog: PackedByteArray = sl["fog_grid"]

	# Negative control: cannot sketch an uncharted landmark hidden in Fog of War!
	if int(fog[cell_index(lx, lz)]) != FOG_CHARTED:
		return {"ok": false, "error": "landmark_not_charted", "landmark_id": landmark_id}

	var sketches: Dictionary = sl["sketches"]
	if sketches.has(landmark_id):
		return {"ok": false, "error": "landmark_already_sketched", "landmark_id": landmark_id}

	current_tick += 1
	var sk_id := _alloc_id64(player_slot, RealmRng.STREAM_CNT_TEXT, 44, next_sketch_seq)
	next_sketch_seq += 1
	var sk_rec := {
		"sketch_id": sk_id,
		"landmark_id": landmark_id,
		"poi_id": String(lm["poi_id"]),
		"name": String(lm["name"]),
		"gx": lx,
		"gz": lz,
		"biome_id": String(lm["biome_id"]),
		"elevation_m": int(lm["elevation_m"]),
		"weather_state": weather_state,
		"bonus_cp": int(lm.get("sketch_value_cp", 45)),
		"sketched_tick": current_tick,
	}
	sketches[landmark_id] = sk_rec
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Ensure WorldCodexModel entry unlocked & NoticeFeed records the field sketch
	if codex_model != null:
		codex_model.discover_entry(
			player_slot, String(lm["codex_entry_id"]), "cartography_field_sketch", current_tick, WorldCodexModel.CHAPTER_LANDMARKS
		)
	_emit_discovery_toast(player_slot, 0, "Landmark Sketched: %s (+%d cp folio value)!" % [
		String(lm["name"]), int(sk_rec["bonus_cp"])
	])

	command_history.append({
		"op": "carto_sketch_landmark",
		"player_slot": player_slot,
		"landmark_id": landmark_id,
		"sketch_id": sk_id,
		"tick": current_tick,
	})
	return {"ok": true, "sketch_id": sk_id, "sketch": sk_rec.duplicate(true)}


# ==============================================================================
# 4. Charted Trade-Map Folio Crafting (`carto_bind_trade_map`) & Selling
# ==============================================================================

@warning_ignore("integer_division")
static func classify_folio_grade(coverage_bps: int, sketch_count: int) -> String:
	if coverage_bps >= 8500 or (coverage_bps >= 6500 and sketch_count >= 5):
		return "Royal Illuminated Atlas"
	if coverage_bps >= 5000 or (coverage_bps >= 3500 and sketch_count >= 3):
		return "Master Atlas Folio"
	if coverage_bps >= 2000 or sketch_count >= 2:
		return "Surveyor's Folio"
	return "Field Survey Sketch"


@warning_ignore("integer_division")
func compute_trade_map_valuation(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	var cov_bps := get_coverage_bps(player_slot)
	var sk_map: Dictionary = sl["sketches"]
	var sk_bonus := 0
	for lid: int in _sorted_int_keys(sk_map):
		sk_bonus += int((sk_map[lid] as Dictionary).get("bonus_cp", 45))
	var n_sketches := sk_map.size()
	var n_pois := (sl["discovered_pois"] as Dictionary).size()
	var n_setls := (sl["discovered_settlements"] as Dictionary).size()
	var n_biomes := (sl["discovered_biomes"] as Dictionary).size()

	var cov_cp := 40 + (cov_bps * 480) / BPS_MAX
	var disc_cp := n_pois * 14 + n_setls * 18 + n_biomes * 10
	var total_cp := cov_cp + sk_bonus + disc_cp
	var grade := classify_folio_grade(cov_bps, n_sketches)
	return {
		"ok": true,
		"coverage_bps": cov_bps,
		"coverage_pct": float(cov_bps) / 100.0,
		"charted_cells": int(sl["charted_cells"]),
		"sketched_count": n_sketches,
		"discovered_pois": n_pois,
		"discovered_settlements": n_setls,
		"discovered_biomes": n_biomes,
		"coverage_cp": cov_cp,
		"sketch_bonus_cp": sk_bonus,
		"discovery_bonus_cp": disc_cp,
		"total_value_cp": total_cp,
		"quality_grade": grade,
	}


## `carto_bind_trade_map`: Binds a sellable `$i64` Charted Region Map Folio into `ItemLedger`
## priced proportionally to % of region charted + sketched landmarks!
## Strictly rejects blank maps (< 5.00% coverage) with `"insufficient_chart_coverage"`.
@warning_ignore("integer_division")
func bind_trade_map(
	player_slot: int,
	region_title: String,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var clean_title := region_title.strip_edges()
	if clean_title == "":
		clean_title = "Charted Frontier Folio"

	var val := compute_trade_map_valuation(player_slot)
	var cov_bps := int(val["coverage_bps"])
	if cov_bps < MIN_TRADE_MAP_COVERAGE_BPS:
		return {
			"ok": false,
			"error": "insufficient_chart_coverage",
			"coverage_bps": cov_bps,
			"min_required_bps": MIN_TRADE_MAP_COVERAGE_BPS,
		}

	var sl: Dictionary = slots[player_slot]
	current_tick += 1
	var folio_id := _alloc_id64(player_slot, RealmRng.STREAM_ECO_TRADE, 55, next_folio_seq)
	next_folio_seq += 1

	var total_cp := int(val["total_value_cp"])
	var grade := String(val["quality_grade"])
	var sk_cnt := int(val["sketched_count"])
	var cov_whole := cov_bps / 100
	var cov_frac := cov_bps % 100
	var display_name := "%s: %s (%d.%02d%% Charted)" % [grade, clean_title, cov_whole, cov_frac]
	var fog_digest := _hash_fog_grid(sl["fog_grid"] as PackedByteArray)

	# Mint sellable promoted `$i64` Charted Region Map Folio directly into canonical ItemLedger!
	var ledger_item_id := 0
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ledger_item_id = ledger._alloc_item_id(player_slot)
		var loot_row := {
			"display_name": display_name,
			"folio_id": folio_id,
			"region_title": clean_title,
			"quality_grade": grade,
			"coverage_bps": cov_bps,
			"sketched_landmarks": sk_cnt,
			"discovered_pois": int(val["discovered_pois"]),
			"discovered_settlements": int(val["discovered_settlements"]),
			"fog_digest": fog_digest,
			"tags": ["cartography", "trade_map", "map_folio", "sellable"],
			"uses": ["trade", "navigation", "guild_archive"],
			"doc": "Hand-illuminated %s of %s (%d.%02d%% charted, %d sketched landmarks, %d towns). Worth %d cp." % [
				grade, clean_title, cov_whole, cov_frac, sk_cnt, int(val["discovered_settlements"]), total_cp
			],
			"value": float(total_cp),
		}
		var item := ItemModel.create_loot_unique(ledger_item_id, "carto_trade_map_folio", loot_row, {
			"world_seed": world_seed,
			"maker_id": int(sl["person_id"]),
			"maker_name": String(sl["name"]),
			"origin_settlement": "Surveyor's Guild",
			"display_name": display_name,
			"weight_kg": 0.35,
			"volume_l": 0.45,
			"year": current_year,
			"tick": maxi(current_tick, ledger.current_tick),
			"owner_of_record": int(sl["person_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": clean_title,
		})
		item.promote(
			"cartography_folio:%s" % grade.to_lower().replace(" ", "_"),
			maxi(current_tick, ledger.current_tick),
			current_year,
			int(sl["person_id"]),
			String(sl["name"]),
			clean_title
		)
		item.record_event(
			"named",
			maxi(current_tick, ledger.current_tick),
			current_year,
			int(sl["person_id"]),
			String(sl["name"]),
			clean_title,
			"Bound %s (%d.%02d%% charted, %d sketches, appraised %d cp)" % [
				grade, cov_whole, cov_frac, sk_cnt, total_cp
			]
		)
		(ldst["items"] as Dictionary)[ledger_item_id] = item
		ledger._track_promotion(ldst, ledger_item_id)
		ledger._recompute_encumbrance(ldst)

	var frec := {
		"folio_id": folio_id,
		"ledger_item_id": ledger_item_id,
		"author_slot": player_slot,
		"author_name": String(sl["name"]),
		"region_title": clean_title,
		"display_name": display_name,
		"quality_grade": grade,
		"coverage_bps": cov_bps,
		"charted_cells": int(val["charted_cells"]),
		"sketched_count": sk_cnt,
		"discovered_pois": int(val["discovered_pois"]),
		"discovered_settlements": int(val["discovered_settlements"]),
		"discovered_biomes": int(val["discovered_biomes"]),
		"value_cp": total_cp,
		"fog_digest": fog_digest,
		"bound_tick": current_tick,
		"sold": false,
		"sold_tick": 0,
	}
	bound_folios[folio_id] = frec
	(sl["bound_folio_ids"] as Array).append(folio_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	_emit_discovery_toast(player_slot, 0, "Bound %s — Appraised at %d cp!" % [display_name, total_cp])

	command_history.append({
		"op": "carto_bind_trade_map",
		"player_slot": player_slot,
		"folio_id": folio_id,
		"ledger_item_id": ledger_item_id,
		"coverage_bps": cov_bps,
		"value_cp": total_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"folio_id": folio_id,
		"ledger_item_id": ledger_item_id,
		"value_cp": total_cp,
		"folio": frec.duplicate(true),
	}


## Sells a bound Charted Region Map Folio to a merchant/guild, crediting coin & locking against double-sale!
func sell_trade_map(player_slot: int, folio_id: int, ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not bound_folios.has(folio_id):
		return {"ok": false, "error": "unknown_folio_id"}
	var frec: Dictionary = bound_folios[folio_id]
	if int(frec["author_slot"]) != player_slot:
		return {"ok": false, "error": "not_folio_owner"}
	if bool(frec["sold"]):
		return {"ok": false, "error": "folio_already_sold"}

	var sl: Dictionary = slots[player_slot]
	current_tick += 1
	var paid_cp := int(frec["value_cp"])
	frec["sold"] = true
	frec["sold_tick"] = current_tick
	sl["coin_cp"] = int(sl["coin_cp"]) + paid_cp

	var liid := int(frec["ledger_item_id"])
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ldst["coin"] = int(ldst["coin"]) + paid_cp
		if liid != 0 and (ldst["items"] as Dictionary).has(liid):
			(ldst["items"] as Dictionary).erase(liid)
			(ldst["promoted_item_ids"] as Array).erase(liid)
			ledger._recompute_encumbrance(ldst)

	return {
		"ok": true,
		"folio_id": folio_id,
		"coin_paid_cp": paid_cp,
		"new_coin_cp": int(sl["coin_cp"]),
	}


# ==============================================================================
# 5. Co-op Map Sharing (`carto_share_charts`: Union Merge Preserving Private Pins!)
# ==============================================================================

## Copies `from_slot`'s charted & rumored cells into `to_slot` via monotonic union merge (`max`),
## strictly preserving `to_slot`'s existing charted tiles, private custom pins, and private discoveries!
func share_charts(from_slot: int, to_slot: int) -> Dictionary:
	if not is_slot_active(from_slot):
		return {"ok": false, "error": "inactive_source_slot"}
	if not is_slot_active(to_slot):
		return {"ok": false, "error": "inactive_target_slot"}
	if from_slot == to_slot:
		return {"ok": false, "error": "cannot_share_with_self"}

	var src: Dictionary = slots[from_slot]
	var dst: Dictionary = slots[to_slot]
	var src_fog: PackedByteArray = src["fog_grid"]
	var dst_fog: PackedByteArray = dst["fog_grid"]
	current_tick += 1

	var newly_charted := 0
	var newly_rumored := 0
	var total_charted := 0
	var total_rumored := 0

	for i in TOTAL_CELLS:
		var sv := int(src_fog[i])
		var dv := int(dst_fog[i])
		var nv := maxi(dv, sv)
		if nv != dv:
			dst_fog[i] = nv
			if nv == FOG_CHARTED:
				newly_charted += 1
			elif nv == FOG_RUMORED:
				newly_rumored += 1
		if nv == FOG_CHARTED:
			total_charted += 1
		elif nv == FOG_RUMORED:
			total_rumored += 1

	dst["charted_cells"] = total_charted
	dst["rumored_cells"] = total_rumored

	# Union-merge discovered biomes, POIs, landmarks & settlements (NEVER touching dst["pins"]!)
	var merged_biomes := 0
	var d_bio: Dictionary = dst["discovered_biomes"]
	for bid: String in _sorted_str_keys(src["discovered_biomes"] as Dictionary):
		if not d_bio.has(bid):
			d_bio[bid] = current_tick
			merged_biomes += 1
			if codex_model != null:
				codex_model.discover_entry(to_slot, "biome:" + bid, "shared_charts", current_tick, WorldCodexModel.CHAPTER_BIOMES)

	var merged_lms := 0
	var d_lms: Dictionary = dst["discovered_landmarks"]
	var d_pois: Dictionary = dst["discovered_pois"]
	for lid_k: String in _sorted_str_keys(src["discovered_landmarks"] as Dictionary):
		if not d_lms.has(lid_k):
			d_lms[lid_k] = current_tick
			merged_lms += 1
			var lid := lid_k.to_int()
			if landmarks.has(lid):
				var pslug := String((landmarks[lid] as Dictionary)["poi_id"])
				d_pois[pslug] = current_tick
				if codex_model != null:
					codex_model.discover_entry(to_slot, "poi:" + pslug, "shared_charts", current_tick, WorldCodexModel.CHAPTER_LANDMARKS)

	var merged_setls := 0
	var d_setls: Dictionary = dst["discovered_settlements"]
	for sid_k: String in _sorted_str_keys(src["discovered_settlements"] as Dictionary):
		if not d_setls.has(sid_k):
			d_setls[sid_k] = current_tick
			merged_setls += 1

	var share_rec := {
		"from_slot": from_slot,
		"from_name": String(src["name"]),
		"to_slot": to_slot,
		"newly_charted": newly_charted,
		"newly_rumored": newly_rumored,
		"merged_landmarks": merged_lms,
		"merged_settlements": merged_setls,
		"tick": current_tick,
	}
	(dst["shared_events"] as Array).append(share_rec)
	src["command_seq"] = int(src["command_seq"]) + 1
	dst["command_seq"] = int(dst["command_seq"]) + 1

	_emit_discovery_toast(to_slot, 0, "Charts Shared by %s: +%d charted tiles, +%d landmarks merged!" % [
		String(src["name"]), newly_charted, merged_lms
	])

	command_history.append({
		"op": "carto_share_charts",
		"player_slot": from_slot,
		"to_slot": to_slot,
		"newly_charted": newly_charted,
		"total_charted": total_charted,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"from_slot": from_slot,
		"to_slot": to_slot,
		"newly_charted": newly_charted,
		"newly_rumored": newly_rumored,
		"target_total_charted": total_charted,
		"target_coverage_bps": get_coverage_bps(to_slot),
		"merged_biomes": merged_biomes,
		"merged_landmarks": merged_lms,
		"merged_settlements": merged_setls,
		"target_private_pins_preserved": (dst["pins"] as Dictionary).size(),
	}


func _emit_discovery_toast(player_slot: int, settlement_id: int, msg: String) -> void:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return
	var ev_id := _alloc_id64(player_slot, RealmRng.STREAM_TRV_NEWS, 88, next_notice_seq)
	var now_ms := current_tick * 1000 + next_notice_seq * 3500
	next_notice_seq += 1
	notice_feed.push_event(player_slot, "event.SpellDiscovered", {
		"event_id": ev_id,
		"settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": now_ms,
		"importance": 0.78,
		"player_caused": true,
		"is_actor": true,
		"toast_when_override": true,
		"text": msg,
	})


# ==============================================================================
# 6. Illuminated 2D Parchment Fog-of-War Map Renderer (`render_fog_map_image`)
# ==============================================================================

## All that render_fog_map_image reads, copied: a sheet can be drawn from it on a worker while the country goes on changing.
func render_copy(player_slot: int) -> CartographySim:
	var c := CartographySim.new(world_seed, current_tick, current_year)
	c.land_grid = land_grid.duplicate()
	c.biome_idx_grid = biome_idx_grid.duplicate()
	c.elevation_grid = elevation_grid.duplicate()
	c.faction_owner_grid = faction_owner_grid.duplicate()
	c.biome_palette_ids = biome_palette_ids.duplicate()
	c.factions = factions.duplicate(true)
	c.settlements = settlements.duplicate(true)
	c.road_links = road_links.duplicate(true)
	c.landmarks = landmarks.duplicate(true)
	if slots.has(player_slot):
		c.slots = {player_slot: (slots[player_slot] as Dictionary).duplicate(true)}
		c.slots[player_slot]["fog_grid"] = (slots[player_slot]["fog_grid"] as PackedByteArray).duplicate()
	return c


## Renders an illuminated cartographer's parchment map Image (default 512x360, RGBA8) contrasting:
##   - Sepia-ink unexplored cloud-fog with antique rhumb lines & "HERE BE DRAGONS" filigree
##   - Translucent rumored sepia mist revealing faint coastlines & settlement silhouettes
##   - Full-color charted biome & faction washes, topographic ridges, trade roads, towns,
##     sketched landmarks, custom typed map pins, surveyor's sight-radius ring & compass rose!
@warning_ignore("integer_division")
func render_fog_map_image(
	player_slot: int,
	width: int = 512,
	height: int = 360,
	options: Dictionary = {}
) -> Image:
	var w := maxi(256, width)
	var h := maxi(180, height)
	var px := PackedByteArray()
	px.resize(w * h * 4)

	var fog := PackedByteArray()
	fog.resize(TOTAL_CELLS)
	fog.fill(FOG_UNEXPLORED)
	var sl := {}
	if slots.has(player_slot):
		sl = slots[player_slot]
		fog = sl["fog_grid"] as PackedByteArray

	var draw_roads := bool(options.get("draw_roads", true))
	var draw_pins := bool(options.get("draw_pins", true))
	var draw_sight_ring := bool(options.get("draw_sight_ring", true))
	var draw_compass := bool(options.get("draw_compass", true))
	var draw_filigree := bool(options.get("draw_filigree", true))
	# `window` [x, z, cells wide, cells high]: a closer sheet of the same map, for a country known only round one town.
	var win: Array = options.get("window", [0, 0, GRID_W, GRID_H])
	var wx := int(win[0])
	var wz := int(win[1])
	var ww := maxi(1, int(win[2]))
	var wh := maxi(1, int(win[3]))
	var show_all_override := bool(options.get("reveal_all_preview", false))

	var map_l := 12
	var map_t := 12
	var map_r := w - 13
	var map_b := h - 13
	var mw := maxi(1, map_r - map_l + 1)
	var mh := maxi(1, map_b - map_t + 1)

	# Precompute directional coastline & realm-border bitmasks on 64x64 grid:
	#   On land:  bit0(1)=W water, bit1(2)=E water, bit2(4)=N water, bit3(8)=S water
	#   On water: bit4(16)=adjacent to land (coastal ivory foam halo)
	var coast_mask := PackedByteArray()
	coast_mask.resize(TOTAL_CELLS)
	coast_mask.fill(0)
	var realm_edge := PackedByteArray()
	realm_edge.resize(TOTAL_CELLS)
	realm_edge.fill(0)

	for gz in GRID_H:
		var ro := gz * GRID_W
		for gx in GRID_W:
			var idx := ro + gx
			var is_l := land_grid[idx]
			var own := faction_owner_grid[idx]
			var dirs := [[-1, 0, 1], [1, 0, 2], [0, -1, 4], [0, 1, 8]]
			for dd: Array in dirs:
				var nx := gx + int(dd[0])
				var nz := gz + int(dd[1])
				var bit := int(dd[2])
				if not in_bounds(nx, nz):
					continue
				var nidx := cell_index(nx, nz)
				if is_l == 0 and land_grid[nidx] == 1:
					coast_mask[idx] = coast_mask[idx] | 16
				elif is_l == 1 and land_grid[nidx] == 0:
					coast_mask[idx] = coast_mask[idx] | bit
				elif is_l == 1 and own != 0 and faction_owner_grid[nidx] != 0 and faction_owner_grid[nidx] != own:
					realm_edge[idx] = realm_edge[idx] | bit

	# Precompute smooth 2-octave integer vellum cloud noise table (24x18 coarse grid -> silky organic clouds!)
	const CN_W := 24
	const CN_H := 18
	var cn_grid := PackedByteArray()
	cn_grid.resize(CN_W * CN_H)
	for cy in CN_H:
		for cx in CN_W:
			var hval := RealmRng.draw_int_range(world_seed, 313, RealmRng.STREAM_WG_CLIMATE, cy * 64 + cx, 1, 0, 255)
			cn_grid[cy * CN_W + cx] = hval

	# Pass 1: Triple-rule illuminated border, vellum parchment grain, smooth fog-of-war veil & full-color terrain!
	for py in range(h):
		for px_i in range(w):
			var off := (py * w + px_i) * 4

			# Outer antique walnut + gilded brass + dark sepia cartographic frame with tick marks!
			if px_i < 3 or px_i >= w - 3 or py < 3 or py >= h - 3:
				px[off] = 48; px[off + 1] = 35; px[off + 2] = 24; px[off + 3] = 255
				continue
			if px_i < 7 or px_i >= w - 7 or py < 7 or py >= h - 7:
				var tick := ((px_i - map_l) % 32 == 0) or ((py - map_t) % 32 == 0)
				if tick:
					px[off] = 74; px[off + 1] = 52; px[off + 2] = 30; px[off + 3] = 255
				else:
					px[off] = 192; px[off + 1] = 154; px[off + 2] = 84; px[off + 3] = 255
				continue
			if px_i < 10 or px_i >= w - 10 or py < 10 or py >= h - 10:
				px[off] = 224; px[off + 1] = 208; px[off + 2] = 176; px[off + 3] = 255
				continue
			if px_i < map_l or px_i > map_r or py < map_t or py > map_b:
				px[off] = 68; px[off + 1] = 50; px[off + 2] = 34; px[off + 3] = 255
				continue

			# Map pixel -> 64x64 cell + subcell fixed-point coords (0..255)
			var u256 := wx * 256 + ((px_i - map_l) * ww * 256) / mw
			var v256 := wz * 256 + ((py - map_t) * wh * 256) / mh
			var gx := clampi(u256 >> 8, 0, GRID_W - 1)
			var gz := clampi(v256 >> 8, 0, GRID_H - 1)
			var idx := cell_index(gx, gz)

			# Aged hand-laid vellum fiber grain + gentle warm edge vignette
			var gh := ((px_i * 73856093) ^ (py * 19349663) ^ (world_seed & 0xFFFF)) & 31
			var grain := (gh % 7) - 3
			var edge_d := mini(mini(px_i - map_l, map_r - px_i), mini(py - map_t, map_b - py))
			var vig := 0 if edge_d >= 30 else -((30 - edge_d) * 20) / 30
			var pr := clampi(228 + grain + vig, 0, 255)
			var pg := clampi(212 + grain + vig, 0, 255)
			var pb := clampi(178 + grain + vig, 0, 255)

			# Smooth 2-octave bilinear cloud value in [-16..+16] (ZERO blocky diamonds!)
			var cu := ((px_i - map_l) * (CN_W - 2) * 256) / mw
			var cv := ((py - map_t) * (CN_H - 2) * 256) / mh
			var c_val1 := _sample_byte_grid_bilinear(cn_grid, CN_W, CN_H, cu, cv)
			var c_val2 := _sample_byte_grid_bilinear(cn_grid, CN_W, CN_H, (cu * 2) % ((CN_W - 2) * 256), (cv * 2) % ((CN_H - 2) * 256))
			var cloud_soft := ((c_val1 * 68 + c_val2 * 32) / 100 - 128) / 7  # smooth -18..+18

			# Compute smooth fog clarity in [0..255] via 2x2 bilinear blend + smooth organic cloud-edge warp!
			var clarity := 255
			if not show_all_override:
				clarity = _sample_fog_clarity_255(fog, u256 + cloud_soft * 4, v256 - cloud_soft * 3, px_i, py)

			# Full-color illuminated terrain RGB (for charted & faintly rumored tiles)
			var tr := pr
			var tg := pg
			var tb := pb
			if clarity > 18:
				var is_l := land_grid[idx]
				if is_l == 0:
					# Deep cartographic sea-azure with engraved wave strokes & coastal ivory halo
					var wr := 116 + grain / 2 + vig
					var wg := 156 + grain / 2 + vig
					var wb := 174 + grain / 2 + vig
					if (coast_mask[idx] & 16) != 0:
						wr += 36; wg += 30; wb += 16
					elif (py % 8 == 0) and (((px_i + (py / 8) * 19) % 24) < 9):
						wr -= 14; wg -= 12; wb -= 8
					tr = clampi(wr, 0, 255)
					tg = clampi(wg, 0, 255)
					tb = clampi(wb, 0, 255)
				else:
					var bid := biome_id_at(gx, gz)
					var brgb: Array = BIOME_MAP_RGB.get(bid, [136, 172, 92])
					var br := int(brgb[0])
					var bg := int(brgb[1])
					var bb := int(brgb[2])
					# Blend biome watercolor pigment vividly over vellum parchment (66% pigment)
					tr = (pr * 34 + br * 66) / 100
					tg = (pg * 34 + bg * 66) / 100
					tb = (pb * 34 + bb * 66) / 100

					# Delicate sovereign faction territory wash (24% heraldic tint)
					var own := faction_owner_grid[idx]
					if own != 0 and factions.has(own):
						var frgb: Array = (factions[own] as Dictionary)["rgb"]
						tr = (tr * 76 + int(frgb[0]) * 24) / 100
						tg = (tg * 76 + int(frgb[1]) * 24) / 100
						tb = (tb * 76 + int(frgb[2]) * 24) / 100

					# Topographic elevation hillshading (NW illumination) & alpine snow glint!
					var e_cur := int(elevation_grid[idx])
					var e_nw := int(elevation_grid[cell_index(maxi(0, gx - 1), maxi(0, gz - 1))])
					var slope := clampi((e_cur - e_nw) / 3, -24, 24)
					tr = clampi(tr + slope, 0, 255)
					tg = clampi(tg + slope, 0, 255)
					tb = clampi(tb + slope, 0, 255)
					if e_cur >= 500:
						tr = (tr * 62 + 240 * 38) / 100
						tg = (tg * 62 + 240 * 38) / 100
						tb = (tb * 62 + 234 * 38) / 100

					# Directional 2px coastline ink ONLY on edges actually facing water (ZERO grid boxes!)
					var cm := int(coast_mask[idx])
					var su := u256 & 255
					var sv := v256 & 255
					var on_coast := ((cm & 1) != 0 and su < 48) or ((cm & 2) != 0 and su > 208) \
						or ((cm & 4) != 0 and sv < 48) or ((cm & 8) != 0 and sv > 208)
					var rm := int(realm_edge[idx])
					var on_realm := ((rm & 1) != 0 and su < 36) or ((rm & 2) != 0 and su > 220) \
						or ((rm & 4) != 0 and sv < 36) or ((rm & 8) != 0 and sv > 220)
					if on_coast:
						tr = 62; tg = 46; tb = 32
					elif on_realm:
						tr = (tr * 42 + 64 * 58) / 100
						tg = (tg * 42 + 34 * 58) / 100
						tb = (tb * 42 + 24 * 58) / 100

			# Smooth aged sepia cloud-vellum parchment base for unexplored territory!
			var fr := clampi(pr - 18 + cloud_soft, 0, 255)
			var fg_c := clampi(pg - 23 + cloud_soft, 0, 255)
			var fb := clampi(pb - 34 + cloud_soft, 0, 255)

			# Subtle antique navigational rhumb lines in uncharted parchment
			if clarity < 96:
				var rdx := px_i - (map_l + mw / 2)
				var rdy := py - (map_t + mh / 2)
				var on_rhumb := (absi(rdx) == absi(rdy)) or (absi(rdx) == absi(rdy * 2)) or (absi(rdy) == absi(rdx * 2)) or (rdx == 0) or (rdy == 0)
				if on_rhumb and ((px_i + py) % 3 == 0):
					fr = clampi(fr - 15, 0, 255)
					fg_c = clampi(fg_c - 15, 0, 255)
					fb = clampi(fb - 13, 0, 255)

			# Blend explored terrain vs sepia fog-of-war smoothly!
			var r_out := fr
			var g_out := fg_c
			var b_out := fb
			if clarity >= 220:
				r_out = tr; g_out = tg; b_out = tb
			elif clarity >= 90:
				# Rumored zone: desaturated sepia mist wash over faint terrain outline!
				var lum := (tr * 30 + tg * 59 + tb * 11) / 100
				var rum_r := clampi((lum * 56 + 216 * 44) / 100 - 10, 0, 255)
				var rum_g := clampi((lum * 56 + 194 * 44) / 100 - 14, 0, 255)
				var rum_b := clampi((lum * 56 + 154 * 44) / 100 - 20, 0, 255)
				var t := ((clarity - 90) * 255) / 130
				r_out = (rum_r * (255 - t) + tr * t) / 255
				g_out = (rum_g * (255 - t) + tg * t) / 255
				b_out = (rum_b * (255 - t) + tb * t) / 255
				# Painterly dark-sepia cloud frontier edge stroke!
				if clarity >= 165 and clarity <= 196:
					r_out = (r_out * 70 + 74 * 30) / 100
					g_out = (g_out * 70 + 52 * 30) / 100
					b_out = (b_out * 70 + 34 * 30) / 100
			elif clarity > 18:
				var t := ((clarity - 18) * 255) / 72
				var lum := (tr * 30 + tg * 59 + tb * 11) / 100
				var rum_r := clampi((lum * 56 + 216 * 44) / 100 - 10, 0, 255)
				var rum_g := clampi((lum * 56 + 194 * 44) / 100 - 14, 0, 255)
				var rum_b := clampi((lum * 56 + 154 * 44) / 100 - 20, 0, 255)
				r_out = (fr * (255 - t) + rum_r * t) / 255
				g_out = (fg_c * (255 - t) + rum_g * t) / 255
				b_out = (fb * (255 - t) + rum_b * t) / 255

			px[off] = clampi(r_out, 0, 255)
			px[off + 1] = clampi(g_out, 0, 255)
			px[off + 2] = clampi(b_out, 0, 255)
			px[off + 3] = 255

	# Pass 2: Hand-inked tiny mountain chevrons & forest tufts on CHARTED terrain
	for gz in range(2, GRID_H - 2, 2):
		for gx in range(2, GRID_W - 2, 2):
			var idx := cell_index(gx, gz)
			if land_grid[idx] == 0 or gx < wx or gz < wz or gx >= wx + ww or gz >= wz + wh:
				continue
			if (not show_all_override) and int(fog[idx]) != FOG_CHARTED:
				continue
			var cx := map_l + (((gx - wx) * 2 + 1) * mw) / (ww * 2)
			var cy := map_t + (((gz - wz) * 2 + 1) * mh) / (wh * 2)
			var e := int(elevation_grid[idx])
			var bid := biome_id_at(gx, gz)
			if e >= 400:
				# Crisp inked cartographic mountain peak chevron (`^`)
				for k in range(0, 4):
					_blend_px(px, w, h, cx - k, cy + k - 1, 78, 60, 44, 175)
					_blend_px(px, w, h, cx + k, cy + k - 1, 56, 42, 30, 195)
			elif bid in ["mixed_forest", "deepwood", "pine_upland", "taiga", "jungle"]:
				if ((gx * 13 + gz * 7) % 3) == 0:
					_blend_px(px, w, h, cx, cy - 2, 34, 64, 34, 155)
					_blend_px(px, w, h, cx - 1, cy - 1, 34, 64, 34, 155)
					_blend_px(px, w, h, cx + 1, cy - 1, 34, 64, 34, 155)
					_blend_px(px, w, h, cx, cy, 48, 38, 26, 155)

	# Pass 3: Unexplored "HERE BE DRAGONS" ornate cartographer's filigree + ink sea-serpent vignette!
	if draw_filigree and not show_all_override:
		var best_q := _find_most_unexplored_quadrant(fog)
		if int(best_q["unexplored_count"]) >= 160:
			var qx := map_l + (int(best_q["cx"]) * mw) / GRID_W
			var qy := map_t + (int(best_q["cy"]) * mh) / GRID_H
			qx = clampi(qx, map_l + 96, map_r - 96)
			qy = clampi(qy, map_t + 36, map_b - 58)
			# Delicate double cartographic ribbon rule framing the inscription
			for s in range(-66, 67):
				_blend_px(px, w, h, qx + s, qy - 20, 102, 74, 46, 130)
				_blend_px(px, w, h, qx + s, qy + 16, 102, 74, 46, 130)
			_draw_pixel_text_scaled(px, w, h, "HERE BE DRAGONS", qx - 86, qy - 14, 2, 78, 52, 32, 215)
			_draw_pixel_text(px, w, h, "TERRA INCOGNITA", qx - 45, qy + 5, 98, 70, 44, 185)
			# Hand-inked coiled cartographic sea-serpent silhouette beneath the ribbon
			for s in range(-38, 39):
				var wave := WeatherClimateSim.sin_milli(posmod((s + 40) * 14, 360))
				var sy := qy + 27 + (wave * 4) / 1000
				_blend_px(px, w, h, qx + s, sy, 84, 58, 36, 185)
				_blend_px(px, w, h, qx + s, sy + 1, 84, 58, 36, 155)
				if wave < -300 and (s % 5 == 0):
					_blend_px(px, w, h, qx + s, sy - 2, 84, 58, 36, 165)
			# Serpent head crest on right end (+38)
			_draw_disc(px, w, h, qx + 39, qy + 24, 2, 84, 58, 36)
			_blend_px(px, w, h, qx + 42, qy + 23, 84, 58, 36, 185)
			_blend_px(px, w, h, qx + 38, qy + 21, 84, 58, 36, 185)

	# Pass 4: Dotted Chronicle trade roads (only visible along charted/rumored tiles!)
	if draw_roads:
		for pair: Array in road_links:
			var sa_id := int(pair[0])
			var sb_id := int(pair[1])
			if not settlements.has(sa_id) or not settlements.has(sb_id):
				continue
			var sa: Dictionary = settlements[sa_id]
			var sb: Dictionary = settlements[sb_id]
			var x0 := map_l + (((int(sa["gx"]) - wx) * 2 + 1) * mw) / (ww * 2)
			var y0 := map_t + (((int(sa["gz"]) - wz) * 2 + 1) * mh) / (wh * 2)
			var x1 := map_l + (((int(sb["gx"]) - wx) * 2 + 1) * mw) / (ww * 2)
			var y1 := map_t + (((int(sb["gz"]) - wz) * 2 + 1) * mh) / (wh * 2)
			_draw_fogged_dashed_line(px, w, h, fog, map_l, map_t, mw, mh, x0, y0, x1, y1, 82, 56, 36, show_all_override, [wx, wz, ww, wh])

	# Pass 5: Landmarks / POIs (Charted = amber diamond, Sketched = bright gold star, Rumored = faint sepia ring)
	var sketches: Dictionary = sl.get("sketches", {}) if not sl.is_empty() else {}
	for lid: int in _sorted_int_keys(landmarks):
		var lm: Dictionary = landmarks[lid]
		var lx := int(lm["gx"])
		var lz := int(lm["gz"])
		var fstate := FOG_CHARTED if show_all_override else int(fog[cell_index(lx, lz)])
		if fstate == FOG_UNEXPLORED or lx < wx or lz < wz or lx >= wx + ww or lz >= wz + wh:
			continue
		var sx := map_l + (((lx - wx) * 2 + 1) * mw) / (ww * 2)
		var sy := map_t + (((lz - wz) * 2 + 1) * mh) / (wh * 2)
		if fstate == FOG_RUMORED:
			_draw_ring(px, w, h, sx, sy, 3, 108, 82, 56, 145)
		elif sketches.has(lid):
			# Sketched landmark: gleaming gold 4-point star with dark ink halo!
			_draw_diamond(px, w, h, sx, sy, 5, 48, 32, 18)
			_draw_diamond(px, w, h, sx, sy, 4, 244, 206, 74)
			_draw_disc(px, w, h, sx, sy, 1, 255, 246, 204)
		else:
			_draw_diamond(px, w, h, sx, sy, 4, 48, 34, 22)
			_draw_diamond(px, w, h, sx, sy, 3, 212, 148, 62)

	# Pass 6: Chronicle Settlements (Charted = gilded capital diamond / ivory town dot, Rumored = ghost dot)
	for sid: int in _sorted_int_keys(settlements):
		var st_d: Dictionary = settlements[sid]
		var gx := int(st_d["gx"])
		var gz := int(st_d["gz"])
		var fstate := FOG_CHARTED if show_all_override else int(fog[cell_index(gx, gz)])
		if fstate == FOG_UNEXPLORED or gx < wx or gz < wz or gx >= wx + ww or gz >= wz + wh:
			continue
		var sx := map_l + (((gx - wx) * 2 + 1) * mw) / (ww * 2)
		var sy := map_t + (((gz - wz) * 2 + 1) * mh) / (wh * 2)
		if fstate == FOG_RUMORED:
			_draw_disc(px, w, h, sx, sy, 2, 114, 88, 60)
		elif bool(st_d.get("is_capital", false)):
			_draw_diamond(px, w, h, sx, sy, 6, 38, 24, 16)
			_draw_diamond(px, w, h, sx, sy, 4, 246, 208, 82)
			_draw_diamond(px, w, h, sx, sy, 2, 178, 38, 32)
		else:
			var rad := 4 if int(st_d.get("tier", 0)) >= 2 else 3
			_draw_disc(px, w, h, sx, sy, rad + 1, 44, 32, 22)
			_draw_disc(px, w, h, sx, sy, rad, 248, 238, 214)
			_draw_disc(px, w, h, sx, sy, 1, 148, 48, 36)

	# Pass 7: Surveyor's Sight-Radius Ring & Active Surveyor Marker
	if draw_sight_ring and not sl.is_empty():
		var px_g := int(sl["pos_x"])
		var pz_g := int(sl["pos_z"])
		var scx := map_l + (((px_g - wx) * 2 + 1) * mw) / (ww * 2)
		var scy := map_t + (((pz_g - wz) * 2 + 1) * mh) / (wh * 2)
		var r_t := int(sl.get("last_sight_radius_tenths", BASE_SIGHT_RADIUS_TENTHS))
		var rx_px := maxi(10, (r_t * mw) / (ww * 10))
		var ry_px := maxi(8, (r_t * mh) / (wh * 10))
		_draw_dashed_ellipse(px, w, h, scx, scy, rx_px + 1, ry_px + 1, 48, 30, 16, 210)
		_draw_dashed_ellipse(px, w, h, scx, scy, rx_px, ry_px, 248, 206, 78, 250)
		_draw_dashed_ellipse(px, w, h, scx, scy, rx_px - 1, ry_px - 1, 248, 206, 78, 210)
		# Crisp surveyor reticle at player position
		_draw_disc(px, w, h, scx, scy, 5, 36, 22, 16)
		_draw_disc(px, w, h, scx, scy, 3, 250, 226, 118)
		_draw_disc(px, w, h, scx, scy, 1, 188, 32, 28)

	# Pass 8: Color-Coded Custom Map Pins (`danger`, `resource`, `shelter`, `treasure`, `quest`)
	if draw_pins and not sl.is_empty():
		var pins: Dictionary = sl["pins"]
		for pid: int in _sorted_int_keys(pins):
			var p: Dictionary = pins[pid]
			if int(p["x"]) < wx or int(p["z"]) < wz or int(p["x"]) >= wx + ww or int(p["z"]) >= wz + wh:
				continue
			var px_p := map_l + (((int(p["x"]) - wx) * 2 + 1) * mw) / (ww * 2)
			var py_p := map_t + (((int(p["z"]) - wz) * 2 + 1) * mh) / (wh * 2)
			_draw_custom_pin_glyph(px, w, h, px_p, py_p, String(p["pin_type"]))

	# Pass 9: Ornate 8-Point Illuminated Compass Rose (bottom-left corner)
	if draw_compass:
		_draw_illuminated_compass_rose(px, w, h, map_l + 38, map_b - 38, 24)

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


@warning_ignore("integer_division")
static func _sample_byte_grid_bilinear(grid: PackedByteArray, gw: int, gh: int, u256: int, v256: int) -> int:
	var uu := clampi(u256, 0, (gw - 2) * 256)
	var vv := clampi(v256, 0, (gh - 2) * 256)
	var x0 := uu >> 8
	var y0 := vv >> 8
	var x1 := mini(gw - 1, x0 + 1)
	var y1 := mini(gh - 1, y0 + 1)
	var fx := uu & 255
	var fy := vv & 255
	var c00 := int(grid[y0 * gw + x0])
	var c10 := int(grid[y0 * gw + x1])
	var c01 := int(grid[y1 * gw + x0])
	var c11 := int(grid[y1 * gw + x1])
	var top := (c00 * (256 - fx) + c10 * fx) >> 8
	var bot := (c01 * (256 - fx) + c11 * fx) >> 8
	return clampi((top * (256 - fy) + bot * fy) >> 8, 0, 255)


@warning_ignore("integer_division")
func _sample_fog_clarity_255(fog: PackedByteArray, u256: int, v256: int, _px_i: int, _py: int) -> int:
	# Smooth center-shifted bilinear integer sampling across 2x2 grid neighbors (painterly cloud edge!)
	var uu := clampi(u256 - 128, 0, (GRID_W - 1) * 256)
	var vv := clampi(v256 - 128, 0, (GRID_H - 1) * 256)
	var x0 := uu >> 8
	var z0 := vv >> 8
	var x1 := mini(GRID_W - 1, x0 + 1)
	var z1 := mini(GRID_H - 1, z0 + 1)
	var fx := uu & 255
	var fz := vv & 255
	var c00 := _fog_val_to_255(int(fog[cell_index(x0, z0)]))
	var c10 := _fog_val_to_255(int(fog[cell_index(x1, z0)]))
	var c01 := _fog_val_to_255(int(fog[cell_index(x0, z1)]))
	var c11 := _fog_val_to_255(int(fog[cell_index(x1, z1)]))
	var top := (c00 * (256 - fx) + c10 * fx) >> 8
	var bot := (c01 * (256 - fx) + c11 * fx) >> 8
	return clampi((top * (256 - fz) + bot * fz) >> 8, 0, 255)


static func _fog_val_to_255(v: int) -> int:
	if v >= FOG_CHARTED:
		return 255
	if v == FOG_RUMORED:
		return 116
	return 0


static func _find_most_unexplored_quadrant(fog: PackedByteArray) -> Dictionary:
	var quads := [
		{"cx": 48, "cy": 14, "x0": 34, "x1": 62, "z0": 2, "z1": 28},
		{"cx": 48, "cy": 48, "x0": 34, "x1": 62, "z0": 34, "z1": 62},
		{"cx": 16, "cy": 14, "x0": 2, "x1": 30, "z0": 2, "z1": 28},
		{"cx": 16, "cy": 48, "x0": 2, "x1": 30, "z0": 34, "z1": 62},
	]
	var best := {"cx": 48, "cy": 16, "unexplored_count": 0}
	for q: Dictionary in quads:
		var cnt := 0
		for gz in range(int(q["z0"]), int(q["z1"])):
			var ro := gz * GRID_W
			for gx in range(int(q["x0"]), int(q["x1"])):
				if fog[ro + gx] == FOG_UNEXPLORED:
					cnt += 1
		if cnt > int(best["unexplored_count"]):
			best = {"cx": int(q["cx"]), "cy": int(q["cy"]), "unexplored_count": cnt}
	return best


@warning_ignore("integer_division")
static func _blend_px(px: PackedByteArray, w: int, h: int, x: int, y: int, r: int, g: int, b: int, alpha: int) -> void:
	if x < 0 or x >= w or y < 0 or y >= h or alpha <= 0:
		return
	var off := (y * w + x) * 4
	if alpha >= 255:
		px[off] = r; px[off + 1] = g; px[off + 2] = b; px[off + 3] = 255
		return
	var inv := 255 - alpha
	px[off] = (px[off] * inv + r * alpha) / 255
	px[off + 1] = (px[off + 1] * inv + g * alpha) / 255
	px[off + 2] = (px[off + 2] * inv + b * alpha) / 255
	px[off + 3] = 255


static func _draw_disc(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int, r: int, g: int, b: int) -> void:
	var r2 := rad * rad
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy <= r2:
				_blend_px(px, w, h, cx + dx, cy + dy, r, g, b, 255)


static func _draw_diamond(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int, r: int, g: int, b: int) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if absi(dx) + absi(dy) <= rad:
				_blend_px(px, w, h, cx + dx, cy + dy, r, g, b, 255)


static func _draw_ring(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int, r: int, g: int, b: int, alpha: int) -> void:
	var r_out := rad * rad
	var r_in := maxi(0, (rad - 1) * (rad - 1))
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var d2 := dx * dx + dy * dy
			if d2 <= r_out and d2 >= r_in:
				_blend_px(px, w, h, cx + dx, cy + dy, r, g, b, alpha)


@warning_ignore("integer_division")
static func _draw_fogged_dashed_line(
	px: PackedByteArray, w: int, h: int, fog: PackedByteArray,
	map_l: int, map_t: int, mw: int, mh: int,
	x0: int, y0: int, x1: int, y1: int,
	r: int, g: int, b: int, reveal_all: bool, win: Array = [0, 0, GRID_W, GRID_H]
) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	if steps <= 0:
		return
	for i in range(0, steps + 1):
		if (i % 6) >= 3:
			continue
		var x := x0 + ((x1 - x0) * i) / steps
		var y := y0 + ((y1 - y0) * i) / steps
		if x < map_l or y < map_t or x >= map_l + mw or y >= map_t + mh:
			continue
		var gx := clampi(int(win[0]) + ((x - map_l) * int(win[2])) / mw, 0, GRID_W - 1)
		var gz := clampi(int(win[1]) + ((y - map_t) * int(win[3])) / mh, 0, GRID_H - 1)
		var fv := FOG_CHARTED if reveal_all else int(fog[cell_index(gx, gz)])
		if fv == FOG_UNEXPLORED:
			continue
		var a := 185 if fv == FOG_CHARTED else 90
		_blend_px(px, w, h, x, y, r, g, b, a)


@warning_ignore("integer_division")
static func _draw_dashed_ellipse(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rx: int, ry: int, r: int, g: int, b: int, alpha: int) -> void:
	for deg in range(0, 360, 2):
		if (deg / 6) % 2 == 1:
			continue
		var sx := WeatherClimateSim.cos_milli(deg)
		var sy := WeatherClimateSim.sin_milli(deg)
		var x := cx + (rx * sx) / 1000
		var y := cy + (ry * sy) / 1000
		_blend_px(px, w, h, x, y, r, g, b, alpha)
		_blend_px(px, w, h, x + 1, y, r, g, b, alpha)


static func _draw_custom_pin_glyph(px: PackedByteArray, w: int, h: int, cx: int, cy: int, pin_type: String) -> void:
	var spec: Dictionary = PIN_TYPE_SPECS.get(pin_type, PIN_TYPE_SPECS["quest"])
	var col: Array = spec["rgb"]
	var rim: Array = spec["rim"]
	var cr := int(col[0]); var cg := int(col[1]); var cb := int(col[2])
	var rr := int(rim[0]); var rg := int(rim[1]); var rb := int(rim[2])

	# Pin stem & soft drop shadow
	for dy in range(0, 5):
		_blend_px(px, w, h, cx + 1, cy + dy + 1, 32, 22, 14, 120)
		_blend_px(px, w, h, cx, cy + dy, rr, rg, rb, 255)

	var hy := cy - 5
	match pin_type:
		"danger":
			# Bold crimson warning pennant / triangle
			for dy in range(-5, 4):
				var span := (dy + 5) / 2
				for dx in range(-span - 1, span + 2):
					var is_edge := absi(dx) > span or dy == -5 or dy == 3
					_blend_px(px, w, h, cx + dx, hy + dy, rr if is_edge else cr, rg if is_edge else cg, rb if is_edge else cb, 255)
			_blend_px(px, w, h, cx, hy - 1, 255, 240, 210, 255)
			_blend_px(px, w, h, cx, hy + 1, 255, 240, 210, 255)
		"resource":
			# Emerald hexagonal gem marker
			_draw_diamond(px, w, h, cx, hy, 5, rr, rg, rb)
			_draw_diamond(px, w, h, cx, hy, 4, cr, cg, cb)
			_draw_disc(px, w, h, cx - 1, hy - 1, 1, 188, 244, 196)
		"shelter":
			# Warm amber roofed camp house icon
			for dy in range(-4, 4):
				var span := 4 if dy >= 0 else (dy + 4)
				for dx in range(-span - 1, span + 2):
					var is_edge := absi(dx) > span or dy == -4 or dy == 3
					_blend_px(px, w, h, cx + dx, hy + dy, rr if is_edge else cr, rg if is_edge else cg, rb if is_edge else cb, 255)
			_blend_px(px, w, h, cx, hy + 1, 255, 240, 200, 255)
		"treasure":
			# Gleaming gold star-coin emblem
			_draw_disc(px, w, h, cx, hy, 5, rr, rg, rb)
			_draw_disc(px, w, h, cx, hy, 4, cr, cg, cb)
			_draw_diamond(px, w, h, cx, hy, 2, 255, 248, 210)
		_:
			# Royal sapphire quest star
			_draw_diamond(px, w, h, cx, hy, 6, rr, rg, rb)
			_draw_diamond(px, w, h, cx, hy, 4, cr, cg, cb)
			_draw_disc(px, w, h, cx, hy, 1, 232, 242, 255)


@warning_ignore("integer_division")
static func _draw_illuminated_compass_rose(px: PackedByteArray, w: int, h: int, cx: int, cy: int, rad: int) -> void:
	# Translucent vellum backing medallion with antique double brass ring
	var r_out := (rad + 3) * (rad + 3)
	var r_mid := rad * rad
	var r_in := (rad - 2) * (rad - 2)
	for dy in range(-rad - 3, rad + 4):
		for dx in range(-rad - 3, rad + 4):
			var d2 := dx * dx + dy * dy
			if d2 <= r_out and d2 >= r_mid:
				_blend_px(px, w, h, cx + dx, cy + dy, 66, 46, 28, 220)
			elif d2 < r_mid and d2 >= r_in:
				_blend_px(px, w, h, cx + dx, cy + dy, 208, 168, 86, 220)
			elif d2 < r_in:
				_blend_px(px, w, h, cx + dx, cy + dy, 232, 218, 186, 175)

	# Ordinal diagonal points (NE, SE, SW, NW)
	var ord_len := (rad * 65) / 100
	for k in range(1, ord_len + 1):
		var sp := maxi(0, (ord_len - k) / 4)
		for s in range(-sp, sp + 1):
			_blend_px(px, w, h, cx + k + s, cy - k, 134, 98, 52, 215)
			_blend_px(px, w, h, cx + k, cy + k + s, 134, 98, 52, 215)
			_blend_px(px, w, h, cx - k - s, cy + k, 134, 98, 52, 215)
			_blend_px(px, w, h, cx - k, cy - k - s, 134, 98, 52, 215)

	# Cardinal 4-point two-tone gold & sepia needle star
	for d in range(-rad + 2, rad - 1):
		var sp := maxi(0, (rad - 2 - absi(d)) / 4)
		for s in range(-sp, sp + 1):
			var is_hi := (d < 0 and s <= 0) or (d >= 0 and s >= 0)
			var is_north := (d < 0)
			var cr := (184 if is_north else 212) if is_hi else 56
			var cg := (42 if is_north else 168) if is_hi else 40
			var cb := (34 if is_north else 66) if is_hi else 26
			_blend_px(px, w, h, cx + s, cy + d, cr, cg, cb, 245)
			var cr2 := 212 if is_hi else 56
			var cg2 := 168 if is_hi else 40
			var cb2 := 66 if is_hi else 26
			_blend_px(px, w, h, cx + d, cy + s, cr2, cg2, cb2, 245)

	_draw_disc(px, w, h, cx, cy, 3, 52, 34, 20)
	_draw_disc(px, w, h, cx, cy, 2, 242, 204, 84)
	_draw_pixel_text(px, w, h, "N", cx - 2, cy - rad - 11, 148, 34, 28, 245)


static func _draw_pixel_text(px: PackedByteArray, w: int, h: int, text: String, x0: int, y0: int, r: int, g: int, b: int, alpha: int) -> void:
	_draw_pixel_text_scaled(px, w, h, text, x0, y0, 1, r, g, b, alpha)


static func _draw_pixel_text_scaled(px: PackedByteArray, w: int, h: int, text: String, x0: int, y0: int, scale: int, r: int, g: int, b: int, alpha: int) -> void:
	var sc := maxi(1, scale)
	var up := text.to_upper()
	var cx := x0
	for i in up.length():
		var ch := up.substr(i, 1)
		var rows: Array = _FONT_5X7.get(ch, _FONT_5X7[" "])
		for ry in rows.size():
			var mask := int(rows[ry])
			for rx in 5:
				if (mask & (1 << (4 - rx))) != 0:
					for sy in sc:
						for sx in sc:
							_blend_px(px, w, h, cx + rx * sc + sx, y0 + ry * sc + sy, r, g, b, alpha)
		cx += 6 * sc


static func image_sha256(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(("%dx%d|%d|" % [img.get_width(), img.get_height(), int(img.get_format())]).to_utf8_buffer())
	hc.update(img.get_data())
	return hc.finish().hex_encode()


# ==============================================================================
# 7. Deterministic Hashing, Lossless $i64 State Export & Format-3 .rlmsav
# ==============================================================================

static func _hash_fog_grid(fog: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(fog)
	return hc.finish().hex_encode()


static func _rle_bytes(buf: PackedByteArray) -> Array:
	var out: Array = []
	if buf.is_empty():
		return out
	var cur := int(buf[0])
	var run := 1
	for i in range(1, buf.size()):
		var b := int(buf[i])
		if b == cur:
			run += 1
		else:
			out.append(cur)
			out.append(run)
			cur = b
			run = 1
	out.append(cur)
	out.append(run)
	return out


static func _unrle_bytes(rle: Array, total: int, fill_val: int = 0) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(total)
	out.fill(fill_val)
	var pos := 0
	var i := 0
	while i + 1 < rle.size() and pos < total:
		var val := int(rle[i])
		var run := int(rle[i + 1])
		for _k in run:
			if pos >= total:
				break
			out[pos] = val
			pos += 1
		i += 2
	return out


static func _rle_ints(buf: PackedInt32Array) -> Array:
	var out: Array = []
	if buf.is_empty():
		return out
	var cur := int(buf[0])
	var run := 1
	for i in range(1, buf.size()):
		var v := int(buf[i])
		if v == cur:
			run += 1
		else:
			out.append(cur)
			out.append(run)
			cur = v
			run = 1
	out.append(cur)
	out.append(run)
	return out


static func _unrle_ints(rle: Array, total: int, fill_val: int = 0) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(total)
	out.fill(fill_val)
	var pos := 0
	var i := 0
	while i + 1 < rle.size() and pos < total:
		var val := int(rle[i])
		var run := int(rle[i + 1])
		for _k in run:
			if pos >= total:
				break
			out[pos] = val
			pos += 1
		i += 2
	return out


static func _rle_i64(buf: PackedInt64Array) -> Array:
	var out: Array = []
	if buf.is_empty():
		return out
	var cur := buf[0]
	var run := 1
	for i in range(1, buf.size()):
		var v := buf[i]
		if v == cur:
			run += 1
		else:
			out.append(cur)
			out.append(run)
			cur = v
			run = 1
	out.append(cur)
	out.append(run)
	return out


static func _unrle_i64(rle: Array, total: int) -> PackedInt64Array:
	var out := PackedInt64Array()
	out.resize(total)
	out.fill(0)
	var pos := 0
	var i := 0
	while i + 1 < rle.size() and pos < total:
		var val := int(rle[i])
		var run := int(rle[i + 1])
		for _k in run:
			if pos >= total:
				break
			out[pos] = val
			pos += 1
		i += 2
	return out


func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64` state export (ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var f_out := {}
	for fid: int in _sorted_int_keys(factions):
		f_out[RealmRng.to_hex64(fid)] = (factions[fid] as Dictionary).duplicate(true)

	var s_out := {}
	for sid: int in _sorted_int_keys(settlements):
		s_out[RealmRng.to_hex64(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	var l_out := {}
	for lid: int in _sorted_int_keys(landmarks):
		l_out[RealmRng.to_hex64(lid)] = (landmarks[lid] as Dictionary).duplicate(true)

	var fol_out := {}
	for fid: int in _sorted_int_keys(bound_folios):
		fol_out[RealmRng.to_hex64(fid)] = (bound_folios[fid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl_i: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sl_i]
		var pins_out := {}
		var pins_in: Dictionary = sl["pins"]
		for pid: int in _sorted_int_keys(pins_in):
			pins_out[RealmRng.to_hex64(pid)] = (pins_in[pid] as Dictionary).duplicate(true)
		var sk_out := {}
		var sk_in: Dictionary = sl["sketches"]
		for lid: int in _sorted_int_keys(sk_in):
			sk_out[RealmRng.to_hex64(lid)] = (sk_in[lid] as Dictionary).duplicate(true)
		slots_out[str(sl_i)] = {
			"player_slot": sl_i,
			"active": bool(sl["active"]),
			"person_id": int(sl["person_id"]),
			"name": String(sl["name"]),
			"culture_id": String(sl["culture_id"]),
			"coin_cp": int(sl["coin_cp"]),
			"pos_x": int(sl["pos_x"]),
			"pos_z": int(sl["pos_z"]),
			"last_sight_radius_tenths": int(sl["last_sight_radius_tenths"]),
			"last_elevation_m": int(sl["last_elevation_m"]),
			"last_vantage_bps": int(sl["last_vantage_bps"]),
			"last_weather_bps": int(sl["last_weather_bps"]),
			"fog_rle": _rle_bytes(sl["fog_grid"] as PackedByteArray),
			"charted_cells": int(sl["charted_cells"]),
			"rumored_cells": int(sl["rumored_cells"]),
			"steps_taken": int(sl["steps_taken"]),
			"pins": pins_out,
			"sketches": sk_out,
			"discovered_biomes": (sl["discovered_biomes"] as Dictionary).duplicate(true),
			"discovered_pois": (sl["discovered_pois"] as Dictionary).duplicate(true),
			"discovered_settlements": (sl["discovered_settlements"] as Dictionary).duplicate(true),
			"discovered_landmarks": (sl["discovered_landmarks"] as Dictionary).duplicate(true),
			"bound_folio_ids": (sl["bound_folio_ids"] as Array).duplicate(true),
			"shared_events": (sl["shared_events"] as Array).duplicate(true),
			"command_seq": int(sl["command_seq"]),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"carto_epoch_id": carto_epoch_id,
		"current_tick": current_tick,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_date": chronicle_date,
		"chronicle_state_hash": chronicle_state_hash,
		"world_size_vox": world_size_vox,
		"weather_state": weather_state,
		"weather_visibility_m": weather_visibility_m,
		"weather_season": weather_season,
		"biome_palette_ids": biome_palette_ids.duplicate(),
		"biome_catalog_count": biome_catalog_count,
		"poi_catalog_count": poi_catalog_count,
		"land_rle": _rle_bytes(land_grid),
		"biome_idx_rle": _rle_bytes(biome_idx_grid),
		"elevation_rle": _rle_ints(elevation_grid),
		"vantage_rle": _rle_bytes(vantage_grid),
		"faction_owner_rle": _rle_i64(faction_owner_grid),
		"factions": f_out,
		"settlements": s_out,
		"road_links": road_links.duplicate(true),
		"landmarks": l_out,
		"slots": slots_out,
		"bound_folios": fol_out,
		"next_pin_seq": next_pin_seq,
		"next_sketch_seq": next_sketch_seq,
		"next_folio_seq": next_folio_seq,
		"next_notice_seq": next_notice_seq,
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact CartographySim state from `export_state_dict` with SHA-256 tamper rejection.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_cartography_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var probe := d.duplicate(true)
		probe.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(probe):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	carto_epoch_id = int(d.get("carto_epoch_id", _derive_epoch_id(world_seed)))
	current_tick = int(d.get("current_tick", 0))
	current_year = int(d.get("current_year", 310))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_date = String(d.get("chronicle_date", ""))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	world_size_vox = maxi(1, int(d.get("world_size_vox", 65536)))
	weather_state = String(d.get("weather_state", "clear"))
	weather_visibility_m = int(d.get("weather_visibility_m", 800))
	weather_season = String(d.get("weather_season", "Spring"))
	biome_catalog_count = int(d.get("biome_catalog_count", 0))
	poi_catalog_count = int(d.get("poi_catalog_count", 0))

	biome_palette_ids.clear()
	for bv in (d.get("biome_palette_ids", []) as Array):
		biome_palette_ids.append(String(bv))

	land_grid = _unrle_bytes(d.get("land_rle", []) as Array, TOTAL_CELLS, 1)
	biome_idx_grid = _unrle_bytes(d.get("biome_idx_rle", []) as Array, TOTAL_CELLS, 0)
	elevation_grid = _unrle_ints(d.get("elevation_rle", []) as Array, TOTAL_CELLS, 120)
	vantage_grid = _unrle_bytes(d.get("vantage_rle", []) as Array, TOTAL_CELLS, 0)
	faction_owner_grid = _unrle_i64(d.get("faction_owner_rle", []) as Array, TOTAL_CELLS)

	factions.clear()
	var rf: Dictionary = d.get("factions", {})
	for fk: String in _sorted_str_keys(rf):
		var p := RealmRng.from_hex64(fk, false)
		var fid := int(p["value"]) if bool(p["ok"]) else fk.to_int()
		factions[fid] = (rf[fk] as Dictionary).duplicate(true)

	settlements.clear()
	var rs: Dictionary = d.get("settlements", {})
	for sk: String in _sorted_str_keys(rs):
		var p := RealmRng.from_hex64(sk, false)
		var sid := int(p["value"]) if bool(p["ok"]) else sk.to_int()
		settlements[sid] = (rs[sk] as Dictionary).duplicate(true)

	road_links.clear()
	for rv in (d.get("road_links", []) as Array):
		if rv is Array and (rv as Array).size() >= 2:
			road_links.append([int((rv as Array)[0]), int((rv as Array)[1])])

	landmarks.clear()
	var rl: Dictionary = d.get("landmarks", {})
	for lk: String in _sorted_str_keys(rl):
		var p := RealmRng.from_hex64(lk, false)
		var lid := int(p["value"]) if bool(p["ok"]) else lk.to_int()
		landmarks[lid] = (rl[lk] as Dictionary).duplicate(true)

	bound_folios.clear()
	var rfol: Dictionary = d.get("bound_folios", {})
	for fk: String in _sorted_str_keys(rfol):
		var p := RealmRng.from_hex64(fk, false)
		var fid := int(p["value"]) if bool(p["ok"]) else fk.to_int()
		bound_folios[fid] = (rfol[fk] as Dictionary).duplicate(true)

	slots.clear()
	var rslots: Dictionary = d.get("slots", {})
	for slk: String in _sorted_str_keys(rslots):
		if not slk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % slk}
		var sl_i := slk.to_int()
		var sd: Dictionary = rslots[slk]
		var pins_restored := {}
		var pins_raw: Dictionary = sd.get("pins", {})
		for pk: String in _sorted_str_keys(pins_raw):
			var p := RealmRng.from_hex64(pk, false)
			var pid := int(p["value"]) if bool(p["ok"]) else pk.to_int()
			pins_restored[pid] = (pins_raw[pk] as Dictionary).duplicate(true)
		var sk_restored := {}
		var sk_raw: Dictionary = sd.get("sketches", {})
		for sk_k: String in _sorted_str_keys(sk_raw):
			var p := RealmRng.from_hex64(sk_k, false)
			var lid := int(p["value"]) if bool(p["ok"]) else sk_k.to_int()
			sk_restored[lid] = (sk_raw[sk_k] as Dictionary).duplicate(true)
		var b_fids: Array = []
		for fv in (sd.get("bound_folio_ids", []) as Array):
			b_fids.append(int(fv))

		slots[sl_i] = {
			"player_slot": sl_i,
			"active": bool(sd.get("active", true)),
			"person_id": int(sd.get("person_id", 0)),
			"name": String(sd.get("name", "")),
			"culture_id": String(sd.get("culture_id", "hearthfolk")),
			"coin_cp": int(sd.get("coin_cp", 0)),
			"pos_x": int(sd.get("pos_x", GRID_W / 2)),
			"pos_z": int(sd.get("pos_z", GRID_H / 2)),
			"last_sight_radius_tenths": int(sd.get("last_sight_radius_tenths", BASE_SIGHT_RADIUS_TENTHS)),
			"last_elevation_m": int(sd.get("last_elevation_m", 120)),
			"last_vantage_bps": int(sd.get("last_vantage_bps", NORMAL_VANTAGE_BPS)),
			"last_weather_bps": int(sd.get("last_weather_bps", BPS_MAX)),
			"fog_grid": _unrle_bytes(sd.get("fog_rle", []) as Array, TOTAL_CELLS, FOG_UNEXPLORED),
			"charted_cells": int(sd.get("charted_cells", 0)),
			"rumored_cells": int(sd.get("rumored_cells", 0)),
			"steps_taken": int(sd.get("steps_taken", 0)),
			"pins": pins_restored,
			"sketches": sk_restored,
			"discovered_biomes": (sd.get("discovered_biomes", {}) as Dictionary).duplicate(true),
			"discovered_pois": (sd.get("discovered_pois", {}) as Dictionary).duplicate(true),
			"discovered_settlements": (sd.get("discovered_settlements", {}) as Dictionary).duplicate(true),
			"discovered_landmarks": (sd.get("discovered_landmarks", {}) as Dictionary).duplicate(true),
			"bound_folio_ids": b_fids,
			"shared_events": (sd.get("shared_events", []) as Array).duplicate(true),
			"command_seq": int(sd.get("command_seq", 0)),
		}

	next_pin_seq = int(d.get("next_pin_seq", 1))
	next_sketch_seq = int(d.get("next_sketch_seq", 1))
	next_folio_seq = int(d.get("next_folio_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	command_history.clear()
	for hv in (d.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


func _export_slot_summary_slice(slot: int) -> Dictionary:
	var sl := get_slot_state(slot)
	return {
		"player_slot": slot,
		"charted_cells": int(sl.get("charted_cells", 0)),
		"coverage_bps": get_coverage_bps(slot),
		"pin_count": (sl.get("pins", {}) as Dictionary).size(),
		"sketch_count": (sl.get("sketches", {}) as Dictionary).size(),
	}


## Packs this `CartographySim` (plus optional `ItemLedger`) into a canonical `SaveGame` Format-3
## `.rlmsav` binary envelope (`KNOB`, `PSLT`, `TRVL` mixed shared + per-slot sections, optional
## `LDGR`, `END_`, literal `$i64` tags, CRC-32).
func pack_format3_envelope(slot_list: Array = [], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for sv: Variant in src:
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
		"game_build": "realmgdx-cartography",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "cartography_fog_of_war_state",
	}

	var trvl_sections: Array = []
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		trvl_sections.append(SaveGame.slot_section(s, _export_slot_summary_slice(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `CartographySim` (plus optional `ItemLedger`) from a `SaveGame` Format-3
## `.rlmsav` binary envelope, verifying magic, chunk CRCs, and SHA-256 payload checksum!
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_TRVL_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var sim := CartographySim.new(1, 0, 310)
	var imp := sim.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}

	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}

	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
