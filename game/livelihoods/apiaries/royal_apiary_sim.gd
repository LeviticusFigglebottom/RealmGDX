class_name RoyalApiarySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Royal Apiaries, Stone Bee-Boles, Spiced Metheglin Meadery,
## Swarm-Tanging Common Law & Pollination Ecology Engine natively inside
## `game/livelihoods/apiaries/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Honey-Flora Anchoring & Pollination Ecology:
##       * Anchors real Chronicle abbey gardens, sunlit clover meadows, purple highland heather moors,
##         and south-facing royal limestone terraces (`clover_white_honey`, `linden_blossom_honey`,
##         `wild_heather_amber`, `lavender_court_honey`) with 100% Rule-of-Tincture `HeraldryGenerator`
##         Royal Bee-Master arms.
##       * Active healthy hives boost adjacent live `ViticultureSim` / orchard pollination yields by
##         exact **`+22%`** (`+2200 bp`) and supply virgin golden honeycomb beeswax directly into live
##         `ChandlersPerfumerySim` (`0`-soot Paschal church taper grade!).
##   - Live C++ `MatterSim` Bee-Smoker, Winter Bee-Boles & Copper Metheglin Kettle (`WeatherClimateSim`):
##       * Gentle Herb Bee-Smoker (`120..175°C`, e.g. `145°C`): emits live `MatterSim` cool smoke cells
##         calming guard bees for non-destructive extraction (`hive_calmed_harvest = true`, `0` colony loss);
##         blasting hot coals (`>= 420°C`) sets the dry woven straw skep ablaze (`skep_fire_lost = true`)!
##       * Winter Overwintering (`-9°C` winter frost via live `WeatherClimateSim` + `MatterSim`): exposed
##         outdoor meadow skeps freeze dead (`winter_colony_frozen = true`, `ice_cells > 0`), whereas
##         recessed South-Facing Limestone Bee-Bole Alcoves packed with dry rye-straw keep brood warmth
##         viable (`overwinter_survived = true`, `ice_cells == 0`)!
##       * Spiced Metheglin & Melomel Brewing (`72..82°C`, e.g. `76°C`): gentle copper-kettle skimming +
##         live `HerbalismSim` rosemary/thyme/meadowsweet/clove infusion ferments into royal aged
##         **Spiced Metheglin** (`metheglin_grade_bp >= 9500`), boosting live `MonasticAbbeySim` piety &
##         patronage (`+400 bp`), whereas overheating `>= 140°C` ruins the must (`burnt_mead_ruined`)!
##   - Medieval Swarm-Tanging Common Law & Honey-Fraud / Bee-Tree Poaching Assays (`TrialSim` + `NoticeFeed`):
##       * Tanging Pursuit: ringing a brass basin while keeping a fleeing May swarm in continuous sight
##         lawfully reclaims the swarm even on a neighbor's estate (`swarm_reclaimed_by_tanging = true`,
##         `0` trespass fine!); losing sight surrenders ownership (`swarm_ferae_naturae_lost`).
##       * Negative Control: cutting honey with boiled turnip-syrup/flour/water OR poaching a Royal Forest
##         marked bee-tree triggers `adulterated_honey_or_poaching`, exact **`280 cp` fine** + confiscation +
##         live `TrialSim` conviction + `NoticeFeed` Ale-Conner Proclamation!
##       * Mints promoted `$i64` `ItemLedger` **Aged Royal Metheglin Cask**, **Royal Bee-Master Skep Patent**,
##         and **Virgin Heather Comb Tribute** with exact `0 cp` copper-pence conservation!
##   - 5 Slot-Scoped `CommandOps` (`CommandBus` + `GameSession`/`PlayerSlots` compatible), strict 2P Co-op
##     isolation (`0` leakage), lossless `$i64` `export_state_dict()` / `import_state_dict()` & SaveGame
##     Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-apiaries/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Pollination Ecology & Abbey / Chandlery Coupling Constants (pure fixed-point integers!)
const POLLINATION_YIELD_BOOST_BP := 2200      # Exact +22% (+2200 bp) pollination uplift to adjacent orchards & vineyards!
const ABBEY_MEADERY_PIETY_DELTA_BP := 400     # +400 bp MonasticAbbeySim piety & Paschal wax/mead patronage boost
const ABBEY_GOODWILL_DELTA_BP := 350          # +350 bp abbey settlement goodwill lift
const VIRGIN_COMB_WAX_WHITENESS_BP := 9200    # Virgin golden cappings wax transferred to ChandlersPerfumerySim (altar grade!)

## Live C++ MatterSim Thermal Thresholds (deci-°C: 10 dc = 1.0°C)
const SMOKER_MIN_DC := 1200                   # 120.0°C lower gentle herb bee-smoker band
const SMOKER_MAX_DC := 1750                   # 175.0°C upper gentle herb bee-smoker band
const SMOKER_IDEAL_DC := 1450                 # 145.0°C ideal cool aromatic herb smoke
const SMOKER_SKEP_FIRE_DC := 4200             # >= 420.0°C hot coals -> sets straw skep ablaze (`skep_fire_lost`)!

const WINTER_FROST_TRIGGER_DC := -90          # -9.0°C winter blizzard threshold (WeatherClimateSim + MatterSim)
const BROOD_FREEZE_DC := 0                    # <= 0.0°C brood core freezes dead (`winter_colony_frozen`)
const BROOD_SAFE_MIN_DC := 80                 # >= 8.0°C recessed Limestone Bee-Bole survives winter!

const MEAD_COLD_REJECT_DC := 650              # < 65.0°C fails clarification (`must_too_cold_unclarified`)
const MEAD_MIN_DC := 720                      # 72.0°C lower copper metheglin kettle simmer window
const MEAD_MAX_DC := 820                      # 82.0°C upper copper metheglin kettle simmer window
const MEAD_IDEAL_DC := 760                    # 76.0°C ideal gentle metheglin must skimming
const MEAD_BURNT_RUIN_DC := 1400              # >= 140.0°C scorches honey sugars -> `burnt_mead_ruined`!
const METHEGLIN_ROYAL_GRADE_BP := 9500        # >= 9500 bp royal aged Spiced Metheglin certification threshold

## Exact Copper-Pence Accounting Constants (0 cp drift!)
const SMOKER_HERB_FUEL_CP := 14
const COMB_FRAME_EXTRACTION_CP := 6
const BEE_BOLE_STRAW_PACK_CP := 18
const MEAD_KETTLE_FUEL_CP := 20
const MEAD_SPICE_PURCHASE_CP := 16
const ASSAY_SEAL_FEE_CP := 12
const TANGING_BASIN_UPKEEP_CP := 0            # Lawful common-law tanging pursuit carries 0 trespass fine!
const FRAUD_OR_POACHING_FINE_CP := 280        # Exact 280 cp fine for honey adulteration or Royal Forest bee-tree poaching!
const ROYAL_EXCISE_BASE_BP := 500             # 5.00% Royal Bee-Master Crown Excise

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const APIARY_ID_TAG := 0x71 << 56
const HARVEST_ID_TAG := 0x72 << 56
const OVERWINTER_ID_TAG := 0x73 << 56
const MEAD_BATCH_ID_TAG := 0x74 << 56
const SWARM_CASE_ID_TAG := 0x75 << 56
const ASSAY_ID_TAG := 0x76 << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const APIARY_COMMANDS := [
	[&"apiary_tend_or_smoke_skep", CommandOps.Route.SIM, ["apiary_id", "smoker_temp_dc", "smoker_mode", "comb_frames"], {
		"apiary_id": TYPE_INT, "smoker_temp_dc": TYPE_INT, "smoker_mode": TYPE_STRING, "comb_frames": TYPE_INT,
	}],
	[&"apiary_overwinter_hives", CommandOps.Route.SIM, ["apiary_id", "shelter_mode", "straw_packed"], {
		"apiary_id": TYPE_INT, "shelter_mode": TYPE_STRING, "straw_packed": TYPE_BOOL,
	}],
	[&"apiary_brew_metheglin", CommandOps.Route.SIM, ["apiary_id", "honey_batch_id", "spice_herb_id", "kettle_temp_dc", "abbey_id"], {
		"apiary_id": TYPE_INT, "honey_batch_id": TYPE_INT, "spice_herb_id": TYPE_STRING, "kettle_temp_dc": TYPE_INT, "abbey_id": TYPE_INT,
	}],
	[&"apiary_tang_fleeing_swarm", CommandOps.Route.SIM, ["apiary_id", "basin_tanged", "continuous_sight", "neighbor_estate_name"], {
		"apiary_id": TYPE_INT, "basin_tanged": TYPE_BOOL, "continuous_sight": TYPE_BOOL, "neighbor_estate_name": TYPE_STRING,
	}],
	[&"apiary_assay_honey_purity", CommandOps.Route.SIM, ["apiary_id", "honey_batch_id", "adulterant_kind", "royal_forest_poached"], {
		"apiary_id": TYPE_INT, "honey_batch_id": TYPE_INT, "adulterant_kind": TYPE_STRING, "royal_forest_poached": TYPE_BOOL,
	}],
]

## 4 Authentic Medieval Honey Flora Terroirs anchored onto live Chronicle settlements
const HONEY_FLORA_ORDER: Array[String] = [
	"clover_white_honey",
	"linden_blossom_honey",
	"wild_heather_amber",
	"lavender_court_honey",
]

const HONEY_FLORA_SPECS := {
	"clover_white_honey": {
		"id": "clover_white_honey",
		"title": "Sunlit White Clover Meadow Apiary",
		"honey_label": "Sunlit Clover White Honey",
		"biome_id": "temperate_meadow",
		"base_value_per_frame_cp": 28,
		"aroma_bp": 9450,
		"wax_ratio_pct": 38,
		"diorama_id": "straw_skep_and_heather_apiary_meadow",
		"preferred_charge": "star",
	},
	"linden_blossom_honey": {
		"id": "linden_blossom_honey",
		"title": "Abbey Cloister Linden-Blossom Yard",
		"honey_label": "Abbey Linden Blossom Honey",
		"biome_id": "blossom_vale",
		"base_value_per_frame_cp": 31,
		"aroma_bp": 9600,
		"wax_ratio_pct": 40,
		"diorama_id": "limestone_bee_bole_garden_wall",
		"preferred_charge": "oak",
	},
	"wild_heather_amber": {
		"id": "wild_heather_amber",
		"title": "Highland Purple Heather Moor Apiary",
		"honey_label": "Wild Heather Amber Comb Honey",
		"biome_id": "highland_moor",
		"base_value_per_frame_cp": 34,
		"aroma_bp": 9750,
		"wax_ratio_pct": 42,
		"diorama_id": "straw_skep_and_heather_apiary_meadow",
		"preferred_charge": "star",
	},
	"lavender_court_honey": {
		"id": "lavender_court_honey",
		"title": "Royal Limestone Bee-Bole Lavender Wall",
		"honey_label": "Royal Court Lavender Honey",
		"biome_id": "chalk_downs",
		"base_value_per_frame_cp": 36,
		"aroma_bp": 9820,
		"wax_ratio_pct": 44,
		"diorama_id": "limestone_bee_bole_garden_wall",
		"preferred_charge": "crown",
	},
}

## Authentic Medieval Metheglin Spice Infusions bridged directly to live `HerbalismSim` flora!
const METHEGLIN_SPICE_ORDER: Array[String] = [
	"rosemary",
	"thyme",
	"meadowsweet",
	"clove_spice",
]

