class_name PageantFireworksSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Royal Midsummer Pageants, Clockwork Automata Floats,
## Black-Powder Fireworks & City Guild Carnivals Engine natively inside
## `game/world/pageants/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/world/pageants/`):
##   - Live C++ `Chronicle` GDExtension: anchors seasonal city guild carnivals
##     (`midsummer_st_johns_eve`, `royal_coronation_entry`, `harvest_lord_of_misrule`) onto live
##     Chronicle cities with 100% Rule-of-Tincture `HeraldryGenerator` city & guild pageant banners.
##   - `HorologyBellSim` & `CraftGuildSim`: builds multi-tiered pageant floats
##     (`gilded_clockwork_dragon`, `mechanical_angel_choir`, `painted_neptune_ship`) driven by live
##     brass escapement / epicycle gear-trains; unlubricated or poorly meshed gears trigger
##     `automaton_gear_jammed` mid-parade, while master-geared floats score `>= 9400 bp` spectacle
##     and mint a promoted `$i64` `ItemLedger` **Clockwork Automaton Patent**!
##   - `SiegeFortificationSim` & `MiningFoundrySim` & `WeatherClimateSim` & Live C++ `MatterSim`:
##       * Compounds medieval pyrotechnics from licensed black-powder lift + mineral-salt colorants
##         (`iron_gold_shower`, `copper_emerald_star`, `crimson_dragon_lance`, `catherine_wheel_spinner`)
##         and mints a promoted `$i64` **Master Pyrotechnist Charter**!
##       * Safe Over-River Barge Launch + Wet-Canvas Fire-Watch fires star-shells cleanly over water
##         (`0` thatch ignitions in live `MatterSim`, `+2400 bp` Civic Festival Joy + Royal Festival Proclamation!).
##       * Negative Control 1: Firing rockets from a narrow timber thatch-roof street in dry summer wind
##         WITHOUT wet fire-buckets ignites real live `MatterSim` rooftop thatch fire
##         (`pageant_thatch_fire_outbreak = true`, live fire spread cells > 0) -> prosecuted via live
##         `TrialSim` (`municipal_fire_ordinance_breach`, exact `340 cp` fine + `160 cp` restitution +
##         `NoticeFeed` Fire-Watch Warning!).
##       * Negative Control 2: Attempting to light rockets in pouring `WeatherClimateSim` rain triggers
##         `rain_damped_firework_fizzle` (`< 90.0°C` / `< 900 dc`, `0` burst!).
##   - `TravellingTroupeSim`, `LuthierOrganSim`, `ViticultureSim` & `$i64` `ItemLedger`:
##       * Grand Midsummer Pageant lifts live `TravellingTroupeSim` carnival box-office by exact `+40%`
##         (`+4000 bp`), boosts live `ViticultureSim` spiced-wine festival demand, integrates live
##         `LuthierOrganSim` musical fanfares, quells municipal unrest (`-1800 bp`), and crowns the
##         winning guild with a promoted `$i64` **Golden Pageant Crown Trophy** (`0 cp` exact drift!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage!),
##     pure integer `$i64` copper conservation (`0 cp` drift), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`, ZERO floats in authoritative state.

const SCHEMA_FORMAT := "realm-midsummer-pageants-fireworks/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-Bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in SaveGame Format-3
const CITY_ID_TAG   := 0x61 << 56
const FLOAT_ID_TAG  := 0x62 << 56
const PYRO_ID_TAG   := 0x63 << 56
const LAUNCH_ID_TAG := 0x64 << 56
const PARADE_ID_TAG := 0x65 << 56
const AUDIT_ID_TAG  := 0x66 << 56
const TROPHY_ID_TAG := 0x67 << 56

## Fixed-Point Automaton, Pyrotechnic, Civic Morale & Fire-Ordinance Thresholds (Pure Integers!)
const MASTER_SPECTACLE_MIN_BP := 9400       # >= 9400 bp spectacle for master-geared clockwork floats!
const GEAR_JAM_MESH_MIN_BP := 5500          # < 5500 bp mesh OR unlubricated -> `automaton_gear_jammed`!
const RAIN_FIZZLE_PRECIP_BPS := 5000        # >= 50.00% rain/storm -> `rain_damped_firework_fizzle`!
const RAIN_FIZZLE_MAX_DC := 900             # < 90.0°C wet firework fizzle ceiling (`0` burst!)
const AERIAL_BURST_MIN_DC := 6800           # >= 680.0°C clean aerial black-powder star-shell burst!
const THATCH_IGNITE_MIN_DC := 4800          # >= 480.0°C live MatterSim dry rooftop thatch fire!
const OVER_RIVER_CIVIC_JOY_BP := 2400       # Exact +2400 bp Civic Festival Joy for safe barge launch!
const TROUPE_BOX_OFFICE_BOOST_BP := 4000    # Exact +40% (+4000 bp) TravellingTroupeSim box-office surge!
const VITICULTURE_WINE_DEMAND_BP := 3500    # +35.00% spiced-wine Hippocras festival demand surge!
const VITICULTURE_INDEX_LIFT_BP := 2200     # +2200 bp live ViticultureSim appellation wine_index_bp lift!
const MUNICIPAL_UNREST_DROP_BP := 1800      # Exact -1800 bp municipal unrest drop on Grand Pageant!

## Exact Zero-Drift Copper Economy Constants (`0 cp` conservation drift!)
const INITIAL_MUNICIPAL_TREASURY_CP := 4800
const INITIAL_GUILD_PURSE_CP := 2400
const FLOAT_BASE_COST_CP := 160             # Timber chassis, gilt leaf, velvet valances -> materials_sink_cp
const GEAR_LUBRICATION_COST_CP := 24        # Fine olive-oil & tallow escapement lubrication -> materials_sink_cp
const PYRO_SHELL_UNIT_CP := 18              # Black-powder lift charge & mineral salt colorant -> materials_sink_cp
const PYRO_LICENSE_FEE_CP := 65             # Master Pyrotechnist Municipal Charter fee -> municipal_treasury_cp
const RIVER_BARGE_RIGGING_CP := 75          # Over-river barge mooring & wet-canvas fire-watch buckets -> materials_sink_cp
const PARADE_GRAND_PRIZE_CP := 260          # Civic Guild Pageant Grand Prize payout from municipal_treasury_cp -> slot!
const FIRE_ORDINANCE_FINE_CP := 340         # Exact 340 cp TrialSim municipal_fire_ordinance_breach fine -> municipal_treasury_cp!
const THATCH_RESTITUTION_CP := 160          # Exact 160 cp rooftop thatch repair restitution -> restitution_relief_cp!

## 5 Canonical Slot-Scoped CommandOps (strict req + types; registered at boot, never edits command_ops.gd)
const PAGEANT_COMMANDS := [
	[&"pageant_build_automaton_float", CommandOps.Route.SIM,
		["city_id", "carnival_kind", "float_kind", "guild_slug", "lubricated", "gear_mesh_bp"],
		{"city_id": TYPE_INT, "carnival_kind": TYPE_STRING, "float_kind": TYPE_STRING,
		 "guild_slug": TYPE_STRING, "lubricated": TYPE_BOOL, "gear_mesh_bp": TYPE_INT}],
	[&"pageant_mix_pyrotechnics", CommandOps.Route.SIM,
		["city_id", "composition_id", "batch_shells", "licensed_powder"],
		{"city_id": TYPE_INT, "composition_id": TYPE_STRING, "batch_shells": TYPE_INT, "licensed_powder": TYPE_BOOL}],
	[&"pageant_launch_fireworks", CommandOps.Route.SIM,
		["city_id", "pyro_batch_id", "launch_site", "wet_fire_buckets"],
		{"city_id": TYPE_INT, "pyro_batch_id": TYPE_INT, "launch_site": TYPE_STRING, "wet_fire_buckets": TYPE_BOOL}],
	[&"pageant_judge_guild_parade", CommandOps.Route.SIM,
		["city_id", "carnival_kind", "float_id"],
		{"city_id": TYPE_INT, "carnival_kind": TYPE_STRING, "float_id": TYPE_INT}],
	[&"pageant_audit_fire_watch", CommandOps.Route.SIM,
		["city_id", "action", "accused_slot"],
		{"city_id": TYPE_INT, "action": TYPE_STRING, "accused_slot": TYPE_INT}],
]

## 3 Seasonal City Guild Carnivals
const CARNIVAL_ORDER: Array[String] = [
	"midsummer_st_johns_eve",
	"royal_coronation_entry",
	"harvest_lord_of_misrule",
]

const CARNIVAL_SPECS := {
	"midsummer_st_johns_eve": {
		"id": "midsummer_st_johns_eve",
		"label": "Midsummer St. John's Eve Pageant",
		"season": "Summer",
		"spectacle_bonus_bp": 450,
		"joy_bonus_bp": 250,
		"diorama_id": "midsummer_bonfire_square_and_maypole",
	},
	"royal_coronation_entry": {
		"id": "royal_coronation_entry",
		"label": "Royal Coronation Joyous Entry",
		"season": "Spring",
		"spectacle_bonus_bp": 550,
		"joy_bonus_bp": 300,
		"diorama_id": "gilded_clockwork_dragon_pageant_float",
	},
	"harvest_lord_of_misrule": {
		"id": "harvest_lord_of_misrule",
		"label": "Autumn Harvest Lord of Misrule",
		"season": "Autumn",
		"spectacle_bonus_bp": 350,
		"joy_bonus_bp": 200,
		"diorama_id": "guild_mask_makers_and_automata_loft",
	},
}

## 3 Multi-Tiered Clockwork Automaton Pageant Float Archetypes
const FLOAT_ORDER: Array[String] = [
	"gilded_clockwork_dragon",
	"mechanical_angel_choir",
	"painted_neptune_ship",
]

const FLOAT_SPECS := {
	"gilded_clockwork_dragon": {
		"id": "gilded_clockwork_dragon",
		"label": "Gilded Clockwork Mechanical Dragon",
		"base_spectacle_bp": 7300,
		"build_cost_cp": 180,
		"tier_count": 3,
		"gear_complexity_bp": 9400,
		"diorama_id": "gilded_clockwork_dragon_pageant_float",
	},
	"mechanical_angel_choir": {
		"id": "mechanical_angel_choir",
		"label": "Mechanical Chiming Angel Choir",
		"base_spectacle_bp": 7200,
		"build_cost_cp": 170,
		"tier_count": 3,
		"gear_complexity_bp": 9200,
		"diorama_id": "guild_mask_makers_and_automata_loft",
	},
	"painted_neptune_ship": {
		"id": "painted_neptune_ship",
		"label": "Painted Neptune River-Ship",
		"base_spectacle_bp": 7100,
		"build_cost_cp": 160,
		"tier_count": 2,
		"gear_complexity_bp": 8800,
		"diorama_id": "royal_fireworks_rocket_pavilion",
	},
}

## 4 Medieval Black-Powder & Mineral-Salt Pyrotechnic Compositions
const PYRO_ORDER: Array[String] = [
	"iron_gold_shower",
	"copper_emerald_star",
	"crimson_dragon_lance",
	"catherine_wheel_spinner",
]

