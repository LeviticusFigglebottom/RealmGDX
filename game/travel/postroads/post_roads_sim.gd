class_name PostRoadsSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Royal Post Roads, Waystation Coaching Inns,
## Courier Relay Networks, Fire-Beacon Signal Chains, Stone Toll Bridges & Wax-Sealed
## `$i64` Royal Dispatches (`game/travel/postroads/`) for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Post-Road Network & Physical Information Lag:
##       * Anchors real Chronicle settlements, realms & inter-town road corridors.
##       * Royal decrees, war alarms & price-shock bulletins physically propagate town-to-town
##         via Relay Couriers (frontier towns remain `unaware` until the rider arrives -> `informed`!)
##         or near-instant line-of-sight Fire-Beacon Chains (`1 hr` war-alarm relay!).
##       * Waystation Coaching Inns coupled to live `StablesFalconrySim` remount steeds (`speed_bp`,
##         `stamina_bp`, `shod_quality_bp`, `lame`) cut `info_lag_hours` in half vs riding a blown
##         horse (`mount_exhausted` breakdown!).
##   - Bridge Engineering (`timber_ford` -> `stone_toll_bridge`), Flood Washout & Ambush Security:
##       * Spring snowmelt & cloudburst floods from live `WeatherClimateSim` wash out cheap
##         `timber_ford` crossings (`bridge_washed_out`), blocking corridors & spiking local prices
##         in live `CaravanRouteSim` (+28% scarcity spike!), whereas `stone_toll_bridge` survives
##         100-year floods completely intact & `cable_ferry` provides emergency crossing capacity.
##       * `stone_toll_bridge` (-25%) + `beacon_tower` (-20%) cut corridor bandit ambush hazard by
##         exact `-45%` in live `RoadEncounterDirector` & `CaravanRouteSim`.
##       * Chartered Bridge Tolls collect legal Crown & Charter-holder revenue with `0 cp` drift;
##         gouging above `LEGAL_TOLL_CAP_CP` sparks `toll_extortion_writ` fine + `TrialSim` crime!
##   - Promoted `$i64` `ItemLedger` Wax-Sealed Royal Dispatches & Mail Robbery / Seal Forgery:
##       * Intact express delivery earns Crown Postage + speed bonus (`NoticeFeed` Royal Mail Gazette).
##       * Highwaymen/spies can waylay a post-rider (`waylay_rob`) or steam-open & forge the wax seal
##         (`steam_forge_seal` -> `seal_tampered_forged`): skilled forgery plants `bogus_troop_movement`
##         disinformation (coupled to `IntrigueNetworkSim`), whereas failed Chancellor seal inspection
##         triggers `forged_seal_detected` -> `TrialSim` High-Treason Bounty + hue-and-cry!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`slot 0` vs `slot 1`), exact `0 cp`
##     copper accounting conservation, and lossless `$i64` `export_state_dict()` / `import_state_dict()`
##     + canonical `SaveGame` Format-3 `.rlmsav` binary round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-post-roads/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const VOXELS_PER_METER := 16
const MAX_SLOT := 254

## High-bit positive 64-bit ID domain tags (> 2^53 - 1 -> exercises lossless `$i64` JSON encoding!).
const STATION_ID_TAG   := 0x51 << 56
const DISPATCH_ID_TAG  := 0x52 << 56
const DECREE_ID_TAG    := 0x53 << 56
const TOLL_TX_TAG      := 0x54 << 56
const INTERCEPT_ID_TAG := 0x55 << 56

## Pure fixed-point gameplay & economic constants (cp copper pence, bp basis points)
const INITIAL_CROWN_TREASURY_CP := 25000

const COST_COACHING_WAYSTATION_CP := 420
const COST_WAYSTATION_UPGRADE_CP  := 320
const COST_STONE_TOLL_BRIDGE_CP   := 780
const COST_REPAIR_TIMBER_FORD_CP  := 140
const COST_CABLE_FERRY_CP         := 260
const COST_BEACON_TOWER_CP        := 340

const LEGAL_TOLL_CAP_CP           := 25
const DEFAULT_STONE_BRIDGE_TOLL_CP := 15
const DEFAULT_FERRY_TOLL_CP       := 12
const CROWN_TOLL_TITHE_BP         := 2000   # 20% Crown charter share, 80% charter-holder share
const EXTORTION_FINE_CP           := 240

const BASE_POSTAGE_CP             := 65
const EXPRESS_BONUS_CP            := 55
const ROB_MAIL_POUCH_LOOT_CP      := 75
const MAIL_ROBBERY_BOUNTY_CP      := 280
const HIGH_TREASON_BOUNTY_CP      := 650

const STONE_BRIDGE_HAZARD_CUT_BP  := 2500   # -25% relative ambush hazard
const BEACON_TOWER_HAZARD_CUT_BP  := 2000   # -20% relative ambush hazard (combined -45%!)
const CHANCELLOR_BASE_SCRUTINY_BP := 6800   # Seal forgery inspection threshold
const WAYSTATION_SCRUTINY_BONUS_BP := 900   # Extra scrutiny on chartered royal relay corridors
const FLOOD_WASHOUT_PRICE_SPIKE_BP := 2800  # +28% scarcity spike in CaravanRouteSim on bridge washout

const ROAD_CONDITION_MAX_BP         := 10000
const ROAD_CONDITION_DEFAULT_BP     := 7500
const BASE_UNUSED_ROAD_DECAY_BP_DAY := 180
const ROAD_TRAFFIC_UPGRADE_THRESHOLD := 8

const SEASONS: Array[String] = ["Spring", "Summer", "Autumn", "Winter"]

const VALID_STRUCTURES: Array[String] = [
	"coaching_waystation",
	"stone_toll_bridge",
	"repair_timber_ford",
	"cable_ferry",
	"beacon_tower",
]

const VALID_DISPATCH_KINDS: Array[String] = [
	"royal_decree",
	"war_alarm",
	"price_shock_bulletin",
	"tax_writ",
	"diplomatic_pouch",
]

const VALID_INTERCEPT_ACTIONS: Array[String] = [
	"waylay_rob",
	"steam_forge_seal",
]

const POSTROAD_COMMANDS := [
	[&"post_build_infrastructure", CommandOps.Route.SIM, ["corridor_key", "structure_kind"],         {"corridor_key": TYPE_STRING, "structure_kind": TYPE_STRING}],
	[&"post_set_bridge_toll",      CommandOps.Route.SIM, ["corridor_key", "toll_cp"],                {"corridor_key": TYPE_STRING, "toll_cp": TYPE_INT}],
	[&"post_dispatch_courier",     CommandOps.Route.SIM, ["origin_id", "dest_id", "dispatch_kind"],  {"origin_id": TYPE_INT, "dest_id": TYPE_INT, "dispatch_kind": TYPE_STRING}],
	[&"post_intercept_mail",       CommandOps.Route.SIM, ["dispatch_id", "action"],                  {"dispatch_id": TYPE_INT, "action": TYPE_STRING}],
	[&"post_inspect_dispatch",     CommandOps.Route.SIM, ["dispatch_id"],                            {"dispatch_id": TYPE_INT}],
]