const METHEGLIN_SPICE_SPECS := {
	"rosemary": {
		"id": "rosemary",
		"label": "Abbey Rosemary Sprigs",
		"mead_title": "Aged Royal Rosemary Metheglin Cask",
		"grade_bonus_bp": 320,
		"base_cask_value_cp": 310,
	},
	"thyme": {
		"id": "thyme",
		"label": "Wild Highland Thyme",
		"mead_title": "Aged Royal Thyme Metheglin Cask",
		"grade_bonus_bp": 340,
		"base_cask_value_cp": 320,
	},
	"meadowsweet": {
		"id": "meadowsweet",
		"label": "Golden Meadowsweet Blossoms",
		"mead_title": "Aged Royal Meadowsweet Metheglin Cask",
		"grade_bonus_bp": 380,
		"base_cask_value_cp": 340,
	},
	"clove_spice": {
		"id": "clove_spice",
		"label": "Eastern Clove & Amber Resin",
		"mead_title": "Aged Royal Spiced Clove Metheglin Cask",
		"grade_bonus_bp": 410,
		"base_cask_value_cp": 365,
	},
}

## Direct botanical mapping from live `HerbalismSim` species -> Metheglin Spices!
const BOTANY_TO_METHEGLIN_SPICE := {
	"evergreen_yarrow": "rosemary",
	"feverfew": "thyme",
	"sunbloom": "meadowsweet",
	"myrrh_resin": "clove_spice",
	"marsh_nightshade": "meadowsweet",
	"frostleaf": "thyme",
}

const VALID_SMOKER_MODES: Array[String] = ["gentle_herb", "hot_coals", "unlit_cold"]
const VALID_SHELTER_MODES: Array[String] = ["limestone_bee_bole", "exposed_meadow"]
const VALID_ADULTERANTS: Array[String] = ["none", "turnip_syrup", "wheat_flour", "watered_must"]

## Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats! Losslessly persisted!)
var world_seed: int = 8401
var current_tick: int = 1440 * 10
var current_year: int = 118
var current_day: int = 10

var weather_state: String = "clear"
var weather_season: String = "Summer"
var weather_temp_dc: int = 230
var weather_precip_bps: int = 0

var next_apiary_seq: int = 1
var next_harvest_seq: int = 1
var next_overwinter_seq: int = 1
var next_mead_seq: int = 1
var next_swarm_seq: int = 1
var next_assay_seq: int = 1
var next_event_seq: int = 1

var royal_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"apiary_count": 0,
	"realm_count": 0,
}

var apiaries: Dictionary = {}              # int ($i64) apiary_id -> Anchored Royal Apiary Yard
var apiary_order: Array[int] = []          # Deterministic ordered apiary IDs
var chronicle_realms: Array[Dictionary] = []
var honey_batches: Dictionary = {}         # int ($i64) harvest_id -> Extracted Honey & Virgin Wax Record
var overwinter_logs: Dictionary = {}       # int ($i64) overwinter_id -> Winter Bee-Bole vs Freeze Record
var mead_batches: Dictionary = {}          # int ($i64) mead_batch_id -> Spiced Metheglin Kettle Record
var swarm_cases: Dictionary = {}           # int ($i64) swarm_case_id -> Tanging Common-Law Record
var assay_records: Dictionary = {}         # int ($i64) assay_id -> Ale-Conner Purity & Poaching Docket
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot State
var incident_log: Array[Dictionary] = []   # Skep fires, winter freezes, burnt must, fraud & poaching
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var herbal_sim: HerbalismSim = null
var viticulture_sim: ViticultureSim = null
var chandlers_sim: ChandlersPerfumerySim = null
var abbey_sim: MonasticAbbeySim = null
var trial_sim: TrialSim = null
var player_slots: PlayerSlots = null


func _init(p_world_seed: int = 8401, p_tick: int = 1440 * 10, p_year: int = 118) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in APIARY_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_weather_sim: WeatherClimateSim = null,
	p_herbal_sim: HerbalismSim = null,
	p_viticulture_sim: ViticultureSim = null,
	p_chandlers_sim: ChandlersPerfumerySim = null,
	p_abbey_sim: MonasticAbbeySim = null,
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
	if p_herbal_sim != null:
		herbal_sim = p_herbal_sim
	if p_viticulture_sim != null:
		viticulture_sim = p_viticulture_sim
	if p_chandlers_sim != null:
		chandlers_sim = p_chandlers_sim
	if p_abbey_sim != null:
		abbey_sim = p_abbey_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_player_slots != null:
		player_slots = p_player_slots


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