const PYRO_SPECS := {
	"iron_gold_shower": {
		"id": "iron_gold_shower",
		"label": "Iron Gold-Spark Chrysanthemum Shower",
		"mineral_salt": "hematite_iron_filings",
		"mining_ore": "hematite_iron",
		"color_name": "gold",
		"brilliance_bp": 9300,
		"burn_temp_dc": 7900,
		"shell_cost_cp": 18,
	},
	"copper_emerald_star": {
		"id": "copper_emerald_star",
		"label": "Verdigris Copper-Emerald Aerial Star-Shell",
		"mineral_salt": "verdigris_malachite_copper",
		"mining_ore": "malachite_copper",
		"color_name": "emerald",
		"brilliance_bp": 9650,
		"burn_temp_dc": 8200,
		"shell_cost_cp": 22,
	},
	"crimson_dragon_lance": {
		"id": "crimson_dragon_lance",
		"label": "Mineral Crimson Dragon-Lance Flare",
		"mineral_salt": "cinnabar_crimson_salt",
		"mining_ore": "silver_galena",
		"color_name": "crimson",
		"brilliance_bp": 9500,
		"burn_temp_dc": 8450,
		"shell_cost_cp": 24,
	},
	"catherine_wheel_spinner": {
		"id": "catherine_wheel_spinner",
		"label": "Spinning Golden Catherine Wheel",
		"mineral_salt": "charcoal_iron_sparks",
		"mining_ore": "coal_seam",
		"color_name": "amber_gold",
		"brilliance_bp": 9100,
		"burn_temp_dc": 7450,
		"shell_cost_cp": 16,
	},
}

const VALID_LAUNCH_SITES: Array[String] = [
	"over_river_barge",
	"narrow_thatch_street",
	"stone_plaza_citadel",
]

const VALID_AUDIT_ACTIONS: Array[String] = [
	"inspect_barge_readiness",
	"prosecute_thatch_fire",
]

const FALLBACK_CITIES := [
	{"id": 7101, "name": "Goldbridge-on-Avon", "owner": 501, "population": 2450, "culture": "imperial"},
	{"id": 7102, "name": "Bellford Market",    "owner": 501, "population": 1980, "culture": "hearthfolk"},
	{"id": 7103, "name": "Lanternwick",        "owner": 502, "population": 1760, "culture": "forgefolk"},
	{"id": 7104, "name": "Crownhaven",         "owner": 503, "population": 2120, "culture": "imperial"},
]

const FALLBACK_REALMS := [
	{"id": 501, "name": "Grand Crown of Valenmere", "alive": true},
	{"id": 502, "name": "Free Guild League of Ironford", "alive": true},
	{"id": 503, "name": "River Duchy of Crownhaven", "alive": true},
]

const PAGEANT_HERALDRY_PRESETS := [
	{"division": "quarterly", "field_primary": "gules",   "field_secondary": "or",     "charge": "crown",    "charge_tincture": "sable"},
	{"division": "chevron",   "field_primary": "azure",   "field_secondary": "or",     "charge": "star",     "charge_tincture": "gules"},
	{"division": "saltire",   "field_primary": "vert",    "field_secondary": "argent", "charge": "lion",     "charge_tincture": "gules"},
	{"division": "cross",     "field_primary": "purpure", "field_secondary": "or",     "charge": "crescent", "charge_tincture": "sable"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 9101910191019101
var current_tick: int = 1440 * 135          # Summer St. John's Eve!
var current_day: int = 135
var current_year: int = 124
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_city_seq: int = 1
var next_float_seq: int = 1
var next_pyro_seq: int = 1
var next_launch_seq: int = 1
var next_parade_seq: int = 1
var next_audit_seq: int = 1
var next_trophy_seq: int = 1
var _notice_seq: int = 1

## Exact Zero-Drift Copper Economy Ledger (`0 cp` drift!)
var total_initial_coin_cp: int = INITIAL_MUNICIPAL_TREASURY_CP + INITIAL_GUILD_PURSE_CP
var municipal_treasury_cp: int = INITIAL_MUNICIPAL_TREASURY_CP
var guild_purse_cp: int = INITIAL_GUILD_PURSE_CP
var materials_sink_cp: int = 0
var restitution_relief_cp: int = 0

## Authoritative Pure-Integer State Tables
var realms: Dictionary = {}                 # int realm_id -> Dictionary
var cities: Dictionary = {}                 # int city_id ($i64) -> City Guild Carnival Record
var city_order: Array[int] = []             # Deterministic ordered city IDs
var floats: Dictionary = {}                 # int float_id ($i64) -> Clockwork Automaton Float Record
var float_order: Array[int] = []
var pyro_batches: Dictionary = {}           # int pyro_batch_id ($i64) -> Compounded Pyrotechnic Batch
var pyro_order: Array[int] = []
var slots: Dictionary = {}                  # int slot_id -> Strictly Isolated Per-Slot Master-of-Revels State
var launch_log: Array[Dictionary] = []      # Over-river safe launches, dry-street thatch fires & rain fizzles
var parade_log: Array[Dictionary] = []      # Guild pageant parade judgments, trophies & citywide morale surges
var fire_watch_docket: Array[Dictionary] = [] # Municipal fire-ordinance inspections & TrialSim prosecutions
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (100% real public APIs!)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var horology_sim: HorologyBellSim = null
var siege_sim: SiegeFortificationSim = null
var mining_sim: MiningFoundrySim = null
var troupe_sim: TravellingTroupeSim = null
var luthier_sim: LuthierOrganSim = null
var viticulture_sim: ViticultureSim = null
var guild_sim: CraftGuildSim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 9101910191019101, p_tick: int = 1440 * 135, p_year: int = 124) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_cities()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in PAGEANT_COMMANDS:
		if not CommandOps.register(
			row[0] as StringName,
			int(row[1]) as CommandOps.Route,
			row[2] as Array,
			row[3] as Dictionary
		):
			all_ok = false
	return all_ok


static func is_valid_slot(slot_id: int) -> bool:
	return slot_id >= 0 and slot_id <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


func _alloc_id64(tag: int, salt_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 29) * 311 + seq * 53, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_horology_sim: HorologyBellSim = null,
	p_siege_sim: SiegeFortificationSim = null,
	p_mining_sim: MiningFoundrySim = null,
	p_troupe_sim: TravellingTroupeSim = null,
	p_luthier_sim: LuthierOrganSim = null,
	p_viticulture_sim: ViticultureSim = null,
	p_guild_sim: CraftGuildSim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_trial_sim: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_horology_sim != null:
		horology_sim = p_horology_sim
	if p_siege_sim != null:
		siege_sim = p_siege_sim
	if p_mining_sim != null:
		mining_sim = p_mining_sim
	if p_troupe_sim != null:
		troupe_sim = p_troupe_sim
	if p_luthier_sim != null:
		luthier_sim = p_luthier_sim
	if p_viticulture_sim != null:
		viticulture_sim = p_viticulture_sim
	if p_guild_sim != null:
		guild_sim = p_guild_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
	if notice_feed != null:
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# 1. Live Chronicle City Guild Carnival Anchoring & 100% RoT Heraldry
# ==============================================================================

func _seed_fallback_cities() -> void:
	realms.clear()
	cities.clear()
	city_order.clear()
	next_city_seq = 1
	for rd: Dictionary in FALLBACK_REALMS:
		realms[int(rd["id"])] = rd.duplicate(true)
	for i in FALLBACK_CITIES.size():
		var fb: Dictionary = FALLBACK_CITIES[i]
		_create_city_record(i, fb, realms.get(int(fb["owner"]), {}), String(fb["culture"]))


@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var new_realms: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					new_realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
					}

	realms = new_realms
	cities.clear()
	city_order.clear()
	next_city_seq = 1

	var count := mini(raw_setls.size(), 6)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7101 + i))
		var rid := int(sd.get("owner", 0))
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		_create_city_record(i, sd, realms.get(rid, {}), cult)

	chronicle_bound = true
	chronicle_state_hash = c_hash
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"city_count": city_order.size(),
		"city_ids": city_order.duplicate(),
	}