const FALLBACK_TOWNS := [
	{"id": 4101, "name": "Crownhaven",     "owner": 101, "population": 2200, "x_m": 0,    "z_m": 0,    "tier": 3, "is_capital": true},
	{"id": 4102, "name": "Bridgeford",     "owner": 101, "population": 1350, "x_m": 2800, "z_m": 400,  "tier": 2, "is_capital": false},
	{"id": 4103, "name": "Ashwick Relay",  "owner": 102, "population": 1120, "x_m": 5600, "z_m": -300, "tier": 2, "is_capital": false},
	{"id": 4104, "name": "Northwatch Keep","owner": 102, "population": 890,  "x_m": 8200, "z_m": 500,  "tier": 1, "is_capital": false},
	{"id": 4105, "name": "Millbrook Ferry","owner": 103, "population": 760,  "x_m": 3100, "z_m": 3200, "tier": 1, "is_capital": false},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 9191919191919191
var current_tick: int = 1440 * 18
var current_hour: int = 432
var current_day: int = 18
var current_year: int = 104
var current_season: String = "Spring"

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var capital_town_id: int = 4101

var knob_economy_road_decay: float = 1.0      # Mirrors `economy.road_decay` [0.0, 3.0]
var knob_systems_dynamic_roads: bool = true   # Mirrors `systems.dynamic_roads` (bool)

var next_station_seq: int = 1
var next_dispatch_seq: int = 1
var next_decree_seq: int = 1
var next_toll_tx_seq: int = 1
var next_intercept_seq: int = 1
var _notice_seq: int = 1

var realms: Dictionary = {}             # int realm_id -> Dictionary
var towns: Dictionary = {}              # int town_id -> Dictionary
var corridors: Dictionary = {}          # String corridor_key -> Dictionary
var adjacency: Dictionary = {}          # int town_id -> Array[String corridor_key]
var slots: Dictionary = {}              # int slot_id (0..254) -> Dictionary
var decrees: Dictionary = {}            # int decree_id ($i64) -> Dictionary
var dispatches: Dictionary = {}         # int dispatch_id ($i64) -> Dictionary

var flood_log: Array[Dictionary] = []
var toll_log: Array[Dictionary] = []
var intercept_log: Array[Dictionary] = []
var inspection_log: Array[Dictionary] = []
var delivery_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Zero-drift copper conservation accounting ledgers
var initial_crown_treasury_cp: int = INITIAL_CROWN_TREASURY_CP
var crown_treasury_cp: int = INITIAL_CROWN_TREASURY_CP
var total_slot_initial_coin_cp: int = 0
var external_traffic_tolls_in_cp: int = 0
var construction_sunk_cp: int = 0
var repair_sunk_cp: int = 0
var ferry_service_sunk_cp: int = 0
var total_tolls_owner_cp: int = 0
var total_tolls_crown_cp: int = 0
var total_postage_paid_cp: int = 0
var total_fines_collected_cp: int = 0
var total_robbed_coin_cp: int = 0

# Live optional cross-system references (attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var stables_sim: StablesFalconrySim = null
var weather_sim: WeatherClimateSim = null
var caravan_sim: CaravanRouteSim = null
var encounter_dir: RoadEncounterDirector = null
var trial_sim: TrialSim = null
var underworld_sim: UnderworldHeistSim = null
var intrigue_sim: IntrigueNetworkSim = null


func _init(p_world_seed: int = 9191919191919191, p_start_tick: int = 1440 * 18, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_hour = current_tick / TICKS_PER_HOUR
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	_sync_season_from_day()
	ensure_commands_registered()
	_seed_fallback_network()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in POSTROAD_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func corridor_key_for(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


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


func _alloc_id64(tag: int, slot_id: int, seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, (slot_id + 1) * 211 + seq * 53, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


@warning_ignore("integer_division")
func _sync_season_from_day() -> void:
	var doy := posmod(current_day - 1, DAYS_PER_YEAR)
	var sidx := clampi(doy / DAYS_PER_SEASON, 0, 3)
	current_season = SEASONS[sidx]


func _seed_fallback_network() -> void:
	realms.clear()
	towns.clear()
	corridors.clear()
	adjacency.clear()
	next_station_seq = 1

	realms[101] = {"id": 101, "name": "Crown of Valenmere", "alive": true, "culture_id": "imperial"}
	realms[102] = {"id": 102, "name": "March of Ashwick", "alive": true, "culture_id": "imperial"}
	realms[103] = {"id": 103, "name": "Shire of Millbrook", "alive": true, "culture_id": "hearthfolk"}

	for i in FALLBACK_TOWNS.size():
		var td: Dictionary = FALLBACK_TOWNS[i]
		var tid := int(td["id"])
		towns[tid] = _make_town_record(
			tid, String(td["name"]), int(td["owner"]), int(td["population"]),
			int(td["x_m"]), int(td["z_m"]), int(td["tier"]), bool(td["is_capital"])
		)
		adjacency[tid] = []
	capital_town_id = 4101
	_add_corridor(4101, 4102, false, true)
	_add_corridor(4102, 4103, false, true)
	_add_corridor(4103, 4104, false, false)
	_add_corridor(4102, 4105, false, true)


func _make_town_record(
	tid: int,
	tname: String,
	owner_realm: int,
	population: int,
	x_m: int,
	z_m: int,
	tier: int,
	is_capital: bool
) -> Dictionary:
	var arms := HeraldryGenerator.generate_arms(world_seed, tid * 37 + 19, "imperial", {
		"entity_kind": "royal_post_town",
		"entity_name": "Royal Post of %s" % tname,
		"banner_shape": "swallowtail",
		"division": "per_pale" if is_capital else "chevron",
		"field_primary": "gules" if is_capital else "azure",
		"field_secondary": "azure" if is_capital else "or",
		"charge": "crown" if is_capital else "tower",
		"charge_tincture": "or" if is_capital else "argent",
	})
	return {
		"town_id": tid,
		"name": tname,
		"owner_realm": owner_realm,
		"population": population,
		"x_m": x_m,
		"z_m": z_m,
		"tier": tier,
		"is_capital": is_capital,
		"arms": arms,
		"known_decree_ids": [],       # Array[int] ($i64 decrees town is aware of!)
		"awareness_by_decree": {},    # str(decree_id) -> {"status": "informed", "hour": int, "method": String}
		"disinformation_events": [],  # Array[Dictionary] (bogus_troop_movement / forged orders received!)
		"local_price_shock_bp": 0,    # price shock caused by nearby bridge washouts
	}


func _town_distance_km(a: int, b: int) -> int:
	var ta: Dictionary = towns[a]
	var tb: Dictionary = towns[b]
	var dx := int(ta["x_m"]) - int(tb["x_m"])
	var dz := int(ta["z_m"]) - int(tb["z_m"])
	var dist_m := maxi(2400, _isqrt(dx * dx + dz * dz))
	# Convert meters to realistic regional medieval post-stage km (24..72 km per stage)
	@warning_ignore("integer_division")
	return clampi(24 + (dist_m % 49), 24, 72)


func _add_corridor(a: int, b: int, from_chronicle: bool, force_river: Variant = null) -> String:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	var ck := corridor_key_for(lo, hi)
	if corridors.has(ck):
		return ck
	var ta: Dictionary = towns[lo]
	var tb: Dictionary = towns[hi]
	var seq := next_station_seq
	next_station_seq += 1
	var station_id := _alloc_id64(STATION_ID_TAG, 0, seq)
	var eh := RealmRng.hash_string(ck)
	var dist_km := _town_distance_km(lo, hi)
	var has_river: bool = bool(force_river) if (force_river is bool) else (
		corridors.size() < 2 or RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_RIVERS, 2, 0, 0, 99) < 70
	)
	var base_hazard_bp := RealmRng.draw_int_range(world_seed, eh, RealmRng.STREAM_WG_ROADS, 5, 0, 3200, 6200)
	var arms := HeraldryGenerator.generate_arms(world_seed, eh ^ seq * 71, "imperial", {
		"entity_kind": "post_corridor",
		"entity_name": "%s — %s Post Road" % [String(ta["name"]), String(tb["name"])],
		"banner_shape": "swallowtail",
		"division": "per_pale",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
	})
	corridors[ck] = {
		"corridor_key": ck,
		"station_id": station_id,
		"from_id": lo,
		"to_id": hi,
		"from_name": String(ta["name"]),
		"to_name": String(tb["name"]),
		"road_name": "%s — %s Post Road" % [String(ta["name"]), String(tb["name"])],
		"from_chronicle": from_chronicle,
		"distance_km": dist_km,
		"has_river_crossing": has_river,
		"bridge_kind": "timber_ford" if has_river else "dry_causeway",
		"bridge_state": "intact",          # "intact" | "bridge_washed_out"
		"bridge_owner_slot": -1,
		"toll_cp": 0,
		"tolls_collected_cp": 0,
		"crossings_count": 0,
		"washout_count": 0,
		"floods_survived": 0,
		"has_cable_ferry": false,
		"ferry_owner_slot": -1,
		"waystation_level": 0,             # 0 = none, 1 = Coaching Inn, 2 = Royal Express Relay Stables
		"waystation_owner_slot": -1,
		"remount_companion_ids": [],       # Array[int] ($i64 StablesFalconrySim equine IDs!)
		"remount_speed_bp": 6000,
		"remount_stamina_bp": 6000,
		"has_beacon_tower": false,
		"beacon_owner_slot": -1,
		"beacon_lit_count": 0,
		"base_ambush_hazard_bp": base_hazard_bp,
		"effective_ambush_hazard_bp": base_hazard_bp,
		"hazard_reduction_bp": 0,
		"road_condition_bp": ROAD_CONDITION_DEFAULT_BP,
		"road_grade": road_grade_for_condition(ROAD_CONDITION_DEFAULT_BP),
		"recent_traffic_count": 0,
		"diorama_id": "coaching_inn_relay_stables" if not has_river else "fortified_stone_toll_bridge",
		"arms": arms,
	}
	(adjacency[lo] as Array).append(ck)
	(adjacency[hi] as Array).append(ck)
	(adjacency[lo] as Array).sort()
	(adjacency[hi] as Array).sort()
	return ck


static func road_grade_for_condition(cond_bp: int) -> String:
	if cond_bp >= 8500:
		return "cobble_highway"
	if cond_bp >= 5000:
		return "packed_road"
	if cond_bp >= 2500:
		return "dirt_track"
	return "overgrown_track"


func apply_knobs(knobs: Dictionary) -> Dictionary:
	var next_decay := knob_economy_road_decay
	var next_dyn := knob_systems_dynamic_roads
	if knobs.has("economy.road_decay"):
		var rv: Variant = knobs["economy.road_decay"]
		if (rv is bool) or not (rv is float or rv is int) or not is_finite(float(rv)):
			return {"ok": false, "error": "invalid_economy_road_decay"}
		next_decay = clampf(float(rv), 0.0, 3.0)
	if knobs.has("systems.dynamic_roads"):
		var dv: Variant = knobs["systems.dynamic_roads"]
		if not (dv is bool):
			return {"ok": false, "error": "invalid_systems_dynamic_roads"}
		next_dyn = bool(dv)
	knob_economy_road_decay = next_decay
	knob_systems_dynamic_roads = next_dyn
	return {
		"ok": true,
		"economy_road_decay": knob_economy_road_decay,
		"systems_dynamic_roads": knob_systems_dynamic_roads,
	}


func record_corridor_traffic(corridor_key: String, traffic_units: int = 1) -> Dictionary:
	if not corridors.has(corridor_key):
		return {"ok": false, "error": "unknown_corridor"}
	if traffic_units <= 0:
		return {"ok": false, "error": "invalid_traffic_units"}
	var c: Dictionary = corridors[corridor_key]
	c["recent_traffic_count"] = int(c.get("recent_traffic_count", 0)) + traffic_units
	return {
		"ok": true,
		"corridor_key": corridor_key,
		"recent_traffic_count": int(c["recent_traffic_count"]),
	}


func _step_road_conditions_days(days: int) -> Dictionary:
	if days <= 0 or not knob_systems_dynamic_roads:
		return {
			"dynamic_roads_enabled": knob_systems_dynamic_roads,
			"days": maxi(0, days),
			"decayed_corridors": 0,
			"upgraded_corridors": [],
			"downgraded_corridors": [],
		}
	var decay_scale_bp := clampi(int(round(knob_economy_road_decay * float(BPS_SCALE))), 0, 30000)
	var decayed := 0
	var upgraded: Array[String] = []
	var downgraded: Array[String] = []

	for ck: String in _sorted_str_keys(corridors):
		var c: Dictionary = corridors[ck]
		var prev_cond := int(c.get("road_condition_bp", ROAD_CONDITION_DEFAULT_BP))
		var prev_grade := String(c.get("road_grade", road_grade_for_condition(prev_cond)))
		var traffic := int(c.get("recent_traffic_count", 0))
		var has_ws := int(c.get("waystation_level", 0)) > 0
		var has_stone := String(c.get("bridge_kind", "")) == "stone_toll_bridge" and String(c.get("bridge_state", "")) == "intact"
		var next_cond := prev_cond

		if traffic >= ROAD_TRAFFIC_UPGRADE_THRESHOLD:
			var daily_gain := mini(450, 90 + traffic * 12) + (60 if has_ws else 0) + (40 if has_stone else 0)
			next_cond = mini(ROAD_CONDITION_MAX_BP, prev_cond + daily_gain * days)
		else:
			var base_wear := 120 if has_ws else BASE_UNUSED_ROAD_DECAY_BP_DAY
			base_wear = maxi(20, base_wear - traffic * 15)
			@warning_ignore("integer_division")
			var daily_wear := (base_wear * decay_scale_bp) / BPS_SCALE
			if daily_wear > 0:
				next_cond = maxi(0, prev_cond - daily_wear * days)
				if next_cond < prev_cond:
					decayed += 1

		c["recent_traffic_count"] = 0
		c["road_condition_bp"] = next_cond
		var next_grade := road_grade_for_condition(next_cond)
		c["road_grade"] = next_grade
		if next_grade != prev_grade:
			if next_cond > prev_cond:
				upgraded.append(ck)
			else:
				downgraded.append(ck)

	return {
		"dynamic_roads_enabled": true,
		"days": days,
		"decayed_corridors": decayed,
		"upgraded_corridors": upgraded,
		"downgraded_corridors": downgraded,
	}


# ==============================================================================
# Live Cross-System Subsystem Bridges
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_stables_sim: StablesFalconrySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_caravan_sim: CaravanRouteSim = null,
	p_encounter_dir: RoadEncounterDirector = null,
	p_trial_sim: TrialSim = null,
	p_underworld_sim: UnderworldHeistSim = null,
	p_intrigue_sim: IntrigueNetworkSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_stables_sim != null:
		stables_sim = p_stables_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_caravan_sim != null:
		caravan_sim = p_caravan_sim
	if p_encounter_dir != null:
		encounter_dir = p_encounter_dir
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_underworld_sim != null:
		underworld_sim = p_underworld_sim
	if p_intrigue_sim != null:
		intrigue_sim = p_intrigue_sim


## Anchors live C++ `Chronicle` settlements, realms & inter-town post-road corridors!
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_hour = current_tick / TICKS_PER_HOUR
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		_sync_season_from_day()
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	realms.clear()
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
						"capital": int(rd.get("capital", 0)),
					}

	var srows: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			srows.append((sv as Dictionary).duplicate(true))
	srows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"])
	)

	towns.clear()
	corridors.clear()
	adjacency.clear()
	next_station_seq = 1

	var raw_roads: Dictionary = {}
	var best_cap_id := int(srows[0]["id"])
	var best_cap_pop := -1
	var max_towns := mini(8, srows.size())
	for i in range(max_towns):
		var sd: Dictionary = srows[i]
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "PostTown_%d" % sid))
		var pop := maxi(250, int(sd.get("pop", sd.get("population", 900))))
		var owner := int(sd.get("owner", 1))
		var tier := clampi(int(sd.get("tier", 1)), 1, 4)
		@warning_ignore("integer_division")
		var xm := int(sd.get("x", i * 32000)) / VOXELS_PER_METER
		@warning_ignore("integer_division")
		var zm := int(sd.get("z", (i % 3) * 18000)) / VOXELS_PER_METER
		if pop > best_cap_pop:
			best_cap_pop = pop
			best_cap_id = sid
		towns[sid] = _make_town_record(sid, sname, owner, pop, xm, zm, tier, false)
		adjacency[sid] = []

		var rlist: Array[int] = []
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).get("roads") is Array:
				for rv in ((desc_v as Dictionary)["roads"] as Array):
					if rv is Dictionary:
						var tid := int((rv as Dictionary).get("to", 0))
						if tid != 0 and tid != sid:
							rlist.append(tid)
		raw_roads[sid] = rlist

	capital_town_id = best_cap_id
	if towns.has(capital_town_id):
		(towns[capital_town_id] as Dictionary)["is_capital"] = true

	var tids := _sorted_int_keys(towns)
	for tid: int in tids:
		for nb_v in (raw_roads.get(tid, []) as Array):
			var nb := int(nb_v)
			if towns.has(nb) and nb != tid:
				_add_corridor(tid, nb, true)

	# Guarantee single connected Royal Post-Road spine across all anchored Chronicle towns!
	var visited := {}
	if not tids.is_empty():
		var stack: Array[int] = [tids[0]]
		visited[tids[0]] = true
		while true:
			while not stack.is_empty():
				var u: int = stack.pop_back()
				for ck: String in adjacency[u]:
					var c: Dictionary = corridors[ck]
					var nb := int(c["to_id"]) if int(c["from_id"]) == u else int(c["from_id"])
					if not visited.has(nb):
						visited[nb] = true
						stack.append(nb)
			if visited.size() >= tids.size():
				break
			var best_u := -1
			var best_v := -1
			var best_d := 1 << 60
			for u: int in _sorted_int_keys(visited):
				for v: int in tids:
					if visited.has(v):
						continue
					var d := _town_distance_km(u, v)
					if d < best_d:
						best_d = d
						best_u = u
						best_v = v
			if best_u != -1 and best_v != -1:
				_add_corridor(best_u, best_v, false, true)
				visited[best_v] = true
				stack.append(best_v)
			else:
				break

	# Ensure at least 2 corridors carry river crossings for bridge engineering & flood washout gameplay!
	var river_cnt := 0
	var ckeys := _sorted_str_keys(corridors)
	for ck: String in ckeys:
		if bool((corridors[ck] as Dictionary)["has_river_crossing"]):
			river_cnt += 1
	for ck: String in ckeys:
		if river_cnt >= 2:
			break
		var c: Dictionary = corridors[ck]
		if not bool(c["has_river_crossing"]):
			c["has_river_crossing"] = true
			c["bridge_kind"] = "timber_ford"
			c["diorama_id"] = "fortified_stone_toll_bridge"
			river_cnt += 1

	return {
		"ok": true,
		"chronicle_bound": true,
		"town_count": towns.size(),
		"corridor_count": corridors.size(),
		"river_corridors": river_cnt,
		"capital_town_id": capital_town_id,
		"realm_count": realms.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String,
	role_title: String = "Royal Postmaster",
	culture_id: String = "imperial",
	start_coin_cp: int = 4000,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean == "":
		clean = "Postmaster_%d" % slot_id
	var pid := person_id if person_id != 0 else (92000 + slot_id)
	var arms := HeraldryGenerator.generate_arms(world_seed, pid * 31 + slot_id * 17 + 11, culture_id, {
		"entity_kind": "royal_post_slot",
		"entity_name": clean,
		"banner_shape": "swallowtail",
	})
	var was_existing := slots.has(slot_id)
	if not was_existing:
		total_slot_initial_coin_cp += start_coin_cp
	else:
		total_slot_initial_coin_cp += start_coin_cp - int((slots[slot_id] as Dictionary)["coin_cp"])

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean,
		"role_title": role_title,
		"culture_id": culture_id,
		"coin_cp": start_coin_cp,
		"initial_coin_cp": start_coin_cp,
		"reputation": 20,
		"bounty_cp": 0,
		"wanted": false,
		"treason_convictions": 0,
		"extortion_writs": 0,
		"waystations_built": 0,
		"stone_bridges_built": 0,
		"beacons_built": 0,
		"ferries_built": 0,
		"tolls_earned_cp": 0,
		"postage_earned_cp": 0,
		"express_deliveries": 0,
		"dispatches_sent": 0,
		"dispatches_delivered": 0,
		"mail_robberies": 0,
		"forgeries_planted": 0,
		"forgeries_caught": 0,
		"robbed_loot_cp": 0,
		"fines_paid_cp": 0,
		"construction_spent_cp": 0,
		"repair_spent_cp": 0,
		"owned_corridors": [],
		"minted_dispatch_item_ids": [],
		"command_seq": 0,
		"arms": arms,
	}
	if notice_feed != null and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, start_coin_cp, 20)
	return {"ok": true, "slot_id": slot_id, "state": get_slot_state(slot_id)}


