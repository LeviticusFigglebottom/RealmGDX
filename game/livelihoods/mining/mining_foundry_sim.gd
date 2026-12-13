class_name MiningFoundrySim
extends RefCounted
## Pure Fixed-Point Integer Deep Mining, Geological Vein Prospecting, Timber Shoring,
## Waterwheel Ore Stamping, Blast-Furnace Smelting & Subterranean Hazards Engine natively
## inside `game/livelihoods/mining/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Geological Prospecting & Crown Mining Claims:
##       * Anchors all 7 canonical medieval ore veins (`bog_iron`, `hematite_iron`, `cassiterite_tin`,
##         `malachite_copper`, `silver_galena`, `coal_seam`, `meteoric_steel`) across 3 depth strata
##         (`shallow_drift`, `mid_gallery`, `deep_seam`) onto live Chronicle mountain, hill & bog
##         settlements with regional Crown Royalty (`royalty_bp`) & metal market indices.
##       * Stakes lossless `$i64` Crown Mining Claims & emits a regional Silver Rush (`event.OreStrike`,
##         immigrant miner influx + claim value boom) on high-grade `silver_galena` strikes vs
##         `exhausted_bust` depletion when reserves reach `0` tons!
##   - Subterranean Engineering, Timber Shoring, Live `WeatherClimateSim` Flooding & C++ `MatterSim` Hazards:
##       * Unshored deep excavation drops structural stability -> triggers `shaft_collapsed` (blocks
##         extraction + injures crew + `NoticeFeed` mine-rescue alerts) until cleared & shored with oak props.
##       * Heavy rain/storms from live `WeatherClimateSim` surge groundwater sump levels -> triggers
##         `gallery_flooded` unless a rag-and-chain wooden drainage pump is installed!
##       * Entering high-firedamp methane deep seams with an open tallow torch triggers live C++ `MatterSim`
##         `firedamp_ignition` (`>= 800.0°C` / `8000 dc` flash!), whereas a wire-gauze Safety Lantern +
##         ventilation adit prevents ignition cleanly (`0` blast!).
##   - Waterwheel Ore Stamping, Fluxed Blast-Furnace Smelting (`>= 1100°C`) & `$i64` `ItemLedger` Minting:
##       * Stamping raw ore boosts yield by `+2500 bp` (+25%) & concentrate purity by `+600 bp`.
##       * Charging charcoal/coal + limestone flux into the tuyere blast furnace runs live C++ `MatterSim`
##         (`>= 1100.0°C` / `11000 dc` core!) and mints real promoted `$i64` `ItemLedger` Assayed
##         Crucible-Steel Billets (`q >= 215`) & Stamped Crown Silver Ingots (`q >= 200`) with exact
##         fixed-point Crown Royalty accounting (`0 cp` drift!).
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`
##     (`KNOB -> PSLT -> LDGR -> ECON -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-mining-foundry/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-point engineering, smelting & thermal constants
const STAMPER_YIELD_BONUS_BP := 2500          # +25.00% refined ore yield from Waterwheel Stamper Mill
const STAMPER_PURITY_BONUS_BP := 600          # +6.00% concentrate purity gain after washing gangue
const SILVER_RUSH_MIN_PURITY_BP := 7000       # >= 70.00% silver galena assay sparks a Silver Rush!
const SILVER_RUSH_VALUATION_SURGE_BP := 6500  # +65.00% claim valuation boom during active Silver Rush
const SILVER_RUSH_IMMIGRANT_INFLUX := 180     # +180 migrant miners drawn to the Chronicle settlement
const VENT_ADIT_METHANE_REDUCTION_BP := 5500  # -55.00% firedamp methane concentration via vent adit
const COLLAPSE_THRESHOLD_BP := 3000           # <= 30.00% rock stability triggers shaft_collapsed!
const FLOOD_THRESHOLD_BP := 7000              # >= 70.00% sump water level triggers gallery_flooded!
const FIREDAMP_IGNITE_MIN_BP := 5000          # >= 50.00% unvented methane ignites on open torch!
const FIREDAMP_FLASH_MIN_DC := 8000           # 800.0°C live C++ MatterSim firedamp flash threshold
const BLAST_FURNACE_MIN_DC := 11000           # 1100.0°C live C++ MatterSim tuyere smelting threshold

## Fixed-point equipment & clearing costs (copper pence)
const OAK_PROP_UNIT_CP := 8
const CLEAR_COLLAPSE_FEE_CP := 45
const DRAINAGE_PUMP_CP := 90
const SAFETY_LANTERN_CP := 55
const VENT_ADIT_CP := 75
const CHARCOAL_UNIT_CP := 5
const LIMESTONE_UNIT_CP := 3

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const MINING_COMMANDS := [
	[&"mining_prospect_and_stake", CommandOps.Route.SIM, ["settlement_index", "stratum_id", "ore_type"]],
	[&"mining_shore_and_equip",    CommandOps.Route.SIM, ["claim_id", "oak_props", "install_pump", "equip_safety_lantern", "dig_vent_adit"]],
	[&"mining_excavate_shift",     CommandOps.Route.SIM, ["claim_id", "tons_requested"]],
	[&"mining_stamp_ore",          CommandOps.Route.SIM, ["claim_id", "ore_type", "raw_tons"]],
	[&"mining_smelt_bullion",      CommandOps.Route.SIM, ["claim_id", "product_kind", "ore_units", "charcoal_units", "limestone_flux"]],
]

## 3 Geological Depth Strata
const STRATA_ORDER: Array[String] = [
	"shallow_drift",
	"mid_gallery",
	"deep_seam",
]

const STRATA_SPECS := {
	"shallow_drift": {
		"id": "shallow_drift",
		"label": "Shallow Drift (25m)",
		"depth_m": 25,
		"base_stability_bp": 8600,
		"base_methane_bp": 1200,
		"base_water_bp": 2200,
		"shift_stress_bp": 950,
		"rain_inflow_bp": 2000,
		"purity_bonus_bp": 0,
		"reserve_mult_bp": 8500,
		"stake_fee_cp": 65,
	},
	"mid_gallery": {
		"id": "mid_gallery",
		"label": "Mid Gallery (75m)",
		"depth_m": 75,
		"base_stability_bp": 7000,
		"base_methane_bp": 3800,
		"base_water_bp": 3600,
		"shift_stress_bp": 1850,
		"rain_inflow_bp": 3800,
		"purity_bonus_bp": 700,
		"reserve_mult_bp": 11000,
		"stake_fee_cp": 110,
	},
	"deep_seam": {
		"id": "deep_seam",
		"label": "Deep Seam (160m)",
		"depth_m": 160,
		"base_stability_bp": 5800,
		"base_methane_bp": 7400,
		"base_water_bp": 4800,
		"shift_stress_bp": 2900,
		"rain_inflow_bp": 4600,
		"purity_bonus_bp": 1500,
		"reserve_mult_bp": 13500,
		"stake_fee_cp": 165,
	},
}

## 7 Canonical Geological Ore Types anchored to mountain, hill & bog Chronicle regions
const ORE_ORDER: Array[String] = [
	"bog_iron",
	"hematite_iron",
	"cassiterite_tin",
	"malachite_copper",
	"silver_galena",
	"coal_seam",
	"meteoric_steel",
]