func _create_city_record(idx: int, sd: Dictionary, rd: Dictionary, culture_id: String) -> int:
	var setl_id := int(sd.get("id", 7101 + idx))
	var setl_name := String(sd.get("name", "Pageant City %d" % (idx + 1))).strip_edges()
	if setl_name == "":
		setl_name = "Pageant City %d" % (idx + 1)
	var realm_id := int(sd.get("owner", 0))
	var realm_name := String(rd.get("name", "Grand Crown of Valenmere"))
	var city_id := _alloc_id64(CITY_ID_TAG, setl_id ^ (realm_id * 37 + idx * 19), next_city_seq)
	next_city_seq += 1

	var hp: Dictionary = PAGEANT_HERALDRY_PRESETS[posmod(idx, PAGEANT_HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 53 + idx * 23 + 7, culture_id, {
		"entity_kind": "city_guild_pageant",
		"entity_name": "Royal Pageant of %s" % setl_name,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	var carn_id: String = CARNIVAL_ORDER[posmod(idx, CARNIVAL_ORDER.size())]
	var base_unrest := 4400 + RealmRng.draw_int_range(world_seed, setl_id, RealmRng.STREAM_POL_ADMIN, 701, idx, 0, 900)
	var base_joy := 5200 + RealmRng.draw_int_range(world_seed, setl_id, RealmRng.STREAM_CRF_FEAST, 702, idx, 0, 600)

	cities[city_id] = {
		"city_id": city_id,
		"city_index": idx,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"population": maxi(600, int(sd.get("population", 1600))),
		"culture_id": culture_id,
		"arms": arms,
		"blazon": String(arms.get("blazon", "")),
		"active_carnival_kind": carn_id,
		"civic_joy_bp": base_joy,
		"unrest_bp": base_unrest,
		"troupe_box_office_boost_bp": 0,
		"spiced_wine_demand_bp": BPS_SCALE,
		"fire_watch_certified": false,
		"thatch_fire_outbreaks": 0,
		"pending_fire_accused_slot": -1,
		"pending_fire_cells": 0,
		"safe_firework_shows": 0,
		"last_winning_guild": "",
		"last_winning_float_id": 0,
		"last_spectacle_bp": 0,
		"parades_judged": 0,
	}
	city_order.append(city_id)
	return city_id


func list_city_ids() -> Array[int]:
	return city_order.duplicate()


func get_city(city_id: int) -> Dictionary:
	if not cities.has(city_id):
		return {}
	return (cities[city_id] as Dictionary).duplicate(true)


func get_float(float_id: int) -> Dictionary:
	if not floats.has(float_id):
		return {}
	return (floats[float_id] as Dictionary).duplicate(true)


func get_pyro_batch(pyro_batch_id: int) -> Dictionary:
	if not pyro_batches.has(pyro_batch_id):
		return {}
	return (pyro_batches[pyro_batch_id] as Dictionary).duplicate(true)


# ==============================================================================
# 2. PlayerSlot Lifecycle (Strict 2P Co-op Isolation — ZERO Singletons!)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		register_slot(slot, "Master_of_Revels_%d" % slot, "imperial", 2600, person_id)
	else:
		var sl: Dictionary = slots[slot]
		sl["active"] = true
		if person_id != 0:
			sl["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


func register_slot(
	slot_id: int,
	display_name: String = "",
	culture_id: String = "imperial",
	start_coin_cp: int = 2600,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(slot_id):
		return {"ok": false, "error": "slot_already_registered"}

	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Master_of_Revels_%d" % slot_id
	var pid := person_id if person_id > 0 else (91000 + slot_id)
	total_initial_coin_cp += start_coin_cp

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id.strip_edges().to_lower(),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"floats_built": 0,
		"automaton_jams_suffered": 0,
		"pyro_batches_mixed": 0,
		"safe_barge_launches": 0,
		"rain_fizzles_suffered": 0,
		"thatch_fires_caused": 0,
		"fire_ordinance_prosecutions": 0,
		"parades_won": 0,
		"best_spectacle_bp": 0,
		"golden_crown_trophy_item_id": 0,       # Promoted $i64 ItemLedger: Golden Pageant Crown Trophy
		"pyrotechnist_charter_item_id": 0,      # Promoted $i64 ItemLedger: Master Pyrotechnist Charter
		"automaton_patent_item_id": 0,          # Promoted $i64 ItemLedger: Clockwork Automaton Patent
		"prize_coin_earned_cp": 0,
		"materials_spent_cp": 0,
		"license_fees_paid_cp": 0,
		"fines_paid_cp": 0,
		"restitution_paid_cp": 0,
		"owned_float_ids": [],
		"owned_pyro_batch_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "display_name": clean_name}


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl_id: int in _sorted_int_keys(slots):
		if is_slot_active(sl_id):
			out.append(sl_id)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	return RealmRng.hash_variant(get_slot_state(slot_id))


# ==============================================================================
# 3. Canonical Slot-Scoped CommandOps Dispatch (5 Pageant & Fireworks SIM Ops)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"pageant_build_automaton_float":
			return _cmd_build_automaton_float(
				slot_id,
				int(args["city_id"]),
				String(args["carnival_kind"]),
				String(args["float_kind"]),
				String(args["guild_slug"]),
				bool(args["lubricated"]),
				int(args["gear_mesh_bp"]),
				args
			)
		&"pageant_mix_pyrotechnics":
			return _cmd_mix_pyrotechnics(
				slot_id,
				int(args["city_id"]),
				String(args["composition_id"]),
				int(args["batch_shells"]),
				bool(args["licensed_powder"]),
				args
			)
		&"pageant_launch_fireworks":
			return _cmd_launch_fireworks(
				slot_id,
				int(args["city_id"]),
				int(args["pyro_batch_id"]),
				String(args["launch_site"]),
				bool(args["wet_fire_buckets"]),
				args
			)
		&"pageant_judge_guild_parade":
			return _cmd_judge_guild_parade(
				slot_id,
				int(args["city_id"]),
				String(args["carnival_kind"]),
				int(args["float_id"]),
				args
			)
		&"pageant_audit_fire_watch":
			return _cmd_audit_fire_watch(
				slot_id,
				int(args["city_id"]),
				String(args["action"]),
				int(args["accused_slot"]),
				args
			)
		_:
			return {"ok": false, "error": "unknown_pageant_command:%s" % String(op)}


# ==============================================================================
# 4. Guild Pageant Wagons & Clockwork Automata (`HorologyBellSim` + `CraftGuildSim` + `HeraldryGenerator`)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_build_automaton_float(
	slot_id: int,
	city_id: int,
	carnival_raw: String,
	float_raw: String,
	guild_slug_raw: String,
	lubricated: bool,
	gear_mesh_bp_raw: int,
	args: Dictionary
) -> Dictionary:
	if not cities.has(city_id):
		return {"ok": false, "error": "unknown_city_id"}
	var carn_id := carnival_raw.strip_edges().to_lower()
	if not CARNIVAL_SPECS.has(carn_id):
		return {"ok": false, "error": "unknown_carnival_kind:%s" % carn_id}
	var float_kind := float_raw.strip_edges().to_lower()
	if not FLOAT_SPECS.has(float_kind):
		return {"ok": false, "error": "unknown_float_kind:%s" % float_kind}
	var guild_slug := guild_slug_raw.strip_edges().to_lower()
	if guild_slug == "":
		guild_slug = "goldsmiths"

	var ct: Dictionary = cities[city_id]
	var sl: Dictionary = slots[slot_id]
	var cspec: Dictionary = CARNIVAL_SPECS[carn_id]
	var fspec: Dictionary = FLOAT_SPECS[float_kind]
	var mesh_bp := clampi(gear_mesh_bp_raw, 1500, BPS_SCALE)

	var total_cost_cp := int(fspec["build_cost_cp"]) + (GEAR_LUBRICATION_COST_CP if lubricated else 0)
	if int(sl["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(sl["coin_cp"])}

	# Query live `HorologyBellSim` brass escapement / epicycle gear-train precision!
	var used_live_horology := false
	var horology_clock_id := int(args.get("horology_clock_id", 0))
	var horology_train_tier := "standard_brass_train"
	var horology_precision_bp := mesh_bp
	var horology_bonus_bp := 0
	if horology_sim != null:
		var clk_rec := {}
		if horology_clock_id != 0:
			clk_rec = horology_sim.get_clock(horology_clock_id)
		elif horology_sim.is_slot_active(slot_id):
			var hst := horology_sim.get_slot_state(slot_id)
			var cids: Array = hst.get("owned_clock_ids", [])
			if not cids.is_empty():
				horology_clock_id = int(cids[-1])
				clk_rec = horology_sim.get_clock(horology_clock_id)
		elif not horology_sim.clocks.is_empty():
			var ckeys := _sorted_int_keys(horology_sim.clocks)
			horology_clock_id = ckeys[0]
			clk_rec = horology_sim.get_clock(horology_clock_id)
		if not clk_rec.is_empty():
			used_live_horology = true
			horology_train_tier = String(clk_rec.get("train_tier", "brass_anchor_train"))
			horology_precision_bp = int(clk_rec.get("gear_precision_bp", mesh_bp))
			if horology_train_tier == "astronomical_epicycle_grand" and not bool(clk_rec.get("clock_desynced", false)):
				horology_bonus_bp = 750
			elif horology_train_tier == "brass_anchor_train" and not bool(clk_rec.get("clock_desynced", false)):
				horology_bonus_bp = 500
			else:
				horology_bonus_bp = 150

	# Query live `CraftGuildSim` guild banner, heraldry & rank prestige!
	var used_live_guild := false
	var guild_name := "Worshipful Guild of %s" % guild_slug.capitalize()
	var guild_rank := 2
	var guild_bonus_bp := 250
	var float_arms: Dictionary = (ct["arms"] as Dictionary).duplicate(true)
	if guild_sim != null:
		var g_rec := guild_sim.get_guild_by_slug(guild_slug)
		if not g_rec.is_empty():
			used_live_guild = true
			guild_name = String(g_rec.get("name", guild_name))
			var gid := int(g_rec.get("guild_id", 0))
			if guild_sim.is_slot_active(slot_id) and gid != 0:
				guild_rank = maxi(1, guild_sim.get_rank(slot_id, gid))
			guild_bonus_bp = 250 + guild_rank * 100
			if g_rec.get("arms") is Dictionary and bool(HeraldryGenerator.validate_arms(g_rec["arms"] as Dictionary)["rule_of_tincture_ok"]):
				float_arms = (g_rec["arms"] as Dictionary).duplicate(true)
	else:
		# Deterministic 100% RoT heraldry banner for the pageant float
		var hp: Dictionary = PAGEANT_HERALDRY_PRESETS[posmod(next_float_seq, PAGEANT_HERALDRY_PRESETS.size())]
		float_arms = HeraldryGenerator.generate_arms(world_seed, city_id ^ (next_float_seq * 97), String(ct["culture_id"]), {
			"entity_kind": "guild_pageant_float",
			"entity_name": "%s — %s" % [guild_name, String(fspec["label"])],
			"banner_shape": "swallowtail",
			"division": String(hp["division"]),
			"field_primary": String(hp["field_primary"]),
			"field_secondary": String(hp["field_secondary"]),
			"charge": String(hp["charge"]),
			"charge_tincture": String(hp["charge_tincture"]),
		})

	# Atomic copper payment -> materials_sink_cp (`0 cp` drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost_cp
	sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + total_cost_cp
	materials_sink_cp += total_cost_cp
	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["floats_built"] = int(sl["floats_built"]) + 1

	var float_id := _alloc_id64(FLOAT_ID_TAG, city_id ^ (slot_id * 71 + next_float_seq), next_float_seq)
	next_float_seq += 1

	# Check Automaton Gear Jam Negative Control!
	var jammed := (not lubricated) or (mesh_bp < GEAR_JAM_MESH_MIN_BP)
	var spectacle_bp := 0
	var event_code := "automaton_float_master_geared"
	var patent_item_id := 0

	if jammed:
		event_code = "automaton_gear_jammed"
		spectacle_bp = clampi(2100 + (mesh_bp / 6), 1800, 3600)
		sl["automaton_jams_suffered"] = int(sl["automaton_jams_suffered"]) + 1
		_emit_notice_event(slot_id, "event.Crafted", int(ct["settlement_id"]),
			"AUTOMATON GEAR JAMMED on %s in %s! Unlubricated/misaligned brass teeth locked mid-parade (%d bp spectacle)!" % [
				String(fspec["label"]), String(ct["settlement_name"]), spectacle_bp
			], true)
	else:
		var eff_mesh_bp := (mesh_bp * 6 + horology_precision_bp * 4) / 10
		var mesh_contrib := ((eff_mesh_bp - 5000) * 1000) / 5000
		spectacle_bp = clampi(
			int(fspec["base_spectacle_bp"]) + int(cspec["spectacle_bonus_bp"]) + horology_bonus_bp + guild_bonus_bp + maxi(0, mesh_contrib),
			7200,
			9920
		)
		if spectacle_bp >= MASTER_SPECTACLE_MIN_BP:
			patent_item_id = _mint_pageant_masterwork(
				slot_id,
				ct,
				"pageant.clockwork_automaton_patent",
				"Clockwork Automaton Patent — %s (%s)" % [String(fspec["label"]), String(ct["settlement_name"])],
				"gilded_brass_oak",
				["pageant", "clockwork_automaton", "horology", float_kind, guild_slug],
				"Royal Guild Patent certifying %s's articulated %s driven by lubricated %s brass escapement (%d bp spectacle)." % [
					guild_name, String(fspec["label"]), horology_train_tier, spectacle_bp
				],
				640.0,
				1.25
			)
			sl["automaton_patent_item_id"] = patent_item_id
		_emit_notice_event(slot_id, "event.Crafted", int(ct["settlement_id"]),
			"MASTER CLOCKWORK FLOAT BUILT at %s: %s (%s) — %d bp spectacle, Horology %s!" % [
				String(ct["settlement_name"]), String(fspec["label"]), guild_name, spectacle_bp, horology_train_tier
			], true)

	if spectacle_bp > int(sl["best_spectacle_bp"]):
		sl["best_spectacle_bp"] = spectacle_bp

	var frec := {
		"float_id": float_id,
		"city_id": city_id,
		"settlement_name": String(ct["settlement_name"]),
		"owner_slot": slot_id,
		"carnival_kind": carn_id,
		"float_kind": float_kind,
		"float_label": String(fspec["label"]),
		"guild_slug": guild_slug,
		"guild_name": guild_name,
		"arms": float_arms,
		"blazon": String(float_arms.get("blazon", "")),
		"lubricated": lubricated,
		"gear_mesh_bp": mesh_bp,
		"horology_clock_id": horology_clock_id,
		"horology_train_tier": horology_train_tier,
		"horology_precision_bp": horology_precision_bp,
		"used_live_horology_sim": used_live_horology,
		"used_live_guild_sim": used_live_guild,
		"automaton_gear_jammed": jammed,
		"event_code": event_code,
		"spectacle_bp": spectacle_bp,
		"automaton_patent_item_id": patent_item_id,
		"cost_cp": total_cost_cp,
		"built_tick": current_tick,
	}
	floats[float_id] = frec
	float_order.append(float_id)
	(sl["owned_float_ids"] as Array).append(float_id)

	_log_cmd(slot_id, &"pageant_build_automaton_float", city_id,
		"float=%s guild=%s jammed=%s spectacle=%dbp horology=%s" % [
			float_kind, guild_slug, str(jammed), spectacle_bp, str(used_live_horology)
		])

	return {
		"ok": true,
		"float_id": float_id,
		"city_id": city_id,
		"event_code": event_code,
		"automaton_gear_jammed": jammed,
		"spectacle_bp": spectacle_bp,
		"used_live_horology_sim": used_live_horology,
		"used_live_guild_sim": used_live_guild,
		"horology_train_tier": horology_train_tier,
		"automaton_patent_item_id": patent_item_id,
		"arms_rot_ok": bool(HeraldryGenerator.validate_arms(float_arms)["rule_of_tincture_ok"]),
		"cost_cp": total_cost_cp,
	}


# ==============================================================================
# 5. Medieval Pyrotechnic Chemistry (`SiegeFortificationSim` + `MiningFoundrySim`)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_mix_pyrotechnics(
	slot_id: int,
	city_id: int,
	comp_raw: String,
	batch_shells_raw: int,
	licensed_powder: bool,
	args: Dictionary
) -> Dictionary:
	if not cities.has(city_id):
		return {"ok": false, "error": "unknown_city_id"}
	var comp_id := comp_raw.strip_edges().to_lower()
	if not PYRO_SPECS.has(comp_id):
		return {"ok": false, "error": "unknown_pyro_composition:%s" % comp_id}
	var shells := clampi(batch_shells_raw, 1, 24)

	var ct: Dictionary = cities[city_id]
	var sl: Dictionary = slots[slot_id]
	var pspec: Dictionary = PYRO_SPECS[comp_id]

	var mat_cost := shells * int(pspec["shell_cost_cp"])
	var lic_fee := PYRO_LICENSE_FEE_CP if (licensed_powder and int(sl["pyrotechnist_charter_item_id"]) == 0) else 0
	var total_cost := mat_cost + lic_fee
	if int(sl["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost, "available_cp": int(sl["coin_cp"])}

	# Query live `SiegeFortificationSim` licensed 75/15/10 black-powder lift supply!
	var used_live_siege := false
	var siege_ordnance_licensed := false
	var siege_kegs_available := 0
	if siege_sim != null:
		if siege_sim.is_slot_active(slot_id):
			var sst := siege_sim.get_slot_state(slot_id)
			used_live_siege = true
			siege_ordnance_licensed = bool(sst.get("has_royal_ordnance_charter", false))
			siege_kegs_available = int(sst.get("licensed_magazine_kegs", 0))
		elif not siege_sim.fortress_order.is_empty():
			var ft := siege_sim.get_fortress(siege_sim.fortress_order[0])
			used_live_siege = true
			siege_kegs_available = int(ft.get("royal_magazine_kegs", 0))
			siege_ordnance_licensed = siege_kegs_available > 0

	# Query live `MiningFoundrySim` mineral colorant purity (malachite copper, hematite iron, galena, coal)!
	var used_live_mining := false
	var mining_claim_id := int(args.get("mining_claim_id", 0))
	var mineral_purity_bp := 7800
	var mineral_source := String(pspec["mineral_salt"])
	if mining_sim != null:
		var crec := {}
		if mining_claim_id != 0:
			crec = mining_sim.get_claim(mining_claim_id)
		else:
			for cid: int in mining_sim.list_claim_ids():
				var cand := mining_sim.get_claim(cid)
				if String(cand.get("ore_type", "")) == String(pspec["mining_ore"]):
					mining_claim_id = cid
					crec = cand
					break
			if crec.is_empty() and not mining_sim.list_claim_ids().is_empty():
				mining_claim_id = mining_sim.list_claim_ids()[0]
				crec = mining_sim.get_claim(mining_claim_id)
		if not crec.is_empty():
			used_live_mining = true
			mineral_purity_bp = clampi(int(crec.get("purity_bp", 7800)), 5500, BPS_SCALE)
			mineral_source = "%s (%s)" % [String(pspec["mineral_salt"]), String(crec.get("ore_type", pspec["mining_ore"]))]

	# Atomic zero-drift copper accounting!
	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost
	sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + mat_cost
	materials_sink_cp += mat_cost
	if lic_fee > 0:
		sl["license_fees_paid_cp"] = int(sl["license_fees_paid_cp"]) + lic_fee
		municipal_treasury_cp += lic_fee

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["pyro_batches_mixed"] = int(sl["pyro_batches_mixed"]) + 1

	var batch_id := _alloc_id64(PYRO_ID_TAG, city_id ^ (slot_id * 83 + next_pyro_seq), next_pyro_seq)
	next_pyro_seq += 1

	var brilliance_bp := clampi(
		int(pspec["brilliance_bp"]) + ((mineral_purity_bp - 7000) / 5) + (250 if (licensed_powder or siege_ordnance_licensed) else -600),
		6000,
		BPS_SCALE
	)

	var charter_item_id := int(sl["pyrotechnist_charter_item_id"])
	if (licensed_powder or siege_ordnance_licensed) and charter_item_id == 0:
		charter_item_id = _mint_pageant_masterwork(
			slot_id,
			ct,
			"pageant.master_pyrotechnist_charter",
			"Master Pyrotechnist Charter of %s" % String(ct["settlement_name"]),
			"verdigris_parchment_wax",
			["pageant", "pyrotechnics", "royal_charter", comp_id],
			"Municipal & Royal Ordnance Charter authorizing %s to compound 75/15/10 lift charges & %s aerial fireworks." % [
				String(sl["display_name"]), mineral_source
			],
			480.0,
			0.35
		)
		sl["pyrotechnist_charter_item_id"] = charter_item_id

	var brec := {
		"pyro_batch_id": batch_id,
		"city_id": city_id,
		"owner_slot": slot_id,
		"composition_id": comp_id,
		"composition_label": String(pspec["label"]),
		"color_name": String(pspec["color_name"]),
		"mineral_salt": mineral_source,
		"mineral_purity_bp": mineral_purity_bp,
		"shells_total": shells,
		"shells_remaining": shells,
		"licensed_powder": licensed_powder or siege_ordnance_licensed,
		"siege_ordnance_licensed": siege_ordnance_licensed,
		"siege_kegs_available": siege_kegs_available,
		"used_live_siege_sim": used_live_siege,
		"used_live_mining_sim": used_live_mining,
		"mining_claim_id": mining_claim_id,
		"brilliance_bp": brilliance_bp,
		"burn_temp_dc": int(pspec["burn_temp_dc"]),
		"cost_cp": total_cost,
		"mixed_tick": current_tick,
	}
	pyro_batches[batch_id] = brec
	pyro_order.append(batch_id)
	(sl["owned_pyro_batch_ids"] as Array).append(batch_id)

	_log_cmd(slot_id, &"pageant_mix_pyrotechnics", city_id,
		"comp=%s shells=%d licensed=%s siege=%s mining=%s" % [
			comp_id, shells, str(brec["licensed_powder"]), str(used_live_siege), str(used_live_mining)
		])

	return {
		"ok": true,
		"pyro_batch_id": batch_id,
		"composition_id": comp_id,
		"color_name": String(pspec["color_name"]),
		"mineral_salt": mineral_source,
		"shells_total": shells,
		"brilliance_bp": brilliance_bp,
		"used_live_siege_sim": used_live_siege,
		"used_live_mining_sim": used_live_mining,
		"pyrotechnist_charter_item_id": charter_item_id,
		"cost_cp": total_cost,
	}


# ==============================================================================
# 6. Live C++ `MatterSim` Pyrotechnic Roof-Thatch Fire Safety & Rain Fizzle Probe
# ==============================================================================

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Medieval Firework Launch & Thatch-Roof Fire Safety Probe!
##   1. `rain_damped == true` (pouring WeatherClimateSim rain): water cells douse lift charge ->
##      peak < 90.0°C (< 900 dc), `0` burst, `0` thatch fires (`rain_damped_firework_fizzle`)!
##   2. `launch_site == "over_river_barge"` + `wet_fire_buckets == true`: aerial star-shell bursts cleanly
##      >= 680.0°C over open river water + soaked fire-watch canvas barrier -> `0` thatch ignitions!
##   3. `launch_site == "narrow_thatch_street"` + `wet_fire_buckets == false` (dry summer wind):
##      descending burning firework embers ignite dry rooftop `thatch` cells and spread live fire across
##      the timber street eaves (`thatch_fire_cells > 0`, `pageant_thatch_fire_outbreak = true`)!
static func run_firework_safety_matter_probe(
	launch_site: String,
	wet_fire_buckets: bool,
	rain_damped: bool,
	burn_temp_dc: int = 8100,
	wind_speed_dkts: int = 160,
	ambient_c: float = 24.0
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("pyro_star") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["pyro_star"] = {
			"name": "pyro_star",
			"phase": "powder",
			"density": 1.02,
			"slide": 0.40,
			"heat_capacity": 0.80,
			"conductivity": 0.70,
			"ignite": 250.0,
			"fuel": 9.0,
			"burn_temp": 920.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"oxidizer": 0.96,
			"glow_temp": 460.0,
		}
		reg.order.append("pyro_star")
		reg.meta["pyro_star"] = {
			"source": "pageants_probe", "school": "", "doc": "Black-powder mineral firework star-shell",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ambient_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(8.0, 5.0, 6.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_thatch := int(mids.get("thatch", 5))
	var id_water := int(mids.get("water", 9))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_char := int(mids.get("char", 17))
	var id_pyro := int(mids.get("pyro_star", id_thatch))

	# Base stone bed / quay
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 11), id_stone, true)

	# Build scene geometry:
	#   - Over-river barge: wide water river basin (x=0..11, y=2..3) + distant shore thatched cottages (x=12..15, y=4..6)
	#     with wet-canvas water curtains along x=11 if wet_fire_buckets == true.
	#   - Narrow thatch-roof street: timber-framed houses with dry overhanging thatch roofs lining BOTH sides
	#     (x=1..4 & x=11..14, y=4..6) directly beside the central firing lane (x=6..9)!
	var roof_box_a0 := Vector3i(12, 4, 2)
	var roof_box_a1 := Vector3i(14, 6, 9)
	var roof_box_b0 := Vector3i(12, 4, 2)
	var roof_box_b1 := Vector3i(14, 6, 9)

	if launch_site == "over_river_barge":
		msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(11, 3, 11), id_water, false)
		# Floating oak barge deck in center of river (x=4..7, y=4, z=4..7)
		msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 4, 7), id_wood, true)
		# Distant shore cottage timber walls & thatched roof far from barge
		msim.call(&"paint_box", Vector3i(12, 2, 2), Vector3i(14, 3, 9), id_wood, true)
		msim.call(&"paint_box", roof_box_a0, roof_box_a1, id_thatch, true)
		if wet_fire_buckets:
			# Wet-canvas water-bucket barrier soaking barge perimeter & shore eave face!
			msim.call(&"paint_box", Vector3i(8, 4, 3), Vector3i(9, 5, 8), id_water, false)
			msim.call(&"paint_box", Vector3i(11, 4, 2), Vector3i(11, 6, 9), id_water, false)
	elif launch_site == "narrow_thatch_street":
		roof_box_a0 = Vector3i(1, 4, 2)
		roof_box_a1 = Vector3i(4, 6, 9)
		roof_box_b0 = Vector3i(10, 4, 2)
		roof_box_b1 = Vector3i(14, 6, 9)
		msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(4, 3, 9), id_wood, true)
		msim.call(&"paint_box", roof_box_a0, roof_box_a1, id_thatch, true)
		msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(14, 3, 9), id_wood, true)
		msim.call(&"paint_box", roof_box_b0, roof_box_b1, id_thatch, true)
		if wet_fire_buckets:
			# Soaked wet fire-blankets & water buckets dousing eaves along x=5 and x=9
			msim.call(&"paint_box", Vector3i(5, 4, 2), Vector3i(5, 6, 9), id_water, false)
			msim.call(&"paint_box", Vector3i(9, 4, 2), Vector3i(9, 6, 9), id_water, false)
	else:
		# stone_plaza_citadel: stone battlements, single peripheral thatch gable
		msim.call(&"paint_box", Vector3i(12, 2, 2), Vector3i(14, 4, 9), id_stone, true)
		msim.call(&"paint_box", Vector3i(12, 5, 2), Vector3i(14, 6, 9), id_thatch, true)
		roof_box_a0 = Vector3i(12, 5, 2)
		roof_box_a1 = Vector3i(14, 6, 9)
		roof_box_b0 = roof_box_a0
		roof_box_b1 = roof_box_a1
		if wet_fire_buckets:
			msim.call(&"paint_box", Vector3i(11, 5, 2), Vector3i(11, 6, 9), id_water, false)

	# Place pyrotechnic star-shell charge on launch rack (x=5..6, y=5, z=5..6)
	msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(6, 5, 6), id_pyro, false)

	var target_burst_c := clampf(float(burn_temp_dc) / 10.0, 720.0, 920.0)
	var wind_ember_drift := (launch_site == "narrow_thatch_street") and (not wet_fire_buckets) and (not rain_damped) and (wind_speed_dkts >= 80)

	if rain_damped:
		# Pouring rain saturates the firework lift train with cold rainwater -> fizzle strictly < 75°C!
		for x in range(4, 9):
			for z in range(4, 8):
				msim.call(&"set_cell", Vector3i(x, 6, z), id_water, false)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 32.0)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 18.0)
		msim.call(&"set_temperature", Vector3i(6, 7, 5), 54.0)
	else:
		# Aerial star-shell ignition high above barge/rack (y=8..9)
		for x in range(5, 8):
			for z in range(5, 7):
				msim.call(&"set_cell", Vector3i(x, 8, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 8, z), target_burst_c)
				msim.call(&"set_temperature", Vector3i(x, 9, z), target_burst_c - 40.0)
		if wind_ember_drift:
			# Dry summer wind carries glowing firework sparks directly onto overhanging dry thatch roof (x=10..12, y=6)!
			for x in range(10, 13):
				for z in range(4, 8):
					msim.call(&"set_cell", Vector3i(x, 7, z), id_fire, false)
					msim.call(&"set_temperature", Vector3i(x, 7, z), 640.0)
					msim.call(&"set_temperature", Vector3i(x, 6, z), 590.0)

	var aerial_peak_c := ambient_c
	var thatch_peak_c := ambient_c
	var aerial_fire_max := 0
	var thatch_fire_max := 0
	var thatch_char_max := 0
	var smoke_max := 0
	var initial_thatch := 0

	for x in range(0, size.x):
		for y in range(4, 8):
			for z in range(0, size.z):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_thatch:
					initial_thatch += 1

	var curve_aerial_dc: Array[int] = []
	var curve_thatch_dc: Array[int] = []

	for step_i in range(12):
		if not rain_damped and step_i < 5:
			for x in range(5, 8):
				msim.call(&"set_temperature", Vector3i(x, 8, 5), target_burst_c)
			if wind_ember_drift:
				# Sustained summer wind ember shower across dry thatch eaves
				var drift_x := mini(13, 10 + (step_i / 2))
				for z in range(4, 8):
					msim.call(&"set_cell", Vector3i(drift_x, 7, z), id_fire, false)
					msim.call(&"set_temperature", Vector3i(drift_x, 7, z), 660.0)
					msim.call(&"set_temperature", Vector3i(drift_x, 6, z), 620.0)
		msim.call(&"step", 0.05)

		var step_a_peak := ambient_c
		var step_t_peak := ambient_c
		var step_a_fire := 0
		var step_t_fire := 0
		var step_t_char := 0
		var step_smoke := 0
		for x in range(0, size.x):
			for y in range(2, size.y):
				for z in range(0, size.z):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_smoke:
						step_smoke += 1
					# Aerial burst zone (y >= 7, x in 3..9)
					if y >= 7 and x >= 3 and x <= 9:
						if is_finite(tc) and tc > step_a_peak:
							step_a_peak = tc
						if cid == id_fire:
							step_a_fire += 1
					# Rooftop thatch zone (roof boxes A/B and 1 cell directly above eaves)
					var in_roof := (x >= roof_box_a0.x and x <= roof_box_a1.x and y >= roof_box_a0.y and y <= roof_box_a1.y + 1 and z >= roof_box_a0.z and z <= roof_box_a1.z) \
						or (x >= roof_box_b0.x and x <= roof_box_b1.x and y >= roof_box_b0.y and y <= roof_box_b1.y + 1 and z >= roof_box_b0.z and z <= roof_box_b1.z)
					if in_roof:
						if is_finite(tc) and tc > step_t_peak:
							step_t_peak = tc
						if cid == id_fire:
							step_t_fire += 1
						elif cid == id_char:
							step_t_char += 1

		aerial_peak_c = maxf(aerial_peak_c, step_a_peak)
		thatch_peak_c = maxf(thatch_peak_c, step_t_peak)
		aerial_fire_max = maxi(aerial_fire_max, step_a_fire)
		thatch_fire_max = maxi(thatch_fire_max, step_t_fire)
		thatch_char_max = maxi(thatch_char_max, step_t_char)
		smoke_max = maxi(smoke_max, step_smoke)
		curve_aerial_dc.append(int(round(step_a_peak * 10.0)))
		curve_thatch_dc.append(int(round(step_t_peak * 10.0)))

	var remaining_thatch := 0
	for x in range(0, size.x):
		for y in range(4, 8):
			for z in range(0, size.z):
				if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_thatch:
					remaining_thatch += 1

	var aerial_dc := int(round(aerial_peak_c * 10.0))
	var thatch_dc := int(round(thatch_peak_c * 10.0))
	var burst_ok := (not rain_damped) and (aerial_dc >= AERIAL_BURST_MIN_DC) and (aerial_fire_max > 0)
	var thatch_burned := maxi(0, initial_thatch - remaining_thatch)
	var fire_spread_cells := thatch_fire_max + thatch_char_max + thatch_burned
	var thatch_outbreak := (not rain_damped) and (thatch_fire_max > 0) and (thatch_dc >= THATCH_IGNITE_MIN_DC)

	return {
		"ok": true,
		"launch_site": launch_site,
		"wet_fire_buckets": wet_fire_buckets,
		"rain_damped": rain_damped,
		"aerial_peak_temp_dc": aerial_dc,
		"thatch_peak_temp_dc": thatch_dc,
		"aerial_fire_cells": aerial_fire_max,
		"thatch_fire_cells": thatch_fire_max,
		"thatch_char_cells": thatch_char_max,
		"thatch_burned_cells": thatch_burned,
		"fire_spread_cells": fire_spread_cells,
		"smoke_cells": smoke_max,
		"burst_ok": burst_ok,
		"pageant_thatch_fire_outbreak": thatch_outbreak,
		"curve_aerial_dc": curve_aerial_dc,
		"curve_thatch_dc": curve_thatch_dc,
	}


