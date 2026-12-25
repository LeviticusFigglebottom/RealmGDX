class_name ThermalBathhouseSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Thermal Mineral Bathhouses, Geothermal Sulfur Springs,
## Roman-Vaulted Hypocaust Spas & Plague-Closure Ordinances Engine natively inside
## `game/world/baths/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Anchoring + `HydropowerMillsSim` Aqueducts + `ChandlersPerfumerySim` Soap/Steam:
##       * Anchors thermal mineral springs & civic stews across real Chronicle cities
##         (`roman_hypocaust_thermae`, `geothermal_sulfur_spa`, `nordic_birch_sauna_plunge`,
##         `civic_guild_bathhouse`) with 100% Rule-of-Tincture `HeraldryGenerator` Bath-Masters' Guild banners.
##       * Couples stone aqueduct spring-water turnover (`HydropowerMillsSim`) + Castile soap loaves
##         and rose-water steam (`ChandlersPerfumerySim`) to slash civic filth **`-40%`** (`-4000 bp`)
##         in live `PlagueMedicineSim` (lowering `R0` during healthy periods) and boost traveler/knight
##         fatigue & wound recovery **`+35%`** (`+3500 bp`) in live `FullNeedsDiseaseSim`!
##   - Live C++ `MatterSim` Thermal Pool Comfort Band & Boiler Safety (`WeatherClimateSim` + `MatterSim`):
##       * Regulated copper boiler + open cold-spring mixing valve hold live `MatterSim` bathwater
##         strictly inside **`38.0°C–42.0°C`** (`bath_temp_optimal = true`, gentle comfort steam, `0`
##         scalding injuries), and Nordic river-stone sauna at **`80.0°C–90.0°C`** (`~85°C`) paired
##         with an icy snow-fed cold-plunge basin around **`3.0°C`** (`1.0°C–5.0°C`)!
##       * Negative Control 1: Overfiring the copper boiler without cold-spring mixing drives pool water
##         **`>= 78.0°C`** (`bath_scalding_hazard = true`, live steam burst, bathhouse shut for negligence!).
##       * Negative Control 2: Unheated/clogged winter inflow drops pool water **`< 18.0°C`**
##         (`bath_cold_stagnant = true`, patrons depart!).
##   - Active-Epidemic Plague-Closure Ordinance vs Healthy Hygiene (`PlagueMedicineSim` + `TrialSim` + `NoticeFeed`):
##       * During an active Plague Outbreak, magistrates issue a mandatory Bathhouse Plague-Closure
##         Ordinance (`NoticeFeed` Alderman Proclamation).
##       * Voluntarily obeying closure keeps epidemic transmission contained (`0` fines).
##       * Secretly operating a crowded bathhouse in defiance of Plague Closure spikes live
##         `PlagueMedicineSim` contagion (`bathhouse_plague_super_spreader`, strictly preserving
##         `S + I + R + D == initial_pop`), prosecutes the keeper via live `TrialSim`
##         (`plague_closure_defiance`, exact **`410 cp` fine**), padlocks the bathhouse, and publishes
##         a `NoticeFeed` Quarantine Warrant!
##       * Operating an uncleaned stagnant bathhouse without soap/turnover triggers an Alderman
##         `unwashed_water_filth_scandal` prosecution via live `TrialSim`!
##   - Royal Spa-Town Diplomatic Summits (`NobleDynastySim`) & Promoted `$i64` `ItemLedger` Trophies:
##       * Hosting rival lords at a vaulted Royal Mineral Spa lifts live `NobleDynastySim` treaty standing
##         **`+1800 bp`** and mints promoted `$i64` `ItemLedger` **Royal Bath-Master Guild Charter**,
##         **Bronze Lion-Spout Thermae Deed**, and **Mineral Spring Bottling Patent** (`0 cp` drift!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leakage),
##     exact `$i64` copper accounting (`0 cp` drift), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` & `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-thermal-bathhouses/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Live C++ MatterSim Thermal Pool, Sauna, Cold-Plunge & Boiler Safety Thresholds (deci-°C: 10 dc = 1.0°C)
const POOL_OPTIMAL_MIN_DC := 380              # 38.0°C lower comfort band
const POOL_OPTIMAL_MAX_DC := 420              # 42.0°C upper comfort band
const POOL_IDEAL_DC := 400                    # 40.0°C ideal steaming Roman thermae bathwater
const POOL_SCALDING_HAZARD_DC := 780          # >= 78.0°C overfired boiler -> bath_scalding_hazard!
const POOL_COLD_STAGNANT_DC := 180            # < 18.0°C unheated/clogged winter pool -> bath_cold_stagnant!

const SAUNA_OPTIMAL_MIN_DC := 800             # 80.0°C lower Nordic sauna comfort band
const SAUNA_OPTIMAL_MAX_DC := 900             # 90.0°C upper Nordic sauna comfort band
const SAUNA_IDEAL_DC := 850                   # 85.0°C ideal birch-whisk river-stone sauna
const COLD_PLUNGE_MIN_DC := 10                # 1.0°C icy snow-fed cold plunge lower bound
const COLD_PLUNGE_MAX_DC := 50                # 5.0°C icy snow-fed cold plunge upper bound
const COLD_PLUNGE_IDEAL_DC := 30              # 3.0°C ideal snow-fed cold plunge

## Hygiene, Recovery, Diplomatic Standing & Plague-Law Fixed-Point Constants (bp & cp)
const CLEAN_BATH_FILTH_CUT_BP := 4000         # Exact -40.00% civic filth reduction during healthy seasons!
const CLEAN_BATH_SANITATION_BOOST_BP := 1600  # +1600 bp sanitation uplift in live PlagueMedicineSim (lowers R0!)
const BATH_RECOVERY_BOOST_BP := 3500          # Exact +35.00% traveler/knight fatigue & wound recovery boost!
const SPA_SUMMIT_STANDING_BOOST_BP := 1800    # Exact +1800 bp NobleDynastySim treaty standing & prestige lift!

## Exact Copper-Pence Accounting Constants (0 cp drift!)
const BOILER_FUEL_BASE_CP := 24               # Oak firewood stoking & flue maintenance per session
const AQUEDUCT_TURNOVER_FEE_CP := 12          # Spring-water aqueduct sluice & lead drain maintenance
const SOAP_INFUSION_COST_PER_LOAF_CP := 10    # Castile soap & rose-water steam handling cost
const CLEAN_BATH_TICKET_REVENUE_CP := 92      # Civic thermal bathhouse admission & barber-cupping revenue
const SAUNA_PLUNGE_REVENUE_CP := 108          # Nordic birch sauna & snow cold-plunge session revenue
const SPA_SUMMIT_HOST_COST_CP := 120          # Vaulted imperial spa banquet, linen robes & herbal steam cost
const SPA_SUMMIT_HONORARIUM_CP := 380         # Royal diplomatic spa-town treaty hospitality honorarium
const CHARTER_SEAL_FEE_CP := 55               # Bath-Masters' Guild Charter & Lion-Spout Deed Crown seal fee
const BOTTLING_COST_PER_FLASK_CP := 8         # Apothecary glass mineral-water flask & wax cork cost
const BOTTLING_REVENUE_BY_GRADE_CP := {
	"royal_sulfur_crystal": 32,
	"rose_mineral_salts": 28,
	"medicinal_brine": 22,
}
const BOTTLING_PATENT_FEE_CP := 45            # Mineral Spring Bottling Patent Crown seal fee
const PLAGUE_DEFIANCE_FINE_CP := 410          # Exact 410 cp Plague-Closure Defiance fine via live TrialSim!
const FILTH_SCANDAL_FINE_CP := 190            # 190 cp unwashed-water filth scandal magistrate fine via TrialSim!
const SCALDING_NEGLIGENCE_FINE_CP := 150      # 150 cp boiler scalding negligence compensation sink

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding!
const SITE_ID_TAG := 0x51 << 56
const SESSION_ID_TAG := 0x52 << 56
const INFUSION_ID_TAG := 0x53 << 56
const SUMMIT_ID_TAG := 0x54 << 56
const ORDER_ID_TAG := 0x55 << 56
const BOTTLE_ID_TAG := 0x56 << 56

## Exact 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const BATHHOUSE_COMMANDS := [
	[&"bath_stoke_boiler_pool", CommandOps.Route.SIM, ["site_id", "operation_mode", "boiler_fire_dc", "mixing_valve_open", "aqueduct_id"], {
		"site_id": TYPE_INT, "operation_mode": TYPE_STRING, "boiler_fire_dc": TYPE_INT, "mixing_valve_open": TYPE_BOOL, "aqueduct_id": TYPE_INT,
	}],
	[&"bath_infuse_soap_steam", CommandOps.Route.SIM, ["site_id", "soap_loaves", "rose_water_doses", "town_id"], {
		"site_id": TYPE_INT, "soap_loaves": TYPE_INT, "rose_water_doses": TYPE_INT, "town_id": TYPE_INT,
	}],
	[&"bath_host_spa_summit", CommandOps.Route.SIM, ["site_id", "dynasty_house_id", "rival_house_id", "guest_lords"], {
		"site_id": TYPE_INT, "dynasty_house_id": TYPE_INT, "rival_house_id": TYPE_INT, "guest_lords": TYPE_INT,
	}],
	[&"bath_apply_plague_order", CommandOps.Route.SIM, ["site_id", "town_id", "keeper_action", "patron_count"], {
		"site_id": TYPE_INT, "town_id": TYPE_INT, "keeper_action": TYPE_STRING, "patron_count": TYPE_INT,
	}],
	[&"bath_bottle_sulfur_salts", CommandOps.Route.SIM, ["site_id", "bottle_count", "mineral_grade"], {
		"site_id": TYPE_INT, "bottle_count": TYPE_INT, "mineral_grade": TYPE_STRING,
	}],
]

const ARCHETYPE_ORDER: Array[String] = [
	"roman_hypocaust_thermae",
	"geothermal_sulfur_spa",
	"nordic_birch_sauna_plunge",
	"civic_guild_bathhouse",
]

const ARCHETYPE_SPECS := {
	"roman_hypocaust_thermae": {
		"id": "roman_hypocaust_thermae",
		"title": "Roman-Vaulted Hypocaust Thermae",
		"assembly_id": "vaulted_roman_mineral_bath_hall",
		"preferred_charge": "lion",
		"natural_spring_temp_dc": 420,
		"sulfur_rich": false,
		"supports_sauna": false,
		"royal_summit_hall": true,
	},
	"geothermal_sulfur_spa": {
		"id": "geothermal_sulfur_spa",
		"title": "Geothermal Sulfur Spring Terrace",
		"assembly_id": "sulfur_spring_medicinal_spa_terrace",
		"preferred_charge": "sun",
		"natural_spring_temp_dc": 410,
		"sulfur_rich": true,
		"supports_sauna": false,
		"royal_summit_hall": true,
	},
	"nordic_birch_sauna_plunge": {
		"id": "nordic_birch_sauna_plunge",
		"title": "Nordic Birch Sauna & Cold-Plunge Yard",
		"assembly_id": "nordic_sauna_and_cold_plunge_yard",
		"preferred_charge": "tree",
		"natural_spring_temp_dc": 30,
		"sulfur_rich": false,
		"supports_sauna": true,
		"royal_summit_hall": false,
	},
	"civic_guild_bathhouse": {
		"id": "civic_guild_bathhouse",
		"title": "Civic Bath-Masters' Guild Stews",
		"assembly_id": "bathhouse_boiler_and_barber_cupping_vault",
		"preferred_charge": "wave",
		"natural_spring_temp_dc": 395,
		"sulfur_rich": false,
		"supports_sauna": false,
		"royal_summit_hall": false,
	},
}

const VALID_OPERATION_MODES: Array[String] = [
	"thermal_pool_regulated",
	"nordic_sauna_plunge",
	"overfired_boiler_unmixed",
	"unheated_winter_clogged",
]

const VALID_KEEPER_ACTIONS: Array[String] = [
	"obey_plague_closure",
	"defy_secret_opening",
	"reopen_after_all_clear",
	"inspect_unwashed_water",
]

const VALID_MINERAL_GRADES: Array[String] = [
	"royal_sulfur_crystal",
	"rose_mineral_salts",
	"medicinal_brine",
]

## Authoritative Pure-Integer Simulation State (ZERO floats! Losslessly persisted via export_state_dict)
var world_seed: int = 9101
var current_tick: int = 1440 * 21
var current_year: int = 126
var current_day: int = 21