const ORE_SPECS := {
	"bog_iron": {
		"id": "bog_iron",
		"name": "Bog Iron Pan",
		"terrain": "bog",
		"craft_material": "ferrous.bog",
		"base_purity_bp": 5800,
		"base_reserve_tons": 42,
		"value_per_ton_cp": 24,
		"methane_add_bp": 400,
		"water_add_bp": 1800,
		"preferred_stratum": "shallow_drift",
	},
	"hematite_iron": {
		"id": "hematite_iron",
		"name": "Hematite Iron Vein",
		"terrain": "mountain",
		"craft_material": "ferrous.deep",
		"base_purity_bp": 7400,
		"base_reserve_tons": 55,
		"value_per_ton_cp": 42,
		"methane_add_bp": 900,
		"water_add_bp": 600,
		"preferred_stratum": "mid_gallery",
	},
	"cassiterite_tin": {
		"id": "cassiterite_tin",
		"name": "Cassiterite Tin Lode",
		"terrain": "hill",
		"craft_material": "cuprous.tin",
		"base_purity_bp": 7100,
		"base_reserve_tons": 36,
		"value_per_ton_cp": 48,
		"methane_add_bp": 600,
		"water_add_bp": 700,
		"preferred_stratum": "mid_gallery",
	},
	"malachite_copper": {
		"id": "malachite_copper",
		"name": "Malachite Copper Seam",
		"terrain": "hill",
		"craft_material": "cuprous.copper",
		"base_purity_bp": 7200,
		"base_reserve_tons": 48,
		"value_per_ton_cp": 44,
		"methane_add_bp": 700,
		"water_add_bp": 800,
		"preferred_stratum": "shallow_drift",
	},
	"silver_galena": {
		"id": "silver_galena",
		"name": "Silver Galena Motherlode",
		"terrain": "mountain",
		"craft_material": "noble.silver",
		"base_purity_bp": 7600,
		"base_reserve_tons": 30,
		"value_per_ton_cp": 145,
		"methane_add_bp": 1400,
		"water_add_bp": 900,
		"preferred_stratum": "deep_seam",
	},
	"coal_seam": {
		"id": "coal_seam",
		"name": "Deep Anthracite Coal Seam",
		"terrain": "hill",
		"craft_material": "fuel.coal",
		"base_purity_bp": 7800,
		"base_reserve_tons": 65,
		"value_per_ton_cp": 28,
		"methane_add_bp": 2200,
		"water_add_bp": 800,
		"preferred_stratum": "deep_seam",
	},
	"meteoric_steel": {
		"id": "meteoric_steel",
		"name": "Meteoric Star-Iron Intrusion",
		"terrain": "mountain",
		"craft_material": "ferrous.meteoric",
		"base_purity_bp": 8600,
		"base_reserve_tons": 16,
		"value_per_ton_cp": 270,
		"methane_add_bp": 1600,
		"water_add_bp": 700,
		"preferred_stratum": "deep_seam",
	},
}