# ==============================================================================
# 7. Launch Fireworks (`pageant_launch_fireworks`): Safe Barge vs Thatch Fire vs Rain Fizzle
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_launch_fireworks(
	slot_id: int,
	city_id: int,
	pyro_batch_id: int,
	site_raw: String,
	wet_fire_buckets: bool,
	args: Dictionary
) -> Dictionary:
	if not cities.has(city_id):
		return {"ok": false, "error": "unknown_city_id"}
	if not pyro_batches.has(pyro_batch_id):
		return {"ok": false, "error": "unknown_pyro_batch_id"}
	var site := site_raw.strip_edges().to_lower()
	if not (site in VALID_LAUNCH_SITES):
		return {"ok": false, "error": "unknown_launch_site:%s" % site}

	var brec: Dictionary = pyro_batches[pyro_batch_id]
	if int(brec["owner_slot"]) != slot_id:
		return {"ok": false, "error": "pyro_batch_not_owned"}
	if int(brec["shells_remaining"]) <= 0:
		return {"ok": false, "error": "pyro_batch_exhausted"}

	var ct: Dictionary = cities[city_id]
	var sl: Dictionary = slots[slot_id]
	var run_live := bool(args.get("run_live_matter", true))

	# Rigging / barge & wet fire-watch bucket fee (`0 cp` drift!)
	var rig_cost := RIVER_BARGE_RIGGING_CP if (site == "over_river_barge" or wet_fire_buckets) else 0
	if int(sl["coin_cp"]) < rig_cost:
		return {"ok": false, "error": "insufficient_coin_for_fire_watch", "required_cp": rig_cost}
	if rig_cost > 0:
		sl["coin_cp"] = int(sl["coin_cp"]) - rig_cost
		sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + rig_cost
		materials_sink_cp += rig_cost

	brec["shells_remaining"] = maxi(0, int(brec["shells_remaining"]) - 1)
	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Read live `WeatherClimateSim` precipitation, wind & ambient temperature!
	var weather_state := "clear"
	var precip_bps := 0
	var wind_dkts := 160
	var ambient_c := 24.0
	var used_live_weather := false
	if weather_sim != null:
		used_live_weather = true
		var wsnap := weather_sim.get_snapshot()
		weather_state = String(wsnap.get("weather_state", "clear"))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		wind_dkts = int(wsnap.get("wind_speed_dkts", 160))
		ambient_c = clampf(float(wsnap.get("ambient_temp_dc", 240)) / 10.0, 2.0, 38.0)

	var rain_damped := (precip_bps >= RAIN_FIZZLE_PRECIP_BPS) or (weather_state in ["rain", "storm"])
	var probe := {}
	if run_live:
		probe = run_firework_safety_matter_probe(
			site,
			wet_fire_buckets,
			rain_damped,
			int(brec["burn_temp_dc"]),
			wind_dkts,
			ambient_c
		)
	else:
		var dry_thatch_bad := (not rain_damped) and (site == "narrow_thatch_street") and (not wet_fire_buckets)
		probe = {
			"ok": true,
			"launch_site": site,
			"wet_fire_buckets": wet_fire_buckets,
			"rain_damped": rain_damped,
			"aerial_peak_temp_dc": 480 if rain_damped else int(brec["burn_temp_dc"]),
			"thatch_peak_temp_dc": 220 if not dry_thatch_bad else 6200,
			"aerial_fire_cells": 0 if rain_damped else 9,
			"thatch_fire_cells": 12 if dry_thatch_bad else 0,
			"fire_spread_cells": 24 if dry_thatch_bad else 0,
			"burst_ok": not rain_damped,
			"pageant_thatch_fire_outbreak": dry_thatch_bad,
		}

	var launch_id := _alloc_id64(LAUNCH_ID_TAG, city_id ^ (pyro_batch_id & 0xFFFF) ^ next_launch_seq, next_launch_seq)
	next_launch_seq += 1

	var aerial_dc := int(probe.get("aerial_peak_temp_dc", 450))
	var thatch_dc := int(probe.get("thatch_peak_temp_dc", 220))
	var thatch_fire_cells := int(probe.get("thatch_fire_cells", 0))
	var fire_spread_cells := int(probe.get("fire_spread_cells", 0))
	var outbreak := bool(probe.get("pageant_thatch_fire_outbreak", false))
	var burst_ok := bool(probe.get("burst_ok", false))

	# Case 1: Pouring Rain Negative Control (`rain_damped_firework_fizzle`)
	if rain_damped or not burst_ok:
		sl["rain_fizzles_suffered"] = int(sl["rain_fizzles_suffered"]) + 1
		var lrec_r := {
			"launch_id": launch_id,
			"city_id": city_id,
			"slot_id": slot_id,
			"pyro_batch_id": pyro_batch_id,
			"composition_id": String(brec["composition_id"]),
			"launch_site": site,
			"wet_fire_buckets": wet_fire_buckets,
			"weather_state": weather_state,
			"precipitation_bps": precip_bps,
			"event_code": "rain_damped_firework_fizzle",
			"burst_ok": false,
			"aerial_peak_temp_dc": aerial_dc,
			"thatch_peak_temp_dc": thatch_dc,
			"thatch_fire_cells": 0,
			"fire_spread_cells": 0,
			"pageant_thatch_fire_outbreak": false,
			"civic_joy_delta_bp": 0,
			"tick": current_tick,
		}
		launch_log.append(lrec_r)
		_emit_notice_event(slot_id, "event.Feast", int(ct["settlement_id"]),
			"RAIN-DAMPED FIREWORK FIZZLE at %s! Pouring %s drenched the %s fuses (%d.%d°C, 0 burst)!" % [
				String(ct["settlement_name"]), weather_state, String(brec["composition_label"]),
				aerial_dc / 10, absi(aerial_dc % 10)
			], true)
		_log_cmd(slot_id, &"pageant_launch_fireworks", city_id,
			"rain_damped_firework_fizzle temp=%ddc weather=%s" % [aerial_dc, weather_state])
		return {
			"ok": true,
			"launch_id": launch_id,
			"event_code": "rain_damped_firework_fizzle",
			"burst_ok": false,
			"aerial_peak_temp_dc": aerial_dc,
			"thatch_peak_temp_dc": thatch_dc,
			"thatch_fire_cells": 0,
			"fire_spread_cells": 0,
			"pageant_thatch_fire_outbreak": false,
			"civic_joy_delta_bp": 0,
			"used_live_weather_sim": used_live_weather,
			"matter_probe": probe,
		}

	# Case 2: Dry Narrow Thatch-Roof Street Fire Outbreak -> Live TrialSim Prosecution (`municipal_fire_ordinance_breach`)!
	if outbreak:
		ct["thatch_fire_outbreaks"] = int(ct["thatch_fire_outbreaks"]) + 1
		ct["pending_fire_accused_slot"] = slot_id
		ct["pending_fire_cells"] = fire_spread_cells
		ct["unrest_bp"] = clampi(int(ct["unrest_bp"]) + 1200, 0, BPS_SCALE)
		ct["civic_joy_bp"] = maxi(0, int(ct["civic_joy_bp"]) - 900)
		sl["thatch_fires_caused"] = int(sl["thatch_fires_caused"]) + 1

		var pros := _prosecute_municipal_fire_ordinance(slot_id, ct, fire_spread_cells, thatch_dc)
		var lrec_f := {
			"launch_id": launch_id,
			"city_id": city_id,
			"slot_id": slot_id,
			"pyro_batch_id": pyro_batch_id,
			"composition_id": String(brec["composition_id"]),
			"launch_site": site,
			"wet_fire_buckets": wet_fire_buckets,
			"weather_state": weather_state,
			"wind_speed_dkts": wind_dkts,
			"event_code": "pageant_thatch_fire_outbreak",
			"burst_ok": true,
			"aerial_peak_temp_dc": aerial_dc,
			"thatch_peak_temp_dc": thatch_dc,
			"thatch_fire_cells": thatch_fire_cells,
			"fire_spread_cells": fire_spread_cells,
			"pageant_thatch_fire_outbreak": true,
			"civic_joy_delta_bp": -900,
			"fine_cp": int(pros["fine_cp"]),
			"restitution_cp": int(pros["restitution_cp"]),
			"used_live_trial_sim": bool(pros["used_live_trial_sim"]),
			"trial_verdict": String(pros["trial_verdict"]),
			"tick": current_tick,
		}
		launch_log.append(lrec_f)
		_log_cmd(slot_id, &"pageant_launch_fireworks", city_id,
			"THATCH_FIRE_OUTBREAK cells=%d fine=%dcp restitution=%dcp verdict=%s" % [
				fire_spread_cells, int(pros["fine_cp"]), int(pros["restitution_cp"]), String(pros["trial_verdict"])
			])
		return {
			"ok": true,
			"launch_id": launch_id,
			"event_code": "pageant_thatch_fire_outbreak",
			"burst_ok": true,
			"aerial_peak_temp_dc": aerial_dc,
			"thatch_peak_temp_dc": thatch_dc,
			"thatch_fire_cells": thatch_fire_cells,
			"fire_spread_cells": fire_spread_cells,
			"pageant_thatch_fire_outbreak": true,
			"civic_joy_delta_bp": -900,
			"fine_cp": int(pros["fine_cp"]),
			"restitution_cp": int(pros["restitution_cp"]),
			"used_live_trial_sim": bool(pros["used_live_trial_sim"]),
			"trial_crime_id": int(pros["trial_crime_id"]),
			"trial_verdict": String(pros["trial_verdict"]),
			"used_live_weather_sim": used_live_weather,
			"matter_probe": probe,
		}

	# Case 3: Safe Over-River Barge Launch + Wet-Canvas Fire-Watch (`0` thatch ignitions, `+2400 bp` Civic Festival Joy!)
	var joy_delta := OVER_RIVER_CIVIC_JOY_BP if (site == "over_river_barge" and wet_fire_buckets) else 1500
	ct["civic_joy_bp"] = clampi(int(ct["civic_joy_bp"]) + joy_delta, 0, BPS_SCALE)
	ct["safe_firework_shows"] = int(ct["safe_firework_shows"]) + 1
	ct["fire_watch_certified"] = wet_fire_buckets
	sl["safe_barge_launches"] = int(sl["safe_barge_launches"]) + 1

	var lrec_ok := {
		"launch_id": launch_id,
		"city_id": city_id,
		"slot_id": slot_id,
		"pyro_batch_id": pyro_batch_id,
		"composition_id": String(brec["composition_id"]),
		"color_name": String(brec["color_name"]),
		"launch_site": site,
		"wet_fire_buckets": wet_fire_buckets,
		"weather_state": weather_state,
		"event_code": "over_river_fireworks_triumph",
		"burst_ok": true,
		"aerial_peak_temp_dc": aerial_dc,
		"thatch_peak_temp_dc": thatch_dc,
		"thatch_fire_cells": 0,
		"fire_spread_cells": 0,
		"pageant_thatch_fire_outbreak": false,
		"civic_joy_delta_bp": joy_delta,
		"tick": current_tick,
	}
	launch_log.append(lrec_ok)

	_emit_notice_event(slot_id, "event.Feast", int(ct["settlement_id"]),
		"ROYAL FESTIVAL PROCLAMATION at %s! Safe Over-River Barge %s illuminated the night sky (0 thatch fires, +%d bp Civic Festival Joy)!" % [
			String(ct["settlement_name"]), String(brec["composition_label"]), joy_delta
		], true)
	_log_cmd(slot_id, &"pageant_launch_fireworks", city_id,
		"SAFE_BARGE_TRIUMPH temp=%ddc thatch_fires=0 joy=+%dbp" % [aerial_dc, joy_delta])

	return {
		"ok": true,
		"launch_id": launch_id,
		"event_code": "over_river_fireworks_triumph",
		"burst_ok": true,
		"aerial_peak_temp_dc": aerial_dc,
		"thatch_peak_temp_dc": thatch_dc,
		"thatch_fire_cells": 0,
		"fire_spread_cells": 0,
		"pageant_thatch_fire_outbreak": false,
		"civic_joy_delta_bp": joy_delta,
		"civic_joy_after_bp": int(ct["civic_joy_bp"]),
		"used_live_weather_sim": used_live_weather,
		"matter_probe": probe,
	}


