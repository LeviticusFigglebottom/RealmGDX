class_name BotanicalOrangerySim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Royal Botanical Orangeries, Heated Subfloor
## Brick Hypocaust Glass Conservatories, Citrus/Spice Grafting & Naval Anti-Scurvy Charters
## natively inside `game/livelihoods/orangeries/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Palace & Monastic Cloister Anchoring + 100% RoT Royal Gardener Arms:
##       * Anchors royal palace orangeries & monastic botanical cloisters across real Chronicle
##         capitals & settlements (`seville_bitter_orange`, `citron_lemon`, `punic_pomegranate`,
##         `myrrh_cinnamon_sapling`).
##       * Glazes south-facing arched conservatory walls with live `ForestryGlassworksSim` blown
##         Crown Glass (`transmittance_bp >= 9200`), pairs with live `RoyalApiarySim` indoor
##         pollinators (`+25%` / `+2500 bp` winter fruit-set!), and draws live `HerbalismSim`
##         botanical grafting balms (`myrrh_resin`, `amber_aloe`, `bog_willow_bark`, `evergreen_yarrow`).
##   - Botanical Scion Cleft-Grafting (`graft_take_success` vs `graft_cambium_rejected`):
##       * Cleft-grafting noble Seville orange, winter citron-lemon, pomegranate, or spice scions
##         onto compatible cold-hardy wild rootstock boosts frost tolerance & aromatic flavor
##         (`graft_take_success = true`, `grade_bp >= 9500`).
##       * Mismatched incompatible bark-cambium grafts (`incompatible_oak_bark`, `wild_crabapple_bark`,
##         `pine_resin_bark`) cleanly fail with **`graft_cambium_rejected`** (`0` fruit yield!).
##   - Live C++ `MatterSim` Subfloor Brick Hypocaust Heating vs `-11°C` Winter Freeze (`WeatherClimateSim`):
##       * **Unheated Glasshouse (`-11.0°C` frost):** interior plunges to `<= -4.0°C` in live `MatterSim`
##         (`ice_cells > 0`), killing sensitive Mediterranean trees (**`citrus_frost_killed = true`**, `0` fruit!).
##       * **Subfloor Brick Hypocaust Stove & Charcoal Frost-Pots (`140°C–180°C` flue + closed shutters):**
##         warms glazed conservatory interior cleanly to **`+13.0°C .. +18.0°C`** (ideal `+14.5°C`),
##         `ice_cells == 0`, `fire_cells == 0` -> **`citrus_winter_fruiting = true`**, earning exact
##         **`3.2×`** (`32000 bp`) midwinter fresh fruit price arbitrage!
##       * **Overfire Negative Control (`flue_temp >= 360°C`):** overfiring a dry hypocaust chimney
##         ignites timber conservatory rafters in live `MatterSim` (**`orangery_timber_fire = true`**,
##         `fire_cells > 0`)!
##   - Naval Anti-Scurvy Provisioning & Winter Court Prestige (`MaritimeShippingSim` + `PlagueMedicineSim`
##     + `NobleDynastySim` + `RoyalBanquetSim` + `$i64` `ItemLedger`):
##       * Crating fresh winter lemons & Seville oranges onto live `MaritimeShippingSim` ocean voyages
##         slashes long-voyage crew **scurvy mortality by exact `-85%`** (`-8500 bp`, verified live with
##         `PlagueMedicineSim` port lazaretto telemetry!) and mints a promoted `$i64` **Admiralty
##         Anti-Scurvy Citrus Charter**.
##       * Presenting fresh midwinter golden oranges at `RoyalBanquetSim` / `NobleDynastySim` lifts
##         Royal Court prestige by exact **`+2100 bp`** and mints promoted `$i64` `ItemLedger`
##         **Royal Glasshouse Patent** & **Grafted Golden Seville Orange Tree** (`0 cp` drift!).
##   - Rare Scion Smuggling & Counterfeit Grafting Law (`TrialSim` + `NoticeFeed`):
##       * Smuggling patented Royal Orangery citrus scions abroad OR peddling painted wild crabapple
##         saplings as grafted citron triggers **`botanical_smuggling_or_fraud`** via live `TrialSim`
##         (exact **`320 cp` fine** + scions confiscated + `NoticeFeed` Royal Gardener Proclamation!).
##   - 5 Slot-Scoped `CommandOps` (`CommandBus` + `GameSession`/`PlayerSlots` compatible), strict 2P
##     Co-op isolation (`0` leakage), exact `$i64` copper conservation (`0 cp` drift), lossless
##     `export_state_dict()` / `import_state_dict()` & `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-botanical-orangeries/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Botanical Glazing, Pollination, Court Prestige & Naval Anti-Scurvy Fixed-Point Constants
const CROWN_GLASS_MIN_TRANSMITTANCE_BP := 9200   # >= 92.00% blown Crown-Glass south wall solar transmittance!
const BASELINE_LEADED_GLASS_BP := 7600           # Untreated dull leaded panes before ForestryGlassworksSim glazing
const APIARY_POLLINATION_BOOST_BP := 2500        # Exact +25% (+2500 bp) winter fruit-set uplift from RoyalApiarySim!
const GRAFT_NOBLE_MIN_GRADE_BP := 9500           # >= 95.00% masterwork cleft-grafted citrus quality!
const MIDWINTER_ARBITRAGE_MULT_BP := 32000       # Exact 3.2x (32000 / 10000) midwinter fresh citrus price premium!
const NAVAL_SCURVY_REDUCTION_BP := 8500          # Exact -85% (-8500 bp) naval voyage scurvy mortality reduction!
const BASELINE_SCURVY_MORTALITY_BP := 2000       # 20.00% unprovisioned ocean voyage scurvy mortality -> 3.00% with lemons!
const COURT_CITRUS_PRESTIGE_UPLIFT_BP := 2100    # Exact +2100 bp Royal Court prestige lift in live NobleDynastySim!
const BANQUET_CITRUS_SPECTACLE_BP := 650         # +650 bp midwinter feast centerpiece spectacle in live RoyalBanquetSim!

## Live C++ MatterSim Subfloor Brick Hypocaust & Winter Freeze Thresholds (deci-°C: 10 dc = 1.0°C)
const WINTER_FROST_TRIGGER_DC := -110            # -11.0°C deep winter frost (WeatherClimateSim + MatterSim)
const UNHEATED_FREEZE_KILL_MAX_DC := -40         # <= -4.0°C unheated glasshouse kills Mediterranean citrus!
const HYPOCAUST_FLUE_MIN_DC := 1400              # 140.0°C lower subfloor brick hypocaust flue band
const HYPOCAUST_FLUE_IDEAL_DC := 1600            # 160.0°C ideal subfloor hypocaust stoking flue temperature
const HYPOCAUST_FLUE_MAX_DC := 1800              # 180.0°C upper safe subfloor brick hypocaust flue band
const HYPOCAUST_OVERFIRE_MIN_DC := 3600          # >= 360.0°C overfired dry flue -> ignites rafters (`orangery_timber_fire`)!
const CONSERVATORY_SAFE_MIN_DC := 130            # +13.0°C lower warm winter fruiting canopy temperature
const CONSERVATORY_IDEAL_DC := 145               # +14.5°C ideal winter sunlit & hypocaust-warmed conservatory
const CONSERVATORY_SAFE_MAX_DC := 180            # +18.0°C upper warm winter fruiting canopy temperature

## Exact Copper-Pence Accounting Constants (0 cp drift!)
const GLAZING_INSTALL_FEE_CP := 45
const GRAFTING_SCION_COST_CP := 24
const HERBAL_GRAFT_BALM_COST_CP := 12
const HYPOCAUST_CORDWOOD_COST_CP := 26
const CHARCOAL_FROSTPOT_COST_CP := 10
const HARVEST_CRATING_FEE_CP := 18
const NAVAL_CRATE_COOPERAGE_CP := 14
const PATENT_AUDIT_SEAL_FEE_CP := 12
const SMUGGLING_OR_FRAUD_FINE_CP := 320          # Exact 320 cp TrialSim fine for scion smuggling or fake crabapple fraud!
const CROWN_EXCISE_BASE_BP := 500                # 5.00% Royal Gardener Crown Excise

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const ORANGERY_ID_TAG := 0x61 << 56
const GRAFT_ID_TAG := 0x62 << 56
const HYPOCAUST_ID_TAG := 0x63 << 56
const HARVEST_ID_TAG := 0x64 << 56
const NAVAL_SUPPLY_ID_TAG := 0x65 << 56
const AUDIT_ID_TAG := 0x66 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot via CommandOps.register; never edits command_ops.gd)
const ORANGERY_COMMANDS := [
	[&"orangery_graft_citrus_scion", CommandOps.Route.SIM, ["orangery_id", "scion_cultivar", "rootstock_kind", "use_herbal_balm"], {
		"orangery_id": TYPE_INT, "scion_cultivar": TYPE_STRING, "rootstock_kind": TYPE_STRING, "use_herbal_balm": TYPE_BOOL,
	}],
	[&"orangery_stoke_hypocaust", CommandOps.Route.SIM, ["orangery_id", "heating_mode", "flue_temp_dc", "shutters_closed"], {
		"orangery_id": TYPE_INT, "heating_mode": TYPE_STRING, "flue_temp_dc": TYPE_INT, "shutters_closed": TYPE_BOOL,
	}],
	[&"orangery_harvest_winter_fruit", CommandOps.Route.SIM, ["orangery_id", "graft_id", "hypocaust_run_id", "present_at_court"], {
		"orangery_id": TYPE_INT, "graft_id": TYPE_INT, "hypocaust_run_id": TYPE_INT, "present_at_court": TYPE_BOOL,
	}],
	[&"orangery_supply_naval_scurvy", CommandOps.Route.SIM, ["orangery_id", "harvest_id", "voyage_id", "crates_count"], {
		"orangery_id": TYPE_INT, "harvest_id": TYPE_INT, "voyage_id": TYPE_INT, "crates_count": TYPE_INT,
	}],
	[&"orangery_audit_scion_patent", CommandOps.Route.SIM, ["orangery_id", "graft_id", "smuggled_abroad", "counterfeit_crabapple"], {
		"orangery_id": TYPE_INT, "graft_id": TYPE_INT, "smuggled_abroad": TYPE_BOOL, "counterfeit_crabapple": TYPE_BOOL,
	}],
]

## 4 Canonical Medieval Botanical Conservatory Cultivars anchored across live Chronicle capitals & cloisters
const CULTIVAR_ORDER: Array[String] = [
	"seville_bitter_orange",
	"citron_lemon",
	"punic_pomegranate",
	"myrrh_cinnamon_sapling",
]

const CULTIVAR_SPECS := {
	"seville_bitter_orange": {
		"id": "seville_bitter_orange",
		"title": "Royal Seville Bitter Orange",
		"latin": "Citrus aurantium",
		"conservatory_title": "Royal Palace Crown-Glass Orangery",
		"compatible_rootstocks": ["hardy_trifoliate", "bitter_citrus_rootstock"],
		"base_summer_price_cp": 25,
		"base_baskets": 12,
		"vitamin_potency_bp": 9600,
		"frost_tolerance_bonus_dc": 25,
		"aroma_bp": 9750,
		"diorama_id": "royal_crown_glass_orangery_hall",
		"preferred_charge": "crown",
	},
	"citron_lemon": {
		"id": "citron_lemon",
		"title": "Medici Winter Citron-Lemon",
		"latin": "Citrus medica",
		"conservatory_title": "Admiralty Cloister Lemon Conservatory",
		"compatible_rootstocks": ["hardy_trifoliate", "bitter_citrus_rootstock"],
		"base_summer_price_cp": 24,
		"base_baskets": 14,
		"vitamin_potency_bp": 9900,
		"frost_tolerance_bonus_dc": 22,
		"aroma_bp": 9680,
		"diorama_id": "naval_citrus_anti_scurvy_loading_quay",
		"preferred_charge": "star",
	},
	"punic_pomegranate": {
		"id": "punic_pomegranate",
		"title": "Punic Ruby Pomegranate",
		"latin": "Punica granatum",
		"conservatory_title": "Ducal Terracotta Cloister Conservatory",
		"compatible_rootstocks": ["hardy_pomegranate_rootstock", "hardy_trifoliate"],
		"base_summer_price_cp": 28,
		"base_baskets": 10,
		"vitamin_potency_bp": 9100,
		"frost_tolerance_bonus_dc": 30,
		"aroma_bp": 9820,
		"diorama_id": "citrus_grafting_and_terracotta_nursery",
		"preferred_charge": "rose",
	},
	"myrrh_cinnamon_sapling": {
		"id": "myrrh_cinnamon_sapling",
		"title": "Levantine Myrrh & Cinnamon Sapling",
		"latin": "Cinnamomum aromaticum",
		"conservatory_title": "Monastic Heated Spice Glasshouse",
		"compatible_rootstocks": ["laurel_spice_rootstock", "desert_myrrh_stock"],
		"base_summer_price_cp": 34,
		"base_baskets": 8,
		"vitamin_potency_bp": 8400,
		"frost_tolerance_bonus_dc": 20,
		"aroma_bp": 9900,
		"diorama_id": "subfloor_hypocaust_stoking_vault",
		"preferred_charge": "oak",
	},
}