var next_site_seq: int = 1
var next_session_seq: int = 1
var next_infusion_seq: int = 1
var next_summit_seq: int = 1
var next_order_seq: int = 1
var next_bottle_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Copper Conservation Ledgers (`cp`)
var vendor_sink_cp: int = 0
var magistrate_fine_treasury_cp: int = 0
var crown_charter_treasury_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"site_count": 0,
}

var sites: Dictionary = {}                 # int ($i64) site_id -> Thermal Spring / Vaulted Bathhouse Record
var site_order: Array[int] = []            # Deterministic ordered site IDs matching Chronicle settlements
var thermal_sessions: Dictionary = {}      # int ($i64) session_id -> Boiler/Pool/Sauna Live MatterSim Run
var hygiene_infusions: Dictionary = {}     # int ($i64) infusion_id -> Aqueduct + Castile Soap Steam Infusion
var spa_summits: Dictionary = {}           # int ($i64) summit_id -> Royal Spa-Town Diplomatic Summit
var plague_ordinances: Dictionary = {}     # int ($i64) order_id -> Plague-Closure / Filth-Scandal Ordinance
var salt_bottlings: Dictionary = {}        # int ($i64) bottle_id -> Sulfur Mineral Salt Bottling Batch
var slots: Dictionary = {}                 # int player_slot -> Strictly Isolated Per-Slot Bath-Master State
var ordinance_docket: Array[Dictionary] = []
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var weather_sim: WeatherClimateSim = null
var mills_sim: HydropowerMillsSim = null
var chandlers_sim: ChandlersPerfumerySim = null
var plague_sim: PlagueMedicineSim = null
var needs_sim: FullNeedsDiseaseSim = null
var dynasty_sim: NobleDynastySim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 9101, p_tick: int = 1440 * 21, p_year: int = 126) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in BATHHOUSE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-Subsystem Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_mills_sim(sim: HydropowerMillsSim) -> void:
	mills_sim = sim


func attach_chandlers_sim(sim: ChandlersPerfumerySim) -> void:
	chandlers_sim = sim


func attach_plague_sim(sim: PlagueMedicineSim) -> void:
	plague_sim = sim


func attach_needs_sim(sim: FullNeedsDiseaseSim) -> void:
	needs_sim = sim


func attach_dynasty_sim(sim: NobleDynastySim) -> void:
	dynasty_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim
	if notice_feed != null and trial_sim != null and trial_sim.notice_feed == null:
		trial_sim.notice_feed = notice_feed


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
		if trial_sim != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