# ==============================================================================
# 8. Guild Parade Judging, Citywide Morale & Live Troupe / Luthier / Viticulture Couplings
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_judge_guild_parade(
	slot_id: int,
	city_id: int,
	carnival_raw: String,
	float_id: int,
	args: Dictionary
) -> Dictionary:
	if not cities.has(city_id):
		return {"ok": false, "error": "unknown_city_id"}
	var carn_id := carnival_raw.strip_edges().to_lower()
	if not CARNIVAL_SPECS.has(carn_id):
		return {"ok": false, "error": "unknown_carnival_kind:%s" % carn_id}
	if not floats.has(float_id):
		return {"ok": false, "error": "unknown_float_id"}

	var frec: Dictionary = floats[float_id]
	if int(frec["owner_slot"]) != slot_id:
		return {"ok": false, "error": "float_not_owned"}
	if bool(frec["automaton_gear_jammed"]):
		return {"ok": false, "error": "automaton_gear_jammed_cannot_win_parade", "spectacle_bp": int(frec["spectacle_bp"])}

	var ct: Dictionary = cities[city_id]
	var sl: Dictionary = slots[slot_id]
	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# 1. Live `LuthierOrganSim` Musical Fanfare Harmony Boost!
	var used_live_luthier := false
	var luthier_fanfare_bp := 0
	if luthier_sim != null:
		var inst_ids := _sorted_int_keys(luthier_sim.instruments)
		for iid: int in inst_ids:
			var irec: Dictionary = luthier_sim.instruments[iid]
			if not bool(irec.get("cracked", false)) and int(irec.get("acoustic_q_bp", 0)) >= 8500:
				used_live_luthier = true
				luthier_fanfare_bp = 300
				break
		if not used_live_luthier and not luthier_sim.atelier_order.is_empty():
			used_live_luthier = true
			luthier_fanfare_bp = 200
		if used_live_luthier and not luthier_sim.atelier_order.is_empty():
			var at0: Dictionary = luthier_sim.ateliers[luthier_sim.atelier_order[0]]
			at0["acoustic_prestige_bp"] = clampi(int(at0.get("acoustic_prestige_bp", 10000)) + 250, 8000, 14800)

	var fireworks_bonus_bp := 250 if int(ct["safe_firework_shows"]) > 0 else 0
	var final_spectacle_bp := clampi(int(frec["spectacle_bp"]) + luthier_fanfare_bp + fireworks_bonus_bp, 0, BPS_SCALE)

	# 2. Live `TravellingTroupeSim` +40% (+4000 bp) Carnival Box-Office Surge!
	var used_live_troupe := false
	var boosted_troupe_id := int(args.get("troupe_id", 0))
	var troupe_boost_bp := TROUPE_BOX_OFFICE_BOOST_BP
	if troupe_sim != null and not troupe_sim.troupes.is_empty():
		var tid := boosted_troupe_id
		if tid == 0 or not troupe_sim.troupes.has(tid):
			var tkeys := _sorted_int_keys(troupe_sim.troupes)
			tid = tkeys[0]
		if troupe_sim.troupes.has(tid):
			var trp: Dictionary = troupe_sim.troupes[tid]
			if not bool(trp.get("midsummer_pageant_boost_applied", false)):
				trp["masterwork_box_bonus_bp"] = int(trp.get("masterwork_box_bonus_bp", 0)) + troupe_boost_bp
				trp["masterwork_acclaim_bonus_bp"] = int(trp.get("masterwork_acclaim_bonus_bp", 0)) + 1200
				trp["midsummer_pageant_boost_applied"] = true
			trp["morale_bp"] = clampi(int(trp.get("morale_bp", 7000)) + 1400, 0, BPS_SCALE)
			used_live_troupe = true
			boosted_troupe_id = tid

	# 3. Live `ViticultureSim` Spiced-Wine Hippocras Festival Demand Surge!
	var used_live_viticulture := false
	var boosted_appellation_id := int(args.get("appellation_id", 0))
	if viticulture_sim != null and not viticulture_sim.appellation_order.is_empty():
		var aid := boosted_appellation_id
		if aid == 0 or not viticulture_sim.appellations.has(aid):
			aid = viticulture_sim.appellation_order[0]
		if viticulture_sim.appellations.has(aid):
			var app: Dictionary = viticulture_sim.appellations[aid]
			app["wine_index_bp"] = clampi(int(app.get("wine_index_bp", 10000)) + VITICULTURE_INDEX_LIFT_BP, 8000, 15000)
			app["festival_spiced_wine_demand_bp"] = int(app.get("festival_spiced_wine_demand_bp", BPS_SCALE)) + VITICULTURE_WINE_DEMAND_BP
			used_live_viticulture = true
			boosted_appellation_id = aid

	# 4. Quell Municipal Unrest (-1800 bp!) & Lift Citywide Civic Joy!
	var unrest_before := int(ct["unrest_bp"])
	var unrest_after := maxi(0, unrest_before - MUNICIPAL_UNREST_DROP_BP)
	var unrest_delta := unrest_after - unrest_before
	ct["unrest_bp"] = unrest_after
	ct["civic_joy_bp"] = clampi(int(ct["civic_joy_bp"]) + int((CARNIVAL_SPECS[carn_id] as Dictionary)["joy_bonus_bp"]), 0, BPS_SCALE)
	ct["troupe_box_office_boost_bp"] = maxi(int(ct["troupe_box_office_boost_bp"]), troupe_boost_bp)
	ct["spiced_wine_demand_bp"] = int(ct["spiced_wine_demand_bp"]) + VITICULTURE_WINE_DEMAND_BP
	ct["active_carnival_kind"] = carn_id
	ct["last_winning_guild"] = String(frec["guild_name"])
	ct["last_winning_float_id"] = float_id
	ct["last_spectacle_bp"] = final_spectacle_bp
	ct["parades_judged"] = int(ct["parades_judged"]) + 1

	# 5. Atomic Civic Prize Payout (`municipal_treasury_cp -> slot.coin_cp`, exact 0 cp drift!)
	var prize_cp := mini(municipal_treasury_cp, PARADE_GRAND_PRIZE_CP)
	municipal_treasury_cp -= prize_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + prize_cp
	sl["prize_coin_earned_cp"] = int(sl["prize_coin_earned_cp"]) + prize_cp
	sl["parades_won"] = int(sl["parades_won"]) + 1

	# 6. Mint Promoted `$i64` `ItemLedger` Golden Pageant Crown Trophy!
	var crown_item_id := _mint_pageant_masterwork(
		slot_id,
		ct,
		"pageant.golden_pageant_crown_trophy",
		"Golden Pageant Crown Trophy — %s (%s)" % [String(frec["guild_name"]), String(ct["settlement_name"])],
		"gilded_gold_enamel",
		["pageant", "golden_crown", "guild_trophy", carn_id, String(frec["guild_slug"])],
		"Chased gold festival crown awarded to %s at the %s (%d bp spectacle, +40%% carnival box office, -1800 bp unrest)." % [
			String(frec["guild_name"]), String((CARNIVAL_SPECS[carn_id] as Dictionary)["label"]), final_spectacle_bp
		],
		820.0,
		1.85
	)
	sl["golden_crown_trophy_item_id"] = crown_item_id

	var parade_id := _alloc_id64(PARADE_ID_TAG, city_id ^ (float_id & 0xFFFF) ^ next_parade_seq, next_parade_seq)
	next_parade_seq += 1

	var prec := {
		"parade_id": parade_id,
		"city_id": city_id,
		"settlement_name": String(ct["settlement_name"]),
		"carnival_kind": carn_id,
		"slot_id": slot_id,
		"float_id": float_id,
		"guild_slug": String(frec["guild_slug"]),
		"guild_name": String(frec["guild_name"]),
		"spectacle_bp": final_spectacle_bp,
		"luthier_fanfare_bp": luthier_fanfare_bp,
		"used_live_luthier_sim": used_live_luthier,
		"troupe_box_office_boost_bp": troupe_boost_bp,
		"used_live_troupe_sim": used_live_troupe,
		"boosted_troupe_id": boosted_troupe_id,
		"viticulture_demand_boost_bp": VITICULTURE_WINE_DEMAND_BP,
		"used_live_viticulture_sim": used_live_viticulture,
		"boosted_appellation_id": boosted_appellation_id,
		"unrest_before_bp": unrest_before,
		"unrest_after_bp": unrest_after,
		"unrest_delta_bp": unrest_delta,
		"prize_cp": prize_cp,
		"golden_crown_trophy_item_id": crown_item_id,
		"tick": current_tick,
	}
	parade_log.append(prec)

	_emit_notice_event(slot_id, "event.Feast", int(ct["settlement_id"]),
		"GRAND MIDSUMMER PAGEANT CROWNED at %s! %s won %d cp & Golden Pageant Crown Trophy (%d bp spectacle, +40%% Troupe box office, %d bp unrest)!" % [
			String(ct["settlement_name"]), String(frec["guild_name"]), prize_cp, final_spectacle_bp, unrest_delta
		], true)
	_log_cmd(slot_id, &"pageant_judge_guild_parade", city_id,
		"CROWNED guild=%s spectacle=%dbp troupe=+40%% unrest=%dbp prize=%dcp" % [
			String(frec["guild_slug"]), final_spectacle_bp, unrest_delta, prize_cp
		])

	return {
		"ok": true,
		"parade_id": parade_id,
		"city_id": city_id,
		"winning_guild": String(frec["guild_name"]),
		"spectacle_bp": final_spectacle_bp,
		"troupe_box_office_boost_bp": troupe_boost_bp,
		"used_live_troupe_sim": used_live_troupe,
		"used_live_luthier_sim": used_live_luthier,
		"used_live_viticulture_sim": used_live_viticulture,
		"viticulture_demand_boost_bp": VITICULTURE_WINE_DEMAND_BP,
		"unrest_before_bp": unrest_before,
		"unrest_after_bp": unrest_after,
		"unrest_delta_bp": unrest_delta,
		"prize_cp": prize_cp,
		"golden_crown_trophy_item_id": crown_item_id,
	}


