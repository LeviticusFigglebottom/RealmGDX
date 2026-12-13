class_name HydropowerMillsSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Waterworks, Windmills, Sawmills, Stone Aqueducts &
## River Water-Rights Engineering Engine natively inside `game/livelihoods/mills/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` River-Basin, Highland-Wind & Agricultural Settlement Anchoring:
##       * Indexes real Chronicle settlements into `river_valley`, `highland_wind` & `agricultural`
##         hydrological sites with river-basin IDs, river miles, regional Crown water-tax (`water_tax_bp`),
##         and live grain/cloth/timber market indices.
##   - 4 Industrial Mill Types + 2 Hydraulic Infrastructure Works (Pure Fixed-Point `cp`, `bp`, `flow_ls`, `torque_nm_bp`):
##       * `gristmill`      — Overshot Stone Gristmill (grain -> Fine Bolted Flour)
##       * `post_windmill`  — Hilltop Post Windmill (wind-driven grain/spices -> Fine Bolted Flour / Ground Spice)
##       * `trip_sawmill`   — Water-Powered Trip Sawmill (oak logs -> Water-Sawn Seasoned Oak Planks)
##       * `fulling_mill`   — Water-Driven Fulling Mill (raw wool -> Guild-Fulled Scarlet Broadcloth)
##       * `mill_pond_weir` — Impounded Mill-Pond Weir (drought buffer + legal water-mark sluice regulation)
##       * `stone_aqueduct` — Triple-Arched Stone Aqueduct (elevated gravity head + drought-resilient conduit)
##   - Live `WeatherClimateSim` + C++ `MatterSim` Engineering Physics & Hazards:
##       * Summer Drought drops natural river discharge by `-65%` (`-6500 bp`), stalling unbuffered watermills
##         (`insufficient_head_flow`) while Mill-Pond Weir / Stone Aqueduct buffered mills keep grinding!
##       * Winter Deep-Freeze locks unheated waterwheels with `wheel_iced_seized` until de-iced/thawed!
##       * Storm Gales overdrive Post Windmills: reefed sails run safely at peak output (`cool brake`),
##         while unreefed sails trigger live C++ `MatterSim` `sail_overspeed_fire` (`>= 600.0°C` / `6000 dc`!)!
##       * Opening a Stone Aqueduct sluice propagates real C++ `MatterSim` `water` cells down the stone channel!
##   - Live Cross-System Bridges:
##       * `FarmingFishingSim` (imports harvested wheat/barley/rye) & `CulinaryBrewingSim` (supplies bolted flour)
##       * `ManorEstateSim` (delivers water-sawn oak planks for manor/shipyard timbering)
##       * `ItemLedger` (`$i64` promoted **Fine Bolted Flour**, **Guild-Fulled Scarlet Broadcloth**,
##         and **Water-Sawn Seasoned Oak Planks**!)
##       * `TrialSim` & `NoticeFeed` — Upstream Weir Hoarding (`weir_sluice_bp > 6500 bp`) starves downstream
##         mills (`downstream_flow_starved`) -> Magistrate `water_rights_violation` Writ, `TrialSim` charge,
##         fine to Crown treasury & forced sluice opening!
##   - Multure Toll Law: traditional `625 bp` (1/16th) fair toll vs extortion `> 1200 bp` sparking `peasant_mill_boycott`!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` (`ECON` + `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-hydropower-mills/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 360
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-point hydraulic, wind, multure & water-rights law constants
const DROUGHT_FLOW_DROP_BP := 6500         # -65.00% natural river discharge collapse during Summer Drought
const RAIN_FLOW_SURGE_BP := 2500           # +25.00% river discharge boost during rain/storm
const HOARD_STARVATION_DROP_BP := 7000     # -70.00% downstream flow cut when upstream weir hoards water!
const LEGAL_WEIR_MARK_BP := 6500           # 65.00% legal Crown maximum weir impoundment mark
const DEFAULT_WEIR_SLUICE_BP := 4500       # 45.00% lawful normal weir sluice setting
const DEFAULT_MULTURE_BP := 625            # 6.25% (traditional medieval 1/16th toll multure)
const MAX_FAIR_MULTURE_BP := 1200          # > 12.00% sparks peasant_mill_boycott!
const GALE_DANGER_WIND_DKTS := 240         # >= 24.0 knots storm gale overdrives unreefed windmill sails!
const MIN_WIND_DKTS := 45                  # < 4.5 knots calm stalls post windmill
const FREEZE_UNDERSHOT_DC := -25           # <= -2.5°C locks unheated undershot wheels (wheel_iced_seized)
const FREEZE_OVERSHOT_DC := -60            # <= -6.0°C locks unheated overshot wheels
const BRAKE_FIRE_MIN_DC := 6000            # 600.0°C live C++ MatterSim brake-wheel friction fire threshold!
const SAFE_BRAKE_MAX_DC := 1200            # < 120.0°C cool reefed brake ceiling
const WEIR_BUFFER_FLOW_LS := 540           # +540 L/s drought buffer from impounded Mill-Pond Weir
const AQUEDUCT_FLOW_LS := 680              # +680 L/s gravity flow from Triple-Arched Stone Aqueduct
const AQUEDUCT_HEAD_BONUS_CM := 180        # +180 cm elevated masonry head bonus from Stone Aqueduct

## Fixed-point maintenance, supply & fine fees (copper pence)
const DEICE_FEE_CP := 25
const REPAIR_BASE_CP := 65
const WATER_RIGHTS_FINE_CP := 180
const COMMODITY_UNIT_COST_CP := {
	"grain": 4,
	"spices": 9,
	"oak_logs": 7,
	"raw_wool": 8,
}

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const MILLS_COMMANDS := [
	[&"mills_construct_facility",    CommandOps.Route.SIM, ["settlement_index", "facility_kind", "river_mile"]],
	[&"mills_regulate_and_maintain", CommandOps.Route.SIM, ["facility_id", "sails_reefed", "weir_sluice_bp", "multure_bp", "deice_wheel", "repair_mill"]],
	[&"mills_operate_shift",         CommandOps.Route.SIM, ["facility_id", "batch_kind", "input_units"]],
	[&"mills_file_water_writ",       CommandOps.Route.SIM, ["downstream_facility_id", "upstream_facility_id"]],
	[&"mills_supply_stock",          CommandOps.Route.SIM, ["facility_id", "commodity_kind", "units"]],
]

## 4 Industrial Mill Types + 2 Hydraulic Infrastructure Works
const FACILITY_ORDER: Array[String] = [
	"gristmill",
	"post_windmill",
	"trip_sawmill",
	"fulling_mill",
	"mill_pond_weir",
	"stone_aqueduct",
]

const FACILITY_SPECS := {
	"gristmill": {
		"kind": "gristmill",
		"category": "mill",
		"name": "Overshot Stone Gristmill",
		"assembly_id": "overshot_stone_gristmill",
		"drive_mode": "overshot_water",
		"build_cost_cp": 220,
		"min_flow_ls": 650,
		"base_head_cm": 360,
		"wheel_eff_bp": 7800,
		"preferred_terrain": "river_valley",
		"supported_batches": ["fine_bolted_flour", "custom_multure"],
	},
	"post_windmill": {
		"kind": "post_windmill",
		"category": "mill",
		"name": "Hilltop Post Windmill",
		"assembly_id": "hilltop_post_windmill",
		"drive_mode": "wind_sails",
		"build_cost_cp": 210,
		"min_flow_ls": 0,
		"base_head_cm": 0,
		"wheel_eff_bp": 6200,
		"preferred_terrain": "highland_wind",
		"supported_batches": ["fine_bolted_flour", "ground_spice", "custom_multure"],
	},
	"trip_sawmill": {
		"kind": "trip_sawmill",
		"category": "mill",
		"name": "Water-Powered Trip Sawmill",
		"assembly_id": "water_powered_trip_sawmill",
		"drive_mode": "undershot_water",
		"build_cost_cp": 240,
		"min_flow_ls": 700,
		"base_head_cm": 150,
		"wheel_eff_bp": 4400,
		"preferred_terrain": "river_valley",
		"supported_batches": ["seasoned_oak_planks"],
	},
	"fulling_mill": {
		"kind": "fulling_mill",
		"category": "mill",
		"name": "Water-Driven Fulling Mill",
		"assembly_id": "overshot_stone_gristmill",
		"drive_mode": "overshot_water",
		"build_cost_cp": 260,
		"min_flow_ls": 680,
		"base_head_cm": 340,
		"wheel_eff_bp": 7400,
		"preferred_terrain": "agricultural",
		"supported_batches": ["fulled_broadcloth"],
	},
	"mill_pond_weir": {
		"kind": "mill_pond_weir",
		"category": "infra",
		"name": "Impounded Mill-Pond Weir",
		"assembly_id": "arched_stone_aqueduct_sluice",
		"drive_mode": "hydraulic_weir",
		"build_cost_cp": 150,
		"min_flow_ls": 0,
		"base_head_cm": 90,
		"wheel_eff_bp": 10000,
		"pond_capacity_m3": 2400,
		"preferred_terrain": "river_valley",
		"supported_batches": [],
	},
	"stone_aqueduct": {
		"kind": "stone_aqueduct",
		"category": "infra",
		"name": "Triple-Arched Stone Aqueduct",
		"assembly_id": "arched_stone_aqueduct_sluice",
		"drive_mode": "gravity_aqueduct",
		"build_cost_cp": 310,
		"min_flow_ls": 0,
		"base_head_cm": AQUEDUCT_HEAD_BONUS_CM,
		"wheel_eff_bp": 10000,
		"pond_capacity_m3": 0,
		"preferred_terrain": "river_valley",
		"supported_batches": [],
	},
}

