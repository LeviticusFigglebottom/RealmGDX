class_name WheelwrightCarriageSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Wheelwrights, Heated Iron-Tire Shrink-Fitting,
## Sprung Royal Coaches, Heavy Caravan Wains & Siege Gun-Carriages natively inside
## `game/crafting/wheelwrights/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Seasoned Timber Wheelbuilding (live `ForestryGlassworksSim` coupling):
##       * Requires 3-year seasoned Elm Nave (Hub) (`>= 36` months), cleft Ash Spokes dished at
##         `5°` conical camber to absorb lateral road thrust, and bent Oak Felloes.
##       * Using unseasoned green elm (`< 36` months) triggers `hub_check_split` radial cracking
##         under load and condemns the wheel!
##   - Live C++ `MatterSim` Heated Iron-Tire Shrink-Fitting (Tyring Plate & Water-Trough Quench):
##       * Forged undersize wrought-iron hoop (coupled live with `MiningFoundrySim` / `RoyalArmourySim`)
##         heated over brushwood fire to `720..820°C` (`7200..8200 dc`) cherry-red thermal expansion,
##         levered onto the oak wheel on the stone tyring plate, and IMMEDIATELY doused with cold
##         water buckets (`MatterSim` rapid steam quench!). Contraction locks spokes & felloes into
##         rock-solid radial compression (`tire_compression_bp >= 9500`, `0` oak wood ignition!).
##       * Negative Control 1 (`felloe_charred_ruin`): overheating (`>= 980°C` / `>= 9800 dc`) or
##         delaying quench ignites real C++ `MatterSim` oak rim charring/fire -> wheel condemned!
##       * Negative Control 2 (`cold_tire_slip_fail`): attempting cold-fitting (`< 200°C` / `< 2000 dc`)
##         leaves hoop loose -> tire throws off axle on first mile!
##   - 4 Master Carriage Classes & Live World Couplings (`$i64` `ItemLedger` promoted deeds):
##       1. `sprung_royal_coach`   — Leather-thoroughbrace sprung royal travelling coach coupled live
##          with `PostRoadsSim` (`+30%` coaching-relay pace, `-60%` cobble-jolt fatigue) & 100%
##          Rule-of-Tincture `HeraldryGenerator` lacquered door panels!
##       2. `broad_freight_wain`   — Broad-wheeled 6-inch iron-shod freight wain coupled live with
##          `CaravanRouteSim` (`+45%` freight load capacity, `-55%` muddy axle-snap attrition,
##          `-25%` Crown Turnpike Broad-Wheel Toll Rebate!).
##       3. `siege_gun_carriage`   — Reinforced oak siege gun-carriage & limber train coupled live
##          with `MercenaryCompanySim` & `WeatherClimateSim` (exact draft-ox team count across dry
##          road vs autumn rain mud & storm quagmire!).
##       4. `peasant_tumbrel_cart` — Light two-wheeled tumbrel & harvest cart workhorse baseline.
##   - Crown Broad-Wheel Road Ordinance (live `PostRoadsSim` + `TrialSim` + `NoticeFeed` coupling):
##       * Running heavily laden narrow `< 3.0 inch` (`< 30` deci-inches) iron-cleated wagons over
##         Royal Post Roads gouges deep ruts (`road_rut_damage_bp` spikes), triggers `NoticeFeed`
##         turnpike bailiff warrant, and prosecutes via live `TrialSim` (`narrow_tire_road_toll_fine`
##         + road restitution!), whereas compliant `6-inch` broad-rimmed wains earn `-25%` toll
##         rebate & `0` fines!
##   - 5 Slot-Scoped `CommandOps`, strict 2-Player Co-op isolation (`PlayerSlots`), exact `$i64`
##     integer copper accounting (`0 cp` drift), and lossless Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-wheelwright-carriage/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TEMP_DC_SCALE := 10               # 7600 dc == 760.0°C
const INCH_D_SCALE := 10                # 60 == 6.0 inch rim width
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Seasoned Timber, Dish Camber & Live C++ MatterSim Shrink-Fitting Constants
const MIN_ELM_SEASONING_MONTHS := 36    # 3 full years seasoned elm nave required (<36 -> hub_check_split!)
const STANDARD_DISH_CAMBER_DEG := 5     # 5° conical dish camber absorbs side-thrust on rutted roads
const SHRINK_FIT_LO_DC := 7200          # 720.0°C cherry-red lower thermal expansion bound
const SHRINK_FIT_HI_DC := 8200          # 820.0°C cherry-red upper thermal expansion bound
const SHRINK_FIT_IDEAL_DC := 7600       # 760.0°C textbook wheelwright cherry-red hoop temperature
const OVERHEAT_CHAR_DC := 9800          # >= 980.0°C ignites MatterSim oak felloe charring/fire!
const COLD_FIT_MAX_DC := 2000           # < 200.0°C fails thermal expansion -> cold_tire_slip_fail!
const MAX_SAFE_QUENCH_DELAY_SEC := 8    # Immediate water-bucket dousing window (<= 8s)
const CHAR_QUENCH_DELAY_SEC := 18       # Delayed quench >= 18s scorches oak felloe even at 760°C!
const MIN_LOCKED_COMPRESSION_BP := 9500 # >= 95.00% radial lock compression on proper shrink-fit!

## Master Carriage Live Coupling Constants (exact fixed-point basis points!)
const COACH_SPEED_BONUS_BP := 3000            # +30.00% PostRoadsSim coaching-relay pace
const COACH_FATIGUE_REDUCTION_BP := 6000      # -60.00% passenger cobble-jolt fatigue
const WAIN_LOAD_BONUS_BP := 4500              # +45.00% CaravanRouteSim freight load capacity
const WAIN_AXLE_SNAP_REDUCTION_BP := 5500     # -55.00% muddy axle-snap attrition
const BROAD_WHEEL_TOLL_REBATE_BP := 2500      # -25.00% Crown Turnpike Broad-Wheel Toll Rebate!

## Crown Broad-Wheel Turnpike Ordinance Thresholds & Fines (exact integer copper pence!)
const NARROW_RIM_MAX_IN_D := 29               # < 3.0 inches (< 30 deci-in) iron-cleated tire is illegal under load!
const BROAD_RIM_MIN_IN_D := 60                # >= 6.0 inches qualifies for Crown Broad-Wheel Rebate!
const HEAVY_FREIGHT_MIN_KG := 1800            # >= 1,800 kg laden weight triggers narrow-rim rutting audit
const BASE_TURNPIKE_TOLL_CP := 40             # Base Royal Post Road heavy turnpike toll (rebate -> 30 cp!)
const NARROW_TIRE_FINE_CP := 180              # Crown Turnpike Ordinance fine (`narrow_tire_road_toll_fine`)
const ROAD_RESTITUTION_BASE_CP := 60          # Base highway cobble/macadam restitution paid to Crown Treasury

## Fixed-Point Material & Workshop Surcharges (copper pence, 0 cp drift!)
const SEASONED_TIMBER_MARKET_CP := 48
const FORESTRY_TIMBER_DISCOUNT_CP := 18
const GREEN_TIMBER_MARKET_CP := 22
const WROUGHT_IRON_HOOP_MARKET_CP := 54
const FOUNDRY_IRON_DISCOUNT_CP := 20
const QUENCH_FUEL_CP := 12

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in Format-3 `.rlmsav`
const WORKSHOP_ID_TAG   := 0x61 << 56
const WHEEL_ID_TAG      := 0x62 << 56
const CARRIAGE_ID_TAG   := 0x63 << 56
const DISPATCH_ID_TAG   := 0x64 << 56
const INSPECTION_ID_TAG := 0x65 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const WHEELWRIGHT_COMMANDS := [
	[&"wheelwright_assemble_wheel",     CommandOps.Route.SIM, ["workshop_index", "wheel_class", "elm_seasoning_months", "rim_width_in_d"], {"workshop_index": TYPE_INT, "wheel_class": TYPE_STRING, "elm_seasoning_months": TYPE_INT, "rim_width_in_d": TYPE_INT}],
	[&"wheelwright_shrink_fit_tire",    CommandOps.Route.SIM, ["wheel_id", "hoop_temp_dc", "quench_delay_sec"],                              {"wheel_id": TYPE_INT, "hoop_temp_dc": TYPE_INT, "quench_delay_sec": TYPE_INT}],
	[&"wheelwright_build_carriage",     CommandOps.Route.SIM, ["workshop_index", "carriage_class", "wheel_ids"],                             {"workshop_index": TYPE_INT, "carriage_class": TYPE_STRING, "wheel_ids": TYPE_ARRAY}],
	[&"wheelwright_dispatch_road_train",CommandOps.Route.SIM, ["carriage_id", "corridor_key", "cargo_kg"],                                   {"carriage_id": TYPE_INT, "corridor_key": TYPE_STRING, "cargo_kg": TYPE_INT}],
	[&"wheelwright_inspect_turnpike_rim",CommandOps.Route.SIM,["carriage_id", "corridor_key", "cargo_kg"],                                   {"carriage_id": TYPE_INT, "corridor_key": TYPE_STRING, "cargo_kg": TYPE_INT}],
]

const WHEEL_CLASS_ORDER: Array[String] = [
	"coach_dished_wheel",
	"broad_wain_wheel",
	"narrow_cleated_wheel",
	"siege_artillery_wheel",
	"tumbrel_cart_wheel",
]

const WHEEL_CLASS_SPECS := {
	"coach_dished_wheel": {
		"id": "coach_dished_wheel",
		"label": "Dished Royal Coach Wheel",
		"spokes": 14,
		"felloes": 7,
		"diameter_in_d": 540,         # 54.0 inch tall slender coach wheel
		"default_rim_in_d": 40,       # 4.0 inch smooth carriage tire
		"dish_camber_deg": 5,
		"iron_cleated": false,
		"labor_cp": 32,
	},
	"broad_wain_wheel": {
		"id": "broad_wain_wheel",
		"label": "6-Inch Broad-Rimmed Freight Wain Wheel",
		"spokes": 12,
		"felloes": 6,
		"diameter_in_d": 600,         # 60.0 inch tall broad freight wheel
		"default_rim_in_d": 60,       # 6.0 inch Turnpike-compliant broad rim!
		"dish_camber_deg": 5,
		"iron_cleated": false,
		"labor_cp": 42,
	},
	"narrow_cleated_wheel": {
		"id": "narrow_cleated_wheel",
		"label": "Narrow 2.5-Inch Iron-Cleated Road Wheel",
		"spokes": 12,
		"felloes": 6,
		"diameter_in_d": 580,
		"default_rim_in_d": 25,       # 2.5 inch narrow iron-cleated rim (rutting violator!)
		"dish_camber_deg": 5,
		"iron_cleated": true,
		"labor_cp": 26,
	},
	"siege_artillery_wheel": {
		"id": "siege_artillery_wheel",
		"label": "Reinforced Wide-Spoked Siege Artillery Wheel",
		"spokes": 14,
		"felloes": 7,
		"diameter_in_d": 560,
		"default_rim_in_d": 65,       # 6.5 inch heavy iron-strapped siege wheel
		"dish_camber_deg": 5,
		"iron_cleated": false,
		"labor_cp": 58,
	},
	"tumbrel_cart_wheel": {
		"id": "tumbrel_cart_wheel",
		"label": "Light Harvest Tumbrel Wheel",
		"spokes": 10,
		"felloes": 5,
		"diameter_in_d": 480,
		"default_rim_in_d": 35,       # 3.5 inch peasant harvest tire
		"dish_camber_deg": 5,
		"iron_cleated": false,
		"labor_cp": 18,
	},
}

const CARRIAGE_CLASS_ORDER: Array[String] = [
	"sprung_royal_coach",
	"broad_freight_wain",
	"siege_gun_carriage",
	"peasant_tumbrel_cart",
]