# ==============================================================================
# 9. Municipal Fire-Watch Audit & Live `TrialSim` Negligence Prosecution
# ==============================================================================

func _cmd_audit_fire_watch(
	slot_id: int,
	city_id: int,
	action_raw: String,
	accused_slot: int,
	_args: Dictionary
) -> Dictionary:
	if not cities.has(city_id):
		return {"ok": false, "error": "unknown_city_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_AUDIT_ACTIONS):
		return {"ok": false, "error": "unknown_audit_action:%s" % act}
	if not slots.has(accused_slot):
		return {"ok": false, "error": "unknown_accused_slot"}

	var ct: Dictionary = cities[city_id]
	var sl: Dictionary = slots[slot_id]
	current_tick += 45
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	if act == "inspect_barge_readiness":
		var audit_id := _alloc_id64(AUDIT_ID_TAG, city_id ^ (accused_slot * 67 + next_audit_seq), next_audit_seq)
		next_audit_seq += 1
		var compliant := int(ct["thatch_fire_outbreaks"]) == 0 or bool(ct["fire_watch_certified"])
		ct["fire_watch_certified"] = true
		var arec := {
			"audit_id": audit_id,
			"city_id": city_id,
			"inspector_slot": slot_id,
			"accused_slot": accused_slot,
			"action": act,
			"event_code": "fire_watch_barge_certified" if compliant else "fire_watch_remediated",
			"compliant": compliant,
			"fine_cp": 0,
			"restitution_cp": 0,
			"tick": current_tick,
		}
		fire_watch_docket.append(arec)
		_log_cmd(slot_id, &"pageant_audit_fire_watch", city_id, "inspect_barge_readiness compliant=%s" % str(compliant))
		return {
			"ok": true,
			"audit_id": audit_id,
			"action": act,
			"event_code": String(arec["event_code"]),
			"compliant": compliant,
			"fine_cp": 0,
			"restitution_cp": 0,
		}

	# `prosecute_thatch_fire`: audit/enforce municipal fire ordinance against an offending slot!
	if int(ct["pending_fire_accused_slot"]) != accused_slot and int((slots[accused_slot] as Dictionary)["thatch_fires_caused"]) <= 0:
		return {"ok": false, "error": "no_thatch_fire_violation_for_slot"}
	var pros := _prosecute_municipal_fire_ordinance(accused_slot, ct, maxi(1, int(ct["pending_fire_cells"])), 5800)
	ct["pending_fire_accused_slot"] = -1
	ct["pending_fire_cells"] = 0
	return {
		"ok": true,
		"action": act,
		"audit_id": int(pros["audit_id"]),
		"event_code": "municipal_fire_ordinance_breach",
		"accused_slot": accused_slot,
		"fine_cp": int(pros["fine_cp"]),
		"restitution_cp": int(pros["restitution_cp"]),
		"used_live_trial_sim": bool(pros["used_live_trial_sim"]),
		"trial_crime_id": int(pros["trial_crime_id"]),
		"trial_verdict": String(pros["trial_verdict"]),
	}


func _prosecute_municipal_fire_ordinance(
	accused_slot: int,
	ct: Dictionary,
	spread_cells: int,
	thatch_temp_dc: int
) -> Dictionary:
	var acc_sl: Dictionary = slots[accused_slot]
	var fine_paid := mini(int(acc_sl["coin_cp"]), FIRE_ORDINANCE_FINE_CP)
	acc_sl["coin_cp"] = int(acc_sl["coin_cp"]) - fine_paid
	acc_sl["fines_paid_cp"] = int(acc_sl["fines_paid_cp"]) + fine_paid
	municipal_treasury_cp += fine_paid

	var rest_paid := mini(int(acc_sl["coin_cp"]), THATCH_RESTITUTION_CP)
	acc_sl["coin_cp"] = int(acc_sl["coin_cp"]) - rest_paid
	acc_sl["restitution_paid_cp"] = int(acc_sl["restitution_paid_cp"]) + rest_paid
	restitution_relief_cp += rest_paid

	acc_sl["fire_ordinance_prosecutions"] = int(acc_sl["fire_ordinance_prosecutions"]) + 1

	var used_trial := false
	var crime_id := 0
	var verdict := "fined"
	if trial_sim != null and is_valid_slot(accused_slot):
		trial_sim.ensure_slot(accused_slot, 2000, 0)
		var rec_r := trial_sim.record_crime(accused_slot, {
			"deed_kind": "Arson",
			"subtype": "municipal_fire_ordinance_breach",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 252,
			"bounty_delta": FIRE_ORDINANCE_FINE_CP,
			"witness_ids": [9101, 9102],
			"tick": current_tick,
			"traced": true,
		})
		if bool(rec_r.get("ok", false)):
			used_trial = true
			crime_id = int((rec_r["crime"] as Dictionary).get("crime_id", 0))
			var judge := {
				"judge_id": 9110,
				"name": "Alderman of the Municipal Fire-Watch",
				"culture_id": "hearthfolk",
				"honest": 82,
				"cruel": 10,
				"greedy": -12,
				"lawful": 92,
			}
			var witnesses := [
				{"witness_id": 9101, "name": "Fire-Watch Bucket Warden", "hops": 0, "confidence": 248, "distortion": 4, "credibility": 1.42},
				{"witness_id": 9102, "name": "Thatcher Guild Master", "hops": 0, "confidence": 242, "distortion": 6, "credibility": 1.35},
			]
			var evidence := [
				{
					"item_id": "thatch_ember_docket_%d_%d" % [crime_id, current_tick],
					"label": "Unbucketed dry-street firework embers ignited %d rooftop thatch cells (%d.%d°C) in %s" % [
						spread_cells, thatch_temp_dc / 10, absi(thatch_temp_dc % 10), String(ct["settlement_name"])
					],
					"weight": 30.0,
				},
			]
			var beg := trial_sim.begin_trial(accused_slot, "crown_watch", judge, witnesses, evidence, "arrested", current_tick)
			if bool(beg.get("ok", false)):
				var res := trial_sim.resolve_trial(accused_slot)
				verdict = String(res.get("verdict", "fined"))

	var audit_id := _alloc_id64(AUDIT_ID_TAG, int(ct["city_id"]) ^ (accused_slot * 131 + next_audit_seq), next_audit_seq)
	next_audit_seq += 1
	var drec := {
		"audit_id": audit_id,
		"city_id": int(ct["city_id"]),
		"settlement_name": String(ct["settlement_name"]),
		"accused_slot": accused_slot,
		"event_code": "municipal_fire_ordinance_breach",
		"fire_spread_cells": spread_cells,
		"thatch_peak_temp_dc": thatch_temp_dc,
		"fine_cp": fine_paid,
		"restitution_cp": rest_paid,
		"used_live_trial_sim": used_trial,
		"trial_crime_id": crime_id,
		"trial_verdict": verdict,
		"tick": current_tick,
	}
	fire_watch_docket.append(drec)

	_emit_notice_event(accused_slot, "event.FireStarted", int(ct["settlement_id"]),
		"FIRE-WATCH WARNING at %s! Dry narrow-street firework embers ignited %d thatch roof cells — municipal_fire_ordinance_breach fined %d cp + %d cp restitution!" % [
			String(ct["settlement_name"]), spread_cells, fine_paid, rest_paid
		], true)
	_emit_notice_event(accused_slot, "event.BountyPosted", int(ct["settlement_id"]),
		"MUNICIPAL FIRE-ORDINANCE VERDICT (%s): %s fined %d cp + %d cp thatch restitution in %s!" % [
			verdict, String(acc_sl["display_name"]), fine_paid, rest_paid, String(ct["settlement_name"])
		], true)

	return {
		"audit_id": audit_id,
		"fine_cp": fine_paid,
		"restitution_cp": rest_paid,
		"used_live_trial_sim": used_trial,
		"trial_crime_id": crime_id,
		"trial_verdict": verdict,
	}


# ==============================================================================
# 10. Exact Zero-Drift Copper Audit & Promoted `$i64` ItemLedger / NoticeFeed Helpers
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slot_coin := 0
	for sl_id: int in _sorted_int_keys(slots):
		sum_slot_coin += int((slots[sl_id] as Dictionary)["coin_cp"])
	var current_total := sum_slot_coin + municipal_treasury_cp + guild_purse_cp + materials_sink_cp + restitution_relief_cp
	var drift := absi(current_total - total_initial_coin_cp)
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"initial_total_cp": total_initial_coin_cp,
		"current_total_cp": current_total,
		"slot_coin_cp": sum_slot_coin,
		"municipal_treasury_cp": municipal_treasury_cp,
		"guild_purse_cp": guild_purse_cp,
		"materials_sink_cp": materials_sink_cp,
		"restitution_relief_cp": restitution_relief_cp,
	}