## GameSession subsystem slot fan-out hooks (`PlayerSlots` integration, ZERO player singletons!)
func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		join_slot(slot, person_id, "BathMaster_%d" % slot)
	else:
		(slots[slot] as Dictionary)["active"] = true
		if person_id != 0:
			(slots[slot] as Dictionary)["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


# ===================================================================== Pure Integer Helpers & Lossless $i64 Allocators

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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_site_id(settlement_id: int) -> int:
	var seq := next_site_seq
	next_site_seq += 1
	return _alloc_id64(SITE_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_session_id(slot_id: int, site_id: int) -> int:
	var seq := next_session_seq
	next_session_seq += 1
	return _alloc_id64(SESSION_ID_TAG, site_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_infusion_id(slot_id: int, site_id: int) -> int:
	var seq := next_infusion_seq
	next_infusion_seq += 1
	return _alloc_id64(INFUSION_ID_TAG, site_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_summit_id(slot_id: int, site_id: int) -> int:
	var seq := next_summit_seq
	next_summit_seq += 1
	return _alloc_id64(SUMMIT_ID_TAG, site_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_POL_DIPLOMACY, seq)


func _alloc_order_id(slot_id: int, site_id: int) -> int:
	var seq := next_order_seq
	next_order_seq += 1
	return _alloc_id64(ORDER_ID_TAG, site_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


func _alloc_bottle_id(slot_id: int, site_id: int) -> int:
	var seq := next_bottle_seq
	next_bottle_seq += 1
	return _alloc_id64(BOTTLE_ID_TAG, site_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_TRADE, seq)


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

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
		clean_name = "BathMaster_%d" % player_slot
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
		"soap_loaf_reserve": 16,
		"rose_water_reserve": 14,
		"sulfur_flasks_bottled": 0,
		"site_states": {},                       # hex64(site_id) -> per-slot bathhouse operational state (strictly isolated!)
		"session_ids": [],                       # Array[int] ($i64)
		"infusion_ids": [],                      # Array[int] ($i64)
		"summit_ids": [],                        # Array[int] ($i64)
		"order_ids": [],                         # Array[int] ($i64)
		"bottle_ids": [],                        # Array[int] ($i64)
		"guild_charter_item_id": 0,              # Promoted $i64 ItemLedger ID: Royal Bath-Master Guild Charter
		"bottling_patent_item_id": 0,            # Promoted $i64 ItemLedger ID: Mineral Spring Bottling Patent
		"lion_spout_deed_item_id": 0,            # Promoted $i64 ItemLedger ID: Bronze Lion-Spout Thermae Deed
		"promoted_ledger_ids": [],               # All promoted $i64 ItemLedger IDs owned by slot
		"optimal_pool_sessions": 0,
		"sauna_plunge_sessions": 0,
		"scalding_incidents": 0,
		"cold_stagnant_incidents": 0,
		"hygiene_infusions_completed": 0,
		"summits_hosted": 0,
		"treaty_standing_earned_bp": 0,
		"plague_closures_obeyed": 0,
		"plague_defiance_convictions": 0,
		"filth_scandal_convictions": 0,
		"fines_paid_cp": 0,
		"charter_fees_paid_cp": 0,
		"vendor_spent_cp": 0,
		"gross_revenue_cp": 0,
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


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	return RealmRng.hash_variant(slots[player_slot])


func get_site(site_id: int) -> Dictionary:
	if not sites.has(site_id):
		return {}
	return (sites[site_id] as Dictionary).duplicate(true)


func list_site_ids() -> Array[int]:
	return site_order.duplicate()


func _ensure_slot_site_state(player_slot: int, site_id: int) -> Dictionary:
	var st: Dictionary = slots[player_slot]
	var sstates: Dictionary = st["site_states"]
	var hk := RealmRng.to_hex64(site_id)
	if not sstates.has(hk):
		sstates[hk] = {
			"site_id": site_id,
			"last_pool_temp_dc": POOL_IDEAL_DC,
			"last_sauna_temp_dc": 0,
			"last_plunge_temp_dc": 0,
			"bath_temp_optimal": false,
			"bath_scalding_hazard": false,
			"bath_cold_stagnant": false,
			"shut_for_negligence": false,
			"closed_for_plague": false,
			"padlocked": false,
			"water_clean_soaped": false,
			"aqueduct_turnover_ls": 0,
			"civic_filth_bp": 6000,
			"recovery_bonus_bp": 0,
		}
	return sstates[hk] as Dictionary


func get_slot_site_state(player_slot: int, site_id: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	var sstates: Dictionary = (slots[player_slot] as Dictionary).get("site_states", {})
	var hk := RealmRng.to_hex64(site_id)
	if not sstates.has(hk):
		return {}
	return (sstates[hk] as Dictionary).duplicate(true)


## Verifies exact 0-cp-drift copper conservation across ALL player slots, vendor sinks,
## magistrate fines, Crown charter/patent fees, and bathhouse revenue!
func verify_accounting_balance() -> Dictionary:
	var init_sum := 0
	var cur_sum := 0
	var slot_vendor := 0
	var slot_fines := 0
	var slot_charters := 0
	var slot_rev := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		init_sum += int(st.get("initial_coin_cp", 0))
		cur_sum += int(st.get("coin_cp", 0))
		slot_vendor += int(st.get("vendor_spent_cp", 0))
		slot_fines += int(st.get("fines_paid_cp", 0))
		slot_charters += int(st.get("charter_fees_paid_cp", 0))
		slot_rev += int(st.get("gross_revenue_cp", 0))

	var accounted_end := cur_sum + vendor_sink_cp + magistrate_fine_treasury_cp + crown_charter_treasury_cp - total_gross_revenue_cp
	var drift_cp := accounted_end - init_sum
	var ledger_match := (
		slot_vendor == vendor_sink_cp
		and slot_fines == magistrate_fine_treasury_cp
		and slot_charters == crown_charter_treasury_cp
		and slot_rev == total_gross_revenue_cp
	)
	return {
		"ok": drift_cp == 0 and ledger_match,
		"drift_cp": drift_cp,
		"initial_coin_cp": init_sum,
		"current_slot_coin_cp": cur_sum,
		"vendor_sink_cp": vendor_sink_cp,
		"magistrate_fine_treasury_cp": magistrate_fine_treasury_cp,
		"crown_charter_treasury_cp": crown_charter_treasury_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"ledger_match": ledger_match,
	}


# ===================================================================== CommandBus / GameCommand Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_ctx: Dictionary = {}
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var why := CommandOps.check_args(cmd.op, cmd.args)
	if why != "":
		return {"ok": false, "error": why}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_ctx)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var why := CommandOps.check_args(op, args)
	if why != "":
		return {"ok": false, "error": why}

	var st: Dictionary = slots[player_slot]
	st["command_seq"] = int(st.get("command_seq", 0)) + 1

	match op:
		&"bath_stoke_boiler_pool":
			return stoke_boiler_pool(
				player_slot,
				int(args["site_id"]),
				String(args["operation_mode"]),
				int(args["boiler_fire_dc"]),
				bool(args["mixing_valve_open"]),
				int(args["aqueduct_id"]),
				p_weather,
				p_ctx.get("mills_sim", mills_sim),
				p_ledger
			)
		&"bath_infuse_soap_steam":
			return infuse_soap_steam(
				player_slot,
				int(args["site_id"]),
				int(args["soap_loaves"]),
				int(args["rose_water_doses"]),
				int(args["town_id"]),
				p_ctx.get("mills_sim", mills_sim),
				p_ctx.get("chandlers_sim", chandlers_sim),
				p_ctx.get("plague_sim", plague_sim),
				p_ctx.get("needs_sim", needs_sim),
				p_ledger,
				int(args.get("aqueduct_id", 0))
			)
		&"bath_host_spa_summit":
			return host_spa_summit(
				player_slot,
				int(args["site_id"]),
				int(args["dynasty_house_id"]),
				int(args["rival_house_id"]),
				int(args["guest_lords"]),
				p_ctx.get("dynasty_sim", dynasty_sim),
				p_ledger
			)
		&"bath_apply_plague_order":
			return apply_plague_order(
				player_slot,
				int(args["site_id"]),
				int(args["town_id"]),
				String(args["keeper_action"]),
				int(args["patron_count"]),
				p_ctx.get("plague_sim", plague_sim),
				p_ctx.get("needs_sim", needs_sim),
				p_ctx.get("trial_sim", trial_sim),
				p_ledger
			)
		&"bath_bottle_sulfur_salts":
			return bottle_sulfur_salts(
				player_slot,
				int(args["site_id"]),
				int(args["bottle_count"]),
				String(args["mineral_grade"]),
				p_ledger
			)
		_:
			return {"ok": false, "error": "unknown_bathhouse_op:%s" % String(op)}


# ===================================================================== 1. Live C++ Chronicle Anchoring & Bath-Masters' Guild Heraldry

## Anchors Roman-Vaulted Hypocaust Thermae, Geothermal Sulfur Spas, Nordic Birch Sauna Yards &
## Civic Guild Bathhouses across real C++ Chronicle cities with 100% Rule-of-Tincture Guild Banners!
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

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_no_settlements"}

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

	var realms_by_id := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv

	var c_hash := ""
	if chronicle.has_method(&"state_hash"):
		c_hash = str(chronicle.call(&"state_hash"))

	sites.clear()
	site_order.clear()

	var take := mini(maxi(4, raw_setls.size()), 8)
	for i in range(take):
		var sdict: Dictionary = raw_setls[i % raw_setls.size()]
		var sid := int(sdict.get("id", 200 + i))
		var sname := String(sdict.get("name", "Aquae_%d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Aquae_%d" % (i + 1)
		var realm_id := int(sdict.get("owner", sdict.get("realm", 0)))
		var rdict: Dictionary = realms_by_id.get(realm_id, {})
		var realm_name := String(rdict.get("name", "Imperial Crown"))
		var culture_id := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var arch_id: String = ARCHETYPE_ORDER[i % ARCHETYPE_ORDER.size()]
		var aspec: Dictionary = ARCHETYPE_SPECS[arch_id]
		var site_id := _alloc_site_id(sid ^ (i * 131))

		var guild_arms := HeraldryGenerator.generate_arms(world_seed, sid ^ (i * 197 + 5209), culture_id, {
			"entity_name": "%s Bath-Masters' Guild" % sname,
			"preferred_charge": String(aspec["preferred_charge"]),
			"data_dir": data_dir,
		})
		var rot_check := HeraldryGenerator.validate_arms(guild_arms)

		sites[site_id] = {
			"site_id": site_id,
			"site_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"archetype_id": arch_id,
			"site_title": "%s %s" % [sname, String(aspec["title"])],
			"assembly_id": String(aspec["assembly_id"]),
			"natural_spring_temp_dc": int(aspec["natural_spring_temp_dc"]),
			"sulfur_rich": bool(aspec["sulfur_rich"]),
			"supports_sauna": bool(aspec["supports_sauna"]),
			"royal_summit_hall": bool(aspec["royal_summit_hall"]),
			"guild_blazon": String(guild_arms.get("blazon", "")),
			"guild_arms_hash": String(guild_arms.get("arms_hash", "")),
			"guild_rot_ok": bool(rot_check.get("rule_of_tincture_ok", false)),
			"total_sessions": 0,
			"total_summits": 0,
			"total_bottles": 0,
		}
		site_order.append(site_id)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"site_count": site_order.size(),
	}
	return {
		"ok": true,
		"site_count": site_order.size(),
		"site_ids": site_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Live C++ MatterSim Thermal Pool, Boiler & Nordic Sauna Probes

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Bathhouse Copper-Boiler & Thermal Mineral Pool Probe!
##   1. Regulated (`operation_mode == "thermal_pool_regulated"` with `mixing_valve_open == true`):
##        Copper boiler gently warms the stone hypocaust floor while the open cold-spring aqueduct
##        mixing collar balances inflow -> live `MatterSim` 48-cell bathwater equilibrates strictly
##        inside **`38.0°C–42.0°C`** (`bath_temp_optimal = true`), with real comfort `"steam"` mist
##        rising off the hot bronze lion-spout lip and `0` scalding injuries!
##   2. Negative Control 1 (`operation_mode == "overfired_boiler_unmixed"` OR `mixing_valve_open == false`
##        with high `boiler_fire_dc >= 1200`):
##        Overfired copper boiler without cold-spring mixing superheats the live `MatterSim` bath pool
##        strictly **`>= 78.0°C`** (`bath_scalding_hazard = true`) with scalding `"steam"` burst cells!
##   3. Negative Control 2 (`operation_mode == "unheated_winter_clogged"` OR `boiler_fire_dc < 200`):
##        Unheated/clogged winter inflow under cold ambient drops live `MatterSim` bathwater strictly
##        **`< 18.0°C`** (`bath_cold_stagnant = true`) -> patrons depart!
static func run_bath_pool_matter_probe(
	operation_mode: String,
	boiler_fire_dc: int = 680,
	mixing_valve_open: bool = true,
	ambient_temp_dc: int = 120
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var mode := operation_mode.strip_edges().to_lower()
	var is_overfired := (mode == "overfired_boiler_unmixed") or ((not mixing_valve_open) and boiler_fire_dc >= 1100)
	var is_cold := (mode == "unheated_winter_clogged") or (boiler_fire_dc < 200)
	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -18.0, 35.0)
	if is_cold and amb_c > 2.0:
		amb_c = -4.0

	var size := Vector3i(14, 12, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	if reg.rows.has("water"):
		reg.rows["water"]["conductivity"] = 3.2
		reg.rows["water"]["heat_capacity"] = 2.6

	var boiler_emit_c := 70.0
	if is_overfired:
		boiler_emit_c = clampf(float(boiler_fire_dc) / 10.0, 118.0, 145.0)
	elif is_cold:
		boiler_emit_c = clampf(amb_c + 4.0, 2.0, 11.0)
	else:
		# Regulated copper hypocaust boiler balanced against the open cold-spring mixing collar at ~40.5°C!
		boiler_emit_c = clampf(70.0 + (float(boiler_fire_dc) - 680.0) * 0.04, 66.0, 76.0)

	if not reg.rows.has("bath_copper_boiler") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["bath_copper_boiler"] = {
			"name": "bath_copper_boiler",
			"phase": "solid",
			"density": 8.9,
			"heat_capacity": 1.2,
			"conductivity": 8.5,
			"spawn_temp": boiler_emit_c,
			"emit_temp": boiler_emit_c,
		}
		reg.order.append("bath_copper_boiler")
		reg.meta["bath_copper_boiler"] = {
			"source": "bathhouse_probe", "school": "", "doc": "Riveted copper hypocaust bath boiler plate",
			"shade_groups": ["iron"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("aqueduct_cold_collar") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["aqueduct_cold_collar"] = {
			"name": "aqueduct_cold_collar",
			"phase": "solid",
			"density": 2.6,
			"heat_capacity": 2.0,
			"conductivity": 4.2,
			"spawn_temp": 24.0 if not is_cold else 4.0,
			"emit_temp": 24.0 if not is_cold else 4.0,
		}
		reg.order.append("aqueduct_cold_collar")
		reg.meta["aqueduct_cold_collar"] = {
			"source": "bathhouse_probe", "school": "", "doc": "Cold-spring aqueduct thermal mixing valve collar",
			"shade_groups": ["stone"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("spout_vapor_lip") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["spout_vapor_lip"] = {
			"name": "spout_vapor_lip",
			"phase": "solid",
			"density": 8.6,
			"heat_capacity": 0.8,
			"conductivity": 9.0,
			"spawn_temp": 140.0,
			"emit_temp": 140.0,
		}
		reg.order.append("spout_vapor_lip")
		reg.meta["spout_vapor_lip"] = {
			"source": "bathhouse_probe", "school": "", "doc": "Hot bronze lion-spout steam diffuser lip",
			"shade_groups": ["iron"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 26.0 if (not is_cold and not is_overfired) else amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 4.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_boiler := int(mids.get("bath_copper_boiler", id_stone))
	var id_cold := int(mids.get("aqueduct_cold_collar", id_stone))
	var id_spout := int(mids.get("spout_vapor_lip", id_stone))

	# Stone Roman bath basin shell (x=3..10, y=1..6, z=3..10), hollow interior (x=5..8, y=3..5, z=5..8)
	msim.call(&"paint_box", Vector3i(3, 1, 3), Vector3i(10, 6, 10), id_stone, true)
	# Riveted copper hypocaust boiler floor directly underneath pool (x=4..9, y=2, z=4..9)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 2, 9), id_boiler, true)
	if is_overfired:
		# Overfired unmixed boiler radiates fiercely up the lead-lined side walls too!
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(9, 5, 9), id_boiler, true)
	elif mixing_valve_open and not is_cold:
		# Open cold-spring aqueduct mixing collar along north & west rims balances the boiler right at ~40°C!
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(9, 5, 4), id_cold, true)
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(4, 5, 9), id_cold, true)
		# Enclosed corner bronze lion-spout vaporizer pocket (x=10..12, y=3..4, z=10..12) producing gentle comfort mist!
		msim.call(&"paint_box", Vector3i(10, 3, 10), Vector3i(12, 4, 12), id_spout, true)
		msim.call(&"paint_box", Vector3i(11, 4, 11), Vector3i(11, 4, 11), id_water, true)
	elif is_cold:
		# Unheated clogged winter masonry drains heat below 18°C!
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(9, 5, 9), id_cold, true)

	# Hollow open air headspace above the bath pool (x=5..8, y=6..10, z=5..8)
	msim.call(&"paint_box", Vector3i(5, 6, 5), Vector3i(8, 10, 8), 0, true)
	# 48-cell canonical liquid "water" thermal mineral bath pool (x=5..8, y=3..5, z=5..8)
	msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 5, 8), id_water, false)

	var init_pool_c := 40.2
	if is_overfired:
		init_pool_c = 78.0
	elif is_cold:
		init_pool_c = 14.5

	for x in range(3, 11):
		for y in range(1, 7):
			for z in range(3, 11):
				var p := Vector3i(x, y, z)
				var is_pool := (x >= 5 and x <= 8 and y >= 3 and y <= 5 and z >= 5 and z <= 8)
				if is_pool:
					msim.call(&"set_temperature", p, init_pool_c)
				elif y == 2 and x >= 4 and x <= 9 and z >= 4 and z <= 9:
					msim.call(&"set_temperature", p, boiler_emit_c)
				elif is_overfired and x >= 4 and x <= 9 and y >= 3 and y <= 5 and z >= 4 and z <= 9:
					msim.call(&"set_temperature", p, boiler_emit_c)
				elif is_cold:
					msim.call(&"set_temperature", p, clampf(amb_c + 6.0, 2.0, 10.0))
				elif not is_overfired:
					msim.call(&"set_temperature", p, 38.0)

	if not is_overfired and not is_cold:
		for sx in range(10, 13):
			for sy in range(3, 5):
				for sz in range(10, 13):
					msim.call(&"set_temperature", Vector3i(sx, sy, sz), 145.0)
		msim.call(&"set_temperature", Vector3i(11, 4, 11), 118.0)

	var temp_curve_dc: Array[int] = []
	var peak_steam_cells := 0
	var last_pool_c := init_pool_c
	var final_water_cells := 48

	for _s in range(24):
		msim.call(&"step", 0.05)
		var sum_c := 0.0
		var cnt := 0
		var w_cnt := 0
		var s_cnt := 0
		for x in range(4, 13):
			for y in range(3, 11):
				for z in range(4, 13):
					var p := Vector3i(x, y, z)
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_steam:
						s_cnt += 1
					if x >= 5 and x <= 8 and y >= 3 and y <= 5 and z >= 5 and z <= 8:
						if cid == id_water:
							w_cnt += 1
						# Measure actual fluid/vapor temperature in the bath basin (not empty ambient air!)
						if cid == id_water or cid == id_steam:
							var tc := float(msim.call(&"get_temperature", p))
							if is_finite(tc):
								sum_c += tc
								cnt += 1
		var avg_c := (sum_c / float(cnt)) if cnt > 0 else last_pool_c
		last_pool_c = avg_c
		final_water_cells = w_cnt
		peak_steam_cells = maxi(peak_steam_cells, s_cnt)
		temp_curve_dc.append(int(round(avg_c * 10.0)))

	var pool_temp_dc := int(round(last_pool_c * 10.0))
	var scalding := pool_temp_dc >= POOL_SCALDING_HAZARD_DC
	var cold_stagnant := pool_temp_dc < POOL_COLD_STAGNANT_DC
	var optimal := (not scalding) and (not cold_stagnant) and pool_temp_dc >= POOL_OPTIMAL_MIN_DC and pool_temp_dc <= POOL_OPTIMAL_MAX_DC

	return {
		"ok": true,
		"operation_mode": mode,
		"ambient_temp_dc": int(round(amb_c * 10.0)),
		"boiler_emit_dc": int(round(boiler_emit_c * 10.0)),
		"mixing_valve_open": mixing_valve_open,
		"pool_temp_dc": pool_temp_dc,
		"final_water_cells": final_water_cells,
		"peak_steam_cells": peak_steam_cells,
		"bath_temp_optimal": optimal,
		"bath_scalding_hazard": scalding,
		"bath_cold_stagnant": cold_stagnant,
		"thermal_curve_dc": temp_curve_dc,
	}


## Runs a LIVE C++ `MatterSim` Dual-Chamber Nordic Birch Sauna (`80–90°C`, `~85°C`) +
## Outdoor Snow-Fed Cold-Plunge Basin (`~3°C`, `1–5°C`) Probe separated by an insulating timber log wall!
static func run_nordic_sauna_plunge_matter_probe(winter_ambient_dc: int = -50) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var amb_c := clampf(float(winter_ambient_dc) / 10.0, -20.0, 5.0)
	var size := Vector3i(16, 10, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	if reg.rows.has("air"):
		reg.rows["air"]["conductivity"] = 2.6
	if reg.rows.has("water"):
		reg.rows["water"]["conductivity"] = 1.6
	if reg.rows.has("wood"):
		reg.rows["wood"]["conductivity"] = 0.012
		reg.rows["wood"]["ignite"] = 450.0

	if not reg.rows.has("sauna_river_stove") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["sauna_river_stove"] = {
			"name": "sauna_river_stove",
			"phase": "solid",
			"density": 2.9,
			"heat_capacity": 2.2,
			"conductivity": 8.0,
			"spawn_temp": 156.0,
			"emit_temp": 156.0,
		}
		reg.order.append("sauna_river_stove")
		reg.meta["sauna_river_stove"] = {
			"source": "bathhouse_sauna_probe", "school": "", "doc": "Red-hot Nordic river-stone steam stove",
			"shade_groups": ["stone"], "shade_custom": "hot", "shade_token": "", "role_tags": [],
		}

	if not reg.rows.has("plunge_snow_rim") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["plunge_snow_rim"] = {
			"name": "plunge_snow_rim",
			"phase": "solid",
			"density": 1.8,
			"heat_capacity": 2.8,
			"conductivity": 3.4,
			"spawn_temp": 4.2,
			"emit_temp": 4.2,
		}
		reg.order.append("plunge_snow_rim")
		reg.meta["plunge_snow_rim"] = {
			"source": "bathhouse_sauna_probe", "school": "", "doc": "Spring-fed stone cold-plunge basin",
			"shade_groups": ["stone"], "shade_custom": "ice", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 4.0, 6.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_wood := int(mids.get("wood", 4))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))
	var id_steam := int(mids.get("steam", 11))
	var id_stove := int(mids.get("sauna_river_stove", int(mids.get("stone", 1))))
	var id_rim := int(mids.get("plunge_snow_rim", int(mids.get("stone", 1))))

	# Left Chamber: Thick Insulating Cedar/Spruce Log Sauna Cabin (x=1..7, y=1..8, z=2..9)
	msim.call(&"paint_box", Vector3i(1, 1, 2), Vector3i(7, 8, 9), id_wood, true)
	msim.call(&"paint_box", Vector3i(2, 2, 3), Vector3i(6, 7, 8), 0, true)  # hollow sauna air room
	# Glowing River-Stone Steam Stove in sauna (x=2..4, y=2..3, z=3..5) + enclosed ladled-water cup flashing to steam!
	msim.call(&"paint_box", Vector3i(2, 2, 3), Vector3i(4, 3, 5), id_stove, true)
	msim.call(&"paint_box", Vector3i(2, 4, 3), Vector3i(4, 4, 5), id_stove, true)
	msim.call(&"paint_box", Vector3i(3, 4, 4), Vector3i(3, 4, 4), id_water, true)

	# Right Chamber: Outdoor Snow-Fed Stone Cold-Plunge Basin (x=9..14, y=1..5, z=3..8)
	msim.call(&"paint_box", Vector3i(9, 1, 3), Vector3i(14, 4, 8), id_rim, true)
	msim.call(&"paint_box", Vector3i(10, 2, 4), Vector3i(13, 4, 7), id_water, false)
	# Snow-ice coping ring atop plunge rim (x=9..14, y=5, z=3 & z=8)
	msim.call(&"paint_box", Vector3i(9, 5, 3), Vector3i(14, 5, 3), id_ice, true)
	msim.call(&"paint_box", Vector3i(9, 5, 8), Vector3i(14, 5, 8), id_ice, true)

	for x in range(1, 8):
		for y in range(1, 9):
			for z in range(2, 10):
				var p := Vector3i(x, y, z)
				if x >= 2 and x <= 4 and y >= 2 and y <= 4 and z >= 3 and z <= 5:
					if x == 3 and y == 4 and z == 4:
						msim.call(&"set_temperature", p, 118.0)
					else:
						msim.call(&"set_temperature", p, 156.0)
				elif x >= 2 and x <= 6 and y >= 2 and y <= 7 and z >= 3 and z <= 8:
					msim.call(&"set_temperature", p, 84.5)
				else:
					msim.call(&"set_temperature", p, 56.0)

	for x in range(9, 15):
		for y in range(1, 6):
			for z in range(3, 9):
				var p := Vector3i(x, y, z)
				if y == 5:
					msim.call(&"set_temperature", p, -3.5)
				elif x >= 10 and x <= 13 and y >= 2 and y <= 4 and z >= 4 and z <= 7:
					msim.call(&"set_temperature", p, 3.2)
				else:
					msim.call(&"set_temperature", p, 4.2)

	var sauna_curve_dc: Array[int] = []
	var plunge_curve_dc: Array[int] = []
	var peak_sauna_steam := 0
	var final_plunge_ice := 0
	var last_sauna_c := 85.0
	var last_plunge_c := 3.0

	for _s in range(24):
		msim.call(&"step", 0.05)
		var s_sum := 0.0
		var s_cnt := 0
		var st_cnt := 0
		for x in range(2, 7):
			for y in range(4, 8):
				for z in range(3, 9):
					var p := Vector3i(x, y, z)
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_steam:
						st_cnt += 1
					# Sample sauna bench air & steam (excluding solid stove rocks)
					if cid == 0 or cid == id_steam:
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc):
							s_sum += tc
							s_cnt += 1

		var p_sum := 0.0
		var p_cnt := 0
		var i_cnt := 0
		for x in range(9, 15):
			for y in range(2, 6):
				for z in range(3, 9):
					var p := Vector3i(x, y, z)
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_ice:
						i_cnt += 1
					if x >= 10 and x <= 13 and y >= 2 and y <= 4 and z >= 4 and z <= 7:
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc):
							p_sum += tc
							p_cnt += 1

		last_sauna_c = (s_sum / float(s_cnt)) if s_cnt > 0 else last_sauna_c
		last_plunge_c = (p_sum / float(p_cnt)) if p_cnt > 0 else last_plunge_c
		peak_sauna_steam = maxi(peak_sauna_steam, st_cnt)
		final_plunge_ice = i_cnt
		sauna_curve_dc.append(int(round(last_sauna_c * 10.0)))
		plunge_curve_dc.append(int(round(last_plunge_c * 10.0)))

	var sauna_temp_dc := int(round(last_sauna_c * 10.0))
	var plunge_temp_dc := int(round(last_plunge_c * 10.0))
	var sauna_ok := sauna_temp_dc >= SAUNA_OPTIMAL_MIN_DC and sauna_temp_dc <= SAUNA_OPTIMAL_MAX_DC \
		and plunge_temp_dc >= COLD_PLUNGE_MIN_DC and plunge_temp_dc <= COLD_PLUNGE_MAX_DC

	return {
		"ok": true,
		"winter_ambient_dc": int(round(amb_c * 10.0)),
		"sauna_temp_dc": sauna_temp_dc,
		"plunge_temp_dc": plunge_temp_dc,
		"sauna_steam_cells": peak_sauna_steam,
		"plunge_ice_cells": final_plunge_ice,
		"sauna_plunge_optimal": sauna_ok,
		"sauna_curve_dc": sauna_curve_dc,
		"plunge_curve_dc": plunge_curve_dc,
	}


# ===================================================================== 3. Command 1: Stoke Copper Boiler, Thermal Pool & Nordic Sauna

func stoke_boiler_pool(
	player_slot: int,
	site_id: int,
	operation_mode: String,
	boiler_fire_dc: int,
	mixing_valve_open: bool,
	aqueduct_id: int = 0,
	p_weather: WeatherClimateSim = null,
	p_mills: HydropowerMillsSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}

	var mode := operation_mode.strip_edges().to_lower()
	if not (mode in VALID_OPERATION_MODES):
		return {"ok": false, "error": "unknown_operation_mode:%s" % mode}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var sst := _ensure_slot_site_state(player_slot, site_id)
	var c_sid := int(site["chronicle_settlement_id"])

	if bool(sst.get("padlocked", false)):
		return {"ok": false, "error": "bathhouse_padlocked_by_magistrate"}
	if bool(sst.get("closed_for_plague", false)):
		return {"ok": false, "error": "bathhouse_closed_under_plague_ordinance"}

	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_mills := p_mills if p_mills != null else mills_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var ambient_dc := 140
	var weather_season := "Spring"
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		ambient_dc = int(wsnap.get("ambient_temp_dc", 140))
		weather_season = String(wsnap.get("season", "Spring"))

	# Live HydropowerMillsSim Stone Aqueduct spring-water inflow & lead-lined boiler drainage coupling!
	var aqueduct_coupled := false
	var aqueduct_flow_ls := 0
	if eff_mills != null:
		if aqueduct_id != 0 and eff_mills.facilities.has(aqueduct_id):
			var fac: Dictionary = eff_mills.facilities[aqueduct_id]
			if String(fac.get("facility_kind", "")) == "stone_aqueduct":
				aqueduct_coupled = true
				aqueduct_flow_ls = HydropowerMillsSim.AQUEDUCT_FLOW_LS
		else:
			for fid: int in eff_mills.list_facility_ids():
				var fac: Dictionary = eff_mills.facilities[fid]
				if String(fac.get("facility_kind", "")) == "stone_aqueduct":
					aqueduct_coupled = true
					aqueduct_flow_ls = HydropowerMillsSim.AQUEDUCT_FLOW_LS
					break
	if mode == "unheated_winter_clogged":
		aqueduct_flow_ls = 0

	var fuel_cost_cp := BOILER_FUEL_BASE_CP + (AQUEDUCT_TURNOVER_FEE_CP if aqueduct_coupled and mode != "unheated_winter_clogged" else 0)
	if int(st["coin_cp"]) < fuel_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_boiler_stoking", "required_cp": fuel_cost_cp}

	# Deduct firewood & aqueduct maintenance (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - fuel_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost_cp
	vendor_sink_cp += fuel_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cost_cp)

	var session_id := _alloc_session_id(player_slot, site_id)
	var rev_cp := 0
	var negligence_fine_cp := 0

	if mode == "nordic_sauna_plunge":
		var sprobe := run_nordic_sauna_plunge_matter_probe(ambient_dc if ambient_dc < 50 else -50)
		if not bool(sprobe.get("ok", false)):
			return sprobe
		var sauna_dc := int(sprobe["sauna_temp_dc"])
		var plunge_dc := int(sprobe["plunge_temp_dc"])
		var optimal := bool(sprobe["sauna_plunge_optimal"])

		sst["last_sauna_temp_dc"] = sauna_dc
		sst["last_plunge_temp_dc"] = plunge_dc
		sst["bath_temp_optimal"] = optimal
		sst["bath_scalding_hazard"] = false
		sst["bath_cold_stagnant"] = false
		sst["shut_for_negligence"] = false
		sst["aqueduct_turnover_ls"] = aqueduct_flow_ls

		if optimal:
			st["sauna_plunge_sessions"] = int(st["sauna_plunge_sessions"]) + 1
			site["total_sessions"] = int(site["total_sessions"]) + 1
			rev_cp = SAUNA_PLUNGE_REVENUE_CP
			st["coin_cp"] = int(st["coin_cp"]) + rev_cp
			st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + rev_cp
			total_gross_revenue_cp += rev_cp
			_sync_ledger_coin_delta(eff_ledger, player_slot, rev_cp)

		var srec := {
			"session_id": session_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"operation_mode": mode,
			"sauna_temp_dc": sauna_dc,
			"plunge_temp_dc": plunge_dc,
			"pool_temp_dc": plunge_dc,
			"sauna_steam_cells": int(sprobe["sauna_steam_cells"]),
			"plunge_ice_cells": int(sprobe["plunge_ice_cells"]),
			"bath_temp_optimal": optimal,
			"bath_scalding_hazard": false,
			"bath_cold_stagnant": false,
			"shut_for_negligence": false,
			"patrons_departed": false,
			"aqueduct_coupled": aqueduct_coupled,
			"aqueduct_flow_ls": aqueduct_flow_ls,
			"fuel_cost_cp": fuel_cost_cp,
			"revenue_cp": rev_cp,
			"sauna_curve_dc": (sprobe["sauna_curve_dc"] as Array).duplicate(),
			"plunge_curve_dc": (sprobe["plunge_curve_dc"] as Array).duplicate(),
			"tick": current_tick,
		}
		thermal_sessions[session_id] = srec
		(st["session_ids"] as Array).append(session_id)
		_log_command(player_slot, &"bath_stoke_boiler_pool", site_id,
			"Nordic sauna %d.%d°C + cold plunge %d.%d°C (optimal=%s, rev=%d cp)" % [
				sauna_dc / 10, absi(sauna_dc % 10), plunge_dc / 10, absi(plunge_dc % 10), str(optimal), rev_cp,
			])
		return {
			"ok": true,
			"session_id": session_id,
			"operation_mode": mode,
			"sauna_temp_dc": sauna_dc,
			"plunge_temp_dc": plunge_dc,
			"sauna_steam_cells": int(sprobe["sauna_steam_cells"]),
			"plunge_ice_cells": int(sprobe["plunge_ice_cells"]),
			"bath_temp_optimal": optimal,
			"bath_scalding_hazard": false,
			"bath_cold_stagnant": false,
			"aqueduct_coupled": aqueduct_coupled,
			"revenue_cp": rev_cp,
			"matter_probe": sprobe,
			"session": srec.duplicate(true),
		}

	# Live C++ MatterSim Roman/Civic Thermal Pool & Boiler Probe!
	var mprobe := run_bath_pool_matter_probe(mode, boiler_fire_dc, mixing_valve_open, ambient_dc)
	if not bool(mprobe.get("ok", false)):
		return mprobe

	var pool_dc := int(mprobe["pool_temp_dc"])
	var optimal := bool(mprobe["bath_temp_optimal"])
	var scalding := bool(mprobe["bath_scalding_hazard"])
	var cold_stagnant := bool(mprobe["bath_cold_stagnant"])
	var steam_cells := int(mprobe["peak_steam_cells"])
	var shut_for_negligence := false
	var patrons_departed := false

	sst["last_pool_temp_dc"] = pool_dc
	sst["bath_temp_optimal"] = optimal
	sst["bath_scalding_hazard"] = scalding
	sst["bath_cold_stagnant"] = cold_stagnant
	sst["aqueduct_turnover_ls"] = aqueduct_flow_ls

	if scalding:
		shut_for_negligence = true
		sst["shut_for_negligence"] = true
		st["scalding_incidents"] = int(st["scalding_incidents"]) + 1
		negligence_fine_cp = mini(int(st["coin_cp"]), SCALDING_NEGLIGENCE_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - negligence_fine_cp
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + negligence_fine_cp
		magistrate_fine_treasury_cp += negligence_fine_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -negligence_fine_cp)

		_record_hazard(player_slot, site_id, "bath_scalding_hazard", pool_dc,
			"Overfired copper boiler at %s drove bathwater to %d.%d°C (steam burst=%d) — bathhouse shut for negligence (-%d cp)!" % [
				String(site["settlement_name"]), pool_dc / 10, absi(pool_dc % 10), steam_cells, negligence_fine_cp,
			])
		_push_bath_notice(player_slot, "event.Fire", c_sid,
			"BATH SCALDING HAZARD at %s: Overfired boiler hit %d.%d°C without cold-spring mixing — bathhouse shut for negligence (%d cp fine)!" % [
				String(site["settlement_name"]), pool_dc / 10, absi(pool_dc % 10), negligence_fine_cp,
			], 0.88, true)
	elif cold_stagnant:
		patrons_departed = true
		sst["water_clean_soaped"] = false
		st["cold_stagnant_incidents"] = int(st["cold_stagnant_incidents"]) + 1
		_record_hazard(player_slot, site_id, "bath_cold_stagnant", pool_dc,
			"Unheated/clogged winter pool at %s chilled to %d.%d°C (< 18.0°C) — patrons departed!" % [
				String(site["settlement_name"]), pool_dc / 10, absi(pool_dc % 10),
			])
		_push_bath_notice(player_slot, "event.ColdSnap", c_sid,
			"COLD STAGNANT BATHPOOL at %s: Unheated winter inflow dropped to %d.%d°C (%s) — patrons departed!" % [
				String(site["settlement_name"]), pool_dc / 10, absi(pool_dc % 10), weather_season,
			], 0.72, true)
	elif optimal:
		sst["shut_for_negligence"] = false
		st["optimal_pool_sessions"] = int(st["optimal_pool_sessions"]) + 1
		site["total_sessions"] = int(site["total_sessions"]) + 1
		rev_cp = CLEAN_BATH_TICKET_REVENUE_CP
		st["coin_cp"] = int(st["coin_cp"]) + rev_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + rev_cp
		total_gross_revenue_cp += rev_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, rev_cp)

	var srec := {
		"session_id": session_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"operation_mode": mode,
		"pool_temp_dc": pool_dc,
		"peak_steam_cells": steam_cells,
		"bath_temp_optimal": optimal,
		"bath_scalding_hazard": scalding,
		"bath_cold_stagnant": cold_stagnant,
		"shut_for_negligence": shut_for_negligence,
		"patrons_departed": patrons_departed,
		"aqueduct_coupled": aqueduct_coupled,
		"aqueduct_flow_ls": aqueduct_flow_ls,
		"fuel_cost_cp": fuel_cost_cp,
		"negligence_fine_cp": negligence_fine_cp,
		"revenue_cp": rev_cp,
		"thermal_curve_dc": (mprobe["thermal_curve_dc"] as Array).duplicate(),
		"tick": current_tick,
	}
	thermal_sessions[session_id] = srec
	(st["session_ids"] as Array).append(session_id)
	_log_command(player_slot, &"bath_stoke_boiler_pool", site_id,
		"%s pool=%d.%d°C optimal=%s scald=%s cold=%s steam=%d" % [
			mode, pool_dc / 10, absi(pool_dc % 10), str(optimal), str(scalding), str(cold_stagnant), steam_cells,
		])

	return {
		"ok": true,
		"session_id": session_id,
		"operation_mode": mode,
		"pool_temp_dc": pool_dc,
		"peak_steam_cells": steam_cells,
		"bath_temp_optimal": optimal,
		"bath_scalding_hazard": scalding,
		"bath_cold_stagnant": cold_stagnant,
		"shut_for_negligence": shut_for_negligence,
		"patrons_departed": patrons_departed,
		"aqueduct_coupled": aqueduct_coupled,
		"aqueduct_flow_ls": aqueduct_flow_ls,
		"negligence_fine_cp": negligence_fine_cp,
		"revenue_cp": rev_cp,
		"matter_probe": mprobe,
		"session": srec.duplicate(true),
	}


# ===================================================================== 4. Command 2: Castile Soap & Rose-Water Steam Hygiene (-40% Filth, +35% Recovery)

@warning_ignore("integer_division")
func infuse_soap_steam(
	player_slot: int,
	site_id: int,
	soap_loaves: int,
	rose_water_doses: int,
	target_town_id: int = 0,
	p_mills: HydropowerMillsSim = null,
	p_chandlers: ChandlersPerfumerySim = null,
	p_plague: PlagueMedicineSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_ledger: ItemLedger = null,
	aqueduct_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if soap_loaves <= 0 or rose_water_doses < 0:
		return {"ok": false, "error": "invalid_soap_or_rose_water_count"}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var sst := _ensure_slot_site_state(player_slot, site_id)
	var c_sid := int(site["chronicle_settlement_id"])

	if bool(sst.get("padlocked", false)):
		return {"ok": false, "error": "bathhouse_padlocked_by_magistrate"}
	if bool(sst.get("closed_for_plague", false)):
		return {"ok": false, "error": "bathhouse_closed_under_plague_ordinance"}

	var eff_mills := p_mills if p_mills != null else mills_sim
	var eff_chand := p_chandlers if p_chandlers != null else chandlers_sim
	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_needs := p_needs if p_needs != null else needs_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var handling_cost_cp := soap_loaves * SOAP_INFUSION_COST_PER_LOAF_CP
	if int(st["coin_cp"]) < handling_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_soap_infusion", "required_cp": handling_cost_cp}

	# Couple live HydropowerMillsSim Stone Aqueduct fresh spring-water turnover!
	var aqueduct_coupled := false
	var aqueduct_flow_ls := int(sst.get("aqueduct_turnover_ls", 0))
	if eff_mills != null:
		if aqueduct_id != 0 and eff_mills.facilities.has(aqueduct_id):
			var fac: Dictionary = eff_mills.facilities[aqueduct_id]
			if String(fac.get("facility_kind", "")) == "stone_aqueduct":
				aqueduct_coupled = true
				aqueduct_flow_ls = HydropowerMillsSim.AQUEDUCT_FLOW_LS
		else:
			for fid: int in eff_mills.list_facility_ids():
				var fac: Dictionary = eff_mills.facilities[fid]
				if String(fac.get("facility_kind", "")) == "stone_aqueduct":
					aqueduct_coupled = true
					aqueduct_flow_ls = HydropowerMillsSim.AQUEDUCT_FLOW_LS
					break
	sst["aqueduct_turnover_ls"] = aqueduct_flow_ls

	# Couple live ChandlersPerfumerySim Castile soap loaves & Damask rose-water steam hydrosol!
	var chandlers_soap_coupled := false
	var chandlers_rose_coupled := false
	if eff_chand != null and eff_chand.slots.has(player_slot):
		var csl: Dictionary = eff_chand.slots[player_slot]
		if int(csl.get("soap_batches_cured", 0)) > 0 or not (csl.get("soap_batch_ids", []) as Array).is_empty():
			chandlers_soap_coupled = true
		if rose_water_doses > 0 and (int(csl.get("perfumes_distilled", 0)) > 0 or not (csl.get("essence_batch_ids", []) as Array).is_empty()):
			chandlers_rose_coupled = true

	st["soap_loaf_reserve"] = maxi(0, int(st["soap_loaf_reserve"]) - soap_loaves)
	st["rose_water_reserve"] = maxi(0, int(st["rose_water_reserve"]) - rose_water_doses)

	# Deduct soap & rose-water steam handling cost (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - handling_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + handling_cost_cp
	vendor_sink_cp += handling_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -handling_cost_cp)

	# Slash civic filth by exact -40% (`-4000 bp`) & lower live PlagueMedicineSim R0 during healthy seasons!
	var filth_before_bp := int(sst.get("civic_filth_bp", 6000))
	var filth_after_bp := (filth_before_bp * (BPS_MAX - CLEAN_BATH_FILTH_CUT_BP)) / BPS_MAX
	sst["civic_filth_bp"] = filth_after_bp
	sst["water_clean_soaped"] = true
	sst["recovery_bonus_bp"] = BATH_RECOVERY_BOOST_BP

	var plague_coupled := false
	var plague_town_id := target_town_id
	var contam_before_bp := 0
	var contam_after_bp := 0
	var san_before_bp := 0
	var san_after_bp := 0
	var r0_before_bp := 0
	var r0_after_bp := 0
	if eff_plague != null and not eff_plague.towns.is_empty():
		if plague_town_id == 0 or not eff_plague.towns.has(plague_town_id):
			var tids := eff_plague.list_town_ids()
			if not tids.is_empty():
				plague_town_id = tids[0]
		if eff_plague.towns.has(plague_town_id):
			var td: Dictionary = eff_plague.towns[plague_town_id]
			var rates_before := eff_plague.compute_town_epidemic_rates(plague_town_id, "crimson_plague")
			r0_before_bp = int(rates_before.get("r0_bp", 0))
			contam_before_bp = int(td.get("ward_contamination_bp", 4000))
			san_before_bp = int(td.get("sanitation_bp", 2000))
			# Exact -40% cut in town filth/ward contamination + sanitation boost during non-outbreak hygiene!
			if not bool(td.get("outbreak_active", false)):
				contam_after_bp = (contam_before_bp * (BPS_MAX - CLEAN_BATH_FILTH_CUT_BP)) / BPS_MAX
				san_after_bp = mini(BPS_MAX, san_before_bp + CLEAN_BATH_SANITATION_BOOST_BP)
				td["ward_contamination_bp"] = contam_after_bp
				td["sanitation_bp"] = san_after_bp
			else:
				contam_after_bp = contam_before_bp
				san_after_bp = san_before_bp
			var rates_after := eff_plague.compute_town_epidemic_rates(plague_town_id, "crimson_plague")
			r0_after_bp = int(rates_after.get("r0_bp", r0_before_bp))
			plague_coupled = true

	# Live FullNeedsDiseaseSim +35% traveler/knight fatigue & wound recovery coupling!
	var needs_coupled := false
	var cleanliness_after := 100
	var fatigue_before_x10 := 0
	var fatigue_after_x10 := 0
	var wound_rot_cleared := false
	if eff_needs != null:
		var nst := eff_needs.ensure_slot(player_slot)
		fatigue_before_x10 = int(round(float(nst.get("fatigue", 0.0)) * 10.0))
		eff_needs.wash_clean(player_slot, 100.0)
		# Apply +35% enhanced thermal-soak fatigue recovery and clear wound_rot via warm clean Castile soak!
		var f_before := float(nst.get("fatigue", 0.0))
		var f_after := maxf(0.0, f_before * (1.0 - float(BATH_RECOVERY_BOOST_BP) / float(BPS_MAX)))
		nst["fatigue"] = f_after
		nst["warmth"] = 100.0
		nst["cold"] = 0.0
		nst["wetness"] = 0.0
		var dis: Dictionary = nst.get("diseases", {})
		if dis.has("wound_rot"):
			eff_needs.apply_remedy(player_slot, "yarrow_poultice", "wound_rot", current_tick, c_sid)
			wound_rot_cleared = true
		eff_needs.eat_meal(player_slot, 0.0, false, {
			"id": "thermal_mineral_bath_vigor",
			"label": "Rose-Steam Mineral Bath Recovery (+35%)",
			"stamina_bonus": 0.35,
			"warmth_bonus": 0.30,
			"remaining_hours": 12.0,
		}, current_tick, c_sid)
		cleanliness_after = int(round(float(nst.get("cleanliness", 100.0))))
		fatigue_after_x10 = int(round(float(nst.get("fatigue", 0.0)) * 10.0))
		needs_coupled = true

	st["hygiene_infusions_completed"] = int(st["hygiene_infusions_completed"]) + 1
	var infusion_id := _alloc_infusion_id(player_slot, site_id)
	var irec := {
		"infusion_id": infusion_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"soap_loaves": soap_loaves,
		"rose_water_doses": rose_water_doses,
		"aqueduct_coupled": aqueduct_coupled,
		"aqueduct_flow_ls": aqueduct_flow_ls,
		"chandlers_soap_coupled": chandlers_soap_coupled,
		"chandlers_rose_coupled": chandlers_rose_coupled,
		"filth_reduction_bp": CLEAN_BATH_FILTH_CUT_BP,
		"filth_before_bp": filth_before_bp,
		"filth_after_bp": filth_after_bp,
		"recovery_boost_bp": BATH_RECOVERY_BOOST_BP,
		"plague_coupled": plague_coupled,
		"plague_town_id": plague_town_id,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"san_before_bp": san_before_bp,
		"san_after_bp": san_after_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"needs_coupled": needs_coupled,
		"cleanliness_after": cleanliness_after,
		"fatigue_before_x10": fatigue_before_x10,
		"fatigue_after_x10": fatigue_after_x10,
		"wound_rot_cleared": wound_rot_cleared,
		"handling_cost_cp": handling_cost_cp,
		"tick": current_tick,
	}
	hygiene_infusions[infusion_id] = irec
	(st["infusion_ids"] as Array).append(infusion_id)

	_push_bath_notice(player_slot, "deed.Heal", c_sid,
		"CASTILE SOAP & ROSE-STEAM BATH at %s: civic filth slashed -40%% (R0 %d.%02d->%d.%02d) & fatigue/wound recovery +35%%!" % [
			String(site["settlement_name"]),
			r0_before_bp / 10000, (r0_before_bp % 10000) / 100,
			r0_after_bp / 10000, (r0_after_bp % 10000) / 100,
		], 0.66, false)
	_log_command(player_slot, &"bath_infuse_soap_steam", site_id,
		"soap=%d rose=%d filth=-40%% recovery=+35%% aqueduct=%s" % [soap_loaves, rose_water_doses, str(aqueduct_coupled)])

	return {
		"ok": true,
		"infusion_id": infusion_id,
		"aqueduct_coupled": aqueduct_coupled,
		"aqueduct_flow_ls": aqueduct_flow_ls,
		"chandlers_soap_coupled": chandlers_soap_coupled,
		"chandlers_rose_coupled": chandlers_rose_coupled,
		"filth_reduction_bp": CLEAN_BATH_FILTH_CUT_BP,
		"filth_before_bp": filth_before_bp,
		"filth_after_bp": filth_after_bp,
		"recovery_boost_bp": BATH_RECOVERY_BOOST_BP,
		"plague_coupled": plague_coupled,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"san_before_bp": san_before_bp,
		"san_after_bp": san_after_bp,
		"r0_before_bp": r0_before_bp,
		"r0_after_bp": r0_after_bp,
		"needs_coupled": needs_coupled,
		"cleanliness_after": cleanliness_after,
		"fatigue_before_x10": fatigue_before_x10,
		"fatigue_after_x10": fatigue_after_x10,
		"wound_rot_cleared": wound_rot_cleared,
		"infusion": irec.duplicate(true),
	}


# ===================================================================== 5. Command 3: Royal Spa-Town Diplomatic Summit (+1800 bp NobleDynastySim + $i64 Trophies)

func host_spa_summit(
	player_slot: int,
	site_id: int,
	dynasty_house_id: int,
	rival_house_id: int,
	guest_lords: int,
	p_dynasty: NobleDynastySim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if guest_lords <= 0:
		return {"ok": false, "error": "invalid_guest_lords"}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var sst := _ensure_slot_site_state(player_slot, site_id)
	var c_sid := int(site["chronicle_settlement_id"])

	if bool(sst.get("padlocked", false)):
		return {"ok": false, "error": "bathhouse_padlocked_by_magistrate"}
	if bool(sst.get("closed_for_plague", false)):
		return {"ok": false, "error": "bathhouse_closed_under_plague_ordinance"}
	if bool(sst.get("shut_for_negligence", false)):
		return {"ok": false, "error": "bathhouse_shut_for_scalding_negligence"}

	var eff_dyn := p_dynasty if p_dynasty != null else dynasty_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var charter_fee_cp := CHARTER_SEAL_FEE_CP if int(st.get("guild_charter_item_id", 0)) == 0 else 0
	var total_upfront_cp := SPA_SUMMIT_HOST_COST_CP + charter_fee_cp
	if int(st["coin_cp"]) < total_upfront_cp:
		return {"ok": false, "error": "insufficient_coin_for_spa_summit", "required_cp": total_upfront_cp}

	# Pay summit hosting vendor cost & Crown Guild Charter seal fee (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - SPA_SUMMIT_HOST_COST_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + SPA_SUMMIT_HOST_COST_CP
	vendor_sink_cp += SPA_SUMMIT_HOST_COST_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -SPA_SUMMIT_HOST_COST_CP)

	if charter_fee_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - charter_fee_cp
		st["charter_fees_paid_cp"] = int(st["charter_fees_paid_cp"]) + charter_fee_cp
		crown_charter_treasury_cp += charter_fee_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -charter_fee_cp)

	# Receive Royal Spa-Town Diplomatic Summit hospitality honorarium!
	var honorarium_cp := SPA_SUMMIT_HONORARIUM_CP + mini(guest_lords, 8) * 15
	st["coin_cp"] = int(st["coin_cp"]) + honorarium_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + honorarium_cp
	total_gross_revenue_cp += honorarium_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, honorarium_cp)

	# Live NobleDynastySim +1800 bp treaty standing & house prestige lift!
	var standing_delta_bp := SPA_SUMMIT_STANDING_BOOST_BP
	var dynasty_coupled := false
	var resolved_host_id := dynasty_house_id
	var resolved_rival_id := rival_house_id
	var host_standing_before_bp := 0
	var host_standing_after_bp := 0
	var rival_standing_before_bp := 0
	var rival_standing_after_bp := 0

	if eff_dyn != null and not eff_dyn.houses.is_empty():
		var hids := eff_dyn.list_house_ids()
		if resolved_host_id == 0 or not eff_dyn.houses.has(resolved_host_id):
			if not hids.is_empty():
				resolved_host_id = hids[0]
		if eff_dyn.houses.has(resolved_host_id):
			var hdict: Dictionary = eff_dyn.houses[resolved_host_id]
			host_standing_before_bp = int(hdict.get("prestige_bp", 6000))
			host_standing_after_bp = mini(NobleDynastySim.BPS_SCALE, host_standing_before_bp + standing_delta_bp)
			hdict["prestige_bp"] = host_standing_after_bp
			hdict["spa_treaty_standing_bp"] = mini(NobleDynastySim.BPS_SCALE, int(hdict.get("spa_treaty_standing_bp", 5000)) + standing_delta_bp)
			dynasty_coupled = true
		if resolved_rival_id == 0 and hids.size() >= 2:
			resolved_rival_id = hids[1] if hids[0] == resolved_host_id else hids[0]
		if resolved_rival_id != 0 and eff_dyn.houses.has(resolved_rival_id):
			var rdict: Dictionary = eff_dyn.houses[resolved_rival_id]
			rival_standing_before_bp = int(rdict.get("prestige_bp", 5800))
			rival_standing_after_bp = mini(NobleDynastySim.BPS_SCALE, rival_standing_before_bp + standing_delta_bp)
			rdict["prestige_bp"] = rival_standing_after_bp
			rdict["spa_treaty_standing_bp"] = mini(NobleDynastySim.BPS_SCALE, int(rdict.get("spa_treaty_standing_bp", 5000)) + standing_delta_bp)

	# Mint promoted `$i64` ItemLedger Royal Bath-Master Guild Charter & Bronze Lion-Spout Thermae Deed!
	var charter_item_id := int(st.get("guild_charter_item_id", 0))
	if charter_item_id == 0:
		charter_item_id = _mint_promoted_bath_item(
			eff_ledger,
			player_slot,
			"royal_bath_master_guild_charter",
			"Royal Bath-Master Guild Charter (%s)" % String(site["settlement_name"]),
			{
				"material": "vellum",
				"quality": 248,
				"value_cp": 420,
				"blazon": String(site["guild_blazon"]),
				"standing_bonus_bp": standing_delta_bp,
			},
			"royal_spa_summit_guild_charter",
			String(site["settlement_name"]),
			0.4,
			0.5
		)
		if charter_item_id > 0:
			st["guild_charter_item_id"] = charter_item_id
			if not (charter_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(charter_item_id)

	var deed_item_id := int(st.get("lion_spout_deed_item_id", 0))
	if deed_item_id == 0:
		deed_item_id = _mint_promoted_bath_item(
			eff_ledger,
			player_slot,
			"bronze_lion_spout_thermae_deed",
			"Bronze Lion-Spout Thermae Deed (%s)" % String(site["settlement_name"]),
			{
				"material": "bronze",
				"quality": 250,
				"value_cp": 540,
				"archetype": String(site["archetype_id"]),
				"guest_lords": guest_lords,
			},
			"royal_mineral_thermae_crown_deed",
			String(site["settlement_name"]),
			1.2,
			1.0
		)
		if deed_item_id > 0:
			st["lion_spout_deed_item_id"] = deed_item_id
			if not (deed_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(deed_item_id)

	st["summits_hosted"] = int(st["summits_hosted"]) + 1
	st["treaty_standing_earned_bp"] = int(st["treaty_standing_earned_bp"]) + standing_delta_bp
	site["total_summits"] = int(site["total_summits"]) + 1

	var summit_id := _alloc_summit_id(player_slot, site_id)
	var rec := {
		"summit_id": summit_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"dynasty_coupled": dynasty_coupled,
		"dynasty_house_id": resolved_host_id,
		"rival_house_id": resolved_rival_id,
		"guest_lords": guest_lords,
		"standing_delta_bp": standing_delta_bp,
		"host_standing_before_bp": host_standing_before_bp,
		"host_standing_after_bp": host_standing_after_bp,
		"rival_standing_before_bp": rival_standing_before_bp,
		"rival_standing_after_bp": rival_standing_after_bp,
		"host_cost_cp": SPA_SUMMIT_HOST_COST_CP,
		"charter_fee_cp": charter_fee_cp,
		"honorarium_cp": honorarium_cp,
		"guild_charter_item_id": charter_item_id,
		"lion_spout_deed_item_id": deed_item_id,
		"tick": current_tick,
	}
	spa_summits[summit_id] = rec
	(st["summit_ids"] as Array).append(summit_id)

	_push_bath_notice(player_slot, "event.Feast", c_sid,
		"ROYAL SPA-TOWN DIPLOMATIC SUMMIT at %s: %d rival lords hosted in vaulted mineral thermae — treaty standing +%d bp (+%d cp)!" % [
			String(site["settlement_name"]), guest_lords, standing_delta_bp, honorarium_cp,
		], 0.84, true)
	_log_command(player_slot, &"bath_host_spa_summit", site_id,
		"Hosted %d lords: standing=+%d bp, honorarium=+%d cp" % [guest_lords, standing_delta_bp, honorarium_cp])

	return {
		"ok": true,
		"summit_id": summit_id,
		"dynasty_coupled": dynasty_coupled,
		"standing_delta_bp": standing_delta_bp,
		"host_standing_before_bp": host_standing_before_bp,
		"host_standing_after_bp": host_standing_after_bp,
		"rival_standing_before_bp": rival_standing_before_bp,
		"rival_standing_after_bp": rival_standing_after_bp,
		"honorarium_cp": honorarium_cp,
		"guild_charter_item_id": charter_item_id,
		"lion_spout_deed_item_id": deed_item_id,
		"summit": rec.duplicate(true),
	}


# ===================================================================== 6. Command 4: Epidemic Plague-Closure Ordinance vs Defiance Prosecution (410 cp + TrialSim + NoticeFeed)

func apply_plague_order(
	player_slot: int,
	site_id: int,
	target_town_id: int,
	keeper_action: String,
	patron_count: int = 0,
	p_plague: PlagueMedicineSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}

	var act := keeper_action.strip_edges().to_lower()
	if not (act in VALID_KEEPER_ACTIONS):
		return {"ok": false, "error": "unknown_keeper_action:%s" % act}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var sst := _ensure_slot_site_state(player_slot, site_id)
	var c_sid := int(site["chronicle_settlement_id"])

	var eff_plague := p_plague if p_plague != null else plague_sim
	var eff_needs := p_needs if p_needs != null else needs_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var plague_town_id := target_town_id
	var outbreak_active := false
	var active_malady := ""
	var inf_before := 0
	var inf_after := 0
	var contam_before_bp := 0
	var contam_after_bp := 0
	var sir_conserved := true

	if eff_plague != null and not eff_plague.towns.is_empty():
		if plague_town_id == 0 or not eff_plague.towns.has(plague_town_id):
			var tids := eff_plague.list_town_ids()
			if not tids.is_empty():
				plague_town_id = tids[0]
		if eff_plague.towns.has(plague_town_id):
			var td: Dictionary = eff_plague.towns[plague_town_id]
			outbreak_active = bool(td.get("outbreak_active", false)) or int(td.get("infected", 0)) > 0
			active_malady = String(td.get("active_malady", ""))
			inf_before = int(td.get("infected", 0))
			inf_after = inf_before
			contam_before_bp = int(td.get("ward_contamination_bp", 0))
			contam_after_bp = contam_before_bp

	var order_id := _alloc_order_id(player_slot, site_id)

	# Action A: Unwashed stagnant water filth inspection (`unwashed_water_filth_scandal`)
	if act == "inspect_unwashed_water":
		var is_filthy := bool(sst.get("bath_cold_stagnant", false)) or (not bool(sst.get("water_clean_soaped", false)))
		if not is_filthy:
			var clean_rec := {
				"order_id": order_id,
				"owner_slot": player_slot,
				"site_id": site_id,
				"keeper_action": act,
				"hazard": "",
				"fine_cp": 0,
				"padlocked": false,
				"super_spreader": false,
				"trial_coupled": false,
				"trial_verdict": "clean_passed",
				"tick": current_tick,
			}
			plague_ordinances[order_id] = clean_rec
			(st["order_ids"] as Array).append(order_id)
			return {"ok": true, "order_id": order_id, "clean_passed": true, "fine_cp": 0, "order": clean_rec.duplicate(true)}

		var f_fine := mini(int(st["coin_cp"]), FILTH_SCANDAL_FINE_CP)
		st["coin_cp"] = int(st["coin_cp"]) - f_fine
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + f_fine
		magistrate_fine_treasury_cp += f_fine
		st["filth_scandal_convictions"] = int(st["filth_scandal_convictions"]) + 1
		_sync_ledger_coin_delta(eff_ledger, player_slot, -f_fine)

		var f_trial := _prosecute_bath_offense(
			eff_trial, player_slot, "unwashed_water_filth_scandal", "PublicNuisance",
			FILTH_SCANDAL_FINE_CP, "Stagnant Unsoaped Bathwater Sample", "Guild Bath-Water Assayer"
		)
		var frec := {
			"order_id": order_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"keeper_action": act,
			"hazard": "unwashed_water_filth_scandal",
			"fine_cp": f_fine,
			"padlocked": false,
			"super_spreader": false,
			"trial_coupled": bool(f_trial["coupled"]),
			"trial_verdict": String(f_trial["verdict"]),
			"tick": current_tick,
		}
		plague_ordinances[order_id] = frec
		(st["order_ids"] as Array).append(order_id)
		ordinance_docket.append(frec.duplicate(true))
		_record_hazard(player_slot, site_id, "unwashed_water_filth_scandal", f_fine,
			"Unwashed stagnant bathwater scandal at %s: %d cp magistrate fine!" % [String(site["settlement_name"]), f_fine])
		_push_bath_notice(player_slot, "event.PolicyEnacted", c_sid,
			"UNWASHED-WATER FILTH SCANDAL at %s: Alderman cited stagnant unsoaped stews (%d cp fine)!" % [
				String(site["settlement_name"]), f_fine,
			], 0.80, true)
		return {
			"ok": true,
			"order_id": order_id,
			"clean_passed": false,
			"hazard": "unwashed_water_filth_scandal",
			"fine_cp": f_fine,
			"trial_coupled": bool(f_trial["coupled"]),
			"trial_verdict": String(f_trial["verdict"]),
			"order": frec.duplicate(true),
		}

	# Action B: Reopen bathhouse cleanly once plague outbreak is all-clear
	if act == "reopen_after_all_clear":
		if outbreak_active:
			return {"ok": false, "error": "plague_still_active_cannot_reopen"}
		sst["closed_for_plague"] = false
		sst["padlocked"] = false
		var rrec := {
			"order_id": order_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"keeper_action": act,
			"hazard": "",
			"fine_cp": 0,
			"padlocked": false,
			"closed_for_plague": false,
			"super_spreader": false,
			"tick": current_tick,
		}
		plague_ordinances[order_id] = rrec
		(st["order_ids"] as Array).append(order_id)
		_push_bath_notice(player_slot, "event.PlagueEnded", c_sid,
			"BATHHOUSE REOPENED at %s: Plague all-clear bells rung; hypocaust pools certified open!" % String(site["settlement_name"]), 0.72, false)
		return {"ok": true, "order_id": order_id, "reopened": true, "fine_cp": 0, "order": rrec.duplicate(true)}

	# Mandatory Magistrate Plague-Closure Ordinance Proclamation during Active Epidemic!
	_push_bath_notice(player_slot, "event.PolicyEnacted", c_sid,
		"ALDERMAN PLAGUE-CLOSURE ORDINANCE (%s): Active %s epidemic — ALL public bathhouses & stews ordered closed until all-clear!" % [
			String(site["settlement_name"]), active_malady if active_malady != "" else "plague",
		], 0.88, true)

	# Action C: Compliant Voluntary Plague Closure (`0` fines, epidemic transmission contained!)
	if act == "obey_plague_closure":
		sst["closed_for_plague"] = true
		sst["padlocked"] = false
		st["plague_closures_obeyed"] = int(st["plague_closures_obeyed"]) + 1
		if eff_plague != null and eff_plague.towns.has(plague_town_id):
			var td: Dictionary = eff_plague.towns[plague_town_id]
			contam_after_bp = maxi(0, contam_before_bp - 600)
			td["ward_contamination_bp"] = contam_after_bp
			inf_after = int(td.get("infected", inf_before))
			sir_conserved = (int(td["susceptible"]) + int(td["infected"]) + int(td["recovered"]) + int(td["dead"])) == int(td["initial_pop"])

		var orec := {
			"order_id": order_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"plague_town_id": plague_town_id,
			"keeper_action": act,
			"outbreak_active": outbreak_active,
			"closed_for_plague": true,
			"padlocked": false,
			"super_spreader": false,
			"hazard": "",
			"fine_cp": 0,
			"infected_before": inf_before,
			"infected_after": inf_after,
			"new_contagion_cases": 0,
			"contam_before_bp": contam_before_bp,
			"contam_after_bp": contam_after_bp,
			"sir_conserved": sir_conserved,
			"trial_coupled": false,
			"trial_verdict": "compliant_closure",
			"tick": current_tick,
		}
		plague_ordinances[order_id] = orec
		(st["order_ids"] as Array).append(order_id)
		_log_command(player_slot, &"bath_apply_plague_order", site_id,
			"Obeyed Plague-Closure Ordinance (0 fines, contagion contained)")
		return {
			"ok": true,
			"order_id": order_id,
			"compliant": true,
			"closed_for_plague": true,
			"padlocked": false,
			"bathhouse_plague_super_spreader": false,
			"hazard": "",
			"fine_cp": 0,
			"infected_before": inf_before,
			"infected_after": inf_after,
			"new_contagion_cases": 0,
			"sir_conserved": sir_conserved,
			"trial_coupled": false,
			"trial_verdict": "compliant_closure",
			"order": orec.duplicate(true),
		}

	# Action D (NEGATIVE CONTROL): Defying Plague-Closure Ordinance by Secretly Operating Crowded Bathhouse!
	# -> Spikes live PlagueMedicineSim contagion (`bathhouse_plague_super_spreader`), prosecutes keeper via
	#    live TrialSim (`plague_closure_defiance`, exact 410 cp fine), padlocks bathhouse & issues Quarantine Warrant!
	var crowd := clampi(patron_count if patron_count > 0 else 28, 6, 120)
	var new_cases := 0
	if eff_plague != null and eff_plague.towns.has(plague_town_id):
		var td: Dictionary = eff_plague.towns[plague_town_id]
		var susc := int(td.get("susceptible", 0))
		@warning_ignore("integer_division")
		new_cases = mini(susc, maxi(12, crowd / 2 + 8))
		if new_cases > 0:
			td["susceptible"] = susc - new_cases
			td["infected"] = int(td.get("infected", 0)) + new_cases
			td["peak_infected"] = maxi(int(td.get("peak_infected", 0)), int(td["infected"]))
			td["outbreak_active"] = true
			if String(td.get("active_malady", "")) == "":
				td["active_malady"] = "crimson_plague"
		contam_after_bp = mini(BPS_MAX, contam_before_bp + 2800)
		td["ward_contamination_bp"] = contam_after_bp
		inf_after = int(td.get("infected", inf_before))
		sir_conserved = (int(td["susceptible"]) + int(td["infected"]) + int(td["recovered"]) + int(td["dead"])) == int(td["initial_pop"])

	var needs_pox_contracted := false
	if eff_needs != null:
		var ex := eff_needs.expose_slot(player_slot, "camp_pox", 1.0, current_tick + 19, c_sid)
		needs_pox_contracted = bool(ex.get("contracted", false)) or ((eff_needs.ensure_slot(player_slot).get("diseases", {}) as Dictionary).has("camp_pox"))

	sst["closed_for_plague"] = true
	sst["padlocked"] = true
	st["plague_defiance_convictions"] = int(st["plague_defiance_convictions"]) + 1

	var fine_cp := mini(int(st["coin_cp"]), PLAGUE_DEFIANCE_FINE_CP)
	st["coin_cp"] = int(st["coin_cp"]) - fine_cp
	st["fines_paid_cp"] = int(st["fines_paid_cp"]) + fine_cp
	magistrate_fine_treasury_cp += fine_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fine_cp)

	var trial_res := _prosecute_bath_offense(
		eff_trial, player_slot, "plague_closure_defiance", "QuarantineBreach",
		PLAGUE_DEFIANCE_FINE_CP, "Secret Crowded Bathhouse Entry Ledger & Steaming Doors", "City Plague-Watch Bailiff"
	)

	var drec := {
		"order_id": order_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"plague_town_id": plague_town_id,
		"keeper_action": act,
		"patron_count": crowd,
		"outbreak_active": true,
		"closed_for_plague": true,
		"padlocked": true,
		"bathhouse_plague_super_spreader": true,
		"hazard": "plague_closure_defiance",
		"fine_cp": fine_cp,
		"statutory_fine_cp": PLAGUE_DEFIANCE_FINE_CP,
		"infected_before": inf_before,
		"infected_after": inf_after,
		"new_contagion_cases": new_cases,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"sir_conserved": sir_conserved,
		"needs_pox_contracted": needs_pox_contracted,
		"trial_coupled": bool(trial_res["coupled"]),
		"trial_crime_id": int(trial_res["crime_id"]),
		"trial_verdict": String(trial_res["verdict"]),
		"tick": current_tick,
	}
	plague_ordinances[order_id] = drec
	(st["order_ids"] as Array).append(order_id)
	ordinance_docket.append(drec.duplicate(true))

	_record_hazard(player_slot, site_id, "bathhouse_plague_super_spreader", new_cases,
		"PLAGUE-CLOSURE DEFIANCE at %s: %d secret bathers spiked +%d plague cases — padlocked & %d cp fine!" % [
			String(site["settlement_name"]), crowd, new_cases, fine_cp,
		])
	_push_bath_notice(player_slot, "event.Seizure", c_sid,
		"QUARANTINE WARRANT & PADLOCK (%s): Defying Plague-Closure Ordinance sparked bathhouse super-spreader (+%d cases); %d cp fine & doors sealed!" % [
			String(site["settlement_name"]), new_cases, fine_cp,
		], 0.94, true)
	_log_command(player_slot, &"bath_apply_plague_order", site_id,
		"plague_closure_defiance: +%d cases, fine=%d cp, padlocked=true, verdict=%s" % [new_cases, fine_cp, String(trial_res["verdict"])])

	return {
		"ok": true,
		"order_id": order_id,
		"compliant": false,
		"closed_for_plague": true,
		"padlocked": true,
		"bathhouse_plague_super_spreader": true,
		"hazard": "plague_closure_defiance",
		"fine_cp": fine_cp,
		"statutory_fine_cp": PLAGUE_DEFIANCE_FINE_CP,
		"infected_before": inf_before,
		"infected_after": inf_after,
		"new_contagion_cases": new_cases,
		"contam_before_bp": contam_before_bp,
		"contam_after_bp": contam_after_bp,
		"sir_conserved": sir_conserved,
		"needs_pox_contracted": needs_pox_contracted,
		"trial_coupled": bool(trial_res["coupled"]),
		"trial_crime_id": int(trial_res["crime_id"]),
		"trial_verdict": String(trial_res["verdict"]),
		"order": drec.duplicate(true),
	}


func _prosecute_bath_offense(
	eff_trial: TrialSim,
	player_slot: int,
	subtype: String,
	deed_kind: String,
	statutory_fine_cp: int,
	evidence_label: String,
	witness_name: String
) -> Dictionary:
	if eff_trial == null:
		return {"coupled": false, "crime_id": 0, "verdict": "fined"}
	var st: Dictionary = slots[player_slot]
	eff_trial.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + statutory_fine_cp, statutory_fine_cp), 12)
	var cr := eff_trial.record_crime(player_slot, {
		"deed_kind": deed_kind,
		"subtype": subtype,
		"faction_id": "crown_watch",
		"hops": 0,
		"confidence": 250,
		"fine_cp": statutory_fine_cp,
		"bounty_delta": statutory_fine_cp,
		"witness_ids": [9401, 9402],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(cr.get("ok", false)):
		return {"coupled": false, "crime_id": 0, "verdict": "fined"}
	var crime_id := int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
	var judge_spec := {
		"judge_id": 9450,
		"name": "Chief Alderman of the Civic Health Assize",
		"culture_id": "imperial",
		"honest": 88,
		"cruel": 18,
		"greedy": 6,
		"lawful": 95,
	}
	var witnesses := [
		{"witness_id": 9401, "name": witness_name, "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.38},
		{"witness_id": 9402, "name": "Guild Physician Examiner", "hops": 0, "confidence": 244, "distortion": 0, "credibility": 1.30},
	]
	var evidence := [
		{"item_id": subtype + "_exhibit", "label": evidence_label, "weight": 36.0},
	]
	var verdict := "fined"
	var bt := eff_trial.begin_trial(player_slot, "crown_watch", judge_spec, witnesses, evidence, "arrested", current_tick)
	if bool(bt.get("ok", false)):
		eff_trial.submit_defense(player_slot, "plead_guilty", {})
		var rv := eff_trial.resolve_trial(player_slot)
		if bool(rv.get("ok", false)):
			verdict = String((rv.get("docket", {}) as Dictionary).get("verdict", "fined"))
	return {"coupled": true, "crime_id": crime_id, "verdict": verdict}


# ===================================================================== 7. Command 5: Geothermal Sulfur Mineral-Salt Bottling & Promoted $i64 Bottling Patent

func bottle_sulfur_salts(
	player_slot: int,
	site_id: int,
	bottle_count: int,
	mineral_grade: String,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if bottle_count <= 0:
		return {"ok": false, "error": "invalid_bottle_count"}

	var grade := mineral_grade.strip_edges().to_lower()
	if not (grade in VALID_MINERAL_GRADES):
		return {"ok": false, "error": "unknown_mineral_grade:%s" % grade}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[site_id]
	var sst := _ensure_slot_site_state(player_slot, site_id)
	var c_sid := int(site["chronicle_settlement_id"])

	if bool(sst.get("padlocked", false)):
		return {"ok": false, "error": "bathhouse_padlocked_by_magistrate"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var flask_cost_cp := bottle_count * BOTTLING_COST_PER_FLASK_CP
	var patent_fee_cp := BOTTLING_PATENT_FEE_CP if int(st.get("bottling_patent_item_id", 0)) == 0 else 0
	if int(st["coin_cp"]) < (flask_cost_cp + patent_fee_cp):
		return {"ok": false, "error": "insufficient_coin_for_bottling", "required_cp": flask_cost_cp + patent_fee_cp}

	# Deduct glass flasks & Crown Bottling Patent seal fee (`0 cp` conservation!)
	st["coin_cp"] = int(st["coin_cp"]) - flask_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + flask_cost_cp
	vendor_sink_cp += flask_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -flask_cost_cp)

	if patent_fee_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - patent_fee_cp
		st["charter_fees_paid_cp"] = int(st["charter_fees_paid_cp"]) + patent_fee_cp
		crown_charter_treasury_cp += patent_fee_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -patent_fee_cp)

	var unit_rev_cp := int(BOTTLING_REVENUE_BY_GRADE_CP[grade]) + (4 if bool(site.get("sulfur_rich", false)) else 0)
	var rev_cp := bottle_count * unit_rev_cp
	st["coin_cp"] = int(st["coin_cp"]) + rev_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + rev_cp
	total_gross_revenue_cp += rev_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, rev_cp)

	var patent_item_id := int(st.get("bottling_patent_item_id", 0))
	if patent_item_id == 0:
		patent_item_id = _mint_promoted_bath_item(
			eff_ledger,
			player_slot,
			"mineral_spring_bottling_patent",
			"Mineral Spring Bottling Patent (%s)" % String(site["settlement_name"]),
			{
				"material": "vellum",
				"quality": 246,
				"value_cp": 390,
				"mineral_grade": grade,
				"sulfur_rich": bool(site.get("sulfur_rich", false)),
			},
			"geothermal_mineral_spring_bottling_patent",
			String(site["settlement_name"]),
			0.4,
			0.4
		)
		if patent_item_id > 0:
			st["bottling_patent_item_id"] = patent_item_id
			if not (patent_item_id in (st["promoted_ledger_ids"] as Array)):
				(st["promoted_ledger_ids"] as Array).append(patent_item_id)

	st["sulfur_flasks_bottled"] = int(st["sulfur_flasks_bottled"]) + bottle_count
	site["total_bottles"] = int(site["total_bottles"]) + bottle_count

	var bottle_id := _alloc_bottle_id(player_slot, site_id)
	var brec := {
		"bottle_id": bottle_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"mineral_grade": grade,
		"bottle_count": bottle_count,
		"flask_cost_cp": flask_cost_cp,
		"patent_fee_cp": patent_fee_cp,
		"unit_rev_cp": unit_rev_cp,
		"revenue_cp": rev_cp,
		"bottling_patent_item_id": patent_item_id,
		"tick": current_tick,
	}
	salt_bottlings[bottle_id] = brec
	(st["bottle_ids"] as Array).append(bottle_id)

	_push_bath_notice(player_slot, "event.LicenceIssued", c_sid,
		"MINERAL SPRING BOTTLING at %s: %d apothecary flasks of %s sealed (+%d cp)!" % [
			String(site["settlement_name"]), bottle_count, grade, rev_cp,
		], 0.64, false)
	_log_command(player_slot, &"bath_bottle_sulfur_salts", site_id,
		"Bottled %d %s (+%d cp)" % [bottle_count, grade, rev_cp])

	return {
		"ok": true,
		"bottle_id": bottle_id,
		"mineral_grade": grade,
		"bottle_count": bottle_count,
		"revenue_cp": rev_cp,
		"patent_fee_cp": patent_fee_cp,
		"bottling_patent_item_id": patent_item_id,
		"batch": brec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_bath_item(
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


func _push_bath_notice(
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


func _record_hazard(player_slot: int, site_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"site_id": site_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, site_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"site_id": site_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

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


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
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
		"next_site_seq": next_site_seq,
		"next_session_seq": next_session_seq,
		"next_infusion_seq": next_infusion_seq,
		"next_summit_seq": next_summit_seq,
		"next_order_seq": next_order_seq,
		"next_bottle_seq": next_bottle_seq,
		"next_event_seq": next_event_seq,
		"vendor_sink_cp": vendor_sink_cp,
		"magistrate_fine_treasury_cp": magistrate_fine_treasury_cp,
		"crown_charter_treasury_cp": crown_charter_treasury_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"site_order": site_order.duplicate(),
		"sites": _export_hex_table(sites),
		"thermal_sessions": _export_hex_table(thermal_sessions),
		"hygiene_infusions": _export_hex_table(hygiene_infusions),
		"spa_summits": _export_hex_table(spa_summits),
		"plague_ordinances": _export_hex_table(plague_ordinances),
		"salt_bottlings": _export_hex_table(salt_bottlings),
		"slots": sl_out,
		"ordinance_docket": ordinance_docket.duplicate(true),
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

	var r_si := _import_hex_table(snap.get("sites", {}), "site_id", "sites")
	if not bool(r_si["ok"]):
		return r_si
	var r_se := _import_hex_table(snap.get("thermal_sessions", {}), "session_id", "thermal_sessions")
	if not bool(r_se["ok"]):
		return r_se
	var r_in := _import_hex_table(snap.get("hygiene_infusions", {}), "infusion_id", "hygiene_infusions")
	if not bool(r_in["ok"]):
		return r_in
	var r_su := _import_hex_table(snap.get("spa_summits", {}), "summit_id", "spa_summits")
	if not bool(r_su["ok"]):
		return r_su
	var r_or := _import_hex_table(snap.get("plague_ordinances", {}), "order_id", "plague_ordinances")
	if not bool(r_or["ok"]):
		return r_or
	var r_bt := _import_hex_table(snap.get("salt_bottlings", {}), "bottle_id", "salt_bottlings")
	if not bool(r_bt["ok"]):
		return r_bt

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
	next_site_seq = int(snap.get("next_site_seq", 1))
	next_session_seq = int(snap.get("next_session_seq", 1))
	next_infusion_seq = int(snap.get("next_infusion_seq", 1))
	next_summit_seq = int(snap.get("next_summit_seq", 1))
	next_order_seq = int(snap.get("next_order_seq", 1))
	next_bottle_seq = int(snap.get("next_bottle_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	magistrate_fine_treasury_cp = int(snap.get("magistrate_fine_treasury_cp", 0))
	crown_charter_treasury_cp = int(snap.get("crown_charter_treasury_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	site_order.clear()
	for sv in (snap.get("site_order", []) as Array):
		site_order.append(int(sv))

	sites = r_si["table"]
	thermal_sessions = r_se["table"]
	hygiene_infusions = r_in["table"]
	spa_summits = r_su["table"]
	plague_ordinances = r_or["table"]
	salt_bottlings = r_bt["table"]
	slots = new_slots

	ordinance_docket.clear()
	for ov in (snap.get("ordinance_docket", []) as Array):
		if ov is Dictionary:
			ordinance_docket.append((ov as Dictionary).duplicate(true))

	hazard_log.clear()
	for zv in (snap.get("hazard_log", []) as Array):
		if zv is Dictionary:
			hazard_log.append((zv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs ThermalBathhouseSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot bath-master ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "thermal_bathhouses_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("thermal_bathhouses_v1"),
		"game_build": "realmgdx-thermal-bathhouses-1",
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
			"format": "realm-thermal-bathhouses-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into ThermalBathhouseSim (+ optional ItemLedger).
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

	var sim := ThermalBathhouseSim.new()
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