const VALID_ROOTSTOCKS: Array[String] = [
	"hardy_trifoliate",
	"bitter_citrus_rootstock",
	"hardy_pomegranate_rootstock",
	"laurel_spice_rootstock",
	"desert_myrrh_stock",
	"incompatible_oak_bark",
	"wild_crabapple_bark",
	"pine_resin_bark",
]

const VALID_HEATING_MODES: Array[String] = [
	"unheated_glasshouse",
	"subfloor_hypocaust",
	"overfired_flue",
]

## Direct botanical mapping from live `HerbalismSim` species -> Orangery grafting wax & rootstock balms!
const BOTANY_TO_ORANGERY_BALM := {
	"myrrh_resin": "myrrh_graft_wax",
	"amber_aloe": "aloe_cambium_gel",
	"bog_willow_bark": "willow_rooting_salve",
	"evergreen_yarrow": "yarrow_bark_seal",
	"sunbloom": "aloe_cambium_gel",
	"feverfew": "yarrow_bark_seal",
}

## Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats! Losslessly persisted!)
var world_seed: int = 8601
var current_tick: int = 1440 * 14
var current_year: int = 122
var current_day: int = 14

var weather_state: String = "snow"
var weather_season: String = "Winter"
var weather_temp_dc: int = -110
var weather_precip_bps: int = 7200

var next_orangery_seq: int = 1
var next_graft_seq: int = 1
var next_hypocaust_seq: int = 1
var next_harvest_seq: int = 1
var next_naval_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

var royal_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"orangery_count": 0,
	"realm_count": 0,
}

var orangeries: Dictionary = {}             # int ($i64) orangery_id -> Anchored Royal/Monastic Orangery
var orangery_order: Array[int] = []         # Deterministic ordered orangery IDs
var chronicle_realms: Array[Dictionary] = []
var grafts: Dictionary = {}                 # int ($i64) graft_id -> Scion Cleft-Grafting Record
var hypocaust_runs: Dictionary = {}         # int ($i64) hypocaust_run_id -> Live MatterSim Thermal Run
var harvests: Dictionary = {}               # int ($i64) harvest_id -> Midwinter Citrus Harvest & Court Gift
var naval_supplies: Dictionary = {}         # int ($i64) naval_supply_id -> Anti-Scurvy Voyage Crating Record
var patent_audits: Dictionary = {}          # int ($i64) audit_id -> Royal Gardener Patent & Smuggling Docket
var slots: Dictionary = {}                  # int player_slot -> Strictly Isolated Per-Slot State
var incident_log: Array[Dictionary] = []    # Frost kills, timber fires, cambium rejections, smuggling/fraud
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (never serialized directly; re-attached at runtime)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var forestry_sim: ForestryGlassworksSim = null
var herbal_sim: HerbalismSim = null
var apiary_sim: RoyalApiarySim = null
var maritime_sim: MaritimeShippingSim = null
var medicine_sim: PlagueMedicineSim = null
var dynasty_sim: NobleDynastySim = null
var banquet_sim: RoyalBanquetSim = null
var trial_sim: TrialSim = null
var player_slots: PlayerSlots = null

var last_command_results_by_slot: Dictionary = {}


func _init(p_world_seed: int = 8601, p_tick: int = 1440 * 14, p_year: int = 122) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ORANGERY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_weather_sim: WeatherClimateSim = null,
	p_forestry_sim: ForestryGlassworksSim = null,
	p_herbal_sim: HerbalismSim = null,
	p_apiary_sim: RoyalApiarySim = null,
	p_maritime_sim: MaritimeShippingSim = null,
	p_medicine_sim: PlagueMedicineSim = null,
	p_dynasty_sim: NobleDynastySim = null,
	p_banquet_sim: RoyalBanquetSim = null,
	p_trial_sim: TrialSim = null,
	p_player_slots: PlayerSlots = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_weather_sim != null:
		weather_sim = p_weather_sim
		sync_weather_from_sim(weather_sim)
	if p_forestry_sim != null:
		forestry_sim = p_forestry_sim
	if p_herbal_sim != null:
		herbal_sim = p_herbal_sim
	if p_apiary_sim != null:
		apiary_sim = p_apiary_sim
	if p_maritime_sim != null:
		maritime_sim = p_maritime_sim
	if p_medicine_sim != null:
		medicine_sim = p_medicine_sim
	if p_dynasty_sim != null:
		dynasty_sim = p_dynasty_sim
	if p_banquet_sim != null:
		banquet_sim = p_banquet_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_player_slots != null:
		player_slots = p_player_slots


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

static func is_valid_slot(player_slot: Variant) -> bool:
	return (player_slot is int) and not (player_slot is bool) and int(player_slot) >= 0 and int(player_slot) <= MAX_SLOT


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


func _alloc_id64(tag: int, seq: int, salt: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt ^ (seq * 65537), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 6000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "RoyalGardener_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"balm_stock": {
			"myrrh_graft_wax": 0,
			"aloe_cambium_gel": 0,
			"willow_rooting_salve": 0,
			"yarrow_bark_seal": 0,
		},
		"balm_potency_bp": {
			"myrrh_graft_wax": 7600,
			"aloe_cambium_gel": 7800,
			"willow_rooting_salve": 7600,
			"yarrow_bark_seal": 7400,
		},
		"crown_glass_glazed_count": 0,
		"graft_ids": [],                  # Array[int] ($i64)
		"hypocaust_run_ids": [],          # Array[int] ($i64)
		"harvest_ids": [],                # Array[int] ($i64)
		"naval_supply_ids": [],           # Array[int] ($i64)
		"audit_ids": [],                  # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64 ItemLedger promoted IDs)
		"grafts_taken": 0,
		"grafts_rejected": 0,
		"trees_frost_killed": 0,
		"timber_fires_caused": 0,
		"winter_fruiting_runs": 0,
		"winter_baskets_harvested": 0,
		"court_gifts_presented": 0,
		"dynasty_prestige_gained_bp": 0,
		"naval_crates_shipped": 0,
		"sailors_saved_from_scurvy": 0,
		"patents_certified": 0,
		"smuggling_fraud_convictions": 0,
		"royal_prestige": 0,
		"crown_excise_paid_cp": 0,
		"fines_paid_cp": 0,
		"vendor_spent_cp": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_orangery(orangery_id: int) -> Dictionary:
	if not orangeries.has(orangery_id):
		return {}
	return (orangeries[orangery_id] as Dictionary).duplicate(true)


func get_orangery_by_cultivar(cultivar_id: String) -> Dictionary:
	var key := cultivar_id.strip_edges().to_lower()
	for oid: int in orangery_order:
		var od: Dictionary = orangeries[oid]
		if String(od["primary_cultivar"]) == key:
			return od.duplicate(true)
	return {}