func has_slot(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func get_town(town_id: int) -> Dictionary:
	return (towns[town_id] as Dictionary).duplicate(true) if towns.has(town_id) else {}


func list_town_ids() -> Array[int]:
	return _sorted_int_keys(towns)


func get_corridor(corridor_key: String) -> Dictionary:
	return (corridors[corridor_key] as Dictionary).duplicate(true) if corridors.has(corridor_key) else {}


func list_corridor_keys() -> Array[String]:
	return _sorted_str_keys(corridors)


func get_dispatch(dispatch_id: int) -> Dictionary:
	return (dispatches[dispatch_id] as Dictionary).duplicate(true) if dispatches.has(dispatch_id) else {}


func get_decree(decree_id: int) -> Dictionary:
	return (decrees[decree_id] as Dictionary).duplicate(true) if decrees.has(decree_id) else {}


# ==============================================================================
# Authoritative Command Entry Point (5 Slot-Scoped CommandOps)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": "invalid_command_args:%s" % chk}

	var res: Dictionary
	match op:
		&"post_build_infrastructure":
			res = _cmd_build_infrastructure(slot_id, args)
		&"post_set_bridge_toll":
			res = _cmd_set_bridge_toll(slot_id, args)
		&"post_dispatch_courier":
			res = _cmd_dispatch_courier(slot_id, args)
		&"post_intercept_mail":
			res = _cmd_intercept_mail(slot_id, args)
		&"post_inspect_dispatch":
			res = _cmd_inspect_dispatch(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_postroad_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[slot_id]
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"slot_id": slot_id,
			"seq": int(sl["command_seq"]),
			"tick": current_tick,
			"op": String(op),
			"summary": String(res.get("event_code", String(op))),
		})
	return res


# ==============================================================================
# 1. Infrastructure Construction: Waystations, Stone Toll Bridges, Ferries & Beacons
# ==============================================================================

func _cmd_build_infrastructure(slot_id: int, args: Dictionary) -> Dictionary:
	var ck := String(args["corridor_key"]).strip_edges()
	var kind := String(args["structure_kind"]).strip_edges().to_lower()
	if not corridors.has(ck):
		return {"ok": false, "error": "unknown_corridor"}
	if not (kind in VALID_STRUCTURES):
		return {"ok": false, "error": "invalid_structure_kind:%s" % kind}

	var c: Dictionary = corridors[ck]
	var sl: Dictionary = slots[slot_id]
	var cost_cp := 0
	var is_repair := false
	var event_code := kind

	match kind:
		"coaching_waystation":
			var lvl := int(c["waystation_level"])
			if lvl >= 2:
				return {"ok": false, "error": "waystation_max_level"}
			if lvl > 0 and int(c["waystation_owner_slot"]) != slot_id:
				return {"ok": false, "error": "corridor_owned_by_other_slot"}
			cost_cp = COST_COACHING_WAYSTATION_CP if lvl == 0 else COST_WAYSTATION_UPGRADE_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["construction_spent_cp"] = int(sl["construction_spent_cp"]) + cost_cp
			construction_sunk_cp += cost_cp
			c["waystation_level"] = lvl + 1
			c["waystation_owner_slot"] = slot_id
			sl["waystations_built"] = int(sl["waystations_built"]) + 1
			# Bind optional live StablesFalconrySim remount companion if supplied (or auto-bind slot's best equine!)
			var remount_id := int(args.get("remount_companion_id", 0))
			_refresh_waystation_remounts(slot_id, c, remount_id)
			event_code = "coaching_waystation_built" if lvl == 0 else "coaching_waystation_upgraded"

		"stone_toll_bridge":
			if not bool(c["has_river_crossing"]):
				return {"ok": false, "error": "no_river_crossing_on_corridor"}
			if String(c["bridge_kind"]) == "stone_toll_bridge" and String(c["bridge_state"]) == "intact":
				return {"ok": false, "error": "stone_bridge_already_built"}
			cost_cp = COST_STONE_TOLL_BRIDGE_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["construction_spent_cp"] = int(sl["construction_spent_cp"]) + cost_cp
			construction_sunk_cp += cost_cp
			c["bridge_kind"] = "stone_toll_bridge"
			c["bridge_state"] = "intact"
			c["bridge_owner_slot"] = slot_id
			c["toll_cp"] = clampi(int(args.get("initial_toll_cp", DEFAULT_STONE_BRIDGE_TOLL_CP)), 0, LEGAL_TOLL_CAP_CP)
			c["diorama_id"] = "fortified_stone_toll_bridge"
			sl["stone_bridges_built"] = int(sl["stone_bridges_built"]) + 1
			sl["reputation"] = mini(100, int(sl["reputation"]) + 8)
			event_code = "stone_toll_bridge_chartered"

		"repair_timber_ford":
			if not bool(c["has_river_crossing"]):
				return {"ok": false, "error": "no_river_crossing_on_corridor"}
			if String(c["bridge_state"]) != "bridge_washed_out":
				return {"ok": false, "error": "bridge_not_washed_out"}
			cost_cp = COST_REPAIR_TIMBER_FORD_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["repair_spent_cp"] = int(sl["repair_spent_cp"]) + cost_cp
			repair_sunk_cp += cost_cp
			is_repair = true
			c["bridge_kind"] = "timber_ford"
			c["bridge_state"] = "intact"
			event_code = "timber_ford_repaired"

		"cable_ferry":
			if not bool(c["has_river_crossing"]):
				return {"ok": false, "error": "no_river_crossing_on_corridor"}
			if bool(c["has_cable_ferry"]):
				return {"ok": false, "error": "cable_ferry_already_built"}
			cost_cp = COST_CABLE_FERRY_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["construction_spent_cp"] = int(sl["construction_spent_cp"]) + cost_cp
			construction_sunk_cp += cost_cp
			c["has_cable_ferry"] = true
			c["ferry_owner_slot"] = slot_id
			sl["ferries_built"] = int(sl["ferries_built"]) + 1
			event_code = "cable_ferry_commissioned"

		"beacon_tower":
			if bool(c["has_beacon_tower"]):
				return {"ok": false, "error": "beacon_tower_already_built"}
			cost_cp = COST_BEACON_TOWER_CP
			if int(sl["coin_cp"]) < cost_cp:
				return {"ok": false, "error": "insufficient_coin", "needed_cp": cost_cp}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost_cp
			sl["construction_spent_cp"] = int(sl["construction_spent_cp"]) + cost_cp
			construction_sunk_cp += cost_cp
			c["has_beacon_tower"] = true
			c["beacon_owner_slot"] = slot_id
			sl["beacons_built"] = int(sl["beacons_built"]) + 1
			sl["reputation"] = mini(100, int(sl["reputation"]) + 5)
			event_code = "beacon_tower_erected"

	var owned: Array = sl["owned_corridors"]
	if not (ck in owned):
		owned.append(ck)
		owned.sort()

	_recompute_corridor_security_and_sync(ck)
	_emit_notice_deed(slot_id, "deed.Build" if not is_repair else "deed.Repair", int(c["from_id"]),
		"Royal Post Works: %s completed on %s (-%d cp; ambush hazard %d bp)." % [
			kind.replace("_", " ").capitalize(), String(c["road_name"]), cost_cp, int(c["effective_ambush_hazard_bp"])
		])

	return {
		"ok": true,
		"event_code": event_code,
		"corridor_key": ck,
		"structure_kind": kind,
		"cost_cp": cost_cp,
		"corridor": c.duplicate(true),
	}


## Binds live `StablesFalconrySim` equine remounts to a Coaching Waystation!
func assign_waystation_remount(slot_id: int, corridor_key: String, companion_id: int) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	if not corridors.has(corridor_key):
		return {"ok": false, "error": "unknown_corridor"}
	var c: Dictionary = corridors[corridor_key]
	if int(c["waystation_level"]) <= 0:
		return {"ok": false, "error": "no_waystation_on_corridor"}
	if int(c["waystation_owner_slot"]) != slot_id:
		return {"ok": false, "error": "waystation_owned_by_other_slot"}
	var ok_r := _refresh_waystation_remounts(slot_id, c, companion_id)
	if not ok_r:
		return {"ok": false, "error": "invalid_or_lame_remount_steed"}
	return {
		"ok": true,
		"corridor_key": corridor_key,
		"remount_speed_bp": int(c["remount_speed_bp"]),
		"remount_stamina_bp": int(c["remount_stamina_bp"]),
		"remount_companion_ids": (c["remount_companion_ids"] as Array).duplicate(),
	}


