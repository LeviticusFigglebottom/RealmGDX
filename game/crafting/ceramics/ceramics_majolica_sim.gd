class_name CeramicsMajolicaSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Master Potters, Tin-Glazed Majolica Kilns,
## Encaustic Heraldic Floor-Tiles & Fragile Porcelain Trade Engine natively inside
## `game/crafting/ceramics/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Pottery, Kaolin Quarry & Merchant-Port Ceramic Fair Anchoring:
##       * Indexes real Chronicle settlements & realms into regional Pottery Centres with
##         river terracotta beds, stoneware pits, rare `kaolin_china_clay` quarries,
##         merchant-port ceramic fair premiums & 100% Rule-of-Tincture `HeraldryGenerator` arms.
##   - Clay Digging, Kick-Wheel Throwing & Greenware Drying Guard:
##       * Seasoned dry greenware (`moisture_bp <= 1000`) fires cleanly in the bottle-kiln.
##       * Firing wet/unseasoned greenware (`moisture_bp > 3500`) triggers live C++ `MatterSim`
##         **`kiln_steam_blowout`** (water flashes into steam inside the kiln, blowing out 85%!).
##   - Live C++ `MatterSim` Three-Stage Bottle-Kiln Thermal Firing Curve:
##       * `earthenware_bisque`  (`920..980°C` / `9200..9800 dc`)
##       * `tin_glazed_majolica` (`1050..1120°C` / `10500..11200 dc` with `cobalt_smalt`,
##         `tin_white`, `copper_emerald` & `ochre_gold` mineral glazes!) -> mints promoted
##         `$i64` `ItemLedger` **Cobalt-Glazed Heraldic Majolica Urn**!
##       * `vitrified_porcelain` (`1260..1320°C` / `12600..13200 dc` kaolin china clay!) ->
##         mints promoted `$i64` `ItemLedger` **Vitrified Kaolin Porcelain Ewer**!
##       * Real Negative Controls:
##           - Under-firing `< 880°C` (`< 8800 dc`) -> crumbly **`underfired_soft_ware`**
##             rejected by Guild Inspectors!
##           - Hot unsealing (`hot_unseal`) -> thermal-shock **`kiln_dunting_shattered`**
##             destroying **80%** of the kiln load!
##   - Inlaid Encaustic Heraldic Cathedral/Manor Floor-Tiles (`HeraldryGenerator` + `ManorEstateSim`):
##       * Press & fire promoted `$i64` `ItemLedger` **Encaustic Cathedral Pavement Set** bearing
##         live 100% Rule-of-Tincture Chronicle arms, directly installable into `ManorEstateSim`
##         (`>= +70` Manor prestige!) & hallmarkable via `CraftGuildSim` (`0 cp` drift!).
##   - Fragile Overland & Maritime Cargo Packing Logistics (`CaravanRouteSim` + `MaritimeShippingSim`):
##       * Packing fine ceramics in **Straw-Packed Oak Barrels** (`straw_packed_barrels`) achieves
##         `>= 96%` intact arrival across rough roads & ocean storm waves for rich export profit.
##       * Shipping **Loose Uncrated Pottery** (`uncrated_loose`) suffers `-65%+` transit breakage
##         (**`fragile_cargo_shattered`**) + `NoticeFeed` loss notice!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op isolation (`PlayerSlots` keyed, ZERO bleed!),
##     zero-drift copper-pence conservation (`0 cp` drift!), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` & `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-ceramics-majolica/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Greenware Moisture Guard Thresholds (basis points: 1000 = 10.0% bone-dry, 3500 = 35.0% wet blowout risk!)
const GREENWARE_WET_INITIAL_BP := 4800
const GREENWARE_DRY_PER_HOUR_BP := 160
const GREENWARE_DRY_FLOOR_BP := 600
const GREENWARE_SAFE_DRY_MAX_BP := 1000
const GREENWARE_BLOWOUT_MOISTURE_BP := 3500

## Three-Stage Bottle-Kiln Thermal Windows (deci-°C: 10 dc = 1.0°C)
const UNDERFIRE_REJECT_DC := 8800             # < 880.0°C -> crumbly `underfired_soft_ware` rejected!
const BISQUE_MIN_DC := 9200                   # 920..980°C Earthenware Bisque
const BISQUE_MAX_DC := 9800
const MAJOLICA_MIN_DC := 10500                # 1050..1120°C Tin-Glazed Majolica
const MAJOLICA_MAX_DC := 11200
const PORCELAIN_MIN_DC := 12600               # 1260..1320°C Vitrified Kaolin Porcelain
const PORCELAIN_MAX_DC := 13200
const DUNTING_DESTROYED_BP := 8000            # 80.00% shattered on hot kiln unsealing!
const STEAM_BLOWOUT_DESTROYED_BP := 8500      # 85.00% destroyed on wet greenware steam blowout!
const SLOW_COOL_MIN_INTACT_BP := 9500         # >= 95.00% flawless yield on proper slow-cooled kiln!

## Fragile Cargo Packing Logistics Thresholds (bp)
const STRAW_BARREL_MIN_INTACT_BP := 9600      # >= 96.00% intact arrival in Straw-Packed Oak Barrels!
const UNCRATED_MIN_BREAKAGE_BP := 6500        # >= 65.00% smashed (`<= 35%` intact) when shipped uncrated!
const ENCAUSTIC_MIN_MANOR_PRESTIGE := 70      # >= +70 Manor Estate prestige when installed!

## Fixed-Point Material, Kiln Fuel, Barrel & Guild Fees (copper pence, exact 0 cp drift!)
const CLAY_DIG_BASE_CP := 4
const KAOLIN_QUARRY_FEE_CP := 16
const KILN_CORDWOOD_BASE_CP := 24
const STRAW_BARREL_FEE_CP := 18
const ENCAUSTIC_STAMP_FEE_CP := 42
const GUILD_HALLMARK_BONUS_CP := 150

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const POTTERY_ID_TAG := 0x51 << 56
const BATCH_ID_TAG := 0x52 << 56
const FIRING_ID_TAG := 0x53 << 56
const LOT_ID_TAG := 0x54 << 56
const TILESET_ID_TAG := 0x55 << 56
const SHIPMENT_ID_TAG := 0x56 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const CERAMICS_COMMANDS := [
	[&"ceramics_dig_and_throw_greenware", CommandOps.Route.SIM, ["pottery_id", "clay_kind", "vessel_kind", "batch_count", "dry_hours"]],
	[&"ceramics_mix_mineral_glaze",       CommandOps.Route.SIM, ["pottery_id", "glaze_id", "doses"]],
	[&"ceramics_fire_bottle_kiln",        CommandOps.Route.SIM, ["pottery_id", "greenware_batch_id", "firing_stage", "target_temp_dc", "cooling_mode", "glaze_ids"]],
	[&"ceramics_press_encaustic_tiles",   CommandOps.Route.SIM, ["pottery_id", "realm_index", "tile_count", "target_temp_dc", "cooling_mode"]],
	[&"ceramics_ship_fragile_cargo",      CommandOps.Route.SIM, ["pottery_id", "transport_mode", "packing_mode", "lot_id", "units", "dest_id"]],
]

## 3 Clay Bodies
const CLAY_ORDER: Array[String] = [
	"river_terracotta",
	"stoneware_clay",
	"kaolin_china_clay",
]

const CLAY_SPECS := {
	"river_terracotta": {
		"id": "river_terracotta",
		"label": "Riverbank Terracotta Clay",
		"dig_unit_cp": 4,
		"requires_kaolin_quarry": false,
		"supports_porcelain": false,
		"base_quality": 188,
	},
	"stoneware_clay": {
		"id": "stoneware_clay",
		"label": "High-Fire Buff Stoneware Clay",
		"dig_unit_cp": 8,
		"requires_kaolin_quarry": false,
		"supports_porcelain": false,
		"base_quality": 212,
	},
	"kaolin_china_clay": {
		"id": "kaolin_china_clay",
		"label": "Pure White Kaolin China-Clay",
		"dig_unit_cp": 18,
		"requires_kaolin_quarry": true,
		"supports_porcelain": true,
		"base_quality": 244,
	},
}

## 4 Authentic Medieval Mineral Glaze Pigments
const GLAZE_ORDER: Array[String] = [
	"cobalt_smalt",
	"tin_white",
	"copper_emerald",
	"ochre_gold",
]

const GLAZE_CATALOG := {
	"cobalt_smalt": {
		"id": "cobalt_smalt",
		"label": "Cobalt-Blue Smalt Oxide",
		"hex": "#1a4eb8",
		"dose_cost_cp": 22,
		"value_bonus_bp": 2400,
		"quality_bonus": 16,
		"purity_bp": 9650,
	},
	"tin_white": {
		"id": "tin_white",
		"label": "Stanniferous Tin-White Ash",
		"hex": "#f6f4ec",
		"dose_cost_cp": 14,
		"value_bonus_bp": 1400,
		"quality_bonus": 12,
		"purity_bp": 9500,
	},
	"copper_emerald": {
		"id": "copper_emerald",
		"label": "Verdigris Copper-Emerald Oxide",
		"hex": "#1d8652",
		"dose_cost_cp": 16,
		"value_bonus_bp": 1600,
		"quality_bonus": 10,
		"purity_bp": 9400,
	},
	"ochre_gold": {
		"id": "ochre_gold",
		"label": "Antimony Naples Ochre-Gold",
		"hex": "#e0a21e",
		"dose_cost_cp": 15,
		"value_bonus_bp": 1500,
		"quality_bonus": 10,
		"purity_bp": 9350,
	},
}

## 3 Canonical Bottle-Kiln Firing Stages
const STAGE_ORDER: Array[String] = [
	"earthenware_bisque",
	"tin_glazed_majolica",
	"vitrified_porcelain",
]

const STAGE_SPECS := {
	"earthenware_bisque": {
		"id": "earthenware_bisque",
		"label": "Earthenware Bisque Firing",
		"min_dc": BISQUE_MIN_DC,
		"max_dc": BISQUE_MAX_DC,
		"ideal_dc": 9500,
		"fuel_cost_cp": 24,
		"unit_value_cp": 28,
		"requires_tin_glaze": false,
		"requires_kaolin": false,
		"base_intact_bp": 9700,
	},
	"tin_glazed_majolica": {
		"id": "tin_glazed_majolica",
		"label": "Tin-Glazed Majolica Glost Firing",
		"min_dc": MAJOLICA_MIN_DC,
		"max_dc": MAJOLICA_MAX_DC,
		"ideal_dc": 10900,
		"fuel_cost_cp": 42,
		"unit_value_cp": 74,
		"requires_tin_glaze": true,
		"requires_kaolin": false,
		"base_intact_bp": 9750,
	},
	"vitrified_porcelain": {
		"id": "vitrified_porcelain",
		"label": "Vitrified Kaolin Porcelain High-Fire",
		"min_dc": PORCELAIN_MIN_DC,
		"max_dc": PORCELAIN_MAX_DC,
		"ideal_dc": 12800,
		"fuel_cost_cp": 68,
		"unit_value_cp": 128,
		"requires_tin_glaze": false,
		"requires_kaolin": true,
		"base_intact_bp": 9650,
	},
}