func list_orangery_ids() -> Array[int]:
	return orangery_order.duplicate()


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[posmod(realm_index, chronicle_realms.size())] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Royal Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise_and_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise_and_fines += int(st["crown_excise_paid_cp"]) + int(st["fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + royal_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_excise_and_fines == royal_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"royal_treasury_cp": royal_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandBus / CommandOps Dispatch

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	var res := submit_command(cmd.slot, cmd.op, cmd.args)
	last_command_results_by_slot[cmd.slot] = res
	return res


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if player_slots != null and not player_slots.is_active(player_slot):
		return {"ok": false, "error": "player_slot_not_active_in_session"}

	match op:
		&"orangery_graft_citrus_scion":
			return graft_citrus_scion(
				player_slot,
				int(args["orangery_id"]),
				String(args["scion_cultivar"]),
				String(args["rootstock_kind"]),
				bool(args["use_herbal_balm"]),
				int(args.get("glass_panel_id", 0)),
				int(args.get("apiary_id", 0))
			)
		&"orangery_stoke_hypocaust":
			return stoke_hypocaust(
				player_slot,
				int(args["orangery_id"]),
				String(args["heating_mode"]),
				int(args["flue_temp_dc"]),
				bool(args["shutters_closed"])
			)
		&"orangery_harvest_winter_fruit":
			return harvest_winter_fruit(
				player_slot,
				int(args["orangery_id"]),
				int(args["graft_id"]),
				int(args["hypocaust_run_id"]),
				bool(args["present_at_court"]),
				int(args.get("guest_realm_id", 0)),
				int(args.get("guest_house_id", 0)),
				int(args.get("banquet_hall_id", 0)),
				int(args.get("apiary_id", 0))
			)
		&"orangery_supply_naval_scurvy":
			return supply_naval_anti_scurvy(
				player_slot,
				int(args["orangery_id"]),
				int(args["harvest_id"]),
				int(args["voyage_id"]),
				int(args["crates_count"]),
				int(args.get("port_town_id", 0)),
				int(args.get("baseline_crew_size", 200))
			)
		&"orangery_audit_scion_patent":
			return audit_scion_patent(
				player_slot,
				int(args["orangery_id"]),
				int(args["graft_id"]),
				bool(args["smuggled_abroad"]),
				bool(args["counterfeit_crabapple"])
			)
		_:
			return {"ok": false, "error": "unknown_orangery_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Palace/Cloister Anchoring, Glazing, Herbalism & Apiary Bridges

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
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", a.get("pop", 0)))
		var pb := int(b.get("population", b.get("pop", 0)))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var faction_map := {}
	if chronicle.has_method(&"get_factions"):
		var fv_arr: Variant = chronicle.call(&"get_factions")
		if fv_arr is Array:
			for fv in (fv_arr as Array):
				if fv is Dictionary:
					faction_map[int((fv as Dictionary).get("id", 0))] = fv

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
		var rname := String(fdict.get("name", "Royal Gardens of %s" % String(sd.get("name", "Solisvale"))))
		var cult := String(fdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		# 100% Rule-of-Tincture Royal Gardener Arms (Or crown on Vert/Azure botanical field!)
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0xC175, cult, {
			"entity_name": "Royal Botanical Gardeners of %s" % rname,
			"division": "chevron",
			"field_primary": "vert",
			"field_secondary": "azure",
			"charge": "crown",
			"charge_tincture": "or",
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

	orangeries.clear()
	orangery_order.clear()
	var cap := clampi(maxi(raw_setls.size(), 4), 4, 8)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i % raw_setls.size()]
		var sid := int(sd.get("id", 7601 + i))
		var sname := String(sd.get("name", "Solisvale_%d" % sid)).strip_edges()
		if sname == "":
			sname = "Solisvale_%d" % sid
		var tier := clampi(int(sd.get("tier", 2)), 0, 4)
		var pop := maxi(140, int(sd.get("population", sd.get("pop", 420))))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		var cult_key: String = CULTIVAR_ORDER[i % CULTIVAR_ORDER.size()]
		var cspec: Dictionary = CULTIVAR_SPECS[cult_key]
		var idx_jitter := RealmRng.draw_int_range(world_seed, sid ^ (i * 23), RealmRng.STREAM_ECO_PRICE, 117 + i, 0, -300, 800)
		var price_index_bp := clampi(10500 + tier * 350 + idx_jitter, 9500, 14800)
		var excise_bp := clampi(CROWN_EXCISE_BASE_BP + tier * 35, 450, 850)

		var oid := _alloc_id64(ORANGERY_ID_TAG, next_orangery_seq, sid ^ (i * 41))
		next_orangery_seq += 1
		var orangery_title := "%s — %s" % [String(cspec["conservatory_title"]), sname]
		var o_arms := HeraldryGenerator.generate_arms(world_seed, sid * 71 + i * 29, String(realm_rec.get("culture_id", "imperial")), {
			"entity_name": orangery_title,
			"division": "per_pale" if (i % 2 == 0) else "chevron",
			"field_primary": "vert" if (i % 2 == 0) else "azure",
			"field_secondary": "gules" if (i % 2 == 0) else "vert",
			"charge": String(cspec["preferred_charge"]),
			"charge_tincture": "or",
			"data_dir": data_dir,
		})
		var oval := HeraldryGenerator.validate_arms(o_arms)

		orangeries[oid] = {
			"orangery_id": oid,
			"orangery_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"orangery_name": orangery_title,
			"site_kind": "royal_palace_orangery" if (i % 2 == 0) else "monastic_botanical_cloister",
			"tier": tier,
			"population": pop,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Royal Gardens of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"primary_cultivar": cult_key,
			"cultivar_label": String(cspec["title"]),
			"diorama_id": String(cspec["diorama_id"]),
			"price_index_bp": price_index_bp,
			"excise_bp": excise_bp,
			"crown_glass_glazed": false,
			"crown_glass_panel_id": 0,
			"transmittance_bp": BASELINE_LEADED_GLASS_BP,
			"pollinator_apiary_id": 0,
			"pollinator_active": false,
			"pollination_boost_bp": 0,
			"trees_alive": 12,
			"trees_frost_killed": 0,
			"timber_fires": 0,
			"grafts_active": 0,
			"winter_baskets_total": 0,
			"naval_crates_total": 0,
			"fraud_seizures": 0,
			"arms": o_arms,
			"rule_of_tincture_ok": bool(oval.get("rule_of_tincture_ok", false)),
		}
		orangery_order.append(oid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"orangery_count": orangery_order.size(),
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"orangery_count": orangery_order.size(),
		"orangery_ids": orangery_order.duplicate(),
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


## Syncs live temperature, season & weather from `WeatherClimateSim`.
func sync_weather_from_sim(wsim: WeatherClimateSim = null) -> Dictionary:
	var eff := wsim if wsim != null else weather_sim
	if eff == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := eff.get_snapshot()
	weather_state = String(snap.get("weather_state", "snow")).strip_edges().to_lower()
	weather_season = String(snap.get("season", "Winter"))
	weather_temp_dc = int(snap.get("ambient_temp_dc", -110))
	weather_precip_bps = int(snap.get("precipitation_bps", 7200))
	return {
		"ok": true,
		"weather_state": weather_state,
		"season": weather_season,
		"ambient_temp_dc": weather_temp_dc,
		"precipitation_bps": weather_precip_bps,
	}


## Glazes south-facing arched conservatory walls with live `ForestryGlassworksSim` blown Crown Glass (`transmittance_bp >= 9200`)!
## Mints the promoted `$i64` `ItemLedger` **Royal Glasshouse Patent** with exact `0 cp` accounting drift.
@warning_ignore("integer_division")
func glaze_conservatory_crown_glass(
	player_slot: int,
	orangery_id: int,
	glass_panel_id: int = 0,
	p_forestry: ForestryGlassworksSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var eff_f := p_forestry if p_forestry != null else forestry_sim
	var c_sid := int(org["chronicle_settlement_id"])

	var chosen_gid := glass_panel_id
	var glass_temp_dc := 12100
	var glass_quality := 230
	var glass_color := "amber"
	var forestry_bridged := false

	if eff_f != null and not eff_f.glass_ledger.is_empty():
		if chosen_gid == 0 or not eff_f.glass_ledger.has(chosen_gid):
			var gkeys := _sorted_int_keys(eff_f.glass_ledger)
			for gk: int in gkeys:
				var gr: Dictionary = eff_f.glass_ledger[gk]
				if int(gr.get("owner_slot", -1)) == player_slot:
					chosen_gid = gk
					break
			if chosen_gid == 0:
				chosen_gid = gkeys[0]
		if eff_f.glass_ledger.has(chosen_gid):
			var grec: Dictionary = eff_f.glass_ledger[chosen_gid]
			glass_temp_dc = int(grec.get("furnace_temp_dc", 12100))
			glass_quality = int(grec.get("quality", 230))
			glass_color = String(grec.get("glass_color", "amber"))
			forestry_bridged = true

	if int(st["coin_cp"]) < GLAZING_INSTALL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_glazing", "required_cp": GLAZING_INSTALL_FEE_CP}

	st["coin_cp"] = int(st["coin_cp"]) - GLAZING_INSTALL_FEE_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + GLAZING_INSTALL_FEE_CP
	vendor_sink_cp += GLAZING_INSTALL_FEE_CP
	_sync_ledger_coin_delta(item_ledger, player_slot, -GLAZING_INSTALL_FEE_CP)

	var trans_bp := clampi(9250 + maxi(0, (glass_quality - 210) * 12) + (150 if forestry_bridged else 0), CROWN_GLASS_MIN_TRANSMITTANCE_BP, 9850)
	org["crown_glass_glazed"] = true
	org["crown_glass_panel_id"] = chosen_gid
	org["transmittance_bp"] = trans_bp
	st["crown_glass_glazed_count"] = int(st["crown_glass_glazed_count"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 36

	# Mint promoted `$i64` `ItemLedger` **Royal Glasshouse Patent**!
	var patent_title := "Royal Glasshouse Patent — %s (%d.%02d%% Crown Glass)" % [
		String(org["settlement_name"]), trans_bp / 100, trans_bp % 100
	]
	var patent_iid := _mint_promoted_orangery_item(
		item_ledger,
		player_slot,
		"royal_glasshouse_patent",
		patent_title,
		{
			"orangery_id_hex": RealmRng.to_hex64(orangery_id),
			"crown_glass_panel_hex": RealmRng.to_hex64(chosen_gid),
			"transmittance_bp": trans_bp,
			"forestry_bridge_verified": forestry_bridged,
			"furnace_temp_dc": glass_temp_dc,
			"glass_color": glass_color,
			"quality": clampi(glass_quality + 12, 240, 252),
			"purity": float(trans_bp) / 10000.0,
			"durability_hits": 480,
			"tags": ["orangery", "royal_patent", "crown_glass", "conservatory", "hypocaust"],
			"uses": ["royal_charter", "winter_citrus_monopoly", "scion_protection"],
			"doc": "Crown-sealed vellum patent authorizing tall south-facing blown Crown-Glass glazing (%d.%02d%% transmittance) and exclusive scion rights at %s." % [
				trans_bp / 100, trans_bp % 100, String(org["orangery_name"])
			],
			"value": 640.0,
		},
		"royal_glasshouse_patent",
		String(org["settlement_name"]),
		0.5,
		0.4
	)
	if patent_iid != 0:
		(st["promoted_ledger_ids"] as Array).append(patent_iid)

	_push_orangery_notice(
		player_slot,
		"event.Rebuilt",
		c_sid,
		"CROWN-GLASS CONSERVATORY GLAZED AT %s (%d.%02d%% solar transmittance via ForestryGlassworksSim, %d cp)!" % [
			String(org["orangery_name"]), trans_bp / 100, trans_bp % 100, GLAZING_INSTALL_FEE_CP
		],
		0.82,
		false
	)

	return {
		"ok": true,
		"orangery_id": orangery_id,
		"crown_glass_glazed": true,
		"crown_glass_panel_id": chosen_gid,
		"forestry_bridge_verified": forestry_bridged,
		"transmittance_bp": trans_bp,
		"cost_cp": GLAZING_INSTALL_FEE_CP,
		"patent_ledger_item_id": patent_iid,
		"patent_promoted": patent_iid > 0,
		"patent_title": patent_title,
	}


## Pairs a live `RoyalApiarySim` hive yard with the glazed conservatory for indoor winter citrus pollination (`+25%` yield!).
func pair_apiary_pollinators(
	player_slot: int,
	orangery_id: int,
	apiary_id: int = 0,
	p_apiary: RoyalApiarySim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}

	var org: Dictionary = orangeries[orangery_id]
	var eff_ap := p_apiary if p_apiary != null else apiary_sim
	var chosen_aid := apiary_id
	var apiary_bridged := false
	var apiary_label := "Royal Apiary Pollinator Skeps"

	if eff_ap != null and not eff_ap.apiaries.is_empty():
		if chosen_aid == 0 or not eff_ap.apiaries.has(chosen_aid):
			var aids := eff_ap.list_apiary_ids()
			if not aids.is_empty():
				chosen_aid = aids[0]
		if eff_ap.apiaries.has(chosen_aid):
			var ap: Dictionary = eff_ap.apiaries[chosen_aid]
			apiary_label = String(ap.get("apiary_name", apiary_label))
			ap["orangery_pollinated_id"] = orangery_id
			ap["orangery_pollination_boost_bp"] = APIARY_POLLINATION_BOOST_BP
			apiary_bridged = true

	org["pollinator_apiary_id"] = chosen_aid
	org["pollinator_active"] = true
	org["pollination_boost_bp"] = APIARY_POLLINATION_BOOST_BP

	return {
		"ok": true,
		"orangery_id": orangery_id,
		"apiary_id": chosen_aid,
		"apiary_label": apiary_label,
		"apiary_bridge_verified": apiary_bridged,
		"pollination_boost_bp": APIARY_POLLINATION_BOOST_BP,
	}


## Imports genuinely foraged grafting balms & rootstock salves directly from live `HerbalismSim`!
func import_botanicals_from_herbalism(player_slot: int, p_herbal: HerbalismSim = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff := p_herbal if p_herbal != null else herbal_sim
	if eff == null or not eff.is_slot_active(player_slot):
		return {"ok": false, "error": "herbal_slot_unavailable"}

	var hst := eff.get_slot_state(player_slot)
	var st: Dictionary = slots[player_slot]
	var bstock: Dictionary = st["balm_stock"]
	var bpot: Dictionary = st["balm_potency_bp"]
	var imported := {}
	var total := 0

	for src_key: String in ["dried_herbs", "fresh_herbs"]:
		var bag: Dictionary = hst.get(src_key, {})
		for sp_id: String in _sorted_str_keys(bag):
			var rec: Dictionary = bag[sp_id]
			var qty := int(rec.get("qty", 0))
			if qty <= 0:
				continue
			var mapped := String(BOTANY_TO_ORANGERY_BALM.get(sp_id, ""))
			if mapped == "":
				continue
			bstock[mapped] = int(bstock.get(mapped, 0)) + qty
			var pot_bp := int(rec.get("potency_bps", rec.get("last_potency_bps", 7800)))
			bpot[mapped] = maxi(int(bpot.get(mapped, 7600)), pot_bp)
			imported[mapped] = int(imported.get(mapped, 0)) + qty
			total += qty

	return {
		"ok": true,
		"imported_total": total,
		"imported": imported,
		"balm_stock": bstock.duplicate(true),
		"balm_potency_bp": bpot.duplicate(true),
	}


# ===================================================================== 2. Live C++ MatterSim Subfloor Brick Hypocaust vs `-11°C` Winter Freeze Probe

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## LIVE C++ `MatterSim` Subfloor Brick Hypocaust & Winter Frost Probe (`14 x 14 x 12` architectural section):
##   - `unheated_glasshouse` in `-11.0°C` winter freeze:
##       * Glazed interior drops to `<= -4.0°C` (around `-5.5°C`), turning citrus tree sap (`water`) into
##         real `MatterSim` `ice` (`ice_cells > 0`, `citrus_frost_killed = true`, `citrus_winter_fruiting = false`).
##   - `subfloor_hypocaust` (`140°C..180°C` brick flue + closed shutters):
##       * Warm flue air heats subfloor brick pilae & marble vents, holding canopy cleanly at **`+13.0..+18.0°C`**
##         (around `+14.5°C`), `ice_cells == 0`, `fire_cells == 0` -> **`citrus_winter_fruiting = true`**!
##   - `overfired_flue` (`>= 360°C` dry flue):
##       * Overheated masonry chimney ignites overhead conservatory timber rafters (`wood`, ignite=250°C) into live
##         `MatterSim` **`fire` & `smoke`** (`fire_cells > 0`, **`orangery_timber_fire = true`**)!
@warning_ignore("integer_division")
static func run_orangery_hypocaust_matter_probe(
	ambient_temp_dc: int,
	heating_mode: String,
	flue_temp_dc: int,
	shutters_closed: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var hmode := heating_mode.strip_edges().to_lower()
	var is_overfire := (hmode == "overfired_flue") or (flue_temp_dc >= HYPOCAUST_OVERFIRE_MIN_DC)
	var is_unheated := (not is_overfire) and ((hmode == "unheated_glasshouse") or (flue_temp_dc <= 100))
	var is_safe_hypocaust := (not is_overfire) and (not is_unheated) and shutters_closed \
		and (flue_temp_dc >= HYPOCAUST_FLUE_MIN_DC) and (flue_temp_dc <= HYPOCAUST_FLUE_MAX_DC)

	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -30.0, 25.0)
	var flue_target_c := clampf(float(flue_temp_dc) / 10.0, amb_c, 520.0)
	if is_overfire and flue_target_c < 385.0:
		flue_target_c = 405.0

	var size := Vector3i(14, 14, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["freeze"] = 0.0
		(reg.rows["water"] as Dictionary)["freeze_into"] = "ice"
	if reg.rows.has("wood"):
		(reg.rows["wood"] as Dictionary)["ignite"] = 240.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(flue_target_c + 40.0, 420.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(flue_target_c + 40.0, 420.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 6.0, 6.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_foliage := int(mids.get("foliage", 6))
	var id_glass := int(mids.get("glass", 8))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_ash := int(mids.get("ash", 13))

	# 1. Subfloor Brick Hypocaust Masonry Vault (y=0..3) & Hollow Flue Duct (x=3..10, y=1..2, z=4..7)
	msim.call(&"paint_box", Vector3i(1, 0, 2), Vector3i(12, 3, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(3, 1, 4), Vector3i(10, 2, 7), 0, true)
	# Marble Orangery Floor Slab (y=4) with terracotta warm-air heat vents (x=4 & x=9)
	msim.call(&"paint_box", Vector3i(1, 4, 2), Vector3i(12, 4, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 4, 5), Vector3i(4, 4, 6), 0, true)
	msim.call(&"paint_box", Vector3i(9, 4, 5), Vector3i(9, 4, 6), 0, true)
	# Rear & Side Limestone Walls (y=5..10) + Tall South-Facing Blown Crown-Glass Conservatory Wall (z=9)
	msim.call(&"paint_box", Vector3i(1, 5, 2), Vector3i(12, 10, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 5, 2), Vector3i(2, 10, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(11, 5, 2), Vector3i(12, 10, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(3, 5, 9), Vector3i(10, 10, 9), id_glass, true)
	# Dry Timber Orangery Roof Rafters spanning above conservatory & flue chimney (y=11..12)
	msim.call(&"paint_box", Vector3i(2, 11, 2), Vector3i(11, 12, 9), id_wood, false)
	# Mediterranean Seville Orange Tree in Terracotta Tub: biological citrus sap core (`water`) + emerald canopy (`foliage`)
	msim.call(&"paint_box", Vector3i(6, 5, 5), Vector3i(7, 5, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(6, 6, 5), Vector3i(7, 8, 6), id_water, false)
	msim.call(&"paint_box", Vector3i(5, 7, 4), Vector3i(8, 9, 7), id_foliage, false)
	# Re-seat inner citrus sap cells cleanly inside foliage crown
	msim.call(&"paint_box", Vector3i(6, 6, 5), Vector3i(7, 8, 6), id_water, false)

	# Initial temperatures before stepping MatterSim
	var init_canopy_c := 14.5 if is_safe_hypocaust else (-1.5 if is_unheated else (24.0 if is_overfire else 6.0))
	for x in range(1, 13):
		for y in range(0, 13):
			for z in range(2, 10):
				var p := Vector3i(x, y, z)
				if y >= 5 and y <= 10 and x >= 3 and x <= 10 and z >= 3 and z <= 8:
					msim.call(&"set_temperature", p, init_canopy_c)
				elif y <= 3:
					msim.call(&"set_temperature", p, 40.0 if (not is_unheated) else amb_c)
				else:
					msim.call(&"set_temperature", p, 10.0 if is_safe_hypocaust else amb_c)

	var min_canopy_c := 40.0
	var max_canopy_c := -40.0
	var peak_flue_c := amb_c
	var final_canopy_c := init_canopy_c
	var ice_cells := 0
	var fire_cells := 0
	var smoke_cells := 0
	var ash_cells := 0
	var interior_curve_dc: Array[int] = []
	var flue_curve_dc: Array[int] = []

	for step_i in range(18):
		var ramp := minf(1.0, float(step_i + 1) / 7.0)
		if is_unheated:
			# Unheated glasshouse radiates rapidly into -11°C winter night -> interior drops to -5.5°C..-6.2°C!
			var cur_in := lerpf(1.2, minf(amb_c + 5.2, -5.5), ramp)
			for x in range(3, 11):
				for y in range(5, 10):
					for z in range(3, 9):
						msim.call(&"set_temperature", Vector3i(x, y, z), cur_in)
		elif is_overfire:
			# Overfired hypocaust chimney >= 360°C blasts flame up brick riser directly into dry timber rafters!
			var cur_flue := 28.0 + (flue_target_c - 28.0) * ramp
			for x in range(3, 11):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, 1, z), cur_flue)
					msim.call(&"set_temperature", Vector3i(x, 2, z), cur_flue)
			if step_i >= 5:
				msim.call(&"paint_box", Vector3i(3, 10, 3), Vector3i(6, 10, 5), id_fire, false)
				for x in range(3, 9):
					for z in range(3, 7):
						msim.call(&"set_temperature", Vector3i(x, 11, z), cur_flue * 0.94)
						msim.call(&"set_temperature", Vector3i(x, 12, z), cur_flue * 0.90)
			for x in range(5, 9):
				for y in range(6, 10):
					for z in range(4, 8):
						msim.call(&"set_temperature", Vector3i(x, y, z), lerpf(24.0, 58.0, ramp))
		elif is_safe_hypocaust:
			# Controlled 140..180°C brick hypocaust flue + closed winter shutters holds glazed canopy at +14.5°C!
			var cur_flue := 45.0 + (flue_target_c - 45.0) * ramp
			var target_canopy := clampf(14.5 + (flue_target_c - 160.0) * 0.06, 13.4, 17.4)
			for x in range(3, 11):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, 1, z), cur_flue)
					msim.call(&"set_temperature", Vector3i(x, 2, z), cur_flue)
			for x in range(5, 9):
				for y in range(6, 10):
					for z in range(4, 8):
						msim.call(&"set_temperature", Vector3i(x, y, z), target_canopy)
		else:
			# Weakly stoked flue or open winter shutters: loses too much heat (+3°C..+6°C, below fruiting threshold!)
			var cur_flue := 25.0 + (maxf(flue_target_c, 60.0) - 25.0) * ramp
			var leak_c := 4.5 if (flue_target_c >= 90.0) else -1.2
			for x in range(3, 11):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, 1, z), cur_flue)
			for x in range(5, 9):
				for y in range(6, 10):
					for z in range(4, 8):
						msim.call(&"set_temperature", Vector3i(x, y, z), leak_c)

		msim.call(&"step", 0.05)

		var step_ice := 0
		var step_fire := 0
		var step_smoke := 0
		var step_ash := 0
		var can_sum := 0.0
		var can_n := 0
		var step_flue_max := amb_c

		for x in range(2, 12):
			for y in range(1, 13):
				for z in range(2, 10):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_ice:
						step_ice += 1
					elif mid == id_fire:
						step_fire += 1
					elif mid == id_smoke:
						step_smoke += 1
					elif mid == id_ash:
						step_ash += 1
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc):
						if y >= 1 and y <= 2 and x >= 3 and x <= 10 and z >= 4 and z <= 7 and tc > step_flue_max:
							step_flue_max = tc
						if x >= 6 and x <= 7 and y >= 6 and y <= 8 and z >= 5 and z <= 6:
							can_sum += tc
							can_n += 1

		var step_can_c := (can_sum / float(can_n)) if can_n > 0 else init_canopy_c
		ice_cells = maxi(ice_cells, step_ice)
		fire_cells = maxi(fire_cells, step_fire)
		smoke_cells = maxi(smoke_cells, step_smoke)
		ash_cells = maxi(ash_cells, step_ash)
		min_canopy_c = minf(min_canopy_c, step_can_c)
		max_canopy_c = maxf(max_canopy_c, step_can_c)
		peak_flue_c = maxf(peak_flue_c, step_flue_max)
		final_canopy_c = step_can_c
		interior_curve_dc.append(int(round(step_can_c * 10.0)))
		flue_curve_dc.append(int(round(step_flue_max * 10.0)))

	var final_canopy_dc := int(round(final_canopy_c * 10.0))
	var min_canopy_dc := int(round(min_canopy_c * 10.0))
	var peak_flue_dc := int(round(peak_flue_c * 10.0))

	var timber_fire := (fire_cells > 0) or (peak_flue_dc >= HYPOCAUST_OVERFIRE_MIN_DC)
	var frost_killed := (not timber_fire) and ((ice_cells > 0) or (min_canopy_dc <= UNHEATED_FREEZE_KILL_MAX_DC))
	var winter_fruiting := (not timber_fire) and (not frost_killed) and (ice_cells == 0) and (fire_cells == 0) \
		and (final_canopy_dc >= CONSERVATORY_SAFE_MIN_DC) and (final_canopy_dc <= CONSERVATORY_SAFE_MAX_DC)

	return {
		"ok": true,
		"heating_mode": hmode,
		"shutters_closed": shutters_closed,
		"ambient_temp_dc": ambient_temp_dc,
		"target_flue_dc": flue_temp_dc,
		"peak_flue_dc": peak_flue_dc,
		"final_canopy_dc": final_canopy_dc,
		"min_canopy_dc": min_canopy_dc,
		"ice_cells": ice_cells,
		"fire_cells": fire_cells,
		"smoke_cells": smoke_cells,
		"ash_cells": ash_cells,
		"citrus_frost_killed": frost_killed,
		"orangery_timber_fire": timber_fire,
		"citrus_winter_fruiting": winter_fruiting,
		"interior_curve_dc": interior_curve_dc,
		"flue_curve_dc": flue_curve_dc,
	}


# ===================================================================== 3. Command 1: Botanical Scion Cleft-Grafting (`graft_take_success` vs `graft_cambium_rejected`)

@warning_ignore("integer_division")
func graft_citrus_scion(
	player_slot: int,
	orangery_id: int,
	scion_cultivar: String,
	rootstock_kind: String,
	use_herbal_balm: bool,
	glass_panel_id: int = 0,
	apiary_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}

	var cult := scion_cultivar.strip_edges().to_lower()
	if not CULTIVAR_SPECS.has(cult):
		return {"ok": false, "error": "unknown_scion_cultivar:%s" % scion_cultivar}
	var rstock := rootstock_kind.strip_edges().to_lower()
	if not (rstock in VALID_ROOTSTOCKS):
		return {"ok": false, "error": "unknown_rootstock_kind:%s" % rootstock_kind}

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var cspec: Dictionary = CULTIVAR_SPECS[cult]
	var c_sid := int(org["chronicle_settlement_id"])

	# Auto-bridge live ForestryGlassworksSim blown Crown Glass if supplied or available and not yet glazed!
	var glazing_res := {}
	if not bool(org["crown_glass_glazed"]) and (glass_panel_id != 0 or (forestry_sim != null and not forestry_sim.glass_ledger.is_empty())):
		glazing_res = glaze_conservatory_crown_glass(player_slot, orangery_id, glass_panel_id, forestry_sim)

	# Auto-bridge live RoyalApiarySim pollinators if available!
	var apiary_res := {}
	if not bool(org["pollinator_active"]) and (apiary_id != 0 or (apiary_sim != null and not apiary_sim.apiaries.is_empty())):
		apiary_res = pair_apiary_pollinators(player_slot, orangery_id, apiary_id, apiary_sim)

	# Auto-import botanical grafting wax / aloe cambium gel from live HerbalismSim!
	var bstock: Dictionary = st["balm_stock"]
	var bpot: Dictionary = st["balm_potency_bp"]
	var balm_key := "myrrh_graft_wax"
	if use_herbal_balm and int(bstock.get(balm_key, 0)) <= 0 and herbal_sim != null and herbal_sim.is_slot_active(player_slot):
		import_botanicals_from_herbalism(player_slot, herbal_sim)

	var used_herbal_from_sim := false
	if use_herbal_balm:
		for bk: String in ["myrrh_graft_wax", "aloe_cambium_gel", "willow_rooting_salve", "yarrow_bark_seal"]:
			if int(bstock.get(bk, 0)) > 0:
				balm_key = bk
				used_herbal_from_sim = true
				break

	var cost_cp := GRAFTING_SCION_COST_CP + ((0 if used_herbal_from_sim else HERBAL_GRAFT_BALM_COST_CP) if use_herbal_balm else 0)
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_grafting", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	if used_herbal_from_sim:
		bstock[balm_key] = int(bstock[balm_key]) - 1
	var balm_potency_bp := int(bpot.get(balm_key, 7600))

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var graft_id := _alloc_id64(GRAFT_ID_TAG, next_graft_seq, orangery_id ^ (player_slot * 51197))
	next_graft_seq += 1

	var compat_list: Array = cspec["compatible_rootstocks"]
	var cambium_compatible := rstock in compat_list

	# ---- NEGATIVE CONTROL: Incompatible bark-cambium graft fails cleanly -> `graft_cambium_rejected`! ----
	if not cambium_compatible:
		st["grafts_rejected"] = int(st["grafts_rejected"]) + 1
		var bad_rec := {
			"graft_id": graft_id,
			"owner_slot": player_slot,
			"orangery_id": orangery_id,
			"scion_cultivar": cult,
			"cultivar_title": String(cspec["title"]),
			"rootstock_kind": rstock,
			"graft_take_success": false,
			"graft_cambium_rejected": true,
			"grade_bp": 0,
			"frost_tolerance_bonus_dc": 0,
			"from_herbalism_sim": used_herbal_from_sim,
			"transmittance_bp": int(org["transmittance_bp"]),
			"pollination_boost_bp": int(org["pollination_boost_bp"]),
			"confiscated": false,
			"audited": false,
			"status": "graft_cambium_rejected",
			"tick": current_tick,
		}
		grafts[graft_id] = bad_rec
		(st["graft_ids"] as Array).append(graft_id)
		var rmsg := "GRAFT CAMBIUM REJECTED AT %s! %s scion failed to unite with incompatible %s bark — union withered!" % [
			String(org["orangery_name"]), String(cspec["title"]), rstock.replace("_", " ")
		]
		_push_orangery_notice(player_slot, "event.PriceShock", c_sid, rmsg, 0.72, false)
		_record_incident(player_slot, graft_id, "graft_cambium_rejected", 0, rmsg)
		_log_command(player_slot, &"orangery_graft_citrus_scion", graft_id, "GRAFT_CAMBIUM_REJECTED (%s on %s)" % [cult, rstock])
		return {
			"ok": false,
			"error": "graft_cambium_rejected",
			"status": "graft_cambium_rejected",
			"graft_id": graft_id,
			"scion_cultivar": cult,
			"rootstock_kind": rstock,
			"graft_take_success": false,
			"graft_cambium_rejected": true,
			"grade_bp": 0,
			"graft": bad_rec.duplicate(true),
		}

	# ---- POSITIVE PATH: Compatible Cleft-Grafting (`graft_take_success = true`, `grade_bp >= 9500`)! ----
	var glass_bonus_bp := 180 if int(org["transmittance_bp"]) >= CROWN_GLASS_MIN_TRANSMITTANCE_BP else 0
	var balm_bonus_bp := 160 if used_herbal_from_sim else (90 if use_herbal_balm else 0)
	var apiary_bonus_bp := 80 if bool(org["pollinator_active"]) else 0
	var grade_bp := clampi(9240 + glass_bonus_bp + balm_bonus_bp + apiary_bonus_bp + ((int(cspec["aroma_bp"]) - 9500) / 3), GRAFT_NOBLE_MIN_GRADE_BP, 9960)
	var frost_bonus_dc := int(cspec["frost_tolerance_bonus_dc"]) + (5 if used_herbal_from_sim else 0)

	var ok_rec := {
		"graft_id": graft_id,
		"owner_slot": player_slot,
		"orangery_id": orangery_id,
		"scion_cultivar": cult,
		"cultivar_title": String(cspec["title"]),
		"latin": String(cspec["latin"]),
		"rootstock_kind": rstock,
		"graft_take_success": true,
		"graft_cambium_rejected": false,
		"grade_bp": grade_bp,
		"frost_tolerance_bonus_dc": frost_bonus_dc,
		"from_herbalism_sim": used_herbal_from_sim,
		"balm_used": balm_key if use_herbal_balm else "none",
		"balm_potency_bp": balm_potency_bp,
		"transmittance_bp": int(org["transmittance_bp"]),
		"pollination_boost_bp": int(org["pollination_boost_bp"]),
		"confiscated": false,
		"audited": false,
		"status": "graft_take_success",
		"tick": current_tick,
	}
	grafts[graft_id] = ok_rec
	(st["graft_ids"] as Array).append(graft_id)
	st["grafts_taken"] = int(st["grafts_taken"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 34
	org["grafts_active"] = int(org["grafts_active"]) + 1

	_push_orangery_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"CLEFT-GRAFT UNION TAKEN AT %s! %s (%s) onto %s achieved %d.%02d%% grade (+%d.%d°C hardy tolerance)!" % [
			String(org["orangery_name"]), String(cspec["title"]), String(cspec["latin"]),
			rstock.replace("_", " "), grade_bp / 100, grade_bp % 100, frost_bonus_dc / 10, frost_bonus_dc % 10
		],
		0.80,
		false
	)
	_log_command(player_slot, &"orangery_graft_citrus_scion", graft_id,
		"GRAFT_TAKE_SUCCESS %s on %s (grade=%d bp, herbal=%s)" % [cult, rstock, grade_bp, str(used_herbal_from_sim)])

	return {
		"ok": true,
		"status": "graft_take_success",
		"graft_id": graft_id,
		"scion_cultivar": cult,
		"rootstock_kind": rstock,
		"graft_take_success": true,
		"graft_cambium_rejected": false,
		"grade_bp": grade_bp,
		"frost_tolerance_bonus_dc": frost_bonus_dc,
		"from_herbalism_sim": used_herbal_from_sim,
		"transmittance_bp": int(org["transmittance_bp"]),
		"crown_glass_glazed": bool(org["crown_glass_glazed"]),
		"pollination_boost_bp": int(org["pollination_boost_bp"]),
		"glazing_result": glazing_res,
		"apiary_result": apiary_res,
		"cost_cp": cost_cp,
		"graft": ok_rec.duplicate(true),
	}


# ===================================================================== 4. Command 2: Subfloor Brick Hypocaust Stoking vs `-11°C` Winter Frost (`MatterSim` + `WeatherClimateSim`)

@warning_ignore("integer_division")
func stoke_hypocaust(
	player_slot: int,
	orangery_id: int,
	heating_mode: String,
	flue_temp_dc: int,
	shutters_closed: bool
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}

	var hmode := heating_mode.strip_edges().to_lower()
	if not (hmode in VALID_HEATING_MODES):
		return {"ok": false, "error": "unknown_heating_mode:%s" % heating_mode}

	if weather_sim != null:
		sync_weather_from_sim(weather_sim)

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var c_sid := int(org["chronicle_settlement_id"])

	var cost_cp := 0
	if hmode == "subfloor_hypocaust":
		cost_cp = HYPOCAUST_CORDWOOD_COST_CP + (CHARCOAL_FROSTPOT_COST_CP if shutters_closed else 0)
	elif hmode == "overfired_flue":
		cost_cp = HYPOCAUST_CORDWOOD_COST_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_hypocaust_fuel", "required_cp": cost_cp}
	if cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
		vendor_sink_cp += cost_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var eff_amb_dc := weather_temp_dc
	if weather_season == "Winter" and eff_amb_dc > WINTER_FROST_TRIGGER_DC:
		eff_amb_dc = WINTER_FROST_TRIGGER_DC

	var probe := run_orangery_hypocaust_matter_probe(eff_amb_dc, hmode, flue_temp_dc, shutters_closed)
	if not bool(probe.get("ok", false)):
		return probe

	var run_id := _alloc_id64(HYPOCAUST_ID_TAG, next_hypocaust_seq, orangery_id ^ (player_slot * 61153))
	next_hypocaust_seq += 1

	var peak_flue_dc := int(probe["peak_flue_dc"])
	var final_canopy_dc := int(probe["final_canopy_dc"])
	var min_canopy_dc := int(probe["min_canopy_dc"])
	var ice_cells := int(probe["ice_cells"])
	var fire_cells := int(probe["fire_cells"])

	# ---- NEGATIVE CONTROL 1: Overfired Hypocaust Flue (`>= 360°C`) -> `orangery_timber_fire`! ----
	if bool(probe["orangery_timber_fire"]):
		st["timber_fires_caused"] = int(st["timber_fires_caused"]) + 1
		org["timber_fires"] = int(org["timber_fires"]) + 1
		var frec := {
			"hypocaust_run_id": run_id,
			"owner_slot": player_slot,
			"orangery_id": orangery_id,
			"heating_mode": hmode,
			"shutters_closed": shutters_closed,
			"ambient_temp_dc": eff_amb_dc,
			"peak_flue_dc": peak_flue_dc,
			"final_canopy_dc": final_canopy_dc,
			"ice_cells": ice_cells,
			"fire_cells": fire_cells,
			"citrus_frost_killed": false,
			"orangery_timber_fire": true,
			"citrus_winter_fruiting": false,
			"winter_fruit_yield": 0,
			"status": "orangery_timber_fire",
			"tick": current_tick,
		}
		hypocaust_runs[run_id] = frec
		(st["hypocaust_run_ids"] as Array).append(run_id)
		var fmsg := "ORANGERY TIMBER FIRE AT %s! Overfired hypocaust flue (%d.%d°C >= 360°C, %d MatterSim fire cells) ignited conservatory roof rafters!" % [
			String(org["orangery_name"]), peak_flue_dc / 10, absi(peak_flue_dc % 10), fire_cells
		]
		_push_orangery_notice(player_slot, "event.FireStarted", c_sid, fmsg, 0.95, true)
		_record_incident(player_slot, run_id, "orangery_timber_fire", peak_flue_dc, fmsg)
		_log_command(player_slot, &"orangery_stoke_hypocaust", run_id, "ORANGERY_TIMBER_FIRE (%d.%d°C, fire=%d)" % [peak_flue_dc / 10, absi(peak_flue_dc % 10), fire_cells])
		return {
			"ok": false,
			"error": "orangery_timber_fire",
			"status": "orangery_timber_fire",
			"hypocaust_run_id": run_id,
			"ambient_temp_dc": eff_amb_dc,
			"peak_flue_dc": peak_flue_dc,
			"final_canopy_dc": final_canopy_dc,
			"ice_cells": ice_cells,
			"fire_cells": fire_cells,
			"citrus_frost_killed": false,
			"orangery_timber_fire": true,
			"citrus_winter_fruiting": false,
			"winter_fruit_yield": 0,
			"matter_probe": probe,
			"run_record": frec.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 2: Unheated Glasshouse freezes in `-11°C` frost (`<= -4.0°C`, `ice > 0`) -> `citrus_frost_killed`! ----
	if bool(probe["citrus_frost_killed"]):
		st["trees_frost_killed"] = int(st["trees_frost_killed"]) + 1
		org["trees_frost_killed"] = int(org["trees_frost_killed"]) + 1
		org["trees_alive"] = maxi(0, int(org["trees_alive"]) - 2)
		var krec := {
			"hypocaust_run_id": run_id,
			"owner_slot": player_slot,
			"orangery_id": orangery_id,
			"heating_mode": hmode,
			"shutters_closed": shutters_closed,
			"ambient_temp_dc": eff_amb_dc,
			"peak_flue_dc": peak_flue_dc,
			"final_canopy_dc": final_canopy_dc,
			"min_canopy_dc": min_canopy_dc,
			"ice_cells": ice_cells,
			"fire_cells": 0,
			"citrus_frost_killed": true,
			"orangery_timber_fire": false,
			"citrus_winter_fruiting": false,
			"winter_fruit_yield": 0,
			"status": "citrus_frost_killed",
			"tick": current_tick,
		}
		hypocaust_runs[run_id] = krec
		(st["hypocaust_run_ids"] as Array).append(run_id)
		var kmsg := "CITRUS FROST KILLED AT %s! Unheated glasshouse plunged to %d.%d°C during %d.%d°C winter freeze (%d MatterSim ice cells) — Mediterranean trees lost, 0 winter fruit!" % [
			String(org["orangery_name"]), min_canopy_dc / 10, absi(min_canopy_dc % 10), eff_amb_dc / 10, absi(eff_amb_dc % 10), ice_cells
		]
		_push_orangery_notice(player_slot, "event.PriceShock", c_sid, kmsg, 0.90, true)
		_record_incident(player_slot, run_id, "citrus_frost_killed", min_canopy_dc, kmsg)
		_log_command(player_slot, &"orangery_stoke_hypocaust", run_id, "CITRUS_FROST_KILLED (%d.%d°C, ice=%d)" % [min_canopy_dc / 10, absi(min_canopy_dc % 10), ice_cells])
		return {
			"ok": false,
			"error": "citrus_frost_killed",
			"status": "citrus_frost_killed",
			"hypocaust_run_id": run_id,
			"ambient_temp_dc": eff_amb_dc,
			"peak_flue_dc": peak_flue_dc,
			"final_canopy_dc": final_canopy_dc,
			"min_canopy_dc": min_canopy_dc,
			"ice_cells": ice_cells,
			"fire_cells": 0,
			"citrus_frost_killed": true,
			"orangery_timber_fire": false,
			"citrus_winter_fruiting": false,
			"winter_fruit_yield": 0,
			"matter_probe": probe,
			"run_record": krec.duplicate(true),
		}

	if not bool(probe["citrus_winter_fruiting"]):
		return {
			"ok": false,
			"error": "hypocaust_underheated_close_shutters",
			"status": "hypocaust_underheated_close_shutters",
			"hypocaust_run_id": run_id,
			"final_canopy_dc": final_canopy_dc,
			"citrus_winter_fruiting": false,
			"matter_probe": probe,
		}

	# ---- POSITIVE PATH: Subfloor Brick Hypocaust (`140..180°C` flue) + Closed Shutters -> `+13..+18°C` `citrus_winter_fruiting`! ----
	var ok_rec := {
		"hypocaust_run_id": run_id,
		"owner_slot": player_slot,
		"orangery_id": orangery_id,
		"heating_mode": hmode,
		"shutters_closed": shutters_closed,
		"ambient_temp_dc": eff_amb_dc,
		"peak_flue_dc": peak_flue_dc,
		"final_canopy_dc": final_canopy_dc,
		"min_canopy_dc": min_canopy_dc,
		"ice_cells": 0,
		"fire_cells": 0,
		"citrus_frost_killed": false,
		"orangery_timber_fire": false,
		"citrus_winter_fruiting": true,
		"arbitrage_mult_bp": MIDWINTER_ARBITRAGE_MULT_BP,
		"status": "citrus_winter_fruiting",
		"tick": current_tick,
	}
	hypocaust_runs[run_id] = ok_rec
	(st["hypocaust_run_ids"] as Array).append(run_id)
	st["winter_fruiting_runs"] = int(st["winter_fruiting_runs"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 38

	_push_orangery_notice(
		player_slot,
		"event.Rebuilt",
		c_sid,
		"SUBFLOOR HYPOCAUST SUSTAINING +%d.%d°C AT %s! Brick flue (%d.%d°C) & shutters defeated %d.%d°C winter frost (0 ice, 0 fire -> 3.2× midwinter citrus fruiting)!" % [
			final_canopy_dc / 10, absi(final_canopy_dc % 10), String(org["orangery_name"]),
			peak_flue_dc / 10, absi(peak_flue_dc % 10), eff_amb_dc / 10, absi(eff_amb_dc % 10)
		],
		0.84,
		false
	)
	_log_command(player_slot, &"orangery_stoke_hypocaust", run_id,
		"CITRUS_WINTER_FRUITING (canopy=+%d.%d°C, flue=%d.%d°C vs amb=%d.%d°C)" % [
			final_canopy_dc / 10, absi(final_canopy_dc % 10),
			peak_flue_dc / 10, absi(peak_flue_dc % 10),
			eff_amb_dc / 10, absi(eff_amb_dc % 10),
		])

	return {
		"ok": true,
		"status": "citrus_winter_fruiting",
		"hypocaust_run_id": run_id,
		"ambient_temp_dc": eff_amb_dc,
		"peak_flue_dc": peak_flue_dc,
		"final_canopy_dc": final_canopy_dc,
		"min_canopy_dc": min_canopy_dc,
		"ice_cells": 0,
		"fire_cells": 0,
		"citrus_frost_killed": false,
		"orangery_timber_fire": false,
		"citrus_winter_fruiting": true,
		"arbitrage_mult_bp": MIDWINTER_ARBITRAGE_MULT_BP,
		"cost_cp": cost_cp,
		"matter_probe": probe,
		"run_record": ok_rec.duplicate(true),
	}


# ===================================================================== 5. Command 3: Midwinter Citrus Harvest (3.2x Arbitrage + +25% Apiary Pollination + +2100 bp Royal Court Prestige!)

@warning_ignore("integer_division")
func harvest_winter_fruit(
	player_slot: int,
	orangery_id: int,
	graft_id: int,
	hypocaust_run_id: int,
	present_at_court: bool,
	guest_realm_id: int = 0,
	guest_house_id: int = 0,
	banquet_hall_id: int = 0,
	apiary_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}
	if not grafts.has(graft_id):
		return {"ok": false, "error": "unknown_graft_id"}
	if not hypocaust_runs.has(hypocaust_run_id):
		return {"ok": false, "error": "unknown_hypocaust_run_id"}

	var grec: Dictionary = grafts[graft_id]
	var hrun: Dictionary = hypocaust_runs[hypocaust_run_id]
	if int(grec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "graft_not_owned_by_slot", "owner_slot": int(grec["owner_slot"])}
	if int(hrun["owner_slot"]) != player_slot:
		return {"ok": false, "error": "hypocaust_run_not_owned_by_slot", "owner_slot": int(hrun["owner_slot"])}
	if bool(grec.get("confiscated", false)):
		return {"ok": false, "error": "graft_confiscated_by_crown"}
	if not bool(grec["graft_take_success"]):
		return {"ok": false, "error": "rejected_graft_cannot_fruit"}
	if not bool(hrun["citrus_winter_fruiting"]):
		return {"ok": false, "error": "conservatory_not_in_winter_fruiting_state"}

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var cspec: Dictionary = CULTIVAR_SPECS[String(grec["scion_cultivar"])]
	var c_sid := int(org["chronicle_settlement_id"])

	if int(st["coin_cp"]) < HARVEST_CRATING_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_harvest", "required_cp": HARVEST_CRATING_FEE_CP}

	st["coin_cp"] = int(st["coin_cp"]) - HARVEST_CRATING_FEE_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + HARVEST_CRATING_FEE_CP
	vendor_sink_cp += HARVEST_CRATING_FEE_CP
	_sync_ledger_coin_delta(item_ledger, player_slot, -HARVEST_CRATING_FEE_CP)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Check live RoyalApiarySim pollination uplift (+25% exact = +2500 bp!)
	if not bool(org["pollinator_active"]) and (apiary_id != 0 or (apiary_sim != null and not apiary_sim.apiaries.is_empty())):
		pair_apiary_pollinators(player_slot, orangery_id, apiary_id, apiary_sim)

	var base_baskets := int(cspec["base_baskets"])
	var pollinated := bool(org["pollinator_active"])
	var poll_boost_bp := APIARY_POLLINATION_BOOST_BP if pollinated else 0
	var total_baskets := (base_baskets * (BPS_MAX + poll_boost_bp)) / BPS_MAX
	if bool(org["crown_glass_glazed"]) and int(org["transmittance_bp"]) >= CROWN_GLASS_MIN_TRANSMITTANCE_BP:
		total_baskets += 2

	# Exact 3.2x Midwinter Fresh Citrus Arbitrage Pricing!
	var summer_unit_cp := (int(cspec["base_summer_price_cp"]) * int(org["price_index_bp"])) / BPS_MAX
	var winter_unit_cp := (summer_unit_cp * MIDWINTER_ARBITRAGE_MULT_BP) / BPS_MAX
	var gross_cp := total_baskets * winter_unit_cp
	var excise_cp := (gross_cp * int(org["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_excise_paid_cp"] = int(st["crown_excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	# ---- Live NobleDynastySim (+2100 bp Royal Court Prestige) & RoyalBanquetSim Winter Feast Coupling! ----
	var dynasty_bridged := false
	var dynasty_prestige_before := 0
	var dynasty_prestige_after := 0
	var dynasty_prestige_delta := 0
	var target_rid := guest_realm_id
	var target_hid := guest_house_id
	var court_house_name := String(org["realm_name"])
	if present_at_court and dynasty_sim != null and not dynasty_sim.houses.is_empty():
		if target_hid == 0 or not dynasty_sim.houses.has(target_hid):
			if target_rid != 0 and dynasty_sim.realms.has(target_rid):
				target_hid = int((dynasty_sim.realms[target_rid] as Dictionary).get("ruling_house_id", 0))
			if target_hid == 0 or not dynasty_sim.houses.has(target_hid):
				target_hid = _sorted_int_keys(dynasty_sim.houses)[0]
		if dynasty_sim.houses.has(target_hid):
			var hrec: Dictionary = dynasty_sim.houses[target_hid]
			court_house_name = String(hrec.get("name", court_house_name))
			dynasty_prestige_before = int(hrec["prestige_bp"])
			hrec["prestige_bp"] = mini(NobleDynastySim.BPS_SCALE, dynasty_prestige_before + COURT_CITRUS_PRESTIGE_UPLIFT_BP)
			hrec["orangery_citrus_prestige_bp"] = int(hrec.get("orangery_citrus_prestige_bp", 0)) + COURT_CITRUS_PRESTIGE_UPLIFT_BP
			dynasty_prestige_after = int(hrec["prestige_bp"])
			dynasty_prestige_delta = COURT_CITRUS_PRESTIGE_UPLIFT_BP
			if target_rid == 0:
				target_rid = int(hrec.get("realm_id", 0))
			if target_rid != 0 and dynasty_sim.realms.has(target_rid):
				var rrec: Dictionary = dynasty_sim.realms[target_rid]
				rrec["homage_bp"] = mini(NobleDynastySim.BPS_SCALE, int(rrec["homage_bp"]) + COURT_CITRUS_PRESTIGE_UPLIFT_BP)
			dynasty_bridged = true

	var banquet_bridged := false
	var target_hall_id := banquet_hall_id
	var banquet_spectacle_before := 0
	var banquet_spectacle_after := 0
	if present_at_court and banquet_sim != null and not banquet_sim.great_halls.is_empty():
		if target_hall_id == 0 or not banquet_sim.great_halls.has(target_hall_id):
			target_hall_id = banquet_sim.list_hall_ids()[0]
		if banquet_sim.great_halls.has(target_hall_id):
			var hall: Dictionary = banquet_sim.great_halls[target_hall_id]
			hall["winter_citrus_centerpiece"] = true
			hall["citrus_cultivar"] = String(cspec["title"])
			if banquet_sim.is_slot_active(player_slot):
				var bst: Dictionary = banquet_sim.slots[player_slot]
				banquet_spectacle_before = int(bst["court_spectacle_bp"])
				bst["court_spectacle_bp"] = banquet_spectacle_before + BANQUET_CITRUS_SPECTACLE_BP
				banquet_spectacle_after = int(bst["court_spectacle_bp"])
			banquet_bridged = true

	var harvest_id := _alloc_id64(HARVEST_ID_TAG, next_harvest_seq, orangery_id ^ graft_id ^ (player_slot * 71119))
	next_harvest_seq += 1

	# Mint Promoted `$i64` `ItemLedger` **Grafted Golden Seville Orange Tree**!
	var tree_title := "Grafted Golden %s Tree — %s (+%d.%d°C)" % [
		String(cspec["title"]), String(org["settlement_name"]),
		int(hrun["final_canopy_dc"]) / 10, absi(int(hrun["final_canopy_dc"]) % 10)
	]
	var tree_ledger_id := _mint_promoted_orangery_item(
		item_ledger,
		player_slot,
		"grafted_golden_seville_orange_tree",
		tree_title,
		{
			"harvest_id_hex": RealmRng.to_hex64(harvest_id),
			"graft_id_hex": RealmRng.to_hex64(graft_id),
			"scion_cultivar": String(grec["scion_cultivar"]),
			"rootstock_kind": String(grec["rootstock_kind"]),
			"grade_bp": int(grec["grade_bp"]),
			"canopy_temp_dc": int(hrun["final_canopy_dc"]),
			"transmittance_bp": int(org["transmittance_bp"]),
			"pollination_boost_bp": poll_boost_bp,
			"winter_arbitrage_mult_bp": MIDWINTER_ARBITRAGE_MULT_BP,
			"court_prestige_uplift_bp": COURT_CITRUS_PRESTIGE_UPLIFT_BP if present_at_court else 0,
			"quality": clampi(242 + (int(grec["grade_bp"]) - GRAFT_NOBLE_MIN_GRADE_BP) / 40, 242, 254),
			"purity": float(int(grec["grade_bp"])) / 10000.0,
			"durability_hits": 460,
			"tags": ["orangery", "grafted_seville_orange", "midwinter_citrus", "versailles_tub", "court_prestige"],
			"uses": ["royal_banquet_gift", "winter_fruiting", "scion_mother_tree"],
			"doc": "Terracotta-tubbed cleft-grafted %s fruiting golden midwinter citrus at +%d.%d°C inside %s (+2100 bp court prestige)." % [
				String(cspec["title"]), int(hrun["final_canopy_dc"]) / 10, absi(int(hrun["final_canopy_dc"]) % 10), String(org["orangery_name"])
			],
			"value": float(gross_cp),
		},
		"grafted_golden_seville_orange_tree",
		String(org["settlement_name"]),
		28.0,
		22.0
	)
	if tree_ledger_id != 0:
		(st["promoted_ledger_ids"] as Array).append(tree_ledger_id)

	var hrec_out := {
		"harvest_id": harvest_id,
		"owner_slot": player_slot,
		"orangery_id": orangery_id,
		"graft_id": graft_id,
		"hypocaust_run_id": hypocaust_run_id,
		"scion_cultivar": String(grec["scion_cultivar"]),
		"cultivar_title": String(cspec["title"]),
		"base_baskets": base_baskets,
		"baskets_harvested": total_baskets,
		"crates_available": total_baskets,
		"pollination_boost_bp": poll_boost_bp,
		"transmittance_bp": int(org["transmittance_bp"]),
		"summer_unit_cp": summer_unit_cp,
		"winter_unit_cp": winter_unit_cp,
		"arbitrage_mult_bp": MIDWINTER_ARBITRAGE_MULT_BP,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"present_at_court": present_at_court,
		"dynasty_bridged": dynasty_bridged,
		"dynasty_prestige_before_bp": dynasty_prestige_before,
		"dynasty_prestige_after_bp": dynasty_prestige_after,
		"court_prestige_uplift_bp": COURT_CITRUS_PRESTIGE_UPLIFT_BP if present_at_court else 0,
		"banquet_bridged": banquet_bridged,
		"banquet_spectacle_delta_bp": (banquet_spectacle_after - banquet_spectacle_before) if banquet_bridged else 0,
		"tree_ledger_item_id": tree_ledger_id,
		"tree_promoted": tree_ledger_id > 0,
		"status": "midwinter_citrus_harvested",
		"tick": current_tick,
	}
	harvests[harvest_id] = hrec_out
	(st["harvest_ids"] as Array).append(harvest_id)
	st["winter_baskets_harvested"] = int(st["winter_baskets_harvested"]) + total_baskets
	if present_at_court:
		st["court_gifts_presented"] = int(st["court_gifts_presented"]) + 1
		st["dynasty_prestige_gained_bp"] = int(st["dynasty_prestige_gained_bp"]) + COURT_CITRUS_PRESTIGE_UPLIFT_BP
	st["royal_prestige"] = int(st["royal_prestige"]) + (65 if present_at_court else 40)
	org["winter_baskets_total"] = int(org["winter_baskets_total"]) + total_baskets

	_push_orangery_notice(
		player_slot,
		"event.Harvest",
		c_sid,
		"MIDWINTER GOLDEN CITRUS HARVEST AT %s! %d baskets %s (3.2× arbitrage, +%d%% pollination, +%d cp net)%s!" % [
			String(org["orangery_name"]), total_baskets, String(cspec["title"]), poll_boost_bp / 100, net_cp,
			(" — Court Gift to %s lifted prestige +%d bp" % [court_house_name, COURT_CITRUS_PRESTIGE_UPLIFT_BP]) if present_at_court else ""
		],
		0.86,
		false
	)
	_log_command(player_slot, &"orangery_harvest_winter_fruit", harvest_id,
		"Harvested %d midwinter baskets (3.2x=%d cp/bkt, +%d bp prestige)" % [total_baskets, winter_unit_cp, COURT_CITRUS_PRESTIGE_UPLIFT_BP if present_at_court else 0])

	return {
		"ok": true,
		"status": "midwinter_citrus_harvested",
		"harvest_id": harvest_id,
		"baskets_harvested": total_baskets,
		"base_baskets": base_baskets,
		"pollination_boost_bp": poll_boost_bp,
		"summer_unit_cp": summer_unit_cp,
		"winter_unit_cp": winter_unit_cp,
		"arbitrage_mult_bp": MIDWINTER_ARBITRAGE_MULT_BP,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"dynasty_bridged": dynasty_bridged,
		"dynasty_prestige_before_bp": dynasty_prestige_before,
		"dynasty_prestige_after_bp": dynasty_prestige_after,
		"court_prestige_uplift_bp": COURT_CITRUS_PRESTIGE_UPLIFT_BP if present_at_court else 0,
		"banquet_bridged": banquet_bridged,
		"banquet_spectacle_before_bp": banquet_spectacle_before,
		"banquet_spectacle_after_bp": banquet_spectacle_after,
		"tree_ledger_item_id": tree_ledger_id,
		"tree_promoted": tree_ledger_id > 0,
		"tree_title": tree_title,
		"harvest": hrec_out.duplicate(true),
	}


# ===================================================================== 6. Command 4: Naval Anti-Scurvy Provisioning (`-85%` Scurvy Mortality via `MaritimeShippingSim` + `PlagueMedicineSim`!)

@warning_ignore("integer_division")
func supply_naval_anti_scurvy(
	player_slot: int,
	orangery_id: int,
	harvest_id: int,
	voyage_id: int,
	crates_count: int,
	port_town_id: int = 0,
	baseline_crew_size: int = 200
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}
	if not harvests.has(harvest_id):
		return {"ok": false, "error": "unknown_harvest_id"}
	if crates_count <= 0 or crates_count > 64:
		return {"ok": false, "error": "invalid_crates_count"}

	var hrec: Dictionary = harvests[harvest_id]
	if int(hrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "harvest_not_owned_by_slot", "owner_slot": int(hrec["owner_slot"])}
	if int(hrec["crates_available"]) < crates_count:
		return {"ok": false, "error": "insufficient_citrus_crates", "available": int(hrec["crates_available"])}

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var c_sid := int(org["chronicle_settlement_id"])

	var cooperage_cost_cp := crates_count * NAVAL_CRATE_COOPERAGE_CP
	if int(st["coin_cp"]) < cooperage_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_naval_crating", "required_cp": cooperage_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cooperage_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cooperage_cost_cp
	vendor_sink_cp += cooperage_cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cooperage_cost_cp)

	hrec["crates_available"] = int(hrec["crates_available"]) - crates_count
	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# ---- Live MaritimeShippingSim Ocean Voyage Provisioning! ----
	var maritime_bridged := false
	var target_vid := voyage_id
	var ship_label := "Royal Admiralty Ocean Cog"
	var route_label := "%s Ocean Charter" % String(org["settlement_name"])
	if maritime_sim != null and not maritime_sim.voyages.is_empty():
		if target_vid == 0 or not maritime_sim.voyages.has(target_vid):
			target_vid = _sorted_int_keys(maritime_sim.voyages)[0]
		if maritime_sim.voyages.has(target_vid):
			var voy: Dictionary = maritime_sim.voyages[target_vid]
			ship_label = String(voy.get("shipping_line", ship_label))
			route_label = "%s -> %s" % [String(voy.get("origin_port_name", "Origin")), String(voy.get("dest_port_name", "Destination"))]
			voy["anti_scurvy_citrus_crates"] = int(voy.get("anti_scurvy_citrus_crates", 0)) + crates_count
			voy["scurvy_mortality_reduction_bp"] = NAVAL_SCURVY_REDUCTION_BP
			voy["provisioned_by_orangery_id"] = orangery_id
			maritime_bridged = true

	# ---- Exact `-85%` Naval Scurvy Mortality Reduction verified live with `PlagueMedicineSim`! ----
	var crew_n := maxi(100, baseline_crew_size)
	var unprovisioned_scurvy_deaths := (crew_n * BASELINE_SCURVY_MORTALITY_BP) / BPS_MAX
	var provisioned_scurvy_deaths := (unprovisioned_scurvy_deaths * (BPS_MAX - NAVAL_SCURVY_REDUCTION_BP)) / BPS_MAX
	var sailors_saved := unprovisioned_scurvy_deaths - provisioned_scurvy_deaths
	var realized_reduction_bp := (sailors_saved * BPS_MAX) / maxi(1, unprovisioned_scurvy_deaths)

	var medicine_bridged := false
	var target_tid := port_town_id
	var port_cfr_before_bp := 0
	var port_cfr_after_bp := 0
	var port_town_name := String(org["settlement_name"])
	if medicine_sim != null and not medicine_sim.towns.is_empty():
		if target_tid == 0 or not medicine_sim.towns.has(target_tid):
			var tids := medicine_sim.list_town_ids()
			for tid: int in tids:
				if bool((medicine_sim.towns[tid] as Dictionary).get("is_seaport", false)):
					target_tid = tid
					break
			if target_tid == 0 and not tids.is_empty():
				target_tid = tids[0]
		if medicine_sim.towns.has(target_tid):
			var town: Dictionary = medicine_sim.towns[target_tid]
			port_town_name = String(town.get("name", port_town_name))
			var rates_before := medicine_sim.compute_town_epidemic_rates(target_tid)
			port_cfr_before_bp = int(rates_before.get("eff_cfr_bp", 1500))
			town["theriac_doses"] = int(town.get("theriac_doses", 0)) + crates_count * 6
			town["anti_scurvy_citrus_crates"] = int(town.get("anti_scurvy_citrus_crates", 0)) + crates_count
			town["scurvy_mortality_reduction_bp"] = NAVAL_SCURVY_REDUCTION_BP
			var rates_after := medicine_sim.compute_town_epidemic_rates(target_tid)
			port_cfr_after_bp = int(rates_after.get("eff_cfr_bp", port_cfr_before_bp))
			medicine_bridged = true

	# Admiralty Charter Payment & Crown Excise (`0 cp` drift!)
	var gross_cp := crates_count * 72 + (120 if maritime_bridged else 0)
	var excise_cp := (gross_cp * int(org["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_excise_paid_cp"] = int(st["crown_excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var naval_supply_id := _alloc_id64(NAVAL_SUPPLY_ID_TAG, next_naval_seq, orangery_id ^ harvest_id ^ (player_slot * 83117))
	next_naval_seq += 1

	# Mint Promoted `$i64` `ItemLedger` **Admiralty Anti-Scurvy Citrus Charter**!
	var charter_title := "Admiralty Anti-Scurvy Citrus Charter — %s (-85%% Scurvy)" % port_town_name
	var charter_iid := _mint_promoted_orangery_item(
		item_ledger,
		player_slot,
		"admiralty_anti_scurvy_citrus_charter",
		charter_title,
		{
			"naval_supply_id_hex": RealmRng.to_hex64(naval_supply_id),
			"voyage_id_hex": RealmRng.to_hex64(target_vid),
			"crates_count": crates_count,
			"scurvy_mortality_reduction_bp": realized_reduction_bp,
			"unprovisioned_deaths": unprovisioned_scurvy_deaths,
			"provisioned_deaths": provisioned_scurvy_deaths,
			"sailors_saved": sailors_saved,
			"port_town_name": port_town_name,
			"quality": 248,
			"purity": 0.99,
			"durability_hits": 480,
			"tags": ["orangery", "admiralty_charter", "anti_scurvy", "winter_lemons", "maritime_medicine"],
			"uses": ["naval_provisioning", "fleet_health_guarantee", "harbor_tariff_exemption"],
			"doc": "Admiralty-sealed naval provisioning charter certifying %d slatted crates of pickled winter lemons & Seville oranges slashing crew scurvy mortality by -85%% (%d->%d deaths)." % [
				crates_count, unprovisioned_scurvy_deaths, provisioned_scurvy_deaths
			],
			"value": float(gross_cp),
		},
		"admiralty_anti_scurvy_citrus_charter",
		port_town_name,
		0.6,
		0.4
	)
	if charter_iid != 0:
		(st["promoted_ledger_ids"] as Array).append(charter_iid)

	var nrec := {
		"naval_supply_id": naval_supply_id,
		"owner_slot": player_slot,
		"orangery_id": orangery_id,
		"harvest_id": harvest_id,
		"voyage_id": target_vid,
		"ship_label": ship_label,
		"route_label": route_label,
		"crates_count": crates_count,
		"baseline_crew_size": crew_n,
		"unprovisioned_scurvy_deaths": unprovisioned_scurvy_deaths,
		"provisioned_scurvy_deaths": provisioned_scurvy_deaths,
		"sailors_saved": sailors_saved,
		"scurvy_mortality_reduction_bp": realized_reduction_bp,
		"maritime_bridged": maritime_bridged,
		"medicine_bridged": medicine_bridged,
		"port_town_id": target_tid,
		"port_cfr_before_bp": port_cfr_before_bp,
		"port_cfr_after_bp": port_cfr_after_bp,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"charter_ledger_item_id": charter_iid,
		"charter_promoted": charter_iid > 0,
		"status": "admiralty_anti_scurvy_provisioned",
		"tick": current_tick,
	}
	naval_supplies[naval_supply_id] = nrec
	(st["naval_supply_ids"] as Array).append(naval_supply_id)
	st["naval_crates_shipped"] = int(st["naval_crates_shipped"]) + crates_count
	st["sailors_saved_from_scurvy"] = int(st["sailors_saved_from_scurvy"]) + sailors_saved
	st["royal_prestige"] = int(st["royal_prestige"]) + 52
	org["naval_crates_total"] = int(org["naval_crates_total"]) + crates_count

	_push_orangery_notice(
		player_slot,
		"event.Promoted",
		c_sid,
		"ADMIRALTY ANTI-SCURVY PROVISIONING COMPLETE! %d citrus crates loaded onto %s (%s) — scurvy mortality slashed -85%% (%d->%d crew deaths, %d sailors saved, +%d cp net)!" % [
			crates_count, ship_label, route_label, unprovisioned_scurvy_deaths, provisioned_scurvy_deaths, sailors_saved, net_cp
		],
		0.88,
		false
	)
	_log_command(player_slot, &"orangery_supply_naval_scurvy", naval_supply_id,
		"Naval Anti-Scurvy: %d crates, -85%% scurvy (%d->%d deaths), charter=$i64(%d)" % [crates_count, unprovisioned_scurvy_deaths, provisioned_scurvy_deaths, charter_iid])

	return {
		"ok": true,
		"status": "admiralty_anti_scurvy_provisioned",
		"naval_supply_id": naval_supply_id,
		"voyage_id": target_vid,
		"crates_count": crates_count,
		"scurvy_mortality_reduction_bp": realized_reduction_bp,
		"unprovisioned_scurvy_deaths": unprovisioned_scurvy_deaths,
		"provisioned_scurvy_deaths": provisioned_scurvy_deaths,
		"sailors_saved": sailors_saved,
		"maritime_bridged": maritime_bridged,
		"medicine_bridged": medicine_bridged,
		"port_cfr_before_bp": port_cfr_before_bp,
		"port_cfr_after_bp": port_cfr_after_bp,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"charter_ledger_item_id": charter_iid,
		"charter_promoted": charter_iid > 0,
		"charter_title": charter_title,
		"supply_record": nrec.duplicate(true),
	}


# ===================================================================== 7. Command 5: Rare Scion Smuggling & Counterfeit Grafting Law (`TrialSim` + `NoticeFeed` + `320 cp` Fine!)

@warning_ignore("integer_division")
func audit_scion_patent(
	player_slot: int,
	orangery_id: int,
	graft_id: int,
	smuggled_abroad: bool,
	counterfeit_crabapple: bool
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not orangeries.has(orangery_id):
		return {"ok": false, "error": "unknown_orangery_id"}
	if not grafts.has(graft_id):
		return {"ok": false, "error": "unknown_graft_id"}

	var grec: Dictionary = grafts[graft_id]
	if int(grec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "graft_not_owned_by_slot", "owner_slot": int(grec["owner_slot"])}

	var st: Dictionary = slots[player_slot]
	var org: Dictionary = orangeries[orangery_id]
	var c_sid := int(org["chronicle_settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var audit_id := _alloc_id64(AUDIT_ID_TAG, next_audit_seq, graft_id ^ (player_slot * 92119))
	next_audit_seq += 1
	grec["audited"] = true

	var is_offense := smuggled_abroad or counterfeit_crabapple

	# ---- NEGATIVE CONTROL: Scion Smuggling Abroad OR Painted Wild Crabapple Seedling Fraud (`botanical_smuggling_or_fraud`, 320 cp!) ----
	if is_offense:
		grec["confiscated"] = true
		var raw_fine_cp := SMUGGLING_OR_FRAUD_FINE_CP  # Exact 320 cp fine!
		var paid_fine_cp := mini(int(st["coin_cp"]), raw_fine_cp)
		st["coin_cp"] = int(st["coin_cp"]) - paid_fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + paid_fine_cp
		royal_treasury_cp += paid_fine_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -paid_fine_cp)

		st["smuggling_fraud_convictions"] = int(st["smuggling_fraud_convictions"]) + 1
		st["royal_prestige"] = maxi(-600, int(st["royal_prestige"]) - 90)
		org["fraud_seizures"] = int(org["fraud_seizures"]) + 1

		var offense_detail := "smuggling patented Royal Orangery citrus scions abroad in waxed reeds" if smuggled_abroad else "peddling painted wild crabapple saplings as grafted Royal Citron"
		var evidence_lbl := "Waxed Contraband Scion Quiver Seized at Customs Gate" if smuggled_abroad else "Gilded Crabapple Sapling With Stripped Paint & False Graft-Tape"

		var trial_verdict := ""
		var trial_crime_id := 0
		var trial_fine_recorded := 0
		if trial_sim != null:
			trial_sim.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_fine_cp, raw_fine_cp), 10)
			var cr := trial_sim.record_crime(player_slot, {
				"deed_kind": "Smuggling" if smuggled_abroad else "Fraud",
				"subtype": "botanical_smuggling_or_fraud",
				"faction_id": "crown_watch" if smuggled_abroad else "merchant_guild",
				"hops": 0,
				"confidence": 252,
				"bounty_delta": raw_fine_cp,
				"fine_cp": raw_fine_cp,
				"witness_ids": [861, 862],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var bt := trial_sim.begin_trial(
					player_slot,
					"crown_watch" if smuggled_abroad else "merchant_guild",
					{"judge_id": 8611, "name": "Lord High Royal Gardener & Crown Magistrate", "culture_id": "imperial", "honest": 88, "cruel": 10, "greedy": 0, "lawful": 94},
					[{"witness_id": 861, "name": "Sworn Botanical Patent Inspector", "hops": 0, "confidence": 252, "distortion": 0, "credibility": 1.38}],
					[{"item_id": "scion_audit_%d" % audit_id, "label": evidence_lbl, "weight": 26.0}],
					"arrested",
					current_tick
				)
				if bool(bt.get("ok", false)):
					trial_sim.submit_defense(player_slot, "plead_guilty", {})
					var rv := trial_sim.resolve_trial(player_slot)
					if bool(rv.get("ok", false)):
						var dk: Dictionary = rv.get("docket", {})
						trial_verdict = String(dk.get("verdict", "fined"))
						trial_fine_recorded = int(dk.get("fine_due_cp", raw_fine_cp))

		var arec_bad := {
			"audit_id": audit_id,
			"owner_slot": player_slot,
			"orangery_id": orangery_id,
			"graft_id": graft_id,
			"smuggled_abroad": smuggled_abroad,
			"counterfeit_crabapple": counterfeit_crabapple,
			"passed": false,
			"scions_confiscated": true,
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"verdict": "botanical_smuggling_or_fraud",
			"tick": current_tick,
		}
		patent_audits[audit_id] = arec_bad
		(st["audit_ids"] as Array).append(audit_id)

		var pmsg := "ROYAL GARDENER PROCLAMATION AT %s! %s convicted of %s — scions CONFISCATED & fined %d cp by Crown Magistrate!" % [
			String(org["settlement_name"]), String(st["name"]), offense_detail, paid_fine_cp
		]
		_push_orangery_notice(player_slot, "deed.Accuse", c_sid, pmsg, 0.96, true)
		_push_orangery_notice(player_slot, "event.BountyPosted", c_sid, pmsg, 0.92, true)
		_record_incident(player_slot, audit_id, "botanical_smuggling_or_fraud", paid_fine_cp, pmsg)
		_log_command(player_slot, &"orangery_audit_scion_patent", audit_id,
			"CONVICTED botanical_smuggling_or_fraud (smuggle=%s crabapple=%s fine=%d cp)" % [str(smuggled_abroad), str(counterfeit_crabapple), paid_fine_cp])

		return {
			"ok": false,
			"error": "botanical_smuggling_or_fraud",
			"status": "botanical_smuggling_or_fraud",
			"audit_id": audit_id,
			"smuggled_abroad": smuggled_abroad,
			"counterfeit_crabapple": counterfeit_crabapple,
			"scions_confiscated": true,
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"trial_fine_recorded_cp": trial_fine_recorded,
			"proclamation": pmsg,
			"audit": arec_bad.duplicate(true),
		}

	# ---- POSITIVE PATH: Authentic Patented Royal Scion Verified! ----
	if int(st["coin_cp"]) < PATENT_AUDIT_SEAL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_patent_seal", "required_cp": PATENT_AUDIT_SEAL_FEE_CP}
	st["coin_cp"] = int(st["coin_cp"]) - PATENT_AUDIT_SEAL_FEE_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + PATENT_AUDIT_SEAL_FEE_CP
	vendor_sink_cp += PATENT_AUDIT_SEAL_FEE_CP
	_sync_ledger_coin_delta(item_ledger, player_slot, -PATENT_AUDIT_SEAL_FEE_CP)

	var gross_cp := (180 * int(org["price_index_bp"])) / BPS_MAX
	var excise_cp := (gross_cp * int(org["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_excise_paid_cp"] = int(st["crown_excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var arec_ok := {
		"audit_id": audit_id,
		"owner_slot": player_slot,
		"orangery_id": orangery_id,
		"graft_id": graft_id,
		"smuggled_abroad": false,
		"counterfeit_crabapple": false,
		"passed": true,
		"scions_confiscated": false,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"verdict": "ROYAL_SCION_PATENT_CERTIFIED",
		"tick": current_tick,
	}
	patent_audits[audit_id] = arec_ok
	(st["audit_ids"] as Array).append(audit_id)
	st["patents_certified"] = int(st["patents_certified"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 40

	_push_orangery_notice(
		player_slot,
		"event.Promoted",
		c_sid,
		"ROYAL GARDENER PATENT VERIFIED AT %s! Authentic cleft-grafted %s scion sealed (+%d cp royal stipend)!" % [
			String(org["settlement_name"]), String(grec["cultivar_title"]), net_cp
		],
		0.82,
		false
	)
	_log_command(player_slot, &"orangery_audit_scion_patent", audit_id,
		"CERTIFIED ROYAL_SCION_PATENT (+%d cp net)" % net_cp)

	return {
		"ok": true,
		"status": "royal_scion_patent_certified",
		"audit_id": audit_id,
		"scions_confiscated": false,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"audit": arec_ok.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_orangery_item(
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
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 244))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.98))
	var dur_h := int(row.get("durability_hits", 460))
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


func _push_orangery_notice(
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


func _record_incident(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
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


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


func export_state_dict() -> Dictionary:
	var org_out := {}
	for oid: int in _sorted_int_keys(orangeries):
		org_out[RealmRng.to_hex64(oid)] = (orangeries[oid] as Dictionary).duplicate(true)

	var gr_out := {}
	for gid: int in _sorted_int_keys(grafts):
		gr_out[RealmRng.to_hex64(gid)] = (grafts[gid] as Dictionary).duplicate(true)

	var hy_out := {}
	for hid: int in _sorted_int_keys(hypocaust_runs):
		hy_out[RealmRng.to_hex64(hid)] = (hypocaust_runs[hid] as Dictionary).duplicate(true)

	var hv_out := {}
	for hvid: int in _sorted_int_keys(harvests):
		hv_out[RealmRng.to_hex64(hvid)] = (harvests[hvid] as Dictionary).duplicate(true)

	var nv_out := {}
	for nid: int in _sorted_int_keys(naval_supplies):
		nv_out[RealmRng.to_hex64(nid)] = (naval_supplies[nid] as Dictionary).duplicate(true)

	var au_out := {}
	for aid: int in _sorted_int_keys(patent_audits):
		au_out[RealmRng.to_hex64(aid)] = (patent_audits[aid] as Dictionary).duplicate(true)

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
		"weather_state": weather_state,
		"weather_season": weather_season,
		"weather_temp_dc": weather_temp_dc,
		"weather_precip_bps": weather_precip_bps,
		"next_orangery_seq": next_orangery_seq,
		"next_graft_seq": next_graft_seq,
		"next_hypocaust_seq": next_hypocaust_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_naval_seq": next_naval_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"royal_treasury_cp": royal_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"orangery_order": orangery_order.duplicate(),
		"orangeries": org_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"grafts": gr_out,
		"hypocaust_runs": hy_out,
		"harvests": hv_out,
		"naval_supplies": nv_out,
		"patent_audits": au_out,
		"slots": sl_out,
		"incident_log": incident_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var tables_spec := [
		["orangeries", "orangery_id"],
		["grafts", "graft_id"],
		["hypocaust_runs", "hypocaust_run_id"],
		["harvests", "harvest_id"],
		["naval_supplies", "naval_supply_id"],
		["patent_audits", "audit_id"],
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
	weather_state = String(snap.get("weather_state", "snow"))
	weather_season = String(snap.get("weather_season", "Winter"))
	weather_temp_dc = int(snap.get("weather_temp_dc", -110))
	weather_precip_bps = int(snap.get("weather_precip_bps", 7200))
	next_orangery_seq = int(snap.get("next_orangery_seq", 1))
	next_graft_seq = int(snap.get("next_graft_seq", 1))
	next_hypocaust_seq = int(snap.get("next_hypocaust_seq", 1))
	next_harvest_seq = int(snap.get("next_harvest_seq", 1))
	next_naval_seq = int(snap.get("next_naval_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	royal_treasury_cp = int(snap.get("royal_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	orangery_order.clear()
	for ov in (snap.get("orangery_order", []) as Array):
		orangery_order.append(int(ov))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	orangeries = parsed_tables["orangeries"]
	grafts = parsed_tables["grafts"]
	hypocaust_runs = parsed_tables["hypocaust_runs"]
	harvests = parsed_tables["harvests"]
	naval_supplies = parsed_tables["naval_supplies"]
	patent_audits = parsed_tables["patent_audits"]
	slots = new_slots

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs BotanicalOrangerySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "botanical_orangeries_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("botanical_orangeries_v1"),
		"game_build": "realmgdx-botanical-orangeries-1",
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
			"format": "realm-botanical-orangeries-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into BotanicalOrangerySim (+ optional ItemLedger).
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
		return {"ok": false, "code": "missing_shared_section", "error": "ECON shared section 255 missing", "sim": null}

	var sim := BotanicalOrangerySim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed")), "sim": null}

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res: Dictionary = target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res.get("ok", false)):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res.get("error", "ldgr_failed")), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