func _refresh_waystation_remounts(slot_id: int, c: Dictionary, explicit_companion_id: int = 0) -> bool:
	var best_speed := 6800 + int(c["waystation_level"]) * 650
	var best_stamina := 7000 + int(c["waystation_level"]) * 700
	var ids: Array = c["remount_companion_ids"]

	if stables_sim != null:
		var candidate: Dictionary = {}
		if explicit_companion_id != 0:
			var got := stables_sim.get_companion(explicit_companion_id)
			if got.is_empty() or String(got.get("category", "")) != "equine" or bool(got.get("lame", false)):
				return false
			if int(got.get("owner_slot", -1)) != slot_id:
				return false
			candidate = got
		else:
			# Pick the fastest healthy equine companion belonging to `slot_id` in StablesFalconrySim!
			var best_score := -1
			for comp: Dictionary in stables_sim.list_companions_for_slot(slot_id):
				if String(comp.get("category", "")) != "equine" or bool(comp.get("lame", false)):
					continue
				var tr: Dictionary = comp.get("traits", {})
				var sc := int(tr.get("speed_bp", 0)) + int(tr.get("stamina_bp", 0))
				if sc > best_score:
					best_score = sc
					candidate = comp
		if not candidate.is_empty():
			var cid := int(candidate["companion_id"])
			if not (cid in ids):
				ids.append(cid)
			var tr: Dictionary = candidate["traits"]
			var shod := int(candidate.get("shod_quality_bp", 6500))
			@warning_ignore("integer_division")
			var shod_bonus := maxi(0, (shod - 6000) / 8)
			best_speed = clampi(int(tr.get("speed_bp", 7000)) + shod_bonus + (int(c["waystation_level"]) - 1) * 350, 5000, BPS_SCALE)
			best_stamina = clampi(int(tr.get("stamina_bp", 7200)) + shod_bonus + (int(c["waystation_level"]) - 1) * 350, 5000, BPS_SCALE)
	elif explicit_companion_id != 0:
		return false

	c["remount_speed_bp"] = best_speed
	c["remount_stamina_bp"] = best_stamina
	return true


## Recomputes corridor bandit ambush hazard (-25% Stone Toll Bridge, -20% Beacon Tower = exact -45% combined!)
## and syncs live into attached `RoadEncounterDirector` and `CaravanRouteSim`!
func _recompute_corridor_security_and_sync(ck: String) -> void:
	var c: Dictionary = corridors[ck]
	var cut_bp := 0
	if String(c["bridge_kind"]) == "stone_toll_bridge" and String(c["bridge_state"]) == "intact":
		cut_bp += STONE_BRIDGE_HAZARD_CUT_BP
	if bool(c["has_beacon_tower"]):
		cut_bp += BEACON_TOWER_HAZARD_CUT_BP
	c["hazard_reduction_bp"] = cut_bp
	var base_h := int(c["base_ambush_hazard_bp"])
	@warning_ignore("integer_division")
	var eff_h := maxi(400, (base_h * (BPS_SCALE - cut_bp)) / BPS_SCALE)
	c["effective_ambush_hazard_bp"] = eff_h

	# Live bridge to RoadEncounterDirector: directly cut corridor danger_bp & boost patrol_bp!
	if encounter_dir != null and encounter_dir.corridors.has(ck):
		var ec: Dictionary = encounter_dir.corridors[ck]
		var orig_danger := int(ec.get("postroad_orig_danger_bp", int(ec["danger_bp"])))
		ec["postroad_orig_danger_bp"] = orig_danger
		@warning_ignore("integer_division")
		var new_danger := maxi(400, (orig_danger * (BPS_SCALE - cut_bp)) / BPS_SCALE)
		var orig_patrol := int(ec.get("postroad_orig_patrol_bp", int(ec["patrol_bp"])))
		ec["postroad_orig_patrol_bp"] = orig_patrol
		var new_patrol := mini(9800, orig_patrol + cut_bp / 2)
		encounter_dir.configure_corridor(ck, {"danger_bp": new_danger, "patrol_bp": new_patrol})

	# Live bridge to CaravanRouteSim: raise patrol_safety, mark chartered toll house & toll_cp!
	if caravan_sim != null and caravan_sim.road_edges.has(ck):
		var ce: Dictionary = caravan_sim.road_edges[ck]
		var orig_safe := int(ce.get("postroad_orig_safety", int(ce["patrol_safety"])))
		ce["postroad_orig_safety"] = orig_safe
		@warning_ignore("integer_division")
		var bonus_safe := (cut_bp * 45) / BPS_SCALE
		var has_stone := String(c["bridge_kind"]) == "stone_toll_bridge" and String(c["bridge_state"]) == "intact"
		var w_str := "storm" if String(c["bridge_state"]) == "bridge_washed_out" else "clear"
		caravan_sim.set_road_conditions(
			int(c["from_id"]), int(c["to_id"]),
			clampi(orig_safe + bonus_safe, 5, 99),
			w_str,
			has_stone,
			int(c["toll_cp"]) if has_stone else -1,
			""
		)


# ==============================================================================
# 2. Chartered Bridge Tolls (0 cp Drift) vs Toll Extortion Writ!
# ==============================================================================

func _cmd_set_bridge_toll(slot_id: int, args: Dictionary) -> Dictionary:
	var ck := String(args["corridor_key"]).strip_edges()
	var new_toll := int(args["toll_cp"])
	if not corridors.has(ck):
		return {"ok": false, "error": "unknown_corridor"}
	if new_toll < 0:
		return {"ok": false, "error": "negative_toll"}
	var c: Dictionary = corridors[ck]
	if String(c["bridge_kind"]) != "stone_toll_bridge" or String(c["bridge_state"]) != "intact":
		return {"ok": false, "error": "no_intact_stone_toll_bridge"}
	if int(c["bridge_owner_slot"]) != slot_id:
		return {"ok": false, "error": "bridge_owned_by_other_slot"}

	var sl: Dictionary = slots[slot_id]
	if new_toll > LEGAL_TOLL_CAP_CP:
		# Toll gouging above Crown Charter Cap sparks `toll_extortion_writ`!
		var fine_paid := mini(EXTORTION_FINE_CP, int(sl["coin_cp"]))
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
		crown_treasury_cp += fine_paid
		total_fines_collected_cp += fine_paid
		sl["extortion_writs"] = int(sl["extortion_writs"]) + 1
		sl["reputation"] = maxi(-100, int(sl["reputation"]) - 15)
		sl["bounty_cp"] = int(sl["bounty_cp"]) + EXTORTION_FINE_CP
		sl["wanted"] = true
		c["toll_cp"] = LEGAL_TOLL_CAP_CP
		_recompute_corridor_security_and_sync(ck)

		var trial_bounty := int(sl["bounty_cp"])
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["reputation"]))
			var cr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "toll_extortion_writ",
				"faction_id": "crown_watch",
				"bounty_delta": EXTORTION_FINE_CP,
				"witness_ids": [94001, 94002],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_bounty = int(cr["bounty_cp"])

		_emit_notice_event(slot_id, "event.BountyPosted", int(c["from_id"]),
			"ROYAL MAIL GAZETTE: Toll Extortion Writ served on %s (%d cp > %d cp cap)! Fine -%d cp; toll reset to %d cp." % [
				String(c["road_name"]), new_toll, LEGAL_TOLL_CAP_CP, fine_paid, LEGAL_TOLL_CAP_CP
			], true)
		return {
			"ok": true,
			"event_code": "toll_extortion_writ",
			"extortion_detected": true,
			"attempted_toll_cp": new_toll,
			"enforced_toll_cp": LEGAL_TOLL_CAP_CP,
			"fine_paid_cp": fine_paid,
			"trial_bounty_cp": trial_bounty,
		}

	c["toll_cp"] = new_toll
	_recompute_corridor_security_and_sync(ck)
	return {
		"ok": true,
		"event_code": "bridge_toll_updated",
		"extortion_detected": false,
		"corridor_key": ck,
		"toll_cp": new_toll,
	}


## Collects chartered bridge tolls from commercial wagons & travellers crossing a Stone Toll Bridge (0 cp drift!).
func collect_bridge_tolls(corridor_key: String, crossing_count: int = 12) -> Dictionary:
	if not corridors.has(corridor_key):
		return {"ok": false, "error": "unknown_corridor"}
	if crossing_count <= 0:
		return {"ok": false, "error": "invalid_crossing_count"}
	var c: Dictionary = corridors[corridor_key]
	if String(c["bridge_kind"]) != "stone_toll_bridge" or String(c["bridge_state"]) != "intact":
		return {"ok": false, "error": "bridge_not_operational"}
	var owner_slot := int(c["bridge_owner_slot"])
	if not has_slot(owner_slot):
		return {"ok": false, "error": "no_bridge_owner_slot"}
	var rate := int(c["toll_cp"])
	var gross_cp := rate * crossing_count
	@warning_ignore("integer_division")
	var crown_share := (gross_cp * CROWN_TOLL_TITHE_BP) / BPS_SCALE
	var owner_share := gross_cp - crown_share

	external_traffic_tolls_in_cp += gross_cp
	var sl: Dictionary = slots[owner_slot]
	sl["coin_cp"] = int(sl["coin_cp"]) + owner_share
	sl["tolls_earned_cp"] = int(sl["tolls_earned_cp"]) + owner_share
	crown_treasury_cp += crown_share
	total_tolls_owner_cp += owner_share
	total_tolls_crown_cp += crown_share
	c["tolls_collected_cp"] = int(c["tolls_collected_cp"]) + gross_cp
	c["crossings_count"] = int(c["crossings_count"]) + crossing_count
	c["recent_traffic_count"] = int(c.get("recent_traffic_count", 0)) + crossing_count

	var seq := next_toll_tx_seq
	next_toll_tx_seq += 1
	var tx_id := _alloc_id64(TOLL_TX_TAG, owner_slot, seq)
	var rec := {
		"tx_id": tx_id,
		"tick": current_tick,
		"corridor_key": corridor_key,
		"owner_slot": owner_slot,
		"crossings": crossing_count,
		"rate_cp": rate,
		"gross_cp": gross_cp,
		"owner_share_cp": owner_share,
		"crown_share_cp": crown_share,
	}
	toll_log.append(rec)
	return {"ok": true, "tx": rec}


# ==============================================================================
# 3. Live WeatherClimateSim Spring Snowmelt & Cloudburst Flood Washout Physics
# ==============================================================================

## Evaluates live `WeatherClimateSim` (or explicit override opts) for Spring snowmelt & cloudburst floods:
##   - Cheap `timber_ford` washes out (`bridge_washed_out`), blocking the road & spiking local
##     prices in live `CaravanRouteSim` (+28% scarcity shock)!
##   - Fortified `stone_toll_bridge` withstands 100-year floods completely intact!
func apply_weather_and_flood_tick(opts: Dictionary = {}) -> Dictionary:
	var w_state := String(opts.get("weather_state", "")).strip_edges().to_lower()
	var season_s := String(opts.get("season", "")).strip_edges()
	var precip_bps := int(opts.get("precipitation_bps", -1))
	var wind_dkts := int(opts.get("wind_speed_dkts", 80))

	if weather_sim != null:
		if w_state == "":
			w_state = weather_sim.weather_state.to_lower()
		if season_s == "":
			season_s = weather_sim.season
		if precip_bps < 0:
			precip_bps = weather_sim.precipitation_bps
		wind_dkts = weather_sim.wind_speed_dkts
	else:
		if w_state == "":
			w_state = "clear"
		if season_s == "":
			season_s = current_season
		if precip_bps < 0:
			precip_bps = 9400 if w_state == "storm" else (6200 if w_state == "rain" else 0)

	current_season = season_s
	var snowmelt_bonus := 2200 if (season_s == "Spring" and precip_bps >= 5000) else 0
	var storm_bonus := 1600 if w_state == "storm" else 0
	var flood_severity_bp := clampi(precip_bps + snowmelt_bonus + storm_bonus, 0, 14000)
	var is_flood := flood_severity_bp >= 7800

	var washed_out_keys: Array[String] = []
	var survived_stone_keys: Array[String] = []
	var price_spiked_towns: Array[int] = []

	if is_flood:
		for ck: String in _sorted_str_keys(corridors):
			var c: Dictionary = corridors[ck]
			if not bool(c["has_river_crossing"]):
				continue
			if String(c["bridge_kind"]) == "stone_toll_bridge":
				c["floods_survived"] = int(c["floods_survived"]) + 1
				survived_stone_keys.append(ck)
			elif String(c["bridge_kind"]) == "timber_ford" and String(c["bridge_state"]) == "intact":
				c["bridge_state"] = "bridge_washed_out"
				c["washout_count"] = int(c["washout_count"]) + 1
				washed_out_keys.append(ck)
				_recompute_corridor_security_and_sync(ck)

				# Spike local settlement prices in both PostRoadsSim AND live CaravanRouteSim!
				for tid: int in [int(c["from_id"]), int(c["to_id"])]:
					if towns.has(tid):
						var t: Dictionary = towns[tid]
						t["local_price_shock_bp"] = mini(6000, int(t["local_price_shock_bp"]) + FLOOD_WASHOUT_PRICE_SPIKE_BP)
					if not (tid in price_spiked_towns):
						price_spiked_towns.append(tid)
					if caravan_sim != null and caravan_sim.settlements.has(tid):
						var cs: Dictionary = caravan_sim.settlements[tid]
						var pmap: Dictionary = cs["price_bps"]
						for gid: String in ["grain", "salt", "iron", "cloth"]:
							if pmap.has(gid):
								pmap[gid] = mini(CaravanRouteSim.MAX_PRICE_BPS, int(pmap[gid]) + FLOOD_WASHOUT_PRICE_SPIKE_BP)
						cs["caravans_lost_inbound"] = int(cs["caravans_lost_inbound"]) + 1

				for sl_id: int in active_slots():
					_emit_notice_event(sl_id, "event.Flood", int(c["from_id"]),
						"FLOOD WASHOUT: Timber footbridge on %s swept away (%s %s, %d bp)! Caravans blocked & town prices spiked." % [
							String(c["road_name"]), season_s, w_state, flood_severity_bp
						], false)
					_emit_notice_event(sl_id, "event.PriceShock", int(c["to_id"]),
						"PRICE SHOCK at %s (+28%%) after bridge washout on %s!" % [
							String(c["to_name"]), String(c["road_name"])
						], false)

	var ev := {
		"tick": current_tick,
		"season": season_s,
		"weather_state": w_state,
		"precipitation_bps": precip_bps,
		"wind_speed_dkts": wind_dkts,
		"flood_severity_bp": flood_severity_bp,
		"is_flood": is_flood,
		"washed_out_corridors": washed_out_keys,
		"stone_bridges_survived": survived_stone_keys,
		"price_spiked_towns": price_spiked_towns,
	}
	flood_log.append(ev)
	return {"ok": true, "flood": ev}