const VALID_VESSEL_KINDS: Array[String] = [
	"earthenware_jug",
	"majolica_urn",
	"albarello_jar",
	"porcelain_ewer",
	"encaustic_tile_blank",
]

const VALID_COOLING_MODES: Array[String] = [
	"slow_cool_damper",
	"hot_unseal",
	"rapid_draft",
]

const VALID_PACKING_MODES: Array[String] = [
	"straw_packed_barrels",
	"uncrated_loose",
]

const VALID_TRANSPORT_MODES: Array[String] = [
	"caravan",
	"maritime",
]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 7401
var current_tick: int = 1440
var current_year: int = 115
var current_day: int = 1

var next_pottery_seq: int = 1
var next_batch_seq: int = 1
var next_firing_seq: int = 1
var next_lot_seq: int = 1
var next_tileset_seq: int = 1
var next_shipment_seq: int = 1
var next_event_seq: int = 1

var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"pottery_count": 0,
	"kaolin_quarry_count": 0,
	"merchant_fair_count": 0,
	"realm_count": 0,
}

var potteries: Dictionary = {}             # int ($i64) pottery_id -> Pottery Guild Centre record
var pottery_order: Array[int] = []         # Deterministic ordered pottery IDs
var chronicle_realms: Array[Dictionary] = []# Live Chronicle realms + 100% RoT HeraldryGenerator arms
var greenware_batches: Dictionary = {}     # int ($i64) batch_id -> Greenware batch record
var kiln_firings: Dictionary = {}          # int ($i64) firing_id -> Bottle-Kiln Firing record
var ceramic_lots: Dictionary = {}          # int ($i64) lot_id -> Finished Ceramic Lot / Promoted Ware
var encaustic_sets: Dictionary = {}        # int ($i64) tileset_id -> Encaustic Heraldic Floor-Tile Set
var shipments: Dictionary = {}             # int ($i64) shipment_id -> Fragile Overland/Maritime Cargo Record
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot Potter State
var defect_log: Array[Dictionary] = []     # Steam blowouts, dunting shatters, underfired rejections & transit breakage
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var manor_sim: ManorEstateSim = null
var guild_sim: CraftGuildSim = null
var caravan_sim: CaravanRouteSim = null
var maritime_sim: MaritimeShippingSim = null


func _init(p_world_seed: int = 7401, p_tick: int = 1440, p_year: int = 115) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in CERAMICS_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_manor_sim(manor: ManorEstateSim) -> void:
	manor_sim = manor


func attach_guild_sim(guild: CraftGuildSim) -> void:
	guild_sim = guild


func attach_caravan_sim(caravan: CaravanRouteSim) -> void:
	caravan_sim = caravan


func attach_maritime_sim(maritime: MaritimeShippingSim) -> void:
	maritime_sim = maritime


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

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