## Milled Goods & Promoted $i64 ItemLedger Recipes
const BATCH_SPECS := {
	"fine_bolted_flour": {
		"id": "fine_bolted_flour",
		"title": "Fine Bolted Flour",
		"input_commodity": "grain",
		"output_stock_key": "fine_bolted_flour",
		"output_ratio_bp": 12500,     # 4 grain -> 5 fine flour sacks at full torque
		"unit_value_cp": 26,
		"ledger_mode": "cook_dish",
		"promotion_reason": "stone_ground_fine_bolted_flour",
		"downstream": "CulinaryBrewingSim / Bakery Market",
	},
	"ground_spice": {
		"id": "ground_spice",
		"title": "Wind-Milled Fine Spice",
		"input_commodity": "spices",
		"output_stock_key": "ground_spice",
		"output_ratio_bp": 12000,
		"unit_value_cp": 38,
		"ledger_mode": "cook_dish",
		"promotion_reason": "wind_milled_fine_spice",
		"downstream": "CulinaryBrewingSim / Apothecary",
	},
	"seasoned_oak_planks": {
		"id": "seasoned_oak_planks",
		"title": "Water-Sawn Seasoned Oak Planks",
		"input_commodity": "oak_logs",
		"output_stock_key": "seasoned_oak_planks",
		"output_ratio_bp": 15000,     # 4 logs -> 6 seasoned oak planks
		"unit_value_cp": 34,
		"ledger_mode": "forge_wood",
		"promotion_reason": "water_sawn_seasoned_oak_planks",
		"downstream": "ManorEstateSim / Shipyard",
	},
	"fulled_broadcloth": {
		"id": "fulled_broadcloth",
		"title": "Guild-Fulled Scarlet Broadcloth",
		"input_commodity": "raw_wool",
		"output_stock_key": "fulled_broadcloth",
		"output_ratio_bp": 10000,
		"unit_value_cp": 64,
		"ledger_mode": "forge_cloth",
		"promotion_reason": "guild_fulled_scarlet_broadcloth",
		"downstream": "MarketAuctionSim / Guild Tailor",
	},
	"custom_multure": {
		"id": "custom_multure",
		"title": "Peasant Custom-Grind Multure",
		"input_commodity": "none",    # Peasants bring their own grain; miller collects legal multure_bp share!
		"output_stock_key": "fine_bolted_flour",
		"output_ratio_bp": 10000,
		"unit_value_cp": 24,
		"ledger_mode": "none",
		"promotion_reason": "custom_multure_toll",
		"downstream": "Village Granary",
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 6201
var current_tick: int = 1440
var current_year: int = 114
var current_day: int = 1

var next_facility_seq: int = 1
var next_charter_seq: int = 1
var next_product_seq: int = 1
var next_writ_seq: int = 1
var next_event_seq: int = 1

var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_production_gross_cp: int = 0
var total_multure_gross_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
}
var settlements: Array[Dictionary] = []     # Live Chronicle river-valley, highland-wind & agricultural settlements
var slots: Dictionary = {}                  # int player_slot -> per-slot isolated millwright state
var facilities: Dictionary = {}             # int facility_id ($i64) -> Mill / Weir / Aqueduct record
var product_ledger: Dictionary = {}         # int product_id ($i64) -> Minted Goods Assay Record
var water_writs: Array[Dictionary] = []     # Magistrate Water-Rights Writs & Fines
var incident_log: Array[Dictionary] = []    # Fires, freezes, drought stalls, boycotts, writs
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 6201, p_tick: int = 1440, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in MILLS_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Lossless $i64 Minting

static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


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


func _alloc_facility_id(owner_slot: int, settlement_id: int) -> int:
	var seq := next_facility_seq
	next_facility_seq += 1
	var mix := RealmRng.draw_u64(world_seed, settlement_id ^ (owner_slot * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_charter_id(facility_id: int, settlement_id: int) -> int:
	var seq := next_charter_seq
	next_charter_seq += 1
	var mix := RealmRng.draw_u64(world_seed, facility_id ^ settlement_id, RealmRng.STREAM_POL_ADMIN, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_product_id(owner_slot: int, facility_id: int) -> int:
	var seq := next_product_seq
	next_product_seq += 1
	var mix := RealmRng.draw_u64(world_seed, facility_id ^ (owner_slot * 131071 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_writ_id(offender_slot: int, upstream_id: int) -> int:
	var seq := next_writ_seq
	next_writ_seq += 1
	var mix := RealmRng.draw_u64(world_seed, upstream_id ^ (offender_slot * 99991 + seq), RealmRng.STREAM_POL_VERDICT, seq, current_tick)
	return (1 << 58) | (mix & 0x01FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3500,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Millwright_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"raw_stock": {
			"grain": 24,
			"spices": 8,
			"oak_logs": 16,
			"raw_wool": 12,
		},
		"output_stock": {
			"fine_bolted_flour": 0,
			"ground_spice": 0,
			"seasoned_oak_planks": 0,
			"fulled_broadcloth": 0,
		},
		"owned_facility_ids": [],        # Array[int] ($i64)
		"minted_product_ids": [],        # Array[int] ($i64)
		"water_tax_paid_cp": 0,
		"fines_paid_cp": 0,
		"vendor_spent_cp": 0,
		"production_gross_cp": 0,
		"multure_gross_cp": 0,
		"fire_incidents": 0,
		"water_rights_violations": 0,
		"boycott_events": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_facility(facility_id: int) -> Dictionary:
	if not facilities.has(facility_id):
		return {}
	return (facilities[facility_id] as Dictionary).duplicate(true)


func get_product(product_id: int) -> Dictionary:
	if not product_ledger.has(product_id):
		return {}
	return (product_ledger[product_id] as Dictionary).duplicate(true)


func list_facility_ids() -> Array[int]:
	return _sorted_int_keys(facilities)


## Verifies exact copper-pence conservation across ALL slots + Crown Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_prod_gross := 0
	var sum_multure_gross := 0
	var sum_tax := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_prod_gross += int(st["production_gross_cp"])
		sum_multure_gross += int(st["multure_gross_cp"])
		sum_tax += int(st["water_tax_paid_cp"])
		sum_fines += int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_production_gross_cp + total_multure_gross_cp
	var drift_cp := lhs - rhs
	var ok := drift_cp == 0 \
		and (sum_tax + sum_fines) == crown_treasury_cp \
		and sum_vendor == vendor_sink_cp \
		and sum_prod_gross == total_production_gross_cp \
		and sum_multure_gross == total_multure_gross_cp
	return {
		"ok": ok,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_production_gross_cp": total_production_gross_cp,
		"total_multure_gross_cp": total_multure_gross_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	weather_sim: WeatherClimateSim = null,
	trial_sim: TrialSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, weather_sim, trial_sim)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	weather_sim: WeatherClimateSim = null,
	trial_sim: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"mills_construct_facility":
			return construct_facility(
				player_slot,
				int(args["settlement_index"]),
				String(args["facility_kind"]),
				int(args["river_mile"]),
				String(args.get("facility_name", "")),
				int(args.get("connect_infra_id", 0)),
				ledger
			)
		&"mills_regulate_and_maintain":
			return regulate_and_maintain(
				player_slot,
				int(args["facility_id"]),
				bool(args["sails_reefed"]),
				int(args["weir_sluice_bp"]),
				int(args["multure_bp"]),
				bool(args["deice_wheel"]),
				bool(args["repair_mill"]),
				int(args.get("connect_infra_id", 0)),
				ledger
			)
		&"mills_operate_shift":
			return operate_shift(
				player_slot,
				int(args["facility_id"]),
				String(args["batch_kind"]),
				int(args["input_units"]),
				weather_sim,
				ledger,
				bool(args.get("run_live_matter", true))
			)
		&"mills_file_water_writ":
			return file_water_writ(
				player_slot,
				int(args["downstream_facility_id"]),
				int(args["upstream_facility_id"]),
				trial_sim,
				ledger
			)
		&"mills_supply_stock":
			return supply_stock(
				player_slot,
				int(args["facility_id"]),
				String(args["commodity_kind"]),
				int(args["units"]),
				ledger
			)
		_:
			return {"ok": false, "error": "unknown_mills_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Hydrological Binding

## Binds to a live C++ `Chronicle` world, indexing real river-valley, highland-wind & agricultural
## settlements with river basins, base discharge (`flow_ls`), prevailing wind (`wind_bonus_dkts`),
## regional Crown water-tax (`water_tax_bp`), and live grain/cloth/timber market indices.
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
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

	var realms_by_id: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	var hydro_terrains: Array[String] = ["river_valley", "highland_wind", "agricultural"]
	var terrain_biomes := {
		"river_valley": "temperate_meadow",
		"highland_wind": "pine_upland",
		"agricultural": "temperate_meadow",
	}
	var terrain_flow := {
		"river_valley": 1240,
		"highland_wind": 560,
		"agricultural": 960,
	}
	var terrain_wind := {
		"river_valley": 10,
		"highland_wind": 45,
		"agricultural": 20,
	}

	settlements.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 6001 + i))
		var sname := String(sd.get("name", "Millford %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Millford %d" % (i + 1)
		var pop := maxi(40, int(sd.get("population", 180)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "River Crown Barony"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		var hydro_terrain := hydro_terrains[i % 3]
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary:
				var desc: Dictionary = desc_v
				if desc.has("culture"):
					culture_id = HeraldryGenerator.culture_id_from_index(int(desc["culture"]), data_dir)
				if i >= 3:
					var b_idx := int(desc.get("biome", i))
					hydro_terrain = hydro_terrains[posmod(b_idx + i, 3)]

		var goods_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				var goods: Array = (pr_v as Dictionary)["goods"]
				for gv in goods:
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						if gname.contains("grain") or gname.contains("cloth") or gname.contains("timber") or goods.size() == 1:
							var ir_v: Variant = gd.get("index_ratio", 1.0)
							if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
								goods_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 8000, 15500)
								break

		var tax_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 611, i, 0, 450)
		var water_tax_bp := 650 + tax_var  # 6.50% .. 11.00% Crown Water-Rights & Milling Charter Tax
		var flow_var := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RESOURCES, 612, i, -80, 120)
		var base_flow_ls := maxi(400, int(terrain_flow[hydro_terrain]) + flow_var)

		settlements.append({
			"settlement_index": i,
			"chronicle_settlement_id": sid,
			"name": sname,
			"population": pop,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"hydro_terrain": hydro_terrain,
			"biome_id": String(terrain_biomes[hydro_terrain]),
			"basin_id": i / 3,
			"base_river_flow_ls": base_flow_ls,
			"wind_bonus_dkts": int(terrain_wind[hydro_terrain]),
			"water_tax_bp": water_tax_bp,
			"goods_index_bp": goods_index_bp,
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": settlements.size(),
	}
	return {
		"ok": true,
		"settlement_count": settlements.size(),
		"chronicle_state_hash": c_hash,
		"settlements": settlements.duplicate(true),
	}


# ===================================================================== 2. Constructing Mills, Weirs & Stone Aqueducts

@warning_ignore("integer_division")
func construct_facility(
	player_slot: int,
	settlement_index: int,
	facility_kind: String,
	river_mile: int = 10,
	facility_name: String = "",
	connect_infra_id: int = 0,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if settlements.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if settlement_index < 0 or settlement_index >= settlements.size():
		return {"ok": false, "error": "invalid_settlement_index"}
	var kind := facility_kind.strip_edges().to_lower()
	if not FACILITY_SPECS.has(kind):
		return {"ok": false, "error": "unknown_facility_kind"}
	if river_mile < 1 or river_mile > 500:
		return {"ok": false, "error": "invalid_river_mile"}

	var spec: Dictionary = FACILITY_SPECS[kind]
	var st: Dictionary = slots[player_slot]
	var cost_cp := int(spec["build_cost_cp"])
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	var linked_infra: Array[int] = []
	if connect_infra_id != 0:
		if not facilities.has(connect_infra_id):
			return {"ok": false, "error": "unknown_infra_id"}
		var inf: Dictionary = facilities[connect_infra_id]
		if int(inf["owner_slot"]) != player_slot:
			return {"ok": false, "error": "infra_not_owned"}
		if String(inf["category"]) != "infra":
			return {"ok": false, "error": "target_not_hydraulic_infra"}
		linked_infra.append(connect_infra_id)

	var srec: Dictionary = settlements[settlement_index]
	var c_sid := int(srec["chronicle_settlement_id"])
	var fid := _alloc_facility_id(player_slot, c_sid)
	var cid := _alloc_charter_id(fid, c_sid)

	var clean_name := facility_name.strip_edges()
	if clean_name == "":
		clean_name = "%s %s (Mile %d)" % [String(srec["name"]), String(spec["name"]), river_mile]

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	(st["owned_facility_ids"] as Array).append(fid)
	st["command_seq"] = int(st["command_seq"]) + 1

	var rec := {
		"facility_id": fid,
		"charter_id": cid,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"name": clean_name,
		"facility_kind": kind,
		"category": String(spec["category"]),
		"assembly_id": String(spec["assembly_id"]),
		"drive_mode": String(spec["drive_mode"]),
		"settlement_index": settlement_index,
		"chronicle_settlement_id": c_sid,
		"settlement_name": String(srec["name"]),
		"realm_name": String(srec["realm_name"]),
		"hydro_terrain": String(srec["hydro_terrain"]),
		"basin_id": int(srec["basin_id"]),
		"river_mile": river_mile,
		"base_river_flow_ls": int(srec["base_river_flow_ls"]),
		"wind_bonus_dkts": int(srec["wind_bonus_dkts"]),
		"water_tax_bp": int(srec["water_tax_bp"]),
		"goods_index_bp": int(srec["goods_index_bp"]),
		"connected_infra_ids": linked_infra,
		"integrity_bp": BPS_MAX,
		"sails_reefed": false,
		"weir_sluice_bp": DEFAULT_WEIR_SLUICE_BP if kind == "mill_pond_weir" else 0,
		"aqueduct_sluice_open_bp": 8000 if kind == "stone_aqueduct" else 0,
		"pond_storage_m3": int(spec.get("pond_capacity_m3", 0)),
		"pond_capacity_m3": int(spec.get("pond_capacity_m3", 0)),
		"multure_bp": DEFAULT_MULTURE_BP,
		"peasant_boycott": false,
		"wheel_iced_seized": false,
		"brazier_thaw_active": false,
		"fire_damaged": false,
		"downstream_flow_starved": false,
		"last_flow_ls": int(srec["base_river_flow_ls"]),
		"last_head_cm": int(spec["base_head_cm"]),
		"last_torque_nm_bp": 0,
		"last_brake_temp_dc": 200,
		"shifts_completed": 0,
		"total_units_milled": 0,
		"built_tick": current_tick,
		"built_year": current_year,
	}

	facilities[fid] = rec
	_push_mills_notice(player_slot, "deed.Build", c_sid,
		"Chartered & raised %s at %s (River Mile %d, Charter 0x%s)." % [
			clean_name, String(srec["name"]), river_mile, RealmRng.to_hex64(cid).substr(0, 10)
		], 0.65, false)
	_log_command(player_slot, &"mills_construct_facility", fid, "Built %s at %s (mile %d, cost %d cp)" % [kind, String(srec["name"]), river_mile, cost_cp])

	return {
		"ok": true,
		"facility_id": fid,
		"charter_id": cid,
		"cost_cp": cost_cp,
		"facility": rec.duplicate(true),
	}


# ===================================================================== 3. Regulation, Sail Reefing, Weir Water-Mark, Multure & Maintenance

func regulate_and_maintain(
	player_slot: int,
	facility_id: int,
	sails_reefed: bool,
	weir_sluice_bp: int,
	multure_bp: int,
	deice_wheel: bool,
	repair_mill: bool,
	connect_infra_id: int = 0,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_facility_owner(player_slot, facility_id)
	if not bool(auth["ok"]):
		return auth

	var fac: Dictionary = facilities[facility_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(fac["chronicle_settlement_id"])

	if weir_sluice_bp < 0 or weir_sluice_bp > BPS_MAX:
		return {"ok": false, "error": "invalid_weir_sluice_bp"}
	if multure_bp < 100 or multure_bp > 5000:
		return {"ok": false, "error": "invalid_multure_bp"}

	var fee_cp := 0
	if deice_wheel:
		fee_cp += DEICE_FEE_CP
	if repair_mill and (int(fac["integrity_bp"]) < BPS_MAX or bool(fac["fire_damaged"])):
		fee_cp += REPAIR_BASE_CP
	if fee_cp > int(st["coin_cp"]):
		return {"ok": false, "error": "insufficient_coin", "required_cp": fee_cp, "available_cp": int(st["coin_cp"])}

	if connect_infra_id != 0:
		if not facilities.has(connect_infra_id):
			return {"ok": false, "error": "unknown_infra_id"}
		var inf: Dictionary = facilities[connect_infra_id]
		if int(inf["owner_slot"]) != player_slot:
			return {"ok": false, "error": "infra_not_owned"}
		if String(inf["category"]) != "infra":
			return {"ok": false, "error": "target_not_hydraulic_infra"}
		var cids: Array = fac["connected_infra_ids"]
		if not (connect_infra_id in cids):
			cids.append(connect_infra_id)

	if fee_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - fee_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
		vendor_sink_cp += fee_cp
		_sync_ledger_coin_delta(ledger, player_slot, -fee_cp)

	fac["sails_reefed"] = sails_reefed
	var kind := String(fac["facility_kind"])
	if kind == "mill_pond_weir":
		fac["weir_sluice_bp"] = weir_sluice_bp
		_refresh_basin_starvation(int(fac["basin_id"]))
	elif kind == "stone_aqueduct":
		fac["aqueduct_sluice_open_bp"] = weir_sluice_bp

	# Multure toll fairness vs peasant boycott!
	fac["multure_bp"] = multure_bp
	var boycott_triggered := false
	if multure_bp > MAX_FAIR_MULTURE_BP:
		if not bool(fac["peasant_boycott"]):
			boycott_triggered = true
			st["boycott_events"] = int(st["boycott_events"]) + 1
			var bmsg := "PEASANT MILL-BOYCOTT at %s! Extortionate %d.%02d%% multure exceeds legal 12.00%% toll — farmers haul grain elsewhere!" % [
				String(fac["name"]), multure_bp / 100, multure_bp % 100
			]
			_push_mills_notice(player_slot, "event.PriceShock", c_sid, bmsg, 0.85, true)
			_record_incident(player_slot, facility_id, "peasant_mill_boycott", multure_bp, bmsg)
		fac["peasant_boycott"] = true
	else:
		fac["peasant_boycott"] = false

	var cleared_ice := false
	if deice_wheel:
		cleared_ice = bool(fac["wheel_iced_seized"])
		fac["wheel_iced_seized"] = false
		fac["brazier_thaw_active"] = true

	var repaired_fire := false
	if repair_mill:
		repaired_fire = bool(fac["fire_damaged"])
		fac["fire_damaged"] = false
		fac["integrity_bp"] = BPS_MAX
		if repaired_fire:
			_push_mills_notice(player_slot, "deed.Repair", c_sid,
				"Millwrights replaced charred brake-wheel timbers at %s — integrity restored to 100%%." % String(fac["name"]), 0.72, false)

	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 60
	_log_command(player_slot, &"mills_regulate_and_maintain", facility_id,
		"Regulated %s (reef=%s sluice=%d bp multure=%d bp deice=%s repair=%s)" % [
			kind, str(sails_reefed), weir_sluice_bp, multure_bp, str(deice_wheel), str(repair_mill)
		])

	return {
		"ok": true,
		"facility_id": facility_id,
		"fee_cp": fee_cp,
		"sails_reefed": bool(fac["sails_reefed"]),
		"weir_sluice_bp": int(fac["weir_sluice_bp"]),
		"multure_bp": int(fac["multure_bp"]),
		"peasant_boycott": bool(fac["peasant_boycott"]),
		"boycott_triggered": boycott_triggered,
		"cleared_ice": cleared_ice,
		"repaired_fire": repaired_fire,
		"facility": fac.duplicate(true),
	}


# ===================================================================== 4. Supply Stock & Live Livelihood Bridges

func supply_stock(
	player_slot: int,
	facility_id: int,
	commodity_kind: String,
	units: int,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_facility_owner(player_slot, facility_id)
	if not bool(auth["ok"]):
		return auth
	var comm := commodity_kind.strip_edges().to_lower()
	if not COMMODITY_UNIT_COST_CP.has(comm):
		return {"ok": false, "error": "unknown_commodity_kind"}
	if units <= 0:
		return {"ok": false, "error": "invalid_units"}

	var st: Dictionary = slots[player_slot]
	var cost_cp := units * int(COMMODITY_UNIT_COST_CP[comm])
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)

	var raw_stock: Dictionary = st["raw_stock"]
	raw_stock[comm] = int(raw_stock.get(comm, 0)) + units
	st["command_seq"] = int(st["command_seq"]) + 1
	_log_command(player_slot, &"mills_supply_stock", facility_id, "Loaded %d %s (%d cp)" % [units, comm, cost_cp])

	return {
		"ok": true,
		"commodity_kind": comm,
		"units_added": units,
		"cost_cp": cost_cp,
		"new_stock": int(raw_stock[comm]),
	}


## Live Bridge: Pulls harvested grain (`wheat`, `barley`, `winter_rye`) directly from `FarmingFishingSim`!
func import_grain_from_farming(player_slot: int, farm_sim: FarmingFishingSim) -> Dictionary:
	if not is_slot_active(player_slot) or farm_sim == null:
		return {"ok": false, "error": "invalid_farming_bridge"}
	if not farm_sim.has_slot(player_slot):
		return {"ok": false, "error": "farming_slot_missing"}
	var fstate := farm_sim.ensure_slot(player_slot)
	var pantry: Dictionary = fstate.get("harvest_pantry", {})
	var pulled := 0
	for crop: String in ["wheat", "barley", "winter_rye"]:
		var q := int(pantry.get(crop, 0))
		if q > 0:
			pulled += q
			pantry[crop] = 0
	var st: Dictionary = slots[player_slot]
	var raw_stock: Dictionary = st["raw_stock"]
	raw_stock["grain"] = int(raw_stock.get("grain", 0)) + pulled
	return {
		"ok": true,
		"grain_imported": pulled,
		"total_grain_stock": int(raw_stock["grain"]),
	}


## Live Bridge: Exports Stone-Ground Fine Bolted Flour into `CulinaryBrewingSim` pantry!
func export_flour_to_culinary(player_slot: int, culinary_sim: CulinaryBrewingSim, units: int) -> Dictionary:
	if not is_slot_active(player_slot) or culinary_sim == null or units <= 0:
		return {"ok": false, "error": "invalid_culinary_bridge"}
	var st: Dictionary = slots[player_slot]
	var out_stock: Dictionary = st["output_stock"]
	var avail := int(out_stock.get("fine_bolted_flour", 0))
	if avail < units:
		return {"ok": false, "error": "insufficient_flour_stock", "available": avail}
	if not culinary_sim.has_slot(player_slot):
		return {"ok": false, "error": "culinary_slot_missing"}
	out_stock["fine_bolted_flour"] = avail - units
	culinary_sim.stock_pantry(player_slot, {"wheat": units, "barley": units})
	return {
		"ok": true,
		"flour_delivered": units,
		"remaining_flour": int(out_stock["fine_bolted_flour"]),
	}


## Live Bridge: Exports Water-Sawn Seasoned Oak Planks directly to `ManorEstateSim` structural repair stock!
func export_planks_to_estate(player_slot: int, estate_sim: ManorEstateSim, estate_id: int, units: int) -> Dictionary:
	if not is_slot_active(player_slot) or estate_sim == null or units <= 0:
		return {"ok": false, "error": "invalid_estate_bridge"}
	var st: Dictionary = slots[player_slot]
	var out_stock: Dictionary = st["output_stock"]
	var avail := int(out_stock.get("seasoned_oak_planks", 0))
	if avail < units:
		return {"ok": false, "error": "insufficient_plank_stock", "available": avail}
	if not estate_sim.estates.has(estate_id):
		return {"ok": false, "error": "unknown_estate_id"}
	var est: Dictionary = estate_sim.estates[estate_id]
	out_stock["seasoned_oak_planks"] = avail - units
	# Boost estate roof/masonry timber readiness directly!
	est["roof_integrity_bp"] = mini(BPS_MAX, int(est.get("roof_integrity_bp", BPS_MAX)) + units * 250)
	return {
		"ok": true,
		"planks_delivered": units,
		"remaining_planks": int(out_stock["seasoned_oak_planks"]),
		"estate_roof_integrity_bp": int(est["roof_integrity_bp"]),
	}


# ===================================================================== 5. Live C++ MatterSim Probes (Aqueduct Water Flow & Windmill Brake-Wheel Fire!)

## Runs a live C++ `MatterSim` Aqueduct Sluice Water Propagation Probe:
##   - Builds an elevated ashlar `stone` aqueduct trough inside C++ `MatterSim`.
##   - When `sluice_open_bp >= 4000`: opens the upstream sluice gate and propagates real C++ `water`
##     cells down the length of the stone channel into the downstream cistern (`water_cells_downstream > 0`)!
##   - When `sluice_open_bp < 4000`: solid stone sluice barrier holds back all water (`water_cells_downstream == 0`)!
static func run_aqueduct_sluice_matter_probe(sluice_open_bp: int = 8000) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(18, 9, 8)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 16.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 18)
	msim.call(&"set_focus", Vector3(9.0, 4.0, 4.0), 36.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_water := int(mids.get("water", 9))

	# Stone aqueduct bridge deck & parapet channel walls running along X = 0..17, Z = 2..5
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(17, 1, 7), id_stone, true)
	# Sloped stone channel bed stepping gently down from upstream (x=1..6, y=3) -> mid (x=7..11, y=2) -> cistern (x=12..16, y=1)
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(6, 2, 5), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 1), Vector3i(17, 6, 2), id_stone, true)   # North parapet wall
	msim.call(&"paint_box", Vector3i(0, 2, 5), Vector3i(17, 6, 6), id_stone, true)   # South parapet wall
	msim.call(&"paint_box", Vector3i(0, 2, 2), Vector3i(0, 6, 5), id_stone, true)    # West headwall
	msim.call(&"paint_box", Vector3i(17, 2, 2), Vector3i(17, 6, 5), id_stone, true)  # East cistern wall

	var gate_open := sluice_open_bp >= 4000
	if not gate_open:
		# Closed sluice gate seals off x = 5 completely!
		msim.call(&"paint_box", Vector3i(5, 2, 3), Vector3i(5, 6, 4), id_stone, true)

	# Fill upstream head-tank behind sluice gate (x = 1..4, y = 3..6, z = 3..4) with real C++ MatterSim water!
	msim.call(&"paint_box", Vector3i(1, 3, 3), Vector3i(4, 6, 4), id_water, false)

	var flow_curve: Array[int] = []
	var max_downstream_cells := 0
	var furthest_x := 4
	for step_i in range(22):
		if gate_open and step_i < 12:
			# Continuous upstream aqueduct head supply while sluice is open
			msim.call(&"paint_box", Vector3i(1, 4, 3), Vector3i(3, 5, 4), id_water, false)
		msim.call(&"step", 0.05)
		var ds_cnt := 0
		for x in range(6, 17):
			for y in range(2, 7):
				for z in range(3, 5):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_water:
						if x > furthest_x:
							furthest_x = x
						if x >= 9:
							ds_cnt += 1
		if ds_cnt > max_downstream_cells:
			max_downstream_cells = ds_cnt
		flow_curve.append(ds_cnt)

	return {
		"ok": true,
		"sluice_open_bp": sluice_open_bp,
		"gate_open": gate_open,
		"water_cells_downstream": max_downstream_cells,
		"furthest_x": furthest_x,
		"channel_propagated": gate_open and max_downstream_cells > 0 and furthest_x >= 10,
		"flow_curve": flow_curve,
	}


## Runs a live C++ `MatterSim` Windmill Brake-Wheel Friction Fire Probe:
##   - Gale/storm (`wind_speed_dkts >= 240`) with UNREEFED sails drives wooden brake-wheel friction
##     into runaway heat -> ignites real C++ `MatterSim` `fire` cells (`>= 600.0°C` / `>= 6000 dc`!)!
##   - Reefed sails (`sails_reefed == true`) even in the same storm gale stay cool (`< 120.0°C`, `0` fire)!
static func run_windmill_brake_fire_matter_probe(
	wind_speed_dkts: int,
	sails_reefed: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 10, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 15.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_thatch := int(mids.get("thatch", 5))
	var id_fire := int(mids.get("fire", 15))

	# Stone plinth base + Oak Windmill Cap & Wooden Brake-Wheel Rim + Dry Mill-Dust Loft Timber
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 4, 9), id_wood, true)    # Wooden brake-wheel housing
	msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(8, 5, 8), id_thatch, true)  # Dry flour-dust timber beam collar

	var overspeed := (wind_speed_dkts >= GALE_DANGER_WIND_DKTS) and (not sails_reefed)
	if overspeed:
		# Runaway gale brake friction pushes elm/oak brake shoe past 680°C -> ignites real MatterSim fire!
		var friction_c := clampf(680.0 + float(wind_speed_dkts - GALE_DANGER_WIND_DKTS) * 2.2, 680.0, 920.0)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 4, z), friction_c)
				msim.call(&"set_temperature", Vector3i(x, 5, z), friction_c - 30.0)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var fp := Vector3i(6 + dx, 6, 6 + dz)
				msim.call(&"set_cell", fp, id_fire, false)
				msim.call(&"set_temperature", fp, friction_c + 80.0)
	else:
		# Governed reefed brake (or moderate breeze) stays cool (< 95°C) with zero ignition!
		var cool_c := clampf(26.0 + float(wind_speed_dkts) * (0.18 if sails_reefed else 0.28), 22.0, 96.0)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 4, z), cool_c)

	var curve_dc: Array[int] = []
	var peak_c := 15.0
	var fire_cells := 0
	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_max := 15.0
		var step_fires := 0
		for x in range(3, 11):
			for y in range(2, 9):
				for z in range(3, 11):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_max:
						step_max = tc
					if int(msim.call(&"get_cell", p)) == id_fire:
						step_fires += 1
		if step_max > peak_c:
			peak_c = step_max
		if step_fires > fire_cells:
			fire_cells = step_fires
		curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var ignited := overspeed and peak_dc >= BRAKE_FIRE_MIN_DC and fire_cells > 0
	return {
		"ok": true,
		"wind_speed_dkts": wind_speed_dkts,
		"sails_reefed": sails_reefed,
		"overspeed": overspeed,
		"ignited": ignited,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells,
		"thermal_curve_dc": curve_dc,
	}


static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


# ===================================================================== 6. Pure Fixed-Point Hydraulic & Wind Power Telemetry

## Evaluates live fixed-point river discharge (`flow_ls`), hydraulic head (`head_cm`),
## upstream water-rights starvation, drought resilience, and shaft torque (`torque_nm_bp`)!
@warning_ignore("integer_division")
func compute_facility_telemetry(facility_id: int, weather_sim: WeatherClimateSim = null) -> Dictionary:
	if not facilities.has(facility_id):
		return {"ok": false, "error": "unknown_facility"}
	var fac: Dictionary = facilities[facility_id]
	var kind := String(fac["facility_kind"])
	var spec: Dictionary = FACILITY_SPECS[kind]
	var drive := String(fac["drive_mode"])

	var w_state := "clear"
	var w_season := "Spring"
	var ambient_dc := 140
	var wind_dkts := 115
	var precip_bps := 1200
	if weather_sim != null:
		var wsnap := weather_sim.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear"))
		w_season = String(wsnap.get("season", "Spring"))
		ambient_dc = int(wsnap.get("ambient_temp_dc", 140))
		wind_dkts = int(wsnap.get("wind_speed_dkts", 115))
		precip_bps = int(wsnap.get("precipitation_bps", 0))

	var is_drought := (w_state == "heatwave") or (w_season == "Summer" and precip_bps <= 400 and ambient_dc >= 280)
	var is_rain := (w_state == "rain" or w_state == "storm" or precip_bps >= 5000)

	# Post Windmill Physics
	if drive == "wind_sails":
		var eff_wind := wind_dkts + int(fac["wind_bonus_dkts"])
		var reefed := bool(fac["sails_reefed"])
		var sail_bp := 5800 if reefed else BPS_MAX
		var torque_nm_bp := (eff_wind * eff_wind * sail_bp * int(spec["wheel_eff_bp"])) / 4000000
		var rpm_d := clampi((eff_wind * sail_bp) / 9500, 0, 420)
		var overspeed_risk := (eff_wind >= GALE_DANGER_WIND_DKTS or w_state == "storm" or w_state == "blizzard") and (not reefed)
		return {
			"ok": true,
			"drive_mode": drive,
			"weather_state": w_state,
			"season": w_season,
			"ambient_temp_dc": ambient_dc,
			"wind_speed_dkts": eff_wind,
			"sails_reefed": reefed,
			"flow_ls": 0,
			"head_cm": 0,
			"torque_nm_bp": torque_nm_bp,
			"torque_nm": torque_nm_bp / 100,
			"rpm_d": rpm_d,
			"overspeed_risk": overspeed_risk,
			"stalled_calm": eff_wind < MIN_WIND_DKTS,
			"drought_active": is_drought,
			"starved_by_upstream": false,
			"culprit_weir_id": 0,
		}

	# Hydraulic Waterwheel / Weir / Aqueduct Physics
	var nat_flow := int(fac["base_river_flow_ls"])
	if is_drought:
		nat_flow = (nat_flow * (BPS_MAX - DROUGHT_FLOW_DROP_BP)) / BPS_MAX
	elif is_rain:
		nat_flow = (nat_flow * (BPS_MAX + RAIN_FLOW_SURGE_BP)) / BPS_MAX

	# Check if any upstream Mill-Pond Weir on the same basin is hoarding water above LEGAL_WEIR_MARK_BP!
	var culprit_weir := _find_upstream_hoarding_weir(int(fac["basin_id"]), int(fac["river_mile"]), facility_id)
	var starved := not culprit_weir.is_empty()
	if starved:
		nat_flow = (nat_flow * (BPS_MAX - HOARD_STARVATION_DROP_BP)) / BPS_MAX

	# Add connected Mill-Pond Weir & Stone Aqueduct buffers!
	var buffer_flow := 0
	var extra_head_cm := 0
	var has_weir := false
	var has_aqueduct := false
	for iid_v in (fac["connected_infra_ids"] as Array):
		var iid := int(iid_v)
		if not facilities.has(iid):
			continue
		var inf: Dictionary = facilities[iid]
		if String(inf["facility_kind"]) == "mill_pond_weir" and int(inf["pond_storage_m3"]) >= 120:
			has_weir = true
			buffer_flow += WEIR_BUFFER_FLOW_LS
			extra_head_cm += 60
		elif String(inf["facility_kind"]) == "stone_aqueduct" and int(inf["aqueduct_sluice_open_bp"]) >= 4000:
			has_aqueduct = true
			buffer_flow += AQUEDUCT_FLOW_LS
			extra_head_cm += AQUEDUCT_HEAD_BONUS_CM

	var eff_flow := nat_flow + buffer_flow
	var eff_head := int(spec["base_head_cm"]) + extra_head_cm
	var torque_nm_bp := (eff_flow * eff_head * int(spec["wheel_eff_bp"])) / 100000
	var rpm_d := clampi((eff_flow * int(spec["wheel_eff_bp"])) / 85000, 0, 260)

	var freeze_threshold := FREEZE_UNDERSHOT_DC if drive == "undershot_water" else FREEZE_OVERSHOT_DC
	var freeze_risk := (ambient_dc <= freeze_threshold or w_state == "blizzard") and (not bool(fac["brazier_thaw_active"]))

	return {
		"ok": true,
		"drive_mode": drive,
		"weather_state": w_state,
		"season": w_season,
		"ambient_temp_dc": ambient_dc,
		"wind_speed_dkts": wind_dkts,
		"natural_flow_ls": nat_flow,
		"buffer_flow_ls": buffer_flow,
		"flow_ls": eff_flow,
		"head_cm": eff_head,
		"has_weir_buffer": has_weir,
		"has_aqueduct_buffer": has_aqueduct,
		"torque_nm_bp": torque_nm_bp,
		"torque_nm": torque_nm_bp / 100,
		"rpm_d": rpm_d,
		"drought_active": is_drought,
		"insufficient_flow": eff_flow < int(spec["min_flow_ls"]),
		"freeze_risk": freeze_risk,
		"starved_by_upstream": starved,
		"culprit_weir_id": int(culprit_weir.get("facility_id", 0)),
		"culprit_slot": int(culprit_weir.get("owner_slot", -1)),
		"culprit_sluice_bp": int(culprit_weir.get("weir_sluice_bp", 0)),
	}


## Pure fixed-point wind & flow torque curve samplers (used by UI charts & engineering audits).
@warning_ignore("integer_division")
static func sample_wind_torque_curve(sails_reefed: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sail_bp := 5800 if sails_reefed else BPS_MAX
	for w in range(20, 340, 20):
		var t_bp := (w * w * sail_bp * 6200) / 4000000
		out.append({"wind_dkts": w, "torque_nm_bp": t_bp, "torque_nm": t_bp / 100, "overspeed": (w >= GALE_DANGER_WIND_DKTS and not sails_reefed)})
	return out


@warning_ignore("integer_division")
static func sample_flow_torque_curve(head_cm: int = 360, eff_bp: int = 7800) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fl in range(200, 2200, 200):
		var t_bp := (fl * head_cm * eff_bp) / 100000
		out.append({"flow_ls": fl, "torque_nm_bp": t_bp, "torque_nm": t_bp / 100})
	return out


# ===================================================================== 7. Operating a Mill Shift & Minting Promoted $i64 Goods

@warning_ignore("integer_division")
func operate_shift(
	player_slot: int,
	facility_id: int,
	batch_kind: String,
	input_units: int,
	weather_sim: WeatherClimateSim = null,
	ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	var auth := _require_facility_owner(player_slot, facility_id)
	if not bool(auth["ok"]):
		return auth
	var bkind := batch_kind.strip_edges().to_lower()
	if not BATCH_SPECS.has(bkind):
		return {"ok": false, "error": "unknown_batch_kind"}
	if input_units <= 0:
		return {"ok": false, "error": "invalid_input_units"}

	var fac: Dictionary = facilities[facility_id]
	var st: Dictionary = slots[player_slot]
	var fspec: Dictionary = FACILITY_SPECS[String(fac["facility_kind"])]
	if String(fac["category"]) != "mill":
		return {"ok": false, "error": "facility_is_infrastructure_not_mill"}
	if not (bkind in (fspec["supported_batches"] as Array)):
		return {"ok": false, "error": "batch_unsupported_by_mill", "facility_kind": String(fac["facility_kind"])}

	if bool(fac["fire_damaged"]):
		return {"ok": false, "error": "mill_fire_damaged", "integrity_bp": int(fac["integrity_bp"])}
	if bool(fac["wheel_iced_seized"]):
		return {"ok": false, "error": "wheel_iced_seized", "facility_id": facility_id}
	if bkind == "custom_multure" and bool(fac["peasant_boycott"]):
		return {"ok": false, "error": "peasant_mill_boycott", "multure_bp": int(fac["multure_bp"])}

	var c_sid := int(fac["chronicle_settlement_id"])
	var tel := compute_facility_telemetry(facility_id, weather_sim)
	var drive := String(fac["drive_mode"])

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# 1. Windmill Storm Overspeed -> Live C++ MatterSim `sail_overspeed_fire` (>= 600°C)!
	var matter_probe := {}
	if drive == "wind_sails":
		if bool(tel["stalled_calm"]):
			return {"ok": false, "error": "insufficient_wind", "wind_speed_dkts": int(tel["wind_speed_dkts"]), "telemetry": tel}
		if run_live_matter and (int(tel["wind_speed_dkts"]) >= GALE_DANGER_WIND_DKTS or bool(tel["overspeed_risk"])):
			matter_probe = run_windmill_brake_fire_matter_probe(int(tel["wind_speed_dkts"]), bool(fac["sails_reefed"]))
			if bool(matter_probe.get("ok", false)):
				fac["last_brake_temp_dc"] = int(matter_probe["peak_temp_dc"])
				if bool(matter_probe.get("ignited", false)):
					fac["fire_damaged"] = true
					fac["integrity_bp"] = maxi(1500, int(fac["integrity_bp"]) - 5500)
					st["fire_incidents"] = int(st["fire_incidents"]) + 1
					var fmsg := "SAIL OVERSPEED FIRE (%d.%d°C) at %s! Unreefed sails in %d.%d kt gale ignited the wooden brake-wheel!" % [
						int(matter_probe["peak_temp_dc"]) / 10, absi(int(matter_probe["peak_temp_dc"]) % 10),
						String(fac["name"]), int(tel["wind_speed_dkts"]) / 10, int(tel["wind_speed_dkts"]) % 10
					]
					_push_mills_notice(player_slot, "event.FireStarted", c_sid, fmsg, 0.96, true)
					_push_mills_notice(player_slot, "deed.BuildingDamaged", c_sid, fmsg, 0.90, false)
					_record_incident(player_slot, facility_id, "sail_overspeed_fire", int(matter_probe["peak_temp_dc"]), fmsg)
					return {
						"ok": false,
						"error": "sail_overspeed_fire",
						"hazard": "sail_overspeed_fire",
						"matter_probe": matter_probe,
						"integrity_bp": int(fac["integrity_bp"]),
						"telemetry": tel,
					}
	else:
		# 2. Waterwheel Engineering Hazards: Winter Freeze, Upstream Starvation & Summer Drought!
		if bool(tel["freeze_risk"]):
			fac["wheel_iced_seized"] = true
			var imsg := "WHEEL ICED SEIZED at %s (%d.%d°C)! Ice locked the unheated waterwheel — thaw & de-ice before grinding!" % [
				String(fac["name"]), int(tel["ambient_temp_dc"]) / 10, absi(int(tel["ambient_temp_dc"]) % 10)
			]
			_push_mills_notice(player_slot, "event.ThreatEscalated", c_sid, imsg, 0.85, true)
			_record_incident(player_slot, facility_id, "wheel_iced_seized", int(tel["ambient_temp_dc"]), imsg)
			return {
				"ok": false,
				"error": "wheel_iced_seized",
				"hazard": "wheel_iced_seized",
				"ambient_temp_dc": int(tel["ambient_temp_dc"]),
				"telemetry": tel,
			}

		if bool(tel["starved_by_upstream"]) and bool(tel["insufficient_flow"]):
			fac["downstream_flow_starved"] = true
			var smsg := "DOWNSTREAM FLOW STARVED at %s (%d L/s)! Upstream weir (0x%s) hoarding water above legal 65%% water-mark!" % [
				String(fac["name"]), int(tel["flow_ls"]), RealmRng.to_hex64(int(tel["culprit_weir_id"])).substr(0, 10)
			]
			_push_mills_notice(player_slot, "event.Drought", c_sid, smsg, 0.88, true)
			_record_incident(player_slot, facility_id, "downstream_flow_starved", int(tel["flow_ls"]), smsg)
			return {
				"ok": false,
				"error": "downstream_flow_starved",
				"hazard": "downstream_flow_starved",
				"flow_ls": int(tel["flow_ls"]),
				"culprit_weir_id": int(tel["culprit_weir_id"]),
				"culprit_slot": int(tel["culprit_slot"]),
				"telemetry": tel,
			}

		if bool(tel["insufficient_flow"]):
			var dmsg := "MILL STALLED (%d L/s < %d L/s min) at %s! Summer drought collapsed river discharge — build a Mill-Pond Weir or Stone Aqueduct!" % [
				int(tel["flow_ls"]), int(fspec["min_flow_ls"]), String(fac["name"])
			]
			_push_mills_notice(player_slot, "event.Drought", c_sid, dmsg, 0.82, false)
			_record_incident(player_slot, facility_id, "insufficient_head_flow", int(tel["flow_ls"]), dmsg)
			return {
				"ok": false,
				"error": "insufficient_head_flow",
				"hazard": "insufficient_head_flow",
				"flow_ls": int(tel["flow_ls"]),
				"min_flow_ls": int(fspec["min_flow_ls"]),
				"telemetry": tel,
			}

		# If backed by a Stone Aqueduct & run_live_matter enabled, verify live C++ MatterSim aqueduct water flow!
		if run_live_matter and bool(tel["has_aqueduct_buffer"]):
			matter_probe = run_aqueduct_sluice_matter_probe(8000)

		# Drain Mill-Pond Weir reserve slightly during drought drawdown; recharge in normal/rain weather
		for iid_v in (fac["connected_infra_ids"] as Array):
			var iid := int(iid_v)
			if facilities.has(iid) and String((facilities[iid] as Dictionary)["facility_kind"]) == "mill_pond_weir":
				var weir: Dictionary = facilities[iid]
				if bool(tel["drought_active"]):
					weir["pond_storage_m3"] = maxi(0, int(weir["pond_storage_m3"]) - 120)
				else:
					weir["pond_storage_m3"] = mini(int(weir["pond_capacity_m3"]), int(weir["pond_storage_m3"]) + 240)

	# 3. Consume Raw Input Commodity (except peasant custom_multure where villagers bring their own grain!)
	var bspec: Dictionary = BATCH_SPECS[bkind]
	var in_comm := String(bspec["input_commodity"])
	if in_comm != "none":
		var raw_stock: Dictionary = st["raw_stock"]
		var avail := int(raw_stock.get(in_comm, 0))
		if avail < input_units:
			return {"ok": false, "error": "insufficient_raw_stock", "commodity": in_comm, "available": avail, "requested": input_units}
		raw_stock[in_comm] = avail - input_units

	# 4. Compute Mechanical Output Yield, Multure Toll & Crown Water-Tax (`0 cp` conservation drift!)
	var torque_bp := int(tel["torque_nm_bp"])
	var power_bonus_bp := clampi(torque_bp / 25, 0, 3500)  # Up to +35% throughput from high hydraulic head / reefed gale!
	var out_units := 0
	var gross_cp := 0
	var multure_cp := 0
	var water_tax_cp := 0
	var net_owner_cp := 0

	if bkind == "custom_multure":
		# Villagers bring `input_units` grain; miller legally retains `multure_bp` (default 625 bp = 1/16th) as flour & toll coin!
		out_units = maxi(1, (input_units * int(fac["multure_bp"])) / BPS_MAX)
		multure_cp = maxi(1, (input_units * int(bspec["unit_value_cp"]) * int(fac["multure_bp"])) / BPS_MAX)
		water_tax_cp = (multure_cp * int(fac["water_tax_bp"])) / BPS_MAX
		net_owner_cp = multure_cp - water_tax_cp
		st["coin_cp"] = int(st["coin_cp"]) + net_owner_cp
		st["multure_gross_cp"] = int(st["multure_gross_cp"]) + multure_cp
		st["water_tax_paid_cp"] = int(st["water_tax_paid_cp"]) + water_tax_cp
		crown_treasury_cp += water_tax_cp
		total_multure_gross_cp += multure_cp
		_sync_ledger_coin_delta(ledger, player_slot, net_owner_cp)
	else:
		out_units = maxi(1, (input_units * (int(bspec["output_ratio_bp"]) + power_bonus_bp)) / BPS_MAX)
		var base_gross := out_units * int(bspec["unit_value_cp"])
		gross_cp = (base_gross * clampi(int(fac["goods_index_bp"]), 8000, 15500)) / BPS_MAX
		water_tax_cp = (gross_cp * int(fac["water_tax_bp"])) / BPS_MAX
		net_owner_cp = gross_cp - water_tax_cp
		st["coin_cp"] = int(st["coin_cp"]) + net_owner_cp
		st["production_gross_cp"] = int(st["production_gross_cp"]) + gross_cp
		st["water_tax_paid_cp"] = int(st["water_tax_paid_cp"]) + water_tax_cp
		crown_treasury_cp += water_tax_cp
		total_production_gross_cp += gross_cp
		_sync_ledger_coin_delta(ledger, player_slot, net_owner_cp)

	var out_key := String(bspec["output_stock_key"])
	var out_stock: Dictionary = st["output_stock"]
	out_stock[out_key] = int(out_stock.get(out_key, 0)) + out_units

	fac["downstream_flow_starved"] = false
	fac["last_flow_ls"] = int(tel["flow_ls"])
	fac["last_head_cm"] = int(tel["head_cm"])
	fac["last_torque_nm_bp"] = torque_bp
	fac["shifts_completed"] = int(fac["shifts_completed"]) + 1
	fac["total_units_milled"] = int(fac["total_units_milled"]) + out_units

	# 5. Mint Promoted `$i64` ItemModel into Live `ItemLedger` for signature milled goods!
	var product_id := _alloc_product_id(player_slot, facility_id)
	var ledger_item_id := 0
	var item_quality := clampi(195 + power_bonus_bp / 90, 185, 245)
	var item_band := "fine" if item_quality < 224 else "masterwork"
	var item_promoted := false
	var display_name := "%s (%s)" % [String(bspec["title"]), String(fac["settlement_name"])]

	var lmode := String(bspec["ledger_mode"])
	if ledger != null and ledger.is_slot_active(player_slot) and lmode != "none":
		var mint_res := _mint_milled_item_into_ledger(ledger, player_slot, st, fac, bkind, display_name, String(bspec["promotion_reason"]), power_bonus_bp)
		if bool(mint_res.get("ok", false)):
			ledger_item_id = int(mint_res["item_id"])
			item_quality = int(mint_res["quality"])
			item_band = String(mint_res["band"])
			item_promoted = bool(mint_res["promoted"])

	var prec := {
		"product_id": product_id,
		"ledger_item_id": ledger_item_id,
		"batch_kind": bkind,
		"display_name": display_name,
		"owner_slot": player_slot,
		"facility_id": facility_id,
		"settlement_name": String(fac["settlement_name"]),
		"units_produced": out_units,
		"torque_nm_bp": torque_bp,
		"flow_ls": int(tel["flow_ls"]),
		"quality": item_quality,
		"band": item_band,
		"promoted": item_promoted,
		"gross_value_cp": gross_cp + multure_cp,
		"water_tax_cp": water_tax_cp,
		"net_owner_cp": net_owner_cp,
		"downstream": String(bspec["downstream"]),
		"milled_tick": current_tick,
		"milled_year": current_year,
	}
	product_ledger[product_id] = prec
	(st["minted_product_ids"] as Array).append(product_id)

	_log_command(player_slot, &"mills_operate_shift", facility_id,
		"Milled %d %s (torque=%d Nm, gross=%d cp, tax=%d cp)" % [out_units, bkind, torque_bp / 100, gross_cp + multure_cp, water_tax_cp])

	return {
		"ok": true,
		"facility_id": facility_id,
		"product_id": product_id,
		"ledger_item_id": ledger_item_id,
		"batch_kind": bkind,
		"units_produced": out_units,
		"quality": item_quality,
		"band": item_band,
		"promoted": item_promoted,
		"gross_value_cp": gross_cp + multure_cp,
		"multure_cp": multure_cp,
		"water_tax_cp": water_tax_cp,
		"net_owner_cp": net_owner_cp,
		"telemetry": tel,
		"matter_probe": matter_probe,
		"product": prec.duplicate(true),
	}


func _mint_milled_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	fac: Dictionary,
	bkind: String,
	display_name: String,
	promo_reason: String,
	power_bonus_bp: int
) -> Dictionary:
	var skill := clampi(84 + power_bonus_bp / 250, 84, 98)
	var cult := String(st["culture_id"])
	var lres := {}

	if bkind == "fine_bolted_flour" or bkind == "ground_spice":
		var inputs: Array = [
			{"ingredient": "grain.fine", "share": 0.625, "freshness": 1.0},
			{"ingredient": "milk", "share": 0.25, "freshness": 1.0},
			{"ingredient": "salt", "share": 0.125, "freshness": 1.0},
		]
		if bkind == "ground_spice":
			inputs = [
				{"ingredient": "grain.fine", "share": 0.50, "freshness": 1.0},
				{"ingredient": "spice.warm", "share": 0.375, "freshness": 1.0},
				{"ingredient": "salt", "share": 0.125, "freshness": 1.0},
			]
		lres = ledger.submit_command(player_slot, "cook_dish", {
			"template": "dish.bread",
			"method": "cook.bake",
			"station": "st.kitchen",
			"eater_culture": cult,
			"skill": float(skill),
			"inputs": inputs,
		})
	elif bkind == "fulled_broadcloth":
		lres = ledger.submit_command(player_slot, "forge_item", {
			"base": "arm.cloak",
			"inputs": [
				{"material": "fibre.wool", "share": 0.75},
				{"material": "fibre.felt", "share": 0.25},
			],
			"process": {
				"hs": "hs.wood_fire",
				"bellows": false,
				"quench": "q.air",
				"temper": "t.none",
				"folds": 0,
				"skill": skill,
				"tool_q": 0.96,
				"station": "st.hearth",
			},
			"culture": cult,
		})
	else:
		# Water-Sawn Seasoned Oak Planks (`wood.oak` + `wood.heartwood`)
		lres = ledger.submit_command(player_slot, "forge_item", {
			"base": "wpn.blunt.staff",
			"inputs": [
				{"material": "wood.oak", "share": 0.875},
				{"material": "wood.heartwood", "share": 0.125},
			],
			"process": {
				"hs": "hs.wood_fire",
				"bellows": false,
				"quench": "q.air",
				"temper": "t.none",
				"folds": 0,
				"skill": skill,
				"tool_q": 0.95,
				"station": "st.hearth",
			},
			"culture": cult,
		})

	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 210
	var band := "fine"
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 210))
		band = String(stats.get("band", "fine"))
		ledger.submit_command(player_slot, "name_item", {"item_id": iid, "name": display_name})
		item_obj.promote(
			promo_reason,
			current_tick,
			current_year,
			int(st["person_id"]),
			String(st["name"]),
			String(fac["settlement_name"])
		)
		var lst := ledger.slot_state(player_slot)
		if not lst.is_empty():
			var pids: Array = lst["promoted_item_ids"]
			if not (iid in pids):
				pids.append(iid)
		promoted = item_obj.promoted

	return {"ok": true, "item_id": iid, "quality": qual, "band": band, "promoted": promoted}


# ===================================================================== 8. Upstream Damming & Magistrate Water-Rights Law (`TrialSim` + `NoticeFeed`)

func _find_upstream_hoarding_weir(basin_id: int, river_mile: int, exclude_fid: int) -> Dictionary:
	for fid: int in _sorted_int_keys(facilities):
		if fid == exclude_fid:
			continue
		var f: Dictionary = facilities[fid]
		if String(f["facility_kind"]) != "mill_pond_weir":
			continue
		if int(f["basin_id"]) == basin_id and int(f["river_mile"]) < river_mile:
			if int(f["weir_sluice_bp"]) > LEGAL_WEIR_MARK_BP:
				return f
	return {}


func _refresh_basin_starvation(basin_id: int) -> void:
	for fid: int in _sorted_int_keys(facilities):
		var f: Dictionary = facilities[fid]
		if int(f["basin_id"]) != basin_id or String(f["category"]) != "mill":
			continue
		if String(f["drive_mode"]) == "wind_sails":
			f["downstream_flow_starved"] = false
			continue
		var culprit := _find_upstream_hoarding_weir(basin_id, int(f["river_mile"]), fid)
		f["downstream_flow_starved"] = not culprit.is_empty()


## Files a Magistrate Water-Rights Writ against an illegally raised upstream weir (`weir_sluice_bp > 6500 bp`):
##   - Fines ONLY the offending upstream owner -> `crown_treasury_cp` (`0 cp` drift!)
##   - Records a live `TrialSim` `water_rights_violation` charge against the offender slot
##   - Forces the illegal weir sluice open down to `5000 bp` & restores downstream mill flow
##   - Emits formal Magistrate Proclamation on `NoticeFeed` (`event.Judgement` + `event.BountyPosted`)!
func file_water_writ(
	petitioner_slot: int,
	downstream_facility_id: int,
	upstream_facility_id: int,
	trial_sim: TrialSim = null,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_facility_owner(petitioner_slot, downstream_facility_id)
	if not bool(auth["ok"]):
		return auth
	if not facilities.has(upstream_facility_id):
		return {"ok": false, "error": "unknown_upstream_facility"}

	var ds: Dictionary = facilities[downstream_facility_id]
	var us: Dictionary = facilities[upstream_facility_id]
	if String(us["facility_kind"]) != "mill_pond_weir":
		return {"ok": false, "error": "upstream_not_a_weir"}
	if int(ds["basin_id"]) != int(us["basin_id"]) or int(us["river_mile"]) >= int(ds["river_mile"]):
		return {"ok": false, "error": "not_upstream_on_same_basin"}

	var illegal_mark_bp := int(us["weir_sluice_bp"])
	if illegal_mark_bp <= LEGAL_WEIR_MARK_BP:
		return {
			"ok": false,
			"error": "no_water_rights_violation",
			"weir_sluice_bp": illegal_mark_bp,
			"legal_watermark_bp": LEGAL_WEIR_MARK_BP,
		}

	var offender_slot := int(us["owner_slot"])
	var off_st: Dictionary = slots[offender_slot]
	var fine_cp := mini(WATER_RIGHTS_FINE_CP, int(off_st["coin_cp"]))

	# Exact accounting conservation: fine deducted ONLY from offender -> crown_treasury_cp (0 cp drift, 0 bleed to petitioner!)
	off_st["coin_cp"] = int(off_st["coin_cp"]) - fine_cp
	off_st["fines_paid_cp"] = int(off_st["fines_paid_cp"]) + fine_cp
	off_st["water_rights_violations"] = int(off_st["water_rights_violations"]) + 1
	crown_treasury_cp += fine_cp
	_sync_ledger_coin_delta(ledger, offender_slot, -fine_cp)

	# Force illegal upstream weir sluice open back below the Crown legal water-mark!
	us["weir_sluice_bp"] = 5000
	_refresh_basin_starvation(int(ds["basin_id"]))
	ds["downstream_flow_starved"] = false

	var writ_id := _alloc_writ_id(offender_slot, upstream_facility_id)
	var c_sid := int(us["chronicle_settlement_id"])
	var w_msg := "WATER-RIGHTS WRIT 0x%s: Magistrate fined %s %d cp for illegal weir hoarding (%d.%02d%% > 65.00%% Crown water-mark) starving %s; sluice forced open!" % [
		RealmRng.to_hex64(writ_id).substr(0, 10), String(off_st["name"]), fine_cp,
		illegal_mark_bp / 100, illegal_mark_bp % 100, String(ds["name"])
	]

	# Live TrialSim Criminal Record Integration!
	var trial_crime_res := {}
	if trial_sim != null:
		trial_sim.ensure_slot(offender_slot, maxi(fine_cp, int(off_st["coin_cp"])), 0)
		trial_crime_res = trial_sim.record_crime(offender_slot, {
			"deed_kind": "Theft",
			"subtype": "water_rights_violation",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 250,
			"bounty_delta": WATER_RIGHTS_FINE_CP,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [int((slots[petitioner_slot] as Dictionary)["person_id"])],
		})

	# Post formal Water-Rights Proclamation on NoticeFeed (immediate toast via deed.Accuse + notice-board Judgement/Bounty)!
	_push_mills_notice(offender_slot, "deed.Accuse", c_sid, w_msg, 0.96, true)
	_push_mills_notice(offender_slot, "event.Judgement", c_sid, w_msg, 0.94, false)
	_push_mills_notice(offender_slot, "event.BountyPosted", c_sid, w_msg, 0.90, false)
	if petitioner_slot != offender_slot:
		_push_mills_notice(petitioner_slot, "deed.Accuse", c_sid, w_msg, 0.88, true)
		_push_mills_notice(petitioner_slot, "event.Judgement", c_sid, w_msg, 0.86, false)

	var wrec := {
		"writ_id": writ_id,
		"tick": current_tick,
		"year": current_year,
		"violation_code": "water_rights_violation",
		"petitioner_slot": petitioner_slot,
		"offender_slot": offender_slot,
		"downstream_facility_id": downstream_facility_id,
		"upstream_facility_id": upstream_facility_id,
		"illegal_weir_mark_bp": illegal_mark_bp,
		"legal_watermark_bp": LEGAL_WEIR_MARK_BP,
		"forced_sluice_bp": 5000,
		"fine_cp": fine_cp,
		"trial_recorded": bool(trial_crime_res.get("ok", false)),
		"summary": w_msg,
	}
	water_writs.append(wrec)
	_record_incident(offender_slot, upstream_facility_id, "water_rights_violation", fine_cp, w_msg)
	_log_command(petitioner_slot, &"mills_file_water_writ", upstream_facility_id,
		"Water-Rights Writ fined slot %d %d cp (weir %d->5000 bp)" % [offender_slot, fine_cp, illegal_mark_bp])

	return {
		"ok": true,
		"writ_id": writ_id,
		"violation_code": "water_rights_violation",
		"offender_slot": offender_slot,
		"fine_cp": fine_cp,
		"forced_sluice_bp": 5000,
		"trial_recorded": bool(trial_crime_res.get("ok", false)),
		"trial_crime": trial_crime_res,
		"writ": wrec.duplicate(true),
	}


# ===================================================================== Internal Ownership, NoticeFeed & Logging Helpers

func _require_facility_owner(player_slot: int, facility_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not facilities.has(facility_id):
		return {"ok": false, "error": "unknown_facility"}
	var fac: Dictionary = facilities[facility_id]
	if int(fac["owner_slot"]) != player_slot:
		return {"ok": false, "error": "facility_not_owned", "owner_slot": int(fac["owner_slot"])}
	return {"ok": true}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_mills_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _record_incident(player_slot: int, facility_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"facility_id": facility_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, facility_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"facility_id": facility_id,
		"summary": summary,
	})


# ===================================================================== 9. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var fac_out: Dictionary = {}
	for fid: int in _sorted_int_keys(facilities):
		fac_out[RealmRng.to_hex64(fid)] = (facilities[fid] as Dictionary).duplicate(true)

	var prod_out: Dictionary = {}
	for pid: int in _sorted_int_keys(product_ledger):
		prod_out[RealmRng.to_hex64(pid)] = (product_ledger[pid] as Dictionary).duplicate(true)

	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_facility_seq": next_facility_seq,
		"next_charter_seq": next_charter_seq,
		"next_product_seq": next_product_seq,
		"next_writ_seq": next_writ_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_production_gross_cp": total_production_gross_cp,
		"total_multure_gross_cp": total_multure_gross_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"settlements": settlements.duplicate(true),
		"slots": sl_out,
		"facilities": fac_out,
		"product_ledger": prod_out,
		"water_writs": water_writs.duplicate(true),
		"incident_log": incident_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var new_facs: Dictionary = {}
	var fac_in: Variant = snap.get("facilities", {})
	if not (fac_in is Dictionary):
		return {"ok": false, "error": "corrupt_facilities_table"}
	for fk: String in _sorted_str_keys(fac_in as Dictionary):
		var fd_v: Variant = (fac_in as Dictionary)[fk]
		if not (fd_v is Dictionary):
			return {"ok": false, "error": "corrupt_facility_entry:%s" % fk}
		var fd: Dictionary = (fd_v as Dictionary).duplicate(true)
		var fid := int(fd.get("facility_id", 0))
		if RealmRng.to_hex64(fid) != fk:
			return {"ok": false, "error": "facility_id_key_mismatch:%s" % fk}
		new_facs[fid] = fd

	var new_prods: Dictionary = {}
	var prod_in: Variant = snap.get("product_ledger", {})
	if not (prod_in is Dictionary):
		return {"ok": false, "error": "corrupt_product_table"}
	for pk: String in _sorted_str_keys(prod_in as Dictionary):
		var pd_v: Variant = (prod_in as Dictionary)[pk]
		if not (pd_v is Dictionary):
			return {"ok": false, "error": "corrupt_product_entry:%s" % pk}
		var pd: Dictionary = (pd_v as Dictionary).duplicate(true)
		var pid := int(pd.get("product_id", 0))
		if RealmRng.to_hex64(pid) != pk:
			return {"ok": false, "error": "product_id_key_mismatch:%s" % pk}
		new_prods[pid] = pd

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_facility_seq = int(snap.get("next_facility_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_product_seq = int(snap.get("next_product_seq", 1))
	next_writ_seq = int(snap.get("next_writ_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_production_gross_cp = int(snap.get("total_production_gross_cp", 0))
	total_multure_gross_cp = int(snap.get("total_multure_gross_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	settlements.clear()
	for sv in (snap.get("settlements", []) as Array):
		if sv is Dictionary:
			settlements.append((sv as Dictionary).duplicate(true))

	slots = new_slots
	facilities = new_facs
	product_ledger = new_prods

	water_writs.clear()
	for wv in (snap.get("water_writs", []) as Array):
		if wv is Dictionary:
			water_writs.append((wv as Dictionary).duplicate(true))

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs HydropowerMillsSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot millwright purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "hydropower_mills_save") -> Dictionary:
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("hydropower_mills_v1"),
		"game_build": "realmgdx-hydropower-mills-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-hydropower-mills-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into HydropowerMillsSim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	var sim := HydropowerMillsSim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