func _alloc_id64(tag: int, seq: int, salt: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt ^ (seq * 65537), RealmRng.STREAM_ECO_PRODUCTION, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle & Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 5000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "BeeMaster_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	var spice_stock := {}
	var spice_pot := {}
	for sid: String in METHEGLIN_SPICE_ORDER:
		spice_stock[sid] = 0
		spice_pot[sid] = 7600

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"spice_stock": spice_stock,
		"spice_potency_bp": spice_pot,
		"hives_active": 4,
		"bee_boles_built": 4,
		"harvest_ids": [],                # Array[int] ($i64)
		"overwinter_ids": [],             # Array[int] ($i64)
		"mead_batch_ids": [],             # Array[int] ($i64)
		"swarm_case_ids": [],             # Array[int] ($i64)
		"assay_ids": [],                  # Array[int] ($i64)
		"promoted_ledger_ids": [],        # Array[int] ($i64 ItemLedger promoted IDs)
		"calmed_harvests": 0,
		"skep_fires_lost": 0,
		"overwinters_survived": 0,
		"colonies_frozen": 0,
		"metheglin_casks_brewed": 0,
		"burnt_meads_ruined": 0,
		"swarms_reclaimed_tanging": 0,
		"swarms_lost_ferae_naturae": 0,
		"pure_assays_certified": 0,
		"fraud_or_poaching_convictions": 0,
		"virgin_wax_supplied_lbs": 0,
		"orchards_pollinated": 0,
		"pollination_boost_bp": 0,
		"royal_prestige": 0,
		"fines_paid_cp": 0,
		"excise_paid_cp": 0,
		"vendor_spent_cp": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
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


func get_apiary(apiary_id: int) -> Dictionary:
	if not apiaries.has(apiary_id):
		return {}
	return (apiaries[apiary_id] as Dictionary).duplicate(true)


func get_apiary_by_flora(flora_kind: String) -> Dictionary:
	for aid: int in apiary_order:
		var ad: Dictionary = apiaries[aid]
		if String(ad["flora_kind"]) == flora_kind:
			return ad.duplicate(true)
	return {}


func list_apiary_ids() -> Array[int]:
	return apiary_order.duplicate()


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
		sum_excise_and_fines += int(st["excise_paid_cp"]) + int(st["fines_paid_cp"])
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

var last_command_results_by_slot: Dictionary = {}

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
		&"apiary_tend_or_smoke_skep":
			return tend_or_smoke_skep(
				player_slot,
				int(args["apiary_id"]),
				int(args["smoker_temp_dc"]),
				String(args["smoker_mode"]),
				int(args["comb_frames"]),
				int(args.get("pollination_appellation_id", 0)),
				int(args.get("chandlery_workshop_id", 0))
			)
		&"apiary_overwinter_hives":
			return overwinter_hives(
				player_slot,
				int(args["apiary_id"]),
				String(args["shelter_mode"]),
				bool(args["straw_packed"])
			)
		&"apiary_brew_metheglin":
			return brew_metheglin(
				player_slot,
				int(args["apiary_id"]),
				int(args["honey_batch_id"]),
				String(args["spice_herb_id"]),
				int(args["kettle_temp_dc"]),
				int(args["abbey_id"])
			)
		&"apiary_tang_fleeing_swarm":
			return tang_fleeing_swarm(
				player_slot,
				int(args["apiary_id"]),
				bool(args["basin_tanged"]),
				bool(args["continuous_sight"]),
				String(args["neighbor_estate_name"])
			)
		&"apiary_assay_honey_purity":
			return assay_honey_purity(
				player_slot,
				int(args["apiary_id"]),
				int(args["honey_batch_id"]),
				String(args["adulterant_kind"]),
				bool(args["royal_forest_poached"])
			)
		_:
			return {"ok": false, "error": "unknown_apiary_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Honey-Flora Yards, Weather & Herbalism Bridges

## Binds to a live C++ `Chronicle` world, anchoring honeybee yards across abbey gardens,
## sunlit clover meadows, purple heather moors & limestone bee-bole walls with 100% RoT arms.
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
		var rname := String(fdict.get("name", "Royal Apiary Demesne of %s" % String(sd.get("name", "Honeybrook"))))
		var cult := String(fdict.get("culture", sd.get("culture", "imperial"))).to_lower()
		if cult == "":
			cult = "imperial"
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0xBEE5, cult, {
			"entity_name": "Royal Bee-Masters of %s" % rname,
			"division": "chevron",
			"field_primary": "vert",
			"field_secondary": "purpure",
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

	apiaries.clear()
	apiary_order.clear()
	var cap := clampi(maxi(raw_setls.size(), 4), 4, 8)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i % raw_setls.size()]
		var sid := int(sd.get("id", 7101 + i))
		var sname := String(sd.get("name", "Honeybrook_%d" % sid)).strip_edges()
		if sname == "":
			sname = "Honeybrook_%d" % sid
		var tier := clampi(int(sd.get("tier", 1)), 0, 4)
		var pop := maxi(90, int(sd.get("population", sd.get("pop", 240))))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		var flora_kind: String = HONEY_FLORA_ORDER[i % HONEY_FLORA_ORDER.size()]
		var fspec: Dictionary = HONEY_FLORA_SPECS[flora_kind]
		var idx_jitter := RealmRng.draw_int_range(world_seed, sid ^ (i * 19), RealmRng.STREAM_ECO_PRICE, 91 + i, 0, -350, 850)
		var price_index_bp := clampi(10400 + tier * 350 + idx_jitter, 9400, 14600)
		var excise_bp := clampi(ROYAL_EXCISE_BASE_BP + tier * 40, 450, 850)

		var aid := _alloc_id64(APIARY_ID_TAG, next_apiary_seq, sid ^ (i * 37))
		next_apiary_seq += 1
		var apiary_title := "%s — %s" % [String(fspec["title"]), sname]
		var apiary_arms := HeraldryGenerator.generate_arms(world_seed, sid * 67 + i * 31, String(realm_rec.get("culture_id", "imperial")), {
			"entity_name": apiary_title,
			"division": "per_pale" if (i % 2 == 0) else "chevron",
			"field_primary": "vert" if (flora_kind == "clover_white_honey" or flora_kind == "linden_blossom_honey") else "purpure",
			"field_secondary": "azure" if (i % 2 == 0) else "gules",
			"charge": String(fspec["preferred_charge"]),
			"charge_tincture": "or",
			"data_dir": data_dir,
		})
		var aval := HeraldryGenerator.validate_arms(apiary_arms)

		apiaries[aid] = {
			"apiary_id": aid,
			"apiary_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"apiary_name": apiary_title,
			"tier": tier,
			"population": pop,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Royal Apiary Demesne of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"flora_kind": flora_kind,
			"honey_label": String(fspec["honey_label"]),
			"biome_id": String(fspec["biome_id"]),
			"diorama_id": String(fspec["diorama_id"]),
			"base_value_per_frame_cp": int(fspec["base_value_per_frame_cp"]),
			"aroma_bp": int(fspec["aroma_bp"]),
			"wax_ratio_pct": int(fspec["wax_ratio_pct"]),
			"price_index_bp": price_index_bp,
			"excise_bp": excise_bp,
			"arms": apiary_arms,
			"rule_of_tincture_ok": bool(aval.get("rule_of_tincture_ok", false)),
			"bee_bole_alcoves": 4,
			"pollination_active": true,
			"pollination_boost_bp": POLLINATION_YIELD_BOOST_BP,
			"total_frames_extracted": 0,
			"total_wax_pressed_lbs": 0,
			"total_metheglin_casks": 0,
			"skep_fires": 0,
			"winter_freezes": 0,
			"fraud_seizures": 0,
		}
		apiary_order.append(aid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"apiary_count": apiary_order.size(),
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"apiary_count": apiary_order.size(),
		"apiary_ids": apiary_order.duplicate(),
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


## Syncs live temperature, season & weather state from `WeatherClimateSim`.
func sync_weather_from_sim(wsim: WeatherClimateSim = null) -> Dictionary:
	var eff := wsim if wsim != null else weather_sim
	if eff == null:
		return {"ok": false, "error": "null_weather_sim"}
	var snap := eff.get_snapshot()
	weather_state = String(snap.get("weather_state", "clear")).strip_edges().to_lower()
	weather_season = String(snap.get("season", "Summer"))
	weather_temp_dc = int(snap.get("ambient_temp_dc", 220))
	weather_precip_bps = int(snap.get("precipitation_bps", 0))
	return {
		"ok": true,
		"weather_state": weather_state,
		"season": weather_season,
		"ambient_temp_dc": weather_temp_dc,
		"precipitation_bps": weather_precip_bps,
	}


## Imports genuinely foraged/dried aromatic spices directly from live `HerbalismSim` for Spiced Metheglin!
func import_spices_from_herbalism(player_slot: int, p_herbal: HerbalismSim = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff := p_herbal if p_herbal != null else herbal_sim
	if eff == null or not eff.is_slot_active(player_slot):
		return {"ok": false, "error": "herbal_slot_unavailable"}

	var hst := eff.get_slot_state(player_slot)
	var st: Dictionary = slots[player_slot]
	var sstock: Dictionary = st["spice_stock"]
	var spot: Dictionary = st["spice_potency_bp"]
	var imported := {}
	var total := 0

	for src_key: String in ["dried_herbs", "fresh_herbs"]:
		var bag: Dictionary = hst.get(src_key, {})
		for sp_id: String in _sorted_str_keys(bag):
			var rec: Dictionary = bag[sp_id]
			var qty := int(rec.get("qty", 0))
			if qty <= 0:
				continue
			var mapped := String(BOTANY_TO_METHEGLIN_SPICE.get(sp_id, ""))
			if mapped == "":
				continue
			sstock[mapped] = int(sstock.get(mapped, 0)) + qty
			var pot_bp := int(rec.get("potency_bps", rec.get("last_potency_bps", 7800)))
			spot[mapped] = maxi(int(spot.get(mapped, 7600)), pot_bp)
			imported[mapped] = int(imported.get(mapped, 0)) + qty
			total += qty

	return {
		"ok": true,
		"imported_total": total,
		"imported": imported,
		"spice_stock": sstock.duplicate(true),
		"spice_potency_bp": spot.duplicate(true),
	}


# ===================================================================== 2. Live C++ MatterSim Probes (Bee-Smoker, Winter Bee-Boles & Metheglin Copper Kettle)

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## 2A. LIVE C++ `MatterSim` Bee-Smoker Probe:
##   - `120..175°C` (`gentle_herb`, e.g. `145°C`): damp smoldering herbs inside brass bellows emit cool
##     live `MatterSim` `smoke` cells calming guard bees (`smoke_cells > 0`, `fire_cells == 0`,
##     `hive_calmed_harvest = true`, `skep_fire_lost = false`)!
##   - `>= 420°C` (`hot_coals`, e.g. `460°C`): blazing hot coals ignite the dry woven straw skep (`thatch`,
##     ignite=200°C) into live `MatterSim` `fire` & `ash` (`fire_cells > 0`, `skep_fire_lost = true`)!
@warning_ignore("integer_division")
static func run_bee_smoker_matter_probe(smoker_temp_dc: int, smoker_mode: String = "gentle_herb") -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var smode := smoker_mode.strip_edges().to_lower()
	var is_hot_fire := (smode == "hot_coals") or (smoker_temp_dc >= SMOKER_SKEP_FIRE_DC)
	var is_cold := (not is_hot_fire) and ((smode == "unlit_cold") or (smoker_temp_dc < SMOKER_MIN_DC))
	var target_c := clampf(float(smoker_temp_dc) / 10.0, 20.0, 620.0)
	if smode == "hot_coals" and target_c < 450.0:
		target_c = 460.0

	var size := Vector3i(14, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("thatch"):
		(reg.rows["thatch"] as Dictionary)["ignite"] = 210.0
	if reg.rows.has("smoke"):
		(reg.rows["smoke"] as Dictionary)["lifetime"] = 6.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 60.0, 480.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 60.0, 480.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 21.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 5.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_thatch := int(mids.get("thatch", 5))
	var id_smoke := int(mids.get("smoke", 16))
	var id_fire := int(mids.get("fire", 15))
	var id_ash := int(mids.get("ash", 13))

	# Stone apiary plinth (y=0..1) + Left Brass Herb-Smoker canister (x=2..4, y=2..5) + Right Woven Straw Skep (x=7..11, y=2..7)
	msim.call(&"paint_box", Vector3i(1, 0, 2), Vector3i(12, 1, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 4), Vector3i(4, 5, 5), id_iron, true)
	msim.call(&"paint_box", Vector3i(7, 2, 3), Vector3i(11, 7, 6), id_thatch, false)
	# Hollow brood chamber & front bee entrance facing smoker nozzle (x=7, y=2..3, z=4..5)
	msim.call(&"paint_box", Vector3i(8, 3, 4), Vector3i(10, 5, 5), 0, true)
	msim.call(&"paint_box", Vector3i(7, 2, 4), Vector3i(7, 3, 5), 0, true)

	var peak_smoker_c := 21.0
	var peak_skep_c := 21.0
	var smoke_cells := 0
	var fire_cells := 0
	var ash_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp := minf(1.0, float(step_i + 1) / 8.0)
		var cur_c := 21.0 + (target_c - 21.0) * ramp
		for y in range(2, 6):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(4, y, z), cur_c)
		if is_hot_fire and step_i >= 5:
			# Hot coals blast flame directly into dry woven straw skep wall!
			msim.call(&"paint_box", Vector3i(5, 2, 4), Vector3i(6, 4, 5), id_fire, false)
			for y in range(2, 6):
				for z in range(3, 7):
					msim.call(&"set_temperature", Vector3i(7, y, z), cur_c)
					msim.call(&"set_temperature", Vector3i(8, y, z), cur_c * 0.96)
		elif (not is_cold) and (not is_hot_fire) and step_i >= 3:
			# Gentle 145°C herb smoke puff drifts coolly through skep entrance calming guard bees (ZERO fire!)
			msim.call(&"set_cell", Vector3i(5, 3, 4), id_smoke, false)
			msim.call(&"set_cell", Vector3i(6, 3, 4), id_smoke, false)
			msim.call(&"set_cell", Vector3i(7, 3, 4), id_smoke, false)
			msim.call(&"set_cell", Vector3i(8, 4, 4), id_smoke, false)
			msim.call(&"set_temperature", Vector3i(6, 3, 4), 48.0)
			msim.call(&"set_temperature", Vector3i(7, 3, 4), 38.0)
			msim.call(&"set_temperature", Vector3i(8, 4, 4), 34.0)

		msim.call(&"step", 0.05)

		var step_sm := 0
		var step_fi := 0
		var step_as := 0
		var step_sk_max := 21.0
		var step_noz_max := 21.0
		for x in range(2, 12):
			for y in range(2, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_smoke:
						step_sm += 1
					elif mid == id_fire:
						step_fi += 1
					elif mid == id_ash:
						step_as += 1
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc):
						if x == 4 and y >= 2 and y <= 5 and tc > step_noz_max:
							step_noz_max = tc
						if x >= 7 and x <= 11 and y >= 2 and y <= 7 and tc > step_sk_max:
							step_sk_max = tc
		smoke_cells = maxi(smoke_cells, step_sm)
		fire_cells = maxi(fire_cells, step_fi)
		ash_cells = maxi(ash_cells, step_as)
		peak_smoker_c = maxf(peak_smoker_c, step_noz_max)
		peak_skep_c = maxf(peak_skep_c, step_sk_max)
		thermal_curve_dc.append(int(round(step_noz_max * 10.0)))

	var peak_smoker_dc := int(round(peak_smoker_c * 10.0))
	var peak_skep_dc := int(round(peak_skep_c * 10.0))
	var skep_fire_lost := (fire_cells > 0) or (peak_smoker_dc >= SMOKER_SKEP_FIRE_DC) or (peak_skep_dc >= 2100)
	var hive_calmed := (not skep_fire_lost) and (not is_cold) and (peak_smoker_dc >= SMOKER_MIN_DC) and (peak_smoker_dc <= SMOKER_MAX_DC + 25) and (smoke_cells > 0)

	return {
		"ok": true,
		"smoker_mode": smode,
		"target_temp_dc": smoker_temp_dc,
		"peak_smoker_dc": peak_smoker_dc,
		"peak_skep_dc": peak_skep_dc,
		"smoke_cells": smoke_cells,
		"fire_cells": fire_cells,
		"ash_cells": ash_cells,
		"hive_calmed_harvest": hive_calmed,
		"skep_fire_lost": skep_fire_lost,
		"too_cold": is_cold,
		"thermal_curve_dc": thermal_curve_dc,
	}


## 2B. LIVE C++ `MatterSim` Winter Overwintering Probe (`-9°C` Blizzard: Exposed Skep Freeze vs Limestone Bee-Bole Survival!):
##   - Exposed outdoor meadow skep in `-9.0°C` blizzard freezes brood water/nectar core into live `MatterSim` `ice`
##     (`ice_cells > 0`, `min_brood_dc <= 0`, `winter_colony_frozen = true`)!
##   - Recessed South-Facing Limestone Bee-Bole Alcove packed with dry rye-straw insulates the overwintering
##     honeybee cluster cleanly above freezing (`ice_cells == 0`, `min_brood_dc >= 80`, `overwinter_survived = true`)!
@warning_ignore("integer_division")
static func run_winter_overwinter_matter_probe(ambient_temp_dc: int, shelter_mode: String, straw_packed: bool) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var smode := shelter_mode.strip_edges().to_lower()
	var is_bole := (smode == "limestone_bee_bole") and straw_packed
	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -35.0, 25.0)

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["freeze"] = 0.0
		(reg.rows["water"] as Dictionary)["freeze_into"] = "ice"

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_thatch := int(mids.get("thatch", 5))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))

	if is_bole:
		# Thick dressed south-facing limestone Bee-Bole alcove (floor, back, left, right, vaulted lintel!)
		msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(10, 1, 10), id_stone, true)
		msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(10, 9, 2), id_stone, true)
		msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(2, 9, 10), id_stone, true)
		msim.call(&"paint_box", Vector3i(9, 2, 1), Vector3i(10, 9, 10), id_stone, true)
		msim.call(&"paint_box", Vector3i(1, 9, 1), Vector3i(10, 10, 10), id_stone, true)
		# Dry rye-straw winter insulation packing around the skep (x=3..8, y=2..8, z=3..8)
		msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(8, 8, 8), id_thatch, true)
		# Overwintering honeybee brood cluster core (`water` biological mass at x=5..6, y=4..6, z=5..6)
		msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(6, 6, 6), id_water, false)
		for x in range(1, 11):
			for y in range(0, 11):
				for z in range(1, 11):
					var p := Vector3i(x, y, z)
					if x >= 5 and x <= 6 and y >= 4 and y <= 6 and z >= 5 and z <= 6:
						msim.call(&"set_temperature", p, 17.5)
					elif x >= 3 and x <= 8 and y >= 2 and y <= 8 and z >= 3 and z <= 8:
						msim.call(&"set_temperature", p, 11.5)
					else:
						# South-facing sunlit limestone thermal mass buffers winter gale
						msim.call(&"set_temperature", p, 5.0)
	else:
		# Exposed meadow skep sitting in open wind-swept snow!
		msim.call(&"paint_box", Vector3i(3, 0, 3), Vector3i(8, 1, 8), id_stone, true)
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(7, 7, 7), id_thatch, true)
		msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(6, 6, 6), id_water, false)
		for x in range(0, 12):
			for y in range(0, 12):
				for z in range(0, 12):
					var p := Vector3i(x, y, z)
					if x >= 5 and x <= 6 and y >= 3 and y <= 6 and z >= 5 and z <= 6:
						msim.call(&"set_temperature", p, 1.5 if amb_c >= 0.0 else -1.8)
					else:
						msim.call(&"set_temperature", p, amb_c)

	var min_brood_c := 25.0
	var ice_cells := 0
	var thermal_curve_dc: Array[int] = []

	for _step_i in range(16):
		if is_bole:
			# Active bee cluster metabolic heat (~16°C) sustained safely inside rye-straw & limestone Bee-Bole!
			for x in range(5, 7):
				for y in range(4, 7):
					for z in range(5, 7):
						msim.call(&"set_temperature", Vector3i(x, y, z), 15.8)
		else:
			# Freezing -9°C winter gale penetrates exposed uninsulated meadow skep!
			if amb_c <= -2.0:
				for x in range(4, 8):
					for y in range(2, 8):
						for z in range(4, 8):
							msim.call(&"set_temperature", Vector3i(x, y, z), minf(amb_c + 1.2, -4.5))

		msim.call(&"step", 0.05)

		var step_min := 40.0
		var step_ice := 0
		for x in range(5, 7):
			for y in range(3, 7):
				for z in range(5, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_ice:
						step_ice += 1
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc < step_min:
						step_min = tc
		ice_cells = maxi(ice_cells, step_ice)
		if step_min < min_brood_c:
			min_brood_c = step_min
		thermal_curve_dc.append(int(round(step_min * 10.0)))

	var min_brood_dc := int(round(min_brood_c * 10.0))
	var winter_frozen := (ice_cells > 0) or (min_brood_dc <= BROOD_FREEZE_DC)
	var survived := (not winter_frozen) and (min_brood_dc >= BROOD_SAFE_MIN_DC)

	return {
		"ok": true,
		"shelter_mode": smode,
		"straw_packed": straw_packed,
		"ambient_temp_dc": ambient_temp_dc,
		"min_brood_dc": min_brood_dc,
		"ice_cells": ice_cells,
		"winter_colony_frozen": winter_frozen,
		"overwinter_survived": survived,
		"thermal_curve_dc": thermal_curve_dc,
	}


## 2C. LIVE C++ `MatterSim` Copper Mead Must-Kettle Probe (`72..82°C` Metheglin vs `>= 140°C` Burnt Bitter Must!):
##   - `72..82°C` (e.g., `76°C`): gentle copper kettle simmering clarifies honey-water must & infuses
##     rosemary/thyme/meadowsweet spices (`in_band = true`, `scorch_cells == 0`, `burnt_mead_ruined = false`)!
##   - `>= 140°C` (e.g., `165°C`): scorched caramelized sugars char in the dry-rimmed copper vat
##     (`scorch_cells > 0`, `burnt_mead_ruined = true`)!
@warning_ignore("integer_division")
static func run_metheglin_kettle_matter_probe(kettle_temp_dc: int) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var is_burnt := kettle_temp_dc >= MEAD_BURNT_RUIN_DC
	var is_cold := (not is_burnt) and (kettle_temp_dc < MEAD_COLD_REJECT_DC)
	var target_c := clampf(float(kettle_temp_dc) / 10.0, 20.0, 320.0)

	var size := Vector3i(12, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("water"):
		(reg.rows["water"] as Dictionary)["boil"] = 100.0
	if reg.rows.has("foliage"):
		(reg.rows["foliage"] as Dictionary)["ignite"] = 138.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 40.0, 200.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 40.0, 200.0)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_foliage := int(mids.get("foliage", 6))
	var id_smoke := int(mids.get("smoke", 16))
	var id_ash := int(mids.get("ash", 13))
	var id_fire := int(mids.get("fire", 15))
	var id_steam := int(mids.get("steam", 11))

	# Stone hearth pedestal + Riveted Copper Must-Kettle (iron conductivity model, x=3..8, y=3..7, z=3..6)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(9, 2, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), 0, true)
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(8, 7, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 7, 5), 0, true)

	if is_burnt:
		# Scorched herb & honey sugar crust on bottom of overheated copper kettle (`foliage`, ignite=138°C)
		msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 5, 5), id_foliage, false)
	else:
		# Clarifying amber honey-water must & aromatic spice infusion inside copper kettle!
		msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 6, 5), id_water, false)

	var peak_must_c := 20.0
	var scorch_cells := 0
	var steam_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp := minf(1.0, float(step_i + 1) / 9.0)
		var cur_c := 20.0 + (target_c - 20.0) * ramp
		if is_burnt and step_i >= 6:
			msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), id_fire, false)
		for x in range(3, 9):
			for z in range(3, 7):
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				if x >= 4 and x <= 7 and (z == 4 or z == 5):
					msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c)
					msim.call(&"set_temperature", Vector3i(x, 5, z), cur_c if is_burnt else cur_c * 0.99)
					if not is_burnt:
						msim.call(&"set_temperature", Vector3i(x, 6, z), cur_c * 0.98)
		msim.call(&"step", 0.05)

		var step_max := 20.0
		var step_sc := 0
		var step_st := 0
		for x in range(3, 9):
			for y in range(4, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_smoke or mid == id_ash or mid == id_fire:
						step_sc += 1
					if mid == id_steam:
						step_st += 1
					if x >= 4 and x <= 7 and y >= 4 and y <= 6 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		scorch_cells = maxi(scorch_cells, step_sc)
		steam_cells = maxi(steam_cells, step_st)
		peak_must_c = maxf(peak_must_c, step_max)
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_must_dc := int(round(peak_must_c * 10.0))
	var burnt_ruined := (peak_must_dc >= MEAD_BURNT_RUIN_DC) or (is_burnt and scorch_cells > 0)
	var in_band := (not burnt_ruined) and (not is_cold) and (peak_must_dc >= MEAD_MIN_DC) and (peak_must_dc <= MEAD_MAX_DC + 15)

	return {
		"ok": true,
		"target_temp_dc": kettle_temp_dc,
		"peak_must_dc": peak_must_dc,
		"scorch_cells": scorch_cells,
		"steam_cells": steam_cells,
		"in_band": in_band,
		"too_cold": is_cold,
		"burnt_mead_ruined": burnt_ruined,
		"thermal_curve_dc": thermal_curve_dc,
	}


# ===================================================================== 3. Command 1: Tend / Smoke Skep, Pollination (+22%) & Chandlers Virgin Beeswax Transfer!

@warning_ignore("integer_division")
func tend_or_smoke_skep(
	player_slot: int,
	apiary_id: int,
	smoker_temp_dc: int,
	smoker_mode: String,
	comb_frames: int,
	pollination_appellation_id: int = 0,
	chandlery_workshop_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not apiaries.has(apiary_id):
		return {"ok": false, "error": "unknown_apiary_id"}
	if comb_frames <= 0 or comb_frames > 40:
		return {"ok": false, "error": "invalid_comb_frames"}
	var smode := smoker_mode.strip_edges().to_lower()
	if not (smode in VALID_SMOKER_MODES):
		return {"ok": false, "error": "unknown_smoker_mode:%s" % smoker_mode}

	var st: Dictionary = slots[player_slot]
	var ap: Dictionary = apiaries[apiary_id]
	if int(st["hives_active"]) <= 0:
		return {"ok": false, "error": "no_active_colonies_in_yard"}

	var cost_cp := SMOKER_HERB_FUEL_CP + comb_frames * COMB_FRAME_EXTRACTION_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_apiary_harvest", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var c_sid := int(ap["chronicle_settlement_id"])

	var probe := run_bee_smoker_matter_probe(smoker_temp_dc, smode)
	if not bool(probe.get("ok", false)):
		return probe

	var harvest_id := _alloc_id64(HARVEST_ID_TAG, next_harvest_seq, apiary_id ^ (player_slot * 65537))
	next_harvest_seq += 1
	var peak_smoker_dc := int(probe["peak_smoker_dc"])
	var peak_skep_dc := int(probe["peak_skep_dc"])

	# ---- NEGATIVE CONTROL 1: Blasting Hot Coals (`>= 420°C`) sets woven straw skep ablaze -> `skep_fire_lost`! ----
	if bool(probe["skep_fire_lost"]) or smoker_temp_dc >= SMOKER_SKEP_FIRE_DC:
		st["skep_fires_lost"] = int(st["skep_fires_lost"]) + 1
		st["hives_active"] = maxi(0, int(st["hives_active"]) - 1)
		ap["skep_fires"] = int(ap["skep_fires"]) + 1
		var fire_rec := {
			"harvest_id": harvest_id,
			"owner_slot": player_slot,
			"apiary_id": apiary_id,
			"flora_kind": String(ap["flora_kind"]),
			"smoker_mode": smode,
			"peak_smoker_dc": peak_smoker_dc,
			"peak_skep_dc": peak_skep_dc,
			"fire_cells": int(probe["fire_cells"]),
			"smoke_cells": int(probe["smoke_cells"]),
			"hive_calmed_harvest": false,
			"skep_fire_lost": true,
			"honey_jars": 0,
			"honey_jars_available": 0,
			"virgin_wax_lbs": 0,
			"status": "skep_fire_lost",
			"tick": current_tick,
		}
		honey_batches[harvest_id] = fire_rec
		(st["harvest_ids"] as Array).append(harvest_id)
		var fmsg := "SKEP FIRE LOST AT %s! Blasting hot coals (%d.%d°C >= 420°C, %d MatterSim fire cells) ignited the woven straw skep — 1 honeybee colony destroyed!" % [
			String(ap["apiary_name"]), peak_smoker_dc / 10, absi(peak_smoker_dc % 10), int(probe["fire_cells"])
		]
		_push_apiary_notice(player_slot, "event.FireStarted", c_sid, fmsg, 0.92, true)
		_record_incident(player_slot, harvest_id, "skep_fire_lost", peak_smoker_dc, fmsg)
		_log_command(player_slot, &"apiary_tend_or_smoke_skep", harvest_id, "SKEP_FIRE_LOST (%d.%d°C, fire=%d)" % [peak_smoker_dc / 10, absi(peak_smoker_dc % 10), int(probe["fire_cells"])])
		return {
			"ok": false,
			"error": "skep_fire_lost",
			"status": "skep_fire_lost",
			"harvest_id": harvest_id,
			"hive_calmed_harvest": false,
			"skep_fire_lost": true,
			"colony_loss": 1,
			"peak_smoker_dc": peak_smoker_dc,
			"peak_skep_dc": peak_skep_dc,
			"fire_cells": int(probe["fire_cells"]),
			"matter_probe": probe,
			"batch": fire_rec.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 2: Unlit Cold Smoker (`< 120°C`) agitates guard bees! ----
	if bool(probe["too_cold"]) or not bool(probe["hive_calmed_harvest"]):
		var cmsg := "BEE-SMOKER TOO COLD AT %s (%d.%d°C < 120°C) — uncalmed guard bees drove off extraction!" % [
			String(ap["apiary_name"]), peak_smoker_dc / 10, absi(peak_smoker_dc % 10)
		]
		_record_incident(player_slot, harvest_id, "smoker_too_cold_bees_agitated", peak_smoker_dc, cmsg)
		return {
			"ok": false,
			"error": "smoker_too_cold_bees_agitated",
			"status": "smoker_too_cold_bees_agitated",
			"harvest_id": harvest_id,
			"hive_calmed_harvest": false,
			"skep_fire_lost": false,
			"peak_smoker_dc": peak_smoker_dc,
			"matter_probe": probe,
		}

	# ---- POSITIVE PATH: Gentle Herb Bee-Smoker (`120..175°C`) -> Safe Non-Destructive Extraction (0 Colony Loss)! ----
	var honey_jars := comb_frames * 2
	var virgin_wax_lbs := maxi(2, (comb_frames * int(ap["wax_ratio_pct"]) + 49) / 100)

	# 1. Live `ViticultureSim` / Orchard Pollination Ecology Boost (+22% exact = +2200 bp!)
	var vit_bridge_verified := false
	var target_app_id := pollination_appellation_id
	var vit_bouquet_before_bp := 0
	var vit_bouquet_after_bp := 0
	var pollinated_label := "Adjacent Abbey Orchards & Vineyards"
	if viticulture_sim != null and not viticulture_sim.appellations.is_empty():
		if target_app_id == 0 or not viticulture_sim.appellations.has(target_app_id):
			var aids := viticulture_sim.list_appellation_ids()
			if not aids.is_empty():
				target_app_id = aids[0]
		if viticulture_sim.appellations.has(target_app_id):
			var vapp: Dictionary = viticulture_sim.appellations[target_app_id]
			pollinated_label = String(vapp.get("clos_name", pollinated_label))
			vit_bouquet_before_bp = int(vapp["bouquet_bonus_bp"])
			if not bool(vapp.get("apiary_pollinated", false)):
				vapp["bouquet_bonus_bp"] = vit_bouquet_before_bp + POLLINATION_YIELD_BOOST_BP
				vapp["apiary_pollinated"] = true
				vapp["apiary_pollination_boost_bp"] = POLLINATION_YIELD_BOOST_BP
				vapp["pollinated_by_apiary_id"] = apiary_id
			vit_bouquet_after_bp = int(vapp["bouquet_bonus_bp"])
			vit_bridge_verified = true

	# 2. Live `ChandlersPerfumerySim` Virgin Golden Beeswax Supply (`0`-soot Paschal church taper grade!)
	var chandlers_bridge_verified := false
	var chandlers_wax_batch_id := 0
	var chandlers_ws_id := chandlery_workshop_id
	if chandlers_sim != null and chandlers_sim.is_slot_active(player_slot):
		if chandlers_ws_id == 0 or not chandlers_sim.workshops.has(chandlers_ws_id):
			var wids := chandlers_sim.list_workshop_ids()
			if not wids.is_empty():
				chandlers_ws_id = wids[0]
		if chandlers_sim.workshops.has(chandlers_ws_id):
			chandlers_wax_batch_id = chandlers_sim._alloc_id64(
				ChandlersPerfumerySim.WAX_BATCH_ID_TAG,
				chandlers_sim.next_wax_seq,
				chandlers_ws_id ^ apiary_id ^ (player_slot * 131071)
			)
			chandlers_sim.next_wax_seq += 1
			chandlers_sim.wax_batches[chandlers_wax_batch_id] = {
				"wax_batch_id": chandlers_wax_batch_id,
				"owner_slot": player_slot,
				"workshop_id": chandlers_ws_id,
				"raw_wax_lbs": virgin_wax_lbs,
				"available_lbs": virgin_wax_lbs,
				"bleach_days": 3,
				"weather_state": weather_state,
				"sun_bleach_mult_bp": 16500,
				"whiteness_bp": VIRGIN_COMB_WAX_WHITENESS_BP,
				"altar_grade": true,
				"cost_cp": 0,
				"source_apiary_id": apiary_id,
				"source_flora": String(ap["flora_kind"]),
				"created_tick": chandlers_sim.current_tick,
			}
			(chandlers_sim.slots[player_slot]["wax_batch_ids"] as Array).append(chandlers_wax_batch_id)
			chandlers_bridge_verified = true

	# 3. Exact Fixed-Point Revenue & Crown Excise (`0 cp` conservation!)
	var unit_cp := (int(ap["base_value_per_frame_cp"]) * int(ap["price_index_bp"])) / BPS_MAX
	var gross_cp := comb_frames * unit_cp + virgin_wax_lbs * 10
	var excise_cp := (gross_cp * int(ap["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["excise_paid_cp"] = int(st["excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	# Mint Promoted `$i64` `ItemLedger` **Royal Bee-Master Skep Patent** on first calm extraction!
	var patent_ledger_id := 0
	var patent_title := "Royal Bee-Master Skep Patent — %s" % String(ap["settlement_name"])
	if int(st["calmed_harvests"]) == 0:
		patent_ledger_id = _mint_promoted_apiary_item(
			item_ledger,
			player_slot,
			"royal_bee_master_skep_patent",
			patent_title,
			{
				"apiary_id_hex": RealmRng.to_hex64(apiary_id),
				"harvest_id_hex": RealmRng.to_hex64(harvest_id),
				"flora_kind": String(ap["flora_kind"]),
				"pollination_boost_bp": POLLINATION_YIELD_BOOST_BP,
				"virgin_wax_lbs": virgin_wax_lbs,
				"smoker_peak_dc": peak_smoker_dc,
				"quality": 244,
				"purity": 0.99,
				"durability_hits": 450,
				"tags": ["apiary", "royal_patent", "skep_yard", String(ap["flora_kind"]), "pollination_22pct"],
				"uses": ["royal_charter", "swarm_tanging_right", "abbey_wax_tithe"],
				"doc": "Crown-sealed parchment patent granting Royal Bee-Master skep-yard, swarm-tanging & Paschal wax tithe rights at %s (+22%% pollination)." % String(ap["settlement_name"]),
				"value": float(gross_cp),
			},
			"royal_bee_master_skep_patent",
			String(ap["settlement_name"]),
			0.4,
			0.3
		)
		if patent_ledger_id != 0:
			(st["promoted_ledger_ids"] as Array).append(patent_ledger_id)

	var hrec := {
		"harvest_id": harvest_id,
		"owner_slot": player_slot,
		"apiary_id": apiary_id,
		"flora_kind": String(ap["flora_kind"]),
		"honey_label": String(ap["honey_label"]),
		"smoker_mode": smode,
		"peak_smoker_dc": peak_smoker_dc,
		"peak_skep_dc": peak_skep_dc,
		"smoke_cells": int(probe["smoke_cells"]),
		"fire_cells": 0,
		"hive_calmed_harvest": true,
		"skep_fire_lost": false,
		"comb_frames": comb_frames,
		"honey_jars": honey_jars,
		"honey_jars_available": honey_jars,
		"virgin_wax_lbs": virgin_wax_lbs,
		"aroma_bp": int(ap["aroma_bp"]),
		"pollination_boost_bp": POLLINATION_YIELD_BOOST_BP,
		"viticulture_bridge_verified": vit_bridge_verified,
		"pollinated_appellation_id": target_app_id,
		"chandlers_bridge_verified": chandlers_bridge_verified,
		"chandlers_wax_batch_id": chandlers_wax_batch_id,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"patent_ledger_item_id": patent_ledger_id,
		"assayed": false,
		"confiscated": false,
		"status": "calmed_comb_extracted",
		"tick": current_tick,
	}
	honey_batches[harvest_id] = hrec
	(st["harvest_ids"] as Array).append(harvest_id)
	st["calmed_harvests"] = int(st["calmed_harvests"]) + 1
	st["virgin_wax_supplied_lbs"] = int(st["virgin_wax_supplied_lbs"]) + virgin_wax_lbs
	st["orchards_pollinated"] = int(st["orchards_pollinated"]) + 1
	st["pollination_boost_bp"] = POLLINATION_YIELD_BOOST_BP
	st["royal_prestige"] = int(st["royal_prestige"]) + 38
	ap["total_frames_extracted"] = int(ap["total_frames_extracted"]) + comb_frames
	ap["total_wax_pressed_lbs"] = int(ap["total_wax_pressed_lbs"]) + virgin_wax_lbs

	_push_apiary_notice(
		player_slot,
		"event.Harvest",
		c_sid,
		"CALM BEE-SMOKER HARVEST AT %s (%d.%d°C, 0 colony loss): %d jars %s, %d lb virgin Paschal beeswax & +22%% pollination for %s (+%d cp net)!" % [
			String(ap["apiary_name"]), peak_smoker_dc / 10, absi(peak_smoker_dc % 10),
			honey_jars, String(ap["honey_label"]), virgin_wax_lbs, pollinated_label, net_cp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"apiary_tend_or_smoke_skep", harvest_id,
		"Calmed harvest (%d.%d°C): %d jars, %d lb wax, +22%% pollination" % [peak_smoker_dc / 10, absi(peak_smoker_dc % 10), honey_jars, virgin_wax_lbs])

	return {
		"ok": true,
		"status": "calmed_comb_extracted",
		"harvest_id": harvest_id,
		"flora_kind": String(ap["flora_kind"]),
		"hive_calmed_harvest": true,
		"skep_fire_lost": false,
		"colony_loss": 0,
		"peak_smoker_dc": peak_smoker_dc,
		"peak_skep_dc": peak_skep_dc,
		"smoke_cells": int(probe["smoke_cells"]),
		"fire_cells": 0,
		"honey_jars": honey_jars,
		"virgin_wax_lbs": virgin_wax_lbs,
		"pollination_boost_bp": POLLINATION_YIELD_BOOST_BP,
		"viticulture_bridge_verified": vit_bridge_verified,
		"vit_bouquet_before_bp": vit_bouquet_before_bp,
		"vit_bouquet_after_bp": vit_bouquet_after_bp,
		"chandlers_bridge_verified": chandlers_bridge_verified,
		"chandlers_wax_batch_id": chandlers_wax_batch_id,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"patent_ledger_item_id": patent_ledger_id,
		"patent_promoted": patent_ledger_id > 0,
		"matter_probe": probe,
		"batch": hrec.duplicate(true),
	}


# ===================================================================== 4. Command 2: Winter Overwintering (`-9°C` Exposed Freeze vs Limestone Bee-Bole Alcove!)

@warning_ignore("integer_division")
func overwinter_hives(
	player_slot: int,
	apiary_id: int,
	shelter_mode: String,
	straw_packed: bool
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not apiaries.has(apiary_id):
		return {"ok": false, "error": "unknown_apiary_id"}
	var smode := shelter_mode.strip_edges().to_lower()
	if not (smode in VALID_SHELTER_MODES):
		return {"ok": false, "error": "unknown_shelter_mode:%s" % shelter_mode}

	if weather_sim != null:
		sync_weather_from_sim(weather_sim)

	var st: Dictionary = slots[player_slot]
	var ap: Dictionary = apiaries[apiary_id]
	var c_sid := int(ap["chronicle_settlement_id"])

	var cost_cp := BEE_BOLE_STRAW_PACK_CP if (smode == "limestone_bee_bole" and straw_packed) else 0
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_winter_packing", "required_cp": cost_cp}
	if cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
		vendor_sink_cp += cost_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	current_tick += TICKS_PER_DAY
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var eff_temp_dc := weather_temp_dc
	if weather_season == "Winter" and eff_temp_dc > WINTER_FROST_TRIGGER_DC:
		eff_temp_dc = WINTER_FROST_TRIGGER_DC
	var probe := run_winter_overwinter_matter_probe(eff_temp_dc, smode, straw_packed)
	if not bool(probe.get("ok", false)):
		return probe

	var overwinter_id := _alloc_id64(OVERWINTER_ID_TAG, next_overwinter_seq, apiary_id ^ (player_slot * 41117))
	next_overwinter_seq += 1
	var min_brood_dc := int(probe["min_brood_dc"])
	var ice_cells := int(probe["ice_cells"])

	if bool(probe["winter_colony_frozen"]):
		st["colonies_frozen"] = int(st["colonies_frozen"]) + 1
		st["hives_active"] = maxi(0, int(st["hives_active"]) - 1)
		ap["winter_freezes"] = int(ap["winter_freezes"]) + 1
		var frec := {
			"overwinter_id": overwinter_id,
			"owner_slot": player_slot,
			"apiary_id": apiary_id,
			"shelter_mode": smode,
			"straw_packed": straw_packed,
			"ambient_temp_dc": eff_temp_dc,
			"min_brood_dc": min_brood_dc,
			"ice_cells": ice_cells,
			"winter_colony_frozen": true,
			"overwinter_survived": false,
			"status": "winter_colony_frozen",
			"tick": current_tick,
		}
		overwinter_logs[overwinter_id] = frec
		(st["overwinter_ids"] as Array).append(overwinter_id)
		var fmsg := "WINTER COLONY FROZEN AT %s! Exposed skep in %d.%d°C blizzard froze brood solid (%d MatterSim ice cells) — build recessed South-Facing Limestone Bee-Boles!" % [
			String(ap["apiary_name"]), eff_temp_dc / 10, absi(eff_temp_dc % 10), ice_cells
		]
		_push_apiary_notice(player_slot, "event.PriceShock", c_sid, fmsg, 0.88, true)
		_record_incident(player_slot, overwinter_id, "winter_colony_frozen", min_brood_dc, fmsg)
		_log_command(player_slot, &"apiary_overwinter_hives", overwinter_id, "WINTER_COLONY_FROZEN (amb=%d.%d°C, ice=%d)" % [eff_temp_dc / 10, absi(eff_temp_dc % 10), ice_cells])
		return {
			"ok": false,
			"error": "winter_colony_frozen",
			"status": "winter_colony_frozen",
			"overwinter_id": overwinter_id,
			"ambient_temp_dc": eff_temp_dc,
			"min_brood_dc": min_brood_dc,
			"ice_cells": ice_cells,
			"winter_colony_frozen": true,
			"overwinter_survived": false,
			"matter_probe": probe,
			"record": frec.duplicate(true),
		}

	var srec := {
		"overwinter_id": overwinter_id,
		"owner_slot": player_slot,
		"apiary_id": apiary_id,
		"shelter_mode": smode,
		"straw_packed": straw_packed,
		"ambient_temp_dc": eff_temp_dc,
		"min_brood_dc": min_brood_dc,
		"ice_cells": 0,
		"winter_colony_frozen": false,
		"overwinter_survived": true,
		"status": "overwinter_survived",
		"tick": current_tick,
	}
	overwinter_logs[overwinter_id] = srec
	(st["overwinter_ids"] as Array).append(overwinter_id)
	st["overwinters_survived"] = int(st["overwinters_survived"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 32

	_push_apiary_notice(
		player_slot,
		"event.Rebuilt",
		c_sid,
		"BEE-BOLE OVERWINTER SURVIVED AT %s! Recessed south-facing limestone alcove + dry rye-straw held brood at +%d.%d°C through %d.%d°C blizzard (0 ice cells)!" % [
			String(ap["apiary_name"]), min_brood_dc / 10, absi(min_brood_dc % 10), eff_temp_dc / 10, absi(eff_temp_dc % 10)
		],
		0.80,
		false
	)
	_log_command(player_slot, &"apiary_overwinter_hives", overwinter_id, "OVERWINTER_SURVIVED (brood=+%d.%d°C vs %d.%d°C)" % [
		min_brood_dc / 10, absi(min_brood_dc % 10), eff_temp_dc / 10, absi(eff_temp_dc % 10)
	])
	return {
		"ok": true,
		"status": "overwinter_survived",
		"overwinter_id": overwinter_id,
		"ambient_temp_dc": eff_temp_dc,
		"min_brood_dc": min_brood_dc,
		"ice_cells": 0,
		"winter_colony_frozen": false,
		"overwinter_survived": true,
		"cost_cp": cost_cp,
		"matter_probe": probe,
		"record": srec.duplicate(true),
	}


# ===================================================================== 5. Command 3: Spiced Metheglin Copper Kettle (`72..82°C` vs `>= 140°C` Burnt Ruin) + `MonasticAbbeySim` Patronage!

@warning_ignore("integer_division")
func brew_metheglin(
	player_slot: int,
	apiary_id: int,
	honey_batch_id: int,
	spice_herb_id: String,
	kettle_temp_dc: int,
	abbey_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not apiaries.has(apiary_id):
		return {"ok": false, "error": "unknown_apiary_id"}
	if not honey_batches.has(honey_batch_id):
		return {"ok": false, "error": "unknown_honey_batch"}
	var hrec: Dictionary = honey_batches[honey_batch_id]
	if int(hrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "honey_batch_not_owned_by_slot", "owner_slot": int(hrec["owner_slot"])}
	if bool(hrec.get("confiscated", false)) or int(hrec["honey_jars_available"]) < 4:
		return {"ok": false, "error": "insufficient_clean_honey_jars"}

	var sp_id := spice_herb_id.strip_edges().to_lower()
	if not METHEGLIN_SPICE_SPECS.has(sp_id):
		return {"ok": false, "error": "unknown_metheglin_spice:%s" % spice_herb_id}

	var st: Dictionary = slots[player_slot]
	var ap: Dictionary = apiaries[apiary_id]
	var sspec: Dictionary = METHEGLIN_SPICE_SPECS[sp_id]
	var c_sid := int(ap["chronicle_settlement_id"])

	# Auto-import any freshly foraged rosemary/thyme/meadowsweet/clove from live `HerbalismSim`!
	var sstock: Dictionary = st["spice_stock"]
	var spot: Dictionary = st["spice_potency_bp"]
	if int(sstock.get(sp_id, 0)) <= 0 and herbal_sim != null and herbal_sim.is_slot_active(player_slot):
		import_spices_from_herbalism(player_slot, herbal_sim)

	var from_herbalism := int(sstock.get(sp_id, 0)) > 0
	var cost_cp := MEAD_KETTLE_FUEL_CP + (0 if from_herbalism else MEAD_SPICE_PURCHASE_CP)
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_metheglin", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -cost_cp)

	if from_herbalism:
		sstock[sp_id] = int(sstock[sp_id]) - 1
	var spice_potency_bp := int(spot.get(sp_id, 7800))
	hrec["honey_jars_available"] = int(hrec["honey_jars_available"]) - 4

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var probe := run_metheglin_kettle_matter_probe(kettle_temp_dc)
	if not bool(probe.get("ok", false)):
		return probe

	var mead_batch_id := _alloc_id64(MEAD_BATCH_ID_TAG, next_mead_seq, apiary_id ^ honey_batch_id ^ (player_slot * 73331))
	next_mead_seq += 1
	var peak_must_dc := int(probe["peak_must_dc"])

	# ---- NEGATIVE CONTROL 1: Overheated Copper Kettle (`>= 140°C`) -> `burnt_mead_ruined`! ----
	if bool(probe["burnt_mead_ruined"]) or kettle_temp_dc >= MEAD_BURNT_RUIN_DC:
		st["burnt_meads_ruined"] = int(st["burnt_meads_ruined"]) + 1
		var brec := {
			"mead_batch_id": mead_batch_id,
			"owner_slot": player_slot,
			"apiary_id": apiary_id,
			"honey_batch_id": honey_batch_id,
			"spice_herb_id": sp_id,
			"peak_must_dc": peak_must_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"metheglin_grade_bp": 0,
			"burnt_mead_ruined": true,
			"ledger_item_id": 0,
			"status": "burnt_mead_ruined",
			"tick": current_tick,
		}
		mead_batches[mead_batch_id] = brec
		(st["mead_batch_ids"] as Array).append(mead_batch_id)
		var bmsg := "BURNT MEAD RUINED AT %s! Copper must-kettle overheated to %d.%d°C (>= 140°C, %d MatterSim scorch cells) — bitter charred honey ruined!" % [
			String(ap["apiary_name"]), peak_must_dc / 10, absi(peak_must_dc % 10), int(probe["scorch_cells"])
		]
		_push_apiary_notice(player_slot, "event.PriceShock", c_sid, bmsg, 0.88, true)
		_record_incident(player_slot, mead_batch_id, "burnt_mead_ruined", peak_must_dc, bmsg)
		_log_command(player_slot, &"apiary_brew_metheglin", mead_batch_id, "BURNT_MEAD_RUINED (%d.%d°C)" % [peak_must_dc / 10, absi(peak_must_dc % 10)])
		return {
			"ok": false,
			"error": "burnt_mead_ruined",
			"status": "burnt_mead_ruined",
			"mead_batch_id": mead_batch_id,
			"burnt_mead_ruined": true,
			"peak_must_dc": peak_must_dc,
			"scorch_cells": int(probe["scorch_cells"]),
			"metheglin_grade_bp": 0,
			"matter_probe": probe,
			"batch": brec.duplicate(true),
		}

	# ---- NEGATIVE CONTROL 2: Cold Unclarified Must (`< 65°C`) ----
	if bool(probe["too_cold"]) or peak_must_dc < MEAD_MIN_DC:
		var cmsg := "MUST TOO COLD AT %s (%d.%d°C < 72°C) — honey must failed to clarify & infuse spices!" % [
			String(ap["apiary_name"]), peak_must_dc / 10, absi(peak_must_dc % 10)
		]
		_record_incident(player_slot, mead_batch_id, "must_too_cold_unclarified", peak_must_dc, cmsg)
		return {
			"ok": false,
			"error": "must_too_cold_unclarified",
			"status": "must_too_cold_unclarified",
			"mead_batch_id": mead_batch_id,
			"peak_must_dc": peak_must_dc,
			"burnt_mead_ruined": false,
			"matter_probe": probe,
		}

	# ---- POSITIVE PATH: Gentle 72..82°C Copper-Kettle Skimming -> Royal Aged Spiced Metheglin (`>= 9500 bp`)! ----
	var temp_precision_bp := 240 - mini(200, absi(peak_must_dc - MEAD_IDEAL_DC) * 3)
	var herbal_bonus_bp := 180 if from_herbalism else 60
	var metheglin_grade_bp := clampi(
		9100 + int(sspec["grade_bonus_bp"]) + temp_precision_bp + herbal_bonus_bp + ((int(hrec["aroma_bp"]) - 9400) / 4),
		9520,
		9960
	)

	# Direct live `MonasticAbbeySim` Meadery Patronage & Paschal Wax Tithe Boost!
	var abbey_bridge_verified := false
	var target_abbey_id := abbey_id
	var abbey_piety_before := 0
	var abbey_piety_after := 0
	var abbey_label := "Royal Abbey Brewhouse of %s" % String(ap["settlement_name"])
	if abbey_sim != null and not abbey_sim.abbeys.is_empty():
		if target_abbey_id == 0 or not abbey_sim.abbeys.has(target_abbey_id):
			var golden_id := abbey_sim.abbey_id_for_order("golden_skep")
			target_abbey_id = golden_id if golden_id != 0 else abbey_sim.list_abbey_ids()[0]
		if abbey_sim.abbeys.has(target_abbey_id):
			var ab: Dictionary = abbey_sim.abbeys[target_abbey_id]
			abbey_label = String(ab.get("abbey_name", abbey_label))
			abbey_piety_before = int(ab["piety_bp"])
			ab["piety_bp"] = mini(BPS_MAX, abbey_piety_before + ABBEY_MEADERY_PIETY_DELTA_BP)
			ab["settlement_goodwill_bp"] = mini(BPS_MAX, int(ab["settlement_goodwill_bp"]) + ABBEY_GOODWILL_DELTA_BP)
			ab["brewhouse_vintages_ready"] = int(ab["brewhouse_vintages_ready"]) + 1
			abbey_piety_after = int(ab["piety_bp"])
			abbey_bridge_verified = true

	var gross_cp := (int(sspec["base_cask_value_cp"]) * int(ap["price_index_bp"])) / BPS_MAX
	if abbey_bridge_verified:
		gross_cp = (gross_cp * 11200) / BPS_MAX
	var excise_cp := (gross_cp * int(ap["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["excise_paid_cp"] = int(st["excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	# Mint Promoted `$i64` `ItemLedger` **Aged Royal Metheglin Cask**!
	var quality := clampi(240 + (metheglin_grade_bp - METHEGLIN_ROYAL_GRADE_BP) / 45, 240, 252)
	var item_title := "%s — %s (%d.%d°C)" % [String(sspec["mead_title"]), String(ap["settlement_name"]), peak_must_dc / 10, absi(peak_must_dc % 10)]
	var ledger_item_id := _mint_promoted_apiary_item(
		item_ledger,
		player_slot,
		"aged_royal_metheglin_cask",
		item_title,
		{
			"mead_batch_id_hex": RealmRng.to_hex64(mead_batch_id),
			"honey_batch_id_hex": RealmRng.to_hex64(honey_batch_id),
			"flora_kind": String(ap["flora_kind"]),
			"spice_herb_id": sp_id,
			"from_herbalism_sim": from_herbalism,
			"spice_potency_bp": spice_potency_bp,
			"peak_must_dc": peak_must_dc,
			"metheglin_grade_bp": metheglin_grade_bp,
			"abbey_label": abbey_label,
			"quality": quality,
			"purity": float(metheglin_grade_bp) / 10000.0,
			"durability_hits": 440,
			"tags": ["apiary", "metheglin", "royal_mead", sp_id, String(ap["flora_kind"]), "abbey_patronage"],
			"uses": ["royal_banquet", "abbey_cellar", "diplomatic_gift"],
			"doc": "Oak-aged Spiced Metheglin gently clarified in a copper kettle at %d.%d°C with %s (%d.%02d%% royal grade)." % [
				peak_must_dc / 10, absi(peak_must_dc % 10), String(sspec["label"]), metheglin_grade_bp / 100, metheglin_grade_bp % 100
			],
			"value": float(gross_cp),
		},
		"aged_royal_metheglin_cask",
		String(ap["settlement_name"]),
		14.5,
		12.0
	)

	var mrec := {
		"mead_batch_id": mead_batch_id,
		"owner_slot": player_slot,
		"apiary_id": apiary_id,
		"honey_batch_id": honey_batch_id,
		"spice_herb_id": sp_id,
		"from_herbalism_sim": from_herbalism,
		"spice_potency_bp": spice_potency_bp,
		"peak_must_dc": peak_must_dc,
		"metheglin_grade_bp": metheglin_grade_bp,
		"burnt_mead_ruined": false,
		"abbey_id": target_abbey_id,
		"abbey_label": abbey_label,
		"abbey_bridge_verified": abbey_bridge_verified,
		"abbey_piety_delta_bp": (abbey_piety_after - abbey_piety_before) if abbey_bridge_verified else 0,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"status": "royal_metheglin_aged",
		"tick": current_tick,
	}
	mead_batches[mead_batch_id] = mrec
	(st["mead_batch_ids"] as Array).append(mead_batch_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	st["metheglin_casks_brewed"] = int(st["metheglin_casks_brewed"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 50
	ap["total_metheglin_casks"] = int(ap["total_metheglin_casks"]) + 1

	_push_apiary_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"AGED ROYAL SPICED METHEGLIN BREWED AT %s (%d.%d°C, grade %d.%02d%%): %s patronage +%d bp piety (+%d cp net)!" % [
			String(ap["apiary_name"]), peak_must_dc / 10, absi(peak_must_dc % 10),
			metheglin_grade_bp / 100, metheglin_grade_bp % 100, abbey_label, int(mrec["abbey_piety_delta_bp"]), net_cp
		],
		0.86,
		false
	)
	_log_command(player_slot, &"apiary_brew_metheglin", mead_batch_id,
		"Brewed %s (%d.%d°C, grade=%d bp, $i64=%d)" % [sp_id, peak_must_dc / 10, absi(peak_must_dc % 10), metheglin_grade_bp, ledger_item_id])

	return {
		"ok": true,
		"status": "royal_metheglin_aged",
		"mead_batch_id": mead_batch_id,
		"spice_herb_id": sp_id,
		"from_herbalism_sim": from_herbalism,
		"peak_must_dc": peak_must_dc,
		"metheglin_grade_bp": metheglin_grade_bp,
		"burnt_mead_ruined": false,
		"abbey_bridge_verified": abbey_bridge_verified,
		"abbey_piety_before_bp": abbey_piety_before,
		"abbey_piety_after_bp": abbey_piety_after,
		"abbey_piety_delta_bp": int(mrec["abbey_piety_delta_bp"]),
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": ledger_item_id > 0,
		"item_title": item_title,
		"quality": quality,
		"matter_probe": probe,
		"batch": mrec.duplicate(true),
	}


# ===================================================================== 6. Command 4: Medieval Swarm-Tanging Common Law (`swarm_reclaimed_by_tanging` vs `swarm_ferae_naturae_lost`)

@warning_ignore("integer_division")
func tang_fleeing_swarm(
	player_slot: int,
	apiary_id: int,
	basin_tanged: bool,
	continuous_sight: bool,
	neighbor_estate_name: String
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not apiaries.has(apiary_id):
		return {"ok": false, "error": "unknown_apiary_id"}

	var st: Dictionary = slots[player_slot]
	var ap: Dictionary = apiaries[apiary_id]
	var c_sid := int(ap["chronicle_settlement_id"])
	var estate := neighbor_estate_name.strip_edges()
	if estate == "":
		estate = "Lord Aldred's Orchard"

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var swarm_case_id := _alloc_id64(SWARM_CASE_ID_TAG, next_swarm_seq, apiary_id ^ (player_slot * 55579))
	next_swarm_seq += 1

	# Medieval Common Law of Bees (Bracton / Custom of Tanging):
	# Ringing a brass basin while keeping a fleeing May swarm in continuous visual pursuit legally preserves
	# ownership even onto a neighbor's estate (`0` trespass fine!); breaking sight surrenders the swarm as `ferae naturae`!
	if basin_tanged and continuous_sight:
		st["hives_active"] = int(st["hives_active"]) + 1
		st["swarms_reclaimed_tanging"] = int(st["swarms_reclaimed_tanging"]) + 1
		st["royal_prestige"] = int(st["royal_prestige"]) + 28
		var rec_ok := {
			"swarm_case_id": swarm_case_id,
			"owner_slot": player_slot,
			"apiary_id": apiary_id,
			"neighbor_estate_name": estate,
			"basin_tanged": true,
			"continuous_sight": true,
			"swarm_reclaimed_by_tanging": true,
			"swarm_ferae_naturae_lost": false,
			"trespass_fine_cp": TANGING_BASIN_UPKEEP_CP,
			"status": "swarm_reclaimed_by_tanging",
			"tick": current_tick,
		}
		swarm_cases[swarm_case_id] = rec_ok
		(st["swarm_case_ids"] as Array).append(swarm_case_id)
		_push_apiary_notice(
			player_slot,
			"event.Promoted",
			c_sid,
			"SWARM RECLAIMED BY TANGING LAW! Ringing brass basin in continuous sight across %s lawfully recovered the May swarm (0 cp trespass fine, active hives=%d)!" % [
				estate, int(st["hives_active"])
			],
			0.82,
			false
		)
		_log_command(player_slot, &"apiary_tang_fleeing_swarm", swarm_case_id,
			"SWARM_RECLAIMED_BY_TANGING across %s (0 cp trespass)" % estate)
		return {
			"ok": true,
			"status": "swarm_reclaimed_by_tanging",
			"swarm_case_id": swarm_case_id,
			"swarm_reclaimed_by_tanging": true,
			"swarm_ferae_naturae_lost": false,
			"trespass_fine_cp": 0,
			"hives_active": int(st["hives_active"]),
			"neighbor_estate_name": estate,
			"case_record": rec_ok.duplicate(true),
		}

	# Lost sight or failed to tang -> swarm reverts to wild `ferae naturae` belonging to the neighbor landowner!
	st["swarms_lost_ferae_naturae"] = int(st["swarms_lost_ferae_naturae"]) + 1
	var rec_lost := {
		"swarm_case_id": swarm_case_id,
		"owner_slot": player_slot,
		"apiary_id": apiary_id,
		"neighbor_estate_name": estate,
		"basin_tanged": basin_tanged,
		"continuous_sight": continuous_sight,
		"swarm_reclaimed_by_tanging": false,
		"swarm_ferae_naturae_lost": true,
		"trespass_fine_cp": 0,
		"status": "swarm_ferae_naturae_lost",
		"tick": current_tick,
	}
	swarm_cases[swarm_case_id] = rec_lost
	(st["swarm_case_ids"] as Array).append(swarm_case_id)
	var lmsg := "SWARM LOST AS FERAE NATURAE! Sight broken before reaching %s — under medieval common law the wild swarm now belongs to %s!" % [
		estate, estate
	]
	_push_apiary_notice(player_slot, "event.PriceShock", c_sid, lmsg, 0.78, false)
	_record_incident(player_slot, swarm_case_id, "swarm_ferae_naturae_lost", 0, lmsg)
	_log_command(player_slot, &"apiary_tang_fleeing_swarm", swarm_case_id, "SWARM_FERAE_NATURAE_LOST (%s)" % estate)

	return {
		"ok": false,
		"error": "swarm_ferae_naturae_lost",
		"status": "swarm_ferae_naturae_lost",
		"swarm_case_id": swarm_case_id,
		"swarm_reclaimed_by_tanging": false,
		"swarm_ferae_naturae_lost": true,
		"trespass_fine_cp": 0,
		"neighbor_estate_name": estate,
		"case_record": rec_lost.duplicate(true),
	}


# ===================================================================== 7. Command 5: Honey-Purity Assay & Forest Bee-Tree Poaching (`TrialSim` + `NoticeFeed` + `280 cp` Fine!)

@warning_ignore("integer_division")
func assay_honey_purity(
	player_slot: int,
	apiary_id: int,
	honey_batch_id: int,
	adulterant_kind: String,
	royal_forest_poached: bool
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not apiaries.has(apiary_id):
		return {"ok": false, "error": "unknown_apiary_id"}
	if not honey_batches.has(honey_batch_id):
		return {"ok": false, "error": "unknown_honey_batch"}
	var hrec: Dictionary = honey_batches[honey_batch_id]
	if int(hrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "honey_batch_not_owned_by_slot", "owner_slot": int(hrec["owner_slot"])}

	var adult := adulterant_kind.strip_edges().to_lower()
	if not (adult in VALID_ADULTERANTS):
		return {"ok": false, "error": "unknown_adulterant_kind:%s" % adulterant_kind}

	var st: Dictionary = slots[player_slot]
	var ap: Dictionary = apiaries[apiary_id]
	var c_sid := int(ap["chronicle_settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var assay_id := _alloc_id64(ASSAY_ID_TAG, next_assay_seq, honey_batch_id ^ (player_slot * 88811))
	next_assay_seq += 1
	hrec["assayed"] = true

	var is_adulterated := (adult != "none")
	var is_offense := is_adulterated or royal_forest_poached

	# ---- NEGATIVE CONTROL: Adulterated Honey OR Royal Forest Marked Bee-Tree Poaching! ----
	if is_offense:
		hrec["confiscated"] = true
		var confiscated_jars := int(hrec["honey_jars_available"])
		hrec["honey_jars_available"] = 0
		var raw_fine_cp := FRAUD_OR_POACHING_FINE_CP  # Exact 280 cp fine!
		var paid_fine_cp := mini(int(st["coin_cp"]), raw_fine_cp)
		st["coin_cp"] = int(st["coin_cp"]) - paid_fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + paid_fine_cp
		royal_treasury_cp += paid_fine_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -paid_fine_cp)

		st["fraud_or_poaching_convictions"] = int(st["fraud_or_poaching_convictions"]) + 1
		st["royal_prestige"] = maxi(-500, int(st["royal_prestige"]) - 75)
		ap["fraud_seizures"] = int(ap["fraud_seizures"]) + 1

		var offense_detail := "raiding a Royal Forest Crown-marked bee-tree" if royal_forest_poached else ("cutting %s with %s" % [String(ap["honey_label"]), adult.replace("_", " ")])
		var judge_name := "Royal Forest Verderer" if royal_forest_poached else "Master Ale-Conner & Honey Assayer"
		var evidence_lbl := "Blazed Crown Bee-Tree Timber Chip & Stolen Comb" if royal_forest_poached else ("Cloudy Assay Vial (%s adulterant detected)" % adult)

		# Live `TrialSim` conviction strictly keyed to `player_slot`!
		var trial_verdict := ""
		var trial_crime_id := 0
		var trial_fine_recorded := 0
		if trial_sim != null:
			trial_sim.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_fine_cp, raw_fine_cp), 10)
			var cr := trial_sim.record_crime(player_slot, {
				"deed_kind": "Theft" if royal_forest_poached else "Fraud",
				"subtype": "adulterated_honey_or_poaching",
				"faction_id": "crown_watch" if royal_forest_poached else "merchant_guild",
				"hops": 0,
				"confidence": 250,
				"bounty_delta": raw_fine_cp,
				"fine_cp": raw_fine_cp,
				"witness_ids": [741, 742],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var bt := trial_sim.begin_trial(
					player_slot,
					"crown_watch" if royal_forest_poached else "merchant_guild",
					{"judge_id": 8411, "name": judge_name, "culture_id": "imperial", "honest": 85, "cruel": 10, "greedy": 0, "lawful": 92},
					[{"witness_id": 741, "name": "Sworn Ale-Conner Assayer", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.35}],
					[{"item_id": "honey_assay_%d" % assay_id, "label": evidence_lbl, "weight": 24.0}],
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
			"assay_id": assay_id,
			"owner_slot": player_slot,
			"apiary_id": apiary_id,
			"honey_batch_id": honey_batch_id,
			"adulterant_kind": adult,
			"royal_forest_poached": royal_forest_poached,
			"passed": false,
			"confiscated_jars": confiscated_jars,
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"verdict": "adulterated_honey_or_poaching",
			"tick": current_tick,
		}
		assay_records[assay_id] = arec_bad
		(st["assay_ids"] as Array).append(assay_id)

		var pmsg := "ALE-CONNER PROCLAMATION AT %s! %s convicted of %s — %d jars CONFISCATED & fined %d cp by %s!" % [
			String(ap["settlement_name"]), String(st["name"]), offense_detail, confiscated_jars, paid_fine_cp, judge_name
		]
		_push_apiary_notice(player_slot, "deed.Accuse", c_sid, pmsg, 0.96, true)
		_push_apiary_notice(player_slot, "event.BountyPosted", c_sid, pmsg, 0.92, true)
		_record_incident(player_slot, assay_id, "adulterated_honey_or_poaching", paid_fine_cp, pmsg)
		_log_command(player_slot, &"apiary_assay_honey_purity", assay_id,
			"CONVICTED adulterated_honey_or_poaching (adult=%s poached=%s fine=%d cp)" % [adult, str(royal_forest_poached), paid_fine_cp])

		return {
			"ok": false,
			"error": "adulterated_honey_or_poaching",
			"status": "adulterated_honey_or_poaching",
			"assay_id": assay_id,
			"adulterant_kind": adult,
			"royal_forest_poached": royal_forest_poached,
			"confiscated_jars": confiscated_jars,
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"trial_fine_recorded_cp": trial_fine_recorded,
			"proclamation": pmsg,
			"assay": arec_bad.duplicate(true),
		}

	# ---- POSITIVE PATH: Pure Certified Uncut Comb Honey -> Promoted `$i64` Virgin Heather Comb Tribute! ----
	if int(st["coin_cp"]) < ASSAY_SEAL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_assay_seal", "required_cp": ASSAY_SEAL_FEE_CP}
	st["coin_cp"] = int(st["coin_cp"]) - ASSAY_SEAL_FEE_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + ASSAY_SEAL_FEE_CP
	vendor_sink_cp += ASSAY_SEAL_FEE_CP
	_sync_ledger_coin_delta(item_ledger, player_slot, -ASSAY_SEAL_FEE_CP)

	var gross_cp := (190 * int(ap["price_index_bp"])) / BPS_MAX
	var excise_cp := (gross_cp * int(ap["excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp
	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["excise_paid_cp"] = int(st["excise_paid_cp"]) + excise_cp
	royal_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var item_title := "Virgin Heather Comb Tribute — %s (100%% Pure)" % String(ap["settlement_name"])
	var ledger_item_id := _mint_promoted_apiary_item(
		item_ledger,
		player_slot,
		"virgin_heather_comb_tribute",
		item_title,
		{
			"assay_id_hex": RealmRng.to_hex64(assay_id),
			"honey_batch_id_hex": RealmRng.to_hex64(honey_batch_id),
			"flora_kind": String(ap["flora_kind"]),
			"aroma_bp": int(hrec["aroma_bp"]),
			"adulterant_kind": "none",
			"quality": 246,
			"purity": 0.995,
			"durability_hits": 430,
			"tags": ["apiary", "virgin_heather_comb", "pure_honey", "royal_tribute", "ale_conner_sealed"],
			"uses": ["crown_tribute", "abbey_feast", "royal_larder"],
			"doc": "Ale-Conner wax-sealed wooden comb frame of 100%% uncut golden heather & clover comb honey from %s." % String(ap["settlement_name"]),
			"value": float(gross_cp),
		},
		"virgin_heather_comb_tribute",
		String(ap["settlement_name"]),
		3.2,
		2.8
	)

	var arec_ok := {
		"assay_id": assay_id,
		"owner_slot": player_slot,
		"apiary_id": apiary_id,
		"honey_batch_id": honey_batch_id,
		"adulterant_kind": "none",
		"royal_forest_poached": false,
		"passed": true,
		"purity_bp": 9950,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"verdict": "PURE_ROYAL_HONEY_CERTIFIED",
		"tick": current_tick,
	}
	assay_records[assay_id] = arec_ok
	(st["assay_ids"] as Array).append(assay_id)
	if ledger_item_id != 0:
		(st["promoted_ledger_ids"] as Array).append(ledger_item_id)
	st["pure_assays_certified"] = int(st["pure_assays_certified"]) + 1
	st["royal_prestige"] = int(st["royal_prestige"]) + 42

	_push_apiary_notice(
		player_slot,
		"event.Promoted",
		c_sid,
		"ALE-CONNER CERTIFIED PURE HONEY AT %s! Virgin Heather Comb Tribute sealed 100%% uncut (+%d cp net)!" % [
			String(ap["settlement_name"]), net_cp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"apiary_assay_honey_purity", assay_id,
		"CERTIFIED PURE_ROYAL_HONEY (+%d cp net, $i64=%d)" % [net_cp, ledger_item_id])

	return {
		"ok": true,
		"status": "pure_royal_honey_certified",
		"assay_id": assay_id,
		"purity_bp": 9950,
		"gross_payout_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_payout_cp": net_cp,
		"ledger_item_id": ledger_item_id,
		"item_promoted": ledger_item_id > 0,
		"item_title": item_title,
		"assay": arec_ok.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_apiary_item(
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
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 242))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.99))
	var dur_h := int(row.get("durability_hits", 440))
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


func _push_apiary_notice(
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
# ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var ap_out := {}
	for aid: int in _sorted_int_keys(apiaries):
		ap_out[RealmRng.to_hex64(aid)] = (apiaries[aid] as Dictionary).duplicate(true)

	var hb_out := {}
	for hid: int in _sorted_int_keys(honey_batches):
		hb_out[RealmRng.to_hex64(hid)] = (honey_batches[hid] as Dictionary).duplicate(true)

	var ow_out := {}
	for oid: int in _sorted_int_keys(overwinter_logs):
		ow_out[RealmRng.to_hex64(oid)] = (overwinter_logs[oid] as Dictionary).duplicate(true)

	var md_out := {}
	for mid: int in _sorted_int_keys(mead_batches):
		md_out[RealmRng.to_hex64(mid)] = (mead_batches[mid] as Dictionary).duplicate(true)

	var sw_out := {}
	for sid: int in _sorted_int_keys(swarm_cases):
		sw_out[RealmRng.to_hex64(sid)] = (swarm_cases[sid] as Dictionary).duplicate(true)

	var asy_out := {}
	for asid: int in _sorted_int_keys(assay_records):
		asy_out[RealmRng.to_hex64(asid)] = (assay_records[asid] as Dictionary).duplicate(true)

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
		"next_apiary_seq": next_apiary_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_overwinter_seq": next_overwinter_seq,
		"next_mead_seq": next_mead_seq,
		"next_swarm_seq": next_swarm_seq,
		"next_assay_seq": next_assay_seq,
		"next_event_seq": next_event_seq,
		"royal_treasury_cp": royal_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"apiary_order": apiary_order.duplicate(),
		"apiaries": ap_out,
		"chronicle_realms": chronicle_realms.duplicate(true),
		"honey_batches": hb_out,
		"overwinter_logs": ow_out,
		"mead_batches": md_out,
		"swarm_cases": sw_out,
		"assay_records": asy_out,
		"slots": sl_out,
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

	var tables_spec := [
		["apiaries", "apiary_id"],
		["honey_batches", "harvest_id"],
		["overwinter_logs", "overwinter_id"],
		["mead_batches", "mead_batch_id"],
		["swarm_cases", "swarm_case_id"],
		["assay_records", "assay_id"],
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
	weather_state = String(snap.get("weather_state", "clear"))
	weather_season = String(snap.get("weather_season", "Summer"))
	weather_temp_dc = int(snap.get("weather_temp_dc", 230))
	weather_precip_bps = int(snap.get("weather_precip_bps", 0))
	next_apiary_seq = int(snap.get("next_apiary_seq", 1))
	next_harvest_seq = int(snap.get("next_harvest_seq", 1))
	next_overwinter_seq = int(snap.get("next_overwinter_seq", 1))
	next_mead_seq = int(snap.get("next_mead_seq", 1))
	next_swarm_seq = int(snap.get("next_swarm_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	royal_treasury_cp = int(snap.get("royal_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	apiary_order.clear()
	for av in (snap.get("apiary_order", []) as Array):
		apiary_order.append(int(av))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	apiaries = parsed_tables["apiaries"]
	honey_batches = parsed_tables["honey_batches"]
	overwinter_logs = parsed_tables["overwinter_logs"]
	mead_batches = parsed_tables["mead_batches"]
	swarm_cases = parsed_tables["swarm_cases"]
	assay_records = parsed_tables["assay_records"]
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


## Packs RoyalApiarySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot apiary ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_apiaries_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("royal_apiaries_v1"),
		"game_build": "realmgdx-royal-apiaries-1",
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
			"format": "realm-royal-apiaries-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalApiarySim (+ optional ItemLedger).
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

	var sim := RoyalApiarySim.new()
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