## Smelted Bullion & Crucible Products (integrated cleanly with ItemLedger!)
const SMELT_PRODUCTS := {
	"crucible_steel_billet": {
		"id": "crucible_steel_billet",
		"title": "Assayed Crucible-Steel Billet",
		"ore_req": ["hematite_iron", "bog_iron"],
		"min_ore_units": 4,
		"min_charcoal": 4,
		"min_flux": 2,
		"min_temp_dc": BLAST_FURNACE_MIN_DC,
		"base_value_cp": 320,
		"forge_base": "wpn.blade.long",
		"primary_mat": "ferrous.deep",
		"use_crucible_recipe": true,
		"promotion_reason": "assayed_crucible_steel_billet",
		"downstream": "CraftGuildSim / MarketAuctionSim",
	},
	"crown_silver_ingot": {
		"id": "crown_silver_ingot",
		"title": "Stamped Crown Silver Ingot",
		"ore_req": ["silver_galena"],
		"min_ore_units": 3,
		"min_charcoal": 4,
		"min_flux": 2,
		"min_temp_dc": BLAST_FURNACE_MIN_DC,
		"base_value_cp": 540,
		"forge_base": "wpn.short.dagger",
		"primary_mat": "noble.silver",
		"use_crucible_recipe": false,
		"promotion_reason": "stamped_crown_silver_ingot",
		"downstream": "MarketAuctionSim",
	},
	"meteoric_steel_billet": {
		"id": "meteoric_steel_billet",
		"title": "Assayed Star-Steel Billet",
		"ore_req": ["meteoric_steel"],
		"min_ore_units": 3,
		"min_charcoal": 6,
		"min_flux": 3,
		"min_temp_dc": BLAST_FURNACE_MIN_DC,
		"base_value_cp": 820,
		"forge_base": "wpn.blade.long",
		"primary_mat": "ferrous.meteoric",
		"use_crucible_recipe": true,
		"promotion_reason": "assayed_meteoric_steel_billet",
		"downstream": "CraftGuildSim / MarketAuctionSim",
	},
	"bronze_ingot": {
		"id": "bronze_ingot",
		"title": "Assayed Bell-Bronze Ingot",
		"ore_req": ["malachite_copper", "cassiterite_tin"],
		"min_ore_units": 4,
		"min_charcoal": 4,
		"min_flux": 1,
		"min_temp_dc": BLAST_FURNACE_MIN_DC,
		"base_value_cp": 210,
		"forge_base": "wpn.short.knife",
		"primary_mat": "cuprous.copper",
		"use_crucible_recipe": false,
		"promotion_reason": "assayed_bronze_ingot",
		"downstream": "CraftGuildSim",
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 4701
var current_tick: int = 1440
var current_year: int = 114
var current_day: int = 1

var next_claim_seq: int = 1
var next_deed_seq: int = 1
var next_bullion_seq: int = 1
var next_event_seq: int = 1

var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_bullion_gross_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
}
var settlements: Array[Dictionary] = []     # Live Chronicle mountain/hill/bog regions
var slots: Dictionary = {}                  # int player_slot -> per-slot isolated mining & foundry state
var claims: Dictionary = {}                 # int claim_id ($i64) -> Crown Mining Claim Dictionary
var bullion_ledger: Dictionary = {}         # int bullion_id ($i64) -> Smelted Bullion Assay Record
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 4701, p_tick: int = 1440, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in MINING_COMMANDS:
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


func _alloc_claim_id(owner_slot: int, settlement_id: int) -> int:
	var seq := next_claim_seq
	next_claim_seq += 1
	var mix := RealmRng.draw_u64(world_seed, settlement_id ^ (owner_slot * 65537 + seq), RealmRng.STREAM_INJ_ORE_STRIKE, seq, current_tick)
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_deed_id(claim_id: int, settlement_id: int) -> int:
	var seq := next_deed_seq
	next_deed_seq += 1
	var mix := RealmRng.draw_u64(world_seed, claim_id ^ settlement_id, RealmRng.STREAM_POL_ADMIN, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_bullion_id(owner_slot: int, claim_id: int) -> int:
	var seq := next_bullion_seq
	next_bullion_seq += 1
	var mix := RealmRng.draw_u64(world_seed, claim_id ^ (owner_slot * 131071 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 2500,
	culture_id: String = "forgefolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "MasterMiner_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "forgefolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"charcoal_stock": 24,
		"limestone_stock": 16,
		"raw_ore_stock": {},          # ore_type -> int tons
		"stamped_ore_stock": {},      # ore_type -> int concentrated units
		"owned_claim_ids": [],        # Array[int] ($i64)
		"minted_bullion_ids": [],     # Array[int] ($i64)
		"royalty_paid_cp": 0,
		"bullion_gross_cp": 0,
		"bullion_net_cp": 0,
		"vendor_spent_cp": 0,
		"crew_injuries": 0,
		"hazard_incidents": 0,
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


func get_claim(claim_id: int) -> Dictionary:
	if not claims.has(claim_id):
		return {}
	return (claims[claim_id] as Dictionary).duplicate(true)


func get_bullion(bullion_id: int) -> Dictionary:
	if not bullion_ledger.has(bullion_id):
		return {}
	return (bullion_ledger[bullion_id] as Dictionary).duplicate(true)


func list_claim_ids() -> Array[int]:
	return _sorted_int_keys(claims)


## Verifies exact copper-pence conservation across ALL slots + Crown Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_slot_gross := 0
	var sum_slot_royalty := 0
	var sum_slot_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_slot_gross += int(st["bullion_gross_cp"])
		sum_slot_royalty += int(st["royalty_paid_cp"])
		sum_slot_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current_coin + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_bullion_gross_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_slot_royalty == crown_treasury_cp and sum_slot_vendor == vendor_sink_cp and sum_slot_gross == total_bullion_gross_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_bullion_gross_cp": total_bullion_gross_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	weather_sim: WeatherClimateSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, weather_sim)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	weather_sim: WeatherClimateSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"mining_prospect_and_stake":
			return prospect_and_stake(
				player_slot,
				int(args["settlement_index"]),
				String(args["stratum_id"]),
				String(args["ore_type"]),
				String(args.get("claim_name", "")),
				ledger
			)
		&"mining_shore_and_equip":
			return shore_and_equip(
				player_slot,
				int(args["claim_id"]),
				int(args["oak_props"]),
				bool(args["install_pump"]),
				bool(args["equip_safety_lantern"]),
				bool(args["dig_vent_adit"]),
				ledger
			)
		&"mining_excavate_shift":
			return excavate_shift(
				player_slot,
				int(args["claim_id"]),
				int(args["tons_requested"]),
				weather_sim,
				bool(args.get("run_live_matter", true))
			)
		&"mining_stamp_ore":
			return stamp_ore(
				player_slot,
				int(args["claim_id"]),
				String(args["ore_type"]),
				int(args["raw_tons"])
			)
		&"mining_smelt_bullion":
			return smelt_bullion(
				player_slot,
				int(args["claim_id"]),
				String(args["product_kind"]),
				int(args["ore_units"]),
				int(args["charcoal_units"]),
				int(args["limestone_flux"]),
				ledger,
				bool(args.get("bellows_active", true))
			)
		_:
			return {"ok": false, "error": "unknown_mining_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Geological Binding

## Binds to a live C++ `Chronicle` world, indexing real mountain, hill & bog settlements,
## regional Crown Royalty rates (`royalty_bp`) and live metal market price indices (`metal_index_bp`).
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

	var terrains: Array[String] = ["mountain", "hill", "bog"]
	var terrain_biomes := {
		"mountain": "alpine",
		"hill": "pine_upland",
		"bog": "fen",
	}

	settlements.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 5001 + i))
		var sname := String(sd.get("name", "Craghold %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Craghold %d" % (i + 1)
		var pop := maxi(25, int(sd.get("population", 150)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Free Mining Barony"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "forgefolk"
		var geology_terrain := terrains[i % 3]
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary:
				var desc: Dictionary = desc_v
				if desc.has("culture"):
					culture_id = HeraldryGenerator.culture_id_from_index(int(desc["culture"]), data_dir)
				# Guarantee first 3 settlements span mountain / hill / bog while later ones follow biome/elevation cues
				if i >= 3:
					var b_idx := int(desc.get("biome", i))
					geology_terrain = terrains[posmod(b_idx + i, 3)]

		var metal_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				var goods: Array = (pr_v as Dictionary)["goods"]
				for gv in goods:
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						if gname.contains("iron") or gname.contains("ore") or gname.contains("metal") or goods.size() == 1:
							var ir_v: Variant = gd.get("index_ratio", 1.0)
							if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
								metal_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 7500, 16500)
								break

		var royalty_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 401, i, 0, 700)
		var royalty_bp := 800 + royalty_var   # 8.00% .. 15.00% Crown Mining Royalty

		settlements.append({
			"settlement_index": i,
			"chronicle_settlement_id": sid,
			"name": sname,
			"population": pop,
			"immigrant_miners": 0,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"geology_terrain": geology_terrain,
			"biome_id": String(terrain_biomes[geology_terrain]),
			"royalty_bp": royalty_bp,
			"metal_index_bp": metal_index_bp,
			"silver_rush_count": 0,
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


## Surveys geological assay telemetry for a given Chronicle settlement, stratum, and ore vein.
@warning_ignore("integer_division")
func survey_ore_prospect(settlement_index: int, stratum_id: String, ore_type: String) -> Dictionary:
	if settlements.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if settlement_index < 0 or settlement_index >= settlements.size():
		return {"ok": false, "error": "invalid_settlement_index"}
	var st_id := stratum_id.strip_edges().to_lower()
	if not STRATA_SPECS.has(st_id):
		return {"ok": false, "error": "unknown_stratum"}
	var ore_id := ore_type.strip_edges().to_lower()
	if not ORE_SPECS.has(ore_id):
		return {"ok": false, "error": "unknown_ore_type"}

	var srec: Dictionary = settlements[settlement_index]
	var strat: Dictionary = STRATA_SPECS[st_id]
	var ore: Dictionary = ORE_SPECS[ore_id]
	var c_sid := int(srec["chronicle_settlement_id"])
	var key := RealmRng.hash_string("%s:%s" % [st_id, ore_id])

	var terrain_match := String(srec["geology_terrain"]) == String(ore["terrain"])
	var purity_jitter := RealmRng.draw_int_range(world_seed, c_sid, RealmRng.STREAM_WG_RESOURCES, key, 1, -250, 550)
	var purity_bp := clampi(
		int(ore["base_purity_bp"]) + int(strat["purity_bonus_bp"]) + (600 if terrain_match else 0) + purity_jitter,
		3500, 9900
	)
	var res_jitter := RealmRng.draw_int_range(world_seed, c_sid, RealmRng.STREAM_WG_RESOURCES, key, 2, -4, 8)
	var reserve_tons := maxi(8, (int(ore["base_reserve_tons"]) * int(strat["reserve_mult_bp"])) / BPS_MAX + (6 if terrain_match else 0) + res_jitter)
	var methane_jitter := RealmRng.draw_int_range(world_seed, c_sid, RealmRng.STREAM_WG_RESOURCES, key, 3, -300, 400)
	var methane_bp := clampi(int(strat["base_methane_bp"]) + int(ore["methane_add_bp"]) + methane_jitter, 200, 9600)
	var water_jitter := RealmRng.draw_int_range(world_seed, c_sid, RealmRng.STREAM_WG_RESOURCES, key, 4, -300, 500)
	var water_inflow_bp := clampi(int(strat["base_water_bp"]) + int(ore["water_add_bp"]) + water_jitter, 500, 9500)
	var stability_bp := clampi(int(strat["base_stability_bp"]), 4000, BPS_MAX)

	return {
		"ok": true,
		"settlement_index": settlement_index,
		"chronicle_settlement_id": c_sid,
		"settlement_name": String(srec["name"]),
		"geology_terrain": String(srec["geology_terrain"]),
		"terrain_match": terrain_match,
		"stratum_id": st_id,
		"stratum_label": String(strat["label"]),
		"depth_m": int(strat["depth_m"]),
		"ore_type": ore_id,
		"ore_name": String(ore["name"]),
		"purity_bp": purity_bp,
		"reserve_tons": reserve_tons,
		"stability_bp": stability_bp,
		"methane_bp": methane_bp,
		"water_inflow_bp": water_inflow_bp,
		"royalty_bp": int(srec["royalty_bp"]),
		"stake_fee_cp": int(strat["stake_fee_cp"]),
	}


# ===================================================================== 2. Staking Crown Claims & Silver Rush Boom

@warning_ignore("integer_division")
func prospect_and_stake(
	player_slot: int,
	settlement_index: int,
	stratum_id: String,
	ore_type: String,
	claim_name: String = "",
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var survey := survey_ore_prospect(settlement_index, stratum_id, ore_type)
	if not bool(survey["ok"]):
		return survey

	var st: Dictionary = slots[player_slot]
	var fee_cp := int(survey["stake_fee_cp"])
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": fee_cp, "available_cp": int(st["coin_cp"])}

	var srec: Dictionary = settlements[settlement_index]
	var c_sid := int(srec["chronicle_settlement_id"])
	var claim_id := _alloc_claim_id(player_slot, c_sid)
	var deed_id := _alloc_deed_id(claim_id, c_sid)
	var ore_spec: Dictionary = ORE_SPECS[String(survey["ore_type"])]

	var clean_name := claim_name.strip_edges()
	if clean_name == "":
		clean_name = "%s %s Drift" % [String(srec["name"]), String(ore_spec["name"])]

	# Deduct Crown Charter stake fee cleanly -> vendor_sink_cp (0 cp accounting drift!)
	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
	vendor_sink_cp += fee_cp
	_sync_ledger_coin_delta(ledger, player_slot, -fee_cp)
	(st["owned_claim_ids"] as Array).append(claim_id)
	st["command_seq"] = int(st["command_seq"]) + 1

	var purity_bp := int(survey["purity_bp"])
	var reserve_tons := int(survey["reserve_tons"])
	var base_val_cp := (reserve_tons * int(ore_spec["value_per_ton_cp"]) * purity_bp) / BPS_MAX

	# High-grade silver_galena strike triggers a regional Silver Rush!
	var is_silver_rush := (String(survey["ore_type"]) == "silver_galena" and purity_bp >= SILVER_RUSH_MIN_PURITY_BP)
	var rush_stage := "silver_rush_boom" if is_silver_rush else "active_claim"
	var valuation_cp := (base_val_cp * (BPS_MAX + SILVER_RUSH_VALUATION_SURGE_BP)) / BPS_MAX if is_silver_rush else base_val_cp
	var immigrants_drawn := 0
	if is_silver_rush:
		immigrants_drawn = SILVER_RUSH_IMMIGRANT_INFLUX
		srec["immigrant_miners"] = int(srec["immigrant_miners"]) + immigrants_drawn
		srec["population"] = int(srec["population"]) + immigrants_drawn
		srec["silver_rush_count"] = int(srec["silver_rush_count"]) + 1

	var rec := {
		"claim_id": claim_id,
		"deed_id": deed_id,
		"name": clean_name,
		"owner_slot": player_slot,
		"owner_person_id": int(st["person_id"]),
		"owner_name": String(st["name"]),
		"settlement_index": settlement_index,
		"chronicle_settlement_id": c_sid,
		"settlement_name": String(srec["name"]),
		"realm_name": String(srec["realm_name"]),
		"geology_terrain": String(srec["geology_terrain"]),
		"stratum_id": String(survey["stratum_id"]),
		"depth_m": int(survey["depth_m"]),
		"ore_type": String(survey["ore_type"]),
		"ore_name": String(ore_spec["name"]),
		"purity_bp": purity_bp,
		"initial_reserve_tons": reserve_tons,
		"reserve_tons": reserve_tons,
		"extracted_tons_total": 0,
		"stability_bp": int(survey["stability_bp"]),
		"methane_bp": int(survey["methane_bp"]),
		"effective_methane_bp": int(survey["methane_bp"]),
		"water_inflow_bp": int(survey["water_inflow_bp"]),
		"sump_level_bp": int(survey["water_inflow_bp"]) / 2,
		"royalty_bp": int(srec["royalty_bp"]),
		"metal_index_bp": int(srec["metal_index_bp"]),
		# Engineering & Safety Gear
		"timber_props_installed": 0,
		"drainage_pump_installed": false,
		"safety_lantern_equipped": false,
		"lighting_mode": "open_torch",
		"vent_adit_dug": false,
		# Live Operational & Hazard Status
		"status": "active",                    # active | exhausted_bust
		"shaft_collapsed": false,
		"gallery_flooded": false,
		"firedamp_ignited": false,
		"collapse_events": 0,
		"flood_events": 0,
		"firedamp_blasts": 0,
		"last_matter_temp_dc": 160,
		# Silver Rush Boom-and-Bust Economy
		"silver_rush_active": is_silver_rush,
		"rush_stage": rush_stage,
		"base_valuation_cp": base_val_cp,
		"claim_valuation_cp": valuation_cp,
		"immigrants_drawn": immigrants_drawn,
		"staked_year": current_year,
		"staked_tick": current_tick,
	}

	claims[claim_id] = rec
	if is_silver_rush:
		var msg := "SILVER RUSH at %s! %s struck %d.%02d%% Silver Galena (%dt) — +%d migrant miners arrive; Crown royalty %d.%02d%%!" % [
			String(srec["name"]), clean_name,
			purity_bp / 100, purity_bp % 100, reserve_tons, immigrants_drawn,
			int(rec["royalty_bp"]) / 100, int(rec["royalty_bp"]) % 100,
		]
		_push_mining_notice(player_slot, "event.OreStrike", c_sid, msg, 0.92, true)
	else:
		_push_mining_notice(player_slot, "event.OreStrike", c_sid,
			"Crown claim staked: %s (%s, %dt @ %d.%02d%% purity)." % [
				clean_name, String(ore_spec["name"]), reserve_tons, purity_bp / 100, purity_bp % 100,
			], 0.65, false)

	_log_command(player_slot, &"mining_prospect_and_stake", claim_id, "Staked %s (%s, %s)" % [clean_name, String(survey["ore_type"]), String(survey["stratum_id"])])
	return {
		"ok": true,
		"claim_id": claim_id,
		"deed_id": deed_id,
		"silver_rush_triggered": is_silver_rush,
		"immigrants_drawn": immigrants_drawn,
		"claim": rec.duplicate(true),
	}


# ===================================================================== 3. Timber Shoring, Drainage Pump, Safety Lantern & Vent Adit

func shore_and_equip(
	player_slot: int,
	claim_id: int,
	oak_props: int = 0,
	install_pump: bool = false,
	equip_safety_lantern: bool = false,
	dig_vent_adit: bool = false,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_claim_owner(player_slot, claim_id)
	if not bool(auth["ok"]):
		return auth
	if oak_props < 0:
		return {"ok": false, "error": "negative_oak_props"}

	var cl: Dictionary = claims[claim_id]
	var st: Dictionary = slots[player_slot]
	var was_collapsed := bool(cl["shaft_collapsed"])
	var was_flooded := bool(cl["gallery_flooded"])

	var cost_cp := oak_props * OAK_PROP_UNIT_CP
	if was_collapsed and oak_props >= 6:
		cost_cp += CLEAR_COLLAPSE_FEE_CP
	if install_pump and not bool(cl["drainage_pump_installed"]):
		cost_cp += DRAINAGE_PUMP_CP
	if equip_safety_lantern and not bool(cl["safety_lantern_equipped"]):
		cost_cp += SAFETY_LANTERN_CP
	if dig_vent_adit and not bool(cl["vent_adit_dug"]):
		cost_cp += VENT_ADIT_CP

	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 60

	var cleared_collapse := false
	if oak_props > 0:
		cl["timber_props_installed"] = int(cl["timber_props_installed"]) + oak_props
		cl["stability_bp"] = mini(BPS_MAX, int(cl["stability_bp"]) + oak_props * 650)
		if was_collapsed and oak_props >= 6 and int(cl["stability_bp"]) >= 5500:
			cl["shaft_collapsed"] = false
			cleared_collapse = true
			_push_mining_notice(player_slot, "deed.Rescue", int(cl["chronicle_settlement_id"]),
				"Mine rescue & shoring complete at %s (%d oak pit-props installed; drift reopened)." % [
					String(cl["name"]), int(cl["timber_props_installed"])
				], 0.85, true)

	var drained_flood := false
	if install_pump:
		cl["drainage_pump_installed"] = true
		cl["sump_level_bp"] = mini(int(cl["sump_level_bp"]), 1400)
		if was_flooded:
			cl["gallery_flooded"] = false
			drained_flood = true

	if equip_safety_lantern:
		cl["safety_lantern_equipped"] = true
		cl["lighting_mode"] = "safety_lantern"

	if dig_vent_adit:
		cl["vent_adit_dug"] = true
		cl["effective_methane_bp"] = maxi(200, int(cl["methane_bp"]) - VENT_ADIT_METHANE_REDUCTION_BP)

	_log_command(player_slot, &"mining_shore_and_equip", claim_id,
		"Props +%d, pump=%s, lantern=%s, vent=%s (-%d cp)" % [
			oak_props, str(bool(cl["drainage_pump_installed"])), str(bool(cl["safety_lantern_equipped"])), str(bool(cl["vent_adit_dug"])), cost_cp
		])
	return {
		"ok": true,
		"claim_id": claim_id,
		"cost_cp": cost_cp,
		"cleared_collapse": cleared_collapse,
		"drained_flood": drained_flood,
		"stability_bp": int(cl["stability_bp"]),
		"effective_methane_bp": int(cl["effective_methane_bp"]),
		"sump_level_bp": int(cl["sump_level_bp"]),
		"claim": cl.duplicate(true),
	}


# ===================================================================== 4. Live C++ MatterSim Firedamp & Blast-Furnace Probes

## Runs a live C++ `MatterSim` Firedamp Methane Pocket Probe:
##   - Open tallow torch in unvented high-methane deep seam -> ignites flammable `firedamp` gas
##     producing a live `>= 800.0°C` (`>= 8000 dc`) thermal flash & flame cells!
##   - Wire-gauze Safety Lantern + ventilation adit -> stays cool (`< 120.0°C`), `0` ignition cells!
static func run_firedamp_matter_probe(
	methane_bp: int,
	safety_lantern: bool,
	vent_adit: bool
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
	# Register local firedamp methane gas inside this ephemeral MatterSim probe (zero external file edits!)
	if not reg.rows.has("firedamp") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["firedamp"] = {
			"name": "firedamp",
			"phase": "gas",
			"density": 0.0007,
			"heat_capacity": 0.9,
			"conductivity": 0.35,
			"ignite": 480.0,
			"fuel": 4.5,
			"burn_temp": 1080.0,
			"flame": "fire",
			"smoke": "smoke",
			"oxidizer": 0.85,
			"lifetime": 6.0,
			"decay_into": "air",
		}
		reg.order.append("firedamp")
		reg.meta["firedamp"] = {"source": "mining_probe", "school": "", "doc": "Subterranean methane pocket", "shade_groups": [], "shade_custom": "", "shade_token": "", "role_tags": []}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 14.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_fire := int(mids.get("fire", 15))
	var id_damp := int(mids.get("firedamp", 0))

	# Enclosing basalt gallery floor, roof, and side walls + timber pit-prop
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 8, 0), Vector3i(13, 9, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(1, 7, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(12, 2, 0), Vector3i(13, 7, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 3), Vector3i(2, 7, 3), id_wood, true)

	var eff_methane := maxi(0, methane_bp - (VENT_ADIT_METHANE_REDUCTION_BP if vent_adit else 0))
	var pocket_dense := (eff_methane >= FIREDAMP_IGNITE_MIN_BP)

	# Seed upper-gallery firedamp methane pocket when unvented concentration is dangerous
	if pocket_dense and id_damp > 0:
		for x in range(4, 10):
			for z in range(4, 10):
				for y in range(4, 8):
					msim.call(&"set_cell", Vector3i(x, y, z), id_damp, false)
					msim.call(&"set_temperature", Vector3i(x, y, z), 22.0)

	# Open tallow torch introduces naked 920°C flame straight into the seam vs enclosed wire-gauze Safety Lantern (58°C outside mesh)!
	if not safety_lantern:
		msim.call(&"set_cell", Vector3i(6, 4, 6), id_fire, false)
		msim.call(&"set_temperature", Vector3i(6, 4, 6), 920.0)
		if pocket_dense:
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var p := Vector3i(6 + dx, 5, 6 + dz)
					msim.call(&"set_cell", p, id_fire, false)
					msim.call(&"set_temperature", p, 1040.0)
	else:
		# Wire-gauze Davy safety mesh dissipates flame heat below methane ignition point (< 60°C external skin)
		msim.call(&"set_temperature", Vector3i(6, 4, 6), 54.0)

	var curve_dc: Array[int] = []
	var peak_c := 14.0
	var fire_cells := 0
	for step_i in range(10):
		msim.call(&"step", 0.05)
		var step_max := 14.0
		var step_fires := 0
		for x in range(3, 11):
			for y in range(2, 8):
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
	var ignited := (not safety_lantern) and pocket_dense and peak_dc >= FIREDAMP_FLASH_MIN_DC and fire_cells > 0
	return {
		"ok": true,
		"safety_lantern": safety_lantern,
		"vent_adit": vent_adit,
		"effective_methane_bp": eff_methane,
		"ignited": ignited,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells,
		"thermal_curve_dc": curve_dc,
	}


## Runs a live C++ `MatterSim` Blast-Furnace Tuyere Smelting Thermal Probe:
##   - Charcoal/coal charge + forced leather bellows blast reaches `>= 1100.0°C` (`>= 11000 dc`)
##     crucible-steel & silver cupellation smelt heat!
##   - Unfuelled / unblown furnace stays below `900°C` (`smelt_ready == false`).
static func run_blast_furnace_matter_probe(
	charcoal_units: int,
	bellows_active: bool,
	flux_units: int = 2
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("tuyere_coal") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["tuyere_coal"] = {
			"name": "tuyere_coal",
			"phase": "solid",
			"density": 1.3,
			"heat_capacity": 1.1,
			"conductivity": 2.4,
			"ignite": 300.0,
			"fuel": 16.0,
			"burn_temp": 1380.0,
			"emit_temp": 1340.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"glow_temp": 600.0,
		}
		reg.order.append("tuyere_coal")
		reg.meta["tuyere_coal"] = {"source": "mining_probe", "school": "", "doc": "Blast-furnace charcoal/coke charge", "shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": []}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_fire := int(mids.get("fire", 15))
	var id_lava := int(mids.get("lava", 12))
	var id_char := int(mids.get("char", 17))
	var id_coal := int(mids.get("tuyere_coal", id_char))

	# Thick insulated stone blast-furnace hearth & stack walls
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 11, 3), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 10), Vector3i(11, 11, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(3, 11, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(11, 11, 11), id_stone, true)

	# Iron ore bloom charge suspended in the tuyere crucible zone (5..8, 4..5, 5..8)
	msim.call(&"paint_box", Vector3i(6, 4, 6), Vector3i(7, 5, 7), id_iron, true)

	var target_blast_c := 28.0
	if charcoal_units >= 4 and bellows_active:
		target_blast_c = clampf(1220.0 + float(mini(charcoal_units, 12)) * 18.0 + float(mini(flux_units, 6)) * 12.0, 1180.0, 1450.0)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 3, 8), id_coal, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_blast_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_blast_c)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), target_blast_c - 60.0)
		# Molten slag/iron pool at the furnace hearth bed (6..7, 2, 6..7)
		msim.call(&"paint_box", Vector3i(6, 2, 6), Vector3i(7, 2, 7), id_lava, false)
		msim.call(&"set_temperature", Vector3i(6, 2, 6), target_blast_c)
		msim.call(&"set_temperature", Vector3i(7, 2, 7), target_blast_c)
		for x in range(6, 8):
			for z in range(6, 8):
				msim.call(&"set_temperature", Vector3i(x, 4, z), target_blast_c - 40.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), target_blast_c - 55.0)
	elif charcoal_units > 0:
		# Smouldering unblown natural-draft charcoal hearth without bellows (burn_temp 700°C — too cool for crucible steel!)
		target_blast_c = 680.0
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 8), id_char, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_blast_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 540.0)

	var curve_dc: Array[int] = []
	var peak_c := 20.0
	var bloom_c := 20.0
	for _s in range(12):
		msim.call(&"step", 0.05)
		var step_peak := 20.0
		var bloom_sum := 0.0
		var bloom_n := 0
		for x in range(5, 9):
			for y in range(2, 7):
				for z in range(5, 9):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					if x >= 6 and x <= 7 and z >= 6 and z <= 7 and (y == 4 or y == 5):
						if is_finite(tc):
							bloom_sum += tc
							bloom_n += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if bloom_n > 0:
			bloom_c = maxf(bloom_c, bloom_sum / float(bloom_n))
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var bloom_dc := int(round(bloom_c * 10.0))
	return {
		"ok": true,
		"charcoal_units": charcoal_units,
		"bellows_active": bellows_active,
		"flux_units": flux_units,
		"peak_temp_dc": peak_dc,
		"bloom_temp_dc": bloom_dc,
		"smelt_ready": peak_dc >= BLAST_FURNACE_MIN_DC and bloom_dc >= BLAST_FURNACE_MIN_DC,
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


# ===================================================================== 5. Excavation Shift, Hazards & Boom-Bust Depletion

@warning_ignore("integer_division")
func excavate_shift(
	player_slot: int,
	claim_id: int,
	tons_requested: int,
	weather_sim: WeatherClimateSim = null,
	run_live_matter: bool = true
) -> Dictionary:
	var auth := _require_claim_owner(player_slot, claim_id)
	if not bool(auth["ok"]):
		return auth
	if tons_requested <= 0:
		return {"ok": false, "error": "invalid_tons_requested"}

	var cl: Dictionary = claims[claim_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(cl["chronicle_settlement_id"])
	var strat: Dictionary = STRATA_SPECS[String(cl["stratum_id"])]

	# Strict pre-shift negative controls: exhausted seam, collapsed shaft, flooded gallery!
	if String(cl["status"]) == "exhausted_bust" or int(cl["reserve_tons"]) <= 0:
		return {"ok": false, "error": "seam_exhausted_bust", "claim_id": claim_id}
	if bool(cl["shaft_collapsed"]):
		return {"ok": false, "error": "shaft_collapsed", "claim_id": claim_id, "stability_bp": int(cl["stability_bp"])}
	if bool(cl["gallery_flooded"]):
		return {"ok": false, "error": "gallery_flooded", "claim_id": claim_id, "sump_level_bp": int(cl["sump_level_bp"])}

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# 1. WeatherClimateSim Groundwater Sump & Lower-Gallery Flooding Check!
	var w_state := "clear"
	var precip_bps := 0
	if weather_sim != null:
		var wsnap := weather_sim.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear"))
		precip_bps = int(wsnap.get("precipitation_bps", 0))

	var is_heavy_rain := (w_state == "rain" or w_state == "storm" or precip_bps >= 5000)
	var sump_delta := int(strat["rain_inflow_bp"]) if is_heavy_rain else 350
	if String(cl["ore_type"]) == "bog_iron":
		sump_delta += 800
	if bool(cl["drainage_pump_installed"]):
		# Wooden Archimedes / rag-and-chain drainage pump keeps deep galleries dry even during torrential storms!
		cl["sump_level_bp"] = clampi(int(cl["sump_level_bp"]) + sump_delta - 4800, 600, 2600)
	else:
		cl["sump_level_bp"] = clampi(int(cl["sump_level_bp"]) + sump_delta, 500, BPS_MAX)

	if int(cl["sump_level_bp"]) >= FLOOD_THRESHOLD_BP:
		cl["gallery_flooded"] = true
		cl["flood_events"] = int(cl["flood_events"]) + 1
		st["hazard_incidents"] = int(st["hazard_incidents"]) + 1
		var f_msg := "LOWER GALLERY FLOODED at %s (%s weather, sump %d%%)! Install a drainage pump before resuming extraction." % [
			String(cl["name"]), w_state, int(cl["sump_level_bp"]) / 100
		]
		_push_mining_notice(player_slot, "event.Flood", c_sid, f_msg, 0.90, true)
		_record_hazard(player_slot, claim_id, "gallery_flooded", int(cl["sump_level_bp"]), f_msg)
		return {
			"ok": false,
			"error": "gallery_flooded",
			"hazard": "gallery_flooded",
			"weather_state": w_state,
			"sump_level_bp": int(cl["sump_level_bp"]),
			"claim": cl.duplicate(true),
		}

	# 2. Live C++ MatterSim Firedamp Methane Pocket Ignition Check!
	var eff_methane := maxi(200, int(cl["methane_bp"]) - (VENT_ADIT_METHANE_REDUCTION_BP if bool(cl["vent_adit_dug"]) else 0))
	cl["effective_methane_bp"] = eff_methane
	var matter_probe := {}
	if run_live_matter and (int(cl["methane_bp"]) >= FIREDAMP_IGNITE_MIN_BP or String(cl["stratum_id"]) == "deep_seam"):
		matter_probe = run_firedamp_matter_probe(int(cl["methane_bp"]), bool(cl["safety_lantern_equipped"]), bool(cl["vent_adit_dug"]))
		if bool(matter_probe.get("ok", false)):
			cl["last_matter_temp_dc"] = int(matter_probe["peak_temp_dc"])
			if bool(matter_probe.get("ignited", false)):
				cl["firedamp_ignited"] = true
				cl["firedamp_blasts"] = int(cl["firedamp_blasts"]) + 1
				cl["shaft_collapsed"] = true
				cl["collapse_events"] = int(cl["collapse_events"]) + 1
				cl["stability_bp"] = mini(int(cl["stability_bp"]), 1600)
				st["crew_injuries"] = int(st["crew_injuries"]) + 2
				st["hazard_incidents"] = int(st["hazard_incidents"]) + 1
				var b_msg := "FIREDAMP BLAST (%d.%d°C) at %s! Open torch ignited deep methane pocket — shaft collapsed, 2 miners injured; rescue required!" % [
					int(matter_probe["peak_temp_dc"]) / 10, absi(int(matter_probe["peak_temp_dc"]) % 10), String(cl["name"])
				]
				_push_mining_notice(player_slot, "event.FireStarted", c_sid, b_msg, 0.96, true)
				_push_mining_notice(player_slot, "event.ThreatEscalated", c_sid, b_msg, 0.94, true)
				_record_hazard(player_slot, claim_id, "firedamp_ignition", int(matter_probe["peak_temp_dc"]), b_msg)
				return {
					"ok": false,
					"error": "firedamp_ignition",
					"hazard": "firedamp_ignition",
					"matter_probe": matter_probe,
					"crew_injuries": int(st["crew_injuries"]),
					"claim": cl.duplicate(true),
				}

	# 3. Structural Tunnel Shoring Stress & Cave-In Collapse Check!
	var shoring_relief := mini(int(strat["shift_stress_bp"]) - 250, int(cl["timber_props_installed"]) * 260)
	var net_stress := maxi(250, int(strat["shift_stress_bp"]) - shoring_relief)
	cl["stability_bp"] = maxi(1000, int(cl["stability_bp"]) - net_stress)
	if int(cl["stability_bp"]) <= COLLAPSE_THRESHOLD_BP:
		cl["shaft_collapsed"] = true
		cl["collapse_events"] = int(cl["collapse_events"]) + 1
		st["crew_injuries"] = int(st["crew_injuries"]) + 1
		st["hazard_incidents"] = int(st["hazard_incidents"]) + 1
		var c_msg := "CAVE-IN COLLAPSE at %s! Unshored overburden fell (stability %d%%) — extraction halted, rescue & oak pit-props needed!" % [
			String(cl["name"]), int(cl["stability_bp"]) / 100
		]
		_push_mining_notice(player_slot, "deed.BuildingDamaged", c_sid, c_msg, 0.92, true)
		_push_mining_notice(player_slot, "event.ThreatEscalated", c_sid, c_msg, 0.90, true)
		_record_hazard(player_slot, claim_id, "shaft_collapsed", int(cl["stability_bp"]), c_msg)
		return {
			"ok": false,
			"error": "shaft_collapsed",
			"hazard": "shaft_collapsed",
			"stability_bp": int(cl["stability_bp"]),
			"crew_injuries": int(st["crew_injuries"]),
			"claim": cl.duplicate(true),
		}

	# 4. Clean Extraction into Slot-Isolated Raw Ore Stockpile & Boom-to-Bust Exhaustion Check!
	var extracted := mini(tons_requested, int(cl["reserve_tons"]))
	cl["reserve_tons"] = int(cl["reserve_tons"]) - extracted
	cl["extracted_tons_total"] = int(cl["extracted_tons_total"]) + extracted

	var ore_id := String(cl["ore_type"])
	var raw_stock: Dictionary = st["raw_ore_stock"]
	raw_stock[ore_id] = int(raw_stock.get(ore_id, 0)) + extracted
	if ore_id == "coal_seam":
		# Anthracite coal doubles directly as blast-furnace fuel stock!
		st["charcoal_stock"] = int(st["charcoal_stock"]) + extracted * 2

	var went_bust := false
	if int(cl["reserve_tons"]) <= 0:
		cl["status"] = "exhausted_bust"
		cl["rush_stage"] = "exhausted_bust"
		cl["silver_rush_active"] = false
		cl["claim_valuation_cp"] = 15
		went_bust = true
		var bust_msg := "SEAM EXHAUSTED (%s): %s played out to 0 tons — boom turns to bust!" % [
			String(cl["settlement_name"]), String(cl["name"])
		]
		_push_mining_notice(player_slot, "event.PriceShock", c_sid, bust_msg, 0.86, true)

	_log_command(player_slot, &"mining_excavate_shift", claim_id,
		"Extracted %dt %s (rem=%dt, stab=%d bp, sump=%d bp)" % [
			extracted, ore_id, int(cl["reserve_tons"]), int(cl["stability_bp"]), int(cl["sump_level_bp"])
		])
	return {
		"ok": true,
		"claim_id": claim_id,
		"ore_type": ore_id,
		"extracted_tons": extracted,
		"reserve_remaining": int(cl["reserve_tons"]),
		"went_bust": went_bust,
		"stability_bp": int(cl["stability_bp"]),
		"sump_level_bp": int(cl["sump_level_bp"]),
		"weather_state": w_state,
		"matter_probe": matter_probe,
		"claim": cl.duplicate(true),
	}


# ===================================================================== 6. Waterwheel Ore Stamper Mill (+2500 bp Yield)

@warning_ignore("integer_division")
func stamp_ore(
	player_slot: int,
	claim_id: int,
	ore_type: String,
	raw_tons: int
) -> Dictionary:
	var auth := _require_claim_owner(player_slot, claim_id)
	if not bool(auth["ok"]):
		return auth
	var ore_id := ore_type.strip_edges().to_lower()
	if not ORE_SPECS.has(ore_id):
		return {"ok": false, "error": "unknown_ore_type"}
	if raw_tons <= 0:
		return {"ok": false, "error": "invalid_raw_tons"}

	var st: Dictionary = slots[player_slot]
	var raw_stock: Dictionary = st["raw_ore_stock"]
	var avail := int(raw_stock.get(ore_id, 0))
	if avail < raw_tons:
		return {"ok": false, "error": "insufficient_raw_ore", "available": avail, "requested": raw_tons}

	raw_stock[ore_id] = avail - raw_tons
	# +2500 bp (+25%) Waterwheel Ore Stamper concentration yield!
	var stamped_units := (raw_tons * (BPS_MAX + STAMPER_YIELD_BONUS_BP)) / BPS_MAX
	var stamped_stock: Dictionary = st["stamped_ore_stock"]
	stamped_stock[ore_id] = int(stamped_stock.get(ore_id, 0)) + stamped_units

	var cl: Dictionary = claims[claim_id]
	cl["purity_bp"] = mini(9900, int(cl["purity_bp"]) + STAMPER_PURITY_BONUS_BP)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 120

	_log_command(player_slot, &"mining_stamp_ore", claim_id,
		"Stamped %dt %s -> %d concentrate (+25%% yield)" % [raw_tons, ore_id, stamped_units])
	return {
		"ok": true,
		"claim_id": claim_id,
		"ore_type": ore_id,
		"raw_tons_consumed": raw_tons,
		"stamped_units_produced": stamped_units,
		"yield_bonus_bp": STAMPER_YIELD_BONUS_BP,
		"claim_purity_bp": int(cl["purity_bp"]),
	}


# ===================================================================== 7. Fluxed Blast-Furnace Smelting & Promoted $i64 ItemLedger Bullion

@warning_ignore("integer_division")
func smelt_bullion(
	player_slot: int,
	claim_id: int,
	product_kind: String,
	ore_units: int,
	charcoal_units: int,
	limestone_flux: int,
	ledger: ItemLedger = null,
	bellows_active: bool = true
) -> Dictionary:
	var auth := _require_claim_owner(player_slot, claim_id)
	if not bool(auth["ok"]):
		return auth
	var prod_id := product_kind.strip_edges().to_lower()
	if not SMELT_PRODUCTS.has(prod_id):
		return {"ok": false, "error": "unknown_smelt_product"}

	var pdef: Dictionary = SMELT_PRODUCTS[prod_id]
	if ore_units < int(pdef["min_ore_units"]):
		return {"ok": false, "error": "insufficient_ore_charge", "min_required": int(pdef["min_ore_units"])}
	if limestone_flux < int(pdef["min_flux"]):
		return {"ok": false, "error": "insufficient_limestone_flux", "min_required": int(pdef["min_flux"])}

	var cl: Dictionary = claims[claim_id]
	var st: Dictionary = slots[player_slot]

	# Run live C++ MatterSim Blast-Furnace Tuyere Heat Check (>= 1100.0°C required!)
	var matter_probe := run_blast_furnace_matter_probe(charcoal_units, bellows_active, limestone_flux)
	if not bool(matter_probe.get("ok", false)):
		return matter_probe
	cl["last_matter_temp_dc"] = int(matter_probe["peak_temp_dc"])
	if not bool(matter_probe.get("smelt_ready", false)) or charcoal_units < int(pdef["min_charcoal"]):
		return {
			"ok": false,
			"error": "furnace_below_smelt_temp",
			"peak_temp_dc": int(matter_probe["peak_temp_dc"]),
			"min_required_dc": BLAST_FURNACE_MIN_DC,
			"matter_probe": matter_probe,
		}

	# Consume stamped concentrate first (or raw ore fallback) from slot-isolated stocks!
	var chosen_ore := ""
	var used_stamped := false
	var stamped_stock: Dictionary = st["stamped_ore_stock"]
	var raw_stock: Dictionary = st["raw_ore_stock"]
	for cand: String in (pdef["ore_req"] as Array):
		if int(stamped_stock.get(cand, 0)) >= ore_units:
			chosen_ore = cand
			used_stamped = true
			break
	if chosen_ore == "":
		for cand: String in (pdef["ore_req"] as Array):
			if int(raw_stock.get(cand, 0)) >= ore_units:
				chosen_ore = cand
				used_stamped = false
				break
	if chosen_ore == "":
		return {"ok": false, "error": "missing_ore_stock_for_smelt", "required_ores": pdef["ore_req"]}

	# Check fuel & limestone flux stock (buy shortfall cleanly if affordable!)
	var fuel_cost_cp := 0
	if int(st["charcoal_stock"]) < charcoal_units:
		var need_c := charcoal_units - int(st["charcoal_stock"])
		fuel_cost_cp += need_c * CHARCOAL_UNIT_CP
	if int(st["limestone_stock"]) < limestone_flux:
		var need_f := limestone_flux - int(st["limestone_stock"])
		fuel_cost_cp += need_f * LIMESTONE_UNIT_CP
	if fuel_cost_cp > 0:
		if int(st["coin_cp"]) < fuel_cost_cp:
			return {"ok": false, "error": "insufficient_coin_for_fuel_flux", "required_cp": fuel_cost_cp}
		st["coin_cp"] = int(st["coin_cp"]) - fuel_cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost_cp
		vendor_sink_cp += fuel_cost_cp
		_sync_ledger_coin_delta(ledger, player_slot, -fuel_cost_cp)
		st["charcoal_stock"] = maxi(int(st["charcoal_stock"]), charcoal_units)
		st["limestone_stock"] = maxi(int(st["limestone_stock"]), limestone_flux)

	if used_stamped:
		stamped_stock[chosen_ore] = int(stamped_stock[chosen_ore]) - ore_units
	else:
		raw_stock[chosen_ore] = int(raw_stock[chosen_ore]) - ore_units
	st["charcoal_stock"] = int(st["charcoal_stock"]) - charcoal_units
	st["limestone_stock"] = int(st["limestone_stock"]) - limestone_flux

	# Compute exact assayed purity, quality & Crown Royalty accounting (`0 cp` drift!)
	var assay_purity_bp := clampi(
		int(cl["purity_bp"]) + (500 if used_stamped else 0) + mini(600, limestone_flux * 200),
		6000, 9950
	)
	var base_val := int(pdef["base_value_cp"])
	var purity_mult := BPS_MAX + (assay_purity_bp - 7000) / 2
	var market_mult := clampi(int(cl["metal_index_bp"]), 8000, 15000)
	var gross_value_cp := (base_val * purity_mult) / BPS_MAX
	gross_value_cp = (gross_value_cp * market_mult) / BPS_MAX
	var royalty_bp := int(cl["royalty_bp"])
	var crown_royalty_cp := (gross_value_cp * royalty_bp) / BPS_MAX
	var net_owner_cp := gross_value_cp - crown_royalty_cp

	# Credit bullion sale & exact Crown Royalty tax cleanly (strict zero-drift conservation!)
	st["coin_cp"] = int(st["coin_cp"]) + net_owner_cp
	st["bullion_gross_cp"] = int(st["bullion_gross_cp"]) + gross_value_cp
	st["bullion_net_cp"] = int(st["bullion_net_cp"]) + net_owner_cp
	st["royalty_paid_cp"] = int(st["royalty_paid_cp"]) + crown_royalty_cp
	crown_treasury_cp += crown_royalty_cp
	total_bullion_gross_cp += gross_value_cp
	_sync_ledger_coin_delta(ledger, player_slot, net_owner_cp)

	var bullion_id := _alloc_bullion_id(player_slot, claim_id)
	var ledger_item_id := 0
	var item_quality := 215
	var item_band := "fine"
	var item_display_name := "%s (%d.%02d%% Assayed)" % [String(pdef["title"]), assay_purity_bp / 100, assay_purity_bp % 100]
	var item_promoted := false

	# Mint real promoted $i64 ItemModel directly into live ItemLedger (ready for CraftGuildSim / MarketAuctionSim!)
	if ledger != null and ledger.is_slot_active(player_slot):
		var forge_spec := _build_bullion_forge_spec(prod_id, String(st["culture_id"]), assay_purity_bp)
		var f_res := ledger.submit_command(player_slot, "forge_item", forge_spec)
		if bool(f_res.get("ok", false)):
			ledger_item_id = int(f_res["item_id"])
			var item_obj: ItemModel = ledger.get_item(player_slot, ledger_item_id)
			if item_obj != null:
				var stats: Dictionary = item_obj.craft_profile.get("stats", {})
				item_quality = int(stats.get("quality", 215))
				item_band = String(stats.get("band", "fine"))
				ledger.submit_command(player_slot, "name_item", {"item_id": ledger_item_id, "name": item_display_name})
				item_obj.promote(
					String(pdef["promotion_reason"]),
					current_tick,
					current_year,
					int(st["person_id"]),
					String(st["name"]),
					String(cl["settlement_name"])
				)
				# Ensure ledger promoted_item_ids tracks the freshly promoted bullion cleanly for LDGR save!
				var lst := ledger.slot_state(player_slot)
				if not lst.is_empty():
					var pids: Array = lst["promoted_item_ids"]
					if not (ledger_item_id in pids):
						pids.append(ledger_item_id)
				item_promoted = item_obj.promoted

	var brec := {
		"bullion_id": bullion_id,
		"ledger_item_id": ledger_item_id,
		"product_kind": prod_id,
		"display_name": item_display_name,
		"owner_slot": player_slot,
		"claim_id": claim_id,
		"settlement_name": String(cl["settlement_name"]),
		"ore_source": chosen_ore,
		"used_stamped_concentrate": used_stamped,
		"tuyere_temp_dc": int(matter_probe["peak_temp_dc"]),
		"bloom_temp_dc": int(matter_probe["bloom_temp_dc"]),
		"assay_purity_bp": assay_purity_bp,
		"quality": item_quality,
		"band": item_band,
		"promoted": item_promoted,
		"gross_value_cp": gross_value_cp,
		"royalty_bp": royalty_bp,
		"crown_royalty_cp": crown_royalty_cp,
		"net_owner_cp": net_owner_cp,
		"downstream": String(pdef["downstream"]),
		"smelted_tick": current_tick,
		"smelted_year": current_year,
	}

	bullion_ledger[bullion_id] = brec
	(st["minted_bullion_ids"] as Array).append(bullion_id)
	st["command_seq"] = int(st["command_seq"]) + 1
	current_tick += 240

	_push_mining_notice(player_slot, "event.Crafted", int(cl["chronicle_settlement_id"]),
		"Tapped %s (q=%d, %d.%d°C tuyere) — value %d cp, Crown royalty %d cp." % [
			item_display_name, item_quality,
			int(matter_probe["peak_temp_dc"]) / 10, absi(int(matter_probe["peak_temp_dc"]) % 10),
			gross_value_cp, crown_royalty_cp,
		], 0.78, false)
	_log_command(player_slot, &"mining_smelt_bullion", claim_id,
		"Smelted %s (q=%d, gross=%d cp, royalty=%d cp)" % [prod_id, item_quality, gross_value_cp, crown_royalty_cp])

	return {
		"ok": true,
		"bullion_id": bullion_id,
		"ledger_item_id": ledger_item_id,
		"quality": item_quality,
		"band": item_band,
		"promoted": item_promoted,
		"gross_value_cp": gross_value_cp,
		"crown_royalty_cp": crown_royalty_cp,
		"net_owner_cp": net_owner_cp,
		"matter_probe": matter_probe,
		"bullion": brec.duplicate(true),
	}


static func _build_bullion_forge_spec(prod_id: String, culture_id: String, assay_purity_bp: int) -> Dictionary:
	var pdef: Dictionary = SMELT_PRODUCTS[prod_id]
	var skill := clampi(82 + (assay_purity_bp - 7000) / 160, 82, 98)
	var inputs: Array = []
	if prod_id == "crucible_steel_billet":
		inputs = [
			{"material": "ferrous.deep", "share": 0.75},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.125},
		]
	elif prod_id == "crown_silver_ingot":
		inputs = [
			{"material": "noble.silver", "share": 0.875},
			{"material": "add.lime", "share": 0.125},
		]
	elif prod_id == "meteoric_steel_billet":
		inputs = [
			{"material": "ferrous.meteoric", "share": 0.75},
			{"material": "add.carbon", "share": 0.125},
			{"material": "add.lime", "share": 0.125},
		]
	else:
		inputs = [
			{"material": "cuprous.copper", "share": 0.75},
			{"material": "cuprous.tin", "share": 0.125},
			{"material": "add.lime", "share": 0.125},
		]

	var spec := {
		"base": String(pdef["forge_base"]),
		"inputs": inputs,
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.brine" if prod_id != "crown_silver_ingot" else "q.air",
			"temper": "t.straw" if prod_id != "crown_silver_ingot" else "t.none",
			"folds": 6 if prod_id != "crown_silver_ingot" else 0,
			"skill": skill,
			"tool_q": 0.96,
			"station": "st.guild_forge",
		},
		"culture": culture_id,
	}
	if bool(pdef["use_crucible_recipe"]):
		spec["recipe"] = "crucible"
	return spec


# ===================================================================== Internal Ownership, NoticeFeed & Logging Helpers

func _require_claim_owner(player_slot: int, claim_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not claims.has(claim_id):
		return {"ok": false, "error": "unknown_claim"}
	var cl: Dictionary = claims[claim_id]
	if int(cl["owner_slot"]) != player_slot:
		return {"ok": false, "error": "claim_not_owned", "owner_slot": int(cl["owner_slot"])}
	return {"ok": true}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_mining_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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


func _record_hazard(player_slot: int, claim_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"claim_id": claim_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, claim_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"claim_id": claim_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var cl_out: Dictionary = {}
	for cid: int in _sorted_int_keys(claims):
		cl_out[RealmRng.to_hex64(cid)] = (claims[cid] as Dictionary).duplicate(true)

	var bul_out: Dictionary = {}
	for bid: int in _sorted_int_keys(bullion_ledger):
		bul_out[RealmRng.to_hex64(bid)] = (bullion_ledger[bid] as Dictionary).duplicate(true)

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
		"next_claim_seq": next_claim_seq,
		"next_deed_seq": next_deed_seq,
		"next_bullion_seq": next_bullion_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_bullion_gross_cp": total_bullion_gross_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"settlements": settlements.duplicate(true),
		"slots": sl_out,
		"claims": cl_out,
		"bullion_ledger": bul_out,
		"hazard_log": hazard_log.duplicate(true),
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

	var new_claims: Dictionary = {}
	var cl_in: Variant = snap.get("claims", {})
	if not (cl_in is Dictionary):
		return {"ok": false, "error": "corrupt_claims_table"}
	for ck: String in _sorted_str_keys(cl_in as Dictionary):
		var cd_v: Variant = (cl_in as Dictionary)[ck]
		if not (cd_v is Dictionary):
			return {"ok": false, "error": "corrupt_claim_entry:%s" % ck}
		var cd: Dictionary = (cd_v as Dictionary).duplicate(true)
		var cid := int(cd.get("claim_id", 0))
		if RealmRng.to_hex64(cid) != ck:
			return {"ok": false, "error": "claim_id_key_mismatch:%s" % ck}
		new_claims[cid] = cd

	var new_bullion: Dictionary = {}
	var bul_in: Variant = snap.get("bullion_ledger", {})
	if not (bul_in is Dictionary):
		return {"ok": false, "error": "corrupt_bullion_table"}
	for bk: String in _sorted_str_keys(bul_in as Dictionary):
		var bd_v: Variant = (bul_in as Dictionary)[bk]
		if not (bd_v is Dictionary):
			return {"ok": false, "error": "corrupt_bullion_entry:%s" % bk}
		var bd: Dictionary = (bd_v as Dictionary).duplicate(true)
		var bid := int(bd.get("bullion_id", 0))
		if RealmRng.to_hex64(bid) != bk:
			return {"ok": false, "error": "bullion_id_key_mismatch:%s" % bk}
		new_bullion[bid] = bd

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
	next_claim_seq = int(snap.get("next_claim_seq", 1))
	next_deed_seq = int(snap.get("next_deed_seq", 1))
	next_bullion_seq = int(snap.get("next_bullion_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_bullion_gross_cp = int(snap.get("total_bullion_gross_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	settlements.clear()
	for sv in (snap.get("settlements", []) as Array):
		if sv is Dictionary:
			settlements.append((sv as Dictionary).duplicate(true))

	slots = new_slots
	claims = new_claims
	bullion_ledger = new_bullion

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs MiningFoundrySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot mining purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "mining_foundry_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("mining_foundry_v1"),
		"game_build": "realmgdx-mining-foundry-1",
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
			"format": "realm-mining-foundry-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into MiningFoundrySim (+ optional ItemLedger).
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

	var sim := MiningFoundrySim.new()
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