const CARRIAGE_CLASS_SPECS := {
	"sprung_royal_coach": {
		"id": "sprung_royal_coach",
		"label": "Leather-Thoroughbrace Sprung Royal Travelling Coach",
		"diorama_id": "coachbuilders_sprung_state_coach_barn",
		"wheels_required": 4,
		"body_build_cp": 380,
		"base_value_cp": 1150,
		"base_weight_kg": 1150,
		"base_load_capacity_kg": 750,
		"speed_bonus_bp": COACH_SPEED_BONUS_BP,
		"fatigue_reduction_bp": COACH_FATIGUE_REDUCTION_BP,
		"load_capacity_bonus_bp": 0,
		"axle_snap_reduction_bp": 2500,
		"uses_heraldry": true,
		"suspension": "leather_thoroughbrace_swan_neck",
		"promotion_reason": "royal_sprung_travelling_coach_deed",
	},
	"broad_freight_wain": {
		"id": "broad_freight_wain",
		"label": "Broad-Wheeled Iron-Shod Freight Wain (6-Inch Rims)",
		"diorama_id": "heavy_caravan_wain_and_spoke_yard",
		"wheels_required": 4,
		"body_build_cp": 260,
		"base_value_cp": 860,
		"base_weight_kg": 1450,
		"base_load_capacity_kg": 3200,   # +45% over standard 2,200 kg covered trade wagon!
		"speed_bonus_bp": 0,
		"fatigue_reduction_bp": 1000,
		"load_capacity_bonus_bp": WAIN_LOAD_BONUS_BP,
		"axle_snap_reduction_bp": WAIN_AXLE_SNAP_REDUCTION_BP,
		"uses_heraldry": false,
		"suspension": "iron_bound_oak_bolster",
		"promotion_reason": "broad_wheeled_caravan_wain_deed",
	},
	"siege_gun_carriage": {
		"id": "siege_gun_carriage",
		"label": "Reinforced Oak Siege Gun-Carriage & Limber Train",
		"diorama_id": "siege_artillery_limber_park",
		"wheels_required": 4,
		"body_build_cp": 440,
		"base_value_cp": 1340,
		"base_weight_kg": 2400,          # Heavy cheek-trunnions + bronze siege bombard (combined ~4,600 kg laden)
		"base_load_capacity_kg": 2800,
		"speed_bonus_bp": 0,
		"fatigue_reduction_bp": 0,
		"load_capacity_bonus_bp": 3000,
		"axle_snap_reduction_bp": 6500,
		"uses_heraldry": true,
		"suspension": "iron_strapped_oak_cheek_trunnions",
		"promotion_reason": "royal_siege_gun_carriage_commission",
	},
	"peasant_tumbrel_cart": {
		"id": "peasant_tumbrel_cart",
		"label": "Light Two-Wheeled Tumbrel & Harvest Cart",
		"diorama_id": "wheelwright_tyring_platform_and_pit",
		"wheels_required": 2,
		"body_build_cp": 75,
		"base_value_cp": 220,
		"base_weight_kg": 380,
		"base_load_capacity_kg": 650,
		"speed_bonus_bp": 0,
		"fatigue_reduction_bp": 0,
		"load_capacity_bonus_bp": 0,
		"axle_snap_reduction_bp": 0,
		"uses_heraldry": false,
		"suspension": "rigid_ash_shafts",
		"promotion_reason": "harvest_tumbrel_cart_deed",
	},
}

const FALLBACK_WORKSHOPS := [
	{"settlement_id": 6401, "name": "Crownhaven Royal Coachworks",  "settlement_name": "Crownhaven",  "realm_name": "Crown of Valenmere", "culture_id": "imperial",   "specialty": "sprung_royal_coach"},
	{"settlement_id": 6402, "name": "Bridgeford Wain & Spoke Yard", "settlement_name": "Bridgeford",  "realm_name": "Crown of Valenmere", "culture_id": "hearthfolk", "specialty": "broad_freight_wain"},
	{"settlement_id": 6403, "name": "Ironmarch Ordnance Park",      "settlement_name": "Ashwick",     "realm_name": "March of Ashwick",   "culture_id": "forgefolk",  "specialty": "siege_gun_carriage"},
]

# ==============================================================================
# Authoritative Pure-Integer State (ZERO floats; Losslessly Persisted via $i64)
# ==============================================================================

var world_seed: int = 7401740174017401
var current_tick: int = 2880
var current_year: int = 118
var current_day: int = 2

var next_workshop_seq: int = 1
var next_wheel_seq: int = 1
var next_carriage_seq: int = 1
var next_dispatch_seq: int = 1
var next_inspection_seq: int = 1
var next_event_seq: int = 1

## Zero-drift copper conservation accounting ledgers
var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0
var total_rebates_credited_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"workshop_count": 0,
}

var workshops: Array[Dictionary] = []
var slots: Dictionary = {}                 # int player_slot -> strictly isolated wheelwright state
var wheels: Dictionary = {}                # int wheel_id ($i64) -> Wheel record
var carriages: Dictionary = {}             # int carriage_id ($i64) -> Built Carriage record
var dispatches: Dictionary = {}            # int dispatch_id ($i64) -> Road/Caravan/Siege dispatch record
var inspections: Dictionary = {}           # int inspection_id ($i64) -> Turnpike rim inspection record
var road_rut_by_corridor: Dictionary = {}  # String corridor_key -> int accumulated road_rut_damage_bp
var incident_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-owning live cross-subsystem references (re-attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var forestry_sim: ForestryGlassworksSim = null
var mining_sim: MiningFoundrySim = null
var armoury_sim: RoyalArmourySim = null
var post_roads_sim: PostRoadsSim = null
var caravan_sim: CaravanRouteSim = null
var mercenary_sim: MercenaryCompanySim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 7401740174017401, p_tick: int = 2880, p_year: int = 118) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_workshops()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in WHEELWRIGHT_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_ledger: ItemLedger = null,
	p_forestry: ForestryGlassworksSim = null,
	p_mining: MiningFoundrySim = null,
	p_armoury: RoyalArmourySim = null,
	p_post_roads: PostRoadsSim = null,
	p_caravan: CaravanRouteSim = null,
	p_mercenary: MercenaryCompanySim = null,
	p_weather: WeatherClimateSim = null,
	p_trial: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_ledger != null:
		item_ledger = p_ledger
	if p_forestry != null:
		forestry_sim = p_forestry
	if p_mining != null:
		mining_sim = p_mining
	if p_armoury != null:
		armoury_sim = p_armoury
	if p_post_roads != null:
		post_roads_sim = p_post_roads
	if p_caravan != null:
		caravan_sim = p_caravan
	if p_mercenary != null:
		mercenary_sim = p_mercenary
	if p_weather != null:
		weather_sim = p_weather
	if p_trial != null:
		trial_sim = p_trial
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


# ==============================================================================
# Integer & Lossless $i64 Helpers
# ==============================================================================

static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_workshop_id(settlement_id: int) -> int:
	var seq := next_workshop_seq
	next_workshop_seq += 1
	return _alloc_id64(WORKSHOP_ID_TAG, settlement_id ^ (seq * 4129), RealmRng.STREAM_CNT_BUILDING_PLAN, seq)


func _alloc_wheel_id(slot_id: int, workshop_id: int) -> int:
	var seq := next_wheel_seq
	next_wheel_seq += 1
	return _alloc_id64(WHEEL_ID_TAG, workshop_id ^ (slot_id * 65537 + seq * 131), RealmRng.STREAM_CRF_PROFILE, seq)