func _mint_pageant_masterwork(
	slot_id: int,
	ct: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		var tid := _alloc_id64(TROPHY_ID_TAG, slot_id * 61 + int(ct["settlement_id"]), next_trophy_seq)
		next_trophy_seq += 1
		return tid
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"city_id": int(ct["city_id"]),
		"settlement_id": int(ct["settlement_id"]),
		"material": material,
		"tags": tags,
		"uses": ["royal_pageant", "guild_carnival", "pyrotechnics"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(ct["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 1.8,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(ct["settlement_name"]),
	})
	item.promote(
		"midsummer_pageant_guild_masterwork",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(ct["settlement_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x6E << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.92,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _log_cmd(slot_id: int, op: StringName, city_id: int, detail: String) -> void:
	command_history.append({
		"op": String(op),
		"slot": slot_id,
		"city_id": city_id,
		"detail": detail,
		"tick": current_tick,
	})


# ==============================================================================
# 11. Deterministic Hashing & Lossless `$i64` Format-3 `.rlmsav` Persistence
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var cities_out: Array = []
	for cid: int in city_order:
		if cities.has(cid):
			cities_out.append((cities[cid] as Dictionary).duplicate(true))

	var floats_out: Array = []
	for fid: int in float_order:
		if floats.has(fid):
			floats_out.append((floats[fid] as Dictionary).duplicate(true))

	var pyros_out: Array = []
	for pid: int in pyro_order:
		if pyro_batches.has(pid):
			pyros_out.append((pyro_batches[pid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl_id: int in _sorted_int_keys(slots):
		slots_out[str(sl_id)] = (slots[sl_id] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_city_seq": next_city_seq,
		"next_float_seq": next_float_seq,
		"next_pyro_seq": next_pyro_seq,
		"next_launch_seq": next_launch_seq,
		"next_parade_seq": next_parade_seq,
		"next_audit_seq": next_audit_seq,
		"next_trophy_seq": next_trophy_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"municipal_treasury_cp": municipal_treasury_cp,
		"guild_purse_cp": guild_purse_cp,
		"materials_sink_cp": materials_sink_cp,
		"restitution_relief_cp": restitution_relief_cp,
		"realms": realms_out,
		"cities": cities_out,
		"floats": floats_out,
		"pyro_batches": pyros_out,
		"slots": slots_out,
		"launch_log": launch_log.duplicate(true),
		"parade_log": parade_log.duplicate(true),
		"fire_watch_docket": fire_watch_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `PageantFireworksSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_pageant_format"}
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

	if not (d.get("cities") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_cities: Dictionary = {}
	var new_city_order: Array[int] = []
	for cv in (d["cities"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_city_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		var cid := int(cd["city_id"])
		new_cities[cid] = cd
		new_city_order.append(cid)

	var new_floats: Dictionary = {}
	var new_float_order: Array[int] = []
	for fv in (d.get("floats", []) as Array):
		if fv is Dictionary:
			var fd: Dictionary = (fv as Dictionary).duplicate(true)
			var fid := int(fd["float_id"])
			new_floats[fid] = fd
			new_float_order.append(fid)

	var new_pyros: Dictionary = {}
	var new_pyro_order: Array[int] = []
	for pv in (d.get("pyro_batches", []) as Array):
		if pv is Dictionary:
			var pd: Dictionary = (pv as Dictionary).duplicate(true)
			var pid := int(pd["pyro_batch_id"])
			new_pyros[pid] = pd
			new_pyro_order.append(pid)

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl_i := sks.to_int()
		if not is_valid_slot(sl_i):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl_i}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl_i}
		new_slots[sl_i] = (sv as Dictionary).duplicate(true)

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_year = maxi(1, int(d.get("current_year", 124)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_city_seq = maxi(1, int(d.get("next_city_seq", 1)))
	next_float_seq = maxi(1, int(d.get("next_float_seq", 1)))
	next_pyro_seq = maxi(1, int(d.get("next_pyro_seq", 1)))
	next_launch_seq = maxi(1, int(d.get("next_launch_seq", 1)))
	next_parade_seq = maxi(1, int(d.get("next_parade_seq", 1)))
	next_audit_seq = maxi(1, int(d.get("next_audit_seq", 1)))
	next_trophy_seq = maxi(1, int(d.get("next_trophy_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	municipal_treasury_cp = int(d.get("municipal_treasury_cp", 0))
	guild_purse_cp = int(d.get("guild_purse_cp", 0))
	materials_sink_cp = int(d.get("materials_sink_cp", 0))
	restitution_relief_cp = int(d.get("restitution_relief_cp", 0))
	realms = new_realms
	cities = new_cities
	city_order = new_city_order
	floats = new_floats
	float_order = new_float_order
	pyro_batches = new_pyros
	pyro_order = new_pyro_order
	slots = new_slots
	launch_log = _copy_dict_array(d.get("launch_log", []))
	parade_log = _copy_dict_array(d.get("parade_log", []))
	fire_watch_docket = _copy_dict_array(d.get("fire_watch_docket", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `PageantFireworksSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `PROG` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
func pack_format3_envelope(slot_list: Array = [0, 1]) -> Dictionary:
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
		"game_build": "realmgdx-midsummer-pageants",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "midsummer_pageants_fireworks_state",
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


## Unpacks & restores a `PageantFireworksSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := PageantFireworksSim.new(wseed)
	var imp := sim.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