# ==============================================================================
# 4. Capital Decrees, Courier Routing, Relay Speed, Fire-Beacons & Wax-Sealed $i64 Dispatches
# ==============================================================================

## Issues a Crown Decree / War Alarm / Price Shock at `origin_id` (all other Chronicle towns start `unaware`!).
func issue_capital_decree(origin_id: int, decree_kind: String, headline: String) -> Dictionary:
	if not towns.has(origin_id):
		return {"ok": false, "error": "unknown_origin_town"}
	var dk := decree_kind.strip_edges().to_lower()
	if not (dk in VALID_DISPATCH_KINDS):
		return {"ok": false, "error": "invalid_decree_kind:%s" % dk}
	var seq := next_decree_seq
	next_decree_seq += 1
	var did := _alloc_id64(DECREE_ID_TAG, 0, seq)
	var t_orig: Dictionary = towns[origin_id]
	var rec := {
		"decree_id": did,
		"kind": dk,
		"headline": headline.strip_edges(),
		"origin_town_id": origin_id,
		"origin_town_name": String(t_orig["name"]),
		"issued_hour": current_hour,
		"issued_tick": current_tick,
		"informed_town_ids": [origin_id],
	}
	decrees[did] = rec
	(t_orig["known_decree_ids"] as Array).append(did)
	(t_orig["awareness_by_decree"] as Dictionary)[str(did)] = {
		"status": "informed",
		"hour": current_hour,
		"lag_hours": 0,
		"method": "origin",
	}
	return {"ok": true, "decree_id": did, "decree": rec.duplicate(true)}


func get_town_decree_status(town_id: int, decree_id: int) -> Dictionary:
	if not towns.has(town_id) or not decrees.has(decree_id):
		return {"ok": false, "status": "unknown"}
	var t: Dictionary = towns[town_id]
	var amap: Dictionary = t["awareness_by_decree"]
	var sk := str(decree_id)
	if amap.has(sk):
		var entry: Dictionary = (amap[sk] as Dictionary).duplicate(true)
		entry["ok"] = true
		return entry
	return {"ok": true, "status": "unaware", "hour": -1, "lag_hours": -1, "method": "none"}


## Deterministic integer Dijkstra router across Chronicle post-road corridors.
## Washed-out bridges without an emergency `cable_ferry` strictly BLOCK passage (`bridge_washed_out`)!
func find_post_route(origin_id: int, dest_id: int, allow_ferry: bool = true) -> Dictionary:
	if not towns.has(origin_id) or not towns.has(dest_id):
		return {"ok": false, "error": "unknown_town_id"}
	if origin_id == dest_id:
		return {"ok": false, "error": "origin_equals_destination"}

	var dist := {}
	var prev_node := {}
	var prev_edge := {}
	var unvisited: Array[int] = _sorted_int_keys(towns)
	for tid: int in unvisited:
		dist[tid] = 1 << 60
	dist[origin_id] = 0

	var blocked_by_washout := false
	while not unvisited.is_empty():
		var best_i := 0
		var best_u := unvisited[0]
		var best_d := int(dist[best_u])
		for i in range(1, unvisited.size()):
			var cand := unvisited[i]
			var cd := int(dist[cand])
			if cd < best_d:
				best_d = cd
				best_u = cand
				best_i = i
		unvisited.remove_at(best_i)
		if best_d >= (1 << 59):
			break
		if best_u == dest_id:
			break
		for ck: String in adjacency[best_u]:
			var c: Dictionary = corridors[ck]
			if String(c["bridge_state"]) == "bridge_washed_out":
				if not (allow_ferry and bool(c["has_cable_ferry"])):
					blocked_by_washout = true
					continue
			var nb := int(c["to_id"]) if int(c["from_id"]) == best_u else int(c["from_id"])
			var step_cost := int(c["distance_km"]) + (10 if String(c["bridge_state"]) == "bridge_washed_out" else 0)
			var alt := best_d + step_cost
			if alt < int(dist[nb]):
				dist[nb] = alt
				prev_node[nb] = best_u
				prev_edge[nb] = ck

	if not prev_node.has(dest_id):
		return {
			"ok": false,
			"error": "bridge_washed_out" if blocked_by_washout else "route_disconnected",
			"blocked_by_washout": blocked_by_washout,
		}

	var path_towns: Array[int] = []
	var path_edges: Array[String] = []
	var cur := dest_id
	while cur != origin_id:
		path_towns.append(cur)
		path_edges.append(String(prev_edge[cur]))
		cur = int(prev_node[cur])
	path_towns.append(origin_id)
	path_towns.reverse()
	path_edges.reverse()

	var total_km := 0
	var waystations_on_route := 0
	var all_beacons := true
	var uses_ferry := false
	for ck: String in path_edges:
		var c: Dictionary = corridors[ck]
		total_km += int(c["distance_km"])
		if int(c["waystation_level"]) > 0:
			waystations_on_route += 1
		if not bool(c["has_beacon_tower"]):
			all_beacons = false
		if String(c["bridge_state"]) == "bridge_washed_out" and bool(c["has_cable_ferry"]):
			uses_ferry = true

	return {
		"ok": true,
		"towns": path_towns,
		"corridors": path_edges,
		"total_km": total_km,
		"hop_count": path_edges.size(),
		"waystations_on_route": waystations_on_route,
		"all_beacons": all_beacons,
		"uses_ferry": uses_ferry,
	}


## Computes deterministic pure-integer courier travel hours (`info_lag_hours`) using live
## `StablesFalconrySim` remount stats & Coaching Waystations (detecting `mount_exhausted`!).
func estimate_courier_transit(
	slot_id: int,
	route: Dictionary,
	companion_id: int = 0,
	force_blown_horse: bool = false,
	use_beacon_chain: bool = false,
	dispatch_kind: String = "royal_decree"
) -> Dictionary:
	var edges: Array = route["corridors"]
	var total_km := int(route["total_km"])

	# Fire-Beacon Signal Chain: near-instant line-of-sight invasion/war alarm propagation!
	if use_beacon_chain and dispatch_kind == "war_alarm" and bool(route["all_beacons"]):
		return {
			"ok": true,
			"mode": "beacon_chain",
			"info_lag_hours": 1,
			"express_deadline_hours": 2,
			"mount_exhausted": false,
			"speed_tenth_kmh": total_km * 10,
			"remounts_used": 0,
			"steed_name": "Hilltop Fire-Beacon Chain",
			"ferry_fees_cp": 0,
		}

	# Inspect mount stats (either live StablesFalconrySim companion or hired road hack)
	var steed_speed_bp := 5200
	var steed_stamina_bp := 6800
	var steed_lame := false
	var steed_name := "Unrefreshed Road Hack"
	if companion_id != 0 and stables_sim != null:
		var comp := stables_sim.get_companion(companion_id)
		if not comp.is_empty() and String(comp.get("category", "")) == "equine":
			var tr: Dictionary = comp["traits"]
			steed_speed_bp = int(tr.get("speed_bp", 6000))
			steed_stamina_bp = int(tr.get("stamina_bp", 6000))
			steed_lame = bool(comp.get("lame", false))
			steed_name = String(comp.get("name", "Stable Steed"))
			var shod := int(comp.get("shod_quality_bp", 6500))
			@warning_ignore("integer_division")
			steed_speed_bp = clampi(steed_speed_bp + maxi(0, (shod - 6000) / 10), 2000, BPS_SCALE)

	var total_hours := 0
	var stamina_left_bp := 0 if (force_blown_horse or steed_lame) else steed_stamina_bp
	var exhausted := false
	var remounts_used := 0
	var ferry_fees_cp := 0
	var sum_speed := 0

	for ck_v in edges:
		var ck := String(ck_v)
		var c: Dictionary = corridors[ck]
		var hop_km := int(c["distance_km"])
		var has_ws := int(c["waystation_level"]) > 0
		var hop_speed_bp := steed_speed_bp

		if has_ws and not force_blown_horse:
			# Coaching Waystation provides a fresh saddled relay palfrey/courser!
			remounts_used += 1
			hop_speed_bp = maxi(hop_speed_bp, int(c["remount_speed_bp"]))
			stamina_left_bp = maxi(stamina_left_bp, int(c["remount_stamina_bp"]))
			if int(c["waystation_level"]) >= 2:
				hop_speed_bp = mini(BPS_SCALE, hop_speed_bp + 650)
		else:
			# No waystation remount: horse burns stamina across the stage!
			var burn_bp := hop_km * 30
			stamina_left_bp -= burn_bp
			if stamina_left_bp <= 0 or steed_lame or force_blown_horse:
				exhausted = true
				hop_speed_bp = mini(hop_speed_bp, 2600)

		var road_cond_bp := int(c.get("road_condition_bp", ROAD_CONDITION_DEFAULT_BP))
		if road_cond_bp >= 8500:
			hop_speed_bp = mini(BPS_SCALE, hop_speed_bp + 800)
		elif road_cond_bp < 2500:
			@warning_ignore("integer_division")
			hop_speed_bp = maxi(2000, (hop_speed_bp * 7000) / BPS_SCALE)
		elif road_cond_bp < 5000:
			@warning_ignore("integer_division")
			hop_speed_bp = maxi(2000, (hop_speed_bp * 8500) / BPS_SCALE)

		# Convert speed_bp (2000..10000) -> tenths-km/h:
		#   - Blown horse (~2600 bp) -> ~2.6 km/h (26 tenths-km/h)
		#   - Unrelayed road hack (~5200 bp) -> ~5.6 km/h (56 tenths-km/h)
		#   - Waystation fresh StablesFalconrySim Courser/Palfrey (~8600..9600 bp) -> ~12.4..14.5 km/h!
		var speed_tkh: int
		if exhausted:
			speed_tkh = 26
		elif has_ws:
			@warning_ignore("integer_division")
			speed_tkh = 68 + (hop_speed_bp * 78) / BPS_SCALE
		else:
			@warning_ignore("integer_division")
			speed_tkh = 28 + (hop_speed_bp * 46) / BPS_SCALE

		if String(c["bridge_state"]) == "bridge_washed_out" and bool(c["has_cable_ferry"]):
			ferry_fees_cp += DEFAULT_FERRY_TOLL_CP
			total_hours += 2 # ferry loading & hawser crossing time

		@warning_ignore("integer_division")
		var hop_hours := maxi(2, (hop_km * 10 + speed_tkh - 1) / speed_tkh)
		total_hours += hop_hours
		sum_speed += speed_tkh

	@warning_ignore("integer_division")
	var avg_speed := sum_speed / maxi(1, edges.size())
	@warning_ignore("integer_division")
	var express_deadline := maxi(4, (total_km * 10) / 90)
	return {
		"ok": true,
		"mode": "relay_courier" if remounts_used > 0 else "single_mount",
		"info_lag_hours": total_hours,
		"express_deadline_hours": express_deadline,
		"mount_exhausted": exhausted,
		"speed_tenth_kmh": avg_speed,
		"remounts_used": remounts_used,
		"steed_name": steed_name,
		"ferry_fees_cp": ferry_fees_cp,
		"slot_id": slot_id,
	}