func _alloc_carriage_id(slot_id: int, workshop_id: int) -> int:
	var seq := next_carriage_seq
	next_carriage_seq += 1
	return _alloc_id64(CARRIAGE_ID_TAG, workshop_id ^ (slot_id * 131071 + seq * 257), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_dispatch_id(slot_id: int, carriage_id: int) -> int:
	var seq := next_dispatch_seq
	next_dispatch_seq += 1
	return _alloc_id64(DISPATCH_ID_TAG, carriage_id ^ (slot_id * 99991 + seq * 193), RealmRng.STREAM_ECO_CARAVAN, seq)


func _alloc_inspection_id(slot_id: int, carriage_id: int) -> int:
	var seq := next_inspection_seq
	next_inspection_seq += 1
	return _alloc_id64(INSPECTION_ID_TAG, carriage_id ^ (slot_id * 524287 + seq * 83), RealmRng.STREAM_POL_JUSTICE, seq)


func _seed_fallback_workshops() -> void:
	workshops.clear()
	next_workshop_seq = 1
	for i in FALLBACK_WORKSHOPS.size():
		var row: Dictionary = FALLBACK_WORKSHOPS[i]
		var sid := int(row["settlement_id"])
		var wid := _alloc_workshop_id(sid)
		var cid := String(row["culture_id"])
		var arms := HeraldryGenerator.generate_arms(world_seed, wid ^ (i * 97 + 13), cid, {
			"entity_kind": "royal_coachworks",
			"entity_name": String(row["name"]),
			"banner_shape": "swallowtail",
			"division": "per_pale" if i == 0 else ("chevron" if i == 1 else "quarterly"),
			"field_primary": "gules" if i == 0 else ("azure" if i == 1 else "sable"),
			"field_secondary": "azure" if i == 0 else ("or" if i == 1 else "gules"),
			"charge": "crown" if i == 0 else ("oak" if i == 1 else "tower"),
			"charge_tincture": "or" if i != 1 else "argent",
		})
		workshops.append({
			"workshop_id": wid,
			"workshop_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": String(row["settlement_name"]),
			"realm_name": String(row["realm_name"]),
			"workshop_name": String(row["name"]),
			"culture_id": cid,
			"specialty": String(row["specialty"]),
			"patron_arms": arms,
		})
	chronicle_meta["workshop_count"] = workshops.size()


## Anchors wheelwright & coachbuilding yards directly onto live C++ Chronicle settlements!
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	if chronicle.has_method(&"get_year"):
		current_year = maxi(current_year, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var realms_by_id := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	var srows: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			srows.append((sv as Dictionary).duplicate(true))
	srows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("population", a.get("pop", 0)))
		var pb := int(b.get("population", b.get("pop", 0)))
		if pa != pb:
			return pa > pb
		return int(a["id"]) < int(b["id"])
	)

	var specialties: Array[String] = ["sprung_royal_coach", "broad_freight_wain", "siege_gun_carriage", "peasant_tumbrel_cart"]
	var titles: Array[String] = ["Royal Coachworks", "Wain & Spoke Yard", "Siege Ordnance Park", "Shire Wheelwright"]
	workshops.clear()
	next_workshop_seq = 1
	var count := mini(4, srows.size())
	for i in range(count):
		var sd: Dictionary = srows[i]
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "Coachyard %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Coachyard %d" % (i + 1)
		var rid := int(sd.get("owner", 0))
		var rname := String((realms_by_id.get(rid, {}) as Dictionary).get("name", "Crown Realm"))
		var cid := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		var wid := _alloc_workshop_id(sid)
		var wname := "%s %s" % [sname, titles[i % titles.size()]]
		var arms := HeraldryGenerator.generate_arms(world_seed, wid ^ (sid * 19 + i * 31), cid, {
			"entity_kind": "royal_coachworks",
			"entity_name": wname,
			"banner_shape": "swallowtail",
		})
		workshops.append({
			"workshop_id": wid,
			"workshop_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"realm_name": rname,
			"workshop_name": wname,
			"culture_id": cid,
			"specialty": specialties[i % specialties.size()],
			"patron_arms": arms,
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"workshop_count": workshops.size(),
	}
	return {
		"ok": true,
		"workshop_count": workshops.size(),
		"chronicle_state_hash": c_hash,
	}


# ==============================================================================
# Player Slot Lifecycle (Strict 2-Player Co-op Isolation — ZERO Singletons)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		join_slot(slot, person_id, "Wheelwright_%d" % slot)
	else:
		(slots[slot] as Dictionary)["active"] = true
		if person_id != 0:
			(slots[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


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
		clean_name = "Wheelwright_%d" % player_slot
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
		"wheel_ids": [],                  # Array[int] ($i64)
		"carriage_ids": [],               # Array[int] ($i64)
		"dispatch_ids": [],               # Array[int] ($i64)
		"inspection_ids": [],             # Array[int] ($i64)
		"hub_splits_suffered": 0,
		"felloes_charred_ruined": 0,
		"cold_tire_slips": 0,
		"turnpike_fines_count": 0,
		"turnpike_fines_paid_cp": 0,
		"turnpike_rebates_earned_cp": 0,
		"tolls_paid_cp": 0,
		"gross_revenue_cp": 0,
		"vendor_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	if trial_sim != null:
		trial_sim.ensure_slot(player_slot, start_coin_cp, 15)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	return (slots[player_slot] as Dictionary).duplicate(true) if slots.has(player_slot) else {}


func get_wheel(wheel_id: int) -> Dictionary:
	return (wheels[wheel_id] as Dictionary).duplicate(true) if wheels.has(wheel_id) else {}


func get_carriage(carriage_id: int) -> Dictionary:
	return (carriages[carriage_id] as Dictionary).duplicate(true) if carriages.has(carriage_id) else {}


func get_dispatch(dispatch_id: int) -> Dictionary:
	return (dispatches[dispatch_id] as Dictionary).duplicate(true) if dispatches.has(dispatch_id) else {}


func get_inspection(inspection_id: int) -> Dictionary:
	return (inspections[inspection_id] as Dictionary).duplicate(true) if inspections.has(inspection_id) else {}


func list_wheels_for_slot(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for wid: int in _sorted_int_keys(wheels):
		var w: Dictionary = wheels[wid]
		if int(w["owner_slot"]) == player_slot:
			out.append(w.duplicate(true))
	return out


func list_carriages_for_slot(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid: int in _sorted_int_keys(carriages):
		var c: Dictionary = carriages[cid]
		if int(c["owner_slot"]) == player_slot:
			out.append(c.duplicate(true))
	return out


## Verifies exact copper-pence conservation across ALL slots + Crown Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_vendor := 0
	var sum_crown_in := 0
	var sum_rebates := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
		sum_crown_in += int(st["turnpike_fines_paid_cp"]) + int(st["tolls_paid_cp"])
		sum_rebates += int(st["turnpike_rebates_earned_cp"])
	var lhs := sum_current + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and sum_vendor == vendor_sink_cp and sum_crown_in == crown_treasury_cp and sum_gross == total_gross_revenue_cp and sum_rebates == total_rebates_credited_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"total_rebates_credited_cp": total_rebates_credited_cp,
	}


# ==============================================================================
# Authoritative CommandOps Entry Point (Slot-Scoped, Zero Singleton Leakage)
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var res: Dictionary
	match op:
		&"wheelwright_assemble_wheel":
			res = assemble_wheel(
				player_slot,
				int(args["workshop_index"]),
				String(args["wheel_class"]),
				int(args["elm_seasoning_months"]),
				int(args["rim_width_in_d"]),
				args,
				ctx
			)
		&"wheelwright_shrink_fit_tire":
			res = shrink_fit_iron_tire(
				player_slot,
				int(args["wheel_id"]),
				int(args["hoop_temp_dc"]),
				int(args["quench_delay_sec"]),
				args,
				ctx
			)
		&"wheelwright_build_carriage":
			res = build_carriage(
				player_slot,
				int(args["workshop_index"]),
				String(args["carriage_class"]),
				args["wheel_ids"] as Array,
				args,
				ctx
			)
		&"wheelwright_dispatch_road_train":
			res = dispatch_road_train(
				player_slot,
				int(args["carriage_id"]),
				String(args["corridor_key"]),
				int(args["cargo_kg"]),
				args,
				ctx
			)
		&"wheelwright_inspect_turnpike_rim":
			res = inspect_turnpike_rim(
				player_slot,
				int(args["carriage_id"]),
				String(args["corridor_key"]),
				int(args["cargo_kg"]),
				args,
				ctx
			)
		_:
			return {"ok": false, "error": "unknown_wheelwright_op:%s" % String(op)}

	if bool(res.get("ok", false)) or bool(res.get("recorded", false)):
		var st: Dictionary = slots[player_slot]
		st["command_seq"] = int(st["command_seq"]) + 1
		command_history.append({
			"seq": command_history.size() + 1,
			"slot_id": player_slot,
			"slot_seq": int(st["command_seq"]),
			"tick": current_tick,
			"op": String(op),
			"summary": String(res.get("event_code", res.get("error", String(op)))),
		})
	return res


# ==============================================================================
# 1. Seasoned Timber Wheelbuilding (ForestryGlassworksSim Coupling + hub_check_split)
# ==============================================================================

@warning_ignore("integer_division")
func assemble_wheel(
	player_slot: int,
	workshop_index: int,
	wheel_class: String,
	elm_seasoning_months: int,
	rim_width_in_d: int,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if workshop_index < 0 or workshop_index >= workshops.size():
		return {"ok": false, "error": "invalid_workshop_index"}
	var wcls := wheel_class.strip_edges().to_lower()
	if not WHEEL_CLASS_SPECS.has(wcls):
		return {"ok": false, "error": "unknown_wheel_class:%s" % wcls}
	if elm_seasoning_months < 0 or elm_seasoning_months > 240:
		return {"ok": false, "error": "invalid_elm_seasoning_months"}
	if rim_width_in_d < 15 or rim_width_in_d > 100:
		return {"ok": false, "error": "rim_width_out_of_range"}

	var wspec: Dictionary = WHEEL_CLASS_SPECS[wcls]
	var ws: Dictionary = workshops[workshop_index]
	var st: Dictionary = slots[player_slot]
	var eff_forestry: ForestryGlassworksSim = ctx.get("forestry_sim", forestry_sim) as ForestryGlassworksSim
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger) as ItemLedger

	var ash_cleft := bool(args.get("ash_spokes_cleft", true))
	var oak_bent := bool(args.get("oak_felloes_bent", true))
	var dish_deg := clampi(int(args.get("dish_camber_deg", int(wspec["dish_camber_deg"]))), 0, 10)
	var iron_cleated := bool(args.get("iron_cleated", bool(wspec["iron_cleated"])))

	# Couple live with ForestryGlassworksSim seasoned timber inventory when available!
	var timber_source := "market_timber_yard"
	var forestry_compartment_name := ""
	var timber_cost_cp := SEASONED_TIMBER_MARKET_CP if elm_seasoning_months >= MIN_ELM_SEASONING_MONTHS else GREEN_TIMBER_MARKET_CP
	if eff_forestry != null and eff_forestry.is_slot_active(player_slot):
		var fst: Dictionary = eff_forestry.slots[player_slot]
		var avail_knees := int(fst.get("seasoned_oak_knees", 0))
		var avail_oak := int(fst.get("oak_timber_tons", 0))
		if elm_seasoning_months >= MIN_ELM_SEASONING_MONTHS and (avail_knees >= 1 or avail_oak >= 2):
			if avail_knees >= 1:
				fst["seasoned_oak_knees"] = avail_knees - 1
				timber_source = "forestry_seasoned_stock"
			else:
				fst["oak_timber_tons"] = avail_oak - 2
				timber_source = "forestry_oak_yard"
			timber_cost_cp = maxi(12, timber_cost_cp - FORESTRY_TIMBER_DISCOUNT_CP)
			var cids := eff_forestry.list_compartment_ids()
			if not cids.is_empty():
				forestry_compartment_name = String(eff_forestry.get_compartment(cids[0]).get("woodland_name", ""))
		elif elm_seasoning_months < MIN_ELM_SEASONING_MONTHS and avail_oak >= 1:
			fst["oak_timber_tons"] = avail_oak - 1
			timber_source = "forestry_green_felling"
			timber_cost_cp = maxi(8, GREEN_TIMBER_MARKET_CP - 10)

	var total_cost_cp := timber_cost_cp + int(wspec["labor_cp"])
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_wheel", "needed_cp": total_cost_cp, "have_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var wid := _alloc_wheel_id(player_slot, int(ws["workshop_id"]))
	var is_seasoned := elm_seasoning_months >= MIN_ELM_SEASONING_MONTHS
	var hub_check_split := not is_seasoned
	# Side-thrust resistance peaks at exact 5° conical dish camber with cleft ash spokes & bent oak felloes!
	var camber_penalty_bp := absi(dish_deg - STANDARD_DISH_CAMBER_DEG) * 450
	var lateral_thrust_bp := clampi(
		9200 - camber_penalty_bp + (400 if ash_cleft else -900) + (300 if oak_bent else -700),
		3500,
		9900
	)
	var integrity_bp := 2200 if hub_check_split else clampi(8400 + mini(600, (elm_seasoning_months - MIN_ELM_SEASONING_MONTHS) * 15) - camber_penalty_bp / 2, 6500, 9600)
	var status := "condemned_hub_split" if hub_check_split else "awaiting_iron_tire"

	var rec := {
		"wheel_id": wid,
		"owner_slot": player_slot,
		"workshop_id": int(ws["workshop_id"]),
		"workshop_name": String(ws["workshop_name"]),
		"wheel_class": wcls,
		"label": String(wspec["label"]),
		"elm_nave_seasoning_months": elm_seasoning_months,
		"elm_seasoned": is_seasoned,
		"ash_spokes_cleft": ash_cleft,
		"spoke_count": int(wspec["spokes"]),
		"oak_felloes_bent": oak_bent,
		"felloe_count": int(wspec["felloes"]),
		"dish_camber_deg": dish_deg,
		"diameter_in_d": int(wspec["diameter_in_d"]),
		"rim_width_in_d": rim_width_in_d,
		"iron_cleated": iron_cleated,
		"timber_source": timber_source,
		"forestry_compartment": forestry_compartment_name,
		"lateral_thrust_bp": lateral_thrust_bp,
		"structural_integrity_bp": integrity_bp,
		"hub_check_split": hub_check_split,
		"tire_fitted": false,
		"tire_compression_bp": 0,
		"hoop_temp_dc": 0,
		"quench_delay_sec": 0,
		"felloe_charred_ruin": false,
		"cold_tire_slip_fail": false,
		"iron_source": "",
		"status": status,
		"mounted_carriage_id": 0,
		"cost_cp": total_cost_cp,
		"built_tick": current_tick,
	}
	wheels[wid] = rec
	(st["wheel_ids"] as Array).append(wid)

	if hub_check_split:
		st["hub_splits_suffered"] = int(st["hub_splits_suffered"]) + 1
		var msg := "HUB CHECK-SPLIT on %s! Unseasoned green elm nave (%d mo < 36 mo) cracked radially along spoke mortises — wheel condemned!" % [
			String(wspec["label"]), elm_seasoning_months
		]
		_record_incident(player_slot, wid, "hub_check_split", elm_seasoning_months, msg)
		_push_notice(player_slot, "event.Crafted", int(ws["chronicle_settlement_id"]), msg, 0.72, false)
		return {
			"ok": false,
			"recorded": true,
			"error": "hub_check_split",
			"event_code": "hub_check_split",
			"wheel_id": wid,
			"hub_check_split": true,
			"elm_seasoning_months": elm_seasoning_months,
			"min_required_months": MIN_ELM_SEASONING_MONTHS,
			"structural_integrity_bp": integrity_bp,
			"cost_cp": total_cost_cp,
			"wheel": rec.duplicate(true),
		}

	return {
		"ok": true,
		"event_code": "wheel_assembled_seasoned",
		"wheel_id": wid,
		"hub_check_split": false,
		"dish_camber_deg": dish_deg,
		"rim_width_in_d": rim_width_in_d,
		"lateral_thrust_bp": lateral_thrust_bp,
		"structural_integrity_bp": integrity_bp,
		"timber_source": timber_source,
		"cost_cp": total_cost_cp,
		"wheel": rec.duplicate(true),
	}


# ==============================================================================
# 2. Live C++ MatterSim Heated Iron-Tire Shrink-Fitting (720–820°C vs >=980°C & <200°C)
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


## Pure fixed-point Shrink-Fit Thermal Profile Sampler (`100°C..1100°C`) for Showcase Ledger charts!
@warning_ignore("integer_division")
static func sample_shrink_fit_thermal_curve() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t_c in range(100, 1101, 50):
		var t_dc := t_c * 10
		# Iron hoop radial thermal expansion in hundredths of percent (~12e-6 / °C -> ~0.9% at 760°C)
		var exp_bp := clampi((maxi(0, t_c - 20) * 12) / 10, 0, 1400)
		var comp_bp := 0
		var char_risk_bp := 0
		var band := "cold_slip"
		if t_c < 200:
			comp_bp = clampi(t_c * 9, 600, 1800)
			char_risk_bp = 0
			band = "cold_tire_slip_fail"
		elif t_c < 720:
			comp_bp = clampi(1800 + ((t_c - 200) * 7400) / 520, 1800, 9200)
			char_risk_bp = clampi(((t_c - 400) * 600) / 320, 0, 600) if t_c > 400 else 0
			band = "underheated_weak"
		elif t_c <= 820:
			var dist := absi(t_c - 760)
			comp_bp = clampi(9850 - dist * 4, 9550, 9880)
			char_risk_bp = 200
			band = "cherry_red_sweet_spot"
		elif t_c < 980:
			comp_bp = clampi(9500 - ((t_c - 820) * 2800) / 160, 6700, 9500)
			char_risk_bp = clampi(1500 + ((t_c - 820) * 7000) / 160, 1500, 8500)
			band = "scorch_danger"
		else:
			comp_bp = clampi(3200 - (t_c - 980) * 10, 1200, 3200)
			char_risk_bp = clampi(9200 + (t_c - 980) * 5, 9200, 9950)
			band = "felloe_charred_ruin"
		out.append({
			"temp_c": t_c,
			"temp_dc": t_dc,
			"expansion_bp": exp_bp,
			"compression_bp": comp_bp,
			"char_risk_bp": char_risk_bp,
			"band": band,
		})
	return out


## Runs a LIVE C++ `MatterSim` Iron-Tire Shrink-Fitting & Water-Trough Quench Probe!
##   - Builds circular stone tyring plate (`stone`), inner oak felloe wheel rim (`wood`),
##     outer wrought-iron tire hoop (`iron`), and cold-water quench trough (`water`).
##   - At `720..820°C` (`7200..8200 dc`) + immediate cold-water dousing (`quench_delay_sec <= 8`):
##     water flashes into live C++ `MatterSim` `steam` (`steam_cells > 0`), rapidly cools the iron
##     hoop to lock radial compression (`tire_compression_bp >= 9500`), while keeping `fire_cells == 0`
##     and `char_cells == 0` (ZERO oak felloe ignition!).
##   - At `>= 980°C` (`>= 9800 dc`) OR delayed quench (`quench_delay_sec >= 18`):
##     extreme thermal conduction ignites live C++ `MatterSim` oak felloe charring/fire
##     (`fire_cells > 0` or `char_cells > 0`) -> `felloe_charred_ruin = true`!
##   - At `< 200°C` (`< 2000 dc`): no thermal expansion/contraction (`steam_cells == 0`,
##     `tire_compression_bp <= 1800`) -> `cold_tire_slip_fail = true`!
@warning_ignore("integer_division")
static func run_tire_shrink_fit_matter_probe(
	hoop_temp_dc: int,
	quench_delay_sec: int,
	rim_width_in_d: int = 60
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 10, 16)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	# Local tyring-plate calibration: oak felloe ignites around 315°C if unquenched/overheated!
	if reg.rows.has("wood"):
		var wd: Dictionary = reg.rows["wood"]
		wd["ignite"] = 315.0
		wd["burn_temp"] = 580.0
		wd["burn_into"] = "char"
		wd["flame"] = "fire"
		wd["smoke"] = "smoke"
		wd["fuel"] = 8.0
		wd["conductivity"] = 0.35
	if reg.rows.has("iron"):
		var ir: Dictionary = reg.rows["iron"]
		ir["melt"] = 1538.0
		ir["conductivity"] = 5.5
		ir["heat_capacity"] = 1.2

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 3.0, 8.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_fire := int(mids.get("fire", 15))
	var id_char := int(mids.get("char", 17))

	# Circular sunken stone Tyring Plate base (`y = 0..1`)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 15), id_stone, true)

	# Build horizontal oak wheel felloe ring (radius 3..4, y = 2..3) & outer wrought-iron tire hoop (radius 5, y = 2..3)
	var cx := 8
	var cz := 8
	var oak_cells: Array[Vector3i] = []
	var iron_cells: Array[Vector3i] = []
	var quench_ring_cells: Array[Vector3i] = []
	for x in range(1, 15):
		for z in range(1, 15):
			var dx := x - cx
			var dz := z - cz
			var d2 := dx * dx + dz * dz
			for y in range(2, 4):
				var p := Vector3i(x, y, z)
				if d2 >= 6 and d2 <= 18:
					msim.call(&"set_cell", p, id_wood, true)
					msim.call(&"set_temperature", p, 22.0)
					oak_cells.append(p)
				elif d2 >= 19 and d2 <= 29:
					msim.call(&"set_cell", p, id_iron, true)
					iron_cells.append(p)
				elif d2 >= 30 and d2 <= 42:
					quench_ring_cells.append(p)

	var hoop_c := clampf(float(hoop_temp_dc) / 10.0, 20.0, 1250.0)
	for ip: Vector3i in iron_cells:
		msim.call(&"set_temperature", ip, hoop_c)

	var is_overheated := hoop_temp_dc >= OVERHEAT_CHAR_DC
	var is_delayed_quench := (quench_delay_sec >= CHAR_QUENCH_DELAY_SEC) and (hoop_temp_dc >= 6500)
	var is_cold_fit := hoop_temp_dc < COLD_FIT_MAX_DC
	var will_char := is_overheated or is_delayed_quench

	# Phase A: Contact dwell before water-bucket quench!
	var dwell_ticks := 10 if will_char else (2 if not is_cold_fit else 4)
	if will_char:
		# Extreme thermal transfer / delayed dousing heats the oak felloe contact perimeter above 315°C ignition!
		for op: Vector3i in oak_cells:
			var dx := op.x - cx
			var dz := op.z - cz
			if dx * dx + dz * dz >= 13:
				msim.call(&"set_temperature", op, 540.0 if is_overheated else 430.0)
				if op.y == 3:
					msim.call(&"set_cell", Vector3i(op.x, 4, op.z), id_fire, false)
					msim.call(&"set_temperature", Vector3i(op.x, 4, op.z), 620.0 if is_overheated else 480.0)

	var hoop_peak_c := hoop_c
	var oak_peak_c := 22.0
	var fire_cells := 0
	var char_cells := 0
	var steam_cells := 0
	var thermal_curve_dc: Array[int] = []

	for _d in range(dwell_ticks):
		msim.call(&"step", 0.05)
		var s_hoop := 0.0
		var s_oak := 20.0
		var s_fire := 0
		var s_char := 0
		for ip: Vector3i in iron_cells:
			var tc := float(msim.call(&"get_temperature", ip))
			if is_finite(tc):
				s_hoop = maxf(s_hoop, tc)
		for op: Vector3i in oak_cells:
			var tc := float(msim.call(&"get_temperature", op))
			if is_finite(tc):
				s_oak = maxf(s_oak, tc)
			var mid := int(msim.call(&"get_cell", op))
			if mid == id_char:
				s_char += 1
			elif mid == id_fire:
				s_fire += 1
		for x in range(2, 14):
			for y in range(2, 8):
				for z in range(2, 14):
					var m := int(msim.call(&"get_cell", Vector3i(x, y, z)))
					if m == id_fire:
						s_fire += 1
					elif m == id_char:
						s_char += 1
		hoop_peak_c = maxf(hoop_peak_c, s_hoop)
		oak_peak_c = maxf(oak_peak_c, s_oak)
		fire_cells = maxi(fire_cells, s_fire)
		char_cells = maxi(char_cells, s_char)
		thermal_curve_dc.append(int(round(s_hoop * 10.0)))

	# Phase B: Cold-Water Bucket Quench poured around the tyring plate!
	var apply_water := (not is_cold_fit) and (quench_delay_sec <= 60)
	if apply_water:
		for qp: Vector3i in quench_ring_cells:
			msim.call(&"set_cell", qp, id_water, false)
			# Water contacting cherry-red iron flashes into billowing steam while outer ring stays cold 16°C!
			msim.call(&"set_temperature", qp, 98.0 if hoop_temp_dc >= 5500 else 18.0)
		if not will_char:
			# Immediate bucket splash cools outer hoop top directly before heat can soak inward to the oak felloe!
			for ip: Vector3i in iron_cells:
				msim.call(&"set_cell", Vector3i(ip.x, 4, ip.z), id_water, false)
				msim.call(&"set_temperature", Vector3i(ip.x, 4, ip.z), 96.0)
				msim.call(&"set_temperature", ip, maxf(180.0, hoop_c * 0.42))

	var hoop_post_c := hoop_c
	for _q in range(10):
		msim.call(&"step", 0.05)
		var q_steam := 0
		var q_fire := 0
		var q_char := 0
		var q_hoop_sum := 0.0
		var q_hoop_n := 0
		for x in range(1, 15):
			for y in range(2, 9):
				for z in range(1, 15):
					var m := int(msim.call(&"get_cell", Vector3i(x, y, z)))
					if m == id_steam:
						q_steam += 1
					elif m == id_fire:
						q_fire += 1
					elif m == id_char:
						q_char += 1
		for ip: Vector3i in iron_cells:
			var tc := float(msim.call(&"get_temperature", ip))
			if is_finite(tc):
				q_hoop_sum += tc
				q_hoop_n += 1
		for op: Vector3i in oak_cells:
			var tc := float(msim.call(&"get_temperature", op))
			if is_finite(tc) and tc > oak_peak_c:
				oak_peak_c = tc
		steam_cells = maxi(steam_cells, q_steam)
		fire_cells = maxi(fire_cells, q_fire)
		char_cells = maxi(char_cells, q_char)
		if q_hoop_n > 0:
			hoop_post_c = q_hoop_sum / float(q_hoop_n)
		thermal_curve_dc.append(int(round(hoop_post_c * 10.0)))

	var hoop_peak_dc := int(round(hoop_peak_c * 10.0))
	var hoop_post_dc := int(round(hoop_post_c * 10.0))
	var oak_peak_dc := int(round(oak_peak_c * 10.0))
	var thermal_contraction_dc := maxi(0, hoop_peak_dc - hoop_post_dc)

	var felloe_charred_ruin := will_char and (fire_cells > 0 or char_cells > 0 or oak_peak_dc >= 3400)
	var cold_tire_slip_fail := is_cold_fit
	var in_sweet_spot := (not felloe_charred_ruin) and (not cold_tire_slip_fail) \
		and hoop_temp_dc >= SHRINK_FIT_LO_DC and hoop_temp_dc <= SHRINK_FIT_HI_DC \
		and quench_delay_sec <= MAX_SAFE_QUENCH_DELAY_SEC \
		and fire_cells == 0 and char_cells == 0 and steam_cells > 0

	var compression_bp := 0
	if cold_tire_slip_fail:
		compression_bp = clampi(hoop_temp_dc / 2, 400, 1600)
	elif felloe_charred_ruin:
		compression_bp = 2400
	elif in_sweet_spot:
		var dist_ideal := absi(hoop_temp_dc - SHRINK_FIT_IDEAL_DC)
		var broad_bonus := 120 if rim_width_in_d >= BROAD_RIM_MIN_IN_D else 0
		compression_bp = clampi(9820 - (dist_ideal / 4) - quench_delay_sec * 18 + broad_bonus, 9550, 9940)
	else:
		# Warm but off-window (200..719°C or 821..979°C with fast quench)
		compression_bp = clampi(5200 + (hoop_temp_dc * 4) / 10, 5200, 8900)

	return {
		"ok": true,
		"hoop_temp_dc": hoop_temp_dc,
		"quench_delay_sec": quench_delay_sec,
		"hoop_peak_temp_dc": hoop_peak_dc,
		"hoop_post_quench_dc": hoop_post_dc,
		"oak_peak_temp_dc": oak_peak_dc,
		"thermal_contraction_dc": thermal_contraction_dc,
		"steam_cells": steam_cells,
		"fire_cells": fire_cells,
		"char_cells": char_cells,
		"tire_compression_bp": compression_bp,
		"in_sweet_spot": in_sweet_spot,
		"felloe_charred_ruin": felloe_charred_ruin,
		"cold_tire_slip_fail": cold_tire_slip_fail,
		"thermal_curve_dc": thermal_curve_dc,
	}


@warning_ignore("integer_division")
func shrink_fit_iron_tire(
	player_slot: int,
	wheel_id: int,
	hoop_temp_dc: int,
	quench_delay_sec: int,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not wheels.has(wheel_id):
		return {"ok": false, "error": "unknown_wheel_id"}
	var w: Dictionary = wheels[wheel_id]
	if int(w["owner_slot"]) != player_slot:
		return {"ok": false, "error": "wheel_owned_by_other_slot"}
	if bool(w["hub_check_split"]) or String(w["status"]) == "condemned_hub_split":
		return {"ok": false, "error": "cannot_tire_condemned_split_wheel"}
	if bool(w["tire_fitted"]):
		return {"ok": false, "error": "wheel_already_tired"}
	if hoop_temp_dc < 150 or hoop_temp_dc > 13500:
		return {"ok": false, "error": "hoop_temp_out_of_range"}
	if quench_delay_sec < 0 or quench_delay_sec > 300:
		return {"ok": false, "error": "quench_delay_out_of_range"}

	var st: Dictionary = slots[player_slot]
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger) as ItemLedger
	var eff_mining: MiningFoundrySim = ctx.get("mining_sim", mining_sim) as MiningFoundrySim
	var eff_armoury: RoyalArmourySim = ctx.get("armoury_sim", armoury_sim) as RoyalArmourySim

	# Couple live with MiningFoundrySim / RoyalArmourySim wrought iron & forged axle skeins!
	var iron_source := "market_ironmonger"
	var iron_cost_cp := WROUGHT_IRON_HOOP_MARKET_CP + (14 if int(w["rim_width_in_d"]) >= BROAD_RIM_MIN_IN_D else 0)
	if eff_mining != null and eff_mining.is_slot_active(player_slot):
		var mst: Dictionary = eff_mining.slots[player_slot]
		var stamp_inv: Dictionary = mst.get("stamped_ore_stock", {}) if mst.get("stamped_ore_stock") is Dictionary else {}
		var ore_inv: Dictionary = mst.get("raw_ore_stock", {}) if mst.get("raw_ore_stock") is Dictionary else {}
		var s_hem := int(stamp_inv.get("hematite_iron", 0))
		var r_hem := int(ore_inv.get("hematite_iron", 0))
		var r_bog := int(ore_inv.get("bog_iron", 0))
		if s_hem >= 1:
			stamp_inv["hematite_iron"] = s_hem - 1
			iron_source = "mining_foundry_hematite"
			iron_cost_cp = maxi(18, iron_cost_cp - FOUNDRY_IRON_DISCOUNT_CP)
		elif r_hem >= 1:
			ore_inv["hematite_iron"] = r_hem - 1
			iron_source = "mining_foundry_hematite"
			iron_cost_cp = maxi(18, iron_cost_cp - FOUNDRY_IRON_DISCOUNT_CP)
		elif r_bog >= 1:
			ore_inv["bog_iron"] = r_bog - 1
			iron_source = "mining_foundry_bog_iron"
			iron_cost_cp = maxi(22, iron_cost_cp - 12)
	elif eff_armoury != null and eff_armoury.is_slot_active(player_slot):
		iron_source = "royal_armoury_forge"
		iron_cost_cp = maxi(22, iron_cost_cp - 14)

	var total_cost_cp := iron_cost_cp + QUENCH_FUEL_CP
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_tyring", "needed_cp": total_cost_cp, "have_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	var run_live := bool(args.get("run_live_matter", true))
	var probe: Dictionary
	if run_live:
		probe = run_tire_shrink_fit_matter_probe(hoop_temp_dc, quench_delay_sec, int(w["rim_width_in_d"]))
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var ov := hoop_temp_dc >= OVERHEAT_CHAR_DC or (quench_delay_sec >= CHAR_QUENCH_DELAY_SEC and hoop_temp_dc >= 6500)
		var cld := hoop_temp_dc < COLD_FIT_MAX_DC
		var swt := (not ov) and (not cld) and hoop_temp_dc >= SHRINK_FIT_LO_DC and hoop_temp_dc <= SHRINK_FIT_HI_DC and quench_delay_sec <= MAX_SAFE_QUENCH_DELAY_SEC
		probe = {
			"ok": true, "hoop_temp_dc": hoop_temp_dc, "quench_delay_sec": quench_delay_sec,
			"hoop_peak_temp_dc": hoop_temp_dc, "hoop_post_quench_dc": 2100 if swt else hoop_temp_dc,
			"oak_peak_temp_dc": 5200 if ov else (1850 if swt else 220),
			"steam_cells": 24 if swt else 0, "fire_cells": 14 if ov else 0, "char_cells": 6 if ov else 0,
			"tire_compression_bp": 9800 if swt else (1200 if cld else 2400),
			"in_sweet_spot": swt, "felloe_charred_ruin": ov, "cold_tire_slip_fail": cld,
			"thermal_curve_dc": [hoop_temp_dc],
		}

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	w["hoop_temp_dc"] = hoop_temp_dc
	w["quench_delay_sec"] = quench_delay_sec
	w["iron_source"] = iron_source
	w["tire_compression_bp"] = int(probe["tire_compression_bp"])
	w["felloe_charred_ruin"] = bool(probe["felloe_charred_ruin"])
	w["cold_tire_slip_fail"] = bool(probe["cold_tire_slip_fail"])
	w["cost_cp"] = int(w["cost_cp"]) + total_cost_cp

	var ws_sid := _workshop_settlement_id(int(w["workshop_id"]))

	if bool(probe["felloe_charred_ruin"]):
		w["status"] = "condemned_charred"
		w["structural_integrity_bp"] = 1200
		st["felloes_charred_ruined"] = int(st["felloes_charred_ruined"]) + 1
		var fmsg := "FELLOE CHARRED RUIN! Iron hoop at %d.%d°C (quench delay %ds) ignited oak felloe (%d fire, %d char cells) — wheel condemned!" % [
			hoop_temp_dc / 10, absi(hoop_temp_dc % 10), quench_delay_sec, int(probe["fire_cells"]), int(probe["char_cells"])
		]
		_record_incident(player_slot, wheel_id, "felloe_charred_ruin", hoop_temp_dc, fmsg)
		_push_notice(player_slot, "event.FireStarted", ws_sid, fmsg, 0.90, true)
		return {
			"ok": false,
			"recorded": true,
			"error": "felloe_charred_ruin",
			"event_code": "felloe_charred_ruin",
			"wheel_id": wheel_id,
			"felloe_charred_ruin": true,
			"cold_tire_slip_fail": false,
			"tire_compression_bp": int(w["tire_compression_bp"]),
			"iron_source": iron_source,
			"cost_cp": total_cost_cp,
			"matter_probe": probe,
			"wheel": w.duplicate(true),
		}

	if bool(probe["cold_tire_slip_fail"]):
		w["status"] = "failed_cold_slip"
		w["structural_integrity_bp"] = 3000
		st["cold_tire_slips"] = int(st["cold_tire_slips"]) + 1
		var cmsg := "COLD TIRE SLIP FAIL! Iron hoop fitted cold at %d.%d°C (< 200°C) failed thermal lock (%d bp) — tire will throw off axle on first mile!" % [
			hoop_temp_dc / 10, absi(hoop_temp_dc % 10), int(probe["tire_compression_bp"])
		]
		_record_incident(player_slot, wheel_id, "cold_tire_slip_fail", hoop_temp_dc, cmsg)
		_push_notice(player_slot, "event.Crafted", ws_sid, cmsg, 0.70, false)
		return {
			"ok": false,
			"recorded": true,
			"error": "cold_tire_slip_fail",
			"event_code": "cold_tire_slip_fail",
			"wheel_id": wheel_id,
			"felloe_charred_ruin": false,
			"cold_tire_slip_fail": true,
			"tire_compression_bp": int(w["tire_compression_bp"]),
			"iron_source": iron_source,
			"cost_cp": total_cost_cp,
			"matter_probe": probe,
			"wheel": w.duplicate(true),
		}

	w["tire_fitted"] = true
	w["status"] = "ready_for_carriage"
	w["structural_integrity_bp"] = clampi(int(w["structural_integrity_bp"]) + (int(probe["tire_compression_bp"]) - 8000) / 2, 7500, 9950)

	return {
		"ok": true,
		"event_code": "iron_tire_shrink_fitted",
		"wheel_id": wheel_id,
		"felloe_charred_ruin": false,
		"cold_tire_slip_fail": false,
		"tire_compression_bp": int(w["tire_compression_bp"]),
		"in_sweet_spot": bool(probe["in_sweet_spot"]),
		"iron_source": iron_source,
		"cost_cp": total_cost_cp,
		"matter_probe": probe,
		"wheel": w.duplicate(true),
	}


# ==============================================================================
# 3. Build 4 Master Carriage Classes (+ Promoted $i64 ItemLedger Deeds + Heraldry)
# ==============================================================================

@warning_ignore("integer_division")
func build_carriage(
	player_slot: int,
	workshop_index: int,
	carriage_class: String,
	wheel_ids_raw: Array,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if workshop_index < 0 or workshop_index >= workshops.size():
		return {"ok": false, "error": "invalid_workshop_index"}
	var ccls := carriage_class.strip_edges().to_lower()
	if not CARRIAGE_CLASS_SPECS.has(ccls):
		return {"ok": false, "error": "unknown_carriage_class:%s" % ccls}

	var cspec: Dictionary = CARRIAGE_CLASS_SPECS[ccls]
	var need_wheels := int(cspec["wheels_required"])
	if wheel_ids_raw.size() != need_wheels:
		return {"ok": false, "error": "wrong_wheel_count", "expected": need_wheels, "got": wheel_ids_raw.size()}

	var seen_w := {}
	var wheel_ids: Array[int] = []
	var comp_sum := 0
	var min_rim_in_d := 999
	var any_cleated := false
	var integrity_sum := 0
	for wv in wheel_ids_raw:
		var wid := int(wv)
		if seen_w.has(wid):
			return {"ok": false, "error": "duplicate_wheel_id"}
		seen_w[wid] = true
		if not wheels.has(wid):
			return {"ok": false, "error": "unknown_wheel_id"}
		var w: Dictionary = wheels[wid]
		if int(w["owner_slot"]) != player_slot:
			return {"ok": false, "error": "wheel_owned_by_other_slot"}
		if String(w["status"]) != "ready_for_carriage" or not bool(w["tire_fitted"]) or int(w["mounted_carriage_id"]) != 0:
			return {"ok": false, "error": "wheel_not_ready_for_mounting:%s" % String(w["status"])}
		wheel_ids.append(wid)
		comp_sum += int(w["tire_compression_bp"])
		integrity_sum += int(w["structural_integrity_bp"])
		min_rim_in_d = mini(min_rim_in_d, int(w["rim_width_in_d"]))
		if bool(w["iron_cleated"]):
			any_cleated = true

	var st: Dictionary = slots[player_slot]
	var ws: Dictionary = workshops[workshop_index]
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger) as ItemLedger
	var build_cost_cp := int(cspec["body_build_cp"])
	if int(st["coin_cp"]) < build_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_carriage", "needed_cp": build_cost_cp, "have_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - build_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + build_cost_cp
	vendor_sink_cp += build_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -build_cost_cp)

	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var cid := _alloc_carriage_id(player_slot, int(ws["workshop_id"]))
	for wid: int in wheel_ids:
		(wheels[wid] as Dictionary)["mounted_carriage_id"] = cid
		(wheels[wid] as Dictionary)["status"] = "mounted"

	var avg_comp_bp := comp_sum / need_wheels
	var avg_int_bp := integrity_sum / need_wheels
	var broad_compliant := (min_rim_in_d >= BROAD_RIM_MIN_IN_D) and (not any_cleated)
	var narrow_violator := (min_rim_in_d <= NARROW_RIM_MAX_IN_D)
	var toll_rebate_bp := BROAD_WHEEL_TOLL_REBATE_BP if broad_compliant else 0

	# Effective freight load capacity & axle-snap mitigation reflect actual mounted wheels!
	var eff_load_bonus_bp := int(cspec["load_capacity_bonus_bp"]) if (ccls != "broad_freight_wain" or broad_compliant) else 1500
	var eff_axle_red_bp := int(cspec["axle_snap_reduction_bp"]) if (ccls != "broad_freight_wain" or broad_compliant) else 1500
	var eff_load_cap_kg := int(cspec["base_load_capacity_kg"])
	if ccls == "broad_freight_wain" and not broad_compliant:
		eff_load_cap_kg = 2400

	var arms: Dictionary = {}
	var blazon := ""
	var rot_ok := true
	if bool(cspec["uses_heraldry"]):
		var custom_arms: Variant = args.get("patron_arms", ws["patron_arms"])
		if custom_arms is Dictionary and not (custom_arms as Dictionary).is_empty():
			arms = (custom_arms as Dictionary).duplicate(true)
		else:
			arms = HeraldryGenerator.generate_arms(world_seed, cid, String(st["culture_id"]), {
				"entity_kind": "royal_coach",
				"entity_name": String(cspec["label"]),
				"banner_shape": "swallowtail",
			})
		var hval := HeraldryGenerator.validate_arms(arms)
		rot_ok = bool(hval.get("valid", false)) and bool(hval.get("rule_of_tincture_ok", false))
		blazon = String(arms.get("blazon", ""))

	var custom_label := String(args.get("custom_name", "")).strip_edges()
	var disp_name := custom_label if custom_label != "" else ("%s — %s" % [String(cspec["label"]), String(ws["settlement_name"])])
	var quality := clampi(180 + (avg_comp_bp - 8500) / 25 + (14 if broad_compliant else 0), 160, 250)
	var gross_val_cp := (int(cspec["base_value_cp"]) * (10000 + (quality - 180) * 25)) / BPS_MAX

	# Mint promoted `$i64` ItemLedger carriage deed / chariot directly into player's ledger!
	var ledger_item_id := _mint_promoted_carriage_deed(
		eff_ledger,
		player_slot,
		ccls,
		disp_name,
		{
			"carriage_id_hex": RealmRng.to_hex64(cid),
			"carriage_class": ccls,
			"rim_width_in_d": min_rim_in_d,
			"broad_wheel_compliant": broad_compliant,
			"tire_compression_bp": avg_comp_bp,
			"speed_bonus_bp": int(cspec["speed_bonus_bp"]),
			"fatigue_reduction_bp": int(cspec["fatigue_reduction_bp"]),
			"load_capacity_bonus_bp": eff_load_bonus_bp,
			"axle_snap_reduction_bp": eff_axle_red_bp,
			"toll_rebate_bp": toll_rebate_bp,
			"heraldry_blazon": blazon,
			"quality": quality,
			"tags": ["wheelwright", "carriage", ccls, "broad_wheel" if broad_compliant else "standard_rim"],
			"uses": ["post_roads_coach", "caravan_freight", "siege_ordnance"],
			"doc": "%s crafted at %s (rim %d.%d in, compression %d.%02d%%)." % [
				String(cspec["label"]), String(ws["workshop_name"]),
				min_rim_in_d / 10, min_rim_in_d % 10, avg_comp_bp / 100, avg_comp_bp % 100
			],
			"value": float(gross_val_cp),
		},
		String(cspec["promotion_reason"]),
		String(ws["settlement_name"])
	)

	var crec := {
		"carriage_id": cid,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"owner_slot": player_slot,
		"workshop_id": int(ws["workshop_id"]),
		"workshop_name": String(ws["workshop_name"]),
		"carriage_class": ccls,
		"label": String(cspec["label"]),
		"display_name": disp_name,
		"diorama_id": String(cspec["diorama_id"]),
		"suspension": String(cspec["suspension"]),
		"wheel_ids": wheel_ids,
		"wheel_count": need_wheels,
		"min_rim_width_in_d": min_rim_in_d,
		"iron_cleated": any_cleated,
		"broad_wheel_compliant": broad_compliant,
		"narrow_wheel_violator": narrow_violator,
		"avg_tire_compression_bp": avg_comp_bp,
		"structural_integrity_bp": avg_int_bp,
		"base_weight_kg": int(cspec["base_weight_kg"]),
		"load_capacity_kg": eff_load_cap_kg,
		"speed_bonus_bp": int(cspec["speed_bonus_bp"]),
		"fatigue_reduction_bp": int(cspec["fatigue_reduction_bp"]),
		"load_capacity_bonus_bp": eff_load_bonus_bp,
		"axle_snap_reduction_bp": eff_axle_red_bp,
		"toll_rebate_bp": toll_rebate_bp,
		"heraldry_arms": arms,
		"heraldry_blazon": blazon,
		"rule_of_tincture_ok": rot_ok,
		"quality": quality,
		"build_cost_cp": build_cost_cp,
		"appraised_value_cp": gross_val_cp,
		"trips_completed": 0,
		"built_tick": current_tick,
		"built_year": current_year,
	}
	carriages[cid] = crec
	(st["carriage_ids"] as Array).append(cid)

	_push_notice(
		player_slot,
		"event.Crafted",
		int(ws["chronicle_settlement_id"]),
		"Built %s (rim %d.%d in, compression %d.%02d%%, deed 0x%s)." % [
			disp_name, min_rim_in_d / 10, min_rim_in_d % 10,
			avg_comp_bp / 100, avg_comp_bp % 100,
			RealmRng.to_hex64(ledger_item_id).substr(0, 8)
		],
		0.76,
		false
	)

	return {
		"ok": true,
		"event_code": "carriage_built_%s" % ccls,
		"carriage_id": cid,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"broad_wheel_compliant": broad_compliant,
		"narrow_wheel_violator": narrow_violator,
		"avg_tire_compression_bp": avg_comp_bp,
		"speed_bonus_bp": int(crec["speed_bonus_bp"]),
		"fatigue_reduction_bp": int(crec["fatigue_reduction_bp"]),
		"load_capacity_bonus_bp": eff_load_bonus_bp,
		"axle_snap_reduction_bp": eff_axle_red_bp,
		"toll_rebate_bp": toll_rebate_bp,
		"rule_of_tincture_ok": rot_ok,
		"heraldry_blazon": blazon,
		"cost_cp": build_cost_cp,
		"carriage": crec.duplicate(true),
	}


# ==============================================================================
# 4. Dispatch Road Train — Live PostRoadsSim, CaravanRouteSim, MercenaryCompanySim & WeatherClimateSim
# ==============================================================================

## Pure fixed-point mud viscosity & draft-ox team calculator coupled to live `WeatherClimateSim`!
@warning_ignore("integer_division")
static func compute_road_mud_and_oxen(
	gross_mass_kg: int,
	rim_width_in_d: int,
	weather_state: String,
	season: String,
	precip_bps: int,
	humidity_bps: int
) -> Dictionary:
	var wst := weather_state.strip_edges().to_lower()
	var ssn := season.strip_edges().to_lower()
	var mud_bp := 600
	match wst:
		"clear", "heatwave":
			mud_bp = 400
		"overcast", "fog":
			mud_bp = 1800
		"rain":
			mud_bp = 5800 + (precip_bps / 5)
		"storm":
			mud_bp = 8200 + (precip_bps / 8)
		"snow":
			mud_bp = 4600
		"blizzard":
			mud_bp = 7800
		_:
			mud_bp = 1200
	if ssn == "autumn" and (wst == "rain" or wst == "storm" or precip_bps >= 4000):
		mud_bp += 1400
	elif ssn == "spring" and precip_bps >= 3000:
		mud_bp += 900
	if humidity_bps >= 7500 and precip_bps >= 2500:
		mud_bp += 500
	mud_bp = clampi(mud_bp, 300, BPS_MAX)

	# Narrow tires sink far deeper into mud than 6-inch broad rims!
	var sink_factor_bp := 10000
	if rim_width_in_d >= BROAD_RIM_MIN_IN_D:
		sink_factor_bp = 8400      # Broad rims float on road crust (-16% draft resistance)
	elif rim_width_in_d <= NARROW_RIM_MAX_IN_D:
		sink_factor_bp = 13200     # Narrow tires cut ruts & mire down (+32% draft resistance)

	# Base dry road draft capacity ~560 kg per trained draft ox; mud multiplies required pull!
	var mud_mult_bp := 10000 + (mud_bp * 135) / 100   # dry ~1.05x, autumn rain ~2.05x, storm quagmire ~2.35x
	var eff_pull_kg := (maxi(400, gross_mass_kg) * mud_mult_bp) / BPS_MAX
	eff_pull_kg = (eff_pull_kg * sink_factor_bp) / BPS_MAX
	# Round up to even yoke pairs (2 oxen per yoke, min 2 oxen for carts, min 6 oxen for siege ordnance!)
	var raw_oxen := (eff_pull_kg + 559) / 560
	var ox_count := maxi(2, ((raw_oxen + 1) / 2) * 2)
	var yoke_pairs := ox_count / 2
	var road_condition := "dry_metalled" if mud_bp < 2500 else ("damp_soft" if mud_bp < 5500 else ("autumn_rain_mud" if mud_bp < 8000 else "storm_quagmire"))

	return {
		"mud_viscosity_bp": mud_bp,
		"road_condition": road_condition,
		"sink_factor_bp": sink_factor_bp,
		"effective_draft_load_kg": eff_pull_kg,
		"draft_oxen_required": ox_count,
		"ox_yoke_pairs": yoke_pairs,
	}


@warning_ignore("integer_division")
func dispatch_road_train(
	player_slot: int,
	carriage_id: int,
	corridor_key: String,
	cargo_kg: int,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not carriages.has(carriage_id):
		return {"ok": false, "error": "unknown_carriage_id"}
	var c: Dictionary = carriages[carriage_id]
	if int(c["owner_slot"]) != player_slot:
		return {"ok": false, "error": "carriage_owned_by_other_slot"}
	if cargo_kg < 0:
		return {"ok": false, "error": "negative_cargo_kg"}
	var ck := corridor_key.strip_edges()
	if ck == "":
		return {"ok": false, "error": "empty_corridor_key"}

	var st: Dictionary = slots[player_slot]
	var eff_post: PostRoadsSim = ctx.get("post_roads_sim", post_roads_sim) as PostRoadsSim
	var eff_caravan: CaravanRouteSim = ctx.get("caravan_sim", caravan_sim) as CaravanRouteSim
	var eff_merc: MercenaryCompanySim = ctx.get("mercenary_sim", mercenary_sim) as MercenaryCompanySim
	var eff_weather: WeatherClimateSim = ctx.get("weather_sim", weather_sim) as WeatherClimateSim
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger) as ItemLedger

	# Query live WeatherClimateSim state (or explicit override args)
	var w_state := String(args.get("weather_state", "")).strip_edges().to_lower()
	var w_season := String(args.get("season", "")).strip_edges()
	var precip_bps := int(args.get("precipitation_bps", -1))
	var hum_bps := int(args.get("humidity_bps", -1))
	if eff_weather != null:
		var snap := eff_weather.get_snapshot()
		if w_state == "":
			w_state = String(snap.get("weather_state", "clear"))
		if w_season == "":
			w_season = String(snap.get("season", "Spring"))
		if precip_bps < 0:
			precip_bps = int(snap.get("precipitation_bps", 0))
		if hum_bps < 0:
			hum_bps = int(snap.get("humidity_bps", 5500))
	if w_state == "":
		w_state = "clear"
	if w_season == "":
		w_season = "Summer"
	if precip_bps < 0:
		precip_bps = 6400 if w_state == "rain" else (9200 if w_state == "storm" else 0)
	if hum_bps < 0:
		hum_bps = 8200 if (w_state == "rain" or w_state == "storm") else 4800

	# Query live PostRoadsSim corridor telemetry!
	var distance_km := 48
	var base_toll_cp := BASE_TURNPIKE_TOLL_CP
	var corridor_name := "Royal Post Corridor %s" % ck
	var post_corridor_bound := false
	var from_sid := 4101
	var to_sid := 4102
	if eff_post != null and eff_post.corridors.has(ck):
		var pc: Dictionary = eff_post.corridors[ck]
		post_corridor_bound = true
		distance_km = maxi(16, int(pc.get("distance_km", 48)))
		corridor_name = String(pc.get("road_name", corridor_name))
		from_sid = int(pc.get("from_id", from_sid))
		to_sid = int(pc.get("to_id", to_sid))
		if int(pc.get("toll_cp", 0)) > 0:
			base_toll_cp = maxi(BASE_TURNPIKE_TOLL_CP, int(pc["toll_cp"]) * 2)

	var ccls := String(c["carriage_class"])
	var rim_d := int(c["min_rim_width_in_d"])
	var broad_ok := bool(c["broad_wheel_compliant"])
	var gross_mass_kg := int(c["base_weight_kg"]) + cargo_kg
	var mud_info := compute_road_mud_and_oxen(gross_mass_kg, rim_d, w_state, w_season, precip_bps, hum_bps)
	var mud_bp := int(mud_info["mud_viscosity_bp"])

	# 1. Live PostRoadsSim Royal Travelling Coach Metrics (+30% pace, -60% cobble-jolt fatigue!)
	var base_hours := maxi(4, (distance_km * 10 + 59) / 60)  # Baseline 6 km/h unsprung stagecoach (~8h for 48 km)
	var speed_bonus_bp := int(c["speed_bonus_bp"])
	var eff_hours := maxi(2, (base_hours * BPS_MAX + (BPS_MAX + speed_bonus_bp) / 2) / (BPS_MAX + speed_bonus_bp))
	var base_jolt_fatigue_bp := 6000
	var fatigue_red_bp := int(c["fatigue_reduction_bp"])
	var eff_jolt_fatigue_bp := (base_jolt_fatigue_bp * (BPS_MAX - fatigue_red_bp)) / BPS_MAX

	# 2. Live CaravanRouteSim Freight Load & Muddy Axle-Snap Attrition (-55% for 6-inch Broad Wain!)
	var load_bonus_bp := int(c["load_capacity_bonus_bp"])
	var base_axle_risk_bp := clampi(2000 + (mud_bp * 40) / 100 + (cargo_kg * 5) / 10, 1800, 8800)
	var axle_red_bp := int(c["axle_snap_reduction_bp"])
	var eff_axle_risk_bp := (base_axle_risk_bp * (BPS_MAX - axle_red_bp)) / BPS_MAX
	var linked_caravan_id := 0
	if ccls == "broad_freight_wain" and eff_caravan != null and eff_caravan.settlements.size() >= 2:
		var csids := CaravanRouteSim._sorted_int_keys(eff_caravan.settlements)
		var d_orig := from_sid if eff_caravan.settlements.has(from_sid) else csids[0]
		var d_dest := to_sid if (eff_caravan.settlements.has(to_sid) and to_sid != d_orig) else csids[1 if csids[0] == d_orig else 0]
		var cr_res := eff_caravan.dispatch_caravan(d_orig, d_dest, "covered_trade_wagon", ["iron", "timber", "grain"], 16)
		if bool(cr_res.get("ok", false)):
			linked_caravan_id = int(cr_res["caravan_id"])
			# Boost live CaravanRouteSim cargo quantities by +45% for Broad-Wheeled Iron-Shod Freight Wain!
			if eff_caravan.caravans.has(linked_caravan_id):
				var party: Dictionary = eff_caravan.caravans[linked_caravan_id]
				var boosted_val := 0
				for line: Dictionary in (party["cargo"] as Array):
					var nqty := maxi(int(line["qty"]) + 1, (int(line["qty"]) * (BPS_MAX + load_bonus_bp)) / BPS_MAX)
					line["qty"] = nqty
					line["line_value_cp"] = nqty * int(line["unit_cp"])
					boosted_val += int(line["line_value_cp"])
				party["cargo_value_cp"] = boosted_val
				party["broad_wheel_wain_id"] = carriage_id
				party["axle_snap_risk_bp"] = eff_axle_risk_bp

	# 3. Live MercenaryCompanySim Siege Bombard & Supply Train Coupling!
	var linked_company_id := int(args.get("company_id", 0))
	var linked_company_name := ""
	var siege_bombard_kg := 2200 if ccls == "siege_gun_carriage" else 0
	var sappers_assigned := 0
	if ccls == "siege_gun_carriage":
		var siege_gross_kg := int(c["base_weight_kg"]) + maxi(cargo_kg, siege_bombard_kg)
		mud_info = compute_road_mud_and_oxen(siege_gross_kg, rim_d, w_state, w_season, precip_bps, hum_bps)
		mud_bp = int(mud_info["mud_viscosity_bp"])
		if eff_merc != null:
			if linked_company_id == 0:
				var comps := eff_merc.list_companies_for_slot(player_slot)
				if not comps.is_empty():
					linked_company_id = int(comps[0]["company_id"])
			if linked_company_id != 0 and eff_merc.companies.has(linked_company_id):
				var mc: Dictionary = eff_merc.companies[linked_company_id]
				linked_company_name = String(mc.get("name", ""))
				sappers_assigned = int((mc.get("roster", {}) as Dictionary).get("sappers", 0))
				mc["siege_carriage_id"] = carriage_id
				mc["siege_ox_team_count"] = int(mud_info["draft_oxen_required"])
				# Sappers laying fascine brushwood logs reduce storm mud ox load by 1 yoke (2 oxen) if >= 4 sappers!
				if sappers_assigned >= 4 and mud_bp >= 5500 and int(mud_info["draft_oxen_required"]) > 8:
					mud_info["draft_oxen_required"] = int(mud_info["draft_oxen_required"]) - 2
					mud_info["ox_yoke_pairs"] = int(mud_info["draft_oxen_required"]) / 2

	# 4. Exact Integer Copper Toll, Broad-Wheel -25% Rebate & Freight/Charter Earnings (0 cp drift!)
	var toll_rebate_bp := int(c["toll_rebate_bp"])
	var rebate_cp := (base_toll_cp * toll_rebate_bp) / BPS_MAX
	var net_toll_cp := base_toll_cp - rebate_cp
	if int(st["coin_cp"]) < net_toll_cp:
		return {"ok": false, "error": "insufficient_coin_for_turnpike_toll", "needed_cp": net_toll_cp}

	var gross_charter_cp := 0
	match ccls:
		"sprung_royal_coach":
			gross_charter_cp = 195 + (distance_km * 2)
		"broad_freight_wain":
			gross_charter_cp = 160 + (cargo_kg / 14) + (45 if broad_ok else 0)
		"siege_gun_carriage":
			gross_charter_cp = 260 + (sappers_assigned * 8)
		_:
			gross_charter_cp = 65 + (cargo_kg / 20)

	st["coin_cp"] = int(st["coin_cp"]) - net_toll_cp + gross_charter_cp
	st["tolls_paid_cp"] = int(st["tolls_paid_cp"]) + net_toll_cp
	st["turnpike_rebates_earned_cp"] = int(st["turnpike_rebates_earned_cp"]) + rebate_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_charter_cp
	crown_treasury_cp += net_toll_cp
	total_gross_revenue_cp += gross_charter_cp
	total_rebates_credited_cp += rebate_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, gross_charter_cp - net_toll_cp)

	c["trips_completed"] = int(c["trips_completed"]) + 1
	current_tick += eff_hours * TICKS_PER_HOUR
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var did := _alloc_dispatch_id(player_slot, carriage_id)
	var drec := {
		"dispatch_id": did,
		"carriage_id": carriage_id,
		"owner_slot": player_slot,
		"carriage_class": ccls,
		"corridor_key": ck,
		"corridor_name": corridor_name,
		"post_corridor_bound": post_corridor_bound,
		"distance_km": distance_km,
		"cargo_kg": cargo_kg,
		"weather_state": w_state,
		"season": w_season,
		"mud_viscosity_bp": mud_bp,
		"road_condition": String(mud_info["road_condition"]),
		"draft_oxen_required": int(mud_info["draft_oxen_required"]),
		"ox_yoke_pairs": int(mud_info["ox_yoke_pairs"]),
		"base_travel_hours": base_hours,
		"effective_travel_hours": eff_hours,
		"speed_bonus_bp": speed_bonus_bp,
		"base_jolt_fatigue_bp": base_jolt_fatigue_bp,
		"effective_jolt_fatigue_bp": eff_jolt_fatigue_bp,
		"fatigue_reduction_bp": fatigue_red_bp,
		"load_capacity_bonus_bp": load_bonus_bp,
		"base_axle_risk_bp": base_axle_risk_bp,
		"effective_axle_risk_bp": eff_axle_risk_bp,
		"axle_snap_reduction_bp": axle_red_bp,
		"base_toll_cp": base_toll_cp,
		"toll_rebate_bp": toll_rebate_bp,
		"toll_rebate_cp": rebate_cp,
		"net_toll_cp": net_toll_cp,
		"gross_charter_cp": gross_charter_cp,
		"linked_caravan_id": linked_caravan_id,
		"linked_company_id": linked_company_id,
		"linked_company_name": linked_company_name,
		"sappers_assigned": sappers_assigned,
		"dispatched_tick": current_tick,
	}
	dispatches[did] = drec
	(st["dispatch_ids"] as Array).append(did)

	return {
		"ok": true,
		"event_code": "road_train_dispatched_%s" % ccls,
		"dispatch_id": did,
		"carriage_id": carriage_id,
		"corridor_key": ck,
		"post_corridor_bound": post_corridor_bound,
		"base_travel_hours": base_hours,
		"effective_travel_hours": eff_hours,
		"speed_bonus_bp": speed_bonus_bp,
		"base_jolt_fatigue_bp": base_jolt_fatigue_bp,
		"effective_jolt_fatigue_bp": eff_jolt_fatigue_bp,
		"fatigue_reduction_bp": fatigue_red_bp,
		"load_capacity_bonus_bp": load_bonus_bp,
		"base_axle_risk_bp": base_axle_risk_bp,
		"effective_axle_risk_bp": eff_axle_risk_bp,
		"axle_snap_reduction_bp": axle_red_bp,
		"mud_viscosity_bp": mud_bp,
		"road_condition": String(mud_info["road_condition"]),
		"draft_oxen_required": int(mud_info["draft_oxen_required"]),
		"ox_yoke_pairs": int(mud_info["ox_yoke_pairs"]),
		"base_toll_cp": base_toll_cp,
		"toll_rebate_bp": toll_rebate_bp,
		"toll_rebate_cp": rebate_cp,
		"net_toll_cp": net_toll_cp,
		"gross_charter_cp": gross_charter_cp,
		"linked_caravan_id": linked_caravan_id,
		"linked_company_id": linked_company_id,
		"dispatch": drec.duplicate(true),
	}


# ==============================================================================
# 5. Crown Broad-Wheel Turnpike Ordinance (PostRoadsSim + TrialSim + NoticeFeed)
# ==============================================================================

@warning_ignore("integer_division")
func inspect_turnpike_rim(
	player_slot: int,
	carriage_id: int,
	corridor_key: String,
	cargo_kg: int,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not carriages.has(carriage_id):
		return {"ok": false, "error": "unknown_carriage_id"}
	var c: Dictionary = carriages[carriage_id]
	if int(c["owner_slot"]) != player_slot:
		return {"ok": false, "error": "carriage_owned_by_other_slot"}
	if cargo_kg < 0:
		return {"ok": false, "error": "negative_cargo_kg"}
	var ck := corridor_key.strip_edges()
	if ck == "":
		return {"ok": false, "error": "empty_corridor_key"}

	var st: Dictionary = slots[player_slot]
	var eff_post: PostRoadsSim = ctx.get("post_roads_sim", post_roads_sim) as PostRoadsSim
	var eff_trial: TrialSim = ctx.get("trial_sim", trial_sim) as TrialSim
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger) as ItemLedger
	var eff_weather: WeatherClimateSim = ctx.get("weather_sim", weather_sim) as WeatherClimateSim

	var road_name := "Royal Post Road (%s)" % ck
	var settle_id := 4101
	var base_toll_cp := BASE_TURNPIKE_TOLL_CP
	if eff_post != null and eff_post.corridors.has(ck):
		var pc: Dictionary = eff_post.corridors[ck]
		road_name = String(pc.get("road_name", road_name))
		settle_id = int(pc.get("from_id", settle_id))
		if int(pc.get("toll_cp", 0)) > 0:
			base_toll_cp = maxi(BASE_TURNPIKE_TOLL_CP, int(pc["toll_cp"]) * 2)

	var precip_bps := 0
	if eff_weather != null:
		precip_bps = int(eff_weather.get_snapshot().get("precipitation_bps", 0))

	var rim_d := int(c["min_rim_width_in_d"])
	var cleated := bool(c["iron_cleated"])
	var broad_ok := bool(c["broad_wheel_compliant"])
	var is_narrow_violation := (rim_d <= NARROW_RIM_MAX_IN_D) and (cargo_kg >= HEAVY_FREIGHT_MIN_KG)

	var rut_damage_bp := 0
	if is_narrow_violation:
		# Narrow <3-inch iron-cleated tires under heavy freight gouge severe wheel ruts into Royal highways!
		rut_damage_bp = clampi(
			2400 + ((cargo_kg - HEAVY_FREIGHT_MIN_KG) * 6) / 10 + (900 if cleated else 0) + (precip_bps / 8),
			2400,
			6200
		)
	elif broad_ok:
		# Compliant 6-inch broad rims compact rather than cut the highway crust!
		rut_damage_bp = clampi(120 + cargo_kg / 40, 80, 240)
	else:
		rut_damage_bp = clampi(520 + cargo_kg / 16, 400, 1400)

	var prev_rut := int(road_rut_by_corridor.get(ck, 0))
	var next_rut := mini(BPS_MAX, prev_rut + rut_damage_bp)
	road_rut_by_corridor[ck] = next_rut

	if eff_post != null and eff_post.corridors.has(ck):
		(eff_post.corridors[ck] as Dictionary)["road_rut_damage_bp"] = next_rut

	current_tick += 45
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var iid := _alloc_inspection_id(player_slot, carriage_id)

	if is_narrow_violation:
		var restitution_cp := ROAD_RESTITUTION_BASE_CP + (rut_damage_bp / 100)
		var fine_due_cp := NARROW_TIRE_FINE_CP + restitution_cp
		var fine_paid_cp := mini(fine_due_cp, int(st["coin_cp"]))
		st["coin_cp"] = int(st["coin_cp"]) - fine_paid_cp
		st["turnpike_fines_count"] = int(st["turnpike_fines_count"]) + 1
		st["turnpike_fines_paid_cp"] = int(st["turnpike_fines_paid_cp"]) + fine_paid_cp
		crown_treasury_cp += fine_paid_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -fine_paid_cp)

		# Live TrialSim prosecution (`narrow_tire_road_toll_fine` + restitution!)
		var trial_crime_id := 0
		var trial_bounty_cp := fine_due_cp
		var trial_verdict := ""
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, int(st["coin_cp"]) + fine_paid_cp, 10)
			var cr := eff_trial.record_crime(player_slot, {
				"deed_kind": "Trespass",
				"subtype": "narrow_tire_road_toll_fine",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 245,
				"traced": true,
				"bounty_delta": fine_due_cp,
				"witness_ids": [74101, 74102],
				"tick": current_tick,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr["crime"] as Dictionary)["crime_id"])
				trial_bounty_cp = int(cr["bounty_cp"])
				if bool(args.get("prosecute_immediately", true)):
					var bt := eff_trial.begin_trial(
						player_slot,
						"crown_watch",
						{"judge_id": 74901, "name": "Turnpike Bailiff Magistrate Aldous", "culture_id": "imperial", "honest": 75, "cruel": 10, "greedy": 0, "lawful": 85},
						[{"witness_id": 74101, "name": "Tollgate Bailiff", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.3}],
						[{"item_id": "gauge_narrow_rim_%d" % rim_d, "label": "Iron Rim Gauge (%d.%d in < 3.0 in)" % [rim_d / 10, rim_d % 10], "weight": 18.0}],
						"surrender",
						current_tick
					)
					if bool(bt.get("ok", false)):
						eff_trial.submit_defense(player_slot, "plead_guilty", {})
						var rv := eff_trial.resolve_trial(player_slot)
						if bool(rv.get("ok", false)):
							trial_verdict = String((rv["docket"] as Dictionary).get("verdict", "fined"))

		var wmsg := "CROWN BROAD-WHEEL ORDINANCE WARRANT on %s! Narrow %d.%d-inch iron-cleated wagon (%d kg) gouged %d bp road ruts -> narrow_tire_road_toll_fine (%d cp fine + %d cp restitution)!" % [
			road_name, rim_d / 10, rim_d % 10, cargo_kg, rut_damage_bp, NARROW_TIRE_FINE_CP, restitution_cp
		]
		_record_incident(player_slot, carriage_id, "narrow_tire_road_toll_fine", rut_damage_bp, wmsg)
		_push_notice(player_slot, "event.BountyPosted", settle_id, wmsg, 0.92, true)
		_push_notice(player_slot, "deed.Trespass", settle_id, wmsg, 0.88, true)

		var irec := {
			"inspection_id": iid,
			"carriage_id": carriage_id,
			"owner_slot": player_slot,
			"corridor_key": ck,
			"road_name": road_name,
			"rim_width_in_d": rim_d,
			"iron_cleated": cleated,
			"cargo_kg": cargo_kg,
			"compliant": false,
			"violation_code": "narrow_tire_road_toll_fine",
			"road_rut_damage_bp": rut_damage_bp,
			"corridor_total_rut_bp": next_rut,
			"fine_cp": NARROW_TIRE_FINE_CP,
			"restitution_cp": restitution_cp,
			"total_penalty_paid_cp": fine_paid_cp,
			"toll_rebate_bp": 0,
			"toll_paid_cp": 0,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_verdict": trial_verdict,
			"inspected_tick": current_tick,
		}
		inspections[iid] = irec
		(st["inspection_ids"] as Array).append(iid)
		return {
			"ok": true,
			"event_code": "narrow_tire_road_toll_fine",
			"inspection_id": iid,
			"compliant": false,
			"violation_code": "narrow_tire_road_toll_fine",
			"road_rut_damage_bp": rut_damage_bp,
			"corridor_total_rut_bp": next_rut,
			"fine_cp": NARROW_TIRE_FINE_CP,
			"restitution_cp": restitution_cp,
			"total_penalty_paid_cp": fine_paid_cp,
			"toll_rebate_bp": 0,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_verdict": trial_verdict,
			"inspection": irec.duplicate(true),
		}

	# Compliant passage (6-inch Broad-Wheel Rebate = -25% toll & 0 fines!)
	var rebate_bp := BROAD_WHEEL_TOLL_REBATE_BP if broad_ok else 0
	var rebate_cp := (base_toll_cp * rebate_bp) / BPS_MAX
	var toll_due_cp := base_toll_cp - rebate_cp
	var toll_paid_cp := mini(toll_due_cp, int(st["coin_cp"]))
	st["coin_cp"] = int(st["coin_cp"]) - toll_paid_cp
	st["tolls_paid_cp"] = int(st["tolls_paid_cp"]) + toll_paid_cp
	st["turnpike_rebates_earned_cp"] = int(st["turnpike_rebates_earned_cp"]) + rebate_cp
	crown_treasury_cp += toll_paid_cp
	total_rebates_credited_cp += rebate_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -toll_paid_cp)

	var pmsg := "TURNPIKE BROAD-WHEEL PASS on %s: %d.%d-inch broad rim certified (%d bp rutting, -%d%% rebate -> %d cp toll, 0 fines)." % [
		road_name, rim_d / 10, rim_d % 10, rut_damage_bp, rebate_bp / 100, toll_paid_cp
	]
	_push_notice(player_slot, "event.Crafted", settle_id, pmsg, 0.60, false)

	var pass_rec := {
		"inspection_id": iid,
		"carriage_id": carriage_id,
		"owner_slot": player_slot,
		"corridor_key": ck,
		"road_name": road_name,
		"rim_width_in_d": rim_d,
		"iron_cleated": cleated,
		"cargo_kg": cargo_kg,
		"compliant": true,
		"violation_code": "",
		"road_rut_damage_bp": rut_damage_bp,
		"corridor_total_rut_bp": next_rut,
		"fine_cp": 0,
		"restitution_cp": 0,
		"total_penalty_paid_cp": 0,
		"toll_rebate_bp": rebate_bp,
		"toll_rebate_cp": rebate_cp,
		"toll_paid_cp": toll_paid_cp,
		"trial_crime_id": 0,
		"trial_bounty_cp": 0,
		"trial_verdict": "",
		"inspected_tick": current_tick,
	}
	inspections[iid] = pass_rec
	(st["inspection_ids"] as Array).append(iid)
	return {
		"ok": true,
		"event_code": "broad_wheel_turnpike_pass" if broad_ok else "standard_turnpike_pass",
		"inspection_id": iid,
		"compliant": true,
		"violation_code": "",
		"road_rut_damage_bp": rut_damage_bp,
		"corridor_total_rut_bp": next_rut,
		"fine_cp": 0,
		"restitution_cp": 0,
		"total_penalty_paid_cp": 0,
		"toll_rebate_bp": rebate_bp,
		"toll_rebate_cp": rebate_cp,
		"toll_paid_cp": toll_paid_cp,
		"inspection": pass_rec.duplicate(true),
	}