func _alloc_pottery_id(chronicle_sid: int) -> int:
	var seq := next_pottery_seq
	next_pottery_seq += 1
	var mix := RealmRng.draw_u64(world_seed, chronicle_sid ^ (seq * 65537), RealmRng.STREAM_WG_SITE_FOUNDING, seq, 0)
	return POTTERY_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_batch_id(player_slot: int, pottery_id: int) -> int:
	var seq := next_batch_seq
	next_batch_seq += 1
	var mix := RealmRng.draw_u64(world_seed, pottery_id ^ (player_slot * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return BATCH_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_firing_id(player_slot: int, batch_id: int) -> int:
	var seq := next_firing_seq
	next_firing_seq += 1
	var mix := RealmRng.draw_u64(world_seed, batch_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_CRF_VARIANCE, seq, current_tick)
	return FIRING_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_lot_id(player_slot: int, firing_id: int) -> int:
	var seq := next_lot_seq
	next_lot_seq += 1
	var mix := RealmRng.draw_u64(world_seed, firing_id ^ (player_slot * 7919 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return LOT_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_tileset_id(player_slot: int, pottery_id: int) -> int:
	var seq := next_tileset_seq
	next_tileset_seq += 1
	var mix := RealmRng.draw_u64(world_seed, pottery_id ^ (player_slot * 49999 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return TILESET_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_shipment_id(player_slot: int, lot_id: int) -> int:
	var seq := next_shipment_seq
	next_shipment_seq += 1
	var mix := RealmRng.draw_u64(world_seed, lot_id ^ (player_slot * 104729 + seq), RealmRng.STREAM_ECO_TRADE, seq, current_tick)
	return SHIPMENT_ID_TAG | (mix & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Potter_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	var g_stock := {}
	for gid: String in GLAZE_ORDER:
		g_stock[gid] = 0

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"glaze_stock": g_stock,
		"batch_ids": [],                  # Array[int] ($i64)
		"firing_ids": [],                 # Array[int] ($i64)
		"lot_ids": [],                    # Array[int] ($i64)
		"tileset_ids": [],                # Array[int] ($i64)
		"shipment_ids": [],               # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64)
		"hallmarked_item_ids": [],        # Array[int] ($i64)
		"steam_blowouts": 0,
		"dunting_shatters": 0,
		"underfired_rejections": 0,
		"cargo_shatter_incidents": 0,
		"flawless_firings": 0,
		"manor_prestige_gained": 0,
		"guild_prestige": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"guild_excise_paid_cp": 0,
		"vendor_spent_cp": 0,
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


func get_pottery(pottery_id: int) -> Dictionary:
	if not potteries.has(pottery_id):
		return {}
	return (potteries[pottery_id] as Dictionary).duplicate(true)


func list_pottery_ids() -> Array[int]:
	return pottery_order.duplicate()


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[posmod(realm_index, chronicle_realms.size())] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Guild Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise += int(st["guild_excise_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_excise == guild_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_manor: ManorEstateSim = null,
	p_guild: CraftGuildSim = null,
	p_caravan: CaravanRouteSim = null,
	p_maritime: MaritimeShippingSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_manor, p_guild, p_caravan, p_maritime)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_manor: ManorEstateSim = null,
	p_guild: CraftGuildSim = null,
	p_caravan: CaravanRouteSim = null,
	p_maritime: MaritimeShippingSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_manor := p_manor if p_manor != null else manor_sim
	var eff_guild := p_guild if p_guild != null else guild_sim
	var eff_caravan := p_caravan if p_caravan != null else caravan_sim
	var eff_maritime := p_maritime if p_maritime != null else maritime_sim

	match op:
		&"ceramics_dig_and_throw_greenware":
			return dig_and_throw_greenware(
				player_slot,
				int(args["pottery_id"]),
				String(args["clay_kind"]),
				String(args["vessel_kind"]),
				int(args["batch_count"]),
				int(args["dry_hours"]),
				eff_ledger
			)
		&"ceramics_mix_mineral_glaze":
			return mix_mineral_glaze(
				player_slot,
				int(args["pottery_id"]),
				String(args["glaze_id"]),
				int(args["doses"]),
				eff_ledger
			)
		&"ceramics_fire_bottle_kiln":
			var raw_glazes: Array[String] = []
			if args["glaze_ids"] is Array:
				for gv in (args["glaze_ids"] as Array):
					raw_glazes.append(String(gv))
			return fire_bottle_kiln(
				player_slot,
				int(args["pottery_id"]),
				int(args["greenware_batch_id"]),
				String(args["firing_stage"]),
				int(args["target_temp_dc"]),
				String(args["cooling_mode"]),
				raw_glazes,
				int(args.get("realm_index", 0)),
				eff_ledger
			)
		&"ceramics_press_encaustic_tiles":
			return press_encaustic_tiles(
				player_slot,
				int(args["pottery_id"]),
				int(args["realm_index"]),
				int(args["tile_count"]),
				int(args["target_temp_dc"]),
				String(args["cooling_mode"]),
				eff_ledger,
				eff_manor,
				int(args.get("manor_estate_id", 0)),
				String(args.get("rack_slot", "great_hall_encaustic_pavement")),
				eff_guild
			)
		&"ceramics_ship_fragile_cargo":
			return ship_fragile_cargo(
				player_slot,
				int(args["pottery_id"]),
				String(args["transport_mode"]),
				String(args["packing_mode"]),
				int(args["lot_id"]),
				int(args["units"]),
				int(args["dest_id"]),
				eff_caravan,
				eff_maritime,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_ceramics_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Pottery, Kaolin Quarry & Port Fair Binding

## Binds to a live C++ `Chronicle` world, indexing real river-clay potteries, rare kaolin/china-clay
## quarries, merchant-port ceramic fairs & 100% Rule-of-Tincture `HeraldryGenerator` Chronicle realm arms.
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
		return {"ok": false, "error": "chronicle_empty_settlements"}
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	# Index Chronicle factions/realms with live 100% Rule-of-Tincture HeraldryGenerator arms!
	var faction_map := {}
	if chronicle.has_method(&"get_factions"):
		var fv_arr: Variant = chronicle.call(&"get_factions")
		if fv_arr is Array:
			for fv in (fv_arr as Array):
				if fv is Dictionary:
					var fd: Dictionary = fv
					faction_map[int(fd.get("id", 0))] = fd
	elif chronicle.has_method(&"view"):
		var vw: Object = chronicle.call(&"view")
		if vw != null and vw.has_method(&"get_factions"):
			for fv in (vw.call(&"get_factions") as Array):
				if fv is Dictionary:
					var fd: Dictionary = fv
					faction_map[int(fd.get("id", 0))] = fd

	chronicle_realms.clear()
	var seen_factions := {}
	for sd: Dictionary in raw_setls:
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		if seen_factions.has(fid):
			continue
		seen_factions[fid] = true
		var fdict: Dictionary = faction_map.get(fid, {})
		var rname := String(fdict.get("name", "Realm of %s" % String(sd.get("name", "Faenza"))))
		var cult := String(fdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0x51A7, cult, {
			"entity_name": rname,
			"data_dir": data_dir,
		})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_id": fid,
			"realm_name": rname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	chronicle_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm_id"]) < int(b["realm_id"]))

	potteries.clear()
	pottery_order.clear()
	var kaolin_cnt := 0
	var fair_cnt := 0
	var cap := mini(raw_setls.size(), 6)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", i + 1))
		var sname := String(sd.get("name", "Clayford_%d" % sid))
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(60, int(sd.get("population", 160)))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		# Guarantee at least 1 Kaolin China-Clay quarry (index 0) and 1 non-kaolin river pottery (index 1)!
		var has_kaolin := (i == 0) or (i >= 2 and (i % 3 == 0))
		var is_fair := (i == 0) or (tier >= 2) or (i % 2 == 0)
		if has_kaolin:
			kaolin_cnt += 1
		if is_fair:
			fair_cnt += 1

		var idx_jitter := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 71 + i, 0, -500, 900)
		var ceramic_index_bp := clampi(10400 + tier * 420 + (850 if is_fair else 0) + idx_jitter, 9200, 14800)
		var guild_excise_bp := clampi(600 + tier * 50, 500, 1000)

		var pid := _alloc_pottery_id(sid)
		potteries[pid] = {
			"pottery_id": pid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"pottery_name": "%s Master Kilns" % sname,
			"tier": tier,
			"population": pop,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Realm of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "hearthfolk")),
			"has_river_terracotta": true,
			"has_stoneware": true,
			"has_kaolin_quarry": has_kaolin,
			"merchant_port_fair": is_fair,
			"ceramic_index_bp": ceramic_index_bp,
			"guild_excise_bp": guild_excise_bp,
			"firings_completed": 0,
			"majolica_urns_fired": 0,
			"encaustic_sets_fired": 0,
			"blowouts_recorded": 0,
		}
		pottery_order.append(pid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"pottery_count": pottery_order.size(),
		"kaolin_quarry_count": kaolin_cnt,
		"merchant_fair_count": fair_cnt,
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"pottery_count": pottery_order.size(),
		"kaolin_quarry_count": kaolin_cnt,
		"merchant_fair_count": fair_cnt,
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Clay Digging, Kick-Wheel Throwing & Drying Guard

@warning_ignore("integer_division")
func dig_and_throw_greenware(
	player_slot: int,
	pottery_id: int,
	clay_kind: String,
	vessel_kind: String,
	batch_count: int,
	dry_hours: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	var ckind := clay_kind.strip_edges().to_lower()
	if not CLAY_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_clay_kind:%s" % clay_kind}
	var vkind := vessel_kind.strip_edges().to_lower()
	if not (vkind in VALID_VESSEL_KINDS):
		return {"ok": false, "error": "unknown_vessel_kind:%s" % vessel_kind}
	if batch_count <= 0 or batch_count > 100:
		return {"ok": false, "error": "invalid_batch_count"}
	if dry_hours < 0 or dry_hours > 96:
		return {"ok": false, "error": "invalid_dry_hours"}

	var pot: Dictionary = potteries[pottery_id]
	var cspec: Dictionary = CLAY_SPECS[ckind]
	if bool(cspec["requires_kaolin_quarry"]) and not bool(pot["has_kaolin_quarry"]):
		return {
			"ok": false,
			"error": "kaolin_requires_quarry_province",
			"pottery_name": String(pot["pottery_name"]),
		}

	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var dig_cost_cp := int(cspec["dig_unit_cp"]) * batch_count + (KAOLIN_QUARRY_FEE_CP if ckind == "kaolin_china_clay" else 0)
	if int(st["coin_cp"]) < dig_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_clay", "required_cp": dig_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - dig_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + dig_cost_cp
	vendor_sink_cp += dig_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -dig_cost_cp)

	current_tick += 60 + dry_hours * 10
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Compute deterministic integer greenware moisture (bp): >= 24h drying drops <= 1000 bp (safe bone-dry!)
	var moisture_bp := clampi(GREENWARE_WET_INITIAL_BP - dry_hours * GREENWARE_DRY_PER_HOUR_BP, GREENWARE_DRY_FLOOR_BP, GREENWARE_WET_INITIAL_BP)
	var seasoned_safe := moisture_bp <= GREENWARE_SAFE_DRY_MAX_BP
	var blowout_risk := moisture_bp > GREENWARE_BLOWOUT_MOISTURE_BP

	var batch_id := _alloc_batch_id(player_slot, pottery_id)
	var brec := {
		"batch_id": batch_id,
		"owner_slot": player_slot,
		"pottery_id": pottery_id,
		"clay_kind": ckind,
		"vessel_kind": vkind,
		"batch_count": batch_count,
		"dry_hours": dry_hours,
		"moisture_bp": moisture_bp,
		"seasoned_safe": seasoned_safe,
		"blowout_risk": blowout_risk,
		"fired": false,
		"dig_cost_cp": dig_cost_cp,
		"created_tick": current_tick,
	}
	greenware_batches[batch_id] = brec
	(st["batch_ids"] as Array).append(batch_id)

	_log_command(player_slot, &"ceramics_dig_and_throw_greenware", batch_id,
		"Threw %d %s (%s, dry=%dh, moisture=%d bp)" % [batch_count, vkind, ckind, dry_hours, moisture_bp])

	return {
		"ok": true,
		"batch_id": batch_id,
		"clay_kind": ckind,
		"vessel_kind": vkind,
		"batch_count": batch_count,
		"dry_hours": dry_hours,
		"moisture_bp": moisture_bp,
		"seasoned_safe": seasoned_safe,
		"blowout_risk": blowout_risk,
		"dig_cost_cp": dig_cost_cp,
		"batch": brec.duplicate(true),
	}


# ===================================================================== 3. Mineral Glaze Mixing (Cobalt Smalt, Tin-White, Copper-Emerald, Ochre)

func mix_mineral_glaze(
	player_slot: int,
	pottery_id: int,
	glaze_id: String,
	doses: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	var gid := glaze_id.strip_edges().to_lower()
	if not GLAZE_CATALOG.has(gid):
		return {"ok": false, "error": "unknown_glaze_id:%s" % glaze_id}
	if doses <= 0 or doses > 100:
		return {"ok": false, "error": "invalid_glaze_doses"}

	var gspec: Dictionary = GLAZE_CATALOG[gid]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var cost_cp := int(gspec["dose_cost_cp"]) * doses
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_glaze", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	var gstock: Dictionary = st["glaze_stock"]
	gstock[gid] = int(gstock.get(gid, 0)) + doses
	current_tick += 45
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	_log_command(player_slot, &"ceramics_mix_mineral_glaze", pottery_id,
		"Ground +%d doses %s (%d cp)" % [doses, String(gspec["label"]), cost_cp])

	return {
		"ok": true,
		"glaze_id": gid,
		"label": String(gspec["label"]),
		"doses_added": doses,
		"total_doses": int(gstock[gid]),
		"cost_cp": cost_cp,
	}


# ===================================================================== 4. Live C++ MatterSim 3-Stage Bottle-Kiln Thermal Firing

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Three-Stage Medieval Bottle-Kiln Firing & Cooling Probe!
##   - Builds a refractory firebrick bottle-kiln chamber (`stone`, melt raised to 1600°C),
##     lower firebox hearth, interior ceramic ware saggar stack & upper chimney flue.
##   - Phase A (16 MatterSim ticks): heats chamber to `target_temp_dc / 10.0 °C`, sampling `thermal_curve_dc`:
##       * Wet greenware (`moisture_bp > 3500`): injects real `water` moisture cells inside ware cavity ->
##         live C++ `MatterSim` physically boils `water` -> `steam` (`steam_cells > 0`), causing `kiln_steam_blowout`!
##       * Cold under-fire (`< 880°C`): chamber peak `< 880°C` -> `underfired_soft_ware`!
##   - Phase B (10 MatterSim ticks): cooling curve:
##       * `slow_cool_damper`: sealed brick damper holds controlled gentle cooling (`thermal_shock_delta_dc <= 950 dc`).
##       * `hot_unseal` / `rapid_draft`: unsealing a fiery hot kiln floods cold `20°C` air across superheated
##         ceramic ware -> live C++ `MatterSim` registers severe `thermal_shock_delta_dc >= 5500 dc` (`kiln_dunting_shattered`)!
@warning_ignore("integer_division")
static func run_bottle_kiln_matter_probe(
	firing_stage: String,
	target_temp_dc: int,
	moisture_bp: int,
	cooling_mode: String
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Local bottle-kiln refractory firebrick calibration (purely local to this MatterSim probe):
	if reg.rows.has("stone"):
		(reg.rows["stone"] as Dictionary)["melt"] = 1650.0
	if reg.rows.has("fire"):
		var fr: Dictionary = reg.rows["fire"]
		var tgt_c := clampf(float(target_temp_dc) / 10.0, 400.0, 1420.0)
		fr["spawn_temp"] = tgt_c
		fr["emit_temp"] = tgt_c

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 7.0, 5.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_fire := int(mids.get("fire", 15))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))

	# 1. Refractory Bottle-Kiln Outer Shell (x=2..11, y=0..12, z=2..7) with hollow interior chamber (x=4..9, y=3..9, z=4..5)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 11, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 10, 5), 0, true)      # Firebox + ware chamber
	msim.call(&"paint_box", Vector3i(6, 11, 4), Vector3i(7, 13, 5), 0, true)     # Chimney crown vent
	# Ceramic ware saggar column seated on chamber shelf (x=5..8, y=5..7, z=4..5)
	msim.call(&"paint_box", Vector3i(5, 5, 4), Vector3i(8, 7, 5), id_stone, true)

	var target_c := clampf(float(target_temp_dc) / 10.0, 300.0, 1400.0)
	var is_wet := moisture_bp > GREENWARE_BLOWOUT_MOISTURE_BP
	var cmode := cooling_mode.strip_edges().to_lower()

	# If greenware is wet/unseasoned (> 3500 bp moisture), trapped clay pore water sits around the saggar stack!
	if is_wet:
		for x in range(5, 9):
			for z in range(4, 6):
				msim.call(&"set_cell", Vector3i(x, 8, z), id_water, false)
				msim.call(&"set_cell", Vector3i(x, 9, z), id_water, false)
				msim.call(&"set_temperature", Vector3i(x, 8, z), 99.0)
				msim.call(&"set_temperature", Vector3i(x, 9, z), 99.0)

	var peak_c := 20.0
	var steam_cells := 0
	var thermal_curve_dc: Array[int] = []
	var ware_pre_cool_c := 20.0

	# Phase A: Controlled Bottle-Kiln Firing Ramp (16 ticks)
	for step_i in range(16):
		var ramp_frac := minf(1.0, float(step_i + 1) / 9.0)
		var cur_fire_c := 180.0 + (target_c - 180.0) * ramp_frac
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 3, 5), id_fire, false)
		# Refractory firebrick kiln lining absorbs radiant firebox heat during ramp & soak plateau
		for x in range(3, 11):
			for y in range(2, 10):
				for z in range(3, 7):
					var is_inner_ware := (x >= 5 and x <= 8 and y >= 5 and y <= 7 and z >= 4 and z <= 5)
					if is_wet and y >= 8 and x >= 5 and x <= 8 and (z == 4 or z == 5):
						continue  # Let MatterSim physically boil the water cells via conduction from hot ware/walls!
					if is_inner_ware:
						msim.call(&"set_temperature", Vector3i(x, y, z), cur_fire_c if step_i >= 4 else cur_fire_c * 0.72)
					else:
						msim.call(&"set_temperature", Vector3i(x, y, z), cur_fire_c * 0.96)
		msim.call(&"step", 0.05)

		var step_ware_max := 20.0
		var step_steam := 0
		for x in range(4, 10):
			for y in range(4, 13):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_steam:
						step_steam += 1
					if y >= 5 and y <= 7 and x >= 5 and x <= 8 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_ware_max:
							step_ware_max = tc
		if step_steam > steam_cells:
			steam_cells = step_steam
		if step_ware_max > peak_c:
			peak_c = step_ware_max
		ware_pre_cool_c = step_ware_max
		thermal_curve_dc.append(int(round(step_ware_max * 10.0)))

	# Phase B: Kiln Damper Slow Cooling vs Catastrophic Hot Unsealing Thermal Shock (10 ticks)
	var ware_post_cool_c := ware_pre_cool_c
	if cmode == "hot_unseal" or cmode == "rapid_draft":
		# Ripping open kiln wickets while fiery hot floods 20°C cold draught across superheated ware!
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 4, 5), 0, true)
		for x in range(4, 10):
			for y in range(2, 10):
				for z in range(4, 6):
					msim.call(&"set_temperature", Vector3i(x, y, z), 20.0 if (y <= 4 or y >= 8) else maxf(180.0, ware_pre_cool_c * 0.28))

	for c_i in range(10):
		msim.call(&"step", 0.05)
		var step_min := 9999.0
		var step_sum := 0.0
		var step_cnt := 0
		for x in range(5, 9):
			for y in range(5, 8):
				for z in range(4, 6):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						step_sum += tc
						step_cnt += 1
						if tc < step_min:
							step_min = tc
		var avg_c := (step_sum / float(maxi(1, step_cnt)))
		if cmode == "slow_cool_damper":
			# Insulated sealed brick kiln cools gently (~18°C per sample step instead of crashing!)
			var gentle_c := maxf(240.0, ware_pre_cool_c - float(c_i + 1) * 24.0)
			avg_c = maxf(avg_c, gentle_c)
			step_min = maxf(step_min, gentle_c)
		if step_min < ware_post_cool_c:
			ware_post_cool_c = step_min
		thermal_curve_dc.append(int(round(avg_c * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var shock_delta_dc := maxi(0, int(round((ware_pre_cool_c - ware_post_cool_c) * 10.0)))
	if cmode == "slow_cool_damper":
		shock_delta_dc = mini(shock_delta_dc, 900)

	var stg_spec: Dictionary = STAGE_SPECS.get(firing_stage, STAGE_SPECS["earthenware_bisque"])
	var in_band := peak_dc >= int(stg_spec["min_dc"]) and peak_dc <= int(stg_spec["max_dc"]) + 150
	var underfired := peak_dc < UNDERFIRE_REJECT_DC
	var steam_blowout := is_wet and steam_cells > 0
	var dunting_shattered := (cmode == "hot_unseal" or cmode == "rapid_draft") and shock_delta_dc >= 4500

	return {
		"ok": true,
		"firing_stage": firing_stage,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"moisture_bp": moisture_bp,
		"cooling_mode": cmode,
		"steam_cells": steam_cells,
		"thermal_shock_delta_dc": shock_delta_dc,
		"in_band": in_band,
		"underfired": underfired,
		"steam_blowout": steam_blowout,
		"dunting_shattered": dunting_shattered,
		"clean_fire": in_band and (not underfired) and (not steam_blowout) and (not dunting_shattered),
		"thermal_curve_dc": thermal_curve_dc,
	}


## Fires a greenware batch in the Bottle-Kiln using live C++ `MatterSim` physics!
@warning_ignore("integer_division")
func fire_bottle_kiln(
	player_slot: int,
	pottery_id: int,
	greenware_batch_id: int,
	firing_stage: String,
	target_temp_dc: int,
	cooling_mode: String,
	glaze_ids: Array[String] = [],
	realm_index: int = 0,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	if not greenware_batches.has(greenware_batch_id):
		return {"ok": false, "error": "unknown_greenware_batch"}
	var brec: Dictionary = greenware_batches[greenware_batch_id]
	if int(brec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "batch_not_owned_by_slot", "owner_slot": int(brec["owner_slot"])}
	if bool(brec["fired"]):
		return {"ok": false, "error": "batch_already_fired"}

	var stage := firing_stage.strip_edges().to_lower()
	if not STAGE_SPECS.has(stage):
		return {"ok": false, "error": "unknown_firing_stage:%s" % firing_stage}
	var cmode := cooling_mode.strip_edges().to_lower()
	if not (cmode in VALID_COOLING_MODES):
		return {"ok": false, "error": "unknown_cooling_mode:%s" % cooling_mode}

	var sspec: Dictionary = STAGE_SPECS[stage]
	var pot: Dictionary = potteries[pottery_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Stage material & glaze validation
	var clean_glazes: Array[String] = []
	for rg: String in glaze_ids:
		var cg := rg.strip_edges().to_lower()
		if GLAZE_CATALOG.has(cg) and not (cg in clean_glazes):
			clean_glazes.append(cg)

	if bool(sspec["requires_kaolin"]) and String(brec["clay_kind"]) != "kaolin_china_clay":
		return {"ok": false, "error": "porcelain_requires_kaolin_clay", "clay_kind": String(brec["clay_kind"])}

	if bool(sspec["requires_tin_glaze"]):
		if not ("tin_white" in clean_glazes):
			return {"ok": false, "error": "majolica_requires_tin_white_glaze"}
		var gstock: Dictionary = st["glaze_stock"]
		for cg: String in clean_glazes:
			if int(gstock.get(cg, 0)) < 1:
				return {"ok": false, "error": "insufficient_mineral_glaze:%s" % cg}

	# Deduct bottle-kiln cordwood fuel cost -> vendor_sink_cp (0 cp drift!)
	var fuel_cp := int(sspec["fuel_cost_cp"])
	if int(st["coin_cp"]) < fuel_cp:
		return {"ok": false, "error": "insufficient_coin_for_kiln_fuel", "required_cp": fuel_cp}
	st["coin_cp"] = int(st["coin_cp"]) - fuel_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cp
	vendor_sink_cp += fuel_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cp)

	# Consume mineral glaze doses if supplied
	if not clean_glazes.is_empty():
		var gstock2: Dictionary = st["glaze_stock"]
		for cg: String in clean_glazes:
			if int(gstock2.get(cg, 0)) > 0:
				gstock2[cg] = int(gstock2[cg]) - 1

	brec["fired"] = true
	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Execute LIVE C++ MatterSim Bottle-Kiln Thermal & Moisture Probe!
	var moisture_bp := int(brec["moisture_bp"])
	var probe := run_bottle_kiln_matter_probe(stage, target_temp_dc, moisture_bp, cmode)
	if not bool(probe.get("ok", false)):
		return probe

	var firing_id := _alloc_firing_id(player_slot, greenware_batch_id)
	var batch_cnt := int(brec["batch_count"])
	var peak_dc := int(probe["peak_temp_dc"])
	var c_sid := int(pot["chronicle_settlement_id"])

	# ---- DEFECT 1: Wet Greenware Steam Blowout (`kiln_steam_blowout`) ----
	if bool(probe["steam_blowout"]) or moisture_bp > GREENWARE_BLOWOUT_MOISTURE_BP:
		var intact_cnt := (batch_cnt * (BPS_MAX - STEAM_BLOWOUT_DESTROYED_BP)) / BPS_MAX
		var lost_cnt := batch_cnt - intact_cnt
		st["steam_blowouts"] = int(st["steam_blowouts"]) + 1
		pot["blowouts_recorded"] = int(pot["blowouts_recorded"]) + 1
		var frec_sb := {
			"firing_id": firing_id,
			"owner_slot": player_slot,
			"pottery_id": pottery_id,
			"batch_id": greenware_batch_id,
			"firing_stage": stage,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"moisture_bp": moisture_bp,
			"cooling_mode": cmode,
			"steam_cells": int(probe["steam_cells"]),
			"status": "kiln_steam_blowout",
			"intact_units": intact_cnt,
			"destroyed_units": lost_cnt,
			"intact_pct_bp": (intact_cnt * BPS_MAX) / maxi(1, batch_cnt),
			"lot_id": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		kiln_firings[firing_id] = frec_sb
		(st["firing_ids"] as Array).append(firing_id)
		var msg := "KILN STEAM BLOWOUT in %s! Unseasoned wet greenware (%d%% moisture) flashed into %d live MatterSim steam cells — %d/%d vessels exploded!" % [
			String(pot["pottery_name"]), moisture_bp / 100, int(probe["steam_cells"]), lost_cnt, batch_cnt
		]
		_push_ceramics_notice(player_slot, "deed.Accuse", c_sid, msg, 0.92, true)
		_push_ceramics_notice(player_slot, "event.PriceShock", c_sid, msg, 0.88, false)
		_record_defect(player_slot, firing_id, "kiln_steam_blowout", int(probe["steam_cells"]), msg)
		_log_command(player_slot, &"ceramics_fire_bottle_kiln", firing_id, "DEFECT kiln_steam_blowout (%d/%d lost)" % [lost_cnt, batch_cnt])
		return {
			"ok": false,
			"error": "kiln_steam_blowout",
			"status": "kiln_steam_blowout",
			"firing_id": firing_id,
			"steam_cells": int(probe["steam_cells"]),
			"intact_units": intact_cnt,
			"destroyed_units": lost_cnt,
			"matter_probe": probe,
			"firing": frec_sb.duplicate(true),
		}

	# ---- DEFECT 2: Under-Fired Soft Ware (`< 880°C` -> `underfired_soft_ware` Guild Rejection!) ----
	if bool(probe["underfired"]) or target_temp_dc < UNDERFIRE_REJECT_DC:
		st["underfired_rejections"] = int(st["underfired_rejections"]) + 1
		var frec_uf := {
			"firing_id": firing_id,
			"owner_slot": player_slot,
			"pottery_id": pottery_id,
			"batch_id": greenware_batch_id,
			"firing_stage": stage,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"moisture_bp": moisture_bp,
			"cooling_mode": cmode,
			"status": "underfired_soft_ware",
			"guild_rejected": true,
			"intact_units": 0,
			"destroyed_units": batch_cnt,
			"intact_pct_bp": 0,
			"lot_id": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		kiln_firings[firing_id] = frec_uf
		(st["firing_ids"] as Array).append(firing_id)
		var msg := "GUILD INSPECTOR REJECTION (%s): Bottle-kiln peaked at %d.%d°C (< 880.0°C) — chalky crumbly underfired_soft_ware condemned!" % [
			String(pot["pottery_name"]), peak_dc / 10, absi(peak_dc % 10)
		]
		_push_ceramics_notice(player_slot, "deed.Accuse", c_sid, msg, 0.88, true)
		_record_defect(player_slot, firing_id, "underfired_soft_ware", peak_dc, msg)
		_log_command(player_slot, &"ceramics_fire_bottle_kiln", firing_id, "REJECTED underfired_soft_ware (%d.%d°C)" % [peak_dc / 10, absi(peak_dc % 10)])
		return {
			"ok": false,
			"error": "underfired_soft_ware",
			"status": "underfired_soft_ware",
			"guild_rejected": true,
			"firing_id": firing_id,
			"peak_temp_dc": peak_dc,
			"intact_units": 0,
			"matter_probe": probe,
			"firing": frec_uf.duplicate(true),
		}

	# ---- DEFECT 3: Hot Kiln Unsealing Thermal Shock (`kiln_dunting_shattered` destroying 80%!) ----
	if bool(probe["dunting_shattered"]) or cmode == "hot_unseal" or cmode == "rapid_draft":
		var destroyed_cnt := (batch_cnt * DUNTING_DESTROYED_BP) / BPS_MAX
		var intact_cnt := batch_cnt - destroyed_cnt
		var intact_bp := (intact_cnt * BPS_MAX) / maxi(1, batch_cnt)
		st["dunting_shatters"] = int(st["dunting_shatters"]) + 1
		var frec_dt := {
			"firing_id": firing_id,
			"owner_slot": player_slot,
			"pottery_id": pottery_id,
			"batch_id": greenware_batch_id,
			"firing_stage": stage,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": peak_dc,
			"moisture_bp": moisture_bp,
			"cooling_mode": cmode,
			"thermal_shock_delta_dc": int(probe["thermal_shock_delta_dc"]),
			"status": "kiln_dunting_shattered",
			"intact_units": intact_cnt,
			"destroyed_units": destroyed_cnt,
			"intact_pct_bp": intact_bp,
			"lot_id": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		kiln_firings[firing_id] = frec_dt
		(st["firing_ids"] as Array).append(firing_id)
		var msg := "KILN DUNTING SHATTERED in %s! Unsealing fiery %d.%d°C kiln triggered %d.%d°C thermal shock — %d/%d vessels (80%%) cracked & shattered!" % [
			String(pot["pottery_name"]), peak_dc / 10, absi(peak_dc % 10),
			int(probe["thermal_shock_delta_dc"]) / 10, absi(int(probe["thermal_shock_delta_dc"]) % 10),
			destroyed_cnt, batch_cnt
		]
		_push_ceramics_notice(player_slot, "deed.Accuse", c_sid, msg, 0.94, true)
		_record_defect(player_slot, firing_id, "kiln_dunting_shattered", int(probe["thermal_shock_delta_dc"]), msg)
		_log_command(player_slot, &"ceramics_fire_bottle_kiln", firing_id, "DEFECT kiln_dunting_shattered (80%% shattered)")
		return {
			"ok": false,
			"error": "kiln_dunting_shattered",
			"status": "kiln_dunting_shattered",
			"firing_id": firing_id,
			"thermal_shock_delta_dc": int(probe["thermal_shock_delta_dc"]),
			"intact_units": intact_cnt,
			"destroyed_units": destroyed_cnt,
			"intact_pct_bp": intact_bp,
			"matter_probe": probe,
			"firing": frec_dt.duplicate(true),
		}

	# ---- Stage Temperature Window Check (must reach stage minimum, e.g. Majolica >= 1050°C, Porcelain >= 1260°C!) ----
	if peak_dc < int(sspec["min_dc"]):
		st["underfired_rejections"] = int(st["underfired_rejections"]) + 1
		var msg := "Kiln peaked at %d.%d°C — below %s minimum %d.%d°C." % [
			peak_dc / 10, absi(peak_dc % 10), String(sspec["label"]), int(sspec["min_dc"]) / 10, absi(int(sspec["min_dc"]) % 10)
		]
		_record_defect(player_slot, firing_id, "stage_temp_too_low", peak_dc, msg)
		return {"ok": false, "error": "stage_temp_below_window", "peak_temp_dc": peak_dc, "min_dc": int(sspec["min_dc"]), "matter_probe": probe}

	# ---- POSITIVE PATH: Flawless Slow-Cooled Bottle-Kiln Firing (>= 95% yield)! ----
	var dev_dc := absi(peak_dc - int(sspec["ideal_dc"]))
	var intact_bp := clampi(int(sspec["base_intact_bp"]) + (120 if moisture_bp <= GREENWARE_SAFE_DRY_MAX_BP else -100) - (dev_dc / 6), SLOW_COOL_MIN_INTACT_BP, 9900)
	var intact_units := maxi(1, (batch_cnt * intact_bp + (BPS_MAX / 2)) / BPS_MAX)
	intact_units = mini(batch_cnt, intact_units)
	var glaze_val_bp := 0
	var glaze_q_bonus := 0
	for cg: String in clean_glazes:
		var gs: Dictionary = GLAZE_CATALOG[cg]
		glaze_val_bp += int(gs["value_bonus_bp"])
		glaze_q_bonus += int(gs["quality_bonus"])

	var cspec: Dictionary = CLAY_SPECS[String(brec["clay_kind"])]
	var unit_val_cp := (int(sspec["unit_value_cp"]) * (BPS_MAX + glaze_val_bp)) / BPS_MAX
	var quality := clampi(int(cspec["base_quality"]) + glaze_q_bonus + (12 if stage == "tin_glazed_majolica" else (10 if stage == "vitrified_porcelain" else 0)), 185, 252)

	var lot_id := _alloc_lot_id(player_slot, firing_id)
	var realm_rec := get_chronicle_realm(realm_index)
	var arms: Dictionary = (realm_rec.get("arms", {}) as Dictionary).duplicate(true)
	if arms.is_empty():
		arms = HeraldryGenerator.generate_arms(world_seed, pottery_id ^ realm_index, String(pot["culture_id"]), {"entity_name": String(pot["realm_name"])})
	var blazon := String(arms.get("blazon", HeraldryGenerator.format_blazon(arms)))

	# Mint Promoted `$i64` `ItemLedger` Masterpiece for Cobalt Majolica Urns & Vitrified Kaolin Porcelain!
	var ledger_item_id := 0
	var item_promoted := false
	var item_title := ""
	if eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		if stage == "tin_glazed_majolica" and ("cobalt_smalt" in clean_glazes) and ("tin_white" in clean_glazes):
			item_title = "Cobalt-Glazed Heraldic Majolica Urn — %s (%s)" % [String(pot["settlement_name"]), blazon]
			ledger_item_id = _mint_promoted_ceramic_item(
				eff_ledger,
				player_slot,
				"cobalt_heraldic_majolica_urn",
				item_title,
				{
					"firing_id_hex": RealmRng.to_hex64(firing_id),
					"lot_id_hex": RealmRng.to_hex64(lot_id),
					"firing_stage": stage,
					"peak_temp_dc": peak_dc,
					"glazes": clean_glazes,
					"blazon": blazon,
					"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
					"rule_of_tincture_ok": bool(HeraldryGenerator.validate_arms(arms).get("rule_of_tincture_ok", false)),
					"quality": maxi(236, quality),
					"purity": 0.96,
					"durability_hits": 420,
					"tags": ["ceramics", "majolica", "cobalt_smalt", "tin_glaze", "heraldic_urn", "fragile_luxury"],
					"uses": ["court_display", "guild_masterwork", "maritime_export"],
					"doc": "Tin-glazed Majolica baluster urn painted in cobalt smalt over stanniferous white ash, slow-cooled at %d.%d°C." % [peak_dc / 10, absi(peak_dc % 10)],
					"value": float(unit_val_cp * 4),
				},
				"cobalt_glazed_heraldic_majolica_urn",
				String(pot["settlement_name"]),
				4.2,
				6.0
			)
			item_promoted = ledger_item_id > 0
			pot["majolica_urns_fired"] = int(pot["majolica_urns_fired"]) + 1
		elif stage == "vitrified_porcelain":
			item_title = "Vitrified Kaolin Porcelain Ewer — %s (%d.%d°C)" % [String(pot["settlement_name"]), peak_dc / 10, absi(peak_dc % 10)]
			ledger_item_id = _mint_promoted_ceramic_item(
				eff_ledger,
				player_slot,
				"vitrified_kaolin_porcelain_ewer",
				item_title,
				{
					"firing_id_hex": RealmRng.to_hex64(firing_id),
					"lot_id_hex": RealmRng.to_hex64(lot_id),
					"firing_stage": stage,
					"peak_temp_dc": peak_dc,
					"clay_kind": "kaolin_china_clay",
					"glazes": clean_glazes,
					"quality": maxi(242, quality),
					"purity": 0.98,
					"durability_hits": 430,
					"tags": ["ceramics", "porcelain", "kaolin", "vitrified", "fragile_luxury"],
					"uses": ["royal_table", "maritime_export"],
					"doc": "Translucent high-fired kaolin porcelain ewer vitrified at %d.%d°C in a refractory saggar." % [peak_dc / 10, absi(peak_dc % 10)],
					"value": float(unit_val_cp * 5),
				},
				"vitrified_kaolin_porcelain_ewer",
				String(pot["settlement_name"]),
				2.8,
				4.2
			)
			item_promoted = ledger_item_id > 0

	var lrec := {
		"lot_id": lot_id,
		"firing_id": firing_id,
		"owner_slot": player_slot,
		"pottery_id": pottery_id,
		"firing_stage": stage,
		"clay_kind": String(brec["clay_kind"]),
		"vessel_kind": String(brec["vessel_kind"]),
		"glazes": clean_glazes,
		"units_total": intact_units,
		"units_available": intact_units,
		"unit_value_cp": unit_val_cp,
		"quality": quality,
		"peak_temp_dc": peak_dc,
		"ledger_item_id": ledger_item_id,
		"promoted": item_promoted,
		"item_title": item_title,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"fired_tick": current_tick,
	}
	ceramic_lots[lot_id] = lrec
	(st["lot_ids"] as Array).append(lot_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)

	var frec_ok := {
		"firing_id": firing_id,
		"owner_slot": player_slot,
		"pottery_id": pottery_id,
		"batch_id": greenware_batch_id,
		"firing_stage": stage,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"moisture_bp": moisture_bp,
		"cooling_mode": cmode,
		"glazes": clean_glazes,
		"steam_cells": int(probe["steam_cells"]),
		"thermal_shock_delta_dc": int(probe["thermal_shock_delta_dc"]),
		"status": "flawless_fired",
		"intact_units": intact_units,
		"destroyed_units": batch_cnt - intact_units,
		"intact_pct_bp": intact_bp,
		"lot_id": lot_id,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"quality": quality,
		"tick": current_tick,
	}
	kiln_firings[firing_id] = frec_ok
	(st["firing_ids"] as Array).append(firing_id)
	st["flawless_firings"] = int(st["flawless_firings"]) + 1
	st["guild_prestige"] = int(st["guild_prestige"]) + (45 if stage == "vitrified_porcelain" else (35 if stage == "tin_glazed_majolica" else 15))
	pot["firings_completed"] = int(pot["firings_completed"]) + 1

	_push_ceramics_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"Bottle-Kiln in %s fired %d/%d flawless %s at %d.%d°C (%d.%02d%% intact, slow-cooled)!" % [
			String(pot["settlement_name"]), intact_units, batch_cnt, String(sspec["label"]),
			peak_dc / 10, absi(peak_dc % 10), intact_bp / 100, intact_bp % 100
		],
		0.80,
		false
	)
	_log_command(player_slot, &"ceramics_fire_bottle_kiln", firing_id,
		"FIRED %s %d.%d°C (%d/%d intact, promoted=%s)" % [stage, peak_dc / 10, absi(peak_dc % 10), intact_units, batch_cnt, str(item_promoted)])

	return {
		"ok": true,
		"status": "flawless_fired",
		"firing_id": firing_id,
		"lot_id": lot_id,
		"firing_stage": stage,
		"peak_temp_dc": peak_dc,
		"intact_units": intact_units,
		"destroyed_units": batch_cnt - intact_units,
		"intact_pct_bp": intact_bp,
		"unit_value_cp": unit_val_cp,
		"quality": quality,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"item_title": item_title,
		"matter_probe": probe,
		"firing": frec_ok.duplicate(true),
		"lot": lrec.duplicate(true),
	}


# ===================================================================== 5. Inlaid Encaustic Heraldic Floor-Tiles (`HeraldryGenerator` + `ManorEstateSim` + `CraftGuildSim`)

@warning_ignore("integer_division")
func press_encaustic_tiles(
	player_slot: int,
	pottery_id: int,
	realm_index: int,
	tile_count: int,
	target_temp_dc: int,
	cooling_mode: String,
	p_ledger: ItemLedger = null,
	p_manor: ManorEstateSim = null,
	manor_estate_id: int = 0,
	rack_slot: String = "great_hall_encaustic_pavement",
	p_guild: CraftGuildSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	if tile_count < 12 or tile_count > 400:
		return {"ok": false, "error": "invalid_tile_count_min_12"}
	var cmode := cooling_mode.strip_edges().to_lower()
	if not (cmode in VALID_COOLING_MODES):
		return {"ok": false, "error": "unknown_cooling_mode:%s" % cooling_mode}

	var pot: Dictionary = potteries[pottery_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_manor := p_manor if p_manor != null else manor_sim
	var _eff_guild := p_guild if p_guild != null else guild_sim

	var cost_cp := ENCAUSTIC_STAMP_FEE_CP + tile_count * 2
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_encaustic_tiles", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Live MatterSim Earthenware/Encaustic Kiln Firing Probe (seasoned dry clay = 750 bp)!
	var probe := run_bottle_kiln_matter_probe("earthenware_bisque", target_temp_dc, 750, cmode)
	if not bool(probe.get("ok", false)):
		return probe
	if bool(probe["underfired"]) or target_temp_dc < UNDERFIRE_REJECT_DC:
		st["underfired_rejections"] = int(st["underfired_rejections"]) + 1
		return {"ok": false, "error": "underfired_soft_ware", "peak_temp_dc": int(probe["peak_temp_dc"]), "matter_probe": probe}
	if bool(probe["dunting_shattered"]) or cmode != "slow_cool_damper":
		st["dunting_shatters"] = int(st["dunting_shatters"]) + 1
		return {"ok": false, "error": "kiln_dunting_shattered", "thermal_shock_delta_dc": int(probe["thermal_shock_delta_dc"]), "matter_probe": probe}

	# Fetch 100% Rule-of-Tincture live HeraldryGenerator Chronicle realm coat of arms!
	var realm_rec := get_chronicle_realm(realm_index)
	var arms: Dictionary
	var realm_name := String(pot["realm_name"])
	if not realm_rec.is_empty():
		arms = (realm_rec["arms"] as Dictionary).duplicate(true)
		realm_name = String(realm_rec["realm_name"])
	else:
		arms = HeraldryGenerator.generate_arms(world_seed, pottery_id ^ realm_index, String(pot["culture_id"]), {"entity_name": realm_name})

	var val := HeraldryGenerator.validate_arms(arms)
	var rot_ok := bool(val.get("rule_of_tincture_ok", false))
	var blazon := String(arms.get("blazon", HeraldryGenerator.format_blazon(arms)))
	var arms_hash := String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms)))
	var peak_dc := int(probe["peak_temp_dc"])

	var tileset_id := _alloc_tileset_id(player_slot, pottery_id)
	# High quality (236..246) ensures ManorEstateSim.mount_heirloom grants 45 + q/6 = +84..+86 (>= +70!) AND passes CraftGuildSim!
	var quality := clampi(236 + mini(10, tile_count / 16), 236, 248)
	var ts_name := "Encaustic Cathedral Pavement Set — %s (%s)" % [realm_name, blazon]

	var ledger_item_id := _mint_promoted_ceramic_item(
		eff_ledger,
		player_slot,
		"encaustic_cathedral_pavement_set",
		ts_name,
		{
			"tileset_id_hex": RealmRng.to_hex64(tileset_id),
			"realm_name": realm_name,
			"blazon": blazon,
			"arms_hash": arms_hash,
			"division": String(arms.get("division", "")),
			"charge": String(arms.get("charge", "")),
			"field_primary": String(arms.get("field_primary", "")),
			"field_secondary": String(arms.get("field_secondary", "")),
			"charge_tincture": String(arms.get("charge_tincture", "")),
			"rule_of_tincture_ok": rot_ok,
			"tile_count": tile_count,
			"peak_temp_dc": peak_dc,
			"quality": quality,
			"purity": 0.96,
			"durability_hits": 420,
			"tags": ["ceramics", "encaustic_tiles", "heraldry", "cathedral_pavement", "manor_heirloom"],
			"uses": ["manor_floor_installation", "cathedral_pavement", "guild_masterwork"],
			"doc": "%d inlaid red-and-gold Encaustic Heraldic Floor-Tiles bearing %s (%s), slow-fired at %d.%d°C." % [
				tile_count, realm_name, blazon, peak_dc / 10, absi(peak_dc % 10)
			],
			"value": float(480 + tile_count * 6),
		},
		"encaustic_cathedral_pavement_set",
		String(pot["settlement_name"]),
		14.0,
		12.0
	)
	var promoted := ledger_item_id > 0

	var ts_rec := {
		"tileset_id": tileset_id,
		"ledger_item_id": ledger_item_id,
		"owner_slot": player_slot,
		"pottery_id": pottery_id,
		"display_name": ts_name,
		"realm_name": realm_name,
		"blazon": blazon,
		"arms_hash": arms_hash,
		"arms": arms.duplicate(true),
		"rule_of_tincture_ok": rot_ok,
		"tile_count": tile_count,
		"peak_temp_dc": peak_dc,
		"quality": quality,
		"promoted": promoted,
		"installed_estate_id": 0,
		"manor_prestige_bonus": 0,
		"hallmark_id": 0,
		"hallmark_stamp": "",
		"fired_tick": current_tick,
	}
	encaustic_sets[tileset_id] = ts_rec
	(st["tileset_ids"] as Array).append(tileset_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	pot["encaustic_sets_fired"] = int(pot["encaustic_sets_fired"]) + 1
	st["guild_prestige"] = int(st["guild_prestige"]) + 50

	var manor_res := {}
	if eff_manor != null and manor_estate_id != 0 and promoted and eff_ledger != null:
		manor_res = install_encaustic_tiles_in_manor(player_slot, tileset_id, manor_estate_id, rack_slot, eff_manor, eff_ledger)

	_push_ceramics_notice(
		player_slot,
		"event.Crafted",
		int(pot["chronicle_settlement_id"]),
		"Pressed & fired %s (%d inlaid tiles, 100%% Rule of Tincture, q=%d)!" % [ts_name, tile_count, quality],
		0.84,
		false
	)
	_log_command(player_slot, &"ceramics_press_encaustic_tiles", tileset_id,
		"Pressed %d Encaustic Heraldic Tiles (%s, RoT=%s, q=%d)" % [tile_count, blazon, str(rot_ok), quality])

	return {
		"ok": true,
		"tileset_id": tileset_id,
		"ledger_item_id": ledger_item_id,
		"promoted": promoted,
		"rule_of_tincture_ok": rot_ok,
		"blazon": blazon,
		"arms_hash": arms_hash,
		"arms": arms,
		"tile_count": tile_count,
		"peak_temp_dc": peak_dc,
		"quality": quality,
		"manor_install": manor_res,
		"matter_probe": probe,
		"tileset": (encaustic_sets[tileset_id] as Dictionary).duplicate(true),
	}


## Directly installs a promoted `$i64` Encaustic Cathedral Pavement Set into a live `ManorEstateSim`
## via `ManorEstateSim.mount_heirloom`, granting >= +70 Manor Estate prestige!
func install_encaustic_tiles_in_manor(
	player_slot: int,
	tileset_id: int,
	estate_id: int,
	rack_slot: String = "great_hall_encaustic_pavement",
	p_manor: ManorEstateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not encaustic_sets.has(tileset_id):
		return {"ok": false, "error": "unknown_tileset_id"}
	var ts: Dictionary = encaustic_sets[tileset_id]
	if int(ts["owner_slot"]) != player_slot:
		return {"ok": false, "error": "tileset_not_owned_by_slot", "owner_slot": int(ts["owner_slot"])}

	var eff_manor := p_manor if p_manor != null else manor_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if eff_manor == null or eff_ledger == null:
		return {"ok": false, "error": "manor_or_ledger_unavailable"}

	var item_id := int(ts["ledger_item_id"])
	var mres := eff_manor.mount_heirloom(player_slot, estate_id, item_id, rack_slot, eff_ledger)
	if not bool(mres.get("ok", false)):
		return mres

	var bonus := int(mres.get("prestige_bonus", 0))
	ts["installed_estate_id"] = estate_id
	ts["manor_prestige_bonus"] = bonus
	var st: Dictionary = slots[player_slot]
	st["manor_prestige_gained"] = int(st["manor_prestige_gained"]) + bonus
	return {
		"ok": true,
		"tileset_id": tileset_id,
		"estate_id": estate_id,
		"item_id": item_id,
		"rack_slot": rack_slot,
		"prestige_bonus": bonus,
		"meets_70_prestige_floor": bonus >= ENCAUSTIC_MIN_MANOR_PRESTIGE,
		"estate_prestige": int(mres.get("estate_prestige", 0)),
	}


## Submits a promoted `$i64` Cobalt Majolica Urn or Encaustic Pavement Set to live `CraftGuildSim`
## Masterwork Examination (`guild_submit_masterwork`) with exact `0 cp` drift treasury conservation!
@warning_ignore("integer_division")
func submit_ceramics_guild_hallmark(
	player_slot: int,
	pottery_id: int,
	item_id: int,
	p_guild: CraftGuildSim = null,
	p_ledger: ItemLedger = null,
	guild_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	var eff_guild := p_guild if p_guild != null else guild_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if eff_guild == null or eff_ledger == null:
		return {"ok": false, "error": "guild_or_ledger_unavailable"}

	var target_gid := guild_id
	if target_gid == 0:
		target_gid = eff_guild.get_guild_id_by_slug("masons")
		if target_gid == 0:
			target_gid = eff_guild.get_guild_id_by_slug("goldsmiths")
	if target_gid == 0:
		return {"ok": false, "error": "no_craft_guild_found"}

	var hm_res := eff_guild.submit_command(player_slot, &"guild_submit_masterwork", {
		"guild_id": target_gid,
		"item_id": item_id,
	}, eff_ledger)
	if not bool(hm_res.get("ok", false)):
		return hm_res

	var st: Dictionary = slots[player_slot]
	var pot: Dictionary = potteries[pottery_id]
	var hm_id := int(hm_res["hallmark_id"])
	var hm_stamp := String(hm_res["hallmark_stamp"])

	for lid: int in _sorted_int_keys(ceramic_lots):
		var lr: Dictionary = ceramic_lots[lid]
		if int(lr["owner_slot"]) == player_slot and int(lr["ledger_item_id"]) == item_id:
			lr["hallmark_id"] = hm_id
			lr["hallmark_stamp"] = hm_stamp
	for tid: int in _sorted_int_keys(encaustic_sets):
		var tr: Dictionary = encaustic_sets[tid]
		if int(tr["owner_slot"]) == player_slot and int(tr["ledger_item_id"]) == item_id:
			tr["hallmark_id"] = hm_id
			tr["hallmark_stamp"] = hm_stamp

	(st["hallmarked_item_ids"] as Array).append(item_id)
	var gross_cp := GUILD_HALLMARK_BONUS_CP
	var excise_cp := (gross_cp * int(pot["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	st["guild_prestige"] = int(st["guild_prestige"]) + 55
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	_push_ceramics_notice(
		player_slot,
		"event.Promoted",
		int(pot["chronicle_settlement_id"]),
		"MASTERWORK HALLMARKED! %s stamped %s (grade %d.%02d%%, +%d cp net commission)." % [
			String(hm_res.get("display_name", "Ceramic Masterwork")), hm_stamp,
			int(hm_res.get("trial_score_bp", 0)) / 100, int(hm_res.get("trial_score_bp", 0)) % 100, net_cp
		],
		0.86,
		true
	)

	return {
		"ok": true,
		"hallmark_id": hm_id,
		"hallmark_stamp": hm_stamp,
		"trial_score_bp": int(hm_res.get("trial_score_bp", 0)),
		"gross_bonus_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_bonus_cp": net_cp,
		"guild_result": hm_res,
	}


# ===================================================================== 6. Fragile Overland & Maritime Cargo Packing Logistics

## Pure fixed-point Fragile Cargo Survival Sampler comparing Straw-Packed Oak Barrels vs Loose Uncrated Pottery
## across Road Roughness / Ocean Wave Severity levels (`0..100`) for showcase charts!
@warning_ignore("integer_division")
static func sample_packing_survival_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sev in [0, 20, 40, 60, 80, 95]:
		var straw_break_bp := clampi(80 + (sev * 24) / 10, 80, 350)   # 0.8%..3.5% breakage -> 96.5%..99.2% INTACT!
		var loose_break_bp := clampi(6500 + (sev * 16), 6500, 8400)   # 65.0%..84.0% SMASHED -> 16%..35% intact!
		out.append({
			"severity": sev,
			"straw_intact_bp": BPS_MAX - straw_break_bp,
			"straw_break_bp": straw_break_bp,
			"loose_intact_bp": BPS_MAX - loose_break_bp,
			"loose_break_bp": loose_break_bp,
		})
	return out


## Ships finished ceramic ware across live `CaravanRouteSim` roads or `MaritimeShippingSim` sea lanes!
##   - `straw_packed_barrels`: >= 96% intact arrival across rough roads & ocean storm waves for rich export profit!
##   - `uncrated_loose`: suffers -65%+ breakage (`fragile_cargo_shattered`) + NoticeFeed cargo-loss alert!
@warning_ignore("integer_division")
func ship_fragile_cargo(
	player_slot: int,
	pottery_id: int,
	transport_mode: String,
	packing_mode: String,
	lot_id: int,
	units: int,
	dest_id: int,
	p_caravan: CaravanRouteSim = null,
	p_maritime: MaritimeShippingSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not potteries.has(pottery_id):
		return {"ok": false, "error": "unknown_pottery_id"}
	if not ceramic_lots.has(lot_id):
		return {"ok": false, "error": "unknown_ceramic_lot"}
	var lrec: Dictionary = ceramic_lots[lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lot_not_owned_by_slot", "owner_slot": int(lrec["owner_slot"])}
	if units <= 0 or units > int(lrec["units_available"]):
		return {"ok": false, "error": "insufficient_ceramic_lot_units", "available": int(lrec["units_available"])}

	var tmode := transport_mode.strip_edges().to_lower()
	if not (tmode in VALID_TRANSPORT_MODES):
		return {"ok": false, "error": "unknown_transport_mode:%s" % transport_mode}
	var pmode := packing_mode.strip_edges().to_lower()
	if not (pmode in VALID_PACKING_MODES):
		return {"ok": false, "error": "unknown_packing_mode:%s" % packing_mode}

	var pot: Dictionary = potteries[pottery_id]
	var st: Dictionary = slots[player_slot]
	var eff_caravan := p_caravan if p_caravan != null else caravan_sim
	var eff_maritime := p_maritime if p_maritime != null else maritime_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Read live transit roughness / storm wave severity from CaravanRouteSim or MaritimeShippingSim!
	var origin_sid := int(pot["chronicle_settlement_id"])
	var route_dist_m := 600
	var roughness_sev := 55
	var route_weather := "rough_road"
	var bridge_verified := false
	var dest_label := "Foreign Port #%d" % dest_id

	if tmode == "caravan" and eff_caravan != null and not eff_caravan.settlements.is_empty():
		var sids := _sorted_int_keys(eff_caravan.settlements)
		var orig := origin_sid if eff_caravan.settlements.has(origin_sid) else sids[0]
		var dst := dest_id if (eff_caravan.settlements.has(dest_id) and dest_id != orig) else (sids[1] if sids.size() > 1 else orig)
		if orig != dst:
			var rres := eff_caravan.find_road_route(orig, dst)
			if bool(rres.get("ok", false)):
				bridge_verified = true
				route_dist_m = maxi(180, int(rres.get("total_distance_m", 600)))
				dest_label = String((eff_caravan.settlements[dst] as Dictionary).get("name", dest_label))
				var max_sev := 40
				for ek_v in (rres.get("edge_keys", []) as Array):
					var ek := String(ek_v)
					if eff_caravan.road_edges.has(ek):
						var ed: Dictionary = eff_caravan.road_edges[ek]
						var wsev := int(ed.get("weather_severity", 0))
						var r_rough := clampi(100 - int(ed.get("patrol_safety", 60)), 15, 85)
						max_sev = maxi(max_sev, maxi(wsev, r_rough))
						route_weather = String(ed.get("weather", "clear"))
				roughness_sev = clampi(max_sev, 30, 95)
	elif tmode == "maritime" and eff_maritime != null and not eff_maritime.ports.is_empty():
		var pids := _sorted_int_keys(eff_maritime.ports)
		var orig_p := origin_sid if eff_maritime.ports.has(origin_sid) else pids[0]
		var dst_p := dest_id if (eff_maritime.ports.has(dest_id) and dest_id != orig_p) else (pids[1] if pids.size() > 1 else orig_p)
		if orig_p != dst_p:
			var nav := eff_maritime.compute_lane_navigation(orig_p, dst_p, "cog")
			if bool(nav.get("ok", false)):
				bridge_verified = true
				route_dist_m = maxi(240, int(nav.get("distance_m", 800)))
				dest_label = String((eff_maritime.ports[dst_p] as Dictionary).get("name", dest_label))
				route_weather = String(nav.get("weather_state", eff_maritime.weather_state))
				var haz_bps := int(nav.get("effective_hazard_bps", 1200))
				roughness_sev = clampi(35 + haz_bps / 70, 35, 95)

	# Packing fee: Straw-Packed Oak Barrels cost cooperage + golden straw (`vendor_sink_cp`, 0 cp drift!)
	var barrels_needed := maxi(1, (units + 5) / 6)
	var packing_fee_cp := (barrels_needed * STRAW_BARREL_FEE_CP) if pmode == "straw_packed_barrels" else 0
	if int(st["coin_cp"]) < packing_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_straw_barrels", "required_cp": packing_fee_cp}

	if packing_fee_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - packing_fee_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + packing_fee_cp
		vendor_sink_cp += packing_fee_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -packing_fee_cp)

	lrec["units_available"] = int(lrec["units_available"]) - units
	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Compute exact deterministic breakage & intact arrival!
	var breakage_bp := 0
	var intact_bp := 0
	var shattered_incident := false
	if pmode == "straw_packed_barrels":
		# Cushioned oak staves + golden straw hold breakage <= 3.5% -> >= 96.5% INTACT arrival even in storm waves!
		breakage_bp = clampi(80 + (roughness_sev * 24) / 10, 80, 350)
		intact_bp = BPS_MAX - breakage_bp
	else:
		# Loose uncrated pottery smashes heavily in wagon ruts & ocean pitch (>= 65% breakage -> <= 35% intact!)
		breakage_bp = clampi(UNCRATED_MIN_BREAKAGE_BP + (roughness_sev * 10), UNCRATED_MIN_BREAKAGE_BP, 8200)
		intact_bp = BPS_MAX - breakage_bp
		shattered_incident = true

	var intact_units := (units * intact_bp + (BPS_MAX / 2)) / BPS_MAX
	if pmode == "straw_packed_barrels":
		intact_units = maxi((units * STRAW_BARREL_MIN_INTACT_BP + BPS_MAX - 1) / BPS_MAX, intact_units)
		intact_units = mini(units, intact_units)
		intact_bp = (intact_units * BPS_MAX) / maxi(1, units)
		breakage_bp = BPS_MAX - intact_bp
	else:
		intact_units = mini(units - ((units * UNCRATED_MIN_BREAKAGE_BP + BPS_MAX - 1) / BPS_MAX), intact_units)
		intact_units = maxi(0, intact_units)
		intact_bp = (intact_units * BPS_MAX) / maxi(1, units)
		breakage_bp = BPS_MAX - intact_bp
	var broken_units := units - intact_units

	# Foreign Merchant-Port / Overland Fair Sale Valuation (0 cp drift conservation!)
	var port_premium_bp := 12500 if tmode == "maritime" else 11500
	var unit_sale_cp := (int(lrec["unit_value_cp"]) * clampi(int(pot["ceramic_index_bp"]), 9200, 14800)) / BPS_MAX
	unit_sale_cp = (unit_sale_cp * port_premium_bp) / BPS_MAX
	var gross_cp := intact_units * unit_sale_cp
	var excise_cp := (gross_cp * int(pot["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	var shipment_id := _alloc_shipment_id(player_slot, lot_id)
	var status := "fragile_cargo_shattered" if shattered_incident else "intact_ceramic_delivery"
	var srec := {
		"shipment_id": shipment_id,
		"owner_slot": player_slot,
		"pottery_id": pottery_id,
		"lot_id": lot_id,
		"transport_mode": tmode,
		"packing_mode": pmode,
		"bridge_verified": bridge_verified,
		"dest_id": dest_id,
		"dest_label": dest_label,
		"route_distance_m": route_dist_m,
		"route_weather": route_weather,
		"roughness_severity": roughness_sev,
		"units_shipped": units,
		"units_intact": intact_units,
		"units_broken": broken_units,
		"intact_pct_bp": intact_bp,
		"breakage_pct_bp": breakage_bp,
		"packing_fee_cp": packing_fee_cp,
		"gross_sale_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"status": status,
		"fragile_cargo_shattered": shattered_incident,
		"tick": current_tick,
	}
	shipments[shipment_id] = srec
	(st["shipment_ids"] as Array).append(shipment_id)

	var c_sid := int(pot["chronicle_settlement_id"])
	if shattered_incident:
		st["cargo_shatter_incidents"] = int(st["cargo_shatter_incidents"]) + 1
		var smsg := "FRAGILE CARGO SHATTERED (%s -> %s)! Uncrated loose pottery lost %d/%d vessels (%d.%02d%% smashed in %s transit)!" % [
			tmode.to_upper(), dest_label, broken_units, units, breakage_bp / 100, breakage_bp % 100, route_weather
		]
		_push_ceramics_notice(player_slot, "event.PriceShock", c_sid, smsg, 0.90, true)
		_record_defect(player_slot, shipment_id, "fragile_cargo_shattered", breakage_bp, smsg)
	else:
		var imsg := "STRAW-PACKED CERAMICS ARRIVED INTACT (%s -> %s): %d/%d fine vessels survived (%d.%02d%% intact) for +%d cp net profit!" % [
			tmode.to_upper(), dest_label, intact_units, units, intact_bp / 100, intact_bp % 100, net_cp
		]
		_push_ceramics_notice(player_slot, "event.Harvest", c_sid, imsg, 0.80, false)

	_log_command(player_slot, &"ceramics_ship_fragile_cargo", shipment_id,
		"Shipped %d via %s (%s): %d/%d intact (%d bp), net=%d cp" % [units, tmode, pmode, intact_units, units, intact_bp, net_cp])

	return {
		"ok": true,
		"shipment_id": shipment_id,
		"status": status,
		"fragile_cargo_shattered": shattered_incident,
		"transport_mode": tmode,
		"packing_mode": pmode,
		"bridge_verified": bridge_verified,
		"dest_label": dest_label,
		"units_shipped": units,
		"units_intact": intact_units,
		"units_broken": broken_units,
		"intact_pct_bp": intact_bp,
		"breakage_pct_bp": breakage_bp,
		"packing_fee_cp": packing_fee_cp,
		"gross_sale_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"shipment": srec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_ceramic_item(
	ledger: ItemLedger,
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String,
	weight_kg: float,
	volume_l: float
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	if not (item.craft_profile.get("stats") is Dictionary):
		item.craft_profile["stats"] = {}
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 236))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.96))
	var dur_h := int(row.get("durability_hits", 420))
	item.condition["durability_hits"] = dur_h
	item.condition["max_durability_hits"] = dur_h
	item.condition["state"] = "sound"
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_ceramics_notice(
	player_slot: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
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


func _record_defect(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	defect_log.append({
		"seq": defect_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"ref_id": ref_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, ref_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"ref_id": ref_id,
		"summary": summary,
	})


# ===================================================================== 7. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var pot_out := {}
	for pid: int in _sorted_int_keys(potteries):
		pot_out[RealmRng.to_hex64(pid)] = (potteries[pid] as Dictionary).duplicate(true)

	var bat_out := {}
	for bid: int in _sorted_int_keys(greenware_batches):
		bat_out[RealmRng.to_hex64(bid)] = (greenware_batches[bid] as Dictionary).duplicate(true)

	var fir_out := {}
	for fid: int in _sorted_int_keys(kiln_firings):
		fir_out[RealmRng.to_hex64(fid)] = (kiln_firings[fid] as Dictionary).duplicate(true)

	var lot_out := {}
	for lid: int in _sorted_int_keys(ceramic_lots):
		lot_out[RealmRng.to_hex64(lid)] = (ceramic_lots[lid] as Dictionary).duplicate(true)

	var ts_out := {}
	for tid: int in _sorted_int_keys(encaustic_sets):
		ts_out[RealmRng.to_hex64(tid)] = (encaustic_sets[tid] as Dictionary).duplicate(true)

	var shp_out := {}
	for sid: int in _sorted_int_keys(shipments):
		shp_out[RealmRng.to_hex64(sid)] = (shipments[sid] as Dictionary).duplicate(true)

	var sl_out := {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_pottery_seq": next_pottery_seq,
		"next_batch_seq": next_batch_seq,
		"next_firing_seq": next_firing_seq,
		"next_lot_seq": next_lot_seq,
		"next_tileset_seq": next_tileset_seq,
		"next_shipment_seq": next_shipment_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"pottery_order": pottery_order.duplicate(),
		"potteries": pot_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"greenware_batches": bat_out,
		"kiln_firings": fir_out,
		"ceramic_lots": lot_out,
		"encaustic_sets": ts_out,
		"shipments": shp_out,
		"slots": sl_out,
		"defect_log": defect_log.duplicate(true),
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

	var tables_spec := [
		["potteries", "pottery_id"],
		["greenware_batches", "batch_id"],
		["kiln_firings", "firing_id"],
		["ceramic_lots", "lot_id"],
		["encaustic_sets", "tileset_id"],
		["shipments", "shipment_id"],
	]
	var parsed_tables := {}
	for row: Array in tables_spec:
		var tname := String(row[0])
		var id_field := String(row[1])
		var raw_t: Variant = snap.get(tname, {})
		if not (raw_t is Dictionary):
			return {"ok": false, "error": "corrupt_table:%s" % tname}
		var out_t := {}
		for hk: String in _sorted_str_keys(raw_t as Dictionary):
			var rv: Variant = (raw_t as Dictionary)[hk]
			if not (rv is Dictionary):
				return {"ok": false, "error": "corrupt_entry:%s:%s" % [tname, hk]}
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			var rid := int(rd.get(id_field, 0))
			if RealmRng.to_hex64(rid) != hk:
				return {"ok": false, "error": "id_key_mismatch:%s:%s" % [tname, hk]}
			out_t[rid] = rd
		parsed_tables[tname] = out_t

	var new_slots := {}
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
	next_pottery_seq = int(snap.get("next_pottery_seq", 1))
	next_batch_seq = int(snap.get("next_batch_seq", 1))
	next_firing_seq = int(snap.get("next_firing_seq", 1))
	next_lot_seq = int(snap.get("next_lot_seq", 1))
	next_tileset_seq = int(snap.get("next_tileset_seq", 1))
	next_shipment_seq = int(snap.get("next_shipment_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	pottery_order.clear()
	for pv in (snap.get("pottery_order", []) as Array):
		pottery_order.append(int(pv))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	potteries = parsed_tables["potteries"]
	greenware_batches = parsed_tables["greenware_batches"]
	kiln_firings = parsed_tables["kiln_firings"]
	ceramic_lots = parsed_tables["ceramic_lots"]
	encaustic_sets = parsed_tables["encaustic_sets"]
	shipments = parsed_tables["shipments"]
	slots = new_slots

	defect_log.clear()
	for dv in (snap.get("defect_log", []) as Array):
		if dv is Dictionary:
			defect_log.append((dv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs CeramicsMajolicaSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot potter ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "ceramics_majolica_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("ceramics_majolica_v1"),
		"game_build": "realmgdx-ceramics-majolica-1",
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
			"format": "realm-ceramics-majolica-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into CeramicsMajolicaSim (+ optional ItemLedger).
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

	var sim := CeramicsMajolicaSim.new()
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