func _cmd_dispatch_courier(slot_id: int, args: Dictionary) -> Dictionary:
	var origin_id := int(args["origin_id"])
	var dest_id := int(args["dest_id"])
	var dkind := String(args["dispatch_kind"]).strip_edges().to_lower()
	if not (dkind in VALID_DISPATCH_KINDS):
		return {"ok": false, "error": "invalid_dispatch_kind:%s" % dkind}

	var allow_ferry := bool(args.get("allow_ferry", true))
	var route := find_post_route(origin_id, dest_id, allow_ferry)
	if not bool(route["ok"]):
		return {
			"ok": false,
			"error": String(route["error"]),
			"blocked_by_washout": bool(route.get("blocked_by_washout", false)),
		}

	var comp_id := int(args.get("remount_companion_id", 0))
	var force_blown := bool(args.get("force_blown_horse", false))
	var use_beacons := bool(args.get("use_beacon_chain", false))
	var est := estimate_courier_transit(slot_id, route, comp_id, force_blown, use_beacons, dkind)

	var sl: Dictionary = slots[slot_id]
	var ferry_fees := int(est["ferry_fees_cp"])
	if ferry_fees > 0:
		if int(sl["coin_cp"]) < ferry_fees:
			return {"ok": false, "error": "insufficient_coin_for_ferry", "needed_cp": ferry_fees}
		sl["coin_cp"] = int(sl["coin_cp"]) - ferry_fees
		ferry_service_sunk_cp += ferry_fees

	# Link to existing decree_id or mint a new decree at origin_id!
	var decree_id := int(args.get("decree_id", 0))
	var headline := String(args.get("headline", "Royal %s from %s" % [dkind.replace("_", " ").capitalize(), String((towns[origin_id] as Dictionary)["name"])]))
	if decree_id == 0 or not decrees.has(decree_id):
		var dec_r := issue_capital_decree(origin_id, dkind, headline)
		decree_id = int(dec_r["decree_id"])

	var seq := next_dispatch_seq
	next_dispatch_seq += 1
	var dispatch_id := _alloc_id64(DISPATCH_ID_TAG, slot_id, seq)
	var wax_seal_hash := RealmRng.to_hex64(RealmRng.hash_string("%d:%d:%d:%s:%d" % [world_seed, dispatch_id, decree_id, dkind, current_tick]))

	# Mint real promoted `$i64` ItemLedger Wax-Sealed Royal Dispatch!
	var ledger_item_id := _mint_wax_sealed_dispatch_item(slot_id, dispatch_id, origin_id, dest_id, dkind, headline, wax_seal_hash)
	if ledger_item_id != 0:
		(sl["minted_dispatch_item_ids"] as Array).append(ledger_item_id)

	var lag_hrs := int(est["info_lag_hours"])
	var is_exhausted := bool(est["mount_exhausted"])
	var status := "mount_exhausted" if is_exhausted else "in_transit"
	if String(est["mode"]) == "beacon_chain":
		for ck_v in (route["corridors"] as Array):
			var c: Dictionary = corridors[String(ck_v)]
			c["beacon_lit_count"] = int(c["beacon_lit_count"]) + 1
	else:
		for ck_v in (route["corridors"] as Array):
			var c_tr: Dictionary = corridors[String(ck_v)]
			c_tr["recent_traffic_count"] = int(c_tr.get("recent_traffic_count", 0)) + 2

	var rec := {
		"dispatch_id": dispatch_id,
		"decree_id": decree_id,
		"sender_slot": slot_id,
		"origin_id": origin_id,
		"origin_name": String((towns[origin_id] as Dictionary)["name"]),
		"dest_id": dest_id,
		"dest_name": String((towns[dest_id] as Dictionary)["name"]),
		"dispatch_kind": dkind,
		"headline": headline,
		"mode": String(est["mode"]),
		"corridors": (route["corridors"] as Array).duplicate(),
		"total_km": int(route["total_km"]),
		"dispatched_hour": current_hour,
		"info_lag_hours": lag_hrs,
		"eta_hour": current_hour + lag_hrs,
		"express_deadline_hours": int(est["express_deadline_hours"]),
		"hours_elapsed": 0,
		"remounts_used": int(est["remounts_used"]),
		"steed_name": String(est["steed_name"]),
		"speed_tenth_kmh": int(est["speed_tenth_kmh"]),
		"mount_exhausted": is_exhausted,
		"status": status,                # "in_transit" | "mount_exhausted" | "arrived_pending_inspection" | "delivered" | "robbed" | "rejected_forged"
		"seal_state": "intact",          # "intact" | "seal_tampered_forged" | "broken_robbed"
		"wax_seal_hash": wax_seal_hash,
		"ledger_item_id": ledger_item_id,
		"forger_slot": -1,
		"forgery_quality_bp": 0,
		"forged_payload": "",
		"inspected": false,
		"inspection_verdict": "",
		"postage_paid_cp": 0,
		"express_bonus_cp": 0,
		"ferry_fees_cp": ferry_fees,
	}
	dispatches[dispatch_id] = rec
	sl["dispatches_sent"] = int(sl["dispatches_sent"]) + 1

	if is_exhausted:
		_emit_notice_event(slot_id, "event.ThreatEscalated", origin_id,
			"COURIER BREAKDOWN (mount_exhausted): Blown steed '%s' foundered on %s -> %s (delay %d hrs; build Coaching Waystations!)." % [
				String(est["steed_name"]), String(rec["origin_name"]), String(rec["dest_name"]), lag_hrs
			], true)
	elif String(est["mode"]) == "beacon_chain":
		_emit_notice_event(slot_id, "event.WarDeclared", origin_id,
			"FIRE-BEACON CHAIN LIT: %s -> %s alarm relayed in %d hr across hilltop signal towers!" % [
				String(rec["origin_name"]), String(rec["dest_name"]), lag_hrs
			], true)
	else:
		_emit_notice_deed(slot_id, "deed.Inform", origin_id,
			"ROYAL MAIL DISPATCHED: Wax-sealed pouch (%s -> %s, %d km, ETA %d hrs, %d relay remounts)." % [
				String(rec["origin_name"]), String(rec["dest_name"]), int(rec["total_km"]), lag_hrs, int(rec["remounts_used"])
			])

	return {
		"ok": true,
		"event_code": "mount_exhausted" if is_exhausted else ("beacon_chain_lit" if String(est["mode"]) == "beacon_chain" else "courier_dispatched"),
		"dispatch_id": dispatch_id,
		"decree_id": decree_id,
		"ledger_item_id": ledger_item_id,
		"info_lag_hours": lag_hrs,
		"mount_exhausted": is_exhausted,
		"mode": String(est["mode"]),
		"dispatch": rec.duplicate(true),
	}


## Advances world clock by `hours`, physically moving all active couriers along the road network!
## Frontier Chronicle towns transition from `unaware` -> `informed` on exact rider/beacon arrival!
func advance_hours(hours: int) -> Dictionary:
	if hours <= 0:
		return {"ok": false, "error": "non_positive_hours"}
	var prev_day := current_day
	current_hour += hours
	current_tick += hours * TICKS_PER_HOUR
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	_sync_season_from_day()

	var disp_res := _advance_dispatches(hours)
	var road_update := _step_road_conditions_days(current_day - prev_day)

	return {
		"ok": true,
		"current_hour": current_hour,
		"current_day": current_day,
		"arrived_ids": disp_res["arrived_ids"],
		"auto_delivered_ids": disp_res["auto_delivered_ids"],
		"stalled_exhausted_ids": disp_res["stalled_exhausted_ids"],
		"road_update": road_update,
	}


func advance_day(days: int = 1) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "non_positive_days"}
	return advance_hours(days * 24)


func advance_tick(ticks: int = TICKS_PER_DAY) -> Dictionary:
	if ticks <= 0:
		return {"ok": false, "error": "non_positive_ticks"}
	var prev_day := current_day
	var prev_hour := current_hour
	current_tick += ticks
	@warning_ignore("integer_division")
	current_hour = current_tick / TICKS_PER_HOUR
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	_sync_season_from_day()

	var disp_res := _advance_dispatches(maxi(0, current_hour - prev_hour))
	var road_update := _step_road_conditions_days(current_day - prev_day)

	return {
		"ok": true,
		"current_tick": current_tick,
		"current_hour": current_hour,
		"current_day": current_day,
		"arrived_ids": disp_res["arrived_ids"],
		"auto_delivered_ids": disp_res["auto_delivered_ids"],
		"stalled_exhausted_ids": disp_res["stalled_exhausted_ids"],
		"road_update": road_update,
	}


func _advance_dispatches(hours: int) -> Dictionary:
	var arrived_ids: Array[int] = []
	var auto_delivered_ids: Array[int] = []
	var stalled_ids: Array[int] = []

	for did: int in _sorted_int_keys(dispatches):
		var d: Dictionary = dispatches[did]
		var st := String(d["status"])
		if st == "mount_exhausted":
			stalled_ids.append(did)
			continue
		if st != "in_transit":
			continue
		d["hours_elapsed"] = int(d["hours_elapsed"]) + hours
		if current_hour >= int(d["eta_hour"]):
			arrived_ids.append(did)
			if String(d["seal_state"]) == "intact":
				# Intact dispatches settle immediately upon arrival at destination Post Office!
				_settle_intact_delivery(d)
				auto_delivered_ids.append(did)
			else:
				# Tampered / forged dispatches await Chancellor Wax-Seal Inspection!
				d["status"] = "arrived_pending_inspection"

	return {
		"arrived_ids": arrived_ids,
		"auto_delivered_ids": auto_delivered_ids,
		"stalled_exhausted_ids": stalled_ids,
	}


func _settle_intact_delivery(d: Dictionary) -> Dictionary:
	if String(d["status"]) == "delivered":
		return {"ok": false, "error": "already_delivered"}
	var sender_slot := int(d["sender_slot"])
	var sl: Dictionary = slots[sender_slot]
	var lag := int(d["info_lag_hours"])
	var is_express := lag <= int(d["express_deadline_hours"])
	var base_pay := mini(BASE_POSTAGE_CP, crown_treasury_cp)
	var bonus_pay := mini(EXPRESS_BONUS_CP, crown_treasury_cp - base_pay) if is_express else 0
	var total_pay := base_pay + bonus_pay

	crown_treasury_cp -= total_pay
	sl["coin_cp"] = int(sl["coin_cp"]) + total_pay
	sl["postage_earned_cp"] = int(sl["postage_earned_cp"]) + total_pay
	total_postage_paid_cp += total_pay
	sl["dispatches_delivered"] = int(sl["dispatches_delivered"]) + 1
	if is_express:
		sl["express_deliveries"] = int(sl["express_deliveries"]) + 1
		sl["reputation"] = mini(100, int(sl["reputation"]) + 3)

	d["status"] = "delivered"
	d["inspected"] = true
	d["inspection_verdict"] = "seal_intact_authentic"
	d["postage_paid_cp"] = base_pay
	d["express_bonus_cp"] = bonus_pay

	# Destination Chronicle town transitions from `unaware` -> `informed`!
	var dest_id := int(d["dest_id"])
	var dec_id := int(d["decree_id"])
	_mark_town_informed(dest_id, dec_id, lag, String(d["mode"]))

	delivery_log.append({
		"dispatch_id": int(d["dispatch_id"]),
		"decree_id": dec_id,
		"sender_slot": sender_slot,
		"dest_id": dest_id,
		"lag_hours": lag,
		"is_express": is_express,
		"total_pay_cp": total_pay,
		"mode": String(d["mode"]),
	})

	_emit_notice_event(sender_slot, "event.PolicyEnacted", dest_id,
		"ROYAL MAIL GAZETTE: Intact Wax-Sealed Dispatch delivered to %s in %d hrs (+%d cp%s)." % [
			String(d["dest_name"]), lag, total_pay, " EXPRESS BONUS" if is_express else ""
		], true)

	return {"ok": true, "total_pay_cp": total_pay, "is_express": is_express}