# ==============================================================================
# Internal Helpers (ItemLedger, NoticeFeed, Incidents)
# ==============================================================================

func _workshop_settlement_id(workshop_id: int) -> int:
	for ws: Dictionary in workshops:
		if int(ws["workshop_id"]) == workshop_id:
			return int(ws["chronicle_settlement_id"])
	return 6401


func _mint_promoted_carriage_deed(
	ledger: ItemLedger,
	slot_id: int,
	carriage_class: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, "carriage_deed_%s" % carriage_class, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": 0.25,
		"volume_l": 0.4,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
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


func _push_notice(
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
		"player_caused": immediate_toast,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _record_incident(player_slot: int, entity_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"entity_id": entity_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


# ==============================================================================
# 6. Lossless `$i64` Persistence & SaveGame Format-3 `.rlmsav` Round-Trip
#    (ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `var_to_bytes`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)
	var rut_out: Dictionary = {}
	for ck: String in _sorted_str_keys(road_rut_by_corridor):
		rut_out[ck] = int(road_rut_by_corridor[ck])

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_workshop_seq": next_workshop_seq,
		"next_wheel_seq": next_wheel_seq,
		"next_carriage_seq": next_carriage_seq,
		"next_dispatch_seq": next_dispatch_seq,
		"next_inspection_seq": next_inspection_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"total_rebates_credited_cp": total_rebates_credited_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"workshops": workshops.duplicate(true),
		"slots": sl_out,
		"wheels": _export_hex_table(wheels),
		"carriages": _export_hex_table(carriages),
		"dispatches": _export_hex_table(dispatches),
		"inspections": _export_hex_table(inspections),
		"road_rut_by_corridor": rut_out,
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

	var r_wh := _import_hex_table(snap.get("wheels", {}), "wheel_id", "wheels")
	if not bool(r_wh["ok"]):
		return r_wh
	var r_ca := _import_hex_table(snap.get("carriages", {}), "carriage_id", "carriages")
	if not bool(r_ca["ok"]):
		return r_ca
	var r_di := _import_hex_table(snap.get("dispatches", {}), "dispatch_id", "dispatches")
	if not bool(r_di["ok"]):
		return r_di
	var r_in := _import_hex_table(snap.get("inspections", {}), "inspection_id", "inspections")
	if not bool(r_in["ok"]):
		return r_in

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sk.to_int()] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_workshop_seq = int(snap.get("next_workshop_seq", 1))
	next_wheel_seq = int(snap.get("next_wheel_seq", 1))
	next_carriage_seq = int(snap.get("next_carriage_seq", 1))
	next_dispatch_seq = int(snap.get("next_dispatch_seq", 1))
	next_inspection_seq = int(snap.get("next_inspection_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	total_rebates_credited_cp = int(snap.get("total_rebates_credited_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	workshops.clear()
	for wv in (snap.get("workshops", []) as Array):
		if wv is Dictionary:
			workshops.append((wv as Dictionary).duplicate(true))

	slots = new_slots
	wheels = r_wh["table"]
	carriages = r_ca["table"]
	dispatches = r_di["table"]
	inspections = r_in["table"]

	road_rut_by_corridor.clear()
	var rut_in: Variant = snap.get("road_rut_by_corridor", {})
	if rut_in is Dictionary:
		for ck: String in _sorted_str_keys(rut_in as Dictionary):
			road_rut_by_corridor[ck] = int((rut_in as Dictionary)[ck])

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs WheelwrightCarriageSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav`:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot sections + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "wheelwright_carriage_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("wheelwright_carriage_v1"),
		"game_build": "realmgdx-wheelwright-carriage-1",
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
			"format": "realm-wheelwright-carriage-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into WheelwrightCarriageSim (+ ItemLedger).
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

	var sim := WheelwrightCarriageSim.new()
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