func _mark_town_informed(town_id: int, decree_id: int, lag_hours: int, method: String) -> void:
	if not towns.has(town_id):
		return
	var t: Dictionary = towns[town_id]
	var known: Array = t["known_decree_ids"]
	if not (decree_id in known):
		known.append(decree_id)
	(t["awareness_by_decree"] as Dictionary)[str(decree_id)] = {
		"status": "informed",
		"hour": current_hour,
		"lag_hours": lag_hours,
		"method": method,
	}
	if decrees.has(decree_id):
		var inf: Array = (decrees[decree_id] as Dictionary)["informed_town_ids"]
		if not (town_id in inf):
			inf.append(town_id)


# ==============================================================================
# 5. Highwayman Mail Robbery, Wax-Seal Steam Forgery & Chancellor Inspection
# ==============================================================================

func _cmd_intercept_mail(slot_id: int, args: Dictionary) -> Dictionary:
	var dispatch_id := int(args["dispatch_id"])
	var action := String(args["action"]).strip_edges().to_lower()
	if not dispatches.has(dispatch_id):
		return {"ok": false, "error": "unknown_dispatch"}
	if not (action in VALID_INTERCEPT_ACTIONS):
		return {"ok": false, "error": "invalid_intercept_action:%s" % action}

	var d: Dictionary = dispatches[dispatch_id]
	var st := String(d["status"])
	if st != "in_transit" and st != "mount_exhausted":
		return {"ok": false, "error": "dispatch_not_interceptable:%s" % st}
	if String(d["mode"]) == "beacon_chain":
		return {"ok": false, "error": "cannot_intercept_fire_beacon"}

	var sl: Dictionary = slots[slot_id]
	var seq := next_intercept_seq
	next_intercept_seq += 1
	var int_id := _alloc_id64(INTERCEPT_ID_TAG, slot_id, seq)

	if action == "waylay_rob":
		# Highway robbery of mail-pouch postage coin -> robbery bounty strictly on interceptor slot!
		var loot_cp := mini(ROB_MAIL_POUCH_LOOT_CP, crown_treasury_cp)
		crown_treasury_cp -= loot_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + loot_cp
		sl["robbed_loot_cp"] = int(sl["robbed_loot_cp"]) + loot_cp
		total_robbed_coin_cp += loot_cp
		sl["mail_robberies"] = int(sl["mail_robberies"]) + 1
		sl["bounty_cp"] = int(sl["bounty_cp"]) + MAIL_ROBBERY_BOUNTY_CP
		sl["wanted"] = true
		sl["reputation"] = maxi(-100, int(sl["reputation"]) - 25)
		d["status"] = "robbed"
		d["seal_state"] = "broken_robbed"
		d["forger_slot"] = slot_id

		var trial_bounty := int(sl["bounty_cp"])
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["reputation"]))
			var cr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "royal_mail_robbery",
				"faction_id": "crown_watch",
				"bounty_delta": MAIL_ROBBERY_BOUNTY_CP,
				"witness_ids": [95001],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_bounty = int(cr["bounty_cp"])

		# Couple watch heat into live UnderworldHeistSim if attached & slot joined!
		if underworld_sim != null and underworld_sim.has_slot(slot_id):
			var usl: Dictionary = underworld_sim.slots[slot_id]
			usl["watch_heat_bps"] = mini(BPS_SCALE, int(usl["watch_heat_bps"]) + 2400)
			usl["hue_and_cry_active"] = true

		intercept_log.append({
			"intercept_id": int_id,
			"dispatch_id": dispatch_id,
			"slot_id": slot_id,
			"action": "waylay_rob",
			"loot_cp": loot_cp,
			"bounty_delta_cp": MAIL_ROBBERY_BOUNTY_CP,
		})
		_emit_notice_event(slot_id, "event.BountyPosted", int(d["origin_id"]),
			"HUE AND CRY: Post-Rider waylaid on %s -> %s! +%d cp Crown Bounty posted on highwayman." % [
				String(d["origin_name"]), String(d["dest_name"]), MAIL_ROBBERY_BOUNTY_CP
			], true)
		return {
			"ok": true,
			"event_code": "mail_rider_waylaid",
			"intercept_id": int_id,
			"dispatch_id": dispatch_id,
			"loot_cp": loot_cp,
			"trial_bounty_cp": trial_bounty,
		}

	# `steam_forge_seal`: Steam open wax seal, substitute bogus orders & reseal!
	var base_skill := int(args.get("forgery_skill_bp", 5400))
	# Read live IntrigueNetworkSim / UnderworldHeistSim skill bonuses if attached!
	if not args.has("forgery_skill_bp"):
		if intrigue_sim != null and intrigue_sim.has_slot(slot_id):
			var isl: Dictionary = intrigue_sim.slots[slot_id]
			base_skill += mini(2200, int(isl.get("influence_pts", 100)) * 12)
		if underworld_sim != null and underworld_sim.has_slot(slot_id):
			var usl: Dictionary = underworld_sim.slots[slot_id]
			base_skill += mini(1400, int(usl.get("lockpick_skill", 50)) * 18)
	var quality_bp := clampi(base_skill, 1000, BPS_SCALE)
	var payload := String(args.get("forged_payload", "bogus_troop_movement")).strip_edges()
	if payload == "":
		payload = "bogus_troop_movement"

	d["seal_state"] = "seal_tampered_forged"
	d["forger_slot"] = slot_id
	d["forgery_quality_bp"] = quality_bp
	d["forged_payload"] = payload
	sl["forgeries_planted"] = int(sl["forgeries_planted"]) + 1

	intercept_log.append({
		"intercept_id": int_id,
		"dispatch_id": dispatch_id,
		"slot_id": slot_id,
		"action": "steam_forge_seal",
		"forgery_quality_bp": quality_bp,
		"forged_payload": payload,
	})
	_emit_notice_deed(slot_id, "deed.Lie", int(d["origin_id"]),
		"CLANDESTINE INTERCEPT: Wax seal steamed & forged (%s, quality %d bp) on dispatch to %s." % [
			payload, quality_bp, String(d["dest_name"])
		])
	return {
		"ok": true,
		"event_code": "seal_tampered_forged",
		"intercept_id": int_id,
		"dispatch_id": dispatch_id,
		"seal_state": "seal_tampered_forged",
		"forgery_quality_bp": quality_bp,
		"forged_payload": payload,
	}


func _cmd_inspect_dispatch(slot_id: int, args: Dictionary) -> Dictionary:
	var dispatch_id := int(args["dispatch_id"])
	if not dispatches.has(dispatch_id):
		return {"ok": false, "error": "unknown_dispatch"}
	var d: Dictionary = dispatches[dispatch_id]
	if bool(d["inspected"]):
		return {"ok": false, "error": "dispatch_already_inspected"}
	if String(d["status"]) == "robbed":
		return {"ok": false, "error": "dispatch_was_robbed"}

	var seal_st := String(d["seal_state"])
	if seal_st == "intact":
		if current_hour < int(d["eta_hour"]):
			return {
				"ok": true,
				"event_code": "checkpoint_seal_verified",
				"dispatch_id": dispatch_id,
				"verdict": "seal_intact_in_transit",
				"inspector_slot": slot_id,
			}
		var sr := _settle_intact_delivery(d)
		inspection_log.append({
			"dispatch_id": dispatch_id,
			"inspector_slot": slot_id,
			"verdict": "seal_intact_authentic",
			"forger_slot": -1,
		})
		return {
			"ok": true,
			"event_code": "seal_intact_delivered",
			"dispatch_id": dispatch_id,
			"verdict": "seal_intact_authentic",
			"total_pay_cp": int(sr["total_pay_cp"]),
			"is_express": bool(sr["is_express"]),
		}

	# Inspect a `seal_tampered_forged` dispatch!
	var forger_slot := int(d["forger_slot"])
	var quality_bp := int(d["forgery_quality_bp"])
	var scrutiny_bp := CHANCELLOR_BASE_SCRUTINY_BP
	for ck_v in (d["corridors"] as Array):
		var c: Dictionary = corridors[String(ck_v)]
		if int(c["waystation_level"]) > 0 or bool(c["has_beacon_tower"]):
			scrutiny_bp += WAYSTATION_SCRUTINY_BONUS_BP
			break
	if args.has("scrutiny_override_bp"):
		scrutiny_bp = clampi(int(args["scrutiny_override_bp"]), 1000, BPS_SCALE)

	d["inspected"] = true
	if quality_bp >= scrutiny_bp:
		# Master Spy Forgery fools the Chancellor -> triggers `bogus_troop_movement` disinformation!
		d["status"] = "delivered_forged_disinfo"
		d["inspection_verdict"] = "bogus_troop_movement"
		var dest_id := int(d["dest_id"])
		var dest_town: Dictionary = towns[dest_id]
		(dest_town["disinformation_events"] as Array).append({
			"dispatch_id": dispatch_id,
			"payload": String(d["forged_payload"]),
			"forger_slot": forger_slot,
			"hour": current_hour,
		})
		if intrigue_sim != null and intrigue_sim.has_slot(forger_slot):
			var isl: Dictionary = intrigue_sim.slots[forger_slot]
			isl["poisoned_intel_fed"] = int(isl.get("poisoned_intel_fed", 0)) + 1
		inspection_log.append({
			"dispatch_id": dispatch_id,
			"inspector_slot": slot_id,
			"verdict": "bogus_troop_movement",
			"forger_slot": forger_slot,
			"forgery_quality_bp": quality_bp,
			"scrutiny_bp": scrutiny_bp,
		})
		_emit_notice_event(forger_slot, "event.ArmyRaised", dest_id,
			"DISINFORMATION SUCCEEDED: Forged Royal Dispatch triggered %s at %s!" % [
				String(d["forged_payload"]), String(d["dest_name"])
			], true)
		return {
			"ok": true,
			"event_code": "bogus_troop_movement",
			"dispatch_id": dispatch_id,
			"verdict": "bogus_troop_movement",
			"forgery_detected": false,
			"forger_slot": forger_slot,
		}

	# Forged Wax Seal CAUGHT by Chancellor -> High-Treason Bounty in TrialSim + Hue-and-Cry strictly on forger_slot!
	d["status"] = "rejected_forged"
	d["inspection_verdict"] = "forged_seal_detected"
	var fsl: Dictionary = slots[forger_slot]
	fsl["forgeries_caught"] = int(fsl["forgeries_caught"]) + 1
	fsl["treason_convictions"] = int(fsl["treason_convictions"]) + 1
	fsl["bounty_cp"] = int(fsl["bounty_cp"]) + HIGH_TREASON_BOUNTY_CP
	fsl["wanted"] = true
	fsl["reputation"] = maxi(-100, int(fsl["reputation"]) - 40)

	var trial_bounty := int(fsl["bounty_cp"])
	if trial_sim != null:
		trial_sim.ensure_slot(forger_slot, int(fsl["coin_cp"]), int(fsl["reputation"]))
		var cr := trial_sim.record_crime(forger_slot, {
			"deed_kind": "Betray",
			"subtype": "high_treason_seal_forgery",
			"faction_id": "crown_watch",
			"bounty_delta": HIGH_TREASON_BOUNTY_CP,
			"witness_ids": [96001, 96002, 96003],
			"tick": current_tick,
			"traced": true,
		})
		if bool(cr.get("ok", false)):
			trial_bounty = int(cr["bounty_cp"])

	inspection_log.append({
		"dispatch_id": dispatch_id,
		"inspector_slot": slot_id,
		"verdict": "forged_seal_detected",
		"forger_slot": forger_slot,
		"forgery_quality_bp": quality_bp,
		"scrutiny_bp": scrutiny_bp,
		"treason_bounty_cp": HIGH_TREASON_BOUNTY_CP,
	})
	_emit_notice_event(forger_slot, "event.BountyPosted", int(d["dest_id"]),
		"ROYAL MAIL GAZETTE — HIGH TREASON: Forged Royal Wax Seal exposed at %s! +%d cp Treason Bounty & Hue-and-Cry!" % [
			String(d["dest_name"]), HIGH_TREASON_BOUNTY_CP
		], true)
	if slot_id != forger_slot:
		_emit_notice_event(slot_id, "event.PlotRevealed", int(d["dest_id"]),
			"CHANCELLOR SEAL AUDIT: Counterfeit wax seal rejected at %s; culprit denounced for High Treason!" % String(d["dest_name"]),
			false)

	return {
		"ok": true,
		"event_code": "forged_seal_detected",
		"dispatch_id": dispatch_id,
		"verdict": "forged_seal_detected",
		"forgery_detected": true,
		"forger_slot": forger_slot,
		"treason_bounty_cp": HIGH_TREASON_BOUNTY_CP,
		"trial_bounty_cp": trial_bounty,
	}


# ==============================================================================
# Exact Zero-Drift Copper Conservation Audit
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slot_coin := 0
	var sum_slot_tolls := 0
	var sum_slot_postage := 0
	var sum_slot_fines := 0
	var sum_slot_robbed := 0
	var sum_slot_const := 0
	var sum_slot_repair := 0

	for sl_id: int in active_slots():
		var sl: Dictionary = slots[sl_id]
		sum_slot_coin += int(sl["coin_cp"])
		sum_slot_tolls += int(sl["tolls_earned_cp"])
		sum_slot_postage += int(sl["postage_earned_cp"])
		sum_slot_fines += int(sl["fines_paid_cp"])
		sum_slot_robbed += int(sl["robbed_loot_cp"])
		sum_slot_const += int(sl["construction_spent_cp"])
		sum_slot_repair += int(sl["repair_spent_cp"])

	var total_sources_cp := initial_crown_treasury_cp + total_slot_initial_coin_cp + external_traffic_tolls_in_cp
	var total_holdings_and_sinks_cp := crown_treasury_cp + sum_slot_coin + construction_sunk_cp + repair_sunk_cp + ferry_service_sunk_cp
	var global_drift_cp := total_sources_cp - total_holdings_and_sinks_cp
	var toll_drift_cp := external_traffic_tolls_in_cp - (total_tolls_owner_cp + total_tolls_crown_cp)
	var owner_toll_drift_cp := sum_slot_tolls - total_tolls_owner_cp
	var postage_drift_cp := sum_slot_postage - total_postage_paid_cp
	var fines_drift_cp := sum_slot_fines - total_fines_collected_cp
	var rob_drift_cp := sum_slot_robbed - total_robbed_coin_cp
	var const_drift_cp := sum_slot_const - construction_sunk_cp
	var repair_drift_cp := sum_slot_repair - repair_sunk_cp
	var total_drift_cp := absi(global_drift_cp) + absi(toll_drift_cp) + absi(owner_toll_drift_cp) \
		+ absi(postage_drift_cp) + absi(fines_drift_cp) + absi(rob_drift_cp) + absi(const_drift_cp) + absi(repair_drift_cp)

	return {
		"ok": total_drift_cp == 0,
		"total_drift_cp": total_drift_cp,
		"global_drift_cp": global_drift_cp,
		"toll_drift_cp": toll_drift_cp,
		"postage_drift_cp": postage_drift_cp,
		"fines_drift_cp": fines_drift_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"total_tolls_gross_cp": external_traffic_tolls_in_cp,
		"total_tolls_owner_cp": total_tolls_owner_cp,
		"total_tolls_crown_cp": total_tolls_crown_cp,
		"total_postage_paid_cp": total_postage_paid_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"construction_sunk_cp": construction_sunk_cp,
	}


# ==============================================================================
# ItemLedger $i64 Minting & NoticeFeed Helpers
# ==============================================================================

func _mint_wax_sealed_dispatch_item(
	slot_id: int,
	dispatch_id: int,
	origin_id: int,
	dest_id: int,
	dkind: String,
	headline: String,
	wax_seal_hash: String
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var orig_name := String((towns[origin_id] as Dictionary)["name"])
	var dest_name := String((towns[dest_id] as Dictionary)["name"])
	var display_name := "Wax-Sealed Royal Dispatch: %s (%s -> %s)" % [dkind.replace("_", " ").capitalize(), orig_name, dest_name]
	var loot_row := {
		"display_name": display_name,
		"dispatch_id": dispatch_id,
		"wax_seal_hash": wax_seal_hash,
		"construction": "con.sealed_scroll",
		"material": "parchment",
		"tags": ["royal_mail", "wax_sealed_dispatch", dkind, "crown_post"],
		"uses": ["diplomacy", "courier_relay"],
		"doc": "%s — Crimson Crown wax seal [%s] dispatched from %s to %s." % [headline, wax_seal_hash, orig_name, dest_name],
		"value": float(BASE_POSTAGE_CP + EXPRESS_BONUS_CP),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, "royal_wax_sealed_dispatch", loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": orig_name,
		"display_name": display_name,
		"weight_kg": 0.25,
		"volume_l": 0.20,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": orig_name,
	})
	item.promote(
		"royal_wax_sealed_dispatch",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		orig_name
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
		"event_id": (0x5A << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.86,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x5B << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.82,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var towns_out: Array = []
	for tid: int in _sorted_int_keys(towns):
		towns_out.append((towns[tid] as Dictionary).duplicate(true))

	var corridors_out: Array = []
	for ck: String in _sorted_str_keys(corridors):
		corridors_out.append((corridors[ck] as Dictionary).duplicate(true))

	var decrees_out: Array = []
	for did: int in _sorted_int_keys(decrees):
		decrees_out.append((decrees[did] as Dictionary).duplicate(true))

	var dispatches_out: Array = []
	for dpid: int in _sorted_int_keys(dispatches):
		dispatches_out.append((dispatches[dpid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_hour": current_hour,
		"current_day": current_day,
		"current_year": current_year,
		"current_season": current_season,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"capital_town_id": capital_town_id,
		"next_station_seq": next_station_seq,
		"next_dispatch_seq": next_dispatch_seq,
		"next_decree_seq": next_decree_seq,
		"next_toll_tx_seq": next_toll_tx_seq,
		"next_intercept_seq": next_intercept_seq,
		"notice_seq": _notice_seq,
		"initial_crown_treasury_cp": initial_crown_treasury_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"total_slot_initial_coin_cp": total_slot_initial_coin_cp,
		"external_traffic_tolls_in_cp": external_traffic_tolls_in_cp,
		"construction_sunk_cp": construction_sunk_cp,
		"repair_sunk_cp": repair_sunk_cp,
		"ferry_service_sunk_cp": ferry_service_sunk_cp,
		"total_tolls_owner_cp": total_tolls_owner_cp,
		"total_tolls_crown_cp": total_tolls_crown_cp,
		"total_postage_paid_cp": total_postage_paid_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"total_robbed_coin_cp": total_robbed_coin_cp,
		"realms": realms_out,
		"towns": towns_out,
		"corridors": corridors_out,
		"decrees": decrees_out,
		"dispatches": dispatches_out,
		"slots": slots_out,
		"flood_log": flood_log.duplicate(true),
		"toll_log": toll_log.duplicate(true),
		"intercept_log": intercept_log.duplicate(true),
		"inspection_log": inspection_log.duplicate(true),
		"delivery_log": delivery_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	var decay_bp := clampi(int(round(knob_economy_road_decay * float(BPS_SCALE))), 0, 30000)
	if decay_bp != BPS_SCALE:
		body["knob_economy_road_decay_bp"] = decay_bp
	if not knob_systems_dynamic_roads:
		body["knob_systems_dynamic_roads"] = false
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `PostRoadsSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_postroads_format"}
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

	if not (d.get("towns") is Array) or not (d.get("corridors") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_towns: Dictionary = {}
	var new_adj: Dictionary = {}
	for tv in (d["towns"] as Array):
		if not (tv is Dictionary):
			return {"ok": false, "error": "invalid_town_row"}
		var td: Dictionary = (tv as Dictionary).duplicate(true)
		var tid := int(td["town_id"])
		new_towns[tid] = td
		new_adj[tid] = []

	var new_corridors: Dictionary = {}
	for cv in (d["corridors"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_corridor_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		var ck := String(cd["corridor_key"])
		new_corridors[ck] = cd
		var lo := int(cd["from_id"])
		var hi := int(cd["to_id"])
		if new_adj.has(lo):
			(new_adj[lo] as Array).append(ck)
		if new_adj.has(hi):
			(new_adj[hi] as Array).append(ck)
	for tid: int in _sorted_int_keys(new_adj):
		(new_adj[tid] as Array).sort()

	var new_decrees: Dictionary = {}
	for dv in (d.get("decrees", []) as Array):
		if dv is Dictionary:
			var dd: Dictionary = (dv as Dictionary).duplicate(true)
			new_decrees[int(dd["decree_id"])] = dd

	var new_dispatches: Dictionary = {}
	for dpv in (d.get("dispatches", []) as Array):
		if dpv is Dictionary:
			var dpd: Dictionary = (dpv as Dictionary).duplicate(true)
			new_dispatches[int(dpd["dispatch_id"])] = dpd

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
	current_hour = maxi(0, int(d.get("current_hour", 0)))
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_year = maxi(1, int(d.get("current_year", 104)))
	current_season = String(d.get("current_season", "Spring"))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	capital_town_id = int(d.get("capital_town_id", 4101))
	next_station_seq = maxi(1, int(d.get("next_station_seq", 1)))
	next_dispatch_seq = maxi(1, int(d.get("next_dispatch_seq", 1)))
	next_decree_seq = maxi(1, int(d.get("next_decree_seq", 1)))
	next_toll_tx_seq = maxi(1, int(d.get("next_toll_tx_seq", 1)))
	next_intercept_seq = maxi(1, int(d.get("next_intercept_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	initial_crown_treasury_cp = int(d.get("initial_crown_treasury_cp", INITIAL_CROWN_TREASURY_CP))
	crown_treasury_cp = int(d.get("crown_treasury_cp", INITIAL_CROWN_TREASURY_CP))
	total_slot_initial_coin_cp = int(d.get("total_slot_initial_coin_cp", 0))
	external_traffic_tolls_in_cp = int(d.get("external_traffic_tolls_in_cp", 0))
	construction_sunk_cp = int(d.get("construction_sunk_cp", 0))
	repair_sunk_cp = int(d.get("repair_sunk_cp", 0))
	ferry_service_sunk_cp = int(d.get("ferry_service_sunk_cp", 0))
	total_tolls_owner_cp = int(d.get("total_tolls_owner_cp", 0))
	total_tolls_crown_cp = int(d.get("total_tolls_crown_cp", 0))
	total_postage_paid_cp = int(d.get("total_postage_paid_cp", 0))
	total_fines_collected_cp = int(d.get("total_fines_collected_cp", 0))
	total_robbed_coin_cp = int(d.get("total_robbed_coin_cp", 0))
	realms = new_realms
	towns = new_towns
	corridors = new_corridors
	adjacency = new_adj
	decrees = new_decrees
	dispatches = new_dispatches
	slots = new_slots
	flood_log = _copy_dict_array(d.get("flood_log", []))
	toll_log = _copy_dict_array(d.get("toll_log", []))
	intercept_log = _copy_dict_array(d.get("intercept_log", []))
	inspection_log = _copy_dict_array(d.get("inspection_log", []))
	delivery_log = _copy_dict_array(d.get("delivery_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	var imp_decay_bp := clampi(int(d.get("knob_economy_road_decay_bp", BPS_SCALE)), 0, 30000)
	knob_economy_road_decay = clampf(float(imp_decay_bp) / float(BPS_SCALE), 0.0, 3.0)
	knob_systems_dynamic_roads = bool(d.get("knob_systems_dynamic_roads", true))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs `PostRoadsSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `ECON` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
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
		"game_build": "realmgdx-royal-post-roads",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "royal_post_roads_state",
	}

	var econ_sections: Array = []
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		econ_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("ECON", econ_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `PostRoadsSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	if not by_tag.has("ECON"):
		return {"ok": false, "error": "missing_ECON_chunk"}
	var econ_ch: Dictionary = by_tag["ECON"]
	var decoded: Dictionary = econ_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_ECON_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := PostRoadsSim.new(wseed)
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
